// A fault or no memory on a thread of the add-on ends that thread only. Arguments: none for the guarded ones; "old fault" or "old memory"
// does the same on a thread as it was before, which has to end this program.
#include <windows.h>
#include <cstdio>
#include <cstring>
#include <vector>
#include "../src/safe.hpp"
using namespace addon;
static int g_failed = 0, g_gone = 0;
static void check(bool ok, const char* what) { std::printf("%s %s\n", ok ? "ok  " : "FAIL", what); g_failed += !ok; }
static SRWLOCK g_lock = SRWLOCK_INIT; static safe::Owner g_owner; static CRITICAL_SECTION g_section; static bool g_in = false;
static volatile int* volatile g_nowhere = nullptr; static volatile std::size_t g_much = (std::size_t)1 << 48; // more than the address space: wine on Linux hands out 1 << 46 and the test is killed while filling it
static DWORD fault(void*) { AcquireSRWLockExclusive(&g_lock); g_owner.mine(); return (DWORD)*g_nowhere; }
static DWORD memory(void*) { std::vector<char> v; v.resize(g_much); return (DWORD)v[g_much - 1]; }
static DWORD call(void*) { ((void (*)())g_nowhere)(); return 0; }
static DWORD deep(void*) { EnterCriticalSection(&g_section); g_in = true; RaiseException(0xC0000006, 0, 0, nullptr); return 0; }
#ifdef _MSC_VER // g++ has no __try
static DWORD caught_inside(void* p) { __try { (void)*g_nowhere; } __except (1) { *(int*)p = 7; } return 3; }
#endif
static DWORD fine(void* p) { *(int*)p = 5; return 0; }
static void gone() { ++g_gone; if (g_owner.is_me()) { g_owner.nobody(); ReleaseSRWLockExclusive(&g_lock); } if (g_in) { g_in = false; LeaveCriticalSection(&g_section); } }
static DWORD WINAPI old_fault(void*) { return fault(nullptr); }
static DWORD WINAPI old_memory(void*) { return memory(nullptr); }
static void run(LPTHREAD_START_ROUTINE f, void* p = nullptr) { const HANDLE t = CreateThread(nullptr, 0, f, p, 0, nullptr); WaitForSingleObject(t, INFINITE); CloseHandle(t); }
int main(int n, char** v)
{
    SetErrorMode(SEM_FAILCRITICALERRORS | SEM_NOGPFAULTERRORBOX); InitializeCriticalSection(&g_section);
    if (n > 2) { run(std::strcmp(v[2], "fault") ? old_memory : old_fault); std::printf("still here\n"); return 0; }
    safe::begin(); int x = 0;
    run(safe::thread<safe::markers, fault, gone>); check(g_gone == 1 && safe::g_fell[safe::markers] == 0xC0000005, "a fault ends the thread only"); check(TryAcquireSRWLockExclusive(&g_lock), "the lock it held is open"); ReleaseSRWLockExclusive(&g_lock);
    run(safe::thread<safe::layer, memory, gone>); check(g_gone == 2 && safe::g_fell[safe::layer] == 0xC0000017, "no memory ends the thread only");
    run(safe::thread<safe::updates, call, gone>); check(g_gone == 3 && safe::g_fell[safe::updates] == 0xC0000005, "a call to nowhere");
    run(safe::thread<safe::pictures, deep, gone>); check(g_gone == 4 && safe::g_fell[safe::pictures] == 0xC0000006 && TryEnterCriticalSection(&g_section), "a file that can't be read any more, inside a lock");
#ifdef _MSC_VER // g++ has no __try
    run(safe::thread<safe::mouse, caught_inside, gone>, &x); check(g_gone == 4 && x == 7 && !safe::g_fell[safe::mouse], "a fault that somebody nearer takes care of is left to them");
#endif
    run(safe::thread<safe::mouse, fine, gone>, &x); check(g_gone == 4 && x == 5, "an ordinary end");
    for (int i = 0; i < 2000; ++i) run(safe::thread<safe::layer, memory, gone>); check(g_gone == 2004, "2,000 times");
    std::printf("%d failed\n", g_failed); return g_failed;
}
