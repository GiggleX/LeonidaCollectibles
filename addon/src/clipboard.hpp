// Puts a guide's link on the Windows clipboard when the player asks for it in the menu. It only ever writes, and never
// reads what is there. On a short thread of its own, because another program can keep the clipboard busy for a moment.
#pragma once
#include <windows.h>

#include <atomic>
#include <cstring>

#include "logic.hpp"
#include "safe.hpp"

namespace addon::clipboard {

inline std::atomic<bool> g_busy{false};
inline std::atomic<int> g_done{0}; // for the script thread: 1 copied, -1 not, 0 nothing new
inline wchar_t g_link[kMostLink + 1];
inline std::size_t g_length = 0;

inline bool put() noexcept
{
    const std::size_t bytes = (g_length + 1) * sizeof(wchar_t);
    // Windows wants a window as the owner. This one is never seen.
    const HWND owner = CreateWindowExW(0, L"STATIC", L"", 0, 0, 0, 0, 0, HWND_MESSAGE, nullptr, nullptr, nullptr);
    if (!owner)
        return false;
    bool open = false, ok = false;
    for (int i = 0; i < 20 && !(open = OpenClipboard(owner)); ++i)
        Sleep(25);
    if (open) {
        if (const HGLOBAL memory = GlobalAlloc(GMEM_MOVEABLE, bytes)) {
            if (void* to = GlobalLock(memory)) {
                std::memcpy(to, g_link, bytes);
                GlobalUnlock(memory);
                ok = EmptyClipboard() && SetClipboardData(CF_UNICODETEXT, memory);
            }
            if (!ok)
                GlobalFree(memory); // otherwise it belongs to Windows now
        }
        CloseClipboard();
    }
    DestroyWindow(owner);
    return ok;
}

inline void gone() // Windows closes the clipboard with the thread
{
    g_busy = false;
    g_done = -1;
}
inline DWORD run(void*)
{
    const bool ok = put();
    g_busy = false;
    g_done = ok ? 1 : -1;
    return 0;
}

// Script thread. False when it cannot start; otherwise g_done tells how it went.
inline bool copy(const char* link, std::size_t length) noexcept
{
    if (g_busy.exchange(true))
        return false;
    for (std::size_t i = 0; i < length; ++i)
        g_link[i] = static_cast<wchar_t>(link[i]); // plain ASCII, see link_in
    g_link[length] = L'\0';
    g_length = length;
    const HANDLE thread = CreateThread(nullptr, 0, safe::thread<safe::clipboard, run, gone>, nullptr, 0, nullptr);
    if (!thread) {
        g_busy = false;
        return false;
    }
    CloseHandle(thread);
    return true;
}

} // namespace addon::clipboard
