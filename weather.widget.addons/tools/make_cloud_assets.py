# X-Seti - Dec 2026 - Atmosphere: cloud noise for clouds.frag
#   sky/cloudnoise.png   512x512 tileable: three octaves of soft noise in R, G, B (alpha 255)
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
print("made cloudnoise.png")
