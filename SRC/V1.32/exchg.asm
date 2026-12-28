;=============================================================================
; QSound/QPrint V1.32 (V1.31 with its bugs fixed) - Sinclair QL sound and printer interface ROM
; exchg.asm - EXCHG command: search and replace in a file
;=============================================================================

; ----------------------------------------------------------------------------
; EXCHG file,old$,new$
;
; Replaces every old$ by new$ (same length, 16 characters at most, upper and
; lower case are the same) in a file. The work is done by a background job
; called "Exchange"; this routine checks the parameters and starts it.
;
; Job stack frame (relative to A6 inside the job):
;   0    channel ID        -$12/-$10  new$ (length, text)
;   -$34 read buffer       -$24/-$22  old$ (length, text)
; ----------------------------------------------------------------------------
bas_exchg:
        movea.l a5,a2
        suba.l  a3,a2
        cmpa.l  #$18,a2                     ; three parameters
        bne.w   err_bp
        movem.l a3/a5,-(a7)
        bsr.w   get_name                    ; get the file name, quoted or not
        movem.l (a7)+,a3/a5
        tst.l   d0                          ; FIX 23: check it
        bne.w   exc_exit
        movea.l a1,a4                       ; name, relative to A6
        lea     0(a6,a1.l),a0
        moveq   #0,d3
        moveq   #-1,d1
        moveq   #IOA_OPEN,d0
        trap    #2                          ; try the name as it is
        tst.w   d0
        beq.s   exc_opened
        tst.l   (SYS_VARS+SV_DATAD).l       ; is there a default data directory?
        beq.s   exc_notfound
        lea     -$40(a7),a7
        movea.l a7,a1
        movea.l (SYS_VARS+SV_DATAD).l,a0    ; build default directory + name
        move.w  (a0)+,d2
        move.w  0(a6,a4.l),d3
        addq.l  #2,a4
        move.w  d2,d0
        add.w   d3,d0
        cmpi.w  #$3e,d0                     ; FIX 23: does it fit?
        bhi.s   exc_toolong
        lea     2(a1),a2
        move.w  d0,(a1)
        bra.s   exc_dirnext                 ; FIX 23: any of them may be empty

exc_copydir:
        move.b  (a0)+,(a2)+
exc_dirnext:
        dbf     d2,exc_copydir
        bra.s   exc_namenext

exc_copyname:
        move.b  0(a6,a4.l),(a2)+
        addq.l  #1,a4
exc_namenext:
        dbf     d3,exc_copyname
        movea.l a1,a0
        moveq   #0,d3
        moveq   #-1,d1
        moveq   #IOA_OPEN,d0
        trap    #2                          ; try again
        lea     $40(a7),a7
        tst.w   d0
        beq.s   exc_opened
        bra.s   exc_notfound

exc_toolong:
        lea     $40(a7),a7
exc_notfound:
        moveq   #ERR_NF,d0
exc_exit:
        rts

; ----------------------------------------------------------------------------
; File open: create the job
; ----------------------------------------------------------------------------
exc_opened:
        movea.l a0,a4
        moveq   #0,d1
        moveq   #30,d2                      ; code: just the header
        move.l  #500,d3                     ; data space
        suba.l  a1,a1
        moveq   #SMS_CRJB,d0
        trap    #1
        tst.w   d0
        beq.s   exc_created
        move.l  d0,d4                       ; FIX 23: close the file if there is no job
        movea.l a4,a0
        moveq   #IOA_CLOS,d0
        trap    #2
        move.l  d4,d0
        rts

exc_created:
        move.w  #$4ef9,(a0)+                ; header: JMP exc_job
        lea     exc_job(pc),a1
        move.l  a1,(a0)+
        move.w  #$4afb,(a0)+                ; job flag
        move.w  #8,(a0)+                    ; name length
        move.l  #$45786368,(a0)+            ; 'Exch'
        move.l  #$616e6765,(a0)+            ; 'ange'
        moveq   #SMS_ACJB,d0
        moveq   #0,d2
        moveq   #0,d3
        trap    #1                          ; activate it, priority 0 (not running yet)
        move.l  d1,d7
        movea.l JB_A7(a0),a2                ; job stack pointer
        move.l  a4,-(a2)                    ; push the channel ID
        movem.l d1/a0/a2,-(a7)
        addq.l  #8,a3
        movea.w SB_GTSTR.w,a2
        jsr     (a2)                        ; get old$ and new$
        movem.l (a7)+,d1/a0/a2
        cmpi.w  #2,d3
        bne.w   exc_bad
        tst.w   d0
        bne.w   exc_bad
        move.w  0(a6,a1.l),d1               ; (A1 stays relative to A6)
        beq.w   exc_bad                     ; FIX 23: empty strings are not valid
        cmpi.w  #$10,d1
        bhi.w   exc_bad                     ; 16 characters at most
        addq.l  #2,a1
        move.w  d1,-$24(a2)
        addq.w  #1,d1
        bclr    #0,d1
        subq.w  #1,d1
        lea     -$22(a2),a3
exc_copyold:
        move.b  0(a6,a1.l),(a3)+
        addq.l  #1,a1
        dbf     d1,exc_copyold
        move.w  0(a6,a1.l),d1
        addq.l  #2,a1
        cmp.w   -$24(a2),d1                 ; both must be equally long
        bne.w   exc_bad
        move.w  d1,-$12(a2)
        lea     -$10(a2),a3
        subq.w  #1,d1
exc_copynew:
        move.b  0(a6,a1.l),(a3)+
        addq.l  #1,a1
        dbf     d1,exc_copynew
        move.l  a2,JB_A7(a0)
        move.l  d7,d1
        moveq   #4,d2
        moveq   #SMS_SPJB,d0
        trap    #1                          ; priority 4: go!
        rts

; ----------------------------------------------------------------------------
; exc_job - code of the "Exchange" job
; ----------------------------------------------------------------------------
exc_job:
        movea.l a7,a6
        lea     -$36(a7),a7
        movea.l a7,a1
        moveq   #0,d7                       ; D7 = position in the file
        moveq   #0,d6
        move.w  -$24(a6),d6                 ; D6 = length of the strings
        move.w  d6,d4                       ; D4 = length - 1
        subq.w  #1,d4
        movea.l (a6),a0                     ; channel
        lea     -$34(a6),a5                 ; A5 = read buffer
        moveq   #-1,d3                      ; wait forever
exc_next:
        moveq   #IOF_POSA,d0
        move.l  d7,d1
        trap    #3                          ; position the file
        tst.w   d0
        bne.w   exc_end
        moveq   #IOB_FMUL,d0
        move.l  d6,d2
        movea.l a5,a1
        trap    #3                          ; read as many bytes as old$ has
        tst.w   d0
        bne.w   exc_end                     ; end of file: finished
        movea.l a5,a2
        lea     -$22(a6),a4
        move.w  d4,d5
exc_compare:
        cmpm.b  (a2)+,(a4)+
        bne.s   exc_case
exc_same:
        dbf     d5,exc_compare
        moveq   #IOF_POSA,d0
        move.l  d7,d1
        trap    #3                          ; found: go back...
        move.w  d6,d2
        lea     -$10(a6),a1
        moveq   #IOB_SMUL,d0
        trap    #3                          ; ...and write new$ on top
exc_advance:
        addq.l  #1,d7                       ; next position, byte by byte
        bra.s   exc_next

exc_case:
        subq.w  #1,a2                       ; compare again with the other case
        subq.w  #1,a4
        move.b  (a2),d0                     ; FIX 23: only for letters. It also made
        bmi.s   exc_letter                  ; CHR$(10) equal to '*' (accented: over 127)
        ori.b   #$20,d0
        cmpi.b  #'a',d0
        bcs.s   exc_advance
        cmpi.b  #'z',d0
        bhi.s   exc_advance
exc_letter:
        bchg    #5,(a2)
        cmpm.b  (a2)+,(a4)+
        beq.s   exc_same
        bra.s   exc_advance

exc_end:
        movea.l (a6),a0
        moveq   #IOA_CLOS,d0
        trap    #2                          ; close the file
        moveq   #-1,d1
        moveq   #0,d3
        moveq   #SMS_FRJB,d0
        trap    #1                          ; remove this job
        rts

; ----------------------------------------------------------------------------
; Wrong parameters: undo everything
; ----------------------------------------------------------------------------
exc_bad:
        movea.l (a2)+,a0
        moveq   #IOA_CLOS,d0
        trap    #2                          ; close the file
        move.l  d7,d1
        moveq   #0,d3
        moveq   #SMS_FRJB,d0
        trap    #1                          ; remove the job
        moveq   #ERR_BP,d0
        rts
