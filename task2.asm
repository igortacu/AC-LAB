; ================================================================
; Lab 5.1 — Task 2
; Student number: 25  →  25>15, /2=12.5, round → 13
; Expression sequence: #13 → #8 → #10
;
; Registers used throughout:
;   rax     — primary accumulator / dividend for idiv
;   rbx     — second operand / divisor
;   rcx     — byte count for write syscall
;   rdx     — high half of dividend (cqo), remainder after idiv
;   rdi     — file descriptor (1 = stdout)
;   rsi     — string pointer for write syscall
;   r8–r11  — temporary storage (avoids clobbering rax/rdx across steps)
; ================================================================

section .data

    ; --- Expression 13 --------------------------------------------------
    hdr13   db  "--- Expr 13: z=((-a+b)/c + 2*d)/e ---", 10
    hdr13_l equ $ - hdr13
    var13   db  "a=1 b=5 c=2 d=3 e=4", 10
    var13_l equ $ - var13
    pfx13   db  "z = "
    pfx13_l equ $ - pfx13

    ; --- Expression 8 ---------------------------------------------------
    hdr8    db  "--- Expr 8: z=(-a+b+c+1)^3 / (a-b*c+d)^2 ---", 10
    hdr8_l  equ $ - hdr8
    var8    db  "a=1 b=2 c=1 d=3", 10
    var8_l  equ $ - var8
    pfx8    db  "z = "
    pfx8_l  equ $ - pfx8

    ; --- Expression 10 --------------------------------------------------
    hdr10   db  "--- Expr 10: z=(-a*a+b*b)/(a*a-b*b-5) ---", 10
    hdr10_l equ $ - hdr10
    var10   db  "a=3 b=1", 10
    var10_l equ $ - var10
    pfx10   db  "z = "
    pfx10_l equ $ - pfx10

    nl      db  10               ; bare newline separator
    nl_l    equ $ - nl

section .bss
    dbuf    resb 32              ; digit scratch buffer for print_int

section .text
    global _start

_start:

; ================================================================
; Expression 13:  z = ((-a+b)/c  +  2*d) / e
; Values: a=1, b=5, c=2, d=3, e=4
; Verification:
;   step 1: -a+b  = -1+5 = 4
;   step 2: 4 / c = 4/2  = 2
;   step 3: 2*d   = 2*3  = 6
;   step 4: 2 + 6 = 8
;   step 5: 8 / e = 8/4  = 2   ← expected result
; ================================================================

    ; print header and variable values
    mov  rax, 0x2000004
    mov  rdi, 1
    lea  rsi, [rel hdr13]
    mov  rdx, hdr13_l
    syscall

    mov  rax, 0x2000004
    mov  rdi, 1
    lea  rsi, [rel var13]
    mov  rdx, var13_l
    syscall

    ; step 1: rax = -a + b = -1 + 5 = 4
    mov  rax, -1                ; -a  (a=1)
    add  rax, 5                 ; -a + b  (b=5) = 4

    ; step 2: rax = rax / c = 4 / 2 = 2
    cqo                         ; sign-extend rax into rdx:rax
    mov  rbx, 2                 ; c = 2
    idiv rbx                    ; rax = quotient = 2

    ; step 3: r8 = 2 * d = 2 * 3 = 6
    mov  r8, 2
    imul r8, 3                  ; 2 * d  (d=3) = 6

    ; step 4: rax = (−a+b)/c + 2*d = 2 + 6 = 8
    add  rax, r8

    ; step 5: rax = rax / e = 8 / 4 = 2
    cqo
    mov  rbx, 4                 ; e = 4
    idiv rbx                    ; rax = 2  ← final z13

    ; print "z = " prefix, then result
    push rax
    mov  rax, 0x2000004
    mov  rdi, 1
    lea  rsi, [rel pfx13]
    mov  rdx, pfx13_l
    syscall
    pop  rax
    call print_int

    ; blank line
    mov  rax, 0x2000004
    mov  rdi, 1
    lea  rsi, [rel nl]
    mov  rdx, nl_l
    syscall

; ================================================================
; Expression 8:  z = (-a+b+c+1)^3 / (a-b*c+d)^2
; Values: a=1, b=2, c=1, d=3
; Verification:
;   numer base: -1+2+1+1 = 3       →  3^3 = 27
;   denom base: 1 - 2*1 + 3 = 2   →  2^2 = 4
;   z = 27 / 4 = 6  (integer division, truncated)
; ================================================================

    ; print header and variables
    mov  rax, 0x2000004
    mov  rdi, 1
    lea  rsi, [rel hdr8]
    mov  rdx, hdr8_l
    syscall

    mov  rax, 0x2000004
    mov  rdi, 1
    lea  rsi, [rel var8]
    mov  rdx, var8_l
    syscall

    ; --- numerator: (-a+b+c+1)^3 ---
    mov  rax, -1                ; -a  (a=1)
    add  rax, 2                 ; -a+b  (b=2)   = 1
    add  rax, 1                 ; -a+b+c  (c=1) = 2
    add  rax, 1                 ; -a+b+c+1      = 3
    mov  r8, rax                ; r8 = base = 3
    imul rax, r8                ; rax = base^2  = 9
    imul rax, r8                ; rax = base^3  = 27
    mov  r9, rax                ; r9  = numer   = 27

    ; --- denominator: (a-b*c+d)^2 ---
    mov  rax, 2                 ; b = 2
    imul rax, 1                 ; b*c  (c=1)    = 2
    mov  rbx, rax               ; rbx = b*c     = 2
    mov  rax, 1                 ; a = 1
    sub  rax, rbx               ; a - b*c       = -1
    add  rax, 3                 ; a - b*c + d (d=3) = 2
    imul rax, rax               ; (a-b*c+d)^2   = 4
    mov  rbx, rax               ; rbx = denom   = 4

    ; z = numer / denom = 27 / 4 = 6
    mov  rax, r9                ; rax = 27
    cqo
    idiv rbx                    ; rax = 6  ← final z8

    push rax
    mov  rax, 0x2000004
    mov  rdi, 1
    lea  rsi, [rel pfx8]
    mov  rdx, pfx8_l
    syscall
    pop  rax
    call print_int

    mov  rax, 0x2000004
    mov  rdi, 1
    lea  rsi, [rel nl]
    mov  rdx, nl_l
    syscall

; ================================================================
; Expression 10:  z = (-a*a + b*b) / (a*a - b*b - 5)
; Values: a=3, b=1
; Verification:
;   a*a = 9,  b*b = 1
;   numer = -9 + 1 = -8
;   denom =  9 - 1 - 5 = 3
;   z = -8 / 3 = -2  (integer division, truncated toward zero)
; ================================================================

    ; print header and variables
    mov  rax, 0x2000004
    mov  rdi, 1
    lea  rsi, [rel hdr10]
    mov  rdx, hdr10_l
    syscall

    mov  rax, 0x2000004
    mov  rdi, 1
    lea  rsi, [rel var10]
    mov  rdx, var10_l
    syscall

    ; compute a*a
    mov  rax, 3                 ; a = 3
    imul rax, rax               ; a*a = 9
    mov  r8, rax                ; r8 = a*a = 9

    ; compute b*b
    mov  rax, 1                 ; b = 1
    imul rax, rax               ; b*b = 1
    mov  r9, rax                ; r9 = b*b = 1

    ; numerator: -a*a + b*b = -9 + 1 = -8
    mov  rax, r9                ; rax = b*b = 1
    sub  rax, r8                ; rax = b*b - a*a = -8  (same as -a*a+b*b)
    mov  r10, rax               ; r10 = numer = -8

    ; denominator: a*a - b*b - 5 = 9 - 1 - 5 = 3
    mov  rbx, r8                ; rbx = a*a = 9
    sub  rbx, r9                ; rbx = a*a - b*b = 8
    sub  rbx, 5                 ; rbx = a*a - b*b - 5 = 3

    ; z = numer / denom = -8 / 3 = -2
    mov  rax, r10               ; rax = -8
    cqo                         ; sign-extend for idiv
    idiv rbx                    ; rax = -2  ← final z10

    push rax
    mov  rax, 0x2000004
    mov  rdi, 1
    lea  rsi, [rel pfx10]
    mov  rdx, pfx10_l
    syscall
    pop  rax
    call print_int

    ; ---- exit -----------------------------------------------------------
    mov  rax, 0x2000001
    xor  rdi, rdi
    syscall

; ================================================================
; print_int  — prints signed 64-bit integer in rax to stdout,
;              followed by a newline.
;
; Builds digits right-to-left in dbuf by repeated division by 10,
; then issues a single sys_write for the whole number + newline.
;
; Clobbers: rax, rbx, rcx, rdx, rsi, rdi, r9, r10
; ================================================================
print_int:
    lea  r10, [rel dbuf]
    add  r10, 31                ; r10 → last byte of buffer

    mov  byte [r10], 10         ; newline at the very end
    dec  r10
    mov  ecx, 1                 ; byte count starts with newline

    ; check sign
    mov  r9b, 0
    test rax, rax
    jns  .cvt
    neg  rax
    mov  r9b, 1                 ; mark negative

.cvt:
    test rax, rax
    jnz  .digits
    ; special case: value is zero
    mov  byte [r10], '0'
    inc  ecx
    dec  r10
    jmp  .sign

.digits:
    xor  rdx, rdx               ; clear rdx before unsigned div
    mov  rbx, 10
    div  rbx                    ; rax = quotient, rdx = digit
    add  dl, '0'
    mov  [r10], dl
    dec  r10
    inc  ecx
    test rax, rax
    jnz  .digits

.sign:
    test r9b, r9b
    jz   .write
    mov  byte [r10], '-'
    dec  r10
    inc  ecx

.write:
    inc  r10                    ; advance past the last-decremented position
    mov  rax, 0x2000004
    mov  rdi, 1
    mov  rsi, r10
    mov  rdx, rcx
    syscall
    ret
