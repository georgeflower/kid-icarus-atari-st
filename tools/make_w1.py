#!/usr/bin/env python3
"""Make the World 1 data for the ST build from your own ROM: atari_st/build/generated/w1.s.

What it writes (all made from the ROM, so only into the build directory):
  st_palette     16 ST colour words (NES colours of stage 1-1's background, Pit and the status display)
  mt_gfx         the 16 x 16 blocks of the stage as ST planar data: 16 lines of 4 plane words each
  stage_gfx      the stage, top row first: 16 bytes a row, each an index into mt_gfx
  stage_coll     the same rows with the NES metatile numbers, which the collision rules test
                 (< $40 empty, $40-$4F a platform Pit can jump through, $50 and up solid)
  pit_frames     Pit's poses, 25 lines of (mask, 4 planes) words, 16 pixels wide; origin (x-4, y-16)
  arrow_gfx      the arrow pointing up, right and left: 8 lines of (mask, 4 planes), 8 pixels on the left
  hud_digits     the status display's digits 0-9 and the heart, 8 lines of (mask, 4 planes) each

Pit's poses are built by the game's own routine ($C4CD, and $C6C5 for ducking) run in py65, so their
layout comes from the ROM. Walking poses 2 and 3 get the nudge $D333 gives them (top four sprites one line
down and one pixel back). The +-2 pixel head shift in the air ($D027) is done when drawing.

    tools/make_w1.py ext/KidIcarus.nes atari_st/build/generated
"""
import argparse
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from world1 import World1  # noqa: E402
from world2 import World2  # noqa: E402
from world3 import World3  # noqa: E402
from sky import Sky  # noqa: E402
import nesrun  # noqa: E402
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'atari_st', 'tools'))
import lzpack  # noqa: E402
import romrev  # noqa: E402

POSES = list(range(0x20))      # $10-$1F: the same poses while shooting
DUCK = 0x20                     # pose number of the duck picture in pit_frames
CLIMB = [0x70, 0x71]            # the fortress's climbing poses ($9896): pit_frames $21, $22
DEATH = 0x118                   # his end ($CC94: $C6C5 with A = $18): pit_frames $23
ARROWS = [(0x4C, 0x00), (0x3C, 0x40), (0x3C, 0x00)]   # up, right, left ($D748: tile, attributes)
HUD_PAL = 1                     # sprite palette of the hearts counter
HUD_TILES = [0x60 + i for i in range(10)] + [0x27] + [0x80 + i for i in range(8)]   # digits, heart, health $80-$87
SPR8 = [(0x8C, 2), (0x8D, 2), (0x8A, 2), (0x8B, 2),        # the walker (Shemum): bottom, top
        (0x4A, 2), (0x5A, 2), (0x4B, 2),                    # an enemy's end ($DEEA)
        (0x27, 1), (0x5F, 1),                               # the heart it leaves
        (0xA9, 1),                                          # 9: the pop-up's shot ($91D9)
        (0x09, 0),                                          # 10: the menu's cursor
        (0x8C, 2, 0x40), (0x8D, 2, 0x40), (0x8A, 2, 0x40), (0x8B, 2, 0x40)]   # 11-14: the walker going right ($C828)
JUMPER = [0x70 + i for i in range(8)] + [0xB0 + i for i in range(8)]   # type $68 (poses $20-$27), palette 2


def state_ok(path, rom):
    """A saved NES state is there and was made from this ROM (one made from another dump is made again:
    it carries its ROM with it)."""
    import pickle
    import __main__
    __main__.Nes, __main__.Rom = nesrun.Nes, nesrun.Rom
    if not os.path.exists(path):
        return False
    try:
        return bytes(pickle.load(open(path, "rb")).rom.prg) == bytes(nesrun.Rom(rom).prg)
    except Exception:
        return False


def st_colour(nes):
    r, g, b = nesrun.NES_RGB[nes & 0x3F]
    if max(r, g, b) - min(r, g, b) <= 4:        # greys stay grey (white came out pale green)
        r = g = b = max(r, g, b)
    return (round(r * 7 / 255) << 8) | (round(g * 7 / 255) << 4) | round(b * 7 / 255)


def run_pose_builder(rom_path):
    """Pit's sprites for each pose: lists of (dy, tile, attr, dx) relative to Pit's (y, x)."""
    nes = nesrun.Nes(nesrun.Rom(rom_path))
    prg = nes.rom.prg
    nes.prgreg = 2                                  # World 1's code bank at $8000
    nes.wram[0x1F00:0x1F5A] = prg[2 * 0x4000:2 * 0x4000 + 0x5A]   # its JMP row and tables at $7F00
    out = {}
    c = nes.cpu
    for pose in POSES + [DUCK] + CLIMB + [DEATH]:
        nes.ram[0x720], nes.ram[0x722], nes.ram[0x723] = 0x80, 0, 0x80
        for i in range(0x220, 0x238):
            nes.ram[i] = 0xF8
        if pose in (DUCK, DEATH):
            c.a, c.x, c.y = (0x18 if pose == DEATH else 0), 0x20, 0
            c.pc = romrev.where(rom_path, 7, 0xC6C5)
        else:
            c.a, c.x, c.y = pose, 0x20, 0
            c.pc = romrev.where(rom_path, 7, 0xC4CD)
        c.stPushWord(0xFFF0 - 1)
        steps = 0
        while c.pc != 0xFFF0:
            nes.step()
            steps += 1
            if steps > 10000:
                raise SystemExit("pose builder did not return for pose %d" % pose)
        sprites = []
        for i in range(6):
            y, t, a, x = nes.ram[0x220 + 4 * i:0x224 + 4 * i]
            if y >= 0xF0:
                continue
            sprites.append((y - 0x80, t, a, x - 0x80))
        out[pose] = sprites
    return out


def w2_run_poses(rom_path, poses, slot=0x60, bank=2, row=None):
    """World 2's (bank 3: World 3's; row $1C30 of bank 3: the sky's) sprites for poses of $C4CD (run in
    py65 with the world's row and tables at $7F00): lists of (dy, tile, attr, dx) relative to the object's
    (y, x)."""
    nes = nesrun.Nes(nesrun.Rom(rom_path))
    prg = nes.rom.prg
    nes.prgreg = bank
    if row is None:
        row = 0x19A0 if bank == 2 else 0
    o = bank * 0x4000 + row
    nes.wram[0x1F00:0x1F5A] = prg[o:o + 0x5A]
    out = {}
    c = nes.cpu
    for pose in poses:
        nes.ram[0x700 + slot], nes.ram[0x702 + slot], nes.ram[0x703 + slot] = 0x80, 0, 0x80
        for i in range(0x200 + slot, 0x220 + slot):
            nes.ram[i] = 0xF8
        c.a, c.x, c.y = pose, slot, 0
        c.p = (c.p & 0x7D) | (pose & 0x80) | (0 if pose else 2)    # (the flags of the caller's lda: $C4CD
        c.pc = romrev.where(rom_path, 7, 0xC4CD)                    # starts with bpl)
        c.stPushWord(0xFFF0 - 1)
        steps = 0
        while c.pc != 0xFFF0:
            nes.step()
            steps += 1
            if steps > 20000:
                raise SystemExit("World 2's pose builder did not return for pose %d" % pose)
        sp = []
        for i in range(8):
            y, t, a, x = nes.ram[0x200 + slot + 4 * i:0x204 + slot + 4 * i]
            if y < 0xF0:
                sp.append((y - 0x80, t, a, x - 0x80))
        out[pose] = sp
    return out


class Palette:
    def __init__(self):
        self.nes = [0x0F]           # ST colour 0: the black background

    def index(self, nes_colour):
        """The ST colour for a NES colour; once all 16 are taken, the nearest one already there."""
        nes_colour &= 0x3F
        if nes_colour == 0x20:      # the NES's two whites look the same; save a colour
            nes_colour = 0x30
        if nes_colour not in self.nes:
            if len(self.nes) < self.cap:
                self.nes.append(nes_colour)
            else:
                r, g, b = nesrun.NES_RGB[nes_colour]
                best = min(range(1, len(self.nes)), key=lambda i: sum((u - v) ** 2 for u, v in
                                                            zip(nesrun.NES_RGB[self.nes[i]], (r, g, b))))
                self.mapped[nes_colour] = self.nes[best]
                return best
        return self.nes.index(nes_colour)

    mapped = {}
    cap = 16


def planar16(pixels, opaque=None):
    """16 pixels of ST colour numbers -> 4 plane words (and a mask word, 1 = drawn)."""
    planes = [0, 0, 0, 0]
    mask = 0
    for x, c in enumerate(pixels):
        bit = 0x8000 >> x
        for p in range(4):
            if c >> p & 1:
                planes[p] |= bit
        if opaque is None or opaque[x]:
            mask |= bit
    return mask, planes


FIXED_COLOURS = [0x0F, 0x30, 0x26, 0x07, 0x31, 0x02, 0x15, 0x12]   # ST 0-7 outside the sky: Pit, status, snakes
SKY_COLOURS = FIXED_COLOURS[:6] + [0x09, 0x2A]


def block_gfx(w1, m, nes_pal, sub, pal, back=0):
    """A metatile as 16 lines of 4 plane words; `back` is the ST colour of the NES's background colour."""
    tiles = w1.metatile(m)
    lines = []
    for ly in range(16):
        px = []
        for half in range(2):
            t = tiles[(ly >> 3) * 2 + half]
            tp = w1.tile_pixels(t)[ly & 7]
            px += [pal.index(nes_pal[sub * 4 + c]) if c else back for c in tp]
        lines.append(planar16(px)[1])
    return lines


W2_COLPAD = 2                                   # columns after the stage's end (the scroller looks ahead)


def sideways_pack(world, stage, base):
    """Pack a sideways stage for the eight-buffer scroller."""
    spal = world.palette(stage)
    pal = Palette()
    pal.nes = list(base.nes)
    pal.mapped = {}
    pal.cap = 16
    back = pal.index(spal[0])
    rows, pals = world.stage_map(stage)
    cols = len(rows[0])
    blocks, gfx, mts = {}, [], []
    cmap = bytearray()
    for x in range(cols + W2_COLPAD):
        xx = min(x, cols - 1)
        for y in range(15):
            key = (rows[y][xx], pals[y][xx])
            if key not in blocks:
                blocks[key] = len(gfx)
                gfx.append(block_gfx(world, key[0], spal, key[1], pal, back))
                mts.append(key[0])
            cmap.append(blocks[key])
        cmap.append(0)
    door_list = []
    for sc, pos, door in world.doors(stage):
        x, y = sc * 16 + (pos & 15), (pos >> 4) + 1
        ent = [x * 16 + y, door]
        for m, yy in ((0x51, y - 1), (0x52, y)):
            key = (m, pals[yy][x])
            if key not in blocks:
                blocks[key] = len(gfx)
                gfx.append(block_gfx(world, key[0], spal, key[1], pal, back))
                mts.append(key[0])
            ent.append(blocks[key])
        door_list.append(ent)
    if len(gfx) > 64:
        raise SystemExit("sideways stage %d: more than 64 different blocks: %d" % (stage + 1, len(gfx)))
    raw = bytearray(mts) + bytes(64 - len(mts)) + cmap
    for lines in gfx:
        for planes in lines:
            for q in planes:
                raw += bytes([q >> 8, q & 255])
    packed = lzpack.pack(bytes(raw))
    assert lzpack.unpack(packed) == bytes(raw)
    return cols, len(gfx), pal, door_list, len(raw), packed


def world2_data(rom, L, base, report):
    """World 2's three sideways stages (tools/world2.py): per stage a palette and a pack of
    block -> metatile (64 bytes), the map of blocks (16 bytes a column: rows 0-14, one spare) and the
    blocks (128 bytes each), unpacked into stage_buf."""
    w2 = World2(rom)
    L.append("w2_etab:                        | World 2's enemies by type / 8: hearts' worth ($BEA5), damage ($BEB4)")
    L.append("        .byte " + ",".join("%d" % w2.b(0xBEA5 + i) for i in range(15)) + ",0")
    L.append("        .byte " + ",".join("%d" % w2.b(0xBEB4 + i) for i in range(16)))
    L.append("w2_hp:                          | and hit points ($BE96)")
    L.append("        .byte " + ",".join("%d" % w2.b(0xBE96 + i) for i in range(15)) + ",0")
    L.append("w2_fixed:                       | $BDB3: per second-group slot 8 x (stage, screen, camera low byte, -), $FF ends")
    L.append("        .byte " + ",".join("%d" % w2.b(0xBDB3 + i) for i in range(128)))
    L.append("w2_items:                       | $BC2A: the stage items: how many, then stage, screen, place, kind")
    L.append("        .byte " + ",".join("%d" % w2.b(0xBC2A + i) for i in range(1 + 4 * w2.b(0xBC2A))))
    L.append("        .even")
    L.append("w2_table:                       | per sideways stage, 16 bytes: its palette and doors (from here); columns, blocks; its enemy types")
    for n in range(1, 4):
        L.append("        .long   w2s%d_pal-w2_table, w2s%d_doors-w2_table" % (n, n))
        L.append("        .word   W2S%d_COLS, W2S%d_BLOCKS" % (n, n))
        L.append("        .long   w2s%d_wtypes-w2_table" % n)
    size = 0
    for stage in range(3):
        n = stage + 1
        cols, nblocks, pal, door_list, raw_size, packed = sideways_pack(w2, stage, base)
        size = max(size, raw_size)
        st_pal = [st_colour(c) for c in pal.nes] + [0] * (16 - len(pal.nes))
        L.append("W2S%d_COLS = %d" % (n, cols))
        L.append("W2S%d_BLOCKS = %d" % (n, nblocks))
        L.append("w2s%d_doors:                    | chamber doors: the door's place in the map (column * 16 + row), its number, the blocks of $51 and $52; -1 ends" % n)
        for e in door_list:
            L.append("        .word   %d" % e[0])
            L.append("        .byte   0x%02X,%d,%d,0" % tuple(e[1:]))
        L.append("        .word   -1")
        nscr = len(w2.screens(stage))           # the enemies' types by screen ($04D1): the walkers' slots
        for lab, tab in (("wtypes", 0xBCF9), ("gtypes", 0xBC3F)):   # ($BCF9), the second group's ($BC3F)
            at = w2.b(tab + 2 * stage) | w2.b(tab + 2 * stage + 1) << 8
            L.append("w2s%d_%s:" % (n, lab))
            L.append("        .byte " + ",".join("%d" % w2.b(at + i) for i in range(nscr + 2)))
        L.append("        .even")
        L.append("w2s%d_pal:" % n)
        L.append("        .word " + ",".join("0x%03X" % c for c in st_pal))
        add_pack(3 + n, "STAGE2%d.DAT" % n, packed)       # block -> metatile, map of blocks, blocks
        L.append("        .even")
        report.append("2-%d: %d columns, %d blocks, %d colours, near: %s" % (
            n, cols, nblocks, len(pal.nes),
            " ".join("%02X->%02X" % kv for kv in sorted(pal.mapped.items())) or "none"))
    return size


def sprite8(w1, t, attr, p4, pal):
    tp = w1.tile_pixels(t, 0)
    lines = []
    for yy in range(8):
        row = tp[7 - yy] if attr & 0x80 else tp[yy]
        row = row[::-1] if attr & 0x40 else row
        px = [pal.index(p4[c]) if c else 0 for c in row] + [0] * 8
        mask, planes = planar16(px, [c != 0 for c in row] + [False] * 8)
        lines.append([mask] + planes)
    return lines


SPR16 = [((0xD0, 0xD1, 0xD2, 0xD3), 3, 0x00),             # the flyer (type $40), poses $56, $57
         ((0xD0, 0xD1, 0xD2, 0xD3), 3, 0x40)]
for _t in (0xC0, 0xC4, 0xC8):                               # the crawler (type $28), poses $50-$55: 2-7
    SPR16 += [((_t, _t + 1, _t + 2, _t + 3), 3, 0x00), ((_t, _t + 1, _t + 2, _t + 3), 3, 0x40)]


def sprite16(w1, tiles, attr, p4, pal):
    """Four 8 x 8 tiles (top left, top right, bottom left, bottom right) as one 16 x 16 picture."""
    tl = [w1.tile_pixels(t, 0) for t in tiles]
    if attr & 0x40:
        tl = [[r[::-1] for r in tl[i]] for i in (1, 0, 3, 2)]
    lines = []
    for yy in range(16):
        row = tl[(yy // 8) * 2][yy % 8] + tl[(yy // 8) * 2 + 1][yy % 8]
        px = [pal.index(p4[c]) if c else 0 for c in row]
        mask, planes = planar16(px, [c != 0 for c in row])
        lines.append([mask] + planes)
    return lines


def compose(w1, parts, h, p4, pal):
    """One 16-pixel-wide picture of h lines from 8 x 8 tiles: parts are (tile, attr, dx, dy)."""
    img = [[0] * 16 for _ in range(h)]
    for t, attr, dx, dy in parts:
        tp = w1.tile_pixels(t, 0)
        for yy in range(8):
            row = tp[7 - yy] if attr & 0x80 else tp[yy]
            row = row[::-1] if attr & 0x40 else row
            for xx in range(8):
                if row[xx] and 0 <= dy + yy < h and 0 <= dx + xx < 16:
                    img[dy + yy][dx + xx] = row[xx]
    lines = []
    for row in img:
        px = [pal.index(p4[c]) if c else 0 for c in row]
        mask, planes = planar16(px, [c != 0 for c in row])
        lines.append([mask] + planes)
    return lines


# The jumper's poses $20-$27 as three rows of 16 x 8 (from $C4CD: tiles at x-4 and x+4 in each row),
# and the flock facing left (head at x-2, picture from x-2) and right (head at x+2, picture from x).
JUMPER_ROWS = []
for pose in range(8):
    top = [0x70, 0x71, 0x72, 0x73] if pose < 4 else [0xB0, 0xB1, 0xB2, 0xB3]
    bottom = [0x74, 0x75] if pose in (0, 1) else [0x76, 0x77] if pose in (2, 3) else \
        [0xB4, 0xB5] if pose in (4, 5) else [0xB6, 0xB7]
    pairs = [top[0:2], top[2:4], bottom]
    for a, b in pairs:
        JUMPER_ROWS.append([(a, 0, 0, 0), (b, 0, 8, 0)] if pose % 2 == 0 else [(b, 0x40, 0, 0), (a, 0x40, 8, 0)])
FLOCK_PICS = [[(0x78, 0, 0, 0), (0x79, 0, 2, 8)], [(0x78, 0x40, 2, 0), (0x79, 0x40, 0, 8)],
              [(0xAA, 0x100, 4, 0), (0xAB, 0x100, 4, 8)]]      # (2: as a hammer under the harp, palette 1)


# The score corridor's background tiles (index used by corridor.s's layout): bricks in palette 0, the
# doorways at both ends in palette 2
CORRIDOR_TILES = [(0x4E, 0), (0x4F, 0), (0x8F, 2), (0x90, 2), (0x91, 2), (0x92, 2), (0x93, 2), (0x95, 2),
                  (0x6D, 2), (0x6E, 2)]


def pause_screen(rom, L):
    """The NES's pause screen (START in a stage: $E1EA, $E3A9 draws it from the script at $E6AA, $E41F puts the
    items' sprites): run the game into it from 1-1 (build/w1_1.pkl, made if missing) with nothing had, and keep its
    name table rows 2-26, colours and tiles; the numbers, counts, bars and pictures are put in by pause.s."""
    import pickle
    import subprocess
    import __main__
    __main__.Nes, __main__.Rom = nesrun.Nes, nesrun.Rom
    here = os.path.dirname(os.path.abspath(__file__))
    root = os.path.dirname(here)
    start = os.path.join(root, "build", "w1_1.pkl")
    if not state_ok(start, rom):
        subprocess.run([sys.executable, os.path.join(here, "nesrun.py"), rom, "--input",
                        os.path.join(here, "scripts", "to_1_1.txt"), "--save", start], check=True)
    n = pickle.load(open(start, "rb"))
    rom_prg = romrev.tables(rom)
    for _ in range(4):
        n.frame()
    n.pad = nesrun.parse_buttons("START")
    n.frame()
    n.frame()
    n.pad = 0
    for _ in range(40):
        n.frame()
    pal = list(n.pal)
    chrram = bytes(n.chrram)

    def tile(base, t, flip=0, src=None):
        src = src or chrram
        rows = []
        for y in range(8):
            lo, hi = src[base + t * 16 + y], src[base + t * 16 + 8 + y]
            rows.append([(lo >> (7 - x) & 1) | (hi >> (7 - x) & 1) << 1 for x in range(8)])
        if flip & 0x80:
            rows = rows[::-1]
        if flip & 0x40:
            rows = [r[::-1] for r in rows]
        return rows
    sp = Palette()                              # sprites' colours first (pause.s draws all four planes)
    sp.mapped = {}
    for q in (0, 1, 3):
        for c in (1, 2, 3):
            sp.index(pal[16 + q * 4 + c])
    attr = lambda r, c: n.vread(0x23C0 + (r // 4) * 8 + c // 4) >> ((r & 2) * 2 + (c & 2)) & 3
    tiles, tindex, rows = [], {}, []

    def bg(t, q):
        if (t, q) not in tindex:
            tindex[(t, q)] = len(tiles)
            data = []
            for row in tile(0x1000, t):
                px = [sp.index(pal[q * 4 + v]) if v else 0 for v in row]
                data.append([sum((px[x] >> pl & 1) << (7 - x) for x in range(8)) for pl in range(4)])
            tiles.append(data)
        return tindex[(t, q)]
    for r in range(2, 27):
        rows.append([bg(n.vread(0x2000 + r * 32 + c), attr(r, c)) for c in range(32)])
    pal[4:8] = [0x0F, 0x2A, 0x17, 0x07]         # a fortress's map (rows 4-11, columns 20-27, palette 1: black
    mapt = [bg(0x7A, 1), bg(0x13, 1)]           # until the map is had, $E240): a room, a room the pencil marked
    print("pause screen: colours " + " ".join("%02X" % c for c in sp.nes) +
          (" (near: " + " ".join("%02X->%02X" % kv for kv in sorted(sp.mapped.items())) + ")" if sp.mapped else ""))
    digits = []                                 # the numbers' places: TOTAL, SCORE, HEART, counts, STAGE n-n
    for r, c in ((4, 18), (6, 18), (8, 15), (24, 6), (13, 25)):
        digits.append([bg(d, attr(r, c)) for d in list(range(10)) + [0x12]])
    L.append("pause_pal:                      | the pause screen's ST colours")
    L.append("        .word " + ",".join("0x%03X" % st_colour(c) for c in (sp.nes + [0x0F] * 16)[:16]))
    L.append("pause_map:                      | name table rows 2-26: tiles of pause_tiles")
    for row in rows:
        L.append("        .byte " + ",".join("%d" % v for v in row))
    L.append("pause_digits:                   | 0-9 and blank for TOTAL (row 4), SCORE (6), HEART (8), counts (24), STAGE (13)")
    for d in digits:
        L.append("        .byte " + ",".join("%d" % v for v in d))
    L.append("pause_mapt:                     | the fortress's map: a room's tile ($7A), a marked room's ($13)")
    L.append("        .byte %d,%d" % tuple(mapt))
    L.append("        .even")
    L.append("pause_tiles:                    | 8 lines of 4 plane bytes")
    for t in tiles:
        L.append("        .byte " + ",".join("0x%02X" % b for row in t for b in row))
    if len(tiles) > 255:
        raise SystemExit("pause screen: too many tiles")

    def spr(parts, src=None):
        """(tile, attributes, dx, dy): the palette from the attributes, as the NES draws them"""
        img = [[None] * 16 for _ in range(16)]
        for t, a, dx, dy in parts:
            for yy, row in enumerate(tile(0, t, a, src)):
                for xx, v in enumerate(row):
                    if v:
                        img[dy + yy][dx + xx] = sp.index(pal[16 + (a & 3) * 4 + v])
        lines = []
        for row in img:
            mask, planes = planar16([v or 0 for v in row], [v is not None for v in row])
            lines.append([mask] + planes)
        return lines
    fixed = lambda a, n: rom_prg[0x1C000 + a - 0xC000:0x1C000 + a - 0xC000 + n]

    def oam(data):                              # sprites as $E41F copies them: y, tile, attributes, x
        e = [data[i:i + 4] for i in range(0, len(data), 4)]
        y0, x0 = min(v[0] for v in e), min(v[3] for v in e)
        return spr([(t, a, x - x0, y - y0) for y, t, a, x in e])
    weap = fixed(0xE647, 48)                    # $E647: not working (palette 3), then working ($E534)
    items = fixed(0xE5EA, 48)                   # $E5EA: card, hammer, feather, torch, pencil, bottle ($E43F)
    pics = [oam(weap[24 + 8 * w:32 + 8 * w]) for w in range(3)] + [oam(weap[8 * w:8 * w + 8]) for w in range(3)]
    pics += [oam(items[40:48]), oam(fixed(0xE61A, 16))]                           # 6 a bottle, 7 the barrel
    pics += [oam(items[8 * i:8 * i + 8]) for i in (1, 2, 3, 4, 0)]                 # 8 hammer, 9 feather, 10 torch,
    pics += [spr([(0x80 + i, 1, 0, 0)]) for i in range(8)]                         # 11 pencil, 12 card; 13-20 cells
    pics += [oam(fixed(0xE62A, 4))]                                                # 21 a strength arrow ($E62A)
    pics += [spr([(0x0A, 1, 0, 0)])]                                               # 22 the torch's mark ($E29E)
    # $E5A0: the sacred treasures ($0153-$0155) from $E63E/$E67A: state 1 the ball ($38/$39), 2 the treasure
    # itself, which only the sky world has: its CHR (the pause screen does not load any), same colours
    tre = fixed(0xE67A, 48)
    skychr = __import__("sky").Sky(rom).chr
    pics += [oam(tre[0:8])]                                                        # 23 the ball
    pics += [spr([(t, a, x - tre[24 + 8 * i + 3], y - tre[24 + 8 * i])
                  for y, t, a, x in (tre[24 + 8 * i + j:28 + 8 * i + j] for j in (0, 4))], skychr)
             for i in range(3)]                                                    # 24-26 the treasures
    words(L, "pause_gfx", pics, "the pause screen's pictures, 16 x 16 (list in tools/make_w1.py)")
    return [p for p in pics]


PORT_CREDIT = "PORTED TO ATARI ST BY Q"


def title_screen(rom, L, font):
    """The title (bank 1 $A05A, area 0): name tables 0 and 2 one above the other (480 lines), scrolled up one
    line every second frame and held 128 frames whenever one of them reaches the top ($A209); the sparkle
    on the logo ($A5CA/$A602: sprite tiles $92/$94/$93/$AE, palette 1, behind the background) moves with
    it, so it is part of the picture here. From build/title.pkl (power-on + 700 frames, made if missing).
    Packed into title_pack; unpacked into stage_buf: 60 rows of 32 tiles, then the tiles (8 lines of 4
    plane bytes). Gives the unpacked size."""
    import pickle
    import __main__
    __main__.Nes, __main__.Rom = nesrun.Nes, nesrun.Rom
    here = os.path.dirname(os.path.abspath(__file__))
    state = os.path.join(os.path.dirname(here), "build", "title.pkl")
    if state_ok(state, rom):
        n = pickle.load(open(state, "rb"))
    else:
        n = nesrun.Nes(nesrun.Rom(rom))
        n.reset()
        for _ in range(700):
            n.frame()
        os.makedirs(os.path.dirname(state), exist_ok=True)
        pickle.dump(n, open(state, "wb"))
    pal, chrram = list(n.pal), bytes(n.chrram)
    bgbase = 0x1000 if n.ppuctrl & 0x10 else 0
    spbase = 0x1000 if n.ppuctrl & 0x08 else 0

    def tile(base, t):
        return [[(chrram[base + t * 16 + y] >> (7 - x) & 1) | (chrram[base + t * 16 + 8 + y] >> (7 - x) & 1) << 1
                 for x in range(8)] for y in range(8)]
    sp = Palette()
    sp.mapped = {}
    img = [[0] * 256 for _ in range(480)]
    raw = [[0] * 256 for _ in range(480)]       # the NES colour number (0: the background shows)
    for k, nt in enumerate((0x2000, 0x2800)):
        for r in range(30):
            for c in range(32):
                q = n.vread(nt + 0x3C0 + (r // 4) * 8 + c // 4) >> ((r & 2) * 2 + (c & 2)) & 3
                for y, row in enumerate(tile(bgbase, n.vread(nt + r * 32 + c))):
                    for x, v in enumerate(row):
                        raw[k * 240 + r * 8 + y][c * 8 + x] = v
                        img[k * 240 + r * 8 + y][c * 8 + x] = sp.index(pal[q * 4 + v]) if v else 0
    # the port's credit between the logo and "(C)1986 Nintendo", which moves a row down (name table 2,
    # row 20, columns 9-20, to row 21), in the copyright's colour and World 1's font
    top = 240 + 20 * 8
    ink = next(img[top + y][x] for y in range(8) for x in range(72, 176) if raw[top + y][x])
    for y in range(7, -1, -1):
        for x in range(72, 176):
            img[top + 8 + y][x], raw[top + 8 + y][x] = img[top + y][x], raw[top + y][x]
            img[top + y][x], raw[top + y][x] = 0, 0
    text = PORT_CREDIT
    x0 = (256 - 8 * len(text)) // 2
    for i, ch in enumerate(text):
        if ch == " ":
            continue
        glyph = font[0x16 + ord(ch) - ord("A")]
        for y in range(8):
            for x in range(8):
                if glyph[y] & 0x80 >> x:
                    img[top + y][x0 + 8 * i + x] = ink
                    raw[top + y][x0 + 8 * i + x] = 1
    for t, dx, dy in ((0x92, 0, 0), (0x94, 8, 0), (0x93, 0, 8), (0xAE, 8, 8)):    # the sparkle: (57, 240 + 72)
        for y, row in enumerate(tile(spbase, t)):
            for x, v in enumerate(row):
                Y, X = 240 + 72 + dy + y, 57 + dx + x
                if v and not raw[Y][X]:
                    img[Y][X] = sp.index(pal[16 + 4 + v])
    tiles, tindex, cells = [], {}, []
    for R in range(60):
        for c in range(32):
            data = tuple(sum((img[R * 8 + y][c * 8 + x] >> pl & 1) << (7 - x) for x in range(8))
                         for y in range(8) for pl in range(4))
            if data not in tindex:
                tindex[data] = len(tiles)
                tiles.append(data)
            cells.append(tindex[data])
    if len(tiles) > 256:
        raise SystemExit("title: too many tiles")
    unpacked = bytes(cells) + b"".join(bytes(t) for t in tiles)
    packed = lzpack.pack(unpacked)
    assert lzpack.unpack(packed) == unpacked
    print("title: %d tiles, %d bytes packed to %d, colours %s" % (len(tiles), len(unpacked), len(packed),
                                                                 " ".join("%02X" % c for c in sp.nes)))
    L.append("title_pal:                      | the title's ST colours")
    L.append("        .word " + ",".join("0x%03X" % st_colour(c) for c in (sp.nes + [0x0F] * 16)[:16]))
    add_pack(7, "TITLE.DAT", packed)                    # 60 rows of 32 tiles, then the tiles
    L.append("        .even")
    return len(unpacked)


END_CREDITS_AT = 2050                           # the ending's frame where the credits begin (phase 8)
CRED_END = 1937                                 # the credits' last scroll position (phase 9)
CRED_ROWS = 272                                 # to line 2175: the last picture's bottom


def ending_capture(rom):
    """Runs the ending (area 9, bank 4 $805A) from build/a9/a9_start.pkl (made by area_9.txt if missing)
    and keeps what it shows: the movie's pictures (each one that differs, with its frame and palette) up
    to the credits, and the credits' rows of tiles. Cached in build/ending.pkl."""
    import pickle
    import hashlib
    import subprocess
    import __main__
    __main__.Nes, __main__.Rom = nesrun.Nes, nesrun.Rom
    here = os.path.dirname(os.path.abspath(__file__))
    top = os.path.dirname(here)
    key = hashlib.sha1(bytes(nesrun.Rom(rom).prg) + b"ending1").hexdigest()
    cache = os.path.join(top, "build", "ending.pkl")
    if os.path.exists(cache):
        try:
            d = pickle.load(open(cache, "rb"))
            if d["key"] == key:
                return d
        except Exception:
            pass
    state = os.path.join(top, "build", "a9", "a9_start.pkl")
    if not state_ok(state, rom):
        os.makedirs(os.path.dirname(state), exist_ok=True)
        subprocess.check_call([sys.executable, os.path.join(here, "nesrun.py"), rom, "--input",
                               os.path.join(here, "scripts", "area_9.txt"), "--save", state])
    n = pickle.load(open(state, "rb"))
    movie, prevkey = [], None
    for f in range(END_CREDITS_AT):
        n.frame()
        k = hashlib.sha1(bytes(n.vram) + bytes(n.oam) + bytes(n.pal) + bytes(n.chrram) +
                         bytes([n.ppuctrl, n.ppumask]) + bytes(n.scroll)).digest()
        if k != prevkey:
            prevkey = k
            img = n.render_idx()
            if not n.ppumask & 0x18:
                img = [[0] * 256 for _ in range(240)]
            movie.append((f, [list(r) for r in img[32:232]], list(n.pal)))
    want = {}
    for R in range(CRED_ROWS):
        want.setdefault(max(0, min(CRED_END, 8 * R - 120)), []).append(R)
    rows, pos, last, pal = {}, 0, None, None
    f = END_CREDITS_AT
    while len(rows) < CRED_ROWS:
        n.frame()
        f += 1
        if n.ram[0x81] < 8:
            continue
        raw = ((n.ppuctrl >> 1) & 1) * 240 + n.scroll[1]
        if last is not None:
            d = (raw - last) % 480
            if d >= 240:
                d -= 480
            pos += d
        last = raw
        if pos in want and not all(R in rows for R in want[pos]):
            img = n.render_idx()
            pal = list(n.pal)
            for R in want[pos]:
                y = 8 * R - pos
                rows[R] = [r[:] for r in img[y:y + 8]]
                assert all(v < 16 for r in rows[R] for v in r), "credits: a sprite"
        if f > 7000:
            raise SystemExit("ending: the credits did not end")
    d = {"key": key, "movie": movie, "rows": [rows[R] for R in range(CRED_ROWS)], "cpal": pal}
    pickle.dump(d, open(cache, "wb"))
    return d


def ending_data(rom, L):
    """The ending after the sky world (area 9). Pack 24 (ENDING.DAT): the movie as a stream of changes to
    the screen, unpacked into a scroll buffer and played from there a frame at a time: a word, the tiles'
    place; then per change its frame, the number of cells (bit 15: 16 colours follow), the colours, and
    per cell its place on the screen and its tile's place; $FFFF; the tiles (8 lines of 4 plane bytes).
    Pack 25 (CREDITS.DAT): the credits, 272 rows of 32 tiles and the tiles, unpacked into stage_buf and
    scrolled as the title is. Gives the credits' unpacked size."""
    d = ending_capture(rom)
    movie = d["movie"]
    # the palette entries (0-31) each picture uses; entries never seen together may share an ST colour
    used = []
    for f, img, pal in movie:
        s = set()
        for r in img:
            s.update(r)
        used.append({(v if v & 3 else 0) for v in s})
    # entries may also share a colour when they show the same ST colour in every picture that has both
    entries = sorted(set().union(*used) - {0})
    stc = [[st_colour(pal[e if e & 3 else 0]) for e in range(32)] for f, img, pal in movie]
    members = {k: [] for k in range(16)}
    members[0] = [0]
    slot = {0: 0}
    for e in entries:
        for k in range(16):
            if all(stc[i][o] == stc[i][e] for i, s in enumerate(used) if e in s
                   for o in members[k] if o in s):
                slot[e] = k
                members[k].append(e)
                break
        else:
            raise SystemExit("ending: more than 16 colours at once")
    tiles, tindex = [bytes(32)], {bytes(32): 0}
    stream = []
    screen = [[None] * 32 for _ in range(25)]
    cols = None
    total = 0
    for mi, (f, img, pal) in enumerate(movie):
        ix = [[slot[v if v & 3 else 0] for v in r] for r in img]
        c = [0] * 16
        for e, k in slot.items():
            if e in used[mi] or e == 0:
                c[k] = stc[mi][e]
        cells = []
        for R in range(25):
            for C in range(32):
                data = bytes(sum((ix[R * 8 + y][C * 8 + x] >> pl & 1) << (7 - x) for x in range(8))
                             for y in range(8) for pl in range(4))
                t = tindex.get(data)
                if t is None:
                    t = tindex[data] = len(tiles)
                    tiles.append(data)
                if screen[R][C] != t and not (screen[R][C] is None and t == 0):
                    screen[R][C] = t
                    cells.append((16 + R * 8 * 160 + (C >> 1) * 8 + (C & 1), t * 32))
        newc = c != cols
        if not cells and not newc:
            continue
        cols = c if newc else cols
        stream.append((f, cells, c if newc else None))
        total += len(cells)
    out = bytearray()
    for f, cells, c in stream:
        out += (f).to_bytes(2, "big") + (len(cells) | (0x8000 if c else 0)).to_bytes(2, "big")
        if c:
            out += b"".join(v.to_bytes(2, "big") for v in c)
        for o, t in cells:
            out += o.to_bytes(2, "big") + t.to_bytes(2, "big")
    out += b"\xFF\xFF"
    unpacked = (2 + len(out)).to_bytes(2, "big") + bytes(out) + b"".join(tiles)
    packed = lzpack.pack(unpacked)
    assert lzpack.unpack(packed) == unpacked
    if len(packed) > 62720 or len(unpacked) > 62720:
        raise SystemExit("ending: the movie is too large (%d, %d)" % (len(packed), len(unpacked)))
    print("ending: %d pictures, %d changes, %d cells, %d tiles, %d colours; %d bytes packed to %d" % (
        len(movie), len(stream), total, len(tiles), len(set(slot.values())), len(unpacked), len(packed)))
    add_pack(24, "ENDING.DAT", packed)
    # the credits
    ctiles, cindex, cells = [], {}, []
    for rows in d["rows"]:
        for C in range(32):
            data = tuple(sum(((rows[y][C * 8 + x] if rows[y][C * 8 + x] & 3 else 0) >> pl & 1) << (7 - x)
                             for x in range(8)) for y in range(8) for pl in range(4))
            if data not in cindex:
                cindex[data] = len(ctiles)
                ctiles.append(data)
            cells.append(cindex[data])
    if len(ctiles) > 256:
        raise SystemExit("credits: too many tiles")
    cunp = bytes(cells) + b"".join(bytes(t) for t in ctiles)
    cpk = lzpack.pack(cunp)
    assert lzpack.unpack(cpk) == cunp
    print("credits: %d tiles, %d bytes packed to %d" % (len(ctiles), len(cunp), len(cpk)))
    L.append("credits_pal:                    | the credits' ST colours")
    L.append("        .word " + ",".join("0x%03X" % st_colour(d["cpal"][i if i & 3 else 0]) for i in range(16)))
    add_pack(25, "CREDITS.DAT", cpk)
    L.append("        .even")
    return len(cunp)


FORT_POSES = 10                                 # the enemies' poses at $7254
FORT_WIZ = 27                                   # 16 x 16 pictures before the wizards' (see fortress_data)


FH = (("FH_SPR", 4), ("FH_BLOCKS", 4), ("FH_BLANK", 2), ("FH_MAP", 2), ("FH_KINDS", 64), ("FH_PLACES", 64),
      ("FH_WIZ", 16), ("FH_LAY", 64), ("FH_K5", 32), ("FH_ETAB", 50), ("FH_MT", 64), ("FH_PAL", 32))


FORT_SW1 = [0]
FORT_RES = []
FBOSS2_SIZE = [4 * 160 + 80]


def fboss2(f, prg5, spal, base, pics):
    """World 2's boss's pictures (bank 5 $B15D, $B083): the head's four poses of $B2A8 (16 x 16, palette 2,
    from x and y as the sprites are placed: the second pose by frame counter bit 4, the last two facing
    right), then a piece of his body (tile $F4, palette 2, 8 x 8)."""
    p2 = spal[24:28]
    for pose in range(4):
        ent = [prg5[0x32A8 + 16 * pose + 4 * k:0x32AC + 16 * pose + 4 * k] for k in range(4)]
        pics.append(compose(f, [(t, a & 0xC0, dx, dy) for dy, t, a, dx in ent], 16, p2, base))
    pics.append(compose(f, [(0xF4, 0, 0, 0)], 8, p2, base))
    assert sum(len(q) for q in pics[-5:]) * 10 == FBOSS2_SIZE[0]


def fortress_data(rom, L, base, number=0):
    """A fortress (tools/fortress.py; number 0 World 1's, 1 World 2's): its 35-odd blocks in the fortress's
    colours, packed, and each room's map of blocks and map numbers (16 x 15, sides opened), packed one by one.
    The colours and the tiles are the NES's at the fortress (build/fN_start.pkl: tools/scripts/area_3.txt or
    area_5.txt without its fuzz, made if missing). The pack (FORT1.DAT, FORT2.DAT) begins with 65 entries of
    start and end (the rooms', then the blocks'), then the fortress's own tables (FH_..., see FH), then the
    rooms' packs: all that stays in the pack buffer. Gives the largest unpacked size."""
    import pickle
    import subprocess
    import __main__
    import fortress
    __main__.Nes, __main__.Rom = nesrun.Nes, nesrun.Rom
    here = os.path.dirname(os.path.abspath(__file__))
    state = os.path.join(os.path.dirname(here), "build", "f%d_start.pkl" % (number + 1))
    if not state_ok(state, rom):
        script = os.path.join(os.path.dirname(here), "build", "f%d_start.txt" % (number + 1))
        lines = [ln for ln in open(os.path.join(here, "scripts", "area_%d.txt" % (3 + 2 * number)))
                 if "fuzz" not in ln]
        open(script, "w").write("".join(ln for ln in lines if not ln.startswith("shot")))
        subprocess.run([sys.executable, os.path.join(here, "nesrun.py"), rom, "--input", script, "--save", state],
                       check=True)
    n = pickle.load(open(state, "rb"))
    fpal = list(n.pal)
    f = fortress.Fortress(rom, number)
    f.chr = bytes(n.chrram)                     # (World 2's fortress has tiles of its own)
    pal = Palette()
    pal.nes = list(base.nes)
    pal.mapped = {}
    pal.cap = 16
    blocks, gfx, packs = {}, [], {}
    for r in f.rooms():
        mt, attr = f.room(r)
        out = bytearray()
        for i in range(240):
            y, x = i // 16, i % 16
            a = attr[(y // 2) * 8 + x // 2]
            q = (a >> (2 * (((y & 1) << 1) | (x & 1)))) & 3
            key = (mt[i], q)
            if key not in blocks:
                blocks[key] = len(gfx)
                gfx.append(block_gfx(f, mt[i], fpal, q, pal))
            out.append(blocks[key])
        raw = bytes(out)                                # the blocks (their map numbers: fort_mt)
        packs[r] = lzpack.pack(raw)
        assert lzpack.unpack(packs[r]) == raw
    braw = bytearray()
    for lines in gfx:
        for planes in lines:
            for q in planes:
                braw += bytes([q >> 8, q & 255])
    fspr = len(braw)                                # then the enemies' pictures (16 x 16 from x - 4, y - 8):
    spal = list(n.pal)                              # the poses at $7254 (4 sprites of dy, tile, attr, dx)
    pics = []
    for pose in range(FORT_POSES):
        parts = []
        for k in range(4):
            dy, t, a, dx = (f.b(0x7254 + 16 * pose + 4 * k + i) for i in range(4))
            parts.append((t, a & 0xC0, (dx + 4) & 0xFF, ((dy + 8) & 0xFF), a & 3))
        p4 = spal[16 + 4 * parts[0][4]:20 + 4 * parts[0][4]]
        pics.append(compose(f, [q[:4] for q in reversed(parts)], 16, p4, base))   # the first sprite on top
    p1 = spal[20:24]
    pics.append(compose(f, [(0xA8, 0, 4, 8)], 16, p1, base))            # 10: a wizard's eggplant ($8861)
    pics.append(compose(f, [(0x35, 0, 8, 0), (0x36, 0, 0, 8), (0x37, 0, 8, 8)], 16, p1, base))   # 11, 12: Pit
    pics.append(compose(f, [(0x35, 0x40, 0, 0), (0x37, 0x40, 0, 8), (0x36, 0x40, 8, 8)], 16, p1, base))  # ($99E2)
    p0, p2 = spal[16:20], spal[24:28]
    pics.append(compose(f, [(0x5D, 0, 0, 0), (0x5D, 0x40, 8, 0), (0x5E, 0, 0, 8), (0x5E, 0x40, 8, 8)], 16, p0, base))  # 13: the nurse
    for tl, tr in ((0xB8, 0xB9), (0xB8, 0xBA)):     # 14-17: a centurion flying, poses $64-$67 of $C4CD
        pics.append(compose(f, [(tl, 0, 0, 0), (tr, 0, 8, 0), (0xBB, 0, 0, 8), (0xBC, 0, 8, 8)], 16, p0, base))
        pics.append(compose(f, [(tr, 0x40, 0, 0), (tl, 0x40, 8, 0), (0xBC, 0x40, 0, 8), (0xBB, 0x40, 8, 8)], 16, p0, base))
    pics.append(compose(f, [(0x48, 0, 0, 0), (0x58, 0, 0, 8)], 16, p1, base))            # 18: pose $36
    pics.append(compose(f, [(0x43, 0, 0, 0), (0x44, 0, 0, 8)], 16, p1, base))            # 19: pose $3A
    pics.append(compose(f, [(0xAA, 0, 4, 0), (0xAB, 0, 4, 8)], 16, p1, base))            # 20, 21: the hammer held
    pics.append(compose(f, [(0xAA, 0x40, 4, 0), (0xAB, 0x40, 4, 8)], 16, p1, base))      # (from x - 4, y + 1)
    pics.append(compose(f, [(0xAC, 0, 0, 0), (0xAD, 0, 8, 0)], 16, p1, base))            # 22: swung left (x, y + 1)
    pics.append(compose(f, [(0xAD, 0x40, 0, 0), (0xAC, 0x40, 8, 0)], 16, p1, base))      # 23: right (x - 8, y + 1)
    pics.append(compose(f, [(0x52, 0x40, 0, 0), (0x53, 0x40, 0, 8)], 16, p0, base))      # 24: the map, pose $63
    pics.append(compose(f, [(0x3F, 0, 0, 0), (0x4F, 0, 0, 8)], 16, p0, base))            # 25: the status's arrow
    pics.append(compose(f, [(0xAA, 0, 0, 0), (0xAB, 0, 0, 8)], 16, p1, base))            # 26: its hammer
    assert len(pics) == FORT_WIZ
    for pose in range(4):                           # then the wizards' poses $20-$23 ($C4CD), 16 x 24
        bottom = (0xA4, 0xA5) if pose < 2 else (0xA6, 0xA7)
        rows = [(0xA0, 0xA1), (0xA2, 0xA3), bottom]
        parts = []
        for r, (a, b) in enumerate(rows):
            parts += [(a, 0, 0, 8 * r), (b, 0, 8, 8 * r)] if pose % 2 == 0 else \
                [(b, 0x40, 0, 8 * r), (a, 0x40, 8, 8 * r)]
        pics.append(compose(f, parts, 24, p1, base))
    fsw = sum(len(q) for q in pics) * 10            # the swords of kind 5 ($C667's poses $10-$13, palette 2):
    pics.append(compose(f, [(0x88, 0, 0, 0)] + [(0x89, 0, 0, 8 * k) for k in range(1, 5)], 40, p2, base))        # up
    pics.append(compose(f, [(0x89, 0x80, 0, 8 * k) for k in range(4)] + [(0x88, 0x80, 0, 32)], 40, p2, base))    # down
    pics.append(compose(f, [(0x97, 0, 0, 0), (0x98, 0, 8, 0)], 8, p2, base))             # left: the tip's end,
    pics.append(compose(f, [(0x98, 0, 0, 0), (0x98, 0, 8, 0)], 8, p2, base))             # its shaft
    pics.append(compose(f, [(0x98, 0x40, 0, 0), (0x97, 0x40, 8, 0)], 8, p2, base))       # right
    pics.append(compose(f, [(0x98, 0x40, 0, 0), (0x98, 0x40, 8, 0)], 8, p2, base))
    fboss = sum(len(q) for q in pics) * 10          # the boss ($A9D3: four poses of 11 sprites, 40 x 24, palette 3)
    prg5 = romrev.tables(rom)[5 * 0x4000:6 * 0x4000]
    p3 = spal[28:32]
    sb = lambda v: v - 256 if v > 127 else v
    for pose in (range(4) if number == 0 else ()):                           # as three pictures 16 wide: the left-facing ones from
        ent = [prg5[0x29D3 + 44 * pose + 4 * k:0x29D7 + 44 * pose + 4 * k] for k in range(11)]   # x - 8, the
        x0 = 24 if pose & 1 else 8                  # right-facing from x - 24; lines from y - 16
        for col in range(3):
            pics.append(compose(f, [(t, a & 0xC0, sb(dx) + x0 - 16 * col, sb(dy) + 16) for dy, t, a, dx in ent],
                                24, p3, base))
    if number == 0:
        pics.append(compose(f, [(0x3B, 0, 0, 0)], 8, p1, base))         # his fireballs ($AB10): two pictures
        pics.append(compose(f, [(0x3A, 0, 0, 0)], 8, p1, base))
    elif number == 1:
        fboss2(f, prg5, spal, base, pics)
    else:                                           # Pandora ($B809: 16 sprites from entry 0 or 4, 32 x 32
        pp = [spal[24], 0x11, 0x24, 0x32]           # from (y - 8, x - 8), palette 2 as $B9A1 sets it) as two
        ent = [prg5[0x3809 + 4 * k:0x380D + 4 * k] for k in range(24)]     # pictures 16 wide of 32 lines a
        for first in (0, 4):                        # pose; then a little one ($B859, palette 1, 16 x 16) and a
            for col in range(2):                    # piece of her burst (tile $F0, palette 1)
                pics.append(compose(f, [(t, a & 0xC0, sb(dx) + 8 - 16 * col, sb(dy) + 8)
                                        for dy, t, a, dx in ent[first:first + 16]], 32, pp, base))
        pics.append(compose(f, [(t, a & 0xC0, dx, dy) for dy, t, a, dx in ent[20:24]], 16, p1, base))
        pics.append(compose(f, [(0xF0, 0, 0, 0)], 8, p1, base))
    pics.append(compose(f, [(0x38, 0, 0, 0), (0x39, 0, 0, 8)], 16, p0, base))            # the treasure: pose $68
    pics.append(compose(f, [(0xBB, 0x80, 0, 0), (0xBC, 0x80, 8, 0), (0xB8, 0x80, 0, 8), (0xB9, 0x80, 8, 8)],
                        16, p3, base))              # a centurion struck down: pose $94 (upside down, palette 3)
    for lines in pics:
        for ln in lines:
            for q in ln:
                braw += bytes([q >> 8, q & 255])
    blank = [i for (m, q), i in blocks.items() if m == 0]
    assert blank, "no empty block"
    bpack = lzpack.pack(bytes(braw))
    assert lzpack.unpack(bpack) == bytes(braw)
    st_pal = [st_colour(c) for c in pal.nes] + [0] * (16 - len(pal.nes))
    print("fortress: %d rooms, %d blocks, %d colours, packed %d + %d bytes, near: %s" % (
        len(packs), len(gfx), len(pal.nes), len(bpack), sum(len(v) for v in packs.values()),
        " ".join("%02X->%02X" % kv for kv in sorted(pal.mapped.items())) or "none"))
    mts = [0] * len(gfx)
    for (m, q), i in blocks.items():
        mts[i] = m
    assert len(mts) <= 64 and len(st_pal) == 16
    hdr = {"FH_SPR": fspr.to_bytes(4, "big"), "FH_BLOCKS": len(braw).to_bytes(4, "big"),
           "FH_BLANK": blank[0].to_bytes(2, "big"), "FH_MAP": (f.b(0x71BB) << 8 | f.b(0x71BC)).to_bytes(2, "big"),
           "FH_KINDS": bytes(f.b(0x712F + i) for i in range(64)),           # $712F: per room its enemies, a list
           "FH_PLACES": bytes(f.b(0x716F + i) for i in range(64)),          # $716F: four walkers' places per list
           "FH_WIZ": bytes(f.b(0x71B3 + i) for i in range(16)),             # $71B3: the two wizards' places
           "FH_LAY": bytes(f.b(0x70AF + 2 * i) for i in range(64)),         # $70AF: the layout bytes
           "FH_K5": bytes(f.b(0x7193 + i) for i in range(32)),              # $7193: kind 5's swords
           "FH_ETAB": bytes([f.b(0x7232 + i) for i in range(16)] + [f.b(0x7243 + i) for i in range(16)]
                            + [f.b(0x7221 + i) for i in range(16)] + [f.b(0x7243 + 16), 0]),
           "FH_MT": bytes(mts + [0] * (64 - len(mts))),                     # each block's map number
           "FH_PAL": b"".join(c.to_bytes(2, "big") for c in st_pal)}
    head = b""
    for name, size in FH:
        assert len(hdr[name]) == size, name
        head += hdr[name]
    if number == 0:
        off = 0
        for name, size in FH:
            L.append("%s = %d" % (name, 65 * 8 + off))
            off += size
        L.append("FORT_WIZ = %d                   | the pictures before the wizards' four (240 bytes each)" % FORT_WIZ)
        L.append("FORT_SW = %d                    | the swords' pictures from V_FPIC: up, down (400 bytes each), four of 80" % fsw)
        L.append("FORT_BOSS = %d                  | the boss: 4 poses of three pictures of 240 bytes" % fboss)
        L.append("FORT_FB = %d                    | then two fireballs (80 bytes each), the treasure, a centurion struck (160)" % (fboss + 2880))
        FORT_SW1[0] = fsw
    elif number == 2:
        assert fsw == FORT_SW1[0]
        L.append("FORT3_BOSS = %d                 | Pandora's pictures from V_FPIC: 2 poses of two (320 bytes each), a little one (160), a piece of the burst (80)" % fboss)
        L.append("FORT3_TR = %d                   | then the treasure, a centurion struck (160)" % (fboss + 1520))
    else:
        assert fsw == FORT_SW1[0]
        L.append("FORT2_BOSS = %d                 | World 2's boss's pictures from V_FPIC (fboss2)" % fboss)
        L.append("FORT2_TR = %d                   | then the treasure, a centurion struck (160)" % (fboss + FBOSS2_SIZE[0]))
    # the pack: 65 entries of start and end (from the pack's start; 0: none) for the 64 rooms ($46) and the
    # blocks, the tables, then those packs
    tab, body = [], b""
    base_off = 65 * 8 + len(head)
    seen = {}                                   # (rooms with the same map share one pack)
    for r in list(range(64)) + ["b"]:
        pk = bpack if r == "b" else packs.get(r)
        if pk is None:
            tab += [0, 0]
        elif pk in seen:
            tab += seen[pk]
        else:
            seen[pk] = [base_off + len(body), base_off + len(body) + len(pk)]
            tab += seen[pk]
            body += pk
    add_pack((3, 9, 17)[number], "FORT%d.DAT" % (number + 1),
             b"".join(v.to_bytes(4, "big") for v in tab) + head + body)
    FORT_RES.append(tab[128])                   # the part that stays in memory: table, tables, rooms' packs
    L.append("        .even")
    return len(braw) + 240 + 272


# the effects' own small tables (bank 4), kept behind snd_a100 in this order: sound.s's T_... are their places
SND_TABS = ((0xA411, 18), (0xA440, 18), (0xA5D5, 11), (0xA5E0, 6), (0xA5E6, 19), (0xA5F9, 6), (0xA731, 25))


def sound_data(rom, L):
    """The sound engine's tables and music (bank 4): $A100-$A17D (the effects' register values, the drums)
    with the effects' small tables behind them, and $AAFA-$BB31 (periods, note lengths, the songs' index,
    envelopes, headers and tracks), as they are in the ROM: sound.s reads them by their NES addresses."""
    b4 = romrev.tables(rom)[4 * 0x4000:5 * 0x4000]
    tabs = b"".join(b4[a - 0x8000:a - 0x8000 + n] for a, n in SND_TABS)
    for lab, d, com in (("snd_a100", b4[0x2100:0x217E] + tabs, "$A100-$A17D, then the effects' tables"),
                        ("snd_data", b4[0x2AFA:0x3B32], "$AAFA-$BB31")):
        L.append("%s:                       | the sound engine's data, %s" % (lab, com))
        for i in range(0, len(d), 32):
            L.append("        .byte " + ",".join("%d" % v for v in d[i:i + 32]))
    L.append("        .even")


def entry_screen(rom, L):
    """bank 1's "ENTER SACRED WORDS" screen (CONTINUE on the menu with nothing saved): run into it from power-on
    (build/entry.pkl, made if missing) and keep its name table rows 3-27, colours and tiles, the 64 characters'
    tiles for the places typed (palette 0, as rows 7 and 9), "ERROR!TRY AGAIN" ($AC98) and the cursor (sprite
    tile $0A, palette 1, $AA79). password.s does the rest."""
    import pickle
    import __main__
    __main__.Nes, __main__.Rom = nesrun.Nes, nesrun.Rom
    here = os.path.dirname(os.path.abspath(__file__))
    state = os.path.join(os.path.dirname(here), "build", "entry.pkl")
    if state_ok(state, rom):
        n = pickle.load(open(state, "rb"))
    else:
        n = nesrun.Nes(nesrun.Rom(rom))
        n.reset()
        for f, b in ((300, "-"), (5, "START"), (60, "-"), (5, "SELECT"), (10, "-"), (5, "START"), (150, "-")):
            n.pad = nesrun.parse_buttons(b)
            for _ in range(f):
                n.frame()
        os.makedirs(os.path.dirname(state), exist_ok=True)
        pickle.dump(n, open(state, "wb"))
    prg = romrev.tables(rom)
    pal, chrram = list(n.pal), bytes(n.chrram)
    bgbase = 0x1000 if n.ppuctrl & 0x10 else 0
    spbase = 0x1000 if n.ppuctrl & 0x08 else 0

    def tile(base, t):
        return [[(chrram[base + t * 16 + y] >> (7 - x) & 1) | (chrram[base + t * 16 + 8 + y] >> (7 - x) & 1) << 1
                 for x in range(8)] for y in range(8)]
    sp = Palette()
    sp.mapped = {}
    attr = lambda r, c: n.vread(0x23C0 + (r // 4) * 8 + c // 4) >> ((r & 2) * 2 + (c & 2)) & 3
    tiles, tindex = [], {}

    def bg(t, q):
        if (t, q) not in tindex:
            tindex[(t, q)] = len(tiles)
            data = []
            for row in tile(bgbase, t):
                px = [sp.index(pal[q * 4 + v]) if v else 0 for v in row]
                data.append([sum((px[x] >> pl & 1) << (7 - x) for x in range(8)) for pl in range(4)])
            tiles.append(data)
        return tindex[(t, q)]
    rows = [[bg(n.vread(0x2000 + r * 32 + c), attr(r, c)) for c in range(32)] for r in range(3, 28)]
    chars = [bg(t, 0) for t in prg[0x1C000 + 0xCA88 - 0xC000:0x1C000 + 0xCA88 - 0xC000 + 64]]
    err = [bg(t, 0) for t in prg[0x4000 + 0xAC98 - 0x8000:0x4000 + 0xAC98 - 0x8000 + 15]]
    cur = tile(spbase, 0x0A)
    lines = []
    for y in range(16):
        row = cur[y] + [0] * 8 if y < 8 else [0] * 16
        mask, planes = planar16([sp.index(pal[16 + 4 + v]) if v else 0 for v in row], [v != 0 for v in row])
        lines.append([mask] + planes)
    print("entry screen: %d tiles, colours %s" % (len(tiles), " ".join("%02X" % c for c in sp.nes)))
    L.append("entry_pal:                      | \"ENTER SACRED WORDS\": its ST colours")
    L.append("        .word " + ",".join("0x%03X" % st_colour(c) for c in (sp.nes + [0x0F] * 16)[:16]))
    L.append("entry_map:                      | name table rows 3-27: tiles of entry_tiles")
    for row in rows:
        L.append("        .byte " + ",".join("%d" % v for v in row))
    L.append("entry_chars:                    | the 64 characters ($CA88) as tiles of entry_tiles")
    L.append("        .byte " + ",".join("%d" % v for v in chars))
    L.append("entry_error:                    | ERROR!TRY AGAIN ($AC98)")
    L.append("        .byte " + ",".join("%d" % v for v in err))
    L.append("        .even")
    L.append("entry_tiles:                    | 8 lines of 4 plane bytes")
    for t in tiles:
        L.append("        .byte " + ",".join("0x%02X" % b for row in t for b in row))
    if len(tiles) > 255:
        raise SystemExit("entry screen: too many tiles")
    words(L, "entry_cursor", [lines], "the cursors: sprite tile $0A, palette 1, behind the background")


PACKS = {}                              # number -> (file name, bytes): data the play build loads from the disk
WSETS = []                              # each world's own pictures: [(label, pictures)]


def add_pack(num, name, data):
    """A pack: in a DISKDATA build the file DATA\\name on the disk, else bytes in the program (pack_tab).
    Numbers: 0-2 World 1's stages, 3 its fortress, 4-6 World 2's stages, 7 the title, 8 World 2's rooms, 9
    World 2's fortress, 10-11 the worlds' own pictures, 12-14 World 3's stages, 15 its pictures, 16 its
    rooms, 17 its fortress, 18 the entry screen, 19 the fortress's code (an overlay, made by the Makefile:
    data None), 20 the sky stage, 21 the sky enemies' pictures, 22 the sky's code, 23 the pause screen, 24 the
    ending's movie, 25 the credits, 26 World 2's enemies' code (an overlay, as 19 and 22)."""
    PACKS[num] = (name, None if data is None else bytes(data))


def packs_out(L, datadir):
    """pack_tab or pack_names, and the files."""
    os.makedirs(datadir, exist_ok=True)
    nums = sorted(PACKS)
    assert nums == list(range(len(nums)))
    L.append("PACK_MAX = %d                   | the largest pack" % max(len(d or b"") for _, d in PACKS.values()))
    L.append("PACK_RES = %d                   | the pack buffer: a fortress's rooms or World 2's or 3's rooms"
             % max(FORT_RES + [len(PACKS[n][1]) for n in (8, 16) if n in PACKS]))
    L.append(".ifdef DISKDATA")
    L.append("pack_names:                     | per pack 20 bytes: its file on the disk")
    for n in nums:
        path = "DATA\\\\" + PACKS[n][0]
        assert len(path) - 1 < 20
        L.append('        .ascii  "%s"' % path)
        L.append("        .space  %d" % (20 - (len(path) - 1)))
    L.append(".else")
    L.append("pack_tab:                       | per pack: its start and end, from here")
    for n in nums:
        L.append("        .long   pack%d-pack_tab, pack%d_end-pack_tab" % (n, n))
    for n in nums:
        d = PACKS[n][1] or b""                  # (a pack the Makefile makes, the overlays: none here)
        L.append("        .even")
        L.append("pack%d:                         | %s" % (n, PACKS[n][0]))
        for i in range(0, len(d), 32):
            L.append("        .byte " + ",".join("%d" % b for b in d[i:i + 32]))
        L.append("pack%d_end:" % n)
    L.append("        .even")
    L.append(".endif")
    for n in nums:
        if PACKS[n][1] is not None:
            open(os.path.join(datadir, PACKS[n][0]), "wb").write(PACKS[n][1])


def pack_tail(L, first, name, what, disk=None):
    """The data lines from the label `first` to the end of L are taken out and put back packed (LZ4) as
    <name>_pack ... <name>_pack_end, with o_<label> = each label's place in the unpacked bytes: for screens
    that are only on now and then, unpacked when they open (pause.s, password.s)."""
    i0 = next(i for i, ln in enumerate(L) if ln.startswith(first + ":"))
    buf, offs = bytearray(), []
    for ln in L[i0:]:
        code = ln.split("|")[0].strip()
        if not code:
            continue
        if code.endswith(":"):
            offs.append((code[:-1], len(buf)))
        elif code.startswith(".byte"):
            buf += bytes(int(v, 0) for v in code[5:].split(","))
        elif code.startswith(".word"):
            for v in code[5:].split(","):
                buf += int(v, 0).to_bytes(2, "big")
        elif code == ".even":
            buf += b"\0" * (len(buf) & 1)
        else:
            raise SystemExit("pack_tail: " + ln)
    packed = lzpack.pack(bytes(buf))
    assert lzpack.unpack(packed) == bytes(buf)
    print("%s: %d bytes packed to %d" % (name, len(buf), len(packed)))
    del L[i0:]
    for lab, o in offs:
        L.append("        .equ    o_%s, %d" % (lab, o))
    if disk:                                    # (a pack of its own: a file on the disk, read when it opens)
        add_pack(disk[0], disk[1], packed)
        return len(buf)
    L.append("%s_pack:                     | %s, packed (tools/lzpack.py): %d bytes unpacked" % (name, what, len(buf)))
    for i in range(0, len(packed), 32):
        L.append("        .byte " + ",".join("%d" % b for b in packed[i:i + 32]))
    L.append("%s_pack_end:" % name)
    L.append("        .even")
    return len(buf)


def words(L, label, pictures, comment=""):
    L.append(label + ":" + ("          | " + comment if comment else ""))
    for lines in pictures:
        for ln in lines:
            L.append("        .word " + ",".join("0x%04X" % v for v in ln))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("rom")
    ap.add_argument("outdir")
    args = ap.parse_args()
    print("ROM: " + romrev.NAMES[romrev.check(args.rom)])
    w1 = World1(args.rom)
    nes_pal = w1.palette(0)                       # the sprite palettes are the same in all three stages
    base = Palette()
    base.nes = list(FIXED_COLOURS)
    base.mapped = {}
    base.cap = 8

    # sprites (colours 0-7, the same in every stage)
    poses = run_pose_builder(args.rom)
    sprite_pal = nes_pal[16:20]
    hud_pal = nes_pal[16 + HUD_PAL * 4:20 + HUD_PAL * 4]
    frames = []
    for pose_pal, pose in [(pp, pose) for pp in range(4) for pose in POSES + [DUCK] + CLIMB + [DEATH]]:
        spal = nes_pal[16 + pose_pal * 4:20 + pose_pal * 4]
        img = [[None] * 16 for _ in range(25)]
        sprites = list(poses[pose])
        if pose in (2, 3):                      # $D33C/$D350
            sprites = [(dy + 1, t, a, dx + (1 if pose == 3 else -1)) if i < 4 else (dy, t, a, dx)
                       for i, (dy, t, a, dx) in enumerate(sprites)]
        for i, (dy, t, a, dx) in reversed(list(enumerate(sprites))):   # the first sprite is on top
            tp = w1.tile_pixels(t, 0)
            for yy in range(8):
                for xx in range(8):
                    sx = 7 - xx if a & 0x40 else xx
                    sy = 7 - yy if a & 0x80 else yy
                    c = tp[sy][sx]
                    if not c:
                        continue
                    X = dx + 4 + xx
                    Y = dy + 1 + 16 + yy                # sprites show one line below their y
                    if 0 <= X < 16 and 0 <= Y < 25:
                        img[Y][X] = base.index(spal[c])
        lines = []
        for Y in range(25):
            px = [c or 0 for c in img[Y]]
            mask, planes = planar16(px, [c is not None for c in img[Y]])
            lines.append([mask] + planes)
        frames.append(lines)
    arrows = [sprite8(w1, t, a, sprite_pal, base) for t, a in ARROWS]
    # the rooms' enemies in sprite palette 2: the enemies' chamber's ($22, poses $40, $41: the same, mirrored):
    # 21, 22; the training room's ($8903: poses $10-$13): 23-26
    ROOM_ENEMIES = ([(0x16, 0, 0, 0), (0x17, 0, 8, 0), (0x90, 0, 0, 8), (0x91, 0, 8, 8)],
                    [(0x17, 0x40, 0, 0), (0x16, 0x40, 8, 0), (0x91, 0x40, 0, 8), (0x90, 0x40, 8, 8)],
                    [(0xBD, 0x00, 0, 0), (0xBD, 0x40, 8, 0), (0xBD, 0x80, 0, 8), (0xBD, 0xC0, 8, 8)],
                    [(0xBE, 0x00, 0, 0), (0xBE, 0x40, 8, 0), (0xBF, 0x00, 0, 8), (0xBF, 0x40, 8, 8)],
                    [(0x2A, 0x00, 0, 0), (0x2A, 0x00, 8, 0), (0x2A, 0x80, 0, 8), (0x2A, 0x80, 8, 8)],
                    [(0xBF, 0x80, 0, 0), (0xBF, 0xC0, 8, 0), (0xBE, 0x80, 0, 8), (0xBE, 0xC0, 8, 8)])

    def world_pics(w1, nes_pal):
        """World 1's kinds of pictures (spr16_gfx 0-29, the jumper's rows, the flock) in a world's tiles and
        sprite colours (World 1's, World 3's)."""
        p2 = nes_pal[16 + 2 * 4:20 + 2 * 4]
        jrows = [compose(w1, parts, 8, p2, base) for parts in JUMPER_ROWS]
        flockp = [compose(w1, [(t, a & 0xFF, dx, dy) for t, a, dx, dy in parts], 16,
                          nes_pal[20:24] if parts[0][1] & 0x100 else p2, base) for parts in FLOCK_PICS]
        spr16 = [sprite16(w1, t, a, nes_pal[16 + sp * 4:20 + sp * 4], base) for t, sp, a in SPR16]
        p3 = nes_pal[16 + 3 * 4:20 + 3 * 4]
        for t in (0xD4, 0xD6):                      # the hopper (type $50), poses $14, $15 ($C667): 8, 9
            spr16.append(compose(w1, [(t, 0, 0, 0), (t, 0x40, 8, 0), (t + 1, 0, 0, 8), (t + 1, 0x40, 8, 8)], 16, p3, base))
        for parts in ([(0xE8, 0, 0, 8), (0xE8, 0x40, 8, 8)],                       # the pop-up (type $18), poses
                      [(0xE9, 0, 0, 8), (0xEA, 0, 8, 8)],                           # 9, $0A, $0B, $0C, $0D: 10-14
                      [(0xEA, 0x40, 0, 8), (0xE9, 0x40, 8, 8)],
                      [(0xEB, 0, 0, 0), (0xEC, 0, 8, 0), (0xED, 0, 0, 8), (0xEE, 0, 8, 8)],
                      [(0xEC, 0x40, 0, 0), (0xEB, 0x40, 8, 0), (0xEE, 0x40, 0, 8), (0xED, 0x40, 8, 8)]):
            spr16.append(compose(w1, parts, 16, p3, base))
        p1 = nes_pal[20:24]
        for t, a in ((0x4A, 0), (0x5A, 0x40), (0x4B, 0)):     # $DD9D's end: puff poses $32, $31, $30: 15-17
            spr16.append(compose(w1, [(t, a, 0, 0), (t, a, 8, 0), (t, a, 0, 8), (t, a, 8, 8)], 16, p1, base))
        for parts in ([(0x27, 0, 4, 4)],                                  # its hearts ($C667 0, 1, $1A): 18-20
                      [(0x94, 0, 4, 0), (0xAE, 0, 4, 8)],
                      [(0x92, 0, 1, 0), (0x94, 0, 7, 0), (0x93, 0, 1, 8), (0xAE, 0, 7, 8)]):
            spr16.append(compose(w1, parts, 16, p1, base))
        rp2 = [w1.b(w1.A(0x7DA7) + 24 + i) for i in range(4)]
        spr16 += [compose(w1, parts, 16, rp2, base) for parts in ROOM_ENEMIES]
        # 27: an enemy as a hammer under the harp ($DF9D: tiles $AA, $AB at x, from y); 28: the harp (pose $19 of
        # $C667); 29: the drink (pose $36 of $C4CD)
        ITEM_PICS = (([(0xAA, 0, 4, 0), (0xAB, 0, 4, 8)], 1),
                     ([(0x3D, 0, 0, 0), (0x3D, 0x40, 7, 0), (0x4D, 0, 0, 8), (0x4D, 0x40, 7, 8)], 0),
                     ([(0x48, 0, 0, 0), (0x58, 0, 0, 8)], 1))
        for parts, q in ITEM_PICS:
            spr16.append(compose(w1, parts, 16, nes_pal[16 + 4 * q:20 + 4 * q], base))
        return spr16, jrows, flockp

    spr16, jrows, flockp = world_pics(w1, nes_pal)
    ITEM_PICS = (([(0xAA, 0, 4, 0), (0xAB, 0, 4, 8)], 1),
                 ([(0x3D, 0, 0, 0), (0x3D, 0x40, 7, 0), (0x4D, 0, 0, 8), (0x4D, 0x40, 7, 8)], 0),
                 ([(0x48, 0, 0, 0), (0x58, 0, 0, 8)], 1))
    spr8 = [sprite8(w1, e[0], e[2] if len(e) > 2 else 0, nes_pal[16 + e[1] * 4:20 + e[1] * 4], base) for e in SPR8]
    hud = [sprite8(w1, t, 0, hud_pal, base) for t in HUD_TILES]
    font = []                                    # background tiles $00-$2F: 0-9, signs, A-Z ($16-$2F)
    for t in range(0x50):
        tp = w1.tile_pixels(t, 0x1000)
        font.append([sum(0x80 >> x for x in range(8) if tp[y][x]) for y in range(8)])
    if len(base.nes) > 8:
        raise SystemExit("the sprites need more than the 8 fixed colours: %s" % base.nes)

    # the three stages
    os.makedirs(args.outdir, exist_ok=True)
    L = ["| World 1 data made by tools/make_w1.py from the ROM. Never committed.",
         "        .section .rodata",
         "        .even",
         "PIT_X0 = 0x22",
         "PIT_Y0 = 0xAA",
         "POSE_DUCK = %d" % DUCK,
         "POSE_DEATH = %d" % (len(POSES) + 1 + len(CLIMB)),
         "HUD_HEART = 10",
         "HUD_BOX = 11",
         "POSES_PER_PAL = %d" % (len(POSES) + 1),
         "FONT_COLOUR = %d" % base.index(0x30),
         "EXIT_DOOR = 0x29",
         "FLYER_HP = %d" % w1.b(0x7E20 + 8),            # type $40: hit points
         "CRAWL_HP = %d" % w1.b(0x7E20 + 5),            # type $28: hit points
         "HOP_HP = %d" % w1.b(0x7E20 + 10),             # type $50: hit points
         "JUMP_HP = %d" % w1.b(0x7E20 + 13),
         "TRAIN_HP = %d" % w1.b(0x7E20 + 1),            # type $08 (the training room's): hit points            # type $68: hit points, hearts it leaves
         "stage_doors:                    | per stage, the offset of its chamber doors",
         "        .long   s1_doors-stage_doors, s2_doors-stage_doors, s3_doors-stage_doors",
         "        .long   s4_doors-stage_doors, s5_doors-stage_doors, s6_doors-stage_doors     | World 3's",
         "stage_table:                    | per stage, offsets from here: palette, blocks, map, collision, enemy types, jumper places, second group's types and jumper places; rows, cam0",
         "        .long   s1_pal-stage_table, stage_buf-stage_table, stage_buf+S1_GFX-stage_table, stage_buf+S1_COLL-stage_table, s1_types-stage_table, s1_jump-stage_table, s1_types2-stage_table, s1_jump2-stage_table",
         "        .word   S1_ROWS, S1_CAM0",
         "        .long   s2_pal-stage_table, stage_buf-stage_table, stage_buf+S2_GFX-stage_table, stage_buf+S2_COLL-stage_table, s2_types-stage_table, s2_jump-stage_table, s2_types2-stage_table, s2_jump2-stage_table",
         "        .word   S2_ROWS, S2_CAM0",
         "        .long   s3_pal-stage_table, stage_buf-stage_table, stage_buf+S3_GFX-stage_table, stage_buf+S3_COLL-stage_table, s3_types-stage_table, s3_jump-stage_table, s3_types2-stage_table, s3_jump2-stage_table",
         "        .word   S3_ROWS, S3_CAM0"] + [
         "        .long   s%d_pal-stage_table, stage_buf-stage_table, stage_buf+S%d_GFX-stage_table, stage_buf+S%d_COLL-stage_table, s%d_types-stage_table, s%d_jump-stage_table, s%d_types2-stage_table, s%d_jump2-stage_table\n        .word   S%d_ROWS, S%d_CAM0" % ((k,) * 9) for k in (4, 5, 6)]   # World 3's (stage_table + 36 * (stage + 3))
    L.append("pw_chars:                       | $CA88: the password's 64 characters as font tiles")
    L.append("        .byte " + ",".join("%d" % w1.prg[7 * 0x4000 + 0xCA88 - 0xC000 + i] for i in range(64)))
    L.append("fixed_objects:                  | $7B60: per second-group slot 8 x (stage, screen, line, -), $FF ends")
    L.append("        .byte " + ",".join("%d" % w1.b(0x7B60 + i) for i in range(128)))
    L.append("w1_items:                       | $7E07: the stage items: how many, then stage, screen, place, kind")
    L.append("        .byte " + ",".join("%d" % w1.b(0x7E07 + i) for i in range(1 + 4 * w1.b(0x7E07))))
    L.append("enemy_hearts:                   | hearts left by type, $7E30")
    L.append("        .byte " + ",".join("%d" % w1.b(0x7E30 + i) for i in range(16)))
    L.append("enemy_damage:                   | damage by type, $7E40")      # small tables first (in reach)
    L.append("        .byte " + ",".join("%d" % w1.b(0x7E40 + i) for i in range(16)))
    w3 = World3(args.rom)                       # World 3's: the same tables at its own places (tools/world3.py)
    L.append("w3_hearts:                      | World 3's hearts and damage by type ($7949, $7959), as above")
    L.append("        .byte " + ",".join("%d" % w3.b(w3.A(0x7E30) + i) for i in range(16)))
    L.append("        .byte " + ",".join("%d" % w3.b(w3.A(0x7E40) + i) for i in range(16)))
    L.append("w3_hp:                          | World 3's hit points by type ($7939)")
    L.append("        .byte " + ",".join("%d" % w3.b(w3.A(0x7E20) + i) for i in range(16)))
    L.append("w3_fixed:                       | World 3's fixed objects ($769B), as fixed_objects")
    L.append("        .byte " + ",".join("%d" % w3.b(w3.A(0x7B60) + i) for i in range(128)))
    L.append("w3_items:                       | World 3's stage items ($792C), as w1_items")
    L.append("        .byte " + ",".join("%d" % w3.b(w3.A(0x7E07) + i) for i in range(1 + 4 * w3.b(w3.A(0x7E07)))))
    L.append("        .even")
    words(L, "spr8_gfx", spr8, "8 x 8 sprites (list in tools/make_w1.py)")
    # World 2's own 16 x 16 pictures, with spr16_gfx's numbers from 10 on: the pop-up's poses in World 2's
    # tiles (10-14), the big end's puffs and hearts in its colours (15-20)
    w2o = World2(args.rom)
    w2sp = w2o.palette(0)[16:32]
    w2s16 = []

    def w2pose(n):
        """A pose of $C667 in World 2 (bank 2 $9C00, $9D00 for $10 on: four sprites of dy, tile, attributes,
        dx; dy $7F: none) as compose's parts, in a 16 x 16 picture from (y - 8, x - 4), and its palette."""
        at = (0x9D00 if n >= 16 else 0x9C00) + (n & 15) * 16
        parts, q = [], 0
        for i in range(4):
            dy, t, at_, dx = (w2o.b(at + 4 * i + k) for k in range(4))
            if dy == 0x7F:
                continue
            parts.append((t, at_ & 0xC0, ((dx + 4) & 255), ((dy + 8) & 255)))
            q = at_ & 3
        return parts, q

    for n in (9, 0x0A, 0x0B, 0x0C, 0x0D):       # the pop-up (type $18): 10-14 (9 is not used)
        parts, q = w2pose(n)
        w2s16.append(compose(w2o, [p for p in parts if p[2] < 16 and p[3] < 16], 16, w2sp[4 * q:4 * q + 4], base))
    for t, a in ((0x4A, 0), (0x5A, 0x40), (0x4B, 0)):
        w2s16.append(compose(w2o, [(t, a, 0, 0), (t, a, 8, 0), (t, a, 0, 8), (t, a, 8, 8)], 16, w2sp[4:8], base))
    for parts in ([(0x27, 0, 4, 4)],
                  [(0x94, 0, 4, 0), (0xAE, 0, 4, 8)],
                  [(0x92, 0, 1, 0), (0x94, 0, 7, 0), (0x93, 0, 1, 8), (0xAE, 0, 7, 8)]):
        w2s16.append(compose(w2o, parts, 16, w2sp[4:8], base))
    for n in (4,):                              # 21: type $50 (pose 4)
        parts, q = w2pose(n)
        w2s16.append(compose(w2o, parts, 16, w2sp[4 * q:4 * q + 4], base))
    for n in (0x63, 0x50, 0x51, 0x52, 0x53,     # 22: type $20 (pose $63 of $C4CD: from y - 9); 23-26: type
              0x54, 0x55,                       # $28 (poses $50-$53); 27-28: type $40 (poses $54, $55);
              0x64, 0x65, 0x66, 0x67,           # 29-32: type $38 (poses $64-$67)
              0x42, 0x43, 0x44, 0x45, 0x46, 0x47):   # 33-34: type $48's head; 35-38: its body
        sp = w2_run_poses(args.rom, [n])[n]
        w2s16.append(compose(w2o, [(t, a & 0xC0, dx + 4, dy + 9) for dy, t, a, dx in sp], 16,
                             w2sp[4 * (sp[0][2] & 3):4 * (sp[0][2] & 3) + 4], base))
    for parts, q in ITEM_PICS:                  # 39: the hammer an enemy becomes; 40: the harp; 41: the drink
        w2s16.append(compose(w2o, parts, 16, w2sp[4 * q:4 * q + 4], base))
    # Each world's own pictures (pics_load in main.s): a pack per world, unpacked behind the stage in stage_buf
    # (wpics). Both worlds' 16 x 16 pictures have one numbering (spr16_gfx = wpics): 10-20 the pop-up, the big
    # end's puffs and hearts, 21-26 the rooms' enemies (in each world's rooms' colours: World 2's sprite
    # palettes are its rooms'), 27-29 hammer, harp, drink; 0-9 and 30 on
    # are each world's own: World 1's flyer, crawler and hopper (0-9); World 2's thief (0-3), type $28 (4-7),
    # $40 (8-9), $50 (30), $20 (31), $48's head (32-33) and body (34-37).
    w2room = [compose(w2o, parts, 16, w2sp[8:12], base) for parts in ROOM_ENEMIES]
    w2new = (w2s16[19:23] + w2s16[13:17] + w2s16[17:19] + w2s16[0:11] + w2room + w2s16[29:32]
             + w2s16[11:13] + w2s16[23:29])
    assert len(spr16) == 30 and len(w2s16) == 32 and len(w2new) == 38
    flat = lambda pics: [v for lines in pics for ln in lines for v in ln]
    WSETS.append([("spr16_gfx", spr16), ("jumper_gfx", jrows), ("flock_gfx", flockp),
                  ("plat_gfx", [compose(w1, [(0x9A, 0, 0, 0), (0x9A, 0, 8, 0)], 8, nes_pal[20:24], base)])])
    WSETS.append([("spr16_gfx", w2new),
                  ("w2_plat_gfx", [compose(w2o, [(0x9A, 0, 0, 0), (0x9A, 0, 8, 0)], 8, w2sp[4:8], base)]),
                  ("w2_spr8", [sprite8(w2o, 0xF5, 0, w2sp[8:12], base)])])
    # World 3's: World 1's kinds in its tiles and colours (0-29, the jumper, the flock, the platform at World
    # 1's places), then from 46 its own: the horned one ($58: poses $54, $56 of $C4CD), its orbiters (tiles
    # $C8, $C9 at (y, x), palette 2), the thief
    w3o = World3(args.rom)
    w3pal = w3o.palette(0)
    w3s16, w3j, w3f = world_pics(w3o, w3pal)
    w3sp = w3pal[16:32]
    w3own = []
    for n in (0x54, 0x56):
        sp = w2_run_poses(args.rom, [n], bank=3)[n]
        w3own.append(compose(w3o, [(t, a & 0xC0, dx + 4, dy + 9) for dy, t, a, dx in sp], 16,
                             w3sp[4 * (sp[0][2] & 3):4 * (sp[0][2] & 3) + 4], base))
    for t in (0xC8, 0xC9):
        w3own.append(compose(w3o, [(t, 0, 4, 8)], 16, w3sp[8:12], base))
    for n in (0x63, 0x65):                      # 50-51: the thief ($38: poses $63, $65 of $C4CD)
        sp = w2_run_poses(args.rom, [n], bank=3)[n]
        w3own.append(compose(w3o, [(t, a & 0xC0, dx + 4, dy + 9) for dy, t, a, dx in sp], 16,
                             w3sp[4 * (sp[0][2] & 3):4 * (sp[0][2] & 3) + 4], base))
    for k in range(4):                          # 52-59: the big flyer ($60: $8D72, five sprites a pose), its
        sp = [tuple(w3o.prg[3 * 0x4000 + 0x0D72 + 20 * k + 4 * i + j] for j in range(4)) for i in range(5)]
        for lo, hi in ((-8, 8), (8, 16)):       # left 16 pixels from x - 8 and right 8 from x + 8
            w3own.append(compose(w3o, [(t, a & 0xC0, ((dx + 128) & 255) - 128 - lo, (dy + 8) & 255)
                                       for dy, t, a, dx in sp if lo <= ((dx + 128) & 255) - 128 < hi],
                                 16, w3sp[8:12], base))
    for a in (0, 0x40):                         # 60-61: its shot (tile $A9, mirrored going right)
        w3own.append(compose(w3o, [(0xA9, a, 4, 8)], 16, w3sp[8:12], base))
    for n in (0x94, 0x95, 0x50, 0x51, 0x52, 0x53):   # 62-63: the flyer ($40: poses $94, $95 of $C4CD);
        sp = w2_run_poses(args.rom, [n], bank=3)[n]     # 64-67: the hopper ($50: poses $50-$53)
        w3own.append(compose(w3o, [(t, a & 0xC0, dx + 4, dy + 9) for dy, t, a, dx in sp], 16,
                             w3sp[4 * (sp[0][2] & 3):4 * (sp[0][2] & 3) + 4], base))
    WSETS.append([("spr16_gfx", w3s16), ("jumper_gfx", w3j), ("flock_gfx", w3f),
                  ("plat_gfx", [compose(w3o, [(0x9A, 0, 0, 0), (0x9A, 0, 8, 0)], 8, w3pal[20:24], base)]),
                  ("w3_own", w3own)])
    pad = 46 * 160 - sum(10 * len(p) for lab, pics in WSETS[2][:-1] for p in pics)   # (w3_own from 46)
    assert pad >= 0 and pad % 10 == 0
    WSETS[2].insert(-1, ("w3_pad", [[[0] * 5] * (pad // 10)]))
    for ws in WSETS:
        for lab, pics in ws:
            w = flat(pics)
            if any(w[k] for k in range(4, len(w), 5)):
                raise SystemExit("%s: a sprite uses a colour above 7 (plane 3)" % lab)
    words(L, "arrow_gfx", arrows, "up, right, left")
    words(L, "flame_gfx", [compose(w1, [(t, a & 0xC0, 0, 0)], 8, nes_pal[20:24], base)
                           for t, a in ((0x3B, 0x01), (0x3A, 0xC1), (0x3B, 0xC1), (0x3A, 0x01))],
          "the fire arrows' flame ($D8B7): four poses, 8 x 8 on the left of 16")
    PL = []                                     # (far data: at the end, past what the code reaches pc-relative)
    pause_screen(args.rom, PL)
    pack_tail(PL, "pause_map", "pause", "the pause screen's tiles, map and pictures", (23, "PAUSE.DAT"))
    entry_screen(args.rom, PL)
    entry_size = pack_tail(PL, "entry_map", "entry", "the entry screen's map (first: stage_buf is its copy), tiles and cursor",
                           (17 + 1, "ENTRY.DAT"))
    add_pack(19, "OVLF.DAT", None)              # the fortress's overlay: the Makefile makes it from the link
    add_pack(22, "OVLS.DAT", None)
    add_pack(26, "OVLW.DAT", None)              # World 2's enemies (the overlay of w2enemy.s)
    words(L, "crystal_gfx", [compose(w1, [(0x99, 0, 0, 0)], 8, nes_pal[16:20], base)],
          "a protective crystal ($D93D: tile $99, palette 0)")
    words(L, "hud_gfx", hud, "digits, heart, health box")
    L.append("font_gfx:                       | 8 bytes a character, 1 = ink")
    for glyph in font:
        L.append("        .byte " + ",".join("0x%02X" % b for b in glyph))
    L.append("        .even")
    # only palette 0's frames are kept; the hurt palettes 1-3 ($DD16) are made at drawing time by turning
    # each of palette 0's three ST colours into the other palette's (pit_recolour)
    npose = len(POSES) + 2 + len(CLIMB)
    recol = []
    for pp in range(1, 4):
        pairs = {}
        for c in (1, 2, 3):
            s_, d_ = base.index(nes_pal[16 + c]), base.index(nes_pal[16 + pp * 4 + c])
            if pairs.get(s_, d_) != d_:
                raise SystemExit("Pit's palette %d cannot be made from palette 0" % pp)
            pairs[s_] = d_
        for f0, fp in zip(frames[:npose], frames[pp * npose:(pp + 1) * npose]):
            for l0, lp in zip(f0, fp):
                px0 = [sum(((l0[1 + q] >> (15 - x)) & 1) << q for q in range(4)) for x in range(16)]
                pxp = [sum(((lp[1 + q] >> (15 - x)) & 1) << q for q in range(4)) for x in range(16)]
                if [pairs.get(c, c) if (l0[0] >> (15 - x)) & 1 else c for x, c in enumerate(px0)] != pxp:
                    raise SystemExit("Pit's palette %d differs from a recoloured palette 0" % pp)
        recol.append(sorted(pairs.items()))
    # Pit's strength colours ($C3E0: strength & 7, 4 at most, picks colours 1 and 3 from $C409; 2 stays $26)
    fx = lambda a: w1.prg[7 * 0x4000 + a - 0xC000]
    for st in range(1, 5):
        c1, c3 = fx(0xC409 + 2 * st), fx(0xC40A + 2 * st)
        recol.append([(base.index(nes_pal[17]), base.index(c1)), (base.index(nes_pal[18]), base.index(0x26)),
                      (base.index(nes_pal[19]), base.index(c3))])
    # pit_recol (d0 = 1-3 a hurt palette, 4-7 strength 1-4; a0 = a frame of palette 0 -> a0 = pit_scratch):
    # palette 0 uses ST colours 1-3 (planes 0 and 1 only), so per line m1 = p0 & ~p1, m2 = ~p0 & p1,
    # m3 = p0 & p1, and each new plane is the OR of the masks whose colour turns into one with that plane's
    # bit: a few instructions a line
    if any(sorted(dict(r)) != [1, 2, 3] for r in recol):
        raise SystemExit("Pit's palette 0 is not ST colours 1-3: pit_recol needs another way")
    nl = len(frames[0])
    R = ["| Pit in another palette, made by tools/make_w1.py (palette 0's colours 1-3 into palette d0's)", "pit_recol:",
         "        lea     pit_scratch(%pc),%a2", "        move.l  %a2,-(%sp)", "        moveq   #%d,%%d7" % (nl - 1),
         "        subq.w  #1,%d0", "        add.w   %d0,%d0", "        move.w  70f(%pc,%d0.w),%d0",
         "        jmp     70f(%pc,%d0.w)", "70:     .word   " + ",".join("7%df-70b" % (k + 1) for k in range(len(recol)))]
    L_, L = L, R
    for k, r in enumerate(recol):
        dst = dict(r)
        L += ["7%d:     move.w  (%%a0)+,(%%a2)+" % (k + 1), "        move.w  (%a0)+,%d1", "        move.w  (%a0)+,%d2",
              "        addq.w  #4,%a0", "        move.w  %d1,%d5", "        and.w   %d2,%d5",
              "        move.w  %d1,%d3", "        eor.w   %d5,%d3", "        move.w  %d2,%d4", "        eor.w   %d5,%d4"]
        for q in range(3):
            regs = ["%%d%d" % (2 + c) for c in (1, 2, 3) if dst[c] >> q & 1]
            if not regs:
                L.append("        clr.w   (%a2)+")
            elif len(regs) == 1:
                L.append("        move.w  %s,(%%a2)+" % regs[0])
            else:
                L.append("        move.w  %s,%%d6" % regs[0])
                for rg in regs[1:]:
                    L.append("        or.w    %s,%%d6" % rg)
                L.append("        move.w  %d6,(%a2)+")
        L += ["        clr.w   (%a2)+", "        dbra    %%d7,7%db" % (k + 1)] + (["        bra     79f"] if k < len(recol) - 1 else [])
    L += ["79:     move.l  (%sp)+,%a0", "        rts"]
    open(os.path.join(args.outdir, "recol.s"), "w").write("\n".join(L) + "\n")
    L = L_
    words(L, "pit_frames", frames[:npose], "palette 0's poses, 25 lines of mask, planes (the stages follow)")
    report = []
    stage_buf = 0
    for ws, stage in [(w1, 0), (w1, 1), (w1, 2), (w3, 0), (w3, 1), (w3, 2)]:
        n = stage + 1 + (3 if ws is w3 else 0)  # (World 3: s4_ to s6_, packs 12-14)
        spal = ws.palette(stage)
        pal = Palette()
        pal.nes = list(base.nes)
        pal.mapped = {}
        pal.cap = 16
        rows, pals = ws.stage_map(stage)
        blocks, gfx, stage_gfx = {}, [], []
        for y, row in enumerate(rows):
            out = []
            for x, m in enumerate(row):
                key = (m, pals[y][x])
                if key not in blocks:
                    blocks[key] = len(gfx)
                    gfx.append(block_gfx(ws, m, spal, key[1], pal))
                out.append(blocks[key])
            stage_gfx.append(out)
        nscr = len(ws.screens(stage))           # the chamber doors: open and closed ($8333: $51 over $52)
        door_list = []
        for k, pos, door in ws.doors(stage):
            r50 = (nscr - 1 - k) * 15 + (pos >> 4)
            x = pos & 15
            ent = [r50 * 16 + 16 + x, door]
            for m, yy in ((0x50, r50), (door, r50 + 1), (0x51, r50), (0x52, r50 + 1)):
                key = (m, pals[yy][x])
                if key not in blocks:
                    blocks[key] = len(gfx)
                    gfx.append(block_gfx(ws, m, spal, key[1], pal))
                ent.append(blocks[key])
            door_list.append(ent)
        if len(gfx) > 255:
            raise SystemExit("stage %d: more than 255 different blocks: %d" % (n, len(gfx)))
        if n == 1:                              # the score corridor's tiles, in 1-1's colours
            corr = []
            for t, sub in CORRIDOR_TILES:
                tp = ws.tile_pixels(t)
                for ly in range(8):
                    px = [pal.index(spal[sub * 4 + c]) if c else 0 for c in tp[ly]] + [0] * 8
                    corr.append([v >> 8 for v in planar16(px)[1]])
        st_pal = [st_colour(c) for c in pal.nes] + [0] * (16 - len(pal.nes))
        if n == 1:                              # near the code (in reach): before the font
            at = next(i for i, ln in enumerate(L) if ln.startswith("font_gfx:"))
            L[at:at] = (["corr_tiles:                     | the score corridor's tiles: 8 lines of 4 plane bytes"]
                        + ["        .byte " + ",".join("0x%02X" % b for b in ln) for ln in corr])
        cam0 = len(rows) * 16 - 240 - 2         # as at 1-1's start: FD = $EE, the bottom screen 2 lines down
        L.append("S%d_ROWS = %d" % (n, len(rows)))
        L.append("S%d_CAM0 = %d" % (n, cam0))
        L.append("s%d_pal:" % n)
        L.append("        .word " + ",".join("0x%03X" % c for c in st_pal))
        L.append("s%d_types:                      | enemy type per screen (from the bottom), $7D3A" % n)
        tp = ws.w(ws.A(0x7D3A) + 2 * stage)
        L.append("        .byte " + ",".join("%d" % ws.b(tp + i) for i in range(len(ws.screens(stage)) + 4)))
        L.append("        .even")
        L.append("s%d_types2:                     | the second group's type per screen, $7CD0" % n)
        t2 = ws.w(ws.A(0x7CD0) + 2 * stage)
        L.append("        .byte " + ",".join("%d" % ws.b(t2 + i) for i in range(len(ws.screens(stage)) + 4)))
        L.append("        .even")
        L.append("s%d_jump2:                      | the second group's jumper per screen, $7D05" % n)
        j2 = ws.w(ws.A(0x7D05) + 2 * stage)
        L.append("        .byte " + ",".join("%d" % ws.b(j2 + i) for i in range(len(ws.screens(stage)) + 4)))
        L.append("        .even")
        L.append("s%d_jump:                       | per screen: line (high nibble), x (low), $7D6F" % n)
        jp = ws.w(ws.A(0x7D6F) + 2 * stage)
        L.append("        .byte " + ",".join("%d" % ws.b(jp + i) for i in range(len(ws.screens(stage)) + 4)))
        L.append("        .even")
        L.append("s%d_doors:                      | chamber doors: map offset of the door, its number, blocks of $50, the door, $51, $52; -1 ends" % n)
        for e in door_list:
            L.append("        .word %d" % e[0])
            L.append("        .byte " + ",".join("%d" % v for v in e[1:]) + ",0")
        L.append("        .word -1")
        raw = bytearray()                       # blocks, map of blocks, map numbers: packed, unpacked
        for lines in gfx:                       # into stage_buf at each stage's start
            for planes in lines:
                for q in planes:
                    raw += bytes([q >> 8, q & 255])
        gfx_at = len(raw)
        for row in stage_gfx:
            raw += bytes(row)
        coll_at = len(raw)
        for row in rows:
            raw += bytes(row)
        packed = lzpack.pack(bytes(raw))
        assert lzpack.unpack(packed) == bytes(raw)
        stage_buf = max(stage_buf, len(raw))
        L.append("S%d_GFX = %d" % (n, gfx_at))
        L.append("S%d_COLL = %d" % (n, coll_at))
        add_pack(n - 1 if n < 4 else n + 8, "STAGE%d%d.DAT" % ((n - 1) // 3 * 2 + 1, (n - 1) % 3 + 1), packed)       # blocks, map of blocks, map numbers
        L.append("        .even")
        report.append("%d-%d: %d rows, %d blocks, %d colours, near: %s" % (
            (n - 1) // 3 * 2 + 1, (n - 1) % 3 + 1, len(rows), len(gfx), len(pal.nes),
            " ".join("%02X->%02X" % kv for kv in sorted(pal.mapped.items())) or "none"))

    W2L = []                                    # (far data, with the pause and entry screens')
    stage_buf = max(stage_buf, world2_data(args.rom, W2L, base, report))
    sky = Sky(args.rom)
    sky_base = Palette()
    sky_base.nes = list(SKY_COLOURS)
    sky_base.mapped = {}
    sky_base.cap = 8
    cols, nblocks, pal, _, raw_size, packed = sideways_pack(sky, 0, sky_base)
    stage_buf = max(stage_buf, raw_size)
    W2L.append("SKY_COLS = %d" % cols)
    W2L.append("sky_pal:")
    st_pal = [st_colour(c) for c in pal.nes] + [0] * (16 - len(pal.nes))
    W2L.append("        .word " + ",".join("0x%03X" % c for c in st_pal))
    W2L.append("sky_table:")
    W2L.append("        .long sky_pal-w2_table, w2s1_doors-w2_table")
    W2L.append("        .word SKY_COLS, %d" % nblocks)
    W2L.append("        .long sky_wtypes-w2_table, sky_gtypes-w2_table")
    nscr = len(sky.screens(0))
    for label, pointer in (("sky_wtypes", 0xBF07), ("sky_gtypes", 0xBEF2)):
        table = sky.w(pointer)
        W2L.append("%s:                           | sky enemies' types by screen" % label)
        W2L.append("        .byte " + ",".join("%d" % sky.b(table + i) for i in range(nscr + 2)))
    W2L.append("sky_etab:                       | hearts, damage, hit points by type / 8")
    for address in (0xBF4F, 0xBF5F, 0xBF3F):
        W2L.append("        .byte " + ",".join("%d" % sky.b(address + i) for i in range(16)))
    SKL = ["| Medusa's tables (made by tools/make_w1.py; in the sky's overlay, skyenemy.s)", "sky_boss_vel:"]
    for offset in range(0, 56, 16):
        SKL.append("        .byte " + ",".join(
            "%d" % sky.b(0xB204 + i) for i in range(offset, min(offset + 16, 56))))
    SKL.append("sky_boss_sine:")
    for offset in range(0, 256, 16):
        SKL.append("        .byte " + ",".join(
            "%d" % sky.b(0xB240 + i) for i in range(offset, offset + 16)))
    open(os.path.join(args.outdir, "skytab.s"), "w").write("\n".join(SKL) + "\n")
    add_pack(20, "SKY.DAT", packed)
    report.append("sky: %d columns, %d blocks, %d bytes packed to %d" %
                  (cols, nblocks, raw_size, len(packed)))

    # the chambers behind the doors $20-$27 ($8208 in bank 6 gives the pair of room screens, the second is
    # the room; the screen list is at $7BF6) in the chambers' colours ($7DA7, palette 31)
    room_pal_nes = [w1.b(0x7DA7 + i) for i in range(32)]
    pairs = [w1.prg[6 * 0x4000 + 0x8208 - 0x8000 + d] for d in range(8)]
    rooms, door_room = [], []
    for d in range(8):
        ptr = w1.w(0x7BF6 + 2 * (pairs[d] + 1))
        if ptr not in rooms:
            rooms.append(ptr)
        door_room.append(rooms.index(ptr))
    # the treasure chamber's pots (pose $0E: $46 $47 / $56 $57), their puffs ($84EF: $4A, $5A, $4B in all four
    # places, the pot's colours) and the 12 contents ($8523: tiles $861E, attributes $864E; 0-3 one pixel
    # right on the left)
    b6 = w1.prg[6 * 0x4000:7 * 0x4000]
    rsp = lambda q: room_pal_nes[16 + 4 * q:20 + 4 * q]
    pics = [compose(w1, [(0x46, 0, 0, 0), (0x47, 0, 8, 0), (0x56, 0, 0, 8), (0x57, 0, 8, 8)], 16, rsp(0), base)]
    for t in (0x4A, 0x5A, 0x4B):
        pics.append(compose(w1, [(t, 0, 0, 0), (t, 0, 8, 0), (t, 0, 0, 8), (t, 0, 8, 8)], 16, rsp(0), base))
    content_pic, seen = [], {}
    for c in range(12):
        tiles = [b6[0x861E - 0x8000 + 4 * c + i] for i in range(4)]
        attrs = [b6[0x864E - 0x8000 + 4 * c + i] for i in range(4)]
        key = (tuple(tiles), tuple(attrs), c < 4)
        if key not in seen:
            seen[key] = len(pics)
            nudge = 1 if c < 4 else 0
            parts = [(tiles[i], attrs[i] & 0xC0, (i & 1) * 8 + (nudge if i % 2 == 0 else 0), (i >> 1) * 8)
                     for i in range(4) if tiles[i] != 0x5F]
            pics.append(compose(w1, parts, 16, rsp(attrs[0] & 3), base))
        content_pic.append(seen[key])
    L.append("lair_places:                    | $8854: the enemies' chamber, y and x of each of the 8 (plus the random byte)")
    L.append("        .byte " + ",".join("%d" % b6[0x8854 - 0x8000 + i] for i in range(16)))
    L.append("lair_targets:                   | $884C: their first targets, by the random byte & 7")
    L.append("        .byte " + ",".join("%d" % b6[0x884C - 0x8000 + i] for i in range(8)))
    L.append("pot_places:                     | $83C7: World 1's eight pots, y in the high nibble (+9), x in the low (*16 + 5)")
    L.append("        .byte " + ",".join("%d" % b6[0x83C7 - 0x8000 + i] for i in range(8)))
    L.append("pot_content:                    | the picture of each content (0-3 hearts, 4 the god, 5-7 a hammer, 8 bottle, 9 feather, 10 barrel, 11 card)")
    L.append("        .byte " + ",".join("%d" % c for c in content_pic))
    L.append("        .even")
    words(L, "pot_gfx", pics, "the pot, its three puffs, the contents (16 x 16)")
    # the chambers' text ($95D4): 13 scripts from the pointers at $9702, as the game's bytes
    L.append("text_scripts:                   | bank 6 $9702: offsets of the 13 scripts from here")
    tx, offs = [], []
    for i in range(13):
        p = b6[0x9702 - 0x8000 + 2 * i] | b6[0x9703 - 0x8000 + 2 * i] << 8
        offs.append(26 + len(tx))
        while True:
            c = b6[p - 0x8000]
            tx.append(c)
            p += 1
            if c == 0xFF:
                break
    L.append("        .word " + ",".join("%d" % o for o in offs))
    for i in range(0, len(tx), 24):
        L.append("        .byte " + ",".join("0x%02X" % c for c in tx[i:i + 24]))
    L.append("        .even")
    # the shops ($25 the shop, $26 the black market): items, prices, places, haggling (fixed bank $EFC5-$EFF2)
    fx = lambda a: w1.prg[7 * 0x4000 + a - 0xC000]
    for lab, a, n, com in (("shop_items", 0xEFC5, 15, "$EFC5: three items per kind of shop (0-4)"),
                           ("bm_items", 0xEFD4, 6, "$EFD4: the black market's per weapon: not owned, owned"),
                           ("shop_prices_t", 0xEFDA, 18, "$EFDA: three prices per item 5-10 (tens, two digits)"),
                           ("bm_prices", 0xEFEC, 6, "$EFEC: the black market's per weapon: not owned, owned"),
                           ("haggle_table", 0xEFF2, 20, "$EFF2: by world ($8FF0: 0, 5, 10, 15) + strength (0-4)")):
        L.append("%s:%s| %s" % (lab, " " * max(1, 32 - len(lab) - 1), com))
        L.append("        .byte " + ",".join("0x%02X" % fx(a + i) for i in range(n)))
    L.append("item_places:                    | $89CC: y, flags, target, x of the three items and the god's gift")
    L.append("        .byte " + ",".join("0x%02X" % b6[0x89CC - 0x8000 + i] for i in range(16)))
    L.append("        .even")
    # their pictures (16 x 16): the three keepers (shop: pose 2, black market: $9C, the god: 3, from $C667 as
    # seen in the NES's sprites), then items 0-10 ($8D20 poses through $C4CD: the left column of 8; the barrel
    # and the second weapon through $C667)
    shop = [[(0x5B, 0, 0, 0), (0x5B, 0x40, 8, 0), (0x5C, 0, 0, 8), (0x5C, 0x40, 8, 8)],
            [(0x0E, 0, 0, 0), (0x0E, 0x40, 8, 0), (0x5C, 0, 0, 8), (0x5C, 0x40, 8, 8)],
            [(0x0E, 0, 0, 0), (0x0E, 0x40, 8, 0), (0x1E, 0, 0, 8), (0x1E, 0x40, 8, 8)]]
    shop_q = [0, 0, 0]
    item_pose = {0x33: (0x95, 0x96, 0x41), 0x34: (0x9B, 0x9C, 0x01), 0x35: (0x3F, 0x4F, 0x41), 0x36: (0x48, 0x58, 0x01),
                 0x37: (0x49, 0x59, 0x41), 0x38: (0xAA, 0xAB, 0x01), 0x39: (0x34, 0x55, 0x41), 0x60: (0x9F, 0xAF, 0x00),
                 0x61: (0x8E, 0x8F, 0x40)}
    for c in range(11):
        pose = b6[0x8D20 - 0x8000 + c]
        if pose == 0x96:                        # the barrel
            shop.append([(0x50, 0, 0, 0), (0x50, 0x40, 8, 0), (0x51, 0, 0, 8), (0x51, 0x40, 8, 8)])
            shop_q.append(0)
        elif pose == 0x97:                      # the second weapon
            shop.append([(0x3E, 0, 0, 0), (0x3E, 0x80, 0, 8)])
            shop_q.append(0)
        else:
            t, b, a = item_pose[pose]
            shop.append([(t, a & 0xC0, 0, 0), (b, a & 0xC0, 0, 8)])
            shop_q.append(a & 3)
    L.append("shop_dy:                        | the line each picture starts at, from y: $C667 y - 7, $C4CD y - 8")
    L.append("        .byte " + ",".join("7" if i < 3 or b6[0x8D20 - 0x8000 + i - 3] in (0x96, 0x97) else "8"
                                         for i in range(14)))
    L.append("        .even")
    words(L, "shop_gfx", [compose(w1, parts, 16, rsp(q), base) for parts, q in zip(shop, shop_q)],
          "the keepers of the shop, the black market and the god; items 0-10")
    L.append("door_rooms:                     | the room behind doors $20-$27")
    L.append("        .byte " + ",".join("%d" % r for r in door_room))
    L.append("        .even")
    L.append("room_table:                     | per room, offsets from here: palette, blocks, map, collision")
    L.append("        .long " + ", ".join("r%d_pal-room_table, r%d_mt-room_table, r%d_gfx-room_table, r%d_coll-room_table"
                                         % (k, k, k, k) for k in range(len(rooms))))
    def room_out(W, RP, k, ptr, pre, col0=None, raw=None):
        pal = Palette()
        pal.nes = list(base.nes)
        pal.mapped = {}
        pal.cap = 16
        mt, attr = W.screen(ptr)
        blocks, gfx, gmap = {}, [], []
        for y in range(15):
            for x in range(16):
                a = attr[(y // 2) * 8 + x // 2]
                sub = (a >> (2 * (((y & 1) << 1) | (x & 1)))) & 3
                key = (mt[y * 16 + x], sub)
                if key not in blocks:
                    blocks[key] = len(gfx)
                    gfx.append(block_gfx(W, key[0], RP, sub, pal))
                gmap.append(blocks[key])
        st_pal = [st_colour(c) for c in pal.nes] + [0] * (16 - len(pal.nes))
        if col0 is not None:                    # (World 2: the NES's background colour is not black; the
            st_pal[0] = st_colour(col0)         # room shows it as ST colour 0, border and margins too)
        if raw is not None:                     # (a pack's bytes instead: palette, blocks, map, map numbers)
            offs = [len(raw)]
            for c in st_pal:
                raw += c.to_bytes(2, "big")
            offs.append(len(raw))
            for lines in gfx:
                for planes in lines:
                    for q in planes:
                        raw += q.to_bytes(2, "big")
            offs.append(len(raw))
            raw += bytes(gmap)
            offs.append(len(raw))
            raw += bytes([0x54] * 16) + bytes(mt[:240])
            report.append(pre + " room %d ($%04X): %d blocks, %d colours, near: %s" % (
                k, ptr, len(gfx), len(pal.nes),
                " ".join("%02X->%02X" % kv for kv in sorted(pal.mapped.items())) or "none"))
            return offs
        L.append("%s%d_pal:" % (pre, k))
        L.append("        .word " + ",".join("0x%03X" % c for c in st_pal))
        L.append("%s%d_mt:" % (pre, k))
        for lines in gfx:
            for planes in lines:
                L.append("        .word " + ",".join("0x%04X" % q for q in planes))
        L.append("%s%d_gfx:                        | 15 rows of 16 blocks" % (pre, k))
        for y in range(15):
            L.append("        .byte " + ",".join("%d" % b for b in gmap[y * 16:y * 16 + 16]))
        L.append("%s%d_coll:                       | a solid row above, then the room's 15 rows of map numbers" % (pre, k))
        L.append("        .byte " + ",".join(["0x54"] * 16))
        for y in range(15):
            L.append("        .byte " + ",".join("0x%02X" % b for b in mt[y * 16:y * 16 + 16]))
        L.append("        .even")
        report.append(pre + " room %d ($%04X): %d blocks, %d colours, near: %s" % (
            k, ptr, len(gfx), len(pal.nes),
            " ".join("%02X->%02X" % kv for kv in sorted(pal.mapped.items())) or "none"))

    for k, ptr in enumerate(rooms):
        room_out(w1, room_pal_nes, k, ptr, "r")
    # World 2's rooms: the pairs at $BB0A (the same $8208), in 2-1's colours ($BE36); the last is the score
    # corridor's screen (the first of every pair)
    w2 = World2(args.rom)
    w2pal = w2.palette(0)
    w2rooms, w2door = [], []
    for d in range(8):
        ptr = w2.b(0xBB0A + 2 * (pairs[d] + 1)) | w2.b(0xBB0B + 2 * (pairs[d] + 1)) << 8
        if ptr not in w2rooms:
            w2rooms.append(ptr)
        w2door.append(w2rooms.index(ptr))
    w2rooms.append(w2.b(0xBB0A) | w2.b(0xBB0B) << 8)
    L.append("W2_CORR = %d                    | the corridor's place among World 2's rooms" % (len(w2rooms) - 1))
    L.append("w2_door_rooms:                  | World 2: the room behind doors $20-$27")
    L.append("        .byte " + ",".join("%d" % r for r in w2door))
    L.append("        .even")
    # World 2's rooms are a pack of their own (8), unpacked behind a scroll buffer's window when a door or
    # the corridor needs them: 16 bytes a room as room_table's (from the pack's start), then the rooms
    w2raw, w2offs = bytearray(), []
    for k, ptr in enumerate(w2rooms):
        w2offs.append(room_out(w2, w2pal, k, ptr, "w2r", w2pal[0], w2raw))
    head = b"".join((o + 16 * len(w2rooms)).to_bytes(4, "big") for offs in w2offs for o in offs)
    w2raw = head + bytes(w2raw)
    w2pk = lzpack.pack(w2raw)
    assert lzpack.unpack(w2pk) == w2raw
    add_pack(8, "ROOMS2.DAT", w2pk)
    report.append("World 2's rooms: %d bytes packed to %d" % (len(w2raw), len(w2pk)))
    # World 3's rooms: the same pairs in its list ($7731, as World 1's $7BF6) and its chambers' colours ($78CC);
    # the last is its corridor's screen (the first of every pair). A pack as World 2's (16).
    w3r = World3(args.rom)
    w3rpal = [w3r.b(w3r.A(0x7DA7) + i) for i in range(32)]
    w3rooms, w3door = [], []
    for d in range(8):
        ptr = w3r.w(w3r.A(0x7BF6) + 2 * (pairs[d] + 1))
        if ptr not in w3rooms:
            w3rooms.append(ptr)
        w3door.append(w3rooms.index(ptr))
    w3rooms.append(w3r.w(w3r.A(0x7BF6)))
    L.append("W3_CORR = %d                    | the corridor's place among World 3's rooms" % (len(w3rooms) - 1))
    L.append("w3_door_rooms:                  | World 3: the room behind doors $20-$27")
    L.append("        .byte " + ",".join("%d" % r for r in w3door))
    L.append("        .even")
    w3raw, w3offs = bytearray(), []
    for k, ptr in enumerate(w3rooms):
        w3offs.append(room_out(w3r, w3rpal, k, ptr, "w3r", w3rpal[0] if w3rpal[0] & 0x3F != 0x0F else None, w3raw))
    head = b"".join((o + 16 * len(w3rooms)).to_bytes(4, "big") for offs in w3offs for o in offs)
    w3raw = head + bytes(w3raw)
    w3pk = lzpack.pack(w3raw)
    add_pack(16, "ROOMS3.DAT", w3pk)
    report.append("World 3's rooms: %d bytes packed to %d" % (len(w3raw), len(w3pk)))

    stage_buf = max([stage_buf, title_screen(args.rom, PL, font), ending_data(args.rom, PL)] +
                    [fortress_data(args.rom, PL, base, k) for k in range(3)])
    wsize = 0
    done = set()
    for n, ws in enumerate(WSETS):              # the worlds' pictures: packs 10, 11, 15, unpacked to wpics
        raw, at = bytearray(), stage_buf
        for lab, pics in ws:
            if lab not in done:
                L.append("%s = stage_buf+%d" % (lab, at + len(raw)))
                done.add(lab)
            for lines in pics:
                for ln in lines:
                    for v in ln:
                        raw += bytes([v >> 8, v & 255])
        wsize = max(wsize, len(raw))
        add_pack((10, 11, 15)[n], "PICS%d.DAT" % (n + 1), lzpack.pack(bytes(raw)))
        report.append("World %d's pictures: %d bytes packed to %d" % (n + 1, len(raw), len(PACKS[(10, 11, 15)[n]][1])))
    skysp = sky.palette(0)[16:32]
    # the sky's own row of JMPs and tables (bank 3 $9C30, not World 3's at $8000): $A1DB's poses
    # $40-$43/$90-$93, $46 ($38), $C667's 2 ($20) and $14/$15 ($50)
    sky_pose_ids = (0x40, 0x41, 0x42, 0x43, 0x90, 0x91, 0x92, 0x93, 0x82, 0x94, 0x95, 0x46)
    sky_sprites = w2_run_poses(args.rom, list(sky_pose_ids), bank=3, row=0x1C30)
    sky_pose_pics = []
    for index, pose in enumerate(sky_pose_ids):
        sprites = sky_sprites[pose]
        parts = [(t, attr & 0xC0, dx + 4, dy + 17) for dy, t, attr, dx in sprites]
        colour = 4 * (sprites[0][2] & 3)
        sky_pose_pics.append(compose(sky, parts, 24, skysp[colour:colour + 4], sky_base))
        W2L.append("SKY_PIC_%02X = %d" % (pose, index))
    # the walkers ($A96C): two tiles at x-4 and x+4 from $A9C6[y]/$A9C7[y], palette 2; facing right
    # as they are, else mirrored with the tiles swapped. Picture SKY_WALK + y (y even) + facing.
    walk = (0xD0, 0xD1, 0xD0, 0xD1, 0xD8, 0xD9, 0xD8, 0xD9, 0xD2, 0xD3, 0xD2, 0xD3,
            0xDA, 0xDB, 0xDA, 0xDB, 0xD4, 0xD5, 0xD6, 0xD7, 0xD4, 0xD5, 0xD6, 0xD7, 0xD4)
    W2L.append("SKY_WALK = %d" % len(sky_pose_pics))
    for y in range(0, 24, 2):
        a, b = walk[y], walk[y + 1]
        sky_pose_pics.append(compose(sky, [(a, 0, 0, 17), (b, 0, 8, 17)], 24, skysp[8:12], sky_base))
        sky_pose_pics.append(compose(sky, [(b, 0x40, 0, 17), (a, 0x40, 8, 17)], 24, skysp[8:12], sky_base))
    sky_pose_pics.append(compose(sky, [(0xA9, 0, 4, 17)], 24, skysp[4:8], sky_base))
    W2L.append("SKY_PIC_SHOT = %d" % (len(sky_pose_pics) - 1))
    sky_raw = bytearray()
    for pic in sky_pose_pics:
        for line in pic:
            for value in line:
                sky_raw += bytes((value >> 8, value & 255))
    W2L.append("sky_enemy_gfx = stage_buf+%d" % stage_buf)
    wsize = max(wsize, len(sky_raw))
    sky_packed = lzpack.pack(bytes(sky_raw))
    add_pack(21, "SKYPICS.DAT", sky_packed)
    report.append("sky enemies' pictures: %d bytes packed to %d" % (len(sky_raw), len(sky_packed)))
    L.append("wpics = stage_buf+%d              | the world's own pictures (pics_load)" % stage_buf)
    sound_data(args.rom, PL)
    if entry_size > stage_buf:
        raise SystemExit("the entry screen does not fit stage_buf")
    L.append("stage_buf:                      | the stage being played, unpacked (at the title: the title)")
    L.append("        .space  %d" % (stage_buf + wsize))
    L.append("        .even")
    L += PL
    L += W2L
    packs_out(L, os.path.join(args.outdir, "..", "data"))
    # draw_sprite leaves plane 3 of a sprite out (only clears it under the mask): sprites must use ST colours 0-7
    for lab in ("pit_frames", "spr8_gfx", "arrow_gfx", "pot_gfx", "shop_gfx", "flame_gfx", "crystal_gfx", "pause_gfx"):
        i = L.index(lab + ":") + 1 if (lab + ":") in L else None
        words_ = []
        while i is not None and i < len(L) and L[i].strip().startswith(".word"):
            words_ += [int(v, 0) for v in L[i].strip().split(None, 1)[1].split(",")]
            i += 1
        if any(words_[k] for k in range(4, len(words_), 5)):
            raise SystemExit("%s: a sprite uses a colour above 7 (plane 3)" % lab)
    open(os.path.join(args.outdir, "w1.s"), "w").write("\n".join(L) + "\n")
    print("w1.s: sprites in colours %s (near: %s)" % (" ".join("%02X" % c for c in base.nes),
          " ".join("%02X->%02X" % kv for kv in sorted(base.mapped.items())) or "none"), file=sys.stderr)
    for r in report:
        print("w1.s: " + r, file=sys.stderr)


if __name__ == "__main__":
    main()
