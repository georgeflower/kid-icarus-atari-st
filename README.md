# Kid Icarus for the Atari ST

A native Atari ST port of Kid Icarus (NES), written by hand in 68000 assembly for a stock 520 STFM
(512 KB). It runs at 60 Hz, the speed of the original. Made with AI help (Claude).

You need your own ROM: put it in `ext/KidIcarus.nes`. Nothing from the ROM is in this repository.

## Status

Set-up: the build, the disk image, a start-up check, and the tools to study the NES game. What is left is
in [PLAN.md](PLAN.md).

## Build (Linux, or Windows through WSL)

```
sudo apt install binutils-m68k-linux-gnu cc65 python3 python3-pil
pip install py65
make -C atari_st          # atari_st/build/ICARUS.PRG
make -C atari_st disk     # atari_st/build/ICARUS.ST, a 720 KB disk for a Gotek or Hatari
```

## Study the NES game

```
python3 tools/nesrun.py ext/KidIcarus.nes --input tools/scripts/to_1_1.txt --cdl build/icarus.cdl
python3 tools/nesrun.py ext/KidIcarus.nes --input tools/scripts/area_4.txt --cdl build/cdl/area_4.cdl
python3 tools/disasm.py ext/KidIcarus.nes --cdl build/icarus.cdl build/cdl/*.cdl --check
```

The first two runs play the game headless and log which bytes run as code; pictures go to `build/shots`.
The last writes the disassembly to `build/disasm` and checks that it rebuilds the ROM byte for byte.
