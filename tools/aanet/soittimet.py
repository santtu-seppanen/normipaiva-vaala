#!/usr/bin/env python3
"""Soitinmallit pelin palauteääniin: kantele, haitari, huuliharppu ja puunaputukset (48 kHz, stereo, float64).

Kaikki ääni lasketaan tässä, ulkoisia äänitteitä ei käytetä. Käyttäjä on rakenna_palaute.py.

- kantele: värähtelevän kielen osaäänekset, kaksi vaimenemisnopeutta ja pieni viritysero (kanteleelle ominainen
  huojunta), näppäilykohdan loveama, sormen ääni ja kopan ominaistaajuudet sekä muiden kielten myötäsointi.
- haitari: vapaalehdykkä harmonisina, 2–3 kuorta vähän eri vireessä, palkeen paine, läpän naksahdus ja ilmavirta.
- huuliharppu: yksi lehdykkä, taivutus alussa, käsivibrato ja hengitys.
"""
import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt

SR = 48000
NIMET = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "H": 11}


def sav(s):
    """'A4' -> MIDI-numero (H = suomalainen h, # ja b sallittu)."""
    if not isinstance(s, str):
        return s
    k = NIMET[s[0]]
    i = 1
    while s[i] in "#b":
        k += 1 if s[i] == "#" else -1
        i += 1
    return 12 * (int(s[i:]) + 1) + k


def hz(m):
    return 440.0 * 2.0 ** ((sav(m) - 69) / 12.0)


def db(x):
    return 10.0 ** (x / 20.0)


def kaista(x, lo=None, hi=None, aste=2):
    if lo:
        x = sosfilt(butter(aste, lo, "high", fs=SR, output="sos"), x, axis=0)
    if hi:
        x = sosfilt(butter(aste, min(hi, SR * 0.47), "low", fs=SR, output="sos"), x, axis=0)
    return x


def panoroi(x, p):
    """p -1…1, tasateho."""
    a = (p + 1) * np.pi / 4
    return np.stack([x * np.cos(a), x * np.sin(a)], 1) * np.sqrt(2)


def reunat(x, alku=0.001, loppu=0.01):
    n, m = max(1, int(alku * SR)), max(1, int(loppu * SR))
    x[:n] *= np.linspace(0, 1, n)[:, None] if x.ndim > 1 else np.linspace(0, 1, n)
    h = 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, m))
    x[-m:] *= h[:, None] if x.ndim > 1 else h
    return x


def kantele(m, kesto=2.6, voima=0.8, vaimennus=None, paikka=0.28, pan=0.0, siemen=0):
    """Näppäilty teräskieli. vaimennus = sekunteina, jos kämmen sammuttaa kielen."""
    rng = np.random.default_rng(1000 + siemen * 97 + int(sav(m) * 10))
    f0 = hz(m)
    n = int(kesto * SR)
    t = np.arange(n) / SR
    B = 0.00009 * (f0 / 440.0) ** 0.6
    kirkkaus = 2600.0 + 5200.0 * voima
    x = np.zeros((n, 2))
    for k in range(1, 70):
        f = k * f0 * np.sqrt(1 + B * k * k)
        if f > 19000:
            break
        a = abs(np.sin(np.pi * k * paikka)) + 0.06
        a *= k ** -0.75 * np.exp(-f / kirkkaus) * (1 + rng.uniform(-0.22, 0.22))
        t60 = 5.2 * (220.0 / f0) ** 0.42 / (1 + (f / 2300.0) ** 1.25)
        for osa, (taso, kerroin, ero) in enumerate(((0.68, 0.42, 0.0), (0.34, 1.0, 1.0))):
            d = 6.91 / (t60 * kerroin)
            fa = f + ero * (0.32 + 0.10 * k ** 0.5) * (1 + 0.3 * rng.uniform(-1, 1))
            j = min(n, int(10.4 / d * SR))  # -90 dB: loppua ei tarvitse laskea
            y = a * taso * np.exp(-d * t[:j]) * np.sin(2 * np.pi * fa * t[:j] + rng.uniform(0, 0.5))
            lev = 0.16 * (1 if osa else -1) * rng.uniform(0.4, 1.0)
            x[:j, 0] += y * (1 - lev)
            x[:j, 1] += y * (1 + lev)
    x *= (1 - np.exp(-t / 0.0009))[:, None]
    # Sormi irtoaa kielestä ja koppa kumahtaa.
    k = int(0.05 * SR)
    sormi = kaista(rng.standard_normal(k), 1800, 7000) * np.exp(-np.arange(k) / SR / 0.0035) * 0.055 * voima
    x[:k] += panoroi(sormi, rng.uniform(-0.2, 0.2))
    k = min(n, int(0.35 * SR))
    tk = t[:k]
    koppa = sum(g * np.exp(-tk / d) * np.sin(2 * np.pi * f * tk) for f, g, d in
                ((172, 0.10, 0.060), (268, 0.085, 0.050), (415, 0.055, 0.036), (610, 0.035, 0.026), (890, 0.02, 0.018)))
    x[:k] += panoroi(koppa * voima, 0.0)
    if vaimennus is not None:
        v = 1 / (1 + np.exp((t - vaimennus) / (0.012 + 0.10 * vaimennus)))
        x *= v[:, None]
    x *= voima * 0.5
    x = np.stack([x[:, 0] * (1 - 0.7 * max(pan, 0)), x[:, 1] * (1 + 0.7 * min(pan, 0))], 1)
    return reunat(x, 0.0003, min(0.25, kesto * 0.2))


KIELET = ["A2", "E3", "A3", "H3", "C4", "D4", "E4", "F4", "G4", "A4", "H4", "C5", "D5", "E5", "G5", "A5"]


def myotasointi(x, taso=-17.0, kesto=2.2):
    """Kanteleessa muut kielet jäävät soimaan: kuiva ääni ajetaan avoimien kielten läpi."""
    n = int(kesto * SR)
    t = np.arange(n) / SR
    rng = np.random.default_rng(5)
    ir = np.zeros((n, 2))
    for s in KIELET:
        for k in (1, 2, 3):
            f = hz(s) * k
            y = np.exp(-t * (2.0 + f / 900.0)) * np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) / k
            ir += panoroi(y, rng.uniform(-0.8, 0.8))
    w = np.stack([fftconvolve(x[:, c], ir[:, c]) for c in (0, 1)], 1)
    w *= db(taso) * np.sqrt((x ** 2).mean() / max(1e-12, (w[:len(x)] ** 2).mean()))
    w[:len(x)] += x
    return w


KAMMAT = np.array([0, -8, -3, -10, -8, -11, -11, -15, -14, -19, -17, -18, -17, -20, -20, -23])


def _lehdykka(f, n, siemen, kaltevuus=2800.0, jyrkkyys=13.0, muoto=None):
    """Yhden lehdykän aalto taajuuskäyrästä f(t) (Hz), harmonisten tasot soittimen spektrin mukaan."""
    rng = np.random.default_rng(siemen)
    vaihe = 2 * np.pi * np.cumsum(f) / SR + rng.uniform(0, 6.28)
    fk = float(np.median(f))
    t = np.arange(n) / SR
    x = np.zeros(n)
    kampa = KAMMAT if muoto is None else np.asarray(muoto, float)
    for k in range(1, 90):
        if k * fk > 17500:
            break
        L = kampa[k - 1] if k <= len(kampa) else kampa[-1] - 1.0 * (k - len(kampa)) ** 0.7
        L += rng.uniform(-2.2, 2.2) if k > 1 else 0.0
        L -= max(0.0, np.log2(k * fk / kaltevuus)) * jyrkkyys
        if L < -78:
            continue
        nousu = 0.012 + 0.0045 * k ** 0.8  # ylä-äänekset syttyvät perussäveltä myöhemmin
        x += db(L) * (1 - np.exp(-t / nousu)) * np.sin(k * vaihe + rng.uniform(0, 6.28))
    return x


def _vaihtelu(n, siemen, hz_=3.0):
    """Hidas satunnainen vaihtelu -1…1 (palje, hengitys)."""
    rng = np.random.default_rng(siemen)
    m = max(4, int(n / SR * hz_) + 4)
    return np.interp(np.linspace(0, m - 1.01, n), np.arange(m), rng.uniform(-1, 1, m))


def haitari(m, kesto=0.4, voima=0.8, kuoret="mm", huojunta=9.0, pan=0.15, sentit=None, paine=None, siemen=0,
            naksu=1.0, paasto=0.045):
    """Yksi näppäin. kuoret: m = 8', l = 16', h = 4'. sentit(t) ja paine(t) ovat valinnaisia käyriä (t sekunteina)."""
    s0 = 5000 + siemen * 131 + int(sav(m) * 10)
    n = int((kesto + paasto * 4) * SR)
    t = np.arange(n) / SR
    f0 = hz(m)
    pc = 1.6 * _vaihtelu(n, s0, 2.5) + (sentit(t) if sentit else 0.0)
    pc = pc - 14 * np.clip((t - kesto) / (paasto * 3), 0, 1)  # vire laskee, kun läppä sulkeutuu
    ulos = np.zeros((n, 2))
    m_nro = 0
    virheet = {1: [0.0], 2: [-0.35, 0.65], 3: [-0.9, 0.0, 1.0]}[max(1, kuoret.count("m"))]
    for i, q in enumerate(kuoret):
        ero, okt, g = 0.0, 1.0, 1.0
        if q == "m":
            ero = virheet[m_nro] * huojunta
            m_nro += 1
        elif q == "l":
            okt, g = 0.5, 0.75
        elif q == "h":
            okt, g = 2.0, 0.4
        f = f0 * okt * 2 ** ((pc + ero) / 1200)
        y = _lehdykka(f, n, s0 + 7 * i, 2700 + 1500 * voima) * g
        ulos += panoroi(y, np.clip(pan + (i - (len(kuoret) - 1) / 2) * 0.35, -0.9, 0.9))
    ulos /= np.sqrt(len(kuoret)) * 1.6
    p = 1 + 0.05 * _vaihtelu(n, s0 + 3, 5.0)
    if paine:
        p = p * paine(t)
    v = (1 - np.exp(-t / (0.010 + 0.012 * (1 - voima)))) * np.where(t < kesto, 1.0, np.exp(-(t - kesto) / paasto))
    ulos *= (v * p)[:, None]
    rng = np.random.default_rng(s0 + 9)
    ilma = kaista(rng.standard_normal((n, 2)), 900, 5200) * (v * p)[:, None] * db(-47)
    ulos += ilma
    k = int(0.03 * SR)
    isku = kaista(rng.standard_normal(k), 500, 3500) * np.exp(-np.arange(k) / SR / 0.004) * db(-31) * naksu
    ulos[:k] += panoroi(isku, pan)
    j = int(kesto * SR)
    if j + k < n:
        ulos[j:j + k] += panoroi(isku * 0.6, pan)
    return reunat(ulos * voima * 0.42, 0.0005, 0.02)


def basso(m, kesto=0.16, voima=0.8, siemen=0):
    """Haitarin perusbasso: sävel kolmessa oktaavissa, vasemmalla."""
    m = sav(m)
    a = haitari(m, kesto, voima, "m", pan=-0.45, siemen=siemen + 1, naksu=1.6)
    for o, g in ((12, 0.7), (24, 0.35)):
        b = haitari(m + o, kesto, voima * g, "m", pan=-0.35, siemen=siemen + 2 + o, naksu=0)
        a = a + b[:len(a)]
    return kaista(a, None, 3800) * 1.25


def sointu(savelet, kesto=0.1, voima=0.6, siemen=0):
    """Haitarin sointubasso (humpan jälki-isku)."""
    a = None
    for i, m in enumerate(savelet):
        b = haitari(m, kesto, voima, "m", pan=-0.4, siemen=siemen + 11 * i, naksu=0.5 if i else 1.4)
        a = b if a is None else a + b
    return kaista(a, 120, 4500) * 0.8


HUULI = [0, -4, -5, -7, -10, -12, -13, -16, -18, -20, -21, -24]


def huuliharppu(m, kesto=0.5, voima=0.8, vibrato=0.5, taivutus=-45.0, loppu=0.0, pan=0.0, siemen=0, sentit=None,
                lepatus=5.4):
    """taivutus = alun vireen matka (senttiä), loppu = lopun taivutus alas."""
    s0 = 9000 + siemen * 173 + int(sav(m) * 10)
    paasto = 0.06
    n = int((kesto + paasto * 5) * SR)
    t = np.arange(n) / SR
    mukaan = np.clip((t - 0.16) / 0.35, 0, 1)
    lfo = np.sin(2 * np.pi * lepatus * t + 0.5)
    pc = taivutus * np.exp(-t / 0.035) + loppu * np.clip((t - kesto * 0.55) / (kesto * 0.45), 0, 1.2) ** 1.6
    pc = pc + 7 * vibrato * mukaan * lfo + 2.0 * _vaihtelu(n, s0, 3.0) + (sentit(t) if sentit else 0.0)
    y = _lehdykka(hz(m) * 2 ** (pc / 1200), n, s0, 3300 + 1500 * voima, 14.0, HUULI)
    # Kädet soittimen ympärillä: auki ja kiinni, kirkkaus ja voima vaihtelevat vibraton tahdissa.
    tumma = kaista(y, None, 1500, 1)
    auki = np.clip(0.62 + 0.34 * vibrato * mukaan * lfo + 0.25 * np.exp(-t / 0.08) * -1, 0.1, 1)
    y = tumma * (1 - auki) + y * auki
    y = y + 0.55 * kaista(y, 1300, 3000, 1)
    v = (1 - np.exp(-t / 0.020)) * np.where(t < kesto, 1.0, np.exp(-(t - kesto) / paasto))
    v = v * (1 + 0.16 * vibrato * mukaan * lfo + 0.05 * _vaihtelu(n, s0 + 1, 4.0))
    rng = np.random.default_rng(s0 + 5)
    henki = kaista(rng.standard_normal(n), 1400, 7500) * (v * db(-39) + db(-41) * np.exp(-((t - 0.015) / 0.02) ** 2))
    return reunat(panoroi((y * v * 0.5 + henki) * voima * 0.62, pan), 0.001, 0.03)


def puu(f=900.0, voima=0.7, pituus=1.0, siemen=0, pan=0.0, kirkas=1.0):
    """Puukapulan naputus: palkin ominaistaajuudet (1 : 2,76 : 5,40 : 8,93) ja lyhyt kosketuskohina."""
    rng = np.random.default_rng(3000 + siemen)
    n = int(0.22 * pituus * SR) + 2000
    t = np.arange(n) / SR
    x = np.zeros(n)
    for k, (s, g, d) in enumerate(((1.0, 1.0, 0.030), (2.76, 0.5 * kirkas, 0.012), (5.40, 0.22 * kirkas, 0.0055),
                                   (8.93, 0.10 * kirkas, 0.003))):
        fk = f * s * (1 + rng.uniform(-0.02, 0.02))
        if fk < 19000:
            x += g * np.exp(-t / (d * pituus * (900 / f) ** 0.35)) * np.sin(2 * np.pi * fk * t + rng.uniform(0, 1))
    k = int(0.02 * SR)
    x[:k] += kaista(rng.standard_normal(k), 1200, 9000) * np.exp(-np.arange(k) / SR / 0.0014) * 0.35 * kirkas
    return reunat(panoroi(x * voima * 0.5, pan), 0.0002, 0.02)


def rumpu(f=62.0, voima=0.8, kesto=0.32, siemen=0):
    """Matala pehmeä tömähdys (sydän)."""
    rng = np.random.default_rng(siemen)
    n = int(kesto * SR)
    t = np.arange(n) / SR
    y = np.sin(2 * np.pi * np.cumsum(f * (1 + 0.7 * np.exp(-t / 0.018))) / SR) * np.exp(-t / (kesto * 0.28))
    y += 0.35 * np.sin(2 * np.pi * np.cumsum(2.3 * f * (1 + 0.4 * np.exp(-t / 0.02))) / SR) * np.exp(-t / (kesto * 0.14))
    y += kaista(rng.standard_normal(n), 60, 420) * np.exp(-t / 0.02) * 0.4
    return reunat(panoroi(y * voima * 0.8, 0), 0.003, 0.05)


def huone(x, t60=0.55, taso=-15.0, koko=1.0, siemen=1, hanta=None):
    """Hirsituvan (tai isomman tilan) kaiku: varhaisheijastukset ja vaimeneva hajakenttä, diskantti kuolee ensin."""
    rng = np.random.default_rng(siemen)
    n = int(t60 * 1.15 * SR)
    t = np.arange(n) / SR
    ir = np.zeros((n, 2))
    for lo, hi, kerroin in ((90, 500, 1.0), (500, 2000, 0.95), (2000, 6000, 0.62), (6000, 15000, 0.34)):
        ir += kaista(rng.standard_normal((n, 2)), lo, hi) * np.exp(-6.91 * t / (t60 * kerroin))[:, None]
    ir *= np.clip(t / (0.012 * koko), 0, 1)[:, None] ** 2
    ir /= np.sqrt((ir ** 2).sum(0))
    for i in range(9):
        k = int((0.004 + 0.019 * koko * rng.uniform(0.15, 1.0)) * SR)
        ir[k, i % 2] += 0.32 * rng.choice((-1, 1)) * rng.uniform(0.4, 1.0)
    w = np.stack([fftconvolve(x[:, c] * 0.8 + x[:, 1 - c] * 0.2, ir[:, c]) for c in (0, 1)], 1)
    y = np.zeros_like(w)
    y[:len(x)] += x
    y += w * db(taso)
    if hanta:
        y = y[:len(x) + int(hanta * SR)]
    return y


class Raita:
    """Kerää äänet aikajanalle."""

    def __init__(self):
        self.x = np.zeros((SR, 2))

    def lisaa(self, aika, y, taso=0.0):
        i = max(0, int(aika * SR))
        if i + len(y) > len(self.x):
            self.x = np.concatenate([self.x, np.zeros((i + len(y) - len(self.x) + SR // 2, 2))])
        self.x[i:i + len(y)] += y * db(taso)
        return self

    def valmis(self, kynnys=-66.0):
        """Loppu poikki, kun ääni on kadonnut."""
        e = np.abs(self.x).max(1)
        if e.max() == 0:
            return self.x[:1]
        j = np.nonzero(e > e.max() * db(kynnys))[0][-1] + 1
        return reunat(self.x[:j].copy(), 0.0002, 0.03)
