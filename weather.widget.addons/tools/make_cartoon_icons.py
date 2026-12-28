#!/usr/bin/env python3
# X-Seti - Dec 2026 - Atmosphere: draws the "cartoon" icon style (icons/styles/cartoon)
"""Thick ink outlines, flat colours and faces. Usage: make_cartoon_icons.py ../addons/contents/icons/styles/cartoon"""
import math, os, sys
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True)
INK = '#26233a'


def face(x, y, k=1, mood='smile'):
    eye = f'<ellipse cx="{x-5*k}" cy="{y}" rx="{1.9*k}" ry="{2.5*k}" fill="{INK}"/><ellipse cx="{x+5*k}" cy="{y}" rx="{1.9*k}" ry="{2.5*k}" fill="{INK}"/>'
    if mood == 'sleep':
        eye = f'<path d="M{x-7*k} {y}q{2*k} {2.4*k} {4*k} 0M{x+3*k} {y}q{2*k} {2.4*k} {4*k} 0" fill="none" stroke="{INK}" stroke-width="{1.8*k}" stroke-linecap="round"/>'
    m = {'smile': f'M{x-3.5*k} {y+4*k}q{3.5*k} {4*k} {7*k} 0', 'sleep': f'M{x-2*k} {y+5*k}q{2*k} {2*k} {4*k} 0',
         'sad': f'M{x-3*k} {y+7*k}q{3*k} {-3.4*k} {6*k} 0', 'wow': ''}[mood]
    mouth = f'<ellipse cx="{x}" cy="{y+6*k}" rx="{2*k}" ry="{2.6*k}" fill="{INK}"/>' if mood == 'wow' else \
            f'<path d="{m}" fill="none" stroke="{INK}" stroke-width="{1.9*k}" stroke-linecap="round"/>'
    cheeks = f'<circle cx="{x-9.5*k}" cy="{y+4*k}" r="{2*k}" fill="#ff7f96" opacity=".6"/><circle cx="{x+9.5*k}" cy="{y+4*k}" r="{2*k}" fill="#ff7f96" opacity=".6"/>'
    return eye + mouth + cheeks


def sun(cx, cy, r, f=True):
    p = []
    for i in range(20):
        a, q = i * math.pi / 10 - math.pi / 2, (r * 1.62 if i % 2 == 0 else r * 1.18)
        p.append(f'{cx+math.cos(a)*q:.1f},{cy+math.sin(a)*q:.1f}')
    return (f'<polygon points="{" ".join(p)}" fill="#ff9d1c" stroke="{INK}" stroke-width="2.6" stroke-linejoin="round"/>'
            f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="#ffd83a" stroke="{INK}" stroke-width="2.4"/>' + (face(cx, cy - r * .1, r / 15) if f else ''))


def moon(cx, cy, r, f=True):
    k = r / 16
    return (f'<path transform="translate({cx} {cy}) scale({k})" d="M4-16A16 16 0 1 0 15.5 6 13 13 0 0 1 4-16z" fill="#ffe98a" stroke="{INK}" stroke-width="{2.6/k}" stroke-linejoin="round"/>'
            + (face(cx - 6 * k, cy + 3 * k, k * .62, 'sleep') if f else ''))


def cloud(x, y, k=1, c='#ffffff', mood='smile'):
    s = f'<path transform="translate({x} {y}) scale({k})" d="M18 42a10 10 0 0 1-1.4-19.9A14 14 0 0 1 43.6 18 12 12 0 0 1 46 42z" fill="{c}" stroke="{INK}" stroke-width="{2.8/k}" stroke-linejoin="round"/>'
    return s + (face(x + 31 * k, y + 28 * k, k * .95, mood) if mood else '')


def drop(x, y, k=1, c='#38a9ff'):
    return f'<path transform="translate({x} {y}) scale({k})" d="M0-6C3-2 4.6 0 4.6 2.6A4.6 4.6 0 0 1-4.6 2.6C-4.6 0-3-2 0-6z" fill="{c}" stroke="{INK}" stroke-width="{1.8/k}" stroke-linejoin="round"/>'


def flake(x, y, r=5):
    d = ''.join(f'M{x-math.cos(a)*r:.1f} {y-math.sin(a)*r:.1f}L{x+math.cos(a)*r:.1f} {y+math.sin(a)*r:.1f}' for a in (math.pi / 2, math.pi / 6, 5 * math.pi / 6))
    return f'<path d="{d}" stroke="{INK}" stroke-width="5" stroke-linecap="round"/><path d="{d}" stroke="#e4f7ff" stroke-width="2.4" stroke-linecap="round"/>'


BOLT = f'<path d="M36 38 24 52h7l-4 11 14-16h-7l5-9z" fill="#ffe02e" stroke="{INK}" stroke-width="2.2" stroke-linejoin="round"/>'
GREY, DARK = '#c3d0e0', '#8896b4'
I = {}
for t in ('day', 'night'):
    big = sun(32, 32, 15) if t == 'day' else moon(32, 32, 21)
    small = sun(21, 19, 9.5, False) if t == 'day' else moon(21, 20, 13, False)
    I['clear-' + t] = big
    I['few-' + t] = (sun(27, 27, 13) if t == 'day' else moon(27, 27, 17)) + cloud(27, 29, .56, mood=None)
    I['partly-' + t] = small + cloud(3, 9, .95)
    for n, c, m, e in (('drizzle', GREY, 'smile', drop(24, 53, .75) + drop(38, 55, .75)),
                       ('rain', GREY, 'sad', drop(18, 52) + drop(31, 56) + drop(44, 52)),
                       ('snow', GREY, 'smile', flake(23, 54) + flake(40, 55)),
                       ('sleet', GREY, 'sad', drop(22, 53) + flake(40, 55)),
                       ('thunder', DARK, 'wow', BOLT)):
        I[f'{n}-{t}'] = small + cloud(3, 3, .95, c, m) + e
I.update({
    'cloudy': cloud(16, -4, .72, GREY, None) + cloud(1, 9, .95),
    'overcast': cloud(16, -4, .72, DARK, None) + cloud(1, 9, .95, GREY, 'sad'),
    'drizzle': cloud(0, 0, 1, GREY) + drop(24, 52, .75) + drop(38, 54, .75),
    'rain': cloud(0, 0, 1, GREY, 'sad') + drop(18, 52) + drop(32, 56) + drop(46, 52),
    'heavyrain': cloud(0, -3, 1, DARK, 'sad') + ''.join(drop(x, y, 1.05) for x, y in ((14, 48), (27, 54), (39, 48), (50, 54))),
    'snow': cloud(0, 0, 1, GREY) + flake(23, 54) + flake(41, 55),
    'heavysnow': cloud(0, -3, 1, DARK, 'wow') + flake(16, 50) + flake(32, 56) + flake(48, 50),
    'sleet': cloud(0, 0, 1, GREY, 'sad') + drop(22, 53) + flake(41, 55),
    'hail': cloud(0, -3, 1, DARK, 'wow') + ''.join(f'<circle cx="{x}" cy="{y}" r="4" fill="#e4f7ff" stroke="{INK}" stroke-width="2"/>' for x, y in ((18, 49), (32, 55), (46, 49))),
    'thunder': cloud(0, -3, 1, DARK, 'wow') + BOLT + drop(50, 50),
    'fog': cloud(2, -5, .95, GREY, 'sleep') + ''.join(f'<path d="{d}" stroke="{INK}" stroke-width="6.4" stroke-linecap="round"/><path d="{d}" stroke="#e8eef6" stroke-width="3" stroke-linecap="round"/>' for d in ('M10 43H48', 'M18 51H56', 'M9 59H42')),
    'wind': ''.join(f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="7.4" stroke-linecap="round"/><path d="{d}" fill="none" stroke="#bfe9ff" stroke-width="3.8" stroke-linecap="round"/>' for d in ('M8 25h32a7 7 0 1 0-7-7', 'M8 36h44a7 7 0 1 1-7 7', 'M14 47h16a5.5 5.5 0 1 1-5.5 5.5')),
})
for n, v in I.items():
    open(os.path.join(OUT, n + '.svg'), 'w').write(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" fill="none">{v}</svg>\n')
print(len(I), 'icons')
