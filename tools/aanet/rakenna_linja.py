"""Puhelinlinjan hälytysääni ("tuut") luurista: assets/sounds/linja_tuut.ogg.

Käyttö: python3 tools/aanet/rakenna_linja.py assets/sounds/linja_tuut.ogg
Suomen hälytysääni on 425 Hz, 1 s ääntä ja 4 s taukoa; tauko tulee pelin koodista. Luurin kapea kaista ja hieman säröä ja
linjan suhinaa, jotta ääni ei ole puhdas testiääni. numpy, scipy, soundfile.
"""
import sys

import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt

SR = 44100
t = np.arange(int(SR * 1.0)) / SR
x = np.sin(2 * np.pi * 425 * t)
x = np.tanh(1.6 * x + 0.12) - np.tanh(0.12)  # hiilimikrofonin ja kuulokkeen särö: heikot 850 ja 1275 Hz
x += 0.012 * np.random.default_rng(425).standard_normal(t.size)
x = sosfilt(butter(2, [300, 3400], "bandpass", fs=SR, output="sos"), x)
reuna = int(SR * 0.012)  # releen reuna: pehmeä, ei naksua
x[:reuna] *= np.linspace(0, 1, reuna)
x[-reuna:] *= np.linspace(1, 0, reuna)
x = np.concatenate([x / np.abs(x).max() * 0.25, np.zeros(int(SR * 0.05))])  # -12 dBFS
sf.write(sys.argv[1], x, SR, format="OGG", subtype="VORBIS")
