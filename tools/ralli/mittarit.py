#!/usr/bin/env python3
"""Rallin ohjaamon mittaristot, soittimen etulevy, säätimet, puulista ja tuoksukuusi yhteen kuvaan (assets/ralli/mittarit.png).

Käyttö: python3 -I tools/ralli/mittarit.py assets/ralli/mittarit.png
Piirretty itse esikuvien mukaan (docs/tekijanoikeudet.md): Lada 2105/2107:n mittaristo korjausoppaan kuvasta, Volvo 240 (1993) ja
Saab 900 (1984) valokuvista. Ei merkkejä eikä logoja. Liikkuvat neulat ovat verkkoja (scripts/ralli_ohjaamo.gd MITTARIT: samat
keskipisteet, säteet ja kulmat kuin tässä). Kulma 0 = ylös, + = myötäpäivään.
"""
import math
import sys

from PIL import Image, ImageDraw, ImageFont

S = 3  # piirretään kolminkertaisena ja pienennetään
W, H = 1024, 1536
FONTTI = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"

im = Image.new("RGB", (W * S, H * S), (14, 14, 15))
d = ImageDraw.Draw(im)


def f(koko):
    return ImageFont.truetype(FONTTI, int(koko * S))


def teksti(x, y, t, koko, vari):
    d.text((x * S, y * S), t, font=f(koko), fill=vari, anchor="mm")


def ympyra(x, y, r, taytto=None, viiva=None, paksu=1.0):
    d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=taytto, outline=viiva, width=max(1, int(paksu * S)))


def laatikko(x0, y0, x1, y1, taytto=None, viiva=None, paksu=1.0, r=0.0):
    d.rounded_rectangle([x0 * S, y0 * S, x1 * S, y1 * S], radius=r * S, fill=taytto, outline=viiva, width=max(1, int(paksu * S)))


def viiva(x0, y0, x1, y1, vari, paksu):
    d.line([x0 * S, y0 * S, x1 * S, y1 * S], fill=vari, width=max(1, int(paksu * S)))


def nap(x, y, r, a):
    return x + math.sin(math.radians(a)) * r, y - math.cos(math.radians(a)) * r


def kaari(x, y, r, a0, a1, vari, paksu):
    d.arc([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], a0 - 90, a1 - 90, fill=vari, width=max(1, int(paksu * S)))


def asteikko(x, y, r, a0, a1, arvot, valit, vari, koko, luku_r, pitka=12, lyhyt=7, paksu=3.0):
    """Asteikko: arvot = numerot tasavälein kulmasta a0 kulmaan a1, valit = väliviivoja numeroa kohden."""
    n = (len(arvot) - 1) * valit
    for i in range(n + 1):
        a = a0 + (a1 - a0) * i / n
        iso = i % valit == 0
        p, q = nap(x, y, r, a), nap(x, y, r - (pitka if iso else lyhyt), a)
        viiva(*p, *q, vari, paksu if iso else paksu * 0.55)
    for i, t in enumerate(arvot):
        if t != "":
            teksti(*nap(x, y, r * luku_r, a0 + (a1 - a0) * i / (len(arvot) - 1)), str(t), koko, vari)


def neula(x, y, r, a, vari, paksu=5):
    p, q = nap(x, y, r, a), nap(x, y, -r * 0.18, a)
    viiva(*q, *p, vari, paksu)
    ympyra(x, y, paksu * 1.7, (18, 18, 18))


VALKO, HARMAA, PUNA, VIHREA, KELTA, ORANSSI, SINI = (232, 232, 224), (120, 120, 118), (215, 40, 28), (60, 170, 80), (238, 196, 40), (245, 120, 25), (70, 120, 220)


def valo(x, y, w, h, vari, kuvio):
    laatikko(x - w / 2, y - h / 2, x + w / 2, y + h / 2, tuple(int(c * 0.28) + 8 for c in vari), (40, 40, 42), 1, 3)
    teksti(x, y, kuvio, h * 0.55, tuple(int(c * 0.75) for c in vari))


# --- Lada: harmaa pellin värinen taulu, kaksi isoa mittaria kromirenkain, merkkivalot välissä ja pienet mittarit laidoilla -------------
def lada(y0):
    laatikko(0, y0, 1023, y0 + 345, (30, 30, 31))
    laatikko(8, y0 + 8, 1015, y0 + 337, (22, 22, 23), (70, 70, 70), 2, 10)

    def rengas(x, y, r):
        ympyra(x, y, r + 13, (58, 58, 58))
        ympyra(x, y, r + 10, (168, 168, 165))
        ympyra(x, y, r + 5, (45, 45, 45))
        ympyra(x, y, r, (10, 10, 11))

    x, y = 300, y0 + 173
    rengas(x, y, 140)
    asteikko(x, y, 134, -126, 126, [0, 1, 2, 3, 4, 5, 6, 7, 8], 5, VALKO, 27, 0.74, 16, 9, 4)
    kaari(x, y, 131, 78, 126, PUNA, 8)
    teksti(x, y + 62, "x1000", 15, HARMAA)
    teksti(x, y + 84, "r/min", 15, HARMAA)
    x = 700
    rengas(x, y, 140)
    asteikko(x, y, 134, -126, 126, [0, 20, 40, 60, 80, 100, 120, 140, 160, 180], 4, VALKO, 23, 0.74, 16, 9, 4)
    teksti(x, y - 48, "km/h", 15, HARMAA)
    laatikko(x - 52, y + 52, x + 52, y + 78, (4, 4, 4), (70, 70, 70), 1, 2)
    teksti(x, y + 65, "8 7 4 1 6", 18, VALKO)
    for i, (v, t) in enumerate([(PUNA, "P"), (PUNA, "!"), (ORANSSI, "-+"), (VIHREA, "< >"), (SINI, "D")]):
        valo(500, y0 + 60 + i * 56, 58, 42, v, t)
    # Pienet mittarit: jäähdytysneste ylhäällä vasemmalla, öljynpaine alhaalla, polttoaine ja lataus oikealla.
    for (x, y, t, a) in [(86, y0 + 92, "C", -18), (86, y0 + 256, "OIL", 22), (926, y0 + 92, "BENS", 14), (926, y0 + 256, "V", 6)]:
        rengas(x, y, 56)
        asteikko(x, y, 50, -60, 60, ["", "", ""], 2, VALKO, 10, 0.6, 10, 6, 3)
        kaari(x, y, 48, 38, 60, PUNA if t != "BENS" else VALKO, 5)
        if t == "BENS":
            kaari(x, y, 48, -60, -42, PUNA, 5)
        teksti(x, y + 30, t, 13, HARMAA)
        neula(x, y + 6, 42, a, VALKO, 4)


# --- Volvo 240: musta ikkuna, iso nopeusmittari keskellä, kierrosluku vasemmalla, lämpö ja polttoaine oikealla ------------------------
def volvo(y0):
    laatikko(0, y0, 1023, y0 + 345, (24, 24, 25))
    laatikko(16, y0 + 14, 1007, y0 + 331, (8, 8, 9), (52, 52, 54), 3, 14)
    x, y = 512, y0 + 178
    asteikko(x, y, 146, -122, 122, [0, 20, 40, 60, 80, 100, 120, 140, 160, 180, 200, 220], 4, VALKO, 19, 0.77, 17, 9, 4)
    teksti(x, y - 46, "km/h", 15, HARMAA)
    laatikko(x - 58, y + 40, x + 58, y + 66, (2, 2, 2), (60, 60, 60), 1, 2)
    teksti(x, y + 53, "2 4 8 1 7 3", 18, VALKO)
    x, y = 196, y0 + 172
    asteikko(x, y, 122, -122, 122, [0, 10, 20, 30, 40, 50, 60, 70], 5, VALKO, 21, 0.72, 15, 8, 4)
    kaari(x, y, 119, 80, 122, PUNA, 8)
    teksti(x, y + 52, "r/min x100", 13, HARMAA)
    for (x, y, a, t) in [(772, y0 + 128, 8, "TEMP"), (914, y0 + 128, -20, "BENSIN")]:
        asteikko(x, y, 62, -62, 62, ["", "", "", ""], 2, VALKO, 10, 0.6, 12, 7, 4)
        kaari(x, y, 60, 42 if t == "TEMP" else -62, 62 if t == "TEMP" else -44, PUNA, 6)
        teksti(x, y + 34, t, 14, HARMAA)
        neula(x, y + 6, 52, a, ORANSSI, 5)
    asteikko(843, y0 + 252, 60, -62, 62, ["", "", ""], 4, VALKO, 10, 0.6, 12, 7, 4)
    teksti(843, y0 + 278, "TURBO", 14, HARMAA)
    neula(843, y0 + 256, 50, -36, ORANSSI, 5)
    for i, (v, t) in enumerate([(PUNA, "P"), (PUNA, "!"), (VIHREA, "<"), (VIHREA, ">"), (SINI, "D"), (ORANSSI, "O")]):
        valo(334 + i * 71 if i < 3 else 334 + i * 71, y0 + 313, 44, 24, v, t)


# --- Saab 900: kello vasemmalla, nopeusmittari keskellä, polttoaine ja lämpö oikealla, keltaiset neulat -------------------------------
def saab(y0):
    laatikko(0, y0, 1023, y0 + 345, (20, 20, 21))
    laatikko(12, y0 + 12, 1011, y0 + 333, (9, 9, 10), (48, 48, 50), 3, 26)
    x, y = 190, y0 + 186
    for i in range(12):
        a = i * 30
        viiva(*nap(x, y, 96, a), *nap(x, y, 84 if i % 3 else 78, a), VALKO, 4 if i % 3 == 0 else 2.5)
    for t, a in [("12", 0), ("3", 90), ("6", 180), ("9", 270)]:
        teksti(*nap(x, y, 116, a), t, 22, VALKO)
    neula(x, y, 58, -52, KELTA, 6)
    neula(x, y, 84, 128, KELTA, 4)
    x, y = 512, y0 + 180
    asteikko(x, y, 112, -128, 128, [""] * 11, 4, VALKO, 20, 0.7, 16, 9, 4)
    for i, t in enumerate(range(0, 201, 20)):
        teksti(*nap(x, y, 138, -128 + 25.6 * i), str(t), 22, VALKO)
    teksti(x, y + 62, "km/h", 15, HARMAA)
    laatikko(x - 48, y - 66, x + 48, y - 42, (3, 3, 3), (60, 60, 60), 1, 2)
    teksti(x, y - 54, "1 1 8 8 2", 17, VALKO)
    for (x, t, a, _) in [(778, "FUEL", 62, ("R", "1/1")), (914, "TEMP", 40, ("C", "H"))]:
        y = y0 + 210
        teksti(x, y0 + 84, t, 20, VALKO)
        kaari(x, y, 78, -8, 96, VALKO, 3)
        for k in range(5):
            b = -8 + 26 * k
            viiva(*nap(x, y, 78, b), *nap(x, y, 66, b), VALKO, 3)
        kaari(x, y, 74, *((-8, 12) if t == "FUEL" else (76, 96)), PUNA, 6)
        neula(x, y, 70, a, KELTA, 6)
        teksti(x + 6, y0 + 262, "LITER" if t == "FUEL" else "°C", 14, HARMAA)
    for i, (v, t) in enumerate([(VIHREA, "<"), (ORANSSI, "EXH"), (PUNA, "P"), (SINI, "D"), (VIHREA, ">")]):
        valo(376 + i * 68, y0 + 312, 50, 24, v, t)


# --- Säätimet ja soitin -------------------------------------------------------------------------------------------------------------
def lammitin(x0, y0):
    """Ladan lämmittimen liukusäätimet."""
    laatikko(x0, y0, x0 + 511, y0 + 159, (20, 20, 21), (74, 74, 74), 2, 8)
    for i in range(3):
        y = y0 + 36 + i * 44
        laatikko(x0 + 100, y - 6, x0 + 412, y + 6, (3, 3, 3), (60, 60, 60), 1, 6)
        d.polygon([((x0 + 66) * S, (y + 9) * S), ((x0 + 90) * S, (y + 9) * S), ((x0 + 90) * S, (y - 9) * S)], fill=SINI if i == 0 else HARMAA)
        d.polygon([((x0 + 424) * S, (y + 9) * S), ((x0 + 448) * S, (y + 9) * S), ((x0 + 448) * S, (y - 9) * S)], fill=PUNA if i == 0 else VALKO)


def ilmastointi(x0, y0):
    """Saabin kolme pyöreää säädintä: asteikot, nupit ovat verkkoja."""
    laatikko(x0, y0, x0 + 511, y0 + 159, (17, 17, 18))
    for i in range(3):
        x, y = x0 + 88 + i * 168, y0 + 80
        ympyra(x, y, 72, (26, 26, 27), (66, 66, 68), 2)
        for k in range(9):
            a = -120 + 30 * k
            viiva(*nap(x, y, 68, a), *nap(x, y, 58, a), VALKO, 2.5)
        if i == 1:
            kaari(x, y, 66, -120, -10, SINI, 6)
            kaari(x, y, 66, 10, 120, PUNA, 6)


def soitin(x0, y0):
    """Jälkiasennettu kasettisoitin: näyttöaukko, kasettiluukku, napit ja valopylväät. Nupit ja näytön teksti ovat verkkoja."""
    laatikko(x0, y0, x0 + 511, y0 + 239, (16, 16, 17), (92, 92, 94), 3, 10)
    laatikko(x0 + 92, y0 + 20, x0 + 420, y0 + 104, (30, 6, 4), (70, 70, 72), 2, 4)
    laatikko(x0 + 92, y0 + 120, x0 + 300, y0 + 158, (3, 3, 3), (84, 84, 86), 2, 4)
    viiva(x0 + 104, y0 + 139, x0 + 288, y0 + 139, (34, 34, 35), 4)
    for i in range(6):
        laatikko(x0 + 92 + i * 55, y0 + 184, x0 + 140 + i * 55, y0 + 218, (46, 46, 48), (100, 100, 102), 1.5, 4)
        teksti(x0 + 116 + i * 55, y0 + 201, str(i + 1), 17, VALKO)
    for i in range(9):
        for k, korkeus in enumerate([4, 6, 5, 3, 4, 5]):
            if i < korkeus + 1:
                v = VIHREA if i < 4 else (KELTA if i < 6 else PUNA)
                laatikko(x0 + 312 + k * 18, y0 + 156 - i * 4.4, x0 + 326 + k * 18, y0 + 159 - i * 4.4, v)
    teksti(x0 + 46, y0 + 206, "VOL", 14, HARMAA)
    teksti(x0 + 466, y0 + 206, "TUNE", 14, HARMAA)
    teksti(x0 + 256, y0 + 171, "BASSO 2000   AUTO REVERSE", 11, HARMAA)


def puu(x0, y0, w, h):
    """Volvon kojelaudan puulista: vaakasyyt."""
    import random
    rng = random.Random(7)
    laatikko(x0, y0, x0 + w, y0 + h, (150, 88, 44))
    for _ in range(170):
        y = y0 + rng.random() * h
        x = x0 + rng.random() * w
        p = 60 + rng.random() * 320
        t = rng.random()
        v = (int(118 + 60 * t), int(64 + 44 * t), int(28 + 28 * t))
        d.line([(x * S, y * S), (min(x + p, x0 + w) * S, (y + rng.uniform(-2, 2)) * S)], fill=v, width=max(1, int(rng.uniform(0.6, 2.4) * S)))


def kuusi(x0, y0):
    """Tuoksukuusen painatus (keksitty nimi)."""
    laatikko(x0, y0, x0 + 239, y0 + 319, (22, 104, 48))
    for i in range(7):
        y = y0 + 40 + i * 34
        for sx in (-1, 1):
            viiva(x0 + 120, y - 16, x0 + 120 + sx * (26 + i * 11), y + 10, (12, 74, 32), 4)
    laatikko(x0 + 20, y0 + 206, x0 + 220, y0 + 246, (240, 236, 214))
    teksti(x0 + 120, y0 + 226, "METSÄMÄNTY", 25, (22, 104, 48))
    laatikko(x0, y0 + 276, x0 + 239, y0 + 319, (240, 236, 214))
    teksti(x0 + 120, y0 + 297, "AITO", 24, (190, 40, 30))


lada(0)
volvo(348)
saab(696)
lammitin(0, 1044)
ilmastointi(512, 1044)
soitin(0, 1208)
kuusi(520, 1208)
puu(768, 1208, 255, 60)
im.resize((W, H), Image.LANCZOS).save(sys.argv[1], optimize=True)
