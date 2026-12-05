"""Kajaanin puut laserkeilauksesta ja puulajit Luken VMI:stä -> assets/kajaani/puut.bin (ONP3, scripts/forest.gd).

Sama tekniikka kuin mökin ja Vaalan metsissä (tools/kartta/tarkka.py): latvusmallin (1 m) paikalliset maksimit ovat
valtapuut (paikka, pituus), latvuston aukot täydennetään metsissä, laji arvotaan VMI 2023:n tilavuusosuuksista.
Aineisto: MML:n laserkeilaus Kajaani kesä 2020 (Swissphoto, harvennettu, CC BY 4.0; ruudut Q5214D4, Q5214F2,
Q5223C3, Q5223E1 Kapsin peilistä, ks. LUEMINUT.md). Luokat 2020: 2 maanpinta, 3–5 kasvillisuus korkeuden mukaan, ja
myös katot ovat korkeusluokissa, joten talot (OSM-pohja 1,5 m levennettynä), kadut, parkit, aukiot, rata ja vedet
rajataan pois kartta.json:n ja maasto.bin:n mukaan. Puut ovat Kajaanin paikallisessa kehyksessä (kuten kartta.json),
y = pelin maanpinta (maasto.bin).

Ajo (ensin tools/kartta/kajaani.py, joka kirjoittaa kartta.json:n ja maasto.bin:n):
  python3 tools/kartta/kajaani_puut.py --lehdet <korkeusmallikansio> --laser <laz-kansio> --cache <välimuisti>
"""
import argparse
import glob
import json
import math
import os
import struct
import sys

import laspy
import numpy as np
from PIL import Image, ImageDraw
from pyproj import Transformer
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kajaani as K  # noqa: E402
import tarkka as T  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "kajaani")
MASK_RES = 0.5
VEG_CLASSES = (1, 3, 4, 5)
URBAN = np.array([0.12, 0.13, 0.55, 0.2], np.float32)  # pihojen ja katujen puut ilman VMI-tietoa: koivuvaltainen
# Kadut, joiden puut ovat 90-luvun jälkeen istutettuja (koko katutila talojen väliin rajataan pois):
# - Kauppakatu ja Linnankatu Raatihuoneentorin kohdalla (kajaani.PEDESTRIAN_90S): kävelykatu tehtiin 1998–2000, ja
#   sen puut istutettiin silloin (2009 talvikuva Kauppakatu_Kajaani_20090116: nuoret puut ja lautasvalaisimet); 1990–97
#   katu oli ajokatu ilman puita.
# - Kauppakatu Lönnrotinkadulta Kirkkokadulle (825208115): kävelypainotteiseksi 2015; 1989 kuvissa (Suutari, Wuoren
#   kirjakauppa, Yhdyspankki, Hotelli Valjus) ei katupuita.
KATUTILA_90S = set(K.PEDESTRIAN_90S) | {825208115}
KATUTILA_MAX = 14.0  # m keskilinjasta, jos talo ei rajaa (aukio, risteys)
_to_tm = Transformer.from_crs(4326, 3067, always_xy=True)
_to_ll = Transformer.from_crs(3067, 4326, always_xy=True)


def local_to_tm(x, z):
    lat = K.LAT0 - np.asarray(z, float) / K.M_PER_DEG
    lon = K.LON0 + np.asarray(x, float) / (math.cos(math.radians(K.LAT0)) * K.M_PER_DEG)
    return _to_tm.transform(lon, lat)


def tm_to_local(e, n):
    lon, lat = _to_ll.transform(np.asarray(e, float), np.asarray(n, float))
    return (lon - K.LON0) * math.cos(math.radians(K.LAT0)) * K.M_PER_DEG, -(lat - K.LAT0) * K.M_PER_DEG


def dem_sampler(dem):
    """K.Dem vektoroituna: TM35 (e, n) -> maanpinta (NaN lehtien ulkopuolella)."""
    def at(e, n):
        e, n = np.asarray(e, float), np.asarray(n, float)
        out = np.full(e.shape, np.nan)
        for e0, n0, a in dem.sheets:
            fi, fj = (e - e0 - 1.0) / 2.0, (n0 - 1.0 - n) / 2.0
            i, j = np.floor(fi).astype(int), np.floor(fj).astype(int)
            ok = (i >= 0) & (i < a.shape[1] - 1) & (j >= 0) & (j < a.shape[0] - 1) & np.isnan(out)
            ii, jj = i[ok], j[ok]
            tx, ty = fi[ok] - ii, fj[ok] - jj
            v = (a[jj, ii] * (1 - tx) + a[jj, ii + 1] * tx) * (1 - ty) + (a[jj + 1, ii] * (1 - tx) + a[jj + 1, ii + 1] * tx) * ty
            out[np.flatnonzero(ok)] = np.where(v > -100, v, np.nan)
        return out
    return at


class KajLaser(T.Laser):
    """tarkka.Laser paikallisista 2020-ruuduista: latvusmalli vain kasvillisuusluokista, rajaus TM35-laatikkoon."""

    def __init__(self, files, dem_at, e0, n0, e1, n1):
        self.e0, self.n0, self.e1, self.n1 = math.floor(e0), math.floor(n0), math.ceil(e1), math.ceil(n1)
        self.w, self.h = int(self.e1 - self.e0), int(self.n1 - self.n0)
        self.chm = np.zeros((self.h, self.w), np.float32)
        self.covered = np.zeros((self.h, self.w), bool)
        for f in files:
            las = laspy.read(f)
            x, y, z = np.asarray(las.x), np.asarray(las.y), np.asarray(las.z)
            inb = (x >= self.e0) & (x < self.e1) & (y > self.n0) & (y <= self.n1)
            c = np.asarray(las.classification)[inb]
            x, y, z = x[inb], y[inb], z[inb]
            ci = np.clip((x - self.e0).astype(int), 0, self.w - 1)
            cj = np.clip((self.n1 - y).astype(int), 0, self.h - 1)
            self.covered[cj, ci] = True
            keep = np.isin(c, VEG_CLASSES)
            x, y, z = x[keep], y[keep], z[keep]
            hag = z - dem_at(x, y)
            keep = (hag > 0.4) & (hag < 40.0)
            x, y, hag = x[keep], y[keep], hag[keep]
            np.maximum.at(self.chm, (np.clip((self.n1 - y).astype(int), 0, self.h - 1),
                                     np.clip((x - self.e0).astype(int), 0, self.w - 1)), hag.astype(np.float32))
            print("laser %s: %d kasvillisuuspistettä alueella" % (os.path.basename(f), len(x)))
        self.covered = ndimage.binary_closing(self.covered, iterations=4)
        self.filled = ndimage.grey_closing(self.chm, size=3)
        self.smooth = ndimage.gaussian_filter(self.filled, 0.8)


def read_trees(path):
    """ONP3 (tarkka.write_trees) -> x, y, z, pituus, laji."""
    raw = open(path, "rb").read()
    n, W, H, _, _, _, _, nfx, nfz, nnx, nnz = struct.unpack_from("<IIIffffIIII", raw, 4)
    off = 48 + (nfx * nfz + nnx * nnz) * 5 * 2 * 4
    t0 = np.frombuffer(raw, "<f4", H * W * 4, off).reshape(-1, 4)[:n].astype(np.float64)
    t1 = np.frombuffer(raw, np.uint8, H * W * 4, off + H * W * 16).reshape(-1, 4)[:n]
    return t0[:, 0], t0[:, 1], t0[:, 2], t0[:, 3], t1[:, 1].copy()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--lehdet", required=True)
    ap.add_argument("--laser", required=True)
    ap.add_argument("--cache", required=True)
    ap.add_argument("--sheets", nargs="+", default=["Q5214D", "Q5214F", "Q5223C", "Q5223E"])
    ap.add_argument("--sailyta", default="", help="edellinen puut.bin: sen puut pidetään alueella z < --sailyta-z")
    ap.add_argument("--sailyta-z", type=float, default=0.0, help="vanhan ruudukon etelärajan z (laajennus 2026-12: 660)")
    a = ap.parse_args()
    data = json.load(open(os.path.join(OUT, "kartta.json")))
    raw = open(os.path.join(OUT, "maasto.bin"), "rb").read()
    nx, nz = struct.unpack_from("<II", raw, 4)
    x0, z0, cell = struct.unpack_from("<fff", raw, 12)
    ground = np.frombuffer(raw, "<f4", nx * nz, 24).reshape(nz, nx)
    codes = np.frombuffer(raw, np.uint8, nx * nz, 24 + nx * nz * 8).reshape(nz, nx)
    x1, z1 = x0 + (nx - 1) * cell, z0 + (nz - 1) * cell

    def grid(arr, x, z):
        fx = np.clip((np.asarray(x) - x0) / cell, 0, nx - 1.001)
        fz = np.clip((np.asarray(z) - z0) / cell, 0, nz - 1.001)
        i, j = fx.astype(int), fz.astype(int)
        u, w = fx - i, fz - j
        return (arr[j, i] * (1 - u) + arr[j, i + 1] * u) * (1 - w) + (arr[j + 1, i] * (1 - u) + arr[j + 1, i + 1] * u) * w

    def code(x, z):
        i = np.clip(np.round((np.asarray(x) - x0) / cell).astype(int), 0, nx - 1)
        j = np.clip(np.round((np.asarray(z) - z0) / cell).astype(int), 0, nz - 1)
        return codes[j, i]

    # Rajausmaski paikallisessa kehyksessä: talot levennettynä, kadut leveyden mukaan, parkit ja aukiot.
    W, H = int((x1 - x0) / MASK_RES) + 1, int((z1 - z0) / MASK_RES) + 1
    img = Image.new("L", (W, H), 0)
    dr = ImageDraw.Draw(img)

    def px(pts):
        return [((p[0] - x0) / MASK_RES, (p[1] - z0) / MASK_RES) for p in pts]
    for b in data["buildings"]:
        q = px(b["pts"])
        if len(q) >= 3:
            dr.polygon(q, fill=255)
            dr.line(q + q[:1], fill=255, width=int(3.0 / MASK_RES))
    # 90-luvun jälkeen rakennetut (kajaani.py DROP_BUILDINGS) ovat laserissa katon korkeudella: katto ei ole puu.
    for dp in data.get("dropped", []):
        if len(dp) > 3 and len(dp[3]) >= 3:
            q = px(dp[3])
            dr.polygon(q, fill=255)
            dr.line(q + q[:1], fill=255, width=int(3.0 / MASK_RES))
    for r in data["roads"]:
        # Myös sillat: laserin puu sillan alla (rannalla tai vedessä) kasvoi pelissä kannen läpi (Linnansilta 2026-12-01).
        extra = 2.2 if r.get("bridge") else 1.0
        dr.line(px(r["pts"]), fill=255, width=max(1, int((float(r["w"]) + extra) / MASK_RES)))
    for key in ("parkings", "squares", "platforms"):
        for pk in data[key]:
            q = px(pk["pts"])
            if len(q) >= 3:
                dr.polygon(q, fill=255)
    for r in data["rails"]:
        dr.line(px(r["pts"]), fill=255, width=int(6.0 / MASK_RES))
    # 90-luvun ajokadut, joiden puut ovat myöhempiä istutuksia: koko katutila seinästä seinään pois (keskilinjasta
    # kumpaankin suuntaan lähimpään taloon, enintään KATUTILA_MAX m), ei vain ajoradan leveyttä.
    bmask = Image.new("L", (W, H), 0)
    bd = ImageDraw.Draw(bmask)
    for b in data["buildings"]:
        if len(b["pts"]) >= 3:
            bd.polygon(px(b["pts"]), fill=255)
    bmask = np.array(bmask) > 0
    for r in data["roads"]:
        if r["id"] not in KATUTILA_90S:
            continue
        p = np.array(r["pts"], float)
        for k in range(len(p) - 1):
            a_, b_ = p[k], p[k + 1]
            ln = float(np.linalg.norm(b_ - a_))
            if ln < 0.1:
                continue
            u = (b_ - a_) / ln
            nrm = np.array([-u[1], u[0]])
            for s in np.arange(0.0, ln + 0.01, 0.5):
                c = a_ + u * s
                ends = []
                for sg in (1.0, -1.0):
                    d = KATUTILA_MAX
                    for t in np.arange(0.5, KATUTILA_MAX + 0.01, 0.5):
                        q = c + nrm * sg * t
                        i, j = int((q[0] - x0) / MASK_RES), int((q[1] - z0) / MASK_RES)
                        if 0 <= i < W and 0 <= j < H and bmask[j, i]:
                            d = t
                            break
                    ends.append(c + nrm * sg * d)
                dr.line(px([ends[0], ends[1]]), fill=255, width=int(1.2 / MASK_RES))
    mask = np.array(img) > 0

    def exclude_local(x, z):
        i = np.clip(((np.asarray(x) - x0) / MASK_RES).astype(int), 0, W - 1)
        j = np.clip(((np.asarray(z) - z0) / MASK_RES).astype(int), 0, H - 1)
        c = code(x, z)
        out = (np.asarray(x) < x0 + 4) | (np.asarray(x) > x1 - 4) | (np.asarray(z) < z0 + 4) | (np.asarray(z) > z1 - 4)
        return out | mask[j, i] | (c == K.CODES["water"]) | (c == K.CODES["rail"])

    def exclude(e, n):
        x, z = tm_to_local(e, n)
        return exclude_local(x, z)

    def fill_mask(e, n):
        x, z = tm_to_local(e, n)
        return code(x, z) == K.CODES["forest"]

    ce, cn = local_to_tm([x0, x1, x0, x1], [z0, z0, z1, z1])
    e0, e1, n0, n1 = min(ce), max(ce), min(cn), max(cn)
    dem = dem_sampler(K.Dem(a.lehdet, a.sheets))
    files = sorted(glob.glob(os.path.join(a.laser, "*.laz")))
    las = KajLaser(files, dem, e0, n0, e1, n1)
    rng = np.random.default_rng(1651)
    te, tn, th = las.trees(rng, exclude, fill_mask)
    keep = np.isfinite(th)
    te, tn, th = te[keep], tn[keep], th[keep]
    sp_of = T.Species(a.cache, e0, n0, e1, n1)
    sp = sp_of(rng, te, tn, th)
    # VMI kattaa metsämaan: pihojen ja katujen puille (ei VMI-arvoa, ei metsää) koivuvaltainen jakauma.
    gx0, gy0, ps = sp_of.geo
    sh = sp_of.v["manty"].shape
    gi = np.clip(((te - gx0) // ps).astype(int), 0, sh[1] - 1)
    gj = np.clip(((gy0 - tn) // ps).astype(int), 0, sh[0] - 1)
    vols = np.stack([sp_of.v[t][gj, gi].astype(np.float32) for t in T.VMI_THEMES], 1)
    vols[vols >= 32766] = 0.0
    x, z = tm_to_local(te, tn)
    urban = (vols.sum(1) <= 1.0) & (code(x, z) != K.CODES["forest"]) & (th >= 2.2)
    sp[urban] = (rng.random(int(urban.sum()))[:, None] > np.cumsum(URBAN)).sum(1).astype(np.uint8)
    sp = np.minimum(sp, 4).astype(np.uint8)
    sp[th < 2.2] = T.BUSH
    y = grid(ground, x, z)
    if a.sailyta:
        # Laajennus (2026-12): ajo ei toista edellistä tulosta (puiden täydennys ja lajiarvonta riippuvat alueesta), joten
        # tarkistetun alueen puut pidetään edellisestä tiedostosta ja uudet otetaan vain laajennuksesta (z >= raja).
        ox, oy, oz, oh, osp = read_trees(a.sailyta)
        keep_old = oz < a.sailyta_z
        new = np.asarray(z) >= a.sailyta_z
        print("säilytetty puita %d (z < %g), uusia %d" % (int(keep_old.sum()), a.sailyta_z, int(new.sum())))
        x = np.r_[ox[keep_old], np.asarray(x)[new]]
        y = np.r_[oy[keep_old], np.asarray(y)[new]]
        z = np.r_[oz[keep_old], np.asarray(z)[new]]
        th = np.r_[oh[keep_old], th[new]]
        sp = np.r_[osp[keep_old], sp[new]].astype(np.uint8)
    T.write_trees(os.path.join(OUT, "puut.bin"), np.asarray(x, np.float64), np.asarray(y, np.float64),
                  np.asarray(z, np.float64), th.astype(np.float64), sp, rng)
    print("pihapuita ilman VMI:tä %d (koivuvaltainen jakauma)" % int(urban.sum()))


if __name__ == "__main__":
    main()
