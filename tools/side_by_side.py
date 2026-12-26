#!/usr/bin/env python3
"""The NES and the ST playing the same pad script, side by side, as a film.

    tools/pit_test.py ROM SCRIPT --tos TOS [--state ...] --film DIR      (plays it on both, keeps the pictures)
    tools/side_by_side.py DIR OUT.mp4 [--title TEXT]

pit_test.py --film keeps the NES's picture of each frame it finished (nes_NNNNN.png), the ST's run
recorded every VBL (st.avi) and the VBL count each ST frame ended at (st_vbl.txt). The ST's picture of
a frame is the AVI frame at that count plus a fixed offset (the VBLs before the program started), found
by comparing the two pictures over the first frames. Left the NES (its lines 32-231, as the ST shows
them), right the ST (its whole 320 x 200 screen), each twice the size, 60 pictures a second."""
import argparse
import glob
import os
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw


def st_frames(avi):
    """The ST's screen in each AVI frame, 320 x 200 (Hatari doubles it and adds borders: the screen is the
    middle 640 columns, from the first line that is ever not black in a few frames)."""
    probe = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
                            "stream=width,height", "-of", "csv=p=0", avi], capture_output=True, text=True)
    w, h = (int(v) for v in probe.stdout.strip().split(","))
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", avi, "-vf", "select=not(mod(n\\,50))",
                          "-vsync", "0", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], capture_output=True).stdout
    some = np.frombuffer(raw, np.uint8).reshape(-1, h, w, 3)
    tops = []
    for f in some:
        lit = (f.sum(axis=2) > 60).any(axis=1)
        lit[h - 40:] = False                    # (Hatari's status line)
        if lit.any():
            tops.append(int(np.nonzero(lit)[0].min()))
    x0, y0 = (w - 640) // 2, max(tops)         # (the desktop before and after reaches the top: the game not)
    print("the ST's screen at (%d, %d) of %d x %d" % (x0, y0, w, h))
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", avi, "-vf",
                          "crop=640:400:%d:%d,scale=320:200:flags=neighbor" % (x0, y0),
                          "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], capture_output=True).stdout
    return np.frombuffer(raw, np.uint8).reshape(-1, 200, 320, 3)


def small(img):
    g = img.astype(np.float32).mean(axis=2)
    h, w = g.shape
    return g[:h - h % 8, :w - w % 8].reshape(h // 8, 8, w // 8, 8).mean(axis=(1, 3))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("dir")
    ap.add_argument("out")
    ap.add_argument("--title", default="")
    args = ap.parse_args()
    nes_files = sorted(glob.glob(os.path.join(args.dir, "nes_*.png")))
    vbl = [int(v) for v in open(os.path.join(args.dir, "st_vbl.txt")).read().split()]
    n = min(len(nes_files), len(vbl))
    frames = st_frames(os.path.join(args.dir, "st.avi"))

    def st_pic(k):
        return frames[max(0, min(k, len(frames) - 1))]

    def nes_pic(i):
        return np.asarray(Image.open(nes_files[i]).convert("RGB").crop((0, 32, 256, 232)))

    # the offset: the ST's playfield (the middle 256 pixels) against the NES's picture, first 120 frames
    probe = list(range(10, min(n, 130), 6))
    nes_small = [small(nes_pic(i)) for i in probe]
    best = None
    for off in range(0, len(frames) - vbl[probe[-1]]):
        err = 0.0
        for i, ns in zip(probe, nes_small):
            err += np.abs(small(st_pic(off + vbl[i])[:, 32:288]) - ns).mean()
        if best is None or err < best[0]:
            best = (err, off)
    off = best[1]
    print("offset %d VBLs (difference %.1f a frame)" % (off, best[0] / len(probe)))
    ff = subprocess.Popen(["ffmpeg", "-loglevel", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24",
                           "-s", "1184x440", "-r", "60", "-i", "-", "-c:v", "libx264", "-preset", "veryfast",
                           "-pix_fmt", "yuv420p", "-crf", "20", args.out], stdin=subprocess.PIPE)
    for i in range(n):
        canvas = Image.new("RGB", (1184, 440), (24, 24, 24))
        canvas.paste(Image.fromarray(nes_pic(i)).resize((512, 400), Image.NEAREST), (16, 32))
        canvas.paste(Image.fromarray(np.ascontiguousarray(st_pic(off + vbl[i]))).resize((640, 400), Image.NEAREST),
                     (528, 32))
        d = ImageDraw.Draw(canvas)
        d.text((16, 10), "NES", fill=(230, 230, 230))
        d.text((528, 10), "ATARI ST", fill=(230, 230, 230))
        d.text((700, 10), args.title, fill=(160, 160, 160))
        d.text((1100, 10), "%5d" % i, fill=(160, 160, 160))
        ff.stdin.write(canvas.tobytes())
    ff.stdin.close()
    ff.wait()
    print("wrote %s: %d frames" % (args.out, n))


if __name__ == "__main__":
    sys.exit(main())
