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
import nesrun  # noqa: E402

STAGE = 0                       # 1-1
POSES = list(range(0x20))      # $10-$1F: the same poses while shooting
DUCK = 0x20                     # pose number of the duck picture in pit_frames
ARROWS = [(0x4C, 0x00), (0x3C, 0x40), (0x3C, 0x00)]   # up, right, left ($D748: tile, attributes)
HUD_PAL = 1                     # sprite palette of the hearts counter
HUD_TILES = [0x60 + i for i in range(10)] + [0x27, 0x80]   # digits, the heart, the health box
SPR8 = [(0x8C, 2), (0x8D, 2), (0x8A, 2), (0x8B, 2),        # the walker (Shemum): bottom, top
        (0x4A, 2), (0x5A, 2), (0x4B, 2),                    # an enemy's end ($DEEA)
        (0x27, 1), (0x5F, 1)]                               # the heart it leaves


def st_colour(nes):
    r, g, b = nesrun.NES_RGB[nes & 0x3F]
    return (round(r * 7 / 255) << 8) | (round(g * 7 / 255) << 4) | round(b * 7 / 255)


def run_pose_builder(rom_path):
    """Pit's sprites for each pose: lists of (dy, tile, attr, dx) relative to Pit's (y, x)."""
    nes = nesrun.Nes(nesrun.Rom(rom_path))
    prg = nes.rom.prg
    nes.prgreg = 2                                  # World 1's code bank at $8000
    nes.wram[0x1F00:0x1F5A] = prg[2 * 0x4000:2 * 0x4000 + 0x5A]   # its JMP row and tables at $7F00
    out = {}
    c = nes.cpu
    for pose in POSES + [DUCK]:
        nes.ram[0x720], nes.ram[0x722], nes.ram[0x723] = 0x80, 0, 0x80
        for i in range(0x220, 0x238):
            nes.ram[i] = 0xF8
        if pose == DUCK:
            c.a, c.x, c.y = 0, 0x20, 0
            c.pc = 0xC6C5
        else:
            c.a, c.x, c.y = pose, 0x20, 0
            c.pc = 0xC4CD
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


class Palette:
    def __init__(self):
        self.nes = [0x0F]           # ST colour 0: the black background

    def index(self, nes_colour):
        """The ST colour for a NES colour; once all 16 are taken, the nearest one already there."""
        nes_colour &= 0x3F
        if nes_colour == 0x20:      # the NES's two whites look the same; save a colour
            nes_colour = 0x30
        if nes_colour not in self.nes:
            if len(self.nes) < 16:
                self.nes.append(nes_colour)
            else:
                r, g, b = nesrun.NES_RGB[nes_colour]
                best = min(range(1, 16), key=lambda i: sum((u - v) ** 2 for u, v in
                                                            zip(nesrun.NES_RGB[self.nes[i]], (r, g, b))))
                self.mapped[nes_colour] = self.nes[best]
                return best
        return self.nes.index(nes_colour)

    mapped = {}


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


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("rom")
    ap.add_argument("outdir")
    args = ap.parse_args()
    w1 = World1(args.rom)
    nes_pal = w1.palette(STAGE)
    pal = Palette()

    # background blocks
    rows, pals = w1.stage_map(STAGE)
    blocks = {}
    gfx = []
    stage_gfx = []
    for y, row in enumerate(rows):
        out = []
        for x, m in enumerate(row):
            key = (m, pals[y][x])
            if key not in blocks:
                blocks[key] = len(gfx)
                tiles = w1.metatile(m)
                lines = []
                for ly in range(16):
                    px = []
                    for half in range(2):
                        t = tiles[(ly >> 3) * 2 + half]
                        tp = w1.tile_pixels(t)[ly & 7]
                        px += [pal.index(nes_pal[key[1] * 4 + c]) if c else 0 for c in tp]
                    lines.append(planar16(px)[1])
                gfx.append(lines)
            out.append(blocks[key])
        stage_gfx.append(out)
    if len(gfx) > 256:
        raise SystemExit("more than 256 different blocks: %d" % len(gfx))

    # Pit
    poses = run_pose_builder(args.rom)
    sprite_pal = nes_pal[16:20]
    hud_pal = nes_pal[16 + HUD_PAL * 4:20 + HUD_PAL * 4]
    for c in sprite_pal[1:] + hud_pal[1:] + nes_pal[24:28][1:] + nes_pal[28:32][1:]:   # colours wanted, in order
        pal.index(c)
    frames = []
    for pose in [(pp, pose) for pp in range(4) for pose in POSES + [DUCK]]:
        pose_pal, pose = pose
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
                        img[Y][X] = pal.index(spal[c])
        lines = []
        for Y in range(25):
            px = [c or 0 for c in img[Y]]
            mask, planes = planar16(px, [c is not None for c in img[Y]])
            lines.append([mask] + planes)
        frames.append(lines)

    arrows = []
    for t, a in ARROWS:
        tp = w1.tile_pixels(t, 0)
        lines = []
        for yy in range(8):
            row = tp[7 - yy] if a & 0x80 else tp[yy]
            row = row[::-1] if a & 0x40 else row
            px = [pal.index(sprite_pal[c]) if c else 0 for c in row] + [0] * 8
            mask, planes = planar16(px, [c != 0 for c in row] + [False] * 8)
            lines.append([mask] + planes)
        arrows.append(lines)

    spr8 = []
    for t, sp in SPR8:
        tp = w1.tile_pixels(t, 0)
        p4 = nes_pal[16 + sp * 4:20 + sp * 4]
        lines = []
        for yy in range(8):
            px = [pal.index(p4[c]) if c else 0 for c in tp[yy]] + [0] * 8
            mask, planes = planar16(px, [c != 0 for c in tp[yy]] + [False] * 8)
            lines.append([mask] + planes)
        spr8.append(lines)

    # status display: digits and the heart (8 x 8, left-aligned in 16)
    hud = []
    for t in HUD_TILES:
        tp = w1.tile_pixels(t, 0)
        lines = []
        for yy in range(8):
            px = [pal.index(hud_pal[c]) if c else 0 for c in tp[yy]] + [0] * 8
            mask, planes = planar16(px, [c != 0 for c in tp[yy]] + [False] * 8)
            lines.append([mask] + planes)
        hud.append(lines)

    bar_colour = pal.index(hud_pal[3])
    font_colour = pal.index(0x30)
    font = []                                    # background tiles $00-$2F: 0-9, signs, A-Z ($16-$2F)
    for t in range(0x30):
        tp = w1.tile_pixels(t, 0x1000)
        font.append([sum(0x80 >> x for x in range(8) if tp[y][x]) for y in range(8)])
    if len(pal.nes) > 16:
        raise SystemExit("more than 16 colours: %s" % ["%02X" % c for c in pal.nes])
    st_pal = [st_colour(c) for c in pal.nes] + [0] * (16 - len(pal.nes))

    # start: Pit at (x $22, y $AA); the NES camera's top line, (2 lines above the bottom screen's top,
    # FD = $EE), gives Pit's feet the alignment the landing test wants ((y + FD) & $0C == 8)
    height = len(rows) * 16
    cam0 = height - 240 - 2

    os.makedirs(args.outdir, exist_ok=True)
    L = ["| World 1 data made by tools/make_w1.py from the ROM. Never committed.",
         "        .section .rodata",
         "        .even",
         "        .globl st_palette, mt_gfx, stage_gfx, stage_coll, pit_frames, arrow_gfx, hud_gfx, font_gfx, spr8_gfx",
         "        .globl stage_types, enemy_damage",
         "STAGE_ROWS = %d" % len(rows),
         "STAGE_CAM0 = %d" % cam0,
         "PIT_X0 = 0x22",
         "PIT_Y0 = 0xAA",
         "POSE_DUCK = %d" % DUCK,
         "HUD_HEART = 10",
         "HUD_BOX = 11",
         "POSES_PER_PAL = %d" % (len(POSES) + 1),
         "HUD_BAR_COLOUR = %d" % bar_colour,
         "FONT_COLOUR = %d" % font_colour,
         "st_palette:"]
    L.append("        .word " + ",".join("0x%03X" % c for c in st_pal))
    L.append("mt_gfx:")
    for lines in gfx:
        for planes in lines:
            L.append("        .word " + ",".join("0x%04X" % p for p in planes))
    L.append("spr8_gfx:                       | 8 x 8 sprites (list in tools/make_w1.py): 8 lines of mask, planes")
    for lines in spr8:
        for ln in lines:
            L.append("        .word " + ",".join("0x%04X" % v for v in ln))
    L.append("stage_types:                    | enemy type per screen (from the bottom), $7D3A")
    tp = w1.w(0x7D3A + 2 * STAGE)
    L.append("        .byte " + ",".join("%d" % w1.b(tp + i) for i in range(len(w1.screens(STAGE)) + 4)))
    L.append("enemy_damage:                   | damage by type, $7E40")
    L.append("        .byte " + ",".join("%d" % w1.b(0x7E40 + i) for i in range(16)))
    L.append("        .even")
    L.append("arrow_gfx:                      | up, right, left: 8 lines of mask, plane 0-3")
    for lines in arrows:
        for ln in lines:
            L.append("        .word " + ",".join("0x%04X" % v for v in ln))
    L.append("hud_gfx:                        | 8 lines of mask, plane 0-3")
    for lines in hud:
        for ln in lines:
            L.append("        .word " + ",".join("0x%04X" % v for v in ln))
    L.append("font_gfx:                       | 8 bytes a character, 1 = ink")
    for glyph in font:
        L.append("        .byte " + ",".join("0x%02X" % b for b in glyph))
    L.append("stage_gfx:")
    for row in stage_gfx:
        L.append("        .byte " + ",".join("%d" % b for b in row))
    L.append("stage_coll:")
    for row in rows:
        L.append("        .byte " + ",".join("0x%02X" % b for b in row))
    L.append("        .even")
    L.append("pit_frames:                     | last (it is big): 4 palettes x poses, 25 lines of mask, planes")
    for lines in frames:
        for ln in lines:
            L.append("        .word " + ",".join("0x%04X" % v for v in ln))
    open(os.path.join(args.outdir, "w1.s"), "w").write("\n".join(L) + "\n")
    print("w1.s: %d rows, %d blocks (%d bytes), %d colours %s, cam0 %d; colours shown as near ones: %s"
          % (len(rows), len(gfx), len(gfx) * 128, len(pal.nes), " ".join("%02X" % c for c in pal.nes), cam0,
             " ".join("%02X->%02X" % kv for kv in sorted(pal.mapped.items())) or "none"),
          file=sys.stderr)


if __name__ == "__main__":
    main()
