; ================================================================
; Lab 5.1 — Task 1
; Formula : A = (A + B) − (C + D)
; Values  : A=10, B=5, C=3, D=2
; Expected: (10+5) − (3+2) = 15 − 5 = 10
;
; Registers used:
;   rax — holds A; later holds (A+B) and final result
;   rbx — holds B
;   rcx — holds C; later holds (C+D)
;   r8  — holds D  (rdx is reserved for idiv remainder)
;   rsi — string pointer for syscall
;   rdx — byte count for write syscall
;   rdi — file descriptor (1 = stdout)
; ================================================================

section .data
    lbl     db  "A = (A + B) - (C + D)", 10   ; expression heading
    lbl_len equ $ - lbl

    pfx     db  "Result A = "                  ; printed before the number
    pfx_len equ $ - pfx

section .bss
    dbuf    resb 24     ; scratch buffer for integer → ASCII conversion

section .text
    global _start

_start:
    ; ---- print expression label ----------------------------------------
    mov  rax, 0x2000004         ; sys_write (macOS)
    mov  rdi, 1                 ; fd = stdout
    lea  rsi, [rel lbl]
    mov  rdx, lbl_len
    syscall

    ; ---- load the four operands into registers --------------------------
    mov  rax, 10        ; A = 10
    mov  rbx, 5         ; B = 5
    mov  rcx, 3         ; C = 3
    mov  r8,  2         ; D = 2

    ; ---- compute (A + B) ------------------------------------------------
    add  rax, rbx       ; rax = A + B = 15

    ; ---- compute (C + D) ------------------------------------------------
    add  rcx, r8        ; rcx = C + D = 5

    ; ---- A = (A+B) − (C+D) = 15 − 5 = 10 ------------------------------
    sub  rax, rcx       ; rax = 10

    ; ---- print "Result A = " prefix ------------------------------------
    push rax            ; save result across syscall
    mov  rax, 0x2000004
    mov  rdi, 1
    lea  rsi, [rel pfx]
    mov  rdx, pfx_len
    syscall
    pop  rax            ; restore result

    ; ---- print the numeric result (calls print_int below) ---------------
    call print_int

    ; ---- exit -----------------------------------------------------------
    mov  rax, 0x2000001         ; sys_exit
    xor  rdi, rdi               ; exit code 0
    syscall

; ================================================================
; print_int  — prints the signed 64-bit integer in rax to stdout,
;              followed by a newline.
;
; Algorithm: fill dbuf from right to left by repeatedly dividing
; by 10 and converting each remainder to an ASCII digit; prepend
; '-' if negative; then issue a single write syscall.
;
; Clobbers: rax, rbx, rcx, rdx, rsi, rdi, r9, r10
; ================================================================
print_int:
    lea  r10, [rel dbuf]
    add  r10, 23                ; r10 → last byte of buffer

    mov  byte [r10], 10         ; store newline at end
    dec  r10
    mov  ecx, 1                 ; ecx = number of bytes to write (newline counted)

    ; ---- handle sign ---------------------------------------------------
    mov  r9b, 0                 ; r9b = sign flag (0 = positive)
    test rax, rax
    jns  .cvt
    neg  rax                    ; work with absolute value
    mov  r9b, 1                 ; mark as negative

.cvt:
    ; ---- special case: zero --------------------------------------------
    test rax, rax
    jnz  .digits
    mov  byte [r10], '0'
    inc  ecx
    dec  r10
    jmp  .sign

.digits:
    ; ---- convert digits right-to-left ----------------------------------
    xor  rdx, rdx               ; clear high half for div
    mov  rbx, 10
    div  rbx                    ; rax = quotient, rdx = digit (0–9)
    add  dl, '0'                ; digit → ASCII
    mov  [r10], dl
    dec  r10
    inc  ecx
    test rax, rax
    jnz  .digits

.sign:
    ; ---- prepend '-' if negative ---------------------------------------
    test r9b, r9b
    jz   .write
    mov  byte [r10], '-'
    dec  r10
    inc  ecx

.write:
    inc  r10                    ; r10 now points to first character
    mov  rax, 0x2000004         ; sys_write
    mov  rdi, 1                 ; stdout
    mov  rsi, r10
    mov  rdx, rcx               ; byte count
    syscall
    ret
