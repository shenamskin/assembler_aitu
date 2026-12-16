; numeric_inspector.asm - Assignment 1: Numeric Data Inspector
; NASM, x86-64, built and debugged in SASM.
; The program prints nothing: every result is checked in the debugger
; (registers window + memory window).

%include "io64.inc"
default rel                 ; addresses are taken relative to RIP, otherwise
                            ; gcc refuses to link (it builds a PIE executable)

MULTIPLIER  equ 3           ; just a name for the number 3, no memory is used

section .data
    byte_value      db 0x2A                 ; size 1 byte
    word_value      dw 0x1234               ; size 2 bytes
    dword_value     dd 0x12345678           ; size 4 bytes
    qword_value     dq 0x1122334455667788   ; size 8 bytes
    first_number    dq 125
    second_number   dq 8
    signed_number   dq -37                  ; kept as 0xFFFFFFFFFFFFFFDB

section .bss
    alignb 8
    copy_byte       resq 1      ; copies of the six loaded values
    copy_word       resq 1
    copy_dword      resq 1
    copy_qword      resq 1
    copy_first      resq 1
    copy_second     resq 1
    copies_ok       resq 1      ; becomes 1 when every copy equals its source

    sum_result      resq 1      ; expected 133
    diff_result     resq 1      ; expected 117
    product_result  resq 1      ; expected 1000
    quotient_result resq 1      ; expected 15
    remainder_result resq 1     ; expected 5
    signed_result   resq 1      ; expected -29
    scaled_result   resq 1      ; 125 * MULTIPLIER, expected 375

section .text
global main
main:
    mov rbp, rsp                        ; line from the SASM template, the debugger relies on it

    ; ---------- Part B / Task 1: memory -> registers ----------
    movzx rax, byte [byte_value]        ; 8-bit source, the other 56 bits of RAX are cleared
    movzx rcx, word [word_value]        ; 16-bit source, the other 48 bits of RCX are cleared
    mov   edx, [dword_value]            ; a 32-bit write already wipes the top half of RDX,
                                        ; that is why MOVZX has no 32 -> 64 version
    mov   rsi, [qword_value]            ; sizes are equal, a normal MOV is enough
    mov   r8,  [first_number]           ; R8 = 125
    mov   r9,  [second_number]          ; R9 = 8

    ; ---------- Part B / Task 2: registers -> .bss ----------
    ; x86 has no memory-to-memory MOV, so each value is copied
    ; through the register it was loaded into
    mov [copy_byte],   rax
    mov [copy_word],   rcx
    mov [copy_dword],  rdx
    mov [copy_qword],  rsi
    mov [copy_first],  r8
    mov [copy_second], r9

    ; check: each register must equal its copy in memory
    ; (one operand is a register, the other one is memory)
    xor r10d, r10d                      ; start with "not ok"
    cmp rax, [copy_byte]
    jne .check_done
    cmp rcx, [copy_word]
    jne .check_done
    cmp rdx, [copy_dword]
    jne .check_done
    cmp rsi, [copy_qword]
    jne .check_done
    cmp r8,  [copy_first]
    jne .check_done
    cmp r9,  [copy_second]
    jne .check_done
    inc r10                             ; nothing differed -> 1
.check_done:
    mov [copies_ok], r10

    ; ---------- Part C: arithmetic (R8 = 125, R9 = 8) ----------
    mov rax, r8
    add rax, r9                         ; 125 + 8
    mov [sum_result], rax               ; 133

    mov rax, r8
    sub rax, r9                         ; 125 - 8
    mov [diff_result], rax              ; 117

    mov rax, r8
    imul rax, r9                        ; 125 * 8, the result fits in RAX
    mov [product_result], rax           ; 1000

    ; DIV takes the dividend from the pair RDX:RAX (RDX = upper 64 bits).
    ; RDX still holds 0x12345678 from Task 1, so it must be zeroed,
    ; otherwise the dividend would be a huge number.
    mov rax, r8                         ; lower half of the dividend = 125
    xor edx, edx                        ; upper half = 0
    div r9                              ; RAX <- 125 / 8, RDX <- 125 mod 8
    mov [quotient_result], rax          ; 15
    mov [remainder_result], rdx         ; 5

    ; signed case: the same ADD instruction, the bits are just read as two's complement
    mov r11, [signed_number]            ; 0xFFFFFFFFFFFFFFDB = -37
    add r11, r9                         ; -37 + 8
    mov [signed_result], r11            ; 0xFFFFFFFFFFFFFFE3 = -29

    ; the constant is placed right inside the instruction as an immediate
    imul rax, r8, MULTIPLIER            ; 125 * 3
    mov [scaled_result], rax            ; 375

    xor eax, eax                        ; main returns 0
    ret
