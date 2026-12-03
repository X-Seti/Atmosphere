# X-Seti - Dec 2026 - Atmosphere: autumn leaf sprites, one set per region
#   sky/leaves/uk/leaf-00..29.png   UK & Europe: English oak, sycamore, horse chestnut, beech,
#                                   silver birch, ash, hawthorn, field maple, lime, hazel, rowan,
#                                   sweet chestnut
#   sky/leaves/us/leaf-00..29.png   USA: red / white oak, red / sugar maple, sweetgum, tulip tree,
#                                   sassafras, hickory, aspen, American sycamore, dogwood, ginkgo,
#                                   elm, birch
#   sky/leaves/ca/leaf-00..29.png   Canada: sugar / red / silver maple, trembling aspen, paper
#                                   birch, red oak, basswood, ash, beech, elm, willow, mountain ash
# 128x128, tip up, stem down, transparent. Each leaf: its own outline (simple, lobed, palmate or
# compound), veins, stem, two-tone autumn colour, drier edge, sometimes blotches and a fold.
# python3 make_leaf_assets.py <out-dir> [--sheet]      (writes <out-dir>/leaves/<set>/)
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.join(sys.argv[1] if len(sys.argv) > 1 else "sky", "leaves")
rng = np.random.default_rng(1910)
S = 512                       # drawing size (4x)
OUT = 128

PALETTE = {                   # (main, second)
    "red":     ((176, 38, 22), (222, 92, 30)),
    "scarlet": ((206, 46, 26), (240, 128, 36)),
    "crimson": ((150, 20, 30), (205, 50, 36)),
    "orange":  ((224, 110, 24), (244, 178, 50)),
    "gold":    ((228, 170, 40), (198, 118, 30)),
    "yellow":  ((238, 206, 70), (192, 174, 54)),
    "brown":   ((126, 72, 34), (172, 108, 50)),
    "rust":    ((160, 70, 30), (206, 112, 40)),
    "late":    ((148, 150, 52), (216, 130, 36)),   # green turning
    "plum":    ((118, 30, 44), (184, 62, 42)),
    "tan":     ((176, 128, 70), (140, 92, 48)),
}


# ---------------------------------------------------------------- outline helpers
def env(t, a, b):
    e = t ** a * (1 - t) ** b
    return e / e.max()


def saw(t, teeth, depth):
    return 1.0 + depth * (((t * teeth) % 1.0) - 0.5)


def blade(w, n=240):
    """simple leaf: half-widths w(t) along a midrib from (0,0) to (0,1) -> polygon"""
    t = np.linspace(0, 1, n)
    ww = w(t)
    return [(ww[i], t[i]) for i in range(n)] + [(-ww[i], t[i]) for i in range(n - 1, -1, -1)]


def chaikin(pts, it=3):
    for _ in range(it):
        new = []
        for i in range(len(pts)):
            a, b = np.array(pts[i]), np.array(pts[(i + 1) % len(pts)])
            new += [tuple(0.75 * a + 0.25 * b), tuple(0.25 * a + 0.75 * b)]
        pts = new
    return pts


def mirror(half):
    """right-hand half outline from base (0,y0) to tip (0,y1) -> closed outline"""
    return half + [(-x, y) for x, y in reversed(half)]


def place(poly, ox, oy, ang, sc):
    """move a leaf-unit shape (base at origin, tip up) to (ox, oy), turned by ang (deg from up)"""
    a = math.radians(ang)
    ca, sa = math.cos(a), math.sin(a)
    return [(ox + (x * ca + y * sa) * sc, oy + (-x * sa + y * ca) * sc) for x, y in poly]


def palmate(lobes, sharp, base, teeth, notch=0.65, n=720):
    """lobes: [(angle deg, length)], around the stem point at (0,0)"""
    th = np.linspace(-np.pi / 2, 1.5 * np.pi, n)
    r = np.full(n, base)
    for ang, length in lobes:
        a = math.radians(ang + rng.normal(0, 3))
        d = np.angle(np.exp(1j * (th - a)))
        r = np.maximum(r, base + (length - base) * np.exp(-(d / sharp) ** 2))
    if teeth:
        r = r * (1 + teeth * (((th * 30 / np.pi) % 1.0) - 0.5))
    d0 = np.angle(np.exp(1j * (th + np.pi / 2)))
    r = r * (1 - notch * np.exp(-(d0 / 0.12) ** 2))
    poly = [(r[i] * math.cos(th[i]), r[i] * math.sin(th[i])) for i in range(n)]
    veins = [[(0, 0), (math.cos(math.radians(a)) * l * 0.9, math.sin(math.radians(a)) * l * 0.9)] for a, l in lobes]
    return [poly], veins


def pinnate_veins(length, count, spread, angle=50):
    v = [[(0, 0), (0, length)]]
    for i in range(1, count):
        f = i / count
        y = length * f
        ln = spread * math.sin(math.pi * min(1, f * 1.1))
        for s in (-1, 1):
            v.append([(0, y), (s * ln, y + ln * math.tan(math.radians(90 - angle)) * 0.6)])
    return v


# ---------------------------------------------------------------- leaf kinds
# each returns (polygons, veins): leaf units, base of the blade / stem point at (0,0), tip up
def k_english_oak():
    lob = lambda t: 0.5 + 0.5 * np.abs(np.sin(np.pi * (t * 4.5 + 0.25))) ** 0.6
    w = lambda t: 0.40 * env(t, 0.45, 0.65) * lob(t) * (1 + 0.5 * np.exp(-(t / 0.05) ** 2))
    return [blade(w)], pinnate_veins(1, 6, 0.3)


def k_white_oak():
    lob = lambda t: 0.35 + 0.65 * np.abs(np.sin(np.pi * (t * 3.5 + 0.2))) ** 0.5
    w = lambda t: 0.44 * env(t, 0.55, 0.5) * lob(t)
    return [blade(w)], pinnate_veins(1, 5, 0.38, 45)


def k_red_oak():
    f = lambda t: np.abs(np.sin(np.pi * (t * 3.5 + 0.15)))
    lob = lambda t: 0.32 + 0.68 * f(t) ** 3 + 0.06 * (f(t) > 0.985)
    w = lambda t: 0.48 * env(t, 0.5, 0.45) * lob(t)
    return [blade(w)], pinnate_veins(1, 5, 0.42, 40)


def k_hawthorn():
    f = lambda t: np.abs(np.sin(np.pi * (t * 2.6 + 0.1)))
    w = lambda t: 0.45 * env(t, 0.55, 0.35) * (0.25 + 0.75 * f(t) ** 2.2) * saw(t, 30, 0.08)
    return [blade(w)], pinnate_veins(1, 4, 0.4, 40)


def k_birch(double=False):
    w = lambda t: 0.40 * env(t, 0.45, 0.9) * saw(t, 26, 0.12) * (saw(t, 52, 0.06) if double else 1)
    return [blade(w)], pinnate_veins(1, 8, 0.3)


def k_beech(teeth=False):
    w = lambda t: 0.36 * env(t, 0.6, 0.75) * (saw(t, 14, 0.1) if teeth else 1 + 0.04 * np.sin(t * np.pi * 14))
    return [blade(w)], pinnate_veins(1, 9, 0.32, 55)


def k_elm():
    w = lambda t: 0.40 * env(t, 0.5, 0.75) * saw(t, 22, 0.16)
    poly = [(x * (1.12 if x > 0 else 1), y) for x, y in blade(w)]     # lopsided base
    return [poly], pinnate_veins(1, 10, 0.34, 50)


def k_willow():
    w = lambda t: 0.12 * env(t, 0.6, 0.9) * saw(t, 40, 0.06)
    return [blade(w)], pinnate_veins(1, 12, 0.08)


def k_hazel():
    w = lambda t: 0.48 * env(t, 0.35, 0.45) * (1 - 0.45 * np.clip((t - 0.82) / 0.18, 0, 1)) * saw(t, 24, 0.1) * saw(t, 48, 0.05)
    return [blade(w)], pinnate_veins(1, 7, 0.36)


def k_aspen():
    w = lambda t: 0.5 * env(t, 0.42, 0.42) * (1 - 0.35 * np.clip((t - 0.85) / 0.15, 0, 1)) * saw(t, 20, 0.07)
    return [blade(w)], pinnate_veins(1, 5, 0.36, 40)


def k_dogwood():
    w = lambda t: 0.33 * env(t, 0.6, 0.7)
    veins = [[(0, 0), (0, 1)]]
    for f in (0.15, 0.3, 0.45, 0.6):
        for s in (-1, 1):
            veins.append([(0, f), (s * 0.2, f + 0.2), (s * 0.24, f + 0.38), (s * 0.12, min(0.95, f + 0.52))])
    return [blade(w)], veins


def k_sweet_chestnut():
    w = lambda t: 0.22 * env(t, 0.55, 0.7) * saw(t, 18, 0.35)
    return [blade(w)], pinnate_veins(1, 17, 0.2, 45)


def k_lime():
    s = np.linspace(0, 2 * np.pi, 400)
    x = 16 * np.sin(s) ** 3
    y = 13 * np.cos(s) - 5 * np.cos(2 * s) - 2 * np.cos(3 * s) - np.cos(4 * s)
    k = 1 + 0.035 * np.sign(np.sin(s * 60))
    poly = [(x[i] / 32 * k[i], (-y[i] + 6) / 32 * k[i] + 0.1) for i in range(400)]
    return [poly], [[(0, 0.08), (0, 0.95)], [(0, 0.1), (0.3, 0.45)], [(0, 0.1), (-0.3, 0.45)],
                    [(0, 0.35), (0.3, 0.65)], [(0, 0.35), (-0.3, 0.65)]]


def k_ginkgo():
    th = np.linspace(math.radians(25), math.radians(155), 300)
    r = 0.9 * (1 + 0.025 * np.sin(th * 40)) * (1 - 0.28 * np.exp(-((th - np.pi / 2) / 0.05) ** 2))
    poly = [(0.0, 0.0)] + [(r[i] * math.cos(th[i]) * 1.1, r[i] * math.sin(th[i])) for i in range(299, -1, -1)]
    veins = [[(0, 0), (math.cos(math.radians(a)) * 0.8, math.sin(math.radians(a)) * 0.8)] for a in (45, 65, 90, 115, 135)]
    return [poly], veins


def k_tulip():
    half = [(0.0, 0.0), (0.2, -0.02), (0.44, 0.12), (0.52, 0.36), (0.38, 0.5), (0.42, 0.62),
            (0.54, 0.82), (0.47, 0.99), (0.22, 0.92), (0.0, 0.84)]
    return [chaikin(mirror(half), 2)], [[(0, 0), (0, 0.84)], [(0, 0.1), (0.42, 0.3)], [(0, 0.1), (-0.42, 0.3)],
                                     [(0, 0.45), (0.45, 0.85)], [(0, 0.45), (-0.45, 0.85)]]


def k_sassafras(three=False):
    right = [(0.0, 0.0), (0.18, 0.05), (0.3, 0.3), (0.28, 0.5), (0.42, 0.62), (0.52, 0.82),
             (0.44, 0.94), (0.32, 0.82), (0.2, 0.64), (0.16, 0.86), (0.0, 1.0)]
    left = [(-0.2, 0.86), (-0.3, 0.58), (-0.26, 0.28), (-0.14, 0.05)]
    if three:
        left = [(-x, y) for x, y in reversed(right[1:-1])]
    veins = [[(0, 0), (0, 0.95)], [(0, 0.25), (0.4, 0.82)]] + ([[(0, 0.25), (-0.4, 0.82)]] if three else [])
    return [chaikin(right + left)], veins


def k_maple():           # Norway / generic
    return palmate([(90, 1.0), (40, 0.86), (140, 0.86), (-15, 0.55), (195, 0.55)], 0.28, 0.32, 0.10)


def k_sugar_maple():
    return palmate([(90, 1.0), (35, 0.9), (145, 0.9), (-20, 0.55), (200, 0.55)], 0.44, 0.46, 0.05)


def k_red_maple():
    return palmate([(90, 1.0), (30, 0.78), (150, 0.78), (-25, 0.32), (205, 0.32)], 0.36, 0.36, 0.16)


def k_silver_maple():
    return palmate([(90, 1.0), (32, 0.95), (148, 0.95), (-22, 0.6), (202, 0.6)], 0.26, 0.3, 0.14)


def k_field_maple():
    return palmate([(90, 0.85), (30, 0.8), (150, 0.8), (-20, 0.55), (200, 0.55)], 0.42, 0.5, 0.0)


def k_sweetgum():
    return palmate([(90, 1.0), (18, 0.92), (162, 0.92), (-45, 0.7), (225, 0.7)], 0.34, 0.36, 0.05)


def k_sycamore():        # sycamore maple / American sycamore (plane): broad, shallow lobes
    return palmate([(90, 1.0), (30, 0.8), (150, 0.8), (-20, 0.45), (200, 0.45)], 0.45, 0.45, 0.06)


def leaflet(width, teeth=0.0, a=0.5, b=0.7):
    w = lambda t: width * env(t, a, b) * (saw(t, 14, teeth) if teeth else 1)
    return blade(w, 120)


def k_horse_chestnut():
    polys, veins = [], []
    n = 7 if rng.random() < 0.6 else 5
    for a in np.linspace(-84, 84, n):
        ln = 1.0 - 0.5 * (abs(a) / 84) ** 1.4
        polys.append(place(leaflet(0.16, 0.1, 1.3, 0.35), 0, 0.02, a, ln))
        veins.append(place([(0, 0.0), (0, 0.95)], 0, 0.02, a, ln))
    return polys, veins


def compound_pinnate(pairs, size, teeth, terminal=1.0, stalk=0.08):
    polys, veins = [], [[(0, 0), (0, 1.0)]]
    for i in range(pairs):
        y = stalk + (1.0 - stalk - 0.12) * i / max(1, pairs - 1)
        ln = size * (0.85 + 0.25 * i / max(1, pairs))
        for s in (-1, 1):
            polys.append(place(leaflet(0.28, teeth), 0, y, s * 62, ln))
    polys.append(place(leaflet(0.28, teeth), 0, 0.98, 0, size * 1.1 * terminal))
    return polys, veins


def k_ash():
    return compound_pinnate(int(rng.integers(4, 6)), 0.34, 0.08)


def k_rowan():
    return compound_pinnate(int(rng.integers(6, 8)), 0.22, 0.25)


def k_hickory():
    return compound_pinnate(2, 0.55, 0.1, terminal=1.25, stalk=0.3)


KINDS = {
    "english_oak": (k_english_oak, ["brown", "rust", "gold", "tan"]),
    "white_oak": (k_white_oak, ["plum", "brown", "rust"]),
    "red_oak": (k_red_oak, ["red", "rust", "crimson", "brown"]),
    "hawthorn": (k_hawthorn, ["red", "rust", "gold"]),
    "birch": (lambda: k_birch(False), ["yellow", "gold"]),
    "paper_birch": (lambda: k_birch(True), ["yellow", "gold", "late"]),
    "beech": (lambda: k_beech(False), ["rust", "orange", "tan", "brown"]),
    "am_beech": (lambda: k_beech(True), ["gold", "tan", "rust"]),
    "elm": (k_elm, ["yellow", "late"]),
    "willow": (k_willow, ["yellow", "late"]),
    "hazel": (k_hazel, ["yellow", "gold", "late"]),
    "aspen": (k_aspen, ["yellow", "gold", "orange"]),
    "dogwood": (k_dogwood, ["plum", "crimson", "red"]),
    "sweet_chestnut": (k_sweet_chestnut, ["brown", "gold", "rust"]),
    "lime": (k_lime, ["yellow", "gold", "late"]),
    "ginkgo": (k_ginkgo, ["yellow", "gold"]),
    "tulip": (k_tulip, ["yellow", "gold", "orange"]),
    "sassafras": (lambda: k_sassafras(rng.random() < 0.5), ["orange", "scarlet", "gold", "red"]),
    "maple": (k_maple, ["gold", "orange", "yellow"]),
    "sugar_maple": (k_sugar_maple, ["orange", "scarlet", "gold", "red"]),
    "red_maple": (k_red_maple, ["scarlet", "crimson", "red", "plum"]),
    "silver_maple": (k_silver_maple, ["yellow", "gold", "late"]),
    "field_maple": (k_field_maple, ["yellow", "gold"]),
    "sweetgum": (k_sweetgum, ["plum", "scarlet", "orange", "gold"]),
    "sycamore": (k_sycamore, ["gold", "brown", "late", "tan"]),
    "horse_chestnut": (k_horse_chestnut, ["brown", "gold", "rust", "late"]),
    "ash": (k_ash, ["yellow", "late", "plum"]),
    "rowan": (k_rowan, ["red", "orange", "scarlet"]),
    "hickory": (k_hickory, ["gold", "yellow"]),
}

SETS = {
    "uk": {"english_oak": 4, "sycamore": 3, "horse_chestnut": 3, "beech": 3, "birch": 3, "ash": 2,
           "hawthorn": 2, "field_maple": 2, "lime": 2, "hazel": 2, "rowan": 2, "sweet_chestnut": 2},
    "us": {"red_oak": 3, "white_oak": 2, "red_maple": 3, "sugar_maple": 3, "sweetgum": 3, "tulip": 3,
           "sassafras": 2, "hickory": 2, "aspen": 2, "sycamore": 2, "dogwood": 2, "ginkgo": 1,
           "elm": 1, "birch": 1},
    "ca": {"sugar_maple": 6, "red_maple": 4, "silver_maple": 2, "aspen": 4, "paper_birch": 3,
           "red_oak": 3, "lime": 2, "ash": 2, "am_beech": 1, "elm": 1, "willow": 1, "rowan": 1},
}


# ---------------------------------------------------------------- drawing
def smooth_noise(size, scale):
    small = rng.random((max(2, size // scale), max(2, size // scale)))
    return np.asarray(Image.fromarray((small * 255).astype(np.uint8)).resize((size, size), Image.BICUBIC)) / 255.0


def draw_leaf(path, kind, colour):
    polys, veins = KINDS[kind][0]()
    stem_len = 0.22 if kind not in ("willow", "ash", "rowan", "hickory") else 0.14
    allp = [p for poly in polys for p in poly] + [(0, -stem_len)]
    xs, ys = [p[0] for p in allp], [p[1] for p in allp]
    span = max(max(xs) - min(xs), max(ys) - min(ys))
    k = S * 0.9 / span
    cx = S / 2 - (max(xs) + min(xs)) / 2 * k
    cy = S / 2 + (max(ys) + min(ys)) / 2 * k
    px = lambda x, y: (cx + x * k, cy - y * k)

    mask = Image.new("L", (S, S), 0)
    md = ImageDraw.Draw(mask)
    for poly in polys:
        md.polygon([px(x, y) for x, y in poly], fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(1.1))
    m = np.asarray(mask, float) / 255

    c1, c2 = (np.array(c, float) for c in PALETTE[colour])
    nz = smooth_noise(S, 48)
    yy, xx = np.mgrid[0:S, 0:S] / S
    mix = np.clip(0.55 * nz + 0.45 * (1 - yy) + rng.normal(0, 0.08), 0, 1)[..., None]
    rgb = c1 * (1 - mix) + c2 * mix
    if rng.random() < 0.6:                                     # folded along the midrib
        rgb = rgb * np.where(xx < cx / S, 0.9, 1.05)[..., None]
    edge = np.asarray(mask.filter(ImageFilter.GaussianBlur(9)), float) / 255
    rgb = rgb * (0.7 + 0.3 * np.clip((edge - 0.35) / 0.65, 0, 1))[..., None]
    if rng.random() < 0.4:                                     # tar spots / decay
        spots = Image.new("L", (S, S), 0)
        sd = ImageDraw.Draw(spots)
        for _ in range(int(rng.integers(2, 9))):
            r = rng.uniform(5, 22)
            x, y = rng.uniform(0.2, 0.8) * S, rng.uniform(0.2, 0.8) * S
            sd.ellipse((x - r, y - r * rng.uniform(0.6, 1), x + r, y + r), fill=int(rng.uniform(90, 200)))
        sp = np.asarray(spots.filter(ImageFilter.GaussianBlur(4)), float)[..., None] / 255
        rgb = rgb * (1 - 0.55 * sp) + np.array([70, 38, 20]) * 0.55 * sp

    vimg = Image.new("L", (S, S), 0)
    vd = ImageDraw.Draw(vimg)
    for line in veins:
        vd.line([px(x, y) for x, y in line], fill=170, width=4 if len(veins) < 8 else 3, joint="curve")
    v = (np.asarray(vimg.filter(ImageFilter.GaussianBlur(0.8)), float) / 255 * m)[..., None]
    rgb = rgb * (1 - 0.3 * v) + 255 * 0.3 * v * np.clip(rgb / 255 + 0.3, 0, 1)

    img = Image.fromarray(np.dstack([np.clip(rgb, 0, 255), m * 255]).astype(np.uint8), "RGBA")
    d = ImageDraw.Draw(img)
    stem_c = tuple(int(c) for c in (c1 * 0.5 + np.array([90, 60, 30]) * 0.5)) + (255,)
    bend = rng.uniform(-0.06, 0.06)
    d.line([px(bend * (i / 10) ** 2, -stem_len * i / 10) for i in range(11)], fill=stem_c, width=8, joint="curve")
    if kind in ("ash", "rowan", "hickory"):
        d.line([px(0, 0), px(0, 0.98)], fill=stem_c, width=6)

    if rng.random() < 0.5:
        img = img.transpose(Image.FLIP_LEFT_RIGHT)
    img = img.rotate(rng.uniform(-12, 12), resample=Image.BICUBIC, center=(S / 2, S / 2))
    img.resize((OUT, OUT), Image.LANCZOS).save(path, optimize=True)


for name, counts in SETS.items():
    out = os.path.join(ROOT, name)
    os.makedirs(out, exist_ok=True)
    order = [k for k, c in counts.items() for _ in range(c)]
    assert len(order) == 30, (name, len(order))
    seen = {}
    for i, kind in enumerate(order):
        cols = KINDS[kind][1]
        n = seen.get(kind, 0)
        seen[kind] = n + 1
        draw_leaf(os.path.join(out, "leaf-%02d.png" % i), kind, cols[n % len(cols)])
    if "--sheet" in sys.argv:
        sheet = Image.new("RGBA", (OUT * 10, OUT * 3), (40, 40, 48, 255))
        for i in range(30):
            sheet.alpha_composite(Image.open(os.path.join(out, "leaf-%02d.png" % i)), ((i % 10) * OUT, (i // 10) * OUT))
        sheet.save(os.path.join(ROOT, "sheet-%s.png" % name))
    print("made 30 leaves in", out)
