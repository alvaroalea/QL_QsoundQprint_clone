# QSOUND device for the ROMs V1.31 and V1.32, to load with LRESPR
#
#   make           assemble qsounddev_bin
#   make install   and replace it in the disk image, the other files are not changed
#                  (it needs qltools)

VASM  ?= vasmm68k_mot
QLTOOLS ?= qltools
IMG    = ../../qsound132.img
FLAGS  = -quiet -m68000 -no-opt -Fbin

qsounddev_bin: qsounddev.asm qsdrv.asm
	$(VASM) $(FLAGS) -o $@ qsounddev.asm

# done in a copy, so the image is not damaged if something fails
install: qsounddev_bin
	cp $(IMG) $(IMG).tmp
	-$(QLTOOLS) $(IMG).tmp -r qsounddev_bin
	$(QLTOOLS) $(IMG).tmp -W qsounddev_bin
	$(QLTOOLS) $(IMG).tmp -n qsounddev_bin | cmp - qsounddev_bin
	mv $(IMG).tmp $(IMG)

clean:
	rm -f qsounddev_bin

.PHONY: install clean
