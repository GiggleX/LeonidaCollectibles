// raw_mouse.hpp by itself, in this program's own import table: other mods' functions before and after ours, and circles. Moves no mouse.
#include <winsock2.h>
#include <windows.h>
#include <cstdio>
#include "../src/raw_mouse.hpp"
using namespace addon;
extern "C" void* __imp_GetRawInputData;
static void* place() { return *(void* volatile*)&__imp_GetRawInputData; }
static void set(void* f) { DWORD old; VirtualProtect(&__imp_GetRawInputData, 8, PAGE_READWRITE, &old); *(void* volatile*)&__imp_GetRawInputData = f; }
static int g_failed; static void check(bool ok, const char* what) { std::printf("%s %s\n", ok ? "PASS" : "FAIL", what); std::fflush(stdout); g_failed += !ok; }
static int g_calls, g_kind = RIM_TYPEMOUSE; static bool g_menu = true; static bool menu() { return g_menu; }
static UINT WINAPI windows(HRAWINPUT, UINT, LPVOID d, PUINT, UINT) { // what Windows would do
    ++g_calls; auto* r = (RAWINPUT*)d; *r = {}; r->header.dwType = (DWORD)g_kind; r->header.dwSize = sizeof *r;
    if (g_kind == RIM_TYPEMOUSE) { r->data.mouse.lLastX = 5; r->data.mouse.usButtonFlags = RI_MOUSE_LEFT_BUTTON_DOWN; } else { r->data.keyboard.VKey = 'W'; r->data.keyboard.Message = WM_KEYDOWN; }
    return sizeof *r; }
static raw::DataFn g_next; static int g_deep, g_deepest; // another mod's function: it calls what was there before it
static UINT WINAPI other(HRAWINPUT h, UINT c, LPVOID d, PUINT s, UINT n) { if (++g_deep > g_deepest) g_deepest = g_deep; if (g_deep > 50) { std::printf("FAIL a circle without an end\n"); std::exit(1); } const UINT r = g_next(h, c, d, s, n); --g_deep; return r; }
static RAWINPUT g_got; static UINT ask() { UINT n = sizeof g_got; g_calls = g_deepest = 0; raw::g_dx = 0; g_got = {}; return GetRawInputData(nullptr, RID_INPUT, &g_got, &n, sizeof(RAWINPUTHEADER)); }
static bool held() { return g_got.data.mouse.lLastX == 0 && !g_got.data.mouse.usButtonFlags && raw::g_dx == 5; }
static int open_menu() { raw::g_seen = false; return raw::install(&menu); }

int main() {
    set((void*)&windows); const int places = open_menu(); void* const ours = place(); check(places >= 1 && raw::ours(ours), "it is in the import table");
    check(ask() == sizeof g_got && held() && g_calls == 1, "the menu has the mouse: held back and counted once"); g_menu = false; ask(); check(g_got.data.mouse.lLastX == 5 && g_got.data.mouse.usButtonFlags == 1, "without the menu all goes through"); g_menu = true;
    g_next = (raw::DataFn)place(); set((void*)&other); open_menu(); check(place() == (void*)&other, "another mod came after ours, and the menu opens again: that place is left alone");
    check(ask() == sizeof g_got && held() && g_calls == 1 && g_deepest == 1 && !raw::g_circles, "no circle, and still held back and counted once");
    for (int i = 0; i < 5; ++i) open_menu(); check(ask() == sizeof g_got && g_deepest == 1, "nor after five more times");
    set((void*)&windows); open_menu(); check(place() == ours && ask() == sizeof g_got && held(), "what was there first is back: taken again");
    // Both lead to each other all the same
    int slot = -1; for (int i = 0; i < raw::g_slot_count; ++i) if (raw::g_slots[i].place == (void**)&__imp_GetRawInputData) slot = i;
    const raw::DataFn real = raw::g_windows_data; check(slot >= 0 && real, "Windows' own function is known"); raw::g_windows_data = &windows; set((void*)&other); raw::g_slots[slot].original = (void*)&other;
    check(ask() == sizeof g_got && held() && g_calls == 1 && g_deepest == 2 && raw::g_circles == 1, "a circle ends at Windows' own function, and the data is right"); check(ask() == sizeof g_got && raw::g_circles == 2, "the next call too");
    raw::g_windows_data = &other; SetLastError(0); check(ask() == (UINT)-1 && GetLastError() == ERROR_INVALID_FUNCTION && g_deepest <= 3 && !g_deep, "if even that leads back, it is an error and no crash");
    raw::g_windows_data = &windows; raw::g_slots[slot].original = (void*)&windows; check(ask() == sizeof g_got && held(), "and works again after that");
    // The add-on ends while another mod's function lies over ours, and begins again
    raw::uninstall(); check(place() == (void*)&other, "ending leaves the other mod's function"); open_menu(); check(place() == (void*)&other && ask() == sizeof g_got && g_deepest == 1, "beginning again makes no circle");
    set(ours); raw::uninstall(); check(place() == (void*)&windows, "ending puts back what was there");
    set(ours); g_kind = RIM_TYPEKEYBOARD; ask(); check(!g_got.data.keyboard.Flags, "keys go through");
    g_kind = RIM_TYPEMOUSE; g_menu = false; ask(); check(g_got.data.mouse.lLastX == 5 && g_got.data.mouse.usButtonFlags == 1, "with the menu closed, movement and presses go through");
    set((void*)real); std::printf("%d failed\n", g_failed); return g_failed;
}
