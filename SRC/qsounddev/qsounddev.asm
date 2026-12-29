;=============================================================================
; qsounddev.asm - QSOUND device for the ROMs V1.3x, as a resident extension
;=============================================================================
;
;       LRESPR flp1_qsounddev_bin
; or    a=RESPR(1024): LBYTES flp1_qsounddev_bin,a: CALL a
;
; After this, any program that needs the device of the ROM V1.94 can be used,
; as the original ayplay_exe. The memory must not be released.
;
; If the device is already there (ROM V1.94, or this file loaded before) it does
; nothing. When it is installed it prints its name and version in the channel #0.
; Without a QSound ROM it returns "not found".
; ----------------------------------------------------------------------------

QX_OPEN         equ     1               ; trap #2
QX_CLOSE        equ     2
QX_UT_MTEXT     equ     $d0             ; vector: print a string

        org     0                           ; position independent

; ----------------------------------------------------------------------------
; Exit: D0 = 0 or error code, the other registers are preserved
; ----------------------------------------------------------------------------
        movem.l d1-d7/a0-a5,-(a7)
        lea     qx_name(pc),a0              ; is there a device already?
        moveq   #-1,d1
        moveq   #0,d3
        moveq   #QX_OPEN,d0
        trap    #2
        tst.l   d0
        beq.s   qx_close                    ; yes
        moveq   #QD_NF,d1
        cmp.l   d1,d0
        bne.s   qx_ok                       ; yes, but it is in use
        bsr.s   qs_rom
        bne.s   qx_exit
        lea     qsd_block(pc),a4            ; the driver is used where it is
        bsr.s   qs_link
        suba.l  a0,a0                       ; channel #0
        lea     qx_banner(pc),a1
        movea.w QX_UT_MTEXT.w,a2
        jsr     (a2)
        bra.s   qx_ok                       ; installed, even if it can not print

qx_close:
        moveq   #QX_CLOSE,d0
        trap    #2
qx_ok:
        moveq   #0,d0
qx_exit:
        movem.l (a7)+,d1-d7/a0-a5
        rts

qx_name:
        dc.w    6
        dc.b    'QSOUND'

qx_banner:
        dc.w    qx_banner_end-qx_banner-2
        dc.b    'Qsound Device Driver 0.1',10
qx_banner_end:
        even

        include 'qsdrv.asm'
        end
