#!/usr/bin/env python3
"""What the ST makes of the NES's sound registers: the model sound.s follows (and is checked against).

A frame is: the frame counter's write ($4017 = $C0: envelopes, linear counter, lengths and sweeps clocked
once), the engine's register writes, then the frame's other clocks (envelopes three more times, lengths
and sweeps once more); then the YM2149's registers are set from what each channel plays:
  A, B   the two pulse channels (period * 2 MHz / 1.79 MHz; the duty is lost)
  C      the triangle as a square at a fixed level, and the noise mixed in while it sounds
"""
LENGTHS = [10, 254, 20, 2, 40, 4, 80, 6, 160, 8, 60, 10, 14, 12, 26, 14,
           12, 16, 24, 18, 48, 20, 96, 22, 192, 24, 72, 26, 16, 28, 32, 30]
VOL = [0, 7, 9, 10, 11, 12, 12, 13, 13, 14, 14, 14, 14, 15, 15, 15]      # NES level (linear) -> YM (3 dB a step)
NOISE = [1, 1, 1, 2, 4, 7, 9, 11, 14, 18, 27, 31, 31, 31, 31, 31]        # NES noise period -> YM's
TRI_VOL = 11


class Env:
    def __init__(self):
        self.reg = self.len = self.start = self.div = self.decay = 0

    def clock(self):
        if self.start:
            self.start, self.decay, self.div = 0, 15, self.reg & 15
        elif self.div:
            self.div -= 1
        else:
            self.div = self.reg & 15
            if self.decay:
                self.decay -= 1
            elif self.reg & 0x20:
                self.decay = 15

    def level(self):
        return (self.reg & 15) if self.reg & 0x10 else self.decay


class Apu:
    def __init__(self):
        self.p = [Env(), Env()]
        for q in self.p:
            q.sw = q.per = q.sdiv = q.srel = 0
        self.n = Env()
        self.n.mode = 0
        self.t8 = self.tper = self.tlen = self.tlin = self.trel = 0

    def write(self, reg, v):
        reg &= 0x1F
        if reg < 8:
            q = self.p[reg >> 2]
            r = reg & 3
            if r == 0:
                q.reg = v
            elif r == 1:
                q.sw, q.srel = v, 1
            elif r == 2:
                q.per = (q.per & 0x700) | v
            else:
                q.per = (q.per & 0xFF) | (v & 7) << 8
                q.len, q.start = LENGTHS[v >> 3], 1
        elif reg == 8:
            self.t8 = v
        elif reg == 0x0A:
            self.tper = (self.tper & 0x700) | v
        elif reg == 0x0B:
            self.tper = (self.tper & 0xFF) | (v & 7) << 8
            self.tlen, self.trel = LENGTHS[v >> 3], 1
        elif reg == 0x0C:
            self.n.reg = v
        elif reg == 0x0E:
            self.n.mode = v
        elif reg == 0x0F:
            self.n.len, self.n.start = LENGTHS[v >> 3], 1

    def quarter(self):
        for q in self.p + [self.n]:
            q.clock()
        if self.trel:
            self.tlin = self.t8 & 0x7F
        elif self.tlin:
            self.tlin -= 1
        if not self.t8 & 0x80:
            self.trel = 0

    def half(self):
        for i, q in enumerate(self.p):
            if q.len and not q.reg & 0x20:
                q.len -= 1
            sh = q.sw & 7
            if q.sdiv == 0 and q.sw & 0x80 and sh and q.per >= 8:
                d = q.per >> sh
                if q.sw & 8:
                    q.per = max(q.per - d - (1 - i), 0)
                elif q.per + d < 0x800:
                    q.per += d
            if q.sdiv == 0 or q.srel:
                q.sdiv, q.srel = (q.sw >> 4) & 7, 0
            else:
                q.sdiv -= 1
        if self.n.len and not self.n.reg & 0x20:
            self.n.len -= 1
        if self.tlen and not self.t8 & 0x80:
            self.tlen -= 1

    def frame(self, writes):
        self.quarter()
        self.half()
        for reg, v in writes:
            self.write(reg, v)
        self.quarter()
        self.quarter()
        self.half()
        self.quarter()
        return self.ym()

    def ym(self):
        """the YM's registers 0-10 (7: the mixer's low six bits)"""
        out = []
        vols = []
        for q in self.p:
            mute = q.per < 8 or (not q.sw & 8 and q.per + (q.per >> (q.sw & 7)) > 0x7FF)
            vols.append(VOL[q.level()] if q.len and not mute else 0)
            per = min(max(((q.per + 1) * 18308) >> 14, 1), 4095)
            out += [per & 0xFF, per >> 8]
        tri = bool(self.tlen and self.tlin and self.tper >= 2)
        per = min(max(((self.tper + 1) * 18308) >> 13, 1), 4095)
        out += [per & 0xFF, per >> 8]
        nv = VOL[self.n.level()] if self.n.len else 0
        out.append(NOISE[self.n.mode & 15])
        out.append((0 if tri else 4) | 0x18 | (0 if nv else 0x20))
        vols.append(max(TRI_VOL if tri else 0, nv))
        return out + vols


def ym_frames(frames):
    """frames: per frame the engine's writes [(register address, value)] -> per frame the YM's 11 values"""
    a = Apu()
    return [a.frame([(r, v) for r, v in w if r != 0x4017]) for w in frames]
