#!/usr/bin/env python3
"""Rakentaa suden ulvonnat (assets/sounds/susi_ulvonta_0..2.ogg) yhdestä äänitteestä.

Lähde: https://commons.wikimedia.org/wiki/File:Wolf_howls.ogg, U.S. Fish and Wildlife Service, public domain.
Leikkaus ulvontojen väleistä, monoksi (3D-ääni), ylipäästö 160 Hz, häivytykset, metsän kaiku ja taso.

Käyttö: python3 tools/aanet/rakenna_susi.py LAHDE.ogg. Vaatii: numpy, ffmpeg."""
import hashlib
import os
import subprocess
import sys

import numpy as np

SR = 48000
SHA1 = "44ce16c609c16ce8ae05b4da61179bf6c9c4ce09"
ULOS = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/sounds"))
PALAT = [(3.25, 12.15), (12.25, 19.45), (19.75, 26.3)]  # ulvonnat (s), rajat spektrogrammin hiljaisissa kohdissa


def kaista(x, lo, hi, j=2):
    f = np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 1e-3)
    h = 1 / np.sqrt(1 + (f / hi) ** (2 * j)) / np.sqrt(1 + (lo / f) ** (2 * j))
    return np.fft.irfft(np.fft.rfft(x) * h, len(x))


def kaiku(y, rng, taso=0.22, s=1.6):
    """Harva, tumma heijastus metsänreunasta: ulvonta on aina kaukana."""
    n = int(s * SR)
    ir = np.zeros(n)
    for _ in range(140):
        i = int(rng.uniform(0.08, 0.95) * n)
        ir[i] += rng.normal() * np.exp(-i / SR / 0.45)
    ir = kaista(ir, 200, 1800)
    m = len(y) + n
    w = np.fft.irfft(np.fft.rfft(y, m) * np.fft.rfft(ir, m), m)
    ulos = np.zeros(m)
    ulos[:len(y)] = y
    return ulos + w * taso * np.sqrt(np.mean(y ** 2)) / max(np.sqrt(np.mean(w ** 2)), 1e-9)


def main():
    lahde = sys.argv[1]
    data = open(lahde, "rb").read()
    if hashlib.sha1(data).hexdigest() != SHA1:
        sys.exit("Lähde ei ole sama tiedosto kuin taulukossa.")
    raaka = subprocess.run(["ffmpeg", "-v", "error", "-i", lahde, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
                           capture_output=True, check=True).stdout
    x = np.frombuffer(raaka, np.float32).astype(np.float64)
    rng = np.random.default_rng(5)
    for k, (a, b) in enumerate(PALAT):
        y = kaista(x[int(a * SR):int(b * SR)].copy(), 160, 6500)
        n0, n1 = int(0.12 * SR), int(0.5 * SR)
        y[:n0] *= np.sin(np.linspace(0, np.pi / 2, n0)) ** 2
        y[-n1:] *= np.cos(np.linspace(0, np.pi / 2, n1)) ** 2
        y = kaiku(y, rng)
        y *= 0.63 / np.max(np.abs(y))  # huippu -4 dBFS
        nimi = os.path.join(ULOS, "susi_ulvonta_%d.ogg" % k)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "6",
                        nimi], input=y.astype(np.float32).tobytes(), check=True)
        print(os.path.basename(nimi), "%.1f s, RMS %.1f dB" % (len(y) / SR, 20 * np.log10(np.sqrt(np.mean(y ** 2)))))


main()
