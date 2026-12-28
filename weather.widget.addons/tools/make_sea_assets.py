#!/usr/bin/env python3
# X-Seti - Dec 2026 - Atmosphere: land shapes and shipping areas for the sea maps
#this belongs in weather.widget.addons/tools/make_sea_assets.py - Version: 1
"""
Writes, for the map's sea layers:
    contents/ui/land/<x>_<y>.js   var land = closed shapes, in the same tiles and numbers as ui/map
    contents/ui/land/index.js     which tiles have a file, and which are all land
    contents/code/sea-areas.js    the 31 areas of the UK shipping forecast, and where to put their names
Land is Natural Earth 1:10m (public domain). The areas' corners are the published ones, as degrees and
minutes; where an area meets a coast it follows the coast, which the land shapes take care of.

Usage: make_sea_assets.py GEOJSON_DIR CONTENTS_DIR        (needs shapely)
"""
##Methods list -
# project, polygons, degrees
import json, math, os, sys
import numpy as np
from shapely.geometry import LineString, Point, Polygon, box, shape
from shapely.ops import polylabel, transform, unary_union

SRC, OUT = sys.argv[1:3]
Z, U = 6, 4096
N = 1 << Z

AREAS = """Southeast Iceland|63.35N 18.00W, 61.10N 11.30W, 63.20N 7.30W, 65.00N 13.35W
Faeroes|63.20N 7.30W, 61.10N 11.30W, 59.30N 7.15W, 61.50N 2.30W
Fair Isle|61.50N 2.30W, 59.30N 7.15W, 58.40N 5.00W, 58.30N 3.00W, 58.30N 0.00W, 61.00N 0.00W
Viking|61.00N 0.00W, 61.00N 4.00E, 58.30N 4.00E, 58.30N 0.00W
North Utsire|61.00N 4.00E, 61.00N 5.00E, 59.00N 5.35E, 59.00N 4.00E
South Utsire|59.00N 4.00E, 59.00N 5.35E, 57.45N 7.30E, 57.45N 4.00E
Cromarty|57.00N 2.10W, 57.00N 1.00W, 58.30N 1.00W, 58.30N 3.00W
Forties|58.30N 1.00W, 58.30N 4.00E, 56.00N 4.00E, 56.00N 1.00W
Fisher|57.45N 4.00E, 56.00N 4.00E, 56.00N 8.10E, 57.05N 8.35E, 57.45N 7.30E
Forth|55.40N 1.50W, 56.00N 1.00W, 57.00N 1.00W, 57.00N 2.10W
Tyne|54.15N 0.20W, 54.15N 0.45E, 56.00N 1.00W, 55.40N 1.50W
Dogger|56.00N 1.00W, 54.15N 0.45E, 54.15N 4.00E, 56.00N 4.00E
German Bight|56.00N 8.10E, 56.00N 4.00E, 54.15N 4.00E, 53.35N 4.40E, 52.45N 4.40E
Humber|52.45N 1.40E, 52.45N 4.40E, 53.35N 4.40E, 54.15N 4.00E, 54.15N 0.20W
Thames|51.15N 1.25E, 51.15N 2.55E, 52.45N 4.40E, 52.45N 1.40E
Dover|50.45N 0.15E, 50.15N 1.30E, 51.15N 2.55E, 51.15N 1.25E
Wight|50.35N 1.55W, 49.45N 1.55W, 50.15N 1.30E, 50.45N 0.15E
Portland|50.25N 3.30W, 48.50N 3.30W, 49.45N 1.55W, 50.35N 1.55W
Plymouth|50.05N 5.45W, 50.00N 6.15W, 48.27N 6.15W, 48.27N 4.45W, 48.50N 3.30W, 50.25N 3.30W
Biscay|48.27N 6.15W, 43.35N 6.15W, 48.27N 4.45W
FitzRoy|48.27N 15.00W, 41.00N 15.00W, 41.00N 8.40W, 43.35N 6.15W, 48.27N 6.15W
Trafalgar|35.00N 15.00W, 35.00N 6.15W, 41.00N 8.40W, 41.00N 15.00W
Sole|50.00N 6.15W, 50.00N 15.00W, 48.27N 15.00W, 48.27N 6.15W
Fastnet|51.35N 10.00W, 50.00N 10.00W, 50.00N 6.15W, 52.30N 6.15W
Lundy|52.30N 6.15W, 50.00N 6.15W, 50.05N 5.45W, 52.00N 5.05W
Irish Sea|54.50N 5.05W, 54.45N 5.45W, 52.30N 6.15W, 52.00N 5.05W
Shannon|53.30N 15.00W, 50.00N 15.00W, 50.00N 10.00W, 51.35N 10.00W, 53.30N 10.05W
Rockall|58.00N 10.00W, 58.00N 15.00W, 53.30N 15.00W, 53.30N 10.05W, 54.20N 10.00W
Malin|57.00N 5.50W, 57.00N 10.00W, 54.20N 10.00W, 54.45N 5.45W, 54.50N 5.05W
Hebrides|60.35N 10.00W, 57.00N 10.00W, 57.00N 5.50W, 58.40N 5.00W
Bailey|62.25N 15.00W, 58.00N 15.00W, 58.00N 10.00W, 60.35N 10.00W"""


def project(g):
    def f(x, y, z=None):
        x, y = np.asarray(x, float), np.clip(np.asarray(y, float), -85, 85)
        return (x + 180) / 360 * N * U, (1 - np.arcsinh(np.tan(np.radians(y))) / math.pi) / 2 * N * U
    return transform(f, g)


def polygons(g):
    if g.is_empty: return []
    if g.geom_type == "Polygon": return [g]
    return [p for q in getattr(g, "geoms", []) for p in polygons(q)]


def degrees(t):
    d, m = t[:-1].split(".")
    v = int(d) + int(m) / 60
    return -v if t[-1] in "SW" else v


raw = [p for f in json.load(open(os.path.join(SRC, "ne_10m_land.geojson")))["features"] for p in polygons(shape(f["geometry"]))]
land = [p for g in raw for p in polygons(project(g).simplify(5).buffer(0)) if p.area > 60]

os.makedirs(os.path.join(OUT, "ui/land"), exist_ok=True)
tiles, full, total = {}, [], 0
for g in land:
    x0, y0, x1, y1 = g.bounds
    for tx in range(max(0, int(x0 // U)), min(N - 1, int(x1 // U)) + 1):
        col = g.intersection(box(tx * U, y0 - 1, (tx + 1) * U, y1 + 1))
        if col.is_empty: continue
        for ty in range(max(0, int(col.bounds[1] // U)), min(N - 1, int(col.bounds[3] // U)) + 1):
            for p in polygons(col.intersection(box(tx * U, ty * U, (tx + 1) * U, (ty + 1) * U))):
                if p.area > U * U - 50: full.append(f"{tx}_{ty}"); continue
                for ring in [p.exterior, *p.interiors]:
                    pts = []
                    for x, y in ring.coords[:-1]:
                        q = (round(x - tx * U), round(y - ty * U))
                        if not pts or pts[-1] != q: pts.append(q)
                    if len(pts) < 3: continue
                    d = list(pts[0])
                    for a, b in zip(pts, pts[1:]): d += [b[0] - a[0], b[1] - a[1]]
                    tiles.setdefault((tx, ty), []).append(d)
for (tx, ty), t in sorted(tiles.items()):
    s = ".pragma library\nvar land=" + json.dumps(t, separators=(",", ":")) + "\n"
    open(os.path.join(OUT, f"ui/land/{tx}_{ty}.js"), "w").write(s); total += len(s)
one = lambda l: "{" + ",".join(f'"{k}":1' for k in sorted(set(l))) + "}"
open(os.path.join(OUT, "ui/land/index.js"), "w").write(
    ".pragma library\n// tiles with a land file, and tiles that are all land: x_y at zoom 6\n"
    f"var have={one(f'{x}_{y}' for x, y in tiles)}\nvar full={one(full)}\n")
print(len(tiles), "tiles", total // 1024, "KB,", len(set(full)), "all land")

near = unary_union([p.intersection(box(-25, 30, 15, 68)) for p in map(lambda q: q.buffer(0), raw)])
rows, seen = [], []
for line in AREAS.split("\n"):
    name, corners = line.split("|")
    c = [tuple(map(degrees, p.split())) for p in corners.split(", ")]
    g = Polygon([(lon, lat) for lat, lon in c])
    assert g.is_valid, name
    for n, o in seen:
        if g.intersection(o).area > 0.12: print("  overlap:", name, n, round(g.intersection(o).area, 2))
    seen.append((name, g))
    # the name goes where there's most room, on the sea
    squash = lambda q, k: transform(lambda x, y, z=None: (np.asarray(x) * k, y), q)
    k = math.cos(math.radians(g.centroid.y)) * 0.45           # names are wider than tall
    sea = max(polygons(squash(g.difference(near), k)), key=lambda q: q.area)
    at, mid = polylabel(sea, 0.02), sea.centroid
    if sea.contains(mid) and mid.distance(sea.boundary) > 0.7 * at.distance(sea.boundary): at = mid
    rows.append([name, round(at.y, 2), round(at.x / k, 2), [[round(a, 3), round(b, 3)] for a, b in c]])
# A side with both ends ashore and no other area across it stands for the coast itself
for name, *_, c in rows:
    for i, (a, b) in enumerate(zip(c[:], c[1:] + c[:1])):
        line = LineString([(a[1], a[0]), (b[1], b[0])])
        ashore = all(near.distance(Point(p[1], p[0])) < 0.12 for p in (a, b))
        shared = any(n != name and g.boundary.intersection(line.buffer(0.02)).length > line.length * 0.5 for n, g in seen)
        c[i] = [a[0], a[1], 1 if ashore and not shared else 0]
print("coast sides:", {r[0]: sum(p[2] for p in r[3]) for r in rows})
open(os.path.join(OUT, "code/sea-areas.js"), "w").write(
    "// X-Seti - Dec 2026 - Atmosphere: the 31 areas of the UK shipping forecast\n"
    "//#this belongs in contents/code/sea-areas.js - made by tools/make_sea_assets.py\n"
    ".pragma library\n// [name, latitude and longitude for the name, [[latitude, longitude,\n// 1 if the side from here to the next corner is really the coast] of each corner]]\nvar list = [\n"
    + ",\n".join("  " + json.dumps(r, separators=(",", ":")) for r in rows) + "\n]\n"
    "// bays the corners leave out and the nearest coast gets wrong: [name, south, north, west, east]\n"
    'var bays = [["Lundy",51,51.9,-5.2,-2.3],["Biscay",43.2,48.2,-6.25,-1]]\n')
print(len(rows), "areas")
