// Shows the places in view on the big map while it is open. The script keeps a fixed supply of markers, parked far outside the map, and tells
// which places there are and which of them show. Any marker can show any place: it takes on the look of a marker of that list, and goes back to
// where it was parked, with its own look, when the map closes.
// One thread does all of it. It sleeps while the feature is off. PROTOCOL.md has the events and the table for the script.
#pragma once
#include <windows.h>
#include <algorithm>
#include <atomic>
#include <cstddef>
#include <cstdio>
#include <cstdlib>
#include <string>
#include <string_view>
#include <utility>
#include <vector>
#include "bell.hpp"
#include "game_map.hpp"
#include "label.hpp"
#include "pictures.hpp"
#include "safe.hpp"
#include "zoom.hpp"

namespace addon::markers {

constexpr int kBlocks = 128, kInBlock = 8192, kPlaces = 16384, kMarkers = 3200; // a block: the places of one subcategory
constexpr int kLists = kBlocks * 2;    // two for each block: what is still to find, and what is found
constexpr int kInside = 60; // lists told of the marker under the cursor
constexpr int kMovesALook = 1000;      // the rest follows at the next one
constexpr float kUnderX = .1f, kUnderY = .15f; // of the picture: this close to its middle, the cursor can catch a marker
constexpr double kLeaves = 300;        // ms after the cursor was last on it
constexpr DWORD kPause = 33;           // ms between two looks
constexpr DWORD kWatch = 5;            // ms, while the map is open: is it closed again, and where is the game's box beside the marker?
constexpr std::uint64_t kQuiet = 300;  // ms without a tick: scripts stand still, so nobody else makes or takes away markers

// What the script reads with vise.memory.read. version is odd while it is being written.
struct Table {
    std::uint32_t magic = 0x3150434C /* "LCP1" */, version = 0, set = 0, moving = 0, left_out = 0, markers = 0, lists = 0, places = 0;
    struct Entry { std::uint32_t id; std::int32_t list, place, first, count; } entry[kMarkers]; // place -1: it shows nothing now
    std::int32_t order[kPlaces]; // a place is block * kInBlock + its number in the block
    // What is behind the marker under the cursor, the lists with the most places first.
    std::uint32_t inside_id = 0, inside_n = 0;
    struct Inside { std::int32_t list, count; } inside[kInside];
    std::uint32_t goal_id = 0, rings = 0; // the marker that stands for the destination's place; how many times the script was heard
    std::uint64_t bell = 0;               // the pages for that, 0: none
    // The game's box beside the marker under the cursor. It changes on its own, so it has numbers of its own: while it is written they differ.
    std::uint32_t box_first = 0;
    label::Box box;
    std::uint32_t box_last = 0;
};
static_assert(offsetof(Table, entry) == 32 && sizeof(Table::Entry) == 20 && offsetof(Table, order) == 64032 && offsetof(Table, inside_id) == 129568 && offsetof(Table, goal_id) == 130056 && offsetof(Table, bell) == 130064 && offsetof(Table, box_first) == 130072 && offsetof(Table, box) == 130076 && offsetof(Table, box_last) == 130096);
inline Table g_table; // stays where it is until the game ends

struct Block {
    std::vector<pins::Place> places;
    std::size_t all = 0;     // how many there will be
    std::vector<char> state; // of each place: 0 not shown, 1 to find, 2 found
    bool whole() const { return all > 0 && places.size() == all && state.size() == all; }
};
// What the script wants to see, and what came of it.
struct Set {
    std::uint32_t number = 0;
    int room = 0;
    struct Of { int block, kind, wider; std::uint32_t style[2], face[2]; };
    std::vector<Of> of;                // one for each block that shows
    std::vector<std::uint32_t> styles; // of each list
    std::vector<std::uint32_t> faces;  // of each list: the picture it has instead of its style's, 0: none
    zoom::Tree tree;                   // of all places that show
    std::vector<int> number_of;        // for each place of the tree: its number for the script
    const pins::Place& at(int place) const { return tree.places[static_cast<std::size_t>(place)]; }
    // The list as the script counts them: block * 2, and one more for what is found.
    int list(int l) const { return l < 0 ? -1 : of[static_cast<std::size_t>(l / 2)].block * 2 + l % 2; }
};
struct Shown {
    game::Marker marker;
    int place = -1;
    int shows = -1;                      // the list whose look it has now. -1: none of this set
    bool usable = false, held = false;   // held: the cursor was on it, or it is the destination
    std::uint32_t extra = 0;             // the picture it has on that is not its style's, 0: none
    bool dressed = false;                // it doesn't look like itself, or did not at some time: plain is its own look
    bool worn = false;                   // it doesn't look like itself now
    game::Look plain;
    double waits = 0; // since when it only waits for the cursor to leave it, 0 if it doesn't
};

inline SRWLOCK g_lock = SRWLOCK_INIT; // for everything from here to the atomic ones
inline std::uint64_t g_base = 0;
inline Block g_blocks[kBlocks];
inline Set g_ask, g_next, g_set;       // what the script asked for last, what is ready but waits for the map to close, and what is in use
inline std::vector<Shown> g_shown;     // the supply
inline std::vector<game::Marker> g_extra; // markers close to the player, for the minimap: they are away while the map is open
inline bool g_open = false, g_tell_state = false;
inline const char* g_why = nullptr;   // why nothing is moved
inline std::uint64_t g_cam = 0;
inline pins::View g_view;
inline int g_level = -1;               // of the zoom
inline std::uint32_t g_told_inside = 0;
inline std::uint32_t g_held[16]{};
inline int g_holds = 0;
inline float g_goal_x = 0, g_goal_y = 0; // where the destination is while the map is closed. Both 0: there is none
inline int g_goal = -1;               // its place: the marker of its group stands there
inline std::uint32_t g_holder = 0;    // the marker the game has tied the destination to while the map was open
inline bool g_more = false;           // the last look was not finished
inline std::uint32_t g_stays = 0;      // the one under the cursor that only waits for the cursor to leave it
inline std::vector<pictures::Shape> g_shapes; // from the script, not made yet
inline int g_tries = 0; // for the first one of them
inline std::vector<pictures::Made> g_made; // the pictures there are: for several places, and faces
inline std::vector<game::Look> g_looks_of; // of each list, as its own markers have it. No key: not known yet
inline bool g_looks_missing = false;
inline long g_looks = 0, g_moves = 0, g_dressed = 0; // for one line in the log after each time the map was open
inline double g_longest = 0, g_built = 0; // ms: the longest look, and how long the last set took
inline std::string g_line;
inline std::atomic<std::uint64_t> g_ticked{0};
inline bool g_forget = false;          // the script wants nothing any more: what is being built is not needed
inline std::atomic<bool> g_quit{false};
inline HANDLE g_thread = nullptr, g_wake = nullptr;

inline std::atomic<bool> g_gone{false}; // the thread below ended with a fault: nothing of this is touched any more
inline safe::Owner g_owner;

struct Lock {
    Lock() noexcept { AcquireSRWLockExclusive(&g_lock); g_owner.mine(); }
    ~Lock() { g_owner.nobody(); ReleaseSRWLockExclusive(&g_lock); }
    Lock(const Lock&) = delete;
    Lock& operator=(const Lock&) = delete;
};

inline double now_ms() noexcept
{
    LARGE_INTEGER a, f;
    QueryPerformanceCounter(&a);
    QueryPerformanceFrequency(&f);
    return static_cast<double>(a.QuadPart) * 1000 / static_cast<double>(f.QuadPart);
}

// ---- the table ----
struct Writing {
    Writing() noexcept { bump(); }
    ~Writing() { bump(); }
    static void bump() noexcept { std::atomic_ref<std::uint32_t>(g_table.version).fetch_add(1); }
};
inline void put_entry(std::size_t i, int place, int first, int count) noexcept
{
    g_table.entry[i] = {g_shown[i].marker.id, g_set.list(g_shown[i].shows), place < 0 ? -1 : g_set.number_of[static_cast<std::size_t>(place)], first, count};
}

inline void put_box(const label::Box& box) noexcept
{
    if (!std::memcmp(&box, &g_table.box, sizeof(box)))
        return;
    const std::uint32_t n = g_table.box_first + 1;
    std::atomic_ref<std::uint32_t>(g_table.box_last).store(n); // last first: whoever reads from front to back sees two numbers if it changed meanwhile
    std::atomic_thread_fence(std::memory_order_seq_cst);
    g_table.box = box;
    std::atomic_ref<std::uint32_t>(g_table.box_first).store(n);
}

// ---- with the lock held ----
inline void put_order() noexcept
{
    g_table.places = 0;
    for (const int o : g_set.tree.order)
        g_table.order[g_table.places++] = g_set.number_of[static_cast<std::size_t>(o)];
}
// It stands for its own place alone.
inline void put_single(std::size_t i) noexcept
{
    const auto& s = g_shown[i];
    const auto& all = g_set.tree.order;
    const auto at = s.place < 0 ? all.end() : std::find(all.begin(), all.end(), s.place);
    put_entry(i, s.place, at != all.end() ? static_cast<int>(at - all.begin()) : 0, at != all.end());
}
inline void fail(const char* why) noexcept
{
    if (!g_why)
        g_why = why;
    g_tell_state = true;
}

// The look of this list, with its second picture for a marker that stands for several places, and its face if it has one. False: that can't be, and
// it looks as before.
inline bool put_look(Shown& s, int list, bool merged) noexcept
{
    if (list < 0)
        return false;
    game::Look to = g_looks_of[static_cast<std::size_t>(list)];
    const auto made = [&](bool many) {
        pictures::Shape of;
        of.style = g_set.styles[static_cast<std::size_t>(list)];
        of.face = g_set.faces[static_cast<std::size_t>(list)];
        of.many = many;
        const auto it = std::find_if(g_made.begin(), g_made.end(), [&](const pictures::Made& m) { return m.from.of(of); });
        return it == g_made.end() ? nullptr : &*it;
    };
    const auto* on = made(merged);
    if (!on && merged && g_set.faces[static_cast<std::size_t>(list)])
        on = made(false);
    const std::uint32_t extra = on ? on->key : 0;
    if (list == s.shows && extra == s.extra)
        return true;
    if (!to.key || !to.picture)
        return list == s.shows; // only without the second picture
    if (!s.dressed) {
        std::uint64_t record = 0, place = 0;
        if (game::find(g_base, s.marker, record, place) || !game::looks(record, s.plain) || !s.plain.picture)
            return false;
        s.dressed = true;
    }
    if (on) {
        to.picture = on->record;
        to.key = on->key;
        if (on->from.face)
            to.colour = pictures::recolour(to.colour, on->from.was, on->from.pin);
    }
    if (game::wear(g_base, s.marker, to))
        return false;
    s.worn = to != s.plain;
    g_dressed += list != s.shows;
    s.shows = list;
    s.extra = extra;
    return true;
}

inline void close_map() noexcept
{
    if (!g_open)
        return;
    const double start = now_ms();
    int back = 0, away = 0;
    const char* last = nullptr;
    int looks = 0;
    for (auto& s : g_shown)
        if (s.worn) {
            looks += game::wear(g_base, s.marker, s.plain) != nullptr;
            if (s.marker.fresh && s.marker.now == s.marker.home)
                (void)game::renew(g_base, s.marker);
            s.worn = false;
        }
    for (auto& m : g_extra)
        if (m.now != m.home)
            (void)game::move(g_base, m, m.home);
    for (auto& s : g_shown) {
        if (!s.usable || s.marker.now == s.marker.home)
            continue;
        ++away;
        if (const char* why = game::move(g_base, s.marker, s.marker.home))
            last = why; // most likely the script took it away just now. The next opening looks at all of them again
        else
            ++back;
    }
    {
        const Writing w;
        g_table.moving = g_table.left_out = g_table.inside_id = g_table.goal_id = 0;
    }
    put_box({});
    g_open = false;
    char text[360];
    std::snprintf(text, sizeof(text), "map markers: %ld looks, %ld moves, %ld took on another look, the longest look %.1f ms, %zu markers, %d of %d back in %.1f ms%s%s%s", g_looks, g_moves, g_dressed, g_longest, g_shown.size(), back, away, now_ms() - start, looks ? ", some with another look" : "", last ? ", " : "", last ? last : "");
    g_line = text;
    std::snprintf(text, sizeof(text), "; the label's background: %u taken, %u times left out, %u times drawn, %u of them without a text%s%s", label::g_took.exchange(0), label::g_left_out.exchange(0), label::g_drawn.exchange(0), label::g_no_text.exchange(0), label::g_not ? ", " : "", label::g_not ? label::g_not : "");
    g_line += text;
}

inline void stop() noexcept
{
    close_map();
    g_set = {};
    g_next = {};
    g_ask = {};
}

// The set in use shows on the open map as soon as there is a marker, with as many as there are.
inline bool ready() noexcept { return g_set.number && !g_why && !g_shown.empty(); }

// The map has just opened: wherever the script has parked its markers, that is where they go back to.
inline bool open_map()
{
    g_open = true;
    g_looks = g_moves = g_dressed = 0;
    g_stays = 0;
    g_longest = 0;
    g_cam = 0;
    g_view = {};
    g_level = -1;
    g_told_inside = 0;
    g_holds = 0;
    g_more = true;
    std::fill(std::begin(g_held), std::end(g_held), 0u);
    std::size_t bad = 0;
    const char* why = nullptr;
    g_looks_of.assign(g_set.styles.size(), {});
    g_looks_missing = true;
    g_goal = -1;
    g_holder = 0;
    float closest = 5; // metres
    for (std::size_t p = 0; (g_goal_x != 0 || g_goal_y != 0) && p < g_set.tree.places.size(); ++p)
        if (const float d = std::hypot(g_set.tree.places[p].x - g_goal_x, g_set.tree.places[p].y - g_goal_y); d < closest) {
            closest = d;
            g_goal = static_cast<int>(p);
        }
    (void)bell::heard(); // whatever is left from last time
    float far_out = 0;
    for (auto& m : g_extra) // one that is gone by now, or a circle, stays as it is
        if (!game::take(g_base, m))
            (void)game::move(g_base, m, game::spot({24576.f + 32 * far_out++, 24544.f, 0}));
        else
            m.home = m.now = {};
    const Writing w;
    for (std::size_t i = 0; i < g_shown.size(); ++i) {
        auto& s = g_shown[i];
        if (s.dressed)
            s.marker.style = s.plain.style;
        s.dressed = s.worn = s.held = false;
        s.extra = 0;
        const auto own = std::find(g_set.styles.begin(), g_set.styles.end(), s.marker.style);
        s.shows = own == g_set.styles.end() ? -1 : static_cast<int>(own - g_set.styles.begin());
        const char* no = game::take(g_base, s.marker);
        s.place = -1;
        s.waits = 0;
        s.usable = !no;
        if (no) {
            ++bad;
            why = no;
        }
        put_single(i);
    }
    if (bad * 20 > g_shown.size()) { // the script and the game don't agree on what there is
        fail(why);
        return false;
    }
    return true;
}

// How each list looks, from a marker of its style. The game may not have given that one a picture yet: then again at the next look.
inline void learn_looks() noexcept
{
    if (!g_looks_missing)
        return;
    g_looks_missing = false;
    for (std::size_t l = 0; l < g_looks_of.size(); ++l) {
        auto& of = g_looks_of[l];
        for (std::size_t i = 0; i < g_shown.size() && !of.key; ++i) {
            const auto& s = g_shown[i];
            std::uint64_t record = 0, place = 0;
            if (!s.usable || (s.dressed ? s.plain.style : s.marker.style) != g_set.styles[l])
                continue;
            if (s.dressed)
                of = s.plain;
            else if (game::find(g_base, s.marker, record, place) || !game::looks(record, of) || !of.picture || !of.key)
                of = {};
        }
        g_looks_missing |= !of.key;
    }
}

struct Want {
    int place, first, count, show;
    bool done;
};
// The groups in view at this zoom, those closest to the middle first. most: how many markers there are.
inline void choose(const pins::View& view, float metre, int most, std::vector<Want>& want)
{
    static std::vector<std::pair<float, const zoom::Node*>> seen;
    const auto& t = g_set.tree;
    // One or two may be busy under the cursor.
    const int enough = static_cast<int>(t.order.size()) <= most ? most : std::max(most - 2, 0);
    for (g_level = t.level_for(metre, g_level);; ++g_level) {
        int must = 0;
        seen.clear();
        for (const auto& g : t.level[g_level]) {
            const auto& p = t.places[static_cast<std::size_t>(g.place)];
            float u, v;
            if (view.project(p.x, p.y, u, v) && u > -zoom::kAround && u < 1 + zoom::kAround && v > -zoom::kAround && v < 1 + zoom::kAround) {
                const float from_middle = std::max(std::fabs(u - .5f), std::fabs(v - .5f));
                must += from_middle < .5f + zoom::kNear;
                seen.push_back({from_middle, &g});
            }
        }
        if (must <= enough || g_level == zoom::kLevels - 1) // more than that only with a picture of another shape: further apart, sooner than one missing
            break;
    }
    std::sort(seen.begin(), seen.end());
    if (seen.size() > static_cast<std::size_t>(std::max(most, 0))) // those furthest out go without, never one closer to the middle
        seen.resize(static_cast<std::size_t>(std::max(most, 0)));
    want.clear();
    for (const auto& [from_middle, g] : seen)
        want.push_back({g->place, g->first, g->count, g->show, false});
}

// What is behind the marker under the cursor, for the script's card: a list and how many of its places, the most first.
inline void tell_inside(std::uint32_t id)
{
    static std::vector<int> many;
    if (id == g_told_inside)
        return;
    g_told_inside = id;
    const Table::Entry* e = nullptr;
    const auto look_for = [&] {
        for (std::size_t i = 0; i < g_shown.size() && !e && id; ++i)
            if (g_shown[i].marker.id == id && g_shown[i].place >= 0)
                e = &g_table.entry[i];
    };
    look_for();
    if (!e && id && g_table.goal_id) { // the destination's own marker may lie on top of ours
        id = g_table.goal_id;
        look_for();
    }
    const Writing w;
    g_table.inside_id = g_table.inside_n = 0;
    if (!e)
        return;
    many.assign(g_set.styles.size(), 0);
    for (int i = e->first; i < e->first + e->count; ++i)
        ++many[static_cast<std::size_t>(g_set.tree.list_of[static_cast<std::size_t>(g_set.tree.order[static_cast<std::size_t>(i)])])];
    while (g_table.inside_n < static_cast<std::uint32_t>(kInside)) {
        const auto most = std::max_element(many.begin(), many.end());
        if (most == many.end() || !*most)
            break;
        g_table.inside[g_table.inside_n++] = {g_set.list(static_cast<int>(most - many.begin())), *most};
        *most = 0;
    }
    g_table.inside_id = id;
}

// Is a button down that may set a destination? The map's cursor is on a marker of ours then, and that one must not go away from under it.
// The buttons for looking around and those of the mod don't count.
inline bool pressed() noexcept
{
    std::uint32_t pad = 0;
    return (game::read(g_base + 0x9AB1D10, pad) && (pad & ~0x8793u)) || (GetAsyncKeyState(VK_LBUTTON) & 0x8000) || (GetAsyncKeyState(VK_RETURN) & 0x8000);
}

// The script says which place the destination is meant to be on: that of its card. The marker under the cursor stands for it, and the game has just
// tied the destination to that marker, so both go there together.
inline void hear(std::uint32_t on, std::uint32_t anchor)
{
    const int number = bell::heard();
    if (number < 0)
        return;
    {
        const Writing w;
        ++g_table.rings;
    }
    const auto of = std::find(g_set.number_of.begin(), g_set.number_of.end(), number);
    if (of == g_set.number_of.end())
        return;
    const int place = static_cast<int>(of - g_set.number_of.begin());
    const auto& order = g_set.tree.order;
    for (const std::uint32_t id : {on, anchor, g_holder})
        for (std::size_t i = 0; i < g_shown.size() && id; ++i) {
            const auto& e = g_table.entry[i];
            if (g_shown[i].marker.id != id || !g_shown[i].usable || g_shown[i].place < 0)
                continue;
            if (std::find(order.begin() + e.first, order.begin() + e.first + e.count, place) == order.begin() + e.first + e.count)
                break;
            for (auto& s : g_shown) // the one it was tied to before is free
                s.held = false;
            std::fill(std::begin(g_held), std::end(g_held), 0u);
            g_shown[i].held = true;
            g_held[g_holds++ % 16] = id;
            g_holder = id;
            g_goal = place;
            g_more = true;
            return;
        }
}

inline void look()
{
    pins::View view;
    float metre = 0;
    if (!game::look(g_base, g_cam, view, metre))
        return;
    const std::uint32_t on = game::selected(g_base), anchor = game::anchor(g_base);
    hear(on, anchor);
    if (on && pressed())
        for (auto& s : g_shown)
            if (s.marker.id == on && !s.held) { // it may become the destination: it stays until the map closes, the last few of them
                if (const std::uint32_t old = std::exchange(g_held[g_holds++ % 16], on))
                    for (auto& o : g_shown)
                        if (o.marker.id == old)
                            o.held = false;
                s.held = true;
                break;
            }
    if (g_stays && g_stays != on && g_stays != anchor)
        g_more = true;
    if (!g_more && !std::memcmp(&view, &g_view, sizeof(view)))
        return tell_inside(on);
    g_view = view;
    g_more = false;
    g_stays = 0;
    learn_looks();
    const double start = now_ms();
    int left_out = 0, moves = 0;
    std::uint32_t waiting = 0; // one of those that leave in a moment
    const auto& tree = g_set.tree;
    static std::vector<Want> want;
    static std::vector<int> want_at, free_ones[2]; // wants by their place; markers that are free: out of sight, in sight
    static std::vector<char> kept;
    int usable = 0, held = 0;
    for (const auto& s : g_shown)
        usable += s.usable, held += s.usable && s.held;
    choose(view, metre, usable - held, want);
    int open = 0; // wants without a marker
    want_at.assign(tree.places.size(), -1);
    for (const auto& w : want)
        want_at[static_cast<std::size_t>(w.place)] = open++;
    // The group with the destination in it stands there, not on its own place.
    const zoom::Node* const goal_group = g_goal < 0 ? nullptr : tree.group_of(g_level, g_goal);
    if (goal_group)
        if (const int k = std::exchange(want_at[static_cast<std::size_t>(goal_group->place)], -1); k >= 0) {
            want[static_cast<std::size_t>(k)].place = g_goal;
            want_at[static_cast<std::size_t>(g_goal)] = k;
        }
    const auto stands = [&](const zoom::Node& g) { return goal_group && goal_group->place == g.place ? g_goal : g.place; };
    kept.assign(g_shown.size(), 0);
    const auto in_sight = [&](int place) {
        float u, v;
        const auto& p = g_set.at(place);
        return view.project(p.x, p.y, u, v) && u > -pins::kNear && u < 1 + pins::kNear && v > -pins::kNear && v < 1 + pins::kNear;
    };
    { // the table is being written
        const Writing w;
        const auto go = [&](std::size_t i, const game::Spot& to, int place, int first, int count) {
            auto& s = g_shown[i];
            const char* why = s.marker.fresh && s.marker.now == to ? game::renew(g_base, s.marker) : game::move(g_base, s.marker, to);
            if (why)
                return fail(why);
            s.place = place;
            if (place < 0)
                s.waits = 0;
            put_entry(i, place, first, count);
            ++moves;
        };
        // It shows this group from now on. False: it can't look like that yet.
        const auto show = [&](std::size_t i, const Want& g) {
            auto& s = g_shown[i];
            if (!put_look(s, g.show, g.count > 1)) {
                g_more = g_looks_missing = true;
                return false;
            }
            go(i, game::spot(g_set.at(g.place)), g.place, g.first, g.count);
            return true;
        };
        const auto wanted = [&](const zoom::Node& g) -> Want* { // if nothing shows it yet
            const int i = want_at[static_cast<std::size_t>(stands(g))];
            return i < 0 || want[static_cast<std::size_t>(i)].done ? nullptr : &want[static_cast<std::size_t>(i)];
        };
        // The destination's marker can't go to its group's place, and the one under the cursor should not lie on top of another: they are the marker
        // of their group, so that it has no second one.
        for (const bool holder : {true, false}) // first the one with the destination
        for (std::size_t i = 0; i < g_shown.size() && !g_why; ++i) {
            auto& s = g_shown[i];
            const bool under = s.marker.id == on || s.marker.id == anchor;
            if (!s.usable || !(s.held || under) || holder != (g_holder && s.marker.id == g_holder))
                continue;
            if (holder && s.place != g_goal)
                go(i, game::spot(g_set.at(g_goal)), g_goal, 0, 0);
            const zoom::Node* g = s.place < 0 ? nullptr : tree.group_of(g_level, s.place);
            Want* const w = g ? wanted(*g) : nullptr;
            if (s.held) {
                kept[i] = 1;
                if (w) {
                    w->done = true;
                    --open;
                    (void)put_look(s, w->show, w->count > 1);
                    put_entry(i, s.place, w->first, w->count);
                } else {
                    (void)put_look(s, holder ? tree.list_of[static_cast<std::size_t>(s.place)] : s.shows, false);
                    put_single(i);
                }
                if (s.marker.fresh)
                    go(i, s.marker.now, s.place, g_table.entry[i].first, g_table.entry[i].count);
            } else if (w && show(i, *w)) {
                w->done = true;
                --open;
                kept[i] = 1;
                s.waits = 0;
            }
        }
        // Those that are there already, and last those that are about to leave.
        for (const bool leaving : {false, true})
            for (std::size_t i = 0; i < g_shown.size(); ++i) {
                auto& s = g_shown[i];
                if (!s.usable || kept[i] || s.place < 0 || (s.waits > 0) != leaving)
                    continue;
                const int k = want_at[static_cast<std::size_t>(s.place)];
                if (k < 0 || want[static_cast<std::size_t>(k)].done || want[static_cast<std::size_t>(k)].show != s.shows)
                    continue;
                auto& w = want[static_cast<std::size_t>(k)];
                (void)put_look(s, w.show, w.count > 1);
                w.done = true;
                --open;
                kept[i] = 1;
                s.waits = 0;
                put_entry(i, w.place, w.first, w.count);
            }
        // The picture goes along with the marker under the cursor, also with one it has only just come close to. So those don't go far away: they
        // take the place of the group that has their places now, and leave once the cursor has been off them for a moment.
        int spare = -open; // markers nobody needs
        for (std::size_t i = 0; i < g_shown.size(); ++i)
            spare += g_shown[i].usable && !kept[i];
        for (std::size_t i = 0; i < g_shown.size() && !g_why; ++i) {
            auto& s = g_shown[i];
            float u, v;
            const bool under = s.marker.id == on || s.marker.id == anchor;
            if (!s.usable || kept[i] || s.place < 0)
                continue;
            const auto& p = g_set.at(s.place);
            if (!under && !(view.project(p.x, p.y, u, v) && std::fabs(u - .5f) < kUnderX && std::fabs(v - .5f) < kUnderY))
                continue;
            const zoom::Node* g = tree.group_of(g_level, s.place);
            if (!g)
                continue;
            if (Want* const w = wanted(*g)) { // it is the marker of that group
                if (!show(i, *w))
                    continue;
                w->done = true;
                --open;
                s.waits = 0;
            } else {
                if (!s.waits || under)
                    s.waits = start;
                if (start - s.waits > kLeaves || (spare <= 0 && !under) || !show(i, {stands(*g), g->first, g->count, g->show, true}))
                    continue;
                --spare;
                (under ? g_stays : waiting) = s.marker.id;
            }
            kept[i] = 1;
        }
        // All others are free. A group takes one that looks like it if it can, and one out of sight sooner than one that is seen.
        static std::vector<std::vector<int>> by_look[2];
        static std::vector<std::pair<int, int>> pairs; // marker, want
        for (int k = 0; k < 2; ++k) {
            free_ones[k].clear();
            by_look[k].resize(g_set.styles.size() + 1); // the last one: those that look like none of them
            for (auto& l : by_look[k])
                l.clear();
        }
        for (std::size_t i = 0; i < g_shown.size(); ++i)
            if (const auto& s = g_shown[i]; s.usable && !kept[i])
                by_look[s.place >= 0 && in_sight(s.place)][s.shows < 0 ? g_set.styles.size() : static_cast<std::size_t>(s.shows)].push_back(static_cast<int>(i));
        pairs.clear();
        int free = 0;
        for (std::size_t i = 0; i < g_shown.size(); ++i)
            free += g_shown[i].usable && !kept[i];
        for (std::size_t w = want.size(); w-- > 0 && open > free;)
            if (!want[w].done) {
                left_out += in_sight(want[w].place) ? want[w].count : 0;
                want[w].done = true;
                --open;
            }
        for (int k = 0; k < 2; ++k) {
            for (std::size_t w = 0; w < want.size(); ++w)
                if (auto& same = by_look[k][static_cast<std::size_t>(want[w].show)]; !want[w].done && !same.empty()) {
                    pairs.push_back({same.back(), static_cast<int>(w)});
                    same.pop_back();
                    want[w].done = true;
                }
            for (const auto& l : by_look[k])
                free_ones[k].insert(free_ones[k].end(), l.begin(), l.end());
        }
        for (std::size_t w = 0; w < want.size(); ++w)
            if (!want[w].done) {
                auto& from = free_ones[free_ones[0].empty()];
                if (from.empty())
                    break;
                pairs.push_back({from.back(), static_cast<int>(w)});
                from.pop_back();
            }
        // First away with what must not be seen any more, so that nothing shows twice.
        for (const int i : free_ones[1])
            if (!g_why)
                go(static_cast<std::size_t>(i), game::spot({24576.f + 32 * static_cast<float>(i % 64), 24576.f + 32 * static_cast<float>(i / 64), 0}), -1, 0, 0);
        for (const int i : free_ones[0]) // out of sight, and from another zoom: its group is no longer true
            put_entry(static_cast<std::size_t>(i), -1, 0, 0);
        std::sort(pairs.begin(), pairs.end(), [](const auto& a, const auto& b) { return a.second < b.second; });
        for (const auto& [i, k] : pairs) {
            const auto n = static_cast<std::size_t>(i);
            if (g_why)
                break;
            if (moves >= kMovesALook) { // where it was, it may be wrong by now
                g_more = true;
                if (g_shown[n].place >= 0 && in_sight(g_shown[n].place))
                    go(n, game::spot({24576.f + 32 * static_cast<float>(i % 64), 24576.f + 32 * static_cast<float>(i / 64), 0}), -1, 0, 0);
                else
                    put_entry(n, -1, 0, 0);
                continue;
            }
            g_shown[n].waits = 0;
            if (!show(n, want[static_cast<std::size_t>(k)]))
                go(n, game::spot({24576.f + 32 * static_cast<float>(i % 64), 24576.f + 32 * static_cast<float>(i / 64), 0}), -1, 0, 0);
        }
        g_more |= waiting != 0;
        for (const auto& w : want) // nobody knows yet what a marker of that list looks like
            if (!g_looks_of[static_cast<std::size_t>(w.show)].key && in_sight(w.place))
                left_out += w.count;
        g_table.goal_id = 0;
        for (std::size_t i = 0; i < g_shown.size() && g_goal >= 0; ++i)
            if (g_shown[i].usable && g_shown[i].place == g_goal && (!g_table.goal_id || g_shown[i].held))
                g_table.goal_id = g_shown[i].marker.id;
        g_table.left_out = static_cast<std::uint32_t>(left_out);
        g_table.moving = !g_why;
    }
    g_told_inside = ~0u;
    tell_inside(on);
    ++g_looks;
    g_moves += moves;
    g_longest = std::max(g_longest, now_ms() - start);
}

// ---- the thread ----
// All places that show in one tree. asked: a copy of the blocks it needs, so that nobody waits for this.
inline void build(Set& set, const std::vector<Block>& asked)
{
    auto& t = set.tree;
    for (std::size_t b = 0; b < set.of.size(); ++b)
        for (int found = 0; found < 2; ++found) {
            const auto& o = set.of[b];
            t.kind.push_back(o.kind);
            t.wider.push_back(o.wider);
            t.found.push_back(found);
            set.styles.push_back(o.style[found]);
            set.faces.push_back(o.face[found]);
            for (std::size_t i = 0; i < asked[b].places.size(); ++i)
                if (asked[b].state[i] == found + 1 && t.places.size() < static_cast<std::size_t>(kPlaces)) {
                    t.places.push_back(asked[b].places[i]);
                    t.list_of.push_back(static_cast<int>(b) * 2 + found);
                    set.number_of.push_back(o.block * kInBlock + static_cast<int>(i));
                }
        }
    t.build_for(set.room);
}
// The new set is the one in use from now on. Only while the map is closed.
inline void adopt() noexcept
{
    g_set = std::exchange(g_next, {});
    const Writing w;
    g_table.set = g_set.number;
    g_table.markers = static_cast<std::uint32_t>(g_shown.size());
    g_table.lists = static_cast<std::uint32_t>(g_set.styles.size());
    put_order();
    g_table.inside_id = g_table.inside_n = g_table.goal_id = 0;
    for (std::size_t i = 0; i < g_shown.size(); ++i) {
        g_shown[i].shows = -1;
        put_entry(i, -1, 0, 0);
    }
    g_tell_state = true;
}

inline void worker_gone()
{
    g_tell_state = true; // the next tick says why
    g_gone = true;
    if (g_owner.is_me()) {
        g_owner.nobody();
        ReleaseSRWLockExclusive(&g_lock);
    }
}
inline DWORD worker(void*)
{
    std::uint64_t looked = 0;
    while (!g_quit.load()) {
        bool busy = false, open = false, soon = false;
        Set build;
        std::vector<Block> asked;
        {
            const Lock lock;
            if (g_next.number && !g_open)
                adopt();
            if (g_ask.number && !g_next.number) {
                build = std::exchange(g_ask, {});
                for (const auto& o : build.of)
                    asked.push_back(g_blocks[o.block]);
            }
            busy = ready() || g_next.number;
            if (ready()) {
                const std::uint64_t ticked = g_ticked.load(), now = GetTickCount64(); // in this order: a tick can come in between
                if (!game::map_open(g_base)) {
                    close_map();
                } else if (now - ticked >= kQuiet && now - looked >= kPause - 3) {
                    looked = now;
                    if (g_open || open_map())
                        look();
                    if (g_why)
                        close_map(); // all others back, and nothing more
                }
                open = g_open;
                soon = !open && !g_why && game::map_open(g_base);
                if (open || soon) // before the game draws the first label
                    label::take(g_base, open ? g_cam : game::find_camera(g_base));
                if (open)
                    put_box(label::find(g_base, g_cam));
            }
        }
        if (build.number) { // without the lock: it can take a tenth of a second
            const double start = now_ms();
            markers::build(build, asked);
            const Lock lock;
            g_built = now_ms() - start;
            if (!g_forget) {
                g_next = std::move(build);
                continue;
            }
        }
        WaitForSingleObject(g_wake, !busy ? INFINITE : open || soon ? kWatch : kPause);
    }
    return 0;
}

// ---- the script's events, on its thread ----
// "name":number in the payload.
inline double number_in(std::string_view p, std::string_view name) noexcept
{
    char key[24];
    std::snprintf(key, sizeof(key), "\"%.*s\":", static_cast<int>(name.size()), name.data());
    const auto at = p.find(key);
    if (at == p.npos)
        return -1;
    char text[32]{};
    p.substr(at + std::strlen(key)).copy(text, sizeof(text) - 1);
    char* end = nullptr;
    const double v = std::strtod(text, &end);
    return end == text ? (text[0] == 't' ? 1 : text[0] == 'f' ? 0 : -1) : v;
}
inline std::string_view text_in(std::string_view p) noexcept
{
    const auto a = p.find("\"d\":\"");
    const auto b = a == p.npos ? a : p.find('"', a + 5);
    return b == p.npos ? std::string_view{} : p.substr(a + 5, b - a - 5);
}
// Hexadecimal words with one space between them.
template <class F> bool words(std::string_view t, std::size_t digits, F&& f)
{
    while (!t.empty()) {
        const auto w = t.substr(0, t.find(' '));
        t.remove_prefix(std::min(t.size(), w.size() + 1));
        std::uint32_t v[3]{};
        if (w.empty() || w.size() > digits || (digits > 8 && w.size() != digits))
            return false;
        for (std::size_t i = 0; i < w.size(); ++i) {
            const char c = w[i];
            const int d = c >= '0' && c <= '9' ? c - '0' : c >= 'a' && c <= 'f' ? c - 'a' + 10 : -1;
            if (d < 0)
                return false;
            v[i / 8] = v[i / 8] << 4 | static_cast<std::uint32_t>(d);
        }
        if (!f(v))
            return false;
    }
    return true;
}

inline void off() noexcept
{
    const Lock lock;
    stop();
    g_forget = true;
    g_extra.clear();
    g_shown.clear();
    for (auto& b : g_blocks)
        b = {};
}

inline int block_in(std::string_view p) noexcept
{
    const double b = number_in(p, "block");
    return b >= 1 && b < kBlocks ? static_cast<int>(b) : 0;
}
// { block, n }: the places of a block follow, this many. 0: it is not needed any more
inline void block(std::string_view p)
{
    const Lock lock;
    const int b = block_in(p);
    const double n = number_in(p, "n");
    if (!b || !(n >= 0 && n <= kInBlock))
        return fail("the script's numbers can't be right");
    g_blocks[b] = {};
    g_blocks[b].all = static_cast<std::size_t>(n);
}
// { block, d = "xxxxxxxxyyyyyyyyzzzzzzzz ..." }: more places of it, as the bits of three floats each
inline void places(std::string_view p)
{
    const Lock lock;
    const int b = block_in(p);
    auto& to = g_blocks[b];
    if (!b || !words(text_in(p), 24, [&](const std::uint32_t* v) {
            pins::Place q;
            std::memcpy(&q.x, v, 4);
            std::memcpy(&q.y, v + 1, 4);
            std::memcpy(&q.z, v + 2, 4);
            if (to.places.size() >= to.all || !(std::fabs(q.x) < 20000 && std::fabs(q.y) < 20000 && std::fabs(q.z) < 5000))
                return false;
            to.places.push_back(q);
            return true;
        })) {
        to = {};
        fail("the script's places can't be read");
    }
}
// { block, from, d = "1221..." }: which of its places show, from this one on. A digit for each: 0 not at all, 1 to find, 2 found
inline void state(std::string_view p)
{
    const Lock lock;
    const int b = block_in(p);
    const double from = number_in(p, "from");
    auto& to = g_blocks[b];
    const auto d = text_in(p);
    if (!b || !(from >= 0 && from + static_cast<double>(d.size()) <= static_cast<double>(to.all)) || d.find_first_not_of("012") != d.npos)
        return fail("the script's changed places can't be right");
    to.state.resize(to.all);
    for (std::size_t i = 0; i < d.size(); ++i)
        to.state[static_cast<std::size_t>(from) + i] = static_cast<char>(d[i] - '0');
}
// { set, room, apart, calm, d = "block related*4096+kind style style face face ..." }: these blocks show now. room: how many markers there will be.
// The styles are those of what is to find and of what is found, 0: none of them shows.
// The faces are the numbers of pictures that these have instead, 0: none
inline void go(std::uint64_t base, std::string_view p)
{
    {
        const Lock lock;
        const double number = number_in(p, "set"), room = number_in(p, "room"), apart = number_in(p, "apart");
        if (g_why)
            stop();
        g_why = nullptr;
        g_forget = false;
        g_base = base;
        g_ask = {};
        if (!(number >= 1 && number < 4e9 && room >= 1 && room <= kMarkers))
            return fail("the script's numbers can't be right");
        std::vector<std::uint32_t> all;
        const bool fine = words(text_in(p), 8, [&](const std::uint32_t* v) { all.push_back(v[0]); return all.size() <= static_cast<std::size_t>(kBlocks) * 6; });
        for (std::size_t i = 0; fine && i + 5 < all.size(); i += 6) {
            if (!all[i] || all[i] >= static_cast<std::uint32_t>(kBlocks) || !g_blocks[all[i]].whole())
                return fail("the script's blocks are not all there");
            g_ask.of.push_back({static_cast<int>(all[i]), static_cast<int>(all[i + 1] % 4096), static_cast<int>(all[i + 1] / 4096), {all[i + 2], all[i + 3]}, {all[i + 4], all[i + 5]}});
        }
        if (!fine || all.size() % 6)
            return fail("the script's kinds of lists can't be read");
        auto& t = g_ask.tree;
        if (apart >= 0 && apart <= 100) // thousandths of the picture's width
            t.least = static_cast<float>(apart) / 1000;
        t.calm = number_in(p, "calm") == 1 && t.least > 0;
        g_ask.room = static_cast<int>(room);
        g_ask.number = static_cast<std::uint32_t>(number);
        g_table.bell = bell::open();
    }
    if (!g_wake)
        g_wake = CreateEventW(nullptr, FALSE, FALSE, nullptr);
    if (!g_thread && g_wake)
        g_thread = CreateThread(nullptr, 0, safe::thread<safe::markers, worker, worker_gone>, nullptr, 0, nullptr);
    if (g_thread)
        SetEvent(g_wake);
    else {
        const Lock lock;
        fail("Windows gave no thread");
    }
}
// { d = "id style id style ..." }: the markers for the minimap, all of them
inline void extra(std::string_view p)
{
    const Lock lock;
    close_map(); // it is closed when scripts run
    g_extra.clear();
    std::uint32_t id = 0;
    (void)words(text_in(p), 8, [&](const std::uint32_t* v) {
        if (!id)
            return (id = v[0]) != 0;
        game::Marker m;
        m.id = std::exchange(id, 0u);
        m.style = v[0];
        g_extra.push_back(m);
        return g_extra.size() < 200;
    });
}
// { style, name, pin, ink, d }: the picture for this style's markers that stand for several places.
// { face, was, one, ... } and the same: the two pictures of a face, one is that for a single place. was: the colour of the style
inline void picture(std::string_view p)
{
    const Lock lock;
    const double style = number_in(p, "style"), pin = number_in(p, "pin"), ink = number_in(p, "ink");
    constexpr std::string_view kName = "\"name\":\"";
    const auto a = p.find(kName), b = a == p.npos ? a : p.find('"', a + kName.size());
    if (!(style >= 1 && style < 4294967296.0 && pin >= 0 && pin <= 0xFFFFFF && ink >= 0 && ink <= 0xFFFFFF) || b == p.npos)
        return;
    pictures::Shape s{static_cast<std::uint32_t>(style), static_cast<std::uint32_t>(pin), static_cast<std::uint32_t>(ink), std::string(p.substr(a + kName.size(), b - a - kName.size())), std::string(text_in(p))};
    const auto add = [](const pictures::Shape& s) {
        std::erase_if(g_shapes, [&](const pictures::Shape& o) { return o.of(s); });
        if (std::none_of(g_made.begin(), g_made.end(), [&](const pictures::Made& m) { return m.from.same(s); })) // each new set of markers sends all of them again
            g_shapes.push_back(s);
    };
    if (p.find("\"face\":") != p.npos) {
        const double face = number_in(p, "face"), was = number_in(p, "was");
        constexpr std::string_view kOne = "\"one\":\"";
        const auto from = p.find(kOne), to = from == p.npos ? from : p.find('"', from + kOne.size());
        if (!(face >= 1 && face < 100000 && was >= 0 && was <= 0xFFFFFF) || to == p.npos)
            return;
        s.face = static_cast<std::uint32_t>(face);
        s.was = static_cast<std::uint32_t>(was);
        auto one = s;
        one.many = false;
        one.d = p.substr(from + kOne.size(), to - from - kOne.size());
        add(one);
    }
    add(s);
}
inline void renumber() noexcept
{
    const Writing w;
    g_table.markers = static_cast<std::uint32_t>(g_shown.size());
    for (std::size_t i = 0; i < g_shown.size(); ++i)
        put_entry(i, -1, 0, 0);
}
// { d = "id id ..." }: the script has taken these markers away. The others keep their order. No d: all of them
inline void less(std::string_view p)
{
    const Lock lock;
    close_map(); // it is closed when scripts run
    std::vector<std::uint32_t> ids;
    (void)words(text_in(p), 8, [&](const std::uint32_t* v) { ids.push_back(v[0]); return true; });
    std::sort(ids.begin(), ids.end());
    std::erase_if(g_shown, [&](const Shown& s) { return ids.empty() || std::binary_search(ids.begin(), ids.end(), s.marker.id); });
    renumber();
}
// { d = "id style id style ..." }: more markers for the supply, after all others
inline void more(std::string_view p)
{
    const Lock lock;
    close_map();
    std::uint32_t id = 0;
    if (!words(text_in(p), 8, [&](const std::uint32_t* v) {
            if (!id)
                return (id = v[0]) != 0;
            if (g_shown.size() >= static_cast<std::size_t>(kMarkers) || std::any_of(g_shown.begin(), g_shown.end(), [&](const Shown& s) { return s.marker.id == id; }))
                return false;
            Shown s;
            s.marker.id = std::exchange(id, 0u);
            s.marker.style = v[0];
            g_shown.push_back(s);
            return true;
        }))
        fail("the script's markers can't be read");
    renumber();
    if (g_wake)
        SetEvent(g_wake);
}
// { x, y }: where the destination is. Without them: there is none
inline void goal(std::string_view p)
{
    const Lock lock;
    const bool there = p.find("\"x\":") != p.npos && p.find("\"y\":") != p.npos;
    g_goal_x = there ? static_cast<float>(number_in(p, "x")) : 0;
    g_goal_y = there ? static_cast<float>(number_in(p, "y")) : 0;
}

// Every tick. tell(name, json) and log(text) are only used here.
template <class Tell, class Log> void tick(Tell&& tell, Log&& log)
{
    g_ticked = GetTickCount64();
    if (g_gone.load()) {
        if (std::exchange(g_tell_state, false)) // the script asked again
            tell("leonida_collectibles:pins_state", "{\"on\":false,\"why\":\"the add-on's part for the map stopped because of an error\"}");
        return;
    }
    if (!g_thread && !g_tell_state && g_shapes.empty())
        return;
    std::string state, line, picture;
    {
        const Lock lock;
        close_map(); // scripts run again, so the map is closing
        if (!g_shapes.empty()) { // one a tick
            const auto s = g_shapes.front();
            pictures::Made made;
            const char* why = pictures::make(s, made);
            if (!why || ++g_tries >= 100) {
                std::erase_if(g_made, [&](const pictures::Made& m) { return m.from.of(s); });
                if (!why)
                    g_made.push_back(made);
                else
                    picture = "map markers: a picture for " + s.name + ": none, " + why;
                g_shapes.erase(g_shapes.begin());
                g_tries = 0;
                if (g_shapes.empty() && !why)
                    picture = "map markers: " + std::to_string(g_made.size()) + " pictures of our own";
            }
        }
        if (std::exchange(g_tell_state, false)) {
            state = std::string("{\"set\":") + std::to_string(g_set.number) + ",\"table\":\"" + std::to_string(reinterpret_cast<std::uint64_t>(&g_table)) + "\",\"ms\":" + std::to_string(static_cast<int>(g_built)) + ",\"places\":" + std::to_string(g_set.tree.places.size()) + ",\"on\":" + (g_why ? "false" : "true") + (g_why ? std::string(",\"why\":\"") + g_why + "\"}" : "}");
            if (g_why)
                line = std::string("map markers: stopped, ") + g_why;
        }
        if (line.empty())
            line.swap(g_line);
    }
    if (!state.empty())
        tell("leonida_collectibles:pins_state", state);
    if (!line.empty())
        log(line.c_str());
    if (!picture.empty())
        log(picture.c_str());
}

inline void shut() noexcept
{
    g_quit = true;
    if (g_thread) {
        SetEvent(g_wake);
        WaitForSingleObject(g_thread, INFINITE);
        CloseHandle(g_thread);
        g_thread = nullptr;
    }
    if (!g_gone.load())
        off();
}

} // namespace addon::markers
