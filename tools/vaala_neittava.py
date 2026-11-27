#!/usr/bin/env python3
"""Neittävä oikealle paikalleen, vain tie Vaalaan tiivistettynä (assets/vaala/tie.json, maasto.bin).

Ajo kerran: python3 tools/vaala_neittava.py
tie.json:iin merkitään "neittava": true, ja uusi ajo kieltäytyy. Uusi lähtötilanne: git checkout assets/vaala.
(Edellytys: vaala_mokkitie.py on ajettu.)

Ennen: reitti lähti Uutelanperäntieltä pelin omaa, 190 m oikeasta Neittäväntiestä eroavaa Neittäväntietä (haara + tiivistetty
mutka), ja järviseutu (Salmiset, Ranta-Rosvo, Keskimmäinen) oli kutistettu kuvauksella T (mokki_map) haaran päähän.
Nyt:
- Reitin näytteet S...J-1 (S = Uutelanperäntie (49,-54), J = vanhan reitin näyte, jossa se ylittää oikean Neittäväntien
  (362,-609), Vuolijoentien alikulun alku) seuraavat OSM-viivoja: Uutelanperäntie pohjoiseen Neittäväntielle, Neittäväntie
  itään. Näytteiden määrä pysyy samana (indeksit: alikulku 469, sillat, kyltit), välimatka n. 2 m.
- Reitin matka (s, todellinen metri) on 1:1 oikealla alueella (mokki.gd REAL_RECTS, x < REAL_EAST) ja siitä J:hin lineaarisesti
  tiivistetty: vain tie Vaalaan on tiivistetty. Kilometrikyltit lasketaan s:stä uudelleen.
- Vanhan haaran ja mutkan tiet katoavat (maastokoodit ROAD/SHOULDER -> FOREST), uusi reitti piirtyy maastoon (koodit) ja
  tiivistetyn välin maasto tasoitetaan tien korkeuteen. Pahalahdentie saa alkunsa J:stä (vanhan reitin näytteet 400...460).
- mokki_map (kuvaus T) on identiteetti ja north_lakes saavat oikeat paikat ja pinnat; maailma leivotaan mökin aineistosta
  vaala.gd _patch_mokki_ground:ssa.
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
S = 43              # Uutelanperäntie (49,-54): vanhan reitin näyte, josta uusi reitti alkaa
J_FALLBACK = 460    # vanhan reitin ja oikean Neittäväntien risteys
REAL_EAST = 120.0   # mokki.gd REAL_RECTS: oikea alue päättyy tähän x:ään (reitin tiivistys alkaa)
CORNER_R = 14.0
JOIN_IN = 36.0     # liittymäkaari alkaa näin kaukaa ennen J:tä
JOIN_OUT = 7       # ja päättyy näin monta näytettä J:n jälkeen
NORTH_LAKES = {  # mokki kartta.json (keskipiste, pinta)
    "Etu-Salminen": ([-34.0, -1062.0], 133.85), "Taka-Salminen": ([-91.0, -1418.0], 133.89),
    "Keskimmäinen": ([391.0, -1918.0], 136.36), "Pyöriäinen": ([-312.0, -745.0], 131.94),
    "Pikku-Salminen": ([-278.0, -1127.0], 133.88)}


def seg_len(pts):
    return sum(math.dist(a, b) for a, b in zip(pts, pts[1:]))


def along(pts, t):
    for a, b in zip(pts, pts[1:]):
        d = math.dist(a, b)
        if t <= d:
            f = t / d if d > 0 else 0.0
            return (a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f)
        t -= d
    return pts[-1]


def trim_end(pts, d):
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
    if not tie.get("mokkitie"):
        sys.exit("aja ensin tools/vaala_mokkitie.py")
    if tie.get("neittava"):
        sys.exit("tie.json:ssa on jo neittava: true; palauta ensin git checkout assets/vaala")
    kartta = json.load(open(KARTTA))
    roads = {str(f["id"]): f for f in kartta["features"] if f["kind"] == "road"}
    old = tie["road"][:]
    names = tie["road_names"]
    raw = open(MAASTO, "rb").read()
    nx, nz, x0, z0, cell = struct.unpack_from("<iifff", raw, 0)
    heights = list(struct.unpack_from("<%df" % (nx * nz), raw, 20))

    def terrain_h(x, z):
        fx = (x - x0) / cell
        fz = (z - z0) / cell
        i = max(0, min(nx - 2, int(fx)))
        j = max(0, min(nz - 2, int(fz)))
        u = min(1.0, max(0.0, fx - i))
        v = min(1.0, max(0.0, fz - j))
        q = j * nx + i
        return (heights[q] * (1 - u) * (1 - v) + heights[q + 1] * u * (1 - v)
                + heights[q + nx] * (1 - u) * v + heights[q + nx + 1] * u * v)
    # Oikea tie: Uutelanperäntie (pohjoisesta etelään, tallennettu) ja Neittäväntie (idästä länteen).
    uutela = [tuple(p) for p in roads["656000115"]["pts"]]
    neitt = [tuple(p) for p in roads["5107824"]["pts"]][::-1]       # lännestä itään
    tj = min(range(len(neitt)), key=lambda i: math.dist(neitt[i], uutela[0]))
    assert math.dist(neitt[tj], uutela[0]) < 1.0, "Uutelanperäntie ei liity Neittäväntiehen"
    east = neitt[tj + 1:]                                            # (-66,-422), (159,-521), (982,-885) ...
    # Risteyksen kulma: Uutelanperäntietä pohjoiseen (S:stä), pyöristys, Neittäväntietä itään kohti J:tä.
    p0 = (old[S][0], old[S][2])
    su = min(range(len(uutela)), key=lambda i: math.dist(uutela[i], p0))
    north = [p0] + [p for p in uutela[:su][::-1]]                    # S -> ... -> (-79,-416)
    junction = uutela[0]
    jn = old[J_FALLBACK]
    # J: vanhan reitin näyte, joka on lähinnä oikeaa Neittäväntietä (haarukka 400...520)
    def d_to_neitt(q):
        best = 1e9
        pts = [junction] + east
        for a, b in zip(pts, pts[1:]):
            ab = (b[0] - a[0], b[1] - a[1])
            t = max(0.0, min(1.0, ((q[0] - a[0]) * ab[0] + (q[1] - a[1]) * ab[1]) / (ab[0] ** 2 + ab[1] ** 2)))
            best = min(best, math.dist(q, (a[0] + ab[0] * t, a[1] + ab[1] * t)))
        return best
    J = min(range(400, 520), key=lambda i: d_to_neitt((old[i][0], old[i][2])))
    print("J = %d (%.1f, %.1f), etäisyys oikeaan Neittäväntiehen %.1f m" % (J, old[J][0], old[J][2], d_to_neitt((old[J][0], old[J][2]))))
    # Pyöristys: Uutelanperäntie CORNER_R ennen risteystä ja Neittäväntie CORNER_R sen jälkeen.
    pre = trim_end(north, CORNER_R)
    p_in = pre[-1]
    after = [junction] + east
    p_out = along(after, CORNER_R)
    corner = []
    for i in range(1, 9):
        t = i / 8.0
        corner.append(((1 - t) ** 2 * p_in[0] + 2 * (1 - t) * t * junction[0] + t * t * p_out[0],
                       (1 - t) ** 2 * p_in[1] + 2 * (1 - t) * t * junction[1] + t * t * p_out[1]))
    # Liittymä J:ssä: oikea Neittäväntie kääntyy vanhan reitin suuntaan (pohjoiseen) kaarella, joka alkaa JOIN_IN m ennen J:tä
    # ja päättyy vanhaan reittiin JOIN_OUT näytettä J:n jälkeen (ennen alikulkua, näyte 469).
    # Reitin suora Neittäväntien osuus J:hin saakka (risteys -> J) ja kaari sen lopussa
    ne_line = [p_out, (old[J][0], old[J][2])]
    L = seg_len(ne_line)
    p_a = along(ne_line, max(0.0, L - JOIN_IN))
    p_b = (old[J + JOIN_OUT][0], old[J + JOIN_OUT][2])
    join = []
    for i in range(1, 9):
        t = i / 8.0
        join.append(((1 - t) ** 2 * p_a[0] + 2 * (1 - t) * t * old[J][0] + t * t * p_b[0],
                     (1 - t) ** 2 * p_a[1] + 2 * (1 - t) * t * old[J][2] + t * t * p_b[1]))
    tail = [p_out, p_a]
    path = pre + corner + tail + join
    J0 = J
    J += JOIN_OUT   # uusi reitti korvaa näytteet S...J+JOIN_OUT-1
    path[-1] = (old[J][0], old[J][2])
    clean = [path[0]]
    for p in path[1:]:
        if math.dist(p, clean[-1]) > 0.3:
            clean.append(p)
    path = clean
    total = seg_len(path)
    n = J - S
    print("uusi reitti %.1f m, %d väliä, %.2f m/näyte" % (total, n, total / n))
    pts = [along(path, total * i / n) for i in range(n)]
    # Todellinen matka: 1:1 oikealla alueella (x < REAL_EAST), siitä J:hin lineaarisesti.
    ie = next(i for i, p in enumerate(pts) if p[0] > REAL_EAST and i > 10)
    s0 = old[S][3]
    sj = old[J][3]
    step = total / n
    s_edge = s0 + step * ie
    new = []
    y1 = old[J][1]
    raw_y = [terrain_h(p[0], p[1]) for p in pts]
    # Tien korkeus: vanhan maaston korkeus (liukuva keskiarvo), alussa vanhan reitin korkeus ja lopussa alikulun korkeus.
    ys = []
    for i in range(n):
        lo, hi = max(0, i - 8), min(n, i + 9)
        ys.append(sum(raw_y[lo:hi]) / (hi - lo))
    for i in range(n):
        f_end = max(0.0, min(1.0, (i - (n - 45)) / 45.0))
        ys[i] = ys[i] * (1 - f_end) + y1 * f_end
    corner_i = min(range(n), key=lambda i: math.dist(pts[i], junction))
    for i in range(n):
        s_i = s0 + step * i if i <= ie else s_edge + (sj - s_edge) * (i - ie) / (n - ie)
        asph = i >= corner_i
        new.append([round(pts[i][0], 2), round(ys[i], 2), round(pts[i][1], 2), round(s_i, 1),
                    3.1 if asph else 2.6, 0 if asph else 1, 0])
    print("tiivistys alkaa näytteestä %d (s %.0f), %d -> J: s %.0f -> %.0f; risteys näytteessä %d" % (ie, s_edge, ie, s_edge, sj, corner_i))
    road = old[:S] + new + old[J:]
    assert len(road) == len(old)
    tie["road"] = road
    # Nimet ja kyltit.
    vuoli = J - 100
    tie["road_names"] = names[:S] + ["Uutelanperäntie" if i < corner_i else "Neittäväntie" for i in range(n)][:vuoli - S] \
        + ["Vuolijoentie"] * (J - vuoli) + names[J:]
    tie["road_names"] = tie["road_names"][:len(old)]
    signs = [sg for sg in tie["signs"] if sg["kind"] != "km"]
    for sg in signs:
        if sg["text"] == "Neittäväntie":
            sg["i"] = S + corner_i + 8
        elif sg["text"] == "Vuolijoentie":
            sg["i"] = vuoli
    total_real = tie["real_total"]
    for k in range(11, 1, -1):
        target = total_real - k * 1000.0
        i = next((i for i in range(S, J) if road[i][3] >= target), None)
        if i is not None:
            signs.append({"i": i, "text": "Vaala %d" % k, "kind": "km"})
    tie["signs"] = signs
    # Sillat: vanha haaran silta (280...288) poistuu, reitin muut säilyvät.
    tie["bridges"] = [b for b in tie["bridges"] if not (S <= b[0] < J)]
    for i in range(S, J):
        road[i][6] = 0
    # Pahalahdentie: alkaa oikeasta Neittäväntiestä (J) vanhan reitin näytteitä pitkin entiseen alkuunsa.
    for r in tie["side_roads"]:
        if r["name"] == "Pahalahdentie":
            r["pts"] = [[old[i][0], old[i][2]] for i in range(J0, 399, -1)] + r["pts"]
    # Haara pois; järviseutu oikealle paikalleen.
    branch_pts = [(p[0], p[2]) for b in tie["branches"] for p in b["pts"]]
    tie["branches"] = []
    mm = tie["mokki_map"]
    mm["c"] = list(mm["ref"])
    mm["s"] = [1.0, 1.0]
    for nl in tie["north_lakes"]:
        c, lv = NORTH_LAKES[nl["name"]]
        nl["c"] = c
        nl["level"] = lv
    tie["neittava"] = True
    with open(TIE, "w") as f:
        json.dump(tie, f, ensure_ascii=False, separators=(",", ":"))

    # Maasto: vanhan haaran ja mutkan tiet pois, uuden reitin koodit ja tiivistetyn välin tasoitus.
    o = 20 + nx * nz * 4
    codes = bytearray(raw[o:o + nx * nz])
    rest = raw[o + nx * nz:]
    gone = [(r[0], r[2]) for r in old[S:400]] + branch_pts
    return finish(codes, heights, raw, rest, (nx, nz, x0, z0, cell), old, new, S, J, gone)


def finish(codes, heights, raw, rest, grid, old, new, S, J, gone):
    nx, nz, x0, z0, cell = grid
    keep = [(r[0], r[2]) for r in new] + [(r[0], r[2]) for r in old[400:J + 1]] + [(r[0], r[2]) for r in old[:S]]
    cleared = 0
    lo = (min(p[0] for p in gone) - 12, min(p[1] for p in gone) - 12)
    hi = (max(p[0] for p in gone) + 12, max(p[1] for p in gone) + 12)
    for j in range(nz):
        zc = z0 + j * cell
        if not lo[1] < zc < hi[1]:
            continue
        for i in range(nx):
            xc = x0 + i * cell
            if not lo[0] < xc < hi[0]:
                continue
            k = j * nx + i
            if codes[k] not in (ROAD, SHOULDER):
                continue
            q = (xc, zc)
            if min(math.dist(q, g) for g in gone) > 9.0:
                continue
            if min(math.dist(q, p) for p in keep) < 7.0:
                continue
            codes[k] = FOREST
            cleared += 1
    print("maaruutuja metsäksi %d" % cleared)
    # Uuden reitin koodit ja tasoitus (kaikkialla; oikealla alueella vaala.gd leipoo maaston uudelleen).
    painted = 0
    graded = 0
    for r in new:
        px, pz, py, hw, grav = r[0], r[2], r[1], r[4], r[5]
        reach = hw + 6.0
        for j in range(int((pz - reach - z0) / cell), int((pz + reach - z0) / cell) + 2):
            if not 0 <= j < nz:
                continue
            for i in range(int((px - reach - x0) / cell), int((px + reach - x0) / cell) + 2):
                if not 0 <= i < nx:
                    continue
                d = math.dist((x0 + i * cell, z0 + j * cell), (px, pz))
                if d > reach:
                    continue
                k = j * nx + i
                if codes[k] == 3:  # vesi
                    continue
                if d < hw + 2.5:
                    code = ROAD if (not grav and d < hw + 0.5) else SHOULDER
                    if codes[k] != ROAD:
                        codes[k] = code
                        painted += 1
                w = 1.0 - max(0.0, min(1.0, (d - (hw + 1.0)) / 5.0))
                w = w * w * (3 - 2 * w)
                heights[k] = heights[k] + (py - 0.05 - heights[k]) * w
                graded += 1
    print("koodeja maalattu %d, korkeuksia tasoitettu %d" % (painted, graded))
    with open(MAASTO, "wb") as f:
        f.write(raw[:20])
        f.write(struct.pack("<%df" % (nx * nz), *heights))
        f.write(bytes(codes))
        f.write(rest)


if __name__ == "__main__":
    sys.exit(main())
