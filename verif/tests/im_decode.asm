; im_decode.asm – INT-07
;
; Interrupt mode decode (regression test for upstream PR 11).
;   ED 56, ED 76  select IM 1
;   ED 5E, ED 7E  select IM 2
;   ED 77         is not an IM instruction and must leave the mode unchanged
; Before the fix, the Verilog decoded ED 77 as IM 2 and ignored ED 7E.
;
; The mode is observed by taking an interrupt.  IM 1 enters the handler at
; 0x0038, IM 2 enters isr_im2 through the vector at 0x8000 (I=0x80, and the
; cocotb io_model drives int_ack_byte=0x00).

    .module im_decode

_sim_ctl_port = 0x80
_timeout_port = 0x82
_intr_cntdwn  = 0x90

ISR_FLAG = 0x8010                   ; 0 = none, 1 = IM 1 handler, 2 = IM 2 handler

    .area PROGMEM (ABS)
    .org 0x0000
    jp  main

    .org 0x0038
    ld   a, #1
    ld   (ISR_FLAG), a
    reti

isr_im2:
    ld   a, #2
    ld   (ISR_FLAG), a
    reti

    .org 0x0100

; Take one interrupt.  Returns A = number of the handler that ran (0 = none).
take_int:
    ld   a, #0x02
    out  (_timeout_port), a
    ld   a, #0x01
    out  (_timeout_port), a
    xor  a, a
    ld   (ISR_FLAG), a
    ei
    ld   a, #3
    out  (_intr_cntdwn), a
    ld   b, #20
take_int_wait:
    djnz take_int_wait
    di
    ld   a, (ISR_FLAG)
    ret

main:
    ld  sp, #0xFFFF
    ld  hl, #isr_im2
    ld  (0x8000), hl
    ld  a, #0x80
    .db 0xED, 0x47                  ; LD I,A

    ; ED 56: expect IM 1
    .db  0xED, 0x56
    call take_int
    cp   a, #1
    jp   nz, test_fail

    ; ED 56 then ED 7E: expect IM 2
    .db  0xED, 0x56
    .db  0xED, 0x7E
    call take_int
    cp   a, #2
    jp   nz, test_fail

    ; ED 56 then ED 77: expect IM 1
    .db  0xED, 0x56
    .db  0xED, 0x77
    call take_int
    cp   a, #1
    jp   nz, test_fail

    ; ED 5E: expect IM 2
    .db  0xED, 0x5E
    call take_int
    cp   a, #2
    jp   nz, test_fail

    ; ED 5E then ED 77: expect IM 2
    .db  0xED, 0x5E
    .db  0xED, 0x77
    call take_int
    cp   a, #2
    jp   nz, test_fail

    ; ED 5E then ED 76: expect IM 1
    .db  0xED, 0x5E
    .db  0xED, 0x76
    call take_int
    cp   a, #1
    jp   nz, test_fail

    ; ED 76 then ED 5E: expect IM 2
    .db  0xED, 0x76
    .db  0xED, 0x5E
    call take_int
    cp   a, #2
    jp   nz, test_fail

    ; ED 7E then ED 56: expect IM 1
    .db  0xED, 0x7E
    .db  0xED, 0x56
    call take_int
    cp   a, #1
    jp   nz, test_fail

test_pass:
    ld  a, #0x01
    out (_sim_ctl_port), a
    halt

test_fail:
    ld  a, #0x02
    out (_sim_ctl_port), a
    halt
