# X-Seti - Dec 2026 - Atmosphere: things the wind carries - 30 kinds
#   sky/debris/bit-00..07.png   dust: specks and soft puffs
#   sky/debris/bit-08..13.png   seed fluff: dandelion clocks, thistle down
#   sky/debris/bit-14..19.png   twigs
#   sky/debris/bit-20..24.png   grass blades and straw
#   sky/debris/bit-25..29.png   torn dry leaf bits and seed husks
# 64x64, transparent. The widget blows them across the screen in a breeze (with whole leaves
# in autumn and petals in spring).
# python3 make_debris_assets.py <out-dir> [--sheet]      (writes <out-dir>/debris/)
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUTDIR = os.path.join(sys.argv[1] if len(sys.argv) > 1 else ".", "debris")
os.makedirs(OUTDIR, exist_ok=True)
rng = np.random.default_rng(88)
S = 256
OUT = 64


def canvas():
    return Image.new("RGBA", (S, S), (0, 0, 0, 0))


def dust(puff):
    im = canvas()
    d = ImageDraw.Draw(im)
    c = S / 2
    col = tuple(int(v) for v in rng.choice([[214, 198, 170], [196, 182, 156], [228, 220, 200], [180, 164, 138]]))
    if puff:
        for _ in range(int(rng.integers(8, 16))):
            r = rng.uniform(14, 40)
            x, y = c + rng.normal(0, 26), c + rng.normal(0, 18)
            d.ellipse((x - r, y - r, x + r, y + r), fill=col + (int(rng.uniform(60, 110)),))
        return im.filter(ImageFilter.GaussianBlur(14))
    for _ in range(int(rng.integers(1, 4))):
        r = rng.uniform(5, 14)
        x, y = c + rng.normal(0, 20), c + rng.normal(0, 20)
        d.ellipse((x - r, y - r * rng.uniform(0.6, 1), x + r, y + r), fill=col + (230,))
    return im.filter(ImageFilter.GaussianBlur(2))


def fluff(thistle):
    im = canvas()
    d = ImageDraw.Draw(im)
    c = S / 2
    sx, sy = c, c + 40
    d.line((sx, sy, sx, sy + 34), fill=(150, 120, 80, 255), width=5)          # the seed
    d.ellipse((sx - 6, sy + 30, sx + 6, sy + 52), fill=(120, 90, 55, 255))
    n = 26 if not thistle else 40
    for i in range(n):                                                           # the parachute
        a = math.pi + (i + 0.5) / n * math.pi + rng.normal(0, 0.05)
        L = rng.uniform(60, 85) if not thistle else rng.uniform(40, 95)
        ex, ey = sx + math.cos(a) * L, sy + math.sin(a) * L * (0.9 if not thistle else 1.0)
        d.line((sx, sy, ex, ey), fill=(250, 250, 245, 200), width=2)
        if not thistle:
            for j in range(5):
                b = a + rng.normal(0, 0.5)
                d.line((ex, ey, ex + math.cos(b) * 10, ey + math.sin(b) * 10), fill=(255, 255, 255, 150), width=1)
    return im.filter(ImageFilter.GaussianBlur(0.7))


def twig():
    im = canvas()
    d = ImageDraw.Draw(im)
    col = tuple(int(v) for v in rng.choice([[96, 70, 46], [120, 88, 58], [80, 60, 42]]))
    x, y, a = S * 0.18, S * 0.55, rng.uniform(-0.3, 0.3)
    L, w = S * 0.65, 9
    pts = [(x, y)]
    for i in range(8):
        a += rng.normal(0, 0.12)
        x += math.cos(a) * L / 8
        y += math.sin(a) * L / 8
        pts.append((x, y))
        if rng.random() < 0.35:                                                  # side shoot
            b = a + rng.choice([-1, 1]) * rng.uniform(0.5, 0.9)
            d.line((x, y, x + math.cos(b) * 30, y + math.sin(b) * 30), fill=col + (255,), width=4)
    d.line(pts, fill=col + (255,), width=w, joint="curve")
    return im.filter(ImageFilter.GaussianBlur(0.8))


def grass(straw):
    im = canvas()
    d = ImageDraw.Draw(im)
    col = (214, 186, 110) if straw else tuple(int(v) for v in rng.choice([[110, 140, 60], [140, 150, 70], [170, 160, 80]]))
    x0, y0 = S * 0.15, S * 0.62
    bend = rng.uniform(-60, 60)
    pts = []
    for i in range(20):
        t = i / 19
        pts.append((x0 + t * S * 0.7, y0 - math.sin(t * math.pi) * bend * 0.3 - t * 20))
    for k in range(len(pts) - 1):
        w = max(2, int((1 - k / len(pts)) * (10 if not straw else 7)))
        d.line((pts[k], pts[k + 1]), fill=col + (255,), width=w)
    return im.filter(ImageFilter.GaussianBlur(0.8))


def leaf_bit(husk):
    im = canvas()
    d = ImageDraw.Draw(im)
    c = S / 2
    if husk:                                                                     # sycamore-style winged seed
        col = (176, 140, 90)
        d.ellipse((c - 22, c - 14, c + 6, c + 14), fill=(140, 100, 60, 255))
        d.polygon([(c - 4, c - 10), (c + 90, c - 34), (c + 96, c - 8), (c - 4, c + 10)], fill=col + (235,))
        for k in range(6):
            d.line((c, c, c + 90, c - 30 + k * 4), fill=(150, 115, 70, 200), width=1)
        return im.filter(ImageFilter.GaussianBlur(0.8))
    col = tuple(int(v) for v in rng.choice([[150, 90, 40], [176, 120, 50], [120, 80, 40], [190, 150, 70]]))
    pts = []
    n = 14
    for i in range(n):                                                           # a torn, jagged fragment
        a = i / n * 2 * math.pi
        r = rng.uniform(40, 95) * (0.5 if i % 3 == 0 else 1)
        pts.append((c + math.cos(a) * r, c + math.sin(a) * r * 0.7))
    d.polygon(pts, fill=col + (240,))
    d.line((c - 70, c + 10, c + 60, c - 8), fill=tuple(int(v * 0.75) for v in col) + (220,), width=4)
    return im.filter(ImageFilter.GaussianBlur(0.8))


makers = ([lambda: dust(False)] * 4 + [lambda: dust(True)] * 4 + [lambda: fluff(False)] * 3
          + [lambda: fluff(True)] * 3 + [twig] * 6 + [lambda: grass(False)] * 3 + [lambda: grass(True)] * 2
          + [lambda: leaf_bit(False)] * 3 + [lambda: leaf_bit(True)] * 2)
assert len(makers) == 30
imgs = []
def rim(im):
    """a faint light edge, so dark bits still read on a dark wallpaper (as if catching the light)"""
    a = im.split()[3]
    glow = a.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(4))
    halo = Image.new("RGBA", im.size, (235, 230, 215, 0))
    halo.putalpha(glow.point(lambda v: int(v * 0.35)))
    halo.alpha_composite(im)
    return halo


for i, make in enumerate(makers):
    im = make()
    if 14 <= i:                       # twigs, grass, leaf bits, husks
        im = rim(im).rotate(rng.uniform(0, 360), resample=Image.BICUBIC).resize((OUT, OUT), Image.LANCZOS)
    im.save(os.path.join(OUTDIR, "bit-%02d.png" % i), optimize=True)
    imgs.append(im)
if "--sheet" in sys.argv:
    sheet = Image.new("RGBA", (OUT * 10, OUT * 3), (70, 80, 100, 255))
    for i, im in enumerate(imgs):
        sheet.alpha_composite(im, ((i % 10) * OUT, (i // 10) * OUT))
    sheet.resize((OUT * 20, OUT * 6), Image.NEAREST).save(os.path.join(OUTDIR, "..", "debris-sheet.png"))
print("made 30 windblown bits in", OUTDIR)
