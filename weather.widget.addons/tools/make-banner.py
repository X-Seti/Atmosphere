#!/usr/bin/env python3
# X-Seti (Mooheda) - Dec 2026 - Atmosphere Weather - make the README title banner
#
# Joins effect screenshots side by side into one wide banner, each cut on a slant so the
# seams read as "/" (snow / rain / butterflies / petals / leaves / hail), with a soft blend
# across each seam.
#
#   python3 make-banner.py out.png snow.png rain.png butterflies.png petals.png leaves.png hail.png
#   options:  --size 1600x400   --slant 0.35 (seam lean, as a share of the height)
#             --blend 110 (px of soft fade between pictures)   --line 3 (draw a bright / at each seam)
#             --labels "Snow,Rain,..."   (optional captions)
#             --title "Atmosphere" --subtitle "Weather Widget Plus"   (text across the middle)
# Needs: python3 + Pillow (python-pillow).
import argparse
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageOps

ap = argparse.ArgumentParser()
ap.add_argument("out")
ap.add_argument("images", nargs="+")
ap.add_argument("--size", default="1600x400")
ap.add_argument("--slant", type=float, default=0.35)
ap.add_argument("--blend", type=int, default=110)
ap.add_argument("--labels", default="")
ap.add_argument("--title", default="", help='big text across the middle, e.g. "Atmosphere"')
ap.add_argument("--subtitle", default="", help='smaller line under the title, e.g. "Weather Widget Plus"')
ap.add_argument("--font", default="", help="a .ttf for the title (default: a light sans the system has)")
ap.add_argument("--line", type=int, default=0, help="width of a bright / drawn at each seam (default 0: none, the pictures fade into each other)")
a = ap.parse_args()

W, H = (int(v) for v in a.size.lower().split("x"))
n = len(a.images)
lean = a.slant * H                      # how far each seam leans, top to bottom
seg = (W + lean) / n                    # width of each band along its centre line
banner = Image.new("RGB", (W, H), "black")

for i, path in enumerate(a.images):
    # band i runs between seam i and seam i+1; a seam at s goes from (s + lean, 0) to (s, H): "/"
    left, right = i * seg - lean, (i + 1) * seg - lean
    x0 = max(0, int(left) - a.blend)
    x1 = min(W, int(right + lean) + a.blend)
    # fill the band's bounding box with the picture, cropped to cover it
    img = ImageOps.fit(Image.open(path).convert("RGB"), (x1 - x0, H), Image.LANCZOS)
    mask = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(mask)
    lt = left if i > 0 else -lean - a.blend * 2          # no seam at the outer edges
    rt = right if i < n - 1 else W + a.blend * 2
    d.polygon([(lt + lean, 0), (rt + lean, 0), (rt, H), (lt, H)], fill=255)
    if a.blend > 0:
        mask = mask.filter(ImageFilter.GaussianBlur(a.blend / 2))
    layer = Image.new("RGB", (W, H))
    layer.paste(img, (x0, 0))
    banner = Image.composite(layer, banner, mask)

# the "/" at each seam: a thin bright line with a soft glow
if a.line > 0 and n > 1:
    glow = Image.new("L", (W, H), 0)
    core = Image.new("L", (W, H), 0)
    for i in range(1, n):
        s = i * seg - lean
        ImageDraw.Draw(glow).line([(s + lean, 0), (s, H)], fill=255, width=a.line * 5)
        ImageDraw.Draw(core).line([(s + lean, 0), (s, H)], fill=255, width=a.line)
    glow = glow.filter(ImageFilter.GaussianBlur(a.line * 3)).point(lambda v: v * 0.45)
    white = Image.new("RGB", (W, H), (240, 236, 255))
    banner = Image.composite(white, banner, glow)
    banner = Image.composite(white, banner, core.filter(ImageFilter.GaussianBlur(0.6)))

if a.labels:
    labels = [t.strip() for t in a.labels.split(",")]
    d = ImageDraw.Draw(banner)
    try:
        font = ImageFont.truetype("DejaVuSans-Bold.ttf", max(14, H // 15))
    except OSError:
        font = ImageFont.load_default()
    ty = H - H // 8                                   # text baseline area, near the bottom
    shift = lean * (1 - (ty + H // 30) / H)           # how far the seams have leaned at that height
    for i, text in enumerate(labels[:n]):
        lo = max(0, i * seg - lean + shift)           # the band's visible span at the label's height
        hi = min(W, (i + 1) * seg - lean + shift)
        tw = d.textlength(text, font=font)
        x = (lo + hi) / 2 - tw / 2
        d.text((x + 2, ty + 2), text, font=font, fill=(0, 0, 0))
        d.text((x, ty), text, font=font, fill=(240, 236, 255))


# title across the middle, with a soft dark halo behind it so it reads over any picture
def find_font(paths, size):
    for p in paths:
        try:
            return ImageFont.truetype(p, size)
        except OSError:
            pass
    return ImageFont.load_default()

if a.title:
    light = [a.font] if a.font else []
    light += ["Poppins-Light.ttf", "/usr/share/fonts/truetype/google-fonts/Poppins-Light.ttf",
              "/usr/share/fonts/TTF/Poppins-Light.ttf", "NotoSans-Light.ttf", "/usr/share/fonts/noto/NotoSans-Light.ttf",
              "DejaVuSans-ExtraLight.ttf", "DejaVuSans.ttf"]
    tsize = int(min(H * 0.30, W * 0.105))                 # fits wide banners and 2:1 previews alike
    tfont = find_font(light, tsize)
    sfont = find_font(light, int(tsize * 0.35))
    d = ImageDraw.Draw(banner)
    tw = d.textlength(a.title, font=tfont)
    tb = d.textbbox((0, 0), a.title, font=tfont)
    th = tb[3] - tb[1]
    sh = 0
    if a.subtitle:
        sb = d.textbbox((0, 0), a.subtitle, font=sfont)
        sh = sb[3] - sb[1]
    gap = int(tsize * 0.2) if a.subtitle else 0
    top = (H - (th + gap + sh)) / 2 - tb[1]
    tx = (W - tw) / 2
    # halo: the text shapes, spread and blurred, darkening what's behind
    halo = Image.new("L", (W, H), 0)
    hd = ImageDraw.Draw(halo)
    hd.text((tx, top), a.title, font=tfont, fill=255)
    if a.subtitle:
        sw = d.textlength(a.subtitle, font=sfont)
        hd.text(((W - sw) / 2, top + tb[1] + th + gap - sb[1]), a.subtitle, font=sfont, fill=255)
    halo = halo.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(H * 0.07)).point(lambda v: min(255, v * 1.6))
    banner = Image.composite(Image.new("RGB", (W, H), (4, 2, 12)), banner, halo.point(lambda v: v * 0.75))
    # a faint glow, then the letters
    glow = Image.new("L", (W, H), 0)
    ImageDraw.Draw(glow).text((tx, top), a.title, font=tfont, fill=255)
    banner = Image.composite(Image.new("RGB", (W, H), (190, 160, 255)), banner,
                             glow.filter(ImageFilter.GaussianBlur(H * 0.025)).point(lambda v: v * 0.5))
    d = ImageDraw.Draw(banner)
    d.text((tx, top), a.title, font=tfont, fill=(246, 242, 255))
    if a.subtitle:
        d.text(((W - sw) / 2, top + tb[1] + th + gap - sb[1]), a.subtitle, font=sfont, fill=(214, 204, 240))

banner.save(a.out)
print(f"✅ {a.out}  {W}x{H}, {n} pictures")
