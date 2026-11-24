#!/usr/bin/env python3
"""Play the same input on the NES (tools/nesrun.py) and on the ST (the test build in Hatari) from the start
of stage 1-1, and compare Pit's x, y and the camera frame by frame.

    tools/pit_test.py ext/KidIcarus.nes SCRIPT --tos etos512k.img [--frames N]

SCRIPT: lines of `<frames> <buttons>` as for nesrun (A, B, UP, DOWN, LEFT, RIGHT joined with '+', '-' for
none). The NES reads the pad one frame before it uses it, so the ST gets the script one frame later.
The NES part starts from a state saved at 1-1 (build/w1_1.pkl, made with tools/scripts/to_1_1.txt).
"""
import argparse
import os
import pickle
import struct
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import nesrun  # noqa: E402

ROOT = os.path.dirname(HERE)
ST_BITS = {"RIGHT": 0x01, "LEFT": 0x02, "DOWN": 0x04, "UP": 0x08, "B": 0x40, "A": 0x80}


def parse(path):
    steps = []
    for line in open(path):
        line = line.split("#")[0].strip()
        if line:
            n, *b = line.split()
            steps.append((int(n), b[0] if b else "-"))
    return steps


def nes_state(rom):
    path = os.path.join(ROOT, "build", "w1_1.pkl")
    if not os.path.exists(path):
        subprocess.run([sys.executable, os.path.join(HERE, "nesrun.py"), rom, "--input",
                        os.path.join(HERE, "scripts", "to_1_1.txt"), "--save", path], check=True)
    import __main__
    __main__.Nes, __main__.Rom = nesrun.Nes, nesrun.Rom
    return pickle.load(open(path, "rb"))


def run_nes(rom, steps, frames, start=None):
    nes = nes_state(rom)
    if start:
        nes.ram[0x723], nes.ram[0x720] = start
    fc0 = nes.ram[0x14]
    out = []
    cam0 = None
    for n, b in steps:
        nes.pad = nesrun.parse_buttons(b)
        for _ in range(n):
            nes.frame()
            fd = nes.ram[0xFD] | (nes.ram[0x1A] << 8)
            if cam0 is None:
                cam0 = fd
            arr = tuple(nes.ram[0x738 + i] for i in range(8))
            out.append((nes.ram[0x723], nes.ram[0x720], fd, arr))
    return fc0, out[:frames]


def run_st(rom, steps, frames, tos, fc0, start=None, avi=None):
    build = os.path.join(ROOT, "atari_st", "build", "test")
    os.makedirs(build, exist_ok=True)
    L = ["TEST_FRAMES = %d" % frames, "TEST_FC0 = %d" % fc0, "test_input:", "        .word 1,0"]
    if start:
        L = ["TEST_PX0 = %d" % start[0], "TEST_PY0 = %d" % start[1]] + L
    for n, b in steps:
        v = 0
        if b != "-":
            for k in b.upper().split("+"):
                v |= ST_BITS.get(k, 0)
        L.append("        .word %d,%d" % (n, v))
    L.append("        .word 0")
    open(os.path.join(build, "test_input.s"), "w").write("\n".join(L) + "\n")
    subprocess.run(["make", "-s", "-C", os.path.join(ROOT, "atari_st"), "test"], check=True)
    hd = tempfile.mkdtemp()
    import shutil
    shutil.copy(os.path.join(build, "TEST.PRG"), os.path.join(hd, "TEST.PRG"))
    env = dict(os.environ, SDL_VIDEODRIVER="dummy", SDL_AUDIODRIVER="dummy")
    vbls = 600 + frames * 2
    subprocess.run(["hatari", "--confirm-quit", "false", "--tos", tos, "--machine", "st", "--memsize", "0",
                    "--harddrive", hd, "--gemdos-drive", "C", "--auto", "C:\\TEST.PRG",
                    "--fast-forward", "true", "--sound", "off", "--run-vbls", str(vbls)]
                   + (["--avirecord", "--avi-file", avi] if avi else []),
                   env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=600)
    log = os.path.join(hd, "PITLOG.BIN")
    if not os.path.exists(log):
        raise SystemExit("the ST test wrote no log (did it run? is --tos right?)")
    d = open(log, "rb").read()
    return [struct.unpack(">4H8B", d[i:i + 16]) for i in range(0, len(d), 16)]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("rom")
    ap.add_argument("script")
    ap.add_argument("--tos", required=True)
    ap.add_argument("--frames", type=int, default=0)
    ap.add_argument("--start", help="Pit's x,y at the start (decimal), on both machines")
    ap.add_argument("--avi", help="also record the ST run to this AVI file")
    args = ap.parse_args()
    steps = parse(args.script)
    total = sum(n for n, _ in steps)
    frames = args.frames or total
    start = tuple(int(v) for v in args.start.split(",")) if args.start else None
    fc0, nes = run_nes(args.rom, steps, frames, start)
    st = run_st(args.rom, steps, frames, args.tos, fc0, start, args.avi)
    cam_nes0 = nes[0][2]
    cam_st0 = st[0][2]
    bad = 0
    for i, (a, b) in enumerate(zip(nes, st)):
        nx, ny, nfd, narr = a
        sx, sy, scam, vbl = b[:4]
        sarr = b[4:]
        # camera: NES FD/$1A count down as the ST's world line does
        dn = (cam_nes0 - nfd) if nfd <= cam_nes0 else None
        ds = cam_st0 - scam
        def arrows(arr):     # (y, x) of each arrow in flight
            return [(arr[k], arr[k + 3]) if arr[k + 1] & 0x80 else None for k in (0, 4)]
        same = nx == sx and ny == sy and (dn is None or dn == ds) and arrows(narr) == arrows(sarr)
        if not same:
            bad += 1
            if bad <= 15:
                print("frame %4d  NES x %3d y %3d cam -%d %s   ST x %3d y %3d cam -%d %s"
                      % (i, nx, ny, dn or 0, arrows(narr), sx, sy, ds, arrows(sarr)))
    vbl = [b[3] for b in st]
    slow = sum(1 for i in range(1, len(vbl)) if (vbl[i] - vbl[i - 1]) & 0xFFFF > 1)
    print("%d frames compared, %d differ; %d frames took more than one VBL" % (min(len(nes), len(st)), bad, slow))
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
