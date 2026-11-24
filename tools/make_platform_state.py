#!/usr/bin/env python3
"""Make build/w1_platform.pkl for tools/scripts/platform.txt: from 1-2's start (build/w1_2.pkl) the NES camera is
dragged up (Pit kept high and flashing) until the first moving platform (type $78, from $7B60) has come and moved
down to line 100 or so; Pit is put on it (12 lines above it) and the state saved two frames later.

    tools/make_platform_state.py ext/KidIcarus.nes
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
    for _ in range(8000):
        if nes.ram[0x720] > 0x70:
            nes.ram[0x720] = 0x60
        nes.ram[0x728], nes.ram[0xA6] = 0x7F, 7
        nes.frame()
        slots = [k for k in range(4) if nes.ram[0x761 + 16 * k] & 0xF8 == 0x78]
        if slots and 96 <= nes.ram[0x760 + 16 * slots[0]] < 0xC0:
            break
    else:
        raise SystemExit("no platform came down")
    k = slots[0]
    nes.ram[0x728] = 0
    nes.ram[0x720] = (nes.ram[0x760 + 16 * k] - 12) & 0xFF
    nes.ram[0x723] = nes.ram[0x763 + 16 * k]
    nes.frame()
    nes.frame()
    path = os.path.join(ROOT, "build", "w1_platform.pkl")
    pickle.dump(nes, open(path, "wb"))
    print("wrote", path, "platform slot", k)


if __name__ == "__main__":
    main()
