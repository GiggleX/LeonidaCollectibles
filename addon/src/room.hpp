// The raised marker limit, experimental and off by default: game version 1.0.2.1 only. The game keeps a list of all that scripts have
// asked for, markers among it, and makes it once at its start with 2,478 entries. When the player has switched this on, the add-on
// changes the one instruction that asks for that size, before the list is made. Nothing else is changed, no file of the game either.
// The switch and what a crash left behind are in a small file beside the add-on, one for each launcher.
#pragma once
#include <windows.h>
#include <atomic>
#include <cstdio>
#include <cstring>
#include <string>
#include "game_map.hpp"
#include "room_state.hpp"

namespace addon::room {

constexpr std::uint64_t kAsks = 0x5B49F37, kList = 0x9E24D78, kSizes = 0xABBEEF0; // the instruction, the list, the game's table of sizes
constexpr unsigned char kAsksIs[5] = {0xE8, 0x04, 0x50, 0x58, 0xFF};
constexpr std::uint32_t kEntry = 0x50, kUsualSize = 2478;

inline SRWLOCK g_lock = SRWLOCK_INIT; // for g_kept and its file
inline Kept g_kept;
inline std::wstring g_file;            // empty: no name for it
inline std::uint64_t g_base = 0;       // 0: there was no early call for the right game
inline bool g_changed = false;         // this start asks for the larger list
inline bool g_early = false;           // VISE has made the early call
inline const char* g_problem = "";     // why it is switched on and not raised: "late", "other", "file", "early"
inline bool g_news = false;            // it was switched off at this start, and the player doesn't know yet
inline std::atomic<std::uint64_t> g_ticked{0};
inline std::uint64_t g_hello = 0, g_looked = 0, g_noted = 0;
inline std::uint32_t g_most = 0;

struct Lock {
    Lock() noexcept { AcquireSRWLockExclusive(&g_lock); }
    ~Lock() { ReleaseSRWLockExclusive(&g_lock); }
    Lock(const Lock&) = delete;
    Lock& operator=(const Lock&) = delete;
};

// ---- the file ----
inline void find_file(HMODULE self)
{
    wchar_t mine[1024], game[1024];
    const DWORD n = GetModuleFileNameW(self, mine, 1024), m = GetModuleFileNameW(nullptr, game, 1024);
    if (!n || n >= 1024 || !m || m >= 1024)
        return;
    std::wstring name = game, path = mine;
    name = name.substr(name.find_last_of(L"\\/") + 1);
    name = name.substr(0, name.find_last_of(L'.'));
    for (wchar_t& c : name)
        c = c >= L'A' && c <= L'Z' ? static_cast<wchar_t>(c + 32) : (c >= L'a' && c <= L'z') || (c >= L'0' && c <= L'9') || c == L'-' ? c : L'_';
    path.resize(path.find_last_of(L'.') == path.npos ? path.size() : path.find_last_of(L'.'));
    g_file = path + L"." + name + L".limit.txt";
}
inline void load() noexcept
{
    char text[128];
    DWORD n = 0;
    g_kept = {};
    const HANDLE f = CreateFileW(g_file.c_str(), GENERIC_READ, FILE_SHARE_READ, nullptr, OPEN_EXISTING, 0, nullptr);
    if (f == INVALID_HANDLE_VALUE)
        return;
    if (ReadFile(f, text, sizeof(text), &n, nullptr))
        g_kept = parse({text, n});
    CloseHandle(f);
}
// On the disk when it returns, so that a crash right after it can't lose it.
inline bool save() noexcept
{
    char text[128];
    const int n = write(text, sizeof(text), g_kept);
    if (g_file.empty() || n <= 0)
        return false;
    const HANDLE f = CreateFileW(g_file.c_str(), GENERIC_WRITE, FILE_SHARE_READ, nullptr, CREATE_ALWAYS, FILE_FLAG_WRITE_THROUGH, nullptr);
    if (f == INVALID_HANDLE_VALUE)
        return false;
    DWORD wrote = 0;
    const bool ok = WriteFile(f, text, static_cast<DWORD>(n), &wrote, nullptr) && wrote == static_cast<DWORD>(n);
    CloseHandle(f);
    return ok;
}

// ---- the change ----
extern "C" int leonida_swap16(void* at, std::uint64_t* was, const std::uint64_t* now); // 16 bytes in one step
#ifdef __GNUC__
__asm__(".text\n.globl leonida_swap16\nleonida_swap16:\n  push %rbx\n  push %rsi\n  mov %rcx, %r10\n  mov %rdx, %rsi\n"
        "  mov (%rsi), %rax\n  mov 8(%rsi), %rdx\n  mov (%r8), %rbx\n  mov 8(%r8), %rcx\n  lock cmpxchg16b (%r10)\n  sete %al\n  movzbl %al, %eax\n"
        "  pop %rsi\n  pop %rbx\n  ret\n");
#endif

// "How large?" becomes the answer. All five bytes in one step, so the game can never run half of it. Null, or why not.
inline const char* change(std::uint64_t base, std::uint32_t size) noexcept
{
    const std::uint64_t at = base + kAsks, block = at & ~15ull;
    const std::size_t in = at & 15;
    static_assert((kAsks & 15) <= 11); // the game's image always begins at a multiple of 65,536
    alignas(16) unsigned char was[16], now[16];
    if (!game::copy(block, was, 16) || std::memcmp(was + in, kAsksIs, 5))
        return "other";
    std::memcpy(now, was, 16);
    now[in] = 0xB8; // mov eax, size
    std::memcpy(now + in + 1, &size, 4);
    DWORD before = 0;
    if (!VirtualProtect(reinterpret_cast<void*>(block), 16, PAGE_EXECUTE_READWRITE, &before))
        return "other";
    const int done = leonida_swap16(reinterpret_cast<void*>(block), reinterpret_cast<std::uint64_t*>(was), reinterpret_cast<const std::uint64_t*>(now));
    VirtualProtect(reinterpret_cast<void*>(block), 16, before, &before);
    FlushInstructionCache(GetCurrentProcess(), reinterpret_cast<void*>(block), 16);
    return done ? nullptr : "other";
}

// VISE's early call, before the game has begun. keep: the add-on has to stay in memory from now on.
inline void early(HMODULE self, std::uint64_t base, bool right_game, void (*keep)() noexcept)
{
    std::uint64_t there = 0;
    g_early = true;
    find_file(self);
    load();
    if (!g_kept.on)
        return;
    const bool go = begin(g_kept);
    if (!go) {
        g_news = true;
        (void)save();
        return;
    }
    if (!right_game || !game::catch_faults()) {
        g_problem = "other";
        return;
    }
    keep(); // the handler for faults stays with the game
    if (!game::read(base + kList, there))
        g_problem = "other";
    else if (there)
        g_problem = "late";
    else {
        g_kept.trying = true;
        if (!save()) { // without it, a crash at the start could come again and again
            g_kept.trying = false;
            g_problem = "file";
            return;
        }
        if (const char* why = change(base, kUsualSize + kMore)) {
            g_problem = why;
            g_kept.trying = false;
            (void)save();
            return;
        }
        g_changed = true;
        g_base = base;
    }
}

// The usual start of the add-on. VISE leaves the early call out while it watches the plugins folder for changes.
inline void usual(HMODULE self)
{
    if (g_early || !g_file.empty())
        return;
    find_file(self);
    load();
    if (g_kept.on)
        g_problem = "early";
}

// ---- a crash while many markers are in use ----
// VISE's shutdown is never called when a launcher closes the game, so a normal end can't be told from a crash afterwards. A serious
// fault can be seen, though: it is noted in the file at once. When the game goes on after it, the note is taken back.
inline PVOID g_guard = nullptr;
inline HANDLE g_watch = nullptr, g_fault = nullptr, g_written = nullptr;
inline DWORD g_watch_id = 0;
inline std::atomic<std::uint64_t> g_fault_at{0}, g_fault_from{0};
inline std::atomic<std::uint64_t> g_harmless[32]{}; // where faults came from that the game or another mod deals with
inline std::atomic<int> g_harmless_n{0};

inline bool serious(DWORD code) noexcept
{
    switch (code) {
    case 0xC0000005: case 0xC0000006: case 0xC000001D: case 0xC0000094: case 0xC0000096: case 0xC00000FD: case 0xC0000374: return true;
    default: return false;
    }
}
// Any thread, with as little stack as possible: there may be next to none left. The watching thread writes the file.
inline LONG CALLBACK on_serious(EXCEPTION_POINTERS* e) noexcept
{
    const DWORD64 at = e->ContextRecord->Rip;
    const auto is = [&](const char& label) { return at == reinterpret_cast<DWORD64>(&label); };
    if (!serious(e->ExceptionRecord->ExceptionCode) || is(game::leonida_copy_at) || is(game::leonida_swap8_at) || is(game::leonida_swap4_at) || GetCurrentThreadId() == g_watch_id)
        return EXCEPTION_CONTINUE_SEARCH;
    const int n = g_harmless_n.load();
    if (n >= 32)
        return EXCEPTION_CONTINUE_SEARCH; // so many of them: they are no sign of a crash here
    for (int i = 0; i < n; ++i)
        if (g_harmless[i].load() == at)
            return EXCEPTION_CONTINUE_SEARCH;
    std::uint64_t none = 0;
    if (g_fault_from.compare_exchange_strong(none, at)) { // one at a time
        g_fault_at = GetTickCount64();
        SetEvent(g_fault);
        WaitForSingleObject(g_written, 500);
    }
    return EXCEPTION_CONTINUE_SEARCH;
}
inline DWORD WINAPI watch(void*)
{
    for (;;) {
        WaitForSingleObject(g_fault, INFINITE);
        {
            const Lock lock;
            g_kept.crashed = true;
            (void)save();
        }
        SetEvent(g_written);
        while (g_ticked.load() < g_fault_at.load() + 1000) // scripts run again: the game has gone on
            Sleep(100);
        {
            const Lock lock;
            g_kept.crashed = false;
            (void)save();
        }
        const int n = g_harmless_n.load();
        if (n < 32) {
            g_harmless[n] = g_fault_from.load();
            g_harmless_n = n + 1;
        }
        ResetEvent(g_written);
        g_fault_from = 0;
    }
}
inline void guard(bool on) noexcept
{
    if (on == (g_guard != nullptr))
        return;
    if (!on) {
        RemoveVectoredExceptionHandler(g_guard);
        g_guard = nullptr;
        return;
    }
    if (!g_watch) {
        g_fault = CreateEventW(nullptr, FALSE, FALSE, nullptr);
        g_written = CreateEventW(nullptr, TRUE, FALSE, nullptr);
        g_watch = g_fault && g_written ? CreateThread(nullptr, 0, watch, nullptr, 0, &g_watch_id) : nullptr;
    }
    if (g_watch)
        g_guard = AddVectoredExceptionHandler(1, on_serious); // before all that are there now, the launcher's as well
}

// ---- on ticks ----
struct Use { std::uint32_t size = 0, used = 0; };
inline Use use(std::uint64_t at, std::uint32_t entry) noexcept
{
    std::uint64_t list = 0;
    std::uint32_t v[5];
    if (!g_base || !game::read(g_base + at, list) || !list || !game::read(list, v) || v[2] != entry)
        return {};
    return {v[3], v[4]};
}
// The list really has the size it was asked to have.
inline bool raised() noexcept { return g_changed && use(kList, kEntry).size >= kUsualSize + kMore; }

template <class Tell> void tell_room(Tell&& tell)
{
    char text[160];
    int n = 0;
    {
        const Lock lock;
        const bool up = g_kept.on && raised(); // switched off, the usual number is right again at once
        const char* why = g_kept.why == Why::start ? "start" : g_kept.why == Why::crash ? "crash" : !g_kept.on || up ? "" : *g_problem ? g_problem : g_changed ? "other" : "";
        n = std::snprintf(text, sizeof(text), "{\"on\":%s,\"raised\":%s,\"all\":%d,\"restart\":%s,\"why\":\"%s\",\"news\":%s}", g_kept.on ? "true" : "false",
                          up ? "true" : "false", up ? kRaised : kUsual, g_kept.on && !g_changed && !*why ? "true" : "false", why, g_news ? "true" : "false");
        g_news = false;
    }
    tell("leonida_collectibles:limit", std::string_view(text, static_cast<std::size_t>(n)));
}

// The script has greeted.
inline void hello() noexcept
{
    if (!g_hello)
        g_hello = GetTickCount64();
}

// The player's switch, for the next start of the game. False: it could not be kept.
inline bool set(bool on) noexcept
{
    const Lock lock;
    const Kept before = g_kept;
    choose(g_kept, on);
    if (!g_changed) // what an earlier session left behind. In this one it is still true
        g_kept.trying = g_kept.crashed = false;
    if (save())
        return true;
    g_kept = before;
    return false;
}

template <class Log> void tick(Log&& log)
{
    const std::uint64_t now = GetTickCount64();
    g_ticked = now;
    if (!g_changed || now - g_looked < 1000)
        return;
    g_looked = now;
    const Use markers = use(game::kStore, game::kStride), list = use(kList, kEntry);
    char text[200];
    if (g_kept.trying && g_hello && now - g_hello >= kSettledMs && list.size) {
        const Lock lock;
        g_kept.trying = false;
        (void)save();
        std::snprintf(text, sizeof(text), "marker limit: the game's list has %u entries, the start went well", list.size);
        log(text);
    }
    if (markers.used > kMany && raised())
        guard(true);
    else if (markers.used <= kFew)
        guard(false);
    // For the reserve: how much is in use, at most, when it has grown, and every five minutes.
    if (markers.used > g_most + 100 || (g_hello && now - g_noted >= 300000)) {
        g_most = markers.used > g_most ? markers.used : g_most;
        g_noted = now;
        std::snprintf(text, sizeof(text), "marker limit: %u of %u markers in use, at most %u, %u of %u entries in the list", markers.used, markers.size, g_most, list.used, list.size);
        log(text);
    }
}

} // namespace addon::room
