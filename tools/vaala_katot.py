"""Vaalan ja Neittävän talojen räystäs, harja ja kattotyyppi laserkeilauksesta (assets/vaala/<yksi|neittava>/tie.json).

Sama menetelmä kuin Kajaanissa (tools/kartta/kajaani.py laser_heights): yksikaikuiset ei-maapisteet talon pohjan
sisältä, räystäs pitkien sivujen reunakaistalta, harja keskilinjalta, harjan suunta korkeuden korrelaatiosta ja
kattotyyppi (flat, gable, hip, unknown) lappeiden symmetriasta ja päätyjen korkeudesta. Kehys on mökin karttakehys
(origo Kaisuantie 62, 64.5054523 N 26.6672225 E; x itään, z etelään), jonka kaava on sama kuin Kajaanin kehyksen,
joten funktio ajetaan Kajaanin moduulilla origo vaihdettuna.

Aineisto: MML:n laserkeilaus 2011 (Vaalan vanhin kampanja, lähimpänä 90-lukua), ruudut R4334E1, R4334E3, R4333F2 ja
R4333F4 (CC BY 4.0, Funet/Kapsi; samat kuin vaala_bake.py --cache hakee), maanpinta MML:n korkeusmallista 2 m
(lehdet R4334E ja R4333F).

Tuotos talokohtaisesti tie.json "buildings": ez (räystäs, N2000 m), rz (harja), lroof (flat/gable/hip/unknown),
lrd (harjan suunta [dx, dz] kehyksessä) ja ln (pisteitä). vaala.gd _build_buildings käyttää niitä.
Ajo: venv/bin/python tools/vaala_katot.py --cache <välimuisti> [--kartta yksi|neittava]
"""
import argparse
import json
import os
import sys
import tempfile

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "kartta"))
import kajaani as K  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LAT0, LON0 = 64.5054523, 26.6672225  # mökin karttakehys (Kaisuantie 62)
TILES = ["R4334E1", "R4334E3", "R4333F2", "R4333F4", "R4333D1", "R4333D2", "R4333D3", "R4333D4", "R4333F1"]
SHEETS = ["R4334E", "R4333F", "R4333D", "R4334C"]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cache", required=True)
    ap.add_argument("--kartta", default="yksi")
    a = ap.parse_args()
    K.LAT0, K.LON0 = LAT0, LON0  # Kajaanin funktiot lukevat origon moduulin muuttujista
    path = os.path.join(ROOT, "assets", "vaala", a.kartta, "tie.json")
    d = json.load(open(path, encoding="utf-8"))
    bl = d["buildings"]
    xs = [p[0] for b in bl for p in b["pts"]]
    zs = [p[1] for b in bl for p in b["pts"]]
    bounds = (min(xs) - 20.0, min(zs) - 20.0, max(xs) + 20.0, max(zs) + 20.0)
    dem = K.Dem(os.path.join(a.cache, "dem"), [s for s in SHEETS if os.path.exists(os.path.join(a.cache, "dem", s + ".tif"))])
    # Vain alueen ruudut: kaikki yhdeksän ruutua olisivat 110 M pistettä.
    tmp = tempfile.mkdtemp(prefix="vaala_laser_")
    import laspy
    for t in TILES:
        f = os.path.join(a.cache, "laz", t + ".laz")
        if not os.path.exists(f):
            continue
        with laspy.open(f) as r:
            h = r.header
            e0, n0 = K.tm35(K.LAT0 - bounds[3] / K.M_PER_DEG, K.LON0 + bounds[0] / (K.math.cos(K.math.radians(K.LAT0)) * K.M_PER_DEG))
            e1, n1 = K.tm35(K.LAT0 - bounds[1] / K.M_PER_DEG, K.LON0 + bounds[2] / (K.math.cos(K.math.radians(K.LAT0)) * K.M_PER_DEG))
            if h.maxs[0] < e0 or h.mins[0] > e1 or h.maxs[1] < n0 or h.mins[1] > n1:
                continue
        os.symlink(f, os.path.join(tmp, t + ".laz"))
    print("ruudut", sorted(os.listdir(tmp)))
    work = [{"pts": b["pts"]} for b in bl]
    K.laser_heights(tmp, work, bounds, dem.local)
    n = 0
    for b, w in zip(bl, work):
        for k in ("ez", "rz", "lroof", "ln"):
            b.pop(k, None)
        b.pop("lrd", None)
        if "ez" not in w:
            continue
        o = K.obb(b["pts"])
        ax = o["ax"] if w["lridge"] == 0 else o["ay"]
        b["ez"], b["rz"], b["lroof"], b["ln"] = w["ez"], w["rz"], w["lroof"], w["ln"]
        b["lrd"] = [round(ax[0], 3), round(ax[1], 3)]
        n += 1
    raw = open(path, encoding="utf-8").read()
    out = json.dumps(d, ensure_ascii=False, separators=(",", ":")) + ("\n" if raw.endswith("\n") else "")
    open(path, "w", encoding="utf-8", newline="").write(out)
    print("laserkatto %d / %d talolle -> %s" % (n, len(bl), path))


if __name__ == "__main__":
    main()
