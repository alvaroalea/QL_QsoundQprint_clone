;=============================================================================
; qsdrv.asm - QSOUND device for the ROMs V1.3x
;=============================================================================
;
; AYPlay sends the registers of the PSG to the device QSOUND, that is part of
; the ROM V1.94 but not of V1.31 and V1.32. This file has an equivalent device
; driver, used in two ways:
;   ayplay132_exe  copies it to the common heap when it is needed (../ayplay/qsdev.asm)
;   qsounddev_bin  is loaded with LRESPR and uses it in place (qsounddev.asm)
; It stays there until the QL is reset, for any program that needs it.
;
;   QSOUND[chips][Ttype][Fclock/100][Pn][Vn][_frames]
;   default: QSOUND1T0F17744P1V255_10
;
; Differences with the device of the ROM V1.94:
; - only one chip and one channel, because this card has only one PSG
; - R13 = 255 means "no change" and it is not written; V1.94 writes it, and the
;   envelope starts again at every frame
; - a frame is only played when all its 14 bytes have arrived
;
; T, F, P and V are accepted but they do nothing. It is the same in V1.94: its
; functions 12-15 ignore the value, the card can not change these things. V1.3x
; does not have them (and there 11 changes the printer translation table).
;
; The PSG is written with the functions 1 and 3 of the ROM. The BASIC commands
; can be used at the same time, but the sounds will be mixed.
; ----------------------------------------------------------------------------

QD_NC           equ     -1              ; error: not complete
QD_NF           equ     -7              ; not found
QD_IU           equ     -9              ; in use
QD_BP           equ     -15             ; bad parameter

QD_SMS_INFO     equ     $00             ; trap #1
QD_SMS_ACHP     equ     $18
QD_SMS_LPOL     equ     $1c
QD_SMS_LIOD     equ     $20
QD_IOF_POSR     equ     $43             ; trap #3
QD_MEM_ACHP     equ     $c0             ; vectors
QD_MEM_RCHP     equ     $c2
QD_IOU_SSIO     equ     $ea
QD_IOU_DNAM     equ     $122
QD_AYJMP        equ     $164            ; system variable: entry point of the ROM

; ---- Driver block, at the start of the copy --------------------------------
QB_POLL         equ     $08             ; polling task: link, routine
QB_DRV          equ     $18             ; driver: link, I/O, open, close
QB_SERIO        equ     $28             ; code: call IOU_SSIO
QB_CHAN         equ     $3c             ; L open channel or 0
QB_API          equ     $40             ; L entry point of the ROM

; ---- Channel definition block, after the standard header -------------------
QC_END          equ     $18             ; L end of the queue
QC_IN           equ     $1c             ; L next byte to write
QC_OUT          equ     $20             ; L next byte to play
QC_LEN          equ     $24             ; L length of the queue
QC_PLAYED       equ     $28             ; L frames played
QC_QUEUE        equ     $2c             ; the queue

QD_FRAME        equ     14              ; bytes of a frame

; ----------------------------------------------------------------------------
; qs_rom: look for a ROM V1.3x
;
; Exit: D0 = 0 or QD_NF, D4 = entry point of the ROM. D1, D2 and A0 smashed.
; ----------------------------------------------------------------------------
qs_rom:
        moveq   #QD_SMS_INFO,d0
        trap    #1
        move.l  QD_AYJMP(a0),d4             ; V1.3x: address of a routine in the ROM
        beq.s   qsrom_nf
        btst    #0,d4
        bne.s   qsrom_nf
        move.l  d4,d0
        andi.w  #$c000,d0                   ; start of the ROM
        movea.l d0,a0
        cmpi.l  #$4afb0001,(a0)             ; is it a ROM...
        bne.s   qsrom_nf
        cmpi.l  #'QSou',$18(a0)             ; ...of this type? (V1.94 has it at $0A)
        bne.s   qsrom_nf
        moveq   #0,d0
        rts

qsrom_nf:
        moveq   #QD_NF,d0
        rts

; ----------------------------------------------------------------------------
; qs_link: prepare the driver block and link it. Only once for each block.
;
; Entry: A4 driver block, D4 entry point of the ROM
; Exit:  D0 = 0. D1-D3 and A0-A3 smashed.
; ----------------------------------------------------------------------------
qs_link:
        move.l  a4,d1                       ; make its addresses absolute
        lea     qsd_fix(pc),a1
qslink_fix:
        move.w  (a1)+,d0
        beq.s   qslink_go
        add.l   d1,0(a4,d0.w)
        bra.s   qslink_fix

qslink_go:
        move.l  d4,QB_API(a4)
        lea     QB_POLL(a4),a0
        moveq   #QD_SMS_LPOL,d0
        trap    #1
        lea     QB_DRV(a4),a0
        moveq   #QD_SMS_LIOD,d0
        trap    #1
        moveq   #0,d0
        rts

; ----------------------------------------------------------------------------
; Longs of the driver block that need its address, 0 at the end
; ----------------------------------------------------------------------------
qsd_fix:
        dc.w    QB_POLL+4,QB_DRV+4,QB_DRV+8,QB_DRV+12
        dc.w    QB_SERIO+6,QB_SERIO+10,QB_SERIO+14,0

;=============================================================================
; Resident part. From here on the code runs in supervisor mode, and it must be
; position independent.
;=============================================================================
qsd_block:
        dc.l    0,0
        dc.l    0,qsd_poll-qsd_block        ; QB_POLL
        dc.l    0,0
        dc.l    0                           ; QB_DRV
        dc.l    qsd_io-qsd_block,qsd_open-qsd_block,qsd_close-qsd_block
        movea.w QD_IOU_SSIO.w,a2            ; QB_SERIO
        jsr     (a2)
        dc.l    qsd_bp-qsd_block            ; no test of pending input
        dc.l    qsd_bp-qsd_block            ; no fetch of a byte
        dc.l    qsd_send-qsd_block          ; send a byte
        rts
        dc.l    0                           ; QB_CHAN
        dc.l    0                           ; QB_API

; ----------------------------------------------------------------------------
; qsd_open: open QSOUND...
;
; Entry: A0 name, A3 driver block
; Exit:  A0 channel definition block, D0 error code
; ----------------------------------------------------------------------------
qsd_open:
        movea.l a3,a4
        lea     -$c(a7),a7                  ; room for six option values
        movea.l a7,a3
        movea.w QD_IOU_DNAM.w,a2
        jsr     (a2)                        ; decode the name; it returns to one of these:
        bra.s   qsdop_exit                  ; name not recognised
        bra.s   qsdop_exit                  ; bad name or options
        bra.s   qsdop_name                  ; it is ours (the data below belongs to IOU_DNAM)
        dc.w    6
        dc.b    'QSOUND'                    ; device name
        dc.w    6                           ; six parameters follow
        dc.w    -1,1                        ; 1: number, default 1: chips (bit mask)
        dc.b    ' ','T'
        dc.w    0                           ; 2: T and number, default 0: type
        dc.b    ' ','F'
        dc.w    17744                       ; 3: F and number: clock in units of 100 Hz
        dc.b    ' ','P'
        dc.w    1                           ; 4: P and number: stereo mode
        dc.b    ' ','V'
        dc.w    255                         ; 5: V and number: volume
        dc.b    ' ','_'
        dc.w    10                          ; 6: underscore and number: frames of buffer

qsdop_name:
        movea.l a4,a3
        moveq   #QD_BP,d0
        cmpi.w  #1,(a7)                     ; only chip 1
        bne.s   qsdop_exit
        move.w  $a(a7),d4
        ble.s   qsdop_exit
        addq.w  #1,d4                       ; one more: a full queue has a free byte
        mulu.w  #QD_FRAME,d4                ; length of the queue
        moveq   #QD_IU,d0
        tst.l   QB_CHAN(a3)
        bne.s   qsdop_exit
        moveq   #QC_QUEUE,d1
        add.l   d4,d1
        movem.l d4/a3,-(a7)
        movea.w QD_MEM_ACHP.w,a2
        jsr     (a2)                        ; allocate the channel definition block
        movem.l (a7)+,d4/a3
        tst.l   d0
        bne.s   qsdop_exit
        lea     QC_QUEUE(a0),a2
        move.l  a2,QC_IN(a0)
        move.l  a2,QC_OUT(a0)
        move.l  d4,QC_LEN(a0)
        adda.l  d4,a2
        move.l  a2,QC_END(a0)
        clr.l   QC_PLAYED(a0)
        bsr.s   qsd_silence
        move.l  a0,QB_CHAN(a3)              ; ready for the polling task
        moveq   #0,d0
qsdop_exit:
        lea     $c(a7),a7
        rts

qsd_bp:
        moveq   #QD_BP,d0
        rts

; ----------------------------------------------------------------------------
; qsd_close: close the channel. What is still in the queue is lost.
; ----------------------------------------------------------------------------
qsd_close:
        clr.l   QB_CHAN(a3)                 ; the polling task forgets it
        bsr.s   qsd_silence
        movea.w QD_MEM_RCHP.w,a2
        jmp     (a2)                        ; release the channel definition block

; ----------------------------------------------------------------------------
; qsd_silence: write all the registers, with everything off
; ----------------------------------------------------------------------------
qsd_silence:
        movem.l d0-d7/a0-a5,-(a7)
        lea     qsd_quiet(pc),a1
        movea.l QB_API(a3),a2
        moveq   #3,d0
        jsr     (a2)
        movem.l (a7)+,d0-d7/a0-a5
        rts

qsd_quiet:
        dc.b    0,0,0,0,0,0,0,$ff,0,0,0,0,0,0

; ----------------------------------------------------------------------------
; qsd_io: I/O. Besides the byte oriented calls it supports IOF.POSR with D1 = 0,
; that returns the number of frames played.
; ----------------------------------------------------------------------------
qsd_io:
        cmpi.l  #QD_IOF_POSR,d0
        beq.s   qsdio_posr
        movem.l a2-a3,-(a7)
        jsr     QB_SERIO(a3)
        movem.l (a7)+,a2-a3
        tst.l   d0
        rts

qsdio_posr:
        tst.l   d1
        bne.s   qsd_bp
        move.l  QC_PLAYED(a0),d1
        moveq   #0,d0
        rts

; ----------------------------------------------------------------------------
; qsd_send: send routine for IOU.SSIO, D1.B = byte, A0 = channel
; ----------------------------------------------------------------------------
qsd_send:
        movea.l QC_IN(a0),a3
        move.b  d1,(a3)+
        cmpa.l  QC_END(a0),a3
        bne.s   qsdsnd_check
        lea     QC_QUEUE(a0),a3
qsdsnd_check:
        moveq   #QD_NC,d0
        cmpa.l  QC_OUT(a0),a3
        beq.s   qsdsnd_exit                 ; full: QDOS will try again
        move.l  a3,QC_IN(a0)
        moveq   #0,d0
qsdsnd_exit:
        rts

; ----------------------------------------------------------------------------
; qsd_poll: polling task, plays a frame at every frame interrupt
;
; Entry: A3 driver block
; ----------------------------------------------------------------------------
qsd_poll:
        move.l  QB_CHAN(a3),d0
        beq.s   qsdpl_exit
        movea.l d0,a0
        movea.l QC_OUT(a0),a1
        move.l  QC_IN(a0),d0
        sub.l   a1,d0                       ; bytes waiting
        bcc.s   qsdpl_check
        add.l   QC_LEN(a0),d0
qsdpl_check:
        moveq   #QD_FRAME,d1
        cmp.l   d1,d0
        blt.s   qsdpl_exit                  ; no whole frame
        movea.l QB_API(a3),a2
        moveq   #0,d3
qsdpl_loop:
        move.b  (a1)+,d1
        cmpi.b  #13,d3
        bne.s   qsdpl_write
        cmpi.b  #$ff,d1                     ; envelope shape: 255 = no change
        beq.s   qsdpl_next
qsdpl_write:
        move.b  d3,d2                       ; register
        movem.l d3/a0-a2/a5,-(a7)        ; (the ROM smashes A5, but QDOS needs it)
        moveq   #1,d0
        jsr     (a2)                        ; write a register
        movem.l (a7)+,d3/a0-a2/a5
qsdpl_next:
        addq.b  #1,d3
        cmpi.b  #QD_FRAME,d3
        bne.s   qsdpl_loop
        cmpa.l  QC_END(a0),a1               ; the queue is a whole number of frames
        bne.s   qsdpl_done
        lea     QC_QUEUE(a0),a1
qsdpl_done:
        move.l  a1,QC_OUT(a0)
        addq.l  #1,QC_PLAYED(a0)
qsdpl_exit:
        rts
qsd_end:
