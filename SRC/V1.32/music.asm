;=============================================================================
; QSound/QPrint V1.32 (V1.31 with its bugs fixed) - Sinclair QL sound and printer interface ROM
; music.asm - PLAY and the interrupt driven sound lists
;=============================================================================

; ----------------------------------------------------------------------------
; Every channel has a 4K queue with the commands compiled by PLAY, that the
; polling task executes:
;   0,lo,hi tone period    3,n tempo            6,n   noise period
;   1,v     volume         4   wait (HOLD)      7,n   envelope shape
;   2,f     noise on/off   5,n release channel  8,lo,hi envelope period
;
; ay_play - API 5: add a string to a sound list.
;
; Entry: D1.B channel (1-3), A0 string
;
; FIX 28: D2-D3 and A1 are preserved as the manual says, and also D4-D7/A2-A4.
; ----------------------------------------------------------------------------
ay_play:
        movem.l d2-d7/a1-a4,-(a7)
        movea.l a0,a1
        suba.l  a6,a1
        move.w  d1,d7
        andi.w  #$ff,d7                     ; FIX 16: all the word was used
        bsr.w   play_go
        movem.l (a7)+,d2-d7/a1-a4
        rts

; ----------------------------------------------------------------------------
; PLAY n,sound$
; ----------------------------------------------------------------------------
bas_play:
        suba.l  a3,a5
        cmpa.l  #$10,a5                     ; two parameters
        bne.w   err_bp
        lea     8(a3),a5
        movem.l a3/a5,-(a7)
        movea.w SB_GTINT.w,a2
        jsr     (a2)                        ; channel
        movem.l (a7)+,a3/a5
        tst.w   d0
        bne.w   err_bp
        moveq   #0,d7
        move.w  0(a6,a1.l),d7
        lea     8(a3),a3
        lea     8(a3),a5
        movea.w SB_GTSTR.w,a2               ; string
        jsr     (a2)
        tst.w   d0
        bne.w   err_bp

; ----------------------------------------------------------------------------
; Common code: D7.W channel, A1 string relative to A6
; ----------------------------------------------------------------------------
play_go:
        tst.w   d7
        beq.w   err_bp
        cmpi.w  #3,d7
        bhi.w   err_bp
        subq.w  #1,d7                       ; D7 = channel, from 0
        movea.l AYBAS.l,a3
        moveq   #0,d6
        move.w  0(a6,a1.l),d6               ; D6 = characters to go
        tst.w   d6
        beq.w   err_bp                      ; empty string
        lea     AV_ACTIVE(a3),a2
        sf      0(a2,d7.w)                  ; stop the list while we work
        movea.l a1,a4                       ; FIX 10: relative to A6, the BASIC area may move
        lea     AV_TQUEUE(a3),a2
        moveq   #0,d1
        move.b  d7,d1
        lsl.w   #2,d1
        tst.l   0(a2,d1.w)                  ; does it have a queue?
        bne.w   play_hasq
        move.l  #TQ_LEN+16,d1               ; FIX 9: room for the header of the queue
        moveq   #0,d2                       ; FIX 5: owned by job 0, not by the caller
        moveq   #SMS_ACHP,d0
        trap    #1
        tst.w   d0
        bne.w   err_om
        movea.l AYBAS.l,a3
        lea     AV_TQUEUE(a3),a2
        moveq   #0,d1
        move.b  d7,d1
        lsl.w   #2,d1
        move.l  a0,0(a2,d1.w)
        movea.l a0,a1
        move.w  #$3ff,d1
play_clear:
        clr.l   (a1)+
        dbf     d1,play_clear
        movea.l a0,a2
        move.l  #TQ_LEN,d1
        movea.w IOQ_SETQ.w,a1
        jsr     (a1)                        ; make the queue
        movea.w IOQ_PBYT.w,a1               ; reset the channel through the list itself:
        moveq   #1,d1                       ; volume 0
        jsr     (a1)
        moveq   #0,d1
        jsr     (a1)
        moveq   #2,d1                       ; noise off
        jsr     (a1)
        moveq   #0,d1
        jsr     (a1)
        moveq   #6,d1                       ; noise period 0
        jsr     (a1)
        moveq   #0,d1
        jsr     (a1)
        moveq   #7,d1                       ; envelope shape 0
        jsr     (a1)
        moveq   #0,d1
        jsr     (a1)
        moveq   #8,d1                       ; envelope period 0
        jsr     (a1)
        moveq   #0,d1
        jsr     (a1)
        moveq   #0,d1
        jsr     (a1)
        movea.l AYBAS.l,a3
        lea     AV_OCTAVE(a3),a2
        move.b  #4,0(a2,d7.w)               ; default octave
        lea     AV_TEMPO(a3),a2
        move.b  #5,0(a2,d7.w)               ; default tempo
        lea     AV_DELAY(a3),a2             ; FIX 21: forget what the last list left
        clr.b   0(a2,d7.w)
        lea     AV_SHIFT(a3),a2
        clr.b   0(a2,d7.w)
        bra.s   play_parse

play_hasq:
        lea     AV_TQUEUE(a3),a2
        moveq   #0,d1
        move.b  d7,d1
        lsl.w   #2,d1
        movea.l 0(a2,d1.w),a0
play_parse:
        lea     play_done(pc),a2
        move.l  a2,-(a7)                    ; play_done runs at the end, whatever happens
        lea     AV_CURQ(a3),a2
        move.l  a0,(a2)                     ; queue used by put_byte
        addq.w  #1,d6
        adda.l  #2,a4                       ; skip the length
play_loop:
        moveq   #0,d0
        subq.w  #1,d6
        beq.w   return                      ; end of the string
        movea.l AYBAS.l,a3
        movea.l AV_CURQ(a3),a2
        movea.w IOQ_TEST.w,a0
        jsr     (a0)
        subq.l  #8,d2                       ; FIX 13: do not start a command that may not
        blt.w   err_nc                      ; fit, the list would be out of step
        movea.l AYBAS.l,a3
        moveq   #0,d0
        moveq   #0,d1
        move.b  0(a6,a4.l),d1
        addq.l  #1,a4
        move.w  d1,d2
        subi.w  #$20,d1                     ; table starts at the space
        bcs.w   err_bp                      ; FIX 11: codes under 32...
        cmpi.w  #$5f,d1
        bhi.w   err_bp                      ; ...or over 127 were not checked
        lea     chr_class(pc),a0
        move.b  0(a0,d1.w),d1
        andi.l  #$f,d1
        lsl.w   #1,d1
        lea     cls_table(pc),a0
        adda.l  d1,a0
        adda.w  (a0),a0
        jsr     (a0)                        ; call the routine for this character
        tst.w   d0
        bne.w   return
        bra.s   play_loop

; ----------------------------------------------------------------------------
; Character not valid
; ----------------------------------------------------------------------------
tok_bad:
        adda.l  #4,a7                       ; drop the return address to play_loop
        bra.w   err_bp

; ----------------------------------------------------------------------------
; Notes: a-g and h (lower case), A, C-H (upper case)
; ----------------------------------------------------------------------------
tok_lower:
        sub.b   #$20,d2                     ; to upper case
tok_note:
        sub.b   #$41,d2                     ; 0 for A... 7 for H
        lea     note_offset(pc),a1
        andi.w  #$f,d2
        lsl.w   #1,d2
        move.w  0(a1,d2.w),d1               ; semitone inside the octave
        lea     note_period(pc),a1
        moveq   #0,d2
        lea     AV_OCTAVE(a3),a2
        move.b  0(a2,d7.w),d2
        mulu.w  #$18,d2                     ; 24 bytes for each octave
        adda.w  d2,a1
        moveq   #0,d2
        lea     AV_SHIFT(a3),a2
        move.b  0(a2,d7.w),d2
        ext.w   d2
        clr.b   0(a2,d7.w)                  ; use the pending sharp or flat only once
        add.w   d2,d1
        move.w  0(a1,d1.w),d1               ; tone period (FIX 14: Cb is -2, it was masked)
put_tone:
        moveq   #0,d2                       ; command 0
        bra.w   put_cmd3

; ----------------------------------------------------------------------------
; End of PLAY: start the list
; ----------------------------------------------------------------------------
play_done:
        movea.l AYBAS.l,a3
        lea     AV_ACTIVE(a3),a2
        st      0(a2,d7.w)
        rts

; ----------------------------------------------------------------------------
; b (or B): flat for the next note
; ----------------------------------------------------------------------------
tok_flat:
        lea     AV_SHIFT(a3),a2
        move.b  #$fe,0(a2,d7.w)             ; one semitone less (word table)
        rts

; ----------------------------------------------------------------------------
; #: sharp for the next note
; ----------------------------------------------------------------------------
tok_sharp:
        lea     AV_SHIFT(a3),a2
        move.b  #2,0(a2,d7.w)               ; one semitone more
        rts

; ----------------------------------------------------------------------------
; p: pause
; ----------------------------------------------------------------------------
tok_pause:
        moveq   #0,d1                       ; period 0
        bra.s   put_tone

; ----------------------------------------------------------------------------
; v0..v16: volume, 16 = envelope
; ----------------------------------------------------------------------------
tok_volume:
        bsr.w   get_number
        cmpi.w  #$10,d1
        bhi.w   err_or
        moveq   #1,d2                       ; command 1
        bra.w   put_cmd2

; ----------------------------------------------------------------------------
; s: wait for a RELEASE
; ----------------------------------------------------------------------------
tok_sync:
        moveq   #4,d1                       ; command 4
        bra.w   put_byte

; ----------------------------------------------------------------------------
; r1..r3: release another channel
; ----------------------------------------------------------------------------
tok_release:
        bsr.w   get_number
        tst.w   d1
        beq.w   err_or
        cmpi.w  #3,d1
        bhi.w   err_or
        subq.w  #1,d1
        moveq   #5,d2                       ; command 5
        bra.w   put_cmd2

; ----------------------------------------------------------------------------
; o0..o9: octave
; ----------------------------------------------------------------------------
tok_octave:
        bsr.w   get_number
        cmpi.w  #9,d1
        bhi.w   err_or
        lea     AV_OCTAVE(a3),a2
        move.b  d1,0(a2,d7.w)               ; kept here, it is not a command of the list
        rts

; ----------------------------------------------------------------------------
; n0..n31: noise
; ----------------------------------------------------------------------------
tok_noise:
        bsr.w   get_number
        tst.w   d1                          ; n0: noise off
        beq.s   noise_onoff
        andi.w  #$ff,d1
        moveq   #6,d2                       ; command 6: noise period
        bsr.w   put_cmd2
        st      d1                          ; and noise on
noise_onoff:
        moveq   #2,d2                       ; command 2
        bra.w   put_cmd2

; ----------------------------------------------------------------------------
; l0..l255: length of the notes, in frames
; ----------------------------------------------------------------------------
tok_length:
        bsr.w   get_number
        moveq   #3,d2                       ; command 3
        bra.w   put_cmd2

; ----------------------------------------------------------------------------
; w0..w15: envelope shape
; ----------------------------------------------------------------------------
tok_wrap:
        bsr.w   get_number
        cmpi.w  #$f,d1
        bhi.w   err_bp
        moveq   #7,d2                       ; command 7
        bra.w   put_cmd2

; ----------------------------------------------------------------------------
; x0..x32767: envelope period
; ----------------------------------------------------------------------------
tok_wrapper:
        bsr.w   get_number
        moveq   #8,d2                       ; command 8

; ----------------------------------------------------------------------------
; put_cmd3 - queue the command D2.B and the word D1.W (low byte first)
; ----------------------------------------------------------------------------
put_cmd3:
        move.l  d1,-(a7)
        move.w  d2,d1
        bsr.w   put_byte
        move.l  (a7)+,d1
        tst.w   d0
        bne.w   return
        move.l  d1,-(a7)
        and.w   #$ff,d1
        bsr.w   put_byte
        move.l  (a7)+,d1
        tst.w   d0
        bne.w   return
        lsr.w   #8,d1                       ; high byte
        and.w   #$ff,d1
        bsr.w   put_byte
        rts

; ----------------------------------------------------------------------------
; put_cmd2 - queue the command D2.B and the byte D1.B
; ----------------------------------------------------------------------------
put_cmd2:
        move.l  d1,-(a7)
        move.w  d2,d1
        bsr.w   put_byte
        move.l  (a7)+,d1
        tst.w   d0
        bne.w   return
        bsr.w   put_byte
        rts

; ----------------------------------------------------------------------------
; put_byte - queue the byte D1.B
; Exit: D0 = 0 or ERR_NC if the queue is full
; ----------------------------------------------------------------------------
put_byte:
        movea.l AV_CURQ(a3),a2
        movea.w IOQ_PBYT.w,a1
        jsr     (a1)
        tst.w   d0
        bne.w   return
        movea.l AYBAS.l,a3
        rts

; ----------------------------------------------------------------------------
; get_number - read a decimal number from the string.
;
; Exit: D1 number, 0 if there are no digits. A4 and D6 updated.
; ----------------------------------------------------------------------------
get_number:
        lea     AV_DIGITS(a3),a5
        moveq   #0,d1
gnum_digit:
        cmpi.w  #1,d6                       ; FIX 12: end of the string?
        bls.s   gnum_convert
        move.b  0(a6,a4.l),d2
        cmpi.b  #$2f,d2
        bls.s   gnum_convert
        cmpi.b  #$39,d2
        bhi.s   gnum_convert
        adda.l  #1,a4
        addq.w  #1,d1
        subq.w  #1,d6
        move.b  d2,(a5)+                    ; keep the digit
        cmpi.b  #5,d1                       ; FIX 12: x needs up to 5 digits
        bne.s   gnum_digit
gnum_convert:
        tst.b   d1
        beq.s   gnum_exit                   ; no digits
        moveq   #0,d2
        moveq   #1,d3                       ; D3 = 1, 10, 100...
gnum_loop:
        tst.b   d1
        beq.s   gnum_done
        moveq   #0,d4
        move.b  -(a5),d4                    ; from right to left
        sub.b   #$30,d4
        mulu.w  d3,d4
        add.w   d4,d2
        mulu.w  #$a,d3
        subq.w  #1,d1
        bra.s   gnum_loop

gnum_done:
        move.l  d2,d1
gnum_exit:
        rts

; ----------------------------------------------------------------------------
; RELEASE [n]: play the sound list n, or all of them
; ----------------------------------------------------------------------------
bas_release:
        movea.w SB_GTINT.w,a2
        jsr     (a2)
        tst.w   d3
        beq.s   release_all                 ; no parameters
        subq.w  #1,d3
        bne.w   err_bp
        move.w  0(a6,a1.l),d1
        bra.s   release_go

; ----------------------------------------------------------------------------
; ay_release - API 8: D1.B channel, 0 for all
; ----------------------------------------------------------------------------
ay_release:
        andi.w  #$ff,d1                     ; FIX 16: some code used D1.W
release_go:
        tst.w   d1
        beq.s   release_all
        subq.w  #1,d1
        cmpi.w  #2,d1
        bhi.w   err_or
        movea.l AYBAS.l,a3
        lea     AV_TQUEUE(a3),a1
        move.w  d1,d2
        lsl.w   #2,d2
        tst.l   0(a1,d2.w)                  ; does the list exist?
        beq.w   err_no
        lea     AV_ACTIVE(a3),a1
        st      0(a1,d1.w)                  ; play it
        moveq   #0,d0
        rts

release_all:
        movea.l AYBAS.l,a3                  ; FIX 15: A3 was not loaded
        lea     AV_ACTIVE(a3),a1
        st      (a1)
        st      1(a1)
        st      2(a1)
        moveq   #0,d0
        rts

; ----------------------------------------------------------------------------
; s = PLAYING(n): 1 if the list n is being played
; ----------------------------------------------------------------------------
bas_playing:
        movea.w SB_GTINT.w,a2
        jsr     (a2)
        tst.w   d0
        bne.w   return
        cmpi.w  #1,d3
        bne.w   err_bp
        move.w  0(a6,a1.l),d1
        bsr.s   playing_go
        tst.w   d0
        bne.w   return
        move.w  d1,0(a6,a1.l)
        move.l  a1,BV_RIP(a6)
        moveq   #0,d0
        moveq   #3,d4                       ; integer result
        rts

; ----------------------------------------------------------------------------
; ay_playing - API 6: D1.B channel. Exit: D1 = 0 waiting, 1 playing
; ----------------------------------------------------------------------------
ay_playing:
        move.l  d2,-(a7)                    ; FIX 28: preserved
        andi.w  #$ff,d1                     ; FIX 16: all the word was used
        bsr.s   playing_go
        move.l  (a7)+,d2
        rts

playing_go:
        subq.w  #1,d1
        cmpi.w  #2,d1
        bhi.w   err_or
        movea.l AYBAS.l,a3
        move.w  d1,d2
        lea     AV_TQUEUE(a3),a2
        lsl.w   #2,d2
        tst.l   0(a2,d2.w)                  ; does the list exist?
        beq.w   err_no
        lea     AV_ACTIVE(a3),a2
        move.b  0(a2,d1.w),d1
        andi.w  #1,d1                       ; $FF to 1
        moveq   #0,d0
        rts

; ----------------------------------------------------------------------------
; HOLD [n]: stop the sound list n, or all of them
; ----------------------------------------------------------------------------
bas_hold:
        movea.w SB_GTINT.w,a2
        jsr     (a2)
        tst.w   d3
        beq.w   hold_all
        cmpi.w  #1,d3
        bne.w   err_bp
        move.w  0(a6,a1.l),d1
        bra.s   hold_go

; ----------------------------------------------------------------------------
; ay_hold - API 7: D1.B channel, 0 for all
; ----------------------------------------------------------------------------
ay_hold:
        andi.w  #$ff,d1                     ; FIX 16: only the low byte was checked
hold_go:
        tst.w   d1
        beq.s   hold_all
        subq.w  #1,d1
        cmpi.w  #2,d1
        bhi.w   err_bp
        movea.l AYBAS.l,a3
        move.w  d1,d2
        lsl.w   #2,d2
        lea     AV_TQUEUE(a3),a1
        tst.l   0(a1,d2.w)
        beq.w   err_no
        lea     AV_ACTIVE(a3),a1
        sf      0(a1,d1.w)                  ; stop it
        moveq   #0,d0
        rts

hold_all:
        movea.l AYBAS.l,a3                  ; FIX 15: A3 was not loaded
        lea     AV_ACTIVE(a3),a1
        sf      (a1)
        sf      1(a1)
        sf      2(a1)
        moveq   #0,d0
        rts

; ----------------------------------------------------------------------------
; ENVELOPE shape,period
; ----------------------------------------------------------------------------
bas_envelope:
        movea.w SB_GTINT.w,a2
        jsr     (a2)
        tst.w   d0
        bne.w   return
        cmpi.w  #2,d3
        bne.w   err_bp
        move.w  0(a6,a1.l),d1
        cmpi.w  #$f,d1
        bhi.w   err_or
        move.w  d1,d6
        move.w  2(a6,a1.l),d1
        cmpi.w  #$fff,d1
        bhi.w   err_or
        move.w  d1,d7
        move.w  d6,d1
        moveq   #$d,d2                      ; R13 = shape
        bsr.w   ay_wrreg
        move.w  d7,d1
        andi.w  #$ff,d1
        moveq   #$b,d2                      ; R11 = period, low byte
        bsr.w   ay_wrreg
        move.w  d7,d1
        lsr.w   #8,d1
        moveq   #$c,d2                      ; R12 = period, high byte
        bsr.w   ay_wrreg
        moveq   #0,d0
        rts

; ----------------------------------------------------------------------------
; play_lists - called by the polling task: run the three sound lists
; ----------------------------------------------------------------------------
play_lists:
        moveq   #0,d7
        bsr.w   play_list
        moveq   #1,d7
        bsr.w   play_list
        moveq   #2,d7

; ----------------------------------------------------------------------------
; play_list - run the list of channel D7 (0-2)
; ----------------------------------------------------------------------------
play_list:
        movea.l AYBAS.l,a3
        lea     AV_TQUEUE(a3),a2
        move.l  d7,d6
        lsl.w   #2,d6
        tst.l   0(a2,d6.w)                  ; no list
        beq.w   return
        lea     AV_ACTIVE(a3),a2
        tst.b   0(a2,d7.w)                  ; it is waiting
        beq.w   return
        moveq   #0,d1
        lea     AV_DELAY(a3),a2
        move.b  0(a2,d7.w),d1
        tst.b   d1                          ; time for the next command?
        beq.s   list_next
        subq.w  #1,d1                       ; not yet
        move.b  d1,0(a2,d7.w)
        rts

list_next:
        bsr.w   list_byte                   ; next command
        tst.w   d0
        bne.w   cmd_stop                    ; the list is empty
        cmpi.b  #8,d1
        bhi.w   cmd_stop
        andi.l  #$f,d1
        lea     cmd_table(pc),a0
        lsl.w   #1,d1
        adda.w  d1,a0
        adda.w  (a0),a0
        jmp     (a0)

; ----------------------------------------------------------------------------
; End of a note: wait for the length of the tempo
; ----------------------------------------------------------------------------
list_wait:
        lea     AV_TEMPO(a3),a2
        lea     AV_DELAY(a3),a4
        move.b  0(a2,d7.w),0(a4,d7.w)
        rts

; ----------------------------------------------------------------------------
; Go on at the next frame
; ----------------------------------------------------------------------------
list_again:
        lea     AV_DELAY(a3),a2
        clr.b   0(a2,d7.w)
        rts

; ----------------------------------------------------------------------------
; Command 0: tone period
; ----------------------------------------------------------------------------
cmd_tone:
        bsr.w   list_byte
        tst.w   d0
        bne.s   cmd_stop
        move.w  d1,d4                       ; low byte
        bsr.w   list_byte
        tst.w   d0
        bne.s   cmd_stop
        move.w  d1,d5                       ; high byte
        moveq   #0,d6
        move.b  d7,d6
        lsl.w   #1,d6                       ; R0, R2 or R4
        move.w  d6,d2
        move.w  d4,d1
        bsr.w   ay_wrreg
        addq.w  #1,d6                       ; R1, R3 or R5
        move.w  d6,d2
        move.w  d5,d1
        bsr.w   ay_wrreg
        bra.w   list_wait

; ----------------------------------------------------------------------------
; Command 3: tempo
; ----------------------------------------------------------------------------
cmd_tempo:
        bsr.w   list_byte
        tst.w   d0
        bne.s   cmd_stop
        lea     AV_TEMPO(a3),a2
        move.b  d1,0(a2,d7.w)
        bra.w   list_next

; ----------------------------------------------------------------------------
; Command 4 or end of the list: stop until RELEASE or PLAY
; ----------------------------------------------------------------------------
cmd_stop:
        lea     AV_ACTIVE(a3),a2
        sf      0(a2,d7.w)
        bra.w   list_wait

; ----------------------------------------------------------------------------
; Command 5: release another channel
; ----------------------------------------------------------------------------
cmd_release:
        bsr.w   list_byte
        tst.w   d0
        bne.s   cmd_stop
        andi.w  #$ff,d1
        lea     AV_ACTIVE(a3),a2
        st      0(a2,d1.w)
        bra.w   list_again

; ----------------------------------------------------------------------------
; Command 6: noise period
; ----------------------------------------------------------------------------
cmd_noiseper:
        bsr.w   list_byte
        tst.w   d0
        bne.s   cmd_stop
        moveq   #6,d2
        bsr.w   ay_wrreg
        bra.w   list_again

; ----------------------------------------------------------------------------
; Command 1: volume. It also turns the tone on or off
; ----------------------------------------------------------------------------
cmd_volume:
        bsr.w   list_byte
        tst.w   d0
        bne.s   cmd_stop
        tst.b   d1
        beq.s   cmd_mute
        moveq   #8,d2                       ; R8, R9 or R10
        add.b   d7,d2
        bsr.w   ay_wrreg
        moveq   #7,d2
        bsr.w   ay_rdreg
        bclr    d7,d1                       ; 0 = tone on
        bsr.w   ay_wrreg
        bra.w   list_next

cmd_mute:
        moveq   #8,d2
        add.b   d7,d2
        bsr.w   ay_wrreg
        moveq   #7,d2
        bsr.w   ay_rdreg
        bset    d7,d1                       ; 1 = tone off
        bsr.w   ay_wrreg
        bra.w   list_next

; ----------------------------------------------------------------------------
; Command 2: noise on or off
; ----------------------------------------------------------------------------
cmd_noise:
        bsr.w   list_byte
        tst.w   d0
        bne.s   cmd_stop
        tst.b   d1
        beq.w   cmd_noiseoff
        move.w  d7,d6
        addq.w  #3,d6
        moveq   #7,d2
        bsr.w   ay_rdreg
        bclr    d6,d1                       ; 0 = noise on
        moveq   #7,d2
        bsr.w   ay_wrreg
        bra.w   list_next

cmd_noiseoff:
        move.w  d7,d6
        addq.w  #3,d6
        moveq   #7,d2
        bsr.w   ay_rdreg
        bset    d6,d1                       ; 1 = noise off
        moveq   #7,d2
        bsr.w   ay_wrreg
        bra.w   list_next

; ----------------------------------------------------------------------------
; Command 7: envelope shape
; ----------------------------------------------------------------------------
cmd_shape:
        bsr.w   list_byte
        tst.w   d0
        bne.w   cmd_stop
        moveq   #$d,d2
        bsr.w   ay_wrreg
        bra.w   list_next

; ----------------------------------------------------------------------------
; Command 8: envelope period
; ----------------------------------------------------------------------------
cmd_envper:
        bsr.w   list_byte
        tst.w   d0
        bne.w   cmd_stop
        move.w  d1,d4
        bsr.w   list_byte
        tst.w   d0
        bne.w   cmd_stop
        move.w  d1,d5
        move.w  d4,d1
        moveq   #$b,d2                      ; R11 = low byte
        bsr.w   ay_wrreg
        move.w  d5,d1
        moveq   #$c,d2                      ; R12 = high byte
        bsr.w   ay_wrreg
        bra.w   list_next

; ----------------------------------------------------------------------------
; list_byte - take a byte from the queue of channel D7
; Exit: D1 byte, D0 = 0 or error if the queue is empty
; ----------------------------------------------------------------------------
list_byte:
        movea.l AYBAS.l,a3
        lea     AV_TQUEUE(a3),a2
        moveq   #0,d5
        move.b  d7,d5
        lsl.w   #2,d5
        movea.l 0(a2,d5.w),a2
        movea.w IOQ_GBYT.w,a1
        jsr     (a1)
        movea.l AYBAS.l,a3
        andi.l  #$ff,d1
        rts
