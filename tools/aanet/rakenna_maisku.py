#!/usr/bin/env python3
"""Rasvanapin maistamiskohdan maiskaukset ja poksahdukset (rasva_maisk*, rasva_plop) aidoista äänitteistä (CC0, Freesound).

  python3 tools/aanet/rakenna_maisku.py KANSIO      KANSIO/<numero>.ogg = äänitteen kuunteluversio (…-hq.ogg)
Lähteet: LAHTEET ja assets/sounds/LICENSE.md. Vaatii: ffmpeg, numpy, soundfile.
"""
import os
import sys

import numpy as np
import soundfile as sf

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import aanityokalut as T  # noqa: E402

ULOS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "sounds")
LAHTEET = {
    "419780": "https://freesound.org/people/14GPanskaMuzatko_Matej/sounds/419780/",  # 08 - Lip smacking - tasty food
    "385784": "https://freesound.org/people/tetri5/sounds/385784/",  # mlem
    "249678": "https://freesound.org/people/FngerSounds/sounds/249678/",  # pop (sormi suusta)
    "700010": "https://freesound.org/people/bfbfan21321/sounds/700010/",  # Pop (sormi suupielestä)
    "328855": "https://freesound.org/people/deleted_user_958643/sounds/328855/",  # Cheek_Pops
}
# tiedosto: (enimmäiskesto s, [(äänite, alku s, loppu s, paikka tuloksessa s, voimakkuus)])
AANET = {
    "rasva_maisk_0": (0.40, [("419780", 1.012, 1.240, 0.0, 1.0), ("419780", 3.975, 4.130, 0.215, 0.8)]),  # mäsk-mäsk
    "rasva_maisk_1": (0.40, [("419780", 4.462, 4.745, 0.0, 1.0)]),
    "rasva_maisk_2": (0.40, [("419780", 3.372, 3.700, 0.0, 1.0)]),
    "rasva_maisk_pitka_0": (0.55, [("419780", 3.372, 3.640, 0.0, 0.9), ("419780", 4.462, 4.745, 0.255, 1.0)]),
    "rasva_maisk_pitka_1": (0.55, [("385784", 0.150, 0.660, 0.0, 1.0)]),  # neljä nopeaa maistelua
    "rasva_plop_0": (0.25, [("249678", 1.168, 1.400, 0.0, 1.0)]),
    "rasva_plop_1": (0.25, [("700010", 0.000, 0.205, 0.0, 1.0)]),
    "rasva_plop_2": (0.25, [("328855", 1.432, 1.660, 0.0, 1.0)]),
}

for nimi, (raja, osat) in AANET.items():
    x = np.zeros((int(raja * T.SR), 1))
    n = 0
    for lahde, a, b, paikka, voima in osat:
        y = T.pura(os.path.join(sys.argv[1], lahde + ".ogg"), a, b, 110).mean(1, keepdims=True)
        y = T.hiipu(y, 0.002, 0.05) * voima
        i = int(paikka * T.SR)
        y = y[:len(x) - i]
        x[i:i + len(y)] += y
        n = max(n, i + len(y))
    # Alle 0,3 s:n naksahdus ei yllä -18 LUFSiin ilman säröä (mittausikkuna on 400 ms): kaikki samaan -20:een.
    x, raj = T.sovita(T.hiipu(x[:n], 0.0005, 0.02), -20.0, False, 6.5)
    sf.write(os.path.join(ULOS, nimi + ".ogg"), x[:, 0].astype(np.float32), T.SR, format="OGG", subtype="VORBIS")
    z = sf.read(os.path.join(ULOS, nimi + ".ogg"))[0][:, None]
    print("%-20s %.2f s  M %.1f LUFS  TP %.1f dB  rajoitettu %.1f dB" % (nimi, len(z) / T.SR, *T.taso(z)[1:], raj))
