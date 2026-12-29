#!/usr/bin/env python3
"""X-Seti - Dec 2026 - Atmosphere: the shapes for Seasonal Holidays

Each shape is drawn in a 100 x 100 box: an outline (one closed path), its fill, and details on top.
This works out where the little lights go - evenly along the outline - and writes everything to
contents/ui/gui/holidayShapes.js. Needs: svgpathtools, fonttools and a CJK font
(for the lanterns), cairosvg and pillow (for the arcade pixels).

    tools/make_holiday_shapes.py              write holidayShapes.js
    tools/make_holiday_shapes.py --sheet F    also draw them all to F.png 
"""
import json, math, os, sys
from svgpathtools import parse_path

GAP = 10.5          # between lights, in box units


def poly(pts):
    return "M" + "L".join("%.1f %.1f" % p for p in pts) + "Z"


def star(n, r1, r2, cx=50, cy=52, turn=-90):
    return poly([(cx + (r1 if i % 2 == 0 else r2) * math.cos(math.radians(turn + i * 180 / n)),
                  cy + (r1 if i % 2 == 0 else r2) * math.sin(math.radians(turn + i * 180 / n))) for i in range(2 * n)])


def circle(cx, cy, rx, ry=None):
    ry = ry or rx
    return "M%g %gA%g %g 0 0 1 %g %gA%g %g 0 0 1 %g %gZ" % (cx, cy - ry, rx, ry, cx, cy + ry, rx, ry, cx, cy - ry)


def petals(n, r, w, cx=50, cy=52, turn=0):
    """n rounded petals as one outline"""
    d = ""
    for i in range(n):
        a, h = math.radians(turn - 90 + i * 360 / n), math.radians(180 / n)
        def at(ang, rad): return cx + rad * math.cos(ang), cy + rad * math.sin(ang)
        s, e = at(a - h, w), at(a + h, w)
        c1, c2 = at(a - h * 0.95, r * 1.18), at(a + h * 0.95, r * 1.18)
        d += ("M%.1f %.1f" % s if i == 0 else "") + "C%.1f %.1f %.1f %.1f %.1f %.1f" % (*c1, *c2, *e)
    return d + "Z"


_glyphs = {}
def glyph(ch, cx, cy, size):
    """a Chinese character as a path, so it needs no font on the computer it is shown on"""
    from fontTools.ttLib import TTCollection
    from fontTools.pens.svgPathPen import SVGPathPen
    from fontTools.pens.transformPen import TransformPen
    from fontTools.pens.boundsPen import BoundsPen
    if "font" not in _glyphs:
        _glyphs["font"] = TTCollection("/usr/share/fonts/opentype/noto/NotoSerifCJK-Bold.ttc").fonts[2]
    f = _glyphs["font"]; gs = f.getGlyphSet(); g = gs[f.getBestCmap()[ord(ch)]]
    b = BoundsPen(gs); g.draw(b); x0, y0, x1, y1 = b.bounds; k = size / max(x1 - x0, y1 - y0)
    p = SVGPathPen(gs, ntos=lambda v: ("%.1f" % v).rstrip("0").rstrip("."))
    g.draw(TransformPen(p, (k, 0, 0, -k, cx - k * (x0 + x1) / 2, cy + k * (y0 + y1) / 2)))
    return p.getCommands()


def line(d, col, w=2.5, op=1):
    return '<path d="%s" fill="none" stroke="%s" stroke-width="%g" stroke-linecap="round" stroke-linejoin="round" opacity="%g"/>' % (d, col, w, op)


def fill(d, col, op=1):
    return '<path d="%s" fill="%s" opacity="%g"/>' % (d, col, op)


def dot(x, y, r, col, op=1):
    return '<circle cx="%g" cy="%g" r="%g" fill="%s" opacity="%g"/>' % (x, y, r, col, op)


HEART = "M50 92C20 70 6 52 8 32C10 14 34 8 50 28C66 8 90 14 92 32C94 52 80 70 50 92Z"
LANTERN = "M36 18H64C84 24 92 38 92 50C92 62 84 76 64 82H36C16 76 8 62 8 50C8 38 16 24 36 18Z"
GOLD = "#f4c542"

def lantern(sign):
    ribs = "".join(line(d, "#ffb347", 1.6, .55) for d in
                   ("M50 18V82", "M42 18C28 30 28 70 42 82", "M58 18C72 30 72 70 58 82", "M37 18C14 30 14 70 37 82", "M63 18C86 30 86 70 63 82"))
    return ribs + '<circle cx="50" cy="50" r="19" fill="#d8232a"/>' + fill(glyph(sign, 50, 50, 26), "#ffe08a").replace("<path", "<path class=\"sign\"") + \
        '<rect x="34" y="12" width="32" height="7" rx="2" fill="%s"/><rect x="34" y="81" width="32" height="7" rx="2" fill="%s"/>' % (GOLD, GOLD) + \
        line("M50 88V99M44 88V96M56 88V96", GOLD, 2)

# name: (outline, top colour, bottom colour, details)
S = {
    "star": (star(5, 47, 21), "#ffe28a", "#f0a81c", line("M50 8L50 52L92 38M50 52L76 90M50 52L24 90M50 52L8 38", "#fff6d8", 1.6, .55)),
    "tree": ("M50 4L70 30H61L80 54H68L90 82H57V96H43V82H10L32 54H20L39 30H30Z", "#3fae5a", "#14693a",
             dot(50, 24, 3.2, "#ff5a4f") + dot(42, 44, 3.2, GOLD) + dot(60, 47, 3.2, "#5cc2ff") + dot(34, 72, 3.2, "#5cc2ff") + dot(52, 66, 3.2, "#ff5a4f") + dot(69, 73, 3.2, GOLD)
             + '<rect x="43" y="82" width="14" height="14" fill="#7a4a24"/>'),
    "bell": ("M50 8C58 8 62 13 62 18C76 24 78 40 79 56C80 68 86 74 92 80H8C14 74 20 68 21 56C22 40 24 24 38 18C38 13 42 8 50 8Z", "#ffdf7e", "#d99518",
             line("M22 66H78", "#fff3c4", 2.4, .7) + fill("M40 80H60C60 90 56 95 50 95C44 95 40 90 40 80Z", "#b8730c") + line("M34 30C30 40 30 48 30 56", "#fff", 3, .5)),
    "bauble": (circle(50, 56, 40), "#ff6f6a", "#b3122a",
               '<rect x="42" y="7" width="16" height="11" rx="2.5" fill="%s"/>' % GOLD + line("M11 52L24 60L37 48L50 60L63 48L76 60L89 52", "#ffe9b0", 3, .9)
               + line("M15 70C30 80 70 80 85 70", "#ffe9b0", 2, .6) + line("M24 36C29 28 36 24 42 23", "#fff", 4, .55)),
    "cane": ("M36 96V36C36 20 46 8 60 8C75 8 86 19 86 34V42H70V34C70 28 66 24 60 24C55 24 52 28 52 36V96Z", "#ffffff", "#e9eef5",
             "".join(fill(d, "#e0282e") for d in ("M36 84L52 72V84L36 96Z", "M36 60L52 48V60L36 72Z", "M36 36L52 32V38L36 49Z", "M42 17L55 25L52 31L37 28Z", "M60 8L70 10L63 24L58 24Z", "M80 17L85 26L71 30L68 26Z"))),
    "snow": (star(6, 46, 27), "#e9f6ff", "#8fc6f2", line("M50 12V92M15 32L85 72M15 72L85 32M42 20L50 28L58 20M42 84L50 76L58 84", "#ffffff", 3, .95)),

    "fu": (poly([(50, 5), (95, 50), (50, 95), (5, 50)]), "#e8313a", "#b3121f",
           line("M50 13L87 50L50 87L13 50Z", GOLD, 1.8, .9) + fill(glyph("福", 50, 50, 44), "#ffe08a").replace("<path", "<path class=\"sign\"")),
    "blossom": (petals(5, 44, 15), "#ffd9e6", "#f277a4", dot(50, 52, 8, "#d63b73", .85)
                + "".join(dot(50 + 15 * math.cos(math.radians(a)), 52 + 15 * math.sin(math.radians(a)), 2, GOLD) for a in range(0, 360, 45))),

    "heart": (HEART, "#ff6b8b", "#c8102e", line("M22 30C24 23 31 20 37 23", "#fff", 5, .55)),
    "shamrock": ("M50 52C40 46 28 34 34 20C38 11 48 13 50 22C52 13 62 11 66 20C70 29 62 40 54 49C62 42 76 38 86 46C94 53 90 63 81 63C88 70 82 80 72 78C64 76 58 68 54 60C54 74 58 86 66 94L58 97C49 88 46 76 46 60C42 68 36 76 28 78C18 80 12 70 19 63C10 63 6 53 14 46C24 38 38 42 50 52Z",
                 "#5fd068", "#128a3a", line("M50 52V26M54 54L80 56M46 54L20 56", "#d6ffd6", 1.8, .5)),
    "splash": (star(9, 46, 27, turn=-83).replace("Z", "Z"), "#ff4fa3", "#8a3ffc",
               dot(38, 42, 13, "#ffd21f", .9) + dot(62, 44, 12, "#22c1f0", .9) + dot(50, 64, 14, "#35d07f", .9) + dot(50, 50, 7, "#ffffff", .85)),
    "egg": ("M50 6C70 6 84 38 84 60C84 82 69 95 50 95C31 95 16 82 16 60C16 38 30 6 50 6Z", "#bfe8ff", "#7fb7f0",
            line("M21 42L31 50L41 40L50 50L59 40L69 50L79 42", "#ff7eb6", 4) + line("M18 72C32 64 42 80 54 72C66 64 74 78 83 70", "#ffe14d", 4.5)
            + "".join(dot(x, 60, 3, "#ffffff") for x in (28, 39, 50, 61, 72)) + line("M34 24C37 18 41 15 45 14", "#fff", 3.5, .6)),
    "daffodil": (petals(6, 45, 17), "#fff3a0", "#f7c81e", dot(50, 52, 15, "#f08a1c") + dot(50, 52, 9, "#c85f0c") + line("M50 37V41M63 45L60 47M63 59L60 57M50 67V63M37 59L40 57M37 45L40 47", "#ffd08a", 2)),

    "crescent": ("M62 6C38 8 16 27 16 52C16 77 38 95 62 94C71 94 79 91 86 86C60 88 42 72 42 50C42 28 60 12 86 14C79 9 71 6 62 6Z", "#fff0b0", "#e0a520",
                 fill(star(5, 14, 6, 68, 50), "#ffe28a")),
    "fanous": ("M50 5L62 20H70L76 32L70 74L78 84V94H22V84L30 74L24 32L30 20H38Z", "#e9b949", "#9c6410",
               fill("M36 32H64L60 72H40Z", "#37b6a9") + fill("M46 32H54L53 72H47Z", "#ffdf6b") + fill("M36 32H46L47 72H40Z", "#e0503f", .85) + fill("M54 32H64L60 72H53Z", "#4a68d8", .9)
               + line("M30 24H70M31 79H69", "#ffeeb8", 2.2, .8)),

    "pumpkin": ("M46 22C46 14 42 9 38 7L48 3C54 8 56 14 56 21C64 17 72 18 78 22C92 30 96 46 94 60C91 80 76 95 62 93C56 95 44 95 38 93C24 95 9 80 6 60C4 46 8 30 22 22C30 18 38 18 46 22Z", "#ff9a2e", "#d95b0a",
                fill("M46 22C46 14 42 9 38 7L48 3C54 8 56 14 56 21Z", "#4f7a2a") + line("M36 24C24 40 24 74 38 91M64 24C76 40 76 74 62 91", "#a84206", 2.2, .6)
                + fill("M26 44L42 50L30 57Z", "#ffe45c") + fill("M74 44L58 50L70 57Z", "#ffe45c") + fill("M24 66L34 69L40 65L48 70L54 65L62 70L68 66L76 66C70 82 58 85 50 85C42 85 30 82 24 66Z", "#ffe45c")),
    "bat": ("M50 40L55 32L59 42C68 30 80 28 97 34C88 40 86 48 87 56C80 51 74 53 71 60C66 56 60 60 50 74C40 60 34 56 29 60C26 53 20 51 13 56C14 48 12 40 3 34C20 28 32 30 41 42L45 32Z", "#5a3d86", "#24123f",
            dot(46, 46, 2.2, "#ffb020") + dot(54, 46, 2.2, "#ffb020")),
    "ghost": ("M50 6C72 6 82 24 82 46V94L70 84L60 94L50 84L40 94L30 84L18 94V46C18 24 28 6 50 6Z", "#ffffff", "#c9d3ea",
              dot(39, 40, 5.5, "#2a2440") + dot(61, 40, 5.5, "#2a2440") + '<ellipse cx="50" cy="57" rx="6" ry="8" fill="#2a2440"/>'),

    "diya": ("M50 4C60 18 63 27 60 36C58 42 54 44 53 47H94C90 74 72 88 50 88C28 88 10 74 6 47H47C46 44 42 42 40 36C37 27 40 18 50 4Z", "#e8762c", "#9a3412",
             fill("M50 4C60 18 63 27 60 36C58 43 54 46 50 47C46 46 42 43 40 36C37 27 40 18 50 4Z", "#ffb81f") + fill("M50 18C55 27 56 33 54 38C53 41 51 42 50 42C49 42 47 41 46 38C44 33 45 27 50 18Z", "#fff6c2")
             + line("M10 55H90", "#ffd98a", 3, .9) + line("M22 66L30 74L40 66L50 76L60 66L70 74L78 66", "#ffe28a", 2.6, .9)),
    "rangoli": (petals(8, 45, 26), "#ff4f8b", "#8e24aa",
                fill(petals(8, 32, 17, turn=22.5), "#ffb300") + fill(petals(8, 21, 10), "#16b5a4") + dot(50, 52, 7, "#ffffff")),

    "magen": (star(6, 47, 27.2), "#7db7ff", "#1d56c4", line("M50 13L84 71H16Z", "#ffffff", 3.2, .95) + line("M50 91L16 33H84Z", "#ffffff", 3.2, .95)),
    "dreidel": ("M45 4H55V24H82V64L50 96L18 64V24H45Z", "#69a8ff", "#1c4fb8",
                line("M18 64H82", "#ffffff", 1.8, .6) + line("M36 36V56M50 36V56M64 36V56M36 56H64", "#ffffff", 4.5, .95)),

    "balloon": ("M50 5C72 5 84 22 84 42C84 62 66 78 55 83L60 92H40L45 83C34 78 16 62 16 42C16 22 28 5 50 5Z", "#ff7a7a", "#d61f4b", line("M30 34C31 24 37 18 44 16", "#fff", 5, .55)),
    "gift": ("M10 34H32C20 24 26 8 38 12C45 14 49 22 50 28C51 22 55 14 62 12C74 8 80 24 68 34H90V54H85V94H15V54H10Z", "#5cc2ff", "#1c6fc4",
             '<rect x="43" y="34" width="14" height="60" fill="#ffd23f"/>' + line("M10 54H90", "#0f4f94", 2, .5) + line("M50 32C44 14 28 12 34 26C37 31 44 33 50 33C56 33 63 31 66 26C72 12 56 14 50 32", "#ffd23f", 4.5)),
    "cake": ("M46 26H54V40H84V60H92V94H8V60H16V40H46Z", "#ffd0e0", "#f08ab0",
             fill("M50 6C55 13 56 17 54 21C53 24 51 25 50 25C49 25 47 24 46 21C44 17 45 13 50 6Z", "#ffb81f") + '<rect x="46" y="26" width="8" height="14" fill="#7fd1ff"/>'
             + line("M16 46C22 54 28 54 33 47C39 55 45 55 50 47C56 55 62 55 67 47C72 54 78 54 84 46", "#ffffff", 5) + line("M8 70H92", "#ffffff", 3, .8)),
}
# the animals of the Chinese years, from the rat (2032, 2020 ...)
ANIMALS = "鼠牛虎兔龍蛇馬羊猴雞狗豬"
for i, ch in enumerate(ANIMALS):
    S["lantern%d" % i] = (LANTERN, "#ff4a3d", "#b80f1c", lantern(ch))


def menorah(night):
    """lit candles for this night: added from the right, with the helper candle in the middle always lit"""
    d = "".join(line("M50 %gA%g %g 0 0 1 %g 36M50 %gA%g %g 0 0 0 %g 36" % (36 + r, r, r, 50 - r, 36 + r, r, r, 50 + r), GOLD, 3.4) for r in (11, 22, 33, 44))
    d += line("M50 30V92M30 94H70", GOLD, 5)
    for i in range(9):
        x = 6 + 11 * i; mid = i == 4; y = 18 if mid else 24
        d += '<rect x="%g" y="%g" width="4.400" height="12" rx="1" fill="#eef4ff"/>' % (x - 2.2, y)
        k = (8 - i if i > 4 else 7 - i)                       # 0 is the furthest right
        if mid or k < night:
            d += dot(x, y - 5, 6.5, "#ffb020", .3) + '<ellipse cx="%g" cy="%g" rx="2.300" ry="5" fill="#ffc531"/><ellipse cx="%g" cy="%g" rx="1.100" ry="2.600" fill="#fff8d6"/>' % (x, y - 5, x, y - 4)
    return d


def lights(d):
    pts = [seg.point(k / 60) for seg in parse_path(d) for k in range(60)]
    pts.append(pts[0]); run = [0]
    for i in range(1, len(pts)): run.append(run[-1] + abs(pts[i] - pts[i - 1]))
    n = max(8, round(run[-1] / GAP)); out = []; j = 0
    for i in range(n):
        while run[j + 1] < run[-1] * i / n: j += 1
        out.append([round(pts[j].real, 1), round(pts[j].imag, 1)])
    return out


def svg(name):
    if name.startswith("menorah"): return menorah(int(name[7:]))
    d, a, b, det = S[name]
    return ('<defs><linearGradient id="f" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient></defs>'
            '<path d="%s" fill="url(#f)" stroke="#00000055" stroke-width="1"/>%s' % (a, b, d, det)).replace("#00000055", "#1a1010")


STYLES = r"""
// the same drawing in another style (list below); tint: the colour of the neon tubes, when they change
var styles = [["colour", "Full colour"], ["neon", "Neon tubes"], ["gold", "Gold"], ["silver", "Silver"], ["rose", "Rose gold"],
              ["ice", "Ice"], ["glass", "Stained glass"], ["paper", "Paper cut-outs"], ["ginger", "Gingerbread and icing"], ["candy", "Candy"], ["crystal", "Crystal"], ["doodle", "Doodle"], ["outline", "Outline"], ["stitch", "Stitched"], ["scifi", "Sci-fi hologram"], ["arcade", "Arcade pixels"], ["lights", "Lights only"]]
var RAMPS = { gold: [[92, 54, 8], [214, 158, 40], [255, 244, 200]], silver: [[70, 82, 104], [166, 182, 206], [250, 253, 255]],
              rose: [[110, 44, 48], [222, 142, 132], [255, 236, 228]], ice: [[40, 104, 168], [130, 200, 240], [245, 253, 255]],
              paper: [[196, 178, 150], [236, 224, 202], [255, 252, 244]] }
function drawing(name, style, tint) {
    var s = shapes[name], det, body = ""
    if (!s) return ""
    det = s.det
    if (style === "neon" || style === "lights") {
        // everything as lines of light: a wide faint one, a narrower one, and a pale core
        det = det.replace(/<(path|circle|ellipse|rect)(?! class)([^>]*?) fill="(#[0-9a-fA-F]{6}|#fff)"/g, '<$1$2 fill="none" stroke="$3" stroke-width="1.6"')
        if (style === "lights")                       // hardly there: the bulbs do the drawing (candles stay)
            return s.d ? '<path d="' + s.d + '" fill="#0a0e18" opacity="0.35"/><g opacity="0.22">' + det + "</g>" : s.det
        var c = tint || (lum(s.a) > 0.25 ? s.a : "#b08cff")
        if (s.d) body = tube(s.d, c, 9, 0.16) + tube(s.d, c, 5.5, 0.35) + tube(s.d, c, 2.8, 1) + tube(s.d, "#ffffff", 1, 0.8)
        return body + '<g opacity="0.85">' + det + "</g>"
    }
    if (style === "glass") {
        // coloured glass with the light behind it, in dark lead
        det = det.replace(/<(path|circle|ellipse|rect)(?! class)([^>]*?) fill="(#[0-9a-fA-F]{6}|#fff)"/g, '<$1$2 fill="$3" stroke="#15131c" stroke-width="2"')
                 .replace(/fill="none" stroke="(#[0-9a-fA-F]{6}|#fff)" stroke-width="[0-9.]+"/g, 'fill="none" stroke="#15131c" stroke-width="2.2"')
        return s.d ? '<defs><radialGradient id="f" cx="0.5" cy="0.45" r="0.65"><stop offset="0" stop-color="#ffffff"/><stop offset="0.3" stop-color="' + s.a
                     + '"/><stop offset="1" stop-color="' + s.b + '"/></radialGradient></defs><path d="' + s.d + '" fill="url(#f)" fill-opacity="0.88"/>' + det
                     + '<path d="' + s.d + '" fill="none" stroke="#15131c" stroke-width="3.6" stroke-linejoin="round"/>' : s.det
    }
    if (style === "ginger") {
        // biscuit, and every detail piped on in icing
        det = det.replace(/<(path|circle|ellipse|rect)(?! class)([^>]*?) fill="(#[0-9a-fA-F]{6}|#fff)"/g, '<$1$2 fill="none" stroke="#fffaf0" stroke-width="2.6"')
                 .replace(/fill="none" stroke="(#[0-9a-fA-F]{6}|#fff)"/g, 'fill="none" stroke="#fffaf0"').replace(/(class="sign"[^>]*?) fill="#[0-9a-f]{6}"/, '$1 fill="#fffaf0"')
        return s.d ? '<defs><linearGradient id="f" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#c98142"/><stop offset="1" stop-color="#8a4a1c"/></linearGradient></defs>'
                     + '<path d="' + s.d + '" fill="url(#f)" stroke="#6b3511" stroke-width="1.5"/>'
                     + '<g transform="translate(5.5 5.5) scale(0.89)"><path d="' + s.d + '" fill="none" stroke="#fffaf0" stroke-width="2.4" stroke-linejoin="round"/></g>' + det : s.det
    }
    if (style === "candy") {
        // boiled-sweet stripes in the shape's own colour and white, and a shine
        det = det.replace(/<(path|circle|ellipse|rect)(?! class)([^>]*?) fill="(#[0-9a-fA-F]{6}|#fff)"/g, '<$1$2 fill="$3" stroke="#ffffff" stroke-width="1.8"')
        if (name === "fu") det = det.replace(/(class="sign"[^>]*?) fill="#[0-9a-f]{6}"/, '$1 fill="#b3121f" stroke="#ffffff" stroke-width="3.5" paint-order="stroke"').replace(/(<path class="sign"[^>]*>)/, function (g) {
            return g + g.replace(/ stroke="#ffffff" stroke-width="3.5" paint-order="stroke"/, "") })
        var strong = lum(s.a) > 0.7 ? (lum(s.b) > 0.7 ? "#ff5d8f" : s.b) : s.a
        return s.d ? '<defs><linearGradient id="f" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="13" y2="13" spreadMethod="repeat"><stop offset="0" stop-color="' + strong
                     + '"/><stop offset="0.5" stop-color="' + strong + '"/><stop offset="0.54" stop-color="#ffffff"/><stop offset="0.96" stop-color="#ffffff"/><stop offset="1" stop-color="' + strong + '"/></linearGradient></defs>'
                     + '<path d="' + s.d + '" fill="url(#f)" stroke="#ffffff" stroke-width="3" stroke-linejoin="round"/><path d="' + s.d + '" fill="none" stroke="' + strong
                     + '" stroke-width="1.4" stroke-linejoin="round"/>' + det : s.det
    }
    if (style === "doodle") {
        // felt pen: colouring-in that misses the lines a little, and an edge gone round twice
        det = det.replace(/<(path|circle|ellipse|rect)(?! class)([^>]*?) fill="(#[0-9a-fA-F]{6}|#fff)"/g, '<$1$2 fill="$3" stroke="#f7f3e8" stroke-width="1.6"')
        return s.d ? '<defs><linearGradient id="f" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="4.6" y2="3" spreadMethod="repeat"><stop offset="0" stop-color="' + s.a
                     + '"/><stop offset="0.55" stop-color="' + s.a + '"/><stop offset="0.75" stop-color="' + pale(s.a, 0.45) + '"/><stop offset="1" stop-color="' + s.a + '"/></linearGradient></defs>'
                     + '<path transform="translate(2.5 2)" d="' + s.d + '" fill="url(#f)"/>' + det
                     + '<path transform="rotate(1.6 50 50)" d="' + s.d + '" fill="none" stroke="#f7f3e8" stroke-width="2.2" stroke-linejoin="round" stroke-linecap="round"/>'
                     + '<path transform="rotate(-1.4 46 54)" d="' + s.d + '" fill="none" stroke="#f7f3e8" stroke-width="1.4" stroke-linejoin="round" opacity="0.75"/>' : s.det
    }
    if (style === "stitch") {
        // knitted cloth, sewn on with big stitches: a darker edge, a running seam inside it, and a button
        det = det.replace(/<(path|circle|ellipse|rect)(?! class)([^>]*?) fill="(#[0-9a-fA-F]{6}|#fff)"/g, function (g, t, rest, c) {
                      return "<" + t + rest + ' fill="' + dull(c) + '" stroke="#fff4dc" stroke-width="1.5" stroke-dasharray="3.4 2.4"' })
                 .replace(/fill="none" stroke="(#[0-9a-fA-F]{6}|#fff)" stroke-width="[0-9.]+"/g, 'fill="none" stroke="#fff4dc" stroke-width="2" stroke-dasharray="4.5 3"')
        if (!s.d) return s.det
        var cloth = dull(s.a), dark = dull(s.b)
        return '<defs><linearGradient id="f" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="4.5" y2="0" spreadMethod="reflect"><stop offset="0" stop-color="' + dark + '"/><stop offset="0.35" stop-color="' + cloth
             + '"/><stop offset="1" stop-color="' + pale(cloth, 0.18) + '"/></linearGradient></defs><path d="' + s.d + '" fill="url(#f)" stroke="' + shade(dark, 0.6) + '" stroke-width="2.6" stroke-linejoin="round"/>'
             + knit(s.lights, shade(dark, 0.75))
             + '<g transform="translate(6 6.2) scale(0.88)"><path d="' + s.d + '" fill="none" stroke="#fff4dc" stroke-width="2.3" stroke-linecap="round" stroke-dasharray="5 3.4"/></g>' + det + button(s.lights)
    }
    if (style === "scifi") {
        // a hologram: see-through, scan lines across it, glowing edges
        det = det.replace(/<(path|circle|ellipse|rect)(?! class)([^>]*?) fill="(#[0-9a-fA-F]{6}|#fff)"/g, '<$1$2 fill="none" stroke="$3" stroke-width="1.6"').replace(/#[0-9a-fA-F]{6}|#fff/g, "#b8fbff")
        var holo = tint || "#22e6ff"
        return s.d ? '<defs><linearGradient id="f" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="0" y2="4" spreadMethod="repeat"><stop offset="0" stop-color="' + holo + '" stop-opacity="0.5"/><stop offset="0.5" stop-color="' + holo
                     + '" stop-opacity="0.5"/><stop offset="0.55" stop-color="' + holo + '" stop-opacity="0.12"/><stop offset="1" stop-color="' + holo + '" stop-opacity="0.12"/></linearGradient></defs><path d="' + s.d + '" fill="url(#f)"/>'
                     + '<g transform="translate(-1.6 0)">' + tube(s.d, "#ff3df0", 1.2, 0.6) + "</g>" + tube(s.d, holo, 6, 0.2) + tube(s.d, "#d8fdff", 1.7, 1) + '<g opacity="0.8">' + det + "</g>"
                     + '<path d="M2 14V2H14M86 2H98V14M98 86V98H86M14 98H2V86" fill="none" stroke="' + holo + '" stroke-width="1.8" opacity="0.8"/>' : s.det
    }
    if (style === "arcade") {
        // 18 x 18 pixels, worked out by the tool: one letter for each, "." is empty
        if (!s.px) return s.det
        var u = 100 / 18, rects = ""
        for (var y = 0; y < 18; y++) for (var x = 0, e; x < 18; x = e) {
            var ch = s.px[1][y * 18 + x]
            for (e = x + 1; e < 18 && s.px[1][y * 18 + e] === ch; e++) {}
            if (ch !== ".") rects += '<rect x="' + (x * u).toFixed(2) + '" y="' + (y * u).toFixed(2) + '" width="' + ((e - x) * u + 0.15).toFixed(2) + '" height="' + (u + 0.15).toFixed(2) + '" fill="' + s.px[0][ch.charCodeAt(0) - 97] + '"/>'
        }
        return rects
    }
    if (style === "outline") {
        // one clean line, nothing filled in
        det = det.replace(/<(path|circle|ellipse|rect)(?! class)([^>]*?) fill="(#[0-9a-fA-F]{6}|#fff)"/g, '<$1$2 fill="none" stroke="$3" stroke-width="1.6"')
        return s.d ? tube(s.d, lum(s.a) > 0.25 ? s.a : "#b08cff", 2.6, 1) + det : s.det
    }
    if (style === "crystal") return s.d ? crystal(s) : s.det
    var m = RAMPS[style], a = s.a, b = s.b, op = style === "ice" ? 0.8 : 1
    if (m) {
        a = ramp(m, 0.86); b = ramp(m, style === "paper" ? 0.6 : 0.36)
        det = det.replace(/#[0-9a-fA-F]{6}|#fff/g, function (h) { return ramp(m, style === "paper" ? 1.05 - 0.95 * lum(h) : 0.1 + 0.9 * lum(h)) })
    }
    var shiny = m && style !== "paper"
    if (s.d) body = '<defs><linearGradient id="f" x1="0" y1="0" x2="' + (shiny ? "0.7" : "0") + '" y2="1"><stop offset="0" stop-color="' + a + '"/>'
        + (shiny ? '<stop offset="0.45" stop-color="' + ramp(m, 0.52) + '"/><stop offset="0.6" stop-color="' + ramp(m, 0.8) + '"/>' : "")
        + '<stop offset="1" stop-color="' + b + '"/></linearGradient></defs>'
        + (style === "paper" ? '<path transform="translate(2 3)" d="' + s.d + '" fill="#000000" opacity="0.3"/>' : "")
        + '<path d="' + s.d + '" fill="url(#f)" fill-opacity="' + op + '" stroke="' + (style === "ice" ? "#ffffff" : style === "paper" ? "#b8a582" : "#1a1010") + '" stroke-width="' + (style === "ice" ? 2 : 1) + '"/>'
    return body + det
}
// cut crystal: facets between the middle and the edge, each catching the light differently, and a few glints
function crystal(s) {
    var p = s.lights, n = p.length, cx = 0, cy = 0, i, out = ""
    for (i = 0; i < n; i++) { cx += p[i][0] / n; cy += p[i][1] / n }
    function inside(x, y) {
        for (var a = 0, b = n - 1, c = false; a < n; b = a++)
            if ((p[a][1] > y) !== (p[b][1] > y) && x < (p[b][0] - p[a][0]) * (y - p[a][1]) / (p[b][1] - p[a][1]) + p[a][0]) c = !c
        return c
    }
    function clear(q) { return [0.25, 0.5, 0.75, 0.92].every(function (k) { return inside(cx + (q[0] - cx) * k, cy + (q[1] - cy) * k) }) }
    out = '<defs><linearGradient id="f" x1="0" y1="0" x2="0.8" y2="1"><stop offset="0" stop-color="#ffffff"/><stop offset="0.5" stop-color="' + pale(s.a, 0.25)
        + '"/><stop offset="1" stop-color="' + pale(s.b, 0.2) + '"/></linearGradient></defs><path d="' + s.d + '" fill="url(#f)" fill-opacity="0.9"/>'
    for (i = 0; i < n; i += 2) {
        var q = p[i], r = p[(i + 2) % n], m = p[(i + 1) % n], v = Math.sin(i * 12.9898 + 4) * 43758.5453; v -= Math.floor(v)
        if (!clear(q) || !clear(r) || !clear(m)) continue
        var hx = cx + (m[0] - cx) * 0.5, hy = cy + (m[1] - cy) * 0.5              // a second ring of facets half way out
        out += tri([[cx, cy], [cx + (q[0] - cx) * 0.55, cy + (q[1] - cy) * 0.55], [cx + (r[0] - cx) * 0.55, cy + (r[1] - cy) * 0.55]], v > 0.3 ? "#ffffff" : s.b, 0.15 + 0.45 * v)
             + tri([q, m, [hx, hy]], "#ffffff", 0.12 + 0.5 * (1 - v)) + tri([m, r, [hx, hy]], v > 0.5 ? s.b : "#ffffff", 0.2 + 0.35 * v)
    }
    out += '<path d="' + s.d + '" fill="none" stroke="#ffffff" stroke-width="1.8" stroke-linejoin="round" opacity="0.95"/>' + (s.det.match(/<path class="sign"[^>]*>/) || [""])[0]
    for (i = 0; i < 3; i++) {
        var g = p[Math.floor(n * (0.12 + i * 0.31))], x = cx + (g[0] - cx) * 0.72, y = cy + (g[1] - cy) * 0.72, z = 8 - i * 1.6
        if (inside(x, y)) out += '<path d="M' + x + " " + (y - z) + "L" + (x + 1.3) + " " + (y - 1.3) + "L" + (x + z) + " " + y + "L" + (x + 1.3) + " " + (y + 1.3) + "L" + x + " " + (y + z)
            + "L" + (x - 1.3) + " " + (y + 1.3) + "L" + (x - z) + " " + y + "L" + (x - 1.3) + " " + (y - 1.3) + 'Z" fill="#ffffff"/>'
    }
    return out
}
function pale(h, k) { return "#" + rgb(h).map(function (v) { return ("0" + Math.round(v + (255 - v) * k).toString(16)).slice(-2) }).join("") }
function shade(h, k) { return "#" + rgb(h).map(function (v) { return ("0" + Math.round(v * k).toString(16)).slice(-2) }).join("") }
function dull(h) { var l = lum(h) * 255; return "#" + rgb(h).map(function (v) { return ("0" + Math.round((v * 0.72 + l * 0.28) * 0.94).toString(16)).slice(-2) }).join("") }
function inPoly(p, x, y) {
    for (var a = 0, b = p.length - 1, c = false; a < p.length; b = a++)
        if ((p[a][1] > y) !== (p[b][1] > y) && x < (p[b][0] - p[a][0]) * (y - p[a][1]) / (p[b][1] - p[a][1]) + p[a][0]) c = !c
    return c
}
// little V stitches in rows, only on the cloth
function knit(p, col) {
    var d = ""
    for (var y = 6; y < 97; y += 6) for (var x = 4.5; x < 98; x += 9)
        if (inPoly(p, x - 3.5, y - 2) && inPoly(p, x + 3.5, y - 2) && inPoly(p, x, y + 3)) d += "M" + (x - 2.8) + " " + (y - 2) + "L" + x + " " + (y + 1.6) + "L" + (x + 2.8) + " " + (y - 2)
    return '<path d="' + d + '" fill="none" stroke="' + col + '" stroke-width="1.2" stroke-linecap="round" stroke-linejoin="round" opacity="0.4"/>'
}
function button(p) {
    var spots = [[70, 34], [68, 66], [34, 34], [50, 74], [24, 50]]
    for (var i = 0; i < spots.length; i++) {
        var x = spots[i][0], y = spots[i][1]
        if ([[-8, 0], [8, 0], [0, -8], [0, 8]].every(function (o) { return inPoly(p, x + o[0], y + o[1]) }))
            return '<circle cx="' + x + '" cy="' + y + '" r="6.5" fill="#6b4a2c" stroke="#3c2614" stroke-width="1.2"/><circle cx="' + x + '" cy="' + y + '" r="4.6" fill="none" stroke="#a57c4e" stroke-width="1"/>'
                 + '<path d="M' + (x - 1.8) + " " + (y - 1.8) + "L" + (x + 1.8) + " " + (y + 1.8) + "M" + (x + 1.8) + " " + (y - 1.8) + "L" + (x - 1.8) + " " + (y + 1.8) + '" stroke="#fff4dc" stroke-width="1.3" stroke-linecap="round"/>'
    }
    return ""
}
function tri(t, col, op) {
    return '<path d="M' + t.map(function (q) { return q[0].toFixed(1) + " " + q[1].toFixed(1) }).join("L") + 'Z" fill="' + col + '" opacity="' + op.toFixed(2) + '"/>'
}
function tube(d, col, w, op) {
    return '<path d="' + d + '" fill="none" stroke="' + col + '" stroke-width="' + w + '" stroke-linejoin="round" opacity="' + op + '"/>'
}
function rgb(h) { return h.length === 4 ? [255, 255, 255] : [1, 3, 5].map(function (i) { return parseInt(h.slice(i, i + 2), 16) }) }
function lum(h) { var c = rgb(h); return (0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2]) / 255 }
function ramp(m, v) {
    var i = v < 0.5 ? 0 : 1, k = v < 0.5 ? v * 2 : v * 2 - 1
    return "#" + [0, 1, 2].map(function (j) { return ("0" + Math.round(m[i][j] + (m[i + 1][j] - m[i][j]) * Math.min(1, k)).toString(16)).slice(-2) }).join("")
}

"""

def pixels(name):
    """the drawing as 18 x 18 pixels in at most 9 colours, with a dark edge: [colours, letters]"""
    import cairosvg, io
    from PIL import Image
    n, k = 18, 12
    im = Image.open(io.BytesIO(cairosvg.svg2png(bytestring='<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">%s</svg>' % svg(name),
                                                output_width=n * k, output_height=n * k))).convert("RGBA")
    px = {}
    for y in range(n):
        for x in range(n):
            cell = [im.getpixel((x * k + i, y * k + j)) for i in range(k) for j in range(k)]
            solid = [c for c in cell if c[3] > 127]
            if len(solid) > k * k * 0.42:
                mid = [im.getpixel((x * k + i, y * k + j)) for i in range(2, k - 2) for j in range(2, k - 2)]
                mid = [c for c in mid if c[3] > 127] or solid
                px[x, y] = tuple(sum(c[i] for c in mid) // len(mid) for i in range(3))
    strip = Image.new("RGB", (len(px), 1)); strip.putdata(list(px.values()))
    q = strip.quantize(8, method=Image.Quantize.MAXCOVERAGE, dither=Image.Dither.NONE); pal = q.getpalette()
    cols = ["#%02x%02x%02x" % tuple(pal[i * 3:i * 3 + 3]) for i in range(max(q.getdata()) + 1)]
    at = dict(zip(px, q.getdata())); dark = len(cols); cols.append("#101018"); out = ""
    for y in range(n):
        for x in range(n):
            near = any((x + a, y + b) in px for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            out += chr(97 + at[x, y]) if (x, y) in at else chr(97 + dark) if near else "."
    return [cols, out]


names = list(S) + ["menorah%d" % n for n in range(1, 9)]
data = {n: {"d": S[n][0], "a": S[n][1], "b": S[n][2], "det": S[n][3], "lights": lights(S[n][0]), "px": pixels(n)} if n in S
        else {"d": "", "a": "", "b": "", "det": svg(n), "lights": [], "px": pixels(n)} for n in names}
here = os.path.dirname(os.path.abspath(__file__))
out = os.path.join(here, "../addons/contents/ui/gui/holidayShapes.js")
with open(out, "w") as f:
    f.write("// X-Seti - Atmosphere: shapes for Seasonal Holidays. Made by tools/make_holiday_shapes.py - change them there.\n"
            "// In a 100 x 100 box: d the outline, a and b its colours (top, bottom), det the details; lights: where the bulbs go.\n"
            ".pragma library\n" + STYLES + "var shapes = {\n")
    f.write(",\n".join('  "%s": %s' % (n, json.dumps(data[n], ensure_ascii=False, separators=(",", ":"))) for n in names) + "\n}\n")
# the full-colour drawings as pictures, to start your own from (code/holiday-folder.sh copies them)
ex = os.path.join(here, "../addons/contents/ui/effects/holidays")
os.makedirs(ex, exist_ok=True)
for n in S:
    if not n.startswith("lantern") or n == "lantern7":
        with open(os.path.join(ex, n.rstrip("7") + ".svg"), "w") as f:
            f.write('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100" width="512" height="512">' + svg(n) + "</svg>\n")
print(len(names), "shapes,", os.path.getsize(out) // 1024, "kB")
if "--sheet" in sys.argv:
    import cairosvg
    show = [n for n in names if not n.startswith("lantern") or n == "lantern7"]
    show = [n for n in show if not n.startswith("menorah") or n in ("menorah3", "menorah8")]
    cols = 7; rows = math.ceil(len(show) / cols); o = ""
    for i, n in enumerate(show):
        o += '<g transform="translate(%d %d)">%s%s<text x="50" y="112" font-size="8" fill="#aab" text-anchor="middle">%s</text></g>' % (
            10 + i % cols * 120, 12 + i // cols * 124, svg(n).replace('id="f"', 'id="f%d"' % i).replace("url(#f)", "url(#f%d)" % i),
            "".join('<circle cx="%g" cy="%g" r="4.500" fill="#ffe9a0" opacity=".35"/><circle cx="%g" cy="%g" r="2.200" fill="#fffbe6"/>' % (*q, *q) for q in data[n]["lights"]), n)
    cairosvg.svg2png(bytestring='<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d"><rect width="100%%" height="100%%" fill="#131a2c"/>%s</svg>' % (cols * 120, rows * 124 + 8, o),
                     write_to=sys.argv[sys.argv.index("--sheet") + 1] + ".png", output_width=1400)
