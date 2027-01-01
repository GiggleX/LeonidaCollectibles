// The game's open map and its markers, version 1.0.2.1 only. Reading or writing memory that is gone ends
// that one call instead of the game: on_fault has to be there first.
// Where the camera is and where a marker keeps its position: Leonida-Map-Tracker (MIT), native_map_cam.cpp and live_map_pins.h.
#pragma once
#include <windows.h>
#include <cstdint>
#include <cstring>
#include "grouping.hpp"

namespace addon::game {

constexpr std::uint64_t kMapManager = 0x74FC260, kStore = 0x7BC6828, kPointTable = 0x66E0090, kCode = 0x22DA8C0, kHub = 0x7F00518, kSelected = 0x999ABD0;
constexpr std::uint32_t kStride = 0x150, kRoom = 3300, kChannel = 0x23;
constexpr unsigned char kCodeIs[8] = {0x56, 0x48, 0x83, 0xEC, 0x30, 0x48, 0x89, 0xCE};

// 1 done, 0 the memory is gone. ReadProcessMemory would do as well, but takes 100 times as long under Wine.
extern "C" int leonida_copy(void* to, const void* from, std::size_t size);
extern "C" char leonida_copy_at, leonida_copy_gone;
#ifdef __GNUC__ // otherwise tests/msvc.asm
__asm__(".text\n.globl leonida_copy\nleonida_copy:\n  push %rdi\n  push %rsi\n  mov %rcx, %rdi\n  mov %rdx, %rsi\n  mov %r8, %rcx\n"
        ".globl leonida_copy_at\nleonida_copy_at:\n  rep movsb\n  mov $1, %eax\n  pop %rsi\n  pop %rdi\n  ret\n"
        ".globl leonida_copy_gone\nleonida_copy_gone:\n  xor %eax, %eax\n  pop %rsi\n  pop %rdi\n  ret\n");
#endif

inline bool copy(std::uint64_t at, void* out, std::size_t size) noexcept
{
    return at >= 0x10000 && at < 0x7FFFFFFF0000 && leonida_copy(out, reinterpret_cast<const void*>(at), size) == 1;
}
template <class T> bool read(std::uint64_t at, T& out) noexcept { return copy(at, &out, sizeof(T)); }
template <class T> T part(const void* from, std::size_t at) noexcept
{
    T v;
    std::memcpy(&v, static_cast<const char*>(from) + at, sizeof(T));
    return v;
}

// 1 written, 0 the old value was another one, 2 the memory is gone: on_fault then ends the call instead of the game.
extern "C" int leonida_swap8(volatile std::uint64_t* at, std::uint64_t from, std::uint64_t to);
extern "C" int leonida_swap4(volatile std::uint32_t* at, std::uint32_t from, std::uint32_t to);
extern "C" char leonida_swap8_at, leonida_swap4_at, leonida_swap_gone;
#ifdef __GNUC__
__asm__(".text\n.globl leonida_swap8\nleonida_swap8:\n  mov %rdx, %rax\n.globl leonida_swap8_at\nleonida_swap8_at:\n"
        "  lock cmpxchgq %r8, (%rcx)\n  sete %al\n  movzbl %al, %eax\n  ret\n"
        ".globl leonida_swap4\nleonida_swap4:\n  mov %edx, %eax\n.globl leonida_swap4_at\nleonida_swap4_at:\n"
        "  lock cmpxchgl %r8d, (%rcx)\n  sete %al\n  movzbl %al, %eax\n  ret\n"
        ".globl leonida_swap_gone\nleonida_swap_gone:\n  mov $2, %eax\n  ret\n");
#endif
inline LONG CALLBACK on_fault(EXCEPTION_POINTERS* e) noexcept
{
    const DWORD code = e->ExceptionRecord->ExceptionCode; // not there, not read from the disk, or the end of a stack
    if (code != EXCEPTION_ACCESS_VIOLATION && code != EXCEPTION_IN_PAGE_ERROR && code != STATUS_GUARD_PAGE_VIOLATION)
        return EXCEPTION_CONTINUE_SEARCH;
    DWORD64& at = e->ContextRecord->Rip;
    const auto is = [&](const char& label) { return at == reinterpret_cast<DWORD64>(&label); };
    if (is(leonida_copy_at))
        at = reinterpret_cast<DWORD64>(&leonida_copy_gone);
    else if (is(leonida_swap8_at) || is(leonida_swap4_at))
        at = reinterpret_cast<DWORD64>(&leonida_swap_gone);
    else
        return EXCEPTION_CONTINUE_SEARCH; // not ours
    return EXCEPTION_CONTINUE_EXECUTION;
}

inline bool catch_faults() noexcept
{
    static const bool there = AddVectoredExceptionHandler(1, on_fault) != nullptr;
    return there;
}

// Is this the game we know, at this address? Null, or why not.
inline const char* check(std::uint64_t base) noexcept
{
    unsigned char code[8];
    std::uint64_t a = 0, b = 0;
    if (!catch_faults())
        return "Windows took no handler for memory that is gone";
    if (!base || !read(base + kCode, code) || std::memcmp(code, kCodeIs, 8))
        return "the game's code is not the one it knows";
    if (!read(base + kPointTable + 0x28, a) || !read(base + kPointTable + 0x60, b) || a != base + 0x427C50 || b != base + 0x584A5A0)
        return "the game's table for points is not the one it knows";
    return nullptr;
}

inline bool map_open(std::uint64_t base) noexcept
{
    std::uint64_t map = 0;
    unsigned char open = 0;
    return base && read(base + kMapManager, map) && read(map + 0x40D, open) && open == 1;
}

// The marker the map's cursor has snapped onto, 0 for none.
inline std::uint32_t selected(std::uint64_t base) noexcept
{
    std::uint64_t at = 0;
    std::uint32_t id = 0;
    return read(base + kSelected, at) && read(at + 0x650, id) ? id : 0;
}

// The one the picture stays on while it zooms: mostly the same, but it can come earlier and go later. Seen in the game.
inline std::uint32_t anchor(std::uint64_t base) noexcept
{
    std::uint64_t map = 0;
    std::uint32_t id = 0;
    return read(base + kMapManager, map) && read(map + 0x4BC, id) ? id : 0;
}

// The camera of the open map. The same way as leonidacollectibles_mapview.luau.
inline std::uint64_t find_camera(std::uint64_t base) noexcept
{
    std::uint64_t hub = 0, buckets = 0, entry = 0, list = 0;
    std::uint32_t count = 0;
    if (!read(base + kHub, hub) || !read(hub + 0x20, buckets) || !read(hub + 0x28, count) || !count || count > 65536 || !read(buckets + kChannel % count * 8, entry))
        return 0;
    for (int i = 0; i < 32 && !list; ++i) {
        char e[0x30];
        if (!read(entry, e))
            return 0;
        if (part<std::uint32_t>(e, 0) == kChannel)
            list = part<std::uint64_t>(e, 8);
        entry = part<std::uint64_t>(e, 0x28);
    }
    for (int i = 0; i < 16 && list; ++i) {
        const std::uint64_t cam = list - 0x2B0;
        char c[0x1C4];
        unsigned char valid = 0;
        if (cam % 16 == 0 && read(cam + 0x148, c) && part<std::uint32_t>(c, 0) % 2048 < 1024 && c[0xB] == 1 && c[0xD] == 1 &&
            read(part<std::uint64_t>(c, 0x78) + 0x1ABF4, valid) && valid == 1)
            return cam;
        if (!read(list + 0x10, list))
            return 0;
    }
    return 0;
}

inline void times(const float* a, const float* b, float* r) noexcept
{
    for (int c = 0; c < 4; ++c)
        for (int i = 0; i < 4; ++i)
            r[c * 4 + i] = a[i] * b[c * 4] + a[4 + i] * b[c * 4 + 1] + a[8 + i] * b[c * 4 + 2] + a[12 + i] * b[c * 4 + 3];
}

// metre: how much of the picture's width one metre takes in the middle.
inline bool look(std::uint64_t base, std::uint64_t& cam, pins::View& v, float& metre) noexcept
{
    char c[0x1C4];
    unsigned char valid = 0;
    const auto good = [&] {
        return cam && read(cam + 0x148, c) && part<std::uint32_t>(c, 0) % 2048 < 1024 && c[0xB] == 1 && c[0xD] == 1 &&
               read(part<std::uint64_t>(c, 0x78) + 0x1ABF4, valid) && valid == 1;
    };
    if (!good()) {
        cam = find_camera(base);
        if (!good())
            return false;
    }
    const auto shown = part<std::uint64_t>(c, 0x78);
    float size[2], port[0x90];
    if (!read(shown + 0x19A44, size) || !read(shown + 0x1A4E0, port))
        return false;
    v.w = size[0];
    v.h = size[1];
    v.z = part<float>(c, 0x1C0);
    if (!(v.w >= 100 && v.w <= 16384 && v.h >= 100 && v.h <= 16384))
        return false;
    float a[16], b[16];
    times(port + 0x20, port + 0x10, a);
    times(a, port, b);
    times(port + 0x80, b, v.m);
    // The camera's centre is the middle of the picture. When it is not, the map was projected for another size.
    const float x = part<float>(c, 0x1B8), y = part<float>(c, 0x1BC);
    float mx, my, ex, ey, nx, ny;
    if (!v.project(x, y, mx, my))
        return false;
    const float w = mx * 2 * v.w, h = my * 2 * v.h;
    if (std::fabs(w - v.w) > 8 || std::fabs(h - v.h) > 8) {
        if (!(w >= 100 && w <= 16384 && h >= 100 && h <= 16384))
            return false;
        v.w = w;
        v.h = h;
    }
    if (!v.project(x, y, mx, my) || !v.project(x + 10, y, ex, ey) || !v.project(x, y + 10, nx, ny))
        return false;
    const float tall = v.h / v.w; // the map can be turned: whichever direction is longer on the screen
    metre = std::max(std::hypot(ex - mx, (ey - my) * tall), std::hypot(nx - mx, (ny - my) * tall)) / 10;
    return metre > 1e-7f && metre < 1;
}

struct Spot {
    std::uint64_t xy = 0; // two floats
    std::uint32_t z = 0;  // one
    bool operator==(const Spot&) const = default;
};
inline Spot spot(const pins::Place& p) noexcept
{
    Spot s;
    std::memcpy(&s.xy, &p.x, 8);
    std::memcpy(&s.z, &p.z, 4);
    return s;
}

struct Marker {
    std::uint32_t id = 0, style = 0;
    Spot home, now, before; // where it was when the map opened, where it is, and where it was before that
    bool fresh = false;     // it has another look that the game has not drawn yet
    bool late = false;      // the game brings its copy of the place up to date itself, and draws the marker anew then
};

// The marker's record and where its position is, when it still is the script's own point. Null, or why not.
inline const char* find(std::uint64_t base, const Marker& m, std::uint64_t& record, std::uint64_t& place) noexcept
{
    char s[0x38], r[0xD0];
    std::uint64_t store = 0, table = 0;
    std::uint32_t flag = 0;
    if (!read(base + kStore, store) || !read(store, s) || part<std::uint32_t>(s, 8) != kStride || part<std::uint32_t>(s, 12) != kRoom || !part<std::uint32_t>(s, 0x30))
        return "the game's store of markers looks different";
    const std::uint32_t i = m.id >> 8, mask = part<std::uint32_t>(s, 0x30);
    if (!m.id || i >= kRoom || !read(part<std::uint64_t>(s, 0x28) + i * 4ull, flag) || (mask & ~flag) || flag >> 31 || flag >> 24 != (m.id & 255))
        return "a marker is gone or its place has a new one";
    record = part<std::uint64_t>(s, 0) + std::uint64_t{kStride} * i;
    if ((record & 7) || !read(record + 0x80, r) || part<std::uint32_t>(r, 0x140 - 0x80) != m.id || part<std::uint32_t>(r, 0x88 - 0x80) != m.style ||
        r[0x14A - 0x80] || !(r[0x114 - 0x80] & 1))
        return "a marker is not the script's any more";
    place = part<std::uint64_t>(r, 0xB0 - 0x80);
    if (!place || (place & 15) || !read(place, table) || table != base + kPointTable)
        return "a marker is not a point";
    place += 0x10;
    return nullptr;
}

// Where it is now becomes its home. Null, or why it can't be used.
inline const char* take(std::uint64_t base, Marker& m) noexcept
{
    std::uint64_t record = 0, place = 0;
    Spot a, b;
    if (const char* why = find(base, m, record, place))
        return why;
    float x[2];
    if (!read(place, a.xy) || !read(place + 8, a.z) || !read(record + 0xD0, b.xy) || a.xy != b.xy)
        return "a marker is in two places";
    std::memcpy(x, &a.xy, 8);
    if (!(std::fabs(x[0]) < 40000 && std::fabs(x[1]) < 40000))
        return "a marker is nowhere";
    m.home = m.now = m.before = a;
    m.late = m.fresh = false;
    return nullptr;
}

// The game draws a marker with its new colour once its place and the game's copy of that differ: seen in the game. So they have to.
inline const char* renew(std::uint64_t base, Marker& m) noexcept
{
    std::uint64_t record = 0, place = 0, xy = 0;
    if (const char* why = find(base, m, record, place))
        return why;
    m.late = true;
    m.fresh = false;
    if (read(record + 0xD0, xy) && xy == m.now.xy)
        (void)leonida_swap8(reinterpret_cast<volatile std::uint64_t*>(record + 0xD0), xy, xy ^ 1);
    return nullptr;
}

// Null, or why it was not moved.
inline const char* move(std::uint64_t base, Marker& m, const Spot& to) noexcept
{
    if (m.now == to)
        return nullptr;
    std::uint64_t record = 0, place = 0;
    Spot is, copy;
    if (const char* why = find(base, m, record, place))
        return why;
    if (!read(place, is.xy) || !read(place + 8, is.z) || !read(record + 0xD0, copy.xy) || !read(record + 0xD8, copy.z))
        return "a marker can't be read";
    if (is != m.now)
        return "something else moved a marker";
    if (copy == m.now)
        m.late = false;
    if (!m.late && ((copy.xy != m.now.xy && copy.xy != m.before.xy) || (copy.z != m.now.z && copy.z != m.before.z)))
        return "the map has another place for a marker";
    const Spot from = m.now;
    if (is.z != to.z) {
        if (const int done = leonida_swap4(reinterpret_cast<volatile std::uint32_t*>(place + 8), is.z, to.z); done != 1)
            return done ? "a marker's memory was gone" : "something else moved a marker just now";
        m.before.z = from.z;
        m.now.z = to.z;
    }
    if (is.xy != to.xy) {
        if (const int done = leonida_swap8(reinterpret_cast<volatile std::uint64_t*>(place), is.xy, to.xy); done != 1)
            return done ? "a marker's memory was gone" : "something else moved a marker just now";
        m.before.xy = from.xy;
        m.now.xy = to.xy;
    }
    if (m.late || m.fresh)
        return renew(base, m);
    // The game brings its copy up to date by itself. This only saves the wait, so a miss is no trouble.
    if (!find(base, m, record, place)) {
        if (copy.z != to.z)
            (void)leonida_swap4(reinterpret_cast<volatile std::uint32_t*>(record + 0xD8), copy.z, to.z);
        if (copy.xy != to.xy)
            (void)leonida_swap8(reinterpret_cast<volatile std::uint64_t*>(record + 0xD0), copy.xy, to.xy);
    }
    return nullptr;
}

// What a marker looks like: its style, its picture with the number of that, the colour of its plate, and one more number that goes with the style.
struct Look {
    std::uint64_t picture = 0;
    std::uint32_t style = 0, key = 0, colour = 0, other = 0;
    bool operator==(const Look&) const = default;
};
inline bool looks(std::uint64_t record, Look& l) noexcept
{
    return read(record + 0x88, l.style) && read(record + 0xE0, l.picture) && read(record + 0xF4, l.colour) && read(record + 0x100, l.key) && read(record + 0x110, l.other);
}
// Null, or why not: then it looks as before. The map draws the marker anew when the picture's number is another one, so that has to come
// last: seen in the game, the other way round it sometimes kept the old picture. With another style, move() or renew() has to follow.
inline const char* wear(std::uint64_t base, Marker& m, const Look& to) noexcept
{
    std::uint64_t record = 0, place = 0;
    Look is;
    if (const char* why = find(base, m, record, place))
        return why;
    if (!looks(record, is))
        return "a marker's look can't be read";
    const auto four = [&](int at, std::uint32_t from, std::uint32_t now) { return from == now || leonida_swap4(reinterpret_cast<volatile std::uint32_t*>(record + at), from, now) == 1; };
    const auto all = [&](const Look& from, const Look& now) {
        return four(0x88, from.style, now.style) & (from.picture == now.picture || leonida_swap8(reinterpret_cast<volatile std::uint64_t*>(record + 0xE0), from.picture, now.picture) == 1) &
               four(0xF4, from.colour, now.colour) & four(0x110, from.other, now.other) & four(0x100, from.key, now.key);
    };
    if (!all(is, to)) {
        (void)all(to, is);
        return "a marker's look changed just now";
    }
    m.fresh |= is != to; // a picture alone too: the game may be reading the marker right now and keep half of each look
    m.style = to.style;
    return nullptr;
}

} // namespace addon::game
