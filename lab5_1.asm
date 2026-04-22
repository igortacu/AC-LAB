; Lab 5.1 (NASM, macOS)
; Number: 25
; Variant selection used in this implementation:
;   25 > 15 -> 25 / 2 = 12.5 -> rounded to 13
;   next: 13 is odd -> +3 => 16 -> adjusted (>15) => 8
;   next: 8 is even -> +2 => 10
; Implemented expressions: 13, 8, 10
;
; Also includes task 1 from the lab:
;   A = (A + B) - (C + D)
;
; Build:
;   nasm -f macho64 lab5_1.asm -o lab5_1.o
;   ld -macos_version_min 10.7 -syslibroot $(xcrun --sdk macosx --show-sdk-path) -lSystem -e _start lab5_1.o -o lab5_1

%macro WRITE 2
    mov  rax, 0x2000004
    mov  rdi, 1
    lea  rsi, [rel %1]
    mov  rdx, %2
    syscall
%endmacro

section .data
    ; ---------- Task 1 constants ----------
    A1 dq 10
    B1 dq 5
    C1 dq 3
    D1 dq 1

    ; ---------- Variant 13 constants ----------
    ; z = ((-a + b)/c + 2*d)/e
    a13 dq 5
    b13 dq 20
    c13 dq 5
    d13 dq 2
    e13 dq 3

    ; ---------- Variant 8 constants ----------
    ; z = (-a + b + c + 1)^3 / (a - b*c + d)^2
    a8 dq 2
    b8 dq 3
    c8 dq 4
    d8 dq 15

    ; ---------- Variant 10 constants ----------
    ; z = (-a*a + b*b) / (a*a - b*b - 5)
    a10 dq 3
    b10 dq 1

    title        db 'Lab 5.1 results (number 25 -> variants 13, 8, 10):', 10
    title_len    equ $ - title

    lbl_expr1    db '1) A = (A + B) - (C + D) = '
    lbl_expr1_len equ $ - lbl_expr1

    lbl_v13      db '2) Variant 13: z = ((-a + b)/c + 2*d)/e = '
    lbl_v13_len  equ $ - lbl_v13

    lbl_v8       db '3) Variant 8 : z = (-a + b + c + 1)^3 / (a - b*c + d)^2 = '
    lbl_v8_len   equ $ - lbl_v8

    lbl_v10      db '4) Variant 10: z = (-a*a + b*b) / (a*a - b*b - 5) = '
    lbl_v10_len  equ $ - lbl_v10

section .bss
    num_buf resb 32

section .text
    global _start

; ------------------------------------------------------------
; print_int64
; Input : RAX = signed 64-bit integer
; Output: prints number followed by '\n'
; Clobbers: RAX, RBX, RCX, RDX, RSI, RDI
; ------------------------------------------------------------
print_int64:
    push rbx
    push rcx
    push rdx
    push rsi
    push rdi

    lea  rsi, [rel num_buf + 31]
    mov  byte [rsi], 10            ; newline
    dec  rsi

    xor  rcx, rcx                  ; rcx = 1 if number is negative
    cmp  rax, 0
    jge  .abs_ready
    mov  rcx, 1
    neg  rax

.abs_ready:
    mov  rbx, 10

.convert_loop:
    xor  rdx, rdx
    div  rbx                       ; unsigned divide: RDX:RAX / 10
    add  dl, '0'
    mov  [rsi], dl
    dec  rsi
    test rax, rax
    jnz  .convert_loop

    cmp  rcx, 0
    je   .emit
    mov  byte [rsi], '-'
    dec  rsi

.emit:
    inc  rsi
    lea  rdx, [rel num_buf + 32]
    sub  rdx, rsi

    mov  rax, 0x2000004
    mov  rdi, 1
    syscall

    pop  rdi
    pop  rsi
    pop  rdx
    pop  rcx
    pop  rbx
    ret

_start:
    WRITE title, title_len

    ; --------------------------------------------------------
    ; 1) A = (A + B) - (C + D)
    ; --------------------------------------------------------
    WRITE lbl_expr1, lbl_expr1_len

    mov  rax, [rel A1]
    add  rax, [rel B1]             ; rax = A + B

    mov  rbx, [rel C1]
    add  rbx, [rel D1]             ; rbx = C + D

    sub  rax, rbx                  ; rax = (A+B) - (C+D)
    call print_int64

    ; --------------------------------------------------------
    ; 2) Variant 13: z = ((-a + b)/c + 2*d)/e
    ; --------------------------------------------------------
    WRITE lbl_v13, lbl_v13_len

    mov  rax, [rel a13]
    neg  rax
    add  rax, [rel b13]            ; rax = -a + b
    cqo
    idiv qword [rel c13]           ; rax = (-a+b)/c

    mov  rbx, [rel d13]
    imul rbx, 2                    ; rbx = 2*d
    add  rax, rbx                  ; rax = (-a+b)/c + 2*d

    cqo
    idiv qword [rel e13]           ; rax = final z
    call print_int64

    ; --------------------------------------------------------
    ; 3) Variant 8: z = (-a + b + c + 1)^3 / (a - b*c + d)^2
    ; --------------------------------------------------------
    WRITE lbl_v8, lbl_v8_len

    mov  rax, [rel a8]
    neg  rax
    add  rax, [rel b8]
    add  rax, [rel c8]
    add  rax, 1                    ; rax = t = -a + b + c + 1

    mov  rbx, rax
    imul rax, rbx                  ; t^2
    imul rax, rbx                  ; t^3
    mov  r8, rax                   ; numerator

    mov  rax, [rel b8]
    imul rax, [rel c8]             ; rax = b*c

    mov  rbx, [rel a8]
    sub  rbx, rax
    add  rbx, [rel d8]             ; rbx = s = a - b*c + d

    mov  rax, rbx
    imul rax, rbx                  ; s^2
    mov  r9, rax                   ; denominator

    mov  rax, r8
    cqo
    idiv r9                        ; rax = numerator / denominator
    call print_int64

    ; --------------------------------------------------------
    ; 4) Variant 10: z = (-a*a + b*b) / (a*a - b*b - 5)
    ; --------------------------------------------------------
    WRITE lbl_v10, lbl_v10_len

    mov  rax, [rel a10]
    imul rax, [rel a10]            ; a^2
    neg  rax                       ; -a^2

    mov  rbx, [rel b10]
    imul rbx, [rel b10]            ; b^2
    add  rax, rbx                  ; numerator = -a^2 + b^2
    mov  r8, rax

    mov  rax, [rel a10]
    imul rax, [rel a10]            ; a^2

    mov  rbx, [rel b10]
    imul rbx, [rel b10]            ; b^2

    sub  rax, rbx
    sub  rax, 5                    ; denominator = a^2 - b^2 - 5
    mov  r9, rax

    mov  rax, r8
    cqo
    idiv r9
    call print_int64

    ; Exit(0)
    mov  rax, 0x2000001
    xor  rdi, rdi
    syscall
