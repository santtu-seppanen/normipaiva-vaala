#!/usr/bin/env python3
"""Vaalan 1:1-kartan kohteet OSM-pohjille (assets/vaala/yksi/tie.json, maasto.bin, puut.bin).

Ajo: venv/bin/python tools/vaala_bake.py --yksi --cache <välimuisti> (ajaa tämän lopuksi), tai erikseen
venv/bin/python tools/vaala_yksi.py, kun bake on jo tehnyt pohjan (ajo ei ole toistettava: aja bake uudelleen).

Vaalan kartta on 1:1 (docs/kehitys.md "Vaalan kartta 1:1"): kehys on karttakehys (origo mökin osoitepiste, x itään,
z etelään) eikä mitään siirretä. Pelin omat mallit (kirkko, kunnantalo, apteekki, urheilutalo, asema, matkakeskus
Zabukeineen) tehdään oikean
rakennuksen pohjan päälle: keskipiste, pitkä sivu ja mitat pienimmästä ympäröivästä suorakaiteesta (obb), julkisivu
lähimmälle kadulle. Oikea pohja poistetaan rakennuslistasta (vaala.gd piirtää mallin sen tilalle). Satama ja uiton
laituri haetaan oikean paikan viereen rantaan (tools/vaala_satama.py, lähin rantaruutu), lava on bakessa
(tools/vaala_lava.py, lat/lon). Pisteet, joille OSM:ssä ei ole rakennusta (apteekki ja linja-autoasema ovat
pistekohteita), haetaan pisteen sisältävästä tai lähimmästä maastotietokannan rakennuksesta. Gasthausille piha ja
pihatie Vaalantielle, puut pois ympäriltä (keskusta_lisat). Valmiiseen dataan erikseen: vaala_yksi.py --lisat.
"""
import json
import math
import os
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vaala_lava as VL  # noqa: E402
import vaala_satama as VSA  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DIR = os.path.join(ROOT, "assets", "vaala", "yksi")
TIE = os.path.join(DIR, "tie.json")
MAASTO = os.path.join(DIR, "maasto.bin")
PUUT = os.path.join(DIR, "puut.bin")

RISTEYS_J = (7153.0, -5317.0)  # Pahalahdentien alku (OSM way 178199687)
KIRKKO_ID = 178199719          # Vaalan kirkko
KUNNANTALO_ID = 225699563      # Kunnanvirasto
STATION_ID = 178199720         # Vaalan rautatieasema
SEURANTALO_ID = 571067397      # Seurantalo: pelin urheilutalo
APTEEKKI = (64.555284, 26.830413)  # OSM node 4683319176 "Vaalan apteekki" (amenity=pharmacy)
# Venesataman laituri (OSM way 225699613, man_made=pier, 48,5 m etelään järvelle): satama sen rantapään juureen.
VENESATAMA_LAITURI = ((64.5516922, 26.8373010), (64.5512561, 26.8373018))
# Aseman laituri 1 (OSM way 454541778, railway=platform, betoni), radan ja asemarakennuksen välissä.
ASEMA_LAITURI = ((64.5581274, 26.8431254), (64.5581128, 26.8431365), (64.5580982, 26.8431476), (64.5580918, 26.8431024),
                 (64.5575682, 26.8393749), (64.5575828, 26.8393637), (64.5575974, 26.8393526), (64.5577082, 26.8401415),
                 (64.5580413, 26.8425125), (64.5580979, 26.8429153))
UITONTIE = "Uitontie"              # uiton laituri Uitontien rantapäähän
TOWN_THIN_R = 300.0


def obb(pts):
    """Pienin ympäröivä suorakaide: (keskipiste, pitkän sivun suunta, pituus, syvyys)."""
    pts = [tuple(q) for q in pts]
    if pts[0] == pts[-1]:
        pts = pts[:-1]
    best = None
    for a, b in zip(pts, pts[1:] + pts[:1]):
        L = math.dist(a, b)
        if L < 1e-6:
            continue
        u = ((b[0] - a[0]) / L, (b[1] - a[1]) / L)
        v = (-u[1], u[0])
        us = [q[0] * u[0] + q[1] * u[1] for q in pts]
        vs = [q[0] * v[0] + q[1] * v[1] for q in pts]
        area = (max(us) - min(us)) * (max(vs) - min(vs))
        if best is None or area < best[0]:
            cu, cv = (max(us) + min(us)) / 2.0, (max(vs) + min(vs)) / 2.0
            c = (u[0] * cu + v[0] * cv, u[1] * cu + v[1] * cv)
            lu, lv = max(us) - min(us), max(vs) - min(vs)
            best = (area, c, u if lu >= lv else v, max(lu, lv), min(lu, lv))
    return best[1:]


def seg_closest(p, a, b):
    dx, dz = b[0] - a[0], b[1] - a[1]
    L2 = dx * dx + dz * dz or 1e-9
    t = max(0.0, min(1.0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dz) / L2))
    q = (a[0] + dx * t, a[1] + dz * t)
    return math.dist(p, q), q


def in_poly(p, poly):
    ins = False
    j = len(poly) - 1
    for i in range(len(poly)):
        if (poly[i][1] > p[1]) != (poly[j][1] > p[1]) and \
                p[0] < (poly[j][0] - poly[i][0]) * (p[1] - poly[i][1]) / (poly[j][1] - poly[i][1]) + poly[i][0]:
            ins = not ins
        j = i
    return ins


def streets(tie):
    """Ajettavat kadut ja päätie janoina [(a, b)]."""
    out = []
    rd = [(q[0], q[2]) for q in tie["road"]]
    out += list(zip(rd, rd[1:]))
    for r in tie["side_roads"]:
        if r["kind"] == "road" and r["hw"] not in ("footway", "cycleway", "path", "steps", "track", "pedestrian"):
            p = [tuple(q[:2]) for q in r["pts"]]
            out += list(zip(p, p[1:]))
    return out


def nearest_street(tie, p):
    return min((seg_closest(p, a, b) for a, b in streets(tie)), key=lambda t: t[0])


def place(tie, pts, extra=None):
    """Mallin paikka pohjan päälle: c, face (pitkän sivun normaali lähimmälle kadulle), len, depth."""
    c, u, L, D = obb(pts)
    n = (-u[1], u[0])
    _d, q = nearest_street(tie, c)
    if (q[0] - c[0]) * n[0] + (q[1] - c[1]) * n[1] < 0.0:
        n = (-n[0], -n[1])
    out = {"c": [round(c[0], 2), round(c[1], 2)], "face": [round(n[0], 4), round(n[1], 4)], "len": round(L, 1), "depth": round(D, 1)}
    out.update(extra or {})
    return out


def kirkko(tie, pts):
    """Vaalan kirkko (Dag Englund 1961, laajennus 1988: seurakuntakeskus ja kellotapuli; fi.wikipedia, Commons
    "Vaala church.JPG"): tiilinen pitkäkirkko (346 m², tässä 27 x 13 m) OSM-pohjan keskellä pitkän akselin suuntaan, julkisivu
    (+face) lähimmälle kadulle; muu pohja (pts) on matala seurakuntakeskus (scripts/vaala_talot.gd kirkko)."""
    c, u, L, D = obb(pts)
    _d, q = nearest_street(tie, c)
    if (q[0] - c[0]) * u[0] + (q[1] - c[1]) * u[1] < 0.0:
        u = (-u[0], -u[1])
    return {"c": [round(c[0], 2), round(c[1], 2)], "face": [round(u[0], 4), round(u[1], 4)], "len": 27.0, "depth": 13.0,
            "tower": 4.2, "pts": [[round(p[0], 2), round(p[1], 2)] for p in pts], "foot": [round(L, 1), round(D, 1)]}


def centroid(pts):
    return (sum(q[0] for q in pts) / len(pts), sum(q[1] for q in pts) / len(pts))


def take(tie, bid):
    """Rakennus pois listasta (malli tulee tilalle): sen pohja."""
    b = next(b for b in tie["buildings"] if b["id"] == bid)
    tie["buildings"].remove(b)
    return b["pts"]


def take_at(tie, p, rmax=25.0):
    """Pisteen sisältävä (tai lähin rmax m:n sisällä) rakennus pois listasta: sen pohja ja id."""
    best = None
    for b in tie["buildings"]:
        pts = b["pts"]
        d = 0.0 if in_poly(p, pts) else min(seg_closest(p, a, c)[0] for a, c in zip(pts, pts[1:] + pts[:1]))
        if d < rmax and (best is None or d < best[0]):
            best = (d, b)
    if best is None:
        sys.exit("ei rakennusta pisteen %s lähellä" % (p,))
    tie["buildings"].remove(best[1])
    return best[1]["pts"], best[1]["id"], best[0]


def station(tie):
    """Asema todellisen rakennuksen pohjalle (vaala.gd piirtää mallin), laituri OSM:n laiturista, ovi radan vastaiselle
    (kadun) puolelle, suunta lähimmän raiteen mukaan."""
    b = next(b for b in tie["buildings"] if b["id"] == STATION_ID)
    c, u, L, D = obb(b["pts"])
    best = (1e9, None, None)
    for sr in tie["side_roads"]:
        if sr["kind"] != "rail":
            continue
        for p0, p1 in zip(sr["pts"], sr["pts"][1:]):
            d, q = seg_closest(c, p0[:2], p1[:2])
            if d < best[0]:
                best = (d, q, (p1[0] - p0[0], p1[1] - p0[1]))
    d_rail, rq, rdir = best
    rl = math.hypot(*rdir)
    ra = (rdir[0] / rl, rdir[1] / rl)
    if ra[0] < 0.0:
        ra = (-ra[0], -ra[1])
    n = ((rq[0] - c[0]) / d_rail, (rq[1] - c[1]) / d_rail)  # asemalta radalle
    door = (c[0] - n[0] * (D / 2.0 + 0.4), c[1] - n[1] * (D / 2.0 + 0.4))
    platform = [[round(v, 2) for v in VL.to_xz(*q)] for q in ASEMA_LAITURI]
    print("asema: rakennus %.1f x %.1f m, raide %.1f m keskeltä" % (L, D, d_rail))
    return {"id": STATION_ID, "pts": b["pts"], "door": [round(door[0], 2), round(door[1], 2)],
            "out": [round(-n[0], 4), round(-n[1], 4)], "along": [round(ra[0], 4), round(ra[1], 4)],
            "platform": platform, "track": [], "roundabout": {"c": [round(c[0], 2), round(c[1], 2)], "r": 0.0}}


def trim_roads(tie, models):
    """Sivutiet (ei radat) pois: ruudukon reunan 10 m:n vyö, päätien alun eteläpuoli (sinne pääsee vain kartan
    ulkopuolelta: paluuviivan yli siirrytään Neittävälle) ja mallien suorakaiteet (obb, jonka malli täyttää kokonaan:
    OSM:n polku kulki L-muotoisen pohjan sisäkulmassa)."""
    raw = open(MAASTO, "rb").read()
    nx, nz, x0, z0, cell = struct.unpack_from("<iifff", raw, 0)
    lo = (x0 + 10.0, z0 + 10.0)
    hi = (x0 + (nx - 1) * cell - 10.0, z0 + (nz - 1) * cell - 10.0)
    south = tie["road"][0][2] + 20.0

    def gone(q, small):
        if not (lo[0] <= q[0] <= hi[0] and lo[1] <= q[1] <= hi[1]) or q[1] > south:
            return True
        for m in models:
            if "pts" in m:  # kirkko: koko pohja (seurakuntakeskus)
                pp = m["pts"]
                if in_poly(q, pp) or min(seg_closest(q, a, b)[0] for a, b in zip(pp, pp[1:] + pp[:1])) < 1.5:
                    return True
                continue
            f = m["face"]
            u = (-f[1], f[0])
            dx, dz = q[0] - m["c"][0], q[1] - m["c"][1]
            # Polut ja pihatiet myös mallin etupihalta (parkki, portaat, aita: 16 m julkisivusta).
            front = m["depth"] / 2.0 + (16.0 if small else 1.5)
            if abs(dx * u[0] + dz * u[1]) < m["len"] / 2.0 + 1.5 and -m["depth"] / 2.0 - 1.5 < dx * f[0] + dz * f[1] < front:
                return True
        return False
    # Polkujen päät rakennusten seinillä (OSM:n polku vie ovelle) ja kauppojen pihavarusteiden (K-Market: automaatti, kärryt)
    # alla eivät ole ajoaluetta: polku loppuu 2,5 m seinästä, K-Marketin ympäriltä 8 m.
    walls = []
    for b in tie["buildings"]:
        pts = b["pts"]
        xs, zs = [q[0] for q in pts], [q[1] for q in pts]
        walls.append((pts, (min(xs), min(zs), max(xs), max(zs)), 8.0 if b["id"] == KMARKET_ID else 2.5))

    def at_wall(q):
        for pts, bb, d in walls:
            if bb[0] - d <= q[0] <= bb[2] + d and bb[1] - d <= q[1] <= bb[3] + d:
                if in_poly(q, pts) or min(seg_closest(q, a, c)[0] for a, c in zip(pts, pts[1:] + pts[:1])) < d:
                    return True
        return False
    out = []
    cut = 0
    for r in tie["side_roads"]:
        if r["kind"] != "road":
            out.append(r)
            continue
        dense = []
        for a, b in zip(r["pts"], r["pts"][1:]):
            m = max(1, int(math.dist(a, b) / 2.0))
            dense += [[round(a[0] + (b[0] - a[0]) * t / m, 2), round(a[1] + (b[1] - a[1]) * t / m, 2)] for t in range(m)]
        dense.append(r["pts"][-1])
        cur = []
        small = r["hw"] in ("footway", "cycleway", "path", "service", "track", "steps")
        for q in dense:
            if gone(q, small) or (small and r["hw"] != "service" and at_wall(q)):
                if len(cur) > 1:
                    out.append(dict(r, pts=cur))
                cur = []
                cut += 1
            else:
                cur.append(q)
        if len(cur) > 1:
            out.append(dict(r, pts=cur))
    tie["side_roads"] = out
    print("sivutiet: reunoilta, etelästä ja mallien alta pois %d pistettä" % cut)


def lava_lot(tie):
    """Lavan parkki aidan ulkopuolelle portin eteen (kuten vanhassa datassa tools/vaala_asematie.py: aidan sisäpuoli on
    kävelyaluetta): Pahalahdentie päättyy parkin ajokaistalle, lava.road = ajokaista, lava.lot = parkin mitat."""
    lv = tie["lava"]
    g = lv["gate"]
    lot = {"c": [round(g[0] - 2.75, 2), round(g[1] - 4.62, 2)], "ax": [1.0, 0.0], "front": [0.0, -1.0], "ua": -10.0, "nb": 8,
           "v0": 1.5, "aisle": 6.0}
    end_z = g[1] - 14.62
    lane_z = lot["c"][1] - 1.5 - 5.0 - 3.0
    paha = next(r for r in tie["side_roads"] if r["name"] == "Pahalahdentie")
    pts = paha["pts"]
    k = next(i for i in range(1, len(pts)) if (pts[i - 1][1] - end_z) * (pts[i][1] - end_z) <= 0.0)
    a, b = pts[k - 1], pts[k]
    t = (end_z - a[1]) / (b[1] - a[1])
    paha["pts"] = pts[:k] + [[round(a[0] + (b[0] - a[0]) * t, 2), round(end_z, 2)]]
    x0 = lot["c"][0] + lot["ua"]
    lv["lot"] = lot
    lv["road"] = [[round(x0 + 1.0, 2), round(lane_z, 2)], [round(x0 + 8 * 2.6 - 1.0, 2), round(lane_z, 2)]]
    print("lavan parkki", lot["c"], "Pahalahdentie päättyy", paha["pts"][-1])


def main():
    tie = json.load(open(TIE))
    if tie.get("yksi_kohteet"):
        sys.exit("tie.json on jo käsitelty (yksi_kohteet); aja vaala_bake.py --yksi uudelleen")
    lava_lot(tie)
    ks = {}
    ks["kirkko"] = kirkko(tie, take(tie, KIRKKO_ID))
    ks["kunnantalo"] = place(tie, take(tie, KUNNANTALO_ID))
    ap_pts, ap_id, ap_d = take_at(tie, VL.to_xz(*APTEEKKI))
    ks["apteekki"] = place(tie, ap_pts, {"park_depth": 6.0})
    print("apteekki: rakennus %s, piste %.1f m pohjasta" % (ap_id, ap_d))
    ks["asema"] = station(tie)
    gh = next((b for b in tie["buildings"] if b["id"] == VL_GASTHAUS), None)
    if gh is not None:
        ks["gasthaus_face"] = place(tie, gh["pts"])["face"]
    km = next((b for b in tie["buildings"] if b["id"] == KMARKET_ID), None)
    if km is not None:
        ks["kmarket_pts"] = km["pts"]
    tie["keskusta"] = ks
    tie["urheilutalo"] = place(tie, take(tie, SEURANTALO_ID), {"park_depth": 14.0, "id": SEURANTALO_ID})
    trim_roads(tie, [ks["kirkko"], ks["kunnantalo"], ks["apteekki"], tie["urheilutalo"]])
    tie["risteys_j"] = list(RISTEYS_J)
    # Keskustan pihapuiden harvennus (vaala.gd _build_trees): Siitarin, torin, kunnanviraston ja kirkon seutu.
    tori = next((r for r in tie["side_roads"] if r.get("name") == "Vaalan tori"), None)
    pts = [tuple(tie["siitari"]), tuple(ks["kirkko"]["c"]), tuple(ks["kunnantalo"]["c"])] + ([centroid(tori["pts"])] if tori else [])
    tie["town_thin"] = {"c": [round(v, 1) for v in centroid(pts)], "r": TOWN_THIN_R}
    clear = keskusta_lisat(tie)
    tie["yksi_kohteet"] = True
    with open(TIE, "w") as f:
        json.dump(tie, f, ensure_ascii=False, separators=(",", ":"))
    clear_trees(clear, "matkakeskus ja Gasthaus")
    for k, v in ks.items():
        if isinstance(v, dict) and "c" in v:
            print("%s c %s len %s depth %s face %s" % (k, v["c"], v.get("len"), v.get("depth"), v.get("face")))
    print("urheilutalo", tie["urheilutalo"])
    # Satama Venesataman laiturin juureen ja uiton laituri Uitontien rantapäähän (lähin kelvollinen rantaruutu).
    VSA.TIE, VSA.MAASTO, VSA.PUUT = TIE, MAASTO, PUUT
    root = VL.to_xz(*VENESATAMA_LAITURI[0])
    tip = VL.to_xz(*VENESATAMA_LAITURI[1])
    L = math.dist(root, tip)
    VSA.apply(target=root, dock_len=round(L, 1), fixed=(root, ((tip[0] - root[0]) / L, (tip[1] - root[1]) / L)))
    ut = next(r for r in tie["side_roads"] if r.get("name") == UITONTIE)
    end = min((tuple(ut["pts"][0]), tuple(ut["pts"][-1])), key=lambda q: q[1])  # pohjoispää, rantaa kohti
    sat = json.load(open(TIE))["satama"]
    for spot in shore_spots(end, 3.2):
        try:
            VSA.apply(target=end, key="uitto", name=UITONTIE, tag="_uitto", dock_len=9.0, park_back=9.0, park_r=(13.0, 8.0),
                      fixed=spot)
            break
        except SystemExit as e:
            print("  ", e)


def shore_spots(p0, max_bank):
    """Uiton laiturin juuren ehdokkaat lähimmästä alkaen: rantaruutu (kuiva, vesi vieressä) pisteestä p0, jossa törmä on enintään max_bank m
    vedenpinnan yllä ja laiturin suunnassa (rannalta veden painopisteeseen 30 m säteellä) on avovettä 20 m."""
    tie = json.load(open(TIE))
    wl = tie["water_level"]
    raw = open(MAASTO, "rb").read()
    nx, nz, x0, z0, cell = struct.unpack_from("<iifff", raw, 0)
    h = struct.unpack_from("<%df" % (nx * nz), raw, 20)
    codes = raw[20 + nx * nz * 4:20 + nx * nz * 5]

    def at(p):
        i, j = int(round((p[0] - x0) / cell)), int(round((p[1] - z0) / cell))
        return (codes[j * nx + i], h[j * nx + i]) if 0 <= i < nx and 0 <= j < nz else (255, 0.0)

    bld = [tuple(q) for b in tie["buildings"] for q in b["pts"]]
    cand = []
    for j in range(1, nz - 1):
        for i in range(1, nx - 1):
            k = j * nx + i
            if codes[k] == 3 or not any(codes[k + o] == 3 for o in (1, -1, nx, -nx)):
                continue
            q = (x0 + i * cell, z0 + j * cell)
            cand.append((math.dist(q, p0), q))
    for dist, q in sorted(cand)[:400]:
        wet = [(q[0] + dx, q[1] + dz) for dx in range(-28, 29, 4) for dz in range(-28, 29, 4)
               if dx * dx + dz * dz <= 900 and at((q[0] + dx, q[1] + dz))[0] == 3]
        if len(wet) < 12:
            continue
        cx, cz = sum(w[0] for w in wet) / len(wet) - q[0], sum(w[1] for w in wet) / len(wet) - q[1]
        n = math.hypot(cx, cz)
        d = (cx / n, cz / n)
        if not all(at((q[0] + d[0] * t, q[1] + d[1] * t))[0] == 3 for t in range(4, 21, 2)):
            continue
        if at(q)[1] - wl > max_bank or at((q[0] - d[0] * 9.0, q[1] - d[1] * 9.0))[1] - wl > max_bank + 1.2:
            continue
        if any(math.dist(q, b) < 25.0 for b in bld):
            continue  # sauna ja parkki eivät talojen päälle (kuten vaala_satama.py BUILD_FAR)
        print("uitto: rantaruutu %.0f m Uitontien päästä, törmä %.1f m" % (dist, at(q)[1] - wl))
        yield (q, d)

VL_GASTHAUS = 534430535
KMARKET_ID = 225699583
# Vaalan matkakeskus: OSM way 508285476 (Järvikyläntie 1, sama osoite kuin torilla), jonka vieressä (5 m) on
# OSM:n linja-autoasema (node 9843226558 amenity=bus_station "Vaala"), taksiasema (node 4977182671 "Vaalan taksiasema")
# ja pysäkki "Vaalan tori" (node 4683340403). Pohja on taittunut: 32 m:n pohjoissiipi ja Vaalantien puolella kaakkoon
# kääntyvä siipi. Pelin malli (vaala.gd _build_matkakeskus) on suora: MK_LEN m pohjoissiiven suuntaan pohjoispäädystä,
# leveys pohjoissiiven leveys; Zabuki on sen eteläpäädyssä (+u, Vaalantien puoli) ja julkisivu itään torille.
MATKAKESKUS_ID = 508285476
MK_LEN = 46.0                  # mallin ikkunarivit, torni ja katos on mitoitettu 46 m:n rungolle (vanha data)
# Zabukin piha ja parkki eteläpäädyn edessä (vaala.gd _build_zabuki_lot, kehys: u = sivuun (+ länteen Gasthausin
# puolelle), v = ulos päädystä): parkki 8 ruutua u -14..6,8, ettei se ulotu Gasthausin seinään (lännessä) eikä torille
# (idässä); liittymä parkin ajokaistalta lähimpään ajotiehen (huoltotie Vaalantielle, nimi "-" = ei nimettyä tietä).
ZABUKI_LOT = {"u0": -14.0, "nb": 8, "links": [[-5.0, 19.0, 6.0]]}
GH_YARD = 12.0                 # Gasthausin piha julkisivusta ulospäin (m)
GH_CLEAR = 8.0                 # puut pois Gasthausin seinistä näin kauas
SMALL_PATHS = ("footway", "path", "steps")


def rect(c, u, v, u0, u1, v0, v1):
    return [[round(c[0] + u[0] * a + v[0] * b, 2), round(c[1] + u[1] * a + v[1] * b, 2)]
            for a, b in ((u0, v0), (u1, v0), (u1, v1), (u0, v1))]


def grow(poly, d):
    """Kupera monikulmio (myötä- tai vastapäivään) kasvatettuna d m keskipisteestä poispäin (riittää suorakaiteille)."""
    c = centroid(poly)
    out = []
    for q in poly:
        dx, dz = q[0] - c[0], q[1] - c[1]
        L = math.hypot(dx, dz) or 1.0
        out.append([q[0] + dx / L * d * 1.42, q[1] + dz / L * d * 1.42])
    return out


def cut_paths(tie, polys):
    """Polut (footway, path, steps) pois mallin ja pihojen alta (asfaltti tai seinä tulee tilalle)."""
    out = []
    cut = 0
    for r in tie["side_roads"]:
        if r["kind"] != "road" or r["hw"] not in SMALL_PATHS:
            out.append(r)
            continue
        dense = []
        for a, b in zip(r["pts"], r["pts"][1:]):
            m = max(1, int(math.dist(a, b) / 1.0))
            dense += [[round(a[0] + (b[0] - a[0]) * t / m, 2), round(a[1] + (b[1] - a[1]) * t / m, 2)] for t in range(m)]
        dense.append(r["pts"][-1])
        cur = []
        for q in dense:
            if any(in_poly(q, p) for p in polys):
                if len(cur) > 1:
                    out.append(dict(r, pts=cur))
                cur = []
                cut += 1
            else:
                cur.append(q)
        if len(cur) > 1:
            out.append(dict(r, pts=cur))
    tie["side_roads"] = out
    return cut


def matkakeskus(tie):
    """Matkakeskus OSM-pohjalle (keskusta.matkakeskus: c, face, len, depth, zabuki_lot) ja Zabuki sen eteläpäätyyn
    (vaala.gd _tori_prep: Zabukin luukku mallin +u-päädyssä). Palauttaa mallin, pihan ja parkin monikulmiot (puut ja polut pois)."""
    pts = take(tie, MATKAKESKUS_ID)
    ring = [tuple(q) for q in pts] + [tuple(pts[0])]
    a, b = max(zip(ring, ring[1:]), key=lambda e: math.dist(*e))  # pisin sivu: pohjoissiiven länsiseinä
    L = math.dist(a, b)
    ax = ((b[0] - a[0]) / L, (b[1] - a[1]) / L)
    if ax[1] < 0.0:
        ax = (-ax[0], -ax[1])  # +ax etelään (Vaalantien puoli, Zabukin pääty)
    n = (ax[1], -ax[0])  # itään (torille): vaala.gd +u = (-f.y, f.x) = ax
    tori = next(r for r in tie["side_roads"] if r.get("name") == "Vaalan tori")
    tc = centroid(tori["pts"])
    if (tc[0] - a[0]) * n[0] + (tc[1] - a[1]) * n[1] < 0.0:
        sys.exit("matkakeskus: tori ei ole pohjoissiiven itäpuolella, Zabukin pääty olisi väärä")
    s = [q[0] * ax[0] + q[1] * ax[1] for q in pts]
    s0 = min(s)
    arm = [q for q, sq in zip(pts, s) if sq <= s0 + L * 0.95]  # pohjoissiiven kulmat
    w = [q[0] * n[0] + q[1] * n[1] for q in arm]
    depth, w0 = max(w) - min(w), (max(w) + min(w)) / 2.0
    sc = s0 + MK_LEN / 2.0
    c = (ax[0] * sc + n[0] * w0, ax[1] * sc + n[1] * w0)
    mk = {"c": [round(c[0], 2), round(c[1], 2)], "face": [round(n[0], 4), round(n[1], 4)], "len": MK_LEN,
          "depth": round(depth, 1), "id": MATKAKESKUS_ID, "zabuki_lot": ZABUKI_LOT}
    tie["keskusta"]["matkakeskus"] = mk
    # Laituri (asfaltti, parkings) julkisivusta OSM:n huoltotiehen (bussien lenkki, 8-10 m seinästä) katoksen ja
    # linja-autopysäkin kohdalla (vaala.gd _build_matkakeskus: katos u -22,5..2, pysäkki u -6, kukkapenkki u 1,6).
    tie["parkings"].append(rect(c, ax, n, -24.0, 0.0, depth / 2.0 + 0.2, depth / 2.0 + 8.5))
    body = rect(c, ax, n, -MK_LEN / 2.0, MK_LEN / 2.0, -depth / 2.0, depth / 2.0)
    front = rect(c, ax, n, -MK_LEN / 2.0, MK_LEN / 2.0, depth / 2.0, depth / 2.0 + 12.0)  # torni, katos, autot, kukkapenkki
    # Zabukin kehys (vaala.gd _build_zabuki_lot): c = eteläpäädyn seinä, f = ax, u-akseli (-f.y, f.x).
    zc = (c[0] + ax[0] * MK_LEN / 2.0, c[1] + ax[1] * MK_LEN / 2.0)
    zu = (-ax[1], ax[0])
    lot_u1 = ZABUKI_LOT["u0"] + ZABUKI_LOT["nb"] * 2.6
    yard = rect(zc, zu, ax, -27.0, 8.0, 0.0, 10.0)
    lot = rect(zc, zu, ax, ZABUKI_LOT["u0"], lot_u1, 9.0, 9.0 + 5.0 + 5.5)
    gh = next(b for b in tie["buildings"] if b["id"] == VL_GASTHAUS)["pts"]
    for nm, poly in (("piha", yard), ("parkki", lot)):
        d = min(min(seg_closest(q, p0, p1)[0] for p0, p1 in zip(poly, poly[1:] + poly[:1])) for q in gh)
        hit = [b["id"] for b in tie["buildings"] if any(in_poly(q, poly) for q in b["pts"]) or any(in_poly(q, b["pts"]) for q in poly)]
        print("Zabukin %s: Gasthausin kulmat %.1f m reunasta, päällä rakennukset %s" % (nm, d, hit))
    print("matkakeskus: OSM-pohja %d kulmaa, pohjoissiipi %.1f m, malli %.0f x %.1f m c %s julkisivu %s; Zabuki %s" % (
        len(pts), L, MK_LEN, depth, mk["c"], mk["face"], [round(v, 1) for v in zc]))
    return body, front, yard, lot


def gasthaus_yard(tie):
    """Gasthausin piha (asfaltti, tie.json parkings) julkisivun eteen ja pihatie (sora, side_roads service) pihan
    etureunan keskeltä lähimpään Vaalantien kohtaan. Palauttaa raivattavat monikulmiot (talon ympärys, piha, pihatie)."""
    gh = next(b for b in tie["buildings"] if b["id"] == VL_GASTHAUS)
    c, u, L, D = obb(gh["pts"])
    f = tie["keskusta"]["gasthaus_face"]
    v = (f[0], f[1])
    if abs(u[0] * v[0] + u[1] * v[1]) > 0.5:  # julkisivu on pitkä sivu: u pitkin julkisivua
        u, L, D = (-u[1], u[0]), D, L
    yard = rect(c, u, v, -L / 2.0 - 3.0, L / 2.0 + 3.0, D / 2.0 - 0.5, D / 2.0 + GH_YARD)
    tie["parkings"].append(yard)
    p0 = (c[0] + v[0] * (D / 2.0 + GH_YARD - 1.0), c[1] + v[1] * (D / 2.0 + GH_YARD - 1.0))
    vt = [r for r in tie["side_roads"] if r.get("name") == "Vaalantie" and r["kind"] == "road"]
    d, q = min((seg_closest(p0, a, b) for r in vt for a, b in zip(r["pts"], r["pts"][1:])), key=lambda t: t[0])
    tie["side_roads"].append({"kind": "road", "hw": "service", "name": "", "surface": "unpaved",
                              "pts": [[round(p0[0], 2), round(p0[1], 2)], [round(q[0], 2), round(q[1], 2)]]})
    dn = ((q[0] - p0[0]) / d, (q[1] - p0[1]) / d)
    drive = [[p0[0] - dn[1] * 5.0, p0[1] + dn[0] * 5.0], [q[0] - dn[1] * 5.0, q[1] + dn[0] * 5.0],
             [q[0] + dn[1] * 5.0, q[1] - dn[0] * 5.0], [p0[0] + dn[1] * 5.0, p0[1] - dn[0] * 5.0]]
    house = rect(c, u, v, -L / 2.0 - GH_CLEAR, L / 2.0 + GH_CLEAR, -D / 2.0 - GH_CLEAR, D / 2.0 + GH_CLEAR)
    hit = [b["id"] for b in tie["buildings"] if b["id"] != VL_GASTHAUS and
           (any(in_poly(q2, yard) or in_poly(q2, drive) for q2 in b["pts"]))]
    print("Gasthaus: %.0f x %.0f m, piha %.0f m, pihatie %.1f m Vaalantielle %s, pihan ja tien alla rakennuksia %s" % (
        L, D, GH_YARD, d, [round(x, 1) for x in q], hit))
    return [house, grow(yard, 3.0), drive]


def clear_trees(polys, label):
    """Puut pois monikulmioista (puut.bin, sama muoto kuin puut_teilta.py)."""
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "kartta"))
    import puut_teilta as PT
    PT.filter_file(PUUT, [], label, polys)


def keskusta_lisat(tie):
    """Matkakeskus, Zabuki ja Gasthausin piha (ajetaan main():n lopuksi tai erikseen --lisat valmiiseen dataan)."""
    body, front, yard, lot = matkakeskus(tie)
    gh = gasthaus_yard(tie)
    # Polut pois rungon, julkisivun edustan (torni, kukkapenkki ja autot 9 m:iin) ja Zabukin pihan alta.
    f = tie["keskusta"]["matkakeskus"]
    ax, n = (-f["face"][1], f["face"][0]), f["face"]
    strip = rect(f["c"], ax, n, -MK_LEN / 2.0, MK_LEN / 2.0, f["depth"] / 2.0, f["depth"] / 2.0 + 9.0)
    cut = cut_paths(tie, [grow(body, 1.5), strip, yard, lot])
    print("polkuja pois matkakeskuksen ja Zabukin pihan alta %d pistettä" % cut)
    return [grow(body, 2.0), front, grow(yard, 2.0), grow(lot, 2.0)] + gh


def lisat():
    """Valmiiseen 1:1-dataan (bake + main jo ajettu): matkakeskus, Zabuki ja Gasthausin piha, puut pois."""
    tie = json.load(open(TIE))
    if tie["keskusta"].get("matkakeskus"):
        sys.exit("tie.json:ssa on jo matkakeskus; aja vaala_bake.py --yksi uudelleen")
    polys = keskusta_lisat(tie)
    with open(TIE, "w") as f:
        json.dump(tie, f, ensure_ascii=False, separators=(",", ":"))
    clear_trees(polys, "matkakeskus ja Gasthaus")


if __name__ == "__main__":
    if "--lisat" in sys.argv:
        lisat()
    else:
        main()
