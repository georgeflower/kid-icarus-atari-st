#!/usr/bin/env python3
"""The NES's sound engine (bank 4, $A000 init, $A003 once a frame; the game asks for sounds through
$0380-$0385) on its own, and what the game asks of it.

  tools/sound_nes.py ROM requests STATE SCRIPT      the requests a saved game state makes while a pad
                                                    script plays (frame, $0380-$0385)
  tools/sound_nes.py ROM play 385=01 [FRAMES]       the engine alone: the request bytes set once (hex),
                                                    then FRAMES frames; prints each frame's register writes
  tools/sound_nes.py ROM cdl OUT.cdl                runs every bit of every request for 600 frames and
                                                    merges what ran into a code/data log for tools/disasm.py
"""
import os
import pickle
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import nesrun  # noqa: E402


def engine(rom):
    """A machine with bank 4 mapped and the engine initialised."""
    n = nesrun.Nes(nesrun.Rom(rom))
    n.prgreg = 4
    n.apu_log = []
    call(n, 0xA000)
    return n


def call(n, addr, limit=200000):
    c = n.cpu
    c.sp = 0xFD
    c.stPushWord(0xFFF0 - 1)
    c.pc = addr
    k = 0
    while c.pc != 0xFFF0:
        n.step()
        k += 1
        if k > limit:
            raise SystemExit("the engine did not return from $%04X" % addr)


def play(rom, reqs, frames, n=None, later=()):
    """[(address, value)] set before the first frame; gives a list of each frame's [(register, value)].
    later: (frame, address, value) set before that frame."""
    n = n or engine(rom)
    out = []
    for f in range(frames):
        if f == 0:
            for a, v in reqs:
                n.ram[a] = v
        for g, a, v in later:
            if g == f:
                n.ram[a] = v
        n.apu_log = []
        call(n, 0xA003)
        out.append(list(n.apu_log))
    return out


def requests(rom, state, script):
    import __main__
    __main__.Nes, __main__.Rom = nesrun.Nes, nesrun.Rom
    import pit_test
    n = pickle.load(open(state, "rb"))
    n.finish_nmi()
    seen = []
    frame = [0]

    def hook(m):
        r = bytes(m.ram[0x380:0x386])
        if any(r):
            seen.append((frame[0], r.hex()))
    n.hooks = {0xA0FD: hook}
    for k, b in pit_test.parse(script):
        n.pad = nesrun.parse_buttons(b)
        for _ in range(k):
            n.frame()
            frame[0] += 1
    return seen


def main():
    rom, mode = sys.argv[1], sys.argv[2]
    if mode == "requests":
        for f, r in requests(rom, sys.argv[3], sys.argv[4]):
            print("%5d  %s" % (f, " ".join(r[i:i + 2] for i in range(0, 12, 2))))
    elif mode == "play":
        reqs = [(int(a, 16), int(v, 16)) for a, v in (q.split("=") for q in sys.argv[3].split(","))]
        frames = int(sys.argv[4]) if len(sys.argv) > 4 else 120
        for f, w in enumerate(play(rom, reqs, frames)):
            w = [q for q in w if q[0] != 0x4017]        # ($4017 = $C0 every frame)
            if w:
                print("%4d  %s" % (f, " ".join("%02X=%02X" % (a & 0xFF, v) for a, v in w)))
    elif mode == "cdl":
        cdl = None
        for a in range(0x380, 0x386):
            for bit in range(8):
                n = engine(rom)
                if cdl is not None:
                    n.cdl[:] = cdl
                play(rom, [(a, 1 << bit)], 400 if a < 0x384 else 900, n)
                cdl = bytes(n.cdl)
                if a < 0x385:                           # and over a song
                    n = engine(rom)
                    n.cdl[:] = cdl
                    play(rom, [(0x385, 1)], 200, n, [(20, a, 1 << bit), (60, a, 1 << bit)])
                    cdl = bytes(n.cdl)
        if os.path.exists(sys.argv[3]):
            old = open(sys.argv[3], "rb").read()
            cdl = bytes(x | y for x, y in zip(cdl, old))
        os.makedirs(os.path.dirname(sys.argv[3]) or ".", exist_ok=True)
        open(sys.argv[3], "wb").write(cdl)
        print("%d code bytes logged" % sum(1 for b in cdl if b & nesrun.CDL_CODE))


if __name__ == "__main__":
    main()
