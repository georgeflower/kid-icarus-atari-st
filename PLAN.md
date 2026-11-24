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

- Screen (decided): the 256-pixel playfield centred, hearts and health in the side margins, 200 lines
  of view with the camera following Pit. Overscan for the full 240 lines: maybe later, as an option.
- Vertical scrolling at 60 Hz within the frame budget; the left-right wrap.
- Pit: walking, jumping, ducking, shooting, the speeds and timings from the disassembly.
- Then World 1's enemies, doors, hearts, the three stages, and the first fortress.
- Controls: to be decided with the author (joystick fire = shoot, up = jump, as on the NES, or a key).
- Check against the NES runner frame by frame with the same input.
- First playable image: the next `KID###.ST` after the start-up check (`KID001.ST`).

## 3. Later

- World 2 (sideways scrolling), World 3, the fortresses, the sky world and the final shooter stage.
- Title, menu, passwords, the endings.
- Music and sound: the ROM's own sound driver run in py65 and converted to YM2149, as in the Zelda port.
