#!/usr/bin/env python3
"""Play the same input on the NES (tools/nesrun.py) and on the ST (the test build in Hatari) from the start
of stage 1-1, and compare Pit's x, y and the camera frame by frame.

    tools/pit_test.py ext/KidIcarus.nes SCRIPT --tos etos512k.img [--frames N]

SCRIPT: lines of `<frames> <buttons>` as for nesrun (A, B, UP, DOWN, LEFT, RIGHT joined with '+', '-' for
none). The NES reads the pad one frame before it uses it, so the ST gets the script one frame later.
The NES part starts from a state saved at 1-1 (build/w1_1.pkl, made with tools/scripts/to_1_1.txt).
"""
import argparse
import os
import pickle
import struct
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import nesrun  # noqa: E402

ROOT = os.path.dirname(HERE)
ST_BITS = {"RIGHT": 0x01, "LEFT": 0x02, "DOWN": 0x04, "UP": 0x08, "B": 0x40, "A": 0x80, "SELECT": 0x20, "START": 0x10}


def parse(path):
    steps = []
    for line in open(path):
        line = line.split("#")[0].strip()
        if line:
            n, *b = line.split()
            steps.append((int(n), b[0] if b else "-"))
    return steps


def nes_state(rom, path=None):
    path = path or os.path.join(ROOT, "build", "w1_1.pkl")
    if not os.path.exists(path):
        # only a stage's start (build/wN_M.pkl) can be made here, from its own script; any other state
        # has its own tool, and a 1-1 state in its place would test the wrong area
        name = os.path.basename(path)
        script = os.path.join(HERE, "scripts", "to_%s.txt" % name[1:-4]) if name[:1] == "w" else ""
        if not (name.endswith(".pkl") and os.path.exists(script)):
            raise SystemExit("state %s is missing: make it first (tools/make_*_state.py)" % path)
        subprocess.run([sys.executable, os.path.join(HERE, "nesrun.py"), rom, "--input",
                        script, "--save", path], check=True)
    import __main__
    __main__.Nes, __main__.Rom = nesrun.Nes, nesrun.Rom
    return pickle.load(open(path, "rb"))


def run_nes(rom, steps, frames, start=None, state=None):
    global CAM_SHIFT, STAGE
    global ROOM, BOSS, FNUM, W3, LEAD_LAGS
    FCS[:] = []
    LEAD_LAGS = 0
    if state:                                   # how far up its stage the state's camera is, in lines
        n1 = nes_state(rom, state)
        STAGE = n1.ram[0x130]
        if SKY_MOTION or SKY_ENEMIES:
            if n1.ram[0xA0] != 8:
                raise SystemExit("sky tests need a sky-world state")
            n1.finish_nmi()
            STAGE = 4
            W2CAM.append(cam_x(n1))
        if SKY_MOTION:
            entry = (n1.ram[0x14], n1.ram[0x1B], n1.ram[0xFE], n1.ram[0x720], n1.ram[0x723],
                     n1.ram[0x1C], n1.ram[0x1D], n1.ram[0x1F]) == (0, 1, 1, 0xB0, 0x24, 0, 0, 0)
            before_loop = (n1.ram[0x1B] == 12 and n1.ram[0xFE] >= 0xE0
                           and n1.ram[0xC9] < 0x32 and n1.ram[0x81] == 0)
            if not (entry or before_loop):
                raise SystemExit("--sky-motion needs the sky entry state or a state just before its first loop")
        elif n1.ram[0xA0] in (3, 5, 7):         # a fortress (1-4, 2-4, 3-4: stage 3 on the ST): its room
            STAGE, ROOM = 3, n1.ram[0x46]
            FNUM = (n1.ram[0xA0] - 3) // 2
            BOSS = n1.wram[0x112F + (ROOM & 0x3F)] >= 0xF0
        elif n1.ram[0xA0] == 4:                 # World 2 (stages 4-6 on the ST): its camera goes sideways
            STAGE = 4 + n1.ram[0x130]
            W2CAM.append(cam_x(n1))
        else:                                   # World 1 or World 3 (area 6: the ST's stages 0-2 with V_W3)
            W3 = n1.ram[0xA0] == 6
            n0 = nes_state(rom, os.path.join(ROOT, "build", "w%d_%d.pkl" % (3 if W3 else 1, STAGE + 1)))
            CAM_SHIFT = (n0.ram[0x1A] * 240 + n0.ram[0xFD]) - (n1.ram[0x1A] * 240 + n1.ram[0xFD])
    nes = nes_state(rom, state)
    nes.finish_nmi()                            # a whole frame's state, not one cut in the middle of its logic
    if start:
        nes.ram[0x723], nes.ram[0x720] = start
    for a, v in POKES:
        nes.ram[a] = v
    if SKY_MOTION and (any(nes.ram[a] for a in (0x1C, 0x1D, 0x1F))
                       or any(nes.ram[a] & 0x80 for a in (0x739, 0x73D))):
        raise SystemExit("--sky-motion needs zero initial speeds, no shot timer and no flying arrows")
    if STAGE >= 4:                              # World 2: the slots start empty (but for what --poke put
        poked = set(a for a, v in POKES)        # there; the item's too: 751=80 has it run)
        hooks_extra = {}
        if not SKY_ENEMIES:
            for a in list(range(0x740, 0x7F8)):
                if a not in poked:
                    nes.ram[a] = 0
            for a in range(0x740, 0x7F8, 4):
                if a not in poked:
                    nes.ram[a] = 0xF8
        if SKY_MOTION:
            def skip_objects(m):
                m.cpu.pc = (m.cpu.stPopWord() + 1) & 0xFFFF
            hooks_extra = dict.fromkeys((0xA79B, 0xA1FD, 0xA637), skip_objects)
    else:
        hooks_extra = {}
    if STAGE == 3 and NO_ENEMIES:               # the fortress's enemies left out on both
        for a in list(range(0x7C0, 0x7E0)) + list(range(0x7A0, 0x7C0)) + list(range(0x760, 0x7A0)):
            nes.ram[a] = 0
        for a in range(0x760, 0x7E0, 16):
            nes.ram[a] = 0xF8
    fc0 = nes.ram[0x14]
    global START_STATE
    START_STATE = (list(nes.ram[0x7C0:0x7E0]) + [nes.ram[0x40], nes.ram[0xA6], nes.ram[0x728], nes.ram[0x14A]]
                   + list(nes.ram[0x7A0:0x7C0]) + [nes.ram[0x15]] + list(nes.ram[0x760:0x7A0]) + list(nes.ram[0x7F0:0x7F4]) + list(nes.ram[0x131:0x137]) + list(nes.ram[0x14E:0x152])
                   + list(nes.ram[0x13E:0x144]) + [nes.ram[0xA5], nes.ram[0x152], nes.ram[0xAA]]
                   + [nes.ram[0x4E0], nes.ram[0x4E1], nes.ram[0x6F]]
                   + [nes.ram[0x3C], nes.ram[0x156], nes.ram[0x13D], nes.ram[0x724], nes.ram[0x6B]]
                   + list(nes.ram[0x4E2:0x4E7]) + [nes.ram[0x106], nes.ram[0x105]]
                   + [nes.ram[0x4EB], nes.ram[0x3A]]
                   + list(nes.ram[0x750:0x754]) + [nes.ram[0xA1], nes.ram[0x3E], nes.ram[0x41]]
                   + list(nes.ram[0x750:0x760]) + [nes.ram[0xEF], nes.ram[0xF0], nes.ram[0xC9],
                                                    nes.ram[0x81], nes.ram[0x7C5], nes.ram[0x7C6], nes.ram[0xAB],
                                                    nes.ram[0x76], nes.ram[0x77]])
    out = []
    ray_random = [0]
    if SKY_ENEMIES:
        RAY_RNG.clear()
    prev_rng = nes.ram[0x26]                    # a frame's logic uses $26 as the frame before left it
    prev_ef = nes.ram[0xEF]
    cam0 = None
    global LAGS
    LAGS = 0
    last_fc = nes.ram[0x14]
    req = [0] * 6                               # what the game asks of the sound engine: $0380-$0385 as the
                                                # engine finds them in the NMI (the fixed bank's jsr $A003)
    def sound_hook(m):
        for k in range(6):
            if m.ram[0x380 + k]:
                req[k] = m.ram[0x380 + k]

    def medusa_random_hook(m):
        ray_random[0] = m.ram[0x26]

    nes.hooks = dict(hooks_extra)
    nes.hooks[0xC85E] = sound_hook
    if SKY_ENEMIES:
        nes.hooks[0xAC97] = medusa_random_hook
    for n, b in steps:
        nes.pad = nesrun.parse_buttons(b)
        for _ in range(n):
            frame_fc = (nes.ram[0x15] << 8) | nes.ram[0x14]
            ray_random[0] = 0
            nes.frame()
            if nes.ram[0x14] == last_fc:        # a lag frame: the NES did not finish its logic in time
                LAGS += 1
                if not FCS:                     # before the first finished frame: its input is used all
                    LEAD_LAGS += 1              # the same, so the ST's script starts that much later
                continue
            last_fc = nes.ram[0x14]
            if FILM:                            # --film: each finished frame's picture
                nes.render(os.path.join(FILM, "nes_%05d.png" % len(FCS)))
            FCS.append(frame_fc)
            PADS.append(b)                      # the pad of each frame the NES finished (the fortress's input)
            fd = nes.ram[0xFD] + nes.ram[0x1A] * 240     # $FD counts 239-0 in each screen, $1A the screens
            if STAGE >= 4:
                fd = cam_x(nes)
            if cam0 is None:
                cam0 = fd
            arr = tuple(nes.ram[0x738 + i] for i in range(8))
            en = tuple(nes.ram[0x7C0 + 8 * k + i] for k in range(4) for i in range(4))
            if STAGE == 3:                      # the fortress: its slots 4-7 (and 0-3 as g2)
                en = tuple(nes.ram[0x7A0 + 16 * k + i] for k in range(4) for i in range(4))
            extra = (nes.ram[0xA6], nes.ram[0x728], nes.ram[0x14A] | nes.ram[0x14B] << 8)
            flk = tuple(nes.ram[0x7A0 + 8 * k + i] for k in range(4) for i in range(4))
            if BOSS:                            # the boss's room: the second fireball, the boss, his burst
                en = en[:8] + (0,) * 8          # (the NES keeps the burst's pieces in $07C4 on)
                flk = tuple(nes.ram[0x7A8:0x7AC]) + tuple(nes.ram[0x7B8:0x7C0]) + (
                    nes.ram[0x174], nes.ram[0x6B], nes.ram[0x7CD], nes.ram[0x7C6])
                if FNUM == 1:                   # World 2's: his head ($0750), three pieces of body while he
                    alive = nes.ram[0x751] & 7 == 1     # lives (the burst uses their bytes), rounds, health
                    flk = tuple(nes.ram[a] for a in (0x750, 0x751, 0x753, 0x757, 0x75E, 0x75F, 0x756, 0x75C)) + (
                        tuple(nes.ram[a] for a in (0x7A9, 0x7AA, 0x7B9, 0x7BA, 0x7C9, 0x7CA)) if alive
                        else (0,) * 6) + (nes.ram[0x174], nes.ram[0x6B])
                    if not alive:
                        en = (0,) * 16
                if FNUM == 2:                   # Pandora: her flash ($07A8-$07AB), rounds and health (the
                    flk = tuple(nes.ram[0x7A8:0x7AC]) + (0,) * 8 + (nes.ram[0x174], nes.ram[0x6B], 0, 0)
            group_bytes = 16 if SKY_ENEMIES else 4
            g2 = tuple(nes.ram[0x760 + 16 * k + i] for k in range(4) for i in range(group_bytes))
            sc = tuple(nes.ram[0x131:0x137])
            fl = tuple(nes.ram[0x740 + i] for i in range(16))
            item = tuple(nes.ram[0x750:0x754]) + (nes.ram[0x14F], nes.ram[0x3E])    # the stage's item, the
            out.append((nes.ram[0x723], nes.ram[0x720], fd, arr, en, extra, flk, g2, sc, fl, tuple(req), item,
                        nes.ram[0xC9], tuple(nes.ram[0x7F0:0x7F4]), nes.ram[0x81], nes.ram[0x7C5],
                        nes.ram[0x7C6], nes.ram[0xAB], tuple(nes.ram[0x7C4:0x7CC])))
            if SKY_ENEMIES:
                out[-1] += tuple(nes.ram[a] for a in (0x1E, 0x1C, 0x1F, 0x728, 0xA6))
            req[:] = [0] * 6
            RNG.append(prev_rng)
            if SKY_ENEMIES:
                RAY_RNG.append(ray_random[0])
            EFS.append(prev_ef)                 # ($EF too: the engine changes it after the frame's logic)
            prev_rng = nes.ram[0x26]
            prev_ef = nes.ram[0xEF]
    return fc0, out[:frames]


def cam_x(m):
    """World 2's camera: the world x at the picture's left edge ($1B:$FE starts at $0101)."""
    return ((m.ram[0x1B] << 8) | m.ram[0xFE]) - 0x100


CAM_SHIFT = None
W2CAM = []                                      # World 2: the camera of the state the test starts from
ROOM = None
BOSS = False                                    # the fortress's room is the boss's
FNUM = 0                                        # which fortress (World 2's: 1)
W3 = False                                      # World 3's stages
PADS = []
POKES = []                                      # (address, value) put into the NES's RAM at the start
LAGS = 0
LEAD_LAGS = 0                                   # lag frames before the NES's first finished frame
STAGE = 0
NO_ENEMIES = False                              # --no-enemies: the fortress's left out
SKY_MOTION = False                              # sky check build: flight and arrows without enemies
SKY_ENEMIES = False                             # compare the sky enemies as well as flight
RNG = []                                        # the NES's $26 each frame, for the test build
RAY_RNG = []                                    # the value returned by Medusa's $AC93 call, when it occurs
EFS = []                                        # and its $EF (the sound code's random bits)
FCS = []                                        # the NES's 16-bit frame counter for each completed frame
FILM = None                                     # --film DIR: the pictures for tools/side_by_side.py


def run_st(rom, steps, frames, tos, fc0, start=None, avi=None):
    build = os.path.join(ROOT, "atari_st", "build", "test")
    os.makedirs(build, exist_ok=True)
    L = ["TEST_FRAMES = %d" % frames, "TEST_FC0 = %d" % fc0,
         "test_start:", "        .byte " + ",".join("%d" % v for v in START_STATE), "        .even",
         "test_rng:", "        .byte " + ",".join("%d" % v for v in (RNG[:frames] or [0])), "        .even",
         "test_ef:", "        .byte " + ",".join("%d" % v for v in (EFS[:frames] or [0])), "        .even",
         "test_fc:", "        .word " + ",".join("%d" % v for v in (FCS[:frames] or [fc0])), "        .even",
         "test_input:", "        .word 1,0"]
    if SKY_ENEMIES:
        L.insert(0, "test_ray_rng:")
        L.insert(1, "        .byte " + ",".join("%d" % v for v in (RAY_RNG[:frames] or [0])))
        L.insert(2, "        .even")
        L.insert(0, "TEST_SKY_ENEMIES = 1")
    elif SKY_MOTION:
        L.insert(0, "TEST_SKY_MOTION = 1")
    if start:
        L = ["TEST_PX0 = %d" % start[0], "TEST_PY0 = %d" % start[1]] + L
    if CAM_SHIFT is not None:
        L = ["TEST_CAM = S%d_CAM0 - %d" % (STAGE + 1 + (3 if W3 else 0), CAM_SHIFT)] + L
    if W2CAM:
        L = ["TEST_CX = %d" % W2CAM[0]] + L
    if (SKY_MOTION or SKY_ENEMIES) and W2CAM[0] >= 0xBE0:
        L = ["TEST_SKY_LATER = 1"] + L
    if ROOM is not None:
        L = ["TEST_ROOM = %d" % ROOM] + L
    if FNUM:
        L = ["TEST_FNUM = %d" % FNUM] + L
    if (STAGE >= 3 or W3) and steps:           # (World 2 and World 3 too)                    # the fortress reads the pad before its logic (bank 5's NMI):
        steps = [(1, b) for b in PADS[:frames]]     # each frame the NES finished takes that frame's input,
                                                    # lag frames none (the state's first frame is one)
    else:
        skip = LEAD_LAGS                            # the input the NES took in lag frames before its first
        trimmed = []                                # finished frame
        for n, b in steps:
            k = min(n, skip)
            skip -= k
            if n - k:
                trimmed.append((n - k, b))
        steps = trimmed
    for n, b in steps:
        v = 0
        if b != "-":
            for k in b.upper().split("+"):
                v |= ST_BITS.get(k, 0)
        L.append("        .word %d,%d" % (n, v))
    L.append("        .word 0")
    open(os.path.join(build, "test_input.s"), "w").write("\n".join(L) + "\n")
    subprocess.run(["make", "-s", "-C", os.path.join(ROOT, "atari_st"), "test"]
                   + (["START_STAGE=%d" % STAGE] if STAGE else []) + (["START_W3=1"] if W3 else [])
                   + (["START_SKY=1"] if SKY_MOTION or SKY_ENEMIES else []), check=True)
    hd = tempfile.mkdtemp()
    import shutil
    shutil.copy(os.path.join(build, "TEST.PRG"), os.path.join(hd, "TEST.PRG"))
    env = dict(os.environ, SDL_VIDEODRIVER="dummy", SDL_AUDIODRIVER="dummy")
    vbls = 600 + frames * 2
    machine = {"st1mb": "megast", "ste": "ste"}.get(os.environ.get("TARGET", ""), "st")   # TARGET: the build's machine
    subprocess.run(["hatari", "--confirm-quit", "false", "--tos", tos, "--machine", machine, "--memsize", "2" if os.environ.get("TARGET", "st512") != "st512" else "1",
                    "--harddrive", hd, "--gemdos-drive", "C", "--auto", "C:\\TEST.PRG",
                    "--fast-forward", "false" if avi else "true", "--sound", "off", "--run-vbls", str(vbls)]
                   + (["--avirecord", "--avi-file", avi, "--frameskips", "0"] if avi else []),
                   env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=600)
    if os.path.exists(os.path.join(hd, "PROF.BIN")):          # PROF=4: kept as build/PROF.BIN
        shutil.copy(os.path.join(hd, "PROF.BIN"), os.path.join(ROOT, "build", "PROF.BIN"))
    log = os.path.join(hd, "PITLOG.BIN")
    if not os.path.exists(log):
        raise SystemExit("the ST test wrote no log (did it run? is --tos right?)")
    d = open(log, "rb").read()
    record_format = ">4H8B16B2BH16B16B6B16B6B8B4B4B"
    if SKY_ENEMIES:
        record_format = ">4H8B16B2BH16B64B6B16B6B8B4B4B8B5H"
    record_size = struct.calcsize(record_format)
    return [struct.unpack(record_format, d[i:i + record_size])
            for i in range(0, len(d), record_size)]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("rom")
    ap.add_argument("script")
    ap.add_argument("--tos", required=True)
    ap.add_argument("--frames", type=int, default=0)
    ap.add_argument("--start", help="Pit's x,y at the start (decimal), on both machines")
    ap.add_argument("--avi", help="also record the ST run to this AVI file (every frame: the run is not fast-forwarded)")
    ap.add_argument("--state", help="start the NES from this saved state (in World 1) instead of 1-1's start; "
                    "the ST gets its stage, camera, Pit and enemies (build/w1_N.pkl must hold stage 1-N's start: "
                    "tools/scripts/to_1_1.txt, to_1_2.txt)")
    ap.add_argument("--poke", help="ADDR=VAL,... (hex) into the NES's RAM at the start, e.g. 150=1 for a "
                    "feather; the ST gets Pit's items ($014E-$0151) from it")
    ap.add_argument("--film", help="keep the NES's picture of every finished frame, the ST's run (st.avi) and "
                    "its frames' VBLs in this folder, for tools/side_by_side.py")
    ap.add_argument("--no-enemies", action="store_true", help="the fortress: its enemies cleared on both")
    ap.add_argument("--sky-motion", action="store_true",
                    help="compare the experimental sky flight build with enemies disabled")
    ap.add_argument("--sky-enemies", action="store_true",
                    help="compare sky-world enemies from a saved sky-world state")
    args = ap.parse_args()
    global NO_ENEMIES, SKY_MOTION, SKY_ENEMIES, FILM
    NO_ENEMIES = args.no_enemies
    if args.film:
        FILM = args.film
        os.makedirs(FILM, exist_ok=True)
        args.avi = os.path.join(FILM, "st.avi")
    SKY_MOTION = args.sky_motion
    SKY_ENEMIES = args.sky_enemies
    if SKY_MOTION and not args.state:
        ap.error("--sky-motion requires a sky-world --state")
    if SKY_ENEMIES and not args.state:
        ap.error("--sky-enemies requires a sky-world --state")
    if args.poke:
        POKES.extend((int(a, 16), int(v, 16)) for a, v in (p.split("=") for p in args.poke.split(",")))
    steps = parse(args.script)
    total = sum(n for n, _ in steps)
    frames = args.frames or total
    start = tuple(int(v) for v in args.start.split(",")) if args.start else None
    if args.state and not start:
        n = nes_state(args.rom, args.state)
        if SKY_MOTION or SKY_ENEMIES:
            n.finish_nmi()
        start = (n.ram[0x723], n.ram[0x720])
    fc0, nes = run_nes(args.rom, steps, frames, start, args.state)
    if SKY_MOTION or SKY_ENEMIES:
        frames = len(nes)
        if not frames:
            raise SystemExit("no completed NES frames to compare")
    st = run_st(args.rom, steps, frames, args.tos, fc0, start, args.avi)
    if FILM:
        open(os.path.join(FILM, "st_vbl.txt"), "w").write("\n".join(str(r[3]) for r in st) + "\n")
    if (SKY_MOTION or SKY_ENEMIES) and len(st) != len(nes):
        raise SystemExit("frame log length mismatch: NES %d, ST %d" % (len(nes), len(st)))
    cam_nes0 = nes[0][2]
    cam_st0 = st[0][2]
    bad = 0
    snd_bad = []
    for i, (a, b) in enumerate(zip(nes, st)):
        nx, ny, nfd, narr, nen, nextra, nflk, ng2, nsc, nfl, nreq, nitem, nskykill, nskyshot, \
            nskystate, nskyhp1, nskyhp2, nskyend, nskyboss, *nsky_pit = a
        shift = 48 if SKY_ENEMIES else 0
        sitem = b[91 + shift:97 + shift]
        def item(v):         # the item when it is there (flags' low bits), else only its flags; hammers, timer
            return (v[:4] if v[1] & 15 else v[1], v[4], v[5]) if STAGE != 3 else v[4]
        sx, sy, scam, vbl = b[:4]
        sarr = b[4:12]
        sen = b[12:28]
        sextra = b[28:31]
        sflk = b[31:47]
        if BOSS:
            sen = sen[:8] + (0,) * 8
            if FNUM == 1 and nflk[1] & 7 != 1:
                sen = (0,) * 16
            if FNUM == 2:
                sflk = sflk[:4] + (0,) * 8 + sflk[12:14] + (0, 0)
        sg2 = b[47:63 + shift]
        ssc = tuple(b[63 + shift:69 + shift])
        sfl = b[69 + shift:85 + shift]
        sreq = tuple(b[85 + shift:91 + shift])
        sskykill = b[97 + shift]
        sskyshot = b[99 + shift:103 + shift]
        sskystate, sskyhp1, sskyhp2, sskyend = b[103 + shift:107 + shift]
        sskyboss = b[107 + shift:115 + shift]
        ssky_pit = b[115 + shift:125 + shift]
        if nreq != sreq:
            snd_bad.append((i, nreq, sreq))
        # camera: NES FD/$1A count down as the ST's world line does
        dn = (cam_nes0 - nfd) if nfd <= cam_nes0 else None
        ds = cam_st0 - scam
        if STAGE >= 4:                          # (World 2: the camera's x itself)
            dn, ds = -nfd, -scam
        def arrows(arr):     # (y, x) of each arrow (flame, crystal) in flight
            return [(arr[k], arr[k + 3]) if arr[k + 1] & 0x80 else None for k in range(0, len(arr), 4)]
        def enemies(en):     # (y, flags, x) of the walkers in use
            return [(en[k], en[k + 1], en[k + 3]) if en[k + 1] else None for k in range(0, 16, 4)]
        def sky_slots(en):
            return [tuple(en[k:k + 16]) for k in range(0, 64, 16)]
        if SKY_MOTION:
            same = nx == sx and ny == sy and (dn is None or dn == ds)
        else:
            same = (nx == sx and ny == sy and (dn is None or dn == ds) and arrows(narr) == arrows(sarr)
                    and arrows(nfl) == arrows(sfl)
                    and enemies(nen) == enemies(sen)
                    and (sky_slots(ng2) == sky_slots(sg2) if SKY_ENEMIES else enemies(ng2) == enemies(sg2))
                    and (enemies(nflk) == enemies(sflk) if STAGE != 3 else not BOSS or tuple(nflk) == tuple(sflk))
                    and tuple(nextra) == tuple(sextra) and tuple(nsc) == ssc and item(nitem) == item(sitem)
                    and (not SKY_ENEMIES or (nskykill == sskykill and nskyshot == sskyshot
                                             and (nskystate, nskyhp1, nskyhp2, nskyend)
                                             == (sskystate, sskyhp1, sskyhp2, sskyend)
                                             and tuple(nskyboss) == tuple(sskyboss)
                                             and tuple(nsky_pit) == tuple(ssky_pit))))
        if os.environ.get("SHOWF") and int(os.environ["SHOWF"]) - 4 <= i <= int(os.environ["SHOWF"]):
            print("frame %4d  NES %s %s %s  ST %s %s %s" % (i, nx, ny, tuple(nextra), sx, sy, tuple(sextra)))
        if not same:
            bad += 1
            if bad <= 15:
                if SKY_ENEMIES and sky_slots(ng2) != sky_slots(sg2):
                    for slot, (nslot, sslot) in enumerate(zip(sky_slots(ng2), sky_slots(sg2))):
                        if nslot != sslot:
                            print("frame %4d  sky group slot %d: NES %s  ST %s" %
                                  (i, slot, nslot, sslot))
                if BOSS and tuple(nflk) != tuple(sflk):
                    print("frame %4d  the boss: NES %s\n                       ST  %s" % (i, tuple(nflk), tuple(sflk)))
                if item(nitem) != item(sitem):
                    print("frame %4d  item, hammers, timer: NES %s  ST %s" % (i, nitem, tuple(sitem)))
                if SKY_ENEMIES and nskykill != sskykill:
                    print("frame %4d  sky kills: NES %d  ST %d" % (i, nskykill, sskykill))
                if SKY_ENEMIES and nskyshot != sskyshot:
                    print("frame %4d  sky shot: NES %s  ST %s" % (i, nskyshot, tuple(sskyshot)))
                if SKY_ENEMIES and (nskystate, nskyhp1, nskyhp2, nskyend) \
                        != (sskystate, sskyhp1, sskyhp2, sskyend):
                    print("frame %4d  sky boss state/health/end: NES %s  ST %s" %
                          (i, (nskystate, nskyhp1, nskyhp2, nskyend),
                           (sskystate, sskyhp1, sskyhp2, sskyend)))
                if SKY_ENEMIES and tuple(nskyboss) != tuple(sskyboss):
                    print("frame %4d  sky boss slot: NES %s  ST %s" %
                          (i, nskyboss, tuple(sskyboss)))
                if SKY_ENEMIES and tuple(nsky_pit) != tuple(ssky_pit):
                    print("frame %4d  sky Pit state/speed/arrow-wait/invulnerability/health: NES %s  ST %s" %
                          (i, tuple(nsky_pit), tuple(ssky_pit)))
                print("frame %4d  NES x %3d y %3d cam -%d %s %s %s %s %s fl %s\n            ST  x %3d y %3d cam -%d %s %s %s %s %s fl %s"
                      % (i, nx, ny, dn or 0, arrows(narr), enemies(nen), nextra, enemies(nflk), str(enemies(ng2)) + " score/skill %s" % (nsc,), arrows(nfl),
                         sx, sy, ds, arrows(sarr), enemies(sen), sextra, enemies(sflk), str(enemies(sg2)) + " score/skill %s" % (ssc,), arrows(sfl)))
    vbl = [b[3] for b in st]
    slow = ((vbl[-1] - vbl[0]) & 0xFFFF) - (len(vbl) - 1)    # VBLs more than frames: frames lost
    late = [i for i in range(1, len(vbl)) if (vbl[i] - vbl[i - 1]) & 0xFFFF > 1]
    if late:
        print("frames that took more than a VBL:", " ".join(str(i) for i in late[:40]) + (" ..." if len(late) > 40 else ""))
    if LAGS:
        print("the NES lagged %d frames (left out of the comparison)" % LAGS)
    for i, nreq, sreq in snd_bad[:12]:
        print("frame %4d  sound requests ($0380-$0385)  NES %s  ST %s" % (i, bytes(nreq).hex(" "), bytes(sreq).hex(" ")))
    asked = sum(1 for a in nes if any(a[10]))
    print("%d frames compared, %d differ; %d frames were lost (took more than a VBL); sound: %d frames with "
          "requests, %d differ" % (min(len(nes), len(st)), bad, slow, asked, len(snd_bad)))
    sys.exit(1 if bad or snd_bad else 0)


if __name__ == "__main__":
    main()
