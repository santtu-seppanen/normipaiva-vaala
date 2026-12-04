"""Hoikankankaan varuskunnan talojen korkeudet ja kattomuodot MML:n laserkeilauksesta (assets/kajaani/varuskunta.json).

Käyttää `kajaani.py laser_heights` -menetelmää (yksikaikuiset ei-maapisteet talon pohjan sisältä, räystäs, harja, kattotyyppi)
ja kirjoittaa taloihin `ez` (räystäs), `rz` (harja), `lroof` (flat/gable/hip/unknown), `lridge` ja `ln` samassa kehyksessä
kuin maanpinta `h` (y = N2000-korkeus − base_n2000).

Aineisto: MML laserkeilaus 2020 (Swissphoto Kajaani, harvennettu), ruudut Q5214D2 ja Q5214D4:
https://kartat.kapsi.fi/files/laser/automaattinen/2020/20200103_Swissphoto_Kajaani_kesa/Harvennettu/<ruutu>.laz
Ajo: venv/bin/python tools/kartta/varuskunta_laser.py --laser <laz-kansio>
"""
import argparse
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kajaani as K  # noqa: E402

PATH = os.path.join(K.ROOT, "assets", "kajaani", "varuskunta.json")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--laser", required=True)
    a = ap.parse_args()
    with open(PATH, encoding="utf-8") as fh:
        j = json.load(fh)
    x0, z0, cell, nx, nz = j["grid"]
    base = j["base_n2000"]
    h = np.array(j["h"], dtype=np.float32).reshape(nz, nx) + base  # absoluuttinen N2000

    def ground_at(x, z):
        fx = min(max((x - x0) / cell, 0.0), nx - 1.001)
        fz = min(max((z - z0) / cell, 0.0), nz - 1.001)
        i, k = int(fx), int(fz)
        u, w = fx - i, fz - k
        return float((h[k, i] * (1 - u) + h[k, i + 1] * u) * (1 - w) + (h[k + 1, i] * (1 - u) + h[k + 1, i + 1] * u) * w)

    bl = j["buildings"]
    for b in bl:
        b["pts"] = [list(p) for p in b["pts"]]
    for b in bl:  # uusinta-ajo: vanhat laserkentät pois, ettei pohjaa vähennetä kahdesti talolta, jolle ei nyt löydy pisteitä
        for key in ("ez", "rz", "lroof", "lridge", "ln"):
            b.pop(key, None)
    rx0, rz0, rx1, rz1 = j["rect"]
    K.laser_heights(a.laser, bl, (rx0, rz0, rx1, rz1), ground_at)
    n = 0
    for b in bl:
        if "ez" in b:
            b["ez"] = round(b["ez"] - base, 1)
            b["rz"] = round(b["rz"] - base, 1)
            n += 1
    note = " Talojen korkeudet ja katot: MML laserkeilaus 2020 (CC BY 4.0), tools/kartta/varuskunta_laser.py."
    if note not in j["source"]:
        j["source"] += note
    with open(PATH, "w", encoding="utf-8", newline="") as fh:
        json.dump(j, fh, ensure_ascii=False, separators=(",", ":"))
    for b in bl:
        print("%-28s %s lv%s %s ez %s rz %s n %s" % (b["name"][:28], b["type"], b["levels"], b.get("lroof"), b.get("ez"), b.get("rz"), b.get("ln")))
    print("korkeus laserista %d / %d talolle" % (n, len(bl)))
    if n < len(bl):
        print("VAROITUS: %d talolla ei ole laserkorkeutta (puuttuuko laserruutu? Tarvitaan Q5214D1-D4)" % (len(bl) - n))


if __name__ == "__main__":
    main()
