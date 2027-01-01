#!/usr/bin/env python3
"""Vaalan ja Neittävän karttojen rantaviiva pehmeäksi (assets/vaala/*/maasto.bin).

Ajo: venv/bin/python tools/kartta/vaala_rannat.py [maasto.bin ...]   (oletus molemmat; vaala_bake.py ajaa tämän itse lopuksi)

Maaston 4 m ruudukossa vesi on ruudun tarkkuudella, ja jokaisen vesipisteen pohja on 1,2 m pinnan alla: maa ja vesi leikkasivat
aina kuivan pisteen vieressä, ja ranta taittui sahalaitana ruudukon kulmissa. Tässä rantaviiva lasketaan sumennetusta
vesimaskista (0,5-käyrä), ja rannan pisteet asetetaan käyrän suuntaiselle luiskalle: vesipisteen pohja nousee ja ensimmäinen kuiva
piste laskee (rantatöyräs oli 1–2 m korkea seinä). Suora niiden välillä leikkaa pinnan käyrän kohdalla. Teiden, talojen ja
satamapihojen vieressä kuivaa pistettä ei lasketa, vaan pohja sovitetaan siihen (kuten mökin järvillä, vaala.gd _pehmenna_ranta).
Leivottuihin korkeuksiin ei kosketa: muutokset lisätään tiedoston loppuun (tunnus RAN1, määrä u32, indeksit u32, muutokset f32),
ja vaala.gd lisää ne ladatessa. Uusi ajo korvaa vanhan osan.
"""
import json
import os
import struct
import sys

import numpy as np
from scipy import ndimage

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
WATER = 3
DEPTH = 1.2
MIN_DEPTH = 0.06
MIN_KUIVA = 0.05
KAHLUU = 0.8  # lavan aidan pään kahluualueen syvyys (kahluu.gd SYVIN 0,95)
KAHLUU_R = 14.0
MAX_LASKU = 3.0  # tätä korkeampi töyräs jätetään
JYRKKYYS = 3.0  # luiskan korkeusero maskin yksikköä kohti: suoralla rannalla noin 0,9 m / 4 m
SIGMA = 1.3  # ruutuja (4 m): porrastus häviää, mutta niemet ja lahdet jäävät
NAAPURIT = [(1, 0), (-1, 0), (0, 1), (0, -1), (1, -1), (-1, 1)]  # maaston kolmioiden sivut (di, dj)
TUNNUS = b"RAN1"


def suojatut(h, x0, z0, cell, tie):
    """Ruudukon pisteet, joiden korkeutta ei lasketa: tiet ja radat, talojen vierukset, sataman ja Uiton pihat."""
    nz, nx = h.shape
    out = np.zeros((nz, nx), bool)

    def jana(a, b, r):
        i0, i1 = int((min(a[0], b[0]) - r - x0) // cell), int((max(a[0], b[0]) + r - x0) // cell) + 1
        j0, j1 = int((min(a[1], b[1]) - r - z0) // cell), int((max(a[1], b[1]) + r - z0) // cell) + 1
        i0, j0, i1, j1 = max(i0, 0), max(j0, 0), min(i1, nx - 1), min(j1, nz - 1)
        if i0 > i1 or j0 > j1:
            return
        zz, xx = np.mgrid[j0:j1 + 1, i0:i1 + 1].astype(float)
        xx, zz = x0 + xx * cell - a[0], z0 + zz * cell - a[1]
        d = np.array(b, float) - np.array(a, float)
        t = np.clip((xx * d[0] + zz * d[1]) / max(d @ d, 1e-9), 0.0, 1.0)
        out[j0:j1 + 1, i0:i1 + 1] |= np.hypot(xx - t * d[0], zz - t * d[1]) < r

    viivat = [([(q[0], q[2]) for q in tie["road"]], 8.0)]
    viivat += [([(q[0], q[1]) for q in r["pts"]], 8.0) for r in tie["side_roads"]]
    viivat += [([(q[0], q[1]) for q in bd["pts"] + bd["pts"][:1]], 6.0) for bd in tie["buildings"]]
    for k in ("satama", "uitto"):
        if tie.get(k):
            viivat.append(([tie[k]["park"]] * 2, min(tie[k]["park_r"])))
    for pts, r in viivat:
        for a, b in zip(pts, pts[1:]):
            jana(a, b, r)
    return out


def kahluualue(h, x0, z0, cell, tie):
    """Lavan aidan vesipään ympäristö (vaala.gd _wade_c, _wade_r): siellä pohja on vyötäröä myöten, jotta aidan pään voi kiertää."""
    nz, nx = h.shape
    aita = (tie.get("lava") or {}).get("fence", [])
    if len(aita) < 2:
        return np.zeros((nz, nx), bool)
    zz, xx = np.mgrid[0:nz, 0:nx].astype(float)
    return np.hypot(x0 + xx * cell - aita[-1][0], z0 + zz * cell - aita[-1][1]) < KAHLUU_R


def nostot(h, codes, suoja, kahluu):
    """(indeksit, korkeuden muutokset): rannan vesipisteet ylös, kuivat rantapisteet tarvittaessa alas."""
    nz, nx = h.shape
    vesi = codes == WATER
    f = ndimage.gaussian_filter(vesi.astype(np.float64), SIGMA, mode="nearest")
    # Aallonmurtajat ja kapeat salmet (alle 3 ruutua leveät, vähintään 4 ruutua): sumennus hukuttaisi ne, joten maski pidetään.
    for maski, arvo in ((~vesi, 0.3), (vesi, 0.7)):
        kapea, n = ndimage.label(maski & ~ndimage.binary_opening(maski, np.ones((3, 3))), np.ones((3, 3)))
        koko = np.bincount(kapea.ravel(), minlength=n + 1)
        kapea = (kapea > 0) & (koko[kapea] >= 4)
        f = np.where(kapea, np.minimum(f, arvo) if arvo < 0.5 else np.maximum(f, arvo), f)
    uusi = h.astype(np.float64).copy()
    # Lähimmän vesipisteen pinta jokaiselle rantapisteelle.
    _, (jj, ii) = ndimage.distance_transform_edt(~vesi, return_indices=True)
    pinta = h[jj, ii] + DEPTH
    reuna = np.zeros((nz, nx), bool)
    reuna[1:-1, 1:-1] = True
    naapuri = np.zeros((nz, nx), bool)
    for di, dj in NAAPURIT:
        naapuri |= np.roll(vesi, (dj, di), (0, 1))
    luiska = pinta + JYRKKYYS * (0.5 - f)
    kuiva = naapuri & ~vesi & reuna & ~suoja & ~np.isin(codes, (5, 6, 7))
    lasku = kuiva & (uusi > np.maximum(luiska, pinta + MIN_KUIVA)) & (uusi < luiska + MAX_LASKU)
    uusi[lasku] = np.maximum(luiska, pinta + MIN_KUIVA)[lasku]
    summa = np.zeros((nz, nx))
    n = np.zeros((nz, nx), int)
    j, i = np.nonzero(vesi & reuna)
    for di, dj in NAAPURIT:
        k = ~vesi[j + dj, i + di]
        a, b = j[k], i[k]
        fp, fk = f[a, b], f[a + dj, b + di]
        t = np.clip((fp - 0.5) / np.maximum(fp - fk, 1e-6), 0.05, 0.95)
        yli = np.maximum(uusi[a + dj, b + di] - pinta[a, b], MIN_KUIVA)
        tarkka = lasku[a + dj, b + di]  # luiskalla molemmat päät ovat samalla suoralla: leikkaus on täsmälleen käyrällä
        summa[a, b] += np.where(tarkka, JYRKKYYS * (fp - 0.5), yli * t / (1.0 - t))
        n[a, b] += 1
    ranta = n > 0
    uusi[ranta] = pinta[ranta] - np.clip(summa[ranta] / n[ranta], MIN_DEPTH, DEPTH)
    uusi = np.where(vesi & kahluu, np.maximum(uusi, pinta - KAHLUU), uusi)
    q = np.nonzero((np.abs(uusi - h) > 0.005).ravel())[0]
    return q.astype("<u4"), (uusi - h).ravel()[q].astype("<f4")


def lisaa(polku):
    b = open(polku, "rb").read()
    nx, nz = struct.unpack("<II", b[:8])
    h = np.frombuffer(b, "<f4", nx * nz, 20).reshape(nz, nx)
    codes = np.frombuffer(b, "u1", nx * nz, 20 + 4 * nx * nz).reshape(nz, nx)
    kauko = 20 + 5 * nx * nz
    fnx, fnz = struct.unpack("<II", b[kauko:kauko + 8])
    loppu = kauko + 20 + 4 * fnx * fnz
    assert b[loppu:loppu + 4] in (b"", TUNNUS), "tuntematon osa tiedoston lopussa: " + polku
    x0, z0, cell = struct.unpack("<fff", b[8:20])
    tie = json.load(open(os.path.join(os.path.dirname(polku), "tie.json")))
    q, d = nostot(h, codes, suojatut(h, x0, z0, cell, tie), kahluualue(h, x0, z0, cell, tie))
    with open(polku, "wb") as fh:
        fh.write(b[:loppu] + TUNNUS + struct.pack("<I", len(q)) + q.tobytes() + d.tobytes())
    print("%s: %d vesipistettä ylös (enintään %.2f m), %d rantapistettä alas (enintään %.2f m, mediaani %.2f)" % (os.path.relpath(polku, ROOT),
          (d > 0).sum(), d.max(), (d < 0).sum(), -d.min(), -np.median(d[d < 0])))


if __name__ == "__main__":
    for p in sys.argv[1:] or [os.path.join(ROOT, "assets", "vaala", a, "maasto.bin") for a in ("yksi", "neittava")]:
        lisaa(p)
