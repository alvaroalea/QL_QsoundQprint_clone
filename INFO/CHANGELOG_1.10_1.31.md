# Changes from V1.10 (1986) to V1.31 (1987)

Obtained by comparing the two disassemblies, [V1.10](../V1.10) and V1.31,
instruction by instruction. It is not an original document: the reasons given
for the changes are ours. "Tested" means seen in the sQLux emulator.

Of the 1338 instructions of V1.10, 1325 are the same in V1.31. The code and data
grow from 6232 to 7760 bytes, of 8192.

## New commands and functions

| Name | Function |
|---|---|
| `EXCHG file,old$,new$` | Replaces a text by another of the same length in a file, in a background job |
| `HOME [#n]` | Cursor to 0,0 and enabled |
| `CHANNELS [#n]` | Lists the BASIC channels |
| `SYSTEM [#n]` | Shows information about the system |
| `EXTRAS [#n]` | Lists the commands and functions in machine code |
| `RJOB_A` | Removes all the jobs |
| `REP_DELAY n` | Delay before the keys repeat |
| `REP_FREQ n` | Time between repetitions |
| `SGN(x)` | Sign of a number |
| `FRAC(x)` | Fractional part, without sign |

V1.10 has 36 names and V1.31 has 46. None was removed.

## Machine code interface

* **The calls work.** In V1.10 the entry point (`ay_entry`) does not read the
  offset of the function from its table: `movea.w (a5),a5` is missing. The jump
  goes out of the ROM and the QL hangs (tested with function 2).
* Function 9 (predefined noise) is accepted. In V1.10 it was in the table, but the
  highest number allowed was 8.
* New function 10 (sound). V1.10 only had the start of it, not used and
  not finished. In V1.31 it is complete, but wrong: it swaps channel and frequency.
* New function 11: change all the character table of the printer.

## Changes in what was there

* **`SOUND` sounds one octave lower** in the same card. V1.10 calculates the period
  as 46875 / frequency (PSG at 750 kHz) and V1.31 as 93750 / frequency (1.5 MHz).
  `SOUND 1,440,10` writes the period 106 in V1.10 and 213 in V1.31 (tested).
  This card uses 750 kHz, so V1.10 is the right one here. `PLAY` did not change.
* **Printer buffers over 32K.** V1.10 rejects `PAR_64` and over, V1.31 has no limit
  (tested; the manual says 63 Kbytes). But those buffers do not work well, see FIX 4 in
  [BUGS.md](../V1.32/BUGS.md) of V1.32: the limit avoided that bug.
* `CONTROL` shows "Current Job:", "SuperBasic" and "Job#" instead of all in
  capital letters.
* The sign-on message changes from "ABC-Elektronik QSound V1.10 © 1986" to
  "Jochen Merz QSound V1.31 © 1987".

## Internal changes, without effect

* The `#n` parameter of the window commands is read from the address that QDOS
  returns, and not from `BV_RIP`. The result was the same in JS and Minerva.
* Three `lea 0,An` are now `suba.l An,An`, that is shorter.

## Not changed

The PIA and PSG access, the PAR device (except the limit above), the polling task, the
printer character tables, `PLAY` and its lists, the note table, the noises and
the font are identical.

So the bugs of V1.31 listed in [BUGS.md](../V1.32/BUGS.md) were already in V1.10,
except these:

| FIX | Why |
|---|---|
| 4 | New in V1.31, V1.10 has the limit of 63 blocks |
| 20 | Function 10 is new |
| 23, 25, 29 | `EXCHG`, `FRAC` and `SYSTEM` are new |

Those of the machine code calls (FIX 16, 19 and 28) are also in the code of V1.10,
but there the calls can not be reached.
