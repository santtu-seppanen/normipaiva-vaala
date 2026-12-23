#!/usr/bin/env python3
"""Pentin nahkaliivin kuviokartta (assets/characters/nahkaliivi_kuvio.png): kohokuviot, kultalanka ja tumma nahka.

Käyttö: python3 tools/liivi/kuvio.py [--esikatselu polku.png]   (rsvg-convert ja ffmpeg)
Kaikki muodot (köynnökset, tähti, seppele, kirjaimet) piirretään tässä, ei valmiita kuvia eikä fontteja.

Kartta on kaava lepoasennon mitoissa (m), shaders/nahkaliivi.gdshader lukee sen samoilla vakioilla:
  vasen osa 0,24 m: etukappale (peilikuvana molemmille puolille), x = |kulma pystyakselin ympäri| * 0,15 m
  oikea osa 0,40 m: selkä, x = -0,2...0,2 m (takaa katsottuna oikein päin)
  y = 1,02...1,56 m
Kanavat: R = korkeus (128 = pinta), G = kulta (0,6 = lanka, 1 = metalli), B = tumma nahka (kaarroke, pohjan painanta).
"""
import math, os, sys

from piirto import *

Y0, Y1 = 1.02, 1.56
W, H = int(0.64 * MM), int((Y1 - Y0) * MM)
JUURI = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def F(x, y):  # etukappale
    return x * MM, (Y1 - y) * MM


def B(x, y):  # selkä: takaa katsottuna vasen on hahmon vasen, joten +x (hahmon vasen) on kartassa vasemmalla
    return (0.24 + 0.2 - x) * MM, (Y1 - y) * MM


kork, kulta, tumma = alusta(W, H, '<clipPath id="etu"><rect x="0" y="0" width="%d" height="%d"/></clipPath>' % (0.24 * MM, H))


def kaarroke(reuna, sisa, tunnus, tikit):
    """Kaarroke (reuna = ulkoviiva): toinen nahka päällä, reunassa kaksoistikki, sisällä painettu tausta (sisa)."""
    alue(reuna, 158, 205, 2.0)
    kork.lisaa('<path d="%s" fill="%s"/>' % (sisa, harmaa(104)))
    tumma.lisaa('<path d="%s" fill="%s"/>' % (sisa, harmaa(255)))
    bb = [tuple(map(float, t.split(','))) for t in sisa.replace('M', ' ').replace('L', ' ').replace('Z', ' ').split() if ',' in t]
    pohjanappi(sisa, tunnus, min(p[0] for p in bb), min(p[1] for p in bb), max(p[0] for p in bb), max(p[1] for p in bb))
    for t in tikit:
        tikki(t)


def viiva(P, pts):
    return d_pisteet([P(*p) for p in pts], False)


def siirra(pts, dy):
    return [(x, y + dy) for x, y in pts]


# ---------- Etukappale ----------
# Kaarroke: olkapäältä rintaan, kärki alaspäin.
ala = bez((0.02, 1.372), (0.06, 1.366), (0.08, 1.352), (0.092, 1.336)) + bez((0.092, 1.336), (0.104, 1.352), (0.13, 1.366), (0.2, 1.37))[1:]
reuna = d_pisteet([F(*p) for p in [(0.02, 1.56)] + ala + [(0.24, 1.37), (0.24, 1.56)]])
sisa_ala = [(max(0.0745 + (y - 1.36) * 0.05, x), y + 0.0135) for x, y in ala if 0.066 < x < 0.118]
oikea = [(0.116, 1.38), (0.124, 1.40), (0.139, 1.425), (0.158, 1.446)]
vasen = [(0.152, 1.462), (0.125, 1.462), (0.104, 1.446), (0.09, 1.42), (0.079, 1.39)]
sisa = d_pisteet([F(*p) for p in sisa_ala + oikea + vasen])
kaarroke(reuna, sisa, 'e1', [viiva(F, siirra(ala, 0.0035)), viiva(F, siirra(ala, 0.0072))])
runko = bez((0.0935, 1.358), (0.083, 1.385), (0.115, 1.395), (0.107, 1.42)) + bez((0.107, 1.42), (0.105, 1.435), (0.13, 1.437), (0.147, 1.453))[1:]
for i, (s, ko) in enumerate([(5, 0.017), (9, 0.018), (13, 0.018), (17, 0.018), (21, 0.018), (26, 0.018), (31, 0.017), (36, 0.015)]):
    p, q = runko[s], runko[min(s + 1, len(runko) - 1)]
    a = math.atan2(q[1] - p[1], q[0] - p[0])
    lehti(F, p[0], p[1], a + (0.8 if i % 2 else -0.8), ko, ko * 0.6, 0.3 if i % 2 else -0.3)
varsi(F, runko, 6)
kukka(F, 0.0935, 1.36, 0.0105)
kukka(F, 0.1105, 1.408, 0.0075)
# Läppätasku: pussi, läppä kärjellä ja kaksoistikki; napin paikka läpän kärjessä (amatoori_asu.gd TASKU).
tx, ty, tw = 0.163, 1.157, 0.041
pussi = [(tx - tw, ty - 0.004)] + bez((tx - tw, ty - 0.055), (tx - tw, ty - 0.077), (tx - tw * 0.6, ty - 0.08), (tx, ty - 0.08), 10) + bez(
    (tx, ty - 0.08), (tx + tw * 0.6, ty - 0.08), (tx + tw, ty - 0.077), (tx + tw, ty - 0.055), 10) + [(tx + tw, ty - 0.004)]
alue(d_pisteet([F(*p) for p in pussi]), 150, 40, 2)


def sisaan(pts, m, cx, cy):
    return [(x + (m if x < cx else -m) * min(1, abs(x - cx) / 0.02), y + (m if y < cy else -m)) for x, y in pts]


tikki(viiva(F, sisaan(pussi, 0.0036, tx, ty)))
lehti(F, tx, ty - 0.071, math.pi / 2, 0.022, 0.012, 0.0, 178, 70)
for s in (-1, 1):
    lehti(F, tx + s * 0.003, ty - 0.069, math.pi / 2 - s * 0.95, 0.021, 0.011, -s * 0.3, 176, 70)
    lehti(F, tx + s * 0.006, ty - 0.068, math.pi / 2 - s * 1.6, 0.018, 0.009, s * 0.35, 174, 70)
lappa = [(tx - tw - 0.002, ty + 0.003), (tx - tw - 0.002, ty - 0.019)] + bez((tx - tw - 0.002, ty - 0.019), (tx - 0.02, ty - 0.022), (tx - 0.012, ty - 0.028), (tx, ty - 0.037), 10) + bez(
    (tx, ty - 0.037), (tx + 0.012, ty - 0.028), (tx + 0.02, ty - 0.022), (tx + tw + 0.002, ty - 0.019), 10) + [(tx + tw + 0.002, ty + 0.003)]
kork.lisaa('<path d="%s" fill="%s" stroke="%s" stroke-width="5"/>' % (d_pisteet([F(*p) for p in siirra(lappa, -0.0012)]), harmaa(92), harmaa(92)))
alue(d_pisteet([F(*p) for p in lappa]), 176, 215, 2)
tikki(viiva(F, sisaan(lappa, 0.0036, tx, ty - 0.014)[1:-1]))
tikki(viiva(F, [(tx - tw, ty - 0.0005), (tx + tw, ty - 0.0005)]))

# ---------- Selkä ----------
puoli = bez((0.0, 1.342), (0.018, 1.366), (0.05, 1.376), (0.078, 1.35)) + bez((0.078, 1.35), (0.1, 1.374), (0.13, 1.384), (0.2, 1.386))[1:]
ala = [(-x, y) for x, y in reversed(puoli)] + puoli[1:]
reuna = d_pisteet([B(*p) for p in [(-0.2, 1.56)] + ala + [(0.2, 1.56)]])
sis = [(x, y + 0.014) for x, y in ala if abs(x) < 0.128]
sisa = d_pisteet([B(*p) for p in sis + [(0.132, 1.41), (0.136, 1.448), (0.117, 1.463), (0.084, 1.461), (0.068, 1.444), (0.04, 1.424), (0.0, 1.417),
                                        (-0.04, 1.424), (-0.068, 1.444), (-0.084, 1.461), (-0.117, 1.463), (-0.136, 1.448), (-0.132, 1.41)]])
kaarroke(reuna, sisa, 's1', [viiva(B, siirra(ala, 0.0035)), viiva(B, siirra(ala, 0.0072))])
for s in (-1, 1):
    P = (lambda s: lambda x, y: B(s * x, y))(s)
    varsi(P, bez((0.004, 1.366), (0.02, 1.402), (0.045, 1.372), (0.075, 1.374)), 6)
    varsi(P, bez((0.05, 1.38), (0.075, 1.372), (0.09, 1.378), (0.099, 1.395)), 6)
    kiehkura(P, 0.0465, 1.399, 0.0165, -2.6, 1.15, -1, 6, 0.72)
    kiehkura(P, 0.1, 1.425, 0.0275, -1.45, 1.3, 1, 9, 1.0)
    for (x, y, a, ko) in ((0.018, 1.388, 0.9, 0.016), (0.026, 1.384, -0.9, 0.012), (0.072, 1.374, -0.9, 0.013), (0.08, 1.377, 1.7, 0.02), (0.07, 1.39, 1.9, 0.02), (0.068, 1.412, 1.6, 0.02), (0.117, 1.395, -0.2, 0.014)):
        lehti(P, x, y, a, ko, ko * 0.6, 0.25)
kukka(B, 0, 1.377, 0.0115)
lehti(B, 0, 1.389, math.pi / 2, 0.021, 0.012, 0)

KX, KY = 0.0, 1.206  # selän merkin keskus


def napa(r, a):  # a asteina ylhäältä myötäpäivään katsojan silmin
    return B(KX - r * math.sin(math.radians(a)), KY + r * math.cos(math.radians(a)))


# Painettu pyöreä pohja ja köysirenkaat.
ympyra = d_pisteet([napa(0.0615, a) for a in range(0, 360, 4)])
kork.lisaa('<path d="%s" fill="%s"/>' % (ympyra, harmaa(106)))
tumma.lisaa('<path d="%s" fill="%s"/>' % (ympyra, harmaa(235)))
cx, cy = napa(0, 0)
pohjanappi(ympyra, 's2', cx - 190, cy - 190, cx + 190, cy + 190)
for r in (0.0625, 0.0375):
    for kr, tv in ((kork, 84), (tumma, 255)):
        kr.lisaa('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="none" stroke="%s" stroke-width="13"/>' % (cx, cy, r * MM, harmaa(tv)))
    n = int(math.tau * r * MM / 9)
    for i in range(n):  # punos: vinot säikeet
        a = 360.0 * i / n
        p, q = napa(r - 0.0014, a - 150.0 / (r * MM)), napa(r + 0.0014, a + 150.0 / (r * MM))
        kork.lisaa('<line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke="%s" stroke-width="5.4" stroke-linecap="round"/>' % (p + q + (harmaa(188),)))
        kulta.lisaa('<line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke="%s" stroke-width="5" stroke-linecap="round"/>' % (p + q + (harmaa(153),)))
# Laakeriseppele renkaiden välissä: kaksi oksaa alhaalta ylös.
for s in (-1, 1):
    varsi(B, [(KX + s * 0.05 * math.sin(math.radians(180 - i * 8)), KY + 0.05 * math.cos(math.radians(180 - i * 8))) for i in range(22)], 4)
    for i in range(11):
        a = math.radians(174 - i * 15.5)
        x, y = KX + s * 0.05 * math.sin(a), KY + 0.05 * math.cos(a)
        tang = math.atan2(math.sin(a), -s * math.cos(a))
        for v in (0.6, -0.6):
            lehti(B, x, y, tang + v, 0.0135, 0.0068, -v * 0.25, 178, 60)
# Tähti: viistot tahkot, harjat korkeimmalla.
tr, ti = 0.0325, 0.0128
for i in range(5):
    for s in (-1, 1):
        C, T, N = napa(0, 0), napa(tr, i * 72), napa(ti, i * 72 + s * 36)
        ux, uy = T[0] - C[0], T[1] - C[1]
        t = ((N[0] - C[0]) * ux + (N[1] - C[1]) * uy) / (ux * ux + uy * uy)
        foot = (C[0] + ux * t, C[1] + uy * t)
        gid = 't%d%d' % (i, s + 1)
        kork.lisaa('<linearGradient id="%s" gradientUnits="userSpaceOnUse" x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>' % (
            (gid,) + foot + N + (harmaa(236), harmaa(140))))
        kork.lisaa('<path d="%s" fill="url(#%s)"/>' % (d_pisteet([C, T, N]), gid))
taht = d_pisteet([napa(tr if i % 2 == 0 else ti, i * 36) for i in range(10)])
kulta.lisaa('<path d="%s" fill="%s"/>' % (taht, harmaa(255)))
tumma.lisaa('<path d="%s" fill="%s"/>' % (taht, harmaa(0)))

def kaariteksti(sana, r, korkeus, ylos=True, vali=13):
    """Sana kaarelle: r = kirjainten keskikorkeuden säde. ylos = kaari merkin päällä, muuten alla."""
    sk = korkeus / 100.0
    yht = sum(KIRJAIMET[k][0] for k in sana) + vali * (len(sana) - 1)
    u = -yht / 2.0
    for k in sana:
        lev, d = KIRJAIMET[k]
        a = math.degrees((u + lev / 2.0) * sk / r)
        px, py = napa(r, a if ylos else 180 - a)
        rot = a if ylos else -a
        m = 'translate(%.2f %.2f) rotate(%.2f) scale(%.4f) translate(%.1f -50)' % (px, py, rot, sk * MM, -lev / 2.0)
        ohut = 1.0 / (sk * MM)
        kork.lisaa('<g transform="%s"><path d="%s" fill="%s" stroke="%s" stroke-width="%.1f" fill-rule="evenodd" stroke-linejoin="round"/>' % (m, d, harmaa(92), harmaa(92), 9 * ohut))
        kork.lisaa('<path d="%s" fill="url(#satiini)" fill-rule="evenodd"/></g>' % d)
        kulta.lisaa('<path transform="%s" d="%s" fill="%s" fill-rule="evenodd"/>' % (m, d, harmaa(153)))
        tumma.lisaa('<path transform="%s" d="%s" fill="none" stroke="%s" stroke-width="%.1f"/>' % (m, d, harmaa(255), 9 * ohut))
        u += lev + vali


kork.lisaa('<pattern id="satiini" width="6" height="6" patternUnits="userSpaceOnUse" patternTransform="rotate(35)"><rect width="6" height="6" fill="%s"/><rect width="6" height="2" fill="%s"/></pattern>' % (harmaa(205), harmaa(170)))
kaariteksti('PENTTI', 0.087, 0.0315, vali=22)
kaariteksti('KIERTUE', 0.0825, 0.0215, False, 24)
for s in (-1, 1):  # pienet tähdet sanojen väleissä
    x, y = napa(0.083, s * 83)
    P = [(x + math.sin(math.tau * i / 10) * (21 if i % 2 == 0 else 8.5), y - math.cos(math.tau * i / 10) * (21 if i % 2 == 0 else 8.5)) for i in range(10)]
    kork.lisaa('<path d="%s" fill="%s" stroke="%s" stroke-width="4"/>' % (d_pisteet(P), harmaa(205), harmaa(92)))
    kulta.lisaa('<path d="%s" fill="%s"/>' % (d_pisteet(P), harmaa(255)))
# Kiristysremmi ja solki vyötäröllä.
ry = 1.079
remmi = [(-0.098, ry), (-0.09, ry + 0.0085), (0.09, ry + 0.0085), (0.098, ry), (0.09, ry - 0.0085), (-0.09, ry - 0.0085)]
kork.lisaa('<path d="%s" fill="%s" stroke="%s" stroke-width="6"/>' % (d_pisteet([B(*p) for p in siirra(remmi, -0.0012)]), harmaa(92), harmaa(92)))
alue(d_pisteet([B(*p) for p in remmi]), 176, 225, 2)
for s in (-1, 1):
    tikki(viiva(B, [(-0.088, ry + s * 0.0055), (0.088, ry + s * 0.0055)]))
x, y = B(0, ry)
for kr, tv in ((kork, 80), (tumma, 255)):
    kr.lisaa('<rect x="%.1f" y="%.1f" width="78" height="72" rx="13" fill="none" stroke="%s" stroke-width="17"/>' % (x - 39, y - 36, harmaa(tv)))
kork.lisaa('<rect x="%.1f" y="%.1f" width="78" height="72" rx="13" fill="none" stroke="%s" stroke-width="11"/><rect x="%.1f" y="%.1f" width="8" height="70" fill="%s"/>' % (x - 39, y - 36, harmaa(236), x - 4, y - 34, harmaa(220)))
kulta.lisaa('<rect x="%.1f" y="%.1f" width="78" height="72" rx="13" fill="none" stroke="%s" stroke-width="11"/><rect x="%.1f" y="%.1f" width="8" height="70" fill="%s"/>' % (x - 39, y - 36, harmaa(255), x - 4, y - 34, harmaa(255)))

ulos = os.path.join(JUURI, 'assets', 'characters', 'nahkaliivi_kuvio.png')
tallenna(ulos, sys.argv[sys.argv.index('--esikatselu') + 1] if '--esikatselu' in sys.argv else None)
