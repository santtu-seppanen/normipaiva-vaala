#!/usr/bin/env python3
"""Rakentaa kaljan juonnin äänen (assets/sounds/kulaus_*.wav): neljä-viisi kulausta pullon suusta tikkakisan kippikseen.

Mallinnettu fysikaalisesti: jokainen kulaus on kurkun matala tömähdys, nouseva kupla (ilmakuplan ominaistaajuus nousee, kun
kupla pienenee) ja pulloon sisään purkautuvan ilman pulputus, jonka sävel laskee pullon tyhjetessä (ilmatila kasvaa, joten
Helmholtzin ominaistaajuus laskee). Oma teos, ei lähdeaineistoa.

Käyttö: python3 tools/aanet/rakenna_kulaus.py. Ei vaadi muuta kuin Pythonin."""
import array
import math
import os
import random
import wave

SR = 22050
ULOS = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/sounds"))


def lisaa(y, alku, x):
    i = int(alku * SR)
    for k, v in enumerate(x):
        if i + k < len(y):
            y[i + k] += v


def liuku(s, hz0, hz1, nousu, vaimennus, taso):
    """Vaimeneva siniääni, jonka taajuus liukuu hz0 -> hz1."""
    out = []
    vaihe = 0.0
    n = int(s * SR)
    for k in range(n):
        t = k / SR
        vaihe += 2 * math.pi * (hz0 + (hz1 - hz0) * (k / n) ** 1.5) / SR
        out.append(taso * math.sin(vaihe) * (1 - math.exp(-t / nousu)) * math.exp(-t / vaimennus))
    return out


def neste(s, hz, taso, vaimennus, rng):
    """Nesteen kohina: kaistasuodatettu kohina (kaksinapainen resonaattori)."""
    r = 0.93
    a1, a2 = 2 * r * math.cos(2 * math.pi * hz / SR), -r * r
    y1 = y2 = 0.0
    out = []
    for k in range(int(s * SR)):
        t = k / SR
        y0 = rng.gauss(0, 1) * (1 - r) + a1 * y1 + a2 * y2
        y1, y2 = y0, y1
        out.append(taso * y0 * (1 - math.exp(-t / 0.006)) * math.exp(-t / vaimennus))
    return out


def tee(nimi, siemen, kulauksia, vali):
    rng = random.Random(siemen)
    y = [0.0] * int((0.12 + kulauksia * vali + 0.25) * SR)
    t = 0.03
    for i in range(kulauksia):
        osa = i / max(kulauksia - 1, 1)
        v = rng.uniform(0.85, 1.0)
        lisaa(y, t, liuku(0.09, 150, 85, 0.004, 0.028, 0.55 * v))  # kurkku
        lisaa(y, t + 0.028, liuku(0.075, rng.uniform(230, 270), rng.uniform(470, 560), 0.004, 0.03, 0.75 * v))  # kupla
        lisaa(y, t + 0.02, neste(0.12, 900, 0.5 * v, 0.035, rng))
        # Pullo hengittää: 2-3 kuplaa, sävel laskee pullon tyhjetessä.
        for k in range(rng.choice([2, 3])):
            hz = (330 - 120 * osa) * rng.uniform(0.95, 1.05)
            lisaa(y, t + 0.10 + k * 0.034, liuku(0.05, hz, hz * 1.18, 0.003, 0.018, 0.30 * v))
        t += vali * rng.uniform(0.92, 1.08)
    huippu = max(abs(v) for v in y)
    pcm = array.array("h", [round(0.7 * 32767 * v / huippu) for v in y])
    with wave.open(os.path.join(ULOS, nimi), "wb") as w:
        w.setparams((1, 2, SR, 0, "NONE", ""))
        w.writeframes(pcm.tobytes())
    print(nimi, "%.2f s" % (len(y) / SR))


tee("kulaus_0.wav", 11, 4, 0.235)
tee("kulaus_1.wav", 12, 4, 0.225)
tee("kulaus_2.wav", 13, 5, 0.195)
