;=============================================================================
; QSound/QPrint V1.32 (V1.31 with its bugs fixed) - Sinclair QL sound and printer interface ROM
; lowlevel.asm - Printer byte output, PSG register access and machine code API
;=============================================================================

; ----------------------------------------------------------------------------
; par_out - send one character to the printer port (PSG port B).
;
; Entry: D1.B character (translated through AV_XLATE)
; Exit:  D0 = 0, or ERR_NC if the printer stayed busy.  A5 smashed.
;
; Always called in supervisor mode.  FIX 27: interrupts are disabled, because
; the polling task uses the same PIA and PSG.
; ----------------------------------------------------------------------------
par_out:
        lea     pia(pc),a5
        moveq   #$13,d0                     ; try 20 times
par_wait:
        btst    #4,PIA_DRB(a5)              ; printer BUSY?
        beq.s   par_ready
        dbf     d0,par_wait
        moveq   #ERR_NC,d0                  ; FIX 8: it was $0000FFFF
        rts

par_ready:
        move.w  sr,-(a7)
        ori.w   #$0700,sr                   ; FIX 27
        move.b  #$f,PIA_DRA(a5)             ; select PSG register 15 (I/O port B)
        move.b  #$f,PIA_DRB(a5)             ; BC1=1 BDIR=1: latch the register number
        move.b  #$a,PIA_DRB(a5)             ; bus inactive
        movea.l AYBAS.l,a5                  ; translate the character
        adda.w  #AV_XLATE,a5
        andi.w  #$ff,d1
        move.b  0(a5,d1.w),d1
        lea     pia(pc),a5
        move.b  d1,PIA_DRA(a5)              ; character on the bus
        move.b  #$e,PIA_DRB(a5)             ; BDIR=1: write it to PSG port B
        move.b  #$a,PIA_DRB(a5)             ; bus inactive
        move.b  #2,PIA_DRB(a5)              ; STROBE low...
        move.b  #$a,PIA_DRB(a5)             ; ...and high again
        move.w  (a7)+,sr
        moveq   #0,d0
        rts

; ----------------------------------------------------------------------------
; Common error exits
; ----------------------------------------------------------------------------
err_nc:
        moveq   #ERR_NC,d0
        rts

err_or:
        moveq   #ERR_OR,d0
        rts

err_no_pop:
        addq.l  #4,a7                       ; drop the caller's return address
err_no:
        moveq   #ERR_NO,d0
        rts

; ----------------------------------------------------------------------------
; ay_wrreg - API 1: write a PSG register, checking the number.
;
; Entry: D1.B value, D2.B register (0-13)
; Exit:  D0 = 0 or ERR_OR
; ----------------------------------------------------------------------------
ay_wrreg:
        cmpi.b  #$d,d2                      ; registers 14/15 belong to the printer
        bhi.w   err_or

; ----------------------------------------------------------------------------
; ay_wr - write a PSG register without checking its number.
; Bits 6-7 of the mixer (R7) are forced to 1: PSG I/O ports as outputs.
; A copy is kept in AV_REGS, the readings come from there.
; ----------------------------------------------------------------------------
ay_wr:
        cmpi.b  #7,d2
        bne.s   ay_wr_go
        ori.b   #$c0,d1

ay_wr_go:
        move.l  a5,-(a7)
        lea     pia(pc),a5
        andi.w  #$f,d2
        move.w  sr,d0                       ; FIX 27: the polling task must not touch
        trap    #0                          ; the PIA in the middle of a write
        ori.w   #$0700,sr
        move.b  d2,PIA_DRA(a5)              ; register number on the bus
        move.b  #$f,PIA_DRB(a5)             ; BC1=1 BDIR=1: latch it
        move.b  #$a,PIA_DRB(a5)             ; bus inactive
        move.b  d1,PIA_DRA(a5)              ; value on the bus
        move.b  #$e,PIA_DRB(a5)             ; BC1=0 BDIR=1: write it
        move.b  #$a,PIA_DRB(a5)             ; bus inactive
        movea.l AYBAS.l,a5
        adda.l  #AV_REGS,a5
        move.b  d1,0(a5,d2.w)               ; update the copy
        move.w  d0,sr                       ; back to the previous mode
        moveq   #0,d0
        movea.l (a7)+,a5
        rts

; ----------------------------------------------------------------------------
; ay_mix - change the mixer (R7) in one go.
;
; FIX 27: reading, changing and writing it can not be interrupted, or a change
; made by the polling task could be lost.
;
; Entry: D1.B bits to clear, D2.B bits to set
; Exit:  D0 = 0. D1, D2 and A5 smashed.
; ----------------------------------------------------------------------------
ay_mix:
        move.w  sr,d0
        trap    #0
        ori.w   #$0700,sr
        move.w  d0,-(a7)                    ; (in the supervisor stack)
        movea.l AYBAS.l,a5
        not.b   d1
        and.b   AV_REGS+7(a5),d1
        or.b    d2,d1
        moveq   #7,d2
        bsr.w   ay_wr
        move.w  (a7)+,sr
        moveq   #0,d0
        rts

; ----------------------------------------------------------------------------
; ay_rdreg - API 2: read a PSG register (from the copy), checking its number.
;
; Entry: D2.B register (0-13)
; Exit:  D1 value, D0 = 0 or ERR_OR
; ----------------------------------------------------------------------------
ay_rdreg:
        cmpi.b  #$d,d2
        bhi.w   err_or

; ----------------------------------------------------------------------------
; ay_rd - the same without the check
; ----------------------------------------------------------------------------
ay_rd:
        move.l  a5,-(a7)
        movea.l AYBAS.l,a5
        adda.w  #AV_REGS,a5
        moveq   #0,d1
        andi.w  #$f,d2
        move.b  0(a5,d2.w),d1
        moveq   #0,d0
        movea.l (a7)+,a5
        rts

; ----------------------------------------------------------------------------
; ay_entry - machine code entry point, its address is in SV_AYJMP.
;
; Entry: D0.L function (0-11), other registers depend on the function
; Exit:  D0 QDOS error code, A5 smashed
; ----------------------------------------------------------------------------
ay_entry:
        cmpi.l  #$b,d0
        bhi.w   err_nc                      ; unknown function: ERR_NC
        lsl.w   #1,d0
        lea     api_table(pc),a5            ; table of offsets from the start of the ROM
        adda.w  d0,a5
        movea.w (a5),a5
        move.l  a4,-(a7)
        lea     rom_start(pc),a4
        adda.l  a4,a5
        movea.l (a7)+,a4
        jmp     (a5)                        ; the function returns to the caller

; ----------------------------------------------------------------------------
; ay_reset - API 0: silence the PSG and forget the sound lists.
;
; FIX 19: the lists are also cleared, as the manual says.
; FIX 21: first the lists are stopped and only then the PSG is silenced, and
; the pointers are cleared before releasing the queues; the polling task may
; run at any moment.
; ----------------------------------------------------------------------------
ay_reset:
        movem.l d3/a0-a3,-(a7)
        bsr.w   hold_all
        moveq   #2,d3
reset_loop:
        movea.l AYBAS.l,a3
        lea     AV_TQUEUE(a3),a3
        move.w  d3,d0
        lsl.w   #2,d0
        adda.w  d0,a3
        move.l  (a3),d0
        beq.s   reset_next                  ; this channel has no list
        clr.l   (a3)
        movea.l d0,a0
        move.w  d3,-(a7)
        moveq   #SMS_RCHP,d0
        trap    #1                          ; release its queue
        move.w  (a7)+,d3
reset_next:
        dbf     d3,reset_loop
        lea     snd_quiet(pc),a1
        bsr.s   ay_wrall
        movem.l (a7)+,d3/a0-a3
        moveq   #0,d0
        rts

; ----------------------------------------------------------------------------
; ay_wrall - API 3: write registers 0-13 from the 14 bytes at (A1).
; ----------------------------------------------------------------------------
ay_wrall:
        moveq   #0,d2
wrall_loop:
        move.b  0(a1,d2.w),d1
        bsr.w   ay_wr
        addq.w  #1,d2
        cmpi.b  #$e,d2
        bne.s   wrall_loop
        rts

; ----------------------------------------------------------------------------
; ay_rdall - API 4: read registers 0-13 into the 14 bytes at (A1).
; ----------------------------------------------------------------------------
ay_rdall:
        moveq   #0,d2
rdall_loop:
        bsr.w   ay_rd
        move.b  d1,(a1)+
        addq.w  #1,d2
        cmpi.b  #$e,d2
        bne.s   rdall_loop
        rts

; ----------------------------------------------------------------------------
; ay_noise - API 9: play a predefined noise.
;
; Entry: D1.B 0 explosion, 1 shot, 2 bell
; ----------------------------------------------------------------------------
ay_noise:
        lea     snd_explode(pc),a1
        andi.w  #$ff,d1
        cmpi.w  #2,d1
        bhi.w   err_bp
        mulu.w  #$e,d1                      ; 14 bytes each
        adda.w  d1,a1
        bra.w   ay_wrall
