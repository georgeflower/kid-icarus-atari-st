#!/usr/bin/env python3
"""Make build/w1_crawler.pkl for tools/scripts/crawler.txt: from 1-1's start (build/w1_1.pkl) the NES camera is
dragged up (Pit kept high and flashing so nothing hurts him) to screen 10, whose second-group type is the crawler
($28). The flyers given on screen 3 never leave while the camera is dragged, so their slots are cleared there;
then the state is saved once a crawler is out and Pit stands still.

    tools/make_crawler_state.py ext/KidIcarus.nes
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
    start = os.path.join(ROOT, "build", "w1_1.pkl")
    if not os.path.exists(start):
        subprocess.run([sys.executable, os.path.join(HERE, "nesrun.py"), sys.argv[1], "--input",
                        os.path.join(HERE, "scripts", "to_1_1.txt"), "--save", start], check=True)
    nes = pickle.load(open(start, "rb"))
    nes.pad = 0
    cleared = False
    for _ in range(5000):
        if nes.ram[0x720] > 0x70:
            nes.ram[0x720] = 0x60
        nes.ram[0x728], nes.ram[0xA6] = 0x7F, 7
        if nes.ram[0x4D1] == 10 and not cleared:
            for k in range(4):
                nes.ram[0x761 + 16 * k] = 0
            cleared = True
        nes.frame()
        if any(nes.ram[0x761 + 16 * k] == 0x29 for k in range(4)):
            break
    else:
        raise SystemExit("no crawler came out")
    prev = None
    for _ in range(300):
        nes.ram[0x728] = 0
        nes.frame()
        key = (nes.ram[0x720], nes.ram[0x723], nes.ram[0xFD])
        if key == prev:
            path = os.path.join(ROOT, "build", "w1_crawler.pkl")
            pickle.dump(nes, open(path, "wb"))
            print("wrote", path)
            return
        prev = key
    raise SystemExit("Pit did not settle")


if __name__ == "__main__":
    main()
