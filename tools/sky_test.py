#!/usr/bin/env python3
"""Compare sky screen decoding and CHR with the NES's own routines.

    tools/sky_test.py ext/KidIcarus.nes
"""
import argparse

import make_w1
import nesrun
import romrev
import sky
import world2


def check_pack(world, stage):
    base = make_w1.Palette()
    base.nes = list(make_w1.SKY_COLOURS if isinstance(world, sky.Sky) else make_w1.FIXED_COLOURS)
    base.mapped = {}
    base.cap = 8
    cols, count, pal, _, size, packed = make_w1.sideways_pack(world, stage, base)
    raw = make_w1.lzpack.unpack(packed)
    rows, attrs = world.stage_map(stage)
    if cols != len(rows[0]) or len(raw) != size or size != 64 + (cols + 2) * 16 + count * 128:
        raise AssertionError("incorrect sideways pack size")
    gfx = 64 + (cols + 2) * 16
    checked = {}
    for x in range(cols + 2):
        source_x = min(x, cols - 1)
        if raw[64 + x * 16 + 15] != 0:
            raise AssertionError("nonzero column padding at %d" % x)
        for y in range(15):
            block = raw[64 + x * 16 + y]
            key = (rows[y][source_x], attrs[y][source_x])
            if block >= count or raw[block] != key[0]:
                raise AssertionError("incorrect metatile at (%d, %d)" % (x, y))
            if block in checked:
                if checked[block] != key:
                    raise AssertionError("different blocks share picture %d" % block)
                continue
            checked[block] = key
            tiles = world.metatile(key[0])
            nes_pal = world.palette(stage)
            for py in range(16):
                offset = gfx + block * 128 + py * 8
                planes = [int.from_bytes(raw[offset + p * 2:offset + p * 2 + 2], "big") for p in range(4)]
                for px in range(16):
                    tile = tiles[(py // 8) * 2 + px // 8]
                    pixel = world.tile_pixels(tile)[py % 8][px % 8]
                    colour = pal.index(nes_pal[key[1] * 4 + pixel] if pixel else nes_pal[0])
                    actual = sum(((plane >> (15 - px)) & 1) << p for p, plane in enumerate(planes))
                    if actual != colour:
                        raise AssertionError("incorrect pixel in block %d at (%d, %d)" % (block, px, py))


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
    check_pack(data, 0)
    w2 = world2.World2(rom)
    for stage in range(3):
        check_pack(w2, stage)
    print("%s: CHR, palette, %d screens and sideways packs match" % (rom, len(screens)))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("rom", nargs="+")
    for rom in ap.parse_args().rom:
        check(rom)


if __name__ == "__main__":
    main()
