# X-Seti - Dec 2026 - Atmosphere: spring blossom sprites - 30 kinds, falling together
#   sky/petals/petal-00..29.png
#   pink:  cherry petal (deep / pale), cherry flower, double cherry, almond, plum, peach,
#          crab apple, pink magnolia petal
#   white: apple flower / petal, pear flower / petal, blackthorn, hawthorn flower / petal,
#          white cherry flower / petal, star magnolia, elderflower, horse chestnut floret, dogwood
#   blue / lilac: ceanothus, wisteria petal / floret, jacaranda, lilac floret / cluster,
#          foxglove tree (paulownia)
# 128x128, transparent; soft, slightly see-through petals with a darker or greener base, faint
# veins, and stamens on the whole flowers.
# python3 make_petal_assets.py <out-dir> [--sheet]      (writes <out-dir>/petals/)
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.join(sys.argv[1] if len(sys.argv) > 1 else "sky", "petals")
rng = np.random.default_rng(404)
S = 512
OUT = 128


def env(t, a, b):
    e = t ** a * (1 - t) ** b
    return e / e.max()


def petal_outline(kind, n=200):
    """one petal, base at (0,0), tip at (0,1), leaf units"""
    t = np.linspace(0, 1, n)
    if kind == "cherry":                      # obovate, notched tip
        w = 0.42 * env(t, 0.7, 0.18)
        tip = 1 - 0.14 * np.exp(-0.0 * t)     # notch drawn by pulling the middle of the tip down
    elif kind == "round":                     # apple, pear, blackthorn, hawthorn
        w = 0.48 * env(t, 0.55, 0.32)
    elif kind == "magnolia":
        w = 0.3 * env(t, 0.6, 0.45)
    elif kind == "wisteria":
        w = 0.5 * env(t, 0.45, 0.4)
    else:
        w = 0.4 * env(t, 0.6, 0.4)
    right = [(w[i], t[i]) for i in range(n)]
    left = [(-w[i], t[i]) for i in range(n - 1, -1, -1)]
    if kind == "cherry":                      # the notch
        right = right[:-12] + [(0.06, 0.9)]
        left = [(-0.06, 0.9)] + left[12:]
    return right + left


def place(poly, ox, oy, ang, sc):
    a = math.radians(ang)
    ca, sa = math.cos(a), math.sin(a)
    return [(ox + (x * ca + y * sa) * sc, oy + (-x * sa + y * ca) * sc) for x, y in poly]


def render(shapes, centre=None, size=0.9):
    """shapes: [(poly, base_rgb, tip_rgb, alpha)], leaf units; centre: stamens (x, y, r, rgb)"""
    allp = [p for sh in shapes for p in sh[0]]
    xs, ys = [p[0] for p in allp], [p[1] for p in allp]
    span = max(max(xs) - min(xs), max(ys) - min(ys))
    k = S * size / span
    cx = S / 2 - (max(xs) + min(xs)) / 2 * k
    cy = S / 2 + (max(ys) + min(ys)) / 2 * k
    px = lambda x, y: (cx + x * k, cy - y * k)
    out = np.zeros((S, S, 4), float)
    yy, xx = np.mgrid[0:S, 0:S]
    for poly, base, tip, alpha in shapes:
        mask = Image.new("L", (S, S), 0)
        ImageDraw.Draw(mask).polygon([px(x, y) for x, y in poly], fill=255)
        mask = mask.filter(ImageFilter.GaussianBlur(1.4))
        m = np.asarray(mask, float) / 255
        # colour from base to tip: distance from the petal's base point
        bx, by = px(*poly[0])
        d = np.sqrt((xx - bx) ** 2 + (yy - by) ** 2)
        reach = max(1.0, d[m > 0.5].max() if (m > 0.5).any() else 1.0)
        f = np.clip(d / reach, 0, 1)[..., None] ** 0.8
        rgb = np.array(base, float) * (1 - f) + np.array(tip, float) * f
        # soft light across the petal, faint veins
        rgb = rgb * (0.92 + 0.12 * np.asarray(mask.filter(ImageFilter.GaussianBlur(14)), float)[..., None] / 255)
        ang = np.arctan2(yy - by, xx - bx)
        veins = (np.abs(np.sin(ang * 26)) > 0.97) * (f[..., 0] > 0.15) * 0.06
        rgb = rgb * (1 - veins[..., None])
        a = m * alpha
        out[..., :3] = out[..., :3] * (1 - a[..., None]) + rgb * a[..., None]
        out[..., 3] = out[..., 3] + a * (1 - out[..., 3])
    out[..., 3] *= 255
    img = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA")
    if centre:
        d = ImageDraw.Draw(img)
        x0, y0, r, col = centre
        X, Y = px(x0, y0)
        R = r * k
        d.ellipse((X - R * 0.6, Y - R * 0.6, X + R * 0.6, Y + R * 0.6), fill=tuple(int(c * 0.8) for c in col) + (230,))
        for i in range(int(rng.integers(12, 20))):           # stamens with anthers
            a = rng.uniform(0, 2 * math.pi)
            ln = R * rng.uniform(1.0, 1.8)
            ex, ey = X + math.cos(a) * ln, Y + math.sin(a) * ln
            d.line((X, Y, ex, ey), fill=(250, 245, 220, 200), width=2)
            d.ellipse((ex - 5, ey - 5, ex + 5, ey + 5), fill=col + (255,))
    return img


def flower(kind, petals, base, tip, centre_col, cup=1.0):
    shapes = []
    rot = rng.uniform(0, 360)
    for i in range(petals):
        a = rot + i * 360 / petals + rng.normal(0, 4)
        shapes.append((place(petal_outline(kind), 0, 0, a, cup * rng.uniform(0.92, 1.05)), base, tip, 0.93))
    return render(shapes, centre=(0, 0, 0.18, centre_col), size=0.82)


def single(kind, base, tip, alpha=0.9, curl=0.0):
    poly = petal_outline(kind)
    if curl:                                                # a curled petal: one side narrower
        poly = [(x * (1 - curl if x < 0 else 1), y) for x, y in poly]
    return render([(poly, base, tip, alpha)], size=0.78)


def cluster(col_a, col_b, florets=26):                      # ceanothus: a puff of tiny blue florets
    shapes = []
    for _ in range(florets):
        cx, cy = rng.normal(0, 0.32), rng.normal(0, 0.42)
        c = col_a if rng.random() < 0.6 else col_b
        for j in range(5):
            shapes.append((place(petal_outline("round", 60), cx, cy, j * 72 + rng.uniform(0, 72), 0.12), c,
                           tuple(min(255, v + 30) for v in c), 0.95))
    return render(shapes, size=0.8)


def trumpet(base, tip):                                     # jacaranda: a small bell / trumpet
    t = np.linspace(0, 1, 160)
    w = 0.12 + 0.26 * t ** 2.2 + 0.03 * np.sin(t * 40) * (t > 0.85)
    poly = [(w[i], t[i]) for i in range(160)] + [(-w[i], t[i]) for i in range(159, -1, -1)]
    return render([(poly, base, tip, 0.95)], size=0.8)


def double_flower(base, tip, centre_col):
    shapes = []
    for layer, sc in ((0, 1.0), (1, 0.75), (2, 0.5)):
        rot = rng.uniform(0, 360)
        for i in range(5):
            a = rot + i * 72 + layer * 36
            shapes.append((place(petal_outline("cherry"), 0, 0, a, sc), base, tip, 0.9))
    return render(shapes, centre=(0, 0, 0.1, centre_col), size=0.85)


def star_magnolia(base, tip):
    shapes = []
    for i in range(12):
        a = i * 30 + rng.normal(0, 6)
        shapes.append((place(petal_outline("magnolia"), 0, 0, a, rng.uniform(0.85, 1.1)), base, tip, 0.9))
    return render(shapes, centre=(0, 0, 0.1, (230, 200, 120)), size=0.85)


def umbel(col, florets=40):                         # elderflower: a flat spray of tiny cream florets
    shapes = []
    for _ in range(florets):
        r, a = abs(rng.normal(0, 0.5)), rng.uniform(0, 2 * math.pi)
        cx, cy = r * math.cos(a), r * math.sin(a) * 0.75
        for j in range(5):
            shapes.append((place(petal_outline("round", 50), cx, cy, j * 72, 0.1), col, (255, 255, 245), 0.95))
    return render(shapes, size=0.82)


def dogwood(base, tip):                             # four notched bracts
    shapes = []
    for i in range(4):
        shapes.append((place(petal_outline("cherry"), 0, 0, i * 90 + 45, 1.0), base, tip, 0.93))
    return render(shapes, centre=(0, 0, 0.12, (150, 170, 80)), size=0.82)


def pea_floret(std, wing):                          # wisteria: big round standard + two wings
    shapes = [(place(petal_outline("wisteria"), 0, -0.1, 0, 1.0), std[0], std[1], 0.95)]
    for s in (-1, 1):
        shapes.append((place(petal_outline("magnolia"), 0, -0.05, s * 150, 0.6), wing[0], wing[1], 0.95))
    img = render(shapes, size=0.8)
    d = ImageDraw.Draw(img)
    d.ellipse((S / 2 - 22, S * 0.52 - 30, S / 2 + 22, S * 0.52 + 6), fill=(240, 220, 110, 200))   # yellow nectar guide
    return img


def spotted_trumpet(base, tip):                     # foxglove tree: trumpet with spotted throat
    img = trumpet(base, tip)
    d = ImageDraw.Draw(img)
    for _ in range(14):
        x, y = S / 2 + rng.normal(0, 30), S * rng.uniform(0.25, 0.45)
        d.ellipse((x - 5, y - 5, x + 5, y + 5), fill=(110, 60, 140, 200))
    return img


def lilac_cluster():
    shapes = []
    for _ in range(14):
        cx, cy = rng.normal(0, 0.28), rng.uniform(-0.5, 0.5) * (1 - 0.3 * rng.random())
        c = (176, 146, 216) if rng.random() < 0.6 else (204, 182, 234)
        rot = rng.uniform(0, 90)
        for j in range(4):
            shapes.append((place(petal_outline("round", 60), cx, cy, rot + j * 90, 0.16), c,
                           tuple(min(255, v + 25) for v in c), 0.95))
    return render(shapes, size=0.8)


CHERRY = ((236, 150, 178), (255, 228, 238))
CHERRY_PALE = ((246, 196, 212), (255, 244, 247))
WHITE_G = ((214, 230, 196), (255, 255, 252))
WHITE_P = ((240, 214, 222), (255, 252, 252))
WHITE = ((236, 236, 226), (255, 255, 255))
GOLD = (232, 196, 96)
KINDS = [
    # pink
    ("cherry petal",        lambda: single("cherry", *CHERRY, curl=rng.uniform(0, 0.35))),
    ("pale cherry petal",   lambda: single("cherry", *CHERRY_PALE, curl=rng.uniform(0, 0.35))),
    ("cherry flower",       lambda: flower("cherry", 5, *CHERRY, GOLD)),
    ("double cherry",       lambda: double_flower((226, 110, 156), (252, 200, 220), GOLD)),
    ("almond blossom",      lambda: flower("round", 5, (240, 170, 190), (255, 238, 242), (200, 90, 110))),
    ("plum blossom",        lambda: flower("round", 5, (222, 120, 160), (250, 210, 226), GOLD, 0.85)),
    ("peach blossom",       lambda: flower("cherry", 5, (214, 70, 120), (246, 150, 186), (240, 200, 110), 0.9)),
    ("crab apple",          lambda: flower("round", 5, (200, 60, 110), (248, 196, 214), GOLD)),
    ("pink magnolia petal", lambda: single("magnolia", (170, 60, 130), (250, 226, 236), 0.95, rng.uniform(0, 0.3))),
    # white
    ("apple blossom",       lambda: flower("round", 5, *WHITE_P, (220, 186, 80))),
    ("apple petal",         lambda: single("round", *WHITE_P, curl=rng.uniform(0, 0.3))),
    ("pear blossom",        lambda: flower("round", 5, *WHITE, (130, 30, 50))),
    ("pear petal",          lambda: single("round", *WHITE, curl=rng.uniform(0, 0.3))),
    ("blackthorn",          lambda: flower("round", 5, *WHITE_G, (226, 176, 70), 0.8)),
    ("hawthorn flower",     lambda: flower("round", 5, *WHITE_G, (150, 60, 70), 0.8)),
    ("hawthorn petal",      lambda: single("round", *WHITE_G, curl=rng.uniform(0, 0.3))),
    ("white cherry flower", lambda: flower("cherry", 5, *WHITE_P, GOLD)),
    ("white cherry petal",  lambda: single("cherry", *WHITE, curl=rng.uniform(0, 0.35))),
    ("star magnolia",       lambda: star_magnolia((244, 220, 228), (255, 255, 255))),
    ("elderflower",         lambda: umbel((236, 230, 196))),
    ("horse chestnut",      lambda: flower("round", 5, (236, 214, 120), (255, 252, 246), (210, 80, 70), 0.75)),
    ("dogwood",             lambda: dogwood((220, 230, 200), (255, 255, 250))),
    # blue / lilac
    ("ceanothus",           lambda: cluster((60, 90, 200), (110, 130, 224))),
    ("ceanothus (pale)",    lambda: cluster((120, 150, 230), (160, 180, 240), 20)),
    ("wisteria petal",      lambda: single("wisteria", (150, 120, 214), (222, 208, 250), curl=rng.uniform(0, 0.3))),
    ("wisteria floret",     lambda: pea_floret(((150, 120, 214), (226, 214, 250)), ((120, 96, 200), (180, 160, 236)))),
    ("jacaranda",           lambda: trumpet((104, 86, 190), (160, 140, 236))),
    ("lilac floret",        lambda: flower("round", 4, (168, 140, 214), (226, 214, 246), (240, 236, 250), 0.9)),
    ("lilac cluster",       lambda: lilac_cluster()),
    ("foxglove tree",       lambda: spotted_trumpet((150, 110, 200), (214, 196, 240))),
]

out = ROOT
os.makedirs(out, exist_ok=True)
assert len(KINDS) == 30
imgs = []
for i, (name, make) in enumerate(KINDS):
    img = make().rotate(rng.uniform(0, 360), resample=Image.BICUBIC)
    img = img.resize((OUT, OUT), Image.LANCZOS)
    img.save(os.path.join(out, "petal-%02d.png" % i), optimize=True)
    imgs.append(img)
if "--sheet" in sys.argv:
    sheet = Image.new("RGBA", (OUT * 10, OUT * 3), (40, 40, 48, 255))
    for i, im in enumerate(imgs):
        sheet.alpha_composite(im, ((i % 10) * OUT, (i // 10) * OUT))
    sheet.save(os.path.join(out, "..", "petals-sheet.png"))
print("made 30 blossoms in", out)
