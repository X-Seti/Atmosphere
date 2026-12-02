# X-Seti - Dec 2026 - Atmosphere: generate the rain-on-glass images
#
#   rain/drop-0..7.png   what you see of a drop: dark refraction rim, light gathered low inside,
#                        a sharp glint (mostly clear - the lens shader shows the wallpaper through it)
#   rain/lens-0..7.png   the same 8 outlines as lens maps for droplens.frag:
#                        R,G = where in the drop's surroundings this pixel looks (inverted lens),
#                        B = rim darkening, A = coverage
#   rain/mist.png        768x768 tileable condensation (thousands of tiny droplets)
#
# python3 make_rain_assets.py <out-dir>
import os
import sys

import numpy as np
from PIL import Image

out = sys.argv[1] if len(sys.argv) > 1 else "rain"
os.makedirs(out, exist_ok=True)
rng = np.random.default_rng(1972)
SIZE = 128
VARIANTS = 8


def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def over(dst, rgb, a):
    """composite colour rgb with alpha a over dst (premultiplied RGBA float)"""
    for c in range(3):
        dst[..., c] = rgb[c] * a + dst[..., c] * (1 - a)
    dst[..., 3] = a + dst[..., 3] * (1 - a)


def outline(seed, S):
    """irregular drop outline on an SxS grid: x, y (-1..1), d (0 centre .. 1 edge), yn (0 top .. 1 bottom)"""
    r = np.random.default_rng(seed)
    y, x = np.mgrid[0:S, 0:S].astype(float)
    x = (x - S / 2 + 0.5) / (S / 2 * 0.92)
    y = (y - S / 2 + 0.5) / (S / 2 * 0.92)
    th = np.arctan2(y, x)
    blob = r.uniform(0.6, 1.6) if seed % 2 else r.uniform(0.3, 0.8)    # odd seeds: blobbier
    rb = (1 + blob * (0.07 * np.sin(2 * th + r.uniform(0, 6)) + 0.05 * np.sin(3 * th + r.uniform(0, 6))
                      + 0.03 * np.sin(4 * th + r.uniform(0, 6)) + 0.02 * np.sin(6 * th + r.uniform(0, 6)))
          + 0.09 * np.clip(np.sin(th), 0, 1))                               # heavier at the bottom
    rb *= 0.86
    d = np.hypot(x, y) / rb
    if seed % 3 == 0:                      # a second, smaller lobe: a drop that has just joined another
        ox, oy, k = r.uniform(-0.3, 0.3), r.uniform(-0.5, -0.35), r.uniform(0.4, 0.5)
        d = np.minimum(d, np.hypot(x - ox, y - oy) / (k * rb))
    yn = (y / rb + 1) / 2
    return x, y, d, yn, r


def straight(img):
    a = img[..., 3:4]
    rgb = np.where(a > 1e-4, img[..., :3] / np.maximum(a, 1e-4), 0)
    return np.concatenate([rgb, a], axis=2)


def to_image(arr, size):
    im = Image.fromarray((np.clip(arr, 0, 1) * 255).astype(np.uint8), "RGBA")
    return im.resize((size, size), Image.LANCZOS)


def drop_look(seed):
    S = SIZE * 2
    x, y, d, yn, r = outline(seed, S)
    xn = (x + 1) / 2
    inside = smooth(1.0, 0.96, d)
    img = np.zeros((S, S, 4))
    rim = smooth(0.70, 0.97, d) * (0.45 + 0.55 * (1 - yn)) * inside
    over(img, (0.02, 0.04, 0.08), 0.62 * rim)                             # dark refraction rim
    cres = np.exp(-((d - 0.74) / 0.13) ** 2) * smooth(0.45, 0.95, yn) * inside
    over(img, (0.97, 0.99, 1.0), 0.50 * cres)                             # light gathered low inside
    glow = np.exp(-(((xn - 0.5) / 0.22) ** 2 + ((yn - 0.72) / 0.16) ** 2)) * inside
    over(img, (0.9, 0.95, 1.0), 0.08 * glow)
    gx, gy = -0.34 + r.uniform(-0.05, 0.05), -0.44 + r.uniform(-0.04, 0.04)
    spec = np.exp(-(((x - gx) / 0.10) ** 2 + ((y - gy) / 0.07) ** 2)) * inside
    over(img, (1, 1, 1), np.clip(spec * 1.15, 0, 0.95))                  # sharp glint
    spec2 = np.exp(-(((x - 0.30) / 0.05) ** 2 + ((y - 0.48) / 0.035) ** 2)) * inside
    over(img, (1, 1, 1), 0.35 * spec2)
    return to_image(straight(img), SIZE)


def drop_lens(seed):
    S = SIZE * 2
    x, y, d, yn, r = outline(seed, S)
    inside = smooth(1.0, 0.96, d)
    # a drop is a wide-angle lens: it shows its surroundings upside down and shrunk,
    # bending most strongly near the rim
    bend = 0.55 + 0.75 * np.clip(d, 0, 1) ** 2
    dx = np.clip(-x * bend, -1, 1)
    dy = np.clip(-y * bend, -1, 1)
    rimdark = smooth(0.72, 0.98, d)
    arr = np.stack([dx * 0.5 + 0.5, dy * 0.5 + 0.5, rimdark, inside], axis=2)
    return to_image(arr, SIZE)             # straight alpha; Qt premultiplies on upload


looks = []
for i in range(VARIANTS):
    seed = 100 + i
    im = drop_look(seed)
    im.save(f"{out}/drop-{i}.png", optimize=True)
    looks.append(im)
    drop_lens(seed).save(f"{out}/lens-{i}.png", optimize=True)

# tileable condensation: thousands of tiny droplets, most very small
T = 768
mist = Image.new("RGBA", (T, T), (0, 0, 0, 0))
for k in range(18000):
    s = int(np.clip(rng.lognormal(0.95, 0.5), 2, 13))
    spr = looks[k % VARIANTS].resize((s, s), Image.LANCZOS)
    a = np.array(spr)
    a[..., 3] = (a[..., 3] * rng.uniform(0.5, 1.0)).astype(np.uint8)
    spr = Image.fromarray(a, "RGBA")
    px, py = int(rng.uniform(0, T)), int(rng.uniform(0, T))
    for ox in (0, -T):                     # wrap at the edges so the tile repeats seamlessly
        for oy in (0, -T):
            qx, qy = px + ox, py + oy
            if qx + s <= 0 or qy + s <= 0 or qx >= T or qy >= T:
                continue
            piece = spr.crop((max(0, -qx), max(0, -qy), s, s))
            mist.alpha_composite(piece, (max(0, qx), max(0, qy)))
mist.save(f"{out}/mist.png", optimize=True)
print("made", VARIANTS, "drops,", VARIANTS, "lens maps and mist")
