;=============================================================================
; QSound/QPrint V1.32 (V1.31 with its bugs fixed) - Sinclair QL sound and printer interface ROM
; window.asm - Cursor and window commands for BASIC
;=============================================================================

; ----------------------------------------------------------------------------
; UP, DOWN, LEFT, RIGHT [#n]: move the cursor
; ----------------------------------------------------------------------------
bas_up:
        bsr.w   get_chan
        moveq   #-1,d3
        moveq   #IOW_PROW,d0
        trap    #3
        rts

bas_down:
        bsr.w   get_chan
        moveq   #-1,d3
        moveq   #IOW_NROW,d0
        trap    #3
        rts

bas_left:
        bsr.w   get_chan
        moveq   #-1,d3
        moveq   #IOW_PCOL,d0
        trap    #3
        rts

bas_right:
        bsr.w   get_chan
        moveq   #-1,d3
        moveq   #IOW_NCOL,d0
        trap    #3
        rts

; ----------------------------------------------------------------------------
; HOME [#n]: cursor to 0,0 and enabled
; ----------------------------------------------------------------------------
bas_home:
        bsr.w   get_chan
        moveq   #-1,d3
        moveq   #0,d1
        moveq   #0,d2
        moveq   #IOW_SCUR,d0
        trap    #3
        moveq   #IOW_ECUR,d0
        trap    #3
        rts

; ----------------------------------------------------------------------------
; CURSEN [#n], CURDIS [#n]: enable and disable the cursor
; ----------------------------------------------------------------------------
bas_cursen:
        bsr.w   get_chan
        moveq   #-1,d3
        moveq   #IOW_ECUR,d0
        trap    #3
        rts

bas_curdis:
        bsr.w   get_chan
        moveq   #-1,d3
        moveq   #IOW_DCUR,d0
        trap    #3
        rts

; ----------------------------------------------------------------------------
; NEW_FONT [#n], OLD_FONT [#n]: use the font of this ROM or the QL one
; ----------------------------------------------------------------------------
bas_newfont:
        bsr.w   get_chan
        lea     font(pc),a1
        bra.s   set_font

bas_oldfont:
        bsr.w   get_chan
        suba.l  a1,a1                       ; 0: default font
set_font:
        suba.l  a2,a2                       ; second font: default
        moveq   #-1,d3
        moveq   #IOW_FONT,d0
        trap    #3
        rts

; ----------------------------------------------------------------------------
; get_chan - get the optional #n parameter (default #1).
;
; Exit: A0 channel ID. On error it returns directly to BASIC.
; ----------------------------------------------------------------------------
get_chan:
        moveq   #1,d7                       ; #1
        cmpa.l  a3,a5                       ; no parameters
        beq.s   chan_find
        btst    #7,1(a6,a3.l)               ; is there a '#'?
        beq.w   err_bp_pop
        movea.w SB_GTINT.w,a2
        jsr     (a2)
        tst.w   d0
        bne.w   err_bp_pop
        subq.w  #1,d3                       ; just one
        bne.w   err_bp_pop
        moveq   #0,d7
        move.w  0(a6,a1.l),d7
        movea.l BV_RIP(a6),a1
chan_find:
        mulu.w  #CH_LENCH,d7
        movea.l BV_CHBAS(a6),a2
        adda.l  d7,a2
        cmpa.l  BV_CHP(a6),a2               ; beyond the channel table?
        bhi.w   err_bp_pop
        beq.w   err_no_pop
        movea.l 0(a6,a2.l),a0
        rts
