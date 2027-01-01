#!/usr/bin/env python3
"""Puiden oksakuvat (assets/puut/oksat.png) ja kaarnat (assets/puut/kaarna_*.jpg) CC0-tekstuureista.

Käyttö: python3 -I tools/luonto/oksat.py <lähdekansio> <kohdekansio>
Lähdekansiossa (nimet kuten latauksessa): pine_tree_01__twig_diff.jpg, pine_tree_01__twig_alpha.png, fir_tree_01__twig_diff.jpg,
fir_tree_01__twig_alpha.png, pine_bark__Diffuse.jpg, bark_brown_02__Diffuse.jpg (Poly Haven) ja LeafSet024_1K-JPG_Color.jpg,
LeafSet024_1K-JPG_Opacity.jpg (ambientCG). Lisenssi CC0, ks. docs/tekijanoikeudet.md.

Atlas 1024 x 1024: vasen ylä = männyn oksa, oikea ylä = kuusen oksa (kaksi päällekkäin), vasen ala = koivun riippuva
oksa, oikea ala = haavan ja pensaan lehvä. Oksan tyvi on ruudun vasemmassa reunassa, koivulla ylhäällä.
"""
import math
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

R = 512  # ruudun sivu
Y = 2  # ylinäytteistys


def lue(diff, alfa):
    d = Image.open(diff).convert("RGB")
    d.putalpha(Image.open(alfa).convert("L").resize(d.size))
    return d


def irti(kuva, laatikko):
    """Yksi oksa atlaksesta: suurin yhtenäinen alue laatikossa, reunan väri sisältä (ei taustan ruskeaa)."""
    p = kuva.crop(laatikko)
    a = np.array(p)
    lab, n = ndimage.label(a[..., 3] > 90, structure=np.ones((3, 3)))
    koot = ndimage.sum(a[..., 3] > 90, lab, range(1, n + 1))
    a[..., 3] = np.where(lab == 1 + int(np.argmax(koot)), a[..., 3], 0)
    ys, xs = np.nonzero(a[..., 3])
    return Image.fromarray(a[ys.min():ys.max() + 1, xs.min():xs.max() + 1])


def savy(kuva, kerroin, kylla=1.0):
    a = np.array(kuva).astype(np.float32)
    harmaa = a[..., :3].mean(axis=2, keepdims=True)
    a[..., :3] = np.clip((harmaa + (a[..., :3] - harmaa) * kylla) * np.array(kerroin, np.float32), 0, 255)
    return Image.fromarray(a.astype(np.uint8))


def lisaa(pohja, osa, tyvi, kulma, pituus, tumma=1.0, leveys=1.0):
    """Osa (tyvi alareunan keskellä, kärki ylös) pohjalle: tyvi pisteeseen, kärki kulmaan (rad, 0 = oikealle, + = alas)."""
    k = pituus / osa.height
    o = osa.resize((max(1, int(osa.width * k * leveys)), max(1, int(pituus))), Image.LANCZOS)
    if tumma != 1.0:
        o = savy(o, (tumma, tumma, tumma))
    iso = Image.new("RGBA", (int(pituus * 2.4),) * 2)
    c = iso.width // 2
    iso.alpha_composite(o, (c - o.width // 2, c - o.height))
    iso = iso.rotate(-math.degrees(kulma) - 90.0, Image.BICUBIC, center=(c, c))
    x, y = int(tyvi[0]) - c, int(tyvi[1]) - c
    sx, sy = max(0, -x), max(0, -y)
    ala = iso.crop((sx, sy, min(iso.width, pohja.width - x), min(iso.height, pohja.height - y)))
    if ala.width > 0 and ala.height > 0:
        pohja.alpha_composite(ala, (max(0, x), max(0, y)))


def varsi(pohja, pisteet, w0, w1, vari):
    d = ImageDraw.Draw(pohja)
    for i in range(len(pisteet) - 1):
        t = i / max(1, len(pisteet) - 1)
        w = w0 + (w1 - w0) * t
        d.line([pisteet[i], pisteet[i + 1]], fill=vari + (255,), width=max(1, round(w)))


def kaari(a, b, kupu, n=24):
    out = []
    for i in range(n + 1):
        t = i / n
        out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t + math.sin(math.pi * t) * kupu))
    return out


def reuna(kuva):
    """Läpinäkyvien pisteiden väri lähimmästä näkyvästä: pienennys (mipmap) ei vedä lehtien reunaa mustaksi."""
    a = np.array(kuva)
    i = ndimage.distance_transform_edt(a[..., 3] < 128, return_distances=False, return_indices=True)
    a[..., :3] = a[i[0], i[1], :3]
    return Image.fromarray(a)


def manty(rng, oksat):
    n = R * Y
    k = Image.new("RGBA", (n, n))
    ruskea = (112, 84, 62)
    paa = kaari((0, n * 0.55), (n * 0.70, n * 0.47), -n * 0.04)
    varsi(k, paa, 15, 5, ruskea)
    versot = []
    for i, t in enumerate([0.34, 0.46, 0.56, 0.66, 0.76, 0.86, 0.95]):
        p = paa[int(t * (len(paa) - 1))]
        s = -1 if i % 2 else 1
        kul = s * rng.uniform(0.55, 1.05) * (1.15 - t * 0.35)
        l = n * rng.uniform(0.16, 0.25) * (1.1 - 0.3 * t)
        q = (p[0] + math.cos(kul) * l, p[1] + math.sin(kul) * l)
        varsi(k, kaari(p, q, -s * l * 0.06, 8), 6, 4, ruskea)
        versot.append((q, kul))
        versot.append(((p[0] + math.cos(kul) * l * 0.55, p[1] + math.sin(kul) * l * 0.55), kul + s * 0.5))
        versot.append(((p[0] + math.cos(kul) * l * 0.6, p[1] + math.sin(kul) * l * 0.6), kul - s * 0.6))
    versot.append((paa[-1], -0.1))
    versot.append((paa[-4], 0.5))
    versot.append((paa[-4], -0.7))
    for kerros, tumma in ((0, 0.62), (1, 0.85), (2, 1.05)):  # alimmat tupsut tummemmiksi: syvyyttä yhteen korttiin
        for q, kul in versot:
            for _ in range(2 if kerros < 2 else 1):
                o = rng.choice(oksat)
                b = (q[0] + rng.uniform(-14, 14), q[1] + rng.uniform(-14, 14))
                lisaa(k, o, b, kul + rng.uniform(-0.75, 0.75), n * rng.uniform(0.13, 0.185), tumma * rng.uniform(0.9, 1.1), 1.15)
    return k


def kuusi(rng, oksat):
    k = Image.new("RGBA", (R * Y, R * Y // 2))
    w, h = k.size
    paa = kaari((0, h * 0.40), (w * 0.93, h * 0.56), h * 0.07)
    varsi(k, paa, 12, 4, (92, 70, 52))
    for kerros, tumma in ((0, 0.6), (1, 0.98)):
        for i in range(17):
            t = 0.05 + 0.90 * i / 16
            p = paa[int(t * (len(paa) - 1))]
            l = h * (0.52 - 0.26 * t) * rng.uniform(0.85, 1.12)
            for s in (-1, 1):
                kul = s * rng.uniform(0.70, 1.02) + 0.06
                lisaa(k, rng.choice(oksat), p, kul, l * (0.92 if s < 0 else 1.06), tumma * rng.uniform(0.88, 1.12), 1.1)
    lisaa(k, oksat[0], paa[-3], 0.1, h * 0.34, 1.1)
    return k


def lehvat(rng, lehdet, riippuva):
    n = R * Y
    k = Image.new("RGBA", (n, n))
    ruskea = (78, 58, 48)
    versot = []
    if riippuva:  # koivu: ohuet versot valuvat alas ylhäältä keskeltä
        for i in range(19):
            x0 = n * rng.uniform(0.30, 0.70)
            y0 = n * rng.uniform(0.02, 0.24)
            x1 = x0 + (x0 - n / 2) * rng.uniform(0.6, 1.5) + rng.uniform(-40, 40)
            y1 = min(n * 0.96, y0 + n * rng.uniform(0.38, 0.74))
            versot.append(kaari((x0, y0), (x1, y1), 0, 30))
            versot[-1] = [(p[0] + math.sin(j / 30 * math.pi) * (x1 - x0) * 0.35, p[1]) for j, p in enumerate(versot[-1])]
        varsi(k, kaari((n * 0.28, n * 0.16), (n * 0.72, n * 0.13), -n * 0.05), 8, 5, ruskea)
        koko = n * 0.056
    else:
        for i in range(12):
            kul = -math.pi / 2 + rng.uniform(-1.35, 1.35)
            l = n * rng.uniform(0.32, 0.47) * (1.0 if abs(kul + math.pi / 2) < 0.8 else 0.85)
            a = (n * 0.5 + rng.uniform(-60, 60), n * 0.66 + rng.uniform(-60, 40))
            versot.append(kaari(a, (a[0] + math.cos(kul) * l, max(n * 0.05, a[1] + math.sin(kul) * l)), rng.uniform(-30, 30), 30))
        for i in range(5):
            kul = rng.uniform(0.2, 2.9)
            a = (n * 0.5 + rng.uniform(-60, 60), n * 0.62)
            versot.append(kaari(a, (a[0] + math.cos(kul) * n * 0.3, a[1] + math.sin(kul) * n * 0.27), 0, 30))
        koko = n * 0.066
    for kerros, tumma in ((0, 0.55), (1, 0.8), (2, 1.05)):
        for v in versot:
            varsi(k, v, 4, 2, ruskea)
            for j in range(3 + kerros, len(v), 3):
                p = v[j]
                s = -1 if (j // 3 + kerros) % 2 else 1
                suunta = math.atan2(v[j][1] - v[j - 1][1], v[j][0] - v[j - 1][0])
                kul = suunta + s * rng.uniform(0.5, 1.3) if not riippuva else math.pi / 2 + s * rng.uniform(0.2, 1.2)
                lisaa(k, rng.choice(lehdet), (p[0] + rng.uniform(-10, 10), p[1] + rng.uniform(-10, 10)), kul,
                      koko * rng.uniform(0.75, 1.2), tumma * rng.uniform(0.82, 1.15), rng.uniform(0.55, 1.0))
    return k


def tuohi(rng, n=512):
    """Koivun tuohi: vaalea pinta, ohuet vaakajuovat, tummia oksanarpia ja repeämiä. Saumaton vaakaan ja pystyyn."""
    r = np.random.default_rng(5)

    def kohina(sx, sy):
        a = r.standard_normal((n, n))
        a = ndimage.gaussian_filter(a, (sy, sx), mode="wrap")
        return (a - a.min()) / (a.max() - a.min())

    iso = kohina(60, 40)
    juova = kohina(26, 1.6)
    hieno = kohina(5, 1.0)
    c = np.empty((n, n, 3), np.float32)
    c[:] = (222, 217, 206)
    c *= (0.86 + 0.20 * iso + 0.10 * (juova - 0.5) + 0.07 * (hieno - 0.5))[..., None]
    c[..., 2] *= 1.0 - 0.05 * iso
    c[..., 0] *= 1.0 + 0.03 * (juova - 0.5)
    k = Image.fromarray(np.clip(c, 0, 255).astype(np.uint8))
    maski = Image.new("L", (n * 3, n * 3), 0)
    d = ImageDraw.Draw(maski)
    for _ in range(170):  # ilmahuokoset: lyhyitä vaakaviiruja
        x, y, l = rng.uniform(0, n), rng.uniform(0, n), rng.uniform(5, 34)
        for ox in (0, n, 2 * n):
            for oy in (0, n, 2 * n):
                d.line([(x + ox - l / 2, y + oy), (x + ox + l / 2, y + oy + rng.uniform(-0.6, 0.6))], fill=rng.randint(110, 200), width=rng.choice((1, 1, 2, 3)))
    for _ in range(11):  # oksanarvet: kärjellään oleva tumma kaari ja repeämä
        x, y, l = rng.uniform(0, n), rng.uniform(0, n), rng.uniform(26, 58)
        h = l * rng.uniform(0.35, 0.6)
        pts = [(-l, h * 0.7), (-l * 0.5, h * 0.05), (0, -h * 0.35), (l * 0.5, h * 0.05), (l, h * 0.75), (l * 0.4, h * 0.45), (0, h * 0.75), (-l * 0.45, h * 0.4)]
        pts = [(a + rng.uniform(-4, 4), b + rng.uniform(-3, 3)) for a, b in pts]
        for ox in (0, n, 2 * n):
            for oy in (0, n, 2 * n):
                d.polygon([(x + ox + a, y + oy + b) for a, b in pts], fill=235)
    m = np.array(maski.filter(ImageFilter.GaussianBlur(1.6)).crop((n, n, 2 * n, 2 * n))).astype(np.float32) / 255.0
    # Rosoinen reuna: maskia siirretään kohinalla ja kynnys vaihtelee, joten arvet eivät ole siistejä monikulmioita.
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    m = ndimage.map_coordinates(m, [yy + 26 * (kohina(7, 5) - 0.5), xx + 40 * (kohina(5, 9) - 0.5)], order=1, mode="wrap")
    m = np.clip((m - 0.16 - 0.34 * kohina(4, 2)) * 3.2, 0, 1) * (0.72 + 0.28 * hieno)
    a = np.array(k).astype(np.float32)
    a = a * (1 - m[..., None]) + np.array((44, 40, 38), np.float32) * (0.7 + 0.6 * hieno[..., None]) * m[..., None]
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def main(src, dst):
    rng = random.Random(12)
    pk = lue(f"{src}/pine_tree_01__twig_diff.jpg", f"{src}/pine_tree_01__twig_alpha.png")
    fk = lue(f"{src}/fir_tree_01__twig_diff.jpg", f"{src}/fir_tree_01__twig_alpha.png")
    lk = lue(f"{src}/LeafSet024_1K-JPG_Color.jpg", f"{src}/LeafSet024_1K-JPG_Opacity.jpg")
    vino = irti(pk, (670, 340, 970, 535)).rotate(-68, Image.BICUBIC, expand=True)
    mantyoksat = [savy(o, (1.12, 1.44, 1.22), 0.72) for o in (irti(pk, (30, 30, 230, 460)), vino.crop(vino.getbbox()))]
    kuusioksat = [savy(irti(fk, b), (1.42, 1.5, 1.25), 1.1) for b in ((320, 405, 660, 800), (655, 460, 975, 850), (670, 40, 965, 385), (195, 40, 430, 325))]
    lehdet = [irti(lk, (int(x * 341) + 8, int(y * 341) + 4, int(x * 341) + 336, int(y * 341) + 338)) for y in range(2) for x in range(3)]
    atlas = Image.new("RGBA", (R * 2, R * 2))
    atlas.paste(manty(rng, mantyoksat).resize((R, R), Image.LANCZOS), (0, 0))
    for i in range(2):
        atlas.paste(kuusi(rng, kuusioksat).resize((R, R // 2), Image.LANCZOS), (R, i * R // 2))
    atlas.paste(lehvat(rng, [savy(o, (1.02, 0.98, 0.85), 0.92) for o in lehdet], True).resize((R, R), Image.LANCZOS), (0, R))
    atlas.paste(lehvat(rng, [savy(o, (0.95, 0.98, 0.95), 0.85) for o in lehdet], False).resize((R, R), Image.LANCZOS), (R, R))
    # Yksiväriset laikut ruutujen kulmissa: ohuiden oksien kuori (scripts/foliage.gd LAIKKU_*).
    d = ImageDraw.Draw(atlas)
    d.rectangle((R - 28, 2 * R - 28, R - 1, 2 * R - 1), fill=(84, 64, 54, 255))
    reuna(atlas).save(f"{dst}/oksat.png", optimize=True)
    for nimi, tied, ker, kyl in (("manty", "pine_bark__Diffuse.jpg", (1.18, 1.14, 1.12), 0.8), ("kuusi", "bark_brown_02__Diffuse.jpg", (1.05, 1.0, 0.98), 0.75)):
        savy(Image.open(f"{src}/{tied}").convert("RGB").resize((512, 512), Image.LANCZOS), ker, kyl).save(f"{dst}/kaarna_{nimi}.jpg", quality=88)
    tuohi(rng).save(f"{dst}/kaarna_koivu.jpg", quality=88)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
