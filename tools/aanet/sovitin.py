"""Sovitin: komppi, johtoääni, loppuiskut ja leikkaukset pelin biiseistä humppabandi.py:n soittimille.

Tilanteet ja ajo: rakenna_humppa.py
Sävelmät: tunnarin (Normipäivä Vaala) kertosäe, joka on poimittu koneellisesti erotetusta laulusta (a-molli, Am-F-G-C-Dm-Am-E).
"Biisistä"-ehdokkaat leikataan pelin omista kappaleista ja Demucsilla erotetuista raidoista (erota_raidat.py, RAIDAT).
"""
import json
import os
import subprocess
import sys

import numpy as np
import soundfile as sf

import humppabandi as H
from humppabandi import Keikka, SR, db, stereo

JUURI = os.environ.get("PELI", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
RAIDAT = os.environ.get("RAIDAT", "raidat/")
EHDOKKAAT = {}

# ------------------------------------------------------------ soinnut ja koukut
S = dict(Am=((57, 60, 64), 33, 28), F=((57, 60, 65), 29, 36), G=((55, 59, 62), 31, 38), C=((55, 60, 64), 36, 31),
         Dm=((57, 62, 65), 38, 33), E=((56, 59, 64), 28, 35), E7=((56, 62, 64), 28, 35), A=((57, 61, 64), 33, 28))
# (midi, alku kahdeksasosina, pituus kahdeksasosina)
TUNNARI = [(69, 0, 1), (69, 1, 1.6), (72, 5, 1), (72, 6, 1), (71, 7, 1),                     # Am
           (69, 8, 1), (69, 9, 1.6), (69, 11, 1), (69, 12, 1), (69, 13, 1), (69, 14, 1), (67, 15, 1),   # F
           (67, 16, 1), (67, 17, 1), (67, 18, 1), (69, 19, 1), (67, 20, 1), (65, 21, 1), (65, 22, 1), (64, 23, 1),  # G
           (64, 24, 2)]                                                                          # C
LOPPU = [(72, 0, 1), (72, 1, 1), (71, 2, 1), (69, 3, 1.5)]                                    # kertosäkeen viimeiset sävelet


def ehdokas(nimi, tavoite, **k):
    def f(g):
        EHDOKKAAT[nimi] = (g, tavoite, k)
        return g
    return f


def pala(sav, a, b):
    """Koukun kahdeksasosat a..b alkamaan nollasta."""
    return [(m, s - a, p) for m, s, p in sav if a <= s < b]


def johto(K, isku, sav, soitin="urku+haitari", oktaavi=0, pituus=.82, raita="laulu", voima=1.):
    """Johtava ääni; sav-listan ajat kahdeksasosina."""
    for i, (m, s, p) in enumerate(sav):
        d, q, m = p * .5 * K.b * pituus, isku + s / 2, m + 12 * oktaavi
        v = voima * (1.1 if s % 2 == 0 else .95)
        if "urku" in soitin:
            K.soita(raita, q, H.kotiurku(m, d, v), 0, -.18)
        if "haitari" in soitin:
            K.soita(raita, q, H.haitari(m, d, v), 1.5)
        if "saha" in soitin:
            K.soita(raita, q, H.saha(m, d, v, 7500, 2200, .25), 6)
            K.soita(raita, q, H.saha(m + 12, d, v, 7500, 2200, .25), 1)
        if "piano" in soitin:
            for o in (0, 12):
                K.soita(raita, q, H.talopiano(m + o, d, v), 0, .1)
        if "rave" in soitin:
            K.soita(raita, q, H.rave(m, d, v), 2)


def humppa(K, isku, soinnut, iskuja=4, rummut=True, pah="haitari+urku", voima=1., tupla=False):
    """Hump-pa: basso ja bassorumpu iskulla, sointu ja virveli takapotkulla; basso vuorottelee perussävelen ja kvintin välillä."""
    n = 0
    for nimi in soinnut:
        s, b1, b2 = S[nimi]
        for i in range(iskuja):
            q = isku + n
            K.soita("basso", q, H.basso((b1, b2)[i % 2], .36 * K.b, voima))
            for k, m in enumerate(s):
                if "haitari" in pah:
                    K.soita("pah", q + .5, H.haitari(m, .2 * K.b, voima, hyokkays=.006), 0, .25)
                if "urku" in pah:
                    K.soita("pah", q + .5, H.kotiurku(m + 12, .17 * K.b, voima, 0.), -3, -.35)
                if "2" in pah:  # toinen urkuri täyttää takapotkun välit
                    K.soita("pah2", q + .5, H.sahkourku(m + 12, .13 * K.b, voima, 17), 0, -.7)
                    K.soita("pah2", q + .75, H.sahkourku(m + 12, .1 * K.b, voima * .7, 17), 0, -.7)
            if rummut:
                K.soita("bassorumpu", q, H.rumpu("bassorumpu", voima, n), 0)
                K.soita("virveli", q + .5, H.rumpu("virveli" if i % 2 else "virveli_pehmea", voima, n), 0, .08)
                K.soita("hihat", q, H.rumpu("hihat", .7, n), 0, .3)
                K.soita("hihat", q + .5, H.rumpu("hihat", 1., n + 1), 0, .3)
                if tupla and i % 2:
                    K.soita("virveli", q + .75, H.rumpu("virveli_pehmea", .5, n), 0, .08)
            n += 1
    return isku + n


def loppuisku(K, isku, sointu="Am", kesto=.5, pelti=True, huuto=None, voima=1.):
    """Koko bändi yhtä aikaa: tanssikappaleen loppupamaus."""
    s, b, _ = S[sointu]
    for m in s:
        K.soita("pah", isku, H.haitari(m + 12, kesto, voima), 3, .15)
        K.soita("pah", isku, H.kotiurku(m + 12, kesto, voima), 1, -.3)
    K.soita("basso", isku, H.basso(b, kesto, voima))
    K.soita("bassorumpu", isku, H.rumpu("bassorumpu", 1.2))
    K.soita("virveli", isku, H.rumpu("virveli", 1.2))
    if pelti:
        K.soita("pelti", isku, H.rumpu("pelti", 1., 0, max(.5, kesto * 1.6)))
    if huuto:
        K.soita("huuto", isku, huuda(huuto))


def porraus(K, isku, iskuja=1, jako=4, alku=.35, loppu=1.):
    """Virvelin tärinä kohti seuraavaa iskua."""
    n = int(iskuja * jako)
    for i in range(n):
        K.soita("virveli", isku + i / jako, H.rumpu("virveli_pehmea", alku + (loppu - alku) * i / max(1, n - 1), i), 0, .08)


def disko(K, isku, soinnut, iskuja=4, riffi="saha", hihat=True, taputus=True):
    """Eurodance: potku joka iskulla, urkubasso ja sointu takapotkulla, taputus kakkosella ja nelosella."""
    n = 0
    for nimi in soinnut:
        s, b, _ = S[nimi]
        for i in range(iskuja):
            q = isku + n
            K.soita("potku", q, H.potku(1., .26), inhimillinen=0)
            for k, o in ((.5, 12), (.75, 12)):
                K.soita("basso", q + k, H.urkubasso(b + o, .2 * K.b), inhimillinen=0)
            if riffi:
                for m in s:
                    f = H.saha if riffi == "saha" else H.talopiano
                    K.soita("pah", q + .5, f(m, .3 * K.b), 0, inhimillinen=0)
            if hihat:
                K.soita("konehihat", q + .5, H.konehihat(1., True, n), 0, .1, inhimillinen=0)
                for k in (0, .25, .75):
                    K.soita("konehihat", q + k, H.konehihat(.45, False, n), 0, -.15, inhimillinen=0)
            if taputus and i % 2:
                K.soita("taputus", q, H.konetaputus(1., n), inhimillinen=0)
            n += 1
    return isku + n


# ------------------------------------------------------------ pelin omat biisit
BIISIT = dict(vaala="normipaiva.mp3", pihalla="tanssit/pihalla_tavataan.mp3", rasva="tanssit/rasvanappi.mp3",
              ysari="kuulokkeet/00_Normipaiva_90s.mp3", alku="normipaiva_alkuperainen.mp3")
_muisti = {}


def biisi(nimi, a, b, raidat=None, nousu=.004, lasku=.03):
    """Pätkä pelin biisistä (s). raidat = esim. ('vocals',) ottaa vain erotetut raidat."""
    if (nimi, raidat) not in _muisti:
        if raidat:
            _muisti[nimi, raidat] = sum(sf.read(os.path.join(RAIDAT, f"{nimi}_{r}.wav"))[0] for r in raidat)
        else:
            d = subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(JUURI, "assets/music", BIISIT[nimi]), "-ac", "2", "-ar", str(SR), "-f", "f32le", "-"],
                               capture_output=True, check=True).stdout
            _muisti[nimi, raidat] = np.frombuffer(d, np.float32).reshape(-1, 2).astype(float)
    y = _muisti[nimi, raidat][int(a * SR):int(b * SR)].copy()
    n, l = int(nousu * SR), int(lasku * SR)
    y[:n] *= np.linspace(0, 1, n)[:, None]
    y[-l:] *= (.5 + .5 * np.cos(np.linspace(0, np.pi, l)))[:, None]
    return y


def huuda(mika, porukka=4):
    """Bändin yhteishuuto pelin biisistä: sama huuto monella hieman eri äänellä."""
    x = biisi(*{"HEI": ("pihalla", 51.855, 52.45), "HEP": ("rasva", 41.70, 41.93)}[mika], ("vocals",), .003, .05)
    r, out = np.random.default_rng(7), np.zeros((len(x) + int(.09 * SR), 2))
    for i in range(porukka):
        st = (0, -2.6, 1.7, -4.4, 3.1)[i]
        p = np.arange(int(len(x) / 2 ** (st / 12)) - 2) * 2 ** (st / 12)
        y = np.stack([np.interp(p, np.arange(len(x)), x[:, c]) for c in (0, 1)], 1)
        a = 0 if i == 0 else int(r.uniform(.004, .03) * SR)
        y = stereo(y.mean(1), (0, -.6, .6, -.3, .3)[i]) * (1 if i == 0 else .6)
        e = min(len(out), a + len(y))
        out[a:e] += y[:e - a]
    return out


def pysahtyva(x, alku, kesto, loppu=.0):
    """Levysoitin tai kasetti pysähtyy: nopeus putoaa hetkestä alku (s) kesto-ajassa."""
    n = int((alku + kesto) * SR)
    t = np.arange(n) / SR
    v = np.where(t < alku, 1, loppu + (1 - loppu) * np.clip(1 - (t - alku) / kesto, 0, 1) ** 1.4)
    p = np.clip(np.cumsum(v), 0, len(x) - 2)
    return np.stack([np.interp(p, np.arange(len(x)), x[:, c]) for c in (0, 1)], 1) * np.clip(v * 4, 0, 1)[:, None]


def hanta(x, sali=.15):
    """Pieni tanssisalin jälkikaiku leikatun pätkän perään, ettei loppu napsahda."""
    y = np.concatenate([x, np.zeros((int(.35 * SR), 2))])
    from scipy.signal import fftconvolve
    return y + sali * fftconvolve(y, H._sali(), axes=0)[:len(y)]


def main():
    kohde, mitka = sys.argv[1], sys.argv[2:]
    os.makedirs(kohde, exist_ok=True)
    for nimi, (f, tavoite, _) in EHDOKKAAT.items():
        if mitka and not any(nimi.startswith(m) for m in mitka):
            continue
        for i, y in enumerate(f()):
            y = H.taso(y, tavoite)
            sf.write(os.path.join(kohde, f"{nimi}_{i + 1}.wav"), y, SR, subtype="PCM_24")
            print(json.dumps(dict(nimi=f"{nimi}_{i + 1}", kesto=round(len(y) / SR, 2), lufs=round(H.lufs(y), 1), huippu=round(H.huipputaso(y), 1), tavoite=tavoite)), flush=True)

