// Shows the mod's drawings while VISE's own layer is off (frame_gen_compat = auto or safe). VISE then keeps a list of what the
// scripts draw for whoever asks. A thread of its own asks, takes this mod's part and shows it in a window over the game.
// It hooks nothing in the game's graphics.
#pragma once
#include <atomic>
#include <cstdarg>
#include <memory>
#include <vise.hpp>

#include "window.hpp"

namespace addon::layer {

inline const vise_host_api_v1* g_host = nullptr;
inline HINSTANCE g_self = nullptr;
inline HANDLE g_thread = nullptr;
inline std::atomic<bool> g_stop{false};

#ifdef __GNUC__
inline void say(const char* format, ...) __attribute__((format(printf, 1, 2)));
#endif
inline void say(const char* format, ...)
{
    char text[400];
    int n = std::snprintf(text, sizeof(text), "Leonida Collectibles add-on: ");
    va_list args;
    va_start(args, format);
    std::vsnprintf(text + n, sizeof(text) - static_cast<std::size_t>(n), format, args);
    va_end(args);
    vise::Host(g_host).log(VISE_LOG_INFO, text);
}

inline double now_ms()
{
    LARGE_INTEGER now, second;
    QueryPerformanceCounter(&now);
    QueryPerformanceFrequency(&second);
    return static_cast<double>(now.QuadPart) * 1000.0 / static_cast<double>(second.QuadPart);
}

// The game's window: the largest ordinary one of this process.
struct Search { HWND best = nullptr; LONGLONG area = 0; };
inline BOOL CALLBACK look(HWND h, LPARAM lp)
{
    DWORD pid = 0;
    RECT r{};
    GetWindowThreadProcessId(h, &pid);
    constexpr LONG_PTR helper = WS_EX_TOOLWINDOW | WS_EX_LAYERED | WS_EX_TRANSPARENT | WS_EX_NOACTIVATE;
    if (pid != GetCurrentProcessId() || !IsWindowVisible(h) || IsIconic(h) || (GetWindowLongPtrW(h, GWL_EXSTYLE) & helper) || !GetClientRect(h, &r) || r.right < 320 || r.bottom < 200)
        return TRUE;
    auto& s = *reinterpret_cast<Search*>(lp);
    if (const LONGLONG area = static_cast<LONGLONG>(r.right) * r.bottom; area > s.area) {
        s.area = area;
        s.best = h;
    }
    return TRUE;
}

inline int screen_hz(HWND game)
{
    MONITORINFOEXW m{};
    m.cbSize = sizeof(m);
    DEVMODEW d{};
    d.dmSize = sizeof(d);
    if (GetMonitorInfoW(MonitorFromWindow(game, MONITOR_DEFAULTTONEAREST), &m) && EnumDisplaySettingsW(m.szDevice, ENUM_CURRENT_SETTINGS, &d) && d.dmDisplayFrequency >= 24 && d.dmDisplayFrequency <= 1000)
        return static_cast<int>(d.dmDisplayFrequency);
    return 60;
}

inline void VISE_CALL measure(void* ctx, const char* text, uint32_t len, float size, int32_t weight, float* w, float* h)
{
    float a = 0, b = 0;
    if (text)
        static_cast<Painter*>(ctx)->measure(std::string_view(text, len), size, weight, a, b);
    if (w) *w = a;
    if (h) *h = b;
}

// Waits for the next drawing: exactly enough pictures of the screen, so that movement stays even.
struct Pace {
    HANDLE timer = CreateWaitableTimerExW(nullptr, nullptr, 0x2 /* CREATE_WAITABLE_TIMER_HIGH_RESOLUTION */, TIMER_ALL_ACCESS);
    HRESULT(WINAPI* flush)() = nullptr;
    Pace()
    {
        if (!timer) timer = CreateWaitableTimerW(nullptr, FALSE, nullptr); // before Windows 10 1803
        if (const HMODULE dwm = system_dll(L"dwmapi.dll"))
            flush = reinterpret_cast<HRESULT(WINAPI*)()>(GetProcAddress(dwm, "DwmFlush"));
    }
    ~Pace() { if (timer) CloseHandle(timer); }
    Pace(const Pace&) = delete;
    Pace& operator=(const Pace&) = delete;
    void sleep(double ms)
    {
        if (ms <= 0)
            return;
        LARGE_INTEGER due;
        due.QuadPart = -static_cast<LONGLONG>(ms * 10000);
        if (timer && SetWaitableTimer(timer, &due, 0, nullptr, nullptr, FALSE)) WaitForSingleObject(timer, 1000);
        else Sleep(static_cast<DWORD>(ms) + 1);
    }
    void wait(double start, int hz)
    {
        const double one = 1000.0 / hz, all = one * every(hz);
        sleep(start + all - one * 0.5 - now_ms());
        const double before = now_ms();
        if (!flush || FAILED(flush()) || now_ms() - before < 0.05)
            sleep(start + all - now_ms());
    }
};

struct Numbers { // since the last line in the log
    double since = 0, script = 0, script_max = 0, draw = 0, draw_max = 0;
    unsigned looks = 0, draws = 0;
};

// Windows are only closed by their own thread. What it drew with stays in memory: the picture thread still looks into it.
inline void gone()
{
    EnumThreadWindows(GetCurrentThreadId(), [](HWND h, LPARAM) -> BOOL { DestroyWindow(h); return TRUE; }, 0);
}

inline DWORD run(void*)
{
    // Real pixels, also when the screens have different scaling.
    if (const auto set = reinterpret_cast<HANDLE(WINAPI*)(HANDLE)>(GetProcAddress(GetModuleHandleW(L"user32.dll"), "SetThreadDpiAwarenessContext")))
        set(reinterpret_cast<HANDLE>(-4));
    const HMODULE core = GetModuleHandleW(L"vise_core.dll");
    const auto poll = core ? reinterpret_cast<vise_core_poll_external_hud_v1_fn>(GetProcAddress(core, "vise_core_poll_external_hud_v1")) : nullptr;
    if (!poll) {
        say("this VISE does not offer its drawings, so the menu and the map cards need VISE's own layer");
        return 0;
    }
    const bool com = SUCCEEDED(CoInitializeEx(nullptr, COINIT_MULTITHREADED));
    {
        const auto painter_of = std::make_unique<Painter>(); // not on the stack: see gone()
        const auto window_of = std::make_unique<Window>();
        Painter& painter = *painter_of;
        Window& window = *window_of;
        const HMODULE dwrite = system_dll(L"dwrite.dll");
        if (!dwrite || !window.start() || !painter.start(dwrite)) {
            say("Direct2D did not start, so the menu and the map cards need VISE's own layer");
        } else {
            wchar_t path[1024];
            const DWORD n = GetModuleFileNameW(g_self, path, 1024);
            std::wstring root(path, n < 1024 ? n : 0); // ...\plugins\this.asi
            for (int i = 0; i < 2; ++i)
                root.resize(std::min(root.size(), root.find_last_of(L'\\')));
            painter.pictures.scripts = root + L"\\scripts\\"; // the picture thread only reads this after the first question

            WNDCLASSEXW cls{};
            cls.cbSize = sizeof(cls);
            cls.lpfnWndProc = DefWindowProcW;
            cls.hInstance = g_self;
            cls.lpszClassName = kClass;
            RegisterClassExW(&cls);

            std::vector<vise_external_hud_cmd_v1_t> cmds(8192 + 64); // VISE's own limits, with room for closing clips
            std::vector<char> pool(256 * 1024);
            Pace pace;
            HWND game = nullptr;
            RECT r{0, 0, 1920, 1080}; // the game's picture, as it was last seen
            int way = 1, fails = 0, lines = 0, mode = -1, hz = 60;
            double looked = -1000, retry = 0;
            int switches = 0;
            Numbers num;
            num.since = now_ms();
            while (!g_stop.load()) {
                MSG msg;
                while (PeekMessageW(&msg, nullptr, 0, 0, PM_REMOVE))
                    DispatchMessageW(&msg);
                const double start = now_ms();
                if ((!game || !IsWindow(game) || !IsWindowVisible(game)) && start - looked > 500) {
                    looked = start;
                    Search s;
                    EnumWindows(look, reinterpret_cast<LPARAM>(&s));
                    if (s.best && s.best != game) {
                        game = s.best;
                        window.close(painter); // it belonged to the old one
                    }
                }
                RECT now{};
                POINT corner{0, 0};
                DWORD owner = 0;
                GetWindowThreadProcessId(GetForegroundWindow(), &owner);
                const bool front = owner == GetCurrentProcessId() && game && !IsIconic(game) && GetClientRect(game, &now) && ClientToScreen(game, &corner) && now.right >= 16 && now.bottom >= 16;
                if (front) {
                    r = now;
                    OffsetRect(&r, corner.x, corner.y);
                } else {
                    window.hide(); // never over other programs, and before VISE is asked: that can take a moment
                    painter.nothing_shown();
                }

                painter.next_frame();
                vise_external_hud_poll_v1_t ask{};
                ask.size = sizeof(ask);
                ask.viewport_width = static_cast<float>(r.right - r.left);
                ask.viewport_height = static_cast<float>(r.bottom - r.top);
                ask.measure_text = measure;
                ask.measure_ctx = &painter;
                ask.out_cmds = cmds.data();
                ask.cmd_capacity = static_cast<uint32_t>(cmds.size());
                ask.out_text = pool.data();
                ask.text_capacity = static_cast<uint32_t>(pool.size());
                safe::g_inside = GetCurrentThreadId();
                const bool on = poll(&ask) && ask.out_active;
                safe::g_inside = 0;
                const double asked = now_ms();
                if (mode != (on ? 1 : 0)) {
                    mode = on ? 1 : 0;
                    if (on) {
                        hz = screen_hz(game);
                        if (++switches <= 20)
                            say("VISE's own layer is off, so the mod's drawings show in a window of the add-on");
                    }
                }
                if (!front) {
                    // The script is still asked, or it would think that nobody draws and go back to its old menu.
                    painter.pictures.trouble.clear();
                    num = {};
                    num.since = start;
                    pace.sleep(on ? 50 : 250);
                    continue;
                }
                const bool any = on && !ask.out_truncated &&
                                 painter.take(cmds.data(), std::min<std::size_t>(ask.out_cmd_count, cmds.size()), pool.data(), std::min<std::size_t>(ask.out_text_bytes, pool.size()),
                                              ask.viewport_width, ask.viewport_height);
                if (!painter.pictures.trouble.empty() && lines < 40) {
                    ++lines;
                    say("%s", painter.pictures.trouble.c_str());
                }
                painter.pictures.trouble.clear();
                if (!any) {
                    window.hide();
                    painter.nothing_shown();
                    num = {};
                    num.since = start;
                    pace.sleep(on ? 30 : 250);
                    continue;
                }

                if (start >= retry) {
                    HRESULT hr = S_OK;
                    if (!window.way || !IsWindow(window.hwnd) || window.owner != game) {
                        hz = screen_hz(game);
                        bool opened = window.open(way, game, g_self, painter);
                        if (!opened && way == 1) {
                            say("DirectComposition did not start (0x%08lx), using a plain window", static_cast<unsigned long>(window.error));
                            way = 2;
                            opened = window.open(way, game, g_self, painter);
                        }
                        hr = opened ? S_OK : window.error;
                        if (opened)
                            say("window %d over a game picture of %ldx%ld at %d Hz, one drawing for every %d pictures of the screen", way, r.right - r.left, r.bottom - r.top, hz, every(hz));
                    }
                    if (SUCCEEDED(hr) && (!window.shown || (window.way == 2 && !EqualRect(&r, &window.place)) || !painter.same() || window.too_large(painter.bounds))) {
                        hr = window.draw(painter, r);
                        ++num.draws;
                    }
                    if (SUCCEEDED(hr)) {
                        window.show(r);
                        painter.shown();
                    } else {
                        ++fails;
                        if (fails <= 5)
                            say("drawing failed (0x%08lx), starting the window again", static_cast<unsigned long>(hr));
                        if (fails == 5)
                            way = 2;
                        window.close(painter);
                        retry = start + (fails < 20 ? 1000 : 30000);
                    }
                }
                const double done = now_ms();
                ++num.looks;
                num.script += asked - start;
                num.script_max = std::max(num.script_max, asked - start);
                num.draw += done - asked;
                num.draw_max = std::max(num.draw_max, done - asked);
                if (done - num.since >= 10000) {
                    if (lines++ < 40)
                        say("%.0f looks and %.0f drawings a second, script %.1f ms (longest %.1f), drawing %.1f ms (longest %.1f), %u pieces, area %ux%u",
                            num.looks * 1000.0 / (done - num.since), num.draws * 1000.0 / (done - num.since), num.script / num.looks, num.script_max, num.draw / num.looks, num.draw_max,
                            static_cast<unsigned>(painter.pieces.size()), window.area.w, window.area.h);
                    num = {};
                    num.since = done;
                }
                pace.wait(start, hz);
            }
            window.close(painter);
            UnregisterClassW(kClass, g_self);
        }
    }
    if (com) CoUninitialize();
    return 0;
}

// Script thread. self must stay loaded from now on.
inline void start(const vise_host_api_v1* host, HINSTANCE self)
{
    if (g_thread)
        return;
    g_host = host;
    g_self = self;
    g_stop = false;
    g_thread = CreateThread(nullptr, 0, safe::thread<safe::layer, run, gone>, nullptr, 0, nullptr);
}

inline void stop()
{
    g_stop = true;
    if (!g_thread)
        return;
    WaitForSingleObject(g_thread, 3000); // it can be waiting for VISE, which can be waiting for us
    CloseHandle(g_thread);
    g_thread = nullptr;
}

} // namespace addon::layer
