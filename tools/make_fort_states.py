#!/usr/bin/env python3
"""NES states in World 1's fortress for tools/pit_test.py, from build/f1_start.pkl (made by make_w1.py):
  build/f1_r1c.pkl   room $1C (its flyers), Pit just in through the left door
  build/f1_r1d.pkl   room $1D, Pit standing on its floor (through $1B and $1C)
  build/f1_r25.pkl   room $25, Pit on the platform under the opening in its top (down through $1D's floor)

  tools/make_fort_states.py ext/KidIcarus.nes
"""
import os
import pickle
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import nesrun  # noqa: E402

ROOT = os.path.dirname(HERE)


def run(n, seq):
    for k, b in seq:
        n.pad = nesrun.parse_buttons(b)
        for _ in range(k):
            n.frame()


def main():
    import __main__
    __main__.Nes, __main__.Rom = nesrun.Nes, nesrun.Rom
    n = pickle.load(open(os.path.join(ROOT, "build", "f1_start.pkl"), "rb"))
    run(n, [(130, "RIGHT"), (1, "-"), (30, "A+RIGHT"), (150, "RIGHT")])
    assert n.ram[0x46] == 0x1C, "not in room $1C"
    c = pickle.loads(pickle.dumps(n))
    run(c, [(30, "-")])
    pickle.dump(c, open(os.path.join(ROOT, "build", "f1_r1c.pkl"), "wb"))
    run(n, [(100, "RIGHT"), (1, "-"), (30, "A+RIGHT"), (150, "RIGHT"), (40, "-")])
    assert n.ram[0x46] == 0x1D, "not in room $1D"
    pickle.dump(n, open(os.path.join(ROOT, "build", "f1_r1d.pkl"), "wb"))
    run(n, [(30, "RIGHT"), (140, "DOWN"), (80, "-")])
    assert n.ram[0x46] == 0x25, "not in room $25"
    pickle.dump(n, open(os.path.join(ROOT, "build", "f1_r25.pkl"), "wb"))
    print("build/f1_r1c.pkl, build/f1_r1d.pkl, build/f1_r25.pkl")


if __name__ == "__main__":
    main()
