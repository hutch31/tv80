; prefixed_inc_dec16.asm – ALU-14
;
; DD/FD prefix before 16-bit INC/DEC (regression test for upstream PR 12).
; The prefix only redirects HL to IX/IY.  INC/DEC of BC, DE and SP must act
; on the same register as without the prefix.  Before the fix, a prefixed
; INC/DEC DE changed BC instead.
;
; Each case loads known values into BC, DE, HL, SP, IX, IY and F, executes one
; prefixed instruction, then compares every register with the expected values
; that follow the call to "check".  The low bytes are chosen so that most
; cases carry or borrow into the high byte.

    .module prefixed_inc_dec16

_sim_ctl_port = 0x80
_timeout_port = 0x82

; Register save area (same order as the expected-value tables)
SV_BC = 0x8010
SV_DE = 0x8012
SV_HL = 0x8014
SV_SP = 0x8016
SV_IX = 0x8018
SV_IY = 0x801A

    .area PROGMEM (ABS)
    .org 0x0000
    jp  main

    .org 0x0100

; Load the initial register values.  F is set to Z=1, P/V=1, C=1, others 0.
init:
    ld   a, #0x02
    out  (_timeout_port), a
    ld   a, #0x01
    out  (_timeout_port), a
    ld   bc, #0x12FF
    ld   de, #0x3400
    ld   hl, #0x56FF
    ld   ix, #0x7800
    ld   iy, #0x9AFF
    xor  a, a
    scf
    ret

; Save all registers, then compare them with the 12-byte table at the return
; address.  Execution continues after the table.  The saved SP is the value
; inside this routine, which is 2 less than the value after the instruction.
check:
    ld   (SV_BC), bc
    ld   (SV_DE), de
    ld   (SV_HL), hl
    ld   (SV_SP), sp
    ld   (SV_IX), ix
    ld   (SV_IY), iy
    push af
    pop  bc
    ld   a, c
    and  a, #0xD7                   ; ignore undocumented flag bits 3 and 5
    cp   a, #0x45                   ; INC/DEC rr must not change any flag
    jp   nz, test_fail
    pop  hl                         ; HL = expected-value table
    ld   de, #SV_BC
    ld   b, #12
check_loop:
    ld   a, (de)
    cp   a, (hl)
    jp   nz, test_fail
    inc  hl
    inc  de
    djnz check_loop
    jp   (hl)

main:

    ; DD 03: INC BC
    ld   sp, #0xFE00
    call init
    .db  0xDD, 0x03
    call check
    .dw  0x1300, 0x3400, 0x56FF, 0xFDFE, 0x7800, 0x9AFF   ; BC DE HL SP-2 IX IY

    ; DD 13: INC DE
    ld   sp, #0xFE00
    call init
    .db  0xDD, 0x13
    call check
    .dw  0x12FF, 0x3401, 0x56FF, 0xFDFE, 0x7800, 0x9AFF   ; BC DE HL SP-2 IX IY

    ; DD 23: INC IX
    ld   sp, #0xFE00
    call init
    .db  0xDD, 0x23
    call check
    .dw  0x12FF, 0x3400, 0x56FF, 0xFDFE, 0x7801, 0x9AFF   ; BC DE HL SP-2 IX IY

    ; DD 33: INC SP
    ld   sp, #0xFE00
    call init
    .db  0xDD, 0x33
    call check
    .dw  0x12FF, 0x3400, 0x56FF, 0xFDFF, 0x7800, 0x9AFF   ; BC DE HL SP-2 IX IY

    ; DD 0B: DEC BC
    ld   sp, #0xFE00
    call init
    .db  0xDD, 0x0B
    call check
    .dw  0x12FE, 0x3400, 0x56FF, 0xFDFE, 0x7800, 0x9AFF   ; BC DE HL SP-2 IX IY

    ; DD 1B: DEC DE
    ld   sp, #0xFE00
    call init
    .db  0xDD, 0x1B
    call check
    .dw  0x12FF, 0x33FF, 0x56FF, 0xFDFE, 0x7800, 0x9AFF   ; BC DE HL SP-2 IX IY

    ; DD 2B: DEC IX
    ld   sp, #0xFE00
    call init
    .db  0xDD, 0x2B
    call check
    .dw  0x12FF, 0x3400, 0x56FF, 0xFDFE, 0x77FF, 0x9AFF   ; BC DE HL SP-2 IX IY

    ; DD 3B: DEC SP
    ld   sp, #0xFE00
    call init
    .db  0xDD, 0x3B
    call check
    .dw  0x12FF, 0x3400, 0x56FF, 0xFDFD, 0x7800, 0x9AFF   ; BC DE HL SP-2 IX IY

    ; FD 03: INC BC
    ld   sp, #0xFE00
    call init
    .db  0xFD, 0x03
    call check
    .dw  0x1300, 0x3400, 0x56FF, 0xFDFE, 0x7800, 0x9AFF   ; BC DE HL SP-2 IX IY

    ; FD 13: INC DE
    ld   sp, #0xFE00
    call init
    .db  0xFD, 0x13
    call check
    .dw  0x12FF, 0x3401, 0x56FF, 0xFDFE, 0x7800, 0x9AFF   ; BC DE HL SP-2 IX IY

    ; FD 23: INC IY
    ld   sp, #0xFE00
    call init
    .db  0xFD, 0x23
    call check
    .dw  0x12FF, 0x3400, 0x56FF, 0xFDFE, 0x7800, 0x9B00   ; BC DE HL SP-2 IX IY

    ; FD 33: INC SP
    ld   sp, #0xFE00
    call init
    .db  0xFD, 0x33
    call check
    .dw  0x12FF, 0x3400, 0x56FF, 0xFDFF, 0x7800, 0x9AFF   ; BC DE HL SP-2 IX IY

    ; FD 0B: DEC BC
    ld   sp, #0xFE00
    call init
    .db  0xFD, 0x0B
    call check
    .dw  0x12FE, 0x3400, 0x56FF, 0xFDFE, 0x7800, 0x9AFF   ; BC DE HL SP-2 IX IY

    ; FD 1B: DEC DE
    ld   sp, #0xFE00
    call init
    .db  0xFD, 0x1B
    call check
    .dw  0x12FF, 0x33FF, 0x56FF, 0xFDFE, 0x7800, 0x9AFF   ; BC DE HL SP-2 IX IY

    ; FD 2B: DEC IY
    ld   sp, #0xFE00
    call init
    .db  0xFD, 0x2B
    call check
    .dw  0x12FF, 0x3400, 0x56FF, 0xFDFE, 0x7800, 0x9AFE   ; BC DE HL SP-2 IX IY

    ; FD 3B: DEC SP
    ld   sp, #0xFE00
    call init
    .db  0xFD, 0x3B
    call check
    .dw  0x12FF, 0x3400, 0x56FF, 0xFDFD, 0x7800, 0x9AFF   ; BC DE HL SP-2 IX IY

test_pass:
    ld  a, #0x01
    out (_sim_ctl_port), a
    halt

test_fail:
    ld  a, #0x02
    out (_sim_ctl_port), a
    halt
