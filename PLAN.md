# Plan

The first aim (decided): the disassembly, then World 1 by hand as a playable disk image, starting with
the vertical scrolling and Pit's movement so the feel can be judged early.

## 1. Disassembly

- Done: `tools/nesrun.py` for MMC1 with CHR RAM, `tools/disasm.py` for 16 KB banks (byte-exact ca65
  check), a way into every area through the CONTINUE slot, and the notes (areas, stages, WRAM).
- Done: every area traced (the logs in `build/cdl`: the stages, chambers, corridor, fortresses and bosses,
  dying, the password screens, the sound engine, the sky world, the ending); together they mark 50,451
  of the PRG's 131,072 bytes as code (38.5%; the rest is graphics, levels, tables and music). What the
  port needed is written down in AGENTS.md: the level formats, the CHR RAM, Pit, the arrows, every
  enemy, the chambers, passwords and the sound engine; banks 0, 1 and 6 are mapped there too.
- Left: names in `disassembly/notes` cover only part of that code (44 calls from the fixed bank into the
  switched banks are not resolved); the port does not need more, a full commented disassembly would.

## 2. World 1 by hand

- Done (`KID002.ST`): stage 1-1 from the ROM, the four-buffer scroll at 60 Hz with the NES camera rule, Pit
  walking, jumping, ducking, aiming up, dropping through platforms, wrapping left-right, with the NES's own
  speeds and collision. Four test scripts match the NES frame by frame, and no frame is over budget.
  The status shows the heart, 000 and a full health bar. Falling off the bottom restarts the stage.
- Done (`KID003.ST`): shooting: the arrows up, left and right, with their range and blocks, as on the NES
  (test script pit_shoot.txt matches).
- Done (`KID004.ST`): the author's controls (up jumps, fire shoots, fire + up aims up) and a pause on
  Esc/Tab (Q leaves from there).
- Done (`KID005.ST`): the snakes (type `$10`) of 1-1 as on the NES: appearing at the top, falling towards
  Pit, walking and turning, shot by arrows, hurting Pit (pushed apart, health down, his colours flash),
  dying into a heart worth 1, the hearts counter. Pit's health running out restarts the stage. Every test
  script matches the NES frame by frame (see AGENTS.md), no frame lost after the first.
- Done (`KID006.ST`): stages 1-2 and 1-3 with their own colours, the chamber doors drawn in the map (from the
  table at `$F001`), and the exit at the top of each stage (door `$29`) leading to the next one (1-3 goes back
  to 1-1 for now). Every test script matches.
- Done: the jumper (type `$68`): placing, waiting, walking, leaping, its probes, arrows, its end and hearts;
  matches the NES frame by frame up to where the objects it wakes take part.
- Done: the flock (type `$08`), checked against the NES for 540 frames (`flock.txt`).
- Speed: the beam wait now stops at the lowest sprite, side-by-side pieces are one picture, and the sprite
  routine is unrolled; the crowded flock scene still loses about one frame in three (the NES lags too).
- Done: the second group's frame and its flyer (type `$40`); the jumper test now matches to its end.
  Found on the way: touching Pit pushes him left whichever side the enemy is on, as on the NES.
- Memory: about 380 KB of 406 KB with the save slots sized for the largest sprite piece (17 lines).
- Done: the second group's crawler (`$28`), hopper (`$50`), moving platform (`$78`, with Pit riding it) and
  second jumper; the pop-up (`$18`) and its shot; the random byte. Each has a test against the NES.
- Done: the bigger enemies' own end (16 x 16 puff, hearts by worth), blinking after a hit (the NES
  cycles colours), the health bar's real tile by health.
- Done: Pit's death leads, after a second, to the "SACRED WORDS" screen with the NES's password for the
  record (no items yet); fire or Return goes back to the stage's start.
- Done: the menu (START, CONTINUE) before the game.
- Done: score and skill as on the NES (kills, hearts, arrows, hurts), compared in every test.
- Done: the score corridor between stages: Pit walks through, the tally counts the score into the total,
  skill into its total, and the health containers follow (the health bar shows one cell per container). Pit's
  path and the numbers match the NES frame by frame.
- Done: the chamber doors lead into their rooms (drawn from the stage data in the chambers' colours) and
  back, the door then shut, as on the NES. The rooms are still empty: the pots, the shops, the god and the
  enemies in them are next.
- Memory: each stage's blocks and maps are packed and unpacked when it starts (about 11 KB saved), so the
  game starts on a 512 KB machine again.
- Done: the treasure chamber: the eight pots, paying 5 hearts an arrow to break one, the puffs, hearts,
  hammers, the last pot's item (bottle, feather, barrel, card), the god who ends it; checked against the
  NES frame by frame. A bottle gives health 7 when it runs out (`$DAA1`); feathers and hammers are counted
  but not used yet, and nothing shows the items.
- Memory: the sprite save slots now take two areas instead of four (21 KB saved).
- Done: the enemies' chamber ($22), checked against the NES frame by frame; the rooms are now drawn in
  two buffers taking turns, so their sprites never race the beam.
- Speed: sprites draw about a fifth faster (shifts over 8 done to the left, plane 3 left out); the hopper
  scene no longer loses frames, the platform scene loses 12 in 190 (was 31).
- Done: the feather: falling out at the bottom with one, Pit flies for 255 frames as on the NES (checked
  frame by frame, `feather.txt`). `tools/all_tests.sh` runs every comparison.
- Done: the chambers' words, the shop and the black market (buying, credit with the card, the shop
  restocking, haggling on the H key), checked against the NES frame by frame.
- Memory: Pit's hurt colours are made while drawing instead of stored (25 KB saved; the program is 77 KB).
- Done: the training room and the god's chamber (strength, which arrows now use), the healing and
  harming map numbers, the sacred treasures' switch by health; all checked against the NES.
- Done: Pit's colours by strength; the sprites on the shown buffer are drawn at once when the beam is far
  enough above them (no wait).
- Done: the sacred bow's longer, faster arrows (checked against the NES).
- Done: the fire arrows' flames and the protective crystals, as on the NES frame by frame.
- Done: the NES's pause screen on Esc/Tab: totals, hearts, health, strength, the weapons (working or not),
  the items and their counts, the stage, in the NES's own colours (checked against a NES picture).
- Speed: the beam wait now only keeps the drawing out of the bands of lines between the beam and where it
  will be; the platform scene loses 9 frames in 190 (was 13).
- Done: "POWER UP!" in the score corridor when a container is gained (checked against the NES).
- Done: passwords carry everything the NES's do (the record taken at each stage's end, put back when Pit
  dies), and CONTINUE opens "ENTER SACRED WORDS" to type one in (World 1's stages for now). Health now
  carries over from stage to stage, and the torch, pencil and the god's gift last one stage, as on the NES.
- Done: the title, scrolling through the logo and the clouds as on the NES.
- Done: World 1's fortress, first part: after 1-3 Pit enters 1-4, its 30 rooms drawn from the ROM, through
  the side doors, up through the tops and down through the floors, Pit's moves and the room changes matching
  the NES frame by frame.
- Done: the fortress's first enemies (`fortobj.s`): the flyers of rooms of kind 1 and 2, the walkers of kinds
  3 and 4, the snakes from the jars, and the statues on their pillars (drawn and solid), matching the NES
  frame by frame (`fort_fly`, `fort_shoot`).
- Done: the eggplant wizards (kind 6) and their eggplants; Pit as an eggplant (no shooting), matching the
  NES (`fort_wiz`, `fort_wiz2`).
- Done: the fortress shown from two buffers in turn, sprites put back from a clean third copy: no flicker,
  and the crowded rooms keep their speed. The next room is made while Pit goes out (the picture stands
  still then), so a room's change loses no frames.
- Done: the hospital (the nurse cures the eggplant curse), kind 5's swords, the hammer (Return), statues
  broken and centurions freed, the map picked up, the status row's numbers and icons; all matching the NES
  (`fort_hosp`, `fort_swords`, `fort_hammer`).
- Done: three buffers in turn in the fortress: a room too full for one VBL now loses a frame in ten
  instead of every second one.
- Done: Twinbellows: his walk, leaps and runs, the three fireballs, the centurions who fly beside Pit
  and shoot with him, his burst, the treasure and the way out through the score corridor (to 1-1 again
  until World 2 is there). `fort_boss`, `fort_boss2` and `fort_boss_end` match the NES frame by frame.
- Done: the fortress's shop (`fort_shop` matches), and on the pause screen the fortress's map, the rooms
  the pencil marks and the torch's blinking mark. The fade between rooms turned out not to show on the
  NES either.
- Done: sound. The NES's own sound engine (bank 4) for the YM2149: its twelve songs and all its effects,
  written to the NES's registers exactly as the NES writes them (compared frame by frame), and what the
  game asks of it at the NES's own places: the title's tune, World 1's, the fortress's, the boss's, the
  chambers', the flock's, the score corridor's, Pit's end, and the effects (arrows, hits, hearts, steps,
  the text, the hammer, the boss). Every test now also compares the frame's requests with the NES's.
- Memory: the pause and entry screens' data are packed (6.4 KB saved): the program is 113 KB with the
  sound in, and starts on EmuTOS 512k with about 5 KB to spare.
- Speed: the sound engine takes about 3,500 cycles a frame with a song playing (it took 8,000 at first):
  the crowded test scenes lose 6 to 11 frames more than without it. Next there: the engine's own frame
  (four tracks, two envelopes), or time won back from the sprites.
- Done, from the author's first play with sound: the rooms no longer shake (two buffers stood 2 lines
  apart) and are shown from three buffers in turn like the fortress's, so the enemies' chamber keeps 60
  pictures a second with all eight flying (it ran at 30); the snakes face the way they walk; the flyers no
  longer come and go (crowded screens are drawn from the top of the picture down, since that drawing runs
  into the next picture); the noise is plain noise, 12 dB softer, and takes the bass's channel instead of
  being chopped up by it; the songs' drums and the rooms' steps, lost since the engine was made faster,
  are heard again; Pit's end in a room happens in the room (he used to walk out of it with no health
  and play on).
- Speed: drawing crowded screens in order costs about 5% of a frame in the heaviest test scenes (hopper
  13 lost frames in 100, was 8; platform 22 in 190, was 20). Narrow pictures (8 pixels) are drawn in half
  the time when they fit one word. Next there: save and put back only 8 bytes a line under those.
- Done: `make` makes the disk image and only that (the rest stays in `build/obj`); files other than the
  program and README or CONTROLS texts go into a folder DATA on the disk (the game has no such files).
- Memory: the stages', the fortress's and the title's packed data are files in the disk's folder DATA,
  read when a stage begins (32 KB out of the program, a 9 KB buffer in): about 380 KB in all again.
- World 1 is complete (its stage items, the harp and the drink, came with World 2: see below).
  Next: `$27` (not in World 1), World 2 (sideways scrolling).
- Speed: the stages could put sprites back from a clean copy too when the camera stands still (needs a
  fifth buffer or a smaller one: no memory for it now).
- Speed: crowded screens (the flock diving with four hoppers or platforms) lose one frame in three or four.
  Measured in the platform test (190 frames): 30 lost; with no sprites drawn (`PROF=1`) none; without the
  wait for the beam (`NOBEAM=1`) 15; with no sound (`NOSND=1`) 24. The time goes to the sprites and the
  wait for the beam, not to the enemies' logic: the next saving is in drawing (fewer, wider pictures, or
  drawing into a buffer not on screen as the rooms do, which needs memory the 512 KB machine lacks).
- Done, speed: the stages' sprites are drawn at the start of the next frame, from the top of the
  picture down, ahead of the beam, instead of after the logic with a wait for the beam; in the upright
  stages what a sprite covered comes from a buffer with no sprites instead of being saved. Lost frames:
  hopper 26 to 7, platform 30 to 19, feather 19 to 7, World 3's 3-2 61 to 13, w2_frog 27 to 17, w2_lava
  18 to 10, the sky with its enemies 80 to 38. The sprites also come and go much less in crowded scenes.
  Then: the old sprites are listed by band as they are drawn and taken off with one test of a byte per
  empty band (8,000 cycles a frame less in the platform scene), one-word sprites save 8 bytes a line in
  the sideways stages, and the sky draws only the lines of its 24-line pictures that hold something.
  Lost frames now: hopper 2, platform 11, feather 2, 3-2 1, w2_frog 14, w2_lava 8, the sky with its
  enemies none. Next there: the sideways stages' crowded frames (their drawing: 70,000 cycles in the
  late frames of w2_frog against 47,000 in the others) and the callers (about 14,000 cycles a frame in
  the platform scene).
  Then: every sprite's empty top and bottom lines are left out (w2_frog 14 to 12), and the fortress
  makes the next room while Pit goes out (room changes lost 10 frames, now none; the crowded hammer
  room 17 to 14). What is left there is the drawing itself, about 400 to 500 cycles a sprite line with
  12 to 15 sprites on screen; making it cheaper needs pictures stored shifted, which there is no memory
  for.
- Done: the NES's death as it looks: Pit held 32 frames in pose `$18`, then falling 2 lines a frame
  out of the picture, then the tune and 96 frames to "SACRED WORDS" (in stages, rooms and fortresses).
- The view moves in two-line steps while the NES camera moves one line a frame; if that shows, eight buffers
  do not fit in 512 KB, so the fix would be sync scrolling (to try later).

## 3. World 2

- Done: the three stages from the ROM, shown and scrolled sideways in 2-pixel steps (eight buffers, each
  2 pixels on from the last, moved on a block column at a time in the background), Pit's movement and the
  camera matching the NES frame by frame (`w2_walk.txt`), the exit door. After the fortress the game goes
  on to 2-1 (2-3 now leads into World 2's fortress).
- Done: the chamber doors and World 2's own rooms (what is in them is World 1's code: pots, shops,
  training, the god), the door shut afterwards, the score corridor in World 2's look, the stage's music,
  STAGE 2-n on the pause screen, passwords for World 2.
- Fixed on the way: the password screen showed zeros from its seventh character on.
- Done: World 2's rooms as a pack on the disk (6 KB out of the program: about 382 KB in use of about
  392), and the first of its enemies: the snakes that come out of the jars, matching the NES frame by
  frame (`w2_walk.txt`).
- Done: World 2's pop-up (`$18`) and its shot, matching the NES frame by frame (`w2_pop.txt`).
- Done: the second group's frame and its type `$50`, the ball of fire that comes up out of the ground
  (`w2_hop.txt`); pictures now come from World 2's own pose table.
- Done: type `$20`, the rocks that fall out of the sky (`w2_rock.txt`).
- Done: the rest of World 2's enemies, each matching the NES frame by frame: the hopper from the right
  (`$28`), the flyer that dives (`$40`), the thief that takes a weapon (`$38`), the moving platforms
  (`$78`, in 2-2 and 2-3) and the tall one that walks at Pit and throws (`$48`). Both groups now give
  every kind the stages ask for.
- Fixed on the way: Pit can no longer go above line 16 (the NES puts him back; seen riding a platform to
  the top), and the pop-up's shot is drawn as its own picture.
- Done: the stage's item in both worlds (the harp and the drink: World 1 has five, 2-1 two) and the
  harp's effect: for about 8 seconds enemies are hammers that sink and can be taken (`harp`,
  `w2_harp.txt`).
- Done, memory: a stage's pack is read into the scroll buffers' memory instead of a buffer of its own;
  only 3 KB stay (the fortress's rooms, World 2's rooms). About 387 KB of about 392 on EmuTOS 512k (406
  KB on the author's machine).
- Done: World 2 checked on its own ground. Ice is in (Pit slides: it was missing, World 1 has none);
  lava, the hot spring (`$27`), 2-2's own enemies and 2-3's moving platforms over the drop match the NES
  (`w2_ice`, `w2_lava`, `room27`, `w2_22b`, `w2_ride`). Found on the way: an enemy kind is given four
  times running in each screen, not in all (both worlds).
- Done: World 2's fortress (2-4), after 2-3: its 50 rooms, tiles, colours and tables from the ROM as
  a second data file, the same code as the first fortress, and its boss (the head that bounces about
  with its body trailing behind). It matches the NES frame by frame, the boss to his end and treasure
  (`fort2_walk`, `fort2_boss`, `fort2_end`). After it comes 3-1.
- Done, memory: each world's own sprite pictures are a file (`PICS1.DAT`, `PICS2.DAT`, about 7 KB
  each unpacked), read when the world changes into one place behind the stage. The program is 5 KB
  smaller (102 KB); about 385 KB of about 392 on EmuTOS 512k. World 3's pictures will cost nothing
  while they are no larger than World 1's.
- Started: World 3. Its stages are World 1's kind (bank 3 is World 1's code with other tables and
  enemies), so the ST runs them with World 1's code and World 3's tables (`V_W3`). 3-1 to 3-3 are in,
  with Pit, the camera, the doors and the items; `w3_walk` matches the NES. 2-4 now leads into 3-1, and
  3-3 into World 3's fortress.
- Done in World 3: its enemies (the horned one with its orbiters, the thief, the big flyer and its shot;
  World 1's flyer, hopper and pop-up's shot as World 3 has them) and its pictures (`PICS3.DAT`); seven
  tests match the NES.
- Done in World 3: its chambers and its score corridor in its own look (`ROOMS3.DAT`).
- Done: World 3's fortress (3-4) after 3-3: its 64 rooms as a third data file (`FORT3.DAT`, rooms with
  the same map share one pack), and its boss, Pandora, who flies about unseen half the time with two
  little ones; `fort3_walk`, `fort3_boss` and `fort3_end` match the NES.   After it comes the sky world. The entry screen's data is a file now (`ENTRY.DAT`), to make room.
  Memory: about 390 KB of about 392 on EmuTOS 512k.
- Done: overlays, so the sky world fits on EmuTOS 512k: the fortress's enemies, bosses and other things
  are read from a file (`OVLF.DAT`) into a hole in the program when a fortress starts; the sky world's
  code is to use the same hole.
- Sky world (area 8): its screens, palette and CHR match the NES on both ROM revisions. The sky's map
  and pictures are packed on the disk for the sideways renderer. Its enemies and Medusa run in a check
  build; a controlled Medusa defeat comparison matches 512 frames of state and sound. The sky loop is
  verified to end at 50 defeats. After Medusa the ending (area 9) plays: the story, the credits, then a
  key starts 1-1 again (`ending.s`, packs 24 and 25). The play build stays 107,538 bytes and boots on
  EmuTOS 512k. World 3's fortress leads into it: Pandora's end opens `OVLS.DAT` and `SKY.DAT`.
- The picture moves every second frame while scrolling (2 pixels at 30 a second). If that shows on the
  real machine: 16 buffers of 1 pixel do not fit; sync scrolling would be the way.

### The play build under the memory limit again

Measured after the sky world came in: `make` builds `ICARUS.ST`, but it no longer starts on EmuTOS 512k
(2,400 frames in Hatari and only the desktop). The program grew from 107,946 to 113,280 bytes because the
sky world's code went into the program (`.text`) and not into the overlay hole meant for it; with the
buffers, save slots, pack buffer and stack that is over the limit of about 392 KB. The last build known
to start had a 107,946-byte program.

Done:

- `skyenemy.s`, sky setup, camera and screen loop now use `.text.ovls`. Shared flight code stays
  resident. Calls across the hole use the middle stubs; the flat test link puts sky code before the
  fortress to keep its calls in reach.
- `OVLS.DAT` is pack 22: pack 21 was already `SKYPICS.DAT`. `w2_start` loads it before any sky-overlay
  call or stage unpacking. The fortress loads its own pack 19 when needed.
- The overlay alone left 109,544 bytes. Moving the pause pack to `PAUSE.DAT` (23) brings the default
  program below the old working size, to 107,444 bytes. Pause unpacking avoids buffer 0, which holds
  the compressed file.
- Title, fortress and sky starts boot on EmuTOS with 512 KB. Disk traces confirm both overlay files
  and the external pause pack are read. Pause and return to play were checked in a fortress and
  World 2. Consecutive sky frames were checked without fast-forward.
- Sky assets pass on both supplied ROM revisions. Flight matches 969 frames; the 49- and 50-defeat
  loop checks match 158 and 157. All 48 sound comparisons pass.

The frame-529 enemy difference was a numeric forward label: types `$30`/`$40` branched into the rock's
AI instead of their steering. Named targets fix it and the frame-677 hurt sound. The complete
`sky_flight.txt` comparison with enemies now matches all 969 frames and sound requests. It reports 80
lost VBLs with safe sprite drawing enabled, not zero: the old drawing reused one save slot and wrote
24 lines into a slot sized for 17. Sky pictures now use two distinct slots and are drawn only in the
drawing pass; the helper preserves its caller's loop registers. A wrong numeric branch in the resident
sprite dispatcher also used to bypass `draw_sky`.

The full suite, run again with every state made afresh and checked for its area and stage: World 2,
World 3, the fortresses, the rooms, `hopper` and `platform` match with no difference; `sound_tests.sh`
passes all. The other World 1 stage tests (`pit_walk`, `pit_climb`, `pit_kill`, `jumper`, `flock`,
`feather`, `bow`, the weapons...) differ: from Pit's first walk to the left the ST is a pixel to the
right of the NES. This is not the overlays: `pit_walk` gives the same 289 of 421 at the plan's commit,
before the sky world, and at the commit that brought the sound in, when it matched. Found: the NES
lags on its first frame call from 1-1's state (no finished frame, though the pad is read), and World 1's
ST input plays the script by its steps, so the ST ran a frame behind. `pit_test.py` now takes those
lead lag frames off the script's front (`LEAD_LAGS`): `pit_walk` matches all 421 frames.
`pit_test.py` now stops at a missing state, unless it is a stage's start with a `to_N_M.txt` script.
The password entry takes areas 2-8; a sky world password kept no record (it cleared it as a new game's)
and now keeps it, as the NES clears only 1-1's. `all_tests.sh` and `sound_tests.sh` have CRLF line ends in a
Windows checkout: run them through `tr -d '\r'` under WSL.

The way from World 3's fortress into the sky world crashed at Pandora's end: 13 calls in the fortress
overlay were absolute `jsr`s, which the PRG (no relocations) sends to the link address. They are now
`fcall` (a PC-relative call to any distance that keeps every register); `check_reach.py` stops the
build on any absolute `jsr`, `jmp`, `lea` or `pea` of a label. `fort_fly`, `fort_boss2`,
`fort_boss_end`, `fort2_boss`, `fort2_end`, `fort3_boss`, `fort3_end` and `sky_flight` match; the play
program is 107,642 bytes and boots on EmuTOS 512k.

The sky world's checks are in `all_tests.sh`: `sky_flight` (flight alone, 968 frames), `sky_enemies`
(the same with enemies, 968; 80 lost VBLs), `sky_loop49` and `sky_loop50` (the loop at 49 and 50
defeats, 158 and 157) and `sky_data` (`sky_test.py`); all match.

## 4. Later

- Done: sound for the other worlds. `stage_music` follows `$CBA8`/`$CBC8` and the stage songs
  `$CBCB`; the sky world's arrow (`$0380` = `$02`) is in; every test compares the six request bytes
  each frame, World 2, World 3, the fortresses and the sky included, and all match.
- Done: the pause screen's sacred treasures (`$E67A`): the balls for `$0153-$0155`, and the sky
  world's three; checked against the NES's screen with `PAUSESHOT`.
- Done: World 2's rooms show their enemies in World 2's colours (pictures 21-26 made from its own
  sprite tiles; `make START_STAGE=4 START_DOOR=0x22` shows them). The pots and shops are still World 1's.
- Done: room20's test state is made 274 room frames in (`make_room_state.py ... 20 --idle 270`).

## 5. Other machines

The 512 KB STFM stays the first target: every build must keep starting on it (EmuTOS 512k). Beside it,
the port should work towards two more versions, chosen at start-up or built separately:

- Done (separate programs, `make TARGET=...`): `st1m` keeps all data and overlays in the program;
  `st1mb` and `ste` draw the sprites with the blitter (crowded scenes: platform 12 lost frames to 2,
  w2_frog 12 to 4, the fortress's hammer room 14 to 0); the STE's upright stages move a line a frame
  (`$FF820D`). Tried and left as a check option (`W2FINE`): sixteen sideways buffers a pixel apart,
  which made the crowded sideways scenes lose far more frames (w2_frog 25, the sky 60). On the STE
  World 2 and the sky now move a pixel at a time with its fine scroll (lines of 168 bytes); the
  status stays still, the picture's edges move a pixel with it (keeping them still too, `STEDGE`,
  cost too many frames). The room tests run on every machine (`TARGET`). Left: trying the three disks on
  a real Mega ST and STE.

- **ST with 1 MB**: room for more scroll buffers. Upright stages could move one line a frame as the NES's
  camera does (eight buffers instead of four), World 2 and the sky world one pixel at a time (sixteen
  buffers instead of eight), and the stages could put sprites back from a clean copy as the rooms do.
  Packs and overlays could stay in memory instead of being read again from the disk.
- **STE with the blitter**: the best machine for scrolling. The STE's fine scroll (`$FF8264`/`$FF8265`)
  and line width (`$FF820F`) move the picture a pixel at a time without extra buffers, and the blitter
  draws the sprites and the new rows and columns, which frees time for the crowded screens.
- **STE DMA sound**: the NES's channels mixed as samples (the pulse duties, the triangle and the noise as
  they sound on the NES) instead of the YM2149's squares and noise; the YM stays for the ST.

## 6. Since Pit went behind the stage's picture

- Done: World 2's enemies are an overlay (`OVLW.DAT`).
- Done: Pit goes behind the pools and walls of the chambers in Worlds 1 and 3, as on the NES. World 2,
  its rooms, the fortresses and the sky do not do it on the NES (checked: no priority bit there).
- Done: the background under Pit is kept per line (a ring of masks), so it is read only where he has
  not been: Pit-behind now costs 1 to 3 lost frames in most crowded scenes (crawler 6 of 700, was 16;
  hopper 16 of 100, 13 without it), 12 in w3_50 (24 of 1129, was 34), where Pit jumps all the time.
- Left: the remaining frames lost in the crowded scenes are the sprites' general load, not Pit-behind.
