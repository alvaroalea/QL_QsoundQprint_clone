;=============================================================================
; QSound/QPrint V1.32 (V1.31 with its bugs fixed) - Sinclair QL sound and printer interface ROM
; qsound.asm - main file
;=============================================================================
;
; Build with vasm (Motorola syntax), see the Makefile:
;     vasmm68k_mot -m68000 -no-opt -Fbin -o qsound.rom qsound.asm
;
; Every change from V1.31 is marked with "FIX n", see the list in BUGS.md.
;
; The code is position independent.  The card is usually seen at $C0000, but
; any 16K slot is valid; the PIA is always 8K above the start of the ROM.

        include 'qdos.inc'
        include 'vars.inc'

        org     ROM_BASE

pia     equ     ROM_BASE+PIA_OFFSET

        include 'init.asm'                  ; ROM header and initialisation
        include 'lowlevel.asm'              ; Printer byte output, PSG register access and machine code API
        include 'pardev.asm'                ; PAR device driver and polling task
        include 'exchg.asm'                 ; EXCHG command: search and replace in a file
        include 'charset.asm'               ; Printer character tables
        include 'basmisc.asm'               ; PSG registers, noises, PAR_USE and system functions for BASIC
        include 'window.asm'                ; Cursor and window commands for BASIC
        include 'music.asm'                 ; PLAY and the interrupt driven sound lists
        include 'control.asm'               ; CONTROL command: show the job that reads the keyboard
        include 'sound.asm'                 ; SOUND command
        include 'toolkit.asm'               ; Other BASIC commands and functions
        include 'data.asm'                  ; BASIC keywords, tables, texts and font

        end
