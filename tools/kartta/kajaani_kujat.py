#!/usr/bin/env python3
"""Kajaanin kaksi kujaa: Luotikujan (Kauppakatu 13) ja City-käytävän (Kauppakatu 26) korttelien talot osiin.

OSM:ssä Luotikujan kortteli on yhtä 15 m korkeaa taloa, jonka sisään kuja, matalat pihasiivet ja Kauppakatu 13 jäivät, ja
Kauppakatu 26:n sisäpihan ympäryssiivet ovat yhtä matalaa taloa. Oikea jako on Kajaanin kaupungin kantakartasta
(kajaani.asiointi.fi, WMS-taso "Kantakartta", katsottu 2027-01) ja MML:n laserkeilauksista 2016 ja 2020 (ruutu Q5223C3):
nelikerroksiset siivet vain katujen varsilla, niiden välissä yksikerroksiset pihasiivet ja avoin kuja. Ilmakuvissa 1987
(Kauppakatu 26) ja 2001 (molemmat) tilanne on sama kuin nyt.

Kummallakin korttelilla on oma kehys: u pitkin Kauppakatua, n kadulta pihaan päin (m). Samat kehykset ovat
scripts/kajaani_kujat.gd:ssä (kulkuaukot, julkisivut, portaat). Korkeudet N2000 laserista (räystään ja harjan mediaani).

Ajo: python3 tools/kartta/kajaani_kujat.py   (muuttaa assets/kajaani/kartta.json ja katot.json; saman voi ajaa uudelleen)
kajaani.py kutsuu korjaa()-funktiota, joten jako säilyy uudessa leivoksessa.
"""
import json
import os
from math import hypot

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "kajaani")
# origo, u-suunta, n-suunta (paikallinen kehys: x itään, z etelään)
K6 = ((-360.67, -683.84), (0.6876, 0.7261), (0.7261, -0.6876))
K11 = ((-370.99, -666.86), (-0.6857, -0.7279), (-0.7279, 0.6857))

# tunniste: (kehys, pohja, räystäs, harja, katto, osoite). "pohja" None = poistetaan.
TALOT = {
    # Seurahuone, Kauppakatu 11: kulmatalo, siipi Kauppakadulla ja lyhyt siipi Koivukoskenkadun puolella.
    37901713: (K6, [(37.0, 0.36), (75.61, 0.67), (76.2, 17.87), (63.5, 18.45), (63.5, 14.5), (37.0, 14.5)], 156.2, 158.8, "hip", "Kauppakatu 11"),
    # Kauppakatu 13: katusiipi, Välikadun siipi ja kujan kaksi yksikerroksista pihasiipeä.
    -131: (K6, [(0.08, -0.12), (37.0, 0.36), (37.0, 13.5), (-0.28, 13.5)], 155.4, 158.8, "gable", "Kauppakatu 13"),
    37896419: (K6, [(0.0, 42.8), (37.33, 42.8), (37.4, 53.65), (0.0, 54.0)], 154.4, 157.3, "gable", "Kauppakatu 13"),
    -132: (K6, [(-1.35, 13.5), (15.0, 13.5), (15.0, 42.8), (-1.35, 42.8)], 145.6, 145.6, "flat", "Kauppakatu 13"),
    -133: (K6, [(20.8, 13.5), (37.0, 13.5), (37.33, 42.8), (20.8, 42.8)], 145.6, 145.6, "flat", "Kauppakatu 13"),
    # Kirkkokatu 23: Välikadun siipi (pohjassa oli myös Kauppakatu 13:n siipi). Katusiipi 233174789 ja pihasiipi ennallaan.
    -134: (K6, [(-31.06, 42.8), (0.0, 42.8), (0.0, 54.0), (-31.04, 54.28)], 154.7, 158.0, "gable", "Kirkkokatu 23"),
    # Välikatu 8: matala siipi jatkuu Seurahuoneen takaseinään.
    37896420: (K6, [(37.47, 52.89), (46.39, 52.85), (46.23, 45.42), (46.18, 14.5), (37.0, 14.5), (37.33, 42.42)], 148.9, 148.9, "flat", "Välikatu 8"),
    # Kauppakatu 26: alempi piha (kadun tasossa) yhden kerroksen siipien välissä, ylempi piha 1,5 m ylempänä ja
    # Pohjolankadun kaksikerroksinen siipi pihan poikki.
    -264: (K11, [(0.29, 15.12), (11.5, 14.88), (11.5, 23.4), (0.5, 23.4)], 146.3, 146.3, "flat", "Kauppakatu 26"),
    231000628: (K11, [(0.5, 23.4), (11.5, 23.4), (11.5, 53.0), (1.1, 53.0)], 147.3, 147.3, "flat", "Kauppakatu 26"),
    -262: (K11, [(1.1, 53.0), (35.2, 53.0), (35.3, 68.0), (1.45, 68.71)], 150.4, 150.4, "flat", "Kauppakatu 26"),
    -263: (K11, [(23.6, 14.62), (34.62, 14.38), (34.7, 23.4), (23.6, 23.4)], 146.3, 146.3, "flat", "Kauppakatu 26"),
    -261: (K11, [(34.31, -1.12), (37.78, -1.23), (39.32, 67.93), (35.3, 68.0), (35.2, 53.0), (23.6, 53.0), (23.6, 23.4), (34.7, 23.4),
                 (34.62, 14.38)], 147.3, 147.3, "flat", "Kauppakatu 26"),
}
# Luotikuja: OSM:n kolme pätkää (kujan vasen seinä) yhdeksi poluksi katusiipien kulkuaukkojen läpi, kujan levyisenä.
KUJA = 37902071
KUJA_PISTEET = [(18.6, -3.2), (18.6, 13.5), (17.9, 16.5), (17.9, 57.0)]
POIS = (37902069, 37902073)
# Uusien osien katon väri samasta ortokuvasta kuin talon, josta osa on.
KATON_MALLI = {-131: "233174789", -132: "37901311", -133: "37901311", -134: "37896419", -262: "-261", -263: "-261", -264: "231000628"}


def piste(k, u, n):
    return [round(k[0][0] + k[1][0] * u + k[2][0] * n, 1), round(k[0][1] + k[1][1] * u + k[2][1] * n, 1)]


def korjaa(buildings, roads):
    """Talot ja polut muutettuina (samat listat, uudet osat alkuperäisen perään)."""
    vanhat = {b["id"]: b for b in buildings}
    out = [b for b in buildings if b["id"] not in TALOT or b["id"] > 0]
    for bid, (k, pohja, ez, rz, katto, addr) in TALOT.items():
        b = vanhat.get(bid) if bid > 0 else None
        if b is None:
            b = {"id": bid, "type": "yes", "name": "", "levels": 0, "height": 0.0, "roof": "", "amenity": "", "shop": ""}
            out.append(b)
        pts = [piste(k, *q) for q in pohja]
        # Harja pitkän sivun suuntaan (lridge 0), kuten laser_heights; ln = laserpisteitä ei laskettu.
        b.update({"addr": addr, "pts": pts, "ez": ez, "rz": rz, "lroof": katto, "lridge": 0, "ln": b.get("ln", 0)})
    tiet = [r for r in roads if r["id"] not in POIS]
    for r in tiet:
        if r["id"] == KUJA:
            r["w"] = 5.6
            r["pts"] = [piste(K6, *q) for q in KUJA_PISTEET]
    return out, tiet


def kartan_kuva(d):
    """Paperikartan ja tutkan kuva (kartta.png, 1 px = 1 m): korttelien talot uudestaan, muu kuva ennallaan."""
    from PIL import Image, ImageDraw
    f = os.path.join(OUT, "kartta.png")
    im = Image.open(f).convert("RGB")
    x0, z0 = d["grid"][:2]
    px = im.load()
    alueet = [(K6, -32, 77, -1.5, 55), (K11, -0.5, 40, -1.5, 69)]
    for z in range(-780, -560):
        for x in range(-470, -270):
            for k, u0, u1, n0, n1 in alueet:
                dx, dz = x + 0.5 - k[0][0], z + 0.5 - k[0][1]
                u, n = dx * k[1][0] + dz * k[1][1], dx * k[2][0] + dz * k[2][1]
                q = (int(x - x0), int(z - z0))
                if u0 <= u <= u1 and n0 <= n <= n1 and px[q] in ((176, 104, 88), (110, 60, 50), (232, 222, 200)):
                    px[q] = (186, 182, 172)
    md = ImageDraw.Draw(im)
    for b in d["buildings"]:
        if all(-480 < p[0] < -260 and -790 < p[1] < -550 for p in b["pts"]):
            md.polygon([(p[0] - x0, p[1] - z0) for p in b["pts"]], fill=(176, 104, 88), outline=(110, 60, 50))
    for r in d["roads"]:
        if r["id"] == KUJA:  # kulkuaukotkin näkyvät kartalla: kuja talojen päälle
            md.line([(p[0] - x0, p[1] - z0) for p in r["pts"]], fill=(232, 222, 200), width=5)
    im.save(f)


def main():
    f = os.path.join(OUT, "kartta.json")
    with open(f, encoding="utf-8") as fh:
        d = json.load(fh)
    d["buildings"], d["roads"] = korjaa(d["buildings"], d["roads"])
    with open(f, "w", encoding="utf-8") as fh:
        json.dump(d, fh, ensure_ascii=False, separators=(",", ":"))
    f = os.path.join(OUT, "katot.json")
    with open(f, encoding="utf-8") as fh:
        k = json.load(fh)
    for uusi, malli in KATON_MALLI.items():
        if malli in k["katot"]:
            k["katot"][str(uusi)] = k["katot"][malli]
    with open(f, "w", encoding="utf-8") as fh:
        json.dump(k, fh, ensure_ascii=False, separators=(",", ":"))
    kartan_kuva(d)
    for bid in TALOT:
        b = next(b for b in d["buildings"] if b["id"] == bid)
        ala = sum(p[0] * q[1] - q[0] * p[1] for p, q in zip(b["pts"], b["pts"][1:] + b["pts"][:1])) / 2
        print("%10d %-14s %7.0f m2  räystäs %.1f  %s" % (bid, b["addr"], abs(ala), b["ez"], b["lroof"]))
    r = next(r for r in d["roads"] if r["id"] == KUJA)
    print("Luotikuja %.0f m" % sum(hypot(p[0] - q[0], p[1] - q[1]) for p, q in zip(r["pts"], r["pts"][1:])))


if __name__ == "__main__":
    main()
