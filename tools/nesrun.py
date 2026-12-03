#!/usr/bin/env python3
"""Small headless NES runner for Kid Icarus (MMC1, CHR RAM, NTSC), used to study the game.

It is not a full emulator: the 6502 is py65, the PPU only keeps VRAM, palette,
OAM and the scroll/control registers, there is no sound. It is enough to
  * record which PRG bytes run as code and which are read as data (a code/data
    log, CDL) so tools/disasm.py can tell them apart,
  * render the screen to PNG so we can see where the game is,
  * dump RAM so we can learn the game's variables.

Usage:
  tools/nesrun.py ext/KidIcarus.nes --frames 600 --input script.txt --cdl build/icarus.cdl --shot build/f.png

The input script has one line per step: `<frames> <buttons>`, buttons from
A B SELECT START UP DOWN LEFT RIGHT joined with '+', or '-' for none.
"""
import argparse
import os
import random
import sys

BTN = {"A": 0x01, "B": 0x02, "SELECT": 0x04, "START": 0x08,
       "UP": 0x10, "DOWN": 0x20, "LEFT": 0x40, "RIGHT": 0x80}

# CDL flags per PRG byte
CDL_CODE = 1      # first byte of an executed instruction
CDL_OPER = 2      # operand byte of an executed instruction
CDL_DATA = 4      # read as data
CDL_IND = 8       # read as data through an indexed/indirect mode (a table)

FRAME_CYCLES = 29781  # CPU cycles per NTSC frame (1.789773 MHz / 60.0988)
VBLANK_CYCLES = 2273  # 20 vblank lines of 113.67 cycles


class Rom:
    def __init__(self, path):
        d = open(path, "rb").read()
        if d[:4] != b"NES\x1a":
            raise SystemExit("not an iNES file")
        self.prg_banks = d[4]
        self.chr_banks = d[5]
        self.mapper = (d[6] >> 4) | (d[7] & 0xF0)
        off = 16 + (512 if d[6] & 4 else 0)
        self.prg = d[off:off + 16384 * self.prg_banks]
        self.chr = d[off + 16384 * self.prg_banks:off + 16384 * self.prg_banks + 8192 * self.chr_banks]
        self.chr_ram = self.chr_banks == 0


class Nes:
    def __init__(self, rom):
        from py65.devices.mpu6502 import MPU

        self.rom = rom
        self.ram = bytearray(0x800)
        self.wram = bytearray(0x2000)
        self.vram = bytearray(0x800)       # two nametables
        self.pal = bytearray(32)
        self.oam = bytearray(256)
        self.cdl = bytearray(len(rom.prg))
        # MMC1: five serial writes to $8000-$FFFF load a register picked by the address of the
        # last write: $8000 control (mirroring, PRG and CHR modes), $A000 CHR 0, $C000 CHR 1,
        # $E000 PRG bank. A write with bit 7 set resets the shift and sets PRG mode 3.
        self.ctrl = 0x0C          # power on: PRG mode 3 (last bank fixed at $C000)
        self.chr0 = self.chr1 = 0
        self.prgreg = 0
        self.shift = 0
        self.nshift = 0
        self.chrram = bytearray(0x2000) if rom.chr_ram else None
        self.mmc1_log = None
        # PPU
        self.ppuctrl = 0
        self.ppumask = 0
        self.vaddr = 0
        self.latch = 0
        self.scroll = [0, 0]
        self.readbuf = 0
        self.vblank = False
        self.s0 = 0
        self.oamaddr = 0
        # pad
        self.pad = 0
        self.padshift = 0
        self.strobe = 0
        self.reads = []
        self.cpu = MPU(memory=self)
        self.instr_len = _instr_len()
        self.writes_log = None

    def __setstate__(self, state):
        self.__dict__.update(state)
        if "instr_len" not in state:
            self.instr_len = _instr_len()

    # ---- mapping -------------------------------------------------------
    def prg_offset(self, addr):
        nb = len(self.rom.prg) // 0x4000
        mode = (self.ctrl >> 2) & 3
        b = self.prgreg & 0x0F
        if mode < 2:                      # 32 KB
            bank = (b & 0x0E) | (1 if addr >= 0xC000 else 0)
        elif mode == 2:                   # first bank fixed at $8000, $C000 switched
            bank = 0 if addr < 0xC000 else b
        else:                             # $8000 switched, last bank fixed at $C000
            bank = b if addr < 0xC000 else nb - 1
        return (bank % nb) * 0x4000 + (addr & 0x3FFF)

    def bank_of(self, addr):
        return self.prg_offset(addr) >> 14

    def chr_offset(self, a):
        size = len(self.chrram) if self.chrram is not None else len(self.rom.chr)
        if self.ctrl & 0x10:              # two 4 KB banks
            b = self.chr0 if a < 0x1000 else self.chr1
            return (b * 0x1000 + (a & 0xFFF)) % size
        return ((self.chr0 & 0x1E) * 0x1000 + (a & 0x1FFF)) % size

    def chr_fetch(self, a):
        if self.chrram is not None:
            return self.chrram[self.chr_offset(a)]
        return self.rom.chr[self.chr_offset(a)]

    def mirror(self, a):
        a &= 0xFFF
        m = self.ctrl & 3
        if m == 0:
            return a & 0x3FF               # one screen, low
        if m == 1:
            return 0x400 | (a & 0x3FF)     # one screen, high
        if m == 3:                         # horizontal
            return ((a >> 1) & 0x400) | (a & 0x3FF)
        return a & 0x7FF                   # vertical

    # ---- memory interface for py65 -------------------------------------
    def __getitem__(self, addr):
        if isinstance(addr, slice):
            return [self[a] for a in range(*addr.indices(0x10000))]
        if addr < 0x2000:
            return self.ram[addr & 0x7FF]
        if addr >= 0x8000:
            o = self.prg_offset(addr)
            self.reads.append(o)
            return self.rom.prg[o]
        if addr < 0x4000:
            r = addr & 7
            if r == 2:
                v = (0x80 if self.vblank else 0) | self.s0
                self.vblank = False
                self.s0 ^= 0x40      # sprite 0 hit flips so polling loops end
                self.latch = 0
                return v
            if r == 7:
                a = self.vaddr & 0x3FFF
                if a >= 0x3F00:
                    v = self.pal[a & 0x1F]
                else:
                    v = self.readbuf
                    self.readbuf = self.vread(a)
                self.vaddr += 32 if self.ppuctrl & 4 else 1
                return v
            if r == 4:
                return self.oam[self.oamaddr]
            return 0
        if addr == 0x4016:
            v = (self.padshift & 1) | 0x40
            self.padshift = (self.padshift >> 1) | 0x80
            return v
        if addr == 0x4017:
            return 0x40
        if 0x6000 <= addr < 0x8000:
            return self.wram[addr - 0x6000]
        return 0

    def __setitem__(self, addr, v):
        v &= 0xFF
        if addr < 0x2000:
            self.ram[addr & 0x7FF] = v
            return
        if addr >= 0x8000:
            self.mmc1(addr, v)
            return
        if addr < 0x4000:
            r = addr & 7
            if r == 0:
                self.ppuctrl = v
            elif r == 1:
                self.ppumask = v
            elif r == 3:
                self.oamaddr = v
            elif r == 4:
                self.oam[self.oamaddr] = v
                self.oamaddr = (self.oamaddr + 1) & 0xFF
            elif r == 5:
                self.scroll[self.latch] = v
                self.latch ^= 1
            elif r == 6:
                if self.latch == 0:
                    self.vaddr = (self.vaddr & 0xFF) | ((v & 0x3F) << 8)
                else:
                    self.vaddr = (self.vaddr & 0xFF00) | v
                self.latch ^= 1
            elif r == 7:
                self.vwrite(self.vaddr & 0x3FFF, v)
                self.vaddr += 32 if self.ppuctrl & 4 else 1
            return
        if 0x4000 <= addr <= 0x4017 and addr not in (0x4014, 0x4016):
            log = getattr(self, "apu_log", None)        # the sound registers, for tools/sound_nes.py
            if log is not None:
                log.append((addr, v))
            return
        if addr == 0x4014:
            base = v << 8
            for i in range(256):
                self.oam[(self.oamaddr + i) & 0xFF] = self[base + i]
            self.cpu.processorCycles += 513
            return
        if addr == 0x4016:
            if self.strobe and not (v & 1):
                self.padshift = self.pad
            self.strobe = v & 1
            if self.strobe:
                self.padshift = self.pad
            return
        if 0x6000 <= addr < 0x8000:
            self.wram[addr - 0x6000] = v

    def vread(self, a):
        if a < 0x2000:
            return self.chr_fetch(a)
        if a < 0x3F00:
            return self.vram[self.mirror(a)]
        return self.pal[a & 0x1F]

    def vwrite(self, a, v):
        if a < 0x2000:
            if self.chrram is not None:
                self.chrram[self.chr_offset(a)] = v
            return
        if a < 0x3F00:
            self.vram[self.mirror(a)] = v
            return
        i = a & 0x1F
        if i & 3 == 0:
            self.pal[i & 0x0F] = v
            self.pal[(i & 0x0F) | 0x10] = v
        else:
            self.pal[i] = v

    def mmc1(self, addr, v):
        if v & 0x80:
            self.shift = self.nshift = 0
            self.ctrl |= 0x0C
            return
        self.shift |= (v & 1) << self.nshift
        self.nshift += 1
        if self.nshift < 5:
            return
        r = (addr >> 13) & 3
        val = self.shift
        self.shift = self.nshift = 0
        if r == 0:
            self.ctrl = val
        elif r == 1:
            self.chr0 = val
        elif r == 2:
            self.chr1 = val
        else:
            self.prgreg = val
        if self.mmc1_log is not None:
            self.mmc1_log.append((r, val, self.cpu.pc))

    # ---- running -------------------------------------------------------
    def reset(self):
        self.cpu.pc = self.cpu.WordAt(0xFFFC)
        self.cpu.sp = 0xFD
        self.cpu.p |= self.cpu.INTERRUPT

    def nmi(self):
        c = self.cpu
        c.stPushWord(c.pc)
        c.stPush((c.p & ~c.BREAK) | c.UNUSED)
        c.p |= c.INTERRUPT
        self.reads = []
        c.pc = c.WordAt(0xFFFA)
        self.nmi_sp = c.sp                      # the NMI's RTI is the one run with this stack pointer

    def finish_nmi(self, limit=100000):
        """Run on until the frame's NMI handler (the game's logic) has returned: a frame can end in the middle
        of it when the game has much to do, and RAM is only a whole frame's state after it."""
        c = self.cpu
        sp = getattr(self, "nmi_sp", None)
        for _ in range(limit):
            if sp is None or c.sp > sp:
                return
            if self[c.pc] == 0x40 and c.sp == sp:                # RTI
                self.step()
                self.nmi_sp = None
                return
            self.step()

    def step(self):
        c = self.cpu
        pc = c.pc
        hooks = getattr(self, "hooks", None)            # {pc: function(nes)} run before that instruction
        if hooks and pc in hooks:
            hooks[pc](self)
        if pc >= 0x8000:
            o = self.prg_offset(pc)
        else:
            o = -1
        self.reads = []
        c.step()
        if o >= 0:
            self.cdl[o] |= CDL_CODE
            n = self.instr_len[self.rom.prg[o]]
            for i in range(1, n):
                if o + i < len(self.cdl):
                    self.cdl[o + i] |= CDL_OPER
            skip = set(range(o, o + n))
        else:
            skip = ()
        for r in self.reads:
            if r not in skip:
                self.cdl[r] |= CDL_DATA

    def frame(self):
        c = self.cpu
        target = c.processorCycles + FRAME_CYCLES
        vb_at = c.processorCycles + FRAME_CYCLES - VBLANK_CYCLES
        nmi_done = False
        while c.processorCycles < target:
            if not nmi_done and c.processorCycles >= vb_at:
                nmi_done = True
                self.vblank = True
                if self.ppuctrl & 0x80:
                    self.nmi()
            self.step()

    # ---- rendering -----------------------------------------------------
    def render(self, path):
        """Draw the frame from the PPU state at the end of the frame (no mid-frame splits)."""
        from PIL import Image
        img = Image.new("RGB", (256, 240))
        px = img.load()
        for y, line in enumerate(self.render_idx()):
            for X in range(256):
                px[X, y] = NES_RGB[self.pal[line[X]] & 0x3F]
        img.save(path)

    def render_idx(self):
        """The frame as 240 lines of 256 palette entries (0-31; 0 where nothing is drawn)."""
        out = []
        bgbase = 0x1000 if self.ppuctrl & 0x10 else 0
        nt = (self.ppuctrl & 3)
        sx = self.scroll[0] + (nt & 1) * 256
        sy = self.scroll[1] + (nt >> 1) * 240
        tall = self.ppuctrl & 0x20
        spbase = 0x1000 if self.ppuctrl & 8 else 0
        h = 16 if tall else 8
        show_bg = self.ppumask & 0x08
        show_sp = self.ppumask & 0x10
        for y in range(240):
            gy = (y + sy) % 480
            ly = gy % 240
            line = [0] * 256
            opaque = [False] * 256
            if show_bg:
                x0 = sx % 8
                for col in range(33):
                    gx = (sx - x0 + col * 8) % 512
                    ntb = 0x2000 + (gx // 256) * 0x400 + (gy // 240) * 0x800
                    lx = gx % 256
                    tile = self.vram[self.mirror(ntb + (ly // 8) * 32 + lx // 8)]
                    attr = self.vram[self.mirror(ntb + 0x3C0 + (ly // 32) * 8 + lx // 32)]
                    sh = ((ly // 16) & 1) * 4 + ((lx // 16) & 1) * 2
                    pi = (attr >> sh) & 3
                    a = bgbase + tile * 16 + (ly & 7)
                    lo = self.chr_fetch(a)
                    hi = self.chr_fetch(a + 8)
                    for b in range(8):
                        X = col * 8 + b - x0
                        if 0 <= X < 256:
                            ci = ((lo >> (7 - b)) & 1) | (((hi >> (7 - b)) & 1) << 1)
                            if ci:
                                line[X] = pi * 4 + ci
                                opaque[X] = True
            if show_sp:
                drawn = [False] * 256
                for i in range(64):
                    sy0, t, at, sx0 = self.oam[i * 4:i * 4 + 4]
                    ry = y - (sy0 + 1)
                    if sy0 >= 0xEF or not 0 <= ry < h:
                        continue
                    if at & 0x80:
                        ry = h - 1 - ry
                    if tall:
                        base = (t & 1) * 0x1000 + (t & 0xFE) * 16 + (16 if ry >= 8 else 0)
                    else:
                        base = spbase + t * 16
                    a = base + (ry & 7)
                    lo = self.chr_fetch(a)
                    hi = self.chr_fetch(a + 8)
                    for xx in range(8):
                        X = sx0 + xx
                        if X >= 256 or drawn[X]:
                            continue
                        b = xx if at & 0x40 else 7 - xx
                        ci = ((lo >> b) & 1) | (((hi >> b) & 1) << 1)
                        if ci:
                            drawn[X] = True
                            if not (at & 0x20 and opaque[X]):
                                line[X] = 0x10 + (at & 3) * 4 + ci
            out.append(line)
        return out


def _instr_len():
    from py65.disassembler import Disassembler
    from py65.devices.mpu6502 import MPU as M
    m = M()
    d = Disassembler(m)
    t = []
    for op in range(256):
        m.memory[0:3] = [op, 0, 0]
        n, _ = d.instruction_at(0)
        t.append(n)
    return t


NES_RGB = [
    (84, 84, 84), (0, 30, 116), (8, 16, 144), (48, 0, 136), (68, 0, 100), (92, 0, 48), (84, 4, 0), (60, 24, 0),
    (32, 42, 0), (8, 58, 0), (0, 64, 0), (0, 60, 0), (0, 50, 60), (0, 0, 0), (0, 0, 0), (0, 0, 0),
    (152, 150, 152), (8, 76, 196), (48, 50, 236), (92, 30, 228), (136, 20, 176), (160, 20, 100), (152, 34, 32), (120, 60, 0),
    (84, 90, 0), (40, 114, 0), (8, 124, 0), (0, 118, 40), (0, 102, 120), (0, 0, 0), (0, 0, 0), (0, 0, 0),
    (236, 238, 236), (76, 154, 236), (120, 124, 236), (176, 98, 236), (228, 84, 236), (236, 88, 180), (236, 106, 100), (212, 136, 32),
    (160, 170, 0), (116, 196, 0), (76, 208, 32), (56, 204, 108), (56, 180, 204), (60, 60, 60), (0, 0, 0), (0, 0, 0),
    (236, 238, 236), (168, 204, 236), (188, 188, 236), (212, 178, 236), (236, 174, 236), (236, 174, 212), (236, 180, 176), (228, 196, 144),
    (204, 210, 120), (180, 222, 120), (168, 226, 144), (152, 226, 180), (160, 214, 228), (160, 162, 160), (0, 0, 0), (0, 0, 0),
]


def parse_buttons(s):
    if s == "-":
        return 0
    v = 0
    for b in s.upper().split("+"):
        v |= BTN[b]
    return v


def load_script(path):
    steps = []
    for line in open(path):
        line = line.split("#")[0].strip()
        if not line:
            continue
        parts = line.split()
        if parts[0] == "shot":
            steps.append(("shot", parts[1]))
        elif parts[0] == "poke":
            steps.append(("poke", int(parts[1], 16), int(parts[2], 16)))
        elif parts[0] == "fuzz":
            steps.append(("fuzz", int(parts[1]), int(parts[2]) if len(parts) > 2 else 1))
        else:
            steps.append(("hold", int(parts[0]), parse_buttons(parts[1] if len(parts) > 1 else "-")))
    return steps


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("rom")
    ap.add_argument("--input", help="input script")
    ap.add_argument("--frames", type=int, default=0, help="extra frames with no input")
    ap.add_argument("--cdl", help="code/data log to merge into (created if missing)")
    ap.add_argument("--shot", help="PNG of the last frame")
    ap.add_argument("--shot-dir", default="build/shots")
    ap.add_argument("--ram", help="write the 2 KB RAM here at the end")
    ap.add_argument("--wram", help="write the 8 KB WRAM ($6000-$7FFF) here at the end")
    ap.add_argument("--load", help="start from a saved state (pickle) instead of power-on")
    ap.add_argument("--save", help="save the state here at the end")
    args = ap.parse_args()

    if args.load:
        import pickle
        nes = pickle.load(open(args.load, "rb"))
    else:
        nes = Nes(Rom(args.rom))
    if args.cdl and os.path.exists(args.cdl):
        old = open(args.cdl, "rb").read()
        if len(old) == len(nes.cdl):
            nes.cdl[:] = old
    if not args.load:
        nes.reset()
    os.makedirs(args.shot_dir, exist_ok=True)
    fno = 0
    steps = load_script(args.input) if args.input else []
    steps.append(("hold", args.frames, 0))
    for st in steps:
        if st[0] == "shot":
            nes.render(os.path.join(args.shot_dir, st[1]))
        elif st[0] == "poke":          # RAM ($0000-$1FFF) or WRAM ($6000-$7FFF)
            if 0x6000 <= st[1] < 0x8000:
                nes.wram[st[1] - 0x6000] = st[2]
            else:
                nes.ram[st[1] & 0x7FF] = st[2]
        elif st[0] == "fuzz":
            rnd = random.Random(st[2])
            n = st[1]
            while n > 0:
                d = rnd.choice([0, BTN["UP"], BTN["DOWN"], BTN["LEFT"], BTN["RIGHT"]])
                b = rnd.choice([0, 0, 0, BTN["A"], BTN["B"]])
                k = rnd.randint(4, 40)
                nes.pad = d | b
                for _ in range(min(k, n)):
                    nes.frame()
                    fno += 1
                n -= k
        else:
            nes.pad = st[2]
            for _ in range(st[1]):
                nes.frame()
                fno += 1
    print(f"frames {fno}, pc ${nes.cpu.pc:04X}, bank {nes.bank_of(0x8000)}", file=sys.stderr)
    if args.shot:
        os.makedirs(os.path.dirname(args.shot) or ".", exist_ok=True)
        nes.render(args.shot)
    for path in (args.ram, args.wram, args.save):          # (a new checkout has no build/ yet)
        if path:
            os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
    if args.ram:
        open(args.ram, "wb").write(nes.ram)
    if args.wram:
        open(args.wram, "wb").write(nes.wram)
    if args.save:
        import pickle
        pickle.dump(nes, open(args.save, "wb"))
    if args.cdl:
        os.makedirs(os.path.dirname(args.cdl) or ".", exist_ok=True)
        open(args.cdl, "wb").write(nes.cdl)
        code = sum(1 for b in nes.cdl if b & CDL_CODE)
        data = sum(1 for b in nes.cdl if b & CDL_DATA and not b & (CDL_CODE | CDL_OPER))
        print(f"cdl: {code} code starts, {data} data bytes of {len(nes.cdl)}", file=sys.stderr)


if __name__ == "__main__":
    main()
