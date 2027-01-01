; The same as the __asm__ parts of game_map.hpp and room.hpp, for a build with Visual Studio (tests/msvc_build.bat).
.code
PUBLIC leonida_copy, leonida_copy_at, leonida_copy_gone, leonida_swap8, leonida_swap8_at, leonida_swap4, leonida_swap4_at, leonida_swap_gone, leonida_swap16
leonida_copy PROC
    push rdi
    push rsi
    mov rdi, rcx
    mov rsi, rdx
    mov rcx, r8
leonida_copy_at::
    rep movsb
    mov eax, 1
    pop rsi
    pop rdi
    ret
leonida_copy_gone::
    xor eax, eax
    pop rsi
    pop rdi
    ret
leonida_copy ENDP
leonida_swap8 PROC
    mov rax, rdx
leonida_swap8_at::
    lock cmpxchg qword ptr [rcx], r8
    sete al
    movzx eax, al
    ret
leonida_swap8 ENDP
leonida_swap4 PROC
    mov eax, edx
leonida_swap4_at::
    lock cmpxchg dword ptr [rcx], r8d
    sete al
    movzx eax, al
    ret
leonida_swap_gone::
    mov eax, 2
    ret
leonida_swap4 ENDP
leonida_swap16 PROC
    push rbx
    push rsi
    mov r10, rcx
    mov rsi, rdx
    mov rax, [rsi]
    mov rdx, [rsi+8]
    mov rbx, [r8]
    mov rcx, [r8+8]
    lock cmpxchg16b xmmword ptr [r10]
    sete al
    movzx eax, al
    pop rsi
    pop rbx
    ret
leonida_swap16 ENDP
END
