// Loads the built add-on like VISE does and plays the script's part. Needs Windows or Wine; the mouse is moved from
// outside while it says MOVE. Usage: windows_test.exe <add-on> [game version]
#include <windows.h>
#include <cstdio>
#include <cstring>
#include <map>
#include <string>
#include <vise.hpp>

static std::map<std::string, vise_event_fn> g_on;
static std::map<std::string, std::string> g_last;
static std::map<std::string, int> g_count;
static vise_tick_fn g_tick;
static const char* g_build = "1.0.2.1";
static int g_downs, g_ups, g_presses;
static long g_rx, g_ry;

static void VISE_CALL log_line(void*, vise_log_level_t, vise_str_view_t s) { std::printf("log: %.*s\n", (int)s.len, s.data); }
static vise_status_t VISE_CALL subscribe(void*, vise_str_view_t n, vise_event_fn f, void*, vise_handle_t* h) { g_on[std::string(n.data, n.len)] = f; h->id = 1; return VISE_OK; }
static vise_status_t VISE_CALL emit(void*, vise_str_view_t n, vise_str_view_t p, uint32_t) { std::string k(n.data, n.len); g_last[k] = p.data ? std::string(p.data, p.len) : ""; g_count[k]++; return VISE_OK; }
static vise_status_t VISE_CALL tick(void*, vise_tick_fn f, void*, vise_handle_t* h) { g_tick = f; h->id = 1; return VISE_OK; }
static vise_status_t VISE_CALL capability(void*, vise_str_view_t, int32_t* o) { *o = 1; return VISE_OK; }
static vise_status_t VISE_CALL image(void*, vise_target_image_info_v1* o) { o->build = {g_build, (uint32_t)std::strlen(g_build)}; return VISE_OK; }

static LRESULT CALLBACK window(HWND h, UINT m, WPARAM w, LPARAM l)
{
    RAWINPUT r; UINT n = sizeof(r);
    if (m == WM_INPUT && GetRawInputData((HRAWINPUT)l, RID_INPUT, &r, &n, sizeof(RAWINPUTHEADER)) != (UINT)-1 && r.header.dwType == RIM_TYPEMOUSE) {
        g_rx += r.data.mouse.lLastX; g_ry += r.data.mouse.lLastY;
        g_presses += r.data.mouse.usButtonFlags & 1;
    }
    g_downs += m == WM_LBUTTONDOWN; g_ups += m == WM_LBUTTONUP;
    return DefWindowProcW(h, m, w, l);
}
static void say(const char* what) { g_on[std::string("leonida_collectibles:") + what](nullptr, {}, {}); }
static void play(int ms, bool menu)
{
    MSG m;
    for (const DWORD end = GetTickCount() + ms; GetTickCount() < end; Sleep(8)) {
        while (PeekMessageW(&m, 0, 0, 0, PM_REMOVE)) DispatchMessageW(&m);
        if (menu) say("mouse_on");
        g_tick(nullptr, .016);
    }
}
static void click(DWORD f, DWORD d = 0) { mouse_event(f, 0, 0, d, 0); }
static int g_failed;
static void check(bool ok, const char* what) { std::printf("%s %s\n", ok ? "PASS" : "FAIL", what); std::fflush(stdout); g_failed += !ok; }

int main(int argc, char** argv)
{
    if (argc > 2) g_build = argv[2];
    vise_host_api_v1 h{}; h.size = sizeof(h); h.abi_major = VISE_ABI_MAJOR; h.abi_minor = VISE_ABI_MINOR; h.ctx = &h;
    h.log = log_line; h.subscribe_event = subscribe; h.emit_event = emit; h.register_tick = tick; h.query_capability = capability; h.target_image = image;
    const HMODULE addon = LoadLibraryA(argv[1]);
    vise_plugin_info_v1 info{}; info.size = sizeof(info);
    check(addon && ((vise_status_t(*)(const vise_host_api_v1*, vise_plugin_info_v1*))GetProcAddress(addon, "vise_plugin_init"))(&h, &info) == VISE_OK, "loads");
    WNDCLASSW c{}; c.lpfnWndProc = window; c.lpszClassName = L"t"; RegisterClassW(&c);
    const HWND w = CreateWindowW(L"t", L"t", WS_POPUP | WS_VISIBLE, 0, 0, 800, 600, 0, 0, 0, 0);
    SetForegroundWindow(w); SetCursorPos(400, 300);
    RAWINPUTDEVICE rd{1, 2, RIDEV_INPUTSINK, w}; RegisterRawInputDevices(&rd, 1, sizeof(rd));
    play(300, false);
    const std::string ptr = "leonida_collectibles:pointer", latest = "leonida_collectibles:latest";
    say("hello");
    if (argc > 2) {
        say("updates_on"); play(500, true); click(MOUSEEVENTF_LEFTDOWN); click(MOUSEEVENTF_LEFTUP); play(200, true);
        check(g_last.empty(), "another game version: says nothing");
        check(g_downs == 1 && g_ups == 1, "another game version: leaves the mouse alone");
        return g_failed;
    }
    check(g_last["leonida_collectibles:addon"] == R"({"version":"1.0.0","protocol":1})", "answers hello");
    check(g_count[ptr] == 0, "quiet while the menu is closed");
    click(MOUSEEVENTF_LEFTDOWN); play(100, false); play(200, true); click(MOUSEEVENTF_LEFTUP); play(100, true);
    check(g_downs == 1 && g_ups == 1, "a press from before the menu gets its release");
    click(MOUSEEVENTF_LEFTDOWN); play(100, true);
    check(g_downs == 1 && g_last[ptr].find("\"buttons\":1") != std::string::npos, "a click in the menu stays in the menu");
    click(MOUSEEVENTF_LEFTUP); play(100, true);
    check(g_ups == 1 && g_last[ptr].find("\"buttons\":0") != std::string::npos, "and its release");
    say("mouse_off"); click(MOUSEEVENTF_LEFTDOWN); click(MOUSEEVENTF_LEFTUP); play(100, false);
    check(g_downs == 2 && g_ups == 2, "mouse_off gives the mouse back at once");
    play(200, true); play(700, false); click(MOUSEEVENTF_LEFTDOWN); click(MOUSEEVENTF_LEFTUP); play(100, false);
    check(g_downs == 3 && g_ups == 3, "a script that stops gives it back too");
    play(300, true); g_rx = g_ry = 0; std::printf("MOVE\n"); std::fflush(stdout); play(1500, true);
    std::printf("launcher read %ld %ld, pointer %s\n", g_rx, g_ry, g_last[ptr].c_str());
    check(g_rx == 0 && g_ry == 0 && g_last[ptr].find("\"x\":0.5") == std::string::npos, "the pointer moves and the launcher reads nothing");
    say("mouse_off");
    // tests/run.sh builds this one against a server of its own, with a look every 1.5 seconds
    play(400, false); check(g_count[latest] == 0, "no look for updates before it is switched on");
    std::printf("ON\n"); std::fflush(stdout);
    say("updates_on"); play(1000, false);
    std::printf("latest: %s\n", g_last[latest].c_str()); check(g_last[latest] == R"({"version":"1.2.0"})", "finds the newest version");
    play(1700, false); check(g_count[latest] == 2, "looks again after the wait");
    say("updates_off"); std::printf("OFF\n"); std::fflush(stdout); play(2500, false); check(g_count[latest] == 2, "switched off, it stops");
    ((void(*)(const vise_host_api_v1*))GetProcAddress(addon, "vise_plugin_shutdown"))(&h);
    click(MOUSEEVENTF_LEFTDOWN); click(MOUSEEVENTF_LEFTUP); play(100, false); check(g_downs == 4 && g_ups == 4, "shuts down");
    return g_failed;
}
