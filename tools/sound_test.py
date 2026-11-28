#!/usr/bin/env python3
"""The ST's sound engine against the NES's: the same request, frame by frame.

  tools/sound_test.py ROM TOS 385=01 [FRAMES] [AT2 384=04]

Builds a check build (--defsym SNDTEST=1: the engine alone, what it writes to the NES's sound registers
and to the YM logged to C:\\SND.BIN), runs it in Hatari, runs the NES's engine on the same request
(tools/sound_nes.py), and compares each frame's register writes; the YM's values are compared with
tools/sound_model.py's on the NES's writes.
"""
import os
import subprocess
import sys
import tempfile
import shutil

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import sound_nes  # noqa: E402
import sound_model  # noqa: E402

ROOT = os.path.dirname(HERE)


def st_run(tos, req, val, frames, at2=None, req2=0, val2=0):
    d = os.path.join(ROOT, "atari_st")
    b = os.path.join(d, "build", "snd")
    os.makedirs(b, exist_ok=True)
    syms = ["--defsym", "SNDTEST=1", "--defsym", "SNDREQ=%d" % (req - 0x380), "--defsym", "SNDVAL=%d" % val,
            "--defsym", "SNDFRAMES=%d" % frames]
    if at2 is not None:
        syms += ["--defsym", "SNDAT2=%d" % at2, "--defsym", "SNDREQ2=%d" % (req2 - 0x380), "--defsym", "SNDVAL2=%d" % val2]
    subprocess.run(["m68k-linux-gnu-as", "-m68000", "-I", "build/generated", "-I", "src"] + syms +
                   ["-o", "build/snd/s.o", "src/main.s"], cwd=d, check=True)
    subprocess.run(["m68k-linux-gnu-ld", "-T", "link.ld", "-nostdlib", "-e", "_start", "-o", "build/snd/s.elf",
                    "build/snd/s.o"], cwd=d, check=True)
    subprocess.run(["m68k-linux-gnu-objcopy", "-O", "binary", "build/snd/s.elf", "build/snd/s.bin"], cwd=d, check=True)
    subprocess.run([sys.executable, "tools/make_prg.py", "build/snd/s.bin", "build/snd/SND.PRG"], cwd=d, check=True,
                   stdout=subprocess.DEVNULL)
    hd = tempfile.mkdtemp()
    shutil.copy(os.path.join(b, "SND.PRG"), os.path.join(hd, "SND.PRG"))
    env = dict(os.environ, SDL_VIDEODRIVER="dummy", SDL_AUDIODRIVER="dummy")
    subprocess.run(["hatari", "--confirm-quit", "false", "--tos", tos, "--machine", "st", "--memsize", "1",
                    "--harddrive", hd, "--gemdos-drive", "C", "--auto", "C:\\SND.PRG", "--fast-forward", "true",
                    "--sound", "off", "--run-vbls", str(900 + frames // 8)],
                   env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=600)
    log = os.path.join(hd, "SND.BIN")
    if not os.path.exists(log):
        raise SystemExit("the ST wrote no log")
    data = open(log, "rb").read()
    out, i = [], 0
    while i < len(data):
        assert data[i] == 0xFE, "log out of step at %d" % i
        i += 1
        w = []
        while data[i] != 0xFD:
            w.append((0x4000 + data[i], data[i + 1]))
            i += 2
        out.append((w, list(data[i + 1:i + 12])))
        i += 12
    return out


def main():
    rom, tos = sys.argv[1], sys.argv[2]
    req, val = (int(v, 16) for v in sys.argv[3].split("="))
    frames = int(sys.argv[4]) if len(sys.argv) > 4 else 600
    later, at2, req2, val2 = [], None, 0, 0
    if len(sys.argv) > 6:
        at2 = int(sys.argv[5])
        req2, val2 = (int(v, 16) for v in sys.argv[6].split("="))
        later = [(at2, req2, val2)]
    nes = sound_nes.play(rom, [(req, val)], frames, later=later)
    nes = [[q for q in w if q[0] not in (0x4017, 0x4010, 0x4011, 0x4015)] for w in nes]
    ym = sound_model.ym_frames(nes)
    st = st_run(tos, req, val, frames, at2, req2, val2)
    bad = badym = 0
    for f in range(min(len(nes), len(st))):
        if nes[f] != st[f][0]:
            bad += 1
            if bad <= 6:
                fmt = lambda w: " ".join("%02X=%02X" % (a & 0xFF, v) for a, v in w)
                print("frame %4d  NES %s\n            ST  %s" % (f, fmt(nes[f]), fmt(st[f][0])))
        elif ym[f] != st[f][1]:
            badym += 1
            if badym <= 6:
                print("frame %4d  YM model %s\n            ST       %s" % (f, ym[f], st[f][1]))
    unseen = sound_model.Env.unseen
    if unseen:
        print("%d times a level was used that the ST's envelope has not kept (see tools/sound_model.py)" % unseen)
    print("%d frames compared: %d differ in the NES's registers, %d more in the YM's" % (min(len(nes), len(st)), bad, badym))
    sys.exit(1 if bad or badym or unseen else 0)


if __name__ == "__main__":
    main()
