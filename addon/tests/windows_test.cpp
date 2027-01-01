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
static DWORD g_slow; // how long the script takes for an event
static std::string g_log;
static int g_moved; // how often a pointer said that the mouse moved
static int g_downs, g_ups, g_presses;
static long g_rx, g_ry;
static long g_lx; // what a DLL beside the launcher read, as in Tequila's native version
using Reader = UINT (*)(HRAWINPUT, RAWINPUT*);
static Reader g_dll, g_dll_kept, g_dll_late; // through its import table, and by addresses it looked up early and late
static long g_kept, g_late;
extern "C" void* __imp_GetRawInputData;
static long read_with(Reader f, LPARAM l) { RAWINPUT o; return f && f((HRAWINPUT)l, &o) != (UINT)-1 ? labs(o.data.mouse.lLastX) + labs(o.data.mouse.lLastY) : 0; }

static void VISE_CALL log_line(void*, vise_log_level_t, vise_str_view_t s) { std::printf("log: %.*s\n", (int)s.len, s.data); g_log += std::string(s.data, s.len) + "\n"; }
static vise_status_t VISE_CALL subscribe(void*, vise_str_view_t n, vise_event_fn f, void*, vise_handle_t* h) { g_on[std::string(n.data, n.len)] = f; h->id = 1; return VISE_OK; }
static vise_status_t VISE_CALL emit(void*, vise_str_view_t n, vise_str_view_t p, uint32_t) { if (g_slow) Sleep(g_slow); std::string k(n.data, n.len); g_last[k] = p.data ? std::string(p.data, p.len) : ""; g_count[k]++; g_moved += g_last[k].find("\"moved\":true") != std::string::npos; return VISE_OK; }
static vise_status_t VISE_CALL tick(void*, vise_tick_fn f, void*, vise_handle_t* h) { g_tick = f; h->id = 1; return VISE_OK; }
static vise_status_t VISE_CALL capability(void*, vise_str_view_t, int32_t* o) { *o = 1; return VISE_OK; }
static vise_status_t VISE_CALL image(void*, vise_target_image_info_v1* o) { o->build = {g_build, (uint32_t)std::strlen(g_build)}; return VISE_OK; }

static LRESULT CALLBACK window(HWND h, UINT m, WPARAM w, LPARAM l)
{
    RAWINPUT r; UINT n = sizeof(r);
    if (m == WM_INPUT && GetRawInputData((HRAWINPUT)l, RID_INPUT, &r, &n, sizeof(RAWINPUTHEADER)) != (UINT)-1 && r.header.dwType == RIM_TYPEMOUSE) {
        g_rx += r.data.mouse.lLastX; g_ry += r.data.mouse.lLastY;
        g_lx += read_with(g_dll, l); g_kept += read_with(g_dll_kept, l); g_late += read_with(g_dll_late, l);
        g_presses += r.data.mouse.usButtonFlags & 1;
    }
    g_downs += m == WM_LBUTTONDOWN; g_ups += m == WM_LBUTTONUP;
    return DefWindowProcW(h, m, w, l);
}
// How long the game waited for the add-on, at most, in microseconds.
static LONGLONG g_most;
struct Clock { LARGE_INTEGER a; Clock() { QueryPerformanceCounter(&a); } ~Clock() { LARGE_INTEGER b, f; QueryPerformanceCounter(&b); QueryPerformanceFrequency(&f); const LONGLONG t = (b.QuadPart - a.QuadPart) * 1000000 / f.QuadPart; if (t > g_most) g_most = t; } };
static void say(const char* what) { Clock c; g_on[std::string("leonida_collectibles:") + what](nullptr, {}, {}); }
static void say(const char* what, const std::string& payload) { g_on[std::string("leonida_collectibles:") + what](nullptr, {}, {payload.data(), (uint32_t)payload.size()}); }
static std::string clipboard()
{
    std::string s;
    if (!OpenClipboard(nullptr)) return "busy";
    if (const auto* t = (const wchar_t*)GetClipboardData(CF_UNICODETEXT)) for (; *t; ++t) s += (char)*t;
    CloseClipboard(); return s;
}
static DWORD WINAPI hold(void* ms) { if (OpenClipboard(nullptr)) { Sleep((DWORD)(ULONG_PTR)ms); CloseClipboard(); } return 0; }
static void play(int ms, bool menu)
{
    MSG m;
    for (const DWORD end = GetTickCount() + ms; GetTickCount() < end; Sleep(8)) {
        while (PeekMessageW(&m, 0, 0, 0, PM_REMOVE)) DispatchMessageW(&m);
        if (menu) say("mouse_on");
        Clock c; g_tick(nullptr, .016);
    }
}
static void click(DWORD f, DWORD d = 0) { mouse_event(f, 0, 0, d, 0); }
static int g_failed;
static void check(bool ok, const char* what) { std::printf("%s %s\n", ok ? "PASS" : "FAIL", what); std::fflush(stdout); g_failed += !ok; }

int main(int argc, char** argv)
{
    const HMODULE reader = LoadLibraryA("reader.dll");
    const auto call = [&](const char* name) { return ((int (*)())GetProcAddress(reader, name))(); };
    g_dll = (Reader)GetProcAddress(reader, "read_mouse"); g_dll_kept = (Reader)GetProcAddress(reader, "read_kept"); g_dll_late = (Reader)GetProcAddress(reader, "read_late");
    call("keep");
    void* const chain = (void*)GetProcAddress(reader, "chain"); // another mod was there first
    DWORD old; VirtualProtect(&__imp_GetRawInputData, 8, PAGE_READWRITE, &old); *(void* volatile*)&__imp_GetRawInputData = chain;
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
        say("updates_on"); say("check_now"); say("copy_link", R"({"url":"https://a.b/"})"); play(500, true); click(MOUSEEVENTF_LEFTDOWN); click(MOUSEEVENTF_LEFTUP); play(200, true);
        check(g_last.empty(), "another game version: says nothing");
        check(g_downs == 1 && g_ups == 1, "another game version: leaves the mouse alone");
        return g_failed;
    }
    check(g_last["leonida_collectibles:addon"] == R"({"version":"1.5.1","protocol":1,"copy_link":true,"check_now":true,"layer":true,"pins":9,"limit":1})", "answers hello");
    check(g_count[ptr] == 0, "quiet while the menu is closed");
    mouse_event(MOUSEEVENTF_MOVE, 7, 5, 0, 0); play(200, false); std::printf("menu closed: read %ld %ld, DLL %ld, kept %ld\n", g_rx, g_ry, g_lx, g_kept);
    check(g_rx && g_lx && g_kept, "all of them read the mouse while the menu is closed");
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
    call("keep_late"); play(300, true); g_rx = g_ry = g_lx = g_kept = g_late = 0; std::printf("MOVE\n"); std::fflush(stdout); play(1500, true);
    std::printf("launcher read %ld %ld, pointer %s\n", g_rx, g_ry, g_last[ptr].c_str());
    check(g_rx == 0 && g_ry == 0 && g_last[ptr].find("\"x\":0.50000") == std::string::npos, "the pointer moves and the launcher reads nothing");
    check(g_lx == 0, "nor does a DLL beside it");
    check(g_kept == 0 && !call("as_before"), "nor one that keeps the address, like TrueKeys");
    check(g_late == 0, "also when it looked it up after the first menu");
    // another menu: the launcher stops reading, F3 stays open, and then it is opened anew
    const std::string before = g_last[ptr];
    RAWINPUTDEVICE stop{1, 2, RIDEV_REMOVE, nullptr}; RegisterRawInputDevices(&stop, 1, sizeof(stop));
    std::printf("AGAIN\n"); std::fflush(stdout); play(1500, true); std::printf("before %s, after %s\n", before.c_str(), g_last[ptr].c_str());
    check(g_last[ptr] != before && g_last[ptr].substr(0, 20) != before.substr(0, 20), "the pointer still moves when the launcher stops reading");
    say("mouse_off"); play(100, false);
    // the menu opened anew while the launcher's lock is off: the cursor is free, and the pointer is where it is
    const auto at = [&](int x, int y) { char t[64]; std::snprintf(t, sizeof(t), "{\"x\":0.%05d,\"y\":0.%05d,", x, y); return g_last[ptr].rfind(t, 0) == 0; };
    SetCursorPos(200, 150); play(200, true); g_moved = 0; play(100, true); check(g_moved == 0 && at(25000, 25000), "without the launcher's lock the pointer is where the cursor is");
    SetCursorPos(600, 450); play(200, true); check(g_moved > 0 && at(75000, 75000), "and goes with it");
    int d = g_downs; click(MOUSEEVENTF_LEFTDOWN); play(60, true); click(MOUSEEVENTF_LEFTUP); play(60, true); check(g_downs == d, "a click still stays in the menu");
    // held by the launcher: the pointer goes by the movement again and not by where the cursor is
    RECT middle{200, 150, 640, 480}; ClipCursor(&middle); play(100, true); SetCursorPos(300, 200); play(300, true); POINT is; GetCursorPos(&is);
    RECT now; GetClipCursor(&now); std::printf("clip %ld %ld %ld %ld\n", now.left, now.top, now.right, now.bottom);
    std::printf("cursor %ld %ld, pointer %s\n", is.x, is.y, g_last[ptr].c_str());
    check(is.x == 300 && at(75000, 75000), "with the lock the pointer does not follow the cursor");
    ClipCursor(nullptr); g_downs = g_ups = 3;
    RegisterRawInputDevices(&rd, 1, sizeof(rd));
    say("mouse_off");
    // the link
    const std::string copied = "leonida_collectibles:copied", link = "https://www.reddit.com/r/GTA6/comments/1yjlyh0/";
    say("copy_link", "{\"url\":\"" + link + "\"}"); play(300, false);
    check(clipboard() == link && g_last[copied] == R"({"ok":true})" && g_count[copied] == 1, "copies a link");
    say("copy_link", R"({"url":"http://a.b/"})"); say("copy_link"); play(100, false);
    check(clipboard() == link && g_last[copied] == R"({"ok":false})" && g_count[copied] == 3, "anything else is refused and changes nothing");
    CloseHandle(CreateThread(0, 0, hold, (void*)200, 0, 0)); Sleep(50); say("copy_link", R"({"url":"https://a.b/2"})"); play(500, false);
    check(clipboard() == "https://a.b/2" && g_last[copied] == R"({"ok":true})", "waits while another program has the clipboard");
    CloseHandle(CreateThread(0, 0, hold, (void*)1200, 0, 0)); Sleep(50); say("copy_link", R"({"url":"https://a.b/3"})"); play(1500, false);
    check(clipboard() == "https://a.b/2" && g_last[copied] == R"({"ok":false})" && g_count[copied] == 5, "says so when it stays busy");
    g_log.clear(); g_slow = 15; say("mouse_on"); g_tick(nullptr, .016); g_tick(nullptr, .016); g_slow = 0; say("mouse_off");
    check(g_log.find("slow tick") != std::string::npos, "says what a slow tick was");
    // opened and closed again and again
    g_most = 0; for (int i = 0; i < 40; ++i) { play(24, true); say("mouse_off"); play(16, false); }
    std::printf("opening and closing: at most %lld us\n", g_most);
    int d2 = g_downs, u2 = g_ups; click(MOUSEEVENTF_LEFTDOWN); click(MOUSEEVENTF_LEFTUP); play(100, false);
    check(g_downs == d2 + 1 && g_ups == u2 + 1, "after 40 times the mouse is the game's"); g_downs = g_ups = 3;
    // tests/run.sh builds this one against a server of its own, with a look every 1.5 seconds
    play(400, false); check(g_count[latest] == 0, "no look for updates before it is switched on");
    std::printf("ON\n"); std::fflush(stdout);
    say("updates_on"); play(1000, false);
    std::printf("latest: %s\n", g_last[latest].c_str()); check(g_last[latest] == R"({"version":"1.2.0"})", "finds the newest version");
    play(1700, false); check(g_count[latest] == 2, "looks again after the wait");
    say("updates_off"); std::printf("OFF\n"); std::fflush(stdout); play(2500, false); check(g_count[latest] == 2, "switched off, it stops");
    // the player's own check, with the regular ones off
    const std::string checked = "leonida_collectibles:checked", no = R"({"ok":false})", yes = R"({"ok":true,"version":"1.3.0"})";
    check(g_count[checked] == 0, "the regular looks do not answer as a check");
    say("check_now"); say("check_now"); play(500, false); say("check_now"); play(700, false);
    check(g_count[checked] == 1 && g_last[checked] == yes, "checks once when asked, also when switched off");
    check(g_count[latest] == 2, "and leaves the regular notice off");
    say("check_now"); play(1100, false); check(g_count[checked] == 2 && g_last[checked] == no, "says so when GitHub has an error");
    say("check_now"); play(1300, false); check(g_count[checked] == 2, "waits for a slow answer");
    play(500, false); check(g_count[checked] == 3 && g_last[checked] == no, "gives up in time");
    say("check_now"); play(2000, false); check(g_count[checked] == 3, "no second one while Windows still waits, and no late answer");
    say("check_now"); play(1000, false); check(g_count[checked] == 4 && g_last[checked] == yes, "works again after that");
    ((void(*)(const vise_host_api_v1*))GetProcAddress(addon, "vise_plugin_shutdown"))(&h);
    click(MOUSEEVENTF_LEFTDOWN); click(MOUSEEVENTF_LEFTUP); play(100, false); check(g_downs == 4 && g_ups == 4, "shuts down");
    check(call("as_before") && *(void* volatile*)&__imp_GetRawInputData == chain, "and everything is as it was before");
    return g_failed;
}
