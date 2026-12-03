# X-Seti - Dec 2026 - Atmosphere: icicle sprites - 30 kinds
#   ice/icicle-00..29.png   48x192, hanging from the top edge: slim needles, fat carrots, rippled
#                           and bumpy ones, twins joined at the top, slightly bent ones, some with
#                           a drop of water at the tip. Clear blue-white ice, frosted and whiter at
#                           the root, a bright highlight down one side.
# The widget draws each one scaled to its current length, so they get longer and thicker as
# they grow.
# python3 make_ice_assets.py <out-dir> [--sheet]      (writes <out-dir>/ice/)
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUTDIR = os.path.join(sys.argv[1] if len(sys.argv) > 1 else ".", "ice")
os.makedirs(OUTDIR, exist_ok=True)
rng = np.random.default_rng(271)
W, H = 192, 768            # drawn at 4x
OW, OH = 48, 192


def profile(kind):
    """half-width (fraction of W/2) along t = 0 (root) .. 1 (tip), and sideways bend"""
    t = np.linspace(0, 1, H)
    if kind == "needle":
        w = 0.42 * (1 - t) ** 1.1
    elif kind == "carrot":
        w = 0.95 * (1 - t) ** 1.6
    elif kind == "cone":
        w = 0.7 * (1 - t) ** 1.0
    elif kind == "rippled":
        w = 0.75 * (1 - t) ** 1.3 * (1 + 0.12 * np.sin(t * 2 * np.pi * rng.uniform(7, 11)))
    elif kind == "bumpy":
        w = 0.7 * (1 - t) ** 1.2
        for _ in range(int(rng.integers(2, 5))):                  # frozen drips that bulge
            c, s = rng.uniform(0.15, 0.8), rng.uniform(0.03, 0.06)
            w = w * (1 + 0.35 * np.exp(-((t - c) / s) ** 2))
    elif kind == "stubby":
        w = 0.9 * (1 - t) ** 0.8
    else:
        w = 0.6 * (1 - t) ** 1.3
    w = w + 0.04 * (1 - t)                                        # never a hard point at the root
    w = np.maximum(w, 0.8 * np.exp(-(t / 0.025) ** 2))            # flares where it hangs on
    bend = (rng.uniform(-0.25, 0.25) if kind != "needle" else rng.uniform(-0.1, 0.1)) * t ** 2
    return t, np.clip(w, 0, 1), bend


def icicle(kind, length=1.0, twin=False, drop=False):
    mask = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(mask)
    shapes = [(0.0, length, kind)]
    if twin:
        shapes = [(-0.33, length, kind), (0.33, length * rng.uniform(0.55, 0.8), "needle")]
    cores = []
    for ox, ln, kd in shapes:
        t, w, bend = profile(kd)
        hh = int(H * ln)
        pts_r, pts_l = [], []
        for i in range(0, hh, 2):
            ti = int(i / ln) if ln > 0 else i
            ti = min(H - 1, ti)
            cx = W / 2 + (ox + bend[ti]) * W / 2 * (0.6 if twin else 1)
            ww = w[ti] * W / 2 * (0.6 if twin else 1)
            pts_r.append((cx + ww, i))
            pts_l.append((cx - ww, i))
            cores.append((cx, i, ww))
        d.polygon(pts_r + pts_l[::-1], fill=255)
        if drop:                                                   # a water drop at the tip
            tx, ty = pts_r[-1][0] - 2, hh
            d.ellipse((tx - 12, ty - 10, tx + 12, ty + 18), fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(1.5))
    m = np.asarray(mask, float) / 255

    yy, xx = np.mgrid[0:H, 0:W].astype(float)
    # across the icicle: darker blue edges, a bright core and a highlight down one side
    across = np.zeros((H, W))
    hl = np.zeros((H, W))
    for cx, y, ww in cores:
        if ww < 1:
            continue
        row = int(y)
        u = (xx[row] - cx) / max(ww, 1)
        across[row:row + 2] = np.maximum(across[row:row + 2], np.clip(1 - np.abs(u), 0, 1))
        hl[row:row + 2] = np.maximum(hl[row:row + 2], np.exp(-((u + 0.45) / 0.14) ** 2))
    across = np.asarray(Image.fromarray((across * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3)), float) / 255
    hl = np.asarray(Image.fromarray((hl * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3)), float) / 255
    tdown = yy / H
    frost = np.clip(1 - tdown * 3.2, 0, 1)                        # white, frosted root
    rings = 0.06 * (np.sin(yy / H * 2 * np.pi * rng.uniform(14, 22)) > 0.6)
    edge_c = np.array([120, 160, 210])
    core_c = np.array([220, 238, 252])
    rgb = edge_c * (1 - across[..., None]) + core_c * across[..., None]
    rgb = rgb * (1 - rings[..., None]) + 255 * frost[..., None] * 0.6 + rgb * (1 - frost[..., None] * 0.6) * 0
    rgb = rgb + (255 - rgb) * (frost[..., None] * 0.6)
    rgb = rgb + (255 - rgb) * (hl[..., None] * 0.85)
    alpha = m * (0.55 + 0.3 * (1 - across) + 0.15 * frost) + m * hl * 0.2
    img = Image.fromarray(np.dstack([np.clip(rgb, 0, 255), np.clip(alpha, 0, 1) * 255]).astype(np.uint8), "RGBA")
    return img.resize((OW, OH), Image.LANCZOS)


recipes = ([("needle", 1.0)] * 4 + [("carrot", 0.9)] * 3 + [("cone", 1.0)] * 3 + [("rippled", 1.0)] * 4
           + [("bumpy", 1.0)] * 4 + [("stubby", 0.6)] * 2 + [("plain", 1.0)] * 2)
specials = [("needle", 1.0, True, False), ("cone", 1.0, True, False), ("rippled", 0.95, True, False),
            ("needle", 1.0, False, True), ("cone", 0.9, False, True), ("bumpy", 1.0, False, True),
            ("plain", 1.0, False, True), ("carrot", 0.85, True, True)]
imgs = []
for i in range(30):
    if i < len(recipes):
        kind, ln = recipes[i]
        im = icicle(kind, ln)
    else:
        kind, ln, tw, dr = specials[i - len(recipes)]
        im = icicle(kind, ln, tw, dr)
    im.save(os.path.join(OUTDIR, "icicle-%02d.png" % i), optimize=True)
    imgs.append(im)
if "--sheet" in sys.argv:
    sheet = Image.new("RGBA", (OW * 15, OH * 2), (34, 40, 58, 255))
    for i, im in enumerate(imgs):
        sheet.alpha_composite(im, ((i % 15) * OW, (i // 15) * OH))
    sheet.save(os.path.join(OUTDIR, "..", "ice-sheet.png"))
print("made 30 icicles in", OUTDIR)
