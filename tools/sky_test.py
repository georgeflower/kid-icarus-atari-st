#!/usr/bin/env python3
"""Compare sky screen decoding and CHR with the NES's own routines.

    tools/sky_test.py ext/KidIcarus.nes
"""
import argparse

import nesrun
import romrev
import sky


def run_to(nes, address, stop, limit):
    cpu = nes.cpu
    cpu.pc = address
    for _ in range(limit):
        if cpu.pc == stop:
            return
        nes.step()
    raise RuntimeError("NES routine at $%04X did not reach $%04X" % (address, stop))


def check(rom):
    data = sky.Sky(rom)
    screens = data.screens(0)
    if len(screens) != 15:
        raise AssertionError("sky stage has %d screens, expected 15" % len(screens))
    nes = nesrun.Nes(nesrun.Rom(rom))
    nes.ram[0xA0] = 8
    # Stop at $C120, just after the area's CHR has been uploaded.
    run_to(nes, romrev.where(rom, 7, 0xC0C9), romrev.where(rom, 7, 0xC120), 100000)
    if bytes(nes.chrram) != data.chr:
        raise AssertionError("sky CHR differs from the NES upload")

    nes.prgreg = 3
    cpu = nes.cpu
    nes.ram[0x130] = 0
    cpu.stPushWord(0xFFF0 - 1)
    run_to(nes, romrev.where(rom, 3, 0xB4BE), 0xFFF0, 100000)
    if bytes(data.palette(0)) != nes.ram[0x390:0x3B0]:
        raise AssertionError("sky palette differs from the NES")
    for screen, ptr in enumerate(screens):
        nes.ram[0x4D1] = screen
        cpu.stPushWord(0xFFF0 - 1)
        run_to(nes, romrev.where(rom, 3, 0xB864), 0xFFF0, 100000)
        mt, attr = data.screen(ptr)
        mt_addr = 0x500 + (screen & 1) * 0xF0
        attr_addr = 0x400 + (screen & 1) * 0x40
        if mt != nes.ram[mt_addr:mt_addr + 0xF0]:
            raise AssertionError("screen %d metatiles differ from the NES" % screen)
        if attr != nes.ram[attr_addr:attr_addr + 0x40]:
            raise AssertionError("screen %d attributes differ from the NES" % screen)
    print("%s: CHR, palette and %d screens match the NES" % (rom, len(screens)))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("rom", nargs="+")
    for rom in ap.parse_args().rom:
        check(rom)


if __name__ == "__main__":
    main()
