; The same as the __asm__ part of safe.hpp, for a build with Visual Studio (tests/msvc_build.bat).
.code
PUBLIC leonida_guarded, leonida_guarded_out
EXTERN leonida_on_fall:PROC
leonida_guarded PROC FRAME:leonida_on_fall
    sub rsp, 40
    .allocstack 40
    .endprolog
    mov rax, rcx
    mov rcx, rdx
    call rax
    nop
leonida_guarded_out::
    add rsp, 40
    ret
leonida_guarded ENDP
END
