#!/usr/bin/env python3
"""Kiertotie Vaalan kartalle 1:1 (assets/vaala/yksi/tie.json) ja puut sen päältä (puut.bin, puut_teilta.py).

Reitin OSM-ote (assets/vaala/reitti.json, tools/vaala_reitti.py) on käytävä reitin ympäriltä, eikä siinä ole
Kiertotietä (OSM way 178199671, asfaltti, 30 km/h). Kadun omakotitalot (MML) ovat datassa, mutta ilman katua ne
karsittiin kaukana reitistä (vaala.gd _cull_buildings). Katu kulkee Niskantieltä (pohjoispää) Järvikyläntielle
(kaakkoispää); pisteet ovat alla lat/lon-vakioina (OSM 2026), 6 m välein kuten vaala_bake.py:n sivutiet. Merkintä
"_kadut" tekee siitä ydinreittiä (talot säilyvät) ja kadun alkuun tulee nimikyltti (vaala.gd).

Ajo: venv/bin/python tools/vaala_kiertotie.py   (toistettava: jos Kiertotie on jo datassa, ei tehdä mitään)
"""
import json
import math
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TIE = os.path.join(ROOT, "assets", "vaala", "yksi", "tie.json")
LAT0, LON0, M = 64.5054523, 26.6672225, 111320.0  # Kaisuantie 62 (karttakehyksen origo)

# OSM way 178199671 "Kiertotie" (highway=residential, surface=asphalt), solmut järjestyksessä.
KIERTOTIE_LL = [
    (64.5622676, 26.8337389), (64.5623729, 26.833636), (64.5632249, 26.8331677), (64.5636627, 26.8329102),
    (64.5639439, 26.8327865), (64.5640037, 26.8327787), (64.5640671, 26.8328109), (64.5641466, 26.8328699),
    (64.5643839, 26.8330765), (64.5645682, 26.8332455), (64.5646292, 26.833275), (64.5646926, 26.8333742),
    (64.5647318, 26.8334788), (64.5647491, 26.8335861), (64.5647583, 26.8338087), (64.5647878, 26.8340932),
    (64.5648769, 26.8349594), (64.5649391, 26.835587), (64.5650055, 26.8361506), (64.5651665, 26.8377432),
    (64.5651853, 26.8378757),
]


def to_game(lat, lon):
    return ((lon - LON0) * math.cos(math.radians(LAT0)) * M, -(lat - LAT0) * M)


def resample(pts, step):
    out = [pts[0]]
    for a, b in zip(pts, pts[1:]):
        d = math.dist(a, b)
        n = max(1, int(round(d / step)))
        for k in range(1, n + 1):
            t = k / n
            out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    return out


def main():
    with open(TIE, encoding="utf-8") as f:
        d = json.load(f)
    if any(r.get("name") == "Kiertotie" for r in d["side_roads"]):
        print("Kiertotie on jo datassa")
        return
    pts = resample([to_game(*p) for p in KIERTOTIE_LL], 6.0)
    d["side_roads"].append({"kind": "road", "hw": "residential", "name": "Kiertotie", "surface": "asphalt",
                            "pts": [[round(x, 2), round(z, 2)] for x, z in pts], "_kadut": True})
    with open(TIE, "w", encoding="utf-8") as f:
        json.dump(d, f, ensure_ascii=False, separators=(",", ":"))
    print("Kiertotie lisätty, %d pistettä" % len(pts))
    subprocess.run([sys.executable, os.path.join(ROOT, "tools", "kartta", "puut_teilta.py"), "--yksi"], check=True)


if __name__ == "__main__":
    main()
