#!/usr/bin/env python3
# X-Seti - Dec 2026 - Atmosphere: outline map for the radar view
"""
Cuts Natural Earth 1:10m data (public domain, naturalearthdata.com) into Web Mercator tiles at
zoom 6 and writes one small JavaScript file per tile that has anything in it:
    contents/ui/map/<x>_<y>.js    var coast, border, county = lines; var town = [name, x, y, rank]
Coordinates are whole numbers, 0..4096 across the tile; lines are delta coded: x0, y0, dx, dy, ...

Usage: make_map_assets.py GEOJSON_DIR OUT_DIR
"""
import json, math, os, sys
from collections import defaultdict
from shapely.geometry import shape, box
from shapely.ops import transform, linemerge

Z, U = 6, 4096
N = 1 << Z
SRC, OUT = sys.argv[1:3]


def merc(x, y, z=None):
    y = max(-85.0, min(85.0, y))
    return ((x + 180) / 360 * N * U,
            (1 - math.asinh(math.tan(math.radians(y))) / math.pi) / 2 * N * U)


def project(g):
    import numpy as np
    def f(x, y, z=None):
        x, y = np.asarray(x, float), np.clip(np.asarray(y, float), -85, 85)
        return (x + 180) / 360 * N * U, (1 - np.arcsinh(np.tan(np.radians(y))) / math.pi) / 2 * N * U
    return transform(f, g)


def lines(g):
    if g.is_empty: return []
    if g.geom_type == "LineString": return [g]
    return [l for p in getattr(g, "geoms", []) for l in lines(p)]


tiles = defaultdict(lambda: {"coast": [], "border": [], "county": [], "town": []})


def add(path, key, tol):
    for f in json.load(open(os.path.join(SRC, path)))["features"]:
        if not f["geometry"]: continue
        for l in lines(project(shape(f["geometry"]))):
            l = l.simplify(tol, preserve_topology=False)
            x0, y0, x1, y1 = l.bounds
            for tx in range(max(0, int(x0 // U)), min(N - 1, int(x1 // U)) + 1):
                for ty in range(max(0, int(y0 // U)), min(N - 1, int(y1 // U)) + 1):
                    for c in lines(l.intersection(box(tx * U, ty * U, (tx + 1) * U, (ty + 1) * U))):
                        pts = []
                        for x, y in c.coords:
                            p = (round(x - tx * U), round(y - ty * U))
                            if not pts or pts[-1] != p: pts.append(p)
                        if len(pts) < 2: continue
                        d = list(pts[0])
                        for a, b in zip(pts, pts[1:]): d += [b[0] - a[0], b[1] - a[1]]
                        tiles[(tx, ty)][key].append(d)


add("ne_10m_coastline.geojson", "coast", 2)
add("ne_10m_admin_0_boundary_lines_land.geojson", "border", 2)
add("ne_10m_admin_1_states_provinces_lines.geojson", "county", 3)
for f in json.load(open(os.path.join(SRC, "ne_10m_populated_places_simple.geojson")))["features"]:
    p = f["properties"]; x, y = merc(*f["geometry"]["coordinates"][:2])
    tx, ty = int(x // U), int(y // U)
    if 0 <= tx < N and 0 <= ty < N:
        tiles[(tx, ty)]["town"].append([p["name"], round(x - tx * U), round(y - ty * U), p["scalerank"]])

os.makedirs(OUT, exist_ok=True)
total = 0
for (tx, ty), t in sorted(tiles.items()):
    t["town"].sort(key=lambda a: a[3])
    s = ".pragma library\n" + "".join(f"var {k}={json.dumps(v, separators=(',', ':'), ensure_ascii=False)}\n" for k, v in t.items())
    open(os.path.join(OUT, f"{tx}_{ty}.js"), "w", encoding="utf-8").write(s); total += len(s)
print(len(tiles), "tiles", total // 1024, "KB; largest", max(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT)) // 1024, "KB")
