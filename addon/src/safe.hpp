// The add-on's own threads. VISE ends a plugin whose tick or event faults, but it does not see these threads: a fault in one of
// them would end the game. Here it ends that one thread and what it does. The same when there is no memory: that raises the
// exception of Windows for it, which VISE catches on the script thread and this on the others.
#pragma once
#include <windows.h>

#include <atomic>
#include <new>

namespace addon::safe {

using Work = DWORD (*)(void*);
enum Part { markers, mouse, layer, pictures, clipboard, updates, kParts };
inline constexpr const char* kNames[kParts] = {"the markers of the open map", "the mouse in the menu", "the mod's drawings", "pictures", "copying a link", "the look for updates"};
inline std::atomic<DWORD> g_fell[kParts]{}; // the code of what ended a part, until the script thread has logged it
inline std::atomic<DWORD> g_inside{0};      // the thread that is inside VISE now: what goes wrong there is not ended, VISE's locks would stay closed

} // namespace addon::safe

// Calls work(self). Returns what it returns, or the code of the exception that ended it: nothing in between is cleaned up then.
extern "C" DWORD leonida_guarded(addon::safe::Work work, void* self);
extern "C" char leonida_guarded_out;

#ifdef __GNUC__
#define LEONIDA_USED __attribute__((used)) // only the assembler names it
#else
#define LEONIDA_USED
#endif
// Windows asks this at a fault when nothing nearer to it took care of it.
extern "C" LEONIDA_USED EXCEPTION_DISPOSITION leonida_on_fall(EXCEPTION_RECORD* what, void* frame, CONTEXT* context, void* dispatcher)
{
    const DWORD code = what->ExceptionCode;
    if ((what->ExceptionFlags & (EXCEPTION_UNWINDING | EXCEPTION_EXIT_UNWIND)) || code == EXCEPTION_BREAKPOINT || code == EXCEPTION_SINGLE_STEP || !(code & 0x80000000) ||
        addon::safe::g_inside.load() == GetCurrentThreadId())
        return ExceptionContinueSearch;
    RtlUnwindEx(frame, &leonida_guarded_out, what, reinterpret_cast<void*>(static_cast<ULONG_PTR>(code)), context, static_cast<DISPATCHER_CONTEXT*>(dispatcher)->HistoryTable);
    return ExceptionContinueSearch; // not reached
}

#ifdef __GNUC__ // otherwise tests/msvc_safe.asm
__asm__(".text\n.globl leonida_guarded\n.def leonida_guarded; .scl 2; .type 32; .endef\n.seh_proc leonida_guarded\nleonida_guarded:\n"
        "  subq $40, %rsp\n  .seh_stackalloc 40\n  .seh_endprologue\n  .seh_handler leonida_on_fall, @except\n"
        "  movq %rcx, %rax\n  movq %rdx, %rcx\n  call *%rax\n  nop\n"
        ".globl leonida_guarded_out\nleonida_guarded_out:\n  addq $40, %rsp\n  ret\n.seh_endproc\n");
#endif

namespace addon::safe {

inline void no_memory() { RaiseException(static_cast<DWORD>(0xC0000017) /* STATUS_NO_MEMORY */, EXCEPTION_NONCONTINUABLE, 0, nullptr); }

// Script thread, when VISE starts the add-on.
inline void begin() noexcept { std::set_new_handler(no_memory); }

// A thread for CreateThread. gone() runs in it after a fault: it opens the locks the thread held and tells the others that it is gone.
template <Part P, Work W, void (*Gone)()> DWORD WINAPI thread(void* self)
{
    const DWORD code = leonida_guarded(W, self);
    if (code & 0x80000000) {
        Gone();
        g_fell[P] = code;
    }
    return 0;
}

// A lock whose owner is known, so that gone() can open it.
struct Owner {
    std::atomic<DWORD> id{0};
    void mine() noexcept { id = GetCurrentThreadId(); }
    void nobody() noexcept { id = 0; }
    bool is_me() const noexcept { return id.load() == GetCurrentThreadId(); }
};

} // namespace addon::safe
