;=============================================================================
; QSound/QPrint V1.32 (V1.31 with its bugs fixed) - Sinclair QL sound and printer interface ROM
; pardev.asm - PAR device driver and polling task
;=============================================================================

; ----------------------------------------------------------------------------
; par_io - PAR channel I/O.  Only the byte oriented calls (0-7) are served,
; through the generic QDOS serial I/O routine and our send routine.
; ----------------------------------------------------------------------------
par_io:
        cmpi.b  #7,d0
        bhi.s   err_bp
        movea.l AYBAS.l,a3
        pea     AV_SERIO(a3)                ; the three vectors + RTS made by rom_init
        movea.w IOU_SSIO.w,a4
        jmp     (a4)                        ; IOU_SSIO returns through that list

err_bp_pop:
        addq.l  #4,a7                       ; drop the caller's return address
err_bp:
        moveq   #ERR_BP,d0
        rts

err_bn:
        moveq   #ERR_BN,d0
        rts

err_iu:
        moveq   #ERR_IU,d0
return:
        rts

; ----------------------------------------------------------------------------
; par_open - open PAR[C][F][_n]
;
; FIX 1: IOU_DNAM wants the name after the call, but PAR_USE has to change it
; and this is a ROM.  So the call is made from a copy in RAM of par_stub.
;
; Entry: A0 name, A3 work area
; Exit:  A0 channel definition block, D0 error code
; ----------------------------------------------------------------------------
par_open:
        movea.w IOU_DNAM.w,a2
        lea     AV_PARAM(a3),a3             ; option values are left here
        jmp     AV_PARSTUB-AV_PARAM(a3)

; This part runs in RAM, copied by rom_init
par_stub:
        jsr     (a2)                        ; decode the name; it returns to one of these:
        bra.s   par_stub_rts                ; name not recognised
        bra.s   par_stub_rts                ; bad name or options
        bra.s   par_stub_ok                 ; it is ours (the data below belongs to IOU_DNAM)
        dc.w    3
par_stub_name:
        dc.b    'PAR '                      ; device name, changed by PAR_USE
        dc.w    3                           ; three parameters follow
        dc.w    1                           ; 1: one option letter...
        dc.b    'C',0                       ;    ...C, convert LF to CR
        dc.w    1                           ; 2: one option letter...
        dc.b    'F',0                       ;    ...F, form feed when closing
        dc.b    ' ','_'                     ; 3: a number after an underscore...
        dc.w    0                           ;    ...buffer size (512 byte blocks)
par_stub_rts:
        rts
par_stub_ok:
        jmp     0.l                         ; address of par_opened, set by rom_init
par_stub_end:

; ----------------------------------------------------------------------------
; The name is recognised: A3 = option values
; ----------------------------------------------------------------------------
par_opened:
        movea.l a3,a4
        movea.l AYBAS.l,a3
        tst.b   AV_POPEN(a3)
        bne.s   err_iu                      ; only one channel at a time
        tst.w   AV_PQLEN(a3)
        beq.s   par_options                 ; no buffer from the last time
        tst.b   AV_PDATA(a3)                ; it still has data to print:
        bne.s   err_iu                      ; ...in use
        bsr.w   par_free                    ; release the old buffer
par_options:
        move.b  1(a4),AV_PCR(a3)            ; C option
        move.b  3(a4),AV_PFF(a3)            ; F option
        clr.b   AV_PDATA(a3)
        moveq   #0,d5
        move.w  4(a4),d5                    ; buffer size
        beq.s   par_nobuf                   ; no buffer wanted
        mulu.w  #512,d5                     ; blocks of 512 bytes
        moveq   #16,d1                      ; FIX 3: room for the header of the queue
        add.l   d5,d1
        moveq   #0,d2                       ; FIX 5: owned by job 0, it must go on
        moveq   #SMS_ACHP,d0                ; printing when the calling job ends
        trap    #1
        tst.l   d0
        bne.s   err_om
        lea     16(a0),a1                   ; FIX 4: make the queue here, IOQ_SETQ fails
        lea     0(a1,d5.l),a2               ; over 32K in some versions of QDOS
        clr.l   (a0)
        move.l  a2,4(a0)                    ; end
        move.l  a1,8(a0)                    ; next in
        move.l  a1,12(a0)                   ; next out
        movea.l AYBAS.l,a3
        move.l  a0,AV_PQUEUE(a3)            ; FIX 6: set only now that all is right
        move.w  4(a4),AV_PQLEN(a3)
par_nobuf:
        moveq   #CH_LEN+8,d1                ; FIX 7: a real channel definition block, so
        movea.w MEM_ACHP.w,a2               ; QDOS closes it if the job is removed
        jsr     (a2)
        tst.l   d0
        bne.s   err_om
        movea.l AYBAS.l,a3
        st      AV_POPEN(a3)                ; PAR open
        moveq   #0,d0
        rts

err_om:
        moveq   #ERR_OM,d0
        rts

; ----------------------------------------------------------------------------
; par_close - close the PAR channel. A buffer goes on printing.
; ----------------------------------------------------------------------------
par_close:
        tst.b   AV_PFF(a3)
        beq.s   par_closed
        moveq   #$c,d1                      ; F option: send a form feed
        bsr.s   par_send
par_closed:
        clr.b   AV_POPEN(a3)
        movea.w MEM_RCHP.w,a2
        jmp     (a2)                        ; FIX 7: release the channel definition block

; ----------------------------------------------------------------------------
; par_free - release the printer buffer.
; FIX 6: it is forgotten before releasing it, the polling task uses it.
;
; Entry and exit: A3 work area
; ----------------------------------------------------------------------------
par_free:
        movea.l AV_PQUEUE(a3),a0
        clr.w   AV_PQLEN(a3)
        clr.l   AV_PQUEUE(a3)
        clr.b   AV_PDATA(a3)
        moveq   #SMS_RCHP,d0
        trap    #1
        movea.l AYBAS.l,a3
        rts

; ----------------------------------------------------------------------------
; par_send - send routine for IOU_SSIO: D1.B = character
; ----------------------------------------------------------------------------
par_send:
        movem.l d1-d2/a2-a3,-(a7)
        movea.l AYBAS.l,a3
        tst.b   AV_PCR(a3)
        beq.s   par_put
        cmpi.b  #$a,d1                      ; C option: LF becomes CR
        bne.s   par_put
        moveq   #$d,d1
par_put:
        tst.w   AV_PQLEN(a3)
        beq.s   par_direct                  ; no buffer
        movea.l AV_PQUEUE(a3),a2
        movea.w IOQ_PBYT.w,a3
        jsr     (a3)                        ; into the buffer, the polling task prints it
        tst.w   d0
        bne.s   par_sent
        movea.l AYBAS.l,a3
        st      AV_PDATA(a3)                ; data waiting
par_sent:
        movem.l (a7)+,d1-d2/a2-a3
        rts

par_direct:
        move.l  a5,-(a7)
        bsr.w   par_out                     ; straight to the printer
        movea.l (a7)+,a5
        bra.s   par_sent

; ----------------------------------------------------------------------------
; poll - polling task, runs at every frame interrupt (50/60 Hz).
;
; Prints up to 16 characters of the PAR buffer, sets the cursor flash rate
; and plays the sound lists.
; ----------------------------------------------------------------------------
poll:
        movem.l d0-a6,-(a7)
        movea.l AYBAS.l,a3
        tst.l   AV_PQUEUE(a3)               ; is there a printer buffer?
        beq.w   poll_cursor
        tst.w   AV_PQLEN(a3)                ; FIX 6: it was a long test
        beq.s   poll_cursor
        moveq   #$f,d3                      ; up to 16 characters each time
poll_print:
        movea.l AYBAS.l,a3
        lea     pia(pc),a5
        btst    #4,PIA_DRB(a5)              ; printer busy: leave it for later
        bne.s   poll_cursor
        movea.l AV_PQUEUE(a3),a2
        movea.w IOQ_TEST.w,a3
        jsr     (a3)                        ; anything in the queue?
        tst.w   d0
        bne.s   poll_empty
        movea.w IOQ_GBYT.w,a3
        jsr     (a3)                        ; take it...
        bsr.w   par_out                     ; ...and print it
        dbf     d3,poll_print
        bra.s   poll_cursor

poll_empty:
        movea.l AYBAS.l,a3
        clr.b   AV_PDATA(a3)                ; buffer empty
poll_cursor:
        moveq   #SMS_INFO,d0
        trap    #1
        cmpi.w  #$c,SV_FSTAT(a0)            ; cursor flash counter just reloaded?
        bne.s   poll_music
        movea.l AYBAS.l,a3
        move.w  AV_FLASH(a3),SV_FSTAT(a0)   ; then use our own value
poll_music:
        bsr.w   play_lists                  ; play the sound lists
        movem.l (a7)+,d0-a6
        rts
