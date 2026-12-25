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
- **The earlier revision** (the author's "US" ROM; PRG SHA-1 `920b7e56f917690b89258a627edacf2a4650685d`)
  builds the same program, byte for byte. It differs from Rev 1 in the password's routines, which are
  shorter (the fixed bank's packing at `$C979-$CA10`: all that follows to `$F1BF` sits 56 bytes lower;
  bank 1's check and "ERROR!TRY AGAIN" 36 and 67 lower; bank 4's "SACRED WORDS" code 15 lower; bank 3
  from `$9E3C` 5 higher) and in the addresses inside its code; graphics, levels, tables, the sound engine
  from `$A0FD` and the music are the same bytes. `tools/romrev.py` knows both dumps: `tables(rom)` gives
  the PRG laid out as Rev 1's for reading tables by our addresses, `where(rom, bank, addr)` a Rev 1
  routine's place for running it, `check(rom)` stops on any other file with what is needed. The build
  (`make_w1.py`, `world1.py`, `fortress.py`) reads through it and runs the game from the file as it is;
  a saved state in `build/` made from another dump is made again (`state_ok`). The tests (`pit_test.py`,
  `room_test.py`, the `make_*_state.py` tools, `sound_nes.py`) hook Rev 1's code addresses: they need the
  Rev 1 ROM.
- MMC1 in PRG mode 3: banks 0-6 switch in at `$8000`, **bank 7 is fixed at `$C000`**. Registers are loaded
  by five serial writes; `$8000` control, `$A000`/`$C000` CHR, `$E000` PRG.
- Vectors: NMI `$C866`, RESET `$FF80`, IRQ `$FFCC`.
- **WRAM `$6000-$7FFF` is used although there is no battery** (the game comes from the Famicom Disk System,
  where that was RAM): at reset `$F0B9` is copied to `$6000-$60FF`; the three CONTINUE slots live there
  (`$6028` area and `$6029` stage of the slot used by CONTINUE, as far as found); and **`$7F00` holds a copy
  of the switched bank's row of JMPs**, so `JSR $7F21` calls the current bank's twelfth entry.
- **Banks 2-5 are code** and each starts with the same row of 22 JMPs (the same interface). Seen mapped
  in: bank 2 in Worlds 1 and 2, bank 3 in World 3 and the sky world, bank 5 in the fortresses, bank 4 on
  the "SACRED WORDS" (password) screen after a game over; bank 4 also holds the sound engine and the
  ending. Banks 0, 1 and 6 have no such row: bank 0 is almost all graphics (the CHR RAM's source, with
  parts of bank 1); bank 1 has the title (`$A05A`), CONTINUE (`$A109`) and "ENTER SACRED WORDS"
  (`$A171`); bank 6 the WRAM copies of the stages' tables, the chambers (`$8075`), the score corridor
  (`$9183`) and the chambers' text (`$95D4`).
- **`$A0` is the area**: 0 title, 1 menu, 2 World 1, 3 its fortress, 4 World 2, 5 fortress, 6 World 3,
  7 fortress, 8 the sky world, 9 the ending. `$C06D` sets an area up (`$A0` picks the CHR source in
  `$C152` and the bank) and jumps through `$7F00`. `$0130` is the stage in the world (0-2): World 1's
  loop (bank 2, `$8068`) adds one at a stage's end and moves to the next area after three.
- Getting anywhere: `tools/scripts/area_N.txt` pokes the CONTINUE slot on the menu and picks CONTINUE, which
  starts area N at stage 1 (checked for 2, 3, 4, 6, 8). Random play (`fuzz`) soon ends in a game over. `tools/scripts/to_1_1.txt` is a new game.
- RAM maps: <https://datacrystal.tcrf.net/wiki/Kid_Icarus/RAM_map> and
  <https://tasvideos.org/GameResources/NES/KidIcarus> (Pit's movement: X speed `$1C` +1 a frame to 8 on
  the ground, 64 on ice, no subpixels; Y speed `$1D` from -27, +2 a frame, +1 while A is held). The two
  pages disagree on `$19-$1B`; check in the code.
- **World 1's stage data** (decoded in `tools/world1.py`, which says where each table is): at area setup bank 6
  copies `$0F00` bytes from `$9940` to WRAM `$7000` (World 3: `$A790`). A stage is a list of screens (bottom
  first) built from chunks of metatiles; metatiles are four tiles; the CHR RAM comes from banks 0 and 1. The
  game keeps only two screens of metatiles in RAM (`$0500`/`$05F0`) and builds them as it scrolls.
- **Map numbers decide collision**: below `$40` empty, `$40-$4F` a platform (stand on it, jump up through
  it, drop through with down), `$48-$4F` ice, `$50` and up solid, `$70` and up lets Pit walk under it.
- **Pit** (object `$0720`: y `$0720`, x `$0723`): seven map samples a frame (`$DFF0` into `$04D3-$04D9`),
  then `$CFE1` (ground, air, dropping); poses by `$C4CD`/`$C6C5`. Pad bytes: `$16` held, `$18` pressed
  (bit 0 right, 1 left, 2 down, 3 up, 6 B, 7 A); the NES uses the pad one frame after reading it.
  Holding up (aiming) stops walking; down ducks on solid ground and drops through a platform.
- **Arrows**: B starts a shot when `arrow_wait` (`$1F`) is 0 and sets it to 16 (`$CF80`); it counts down
  a frame at a time and the pose gets `+$10` meanwhile. On the first frame the arrow leaves from a free slot
  (`$0738`, `$073C`: y, flags, range, x; `$D3C4`/`$D44A`): flags `$80` up (aiming poses), `$84` right from
  x+4, `$8C` left, at y-8, range 16 frames. Each frame after Pit and the camera (`$D6A3`): gone at x >= `$FC`,
  y >= `$F0`, out of range, or when the block at (y+6, x+4) is `$40` or more; else 3 pixels a frame
  (`$D709`). Ducking cancels a shot. Walking poses 2 and 3 nudge the top four sprites (`$D333`); in the air
  the head row moves 2 pixels ahead (`$D027`).
- **Walking enemies (the snakes, type `$10`)** (bank 2 `$8EBC`/`$8F72`; done on the ST in `enemies.s`): four
  slots at `$07C0-$07DF`, 8 bytes: y, flags (type in the top five bits, state in the low three: 0 waiting,
  1 alive, 2 hit), target (`$0702`: wanted y speed in the high nibble, x in the low; the timer once hit), x,
  vx, vy. When all four are free they get the type of the screen at the camera's top (`$7D3A` per stage,
  index `$04D1` = that screen from the bottom); a type is given at most four times running (`$DCD1`, `$40`).
  A waiting slot appears at (8, `$80`) in its quarter of every 256 frames. Alive: samples `$E08B`, y += `$27`
  (1 when the camera moved), arrow hit `$D994` (|dy| < 12, |dx| < 8), touching Pit `$DA41` (push 4 apart,
  `$0728` = 127, health minus `$7E40[type]`), walk/fall `$9017`, speeds and moves `$DBF8`/`$DC23`, drawing
  `$C7D5`. Hit: puff for 24 frames, then a heart worth 1 until the timer ends (`$DEEA`). The picture faces
  left; `$C828` mirrors it while the target's low nibble is under 8 (going right): pictures 11-14 on the ST.
- **The jumper (type `$68`)** (bank 2 `$8F09` places it, `$8C28` runs it; done on the ST in `jumper.s`): uses
  walker slot 0 plus `$07C6` (leap timer), `$07C7` (hit points, `$7E20`: 10) and `$07C8` (flash timer).
  A table per stage (`$7D6F`, per screen: a line in the high nibble against `$FD`, x in the low) places it
  waiting at the top; it starts when `$FD & 15` is 4 with ground under it. It walks, leaps off edges, and two
  probes (type `$70`, the halves of slot 3) fly sideways from it: one that reaches Pit sends it running at
  him and wakes the flock (`$91F7`). Arrows hit it a little lower than the snakes (`$D979`).
- **The second group** (bank 2 `$862A`, after the walkers; on the ST in `group2.s`): four slots of 16 bytes
  at `$0760-$079F` (a walker's 8 bytes, then hit points and flash timer). When all are free they get the
  type of the screen at the camera's top from `$7CD0` (13 skipped; counter `$41`, `$DCD5`). Done: type
  `$40`, the flyer (`$84FB`): waits until the frame counter equals its slot address, starts at (8, `$50`),
  flies across between lines `$30`-`$60` turning at x `$D8`/`$28`, dives over Pit as the flock, has
  hit points (`$7E20`) and flashes after a hit; 16 x 16, poses `$56`/`$57`. Also done: `$28`, the
  crawler (`$8A24`: walks, ducks when Pit shoots at its height, appears at x `$50`/`$B0` by the random
  byte); `$50`, the hopper (`$8718`: from the bottom, hops at Pit with its own timer `$0706`); `$78`, the
  moving platform (`$8B98`, placed by `$8B2B` from `$7B60`: per slot 8 entries of stage, screen, camera
  line; Pit standing 12 lines above it gets solid ground and is carried by its speeds, `$E0E3`/`$DAE9`);
  a second jumper in slot `$60` (`$8686` from `$7D05`, run by `$8C0A`; its step timing is offset by the
  slot address, `$8D3B`; its probes are slot `$70`'s second half).
- **The pop-up (type `$18`)** (bank 2 `$9051`, walker slots 0 and 2, after the snakes): comes up beside Pit
  (his line, his x plus -$20/0/$10/$20 by the random byte, plus $10 for slot 2) when he is on the ground; its
  timer `$0706` runs 0-$7F: open to arrows and touch only at `$40-$5F`, and then spits one shot (`$07F0`,
  type `$70`, `$9175`) that passes through Pit, hurting him and pushing him right (`cpx #$F0` sets carry
  there). One arrow ends it.
- **The random byte `$26`** (`$EB59`, once a frame before the objects): two `ror`s through carry, then + `$23`.
  The carry going in depends on the code before; the ST takes it as clear, and the test build takes the NES's
  values frame by frame (`test_rng`).
- **Touching Pit always pushes him left** (`$DA41`): the `cpx #$F0` before `$DB71` leaves carry clear for
  every enemy slot, so Pit goes 4 left (or to x 8 near the edge) and the enemy 4 right, whichever side
  it is on.
- **The flock (type `$08`)** (bank 2 `$9219`, run before the walkers; on the ST in `flock.s`): four flyers in
  `$07A0-$07BF`, slots as the walkers'. Each waits for its frame (slot address * 2 = the frame counter),
  starts at (8, `$80`) with target `$44`, flies across turning at x `$D8`/`$28` and up or down 48 lines
  from Pit (`$C76D`/`$C78D`/`$C7AD`), dives when over Pit on even stretches of 256 frames (`$85ED`, `$15`
  is the frame counter's high byte), and ends as the snakes do. `flock.txt` (from `build/w1_flock.pkl`,
  made by `tools/make_flock_state.py`: Pit beside the jumper with full health) matches the NES for 540 frames;
  at 541 the NES itself lags a frame (too much to do), which the ST does not copy.
  Note: `$FD` counts 239 to 0 within a screen and `$1A` counts the screens, so the camera in lines is
  `$1A * 240 + $FD`; on the ST, `$FD` is `V_CAM` mod 240.
- **Ends of enemies**: the snakes and the flock end as `$DEEA` (an 8 x 16 puff, a small heart worth 1); the
  others as `$DD9D` (a 16 x 16 puff, poses `$32`/`$31`/`$30`, then a heart by `$7E30[type]`: under 3
  small, 3-4 middle, 5 and over big; 0 none). After a hit the jumper and the second group flash (`$DD16`,
  palette cycling); the ST blinks them every 2 frames instead (no memory for recoloured pictures).
- **The health bar** (`$EDAC`): `health_bars` (`$AA`) extra containers + 1 cells of 8 health each (5 at
  most), at (24, 24); health above the cells is cut back; full cells are tile `$80`, the last one `$80` +
  (7 - health & 7), empty ones `$87`. On the ST the cells sit under the heart, four a row and the fifth
  below. New containers come empty: health is not filled up (seen after the corridor).
- **Bottles** (`$DAA1`): when health reaches 0 with a bottle (`$0151 & $3F`), one is used and health is 7
  again; without one Pit dies. On the ST `health_out` in `enemies.s`.
- **The feather** (`$CBFF`/`$CCB3`, `$CD76`, `$CDAA`): at the start of Pit's frame, y >= `$E8` with a feather
  (`$0150`) uses one: `feather_timer` (`$A7`) 255, y speed `$C0`, y - 4, `weapons_on` bit 3 (his state
  8-11 runs `$CD76`); without one he dies. Flying: A held moves the y speed towards -8 (from -64 it climbs
  back), else towards +8; left/right move the x speed between -8 and 8, else back to 0 (-1 stays); a speed of
  8 or more moves a pixel a frame, a smaller one on odd frames only; walls (`$50`+) stop him, a ceiling turns
  him down (`$10`, 4 lower); at line `$D0` or below the y speed is set to `$D0`. Poses 8 and `$0A` by frame
  bits, +1 facing right. No doors while flying. On the ST in `pit.s` (`feather_start`, `pit_fly`);
  `feather.txt` (`--poke 150=1` on the hopper state) matches the NES for 350 frames.
- **Death** (seen on the NES from 1-2, no bottles): about 78 frames after Pit falls out (or his health ends)
  bank 4 shows the "SACRED WORDS" screen with a password of 24 characters (name table rows 20 and 22);
  START there continues from the same stage's start. `area_lost` (`$C0A0`) first puts the record back
  (`$EADA`: `$013E-$0155`, containers and health from `$0157-$0171`) and sets health `$0F` (`$C44B`), which
  the health bar cuts back to the cells. How it looks: health out without a bottle (`$DAA1`) sets `$0721`
  bit 6 and `$0725` = `$20`; `$CC94` holds pose `$18` (of `$C6C5`) while `$0725` counts down, then Pit
  falls 2 lines a frame to `$F8`; then `$CCB3` (falling out, y >= `$E8`, comes there at once): with a
  feather he flies, else he is hidden, `$AB` = `$40`, the tune and 96 frames. On the ST `V_PITDEAD`
  (positive: the hold, then the fall; -1: the end, which `frame_end` takes) in `pit_update`, `POSE_DEATH`.
- **The record** (`$0157-$0171`): taken when a stage ends, after the corridor (`$EAC1`, bank 2 `$80B5`):
  `$013E-$0155` (weapons, totals, hearts, debt, card, hammers, feathers, bottles, strength, treasures), the
  containers and health. Both `$EAC1` and `$EADA` first clear `$0131-$013D` (`$EAF3`: score, skill, the god's
  flag `$0137`, the torch, the pencil: they last one stage). Health is kept from one stage to the next.
  On the ST `V_SNAP` with `rec_take`, `rec_back`, `rec_new` in `password.s`.
- **The password** (fixed bank `$C8A1`): `save_slot` (`$C38A`) keeps the 27 bytes from `$0157` (weapons
  and items, containers `$0170`, health `$0171`: 26 zeros and `$0F` in a new game) at `$600D`, the area at
  `$6028`, the stage at `$6029`. `$C9A0` packs `$600D-$602A` into 17 bytes at `$6061` (with
  (`$26` + `$14`) & `$0E` as a random nibble), `$C975` adds them up (low byte last, high nibble into
  `$606A`), `$C8C6` spreads the 18 bytes into 24 characters of 6 bits (`$6031`, two zero bits after every
  six, by rotating the whole row through carry), shown through the table at `$CA88` on name table rows 20
  and 22 from columns 9 and 17. On the ST in `password.s`; checked against the NES's own routine on 20
  random records (in py65) and the ST's against that (`--defsym PWTEST=1`, a check build that writes one
  password to `C:\PW.BIN`; `PWSCREEN=1` opens the screen at once). `tools/password.py` makes and reads
  passwords as the NES does (`encode 2 1 12=64` is 1-2 with 100 hearts); a password from it typed on the
  NES's entry screen starts there.
- **"ENTER SACRED WORDS"** (bank 1 `$A171` on, the NMI's `$A5A9` each frame; `$B1` = 2): the 64 characters
  in a grid (rows 15-25, columns 4-26, 12 a row), the words on rows 7 and 9 (columns 9-14, 17-22). The grid's
  cursor `$0703` and the place `$0702` are sprite tile `$0A` (palette 1, behind the background), both
  blinking every 8 frames (`$A9BC`). `$A892`: right/left step (64 round), down/up a row of 12 (not past the
  grid); `$A8FE`: A writes the character into `$6031` + place and its tile, and moves on; B moves back (24
  round); `$AA34` repeats held keys after 48 frames, then every 7. START or SELECT: `$ABC6` gathers the 24
  characters' six bits into 18 bytes (`$ABD0`), unpacks them (`$ACB7`) and checks the sum (`$AC36`); right:
  `continue_load` (`$A109`; a record of area 2 stage 0 is cleared first, `$A1E7`), with health `$0F`; wrong:
  "ERROR!TRY AGAIN" (`$AC98`) on name table 2, row 16, column 8 for 128 frames, then the words as they
  were. On the ST `pw_entry` in `password.s`: `make_w1.py` keeps rows 3-27 of the NES's screen (run into it
  from power-on, `build/entry.pkl`); Return is START, Backspace B, fire or Space A, Esc back to the menu; areas
  2-8 are taken (a fortress's or the sky world's at stage 0); only 1-1's record is cleared first, as `$A1E7`.
- **The title** (area 0, bank 1 `$A05A`; its NMI `$A577`): name table 0 ("PUSH START BUTTON" on row 15) above
  name table 2 (the logo and clouds), 480 lines in a loop; `$A209` moves `$FD` one line on even frames once the
  frame counter has passed 127, and at 240 starts the other table and clears the counter (held 128 frames at
  each top); the sparkle on the logo (`$A5CA`/`$A602`, tiles `$92 $94 $93 $AE`, palette 1, behind the
  background) moves with the picture. START: the menu. On the ST in `title.s`: `make_w1.py` keeps the 480
  lines (sparkle drawn in, and the port's credit `PORT_CREDIT` on name table 2's row 20 in World 1's
  font, with "(C)1986 Nintendo" moved down to row 21) as tiles, packed, unpacked into `stage_buf`; the four scroll buffers hold it as a
  stage (two-line steps); fire, Space or Return goes on, Q leaves.
- **The menu** (area 1): START on name table row 12 and CONTINUE on row 14 from column 13; the cursor is
  sprite tile 9 at x 80 beside the line, moved by SELECT (up and down do nothing); START picks. CONTINUE
  with a slot saved this power-on goes on from it (`continue_load`, bank 1 `$A109`); with none it opens
  "ENTER SACRED WORDS" (see below). The ST shows the menu only at start, so its CONTINUE always opens it. On the ST (`menu` in `password.s`) up/down move it, fire, Space or
  Return pick, Q leaves. The menu first empties the sprites' save slots: moving the cursor put back what
  the stage's sprites had covered (a piece of 1-1's door on the black screen).
- **Score and skill** (`score` `$0131`, `skill` `$0134`, 3 bytes, low first; held at 9,999,999): an enemy
  ended adds the points of its hearts' worth (`$7E30[type]` through `$E2E5`: under 3 -> 100, 3-4 -> 300,
  5-15 -> 500, 16-31 -> 1000, 32-63 -> 2000, 64-127 -> 4000, 128+ -> 8000) to both (`$E319`, `$E328`); a
  heart taken (`$DE04`) gives 1, 5 or 10 hearts (`$DE79`: worth under 3, 3-4, 5+) and its worth's points to
  skill; each arrow costs 10 skill (`$D3EC`), each hurt 300 (`$DA99`), not below 0 (`$E36F`). The score
  corridor and the end of a world use them (`total_score` `$0144`, `total_skill` `$0147`). On the ST in
  `score.s`; the tests compare both.
- **The score corridor** (bank 6 `$9183`, state in `$0724`): set up by `$91B7` with Pit on the ground at
  (144, 8) and the frame counter running on (it stops during the 8 black frames); Pit walks with his own
  movement (`$16` = right) and drops off the doorway step. At x 128 (`$91DD`) a frame without moving, then
  he stands with up held (A pressed when `$14 & 31` is 0) while the tally runs (`$91E8`, `$9307`: steps in
  `$0760`/`$0761`, the chunk `$0766` of `$EAA8`): the score goes into `total_score` 100 a frame, then 10,
  then 1 (`$9360`, numbers redrawn by `$9411` on NT rows 7 and 8, 7 digits from column 17); then
  `$921F` moves skill into `total_skill` at once and works out the containers (`$0767`: 20,000, 50,000,
  100,000, 200,000 of `total_score`); if they grow, `$9458` sets `$04E2` = `$0D`: the chambers' text writes
  "POWER UP!" on name table 2's row 14 from column 13 (about 80 frames), and when it has ended
  `health_bars` takes them. At x `$F8` (`$91AA`) Pit is put at 255 and a frame later the next
  stage starts. The words are background tiles on name table 2, rows 7-8. On the ST in `corridor.s`; a
  check build (`--defsym CORRTEST=1 --defsym FCSET=254`, a score of 12,345 set) writes Pit's y, x and the
  low bytes of score and total to `C:\CORR.BIN`, which matched the NES for all 464 frames (a total of 49,900:
  the containers grow, so this covers "POWER UP!"; `FCSET` is the NES's `$14` at Pit's first corridor
  frame minus one).
- **Doors**: the chamber doors come from a table in the fixed bank at `$F001` (via `$7F56`; entries stage,
  screen, position, door); the game writes `$50` at the position and the door number (`$20-$2F`) one row
  below. Pit goes in when a side sample (`$04D5`/`$04D6`) is `$2x` (`$CD5C`). The stage exit is door `$29`,
  in the stage data at row 10, column 14 of the top screen of every World 1 stage.
- **Chambers** (doors `$20-$27`): bank 6 `$8075` keeps the door in `$3B`, sets `$3A` = 1 and gives skill the
  points of 3 (`$E328`); `$8028` runs `$3B & 15`'s handler (`$20`/`$21` `$8052` the treasure chamber with its
  pots, `$22` `$867E` the same room with enemies, `$23` `$8791` "CAN YOU ENDURE...", `$24` `$8A5B`, `$25`
  `$8B3D` a shop "MAY I HELP YOU?", `$26` `$8FF4` the black market "WHAT DO YA SAY!", `$27` `$90C4`: the hot
  spring, which is only the room: its state 8 (`$90DF`) runs Pit, the door and the arrows, and the map
  does the rest (World 2's room `$B7DB` has healing blocks; a `$27` poked into World 1 shows the training
  room's screen, whose two holes harm); `room27` in the tests (`HEALTH=30`: Pit stands in a hole, jumps
  out and leaves by the door) matches; 8 and up the score corridor). States in `$3A`: 1 for 48 frames (fade out), 5-7 (`$8191` keeps camera and Pit in
  `$04DA-$04DF`, builds the room, Pit at (153, 200) facing left; 57 frames), 8 the room, until a side
  sample is the room's door `$21` (`$80DB`); 64 frames later the stage is back with Pit where he was, the
  door he used shut (`$8333`: `$51` over `$52`) and the enemies gone. The room is the second of a pair of
  screens (`$8208[door & 15]` into the list at `$7BF6`; the first is the corridor), coloured by the
  palette at `$7DA7`; World 1 has two rooms (`$77C5`, `$7810`). Seen by poking `$20` into the map beside
  Pit; `tools/make_room_state.py ext/KidIcarus.nes NN` makes `build/w1_roomNN.pkl` that way (and with
  `--cdl` logs the room's code for the disassembly). On the ST in `chamber.s`: a room is shown as
  the fortress's rooms are (see there): drawn once into buffer 3, copied to 2 and 0 (their rings moved by
  `V_BOFF` so that all three windows are screen addresses) and to 1, the clean copy the sprites are put
  back from (`room_copies`, `room_turn` in `fortress.s`; the words by `room_text` in `shop.s`); the three
  are shown in turn and the sprites drawn in one that is not on screen, so nothing races the beam and a
  late frame costs only its own lateness. (First the rooms had two buffers at display lines 48 and 50:
  the picture shook by 2 lines every frame, and a frame over a VBL waited a whole one, so the enemies'
  chamber with all eight flying ran at 30 pictures a second; now 60.) `tools/room_test.py` compares a
  room on both machines (see the file; its variables: HEARTS, HEALTH, SKILL, CARD, STATE, FCADJ, CHAMST).
- **The treasure chamber** (`$20`/`$21`): `$8362` puts eight pots in the object slots `$0760-$07DF` (16 bytes
  apart: y, flags, timer, x) at World 1's places (`$83C7`: y in the high nibble + 9, x in the low * 16 + 5),
  flags ((slot + `$26`) & 7) | `$80`: the content in the low nibble (0-3 a heart worth 5, 4 the god, 5-7 a
  hammer `$014F`), timer `$C0`. Each frame (`$83D7`, after Pit and the arrows): an arrow touching a whole
  pot (`$D994`) goes; with 5 hearts or more the pot breaks for 5 hearts and 500 skill (`$DE8A`), and the
  eighth to break holds an item instead (`$846D`, by `$EF`: 8 bottle `$0151`, 9 feather `$0150`, 10 barrel
  (`$0151` + `$40`), 11 card `$014E`; no second barrel or card). A broken pot puffs (`$4A` 9 frames, `$5A`
  8, `$4B` 8) and shows what it held; Pit touching it takes it and every whole pot goes (`$8607`). When
  every timer is out the room ends (64 frames). The god ends it too: 255 frames still, then only the god
  stays for 64. `$EF`/`$F0` are the sound code's random bits (bank 4 `$A25F`, once a frame: rotated right
  as one, bit 1 of each xored in); the ST keeps its own. These items sit below `$0157`: the password does
  not keep them.
  `FCADJ=1 tools/room_test.py 20 274 room20 520 1`, on a state made with `make_room_state.py ... 20
  --idle 270` (274 room frames; the other rooms' states have 4) (FCADJ: the frame counter as the NES's, which the
  steps' sound goes by): all 497 frames match (breaking a pot with a heart in it, taking
  it). `FCADJ=1 CHAMST=0x80 tools/room_test.py 22 4 room22 700`: the enemies' chamber matches for 700 frames
  but the first few (the test's start).
- **The enemies' chamber** (`$22`, `$8699`/`$86A5`): eight enemies of type `$68` in the slots `$0760-$07DF`
  (y `$F8` until they come). Each comes once: when the frame counter & `$7F` is its slot * 16 (`$8800`) at
  the table `$8854` plus (`$26` & `$3C`) / 4 down and `$26` / 16 across, target `$884C[$26 & 7]`; puffs in
  for 24 frames (`$88A7`, poses `$30`-`$32`); then flies between x `$30` and `$D0`, lines `$30` and `$C0`
  (`$8762` with `$C76D`/`$C78D`), hurts by touch (`$DA41`), pose `$40`/`$41` (the same tiles mirrored) by
  frame counter bit 3; one arrow sends it to `$DD9D` (no points). Pit's hurt counter is cleared on the way in.
  The room only ends by its door. `$DD55`, the big end's removal, also clears x and the target.
- **The random byte is not computable**: `$EB59` runs in the loop that waits for the NMI, so `$26` changes
  as often as the CPU is idle; the room test takes the value the room's code read (hooked at `$8827`), and
  `pit_test.py` gives the ST the value the NES had at the end of the frame before (a frame's logic reads that).
- **The chambers' text** (bank 6 `$95D4`): `$04E2` = a script number (1-13, pointers at `$9702`); a character
  every 8 frames; `$FE` lo hi sets the place (`$20C8` row 6, `$2108` row 8, column 8; `$28xx` when `$3A` >=
  `$10`), `$FC` n waits, `$FD` n lo hi copies n characters from RAM, `$FF` ends; `$04E2` >= `$F0` clears the
  two lines. 1 "GLAD YOU CAME", 2 "CAN YOU ENDURE THIS HARSH TRAINING?", 3 "YOU WEAKLING!", 4 "WELL DONE! TAKE
  YOUR PICK.", 5 "MAY I HELP YOU? WE HAVE EVERYTHING.", 6 "I GUESS I CAN'T WIN!", 7 "GO ON! WHO DO YOU THINK I
  AM?", 8 "THANK-YOU VERY MUCH.", 9 "WHAT DO YA SAY! TRY BUYING FROM ME.", 10 "OK KID, I'LL LET YOU HAVE IT ON
  CREDIT.", 11 "HA,HA,HA, THANKS A LOT.", 12 "LET ME REMOVE THE EGGPLANT CURSE.", 13 "POWER UP!" (the corridor's
  80-frame picture). The room's own code runs after it each frame, so a state waits for `$04E2` = 0; the NMI
  clears at once. On the ST in `shop.s` (`text_step`): the characters go into a grid of NES rows 6, 8 and 14
  (`V_TXG`), and `r_show` draws the places that differ from what each room buffer holds.
- **The shops** (`$25` `$8B3D`, `$26` the black market `$8FF4`): state 6 (`$8B5D`) picks the kind (`$04EB`: the
  black market 5, else the random byte & 3, 3 as 2; 3-4 are the fortresses'), its three items (`$EFC5`, or per
  weapon owned `$EFD4`/`$EFD7`) and prices (`$04F1`, tens as two digits: `$EFDA[(item-5)*3 + $04EC]`, the black
  market `$EFEC`/`$EFEF`); the NMI writes them on row 14, columns 9, 14, 19 (`$8F4A`). State 8: the welcome
  (5, or 9) with Pit still, the keeper (pose 2, `$9C`) at (88, 120), the items at (136, 88/120/156) (`$89CC`).
  State 9: Pit moves; touching an item while all three are there (`$D9BE`: |dy| < 12, |dx| < 8: he has to
  jump) buys it if the hearts reach (`$8D2B`, `$8E03`: 0-2 weapons, 4 barrel, 5 chalice: health + 7, 6
  bottle, 7 hammer, 8 feather, 9 torch, 10 pencil; points to skill); the black market sells on credit with
  the card and no debt (`card_debt` `$014C` = the missing hearts, hearts 0). Then the other items go (each
  checks that all three are there), `$0724` = `$80` counts every 4 frames: the shop says 8 at `$90`, clears at
  `$D0` and restocks with a new kind at `$F8`; the black market says 11 (10 on credit, and skill loses the
  points of 16) and sells nothing more. Haggling (`$8C5E`, the second pad's A and B: the H key on the ST) once
  a visit: after 16 frames 6 or 7, then the price row is `$EFF2[world*5 + strength (4 at most)] + 1`: World 1
  with strength 0 dearer (2), else cheaper (1). On the ST in `shop.s`. `HEARTS=500 FCADJ=1 CHAMST=0x80
  tools/room_test.py 25 5 room25 700` (and 26, and `CARD=1 HEARTS=100` for credit) match the NES frame by frame
  (`$04EB` from the state is given to the check build: `CHAMKIND`).
- **The training room** (`$23`, `$8791`): state 6 puts eight enemies of type `$08` in `$0760-$07DF` (hit points
  `$7E20[1]` by `$7F3E`); 8: "CAN YOU ENDURE..." with the god (pose 3) at (88, 120), Pit still; 9: `$0726` = 60,
  one off every 32 frames; the enemies come as the enemies' chamber's (`$8800`, `$88A7`) but fly on their first
  course (`$DBF8`, no steering), go at the edges (`$DD40`), hurt by touch, flash after a hit that leaves hit
  points (`$DCE1`: lethal hits do not write the hit points back), end by `$DD9D` and come back again, as type 0.
  The door or the time's end: state 10, "YOU WEAKLING!" (time left: Pit held still, then the end) or "WELL
  DONE! TAKE YOUR PICK." and the three weapons at (136, 88/120/156); touching one gives it (`$8A13`, the points
  of 16). On the ST `train_frame` in `shop.s`, states 20 and 21 for the NES's 10 and 11 (10 is the ST's end).
  `HEALTH=40 FCADJ=1 CHAMST=0x80 tools/room_test.py 23 5 room23 2700` matches the whole room.
- **The god's chamber** (`$24`, `$8A5B`): with skill 10,000 or more, strength under 4 and `$0137` clear (set
  then; cleared at each stage's end by `$EAF3`), the points of 16, "GLAD YOU CAME, PIT HERE, TAKE THIS!" and a gift at (136, 120): touching
  it raises strength (5 at most). Otherwise an empty room. Strength sets an arrow's harm (`$DD0E`: 1-6) and Pit's
  colours (`$C3E0`: 4 at most; colours 1 and 3 from `$C409`, the nearest of ST colours 0-7, made by `pit_recol`
  as the hurt palettes are). `tools/make_room_state.py ... 24 --skill 10000 --out build/w1_room24g.pkl`
  and `STATE=build/w1_room24g.pkl FCADJ=1 CHAMST=0x80 tools/room_test.py 24 5 room24 600` match.
- **Healing and harming map numbers** (`$CF9E`, in Pit's frame): the sample `$04D5` in `$38-$3F` gives one
  health every 32 frames up to the cells' top; `$30-$37` takes one every 32 frames even through the hurt
  counter (the training room's right side has them). On the ST `health_tiles` in `pit.s`.
- **The sacred treasures' switch** (each frame, `$E195`/`$E4BB` then `$C453`): `weapon_kind` (`$0141`) lists
  the weapons had (number + 1; `$90`/`$A0`/`$B0` + state while lost); a weapon works (state 2) while health
  reaches `$0F`/`$17`/`$1F` for its place in the list, else 1 when Pit has no containers; `weapons_on`
  (`$A5`) gets a bit per working one. On the ST `weapons_frame` in `shop.s`.
- **The weapons' effects**: bit 1, the sacred bow: arrows have a range of `$7F` (`$D407`; 16 in fortress chambers,
  `$3A` >= `$10`) and move 4 pixels (`$D709` + `$10`); done on the ST, `bow.txt` (`--poke 13F=1,A6=27,AA=3`) matches.
  Bit 0, the fire arrows (`$D419`/`$D482`): on a shot's first frame a flame in the first free of `$0740`/`$0744`
  (to the side at y - 8, x - 8 to the left; up from y - `$18` with its turn at `$40`; the second slot aims the second
  arrow again); each frame after the arrows (`$D763`) it goes with its arrow or at the edges, else wiggles by its
  turn's quarter (`$D838`: 4 lines and 2 pixels, the turn + `$10`) and moves as its arrow (`$D7EA`); `$D9C8` tests
  the flames as arrows; with no flame flying one shows beside Pit (`$D797`). Bit 2, the crystals (`$D8EF`, after
  Pit's frame, with his line after the camera): two at steps 0 and 12 of `$D948` around Pit, one step every second
  frame; each enemy tests them after the arrows (`$DA1F`) and a hit is an arrow's hit that uses nothing up;
  `$D4DA` clears the flames and crystals not working. On the ST in `pit.s` (`flame_shoot`, `flames`,
  `crystals`), hits through `hit_all` (`enemies.s`); the test logs flames and crystals too: `pit_kill.txt
  --poke 13E=1,A6=27,AA=3` (fire), `--poke 140=1,A6=31,AA=3` (crystals) and the jumper with all three match.
- **The pause screen** (START in a stage, `$E1EA`; `$E3A9` draws it from the script at `$E6AA`, `$E41F` the
  sprites): TOTAL (`total_score`) and SCORE on name table rows 4 and 6 (7 places to column 18), HEART on row 8
  (to column 15), STAGE w-s on row 13 (columns 25, 27), the counts on row 24 to columns 6 (bottles, `$013C`),
  11 (hammers), 16 (feathers). Sprites: the health cells at y 79 from x 104 (palette 1, as the status), strength
  + 1 arrows (5 at most) at y 95 (`$E62A`); the weapons in `weapon_kind`'s order at x 44/64/84, y 135, the
  list ending at its first 0 and lost ones (`$90`+) skipped (`$E534`): state 1 takes the pictures of `$E647`,
  anything else the next three (in a fortress chamber, `$3A` >= `$10`, always the first); card, hammer,
  feather, torch, pencil and bottle from `$E5EA` when their byte is not 0 (`$E43F`); with `$0151 & $C0` the
  barrel (`$E61A`) over the bottle. The sacred treasures (`$E5A0`, table `$E67A`: 6 entries of 8 bytes) are
  at y 135, x `$7C`/`$90`/`$A4`: a ball for each of `$0153-$0155` that is set, and in the sky world the
  shield, arrow and wings (entries 3-5, from the sky's CHR); on the ST pictures 23-26 of the pause pack,
  drawn from `V_SNAP+21..23` (`p_sprites`). `make PAUSESHOT=1` (with `START_SKY=1` for the sky's) matches
  the NES's screen.
  On the ST in `pause.s`: `make_w1.py` keeps rows 2-26 of the NES's own screen (run into it from 1-1), its
  colours and the pictures built from those tables; `make PAUSESHOT=1` is a check build that opens it at
  frame 30 with things had (matches the NES with the same pokes).
- **Pit's death in a room**: with health out and no bottle `$0721` gets `$40` and no enemy touches him any
  more (`$DA4C`); he is held and falls out as in a stage, the tune of his end starts and 96 frames later
  "SACRED WORDS" comes. On the ST `r_dead` in `chamber.s` does the wait and the tune in the
  room and the frame loop goes on to the password screen without showing the stage. (It used to leave
  the room the usual way, where `stage_objects` clears the flag of his end: Pit was back in the stage
  with no health and played on.) `make START_DOOR=0x22 START_HEALTH=1` is a check build that starts in that
  chamber with one health.
- **Camera** (bank 2 `$9411`): while Pit is above line 128 the camera moves up one line a frame and Pit down
  one, until the stage's top. It never moves down. `$FD`/`$1A` count the camera down.
- **The fortress** (area 3 = stage 1-4, bank 5; decoded in `tools/fortress.py`, which says where each table is):
  bank 6 `$98D0` copies `$0F00` bytes from `$B0F9` to WRAM `$7000` (fortresses 2, 3: `$B3ED`, `$B6C1`). Rooms
  8 a row (`$46`, 64; `$40` and over: out), two bytes each at `$70AF`: the layout (low six bits, `$916F`) and
  which sides are open (`$955F`: bit 0 the top `$2E $2F`, 1 the right door `$2A`, 2 the floor `$68 $69`, 3 the
  left door, from bank 5 `$95C3`); a layout is a World 1 screen (`$7027`, chunks `$707B`, metatiles bank 5
  `$A30E`), built into `$0500`. The CHR is World 1's. Pit's own movement is the stage's, but the map is sampled
  through `$8B0B` (row (y - 2) / 16; below the map or above line 2: empty) and there is no camera (`$7F0C` is
  `rts`). Bank 5 `$98B5` is Pit's frame: a side door (`$04D5`/`$04D6` = `$2A`) goes to the room right (x 128 and
  more) or left; up held at line `$20-$27` with `$2F`/`$2E` beside him climbs out of the top (state 3,
  `$986C`: 8 frames still, then a line a frame to line 4); down held with `$69`/`$68` under him drops 8 and
  climbs out of the floor (4, `$9899`, to line `$D0`); poses `$70`/`$71` by frame counter bit 3. Going out
  (`$9531`: the frame counter goes on two that frame) holds for 47 frames (`$3A` & 15 = 2, the fade `$E173`),
  then `$911A` builds the room (5 lag frames, Pit at (248, 0)) and `$9807` puts Pit in by `$47`, the way he
  left (`$9827`: y, x, state, x speed; from the top state 5 down to line `$28`, from the bottom state 6 up to
  `$AA`). Health is not cut by falling: the floor is solid. The fortress reads the pad before its logic: a
  state's first frame is the only one late. The bow's range is 16 there. The status words are name table 2,
  rows 25-26 (`$91C0`). There is no fade to see between rooms: the going-out state runs `$E12F`, which
  writes Pit's three colours in the palette copy (`$03A1-$03A3`), and the fortress's NMI puts them back
  each frame (`$C3E0`); the picture just stands still for 47 frames.
  On the ST in `fortress.s`: `make_w1.py` packs the 35 blocks and each room's map of blocks (the map numbers
  come from `fort_mt`); a room is a stage of 15 rows with the camera at -2. 1-3's corridor leads there; `make
  START_STAGE=3` starts there (`START_ROOM=0x0B` in that room).
  **The fortress's picture** (`fort_draw`, `fort_show`): the camera never moves, so the room is drawn once
  into buffer 3 (`fort_view`, 6 VBLs) and copied into buffers 2, 0 and 1 (about 10 VBLs a room in all).
  That is only for the first room. Going from room to room the picture stands still for 47 frames
  (`fort_show` draws nothing from the frame after Pit's last), and meanwhile `fort_pre` (end of
  `fortboss.s`) makes the next room a step a frame (`V_FPRE`, about 18 frames): its blocks unpacked,
  buffer 1's window black, 20 lines a frame drawn into it, its status, words and centurion, then it is
  copied into the two of 3, 2 and 0 not shown (`V_FPX` is the one shown). `fort_room` then skips the
  unpacking and the drawing, and `fort_pdone` copies the room into the last buffer: the room's change
  loses no frames (it lost 10). The words of a shop or the hospital stop for those frames if Pit leaves
  while they are still coming.
  Buffers 3, 2 and 0 are shown in turn: each frame the sprites are taken off and drawn in the one that is
  neither on screen nor waiting to be, so nothing waits for the beam and a late frame costs only its own
  lateness (`V_BOFF` moves buffer 2's lines 2 and buffer 0's 6 down in their rings, so that all three
  windows start on a screen address; `window` and `render_line` add it). With two buffers a late frame had
  to wait a whole VBL (the buffer it would draw in was still on screen): a full room ran at half speed.
  Buffer 1 stays clean: `fort_restore` puts back what the sprites covered from it, and `draw_sprite` saves
  nothing (`V_PRIS`), which is a sixth of a sprite's cost; a save slot then holds only lines and address,
  so a picture may be any height, slots need no order, and the third buffer keeps its records 8 bytes into
  the first area's slots (`V_SLOFF`). Anything drawn into a room later goes into all four: the margin's
  status, the status row (`f_status`), the words (`fort_text`), a map row after a statue is broken
  (`V_FRD`). Outside the fortress sprites are put back from the highest slot down, so there a sprite drawn
  later over another must have the higher slot. Tests (`pit_test.py`
  with a fortress state gives the ST the NES's input per finished frame): `fort_walk.txt` from
  `build/f1_start.pkl` (through a door into `$1C`), `fort_down.txt` from `build/f1_r1d.pkl` (down through
  `$1D`'s floor), `fort_up.txt` from `build/f1_r25.pkl` (up through `$25`'s top), `fort_fly.txt` from
  `build/f1_r1c.pkl`, `fort_shoot.txt` from `build/f1_r1d.pkl`, `fort_wiz.txt` and `fort_wiz2.txt` from
  `build/f1_r0b.pkl`, `fort_hosp.txt` (`f1_r16.pkl`), `fort_swords.txt` (`f1_r0a.pkl`), `fort_hammer.txt`
  (`f1_r1d.pkl` with `--poke 14F=3,728=7F`), `fort_boss.txt`, `fort_boss2.txt` (`--poke 156=3,6B=12`: three
  centurions) and `fort_boss_end.txt` (`--poke 6B=1`: his end) from `f1_r37.pkl`, `fort_shop.txt`
  (`f1_r04.pkl`, `--poke 14A=FF`), states by `tools/make_fort_states.py`; all match the NES frame
  by frame, enemies included (`--no-enemies` leaves them out on both). In the boss's room the test also
  compares the second fireball, the boss's whole slot, his health, the burst's round, radius and pieces
  out, and the centurions' arrows; in a shop the ST takes the kind (`$04EB`) and `$3A` from the state. `--avi FILE` records the ST's run, every frame (not fast-forwarded): look at it after
  anything that draws (the comparison does not see the picture).
  `--film DIR` keeps the NES's picture of every finished frame, the ST's recording and its frames' VBLs,
  and `tools/side_by_side.py DIR OUT.mp4` makes a film of the two playing the same script side by side
  (the ST's frame is the AVI frame at its VBL plus an offset found by comparing the pictures).
- **The fortress's enemies** (bank 5 `$82C4` places them when a room is built, `$82EC` runs them after Pit and
  the arrows, but not on the frame Pit leaves, `$931F`): the room's byte at `$712F` gives the kind in the high
  nibble and a list in the low. A room's build first clears `$0700-$07FF` (`$EF02`: zeros, `$F8` in every
  fourth byte), and the placing comes a frame later. The slots are `$0760-$07DF` (8 x 16 bytes); the hit
  points (`$7221`), hearts' worth (`$7232`) and damage (`$7243`) by type / 8 are the fortress's own (on the
  ST `V_ETAB` points at the stage's or the fortress's tables). Kind 1/2: eight flyers `$48`/`$50` as the
  enemies' chamber's (bank 6 `$87E5`, `$8800`, `$88A7`) with hit points and points (`$83CC`); 3/4: four walkers
  `$38`/`$40` (`$8605`) placed by `$716F` (4 per list), walking ledges and turning at walls, edges and x
  `$F0`/8 (`$8669`); 0, 3, 4, 5, 6: the snakes (`$831C`): while none is there slot `$C0` probes at y =
  frame counter * 16, Pit's x for a jar (sample `$04D5` = `$6F`), keeps it in `$04E0`/`$04E1`, and each of
  the four 8-byte slots `$C0-$D8` appears there in its quarter of 256 frames, then runs as a stage snake;
  6: the eggplant wizards (below);
  5: the swords (below); `$F`: the boss (`$7000` is `jmp $A800`, `$7003` `jmp $A801`: bank 5). The pictures
  are poses at `$7254` (4 sprites each). The statues (`$71BD`: room and kind, position; map numbers
  `$6A-$6D`, palette 3) are put into the room by `$960E` and are solid; the hammer breaks them (`$93EF`).
  On the ST in `fortobj.s`; `fort_fly` (room `$1C`) and `fort_shoot` (`$1D`) match the NES, enemies included.
- **The eggplant wizards** (kind 6, bank 5 `$838A`: the eggplants `$87C4`, the wizards `$874E`, the snakes):
  two wizards of type `$68` in slots `$60` and `$80`, placed by `$71B3` (two per list; hit points 10), walkers
  by `$8669` in poses `$20-$23` of `$C4CD` (16 x 24; +1 not going left, +2 while frame counter bit 4 is
  clear). Each has an eggplant in the second half of the next slot (`$78`, `$98`: type 8, timer in byte 6):
  whenever it is free and the wizard alive it starts at the wizard's x, 16 lines up, x speed `$40` towards
  Pit's side (`$B0` left), timer `$80` (`$A0` when bit 6 of `$26` is set); each frame (`$8849`) the timer
  goes up 2 (from `$F8` to 8, then up to `$78`) and its high nibble is the y speed, so it rises and falls;
  gone at y `$F0` or x `$F8`; drawn as tile `$A8`, palette 1. Touching Pit (`$DA41`: hurt, damage
  `$7243[1]`) sets `pit_eggplant` (`$6F`) and the eggplant goes. **Pit as an eggplant**: no shooting
  (`$98CD` skips `$CF80`), his arrows go each frame (`$9312`), and `$99AA` swaps the tiles of his top
  four sprites for the eggplant (`$35-$37`, palette 1; facing by his x speed's sign; with down held it
  sits a row lower and his legs are blank). `$92DD` clears it when the fortress starts.
  On the ST in `fortobj.s` (`f_wiz`, `f_egg`, `draw_egg`); `fort_wiz` and `fort_wiz2` (from
  `build/f1_r0b.pkl`: the room number poked while Pit goes through the first room's door) match the NES.
- **The hospital** (room `$16`: layout byte `$70AF` = `$15`; `$931C` runs `$933E` there instead of the
  enemies): only for an eggplant: bank 6 `$8BBF` shows the nurse (pose `$16` of `$C667` at (88, 120), slot
  `$60`); `$0724` 0: text 12 starts ("LET ME REMOVE THE EGGPLANT CURSE.", name table 2's rows 6 and 8, shown
  2 lines lower) and `$0724` = 1; once the text has ended and Pit is left of the middle, he is cured. The
  text runs each frame before the room's code (`$92C3`). Layout `$16` (rooms `$04`, `$1F`) is the fortress's
  shop (`$8B92`, then state 6 `$9369`): see the fortress's shop below. On the ST `f_hosp`, `fort_text` in `fortmore.s`.
- **Kind 5, the swords** (`$88C9`, slots `$60-$90`, type `$70`; byte 2 the direction 0 up, 1 down, 2 left,
  3 right; byte 6 the length): a slot starts when (slot - `$60` + frame counter) & `$7F` is 0, at its place
  of `$7193` (per list four of place, direction: y high nibble + 4, x low nibble * 16 + 4); the length
  grows a pixel a frame to 32 (state 1), shrinks again (2), then `$DD55` takes the slot away. It hurts Pit
  without pushing him (`$DA8B`) when its length crosses him (`$8A1D`: his x - 4 to x + 8, y - 19 to y + 8,
  or y - 8 with down held). Drawn by `$C667` poses `$10-$13`: a tip and three shafts spread along the
  length, palette 2, behind the background. On the ST `f_k5`, `draw_swords`: one picture of tip and shaft,
  drawn before Pit, then the base's block copied again from the clean buffer (only the base's own block
  hides the sword; other background does not).
- **The hammer** (`$3C` = in hand): `$909D` SELECT with hammers (`$014F`) toggles it (Return on the ST);
  in hand, `$D698` runs `$D62C` instead of the arrows: the first arrow slot is the hammer (flags `$80`),
  held up at (y - 22, x -/+ 6) or, while its byte 2 counts down from 16 (set by B, `$D3AC`, not in the
  aiming poses), swung at (y - 8, x -/+ 16) by the sign of Pit's x speed. Enemies test it only when the
  count is 4 (`$D9E1`), harm 5 (`$DCDD`; the boss too, `$AB31`), and a hit uses a hammer up (`$DA0D`; none
  left: `$3C` = 0). `$93EF`: with the count 1-7, a statue (`$6A-$6D`) at the hammer's (y + 6, x + 4) goes
  from the map and the picture, a hammer is used, `centurions` (`$0156`) goes up, and slot `$A0` gets
  flags `$80` (`$6A`, `$6B`: a centurion), `$90` (`$6C`: a drink, pose `$36`: Pit's health is 7 when he
  touches it) or `$A0` (`$6D`: pose `$3A`, and 10 hearts are lost); all World 1's are `$6A`. `$94AB` runs
  the slot: a puff for 24 frames (`$4B`, `$5A`, `$4A`), then the centurion flies up and away by `$DBF8`
  (target `$A7`/`$A8`, poses `$64-$67`), gone above line 4. On the ST in `fortmore.s`.
- **The map** (`$89CE`, slot `$50`): in room `$71BB` & `$3F` at place `$71BC` (room `$1D`, (160, 208)), pose
  `$63`, until Pit touches it: `$013D` = 1 and `$71BB` = `$FF`. **On the pause screen** the map is name
  table rows 4-11, columns 20-27: bank 5 `$9274` fills it with tile `$7A` when the fortress begins, and at
  each room built `$9239` writes tile `$13` at the room's place if Pit has the pencil; its palette (1) is
  black until the map is had (`$E240`: `$0395-$0397`), then `$2A $17 $07`. With the torch a sprite (tile
  `$0A`, palette 1) at x `$A0` + 8 * column, y `$1F` + 8 * row marks Pit's room on frames with bit 3 clear
  (`$E29E`), map or no map. `$013A-$013D` (torch, pencil, map) are cleared with the score at a stage's end
  and at death (`$EAF3`). On the ST `V_VISIT` (a bit a room), `p_map` and `p_torch` in `pause.s`; `make
  PAUSESHOT=1 START_STAGE=3` shows it with rooms marked.
- **The fortress's shop** (layout `$16`: rooms `$04`, `$1F`; `$9339` calls bank 6 `$8B92`, then state 6
  `$9369`): the stages' shop with Pit free to move. Every room's state 4 (`$92EF`) picks a shop's kind
  (`$8B5D`: in a fortress 3 or 4, `$8B86`), items and prices; the NMI writes the prices on name table 2's row
  14 (`$8F4A`). State 5: the welcome (text 5) with the items shown, and they can be bought already
  (`$8CEB`); the words done: state 6: haggling (`$8C5E`), the keeper and the items while `$0724` is 0, the
  prices; an item gone: `$0724` = `$80`, then every 4 frames a step (`$93A5`): "THANK-YOU VERY MUCH." at
  `$90`, the words gone at `$D0`, at `$F8` a new stock and state 5 again. Nothing of it runs while Pit
  climbs in or out (`$0721` & 4), and `$0724` is also his climbing counter. On the ST `f_shop` in
  `fortmore.s` with `shop.s`'s routines (`V_FPT` lent to them as `V_RTIME`), drawn by `draw_shop`.
- **The boss, Twinbellows** (kind `$F`: room `$37`; `$830D` runs the centurions `$9707`, their arrows
  `$9964`, then `$7003` = `jmp $A801`: the boss `$A812` once and his fireballs `$AA83` **twice** a frame).
  His slot is `$B8` (y, flags, target, x, x speed, y speed, timer `$07BE`). States (flags & 7): 0 placed
  at (168, 208), x speed `$FF`; 1 a frame; 2: with the timer 0 `$A935` (at x `$D8` or more back to state 1
  at x `$D0`; level with Pit's x, or right of him and under x `$20`: state 3; else the wanted x speed,
  `$20` or `$D0`, is taken only when the frame counter is 0) and `$A972` (on the floor, y `$A0` or more: a
  leap, timer `$80`, when the frame counter & `$7F` is 0 and bit 6 of `$26` clear; higher: above Pit he
  steps off, timer 1, else when (slot + frame counter) & `$3F` is 0 a leap of (`$26` & `$3F`) + `$A0`); the
  timer from `$80` up: +2 a frame, y speed its high nibble, at `$F8` it becomes 8; from 1 up: he falls
  (+2 to `$78`) until he is on a block's top line with a block under him (`$D2BF`, `$04D3`/`$04D4`).
  3: x speed `$40` until x `$D0`, then state 2 with `$D0`. Each frame (`$A85B`): an arrow's hit (`$D9C8`:
  Pit's two, slots `$40` and `$44` (the first two centurions' arrows), or the hammer) takes `$AB31`
  (strength + 1 for Pit's own arrows, else 5) from `boss_health`, removes the arrow and lifts him 16
  lines, with no move or picture that frame; else `$97F7` (a centurion within 12 lines and 8 pixels is
  struck), touching Pit (damage `$7253`: the tables' 17th entry), the move, and the picture (`$A9A6`: 11
  sprites from `$A9D3`, four poses: legs by frame counter bit 5, bit 4 in state 3; facing right when the x
  speed is not negative). **His end**: health 0 or below: state 4, 8000 points to score and skill, his
  sprites hidden; the killing arrow flies on (the routine has used the Y register: `$F8` goes to `$07FF`).
  The burst (`$9A86`, rounds left in `$0174` = 5): eight pieces (tile `$3B`, palette 1) fly from his place,
  the straight ones by a radius growing `$03DB` a frame, the slanting ones by one growing `$02BC`; a round
  ends when the first radius reaches `$20`, `$20`, `$40`, `$40`, `$FF` (`$9BA2`) or all pieces have left
  the byte's range (9, 9, 17, 17 and 57 frames). Then state 5: the treasure (pose `$68`: tiles `$38`,
  `$39`) lies there for 256 frames; then `treasures` (`$0153`) = 1 and the stage's exit (`$CAC8` with door
  `$29`: the score corridor). **Fireballs**: slots `$A0`, `$A8`, `$B0` with y speeds `$A0`, `$B0`, 0: each
  starts when slot + frame counter is 0 (and the boss alive) at his x, 4 lines above him (12 when bit 6 of
  `$26` is clear), x speed `$A0` or `$50` by his; gone at y `$F0`, x `$F8`, on a centurion or on Pit (damage
  `$7243[1]`); tiles `$3B`/`$3A` by frame counter bit 2. **Centurions** (`$96A0`): while none is in the
  room and `centurions` is not 0, up to three come in (slots `$70`, `$80`, `$90`: y 0, Pit's x), each
  counted off; each keeps a place beside and above Pit (`$9762`, `$97AA`: tables `$9793`-`$9799`, `$97D6`,
  `$97D9`) with `$DBF8`; struck (flags `$81`) it falls 2 lines a frame, upside down in palette 3, and is
  gone at `$F8`. When B is pressed each shoots from where it is, the way Pit faces (`$9982`: range
  `$80`), if its arrow (slots `$40`, `$44`, `$48`) is not flying; the third's never hits (`$D9C8` does not
  test `$48`). On the ST in `fortboss.s` (pictures: the boss as three 16-wide columns of 24 lines, drawn
  before Pit); `make START_STAGE=3 START_ROOM=0x37 BOSSHP=1` is a check build with three centurions.
  After the fortress the ST goes on to 2-1 (stage numbers on the ST: 0-2 World 1, 3 its fortress, 4-6
  World 2; 2-3 leads into World 2's fortress, which is stage 3 again with `V_FNUM` = 1; that into 3-1,
  stages 0-2 with `V_W3`; 3-3 into World 3's fortress, `V_FNUM` = 2; that into the sky world, stage 7
  with `V_SKYMODE`; after Medusa the ending, then 1-1 again).
- **World 2's fortress** (area 5, stage 2-4): bank 5's code again, with its own WRAM copy (bank 6 `$B3ED`):
  50 rooms, 21 layouts, the same kinds of rooms and enemies as the first, its own tables of hit points,
  hearts and harm, its own tiles (its CHR differs in sprite tiles `$C0-$FF` and background tiles
  `$1C0-$1E6`: `make_w1.py` takes the CHR and colours from `build/f2_start.pkl`, made from
  `tools/scripts/area_5.txt`), the map in room `$2B`, the boss in room `$2E` (`$CBC8`), his health 200
  (`$9142`: `$9117[world_kind]`). **On the ST** one code for both fortresses: each fortress is a pack
  (`FORT1.DAT`: 3, `FORT2.DAT`: 9) that begins with the rooms' table, then the fortress's own tables
  (`FH_...` in `make_w1.py`: the pictures' and blocks' offsets, the empty block, the map's place, the
  rooms' kinds, the walkers', wizards' and swords' places, the layouts, `fort_etab`, each block's map
  number, the colours), then the rooms' packs; all of that stays in the pack buffer (`PACK_RES`, now 5 KB
  for World 2's fortress) and the code reads the tables through `V_FPACK`. `V_FNUM` says which; the
  password gives area 5, and an area-5 password starts there. `make START_STAGE=3 START_FNUM=1` starts
  in it. Its status says STAGE2-4.
  **Its boss** (kind `$F`, room `$2E`; `$7003` = `jmp $B001`, after the centurions and their arrows; on
  the ST `f_boss2` in `fortboss.s`): a head in slot `$0750` (`V_H2`) and twelve pieces of body at
  `$07A0` on (4 bytes each, y twice and x twice; the ST keeps them at the NES's places in `V_LAIR`).
  States: 0 (`$B02B`): placed at (`$A0`, `$F0`) going left, the body hidden; 1 (`$B0DC`, on even frames
  only, nothing on odd ones): `$B0F2` the first piece takes his neck's place, he moves a pixel across
  (turning at x `$10` and `$E0`), the y speed (`$070E/$070F`, 8.8) grows `$40` and moves him, and at
  line `$A0` or below he bounces with -8 (`$B04E`); `$B15D` the head's picture (`$B2A8`: four poses of
  4 sprites, tiles `$C0-$C7`, palette 2, behind the background; the second pose while frame counter bit
  4 is clear, the last two going right); `$B185` an arrow's hit (`$D9C8`: `$0384` = 2, `$070C` = `$20`,
  `$B1A4` the harm as the first boss's), the centurions (`$97F7`), Pit (`$DA41`); `$B270` counts
  `$070C` down (its palette writes are no-ops); `$B083` each piece takes the place of the one before it,
  from the last, its picture there (tile `$F4`), and is tried against the centurions and Pit as slot
  `$07D4`, whose x (Pit's push) it keeps. His end: 8000 points, `$07A0-$07DF` cleared, slot `$A0` where
  the head was, the burst of `$9A34` with tile `$F4` (state 2, `$B227`), then the treasure (pose `$68`)
  for 256 frames (state 3, `$B242`), `$0154` = 1 and the exit. On the ST the head and body are drawn
  in front of the background. Tests: `fort2_walk.txt` (from `build/f2_start.pkl`: down through the first
  room's floor into `$23` and its flyers), `fort2_boss.txt` and `fort2_boss_end.txt` (`--poke 6B=1`)
  from `build/f2_r2e.pkl` (`tools/make_fort_states.py`); the test compares the head, three pieces of
  body, the rounds and his health. All match.
  **The hurt counter in a fortress** counts down after Pit's frame (`$98D7`: `$C3D9`), not before: a
  harming block (`$30`, the boss room's lava) sets it in Pit's frame and the NES shows 126 at once.
  Found in the boss's room; the ST counted down at the start of the frame.
- **The fortress's status row** (`$8FF6`, name table 2 row 26, not while text runs): the hammers from
  column 3 (blank unless the hammer is in hand), the centurions from column 6, the boss's health from column
  27, each with its leading zeros blank; sprites: the arrow or the hammer at (24, 195) (`$90CA`), a
  centurion at (46, 192) (`$92AC`). `boss_health` (`$6B`) is 100 from the fortress's start (`$9142`).
  The ST's font is drawn over what is there, so `f_strow` blackens a number's places first (`f_wipe`).
- **The sound engine** (bank 4: `$A000` its start, `$A003` = `$A0FD` once a frame from the NMI; the same
  engine as Metroid's). The game asks through `$0380-$0385`, bits, cleared by the engine each frame:
  `$0380` noise effects (bit 0: everything stops), `$0381` the first pulse channel's effects, `$0382`
  nothing, `$0383` the triangle's, `$0384` effects on both pulse channels (bits 0-3) and four tunes (bits
  4-7), `$0385` eight songs; `$0388-$038D` are the same sounds going on (`$038D` the song). A frame
  (`$A2CD`): `$4017` = `$C0` (so envelopes, lengths and sweeps are clocked from that write: 4 quarter
  frames and 2 half frames a frame), the random bits (`$A25F`), then `$0380` bit 0, the pause (`$DF`:
  `$A2A7`, 18 frames of sweeps), the noise's effects (`$A210`), `$0384` (`$A242`; with none of its
  effects starting or going on, the first pulse channel's, `$A21E`), the triangle's (`$A232`), the song
  (`$ABE7`). A request's highest bit picks its routine (`$A3D7`; the tables' descriptors are 5 bytes
  from `$A17E`: routine table, what runs with no bit set, channel number).
  **Songs**: a song's number is its bit counted from the top (`$0385`: 0-7, `$0384`: 8-11);
  `$ABAB[number]` is its header's place from `$AC88`: 13 bytes to `$032B`: the note lengths' row
  (`$AB86` + it), repeat (`$FF`: for ever), the triangle's linear counter (0: by the note's length,
  4 * (length - 1) up to `$3C`; a low nibble: itself; a high nibble: `$FF`), the two pulse channels'
  envelopes (`$AC64`: tables of a level a frame, `$FF` holds, `$F0` silent; 0: none), and the four
  tracks' addresses (pulse 1, pulse 2, triangle, noise). The routine that starts a song gives the two
  channels' volume registers (`$0328`/`$0329`: `$B4 $B4`, `$F6 $F8`, `$F5 $F6`, `$B3 $B1`, `$93 $96`).
  A track's bytes: `$B0`+n the length for the notes that follow, `$C0`+n a repeat of n starts, `$FF` its
  end, 0 the song's end (again when it repeats: `$034F`, else everything stops); else a note: twice its
  number into the periods at `$AAFA` (2: a rest), on the noise track an index into the drums at `$A100`
  (three registers). Each track counts its note's frames down (`$0340`); an effect that has a channel
  (`$034A`,x = x + 1) keeps the song's writes off it, and `$0307` gives the song its periods back after.
  The music data ends at `$BB31`. `tools/sound_nes.py` runs the NES's engine alone (py65): `play 385=01
  300` prints each frame's register writes, `requests STATE SCRIPT` what a game state asks for, `cdl`
  logs its code for the disassembly (`build/cdl/sound.cdl`).
  **On the ST** (`sound.s`): the engine ported from the disassembly, songs and effects, reading the ROM's
  own tables and music (`snd_a100` = `$A100-$A17D` with the effects' small tables behind it, `snd_data` =
  `$AAFA-$BB31`, made by `make_w1.py`) by their NES addresses; it writes the NES's registers through
  `apu_w` into a small model of the chip (envelopes, length counters, sweeps, the linear counter), and
  `ym_out` sets the YM2149 from what each channel plays: A and B the pulse channels (period * 18308 >> 14;
  the duty is lost), C the triangle as a square at level 11 (twice the period) or the noise alone (the NES's 16
  noise periods as the YM's 5 bits); the NES's linear levels become the YM's 3 dB steps (`ym_vol`).
  **The noise**: tone and noise together on a YM channel give the noise chopped up by the tone, which is
  not the NES's sound, so one of the two has channel C: the noise while its level is 10 or more (or the
  triangle is silent), else the triangle. The noise is four steps (12 dB) softer than `ym_vol` gives: the
  YM's noise is all in hearing, most of the NES's high-pitched noise above it, and at full level an
  arrow's hiss was a snare drum over the music (the author's ears). The noise is heard by its length as
  the frame's writes left it, not after the clocks: the songs' drums and the chambers' steps have length
  2 (one frame) and were silent. `tools/sound_model.py` is that model in Python. `snd_frame` runs from the
  VBL (as the NES's from its NMI), so the music keeps its speed when the game loses frames.
  **Its cost** (budget first): the first version took about 8,000 cycles a frame and cost the crowded
  scenes a frame in ten. Now about 3,500 with a song playing: the chip's clocks between one frame's
  writes and the next's (four quarter frames, two half frames) are done in one go after the writes
  (`apu_c`), so the YM is set from the chip as the next frame's writes will find it (a quarter frame
  later than the NES's own frame end; the model does the same); an envelope's divider and level are kept
  only while they are heard (the decay in use, or a start pending), which no sound of the game can tell
  from a real one (the model counts the uses that could, `Env.unseen`, and the test fails on one); a
  sweep that is off only moves its divider; the YM's registers are written only when they change and a
  tone's period is worked out only when the NES's changes. What is left is mostly the engine itself (the
  four tracks, the two envelopes a frame).
  `tools/sound_test.py ROM TOS 385=01 700 [AT 381=80]` builds a check build (`SNDTEST`: the engine alone,
  its writes and the YM's values logged to `C:\SND.BIN`) and compares it with the NES's engine frame by
  frame and with the model; `sh tools/sound_tests.sh ROM TOS` runs every request (24 effects, 12 songs,
  12 mixes): all match. `--defsym SNDTIME=1` with it puts the VBLs the frames took behind the log.
- **What the game asks of the sound engine** (the `snd reg, bits` macro in `main.s` is the NES's
  `lda #bits`, `sta $0380+reg`; the ST's sites carry the NES's addresses). `pit_test.py` and
  `room_test.py` compare the six request bytes of every frame with the NES's (taken where the fixed bank
  calls the engine, `$C85E`): every test matches, enemies, rooms and the boss included. The test builds
  run the engine once a game frame from their log instead of from the VBL (`NOSND=1` leaves it out).
  Songs: `$CBA8` picks the music of where Pit is: in a stage by `world_kind` (`$CBCB`: World 1 song
  `$01` of `$0385`, then `$02`, `$04`, `$08`), in a chamber (`$3A` 1-15) `$20` for the enemies' chamber
  and the training room and all still (`$0380` = 1) for the others, in a fortress `$20` in the boss's
  room (`$CBC8`: `$37`, `$2E`, `$07`), `$40` in room `$1B` (where it starts) and nothing in the other
  rooms, so the tune plays on. It is called when a stage starts (`$808B`), a room is built (bank 6
  `$8266`, bank 5 `$9152`), 7 frames after a chamber ends, and when the last of the flock has gone
  (`$9249`). The flock's waking is `$0385` = `$80` (`$9213`; the god in the treasure chamber too, `$8575`);
  the title `$0384` = `$10` (`$A0AF`, again whenever it has ended), the score corridor `$40` (`$91D3`; its
  `sta $0380` with 0 takes back `$CBA8`'s stop, so the stage's music plays until then), Pit's end `$80`
  (`$C0AE`: once he has fallen out of the picture, and the "SACRED WORDS" screen comes 96 frames later with the tune
  still playing; the ST waits the same). Every area's set-up stops everything first (`$C093`, `$C331`),
  as START on the title does. START in a stage sets `$DF`, the engine's pause (`V_SPAUSE`).
  Effects, `$0380`: `$02` an arrow in the sky world, `$04` the feather's wings (every 32 frames), `$08`
  a step in a chamber or the corridor (every 16 frames on the ground, `$D1D2`), `$10` an arrow, `$20` a
  statue broken and each frame of the boss's burst, `$40` a sword coming out, `$80` an enemy with hit
  points hit (before `$DCE1`), a pot broken, a centurion struck. `$0381`: `$01` a character of the
  chambers' text, a tick of the tally, health gained on a healing block, any button on the menu and the
  entry screen; `$02` a jump; `$08` an enemy ended (not the flock: `$0383` = 1); `$10` a heart or an item
  taken, the map, something bought, the nurse's cure (asked every frame Pit stands there); `$20` the
  eggplant curse; `$40` the hammer swung; `$80` Pit hurt. `$0383`: `$01` the flock's wings (every 64
  frames) and its end, `$02` the jumper's steps (every 32 frames) and leap, `$80` the last pot's item,
  the god's gift, a container gained. `$0384`: `$04` the boss hit and his fireballs, `$08` a wrong
  password. `$0382` (haggling, `$8CA5`) is no sound. The stage's item and the harp ask for `$0381` = `$10`
  (`$84B0`, `$DAE1`) and `$0383` = `$40` (`$DF83`): see World 2's enemies.
- **World 2 (areas 4: stages 2-1 to 2-3)**: its code is the second half of bank 2 with its own row of 22
  JMPs (from `$99FA`; World 1's row is at `$8000`); `world_kind` (`$012F`) is 1 there (3 in the sky world).
  Its tables are in bank 2's ROM, not in WRAM (decoded in `tools/world2.py`): the screens of a stage at
  `$BB04` + 2 * stage (27, 30, 30 screens, left to right), chunks `$BBE2`, metatiles `$B930` + 4 * m, the
  palette's 32 bytes ending at `$BE36` + byte[`$BE33` + stage]; screens and chunks have World 1's format.
  The CHR: bank 0 `$8000-$9FFF` with bank 1 `$8800-$8BFF` at `$0C00` and `$8C00-$8FFF` at `$1C00`. The
  game keeps two screens of metatiles (`$0500`/`$05F0`) and builds the next when the camera crosses a
  screen (`$ABB4`, at the frame's end: the NES lags a frame or two there).
  **Camera** (`$AB3E`): its x is (`$1B`:`$FE`) - `$100`, 1 at the start (`$AE00`). While Pit's x is `$80`
  or more and the stage's end is not reached (`$5C` bit 6, set when the screen list ends: the camera stops
  at (screens - 1) * 256), Pit goes back a pixel and the camera on one; it never goes left. Pit starts at
  (y `$BA`, x `$34`) (`$9B24`) and cannot go left of x 6 (`$D203`/`$CE54`, `world_kind` odd). A sample
  (`$AAE1`) is the block at ((camera + x) / 16, y / 16) of the two screens. There is no push out of walls
  in the air (the row's entry 5, `$7F0F`, is `rts`). World 2 reads the pad in the frame it uses it (as the
  fortress does).
  **Doors**: the exit (`$29`) is in the stage data, on the last screen; the chamber doors come from the
  table at `$F037` (the second of three tables after `$F001`: stage, screen, position, door; bank 2
  `$99F6` points at it): 2-1 has nine. The rooms are the second screens of the pairs at `$BB0A`
  (`$B760` for `$20`-`$22`, `$B7A5` for `$23`-`$26`, `$B7DB` for `$27`; the corridor is `$B802`), in
  2-1's colours (`$BE36`). The frame's objects: `$9B07` (enemies `$A597`, `$9F30`, `$A327`; `$AA07` is
  the stage's item, placed from `$BC2A`: count, then stage, screen, position, kind).
  Map numbers: `$30-$32` lava in 2-1 and 2-3 (harm), `$48-$4C` ice in 2-2, `$6F` jars.
  **On the ST** (`world2.s`): Pit, the camera, the stage's picture, the chamber doors and the exit.
  `w2_walk.txt` from `build/w2_1.pkl` (`nesrun.py --input tools/scripts/to_2_1.txt --save
  build/w2_1.pkl`) matches the NES for its 632 frames (it ends before the first door: the test build has
  no chambers and would stand at one for ever). A door leads into its room as in World 1 (`chamber.s`:
  `V_RW2` keeps that the stage was sideways; the room has the upright layout of four buffers in the same
  memory, and `w2_view` draws the stage again afterwards); the rooms are World 2's own (`w2_room_table`,
  `w2_door_rooms` from `make_w1.py`), and the door used is shut in the map (`w2_shut`, the stage's list
  `w2sN_doors`, then `w2_diff` again). The NES's background colour is not black in World 2: in the rooms
  and the corridor it is ST colour 0 (border and margins too), so the code that blanks places with colour
  0 (the words, the numbers) needs no change; in the stage it is one of colours 8-15 and the margins stay
  black. `$27` needs no code of its own (see the chambers). The exit leads to the score
  corridor in World 2's look (`corridor.s`: the screen `$B802` drawn as a room's, no doorways; seen on the
  NES by poking `$29` beside Pit). Music: song `$02` of `$0385`. The pause screen's STAGE and the
  passwords go by the ST's stage number (four a world, the fourth its fortress; area 4 for World 2).
  `make START_STAGE=4 START_EXIT=1` starts on 2-1's last screen.   The rooms' enemies (pictures 21-26)
    are made from World 2's own sprite tiles and colours; the pots and the shops' pictures are still
    World 1's.
  **States further on in a stage**: `tools/make_w2_state.py ROM N CAMX OUT.pkl` holds Pit high and
  flashing, empties the enemies' slots each frame and walks him on until the camera is at CAMX, lets
  him down and saves the state when he stands still (the test build takes Pit's place and the camera,
  not his speeds), with the types' counters cleared. Tests on the stages' own ground: `w2_ice.txt`
  (2-2's ice, `w2_2ice.pkl`), `w2_22b.txt` (2-2's `$04D1` = 13: the tall one comes by itself from the
  right edge, the flyers dive; `w2_2b.pkl`), `w2_lava.txt` (2-3 from its start into the first lava, with
  the rocks and snakes), `w2_ride.txt` (`w2_3b.pkl`: the balls of fire, then the first moving platform,
  placed by `$BDB3` with the camera at 1062, which Pit jumps on and rides while the second is placed):
  all match the NES. 2-2 has a door 80 pixels from its start, and the test build has no chambers: a
  walk from 2-2's start stands there for ever.
  **Lava** (`$30-$32`) is the harming map number of `$CF9E`: Pit sinks a block into it and loses a health
  every 32 frames. **Ice** (`$48-$4F` under him, `$D0C3` from `$D13E`): the speed goes up to 64 either
  way, one a frame, and comes down one a frame with nothing held; he still moves a pixel a frame, or
  one every second frame while he slides under `$30`, so the speed is how long he slides; held against
  his way it comes down two a frame and he is shown turned round (`$D100`, `$D11C`), moving on even
  frames. Off the ice the speed is cut to 8 (`$D125`). On the ST `d0c3` in `pit.s` (it was not there:
  World 1 has no ice).
  **The types' counters start again in each screen**: when a new screen has been built (`$5C` bit 7)
  the frame's end clears `$3F-$42` (World 1 bank 2 `$8110`, World 2 `$ABC9`), so "a kind four times
  running" is four times a screen. On the ST `screen_reset` in `item.s` (`V_LASTSCR`); found in 2-3,
  where the rocks came a fifth time after the camera had crossed into the second screen.
- **World 2's enemies** (bank 2 `$9B17` on; on the ST in `w2enemy.s`): World 1's slots and kinds again, in
  code of their own: only a fifth of it is World 1's instruction for instruction, mostly because the camera's step comes off each enemy's x (`$9F17`) where
  World 1 adds it to the y. Their tables by type / 8: hit points `$BE96`, hearts' worth `$BEA5`, damage
  `$BEB4` (the bank's header at `$99A0` has the pointers the fixed bank reads through `$7F42-$7F59`;
  `w2_etab`, `w2_hp`).
  The walkers' slots (`$A597`): when all four are free they get the type of the screen `$04D1` (= `$1B`:
  the camera's screen and one) from the lists at `$BCF9` (per stage; 2-1: types 0, 2, 3), through
  `$DCD1`. Type 2 (`$10`), the snakes (`$A5F8`): a waiting slot looks at y = (slot * 64 + frame counter) &
  `$F0`, x = the same number's low nibble * 16, and comes out 4 pixels on when the block under that
  place is a jar (`$6F`); alive it is World 1's snake (hits, touching Pit, `$A6A3` = `$9017`, `$DBF8`,
  the picture), gone at y `$F8` or x `$FC`; done (`w2_snake`, which goes on in `walker_live` of
  `enemies.s`), and `w2_walk.txt` now compares them too. Type 3 (`$18`, `$A22C`): the pop-up, in slots
  `$C0` and `$D0` (all four get the type): each frame x - `$27`; waiting, when slot * 2 + the frame
  counter is 0 (once in 256 frames) it takes Pit's line and his x + `$20` (or - `$20` with the random
  byte's top bit) + its slot's offset (0, `$10`), and comes up if Pit is on the ground and both blocks
  under it (`$E0BF`, which is `$E08B`) are `$40` or more: timer `$0706` 0, hit points `$BE96[3]` in
  `$0707`, `$0708`,x cleared (the next slot's y). Alive: gone at the edges (`$DD40`); while the timer is
  `$80-$BF` arrows (`$D9C8`) and crystals hit it (`$9DD0`: `$0380` = `$80`, `$DCE1`, then `$A642`: state
  2, `$0381` = 8, the points) and it touches Pit (`$DA41`); the timer goes up, at `$FF` it is gone
  (`$DD55`); poses of `$C667`: `$0A` to `$3F`, `$0A`/`$0B` by frame counter bit 3, `$0C`/`$0D` while
  open, when it also spits the shot (`$A2F7`: slot `$F0`, type `$70`, 16 lines up, direction 5 or `$0D`
  towards Pit). Hit, it ends as `$DD9D`. `$DD55` also clears `$0709`,x, the next slot's type: that is how
  slots 1 and 3 come free again (`big_end` and the end's timeout do it in World 2). The shot (`$A327`):
  gone at the edges or when the block at (y + 6, x + 4) is `$40` or more; x - `$27`; touching Pit
  (`$DA41` with X = `$F0`: pushed right); 2 pixels a frame; tile `$A9` at its y. On the ST `w2_popup`,
  `w2_shot` in `w2enemy.s`; pictures in World 2's set of `spr16_gfx` (see "The worlds'
  pictures"). `w2_pop.txt` (`--poke 7C1=18,7C9=18,7D1=18,7D9=18` on `build/w2_1.pkl`: the pop-ups come up,
  one is shot, a shot hurts Pit) matches the NES for 925 frames, sound requests too. (The shot's touch
  had no hurt sound on the ST, in World 1 either: added.) World 2's enemies' greens and purples are
  shown as brown and red: ST colours 0-7 are the sprites' eight (`0F 30 26 07 31 02 15 12`) and the
  stage takes the other eight. `$A6F1`: type `$48` in slot `$C0` (a small state machine, `$EE63`);
  `$DF9D`/`$DF9A` in each is the stage item's effect (`hammer_timer`).
  The second group (`$9F30`, slots `$60-$90`): first `$A936` places the platforms; with all four slots
  free they get the type of the screen `$04D1` from the lists at `$BC3F` (2-1: 4, 5, 8, 10; 13: none)
  through `$DCD5`, and wait at (y `$9A`, x `$F7`); else the kinds run, each over the four slots: `$28`
  (`$A3D7`), `$38` (`$A0EC`), `$40` (`$9FB0` -> `$9E39`), `$50` (`$9FEE`), `$78` the moving platform
  (`$A9A4`, placed from `$BDB3`: stage, screen, the camera's low byte), `$20` (`$A516`).
  Type `$50` (done: `w2_hopper`), a ball of fire out of the ground: samples, x - `$27`, gone at the
  edges (`$DD40`); waiting, it starts when the frame counter is its slot's number * 32: y `$F0`, x `$40`
  + slot * 32, speeds 0, timer `$0706` = `$80`, hit points `$BE96[10]` (2), no flash. Alive: arrows and
  crystals (`$9DD0`, `$DCE1`: 16 frames of flash after a hit that leaves hit points, then `$A642`),
  touching Pit, the timer (`$A08A`: up one a frame from `$80`, the y speed its top nibble; at `$F8` timer
  and both speeds 1; then up to `$78` falling: it never lands), the move by its speeds (`$DC12`,
  `$DC01`), pose 4 of `$C667`. `w2_hop.txt` (the type and the waiting place poked into the four slots)
  matches the NES for 649 frames.
  Type `$20` (done: `w2_rock`), a rock out of the sky: x - `$27`, `$DD40`; waiting, when (slot's number
  * 16 + the frame counter) & `$7F` is 0 it starts at y 0, x = (`$26` & `$7F`) + slot * 32, target and
  speeds 0, hit points `$BE96[4]` (2); alive: the hits as `$50`'s, touching Pit, target `$60` (falling)
  with `$DBF8`, pose `$63` of `$C4CD` (a line higher than `$C667`'s: marker `$FC` in the picture's first
  byte, where `$FE` is `$C667`'s), the flash. `w2_rock.txt` matches for 759 frames.
  `$04D1`, the screen both groups take their type by, is `$1B` as the frame before left it (the NES
  sets it when it builds a screen or a column, after the objects): `w2_screen`; found when the walk test
  crossed into the second screen with the NES's group running.
  Type `$28` (done: `w2_frog`), a hopper from the right: it comes in at (154, 247) going left with a
  hop when the camera's low byte (`$FE`) has its slot's number in bits 5-6 (`$A425`); the hop is type
  `$50`'s timer, 3 a frame (`$A4BE`): it lands on a block row with ground under it (`$D2BF`,
  `$04D3`/`$04D4`), rests (poses `$50`/`$51` and `$52`/`$53` of `$C4CD`, the odd one going right) and
  hops at Pit in its frame of every 128. Three hit points. `w2_frog` in the tests (the walk with the
  type poked in).
  Type `$40` (done: `w2_flyer`, `$9E39`): in its frame of every 128 (its slot's address) it starts at
  (160, 240) with target (`$26` & `$10`) + `$CA`, flies across between lines `$30` and `$60` turning at
  x `$B0` and `$30` (`$C76D`/`$C78D`), and going right, while `$15` & 3 is 3, dives when within 4 of
  Pit's x (state 2: turning 16 past him, down to line `$F8`). The camera's step is not taken off its x
  while it flies. A hit that ends it sets state 3 (as World 1's flyer: `g_hit3` in `group2.s`); poses
  `$54`/`$55` by its x speed's sign. `w2_fly.txt` (`--poke 15=03` makes them dive) matches for 1283
  frames.
  Type `$38` (done: `w2_thief`, `$A0EC`), the thief: it comes in at x `$F0`, line = frame counter * 16
  (less 8), on the same camera rule as `$28` when that place is free with ground under it; hops left
  (`$A43D`: every 32 frames a hop with x speed (`$26` & `$1F`) + `$A0` and timer (`$26` & `$3F`) +
  `$80`). Nothing harms it: an arrow that hits is gone, a crystal's hit only stops its move that frame.
  Touching Pit (`$D9BE`) with its counter `$0708,x` at 0: counter `$7F`, `$0381` = `$20`, and the last
  weapon in `weapon_kind` that is not lost gets bit 7 in its state (`$A16B`): the weapons' switch shows
  it as lost. Poses `$64-$67` (+1 not going left, +2 on frames with bit 4 clear).
  Type `$78`, the moving platform (done: `w2_fixed_place`, `w2_plat`): `$A936` runs first each frame:
  per slot 8 entries at `$BDB3` (stage, screen `$04D1`, `$FE`); a match makes the slot a platform at
  (128, 248), target `$C0`, whatever was in it (2-2 and 2-3 have them, 2-1 none). `$A9A4`: x - `$27`,
  gone under x 8 (`$DD55`), up and down between lines `$40` and `$C0` (`$A9CC`), pose `$1B`. Pit stands
  on it by the fixed bank's `$E0E3`, as in World 1. `w2_plat.txt` (a platform poked in beside Pit: he
  rides it to the top and jumps there) matches for 784 frames.
  **Pit is put back to line 16** when he is above it at his frame's start (`$CC09`, the fixed bank:
  every stage and chamber, not the fortress, whose frame is its own); found with the platform at the
  top of 2-1. On the ST in `pit_update`.
  Type `$48` in the walkers' slots (done: `w2_tall`, `$A6F1`): only slot `$C0` runs, with its head in
  slot `$D0` (all four get the type). Waiting (`$A78A`): y = frame counter * 16 - 8, x `$F7`; it comes
  in when that place is free (`$04D5`) with ground under it (`$04D3`): target `$0D`, ten hit points.
  Alive (`$A70D`): samples; off the picture (`$AAA7`: y `$F8`, x `$FC`) both slots go; arrows by
  `$D9F4` (`$D979`, as World 1's jumper) with its y 8 less; a hit clears the head's slot (`$DDC1` =
  `$DD55`, which also frees slot `$D8`), `$0380` = `$80`, `$DCE1` (flash in `$07C8`, slot 1's y), and
  ends it by `$A642`; else touching Pit, `$A7C4` (it turns to Pit each frame, then walks as a walker:
  back at an edge or a wall, target `$50` with no ground), `$DBF8`, the head 16 lines up (17 on
  frames with bit 4 set, when the body's pose is `$46` instead of `$44`; head `$42`; +1 with x speed not
  negative), and once in 128 frames a shot from 14 lines up (slot `$F0`, flags `$71`, target 4 or `$0D`
  towards Pit), which `$A327` shows as tile `$F5` (flags bit 0). State 2: `$DD9D`, and the head's slot
  cleared each frame. `w2_tall` in the tests (type poked into the four slots; Pit shoots it down).
  Both groups now give every kind (type 0 too goes through `$DCD5`, which matters for its counter).
  `$A8D1` (a block `$6E` under Pit falls away into slot `$E0`) is never called and no map has `$6E`.
  **The shot's picture number** was written as a byte into a word (`V_SHOTPIC`): the pop-up's shot was
  drawn from a wrong place in both worlds. Fixed.
  **The stage's item** (slot `$50`; World 1 bank 2 `$8426`/`$8434`, World 2 `$A9F9`/`$AA07`; on the ST in
  `item.s`): set up with the stage's objects (`$8163`, `$9AF7`: flags `$80`, index `$A1` 0; also when Pit
  comes back from a chamber) and run last in the frame. The table (World 1 `$7E07`: five; World 2
  `$BC2A`: three, all in 2-1; how many, then stage, screen, place, kind) is gone through in order: an
  entry behind the camera is passed, one ahead waited for. World 1: at its screen (`$04D1`) with `$FD` =
  the place's high nibble * 16 it appears at the top, x = the low nibble * 16, and goes down with the
  camera; at y `$F8` it is gone. World 2: with `$FE` = the place's low nibble * 16 it appears at y = the
  high nibble * 16, x 0, which is the right edge once the camera has moved a pixel; x under 2: gone. Going
  it asks for `$0381` = `$10` and waits for the next entry. Pit touching it (`$D9C2`): kind 0, the harp
  (pose `$19` of `$C667`): `hammer_timer` (`$3E`) = `$FF`; kind 1, a drink (pose `$36` of `$C4CD`):
  health + 7.
  **The harp** (`hammer_timer`): `$DF78` at the start of Pit's frame (`$CBEE`, through `$7F09`; in the
  chambers too): `$0383` = `$40` every 64 frames, one off every second frame. An enemy whose code calls
  `$DF9D` (or `$DF9A`) after touching Pit is shown as a hammer (tiles `$AA`, `$AB`, palette 1, at its x
  from its y), sinks a line every 4 frames and does nothing else (the call does not return); with the
  timer at 1 it is gone (`$DFDF`). They are: World 1's snakes, flock, flyer, crawler, hopper, pop-up and
  jumper (`$8D58`); World 2's snakes, pop-up, `$20`, `$28`, `$40`, `$50` and `$48`; not the thief, the
  platforms or anything in a chamber. `$DA7F` in the touch: with the timer running the enemy is taken
  (`$DAD7`: y `$F8`, flags 0, `$0381` = `$10`, `$EAFE`: a hammer more up to 99, the points of 1 to
  skill); Pit's hurt counter still keeps enemies off. Crystals hit nothing meanwhile (`$DA1F`); arrows
  do. The timer ends with the stage's objects set up again (`$C3D6`: a new stage, back from a chamber)
  and in the corridor (`$C3C9`). On the ST `hammer_form` in `item.s` (it drops its caller's return
  address, as the NES does) and picture marker `$FB` (a 16 x 16 picture from y + 1). Tests: `harp`
  (`pit_enemies.txt --poke 3E=FF`) and `w2_harp.txt` (`--poke 751=80,A1=00`: the item runs; Pit jumps into
  the harp at frame 651; rocks and snakes turn into hammers); both match, the item's slot, the hammers
  and the timer compared too (the test's record is 104 bytes now).
  `w2_run_poses` in `make_w1.py` runs `$C4CD` in py65 with World 2's tables for such poses' sprites.
  **`$C667`'s poses in World 2** are in bank 2: 16 bytes a pose (four sprites: dy, tile, attributes, dx;
  dy `$7F`: none) at `$9C00` for poses 0-15 and `$9D00` for 16-31 (the header's `$7F52`/`$7F54`);
  `w2pose` in `make_w1.py` makes the pictures from them (the pop-up's were first taken from World 1's
  tile numbers, which are other pictures in World 2's tiles). `$A327`: the shot in slot `$F0` (above).
- **World 3 (area 6: stages 3-1 to 3-3)**: bank 3 (`world_kind` 2) is World 1's code again for the
  most part (two thirds of World 1's bytes, moved), with World 1's WRAM tables at other places (bank 6
  copies them from `$A790`; `tools/world3.py` has the list: screens `$772B`, chunks `$77AD`, metatiles
  `$74D7`, the types `$7855`/`$77E1`, the jumpers `$788F`/`$781B`, items `$792C`, platforms `$769B`,
  hit points `$7939`, hearts `$7949`, damage `$7959`) and doors at `$F095`. Its CHR: bank 0
  `$8000-$8BFF`, bank 1 `$9000-$93FF`, bank 0 `$9000-$9BFF`, bank 1 `$9400-$97FF`. Its objects run in
  World 1's order (`$9489` flock, `$9157` walkers, `$85FF` second group, `$8431` item, `$9423` shot);
  its kinds: walkers `$10`, `$18`, `$68`; second group `$38`, `$40`, `$50`, `$58`, `$60`, `$78`. It reads
  the pad in the frame it uses it, as World 2 does (the test gives it its input so).
  **On the ST** World 3 is stages 0-2 with `V_W3` set: World 1's code with World 3's tables
  (`stage_no`: entries 3-5 of `stage_table` and `stage_doors`, packs 12-14 `STAGE31.DAT`...; `w3_hearts`,
  `w3_hp`, `w3_fixed`, `w3_items`), song `$04`; the password's area 6 both ways; the pause screen's 3-s.
  `make START_W3=1` (with `START_STAGE`) starts there. `tools/scripts/to_3_1.txt` makes `build/w3_1.pkl`;
  `w3_walk.txt` from it matches the NES (with the snakes and pop-ups waiting).
  **Its enemies** (on the ST in `w3enemy.s`, called from `group2`'s slot loop through `w3_g2`): `$58`, the
  horned one (`$8808`, slot `$60` only: no hit points, one hit ends it; up and down by `$8859`; three
  orbiters of type `$08` in the other slots, `$88E1`, swinging their x speed between -128 and 124 around
  it, with hit points and no points); `$38`, the thief (`$8A02`: waits for its quarter of `$FD`, comes at
  the top on ground, arrows do it no harm, it steals a weapon as World 2's, turns to Pit when level and
  runs; it walks as the jumper, `j_ai`); `$60`, the big flyer (`$8B97`: slots `$70`/`$90` emptied each
  frame, `$80` its one diagonal shot, `$8C4D`; five sprites, drawn as a 16 and an 8 pixel picture through
  slot `$70`'s entry, `w3_bhalf`). World 1's kinds with differences: the flyer `$40` does not go down with
  the camera (`$84E9`) and has poses `$94/$95`; the hopper `$50` poses `$50-$53`; both take World 3's hit
  points (`w3_hp`); the pop-up's shot goes when it touches Pit and moves a pixel a frame (`$9423`). The
  snakes, the pop-up, the jumper and the platform are World 1's. Its pictures are `PICS3.DAT` (pack 15):
  World 1's kinds in World 3's tiles (0-29, the jumper, the flock, the platform at World 1's places), then
  its own from 46. Tests (states by `tools/make_w3_state.py ROM N SCREEN OUT [X [FD]]`, `KEEP=1` to keep
  what the screen places): `w3_58` (3-1 screen 2, `w3_1b.pkl`), `w3_38` (screen 7, x `$A0`, `w3_1c`),
  `w3_60` (screen 10, x `$80`, `w3_1d`), `w3_40`/`w3_50` (`w3_stand.txt` in 3-2 screens 4 and 10, x `$80`,
  `w3_2s4`, `w3_2s10`), `w3_jump` (3-2 screen 1, `KEEP=1`, `$FD` `$93`, x `$80`, `w3_2j`, with `--poke
  7C1=69`); all match the NES. `to_3_2.txt`, `to_3_3.txt` make `w3_2.pkl`, `w3_3.pkl`.
  **An enemy's samples** (`$E093`): the block under a sample is the next row of the NES's map (`($00),y`
  with y `$10`), not the sample at y + 16 as a byte: an enemy at the top samples at y - 7 (line 249),
  and the row under it is line 265 (`sample_under`). And the NES keeps only two screens of the map, the
  camera's top one and the one under it, as a ring of 30 rows (`$0500`, `$05F0`, with `$06E0` a copy of
  the first row, `$99C1`): a row past them reads the ring again, 480 lines up (`V_RINGE` in `sample_at`).
  Found with World 3's thieves; World 1's tests match as before. `w2_run_poses` sets the flags of the
  caller's `lda` (`$C4CD` begins with `bpl`: poses `$80` and up are `$C667`'s).
  **Its rooms and corridor**: the same pairs (`$8208`) in its own list (`$7731`) and colours (`$78CC`),
  as World 2's: a pack (16, `ROOMS3.DAT`) read into the pack buffer and unpacked behind buffer 3's window
  (`w2_rooms` takes pack 16 with `V_W3`; `w3_door_rooms`, `W3_CORR` for the corridor, the first screen of
  the pairs). `tools/make_room_state.py ... 25 --start build/w3_1.pkl --out build/w3_room25.pkl` makes a
  World 3 room's state; `room_test.py` with that `STATE` builds its check build with `TEST_W3` (area 6),
  and the shop matches.
- **World 3's fortress** (area 7, stage 3-4): bank 5's code again with its own WRAM copy (bank 6 `$B6C1`):
  64 rooms, 24 layouts, the same kinds of rooms and enemies as the other two, its own tiles and tables
  (`make_w1.py` from `build/f3_start.pkl`), the map in room `$15`, the boss in room `$07`. On the ST
  `V_FNUM` 2, pack 17 (`FORT3.DAT`; rooms with the same map share one pack in all three fortresses),
  status STAGE3-4, password area 7 both ways, the world's pictures `PICS3.DAT`. 3-3 leads there, and it
    into the sky world. `make START_STAGE=3 START_FNUM=2` starts in it; `fort3_walk` (`fort2_walk.txt`
  from `build/f3_start.pkl`) matches.
  **Pandora** (`$7003` = `jmp $B801`: `world_kind` 2, then `$B8A9`; on the ST `f_boss3` in
  `fortboss.s`): slot `$07A0` (y, flags, -, x, x speed, y speed, timer, way, flash). States: 0 (`$B8BD`)
  at (16, `$D0`), way 5; 1 a frame; 2 (`$B8E0`): the flash counts down, the timer up (at 0 a way at
  random, `$EF` & 7, `$B9D0`); `$B912` turns her back at x `$E0`/8 and lines `$A0`/8 (`$B869`, four rows
  of eight); the ways' speeds `$B899` (y) and `$B8A1` (x), moved on even frames; 16 sprites from `$B809`
  (entry 0 or 4 by timer bit 4, 32 x 32 from (y - 8, x - 8), palette 2). `$B983` makes palette 2 black
  while frame counter bit 7 is clear, or, with the flash running (it counts down a second time there),
  on frames with bit 1 clear: she is not seen then, but can be hit. An arrow (`$D9C8`): flash `$40`,
  harm as World 2's boss (`$B9DA`), the arrow gone, `$0383` = 8; then the centurions (`$97F7`) and Pit
  (`$DA41`). Two little ones (slots `$0750`, `$0760`, `$BA4B`): in frame 32 (slot `$50`) or 0 (`$60`) of
  every 64 they start where she is, a way at random, and fly as she does but a pixel every frame
  (`$BAAD`), 16 x 16 (`$B859`, palette 1), touching Pit; they run only while she lives. Her end: 8000
  points, her sprites and the little ones gone (`$9A69`, `$9A7D`: that arrow flies on), the burst from
  her place (tile `$F0`, palette 1); state 4: the treasure (pose `$68`) for 256 frames, then `$0155` = 1,
  `$20` = 1, `world_kind` 0 and the exit. `fort3_boss.txt` and `fort3_boss_end.txt` (from
  `build/f3_r07.pkl`, made by `tools/make_fort_states.py`) match.
  **`$EF` in the tests**: the sound engine changes it in the NMI after the frame's logic, so
  `pit_test.py` gives the test build the value of the frame before (`test_ef`), as it does with `$26`,
  and the NES's `$EF`/`$F0` at the start.
- **The sky world** (area 8; on the ST after World 3's fortress, its code in the overlay `OVLS.DAT`): bank 3's second half, its own row of 22
  JMPs at `$9C30` (`$9C8A` set-up, `$9D0B` NMI). `tools/scripts/to_sky.txt` makes `build/s8_start.pkl`
  (it is ready about 110 frames later). `$9E2E`: `world_kind` 3, `weapons_on` `$0A`, Pit's state `$8A`
  (flying), the three treasures (`$0153-$0155`) 2, health `$27`. A frame (`$9DC9`): `feather_timer` 255,
  `$E431`, `$CBEE` (Pit), `$C3D9`; while the screen `$04D1` is under 14 the objects `$A79B`, `$A1FD` and
  `$A637` (X = `$F0`); on screen 14 song `$10` when `$FE` is 2, Pit kept under x `$B8`, and at `$FE` `$FC`
  the boss's part begins (`$81`, the frame counter cleared, `$AC93`, `$AC6A`; then `$AD4B` each frame).
  The camera scrolls by itself. `$AB` bit 7 ends it (`$EAC1`, then area 9: the ending), bit 6 is Pit's
  death (`$C0A0`). A code log over 8000 frames (`build/cdl/sky.cdl`, Pit kept alive) used about 1.7 KB of
  bank 3's code (`$9C8A-$BA45`) and 1.9 KB of its data.
  **The sky stage's data**: 15 screens, left to right, using the same screen and chunk format as World 2.
  Bank 3 `$BE77` points to the screen list, `$BEC1` to chunks, `$BCA3` to metatiles; palette offsets
  are at `$BF1C`, colours at `$BF1F`. The CHR upload uses bank 0 `$8000-$8BFF` and `$9000-$9BFF`, with
  bank 1 `$9800-$9BFF` and `$9C00-$9FFF` between them. `tools/sky.py` decodes it; `tools/sky_test.py`
  compares all screens, their attributes, the palette and the CHR with the NES's routines on both ROM
  revisions. The earlier ROM's bank 3 pointers are five bytes higher. `make_w1.py` packs it as `SKY.DAT`
  (pack 20) in the sideways renderer's format: 240 columns, 39 block/palette pairs and 8,928 unpacked bytes.
  `sky_test.py` also checks every packed map entry and block pixel for the sky and World 2 on both ROMs.
  `make START_SKY=1` starts in it.
  **The camera** (`$B535`/`$B559`): one pixel on even frames, without moving Pit back; x is held between
  `$10` and `$F5`, y at or below `$30`. `$B613` advances `$FE` and `$1B`; when `$1B` reaches `$0D` it
  returns to 1 if `$C9` is under `$32`. Enemy ends at `$A16A` and `$A867` raise `$C9` through `$9E56`.
  The NES still shows buffered screen 12 at the wrap, followed by screen 1. On the ST `sky_loop`
  resets the camera and buffer columns, copies screen 12 into screen 0 and keeps screen 1 after screen 12.
  The scroll's difference bits for screen 12 move with it; a buffer one column behind uses column -1.
  This costs about 3,000 cycles at the wrap, and little between wraps. It loops while `$C9` is under `$32`;
  at 50 defeats it continues to the boss. `tools/make_sky_loop_state.py ROM build/s8_start.pkl
  build/sky_loop.pkl` makes a state with enemies skipped. `sky_loop.txt` with `--sky-motion` matches the
  flight and camera for 40 frames at 49 and 50 defeats; the check skips enemies on both machines.
  The ordinary flight poses and their ST colours are the same as World 1's: they can use `pit_frames`.
  **Flight**: `$CE67` uses down and up for the y speed; with neither, it rises or falls by frame bit 4.
  Pit and his arrows ignore map collision (`$CE1F`, `$CEBA`, `$D6C0`). The shot timer counts down only
  on odd frames (`$CF8F`), so one press can start two arrows.
  `tools/pit_test.py` with `--sky-motion` and `build/s8_start.pkl` leaves out
  the enemies on both machines and compares the flight; `sky_flight.txt` matches for 968 completed frames, including
  the edges and shots. The extra steering and timer tests cost about 100 cycles at most per frame, and
  sky flight skips the ordinary map samples; the test lost no frames. The play disk starts on EmuTOS
  512k, with consecutive frames recorded without fast-forward.
  The ST runs the sky enemies and Medusa. In a controlled defeat run, Medusa's state and
  sound requests match through the completion flag; the NES enters area 9 at frame 514. Area 9 runs the
  ending scene from bank 4 `$805A`; on the ST `V_SKYEND` leads the frame loop into it (below).
  `sky_flight.txt` with `--sky-enemies`, from the first `$9DC9` frame, now matches all 969 frames and
  their sound requests. A numeric forward label sent types `$30`/`$40` into the rock's AI at frame 529;
  named targets fix that and the later missing hurt sound. Sky sprites are drawn only in `draw_sky`,
  with two distinct save slots per 24-line picture (each slot holds at most 17 lines). The ordinary
  enemies' pictures come from the sky's own pose tables (row `$9C30`): `$30`/`$40` poses `$90`/`$40`
  (+1 going right, +2 frame counter bit 3 clear), `$38` pose `$46`, `$20` `$C667` 2, `$50` `$94`/`$95`.
  The walkers `$48` use `$A96C`: `$A7EC` runs only slots `$C0`, `$C8`, `$D0`, with bases `$10`, `$08`, `$00`.
  The sky's sprite palette keeps Pit's normal colours and replaces slots 6-7 with NES greens `$09`/`$2A`;
  its background and enemy pictures are built for that palette. Other worlds keep their usual colours.
  The reddish ovals are real: the NES shows type `$30` in poses `$92`/`$93` (captured at flight frame 532).
- **The ending (area 9, bank 4 `$805A`)**: its phase is `$81` (jump table `$81F5`: 1 `$8365` the walk,
  3 `$83CA` the flash, 7 `$830E` the story, 8 `$833D` the credits, 9 nothing). `$4B` (`$8189`: hearts and
  other tests) picks one of its variants. From the area-9 password state (`build/a9/a9_start.pkl`, area 9
  poked into the CONTINUE slot) the walk and flash run to about frame 1537, the story to 2049, then the
  credits scroll a line every second frame to their end (about frame 5922; one palette, no sprites, the
  CHR unchanged), and START (`$812A`) clears `$0200-$07FF` but the containers and health, the treasures,
  card, bottles, hammers and feathers, takes the record (`$EAC1`: score and skill cleared) and starts
  area 2. **It is silent**: the engine runs each frame but nothing is asked of it (the request bytes are
  0 and the APU gets only `$4017`), so the ST's ending needs only `snd_stop`. `nesrun.py`'s `render_idx`
  gives a frame as palette entries (0 the backdrop, `pi*4+ci` background, `$10+` sprites).
  **On the ST** (`ending.s`, in the sky overlay; not in the test build, whose flat link would put the
  fortress's code out of reach): `make_w1.py` runs the NES into the ending (`tools/scripts/area_9.txt`)
  and keeps the story as a stream of screen changes (pack 24, `ENDING.DAT`: unpacked into buffer 2,
  drawn into buffer 0) and the credits as 272 rows of tiles (pack 25, `CREDITS.DAT`: in `stage_buf`,
  scrolled as the title, a line every second frame). Then fire, Space or Return starts 1-1 again with
  what Pit keeps (`restart_stage`), Q leaves. `make START_SKY=1 START_END=1` is a check build that goes
  into the ending at once; in Hatari the story and credits play and a key gives a fresh 1-1.
- **The password screen showed zeros from the seventh character on** (found with World 2's first
  password): `pw_group` read the next group through `a4`, which the text routine uses since the font went
  far. The password itself was right (the check build writes `pw_buf`); the picture is now too.
- Worlds 1 and 3 scroll up; World 2 scrolls sideways; fortresses are flip-screen mazes; the sky world
  ends in a sideways shooter. In the vertical stages the screen wraps left to right.

## 4. Atari ST side

- The author's ST: 520 STFM, TOS 1.02, 512 KB, about **406 KB free** from the desktop; PAL; a Gotek drive,
  so play builds go out as 720 KB `.st` images.
- **Other machines** (decided with the author: separate programs from one source): `make TARGET=st512`
  (the default, the 520 STFM), `st1m` (an ST with 1 MB), `st1mb` (1 MB and a blitter, as a Mega ST),
  `ste` (an STE with 1 MB). The 1 MB ones keep all their data and overlays in the program (`EMBED`: no
  disk reads after the start); `MEM1M`, `BLIT` and `STE` are their symbols. Each has its own `build/obj-*`
  and disk (`build/ICARUS_ST1M.ST`, `ICARUS_ST1MB.ST`, `ICARUS_STE.ST`); the 512 KB program is unchanged by
  them. `pit_test.py` takes `TARGET` from the environment and runs Hatari as a Mega ST or an STE for those.
  **The blitter** (`blit_draw` in `main.s`, from `ds_now`): seven blits a picture in HOG mode, the mask's
  place cleared in the four planes (`!S AND D`), then planes 0-2 ORed in; one source word a line, shifted
  by the skew into one or two words (NFSR), cut by the end masks. Lost frames on a Mega ST: platform 2
  (12 without), w2_frog 4 (12), fort_hammer 0 (14); on an STE w2_lava 3 (8).
  **The STE's upright stages move a line a frame**, as the NES's camera: the STE starts the picture at
  any word (`$FF820D`, written after `$FF8201`/`$8203`, which clear it), so `V_DISP` is the camera's
  line itself, each ring has a copy of all its 200 lines after it (`BUFLINES` 400), and the buffer shown
  is the next of the four for every line (`disp_k`), so the sprites always go into one not on screen.
  The platform scene loses 7 frames there (2 on a Mega ST): the buffer changes every frame the camera
  moves, so more is taken off and drawn. The whole suite matches on both (run them one at a time: two
  suites at once share the room tests' build).
  **Sideways a pixel at a time on the STE**: its lines are 168 bytes (`LINE`; every routine that draws
  takes the line's length from it, the rest of the 160s in the code are pictures' sizes): the fine
  scroll (`$FF8265`) reads 8 bytes more a line, and without it they are passed over (`$FF820F` = 4
  words). The eight sideways buffers stay; a buffer is shown with fine scroll 1 at the camera's odd
  pixel (`V_XOFF`), both registers written in the VBL from `V_HSC` (they act at once, the screen address
  only from the next picture). The margins move with the fine scroll, so the status in a buffer shown
  that way is shifted a pixel right (`w2_fine`, `V_HUDSH`; about 3,000 cycles). The picture's two edges
  still move a pixel with it: `STEDGE=1` is a check build that keeps them still too (the first column
  made black, the one after the last filled from the next buffer, by the blitter; `V_EDGE`, `fe_on`,
  `fe_back`), but it cost the crowded scenes many frames (w2_frog 19 lost of 632 instead of 5, w2_lava
  13 instead of 5). The ending's pack has places for lines of 160 bytes (`ending.s` turns them). The
  pause screen's buffer number is found without `divu` (a buffer is over 64 KB).
  `W2FINE` (sixteen sideways buffers a pixel apart, `W2PX`, the per-buffer arrays after `V_SIZE0`) was
  tried on 1 MB without fine scroll and left as an option: a new buffer every frame made w2_frog lose 25
  frames and the sky 60 even with the blitter. Tests for these machines run Hatari with
  2 MB (the test build's log); `room_test.py` takes `TARGET` the same way.
- **Speed (decided): 60 Hz, the NES's own speed.** The program switches the shifter to 60 Hz at start
  (`$FF820A` bit 1 clear) and puts the old mode back when it leaves. Game logic runs one NES frame per VBL.
- **Screen (decided): no overscan.** The NES's 256-pixel-wide picture sits in the middle of the ST's 320, and
  the 32-pixel margins on each side hold the hearts and Pit's health. The play view is 200 lines of the NES's
  240, so the camera has to follow Pit inside a shorter window. Overscan for the full height stays an option
  for later.
- **Scrolling (the upright stages, Worlds 1 and 3)**: the screen address moves in 256-byte steps (8 lines), so the stage is
  kept in four buffers of 64,000 bytes, each a ring of 200 lines with a copy of its first 192 lines after the
  end. Buffer k holds world line w at slot (w - 2k) mod 200, so the view moves in steps of two lines (the NES
  camera moves one), and a scroll step draws only the two new lines into each buffer. The buffers take
  256,000 bytes above the program. The status is drawn into the buffer about to be shown and the sprites
  after the next VBL (see the sprites in the stages); what they covered in the buffer shown before is put
  back at the next frame's start (`tidy_old`). Details in `atari_st/src/main.s`.
- **Sideways scrolling (World 2)**: the screen address cannot move by less than 16 pixels, so the stage is
  kept in eight buffers, each the picture 2 pixels further on than the one before; the camera's low four
  bits pick the buffer, so the view moves in 2-pixel steps (30 a second at Pit's speed; the NES moves a
  pixel a frame). A buffer is a window of 200 lines, `W2STRIDE` (123 * 256 bytes) after the one before:
  4 black lines, the 192 lines of block rows 2-13 (NES lines 32-223), 4 black lines; neighbouring windows
  share 512 bytes of their black bars, and all eight fit the memory the four vertical buffers have
  (`BUFTOTAL`). Every 16 pixels each buffer has to move on a block column; that is done ahead, a little a
  frame (`w2_work`, `W2WORK` = 24 units: 1 a row, 1 a copied word, 4 a drawn word), the buffer needed
  soonest first and never the one just shown (it still holds the sprites): per row a mask of the words
  that change (`V_WDIFF`: a bit a column whose block is not its right neighbour's; only one block in
  seven or so differs), those words copied from the next word, the last one drawn from its blocks with
  the buffer's shift. `w2_ready` finishes a buffer at once if it is needed before it is done. Sprites
  get `V_XOFF` (the camera minus the shown x: 0 or 1) and are cut to lines `V_CLIPT`-`V_CLIPB`; the status
  is kept in every buffer's margin (`V_WHUD`). The walk test loses no frame.
- **The stages' data on the disk** (`disk.s`): the play build (`--defsym DISKDATA=1`, what `make` makes)
  reads each stage's pack, the fortress's and the title's from files in the disk's folder DATA
  (`STAGE11.DAT` ... `FORT2.DAT`, `TITLE.DAT`, `PICS1.DAT`: `add_pack` in `make_w1.py` writes them to `build/data`;
  `pack_get`: 0-2 World 1's stages, 3 its fortress, 4-6 World 2's, 7 the title, 8 World 2's rooms, 9
  World 2's fortress, 10-11 the worlds' pictures, 12-14 World 3's stages, 15 its pictures, 16 its rooms,
  17 its fortress, 18 the entry screen, 19 the fortress's code, 20 the sky stage, 21 sky pictures,
  22 sky code, 23 the pause screen, 24 the ending's story, 25 its credits). Embedded packs (test builds) start on even addresses (a fortress's
  tables are read as words).
  **Where a pack is read to**: a stage's, the title's and the fortress's go into the scroll buffers'
  memory, which is free at that moment (the picture is made black first; all buffers are drawn again
  after the unpacking), so they need no memory of their own and every start of a stage reads its file.
  Only what has to stay while the picture is in use is in the pack buffer (`PACK_RES`, 5 KB): World 2's
  rooms, or a fortress's table, tables and rooms' packs, which `fort_start` copies there (all before
  its blocks' pack). First the pack buffer held the largest file (9 KB). GEMDOS reads with the system's VBL
  routine back and the sound chip's levels down; the keyboard stays ours. A file missing ends the game
  with its name. The fortress's pack begins with 65 entries of start and end (the rooms', the blocks').
  The test and check builds keep the packs in the program (`pack_tab`); `make EMBED=1` does so for a play
  build. With World 2 in, the program with its data inside came to 403 KB in all and no longer started on
  EmuTOS 512k (limit about 392 KB); with the files it was 95 KB of program, 252 KB of buffers, 22 KB of
  save slots, 9 KB of pack buffer and 2 KB of stack: about 380 KB. World 2's rooms (5.9 KB) are a pack too
  (`ROOMS2.DAT`): `w2_rooms` unpacks it into the scroll buffers' memory when a door or the corridor needs
  it (behind buffer 3's window for a room, where the map numbers stay while Pit is inside; clear of the
  window in use for the corridor), which puts the stage's pack out of the pack buffer: a stage begun
  again after a chamber reads its file again. With the snakes the game was at about 382 KB; with all of World 2's enemies at about 390 KB; with the packs read into the scroll buffers' memory and the item and harp in, about 387 KB (a save slot more: 41); with the worlds' pictures out of the program, about 385 KB.
- **The worlds' pictures** (`pics_load` in `main.s`): each world's own sprite pictures are a pack (10:
  `PICS1.DAT`, World 1 and its fortress; 11: `PICS2.DAT`, World 2 and its fortress; 15: `PICS3.DAT`,
  World 3), unpacked behind the
  stage in `stage_buf` (`wpics`: the offset is the largest stage, fortress or title, so nothing else
  writes there) and read only when the world changes (`V_PICN`). Their labels are equates into it
  (`spr16_gfx`, `jumper_gfx`, `flock_gfx`, `plat_gfx`; `w2_plat_gfx`, `w2_spr8`). Both worlds' 16 x 16
  pictures have one numbering, so no code asks which world it is in: 10-20 the pop-up, the big end's
  puffs and hearts; 21-26 the rooms' enemies (`ROOM_ENEMIES`, each world's own tiles and colours; World 3 takes World 1's); 27-29 hammer, harp, drink; 0-9 and 30
  on each world's own (World 1: flyer, crawler, hopper; World 2: thief 0-3, `$28` 4-7, `$40` 8-9, `$50`
  30, `$20` 31, `$48`'s head 32-33 and body 34-37). `make_w1.py` (`WSETS`) builds both.
- The code is about 44 KB, the tables after it: a `lea table(%pc)` from the first code reaches only the
  first tables, and the test build (larger: `test.s`) is the first to fail (`draw_walkers` now takes
  `spr16_gfx` with `far`). The fortress's files call `nes_row`, `draw_sprite`, `frame_end` and
  `stage_done` through the stubs, and `main.s` calls `fort_frame` through one. New code in the middle
  pushes the two ends apart: after adding any, build the test build of a World 1 stage, the fortress
  and World 2 and the play build, and route what no longer reaches through a stub (the assembler's
  "value out of range" names the line, `check_reach.py` the branch). A `lea table(%pc)` that no
  longer reaches shows as "relocation truncated ... against `.rodata'" with the place in `.text`
  (`objdump -dr` on the object finds it): make it `far`.
- The ST shows NES lines 32-231. `st_colour` keeps NES greys grey (white was pale green). Colours: 1-1's background, Pit, the status and the snakes' blue fill the 16;
  other NES colours are shown as the nearest of those (`tools/make_w1.py` prints which).
- **Sprites in the stages (upright and sideways, the sky too)** are drawn at the start of the next frame
  (`stage_sprites` in `main.s`), right after the VBL, from the top of the picture down (`V_SORT`, `V_Q`,
  a list per band of 8 lines; `ds_flush`), so the drawing runs ahead of the beam and nothing waits for it.
  `show` only scrolls, sets the screen address and the status. The list itself is made at the end of the
  frame before (`sprite_queue`, `V_SORT` 2), so the frame's start goes straight to the drawing; when the
  camera has moved in an upright stage, the next buffer is not on screen until the VBL, so its sprites
  are drawn into it then and there (`V_SORT` 3). Drawing ahead of the beam is not always fast enough: a
  sprite line costs about as long as the beam takes for a line, and with several Monoeyes high in the
  picture the beam overtook the drawing, which showed them cut or missing for a frame (seen from 1-1's
  top; it began when the drawing moved to the frame's start). So in an upright stage with the camera
  still, `ds_split` (one pass over the bands' lists, about 2,000 cycles) works out from the beam's line
  and each band's work which bands the beam would reach first, moves that line down past anything that
  crosses it, and `ds_late` draws those top bands after the logic and the scroll, once each old one to
  take off and new one to draw is either still far enough below the beam that the drawing gets there
  first or behind the beam already (`late_ok`: the work before it counted in full for the first, short
  for the second): they show a frame later, but whole. (A fixed wait to line 128 let the drawing catch
  up with the beam when the bands above were empty: in `pit_enemies` Pit and the snakes went missing
  for 80 frames in a row; waiting for the lowest one cost many frames.) If the camera moved meanwhile only their old ones are taken off. A fuller analysis (each band's
  old ones counted apart) cost 7,000 cycles a frame and many more lost frames; a limit on how far down
  the split may go left the cuts in (a line of Monoeyes reaches down the picture). It costs the crowded
  scenes some frames (see the timing below). Within a band the one asked for first
  (Pit) comes last, in front. In the upright stages the four buffers hold one picture, so what a sprite
  covered is not saved: it comes from a buffer with no sprites at the same world line (`rs_clean`,
  `clean_src`; a slot then holds its lines with bit 15 set, bit 14 for one word wide, its address and its
  ring line). `ds_now` files each such sprite in a list per band of its save area (`V_OHA`, through the
  slot's byte 8), and next frame `ds_flush` takes the old ones of a band off four bands before drawing it
  (`old_list`; a picture is 32 lines at most), with one test of a byte for an empty band. With the camera
  still the new sprites go into the other save area (`V_AREA`). The sideways buffers differ, so there the
  sprites' lines are saved and all put back first (in the order drawn, `V_ORD`); a sprite one word wide
  (bit 14 of its lines) saves and puts back 8 bytes a line. The sky's pictures are 24 lines, most of them
  empty: `sky_draw_object` draws only the lines from the first to the last with something in them, one
  word wide when the right 8 pixels are empty (the sky with its enemies lost 39 frames of 968 before, none
  after). `ds_now` itself leaves out the empty lines (mask 0) at the top and bottom of any picture, before
  it saves or draws (a few lines in twenty). The fortress and the rooms are drawn as
  before (three buffers in turn). A slot left from an upright stage on another screen is only emptied
  (`rs_one`, `fort_restore` masks the bits). Pieces that sit side by side on the NES are drawn as one
  16-pixel-wide picture (the jumper's rows, a flyer of the flock), made by `compose` in
  `tools/make_w1.py`; `draw_sprite`'s plane loop is unrolled and rotates (`ror.l`) rather than shifts. A
  picture 8 pixels wide (slot + `$80`) that does not reach the second word, or any picture not shifted,
  is drawn into the first word only, in half the time.
  (Before: the sprites were redrawn on the buffer shown after the logic, waiting for the beam
  (`wait_beam`, `sprite_bands`, `V_DRAWC`): the waiting took 20,000 to 40,000 cycles a frame in the
  crowded scenes, and sprites the beam overtook were shown taken off. Measured in the platform scene with
  `PROF=8`: logic about 31,000 cycles, putting back 15,000, saving 13,600, drawing 60,000 for 12 sprites
  of 136 lines, the callers 14,000.)
- **Controls (decided by the author)**: up jumps (NES A, held for height), fire shoots (NES B), down ducks
  or drops through. Up pushed while fire is held aims upward (NES up) until up is let go. Keys: cursor keys,
  Space or Alt = fire. Esc or Tab opens the NES's pause screen (`pause.s`); in it, Esc or Tab goes back
  (the stage is drawn again by `stage_view`), Q leaves the game. Return is SELECT (the hammer in hand or
  away, in the fortress). `read_pad` in `main.s` turns this into NES pad bits.
- **Pit behind the stage's picture** (Worlds 1 and 3 and their chambers): the NES gives Pit's sprites the
  priority bit when `$0722` has bit 7 (`$C4DF`): set in Worlds 1 and 3, their chambers and the corridor,
  clear in World 2 (its rooms too), the fortresses and the sky (checked in OAM). So bushes, pillars, the
  ground's edge and the rooms' pools stand in front of him. `bh_draw` (`ds_now` for slots 0 and 1 in an
  upright stage) draws him only where the background is ST colour 0, read from a buffer with no sprites
  at the same world line (`clean_src` for `V_K`); in a chamber (`bh_room`, `V_RBHON`) from buffer 1, the
  room's clean copy, at the same place. A background colour that maps to black does not hide him. The
  background at a place does not change, so each line's mask (the four planes ORed, inverted, two groups
  in a long) is kept in a ring of 32 lines tagged with group and world line (`V_BHM`, `V_BHT`, stored
  twice so a picture reads straight through), and each of Pit's two pictures keeps its last key (line,
  lines, group: `V_BHKEY`): standing or walking along a block reads no background, a jump only the lines
  newly reached, and a picture with no colour under it takes the plain drawing (`ds_plain`). The drawing
  has `ds_plain`'s three cases (one word unshifted, right shifts 1-8, 9-15 as 7-1 to the left).
  `bh_forget` clears it all (a new stage, into and out of a room). `make NOBH=1` (`pit_test.py` takes it
  from the environment) leaves Pit in front, to time the difference. The stages' blocks share ST colours
  1-7 with the sprites (1-1 has 2,228 such pixels), so plane 3 alone cannot tell colour from backdrop.
- **A scroll step put off** (`step_late`, `V_DEFER`, not on the STE): when the camera has moved, the next
  buffer's sprites are all drawn at the frame's end (`sprite_queue`), and a late frame showed that
  buffer half drawn: on 1-2's platforms the platform, a Monoeye or half of Pit went missing every other
  frame. Now `show` keeps the buffer shown for one more frame when the beam is already past window line
  120 (and no VBL has come); the next step is then four lines (`V_PENDN` lines pending for the old
  buffer). Estimating the sprites' work instead put off too many steps and left whole frames empty.
- **Timing with sound**: frames lost with a song playing, as the tests run now: hopper 16 (of 100),
  platform 16 (of 190), feather 16 (of 350), crawler 16 (of 700), w3_50 34 (of 1129) (Pit behind the
  stage's picture and `late_ok`; before them 10, 14, 9, 0 and 7), w2_frog 14 (of 632), w2_lava 9 (of 658),
  sky_enemies 0 (of 968), fort_hammer 14 (of 388); the others lose 0 to 2 (the fortress's rooms change
  without loss now: `fort_pre`). In the sideways and fortress scenes that still lose frames the drawing
  is most of it: about 500 cycles a sprite line sideways (saving and drawing), 400 in the fortress, and
  12 to 15 sprites of 120 to 170 lines. Before the sprites were drawn at the frame's start: 26, 30, 19, 61, 27, 18, 80
  and 18. The scroll's allowance (`W2WORK`) was tried at 12, 48 and 96: no better than 24 (the sky lost
  more with more). A count of -1 is a first frame that ended late and was caught up. With the engine left out
  (`NOSND=1`) the crowded scenes lose 6 to 11 fewer.
- **Timing**: `pit_test.py` lists the frames that took more than a VBL. A Hatari profile was tried but gave
  no data with the debugger's breakpoints. Variables for the test build (given to `pit_test.py` through the
  environment, so its own `make` uses them): `PROF=8` writes `PROF.BIN` with MFP timer A's count (651
  cycles a count) at marks through the frame (`pmark`, 10 bytes each through trap 9) and the time spent
  between `pbeg`/`pend` pairs, with the sprites, their lines and `ds_now`'s time per frame (`test.s`,
  kept in `.text.late` and `.stack.prof` so that it moves little other code; `PROFD`, the timings
  inside the drawing, is left out of the sky's build, whose test tables leave no room for them), `PROF=1` draws no sprites, `PROF=2` runs no enemies, `PROF=4` writes `PROF.BIN` (in the test's GEMDOS folder: per frame the
  window line at the start, after the logic and after the drawing, each with the VBLs gone by). That showed
  a 16 x 16 sprite took about 10,000 cycles; `draw_sprite` now shifts by 9-15 as 7-1 to the left and leaves
  plane 3 out (sprites use colours 0-7; `make_w1.py` checks it), which brought the hopper scene from 26 lost
  frames in 100 to none, the platform scene from 31 in 190 to 12. Drawing band by band behind the beam was
  tried and was slower than one wait for the lowest sprite. `wait_beam` does not wait at all when the beam is
  far enough above the highest sprite (this frame or the last) to finish the drawing first, by the time the
  last such drawing took (`V_DRAWC`): racing ahead of the beam instead of behind it. The band test (above)
  replaced the wait for the lowest sprite: with Pit at the top and platforms below, the drawing now starts
  with the beam between them; the platform scene went from 13 lost frames in 190 to 9. (All that waiting
  is gone now: see the sprites in the stages.) `PROF` runs leave the profile in `build/PROF.BIN`.
- **Test against the NES**: `tools/pit_test.py ext/KidIcarus.nes tools/scripts/pit_walk.txt --tos <etos512k.img>`
  plays the script on the NES runner and on a test build in Hatari (`make -C atari_st test`: scripted pad,
  log written to a GEMDOS drive) and compares Pit's x, y and the camera every frame, and counts frames that
  took more than one VBL; the arrows are compared too. `--start X,Y` places Pit on both (`pit_fall.txt` from
  34,100 moves the camera). The walkers, the flock, the second group, Pit's health, hurt counter and hearts
  are compared too, and the NES's enemies and frame counter at the start are copied into the test build. Scripts: pit_walk, pit_climb, pit_more,
  pit_fall, pit_shoot, pit_enemies, pit_kill and pit_heart (both `--start 110,60`). `--state FILE` starts both
  from a saved NES state in World 1 (the ST gets its stage, camera, Pit, enemies and the NES's random byte
  each frame; `build/w1_2.pkl` from `tools/scripts/to_1_2.txt` must hold 1-2's start). States come from
  `tools/make_*_state.py` (drag the camera up with Pit held high, then settle): jumper, flock (`--frames
  540`), jumper2, crawler, hopper (1-2, `--frames 100`: Pit then falls out, and the test stops there),
  platform (1-2, `--frames 190`). The NES's state is taken after its frame's logic has finished
  (`finish_nmi`), and NES lag frames (the frame counter did not move) are left out of the comparison; with
  lag the script's input reaches the two at different frames, so crowded tests stop early. In World 1
  the ST plays the script by its steps: lag frames before the NES's first finished frame (1-1's state
  from `to_1_1.txt` has one) took input too, so that many frames come off the script's front
  (`LEAD_LAGS`); without it the ST ran a frame behind and `pit_walk` differed in 289 frames.
  **Check the fixtures first**: a missing `--state` stops `pit_test.py` unless it is a stage's start
  (`build/wN_M.pkl`, made from `tools/scripts/to_N_M.txt`); other states come from their own tools. Make
  the intended checkpoint first and check its area and stage; a file's name is not proof. Room tests also need
  `atari_st/build/pw` to exist and `TOS` set to the local image's absolute path.
- **Stages**: `tools/make_w1.py` writes all three World 1 stages and a `stage_table` of offsets (the PRG
  has no relocations); `new_stage` in `main.s` copies one into the `V_S...` pointers. ST colours 0-7 are
  fixed for the sprites, 8-15 are the stage's background. `make START_STAGE=1` (or 2) begins in 1-2 (1-3);
  `make START_EXIT=1` begins at 1-1's top beside the exit, to check it. The test build needs Hatari with
  1 MB (`pit_test.py` asks for it) because of its log; the game itself fits the 512 KB machine, but only
  just: program, 256,000 bytes of buffers and two areas of 41 sprite save slots (each slot sized for the
  largest piece, Pit's 17-line body; only two buffers have sprites at a time, `V_AREA` says which area
  each uses: 21 KB) come to about 375 KB of the 406 KB free (EmuTOS 512k leaves less:
  at 55 KB of slots, and again at a 102 KB program, it refused to start there). So each stage's blocks
  and maps are packed (LZ4, `tools/lzpack.py`) and unpacked into `stage_buf` when the stage starts (37 KB
  down to 11 KB plus a 15 KB buffer); check a play build on a 512 KB machine after anything large. Pit's
  frames are kept in palette 0 only (8 KB instead of 33 KB): his three hurt palettes are made while drawing
  by `pit_recol`, which `make_w1.py` writes into `recol.s` (palette 0 is ST colours 1-3, so a line is a few
  ANDs and ORs of planes 0 and 1); the program was about 101 KB then. Generated code goes into its own included file:
  a `.text` inside `w1.s` puts the listing out of step with the symbols and `check_reach.py` then reports
  false branches. After a failed link, delete `build/obj/icarus.elf` (make would take the old one). Save-slot addresses pass 32 KB, so they are added as longs.
- `.data` (the variables) comes first in the program, so only the first 32 KB of code reach it with a
  PC-relative operand; the code is past that now. Later code uses `(%a5)`: the test build's own variables
  moved into `vars` (`V_TV`) for that. The link fails with "relocation truncated ... against `.data'".
  The other way, the first code no longer reaches the tables after the code: there `far table,%aN`
  (a macro: `lea _start(%pc)` plus the table's link address, the image being linked at 0) replaces
  `lea table(%pc)`. Code called from both ends (`lz.s`, `test.s`, `sound.s`) is included in the middle;
  `check_reach.py` now runs on the test build too (a `bsr` that wrapped there hung every test).
- **Memory, measured**: EmuTOS 512k starts the game only up to about 392 KB in all (program, four
  buffers, save slots, 2 KB kept for the stack at the top: `STACKRES`); the author's TOS 1.02 leaves
  406 KB. The buffers are 392 lines each (62,720 bytes: the ring and its copy, no spare), and the
  program's own 4 KB stack section, which nothing used, is gone. With the sound in the game the program
  came to about 115 KB with the pause and entry screens' data in it (116.5 KB was 2 KB under EmuTOS's
  limit then): so the pause screen's data (6.2 KB, packed to
  1.9 KB) is unpacked when it opens into a scroll buffer that is not the one shown (`V_UNP`; the stage
  is drawn again in all four afterwards), the entry screen's (3.5 KB to 1.4 KB) into `stage_buf` with
  its name table first, which is the copy typed into (`pack_tail` in `make_w1.py`: `o_...` are the
  labels' places in the unpacked bytes). The entry screen's pack is a file (`ENTRY.DAT`, pack 18) since
  World 3's fortress: about 390 KB in all then. Keeping the fortress's tables in `stage_buf` instead of
  the pack buffer was tried: the largest fortress's blocks and pictures fill 14.9 KB of its 15.2, so
  `stage_buf` grew more than the pack buffer shrank. The pause pack is now `PAUSE.DAT` (23), read into
  scroll buffer 0 and unpacked into another buffer, never over its compressed input.
- **Overlays** (decided with the author: the game must keep starting on EmuTOS 512k): code that only one
  part of the game runs is linked to run in a hole in the program, `ovl_area`, and read from a file of
  DATA when that part starts (`ovl_load` in `disk.s`, `V_OVL` says which is in). The play build links
  with `link_ovl.ld`: the hole is where that code would be, so the overlays reach the rest of the code
  with 16-bit branches as before; its size is the largest overlay's (a first link with `OVL_SIZE` 0,
  then the real one, `--no-check-sections`); `objcopy -j .text` makes the program and `-j .ovlf` the
  overlay, packed by `lzpack.py` into `DATA\OVLF.DAT` (pack 19, a name only in `make_w1.py`). The test,
  check and `EMBED` builds link with `link.ld`, which puts the overlays' sections in the program like any
  code, with the sky before the fortress to keep calls in reach. `check_reach.py` checks the overlays'
  branches from their first labels (`ovlf_start`, `ovls_start`). `fortobj.s`, `fortmore.s` and
  `fortboss.s` (8.2 KB) are loaded by `fort_start`; `skyenemy.s`, sky setup, camera and screen loop
  share the hole (`.text.ovls`, `OVLS.DAT`, pack 22). Pack 21 is the sky's pictures, not its code.
  `w2_start` loads 22 before any sky-overlay call or stage unpacking, and for World 2's own stages pack 26
  (`OVLW.DAT`, `.text.ovlw`): `w2enemy.s`, World 2's enemies (3.2 KB), but `w2_screen`, `w2h_hop` and
  `w2t_steal`, which the stage's item, the sky and World 3's thief call, stay in the program. The
  frame calls it through `w2_enemies_far`, it reaches `sample_at` through `sample_at_far`. Only the
  play build has the section; the test builds keep `w2enemy.s` in `.text` (in the flat link a
  section of its own put its calls out of reach). Main code calls each overlay
  only in its own world; `new_stage` clears the
  hammer in hand and the eggplant outside one (their code is in the overlay).
  **Keeping under the limit**: new code for one part of the game goes into that part's overlay, not
  `.text`. After adding code, look at `.text`'s size (`objdump -h build/obj/icarus.elf`) and boot the play
  disk on EmuTOS 512k. Measured by padding the program: it starts up to about 110,200 bytes of
  `ICARUS.PRG` and not at 110,470 (the sky world in `.text` made it 113 KB and the game stopped starting).
  The sky overlay and external pause pack brought it to 107,444 bytes; with the sprites drawn at the
  frame's start, the band lists and the sky's trimmed pictures it is 108,624; with the fortress's
  rooms made while Pit goes out and the sprites' empty lines left out, 109,362; 109,382 with the STE's
  variables; 109,910 with the top bands drawn late (a test build at 110,248 still started); 110,150
  with Pit behind the stage's picture and `late_ok` (Medusa's two tables went into the sky's overlay,
  `skytab.s`, for room); 110,260 with the put-off scroll step; 107,532 with World 2's enemies an
  overlay and `bh_flags` (it starts on EmuTOS 512k).
- Branches across the code: the first code no longer reaches the last with a 16-bit branch either
  (`check_reach.py` says so): such calls go through a stub in the middle (`draw_boss_far`,
  `draw_shop_far`, `nes_row_far`, `draw_sprite_far`, `pw_text_far`, with `snd_stop`, `stage_music` and
  `stage_sound` in `main.s` before `lz.s`). The tightest is the sky's test build with enemies
  (`TEST_SKY_ENEMIES`): its tables come first and the fortress's overlay comes after the sky's, so
  code added to `.text` or the sky's overlay pushes the fortress's calls out of reach there first
  (`db_cents` now does its own `nes_row` and calls `draw_sprite_far` with `fcall`). A check build assembled by a tool (`room_test.py`, `sound_test.py`) is not
  checked: after adding code, run `check_reach.py` on its ELF if it hangs.
- **No absolute addresses of labels**: the PRG has no relocations, so `jsr label`, `jmp label`, `lea
  label` or `pea label` goes to the link address and crashes (13 such calls in the fortress overlay
  broke Pandora's end). Use `bsr`/`bra`, `(%pc)`, `far`, or `fcall label` (a PC-relative call to any
  distance that keeps every register; `main.s`), which the overlays use where no stub reaches in the
  test build. `check_reach.py` stops the build on any of them.
- Far data: `w1.s` is `.rodata`, after all the code, and a PC-relative operand reaches 32 KB; tables used by
  code far from the start go through `stage_table` (`lea stage_table(%pc),%a0` then `add.l #x-stage_table,%a0`),
  as the font, Pit's frames, the arrows, flames and crystals, the pause, entry, title and fortress data do. The link fails with "relocation truncated" when one
  is out of reach.
- Emulator: Hatari 2.4 or later with EmuTOS 512k (never committed; the nes2st repo has a copy). A headless
  check: `SDL_VIDEODRIVER=dummy hatari --tos etos512k.img --machine st --memsize 0 --disk-a KID001.ST
  --auto 'A:\ICARUS.PRG' --fast-forward true --sound off --avirecord --avi-file out.avi --run-vbls 1500`,
  then pick frames out of the AVI with ffmpeg. **A recording made with `--fast-forward true` leaves frames
  out**: a picture that shakes or sprites that come and go every other frame look fine in it. To look at
  the picture, record with `--fast-forward false --frameskips 0` and compare frames that follow each
  other (the rooms' shake and the flyers that went missing were both there for weeks). Keys can be sent with `--cmd-fifo FIFO` and lines such as
  `hatari-event keydown 72` / `keyup 72` (ST scan codes) written to the FIFO while it runs. A single
  character is taken as that key, not a scan code: Esc is `keydown 01`, not `keydown 1`.

## 5. Layout

```
tools/nesrun.py          headless NES runner (py65, MMC1 with CHR RAM, NTSC frame, simple PPU):
                         code/data log, PNG pictures, RAM and WRAM dumps, pokes into RAM or WRAM,
                         `--save`/`--load` states; tools/scripts/*.txt are its input scripts (`fuzz N SEED`)
tools/romrev.py          which ROM dump a file is (Rev 1 or the earlier revision) and where its tables are
tools/world1.py          World 1's stages from the ROM (screens, chunks, metatiles, palettes); --png pictures
tools/world2.py          World 2's stages from the ROM (bank 2's tables); --png pictures
tools/world3.py          World 3's stages from the ROM (World 1's formats at World 3's places); --png pictures
tools/sky.py             the sky world's stage from the ROM; tools/sky_test.py compares it with the NES
tools/make_w1.py         ROM -> atari_st/build/generated/w1.s: ST palette, blocks, stage map, Pit's poses (built
                         by the game's own routine in py65), status digits
tools/pit_test.py        the same pad script on the NES and the ST, compared frame by frame
tools/password.py        passwords made and read as the NES does
tools/fortress.py        a fortress's rooms from the ROM (World 1's, World 2's)
tools/make_fort_states.py NES states in the fortress for the tests
tools/make_*_state.py    NES states for the enemy tests (jumper, flock, jumper2, crawler, hopper, platform), the
                         chambers (make_room_state.py) and places further on in World 2's stages
                         (make_w2_state.py)
tools/room_test.py       a chamber on the NES and a check build, compared (scripts tools/scripts/roomNN.py)
tools/disasm.py          ROM + code/data logs + notes -> ca65 source in build/disasm (never committed);
                         `--check` rebuilds the PRG with ca65/ld65 and compares byte for byte. Banks 0-6
                         are segments at $8000, bank 7 the FIXED segment at $C000
disassembly/notes/*.cfg  our names and notes (format at the top of tools/disasm.py)
atari_st/Makefile        build: as -> ld -> check_reach -> objcopy -> PRG -> the .st. `make` makes build/ICARUS.ST
                         and nothing else to take away: object, listing and ICARUS.PRG stay in build/obj.
                         `make_disk.py` puts the .PRG, README or CONTROLS files and save files (.SAV) in the disk's root and any
                         other file (`DISK_FILES`: the packs in build/data) into the folder DATA
atari_st/link.ld         one flat section (from the Zelda port): the test, check and EMBED builds
atari_st/link_ovl.ld     the play build's: the same with a hole for the overlays (fortress code, sky world)
atari_st/src/main.s      start-up, IKBD, the four scroll buffers, sprites (save slots per buffer), the status,
                         the frame loop
atari_st/src/pit.s       Pit's movement, shooting, the arrows and the camera, from the NES code
atari_st/src/enemies.s   the walking enemies: appearing, walking, falling, hits, hurting Pit, hearts
atari_st/src/jumper.s    the jumper (type $68) and its probes
atari_st/src/flock.s     the flock (type $08) the jumper's probes wake
atari_st/src/group2.s    the second enemy group: flyer ($40), crawler ($28), hopper ($50), platform ($78), placing
atari_st/src/popup.s     the pop-up (type $18) and its shot
atari_st/src/password.s  the "SACRED WORDS" screen and its password, the menu, the record, "ENTER SACRED
                         WORDS"
atari_st/src/score.s     score and skill
atari_st/src/sound.s     the NES's sound engine for the YM2149: songs, effects, the NES's sound chip in small,
                         YM output
tools/sound_nes.py       the NES's sound engine alone (py65): register writes a frame, a game's requests
tools/sound_model.py     the NES's sound registers -> the YM's: the model sound.s follows
tools/sound_test.py      the ST's sound engine against the NES's, frame by frame
tools/sound_tests.sh     that for every effect, song and a dozen mixes
atari_st/src/corridor.s  the score corridor between stages and its tally
atari_st/src/chamber.s   the chambers behind the doors: the room, the way in and back, the treasure chamber
atari_st/src/shop.s      the chambers' text, the shop and the black market, the training room, the god's
                         chamber, the sacred treasures' switch
atari_st/src/pause.s     the pause screen: numbers, bars, the items' pictures
atari_st/src/title.s     the title
atari_st/src/fortress.s  World 1's fortress: its rooms, Pit going from room to room
atari_st/src/fortobj.s   the fortress's enemies: flyers, walkers, snakes, the eggplant wizards; Pit as an eggplant
atari_st/src/fortmore.s  the hospital, the shop, kind 5's swords, the hammer, statues and centurions, the map,
                         the status row
atari_st/src/fortboss.s  the boss's rooms: Twinbellows, his fireballs and burst, the centurions and their arrows;
                         World 2's boss (the head and its body); World 3's, Pandora, and her little ones
atari_st/src/world2.s    the sideways stages: the eight buffers, their scrolling, the camera, samples
atari_st/src/w2enemy.s   World 2's enemies: the snakes from the jars, the pop-up and its shot, type $48, the second
                         group ($20, $28, $38, $40, $50) and the moving platforms
atari_st/src/item.s      the stage's item (the harp, the drink) and the harp's effect: enemies as hammers
atari_st/src/disk.s      the packs: files in the disk's folder DATA (play build) or bytes in the program
atari_st/src/test.s      the test build's scripted pad and log
atari_st/src/lz.s        LZ4 unpacker (from the Zelda port; tools/lzpack.py packs)
atari_st/tools/          make_prg.py, make_disk.py, lzpack.py, check_reach.py (from the Zelda port)
PLAN.md                  what is left
```
