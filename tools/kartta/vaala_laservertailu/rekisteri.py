"""Pelin talot vs. rakennusrekisteri (Ryhti, SYKE, avoimet rakennukset, CC BY 4.0): valmistumisvuosi joka talolle.

Rekisterin piste on talon sisällä, joten vuosi luetaan pohjan sisältä tai enintään 6 m sen reunasta. Tulostaa talot, jotka
ovat valmistuneet rajavuonna tai sen jälkeen, ja vaala.gd MYOHEMMAT_IDS:n talot rekisteririveineen (V-99). Rekisteristä
puuttuvat puretut talot: niiden olemassaolo katsotaan ortokuvasta 2010, laserista 2011 ja kartoista 1996 ja 2012.

Rekisterin haku (GeoJSON, bbox lon,lat,lon,lat):
  https://paikkatiedot.ymparisto.fi/geoserver/ryhti_building/ogc/features/v1/collections/avoimet_rakennukset/items
  ?f=application/json&limit=2000&bbox=26.80,64.545,26.86,64.568      (Vaala)
Ajo: python3 rekisteri.py <rekisteri.json> [--kartta yksi|neittava] [--vuosi 2009]
"""
import argparse
import json
import math
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
LAT0, LON0, M = 64.5054523, 26.6672225, 111320.0  # mökin karttakehys (x itään, z etelään)
C = math.cos(math.radians(LAT0)) * M


def etaisyys(p, pts):
    """0 = piste pohjan sisällä, muuten matka lähimpään seinään."""
    sis, paras = False, 1e9
    for i, a in enumerate(pts):
        b = pts[(i + 1) % len(pts)]
        if (a[1] > p[1]) != (b[1] > p[1]) and p[0] < (b[0] - a[0]) * (p[1] - a[1]) / (b[1] - a[1]) + a[0]:
            sis = not sis
        dx, dz = b[0] - a[0], b[1] - a[1]
        t = max(0.0, min(1.0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dz) / max(dx * dx + dz * dz, 1e-9)))
        paras = min(paras, math.hypot(a[0] + t * dx - p[0], a[1] + t * dz - p[1]))
    return 0.0 if sis else paras


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("rekisteri")
    ap.add_argument("--kartta", default="yksi")
    ap.add_argument("--vuosi", type=int, default=2009)
    a = ap.parse_args()
    reg = []
    for f in json.load(open(a.rekisteri, encoding="utf-8"))["features"]:
        if not f.get("geometry"):
            continue
        lon, lat = f["geometry"]["coordinates"][:2]
        p = f["properties"]
        reg.append(((lon - LON0) * C, -(lat - LAT0) * M, (p.get("valmistumispaivamaara") or "-")[:7],
                    p.get("paaasiallinen_kayttotarkoitus"), p.get("julkisivumateriaali"), p.get("kerrosluku"), p.get("kerrosala")))
    talot = json.load(open(os.path.join(ROOT, "assets", "vaala", a.kartta, "tie.json"), encoding="utf-8"))["buildings"]
    gd = open(os.path.join(ROOT, "scripts", "vaala.gd"), encoding="utf-8").read()
    osa = re.sub(r"#.*", "", gd[gd.index("const MYOHEMMAT_IDS"):gd.index("const PURETUT")])
    osa = osa[osa.index('"vaala"' if a.kartta == "yksi" else '"neittava"'):]
    pois = {int(x) for x in re.findall(r"-?\d{6,}", osa[:osa.index("]")])}
    n = 0
    for b in talot:
        osumat = sorted((etaisyys(r[:2], b["pts"]), r) for r in reg if abs(r[0] - b["pts"][0][0]) < 90 and abs(r[1] - b["pts"][0][1]) < 90)
        osumat = [o for o in osumat if o[0] < 6.0]
        n += bool(osumat)
        v = osumat[0][1][2] if osumat else "ei riviä"
        if b["id"] in pois or (osumat and v[:4].isdigit() and int(v[:4]) >= a.vuosi):
            print("%-11s %-10s %6.0f, %6.0f  %s  %s" % (b["id"], b["type"], b["pts"][0][0], b["pts"][0][1],
                                                          "POIS   " if b["id"] in pois else "PELISSÄ",
                                                          "%s %.0f m %s" % (v, osumat[0][0], osumat[0][1][3:]) if osumat else v))
    print("taloja %d, rekisterissä %d, pois %d" % (len(talot), n, len(pois)))


if __name__ == "__main__":
    main()
