"""Vie hyväksytyt palauteäänet peliin: rakenna_humppa.py:n WAV-tiedostot -> assets/sounds/palaute_*.ogg.

Käyttö: python3 tools/aanet/vie_palaute.py KANSIO   (KANSIO = rakenna_humppa.py:n kohdekansio)
Tasot ovat jo tiedostoissa (LUFS, ehdokas()-kutsut), joten tässä ei säädetä mitään. Vaatii: ffmpeg (libvorbis).
Hyväksytty kuuntelusivulla 2026-12-22; liike, valinta, puhe, poiminta ja viesti hylättiin, joten niitä ei ole tässä.
"""
import glob
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

KOHDE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/sounds")
HYVAKSYTYT = {k: ("humppa", "ysari", "biisi") for k in
              ("onnistuminen", "voitto", "virhe", "havio", "idea", "tehtava", "legenda", "luku", "paiva", "huono_olo")}
HYVAKSYTYT.update(vaara=("humppa", "ysari", "haitari"), aika=("humppa", "ysari", "ranne"), mittari=("humppa", "ysari", "haitari"))


def vie(wav):
    ogg = os.path.join(KOHDE, "palaute_" + os.path.basename(wav)[:-4] + ".ogg")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "7", ogg], check=True)
    return os.path.basename(ogg)


if __name__ == "__main__":
    lahteet = []
    for kohta, tyylit in HYVAKSYTYT.items():
        for tyyli in tyylit:
            f = sorted(glob.glob(os.path.join(sys.argv[1], f"{kohta}_{tyyli}_[0-9].wav")))
            assert f, (kohta, tyyli)
            lahteet += f
    with ThreadPoolExecutor(4) as ex:
        print("\n".join(ex.map(vie, lahteet)))
