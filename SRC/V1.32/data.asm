;=============================================================================
; QSound/QPrint V1.32 (V1.31 with its bugs fixed) - Sinclair QL sound and printer interface ROM
; data.asm - BASIC keywords, tables, texts and font
;=============================================================================

; ----------------------------------------------------------------------------
; BASIC extensions, linked by QDOS (pointer in the ROM header)
; ----------------------------------------------------------------------------
basic_table:
        dc.w    38                          ; number of procedures (as SB_INIPR wants it)
        dc.w    bas_exchg-*
        dc.b    5,'EXCHG'
        dc.w    bas_bell-*
        dc.b    4,'BELL',$20
        dc.w    bas_explode-*
        dc.b    7,'EXPLODE'
        dc.w    bas_shoot-*
        dc.b    5,'SHOOT'
        dc.w    bas_pokeay-*
        dc.b    7,'POKE_AY'
        dc.w    bas_listay-*
        dc.b    7,'LIST_AY'
        dc.w    bas_play-*
        dc.b    4,'PLAY',$20
        dc.w    bas_hold-*
        dc.b    4,'HOLD',$20
        dc.w    bas_release-*
        dc.b    7,'RELEASE'
        dc.w    bas_envelope-*
        dc.b    8,'ENVELOPE',$20
        dc.w    bas_paruse-*
        dc.b    7,'PAR_USE'
        dc.w    bas_parstop-*
        dc.b    8,'PAR_STOP',$20
        dc.w    bas_english-*
        dc.b    7,'ENGLISH'
        dc.w    bas_german-*
        dc.b    6,'GERMAN',$20
        dc.w    bas_french-*
        dc.b    6,'FRENCH',$20
        dc.w    bas_spanish-*
        dc.b    7,'SPANISH'
        dc.w    bas_italian-*
        dc.b    7,'ITALIAN'
        dc.w    bas_english-*
        dc.b    8,'AMERICAN',$20
        dc.w    bas_english-*
        dc.b    7,'GRAPHIC'
        dc.w    bas_translate-*
        dc.b    9,'TRANSLATE'
        dc.w    bas_curflash-*
        dc.b    9,'CUR_FLASH'
        dc.w    bas_up-*
        dc.b    2,'UP',$20
        dc.w    bas_down-*
        dc.b    4,'DOWN',$20
        dc.w    bas_left-*
        dc.b    4,'LEFT',$20
        dc.w    bas_right-*
        dc.b    5,'RIGHT'
        dc.w    bas_cursen-*
        dc.b    6,'CURSEN',$20
        dc.w    bas_curdis-*
        dc.b    6,'CURDIS',$20
        dc.w    bas_newfont-*
        dc.b    8,'NEW_FONT',$20
        dc.w    bas_oldfont-*
        dc.b    8,'OLD_FONT',$20
        dc.w    bas_control-*
        dc.b    7,'CONTROL'
        dc.w    bas_sound-*
        dc.b    5,'SOUND'
        dc.w    bas_extras-*
        dc.b    6,'EXTRAS',$20
        dc.w    bas_system-*
        dc.b    6,'SYSTEM',$20
        dc.w    bas_channels-*
        dc.b    8,'CHANNELS',$20
        dc.w    bas_repdelay-*
        dc.b    9,'REP_DELAY'
        dc.w    bas_repfreq-*
        dc.b    8,'REP_FREQ',$20
        dc.w    bas_rjoba-*
        dc.b    6,'RJOB_A',$20
        dc.w    bas_home-*
        dc.b    4,'HOME',$20
        dc.w    0                           ; end of the procedures

        dc.w    8                           ; number of functions (as SB_INIPR wants it)
        dc.w    bas_peekay-*
        dc.b    7,'PEEK_AY'
        dc.w    bas_playing-*
        dc.b    7,'PLAYING'
        dc.w    bas_qdos-*
        dc.b    5,'QDOS$'
        dc.w    bas_dmode-*
        dc.b    6,'D_MODE',$20
        dc.w    bas_dtype-*
        dc.b    6,'D_TYPE',$20
        dc.w    bas_netnr-*
        dc.b    6,'NET_NR',$20
        dc.w    bas_sgn-*
        dc.b    3,'SGN'
        dc.w    bas_frac-*
        dc.b    4,'FRAC',$20
        dc.w    0                           ; end of the functions

; ----------------------------------------------------------------------------
; PSG register sets (R0-R13)
; ----------------------------------------------------------------------------
snd_quiet:
; silence
        dc.b    $00,$00,$00,$00,$00,$00,$00,$ff,$00,$00,$00,$00,$00,$00
snd_explode:
; EXPLODE
        dc.b    $00,$00,$00,$00,$00,$00,$1f,$07,$10,$10,$10,$00,$10,$00
snd_shoot:
; SHOOT
        dc.b    $00,$00,$00,$00,$00,$00,$10,$07,$10,$10,$10,$00,$03,$00
snd_bell:
; BELL
        dc.b    $64,$00,$65,$00,$00,$00,$00,$f8,$10,$10,$00,$00,$04,$00
snd_gong:
; start-up sound
        dc.b    $3c,$00,$3d,$00,$3f,$00,$00,$f8,$10,$10,$10,$00,$09,$00

; ----------------------------------------------------------------------------
; Machine code functions, offsets from the start of the ROM
; ----------------------------------------------------------------------------
api_table:
; 0: reset
        dc.w    ay_reset-rom_start
        dc.w    ay_wrreg-rom_start          ; 1: write a register
        dc.w    ay_rdreg-rom_start          ; 2: read a register
        dc.w    ay_wrall-rom_start          ; 3: write all
        dc.w    ay_rdall-rom_start          ; 4: read all
        dc.w    ay_play-rom_start           ; 5: play
        dc.w    ay_playing-rom_start        ; 6: playing?
        dc.w    ay_hold-rom_start           ; 7: hold
        dc.w    ay_release-rom_start        ; 8: release
        dc.w    ay_noise-rom_start          ; 9: predefined noise
        dc.w    ay_sound-rom_start          ; 10: sound
        dc.w    ay_xlate-rom_start          ; 11: printer table

; ----------------------------------------------------------------------------
; Arithmetic program for SOUND: divide, integer, end
; ----------------------------------------------------------------------------
fp_period:
        dc.b    QA_DIV,QA_INT,QA_END,0

; ----------------------------------------------------------------------------
; Commands of the sound lists, relative offsets
; ----------------------------------------------------------------------------
cmd_table:
; 0
        dc.w    cmd_tone-*
        dc.w    cmd_volume-*                ; 1
        dc.w    cmd_noise-*                 ; 2
        dc.w    cmd_tempo-*                 ; 3
        dc.w    cmd_stop-*                  ; 4
        dc.w    cmd_release-*               ; 5
        dc.w    cmd_noiseper-*              ; 6
        dc.w    cmd_shape-*                 ; 7
        dc.w    cmd_envper-*                ; 8

; ----------------------------------------------------------------------------
; Class of each character of a PLAY string, codes 32 to 127
; ----------------------------------------------------------------------------
chr_class:
; !"#$%&'()*+,-./
        dc.b    $00,$00,$00,$01,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00
        dc.b    $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$00 ; 0123456789:;<=>?
        dc.b    $00,$0c,$02,$0c,$0c,$0c,$0c,$0c,$0c,$00,$00,$00,$03,$00,$07,$08 ; @ABCDEFGHIJKLMNO
        dc.b    $09,$00,$06,$05,$00,$00,$04,$0a,$0b,$00,$00,$00,$00,$00,$00,$00 ; PQRSTUVWXYZ[\]^_
        dc.b    $00,$0d,$02,$0d,$0d,$0d,$0d,$0d,$0d,$00,$00,$00,$03,$00,$07,$08 ; pound sign and a-o
        dc.b    $09,$00,$06,$05,$00,$00,$04,$0a,$0b,$00,$00,$00,$00,$00,$00,$00 ; p-z...

; ----------------------------------------------------------------------------
; Routine for each class, relative offsets
; ----------------------------------------------------------------------------
cls_table:
; 0 not valid
        dc.w    tok_bad-*
        dc.w    tok_sharp-*                 ; 1 #
        dc.w    tok_flat-*                  ; 2 b
        dc.w    tok_length-*                ; 3 l
        dc.w    tok_volume-*                ; 4 v
        dc.w    tok_sync-*                  ; 5 s
        dc.w    tok_release-*               ; 6 r
        dc.w    tok_noise-*                 ; 7 n
        dc.w    tok_octave-*                ; 8 o
        dc.w    tok_pause-*                 ; 9 p
        dc.w    tok_wrap-*                  ; 10 w
        dc.w    tok_wrapper-*               ; 11 x
        dc.w    tok_note-*                  ; 12 upper case note
        dc.w    tok_lower-*                 ; 13 lower case note

; ----------------------------------------------------------------------------
; Notes A to H as offsets in the octave. The last word is not one of them:
; it is the B under octave 0, just before the table (for Cb)
; ----------------------------------------------------------------------------
note_offset:
        dc.w    $0012,$00ff,$0000,$0004,$0008,$000a,$000e,$0016,$0fa0

; ----------------------------------------------------------------------------
; Tone periods, 10 octaves of 12 semitones from C, plus one for B sharp
; ----------------------------------------------------------------------------
note_period:
; octave 0
        dc.w    $0eee,$0e18,$0d4d,$0c8e,$0bda,$0b2f,$0a8f,$09f7,$0968,$08e1,$0861,$07e9
        dc.w    $0777,$070c,$06a7,$0647,$05ed,$0598,$0547,$04fc,$04b4,$0470,$0431,$03f4 ; octave 1
        dc.w    $03bc,$0386,$0353,$0324,$02f6,$02cc,$02a4,$027e,$025a,$0238,$0218,$01fa ; octave 2
        dc.w    $01de,$01c3,$01aa,$0192,$017b,$0166,$0152,$013f,$012d,$011c,$010c,$00fd ; octave 3
        dc.w    $00ef,$00e1,$00d5,$00c9,$00be,$00b3,$00a9,$009f,$0096,$008e,$0086,$007f ; octave 4
        dc.w    $0077,$0071,$006a,$0064,$005f,$0059,$0054,$0050,$004b,$0047,$0043,$003f ; octave 5
        dc.w    $003c,$0038,$0035,$0032,$002f,$002d,$002a,$0028,$0026,$0024,$0022,$0020 ; octave 6
        dc.w    $001e,$001c,$001b,$0019,$0018,$0016,$0015,$0014,$0013,$0012,$0011,$0010 ; octave 7
        dc.w    $000f,$000e,$000d,$000c,$000c,$000b,$000a,$000a,$0009,$0009,$0008,$0008 ; octave 8
        dc.w    $0007,$0007,$0006,$0006,$0006,$0005,$0005,$0005,$0004,$0004,$0004,$0004 ; octave 9
        dc.w    $0003

; ----------------------------------------------------------------------------
; Window of the CONTROL job: border colour and width, paper, ink, size, origin
; ----------------------------------------------------------------------------
ctl_window:
        dc.b    $04,$01,$00,$07,$00,$94,$00,$20,$01,$60,$00,$00

; ----------------------------------------------------------------------------
; Texts: length word and characters
; ----------------------------------------------------------------------------
msg_curjob:
        dc.w    13
        dc.b    'Current Job:',$0a,$00
msg_job:
        dc.w    7
        dc.b    '   Job#',$00
msg_basic:
        dc.w    10
        dc.b    'SuperBasic'
msg_noname:
        dc.w    0
msg_qdos:
        dc.w    13
        dc.b    'QDOS Version ',$20
msg_rom:
        dc.w    7
        dc.b    ' - ROM ',$20
msg_minerva:
        dc.w    7
        dc.b    'Minerva',$20
msg_devices:
        dc.w    19
        dc.b    'Directory devices:',$0a,$0a
msg_caps:
        dc.w    10
        dc.b    'Caps lock',$0a
msg_repeat:
        dc.w    7
        dc.b    'Repeat ',$20
msg_after:
        dc.w    7
        dc.b    ' after ',$20
msg_channels:
        dc.w    23
        dc.b    'Channel  Type/Filename',$0a,$00
msg_notopen:
        dc.w    9
        dc.b    'Not open',$0a,$00
msg_screen:
        dc.w    7
        dc.b    'Screen ',$20
msg_noident:
        dc.w    17
        dc.b    'No ident; length ',$20

; ----------------------------------------------------------------------------
; Font for NEW_FONT, 9 bytes for each character
; ----------------------------------------------------------------------------
font:
        dc.b    $20,$5f                     ; first code, number of codes - 1 (FIX 26: it was $60)
        dc.b    $00,$00,$00,$00,$00,$00,$00,$00,$00 ; ' '
        dc.b    $10,$10,$10,$10,$10,$00,$10,$00,$00 ; '!'
        dc.b    $28,$28,$00,$00,$00,$00,$00,$00,$00 ; '"'
        dc.b    $28,$7c,$28,$28,$28,$7c,$28,$00,$00 ; '#'
        dc.b    $10,$3c,$50,$38,$14,$78,$10,$00,$00 ; '$'
        dc.b    $64,$64,$08,$10,$20,$4c,$4c,$00,$00 ; '%'
        dc.b    $20,$50,$50,$20,$54,$48,$34,$00,$00 ; '&'
        dc.b    $10,$10,$20,$00,$00,$00,$00,$00,$00 ; '''
        dc.b    $08,$10,$10,$10,$10,$10,$08,$00,$00 ; '('
        dc.b    $20,$10,$10,$10,$10,$10,$20,$00,$00 ; ')'
        dc.b    $00,$28,$10,$7c,$10,$28,$00,$00,$00 ; '*'
        dc.b    $00,$10,$10,$7c,$10,$10,$00,$00,$00 ; '+'
        dc.b    $00,$00,$00,$00,$00,$10,$10,$20,$00 ; ','
        dc.b    $00,$00,$00,$7c,$00,$00,$00,$00,$00 ; '-'
        dc.b    $00,$00,$00,$00,$00,$30,$30,$00,$00 ; '.'
        dc.b    $04,$04,$08,$10,$20,$40,$40,$00,$00 ; '/'
        dc.b    $38,$44,$4c,$54,$64,$44,$38,$00,$00 ; '0'
        dc.b    $10,$30,$10,$10,$10,$10,$38,$00,$00 ; '1'
        dc.b    $38,$44,$44,$08,$10,$24,$7c,$00,$00 ; '2'
        dc.b    $38,$44,$04,$18,$04,$44,$38,$00,$00 ; '3'
        dc.b    $40,$48,$48,$7c,$08,$08,$1c,$00,$00 ; '4'
        dc.b    $7c,$44,$40,$78,$04,$44,$38,$00,$00 ; '5'
        dc.b    $38,$44,$40,$78,$44,$44,$38,$00,$00 ; '6'
        dc.b    $7c,$44,$08,$10,$10,$10,$10,$00,$00 ; '7'
        dc.b    $38,$44,$44,$38,$44,$44,$38,$00,$00 ; '8'
        dc.b    $38,$44,$44,$3c,$04,$44,$38,$00,$00 ; '9'
        dc.b    $00,$00,$10,$00,$00,$10,$00,$00,$00 ; ':'
        dc.b    $00,$00,$10,$00,$00,$10,$10,$20,$00 ; ';'
        dc.b    $00,$08,$10,$20,$10,$08,$00,$00,$00 ; '<'
        dc.b    $00,$00,$7c,$00,$7c,$00,$00,$00,$00 ; '='
        dc.b    $00,$20,$10,$08,$10,$20,$00,$00,$00 ; '>'
        dc.b    $38,$44,$08,$10,$10,$00,$10,$00,$00 ; '?'
        dc.b    $38,$44,$4c,$54,$54,$5c,$40,$3c,$00 ; '@'
        dc.b    $10,$28,$28,$38,$28,$28,$6c,$00,$00 ; 'A'
        dc.b    $78,$24,$24,$38,$24,$24,$78,$00,$00 ; 'B'
        dc.b    $38,$44,$40,$40,$40,$44,$38,$00,$00 ; 'C'
        dc.b    $78,$24,$24,$24,$24,$24,$78,$00,$00 ; 'D'
        dc.b    $7c,$24,$20,$38,$20,$24,$7c,$00,$00 ; 'E'
        dc.b    $7c,$24,$20,$38,$20,$20,$70,$00,$00 ; 'F'
        dc.b    $38,$44,$40,$4c,$44,$44,$38,$00,$00 ; 'G'
        dc.b    $6c,$28,$28,$38,$28,$28,$6c,$00,$00 ; 'H'
        dc.b    $38,$10,$10,$10,$10,$10,$38,$00,$00 ; 'I'
        dc.b    $1c,$08,$08,$08,$08,$48,$30,$00,$00 ; 'J'
        dc.b    $64,$28,$28,$30,$28,$28,$64,$00,$00 ; 'K'
        dc.b    $60,$20,$20,$20,$20,$24,$7c,$00,$00 ; 'L'
        dc.b    $44,$6c,$54,$54,$44,$44,$44,$00,$00 ; 'M'
        dc.b    $44,$64,$54,$54,$54,$4c,$44,$00,$00 ; 'N'
        dc.b    $38,$44,$44,$44,$44,$44,$38,$00,$00 ; 'O'
        dc.b    $78,$24,$24,$38,$20,$20,$70,$00,$00 ; 'P'
        dc.b    $38,$44,$44,$44,$54,$48,$34,$00,$00 ; 'Q'
        dc.b    $78,$24,$24,$38,$30,$28,$64,$00,$00 ; 'R'
        dc.b    $38,$44,$40,$38,$04,$44,$38,$00,$00 ; 'S'
        dc.b    $7c,$54,$10,$10,$10,$10,$38,$00,$00 ; 'T'
        dc.b    $44,$44,$44,$44,$44,$44,$38,$00,$00 ; 'U'
        dc.b    $44,$44,$44,$44,$44,$28,$10,$00,$00 ; 'V'
        dc.b    $44,$44,$44,$44,$54,$54,$28,$00,$00 ; 'W'
        dc.b    $44,$44,$28,$10,$28,$44,$44,$00,$00 ; 'X'
        dc.b    $44,$44,$44,$28,$10,$10,$38,$00,$00 ; 'Y'
        dc.b    $7c,$44,$08,$10,$20,$44,$7c,$00,$00 ; 'Z'
        dc.b    $18,$10,$10,$10,$10,$10,$18,$00,$00 ; '['
        dc.b    $40,$40,$20,$10,$08,$04,$04,$00,$00 ; '\'
        dc.b    $30,$10,$10,$10,$10,$10,$30,$00,$00 ; ']'
        dc.b    $10,$38,$54,$10,$10,$10,$10,$00,$00 ; '^'
        dc.b    $00,$00,$00,$00,$00,$00,$00,$7c,$00 ; '_'
        dc.b    $18,$24,$20,$70,$20,$24,$7c,$00,$00 ; '`'
        dc.b    $00,$00,$30,$08,$38,$48,$3c,$00,$00 ; 'a'
        dc.b    $60,$20,$38,$24,$24,$24,$38,$00,$00 ; 'b'
        dc.b    $00,$00,$18,$20,$20,$20,$18,$00,$00 ; 'c'
        dc.b    $0c,$08,$38,$48,$48,$48,$38,$00,$00 ; 'd'
        dc.b    $00,$00,$18,$24,$3c,$20,$18,$00,$00 ; 'e'
        dc.b    $0c,$10,$10,$38,$10,$10,$10,$00,$00 ; 'f'
        dc.b    $00,$00,$1c,$24,$24,$24,$1c,$04,$38 ; 'g'
        dc.b    $60,$20,$38,$24,$24,$24,$24,$00,$00 ; 'h'
        dc.b    $10,$00,$30,$10,$10,$10,$38,$00,$00 ; 'i'
        dc.b    $10,$00,$10,$10,$10,$10,$10,$10,$20 ; 'j'
        dc.b    $60,$20,$24,$28,$30,$28,$24,$00,$00 ; 'k'
        dc.b    $30,$10,$10,$10,$10,$10,$38,$00,$00 ; 'l'
        dc.b    $00,$00,$78,$54,$54,$54,$54,$00,$00 ; 'm'
        dc.b    $00,$00,$38,$24,$24,$24,$24,$00,$00 ; 'n'
        dc.b    $00,$00,$18,$24,$24,$24,$18,$00,$00 ; 'o'
        dc.b    $00,$00,$78,$24,$24,$24,$38,$20,$60 ; 'p'
        dc.b    $00,$00,$38,$48,$48,$48,$38,$08,$0c ; 'q'
        dc.b    $00,$00,$2c,$30,$20,$20,$20,$00,$00 ; 'r'
        dc.b    $00,$00,$1c,$20,$18,$04,$38,$00,$00 ; 's'
        dc.b    $10,$10,$38,$10,$10,$10,$0c,$00,$00 ; 't'
        dc.b    $00,$00,$24,$24,$24,$24,$1c,$00,$00 ; 'u'
        dc.b    $00,$00,$44,$44,$28,$28,$10,$00,$00 ; 'v'
        dc.b    $00,$00,$44,$54,$54,$54,$28,$00,$00 ; 'w'
        dc.b    $00,$00,$44,$28,$10,$28,$44,$00,$00 ; 'x'
        dc.b    $00,$00,$44,$44,$28,$28,$10,$10,$20 ; 'y'
        dc.b    $00,$00,$7c,$08,$10,$20,$7c,$00,$00 ; 'z'
        dc.b    $08,$10,$10,$20,$10,$10,$08,$00,$00 ; '{'
        dc.b    $10,$10,$10,$10,$10,$10,$10,$00,$00 ; '|'
        dc.b    $20,$10,$10,$08,$10,$10,$20,$00,$00 ; '}'
        dc.b    $00,$20,$54,$08,$00,$00,$00,$00,$00 ; '~'
        dc.b    $38,$44,$5c,$64,$64,$64,$5c,$44,$38 ; (c)

; ----------------------------------------------------------------------------
; The rest of the EPROM is empty
; ----------------------------------------------------------------------------
rom_end:
        dcb.b   ROMSIZE-(*-rom_start),$ff   ; pad the EPROM image
