// The optional add-on of Leonida Collectibles, a VISE plugin. It does the two things a VISE script cannot do:
// tell where the mouse is while the F3 menu is open, and look for a newer release on GitHub.
// PROTOCOL.md says how it and the script talk to each other.
#include <winsock2.h>
#include <windows.h>

#include <atomic>
#include <vise.hpp>

#include "logic.hpp"
#include "raw_mouse.hpp"
#include "updates.hpp"

namespace {

using namespace addon;

const vise_host_api_v1* g_host = nullptr;
int g_build = 0; // 0 not looked at yet, 1 right, -1 another version

// ---- the mouse ----
std::atomic<std::uint64_t> g_asked{0}; // when the script last asked for the mouse, 0 for given back
std::atomic<long> g_dx{0}, g_dy{0}, g_wheel{0};
std::atomic<std::uint32_t> g_buttons{0};
std::uint32_t g_saw = 0; // hook thread only: the buttons the game believes are down
HANDLE g_thread = nullptr;
DWORD g_thread_id = 0;
Pointer g_pointer;

bool game_in_front() noexcept
{
    DWORD pid = 0;
    const HWND front = GetForegroundWindow();
    return front && GetWindowThreadProcessId(front, &pid) && pid == GetCurrentProcessId();
}

bool mouse_wanted() noexcept
{
    return fresh(GetTickCount64(), g_asked.load()) && game_in_front();
}

LRESULT CALLBACK on_mouse(int code, WPARAM msg, LPARAM lp)
{
    if (code != HC_ACTION)
        return CallNextHookEx(nullptr, code, msg, lp);
    const auto* info = reinterpret_cast<const MSLLHOOKSTRUCT*>(lp);
    const bool wanted = mouse_wanted();
    std::uint32_t bit = 0;
    bool down = false;
    switch (msg) {
    case WM_MOUSEMOVE: {
        POINT now;
        if (!wanted || (info->flags & LLMHF_INJECTED)) // the launcher's own moves of the cursor are not the player's
            break;
        if (GetCursorPos(&now)) {
            g_dx.fetch_add(info->pt.x - now.x);
            g_dy.fetch_add(info->pt.y - now.y);
        }
        return 1;
    }
    case WM_MOUSEWHEEL:
        if (!wanted)
            break;
        g_wheel.fetch_add(static_cast<short>(HIWORD(info->mouseData)));
        return 1;
    case WM_LBUTTONDOWN: down = true; [[fallthrough]];
    case WM_LBUTTONUP: bit = 1; break;
    case WM_RBUTTONDOWN: down = true; [[fallthrough]];
    case WM_RBUTTONUP: bit = 2; break;
    case WM_MBUTTONDOWN: down = true; [[fallthrough]];
    case WM_MBUTTONUP: bit = 4; break;
    case WM_XBUTTONDOWN: down = true; [[fallthrough]];
    case WM_XBUTTONUP: bit = HIWORD(info->mouseData) == XBUTTON1 ? 8 : 16; break;
    default: break;
    }
    if (bit) {
        if (!down)
            g_buttons.fetch_and(~bit);
        else if (wanted)
            g_buttons.fetch_or(bit);
        if (keep_button(wanted, bit, down, g_saw))
            return 1;
    }
    return CallNextHookEx(nullptr, code, msg, lp);
}

HMODULE this_module(bool keep_loaded) noexcept
{
    HMODULE self = nullptr;
    GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | static_cast<DWORD>(keep_loaded ? GET_MODULE_HANDLE_EX_FLAG_PIN
                           : GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT),
                       reinterpret_cast<LPCWSTR>(&game_in_front), &self);
    return self;
}

DWORD WINAPI hook_thread(void* ready)
{
    // Windows gives a hook real pixels. Without this, GetCursorPos may answer in scaled ones and every move looks huge.
    if (const HMODULE user = GetModuleHandleW(L"user32.dll"))
        if (const auto set = reinterpret_cast<HANDLE(WINAPI*)(HANDLE)>(GetProcAddress(user, "SetThreadDpiAwarenessContext")))
            set(reinterpret_cast<HANDLE>(-4)); // per monitor, version 2
    MSG msg;
    PeekMessageW(&msg, nullptr, WM_USER, WM_USER, PM_NOREMOVE); // makes the queue WM_QUIT is posted to
    SetEvent(static_cast<HANDLE>(ready));
    g_saw = raw::buttons_down();
    const HHOOK hook = SetWindowsHookExW(WH_MOUSE_LL, on_mouse, this_module(false), 0);
    while (GetMessageW(&msg, nullptr, 0, 0) > 0)
        DispatchMessageW(&msg);
    if (hook)
        UnhookWindowsHookEx(hook);
    return 0;
}

void take_mouse()
{
    if (g_thread)
        return;
    if (!raw::g_slot_count && raw::install(&mouse_wanted))
        this_module(true); // a launcher thread can be inside our function at any time from now on
    g_dx = g_dy = g_wheel = 0;
    g_buttons = 0;
    raw::g_dx = raw::g_dy = 0;
    raw::g_count = 0;
    g_pointer = {};
    const HANDLE ready = CreateEventW(nullptr, TRUE, FALSE, nullptr);
    if (!ready)
        return;
    g_thread = CreateThread(nullptr, 0, hook_thread, ready, 0, &g_thread_id);
    if (g_thread) {
        SetThreadPriority(g_thread, THREAD_PRIORITY_HIGHEST);
        WaitForSingleObject(ready, INFINITE);
    }
    CloseHandle(ready);
}

void give_mouse_back()
{
    g_asked = 0;
    if (!g_thread)
        return;
    PostThreadMessageW(g_thread_id, WM_QUIT, 0, 0);
    WaitForSingleObject(g_thread, INFINITE);
    CloseHandle(g_thread);
    g_thread = nullptr;
}

void send_pointer()
{
    RECT client{};
    long dx = g_dx.exchange(0), dy = g_dy.exchange(0);
    const long rx = raw::g_dx.exchange(0), ry = raw::g_dy.exchange(0);
    if (raw::g_count.load()) { // what the launcher itself reads is the better source
        dx = rx;
        dy = ry;
    }
    if (!game_in_front())
        g_buttons = 0; // a release outside the game is not seen
    else if (GetClientRect(GetForegroundWindow(), &client))
        g_pointer.move(dx, dy, client.right, client.bottom);
    char text[160];
    const int n = write_pointer(text, sizeof(text), g_pointer, g_buttons.load(), g_wheel.exchange(0), dx != 0 || dy != 0);
    if (n > 0 && n < static_cast<int>(sizeof(text)))
        (void)vise::Host(g_host).emit_event("leonida_collectibles:pointer", std::string_view(text, static_cast<std::size_t>(n)));
}

// ---- what the script asks ----
bool right_build()
{
    if (g_build == 0) {
        vise_target_image_info_v1 image{};
        image.size = sizeof(image);
        if (g_host->target_image(g_host->ctx, &image) != VISE_OK)
            return false; // VISE does not know the game yet
        g_build = vise::view(image.build) == kGameBuild ? 1 : -1;
        if (g_build < 0)
            vise::Host(g_host).log(VISE_LOG_WARN, "Leonida Collectibles add-on: made for game version 1.0.2.1, staying off");
    }
    return g_build > 0;
}

void send_latest()
{
    char version[24], text[48];
    if (!updates::found(version))
        return;
    const int n = std::snprintf(text, sizeof(text), "{\"version\":\"%s\"}", version);
    (void)vise::Host(g_host).emit_event("leonida_collectibles:latest", std::string_view(text, static_cast<std::size_t>(n)));
}

void VISE_CALL on_hello(void*, vise_str_view_t, vise_str_view_t)
{
    if (!right_build())
        return;
    char text[64];
    const int n = std::snprintf(text, sizeof(text), "{\"version\":\"%s\",\"protocol\":%d}", kVersion.data(), kProtocol);
    (void)vise::Host(g_host).emit_event("leonida_collectibles:addon", std::string_view(text, static_cast<std::size_t>(n)));
}

void VISE_CALL on_mouse_on(void*, vise_str_view_t, vise_str_view_t)
{
    if (!right_build())
        return;
    g_asked = GetTickCount64();
    take_mouse();
}

void VISE_CALL on_mouse_off(void*, vise_str_view_t, vise_str_view_t)
{
    give_mouse_back();
}

void VISE_CALL on_updates_on(void*, vise_str_view_t, vise_str_view_t)
{
    if (!right_build())
        return;
    this_module(true); // the thread that looks for updates runs until the game ends
    updates::set(true);
    send_latest();
}

void VISE_CALL on_updates_off(void*, vise_str_view_t, vise_str_view_t)
{
    updates::set(false);
}

void VISE_CALL on_tick(void*, double)
{
    if (updates::g_on.load() && updates::g_news.exchange(false))
        send_latest();
    if (!g_thread)
        return;
    if (fresh(GetTickCount64(), g_asked.load()))
        send_pointer();
    else
        give_mouse_back();
}

} // namespace

VISE_PLUGIN_ENTRY(const vise_host_api_v1* host, vise_plugin_info_v1* info)
{
    vise::Host api(host);
    if (const auto ok = api.check(); ok != VISE_OK)
        return ok;
    if (!api.has_events())
        return VISE_ERR_UNAVAILABLE;
    if (const auto ok = vise::fill_info(info, "leonida-collectibles-addon", kVersion.data(), "Leonida Collectibles"); ok != VISE_OK)
        return ok;
    g_host = host;
    g_build = 0;
    const struct { std::string_view name; vise_event_fn fn; } asked[] = {
        {"leonida_collectibles:hello", &on_hello},
        {"leonida_collectibles:mouse_on", &on_mouse_on},
        {"leonida_collectibles:mouse_off", &on_mouse_off},
        {"leonida_collectibles:updates_on", &on_updates_on},
        {"leonida_collectibles:updates_off", &on_updates_off},
    };
    vise_handle_t handle{};
    for (const auto& a : asked)
        if (const auto ok = api.subscribe_event(a.name, a.fn, nullptr, &handle); ok != VISE_OK)
            return ok;
    return api.register_tick(&on_tick, nullptr, &handle);
}

VISE_PLUGIN_SHUTDOWN(const vise_host_api_v1*)
{
    updates::set(false);
    give_mouse_back();
    raw::uninstall();
}
