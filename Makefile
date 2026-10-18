base_asm = blockdef.asm bootsec.asm debug.asm draw.asm drawui.asm engine.asm enginemem.asm gameinput.asm globals.asm keyboard.asm randomizer.asm rng.asm stage2.asm

akotgm:	bootsec stage2 vgagfx
	fallocate -l16384 akotgm
	dd bs=512 if=bootsec of=akotgm count=1
	dd bs=512 if=stage2 of=akotgm seek=1
	dd bs=512 if=vgagfx of=akotgm seek=15

bootsec: bootsec.asm
	nasm bootsec.asm

stage2: $(base_asm) vgagfx_head.asm
	nasm stage2.asm --include vgagfx_head.asm

vgagfx: vgagfx.asm
	nasm vgagfx.asm

vgagfx.o: vgagfx.asm
	nasm -felf vgagfx.asm

vgagfx_head.asm: vgagfx.o
	objdump vgagfx.o -t | cut -w -f1,3,5 | awk '$$2 == ".text" {print "VGAGFX." $$3 " equ " "0x" $$1}' > vgagfx_head.asm
