"""Nahkatöiden kuviokartan piirtotyökalut (kuvio.py: liivi, pentin_kuvio.py: bootsit, vyö ja solki): lehdet, varret, ruusukkeet,
tikit ja kolmen kanavan tallennus. alusta() ensin, sitten piirto; P = funktio, joka muuttaa metrit kuvapisteiksi."""
import math, os, subprocess, tempfile

W = H = 0
MM = 3000.0  # px / m
MAARITTELYT = ''
kork = kulta = tumma = None


def alusta(w, h, maarittelyt=''):
    global W, H, MAARITTELYT, kork, kulta, tumma
    W, H, MAARITTELYT = w, h, maarittelyt
    kork, kulta, tumma = Kerros(128), Kerros(0), Kerros(0)  # korkeus (128 = pinta), kulta (153 = lanka, 255 = metalli), tumma nahka
    return kork, kulta, tumma


class Kerros:
    def __init__(self, tausta):
        self.o = ['<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d"><defs>'
                  '%s</defs><rect width="100%%" height="100%%" fill="%s"/>' % (W, H, MAARITTELYT, harmaa(tausta))]

    def lisaa(self, s):
        self.o.append(s)

    def tallenna(self, polku):
        open(polku, 'w').write('\n'.join(self.o) + '</svg>')


def harmaa(v):
    return 'rgb(%d,%d,%d)' % (v, v, v)


def d_pisteet(P, kiinni=True):
    return 'M' + ' L'.join('%.1f,%.1f' % p for p in P) + (' Z' if kiinni else '')


def alue(d, korkeus=None, tummuus=None, reuna=3.0):
    if korkeus is not None:
        kork.lisaa('<path d="%s" fill="%s" stroke="%s" stroke-width="%.1f" stroke-linejoin="round"/>' % (d, harmaa(korkeus), harmaa(korkeus), reuna))
    if tummuus is not None:
        tumma.lisaa('<path d="%s" fill="%s" fill-rule="evenodd"/>' % (d, harmaa(tummuus)))


def tikki(d, paksuus=3.6, piste=9.5, vali=5.0):
    """Tikkirivi: kultalanka koholla, reiät lankojen päissä."""
    kork.lisaa('<path d="%s" fill="none" stroke="%s" stroke-width="%.1f"/>' % (d, harmaa(96), paksuus + 2.5))
    for k, v in ((kork, 178), (kulta, 153)):
        k.lisaa('<path d="%s" fill="none" stroke="%s" stroke-width="%.1f" stroke-dasharray="%.1f %.1f" stroke-linecap="round"/>' % (d, harmaa(v), paksuus, piste - paksuus, vali + paksuus))


def lehti(P, x, y, kulma, pituus, leveys, kaari=0.25, k=172, taso=60):
    """Akanttimainen lehti: kolme liuskaa, keskisuoni viilletty. kulma radiaaneina (0 = oikea, + = ylös), mitat metreinä."""
    def yksi(kulma, pit, lev, kaari):
        ca, sa = math.cos(kulma), math.sin(kulma)

        def q(u, v):
            v += kaari * pit * u * u / (pit * pit) * pit if pit else 0
            return P(x + u * ca - v * sa, y + u * sa + v * ca)
        a, b, c, d, e, f, g = q(0, 0), q(pit * 0.25, lev * 0.62), q(pit * 0.7, lev * 0.5), q(pit, 0), q(pit * 0.62, -lev * 0.55), q(pit * 0.2, -lev * 0.5), q(pit * 0.5, 0)
        s = 'M%.1f,%.1f C%.1f,%.1f %.1f,%.1f %.1f,%.1f C%.1f,%.1f %.1f,%.1f %.1f,%.1f Z' % (a + b + c + d + e + f + a)
        return s, 'M%.1f,%.1f Q%.1f,%.1f %.1f,%.1f' % (a + g + q(pit * 0.82, 0))
    liuskat = [yksi(kulma + 0.75, pituus * 0.55, leveys * 0.6, kaari * 0.6), yksi(kulma - 0.7, pituus * 0.55, leveys * 0.6, -0.1), yksi(kulma, pituus, leveys, kaari)]
    for i, (s, suoni) in enumerate(liuskat):
        # tumma viillon ura lehden ympärillä, lehti koholla
        kork.lisaa('<path d="%s" fill="%s" stroke="%s" stroke-width="4"/>' % (s, harmaa(k - 10 + i * 5), harmaa(84)))
        kork.lisaa('<path d="%s" fill="none" stroke="%s" stroke-width="2.4"/>' % (suoni, harmaa(112)))
        tumma.lisaa('<path d="%s" fill="%s" stroke="%s" stroke-width="3"/>' % (s, harmaa(taso), harmaa(255)))


def varsi(P, pts, paksuus, k=176, taso=60):
    d = d_pisteet([P(*p) for p in pts], False)
    for kr, a, b in ((kork, 84, k), (tumma, 255, taso)):
        kr.lisaa('<path d="%s" fill="none" stroke="%s" stroke-width="%.1f" stroke-linecap="round" stroke-linejoin="round"/>' % (d, harmaa(a), paksuus + 4))
        kr.lisaa('<path d="%s" fill="none" stroke="%s" stroke-width="%.1f" stroke-linecap="round" stroke-linejoin="round"/>' % (d, harmaa(b), paksuus))


def kukka(P, x, y, r):
    """Ruusuke: kahdeksan terälehteä ja kultainen keskusta."""
    for i in range(8):
        a = math.tau * i / 8
        cx, cy = P(x + math.cos(a) * r * 0.62, y + math.sin(a) * r * 0.62)
        for kr, tv, rv in ((kork, 182, 84), (tumma, 40, 255)):
            kr.lisaa('<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" transform="rotate(%.1f %.1f %.1f)" fill="%s" stroke="%s" stroke-width="3"/>' % (
                cx, cy, r * MM * 0.42, r * MM * 0.24, math.degrees(math.atan2(cy - P(x, y)[1], cx - P(x, y)[0])), cx, cy, harmaa(tv), harmaa(rv)))
    cx, cy = P(x, y)
    kork.lisaa('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="%s" stroke="%s" stroke-width="3"/>' % (cx, cy, r * MM * 0.27, harmaa(205), harmaa(84)))
    kulta.lisaa('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="%s"/>' % (cx, cy, r * MM * 0.25, harmaa(255)))


def kiehkura(P, cx, cy, r0, alku, kierros, suunta=1, lehtia=7, koko=1.0):
    """Köynnöskiehkura: spiraalivarsi, ulkokehällä lehdet, keskellä ruusuke. Palauttaa varren alkupisteen."""
    pts, n = [], 60
    for i in range(n + 1):
        t = i / n
        a = alku + suunta * math.tau * kierros * t
        r = r0 * (1 - 0.62 * t)
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    for j in range(lehtia):
        t = 0.04 + 0.62 * j / max(lehtia - 1, 1)
        i = int(t * n)
        p, q = pts[i], pts[i + 1]
        tang = math.atan2(q[1] - p[1], q[0] - p[0])
        ko = (0.0165 - 0.0075 * t) * koko
        lehti(P, p[0], p[1], tang - suunta * 0.75, ko, ko * 0.62, suunta * 0.3)
    varsi(P, pts, 6.0 * koko)
    kukka(P, cx, cy, r0 * 0.33)
    return pts[0]


def bez(p0, p1, p2, p3, n=20):
    out = []
    for i in range(n + 1):
        t = i / n
        u = 1 - t
        out.append(tuple(u ** 3 * a + 3 * u * u * t * b + 3 * u * t * t * c + t ** 3 * d for a, b, c, d in zip(p0, p1, p2, p3)))
    return out


def pohjanappi(d_clip, tunnus, x0, y0, x1, y1):
    """Painettu pohja: tasavälein lyöty helmileima kuvion taustalle."""
    kork.lisaa('<clipPath id="%s"><path d="%s"/></clipPath><g clip-path="url(#%s)">' % (tunnus, d_clip, tunnus))
    y = y0
    i = 0
    while y < y1:
        x = x0 + (3.2 if i % 2 else 0)
        while x < x1:
            kork.lisaa('<circle cx="%.1f" cy="%.1f" r="2.1" fill="%s"/>' % (x, y, harmaa(122)))
            x += 6.4
        y += 5.6
        i += 1
    kork.lisaa('</g>')


# Kirjaimet (oma leveäpäätteinen lännenkirjain, korkeus 100): kultalangalla kirjottu, reunassa tumma ura.
KIRJAIMET = {
    'P': (84, 'M0,0 H56 C80,0 84,16 84,29 C84,44 78,58 56,58 H36 V86 H48 V100 H0 V86 H12 V14 H0 Z M36,14 V44 H52 C60,44 61,36 61,29 C61,22 60,14 52,14 Z'),
    'E': (76, 'M0,0 H74 V30 H60 V15 H36 V41 H46 V32 H58 V66 H46 V56 H36 V85 H62 V68 H76 V100 H0 V86 H12 V14 H0 Z'),
    'N': (100, 'M0,0 H34 L66,58 V14 H54 V0 H100 V14 H88 V100 H66 L34,40 V86 H46 V100 H0 V86 H12 V14 H0 Z'),
    'T': (84, 'M0,0 H84 V32 H70 V15 H54 V86 H66 V100 H18 V86 H30 V15 H14 V32 H0 Z'),
    'I': (46, 'M0,0 H46 V14 H35 V86 H46 V100 H0 V86 H11 V14 H0 Z'),
    'K': (98, 'M0,0 H46 V14 H35 V42 L62,14 H54 V0 H94 V14 H86 L58,43 L88,86 H98 V100 H56 V86 H61 L43,58 L35,66 V86 H46 V100 H0 V86 H11 V14 H0 Z'),
    'R': (92, 'M0,0 H58 C80,0 85,14 85,28 C85,42 78,50 68,53 L82,86 H92 V100 H66 L48,57 H36 V86 H48 V100 H0 V86 H12 V14 H0 Z M36,14 V43 H52 C60,43 61,36 61,28 C61,21 60,14 52,14 Z'),
    'U': (100, 'M0,0 H46 V14 H35 V66 C35,80 42,85 50,85 C58,85 65,80 65,66 V14 H54 V0 H100 V14 H89 V66 C89,92 72,101 50,101 C28,101 12,92 12,66 V14 H0 Z'),
}


def tallenna(ulos, esikatselu=None):
    with tempfile.TemporaryDirectory() as tmp:
        for nimi, k in (('r', kork), ('g', kulta), ('b', tumma)):
            k.tallenna('%s/%s.svg' % (tmp, nimi))
            subprocess.run(['rsvg-convert', '%s/%s.svg' % (tmp, nimi), '-o', '%s/%s.png' % (tmp, nimi)], check=True)
        # Korkeus pehmennetään, jotta viilloista tulee viistoja; muut kanavat terävinä.
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', tmp + '/r.png', '-i', tmp + '/g.png', '-i', tmp + '/b.png', '-filter_complex',
                        '[0]format=gray,gblur=sigma=1.3[r];[1]format=gray[g];[2]format=gray,gblur=sigma=0.7[b];[g][b][r]mergeplanes=0x001020:gbrp,format=rgb24', '-frames:v', '1', ulos], check=True)
        if esikatselu:
            import shutil
            shutil.copy(tmp + '/r.png', esikatselu)
    print('%s %dx%d' % (ulos, W, H))
