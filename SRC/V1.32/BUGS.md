# QSound/QPrint V1.32

V1.32 is V1.31 with its bugs fixed. Commands, syntax, tables, sounds and the
machine code interface are the same. The numbers match the `FIX n` comments in
the sources.

"Tested" means that V1.31 and V1.32 were run in the sQLux emulator with the JS
and/or Minerva ROMs and the difference was seen (PSG writes, memory or
results). The others were found by reading the code. Nothing has been tested on
real hardware, and the emulator does not emulate a printer that accepts data.

## Printer

| FIX | Bug in V1.31 | Tested |
|---|---|---|
| 1 | `PAR_USE` writes the new name into the ROM, so it never changes. The name is now in RAM. | yes |
| 2 | `PAR_USE` converts to upper case with a mask that destroys digits (`lp1`). | yes |
| 3 | The printer buffer is allocated without the 16 bytes of the queue header: the end of a full buffer overwrites the next heap block. | size seen |
| 4 | Buffers over 32K fail, since `IO.QSET` takes the length as a signed word. | yes |
| 5 | The printer buffer and the sound lists belong to the job that made them. When it ends their memory is released, but the polling task goes on using it. They now belong to job 0. | yes |
| 6 | After releasing a buffer its pointer was kept, the size was set before knowing if there was memory, and the polling task tested it with the wrong width. After an "out of memory" the same block could be released twice. | yes (memory) |
| 7 | The channel block of PAR was not in the heap. In JS, if a job was removed with PAR open, PAR stayed "in use" until a reset. | yes |
| 8 | With the printer busy the driver returned `$0000FFFF` instead of "not complete". | no |

## Sound

| FIX | Bug in V1.31 | Tested |
|---|---|---|
| 9 | `PLAY` allocates the list without the 16 bytes of the queue header: a full list corrupts the heap. | yes |
| 10 | `PLAY` keeps an absolute address inside the BASIC area, that may move. | no |
| 11 | `PLAY` does not reject characters under 32 or over 127, it reads outside its table. | yes |
| 12 | `PLAY` reads numbers past the end of the string, and only 4 digits (`x12345` failed). | yes |
| 13 | If the list was full, half a command could be stored and the rest played as garbage. | no |
| 14 | `bc` (C flat) gives a wrong period. | yes |
| 15 | `HOLD` and `RELEASE` without parameters do nothing. | yes |
| 16 | Machine code calls use all of D1.W for the channel instead of D1.B, and `HOLD 257` is accepted as a channel. | yes |
| 17 | `LIST_AY` can turn the printer port of the PSG into an input. | yes |
| 18 | `POKE_AY` accepts registers 14 and 15 (the printer port). | yes |
| 19 | Machine code call 0 (reset) does not clear the sound lists. | no |
| 20 | Machine code call 10 (sound) swaps channel and frequency. It writes to wrong registers. | yes |
| 21 | `SOUND` silences the channel before stopping its list, and releases the list before forgetting it: the polling task may play or read it in between. New lists also inherited the delay and pending sharp/flat of the last one. | no |
| 28 | Machine code call 5 (play) destroys registers that the manual says are preserved. | yes |

## Others

| FIX | Bug in V1.31 | Tested |
|---|---|---|
| 22 | `CUR_FLASH 0` sets 11 frames; the normal value of QDOS is 12. | yes |
| 23 | `EXCHG`: errors in the name not checked, no length check for directory + name, file left open if the job can not be made, empty strings copy 64K, and `*` also matches CHR$(10) (any pair of symbols that differ in bit 5). Now only letters and accented characters ignore the case. | partly |
| 24 | `CONTROL`: random data space, last channel never checked, garbage if the job has no name. | runs |
| 25 | `FRAC` accepts several parameters. | yes |
| 26 | The font of `NEW_FONT` says that it has one character more than it has. | no |
| 27 | A write to the PSG could be interrupted by the polling task between the register number and the data. Same when changing the mixer. | no |
| 29 | `SYSTEM` prints garbage in Minerva: it reads the version at `$BFF6`, where only the Sinclair ROMs have it. Now it prints `1.98a1 - ROM Minerva`. In other systems without that text (not tested) it prints only the version. | yes |

## Visible changes

* Programs that relied on an error not being reported may now stop: `POKE_AY`
  14/15, `FRAC(a,b)`, `HOLD 257`, `PLAY` with characters over 127, `EXCHG` with
  empty strings.
* `HOLD` and `RELEASE` without parameters now act.
* `PLAY` gives "not complete" when fewer than 8 bytes are free in the list.

## Left as it was

* `SOUND` divides 93750 by the frequency. That is right for a PSG at 1.5 MHz,
  but the card uses the 750 kHz E clock, so it sounds one octave low. Changing
  it would change existing programs. See `TONE_CLOCK` in `vars.inc`.
* The manual writes sharps and flats after the note, the ROM wants them before.
* The manual gives `NEW_FONT` an address parameter that the ROM ignores.
* The manual says that call 4 reads 16 registers. It reads 14.
* `l` over 255 and `x` over 65535 are truncated without an error.
* If the buffer is full or the printer busy when closing PARF, the form feed is lost.
