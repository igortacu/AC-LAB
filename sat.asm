
section .data
    msg     db  'Mission Control: All systems GO for launch!', 10
    msg_len equ $ - msg

section .text
    global _start

_start:
    mov  rax, 0x2000004     ; macOS sys_write
    mov  rdi, 1             ; stdout
    lea  rsi, [rel msg]     ; RIP-relative pointer
    mov  rdx, msg_len
    syscall

    mov  rax, 0x2000001     ; macOS sys_exit
    xor  rdi, rdi
    syscall
