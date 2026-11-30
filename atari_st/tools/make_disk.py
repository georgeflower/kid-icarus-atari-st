#!/usr/bin/env python3
"""Make a 720 KB double-sided Atari ST floppy image (.st) holding the game.

The image is plain FAT12 as TOS writes it (80 tracks, 2 sides, 9 sectors of 512 bytes, 2 sectors a cluster, one root
directory of 112 entries). It is not a boot disk: open the drive on the desktop and run ICARUS.PRG. A Gotek or HxC reads
it as it is, and Hatari takes it as a floppy image.

The root directory holds only the .PRG, any README or CONTROLS file and save files (.SAV). Every other file
goes into the folder DATA.

    make_disk.py OUT.st FILE [FILE ...]        (each FILE is a path, stored under its upper-case 8.3 name)
"""
from __future__ import annotations

import datetime
import struct
import sys
from pathlib import Path

SECTOR = 512
SECTORS_PER_TRACK = 9
SIDES = 2
TRACKS = 80
TOTAL_SECTORS = SECTORS_PER_TRACK * SIDES * TRACKS      # 1440
PER_CLUSTER = 2
RESERVED = 1
FATS = 2
PER_FAT = 5
ROOT_ENTRIES = 112
MEDIA = 0xF9
FOLDER = "DATA"                         # where everything but the program and its texts goes


class DiskFull(Exception):
    pass


def short_name(name: str) -> bytes:
    base, _, ext = name.upper().partition(".")
    if not 0 < len(base) <= 8 or len(ext) > 3:
        raise ValueError(f"{name!r} is not an 8.3 name")
    return base.ljust(8).encode("ascii") + ext.ljust(3).encode("ascii")


def place(name: str) -> str:
    """Where a file goes on the disk: programs, the texts to read and save files in the root, the rest in DATA."""
    name = name.upper()
    base, _, ext = name.partition(".")
    if ext in ("PRG", "SAV") or base.startswith(("README", "CONTROL")):
        return name
    return FOLDER + "/" + name


def build_disk(files: list[tuple[str, bytes]], label: str = "ICARUS", when: datetime.datetime | None = None) -> bytes:
    """The image of a disk with `files` (name, contents), in the given order: a name "DATA/X.BIN" is a file in the
    folder DATA (one level of folders), any other a file in the root directory."""
    when = when or datetime.datetime(2026, 1, 1)
    root_sectors = ROOT_ENTRIES * 32 // SECTOR
    data_start = RESERVED + FATS * PER_FAT + root_sectors
    clusters = (TOTAL_SECTORS - data_start) // PER_CLUSTER
    cluster_bytes = PER_CLUSTER * SECTOR
    image = bytearray(TOTAL_SECTORS * SECTOR)

    boot = bytearray(SECTOR)
    boot[0:3] = b"\xeb\x3c\x90"
    boot[3:8] = b"KIDIC"
    struct.pack_into("<HBHBHHBHHHL", boot, 11, SECTOR, PER_CLUSTER, RESERVED, FATS, ROOT_ENTRIES, TOTAL_SECTORS,
                     MEDIA, PER_FAT, SECTORS_PER_TRACK, SIDES, 0)
    boot[8:11] = b"\x4b\x49\x31"          # the serial number TOS looks at to see a disk change
    image[:SECTOR] = boot

    fat = bytearray(PER_FAT * SECTOR)

    def set_fat(n: int, value: int) -> None:
        at = n * 3 // 2
        if n & 1:
            fat[at] = (fat[at] & 0x0F) | ((value & 0x0F) << 4)
            fat[at + 1] = (value >> 4) & 0xFF
        else:
            fat[at] = value & 0xFF
            fat[at + 1] = (fat[at + 1] & 0xF0) | ((value >> 8) & 0x0F)

    set_fat(0, 0xF00 | MEDIA)
    set_fat(1, 0xFFF)
    stamp = struct.pack("<HH", (when.hour << 11) | (when.minute << 5) | (when.second // 2),
                        ((when.year - 1980) << 9) | (when.month << 5) | when.day)
    next_cluster = 2

    def store(name: str, data: bytes) -> int:
        """Write `data` to the next free clusters; gives the first one."""
        nonlocal next_cluster
        need = max(1, -(-len(data) // cluster_bytes))
        if next_cluster + need > clusters + 2:
            raise DiskFull(f"{name} does not fit: {next_cluster - 2 + need} of {clusters} clusters")
        first = next_cluster
        for k in range(need):
            set_fat(first + k, first + k + 1 if k < need - 1 else 0xFFF)
        at = (data_start + (first - 2) * PER_CLUSTER) * SECTOR
        image[at : at + len(data)] = data
        next_cluster += need
        return first

    def entry(name11: bytes, attr: int, cluster: int, size: int) -> bytes:
        return name11 + bytes([attr]) + bytes(10) + stamp + struct.pack("<HL", cluster, size)

    root_dir = [label.upper().ljust(11).encode("ascii")[:11] + b"\x08" + bytes(10) + stamp + bytes(6)]
    folders: dict[str, list[tuple[str, bytes]]] = {}
    for name, data in files:
        folder, _, leaf = name.rpartition("/")
        if "/" in folder:
            raise ValueError(f"{name!r}: one level of folders only")
        if folder:
            short_name(folder)
            folders.setdefault(folder.upper(), []).append((leaf, data))
        else:
            root_dir.append(entry(short_name(leaf), 0x20, store(leaf, data), len(data)))
    for folder, inside in folders.items():
        # the folder's own clusters first (".", "..", an entry a file), then its files
        size = -(-(len(inside) + 2) * 32 // cluster_bytes) * cluster_bytes
        first = store(folder, bytes(size))
        rows = [entry(b".".ljust(11), 0x10, first, 0), entry(b"..".ljust(11), 0x10, 0, 0)]
        rows += [entry(short_name(leaf), 0x20, store(folder + "/" + leaf, data), len(data)) for leaf, data in inside]
        at = (data_start + (first - 2) * PER_CLUSTER) * SECTOR
        image[at : at + len(rows) * 32] = b"".join(rows)
        root_dir.append(entry(short_name(folder), 0x10, first, 0))
    if len(root_dir) > ROOT_ENTRIES:
        raise DiskFull("too many files")
    root = (RESERVED + FATS * PER_FAT) * SECTOR
    image[root : root + len(root_dir) * 32] = b"".join(root_dir)
    for f in range(FATS):
        at = (RESERVED + f * PER_FAT) * SECTOR
        image[at : at + len(fat)] = fat
    return bytes(image)


def read_disk(image: bytes) -> dict[str, bytes]:
    """The files of an image made by `build_disk`, those in a folder as "DATA/NAME" (for a look inside)."""
    if len(image) != TOTAL_SECTORS * SECTOR:
        raise ValueError("not a 720 KB image")
    fat_at = RESERVED * SECTOR
    root = (RESERVED + FATS * PER_FAT) * SECTOR
    data_start = RESERVED + FATS * PER_FAT + ROOT_ENTRIES * 32 // SECTOR

    def next_of(n: int) -> int:
        at = fat_at + n * 3 // 2
        pair = image[at] | (image[at + 1] << 8)
        return (pair >> 4) if n & 1 else (pair & 0xFFF)

    def chain(cluster: int) -> bytes:
        out = bytearray()
        while 2 <= cluster < 0xFF8:
            at = (data_start + (cluster - 2) * PER_CLUSTER) * SECTOR
            out.extend(image[at : at + PER_CLUSTER * SECTOR])
            cluster = next_of(cluster)
        return bytes(out)

    files = {}

    def walk(table: bytes, prefix: str) -> None:
        for at in range(0, len(table), 32):
            raw = table[at : at + 32]
            if raw[0] == 0:
                break
            if raw[11] & 0x08 or raw[0] == 0x2E:
                continue
            name = raw[:8].decode("ascii").rstrip()
            if raw[8:11].strip():
                name += "." + raw[8:11].decode("ascii").rstrip()
            cluster, size = struct.unpack_from("<HL", raw, 26)
            if raw[11] & 0x10:
                walk(chain(cluster), prefix + name + "/")
            else:
                files[prefix + name] = chain(cluster)[:size]

    walk(image[root : root + ROOT_ENTRIES * 32], "")
    return files


def main(argv: list[str]) -> int:
    if len(argv) < 3:
        print(__doc__)
        return 2
    out = Path(argv[1])
    files = [(place(Path(p).name), Path(p).read_bytes()) for p in argv[2:]]
    image = build_disk(files, when=datetime.datetime.now())
    if read_disk(image) != dict(files):
        raise SystemExit("the image does not read back as written")
    out.write_bytes(image)
    used = sum(-(-len(d) // (PER_CLUSTER * SECTOR)) * PER_CLUSTER * SECTOR for _, d in files)
    print(f"Wrote {out}: {', '.join(n for n, _ in files)}; {used // 1024} KB of {TOTAL_SECTORS * SECTOR // 1024} KB used")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
