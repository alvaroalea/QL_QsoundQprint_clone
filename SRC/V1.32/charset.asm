;=============================================================================
; QSound/QPrint V1.32 (V1.31 with its bugs fixed) - Sinclair QL sound and printer interface ROM
; charset.asm - Printer character tables
;=============================================================================

; ----------------------------------------------------------------------------
; ENGLISH, AMERICAN, GRAPHIC: no translation (table = identity)
; ----------------------------------------------------------------------------
bas_english:
        movea.l AYBAS.l,a0
        adda.w  #AV_XLATE,a0
        moveq   #0,d0
english_loop:
        move.b  d0,0(a0,d0.w)
        addq.b  #1,d0
        bne.s   english_loop
        rts

; ----------------------------------------------------------------------------
; GERMAN: QL codes of the national characters to 7 bit ISO
; ----------------------------------------------------------------------------
bas_german:
        bsr.w   bas_english
        move.b  #$40,$b6(a0)                ; paragraph
        move.b  #$5b,$a0(a0)                ; A umlaut
        move.b  #$5c,$a4(a0)                ; O umlaut
        move.b  #$5d,$a7(a0)                ; U umlaut
        move.b  #$7b,$80(a0)                ; a umlaut
        move.b  #$7c,$84(a0)                ; o umlaut
        move.b  #$7d,$87(a0)                ; u umlaut
        move.b  #$7e,$9c(a0)                ; sharp s
        rts

; ----------------------------------------------------------------------------
; FRENCH
; ----------------------------------------------------------------------------
bas_french:
        bsr.w   bas_english
        move.b  #$40,$8d(a0)                ; a grave
        move.b  #$5b,$ba(a0)                ; degree
        move.b  #$5c,$88(a0)                ; c cedilla
        move.b  #$5d,$b6(a0)                ; paragraph
        move.b  #$7b,$83(a0)                ; e acute
        move.b  #$7c,$9a(a0)                ; u grave
        move.b  #$7d,$90(a0)                ; e grave
        move.b  #$7e,$a8(a0)
        rts

; ----------------------------------------------------------------------------
; SPANISH
; ----------------------------------------------------------------------------
bas_spanish:
        bsr.w   bas_english
        move.b  #$5b,$b3(a0)                ; inverted exclamation mark
        move.b  #$5c,$a9(a0)                ; N tilde
        move.b  #$5d,$b4(a0)                ; inverted question mark
        move.b  #$7c,$89(a0)                ; n tilde
        rts

; ----------------------------------------------------------------------------
; ITALIAN
; ----------------------------------------------------------------------------
bas_italian:
        bsr.w   bas_english
        move.b  #$5b,$ba(a0)                ; degree
        move.b  #$5d,$83(a0)                ; e acute
        move.b  #$60,$9a(a0)                ; u grave
        move.b  #$7b,$8d(a0)                ; a grave
        move.b  #$7c,$97(a0)                ; o grave
        move.b  #$7d,$90(a0)                ; e grave
        move.b  #$7e,$94(a0)                ; i grave
        rts

; ----------------------------------------------------------------------------
; TRANSLATE a$,b$: print character a$ as b$
; ----------------------------------------------------------------------------
bas_translate:
        movea.w SB_GTSTR.w,a2
        jsr     (a2)
        cmpi.w  #2,d3                       ; two strings...
        bne.w   err_bp
        cmpi.w  #1,0(a6,a1.l)               ; ...of one character
        bne.w   err_bp
        cmpi.w  #1,4(a6,a1.l)
        bne.w   err_bp
        moveq   #0,d0
        move.b  2(a6,a1.l),d0               ; character to translate
        movea.l AYBAS.l,a0
        adda.w  #AV_XLATE,a0
        move.b  6(a6,a1.l),0(a0,d0.w)       ; its new code
        moveq   #0,d0
        rts

; ----------------------------------------------------------------------------
; ay_xlate - API 11: replace the translation table with the 256 bytes at (A1)
; ----------------------------------------------------------------------------
ay_xlate:
        movea.l AYBAS.l,a0
        adda.w  #AV_XLATE,a0
        moveq   #$3f,d0                     ; 64 long words
xlate_loop:
        move.l  (a1)+,(a0)+
        dbf     d0,xlate_loop
        moveq   #0,d0
        rts
