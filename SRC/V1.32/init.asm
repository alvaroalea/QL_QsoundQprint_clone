;=============================================================================
; QSound/QPrint V1.32 (V1.31 with its bugs fixed) - Sinclair QL sound and printer interface ROM
; init.asm - ROM header and initialisation
;=============================================================================

rom_start:
        dc.l    $4afb0001                   ; expansion ROM flag
        dc.w    basic_table-rom_start       ; BASIC procedures and functions
        dc.w    rom_init-rom_start          ; initialisation routine
        dc.w    36                          ; sign-on message
        dc.b    'Jochen Merz   QSound  V1.32  ',$7f,' 1987',$0a

; ----------------------------------------------------------------------------
; rom_init - called by QDOS while it scans the expansion ROMs.
;
; Sets up the PIA, allocates the driver work area, silences the PSG, links
; the PAR device and the 50/60 Hz polling task and publishes the machine code
; entry point in SV_AYJMP.  Ends with a gong to tell the user it is alive.
;
; Entry: A0/A3 must be preserved for the ROM scanner.
; ----------------------------------------------------------------------------
rom_init:
        movem.l a0/a3,-(a7)
        lea     pia(pc),a5                  ; A5 = 6821 PIA, 8K above the ROM
        clr.b   PIA_CRA(a5)                 ; CRA=0: select direction register A
        move.b  #$ff,PIA_DRA(a5)            ; port A = outputs (PSG data bus)
        move.b  #4,PIA_CRA(a5)              ; CRA bit 2: back to the data register
        clr.b   PIA_CRB(a5)                 ; same for port B
        move.b  #$f,PIA_DRB(a5)             ; bits 0-3 outputs, bit 4 (BUSY) input
        move.b  #4,PIA_CRB(a5)
        move.b  #$a,PIA_DRB(a5)             ; idle bus: BC1=0, BDIR=0, strobe high
        move.l  #AV_SIZE,d1                 ; work area (1000 bytes, zeroed by QDOS)
        moveq   #-1,d2                      ; owned by the calling job (BASIC here)
        moveq   #SMS_ACHP,d0
        trap    #1
        tst.w   d0
        bne.w   init_exit                   ; no memory: give up silently
        move.l  a0,AYBAS.l                  ; publish the work area address
        lea     snd_quiet(pc),a1            ; silence the PSG
        bsr.w   ay_wrall
        lea     AV_DRVIO(a0),a3             ; build the device driver linkage block
        clr.l   AV_PQUEUE(a0)               ; no printer buffer
        clr.l   AV_PQLEN(a0)                ; no buffer size, PAR not open
        lea     par_io(pc),a1               ; I/O entry
        move.l  a1,(a3)+
        lea     par_open(pc),a1             ; open entry
        move.l  a1,(a3)+
        lea     par_close(pc),a1            ; close entry
        move.l  a1,(a3)+
        lea     err_bp(pc),a1               ; IOU_SSIO vectors: test pending input...
        move.l  a1,(a3)+                    ; ...is not possible on a printer
        move.l  a1,(a3)+                    ; ...neither is fetching a byte
        lea     par_send(pc),a1             ; ...send a byte
        move.l  a1,(a3)+
        move.w  #$4e75,(a3)+                ; RTS closing the IOU_SSIO vector list
        lea     par_stub(pc),a1             ; FIX 1: copy to RAM the code with the name
        lea     AV_PARSTUB(a0),a3
        moveq   #(par_stub_end-par_stub)/2-1,d0
init_stub:
        move.w  (a1)+,(a3)+
        dbf     d0,init_stub
        lea     par_opened(pc),a1
        move.l  a1,-(a3)                    ; address of its final JMP
        lea     AV_DRV(a0),a0
        moveq   #SMS_LIOD,d0
        trap    #1                          ; link the PAR device driver
        movea.l AYBAS.l,a0
        lea     poll(pc),a1
        move.l  a1,AV_POLL+4(a0)            ; address of the polling routine
        lea     AV_POLL(a0),a0
        moveq   #SMS_LPOL,d0
        trap    #1                          ; link it: called every frame interrupt
        lea     ay_entry(pc),a1
        move.l  a1,AYJMP.l                  ; publish the machine code entry point
        movea.l AYBAS.l,a1
        move.w  #$c,AV_FLASH(a1)            ; default cursor flash rate
        move.l  #$ffffffff,AV_LASTJOB(a1)   ; CONTROL: no job displayed yet
        clr.l   AV_CTRLJOB(a1)              ; CONTROL: job not running
        lea     snd_gong(pc),a1             ; start-up sound
        bsr.w   ay_wrall
        bsr.w   bas_english                 ; printer character table = identity
init_exit:
        movem.l (a7)+,a0/a3
        rts
