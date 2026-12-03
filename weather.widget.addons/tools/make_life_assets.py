# X-Seti - Dec 2026 - Atmosphere: butterflies and a bee for warm summer days
#   sky/life/butterfly-00..09.png   128x128, top view, wings open: red admiral, peacock, small
#                                   tortoiseshell, cabbage white, brimstone, common blue, painted lady,
#                                   orange tip, monarch, comma
#   sky/life/bee.png                64x64 bumblebee, top view
# The widget flaps the wings by squashing the sprite sideways.
# python3 make_life_assets.py <out-dir> [--sheet]      (writes <out-dir>/life/)
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUTDIR = os.path.join(sys.argv[1] if len(sys.argv) > 1 else ".", "life")
os.makedirs(OUTDIR, exist_ok=True)
S = 512
OUT = 128
C = S / 2


def mirror(pts):
    return [(2 * C - x, y) for x, y in pts]


FORE = [(C, C - 6), (C + 40, C - 70), (C + 120, C - 150), (C + 205, C - 165), (C + 228, C - 120),
        (C + 210, C - 60), (C + 150, C - 10), (C + 20, C + 8)]
HIND = [(C, C + 4), (C + 60, C + 10), (C + 150, C + 30), (C + 175, C + 90), (C + 140, C + 160),
        (C + 80, C + 185), (C + 30, C + 120), (C + 4, C + 40)]


def wings(d, fore, hind, outline=(25, 20, 18)):
    for poly in (HIND, mirror(HIND)):
        d.polygon(poly, fill=hind, outline=outline)
    for poly in (FORE, mirror(FORE)):
        d.polygon(poly, fill=fore, outline=outline)


def spot(d, x, y, r, col, both=True):
    for xx in ((x, 2 * C - x) if both else (x,)):
        d.ellipse((xx - r, y - r, xx + r, y + r), fill=col)


def band(d, pts, col):
    d.polygon(pts, fill=col)
    d.polygon(mirror(pts), fill=col)


def body(d, dark=(30, 26, 22)):
    d.ellipse((C - 9, C - 60, C + 9, C + 95), fill=dark)
    d.ellipse((C - 13, C - 78, C + 13, C - 52), fill=dark)
    for s in (-1, 1):                                                    # antennae
        d.line((C + s * 4, C - 74, C + s * 34, C - 150), fill=dark, width=4)
        d.ellipse((C + s * 34 - 6, C - 156, C + s * 34 + 6, C - 144), fill=dark)


def butterfly(kind):
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if kind == "red admiral":
        wings(d, (22, 18, 18), (26, 20, 20))
        band(d, [(C + 70, C - 60), (C + 150, C - 130), (C + 170, C - 110), (C + 95, C - 40)], (215, 50, 30))
        band(d, [(C + 60, C + 120), (C + 150, C + 100), (C + 165, C + 125), (C + 80, C + 160)], (215, 50, 30))
        for x, y in ((C + 175, C - 140), (C + 195, C - 120), (C + 150, C - 150)): spot(d, x, y, 9, (245, 245, 240))
    elif kind == "peacock":
        wings(d, (150, 40, 35), (140, 36, 32))
        spot(d, C + 175, C - 120, 32, (230, 200, 120)); spot(d, C + 175, C - 120, 22, (40, 70, 150)); spot(d, C + 175, C - 120, 9, (20, 20, 25))
        spot(d, C + 120, C + 110, 30, (25, 25, 30)); spot(d, C + 120, C + 110, 18, (70, 110, 190))
    elif kind == "small tortoiseshell":
        wings(d, (225, 110, 30), (200, 95, 28))
        for x, y in ((C + 90, C - 70), (C + 130, C - 110), (C + 175, C - 145)): spot(d, x, y, 15, (25, 22, 20))
        spot(d, C + 205, C - 150, 10, (245, 230, 150))
        for k in range(6): spot(d, C + 60 + k * 18, C + 160 - k * 8, 6, (60, 110, 220))
    elif kind == "cabbage white":
        wings(d, (246, 246, 238), (242, 242, 230), outline=(150, 150, 140))
        band(d, [(C + 170, C - 160), (C + 205, C - 165), (C + 228, C - 120), (C + 195, C - 125)], (50, 50, 50))
        spot(d, C + 130, C - 80, 12, (50, 50, 50))
    elif kind == "brimstone":
        wings(d, (238, 236, 120), (230, 230, 110), outline=(150, 140, 60))
        spot(d, C + 120, C - 80, 7, (230, 130, 40)); spot(d, C + 100, C + 80, 7, (230, 130, 40))
    elif kind == "common blue":
        wings(d, (100, 140, 235), (95, 130, 230), outline=(240, 240, 240))
    elif kind == "painted lady":
        wings(d, (238, 140, 70), (230, 130, 70))
        band(d, [(C + 130, C - 150), (C + 205, C - 165), (C + 228, C - 120), (C + 160, C - 100)], (30, 26, 22))
        for x, y in ((C + 190, C - 140), (C + 210, C - 125), (C + 175, C - 150)): spot(d, x, y, 8, (245, 245, 240))
        for k in range(5): spot(d, C + 70 + k * 22, C + 150 - k * 5, 6, (30, 26, 22))
    elif kind == "orange tip":
        wings(d, (246, 246, 236), (225, 230, 205), outline=(150, 150, 140))
        band(d, [(C + 120, C - 120), (C + 205, C - 165), (C + 228, C - 120), (C + 160, C - 70)], (245, 130, 30))
    elif kind == "monarch":
        wings(d, (235, 120, 25), (225, 110, 25), outline=(20, 18, 16))
        for poly in (FORE, HIND):
            for pts in (poly, mirror(poly)):
                cx = sum(p[0] for p in pts) / len(pts); cy = sum(p[1] for p in pts) / len(pts)
                for p in pts[1:-1]:
                    d.line((C, cy, p[0], p[1]), fill=(25, 22, 20), width=6)
        for k in range(8): spot(d, C + 120 + k * 12, C - 155 + k * 2, 5, (245, 245, 240))
    elif kind == "comma":
        wings(d, (215, 110, 40), (205, 100, 38))
        for x, y in ((C + 100, C - 70), (C + 150, C - 110), (C + 130, C + 70)): spot(d, x, y, 13, (60, 30, 20))
    body(d)
    img = img.filter(ImageFilter.GaussianBlur(1.0))
    return img.resize((OUT, OUT), Image.LANCZOS)


def bee():
    T = 256
    img = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = T / 2
    for s in (-1, 1):                                                    # wings, see-through
        d.ellipse((c + s * 18 - 40, c - 70, c + s * 18 + 40, c - 10), fill=(220, 235, 255, 120), outline=(120, 140, 170, 160))
    d.ellipse((c - 40, c - 50, c + 40, c + 70), fill=(232, 190, 40))
    for k, col in enumerate([(30, 26, 20), (240, 200, 50), (30, 26, 20), (250, 250, 240)]):
        y = c - 10 + k * 22
        d.rectangle((c - 40, y, c + 40, y + 12), fill=col)
    mask = Image.new("L", (T, T), 0)
    ImageDraw.Draw(mask).ellipse((c - 40, c - 50, c + 40, c + 70), fill=255)
    stripes = img.copy()
    img = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for s in (-1, 1):
        d.ellipse((c + s * 18 - 40, c - 70, c + s * 18 + 40, c - 10), fill=(220, 235, 255, 120), outline=(120, 140, 170, 160))
    img.paste(stripes, (0, 0), mask)
    d = ImageDraw.Draw(img)
    d.ellipse((c - 26, c - 78, c + 26, c - 40), fill=(30, 26, 20))      # head
    return img.filter(ImageFilter.GaussianBlur(1.2)).resize((64, 64), Image.LANCZOS)


KINDS = ["red admiral", "peacock", "small tortoiseshell", "cabbage white", "brimstone", "common blue",
         "painted lady", "orange tip", "monarch", "comma"]
imgs = []
for i, k in enumerate(KINDS):
    im = butterfly(k)
    im.save(os.path.join(OUTDIR, "butterfly-%02d.png" % i), optimize=True)
    imgs.append(im)
bee().save(os.path.join(OUTDIR, "bee.png"), optimize=True)
if "--sheet" in sys.argv:
    sheet = Image.new("RGBA", (OUT * 11, OUT), (110, 150, 90, 255))
    for i, im in enumerate(imgs + [Image.open(os.path.join(OUTDIR, "bee.png")).resize((OUT, OUT))]):
        sheet.alpha_composite(im, (i * OUT, 0))
    sheet.save(os.path.join(OUTDIR, "..", "life-sheet.png"))
print("made 10 butterflies and a bee in", OUTDIR)
