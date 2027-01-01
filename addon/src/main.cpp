// The add-on of Leonida Collectibles, a VISE plugin. It does what a VISE script cannot do: tell where the mouse is while the
// F3 menu is open, show the mod's drawings while VISE's own layer is off, look for a newer release on GitHub, copy a guide's
// link, and move markers or raise their limit in the game's memory when the player has switched that on.
// PROTOCOL.md says how it and the script talk to each other.
#include <winsock2.h>
#include <initguid.h>
#include <windows.h>

#include <atomic>
#include <vise.hpp>

#include "clipboard.hpp"
#include "layer.hpp"
#include "logic.hpp"
#include "markers.hpp"
#include "raw_mouse.hpp"
#include "room.hpp"
#include "safe.hpp"
#include "updates.hpp"

namespace {

using namespace addon;

const vise_host_api_v1* g_host = nullptr;
int g_build = 0; // 0 not looked at yet, 1 right, -1 another version

// ---- how long the game waits for this ----
std::uint64_t g_script_us = 0; // script thread: spent in the script's answer to our events, in this tick

std::uint64_t now_us() noexcept
{
    LARGE_INTEGER now, second;
    QueryPerformanceCounter(&now);
    QueryPerformanceFrequency(&second);
    return static_cast<std::uint64_t>(now.QuadPart / second.QuadPart * 1000000 +
                                      now.QuadPart % second.QuadPart * 1000000 / second.QuadPart);
}

// The script's listeners run inside this call, and VISE counts their time as the add-on's.
void tell(std::string_view name, std::string_view payload) noexcept
{
    const std::uint64_t start = now_us();
    (void)vise::Host(g_host).emit_event(name, payload);
    g_script_us += now_us() - start;
}

// One line when a tick took long, at most every 10 seconds, so that a hitch can be explained from the log.
void note_slow(std::uint64_t start, const char* what) noexcept
{
    static std::uint64_t last = 0;
    const std::uint64_t now = now_us(), all = now - start;
    if (all < 5000 || (last && now - last < 10000000))
        return;
    last = now;
    char text[160];
    std::snprintf(text, sizeof(text), "Leonida Collectibles add-on: slow tick, %llu us, %llu of them in the script (%s)",
                  static_cast<unsigned long long>(all), static_cast<unsigned long long>(g_script_us), what);
    vise::Host(g_host).log(VISE_LOG_INFO, text);
}

// ---- the mouse ----
std::atomic<std::uint64_t> g_asked{0}; // when the script last asked for the mouse, 0 for given back
std::atomic<long> g_dx{0}, g_dy{0}, g_wheel{0};
std::atomic<std::uint32_t> g_buttons{0};
std::uint32_t g_saw = 0; // hook thread only: the buttons the game believes are down
// One thread for the hook. It is made once and sleeps while the menu is closed, so the game never waits for it.
HANDLE g_thread = nullptr;
HANDLE g_wake = nullptr;
std::atomic<bool> g_hook_on{false}, g_quit{false};
bool g_have = false; // script thread: the menu has the mouse
Pointer g_pointer;
Movement g_movement;
RECT g_client{}; // the game's picture, as it was last seen
// The launcher has let go of the mouse: nothing holds Windows' own cursor in the window, and the launcher reads no raw
// input. That is so after another mod switched the launcher's cursor lock off. Then nothing needs to be held back from the
// camera, so the cursor stays free and the pointer in the menu is where it is.
std::atomic<bool> g_free{false};
POINT g_cursor{}; // where Windows' cursor was on the last tick
bool g_cursor_known = false;
bool g_told_free = false; // one line in the log each time the menu takes the mouse
std::atomic<unsigned long> g_moves{0}; // how many moves the hook saw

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

// Real pixels for this thread while it lives. The game's process is not DPI aware, and Windows then gives it scaled sizes that
// do not even fit each other: a free cursor looks held.
struct RealPixels {
    using Set = HANDLE(WINAPI*)(HANDLE);
    static Set find() noexcept
    {
        const HMODULE user = GetModuleHandleW(L"user32.dll");
        return user ? reinterpret_cast<Set>(GetProcAddress(user, "SetThreadDpiAwarenessContext")) : nullptr;
    }
    inline static const Set set = find(); // once: asking takes a lock of Windows that another thread can hold for a while
    HANDLE before = set ? set(reinterpret_cast<HANDLE>(-4)) : nullptr; // per monitor, version 2
    RealPixels() = default;
    ~RealPixels() { if (before) set(before); }
    RealPixels(const RealPixels&) = delete;
    RealPixels& operator=(const RealPixels&) = delete;
};

// The two below need real pixels.
bool cursor_free() noexcept
{
    RECT held{};
    return GetClipCursor(&held) &&
           held.right - held.left >= GetSystemMetrics(SM_CXVIRTUALSCREEN) &&
           held.bottom - held.top >= GetSystemMetrics(SM_CYVIRTUALSCREEN);
}

bool in_picture(POINT at) noexcept
{
    RECT client{};
    const HWND front = GetForegroundWindow();
    return front && GetClientRect(front, &client) && ScreenToClient(front, &at) && PtInRect(&client, at);
}

LRESULT CALLBACK on_mouse(int code, WPARAM msg, LPARAM lp)
{
    if (code != HC_ACTION)
        return CallNextHookEx(nullptr, code, msg, lp);
    const auto* info = reinterpret_cast<const MSLLHOOKSTRUCT*>(lp);
    bool wanted = mouse_wanted();
    std::uint32_t bit = 0;
    bool down = false;
    switch (msg) {
    case WM_MOUSEMOVE: {
        POINT now;
        if (!wanted || (info->flags & LLMHF_INJECTED)) // the launcher's own moves of the cursor are not the player's
            break;
        g_moves.fetch_add(1);
        if (g_free.load())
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
        if (down && wanted && g_free.load() && !in_picture(info->pt)) // a click beside the game, on another window
            wanted = false;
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

// Script thread. From now on until the game ends, Windows must not take this file out of memory. Once is enough.
void stay_loaded() noexcept
{
    static bool done = false;
    if (!done)
        done = this_module(true) != nullptr;
}

// Hook thread. It can take some milliseconds, which the game must not wait for.
void hold_back_raw() noexcept
{
    static int told = -1;
    static SRWLOCK one = SRWLOCK_INIT;
    AcquireSRWLockExclusive(&one);
    struct Done { ~Done() { ReleaseSRWLockExclusive(&one); } } done;
    const std::uint64_t start = now_us();
    const int places = raw::install(&mouse_wanted);
    if (places == told)
        return;
    told = places;
    char text[160];
    std::snprintf(text, sizeof(text), "Leonida Collectibles add-on: the launcher's mouse input is held back in %d places while the menu is open (looked for %llu us)",
                  places, static_cast<unsigned long long>(now_us() - start));
    vise::Host(g_host).log(VISE_LOG_INFO, text);
}

void hook_gone() { g_hook_on = false; } // Windows takes the hook out with its thread. The menu still has its keys

DWORD hook_thread(void*)
{
    const RealPixels pixels; // Windows gives a hook real ones, and GetCursorPos has to answer in the same
    HHOOK hook = nullptr;
    MSG msg;
    while (!g_quit.load()) {
        const bool on = g_hook_on.load();
        if (on && !hook) {
            hold_back_raw(); // before the hook: Windows waits for this thread once it is in
            g_saw = raw::buttons_down();
            hook = SetWindowsHookExW(WH_MOUSE_LL, on_mouse, this_module(false), 0);
        } else if (!on && hook) {
            UnhookWindowsHookEx(hook);
            hook = nullptr;
        }
        // Windows calls the hook while this waits or looks for messages.
        MsgWaitForMultipleObjects(1, &g_wake, FALSE, INFINITE, QS_ALLINPUT);
        while (PeekMessageW(&msg, nullptr, 0, 0, PM_REMOVE))
            DispatchMessageW(&msg);
    }
    if (hook)
        UnhookWindowsHookEx(hook);
    return 0;
}

void take_mouse()
{
    if (g_have)
        return;
    if (!g_thread) {
        stay_loaded(); // the thread stays, and a launcher thread can be inside our function at any time
        if (!g_wake)
            g_wake = CreateEventW(nullptr, FALSE, FALSE, nullptr);
        if (!g_wake)
            return;
        g_quit = false;
        g_thread = CreateThread(nullptr, 0, safe::thread<safe::mouse, hook_thread, hook_gone>, nullptr, 0, nullptr);
        if (!g_thread)
            return;
        SetThreadPriority(g_thread, THREAD_PRIORITY_HIGHEST);
    }
    g_dx = g_dy = g_wheel = 0;
    g_buttons = 0;
    raw::g_dx = raw::g_dy = 0;
    raw::g_count = 0;
    g_pointer = {};
    g_movement = {};
    g_client = {};
    g_free = false;
    g_cursor_known = g_told_free = false;
    g_moves = 0;
    g_have = true;
    g_hook_on = true;
    SetEvent(g_wake);
}

// From here on the hook lets everything through, also in the moment until its thread has taken it out.
void give_mouse_back()
{
    g_asked = 0;
    if (!g_have)
        return;
    g_have = false;
    g_hook_on = false;
    SetEvent(g_wake);
}

// Only when VISE shuts the add-on down.
void end_hook_thread()
{
    give_mouse_back();
    if (!g_thread)
        return;
    g_quit = true;
    SetEvent(g_wake);
    WaitForSingleObject(g_thread, INFINITE);
    CloseHandle(g_thread);
    g_thread = nullptr;
}

// Brings g_pointer up to date. Returns whether the mouse moved.
bool move_pointer()
{
    const RealPixels pixels;
    RECT client{};
    POINT cursor{};
    long dx = g_dx.exchange(0), dy = g_dy.exchange(0);
    const long rx = raw::g_dx.exchange(0), ry = raw::g_dy.exchange(0);
    const bool seen = GetCursorPos(&cursor);
    const bool went = seen && g_cursor_known && (cursor.x != g_cursor.x || cursor.y != g_cursor.y);
    if (g_movement.raw && went && !dx && !dy) { // Windows can drop a hook without a word
        dx = cursor.x - g_cursor.x;
        dy = cursor.y - g_cursor.y;
    }
    if (seen)
        g_cursor = cursor;
    g_cursor_known = seen;
    g_movement.choose(GetTickCount64(), g_moves.exchange(0) != 0 || went, raw::g_count.exchange(0) != 0, rx, ry, dx, dy);
    const bool front = game_in_front();
    g_free = front && seen && !g_movement.raw && cursor_free();
    if (!front)
        g_buttons = 0; // a release outside the game is not seen
    else {
        if (GetClientRect(GetForegroundWindow(), &client) && client.right > 0 && client.bottom > 0)
            g_client = client;
        if (g_free.load() && ScreenToClient(GetForegroundWindow(), &cursor))
            g_pointer.set(cursor.x, cursor.y, g_client.right, g_client.bottom);
        else
            g_pointer.move(dx, dy, g_client.right, g_client.bottom);
    }
    return dx != 0 || dy != 0 || (g_free.load() && went);
}

void send_pointer()
{
    const bool moved = move_pointer();
    if (g_free.load() && !g_told_free) {
        g_told_free = true;
        vise::Host(g_host).log(VISE_LOG_INFO, "Leonida Collectibles add-on: the launcher does not hold the mouse, so the pointer follows the Windows cursor");
    }
    char text[160];
    const int n = write_pointer(text, sizeof(text), g_pointer, g_buttons.load(), g_wheel.exchange(0), moved);
    if (n > 0 && n < static_cast<int>(sizeof(text)))
        tell("leonida_collectibles:pointer", std::string_view(text, static_cast<std::size_t>(n)));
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
    char version[24], news[kMostNews + 1], text[kMostNews + 64];
    if (!updates::found(version))
        return;
    updates::what_is_new(news);
    const int n = std::snprintf(text, sizeof(text), "{\"version\":\"%s\",\"news\":\"%s\"}", version, news);
    tell("leonida_collectibles:latest", std::string_view(text, static_cast<std::size_t>(n)));
}

void VISE_CALL on_hello(void*, vise_str_view_t, vise_str_view_t)
{
    if (!right_build())
        return;
    stay_loaded(); // the thread that draws runs until the game ends
    layer::start(g_host, this_module(false));
    room::hello();
    char text[240];
    const int n = std::snprintf(text, sizeof(text), "{\"version\":\"%s\",\"protocol\":%d,\"copy_link\":true,\"check_now\":true,\"layer\":true,\"pins\":9,\"limit\":1}", kVersion.data(), kProtocol);
    tell("leonida_collectibles:addon", std::string_view(text, static_cast<std::size_t>(n)));
    room::tell_room(tell);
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

void send_copied(bool ok)
{
    tell("leonida_collectibles:copied", ok ? "{\"ok\":true}" : "{\"ok\":false}");
}

void VISE_CALL on_copy_link(void*, vise_str_view_t, vise_str_view_t payload)
{
    if (!right_build())
        return;
    char link[kMostLink + 1];
    const std::size_t length = payload.data ? link_in(vise::view(payload), link) : 0;
    stay_loaded(); // the thread that copies can still be busy when the game ends
    if (!length || !game_in_front() || !clipboard::copy(link, length))
        send_copied(false);
}

void VISE_CALL on_updates_on(void*, vise_str_view_t, vise_str_view_t)
{
    if (!right_build())
        return;
    stay_loaded(); // the thread that looks for updates runs until the game ends
    updates::set(true);
    send_latest();
}

void VISE_CALL on_updates_off(void*, vise_str_view_t, vise_str_view_t)
{
    updates::set(false);
}

void VISE_CALL on_check_now(void*, vise_str_view_t, vise_str_view_t)
{
    if (!right_build())
        return;
    stay_loaded(); // as above
    updates::check_now();
}

// ---- the markers of the open map ----
void VISE_CALL on_pins_go(void*, vise_str_view_t, vise_str_view_t payload)
{
    vise_target_image_info_v1 image{};
    image.size = sizeof(image);
    if (markers::g_gone.load()) {
        markers::g_tell_state = true; // the next tick says why
        return;
    }
    if (!right_build() || g_host->target_image(g_host->ctx, &image) != VISE_OK)
        return;
    const char* why = image.coff_timestamp != 0x6AF783D4 || image.image_size < 184995840 ? "another build of the game" : game::check(image.base_address);
    if (why) {
        const markers::Lock lock;
        markers::stop();
        return markers::fail(why);
    }
    stay_loaded(); // the thread runs until the game ends
    markers::go(image.base_address, vise::view(payload));
}
void VISE_CALL on_pins_block(void*, vise_str_view_t, vise_str_view_t payload) { if (!markers::g_gone.load()) markers::block(vise::view(payload)); }
void VISE_CALL on_pins_places(void*, vise_str_view_t, vise_str_view_t payload) { if (!markers::g_gone.load()) markers::places(vise::view(payload)); }
void VISE_CALL on_pins_shown(void*, vise_str_view_t, vise_str_view_t payload) { if (!markers::g_gone.load()) markers::state(vise::view(payload)); }
void VISE_CALL on_pins_picture(void*, vise_str_view_t, vise_str_view_t payload) { if (!markers::g_gone.load()) markers::picture(vise::view(payload)); }
void VISE_CALL on_pins_near(void*, vise_str_view_t, vise_str_view_t payload) { if (!markers::g_gone.load()) markers::extra(vise::view(payload)); }
void VISE_CALL on_pins_goal(void*, vise_str_view_t, vise_str_view_t payload) { if (!markers::g_gone.load()) markers::goal(vise::view(payload)); }
void VISE_CALL on_pins_less(void*, vise_str_view_t, vise_str_view_t payload) { if (!markers::g_gone.load()) markers::less(vise::view(payload)); }
void VISE_CALL on_pins_more(void*, vise_str_view_t, vise_str_view_t payload) { if (!markers::g_gone.load()) markers::more(vise::view(payload)); }
void VISE_CALL on_pins_off(void*, vise_str_view_t, vise_str_view_t) { if (!markers::g_gone.load()) markers::off(); }

// ---- the raised marker limit, only when the player has switched it on ----
void VISE_CALL on_limit_set(void*, vise_str_view_t, vise_str_view_t payload)
{
    const std::string_view text = payload.data ? vise::view(payload) : std::string_view{};
    const std::size_t on = text.find("\"on\"");
    if (!right_build() || on == text.npos)
        return;
    const std::string_view value = text.substr(on + 4, 8);
    if (value.find("true") != value.npos || value.find("fals") != value.npos)
        if (!room::set(value.find("true") != value.npos))
            vise::Host(g_host).log(VISE_LOG_WARN, "Leonida Collectibles add-on: marker limit: the switch can't be saved beside the add-on");
    room::tell_room(tell);
}

void send_checked(bool ok)
{
    char version[24], text[64];
    int n = std::snprintf(text, sizeof(text), "{\"ok\":false}");
    if (ok && updates::found(version))
        n = std::snprintf(text, sizeof(text), "{\"ok\":true,\"version\":\"%s\"}", version);
    tell("leonida_collectibles:checked", std::string_view(text, static_cast<std::size_t>(n)));
}

void VISE_CALL on_tick(void*, double)
{
    const std::uint64_t start = now_us();
    const char* what = "nothing new";
    g_script_us = 0;
    const auto log = [](const char* line) { vise::Host(g_host).log(VISE_LOG_INFO, (std::string("Leonida Collectibles add-on: ") + line).c_str()); };
    for (int i = 0; i < safe::kParts; ++i)
        if (const DWORD code = safe::g_fell[i].exchange(0)) {
            char text[160];
            std::snprintf(text, sizeof(text), "%s stopped because of an error (0x%08lx), until the game is started again", safe::kNames[i], static_cast<unsigned long>(code));
            log(text);
        }
    markers::tick(tell, log);
    room::tick(log);
    if (g_have) {
        if (fresh(GetTickCount64(), g_asked.load())) {
            what = "pointer";
            send_pointer();
        } else {
            what = "mouse given back";
            give_mouse_back();
        }
    }
    if (updates::g_on.load() && updates::g_news.exchange(false)) {
        what = "newest version";
        send_latest();
    }
    if (const int done = updates::finished()) {
        what = "update check";
        send_checked(done > 0);
    }
    if (const int done = clipboard::g_done.exchange(0)) {
        what = "link";
        send_copied(done > 0);
    }
    note_slow(start, what);
}

} // namespace

// Before the game has begun. VISE leaves this call out while it watches the plugins folder for changes.
VISE_PLUGIN_START_EARLY(const vise_target_image_info_v1* image)
{
    if (!image)
        return;
    const bool right = image->coff_timestamp == 0x6AF783D4 && image->image_size >= 184995840 && vise::view(image->build) == kGameBuild;
    room::early(this_module(false), image->base_address, right, &stay_loaded);
}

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
    safe::begin();
    room::usual(this_module(false));
    const struct { std::string_view name; vise_event_fn fn; } asked[] = {
        {"leonida_collectibles:hello", &on_hello},
        {"leonida_collectibles:mouse_on", &on_mouse_on},
        {"leonida_collectibles:mouse_off", &on_mouse_off},
        {"leonida_collectibles:copy_link", &on_copy_link},
        {"leonida_collectibles:check_now", &on_check_now},
        {"leonida_collectibles:pins_block", &on_pins_block},
        {"leonida_collectibles:pins_places", &on_pins_places},
        {"leonida_collectibles:pins_shown", &on_pins_shown},
        {"leonida_collectibles:pins_go", &on_pins_go},
        {"leonida_collectibles:pins_more", &on_pins_more},
        {"leonida_collectibles:pins_less", &on_pins_less},
        {"leonida_collectibles:pins_picture", &on_pins_picture},
        {"leonida_collectibles:pins_near", &on_pins_near},
        {"leonida_collectibles:pins_goal", &on_pins_goal},
        {"leonida_collectibles:pins_off", &on_pins_off},
        {"leonida_collectibles:limit_set", &on_limit_set},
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
    markers::shut();
    layer::stop();
    updates::set(false);
    end_hook_thread();
    raw::uninstall();
}
