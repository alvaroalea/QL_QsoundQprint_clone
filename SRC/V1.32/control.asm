;=============================================================================
; QSound/QPrint V1.32 (V1.31 with its bugs fixed) - Sinclair QL sound and printer interface ROM
; control.asm - CONTROL command: show the job that reads the keyboard
;=============================================================================

; ----------------------------------------------------------------------------
; CONTROL: start the "Input Control" job if it is not running
; ----------------------------------------------------------------------------
bas_control:
        movea.l AYBAS.l,a4
        tst.l   AV_CTRLJOB(a4)
        beq.s   ctl_create
        move.l  AV_CTRLJOB(a4),d1           ; already started: does it still exist?
        moveq   #0,d2
        moveq   #SMS_INJB,d0
        trap    #1
        tst.w   d0
        beq.w   return
ctl_create:
        moveq   #0,d1
        move.l  #28,d2                      ; code: just the header
        move.l  #200,d3                     ; data space (FIX 24: the upper word was not set)
        suba.l  a1,a1
        moveq   #SMS_CRJB,d0
        trap    #1
        tst.w   d0
        bne.w   return
        movea.l a0,a1
        move.w  #$4ef9,(a1)+                ; header: JMP ctl_job
        lea     ctl_job(pc),a2
        move.l  a2,(a1)+
        move.w  #$4afb,(a1)+                ; job flag
        move.w  #$d,(a1)+                   ; name length
        move.l  #$496e7075,(a1)+            ; 'Inpu'
        move.l  #$7420436f,(a1)+            ; 't Co'
        move.l  #$6e74726f,(a1)+            ; 'ntro'
        move.b  #'l',(a1)
        moveq   #1,d2                       ; priority 1
        moveq   #0,d3
        moveq   #SMS_ACJB,d0
        trap    #1
        move.l  d1,AV_CTRLJOB(a4)
        rts

; ----------------------------------------------------------------------------
; ctl_job - code of the "Input Control" job
; ----------------------------------------------------------------------------
ctl_job:
        moveq   #SMS_INFO,d0
        trap    #1
        movea.l a0,a6                       ; A6 = system variables
        lea     ctl_window(pc),a1
        movea.w OPW_SCR.w,a0
        jsr     (a0)                        ; open its window
        movea.l a0,a5
ctl_loop:
        movea.l SV_KEYQ(a6),a4              ; current keyboard queue
        movea.l SV_CHBAS(a6),a3
        move.w  SV_CHMAX(a6),d7             ; FIX 24: the last channel was not checked
ctl_find:
        movea.l (a3)+,a2
        adda.l  #SD_KEYQ,a2
        cmpa.l  a2,a4                       ; is it the queue of this channel?
        beq.s   ctl_found
        dbf     d7,ctl_find
        bra.s   ctl_loop

ctl_found:
        suba.l  #SD_KEYQ,a2
        move.l  CH_JOBWT(a2),d1             ; job waiting for this channel
        move.l  CH_OWNER(a2),d2
        move.l  d1,d7
        moveq   #SMS_INJB,d0
        trap    #1                          ; A0 = job header
        tst.l   d0
        bne.s   ctl_loop                    ; FIX 24: the job has gone
        lea     8(a0),a4                    ; its name...
        cmpi.w  #$4afb,6(a0)
        beq.s   ctl_named
        lea     msg_noname(pc),a4           ; ...FIX 24: if it has one
ctl_named:
        movea.l a5,a0
        movea.l AYBAS.l,a3
        cmp.l   AV_LASTJOB(a3),d7           ; the same job as before?
        bne.s   ctl_newjob
        moveq   #0,d1
        moveq   #0,d2
        moveq   #IOW_SCUR,d0
        trap    #3                          ; yes: write on top
        bra.s   ctl_print

ctl_newjob:
        move.l  d7,AV_LASTJOB(a3)
        moveq   #-1,d3
        moveq   #IOW_CLRA,d0
        trap    #3                          ; no: clear the window
ctl_print:
        moveq   #2,d1
        moveq   #0,d2
        moveq   #-1,d3
        moveq   #IOW_SSIZ,d0
        trap    #3                          ; characters of double width
        movea.w UT_WTEXT.w,a2
        lea     msg_curjob(pc),a1
        jsr     (a2)                        ; 'Current Job:'
        tst.l   d7
        bne.s   ctl_name
        lea     msg_basic(pc),a4            ; job 0 has no header
ctl_name:
        movea.l a4,a1
        move.w  (a1)+,d2
        cmpi.w  #$a,d2                      ; 10 characters at most
        bls.s   ctl_name10
        moveq   #$a,d2
ctl_name10:
        moveq   #IOB_SMUL,d0
        trap    #3
        moveq   #4,d1
        moveq   #1,d2
        moveq   #IOW_DEFB,d0
        trap    #3                          ; border
        moveq   #IOW_CLRR,d0
        trap    #3                          ; clear the rest of the line
        moveq   #IOW_NEWL,d0
        trap    #3                          ; new line
        lea     msg_job(pc),a1
        movea.w UT_WTEXT.w,a2
        jsr     (a2)                        ; '   Job#'
        move.w  d7,d1
        movea.w UT_WINT.w,a1
        jsr     (a1)                        ; job number
        moveq   #IOW_CLRR,d0
        trap    #3
        bra.w   ctl_loop
