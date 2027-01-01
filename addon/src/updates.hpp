// The look for a newer release: one request to GitHub's public address of the latest release, at the start and every
// 30 minutes, on a thread of its own. Nothing goes online before the mod switches it on, and nothing after it is
// switched off, except once each time the player presses the button for it. It sends no data about the player, downloads nothing else and installs nothing. Any error is silent.
#pragma once
#include <windows.h>
#include <winhttp.h>

#include <atomic>
#include <cstring>

#include "logic.hpp"
#include "safe.hpp"

namespace addon::updates {

inline constexpr wchar_t kHost[] = L"api.github.com";
inline constexpr wchar_t kPath[] = L"/repos/GiggleX/LeonidaCollectibles/releases/latest";
inline constexpr DWORD kMostBytes = 256 * 1024;

inline std::atomic<bool> g_on{false};
inline HANDLE g_wake = nullptr;
// The version found last. `news` tells the script thread that there is an answer it has not passed on.
inline SRWLOCK g_lock = SRWLOCK_INIT;
inline char g_version[24] = "";
inline char g_what[kMostNews + 1] = ""; // what is new in it, see news_in
inline std::atomic<bool> g_news{false};
// The check the player asks for.
inline std::atomic<bool> g_asked{false}; // for the update thread
inline std::atomic<bool> g_busy{false}; // from the request until that thread is done with it
inline std::atomic<int> g_checked{0}; // for the script thread: 1 worked, -1 did not, 0 nothing new
inline std::uint64_t g_since = 0, g_last = 0; // script thread: the one waiting for its answer, and the last one

struct Handle {
    HINTERNET h;
    explicit Handle(HINTERNET handle) noexcept : h(handle) {}
    ~Handle() { if (h) WinHttpCloseHandle(h); }
    Handle(const Handle&) = delete;
    Handle& operator=(const Handle&) = delete;
};

inline bool look_once(char* buffer, bool asked) noexcept
{
    Handle session(WinHttpOpen(L"LeonidaCollectibles-addon", WINHTTP_ACCESS_TYPE_DEFAULT_PROXY, WINHTTP_NO_PROXY_NAME,
                               WINHTTP_NO_PROXY_BYPASS, 0));
    if (!session.h || !WinHttpSetTimeouts(session.h, 5000, 5000, 5000, 5000))
        return false;
    Handle connection(WinHttpConnect(session.h, kHost, INTERNET_DEFAULT_HTTPS_PORT, 0));
    if (!connection.h)
        return false;
    Handle request(WinHttpOpenRequest(connection.h, L"GET", kPath, nullptr, WINHTTP_NO_REFERER,
                                      WINHTTP_DEFAULT_ACCEPT_TYPES, WINHTTP_FLAG_SECURE));
    if (!request.h || (!asked && !g_on.load()))
        return false;
    if (!WinHttpSendRequest(request.h, L"Accept: application/vnd.github+json", static_cast<DWORD>(-1), WINHTTP_NO_REQUEST_DATA,
                            0, 0, 0) ||
        !WinHttpReceiveResponse(request.h, nullptr))
        return false;
    DWORD status = 0, size = sizeof(status);
    if (!WinHttpQueryHeaders(request.h, WINHTTP_QUERY_STATUS_CODE | WINHTTP_QUERY_FLAG_NUMBER, WINHTTP_HEADER_NAME_BY_INDEX,
                             &status, &size, WINHTTP_NO_HEADER_INDEX) ||
        status != 200)
        return false;
    DWORD length = 0;
    while (length < kMostBytes) {
        DWORD got = 0;
        if (!WinHttpReadData(request.h, buffer + length, kMostBytes - length, &got))
            return false;
        if (got == 0)
            break;
        length += got;
    }
    const std::string_view version = version_in({buffer, length});
    if (version.empty() || (!asked && !g_on.load()))
        return false;
    const std::string_view what = news_in({buffer, length});
    AcquireSRWLockExclusive(&g_lock);
    std::memcpy(g_what, what.data(), what.size());
    g_what[what.size()] = '\0';
    std::memcpy(g_version, version.data(), version.size());
    g_version[version.size()] = '\0';
    ReleaseSRWLockExclusive(&g_lock);
    if (g_on.load())
        g_news = true;
    return true;
}

inline bool look(bool asked) noexcept
{
    void* buffer = HeapAlloc(GetProcessHeap(), 0, kMostBytes);
    if (!buffer)
        return false;
    const bool ok = look_once(static_cast<char*>(buffer), asked);
    HeapFree(GetProcessHeap(), 0, buffer);
    return ok;
}

inline std::atomic<bool> g_gone{false}; // no more checks until the game is started again
inline void gone()
{
    g_gone = true;
    g_busy = false;
    g_checked = -1;
}
inline DWORD run(void*)
{
    std::uint64_t last = 0;
    for (;;) {
        if (g_asked.exchange(false)) {
            const std::uint64_t now = GetTickCount64();
            const bool ok = look(true);
            if (ok)
                last = now; // the next one of its own is 30 minutes away again
            g_checked = ok ? 1 : -1;
            g_busy = false;
            continue;
        }
        if (!g_on.load()) {
            WaitForSingleObject(g_wake, INFINITE);
            continue;
        }
        if (const std::uint64_t left = until_next_check(GetTickCount64(), last)) {
            WaitForSingleObject(g_wake, static_cast<DWORD>(left));
            continue;
        }
        last = GetTickCount64();
        (void)look(false);
    }
}

// Script thread. The thread is made the first time it is needed, and waits when there is nothing to do.
inline bool start() noexcept
{
    if (g_gone.load())
        return false;
    if (g_wake)
        return true;
    g_wake = CreateEventW(nullptr, FALSE, FALSE, nullptr);
    if (!g_wake)
        return false;
    if (const HANDLE thread = CreateThread(nullptr, 0, safe::thread<safe::updates, run, gone>, nullptr, 0, nullptr)) {
        SetThreadPriority(thread, THREAD_PRIORITY_BELOW_NORMAL);
        CloseHandle(thread);
        return true;
    }
    CloseHandle(g_wake);
    g_wake = nullptr;
    return false;
}

// Script thread.
inline void set(bool on) noexcept
{
    g_on = on;
    if (on ? start() : g_wake != nullptr)
        SetEvent(g_wake);
}

// Script thread. One check now, also while the regular ones are off. Nothing happens while the last one is still
// running or was asked for less than 10 seconds ago. finished() tells how it went.
inline void check_now() noexcept
{
    const std::uint64_t now = GetTickCount64();
    if (g_since || g_busy.load() || (g_last && now - g_last < kCheckGapMs))
        return;
    g_since = g_last = now;
    g_checked = 0;
    if (!start()) {
        g_checked = -1;
        return;
    }
    g_busy = true;
    g_asked = true;
    SetEvent(g_wake);
}

// Script thread, on every tick. 1 the check worked, -1 it did not, 0 there is nothing to say. Once for each check.
inline int finished() noexcept
{
    if (!g_since)
        return 0;
    int how = g_checked.exchange(0);
    if (!how && GetTickCount64() - g_since >= kCheckGiveUpMs)
        how = -1;
    if (how)
        g_since = 0;
    return how;
}

// Script thread. False when nothing was found yet.
inline bool found(char (&out)[24]) noexcept
{
    AcquireSRWLockShared(&g_lock);
    std::memcpy(out, g_version, sizeof(out));
    ReleaseSRWLockShared(&g_lock);
    return out[0] != '\0';
}
inline void what_is_new(char (&out)[kMostNews + 1]) noexcept
{
    AcquireSRWLockShared(&g_lock);
    std::memcpy(out, g_what, sizeof(out));
    ReleaseSRWLockShared(&g_lock);
}

} // namespace addon::updates
