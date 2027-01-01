// The box the game draws beside the marker under the map's cursor: where it is on the screen, and no background for it while its name is blank.
// How the map's boxes hang together: Leonida-Map-Tracker (MIT), native_map_cam.cpp, readPanelSeh.
#pragma once
#include <algorithm>
#include <atomic>
#include <cmath>
#include "game_map.hpp"

namespace addon::label {

constexpr std::uint64_t kPanel = 0x063112E0, kControls = 0x061A16D0, kBack = 0x061A0F90, kContainer = 0x06312440, kRow = 0x06310470, kGrid = 0x063100A0;
constexpr std::size_t kParent = 0x70, kScale = 0x108, kBounds = 0x118, kVisible = 0x155, kCount = 0x16C, kChildren = 0x170;

// ---- no background for a blank name ----
// The cards replace the game's name with spaces, but the game still draws the background, an empty black box. It draws it through a table of
// functions that every part has a pointer to. The two backgrounds of this label get a copy of that table in which one function is another one:
// it looks at the words first and leaves the drawing out when there are none. It runs in the game's own drawing, so nothing flashes, and the
// background is back by itself with the next name that has words. No code or table of the game is changed.
constexpr std::uint64_t kText = 0x061A2C90, kDraw = 0x016D61F0, kWords = 0x00B853B0;
constexpr std::size_t kDrawSlot = 0x1F8 / 8, kBefore = 8, kSlots = 77, kShaped = 0x1B0, kOwn = 0x190, kHash = 0x198, kCase = 0x1DC;
constexpr unsigned char kWordsIs[13] = {0x56, 0x57, 0x48, 0x83, 0xEC, 0x28, 0x48, 0x8B, 0xB9, 0x90, 0x01, 0x00, 0x00};
using Draw = void (*)(std::uint64_t back, void* into);
using Words = const char* (*)(std::uint64_t text, unsigned char how);

inline std::uint64_t g_table[kBefore + kSlots]{}; // the copy, and what stands before it
inline std::uint64_t g_from = 0;                  // the game's address, once the copy is ready
inline const char* g_not = nullptr;               // why there is none
inline std::atomic<std::uint32_t> g_took{0}, g_drawn{0}, g_left_out{0}, g_no_text{0}; // for one line in the log after each time the map was open
inline std::uint64_t mine() noexcept { return reinterpret_cast<std::uint64_t>(g_table + kBefore); }

struct Seen { int texts = 0, worded = 0, parts = 0; };
// Does this text show anything? The same order as in the game: its shaped copy, its own words, or those of its name in the game's texts.
inline bool worded(std::uint64_t text) noexcept
{
    std::uint64_t at = 0, own = 0;
    std::uint32_t hash = 0;
    unsigned char how = 0;
    if (!game::read(text + kShaped, at) || !game::read(text + kOwn, own) || !game::read(text + kHash, hash) || !game::read(text + kCase, how))
        return true;
    if (!at)
        at = hash ? reinterpret_cast<std::uint64_t>(reinterpret_cast<Words>(g_from + kWords)(text, how)) : own;
    for (int i = 0; at && i < 16; ++i) {
        char c = 0;
        if (!game::read(at + static_cast<std::uint64_t>(i), c))
            return true;
        if (!c)
            return false;
        if (c != ' ')
            return true;
    }
    return at != 0;
}
// All texts inside a part that can be seen.
inline void look_in(std::uint64_t part, int deep, Seen& seen) noexcept
{
    std::uint32_t count = 0;
    std::uint64_t list = 0;
    if (!game::read(part + kCount, count) || count > 64 || !game::read(part + kChildren, list))
        return;
    for (std::uint32_t i = 0; i < count && seen.parts < 200; ++i) {
        std::uint64_t at = 0, of = 0, is = 0;
        unsigned char shown = 0;
        if (!game::read(list + i * 8ull, at) || !game::read(at + kParent, of) || of != part || !game::read(at, is) || !game::read(at + kVisible, shown) || shown != 1)
            continue;
        ++seen.parts;
        if (is == g_from + kText) {
            ++seen.texts;
            seen.worded += worded(at);
        } else if (deep > 0 && is != g_from + kBack && is != mine()) {
            look_in(at, deep - 1, seen);
        }
    }
}
// The game's drawing thread, in place of the game's function for a background.
inline void draw(std::uint64_t back, void* into) noexcept
{
    std::uint64_t box = 0;
    Seen seen;
    if (game::read(back + kParent, box))
        look_in(box, 4, seen);
    if (seen.texts && !seen.worded) {
        ++g_left_out;
        return; // the game has already emptied what it drew here before
    }
    ++g_drawn;
    g_no_text += !seen.texts;
    reinterpret_cast<Draw>(g_from + kDraw)(back, into);
}
inline bool ready(std::uint64_t base) noexcept
{
    if (g_from || g_not)
        return g_from != 0;
    unsigned char code[sizeof(kWordsIs)];
    std::uint64_t from[kBefore + kSlots];
    if (!game::read(base + kBack - kBefore * 8, from) || from[kBefore + kDrawSlot] != base + kDraw || !game::read(base + kWords, code) || std::memcmp(code, kWordsIs, sizeof(code))) {
        g_not = "the game's label is not the one it knows";
        return false;
    }
    std::memcpy(g_table, from, sizeof(from));
    g_table[kBefore + kDrawSlot] = reinterpret_cast<std::uint64_t>(&draw);
    g_from = base;
    return true;
}

enum State : std::uint32_t { kUnknown = 0, kHidden = 1, kThere = 2 };
struct Box {
    std::uint32_t state = kUnknown;
    float left = 0, top = 0, right = 0, bottom = 0; // parts of the screen, 0 to 1
};

// Child i of a part of the map's menu, when it is of the kind it should be and knows its parent. The game can build the menu anew at any time.
inline std::uint64_t child(std::uint64_t base, std::uint64_t parent, std::uint32_t i, std::uint64_t kind) noexcept
{
    std::uint32_t count = 0;
    std::uint64_t list = 0, at = 0, is = 0, of = 0;
    if (!parent || !game::read(parent + kCount, count) || count <= i || count > 512 || !game::read(parent + kChildren, list) || !game::read(list + i * 8ull, at) ||
        !game::read(at, is) || (is != base + kind && !(kind == kBack && g_from && is == mine())) || !game::read(at + kParent, of) || of != parent)
        return 0;
    return at;
}
inline bool visible(std::uint64_t at) noexcept
{
    unsigned char v = 0;
    return at && game::read(at + kVisible, v) && v == 1;
}

// Both backgrounds of the label, whether they can be seen now or not. The game makes them anew now and then, so this looks each time.
inline void take(std::uint64_t base, std::uint64_t cam) noexcept
{
    std::uint64_t panel = 0, is = 0;
    if (!cam || !ready(base) || !game::read(cam + kParent, panel) || !game::read(panel, is) || is != base + kPanel)
        return;
    const auto content = child(base, child(base, child(base, child(base, child(base, panel, 1, kControls), 3, kContainer), 0, kRow), 0, kGrid), 0, kGrid);
    for (const auto back : {child(base, child(base, content, 3, kGrid), 0, kBack), child(base, child(base, child(base, content, 0, kRow), 0, kGrid), 0, kBack)})
        if (back && game::read(back, is) && is == base + kBack && game::leonida_swap8(reinterpret_cast<volatile std::uint64_t*>(back), is, mine()) == 1)
            ++g_took;
}

inline Box find(std::uint64_t base, std::uint64_t cam) noexcept
{
    Box box;
    std::uint64_t panel = 0, is = 0;
    if (!cam || !game::read(cam + kParent, panel) || !game::read(panel, is) || is != base + kPanel)
        return box;
    const auto controls = child(base, panel, 1, kControls), container = child(base, controls, 3, kContainer), row = child(base, container, 0, kRow),
               grid = child(base, row, 0, kGrid), content = child(base, grid, 0, kGrid);
    if (!content)
        return box;
    box.state = kHidden;
    if (!visible(controls) || !visible(container) || !visible(row) || !visible(grid) || !visible(content))
        return box;
    // A name alone and a card with more have a background each. The one not in use keeps its last size.
    std::uint64_t back = 0;
    if (const auto name = child(base, content, 3, kGrid); visible(name))
        back = child(base, name, 0, kBack);
    if (!visible(back)) {
        const auto card = child(base, content, 0, kRow), body = visible(card) ? child(base, card, 0, kGrid) : 0;
        back = visible(body) ? child(base, body, 0, kBack) : 0;
    }
    float all[4], b[4], scale[2]; // width, height, left, top. Only the size is without the row's scale
    if (!visible(back) || !game::read(controls + kBounds, all) || !game::read(back + kBounds, b) || !game::read(row + kScale, scale))
        return box;
    const float w = b[0] * scale[0], h = b[1] * scale[1], x = b[2] - all[2], y = b[3] - all[3];
    if (!(all[0] > 0 && all[1] > 0 && w > 0 && w <= all[0] && h > 0 && h <= all[1] && x < all[0] && y < all[1] && x + w > 0 && y + h > 0))
        return box;
    return {kThere, std::max(0.f, x / all[0]), std::max(0.f, y / all[1]), std::min(1.f, (x + w) / all[0]), std::min(1.f, (y + h) / all[1])};
}

} // namespace addon::label
