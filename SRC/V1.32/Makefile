# QSound/QPrint V1.32
#
#   make           assemble qsound.rom
#   make install   and copy it to the ROM folder

VASM  ?= vasmm68k_mot
FLAGS  = -quiet -m68000 -no-opt -Fbin
DEST   = ../../ROM/Qsound_V1.32.rom

qsound.rom: $(wildcard *.asm *.inc)
	$(VASM) $(FLAGS) -o $@ qsound.asm

install: qsound.rom
	cp qsound.rom $(DEST)

clean:
	rm -f qsound.rom

.PHONY: install clean
