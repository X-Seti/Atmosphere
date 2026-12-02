# X-Seti - Dec 2026 - Atmosphere: frost and fog textures
#   sky/frost.png   1024x1024 tileable ice-fern crystals (white, alpha) for frost.frag
#   sky/fog.png     512x512 tileable soft noise (white, alpha) for drifting fog and frost edges
# python3 make_sky_assets.py <out-dir>
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

out = sys.argv[1] if len(sys.argv) > 1 else "sky"
os.makedirs(out, exist_ok=True)
rng = np.random.default_rng(2612)

# ---- fog: periodic fractal noise (filtered white noise is seamless by construction)
N = 512
white = rng.standard_normal((N, N))
fy, fx = np.meshgrid(np.fft.fftfreq(N), np.fft.fftfreq(N), indexing="ij")
f = np.sqrt(fx ** 2 + fy ** 2)
f[0, 0] = 1
spec = np.fft.fft2(white) / f ** 1.9
noise = np.real(np.fft.ifft2(spec))
noise = (noise - noise.min()) / (noise.max() - noise.min())
alpha = np.clip((noise - 0.25) / 0.75, 0, 1) ** 1.4
fog = np.zeros((N, N, 4), np.uint8)
fog[..., :3] = 255
fog[..., 3] = (alpha * 255).astype(np.uint8)
Image.fromarray(fog, "RGBA").save(f"{out}/fog.png", optimize=True)

# ---- frost: branching crystals (ferns) drawn at 2x and wrapped at the edges
T = 1024
S = 2
img = Image.new("L", (T * S, T * S), 0)
d = ImageDraw.Draw(img)


def branch(x, y, ang, length, width, depth):
    if length < 3 or depth > 4:
        return
    steps = max(2, int(length / 6))
    px, py = x, y
    for i in range(steps):
        ang += rng.normal(0, 0.08)
        nx = px + math.cos(ang) * length / steps
        ny = py + math.sin(ang) * length / steps
        for ox in (-T * S, 0, T * S):
            for oy in (-T * S, 0, T * S):
                d.line((px + ox, py + oy, nx + ox, ny + oy), fill=int(150 + 100 * rng.random()),
                       width=max(1, int(width)))
        # side shoots at ~60 degrees, alternating, getting shorter
        if depth < 4 and rng.random() < 0.55:
            side = 1 if i % 2 else -1
            branch(nx, ny, ang + side * (math.pi / 3 + rng.normal(0, 0.1)),
                   length * (0.25 + 0.25 * rng.random()), max(1, width * 0.65), depth + 1)
        px, py = nx, ny


for _ in range(420):
    branch(rng.uniform(0, T * S), rng.uniform(0, T * S), rng.uniform(0, 2 * math.pi),
           rng.uniform(40, 220) * S / 2, 2.2, 0)
img = img.filter(ImageFilter.GaussianBlur(0.8)).resize((T, T), Image.LANCZOS)
a = np.asarray(img).astype(float) / 255
# a faint frosted haze between the crystals
haze = np.asarray(Image.open(f"{out}/fog.png").resize((T, T)).getchannel("A")).astype(float) / 255
a = np.clip(a * 0.95 + haze * 0.18, 0, 1)
frost = np.zeros((T, T, 4), np.uint8)
frost[..., 0] = 235
frost[..., 1] = 245
frost[..., 2] = 255
frost[..., 3] = (a * 255).astype(np.uint8)
Image.fromarray(frost, "RGBA").save(f"{out}/frost.png", optimize=True)
print("made fog.png and frost.png")
