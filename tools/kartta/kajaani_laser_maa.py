"""Laserin maanpinta (luokka 2) Kajaanin talojen ympäriltä pelin kehyksessä (laservertailu, kajaani_mopovideo --mv=laser=).

Nurkat ja seinän vierusta 0,6 m ulkona 1 m välein, 1 m ruutujen mediaani. Ulos JSON {id: {"nurkat": [...], "rengas":
[[x, z, maa], ...]}}. Laser 2020 (LUEMINUT.md vaihe 3). Huom. aikakausi: laser kuvaa vuotta 2020, peli 90-lukua.
Ajo: python3 tools/kartta/kajaani_laser_maa.py tools/kartta assets/kajaani/kartta.json <laz-kansio> <ulos.json>
"""
import glob, json, math, os, sys
import numpy as np
import laspy
sys.path.insert(0, sys.argv[1])  # tools/kartta
from kartta import tm35
LAT0, LON0 = 64.2199934, 27.7385040
M = 111320.0
kartta = json.load(open(sys.argv[2]))
x0, z0, x1, z1 = -2600.0, -2200.0, 1600.0, 1400.0
e0, n0 = tm35(LAT0, LON0)
def terms(e, n):
    de, dn = (e - e0) / 1000.0, (n - n0) / 1000.0
    return [np.ones_like(de), de, dn, de * de, de * dn, dn * dn]
src, dst = [], []
for i in range(9):
    for j in range(9):
        x = x0 + (x1 - x0) * i / 8.0; z = z0 + (z1 - z0) * j / 8.0
        lat = LAT0 - z / M; lon = LON0 + x / (math.cos(LAT0 * math.pi / 180.0) * M)
        e, n = tm35(lat, lon)
        src.append([float(t) for t in terms(np.float64(e), np.float64(n))]); dst.append((x, z))
coef = np.linalg.lstsq(np.array(src), np.array(dst), rcond=None)[0]
xs, zs, hs = [], [], []
for f in sorted(glob.glob(os.path.join(sys.argv[3], "*.laz"))):
    las = laspy.read(f)
    c = np.asarray(las.classification)
    k = c == 2
    loc = np.stack(terms(np.asarray(las.x)[k], np.asarray(las.y)[k]), axis=1) @ coef
    xs.append(loc[:, 0]); zs.append(loc[:, 1]); hs.append(np.asarray(las.z)[k])
px = np.concatenate(xs); pz = np.concatenate(zs); ph = np.concatenate(hs)
print("maapisteitä", len(px))
# 1 m ruudut: mediaani
R = 1.0
ix = np.floor(px / R).astype(np.int64); iz = np.floor(pz / R).astype(np.int64)
key = ix * 100000 + iz
order = np.argsort(key)
key, ph_s = key[order], ph[order]
uk, start = np.unique(key, return_index=True)
cells = {}
for a, b, kk in zip(start, list(start[1:]) + [len(key)], uk):
    cells[int(kk)] = float(np.median(ph_s[a:b]))
def ground(x, z, rad=2):
    cx, cz = math.floor(x / R), math.floor(z / R)
    best = None
    for r in range(rad + 1):
        vals = []
        for dx in range(-r, r + 1):
            for dz in range(-r, r + 1):
                v = cells.get((cx + dx) * 100000 + (cz + dz))
                if v is not None:
                    vals.append(v)
        if vals:
            return float(np.median(vals))
    return None
out = {}
for b in kartta["buildings"]:
    pts = b["pts"]
    if len(pts) < 3:
        continue
    area = 0.0
    for i in range(len(pts)):
        a, c2 = pts[i], pts[(i + 1) % len(pts)]
        area += a[0] * c2[1] - c2[0] * a[1]
    sgn = 1.0 if area > 0 else -1.0
    ring = []
    for i in range(len(pts)):
        a, c2 = pts[i], pts[(i + 1) % len(pts)]
        L = math.dist(a, c2)
        if L < 0.01:
            continue
        dx, dz = (c2[0] - a[0]) / L, (c2[1] - a[1]) / L
        # ulkonormaali: CCW-pohjalla (x oikealle, z alas) ulos = (dz, -dx) * sgn
        nx_, nz_ = dz * sgn, -dx * sgn
        n = max(1, int(L))
        for j in range(n + 1):
            t = j / n
            x = a[0] + dx * L * t + nx_ * 0.6
            z = a[1] + dz * L * t + nz_ * 0.6
            g = ground(x, z)
            if g is not None:
                ring.append([round(x, 2), round(z, 2), round(g, 2)])
    corners = [ground(p[0], p[1], 3) for p in pts]
    out[str(b["id"])] = {"nurkat": corners, "rengas": ring}
json.dump(out, open(sys.argv[4], "w"))
print("taloja", len(out))
