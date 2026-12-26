#!/usr/bin/env python3
"""Paltaniemen kuvakirkon maalaukset (assets/paltaniemi/*.png): kolme piilokuvapelin maalausta (scripts/kuvakirkko_game.gd FRAMES, samat mitat
ja piilokuvien paikat), neljä seinän soikiota rokokookehyksineen ja kehyksen köynnösfriisi. Kaikki piirretään tässä koodilla.

Esikuva: Emanuel Granbergin katto- ja seinämaalaukset 1778-1781 (Paltaniemen kirkko): sinivihreä taivas pilvineen ja lentävine enkeleineen, Aatami
ja Eeva eläinten keskellä, soikiot okranvärisissä rokokookehyksissä suoraan valkoisella laudoituksella, lautojen saumat maalauksen läpi. Aiheet ja
värit ovat esikuvan mukaan, mutta kuvat ovat omia sommitelmia: valokuvia ei ole käytetty.

Työvaiheet: muodot täytetään pyöreästi varjostettuina (etäisyys reunasta -> pinnan kaltevuus -> valo ylävasemmalta), poimut ja ääriviivat
siveltimellä, sitten koko kuva vedetään siveltimen suuntaan (viivaintegraali kuvan omien reunojen suunnassa) ja vanhennetaan (lautojen
saumat, lakan halkeamat, kellastuma).

Ajo: python3 tools/kuvakirkko_maalaukset.py [aihe ...]   (ilman aiheita kaikki; numpy, scipy ja Pillow)
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from scipy.spatial import cKDTree

ULOS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "paltaniemi")
S = 5  # työkuvan pikseliä yksikköä kohden (yksikkö = piilokuvapelin pikseli)
VALMIS = 2.5  # valmiin kuvan pikseliä yksikköä kohden
VALO = np.array([-0.5, -0.62, 0.6])
VALO /= np.linalg.norm(VALO)

IHO = (0.87, 0.67, 0.5)
IHO2 = (0.78, 0.56, 0.4)
PUNA = (0.68, 0.18, 0.12)
SINI = (0.16, 0.33, 0.47)
VIHR = (0.2, 0.38, 0.27)
OKRA = (0.8, 0.58, 0.22)
VALK = (0.9, 0.86, 0.77)
RUSK = (0.38, 0.24, 0.14)
TUMMA = (0.13, 0.09, 0.07)


def kaari(pts, umpi=True, sub=10):
    """Catmull-Rom pisteiden läpi. Piste kahdesti peräkkäin = terävä kulma."""
    p = np.array(pts, float)
    n = len(p)
    out = []
    for i in range(n if umpi else n - 1):
        a, b, c, d = (p[(i + k) % n] if umpi else p[min(max(i + k, 0), n - 1)] for k in (-1, 0, 1, 2))
        if np.allclose(b, c):
            continue
        t = np.linspace(0, 1, sub, endpoint=False)[:, None]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    if not umpi:
        out.append(p[-1:])
    return np.concatenate(out)


def kohina(h, w, koko, siemen, okt=4):
    """Pehmeä fraktaalikohina 0..1, koko = isoimman laikun koko pikseleinä."""
    rng = np.random.default_rng(siemen)
    out = np.zeros((h, w), np.float32)
    amp = 1.0
    summa = 0.0
    for _ in range(okt):
        gh, gw = max(2, int(h / koko) + 3), max(2, int(w / koko) + 3)
        g = rng.random((gh, gw)).astype(np.float32)
        z = nd.zoom(g, (h / (gh - 2.0) , w / (gw - 2.0)), order=3)[:h, :w]
        if z.shape != (h, w):
            z = np.pad(z, ((0, h - z.shape[0]), (0, w - z.shape[1])), mode="edge")
        out += amp * z
        summa += amp
        amp *= 0.5
        koko = max(koko / 2.0, 2.0)
    out /= summa
    return np.clip((out - out.min()) / (out.max() - out.min() + 1e-6), 0, 1)


class Taulu:
    def __init__(self, w, h, siemen=1):
        self.w, self.h = w, h
        self.W, self.H = int(w * S), int(h * S)
        self.a = np.zeros((self.H, self.W, 3), np.float32)
        self.rng = np.random.default_rng(siemen)
        self.siemen = siemen

    # --- Perusosat ---
    def pystyvari(self, vyot, y0=0.0, y1=None):
        """Pystysuuntainen liuku: vyot = [(y, väri), ...]."""
        y1 = self.h if y1 is None else y1
        i0, i1 = int(y0 * S), int(y1 * S)
        yy = np.arange(i0, i1) / S
        for k in range(3):
            self.a[i0:i1, :, k] = np.interp(yy, [v[0] for v in vyot], [v[1][k] for v in vyot])[:, None]

    def laikuta(self, c, maara, koko, siemen, y0=0.0, y1=None, terava=0.0):
        """Kohinalaikut värillä c (pilvien varjot, maan sävyt)."""
        y1 = self.h if y1 is None else y1
        i0, i1 = int(y0 * S), int(y1 * S)
        n = kohina(i1 - i0, self.W, koko * S, siemen)
        if terava > 0:
            n = np.clip((n - 0.5) * terava + 0.5, 0, 1)
        rr = np.arange(i1 - i0) / max(i1 - i0, 1)  # laikut häipyvät alueen ylä- ja alareunaan
        haivy = np.clip((1 - rr) * 4, 0, 1) * (np.clip(rr * 6, 0, 1) if i0 > 0 else 1.0)
        m = (n * maara * haivy[:, None])[..., None]
        self.a[i0:i1] = self.a[i0:i1] * (1 - m) + np.array(c, np.float32) * m

    def _maski(self, q, pehmeys=0.0):
        """Monikulmion peitto omassa ruudussaan: (maski, x0, y0) tai None."""
        q = np.asarray(q) * S
        pad = int(4 + pehmeys * S * 3)
        x0, y0 = int(max(0, math.floor(q[:, 0].min()) - pad)), int(max(0, math.floor(q[:, 1].min()) - pad))
        x1, y1 = int(min(self.W, math.ceil(q[:, 0].max()) + pad)), int(min(self.H, math.ceil(q[:, 1].max()) + pad))
        if x1 <= x0 or y1 <= y0:
            return None
        im = Image.new("L", (x1 - x0, y1 - y0), 0)
        ImageDraw.Draw(im).polygon([(float(p[0] - x0), float(p[1] - y0)) for p in q], fill=255)
        m = nd.gaussian_filter(np.asarray(im, np.float32) / 255.0, 0.8 + pehmeys * S)
        return m, x0, y0

    def _sekoita(self, m, x0, y0, c):
        h, w = m.shape
        ala = self.a[y0:y0 + h, x0:x0 + w]
        self.a[y0:y0 + h, x0:x0 + w] = ala * (1 - m[..., None]) + c * m[..., None]

    def muoto(self, pts, c, r=8.0, umpi=True, sileä=True, reuna=0.7, pehmeys=0.0, varjo=0.42, kiilto=0.0, poimut=(), peitto=1.0, leikkaa=None):
        """Pyöreästi varjostettu muoto. r = reunan pyöristys (yksikköä), reuna = ääriviivan peitto, poimut = [(pisteet, leveys, tummuus)]."""
        q = kaari(pts) if sileä else np.array(pts, float)
        t = self._maski(q, pehmeys)
        if t is None:
            return
        m, x0, y0 = t
        rr = r * S
        dt = nd.distance_transform_edt(m > 0.5)
        d = np.minimum(dt, rr)
        kork = np.sqrt(np.maximum(rr * rr - (rr - d) ** 2, 0))
        kork = nd.gaussian_filter(kork, max(1.0, rr * 0.12))
        gy, gx = np.gradient(kork)
        nz = 1.0 / np.sqrt(1 + gx * gx + gy * gy)
        lam = np.clip(-gx * nz * VALO[0] - gy * nz * VALO[1] + nz * VALO[2], 0, 1)
        for p, lev, tum in poimut:
            v = self._viiva(p, lev, x0, y0, m.shape)
            lam = lam * (1 - v * max(tum, 0)) + (v * -min(tum, 0)) * 0.5
        lam = lam + (kohina(m.shape[0], m.shape[1], 9 * S, int(self.rng.integers(1 << 30)), 3) - 0.5) * 0.16
        c = np.array(c, np.float32)
        tumma = c * varjo * np.array([0.92, 0.92, 1.02], np.float32) + np.array([0.02, 0.012, 0.015], np.float32)
        vaalea = np.clip(c * 1.16 + np.array([0.07, 0.06, 0.03], np.float32), 0, 1)
        u = np.clip((lam - 0.18) / 0.72, 0, 1)[..., None]
        col = np.where(u < 0.55, tumma + (c - tumma) * (u / 0.55), c + (vaalea - c) * ((u - 0.55) / 0.45))
        if kiilto:
            col = col + (np.clip(lam - 0.9, 0, 0.1) * 10 * kiilto)[..., None]
        mm = m * peitto
        if leikkaa is not None:
            mm = mm * leikkaa[y0:y0 + m.shape[0], x0:x0 + m.shape[1]]
        self._sekoita(mm, x0, y0, col)
        if reuna > 0:
            lev = 0.55 * S
            e = np.exp(-(np.abs(dt - lev * 0.8) / lev) ** 2) * (m > 0.5)
            e *= 0.35 + 0.65 * np.clip(1.15 - lam, 0, 1)  # ääriviiva vahvin varjon puolella
            if leikkaa is not None:
                e = e * leikkaa[y0:y0 + m.shape[0], x0:x0 + m.shape[1]]
            self._sekoita((e * reuna * peitto).astype(np.float32), x0, y0, np.array(TUMMA, np.float32))

    def _viiva(self, p, lev, x0, y0, muoto):
        """Oheneva siveltimenveto maskina annetussa ruudussa."""
        q = kaari(p, False, 8) * S - np.array([x0, y0])
        im = Image.new("L", (muoto[1], muoto[0]), 0)
        dr = ImageDraw.Draw(im)
        n = len(q)
        for i in range(n):
            t = i / max(n - 1, 1)
            w = lev * S * 0.5 * (0.25 + 0.75 * math.sin(math.pi * min(1.0, 0.12 + t * 0.88)))
            dr.ellipse([q[i][0] - w, q[i][1] - w, q[i][0] + w, q[i][1] + w], fill=255)
            if i:
                dr.line([tuple(q[i - 1]), tuple(q[i])], fill=255, width=max(1, int(w * 2)))
        return nd.gaussian_filter(np.asarray(im, np.float32) / 255.0, max(0.7, lev * S * 0.16))

    def veto(self, p, lev, c, peitto=1.0, leikkaa=None):
        """Siveltimenveto väreillä kuvaan."""
        q = np.array(p, float) * S
        pad = lev * S + 6
        x0, y0 = int(max(0, q[:, 0].min() - pad)), int(max(0, q[:, 1].min() - pad))
        x1, y1 = int(min(self.W, q[:, 0].max() + pad)), int(min(self.H, q[:, 1].max() + pad))
        if x1 - x0 < 2 or y1 - y0 < 2:
            return
        v = self._viiva(p, lev, x0, y0, (y1 - y0, x1 - x0)) * peitto
        if leikkaa is not None:
            v = v * leikkaa[y0:y1, x0:x1]
        self._sekoita(v, x0, y0, np.array(c, np.float32))

    def raaja(self, p, lev, c, r=None, reuna=0.7, **k):
        """Raaja keskiviivan pisteistä ja leveyksistä."""
        q = kaari(p, False, 6)
        w = np.interp(np.linspace(0, len(p) - 1, len(q)), np.arange(len(p)), lev) / 2
        t = np.gradient(q, axis=0)
        t /= np.linalg.norm(t, axis=1)[:, None] + 1e-9
        n = np.stack([-t[:, 1], t[:, 0]], 1)
        alku = [q[0] - t[0] * w[0] * 0.7]
        loppu = [q[-1] + t[-1] * w[-1] * 0.7]
        piiri = np.concatenate([alku, q + n * w[:, None], loppu, (q - n * w[:, None])[::-1]])
        self.muoto(piiri, c, r if r else max(lev) * 0.5, sileä=False, reuna=reuna, **k)

    def soikio(self, x, y, rx, ry, c, kulma=0.0, **k):
        a = np.linspace(0, 2 * math.pi, 28, endpoint=False)
        ca, sa = math.cos(kulma), math.sin(kulma)
        p = np.stack([x + rx * np.cos(a) * ca - ry * np.sin(a) * sa, y + rx * np.cos(a) * sa + ry * np.sin(a) * ca], 1)
        self.muoto(p, c, k.pop("r", min(rx, ry)), sileä=False, **k)

    # --- Aiheet ---
    def pilvi(self, x, y, lev, kork, c=(0.86, 0.83, 0.77), varjo=(0.4, 0.47, 0.54), n=22, siemen=0, peitto=0.92):
        """Kumpupilvi: pyöreitä palloja takaa eteen, valo ylhäältä vasemmalta."""
        rng = np.random.default_rng(siemen + int(x * 7 + y * 13))
        osat = []
        for _ in range(n):
            u = rng.uniform(-1, 1)
            v = rng.uniform(-1, 0.6) * (1 - 0.6 * u * u)
            osat.append((v, x + u * lev / 2, y + v * kork / 2, rng.uniform(0.16, 0.34) * kork * (1.2 - 0.6 * abs(u))))
        for v, px, py, r in sorted(osat):
            t = (v + 1) / 1.6
            cc = np.array(c) * (1 - 0.42 * t) + np.array(varjo) * 0.42 * t
            self.soikio(px, py, r * 1.25, r, cc, reuna=0.0, pehmeys=0.35 + r * 0.03, varjo=0.62, peitto=peitto)

    def siipi(self, x, y, pit, kulma, puoli=1, c=(0.88, 0.86, 0.8), sulkia=9):
        """Enkelinsiipi: olkapää (x, y), pituus, suunta (rad) ja kaareutumispuoli."""
        def suunta(a):
            return np.array([math.cos(a), math.sin(a)])
        o = np.array([x, y])
        kyyn = o + suunta(kulma) * pit * 0.42
        for rivi, (osuus, lev, sav) in enumerate([(1.0, 0.13, 0.84), (0.62, 0.12, 0.95), (0.36, 0.11, 1.04)]):
            for i in range(sulkia):
                u = i / (sulkia - 1)
                a = kulma + puoli * (0.1 + 1.25 * u)
                alku = o + (kyyn - o) * (1.0 - 0.75 * u) * (1.0 if rivi < 2 else 0.9)
                l = pit * osuus * (0.72 - 0.34 * u)
                loppu = alku + suunta(a - puoli * 0.1) * l
                kesk = (alku + loppu) / 2 + suunta(a + puoli * math.pi / 2) * l * -0.07
                s = np.array(c) * sav
                self.raaja([alku, kesk, loppu], [pit * lev * 0.55, pit * lev, pit * lev * 0.35], s, reuna=0.75, varjo=0.5)
        self.raaja([o, (o + kyyn) / 2 + suunta(kulma - puoli * math.pi / 2) * pit * 0.05, kyyn + suunta(kulma) * pit * 0.06],
                   [pit * 0.13, pit * 0.12, pit * 0.07], np.array(c) * 1.03, reuna=0.6)

    def paa(self, x, y, r, tukka=(0.42, 0.26, 0.13), katse=0.0, kallistus=0.0, iho=IHO, parta=None, pitka=False, nimbus=None):
        """Pää: katse -1 (vasemmalle) ... 1 (oikealle), kallistus rad."""
        ca, sa = math.cos(kallistus), math.sin(kallistus)

        def P(u, v):
            u, v = u * r, v * r
            return (x + u * ca - v * sa, y + u * sa + v * ca)
        if nimbus:
            for k in range(26):
                a = k * math.tau / 26
                self.veto([(x + math.cos(a) * r * 1.25, y + math.sin(a) * r * 1.25), (x + math.cos(a) * r * (2.1 + 0.3 * (k % 2)), y + math.sin(a) * r * (2.1 + 0.3 * (k % 2)))], r * 0.14, nimbus, 0.65)
        if pitka:
            self.muoto([P(-0.95, -0.5), P(-0.3, -1.15), P(0.6, -1.0), P(1.0, -0.2), P(1.05, 1.0), P(0.95, 2.0), P(0.2, 1.7), P(-0.5, 2.1), P(-1.1, 1.5), P(-1.12, 0.4)], np.array(tukka) * 0.85, r * 0.7)
        else:
            self.muoto([P(-1.0, 0.1), P(-0.85, -0.75), P(-0.1, -1.2), P(0.7, -0.95), P(1.05, -0.2), P(0.95, 0.55), P(0.0, 0.7), P(-0.9, 0.7)], tukka, r * 0.7)
        k = katse * 0.24
        self.muoto([P(-0.72 + k, -0.45), P(0.0 + k, -0.85), P(0.72 + k, -0.45), P(0.7 + k, 0.25), P(0.38 + k, 0.85), P(0.0 + k, 1.02), P(-0.38 + k, 0.85), P(-0.7 + k, 0.25)], iho, r * 0.75, varjo=0.55)
        kk = katse * 0.36
        for sx in (-1, 1):  # posket, silmät ja kulmat
            self.soikio(*P(sx * 0.42 + kk, 0.3), r * 0.2, r * 0.15, (0.84, 0.42, 0.32), reuna=0, pehmeys=r * 0.03, peitto=0.4)
            self.veto([P(sx * 0.5 + kk, -0.02), P(sx * 0.34 + kk, -0.12), P(sx * 0.18 + kk, 0.0)], r * 0.11, TUMMA, 0.85)
            self.soikio(*P(sx * 0.34 + kk, 0.0), r * 0.1, r * 0.1, (0.12, 0.1, 0.1), reuna=0)
            self.veto([P(sx * 0.58 + kk, -0.24), P(sx * 0.34 + kk, -0.34), P(sx * 0.14 + kk, -0.25)], r * 0.09, np.array(tukka) * 0.7, 0.75)
        self.veto([P(0.02 + kk, -0.2), P(0.09 + kk + katse * 0.1, 0.22), P(-0.06 + kk, 0.32)], r * 0.09, np.array(iho) * 0.55, 0.8)
        self.veto([P(-0.2 + kk, 0.55), P(0.0 + kk, 0.6), P(0.2 + kk, 0.53)], r * 0.13, (0.62, 0.16, 0.13), 0.9)
        self.veto([P(-0.95, -0.1), P(-0.7 + k, -0.62), P(0.0 + k, -0.86), P(0.72 + k, -0.6), P(0.98, -0.1)], r * 0.34, tukka, 1.0)
        for i in range(7):  # hiusten kiharat
            a = math.pi * (1.02 + i / 6.0 * 0.96)
            self.veto([P(math.cos(a) * 0.8, math.sin(a) * 0.85), P(math.cos(a + 0.2) * 1.08, math.sin(a + 0.2) * 1.12), P(math.cos(a + 0.4) * 0.95, math.sin(a + 0.4) * 0.95)], r * 0.12, np.array(tukka) * (1.35 if i % 2 else 0.6), 0.6)
        if parta is not None:
            self.muoto([P(-0.62 + k, 0.28), P(-0.2 + k, 0.5), P(0.2 + k, 0.5), P(0.62 + k, 0.28), P(0.55 + k, 1.1), P(0.1 + k, 1.9), P(-0.3 + k, 1.6), P(-0.6 + k, 1.0)], parta, r * 0.5)
            self.veto([P(-0.2 + kk, 0.6), P(0.0 + kk, 0.64), P(0.2 + kk, 0.58)], r * 0.12, (0.55, 0.15, 0.12), 0.9)
            for i in range(4):
                self.veto([P(-0.4 + i * 0.25 + k, 0.8), P(-0.32 + i * 0.2 + k, 1.3), P(-0.2 + i * 0.13 + k, 1.6)], r * 0.08, np.array(parta) * 0.6, 0.6)

    def kerubi(self, x, y, r, kallistus=0.0):
        """Siivekäs lapsenpää (rokokoon kerubi)."""
        for p in (-1, 1):
            self.siipi(x + p * r * 0.7, y + r * 0.55, r * 3.0, (-0.42 if p > 0 else math.pi + 0.42) + kallistus, p, sulkia=6)
        self.paa(x, y, r, tukka=(0.72, 0.5, 0.22), kallistus=kallistus, iho=(0.92, 0.7, 0.55))

    def lentava_enkeli(self, x, y, k, puku, suunta=1, vyo=OKRA, torvi=True, tukka=(0.62, 0.38, 0.15)):
        """Lentävä enkeli vaakatasossa: pää suuntaan `suunta`, puku liehuu takana. (x, y) = rinta, k = koko (1 = 100 yksikköä)."""
        def P(u, v):
            return (x + suunta * u * k, y + v * k)

        def Pk(a):  # kulma peilattuna
            return a if suunta > 0 else math.pi - a
        self.siipi(*P(-6, -8), 62 * k, Pk(-2.25), suunta, c=(0.8, 0.8, 0.78))
        # Jalat puvun helmasta
        for v0, v1 in ((14, 26), (4, 12)):
            self.raaja([P(-58, v0 - 4), P(-74, v0 + 2), P(-90, v1 - 4)], [9 * k, 8 * k, 5 * k], IHO2)
            self.muoto([P(-88, v1 - 7), P(-94, v1 - 4), P(-104, v1 + 1), P(-101, v1 + 4), P(-90, v1)], IHO, 3 * k)
        # Liehuva puku
        self.muoto([P(4, -10), P(-14, -13), P(-34, -9), P(-52, -14), P(-72, -8), P(-88, -14), P(-84, 0), P(-92, 10), P(-76, 14), P(-70, 26), P(-52, 20), P(-36, 25), P(-16, 17), P(2, 14)], puku, 11 * k,
                   poimut=[([P(-8, -2), P(-34, 2), P(-62, -2), P(-84, -8)], 3.2 * k, 0.62), ([P(-6, 6), P(-32, 12), P(-54, 8), P(-84, 6)], 3.2 * k, 0.6), ([P(-10, 12), P(-34, 19), P(-60, 16), P(-70, 22)], 2.6 * k, 0.55),
                           ([P(-12, -7), P(-38, -4), P(-62, -9)], 2.2 * k, -0.7), ([P(-20, 3), P(-44, 7), P(-70, 3)], 2.0 * k, -0.6)])
        self.muoto([P(10, -12), P(-4, -14), P(-14, -10), P(-13, 6), P(-4, 15), P(8, 13), P(13, 2)], np.array(puku) * 1.12, 8 * k, poimut=[([P(8, -8), P(0, 0), P(-6, 12)], 2 * k, 0.5), ([P(-6, -11), P(-8, 0), P(-4, 12)], 2 * k, 0.5)])
        self.veto([P(-11, -11), P(-14, 1), P(-9, 14)], 4 * k, vyo, 0.95)
        self.siipi(*P(-3, -9), 66 * k, Pk(-1.72), -suunta, c=(0.92, 0.9, 0.85))
        # Kädet ja torvi
        if torvi:
            self.raaja([P(6, 8), P(20, 14), P(32, 4)], [9 * k, 7 * k, 5 * k], IHO)
            self.raaja([P(27, 6), P(52, -6), P(74, -17)], [2.4 * k, 3 * k, 4 * k], OKRA, kiilto=0.5)
            self.muoto([P(72, -19), P(82, -27), P(88, -14), P(84, -11), P(74, -14)], (0.86, 0.66, 0.28), 4 * k)
            self.raaja([P(8, -5), P(24, 3), P(38, 1)], [9 * k, 7 * k, 5 * k], IHO)
        else:
            self.raaja([P(6, 8), P(24, 13), P(42, 8)], [9 * k, 7 * k, 5 * k], IHO)
            self.raaja([P(8, -6), P(26, -10), P(44, -18)], [9 * k, 7 * k, 5 * k], IHO)
        for u, v in ((7, 8), (9, -5)):  # hihat
            self.soikio(*P(u, v), 7 * k, 5.5 * k, np.array(puku) * 1.1, kulma=0.3 * suunta)
        self.raaja([P(8, -6), P(15, -11)], [7 * k, 6.5 * k], IHO)
        self.paa(*P(20, -15), 8.6 * k, tukka, katse=0.7 * suunta, kallistus=0.3 * suunta)

    def seisova(self, x, y, k, puku, viitta=None, tukka=(0.4, 0.25, 0.13), parta=None, katse=0.0, kadet="edessa", iho=IHO, nimbus=None):
        """Pukuinen seisova hahmo: (x, y) = jalkojen väli, k = koko (1 = 100 yksikköä korkea)."""
        def P(u, v):
            return (x + u * k, y + v * k)
        for sx in (-1, 1):
            self.muoto([P(sx * 4, -5), P(sx * 9, -5), P(sx * 13, 0), P(sx * 4, 0)], RUSK, 2 * k)
        self.muoto([P(-9, -78), P(9, -78), P(13, -58), P(12, -38), P(17, -3), P(6, -1), P(-6, -2), P(-17, -3), P(-13, -38), P(-13, -58)], puku, 9 * k,
                   poimut=[([P(-5, -52), P(-7, -28), P(-10, -4)], 2.4 * k, 0.6), ([P(1, -50), P(1, -26), P(0, -3)], 2.4 * k, 0.55), ([P(6, -52), P(8, -30), P(11, -5)], 2.4 * k, 0.6), ([P(-2, -48), P(-3, -24), P(-5, -4)], 1.6 * k, -0.6)])
        self.veto([P(-12, -52), P(0, -49), P(12, -52)], 3 * k, OKRA, 0.9)
        if viitta is not None:
            self.muoto([P(-10, -80), P(-3, -78), P(-8, -58), P(-3, -36), P(-10, -8), P(-22, -6), P(-19, -40), P(-16, -66)], viitta, 7 * k, poimut=[([P(-9, -70), P(-14, -44), P(-16, -10)], 2.2 * k, 0.6)])
            self.muoto([P(3, -79), P(10, -80), P(16, -64), P(18, -40), P(21, -8), P(13, -10), P(10, -40), P(8, -60)], viitta, 7 * k, poimut=[([P(10, -70), P(14, -44), P(16, -12)], 2.2 * k, 0.6)])
        hih = viitta if viitta is not None else puku
        if kadet == "ylos":
            for sx in (-1, 1):
                self.raaja([P(sx * 19, -86), P(sx * 22, -96), P(sx * 21, -104)], [6 * k, 5 * k, 4.5 * k], iho)
                self.raaja([P(sx * 9, -73), P(sx * 17, -76), P(sx * 20, -89)], [10 * k, 9 * k, 8 * k], np.array(hih) * 1.05)
        elif kadet == "oikea":
            self.raaja([P(22, -78), P(30, -86), P(36, -91)], [6 * k, 5 * k, 4 * k], iho)
            self.raaja([P(9, -73), P(17, -72), P(24, -80)], [10 * k, 9 * k, 7.5 * k], np.array(hih) * 1.05)
            self.raaja([P(-10, -72), P(-15, -58), P(-7, -50)], [10 * k, 9 * k, 7 * k], np.array(hih) * 1.0)
        else:
            for sx in (-1, 1):
                self.raaja([P(sx * 10, -72), P(sx * 15, -58), P(sx * 4, -54)], [10 * k, 9 * k, 6 * k], np.array(hih) * 1.05)
            self.soikio(*P(0, -55), 5 * k, 4 * k, iho)
        self.raaja([P(0, -78), P(0, -85)], [7 * k, 7 * k], iho)
        self.paa(*P(0, -92), 8.8 * k, tukka, katse=katse, parta=parta, iho=iho, nimbus=nimbus)

    def lehvasto(self, x, y, rx, ry, n, c=(0.2, 0.34, 0.16), koko=5.0, siemen=0, valo=(0.55, 0.6, 0.28)):
        """Lehvästö: tumma pohja ja siveltimen lehtitupsuja, vaaleimmat ylävasemmalla."""
        rng = np.random.default_rng(siemen + 99)
        for _ in range(max(6, n // 26)):
            a, d = rng.uniform(0, math.tau), math.sqrt(rng.random()) * 0.72
            self.soikio(x + math.cos(a) * rx * d, y + math.sin(a) * ry * d, rx * 0.36, ry * 0.36, np.array(c) * 0.62, reuna=0, pehmeys=1.2)
        osat = []
        for _ in range(n):
            a, d = rng.uniform(0, math.tau), math.sqrt(rng.random())
            px, py = math.cos(a) * d, math.sin(a) * d
            l = 0.5 - 0.42 * px * 0.7 - 0.5 * py + rng.normal(0, 0.16)
            osat.append((l + rng.normal(0, 0.25), x + px * rx, y + py * ry, l, rng.uniform(-0.6, 0.6)))
        for _, px, py, l, k in sorted(osat):
            cc = np.array(c) * (0.55 + 0.7 * np.clip(l, 0, 1)) * (1 - np.clip(l - 0.55, 0, 0.5)) + np.array(valo) * np.clip(l - 0.55, 0, 0.5) * 1.5
            d = koko * rng.uniform(0.6, 1.25)
            self.veto([(px - d * math.cos(k), py - d * math.sin(k) * 0.6), (px, py - d * 0.25), (px + d * math.cos(k), py + d * 0.5)], d * 0.62, np.clip(cc, 0, 1), 0.9)

    def ruoho(self, n, y0, y1, c, siemen=0, x0=0, x1=None, pit=8):
        rng = np.random.default_rng(siemen + 5)
        x1 = self.w if x1 is None else x1
        for y in sorted(rng.uniform(y0, y1, n)):
            x = rng.uniform(x0, x1)
            l = pit * rng.uniform(0.5, 1.2)
            cc = np.array(c) * rng.uniform(0.6, 1.5)
            self.veto([(x, y), (x + rng.uniform(-2, 2), y - l * 0.6), (x + rng.uniform(-4, 4), y - l)], 1.1, np.clip(cc, 0, 1), 0.75)

    # --- Viimeistely ---
    def maalaa(self, lauta=0.0, vaaka=True, kellastuma=0.16, halkeamat=0.5):
        """Siveltimen jälki kuvan omien reunojen suuntaan ja vanhentuminen. Palauttaa valmiin kuvan (float RGB)."""
        a = self.a
        lum = nd.gaussian_filter(a.mean(2), 1.6)
        gy, gx = np.gradient(lum)
        sg = 2.2 * S
        jxx, jyy, jxy = (nd.gaussian_filter(v, sg) for v in (gx * gx, gy * gy, gx * gy))
        # Heikon reunan alueella suunta tulee hitaasti kiemurtelevasta kentästä (vapaat vedot taivaalla ja maassa).
        vv = (kohina(self.H, self.W, 60 * S, self.siemen + 7, 2) - 0.5) * 2.4 + 0.2
        e = 2.5e-5
        jxx += e * np.sin(vv) ** 2
        jyy += e * np.cos(vv) ** 2
        jxy += -e * np.sin(vv) * np.cos(vv)
        th = 0.5 * np.arctan2(2 * jxy, jxx - jyy) + math.pi / 2
        vx, vy = np.cos(th).astype(np.float32), np.sin(th).astype(np.float32)
        yy, xx = np.mgrid[0:self.H, 0:self.W].astype(np.float32)
        rng = np.random.default_rng(self.siemen + 3)
        noi = nd.gaussian_filter(rng.random((self.H, self.W)).astype(np.float32), 0.9)
        noi = (noi - noi.mean()) / noi.std()
        kuva = a.copy()
        jana = noi.copy()
        n = 1
        for suunta in (1, -1):
            px, py = xx.copy(), yy.copy()
            for i in range(9):
                ix, iy = np.clip(px, 0, self.W - 1).astype(np.int32), np.clip(py, 0, self.H - 1).astype(np.int32)
                dx, dy = vx[iy, ix], vy[iy, ix]
                if i:
                    s = np.sign(dx * ex + dy * ey)
                    s[s == 0] = 1
                    dx, dy = dx * s, dy * s
                else:
                    dx, dy = dx * suunta, dy * suunta
                ex, ey = dx, dy
                px, py = px + dx * 1.7, py + dy * 1.7
                ix, iy = np.clip(px, 0, self.W - 1).astype(np.int32), np.clip(py, 0, self.H - 1).astype(np.int32)
                if i < 5:
                    kuva += a[iy, ix]
                    n += 1
                jana += noi[iy, ix]
        kuva /= n
        jana /= jana.std()
        # Sivellinpinnan kohouma: vetojen reunat kiinni valossa.
        kh = nd.gaussian_filter(jana, 0.8)
        koh = np.clip((kh - np.roll(kh, (2, 2), (0, 1))) * 0.5, -1.5, 1.5)
        kuva = kuva * (1 + 0.055 * np.clip(jana, -2.2, 2.2) + 0.05 * koh)[..., None]
        # Vanhentuminen: kellastuma, tumma reuna, lika, halkeamat ja lautojen saumat.
        lik = kohina(self.H, self.W, 70 * S, self.siemen + 11)
        kuva *= (1 - 0.16 * lik)[..., None]
        kuva = kuva * (1 - kellastuma) + kuva * np.array([1.06, 0.93, 0.68], np.float32) * kellastuma + np.array([0.035, 0.026, 0.012], np.float32)
        if halkeamat > 0:
            m = int(self.w * self.h / 55)
            p = rng.random((m, 2)) * [self.W, self.H]
            d, _ = cKDTree(p).query(np.stack([xx.ravel(), yy.ravel()], 1), k=2, workers=-1)
            r = (d[:, 1] - d[:, 0]).reshape(self.H, self.W)
            hal = np.exp(-(r / 1.1) ** 2) * np.clip(kohina(self.H, self.W, 40 * S, self.siemen + 21) * 2.6 - 1.0, 0, 1)
            kuva *= (1 - halkeamat * 0.45 * hal)[..., None]
        if lauta > 0:
            l = lauta * S
            u = (yy if vaaka else xx) + (kohina(self.H, self.W, 90 * S, self.siemen + 31, 2) - 0.5) * 2 * S
            i = np.floor(u / l)
            f = u - i * l
            sav = np.random.default_rng(self.siemen + 41).uniform(0.93, 1.06, int(i.max()) + 3)
            kuva *= sav[np.clip(i.astype(int), 0, len(sav) - 1)][..., None]
            etais = np.minimum(f, l - f)
            kuva *= (1 - 0.72 * np.exp(-(etais / (0.42 * S)) ** 2))[..., None]
            valo = np.exp(-((f - 0.95 * S) / (0.45 * S)) ** 2) * 0.1
            kuva += valo[..., None]
            # Lohkeillut maali sauman vieressä: vaalea pohjamaali näkyy.
            loh = (kohina(self.H, self.W, 7 * S, self.siemen + 51, 3) > 0.74) & (etais < 1.5 * S)
            loh = nd.gaussian_filter(loh.astype(np.float32), 0.8)
            kuva = kuva * (1 - 0.6 * loh[..., None]) + np.array([0.74, 0.68, 0.56], np.float32) * 0.6 * loh[..., None]
        return np.clip(kuva, 0, 1)


def talleta(nimi, kuva, w, h, alfa=None):
    tark = VALMIS if alfa is None else 1.9
    koko = (int(round(w * tark)), int(round(h * tark)))
    a = (np.clip(kuva, 0, 1) * 255 + 0.5).astype(np.uint8)
    if alfa is not None:
        a = np.dstack([a, (np.clip(alfa, 0, 1) * 255 + 0.5).astype(np.uint8)])
    im = Image.fromarray(a).resize(koko, Image.LANCZOS)
    os.makedirs(ULOS, exist_ok=True)
    p = os.path.join(ULOS, nimi + (".jpg" if alfa is None else ".png"))
    if alfa is None:
        im.save(p, quality=91, subsampling=0)
    else:
        im.save(p, optimize=True)
    print(nimi, koko, os.path.getsize(p) // 1024, "kt")


def piilokuva(t, laji, x, y):
    """Piilokuvapelin etsittävä kuva maalattuna muun kuvan joukkoon. Paikat ovat kuvakirkko_game.gd ITEMS-taulukon paikat."""
    if laji == "tahti":
        p = []
        for i in range(10):
            a = -math.pi / 2 + i * math.pi / 5
            r = 12.0 if i % 2 == 0 else 5.0
            p += [(x + math.cos(a) * r, y + math.sin(a) * r)] * 2
        t.soikio(x, y, 15, 15, (0.55, 0.6, 0.5), reuna=0, pehmeys=3.0, peitto=0.4)
        t.muoto(p, (0.95, 0.84, 0.48), 4, sileä=False, reuna=0.8)
    elif laji == "kala":
        t.muoto([(x + 12, y), (x + 20, y - 4), (x + 28, y - 10), (x + 25, y), (x + 28, y + 10), (x + 20, y + 4)], (0.36, 0.6, 0.6), 3)
        t.muoto([(x - 4, y - 7), (x + 3, y - 13), (x + 9, y - 6)], (0.3, 0.52, 0.55), 2)
        t.muoto([(x - 18, y + 1), (x - 11, y - 6), (x, y - 8.5), (x + 10, y - 4), (x + 17, y), (x + 10, y + 5), (x, y + 8.5), (x - 11, y + 6)], (0.5, 0.72, 0.68), 6, kiilto=0.6)
        t.veto([(x - 7, y - 6), (x - 4, y), (x - 7, y + 6)], 1.3, (0.2, 0.34, 0.38), 0.9)
        for i in range(4):
            t.veto([(x - 1 + i * 4, y - 4), (x + 1 + i * 4, y), (x - 1 + i * 4, y + 4)], 0.9, (0.28, 0.46, 0.5), 0.8)
        t.soikio(x - 11.5, y - 1.8, 2.2, 2.2, (0.9, 0.88, 0.76))
        t.soikio(x - 11.8, y - 1.8, 1.1, 1.1, TUMMA, reuna=0)
    elif laji == "kissa":
        o = (0.86, 0.5, 0.2)
        t.raaja([(x + 8, y + 13), (x + 17, y + 11), (x + 20, y + 3), (x + 17, y - 3)], [4.4, 4.2, 3.8, 2.6], np.array(o) * 0.9)
        t.muoto([(x - 6, y - 2), (x + 5, y - 2), (x + 11, y + 8), (x + 10, y + 16), (x - 9, y + 16), (x - 9, y + 7)], o, 7)
        for sx in (-1, 1):
            t.muoto([(x + sx * 2, y - 11)] * 2 + [(x + sx * 7.6, y - 18)] * 2 + [(x + sx * 8, y - 7)] * 2, o, 2, sileä=False)
        t.soikio(x, y - 5.5, 8.4, 7.4, np.array(o) * 1.05)
        for sx in (-1, 1):
            t.soikio(x + sx * 3.2, y - 6.4, 1.5, 1.7, (0.12, 0.12, 0.06), reuna=0)
            t.veto([(x + sx * 3, y - 3), (x + sx * 9, y - 3.6)], 0.5, (0.95, 0.9, 0.8), 0.9)
            t.soikio(x + sx * 4, y + 15.5, 3.4, 2.0, (0.95, 0.88, 0.76))
        t.soikio(x, y - 3.4, 1.3, 1.0, (0.5, 0.18, 0.14), reuna=0)
        for i in range(3):
            t.veto([(x - 4 + i * 4, y + 3), (x - 3 + i * 4, y + 9)], 1.3, np.array(o) * 0.55, 0.7)
    elif laji == "lintu":
        s = (0.25, 0.52, 0.6)
        t.veto([(x - 22, y + 11), (x, y + 10), (x + 22, y + 13)], 2.6, (0.35, 0.24, 0.14))
        t.muoto([(x + 8, y - 1), (x + 18, y + 2), (x + 26, y + 8), (x + 17, y + 8), (x + 8, y + 5)], np.array(s) * 0.75, 3)
        t.muoto([(x - 12, y - 3), (x - 4, y - 8), (x + 7, y - 5), (x + 12, y + 2), (x + 4, y + 8), (x - 6, y + 7), (x - 12, y + 3)], s, 6)
        t.muoto([(x - 11, y + 2), (x - 4, y + 5), (x - 1, y + 8), (x - 8, y + 7)], (0.8, 0.46, 0.22), 3, reuna=0.2)
        t.muoto([(x - 3, y - 4), (x + 6, y - 3), (x + 14, y + 3), (x + 4, y + 3)], np.array(s) * 0.82, 3)
        t.soikio(x - 11.5, y - 6, 6.6, 6.0, np.array(s) * 1.1)
        t.muoto([(x - 17, y - 8), (x - 24, y - 5), (x - 17, y - 3)], (0.9, 0.52, 0.2), 1.5)
        t.soikio(x - 13, y - 7.2, 1.4, 1.4, TUMMA, reuna=0)
        for d in (-3, 2):
            t.veto([(x + d, y + 7), (x + d, y + 11)], 1.0, (0.5, 0.3, 0.16))
    elif laji == "avain":
        k = (0.84, 0.66, 0.26)
        for a0 in range(12):
            a, b = a0 * math.tau / 12, (a0 + 1.2) * math.tau / 12
            t.veto([(x - 12 + math.cos(a) * 6.4, y + math.sin(a) * 6.4), (x - 12 + math.cos(b) * 6.4, y + math.sin(b) * 6.4)], 5.2, k)
        t.raaja([(x - 6, y), (x + 6, y + 0.3), (x + 19, y)], [3.4, 3.2, 3.2], k, kiilto=0.5)
        for u, v in ((13, 7), (18, 6)):
            t.raaja([(x + u, y + 1), (x + u, y + v)], [3.0, 3.0], k)
        t.veto([(x - 16, y - 4), (x - 12, y - 6.4), (x - 8, y - 4)], 1.0, (0.98, 0.9, 0.6), 0.8)
    elif laji == "etana":
        h = (0.72, 0.62, 0.48)
        t.muoto([(x - 18, y + 6), (x - 15, y + 1), (x - 11, y + 5), (x, y + 6), (x + 14, y + 9), (x + 18, y + 11), (x - 14, y + 11)], h, 3)
        for d in (-17.5, -14):
            t.veto([(x + d, y + 3), (x + d - 1.4, y - 4)], 1.1, h)
            t.soikio(x + d - 1.4, y - 4.6, 1.2, 1.2, TUMMA, reuna=0)
        t.soikio(x + 3, y - 0.5, 10, 9.4, (0.62, 0.4, 0.23))
        t.veto(spiraali(x + 3, y - 0.5, 7.4, 1.2, 0.6, 11.0, 26), 1.7, (0.33, 0.18, 0.1), 0.9)
        t.veto(spiraali(x + 2.6, y - 1.1, 6.4, 1.0, 0.6, 11.0, 26), 0.7, (0.86, 0.68, 0.44), 0.6)


def taivas():
    """Taivaan valta: kultainen hohde ja kerubit pilvikehässä, kaksi pasuunaenkeliä ja alhaalla pitäjä kirkkoineen."""
    t = Taulu(340, 390, 11)
    t.pystyvari([(0, (0.1, 0.23, 0.33)), (110, (0.22, 0.4, 0.48)), (220, (0.5, 0.58, 0.55)), (290, (0.74, 0.68, 0.52)), (390, (0.6, 0.5, 0.34))])
    t.laikuta((0.07, 0.17, 0.27), 0.55, 80, 3, 0, 250, 1.8)
    # Hohde
    yy, xx = np.mgrid[0:t.H, 0:t.W] / S
    d = np.hypot(xx - 118, (yy - 112) * 1.05)
    g = np.clip(1 - d / 105, 0, 1)[..., None] ** 0.8
    t.a = t.a * (1 - g) + np.array([0.96, 0.8, 0.42], np.float32) * g
    for k in range(48):
        a = k * math.tau / 48 + 0.03
        r1 = 92 + (18 if k % 2 else 0)
        t.veto([(118 + math.cos(a) * 27, 112 + math.sin(a) * 27), (118 + math.cos(a) * 60, 112 + math.sin(a) * 60), (118 + math.cos(a) * r1, 112 + math.sin(a) * r1)], 3.4 if k % 2 else 2.2, (0.98, 0.88, 0.56) if k % 2 else (0.82, 0.55, 0.2), 0.6)
    # Pilvikehä hohteen ympärillä (tähden 238, 78 ympäristö jää tummaksi taivaaksi)
    for k, (px, py, l, h) in enumerate([(24, 92, 78, 58), (30, 158, 86, 54), (66, 30, 84, 42), (140, 18, 90, 34), (100, 196, 104, 42), (172, 172, 70, 44), (300, 30, 70, 40), (312, 136, 74, 46)]):
        t.pilvi(px, py, l, h, siemen=k * 17, n=20, varjo=(0.3, 0.4, 0.5))
    # Aurinko kolmiossa: kaikkinäkevän valon säteet
    t.soikio(118, 112, 26, 26, (0.97, 0.78, 0.34), kiilto=0.4, varjo=0.7)
    t.muoto([(118, 95)] * 2 + [(134, 123)] * 2 + [(102, 123)] * 2, (0.98, 0.92, 0.72), 3, sileä=False)
    t.muoto([(108, 114), (118, 108), (128, 114), (118, 119)], (0.95, 0.93, 0.86), 3)
    t.soikio(118, 113.6, 3.4, 3.4, (0.2, 0.32, 0.42), reuna=0.5)
    # Kerubit
    for x, y, r, k in ((48, 70, 9.5, -0.25), (176, 52, 9.0, 0.3), (54, 152, 9.0, 0.2)):
        t.kerubi(x, y, r, k)
    # Pitäjä: tunturit, järvi, metsä, kirkko ja talot
    t.muoto([(-10, 300), (30, 276), (76, 262), (120, 278), (160, 268), (210, 254), (262, 268), (300, 258), (350, 276), (350, 400), (-10, 400)], (0.42, 0.52, 0.5), 20, reuna=0.2)
    t.muoto([(-10, 318), (60, 306), (130, 312), (220, 302), (350, 310), (350, 400), (-10, 400)], (0.5, 0.62, 0.62), 6, reuna=0.2)  # järvi
    for k in range(26):
        x = t.rng.uniform(0, 340)
        y = t.rng.uniform(310, 330)
        t.veto([(x, y), (x + 9, y - 0.8), (x + 20, y)], 0.9, (0.78, 0.82, 0.76), 0.6)
    t.muoto([(-10, 334), (50, 322), (110, 330), (170, 322), (250, 328), (350, 318), (350, 400), (-10, 400)], (0.34, 0.38, 0.17), 14, reuna=0.4)
    t.laikuta((0.5, 0.42, 0.18), 0.35, 40, 9, 336, 390, 2.0)
    for k in range(46):  # kuuset rannalla
        x = t.rng.uniform(-4, 344)
        if 128 < x < 232:
            continue
        y = t.rng.uniform(326, 340)
        h = t.rng.uniform(13, 24)
        for j in range(4):
            u = j / 4
            t.muoto([(x, y - h * (0.55 + 0.45 * (1 - u)) + 2)] * 2 + [(x + h * 0.2 * (0.5 + u), y - h * 0.62 * (1 - u))] * 2 + [(x - h * 0.2 * (0.5 + u), y - h * 0.62 * (1 - u))] * 2, (0.14, 0.24, 0.15), 3, sileä=False, reuna=0.3)
    # Kirkko: keltainen lautakirkko ja torni
    t.muoto([(158, 316)] * 2 + [(206, 316)] * 2 + [(206, 340)] * 2 + [(158, 340)] * 2, (0.84, 0.7, 0.38), 5, sileä=False)
    t.muoto([(154, 317)] * 2 + [(166, 300)] * 2 + [(198, 300)] * 2 + [(210, 317)] * 2, (0.3, 0.24, 0.22), 5, sileä=False)
    t.muoto([(174, 304)] * 2 + [(190, 304)] * 2 + [(190, 284)] * 2 + [(174, 284)] * 2, (0.86, 0.73, 0.42), 4, sileä=False)
    t.muoto([(171, 285), (177, 276), (182, 262), (187, 276), (193, 285)], (0.28, 0.22, 0.2), 4)
    t.veto([(182, 264), (182, 250)], 1.4, TUMMA)
    t.veto([(178, 254.5), (186, 254.5)], 1.4, TUMMA)
    for x in (166, 178, 190, 199):
        t.veto([(x, 325), (x, 333)], 3.2, (0.2, 0.22, 0.26), 0.95)
    t.veto([(182, 290), (182, 297)], 3.6, (0.2, 0.22, 0.26), 0.95)
    for x, y in ((112, 338), (232, 336)):
        t.muoto([(x, y - 9)] * 2 + [(x + 20, y - 9)] * 2 + [(x + 20, y + 3)] * 2 + [(x, y + 3)] * 2, (0.52, 0.18, 0.12), 3, sileä=False)
        t.muoto([(x - 3, y - 8)] * 2 + [(x + 5, y - 17)] * 2 + [(x + 15, y - 17)] * 2 + [(x + 23, y - 8)] * 2, (0.4, 0.33, 0.26), 3, sileä=False)
        t.veto([(x + 10, y - 5), (x + 10, y + 1)], 2.6, (0.16, 0.12, 0.1), 0.9)
    # Polku kirkolle, pelto ja etualan kivet
    t.muoto([(178, 341), (188, 341), (182, 352), (206, 368), (190, 394), (128, 394), (164, 366), (168, 352)], (0.68, 0.56, 0.36), 6, reuna=0.2)
    t.ruoho(420, 342, 392, (0.36, 0.42, 0.18), 3)
    for x, y, r in ((40, 372, 9), (56, 378, 6), (286, 376, 11), (304, 382, 7)):
        t.soikio(x, y, r * 1.3, r, (0.55, 0.52, 0.47))
    # Pasuunaenkelit
    t.lentava_enkeli(118, 246, 0.94, PUNA, 1, tukka=(0.6, 0.36, 0.14))
    t.lentava_enkeli(250, 196, 0.92, SINI, -1, vyo=(0.86, 0.8, 0.62), tukka=(0.35, 0.2, 0.1))
    for x, y in ((210, 40), (268, 92), (208, 112), (290, 74), (256, 30)):  # himmeät tähdet
        for a in range(4):
            t.veto([(x - 3 * math.cos(a * math.pi / 4), y - 3 * math.sin(a * math.pi / 4)), (x + 3 * math.cos(a * math.pi / 4), y + 3 * math.sin(a * math.pi / 4))], 0.8, (0.86, 0.8, 0.55), 0.7)
    piilokuva(t, "tahti", 238, 78)
    talleta("taivas", t.maalaa(lauta=56), 340, 390)


def elain(t, laji, x, y, k, c, suunta=1):
    """Eläin sivulta: (x, y) = etujalkojen väli maassa, k = koko, suunta = pään suunta."""
    def P(u, v):
        return (x + suunta * u * k, y + v * k)
    c = np.array(c)
    if laji in ("hevonen", "peura", "koira"):
        pit = {"hevonen": 1.0, "peura": 0.95, "koira": 0.9}[laji]
        for u, taka in ((4, 0.7), (-34, 0.7), (0, 1.0), (-39, 1.0)):
            t.raaja([P(u, -26), P(u + (2 if u > -10 else -4), -13), P(u + (1 if u > -10 else -1), -1)], [8 * k, 5 * k, 3.4 * k], c * 0.85 * taka)
            t.soikio(*P(u + 2, -1), 3.4 * k, 1.8 * k, TUMMA)
        t.muoto([P(6, -44), P(-10, -42), P(-32, -45), P(-45, -38), P(-45, -26), P(-34, -21), P(-14, -20), P(2, -20), P(11, -29)], c, 11 * k)
        if laji == "hevonen":
            t.muoto([P(-44, -40), P(-54, -30), P(-54, -10), P(-49, -12), P(-47, -28)], c * 0.4, 4 * k)
        t.muoto([P(-2, -42), P(9, -58), P(17, -66), P(24, -60), P(16, -44), P(8, -30)], c, 8 * k)
        t.muoto([P(14, -70), P(22, -72), P(38, -58), P(37, -52), P(30, -53), P(18, -58)], c * 1.05, 5 * k)
        t.soikio(*P(24, -65), 1.5 * k, 1.5 * k, TUMMA)
        t.muoto([P(14, -69), P(13, -79), P(19, -71)], c * 0.9, 2 * k)
        if laji == "hevonen":
            t.muoto([P(18, -73), P(8, -66), P(-4, -46), P(-6, -36), P(2, -44), P(12, -62)], c * 0.4, 4 * k)
        if laji == "peura":
            for s in (0, 5):
                t.veto([P(16 + s, -72), P(10 + s, -86), P(16 + s, -100)], 2.2 * k, (0.45, 0.32, 0.2))
                t.veto([P(12 + s, -84), P(4 + s, -92)], 1.8 * k, (0.45, 0.32, 0.2))
                t.veto([P(12 + s, -90), P(20 + s, -98)], 1.8 * k, (0.45, 0.32, 0.2))
    elif laji == "leijona":
        t.muoto([P(-4, -26), P(-24, -28), P(-46, -24), P(-54, -12), P(-50, -2), P(-20, 0), P(4, 0), P(8, -12)], c, 11 * k)
        t.muoto([P(-34, -14), P(-46, -16), P(-52, -4), P(-40, 0), P(-22, 0), P(-24, -8)], c * 0.95, 6 * k)
        t.raaja([P(-52, -8), P(-66, -4), P(-72, -12)], [4 * k, 3 * k, 2.6 * k], c * 0.9)
        t.soikio(*P(-73, -14), 4 * k, 4 * k, c * 0.5)
        for v in (-4, 0):
            t.raaja([P(0, v - 3), P(14, v - 2), P(24, v - 1)], [8 * k, 7 * k, 6 * k], c)
        t.muoto([P(-10, -38), P(2, -48), P(16, -46), P(25, -34), P(24, -18), P(12, -8), P(-2, -10), P(-12, -22)], c * np.array([0.66, 0.52, 0.42]), 8 * k,
                poimut=[([P(-4, -36), P(-2, -24), P(2, -14)], 2 * k, 0.6), ([P(20, -36), P(21, -26), P(16, -14)], 2 * k, 0.6), ([P(2, -44), P(8, -42), P(16, -42)], 2 * k, 0.5)])
        t.muoto([P(0, -34), P(6, -38), P(13, -37), P(18, -30), P(16, -20), P(9, -16), P(2, -20)], c * 1.06, 6 * k)
        for u in (5, 13):
            t.soikio(*P(u, -30), 1.4 * k, 1.4 * k, TUMMA, reuna=0)
        t.muoto([P(7, -26), P(12, -26), P(9.5, -22)], TUMMA, 2 * k)
        t.veto([P(4, -19), P(9.5, -21), P(15, -19)], 1.2 * k, TUMMA)
    elif laji == "janis":
        t.muoto([P(4, -12), P(-6, -15), P(-14, -8), P(-12, 0), P(4, 0), P(8, -6)], c, 6 * k)
        t.soikio(*P(8, -15), 5.5 * k, 4.6 * k, c * 1.05)
        for u in (4, 7):
            t.muoto([P(u, -18), P(u - 4, -30), P(u + 1, -29), P(u + 3, -19)], c, 2 * k)
        t.soikio(*P(10, -16), 1 * k, 1 * k, TUMMA, reuna=0)
        t.soikio(*P(-14, -6), 3 * k, 3 * k, (0.95, 0.93, 0.88))


def kyyhky(t, x, y, k, suunta=1, oksa=True):
    def P(u, v):
        return (x + suunta * u * k, y + v * k)
    t.siipi(*P(-2, -3), 26 * k, (-1.9 if suunta > 0 else math.pi + 1.9), suunta, c=(0.8, 0.8, 0.78), sulkia=7)
    t.muoto([P(-10, 1), P(-24, 3), P(-27, 9), P(-20, 9), P(-9, 6)], (0.86, 0.85, 0.82), 4 * k)
    t.muoto([P(10, -5), P(2, -7), P(-10, -2), P(-12, 4), P(-2, 8), P(8, 4), P(13, -2)], (0.95, 0.94, 0.9), 6 * k)
    t.soikio(*P(13, -6), 4.6 * k, 4.2 * k, (0.96, 0.95, 0.91))
    t.muoto([P(16, -7), P(22, -5), P(16, -4)], OKRA, 1.5 * k)
    t.soikio(*P(14.5, -7), 0.9 * k, 0.9 * k, TUMMA, reuna=0)
    t.siipi(*P(0, -3), 30 * k, (-1.25 if suunta > 0 else math.pi + 1.25), -suunta, c=(0.95, 0.94, 0.9), sulkia=7)
    if oksa:
        t.veto([P(20, -4), P(26, 2), P(30, 10)], 1.2 * k, (0.35, 0.28, 0.14))
        for u, v in ((24, 5), (30, 2), (27, 11), (33, 9)):
            t.muoto([P(u - 3, v), P(u, v - 2), P(u + 4, v), P(u, v + 2)], (0.34, 0.46, 0.2), 1.5 * k)


def arkki():
    """Nooan arkki: väistyvä myrsky, sateenkaari, Nooa ja eläimet kannella, kyyhkynen öljypuun oksineen ja rokokooaallot."""
    t = Taulu(420, 390, 23)
    t.pystyvari([(0, (0.17, 0.23, 0.3)), (90, (0.36, 0.45, 0.5)), (180, (0.68, 0.66, 0.55)), (250, (0.84, 0.74, 0.52)), (390, (0.2, 0.3, 0.36))])
    t.laikuta((0.13, 0.18, 0.25), 0.6, 90, 31, 0, 170, 1.8)
    # Valon säteet pilvien raosta
    for a in np.linspace(1.72, 2.5, 7):
        p0 = np.array([372.0, 26.0])
        d = np.array([math.cos(a), math.sin(a)])
        s = np.array([-d[1], d[0]])
        t.muoto([p0, p0, p0 + d * 260 + s * 9, p0 + d * 260 + s * 9, p0 + d * 260 - s * 9, p0 + d * 260 - s * 9], (0.95, 0.84, 0.55), 40, sileä=False, reuna=0, pehmeys=2.0, peitto=0.22, varjo=0.9)
    # Sateenkaari
    for i, c in enumerate([(0.68, 0.24, 0.18), (0.85, 0.52, 0.2), (0.9, 0.79, 0.38), (0.42, 0.56, 0.32), (0.24, 0.42, 0.56)]):
        r = 186 - i * 8.0
        p = [(210 + math.cos(a) * r * 1.04, 262 + math.sin(a) * r) for a in np.linspace(math.pi, math.tau, 40)]
        q = np.array(p) * S
        im = Image.new("L", (t.W, t.H), 0)
        ImageDraw.Draw(im).line([tuple(v) for v in q], fill=255, width=int(8.6 * S), joint="curve")
        t._sekoita(nd.gaussian_filter(np.asarray(im, np.float32) / 255.0, 6) * 0.58, 0, 0, np.array(c, np.float32))
    for k, (px, py, l, h) in enumerate([(60, 34, 150, 60), (190, 14, 160, 42), (330, 26, 150, 52), (398, 84, 90, 54), (20, 96, 80, 50), (404, 150, 60, 36), (12, 160, 60, 36)]):
        t.pilvi(px, py, l, h, c=(0.74, 0.72, 0.68), varjo=(0.22, 0.28, 0.36), siemen=k * 5 + 2, n=24)
    # Kaukaiset vuorenhuiput
    t.muoto([(-10, 262), (18, 236), (40, 246), (60, 226), (92, 262)], (0.45, 0.5, 0.5), 14, reuna=0.3)
    t.muoto([(340, 262), (366, 240), (386, 250), (408, 228), (440, 262)], (0.5, 0.52, 0.48), 14, reuna=0.3)
    # Meri
    t.muoto([(-10, 250)] * 2 + [(430, 250)] * 2 + [(430, 400)] * 2 + [(-10, 400)] * 2, (0.16, 0.33, 0.38), 50, sileä=False, reuna=0, varjo=0.6)
    yy = np.linspace(0, 1, int(140 * S))[:, None, None]
    ala = t.a[int(250 * S):int(390 * S)]
    ala[:] = ala * (1 - yy * 0.55) + np.array([0.05, 0.13, 0.19], np.float32) * yy * 0.55
    t.laikuta((0.36, 0.52, 0.5), 0.4, 30, 77, 252, 390, 2.2)
    rng = np.random.default_rng(8)

    def aalto(x, y, l, k):  # yksi aalto: selkä, kihara ja vaahto
        t.muoto([(x - l, y + 5 * k), (x - l * 0.5, y - 3 * k), (x, y - 9 * k), (x + l * 0.34, y - 11 * k), (x + l * 0.5, y - 5 * k), (x + l * 0.34, y - 3 * k), (x + l * 0.6, y + 3 * k), (x + l, y + 6 * k)], (0.2, 0.41, 0.45), 7 * k, reuna=0.45, varjo=0.5)
        t.veto([(x - l * 0.7, y + 0.5 * k), (x - l * 0.2, y - 6.5 * k), (x + l * 0.3, y - 10 * k), (x + l * 0.47, y - 6 * k), (x + l * 0.34, y - 3.4 * k)], 2.0 * k, (0.86, 0.88, 0.82), 0.85)
        t.veto([(x - l * 0.5, y + 3 * k), (x, y - 3 * k), (x + l * 0.3, y - 4 * k)], 1.2 * k, (0.6, 0.74, 0.72), 0.7)
    for rivi in range(3):  # takarivit ennen arkkia
        for x in np.arange(-10 + rivi * 17, 440, 46):
            aalto(x + rng.uniform(-5, 5), 262 + rivi * 9 + rng.uniform(-1.5, 1.5), 20 + rivi * 2, 0.55 + rivi * 0.1)
    # Arkki: talo kannella (katon lappeen on kuljettava kissan 205, 124 alta), runko laudoitettuna
    puu = (0.6, 0.4, 0.21)
    t.muoto([(172, 158)] * 2 + [(318, 158)] * 2 + [(318, 226)] * 2 + [(172, 226)] * 2, (0.72, 0.53, 0.3), 10, sileä=False)
    for y in range(164, 226, 9):
        t.veto([(172, y), (245, y + 0.5), (318, y)], 0.8, (0.34, 0.2, 0.1), 0.6)
    t.muoto([(156, 164)] * 2 + [(245, 114)] * 2 + [(334, 164)] * 2 + [(326, 168)] * 2 + [(245, 124)] * 2 + [(164, 168)] * 2, (0.36, 0.2, 0.13), 5, sileä=False)
    t.muoto([(170, 160)] * 2 + [(245, 119)] * 2 + [(320, 160)] * 2, (0.56, 0.28, 0.18), 12, sileä=False, poimut=[([(245 - u, 121 + u * 0.55), (245 - u * 0.96, 160)], 1.2, 0.5) for u in range(-66, 67, 9)])
    for x in (160, 330):
        t.veto([(x, 165), ((x + 245) / 2, 141), (245, 117)], 3.6, (0.3, 0.17, 0.1), 0.95)
        t.veto([(245, 117), ((x + 245) / 2, 141), (x, 165)], 3.6, (0.3, 0.17, 0.1), 0.95)
    # Luukut ja eläimet niissä
    for x in (190, 232, 274):
        t.muoto([(x, 180)] * 2 + [(x + 28, 180)] * 2 + [(x + 28, 206)] * 2 + [(x, 206)] * 2, (0.11, 0.09, 0.08), 3, sileä=False)
    # Kirahvi vasemmassa, norsu keskellä, leijona oikealla
    t.raaja([(204, 206), (199, 188), (194, 172), (186, 158)], [13, 10, 8, 7], (0.84, 0.62, 0.3))
    for u, v in ((203, 200), (199, 192), (197, 183), (193, 174), (190, 166)):
        t.soikio(u, v, 2.6, 2.2, (0.45, 0.25, 0.12), reuna=0)
    t.muoto([(190, 150), (182, 149), (170, 156), (170, 161), (180, 162), (191, 158)], (0.86, 0.65, 0.34), 5)
    t.veto([(188, 151), (189, 143)], 1.8, (0.45, 0.25, 0.12))
    t.veto([(184, 150), (184, 142)], 1.8, (0.45, 0.25, 0.12))
    t.soikio(181, 153.5, 1.3, 1.3, TUMMA, reuna=0)
    t.soikio(247, 194, 13, 12, (0.5, 0.48, 0.46))
    t.muoto([(236, 184), (229, 190), (231, 204), (239, 204), (242, 192)], (0.44, 0.42, 0.41), 5)
    t.muoto([(256, 184), (264, 189), (263, 204), (255, 204), (252, 192)], (0.46, 0.44, 0.43), 5)
    t.raaja([(247, 198), (248, 212), (243, 222), (236, 224)], [8, 6, 5, 4], (0.52, 0.5, 0.48))
    for u in (242, 252):
        t.soikio(u, 191, 1.3, 1.5, TUMMA, reuna=0)
    t.veto([(242, 202), (239, 209)], 2.4, (0.92, 0.88, 0.76))
    t.veto([(253, 202), (256, 209)], 2.4, (0.92, 0.88, 0.76))
    t.soikio(288, 196, 14, 13, (0.5, 0.29, 0.13), poimut=[([(278, 190), (280, 200), (284, 207)], 1.6, 0.5), ([(298, 190), (297, 200), (292, 207)], 1.6, 0.5)])
    t.soikio(288, 196, 8.6, 9, (0.84, 0.62, 0.32))
    for u in (285, 291):
        t.soikio(u, 193.5, 1.2, 1.3, TUMMA, reuna=0)
    t.muoto([(286, 198), (290, 198), (288, 200.6)], TUMMA, 1)
    # Runko
    runko = [(84, 214), (108, 222), (170, 226), (260, 226), (322, 221), (350, 210), (344, 232), (326, 262), (300, 284), (210, 290), (134, 284), (106, 262), (92, 236)]
    t.muoto(runko, puu, 16, poimut=[([(90 + k * 4, 222 + k * 13), (140, 236 + k * 13), (220, 239 + k * 13), (300, 234 + k * 12), (346 - k * 7, 220 + k * 13)], 1.3, 0.75) for k in range(4)]
            + [([(x, 230 + (k % 2) * 13), (x, 242 + (k % 2) * 13)], 1.0, 0.55) for k, x in enumerate(range(120, 330, 19))])
    t.veto([(82, 212), (108, 220), (170, 224), (260, 224), (322, 219), (352, 208)], 4.6, (0.74, 0.54, 0.3), 1.0)
    t.veto([(82, 215), (108, 223), (170, 227), (260, 227), (322, 222), (352, 211)], 1.4, TUMMA, 0.7)
    # Nooa kannella keulassa kädet koholla, vaimo vieressä ja karitsa
    t.seisova(134, 226, 0.66, (0.62, 0.52, 0.36), PUNA, tukka=(0.75, 0.73, 0.68), parta=(0.82, 0.8, 0.74), katse=-0.5, kadet="ylos")
    t.seisova(160, 227, 0.56, (0.78, 0.72, 0.6), SINI, tukka=(0.4, 0.24, 0.12), katse=-0.4)
    t.seisova(334, 220, 0.56, (0.32, 0.42, 0.3), OKRA, tukka=(0.3, 0.18, 0.1), parta=(0.3, 0.18, 0.1), katse=0.4)
    kyyhky(t, 96, 96, 1.15, 1)
    # Etuaallot (kala 96, 318: rauhallinen vesi sen ympärillä)
    for rivi in range(5):
        y = 290 + rivi * 21
        for x in np.arange(-14 + (rivi % 2) * 31, 450, 62):
            xx = x + rng.uniform(-6, 6)
            if abs(xx - 100) < 58 and abs(y - 318) < 24:
                continue
            aalto(xx, y + rng.uniform(-2, 2), 29 + rivi * 2.4, 0.85 + rivi * 0.12)
    for k in range(9):  # tyven kalan kohdalla
        x, y = rng.uniform(58, 128), rng.uniform(300, 336)
        t.veto([(x, y), (x + 8, y - 1.2), (x + 17, y)], 1.0, (0.5, 0.66, 0.66), 0.45)
    for k in range(60):  # vaahtopisarat arkin kyljessä
        x = rng.uniform(100, 330)
        t.soikio(x, 285 + rng.uniform(-5, 4) - abs(x - 215) * 0.03, rng.uniform(1, 2.6), rng.uniform(0.8, 1.9), (0.88, 0.9, 0.85), reuna=0, peitto=0.75)
    piilokuva(t, "kala", 96, 318)
    piilokuva(t, "kissa", 205, 124)
    talleta("arkki", t.maalaa(lauta=56), 420, 390)


def alaston(t, x, y, k, nainen, suunta):
    """Aatami tai Eeva viikunanlehvissä: (x, y) = jalkojen väli, suunta = puun suunta (käsi ojentuu)."""
    def P(u, v):
        return (x + suunta * u * k, y + v * k)
    iho = np.array((0.92, 0.74, 0.58) if nainen else (0.8, 0.58, 0.41))
    tukka = (0.7, 0.46, 0.2) if nainen else (0.28, 0.17, 0.1)
    if nainen:  # hiukset selässä
        t.muoto([P(-6, -98), P(-13, -86), P(-15, -66), P(-13, -50), P(-7, -52), P(-6, -74), P(-1, -88)], np.array(tukka) * 0.85, 4 * k)
    # Taaempi käsivarsi ja jalat
    t.raaja([P(-9, -76), P(-15, -62), P(-10, -50)], [8 * k, 6.5 * k, 5 * k], iho * 0.9)
    t.raaja([P(-5, -46), P(-8, -24), P(-10, -3)], [13 * k, 9 * k, 5.5 * k], iho * 0.9)
    t.muoto([P(-12, -5), P(-8, -5), P(-1, 0), P(-12, 1)], iho * 0.9, 2 * k)
    t.raaja([P(5, -46), P(7, -24), P(5, -2)], [13.5 * k, 9.5 * k, 5.8 * k], iho)
    t.muoto([P(3, -5), P(7, -5), P(15, 1), P(3, 2)], iho, 2 * k)
    # Vartalo
    lant, vyot, rinta = (12.5, 8.6, 10.5) if nainen else (10.5, 9.6, 13.0)
    t.muoto([P(-4, -82), P(4, -82), P(rinta * 0.95, -77), P(rinta * 0.86, -66), P(vyot, -57), P(lant, -47), P(lant * 0.8, -39), P(0, -36), P(-lant * 0.8, -39), P(-lant, -47), P(-vyot, -57), P(-rinta * 0.86, -66), P(-rinta * 0.95, -77)], iho, 9 * k,
            poimut=[([P(0, -76), P(1, -66), P(0, -52)], 1.2 * k, 0.28), ([P(-6, -46), P(0, -42), P(6, -46)], 1.2 * k, 0.25)] + ([] if nainen else [([P(-8, -69), P(-3, -67), P(0, -69), P(4, -67), P(9, -69)], 1.4 * k, 0.32), ([P(-6, -60), P(0, -59), P(6, -60)], 1.1 * k, 0.25)]))
    # Viikunanlehvät lanteilla
    rng = np.random.default_rng(int(x))
    for i in range(26):
        u, v = rng.uniform(-lant * 1.02, lant * 1.02), rng.uniform(-49, -36)
        a = rng.uniform(0, math.pi)
        t.muoto([P(u - 4 * math.cos(a), v - 4 * math.sin(a)), P(u - 2, v + 2), P(u + 4 * math.cos(a), v + 4 * math.sin(a)), P(u + 2, v - 2)], np.array((0.27, 0.4, 0.18)) * rng.uniform(0.75, 1.4), 2 * k)
    if nainen:  # pitkät hiukset rinnan yli
        t.muoto([P(-6, -92), P(4, -90), P(9, -80), P(10, -64), P(8, -54), P(4, -60), P(0, -72), P(-3, -64), P(-8, -54), P(-10, -66), P(-9, -80)], tukka, 5 * k, poimut=[([P(5, -86), P(7, -72), P(7, -58)], 1.6 * k, 0.55), ([P(-6, -84), P(-7, -70), P(-7, -58)], 1.6 * k, 0.55), ([P(2, -86), P(4, -74), P(5, -62)], 1.0 * k, -0.5)])
    # Etummainen käsivarsi puuta kohti
    t.raaja([P(9, -76), P(20, -72), P(30, -80)], [8.5 * k, 7 * k, 5 * k], iho)
    t.soikio(*P(32, -82), 3.4 * k, 3 * k, iho)
    t.soikio(*P(34, -86), 4.2 * k, 4.2 * k, (0.78, 0.18, 0.1), kiilto=0.6)
    t.raaja([P(0, -80), P(1, -88)], [7 * k, 6.4 * k], iho)
    t.paa(*P(2, -95), 8.6 * k, tukka, katse=0.7 * suunta, kallistus=0.12 * suunta, iho=iho, parta=None if nainen else (0.3, 0.18, 0.1))


def puutarha():
    """Paratiisi: hyvän ja pahan tiedon puu ja käärme, Eeva ja Aatami, leijona, hevonen, peura ja jänis."""
    t = Taulu(340, 390, 37)
    t.pystyvari([(0, (0.24, 0.4, 0.46)), (90, (0.52, 0.6, 0.56)), (190, (0.84, 0.76, 0.55)), (240, (0.72, 0.68, 0.46)), (390, (0.3, 0.32, 0.15))])
    t.laikuta((0.16, 0.3, 0.38), 0.45, 70, 41, 0, 150, 1.8)
    for k, (px, py, l, h) in enumerate([(50, 40, 104, 46), (18, 92, 70, 36), (318, 60, 70, 44), (120, 74, 60, 26)]):
        t.pilvi(px, py, l, h, siemen=k * 3 + 1, n=20, varjo=(0.42, 0.5, 0.52))
    # Vuoret, joki ja lehdot
    t.muoto([(-10, 232), (28, 188), (58, 206), (92, 176), (132, 214), (170, 200), (200, 236), (-10, 250)], (0.44, 0.55, 0.55), 18, reuna=0.3)
    t.muoto([(220, 240), (262, 200), (296, 214), (330, 190), (356, 220), (356, 252)], (0.48, 0.56, 0.52), 18, reuna=0.3)
    t.muoto([(-10, 236), (70, 226), (160, 232), (250, 226), (350, 236), (350, 400), (-10, 400)], (0.42, 0.47, 0.21), 16, reuna=0.2)
    t.muoto([(96, 228), (112, 228), (104, 240), (132, 254), (92, 272), (40, 290), (-10, 300), (-10, 276), (40, 268), (84, 254), (78, 240)], (0.5, 0.64, 0.66), 6, reuna=0.3)
    for k in range(16):
        x, y = t.rng.uniform(-4, 96), t.rng.uniform(262, 290)
        t.veto([(x, y), (x + 7, y - 0.8), (x + 15, y)], 0.8, (0.8, 0.85, 0.8), 0.55)
    for x, y, r, s in ((14, 216, 24, 1), (140, 218, 20, 2), (320, 214, 26, 3)):
        t.veto([(x, y + r), (x + 1, y + 2)], 4, (0.3, 0.2, 0.12))
        t.lehvasto(x, y, r, r * 0.8, 150, siemen=s, koko=3.6)
    # Etuala
    t.muoto([(-10, 318), (60, 300), (150, 306), (240, 292), (350, 304), (350, 400), (-10, 400)], (0.32, 0.37, 0.15), 22, reuna=0.2)
    t.laikuta((0.5, 0.4, 0.18), 0.4, 36, 43, 300, 390, 2.0)
    # Eläimet takana
    elain(t, "hevonen", 82, 262, 0.62, (0.55, 0.28, 0.16), 1)
    elain(t, "peura", 326, 264, 0.52, (0.6, 0.42, 0.25), -1)
    # Tiedon puu: runko x 220, latvus lintu (232, 118) sisällään
    puu = (0.44, 0.31, 0.19)
    t.muoto([(204, 312), (212, 296), (212, 250), (210, 190), (206, 150), (196, 112), (204, 108), (216, 140), (222, 104), (230, 104), (228, 146), (246, 116), (253, 120), (236, 158), (232, 200), (231, 250), (234, 296), (246, 312), (226, 306)], puu, 9,
            poimut=[([(217, 296), (218, 240), (216, 170)], 1.8, 0.55), ([(226, 300), (225, 230), (227, 160)], 1.8, 0.55), ([(221, 280), (222, 220), (221, 170)], 1.2, -0.5)])
    for x, y, rx, ry, n, s in ((160, 94, 42, 34, 330, 5), (282, 92, 42, 34, 330, 6), (222, 56, 60, 40, 520, 7), (196, 122, 34, 22, 220, 8), (258, 122, 36, 22, 220, 9), (228, 92, 48, 32, 360, 10)):
        t.lehvasto(x, y, rx, ry, n, siemen=s, koko=4.4)
    for x, y in ((150, 104), (178, 78), (206, 44), (252, 52), (286, 82), (298, 108), (182, 128), (268, 130), (232, 78), (200, 96)):
        t.soikio(x, y, 5.2, 5.0, (0.76, 0.2, 0.11), kiilto=0.7)
        t.veto([(x, y - 5), (x + 1, y - 9)], 0.9, TUMMA)
    # Käärme rungon ympärillä
    mato = [(238, 262), (222, 268), (206, 258), (214, 246), (232, 240), (239, 228), (226, 222), (208, 218), (206, 206), (222, 200), (237, 194), (236, 182), (222, 178), (208, 176), (200, 166), (190, 164)]
    t.raaja(mato, [2.5, 4, 5.4, 6, 6.6, 7, 7, 7.2, 7.2, 7.2, 7, 7, 6.6, 6, 6, 5], (0.4, 0.46, 0.2), r=3.6)
    for i in range(1, len(mato) - 2):
        t.veto([mato[i], ((mato[i][0] + mato[i + 1][0]) / 2, (mato[i][1] + mato[i + 1][1]) / 2)], 1.6, (0.78, 0.62, 0.22), 0.8)
    t.muoto([(194, 160), (186, 159), (178, 163), (180, 168), (190, 169), (196, 167)], (0.46, 0.5, 0.22), 4)
    t.soikio(186, 162.6, 1.2, 1.2, TUMMA, reuna=0)
    t.veto([(178, 166), (173, 168), (170, 166)], 0.9, PUNA)
    # Eeva ja Aatami
    alaston(t, 168, 312, 1.24, True, 1)
    alaston(t, 278, 310, 1.28, False, -1)
    # Etualan eläimet; avain (84, 340) ja etana (150, 330) jäävät nurmelle
    t.ruoho(620, 306, 392, (0.34, 0.4, 0.15), 6)
    elain(t, "leijona", 268, 368, 0.96, (0.82, 0.6, 0.3), -1)
    elain(t, "janis", 34, 372, 1.15, (0.66, 0.54, 0.4), 1)
    for k, (x, y) in enumerate([(20, 326), (120, 372), (186, 362), (206, 378), (64, 306), (324, 330), (112, 318), (56, 366)]):  # kukat
        t.veto([(x, y + 13), (x + 1, y + 5), (x, y)], 1.2, (0.24, 0.36, 0.14))
        c = [(0.86, 0.8, 0.72), (0.74, 0.24, 0.2), (0.86, 0.66, 0.24)][k % 3]
        for i in range(5):
            a = i * math.tau / 5
            t.soikio(x + math.cos(a) * 3.4, y + math.sin(a) * 3.4, 2.6, 2.2, c, reuna=0.5)
        t.soikio(x, y, 1.7, 1.7, (0.5, 0.3, 0.1), reuna=0)
    for laji, x, y in (("lintu", 232, 118), ("avain", 84, 340), ("etana", 150, 330)):
        piilokuva(t, laji, x, y)
    talleta("puutarha", t.maalaa(lauta=56), 340, 390)


# --- Seinän soikiot ja friisi ---------------------------------------------------------------------------------------------

def lehti(t, x, y, suunta, pit, lev, c, kaareva=0.6):
    """Akantuksen lehdykkä: leveä tyvi, liuskainen ulkoreuna ja kaareutuva kärki; tumma keskisuoni ja vaalea reuna."""
    n = 16
    q, w = [], []
    a = suunta
    px, py = x, y
    for i in range(n):
        u = i / (n - 1)
        q.append((px, py))
        w.append(lev * (0.35 + 1.25 * math.sin(math.pi * min(1.0, 0.18 + 0.82 * u) ** 0.85)) * (1 - u ** 3))
        px += math.cos(a) * pit / n
        py += math.sin(a) * pit / n
        a += kaareva * 1.9 / n * (0.4 + u)
    q = np.array(q)
    d = np.gradient(q, axis=0)
    d /= np.linalg.norm(d, axis=1)[:, None] + 1e-9
    nor = np.stack([-d[:, 1], d[:, 0]], 1) * (-1 if kaareva > 0 else 1)  # ulkokaaren puoli
    w = np.array(w)
    liuska = 1 + 0.32 * np.abs(np.sin(np.arange(n) / (n - 1) * math.pi * 3.2))
    piiri = np.concatenate([q + nor * (w * 0.62 * liuska)[:, None], (q - nor * (w * 0.4)[:, None])[::-1]])
    t.muoto(piiri, c, lev * 0.55, reuna=0.85, varjo=0.5)
    t.veto((q - nor * (w * 0.12)[:, None])[1:-2:3], lev * 0.26, np.array(c) * 0.42, 0.75)
    t.veto((q + nor * (w * 0.4)[:, None])[2:-3:3], lev * 0.2, (0.98, 0.88, 0.58), 0.7)


def rocaille(t, p, lev, c, peilaa=False, lehdet=3):
    """Rokokoon C-kierukka polun p mukaan: leveä akantusvarsi, joka ohenee kiharaan ja nuppiin, lehdykät ulkokaarella. Varjopuoli tummalla ja
    valopuoli vaalealla vedolla kuten esikuvan maalatuissa kehyksissä."""
    q = kaari(p, False, 10)
    n = len(q)
    d = np.gradient(q, axis=0)
    d /= np.linalg.norm(d, axis=1)[:, None] + 1e-9
    nor = np.stack([-d[:, 1], d[:, 0]], 1) * (-1 if peilaa else 1)
    kulma = np.arctan2(d[:, 1], d[:, 0])
    for j in range(lehdet):  # takimmaiset (kärjen puolella) ensin
        u = 0.62 - 0.52 * j / max(lehdet - 1, 1)
        i = int(u * n)
        l = lev * (4.4 - 1.5 * u)
        ulos = math.atan2(nor[i][1], nor[i][0])
        ero = (kulma[i] - ulos + math.pi) % math.tau - math.pi
        lehti(t, q[i][0], q[i][1], ulos + ero * 0.42, l, lev * (1.2 - 0.4 * u), np.array(c) * (0.95 + 0.05 * (j % 2)), 0.75 * (1 if ero > 0 else -1))
    uu = np.linspace(0, 1, n)
    w = lev * (0.35 + 1.15 * np.sin(math.pi * np.minimum(1, 0.2 + uu * 0.8)) ** 0.8) * (1 - 0.35 * uu)
    ulko = w * 0.62 * (1 + 0.16 * np.abs(np.sin(uu * math.pi * 6)) * (uu < 0.7))
    piiri = np.concatenate([q + nor * ulko[:, None], (q - nor * (w * 0.5)[:, None])[::-1]])
    t.muoto(piiri, c, lev * 0.6, sileä=False, reuna=0.9, varjo=0.48)
    t.veto((q - nor * (w * 0.2)[:, None])[2: int(n * 0.9): 4], lev * 0.3, np.array(c) * 0.42, 0.8)
    t.veto((q + nor * (w * 0.3)[:, None])[2: int(n * 0.9): 4], lev * 0.24, (0.98, 0.88, 0.58), 0.8)
    t.soikio(q[-1][0], q[-1][1], lev * 0.6, lev * 0.6, np.array(c) * 1.06, reuna=0.9)


def spiraali(x, y, r0, r1, a0, kierros, n=14):
    return [(x + math.cos(a0 + kierros * i / (n - 1)) * (r0 + (r1 - r0) * i / (n - 1)), y + math.sin(a0 + kierros * i / (n - 1)) * (r0 + (r1 - r0) * i / (n - 1))) for i in range(n)]


KW, KH = 300, 330  # soikion ruutu kehyksineen
KX, KY, RX, RY = 150, 168, 88, 112


def kartussi(nimi, aihe, siemen):
    """Soikea maalaus okranvärisessä rokokookehyksessä, läpinäkyvä tausta (maalattu suoraan seinälautoihin)."""
    t = Taulu(KW, KH, siemen)
    aihe(t)
    sis = t.a.copy()
    yy, xx = np.mgrid[0:t.H, 0:t.W] / S
    e = np.hypot((xx - KX) / RX, (yy - KY) / RY)
    # Kehys omalle pohjalleen: peitto saadaan siitä, mihin on maalattu.
    t.a[:] = -1.0
    ok = np.array((0.78, 0.53, 0.19))
    for s in (-1, 1):
        def P(u, v):
            return (KX + s * u, KY + v)
        rocaille(t, [P(12, 126), P(44, 138), P(80, 128), P(106, 104), P(122, 92), P(134, 100), P(130, 112), P(121, 110)], 10, ok, s < 0)
        rocaille(t, [P(84, 98), P(104, 66), P(108, 30), P(114, 4), P(126, -4), P(134, 6), P(127, 15)], 9.5, ok * 0.96, s < 0)
        rocaille(t, [P(98, 14), P(106, -26), P(98, -66), P(106, -90), P(120, -94), P(125, -82), P(116, -76)], 9.0, ok, s < 0)
        rocaille(t, [P(90, -62), P(70, -98), P(46, -120), P(40, -138), P(50, -148), P(61, -141), P(56, -132)], 8.5, ok * 1.03, s < 0, 2)
        rocaille(t, [P(34, 130), P(16, 134), P(5, 142), P(6, 154), P(16, 156), P(18, 148)], 6.5, ok * 0.95, s > 0, 0)
    # Simpukka huipulla
    for i in range(7):
        a = -math.pi / 2 + (i - 3) * 0.32
        lehti(t, KX + math.cos(a) * 2, KY - 116, a, 36, 7.5, ok * (1.08 if i % 2 else 0.94), 0.25 * (1 if i >= 3 else -1))
    # Sininen kukkaköynnös kehyksen lomassa kuten esikuvassa
    for s in (-1, 1):
        for i in range(9):
            a = -1.2 + i * 0.3
            x, y = KX + s * (RX + 17) * math.cos(a), KY + (RY + 13) * math.sin(a)
            t.soikio(x, y, 4.2, 3.2, (0.25, 0.36, 0.4), kulma=a, reuna=0.8)
            if i % 3 == 1:
                t.soikio(x, y, 3.0, 3.0, (0.72, 0.3, 0.2), reuna=0.7)
    # Soikion lista
    for r, w, c in ((1.055, 7.5, ok), (1.0, 2.6, (0.95, 0.86, 0.6)), (1.105, 2.0, ok * 0.6)):
        q = [(KX + math.cos(a) * RX * r, KY + math.sin(a) * RY * r) for a in np.linspace(0, math.tau, 90)]
        t.veto(q[:46], w * 1.35, c)
        t.veto(q[44:], w * 1.35, c)
    kehys = t.a
    peitto = np.clip((kehys.min(2) + 1.0) * 1.4, 0, 1)
    vari = np.clip(np.where(peitto[..., None] > 0.02, (kehys + (1 - peitto[..., None])) / np.maximum(peitto[..., None], 0.02), kehys), 0, 1)
    for k in range(3):  # väri levitetään reunan yli, ettei läpinäkyvään reunaan jää tummaa kehää
        vv = vari[..., k]
        m = (peitto > 0.6).astype(np.float32)
        bl = nd.gaussian_filter(vv * m, 5) / (nd.gaussian_filter(m, 5) + 1e-4)
        vari[..., k] = np.where(peitto > 0.6, vv, np.clip(bl, 0, 1))
    sm = np.clip((1.02 - e) * 40, 0, 1)
    t.a = np.where((peitto > 0.3)[..., None], vari, sis * sm[..., None] + vari * (1 - sm[..., None]))
    alfa = np.maximum(peitto, sm)
    alfa *= 1 - 0.55 * np.clip(kohina(t.H, t.W, 6 * S, siemen + 71, 3) * 5 - 3.9, 0, 1)  # maali kulunut lautaan
    k = t.maalaa(lauta=66, halkeamat=0.35)
    talleta("soikio_" + nimi, k, KW, KH, alfa)


def aihe_karitsa(t):
    t.pystyvari([(0, (0.24, 0.42, 0.5)), (150, (0.66, 0.68, 0.58)), (220, (0.88, 0.76, 0.5)), (330, (0.4, 0.4, 0.18))])
    for k in range(40):
        a = k * math.tau / 40
        t.veto([(150 + math.cos(a) * 30, 140 + math.sin(a) * 30), (150 + math.cos(a) * 95, 140 + math.sin(a) * 95)], 3, (0.96, 0.84, 0.48), 0.5)
    for i, p in enumerate([(84, 90, 60, 34), (216, 84, 66, 36), (150, 66, 60, 24), (228, 150, 40, 26), (72, 150, 40, 26)]):
        t.pilvi(*p, siemen=i * 3)
    t.muoto([(40, 238), (90, 222), (150, 214), (212, 222), (262, 238), (262, 340), (40, 340)], (0.4, 0.44, 0.2), 16, reuna=0.3)
    t.ruoho(200, 226, 290, (0.36, 0.42, 0.17), 4, 50, 250)
    # Ristilippu
    t.veto([(182, 226), (186, 150), (188, 96)], 3, (0.5, 0.33, 0.16))
    t.veto([(178, 108), (198, 109)], 3, (0.5, 0.33, 0.16))
    t.muoto([(188, 114), (206, 110), (222, 118), (240, 114), (232, 126), (240, 138), (220, 140), (204, 134), (187, 140)], (0.92, 0.89, 0.8), 8, poimut=[([(204, 114), (206, 126), (203, 136)], 2, 0.5)])
    t.veto([(190, 127), (212, 125), (232, 127)], 3.2, PUNA)
    t.veto([(210, 113), (212, 125), (210, 137)], 3.2, PUNA)
    # Karitsa
    v = np.array((0.93, 0.9, 0.82))
    for x, k in ((116, 0.8), (168, 0.8), (124, 1), (176, 1)):
        t.raaja([(x, 206), (x + 1, 222), (x, 238)], [8, 6, 5], v * k)
        t.soikio(x, 239, 4, 2.4, TUMMA)
    t.muoto([(110, 184), (134, 176), (164, 176), (186, 184), (190, 204), (176, 216), (140, 218), (112, 212), (102, 198)], v, 15)
    rng = np.random.default_rng(4)
    for _ in range(110):
        a, d = rng.uniform(0, math.tau), math.sqrt(rng.random())
        x, y = 146 + math.cos(a) * 41 * d, 197 + math.sin(a) * 18 * d
        t.veto(spiraali(x, y, 3.6, 0.6, rng.uniform(0, 6), 4.5, 7), 0.9, v * rng.uniform(0.6, 0.95), 0.55)
    t.muoto([(104, 194), (92, 176), (88, 160), (98, 152), (110, 158), (122, 178)], v, 9)
    t.muoto([(100, 148), (86, 152), (70, 168), (74, 175), (88, 173), (102, 166)], v * 1.02, 7)
    t.muoto([(102, 154), (116, 154), (120, 163), (108, 162)], v * 0.85, 3)
    t.soikio(87, 160, 1.7, 1.7, TUMMA, reuna=0)
    t.veto([(72, 171), (77, 170), (80, 172)], 1.0, (0.5, 0.2, 0.16))
    for r in (15, 18):
        t.veto([(92 + math.cos(a) * r, 156 + math.sin(a) * r * 0.9) for a in np.linspace(math.pi * 1.05, math.pi * 1.95, 9)], 1.4, (0.95, 0.8, 0.36))


def aihe_joona(t):
    t.pystyvari([(0, (0.16, 0.24, 0.32)), (120, (0.42, 0.52, 0.55)), (180, (0.82, 0.72, 0.5)), (184, (0.18, 0.36, 0.42)), (330, (0.06, 0.16, 0.22))])
    for i, p in enumerate([(90, 78, 80, 44), (200, 74, 90, 44), (150, 100, 60, 26), (236, 120, 40, 28)]):
        t.pilvi(*p, siemen=i * 11, c=(0.7, 0.69, 0.66), varjo=(0.2, 0.26, 0.34))
    # Laiva
    t.veto([(196, 176), (196, 96)], 3, RUSK)
    t.muoto([(194, 104), (214, 112), (226, 132), (218, 156), (196, 160), (204, 132)], (0.88, 0.8, 0.62), 10, poimut=[([(204, 110), (214, 132), (208, 156)], 2, 0.5)])
    t.muoto([(160, 168), (180, 174), (212, 174), (238, 164), (230, 186), (210, 196), (178, 194)], (0.5, 0.31, 0.17), 9, poimut=[([(166, 178), (196, 184), (232, 176)], 1.4, 0.6)])
    for x in (178, 190, 214):
        t.paa(x, 164, 5.2, tukka=(0.3, 0.2, 0.1))
        t.muoto([(x - 6, 176), (x - 4, 169), (x + 4, 169), (x + 6, 176)], [PUNA, OKRA, SINI][x % 3], 3)
    # Valas ja Joona
    t.muoto([(66, 262), (72, 224), (96, 204), (130, 204), (164, 222), (196, 250), (216, 246), (232, 226), (240, 244), (236, 262), (206, 282), (150, 288), (92, 284)], (0.32, 0.42, 0.46), 22)
    t.muoto([(92, 208), (76, 190), (62, 190), (66, 210), (74, 232), (92, 244), (118, 240), (106, 224)], (0.5, 0.14, 0.12), 8)
    for x, y in ((70, 199), (78, 204), (86, 211), (94, 219), (78, 234), (88, 240), (98, 242)):
        t.muoto([(x - 2.4, y), (x + 2.4, y), (x + (1 if y < 225 else -1), y + (7 if y < 225 else -7))], (0.95, 0.93, 0.85), 1.5)
    t.soikio(118, 220, 5.4, 4.6, (0.92, 0.88, 0.76))
    t.soikio(116.5, 220.5, 2.4, 2.4, TUMMA, reuna=0)
    t.veto([(128, 206), (124, 190), (114, 184)], 2.2, (0.8, 0.87, 0.87), 0.8)
    t.veto([(130, 206), (136, 188), (146, 184)], 2.2, (0.8, 0.87, 0.87), 0.8)
    t.raaja([(94, 232), (92, 214), (90, 198)], [15, 15, 12], (0.82, 0.62, 0.3))
    t.raaja([(86, 206), (76, 192), (72, 178)], [6, 5, 4], IHO)
    t.raaja([(96, 206), (108, 194), (112, 180)], [6, 5, 4], IHO)
    t.paa(91, 188, 7.6, tukka=(0.32, 0.2, 0.1), parta=(0.34, 0.22, 0.12), katse=0.4)
    rng = np.random.default_rng(12)
    for y in (196, 214, 262, 278, 292):
        for x in np.arange(56, 250, 24):
            if 200 < y < 260 and 60 < x < 200:
                continue
            xx = x + rng.uniform(-6, 6)
            t.veto([(xx - 11, y + 3), (xx - 3, y - 3), (xx + 5, y - 4), (xx + 8, y), (xx + 4, y + 1)], 2.0, (0.84, 0.87, 0.82), 0.75)


def aihe_enkeli(t):
    t.pystyvari([(0, (0.14, 0.3, 0.4)), (170, (0.44, 0.56, 0.56)), (330, (0.7, 0.66, 0.5))])
    t.laikuta((0.09, 0.2, 0.3), 0.5, 60, 5, 0, 200, 1.8)
    for i, p in enumerate([(86, 120, 60, 40), (224, 110, 66, 40), (150, 76, 80, 26), (104, 254, 110, 50), (200, 256, 110, 54), (150, 276, 120, 40)]):
        t.pilvi(*p, siemen=i * 7 + 3)
    for p in (-1, 1):
        t.siipi(150 + p * 8, 152, 86, (-0.75 if p > 0 else math.pi + 0.75), p, c=(0.92, 0.9, 0.84), sulkia=11)
    # Istuva enkeli harppuineen
    t.muoto([(132, 150), (168, 150), (174, 178), (190, 206), (206, 236), (188, 252), (160, 246), (138, 256), (112, 250), (104, 230), (120, 206), (128, 178)], (0.72, 0.2, 0.13), 14,
            poimut=[([(146, 186), (140, 214), (126, 246)], 3.2, 0.6), ([(158, 188), (160, 216), (156, 244)], 3.2, 0.55), ([(168, 190), (182, 214), (192, 242)], 3.2, 0.6), ([(150, 190), (150, 214), (142, 246)], 2.2, -0.6)])
    t.muoto([(134, 150), (166, 150), (168, 176), (150, 184), (132, 176)], (0.88, 0.82, 0.66), 8, poimut=[([(146, 154), (148, 166), (146, 180)], 2, 0.4), ([(158, 154), (156, 166), (158, 178)], 2, 0.4)])
    t.veto([(131, 178), (150, 185), (169, 178)], 4, OKRA)
    for x in (132, 172):
        t.muoto([(x - 6, 250), (x + 4, 248), (x + 10, 258), (x - 4, 262)], IHO, 3)
    t.muoto([(186, 146), (204, 138), (212, 152), (206, 196), (192, 222), (182, 214), (194, 190), (198, 158), (190, 156)], OKRA, 5, kiilto=0.5)
    t.veto([(188, 152), (184, 184), (186, 216)], 3, (0.86, 0.64, 0.26))
    for i in range(7):
        t.veto([(188 + i * 2.0, 156 + i * 0.5), (186 + i * 1.8, 212 - i * 6)], 0.6, (0.98, 0.94, 0.76), 0.9)
    t.raaja([(134, 158), (128, 178), (150, 188), (180, 184)], [11, 10, 8, 5], IHO)
    t.raaja([(166, 158), (180, 168), (192, 172)], [11, 9, 5], IHO)
    t.raaja([(150, 152), (151, 142)], [10, 9], IHO)
    t.paa(151, 130, 12.5, tukka=(0.74, 0.5, 0.2), katse=0.5, kallistus=0.12, pitka=False, nimbus=(0.97, 0.84, 0.44))
    t.kerubi(96, 206, 8.5, -0.2)
    t.kerubi(206, 92, 8.0, 0.2)


def aihe_jaakob(t):
    t.pystyvari([(0, (0.86, 0.72, 0.4)), (110, (0.42, 0.52, 0.54)), (210, (0.24, 0.34, 0.4)), (330, (0.26, 0.26, 0.14))])
    for k in range(30):
        a = 0.25 + k * (math.pi - 0.5) / 29
        t.veto([(166 + math.cos(a) * 16, 44 + math.sin(a) * 16), (166 + math.cos(a) * 92, 44 + math.sin(a) * 92)], 3, (0.98, 0.87, 0.52), 0.55)
    for i, p in enumerate([(96, 84, 64, 40), (232, 92, 60, 40), (120, 118, 50, 26), (218, 132, 50, 28)]):
        t.pilvi(*p, siemen=i * 5 + 8)
    t.muoto([(40, 250), (96, 232), (150, 238), (210, 228), (262, 246), (262, 340), (40, 340)], (0.34, 0.36, 0.17), 16, reuna=0.3)
    # Tikapuut
    for d in (0, 20):
        t.raaja([(152 + d, 252), (158 + d * 0.9, 150), (162 + d * 0.7, 58)], [5, 4, 3], (0.72, 0.52, 0.27))
    for i in range(15):
        u = i / 14
        y = 246 - u * 180
        t.veto([(152.5 + u * 9.5, y), (172 + u * 4.4, y)], 2.6 - u * 1.0, (0.8, 0.6, 0.32))
    # Enkelit tikapuilla
    for x, y, k, c, s in ((162, 214, 0.52, (0.88, 0.83, 0.7), 1), (170, 150, 0.42, SINI, -1), (166, 98, 0.32, (0.86, 0.62, 0.3), 1)):
        for p in (-1, 1):
            t.siipi(x + p * 4 * k, y - 72 * k, 56 * k, (-0.9 if p > 0 else math.pi + 0.9), p, sulkia=7)
        t.seisova(x, y, k, c, tukka=(0.7, 0.46, 0.2), katse=0.5 * s)
    # Nukkuva Jaakob kiveä vasten
    t.soikio(92, 246, 17, 12, (0.56, 0.54, 0.5))
    t.muoto([(98, 242), (122, 236), (156, 244), (190, 252), (212, 262), (206, 272), (170, 274), (124, 270), (100, 262)], (0.3, 0.42, 0.34), 12, poimut=[([(118, 244), (150, 256), (196, 266)], 2.4, 0.6), ([(112, 254), (146, 264), (180, 270)], 2.4, 0.55), ([(126, 240), (160, 250), (196, 260)], 1.8, -0.6)])
    t.muoto([(206, 262), (222, 262), (228, 270), (208, 272)], IHO2, 3)
    t.raaja([(108, 246), (120, 258), (100, 264)], [9, 8, 5], (0.62, 0.22, 0.14))
    t.paa(98, 236, 9.5, tukka=(0.34, 0.2, 0.1), parta=(0.36, 0.22, 0.12), kallistus=-1.0)
    t.ruoho(170, 256, 300, (0.34, 0.38, 0.15), 9, 50, 250)


def friisi():
    """Rokokoofriisin yksi jakso (400 x 110, jatkuu reunasta toiseen), läpinäkyvä tausta."""
    w, h = 400, 110
    t = Taulu(w * 2, h, 55)  # kaksi jaksoa, joista leikataan keskimmäinen
    t.a[:] = -1.0
    ok = np.array((0.78, 0.53, 0.19))
    for jakso in range(-1, 3):
        x0 = jakso * w
        for s in (-1, 1):
            def P(u, v):
                return (x0 + w / 2 + s * u, v)
            rocaille(t, [P(4, 90), P(40, 98), P(82, 88), P(108, 58), P(130, 38), P(152, 42), P(154, 60), P(141, 66), P(136, 57)], 11, ok, s < 0, 3)
            rocaille(t, [P(98, 70), P(124, 92), P(160, 96), P(184, 82), P(188, 64), P(176, 58), P(171, 67)], 9.5, ok * 0.95, s > 0, 2)
            rocaille(t, [P(58, 90), P(54, 66), P(64, 42), P(80, 34), P(90, 44), P(82, 52)], 8.0, ok * 1.04, s < 0, 2)
            rocaille(t, [P(18, 88), P(22, 62), P(14, 42), P(22, 26), P(35, 30), P(31, 40)], 7.5, ok, s > 0, 1)
        for i in range(5):  # simpukka jakson keskellä
            a = -math.pi / 2 + (i - 2) * 0.42
            lehti(t, x0 + w / 2, 86, a, 30, 7, ok * (1.08 if i % 2 else 0.94), 0.25 * (1 if i >= 2 else -1))
    peitto = np.clip((t.a.min(2) + 1.0) * 1.4, 0, 1)
    vari = np.clip((t.a + (1 - peitto[..., None])) / np.maximum(peitto[..., None], 0.02), 0, 1)
    m = (peitto > 0.6).astype(np.float32)
    for k in range(3):
        bl = nd.gaussian_filter(vari[..., k] * m, 5) / (nd.gaussian_filter(m, 5) + 1e-4)
        vari[..., k] = np.where(peitto > 0.6, vari[..., k], np.clip(bl, 0, 1))
    t.a = vari.astype(np.float32)
    k = t.maalaa(halkeamat=0.3)
    i0 = int(w * S / 2)
    # Sauma: kohina ei ole jaksollinen, joten reunat häivytetään toisiinsa.
    k, a = k[:, i0:i0 + w * S].copy(), peitto[:, i0:i0 + w * S]
    r = int(20 * S)
    u = np.linspace(0.5, 0, r)[None, :, None]
    alku, loppu = k[:, :r].copy(), k[:, -r:].copy()
    k[:, :r] = alku * (1 - u) + loppu[:, ::-1] * u
    k[:, -r:] = loppu * (1 - u[:, ::-1]) + alku[:, ::-1] * u[:, ::-1]
    talleta("friisi", k, w, h, a)


AIHEET = {"taivas": taivas, "arkki": arkki, "puutarha": puutarha, "friisi": friisi,
          "karitsa": lambda: kartussi("karitsa", aihe_karitsa, 61), "joona": lambda: kartussi("joona", aihe_joona, 62),
          "enkeli": lambda: kartussi("enkeli", aihe_enkeli, 63), "jaakob": lambda: kartussi("jaakob", aihe_jaakob, 64)}

if __name__ == "__main__":
    for n in sys.argv[1:] or AIHEET:
        AIHEET[n]()
