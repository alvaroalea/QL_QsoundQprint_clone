# QSOUND device for the ROMs V1.31 and V1.32, to load with LRESPR
#
#   make           assemble qsounddev_bin

VASM  ?= vasmm68k_mot
FLAGS  = -quiet -m68000 -no-opt -Fbin

qsounddev_bin: qsounddev.asm qsdrv.asm
	$(VASM) $(FLAGS) -o $@ qsounddev.asm

clean:
	rm -f qsounddev_bin

.PHONY: clean
