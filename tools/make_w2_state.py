#!/usr/bin/env python3
"""Make a state further on in a World 2 stage for the tests: from the stage's start (build/w2_N.pkl, made with
tools/scripts/to_2_N.txt if it is not there) Pit is held high (line 40, where no stage has anything), flashing,
with the enemies' slots emptied each frame, and walks right until the camera's x is CAMX; then he is let down
(put at line LINE first, if given) until he stands, and the state is saved a few frames later.

    tools/make_w2_state.py ext/KidIcarus.nes N CAMX OUT.pkl [LINE]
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


def cam_x(n):
    return ((n.ram[0x1B] << 8 | n.ram[0xFE]) - 0x100) & 0xFFFF


def empty(n):
    for a in range(0x740, 0x7F8):
        n.ram[a] = 0xF8 if a & 3 == 0 else 0


def main():
    rom, stage, target, out = sys.argv[1], int(sys.argv[2]), int(sys.argv[3], 0), sys.argv[4]
    start = os.path.join(ROOT, "build", "w2_%d.pkl" % stage)
    if not os.path.exists(start):
        subprocess.run([sys.executable, os.path.join(HERE, "nesrun.py"), rom, "--input",
                        os.path.join(HERE, "scripts", "to_2_%d.txt" % stage), "--save", start], check=True)
    nes = pickle.load(open(start, "rb"))
    nes.pad = nesrun.parse_buttons("RIGHT")
    for _ in range(target + 2000):
        if cam_x(nes) >= target:
            break
        nes.ram[0x720], nes.ram[0x1D] = 40, 0
        nes.ram[0x728], nes.ram[0xA6] = 0x7F, 7
        empty(nes)
        nes.frame()
    else:
        raise SystemExit("the camera only came to %d" % cam_x(nes))
    nes.pad = 0
    if len(sys.argv) > 5:
        nes.ram[0x720] = int(sys.argv[5], 0)
    for k in range(400):
        nes.ram[0x728], nes.ram[0xA6] = 0x7F, 7
        empty(nes)
        nes.frame()
        if k > 20 and nes.ram[0x1E] == 0 and nes.ram[0x1D] == 0 and nes.ram[0x1C] == 0 and nes.ram[0x3A] == 0:
            break
    else:
        raise SystemExit("Pit did not come to stand (y %d)" % nes.ram[0x720])
    nes.ram[0x728] = 0
    for _ in range(4):
        empty(nes)
        nes.frame()
    empty(nes)
    nes.ram[0x40] = nes.ram[0x41] = 0           # (the types' counters as when the screen was entered: emptying
                                                # the slots each frame has run them up)
    pickle.dump(nes, open(out, "wb"))
    print("wrote", out, "camera", cam_x(nes), "Pit", nes.ram[0x723], nes.ram[0x720], "screen $04D1", nes.ram[0x4D1])


if __name__ == "__main__":
    main()
