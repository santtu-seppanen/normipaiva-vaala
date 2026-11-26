#!/usr/bin/env python3
"""Mopomatkan alku kulkee Kaisuantietä (assets/vaala/tie.json, maasto.bin).

Ajo kerran: python3 tools/vaala_mokkitie.py
tie.json:iin merkitään "mokkitie": true, ja uusi ajo kieltäytyy. Uusi lähtötilanne: git checkout assets/vaala.

Vanha reitti lähti mökin pihasta suoraan itään ja liittyi Uutelanperäntiehen (näytteet 0...43). Nyt:
- Vanhan tien pätkä 20 m mökistä eteenpäin (näytteet 10...42) poistuu maastosta (ROAD/SHOULDER -> FOREST).
- Reitti (näytteet 0...43) kulkee pihasta pohjoiseen Pekan auton itäpuolelta (auto jää tien viereen) OSM:n Kaisuantielle,
  Kaisuantietä itään Uutelanperäntien risteykseen (pyöristetty kulma) ja Uutelanperäntietä vanhan reitin näytteeseen 43.
  Näytteiden määrä pysyy samana (indeksit: kyltit, sillat ja muut tiedot), joten välimatka on 2,5-2,7 m.
- Tie seuraa OSM-viivoja (mokki kartta.json), joten mokki.gd:n sorakaistat (Kaisuantie, Uutelanperäntie) ja reitin nauha
  osuvat päällekkäin.
"""
import json
import math
import os
import struct
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TIE = os.path.join(ROOT, "assets", "vaala", "tie.json")
MAASTO = os.path.join(ROOT, "assets", "vaala", "maasto.bin")
KARTTA = os.path.join(ROOT, "assets", "mokki", "kartta.json")
FOREST, SHOULDER, ROAD = 0, 5, 6
YARD_C = (1.0, 2.35)
YARD_ROT = math.radians(17.6)
OLD_KEEP = 10       # vanhan tien näytteet 0...9 (20 m mökistä) jäävät pihatieksi
JOIN = 43           # vanhan reitin näyte, johon uusi reitti liittyy (Uutelanperäntie (49,-54))
CORNER_R = 10.0     # risteyksen pyöristys: näin kaukaa risteyksestä kumpaakin tietä pitkin
KAISUA_JOIN = (59.0, -26.0)   # OSM: Kaisuantien ja Uutelanperäntien risteys


def to_map(x, z):
    """Mökin paikallinen kehys -> karttakehys (mokki.gd to_map2)."""
    return (x * math.cos(YARD_ROT) - z * math.sin(YARD_ROT) + YARD_C[0],
            x * math.sin(YARD_ROT) + z * math.cos(YARD_ROT) + YARD_C[1])


def seg_len(pts):
    return sum(math.dist(a, b) for a, b in zip(pts, pts[1:]))


def along(pts, t):
    """Piste polyviivalla kaarenpituudella t."""
    for a, b in zip(pts, pts[1:]):
        d = math.dist(a, b)
        if t <= d or (a, b) == (pts[-2], pts[-1]):
            f = min(t / d, 1.0) if d > 0 else 0.0
            return (a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f)
        t -= d
    return pts[-1]


def trim_end(pts, d):
    """Polyviivan loppu d metriä pois."""
    total = seg_len(pts) - d
    out = [pts[0]]
    acc = 0.0
    for a, b in zip(pts, pts[1:]):
        L = math.dist(a, b)
        if acc + L >= total:
            f = (total - acc) / L
            out.append((a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f))
            return out
        out.append(b)
        acc += L
    return out


def main():
    tie = json.load(open(TIE))
    if tie.get("mokkitie"):
        sys.exit("tie.json:ssa on jo mokkitie: true; palauta ensin git checkout assets/vaala")
    kartta = json.load(open(KARTTA))
    roads = {str(f["id"]): f for f in kartta["features"] if f["kind"] == "road"}
    kaisua = [tuple(p) for p in roads["656000119"]["pts"]]          # Kaisuantie (-146,-34) ... (59,-26)
    uutela = [tuple(p) for p in roads["656000115"]["pts"]]          # Uutelanperäntie, pohjoisesta etelään
    ju = min(range(len(uutela)), key=lambda i: math.dist(uutela[i], KAISUA_JOIN))
    assert math.dist(uutela[ju], KAISUA_JOIN) < 1.0, "Uutelanperäntien risteys ei löydy"
    north = uutela[:ju + 1][::-1]                                    # risteyksestä pohjoiseen: (59,-26) -> (49,-54) -> ...
    road = tie["road"]
    old = road[:]
    names = tie["road_names"]

    # 1. Pihatie: mopon paikalta pohjoiseen auton itäpuolelta Kaisuantielle (paikalliset pisteet, auto (-9,6; -28)).
    yard = [to_map(*p) for p in [(-1.2, -8.0), (-1.5, -14.0), (-2.5, -22.0), (-3.5, -29.0)]]
    k_pts = kaisua[:]
    # Kaisuantien kohta pihatien päässä: lähin vertex-väli
    end = yard[-1]
    best = None
    for a, b in zip(k_pts, k_pts[1:]):
        ab = (b[0] - a[0], b[1] - a[1])
        t = max(0.0, min(1.0, ((end[0] - a[0]) * ab[0] + (end[1] - a[1]) * ab[1]) / (ab[0] ** 2 + ab[1] ** 2)))
        q = (a[0] + ab[0] * t, a[1] + ab[1] * t)
        if best is None or math.dist(q, end) < best[0]:
            best = (math.dist(q, end), q, b)
    meet = best[1]
    ki = k_pts.index(best[2])                      # ensimmäinen Kaisuantien vertex meet:n jälkeen
    east = [meet] + k_pts[ki:]                     # ... -> (59,-26)
    # 2. Risteyksen pyöristys: Kaisuantietä (59,-26):n eteen CORNER_R ja Uutelanperäntietä CORNER_R jälkeen, Bézier.
    pre = trim_end(east, CORNER_R)
    p_in = pre[-1]
    p_out = along(north, CORNER_R)
    corner = []
    for i in range(1, 9):
        t = i / 8.0
        corner.append(((1 - t) ** 2 * p_in[0] + 2 * (1 - t) * t * KAISUA_JOIN[0] + t * t * p_out[0],
                       (1 - t) ** 2 * p_in[1] + 2 * (1 - t) * t * KAISUA_JOIN[1] + t * t * p_out[1]))
    # Uutelanperäntietä näytteeseen JOIN asti ((49,-54) on sama kohta kuin vanhan reitin näyte JOIN)
    tail = [p_out, (old[JOIN][0], old[JOIN][2])]
    path = [(yard[0][0], yard[0][1])] + yard[1:] + pre[:] + corner + tail
    # Poista peräkkäiset kaksoispisteet
    clean = [path[0]]
    for p in path[1:]:
        if math.dist(p, clean[-1]) > 0.3:
            clean.append(p)
    path = clean
    total = seg_len(path)
    n = JOIN                                       # uudet näytteet 0...JOIN-1, JOIN pysyy
    print("uusi reitti %.1f m, %d väliä, %.2f m/näyte" % (total, n, total / n))
    s_end = old[JOIN][3]
    y0 = old[0][1]
    y1 = old[JOIN][1]
    new = []
    for i in range(n):
        x, z = along(path, total * i / n)
        f = i / n
        new.append([round(x, 2), round(y0 + (y1 - y0) * f, 2), round(z, 2), round(s_end * f, 1), 2.6, 1, 0])
    tie["road"] = new + road[JOIN:]
    # Nimet: Kaisuantie risteykseen asti, sen jälkeen Uutelanperäntie (kuten ennen).
    jn = min(range(n), key=lambda i: math.dist((new[i][0], new[i][2]), KAISUA_JOIN))
    tie["road_names"] = ["Kaisuantie" if i < jn else "Uutelanperäntie" for i in range(n)] + names[JOIN:]
    tie["mokkitie"] = True
    with open(TIE, "w") as f:
        json.dump(tie, f, ensure_ascii=False, separators=(",", ":"))

    # 3. Maasto: vanhan tien pätkä (näytteet OLD_KEEP...JOIN-1) pois, uuden ja jäävän tien ympäriltä ei.
    raw = open(MAASTO, "rb").read()
    nx, nz, x0, z0, cell = struct.unpack_from("<iifff", raw, 0)
    o = 20 + nx * nz * 4
    codes = bytearray(raw[o:o + nx * nz])
    gone = [(old[i][0], old[i][2]) for i in range(OLD_KEEP, JOIN)]
    keep = [(r[0], r[2]) for r in old[:OLD_KEEP]] + [(r[0], r[2]) for r in old[JOIN:JOIN + 12]]
    cleared = 0
    for j in range(nz):
        zc = z0 + j * cell
        if not -120.0 < zc < 20.0:
            continue
        for i in range(nx):
            xc = x0 + i * cell
            if not -20.0 < xc < 90.0:
                continue
            k = j * nx + i
            if codes[k] not in (ROAD, SHOULDER):
                continue
            q = (xc, zc)
            dg = min(math.dist(q, g) for g in gone)
            if dg > 9.0:
                continue
            if min(math.dist(q, p) for p in keep) < 6.5:
                continue
            codes[k] = FOREST
            cleared += 1
    with open(MAASTO, "wb") as f:
        f.write(raw[:o])
        f.write(bytes(codes))
        f.write(raw[o + nx * nz:])
    print("maaruutuja metsäksi %d" % cleared)


if __name__ == "__main__":
    sys.exit(main())
