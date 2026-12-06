# Kid Icarus for the Atari ST

A native Atari ST port of Kid Icarus (NES), written by hand in 68000 assembly for a stock 520 STFM
(512 KB). It runs at 60 Hz, the speed of the original. Made with AI help (Claude).

You need your own ROM: put it in `ext/KidIcarus.nes`. Nothing from the ROM is in this repository. Two
dumps work, both 131,088 bytes, and give the same program: Kid Icarus (USA, Europe) (Rev 1) and the
earlier revision of it (SHA-1 without the 16-byte header: `85de67a28e01ef680f2ff6aae80e4315491ceee9` and
`920b7e56f917690b89258a627edacf2a4650685d`). The build says which one it found, or that the file is
neither. The game is Rev 1's either way (its passwords are Rev 1's); the comparisons with the NES need
the Rev 1 ROM.

## Status

Stages 1-1 to 1-3: the scrolling, Pit's movement and shooting, World 1's enemies (snakes, jumpers, flyers, crawlers, hoppers, pop-ups) and moving platforms, the exit from one stage to the next through the score corridor, and the chamber doors (the treasure chamber, the enemies' chamber, the shop, the black market, the training room and the god's chamber all work), the feather that saves Pit from a fall, the pause screen with Pit's items, passwords both ways and the title. After 1-3 comes the fortress (1-4): its rooms and the ways between them
are in, with its enemies (flyers, walkers, the snakes from the jars, the swords, the eggplant wizards, who
do turn Pit into an eggplant), the hospital that cures him, the shop, the hammer (Return) that breaks the
statues and frees the centurions, the map with pencil and torch on the pause screen, and Twinbellows at
the end with the centurions fighting beside Pit. Music and sound effects are the game's own, played by
its sound engine on the ST's sound chip. After Twinbellows comes World 2, which scrolls sideways: its three stages with their chambers (shops, treasure and training rooms), the score corridor, its music and passwords; and its enemies: the snakes from the jars, the pop-ups, the falling rocks, the balls of fire, the hoppers, the diving flyers, the thieves that take a weapon, the tall ones that throw, and the moving platforms. The stages' items are there too: the drink, and the harp that turns the enemies into hammers for a while. Pit slides on 2-2's ice and wades through 2-3's lava as on the NES. After 2-3 comes World 2's fortress (2-4) with its own rooms and its boss, a head that bounces about with its body trailing behind. World 3's three stages follow with their enemies, chambers and corridor, then World 3's fortress (3-4) and its boss, Pandora. Last comes the sky world, where Pit flies with the three sacred treasures, shooting his way through to Medusa; after her the ending, its story and credits, and then a new round from 1-1 with what Pit has kept. What is left is in [PLAN.md](PLAN.md).

Controls: joystick or cursor keys. Up jumps (hold it for a higher jump), fire shoots, down ducks or drops
through a platform. To shoot upwards, hold fire and push up; while up stays pushed, every press of fire
shoots up. Space or Alt work as fire. In a shop, jump into an item to buy it; H haggles (once a visit).
In the fortress Return takes the hammer in hand or puts it away.
Esc or Tab shows the pause screen with what Pit has; Q there goes back to the desktop. When Pit dies the
game shows his password; CONTINUE on the menu takes one in (fire types a character, Backspace goes back,
Return checks it). Needs about 385 KB free (a 512 KB machine).

## Build (Linux, or Windows through WSL)

```
sudo apt install binutils-m68k-linux-gnu cc65 python3 python3-pil
pip install py65
make -C atari_st          # atari_st/build/ICARUS.ST, a 720 KB disk for a Gotek or Hatari
```

That image is all `make` leaves in `build/` to take away (the files on the way to it are in `build/obj`).
On the disk the program is in the root and the stages' data are files in the folder `DATA`, which the
game reads as each stage begins (keep the folder beside the program when copying it elsewhere).

The build reads the ROM from `ext/KidIcarus.nes` (`make -C atari_st ROM=...` for another path).

Other machines get their own program and disk:

```
make -C atari_st TARGET=st1m    # build/ICARUS_ST1M.ST: an ST with 1 MB
make -C atari_st TARGET=st1mb   # build/ICARUS_ST1MB.ST: 1 MB and a blitter (a Mega ST)
make -C atari_st TARGET=ste     # build/ICARUS_STE.ST: an STE with 1 MB
```

With 1 MB everything is kept in memory, so the game does not read the disk again after it starts. The
blitter draws the sprites, so the crowded screens keep their speed. On the STE the stages scroll a
line or a pixel at a time, as on the NES (on the ST, two).

## Check Pit against the NES

```
python3 tools/pit_test.py ext/KidIcarus.nes tools/scripts/pit_walk.txt --tos etos512k.img
sh tools/all_tests.sh ext/KidIcarus.nes etos512k.img      # every comparison, a line each
sh tools/sound_tests.sh ext/KidIcarus.nes etos512k.img    # the sound engine against the NES's
```

## Study the NES game

```
python3 tools/nesrun.py ext/KidIcarus.nes --input tools/scripts/to_1_1.txt --cdl build/icarus.cdl
python3 tools/nesrun.py ext/KidIcarus.nes --input tools/scripts/area_4.txt --cdl build/cdl/area_4.cdl
python3 tools/disasm.py ext/KidIcarus.nes --cdl build/icarus.cdl build/cdl/*.cdl --check
```

The first two runs play the game headless and log which bytes run as code; pictures go to `build/shots`.
The last writes the disassembly to `build/disasm` and checks that it rebuilds the ROM byte for byte.
