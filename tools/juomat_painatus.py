#!/usr/bin/env python3
"""Pullojen ja tölkkien painokuvat (scripts/juomat.gd): tölkkien vaipat, pullojen etiketit ja kruunukorkin kannet. Oma työ.

Ajo: python3 tools/juomat_painatus.py [kansio]   (tarvitsee rsvg-convert)
Merkit ovat pelin omia (scripts/korkit.gd BRANDS): samat värit ja tunnukset kuin korkkikansiossa.
Tulos: assets/juomat/tolkki_<merkki>.png  1024 x 512: vaippa ympäri 207 x 103 mm, etupuolet kohdissa x = 256 ja 768
       assets/juomat/pullo_<merkki>.png   512 x 480: etiketti 0,0,512,352 (90 x 62 mm), kaula 0,360,344,112, korkin kansi 360,360,112,112
       assets/juomat/viina_<merkki>.png   512 x 480: etiketti 85 x 80 mm
       assets/juomat/lasi_<merkki>.png    512 x 512: painatus lasin kyljessä, tausta läpinäkyvä (scripts/juomalasit.gd)
"""
import math
import os
import random
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import porukka_painatus as pp  # noqa: E402  (kaiverrettu maisema ja eversti Sandels-etikettiin)

IMPACT = "Impact,Haettenschweiler,Arial Narrow"
BLACK = "Arial Black,Helvetica Neue,Arial"
SERIF = "Rockwell,Clarendon,Georgia"
KIRJA = "Copperplate,Baskerville,Georgia"
KASIALA = "Brush Script MT,Snell Roundhand,Zapfino"
SANS = "Futura,Helvetica Neue,Arial"

# Kirjainten leveydet (osuus koosta) kaaritekstiin; muut 0,66.
LEV = {"I": 0.32, "J": 0.5, "L": 0.56, "E": 0.6, "F": 0.56, "M": 0.86, "W": 0.98, "O": 0.76, "Ö": 0.76, "Q": 0.76, " ": 0.32, "·": 0.3, "-": 0.36, ",": 0.26, ".": 0.26, "1": 0.45}


def t(x, y, koko, teksti, c="#fff", fontti=BLACK, paino=900, vali=0.0, reuna=None, rl=0.0, ank="middle", extra=""):
    a = 'x="%.1f" y="%.1f" font-family="%s" font-size="%.1f" font-weight="%d" letter-spacing="%.1f" text-anchor="%s" %s' % (x, y, fontti, koko, paino, vali, ank, extra)
    o = ""
    if reuna:
        o = '<text %s fill="%s" stroke="%s" stroke-width="%.1f" stroke-linejoin="round">%s</text>' % (a, reuna, reuna, rl, teksti)
    return o + '<text %s fill="%s">%s</text>' % (a, c, teksti)


def kaari(cx, cy, r, koko, teksti, c, ylos=True, fontti=BLACK, vali=0.05, paino=900):
    """Teksti ympyrän kaarella (librsvg ei osaa textPathia): kirjaimet yksitellen, keskitetty ylös tai alas."""
    lev = [(LEV.get(k, 0.66) + vali) * koko for k in teksti]
    a = -sum(lev) / 2 / r
    o = []
    for k, l in zip(teksti, lev):
        b = a + l / 2 / r
        a += l / r
        if ylos:
            x, y, kul = cx + math.sin(b) * r, cy - math.cos(b) * r, math.degrees(b)
        else:
            x, y, kul = cx + math.sin(b) * (r + koko * 0.72), cy + math.cos(b) * (r + koko * 0.72), -math.degrees(b)
        o.append('<text transform="translate(%.2f %.2f) rotate(%.2f)" font-family="%s" font-size="%.1f" font-weight="%d" text-anchor="middle" fill="%s">%s</text>' % (x, y, kul, fontti, koko, paino, c, k))
    return "".join(o)


def r_(x, y, w, h, c, o=1.0, rx=0, reuna=None, rl=0.0):
    return '<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" rx="%.1f" fill="%s" opacity="%.2f"%s/>' % (x, y, w, h, rx, c, o, ' stroke="%s" stroke-width="%.1f"' % (reuna, rl) if reuna else "")


def p_(d, c, reuna=None, rl=0.0, o=1.0):
    return '<path d="%s" fill="%s" opacity="%.2f"%s/>' % (d, c, o, ' stroke="%s" stroke-width="%.1f" stroke-linejoin="round" stroke-linecap="round"' % (reuna, rl) if reuna else "")


def e_(x, y, a, b, c, reuna=None, rl=0.0, o=1.0):
    return '<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" fill="%s" opacity="%.2f"%s/>' % (x, y, a, b, c, o, ' stroke="%s" stroke-width="%.1f"' % (reuna, rl) if reuna else "")


def g_(x, y, s, sisus, kul=0.0):
    return '<g transform="translate(%.1f %.1f) rotate(%.1f) scale(%.4f)">%s</g>' % (x, y, kul, s, sisus)


def lg(nimi, varit, pysty=True):
    """Liukuväri: [(kohta, väri), ...]."""
    return '<linearGradient id="%s" x1="0" y1="0" x2="%d" y2="%d">%s</linearGradient>' % (nimi, 0 if pysty else 1, 1 if pysty else 0, "".join('<stop offset="%.3f" stop-color="%s"/>' % v for v in varit))


# --- Tunnukset: keskipiste origossa, säde noin 100 ---------------------------------------------------------------------

def karhu(musta="#17100a", pohja="#d9a94a"):
    rnd = random.Random(4)
    o = [e_(-66, -62, 30, 30, musta), e_(66, -62, 30, 30, musta), e_(-66, -60, 15, 16, "#5a3517"), e_(66, -60, 15, 16, "#5a3517")]
    # Turkin reuna: hampaat pään ympäri.
    pts = []
    for i in range(56):
        a = 2 * math.pi * i / 56
        r = (92 if i % 2 == 0 else 83) + 4 * rnd.random()
        pts.append("%.1f %.1f" % (math.sin(a) * r * 0.98, -math.cos(a) * r * (0.88 if math.cos(a) > 0 else 1.02)))
    o.append(p_("M" + " L".join(pts) + " Z", musta))
    # Karvaviivat otsassa ja poskissa.
    for s in (-1, 1):
        for i in range(9):
            a = 0.25 + i * 0.27
            x, y = s * math.sin(a) * 76, -math.cos(a) * 68
            o.append(p_("M%.1f %.1f L%.1f %.1f" % (x, y, x * 0.8, y * 0.76), "none", "#6b431c", 3.2))
        o.append(p_("M%.1f -44 Q%.1f -58 %.1f -40" % (s * 12, s * 34, s * 54), "none", "#7c5022", 6))
        o.append(e_(s * 33, -26, 12, 10, pohja))
        o.append(e_(s * 31, -25, 6, 7.5, "#0b0705"))
        o.append(e_(s * 29, -28, 2.2, 2.2, "#fff"))
        o.append(p_("M%.1f -36 L%.1f -30" % (s * 14, s * 50), "none", musta, 7))
    # Kuono, avoin kita ja hampaat.
    o.append(e_(0, 22, 46, 40, "#a06a2e"))
    o.append(p_("M-34 28 Q0 16 34 28 Q40 74 0 88 Q-40 74 -34 28 Z", "#2a0806"))
    o.append(p_("M-20 62 Q0 42 20 62 Q14 82 0 84 Q-14 82 -20 62 Z", "#c0342b"))
    for x, h in ((-27, 24), (27, 24)):
        o.append(p_("M%d 28 l7 0 l-3.5 %d z" % (x - 3.5, h), "#f6efdc"))
        o.append(p_("M%d 74 l6 4 l-1 -18 z" % (x * 0.8 - 3), "#f6efdc"))
    for x in (-15, -7, 1, 9):
        o.append(p_("M%d 24 h6 v8 h-6 z" % x, "#f6efdc"))
    o.append(p_("M-22 -2 Q0 -14 22 -2 Q20 16 0 20 Q-20 16 -22 -2 Z", "#0d0805"))
    o.append(e_(-8, 2, 6, 3, "#6d6258", o=0.8))
    return "".join(o)


def kompassi(kulta="#e8c766", tumma="#8c6a1f", keski="#143a86"):
    o = [e_(0, 0, 98, 98, "none", kulta, 5), e_(0, 0, 86, 86, keski, kulta, 2)]
    for i in range(72):
        a = math.radians(i * 5)
        r = 90 if i % 2 else 88
        o.append(p_("M%.1f %.1f L%.1f %.1f" % (math.sin(a) * r, -math.cos(a) * r, math.sin(a) * 96, -math.cos(a) * 96), "none", kulta, 1.6))
    for n, l, b in ((4, 58, 15), (4, 90, 17)):
        for i in range(4):
            kul = i * 90 + (45 if l < 80 else 0)
            o.append('<g transform="rotate(%d)">' % kul + p_("M0 %d L%d %d L0 0 Z" % (-l, b, -b), kulta) + p_("M0 %d L%d %d L0 0 Z" % (-l, -b, -b), tumma) + "</g>")
    o.append(e_(0, 0, 9, 9, "#fff", tumma, 3))
    return "".join(o)


def kruunu(c="#f3c63c", tumma="#a87410", punainen="#c01f22"):
    o = [p_("M-78 52 L-92 -34 L-46 8 L0 -62 L46 8 L92 -34 L78 52 Z", c, tumma, 5)]
    o.append(p_("M-66 40 L-76 -8 L-44 24 L0 -36 L44 24 L76 -8 L66 40 Z", punainen, tumma, 2, 0.85))
    for x, y in ((-92, -40), (0, -70), (92, -40), (-46, 2), (46, 2)):
        o.append(e_(x, y, 10, 10, "#ffe9a0", tumma, 3))
    o.append(r_(-80, 46, 160, 22, c, 1, 4, tumma, 4))
    for x in (-52, 0, 52):
        o.append(p_("M%d 50 l9 7 l-9 7 l-9 -7 z" % x, "#2a58b0"))
    return "".join(o)


def tahti(c="#d3222a", reuna="#fff", rl=6):
    pts = []
    for i in range(10):
        a = math.pi * i / 5
        r = 100 if i % 2 == 0 else 41
        pts.append("%.1f %.1f" % (math.sin(a) * r, -math.cos(a) * r))
    return p_("M" + " L".join(pts) + " Z", c, reuna, rl) + p_("M0 -84 L20 -28 L0 0 Z", "#ff6a62", o=0.7)


def kypara(c="#24439b", vaalea="#7f9ce0", valko="#ffffff"):
    o = []
    # Töyhtö taaksepäin.
    for i in range(7):
        a = i / 6.0
        x, y = -4 + 92 * math.sin(a * 2.0), -78 - 26 * math.sin(a * 2.4) + 92 * a * a
        o.append(e_(x, y, 25 - 5 * a, 21 - 4 * a, vaalea if i % 2 else "#a9bdf0", c, 4))
    o.append(p_("M-62 78 L-64 -8 Q-60 -78 0 -82 Q56 -78 60 -6 L66 78 Z", c))
    o.append(p_("M-50 66 L-52 -6 Q-48 -62 -14 -69 L-14 66 Z", vaalea, o=0.45))
    o.append(p_("M-64 -10 L60 -10 L74 12 L-70 12 Z", valko, c, 4))
    for i in range(3):
        o.append(r_(-58, 22 + i * 15, 66, 6, valko))
    o.append(r_(-76, 74, 152, 18, c, 1, 5))
    o.append(e_(40, 2, 6, 6, c))
    return "".join(o)


def vaakuna(pun="#c81f24", kulta="#e9c04f"):
    o = [p_("M-70 -62 H70 V4 Q70 60 0 96 Q-70 60 -70 4 Z", "#14100c", kulta, 8), p_("M-54 -48 H54 V4 Q54 48 0 78 Q-54 48 -54 4 Z", pun)]
    for s in (-1, 1):
        o.append(g_(0, 6, 1, p_("M-5 -66 L0 -78 L5 -66 V34 H-5 Z", "#eef0f2", "#50545a", 2) + r_(-18, 34, 36, 7, kulta, 1, 3) + r_(-4, 41, 8, 20, "#5a3517", 1, 2) + e_(0, 64, 6, 6, kulta), s * 40))
    o.append(g_(0, -84, 0.42, kruunu()))
    return "".join(o)


def appelsiini(kuori="#f07a10", hede="#ffd9a0", liha="#ffa426", lehti=True):
    o = [e_(0, 0, 96, 96, kuori), e_(0, 0, 86, 86, hede)]
    for i in range(10):
        a, b = math.radians(i * 36 + 3), math.radians(i * 36 + 33)
        o.append(p_("M%.1f %.1f L%.1f %.1f Q%.1f %.1f %.1f %.1f Z" % (math.sin((a + b) / 2) * 9, -math.cos((a + b) / 2) * 9, math.sin(a) * 74, -math.cos(a) * 74,
            math.sin((a + b) / 2) * 86, -math.cos((a + b) / 2) * 86, math.sin(b) * 74, -math.cos(b) * 74), liha, "#ffbf5c", 3))
    if lehti:
        o.append(p_("M30 -90 Q60 -140 126 -124 Q108 -74 30 -90 Z", "#2f8a34", "#1c5a22", 4) + p_("M34 -92 Q74 -112 118 -120", "none", "#8fd070", 3))
    return "".join(o)


def pantteri():
    m = "#1d1e22"
    o = [p_("M-78 -92 L-28 -62 Q0 -70 28 -62 L78 -92 Q92 -30 78 10 Q62 74 0 92 Q-62 74 -78 10 Q-92 -30 -78 -92 Z", m, "#f3c81e", 5)]
    for s in (-1, 1):
        o.append(p_("M%d -78 L%d -54 L%d -34 Z" % (s * 68, s * 38, s * 66), "#5b4a50"))
        o.append(p_("M%d -22 Q%d -40 %d -18 Q%d -8 %d -22 Z" % (s * 16, s * 38, s * 62, s * 36, s * 16), "#f6d21f"))
        o.append(e_(s * 38, -22, 3.6, 10, "#0a0a0c"))
        o.append(p_("M%d -46 Q%d -52 %d -34" % (s * 10, s * 40, s * 70), "none", "#3a3c44", 7))
        for k in range(3):
            o.append(p_("M%d %d L%d %d" % (s * 26, 30 + k * 7, s * 78, 20 + k * 14), "none", "#c9cbd2", 2.2))
    o.append(p_("M-34 20 Q0 2 34 20 Q36 56 0 64 Q-36 56 -34 20 Z", "#3a3c44"))
    o.append(p_("M-14 10 H14 L0 26 Z", "#e2747c"))
    o.append(p_("M-28 44 Q0 30 28 44 Q22 74 0 76 Q-22 74 -28 44 Z", "#45070a"))
    for x in (-19, 19):
        o.append(p_("M%d 40 h9 l-4.5 20 z" % (x - 4.5), "#fbf6e6"))
    o.append(e_(0, 66, 11, 7, "#d94b52"))
    return "".join(o)


def ohra(c="#8a5c12", peili=1):
    """Ohrantähkä: jyvät ja vihneet."""
    o = [p_("M0 100 Q%d 20 %d -70" % (6 * peili, 30 * peili), "none", c, 4)]
    for i in range(9):
        f = i / 8.0
        x, y = peili * (4 + 25 * f * f), 34 - 100 * f
        for s in (-1, 1):
            o.append('<g transform="translate(%.1f %.1f) rotate(%.1f)">' % (x, y, 12 * peili + s * 26) + e_(0, -9, 5.2, 12, c) + p_("M0 -20 L0 -46", "none", c, 1.5) + "</g>")
    return "".join(o)


# --- Tölkit -------------------------------------------------------------------------------------------------------------

W, H = 1024, 512


def sivu(cx, c, tiedot, til="4,5"):
    """Sivun pikkuteksti ja viivakoodi: tuoteseloste, pantti ja tilavuus."""
    rnd = random.Random(hash(tiedot[0]) % 99 + cx)
    o = []
    for i, r in enumerate(tiedot):
        o.append(t(cx, 104 + i * 15, 8.6, r, c, SANS, 600, 0))
    y = 112 + len(tiedot) * 15
    o.append(r_(cx - 52, y, 104, 74, "#fff", 1, 3))
    x = cx - 45
    while x < cx + 44:
        w = rnd.choice((1.6, 1.6, 3.0, 4.4))
        o.append(r_(x, y + 6, w, 52, "#111"))
        x += w + rnd.choice((1.8, 2.6, 4.2))
    o.append(t(cx, y + 70, 10, "6 410405 0%d%d9" % (rnd.randint(100, 999), rnd.randint(10, 99)), "#111", "Courier,Menlo", 600, 0.5))
    o.append(p_("M%d %d a19 19 0 1 1 -1 0" % (cx - 26, y + 86), "none", c, 3) + p_("M%d %d l9 -4 l-2 10 z" % (cx - 28, y + 86), c))
    o.append(t(cx - 26, y + 110, 11.5, "1 mk", c, BLACK, 900, -0.5))
    o.append(t(cx + 26, y + 104, 15, "0,33 l", c, BLACK, 900))
    if til:
        o.append(t(cx + 26, y + 121, 12.5, til + " til-%", c, SANS, 700))
    return "".join(o)


def reunat(yla, ala, yh=26, ah=24, viiva_=None):
    o = r_(0, 0, W, yh, yla) + r_(0, H - ah, W, ah, ala)
    if viiva_:
        o += r_(0, yh + 5, W, 4, viiva_) + r_(0, H - ah - 9, W, 4, viiva_)
    return o


OLUT = ["OLUT III ÖL", "Vesi, ohramallas, ohra, humala", "Vatten, kornmalt, korn, humle", "Säilytä viileässä ja valolta", "suojattuna. Parasta ennen:", "katso tölkin pohja"]
LIMU = ["VIRVOITUSJUOMA", "Vesi, sokeri, hiilihappo,", "aromit, happamuudensäätöaine", "E330, väri, säilöntäaine E211", "Nautitaan jäähdytettynä", "Parasta ennen: katso pohja"]


def kaksi(f):
    """Sama etupuoli kahdesti: tölkki on oikein päin, tuli se miten tahansa käteen."""
    return "".join('<g transform="translate(%d 0)">%s</g>' % (x, f) for x in (256, 768))


def t_kontio():
    d = lg("a", [(0, "#b88430"), (0.35, "#e3b659"), (0.7, "#cf9a3f"), (1, "#8d5f1f")])
    o = r_(0, 0, W, H, "url(#a)")
    for i in range(0, W, 8):
        o += r_(i, 0, 1.2, H, "#6e4a14", 0.10)
    e = e_(0, 196, 122, 122, "#1a120a") + e_(0, 196, 116, 116, "#efcb78") + e_(0, 196, 110, 110, "none", "#1a120a", 2) + g_(0, 200, 1.04, karhu())
    e += p_("M-176 316 H176 L160 354 L176 392 H-176 L-160 354 Z", "#a4181b", "#1a120a", 5) + t(0, 380, 70, "KONTIO", "#fff3d2", IMPACT, 900, 5, "#1a120a", 9)
    e += t(0, 424, 21, "TÄYTTÄ KONTIOTA", "#1a120a", SERIF, 800, 3) + t(0, 452, 18, "OLUT III ÖL", "#1a120a", SERIF, 700, 2)
    o += kaksi(e) + sivu(512, "#1a120a", OLUT) + sivu(0, "#1a120a", OLUT) + sivu(W, "#1a120a", OLUT)
    return o + reunat("#1a120a", "#1a120a", 30, 26, "#1a120a"), d


def t_lapin_kuuma():
    d = lg("a", [(0, "#0d2a6d"), (0.5, "#1c4fae"), (1, "#0b2459")]) + lg("b", [(0, "#f9e39a"), (0.5, "#d9ad45"), (1, "#a77a20")])
    o = r_(0, 0, W, H, "url(#a)")
    # Yöttömän yön aurinko ja tunturit kiertävät tölkin.
    p1, p2 = "M0 512 V430", "M0 512 V456"
    for i in range(0, 65):
        x = i * 16
        p1 += " L%d %.1f" % (x, 424 - 26 * abs(math.sin(x / W * math.pi * 4 + 0.7)) - 8 * math.sin(x / W * math.pi * 14))
        p2 += " L%d %.1f" % (x, 456 - 18 * abs(math.sin(x / W * math.pi * 6 + 0.2)))
    e = e_(0, 398, 62, 62, "#f6c33d") + e_(0, 398, 46, 46, "#ffe07c")
    o += kaksi(e) + p_(p1 + " L1024 512 Z", "#dfe6f4") + p_(p2 + " L1024 512 Z", "#0a1f4c")
    e = e_(0, 158, 108, 108, "url(#b)") + e_(0, 158, 98, 98, "#0d2a6d") + g_(0, 158, 0.95, kompassi())
    e += r_(-186, 268, 372, 70, "url(#b)", 1, 6) + r_(-180, 274, 360, 58, "#0d2a6d", 1, 4) + t(0, 319, 42, "LAPIN KUUMA", "#fff6d8", SERIF, 900, 2)
    e += t(0, 474, 19, "OLUT III ÖL", "#fff", SERIF, 800, 2)
    o += kaksi(e) + sivu(512, "#fff", OLUT) + sivu(0, "#fff", OLUT) + sivu(W, "#fff", OLUT)
    return o + reunat("url(#b)", "url(#b)", 26, 14), d


def t_koffi():
    d = lg("a", [(0, "#9c0f14"), (0.4, "#dd2327"), (1, "#8e0c11")]) + lg("h", [(0, "#f4f5f7"), (0.5, "#b9bec6"), (1, "#eceef2")])
    o = r_(0, 0, W, H, "url(#a)")
    e = g_(0, 134, 0.68, kruunu())
    e += '<g transform="rotate(-7 0 270)">' + p_("M-190 210 H190 V330 H-190 Z", "url(#h)") + p_("M-190 218 H190 M-190 322 H190", "none", "#1d3c98", 6)
    e += t(0, 312, 112, "KOFFI", "#fff", BLACK, 900, 0, "#1d3c98", 10) + t(0, 312, 112, "KOFFI", "#d61f26", BLACK, 900, 0) + "</g>"
    e += r_(-52, 366, 104, 30, "#1d3c98", 1, 15, "#fff", 3) + t(0, 389, 22, "1819", "#fff", BLACK, 900, 2) + t(0, 432, 24, "OLUT III ÖL", "#fff", SANS, 800, 3)
    o += kaksi(e) + sivu(512, "#fff", OLUT) + sivu(0, "#fff", OLUT) + sivu(W, "#fff", OLUT)
    return o + reunat("url(#h)", "url(#h)", 34, 34, "#fff"), d


def t_erikoinen():
    d = lg("a", [(0, "#0a4d28"), (0.45, "#128a49"), (1, "#083f20")])
    o = r_(0, 0, W, H, "url(#a)") + r_(0, 214, W, 118, "#f7f3e2") + r_(0, 222, W, 5, "#c9a13a") + r_(0, 319, W, 5, "#c9a13a")
    e = g_(0, 144, 0.56, tahti()) + kaari(0, 156, 96, 26, "LAHEN", "#f1d98a", True, BLACK, 0.12)
    e += t(0, 300, 76, "ERIKOINEN", "#0a5a2e", IMPACT, 900, 2, "#fff", 4)
    e += t(0, 384, 44, "III", "#fff", SERIF, 900, 8) + t(0, 420, 20, "OLUT · ÖL", "#f1d98a", SERIF, 800, 4) + g_(-108, 390, 0.5, ohra("#d8b454", -1)) + g_(108, 390, 0.5, ohra("#d8b454", 1))
    o += kaksi(e)
    for x in (0, 512, W):
        o += r_(x - 66, 82, 132, 356, "#0a5a2e") + sivu(x, "#fff", OLUT)
    return o + reunat("#c9a13a", "#c9a13a", 26, 22, "#f1d98a"), d


def t_sinertava():
    d = lg("a", [(0, "#dfe4ee"), (0.4, "#ffffff"), (1, "#cfd6e4")])
    o = r_(0, 0, W, H, "url(#a)")
    # Siniset vinoraidat kiertävät alareunan.
    for i in range(-2, 34):
        o += p_("M%d 512 L%d 404 h13 L%d 512 Z" % (i * 32, i * 32 + 62, i * 32 + 13), "#2a4aa8")
    o += r_(0, 398, W, 7, "#24439b")
    e = g_(0, 164, 0.98, kypara()) + '<g transform="rotate(-6 0 330)">' + t(0, 346, 92, "Sinertävä", "#24439b", KASIALA, 700, 0, "#fff", 10) + "</g>"
    e += r_(-86, 424, 172, 34, "#fff", 1, 8, "#24439b", 4) + t(0, 449, 21, "OLUT III ÖL", "#24439b", SANS, 800, 2)
    o += kaksi(e)
    for x in (0, 512, W):
        o += r_(x - 62, 82, 124, 300, "#fff", 0.6, 6) + sivu(x, "#24439b", OLUT)
    return o + reunat("#24439b", "#24439b", 28, 10, "#24439b"), d


def t_olvo():
    d = lg("a", [(0, "#a87a26"), (0.4, "#ecc868"), (1, "#a06f1e")]) + '<radialGradient id="p"><stop offset="0" stop-color="#e2312c"/><stop offset="1" stop-color="#9a100f"/></radialGradient>'
    o = r_(0, 0, W, H, "url(#a)")
    for i in range(0, H, 6):
        o += r_(0, i, W, 1, "#fff", 0.10)
    e = g_(-122, 176, 0.92, ohra("#7a4d10", -1), -18) + g_(122, 176, 0.92, ohra("#7a4d10", 1), 18)
    e += e_(0, 262, 188, 92, "#fff6da", "#6b3f0c", 4) + e_(0, 262, 174, 79, "url(#p)", "#6d0b0a", 4) + t(0, 296, 98, "OLVO", "#fff6da", BLACK, 900, 0, "#5a0707", 10)
    e += kaari(0, 330, 206, 27, "POSITIIVISESTI", "#4a2806", True, SERIF, 0.06) + t(0, 392, 26, "SAVOLAINEN", "#4a2806", SERIF, 900, 5) + t(0, 424, 20, "OLUT III ÖL", "#4a2806", SERIF, 700, 2)
    o += kaksi(e) + sivu(512, "#3a1f05", OLUT) + sivu(0, "#3a1f05", OLUT) + sivu(W, "#3a1f05", OLUT)
    return o + reunat("#a3130f", "#a3130f", 28, 26, "#fff6da"), d


def t_uljas():
    d = lg("a", [(0, "#2b2622"), (0.5, "#15110e"), (1, "#050403")]) + lg("h", [(0, "#6b431f"), (0.5, "#8a5a2c"), (1, "#3d2410")]) + lg("k", [(0, "#ffe173"), (0.5, "#eeb41c"), (1, "#c07f0c")])
    o = r_(0, 0, W, H, "url(#a)")
    for i in range(5):
        y = 352 + i * 28
        o += r_(0, y, W, 26, "url(#h)")
        for k in range(26):
            o += p_("M%d %.1f q%d 3 %d 0" % ((k * 97 + i * 41) % W, y + 7 + (k * 7) % 14, 20, 40 + (k * 13) % 30), "none", "#2c190a", 1.4, 0.7)
    for x in (0, 512, W):
        for i in range(5):
            o += e_(x, 365 + i * 28, 30, 13, "#c48c4c", "#2c190a", 3) + e_(x, 365 + i * 28, 18, 8, "none", "#7a4c20", 1.6) + e_(x, 365 + i * 28, 8, 3.5, "none", "#7a4c20", 1.6)
    # Uljas on ison miehen siluetti: hattu, parta ja takkuinen tukka.
    e = p_("M-96 196 Q-88 142 -44 134 Q-54 104 -40 82 L-66 76 Q-40 58 0 58 Q40 58 66 76 L40 82 Q54 104 44 134 Q88 142 96 196 Z", "url(#k)")
    e += p_("M-30 106 Q-34 150 0 164 Q34 150 30 106 Q0 118 -30 106 Z", "#241a10") + e_(-13, 96, 4, 3.4, "#241a10") + e_(13, 96, 4, 3.4, "#241a10") + r_(-44, 76, 88, 7, "#241a10")
    e += r_(-178, 200, 356, 122, "url(#k)", 1, 4) + r_(-168, 210, 336, 102, "#0c0907", 1, 3) + t(0, 299, 100, "ULJAS", "url(#k)", IMPACT, 900, 6)
    e += t(0, 338, 0.1, "", "#fff") + r_(-88, 412, 176, 38, "#0c0907", 1, 4, "#eeb41c", 3) + t(0, 439, 22, "OLUT III ÖL", "#ffe173", SERIF, 800, 2)
    o += kaksi(e)
    for x in (0, 512, W):
        o += r_(x - 60, 78, 120, 262, "#15110e") + sivu(x, "#eeb41c", OLUT)
    return o + reunat("url(#k)", "url(#k)", 24, 12), d


def t_karjula():
    d = lg("a", [(0, "#8d0f13"), (0.4, "#d8262b"), (1, "#7d0b0f")])
    o = r_(0, 0, W, H, "url(#a)")
    e = e_(0, 186, 124, 124, "#e9c04f") + e_(0, 186, 116, 116, "#14100c") + kaari(0, 186, 92, 21, "KARJULA OLUT", "#f6e2a2", True, SERIF, 0.1) + kaari(0, 186, 88, 19, "KARJULA ÖL", "#f6e2a2", False, SERIF, 0.1) + g_(0, 192, 0.72, vaakuna())
    e += r_(-190, 322, 380, 74, "#fdf6e4", 1, 2) + r_(-190, 328, 380, 3, "#14100c") + r_(-190, 387, 380, 3, "#14100c") + t(0, 380, 60, "KARJULA", "#c81f24", SERIF, 900, 4, "#14100c", 5) + t(0, 432, 22, "OLUT III ÖL", "#fdf6e4", SERIF, 800, 3)
    o += kaksi(e) + sivu(512, "#fdf6e4", OLUT) + sivu(0, "#fdf6e4", OLUT) + sivu(W, "#fdf6e4", OLUT)
    return o + reunat("#e9c04f", "#e9c04f", 28, 24, "#14100c"), d


def t_jaffis():
    d = lg("a", [(0, "#ff9a1f"), (0.6, "#f4780c"), (1, "#c85606")])
    o = r_(0, 0, W, H, "url(#a)")
    rnd = random.Random(7)
    for i in range(130):
        x, y, r = rnd.random() * W, 40 + rnd.random() * 440, 2 + rnd.random() ** 2 * 11
        o += e_(x, y, r, r, "#ffc166", "#ffe0ad", 1.2, 0.5)
    e = g_(26, 164, 1.05, appelsiini()) + '<g transform="rotate(-9 0 320)">' + t(0, 344, 156, "Jaffis", "#fff", KASIALA, 700, 0, "#1c6a2c", 22) + "</g>"
    e += t(6, 432, 25, "APPELSIINILIMONADI", "#fff", SANS, 800, 2) + t(6, 458, 17, "APELSINLÄSK", "#ffe7bd", SANS, 700, 3)
    o += kaksi(e)
    for x in (0, 512, W):
        o += r_(x - 62, 82, 124, 262, "#e56a08") + sivu(x, "#fff", LIMU, "")
    return o + reunat("#1c6a2c", "#1c6a2c", 26, 26, "#fff"), d


def t_kolaa():
    d = lg("a", [(0, "#8a0709"), (0.45, "#cf1318"), (1, "#6d0406")])
    o = r_(0, 0, W, H, "url(#a)")
    # Valkoinen nauha kiertää tölkin aaltona.
    y1, y2 = [], []
    for i in range(65):
        x = i * 16
        s = math.sin(x / W * math.pi * 4)
        y1.append("%d %.1f" % (x, 372 - 26 * s))
        y2.append("%d %.1f" % (x, 400 - 30 * math.sin(x / W * math.pi * 4 - 0.45)))
    o += p_("M" + " L".join(y1) + " L" + " L".join(reversed(y2)) + " Z", "#fff") + p_("M" + " L".join(v.split()[0] + " %.1f" % (float(v.split()[1]) + 13) for v in y2), "none", "#e9b7b5", 5)
    e = '<g transform="rotate(-8 0 260)">' + t(0, 300, 190, "Kolaa", "#fff", KASIALA, 700, 0, "#5a0204", 12) + "</g>"
    e += t(0, 452, 24, "VIRKISTÄVÄ", "#fff", SANS, 800, 6)
    for x, y, r in ((-120, 120, 9), (-92, 96, 5), (110, 110, 7), (84, 86, 11), (134, 140, 4), (-140, 150, 5)):
        e += e_(x, y, r, r, "none", "#ff8f8c", 2.4, 0.8)
    o += kaksi(e)
    for x in (0, 512, W):
        o += r_(x - 60, 84, 120, 254, "#b40e13", 0.9, 6) + sivu(x, "#fff", LIMU, "")
    return o + reunat("#fff", "#fff", 22, 12), d


def t_pantteri():
    d = lg("a", [(0, "#34353b"), (0.5, "#16171a"), (1, "#060607")])
    o = r_(0, 0, W, H, "url(#a)")
    rnd = random.Random(11)
    for i in range(90):
        x, y = rnd.random() * W, 40 + rnd.random() * 430
        for k in range(3):
            a = rnd.random() * 6.3
            o += e_(x + math.cos(a) * 11, y + math.sin(a) * 9, 6, 4, "#2b2c33", o=0.9)
    # Keltaiset kynnenraadot.
    e = "".join(p_("M%d 40 Q%d 180 %d 330 Q%d 190 %d 40 Z" % (x, x - 20, x - 44, x + 2, x + 15), "#f3c81e") for x in (-128, -100, 128, 156))
    e += g_(0, 176, 1.14, pantteri()) + t(0, 376, 82, "PANTTERI", "#f3c81e", IMPACT, 900, 3, "#000", 14) + t(0, 420, 27, "VAHVA LIMU", "#fff", SANS, 800, 6) + t(0, 448, 17, "ENERGIAJUOMA · ENERGIDRYCK", "#b9bbc4", SANS, 600, 1)
    o += kaksi(e)
    for x in (0, 512, W):
        o += r_(x - 62, 82, 124, 262, "#101114") + sivu(x, "#f3c81e", LIMU, "")
    return o + reunat("#f3c81e", "#f3c81e", 24, 24), d


def t_lonkero():
    d = lg("a", [(0, "#c5cede"), (0.45, "#eef2f8"), (1, "#a9b5c9")])
    o = r_(0, 0, W, H, "url(#a)")
    for y, h, c in ((40, 14, "#2c5aa0"), (62, 6, "#8fa9cf"), (430, 6, "#8fa9cf"), (444, 14, "#2c5aa0")):
        o += r_(0, y, W, h, c)
    e = g_(66, 160, 0.74, appelsiini("#e9c62f", "#fdf3c0", "#f6dd62", False)) + g_(-22, 150, 0.8, p_("M-96 0 A96 96 0 0 1 96 0 Z", "#e9c62f") + p_("M-84 -4 A84 84 0 0 1 84 -4 Z", "#fdf3c0")
        + "".join(p_("M0 -8 L%.1f %.1f L%.1f %.1f Z" % (-math.cos(math.radians(a)) * 74, -8 - math.sin(math.radians(a)) * 68, -math.cos(math.radians(a + 25)) * 74, -8 - math.sin(math.radians(a + 25)) * 68), "#f6dd62", "#fff7cf", 3) for a in range(8, 172, 28)), -24)
    e += r_(-184, 232, 368, 92, "#2c5aa0") + r_(-184, 240, 368, 3, "#fff") + r_(-184, 313, 368, 3, "#fff") + t(0, 299, 64, "LONKERO", "#fff", SANS, 900, 2)
    e += t(0, 364, 30, "GINI &amp; GREIPPI", "#2c5aa0", SANS, 800, 4) + t(0, 400, 20, "LONG DRINK", "#5f7ba6", SANS, 700, 8)
    o += kaksi(e) + sivu(512, "#24487f", ["GINIPOHJAINEN", "PITKÄ JUOMA", "Vesi, gini, greippimehu,", "sokeri, hiilihappo", "Nautitaan kylmänä", "järven rannalla"], "5,5") + "".join(
        sivu(x, "#24487f", ["GINIPOHJAINEN", "PITKÄ JUOMA", "Vesi, gini, greippimehu,", "sokeri, hiilihappo", "Nautitaan kylmänä", "järven rannalla"], "5,5") for x in (0, W))
    return o + reunat("#2c5aa0", "#2c5aa0", 22, 22), d


TOLKIT = {"kontio": t_kontio, "lapin_kuuma": t_lapin_kuuma, "koffi": t_koffi, "erikoinen": t_erikoinen, "sinertava": t_sinertava, "olvo": t_olvo,
    "uljas": t_uljas, "karjula": t_karjula, "jaffis": t_jaffis, "kolaa": t_kolaa, "pantteri": t_pantteri, "lonkero": t_lonkero}


# --- Pullot -------------------------------------------------------------------------------------------------------------

def paperi(x, y, w, h, c, reuna, muoto=0, rl=5):
    """Etiketin paperi: 0 pyöristetty suorakaide, 1 soikio, 2 kilpi, 3 kaariyläreuna."""
    m = 4
    if muoto == 1:
        return e_(x + w / 2, y + h / 2, w / 2 - m, h / 2 - m, c, reuna, rl)
    if muoto == 2:
        d = "M%.1f %.1f H%.1f V%.1f Q%.1f %.1f %.1f %.1f Q%.1f %.1f %.1f %.1f Z" % (x + m, y + m, x + w - m, y + h * 0.62, x + w - m, y + h * 0.9, x + w / 2, y + h - m, x + m, y + h * 0.9, x + m, y + h * 0.62)
        return p_(d, c, reuna, rl)
    if muoto == 3:
        d = "M%.1f %.1f V%.1f Q%.1f %.1f %.1f %.1f V%.1f Z" % (x + m, y + h - m, y + h * 0.2, x + w / 2, y - h * 0.12, x + w - m, y + h * 0.2, y + h - m)
        return p_(d, c, reuna, rl)
    return r_(x + m, y + m, w - 2 * m, h - 2 * m, c, 1, 14, reuna, rl)


def korkki(pohja, reuna, sisus):
    return e_(416, 416, 56, 56, reuna) + e_(416, 416, 51, 51, pohja) + '<g transform="translate(416 416)">%s</g>' % sisus


def pullo(merkki):
    """Etiketti (512 x 352), kaulaetiketti (344 x 112 kohdassa 0,360) ja korkin kansi (112 x 112 kohdassa 360,360)."""
    d = ""
    if merkki == "kontio":
        d = lg("a", [(0, "#efcb78"), (1, "#c99238")])
        o = paperi(0, 0, 512, 352, "url(#a)", "#1a120a", 0, 8) + r_(16, 16, 480, 320, "none", 1, 8, "#1a120a", 2) + g_(256, 122, 0.98, karhu())
        o += p_("M40 222 H472 L452 262 L472 302 H40 L60 262 Z", "#a4181b", "#1a120a", 5) + t(256, 290, 78, "KONTIO", "#fff3d2", IMPACT, 900, 6, "#1a120a", 9) + t(256, 328, 19, "OLUT III ÖL · 33 cl", "#1a120a", SERIF, 800, 2)
        k = paperi(0, 360, 344, 112, "url(#a)", "#1a120a", 0, 6) + t(172, 432, 42, "KONTIO", "#1a120a", IMPACT, 900, 6)
        c = korkki("#d9a94a", "#1a120a", g_(0, 0, 0.42, karhu()))
    elif merkki == "lapin_kuuma":
        d = lg("a", [(0, "#1c4fae"), (1, "#0b2459")]) + lg("b", [(0, "#f9e39a"), (1, "#b98a2a")])
        o = paperi(0, 0, 512, 352, "url(#a)", "url(#b)", 0, 12) + e_(256, 304, 54, 34, "#f6c33d") + p_("M16 330 L90 286 L150 312 L226 270 L300 306 L372 276 L440 312 L496 292 V336 H16 Z", "#dfe6f4") + g_(256, 110, 0.86, kompassi())
        o += r_(34, 204, 444, 66, "url(#b)", 1, 5) + r_(40, 210, 432, 54, "#0d2a6d", 1, 3) + t(256, 256, 48, "LAPIN KUUMA", "#fff6d8", SERIF, 900, 2) + t(256, 328, 17, "OLUT III ÖL · 33 cl", "#0d2a6d", SERIF, 800, 1)
        k = paperi(0, 360, 344, 112, "url(#b)", "#0d2a6d", 0, 6) + t(172, 428, 32, "LAPIN KUUMA", "#0d2a6d", SERIF, 900, 1)
        c = korkki("#143a86", "#e8c766", g_(0, 0, 0.42, kompassi()))
    elif merkki == "koffi":
        d = lg("a", [(0, "#e2282c"), (1, "#980e13")])
        o = paperi(0, 0, 512, 352, "url(#a)", "#f4f5f7", 0, 12) + g_(256, 76, 0.56, kruunu()) + '<g transform="rotate(-6 256 210)">' + r_(26, 148, 460, 116, "#f4f5f7") + p_("M26 156 H486 M26 256 H486", "none", "#1d3c98", 6)
        o += t(256, 246, 112, "KOFFI", "#d61f26", BLACK, 900, 0, "#1d3c98", 9) + "</g>" + t(256, 316, 24, "1819 · OLUT III ÖL", "#fff", SANS, 800, 3)
        k = paperi(0, 360, 344, 112, "#f4f5f7", "#1d3c98", 0, 6) + t(172, 436, 52, "KOFFI", "#d61f26", BLACK, 900, 0)
        c = korkki("#cf1c20", "#f0f0f0", g_(0, -20, 0.26, kruunu()) + t(0, 24, 28, "KOFFI", "#fff", BLACK, 900, 0, "#1d3c98", 4))
    elif merkki == "erikoinen":
        d = lg("a", [(0, "#128a49"), (1, "#07421f")])
        o = paperi(0, 0, 512, 352, "url(#a)", "#c9a13a", 1, 10) + e_(256, 176, 226, 148, "none", "#c9a13a", 3) + r_(20, 138, 472, 92, "#f7f3e2", 1, 4, "#c9a13a", 5) + g_(256, 86, 0.4, tahti())
        o += t(256, 212, 74, "ERIKOINEN", "#0a5a2e", IMPACT, 900, 2) + t(256, 276, 40, "III", "#fff", SERIF, 900, 8) + t(256, 306, 18, "LAHEN PANIMO · 33 cl", "#f1d98a", SERIF, 800, 2)
        k = paperi(0, 360, 344, 112, "url(#a)", "#c9a13a", 0, 7) + g_(60, 416, 0.24, tahti()) + t(196, 432, 38, "LAHEN", "#f1d98a", SERIF, 900, 5)
        c = korkki("#127a42", "#c9a13a", t(0, 9, 22, "ERIKOINEN", "#fff", IMPACT, 900, 1) + g_(0, -28, 0.12, tahti()) + t(0, 34, 18, "III", "#fff", SERIF, 900, 3))
    elif merkki == "sinertava":
        o = paperi(0, 0, 512, 352, "#fbfcff", "#24439b", 3, 9) + g_(256, 142, 0.8, kypara()) + '<g transform="rotate(-5 256 260)">' + t(256, 282, 88, "Sinertävä", "#24439b", KASIALA, 700, 0, "#fff", 10) + "</g>" + t(256, 328, 18, "OLUT III ÖL · 33 cl", "#24439b", SANS, 800, 2)
        k = paperi(0, 360, 344, 112, "#24439b", "#fff", 0, 6) + t(172, 436, 50, "Sinertävä", "#fff", KASIALA, 700, 0)
        c = korkki("#fbfcff", "#24439b", g_(0, -10, 0.3, kypara()) + t(0, 34, 22, "Sinertävä", "#24439b", KASIALA, 700, 0))
    elif merkki == "olvo":
        d = lg("a", [(0, "#f4dc92"), (1, "#c8963a")]) + '<radialGradient id="p"><stop offset="0" stop-color="#e2312c"/><stop offset="1" stop-color="#9a100f"/></radialGradient>'
        o = paperi(0, 0, 512, 352, "url(#a)", "#6b3f0c", 1, 8) + e_(256, 176, 228, 150, "none", "#6b3f0c", 2) + kaari(256, 262, 190, 25, "POSITIIVISESTI", "#4a2806", True, SERIF, 0.06)
        o += e_(256, 184, 196, 80, "#fff6da", "#6b3f0c", 4) + e_(256, 184, 182, 68, "url(#p)", "#6d0b0a", 4) + t(256, 216, 90, "OLVO", "#fff6da", BLACK, 900, 0, "#5a0707", 9) + t(256, 292, 24, "SAVOLAINEN", "#4a2806", SERIF, 900, 4) + t(256, 316, 15, "OLUT III ÖL", "#4a2806", SERIF, 700, 2)
        k = paperi(0, 360, 344, 112, "url(#a)", "#6b3f0c", 0, 6) + e_(172, 416, 120, 38, "url(#p)", "#fff6da", 5) + t(172, 432, 44, "OLVO", "#fff6da", BLACK, 900, 0)
        c = korkki("#dcb14d", "#6b3f0c", e_(0, 0, 47, 23, "#fff6da") + e_(0, 0, 43, 19, "#c01f1c") + t(0, 10, 28, "OLVO", "#fff6da", BLACK, 900, 0))
    elif merkki == "uljas":
        d = lg("h", [(0, "#8a5a2c"), (1, "#4a2c14")]) + lg("k", [(0, "#ffe173"), (1, "#d18f10")])
        o = paperi(0, 0, 512, 352, "#15110e", "url(#k)", 0, 10)
        for i in range(4):
            o += r_(12, 14 + i * 27, 488, 25, "url(#h)") + "".join(p_("M%d %d q14 3 34 0" % (24 + (j * 83 + i * 37) % 430, 22 + i * 27 + (j * 5) % 10), "none", "#2c190a", 1.4, 0.7) for j in range(9))
        o += r_(30, 116, 452, 134, "url(#k)", 1, 4) + r_(40, 126, 432, 114, "#0c0907", 1, 3) + t(256, 226, 114, "ULJAS", "url(#k)", IMPACT, 900, 8) + t(256, 288, 26, "ISON MIEHEN OLUT", "#ffe173", SERIF, 800, 3) + t(256, 322, 18, "OLUT III ÖL · 33 cl", "#d9b25a", SERIF, 700, 2)
        k = paperi(0, 360, 344, 112, "#0c0907", "url(#k)", 0, 7) + t(172, 434, 46, "ULJAS", "url(#k)", IMPACT, 900, 6)
        c = korkki("#15110e", "#eeb41c", r_(-46, -18, 92, 36, "#eeb41c", 1, 2) + r_(-43, -15, 86, 30, "#0c0907") + t(0, 11, 28, "ULJAS", "#ffd23c", IMPACT, 900, 2))
    elif merkki == "karjula":
        d = lg("a", [(0, "#d8262b"), (1, "#8d0f13")])
        o = paperi(0, 0, 512, 352, "url(#a)", "#e9c04f", 2, 10) + g_(256, 118, 0.88, vaakuna()) + r_(24, 206, 464, 66, "#fdf6e4", 1, 2, "#14100c", 4) + t(256, 258, 56, "KARJULA", "#c81f24", SERIF, 900, 4, "#14100c", 5) + t(256, 304, 20, "OLUT III ÖL", "#fdf6e4", SERIF, 800, 2)
        k = paperi(0, 360, 344, 112, "#14100c", "#e9c04f", 0, 7) + t(172, 430, 36, "KARJULA", "#f6e2a2", SERIF, 900, 3)
        c = korkki("#c81f24", "#f6ecd8", e_(0, 0, 37, 37, "#14100c") + g_(0, 2, 0.28, vaakuna()))
    elif merkki == "sandeli":
        rnd = random.Random(5)
        o = paperi(0, 0, 512, 352, pp.KERMA, pp.KULTA, 0, 9) + r_(15, 15, 482, 322, "none", 1, 8, pp.MUSTE, 1.6)
        o += '<g transform="translate(26 96) scale(0.9)">' + pp.maisema(510, 76, rnd) + "</g>" + pp.nimi(256, 238, 108, "Sandels", 390) + pp.rivi(256, 278, 23, "VAHVA JA PEHMEÄ", pp.PUNA, 3, 700) + pp.rivi(256, 312, 18, "OLUT III ÖL / 33 cl", pp.MUSTE, 2, 600)
        k = paperi(0, 360, 344, 112, pp.KERMA, pp.KULTA, 0, 7) + pp.nimi(172, 436, 54, "Sandels", 210)
        c = korkki(pp.KERMA, pp.KULTA, pp.nimi(0, 10, 28, "Sandels", 80))
    elif merkki == "jaffis":
        o = paperi(0, 0, 512, 352, "#fff7e6", "#f07a10", 1, 12) + g_(300, 116, 0.92, appelsiini()) + '<g transform="rotate(-8 256 230)">' + t(256, 238, 148, "Jaffis", "#f07a10", KASIALA, 700, 0, "#1c6a2c", 14) + "</g>" + t(286, 318, 17, "APPELSIINILIMONADI", "#1c6a2c", SANS, 800, 0)
        k = paperi(0, 360, 344, 112, "#f07a10", "#fff", 0, 6) + t(172, 442, 66, "Jaffis", "#fff", KASIALA, 700, 0)
        c = korkki("#f4850f", "#fff3dc", g_(8, -18, 0.24, appelsiini()) + t(0, 26, 36, "Jaffis", "#fff", KASIALA, 700, 0, "#9a4204", 4))
    elif merkki == "kolaa":
        o = paperi(0, 0, 512, 352, "#c01116", "#fff", 0, 10) + p_("M12 262 Q140 200 262 246 T500 230 V262 Q380 262 262 280 T12 296 Z", "#fff") + '<g transform="rotate(-7 256 170)">' + t(256, 212, 190, "Kolaa", "#fff", KASIALA, 700, 0, "#5a0204", 12) + "</g>" + t(256, 326, 23, "VIRKISTÄVÄ · 33 cl", "#fff", SANS, 800, 4)
        k = paperi(0, 360, 344, 112, "#c01116", "#fff", 0, 6) + t(172, 444, 74, "Kolaa", "#fff", KASIALA, 700, 0)
        c = korkki("#c01116", "#f3efe9", t(0, 12, 44, "Kolaa", "#fff", KASIALA, 700, 0, "#5a0204", 4) + p_("M-40 24 Q-10 12 8 22 T42 18", "none", "#fff", 5))
    else:
        raise KeyError(merkki)
    return o + k + c, d


PULLOT = ["kontio", "lapin_kuuma", "koffi", "erikoinen", "sinertava", "olvo", "uljas", "karjula", "sandeli", "jaffis", "kolaa"]


def viina(merkki):
    """Viinapullon etiketti 512 x 480 (85 x 80 mm)."""
    d = ""
    if merkki == "kossu":
        rnd = random.Random(3)
        o = r_(0, 0, 512, 480, "#efe7d2") + r_(10, 10, 492, 460, "none", 1, 0, "#4b3f2c", 2)
        for i in range(60):
            o += e_(rnd.random() * 512, rnd.random() * 480, 6 + 26 * rnd.random(), 4 + 12 * rnd.random(), "#d9c79c", o=0.16)
        o += kaari(256, 420, 336, 50, "KOSSUNKORVAN", "#1d1812", True, KIRJA, 0.05) + t(256, 192, 72, "VIINAA", "#1d1812", SERIF, 900, 6)
        o += '<g transform="translate(20 206) scale(0.92 0.8)">' + pp.maisema(512, 76, rnd, 0.72, (0.12, 0.5)) + pp.pelto(512, 80, 134) + "</g>"
        o += t(256, 350, 32, "KOSSUNKORVA BRÄNNVIN", "#1d1812", KIRJA, 800, 1) + e_(256, 384, 46, 20, "none", "#c4302a", 5) + t(256, 393, 25, "38 %", "#c4302a", SANS, 900) + t(150, 392, 19, "0,5 l", "#1d1812", SANS, 600, 1) + t(362, 392, 19, "50 cl", "#1d1812", SANS, 600, 1)
        o += t(256, 434, 37, "Oy Kirkas Tilkka Ab", "#1d1812", "Snell Roundhand,Brush Script MT", 700) + t(256, 458, 12, "Valmistettu ohrasta · Tillverkat av korn", "#1d1812", SANS, 500, 1)
    elif merkki == "jallu":
        d = lg("a", [(0, "#f3dfa8"), (1, "#d7b465")])
        o = r_(0, 0, 512, 480, "url(#a)") + r_(12, 12, 488, 456, "none", 1, 0, "#7a1713", 9) + r_(26, 26, 460, 428, "none", 1, 0, "#7a1713", 2)
        for x in (-86, 0, 86):
            o += g_(256 + x, 88 - (14 if x == 0 else 0), 0.34, tahti("#b8861f", "#7a1713", 9))
        o += t(256, 216, 92, "Jallu", "#7a1713", "Snell Roundhand,Brush Script MT", 900, 0, "#7a1713", 3) + r_(40, 242, 432, 58, "#7a1713") + t(256, 284, 38, "JALOVIINAA", "#f3dfa8", KIRJA, 900, 5)
        o += g_(112, 352, 0.46, ohra("#7a1713", -1), -16) + g_(400, 352, 0.46, ohra("#7a1713", 1), 16) + t(256, 368, 50, "38 %", "#7a1713", SERIF, 900) + t(256, 402, 22, "KOLMEN TÄHDEN", "#7a1713", KIRJA, 800, 2) + t(256, 440, 17, "KONJAKKIA JA VIINAA · 50 cl", "#7a1713", SANS, 700, 1)
    elif merkki == "minttu":
        d = lg("a", [(0, "#e9f6ef"), (1, "#b9dfcb")])
        lehti = p_("M0 -100 Q74 -70 62 10 Q50 78 0 100 Q-50 78 -62 10 Q-74 -70 0 -100 Z", "#1f9a5a", "#0b5a33", 5) + p_("M0 -92 V96", "none", "#a8ecc6", 5) + "".join(p_("M0 %d L%d %d" % (y, s * (46 - abs(y) * 0.2), y - 26), "none", "#a8ecc6", 3) for y in range(-44, 80, 24) for s in (-1, 1))
        o = r_(0, 0, 512, 480, "url(#a)") + r_(10, 10, 492, 460, "none", 1, 0, "#0b5a33", 7) + g_(196, 126, 0.92, lehti, -34) + g_(316, 126, 0.92, lehti, 34) + g_(256, 116, 1.0, lehti)
        o += t(256, 322, 104, "MINTTU", "#0b5a33", IMPACT, 900, 4, "#fff", 12) + t(256, 370, 28, "PIPARMINTTUVIINA", "#0b5a33", SANS, 800, 2) + t(256, 412, 34, "50 %", "#c4302a", SERIF, 900) + t(256, 446, 18, "RAIKAS KUIN PAKKASAAMU · 50 cl", "#0b5a33", SANS, 700, 1)
    elif merkki == "viski":
        d = lg("a", [(0, "#23201d"), (1, "#0c0a09")]) + lg("k", [(0, "#f7dc86"), (1, "#b2842a")])
        # Hirven sarvet kuin skottiviskissä, mutta hirvi on Kainuusta.
        hirvi = "".join(g_(0, 0, 1, p_("M10 34 Q26 -6 62 -14 Q102 -22 112 -74 Q92 -52 86 -52 L88 -84 Q72 -56 66 -52 L62 -88 Q50 -58 44 -48 L32 -72 Q30 -30 6 6 Z", "url(#k)") if s_ > 0
            else '<g transform="scale(-1 1)">' + p_("M10 34 Q26 -6 62 -14 Q102 -22 112 -74 Q92 -52 86 -52 L88 -84 Q72 -56 66 -52 L62 -88 Q50 -58 44 -48 L32 -72 Q30 -30 6 6 Z", "url(#k)") + "</g>") for s_ in (-1, 1))
        hirvi += p_("M-24 26 Q-46 12 -56 26 Q-40 42 -24 40 L-20 88 Q-20 114 0 116 Q20 114 20 88 L24 40 Q40 42 56 26 Q46 12 24 26 Q0 10 -24 26 Z", "url(#k)", "#0c0a09", 3) + e_(-12, 52, 3.4, 4.4, "#0c0a09") + e_(12, 52, 3.4, 4.4, "#0c0a09") + p_("M-9 100 q3 -5 6 0 M3 100 q3 -5 6 0", "none", "#0c0a09", 4)
        o = r_(0, 0, 512, 480, "url(#a)") + r_(12, 12, 488, 456, "none", 1, 0, "url(#k)", 6) + r_(22, 22, 468, 436, "none", 1, 0, "url(#k)", 1.5) + g_(256, 118, 0.86, hirvi)
        o += t(256, 280, 62, "Old Hirvi", "url(#k)", "Snell Roundhand,Brush Script MT", 900) + t(256, 322, 25, "KAINUU BLEND", "#f3e6c0", KIRJA, 800, 5) + r_(120, 340, 272, 3, "url(#k)") + t(256, 378, 28, "WHISKY", "#f3e6c0", SERIF, 900, 8) + t(256, 420, 18, "40 % · 70 cl · 3 VUOTTA TYNNYRISSÄ", "#cbb98c", SANS, 600, 0)
    elif merkki == "rommi":
        d = lg("a", [(0, "#f7ead0"), (1, "#e2c48c")]) + lg("m", [(0, "#2f86a8"), (1, "#124a6a")])
        vene = p_("M-120 20 H120 Q104 74 60 78 H-66 Q-104 70 -120 20 Z", "#5a2f12", "#2c1606", 4) + p_("M-112 34 H112 M-104 48 H102", "none", "#a5672c", 4) + r_(-4, -108, 8, 130, "#2c1606") + p_("M6 -104 Q74 -60 82 6 H6 Z", "#fbf6e8", "#2c1606", 3) + p_("M-6 -92 Q-60 -46 -66 6 H-6 Z", "#fbf6e8", "#2c1606", 3) + p_("M4 -108 H42 L34 -98 L42 -88 H4 Z", "#c4302a") + p_("M-150 84 q19 -18 38 0 t38 0 t38 0 t38 0 t38 0 t38 0 t38 0 V120 H-150 Z", "url(#m)")
        o = r_(0, 0, 512, 480, "url(#a)") + r_(12, 12, 488, 456, "none", 1, 0, "#7c1c12", 8) + g_(256, 142, 0.96, vene) + t(256, 312, 66, "KAPTEENI", "#7c1c12", SERIF, 900, 2) + r_(40, 330, 432, 50, "#7c1c12") + t(256, 366, 31, "OULUJÄRVEN ROMMI", "#f7ead0", KIRJA, 900, 0) + t(256, 424, 22, "TUMMA · 38 % · 50 cl", "#7c1c12", SANS, 800, 2)
    elif merkki == "viini":
        d = lg("a", [(0, "#fbf6e6"), (1, "#eadfbe")])
        harka = p_("M-104 -66 Q-112 -18 -56 -10 Q-46 -34 0 -34 Q46 -34 56 -10 Q112 -18 104 -66 Q96 -36 58 -38 Q30 -54 0 -54 Q-30 -54 -58 -38 Q-96 -36 -104 -66 Z", "#7a0f1c") + p_("M-50 -24 Q-82 -20 -88 0 Q-62 10 -44 0 L-30 60 Q-22 88 0 90 Q22 88 30 60 L44 0 Q62 10 88 0 Q82 -20 50 -24 Q0 -46 -50 -24 Z", "#7a0f1c") + e_(-22, 6, 6, 5, "#fbf6e6") + e_(22, 6, 6, 5, "#fbf6e6") + e_(0, 72, 17, 11, "#fbf6e6") + e_(-7, 71, 3.4, 3.4, "#7a0f1c") + e_(7, 71, 3.4, 3.4, "#7a0f1c")
        o = r_(0, 0, 512, 480, "url(#a)") + r_(14, 14, 484, 452, "none", 1, 0, "#7a0f1c", 3) + g_(256, 128, 1.06, harka) + t(256, 304, 60, "Härän Veri", "#7a0f1c", "Snell Roundhand,Brush Script MT", 900) + r_(96, 326, 320, 3, "#7a0f1c") + t(256, 366, 27, "PUNAVIINI", "#2a1a14", KIRJA, 800, 8) + t(256, 402, 19, "VINO TINTO · 1994", "#2a1a14", KIRJA, 700, 3) + t(256, 438, 17, "12 % · 75 cl", "#2a1a14", SANS, 600, 1)
    elif merkki == "kotiviini":
        # Maalarinteippiä ja tussia: kotiviini omasta astiasta.
        rnd = random.Random(9)
        reuna = "M6 150 " + " ".join("L%.0f %.0f" % (5 + 9 * rnd.random(), 150 + i * 18) for i in range(1, 10)) + " L6 330 H506 " + " ".join("L%.0f %.0f" % (498 + 9 * rnd.random(), 330 - i * 18) for i in range(1, 10)) + " L506 150 Z"
        o = p_(reuna, "#e6d6a4", "#c9b67c", 2)
        for i in range(24):
            o += p_("M14 %d H498" % (154 + i * 7.4), "none", "#f3e8c4" if i % 2 else "#cdbb84", 1, 0.5)
        tussi = "Marker Felt,Chalkboard,Comic Sans MS"
        o += t(256, 232, 68, "KOTIVIINI", "#1c2a6a", tussi, 700, 2, extra='transform="rotate(-2 256 232)"') + t(256, 300, 46, "mustaherukka -96", "#1c2a6a", tussi, 400)
    elif merkki == "skumppa":
        d = lg("a", [(0, "#fbf4df"), (1, "#e6d5a6")]) + lg("k", [(0, "#f7dc86"), (1, "#b2842a")])
        o = r_(0, 0, 512, 480, "url(#a)") + r_(14, 14, 484, 452, "none", 1, 0, "url(#k)", 10) + g_(256, 104, 0.62, kruunu("#e9c04f", "#8a6418", "#1f3b2a")) + t(256, 246, 84, "Elosee", "#1f3b2a", "Snell Roundhand,Brush Script MT", 900, 0, "#1f3b2a", 2)
        o += r_(60, 276, 392, 48, "#1f3b2a") + t(256, 310, 30, "KUOHUVIINI", "#f7dc86", KIRJA, 900, 5) + t(256, 366, 26, "PUOLIKUIVA · HALVTORR", "#1f3b2a", KIRJA, 700, 1) + t(256, 412, 20, "11,5 % · 75 cl", "#1f3b2a", SANS, 700, 1)
    else:
        raise KeyError(merkki)
    return o, d


VIINAT = ["kossu", "jallu", "minttu", "viski", "rommi", "viini", "kotiviini", "skumppa"]


# --- Lasien painatukset -------------------------------------------------------------------------------------------------

def lasi(merkki):
    """Painatus lasin kyljessä: tausta läpinäkyvä. Kontio-tuoppi, Lapin Kuuma -olutlasi ja Kolaa-lasi."""
    if merkki == "kontio":
        d = lg("a", [(0, "#d8322f"), (1, "#a4181b")]) + lg("b", [(0, "#f3d28a"), (1, "#c9923a")])
        o = g_(104, 196, 1.25, ohra("#d79a45", -1), -16) + g_(408, 196, 1.25, ohra("#d79a45", 1), 16)
        o += p_("M256 178 L470 248 L434 380 L256 436 L78 380 L42 248 Z", "url(#b)", "#1a120a", 8)
        o += p_("M256 196 L450 258 L418 370 L256 420 L94 370 L62 258 Z", "url(#a)", "#1a120a", 3)
        o += g_(256, 142, 1.28, karhu())
        o += p_("M34 260 H478 L462 306 L478 352 H34 L50 306 Z", "url(#a)", "#1a120a", 6) + t(256, 340, 96, "KONTIO", "#fff8e6", IMPACT, 900, 6, "#1a120a", 12)
        o += p_("M136 414 Q256 446 376 414 L392 462 Q256 500 120 462 Z", "url(#b)", "#1a120a", 6) + kaari(256, -24, 467, 32, "OLUT · ÖL", "#1a120a", False, SERIF, 0.16, 900)
        return o, d
    if merkki == "lapin_kuuma":
        d = lg("a", [(0, "#2b63cf"), (0.5, "#153a8f"), (1, "#0a2058")]) + lg("b", [(0, "#fbe7a6"), (0.5, "#d9ad45"), (1, "#a77a20")])
        d += lg("c", [(0, "#f7c948"), (1, "#e0531c")])
        kilpi = "M256 14 Q392 22 470 96 L470 372 Q400 470 256 500 Q112 470 42 372 L42 96 Q120 22 256 14 Z"
        o = p_(kilpi, "url(#b)") + g_(256, 256, 0.935, '<g transform="translate(-256 -256)">' + p_(kilpi, "url(#a)") + "</g>")
        o += e_(256, 190, 74, 74, "url(#c)") + e_(256, 190, 52, 52, "#ffe58a")
        o += p_("M60 214 L128 168 L176 200 L256 146 L330 204 L388 166 L452 214 L452 240 H60 Z", "#e6ecf8") + p_("M60 226 L150 198 L236 222 L320 196 L452 228 L452 250 H60 Z", "#0a1f4c")
        o += t(256, 92, 30, "YÖTTÖMÄN YÖN", "#fbe7a6", SERIF, 800, 2)
        o += r_(26, 244, 460, 142, "url(#b)", 1, 10) + r_(34, 252, 444, 126, "#0a2058", 1, 7)
        o += t(256, 310, 66, "LAPIN", "#fff6d8", SERIF, 900, 8) + t(256, 368, 62, "KUUMA", "#fff6d8", SERIF, 900, 5)
        o += t(256, 424, 26, "OLUT III ÖL", "#fbe7a6", SERIF, 800, 3)
        return o, d
    o = '<g transform="rotate(-9 256 250)">' + t(256, 292, 214, "Kolaa", "#ffffff", KASIALA, 700, 0, "#c4161b", 26) + "</g>"
    o += p_("M54 372 Q170 326 268 356 T466 330 L460 352 Q360 390 262 378 T58 394 Z", "#ffffff", "#c4161b", 5)
    return o, ""


LASIT = ["kontio", "lapin_kuuma", "kolaa"]


def aja(kohde, w, h, sisus, defs):
    s = '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><defs>%s</defs>%s</svg>' % (w, h, w, h, defs, sisus)
    subprocess.run(["rsvg-convert", "-o", kohde], input=s.encode(), check=True)


def main():
    k = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "juomat")
    os.makedirs(k, exist_ok=True)
    for n, f in TOLKIT.items():
        aja(os.path.join(k, "tolkki_%s.png" % n), W, H, *f())
    for n in PULLOT:
        aja(os.path.join(k, "pullo_%s.png" % n), 512, 480, *pullo(n))
    for n in VIINAT:
        aja(os.path.join(k, "viina_%s.png" % n), 512, 480, *viina(n))
    for n in LASIT:
        aja(os.path.join(k, "lasi_%s.png" % n), 512, 512, *lasi(n))


if __name__ == "__main__":
    main()
