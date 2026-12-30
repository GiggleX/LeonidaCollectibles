// Shows the places in view with the script's own markers while the big map is open, and puts all of them back when it closes.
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
#include "game_map.hpp"

namespace addon::markers {

constexpr int kLists = 160, kPlaces = 8192, kMarkers = 3200;
constexpr int kMovesALook = 400;       // the rest follows at the next one
constexpr DWORD kPause = 33;           // ms between two looks
constexpr DWORD kWatch = 10;           // ms, while the map is open: is it closed again?
constexpr std::uint64_t kQuiet = 300;  // ms without a tick: scripts stand still, so nobody else makes or takes away markers

// What the script reads with vise.memory.read. version is odd while it is being written.
struct Table {
    std::uint32_t magic = 0x3150434C /* "LCP1" */, version = 0, set = 0, moving = 0, left_out = 0, markers = 0, lists = 0, places = 0;
    struct Entry { std::uint32_t id; std::int32_t list, place, first, count; } entry[kMarkers]; // place -1: it shows nothing now
    std::int32_t start[kLists]; // where each list begins in order
    std::int32_t order[kPlaces];
};
static_assert(offsetof(Table, entry) == 32 && sizeof(Table::Entry) == 20);
inline Table g_table; // stays where it is until the game ends

struct Set {
    std::uint32_t number = 0;
    int room = 0;
    bool combine = true, built = false;
    std::vector<pins::List> lists;
};
struct Shown {
    game::Marker marker;
    int list = 0, place = -1;
    bool usable = false, held = false; // held: the cursor was on it, or it is the destination
};

inline SRWLOCK g_lock = SRWLOCK_INIT; // for everything from here to the atomic ones
inline std::uint64_t g_base = 0;
inline Set g_next, g_set;             // next: still arriving
inline std::vector<Shown> g_shown;
inline std::vector<std::uint32_t> g_fixed;
inline bool g_on = false, g_open = false, g_tell_shares = false, g_tell_state = false;
inline const char* g_why = nullptr;   // why nothing is moved
inline std::uint64_t g_cam = 0;
inline pins::View g_view;
inline std::uint32_t g_held[16]{};
inline int g_holds = 0;
inline bool g_more = false;           // the last look was not finished
inline long g_looks = 0, g_moves = 0; // for one line in the log after each time the map was open
inline double g_longest = 0;
inline std::string g_line;
inline std::atomic<std::uint64_t> g_ticked{0};
inline std::atomic<bool> g_quit{false};
inline HANDLE g_thread = nullptr, g_wake = nullptr;

struct Lock {
    Lock() noexcept { AcquireSRWLockExclusive(&g_lock); }
    ~Lock() { ReleaseSRWLockExclusive(&g_lock); }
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
    g_table.entry[i] = {g_shown[i].marker.id, g_shown[i].list, place, first, count};
}

// ---- with the lock held ----
// It stands for its own place alone.
inline void put_single(std::size_t i) noexcept
{
    const auto& s = g_shown[i];
    const auto& order = g_set.lists[static_cast<std::size_t>(s.list)].order;
    const auto first = s.place < 0 ? order.end() : std::find(order.begin(), order.end(), s.place);
    const bool there = first != order.end();
    put_entry(i, s.place, there ? static_cast<int>(first - order.begin()) : 0, there);
}
inline void fail(const char* why) noexcept
{
    if (!g_why)
        g_why = why;
    g_tell_state = true;
}

inline void close_map() noexcept
{
    if (!g_open)
        return;
    const double start = now_ms();
    int back = 0, away = 0;
    const char* last = nullptr;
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
        g_table.moving = g_table.left_out = 0;
    }
    g_open = false;
    char text[280];
    std::snprintf(text, sizeof(text), "map markers: %ld looks, %ld moves, the longest look %.1f ms, %d of %d back in %.1f ms%s%s", g_looks, g_moves, g_longest, back, away, now_ms() - start, last ? ", " : "", last ? last : "");
    g_line = text;
}

inline void stop() noexcept
{
    close_map();
    g_on = false;
}

// The map has just opened: wherever the script has put its markers, that is where they go back to.
inline bool open_map()
{
    g_open = true;
    g_looks = g_moves = 0;
    g_longest = 0;
    g_cam = 0;
    g_view = {};
    g_holds = 0;
    g_more = true;
    std::fill(std::begin(g_held), std::end(g_held), 0u);
    std::size_t bad = 0;
    const char* why = nullptr;
    // Which place each one stands on, so that those already right don't move.
    std::vector<std::vector<std::pair<std::uint64_t, int>>> at(g_set.lists.size());
    for (std::size_t l = 0; l < at.size(); ++l) {
        for (std::size_t p = 0; p < g_set.lists[l].places.size(); ++p)
            at[l].push_back({game::spot(g_set.lists[l].places[p]).xy, static_cast<int>(p)});
        std::sort(at[l].begin(), at[l].end());
    }
    const Writing w;
    for (std::size_t i = 0; i < g_shown.size(); ++i) {
        auto& s = g_shown[i];
        const char* no = game::take(g_base, s.marker);
        s.place = -1;
        s.held = std::find(g_fixed.begin(), g_fixed.end(), s.marker.id) != g_fixed.end();
        const auto& a = at[static_cast<std::size_t>(s.list)];
        if (!no) {
            const auto it = std::lower_bound(a.begin(), a.end(), std::pair{s.marker.home.xy, 0});
            float x = 0;
            std::memcpy(&x, &s.marker.home.xy, 4);
            if (it != a.end() && it->first == s.marker.home.xy)
                s.place = it->second;
            else if (x < 20000) // further out it is one the script does not need now
                no = "a marker is on none of its list's places";
        }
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

inline void look()
{
    pins::View view;
    float metre = 0;
    if (!game::look(g_base, g_cam, view, metre))
        return;
    const std::uint32_t on = game::selected(g_base);
    if (on)
        for (auto& s : g_shown)
            if (s.marker.id == on && !s.held) { // it may become the destination: it stays until the map closes, the last few of them
                if (const std::uint32_t old = std::exchange(g_held[g_holds++ % 16], on))
                    for (auto& o : g_shown)
                        if (o.marker.id == old)
                            o.held = std::find(g_fixed.begin(), g_fixed.end(), old) != g_fixed.end();
                s.held = true;
                break;
            }
    if (!g_more && !std::memcmp(&view, &g_view, sizeof(view)))
        return;
    g_view = view;
    g_more = false;
    const double start = now_ms();
    int left_out = 0, moves = 0;
    static std::vector<pins::Group> want;
    static std::vector<int> mine, by_place, free_ones;
    const Writing w;
    for (std::size_t l = 0; l < g_set.lists.size() && !g_why; ++l) {
        pins::List& list = g_set.lists[l];
        mine.clear();
        for (std::size_t i = 0; i < g_shown.size(); ++i)
            if (g_shown[i].usable && g_shown[i].list == static_cast<int>(l))
                mine.push_back(static_cast<int>(i));
        by_place.assign(list.places.size(), -1);
        for (const int i : mine)
            if (const int p = g_shown[static_cast<std::size_t>(i)].place; p >= 0)
                by_place[static_cast<std::size_t>(p)] = i;
        // Held ones keep their marker, whatever the groups are.
        int holds = 0;
        for (const int i : mine)
            holds += g_shown[static_cast<std::size_t>(i)].held;
        const int share = list.share;
        list.share = std::max(0, std::min(share, static_cast<int>(mine.size())) - holds);
        list.choose(view, metre, g_set.combine, want, left_out);
        list.share = share;
        std::vector<char> kept(g_shown.size(), 0);
        std::size_t rest = 0;
        for (const auto& g : want) { // those that are there already
            const int i = by_place[static_cast<std::size_t>(g.place)];
            if (i >= 0 && !kept[static_cast<std::size_t>(i)]) {
                kept[static_cast<std::size_t>(i)] = 1;
                put_entry(static_cast<std::size_t>(i), g.place, g.first, g.count);
            } else
                want[rest++] = g;
        }
        want.resize(rest);
        for (const int i : mine) // its group may have changed since
            if (g_shown[static_cast<std::size_t>(i)].held && !kept[static_cast<std::size_t>(i)])
                put_single(static_cast<std::size_t>(i));
        const auto in_sight = [&](int place) {
            float u, v;
            const auto& p = list.places[static_cast<std::size_t>(place)];
            return view.project(p.x, p.y, u, v) && u > -pins::kNear && u < 1 + pins::kNear && v > -pins::kNear && v < 1 + pins::kNear;
        };
        // Free: first those that show nothing or are out of sight, then those whose place is combined with another one now.
        free_ones.clear();
        for (int round = 0; round < 2; ++round)
            for (const int i : mine) {
                const auto& s = g_shown[static_cast<std::size_t>(i)];
                if (!s.held && !kept[static_cast<std::size_t>(i)] && (s.place >= 0 && in_sight(s.place)) == (round == 1))
                    free_ones.push_back(i);
            }
        std::size_t used = 0;
        const auto go = [&](int i, const game::Spot& to, int place, int first, int count) {
            auto& s = g_shown[static_cast<std::size_t>(i)];
            if (const char* why = game::move(g_base, s.marker, to))
                return fail(why);
            s.place = place;
            put_entry(static_cast<std::size_t>(i), place, first, count);
            ++moves;
        };
        // First away with what must not be seen any more, so that nothing shows twice.
        std::size_t seen = free_ones.size();
        while (seen > rest && g_shown[static_cast<std::size_t>(free_ones[seen - 1])].place >= 0 && in_sight(g_shown[static_cast<std::size_t>(free_ones[seen - 1])].place) && !g_why) {
            const int i = free_ones[--seen];
            go(i, game::spot({24576.f + 32 * static_cast<float>(i % 64), 24576.f + 32 * static_cast<float>(i / 64), 0}), -1, 0, 0);
        }
        for (const auto& g : want) {
            if (used >= free_ones.size() || g_why)
                break;
            if (moves >= kMovesALook) {
                g_more = true;
                break;
            }
            go(free_ones[used++], game::spot(list.places[static_cast<std::size_t>(g.place)]), g.place, g.first, g.count);
        }
    }
    g_table.left_out = static_cast<std::uint32_t>(left_out);
    g_table.moving = !g_why;
    ++g_looks;
    g_moves += moves;
    g_longest = std::max(g_longest, now_ms() - start);
}

// ---- the thread ----
inline DWORD WINAPI worker(void*)
{
    std::uint64_t looked = 0;
    while (!g_quit.load()) {
        bool busy = false, open = false;
        Set build;
        {
            const Lock lock;
            busy = g_on && !g_why;
            if (g_next.number && !g_next.built && g_next.room > 0)
                std::swap(build, g_next);
            if (busy) {
                const std::uint64_t ticked = g_ticked.load(), now = GetTickCount64(); // in this order: a tick can come in between
                if (!game::map_open(g_base))
                    close_map();
                else if (now - ticked >= kQuiet && now - looked >= kPause - 3) {
                    looked = now;
                    if (g_open || open_map())
                        look();
                    if (g_why)
                        close_map(); // all others back, and nothing more
                }
                open = g_open;
            }
        }
        if (build.number) { // without the lock: it can take a tenth of a second
            for (auto& l : build.lists)
                l.build();
            pins::divide(build.lists, build.room, build.combine);
            build.built = true;
            const Lock lock;
            if (!g_next.number) { // no newer one has begun
                std::swap(build, g_next);
                g_tell_shares = true;
            }
        }
        WaitForSingleObject(g_wake, !busy ? INFINITE : open ? kWatch : kPause);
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
    g_next = {};
    g_set = {};
    g_shown.clear();
}

// A new set of places: { set, lists, room, combine }
inline void begin(std::uint64_t base, std::string_view p)
{
    const double set = number_in(p, "set"), lists = number_in(p, "lists"), room = number_in(p, "room");
    const Lock lock; // the set in use goes on until the markers of the new one come
    if (g_why)
        stop();
    g_base = base;
    g_next = {};
    if (!(set >= 1 && set < 4e9 && lists >= 1 && lists <= kLists && room >= 1 && room <= kMarkers))
        return fail("the script's numbers can't be right");
    g_next.number = static_cast<std::uint32_t>(set);
    g_next.combine = number_in(p, "combine") != 0;
    g_next.lists.resize(static_cast<std::size_t>(lists));
    g_next.room = -static_cast<int>(room); // below zero until all of it is here
    g_why = nullptr;
}
// { set, list, d = "xxxxxxxxyyyyyyyyzzzzzzzz ..." }: more places of a list, as the bits of three floats each
inline void places(std::string_view p)
{
    const Lock lock;
    const double list = number_in(p, "list");
    if (!g_next.number || g_next.room >= 0 || number_in(p, "set") != g_next.number)
        return;
    std::size_t all = 0;
    for (const auto& l : g_next.lists)
        all += l.places.size();
    const bool fine = list >= 1 && list <= static_cast<double>(g_next.lists.size()) && words(text_in(p), 24, [&](const std::uint32_t* v) {
        pins::Place q;
        std::memcpy(&q.x, v, 4);
        std::memcpy(&q.y, v + 1, 4);
        std::memcpy(&q.z, v + 2, 4);
        if (++all > kPlaces || !(std::fabs(q.x) < 20000 && std::fabs(q.y) < 20000 && std::fabs(q.z) < 5000))
            return false;
        g_next.lists[static_cast<std::size_t>(list) - 1].places.push_back(q);
        return true;
    });
    if (!fine) {
        g_next = {};
        fail("the script's places can't be read");
    }
}
// { set }: all places are here
inline void end(std::string_view p)
{
    {
        const Lock lock;
        if (!g_next.number || g_next.room >= 0 || number_in(p, "set") != g_next.number)
            return;
        g_next.room = -g_next.room;
    }
    if (!g_wake)
        g_wake = CreateEventW(nullptr, FALSE, FALSE, nullptr);
    if (!g_thread && g_wake)
        g_thread = CreateThread(nullptr, 0, worker, nullptr, 0, nullptr);
    if (g_thread)
        SetEvent(g_wake);
    else {
        const Lock lock;
        fail("Windows gave no thread");
    }
}
// { set, list, style, d = "id id ..." }: the markers the script made for a list
inline void made(std::string_view p)
{
    const Lock lock;
    const double list = number_in(p, "list"), style = number_in(p, "style");
    if (!g_next.built || number_in(p, "set") != g_next.number)
        return;
    if (g_set.number != g_next.number) { // the first one of this set
        stop();
        g_shown.clear();
        g_set = {};
        g_set.number = g_next.number;
    }
    if (!(list >= 1 && list <= static_cast<double>(g_next.lists.size()) && style >= 1 && style < 4294967296.0) ||
        !words(text_in(p), 8, [&](const std::uint32_t* v) {
            if (g_shown.size() >= static_cast<std::size_t>(kMarkers))
                return false;
            Shown s;
            s.marker.id = v[0];
            s.marker.style = static_cast<std::uint32_t>(style);
            s.list = static_cast<int>(list) - 1;
            g_shown.push_back(s);
            return true;
        }))
        fail("the script's markers can't be read");
}
// { set, d = "id id ..." }: go. d: those that are never moved, such as the destination
inline void go(std::string_view p)
{
    {
        const Lock lock;
        if (!g_next.built || number_in(p, "set") != g_next.number || g_set.number != g_next.number || g_shown.empty())
            return;
        const auto twice = [] {
            std::vector<std::uint32_t> ids;
            for (const auto& s : g_shown) ids.push_back(s.marker.id);
            std::sort(ids.begin(), ids.end());
            return std::adjacent_find(ids.begin(), ids.end()) != ids.end();
        };
        if (twice())
            fail("a marker is there twice");
        g_set = std::exchange(g_next, {});
        g_fixed.clear();
        (void)words(text_in(p), 8, [](const std::uint32_t* v) { g_fixed.push_back(v[0]); return g_fixed.size() < 64; });
        const Writing w;
        g_table.set = g_set.number;
        g_table.markers = static_cast<std::uint32_t>(g_shown.size());
        g_table.lists = static_cast<std::uint32_t>(g_set.lists.size());
        g_table.places = 0;
        for (std::size_t l = 0; l < g_set.lists.size(); ++l) {
            g_table.start[l] = static_cast<std::int32_t>(g_table.places);
            for (const int o : g_set.lists[l].order)
                g_table.order[g_table.places++] = o;
        }
        for (std::size_t i = 0; i < g_shown.size(); ++i)
            put_entry(i, -1, 0, 0);
        g_on = !g_why;
        g_tell_state = true;
    }
    SetEvent(g_wake);
}
// { d = "id id ..." }: only those that are never moved
inline void fixed(std::string_view p)
{
    const Lock lock;
    g_fixed.clear();
    (void)words(text_in(p), 8, [](const std::uint32_t* v) { g_fixed.push_back(v[0]); return g_fixed.size() < 64; });
}

// Every tick. tell(name, json) and log(text) are only used here.
template <class Tell, class Log> void tick(Tell&& tell, Log&& log)
{
    g_ticked = GetTickCount64();
    if (!g_thread && !g_tell_state)
        return;
    std::string shares, state, line;
    {
        const Lock lock;
        close_map(); // scripts run again, so the map is closing
        if (std::exchange(g_tell_shares, false) && g_next.built) {
            shares = "{\"set\":" + std::to_string(g_next.number) + ",\"table\":\"" + std::to_string(reinterpret_cast<std::uint64_t>(&g_table)) + "\",\"d\":\"";
            for (const auto& l : g_next.lists)
                shares += std::to_string(l.share) + " ";
            shares += "\"}";
        }
        if (std::exchange(g_tell_state, false)) {
            state = std::string("{\"set\":") + std::to_string(g_set.number) + ",\"on\":" + (g_on && !g_why ? "true" : "false") + (g_why ? std::string(",\"why\":\"") + g_why + "\"}" : "}");
            if (g_why)
                line = std::string("map markers: stopped, ") + g_why;
        }
        if (line.empty())
            line.swap(g_line);
    }
    if (!shares.empty())
        tell("leonida_collectibles:pins_shares", shares);
    if (!state.empty())
        tell("leonida_collectibles:pins_state", state);
    if (!line.empty())
        log(line.c_str());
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
    off();
}

} // namespace addon::markers
