#!/usr/bin/env python3
"""Pentin bootsien, vyön ja soljen kuviokartta (assets/characters/pentin_kuvio.png), samat kanavat ja työkalut kuin liivissä.

Käyttö: python3 tools/liivi/pentin_kuvio.py [--esikatselu polku.png]   (rsvg-convert ja ffmpeg)
Alueet (scripts/pentin_asu.gd laskee UV:t samoilla vakioilla, mitat metreinä):
  varsi: x = 0 (edessä tai takana keskellä) ... VX (sivusauma), y = lepoasennon korkeus YA...YB; peilataan neljään osaan
  terä:  x = kiertokulma jalan päältä sivulle (0...KX), y = lepoasennon z (ZA...ZB)
  vyö:   VL pitkä toistuva pala, korkeus VK
  solki: 0,1 x 0,078 m kaksinkertaisella tarkkuudella
"""
import math, os, sys

from piirto import *

W, H = 1280, 1024
JUURI = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
VX, YA, YB = 0.105, 0.075, 0.395
SUU, NOTKO = 0.388, 0.042  # varren suu sivulla ja lovi edessä ja takana
KX, ZA, ZB = 0.07, -0.08, 0.245
VL, VK = 0.12, 0.038


def V(x, y):
    return 8 + x * MM, 8 + (YB - y) * MM


def K(x, z):
    return 360 + x * MM, 8 + (ZB - z) * MM


def R(x, y):
    return 646 + x * MM, 20 + (VK - y) * MM


def S(x, y):
    return 930 + x * MM * 2, 440 - y * MM * 2


def suu(x):  # varren suun korkeus (sama kaava pentin_asu.gd:ssä)
    return SUU - NOTKO * (1.0 - min(x / VX, 1.0)) ** 1.5


rajat = {'v': (8, 8, VX * MM, (YB - YA) * MM), 'k': (360, 8, KX * MM, (ZB - ZA) * MM), 'r': (610, 14, (VL + 0.024) * MM, VK * MM + 12), 's': (610, 180, 640, 520)}
kork, kulta, tumma = alusta(W, H, ''.join('<clipPath id="%s"><rect x="%.1f" y="%.1f" width="%.1f" height="%.1f"/></clipPath>' % ((n,) + r) for n, r in rajat.items()))


def rajaa(nimi):
    for k in (kork, kulta, tumma):
        k.lisaa('</g>' if nimi is None else '<g clip-path="url(#%s)">' % nimi)


def viiva(P, pts):
    return d_pisteet([P(*p) for p in pts], False)


def rivi(P, pts):
    return d_pisteet([P(*p) for p in pts])


xs = [VX * i / 24.0 for i in range(25)]
# --- Varsi: suussa kaitale kaksoistikillä, sen alla painettu pohja köynnöksineen, nilkassa sileä nahka.
rajaa('v')
kaitale = [(x, 0.4) for x in xs] + [(x, suu(x) - 0.024 - 0.010 * math.cos(math.pi * x / VX) ** 2) for x in reversed(xs)]
pohja = [(x, suu(x) - 0.030 - 0.010 * math.cos(math.pi * x / VX) ** 2) for x in xs] + [(VX, 0.150), (VX * 0.8, 0.158), (VX * 0.5, 0.176), (VX * 0.2, 0.158), (0, 0.150)]
alue(rivi(V, pohja), 108, 245, 2.0)
pohjanappi(rivi(V, pohja), 'pv', 8, 8, 8 + VX * MM, 8 + (YB - YA) * MM)
alue(rivi(V, kaitale), 158, 205, 2.0)
for a in (0.0275, 0.0245):
    tikki(viiva(V, [(x, suu(x) + 0.0275 - a - 0.021 - 0.010 * math.cos(math.pi * x / VX) ** 2 + 0.0002) for x in xs]))
tikki(viiva(V, [(x, suu(x) - 0.006) for x in xs]))
for a in (0.0045, 0.0085):
    tikki(viiva(V, [(x, y - a) for x, y in reversed(pohja[25:])]))
# Köynnös: päävarsi kiemurtelee ylös, kiehkurat vuoroin molemmin puolin, latvassa ja tyvessä akanttilehdet.
runko = bez((0.052, 0.180), (0.105, 0.215), (0.0, 0.250), (0.052, 0.285)) + bez((0.052, 0.285), (0.08, 0.303), (0.075, 0.318), (0.058, 0.330))
for i, (p, q) in enumerate(zip(runko[1:], runko[2:])):
    if i % 4 == 1:
        a = math.atan2(q[1] - p[1], q[0] - p[0])
        for s in (1, -1):
            lehti(V, p[0], p[1], a + s * 0.8, 0.019, 0.0105, s * 0.25)
varsi(V, runko, 7.5)
kiehkura(V, 0.031, 0.222, 0.0205, -0.5, 1.25, 1, 7, 1.0)
kiehkura(V, 0.074, 0.262, 0.0205, math.pi - 0.4, 1.25, 1, 7, 1.0)
kiehkura(V, 0.030, 0.300, 0.0165, -0.6, 1.2, 1, 6, 0.85)
lehti(V, 0.058, 0.330, 1.35, 0.024, 0.013, 0.1)
for s in (1, -1):
    lehti(V, 0.052, 0.182, -math.pi / 2 + s * 1.15, 0.020, 0.011, s * 0.2)
    lehti(V, 0.0 if s > 0 else VX, 0.262 if s > 0 else 0.216, math.pi / 2, 0.026, 0.014, 0)
    kukka(V, 0.0 if s > 0 else VX, 0.256 if s > 0 else 0.210, 0.0095)
kukka(V, 0.052, 0.181, 0.0085)
# Vetolenkki sivusauman päällä ja sauman nauha.
lenkki = [(VX - 0.0125, 0.4), (VX - 0.0125, SUU - 0.062), (VX - 0.004, SUU - 0.069), (VX + 0.01, SUU - 0.069), (VX + 0.01, 0.4)]
for k, a in ((kork, 88), (tumma, 255)):
    k.lisaa('<path d="%s" fill="none" stroke="%s" stroke-width="7"/>' % (viiva(V, lenkki), harmaa(a)))
for k, a, b in ((kork, 84, 186), (tumma, 255, 150)):
    k.lisaa('<path d="%s" fill="none" stroke="%s" stroke-width="16"/><path d="%s" fill="none" stroke="%s" stroke-width="10"/>' % ((viiva(V, [(VX, 0.07), (VX, 0.4)]), harmaa(a)) * 1 + (viiva(V, [(VX, 0.07), (VX, 0.4)]), harmaa(b))))
alue(rivi(V, lenkki), 184, 185, 2.0)
tikki(viiva(V, [(VX - 0.0098, 0.4), (VX - 0.0098, SUU - 0.061), (VX - 0.003, SUU - 0.0663), (VX + 0.01, SUU - 0.0663)]))
rajaa(None)

# --- Terä: kärjessä siipikärki, jonka reuna on kaareva, kantakappale ja päällä kaksi kiehkuraa.
rajaa('k')
karki = [(0.0, 0.128), (0.006, 0.141), (0.016, 0.148), (0.026, 0.143), (0.036, 0.130), (0.050, 0.108), (0.075, 0.085)]
kr = []
for a, b in zip(karki, karki[1:]):
    kr += [(a[0] + (b[0] - a[0]) * t / 6.0, a[1] + (b[1] - a[1]) * t / 6.0) for t in range(6)]
kr = [(0.0, 0.127)] + [(x, 0.150 - 0.024 * (1 - x / 0.02) ** 2 if x < 0.02 else 0.150 - 24.0 * (x - 0.02) ** 2) for x in [0.075 * i / 30.0 for i in range(31)]]
alue(rivi(K, kr + [(0.075, 0.26), (0.0, 0.26)]), 160, 205, 2.0)
for a in (0.0032, 0.0062):
    tikki(viiva(K, [(x, z + a) for x, z in kr]))
kukka(K, 0.0, 0.176, 0.0115)
for s in (1, -1):
    lehti(K, 0.0, 0.176 + s * 0.012, s * math.pi / 2, 0.020, 0.011, 0)
lehti(K, 0.010, 0.176, 0.5, 0.018, 0.010, 0.2)
lehti(K, 0.010, 0.174, -0.5, 0.018, 0.010, -0.2)
# Rintakoristeen tikkaus jalkapöydällä (kolme sisäkkäistä liekkiä).
for i in range(3):
    o = 0.0055 * i
    tikki(viiva(K, bez((0.0, 0.112 - o * 1.5), (0.020 - o, 0.110 - o), (0.012 - o * 0.4, 0.080), (0.032 - o, 0.066 + o * 0.6))))
kanta = [(0.075, 0.052), (0.060, 0.040), (0.048, 0.020), (0.044, -0.01), (0.046, -0.04), (0.044, -0.09), (0.08, -0.09)]
kp = []
for a, b in zip(kanta, kanta[1:]):
    kp += [(a[0] + (b[0] - a[0]) * t / 5.0, a[1] + (b[1] - a[1]) * t / 5.0) for t in range(5)]
alue(rivi(K, kp + [kanta[-1]]), 158, 205, 2.0)
for a in (0.0032, 0.0062):
    tikki(viiva(K, [(x + a, z - a * 0.5) for x, z in kp[:28]]))
rajaa(None)

# --- Vyö: aaltoileva köynnös tummalla painetulla pohjalla, reunoissa kultatikki. Toistuva pala: piirretään kolmesti.
rajaa('r')
alue(rivi(R, [(-0.02, 0.0065), (VL + 0.02, 0.0065), (VL + 0.02, VK - 0.0065), (-0.02, VK - 0.0065)]), 108, 245, 1.0)
pohjanappi(rivi(R, [(-0.02, 0.0065), (VL + 0.02, 0.0065), (VL + 0.02, VK - 0.0065), (-0.02, VK - 0.0065)]), 'pr', 604, 20 + 0.006 * MM, 1060, 20 + (VK - 0.006) * MM)
for kier in (-1, 0, 1):
    x0 = kier * VL
    aalto = [(x0 + VL * i / 48.0, VK / 2 + 0.0062 * math.sin(math.tau * i / 48.0)) for i in range(49)]
    for i in range(2, 48, 6):
        p, q = aalto[i], aalto[i + 1]
        a = math.atan2(q[1] - p[1], q[0] - p[0])
        for s in (1, -1):
            lehti(R, p[0], p[1], a + s * 0.85, 0.0125, 0.0072, s * 0.25)
    varsi(R, aalto, 5.0)
    kukka(R, x0 + VL * 0.25, VK / 2 - 0.0035, 0.0078)
    kukka(R, x0 + VL * 0.75, VK / 2 + 0.0035, 0.0078)
for y in (0.0037, VK - 0.0037):
    # tikin jakson pitää mahtua palaan tasan: 360 px / 24 = 15 px
    tikki('M%.1f,%.1f L%.1f,%.1f' % (R(-0.02, y) + R(VL + 0.02, y)), 3.4, 10.0, 5.0)
rajaa(None)

# --- Solki: soikea kohokuva, köysireuna, laakerinlehdet, iso P ja kaksi tähteä; kaikki metallia, patina syvänteissä.
rajaa('s')
A, C = 0.047, 0.0355


def soikio(k, n=90):
    return [(A * k * math.cos(math.tau * i / n), C * k * math.sin(math.tau * i / n)) for i in range(n)]


kulta.lisaa('<rect x="610" y="180" width="640" height="520" fill="%s"/>' % harmaa(255))
kork.lisaa('<path d="%s" fill="%s"/>' % (rivi(S, soikio(1.0)), harmaa(196)))
kork.lisaa('<path d="%s" fill="%s"/>' % (rivi(S, soikio(0.93)), harmaa(96)))
tumma.lisaa('<path d="%s" fill="%s"/>' % (rivi(S, soikio(0.93)), harmaa(255)))
for i in range(96):  # köysi
    a = math.tau * i / 96
    p = S(A * 0.845 * math.cos(a - 0.03), C * 0.83 * math.sin(a - 0.03))
    q = S(A * 0.925 * math.cos(a + 0.03), C * 0.925 * math.sin(a + 0.03))
    for k, v in ((kork, 206), (tumma, 0)):
        k.lisaa('<line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke="%s" stroke-width="10" stroke-linecap="round"/>' % (p + q + (harmaa(v),)))
kork.lisaa('<path d="%s" fill="%s"/>' % (rivi(S, soikio(0.79)), harmaa(120)))
tumma.lisaa('<path d="%s" fill="%s"/>' % (rivi(S, soikio(0.79)), harmaa(200)))
pohjanappi(rivi(S, soikio(0.79)), 'ps', 610, 180, 1250, 700)
for s in (-1, 1):  # laakerinlehdet kirjaimen ympärillä
    kaari = [(s * A * 0.64 * math.sin(math.radians(165 - 8 * i)), C * 0.62 * math.cos(math.radians(165 - 8 * i))) for i in range(16)]
    for i in range(1, 15, 2):
        p, q = kaari[i], kaari[i + 1]
        a = math.atan2(q[1] - p[1], q[0] - p[0])
        for v in (0.65, -0.65):
            lehti(S, p[0], p[1], a + v, 0.0098, 0.0058, -v * 0.25, 200, 40)
    varsi(S, kaari, 7, 206, 20)
lev, d = KIRJAIMET['P']
sk = 0.030 * MM * 2 / 100.0
px, py = S(0, 0)
m = 'translate(%.2f %.2f) scale(%.4f) translate(%.1f -50)' % (px, py, sk, -lev / 2.0)
kork.lisaa('<g transform="%s"><path d="%s" fill="%s" stroke="%s" stroke-width="9" fill-rule="evenodd" stroke-linejoin="round"/><path d="%s" fill="%s" fill-rule="evenodd"/></g>' % (m, d, harmaa(70), harmaa(70), d, harmaa(236)))
tumma.lisaa('<g transform="%s"><path d="%s" fill="none" stroke="%s" stroke-width="9" stroke-linejoin="round"/><path d="%s" fill="%s" fill-rule="evenodd"/></g>' % (m, d, harmaa(255), d, harmaa(0)))
for s in (-1, 1):
    x, y = S(0, s * C * 0.655)
    P = [(x + math.sin(math.tau * i / 10) * (23 if i % 2 == 0 else 9.5), y - math.cos(math.tau * i / 10) * (23 if i % 2 == 0 else 9.5)) for i in range(10)]
    kork.lisaa('<path d="%s" fill="%s" stroke="%s" stroke-width="5"/>' % (d_pisteet(P), harmaa(225), harmaa(80)))
    tumma.lisaa('<path d="%s" fill="%s"/>' % (d_pisteet(P), harmaa(0)))
rajaa(None)

tallenna(os.path.join(JUURI, 'assets', 'characters', 'pentin_kuvio.png'), sys.argv[sys.argv.index('--esikatselu') + 1] if '--esikatselu' in sys.argv else None)
