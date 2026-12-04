# X-Seti - Dec 2026 - Atmosphere: cloud noise for clouds.frag
#   sky/cloudnoise.png   512x512 tileable: three octaves of soft noise in R, G, B (alpha 255)
#   sky/wisp-00..29.png  192x288 steam plumes (white, soft alpha): leaning, curling, split, puffy, thin
# python3 make_cloud_assets.py <out-dir>      (writes <out-dir>/cloudnoise.png)
import os
import sys

import numpy as np
from PIL import Image

out = sys.argv[1] if len(sys.argv) > 1 else "sky"
os.makedirs(out, exist_ok=True)
N = 512
rng = np.random.default_rng(4242)
fy, fx = np.meshgrid(np.fft.fftfreq(N), np.fft.fftfreq(N), indexing="ij")
f = np.sqrt(fx ** 2 + fy ** 2)
f[0, 0] = 1


def octave(power, cut):
    spec = np.fft.fft2(rng.standard_normal((N, N))) / f ** power
    spec[f > cut] = 0
    n = np.real(np.fft.ifft2(spec))
    return (n - n.min()) / (n.max() - n.min())


chans = [octave(2.4, 0.06), octave(2.0, 0.15), octave(1.6, 0.35)]   # big billows, lumps, wisps
img = np.dstack([c * 255 for c in chans] + [np.full((N, N), 255.0)]).astype(np.uint8)
Image.fromarray(img, "RGBA").save(os.path.join(out, "cloudnoise.png"), optimize=True)
# steam wisps: 30 different plumes (effects/sky/wisp-00..29.png) - columns of noise, dense at the
# bottom, thinning and narrowing as they rise; some lean, some curl, some split into two stems,
# some are puffy, some thin threads. None is a solid blob: the densest part is capped.
W, H = 192, 288
yy, xx = np.mgrid[0:H, 0:W]
rng = np.random.default_rng(7)
rise = 1 - yy / H                                            # 0 at the bottom .. 1 at the top
def stem(cx0, width, lean, curlA, curlF, curlP):
    cx = W * (cx0 + lean * rise ** 1.5 + curlA * np.sin(rise * curlF + curlP))
    half = W * width * (1 - 0.5 * rise)
    u = (xx - cx) / np.maximum(half, 1)
    return np.clip(1 - u * u, 0, 1) ** 1.3
for k in range(30):
    kind = k % 5                                             # 0 lean, 1 curl, 2 split, 3 puffy, 4 thread
    lean = rng.uniform(-0.25, 0.25)
    w = {0: 0.28, 1: 0.26, 2: 0.18, 3: 0.36, 4: 0.13}[kind] * rng.uniform(0.85, 1.15)
    curlA = rng.uniform(0.03, 0.07) if kind != 1 else rng.uniform(0.09, 0.16)
    body = stem(0.5, w, lean, curlA, rng.uniform(3, 9), rng.uniform(0, 6.28))
    if kind == 2:                                            # a second stem branching off part way up
        b2 = stem(0.5, w * 0.8, lean + rng.choice([-1, 1]) * rng.uniform(0.25, 0.4),
                  rng.uniform(0.03, 0.08), rng.uniform(3, 8), rng.uniform(0, 6.28))
        body = np.maximum(body, b2 * np.clip((rise - 0.25) * 3, 0, 1))
    top = rng.uniform(0.75, 1.0)                             # how high it reaches
    body *= np.clip(rise * 3.2, 0, 1) ** 1.5 * np.clip((top - rise) / top * 1.6 + 0.1, 0, 1) ** 1.2
    ox, oy = rng.integers(0, N, 2)
    n1 = np.tile(np.roll(np.roll(chans[1], ox, 0), oy, 1)[::2, ::2], (2, 2))
    n2 = np.roll(np.roll(chans[2], oy, 0), ox, 1)
    mixw = 0.65 if kind == 3 else 0.45                       # puffy: more of the lumpy octave
    nz = n1[:H, :W] * mixw + n2[:H, :W] * (1 - mixw)
    a = np.clip(body * 1.3 * (nz * 2.3 - 0.8), 0, 1)
    a = 0.62 * (1 - np.exp(-1.6 * a)) / (1 - np.exp(-1.6))  # soft cap: never fully opaque
    a *= 0.5 + 0.5 * np.clip((nz - 0.3) * 2.2, 0, 1)          # keep the billowy texture inside
    a *= rng.uniform(0.75, 1.0)
    wisp = np.dstack([np.full((H, W), 255.0)] * 3 + [a * 255]).astype(np.uint8)
    Image.fromarray(wisp, "RGBA").save(os.path.join(out, "wisp-%02d.png" % k), optimize=True)
print("made cloudnoise.png and wisp-00..29.png")
