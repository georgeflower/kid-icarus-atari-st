# Plan

The first aim (decided): the disassembly, then World 1 by hand as a playable disk image, starting with
the vertical scrolling and Pit's movement so the feel can be judged early.

## 1. Disassembly

- Done: `tools/nesrun.py` for MMC1 with CHR RAM, `tools/disasm.py` for 16 KB banks (byte-exact ca65
  check), a way into every area through the CONTINUE slot, and the first notes (areas, stages, WRAM).
  With the start of each area traced, about 28% of the PRG is code so far.
- Next: trace each area further (stage ends, doors, shops, bosses, dying, the password screen) so the log
  covers the code that matters; map banks 0, 1 and 6.
- Find and write down: the level format (vertical, sideways, fortress rooms), how the CHR RAM is filled,
  Pit's movement and collision, arrows, enemies and their spawning, hearts and health, the shops and
  chambers, passwords, and the sound driver.

## 2. World 1 by hand

- Done (`KID002.ST`): stage 1-1 from the ROM, the four-buffer scroll at 60 Hz with the NES camera rule, Pit
  walking, jumping, ducking, aiming up, dropping through platforms, wrapping left-right, with the NES's own
  speeds and collision. Four test scripts match the NES frame by frame, and no frame is over budget.
  The status shows the heart, 000 and a full health bar. Falling off the bottom restarts the stage.
- Done (`KID003.ST`): shooting: the arrows up, left and right, with their range and blocks, as on the NES
  (test script pit_shoot.txt matches).
- Enemies, what is known so far: World 1's enemies live in bank 2 and share routines in the fixed bank
  (hits `$D9C8`/`$DA1F`/`$DA41`, movement `$DBF8`, map samples `$E08B`, drawing `$C7D5`). The four slots at
  `$07C0`-`$07DF` (8 bytes each; type in the high five bits of byte 1) take the walking enemies; which
  type a screen gets comes from per-stage tables at `$7D3A` and `$7D6F`, indexed by the screen (`$04D1`).
  The slot at `$0750` is a bonus object placed by the table at `$7E07`. `$860D` adds `$27` to an enemy's y
  (probably the camera's move that frame; to check). Bank 2 frame order (`$8175`): Pit, arrows (`$D4DA`), then `$91F4`,
  `$8EBC`, `$862A`, `$8434`. Port them one type at a time, each checked against the NES like Pit.
- Next: the enemies of 1-1 and their colours, hearts and damage; stage 1-1's exit and stages 1-2 and 1-3;
  ice; the fortress after them. The sacred bow's longer range comes with the items.
- The view moves in two-line steps while the NES camera moves one line a frame; if that shows, eight buffers
  do not fit in 512 KB, so the fix would be sync scrolling (to try later).
- Done (`KID004.ST`): the author's controls (up jumps, fire shoots, fire + up aims up) and a pause on
  Esc/Tab (Q leaves from there).
- Menu: the NES's pause screen with the inventory (items, strength, hearts) behind Esc/Tab.

## 3. Later

- World 2 (sideways scrolling), World 3, the fortresses, the sky world and the final shooter stage.
- Title, menu, passwords, the endings.
- Music and sound: the ROM's own sound driver run in py65 and converted to YM2149, as in the Zelda port.
