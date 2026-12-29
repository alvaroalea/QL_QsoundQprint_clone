# qsounddev_bin

The `QSOUND` device of the ROM V1.94, for the ROMs V1.31 and V1.32. With it,
programs that need that device work with them, for example the original
`ayplay_exe` (see [ayplay](../ayplay/README.md)).

    make           assemble qsounddev_bin
    make install   and replace it in ../../qsound132.img

It only needs vasm (`vasmm68k_mot`) and the files of this folder, and qltools
for `make install`.

On the QL, once, for example in the boot file:

    LRESPR flp1_qsounddev_bin

Without Toolkit II:

    a=RESPR(1024): LBYTES flp1_qsounddev_bin,a: CALL a

When it is installed it prints `Qsound Device Driver 0.1` in the channel #0.

It does nothing if there is already a `QSOUND` (V1.94, or loaded before) and
gives "not found" without a QSound ROM. It stays until the QL is reset.

| File | Contents |
|---|---|
| `qsounddev.asm` | Entry point for `LRESPR` |
| `qsdrv.asm` | The device driver. `ayplay132_exe` includes it too |

## The device

    QSOUND[chips][Ttype][Fclock/100][Pn][Vn][_frames]
    default: QSOUND1T0F17744P1V255_10

The program writes frames of 14 bytes, the registers 0 to 13 of the PSG, and one
is played at every frame interrupt (50 Hz). `_frames` is the length of the
buffer; when it is full the write waits. `IOF.POSR` (trap #3, D0 = $43) with
D1 = 0 returns in D1 the number of frames played.

T (chip type), F (clock), P (stereo) and V (volume) are accepted, but they do
nothing, as in V1.94: the card has no hardware to change them.

Differences with V1.94:

* One PSG and one channel. A second one gets the error "in use" (-9), and a chip
  number other than 1 "bad parameter" (-15).
* Register 13 is not written when its value is 255 ("no change"). V1.94 writes
  it and starts the envelope again at every frame.

Tested only in the sQLux emulator.
