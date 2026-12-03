# X-Seti - Dec 2026 - Atmosphere: snowflake sprites - 30 kinds
#   snow/flake-00..09.png   soft flakes: fluffy clumps of crystals (most falling snow) and graupel
#   snow/flake-10..21.png   stellar crystals: simple stars, ferny dendrites, broad-branched,
#                           sectored plates
#   snow/flake-22..25.png   hexagonal plates
#   snow/flake-26..27.png   needles and columns
#   snow/flake-28..29.png   aggregates: a few crystals stuck together
# 96x96, white with a faint blue shade, transparent.
# python3 make_snow_assets.py <out-dir> [--sheet]      (writes <out-dir>/snow/)
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUTDIR = os.path.join(sys.argv[1] if len(sys.argv) > 1 else ".", "snow")
os.makedirs(OUTDIR, exist_ok=True)
rng = np.random.default_rng(612)
S = 384
OUT = 96


def finish(layer, glow=6, blur=0.8, shade=True):
    """white crystal on transparent: soft glow, faint blue edge"""
    a = layer.filter(ImageFilter.GaussianBlur(blur))
    g = layer.filter(ImageFilter.GaussianBlur(glow))
    A = np.clip(np.asarray(a, float) / 255 + 0.35 * np.asarray(g, float) / 255, 0, 1)
    rgb = np.zeros((S, S, 3))
    rgb[...] = (255, 255, 255)
    if shade:
        edge = np.clip(np.asarray(g, float) / 255 - np.asarray(a, float) / 255, 0, 1)[..., None]
        rgb = rgb * (1 - 0.25 * edge) + np.array([190, 214, 245]) * 0.25 * edge
    return Image.fromarray(np.dstack([rgb, A * 255]).astype(np.uint8), "RGBA")


def arm_lines(d, cx, cy, ang, length, width, branches, branch_len, branch_ang=60, fern=False):
    ex, ey = cx + math.cos(ang) * length, cy + math.sin(ang) * length
    d.line((cx, cy, ex, ey), fill=255, width=width)
    for i in range(branches):
        f = 0.3 + 0.6 * (i + 0.5) / branches
        bx, by = cx + math.cos(ang) * length * f, cy + math.sin(ang) * length * f
        bl = branch_len * (1 - f * 0.6 if not fern else (1 - abs(f - 0.55)) * 1.2)
        for s in (-1, 1):
            a2 = ang + s * math.radians(branch_ang)
            d.line((bx, by, bx + math.cos(a2) * bl, by + math.sin(a2) * bl), fill=255, width=max(2, width - 4))
            if fern and bl > 30:                                  # second-order side branches
                for j in (0.4, 0.7):
                    qx, qy = bx + math.cos(a2) * bl * j, by + math.sin(a2) * bl * j
                    for s2 in (-1, 1):
                        a3 = a2 + s2 * math.radians(60)
                        d.line((qx, qy, qx + math.cos(a3) * bl * 0.3, qy + math.sin(a3) * bl * 0.3), fill=255, width=2)


def stellar(kind):
    img = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(img)
    c = S / 2
    rot = rng.uniform(0, math.pi / 3)
    L = S * 0.44
    for k in range(6):
        ang = rot + k * math.pi / 3
        if kind == "star":
            arm_lines(d, c, c, ang, L, 12, 0, 0)
            d.ellipse((c + math.cos(ang) * L - 10, c + math.sin(ang) * L - 10, c + math.cos(ang) * L + 10, c + math.sin(ang) * L + 10), fill=255)
        elif kind == "dendrite":
            arm_lines(d, c, c, ang, L, 10, int(rng.integers(3, 6)), L * rng.uniform(0.3, 0.45))
        elif kind == "fern":
            arm_lines(d, c, c, ang, L, 9, 6, L * 0.4, fern=True)
        elif kind == "broad":
            arm_lines(d, c, c, ang, L, 16, 2, L * 0.35)
            for f in (0.45, 0.8):                                  # little plates on the arms
                px, py = c + math.cos(ang) * L * f, c + math.sin(ang) * L * f
                hexagon(d, px, py, 16, rot, 255)
        elif kind == "sectored":                                   # sectored plate: wide ridged sectors
            pts = [(c, c)]
            for s in (-1, 1):
                a2 = ang + s * math.radians(18)
                pts.append((c + math.cos(a2) * L * 0.9, c + math.sin(a2) * L * 0.9))
            pts = [pts[0], pts[1], (c + math.cos(ang) * L, c + math.sin(ang) * L), pts[2]]
            d.polygon(pts, fill=150)
            d.line((c, c, c + math.cos(ang) * L, c + math.sin(ang) * L), fill=255, width=6)
    hexagon(d, c, c, S * 0.07, rot, 255)
    return finish(img, glow=8, blur=1.0)


def hexagon(d, x, y, r, rot, fill, outline=None, width=1):
    pts = [(x + math.cos(rot + k * math.pi / 3) * r, y + math.sin(rot + k * math.pi / 3) * r) for k in range(6)]
    d.polygon(pts, fill=fill, outline=outline)
    if outline is not None and width > 1:
        d.line(pts + [pts[0]], fill=outline, width=width)


def plate():
    img = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(img)
    c, rot = S / 2, rng.uniform(0, 1)
    R = S * 0.36
    hexagon(d, c, c, R, rot, 110, 255, 8)
    hexagon(d, c, c, R * rng.uniform(0.45, 0.65), rot, 140, 230, 5)
    for k in range(6):                                            # ridges to the corners
        a = rot + k * math.pi / 3
        d.line((c, c, c + math.cos(a) * R, c + math.sin(a) * R), fill=210, width=4)
    return finish(img, glow=7, blur=1.2)


def needle(column=False):
    img = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(img)
    c, a = S / 2, rng.uniform(0, math.pi)
    L = S * (0.28 if column else 0.42)
    w = 26 if column else 9
    x0, y0, x1, y1 = c - math.cos(a) * L, c - math.sin(a) * L, c + math.cos(a) * L, c + math.sin(a) * L
    d.line((x0, y0, x1, y1), fill=230, width=w)
    if column:                                                    # capped ends
        for x, y in ((x0, y0), (x1, y1)):
            d.line((x - math.sin(a) * 22, y + math.cos(a) * 22, x + math.sin(a) * 22, y - math.cos(a) * 22), fill=255, width=8)
    return finish(img, glow=6, blur=1.0)


def soft(n_blobs, spread, graupel=False):
    img = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(img)
    c = S / 2
    for _ in range(n_blobs):
        r = rng.uniform(0.06, 0.16) * S * (1.4 if graupel else 1)
        x, y = c + rng.normal(0, spread) * S, c + rng.normal(0, spread) * S
        d.ellipse((x - r, y - r, x + r, y + r), fill=int(rng.uniform(170, 255)))
    if not graupel:                                               # a few crystal arms poking out
        for _ in range(int(rng.integers(3, 8))):
            a = rng.uniform(0, 2 * math.pi)
            l = rng.uniform(0.15, 0.3) * S
            x, y = c + rng.normal(0, spread) * S, c + rng.normal(0, spread) * S
            d.line((x, y, x + math.cos(a) * l, y + math.sin(a) * l), fill=230, width=6)
    return finish(img, glow=14 if not graupel else 6, blur=10 if not graupel else 3)


def aggregate():
    base = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    for _ in range(int(rng.integers(3, 5))):
        f = stellar(["star", "dendrite", "broad"][int(rng.integers(0, 3))])
        sc = rng.uniform(0.45, 0.65)
        f = f.resize((int(S * sc), int(S * sc)), Image.LANCZOS).rotate(rng.uniform(0, 360))
        x, y = int(S / 2 - f.width / 2 + rng.normal(0, S * 0.1)), int(S / 2 - f.height / 2 + rng.normal(0, S * 0.1))
        base.alpha_composite(f, (max(0, min(S - f.width, x)), max(0, min(S - f.height, y))))
    return base


makers = ([lambda: soft(9, 0.09)] * 3 + [lambda: soft(14, 0.12)] * 3 + [lambda: soft(6, 0.06)] * 2
          + [lambda: soft(3, 0.03, True)] * 2
          + [lambda: stellar("star")] * 2 + [lambda: stellar("dendrite")] * 4 + [lambda: stellar("fern")] * 3
          + [lambda: stellar("broad")] * 2 + [lambda: stellar("sectored")]
          + [plate] * 4 + [needle, lambda: needle(True)] + [aggregate] * 2)
assert len(makers) == 30
imgs = []
for i, make in enumerate(makers):
    im = make().resize((OUT, OUT), Image.LANCZOS)
    im.save(os.path.join(OUTDIR, "flake-%02d.png" % i), optimize=True)
    imgs.append(im)
if "--sheet" in sys.argv:
    sheet = Image.new("RGBA", (OUT * 10, OUT * 3), (30, 40, 62, 255))
    for i, im in enumerate(imgs):
        sheet.alpha_composite(im, ((i % 10) * OUT, (i // 10) * OUT))
    sheet.save(os.path.join(OUTDIR, "..", "snow-sheet.png"))
print("made 30 snowflakes in", OUTDIR)
