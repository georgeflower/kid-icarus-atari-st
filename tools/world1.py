#!/usr/bin/env python3
"""World 1 (the three vertical stages) from your own Kid Icarus ROM: stage maps, tiles, palettes.

Where the data is (see AGENTS.md and disassembly/notes):
  * At area setup bank 6 copies $0F00 bytes from $9940 (World 1; $A790 is World 3) to WRAM $7000.
    Everything below is read from that block as the game sees it in WRAM.
  * $7BF0 + 2*stage: pointer to the stage's list of screens, bottom screen first, two bytes each,
    ending with a high byte of $FF. A screen is 16 x 15 metatiles (256 x 240 pixels).
  * A screen: one byte, the palette for the whole screen (0-3); then entries of three bytes
    (position y*16+x, chunk number, palette 0-3) until $FD.
  * $7C7C + 2*chunk: pointer to a chunk: rows of [hi nibble: x offset, lo nibble: count] and count
    metatile numbers; $FF ends the chunk. Rows go down from the entry's position; a row is cut at the
    screen's right edge and rows below the screen are dropped. A chunk's palette covers its rows from
    the entry's x to x + offset + count (the game's own rule, bank 2 $9885).
  * $799C + 4*metatile: four tile numbers (top left, top right, bottom left, bottom right); the
    background uses the pattern table at $1000.
  * Palette of a stage: 32 bytes ending at $7DA7 + byte[$7DA4 + stage].
  * Doors (bank 6 $94FE, table at $F001 in the fixed bank, via $7F56): entries of four bytes, stage, screen
    (from the bottom), position (y*16+x), door ($20-$26), ending with $FF; the game puts $50 at the position
    and the door one row below when it builds that screen. The stage's own exit door ($29) is in its data.
  * The CHR RAM for World 1: bank 0 $8000-$8BFF, bank 1 $8000-$83FF, bank 0 $9000-$9BFF,
    bank 1 $8400-$87FF (checked against the runner).

    tools/world1.py ext/KidIcarus.nes --png build/w1     (one picture per stage)
"""
import argparse
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import romrev  # noqa: E402

BANK = 0x4000


class World1:
    # where the tables are (World 2 has the same ones in bank 2 itself: tools/world2.py)
    SCREENS, CHUNKS, METATILES, PAL_END, PAL = 0x7BF0, 0x7C7C, 0x799C, 0x7DA4, 0x7DA7

    def __init__(self, rom_path):
        self.prg = romrev.tables(rom_path)      # (laid out as Rev 1's, whichever known dump it is)
        b6 = self.prg[6 * BANK:7 * BANK]
        self.wram = bytearray(0x2000)
        self.wram[0x1000:0x1F00] = b6[0x1940:0x1940 + 0xF00]
        b0, b1 = self.prg[0:BANK], self.prg[BANK:2 * BANK]
        self.chr = bytes(b0[0x0000:0x0C00] + b1[0x0000:0x0400] + b0[0x1000:0x1C00] + b1[0x0400:0x0800])

    def A(self, a):
        """World 1's address of a WRAM table -> this world's (World 3: tools/world3.py)."""
        return a

    def b(self, a):
        return self.wram[a - 0x6000]

    def w(self, a):
        return self.b(a) | self.b(a + 1) << 8

    def screens(self, stage):
        p = self.w(self.SCREENS + 2 * stage)
        out = []
        while self.b(p + 1) != 0xFF:
            out.append(self.w(p))
            p += 2
        return out

    def palette(self, stage):
        y = self.b(self.PAL_END + stage)
        return [self.b(self.PAL + y - 31 + i) for i in range(32)]

    def doors(self, stage):
        """(screen, position, door) of the stage's doors, from the table at $F001."""
        prg_f = self.prg[7 * BANK:]
        p = 0xF001 - 0xC000
        out = []
        while prg_f[p] != 0xFF:
            if prg_f[p] == stage:
                out.append((prg_f[p + 1], prg_f[p + 2], prg_f[p + 3]))
            p += 4
        return out

    def screen(self, ptr, doors=()):
        """16 x 15 metatile numbers and 8 x 8 attribute bytes, as bank 2 $978E builds them (and bank 6
        $94FE puts the doors in)."""
        mt = bytearray(240)
        attr = bytearray([(0x00, 0x55, 0xAA, 0xFF)[self.b(ptr) & 3]] * 64)
        i = 1
        while self.b(ptr + i) != 0xFD:
            pos, chunk, pal = self.b(ptr + i), self.b(ptr + i + 1), self.b(ptr + i + 2)
            i += 3
            q = self.w(self.CHUNKS + 2 * chunk)
            row = 0
            while True:
                if (pos & 0xF0) + row * 16 >= 0xF0 or self.b(q) == 0xFF:
                    break
                hdr = self.b(q)
                n = hdr & 15
                data = [self.b(q + 1 + k) for k in range(n)]
                self._attr(attr, pos, row, hdr, pal)
                start = (row * 16 + (hdr >> 4) + pos) & 0xFF
                for k in range(n):
                    a = start + k
                    if a < 240:
                        mt[a] = data[k]
                    if (a & 15) >= 15:
                        break
                q += 1 + n
                row += 1
        for pos, door in doors:
            mt[pos] = 0x50
            if pos + 16 < 240:
                mt[pos + 16] = door
        return mt, attr

    @staticmethod
    def _attr(attr, pos, row, hdr, pal):
        width = (hdr >> 4) + (hdr & 15)
        x0 = pos & 15
        if x0 + width >= 16:
            width = 16 - x0
        for c in range(width):
            a = (row * 16 + pos + c) & 0xFF
            idx = ((a & 0xE0) >> 2) + ((a & 0x0F) >> 1)
            sh = ((a & 0x10) >> 3) | (a & 1)
            mask = 3 << (2 * sh) if sh else 3
            v = attr[idx] & ~mask & 0xFF
            if pal & 2:
                v |= 0xAA & mask
            if pal & 1:
                v |= 0x55 & mask
            if idx < 64:
                attr[idx] = v

    def metatile(self, m):
        return [self.b(self.METATILES + 4 * m + k) for k in range(4)]

    def stage_map(self, stage):
        """The whole stage, top screen first: rows of 16 metatiles, and a parallel array of palettes."""
        rows, pals = [], []
        doors = self.doors(stage)
        scr = self.screens(stage)
        for k in reversed(range(len(scr))):
            mt, attr = self.screen(scr[k], [(p, d) for s, p, d in doors if s == k])
            for y in range(15):
                rows.append(list(mt[y * 16:(y + 1) * 16]))
                pr = []
                for x in range(16):
                    a = attr[(y // 2) * 8 + x // 2]
                    sh = ((y & 1) << 1) | (x & 1)
                    pr.append((a >> (2 * sh)) & 3)
                pals.append(pr)
        return rows, pals

    def tile_pixels(self, t, base=0x1000):
        o = base + t * 16
        return [[((self.chr[o + y] >> (7 - x)) & 1) | (((self.chr[o + 8 + y] >> (7 - x)) & 1) << 1)
                 for x in range(8)] for y in range(8)]


def render(w1, stage, path):
    from PIL import Image
    sys.path.insert(0, os.path.dirname(__file__))
    from nesrun import NES_RGB
    rows, pals = w1.stage_map(stage)
    pal = w1.palette(stage)
    img = Image.new("RGB", (256, len(rows) * 16))
    px = img.load()
    cache = {}
    for my, row in enumerate(rows):
        for mx, m in enumerate(row):
            p = pals[my][mx]
            for k, t in enumerate(w1.metatile(m)):
                if t not in cache:
                    cache[t] = w1.tile_pixels(t)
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
    w1 = World1(args.rom)
    for s in range(3):
        print("stage 1-%d: %d screens" % (s + 1, len(w1.screens(s))), file=sys.stderr)
        if args.png:
            os.makedirs(os.path.dirname(args.png) or ".", exist_ok=True)
            render(w1, s, "%s_%d.png" % (args.png, s + 1))


if __name__ == "__main__":
    main()
