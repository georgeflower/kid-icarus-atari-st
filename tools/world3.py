#!/usr/bin/env python3
"""World 3 (the three vertical stages, area 6) from your own Kid Icarus ROM: World 1's formats, other places.

  * At area setup bank 6 copies $0F00 bytes from $A790 to WRAM $7000 (World 1's from $9940). The tables
    are World 1's, each at its own address (bank 3 reads them; World 1 -> World 3):
    $7B60 -> $769B platforms, $7BE0 -> $771B, $7BF0 -> $772B screens, $7BF6 -> $7731 the rooms' pairs,
    $7C7C -> $77AD chunks, $7CD0 -> $77E1 the second group's types, $7D05 -> $781B its jumper,
    $7D3A -> $7855 the walkers' types, $7D6F -> $788F the jumper, $7DA4/$7DA7 -> $78C9/$78CC palettes,
    $7E07 -> $792C the stage's items, $7E20 -> $7939 hit points, $7E30 -> $7949 hearts' worth,
    $7E40 -> $7959 damage (the bank's header at $803F); metatiles $799C -> $74D7.
  * Doors: the fixed bank's table at $F095 (the bank's header), as World 1's at $F001.
  * The CHR RAM: bank 0 $8000-$8BFF, bank 1 $9000-$93FF, bank 0 $9000-$9BFF, bank 1 $9400-$97FF
    (checked against the runner in 3-1).

    tools/world3.py ext/KidIcarus.nes --png build/w3     (one picture per stage)
"""
import argparse
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import world1  # noqa: E402

BANK = 0x4000


class World3(world1.World1):
    SCREENS, CHUNKS, METATILES, PAL_END, PAL = 0x772B, 0x77AD, 0x74D7, 0x78C9, 0x78CC
    DOORS = 0xF095
    # World 1's WRAM tables -> World 3's
    MAP = {0x7B60: 0x769B, 0x7BE0: 0x771B, 0x7BE8: 0x7723, 0x7BF0: 0x772B, 0x7BF6: 0x7731, 0x7C7C: 0x77AD,
           0x7CD0: 0x77E1, 0x7D05: 0x781B, 0x7D3A: 0x7855, 0x7D6F: 0x788F, 0x7DA4: 0x78C9, 0x7DA7: 0x78CC,
           0x7E07: 0x792C, 0x7E20: 0x7939, 0x7E30: 0x7949, 0x7E40: 0x7959, 0x799C: 0x74D7}

    def __init__(self, rom_path):
        super().__init__(rom_path)
        b6 = self.prg[6 * BANK:7 * BANK]
        self.wram = bytearray(0x2000)
        self.wram[0x1000:0x1F00] = b6[0x2790:0x2790 + 0xF00]
        b0, b1 = self.prg[0:BANK], self.prg[BANK:2 * BANK]
        self.chr = bytes(b0[0x0000:0x0C00] + b1[0x1000:0x1400] + b0[0x1000:0x1C00] + b1[0x1400:0x1800])

    def A(self, a):
        return self.MAP.get(a, a)

    def doors(self, stage):
        prg_f = self.prg[7 * BANK:]
        p = self.DOORS - 0xC000
        out = []
        while prg_f[p] != 0xFF:
            if prg_f[p] == stage:
                out.append((prg_f[p + 1], prg_f[p + 2], prg_f[p + 3]))
            p += 4
        return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("rom")
    ap.add_argument("--png", help="write <prefix>_<stage>.png pictures of the three stages")
    args = ap.parse_args()
    w3 = World3(args.rom)
    for s in range(3):
        print("stage 3-%d: %d screens, doors %s" % (s + 1, len(w3.screens(s)), w3.doors(s)), file=sys.stderr)
        if args.png:
            os.makedirs(os.path.dirname(args.png) or ".", exist_ok=True)
            world1.render(w3, s, "%s_%d.png" % (args.png, s + 1))


if __name__ == "__main__":
    main()
