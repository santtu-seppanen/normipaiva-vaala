#!/usr/bin/env python3
"""Rakentaa golfin äänet (assets/sounds/golf_*.ogg): lyönti raudalla, putti, pallo reikään, pallo nurmelle ja mailan viuhahdus.

Vapaata golfäänitettä ei löytynyt (haettu 2026-12: BigSoundBank, OpenGameArt, archive.org), joten äänet on mallinnettu
fysikaalisesti: mailan lavan ja pallon ominaisvärähtelyt (moodit) vaimennuksineen, turpeen tömähdys suodatettuna kohinana ja
viuhahdus kaistakohinana, jonka taajuus ja voimakkuus seuraavat lavan nopeutta. Oma teos, ei lähdeaineistoa.

Käyttö: python3 tools/aanet/rakenna_golf.py. Vaatii: numpy, ffmpeg."""
import os
import subprocess

import numpy as np

SR = 48000
ULOS = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/sounds"))


def aika(s):
    return np.arange(int(s * SR)) / SR


def moodit(s, lista, rng):
    """Vaimenevien siniaaltojen summa: [(Hz, taso, vaimennus s)]. Alkunousu 0,15 ms (kontaktin kesto)."""
    t = aika(s)
    y = np.zeros_like(t)
    for hz, a, d in lista:
        y += a * np.exp(-t / d) * np.sin(2 * np.pi * hz * (1 + rng.uniform(-0.01, 0.01)) * t + rng.uniform(0, 0.4))
    return y * (1 - np.exp(-t / 0.00015))


def kaista(x, lo, hi, jyrkkyys=2):
    f = np.fft.rfftfreq(len(x), 1 / SR)
    h = 1 / np.sqrt(1 + (np.maximum(f, 1e-3) / hi) ** (2 * jyrkkyys)) / np.sqrt(1 + (lo / np.maximum(f, 1e-3)) ** (2 * jyrkkyys))
    return np.fft.irfft(np.fft.rfft(x) * h, len(x))


def kohina(s, lo, hi, d, rng, nousu=0.001):
    t = aika(s)
    return kaista(rng.normal(size=len(t)), lo, hi) * np.exp(-t / d) * (1 - np.exp(-t / nousu))


def summa(s, osat):
    """Osat [(alku s, taso, signaali)] yhteen."""
    y = np.zeros(int(s * SR))
    for a, g, x in osat:
        i = int(a * SR)
        n = min(len(x), len(y) - i)
        y[i:i + n] += g * x[:n]
    return y


def ulkona(y, rng, taso=0.10, s=0.5):
    """Avoimen paikan sointi: harva, tumma heijastus metsänreunasta (90–260 ms) hiljaa taustalla."""
    n = int(s * SR)
    ir = np.zeros(n)
    for k in range(60):
        i = int(rng.uniform(0.06, s * 0.95) * SR)
        ir[i] += rng.normal() * np.exp(-i / SR / 0.16)
    ir = kaista(ir, 250, 2600)
    m = np.convolve(y, ir)
    out = np.zeros(max(len(y), len(m)))
    out[:len(y)] += y
    out[:len(m)] += m * taso / max(np.abs(m).max(), 1e-9) * np.abs(y).max()
    return out


def viuhu(s, huippu, lo, hi, rng):
    """Mailan viuhahdus: lavan nopeus nousee huippuun (osumahetki) ja laskee. Taajuus ja voimakkuus nopeuden mukaan."""
    t = aika(s)
    v = np.exp(-((t - huippu) / np.where(t < huippu, 0.075, 0.055)) ** 2)
    y = np.zeros_like(t)
    x = rng.normal(size=len(t))
    kaistat = np.geomspace(lo, hi, 7)
    for k in range(6):
        c = np.sqrt(kaistat[k] * kaistat[k + 1])
        paino = np.exp(-(np.log(c / (lo * (hi / lo) ** v)) / 0.45) ** 2)
        y += kaista(x, kaistat[k], kaistat[k + 1]) * paino
    return y * v ** 2.2


def kirjoita(nimi, y, huippu_db):
    y = y / np.abs(y).max() * 10 ** (huippu_db / 20)
    n = int(0.02 * SR)
    y[-n:] *= np.linspace(1, 0, n)
    p = os.path.join(ULOS, nimi + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "7", p],
                   input=y.astype("<f4").tobytes(), check=True)
    print(nimi, "%.2f s" % (len(y) / SR))


for i in range(4):  # rautalyönti: terävä napsahdus, pallon puristus, turve
    r = np.random.default_rng(100 + i)
    v = 1 + r.uniform(-0.05, 0.05)
    isku = moodit(0.25, [(3150 * v, 1.0, 0.009), (4720 * v, 0.7, 0.007), (6900 * v, 0.45, 0.005), (9300 * v, 0.22, 0.003), (2050 * v, 0.5, 0.012)], r)
    pallo = moodit(0.2, [(620 * v, 1.0, 0.010), (1180 * v, 0.5, 0.007)], r)
    y = summa(0.55, [(0.004, 1.0, isku), (0.004, 0.85, pallo), (0.004, 1.3, kohina(0.06, 1500, 9000, 0.004, r, 0.0002)),
                     (0.009, 2.6, kohina(0.3, 70, 420, 0.045, r, 0.003)), (0.014, 0.7, kohina(0.35, 1200, 5200, 0.055, r, 0.008))])
    kirjoita("golf_lyonti_%d" % i, ulkona(y, r), -2.0)
for i in range(2):  # ohuesti osunut lyönti: kilahtaa ylempää
    r = np.random.default_rng(140 + i)
    y = summa(0.5, [(0.003, 1.0, moodit(0.35, [(2480, 0.8, 0.03), (3890, 1.0, 0.026), (5630, 0.7, 0.02), (7900, 0.4, 0.012)], r)),
                    (0.003, 0.8, kohina(0.05, 2000, 11000, 0.003, r, 0.0002)), (0.006, 1.0, kohina(0.2, 90, 500, 0.03, r, 0.003))])
    kirjoita("golf_ohut_%d" % i, ulkona(y, r), -3.0)
for i in range(3):  # putti: pehmeä naksahdus
    r = np.random.default_rng(200 + i)
    y = summa(0.25, [(0.003, 1.0, moodit(0.2, [(1240, 1.0, 0.011), (2380, 0.75, 0.008), (3900, 0.3, 0.005)], r)),
                     (0.003, 0.4, kohina(0.03, 1500, 7000, 0.0025, r, 0.0002)), (0.003, 0.7, moodit(0.1, [(410, 1.0, 0.012)], r))])
    kirjoita("golf_putti_%d" % i, ulkona(y, r, 0.04, 0.3), -8.0)
for i in range(2):  # pallo reikään: kahvipurkin peltiä, kolme pomppua ja vierähdys
    r = np.random.default_rng(300 + i)
    osat = []
    for a, g in [(0.004, 1.0), (0.115, 0.55), (0.185, 0.36), (0.232, 0.22), (0.262, 0.13)]:
        osat.append((a, g, moodit(0.5, [(690, 0.55, 0.05), (1330, 1.0, 0.06), (2170, 0.8, 0.045), (3480, 0.5, 0.03), (5150, 0.3, 0.018)], r)))
        osat.append((a, g * 0.8, moodit(0.1, [(240, 1.0, 0.02)], r)))
    kirjoita("golf_reika_%d" % i, ulkona(summa(0.8, osat), r, 0.05, 0.3), -6.0)
for i in range(3):  # pallo putoaa nurmelle: tumma tömähdys ja heinän suhahdus
    r = np.random.default_rng(400 + i)
    y = summa(0.3, [(0.003, 1.0, moodit(0.15, [(105, 1.0, 0.022), (190, 0.6, 0.014)], r)), (0.003, 1.2, kohina(0.2, 120, 900, 0.018, r, 0.001)),
                    (0.006, 0.5, kohina(0.25, 1500, 6500, 0.03, r, 0.004))])
    kirjoita("golf_nurmi_%d" % i, y, -9.0)
for i in range(3):
    r = np.random.default_rng(500 + i)
    kirjoita("golf_viuhu_%d" % i, viuhu(0.5, 0.30, 320, 2600 + 300 * i, r), -9.0)
