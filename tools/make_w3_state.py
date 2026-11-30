#!/usr/bin/env python3
"""Make a state further on in a World 3 stage for the tests: from the stage's start (build/w3_N.pkl, made with
tools/scripts/to_3_N.txt if it is not there) Pit is held high and flashing, with the enemies' slots emptied
each frame, so the camera climbs; when the screen at its top ($04D1) is SCREEN (and its line within the
screen, $FD, is FD or less, if given), Pit is put at x X (if given) and let down until he stands, and the
state is saved with the enemies' slots empty and the types' counters cleared.

    tools/make_w3_state.py ext/KidIcarus.nes N SCREEN OUT.pkl [X [FD]]

With KEEP=1 in the environment the slots are emptied only while the camera climbs, so what the screen
places when it is reached (a jumper at its line) is kept.
"""
import os
import pickle
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import nesrun  # noqa: E402
import __main__  # noqa: E402

__main__.Nes, __main__.Rom = nesrun.Nes, nesrun.Rom


def empty(n):
    for a in range(0x740, 0x7F8):
        n.ram[a] = 0xF8 if a & 3 == 0 else 0


def main():
    rom, stage, screen, out = sys.argv[1], int(sys.argv[2]), int(sys.argv[3], 0), sys.argv[4]
    x = int(sys.argv[5], 0) if len(sys.argv) > 5 else None
    fd = int(sys.argv[6], 0) if len(sys.argv) > 6 else 255
    start = os.path.join(ROOT, "build", "w3_%d.pkl" % stage)
    if not os.path.exists(start):
        subprocess.run([sys.executable, os.path.join(HERE, "nesrun.py"), rom, "--input",
                        os.path.join(HERE, "scripts", "to_3_%d.txt" % stage), "--save", start], check=True)
    nes = pickle.load(open(start, "rb"))
    nes.pad = 0
    for _ in range(8000):
        if nes.ram[0x4D1] == screen and nes.ram[0xFD] <= fd:
            break
        nes.ram[0x720], nes.ram[0x1D] = 0x60, 0
        nes.ram[0x728], nes.ram[0xA6] = 0x7F, 7
        empty(nes)
        nes.frame()
    else:
        raise SystemExit("the camera only came to screen %d" % nes.ram[0x4D1])
    if x is not None:
        nes.ram[0x723] = x
    keep = os.environ.get("KEEP") == "1"
    for k in range(400):
        nes.ram[0x728], nes.ram[0xA6] = 0x7F, 7
        if not keep:
            empty(nes)
        nes.frame()
        if k > 20 and nes.ram[0x1E] == 0 and nes.ram[0x1D] == 0 and nes.ram[0x1C] == 0 and nes.ram[0x3A] == 0:
            break
    else:
        raise SystemExit("Pit did not come to stand (y %d)" % nes.ram[0x720])
    nes.ram[0x728] = 0
    for _ in range(4):
        if not keep:
            empty(nes)
        nes.frame()
    if not keep:
        empty(nes)
    for a in range(0x3F, 0x43):                 # (the types' counters as when the screen was entered)
        nes.ram[a] = 0
    pickle.dump(nes, open(out, "wb"))
    print("wrote", out, "screen $04D1", nes.ram[0x4D1], "$FD", nes.ram[0xFD], "Pit", nes.ram[0x723], nes.ram[0x720])


if __name__ == "__main__":
    main()
