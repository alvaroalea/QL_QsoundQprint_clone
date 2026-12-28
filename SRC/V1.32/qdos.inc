;=============================================================================
; qdos.inc - QDOS/SMSQ definitions used by the QSound ROMs (SMSQ/E names)
;=============================================================================

; ---- Error codes -----------------------------------------------------------
ERR_NC          equ     -1              ; not complete
ERR_OM          equ     -3              ; out of memory
ERR_OR          equ     -4              ; out of range
ERR_NO          equ     -6              ; channel not open
ERR_NF          equ     -7              ; not found
ERR_IU          equ     -9              ; in use
ERR_BN          equ     -12             ; bad name
ERR_BP          equ     -15             ; bad parameter
ERR_NI          equ     -19             ; not implemented

; ---- TRAP #1: system management --------------------------------------------
SMS_INFO        equ     $00             ; system information
SMS_CRJB        equ     $01             ; create job
SMS_INJB        equ     $02             ; job information
SMS_FRJB        equ     $05             ; force remove job
SMS_ACJB        equ     $0a             ; activate job
SMS_SPJB        equ     $0b             ; set job priority
SMS_DMOD        equ     $10             ; display mode
SMS_ACHP        equ     $18             ; allocate common heap
SMS_RCHP        equ     $19             ; release common heap
SMS_LPOL        equ     $1c             ; link polling task
SMS_LIOD        equ     $20             ; link I/O device driver

; ---- TRAP #2: channels -----------------------------------------------------
IOA_OPEN        equ     $01             ; open channel
IOA_CLOS        equ     $02             ; close channel

; ---- TRAP #3: input/output (TRAP #4 makes the next one relative to A6) -----
IOB_FMUL        equ     $03             ; fetch multiple bytes
IOB_SBYT        equ     $05             ; send byte
IOB_SMUL        equ     $07             ; send multiple bytes
IOW_DEFB        equ     $0c             ; define border
IOW_ECUR        equ     $0e             ; enable cursor
IOW_DCUR        equ     $0f             ; disable cursor
IOW_SCUR        equ     $10             ; set cursor position (characters)
IOW_SCOL        equ     $11             ; set column
IOW_NEWL        equ     $12             ; new line
IOW_PCOL        equ     $13             ; previous column
IOW_NCOL        equ     $14             ; next column
IOW_PROW        equ     $15             ; previous row
IOW_NROW        equ     $16             ; next row
IOW_CLRA        equ     $20             ; clear all the window
IOW_CLRR        equ     $24             ; clear to the right of the cursor
IOW_FONT        equ     $25             ; set fonts
IOW_SSIZ        equ     $2d             ; set character size
IOF_POSA        equ     $42             ; set absolute file position
IOF_POSR        equ     $43             ; set relative file position

; ---- Vectored utilities ----------------------------------------------------
MEM_ACHP        equ     $c0             ; allocate common heap (supervisor)
MEM_RCHP        equ     $c2             ; release common heap (supervisor)
OPW_SCR         equ     $c8             ; open a SCR_ window
UT_WINT         equ     $ce             ; write an integer
UT_WTEXT        equ     $d0             ; write a text
IOQ_SETQ        equ     $dc             ; set up a queue
IOQ_TEST        equ     $de             ; test a queue
IOQ_PBYT        equ     $e0             ; put a byte in a queue
IOQ_GBYT        equ     $e2             ; get a byte from a queue
IOU_SSIO        equ     $ea             ; simple serial I/O
SB_INIPR        equ     $110            ; link BASIC procedures and functions
SB_GTINT        equ     $112            ; get integer parameters
SB_GTFP         equ     $114            ; get floating point parameters
SB_GTSTR        equ     $116            ; get string parameters
QA_RESRI        equ     $11a            ; reserve arithmetic stack
QA_OP           equ     $11c            ; one arithmetic operation
QA_MOP          equ     $11e            ; several arithmetic operations
IOU_DNAM        equ     $122            ; decode a device name

; ---- Operations of QA_OP and QA_MOP ----------------------------------------
QA_END          equ     $00             ; end of a list of operations
QA_NINT         equ     $02             ; nearest integer
QA_INT          equ     $04             ; integer part
QA_FLOAT        equ     $08             ; integer to floating point
QA_SUB          equ     $0c             ; subtract
QA_DIV          equ     $10             ; divide
QA_ABS          equ     $12             ; absolute value
QA_DUP          equ     $16             ; duplicate

; ---- System variables (offsets) --------------------------------------------
SYS_VARS        equ     $28000
SV_NETNR        equ     $37             ; network station number
SV_DDLST        equ     $48             ; list of directory drivers
SV_KEYQ         equ     $4c             ; current keyboard queue
SV_JBBAS        equ     $68             ; job table, start
SV_JBTOP        equ     $6c             ; job table, end
SV_CHMAX        equ     $72             ; highest channel number in use
SV_CHBAS        equ     $78             ; channel table, start
SV_CAPS         equ     $88             ; caps lock
SV_ARDEL        equ     $8c             ; auto-repeat delay
SV_ARFRQ        equ     $8e             ; auto-repeat frequency
SV_FSTAT        equ     $aa             ; cursor flash counter
SV_DATAD        equ     $b0             ; default data directory
SV_AYBAS        equ     $160            ; QSound: work area address
SV_AYJMP        equ     $164            ; QSound: machine code entry point

; ---- SuperBASIC variables, relative to A6 ----------------------------------
BV_NTBAS        equ     $18             ; name table, start
BV_NTP          equ     $1c             ; name table, end
BV_NLBAS        equ     $20             ; name list, start
BV_CHBAS        equ     $30             ; channel table, start
BV_CHP          equ     $34             ; channel table, end
BV_RIP          equ     $58             ; arithmetic stack pointer
BV_BRK          equ     $8f             ; break flag
CH_LENCH        equ     $28             ; length of a BASIC channel entry

; ---- Channel definition blocks ---------------------------------------------
CH_OWNER        equ     $08             ; owner job
CH_TAG          equ     $10             ; tag
CH_JOBWT        equ     $14             ; job waiting for I/O
CH_LEN          equ     $18             ; length of the header
SD_XMIN         equ     $18             ; screen window: origin and size
SD_YMIN         equ     $1a
SD_XSIZE        equ     $1c
SD_YSIZE        equ     $1e
SD_SCRB         equ     $32             ; screen base address
SD_KEYQ         equ     $68             ; keyboard queue
FS_FNAME        equ     $32             ; file name

; ---- Job header ------------------------------------------------------------
JB_TAG          equ     $10             ; tag
JB_A7           equ     $5c             ; saved user stack pointer

ROM_VERSION     equ     $bff6           ; version text inside the Sinclair ROMs (not in Minerva)

; ---- 6821 PIA, joins the PSG to the QL bus ---------------------------------
; Port A: data bus of the PSG. Port B:
;   bit 0 BC1, bit 2 BDIR, bit 3 printer STROBE, bit 4 printer BUSY (input)
;   $0F latch the register number, $0E write data, $0A idle
PIA_DRA         equ     0               ; data/direction register A
PIA_CRA         equ     1               ; control register A
PIA_DRB         equ     2               ; data/direction register B
PIA_CRB         equ     3               ; control register B

; ---- The card --------------------------------------------------------------
ROM_BASE        equ     $c0000          ; usual place (only for the listing)
ROMSIZE         equ     $2000           ; 8K EPROM...
PIA_OFFSET      equ     $2000           ; ...followed by the PIA
