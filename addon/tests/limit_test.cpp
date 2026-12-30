// The add-on's raised marker limit against a made-up game. One run of this program is one start of the game; limit_run.sh starts it again and again.
// Usage: limit_test.exe <add-on> <what> ; prints what the script would hear. what: letters, one step each, see below
#include <windows.h>
#include <cstdio>
#include <cstring>
#include <map>
#include <string>
#include <vector>
#include <vise.hpp>
static std::map<std::string, vise_event_fn> g_fn; static std::vector<vise_tick_fn> g_ticks; static vise_target_image_info_v1 g_image{}; static uint8_t* base; static uint8_t *g_list, *g_store;
template <class T> static void put(uint64_t at, T v) { DWORD o; VirtualAlloc((void*)((uintptr_t)(base + at) & ~0xFFFull), 0x1000, MEM_COMMIT, PAGE_EXECUTE_READWRITE); VirtualProtect(base + at, sizeof v, PAGE_EXECUTE_READWRITE, &o); std::memcpy(base + at, &v, sizeof v); }
static void VISE_CALL log_line(void*, vise_log_level_t, vise_str_view_t s) { std::printf("log %.*s\n", (int)s.len, s.data); std::fflush(stdout); }
static vise_status_t VISE_CALL subscribe(void*, vise_str_view_t n, vise_event_fn f, void*, vise_handle_t* h) { g_fn[std::string(n.data, n.len)] = f; h->id = 1; return VISE_OK; }
static vise_status_t VISE_CALL emit(void*, vise_str_view_t n, vise_str_view_t p, uint32_t) { std::printf("%.*s %.*s\n", (int)n.len - 21, n.data + 21, (int)p.len, p.data); std::fflush(stdout); return VISE_OK; }
static vise_status_t VISE_CALL tick(void*, vise_tick_fn f, void*, vise_handle_t* h) { g_ticks.push_back(f); h->id = 1; return VISE_OK; }
static vise_status_t VISE_CALL capability(void*, vise_str_view_t, int32_t* o) { *o = 1; return VISE_OK; }
static vise_status_t VISE_CALL image(void*, vise_target_image_info_v1* o) { *o = g_image; return VISE_OK; }
static void send(const char* n, const char* p = "{}") { g_fn[std::string("leonida_collectibles:") + n](nullptr, {}, {p, (uint32_t)std::strlen(p)}); }
static void ticks(int ms) { for (DWORD e = GetTickCount() + ms; GetTickCount() < e; Sleep(10)) for (auto f : g_ticks) f(nullptr, .016); }
static void lists() { // the game makes its lists: it runs the instruction as it is now
    const uint8_t* site = base + 0x5B49F37; uint32_t n = 2478; if (site[0] == 0xB8) std::memcpy(&n, site + 1, 4);
    g_list = (uint8_t*)calloc(1, 64); *(uint32_t*)(g_list + 8) = 0x50; *(uint32_t*)(g_list + 12) = n; *(uint32_t*)(g_list + 16) = 85; put(0x9E24D78, (uint64_t)g_list);
    g_store = (uint8_t*)calloc(1, 64); *(uint32_t*)(g_store + 8) = 0x150; *(uint32_t*)(g_store + 12) = 3300; *(uint32_t*)(g_store + 16) = 61; put(0x7BC6828, (uint64_t)g_store); }
static int* volatile g_gone = nullptr; static volatile bool g_harmless = false;
static LONG CALLBACK launcher(EXCEPTION_POINTERS* e) { if (!g_harmless || e->ExceptionRecord->ExceptionCode != 0xC0000005) return EXCEPTION_CONTINUE_SEARCH; e->ContextRecord->Rip += 2; return EXCEPTION_CONTINUE_EXECUTION; }
__attribute__((noinline)) static void fault() { __asm__ volatile("mov %%eax, (%%rcx)" ::"c"(g_gone), "a"(1) : "memory"); } // 2 bytes long
__attribute__((noinline)) static int deep(int n) { volatile char a[4096]; a[0] = (char)n; return deep(n + 1) + a[0]; }
int main(int, char** v)
{
    const std::string what = v[2]; const auto has = [&](char c) { return what.find(c) != what.npos; }; AddVectoredExceptionHandler(1, launcher);
    base = (uint8_t*)VirtualAlloc(nullptr, 184995840, MEM_RESERVE, PAGE_READWRITE); const uint8_t is[5] = {0xE8, 0x04, 0x50, 0x58, 0xFF};
    for (int i = -8; i < 13; ++i) put<uint8_t>(0x5B49F37 + i, i >= 0 && i < 5 ? is[i] : 0x90); if (has('o')) put<uint8_t>(0x5B49F38, 0x11); // o: other bytes
    put(0x9E24D78, (uint64_t)0); put(0x7BC6828, (uint64_t)0); if (has('l')) lists(); // l: too late
    g_image.size = sizeof g_image; g_image.coff_timestamp = has('v') ? 1 : 0x6AF783D4; g_image.base_address = (uint64_t)base; g_image.image_size = 184995840; g_image.build = {"1.0.2.1", 7};
    const HMODULE m = LoadLibraryA(v[1]); const auto early = (void (*)(const vise_target_image_info_v1*))GetProcAddress(m, "vise_plugin_start_early"); if (!early) return 9;
    if (!has('n')) early(&g_image); // n: no early call
    std::printf("bytes %02x %u\n", base[0x5B49F37], *(uint32_t*)(base + 0x5B49F38)); bool around = true; for (int i = -7; i < 13; ++i) around &= i >= 0 && i < 5 ? true : base[0x5B49F37 + i] == 0x90; std::printf("around %d\n", around); std::fflush(stdout);
    if (has('x')) TerminateProcess(GetCurrentProcess(), 3); // x: gone before the game is up
    if (!has('l')) lists();
    vise_host_api_v1 h{}; h.size = sizeof(h); h.abi_major = VISE_ABI_MAJOR; h.abi_minor = VISE_ABI_MINOR; h.ctx = &h; h.log = log_line; h.subscribe_event = subscribe; h.emit_event = emit; h.register_tick = tick; h.query_capability = capability; h.target_image = image;
    vise_plugin_info_v1 info{}; info.size = sizeof(info); if (((vise_status_t(*)(const vise_host_api_v1*, vise_plugin_info_v1*))GetProcAddress(m, "vise_plugin_init"))(&h, &info) != VISE_OK) return 8;
    ticks(100); send("hello"); ticks(100);
    if (has('+')) send("limit_set", "{\"on\":true}"); if (has('-')) send("limit_set", "{\"on\":false}"); if (has('?')) send("limit_set", "{\"on\":7}");
    if (has('w')) ticks(11500); // w: long enough for a good start
    if (has('m')) { *(uint32_t*)(g_store + 16) = 3100; *(uint32_t*)(g_list + 16) = 3130; ticks(2300); } // m: many markers
    if (has('f')) { *(uint32_t*)(g_store + 16) = 900; ticks(2300); } // f: few again
    if (has('h')) { g_harmless = true; for (int i = 0; i < 3; ++i) { const DWORD t = GetTickCount(); fault(); std::printf("fault %lu ms\n", GetTickCount() - t); ticks(i ? 100 : 1800); } g_harmless = false; } // h: a fault that somebody deals with
    if (has('q')) { g_harmless = true; fault(); } // q: the same, and the game is closed at once, before scripts run again
    std::fflush(stdout); if (has('c')) fault(); if (has('s')) return deep(1); // c: crash, s: the stack is full
    TerminateProcess(GetCurrentProcess(), 0); // as the launchers end the game: hard
}
