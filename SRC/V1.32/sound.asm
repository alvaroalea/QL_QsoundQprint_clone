;=============================================================================
; QSound/QPrint V1.32 (V1.31 with its bugs fixed) - Sinclair QL sound and printer interface ROM
; sound.asm - SOUND command
;=============================================================================

; ----------------------------------------------------------------------------
; ay_sound - API 10: play a sound.
;
; Entry: D1.B channel (1-3, 0 = silence everything), D2.W frequency (0 or 23 up),
;        D3.B volume (0-16). Without frequency nor volume the channel is silenced.
; Exit:  D0 = 0, ERR_BP (channel) or ERR_OR
;
; FIX 20: rewritten, the channel and the frequency were swapped.
; ----------------------------------------------------------------------------
ay_sound:
        andi.w  #$ff,d1
        beq.w   ay_reset
        andi.w  #$ff,d3
        move.w  d2,d0
        or.w    d3,d0
        beq.w   snd_off_api
        cmpi.w  #3,d1
        bhi.w   err_bp
        cmpi.w  #16,d3
        bhi.w   err_or
        movem.l d4-d5,-(a7)
        move.w  d1,d5
        subq.w  #1,d5                       ; channel, from 0
        moveq   #0,d4
        tst.w   d2
        beq.s   sound_go                    ; no division by zero
        move.l  #TONE_CLOCK,d4
        divu.w  d2,d4
        bvs.s   sound_low
        cmpi.w  #$fff,d4
        bhi.s   sound_low
sound_go:
        bsr.s   snd_set
        movem.l (a7)+,d4-d5
        rts

sound_low:
        movem.l (a7)+,d4-d5
        bra.w   err_or

; ----------------------------------------------------------------------------
; snd_set - D3.B volume, D4.W tone period, D5.W channel (0-2)
; ----------------------------------------------------------------------------
snd_set:
        move.w  d5,d2
        add.w   d2,d2                       ; first tone register of the channel
        move.b  d4,d1
        bsr.w   ay_wr                       ; low byte
        move.w  d4,d1
        lsr.w   #8,d1
        addq.w  #1,d2
        bsr.w   ay_wr                       ; high byte
        moveq   #8,d2
        add.w   d5,d2                       ; volume register
        move.b  d3,d1
        bsr.w   ay_wr
        moveq   #1,d1
        lsl.b   d5,d1                       ; tone on
        moveq   #8,d2
        lsl.b   d5,d2                       ; noise off
        bra.w   ay_mix

; ----------------------------------------------------------------------------
; SOUND: silence everything and forget the sound lists
; SOUND n: silence the channel n
; SOUND n,frequency,volume
; ----------------------------------------------------------------------------
bas_sound:
        movea.w SB_GTFP.w,a2
        jsr     (a2)                        ; get floating point parameters
        tst.w   d3
        beq.w   ay_reset
        cmpi.w  #1,d3
        beq.w   snd_off_bas
        cmpi.w  #3,d3
        bne.w   err_bp
        movea.w QA_OP.w,a2
        moveq   #QA_INT,d0
        jsr     (a2)                        ; first one to integer
        tst.w   d0
        bne.w   return
        move.w  0(a6,a1.l),d4
        tst.w   d4
        beq.w   err_or
        cmpi.w  #3,d4
        bhi.w   err_or
        movea.l AYBAS.l,a0
        lea     AV_SOUND(a0),a0             ; AV_SOUND: scratch area
        subq.w  #1,d4                       ; channel, from 0
        move.w  d4,(a0)
        suba.l  #4,a1                       ; write the constant on top of the channel:
        move.l  #TONE_FP,0(a6,a1.l)
        move.w  #$8000,4(a6,a1.l)           ; 93750 in floating point
        tst.l   6(a6,a1.l)                  ; frequency 0?
        bne.w   snd_swap
        tst.w   $a(a6,a1.l)
        bne.w   snd_swap
        adda.l  #$c,a1                      ; yes: period 0
        movea.l AYBAS.l,a0
        lea     AV_SOUND(a0),a0
        clr.w   2(a0)
        bra.w   snd_volume

snd_swap:
        movea.l AYBAS.l,a0                  ; swap the constant and the frequency
        lea     AV_SOUND(a0),a0
        move.l  0(a6,a1.l),2(a0)
        move.w  4(a6,a1.l),6(a0)
        move.l  6(a6,a1.l),0(a6,a1.l)
        move.w  $a(a6,a1.l),4(a6,a1.l)
        move.l  2(a0),6(a6,a1.l)
        move.w  6(a0),$a(a6,a1.l)
        movea.w QA_MOP.w,a2
        lea     fp_period(pc),a3
        jsr     (a2)                        ; constant / frequency
        tst.w   d0
        bne.w   return
        movea.l AYBAS.l,a0
        lea     AV_SOUND(a0),a0
        move.w  0(a6,a1.l),2(a0)            ; tone period
        adda.l  #2,a1
snd_volume:
        movea.w QA_OP.w,a2
        moveq   #QA_INT,d0
        jsr     (a2)                        ; volume to integer
        tst.w   d0
        bne.w   return
        movea.l AYBAS.l,a0
        lea     AV_SOUND(a0),a0
        move.w  0(a6,a1.l),4(a0)
        cmpi.w  #$fff,2(a0)                 ; 12 bits
        bhi.w   err_or
        cmpi.w  #$10,4(a0)                  ; 0 to 15, or 16 = envelope
        bhi.w   err_or
        move.w  (a0),d5
        move.w  2(a0),d4
        move.w  4(a0),d3
        bra.w   snd_set

snd_off_api:
        movem.l d4/a0-a1/a3,-(a7)
        move.w  d1,d4
        bsr.s   snd_off
        movem.l (a7)+,d4/a0-a1/a3
        rts

; ----------------------------------------------------------------------------
; SOUND n
; ----------------------------------------------------------------------------
snd_off_bas:
        moveq   #QA_INT,d0
        movea.w QA_OP.w,a2
        jsr     (a2)                        ; to integer
        tst.w   d0
        bne.w   return
        move.w  0(a6,a1.l),d4
snd_off:
        tst.w   d4
        beq.w   err_or
        cmpi.w  #3,d4
        bhi.w   err_or
        subq.w  #1,d4
        movea.l AYBAS.l,a3
        lea     AV_ACTIVE(a3),a1
        sf      0(a1,d4.w)                  ; FIX 21: stop the list before anything else
        move.w  d4,d2
        add.w   d2,d2
        moveq   #0,d1
        bsr.w   ay_wr                       ; period 0
        addq.w  #1,d2
        bsr.w   ay_wr
        move.w  d4,d2
        addq.w  #8,d2
        bsr.w   ay_wr                       ; volume 0
        moveq   #1,d2
        lsl.b   d4,d2
        bsr.w   ay_mix                      ; tone off
        move.w  #$4000,d1                   ; the delay of V1.31, only to keep its timing
snd_delay:
        dbf     d1,snd_delay
        lea     AV_TQUEUE(a3),a1
        lsl.w   #2,d4
        move.l  0(a1,d4.w),d0
        beq.w   return                      ; no list (D0 = 0)
        clr.l   0(a1,d4.w)
        movea.l d0,a0
        moveq   #SMS_RCHP,d0
        trap    #1                          ; release the queue
        moveq   #0,d0
        rts
