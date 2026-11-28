#!/usr/bin/env python3
"""Which Kid Icarus ROM a file is, and where its tables are.

The port is made from Kid Icarus (USA, Europe) (Rev 1): every address in our notes and tools is that
dump's. The other known dump (an earlier revision: its password routines are shorter) has the same
graphics, levels, tables and music, but some of them at other places. SHIFTS says where: the tools read
tables through tables(), which gives any known dump's PRG laid out as Rev 1's, and run the game from the
file as it is (where() gives a Rev 1 routine's place in it). Only places are kept here, no ROM bytes.

    tools/romrev.py FILE        says which dump FILE is
"""
import hashlib
import sys

BANK = 0x4000
REV1 = "85de67a28e01ef680f2ff6aae80e4315491ceee9"          # SHA-1 of the 128 KB PRG (the file without its header)
EARLIER = "920b7e56f917690b89258a627edacf2a4650685d"
NAMES = {REV1: "Kid Icarus (USA, Europe) (Rev 1)", EARLIER: "Kid Icarus (USA, Europe), the earlier revision"}
# (bank, first address, last address, shift): Rev 1's bytes from first to last are this dump's, `shift`
# bytes further on in the bank. Everything else the tools read is at Rev 1's own place.
SHIFTS = {
    REV1: [],
    EARLIER: [
        (1, 0xAC79, 0xACBD, -36),               # "ERROR!TRY AGAIN" ($AC98) and the code around it
        (1, 0xACEC, 0xAD89, -67),
        (3, 0x9E3C, 0xBF6F, 5),
        (4, 0x8235, 0x949F, -15),               # the "SACRED WORDS" screen's code
        (7, 0xC9D7, 0xCA0B, -53),
        (7, 0xCA11, 0xF1BF, -56),               # the fixed bank after the password's packing ($C9A0)
    ],
}


def _prg(path):
    d = open(path, "rb").read()
    if d[:4] != b"NES\x1a":
        raise SystemExit("%s is not an iNES file" % path)
    off = 16 + (512 if d[6] & 4 else 0)
    return d, d[off:off + 8 * BANK]


def check(path):
    """The dump's key in SHIFTS; stops with what is needed when the file is not a known one."""
    d, prg = _prg(path)
    got = hashlib.sha1(prg).hexdigest()
    if len(prg) == 8 * BANK and got in SHIFTS:
        return got
    raise SystemExit(
        "%s is not a ROM this port can be made from.\n"
        "  Needed: %s (the one the port is made from)\n"
        "          or %s:\n"
        "          an iNES file of 131,088 bytes (16-byte header, 128 KB PRG, no CHR); SHA-1 of the file\n"
        "          without its header: %s or %s\n"
        "  Found:  %d bytes, header %s, SHA-1 without the header: %s\n"
        "  Another revision or region has its tables in other places (tools/romrev.py lists them per dump)."
        % (path, NAMES[REV1], NAMES[EARLIER], REV1, EARLIER, len(d), d[:16].hex(), got))


def tables(path):
    """The PRG laid out as Rev 1's: read tables from it by the addresses in our notes. Not for running:
    its code is this dump's own, with its own addresses in it."""
    key = check(path)
    prg = _prg(path)[1]
    out = bytearray(prg)
    for bank, first, last, shift in SHIFTS[key]:
        base = bank * BANK - (0xC000 if bank == 7 else 0x8000)
        out[base + first:base + last + 1] = prg[base + first + shift:base + last + 1 + shift]
    return bytes(out)


def where(path, bank, addr):
    """The place in this dump of what Rev 1 has at addr in bank (7: the fixed bank): for running its code."""
    for b, first, last, shift in SHIFTS[check(path)]:
        if b == bank and first <= addr <= last:
            return addr + shift
    return addr


if __name__ == "__main__":
    print(NAMES[check(sys.argv[1])])
