; Program 2: Astronaut Name Entry -- User Input
; Theme   : Space Exploration
; Concepts: sys_read, .bss, saving the return value of syscall

section .data
    prompt      db  'Enter your astronaut name: '
    prompt_len  equ $ - prompt

    resp        db  'Welcome to the crew, '
    resp_len    equ $ - resp

    newline     db  10 ; newline character, 10 = \n in ascii

section .bss
    name_buf    resb 64
    bytes_read  resq 1

section .text
    global _start

_start:
    ; ---- Print prompt ----
    mov  rax, 0x2000004
    mov  rdi, 1
    lea  rsi, [rel prompt]
    mov  rdx, prompt_len
    syscall

    ; ---- Read name from stdin ----
    mov  rax, 0x2000003             ; sys_read (macOS)
    mov  rdi, 0
    lea  rsi, [rel name_buf]
    mov  rdx, 64
    syscall
    mov  [rel bytes_read], rax

    ; ---- Print response prefix ----
    mov  rax, 0x2000004
    mov  rdi, 1
    lea  rsi, [rel resp]
    mov  rdx, resp_len
    syscall

    ; ---- Echo the name back ----
    mov  rax, 0x2000004
    mov  rdi, 1
    lea  rsi, [rel name_buf]
    mov  rdx, [rel bytes_read]
    syscall

    ; ---- Exit ----
    mov  rax, 0x2000001
    xor  rdi, rdi
    syscall