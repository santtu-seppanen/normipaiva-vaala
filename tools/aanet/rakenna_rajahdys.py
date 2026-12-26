"""Räjähdysäänet lennokintorjuntaan (scripts/lennokki_game.gd): lasketut, ei äänitteitä. CC0, tehty tätä peliä varten.
rajahdys_0–2.wav = maahan syöksyvä kone (basson pudotus, kohina, rätinä), rajahdys_ilma_0–2.wav = ammuksen pamaus ilmassa,
suihku.wav = lennokin pienen suihkumoottorin suhina (saumaton silmukka).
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


def suihku(kesto=6.0):
    """Suihkun suhina: kohina muotoillaan suoraan taajuustasossa satunnaisin vaihein, joten silmukka on saumaton. Päällä heikko
    turbiinin ujellus, jonka taajuudet ovat silmukan monikertoja, ja hidas pyörteily tasossa."""
    rng = np.random.default_rng(12)
    n = int(kesto * SR)
    f = np.fft.rfftfreq(n, 1 / SR)

    def kohina(muoto):
        x = np.fft.irfft(muoto * np.exp(2j * np.pi * rng.random(len(f))), n)
        return x / np.sqrt(np.mean(x ** 2))

    k = np.maximum(f, 1.0)
    jyly = kohina((k / 90) ** 2 / (1 + (k / 90) ** 2) / (1 + (k / 420) ** 2) / np.sqrt(k))
    suhina = kohina((k / 700) ** 2 / (1 + (k / 700) ** 2) / (1 + (k / 5200) ** 2) / k ** 0.25)
    t = np.arange(n) / SR
    pyorre = 1 + 0.10 * np.sin(2 * np.pi * t * 5 / kesto) + 0.07 * np.sin(2 * np.pi * t * 13 / kesto + 1.0) + \
        0.12 * kohina((f > 0.5) * (f < 9)) * 0.5
    ujellus = sum(a * np.sin(2 * np.pi * round(h * kesto) / kesto * t + 0.35 * np.sin(2 * np.pi * t * 7 / kesto))
                  for h, a in ((2480, 1.0), (4960, .35), (3725, .22)))
    x = (jyly * .55 + suhina * .8) * pyorre + ujellus * .11
    return x / np.abs(x).max() * 10 ** (-1.5 / 20)


subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-ar", "32000", "-c:a", "pcm_s16le",
                os.path.join(ULOS, "suihku.wav")], input=suihku().astype("f4").tobytes(), check=True)
print("suihku")
