// Reads the mouse like the launchers' DLLs. windows_test.exe loads it from its own folder.
#include <windows.h>
using Fn = UINT(WINAPI*)(HRAWINPUT, UINT, LPVOID, PUINT, UINT);
static volatile Fn g_kept, g_late, g_none; // like TrueKeys: looked up by itself and kept
static char g_text[24] = "not an address at all";
static Fn find() { return (Fn)GetProcAddress(GetModuleHandleA("user32.dll"), "GetRawInputData"); }
static UINT read(Fn f, HRAWINPUT h, RAWINPUT* r) { UINT n = sizeof(*r); return f(h, RID_INPUT, r, &n, sizeof(RAWINPUTHEADER)); }
extern "C" {
__declspec(dllexport) void keep() { g_kept = find(); g_none = (Fn)((char*)find() + 1); g_text[0] = 'N'; }
__declspec(dllexport) void keep_late() { g_late = find(); }
__declspec(dllexport) UINT read_mouse(HRAWINPUT h, RAWINPUT* r) { return read(&GetRawInputData, h, r); } // tequila_native.dll
__declspec(dllexport) UINT read_kept(HRAWINPUT h, RAWINPUT* r) { return g_kept ? read(g_kept, h, r) : (UINT)-1; } // TrueKeys, darner_native.dll
__declspec(dllexport) UINT read_late(HRAWINPUT h, RAWINPUT* r) { return g_late ? read(g_late, h, r) : (UINT)-1; }
// Another mod's function in the launcher's import table, which calls on through the kept address.
__declspec(dllexport) UINT WINAPI chain(HRAWINPUT h, UINT c, LPVOID d, PUINT s, UINT n) { return g_kept(h, c, d, s, n); }
__declspec(dllexport) int as_before() { return g_kept == find() && (!g_late || g_late == find()) && g_none == (Fn)((char*)find() + 1); }
}
