"""Puretut 90-luvun talot vanhasta laserkeilauksesta -> assets/kajaani/puretut.json (luetaan tools/kartta/kajaani.py).

Kun talo on purettu (OSM:ssä nykyinen tontti), pohja ja korkeus otetaan laserkeilauksesta ennen purkua: MML:n
laserkeilaus Kajaani 2016 (MML_Kajaani_Finavia_kesa, ruutu Q5223C3, CC BY 4.0, Kapsin peilistä). Tontin raja on
nykyisen OSM-kohteen (parkki, uudisrakennus) pohja levennettynä. Pintamalli 0,5 m (yksikaikuiset ei-maapisteet,
maanpinta luokan 2 pisteistä), rakennus = korkeus hmin..hmax, suurin yhtenäinen alue; pohja suorakulmaisena
monikulmiona talon oman kehyksen (pienin suorakaide) 1 m ruudukossa; selvästi korkeampi osa omaksi osakseen.
Räystäs, harja ja kattotyyppi: tools/kartta/kajaani.py laser_heights samoista pisteistä (kajaani.py tekee sen leivottaessa,
kun --laser-vanha annetaan).

Ennen vanhinta laserkeilausta (2011) puretut talot (GAPS): pohja naapuritalojen OSM-solmuista (aukko kahden talon
päätyseinien välissä, syvyys Kajaanin WMS:n ilmakuvasta 1987) ja räystään korkeus vuoden 1989 kuvista ("laser": "ei").

Ajo: python3 tools/kartta/kajaani_puretut.py --osm kajaani.osm --laser-vanha <kansio, jossa 2016 .laz-ruudut>
"""
import argparse
import glob
import json
import math
import os
import sys

import laspy
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kajaani as K  # noqa: E402
import kajaani_puut as KP  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "kajaani", "puretut.json")
RES = 0.5
# Tontit: OSM-kohde, jonka pohja rajaa haun (m levennys), tunniste, nimi ja osoite, lähteet.
SITES = [
    {"osm": 37896116, "grow": 4.0, "id": -7, "name": "Pekka Heikkisen leipomo", "addr": "Välikatu 7", "hmin": 3.0,
     "hmax": 14.0, "src": "1940-luvun lopun leipomo, paloi 23.5.2018, purettiin 2021 (Yle 2018, 2021, 2025)"},
    {"osm": 953685013, "grow": 3.0, "id": -30, "name": "", "addr": "Kauppakatu 30", "hmin": 2.5, "hmax": 11.0, "type": "retail",
     "src": "1971 rakennettu liiketalo (myöhemmin S-market) Raatihuoneen vieressä, purettiin 2020 (Yle 2019, 2020)"},
    # Raatihuoneentorin länsilaidan matala talo: laser 2011, 2016 ja 2020 4,5 m; OSM:n 7-kerroksinen asuintalo on
    # rakennettu 2020 jälkeen (kajaani.py DROP_BUILDINGS). Ilmakuvissa 1987 ja 2001 sama matala talo, joka täyttää
    # 2011 laserissa nykyisen OSM-pohjan (harvasta 2016 laserista jäljitetty pohja olisi rosoinen).
    {"osm": 580159369, "grow": 1.5, "id": -369, "name": "", "addr": "Raatihuoneentori", "hmin": 2.0, "hmax": 7.5, "pohja": "osm",
     "src": "matala liiketalo Kainuun Sanomien talon ja Pohjolankatu 35:n välissä, purettiin 2020-luvulla (laser 2011–2020)"},
]
# Aukot: talo kahden pystyssä olevan talon välissä, purettu ennen vanhinta laseria. Etukulmat ovat naapurien kadun
# puoleiset kulmasolmut ("etu"), takakulmat naapurien päätyseinää pitkin ("paaty": solmu, jonka suuntaan) syvyyden
# päässä. Osat ("osat": leveys m ensimmäisen naapurin päästä, tunniste, nimi) jakavat aukon kadun suunnassa.
GAPS = [
    # Kauppakatu 26:n ja Wuoren (Kauppakatu 24) välinen 2-kerroksinen keltainen liiketalo (kuvat Suutari ja Wuoren
    # kirjakauppa 1989: VAPO, Matto-Pekka, kioski-grilli, Suutari-Esko; kaakkoispäässä kapea kerma osa, jossa
    # Pekka Pietarin tori ja Millatuulia-markiisi). Ilmakuva 1987: katto ulottuu 37901712:n siiven syvyyteen (15,5 m);
    # ilmakuva 2001 ja laser 2011–2020: pysäköinnin ajoaukko. Purettiin 1989–2001. Räystäs 7,5 m (kuva: 2 kerrosta ja
    # otsa, hieman Wuoren 8,3 m:n räystästä matalampi).
    {"etu": (2415292352, 444825331), "paaty": (2415292340, 444825332), "syvyys": 15.5, "korkeus": 7.5,
     "addr": "Kauppakatu 26", "osat": [(3.0, -126, "Pekka Pietarin tori"), (None, -26, "")],
     "src": "2-kerroksinen liiketalo Wuoren ja STS-pankin välissä (kuvat 1989), purettiin 1989–2001 (ilmakuvat 1987, 2001)"},
]


def osm_way(path, wid):
    import xml.etree.ElementTree as ET
    nodes, nd = {}, None
    for ev, el in ET.iterparse(path, events=("end",)):
        if el.tag == "node":
            nodes[el.get("id")] = K.local(float(el.get("lat")), float(el.get("lon")))
        elif el.tag == "way" and el.get("id") == str(wid):
            nd = [r.get("ref") for r in el.iter("nd")]
    return [nodes[r] for r in nd] if nd else None


def osm_nodes(path, ids):
    import xml.etree.ElementTree as ET
    want, out = {str(i) for i in ids}, {}
    for ev, el in ET.iterparse(path, events=("end",)):
        if el.tag == "node" and el.get("id") in want:
            out[int(el.get("id"))] = K.local(float(el.get("lat")), float(el.get("lon")))
    return out


def gap_buildings(osm):
    """GAPS: aukon pohja naapurien kulmasolmuista, osat kadun suunnassa."""
    out = []
    for gp in GAPS:
        nd = osm_nodes(osm, list(gp["etu"]) + list(gp["paaty"]))
        p1, p2 = np.array(nd[gp["etu"][0]]), np.array(nd[gp["etu"][1]])
        e1 = np.array(nd[gp["paaty"][0]]) - p1
        e2 = np.array(nd[gp["paaty"][1]]) - p2
        p4 = p1 + e1 / np.linalg.norm(e1) * gp["syvyys"]
        p3 = p2 + e2 / np.linalg.norm(e2) * gp["syvyys"]
        f, b = (p2 - p1) / np.linalg.norm(p2 - p1), (p3 - p4) / np.linalg.norm(p3 - p4)
        s = 0.0
        for w, bid, name in gp["osat"]:
            s1 = float(np.linalg.norm(p2 - p1)) if w is None else s + w
            sb = s / np.linalg.norm(p2 - p1) * np.linalg.norm(p3 - p4)
            sb1 = s1 / np.linalg.norm(p2 - p1) * np.linalg.norm(p3 - p4)
            poly = [p1 + f * s, p1 + f * s1, p4 + b * sb1, p4 + b * sb]
            a2 = sum(poly[k][0] * poly[(k + 1) % 4][1] - poly[(k + 1) % 4][0] * poly[k][1] for k in range(4))
            if a2 < 0:
                poly = poly[::-1]
            out.append({"id": bid, "name": name, "addr": gp["addr"], "pts": [[round(float(q[0]), 1), round(float(q[1]), 1)] for q in poly],
                        "src": gp["src"], "laser": "ei", "korkeus": gp["korkeus"]})
            print("%s %s: aukosta %.1f m leveä, %.0f m2" % (gp["addr"], name or bid, s1 - s, abs(a2) / 2.0))
            s = s1
    return out


def trace(mask):
    """Solujen reunat suunnattuina janoina, ketjutus silmukoiksi, suurin silmukka, suorat jatkeet pois."""
    H, W = mask.shape
    nxt = {}
    for j, i in zip(*np.nonzero(mask)):
        if j == 0 or not mask[j - 1, i]:
            nxt[(i, j)] = (i + 1, j)
        if i == W - 1 or not mask[j, i + 1]:
            nxt[(i + 1, j)] = (i + 1, j + 1)
        if j == H - 1 or not mask[j + 1, i]:
            nxt[(i + 1, j + 1)] = (i, j + 1)
        if i == 0 or not mask[j, i - 1]:
            nxt[(i, j + 1)] = (i, j)
    loops, seen = [], set()
    for s in list(nxt):
        if s in seen:
            continue
        loop, p = [], s
        while p not in seen and p in nxt:
            seen.add(p)
            loop.append(p)
            p = nxt[p]
        loops.append(loop)
    loop = max(loops, key=len)
    out = []
    for k in range(len(loop)):
        a, b, c = loop[k - 1], loop[k], loop[(k + 1) % len(loop)]
        if (b[0] - a[0], b[1] - a[1]) != (c[0] - b[0], c[1] - b[1]):
            out.append(b)
    return out


def rdp(pts, eps):
    """Douglas–Peucker suljetulle monikulmiolle: ruudukon porrastus vinolla seinällä suoraksi."""
    def simp(seg):
        if len(seg) < 3:
            return seg
        a, b = np.array(seg[0]), np.array(seg[-1])
        ab = b - a
        L = np.linalg.norm(ab)
        d = [abs(ab[0] * (q[1] - a[1]) - ab[1] * (q[0] - a[0])) / L if L > 1e-6 else float(np.linalg.norm(np.array(q) - a))
             for q in seg[1:-1]]
        k = int(np.argmax(d)) + 1
        if d[k - 1] > eps:
            return simp(seg[:k + 1])[:-1] + simp(seg[k:])
        return [seg[0], seg[-1]]
    far = max(range(len(pts)), key=lambda k: np.linalg.norm(np.array(pts[k]) - np.array(pts[0])))
    ring = pts + [pts[0]]
    out = simp(ring[:far + 1])[:-1] + simp(ring[far:])[:-1]
    return out


def part_polygon(comp, x0, z0):
    """Maskin (paikallinen 0,5 m rasteri) suorakulmainen pohja talon kehyksessä: 1 m ruudukko, yli 1000 m2 talolla 2 m
    (rosoinen reuna pois)."""
    jj, ii = np.nonzero(comp)
    pts = np.stack([x0 + (ii + 0.5) * RES, z0 + (jj + 0.5) * RES], 1)
    c = pts.mean(0)
    best = None
    for a in np.arange(0.0, 90.0, 0.5):
        t = math.radians(a)
        u = np.array([math.cos(t), math.sin(t)])
        v = np.array([-u[1], u[0]])
        pu, pv = (pts - c) @ u, (pts - c) @ v
        ar = (np.percentile(pu, 99.5) - np.percentile(pu, 0.5)) * (np.percentile(pv, 99.5) - np.percentile(pv, 0.5))
        if best is None or ar < best[0]:
            best = (ar, u, v)
    _, u, v = best
    cell = 2.0 if len(pts) * RES * RES > 1000.0 else 1.0
    pu, pv = (pts - c) @ u / cell, (pts - c) @ v / cell
    u0, v0 = math.floor(pu.min()), math.floor(pv.min())
    nu, nv = int(math.ceil(pu.max()) - u0) + 1, int(math.ceil(pv.max()) - v0) + 1
    g = np.zeros((nv, nu), np.int32)
    np.add.at(g, ((pv - v0).astype(int), (pu - u0).astype(int)), 1)
    m = g >= max(1, int(cell * cell / (RES * RES) * 0.4))  # solusta vähintään 40 % osui
    m = ndimage.binary_closing(m, iterations=2)
    m = ndimage.binary_opening(m, iterations=1)
    m = ndimage.binary_fill_holes(m)
    lab, n = ndimage.label(m)
    if n == 0:
        return None
    m = lab == (int(np.argmax(ndimage.sum(m, lab, range(1, n + 1)))) + 1)
    poly = [c + u * (u0 + i) * cell + v * (v0 + j) * cell for i, j in trace(m)]
    poly = [np.array(q) for q in rdp([[float(q[0]), float(q[1])] for q in poly], 0.75 * cell)]
    a2 = sum(poly[k][0] * poly[(k + 1) % len(poly)][1] - poly[(k + 1) % len(poly)][0] * poly[k][1] for k in range(len(poly)))
    if a2 < 0:
        poly = poly[::-1]
    return [[round(float(p[0]), 1), round(float(p[1]), 1)] for p in poly], abs(a2) / 2.0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--osm", required=True)
    ap.add_argument("--laser-vanha", required=True)
    a = ap.parse_args()
    files = sorted(glob.glob(os.path.join(a.laser_vanha, "*.laz")))
    pts = []
    for f in files:
        las = laspy.read(f)
        pts.append(np.stack([np.asarray(las.x), np.asarray(las.y), np.asarray(las.z), np.asarray(las.classification),
                             np.asarray(las.number_of_returns)], 1))
    allp = np.concatenate(pts)
    data = json.load(open(os.path.join(os.path.dirname(OUT), "kartta.json")))
    # Pystyssä olevat: kartan OSM-talot paitsi 90-luvun jälkeiset (DROP_BUILDINGS) ja tontin oma nykyinen talo.
    standing = [bd for bd in data["buildings"] if int(bd["id"]) > 0 and int(bd["id"]) not in K.DROP_BUILDINGS
                and int(bd["id"]) not in [s["osm"] for s in SITES]]
    out = []
    for s in SITES:
        site = osm_way(a.osm, s["osm"])
        xs, zs = [p[0] for p in site], [p[1] for p in site]
        x0, x1, z0, z1 = min(xs) - 25, max(xs) + 25, min(zs) - 25, max(zs) + 25
        E, N = KP.local_to_tm([x0, x1, x0, x1], [z0, z0, z1, z1])
        sel = (allp[:, 0] > min(E)) & (allp[:, 0] < max(E)) & (allp[:, 1] > min(N)) & (allp[:, 1] < max(N))
        p = allp[sel]
        lx, lz = KP.tm_to_local(p[:, 0], p[:, 1])
        W, H = int((x1 - x0) / RES), int((z1 - z0) / RES)
        ix = np.clip(((lx - x0) / RES).astype(int), 0, W - 1)
        iz = np.clip(((lz - z0) / RES).astype(int), 0, H - 1)
        g = p[:, 3] == 2
        cnt = np.zeros((H // 4 + 1, W // 4 + 1))
        sm = np.zeros_like(cnt)
        np.add.at(sm, (iz[g] // 4, ix[g] // 4), p[g, 2])
        np.add.at(cnt, (iz[g] // 4, ix[g] // 4), 1)
        G = np.where(cnt > 0, sm / np.maximum(cnt, 1), np.nan)
        idx = ndimage.distance_transform_edt(np.isnan(G), return_distances=False, return_indices=True)
        G = G[tuple(idx)]
        hag = p[:, 2] - G[iz // 4, ix // 4]
        top = np.zeros((H, W))
        nsel = (~g) & (p[:, 4] == 1) & (p[:, 3] != 7)
        np.maximum.at(top, (iz[nsel], ix[nsel]), hag[nsel])
        top = ndimage.grey_closing(top, size=3)
        img = Image.new("L", (W, H), 0)
        ImageDraw.Draw(img).polygon([((q[0] - x0) / RES, (q[1] - z0) / RES) for q in site], fill=1)
        inside = ndimage.binary_dilation(np.array(img) > 0, iterations=int(s["grow"] / RES))
        # Pystyssä olevat talot (kartta.json) pois, ettei naapuri sekoitu purettuun.
        stand = Image.new("L", (W, H), 0)
        sd = ImageDraw.Draw(stand)
        for bd in standing:
            if any(x0 < q[0] < x1 and z0 < q[1] < z1 for q in bd["pts"]):
                sd.polygon([((q[0] - x0) / RES, (q[1] - z0) / RES) for q in bd["pts"]], fill=1)
        if s.get("pohja") == "osm":
            # Vanha talo täytti nykyisen OSM-pohjan (tarkistettu tiheämmästä 2011 laserista): pohja OSM:stä, korkeus
            # laserista (kajaani.py laser_heights).
            own = np.array(img) > 0
            hv = top[own & (top > s["hmin"]) & (top < s["hmax"])]
            poly = [[round(float(q[0]), 1), round(float(q[1]), 1)] for q in site[:-1]]
            a2 = sum(poly[k][0] * poly[(k + 1) % len(poly)][1] - poly[(k + 1) % len(poly)][0] * poly[k][1] for k in range(len(poly)))
            out.append({"id": s["id"], "name": s["name"], "addr": s["addr"], "type": s.get("type", "yes"), "osm_site": s["osm"],
                        "pts": poly if a2 > 0 else poly[::-1], "src": s["src"],
                        "h50": round(float(np.percentile(hv, 50)), 1), "h90": round(float(np.percentile(hv, 90)), 1)})
            print("%s: OSM-pohja, %d kulmaa, %.0f m2, korkeus p50 %.1f p90 %.1f m" % (s["addr"], len(poly), abs(a2) / 2.0,
                                                                                  np.percentile(hv, 50), np.percentile(hv, 90)))
            continue
        bm = (top > s["hmin"]) & (top < s["hmax"]) & inside & ~ndimage.binary_dilation(np.array(stand) > 0, iterations=1)
        bm = ndimage.binary_opening(ndimage.binary_closing(bm, iterations=2), iterations=2)
        lab, n = ndimage.label(bm)
        if n == 0:
            print("%s: ei rakennusta laserissa" % s["addr"])
            continue
        comp = lab == (int(np.argmax(ndimage.sum(bm, lab, range(1, n + 1)))) + 1)
        # Kaksi korkeustasoa (1-ulotteinen k-means): jos ryhmät eroavat yli 3 m (kerros), kumpikin oma osansa, ei
        # päällekkäin. Pienempi vaihtelu (lastauslaituri, ilmanvaihtokonehuone) jää yhden talon sisään.
        hv = top[comp]
        c0, c1 = float(np.percentile(hv, 20)), float(np.percentile(hv, 90))
        for _ in range(20):
            t = (c0 + c1) / 2.0
            lo, hi = hv[hv < t], hv[hv >= t]
            if len(lo) == 0 or len(hi) == 0:
                break
            c0, c1 = float(lo.mean()), float(hi.mean())
        parts = [("", comp)]
        if c1 - c0 > 3.0:
            t = (c0 + c1) / 2.0
            # Harva laser (noin 0,6 p/m2): ensin sulku, sitten avaus, muuten pisteinen maski kuluu pois.
            high = ndimage.binary_opening(ndimage.binary_closing(comp & (top >= t), iterations=3) & comp, iterations=1)
            low = ndimage.binary_opening(comp & ~ndimage.binary_dilation(high, iterations=1), iterations=2)
            if low.sum() * RES * RES >= 30.0 and high.sum() * RES * RES >= 30.0:
                big = (lambda m: m.sum())
                parts = sorted([(" (matala osa)", low), (" (korkea osa)", high)], key=lambda e: -big(e[1]))
                parts = [("", parts[0][1]), (parts[1][0], parts[1][1])]
        for k, (suffix, pc) in enumerate(parts):
            res = part_polygon(pc, x0, z0)
            if res is None:
                continue
            poly, ar = res
            hv = top[pc]
            out.append({"id": s["id"] - k * 100, "name": s["name"] + suffix if s["name"] else "", "addr": s["addr"],
                        "type": s.get("type", "yes"), "osm_site": s["osm"], "pts": poly, "src": s["src"],
                        "h50": round(float(np.percentile(hv, 50)), 1), "h90": round(float(np.percentile(hv, 90)), 1)})
            print("%s%s: %d kulmaa, %.0f m2, korkeus p50 %.1f p90 %.1f m" % (s["addr"], suffix, len(poly), ar,
                                                                           np.percentile(hv, 50), np.percentile(hv, 90)))
    out += gap_buildings(a.osm)
    json.dump({"source": "MML laserkeilaus 2016 (CC BY 4.0), %s; aukot: OSM-naapurit, Kajaanin WMS ilmakuva 1987 ja "
                         "Commons-kuvat 1989" % ", ".join(os.path.basename(f) for f in files),
               "buildings": out}, open(OUT, "w"), ensure_ascii=False, indent=1)
    print("kirjoitettu", os.path.relpath(OUT))


if __name__ == "__main__":
    main()
