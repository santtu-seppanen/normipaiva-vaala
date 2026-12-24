#!/usr/bin/env python3
"""Sandels-laatikon, -salkun ja -tölkin painokuvat (scripts/porukan_varusteet.gd, sandels_salkku.gd): kaiverrustyylinen piirros, oma työ.

Ajo: python3 tools/porukka_painatus.py [kansio]   (tarvitsee rsvg-convert)
Tulos: assets/porukka/sandels_laatikko.png (1536 x 1024: kansi 0..648, kylki 656..1064, läppä 1072..1480 x 0..648)
       assets/porukka/sandels_salkku.png (1648 x 984: kansi 0..648, pitkä kylki 656..1640 x 0..408, pääty 656..1304 x 416..824, paljas pahvi)
       assets/porukka/sandels_tolkki.png (1024 x 720: vaippa ympäri)
Laatikossa 2400 px/m: kansi 0,27 x 0,41 m, kylki 0,17 x 0,41 m, läppä 0,17 x 0,27 m.
"""
import math
import os
import random
import subprocess
import sys

KERMA = "#ece2c6"
MUSTE = "#1b1712"
KULTA = "#8f7a2c"
KULTA2 = "#c9b25a"
PUNA = "#8e1f1c"


def viiva(p, w=1.2, c=MUSTE, o=1.0):
    return '<path d="%s" fill="none" stroke="%s" stroke-width="%.2f" stroke-linecap="round" stroke-linejoin="round" opacity="%.2f"/>' % (p, c, w, o)


def polku(p, c=MUSTE, o=1.0):
    return '<path d="%s" fill="%s" opacity="%.2f"/>' % (p, c, o)


def kuusi(x, y, h, rnd):
    """Kuusi kaiverrettuna: runko ja vinot oksaviivat, jotka pitenevät alas."""
    out = [viiva("M%.1f %.1f L%.1f %.1f" % (x, y, x, y - h), 1.6)]
    n = int(h / 4.2)
    for k in range(n):
        t = (k + 0.6) / n
        yy = y - h + t * h * 0.93
        l = 1.5 + h * 0.24 * t * (0.86 + 0.28 * rnd.random())
        for s in (-1, 1):
            out.append(viiva("M%.1f %.1f Q%.1f %.1f %.1f %.1f" % (x, yy - l * 0.35, x + s * l * 0.5, yy - l * 0.1, x + s * l, yy + l * 0.22), 1.9 - 0.4 * t))
    return "".join(out)


def maisema(w, y0, rnd, kirkko=0.16, aukko=(0.34, 0.66)):
    """Horisontti y0: kuusimetsä, kirkko ja kynnetty pelto, jonka vaot lähtevät katoamispisteestä."""
    o = []
    # Kaukainen vaara viivoina.
    for k in range(9):
        yy = y0 - 34 + k * 3.4
        p = "M0 %.1f" % (yy + 10)
        for i in range(1, 13):
            x = w * i / 12
            p += " L%.1f %.1f" % (x, yy + 9 * math.sin(i * 0.9 + 0.6) + k * 0.4)
        o.append(viiva(p, 0.7, MUSTE, 0.55))
    x = 6.0
    while x < w - 4:
        f = x / w
        if not (aukko[0] < f < aukko[1]) and abs(f - kirkko) > 0.075:
            o.append(kuusi(x, y0 + 3 + 5 * rnd.random(), 42 + 34 * rnd.random(), rnd))
        x += 13 + 9 * rnd.random()
    # Kirkko: runko, tapuli ja risti.
    kx = w * kirkko
    o.append(polku("M%.1f %.1f h46 v-26 l-23 -15 l-23 15 z" % (kx - 10, y0 + 3), KERMA))
    o.append(viiva("M%.1f %.1f h46 v-26 l-23 -15 l-23 15 z" % (kx - 10, y0 + 3), 2.0))
    for k in range(5):
        o.append(viiva("M%.1f %.1f L%.1f %.1f" % (kx + 13 + k * 4.6, y0 - 37 + k * 3.0, kx + 13 + k * 4.6, y0 - 24), 1.0))
    o.append(polku("M%.1f %.1f v-52 h18 v52 z" % (kx - 26, y0 + 3), KERMA))
    o.append(viiva("M%.1f %.1f v-52 h18 v52 z M%.1f %.1f l9 -40 l9 40 M%.1f %.1f v-13 M%.1f %.1f h8" % (kx - 26, y0 + 3, kx - 26, y0 - 49, kx - 17, y0 - 89, kx - 21, y0 - 97), 2.0))
    for k in range(6):
        o.append(viiva("M%.1f %.1f h%.1f" % (kx - 23 + k * 0.9, y0 - 53 - k * 5.5, 12 - k * 1.8), 1.2))
    o.append(polku("M%.1f %.1f v-10 q4.5 -6 9 0 v10 z" % (kx - 21.5, y0 - 26)))
    o.append(polku("M%.1f %.1f v-9 q3 -4 6 0 v9 z M%.1f %.1f v-9 q3 -4 6 0 v9 z" % (kx + 8, y0 - 4, kx + 20, y0 - 4)))
    return "".join(o)


def pelto(w, y0, y1):
    o = [viiva("M0 %.1f L%.1f %.1f" % (y0 + 4, w, y0 + 4), 2.2)]
    vx = w * 0.5
    for k in range(-26, 27):
        x1 = vx + k * w * 0.062
        o.append(viiva("M%.1f %.1f L%.1f %.1f" % (vx + k * w * 0.02, y0 + 5, x1, y1), 1.1 if k % 2 else 2.0, MUSTE, 0.85))
    for k in range(7):
        t = (k / 7.0) ** 1.7
        yy = y0 + 8 + (y1 - y0 - 8) * t
        o.append(viiva("M0 %.1f L%.1f %.1f" % (yy, w, yy), 0.7 + t, KERMA, 0.9))
    return "".join(o)


def eversti(cx, cy, s, rnd):
    """Rintakuva 1800-luvun alun upseerista: kiharat, kauluri, korkea kaulus, epoletit, nyörit ja vyönauha."""
    o = ['<g transform="translate(%.1f %.1f) scale(%.3f)">' % (cx, cy, s)]
    # Hartiat ja takki.
    takki = "M-118 150 C-120 96 -112 60 -84 46 C-60 36 -40 28 -30 12 L30 12 C40 28 60 36 84 46 C112 60 120 96 118 150 Z"
    o.append(polku(takki, MUSTE))
    for k in range(17):  # valon viivat takissa
        x = -104 + k * 6.2
        o.append(viiva("M%.1f %.1f Q%.1f %.1f %.1f 148" % (x, 74 + abs(x + 60) * 0.32, x - 5, 112, x - 8), 1.0, KERMA, 0.55 if x < -58 else 0.28))
        o.append(viiva("M%.1f %.1f Q%.1f %.1f %.1f 148" % (-x, 74 + abs(x + 60) * 0.32, -x + 5, 112, -x + 8), 0.8, KERMA, 0.3))
    # Rinnan nyörit ja napit.
    for k in range(6):
        y = 52 + k * 17
        lev = 34 + k * 3
        o.append(viiva("M%.1f %.1f Q0 %.1f %.1f %.1f" % (-lev, y, y + 7, lev, y), 3.2, KULTA2))
        for q in (-lev, 0, lev):
            o.append('<circle cx="%.1f" cy="%.1f" r="4" fill="%s" stroke="%s" stroke-width="1.2"/>' % (q, y + (3 if q == 0 else 0), KULTA2, MUSTE))
    # Vinonauha.
    o.append(polku("M-72 48 L-54 41 L74 150 L46 150 Z", KULTA))
    for k in range(5):
        o.append(viiva("M%.1f %.1f L%.1f 150" % (-69 + k * 4, 47 - k * 1.4, 50 + k * 5.5), 1.0, MUSTE, 0.6))
    # Epoletit hapsuineen.
    for q in (-1, 1):
        o.append('<ellipse cx="%.1f" cy="56" rx="27" ry="13" fill="%s" stroke="%s" stroke-width="2.4" transform="rotate(%.0f %.1f 56)"/>' % (q * 92, KULTA2, MUSTE, q * 16, q * 92))
        o.append('<ellipse cx="%.1f" cy="55" rx="17" ry="7" fill="none" stroke="%s" stroke-width="1.3" transform="rotate(%.0f %.1f 55)"/>' % (q * 92, MUSTE, q * 16, q * 92))
        for k in range(11):
            a = k / 10.0
            x = q * (70 + 48 * a)
            y = 60 + 14 * a + 4 * math.sin(a * math.pi)
            o.append(viiva("M%.1f %.1f l%.1f 23" % (x, y, q * 2.0), 3.2, MUSTE))
            o.append(viiva("M%.1f %.1f l%.1f 21" % (x, y, q * 2.0), 1.8, KULTA2))
    # Korkea kaulus ja kauluri.
    o.append(polku("M-33 26 L-29 -14 Q0 2 29 -14 L33 26 Q0 44 -33 26 Z", MUSTE))
    o.append(viiva("M-29 22 L-25 -8 M29 22 L25 -8", 2.6, KULTA2))
    o.append(polku("M-22 -16 Q0 4 22 -16 L15 20 Q0 27 -15 20 Z", KERMA))
    for k in range(5):
        o.append(viiva("M%.1f %.1f Q%.1f 8 %.1f 20" % (-14 + k * 7, -9 + 3 * (2 - abs(k - 2)), -9 + k * 4.5, -9 + k * 4.5), 0.9))
    # Kasvot kolmen vartin kulmassa.
    o.append(polku("M-31 -66 C-33 -42 -29 -24 -15 -10 Q0 1 13 -9 C26 -22 31 -42 31 -66 C30 -96 -30 -96 -31 -66 Z", KERMA))
    o.append(viiva("M-31 -66 C-33 -42 -29 -24 -15 -10 Q0 1 13 -9 C26 -22 31 -42 31 -66", 2.0))
    for k in range(12):  # varjo oikealla poskella
        y = -70 + k * 5
        o.append(viiva("M%.1f %.1f L%.1f %.1f" % (30 - k * 1.1, y, 17 + 0.10 * (k - 5) ** 2, y + 4), 0.9, MUSTE, 0.8))
    for k in range(6):
        o.append(viiva("M%.1f %.1f q5 4 10 3" % (-23 + k * 2.4, -38 + k * 4.3), 0.7, MUSTE, 0.6))
    # Silmät, kulmat, nenä, viikset ja suu.
    for q, x in ((-1, -13), (1, 13)):
        o.append(viiva("M%.1f -66 q%.1f -6 %.1f -1" % (x - 8, 8, 16), 2.8))
        o.append(viiva("M%.1f -57 q7 -5 14 0 q-7 4 -14 0" % (x - 7), 1.4))
        o.append('<circle cx="%.1f" cy="-57.5" r="2.7" fill="%s"/>' % (x + 0.8, MUSTE))
        o.append(viiva("M%.1f -52 q6 3 11 0" % (x - 5), 0.7, MUSTE, 0.7))
    o.append(viiva("M3 -58 C6 -48 9 -40 6 -36 Q1 -33 -5 -36", 1.6))
    o.append(polku("M0 -31 C-6 -34 -14 -30 -19 -24 C-13 -26 -6 -25 0 -27 C6 -25 13 -26 19 -24 C14 -30 6 -34 0 -31 Z"))
    o.append(viiva("M-8 -21 Q0 -18 8 -21 M-5 -15 Q0 -13 5 -15", 1.4))
    # Tukka: kiharat otsalla ja pulisongit.
    o.append(polku("M-35 -58 C-44 -92 -26 -116 4 -114 C34 -114 44 -90 35 -58 C32 -66 31 -74 26 -80 C14 -90 -14 -92 -24 -80 C-30 -74 -32 -66 -35 -58 Z"))
    for k in range(30):
        a = math.pi * (1.02 - 1.04 * k / 29.0)
        r = 31 + 7 * rnd.random()
        x = math.cos(a) * r
        y = -80 - math.sin(a) * (r - 6)
        q = 5.5 + 2.4 * rnd.random()
        o.append('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="%s"/>' % (x, y, q, MUSTE))
        o.append(viiva("M%.1f %.1f a%.1f %.1f 0 1 1 %.1f %.1f" % (x - q * 0.5, y, q * 0.52, q * 0.52, q * 0.7, q * 0.4), 0.9, KERMA, 0.8))
    for q in (-1, 1):
        for k in range(5):
            o.append('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="%s"/>' % (q * (33 - k * 0.8), -66 + k * 6.5, 5 - k * 0.6, MUSTE))
    o.append("</g>")
    return "".join(o)


def nimi(cx, y, koko, teksti="Sandels", leveys=None):
    """Logo: paksu antiikva, musta ääriviiva, kultainen täyttö ja vaalea sisäviiva."""
    t = 'textLength="%d" lengthAdjust="spacingAndGlyphs"' % leveys if leveys else ""
    f = 'x="%.1f" y="%.1f" font-family="Hoefler Text,Baskerville,Georgia" font-weight="900" font-size="%.1f" text-anchor="middle" %s' % (cx, y, koko, t)
    return ('<text %s fill="%s" stroke="%s" stroke-width="%.1f" stroke-linejoin="round">%s</text>' % (f, MUSTE, MUSTE, koko * 0.13, teksti)
            + '<text %s fill="%s" stroke="%s" stroke-width="%.1f">%s</text>' % (f, KULTA2, KULTA2, koko * 0.012, teksti)
            + '<text %s fill="%s">%s</text>' % (f.replace('y="%.1f"' % y, 'y="%.1f"' % (y + koko * 0.018)), KULTA2, teksti))


def rivi(cx, y, koko, teksti, c=MUSTE, vali=0.0, paino=400, fontti="Baskerville,Georgia"):
    return '<text x="%.1f" y="%.1f" font-family="%s" font-size="%.1f" font-weight="%d" letter-spacing="%.1f" text-anchor="middle" fill="%s">%s</text>' % (cx, y, fontti, koko, paino, vali, c, teksti)


def kehys(x, y, w, h, c=KULTA):
    o = ['<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" rx="5" fill="none" stroke="%s" stroke-width="6"/>' % (x, y, w, h, c),
         '<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" rx="2" fill="none" stroke="%s" stroke-width="1.6"/>' % (x + 8, y + 8, w - 16, h - 16, MUSTE)]
    for a, b in ((x, y), (x + w, y), (x, y + h), (x + w, y + h)):
        o.append('<circle cx="%.1f" cy="%.1f" r="9" fill="%s" stroke="%s" stroke-width="2"/>' % (a, b, c, MUSTE))
    return "".join(o)


TARINA = ["Eversti ei hätäillyt. Ensin aamiainen, sitten sota.", "Vasta kun jälkiruoka oli syöty ja lasi tyhjä,", "hän nousi hevosen selkään ja ajoi vihollisen matkoihinsa."]


def kansi(w, h, rnd):
    y0 = h * 0.415
    o = ['<rect width="%d" height="%d" fill="%s"/>' % (w, h, KERMA)]
    o.append(kehys(18, 18, w - 36, h - 36))
    o.append('<g clip-path="url(#kuva)">')
    o.append(maisema(w, y0, rnd))
    o.append(pelto(w, y0, h * 0.595))
    o.append("</g>")
    o.append(eversti(w * 0.5, y0 - 34, 1.72, rnd))
    o.append(rivi(w * 0.5, h * 0.139, 25, "OLUTTA HYVISTÄ TAVOISTA", MUSTE, 5.0, 700))  # yläreunan jesarin alapuolella
    # Nimen pohja, jotta pelto ei kulje kirjainten läpi.
    o.append('<path d="M34 %.1f q%.1f -26 %.1f 0 v128 q-%.1f 26 -%.1f 0 z" fill="%s" stroke="%s" stroke-width="3"/>' % (h * 0.575, w * 0.5 - 34, w - 68, w * 0.5 - 34, w - 68, KERMA, MUSTE))
    o.append(nimi(w * 0.5, h * 0.575 + 103, 142, leveys=520))
    o.append(rivi(w * 0.5, h * 0.742, 29, "VAHVA JA PEHMEÄ OLUT", KULTA, 4.0, 700))
    o.append(viiva("M70 %.1f h%.1f" % (h * 0.755, w - 140), 2.0, KULTA))
    for k, t in enumerate(TARINA):
        o.append(rivi(w * 0.5, h * 0.782 + k * 25, 20.5, t, MUSTE, 0.2, 400))
    o.append(viiva("M70 %.1f h%.1f" % (h * 0.842, w - 140), 2.0, KULTA))
    o.append(rivi(w * 0.5, h * 0.874, 29, "24 x 0,5 L", MUSTE, 3.0, 700))
    return "".join(o)


def kylki(w, h, rnd):
    o = ['<rect width="%d" height="%d" fill="%s"/>' % (w, h, KERMA)]
    o.append('<rect x="0" y="0" width="%d" height="%d" fill="%s"/><rect x="0" y="0" width="%d" height="11" fill="%s"/>' % (w, h * 0.055, KULTA, w, MUSTE))
    o.append('<g clip-path="url(#kylki)">%s%s</g>' % (maisema(w, h * 0.30, rnd, 0.3, (0.0, 0.0)), pelto(w, h * 0.30, h * 0.38)))
    o.append('<rect x="0" y="%.1f" width="%d" height="5" fill="%s"/>' % (h * 0.38, w, MUSTE))
    o.append('<g transform="translate(%.1f %.1f) rotate(-90)">%s</g>' % (w * 0.70, h * 0.68, nimi(0, 0, 138, leveys=500)))
    # Viivakoodi ja kierrätysmerkki alareunassa.
    x = 40.0
    y = h * 0.945
    while x < 178:
        b = rnd.choice([2, 2, 3, 5])
        o.append('<rect x="%.1f" y="%.1f" width="%d" height="38" fill="%s"/>' % (x, y - 8, b, MUSTE))
        x += b + rnd.choice([2, 3, 4])
    o.append(viiva("M%.1f %.1f l18 -30 l18 30 z" % (w - 118, y + 26), 5.0))
    o.append(rivi(w - 60, y + 26, 34, "24", MUSTE, 0, 700))
    return "".join(o)


def lappa(w, h, rnd):
    o = ['<rect width="%d" height="%d" fill="%s"/>' % (w, h, KERMA)]
    o.append('<rect x="14" y="14" width="%d" height="%d" fill="none" stroke="%s" stroke-width="5"/>' % (w - 28, h - 28, KULTA))
    o.append('<g transform="translate(%.1f %.1f) rotate(90)">%s%s</g>' % (w * 0.42, h * 0.5, nimi(0, 0, 118, leveys=430), rivi(0, 78, 22, "PALAUTA TÖLKIT, ÄLÄ LAATIKKOA", MUSTE, 2.5)))
    return "".join(o)


def kuluma(w, h, rnd, n):
    """Kulumat ja kahvitahrat pahvin pinnassa."""
    o = []
    for k in range(n):
        x, y = rnd.random() * w, rnd.random() * h
        l = 6 + 46 * rnd.random() ** 2
        a = rnd.random() * math.pi
        o.append(viiva("M%.1f %.1f l%.1f %.1f" % (x, y, math.cos(a) * l, math.sin(a) * l), 0.8 + 1.8 * rnd.random(), "#f7f1df" if k % 3 else "#8a7450", 0.35))
    return "".join(o)


def svg(w, h, sisus, defs=""):
    return '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><defs>%s</defs>%s</svg>' % (w, h, w, h, defs, sisus)


def laatikko():
    rnd = random.Random(24)
    w, h = 648, 984
    defs = ('<clipPath id="kuva"><rect x="30" y="30" width="%d" height="%.1f"/></clipPath>' % (w - 60, h * 0.565)
            + '<clipPath id="kylki"><rect x="0" y="54" width="408" height="%.1f"/></clipPath>' % (h * 0.38 - 54))
    s = '<rect width="1536" height="1024" fill="#a98a5b"/>'
    s += '<svg width="648" height="984">%s%s</svg>' % (kansi(w, h, rnd), kuluma(w, h, rnd, 90))
    s += '<svg x="656" width="408" height="984">%s%s</svg>' % (kylki(408, h, rnd), kuluma(408, h, rnd, 60))
    s += '<svg x="1072" width="408" height="648">%s%s</svg>' % (lappa(408, w, rnd), kuluma(408, w, rnd, 40))
    return svg(1536, 1024, s, defs)


def pitka(w, h, rnd):
    """Salkun pitkä kylki (984 x 408 px = 0,41 x 0,17 m): eversti medaljongissa ja nimi maiseman päällä."""
    y0 = h * 0.40
    o = ['<rect width="%d" height="%d" fill="%s"/>' % (w, h, KERMA)]
    o.append('<g clip-path="url(#pitka)">%s%s</g>' % (maisema(w, y0, rnd, 0.40, (0.0, 0.26)), pelto(w, y0, h * 0.90)))
    for y, d in ((0, 1), (h, -1)):
        o.append('<rect x="0" y="%.1f" width="%d" height="26" fill="%s"/><rect x="0" y="%.1f" width="%d" height="6" fill="%s"/>' % (y if d > 0 else y - 26, w, KULTA, y + 26 if d > 0 else y - 32, w, MUSTE))
    # Nimen pohja: kaareva nauha, joka lähtee medaljongin takaa.
    o.append('<path d="M190 %.1f q380 -30 762 0 v203 q-382 16 -762 0 z" fill="%s" stroke="%s" stroke-width="4"/>' % (h * 0.385, KERMA, MUSTE))
    o.append('<path d="M190 %.1f q380 -30 751 0 v182 q-382 16 -751 0 z" fill="none" stroke="%s" stroke-width="3"/>' % (h * 0.411, KULTA))
    o.append(nimi(622, h * 0.385 + 124, 166, leveys=560))
    o.append(rivi(622, h * 0.838, 27, "VAHVA JA PEHMEÄ OLUT / 24 x 0,5 L", MUSTE, 2.6, 700))
    o.append('<ellipse cx="172" cy="%.1f" rx="128" ry="160" fill="%s" stroke="%s" stroke-width="16"/>' % (h * 0.5, KERMA, MUSTE))
    o.append('<ellipse cx="172" cy="%.1f" rx="128" ry="160" fill="none" stroke="%s" stroke-width="9"/>' % (h * 0.5, KULTA2))
    o.append('<g clip-path="url(#soikio)">%s</g>' % eversti(172, h * 0.5 + 24, 1.12, rnd))
    return "".join(o)


def paaty(w, h, rnd):
    """Salkun pääty (648 x 408 px = 0,27 x 0,17 m): kantokahvan reikä y 0,28 (reikä on mallissa, sandels_salkku.gd KAHVA)."""
    o = ['<rect width="%d" height="%d" fill="%s"/>' % (w, h, KERMA)]
    o.append('<rect x="0" y="0" width="%d" height="26" fill="%s"/><rect x="0" y="26" width="%d" height="6" fill="%s"/>' % (w, KULTA, w, MUSTE))
    o.append('<rect x="0" y="%d" width="%d" height="26" fill="%s"/><rect x="0" y="%d" width="%d" height="6" fill="%s"/>' % (h - 26, w, KULTA, h - 32, w, MUSTE))
    for x in (92, w - 92):  # kuuset ja napit kahvan sivuilla
        for k in range(3):
            o.append(kuusi(x - 40 + k * 40, h * 0.40, 58 + 22 * (k == 1), rnd))
    o.append(nimi(w * 0.5, h * 0.725, 142, leveys=500))
    o.append(rivi(w * 0.5, h * 0.865, 28, "24 x 0,5 L / KANNA SUORASSA", MUSTE, 2.0, 700))
    # Päällekkäin liimatut läpät: sauma ja sen varjo.
    o.append(viiva("M0 %.1f L%d %.1f" % (h * 0.462, w, h * 0.462), 2.4, "#8a7450", 0.9))
    o.append(viiva("M0 %.1f L%d %.1f" % (h * 0.462 + 3, w, h * 0.462 + 3), 3.0, MUSTE, 0.18))
    return "".join(o)


def salkku():
    """Umpinainen 24-pakkaus (scripts/sandels_salkku.gd): kansi, pitkä kylki, pääty ja paljas pahvi."""
    rnd = random.Random(24)
    w, h = 648, 984
    defs = ('<clipPath id="kuva"><rect x="30" y="30" width="%d" height="%.1f"/></clipPath>' % (w - 60, h * 0.565)
            + '<clipPath id="pitka"><rect x="0" y="32" width="984" height="344"/></clipPath>'
            + '<clipPath id="soikio"><ellipse cx="172" cy="204" rx="121" ry="153"/></clipPath>')
    s = '<rect width="1648" height="984" fill="#a98a5b"/>'
    s += '<svg width="648" height="984">%s%s</svg>' % (kansi(w, h, rnd), kuluma(w, h, rnd, 90))
    s += '<svg x="656" width="984" height="408">%s%s</svg>' % (pitka(984, 408, rnd), kuluma(984, 408, rnd, 50))
    s += '<svg x="656" y="416" width="648" height="408">%s%s</svg>' % (paaty(648, 408, rnd), kuluma(648, 408, rnd, 40))
    return svg(1648, 984, s, defs)


def tolkki():
    """Tölkin vaippa: 1024 px kiertää tölkin (0,207 m), 720 px = 0,1457 m."""
    rnd = random.Random(5)
    w, h = 1024, 720
    defs = '<clipPath id="t"><rect x="0" y="70" width="512" height="330"/></clipPath>'
    s = '<rect width="%d" height="%d" fill="%s"/>' % (w, h, KERMA)
    s += '<rect y="0" width="%d" height="46" fill="%s"/><rect y="46" width="%d" height="7" fill="%s"/>' % (w, KULTA, w, MUSTE)
    s += '<rect y="%d" width="%d" height="52" fill="%s"/><rect y="%d" width="%d" height="7" fill="%s"/>' % (h - 52, w, KULTA, h - 60, w, MUSTE)
    for k in range(2):
        s += '<g transform="translate(%d 0)">' % (k * 512)
        s += '<g clip-path="url(#t)">%s%s</g>' % (maisema(512, 292, rnd, 0.14, (0.28, 0.72)), pelto(512, 292, 400))
        s += eversti(256, 258, 1.12, rnd)
        s += '<path d="M18 398 q238 -24 476 0 v112 q-238 24 -476 0 z" fill="%s" stroke="%s" stroke-width="3"/>' % (KERMA, MUSTE)
        s += nimi(256, 490, 118, leveys=430)
        s += rivi(256, 566, 25, "VAHVA JA PEHMEÄ OLUT", KULTA, 3.0, 700)
        s += viiva("M60 580 h392", 2.0, KULTA)
        s += rivi(256, 612, 24, "IV   0,5 L", MUSTE, 3.0, 700)
        s += "</g>"
    return svg(w, h, s, defs)


def main():
    kohde = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "porukka")
    os.makedirs(kohde, exist_ok=True)
    for nimi_, s in (("sandels_laatikko", laatikko()), ("sandels_salkku", salkku()), ("sandels_tolkki", tolkki())):
        ulos = os.path.join(kohde, nimi_ + ".png")
        subprocess.run(["rsvg-convert", "-o", ulos], input=s.encode(), check=True)
        print(ulos)


if __name__ == "__main__":
    main()
