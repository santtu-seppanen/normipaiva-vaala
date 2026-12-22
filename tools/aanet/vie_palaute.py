"""Vie hyväksytyt palaute- ja käyttöliittymä-äänet peliin: WAV-tiedostot -> assets/sounds/palaute_*.ogg ja nappi_*.ogg.

Käyttö: python3 tools/aanet/vie_palaute.py KANSIO [--napit]
KANSIO = rakenna_humppa.py:n kohdekansio, valitsimella --napit rakenna_kayttoliittyma.py:n kohdekansio.
Tasot ovat jo tiedostoissa (LUFS), joten tässä ei säädetä mitään. Vaatii: ffmpeg (libvorbis).
Hyväksytty kuuntelusivulla 2026-12-22. Soittimilla tehdyt liike, valinta, puhe, poiminta ja viesti hylättiin; niiden
tilalle hyväksyttiin aidot äänitteet (NAPIT).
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
NAPIT = {"liike": ("nauhuri",), "valinta": ("nappain",), "puhe": ("kirjoituskone",), "poiminta": ("tasku",),
         "viesti": ("kirjoituskone",)}


def vie(wav, alku):
    ogg = os.path.join(KOHDE, alku + os.path.basename(wav)[:-4] + ".ogg")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "7", ogg], check=True)
    return os.path.basename(ogg)


if __name__ == "__main__":
    lahteet = []
    napit = "--napit" in sys.argv
    for kohta, tyylit in (NAPIT if napit else HYVAKSYTYT).items():
        for tyyli in tyylit:
            f = sorted(glob.glob(os.path.join(sys.argv[1], f"{kohta}_{tyyli}_[0-9].wav")))
            assert f, (kohta, tyyli)
            lahteet += f
    with ThreadPoolExecutor(4) as ex:
        print("\n".join(ex.map(lambda f: vie(f, "nappi_" if napit else "palaute_"), lahteet)))
