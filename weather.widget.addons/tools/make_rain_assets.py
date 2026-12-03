# X-Seti - Dec 2026 - Atmosphere: generate the rain-on-glass images
#
#   rain/drop-0..29.png  what you see of a drop: dark refraction rim, light gathered low inside,
#                        a sharp glint (mostly clear - the lens shader shows the wallpaper through it)
#                        30 outlines: round, oval, flattened, teardrop, running (long), lopsided,
#                        just-merged pairs and triplets
#   rain/lens-0..29.png  the same 30 outlines as lens maps for droplens.frag:
#                        R,G = where in the drop's surroundings this pixel looks (inverted lens),
#                        B = rim darkening, A = coverage
#   rain/mist.png        768x768 tileable condensation (thousands of tiny droplets)
#   rain/streak-00..29.png  falling rain (when the glass is off): 24x192 motion-blurred drops -
#                        thin / thick, long / short, faint / bright, some with a glinting head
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
VARIANTS = 30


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
    shape = seed % 10
    sx, sy = 1.0, 1.0
    if shape == 1:   sx, sy = 0.82, 1.0          # oval
    elif shape == 2: sx, sy = 1.0, 0.72          # flattened, sitting on the glass
    elif shape == 4: sx, sy = 0.62, 1.0          # running: long and narrow
    elif shape == 7: sx, sy = 0.9, 0.86          # lopsided
    xs, ys = x / sx, y / sy
    if shape == 7:
        xs = xs + 0.18 * ys
    d = np.hypot(xs, ys) / rb
    if shape == 3:                         # teardrop: pointed top, round bottom
        d = np.hypot(xs / (0.55 + 0.45 * np.clip((ys + 1) / 1.4, 0, 1)), ys) / rb
    if shape in (0, 5, 8):                 # a second, smaller lobe: a drop that has just joined another
        ox, oy, k = r.uniform(-0.3, 0.3), r.uniform(-0.5, -0.35), r.uniform(0.4, 0.5)
        d = np.minimum(d, np.hypot(x - ox, y - oy) / (k * rb))
    if shape == 8:                         # and a third: a small triplet
        ox, oy, k = r.uniform(-0.45, 0.45), r.uniform(0.35, 0.5), r.uniform(0.3, 0.38)
        d = np.minimum(d, np.hypot(x - ox, y - oy) / (k * rb))
    if shape == 6:                         # a tiny satellite droplet beside it
        ox, oy = r.choice([-0.62, 0.62]), r.uniform(-0.5, 0.4)
        d = np.minimum(d, np.hypot(x - ox, y - oy) / (0.18 * rb))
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
# falling rain streaks: a drop smeared by its fall, brightest at the head (bottom), fading up
SW, SH = 24 * 4, 192 * 4
for i in range(30):
    yy, xx = np.mgrid[0:SH, 0:SW].astype(float)
    length = rng.uniform(0.45, 1.0)
    width = rng.uniform(0.18, 0.55) if i % 5 else rng.uniform(0.6, 0.85)   # every 5th: a fat drop
    bright = rng.uniform(0.45, 1.0)
    top = SH * (1 - length)
    t = np.clip((yy - top) / (SH - top), 0, 1)                          # 0 tail .. 1 head
    cx = SW / 2 + rng.uniform(-0.08, 0.08) * SW * t
    half = SW / 2 * width * (0.35 + 0.65 * t ** 0.6)
    u = (xx - cx) / np.maximum(half, 1)
    body = np.clip(1 - u ** 2, 0, 1) * (yy >= top) * t ** rng.uniform(1.2, 2.4)
    a = body * bright
    glint = np.zeros_like(a)
    if i % 3 == 0:                                                      # a glinting head
        glint = np.exp(-(((xx - cx) / (half * 0.5 + 1)) ** 2 + ((yy - SH * 0.95) / (SW * 0.35)) ** 2))
    a = np.clip(a + glint * 0.8, 0, 1)
    rgb = np.zeros((SH, SW, 3))
    rgb[...] = (205, 222, 245)
    rgb = rgb + (255 - rgb) * np.clip(glint + t * 0.3, 0, 1)[..., None]
    im = Image.fromarray(np.dstack([rgb, a * 255]).astype(np.uint8), "RGBA").resize((24, 192), Image.LANCZOS)
    im.save(f"{out}/streak-{i:02d}.png", optimize=True)
print("made", VARIANTS, "drops,", VARIANTS, "lens maps, mist and 30 rain streaks")
