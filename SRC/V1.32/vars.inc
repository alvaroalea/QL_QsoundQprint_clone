;=============================================================================
; vars.inc - driver work area (common heap, its address is in SV_AYBAS)
;=============================================================================

AYBAS           equ     SYS_VARS+SV_AYBAS
AYJMP           equ     SYS_VARS+SV_AYJMP

AV_POLL         equ     $08             ; polling task: link, routine
AV_DRV          equ     $18             ; device driver: link...
AV_DRVIO        equ     $1c             ; ...I/O, open and close routines
AV_SERIO        equ     $28             ; IOU_SSIO vectors: test, fetch, send, RTS

AV_PQUEUE       equ     $70             ; L address of the printer buffer
AV_PQLEN        equ     $74             ; W its size in blocks, 0 = no buffer
AV_POPEN        equ     $76             ; B PAR channel open
AV_PDATA        equ     $77             ; B printer buffer not empty
AV_PCR          equ     $78             ; B option C: LF to CR
AV_PFF          equ     $79             ; B option F: FF when closing
AV_FLASH        equ     $7a             ; W cursor flash rate, in frames

AV_REGS         equ     $80             ; 16B copy of the PSG registers
AV_PARAM        equ     $90             ; option values from IOU_DNAM
AV_PARSTUB      equ     $b0             ; FIX 1: RAM copy of par_stub...
AV_PARNAME      equ     AV_PARSTUB+par_stub_name-par_stub ; ...and name in it

; Sound lists, one entry for each channel
AV_TQUEUE       equ     $100            ; 3L queue address, 0 = no list
AV_ACTIVE       equ     $10f            ; 3B $FF playing, 0 waiting
AV_TEMPO        equ     $112            ; 3B length of the notes
AV_DELAY        equ     $115            ; 3B frames to the next command
AV_OCTAVE       equ     $118            ; 3B current octave
AV_SHIFT        equ     $11b            ; 3B pending sharp/flat, +2 or -2
AV_CURQ         equ     $120            ; L queue PLAY is writing to
AV_DIGITS       equ     $130            ; 5B digits read by get_number
AV_SOUND        equ     $140            ; 3W SOUND: channel, period, volume

AV_LASTJOB      equ     $150            ; L CONTROL: job on display
AV_CTRLJOB      equ     $154            ; L CONTROL: ID of its own job

AV_XLATE        equ     $200            ; 256B printer character table
AV_SIZE         equ     $3e8

TQ_LEN          equ     $1000           ; length of the sound list queues

; Tone period = TONE_CLOCK / frequency.
; These are the values of V1.31. If the PSG runs at 750 kHz (E clock of the
; 68008) SOUND plays one octave low. For the real frequency use:
;   TONE_CLOCK = 46875 and TONE_FP = $08105b8d
TONE_CLOCK      equ     93750           ; PSG clock / 16, for 1.5 MHz
TONE_FP         equ     $08115b8d       ; the same in floating point (+$8000)
