#!/usr/bin/env python3
"""Vaalan keskusta oikean kartan mukaan (assets/vaala/tie.json, maasto.bin, puut.bin).

Ajo kerran: venv/bin/python tools/vaala_keskusta_oikea.py   (viimeinen vaihe vaala_kadut.py:n jälkeen)
Kuiva-ajo (ei kirjoita mitään, tulostaa luvut ja kuvan): venv/bin/python tools/vaala_keskusta_oikea.py --kuiva <kuva.png>
tie.json:iin merkitään "keskusta_oikea": [...], ja uusi ajo kieltäytyy. Uusi lähtötilanne: git checkout assets/vaala.

Vaalan keskusta on pelissä jo 1:1 (town_off), mutta peli piirsi vain reitin ympärille 150 m:n käytävän: suurin osa oikeista
kaduista ja taloista puuttui. Oikea alue on keskustan portin (s_t) itäpuoli (matka portilta akselin U suunnassa vähintään
ALONG_MIN) enintään RMAX m:n päässä Siitarista; portin länsipuolella maasto on joen ylityksen tiivistystä (vaala_bake.py
TOWN_K, EAST_K), jossa oikeaa asemointia ei ole. Tämä työkalu tuo alueelle OSM:n (reitti.json) tiet ja rakennukset:
- tiet: puuttuvat pätkät (yli EXIST m olemassa olevista teistä) ovat kapeita asfalttikatuja (street 1), maanteet leveitä
  asfalttia ja päällystämättömät sorateitä; _kadut-merkintä tekee niistä ydinreittiä (talot säilyvät, pelaaja pääsee kulkemaan),
- rakennukset: puuttuvat OSM-rakennukset (ei päällekkäin olemassa olevien, teiden tai veden kanssa),
- Seurantalo (OSM 571067397, Niskantie 2) on Vaalan Karhun urheilutalo: oikeaan paikkaan ja oikealla pohjalla.
Maasto tasataan ja puut raivataan teiden ja talojen kohdalta (kuten vaala_kadut.py).
"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vaala_lava as VL  # noqa: E402
import vaala_sahanranta as VS  # noqa: E402

G = (667.58, -787.96)        # keskustan portti pelissä (s_t:n tienäyte)
U = (0.84509, -0.53462)      # tien suunta portilla (kaistan akseli)
ALONG_MIN = 25.0             # alue alkaa näin kaukana portista itään
RMAX = 640.0                 # alue enintään näin kaukana Siitarista
JOIN = 12.0                  # pätkän pää tai verkon haaran pää näin lähellä toista: lyhyt liittymäpätkä
CONNECT = 90.0               # irrallinen suuri tieosa liitetään näin läheiseen tiehen suoralla pätkällä
SNAP = 32.0                  # uuden pätkän pää venytetään näin läheiseen olemassa olevaan tiehen (liittymä)
EXIST = 9.0                  # olemassa olevan tien lähellä oleva pätkä on jo tehty
MIN_RUN = 18.0               # lyhyempi uusi pätkä jätetään pois
STREET_HW = 2.75             # vaala.gd STREET_HALF
ROAD_HW = 4.0                # vaala.gd ROAD_HALF
GRAVEL_HW = 2.6              # vaala.gd GRAVEL_HALF
CLEAR = 1.6                  # tien reunasta talon seinään vähintään
DROP_IDS = (472392144,)      # vaala_bake.py DROP_BUILDING_IDS: koulukeskus (256 m pitkä 33 kulman möhkäle) on tarkoituksella pois
URHEILUTALO_ID = 571067397   # OSM: Seurantalo, Niskantie 2 (kunnan sivu: Vaalan urheilutalo, Niskantie 2 / Kolehmaisentie 12)
SKIP_HW = ("service", "footway", "cycleway", "path", "steps", "pedestrian", "platform", "construction", "proposed", "bridleway", "track")
SHED_TYPES = ("shed", "garage", "garages", "carport", "roof", "cabin", "hut", "greenhouse", "service", "barn", "farm_auxiliary",
              "outbuilding", "kiosk", "sauna", "toilets", "static_caravan")
BIG_TYPES = ("commercial", "retail", "industrial", "school", "hospital", "church", "public", "civic", "supermarket",
             "apartments", "hotel", "library", "kindergarten", "warehouse", "sports_hall", "train_station", "office")


def area(pts):
    return abs(sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(pts, pts[1:] + pts[:1]))) / 2.0


def centre(pts):
    return (sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts))


def along(p):
    return (p[0] - G[0]) * U[0] + (p[1] - G[1]) * U[1]


def in_area(p, siitari):
    return along(p) >= ALONG_MIN and math.dist(p, siitari) <= RMAX


def road_style(f):
    hw = f.get("highway") or ""
    surf = f.get("surface") or ""
    if hw in ("secondary", "tertiary", "primary", "trunk"):
        return "asphalt", ROAD_HW, {}
    if hw in ("residential", "living_street") or (hw in ("unclassified", "service") and surf in ("asphalt", "paved", "")):
        return "asphalt", STREET_HW, {"street": 1}
    return "unpaved", GRAVEL_HW, {}


def building_rec(f, off):
    pts = [(q[0] + off[0], q[1] + off[1]) for q in f["pts"]]
    if pts[0] == pts[-1]:
        pts = pts[:-1]
    typ = f.get("building") or "yes"
    a = area(pts)
    lv = 1
    try:
        lv = max(1, int(float(f.get("building_levels") or 1)))
    except ValueError:
        pass
    if typ in SHED_TYPES or a < 24.0:
        kind, h = "shed", 3.0
    elif typ in BIG_TYPES or a >= 420.0 or lv >= 3:
        kind, h = "big", lv * 3.3 + 1.6
    else:
        kind, h = "house", 4.6 if lv == 1 else 6.7
    rec = {"id": f["id"], "type": typ, "kind": kind, "levels": lv, "h": round(h, 1), "name": f.get("name") or "",
           "addr": ("%s %s" % (f.get("addr_street"), f.get("addr_housenumber"))) if f.get("addr_street") and f.get("addr_housenumber") else "",
           "pts": [[round(x, 2), round(z, 2)] for x, z in pts], "_oikea": 1}
    return rec


def existing_road_lines(tie):
    lines = [VL.resample([(p[0], p[2]) for p in tie["road"]], 4.0)]
    for r in tie["side_roads"]:
        if r["kind"] == "road" and len(r["pts"]) > 1:
            lines.append(VL.resample([tuple(q[:2]) for q in r["pts"]], 4.0))
    for it in tie["keskusta"]["side_roads"]:
        lines.append(VL.resample([tuple(q[:2]) for q in it[1]], 4.0))
    return lines


def runs_of(pts, keep):
    """Pätkät, joiden pisteet täyttävät ehdon keep."""
    out, cur = [], []
    for p in pts:
        if keep(p):
            cur.append(p)
        else:
            if len(cur) > 1:
                out.append(cur)
            cur = []
    if len(cur) > 1:
        out.append(cur)
    return out


def run_len(r):
    return sum(math.dist(a, b) for a, b in zip(r, r[1:]))


def obb(pts):
    """Pienin ympäröivä suorakulmio: (keskipiste, u, v, leveys u:n suunnassa, leveys v:n suunnassa)."""
    best = None
    for deg in range(0, 90):
        a = math.radians(deg)
        c, s = math.cos(a), math.sin(a)
        us = [p[0] * c + p[1] * s for p in pts]
        vs = [-p[0] * s + p[1] * c for p in pts]
        ar = (max(us) - min(us)) * (max(vs) - min(vs))
        if best is None or ar < best[0]:
            best = (ar, a, max(us) - min(us), max(vs) - min(vs), (max(us) + min(us)) / 2, (max(vs) + min(vs)) / 2)
    _, a, wu, wv, cu, cv = best
    c, s = math.cos(a), math.sin(a)
    return (cu * c - cv * s, cu * s + cv * c), (c, s), (-s, c), wu, wv


def rect_poly(c, f, a, half_f, half_a):
    """Suorakulmio: keskipiste c, f = pituussuunta (yksikkö), a = sivusuunta."""
    return [(c[0] + f[0] * sf + a[0] * sa, c[1] + f[1] * sf + a[1] * sa)
            for sf, sa in ((-half_f, -half_a), (half_f, -half_a), (half_f, half_a), (-half_f, half_a))]


def urheilutalo(tie, ex_pts, terr, lanes):
    """Vaalan urheilutalo omaksi rakennukseksi (tie.json "urheilutalo", vaala.gd _build_urheilutalo): julkisivu kohti
    lähintä tietä, pihatie, parkki edessä ja tasattu tontti. OSM:n yleisrakennus poistuu."""
    b = next(x for x in tie["buildings"] if x["id"] == URHEILUTALO_ID)
    c, u, v, wu, wv = obb([tuple(q) for q in b["pts"]])
    cand = [u, (-u[0], -u[1]), v, (-v[0], -v[1])]
    road = [q for q in ex_pts + [q for ln in lanes for q in ln] if 25.0 < math.dist(q, c) < 200.0]
    q0 = min(road, key=lambda q: math.dist(q, c))
    to = ((q0[0] - c[0]) / math.dist(q0, c), (q0[1] - c[1]) / math.dist(q0, c))
    f = max(cand, key=lambda d: d[0] * to[0] + d[1] * to[1])
    a = (-f[1], f[0])
    D = wu if abs(f[0] * u[0] + f[1] * u[1]) > 0.5 else wv   # syvyys f:n suunnassa
    W = wv if D == wu else wu                                 # julkisivun leveys
    front = (c[0] + f[0] * D / 2.0, c[1] + f[1] * D / 2.0)
    park_c = (front[0] + f[0] * 9.0, front[1] + f[1] * 9.0)
    park = rect_poly(park_c, f, a, 7.0, W / 2.0 + 4.0)
    gate = (front[0] + f[0] * 16.0, front[1] + f[1] * 16.0)
    drive = [(round(x, 2), round(z, 2)) for x, z in (gate, ((gate[0] + q0[0]) / 2.0, (gate[1] + q0[1]) / 2.0), q0)]
    print("urheilutalo: keskipiste %.1f %.1f, julkisivu %.2f %.2f, leveys %.1f syvyys %.1f, pihatie %.0f m" % (
        c[0], c[1], f[0], f[1], W, D, run_len(drive)))
    tie["buildings"] = [x for x in tie["buildings"] if x["id"] != URHEILUTALO_ID]
    tie["urheilutalo"] = {"c": [round(c[0], 2), round(c[1], 2)], "face": [round(f[0], 4), round(f[1], 4)], "len": round(W, 1),
                          "depth": round(D, 1), "park_depth": 14.0, "id": URHEILUTALO_ID}
    tie["parkings"].append([[round(x, 2), round(z, 2)] for x, z in park])
    lot = rect_poly(c, f, a, D / 2.0 + 1.0, W / 2.0 + 1.0)
    terr.flatten([lot, park], blend=9.0)
    return drive, [(c, math.hypot(D, W) / 2.0 + 3.0), (park_c, 14.0)]


def custom_polys(tie):
    """Pelin omat rakennukset (keskusta-sanakirja: c, face, len, depth) suorakulmioina: tiet eivät kulje niiden läpi."""
    out = []
    k = tie["keskusta"]
    for key, dims in (("kirkko", None), ("kunnantalo", None), ("matkakeskus", None), ("apteekki", None), ("zabuki", (9.0, 9.0))):
        d = k.get(key)
        if not d or "c" not in d:
            continue
        ln, dp = (d["len"], d["depth"]) if dims is None else dims
        f = (d["face"][0], d["face"][1])
        a = (-f[1], f[0])
        out.append(rect_poly((d["c"][0], d["c"][1]), f, a, dp / 2.0 + 1.0, ln / 2.0 + 1.0))
    if k.get("asema") and k["asema"].get("pts"):
        out.append([tuple(q) for q in k["asema"]["pts"]])
    return out


def build(tie, reitti, terr):
    off = tie["town_off"]
    siitari = (reitti["siitari"][0] + off[0], reitti["siitari"][1] + off[1])
    ex_lines = existing_road_lines(tie)
    ex_pts = [q for ln in ex_lines for q in ln]
    bld = {b["id"]: b for b in tie["buildings"]}
    bpolys = [[tuple(q) for q in b["pts"]] for b in tie["buildings"]] + custom_polys(tie)
    wl = tie["water_level"]

    # --- Urheilutalo (Seurantalo) oikeaan paikkaan ---
    real = {f["id"]: f for f in reitti["features"] if f["kind"] == "building"}
    moved = None
    if URHEILUTALO_ID in real and URHEILUTALO_ID in bld:
        rec = building_rec(real[URHEILUTALO_ID], off)
        b = bld[URHEILUTALO_ID]
        moved = (math.dist(centre([tuple(q) for q in b["pts"]]), centre([tuple(q) for q in rec["pts"]])), b["pts"][:1], rec["pts"][:1])
        b.update({"pts": rec["pts"], "name": "Vaalan urheilutalo", "addr": "Niskantie 2", "levels": 2, "h": 9.0, "kind": "big",
                  "_urheilutalo": 1})
        bpolys = [[tuple(q) for q in x["pts"]] for x in tie["buildings"]] + custom_polys(tie)

    # --- Tiet ---
    new_roads = []
    for f in reitti["features"]:
        if f["kind"] != "road" or f.get("highway") in SKIP_HW or not f.get("highway"):
            continue
        pts = VL.resample([(q[0] + off[0], q[1] + off[1]) for q in f["pts"]], 4.0)
        runs = runs_of(pts, lambda p: in_area(p, siitari) and min(math.dist(p, q) for q in ex_pts) > EXIST)
        style = road_style(f)
        for r in runs:
            if run_len(r) < MIN_RUN:
                continue
            new_roads.append((f, style, r))
    # Liittymät: pätkän pää, joka jäi EXIST-marginaalin vuoksi irti olemassa olevasta tiestä, venytetään sen kiinni
    def snapped(r):
        r = list(r)
        for end in (0, -1):
            e = r[end]
            q = min(ex_pts, key=lambda c: math.dist(c, e))
            d = math.dist(q, e)
            if 1.0 < d <= SNAP:
                if end == 0:
                    r.insert(0, q)
                else:
                    r.append(q)
        return r
    new_roads = [(f, st, snapped(r)) for f, st, r in new_roads]
    # Päällekkäiset uudet tiet (OSM:ssä rinnakkaisia ajoratoja): lyhyempi pois, jos 6 m sisällä toisesta
    new_roads.sort(key=lambda t: -run_len(t[2]))
    kept = []
    for f, style, r in new_roads:
        others = [q for _, _, rr in kept for q in rr]
        if others and sum(1 for p in r if min(math.dist(p, q) for q in others) < 6.0) > 0.6 * len(r):
            continue
        kept.append((f, style, r))
    new_roads = kept

    # Talot tien päällä: tie katkeaa (ei poisteta taloja)
    cut = []
    for f, (surf, hw, extra), r in new_roads:
        def free(p, hw=hw):
            return all(VS.poly_dist(p, bp) >= hw + CLEAR for bp in bpolys if abs(bp[0][0] - p[0]) < 120 and abs(bp[0][1] - p[1]) < 120)
        for x in runs_of(r, free):
            if run_len(x) >= MIN_RUN:
                cut.append((f, (surf, hw, extra), x))
    new_roads = cut

    # Vain yhteydessä olevat: pätkän pitää koskettaa (alle 3 m) olemassa olevaa tietä tai jo hyväksyttyä pätkää
    conn, rest = [], list(new_roads)
    base = set((round(q[0]), round(q[1])) for q in ex_pts)
    pool = list(ex_pts)
    ends = [ln[0] for ln in existing_road_lines(tie)] + [ln[-1] for ln in existing_road_lines(tie)]
    def absorb():
      changed = True
      while changed:
        changed = False
        for item in list(rest):
            r = item[2]
            touch = False
            for e in (r[0], r[-1]):
                if any(abs(q[0] - e[0]) < 3.5 and abs(q[1] - e[1]) < 3.5 and math.dist(q, e) < 3.5 for q in pool):
                    touch = True
                    break
            if not touch:
                # keskeltä risteävä pätkä (ei vain päästä)
                step = max(1, len(r) // 25)
                touch = any(math.dist(q, e) < 7.5 for e in r[::step] for q in pool if abs(q[0] - e[0]) < 7.5)
            if not touch:
                # Liittymä: pätkän pää lähellä (alle JOIN m) verkkoa, tai verkon haaran pää lähellä pätkää (rakennuksen
                # raivaus katkaisi liittymän): lyhyt liittymäpätkä väliin.
                for e in (r[0], r[-1]):
                    q = min(pool, key=lambda c: math.dist(c, e))
                    if math.dist(q, e) <= JOIN:
                        conn.append((item[0], item[1], [e, q]))
                        touch = True
                        break
            if not touch:
                for e in ends:
                    q = min(r, key=lambda c: math.dist(c, e))
                    if math.dist(q, e) <= JOIN:
                        conn.append((item[0], item[1], [e, q]))
                        touch = True
                        break
            if touch:
                conn.append(item)
                rest.remove(item)
                pool.extend(r)
                ends.extend([r[0], r[-1]])
                changed = True
    for _outer in range(4):
        absorb()
        # Suuret irralliset osat (esim. Niskantie, jonka yhteys katkesi kirkon kohdalla) liitetään lähimpään tiehen suoralla
        # liittymäpätkällä, jos väli (enintään CONNECT m) on vapaa taloista.
        for _round in range(6):
            best = None
            for item in rest:
                f, (surf, hw, extra), r = item
                if run_len(r) < 120.0:
                    continue
                for e in (r[0], r[-1]):
                    q = min(pool, key=lambda c: math.dist(c, e))
                    d = math.dist(q, e)
                    if 3.5 < d <= CONNECT and (best is None or d < best[0]):
                        seg = [(e[0] + (q[0] - e[0]) * k / 12.0, e[1] + (q[1] - e[1]) * k / 12.0) for k in range(13)]
                        if all(VS.poly_dist(x, bp) >= hw + CLEAR for x in seg for bp in bpolys if abs(bp[0][0] - x[0]) < 150 and abs(bp[0][1] - x[1]) < 150):
                            best = (d, item, seg)
            if best is None:
                break
            d, item, seg = best
            f, st, r = item
            print("liittymä %s %.0f m" % (f.get("name") or "nimetön", d))
            conn.append((f, st, seg))
            pool += seg
            for _ in range(3):
                for it2 in list(rest):
                    touch = any(math.dist(q, e) < 3.5 for e in (it2[2][0], it2[2][-1]) for q in pool)
                    if touch:
                        conn.append(it2)
                        rest.remove(it2)
                        pool += it2[2]
    absorb()
    for f, _, r in rest:
        for e in (r[0], r[-1]):
            q = min(pool, key=lambda c: math.dist(c, e))
            print("  irrallinen %s %.0f m, pää (%.0f, %.0f), lähin tie %.0f m" % (f.get("name") or "nimetön", run_len(r), e[0], e[1], math.dist(q, e)))
    skipped_roads = sorted(set((f.get("name") or "nimetön") for f, _, _ in rest))
    print("irralliset tiet pois %d pätkää: %s" % (len(rest), ", ".join(skipped_roads)))
    new_roads = conn
    final_roads = list(new_roads)
    lanes = [r for _, _, r in new_roads]


    # --- Talot ---
    road_all = ex_pts + [q for ln in lanes for q in ln]
    new_b = []
    skipped = {"päällekkäin": 0, "tiellä": 0, "vedessä": 0, "alueen ulkona": 0}
    for fid, f in real.items():
        if fid in bld or fid in DROP_IDS or f.get("name") == "S-market":
            continue
        rec = building_rec(f, off)
        pts = [tuple(q) for q in rec["pts"]]
        c = centre(pts)
        if not in_area(c, siitari):
            skipped["alueen ulkona"] += 1
            continue
        if any(VS.polys_dist(pts, bp) < 1.0 for bp in bpolys if abs(bp[0][0] - c[0]) < 150 and abs(bp[0][1] - c[1]) < 150):
            skipped["päällekkäin"] += 1
            continue
        if any(VS.poly_dist(q, pts) < STREET_HW + CLEAR for q in road_all if abs(q[0] - c[0]) < 90 and abs(q[1] - c[1]) < 90):
            skipped["tiellä"] += 1
            continue
        if terr.code(c) == VS.WATER:
            skipped["vedessä"] += 1
            continue
        new_b.append(rec)
    return final_roads, new_b, skipped, moved, lanes, siitari


def plot(tie, path, roads, new_b, siitari):
    from PIL import Image, ImageDraw
    x0, x1, z0, z1, S = siitari[0] - 700, siitari[0] + 700, siitari[1] - 700, siitari[1] + 700, 1.0
    im = Image.new("RGB", (int((x1 - x0) * S), int((z1 - z0) * S)), (240, 236, 220))
    g = ImageDraw.Draw(im)
    P = lambda p: ((p[0] - x0) * S, (p[1] - z0) * S)
    for b in tie["buildings"]:
        g.polygon([P(q) for q in b["pts"]], fill=(170, 150, 150))
    for b in new_b:
        g.polygon([P(q) for q in b["pts"]], fill=(60, 110, 200))
    for r in tie["side_roads"]:
        if r["kind"] != "rail":
            g.line([P(q[:2]) for q in r["pts"]], fill=(150, 150, 150), width=4)
    for it in tie["keskusta"]["side_roads"]:
        g.line([P(q[:2]) for q in it[1]], fill=(150, 150, 150), width=4)
    g.line([P((p[0], p[2])) for p in tie["road"]], fill=(150, 150, 150), width=5)
    for f, (surf, hw, extra), r in roads:
        g.line([P(q) for q in r], fill=(220, 60, 60) if surf == "asphalt" else (200, 150, 40), width=max(2, int(hw)))
    im.save(path)


def main():
    dry = "--kuiva" in sys.argv
    tie = VS.load_tie()
    if tie.get("keskusta_oikea") and not dry:
        sys.exit("keskusta_oikea on jo tehty; uusi lähtötilanne: git checkout assets/vaala")
    reitti = json.load(open(os.path.join(VS.ROOT, "assets", "vaala", "reitti.json")))
    terr = VS.Terrain()
    roads, new_b, skipped, moved, lanes, siitari = build(tie, reitti, terr)
    km = sum(run_len(r) for _, _, r in roads) / 1000.0
    print("uusia teitä %d pätkää, %.1f km (asfalttia %.1f km)" % (
        len(roads), km, sum(run_len(r) for _, (s, _, _), r in roads if s == "asphalt") / 1000.0))
    names = {}
    for f, _, r in roads:
        names[f.get("name") or "nimetön"] = names.get(f.get("name") or "nimetön", 0) + run_len(r)
    print("nimet:", ", ".join("%s %.0f" % kv for kv in sorted(names.items(), key=lambda kv: -kv[1])[:40]))
    print("uusia taloja %d, väliin jäi %s" % (len(new_b), skipped))
    print("urheilutalo siirtyi %s" % (moved,))
    if dry:
        plot(tie, sys.argv[sys.argv.index("--kuiva") + 1], roads, new_b, siitari)
        return
    wl = tie["water_level"]
    drive, clear = urheilutalo(tie, [q for ln in existing_road_lines(tie) for q in ln], terr, lanes)
    roads.append(({"highway": "residential", "name": "Urheilutalon pihatie"}, ("asphalt", STREET_HW, {"street": 1}), drive))
    lanes.append(drive)
    trees = VS.Trees()
    for f, (surf, hw, extra), r in roads:
        rec = {"kind": "road", "hw": f.get("highway"), "name": f.get("name") or "", "surface": surf, "_kadut": 1, "_oikea": 1,
               "pts": [[round(x, 2), round(z, 2)] for x, z in r]}
        rec.update(extra)
        tie["side_roads"].append(rec)
        terr.lane(r, wl)
    for b in new_b:
        tie["buildings"].append(b)
    near = trees.near_any([q for ln in lanes for q in VL.resample(ln, 2.0)], 5.0)
    print("puita pois teiltä %d" % int(near.sum()))
    trees.remove(near)
    fp = list(clear)
    for b in new_b:
        pts = [tuple(q) for q in b["pts"]]
        c = centre(pts)
        rad = max(math.dist(c, p) for p in pts) + 2.5
        fp.append((c, rad))
    import numpy as np
    mask = np.zeros(len(trees.t0), bool)
    for c, rad in fp:
        mask |= ((trees.t0[:, 0] - c[0]) ** 2 + (trees.t0[:, 2] - c[1]) ** 2) < rad * rad
    print("puita pois taloilta %d" % int(mask.sum()))
    trees.remove(mask)
    trees.reground(terr)
    tie["keskusta_oikea"] = [list(G), list(U), ALONG_MIN, RMAX]
    VS.save_tie(tie)
    terr.save()
    trees.save()


if __name__ == "__main__":
    main()
