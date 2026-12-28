;=============================================================================
; QSound/QPrint V1.32 (V1.31 with its bugs fixed) - Sinclair QL sound and printer interface ROM
; basmisc.asm - PSG registers, noises, PAR_USE and system functions for BASIC
;=============================================================================

; ----------------------------------------------------------------------------
; POKE_AY register,value
; FIX 18: only registers 0 to 13, the others are the printer port.
; ----------------------------------------------------------------------------
bas_pokeay:
        movea.w SB_GTINT.w,a2
        jsr     (a2)
        cmp.w   #2,d3
        bne.w   err_bp
        move.w  0(a6,a1.l),d2               ; register
        move.w  2(a6,a1.l),d1               ; value
        bra.w   ay_wrreg

; ----------------------------------------------------------------------------
; CUR_FLASH n: flash rate of the cursor, 0 (normal) to 2 (fast)
; ----------------------------------------------------------------------------
bas_curflash:
        movea.w SB_GTINT.w,a2
        jsr     (a2)
        subq.w  #1,d3
        bne.w   err_bp
        move.w  0(a6,a1.l),d1
        cmpi.w  #2,d1
        bhi.w   err_bp
        moveq   #12,d0                      ; 12, 7 or 3 frames
        lsl.w   #2,d1
        beq.s   curflash_set                ; FIX 22: the normal value is 12, not 11
        subq.w  #1,d0
        sub.w   d1,d0
curflash_set:
        movea.l AYBAS.l,a5
        move.w  d0,AV_FLASH(a5)
        moveq   #0,d0
        rts

; ----------------------------------------------------------------------------
; LIST_AY r0,r1,...,r13: write all the registers
; ----------------------------------------------------------------------------
bas_listay:
        movea.w SB_GTINT.w,a2
        jsr     (a2)
        cmp.w   #$e,d3                      ; 14 values
        bne.w   err_bp
        moveq   #0,d2
listay_loop:
        move.w  0(a6,a1.l),d1
        addq.l  #2,a1
        bsr.w   ay_wr                       ; FIX 17: it skipped the protection of R7
        addq.w  #1,d2
        cmp.w   #$e,d2
        bne.s   listay_loop
        rts

; ----------------------------------------------------------------------------
; r = PEEK_AY(register)
; ----------------------------------------------------------------------------
bas_peekay:
        movea.w SB_GTINT.w,a2
        jsr     (a2)
        subq.w  #1,d3
        bne.w   err_bp
        move.w  0(a6,a1.l),d2
        bsr.w   ay_rd
        move.w  d1,0(a6,a1.l)
        moveq   #3,d4                       ; integer result
        moveq   #0,d0
        rts

; ----------------------------------------------------------------------------
; m = D_MODE: display mode, 4 or 8
; ----------------------------------------------------------------------------
bas_dmode:
        moveq   #-1,d1
        moveq   #-1,d2
        moveq   #SMS_DMOD,d0
        trap    #1                          ; read the display mode
        andi.w  #$ff,d1
        cmpi.b  #8,d1
        beq.s   ret_int
        moveq   #4,d1
        bra.s   ret_int

; ----------------------------------------------------------------------------
; t = D_TYPE: display type, 0 monitor, 1 TV
; ----------------------------------------------------------------------------
bas_dtype:
        moveq   #-1,d1
        moveq   #-1,d2
        moveq   #SMS_DMOD,d0
        trap    #1                          ; read it with the mode
        moveq   #0,d1
        move.b  d2,d1
        bra.s   ret_int

; ----------------------------------------------------------------------------
; n = NET_NR: network station number
; ----------------------------------------------------------------------------
bas_netnr:
        moveq   #0,d1
        move.b  (SYS_VARS+SV_NETNR).l,d1

; ----------------------------------------------------------------------------
; Return the integer D1.W to BASIC
; ----------------------------------------------------------------------------
ret_int:
        move.l  d1,d7
        moveq   #2,d1
        movea.w QA_RESRI.w,a2
        jsr     (a2)                        ; room for two bytes in the arithmetic stack
        movea.l BV_RIP(a6),a1
        subq.l  #2,a1
        move.w  d7,0(a6,a1.l)
        move.l  a1,BV_RIP(a6)
        moveq   #3,d4                       ; integer result
        moveq   #0,d0
        rts

; ----------------------------------------------------------------------------
; PAR_USE name: change the name (three letters) of the PAR device
; ----------------------------------------------------------------------------
bas_paruse:
        bsr.w   get_name
        bne.s   paruse_exit
        subq.w  #3,0(a6,a1.l)               ; three characters?
        bne.w   err_bp
        move.l  2(a6,a1.l),d6
        moveq   #2,d1
paruse_upper:
        rol.l   #8,d6                       ; next letter in the low byte
        cmpi.b  #'a',d6                     ; FIX 2: only letters to upper case,
        bcs.s   paruse_next                 ; it also changed the digits
        cmpi.b  #'z',d6
        bhi.s   paruse_next
        subi.b  #$20,d6
paruse_next:
        dbf     d1,paruse_upper
        rol.l   #8,d6
        move.b  #' ',d6                     ; the space after the name
        movea.l AYBAS.l,a3
        move.l  d6,AV_PARNAME(a3)           ; FIX 1: it was written to the ROM
        moveq   #0,d0
paruse_exit:
        rts

; ----------------------------------------------------------------------------
; BELL, EXPLODE, SHOOT: predefined noises
; ----------------------------------------------------------------------------
bas_bell:
        lea     snd_bell(pc),a1
        bra.w   ay_wrall

bas_explode:
        lea     snd_explode(pc),a1
        bra.w   ay_wrall

bas_shoot:
        lea     snd_shoot(pc),a1
        bra.w   ay_wrall

; ----------------------------------------------------------------------------
; v$ = QDOS$: version of the operating system
; ----------------------------------------------------------------------------
bas_qdos:
        cmpa.l  a3,a5                       ; no parameters
        bne.w   err_bp
        moveq   #6,d1
        movea.w QA_RESRI.w,a0
        jsr     (a0)                        ; room for a string of 4 characters
        movea.l BV_RIP(a6),a1
        subq.l  #6,a1
        move.w  #4,0(a6,a1.l)               ; length
        moveq   #SMS_INFO,d0
        trap    #1                          ; D2 = version, 4 characters
        move.l  d2,2(a6,a1.l)
        move.l  a1,BV_RIP(a6)
        moveq   #1,d4                       ; string result
        rts

; ----------------------------------------------------------------------------
; PAR_STOP: throw the printer buffer away
; ----------------------------------------------------------------------------
bas_parstop:
        movea.l AYBAS.l,a3
        tst.w   AV_PQLEN(a3)                ; is there one?
        beq.w   parstop_exit
        bsr.w   par_free
parstop_exit:
        moveq   #0,d0
        rts

; ----------------------------------------------------------------------------
; get_name - get a parameter that is a string or a plain name.
;
; Entry: A3 parameter (name table entry, relative to A6)
; Exit:  A1 string in the arithmetic stack, relative to A6
;        D0 = 0 or error (condition codes set)
; ----------------------------------------------------------------------------
get_name:
        moveq   #$f,d0
        and.b   1(a6,a3.l),d0
        subq.b  #1,d0                       ; string type?
        bne.s   gname_name                  ; no: use the name itself
        move.l  a5,-(a7)
        lea     8(a3),a5
        movea.w SB_GTSTR.w,a2
        jsr     (a2)                        ; get one string
        movea.l (a7)+,a5
        bne.s   gname_exit
        moveq   #3,d1
        add.w   0(a6,a1.l),d1
        bclr    #0,d1
        add.l   d1,BV_RIP(a6)               ; drop it (but it is still there)
        moveq   #0,d0
gname_exit:
        rts

gname_name:
        moveq   #-15,d0
        moveq   #0,d1
        move.w  2(a6,a3.l),d1               ; entry of the name in the name table
        bmi.s   gname_exit                  ; it is an expression: ERR_BP
        lsl.l   #3,d1
        add.l   BV_NTBAS(a6),d1
        moveq   #0,d6
        move.w  2(a6,d1.l),d6
        add.l   BV_NLBAS(a6),d6             ; D6 = name in the name list
        moveq   #0,d1
        move.b  0(a6,d6.l),d1               ; length
        addq.l  #1,d1
        bclr    #0,d1
        move.w  d1,d4
        addq.l  #2,d1
        movea.w QA_RESRI.w,a2
        jsr     (a2)                        ; reserve room for it
        movea.l BV_RIP(a6),a1
        add.w   d4,d6
gname_copy:
        subq.l  #1,a1                       ; copy backwards, length byte included
        move.b  0(a6,d6.l),0(a6,a1.l)
        subq.l  #1,d6
        dbf     d4,gname_copy
        subq.l  #1,a1
        clr.b   0(a6,a1.l)                  ; high byte of the length word
        moveq   #0,d0
        rts
