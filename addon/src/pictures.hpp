// A second picture for the markers of a list: shown on the open map while a marker stands for several places. The script sends the shape and
// the colours, VISE makes the picture (vise_world_map_variant_v1, since VISE 1.0), and markers.hpp puts it on. A list without one keeps its icon.
#pragma once
#include <windows.h>
#include <cstdint>
#include <cstdio>
#include <string>
#include <string_view>
#include <vector>
#include <vise/game_ui.hpp>
#include "plate.hpp"

namespace addon::pictures {

constexpr std::string_view kLetters = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+-";
constexpr int kPlateSide = 78;                             // pixels, of kPlate
constexpr int kLeft = 8, kTop = 8, kWide = 63, kHigh = 55; // where the script's drawing goes on it
// The drawing for one place. VISE gives a picture of this kind no plate of the game's, so it has to bring its own, too. Same size as on the others.
constexpr int kOneLeft = 12, kOneTop = 11, kOneWide = 54, kOneHigh = 50;
constexpr int kSide = kPlateSide + 2;                      // the picture: a pixel wider on each side, for a smooth edge
static_assert(kPlate.size() == kPlateSide * kPlateSide);

struct Shape {
    std::uint32_t style = 0, pin = 0, ink = 0; // the colours as 0xRRGGBB
    std::string name;                          // of the list's own icon in VISE
    std::string d;                             // the drawing: three pixels a letter, two bits each, how much ink
    // A face: the picture of a subcategory that has no style of its own, as VISE only has room for 64. Its markers have the style of another one.
    std::uint32_t face = 0, was = 0; // its number, 0: none; and the colour of that other one
    bool many = true;                // for several places. A face has a picture for one place, too
    bool of(const Shape& o) const { return face == o.face && many == o.many && (face || style == o.style); }
    bool same(const Shape& o) const { return of(o) && style == o.style && pin == o.pin && ink == o.ink && was == o.was && name == o.name && d == o.d; }
};
// The plate's colour in a marker's record, with one colour in place of another. The order of its three parts is not taken for granted: where the
// old colour is not found, it stays as it is.
inline std::uint32_t recolour(std::uint32_t is, std::uint32_t was, std::uint32_t now) noexcept
{
    const auto turned = [](std::uint32_t c) { return (c & 255) << 16 | (c & 0xFF00) | (c >> 16 & 255); };
    if (was == now)
        return is;
    if ((is & 0xFFFFFF) == turned(was))
        return (is & 0xFF000000) | turned(now);
    if ((is & 0xFFFFFF) == was)
        return (is & 0xFF000000) | now;
    if (is >> 8 == turned(was))
        return (is & 255) | turned(now) << 8;
    return is >> 8 == was ? (is & 255) | now << 8 : is;
}

// VISE makes the picture fill the marker's. The marker itself is not drawn larger for it, as the game's circles around a marker (the cursor,
// the destination) would grow along. Empty: not a shape.
inline std::vector<std::uint8_t> paint(const Shape& s)
{
    std::vector<std::uint8_t> out;
    const int left = s.many ? kLeft : kOneLeft, top = s.many ? kTop : kOneTop, wide = s.many ? kWide : kOneWide, high = s.many ? kHigh : kOneHigh;
    if (static_cast<int>(s.d.size()) != wide * high / 3 || s.d.find_first_not_of(kLetters) != s.d.npos)
        return out;
    out.reserve(kSide * kSide * 4);
    constexpr int kOutline[3] = {0, 0, 0}; // as round the game's own markers: on the same screenshot those are 0 to 2, and ours came out as it was painted
    for (int at = 0; at < kSide * kSide; ++at) {
        const int x = at % kSide - 1, y = at / kSide - 1, dx = x - left, dy = y - top;
        const auto i = x >= 0 && x < kPlateSide && y >= 0 && y < kPlateSide ? kLetters.find(kPlate[static_cast<std::size_t>(y * kPlateSide + x)]) : 0;
        const auto three = dx >= 0 && dx < wide && dy >= 0 && dy < high ? kLetters.find(s.d[static_cast<std::size_t>((dy * wide + dx) / 3)]) : 0;
        const int ink = static_cast<int>(three >> (4 - (dx >= 0 ? dx % 3 : 0) * 2) & 3), opaque = static_cast<int>(i / 4 % 4), plate = static_cast<int>(i / 16);
        for (int k = 0; k < 3; ++k) {
            const int a = static_cast<int>(s.pin >> (16 - 8 * k) & 255), b = static_cast<int>(s.ink >> (16 - 8 * k) & 255);
            const float colour = static_cast<float>(a) + static_cast<float>(b - a) * static_cast<float>(ink) / 3;
            const auto o = static_cast<float>(kOutline[k]);
            out.push_back(static_cast<std::uint8_t>(o + (colour - o) * static_cast<float>(plate) / 3 + .5f));
        }
        out.push_back(static_cast<std::uint8_t>(opaque * 85));
    }
    return out;
}

struct Made {
    std::uint32_t key = 0;
    std::uint64_t record = 0;
    Shape from;
};
// On the script's thread only, and not from an event of its own tick: VISE asks for that. Null, or why there is none.
inline const char* make(const Shape& s, Made& out)
{
    using Fn = vise_status_t(VISE_CALL*)(const vise_gameui_map_sprite_v1*, std::uint32_t*, const void**);
    const HMODULE core = GetModuleHandleW(L"vise_core.dll");
    const auto fn = core ? reinterpret_cast<Fn>(reinterpret_cast<void*>(GetProcAddress(core, "vise_world_map_variant_v1"))) : nullptr;
    if (!fn)
        return "this VISE can't make them";
    const auto pixels = paint(s);
    if (pixels.empty())
        return "the script's shape can't be read";
    std::uint32_t revision = 0;
    const void* record = nullptr;
    vise_gameui_map_sprite_v1 v{};
    v.size = sizeof(v);
    v.name = s.name.c_str();
    v.rgba = pixels.data();
    v.width = v.height = kSide;
    v.shape = VISE_GAMEUI_MAP_SPRITE_FRAME_NONE;
    v.out_revision = &revision;
    out = {0, 0, s};
    if (const auto status = fn(&v, &out.key, &record); status != VISE_OK || !record || !out.key) {
        static char why[48];
        std::snprintf(why, sizeof(why), "VISE says %d", static_cast<int>(status));
        return why;
    }
    out.record = reinterpret_cast<std::uint64_t>(record);
    return nullptr;
}

} // namespace addon::pictures
