#!/usr/bin/env python3
"""Kid Icarus passwords as the NES makes and reads them.

The record is the CONTINUE slot's 30 bytes ($600D-$602A): weapon_state, weapon_kind, total_score,
total_skill, hearts, card_debt, have_card, hammers, feathers, bottles, strength, treasures, centurions
($013E-$0156 at the stage's start), containers, health, area, stage, $602A.
encode() is the fixed bank's $C9A0 (pack), $C975 (sum) and $C8C6 (spread into 24 characters of 6 bits);
decode() is bank 1's $ABD0 (gather), $ACB7 (unpack) and $AC36 (check), as the "ENTER SACRED WORDS"
screen uses them. A character's value is its place on that screen's grid (0-9, A-Z, a-z, ?, !).

  tools/password.py encode AREA STAGE [rec=hex...]   a password
  tools/password.py decode WORD                      the record, or "wrong"
"""
import sys

CHARS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz?!"


def pack(rec, rnd=0):
    p = [0] * 18
    for y in range(3):
        a, b = rec[y], rec[3 + y]
        p[y] = (a & 3) | (a >> 5 & 4) | (b << 3 & 0x18) | (b << 1 & 0x60) | (b & 0x80)
    p[3], p[4], p[5], p[6] = rec[6], rec[7], rec[8], rec[12]
    p[7] = (rec[15] << 4 | rec[13] & 15) & 0xFF
    p[8] = rec[14]
    p[9] = rnd & 0x0E | rec[16] & 1
    p[10], p[11], p[12] = rec[17], rec[18], rec[19]
    p[13] = (rec[20] << 4 | rec[25] & 15) & 0xFF
    p[14] = rec[21] & 3 | (rec[22] & 3) << 2 | (rec[23] & 3) << 4
    p[15] = rec[24]
    p[16] = (rec[27] << 4 | rec[28] & 7 | rec[29] << 3 & 8) & 0xFF
    s = sum(p[:17])
    p[17] = s & 0xFF
    p[9] |= (s >> 8 & 15) << 4
    return p


def encode(rec, rnd=0):
    p = pack(rec, rnd)
    bits = []
    for k, v in enumerate(p):
        n = (6, 4, 2)[k % 3]
        bits += [v >> i & 1 for i in range(n)] + [0, 0] + [v >> i & 1 for i in range(n, 8)]
        if k % 3 == 2:
            bits += [0, 0]
    return [sum(bits[8 * c + i] << i for i in range(8)) for c in range(24)]


def decode(chars):
    bits = []
    for c in chars:
        bits += [c >> i & 1 for i in range(6)]
    p = [sum(bits[8 * k + i] << i for i in range(8)) for k in range(18)]
    rec = [0] * 30
    for y in range(3):
        a = p[y]
        rec[y] = (a & 3) | (a << 5 & 0x80)
        rec[3 + y] = (a >> 3 & 3) | (a >> 1 & 0x30) | (a & 0x80)
    rec[6], rec[7], rec[8] = p[3], p[4], p[5]
    rec[12] = p[6]
    rec[13] = p[7] & 15
    rec[15] = p[7] >> 4
    rec[14] = p[8]
    rec[16] = p[9] & 1
    rec[17], rec[18], rec[19] = p[10], p[11], p[12]
    rec[20] = p[13] >> 4
    rec[25] = p[13] & 15
    rec[21], rec[22], rec[23] = p[14] & 3, p[14] >> 2 & 3, p[14] >> 4 & 3
    rec[24] = p[15]
    rec[27] = p[16] >> 4
    rec[28] = p[16] & 7
    rec[29] = p[16] >> 3 & 1
    high = p[9] >> 4
    s = sum(p[:9]) + (p[9] & 15) + sum(p[10:17])
    if p[17] != s & 0xFF or high != s >> 8 & 15:
        return None
    return rec


def main():
    if len(sys.argv) >= 4 and sys.argv[1] == "encode":
        rec = [0] * 30
        rec[26], rec[27], rec[28] = 0x0F, int(sys.argv[2]), int(sys.argv[3])
        for a in sys.argv[4:]:
            k, v = a.split("=")
            rec[int(k)] = int(v, 16)
        print("".join(CHARS[c] for c in encode(rec)))
    elif len(sys.argv) == 3 and sys.argv[1] == "decode":
        r = decode([CHARS.index(ch) for ch in sys.argv[2]])
        print("wrong" if r is None else " ".join("%02X" % v for v in r))
    else:
        print(__doc__)


if __name__ == "__main__":
    main()
