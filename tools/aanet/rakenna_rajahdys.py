"""Räjähdysäänet lennokintorjuntaan (scripts/lennokki_game.gd): lasketut, ei äänitteitä. CC0, tehty tätä peliä varten.
rajahdys_0–2.wav = maahan syöksyvä kone (basson pudotus, kohina, rätinä), rajahdys_ilma_0–2.wav = ammuksen pamaus ilmassa.
Ajo: python3 tools/aanet/rakenna_rajahdys.py   (numpy, ffmpeg)"""
import os
import subprocess

import numpy as np

SR = 48000
ULOS = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sounds")


def suodata(x, lo, hi):
    f = np.fft.rfftfreq(len(x), 1 / SR)
    g = (f / lo) ** 2 / (1 + (f / lo) ** 2) / (1 + (f / hi) ** 2)
    return np.fft.irfft(np.fft.rfft(x) * g, len(x))


def pamaus(siemen, kesto, koko, ilma):
    rng = np.random.default_rng(siemen)
    n = int(kesto * SR)
    t = np.arange(n) / SR
    alku, loppu = (150, 48) if ilma else (95, 28)
    fr = loppu + (alku - loppu) * np.exp(-t * (14 if ilma else 7))
    basso = np.tanh(np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.exp(-t * 2.1 / koko) * 2.4)
    out = np.zeros((n, 2))
    for k in range(2):
        w = rng.standard_normal(n)
        out[:, k] = (suodata(w, 30, 5500) * np.exp(-t * 15) * 1.5 + suodata(w, 40, 900) * np.exp(-t * 3.2 / koko) * 2.6 +
                     suodata(w, 25, 220) * np.exp(-t * 1.5 / koko) * (2.0 if ilma else 4.5))
        ra = (rng.random(n) < 0.0007 * np.exp(-t)) * rng.standard_normal(n)
        out[:, k] += np.convolve(ra, np.exp(-np.arange(500) / 70), "same") * np.exp(-t * .9) * (.15 if ilma else .5)
    out = np.tanh(out * 1.1) * .8 + basso[:, None] * (.4 if ilma else .75)
    out[-SR // 4:] *= np.linspace(1, 0, SR // 4)[:, None]
    return out / np.abs(out).max() * 10 ** (-1.5 / 20)


for nimi, a in [("rajahdys_0", (1, 3.6, 1.5, False)), ("rajahdys_1", (2, 3.2, 1.3, False)), ("rajahdys_2", (3, 3.4, 1.4, False)),
                ("rajahdys_ilma_0", (4, 1.5, .55, True)), ("rajahdys_ilma_1", (5, 1.4, .5, True)), ("rajahdys_ilma_2", (6, 1.6, .6, True))]:
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-ac", "1", "-ar", "32000", "-c:a", "pcm_s16le",
                    os.path.join(ULOS, nimi + ".wav")], input=pamaus(*a).astype("f4").tobytes(), check=True)
    print(nimi)
