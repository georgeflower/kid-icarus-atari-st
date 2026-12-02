#!/usr/bin/env python3
"""The sky world's screens, tiles and palette from a supplied Kid Icarus ROM.

Bank 3 builds the screens as World 2 does: $BE77 points to a list of screens,
$BEC1 to the chunks and $BCA3 to the metatiles. The palette is at $BF1F.
The CHR upload uses bank 1 $9800-$9FFF in place of bank 0's $8C00-$8FFF
and $9C00-$9FFF. Addresses here are those of Rev 1.

    tools/sky.py ext/KidIcarus.nes --png build/sky_stage.png
"""
import argparse
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import romrev  # noqa: E402
import world2  # noqa: E402

BANK = 0x4000


class Sky(world2.World2):
    SCREENS, CHUNKS, METATILES, PAL_END, PAL = 0xBE77, 0xBEC1, 0xBCA3, 0xBF1C, 0xBF1F

    def __init__(self, rom_path):
        revision = romrev.check(rom_path)
        self.prg = romrev.tables(rom_path)
        self.b2 = self.prg[3 * BANK:4 * BANK]
        self.pointer_shift = 5 if revision == romrev.EARLIER else 0
        b0, b1 = self.prg[:BANK], self.prg[BANK:2 * BANK]
        self.chr = bytes(b0[0x0000:0x0C00] + b1[0x1800:0x1C00] +
                         b0[0x1000:0x1C00] + b1[0x1C00:0x2000])

    def w(self, a):
        # tables() moves the tables, not the bank-3 addresses stored in them.
        return super().w(a) - self.pointer_shift

    def doors(self, stage):
        return []


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("rom")
    ap.add_argument("--png", help="write the complete sky stage as a PNG")
    args = ap.parse_args()
    sky = Sky(args.rom)
    print("sky world: %d screens" % len(sky.screens(0)), file=sys.stderr)
    if args.png:
        os.makedirs(os.path.dirname(args.png) or ".", exist_ok=True)
        world2.render(sky, 0, args.png)


if __name__ == "__main__":
    main()
