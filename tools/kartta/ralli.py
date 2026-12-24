#!/usr/bin/env python3
"""Rallin kartta: Vaalan torilta valtatietä 22 pitkin Jaalankaan, Ravintola Ihmeen pihaan (scripts/ralli_maailma.gd).

Ajo: venv/bin/python tools/kartta/ralli.py --cache <välimuisti> [--osm <kansio>]
(venv: pip install -r tools/kartta/requirements.txt). Kehys on sama kuin Vaalan 1:1-kartassa (assets/vaala/yksi).

- Reitti: OSM:n tieverkko, lyhin ajoreitti torin Asematien päästä Ihmeen pihaan. Näytteet 4 m välein, korkeus 2 m
  korkeusmallista tasoitettuna, päällyste ja leveys tieluokasta.
- Maasto: 5 m ruudukko reitin ympäriltä (RATA_R) ja 64 m kaukoruudukko, MML:n korkeusmalli 2 m. Tien kohdalla maasto
  painetaan tien alle ja luiskataan ympäristöön.
- Maankäyttö (pellot, suot, vedet, pihat), rakennukset ja sivutiet: MML:n maastotietokanta.
- Puut ja talojen korkeudet: laserkeilaus 2022 (Terratec Vaala, harvennettu), lajit Luken VMI 2023.

Tulos: assets/ralli/maasto.bin (otsikko ja zlib), puut.bin (scripts/forest.gd) ja kartta.json.
"""
import argparse
import glob
import heapq
import json
import math
import os
import struct
import sys
import urllib.request
import xml.etree.ElementTree as ET
import zlib

import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tarkka as T  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "ralli")
ALKU = (8368.3, -5954.0)          # Asematie torin eteläpuolella
IHME = (64.5480, 27.1056)         # OSM way 178321884
VAALA = (6616.0, -6800.0, 9032.0, -4340.0)  # pelin Vaalan tarkka ruudukko (assets/vaala/yksi/maasto.bin)
STEP = 4.0
CELL = 5.0
FAR = 64.0
RATA_R = 300.0                    # tarkan maaston puolileveys
PUU_R = 170.0                     # puut reitin ympäriltä
FOREST, FIELD, BOG, WATER, YARD, SHOULDER, ROAD, RAIL = range(8)
K = math.cos(math.radians(T.LAT0)) * T.M_PER_DEG
LASER = T.KAPSI + "laser/automaattinen/2022/20220307_Terratec_Vaala_kesa/Harvennettu/"
LEVEYS = {"trunk": 4.6, "secondary": 3.6, "tertiary": 3.2}  # puolileveys m


class Laser22(T.Laser):
    """Laser 2022: samat tuotteet kuin tarkka.py Laser, eri lähde ja luokat (3–5 kasvillisuus, 1 muu, 6 rakennus)."""

    def __init__(self, cache, dem, tiles, keep_fn):
        es, ns = [], []
        for t in tiles:
            _, e0, n0 = T.sheet_of(*self._probe(t))
            q = int(t[-1]) - 1
            es.append(e0 + (q // 2) * 3000)
            ns.append(n0 + (q % 2) * 3000)
        self.e0, self.n0, self.e1, self.n1 = min(es), min(ns), max(es) + 3000, max(ns) + 3000
        self.w, self.h = int(self.e1 - self.e0), int(self.n1 - self.n0)
        self.chm = np.zeros((self.h, self.w), np.float32)
        self.covered = np.zeros((self.h, self.w), bool)
        pts = []
        for t in tiles:
            las = T.laspy.read(T.fetch(LASER + t + ".laz", os.path.join(cache, "laz22", t + ".laz")))
            x, y, z = np.asarray(las.x), np.asarray(las.y), np.asarray(las.z)
            near = keep_fn(x, y)
            x, y, z, cl = x[near], y[near], z[near], np.asarray(las.classification)[near]
            ci = np.clip((x - self.e0).astype(int), 0, self.w - 1)
            cj = np.clip((self.n1 - y).astype(int), 0, self.h - 1)
            self.covered[cj, ci] = True
            k = np.isin(cl, (1, 3, 4, 5, 6))
            x, y, z = x[k], y[k], z[k]
            hag = z - dem.at(x, y)
            k = (hag > 0.4) & (hag < 38.0)
            x, y, hag = x[k], y[k], hag[k]
            pts.append(np.stack([x, y, hag], 1).astype(np.float64))
            np.maximum.at(self.chm, (np.clip((self.n1 - y).astype(int), 0, self.h - 1),
                                     np.clip((x - self.e0).astype(int), 0, self.w - 1)), hag.astype(np.float32))
            print("laser %s: %d pistettä" % (t, len(x)))
        self.pts = np.concatenate(pts)
        self.covered = ndimage.binary_closing(self.covered, iterations=4)
        self.filled = ndimage.grey_closing(self.chm, size=3)
        self.smooth = ndimage.gaussian_filter(self.filled, 0.8)


def osm(kansio):
    os.makedirs(kansio, exist_ok=True)
    nodes, ways = {}, {}
    for i, lon in enumerate((26.82, 26.90, 26.98, 27.06)):
        p = T.fetch("https://api.openstreetmap.org/api/0.6/map?bbox=%.2f,64.52,%.2f,64.60" % (lon, lon + 0.08),
                    os.path.join(kansio, "t%d.osm" % i))
        r = ET.parse(p).getroot()
        for n in r.findall("node"):
            nodes[n.get("id")] = ((float(n.get("lon")) - T.LON0) * K, -(float(n.get("lat")) - T.LAT0) * T.M_PER_DEG)
        for w in r.findall("way"):
            ways[w.get("id")] = ({t.get("k"): t.get("v") for t in w.findall("tag")}, [x.get("ref") for x in w.findall("nd")])
    return nodes, ways


def reitti(nodes, ways):
    """Lyhin ajoreitti: [(x, z, tieluokka, nimi)]. Ihmeen parkkiin käännytään suoraan valtatieltä."""
    g = {}
    for t, nd in ways.values():
        h = t.get("highway")
        if h not in ("trunk", "secondary", "tertiary"):
            continue
        for a, b in zip(nd, nd[1:]):
            if a in nodes and b in nodes:
                d = math.dist(nodes[a], nodes[b])
                g.setdefault(a, []).append((b, d, h, t.get("name", "")))
                g.setdefault(b, []).append((a, d, h, t.get("name", "")))
    goal = ((IHME[1] - T.LON0) * K, -(IHME[0] - T.LAT0) * T.M_PER_DEG)
    near = lambda p: min(g, key=lambda n: math.dist(nodes[n], p))  # noqa: E731
    s, e = near(ALKU), near(goal)
    q, prev = [(0.0, s, None, None)], {}
    while q:
        d, u, p, w = heapq.heappop(q)
        if u in prev:
            continue
        prev[u] = (p, w)
        if u == e:
            break
        for v, c, h, nm in g[u]:
            if v not in prev:
                heapq.heappush(q, (d + c, v, u, (h, nm)))
    out, u = [], e
    while u is not None:
        p, w = prev[u]
        out.append((nodes[u][0], nodes[u][1], *(w or ("tertiary", "Asematie"))))
        u = p
    return out[::-1], goal


def naytteet(r):
    """4 m näytteet Catmull–Romilla pyöristettynä: OSM:n murtoviiva ei saa näkyä ajossa kulmina."""
    p = np.array([q[:2] for q in r])
    keep = np.r_[True, np.hypot(*np.diff(p, axis=0).T) > 1.0]
    p, meta = p[keep], [q[2:] for q, k in zip(r, keep) if k]
    s = np.r_[0.0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]
    from scipy.interpolate import PchipInterpolator
    n = int(s[-1] // 1.0)
    t = np.linspace(0, s[-1], n + 1)
    lin = np.stack([np.interp(t, s, p[:, 0]), np.interp(t, s, p[:, 1])], 1)
    sm = np.stack([ndimage.gaussian_filter1d(PchipInterpolator(s, p[:, k])(t), 7.0, mode="nearest") for k in (0, 1)], 1)
    w = np.clip(np.minimum(t, t[-1] - t) / 20.0, 0, 1)[:, None]
    q = lin * (1 - w) + sm * w
    ss = np.r_[0.0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]
    m = int(ss[-1] // STEP)
    u = np.arange(m + 1) * STEP
    out = np.stack([np.interp(u, ss, q[:, 0]), np.interp(u, ss, q[:, 1])], 1)
    idx = np.clip(np.searchsorted(s, np.interp(u, ss, t), "left"), 1, len(meta) - 1)
    return out, [meta[k] for k in idx]


def frame_ring(ring):
    x, z = T.tm_to_frame([q[0] for q in ring], [q[1] for q in ring])
    return np.stack([x, z], 1)


def tayta(codes, x0, z0, cell, ring, code):
    """Monikulmio ruudukkoon."""
    i0, i1 = int((ring[:, 0].min() - x0) / cell), int((ring[:, 0].max() - x0) / cell) + 2
    j0, j1 = int((ring[:, 1].min() - z0) / cell), int((ring[:, 1].max() - z0) / cell) + 2
    i0, j0, i1, j1 = max(i0, 0), max(j0, 0), min(i1, codes.shape[1]), min(j1, codes.shape[0])
    if i1 <= i0 or j1 <= j0:
        return
    gx, gz = np.meshgrid(x0 + np.arange(i0, i1) * cell, z0 + np.arange(j0, j1) * cell)
    m = T.in_poly(ring, gx.ravel(), gz.ravel()).reshape(gx.shape)
    codes[j0:j1, i0:i1][m] = code


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cache", required=True)
    ap.add_argument("--osm")
    a = ap.parse_args()
    os.makedirs(OUT, exist_ok=True)
    nodes, ways = osm(a.osm or os.path.join(a.cache, "osm"))
    r, goal = reitti(nodes, ways)
    pts, meta = naytteet(r)
    print("reitti %.0f m, %d näytettä" % ((len(pts) - 1) * STEP, len(pts)))
    lo, hi = pts.min(0) - 3000.0, pts.max(0) + 3000.0
    e, n = T.frame_to_tm(np.array([lo[0], hi[0], lo[0], hi[0]]), np.array([lo[1], lo[1], hi[1], hi[1]]))
    dem = T.Dem(a.cache, e.min() - 50, n.min() - 50, e.max() + 50, n.max() + 50)
    dem.a = ndimage.gaussian_filter(dem.a, 0.7)

    def maa(x, z):
        ee, nn = T.frame_to_tm(x, z)
        return dem.at(ee, nn)

    ry = ndimage.gaussian_filter1d(maa(pts[:, 0], pts[:, 1]), 3.0, mode="nearest")
    hw = np.array([LEVEYS.get(m[0], 3.2) for m in meta])
    hw = ndimage.gaussian_filter1d(hw, 6.0, mode="nearest")
    kd = cKDTree(pts)

    # Tarkka maasto
    x0, z0 = math.floor((pts[:, 0].min() - RATA_R) / 160) * 160.0, math.floor((pts[:, 1].min() - RATA_R) / 160) * 160.0
    nx = int(math.ceil((pts[:, 0].max() + RATA_R - x0) / 160) * 160 / CELL) + 1
    nz = int(math.ceil((pts[:, 1].max() + RATA_R - z0) / 160) * 160 / CELL) + 1
    gx, gz = np.meshgrid(x0 + np.arange(nx) * CELL, z0 + np.arange(nz) * CELL)
    d, k = kd.query(np.stack([gx.ravel(), gz.ravel()], 1), distance_upper_bound=RATA_R + 240.0)
    d, k = d.reshape(gx.shape), np.minimum(k, len(pts) - 1).reshape(gx.shape)
    near = np.isfinite(d)
    H = np.zeros(gx.shape, np.float32)
    H[near] = maa(gx[near], gz[near])
    ero = d - hw[k]
    w = np.clip((ero - 4.5) / 12.0, 0.0, 1.0)
    w = w * w * (3 - 2 * w)
    H = np.where(near, (ry[k] - 0.45) * (1 - w) + H * w, 0.0)

    # Maankäyttö maastotietokannasta
    ec, nc = T.frame_to_tm(pts[:, 0], pts[:, 1])
    sheets = set()
    for de in (-600, 0, 600):
        for dn in (-600, 0, 600):
            for q in range(0, len(ec), 40):
                sheets.add(T.sheet_of(ec[q] + de, nc[q] + dn)[0][:5] + {"A": "L", "B": "L", "C": "L", "D": "L"}.get(T.sheet_of(ec[q] + de, nc[q] + dn)[0][5], "R"))
    sheets = sorted(sheets)
    print("maastotietokanta", sheets)
    codes = np.zeros(gx.shape, np.uint8)
    fx0, fz0 = math.floor(lo[0] / FAR) * FAR, math.floor(lo[1] / FAR) * FAR
    fnx, fnz = int((hi[0] - fx0) / FAR) + 2, int((hi[1] - fz0) / FAR) + 2
    fcodes = np.zeros((fnz, fnx), np.uint8)
    luokat = {}
    for lk, _t, rings, _r in T.mtk(a.cache, sheets, "m_p"):
        luokat[lk] = luokat.get(lk, 0) + 1
        c = {32611: FIELD, 32612: FIELD, 32800: FIELD, 32900: YARD, 33000: YARD, 33100: YARD, 35411: BOG, 35412: BOG, 35421: BOG, 35422: BOG, 32000: YARD, 32100: SHOULDER,
             36200: WATER, 36211: WATER, 36313: WATER, 32421: YARD, 32500: SHOULDER}.get(lk)
        if c is None:
            continue
        rg = frame_ring(rings[0])
        tayta(codes, x0, z0, CELL, rg, c)
        tayta(fcodes, fx0, fz0, FAR, rg, c)
    print("maastoluokat", luokat)
    codes[ero < 4.0] = SHOULDER
    codes[ero < 0.5] = ROAD
    fgx, fgz = np.meshgrid(fx0 + np.arange(fnx) * FAR, fz0 + np.arange(fnz) * FAR)
    F = maa(fgx.ravel(), fgz.ravel()).reshape(fgx.shape).astype(np.float32)
    vesi = [float(v) for v in np.sort(F[fcodes == WATER])] if (fcodes == WATER).any() else [0.0]
    jarvi = float(np.median(vesi))

    # Rakennukset ja sivutiet
    talot = []
    puu_tiles = set()
    for q in range(0, len(ec), 10):
        for de in (-200, 0, 200):
            for dn in (-200, 0, 200):
                nm, e0, n0 = T.sheet_of(ec[q] + de, nc[q] + dn)
                puu_tiles.add(nm + str(int((ec[q] + de - e0) // 3000) * 2 + int((nc[q] + dn - n0) // 3000) + 1))
    print("laser", sorted(puu_tiles))
    kd_tm = cKDTree(np.stack([ec, nc], 1)[::5])
    laser = Laser22(a.cache, dem, sorted(puu_tiles),
                    lambda ee, nn: kd_tm.query(np.stack([ee, nn], 1), distance_upper_bound=240.0)[0] < 230.0)
    for lk, _t, rings, _r in T.mtk(a.cache, sheets, "r_p"):
        if lk not in T.BUILDING_KIND:
            continue
        rg = frame_ring(rings[0])
        c = rg[:-1].mean(0)
        if kd.query(c)[0] > 220.0 or (VAALA[0] < c[0] < VAALA[2] and VAALA[1] < c[1] < VAALA[3]):
            continue
        hh = laser.building_height(rings[0])
        talot.append({"laji": T.BUILDING_KIND[lk], "h": round(hh, 1) if hh else 0.0,
                      "pts": [[round(float(q[0]), 1), round(float(q[1]), 1)] for q in rg[:-1]]})
    tiet = []
    for lk, _t, lines, rec in T.mtk(a.cache, sheets, "l_v"):
        if not (12111 <= lk <= 12316 or lk in (14110, 14111, 14121)):
            continue
        for ln in lines:
            rg = frame_ring(ln)
            dd, kk = kd.query(rg)
            if dd.min() > 200.0 or (dd < 6.0).mean() > 0.6:
                continue
            if ((rg[:, 0] < VAALA[2]) & (rg[:, 1] > VAALA[1])).all():
                continue
            tiet.append({"lk": int(lk), "pts": [[round(float(q[0]), 1), round(float(q[1]), 1)] for q, z in zip(rg, dd) if z < 280.0]})
    tiet = [t for t in tiet if len(t["pts"]) > 1]
    print("taloja %d, sivuteitä %d" % (len(talot), len(tiet)))

    # Puut
    rng = np.random.default_rng(22)
    tr = [cKDTree(np.array(q["pts"])) for q in talot]
    tie_p = np.concatenate([np.stack([np.interp(np.arange(0, L, 2.0), S, P[:, 0]), np.interp(np.arange(0, L, 2.0), S, P[:, 1])], 1)
                            for P, S, L in ((P, S, S[-1]) for P, S in ((np.array(t["pts"]), np.r_[0, np.cumsum(np.hypot(*np.diff(np.array(t["pts"]), axis=0).T))]) for t in tiet)) if L > 2.0])
    kd_tie = cKDTree(tie_p)

    def exclude(ee, nn):
        x, z = T.tm_to_frame(ee, nn)
        p = np.stack([x, z], 1)
        dd, kk = kd.query(p)
        ulos = (dd > PUU_R) | (dd < hw[np.minimum(kk, len(hw) - 1)] + 4.2)
        ulos |= kd_tie.query(p)[0] < 3.4
        ulos |= (x < VAALA[2]) & (x > VAALA[0]) & (z > VAALA[1]) & (z < VAALA[3])
        i = np.clip(((x - x0) / CELL + 0.5).astype(int), 0, nx - 1)
        j = np.clip(((z - z0) / CELL + 0.5).astype(int), 0, nz - 1)
        ulos |= np.isin(codes[j, i], (WATER, ROAD, FIELD))
        for t in talot:
            rr = np.array(t["pts"])
            lo2, hi2 = rr.min(0) - 1.5, rr.max(0) + 1.5
            ulos |= (x > lo2[0]) & (x < hi2[0]) & (z > lo2[1]) & (z < hi2[1])
        return ulos

    te, tn, th = laser.trees(rng, exclude)
    tx, tz = T.tm_to_frame(te, tn)
    sp = T.Species(a.cache, te.min(), tn.min(), te.max(), tn.max())(rng, te, tn, th)
    kelpaa = ~((sp == T.BUSH) & (rng.random(len(sp)) < 0.45))
    tx, tz, th, sp = tx[kelpaa], tz[kelpaa], th[kelpaa], sp[kelpaa]

    def pelin_h(x, z):
        return ndimage.map_coordinates(H, [(z - z0) / CELL, (x - x0) / CELL], order=1, mode="nearest")

    T.write_trees(os.path.join(OUT, "puut.bin"), tx.astype(np.float32), tz.astype(np.float32) * 0 + pelin_h(tx, tz).astype(np.float32),
                  tz.astype(np.float32), th.astype(np.float32), sp, rng)

    pohja = float(min(H[near].min(), F.min())) - 1.0

    def pakkaa(m):
        q = np.clip(np.round((m - pohja) * 50.0), 0, 65535).astype(np.int32)  # 2 cm
        q = np.diff(np.concatenate([np.zeros((q.shape[0], 1), np.int32), q], 1), axis=1).astype("<i2")
        return zlib.compress(q.tobytes(), 9)

    Hq = np.where(near, H, pohja)
    osat = [pakkaa(Hq), zlib.compress(codes.tobytes(), 9), zlib.compress(near.astype(np.uint8).tobytes(), 9), pakkaa(F), zlib.compress(fcodes.tobytes(), 9)]
    with open(os.path.join(OUT, "maasto.bin"), "wb") as f:
        f.write(b"RAL1" + struct.pack("<IIfffIIffff", nx, nz, x0, z0, CELL, fnx, fnz, fx0, fz0, FAR, pohja))
        f.write(struct.pack("<5I", *[len(o) for o in osat]))
        for o in osat:
            f.write(o)
    json.dump({"step": STEP, "jarvi": round(jarvi, 2), "ihme": [round(goal[0], 1), round(goal[1], 1)],
               "reitti": [[round(float(p[0]), 2), round(float(y), 2), round(float(p[1]), 2), round(float(q), 2)] for p, y, q in zip(pts, ry, hw)],
               "nimet": [[0, meta[0][1]]] + [[i, meta[i][1]] for i in range(1, len(meta)) if meta[i][1] != meta[i - 1][1]],
               "talot": talot, "tiet": tiet}, open(os.path.join(OUT, "kartta.json"), "w"), ensure_ascii=False, separators=(",", ":"))
    for f in sorted(glob.glob(OUT + "/*")):
        print(os.path.basename(f), round(os.path.getsize(f) / 1e6, 2), "Mt")
    print("järvi", jarvi, "ruudukko", nx, nz, "kauko", fnx, fnz)


if __name__ == "__main__":
    main()
