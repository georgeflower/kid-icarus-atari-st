#!/usr/bin/env python3
"""Disassemble Kid Icarus (NES, MMC1) from your own ROM into ca65 source that rebuilds the PRG byte for byte.

Segments: banks 0-6 are switched in at $8000 (16 KB each); bank 7 is fixed at $C000-$FFFF (PRG mode 3)
and is the segment FIXED. Code and data are told apart by
  1. the code/data log from tools/nesrun.py (what really ran), and
  2. a recursive trace from the vectors, every logged code start and the notes' entries, following
     branches, JSR and JMP. A call from FIXED into $8000-$9FFF goes to the bank the code/data log
     ran there (or the notes' `xcall`); when that cannot be told the target stays a number.
Knowledge lives in disassembly/notes/*.cfg (ours, committed). The output is made from the ROM, so it goes
to build/ and is never committed.

    tools/disasm.py ext/KidIcarus.nes --cdl build/icarus.cdl build/cdl/*.cdl --notes disassembly/notes --out build/disasm [--check]

Notes (one item a line, '#' starts a comment line, ';' starts a trailing text). SEG is 0-6 or F.
  ram ADDR NAME [; text]            a RAM, zero-page or hardware address
  label SEG:ADDR NAME [; text]      name a code or data address
  entry SEG:ADDR [NAME]             extra code entry point
  data SEG:ADDR LEN [NAME] [; text] bytes that are data even if traced as code
  xcall ADDR BANK                   a FIXED JSR/JMP at ADDR into $8000-$BFFF goes to BANK
  dispatch SEG:ADDR                 a routine that jumps through the table of addresses right after the
                                    JSR that calls it (index in A); the call does not return
  jtab SEG:ADDR COUNT               the table after a dispatch call at ADDR-3 has COUNT entries (else the
                                    entries run while they point at code addresses the run did not
                                    execute as instructions)
  comment SEG:ADDR TEXT             trailing comment on the line at ADDR
  header SEG:ADDR TEXT              comment lines before ADDR (\\n for several)
"""
import argparse
import os
import subprocess
import sys

MODES = {"imp": 1, "acc": 1, "imm": 2, "zp": 2, "zpx": 2, "zpy": 2, "izx": 2, "izy": 2,
         "abs": 3, "abx": 3, "aby": 3, "ind": 3, "rel": 2}
_T = """
00 BRK imp|01 ORA izx|05 ORA zp|06 ASL zp|08 PHP imp|09 ORA imm|0A ASL acc|0D ORA abs|0E ASL abs
10 BPL rel|11 ORA izy|15 ORA zpx|16 ASL zpx|18 CLC imp|19 ORA aby|1D ORA abx|1E ASL abx
20 JSR abs|21 AND izx|24 BIT zp|25 AND zp|26 ROL zp|28 PLP imp|29 AND imm|2A ROL acc|2C BIT abs|2D AND abs|2E ROL abs
30 BMI rel|31 AND izy|35 AND zpx|36 ROL zpx|38 SEC imp|39 AND aby|3D AND abx|3E ROL abx
40 RTI imp|41 EOR izx|45 EOR zp|46 LSR zp|48 PHA imp|49 EOR imm|4A LSR acc|4C JMP abs|4D EOR abs|4E LSR abs
50 BVC rel|51 EOR izy|55 EOR zpx|56 LSR zpx|58 CLI imp|59 EOR aby|5D EOR abx|5E LSR abx
60 RTS imp|61 ADC izx|65 ADC zp|66 ROR zp|68 PLA imp|69 ADC imm|6A ROR acc|6C JMP ind|6D ADC abs|6E ROR abs
70 BVS rel|71 ADC izy|75 ADC zpx|76 ROR zpx|78 SEI imp|79 ADC aby|7D ADC abx|7E ROR abx
81 STA izx|84 STY zp|85 STA zp|86 STX zp|88 DEY imp|8A TXA imp|8C STY abs|8D STA abs|8E STX abs
90 BCC rel|91 STA izy|94 STY zpx|95 STA zpx|96 STX zpy|98 TYA imp|99 STA aby|9A TXS imp|9D STA abx
A0 LDY imm|A1 LDA izx|A2 LDX imm|A4 LDY zp|A5 LDA zp|A6 LDX zp|A8 TAY imp|A9 LDA imm|AA TAX imp|AC LDY abs|AD LDA abs|AE LDX abs
B0 BCS rel|B1 LDA izy|B4 LDY zpx|B5 LDA zpx|B6 LDX zpy|B8 CLV imp|B9 LDA aby|BA TSX imp|BC LDY abx|BD LDA abx|BE LDX aby
C0 CPY imm|C1 CMP izx|C4 CPY zp|C5 CMP zp|C6 DEC zp|C8 INY imp|C9 CMP imm|CA DEX imp|CC CPY abs|CD CMP abs|CE DEC abs
D0 BNE rel|D1 CMP izy|D5 CMP zpx|D6 DEC zpx|D8 CLD imp|D9 CMP aby|DD CMP abx|DE DEC abx
E0 CPX imm|E1 SBC izx|E4 CPX zp|E5 SBC zp|E6 INC zp|E8 INX imp|E9 SBC imm|EA NOP imp|EC CPX abs|ED SBC abs|EE INC abs
F0 BEQ rel|F1 SBC izy|F5 SBC zpx|F6 INC zpx|F8 SED imp|F9 SBC aby|FD SBC abx|FE INC abx
"""
OPS = {}
for _it in _T.replace("\n", "|").split("|"):
    if _it.strip():
        _h, _m, _md = _it.split()
        OPS[int(_h, 16)] = (_m, _md)

HW = {0x2000: "PPUCTRL", 0x2001: "PPUMASK", 0x2002: "PPUSTATUS", 0x2003: "OAMADDR", 0x2004: "OAMDATA",
      0x2005: "PPUSCROLL", 0x2006: "PPUADDR", 0x2007: "PPUDATA", 0x4014: "OAMDMA", 0x4015: "SND_CHN",
      0x4016: "JOY1", 0x4017: "JOY2", 0x8000: "MMC1_CTRL", 0xA000: "MMC1_CHR0", 0xC000: "MMC1_CHR1",
      0xE000: "MMC1_PRG"}
for _i, _n in enumerate(["SQ1_VOL", "SQ1_SWEEP", "SQ1_LO", "SQ1_HI", "SQ2_VOL", "SQ2_SWEEP", "SQ2_LO", "SQ2_HI",
                         "TRI_LINEAR", None, "TRI_LO", "TRI_HI", "NOISE_VOL", None, "NOISE_LO", "NOISE_HI",
                         "DMC_FREQ", "DMC_RAW", "DMC_START", "DMC_LEN"]):
    if _n:
        HW[0x4000 + _i] = _n

STOP = {"RTS", "RTI", "BRK", "JMP"}
NBANKS = 8
FIXED = 7            # the fixed bank; segment id "F"
BANK = 0x4000
CDL_CODE = 1


class Seg:
    """A disassembly segment: one switched bank, or the fixed one."""
    def __init__(self, sid, base, off, size):
        self.sid, self.base, self.off, self.size = sid, base, off, size

    def has(self, a):
        return self.base <= a < self.base + self.size

    def o(self, a):
        return self.off + a - self.base

    @property
    def name(self):
        return "FIXED" if self.sid == "F" else "BANK%02d" % self.sid


SEGS = {b: Seg(b, 0x8000, b * BANK, BANK) for b in range(FIXED)}
SEGS["F"] = Seg("F", 0xC000, FIXED * BANK, BANK)


def seg_key(s):
    s = s.strip()
    return "F" if s.upper() == "F" else int(s)


def num(s):
    s = s.strip()
    return int(s[1:], 16) if s.startswith("$") else int(s, 0) if s.lower().startswith("0x") else int(s, 16)


class Notes:
    def __init__(self):
        self.ram, self.labels, self.entries, self.data = {}, {}, set(), []
        self.xcall, self.comment, self.header, self.errors = {}, {}, {}, []
        self.dispatch, self.jtab = set(), {}

    def load(self, d):
        if not d or not os.path.isdir(d):
            return
        for fn in sorted(os.listdir(d)):
            if not fn.endswith(".cfg"):
                continue
            for n, line in enumerate(open(os.path.join(d, fn)), 1):
                try:
                    self.parse(line.rstrip("\n"))
                except Exception as e:
                    self.errors.append("%s:%d: %s" % (fn, n, e))

    def parse(self, line):
        s = line.strip()
        if not s or s.startswith("#"):
            return
        word, _, rest = s.partition(" ")
        if word in ("comment", "header"):
            where, _, text = rest.strip().partition(" ")
            sg, a = where.split(":")
            key = (seg_key(sg), num(a))
            tgt = self.comment if word == "comment" else self.header
            tgt[key] = (tgt[key] + "\n" if key in tgt else "") + text.strip().replace("\\n", "\n")
            return
        body, _, text = rest.partition(";")
        t = body.split()
        if word == "ram":
            self.ram[num(t[0])] = (t[1], text.strip())
        elif word == "xcall":
            self.xcall[num(t[0])] = int(t[1])
        else:
            sg, a = t[0].split(":")
            key = (seg_key(sg), num(a))
            if word == "label":
                self.labels[key] = (t[1], text.strip())
            elif word == "entry":
                self.entries.add(key)
                if len(t) > 1:
                    self.labels[key] = (t[1], text.strip())
            elif word == "dispatch":
                self.dispatch.add(key)
            elif word == "jtab":
                self.jtab[key] = int(t[1])
            elif word == "data":
                self.data.append((key[0], key[1], num(t[1])))
                if len(t) > 2:
                    self.labels[key] = (t[2], text.strip())
            else:
                raise ValueError("unknown item " + word)


def target_seg(sid, a, prg_cdl, notes, at=None):
    """The segment an absolute code address used from segment sid lands in, or None."""
    if a >= 0xC000:
        return "F"
    if not 0x8000 <= a < 0xC000:
        return None
    if sid != "F":
        return sid
    if at is not None and at in notes.xcall:
        return notes.xcall[at]
    ran = [b for b in range(FIXED) if prg_cdl[b * BANK + (a - 0x8000)] & CDL_CODE]
    return ran[0] if len(ran) == 1 else None


def trace(prg, cdl, notes):
    """Mark code bytes: 1 = opcode, 2 = operand, 3 = jump-table word (low byte), 4 = its high byte.
    Returns (kind, refs, unresolved, tables) where tables maps the offset of each word to its target's segment."""
    kind = bytearray(len(prg))
    tables = {}
    forced = bytearray(len(prg))
    for sid, a, n in notes.data:
        sg = SEGS[sid]
        for i in range(n):
            forced[sg.o(a) + i] = 1
    refs = {}           # (sid, addr) -> 'sub' | 'jmp' | 'br'
    unresolved = set()
    work = []
    v = SEGS["F"]
    for vec in (0xFFFA, 0xFFFC, 0xFFFE):
        t = prg[v.o(vec)] | prg[v.o(vec) + 1] << 8
        work.append(("F", t))
        refs[("F", t)] = "sub"
    for sid, sg in SEGS.items():
        for a in range(sg.base, sg.base + sg.size):
            if cdl[sg.o(a)] & CDL_CODE:
                work.append((sid, a))
    work += list(notes.entries)
    # Each switched bank starts with a row of JMPs (its entry table). The game copies the row to
    # WRAM $7F00 when it maps the bank in and calls it there (JSR $7F21 = the bank's twelfth JMP).
    for sid in range(FIXED):
        sg = SEGS[sid]
        a = sg.base
        while prg[sg.o(a)] == 0x4C:
            work.append((sid, a))
            refs.setdefault((sid, a), "sub")
            a += 3
    while work:
        sid, a = work.pop()
        sg = SEGS[sid]
        while sg.has(a):
            o = sg.o(a)
            if kind[o] or forced[o]:
                break
            op = prg[o]
            if op not in OPS:
                break
            m, md = OPS[op]
            n = MODES[md]
            if not sg.has(a + n - 1) or any(kind[o + i] or forced[o + i] for i in range(1, n)):
                break
            kind[o] = 1
            for i in range(1, n):
                kind[o + i] = 2
            arg = prg[o + 1] | (prg[o + 2] << 8 if n == 3 else 0) if n > 1 else 0
            if md == "rel":
                t = (a + 2 + (arg - 256 if arg > 127 else arg)) & 0xFFFF
                if sg.has(t):
                    refs.setdefault((sid, t), "br")
                    work.append((sid, t))
            elif m in ("JSR", "JMP") and md == "abs":
                ts = target_seg(sid, arg, cdl, notes, a)
                if ts is None:
                    unresolved.add((sid, a, arg))
                else:
                    refs[(ts, arg)] = "sub" if m == "JSR" else refs.get((ts, arg), "jmp")
                    work.append((ts, arg))
                if m == "JSR" and ts is not None and (ts, arg) in notes.dispatch:
                    jt = a + 3
                    count = notes.jtab.get((sid, jt))
                    i = 0
                    while sg.has(jt + 2 * i + 1) and (count is None or i < count):
                        wo = sg.o(jt + 2 * i)
                        t = prg[wo] | prg[wo + 1] << 8
                        tsg = target_seg(sid, t, cdl, notes)
                        if count is None and (tsg is None or kind[wo] or kind[wo + 1] or
                                              cdl[wo] & CDL_CODE or cdl[wo + 1] & CDL_CODE or
                                              prg[SEGS[tsg].o(t)] not in OPS):
                            break
                        kind[wo], kind[wo + 1] = 3, 4
                        tables[wo] = tsg
                        if tsg is not None:
                            refs.setdefault((tsg, t), "jmp")
                            work.append((tsg, t))
                        i += 1
                    break
            if m in STOP:
                break
            a += n
    return kind, refs, unresolved, tables


def generate(rom_path, cdl_path, notes_dir, out):
    d = open(rom_path, "rb").read()
    prg = d[16:16 + NBANKS * BANK]
    cdl = bytearray(len(prg))
    for path in cdl_path or []:             # several logs are OR-ed together
        if os.path.exists(path):
            for i, b in enumerate(open(path, "rb").read()[:len(prg)]):
                cdl[i] |= b
    notes = Notes()
    notes.load(notes_dir)
    for e in notes.errors:
        print("notes:", e, file=sys.stderr)
    kind, refs, unresolved, tables = trace(prg, cdl, notes)

    # Names: notes first, then automatic ones for every referenced address.
    names = {}
    for (sid, a), (nm, _) in notes.labels.items():
        names[(sid, a)] = nm
    for (sid, a), k in refs.items():
        if (sid, a) not in names:
            pre = "F" if sid == "F" else "%X" % sid
            names[(sid, a)] = ("sub" if k == "sub" else "L") + "%s_%04X" % (pre, a)
    for k in [k for k in names if kind[SEGS[k[0]].o(k[1])] == 2]:
        del names[k]
    data_refs = set()

    def addr_name(sid, a, code_ctx, at=None):
        """Text for an absolute operand used from segment sid."""
        if a in notes.ram:
            return notes.ram[a][0]
        if a in HW and a < 0x8000:
            return HW[a]
        if a >= 0x8000:
            ts = target_seg(sid, a, cdl, notes, at) if code_ctx else ("F" if a >= 0xC000 else sid if sid != "F" else None)
            if ts is not None and (ts == sid or ts == "F"):
                if kind[SEGS[ts].o(a)] == 2:
                    return None
                if (ts, a) in names:
                    return names[(ts, a)]
                if not code_ctx:
                    data_refs.add((ts, a))
                    return "D%s_%04X" % ("F" if ts == "F" else "%X" % ts, a)
            if a in HW and not code_ctx:
                return HW[a]
        return None

    # Data labels must exist before printing: first pass collects data references.
    def operand(sid, a, o, md, m, dry):
        n = MODES[md]
        arg = prg[o + 1] | (prg[o + 2] << 8 if n == 3 else 0) if n > 1 else 0
        if md in ("imp",):
            return ""
        if md == "acc":
            return "a"
        if md == "imm":
            return "#$%02X" % arg
        if md == "rel":
            t = (a + 2 + (arg - 256 if arg > 127 else arg)) & 0xFFFF
            return names.get((sid, t), "$%04X" % t)
        code_ctx = m in ("JSR", "JMP") and md == "abs"
        if m in ("STA", "STX", "STY") and arg in HW:
            nm = HW[arg]
        else:
            nm = addr_name(sid, arg, code_ctx, a)
        if md in ("zp", "zpx", "zpy", "izx", "izy"):
            txt = nm or "$%02X" % arg
            return {"zp": "%s", "zpx": "%s,x", "zpy": "%s,y", "izx": "(%s,x)", "izy": "(%s),y"}[md] % txt
        txt = nm or "$%04X" % arg
        if arg < 0x100 and md != "ind":
            txt = "a:" + txt
        return {"abs": "%s", "abx": "%s,x", "aby": "%s,y", "ind": "(%s)"}[md] % txt

    for sid, sg in SEGS.items():
        for a in range(sg.base, sg.base + sg.size):
            o = sg.o(a)
            if kind[o] == 1:
                m, md = OPS[prg[o]]
                operand(sid, a, o, md, m, True)
    for k in data_refs:
        names.setdefault(k, "D%s_%04X" % ("F" if k[0] == "F" else "%X" % k[0], k[1]))

    os.makedirs(out, exist_ok=True)
    stats = {}
    for sid, sg in SEGS.items():
        lines = ['.segment "%s"' % sg.name, ""]
        a = sg.base
        end = sg.base + sg.size
        ncode = 0
        while a < end:
            o = sg.o(a)
            if (sid, a) in notes.header:
                lines += ["; " + h for h in notes.header[(sid, a)].split("\n")]
            nm = names.get((sid, a))
            if nm:
                txt = notes.labels.get((sid, a), ("", ""))[1]
                lines.append("%s:%s" % (nm, ("  ; " + txt) if txt else ""))
            cm = notes.comment.get((sid, a))
            if kind[o] == 1:
                m, md = OPS[prg[o]]
                n = MODES[md]
                ops = operand(sid, a, o, md, m, False)
                line = "    %-4s %s" % (m.lower(), ops)
                if md == "rel" and ops.startswith("$"):
                    # no label there (it falls inside another instruction): ca65 cannot place a numeric
                    # branch in a relocatable segment, so keep the bytes
                    line = "    .byte $%02X,$%02X               ; %s %s" % (prg[o], prg[o + 1], m.lower(), ops)
                line = "%-40s; %04X%s" % (line.rstrip(), a, ("  " + cm) if cm else "")
                lines.append(line)
                ncode += n
                a += n
                continue
            if kind[o] == 3:
                t = prg[o] | prg[o + 1] << 8
                tsg = tables.get(o)
                nm2 = names.get((tsg, t)) if tsg in (sid, "F") else None
                if nm2 and kind[SEGS[tsg].o(t)] == 2:
                    nm2 = None
                lines.append("%-40s; %04X" % ("    .word %s" % (nm2 or "$%04X" % t), a))
                a += 2
                continue
            # data: run to the next code byte, name or 16 bytes
            run = []
            while a < end and kind[sg.o(a)] not in (1, 3) and len(run) < 16:
                if run and ((sid, a) in names or (sid, a) in notes.header):
                    break
                run.append(prg[sg.o(a)])
                a += 1
            lines.append("    .byte %s" % ",".join("$%02X" % b for b in run))
        open(os.path.join(out, sg.name.lower() + ".s"), "w").write("\n".join(lines) + "\n")
        stats[sid] = ncode
    # symbols for addresses outside the segments
    eq = ["; RAM and hardware names (from disassembly/notes and the hardware)"]
    for a, (nm, txt) in sorted(notes.ram.items()):
        eq.append("%s = $%04X%s" % (nm, a, ("  ; " + txt) if txt else ""))
    for a, nm in sorted(HW.items()):
        eq.append("%s = $%04X" % (nm, a))
    open(os.path.join(out, "symbols.inc"), "w").write("\n".join(eq) + "\n")
    main = ['.include "symbols.inc"'] + ['.include "%s.s"' % SEGS[s].name.lower() for s in SEGS]
    open(os.path.join(out, "icarus.s"), "w").write("\n".join(main) + "\n")
    cfg = ["MEMORY {"]
    for sid, sg in SEGS.items():
        cfg.append('  M%s: start = $%04X, size = $%04X, file = %%O, fill = yes;' % (sg.name, sg.base, sg.size))
    cfg += ["}", "SEGMENTS {"]
    for sid, sg in SEGS.items():
        cfg.append("  %s: load = M%s, type = ro;" % (sg.name, sg.name))
    cfg.append("}")
    open(os.path.join(out, "icarus.cfg"), "w").write("\n".join(cfg) + "\n")
    total = sum(1 for k in kind if k)
    print("code bytes: %d of %d (%.1f%%); unresolved fixed->bank calls: %d"
          % (total, len(prg), 100.0 * total / len(prg), len(unresolved)), file=sys.stderr)
    for s in SEGS:
        print("  %-6s %5d code bytes" % (SEGS[s].name, stats[s]), file=sys.stderr)
    if unresolved:
        open(os.path.join(out, "unresolved.txt"), "w").write(
            "".join("%s:%04X -> $%04X\n" % (s, at, t) for s, at, t in sorted(unresolved, key=str)))
    return prg


def check(prg, out):
    subprocess.run(["ca65", "-o", os.path.join(out, "icarus.o"), os.path.join(out, "icarus.s")], check=True)
    subprocess.run(["ld65", "-C", os.path.join(out, "icarus.cfg"), "-o", os.path.join(out, "prg.bin"),
                    os.path.join(out, "icarus.o")], check=True)
    built = open(os.path.join(out, "prg.bin"), "rb").read()
    if built == prg:
        print("check: the source rebuilds the PRG byte for byte", file=sys.stderr)
        return True
    diff = next(i for i in range(min(len(built), len(prg))) if built[i] != prg[i]) if len(built) == len(prg) else -1
    print("check FAILED: sizes %d/%d, first difference at PRG offset %d" % (len(built), len(prg), diff), file=sys.stderr)
    return False


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("rom")
    ap.add_argument("--cdl", nargs="+", help="one or more code/data logs from tools/nesrun.py")
    ap.add_argument("--notes", default="disassembly/notes")
    ap.add_argument("--out", default="build/disasm")
    ap.add_argument("--check", action="store_true")
    args = ap.parse_args()
    prg = generate(args.rom, args.cdl, args.notes, args.out)
    if args.check and not check(prg, args.out):
        sys.exit(1)


if __name__ == "__main__":
    main()
