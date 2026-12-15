"""Lintubongauksen äänet (assets/sounds/lintu_*.ogg): syntetisoitu tätä peliä varten, CC0. Jokainen on yksi huuto
(ei silmukka); peli soittaa niitä linnun kohdalta. Lajien äänet suomalaisten lintuoppaiden kuvausten mukaan:

- lintu_kuikka: kuikan kumea ulvonta "kuu-ik-kaa": kolme liukuvaa, harmonista säveltä (600 -> 900 -> 750 Hz).
- lintu_lokki: kalalokin nasaali "kii-kii-kiiä": kolme kirkasta huutoa 1,3–1,8 kHz, viimeinen pidempi ja laskeva.
- lintu_tiira: kalatiiran raspi "kirri-kirri-kriää": 2,6–3,4 kHz:n sävel, jota kohina ja nopea sykintä rikkovat.
- lintu_telkka: telkän siipien vihellys "vi-vi-vi" lennossa: kaistarajattu kohina, joka sykkii siiveniskujen tahdissa.
- lintu_saaksi: kalasääsken lyhyet, laskevat vihellykset "kjip kjip kjip kjip" (1,9 -> 1,5 kHz).
Ajo: python3 -I tools/aanet/rakenna_linnut.py <pelin kansio>
"""
import numpy as np, subprocess, sys, os

G = sys.argv[1]
SR = 44100
rng = np.random.default_rng(7)


def env(n, a=0.02, r=0.1):
    """Vaipan nousu ja lasku (sekunteina) n näytteen mittaan."""
    e = np.ones(n)
    na, nr = max(1, int(a * SR)), max(1, int(r * SR))
    e[:na] = np.linspace(0, 1, na)
    e[-nr:] *= np.linspace(1, 0, nr)
    return e


def tone(f0, f1, dur, harm=(1.0, 0.5, 0.25), vib=0.0, vib_hz=6.0, a=0.03, r=0.12):
    """Liukuva sävel f0 -> f1 (Hz) yläsävelineen; vib = vibraton syvyys suhteessa taajuuteen."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = np.linspace(f0, f1, n) * (1.0 + vib * np.sin(2 * np.pi * vib_hz * t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = sum(h * np.sin((k + 1) * ph) for k, h in enumerate(harm))
    return y * env(n, a, r)


def gap(dur):
    return np.zeros(int(dur * SR))


def bandnoise(dur, lo, hi):
    n = int(dur * SR)
    spec = np.fft.rfft(rng.normal(0, 1, n))
    fr = np.fft.rfftfreq(n, 1 / SR)
    spec[(fr < lo) | (fr > hi)] = 0
    y = np.fft.irfft(spec, n)
    return y / (np.abs(y).max() + 1e-9)


def save(name, y):
    y = np.concatenate([gap(0.02), y, gap(0.15)])
    y = y / (np.abs(y).max() + 1e-9) * 0.85
    raw = (y * 32767).astype(np.int16).tobytes()
    out = os.path.join(G, "assets", "sounds", name + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "4", out], input=raw, check=True)
    print(out, "%.2f s" % (len(y) / SR))


# Kuikka: pitkät, surumieliset liu'ut, vähän vibratoa.
save("lintu_kuikka", np.concatenate([
    tone(560, 640, 0.7, (1.0, 0.35, 0.12), 0.01, 5.0, 0.12, 0.15), gap(0.06),
    tone(650, 900, 0.9, (1.0, 0.35, 0.12), 0.012, 5.0, 0.1, 0.2), gap(0.05),
    tone(900, 740, 1.1, (1.0, 0.3, 0.1), 0.015, 4.5, 0.08, 0.45)]))

# Kalalokki: nasaali, paljon yläsäveliä.
nas = (1.0, 0.8, 0.6, 0.45, 0.3, 0.2)
save("lintu_lokki", np.concatenate([
    tone(1300, 1550, 0.22, nas, 0.0, 6, 0.01, 0.06), gap(0.12),
    tone(1350, 1600, 0.22, nas, 0.0, 6, 0.01, 0.06), gap(0.12),
    tone(1550, 1250, 0.55, nas, 0.02, 7, 0.01, 0.2)]))


# Kalatiira: raspi = sävel kertaa nopeasti sykkivä kohina.
def raspi(f0, f1, dur, rate):
    n = int(dur * SR)
    t = np.arange(n) / SR
    s = tone(f0, f1, dur, (1.0, 0.4), 0.0, 6, 0.005, 0.05)
    am = 0.55 + 0.45 * np.sign(np.sin(2 * np.pi * rate * t))
    return s * am + 0.35 * bandnoise(dur, 2200, 5200) * env(n, 0.005, 0.05)


save("lintu_tiira", np.concatenate([
    raspi(2900, 3300, 0.16, 38), gap(0.07), raspi(2900, 3300, 0.16, 38), gap(0.09),
    raspi(3400, 2600, 0.5, 30)]))

# Telkkä: siipien vihellys, 7 iskua sekunnissa.
n = int(1.6 * SR)
tt = np.arange(n) / SR
wing = bandnoise(1.6, 2400, 4200) * (0.35 + 0.65 * np.abs(np.sin(np.pi * 7.0 * tt)) ** 3) * env(n, 0.3, 0.5)
save("lintu_telkka", wing)

# Kalasääski: lyhyet, terävät, laskevat vihellykset.
parts = []
for k in range(5):
    f = 1950 - k * 90
    parts += [tone(f, f - 250, 0.11, (1.0, 0.2), 0.0, 6, 0.005, 0.05), gap(0.16)]
save("lintu_saaksi", np.concatenate(parts))
