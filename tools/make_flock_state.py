#!/usr/bin/env python3
"""Make build/w1_flock.pkl for tools/scripts/flock.txt: from the jumper test's state (build/w1_jumper.pkl, see
tools/make_jumper_state.py) Pit is put beside the jumper on its ledge with full health, and the state is saved
once he stands still, a few hundred frames before a probe finds him and wakes the flock.

    tools/make_flock_state.py
"""
import os
import pickle
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import nesrun  # noqa: E402
import __main__  # noqa: E402

__main__.Nes, __main__.Rom = nesrun.Nes, nesrun.Rom


def main():
    nes = pickle.load(open(os.path.join(ROOT, "build", "w1_jumper.pkl"), "rb"))
    nes.pad = 0
    nes.ram[0x720] = nes.ram[0x7C0]                 # level with the jumper, 40 pixels to its right
    nes.ram[0x723] = (nes.ram[0x7C3] + 40) & 0xFF
    nes.ram[0xA6] = 7                               # full health, so the flyers do not end the test early
    prev = None
    for _ in range(600):
        nes.frame()
        key = (nes.ram[0x720], nes.ram[0x723], nes.ram[0xFD])
        if key == prev and nes.ram[0x7C1] == 0x69 and not nes.ram[0x7A1]:
            path = os.path.join(ROOT, "build", "w1_flock.pkl")
            pickle.dump(nes, open(path, "wb"))
            print("wrote", path)
            return
        prev = key
    raise SystemExit("Pit did not settle")


if __name__ == "__main__":
    main()
