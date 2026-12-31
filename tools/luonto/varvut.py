#!/usr/bin/env python3
"""Metsän aluskasvillisuuden kuvakartta assets/luonto/varvut.webp (1024 x 1024, RGBA).

Lähteet Poly Haven (CC0), 1k PNG: shrub_01 (lehdet), grass_medium_01 (heinätuppaat), fern_02 (saniaisen lehdet).
Mustikka, puolukka ja kanerva kootaan tässä: varret piirretään ja lehdet otetaan valokuvasta oikean kokoisina.

Käyttö: python3 -I tools/luonto/varvut.py <kansio, jossa <malli>_diffuse.png ja <malli>_alpha.png> assets/luonto/varvut.webp

Ruudut (512 x 256 = 0,8 x 0,4 m, tyvi alareunassa): rivi 0 mustikka A, mustikka B; rivi 1 puolukka, heinä A;
rivi 2 heinä B, kanerva; rivi 3 saniaisen lehdet vaakaan (512 x 128, tyvi vasemmalla): neljä lehteä.
"""
import math
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

LAHDE, ULOS = sys.argv[1], sys.argv[2]
SS = 3  # ylinäytteistys
W, H = 512, 256
PXM = 640.0 * SS  # pikseliä metrissä


def kuva(nimi):
    d = Image.open(f"{LAHDE}/{nimi}_diffuse.png").convert("RGB")
    a = Image.open(f"{LAHDE}/{nimi}_alpha.png")
    a = np.asarray(a).astype(float)
    if a.ndim == 3:
        a = a[..., 0]
    a = a / (65535.0 if a.max() > 255 else 255.0)
    return np.asarray(d.resize((1024, 1024), Image.LANCZOS)).astype(float) / 255.0, np.asarray(
        Image.fromarray((a * 255).astype("uint8")).resize((1024, 1024), Image.LANCZOS)).astype(float) / 255.0


def lehtikuvat():
    """Lehdet pystyyn (kanta alhaalla, kärki ylhäällä) 96 x 96: väri valokuvasta, muoto omasta ääriviivasta."""
    d, _ = kuva("shrub_01")
    ulos = []
    for kx, ky, tx, ty, hw in [(576, 24, 588, 318, 118), (352, 424, 370, 706, 128), (872, 412, 832, 692, 108), (806, 138, 848, 330, 66)]:
        n = 96
        v, u = np.mgrid[0:n, 0:n] / (n - 1.0)
        ax, ay = tx - kx, ty - ky
        L = math.hypot(ax, ay)
        sx, sy = -ay / L, ax / L
        s = (u - 0.5) * 2.0
        X = np.clip(kx + ax * v - sx * s * hw, 0, 1023).astype(int)
        Y = np.clip(ky + ay * v - sy * s * hw, 0, 1023).astype(int)
        ulos.append(d[Y, X])
    return ulos


LEHDET = lehtikuvat()


def lehti(pituus, leveys, pyorea, savy, kulma, litistys, kiilto=0.0):
    """Yksi lehti valmiina liitettäväksi: (RGBA, kannan paikka kuvassa)."""
    n = 96
    base = LEHDET[random.randrange(len(LEHDET))]
    v, u = np.mgrid[0:n, 0:n] / (n - 1.0)  # v = 0 kärki, 1 kanta
    t = 1.0 - v
    muoto = np.sin(np.pi * np.clip(t, 0, 1) ** (0.72 if not pyorea else 0.95)) ** (0.8 if not pyorea else 0.55)
    s = np.abs(u - 0.5) * 2.0
    maski = np.clip((muoto * 0.96 - s) * 14.0, 0, 1) * (t > 0.015) * (t < 0.985)
    lum = base.mean(axis=2, keepdims=True)
    vari = np.array(savy).reshape(1, 1, 3) * (0.55 + 0.9 * lum / max(lum.mean(), 1e-3) * 0.5)
    vari = vari * (1.0 - 0.16 * (s < 0.05)[..., None])
    if kiilto:
        vari = vari + kiilto * np.clip(1.0 - np.abs(s - 0.35) * 5.0, 0, 1)[..., None] * (u[..., None] < 0.5)
    im = Image.fromarray((np.dstack([np.clip(vari, 0, 1), maski]) * 255).astype("uint8"), "RGBA")
    w = max(3, int(pituus * leveys * litistys * PXM))
    h = max(4, int(pituus * PXM))
    im = im.resize((w, h), Image.LANCZOS)
    iso = Image.new("RGBA", (h * 2 + 4, h * 2 + 4), tuple(int(c * 255) for c in savy) + (0,))
    iso.paste(im, (h + 2 - w // 2, 2))
    return iso.rotate(kulma, Image.BICUBIC), (h + 2, h + 2)


def ruutu():
    return Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))


def varpu(im, x, h, kallistus, laji, valo):
    """Yksi varpu tyvestä x (m, keskeltä) ylös: kulmikas varsi, vuorottelevat lehdet, sivuhaarat."""
    dr = ImageDraw.Draw(im)
    haarat = [(x, 0.0, kallistus, h, 0)]
    lehdet = []
    while haarat:
        bx, by, k, pit, taso = haarat.pop()
        n = max(3, int(pit / 0.022))
        px, py, a = bx, by, k
        for i in range(n):
            a += random.uniform(-0.28, 0.28) + (0.05 if i % 2 else -0.05)
            a = max(-1.25, min(1.25, a))
            qx, qy = px + math.sin(a) * pit / n, py + math.cos(a) * pit / n
            c = {"mustikka": (0.33, 0.44, 0.15), "puolukka": (0.36, 0.24, 0.14)}[laji]
            m = valo * (0.55 + 0.45 * min(1.0, qy / 0.18))
            dr.line([(W * SS / 2 + px * PXM, H * SS - py * PXM), (W * SS / 2 + qx * PXM, H * SS - qy * PXM)],
                    fill=tuple(int(255 * v * m) for v in c) + (255,), width=max(2, int((0.0032 - 0.0012 * taso) * PXM)))
            t = (i + 1) / n
            if t > (0.28 if taso == 0 else 0.1):
                puoli = 1 if i % 2 else -1
                lehdet.append((qx, qy, a + puoli * random.uniform(0.5, 1.35), m))
                if laji == "puolukka":
                    lehdet.append((qx, qy, a - puoli * random.uniform(0.5, 1.35), m))
            if taso == 0 and 0.25 < t < 0.8 and random.random() < (0.5 if laji == "mustikka" else 0.25):
                haarat.append((qx, qy, a + random.choice([-1, 1]) * random.uniform(0.35, 0.8), pit * random.uniform(0.35, 0.55), 1))
            px, py = qx, qy
        lehdet.append((px, py, a, valo))
    random.shuffle(lehdet)
    for lx, ly, a, m in lehdet:
        if laji == "mustikka":
            savy = np.array([0.37, 0.48, 0.20]) * random.uniform(0.75, 1.2) + np.array([0.12, 0.05, 0.0]) * random.random() ** 3
            sprite, kanta = lehti(random.uniform(0.017, 0.028), 0.62, False, savy * m, -math.degrees(a), random.uniform(0.35, 1.0))
        else:
            savy = np.array([0.30, 0.41, 0.19]) * random.uniform(0.75, 1.3)
            sprite, kanta = lehti(random.uniform(0.014, 0.022), 0.58, True, savy * m, -math.degrees(a), random.uniform(0.5, 1.0), 0.10)
        im.alpha_composite(sprite, (max(0, int(W * SS / 2 + lx * PXM - kanta[0])), max(0, min(H * SS - 1, int(H * SS - ly * PXM - kanta[1])))))


def varvikko(laji, siemen, korkeus, n):
    random.seed(siemen)
    im = ruutu()
    for k in range(n):  # takimmaiset tummina ensin
        t = k / (n - 1.0)
        x = random.uniform(-0.29, 0.29)
        h = random.uniform(*korkeus) * (1.0 - 0.5 * (abs(x) / 0.3) ** 2)
        varpu(im, x, h, x * 1.3 + random.uniform(-0.3, 0.3), laji, 0.62 + 0.38 * t)
    return im


def kanerva(siemen):
    random.seed(siemen)
    im = ruutu()
    dr = ImageDraw.Draw(im)
    for k in range(85):
        t = k / 84.0
        x = random.uniform(-0.28, 0.28)
        h = random.uniform(0.14, 0.30) * (1.0 - 0.45 * (abs(x) / 0.3) ** 2)
        a = x * 1.6 + random.uniform(-0.25, 0.25)
        px, py = x, 0.0
        n = 16
        kukkii = random.random() < 0.4
        for i in range(n):
            a += random.uniform(-0.12, 0.12)
            qx, qy = px + math.sin(a) * h / n, py + math.cos(a) * h / n
            u = i / n
            m = (0.45 + 0.55 * t) * (0.5 + 0.5 * min(1.0, qy / 0.15))
            p = lambda ax, ay: (W * SS / 2 + ax * PXM, H * SS - ay * PXM)
            dr.line([p(px, py), p(qx, qy)], fill=tuple(int(255 * v * m) for v in (0.34, 0.24, 0.15)) + (255,), width=4)
            if u > 0.3:
                for s in (-1, 1):
                    c = (0.55, 0.36, 0.47) if kukkii and u > 0.62 else (0.36, 0.38, 0.20)
                    c = [v * m * random.uniform(0.75, 1.2) for v in c]
                    b = a + s * random.uniform(0.5, 1.0)
                    L = random.uniform(0.006, 0.012)
                    dr.line([p(qx, qy), p(qx + math.sin(b) * L, qy + math.cos(b) * L)], fill=tuple(int(255 * min(1, v)) for v in c) + (255,), width=6 if kukkii and u > 0.62 else 5)
            px, py = qx, qy
    return im


def heina(laatikko, vari):
    """Heinätuppaan valokuva ruutuun: tyvi alareunaan, leveys n. 80 %."""
    d, a = kuva("grass_medium_01")
    x0, y0, x1, y1 = laatikko
    osa = np.dstack([np.clip(d[y0:y1, x0:x1] * np.array(vari), 0, 1), a[y0:y1, x0:x1]])
    im = Image.fromarray((osa * 255).astype("uint8"), "RGBA")
    k = min(W * 0.9 / im.width, H * 0.92 / im.height)
    im = im.resize((int(im.width * k), int(im.height * k)), Image.LANCZOS)
    b = np.asarray(im).copy()  # viereisten kuvien palat pois reunoista ja sahalaitainen tyvi pehmeäksi
    n, m = b.shape[0], b.shape[1]
    b[: n // 3, : m // 6, 3] = 0
    b[-10:, :, 3] = (b[-10:, :, 3] * np.linspace(1.0, 0.0, 10)[:, None]).astype("uint8")
    im = Image.fromarray(b, "RGBA")
    o = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    o.paste(im, ((W - im.width) // 2, H - im.height))
    return o


def lehdykka(laatikko):
    """Saniaisen lehti vaakaan, tyvi vasemmalle: 512 x 64."""
    d, a = kuva("fern_02")
    x0, y0, x1, y1 = laatikko
    a = a.copy()
    im = Image.fromarray((np.dstack([np.clip(d[y0:y1, x0:x1] * np.array([1.45, 1.25, 1.35]), 0, 1), a[y0:y1, x0:x1]]) * 255).astype("uint8"), "RGBA")
    return im.rotate(-90, expand=True).resize((W, 128 - 8), Image.LANCZOS)


def levita(rgba):
    """Lehtien väri reunojen yli läpinäkyvään osaan, ettei pienennetyssä kuvassa näy tummaa reunusta."""
    a = np.asarray(rgba).astype(float)
    vari, alfa = a[..., :3].copy(), a[..., 3] / 255.0
    paino = (alfa > 0.5).astype(float)
    kerr = vari * paino[..., None]
    for r in (2, 4, 8, 16, 32):
        w = np.asarray(Image.fromarray((paino * 255).astype("uint8")).filter(ImageFilter.BoxBlur(r))).astype(float) / 255.0
        c = np.dstack([np.asarray(Image.fromarray(np.clip(kerr[..., i], 0, 255).astype("uint8")).filter(ImageFilter.BoxBlur(r))).astype(float) for i in range(3)])
        uusi = (paino < 0.5) & (w > 0.004)
        vari[uusi] = np.clip(c[uusi] / w[uusi][:, None], 0, 255)
        paino = np.maximum(paino, uusi.astype(float))
        kerr = vari * paino[..., None]
    keski = vari[paino > 0.5].mean(axis=0)
    vari[paino < 0.5] = keski
    return Image.fromarray(np.dstack([vari, alfa * 255.0]).astype("uint8"), "RGBA")


atlas = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
pieni = lambda im: im.resize((W, H), Image.LANCZOS)
atlas.paste(pieni(varvikko("mustikka", 11, (0.16, 0.31), 40)), (0, 0))
atlas.paste(pieni(varvikko("mustikka", 12, (0.13, 0.27), 38)), (512, 0))
atlas.paste(pieni(varvikko("puolukka", 13, (0.09, 0.17), 58)), (0, 256))
atlas.paste(heina((196, 762, 500, 908), (0.95, 0.98, 0.8)), (512, 256))
atlas.paste(heina((244, 918, 500, 1010), (1.1, 1.05, 0.8)), (0, 512))
atlas.paste(pieni(kanerva(15)), (512, 512))
for i, b in enumerate([(96, 100, 256, 990), (318, 14, 480, 790), (1000 - 270, 100, 900, 900), (520, 512, 650, 990)]):
    atlas.paste(lehdykka(b), ((i % 2) * 512, 768 + (i // 2) * 128 + 4))
atlas = levita(atlas)
atlas.save(ULOS, quality=82, alpha_quality=80, method=6)
print("OK", ULOS, atlas.size)
