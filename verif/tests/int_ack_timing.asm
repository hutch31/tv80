; int_ack_timing.asm - INT-08, NMI-06
;
; Generates interrupt responses for the cocotb monitor to time:
;   NMI and IM 2 taken from running code and from HALT, and IM 0 (RST 38H) and
;   IM 1 taken from HALT.
;
; In the running cases the request is moved one clock at a time across the
; "work" routine, so it lands on every instruction boundary in it. After each
; interrupt the program checks that:
;   - the handler ran exactly once
;   - AF from "work" matches a run without an interrupt
;   - SP is back to its starting value
;
; The program writes a scenario number to port 0x93 before each request. The
; cocotb test uses it to pick the expected number of clocks.
;
; The INT-acknowledge byte is 0xFF: RST 38H in IM 0, and the low byte of the
; vector table address in IM 2 (I = 0x80, so the vector is at 0x80FF).

    .module int_ack_timing

_sim_ctl_port = 0x80
_intr_cntdwn  = 0x90
_scenario     = 0x93
_nmi_cntdwn   = 0x95

COUNT      = 0x8000         ; handler entry counter
DELAY      = 0x8001         ; current request delay
REF_AF     = 0x8002         ; AF from "work" without an interrupt
SCRATCH    = 0x8010
VECTOR     = 0x80FF
STACK_TOP  = 0xFF00
LAST_DELAY = 200            ; longer than "work"

    .area PROGMEM (ABS)
    .org 0x0000
    jp  main

    .org 0x0038
int_handler:
    push af
    ld  a, (COUNT)
    inc a
    ld  (COUNT), a
    pop af
    ei
    reti

    .org 0x0066
nmi_handler:
    push af
    ld  a, (COUNT)
    inc a
    ld  (COUNT), a
    pop af
    retn

    .org 0x0100
main:
    ld  sp, #STACK_TOP
    ld  hl, #im2_handler
    ld  (VECTOR), hl
    ld  a, #0x80
    ld  i, a

    call work               ; reference result, no interrupt
    push af
    pop hl
    ld  (REF_AF), hl

    ; 1: NMI from running code
    ld  a, #1
    out (_scenario), a
    ld  c, #_nmi_cntdwn
    call sweep

    ; 2: NMI from HALT
    ld  a, #2
    out (_scenario), a
    ld  c, #_nmi_cntdwn
    call from_halt

    ; 3: IM 0 from HALT
    ld  a, #3
    out (_scenario), a
    im  0
    ei
    ld  c, #_intr_cntdwn
    call from_halt

    ; 4: IM 1 from HALT
    ld  a, #4
    out (_scenario), a
    im  1
    ld  c, #_intr_cntdwn
    call from_halt

    ; 5: IM 2 from running code
    ld  a, #5
    out (_scenario), a
    im  2
    ld  c, #_intr_cntdwn
    call sweep

    ; 6: IM 2 from HALT
    ld  a, #6
    out (_scenario), a
    ld  c, #_intr_cntdwn
    call from_halt

    ld  a, #0x01
    out (_sim_ctl_port), a
    halt

test_fail:
    ld  a, #0x02
    out (_sim_ctl_port), a
    halt

;------------------------------------------------------------------
; Run "work" with the request delayed by 2..LAST_DELAY clocks.
; C = countdown port
;------------------------------------------------------------------
sweep:
    ld  a, #2
sweep_next:
    ld  (DELAY), a
    xor a, a
    ld  (COUNT), a
    ld  a, (DELAY)
    out (c), a
    call work
    push af
    pop hl
    ld  de, (REF_AF)
    or  a, a
    sbc hl, de
    jp  nz, test_fail       ; A or flags damaged by the interrupt
    ld  b, #4
sweep_wait:                 ; let a late request arrive
    djnz sweep_wait
    call check_once
    ld  a, (DELAY)
    inc a
    cp  a, #LAST_DELAY+1
    jp  nz, sweep_next
    ret

from_halt:
    xor a, a
    ld  (COUNT), a
    ld  a, #30
    out (c), a
    halt
    call check_once
    ret

; Handler ran once, and SP is two return addresses below STACK_TOP
check_once:
    ld  a, (COUNT)
    cp  a, #1
    jp  nz, test_fail
    ld  hl, #0
    add hl, sp
    ld  de, #STACK_TOP-4
    or  a, a
    sbc hl, de
    jp  nz, test_fail
    ret

;------------------------------------------------------------------
; Instructions of different lengths whose result depends on each one.
; Preserves C, which holds the countdown port.
;------------------------------------------------------------------
work:
    ld  a, #0x11
    ld  b, #0x22
    add a, b
    ld  hl, #SCRATCH
    ld  (hl), a
    inc (hl)
    ld  a, (hl)
    scf
    adc a, a
    ld  ix, #SCRATCH
    add a, 0 (ix)
    rlc 0 (ix)
    xor a, 0 (ix)
    push af
    inc sp
    dec sp
    pop de
    add a, d
    neg
    ret

    .org 0x0300
im2_handler:
    push af
    ld  a, (COUNT)
    inc a
    ld  (COUNT), a
    pop af
    ei
    reti
