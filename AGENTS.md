# AGENTS.md - briefing for any coding agent on this project

`CLAUDE.md` only points here. Read this before researching; add anything new and durable.

## 1. What this is

A native **Atari ST (520 STFM, 512 KB, 68000)** port of **Kid Icarus (NES, 1987)**, written by hand in
68000 assembly (GNU as syntax), with a Python pipeline that reads graphics, levels, tables and music from
**a ROM you supply** (`ext/KidIcarus.nes`, gitignored). It follows the author's other NES ports (Zelda 1:
<https://github.com/georgeflower/zelda1-atarist>, Punch-Out!!, Willow): same method, same tools, same rules.

The original game is the **reference for every behaviour**. When a number is needed (a speed, a timer,
damage, a table), read it from the disassembly rather than guessing.

## 2. Rules

- No pull requests: commit straight to `main` and push.
- The ROM, TOS images and anything made from the ROM (disassembly output, graphics, levels, tables, music)
  are **never committed**. What is committed: our tools, our 68000 code, our notes and labels.
- Disk images for play-testing are named `KID###.ST`, starting at `KID001.ST`, one up for each new image.
- Docs: short, plain wording; write "the author", never his name; the AI help is mentioned in one line only;
  no version numbers (he tags releases himself).
- Commits end with the `Co-Authored-By` line and no session link.
- **Hand port, not a translation.** The Gradius port showed that translating the 6502 code line by line gives
  10 to 15 pictures a second with stutter: the cost is in copying the NES's design (its RAM image, OAM,
  nametables), not in the instructions. Write the game for the ST from the disassembly, and check it against
  the NES state by state.
- **Budget first.** No blitter, no hardware scroll. At 60 Hz a frame is about 133,000 cycles. Estimate the
  cost of anything done every frame before writing it, and measure it afterwards.
- **The 16-bit branch limit wraps silently** in GNU as and ld. `atari_st/tools/check_reach.py` runs on every
  link; do not disable it.

## 3. The NES game

- ROM: Kid Icarus (USA, Europe) (Rev 1), iNES, **NTSC**. Mapper 1 (**MMC1**), 128 KB PRG (8 x 16 KB),
  **no CHR ROM: 8 KB of CHR RAM**, which the game fills from PRG. No battery. SHA-1 of the PRG:
  `85de67a28e01ef680f2ff6aae80e4315491ceee9`. Rev 1: tables made for Rev 0 can be off by a few bytes.
- MMC1 in PRG mode 3: banks 0-6 switch in at `$8000`, **bank 7 is fixed at `$C000`**. Registers are loaded
  by five serial writes; `$8000` control, `$A000`/`$C000` CHR, `$E000` PRG.
- Vectors: NMI `$C866`, RESET `$FF80`, IRQ `$FFCC`.
- **WRAM `$6000-$7FFF` is used although there is no battery** (the game comes from the Famicom Disk System,
  where that was RAM): at reset `$F0B9` is copied to `$6000-$60FF`; the three CONTINUE slots live there
  (`$6028` area and `$6029` stage of the slot used by CONTINUE, as far as found); and **`$7F00` holds a copy
  of the switched bank's row of JMPs**, so `JSR $7F21` calls the current bank's twelfth entry.
- **Banks 2-5 are code** and each starts with the same row of 22 JMPs (the same interface). Seen mapped
  in: bank 2 in Worlds 1 and 2, bank 3 in World 3 and the sky world, bank 5 in the fortresses, bank 4 on
  the "SACRED WORDS" (password) screen after a game over. Banks 0, 1 and 6 have no such row (bank 1 has
  CONTINUE; graphics and the rest: to map).
- **`$A0` is the area**: 0 title, 1 menu, 2 World 1, 3 its fortress, 4 World 2, 5 fortress, 6 World 3,
  7 fortress, 8 the sky world, 9 [to find]. `$C06D` sets an area up (`$A0` picks the CHR source in
  `$C152` and the bank) and jumps through `$7F00`. `$0130` is the stage in the world (0-2): World 1's
  loop (bank 2, `$8068`) adds one at a stage's end and moves to the next area after three.
- Getting anywhere: `tools/scripts/area_N.txt` pokes the CONTINUE slot on the menu and picks CONTINUE, which
  starts area N at stage 1 (checked for 2, 3, 4, 6, 8). Random play (`fuzz`) soon ends in a game over. `tools/scripts/to_1_1.txt` is a new game.
- RAM maps: <https://datacrystal.tcrf.net/wiki/Kid_Icarus/RAM_map> and
  <https://tasvideos.org/GameResources/NES/KidIcarus> (Pit's movement: X speed `$1C` +1 a frame to 8 on
  the ground, 64 on ice, no subpixels; Y speed `$1D` from -27, +2 a frame, +1 while A is held). The two
  pages disagree on `$19-$1B`; check in the code.
- Worlds 1 and 3 scroll up; World 2 scrolls sideways; fortresses are flip-screen mazes; the sky world
  ends in a sideways shooter. In the vertical stages the screen wraps left to right.

## 4. Atari ST side

- The author's ST: 520 STFM, TOS 1.02, 512 KB, about **406 KB free** from the desktop; PAL; a Gotek drive,
  so play builds go out as 720 KB `.st` images.
- **Speed (decided): 60 Hz, the NES's own speed.** The program switches the shifter to 60 Hz at start
  (`$FF820A` bit 1 clear) and puts the old mode back when it leaves. Game logic runs one NES frame per VBL.
- **Screen (decided): no overscan.** The NES's 256-pixel-wide picture sits in the middle of the ST's 320, and
  the 32-pixel margins on each side hold the hearts and Pit's health. The play view is 200 lines of the NES's
  240, so the camera has to follow Pit inside a shorter window. Overscan for the full height stays an option
  for later.
- Vertical scrolling is the cheap direction on the ST (whole lines move, no bit shifts); the screen base
  only moves in 256-byte steps, so fine scrolling still means copying or redrawing lines.
- Emulator: Hatari 2.4 or later with EmuTOS 512k (never committed; the nes2st repo has a copy). A headless
  check: `SDL_VIDEODRIVER=dummy hatari --tos etos512k.img --machine st --memsize 0 --disk-a KID001.ST
  --auto 'A:\ICARUS.PRG' --fast-forward true --sound off --avirecord --avi-file out.avi --run-vbls 1500`,
  then pick frames out of the AVI with ffmpeg. `KID001.ST` (the start-up check) shows its bars at 60 Hz there.

## 5. Layout

```
tools/nesrun.py          headless NES runner (py65, MMC1 with CHR RAM, NTSC frame, simple PPU):
                         code/data log, PNG pictures, RAM and WRAM dumps, pokes into RAM or WRAM,
                         `--save`/`--load` states; tools/scripts/*.txt are its input scripts (`fuzz N SEED`)
tools/disasm.py          ROM + code/data logs + notes -> ca65 source in build/disasm (never committed);
                         `--check` rebuilds the PRG with ca65/ld65 and compares byte for byte. Banks 0-6
                         are segments at $8000, bank 7 the FIXED segment at $C000
disassembly/notes/*.cfg  our names and notes (format at the top of tools/disasm.py)
atari_st/Makefile        build: as -> ld -> check_reach -> objcopy -> PRG; `make disk` for the .st
atari_st/link.ld         one flat section (from the Zelda port)
atari_st/src/main.s      start-up check: 60 Hz, colour bars, key, back to TOS
atari_st/src/lz.s        LZ4 unpacker (from the Zelda port; tools/lzpack.py packs)
atari_st/tools/          make_prg.py, make_disk.py, lzpack.py, check_reach.py (from the Zelda port)
PLAN.md                  what is left
```
