"""Kajaanin kattojen värit Maanmittauslaitoksen ortokuvasta -> assets/kajaani/katot.json (scripts/kajaani.gd).

Aineisto: MML:n ortokuva, värikuva 0,5 m (CC BY 4.0, © Maanmittauslaitos), Kapsin peilistä
  https://kartat.kapsi.fi/files/orto/etrs-tm35fin/mara_v_25000_50/2023/Q52/02m/1/<lehti>.jp2
  - vuosi 2023 (uusin värikuva, jossa Kajaani on), lehdet Q5214D, Q5214F, Q5223C ja Q5223E (6 × 6 km,
    12000 × 12000 px JPEG2000 ilman georeferointia: lehden rajat lasketaan nimestä, sheet_bounds), n. 108 Mt/lehti.
  - Puretut talot (kartta.json:n negatiiviset tunnisteet: linja-autoasema, purettu 2018, Pekka Heikkisen leipomo,
    paloi 5/2018, ja Kauppakatu 30, purettu 2020) eivät näy vuoden 2023 kuvassa, joten niille luetaan vanhempi kuva
    (--orto-vanha): vuosi 2015, .../mara_v_25000_50/2015/Q52/10m/1/Q5214D.jp2 ja .../2015/Q52/02m/1/Q5223C.jp2.
    Ilman --orto-vanha niille ei tule väriä (peli arpoo kuten ennen).
  Kapsin hakemistot: mara_v = MML:n värikuva (mara_vv väärävärikuva), 02m/10m = oikaisussa käytetty korkeusmalli.

Menetelmä:
1. Kallistus: ortokuva on oikaistu maanpinnan korkeusmallilla, joten katto on siirtynyt kuvan nadiirista poispäin
   h * r / H (h räystään korkeus maasta, r etäisyys nadiirista, H kuvauskorkeus). Vuoden 2023 kuvassa siirtymä on
   0,25–0,4 m talon korkeusmetriä kohti, ja kahden kuvajonon sauma kulkee aseman ja torin välissä (z noin -450):
   sen pohjoispuolella (tori, Kauppakatu) katot ovat siirtyneet etelään, eteläpuolella pohjoiseen. 5-kerroksisen
   talon katto on 5–7 m sivussa pohjasta, joten siirtymä lasketaan (displacement): kullekin talolle reunasovitus
   (kirkkausgradientti pohjan reunaviivalla siirrettynä) siirroksen v = siirtymä / korkeus funktiona,
   naapuritalojen (Gauss 80 m, painona korkeus) sovitukset yhteen ja talon oma sovitus päälle. Korkeus
   kartta.json:n laserräystäästä (ez) ja maasto.bin:stä, muuten OSM-korkeus tai kerrokset × 3 m, muuten 5 m.
   Mediaanisiirtymä 2023: 1,3 m alle 6 m korkeilla, 2,3 m 6–12 m ja 5,9 m yli 12 m korkeilla (2015: 0,7 / 1,5 /
   2,4 m). OSM-pohjat osuvat ortokuvassa seinien alareunaan silmämääräisesti alle metrin tarkkuudella.
2. Siirretty pohja rasteroidaan ortokuvan ruudukkoon (TM35, kajaani_puut.local_to_tm) ja pienennetään 1 m
   (räystäät, seinä ja reunan varjo pois; pienellä talolla 0,5 m tai koko pohja).
3. Pikseleistä hylätään tummimmat ja kirkkaimmat 20 % luminanssin mukaan (varjot, piiput, heijastukset) ja väri
   on lopuista kanavittainen mediaani.
4. Sävyt: ortokuva on utuinen (sininen pohjataso, varjot ja vesi n. RGB 30, 50, 85) ja vaalea (asfaltti n. 200).
   Kanavittain tasot: kuvan 0,5 %:n persentiili -> 0, 255 -> 1, sitten valkotasapaino asfaltista (pääkatujen
   keskiosan mediaani harmaaksi) ja gamma 1,5 (--gamma), jolloin huopa- ja peltikatot saavat valokuvan kaltaiset
   sävyt. --raaka kirjoittaa ortokuvan arvot sellaisenaan. Tulos sRGB 0–1.
Rajoitukset: kuvajonojen saumassa (z noin -450) naapurien siirtymät ovat vastakkaiset, ja talon oma reunasovitus
ratkaisee. Kokonaan varjossa oleva katto (puiden tai korkeamman naapurin varjo) on taivaan valossa sininen, eikä
sitä erota värin perusteella sinisestä peltikatosta: noin 190 talon (10 %) väri on selvästi sinertävä, useimmat
varjon takia. Puiden alle jäävä katto saa puun värin, jos latvus peittää yli puolet katosta. Harjakaton
aurinkoinen ja varjoinen lape antavat kaksihuippuisen jakauman, josta mediaani osuu jompaankumpaan tai väliin (ero
keskiarvoon tavallisesti 0,02, joka kymmenennellä yli 0,1). Tarkistuskuva (--kuva): ortokuva korjattuna, sama
OSM-pohjin (keltainen) ja siirretyin kattojen rajoin (magenta, puretut syaani), lasketut värit.

Ajo (ensin tools/kartta/kajaani.py, joka kirjoittaa kartta.json:n ja maasto.bin:n; riippuvuudet requirements.txt):
  python3 tools/kartta/kajaani_katot.py --orto <kansio, 2023-lehdet> --orto-vanha <kansio, 2015-lehdet> \
      [--kuva <tarkistus.png> [--kuva-alue x0 z0 x1 z1]]
"""
import argparse
import json
import math
import os
import struct
import sys

import imagecodecs
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
from scipy.spatial import cKDTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kajaani_puut import OUT, local_to_tm  # noqa: E402

SHEETS = ["Q5214D", "Q5214F", "Q5223C", "Q5223E"]
SHEETS_OLD = ["Q5214D", "Q5223C"]
SOURCE = "MML ortokuva 0,5 m (CC BY 4.0, (c) Maanmittauslaitos), vuosi %s, lehdet %s"
MIRROR = "Kapsin peili kartat.kapsi.fi/files/orto/etrs-tm35fin/mara_v_25000_50"
SHRINK = (2, 1, 0)  # pohjan pienennys pikseleinä (0,5 m) järjestyksessä: 1 m, 0,5 m, koko pohja
MIN_PX = 6  # vähintään näin monta pikseliä pienennetyssä pohjassa, muuten seuraava pienennys
CUT = 0.2  # hylätään tummimmat ja kirkkaimmat 20 %
LUMA = np.array([0.2126, 0.7152, 0.0722])
ASPHALT = {"trunk", "primary", "secondary", "tertiary", "residential", "unclassified", "living_street"}
DARK_PCT = 0.5  # utu: kanavan pohjataso tämän persentiilin kohdalla
VMAX, VSTEP = 0.5, 0.025  # siirtymä / korkeus (m/m): haettava alue ja askel
SIGMA = 80.0  # naapuritalojen painotus (m)
OWN = 0.5  # talon oman reunasovituksen paino naapurien keskiarvon päällä
ROWS = "KLMNPQRSTUVWX"


def sheet_bounds(name):
    """TM35-lehden (1:10 000, esim. Q5214D) rajat (e0, n0, e1, n1). Q5 = 192 × 96 km, numerot 1–4 jakavat 2 × 2
    (1 lounas, 2 luode, 3 kaakko, 4 koillinen), kirjaimet A–H 4 × 2 (sarakkeittain, alarivi ensin) 6 × 6 km:ksi.
    Tarkistettu korkeusmallilehtien GeoTIFF-sidospisteistä (Q5214D: E 530000–536000, N 7116000–7122000)."""
    e = -76000.0 + (int(name[1]) - 2) * 192000.0
    n = 6570000.0 + ROWS.index(name[0]) * 96000.0
    w, h = 192000.0, 96000.0
    for d in name[2:-1]:
        w, h = w / 2, h / 2
        k = int(d) - 1
        e, n = e + (k // 2) * w, n + (k % 2) * h
    k = ord(name[-1]) - ord("A")
    w, h = w / 4, h / 2
    e, n = e + (k // 2) * w, n + (k % 2) * h
    return e, n, e + w, n + h


def heights(buildings):
    """Räystään korkeus maasta (m): laserin ez - maasto.bin, muuten OSM height, kerrokset × 3 m tai 5 m."""
    raw = open(os.path.join(OUT, "maasto.bin"), "rb").read()
    nx, nz = struct.unpack_from("<II", raw, 4)
    x0, z0, cell = struct.unpack_from("<fff", raw, 12)
    ground = np.frombuffer(raw, "<f4", nx * nz, 24).reshape(nz, nx)
    out = {}
    for b in buildings:
        cx, cz = np.asarray(b["pts"], float).mean(0)
        g = ground[int(np.clip(round((cz - z0) / cell), 0, nz - 1)), int(np.clip(round((cx - x0) / cell), 0, nx - 1))]
        if "ez" in b:
            h = b["ez"] - float(g)
        elif b.get("height", 0) > 0:
            h = float(b["height"])
        elif b.get("levels", 0) > 0:
            h = b["levels"] * 3.0
        else:
            h = 5.0
        out[b["id"]] = float(np.clip(h, 2.0, 60.0))
    return out


def outline(pts, step):
    """Suljetun monikulmion reunapisteet step metrin välein (paikallinen kehys)."""
    p = np.asarray(list(pts) + [pts[0]], float)
    seg = np.diff(p, axis=0)
    ln = np.hypot(seg[:, 0], seg[:, 1])
    return np.concatenate([p[k] + np.outer(np.arange(0.0, ln[k], step) / max(ln[k], 1e-6), seg[k])
                           for k in range(len(seg))])


class Orto:
    """Ortokuvalehtien mosaiikki TM35-ruudukossa, rajattuna alueeseen e0..e1, n0..n1 (lehtien 0,5 m ruudukko)."""

    def __init__(self, folder, sheets, e0, n0, e1, n1, ps=0.5):
        self.ps = ps
        self.e0, self.n1 = math.floor(e0 / ps) * ps, math.ceil(n1 / ps) * ps
        self.w, self.h = int(math.ceil((e1 - self.e0) / ps)), int(math.ceil((self.n1 - n0) / ps))
        self.img = np.zeros((self.h, self.w, 3), np.uint8)
        self.have = np.zeros((self.h, self.w), bool)
        self.used = []
        for s in sheets:
            se0, sn0, se1, sn1 = sheet_bounds(s)
            if se1 <= self.e0 or se0 >= self.e0 + self.w * ps or sn1 <= self.n1 - self.h * ps or sn0 >= self.n1:
                continue
            path = os.path.join(folder, s + ".jp2")
            if not os.path.exists(path):
                print("lehti %s puuttuu (%s)" % (s, path))
                continue
            with open(path, "rb") as fh:
                a = imagecodecs.jpeg2k_decode(fh.read(), numthreads=os.cpu_count())
            if abs((se1 - se0) / a.shape[1] - ps) > 1e-6:
                raise SystemExit("%s: pikselikoko %.3f m, odotettiin %.2f" % (s, (se1 - se0) / a.shape[1], ps))
            # lehden pikselit (i, j) -> mosaiikin (i + oi, j + oj)
            oi, oj = int(round((se0 - self.e0) / ps)), int(round((self.n1 - sn1) / ps))
            i0, j0 = max(0, -oi), max(0, -oj)
            i1, j1 = min(a.shape[1], self.w - oi), min(a.shape[0], self.h - oj)
            self.img[j0 + oj:j1 + oj, i0 + oi:i1 + oi] = a[j0:j1, i0:i1, :3]
            self.have[j0 + oj:j1 + oj, i0 + oi:i1 + oi] = True
            self.used.append(s)
            print("lehti %s E %d N %d: %d × %d px alueelle" % (s, se0, sn0, i1 - i0, j1 - j0))
            del a
        self.dark, self.gain, self.gamma = np.zeros(3), np.ones(3), 1.0

    def to_px(self, x, z):
        """Paikallinen (x, z) -> mosaiikin pikselikoordinaatit (PIL: pikselin keskus kokonaisluvussa)."""
        e, n = local_to_tm(x, z)
        return (np.asarray(e) - self.e0) / self.ps - 0.5, (self.n1 - np.asarray(n)) / self.ps - 0.5

    def mask(self, pts, shift=(0.0, 0.0), pad=4):
        """Pohjan (siirrettynä shift px) maski pienessä ikkunassa: (maski, i0, j0) tai None kuvan ulkopuolella."""
        p = np.asarray(pts, float)
        fx, fy = self.to_px(p[:, 0], p[:, 1])
        fx, fy = fx + shift[0], fy + shift[1]
        i0, j0 = int(math.floor(fx.min())) - pad, int(math.floor(fy.min())) - pad
        i1, j1 = int(math.ceil(fx.max())) + pad + 1, int(math.ceil(fy.max())) + pad + 1
        if i0 < 0 or j0 < 0 or i1 > self.w or j1 > self.h:
            return None
        im = Image.new("L", (i1 - i0, j1 - j0), 0)
        ImageDraw.Draw(im).polygon([(float(a) - i0, float(b) - j0) for a, b in zip(fx, fy)], fill=1)
        return np.array(im, bool) & self.have[j0:j1, i0:i1], i0, j0

    def calibrate(self, roads, gamma):
        """Utu pois (kanavan DARK_PCT-persentiili -> 0), valkotasapaino asfaltista ja gamma."""
        self.dark = np.percentile(self.img[self.have][::5], DARK_PCT, 0).astype(np.float64)
        self.gamma = gamma
        im = Image.new("L", (self.w, self.h), 0)
        dr = ImageDraw.Draw(im)
        for r in roads:
            if r["type"] in ASPHALT and len(r["pts"]) >= 2:
                p = np.asarray(r["pts"], float)
                fx, fy = self.to_px(p[:, 0], p[:, 1])
                dr.line(list(zip(fx.tolist(), fy.tolist())), fill=1, width=max(1, int(0.4 * float(r["w"]) / self.ps)))
        sel = (np.array(im) > 0) & self.have
        if sel.sum() < 1000:
            print("asfalttia liian vähän (%d px), ei valkotasapainoa" % sel.sum())
        else:
            med = np.median(middle(self.img[sel].astype(np.float64)), 0)
            t = (med - self.dark) / (255.0 - self.dark)
            self.gain = t.mean() / t
            print("asfaltti %d px RGB %s" % (sel.sum(), np.round(med).astype(int)), end="; ")
        print("pohjataso RGB %s, kertoimet %s, gamma %.2f"
              % (np.round(self.dark).astype(int), np.round(self.gain, 3), gamma))

    def correct(self, rgb):
        """Ortokuvan arvot (0–255, viimeinen akseli RGB) -> korjattu sRGB 0–1."""
        t = np.clip((np.asarray(rgb, np.float64) - self.dark) / (255.0 - self.dark), 0.0, 1.0) * self.gain
        return np.clip(t, 0.0, 1.0) ** self.gamma

    def displacement(self, buildings, hts):
        """Kattojen siirtymä pikseleinä {id: (di, dj)} (itään, etelään): reunasovitus naapurien kanssa."""
        lum = ndimage.gaussian_filter(self.img.astype(np.float32) @ LUMA.astype(np.float32), 0.7)
        gm = np.hypot(ndimage.sobel(lum, 0), ndimage.sobel(lum, 1))
        del lum
        vs = np.arange(-VMAX, VMAX + 1e-9, VSTEP)
        vx, vz = np.meshgrid(vs, vs)
        ids, xy, fits, wts = [], [], [], []
        for b in buildings:
            h = hts[b["id"]]
            q = outline(b["pts"], self.ps)
            fx, fy = self.to_px(q[:, 0], q[:, 1])
            ix, iy = np.round(fx).astype(int), np.round(fy).astype(int)
            r = int(math.ceil(VMAX * h / self.ps)) + 1
            if ix.min() < r or iy.min() < r or ix.max() >= self.w - r or iy.max() >= self.h - r:
                continue
            o = np.arange(-r, r + 1)
            s = gm[iy[None, None, :] + o[:, None, None], ix[None, None, :] + o[None, :, None]].mean(2)
            s = (s - s.mean()) / (s.std() + 1e-6)
            fits.append(ndimage.map_coordinates(s, [r + h * vz / self.ps, r + h * vx / self.ps], order=1))
            ids.append(b["id"])
            xy.append(np.asarray(b["pts"], float).mean(0))
            wts.append(min(h, 25.0))
        if not ids:
            return {}
        fits, xy, wts = np.array(fits), np.array(xy), np.array(wts)
        tree = cKDTree(xy)
        out = {}
        for i, bid in enumerate(ids):
            nb = np.array([k for k in tree.query_ball_point(xy[i], 3.0 * SIGMA) if k != i], int)
            if len(nb):
                ww = wts[nb] * np.exp(-((xy[nb] - xy[i]) ** 2).sum(1) / (2.0 * SIGMA * SIGMA))
                fit = np.tensordot(ww, fits[nb], 1) / ww.sum() + OWN * fits[i]
            else:
                fit = fits[i]
            j = np.unravel_index(int(fit.argmax()), fit.shape)
            out[bid] = (hts[bid] * vx[j] / self.ps, hts[bid] * vz[j] / self.ps)
        return out

    def roof(self, pts, shift):
        """Katon väri (sRGB 0–1) ja käytetty pienennys pikseleinä, tai (None, None)."""
        m = self.mask(pts, shift)
        if m is None:
            return None, None
        mk, i0, j0 = m
        for r in SHRINK:
            if r:
                yy, xx = np.mgrid[-r:r + 1, -r:r + 1]
                sel = ndimage.binary_erosion(mk, structure=xx * xx + yy * yy <= r * r)
            else:
                sel = mk
            if sel.sum() >= MIN_PX or (r == 0 and sel.sum() >= 2):
                jj, ii = np.nonzero(sel)
                med = np.median(middle(self.img[jj + j0, ii + i0].astype(np.float64)), 0)
                return [round(float(v), 3) for v in self.correct(med)], r
        return None, None


def middle(px):
    """Pikselit ilman tummimpia ja kirkkaimpia CUT-osuuksia (luminanssi Rec. 709)."""
    order = np.argsort(px @ LUMA, kind="stable")
    n = len(order)
    k0 = int(n * CUT)
    return px[order[k0:max(k0 + 1, int(math.ceil(n * (1.0 - CUT))))]]


def bbox_tm(buildings, margin):
    xs = [p[0] for b in buildings for p in b["pts"]]
    zs = [p[1] for b in buildings for p in b["pts"]]
    x0, x1, z0, z1 = min(xs) - margin, max(xs) + margin, min(zs) - margin, max(zs) + margin
    e, n = local_to_tm([x0, x1, x0, x1], [z0, z0, z1, z1])
    return min(e), min(n), max(e), max(n)


def check_image(path, area, orto, buildings, cols, shifts, old_ids):
    """Kolme paneelia: korjattu ortokuva, sama pohjin (keltainen) ja siirretyin katoin (magenta), lasketut värit."""
    x0, z0, x1, z1 = area
    fx, fy = orto.to_px([x0, x1, x0, x1], [z0, z0, z1, z1])
    i0, j0 = max(0, int(min(fx))), max(0, int(min(fy)))
    i1, j1 = min(orto.w, int(max(fx)) + 1), min(orto.h, int(max(fy)) + 1)
    base = (orto.correct(orto.img[j0:j1, i0:i1]) * 255.0).astype(np.uint8)
    p1 = Image.fromarray(base)
    p2 = p1.copy()
    gray = base.astype(np.float64).mean(2, keepdims=True) * 0.5 + 80
    p3 = Image.fromarray(np.repeat(gray, 3, 2).astype(np.uint8))
    d2, d3 = ImageDraw.Draw(p2), ImageDraw.Draw(p3)
    for b in buildings:
        p = np.asarray(b["pts"], float)
        bx, by = orto.to_px(p[:, 0], p[:, 1])
        if max(bx) < i0 or min(bx) > i1 or max(by) < j0 or min(by) > j1:
            continue
        q = list(zip((bx - i0).tolist(), (by - j0).tolist()))
        d2.line(q + q[:1], fill=(255, 230, 0), width=1)
        sx, sy = shifts.get(b["id"], (0.0, 0.0))
        qs = [(a + sx, c + sy) for a, c in q]
        d2.line(qs + qs[:1], fill=(0, 255, 255) if b["id"] in old_ids else (255, 0, 255), width=1)
        c = cols.get(str(b["id"]))
        if c is None:
            d3.polygon(q, outline=(255, 0, 255))
        else:
            d3.polygon(q, fill=tuple(int(round(v * 255)) for v in c), outline=(20, 20, 20))
    w, h = p1.size
    out = Image.new("RGB", (w * 3 + 16, h), (255, 255, 255))
    for k, im in enumerate((p1, p2, p3)):
        out.paste(im, (k * (w + 8), 0))
    out.save(path)
    print("tarkistuskuva %s (%d × %d)" % (path, out.size[0], out.size[1]))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--orto", required=True, help="kansio, jossa uusimmat ortokuvalehdet <lehti>.jp2 (2023)")
    ap.add_argument("--orto-vanha", help="kansio, jossa purkuja edeltävät lehdet (2015) puretuille taloille")
    ap.add_argument("--vuosi", default="2023")
    ap.add_argument("--vuosi-vanha", default="2015")
    ap.add_argument("--sheets", nargs="+", default=SHEETS)
    ap.add_argument("--sheets-vanha", nargs="+", default=SHEETS_OLD)
    ap.add_argument("--gamma", type=float, default=1.5)
    ap.add_argument("--raaka", action="store_true", help="ortokuvan värit sellaisinaan (ei utua, tasapainoa, gammaa)")
    ap.add_argument("--ei-siirtymaa", action="store_true", help="ei kallistuksen korjausta (näyte pohjan kohdalta)")
    ap.add_argument("--out", default=os.path.join(OUT, "katot.json"))
    ap.add_argument("--sailyta", help="edellinen katot.json: sen värit pidetään (laajennus 2026-12: vain uudet talot tästä "
                    "ajosta, koska värin tasapaino lasketaan koko alueelta ja muuttaisi vanhoja värejä hieman)")
    ap.add_argument("--kuva", help="tarkistuskuva (png): ortokuva, pohjat ja lasketut värit rinnakkain")
    ap.add_argument("--kuva-alue", nargs=4, type=float, default=[-560.0, -880.0, -160.0, -480.0],
                    metavar=("X0", "Z0", "X1", "Z1"), help="tarkistuskuvan alue paikallisessa kehyksessä (keskusta)")
    a = ap.parse_args()
    data = json.load(open(os.path.join(OUT, "kartta.json"), encoding="utf-8"))
    buildings = [b for b in data["buildings"] if len(b["pts"]) >= 3]
    old = [b for b in buildings if b["id"] < 0]  # puretut (puretut.json) ja vanha linja-autoasema
    new = [b for b in buildings if b["id"] >= 0]
    hts = heights(buildings)

    def prepare(orto, ref):
        if not a.raaka:
            orto.calibrate(data["roads"], a.gamma)
        sh = {} if a.ei_siirtymaa else orto.displacement(ref, hts)
        if sh:
            hs = np.array([hts[k] for k in sh])
            d = np.hypot(*np.array(list(sh.values())).T) * orto.ps
            print("siirtymä: %d taloa, mediaani %s m (korkeus < 6 m / 6–12 m / > 12 m)" % (len(sh), " / ".join(
                "%.1f" % np.median(d[m]) if m.any() else "-" for m in (hs < 6, (hs >= 6) & (hs <= 12), hs > 12))))
        return sh

    orto = Orto(a.orto, a.sheets, *bbox_tm(buildings, 40.0))
    groups = [(new, orto, prepare(orto, new))]
    sources = [SOURCE % (a.vuosi, " ".join(orto.used))]
    missing = []
    if old and a.orto_vanha:
        vanha = Orto(a.orto_vanha, a.sheets_vanha, *bbox_tm(old, 250.0))
        groups.append((old, vanha, prepare(vanha, buildings)))  # vanhassa kuvassa kaikki talot vertailuun
        sources.append("puretut talot (tunniste < 0): " + SOURCE % (a.vuosi_vanha, " ".join(vanha.used)))
    elif old:
        print("ei --orto-vanha: puretuille taloille (%d) ei väriä" % len(old))
        missing += [b["id"] for b in old]
    cols, stats, shifts = {}, {r: 0 for r in SHRINK}, {}
    for group, src, sh in groups:
        for b in group:
            shifts[b["id"]] = sh.get(b["id"], (0.0, 0.0))
            c, r = src.roof(b["pts"], shifts[b["id"]])
            if c is None:
                missing.append(b["id"])
            else:
                cols[str(b["id"])] = c
                stats[r] += 1
    cols = {str(b["id"]): cols[str(b["id"])] for b in buildings if str(b["id"]) in cols}
    steps = [] if a.ei_siirtymaa else ["kallistus korjattu reunasovituksella"]
    steps.append("pohja 1 m pienennettynä, luminanssin 20-80 % pikselien mediaani")
    if not a.raaka:
        steps.append("utu pois ja valkotasapaino asfaltista, gamma %.2f" % a.gamma)
    source = "%s (%s). Katon väri: %s. Tehty: tools/kartta/kajaani_katot.py." % ("; ".join(sources), MIRROR,
                                                                                 ", ".join(steps))
    if a.sailyta:
        prev = json.load(open(a.sailyta, encoding="utf-8"))["katot"]
        print("säilytetty värit: %d, uudet %d" % (sum(1 for k in cols if k in prev), sum(1 for k in cols if k not in prev)))
        cols.update({k: v for k, v in prev.items()})
    with open(a.out, "w", encoding="utf-8") as fh:
        json.dump({"source": source, "katot": cols}, fh, ensure_ascii=False, separators=(",", ":"))
    print("%s: %d / %d rakennusta (pienennys 1 m: %d, 0,5 m: %d, koko pohja: %d), ei väriä: %s"
          % (os.path.normpath(a.out), len(cols), len(buildings), stats[2], stats[1], stats[0], missing or "-"))
    if a.kuva:
        check_image(a.kuva, a.kuva_alue, orto, buildings, cols, shifts, {b["id"] for b in old})


if __name__ == "__main__":
    main()
