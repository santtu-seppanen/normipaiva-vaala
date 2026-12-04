"""Hoikankankaan varuskunta (Kainuun prikaati, Prikaatintie 97) Kajaanin kartan kehyksessä 1:1 (assets/kajaani/varuskunta.json).

Varuskunta on 1,2–3 km Kajaanin kartan (kajaani.py) eteläreunan ulkopuolella. Se on erillinen retkikartta
(scripts/retki_varuskunta.gd, bussilla Kajaanin kadulta), mutta samassa koordinaatistossa kuin Kajaani: origo Kajaanin
rautatieasema, x itään, z etelään, metreinä (kajaani.local). Näin Prikaatintie ja portti ovat oikeissa paikoissaan, ja
kartat voi myöhemmin yhdistää.

Lähteet (ks. LUEMINUT.md):
- OSM-ote https://api.openstreetmap.org/api/0.6/map?bbox=27.690,64.184,27.735,64.207 (--osm); alue way 26309074
  (landuse=military, Kainuun prikaati).
- MML:n korkeusmalli 2 m, lehti Q5214D (E 530000–536000, N 7116000–7122000) (--lehdet).

90-luvun tila: start_date > 1999 ja DROP pois (Kasarmi 5 valmistui 1998, mutta peli on 90-luvun alkupuolella: pois).

Tuotos varuskunta.json: rect [x0, z0, x1, z1], grid [x0, z0, cell, nx, nz] ja h (maanpinta, 0,1 m), roads, buildings,
areas (pitch, pedestrian, kasarmikentät, grass, forest, water), fences, gates.
Ajo: venv/bin/python tools/kartta/varuskunta.py --lehdet <kansio> --osm <hoikka.osm>
"""
import argparse
import json
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kajaani as K  # noqa: E402

OUT = os.path.join(K.ROOT, "assets", "kajaani", "varuskunta.json")
RECT = (-1720.0, 1830.0, -760.0, 2870.0)  # x0, z0, x1, z1 (Kajaanin kehys)
CELL = 4.0
DROP = {149916016: "Kasarmi 5, valmistui 1998 (Puurunen 2017): pelin 90-luvulla vielä rakentamatta"}
# Ei Kajaanin WMS:n ilmakuvassa 1987 (kajaani.asiointi.fi/TeklaOGCWeb/WMS.ashx, taso "Ilmakuva 1987", EPSG:3067; rakennuksen kohdalla metsää):
# varastohallit (2 x 4 riviä Prikaatintien eteläpuolella), luoteiskulman talot ja pienet talot metsässä. Rakennusaika 1988–2000-luku tuntematon;
# nykyilmeestä (ilmakuva 2021) ne ovat 2000-luvun näköisiä, joten pelin 90-luvulta pudotetaan.
DROP.update({i: "ei 1987 ilmakuvassa (metsää), 2000-luvun näköinen" for i in [150785220, 150785240, 150785244, 150785255, 150785258, 150785271, 150785280, 150785284, 647282477, 647282480, 825121208, 825121209, 1064688868, 1422189924, 1544521782]})


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--lehdet", required=True)
    ap.add_argument("--osm", required=True)
    a = ap.parse_args()
    d = K.Data()
    d.read(a.osm)
    x0, z0, x1, z1 = RECT
    nx = int((x1 - x0) / CELL) + 1
    nz = int((z1 - z0) / CELL) + 1
    dem = K.Dem(a.lehdet, ["Q5214D"])
    h = np.zeros((nz, nx), dtype=np.float32)
    for j in range(nz):
        for i in range(nx):
            h[j, i] = dem.local(x0 + i * CELL, z0 + j * CELL)
    bad = np.isnan(h)
    if bad.any():
        h[bad] = np.nanmean(h)
    base = float(np.floor(h.min()))
    h -= base  # pelin y = korkeus - base (taso_n2000 tallessa)

    def inside(p, m=0.0):
        return any(x0 - m <= q[0] <= x1 + m and z0 - m <= q[1] <= z1 + m for q in p)

    roads, buildings, areas, fences, dropped = [], [], [], [], []
    for w in d.way.values():
        t = w["tag"]
        p = d.pts(w["nd"])
        if len(p) < 2 or not inside(p, 30):
            continue
        closed = w["nd"][0] == w["nd"][-1]
        hw = t.get("highway")
        if "building" in t and closed and len(p) >= 4:
            wid = int(w["id"])
            y = K.year(t.get("start_date", ""))
            reason = DROP.get(wid) or ("start_date %d" % y if y and y > 1999 else None)
            if reason:
                dropped.append([wid, t.get("name", ""), reason, K.pl(p[:-1])])  # pohja mukana: puut (laser) eivät kasva pudotetun talon katolle
                continue
            try:
                lv = float(t.get("building:levels", "0") or 0)
            except ValueError:
                lv = 0
            buildings.append({"id": wid, "type": t["building"], "name": t.get("name", ""), "levels": lv, "pts": K.pl(p[:-1])})
            continue
        if hw in K.ROAD_W and K.ROAD_W[hw] > 0 and t.get("area") != "yes" and not (closed and t.get("military")):
            roads.append({"id": int(w["id"]), "type": hw, "name": t.get("name", ""), "w": K.ROAD_W[hw],
                          "foot": 1 if hw in ("footway", "cycleway", "path", "steps", "pedestrian", "track") else 0, "pts": K.pl(p)})
            continue
        kind = None
        if t.get("leisure") == "pitch":
            kind = "pitch"
        elif closed and t.get("military") == "yes" and hw in ("pedestrian", "service"):
            kind = "square"  # Lippukenttä ja kasarmikentät (asfaltti)
        elif t.get("landuse") == "grass":
            kind = "grass"
        elif t.get("landuse") == "forest" or t.get("natural") == "wood":
            kind = "forest"
        elif t.get("natural") == "water":
            kind = "water"
        elif t.get("amenity") == "parking":
            kind = "parking"
        if kind and closed and len(p) >= 4:
            areas.append({"id": int(w["id"]), "kind": kind, "name": t.get("name", ""), "pts": K.pl(p[:-1])})
        if t.get("barrier") in ("fence", "wall"):
            fences.append({"type": t["barrier"], "pts": K.pl(p)})
    gates = []
    for nid, t in d.node_tag.items():
        q = d.node.get(nid)
        if q and x0 <= q[0] <= x1 and z0 <= q[1] <= z1 and t.get("barrier") in ("gate", "lift_gate"):
            gates.append({"id": int(nid), "name": t.get("name", t.get("ref", "")), "p": [K.r1(q[0]), K.r1(q[1])]})
    out = {
        "source": "OpenStreetMap (ODbL) ja MML korkeusmalli 2 m (CC BY 4.0, lehti Q5214D). Kajaanin kartan kehys "
                  "(origo Kajaanin rautatieasema), x itaan, z etelaan. Tehty: tools/kartta/varuskunta.py.",
        "rect": list(RECT), "grid": [x0, z0, CELL, nx, nz], "base_n2000": base,
        "h": [round(float(v), 1) for v in h.flatten()],
        "roads": roads, "buildings": buildings, "areas": areas, "fences": fences, "gates": gates, "dropped": dropped,
    }
    # Uusinta-ajo: laserista tehdyt puut ja talojen laserkentät säilyvät (ne tekee varuskunta_puut.py ja
    # varuskunta_laser.py); korkeudet ovat base_n2000:n suhteen, joten ne kelpaavat vain, jos pohja ei muuttunut.
    if os.path.exists(OUT):
        with open(OUT, encoding="utf-8") as fh:
            old = json.load(fh)
        if old.get("base_n2000") == base:
            by_id = {b.get("id"): b for b in old.get("buildings", [])}
            kept = 0
            for b in buildings:
                ob = by_id.get(b.get("id"))
                if ob and "ez" in ob:
                    for key in ("ez", "rz", "lroof", "lridge", "ln"):
                        if key in ob:
                            b[key] = ob[key]
                    kept += 1
            if "trees" in old:
                out["trees"] = old["trees"]
            out["source"] = old.get("source", out["source"])
            print("säilytetty: laserkorkeus %d talolle, puita %d" % (kept, len(out.get("trees", []))))
        else:
            print("VAROITUS: pohjataso muuttui (%s -> %s): puut ja laserkorkeudet pudotettu, aja varuskunta_laser.py ja "
                  "varuskunta_puut.py uudelleen" % (old.get("base_n2000"), base))
    with open(OUT, "w", encoding="utf-8", newline="") as fh:
        json.dump(out, fh, ensure_ascii=False, separators=(",", ":"))
    print("kohteet", {k: len(v) for k, v in out.items() if isinstance(v, list) and k != "h"})
    print("korkeus %.1f..%.1f m (N2000 %.0f +)" % (float(h.min()), float(h.max()), base))
    print("kirjoitettu", OUT)


if __name__ == "__main__":
    main()
