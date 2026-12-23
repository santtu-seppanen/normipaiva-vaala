#!/usr/bin/env python3
"""Vanhojen hahmojen iho (skin_m_old.jpg, skin_f_old.jpg) MakeHumanin vanhasta ihosta (CC0, 2048 px): luo_hahmot.py:n
1024 px:n pienennös pyyhkii rypyt pois, joten vanhat saavat täyden tarkkuuden ja

- kasvojen, kaulan ja käsien rypyt syvemmiksi (paikallinen kontrasti kahdessa koossa: hienot juonteet ja poimut),
- piirretyt poimut, joita valokuvassa ei ole tarpeeksi: otsan vaakarypyt, harakanvarpaat, huulirypyt ja kaulan poimut,
- maksaläiskiä otsalle, ohimoille, päälaelle, kämmenselkiin ja kyynärvarsiin sekä punertavat posket ja nenän,
- päänahan tumma sänki harvaksi ja harmaaksi (näkyy harvan tukan läpi ja kaljulta päälaelta).

Kasvot ovat ihossa kyljellään: otsa vasemmalla (x 1640), leuka oikealla (x 1960), keskiviiva y = 1054.

    python3 -I tools/blender/vanha_iho.py <MPFB:n data-kansio> [ulos-kansio]
Aja luo_hahmot.py:n jälkeen (se kirjoittaa samat tiedostot 1024 px:n kokoisina)."""
import os
import sys
from multiprocessing import Pool

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter as gauss, maximum_filter

N = 2048
KESKI = 1054.0  # kasvojen keskiviiva (y)
data = sys.argv[1]
ulos = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/characters/mpfb/tex")
Y, X = np.mgrid[0:N, 0:N].astype(np.float32)


def pehmea(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def soikio(cx, cy, rx, ry, reuna=0.35):
    d = np.sqrt(((X - cx) / rx) ** 2 + ((Y - cy) / ry) ** 2)
    return 1.0 - pehmea(1.0 - reuna, 1.0 + reuna, d)


def poimu(kuva, pts, lev, syv):
    """Poimu murtoviivana (x, y): tumma pohja ja vaalea reuna alapuolella (valo ylhäältä). Ohenee päistä."""
    x0, x1 = max(0, int(min(p[0] for p in pts) - 5 * lev)), min(N, int(max(p[0] for p in pts) + 5 * lev))
    y0, y1 = max(0, int(min(p[1] for p in pts) - 5 * lev)), min(N, int(max(p[1] for p in pts) + 5 * lev))
    xs, ys = X[y0:y1, x0:x1], Y[y0:y1, x0:x1]
    paras, puoli, u = np.full(xs.shape, 1e9, np.float32), np.zeros(xs.shape, np.float32), np.zeros(xs.shape, np.float32)
    n = len(pts) - 1
    for i in range(n):
        a, b = np.array(pts[i], np.float32), np.array(pts[i + 1], np.float32)
        ab = b - a
        t = np.clip(((xs - a[0]) * ab[0] + (ys - a[1]) * ab[1]) / max(float(ab @ ab), 1e-6), 0, 1)
        dx, dy = xs - a[0] - ab[0] * t, ys - a[1] - ab[1] * t
        d = np.sqrt(dx * dx + dy * dy)
        m = d < paras
        paras[m], puoli[m], u[m] = d[m], dx[m], ((i + t) / n)[m]  # +x = leukaan päin = poimun alareuna
    h = np.clip(np.sin(np.pi * np.clip(u, 0.0, 1.0)), 0, 1) ** 0.6
    ura = np.exp(-(paras / lev) ** 2)
    reuna = np.exp(-((paras - 2.2 * lev) / (1.3 * lev)) ** 2) * (puoli > 0)
    kuva[y0:y1, x0:x1] += h * (-syv * ura + 0.45 * syv * reuna)


def kaari(rng, x, y0, y1, notko, n=14, tarina=2.0):
    """Lähes suora poimu kasvojen poikki (vakio x), notko = keskikohta otsaa kohti, tarina = käden värinä (px)."""
    ys = np.linspace(y0, y1, n)
    w = np.cumsum(rng.normal(0, tarina, n))
    w -= np.linspace(w[0], w[-1], n)
    return [(x - notko * (1 - ((y - (y0 + y1) / 2) / ((y1 - y0) / 2)) ** 2) + d, y) for y, d in zip(ys, w)]


def rypyt(rng, nainen):
    r = np.zeros((N, N), np.float32)
    # Otsan vaakarypyt: neljä, eivät koko leveydeltä.
    for x, a, s in ((1652, 118, 0.10), (1676, 132, 0.15), (1699, 126, 0.17), (1720, 96, 0.12)):
        poimu(r, kaari(rng, x, KESKI - a + rng.normal(0, 10), KESKI + a + rng.normal(0, 10), 7), 2.3, s)
    for p in (-1, 1):
        # Kulmien väli (pystyrypyt), harakanvarpaat silmän ulkokulmasta, alaluomen poimut.
        poimu(r, [(1700, KESKI + p * 13), (1722, KESKI + p * 11), (1744, KESKI + p * 15)], 2.2, 0.16)
        sx, sy = 1764.0, KESKI + p * 124.0  # silmän ulkokulma
        for k, (ax, l) in enumerate(((-30, 50), (-12, 62), (6, 66), (24, 60), (40, 50))):
            poimu(r, [(sx + ax * 0.12, sy), (sx + ax * 0.55, sy + p * l * 0.55), (sx + ax, sy + p * l)], 1.7, 0.13)
        for k, (dx, a) in enumerate(((20, 0.10), (31, 0.13))):
            poimu(r, [(1768 + dx * 0.6, KESKI + p * 48), (1770 + dx, KESKI + p * 78), (1764 + dx, KESKI + p * 110)], 2.0, a)
        # Nenästä suupieleen ja suupielestä leukaan, posken pystypoimut.
        poimu(r, [(1806, KESKI + p * 42), (1836, KESKI + p * 60), (1866, KESKI + p * 72), (1890, KESKI + p * 74)], 3.4, 0.17)
        poimu(r, [(1884, KESKI + p * 58), (1908, KESKI + p * 64), (1934, KESKI + p * 58)], 2.8, 0.17)
        for k in range(3):
            y = KESKI + p * (98 + 20 * k)
            poimu(r, [(1838 + 8 * k, y), (1872 + 6 * k, y + p * 5), (1908, y - p * 2)], 2.0, 0.07)
    # Huulirypyt säteittäin suun ympärillä (ylähuuli x ~ 1862, alahuuli ~ 1896), naisilla selvemmät.
    for y in np.linspace(-40, 40, 11):
        d = rng.normal(0, 2.0)
        poimu(r, [(1838 + abs(y) * 0.12, KESKI + y * 1.2 + d), (1861, KESKI + y + d)], 1.5, 0.12 if nainen else 0.08)
        if abs(y) < 34:
            poimu(r, [(1899, KESKI + y + d), (1914, KESKI + y * 1.15 + d)], 1.5, 0.07)
    return r


def laiskat(rng, alueet):
    m = np.zeros((N, N), np.float32)
    for (x0, y0, x1, y1), n, (r0, r1) in alueet:
        for _ in range(n):
            x, y, r = rng.uniform(x0, x1), rng.uniform(y0, y1), rng.uniform(r0, r1)
            ry, v, k = r * rng.uniform(0.65, 1.3), rng.uniform(0.3, 0.8), int(2 * r) + 4
            s = np.s_[max(0, int(y) - k):int(y) + k, max(0, int(x) - k):int(x) + k]
            d = np.sqrt(((X[s] - x) / r) ** 2 + ((Y[s] - y) / ry) ** 2)
            m[s] = np.maximum(m[s], (1.0 - pehmea(0.45, 1.5, d)) * v)
    return m * (0.75 + 0.5 * gauss(rng.random((N, N)).astype(np.float32), 2.0) - 0.1)


def tee(lahde, nimi, nainen):
    im = np.asarray(Image.open(lahde).convert("RGB"), np.float32) / 255.0
    rng = np.random.default_rng(7 if nainen else 11)
    lum = im @ np.array([0.3, 0.55, 0.15], np.float32)
    kasvot = soikio(1800, KESKI, 235, 330, 0.25)
    kaula = pehmea(1600, 1900, X) * pehmea(380, 520, Y) * (1 - pehmea(1580, 1720, Y)) * (1 - kasvot)
    kadet = pehmea(1640, 1720, Y) * pehmea(740, 800, X) * (1 - pehmea(1490, 1530, X))
    suu = soikio(1880, KESKI, 26, 62, 0.4)  # huulten kiiltoviivat eivät saa korostua
    # Päänahka: karvainen alue on ympäristöään tummempi (alue x 1300..1900).
    tumma = gauss(lum, 14)
    nahka = (1 - pehmea(0.52, 0.66, tumma)) * (X > 1290) * (Y > 340) * (Y < 1780) * (1 - pehmea(1905, 1930, X)) * (1 - soikio(1790, KESKI, 170, 235, 0.1))
    nahka *= 1 - soikio(1745, 760, 62, 58, 0.2) - soikio(1745, 1348, 62, 58, 0.2)  # korvakäytävien varjot eivät ole tukkaa
    # Alue ulottuu saarekkeen reunan yli (reunaan on maalattu tummat hiukset, jotka näkyisivät saumaviivana päälaella) ja
    # häipyy otsaan pehmeästi.
    nahka = np.clip(gauss(nahka.astype(np.float32), 5), 0, 1)
    reunat = maximum_filter(nahka[::4, ::4], 17).repeat(4, 0).repeat(4, 1) * (1 - pehmea(1540, 1600, X)) * (X > 1270)
    niska = maximum_filter(nahka[::4, ::4], 9).repeat(4, 0).repeat(4, 1) * (np.abs(Y - KESKI) > 420) * (1 - pehmea(1850, 1900, X))
    otsa = (1 - pehmea(1530, 1660, X)) * (np.abs(Y - KESKI) < 240) * (X > 1400)
    nahka = np.clip(gauss(np.maximum.reduce([nahka, reunat, niska, otsa]).astype(np.float32), 7), 0, 1)
    # Rypyt valokuvasta: hieno ja karkea paikallinen kontrasti, tummat uurteet enemmän kuin vaaleat harjanteet.
    hieno, karkea = lum - gauss(lum, 5), gauss(lum, 2.5) - gauss(lum, 17)
    voima = np.clip(kasvot * 1.0 + kaula * 0.7 + kadet * 0.9, 0, 1) * (1 - suu) * (1 - nahka)
    d = 0.9 * hieno + 2.0 * karkea
    d = np.where(d < 0, d * 1.25, d * 0.7) * voima
    d += rypyt(rng, nainen) * kasvot
    out = im * np.exp(0.95 * d)[..., None] ** np.array([0.85, 1.05, 1.15], np.float32)  # uurre punertavampi kuin pinta
    # Punertavat posket ja nenä, kellertävä yleissävy pois.
    puna = soikio(1822, KESKI - 118, 46, 58, 0.8) + soikio(1822, KESKI + 118, 46, 58, 0.8) + 1.2 * soikio(1822, KESKI, 26, 30, 0.7)
    out *= 1 - np.clip(puna, 0, 1.2)[..., None] * np.array([0.0, 0.055, 0.05], np.float32)
    # Päänahka: ihon väri, harva harmaa sänki.
    iho = np.median(im[(np.abs(Y - KESKI) < 110) & (X > 1650) & (X < 1715)], axis=0)  # otsan sävy: raja otsaan ei näy
    sanki = np.clip((lum - gauss(lum, 9)) * 0.45, -0.045, 0.07)
    sanki *= 1 - maximum_filter((np.abs(im - im[3, 3]).max(-1) < 0.012)[::4, ::4].astype(np.float32), 13).repeat(4, 0).repeat(4, 1)  # ei saarekkeen reunalla
    paa = iho * (1.0 + sanki)[..., None] * (np.array([0.97, 0.96, 0.96], np.float32))
    out = out * (1 - nahka[..., None]) + paa * nahka[..., None]
    # Maksaläiskät: otsa ja ohimot, päälaki, kämmenselät, kyynärvarret.
    alueet = [((1560, 860, 1690, 1250), 13, (4, 11)), ((1660, 830, 1850, 900), 8, (4, 9)), ((1660, 1210, 1850, 1280), 8, (4, 9)),
              ((1330, 480, 1560, 1640), 26, (5, 15)), ((760, 1660, 1500, 1980), 60, (3, 8)), ((20, 300, 420, 480), 16, (4, 9)), ((1100, 300, 1500, 480), 16, (4, 9))]
    l = laiskat(rng, alueet) * (0.8 if nainen else 1.0)
    out *= 1 - l[..., None] * np.array([0.22, 0.34, 0.40], np.float32)
    kuva = Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8))
    p = os.path.join(ulos, nimi)
    kuva.save(p, quality=88, subsampling=0)
    print(p, kuva.size, "%.0f kt" % (os.path.getsize(p) / 1e3))


def aja(sukup):
    tee(os.path.join(data, "skins/old_caucasian_%s/old_lightskinned_%s_diffuse.png" % (sukup, sukup)), "skin_%s_old.jpg" % sukup[0], sukup == "female")


if __name__ == "__main__":
    with Pool(2) as pool:
        pool.map(aja, ("male", "female"))
