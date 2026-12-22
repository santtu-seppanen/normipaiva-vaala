"""Käyttöliittymän pienten äänten ehdokkaat vapaista äänitteistä (kaikki CC0): napit, näppäimet, paperi, pikkutavara.

Käyttö: LAHTEET=kansio/ python3 tools/aanet/rakenna_kayttoliittyma.py KANSIO
Soittimilla tehdyt käyttöliittymän äänet hylättiin (2026-12-22), joten nämä ovat 90-luvun esineitä, eivät sävelmiä.
Äänitteet haetaan OpenGameArtista kansioon LAHTEET, jos ne puuttuvat. 44,1 kHz, 24 bittiä, stereo; numpy, scipy, soundfile,
ffmpeg. Nimet <tilanne>_<tyyli>_<n>.wav. Tasot (suurin hetkellinen LUFS) ovat 3–6 dB matalammat kuin soittimilla: naksun
huippu on paljon korkeampi kuin yhtä äänekkään sävelen, ja kuulokkeilla terävä huippu rasittaa.
"""
import io
import os
import subprocess
import sys
import urllib.request
import zipfile
from concurrent.futures import ThreadPoolExecutor

import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfiltfilt

import humppabandi as H

SR = H.SR
LAHTEET = os.environ.get("LAHTEET", "lahteet/")
OGA = "https://opengameart.org/sites/default/files/"
# avain -> (tiedosto OpenGameArtissa, tekijä, sivu)
PAKETIT = {
    "nauhuri_auki": ("tape_recorder_opening.wav", "Spring Spring", "tape-recorder-opening-and-closing-sound-effects"),
    "nauhuri_kiinni": ("tape_recorder_closing.wav", "Spring Spring", "tape-recorder-opening-and-closing-sound-effects"),
    "nappaimet": ("unicae_games_keyboard_soundpack_1_0.zip", "unicaegames", "keyboard-soundpack-1-typing-and-single-keystrokes"),
    "naksut": ("10_clicks_and_switches.zip", "StarNinjas", "10-clicks-and-switches"),
    "klik": ("Click_Clips.zip", "OwlishMedia", "87-clickety-clips"),
    "sulake": ("Circuit%20Breaker.zip", "CleytonKauffman", "sfx-circuit-breaker"),
    "sata": ("100-CC0-SFX_0.zip", "rubberduck", "100-cc0-sfx"),
    "sata2": ("sfx_100_v2.zip", "rubberduck", "100-cc0-sfx-2"),
    "tavarat": ("80-CC0-RPG-SFX_0.zip", "rubberduck", "80-cc0-rpg-sfx"),
}
PAKETIT.update({f"kone{i}": (f"typewriter{i}.wav", "Cassie-OrbitGames", "typewriter-sounds") for i in range(1, 9)})


def hae(avain):
    polku = os.path.join(LAHTEET, avain + os.path.splitext(PAKETIT[avain][0])[1])
    if not os.path.exists(polku):
        r = urllib.request.Request(OGA + PAKETIT[avain][0], headers={"User-Agent": "audio-research-client/1.0"})
        data = urllib.request.urlopen(r, timeout=90).read()
        with open(polku, "wb") as f:
            f.write(data)
    return polku


def lue(avain, jasen=None):
    """Äänite taulukkona (n, 2). jasen = tiedoston nimen loppu zip-paketissa, / = koko nimi; puretaan vain muistiin."""
    data = open(hae(avain), "rb").read()
    if jasen:
        z = zipfile.ZipFile(io.BytesIO(data))
        nimet = [n for n in z.namelist() if ("/" + n).endswith(jasen) and "__MACOSX" not in n]
        assert len(nimet) == 1, (avain, jasen, nimet)
        data = z.read(nimet[0])
    o = subprocess.run(["ffmpeg", "-v", "error", "-i", "-", "-ar", str(SR), "-ac", "2", "-f", "f32le", "-"], input=data,
                       capture_output=True, check=True).stdout
    return np.frombuffer(o, np.float32).reshape(-1, 2).astype(float)


def pala(x, a=0., b=None, lasku=.03, ylipaasto=70):
    """Leikkaus sekunteina: jyly pois, 1 ms nousu ja lasku loppuun."""
    x = sosfiltfilt(butter(2, ylipaasto / (SR / 2), "high", output="sos"), x, axis=0)
    x = x[int(a * SR):None if b is None else int(b * SR)].copy()
    n, k = int(.001 * SR), min(int(lasku * SR), len(x))
    x[:n] *= np.linspace(0, 1, n)[:, None]
    x[-k:] *= np.cos(np.linspace(0, np.pi / 2, k))[:, None] ** 2
    return x


def iskusta(x, ennen=.004, kesto=.12, lasku=.05):
    """Leikkaus suurimman iskun alusta (ensimmäinen kohta, joka nousee 14 dB:n päähän huipusta)."""
    m = np.abs(x).max(1)
    i = int(np.argmax(m > m.max() * .2)) / SR
    return pala(x, max(0, i - ennen), i + kesto, lasku)


def paalle(*osat):
    """Osat päällekkäin: (ääni, alku s, dB)."""
    y = np.zeros((max(int(t * SR) + len(x) for x, t, _ in osat), 2))
    for x, t, d in osat:
        y[int(t * SR):int(t * SR) + len(x)] += x / np.abs(x).max() * 10 ** (d / 20)
    return y


def nappain(n, kesto=.2):
    return iskusta(lue("nappaimet", f"keypress-{n:03d}.wav"), .004, kesto, .04)


def ehdokkaat():
    auki, kiinni = lue("nauhuri_auki"), lue("nauhuri_kiinni")
    # Valikossa liikkuminen: hiljaisin ja lyhin, neljä muunnelmaa.
    yield "liike_nauhuri", -39, [pala(auki, .285, .355), pala(auki, .36, .405), pala(kiinni, .065, .15), pala(kiinni, .455, .55)]
    yield "liike_nappain", -39, [nappain(n, .06) for n in (3, 7, 14, 28)]
    yield "liike_naksu", -39, [iskusta(lue("naksut", f"click.{n}.ogg"), .003, .07) for n in (4, 7, 8, 3)]
    # Valikon valinta: painavampi.
    yield "valinta_nauhuri", -32, [pala(auki, .003, .2, .1), pala(kiinni, .815, 1.05, .1), pala(auki, .41, .6, .1)]
    yield "valinta_nappain", -32, [nappain(n) for n in (4, 13, 17, 30)]
    yield "valinta_katkaisin", -32, [iskusta(lue("sata2", f"switch_{n}.ogg"), .004, .12) for n in ("01", "02")] \
        + [iskusta(lue("sulake", "switch off.wav"), .004, .14)]
    # Puheen valinta.
    yield "puhe_kirjoituskone", -34, [iskusta(lue(f"kone{n}"), .004, .11) for n in (2, 3, 4, 6)]
    yield "puhe_kyna", -34, [pala(lue("klik", f"/click{n}.wav"), 0, None, .05) for n in (32, 48, 47)]
    yield "puhe_paperi", -34, [iskusta(lue("sata", f"paper_0{n}.ogg"), .02, .16, .09) for n in (1, 3, 4)]
    # Poiminta.
    kangas = sf.read(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/sounds/cloth.ogg"), always_2d=True)
    kangas = H.resample_poly(kangas[0], SR, kangas[1], axis=0) if kangas[1] != SR else kangas[0]
    kangas = np.repeat(kangas[:, :1], 2, 1) if kangas.shape[1] == 1 else kangas
    alku = int(np.argmax(np.abs(kangas).max(1) > .1 * np.abs(kangas).max())) / SR
    yield "poiminta_tasku", -29, [paalle((pala(kangas, alku, alku + .26, .12), 0, 0), (iskusta(lue("tavarat", f"/wood_0{n}.ogg"), .003, .12), t, -7))
                                  for n, t in ((2, .15), (5, .13), (3, .17))]
    yield "poiminta_puu", -29, [pala(lue("tavarat", f"item_wood_0{n}.ogg"), 0, .3, .08) for n in (1, 2, 3)]
    yield "poiminta_tavara", -29, [pala(lue("tavarat", f"item_misc_0{n}.ogg"), 0, .28, .08) for n in (1, 2, 3, 4)]
    # Ruutuviesti.
    yield "viesti_lappu", -31, [pala(lue("sata", f"paper_0{n}.ogg"), .02, .46, .15) for n in (1, 2, 3, 4)]
    lyonti = [iskusta(lue(f"kone{n}"), .004, .11) for n in (2, 3, 4, 6, 5)]
    yield "viesti_kirjoituskone", -31, [paalle(*[(lyonti[k], t, d) for k, t, d in r]) for r in (
        ((0, 0, -2), (1, .115, -4), (2, .215, 0)), ((3, 0, -3), (0, .10, -1), (4, .225, 0)), ((2, 0, -1), (3, .13, -4), (1, .225, -1)))]
    yield "viesti_nauhuri", -31, [pala(auki, .285, .85, .1), pala(kiinni, .395, 1.05, .12)]


if __name__ == "__main__":
    ulos = sys.argv[1]
    os.makedirs(ulos, exist_ok=True)
    os.makedirs(LAHTEET, exist_ok=True)
    with ThreadPoolExecutor(4) as ex:
        list(ex.map(hae, PAKETIT))
    for nimi, taso, aanet in ehdokkaat():
        for i, x in enumerate(aanet, 1):
            y = H.taso(x, taso, -8.)
            sf.write(os.path.join(ulos, f"{nimi}_{i}.wav"), y, SR, subtype="PCM_24")
            print("%-24s %d  %.2f s  %6.1f LUFS  huippu %5.1f dBTP" % (nimi, i, len(y) / SR, H.lufs(y), H.huipputaso(y)))
