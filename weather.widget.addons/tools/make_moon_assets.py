# X-Seti - Dec 2026 - Atmosphere: the moon, in 24 phases
#   sky/moon/moon-00..23.png   256x256; phase k/24 (0 new, 6 first quarter, 12 full, 18 last
#                              quarter), north up, Mare Crisium on the right, lit from the right
#                              while waxing and from the left while waning (the widget turns each
#                              image so its lit side faces the sun).
# Drawn from real lunar geography: the maria (Procellarum, Imbrium, Serenitatis, Tranquillitatis,
# Crisium, Fecunditatis, Nectaris, Nubium, Humorum, Frigoris, Vaporum, Insularum, Cognitum ...)
# where they are, bright ray craters (Tycho, Copernicus, Kepler, Aristarchus), dark-floored Plato
# and Grimaldi, thousands of small craters with relief near the terminator, highland texture,
# Lommel-Seeliger lighting (a full moon looks evenly bright), a soft terminator and earthshine on
# the dark side of a crescent. Nothing copied from photos.
# python3 make_moon_assets.py <out-dir> [--sheet]      (writes <out-dir>/moon/)
import math
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

OUTDIR = os.path.join(sys.argv[1] if len(sys.argv) > 1 else ".", "moon")
os.makedirs(OUTDIR, exist_ok=True)
rng = np.random.default_rng(1969)
N = 512                    # drawn at 2x
OUT = 256
R = N * 0.47               # disc radius in pixels

yy, xx = np.mgrid[0:N, 0:N].astype(float)
X = (xx - N / 2 + 0.5) / R
Y = -(yy - N / 2 + 0.5) / R                       # up is +
rr = X ** 2 + Y ** 2
inside = rr <= 1.0
Z = np.sqrt(np.clip(1 - rr, 0, 1))                # towards the viewer
lat = np.degrees(np.arcsin(np.clip(Y, -1, 1)))
lon = np.degrees(np.arctan2(X, Z))


def great_dist(la0, lo0):
    """angular distance (deg) from (la0, lo0) for every pixel"""
    a, b = np.radians(lat), np.radians(lon)
    a0, b0 = math.radians(la0), math.radians(lo0)
    c = np.sin(a) * math.sin(a0) + np.cos(a) * math.cos(a0) * np.cos(b - b0)
    return np.degrees(np.arccos(np.clip(c, -1, 1)))


def noise(scale, octaves=4, seed=0):
    r = np.random.default_rng(seed)
    out = np.zeros((N, N))
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        s = max(2, int(N / scale * 2 ** o))
        small = r.random((s, s))
        big = np.asarray(Image.fromarray((small * 255).astype(np.uint8)).resize((N, N), Image.BICUBIC), float) / 255
        out += amp * big
        tot += amp
        amp *= 0.5
    return out / tot


# ---- albedo: bright highlands, dark maria ----
albedo = 0.72 + 0.12 * (noise(40, 5, 1) - 0.5) + 0.05 * (noise(8, 3, 2) - 0.5)

MARIA = [  # lat, lon, radius deg (lat), radius deg (lon), darkness
    (18, -57, 30, 26, 0.42),     # Oceanus Procellarum
    (0, -50, 16, 18, 0.4),       # Procellarum, southern part
    (35, -45, 14, 18, 0.4),      # Procellarum, northern part
    (33, -16, 19, 21, 0.46),     # Imbrium
    (28, 17.5, 11, 11, 0.44),    # Serenitatis
    (8.5, 31.4, 11, 14, 0.46),   # Tranquillitatis
    (18, 25, 6, 8, 0.42),        # between Serenitatis and Tranquillitatis
    (17, 59, 7, 7.5, 0.48),      # Crisium
    (-7.8, 51.3, 11, 8, 0.4),    # Fecunditatis
    (0, 42, 6, 7, 0.38),         # joining Tranquillitatis and Fecunditatis
    (-15, 35.5, 5, 5, 0.38),     # Nectaris
    (-21, -16.6, 11, 13, 0.36),  # Nubium
    (-24.4, -38.6, 5, 5, 0.4),   # Humorum
    (56, 1.4, 4.5, 40, 0.3),     # Frigoris
    (13.3, 3.6, 4, 4, 0.36),     # Vaporum
    (7.5, -30.9, 7, 8, 0.36),    # Insularum
    (-10, -23, 5, 5, 0.34),      # Cognitum
    (2, 1, 3, 4, 0.3),           # Sinus Medii
    (45, -32, 4, 5, 0.34),       # Sinus Iridum
    (1.3, 87, 5, 4, 0.36),       # Smythii
    (13, 86, 5, 4, 0.34),        # Marginis
    (-3, -40, 6, 7, 0.3),        # between Procellarum and Humorum
]
mare = np.zeros((N, N))
edge_n = noise(18, 4, 3)
wla = (noise(14, 3, 6) - 0.5) * 9                            # warp the shores (organic shapes)
wlo = (noise(14, 3, 7) - 0.5) * 9
for la, lo, rla, rlo, dark in MARIA:
    a, b = np.radians(lat + wla - la), (lon + wlo - lo)
    d = np.sqrt((a / math.radians(rla)) ** 2 + ((b * np.cos(np.radians(lat))) / rlo) ** 2)
    d = d * (0.8 + 0.45 * edge_n)                             # ragged shores
    t = np.clip((1.3 - d) / 0.6, 0, 1)
    mare = np.maximum(mare, dark * t * t * (3 - 2 * t))
mare = mare * (0.8 + 0.4 * noise(24, 4, 5))                  # darker and lighter lava flows
albedo = albedo * (1 - mare) + 0.05 * mare * noise(10, 3, 4)

# ---- craters: relief + albedo ----
height = np.zeros((N, N))
def crater(la, lo, rad, depth=1.0, bright=0.0, dark_floor=0.0, rays=0):
    global albedo, height
    d = great_dist(la, lo) / rad
    bowl = -np.clip(1 - d ** 2, 0, 1) * depth
    rim = np.exp(-((d - 1.0) / 0.18) ** 2) * depth * 0.6
    height += (bowl + rim) * (d < 2.2)
    if bright:
        albedo = albedo + bright * np.exp(-(d / 1.3) ** 2)
    if dark_floor:
        albedo = albedo * (1 - dark_floor * np.clip((1.0 - d) / 0.3, 0, 1))
    if rays:
        ang = np.arctan2(lat - la, (lon - lo) * math.cos(math.radians(la)))
        dirs = rng.uniform(-np.pi, np.pi, rays)
        widths = rng.uniform(0.015, 0.05, rays)
        lens = rng.uniform(4, 18 if rays > 20 else 8, rays)
        ray = np.zeros((N, N))
        for t, w, L in zip(dirs, widths, lens):
            dd = np.angle(np.exp(1j * (ang - t)))
            ray = np.maximum(ray, np.exp(-(dd / w) ** 2) * np.clip(1 - d / L, 0, 1) * (d > 1.2))
        albedo = albedo + 0.16 * np.asarray(Image.fromarray((ray * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2)), float) / 255

crater(-43.3, -11.2, 2.6, 1.2, 0.35, 0, 28)     # Tycho
crater(9.6, -20.1, 2.8, 1.1, 0.25, 0, 22)       # Copernicus
crater(8.1, -38.0, 1.0, 0.8, 0.25, 0, 12)       # Kepler
crater(23.7, -47.4, 1.2, 0.8, 0.5, 0, 8)        # Aristarchus (brightest spot)
crater(51.6, -9.4, 3.2, 0.5, 0, 0.3)            # Plato, dark floor
crater(-5.2, -68.6, 5.0, 0.4, 0, 0.25)          # Grimaldi, dark floor
crater(-8.9, 61.1, 4.0, 1.0)                    # Langrenus
crater(-25.1, 60.4, 5.0, 0.9)                   # Petavius
crater(-58.4, -14.4, 7.0, 1.0)                  # Clavius
crater(-11.4, 26.4, 4.5, 0.8)                   # Theophilus
crater(-17, -1, 4.5, 0.6)                       # Ptolemaeus area
crater(44.4, 9.4, 3.0, 0.9)                     # Aristoteles
for _ in range(900):                           # many small craters, more in the highlands
    la, lo = math.degrees(math.asin(rng.uniform(-0.98, 0.98))), rng.uniform(-88, 88)
    r = float(np.clip(rng.pareto(2.2) * 0.35 + 0.25, 0.25, 4.0))
    i, j = int(N / 2 - math.sin(math.radians(la)) * R), int(N / 2 + math.cos(math.radians(la)) * math.sin(math.radians(lo)) * R)
    if 0 <= i < N and 0 <= j < N and mare[i, j] > 0.3 and rng.random() < 0.7:
        continue
    d2 = None
    crater(la, lo, r, 0.6 + rng.random() * 0.6, bright=0.06 if rng.random() < 0.1 else 0)

albedo = np.clip(albedo, 0.03, 1.15)
height = np.asarray(Image.fromarray(((height - height.min()) / (np.ptp(height) + 1e-6) * 255).astype(np.uint8))
                    .filter(ImageFilter.GaussianBlur(0.8)), float) / 255
gy, gx = np.gradient(height)


def render(p):
    E = 2 * math.pi * p
    L = np.array([math.sin(E), 0.0, -math.cos(E)])                 # sun direction
    k = 9.0 * (0.15 + 0.85 * abs(math.sin(E)))                     # relief shows near the terminator, not at full
    nx, ny, nz = X - gx * k, Y + gy * k, Z + 0 * X
    nn = np.sqrt(nx ** 2 + ny ** 2 + nz ** 2) + 1e-9
    nx, ny, nz = nx / nn, ny / nn, nz / nn
    mu0 = np.clip(nx * L[0] + ny * L[1] + nz * L[2], 0, None)
    mu0s = np.clip(X * L[0] + Y * L[1] + Z * L[2], 0, None)        # smooth sphere, for the terminator
    mu = np.clip(Z, 0.05, 1)
    lit = mu0 / (mu0 + mu + 1e-6) * 2.0                            # Lommel-Seeliger: flat full moon
    lit = lit * np.clip(mu0s * 6, 0, 1) ** 0.6                     # soft terminator
    crescent = max(0, math.cos(E))                                 # earthshine: strongest near new moon
    earth = 0.07 * crescent * (1 - np.clip(mu0s * 4, 0, 1))
    I = albedo * (lit + earth)
    rgb = np.stack([I * 248, I * 244, I * 232], axis=2)            # faintly warm grey
    a = np.clip((1 - np.sqrt(rr)) * R / 1.5, 0, 1) * inside
    # the unlit part keeps a faint dark disc (so it reads against bright skies only with earthshine)
    alpha = a * np.clip(0.18 + I * 2.2, 0, 1)
    img = Image.fromarray(np.dstack([np.clip(rgb, 0, 255), alpha * 255]).astype(np.uint8), "RGBA")
    return img.resize((OUT, OUT), Image.LANCZOS)


imgs = []
for k in range(24):
    im = render(k / 24)
    im.save(os.path.join(OUTDIR, "moon-%02d.png" % k), optimize=True)
    imgs.append(im)
if "--sheet" in sys.argv:
    s = 128
    sheet = Image.new("RGBA", (s * 8, s * 3), (8, 10, 22, 255))
    for k, im in enumerate(imgs):
        sheet.alpha_composite(im.resize((s, s), Image.LANCZOS), ((k % 8) * s, (k // 8) * s))
    sheet.save(os.path.join(OUTDIR, "..", "moon-sheet.png"))
print("made 24 moon phases in", OUTDIR)
