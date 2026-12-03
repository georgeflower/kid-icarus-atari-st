#!/usr/bin/env python3
"""Make build/w1_roomNN.pkl: a NES state inside the chamber behind door NN (hex, $20-$27). From 1-1's start
(build/w1_1.pkl) the door number is poked into the map beside Pit (rows 9-10, column 4 of the first screen),
Pit walks into it, and the state is saved once the room is running ($3A = 8). With --cdl the run, and then
--play frames of random pad in the room, are added to a code/data log (for tools/disasm.py).

    tools/make_room_state.py ext/KidIcarus.nes 22 [--hearts 50] [--cdl build/cdl/rooms.cdl --play 3000]
    tools/make_room_state.py ext/KidIcarus.nes 24 --skill 10000 --out build/w1_room24g.pkl   (with the gift)
"""
import argparse
import os
import pickle
import random
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import nesrun  # noqa: E402
import __main__  # noqa: E402

__main__.Nes, __main__.Rom = nesrun.Nes, nesrun.Rom


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("rom")
    ap.add_argument("door")
    ap.add_argument("--hearts", type=int, default=50)
    ap.add_argument("--skill", type=int, default=0, help="skill at the start (the god's gift, $24, wants 10000)")
    ap.add_argument("--out", help="where to save (default build/w1_roomNN.pkl)")
    ap.add_argument("--start", help="the stage's state to start from (default build/w1_1.pkl; World 3's: "
                    "build/w3_1.pkl)")
    ap.add_argument("--idle", type=int, default=0,
                    help="room frames with nothing held before saving, besides the first 4 (room20's test: 270)")
    ap.add_argument("--cdl")
    ap.add_argument("--play", type=int, default=0)
    ap.add_argument("--seed", type=int, default=1)
    args = ap.parse_args()
    door = int(args.door, 16)
    start = args.start or os.path.join(ROOT, "build", "w1_1.pkl")
    if not os.path.exists(start):
        subprocess.run([sys.executable, os.path.join(HERE, "nesrun.py"), args.rom, "--input",
                        os.path.join(HERE, "scripts", "to_1_1.txt"), "--save", start], check=True)
    nes = pickle.load(open(start, "rb"))
    if args.cdl and os.path.exists(args.cdl):
        old = open(args.cdl, "rb").read()
        if len(old) == len(nes.cdl):
            nes.cdl[:] = old
    nes.ram[0x14A] = args.hearts & 255
    nes.ram[0x14B] = args.hearts >> 8
    nes.ram[0x134], nes.ram[0x135], nes.ram[0x136] = args.skill & 255, args.skill >> 8 & 255, args.skill >> 16
    nes.pad = nesrun.parse_buttons("RIGHT")
    ring = 0x500
    for r in (9, 10):
        nes.ram[ring + r * 16 + 4] = door
    for f in range(400):
        nes.frame()
        if f == 60:
            nes.pad = 0
        if nes.ram[0x3A] == 8:
            break
    else:
        raise SystemExit("the room did not start")
    for _ in range(4 + args.idle):
        nes.frame()
    out = args.out or os.path.join(ROOT, "build", "w1_room%02x.pkl" % door)
    pickle.dump(nes, open(out, "wb"))
    print("saved", out)
    rnd = random.Random(args.seed)
    for f in range(args.play):                  # random pad, mostly shooting and walking
        if f % 8 == 0:
            nes.pad = rnd.choice([0x02, 0x02, 0x80, 0x40, 0x01, 0x82, 0x42, 0x10, 0x20, 0])  # pad bits: B, right, left, A, up, down
        nes.frame()
    if args.cdl:
        os.makedirs(os.path.dirname(args.cdl), exist_ok=True)
        open(args.cdl, "wb").write(nes.cdl)


if __name__ == "__main__":
    main()
