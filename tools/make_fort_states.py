#!/usr/bin/env python3
"""NES states in World 1's fortress for tools/pit_test.py, from build/f1_start.pkl (made by make_w1.py):
  build/f1_r1c.pkl   room $1C (its flyers), Pit just in through the left door
  build/f1_r0b.pkl   room $0B (the eggplant wizards), Pit just in through the left door; likewise
  build/f1_r16.pkl   the hospital (Pit an eggplant), build/f1_r0a.pkl (the swords), build/f1_r37.pkl (the boss),
                     build/f1_r04.pkl (a shop)
  build/f1_r1d.pkl   room $1D, Pit standing on its floor (through $1B and $1C)
  build/f1_r25.pkl   room $25, Pit on the platform under the opening in its top (down through $1D's floor)
  build/f2_r2e.pkl   World 2's fortress (from build/f2_start.pkl): the boss's room $2E, poked while Pit goes
                     down through the first room's floor, saved when he has landed
  build/f3_r07.pkl   World 3's fortress (build/f3_start.pkl): Pandora's room $07, likewise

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
    for name, room, pokes, settle in (("f1_r0b", 0x0B, (), 8),       # the wizards
                                      ("f1_r16", 0x16, ((0x6F, 1),), 40),      # the hospital, as an eggplant
                                      ("f1_r0a", 0x0A, (), 8),       # kind 5: the swords
                                      ("f1_r37", 0x37, (), 8),       # the boss
                                      ("f1_r04", 0x04, (), 8)):      # a shop
        w = pickle.load(open(os.path.join(ROOT, "build", "f1_start.pkl"), "rb"))
        run(w, [(130, "RIGHT"), (1, "-"), (30, "A+RIGHT")])     # the room number poked while Pit goes
        w.pad = nesrun.parse_buttons("RIGHT")                   # through the first room's door
        k = 0
        while w.ram[0x3A] & 15 != 2:
            w.frame()
            k += 1
            assert k < 600, "no way out of the first room"
        w.ram[0x46] = room
        for a, v in pokes:
            w.ram[a] = v
        w.pad = 0
        while w.ram[0x3A] & 15 != 5:
            w.frame()
            k += 1
            assert k < 1200, "no room"
        run(w, [(settle, "-")])
        assert w.ram[0x46] == room and w.ram[0x3A] & 15 == 5, "not in room $%02X" % room
        pickle.dump(w, open(os.path.join(ROOT, "build", name + ".pkl"), "wb"))
    run(n, [(100, "RIGHT"), (1, "-"), (30, "A+RIGHT"), (150, "RIGHT"), (40, "-")])
    assert n.ram[0x46] == 0x1D, "not in room $1D"
    pickle.dump(n, open(os.path.join(ROOT, "build", "f1_r1d.pkl"), "wb"))
    run(n, [(30, "RIGHT"), (140, "DOWN"), (80, "-")])
    assert n.ram[0x46] == 0x25, "not in room $25"
    pickle.dump(n, open(os.path.join(ROOT, "build", "f1_r25.pkl"), "wb"))
    for num, room in ((2, 0x2E), (3, 0x07)):
        boss_state(num, room)
    print("build/f1_r1c.pkl, f1_r0b, f1_r16, f1_r0a, f1_r37, f1_r1d, f1_r25, f2_r2e, f3_r07")


def boss_state(num, room):
    w = pickle.load(open(os.path.join(ROOT, "build", "f%d_start.pkl" % num), "rb"))
    k = 0
    while w.ram[0x3A] & 15 != 2:                # to the opening in the floor, and down
        x = w.ram[0x723]
        w.pad = nesrun.parse_buttons("DOWN" if 114 <= x <= 122 else "RIGHT" if x < 118 else "LEFT")
        w.frame()
        k += 1
        assert k < 600, "no way out of the fortress's first room"
    w.ram[0x46] = room
    w.pad = 0
    while w.ram[0x3A] & 15 != 5:
        w.frame()
    same, py = 0, -1
    while same < 6:                             # in from the top: until he stands
        w.frame()
        same = same + 1 if w.ram[0x720] == py and w.ram[0x1E] == 0 else 0
        py = w.ram[0x720]
    pickle.dump(w, open(os.path.join(ROOT, "build", "f%d_r%02x.pkl" % (num, room)), "wb"))


if __name__ == "__main__":
    main()
