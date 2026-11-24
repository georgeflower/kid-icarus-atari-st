#!/usr/bin/env python3
"""Make build/w1_hopper.pkl for tools/scripts/hopper.txt: from 1-2's start (build/w1_2.pkl, made with
tools/scripts/to_1_2.txt) the NES camera is dragged up (Pit kept high and flashing) to screen 12, whose second-group
type is the hopper ($50). The second group's slots are cleared there (what was given lower down never leaves while
the camera is dragged); the state is saved once a hopper is out and Pit stands still.

    tools/make_hopper_state.py ext/KidIcarus.nes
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


def main():
    start = os.path.join(ROOT, "build", "w1_2.pkl")
    if not os.path.exists(start):
        subprocess.run([sys.executable, os.path.join(HERE, "nesrun.py"), sys.argv[1], "--input",
                        os.path.join(HERE, "scripts", "to_1_2.txt"), "--save", start], check=True)
    nes = pickle.load(open(start, "rb"))
    nes.pad = 0
    cleared = False
    for _ in range(6000):
        if nes.ram[0x720] > 0x70:
            nes.ram[0x720] = 0x60
        nes.ram[0x728], nes.ram[0xA6] = 0x7F, 7
        if nes.ram[0x4D1] == 12 and not cleared:
            for k in range(4):
                nes.ram[0x761 + 16 * k] = 0
            cleared = True
        nes.frame()
        if any(nes.ram[0x761 + 16 * k] == 0x51 for k in range(4)):
            break
    else:
        raise SystemExit("no hopper came out")
    import copy
    for x in range(0x20, 0xE0, 0x10):           # somewhere he lands on ground rather than falling away
        n = copy.deepcopy(nes)
        n.ram[0x723] = x
        prev = None
        for _ in range(200):
            n.ram[0x728] = 0
            n.frame()
            key = (n.ram[0x720], n.ram[0x723], n.ram[0xFD])
            if key == prev and key[0] < 0xD0:
                path = os.path.join(ROOT, "build", "w1_hopper.pkl")
                pickle.dump(n, open(path, "wb"))
                print("wrote", path, "Pit at x", x)
                return
            prev = key
    raise SystemExit("Pit did not settle")


if __name__ == "__main__":
    main()
