; ================================================================
; Lab 5 — Task 5: BCD Addition of Two 8-bit Packed BCD Numbers
;
; Packed BCD (Binary Coded Decimal): each byte holds 2 decimal
; digits encoded in separate nibbles.
;   High nibble (bits 7-4) = tens digit
;   Low  nibble (bits 3-0) = units digit
;   e.g., 0x57 = decimal 57, 0x43 = decimal 43
;
; Result is stored in two subsequent memory locations:
;   bcd_out[0] = BCD result byte (two decimal digits)
;   bcd_out[1] = carry byte (0 or 1, becomes the hundreds digit)
;
; Algorithm — emulates the x86 DAA instruction (unavailable in 64-bit):
;   Step 1: Inspect the low nibbles of both operands before adding.
;           If their sum exceeds 9, a units correction (+6) is needed.
;   Step 2: Perform the binary addition of the two BCD bytes (16-bit).
;   Step 3: If a units correction is needed, add 6 to correct the
;           low (units) nibble back into valid BCD range 0-9.
;   Step 4: If the 16-bit result now exceeds 0x9F (i.e., the tens
;           digit has overflowed BCD), add 0x60 to correct it and
;           set carry = 1; otherwise carry = 0.
;
; Registers used:
;   RAX / AX  — primary 16-bit accumulator; holds binary sum
;               and BCD-corrected result
;   RBX / BX  — holds the second BCD operand (zero-extended)
;   RCX / CX  — pre-add sum of low nibbles (units digits);
;               used to decide whether low correction is needed
;   RDX / DX  — scratch for nibble extraction
;   R8 / R8B  — carry output (0 = no carry, 1 = carry)
;   RSI       — string pointer for sys_write syscalls
;   RDI       — file descriptor (1 = stdout)
;   RCL / CL  — scratch in print_bcd_byte to hold original AL
;
; Build (macOS):
;   nasm -f macho64 bcd_add.asm -o bcd_add.o
;   ld -macos_version_min 10.7 -syslibroot $(xcrun --sdk macosx --show-sdk-path) \
;      -lSystem -e _start bcd_add.o -o bcd_add
; ================================================================

section .data

    ; ---- Example 1: BCD 57 + BCD 43 ----
    ; Expected decimal result: 100 → BCD result byte = 0x00, carry = 1
    ex1_a   db  0x57
    ex1_b   db  0x43
    hdr1    db  "BCD 57 + BCD 43  ->  result=", 0
    hdr1_l  equ $ - hdr1

    ; ---- Example 2: BCD 13 + BCD 08 ----
    ; Variant numbers: 13 (odd) and 08 (even) from student #25
    ; Expected decimal result: 21 → BCD result byte = 0x21, carry = 0
    ex2_a   db  0x13
    ex2_b   db  0x08
    hdr2    db  "BCD 13 + BCD 08  ->  result=", 0
    hdr2_l  equ $ - hdr2

    carry_lbl   db  "  carry=", 0
    carry_lbl_l equ $ - carry_lbl

    newline     db  10
    nl_l        equ 1

section .bss
    ; Two subsequent memory locations per result:
    ;   [0] = packed BCD result byte
    ;   [1] = carry (0 or 1)
    bcd_out     resb 2

    char_buf    resb 4      ; scratch buffer for single-character prints

section .text
    global _start

; ----------------------------------------------------------------
; bcd_add_fn
; Purpose : Adds two 8-bit packed BCD numbers with BCD correction.
; Input   : AL = first  BCD byte  (e.g., 0x57 for decimal 57)
;           BL = second BCD byte  (e.g., 0x43 for decimal 43)
; Output  : AL = BCD result byte  (e.g., 0x00 for "00")
;           R8B= carry out        (0 = no carry, 1 = carry)
; Clobbers: AX, BX, CX, DX, R8
; ----------------------------------------------------------------
bcd_add_fn:
    ; Zero-extend both operands to 16-bit to allow sums > 0xFF
    movzx eax, al               ; EAX = first  BCD byte (AL unchanged)
    movzx ebx, bl               ; EBX = second BCD byte (BL unchanged)

    ; ---- Step 1: Pre-check units digits (low nibbles) ----
    ; Extract low nibbles before adding so we know whether a units
    ; correction (+6) is needed regardless of inter-nibble borrows.
    mov cx, ax
    and cx, 0x000F              ; CX = units digit of operand A (0-9)
    mov dx, bx
    and dx, 0x000F              ; DX = units digit of operand B (0-9)
    add cx, dx                  ; CX = sum of units digits (0-18)
    ; If CX > 9, the units result will not be valid BCD → correction needed.

    ; ---- Step 2: Binary addition ----
    add ax, bx                  ; AX = raw binary sum (range: 0x00 to 0x0132 for
                                ; the worst case 0x99 + 0x99)

    ; ---- Step 3: Units (low nibble) BCD correction ----
    cmp cx, 9                   ; was the sum of units > 9?
    jle .check_tens             ; no  → low nibble is already valid BCD
    add ax, 6                   ; yes → add 6 to skip the six invalid states
                                ; (0xA–0xF) and wrap back into BCD range

.check_tens:
    ; ---- Step 4: Tens (high nibble) BCD correction + carry ----
    xor r8, r8                  ; assume carry = 0
    cmp ax, 0x009F              ; is the (possibly corrected) result > 0x9F?
    jle .done                   ; no  → tens digit is valid BCD, carry = 0
    add ax, 0x0060              ; yes → add 0x60 to correct tens digit
    mov r8b, 1                  ; carry out = 1 (result exceeded two digits)
    sub ax, 0x0100              ; remove the carry from AX so AL holds only
                                ; the two-digit BCD result (0x00–0x99)

.done:
    ret                         ; AL = BCD result, R8B = carry

; ----------------------------------------------------------------
; print_bcd_byte
; Purpose : Prints a packed BCD byte as two ASCII decimal digits.
; Input   : AL = packed BCD byte (high nibble = tens, low = units)
; Output  : two characters written to stdout  (e.g., 0x57 → "57")
; Clobbers: RAX, RCX, RSI, RDI, RDX
; ----------------------------------------------------------------
print_bcd_byte:
    mov cl, al                  ; CL = full BCD byte (save before shift)

    ; ---- Print tens digit ----
    shr al, 4                   ; AL = tens digit (0-9)
    add al, '0'                 ; convert to ASCII
    mov [rel char_buf], al      ; store in print buffer

    ; ---- Print units digit ----
    mov al, cl                  ; restore original byte
    and al, 0x0F                ; AL = units digit (0-9)
    add al, '0'                 ; convert to ASCII
    mov [rel char_buf + 1], al  ; store next byte in buffer

    ; ---- Single sys_write for both digits ----
    mov rax, 0x2000004          ; macOS sys_write
    mov rdi, 1                  ; fd = stdout
    lea rsi, [rel char_buf]
    mov rdx, 2                  ; write 2 bytes
    syscall
    ret

; ----------------------------------------------------------------
; print_carry
; Purpose : Prints the carry byte (0 or 1) as an ASCII character.
; Input   : R8B = carry value (0 or 1)
; Clobbers: RAX, RSI, RDI, RDX
; ----------------------------------------------------------------
print_carry:
    mov al, r8b
    add al, '0'                 ; '0' or '1'
    mov [rel char_buf + 2], al
    mov rax, 0x2000004
    mov rdi, 1
    lea rsi, [rel char_buf + 2]
    mov rdx, 1
    syscall
    ret

_start:

    ; ================================================================
    ; Example 1: BCD 57 + BCD 43
    ;   Binary: 0x57 + 0x43 = 0x9A
    ;   Low nibbles: 7 + 3 = 10 > 9  → add 6: 0x9A + 6 = 0xA0
    ;   0xA0 > 0x9F                   → add 0x60: 0xA0 + 0x60 = 0x100
    ;   Result = 0x00, carry = 1  (decimal: 57 + 43 = 100)
    ; ================================================================
    mov  rax, 0x2000004
    mov  rdi, 1
    lea  rsi, [rel hdr1]
    mov  rdx, hdr1_l - 1        ; -1 to exclude null terminator
    syscall

    movzx rax, byte [rel ex1_a] ; AL = 0x57  (BCD 57)
    movzx rbx, byte [rel ex1_b] ; BL = 0x43  (BCD 43)
    call bcd_add_fn

    ; Store result in subsequent memory locations
    mov  [rel bcd_out],     al  ; bcd_out[0] = BCD result byte
    mov  [rel bcd_out + 1], r8b ; bcd_out[1] = carry

    ; Print BCD result digits
    mov  al, [rel bcd_out]
    call print_bcd_byte

    ; Print carry label and value
    mov  rax, 0x2000004
    mov  rdi, 1
    lea  rsi, [rel carry_lbl]
    mov  rdx, carry_lbl_l - 1
    syscall
    call print_carry

    mov  rax, 0x2000004
    mov  rdi, 1
    lea  rsi, [rel newline]
    mov  rdx, nl_l
    syscall

    ; ================================================================
    ; Example 2: BCD 13 + BCD 08  (variant numbers for student #25)
    ;   Binary: 0x13 + 0x08 = 0x1B
    ;   Low nibbles: 3 + 8 = 11 > 9  → add 6: 0x1B + 6 = 0x21
    ;   0x21 <= 0x9F                  → no tens correction, carry = 0
    ;   Result = 0x21, carry = 0  (decimal: 13 + 8 = 21)
    ; ================================================================
    mov  rax, 0x2000004
    mov  rdi, 1
    lea  rsi, [rel hdr2]
    mov  rdx, hdr2_l - 1
    syscall

    movzx rax, byte [rel ex2_a] ; AL = 0x13  (BCD 13)
    movzx rbx, byte [rel ex2_b] ; BL = 0x08  (BCD 08)
    call bcd_add_fn

    mov  [rel bcd_out],     al
    mov  [rel bcd_out + 1], r8b

    mov  al, [rel bcd_out]
    call print_bcd_byte

    mov  rax, 0x2000004
    mov  rdi, 1
    lea  rsi, [rel carry_lbl]
    mov  rdx, carry_lbl_l - 1
    syscall
    call print_carry

    mov  rax, 0x2000004
    mov  rdi, 1
    lea  rsi, [rel newline]
    mov  rdx, nl_l
    syscall

    ; ---- Exit ----
    mov  rax, 0x2000001
    xor  rdi, rdi
    syscall
