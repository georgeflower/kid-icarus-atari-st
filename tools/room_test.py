#!/usr/bin/env python3
"""A chamber on the NES and on a check build of the ST, compared frame by frame.

    tools/room_test.py DOOR IDLE SCRIPT [FRAMES [RNG]]       (environment: TOS, CHAMST, FCADJ, AVI)

The NES starts from build/w1_roomDOOR.pkl (tools/make_room_state.py); the ST check build
(--defsym CHAMBERTEST=DOOR) opens the same chamber at once, idles IDLE room frames (as many as the state has
had), then both play the pad of tools/scripts/SCRIPT.py (pad(frame) in the ST's pad bits). The NES's random
byte, as it was when the room's code read it, is given to the ST frame by frame (it changes while the NES
waits for its NMI, so it cannot be worked out). Logged: Pit's y and x, the hearts, the pots' flags and
timers, and the enemies' y, flags and x.
"""
import importlib, os, pickle, subprocess, sys, tempfile
HD = os.environ.get('HD', '/tmp/hpw')
os.makedirs(HD, exist_ok=True)
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT + '/tools'); sys.path.insert(0, ROOT + '/tools/scripts')
import nesrun, __main__
__main__.Nes, __main__.Rom = nesrun.Nes, nesrun.Rom
door, idle, script = int(sys.argv[1], 16), int(sys.argv[2]), sys.argv[3]
frames = int(sys.argv[4]) if len(sys.argv) > 4 else 900
pad = importlib.import_module(script).pad
B = {0x01: 'RIGHT', 0x02: 'LEFT', 0x40: 'B', 0x80: 'A', 0x81: 'RIGHT+A', 0x08: 'UP', 0x04: 'DOWN', 0x42: 'LEFT+B', 0x41: 'RIGHT+B'}

HEARTS = int(os.environ.get('HEARTS', '50'))
SHOP = door in (0x25, 0x26)
GOD = door in (0x23, 0x24)                      # the training room and the god's chamber
SKILL = int(os.environ.get('SKILL', '0'))
HEALTH = int(os.environ.get('HEALTH', '0'))     # Pit's health at the start (with five cells)       # skill at the start (the god's gift wants 10,000)
CARD = int(os.environ.get('CARD', '0'))         # the card (the black market's credit)
used = []
_orig = nesrun.Nes.step
def _step(self):
    if self.cpu.pc in (0x8827,) and self.bank_of(self.cpu.pc) == 6:
        used.append(self.ram[0x26])
    _orig(self)
nesrun.Nes.step = _step

def nes_run():
    n = pickle.load(open(os.environ.get('STATE') or ROOT + '/build/w1_room%02x.pkl' % door, 'rb'))
    n.ram[0x14A] = HEARTS & 255; n.ram[0x14B] = HEARTS >> 8
    if CARD:
        n.ram[0x14E] = 1
    if HEALTH:
        n.ram[0xA6], n.ram[0xAA] = HEALTH, 4
    global SKILL
    if not SKILL and os.environ.get('STATE'):
        SKILL = n.ram[0x134] | n.ram[0x135] << 8 | n.ram[0x136] << 16
    if SKILL:
        n.ram[0x134], n.ram[0x135], n.ram[0x136] = SKILL & 255, SKILL >> 8 & 255, SKILL >> 16
    global KIND
    KIND = n.ram[0x4EB]
    fc = n.ram[0x14]
    out, rng = [], []
    req = [0] * 6                               # what the room asks of the sound engine ($0380-$0385), as
                                                # the engine finds it in the NMI (the fixed bank's jsr $A003)
    def sound_hook(m):
        for k in range(6):
            if m.ram[0x380 + k]:
                req[k] = m.ram[0x380 + k]
    n.hooks = {0xC85E: sound_hook}
    for f in range(frames):
        p = pad(f); n.pad = nesrun.parse_buttons(B[p]) if p else 0
        n.frame()
        if n.ram[0x3A] not in ((8, 9, 10, 11, 12) if door == 0x23 else (8, 9) if door == 0x27 else (8, 9, 10)):
            break
        rng.append(used[-1] if used else n.ram[0x26]); used.clear()
        rec = [n.ram[0x720], n.ram[0x723], n.ram[0x14A]]
        if SHOP:                # state, timer, text, its place, items, prices, feathers, bottles, hearts' high byte,
            rec += [n.ram[a] for a in (0x3A, 0x724, 0x4E2, 0x4E4, 0x771, 0x781, 0x791, 0x4F1, 0x4F2, 0x4F3,
                                       0x150, 0x151, 0x14B, 0x4EC, 0x70, 0x71)]    # price row, haggling
        elif GOD:               # state, timer, text, its place, items, time left, weapons, strength, hearts' high
            rec += [n.ram[a] for a in (0x3A, 0x724, 0x4E2, 0x4E4, 0x771, 0x781, 0x791, 0x726, 0x13E, 0x13F,
                                       0x140, 0x152, 0x14B, 0x727, 0x137, 0x787)]  # byte, a gift, gift had, an arrow's y
        for i in range(8 if not (SHOP or GOD) else 0):
            s = 0x760 + 16 * i
            rec += [n.ram[s + 1], n.ram[s + 2]] if door < 0x22 else [n.ram[0xA6] if door == 0x27 and i == 0 else 0, 0]
        for i in range(8):
            s = 0x760 + 16 * i
            rec += [n.ram[s], n.ram[s + 1], n.ram[s + 3]] if door in (0x22, 0x23) or ((SHOP or GOD) and i < 4) else [0, 0, 0]
        out.append(rec + req)
        req[:] = [0] * 6
    return out, rng, fc

nes, rng, fc = nes_run()
open(ROOT + '/atari_st/build/generated/champad.s', 'w').write(
    '\n'.join('        .byte ' + ','.join(str(pad(f)) for f in range(i, min(i + 32, frames))) for i in range(0, frames, 32)) + '\n')
open(ROOT + '/atari_st/build/generated/chamrng.s', 'w').write(
    '\n'.join('        .byte ' + ','.join(str(v) for v in rng[i:i + 32]) for i in range(0, len(rng), 32)) + '\n')
d = ROOT + '/atari_st'
syms = ['--defsym', 'CHAMBERTEST=%d' % door, '--defsym', 'CHAMIDLE=%d' % idle,
        '--defsym', 'CHAMFC=%d' % ((fc - idle + int(os.environ.get('FCADJ', '0'))) & 255), '--defsym', 'CHAMRNGTAB=1', '--defsym', 'CHAMSCRIPT=1',
        '--defsym', 'CHAMEND=%d' % min(2700, frames + idle + 4)]
syms += ['--defsym', 'CHAMHEARTS=%d' % HEARTS] + (['--defsym', 'CHAMCARD=1'] if CARD else []) + (['--defsym', 'CHAMSKILL=%d' % SKILL] if SKILL else []) + (['--defsym', 'CHAMHEALTH=%d' % HEALTH] if HEALTH else [])
if SHOP:
    syms += ['--defsym', 'CHAMKIND=%d' % KIND]
if len(sys.argv) > 5:
    syms += ['--defsym', 'CHAMRNG=%s' % sys.argv[5]]
if pickle.load(open(os.environ.get('STATE') or ROOT + '/build/w1_room%02x.pkl' % door, 'rb')).ram[0xA0] == 6:
    # a World 3 room (its tables and rooms: V_W3)
    syms += ['--defsym', 'TEST_W3=1']
if os.environ.get('CHAMST'):
    syms += ['--defsym', 'CHAMST=%s' % os.environ['CHAMST']]
T_ = os.environ.get('TARGET', 'st512')    # the machine, as the Makefile's TARGET
syms += {'st1m': ['--defsym', 'MEM1M=1'], 'st1mb': ['--defsym', 'MEM1M=1', '--defsym', 'BLIT=1'],
         'ste': ['--defsym', 'MEM1M=1', '--defsym', 'BLIT=1', '--defsym', 'STE=1']}.get(T_, [])
B_ = 'build/pw'
subprocess.run(['m68k-linux-gnu-as', '-m68000', '-I', 'build/generated', '-I', 'src'] + syms +
               ['-o', B_ + '/h.o', 'src/main.s'], cwd=d, check=True)
subprocess.run(['m68k-linux-gnu-ld', '-T', 'link.ld', '-nostdlib', '-e', '_start', '-o', B_ + '/h.elf', B_ + '/h.o'], cwd=d, check=True)
subprocess.run(['m68k-linux-gnu-objcopy', '-O', 'binary', B_ + '/h.elf', B_ + '/h.bin'], cwd=d, check=True)
subprocess.run(['python3', 'tools/make_prg.py', B_ + '/h.bin', HD + '/CHAM.PRG'], cwd=d, check=True, stdout=subprocess.DEVNULL)
if os.path.exists(HD + '/CHAM.BIN'):
    os.remove(HD + '/CHAM.BIN')
env = dict(os.environ, SDL_VIDEODRIVER='dummy', SDL_AUDIODRIVER='dummy')
avi = os.environ.get('AVI')
subprocess.run(['timeout', '600', 'hatari', '--confirm-quit', 'false', '--tos',
                os.environ.get('TOS', '/home/claude/nes2st/emutos-512k-0.9.12/etos512k.img'),
                '--machine', {'st1mb': 'megast', 'ste': 'ste'}.get(T_, 'st'), '--memsize', '1' if T_ == 'st512' else '2',
                '--harddrive', HD + '', '--gemdos-drive', 'C', '--auto', 'C:\\CHAM.PRG', '--fast-forward', 'true',
                '--sound', 'off', '--run-vbls', str(frames * 2 + 1500)] + (['--avirecord', '--avi-file', avi] if avi else []),
               env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
data = open(HD + '/CHAM.BIN', 'rb').read()
R = 49
st = [list(data[i:i + R]) for i in range(0, len(data) - R + 1, R)]
if door == 0x22:
    for r in st: r[3:19] = [0] * 16
if SHOP or door == 0x24:
    for r in st: r[31:43] = [0] * 12
bad = [i for i in range(min(len(nes), len(st))) if nes[i][:43] != st[i][:43]]
snd = [i for i in range(min(len(nes), len(st))) if nes[i][43:] != st[i][43:]]
for i in snd[:8]:
    print(i, 'sound requests ($0380-$0385)  NES', bytes(nes[i][43:]).hex(' '), ' ST', bytes(st[i][43:]).hex(' '))
print('differ', len(bad), 'lens', len(nes), len(st), ' sound: %d frames with requests, %d differ'
      % (sum(1 for r in nes if any(r[43:])), len(snd)))
if os.environ.get("COL"):
    c = int(os.environ["COL"]); a, b = int(os.environ.get("FROM", "0")), int(os.environ.get("FROM", "0")) + 40; print("NES", [r[c] for r in nes[a:b]]); print("ST ", [r[c] for r in st[a:b]])
for i in bad[:2] + [b for b in bad if b > 5][:3]:
    print(i, 'NES', nes[i]); print(i, 'ST ', st[i])
