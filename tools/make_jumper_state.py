#!/usr/bin/env python3
"""Make build/w1_jumper.pkl for tools/scripts/jumper.txt: from 1-1's start (build/w1_1.pkl) the NES camera is
dragged up by keeping Pit high until the jumper (type $68) on screen 6 starts, then Pit is let fall and the
state is saved once he stands still.

    tools/make_jumper_state.py ext/KidIcarus.nes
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
    rom = sys.argv[1]
    start = os.path.join(ROOT, "build", "w1_1.pkl")
    if not os.path.exists(start):
        subprocess.run([sys.executable, os.path.join(HERE, "nesrun.py"), rom, "--input",
                        os.path.join(HERE, "scripts", "to_1_1.txt"), "--save", start], check=True)
    nes = pickle.load(open(start, "rb"))
    nes.pad = 0
    for _ in range(3000):                       # drag the camera until the jumper starts
        if nes.ram[0x720] > 0x70:
            nes.ram[0x720] = 0x60
        nes.frame()
        if nes.ram[0x7C1] == 0x69:
            break
    else:
        raise SystemExit("the jumper did not start")
    prev = None
    for _ in range(300):                        # then let Pit land and stand
        nes.frame()
        key = (nes.ram[0x720], nes.ram[0x723], nes.ram[0x1C], nes.ram[0x1D], nes.ram[0xFD])
        if key == prev and nes.ram[0x7C1] & 0xF8 == 0x68:
            path = os.path.join(ROOT, "build", "w1_jumper.pkl")
            pickle.dump(nes, open(path, "wb"))
            print("wrote", path)
            return
        prev = key
    raise SystemExit("Pit did not settle")


if __name__ == "__main__":
    main()
