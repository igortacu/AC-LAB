; Program 3: Rocket Fuel Calculator -- Arithmetic Operations
; Theme   : Space Exploration -- Moon mission fuel budget
; Concepts: IMUL, DIV, CALL/RET, integer-to-ASCII conversion

section .data
    dist_km     dq  384400
    fuel_per_km dq  2
    reserve_pct dq  10

    lbl_dist    db  'Distance (km)  : '
    lbl_fuel    db  'Fuel needed (L): '
    lbl_rsrv    db  'Reserve    (L) : '
    lbl_total   db  'TOTAL      (L) : '
    LBL_LEN     equ 18

section .bss
    num_buf     resb 22
    saved_rsrv  resq 1

section .text
    global _start

print_uint64:
    lea  rsi, [rel num_buf]
    add  rsi, 21
    mov  byte [rsi], 10
    dec  rsi

    mov  rax, rbx
    mov  rcx, 10

.digit_loop:
    xor  rdx, rdx
    div  rcx
    add  dl, '0'
    mov  [rsi], dl
    dec  rsi
    test rax, rax
    jnz  .digit_loop

    inc  rsi

    lea  rdx, [rel num_buf]
    add  rdx, 22
    sub  rdx, rsi

    mov  rax, 0x2000004
    mov  rdi, 1
    syscall
    ret

_start:
    ; ---- Compute base fuel ----
    mov  rax, [rel dist_km]
    imul rax, [rel fuel_per_km]
    mov  rbx, rax

    ; ---- Compute 10% reserve ----
    mov  rax, rbx
    imul rax, [rel reserve_pct]
    mov  rcx, 100
    xor  rdx, rdx
    div  rcx
    mov  [rel saved_rsrv], rax

    ; ---- Print Distance ----
    mov  rax, 0x2000004
    mov  rdi, 1
    lea  rsi, [rel lbl_dist]
    mov  rdx, LBL_LEN
    syscall
    mov  rbx, [rel dist_km]
    call print_uint64

    ; ---- Print Base Fuel ----
    mov  rax, 0x2000004
    mov  rdi, 1
    lea  rsi, [rel lbl_fuel]
    mov  rdx, LBL_LEN
    syscall
    mov  rax, [rel dist_km]
    imul rax, [rel fuel_per_km]
    mov  rbx, rax
    call print_uint64

    ; ---- Print Reserve ----
    mov  rax, 0x2000004
    mov  rdi, 1
    lea  rsi, [rel lbl_rsrv]
    mov  rdx, LBL_LEN
    syscall
    mov  rbx, [rel saved_rsrv]
    call print_uint64

    ; ---- Print Total ----
    mov  rax, 0x2000004
    mov  rdi, 1
    lea  rsi, [rel lbl_total]
    mov  rdx, LBL_LEN
    syscall
    mov  rax, [rel dist_km]
    imul rax, [rel fuel_per_km]
    add  rax, [rel saved_rsrv]
    mov  rbx, rax
    call print_uint64

    ; ---- Exit ----
    mov  rax, 0x2000001
    xor  rdi, rdi
    syscall