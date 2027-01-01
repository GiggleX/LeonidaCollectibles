// The launchers read the mouse as raw input, which a Windows mouse hook does not hold back (seen in game with VODKA
// Continued 1.1.0). This sits between the launcher's .exe and that one Windows function, in the .exe's own import
// table, as VISE's ViceHook does for keys. The same goes for the DLLs right beside the .exe: Tequila's native version reads
// the mouse in tequila_native.dll.
// TrueKeys, which is also a part of Darner's native version (darner_native.dll), looks the function up itself and keeps its
// address in a variable (GET_RAW in its public source). An import table says nothing about that, so the variable is changed. While the menu has the mouse, movement is counted for the pointer and
// movement, presses and wheel are taken out.
#pragma once
#include <windows.h>
#include <delayimp.h>
#include <psapi.h>

#include <atomic>
#include <cstring>
#include <utility>

#include "logic.hpp"

namespace addon::raw {

using DataFn = UINT(WINAPI*)(HRAWINPUT, UINT, LPVOID, PUINT, UINT);
using BufferFn = UINT(WINAPI*)(PRAWINPUT, PUINT, UINT);

inline std::atomic<long> g_dx{0}, g_dy{0};
inline std::atomic<unsigned long> g_count{0};
inline bool (*g_wanted)() = nullptr; // whether the menu has the mouse right now
inline std::atomic<bool> g_seen{false}; // whether movement ever came through here while the menu had the mouse
inline std::atomic<std::uint32_t> g_saw{0};
// Every place has a function of its own that goes on to what was there. One for all could go round in a circle: another mod's
// function in one place can call on through a second place.
struct Slot { void** place; std::atomic<void*> original; void* hook; };
inline constexpr int kSlots = 16;
inline Slot g_slots[kSlots];
inline int g_slot_count = 0;
inline int g_looks = 0;

// A button that is down already was pressed in the game, so its release belongs to the game too.
inline std::uint32_t buttons_down() noexcept
{
    constexpr struct { int key; std::uint32_t bit; } all[] = {
        {VK_LBUTTON, 1}, {VK_RBUTTON, 2}, {VK_MBUTTON, 4}, {VK_XBUTTON1, 8}, {VK_XBUTTON2, 16}};
    std::uint32_t down = 0;
    for (const auto& b : all)
        if (GetAsyncKeyState(b.key) < 0)
            down |= b.bit;
    return down;
}

inline void look_at(RAWINPUT* in) noexcept
{
    if (in->header.dwType != RIM_TYPEMOUSE || in->header.dwSize < offsetof(RAWINPUT, data) + sizeof(RAWMOUSE))
        return;
    RAWMOUSE& m = in->data.mouse;
    const bool wanted = g_wanted();
    if (wanted && !(m.usFlags & MOUSE_MOVE_ABSOLUTE) && (m.lLastX || m.lLastY)) {
        g_dx.fetch_add(m.lLastX);
        g_dy.fetch_add(m.lLastY);
        g_count.fetch_add(1);
        g_seen = true;
    }
    std::uint32_t saw = g_saw.load();
    m.usButtonFlags = static_cast<USHORT>(filter_raw_buttons(wanted, m.usButtonFlags, saw));
    g_saw = saw;
    if (wanted) {
        m.lLastX = m.lLastY = 0;
        m.usFlags = MOUSE_MOVE_RELATIVE;
    }
}

// One place can lead to another one, and so here twice in one call: only the outer one looks at what came.
// The same place twice in one call is a circle: another mod's function was put over ours and ours leads to it again, which would only end
// with the stack. Windows' own function is asked then, and if even that one leads back here, the answer is an error.
inline const DWORD g_tls = TlsAlloc();
inline std::atomic<DataFn> g_windows_data{nullptr};
inline std::atomic<BufferFn> g_windows_buffer{nullptr};
inline std::atomic<unsigned long> g_circles{0};
enum class Way { on, windows, none };
struct Inside {
    DWORD error = GetLastError(); // the caller may ask for it, and TlsGetValue changes it
    Inside* first = g_tls == TLS_OUT_OF_INDEXES ? nullptr : static_cast<Inside*>(TlsGetValue(g_tls));
    bool outer = !first;
    std::uint32_t inside = 0; // of the first one: the places this call is in
    bool asked_windows = false;
    const std::uint32_t bit;
    Way way = Way::on;
    explicit Inside(int slot) noexcept : bit(1u << slot)
    {
        if (outer) {
            first = this;
            if (g_tls != TLS_OUT_OF_INDEXES)
                TlsSetValue(g_tls, this);
        }
        if (first->inside & bit) {
            way = first->asked_windows ? Way::none : Way::windows;
            first->asked_windows = true;
            g_circles.fetch_add(1);
        }
        first->inside |= bit;
        SetLastError(error);
    }
    ~Inside()
    {
        if (way == Way::on)
            first->inside &= ~bit;
        else if (way == Way::windows)
            first->asked_windows = false;
        if (outer && g_tls != TLS_OUT_OF_INDEXES)
            TlsSetValue(g_tls, nullptr);
        SetLastError(error);
    }
    Inside(const Inside&) = delete;
    Inside& operator=(const Inside&) = delete;
};
// Where this call goes on. Null: nowhere.
template <class Fn> Fn next_of(const Inside& in, int slot, Fn windows) noexcept
{
    return in.way == Way::on ? reinterpret_cast<Fn>(g_slots[slot].original.load()) : in.way == Way::windows ? windows : nullptr;
}

template <int I> UINT WINAPI on_data(HRAWINPUT handle, UINT command, LPVOID data, PUINT size, UINT header)
{
    Inside in(I);
    const DataFn next = next_of(in, I, g_windows_data.load());
    if (!next) {
        in.error = ERROR_INVALID_FUNCTION;
        return static_cast<UINT>(-1);
    }
    const UINT got = next(handle, command, data, size, header);
    in.error = GetLastError();
    if (in.outer && data && command == RID_INPUT && got != static_cast<UINT>(-1) && got >= offsetof(RAWINPUT, data) + sizeof(RAWKEYBOARD))
        look_at(static_cast<RAWINPUT*>(data));
    return got;
}

template <int I> UINT WINAPI on_buffer(PRAWINPUT data, PUINT size, UINT header)
{
    Inside in(I);
    const BufferFn next = next_of(in, I, g_windows_buffer.load());
    if (!next) {
        in.error = ERROR_INVALID_FUNCTION;
        return static_cast<UINT>(-1);
    }
    const UINT count = next(data, size, header);
    in.error = GetLastError();
    if (!in.outer || !data || count == static_cast<UINT>(-1))
        return count;
    auto* one = data;
    for (UINT i = 0; i < count && one->header.dwSize >= sizeof(RAWINPUTHEADER); ++i) {
        look_at(one);
        one = reinterpret_cast<RAWINPUT*>(reinterpret_cast<BYTE*>(one) + ((one->header.dwSize + 7u) & ~7u));
    }
    return count;
}

struct Hooks { void* data[kSlots]; void* buffer[kSlots]; };
template <int... I> Hooks make_hooks(std::integer_sequence<int, I...>) noexcept
{
    return {{reinterpret_cast<void*>(&on_data<I>)...}, {reinterpret_cast<void*>(&on_buffer<I>)...}};
}
inline const Hooks g_hooks = make_hooks(std::make_integer_sequence<int, kSlots>{});

inline bool ours(const void* f) noexcept
{
    for (int i = 0; i < kSlots; ++i)
        if (f == g_hooks.data[i] || f == g_hooks.buffer[i])
            return true;
    return false;
}

// Puts one of ours in the place, if now is still there.
inline void take(void** place, void* now, bool buffer) noexcept
{
    int i = 0;
    while (i < g_slot_count && g_slots[i].place != place) // one that was taken before and has been written again since
        ++i;
    if (!now || ours(now) || i >= kSlots)
        return;
    // Something else was put over ours, and it most likely calls ours. With that as our original, the two would call each other for ever.
    // Only when our original is back (somebody put it back) do we go in again.
    if (i < g_slot_count && now != g_slots[i].original.load())
        return;
    void* const hook = buffer ? g_hooks.buffer[i] : g_hooks.data[i];
    DWORD old = 0, ignored = 0;
    if (!VirtualProtect(place, sizeof(void*), PAGE_READWRITE, &old))
        return;
    g_slots[i].original = now; // before anyone can come through
    const bool done = InterlockedCompareExchangePointer(place, hook, now) == now;
    VirtualProtect(place, sizeof(void*), old, &ignored);
    if (!done)
        return;
    g_slots[i].place = place;
    g_slots[i].hook = hook;
    if (i == g_slot_count)
        ++g_slot_count;
}

inline void walk(BYTE* base, DWORD image, DWORD names_at, DWORD slots_at) noexcept
{
    if (!names_at || !slots_at || names_at >= image || slots_at >= image)
        return;
    auto* name = reinterpret_cast<const IMAGE_THUNK_DATA*>(base + names_at);
    auto* slot = reinterpret_cast<IMAGE_THUNK_DATA*>(base + slots_at);
    for (; name->u1.AddressOfData; ++name, ++slot) {
        if (IMAGE_SNAP_BY_ORDINAL(name->u1.Ordinal) || name->u1.AddressOfData + 32 >= image)
            continue;
        const char* text = reinterpret_cast<const char*>(base + name->u1.AddressOfData + 2);
        void** place = reinterpret_cast<void**>(&slot->u1.Function);
        if (!std::strcmp(text, "GetRawInputData"))
            take(place, *place, false);
        else if (!std::strcmp(text, "GetRawInputBuffer"))
            take(place, *place, true);
    }
}

inline const IMAGE_NT_HEADERS* headers(const BYTE* base) noexcept
{
    auto* dos = reinterpret_cast<const IMAGE_DOS_HEADER*>(base);
    if (!base || dos->e_magic != IMAGE_DOS_SIGNATURE)
        return nullptr;
    auto* nt = reinterpret_cast<const IMAGE_NT_HEADERS*>(base + dos->e_lfanew);
    return nt->Signature == IMAGE_NT_SIGNATURE ? nt : nullptr;
}

// The import tables of one module.
inline void look_into(BYTE* base) noexcept
{
    const auto* nt = headers(base);
    if (!nt)
        return;
    const DWORD image = nt->OptionalHeader.SizeOfImage;
    const auto& dirs = nt->OptionalHeader.DataDirectory;
    if (const DWORD at = dirs[IMAGE_DIRECTORY_ENTRY_IMPORT].VirtualAddress; at && at < image)
        for (auto* d = reinterpret_cast<const IMAGE_IMPORT_DESCRIPTOR*>(base + at); d->Name; ++d)
            walk(base, image, d->OriginalFirstThunk, d->FirstThunk);
    if (const DWORD at = dirs[IMAGE_DIRECTORY_ENTRY_DELAY_IMPORT].VirtualAddress; at && at < image)
        for (auto* d = reinterpret_cast<const ImgDelayDescr*>(base + at); d->rvaDLLName; ++d)
            if (d->grAttrs & 1)
                walk(base, image, d->rvaINT, d->rvaIAT);
}

// Addresses that the module looked up itself and keeps, in the data it can write to.
inline void look_at_kept(BYTE* base) noexcept
{
    const auto* nt = headers(base);
    const HMODULE user = GetModuleHandleW(L"user32.dll"), win = GetModuleHandleW(L"win32u.dll");
    const auto find = [](HMODULE m, const char* name) { return m ? reinterpret_cast<void*>(GetProcAddress(m, name)) : nullptr; };
    void* const data[] = {find(user, "GetRawInputData"), find(win, "NtUserGetRawInputData")};
    void* const buffer[] = {find(user, "GetRawInputBuffer"), find(win, "NtUserGetRawInputBuffer")};
    if (!nt)
        return;
    const auto* s = IMAGE_FIRST_SECTION(nt);
    for (WORD i = 0; i < nt->FileHeader.NumberOfSections; ++i, ++s) {
        const DWORD image = nt->OptionalHeader.SizeOfImage;
        if (!(s->Characteristics & IMAGE_SCN_MEM_WRITE) || (s->Characteristics & IMAGE_SCN_MEM_EXECUTE) || s->VirtualAddress >= image)
            continue;
        BYTE* at = base + s->VirtualAddress;
        BYTE* const end = at + (s->Misc.VirtualSize < image - s->VirtualAddress ? s->Misc.VirtualSize : image - s->VirtualAddress);
        while (at < end) {
            MEMORY_BASIC_INFORMATION info{};
            if (!VirtualQuery(at, &info, sizeof(info)))
                return;
            BYTE* stop = static_cast<BYTE*>(info.BaseAddress) + info.RegionSize;
            if (stop > end)
                stop = end;
            const bool plain = info.State == MEM_COMMIT && (info.Protect == PAGE_READWRITE || info.Protect == PAGE_WRITECOPY);
            // Read as from another process: that fails instead of crashing if the launcher locks the page meanwhile.
            void* part[1024];
            for (SIZE_T got = 0; plain && at < stop; at += sizeof(part)) {
                const SIZE_T most = static_cast<SIZE_T>(stop - at) < sizeof(part) ? static_cast<SIZE_T>(stop - at) : sizeof(part);
                if (!ReadProcessMemory(GetCurrentProcess(), at, part, most, &got))
                    continue;
                for (SIZE_T n = 0; n < got / sizeof(void*); ++n)
                    if (void* const now = part[n]; now) {
                        if (now == data[0] || now == data[1])
                            take(reinterpret_cast<void**>(at) + n, now, false);
                        else if (now == buffer[0] || now == buffer[1])
                            take(reinterpret_cast<void**>(at) + n, now, true);
                    }
            }
            at = stop;
        }
    }
}

// Only the launcher's own files are searched for kept addresses. A mod can keep one for something else than calling it.
inline bool of_a_mod(const wchar_t* path) noexcept
{
    const wchar_t *name = wcsrchr(path, L'\\'), *end = wcsrchr(path, L'.');
    name = name ? name + 1 : path;
    return !_wcsnicmp(name, L"vise", 4) || !_wcsnicmp(name, L"vicehook", 8) || !_wcsnicmp(name, L"xinput", 6) || (end && !_wcsicmp(end, L".asi"));
}
// TrueKeys on its own takes the name of this file of the game, which need not lie beside the launcher.
inline bool of_truekeys(const wchar_t* path) noexcept
{
    const wchar_t* name = wcsrchr(path, L'\\');
    return !_wcsicmp(name ? name + 1 : path, L"amd_fidelityfx_loader_xbox.dll");
}

inline bool same_folder(const wchar_t* a, const wchar_t* b) noexcept
{
    const wchar_t *x = wcsrchr(a, L'\\'), *y = wcsrchr(b, L'\\');
    return x && y && x - a == y - b && !_wcsnicmp(a, b, static_cast<std::size_t>(x - a));
}

// Always on the same thread. Looks again each time the menu opens until movement has come through here once: a launcher can
// load a file or look the function up later. Returns how many places were found.
inline int install(bool (*wanted)()) noexcept
{
    if (g_seen.load() || g_looks >= 20)
        return g_slot_count;
    if (g_looks++ == 0) {
        g_wanted = wanted;
        g_saw = buttons_down();
        if (const HMODULE user = GetModuleHandleW(L"user32.dll")) {
            g_windows_data = reinterpret_cast<DataFn>(GetProcAddress(user, "GetRawInputData"));
            g_windows_buffer = reinterpret_cast<BufferFn>(GetProcAddress(user, "GetRawInputBuffer"));
        }
    }
    const HMODULE exe = GetModuleHandleW(nullptr);
    HMODULE self = nullptr;
    GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT, reinterpret_cast<LPCWSTR>(&g_slots), &self);
    look_into(reinterpret_cast<BYTE*>(exe));
    look_at_kept(reinterpret_cast<BYTE*>(exe));
    static wchar_t home[1024], path[1024];
    static HMODULE all[1024];
    const DWORD n = GetModuleFileNameW(exe, home, 1024);
    DWORD bytes = 0;
    if (!n || n >= 1024 || !K32EnumProcessModules(GetCurrentProcess(), all, sizeof(all), &bytes))
        return g_slot_count;
    const DWORD count = (bytes < sizeof(all) ? bytes : static_cast<DWORD>(sizeof(all))) / sizeof(HMODULE);
    for (DWORD i = 0; i < count; ++i) {
        HMODULE held = nullptr; // so that it stays while we look
        if (all[i] == exe || all[i] == self || !GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS, reinterpret_cast<LPCWSTR>(all[i]), &held))
            continue;
        const int before = g_slot_count;
        const DWORD m = GetModuleFileNameW(held, path, 1024);
        if (m && m < 1024) {
            const bool beside = same_folder(home, path);
            if (beside)
                look_into(reinterpret_cast<BYTE*>(held));
            if ((beside && !of_a_mod(path)) || of_truekeys(path))
                look_at_kept(reinterpret_cast<BYTE*>(held));
        }
        if (g_slot_count == before) // one with our function in it is never let go
            FreeLibrary(held);
    }
    return g_slot_count;
}

inline void uninstall() noexcept
{
    for (int i = 0; i < g_slot_count; ++i) {
        DWORD old = 0, ignored = 0;
        if (!VirtualProtect(g_slots[i].place, sizeof(void*), PAGE_READWRITE, &old))
            continue;
        InterlockedCompareExchangePointer(g_slots[i].place, g_slots[i].original.load(), g_slots[i].hook);
        VirtualProtect(g_slots[i].place, sizeof(void*), old, &ignored);
    }
    g_looks = 0; // the places and their originals stay: a thread can still be on its way through, and another mod's function may still lead here
    g_seen = false;
}

} // namespace addon::raw
