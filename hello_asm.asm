section .data
    msg db "Hello, World!", 0xA ; db = define byte, 0xA = newline
    len equ $ - msg ; $ = current address, equ = define constant at assembly time

section .text
    global _start

_start:
    mov rax, 0x2000004
    mov rdi, 1
    lea rsi, [rel msg]   ; ← use lea + rel instead of mov rsi, msg
    mov rdx, len
    syscall

    mov rax, 0x2000001
    xor rdi, rdi
    syscall