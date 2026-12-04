"""Hoikankankaan varuskunnan puut MML:n laserkeilauksesta 2020: latvusmallin (CHM) paikalliset maksimit.

Jokaiselle puulle paikka (Kajaanin kehys, x itään, z etelään), pituus ja latvuksen säde sekä laji-arvio latvuksen muodosta
(korkea ja kapea = kuusi, leveä = mänty/koivu; Luken VMI-lajiaineistoa ei ole haettu). Kirjoittaa varuskunta.json:iin `trees`:
[[x, z, pituus, säde, laji], ...], laji 0 = mänty, 1 = kuusi, 2 = lehtipuu (tai matala).
Ajo: venv/bin/python tools/kartta/varuskunta_puut.py --laser <laz-kansio>
"""
import argparse
import glob
import json
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kajaani as K  # noqa: E402

PATH = os.path.join(K.ROOT, "assets", "kajaani", "varuskunta.json")
RES = 1.5  # CHM-ruudun koko (m)


def main():
    import laspy
    ap = argparse.ArgumentParser()
    ap.add_argument("--laser", required=True)
    a = ap.parse_args()
    with open(PATH, encoding="utf-8") as fh:
        j = json.load(fh)
    x0, z0, x1, z1 = j["rect"]
    # TM35 -> paikallinen, kuten kajaani.laser_heights
    e0, n0 = K.tm35(K.LAT0, K.LON0)

    def terms(e, n):
        de, dn = (e - e0) / 1000.0, (n - n0) / 1000.0
        return [np.ones_like(de), de, dn, de * de, de * dn, dn * dn]
    src, dst = [], []
    for i in range(9):
        for k in range(9):
            x = x0 + (x1 - x0) * i / 8.0
            z = z0 + (z1 - z0) * k / 8.0
            lat = K.LAT0 - z / K.M_PER_DEG
            lon = K.LON0 + x / (math.cos(K.LAT0 * math.pi / 180.0) * K.M_PER_DEG)
            e, n = K.tm35(lat, lon)
            src.append([float(t) for t in terms(np.float64(e), np.float64(n))])
            dst.append((x, z))
    coef = np.linalg.lstsq(np.array(src), np.array(dst), rcond=None)[0]
    W = int((x1 - x0) / RES) + 1
    H = int((z1 - z0) / RES) + 1
    top = np.full((H, W), -1e9, dtype=np.float32)
    gnd = np.full((H, W), 1e9, dtype=np.float32)
    for f in sorted(glob.glob(os.path.join(a.laser, "*.laz"))):
        las = laspy.read(f)
        e = np.asarray(las.x)
        n = np.asarray(las.y)
        z = np.asarray(las.z)
        c = np.asarray(las.classification)
        loc = np.stack(terms(e, n), axis=1) @ coef
        inb = (loc[:, 0] >= x0) & (loc[:, 0] < x1) & (loc[:, 1] >= z0) & (loc[:, 1] < z1)
        ix = ((loc[inb, 0] - x0) / RES).astype(np.int64)
        iz = ((loc[inb, 1] - z0) / RES).astype(np.int64)
        zz, cc = z[inb], c[inb]
        veg = cc != 2
        np.maximum.at(top, (iz[veg], ix[veg]), zz[veg].astype(np.float32))
        np.minimum.at(gnd, (iz[~veg], ix[~veg]), zz[~veg].astype(np.float32))
        print(f, "pisteitä alueella", int(inb.sum()))
    # Kattavuus: 30 m:n kaistat pohjoisesta etelään. Tyhjä kaista = laserruutu puuttuu (alue jäisi puuttomaksi).
    has = (top > -1e8) | (gnd < 1e8)
    band = int(30.0 / RES)
    empty = [(z0 + k * RES, z0 + min(k + band, H) * RES) for k in range(0, H, band) if has[k:k + band].mean() < 0.2]
    if empty:
        print("VAROITUS: laserpisteitä ei ole kaistoilla z %s (puuttuuko laserruutu? Tarvitaan Q5214D1-D4)" %
              ", ".join("%.0f..%.0f" % e for e in empty))
    # Maanpinta: ruudun pienin maapiste, aukot ympäristön mediaanilla (suodatus 5 x 5).
    gnd[gnd > 1e8] = np.nan
    from numpy.lib.stride_tricks import sliding_window_view
    pad = np.pad(gnd, 4, mode="edge")
    med = np.nanmedian(sliding_window_view(pad, (9, 9)).reshape(H, W, -1), axis=2)
    g = np.where(np.isnan(gnd), med, gnd)
    chm = top - g
    chm[top < -1e8] = 0.0
    chm = np.clip(chm, 0.0, 35.0)
    # Laserkeilaus 2020 on harvennettu (0,3 pistettä/m²): yksittäisiä latvoja ei voi tunnistaa, joten CHM kootaan 6 m ruutuihin
    # (95. persentiili) ja puut sijoitetaan tiheyden mukaan (siemen kiinteä): pituus ruudun latvuskorkeudesta, laji ja
    # tiheys pituudesta (korkea tiheä = kuusi/mänty sekametsä, matala = taimikko/harvennus).
    from PIL import Image, ImageDraw, ImageFilter
    img = Image.new("L", (W, H), 0)
    dr = ImageDraw.Draw(img)
    footprints = [b["pts"] for b in j["buildings"]] + [d[3] for d in j["dropped"] if len(d) > 3]  # myös pudotetut talot (laserin kattopinta ei ole puita)
    for pts_ in footprints:
        q = [((p[0] - x0) / RES, (p[1] - z0) / RES) for p in pts_]
        if len(q) >= 3:
            dr.polygon(q, fill=255)
    mask = np.array(img.filter(ImageFilter.MaxFilter(7))) > 0
    rng = np.random.default_rng(1959)
    B = 4  # RES-ruutua per lohko = 6 m
    trees = []
    for bz in range(0, H - B, B):
        for bx in range(0, W - B, B):
            blk = chm[bz:bz + B, bx:bx + B]
            n_hit = int((blk > 2.0).sum())
            if n_hit < 2:
                continue
            hgt = float(np.percentile(blk[blk > 2.0], 90))
            if hgt > 28.0:
                continue
            frac = n_hit / float(B * B)
            n = rng.poisson(frac * 1.2 * (36.0 / 100.0) * (14.0 if hgt > 8 else 20.0) / 4.0)  # ~ 900-1400 runkoa/ha
            for _ in range(n):
                px = x0 + (bx + rng.uniform(0, B)) * RES
                pz = z0 + (bz + rng.uniform(0, B)) * RES
                ix, iz = int((px - x0) / RES), int((pz - z0) / RES)
                if mask[min(iz, H - 1), min(ix, W - 1)]:
                    continue
                th = hgt * rng.uniform(0.75, 1.1)
                r = min(max(0.35 * math.sqrt(th) + rng.uniform(-0.3, 0.3), 0.9), 3.0)
                sp = 2 if th < 5.0 else (1 if (th > 9.0 and rng.random() < 0.4) else 0)
                trees.append([round(px, 1), round(pz, 1), round(th, 1), round(r, 1), sp])
    j["trees"] = trees
    note = " Puut: MML laserkeilaus 2020, latvusmallin paikalliset maksimit (tools/kartta/varuskunta_puut.py)."
    if note not in j["source"]:
        j["source"] += note
    with open(PATH, "w", encoding="utf-8", newline="") as fh:
        json.dump(j, fh, ensure_ascii=False, separators=(",", ":"))
    hs = np.array([t[2] for t in trees])
    print("puita %d, pituus keskim. %.1f m, mänty %d, kuusi %d, lehti/matala %d" % (len(trees), hs.mean(), sum(t[4] == 0 for t in trees), sum(t[4] == 1 for t in trees), sum(t[4] == 2 for t in trees)))


if __name__ == "__main__":
    main()
