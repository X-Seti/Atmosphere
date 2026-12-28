#!/usr/bin/env python3
# X-Seti - Dec 2026 - Atmosphere: renders the "realistic" icon style (icons/styles/realistic)
"""Clouds as lit, noisy heaps of spheres; sun, cratered moon, rain, snow, lightning, fog.
Usage: make_realistic_icons.py OUT_DIR   (needs numpy, Pillow)"""
import math, os, random, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True)
S, F = 384, 128                    # drawn at S, saved at F
Y, X = np.mgrid[0:S, 0:S].astype(np.float32) / S * 64
K = S / 64


def noise(seed, base=4, octaves=5):
    r = np.random.RandomState(seed); out = np.zeros((S, S), np.float32); amp = 1.0
    for o in range(octaves):
        n = base * 2 ** o + 3
        g = Image.fromarray((r.rand(n, n) * 255).astype(np.uint8)).resize((S, S), Image.BICUBIC)
        out += amp * (np.asarray(g, np.float32) / 255 - .5); amp *= .55
    return out


N1, N2 = noise(3), noise(8, 6)


def blank(): return Image.new('RGBA', (S, S), (0, 0, 0, 0))
def blur(a, px): return np.asarray(Image.fromarray(np.clip(a * 255, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(px * K)), np.float32) / 255
def img(rgb, a): return Image.fromarray((np.clip(np.dstack([rgb, a]), 0, 1) * 255).astype(np.uint8), 'RGBA')
def over(*ls):
    o = blank()
    for l in ls: o.alpha_composite(l)
    return o


HEAP = [(12, 33, 9), (21, 27, 11), (31, 21, 14), (42, 25, 12), (50, 33, 9.5), (30, 34, 11), (41, 35, 10), (20, 35, 9), (36, 15, 8), (26, 17, 8)]


def cloud(x=0, y=0, k=1.0, dark=0.0, seed=0):
    n1, n2 = np.roll(N1, seed * 37, 1), np.roll(N2, seed * 53, 0)
    px, py = (X - x) / k + n1 * 2.4, (Y - y) / k + n2 * 2.4
    h = np.full((S, S), -9, np.float32)
    for cx, cy, r in HEAP:
        d2 = r * r - (px - cx) ** 2 - (py - cy) ** 2
        h = np.maximum(h, np.where(d2 > 0, np.sqrt(np.maximum(d2, 0)), -np.sqrt(np.maximum(-d2, 0)) * .5))
    base = 1 - np.clip((py - 39) / 4.5, 0, 1)                 # flattish underside
    a = np.clip((h + .2) / 4.2, 0, 1) ** .85 * base
    hs = blur(np.clip(h / 16, 0, 1), 1.5) * 16 + (n1 + n2) * .5
    gy, gx = np.gradient(hs, 1 / K)
    nz = 1 / np.sqrt(1 + gx * gx + gy * gy)
    light = np.clip((gx * .5 + gy * .75 + .75) * nz, 0, 1.15)     # from the upper left
    light = light * .62 + .42 - np.clip((py - 22) / 24, 0, 1) * .34
    top, low = np.array([1.0, .99, .97]), np.array([.50, .57, .68])
    if dark: top, low = top * (1 - .42 * dark), low * (1 - .5 * dark)
    l = np.clip(light, 0, 1)[..., None]
    return img(low * (1 - l) + top * l, a)


def sun(cx, cy, r):
    d = np.hypot(X - cx, Y - cy)
    ang = np.arctan2(Y - cy, X - cx)
    rays = .5 + .5 * np.cos(ang * 12 + .4) * .6 + .2 * np.cos(ang * 7)
    glow = np.exp(-np.maximum(d - r, 0) / (r * .42)) * .85 + np.exp(-np.maximum(d - r, 0) / (r * .75)) * .3 * rays
    core = np.clip((r - d) * 1.6 + .5, 0, 1)
    t = np.clip(d / r, 0, 1)[..., None]
    disc = np.array([1, .99, .86]) * (1 - t ** 3) + np.array([1, .80, .25]) * t ** 3
    halo = np.array([1, .70, .16])
    return img(disc * core[..., None] + halo * (1 - core[..., None]), np.maximum(core, np.clip(glow, 0, 1) * np.clip((31.5 - np.hypot(X - 32, Y - 32)) / 5, 0, 1)))


def moon(cx, cy, r):
    x, y = (X - cx) / r, (Y - cy) / r
    d2 = x * x + y * y
    z = np.sqrt(np.clip(1 - d2, 0, 1))
    lit = np.clip((-x * .72 - y * .1 + z * .42) * 2.4 + .1, 0, 1)
    tone = .90 + N1 * .22
    rnd = random.Random(5)
    for _ in range(16):
        a, q, cr = rnd.uniform(0, 6.28), rnd.uniform(0, .85), rnd.uniform(.05, .17)
        e = np.hypot(x - math.cos(a) * q, y - math.sin(a) * q) / cr
        tone -= .17 * np.clip(1 - e, 0, 1) ** .5; tone += .08 * np.exp(-((e - 1.05) / .13) ** 2)
    edge = np.clip((1 - np.sqrt(d2)) * r * 1.6 + .3, 0, 1)
    rgb = np.array([1, .97, .87]) * tone[..., None] * (lit * .95 + .05)[..., None]
    glow = np.exp(-np.maximum(np.sqrt(d2) - 1, 0) * 6) * .28 * np.clip(-x + .4, 0, 1) * np.clip((31.5 - np.hypot(X - 32, Y - 32)) / 5, 0, 1)
    a = edge * np.clip(lit * 1.1 + .16, 0, 1)
    return over(img(np.ones((S, S, 3)) * np.array([.85, .88, 1]), glow * (1 - edge)), img(rgb, a))


def rain(n, length=11, y0=41, seed=1, w=1.5):
    im = blank(); d = ImageDraw.Draw(im); r = random.Random(seed)
    for i in range(n):
        x = 15 + 35 * (i + .5) / n + r.uniform(-1, 1); y = y0 + r.uniform(0, 7); l = length * r.uniform(.8, 1.1)
        for s in range(16):
            t = s / 15; a = int(235 * (.15 + .85 * t)); ww = w * (.45 + .55 * t)
            px, py = (x - 3.2 * t) * K, (y + l * t) * K
            d.ellipse([px - ww * K, py - ww * K, px + ww * K, py + ww * K], fill=(int(110 + 60 * t), int(180 + 40 * t), 255, a))
    return im.filter(ImageFilter.GaussianBlur(.18 * K))


def snow(n, seed=2, y0=44):
    im = blank(); r = random.Random(seed)
    for i in range(n):
        x, y, q = 16 + 33 * (i + .5) / n, y0 + (i % 2) * 8 + r.uniform(-1, 1), r.uniform(3.6, 4.6)
        l = blank(); d = ImageDraw.Draw(l); rot = r.uniform(0, 1)
        for a in range(6):
            t = a * math.pi / 3 + rot; c, s = math.cos(t), math.sin(t)
            d.line([x * K, y * K, (x + c * q) * K, (y + s * q) * K], fill=(250, 253, 255, 255), width=int(1.05 * K))
            for b in (-.7, .7):
                bx, by = x + c * q * .55, y + s * q * .55
                d.line([bx * K, by * K, (bx + math.cos(t + b) * q * .38) * K, (by + math.sin(t + b) * q * .38) * K], fill=(235, 246, 255, 255), width=int(.75 * K))
        im.alpha_composite(l.filter(ImageFilter.GaussianBlur(1.1 * K))); im.alpha_composite(l)
    return im


def hail():
    im = blank()
    for x, y, r in ((18, 47, 3.3), (31, 54, 3.9), (45, 48, 3.5), (25, 60, 2.6)):
        d = np.hypot(X - x, Y - y) / r; z = np.sqrt(np.clip(1 - d * d, 0, 1))
        l = np.clip(.55 + .5 * (-(X - x) / r * .5 - (Y - y) / r * .7) + .2 * z, .3, 1)[..., None]
        im.alpha_composite(img(np.array([.93, .97, 1]) * l, np.clip((1 - d) * r * 1.8, 0, 1)))
    return im


def bolt():
    pts = [(35, 33), (29, 42), (34, 43.5), (27, 53), (31.5, 54), (24, 63)]
    l = blank(); d = ImageDraw.Draw(l)
    d.line([(x * K, y * K) for x, y in pts], fill=(255, 255, 255, 255), width=int(1.9 * K), joint='curve')
    d.line([(34 * K, 43.5 * K), (40 * K, 49 * K), (39 * K, 55 * K)], fill=(255, 255, 255, 230), width=int(1.0 * K), joint='curve')
    a = np.asarray(l.split()[3], np.float32) / 255
    g = np.clip(blur(a, 1.0) * 1.5 + blur(a, 2.6) * 1.4, 0, 1)
    return over(img(np.ones((S, S, 3)) * np.array([1, .80, .25]), g), img(np.ones((S, S, 3)) * np.array([1, .99, .86]), a))


def fog():
    a = np.zeros((S, S), np.float32)
    for y, w, x in ((40, 25, 30), (47, 26, 34), (54, 23, 29)):
        a = np.maximum(a, np.exp(-((Y - y + N1 * 3) / 2.3) ** 2) * np.clip((w - np.abs(X - x)) / 9, 0, 1) * (.88 + N2 * .5))
    return img(np.ones((S, S, 3)) * np.array([.86, .89, .94]), np.clip(a, 0, 1))


def wind():
    im = blank(); d = ImageDraw.Draw(im)
    def stroke(p, w):
        for i, (x, y) in enumerate(p):
            t = i / len(p); q = w * (.25 + .75 * math.sin(math.pi * min(1, t * 1.15)) ** .6)
            d.ellipse([(x - q) * K, (y - q) * K, (x + q) * K, (y + q) * K], fill=(214, 230, 244, 255))
    def curl(x0, y0, x1, r, up):
        p = [(x0 + (x1 - x0) * i / 120, y0 + math.sin(i / 19) * .9) for i in range(121)]
        for i in range(110):
            a = i / 110 * 4.4; q = r * (1 - i / 170)
            p.append((x1 + math.sin(a) * q, y0 + (-1 if up else 1) * (r - math.cos(a) * q)))
        return p
    stroke(curl(6, 27, 40, 7.5, True), 2.1); stroke(curl(8, 37, 48, 7, False), 2.2); stroke(curl(13, 48, 28, 5, False), 1.7)
    b = np.asarray(im.filter(ImageFilter.GaussianBlur(.35 * K)), np.float32) / 255
    return img(b[..., :3] * (.92 + N1[..., None] * .3), b[..., 3])


I = {}
for t in ('day', 'night'):
    small = sun(20, 18, 9.5) if t == 'day' else moon(20, 18, 13)
    I['clear-' + t] = sun(32, 32, 15) if t == 'day' else moon(35, 32, 23)
    I['few-' + t] = over(sun(27, 26, 13) if t == 'day' else moon(27, 26, 18), cloud(25, 27, .6))
    I['partly-' + t] = over(small, cloud(2, 12, .98))
    b = over(small, cloud(2, 4, .98, .55, 1))
    for n, e in (('drizzle', rain(4, 6, 46, 4, .95)), ('rain', rain(5)), ('snow', snow(3)), ('sleet', over(rain(3, 9, 43, 6), snow(2, 5, 48))), ('thunder', bolt())):
        I[f'{n}-{t}'] = over(b, e)
back = cloud(17, -3, .74, .35, 3)
I.update({
    'cloudy': over(back, cloud(0, 11, 1)), 'overcast': over(cloud(17, -3, .74, 1, 3), cloud(0, 11, 1, .75, 1)),
    'drizzle': over(cloud(0, 3, 1, .45), rain(5, 6, 46, 4, .95)), 'rain': over(cloud(0, 2, 1, .75), rain(6)),
    'heavyrain': over(cloud(0, 0, 1, 1.1), rain(9, 16, 40, 3, 1.6)), 'snow': over(cloud(0, 2, 1, .45), snow(3)),
    'heavysnow': over(cloud(0, 0, 1, .9), snow(5, 9, 43)), 'sleet': over(cloud(0, 2, 1, .65), rain(3, 9, 43, 6), snow(2, 5, 48)),
    'hail': over(cloud(0, 0, 1, 1), hail()), 'thunder': over(cloud(0, 0, 1, 1.25), rain(4, 10, 42, 8), bolt()),
    'fog': over(cloud(5, -4, .84, .3, 2), fog()), 'wind': wind()})
for n, v in I.items(): v.resize((F, F), Image.LANCZOS).save(os.path.join(OUT, n + '.png'))
print(len(I), 'icons')
