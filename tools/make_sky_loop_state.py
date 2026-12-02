#!/usr/bin/env python3
"""Save a sky state just before its first loop, with the enemies left out.

    tools/make_sky_loop_state.py ROM build/s8_start.pkl build/sky_loop.pkl
"""
import pickle
import sys

import nesrun
import romrev


def skip(m):
    m.cpu.pc = (m.cpu.stPopWord() + 1) & 0xFFFF


def main():
    rom, start, out = sys.argv[1:]
    if romrev.check(rom) != romrev.REV1:
        raise SystemExit("the sky comparison needs the Rev 1 ROM")
    import __main__
    __main__.Nes, __main__.Rom = nesrun.Nes, nesrun.Rom
    with open(start, "rb") as f:
        nes = pickle.load(f)
    if bytes(nes.rom.prg) != bytes(nesrun.Rom(rom).prg):
        raise SystemExit("the sky start state was made from another ROM")
    nes.finish_nmi()
    if (nes.ram[0xA0], nes.ram[0x1B], nes.ram[0xFE]) != (8, 1, 1):
        raise SystemExit("the sky start state is not at the area's entry")
    nes.pad = 0
    nes.hooks = dict.fromkeys((0xA79B, 0xA1FD, 0xA637), skip)
    for _ in range(8000):
        nes.frame()
        if nes.ram[0x1B] == 12 and nes.ram[0xFE] >= 0xE0:
            break
    else:
        raise SystemExit("the sky camera did not reach the loop")
    nes.finish_nmi()
    nes.hooks = {}
    nes.ram[0x1C] = nes.ram[0x1D] = 0
    with open(out, "wb") as f:
        pickle.dump(nes, f)
    print("wrote", out, "camera", hex((nes.ram[0x1B] << 8 | nes.ram[0xFE]) - 0x100))


if __name__ == "__main__":
    main()
