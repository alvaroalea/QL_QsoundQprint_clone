;=============================================================================
; QSound/QPrint V1.32 (V1.31 with its bugs fixed) - Sinclair QL sound and printer interface ROM
; toolkit.asm - Other BASIC commands and functions
;=============================================================================

; ----------------------------------------------------------------------------
; REP_DELAY n: delay before the keys repeat, in frames
; ----------------------------------------------------------------------------
bas_repdelay:
        lea     (SYS_VARS+SV_ARDEL).l,a4
set_sysvar:
        movea.w SB_GTINT.w,a2
        jsr     (a2)
        subq.w  #1,d3
        bne.w   err_bp
        move.w  0(a6,a1.l),(a4)
        rts

; ----------------------------------------------------------------------------
; REP_FREQ n: frames between repetitions
; ----------------------------------------------------------------------------
bas_repfreq:
        lea     (SYS_VARS+SV_ARFRQ).l,a4
        bra.s   set_sysvar

; ----------------------------------------------------------------------------
; s = SGN(x)
; ----------------------------------------------------------------------------
bas_sgn:
        movea.w SB_GTFP.w,a2
        jsr     (a2)
        subq.w  #1,d3
        bne.w   err_bp
        tst.l   0(a6,a1.l)                  ; SGN(0) = 0
        bne.s   sgn_calc
        tst.w   4(a6,a1.l)
        beq.w   ret_fp
sgn_calc:
        movea.w QA_OP.w,a2
        moveq   #QA_DUP,d0                  ; duplicate
        jsr     (a2)
        moveq   #QA_ABS,d0                  ; absolute value
        jsr     (a2)
        moveq   #QA_DIV,d0                  ; divide: x/ABS(x)
        jsr     (a2)
ret_fp:
        moveq   #2,d4                       ; floating point result
        rts

; ----------------------------------------------------------------------------
; f = FRAC(x): ABS(x)-INT(ABS(x))
; ----------------------------------------------------------------------------
bas_frac:
        movea.w SB_GTFP.w,a2
        jsr     (a2)
        tst.w   d0
        bne.w   return
        subq.w  #1,d3                       ; FIX 25: just one parameter
        bne.w   err_bp
        lea     fp_frac(pc),a3
        movea.w QA_MOP.w,a2
        jsr     (a2)                        ; several operations in a row
        bra.s   ret_fp

fp_frac:
        dc.b    QA_ABS,QA_DUP,QA_INT,QA_FLOAT,QA_SUB,QA_END

; ----------------------------------------------------------------------------
; CHANNELS [#n]: list the BASIC channels
; ----------------------------------------------------------------------------
bas_channels:
        bsr.w   get_chan
        bsr.w   newline
        lea     msg_channels(pc),a1
        movea.w UT_WTEXT.w,a2
        movea.w UT_WINT.w,a3
        jsr     (a2)
        movea.l BV_CHBAS(a6),a4
        moveq   #0,d7                       ; channel number
chn_loop:
        cmpa.l  BV_CHP(a6),a4
        beq.w   chn_end
        moveq   #'#',d1
        bsr.w   put_char
        move.l  d7,d1
        jsr     (a3)
        moveq   #9,d1
        bsr.w   set_col                     ; column 9
        move.l  0(a6,a4.l),d1               ; channel ID
        bmi.w   chn_closed                  ; closed
        movea.l (SYS_VARS+SV_CHBAS).l,a5    ; find its definition block
        moveq   #0,d2
        move.w  d1,d2
        lsl.w   #2,d2
        adda.w  d2,a5
        movea.l (a5),a5
        swap    d1
        cmp.w   CH_TAG(a5),d1               ; is it still the same?
        bne.w   chn_break
        cmpi.l  #$20000,SD_SCRB(a5)         ; screen window? (screen address)
        beq.s   chn_screen
        cmpi.l  #$28000,SD_SCRB(a5)         ; second screen
        beq.s   chn_screen
        tst.w   FS_FNAME(a5)
        beq.s   chn_unknown
        cmpi.w  #$24,FS_FNAME(a5)           ; it may be a file name
        bls.s   chn_file
chn_unknown:
        lea     msg_noident(pc),a1
        jsr     (a2)
        move.w  2(a5),d1                    ; length of the definition block
        jsr     (a3)
        bra.s   chn_eol

chn_screen:
        lea     msg_screen(pc),a1
        jsr     (a2)
        move.w  SD_XSIZE(a5),d1
        jsr     (a3)
        moveq   #'x',d1
        bsr.w   put_char
        move.w  SD_YSIZE(a5),d1
        jsr     (a3)
        moveq   #'a',d1
        bsr.w   put_char
        move.w  SD_XMIN(a5),d1
        jsr     (a3)
        moveq   #'x',d1
        bsr.w   put_char
        move.w  SD_YMIN(a5),d1
        jsr     (a3)
        bra.s   chn_eol

chn_file:
        lea     FS_FNAME(a5),a1
        jsr     (a2)
chn_eol:
        bsr.w   newline
chn_next:
        addq.w  #1,d7
        adda.w  #CH_LENCH,a4
        tst.b   BV_BRK(a6)                  ; CTRL-SPACE pressed?
        beq.s   chn_break
        bra.w   chn_loop

chn_end:
        moveq   #0,d0
        rts

chn_closed:
        lea     msg_notopen(pc),a1
        jsr     (a2)
        bra.s   chn_next

chn_break:
        moveq   #ERR_NC,d0
        rts

; ----------------------------------------------------------------------------
; SYSTEM [#n]: some information about the system
; ----------------------------------------------------------------------------
bas_system:
        bsr.w   get_chan
        bsr.w   newline
        lea     msg_qdos(pc),a1
        movea.w UT_WTEXT.w,a5
        jsr     (a5)
        movea.l a0,a4
        moveq   #SMS_INFO,d0
        trap    #1                          ; D2 = version, 4 characters
        movea.l a4,a0
        lea     ROM_VERSION.l,a4            ; FIX 29: only the Sinclair ROMs have it here
        cmp.l   (a4),d2
        beq.s   sys_sinclair
        suba.l  a4,a4                       ; look for the one of Minerva: version, a word,
sys_search:
        cmp.l   (a4),d2                     ; 'JSL1' and subversion
        bne.s   sys_next
        cmpi.l  #$4a534c31,6(a4)
        beq.s   sys_minerva
sys_next:
        addq.l  #2,a4
        cmpa.l  #ROM_VERSION,a4
        bcs.s   sys_search
        movea.l AYBAS.l,a4                  ; another system: only the version
        lea     AV_SOUND(a4),a4             ; (scratch area)
        move.l  d2,(a4)
        bsr.w   sys_version
        bra.s   sys_eol

sys_minerva:
        bsr.w   sys_version
        cmpi.b  #'a',10(a4)                 ; subversion, like 'a1'
        bcs.s   sys_minname
        cmpi.b  #'z',10(a4)
        bhi.s   sys_minname
        lea     10(a4),a1
        moveq   #2,d2
        bsr.w   sys_text
sys_minname:
        lea     msg_rom(pc),a1
        jsr     (a5)
        lea     msg_minerva(pc),a1
        jsr     (a5)
        bra.s   sys_eol

sys_sinclair:
        bsr.w   sys_version
        lea     msg_rom(pc),a1
        jsr     (a5)
        lea     6(a4),a1                    ; name of the ROM, like 'JS'
        moveq   #2,d2
        bsr.w   sys_text
sys_eol:
        bsr.w   newline
        tst.w   (SYS_VARS+SV_CAPS).l
        beq.s   sys_repeat
        lea     msg_caps(pc),a1
        jsr     (a5)
sys_repeat:
        lea     msg_repeat(pc),a1
        jsr     (a5)
        move.w  (SYS_VARS+SV_ARFRQ).l,d1
        movea.w UT_WINT.w,a4
        jsr     (a4)
        lea     msg_after(pc),a1
        jsr     (a5)
        move.w  (SYS_VARS+SV_ARDEL).l,d1
        jsr     (a4)
        bsr.w   newline
        lea     msg_devices(pc),a1
        jsr     (a5)
        lea     (SYS_VARS+SV_DDLST).l,a4    ; list of directory device drivers
sys_device:
        tst.l   (a4)
        beq.s   sys_end
        movea.l (a4),a4
        lea     $24(a4),a1                  ; name of the device
        cmpi.w  #$14,(a1)                   ; not a sensible length
        bhi.s   sys_space
        jsr     (a5)
sys_space:
        moveq   #' ',d1
        bsr.s   put_char
        bra.s   sys_device

sys_end:
        bsr.w   newline
        moveq   #0,d0
        rts

; ----------------------------------------------------------------------------
; sys_version - print the 4 characters at A4; sys_text - print D2.W ones at A1
; ----------------------------------------------------------------------------
sys_version:
        movea.l a4,a1
        moveq   #4,d2
sys_text:
        moveq   #IOB_SMUL,d0
        moveq   #-1,d3
        trap    #3
        rts

; ----------------------------------------------------------------------------
; put_char - print the character D1.B in the channel A0
; ----------------------------------------------------------------------------
put_char:
        moveq   #IOB_SBYT,d0
        moveq   #-1,d3
        trap    #3
        rts

; ----------------------------------------------------------------------------
; EXTRAS [#n]: list the BASIC commands and functions in machine code
; ----------------------------------------------------------------------------
bas_extras:
        bsr.w   get_chan
        moveq   #0,d7                       ; column
        bsr.w   newline
        bsr.w   newline
        movea.l BV_NTBAS(a6),a3
ext_loop:
        moveq   #$e,d1
        and.b   0(a6,a3.l),d1
        subq.b  #8,d1                       ; machine code procedure or function?
        bne.s   ext_next
        cmpi.l  #$c000,4(a6,a3.l)           ; not one of the QL ROM
        blt.s   ext_next
        move.l  a3,d1
        bsr.w   push_name                   ; copy its name
        bsr.w   next_col                    ; next column
        bsr.w   print_str                   ; print it
        bne.s   ext_exit
        bsr.w   newline
        bne.s   ext_exit
ext_next:
        addq.l  #8,a3
        cmpa.l  BV_NTP(a6),a3
        blt.s   ext_loop
ext_exit:
        rts

; ----------------------------------------------------------------------------
; push_name - copy the name of the name table entry D1 to the RI stack
; ----------------------------------------------------------------------------
push_name:
        moveq   #0,d3
        move.w  2(a6,d1.l),d3
        add.l   BV_NLBAS(a6),d3
        bsr.s   push_text
        rts

push_text:
        moveq   #3,d1
        add.b   0(a6,d3.l),d1
        bclr    #0,d1
        bsr.s   reserve
        add.w   d1,d3
push_loop:
        subq.l  #1,d3                       ; backwards
        subq.l  #1,a1
        move.b  -1(a6,d3.l),0(a6,a1.l)
        subq.w  #1,d1
        bgt.s   push_loop
        clr.b   0(a6,a1.l)                  ; high byte of the length
        rts

reserve:
        movea.w QA_RESRI.w,a2
        movem.l d1-d3,-(a7)
        jsr     (a2)                        ; D1 bytes in the arithmetic stack
        movem.l (a7)+,d1-d3
        movea.l BV_RIP(a6),a1
        rts

newline:
        moveq   #$a,d1
        moveq   #5,d0
        bra.s   do_io

; ----------------------------------------------------------------------------
; print_str - print the string A1 (relative to A6)
; ----------------------------------------------------------------------------
print_str:
        move.w  0(a6,a1.l),d2
        addq.l  #2,a1
        moveq   #IOB_SMUL,d0
        trap    #4                          ; the next trap uses addresses relative to A6
do_io:
        move.l  d3,-(a7)
        moveq   #-1,d3
        trap    #3
        move.l  (a7)+,d3
        tst.l   d0
        rts

; ----------------------------------------------------------------------------
; next_col - move to the next 12 character column, or to the next line
; ----------------------------------------------------------------------------
next_col:
        tst.w   d7
        beq.w   col_set
        movem.l d1-d3,-(a7)
        move.w  d7,d1
        add.w   #$c,d1                      ; does another one fit?
        bsr.s   set_col
        movem.l (a7)+,d1-d3
        tst.w   d0
        beq.s   col_set
        bsr.s   newline
        moveq   #0,d7
col_set:
        movem.l d1-d3,-(a7)
        move.w  d7,d1
        bsr.s   set_col
        movem.l (a7)+,d1-d3
        add.w   #$c,d7
        rts

set_col:
        moveq   #IOW_SCOL,d0
        moveq   #-1,d3
        trap    #3
        rts

; ----------------------------------------------------------------------------
; RJOB_A: remove all the jobs (except BASIC)
; ----------------------------------------------------------------------------
bas_rjoba:
        lea     SYS_VARS.l,a1
        movea.l SV_JBTOP(a1),a2
        movea.l SV_JBBAS(a1),a1
        addq.l  #4,a1                       ; skip job 0
        moveq   #1,d2
rjob_loop:
        movea.l (a1)+,a3
        move.w  JB_TAG(a3),d1               ; build the job ID
        swap    d1
        move.w  d2,d1
        addq.w  #1,d2
        movem.l d2/a1-a2,-(a7)
        moveq   #SMS_FRJB,d0
        moveq   #0,d3
        trap    #1                          ; errors do not matter
        movem.l (a7)+,d2/a1-a2
        cmpa.l  a1,a2
        bne.s   rjob_loop
        moveq   #0,d0
        rts
