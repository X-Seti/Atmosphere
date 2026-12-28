#!/usr/bin/env python3
# X-Seti - Dec 2026 - Atmosphere: the small pictures of the hover details, for each icon style
"""detail-humidity, -dew, -home, -pressure, -sunrise, -sunset, -daylight and moon-0 (new) .. moon-7 (waning
crescent). Usage: make_detail_icons.py STYLES_DIR   (contents/icons/styles; the realistic ones need rsvg-convert)"""
import math, os, subprocess, sys
D = sys.argv[1]
INK = '#26233a'
LOOK = {   # outline colour, width, fills
    'colorful': dict(ink='#2b3645', w=1, op=.35, drop='#4aa8ff', drop2='#7cc4ff', sun='#ffc23a', moon='#f3e9c0', dark='#3a4460', wall='#f2e4cf', roof='#e2703a', door='#8a5a3a', dial='#eef3f8', ground='#5b8f5a', arrow='#ffffff'),
    'cartoon': dict(ink=INK, w=3, op=1, drop='#38a9ff', drop2='#7ed0ff', sun='#ffd83a', moon='#ffe98a', dark='#4a4770', wall='#fff3d6', roof='#ff6b5e', door='#a8643c', dial='#ffffff', ground='#63c26a', arrow='#ffffff'),
    'realistic': dict(ink='#000000', w=0, op=0, drop='url(#wa)', drop2='url(#wa)', sun='url(#su)', moon='url(#mo)', dark='#20242e', wall='url(#wl)', roof='url(#rf)', door='#5a3d28', dial='url(#di)', ground='url(#gr)', arrow='#ffffff'),
}
DEFS = '''<defs>
<radialGradient id="wa" cx=".36" cy=".62" r=".75"><stop offset="0" stop-color="#d6f0ff"/><stop offset=".45" stop-color="#5fb4ee"/><stop offset="1" stop-color="#1d5f9e"/></radialGradient>
<radialGradient id="su"><stop offset="0" stop-color="#fffbe0"/><stop offset=".6" stop-color="#ffd75e"/><stop offset="1" stop-color="#ffa92b"/></radialGradient>
<radialGradient id="mo" cx=".4" cy=".35" r=".8"><stop offset="0" stop-color="#fffdf2"/><stop offset="1" stop-color="#b9b19a"/></radialGradient>
<linearGradient id="wl" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#f4ead9"/><stop offset="1" stop-color="#b9a68b"/></linearGradient>
<linearGradient id="rf" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#c96a4a"/><stop offset="1" stop-color="#6f2f20"/></linearGradient>
<radialGradient id="di" cx=".4" cy=".3" r=".9"><stop offset="0" stop-color="#ffffff"/><stop offset="1" stop-color="#9fa9b6"/></radialGradient>
<linearGradient id="gr" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#5d7f5c"/><stop offset="1" stop-color="#2c4330"/></linearGradient>
</defs>'''


def make(L):
    st = f'stroke="{L["ink"]}" stroke-width="{L["w"]}" stroke-opacity="{L["op"]}" stroke-linejoin="round"' if L['w'] else ''
    def drop(x, y, k, c): return f'<path transform="translate({x} {y}) scale({k})" d="M0-22C8-9 15-1 15 8A15 15 0 0 1-15 8C-15-1-8-9 0-22z" fill="{c}" {st}/>'
    def horizon(up):
        ar = f'M32 {24 if up else 6}V{6 if up else 24}M25 {13 if up else 17}L32 {6 if up else 24}L39 {13 if up else 17}'
        rays = ''.join(f'M{32+math.cos(a)*16:.1f} {48+math.sin(a)*16:.1f}L{32+math.cos(a)*22:.1f} {48+math.sin(a)*22:.1f}' for a in [math.pi + i * math.pi / 6 for i in range(1, 6)])
        s = (f'<path d="{rays}" stroke="{L["ink"]}" stroke-width="7" stroke-linecap="round"/>' if L['w'] > 2 else '')
        s += f'<path d="{rays}" stroke="#ffb52e" stroke-width="3.4" stroke-linecap="round"/><path d="M20 48A12 12 0 0 1 44 48z" fill="{L["sun"]}" {st}/>'
        a = (f'<path d="{ar}" fill="none" stroke="{L["ink"]}" stroke-width="7.4" stroke-linecap="round" stroke-linejoin="round"/>' if L['w'] > 2 else '')
        return s + f'<rect x="4" y="48" width="56" height="8" rx="4" fill="{L["ground"]}" {st}/>' + a + f'<path d="{ar}" fill="none" stroke="{"#ffd98a" if up else "#ff9d6e"}" stroke-width="3.6" stroke-linecap="round" stroke-linejoin="round"/>'
    o = {
        'detail-humidity': drop(24, 36, 1, L['drop']) + drop(47, 40, .62, L['drop2']),
        'detail-dew': f'<path d="M6 50C20 44 44 44 58 50" fill="none" stroke="#6fbf6a" stroke-width="5" stroke-linecap="round"/>' + drop(32, 28, 1, L['drop2']),
        'detail-home': f'<path d="M14 30V56H50V30L32 14z" fill="{L["wall"]}" {st}/><path d="M6 33 32 9 58 33 53 38 32 19 11 38z" fill="{L["roof"]}" {st}/><rect x="27" y="40" width="10" height="16" fill="{L["door"]}" {st}/>',
        'detail-pressure': f'<circle cx="32" cy="32" r="24" fill="{L["dial"]}" {st}/>' + ''.join(f'<path d="M{32+math.cos(a)*19:.1f} {32+math.sin(a)*19:.1f}L{32+math.cos(a)*15:.1f} {32+math.sin(a)*15:.1f}" stroke="#55606e" stroke-width="2.4"/>' for a in [math.radians(150 + i * 40) for i in range(7)]) + '<path d="M32 32 43 20" stroke="#e0413c" stroke-width="3.6" stroke-linecap="round"/><circle cx="32" cy="32" r="3.6" fill="#3a4350"/>',
        'detail-sunrise': horizon(True), 'detail-sunset': horizon(False),
        'detail-daylight': f'<path d="M8 46A24 24 0 0 1 56 46" fill="none" stroke="#7cc4ff" stroke-width="4" stroke-dasharray="5 5" stroke-linecap="round"/><circle cx="42" cy="25" r="9" fill="{L["sun"]}" {st}/><rect x="4" y="46" width="56" height="7" rx="3.5" fill="{L["ground"]}" {st}/>',
    }
    R = 23
    spots = '<g fill="#8c8470" opacity=".28"><circle cx="24" cy="24" r="5"/><circle cx="38" cy="30" r="4"/><circle cx="29" cy="42" r="6"/><circle cx="43" cy="42" r="3"/><circle cx="36" cy="17" r="3"/></g>'
    for p in range(8):
        f = p / 8; lit = ''
        if p:
            wax = p < 4 if p != 4 else True; q = math.cos(2 * math.pi * f)          # 1 new .. -1 full
            side = 1 if wax else 0
            rx = abs(q) * R; inner = (0 if q > 0 else 1) if wax else (1 if q > 0 else 0)
            path = f'M32 {32-R}A{R} {R} 0 0 {side} 32 {32+R}A{rx:.2f} {R} 0 0 {inner} 32 {32-R}z'
            if p == 4: path = f'M32 {32-R}A{R} {R} 0 1 1 32 {32+R}A{R} {R} 0 1 1 32 {32-R}z'
            lit = f'<clipPath id="c"><path d="{path}"/></clipPath><path d="{path}" fill="{L["moon"]}"/><g clip-path="url(#c)">{spots}</g>'
        o[f'moon-{p}'] = f'<circle cx="32" cy="32" r="{R}" fill="{L["dark"]}" {st or chr(32)}/>{lit}' + (f'<circle cx="32" cy="32" r="{R}" fill="none" {st}/>' if st else '') + ('<circle cx="32" cy="32" r="23" fill="none" stroke="#aeb8cc" stroke-width="1.6" opacity=".7"/>' if p == 0 else '')
    return o


for style, L in LOOK.items():
    os.makedirs(os.path.join(D, style), exist_ok=True)
    for n, v in make(L).items():
        s = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" fill="none">{DEFS if style == "realistic" else ""}{v}</svg>\n'
        p = os.path.join(D, style, n)
        if style != 'realistic': open(p + '.svg', 'w').write(s)
        else: subprocess.run(['rsvg-convert', '-w', '128', '-o', p + '.png'], input=s.encode(), check=True)
