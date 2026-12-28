// The launchers read the mouse as raw input, which a Windows mouse hook does not hold back (seen in game with VODKA
// Continued 1.1.0). This sits between the launcher's .exe and that one Windows function, in the .exe's own import
// table only, as VISE's ViceHook does for keys. While the menu has the mouse, movement is counted for the pointer and
// movement, presses and wheel are taken out.
#pragma once
#include <windows.h>
#include <delayimp.h>

#include <atomic>
#include <cstring>

#include "logic.hpp"

namespace addon::raw {

using DataFn = UINT(WINAPI*)(HRAWINPUT, UINT, LPVOID, PUINT, UINT);
using BufferFn = UINT(WINAPI*)(PRAWINPUT, PUINT, UINT);

inline std::atomic<long> g_dx{0}, g_dy{0};
inline std::atomic<unsigned long> g_count{0};
inline bool (*g_wanted)() = nullptr; // whether the menu has the mouse right now
inline std::atomic<DataFn> g_data{nullptr};
inline std::atomic<BufferFn> g_buffer{nullptr};
inline std::atomic<std::uint32_t> g_saw{0};
struct Slot { void** place; void* original; void* hook; };
inline Slot g_slots[8];
inline int g_slot_count = 0;
inline bool g_looked = false; // once is enough, also when nothing was found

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
    }
    std::uint32_t saw = g_saw.load();
    m.usButtonFlags = static_cast<USHORT>(filter_raw_buttons(wanted, m.usButtonFlags, saw));
    g_saw = saw;
    if (wanted) {
        m.lLastX = m.lLastY = 0;
        m.usFlags = MOUSE_MOVE_RELATIVE;
    }
}

inline UINT WINAPI on_data(HRAWINPUT handle, UINT command, LPVOID data, PUINT size, UINT header)
{
    const UINT got = g_data.load()(handle, command, data, size, header);
    if (data && command == RID_INPUT && got != static_cast<UINT>(-1) && got >= offsetof(RAWINPUT, data) + sizeof(RAWMOUSE))
        look_at(static_cast<RAWINPUT*>(data));
    return got;
}

inline UINT WINAPI on_buffer(PRAWINPUT data, PUINT size, UINT header)
{
    const UINT count = g_buffer.load()(data, size, header);
    if (!data || count == static_cast<UINT>(-1))
        return count;
    auto* in = data;
    for (UINT i = 0; i < count && in->header.dwSize >= sizeof(RAWINPUTHEADER); ++i) {
        look_at(in);
        in = reinterpret_cast<RAWINPUT*>(reinterpret_cast<BYTE*>(in) + ((in->header.dwSize + 7u) & ~7u));
    }
    return count;
}

inline bool write_slot(void** place, void* value) noexcept
{
    DWORD old = 0, ignored = 0;
    if (!VirtualProtect(place, sizeof(void*), PAGE_READWRITE, &old))
        return false;
    InterlockedExchangePointer(place, value);
    VirtualProtect(place, sizeof(void*), old, &ignored);
    return true;
}

inline void walk(BYTE* base, DWORD image, DWORD names_at, DWORD slots_at) noexcept
{
    if (!names_at || !slots_at || names_at >= image || slots_at >= image)
        return;
    auto* name = reinterpret_cast<const IMAGE_THUNK_DATA*>(base + names_at);
    auto* slot = reinterpret_cast<IMAGE_THUNK_DATA*>(base + slots_at);
    for (; name->u1.AddressOfData; ++name, ++slot) {
        if (IMAGE_SNAP_BY_ORDINAL(name->u1.Ordinal) || name->u1.AddressOfData + 32 >= image || g_slot_count >= 8)
            continue;
        const char* text = reinterpret_cast<const char*>(base + name->u1.AddressOfData + 2);
        void** place = reinterpret_cast<void**>(&slot->u1.Function);
        void* now = *place;
        void* hook = nullptr;
        if (!std::strcmp(text, "GetRawInputData")) {
            hook = reinterpret_cast<void*>(&on_data);
            if (now && now != hook)
                g_data = reinterpret_cast<DataFn>(now);
        } else if (!std::strcmp(text, "GetRawInputBuffer")) {
            hook = reinterpret_cast<void*>(&on_buffer);
            if (now && now != hook)
                g_buffer = reinterpret_cast<BufferFn>(now);
        }
        if (hook && now && now != hook && write_slot(place, hook))
            g_slots[g_slot_count++] = {place, now, hook};
    }
}

// Once per game start. Returns how many places were found.
inline int install(bool (*wanted)()) noexcept
{
    if (g_looked)
        return g_slot_count;
    g_looked = true;
    g_wanted = wanted;
    g_saw = buttons_down();
    auto* base = reinterpret_cast<BYTE*>(GetModuleHandleW(nullptr));
    auto* dos = reinterpret_cast<const IMAGE_DOS_HEADER*>(base);
    if (!base || dos->e_magic != IMAGE_DOS_SIGNATURE)
        return 0;
    auto* nt = reinterpret_cast<const IMAGE_NT_HEADERS*>(base + dos->e_lfanew);
    if (nt->Signature != IMAGE_NT_SIGNATURE)
        return 0;
    const DWORD image = nt->OptionalHeader.SizeOfImage;
    const auto& dirs = nt->OptionalHeader.DataDirectory;
    if (const DWORD at = dirs[IMAGE_DIRECTORY_ENTRY_IMPORT].VirtualAddress; at && at < image)
        for (auto* d = reinterpret_cast<const IMAGE_IMPORT_DESCRIPTOR*>(base + at); d->Name; ++d)
            walk(base, image, d->OriginalFirstThunk, d->FirstThunk);
    if (const DWORD at = dirs[IMAGE_DIRECTORY_ENTRY_DELAY_IMPORT].VirtualAddress; at && at < image)
        for (auto* d = reinterpret_cast<const ImgDelayDescr*>(base + at); d->rvaDLLName; ++d)
            if (d->grAttrs & 1)
                walk(base, image, d->rvaINT, d->rvaIAT);
    return g_slot_count;
}

inline void uninstall() noexcept
{
    for (int i = 0; i < g_slot_count; ++i)
        if (*g_slots[i].place == g_slots[i].hook)
            write_slot(g_slots[i].place, g_slots[i].original);
    g_slot_count = 0;
    g_looked = false;
}

} // namespace addon::raw
