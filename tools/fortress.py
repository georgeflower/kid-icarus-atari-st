#!/usr/bin/env python3
"""World 1's fortress (area 3, stage 1-4) from your own Kid Icarus ROM: its rooms.

Where the data is (see AGENTS.md):
  * At area setup bank 6 $98D0 copies $0F00 bytes to WRAM $7000 from $B0F9 (fortress 1; $B3ED, $B6C1 the
    others). The fortress code is bank 5, which stays mapped at $8000.
  * $70AF + 2*room: the room's two bytes (room = $46, 8 rooms a row, 64; $40 and over: out). Byte 0: $3B, its
    low six bits the layout (bank 5 $916F); byte 1's low nibble opens the sides ($955F): bit 0 the top, 1 the
    right, 2 the bottom, 3 the left, each a set of metatiles and attribute bits from bank 5 $95C3.
  * $7027 + 2*layout: the layout, a screen as World 1's (one byte, the palette for the whole screen; entries
    of position, chunk, palette; $FD), built by $8DB5 into $0500.
  * $707B + 2*chunk: the chunks (as World 1's), in bank 5.
  * bank 5 $A30E + 4*metatile: the metatiles' tiles.
  * $71BD: the statues (map numbers $6A-$6D, palette 3), put into the room by $960E.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import world1  # noqa: E402

BANK = 0x4000
SIDES = 0x95C3                                  # bank 5: four entries of 16 bytes


class Fortress(world1.World1):
    def __init__(self, rom_path, number=0):
        super().__init__(rom_path)
        b6 = self.prg[6 * BANK:7 * BANK]
        src = (0xB0F9, 0xB3ED, 0xB6C1)[number]
        self.wram = bytearray(0x2000)
        self.wram[0x1000:0x1F00] = b6[src - 0x8000:src - 0x8000 + 0xF00]
        self.b5 = self.prg[5 * BANK:6 * BANK]

    def b(self, a):
        if 0x8000 <= a < 0xC000:
            return self.b5[a - 0x8000]
        if a >= 0xC000:
            return self.prg[7 * BANK + a - 0xC000]
        return self.wram[a - 0x6000]

    def room_bytes(self, room):
        return self.b(0x70AF + 2 * room), self.b(0x70B0 + 2 * room)

    def rooms(self):
        return [r for r in range(64) if any(self.room_bytes(r))]

    def room(self, room):
        """16 x 15 metatile numbers and 8 x 8 attribute bytes of a room, as $916F builds it."""
        b0, b1 = self.room_bytes(room)
        mt, attr = self.layout(b0 & 0x3F)
        for e in range(4):
            y = 16 * e
            if not b1 & self.b(SIDES + y):
                continue
            for k in range(4):
                mt[self.b(SIDES + y + 2 + 2 * k)] = self.b(SIDES + y + 3 + 2 * k)
            for k in range(2):
                x = self.b(SIDES + y + 10 + 3 * k)
                attr[x] = attr[x] & self.b(SIDES + y + 11 + 3 * k) | self.b(SIDES + y + 12 + 3 * k)
        for pos, kind in self.statues(room):            # $960E: the statues, in palette 3 ($9663)
            mt[pos] = 0x6A + kind
            y, x = pos >> 4, pos & 15
            attr[(y // 2) * 8 + x // 2] |= 3 << (2 * (((y & 1) << 1) | (x & 1)))
        return mt, attr

    def statues(self, room):
        """(position, kind 0-3) of the room's statues: $71BD, pairs of (kind << 6 | room, position), $FF ends."""
        out, i = [], 0
        while self.b(0x71BD + i) != 0xFF:
            a, pos = self.b(0x71BD + i), self.b(0x71BE + i)
            if a & 0x3F == room and pos:
                out.append((pos, a >> 6))
            i += 2
        return out

    def layout(self, n):
        ptr = self.w(0x7027 + 2 * n)
        mt = bytearray(240)
        attr = bytearray([(0x00, 0x55, 0xAA, 0xFF)[self.b(ptr) & 3]] * 64)
        i = 1
        while self.b(ptr + i) != 0xFD:
            pos, chunk, pal = self.b(ptr + i), self.b(ptr + i + 1), self.b(ptr + i + 2)
            i += 3
            q = self.w(0x707B + 2 * chunk)
            row = 0
            while True:
                if (pos & 0xF0) + row * 16 >= 0xF0 or self.b(q) == 0xFF:
                    break
                hdr = self.b(q)
                cnt = hdr & 15
                data = [self.b(q + 1 + k) for k in range(cnt)]
                self._attr(attr, pos, row, hdr, pal)
                start = (row * 16 + (hdr >> 4) + pos) & 0xFF
                for k in range(cnt):
                    a = start + k
                    if a < 240:
                        mt[a] = data[k]
                    if (a & 15) >= 15:
                        break
                q += 1 + cnt
                row += 1
        return mt, attr

    def metatile(self, m):
        return [self.b(0xA30E + 4 * m + k) for k in range(4)]


def main():
    f = Fortress(sys.argv[1])
    for r in f.rooms():
        b0, b1 = f.room_bytes(r)
        print("room %02X: layout %d, sides %X" % (r, b0 & 0x3F, b1 & 15))


if __name__ == "__main__":
    main()
