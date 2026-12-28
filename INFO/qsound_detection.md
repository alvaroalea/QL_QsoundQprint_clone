# QSound for the Sinclair QL: detection and ROM notes

Report date: 2026-11-16. Updated 2026-12-28 with the data of the full disassemblies in `SRC/`.

This report describes how to detect a QSound interface from software, and records what was found in these ROM versions:

- **v1.10**: `ROM/Qsound_V1.10.rom`, sources in `SRC/V1.10`. Almost the same as v1.31 (see `SRC/V1.31/CHANGELOG.md`), but its machine code functions can not be used, see section 8.
- **v1.31**: `ROM/Qsound_V1.31.rom`, sources in `SRC/V1.31`. The first edition of this report called it v1.32, after the old name of the partial listing `Qsound1.31.ASM`.
- **v1.32**: `ROM/Qsound_V1.32.rom`, sources in `SRC/V1.32`. A new version made in this project: v1.31 with its bugs fixed (see `SRC/V1.32/BUGS.md`).
- **v1.94**: `ROM/Qsound_V1.94.rom`, sources in `SRC/V1.94`.

For v1.3S and v1.40 only the header, the dispatcher and its table were checked. "v1.3x style" means all the versions from v1.10 to v1.40.

Conventions: `A6` is the QDOS system-variables base (`$28000`). `ROM+$xxx` means an offset inside the card's 8 KB ROM; the real address depends on where the card is mapped (e.g. `$C000`, `$10000`, `$14000` or `$C0000`).

---

## 1. Key idea

On installation the ROM stores one long word in the system variable **SV.AYJMP = A6+$164 = `$28164`**. What that long word holds depends on the ROM version:

| ROM version | Content of `$28164` | Where it points | How to get the ROM base |
|---|---|---|---|
| **1.10, 1.31, 1.3S, 1.40** (`ROM+$1DA`) and **1.32** (`ROM+$22C`) | Direct entry address of the driver's dispatcher | Into the ROM (outside RAM) | `x AND mask` |
| **1.94** | Pointer to a 146-byte RAM block allocated with `SMS.ACHP` | RAM (between 128 KB and RAMTOP) | `(x)` must be `$4EF9` (JMP abs.L); then `((x)+2) AND mask`. The JMP target is `ROM+$1C4` |

"In RAM" means the value lies between 128 KB (`$20000`, start of QL RAM) and RAMTOP. "In ROM" means below 128 KB or above RAMTOP.

The ROM base is obtained with a 16 KB alignment mask, `$FFFFC000`. Do not subtract a fixed offset instead: the dispatcher is not in the same place in v1.32. See note 1 in section 3.

---

## 2. Detection pseudocode

```
x = long at SV.AYJMP            ; A6 + $164

if x is in RAM:                 ; 128 KB <= x < RAMTOP
    if word at (x) == $4EF9:    ; JMP abs.L  (v1.94 style)
        BASE = (long at (x)+2) AND mask
    else:
        abort the quick detection        ; fall through to the scan below
else:                           ; v1.3x style, x points straight into the ROM
    BASE = x AND mask

if BASE != 0:
    search for the string "QSound" at BASE   -> confirms the base
else:
    scan 16 KB blocks, looking for the string "QSound" in each block:
        1) $10000
        2) $14000
        3) jump to RAMTOP, then continue in 16 KB steps
    stop when the scan reaches RAMTOP + 256 KB or the machine's physical
    address limit (1, 2, 4 or 8 MB), whichever comes first
    (no wrap-around)

if "QSound" found:  QSound present (BASE known)
else:               no QSound (card considered not installed)
```

Where the string lives: all the ROMs follow the standard QL expansion-ROM header.

| Offset | v1.31 | v1.32 | v1.94 |
|---|---|---|---|
| +0 | `$4AFB0001` | `$4AFB0001` | `$4AFB0001` |
| +4 | word `$1648`, offset of the BASIC keyword table | `$176A` | `$0000` (the init routine links the table itself) |
| +6 | word `$002E`, offset of the init routine | `$002E` | `$002E` |
| +8 | word `$0024` (36), length of the text | `$0024` | `$0024` |
| +10 | `Jochen Merz   QSound  V1.31  (c) 1987` | the same with `V1.32` | `QSound V1.94 (c) 2022 J.Merz/M.Kilgus` |
| Offset of `QSound` | `$18` | `$18` | `$0A` |

`(c)` is the QL character `$7F`, and the text ends with a line feed. In the other versions the text changes, but `QSound` is always between `$0A` and `$19`.

So the signature `$4AFB0001` at `BASE`, plus the text `QSound` within the first `$30` bytes, is a reliable confirmation for all the versions.

---

## 3. Notes

1. **Alignment mask.** The ROM is 8 KB, but the card occupies a 16 KB slot: the second 8 KB holds the PIA (`ROM+$2000`) and never contains ROM. The base is therefore aligned to 16 KB, so `mask = $FFFFC000`.
2. **Value 0.** If no card is installed, `$28164` is normally 0. Then `BASE = 0` and the code falls through to the memory scan.
3. **Fallback scan.** Blocks are 16 KB. The scan visits `$10000`, then `$14000`, then jumps to RAMTOP and continues in 16 KB steps until it reaches RAMTOP + 256 KB or the physical address limit (1, 2, 4 or 8 MB), whichever comes first. There is no wrap-around: if nothing is found, the card is considered not installed.
4. **Card at `$C000`.** The card can also sit at `$C000` (the QL ROM slot). There the QL always initialises it at boot, so `SV.AYJMP` is already set and no scan is needed or done for that address.
5. **Do not probe by calling functions.** Function 11 behaves differently in v1.3x and v1.94 (see section 7). In v1.31 and v1.32 it overwrites a 256-byte table from `(A1)`.

---

## 4. Hardware used by the ROMs

- The 6821 PIA is at **`ROM+$2000`**: all of them build the address with a PC-relative `LEA`, so they run at any base.
- PIA initialisation is identical in the three ROMs: CRA=0, DDRA=$FF, CRA=4, CRB=0, DDRB=$0F, CRB=4, port B=$0A.
- Port A (offset 0) is the PSG data/address bus. Port B (offset 2) drives the control lines: `$0F` latches the register address, `$0E` writes data, `$0A` is inactive.
- Register write sequence (D2 = register, D1 = data):
  1. port A = register, port B = `$0F`, port B = `$0A`
  2. port A = data, port B = `$0E`, port B = `$0A`
- The registers are never read from the PSG: the driver returns its own copy.
- v1.32 disables the interrupts during a register write, as the polling task uses the same PIA. v1.31 and v1.94 do not.
- v1.31 and v1.32 also provide a `PAR` printer device (QPrint side of the card) with its own queue.

---

## 5. ROM v1.31 and v1.32 (`SRC/V1.31`, `SRC/V1.32`)

Offsets are for v1.31, with those of v1.32 in brackets if they are different.

### Installation (`rom_init`, `ROM+$2E`)

1. Initialise the PIA.
2. `SMS.ACHP` for `$3E8` (1000) bytes. The block address goes to **`SV.AYBAS` = `$28160`**.
3. Write the "quiet" table (`ROM+$1810` [`$1932`]) to the 14 PSG registers.
4. Build the device-driver vector table at block+`$1C` and link it with `SMS.LIOD`. v1.32 also copies the code that decodes the `PAR` name to block+`$B0`.
5. Link the poll routine (`poll`, `ROM+$368` [`$41E`]) with `SMS.LPOL` (block+8, routine pointer at +`$0C`).
6. **`LEA ay_entry(PC),A1` followed by `MOVE.L A1,SV.AYJMP`**: the address of the dispatcher is stored directly, `ROM+$1DA` [`$22C`].
7. Initialise variables (`$7A(block)=$000C`, `$150(block)=-1`, `$154(block)=0`), play the "gong" sound, and load the English character table (256 bytes at block+`$200`).

The BASIC keywords are linked by QDOS from the table in the ROM header.

### Block layout (main fields, the rest is in `vars.inc`)

| Offset | Use |
|---|---|
| `$70` / `$74` | Address and size of the PAR output queue (size in bytes - 1 in v1.31, in 512-byte blocks in v1.32; 0 = no queue) |
| `$7A` | Cursor flash rate |
| `$80` | Copy of the PSG registers |
| `$B0` | v1.31: PAR channel block. v1.32: code and name of the PAR device |
| `$100` | Addresses of the 3 sound lists, 0 = none |
| `$10F` | 3 bytes, `$FF` if the list is playing |
| `$200` | 256-byte translation table (English, German, French, Spanish, Italian variants) |

### Dispatcher (`ay_entry`, `ROM+$1DA` [`$22C`])

- `D0` is the function number. If `D0 > 11` it returns `D0 = -1`.
- The 12 entries are word offsets from the ROM start, taken from `api_table` (`ROM+$1856` [`$1978`]).
- It then does `JMP` to ROM + offset. `A5` is destroyed.

v1.10 has the dispatcher at the same place, but only functions 0 to 8.

---

## 6. ROM v1.94 (`SRC/V1.94`)

### Installation (`ROM+$2E`)

1. Initialise the PIA (`LEA $2000(PC),A5`).
2. `ROM+$E4`: call vector `$110` (`SB.INIPR`, also known as `BP.INIT`) with the BASIC table at `ROM+$C46`. This registers the keywords BELL, EXPLODE, SHOOT, POKE_AY, LIST_AY, PLAY, HOLD, RELEASE, ENVELOPE and SOUND_AY, and the functions PEEK_AY, PLAYING, AY_CHIPS and AY_TYPE.
3. `ROM+$F8`: main driver install.
   - `SMS.INFO` gives A4 = `$28000`.
   - `SMS.ACHP` for `$92` bytes gives the block address in A0.
   - **`MOVE.L A0,$164(A4)`** stores the block address at `$28164`. This is the only write to `$164` in the ROM.
   - Block+0 = `$4EF9`, block+2 = `ROM+$1C4` (`LEA $1C4(PC),A1`). So the block starts with `JMP ROM+$1C4`.
   - `ROM+$66` initialises variables: block+6 = 1 (number of chips), block+7 = 3 (sound lists), block+`$8A` = `$16E360` (PSG clock, 1500000 Hz), and the settings at +`$8E` to +`$90`.
   - `ROM+$22E` runs the reset function (clears queues, writes the default table at `ROM+$CD8` to the chip).
   - The poll routine `ROM+$2B8` is linked with `SMS.LPOL` (block+8, pointer at +`$0C`).
4. `ROM+$ED4`: allocate a second block of `$60` bytes with the device-driver vector table at +`$1C`. It copies the pointer from `$28164` to +`$48`, calls function 11 through it, stores the chip count it returns, links a second poll routine (`ROM+$10D4`) and registers the driver with `SMS.LIOD`.

This is the `QSOUND` device. Its presence alone does not mean that the ROM is v1.94: `qsounddev_bin` (`SRC/qsounddev`) and `ayplay132_exe` (`SRC/ayplay`) install an equivalent one with v1.31 and v1.32.

### What `$28164` holds

```
($28164).L = A         ; address of the RAM block
A+0 : $4EF9            ; JMP abs.L
A+2 : ROM+$01C4        ; absolute address of the dispatcher
```

ROM base = `((A)+2) - $1C4`, or the same value after the alignment mask.

### Dispatcher (`ROM+$1C4`)

- `D0` is the function number. If `D0 > 15` it returns `D0 = -1`.
- The table of 16 word offsets is at `ROM+$D1E`, **relative to `ROM+$E4`** (not to the ROM start).
- Before jumping, `ROM+$1EA` runs `SMS.INFO` and reloads A3 with the block pointer from `$164`.

---

## 7. Functions

Offsets from the ROM start.

| D0 | v1.31 | v1.32 | v1.94 | Function |
|---|---|---|---|---|
| 0 | `$01FA` | `$024C` | `$022E` | Reset / silence. v1.31 does not clear the sound lists |
| 1 | `$0168` | `$0188` | `$0162` | Write one register (D2 = register, D1 = data) |
| 2 | `$01B8` | `$0208` | `$0198` | Read one register (D2 = register) into D1 |
| 3 | `$0200` | `$0288` | `$0252` | Write the 14 registers from the table at (A1) |
| 4 | `$0214` | `$029C` | `$0280` | Read the 14 registers into the table at (A1) |
| 5 | `$0946` | `$0A50` | `$038A` | PLAY: D1 = channel (1-3), A0 = string (length word and text) |
| 6 | `$0CE6` | `$0E42` | `$06D6` | PLAYING: D1 = channel; returns D1 = 1 playing, 0 waiting |
| 7 | `$0D2E` | `$0E98` | `$071E` | HOLD: D1 = channel, 0 = all |
| 8 | `$0C76` | `$0DC8` | `$066E` | RELEASE: D1 = channel, 0 = all. **Read the warning in section 8** |
| 9 | `$0226` | `$02AE` | `$02A0` | Preset sound: D1 = 0 explosion, 1 shot, 2 bell |
| 10 | `$10CC` | `$1250` | `$0986` | SOUND: D1 = channel, D2 = frequency, D3 = volume. Only right in v1.32 |
| 11 | `$0696` | `$0796` | `$0BDA` | **Different**: v1.31 and v1.32 copy 256 bytes from (A1) to the translation table. v1.94 returns `D1 = $332E3033` ("3.03") and `D2` = number of chips |
| 12 | - | - | `$0BE8` | Setting at block+`$8E` (the value of `AY_TYPE`) |
| 13 | - | - | `$0C00` | PSG clock, in Hz |
| 14 | - | - | `$0C16` | Setting at block+`$8F` |
| 15 | - | - | `$0C2E` | Setting at block+`$90` |

- Functions 12-15 read the value into D1 if D1 is negative, and set it if not. In this ROM they are fixed: setting them always gives the default value.
- Register numbers above `$0D` return an error in functions 1 and 2, in the three versions.
- In v1.94, `D2` for functions 1 and 2 carries the chip number in the high nibble and the register in the low nibble. Functions 3, 4 and 9 take the chip number in `D2.B`. The chip number must be lower than the chip count at block+6. This card has one chip, so set `D2 = 0` for functions 3, 4 and 9.
- Clear the high part of `D1` for the channel: v1.31, and v1.94 in some functions, use all the word.
- Function 10: v1.31 swaps channel and frequency, and v1.94 takes channel 1 as the second one (3 writes to wrong registers).

---

## 8. Calling the driver (all versions)

The same sequence works for all of them, except v1.10:

```
        MOVEA.L $28164,A2     ; not A0, see below
        MOVEQ   #function,D0
        JSR     (A2)          ; D0 = 0 on success, negative on error
```

In v1.3x `A2` is the dispatcher itself. In v1.94 it is the RAM block, whose first instruction jumps to the dispatcher.

**Do not call v1.10.** Its dispatcher has a bug: it does not read the offset from its table and jumps out of the ROM, so any function from 0 to 8 hangs the QL. `$28164` is still valid to find the ROM. To identify it, look for `V1.10` in the text of the header.

Do not use `A0` for the address, as the first edition of this report did:

- Function 5 needs `A0` for the string.
- **Function 8 of v1.94 has a bug**: it does not load the address of its flags, it uses the `A0` of the caller. With `A0` = block address it overwrites the `$4EF9` at the start of the block, and the next call executes garbage. For v1.94 set `A0` = block + `$50` before calling function 8. The other versions ignore `A0`.
