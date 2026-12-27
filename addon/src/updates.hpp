// The look for a newer release: one request to GitHub's public address of the latest release, at the start and every
// 30 minutes, on a thread of its own. Nothing goes online before the mod switches it on, and nothing after it is
// switched off. It sends no data about the player, downloads nothing else and installs nothing. Any error is silent.
#pragma once
#include <windows.h>
#include <winhttp.h>

#include <atomic>
#include <cstring>

#include "logic.hpp"

namespace addon::updates {

inline constexpr wchar_t kHost[] = L"api.github.com";
inline constexpr wchar_t kPath[] = L"/repos/GiggleX/LeonidaCollectibles/releases/latest";
inline constexpr DWORD kMostBytes = 256 * 1024;

inline std::atomic<bool> g_on{false};
inline std::atomic<bool> g_started{false};
inline HANDLE g_wake = nullptr;
// The version found last. `news` tells the script thread that there is an answer it has not passed on.
inline SRWLOCK g_lock = SRWLOCK_INIT;
inline char g_version[24] = "";
inline std::atomic<bool> g_news{false};

struct Handle {
    HINTERNET h;
    explicit Handle(HINTERNET handle) noexcept : h(handle) {}
    ~Handle() { if (h) WinHttpCloseHandle(h); }
    Handle(const Handle&) = delete;
    Handle& operator=(const Handle&) = delete;
};

inline void look_once(char* buffer) noexcept
{
    Handle session(WinHttpOpen(L"LeonidaCollectibles-addon", WINHTTP_ACCESS_TYPE_DEFAULT_PROXY, WINHTTP_NO_PROXY_NAME,
                               WINHTTP_NO_PROXY_BYPASS, 0));
    if (!session.h || !WinHttpSetTimeouts(session.h, 5000, 5000, 5000, 5000))
        return;
    Handle connection(WinHttpConnect(session.h, kHost, INTERNET_DEFAULT_HTTPS_PORT, 0));
    if (!connection.h)
        return;
    Handle request(WinHttpOpenRequest(connection.h, L"GET", kPath, nullptr, WINHTTP_NO_REFERER,
                                      WINHTTP_DEFAULT_ACCEPT_TYPES, WINHTTP_FLAG_SECURE));
    if (!request.h || !g_on.load())
        return;
    if (!WinHttpSendRequest(request.h, L"Accept: application/vnd.github+json", static_cast<DWORD>(-1), WINHTTP_NO_REQUEST_DATA,
                            0, 0, 0) ||
        !WinHttpReceiveResponse(request.h, nullptr))
        return;
    DWORD status = 0, size = sizeof(status);
    if (!WinHttpQueryHeaders(request.h, WINHTTP_QUERY_STATUS_CODE | WINHTTP_QUERY_FLAG_NUMBER, WINHTTP_HEADER_NAME_BY_INDEX,
                             &status, &size, WINHTTP_NO_HEADER_INDEX) ||
        status != 200)
        return;
    DWORD length = 0;
    while (length < kMostBytes) {
        DWORD got = 0;
        if (!WinHttpReadData(request.h, buffer + length, kMostBytes - length, &got))
            return;
        if (got == 0)
            break;
        length += got;
    }
    const std::string_view version = version_in({buffer, length});
    if (version.empty() || !g_on.load())
        return;
    AcquireSRWLockExclusive(&g_lock);
    std::memcpy(g_version, version.data(), version.size());
    g_version[version.size()] = '\0';
    ReleaseSRWLockExclusive(&g_lock);
    g_news = true;
}

inline DWORD WINAPI run(void*)
{
    std::uint64_t last = 0;
    for (;;) {
        if (!g_on.load()) {
            WaitForSingleObject(g_wake, INFINITE);
            continue;
        }
        if (const std::uint64_t left = until_next_check(GetTickCount64(), last)) {
            WaitForSingleObject(g_wake, static_cast<DWORD>(left));
            continue;
        }
        last = GetTickCount64();
        if (void* buffer = HeapAlloc(GetProcessHeap(), 0, kMostBytes)) {
            look_once(static_cast<char*>(buffer));
            HeapFree(GetProcessHeap(), 0, buffer);
        }
    }
}

// Script thread. The thread is made the first time the mod switches the check on, and waits while it is off.
inline void set(bool on) noexcept
{
    g_on = on;
    if (on && !g_started.load()) {
        g_wake = CreateEventW(nullptr, FALSE, FALSE, nullptr);
        if (!g_wake)
            return;
        if (const HANDLE thread = CreateThread(nullptr, 0, run, nullptr, 0, nullptr)) {
            SetThreadPriority(thread, THREAD_PRIORITY_BELOW_NORMAL);
            CloseHandle(thread);
            g_started = true;
        } else {
            CloseHandle(g_wake);
            g_wake = nullptr;
        }
    } else if (g_wake) {
        SetEvent(g_wake);
    }
}

// Script thread. False when nothing was found yet.
inline bool found(char (&out)[24]) noexcept
{
    AcquireSRWLockShared(&g_lock);
    std::memcpy(out, g_version, sizeof(out));
    ReleaseSRWLockShared(&g_lock);
    return out[0] != '\0';
}

} // namespace addon::updates
