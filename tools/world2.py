#!/usr/bin/env python3
"""World 2 (the three sideways stages) from your own Kid Icarus ROM: stage maps, tiles, palettes.

World 2's code is the second half of bank 2 (its row of JMPs is at $99B8, copied to $7F00) and it reads its
tables from bank 2 itself, not from WRAM as World 1 does. The format is World 1's (tools/world1.py):
  * $BB04 + 2*stage: the stage's list of screens, the leftmost first, ending with a high byte of $FF
    (27, 30 and 30 screens). A screen is 16 x 15 metatiles; the stage is the screens side by side.
  * a screen: its palette, then entries of position, chunk, palette until $FD (bank 2 $AE60).
  * $BBE2 + 2*chunk: the chunks; $B930 + 4*metatile: four tiles (bank 2 $ACF4).
  * palette of a stage: 32 bytes ending at $BE36 + byte[$BE33 + stage] (bank 2 $AAC7).
  * The CHR RAM (fixed bank $C0C9, source page $C152[area] = $C8): bank 0 $8000-$9FFF with bank 1
    $8800-$8BFF at $0C00 and bank 1 $8C00-$8FFF at $1C00.
The game keeps two screens of metatiles in RAM ($0500 for even screens, $05F0 for odd ones) and builds the
next one as the camera comes to it.

    tools/world2.py ext/KidIcarus.nes --png build/w2/stage     (one picture per stage)
"""
import argparse
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import world1  # noqa: E402

BANK = 0x4000


class World2(world1.World1):
    SCREENS, CHUNKS, METATILES, PAL_END, PAL = 0xBB04, 0xBBE2, 0xB930, 0xBE33, 0xBE36

    def __init__(self, rom_path):
        super().__init__(rom_path)
        self.b2 = self.prg[2 * BANK:3 * BANK]
        b0, b1 = self.prg[0:BANK], self.prg[BANK:2 * BANK]
        self.chr = bytes(b0[0x0000:0x0C00] + b1[0x0800:0x0C00] + b0[0x1000:0x1C00] + b1[0x0C00:0x1000])

    def b(self, a):
        return self.b2[a - 0x8000]

    def doors(self, stage):
        """(screen, position, door) of the stage's chamber doors: the table at $F037 in the fixed bank (bank 2
        $99F6 points at it), four bytes an entry as World 1's at $F001."""
        f = self.prg[7 * BANK:]
        p = 0xF037 - 0xC000
        out = []
        while f[p] != 0xFF:
            if f[p] == stage:
                out.append((f[p + 1], f[p + 2], f[p + 3]))
            p += 4
        return out

    def stage_map(self, stage):
        """The whole stage: 15 rows of 16 * screens metatiles, and a parallel array of palettes."""
        rows = [[] for _ in range(15)]
        pals = [[] for _ in range(15)]
        doors = self.doors(stage)
        for k, ptr in enumerate(self.screens(stage)):
            mt, attr = self.screen(ptr, [(p, d) for sc, p, d in doors if sc == k])
            for y in range(15):
                rows[y] += list(mt[y * 16:(y + 1) * 16])
                for x in range(16):
                    a = attr[(y // 2) * 8 + x // 2]
                    sh = ((y & 1) << 1) | (x & 1)
                    pals[y].append((a >> (2 * sh)) & 3)
        return rows, pals


def render(w2, stage, path):
    from PIL import Image
    from nesrun import NES_RGB
    rows, pals = w2.stage_map(stage)
    pal = w2.palette(stage)
    img = Image.new("RGB", (len(rows[0]) * 16, 240))
    px = img.load()
    cache = {}
    for my, row in enumerate(rows):
        for mx, m in enumerate(row):
            p = pals[my][mx]
            for k, t in enumerate(w2.metatile(m)):
                if t not in cache:
                    cache[t] = w2.tile_pixels(t)
                tp = cache[t]
                ox, oy = mx * 16 + (k & 1) * 8, my * 16 + (k >> 1) * 8
                for y in range(8):
                    for x in range(8):
                        c = tp[y][x]
                        px[ox + x, oy + y] = NES_RGB[pal[p * 4 + c] & 0x3F if c else pal[0] & 0x3F]
    img.save(path)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("rom")
    ap.add_argument("--png", help="write <prefix>_<stage>.png pictures of the three stages")
    args = ap.parse_args()
    w2 = World2(args.rom)
    for s in range(3):
        rows, _ = w2.stage_map(s)
        cells = sum(len(r) for r in rows)
        # how much of the picture changes when it moves one metatile: cells unlike their right neighbour
        edges = sum(1 for r in rows for x in range(len(r) - 1) if r[x] != r[x + 1])
        print("stage 2-%d: %d screens, %d of %d cells differ from the next one to the right" %
              (s + 1, len(w2.screens(s)), edges, cells), file=sys.stderr)
        if args.png:
            os.makedirs(os.path.dirname(args.png) or ".", exist_ok=True)
            render(w2, s, "%s_%d.png" % (args.png, s + 1))


if __name__ == "__main__":
    main()
