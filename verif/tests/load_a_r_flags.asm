; load_a_r_flags.asm – LD-17
;
; Flags after LD A,R (ED 5F) and LD A,I (ED 57)
; (regression test for upstream PR 10).
; S and Z must come from the value loaded into A.  Before the fix, LD A,R took
; them from I.  H and N are cleared, P/V is a copy of IFF2, C is unchanged.
;
; The expected S and Z are worked out from A, so the test holds whether or not
; the core is built with TV80_REFRESH (without it, LD A,R always loads 0).

    .module load_a_r_flags

_sim_ctl_port = 0x80
_timeout_port = 0x82

    .area PROGMEM (ABS)
    .org 0x0000
    jp  main

    .org 0x0100

; Set I to A, then preset A=0xFF with S=1, Z=0, H=1, N=1, C=1.
set_i:
    .db  0xED, 0x47                 ; LD I,A
    ld   a, #0x02
    out  (_timeout_port), a
    ld   a, #0x01
    out  (_timeout_port), a
    xor  a, a
    sub  a, #0x01
    ret

; Check the flags against A.  D = expected P/V and C bits.
; Returns with A = the loaded value.
check:
    push af
    pop  bc                         ; B = loaded value, C = flags
    ld   a, b
    and  a, #0x80                   ; S = bit 7 of the loaded value
    or   a, d
    ld   d, a
    ld   a, b
    or   a, a
    jp   nz, check_cmp
    ld   a, d
    or   a, #0x40                   ; Z = loaded value is zero
    ld   d, a
check_cmp:
    ld   a, c
    and  a, #0xD7                   ; ignore undocumented flag bits 3 and 5
    cp   a, d
    jp   nz, test_fail
    ld   a, b
    ret

main:
    ld  sp, #0xFFFF

    ;========================================================
    ; IFF2 = 0: P/V must be 0
    ;========================================================
    di

    ; I = 0x00
    ld   a, #0x00
    call set_i
    .db  0xED, 0x5F                 ; LD A,R
    ld   d, #0x01
    call check
    ld   a, #0x00
    call set_i
    .db  0xED, 0x57                 ; LD A,I
    ld   d, #0x01
    call check
    cp   a, #0x00
    jp   nz, test_fail

    ; I = 0x35
    ld   a, #0x35
    call set_i
    .db  0xED, 0x5F                 ; LD A,R
    ld   d, #0x01
    call check
    ld   a, #0x35
    call set_i
    .db  0xED, 0x57                 ; LD A,I
    ld   d, #0x01
    call check
    cp   a, #0x35
    jp   nz, test_fail

    ; I = 0x80
    ld   a, #0x80
    call set_i
    .db  0xED, 0x5F                 ; LD A,R
    ld   d, #0x01
    call check
    ld   a, #0x80
    call set_i
    .db  0xED, 0x57                 ; LD A,I
    ld   d, #0x01
    call check
    cp   a, #0x80
    jp   nz, test_fail

    ;========================================================
    ; IFF2 = 1: P/V must be 1
    ;========================================================
    ei

    ; I = 0x00
    ld   a, #0x00
    call set_i
    .db  0xED, 0x5F                 ; LD A,R
    ld   d, #0x05
    call check
    ld   a, #0x00
    call set_i
    .db  0xED, 0x57                 ; LD A,I
    ld   d, #0x05
    call check
    cp   a, #0x00
    jp   nz, test_fail

    ; I = 0x35
    ld   a, #0x35
    call set_i
    .db  0xED, 0x5F                 ; LD A,R
    ld   d, #0x05
    call check
    ld   a, #0x35
    call set_i
    .db  0xED, 0x57                 ; LD A,I
    ld   d, #0x05
    call check
    cp   a, #0x35
    jp   nz, test_fail

    ; I = 0x80
    ld   a, #0x80
    call set_i
    .db  0xED, 0x5F                 ; LD A,R
    ld   d, #0x05
    call check
    ld   a, #0x80
    call set_i
    .db  0xED, 0x57                 ; LD A,I
    ld   d, #0x05
    call check
    cp   a, #0x80
    jp   nz, test_fail

test_pass:
    ld  a, #0x01
    out (_sim_ctl_port), a
    halt

test_fail:
    ld  a, #0x02
    out (_sim_ctl_port), a
    halt
