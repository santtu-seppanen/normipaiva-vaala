#!/usr/bin/env python3
"""Pelin palauteäänet (eivät kuulu ympäristöstä): tulokset, tarina, varoitukset ja käyttöliittymä.

    python3 tools/aanet/rakenna_palaute.py KANSIO [kohta ...]

Kirjoittaa KANSIO/<kohta>_<ehdokas>_<muunnelma>.wav (48 kHz, 24 bittiä, stereo). Tarvitsee numpyn ja scipyn.
Soittimet ovat soittimet.py:ssä (laskettu, ei ulkoisia äänitteitä); paperi leikataan pelin
omasta sivunkäännöstä (ffmpeg). Sävellaji a-molli, tempo 147,5 ja sointukulku
Am-G-C-Dm-Am-E-Am on pelin tunnarista; sävelmät ovat omia (laulumelodiaa ei ole nuotinnettu tunnarista).
"""
import math
import os
import subprocess
import sys
import wave
from concurrent.futures import ProcessPoolExecutor

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from soittimet import (SR, Raita, basso, db, haitari, huone, huuliharppu, kaista, kantele, myotasointi,  # noqa: E402
                       puu, reunat, rumpu, sav, sointu)

ISKU = 60 / 147.5  # tunnarin tempo
K8 = ISKU / 2
SOINNUT = {"Am": ("A2", ["A3", "C4", "E4"]), "G": ("G2", ["G3", "H3", "D4"]), "C": ("C3", ["G3", "C4", "E4"]),
           "Dm": ("D3", ["A3", "D4", "F4"]), "E": ("E2", ["G#3", "H3", "E4"]), "F": ("F2", ["A3", "C4", "F4"])}
AANET = {}


def kohta(nimi, taso, *ehdokkaat):
    """taso = tavoite (hetkellisen äänekkyyden huippu, LUFS). ehdokkaat = [(muunnelmafunktio, määrä)]."""
    AANET[nimi] = (taso, ehdokkaat)


# --- soittotavat

def k_sarja(savelet, vali, voima=0.8, kesto=2.4, loppu=None, siemen=0, vaim=None, t0=0.0, r=None):
    """Kanteleen sävelsarja; loppu = viimeisen sävelen kanssa soiva sointu."""
    r = r or Raita()
    for i, m in enumerate(savelet):
        viim = i == len(savelet) - 1
        r.lisaa(t0 + i * vali + 0.004 * math.sin(i * 7 + siemen),
                kantele(m, kesto, voima * (1.0 if viim else 0.86 + 0.06 * (i % 2)), None if viim else vaim,
                        pan=(sav(m) - 69) / 40, siemen=siemen + i))
    for j, m in enumerate(loppu or []):
        r.lisaa(t0 + (len(savelet) - 1) * vali + 0.014 * (j + 1), kantele(m, kesto, voima * 0.55, siemen=siemen + 30 + j))
    return r


def k_helistys(savelet, t0, r, vali=0.022, voima=0.6, kesto=3.0, siemen=0, taso=0.0):
    """Sointu helistettynä kielestä toiseen."""
    for i, m in enumerate(savelet):
        r.lisaa(t0 + vali * i, kantele(m, kesto, voima * (0.8 + 0.2 * i / len(savelet)), pan=(sav(m) - 66) / 36,
                                       siemen=siemen + i), taso)
    return r


def h_melodia(nuotit, r, t0=0.0, voima=0.85, kuoret="mm", siemen=0, irti=0.82, **kw):
    """nuotit = [(sävel tai lista, kesto K8-yksikköinä)], None = tauko."""
    t = t0
    for i, (m, k) in enumerate(nuotit):
        if m is not None:
            for j, q in enumerate(m if isinstance(m, (list, tuple)) else [m]):
                r.lisaa(t, haitari(q, k * K8 * irti, voima * (1 if j == 0 else 0.7), kuoret, siemen=siemen + i * 3 + j, **kw))
        t += k * K8
    return t


def h_komppi(soinnut, r, t0=0.0, voima=0.7, siemen=0):
    """Humppa: basso iskulla, sointu jälki-iskulla. Yksi sointu = puoli tahtia (2 kahdeksasosaa)."""
    for i, s in enumerate(soinnut):
        b, akordi = SOINNUT[s]
        kvintti = i % 2 == 1 and i > 0 and soinnut[i - 1] == s
        r.lisaa(t0 + i * ISKU, basso(sav(b) + (7 if kvintti else 0), K8 * 0.75, voima, siemen + i), -3)
        r.lisaa(t0 + i * ISKU + K8, sointu(akordi, K8 * 0.5, voima * 0.8, siemen + i), -6)


def s_melodia(nuotit, r, t0=0.0, voima=0.85, siemen=0, irti=0.9, **kw):
    """Huuliharppu, nuotit kuten h_melodia."""
    t = t0
    for i, (m, k) in enumerate(nuotit):
        if m is not None:
            for j, q in enumerate(m if isinstance(m, (list, tuple)) else [m]):
                kwi = dict(kw)
                if i:
                    kwi["taivutus"] = kw.get("taivutus", -45) * 0.4
                r.lisaa(t, huuliharppu(q, k * K8 * irti, voima * (1 if j == 0 else 0.62), siemen=siemen + i * 3 + j, **kwi))
        t += k * K8
    return t


def paperi(nro, a, b):
    """Pala pelin sivunkäännöstä assets/sounds/paperi_<nro>.ogg (Red Library Foley Props 2, CC0), sekunnit a-b."""
    f = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/sounds/paperi_%d.ogg" % nro)
    raaka = subprocess.run(["ffmpeg", "-v", "error", "-i", f, "-ac", "2", "-ar", str(SR), "-f", "f32le", "-"],
                           capture_output=True, check=True).stdout
    x = np.frombuffer(raaka, np.float32).reshape(-1, 2).astype(float)[int(a * SR):int(b * SR)]
    return reunat(x / np.abs(x).max() * 0.6, 0.004, min(0.05, (b - a) * 0.4))


def pirtti(r, taso=-17, t60=0.5):
    return huone(r.x, t60, taso)


def kielet(r, taso=-17, t60=0.6, myota=-17):
    return huone(myotasointi(r.x, myota), t60, taso)


# --- 1. Tulokset

def onn_kantele(v):
    s = (["G4", "C5", "E5", "G5"], ["C5", "D5", "E5", "C6"], ["E5", "D5", "G5", "C6"], ["A4", "C5", "G5", "E5"])[v]
    return kielet(k_sarja(s, 0.095, 0.82, 1.9, ["C4", "G4"], v * 7))


def onn_haitari(v):
    r = Raita()
    s = ([("G4", 1), ("C5", 1), (["E5", "G5", "C5"], 2)], [("E5", 1), ("D5", 1), (["C5", "E5", "G5"], 2)],
         [("G5", 1), ("E5", 1), (["G5", "C5", "E5"], 2)], [("C5", 1), ("H4", 1), (["C5", "G5", "E5"], 2)])[v]
    h_melodia(s, r, 0, 0.8, siemen=v * 9, irti=0.62)
    r.lisaa(2 * K8, basso("C3", 0.17, 0.75, v), -2)
    return pirtti(r)


def onn_huuli(v):
    r = Raita()
    s = ([(["C5", "E4"], 1), (["E5", "G4"], 3)], [(["D5", "G4"], 1), (["E5", "C5"], 3)],
         [(["G4", "E4"], 1), (["C5", "E4"], 1), (["E5", "G4"], 3)], [(["E5", "C5"], 1), (["G5", "E5"], 3)])[v]
    s_melodia(s, r, 0, 0.8, siemen=v * 9, irti=0.8, vibrato=0.5)
    return pirtti(r)


kohta("onnistuminen", -20, (onn_kantele, 4), (onn_haitari, 4), (onn_huuli, 4))

VOITTO = (
    ([("A4", 1), ("C5", 1), ("E5", 1), ("C5", 1), ("D5", 1), ("H4", 1), ("G4", 1), ("H4", 1), ("C5", 1), ("E5", 1),
      ("G5", 1), ("E5", 1), (["C6", "G5", "E5"], 4)], ["Am", "Am", "G", "G", "C", "C"]),
    ([("E5", 1.5), ("E5", .5), ("G5", 1), ("E5", 1), ("D5", 1.5), ("D5", .5), ("G5", 1), ("D5", 1), ("C5", 1), ("D5", 1),
      ("E5", 1), ("G5", 1), (["C6", "E5", "G5"], 4)], ["C", "C", "G", "G", "C", "G"]),
    ([("A5", 1), ("F5", 1), ("C5", 1), ("F5", 1), ("G5", 1), ("D5", 1), ("H4", 1), ("D5", 1), ("C5", .5), ("D5", .5),
      ("E5", .5), ("F5", .5), ("G5", 1), ("H5", 1), (["C6", "G5", "E5"], 4)], ["F", "F", "G", "G", "C", "G"]))


def voi_haitari(v):
    r = Raita()
    mel, s = VOITTO[v]
    h_melodia(mel, r, 0, 0.9, "mmh", siemen=v * 13, irti=0.78)
    h_komppi(s, r, 0, 0.75, v)
    t = 12 * K8
    r.lisaa(t, basso("C3", 0.5, 0.85, v), -2)
    r.lisaa(t, sointu(["C4", "E4", "G4"], 0.55, 0.6, v), -5)
    r.lisaa(t + 2.6 * K8, basso("C3", 0.12, 0.9, v + 1), -2)
    return pirtti(r, -16, 0.6)


def voi_kantele(v):
    r = Raita()
    kulku = (["Am", "G", "C"], ["C", "G", "C"], ["F", "G", "C"])[v]
    aseet = {"Am": ["A3", "E4", "A4", "C5"], "G": ["G3", "D4", "G4", "H4"], "C": ["C4", "G4", "C5", "E5"],
             "F": ["F3", "C4", "F4", "A4"]}
    mel = (["E5", "A5", "D5", "G5", "E5", "G5"], ["G5", "E5", "D5", "G5", "E5", "C6"], ["A5", "C6", "H5", "D6", "G5", "E6"])[v]
    for i, s in enumerate(kulku):
        t = i * 3 * K8
        k_helistys(aseet[s], t, r, 0.02, 0.62, 2.6, v * 9 + i)
        r.lisaa(t + 0.05, kantele(mel[2 * i], 2.4, 0.95, pan=0.25, siemen=i))
        r.lisaa(t + 1.5 * K8 + 0.05, kantele(mel[2 * i + 1], 2.4, 0.9, pan=0.3, siemen=i + 5))
    t = 9 * K8
    liuku = ["C4", "D4", "E4", "G4", "A4", "C5", "D5", "E5", "G5", "A5", "C6", "E6"]
    for i, m in enumerate(liuku):
        r.lisaa(t + 0.028 * i, kantele(m, 3.2, 0.5 + 0.035 * i, pan=-0.5 + i / 11, siemen=i + 40))
    k_helistys(["C4", "G4", "C5", "E5", "G5", "C6"], t + 0.48, r, 0.012, 0.8, 3.4, 60 + v)
    return kielet(r, -15, 0.9)


def voi_yhtye(v):
    r = Raita()
    mel, s = VOITTO[(v + 1) % 3]
    s_melodia([(m if not isinstance(m, list) else m[:2], k) for m, k in mel], r, 0, 0.85, v * 7, 0.86, vibrato=0.7, pan=0.1)
    h_komppi(s, r, 0, 0.7, v)
    r.lisaa(12 * K8, basso("C3", 0.6, 0.85, v), -2)
    r.lisaa(12 * K8, sointu(["C4", "E4", "G4"], 0.7, 0.6, v), -5)
    k_helistys(["C4", "E4", "G4", "C5", "E5", "G5"], 12 * K8, r, 0.02, 0.6, 2.8, v, 5)
    return pirtti(r, -16, 0.6)


kohta("voitto", -17, (voi_haitari, 3), (voi_kantele, 3), (voi_yhtye, 3))


def vir_kantele(v):
    s = (["C5", "H4"], ["E4", "D#4"], ["A4", "G#4"], ["F4", "E4"])[v]
    r = Raita()
    for i, m in enumerate(s):
        r.lisaa(i * 0.13, kantele(m, 0.9, 0.85, 0.05 if i == 0 else 0.16, 0.11, siemen=v * 3 + i))
        r.lisaa(i * 0.13, puu(330 - 40 * i, 0.22, siemen=v, kirkas=0.3))
    return pirtti(r, -20, 0.35)


def vir_haitari(v):
    a, b = ((["E4", "F4"], "D4"), (["A4", "H4"], "D#4"), (["C4", "C#4"], "A3"), (["G4", "G#4"], "E4"))[v]
    r = Raita()
    for j, m in enumerate(a):
        r.lisaa(0, haitari(m, 0.07, 0.75, "ml", siemen=v + j))
    r.lisaa(0.13, haitari(b, 0.16, 0.85, "ml", siemen=v + 5, sentit=lambda t: -90 * np.clip(t / 0.2, 0, 1) ** 2))
    return pirtti(r, -20, 0.35)


def vir_huuli(v):
    m = ("D5", "A4", "C5", "G4")[v]
    r = Raita()
    r.lisaa(0, huuliharppu(m, 0.26, 0.8, 0, -25, loppu=-(150, 180, 130, 200)[v], siemen=v))
    r.lisaa(0, huuliharppu(sav(m) - 3, 0.24, 0.45, 0, -25, loppu=-150, siemen=v + 9))
    return pirtti(r, -20, 0.35)


kohta("virhe", -23, (vir_kantele, 4), (vir_haitari, 4), (vir_huuli, 4))

HAVIO = (
    [("A4", 2), ("G4", 2), ("F4", 2), ("E4", 6)],
    [("E5", 1), ("D5", 1), ("C5", 2), ("H4", 2), ("A4", 6)],
    [("C5", 1.5), ("H4", 1.5), ("A#4", 1.5), ("A4", 7)])
HAV_S = (["Am", "G", "F", "E"], ["Dm", "Dm", "E", "Am"], ["Am", "E", "F", "Am"])


def hav_haitari(v):
    r = Raita()
    t = 0.0
    for i, (m, k) in enumerate(HAVIO[v]):
        viim = i == len(HAVIO[v]) - 1
        d = k * K8 * 1.15
        ps = pa = None
        if viim:  # palje tyhjenee: vire ja voima valuvat alas
            ps = lambda q, d=d: -170 * np.clip((q - 0.35) / (d - 0.35), 0, 1.1) ** 2 - 5 * np.sin(2 * np.pi * 4.2 * q)
            pa = lambda q, d=d: 1 - 0.72 * np.clip((q - 0.3) / (d - 0.3), 0, 1) ** 1.3
        for j, q in enumerate((m, sav(m) - (3 if v != 1 else 4))):
            r.lisaa(t, haitari(q, d * 0.9, 0.85 if j == 0 else 0.55, "ml", siemen=v * 5 + i + j, sentit=ps, paine=pa))
        if i < 4:
            b, ak = SOINNUT[HAV_S[v][min(i, 3)] if not viim else HAV_S[v][-1]]
            r.lisaa(t, basso(b, d * (0.5 if not viim else 0.75), 0.7, i), -2)
        t += d
    n = int(0.6 * SR)
    q = np.arange(n) / SR
    huokaus = kaista(np.random.default_rng(v).standard_normal((n, 2)), 500, 3200) * (np.sin(np.pi * q / 0.6) ** 2)[:, None]
    r.lisaa(t - 0.45, huokaus * db(-40))
    return pirtti(r, -15, 0.7)


def hav_kantele(v):
    r = Raita()
    s = (["E5", "C5", "A4", "G4", "F4", "E4"], ["A4", "G4", "E4", "D4", "C4", "A3"], ["C5", "H4", "G#4", "F4", "E4", "E4"])[v]
    t = 0.0
    for i, m in enumerate(s):
        r.lisaa(t, kantele(m, 3.2, 0.82 - 0.05 * i, pan=0.3 - 0.12 * i, siemen=v * 7 + i))
        t += 0.23 + 0.045 * i
    k_helistys(["A2", "E3", "A3", "C4", "E4"], t + 0.12, r, 0.055, 0.62, 4.0, v)
    return kielet(r, -14, 1.0)


def hav_huuli(v):
    r = Raita()
    t = s_melodia(HAVIO[v][:-1], r, 0, 0.8, v * 5, 0.95, vibrato=0.4)
    m = HAVIO[v][-1][0]
    r.lisaa(t, huuliharppu(m, 1.7, 0.85, 1.0, -70, loppu=-110, siemen=v))
    r.lisaa(t, huuliharppu(sav(m) - 5, 1.6, 0.4, 1.0, -40, loppu=-110, siemen=v + 40))
    return pirtti(r, -14, 0.9)


kohta("havio", -19, (hav_haitari, 3), (hav_kantele, 3), (hav_huuli, 3))


# --- 2. Tarina

def ide_kantele(v):
    s = (["A4", "E5", "H5"], ["D5", "A5", "E6"], ["G4", "D5", "A5"])[v]
    r = k_sarja(s, 0.12, 0.62, 2.6, None, v * 5)
    r.lisaa(0.36, kantele(sav(s[-1]) + 12, 1.6, 0.25, paikka=0.5, siemen=v + 9))
    return kielet(r, -13, 1.1)


def ide_huuli(v):
    a, b = ((["D5", "H4"], ["E5", "C5"]), (["H4", "G4"], ["D5", "H4"]), (["E5", "C5"], ["G5", "E5"]))[v]
    r = Raita()
    s_melodia([(a, 1), (b, 3)], r, 0, 0.6, v * 5, 0.9, vibrato=0.8, taivutus=-25)
    return pirtti(r, -13, 0.9)


def ide_paperi(v):
    """Päiväkirjan lehti kääntyy ja kieli soi."""
    nro, a, b = ((2, 0.09, 0.34), (0, 0.02, 0.44), (3, 0.10, 0.30))[v]
    r = Raita().lisaa(0, paperi(nro, a, b), -9)
    k_sarja((["E5", "A5"], ["C5", "G5"], ["D5", "A5"])[v], 0.13, 0.62, 2.2, None, v, t0=(b - a) * 0.72, r=r)
    return kielet(r, -15, 0.7)


kohta("idea", -23, (ide_kantele, 3), (ide_huuli, 3), (ide_paperi, 3))


def teh_kahdet(v):
    r = Raita()
    s = ([("G4", 1), ("A4", 1), ("H4", 1), ("D5", 1), (["C5", "E5", "G4"], 6)],
         [("E5", 1), ("D5", 1), ("C5", 1), ("D5", 1), (["E5", "G5", "C5"], 6)])[v]
    h_melodia(s, r, 0, 0.7, siemen=v * 5, irti=0.86)
    for i, c in enumerate(("F", "G")):
        k_helistys([SOINNUT[c][0]] + SOINNUT[c][1], i * ISKU, r, 0.02, 0.5, 2.0, i, 5)
    k_helistys(["C3", "G3", "C4", "E4", "G4", "C5", "E5", "G5"], 2 * ISKU, r, 0.03, 0.72, 3.2, 9, 4)
    return pirtti(r, -15, 0.7)


def teh_haitari(v):
    r = Raita()
    s = ([("C5", .5), ("D5", .5), ("E5", 1), ("G5", 1), ("H4", 1), ("D5", 1), (["C5", "E5", "G5"], 1), (None, 1), (["C6", "G5", "E5"], 1.2)],
         [("A5", 1), ("G5", 1), ("F5", 1), ("D5", 1), ("H4", 1), (["C5", "E5"], 1), (None, 1), (["C6", "G5", "E5"], 1.2)])[v]
    h_melodia(s, r, 0, 0.85, siemen=v * 5, irti=0.7)
    h_komppi(["C", "G"] if v == 0 else ["F", "G"], r, 0, 0.75, v)
    r.lisaa(2 * ISKU + (0 if v == 0 else K8), basso("C3", 0.12, 0.8, 1), -2)
    r.lisaa((6 if v == 0 else 7) * K8, basso("C3", 0.2, 0.9, 2), -2)
    return pirtti(r, -16, 0.55)


def teh_huuli(v):
    r = Raita()
    s = ([(["C5", "E4"], 1), (["D5", "G4"], 1), (["E5", "G4"], 2), (["D5", "H4"], 2), (["E5", "C5"], 6)],
         [(["G5", "E5"], 2), (["F5", "D5"], 1), (["D5", "H4"], 1), (["E5", "C5"], 6)])[v]
    s_melodia(s, r, 0, 0.75, v * 5, 0.92, vibrato=0.8)
    for i, c in enumerate((("C", 0), ("G", 4), ("C", 6)) if v == 0 else (("C", 0), ("G", 2), ("C", 4))):
        k_helistys([SOINNUT[c[0]][0]] + SOINNUT[c[0]][1], c[1] * K8, r, 0.03, 0.5, 3.0, i, 5)
    return pirtti(r, -15, 0.7)


kohta("tehtava", -19, (teh_kahdet, 2), (teh_haitari, 2), (teh_huuli, 2))

RUNO = (["A4", "A4", "H4", "C5", "H4", "A4", "G4", "E4"], ["E4", "G4", "A4", "A4", "C5", "H4", "A4", "A4"])  # oma, 5/4 runosävelmän tapaan


def leg_runo(v):
    r = Raita()
    t = 0.25
    r.lisaa(0, kantele("A2", 5, 0.7, siemen=1)).lisaa(0.03, kantele("E3", 5, 0.5, siemen=2))
    for i, m in enumerate(RUNO[v]):
        r.lisaa(t, kantele(m, 3.4, 0.78 - 0.02 * i, pan=0.2, siemen=v * 9 + i))
        if i == 3:
            r.lisaa(t, kantele("A2", 5, 0.55, siemen=3)).lisaa(t + 0.03, kantele("E3", 4, 0.45, siemen=4))
        t += 0.30 * (2 if i >= 6 or i == 3 else 1)
    k_helistys(["A2", "E3", "A3", "E4", "A4"], t, r, 0.07, 0.6, 5.0, 20)
    return kielet(r, -10, 2.4, -13)


def leg_usva(v):
    r = Raita()
    d = 4.2
    nousu = lambda q: np.clip(q / 1.8, 0, 1) ** 1.5 * np.clip((d - q) / 1.5, 0, 1) * 0.9 + 0.02
    for j, m in enumerate((["A2", "E3", "A3", "H3"], ["D3", "A3", "D4", "E4"])[v]):
        r.lisaa(0, haitari(m, d, 0.5, "mm", 4.0, pan=-0.5 + j / 3, paine=nousu, siemen=j + v * 5, naksu=0, paasto=0.3), -4)
    for i, m in enumerate((["E5", "H5", "A5", "E6"], ["A5", "E5", "H5", "A5"])[v]):
        r.lisaa(0.9 + 0.62 * i, kantele(m, 3.2, 0.55, paikka=0.5, pan=(-1) ** i * 0.5, siemen=i + v * 7), 5)
    return huone(myotasointi(r.x, -14), 2.6, -9, 2.2)


def leg_jarvi(v):
    """Huuliharppu järven takaa: kuiva ääni kaukana ja kaksi vastarannan kaikua."""
    r = Raita()
    s_melodia(([("A4", 2), ("C5", 1), ("H4", 1), ("A4", 2), ("E4", 5)], [("E5", 2), ("D5", 1), ("C5", 1), ("H4", 2), ("A4", 5)])[v],
              r, 0, 0.7, v * 5, 0.95, vibrato=1.0, taivutus=-70)
    x = kaista(r.valmis(), 220, 5200)
    k = Raita().lisaa(0, x)
    for viive, taso, hi, p in ((0.62, -9, 2600, (1.0, 0.45)), (1.27, -16, 1700, (0.4, 1.0))):
        k.lisaa(viive, kaista(x, 260, hi) * np.array(p), taso)
    k.lisaa(0, kantele("A2", 5, 0.4, siemen=1)).lisaa(0.05, kantele("E3", 5, 0.32, siemen=2))
    return huone(k.x, 2.4, -10, 2.5)


kohta("legenda", -22, (leg_runo, 2), (leg_usva, 2), (leg_jarvi, 2))

LUKU = [("Am", ["E5", "C5"]), ("G", ["D5", "H4"]), ("C", ["E5", "G5"]), ("E", ["G#5", "H4"]), ("Am", ["A5"])]


def luk_haitari(v):
    r = Raita()
    for i, (s, mel) in enumerate(LUKU):
        t = i * 4 * K8
        for j, m in enumerate(mel):
            p = 2 * K8 * (1 if len(mel) > 1 else 4)
            r.lisaa(t + j * 2 * K8, haitari(m, p * 0.93, 0.85, "mm", siemen=i * 3 + j,
                                            paine=(lambda q: 1 - 0.6 * np.clip((q - 0.5) / 1.1, 0, 1)) if i == 4 else None))
            r.lisaa(t + j * 2 * K8, haitari(sav(m) - (9 if s in ("C", "E") else 8 if s == "Am" else 9), p * 0.9, 0.4, "m", siemen=i + 40 + j), -3)
        b, ak = SOINNUT[s]
        r.lisaa(t, basso(b, 0.28 if i < 4 else 1.3, 0.8, i), -2)
        for q in ((2, 3) if i < 4 else ()):
            r.lisaa(t + q * K8, sointu(ak, 0.1, 0.6, i + q), -5)
        if i == 4:
            r.lisaa(t, sointu(["A3", "C4", "E4"], 1.3, 0.5, 3), -6)
    return pirtti(r, -14, 0.8)


def luk_kantele(v):
    r = Raita()
    for i, (s, mel) in enumerate(LUKU):
        t = i * 4 * K8
        b, ak = SOINNUT[s]
        kuvio = [b] + ak + [sav(q) + 12 for q in ak[:2]]
        for j, m in enumerate(kuvio if i < 4 else [b, "E3", "A3", "C4", "E4", "A4", "C5", "E5"]):
            r.lisaa(t + j * K8 * (0.66 if i < 4 else 0.22), kantele(m, 3.6, 0.5, pan=-0.3 + 0.12 * j, siemen=i * 9 + j))
        for j, m in enumerate(mel):
            r.lisaa(t + j * 2 * K8 + 0.01, kantele(m, 3.4, 0.95, pan=0.25, siemen=i * 5 + j + 60))
    return kielet(r, -13, 1.1)


def luk_yhtye(v):
    r = Raita()
    for i, (s, mel) in enumerate(LUKU):
        t = i * 4 * K8
        b, ak = SOINNUT[s]
        k_helistys([b] + ak, t, r, 0.03, 0.62, 3.2, i, 5)
        if i < 4:
            k_helistys(ak, t + 2 * K8, r, 0.02, 0.42, 2.4, i + 20, 5)
        for j, m in enumerate(mel):
            p = 2 * K8 * (1 if len(mel) > 1 else 4)
            r.lisaa(t + j * 2 * K8, huuliharppu(m, p * 0.94, 0.8, 0.8, -40 if j == 0 else -15, siemen=i * 3 + j))
        r.lisaa(t, haitari(ak[0], 4 * K8 * 0.96, 0.35, "mm", siemen=i, naksu=0.3, pan=-0.3), -4)
        r.lisaa(t, haitari(ak[2], 4 * K8 * 0.96, 0.35, "mm", siemen=i + 9, naksu=0, pan=-0.1), -4)
    return pirtti(r, -14, 0.8)


kohta("luku", -18, (luk_haitari, 1), (luk_kantele, 1), (luk_yhtye, 1))


def pai_kantele(v):
    r = Raita()
    for i, s in enumerate((["C4", "G4", "E5"], ["A3", "E4", "C5"], ["F3", "C4", "A4"], ["G3", "D4", "H4"], ["C4", "G4", "C5", "E5", "G5"])
                          if v == 0 else (["F3", "C4", "A4"], ["G3", "D4", "H4"], ["E3", "H3", "G4"], ["A3", "E4", "C5"], ["C4", "G4", "D5", "E5", "G5"])):
        k_helistys(s, i * 0.62 + (0.08 if i == 4 else 0), r, 0.09 if i < 4 else 0.06, 0.55, 3.4, i * 5 + v)
    return kielet(r, -13, 1.2)


def pai_huuli(v):
    r = Raita()
    s_melodia(([(["E4", "C4"], 2), (["G4", "E4"], 2), (["C5", "G4"], 3), (["A4", "F4"], 1), (["G4", "E4"], 6)],
               [(["G4", "E4"], 3), (["A4", "F4"], 1), (["C5", "A4"], 2), (["D5", "H4"], 2), (["C5", "G4"], 6)])[v],
              r, 0, 0.6, v, 0.97, vibrato=0.8, taivutus=-20)
    return huone(kaista(r.x, None, 6500, 1), 1.0, -12, 1.4)


def pai_haitari(v):
    r = Raita()
    kulku = ((["C4", "E4", "G4"], ["C4", "F4", "A4"], ["D4", "G4", "H4"], ["E4", "G4", "C5"]),
             (["A3", "C4", "F4"], ["H3", "D4", "G4"], ["C4", "E4", "G4"], ["C4", "G4", "E5"]))[v]
    for i, s in enumerate(kulku):
        d = 0.62 if i < 3 else 1.7
        paine = lambda q, d=d: 0.55 + 0.45 * np.sin(np.pi * np.clip(q / d, 0, 1)) ** 0.7
        for j, m in enumerate(s):
            r.lisaa(i * 0.62, haitari(m, d * 0.98, 0.5, "m", pan=-0.3 + 0.3 * j, siemen=i * 3 + j, paine=paine, naksu=0.3, paasto=0.09))
    r.lisaa(3 * 0.62 + 0.1, kantele("G5", 2.6, 0.4, siemen=3), 5).lisaa(3 * 0.62 + 0.32, kantele("C6", 2.6, 0.4, siemen=4), 5)
    return pirtti(r, -13, 0.9)


kohta("paiva", -21, (pai_kantele, 2), (pai_huuli, 2), (pai_haitari, 2))


# --- 3. Varoitukset

def pol_haitari(v):
    r = Raita()
    for i in range(2):
        for j, m in enumerate((["A3", "D#4", "A4"], ["G#3", "D4", "G#4"], ["H3", "F4", "H4"])[v]):
            r.lisaa(i * 0.21, haitari(sav(m) + i, 0.12 if i == 0 else 0.55, 0.9, "mml" if j == 0 else "mm", 16, siemen=v + j + i,
                                      paine=None if i == 0 else (lambda q: 0.75 + 0.25 * np.sign(np.sin(2 * np.pi * 11 * q)))))
    r.lisaa(0.21, basso("A2", 0.5, 0.9, v), -1)
    return pirtti(r, -17, 0.45)


def pol_kantele(v):
    r = Raita()
    m = ("A3", "G3", "H3")[v]
    for i in range(12):
        r.lisaa(i * 0.062, kantele(sav(m) + (0 if i % 2 else 1), 1.4, 0.5 + 0.045 * i, 0.3, 0.1, pan=(-1) ** i * 0.3, siemen=i))
    k_helistys([sav(m) - 12, m, sav(m) + 6, sav(m) + 13], 0.78, r, 0.012, 0.95, 2.6, v)
    return kielet(r, -17, 0.6, -20)


def pol_huuli(v):
    """Huuliharppu matkii virka-auton sireeniä: kaksi säveltä vuorotellen."""
    r = Raita()
    a, b = (("A4", "D5"), ("H4", "E5"), ("G4", "C5"))[v]
    for i in range(4):
        m = a if i % 2 == 0 else b
        r.lisaa(i * 0.24, huuliharppu(m, 0.225, 0.85, 0, -60 if i == 0 else 0, siemen=v * 5 + i))
        r.lisaa(i * 0.24, huuliharppu(sav(m) - 12, 0.225, 0.5, 0, 0, siemen=v * 5 + i + 20))
    return pirtti(r, -17, 0.5)


kohta("vaara", -18, (pol_haitari, 3), (pol_kantele, 3), (pol_huuli, 3))


def _tikit(soita):
    r = Raita()
    t, i, vali = 0.0, 0, 0.46
    while t < 4.4:
        soita(r, t, i, min(1.0, 0.5 + t / 7))
        t += vali
        vali = max(0.13, vali * 0.915)
        i += 1
    return r, t


def aik_puu(v):
    r, _ = _tikit(lambda r, t, i, g: r.lisaa(t, puu(1250 if i % 2 == 0 else 960, g, 0.8, i % 3)))
    return pirtti(r, -19, 0.35)


def aik_kantele(v):
    r, t = _tikit(lambda r, t, i, g: r.lisaa(t, kantele("E5" if i % 2 == 0 else "H4", 0.8, g * 0.9, 0.045, 0.12, siemen=i % 4)))
    return pirtti(r, -18, 0.4)


def aik_haitari(v):
    def s(r, t, i, g):
        if i % 2 == 0:
            r.lisaa(t, basso("E3", 0.07, g * 0.8, i % 3), -2)
        else:
            r.lisaa(t, sointu(["G#3", "D4", "E4"], 0.05, g * 0.8, i % 3), -3)
    r, _ = _tikit(s)
    return pirtti(r, -19, 0.35)


kohta("aika", -23, (aik_puu, 1), (aik_kantele, 1), (aik_haitari, 1))


def olo_haitari(v):
    r = Raita()
    keinu = lambda q: 55 * np.sin(2 * np.pi * (0.85 + 0.1 * v) * q) * np.clip(q / 0.4, 0, 1) - 60 * np.clip(q / 2.4, 0, 1) ** 2
    paine = lambda q: 0.62 + 0.38 * np.sin(2 * np.pi * 0.85 * q + 1.2)
    for j, m in enumerate((["E3", "H3", "C4"], ["D3", "G#3", "A3"])[v]):
        r.lisaa(0, haitari(m, 2.4, 0.7, "mm", 24, pan=-0.6 + 0.6 * j, sentit=keinu, paine=paine, siemen=j + v * 4, naksu=0.3, paasto=0.12))
    return huone(kaista(r.x, None, 2600), 1.0, -13, 1.5)


def olo_kantele(v):
    r = Raita()
    for i, m in enumerate((["E4", "D#4", "D4", "A3"], ["C4", "H3", "A#3", "E3"])[v]):
        for ero in (-0.22, 0.19):
            y = kantele(sav(m) + ero, 2.6, 0.6, paikka=0.4, pan=ero * 3, siemen=i)
            n = np.arange(len(y)) / SR
            q = np.clip((n + 0.006 * np.sin(2 * np.pi * 1.1 * n + i)) * SR, 0, len(y) - 1)  # vire keinuu
            y = np.stack([np.interp(q, np.arange(len(y)), y[:, c]) for c in (0, 1)], 1)
            r.lisaa(i * (0.36 + 0.06 * i), y)
    return huone(kaista(r.x, None, 3200), 1.6, -10, 1.8)


def olo_sydan(v):
    """Sydän jyskyttää korvissa: kaksoislyönti ja vaimea korvien soiminen."""
    r = Raita()
    vali = (0.82, 0.66)[v]
    for i in range(4):
        r.lisaa(i * vali, rumpu(58, 0.75 + 0.06 * i, siemen=i)).lisaa(i * vali + 0.24 * vali / 0.82, rumpu(50, 0.55 + 0.05 * i, siemen=i + 9))
    n = int(4 * vali * SR)
    q = np.arange(n) / SR
    soi = np.sin(2 * np.pi * 3150 * q)[:, None] * np.array([1.0, 0.6]) + np.sin(2 * np.pi * 3163 * q)[:, None] * np.array([0.5, 1.0])
    r.lisaa(0, soi * (np.clip(q / 1.2, 0, 1) * np.clip((q[-1] - q) / 0.6, 0, 1))[:, None] * db(-46))
    return huone(r.x, 0.5, -20)


kohta("huono_olo", -23, (olo_haitari, 2), (olo_kantele, 2), (olo_sydan, 2))


# --- 4. Käyttöliittymä

def ui_puu(taajuudet, voima=0.5, vali=0.055, pituus=0.7, kirkas=0.8):
    def f(v):
        r = Raita()
        for i, q in enumerate(taajuudet):
            r.lisaa(i * vali, puu(q * (1, 1.035, 0.97, 1.015)[v], voima, pituus, v * 5 + i, kirkas=kirkas))
        return huone(r.x, 0.25, -24)
    return f


def ui_paperi(palat, naksu=0.0):
    """Pelin omasta sivunkäännöstä leikattu sipaisu, tarvittaessa puun naksaus perässä."""
    def f(v):
        nro, a, b = palat[v % len(palat)]
        r = Raita().lisaa(0, paperi(nro, a, b))
        if naksu:
            r.lisaa((b - a) * 0.75, puu(620 * (1, 1.04, 0.96, 1.02)[v], naksu, 0.6, v, kirkas=0.4))
        return huone(r.x, 0.2, -24)
    return f


def ui_kieli(savelet, vaim=0.05, vali=0.07, voima=0.5, kesto=0.9):
    def f(v):
        r = Raita()
        for i, m in enumerate(savelet[v % len(savelet)]):
            r.lisaa(i * vali, kantele(m, kesto, voima, vaim, 0.14, pan=0.05 * i, siemen=v * 5 + i))
        return huone(r.x, 0.35, -21)
    return f


kohta("liike", -34, (ui_puu([1500], 0.35, pituus=0.45), 4), (ui_paperi([(0, 0.165, 0.225), (1, 0.035, 0.085), (2, 0.145, 0.195), (3, 0.125, 0.175)]), 4),
      (ui_kieli([["E5"], ["E5"], ["D5"], ["E5"]], 0.02, voima=0.35, kesto=0.4), 4))
kohta("valinta", -28, (ui_puu([780, 1170], 0.6, 0.06), 4), (ui_paperi([(1, 0.015, 0.12), (3, 0.09, 0.19), (0, 0.025, 0.12), (2, 0.095, 0.205)], 0.3), 4),
      (ui_kieli([["A4", "E5"], ["A4", "E5"], ["G4", "D5"], ["A4", "E5"]], 0.06, 0.065), 4))
kohta("puhe", -30, (ui_puu([640], 0.55, pituus=0.9, kirkas=0.5), 4), (ui_paperi([(1, 0.01, 0.17), (3, 0.03, 0.24), (2, 0.01, 0.19), (0, 0.13, 0.32)]), 4),
      (ui_kieli([["A4"], ["C5"], ["G4"], ["D5"]], 0.07, voima=0.5), 4))


def poi_kahmaisu(v):
    r = Raita()
    nro, a, b = ((1, 0.02, 0.12), (0, 0.155, 0.27), (3, 0.10, 0.19), (2, 0.14, 0.23))[v]
    r.lisaa(0, kaista(paperi(nro, a, b), None, 4200), -5)
    r.lisaa(0.075, puu((430, 455, 410, 440)[v], 0.55, 1.0, v, kirkas=0.35))
    r.lisaa(0.10, kantele(("E5", "G5", "D5", "A5")[v], 1.1, 0.4, 0.22, siemen=v))
    return huone(r.x, 0.35, -21)


kohta("poiminta", -27, (ui_puu([700, 940, 1400], 0.55, 0.048, 0.8), 4), (poi_kahmaisu, 4),
      (ui_kieli([["E4", "H4"], ["G4", "D5"], ["A4", "E5"], ["D4", "A4"]], 0.13, 0.06, 0.6), 4))
kohta("viesti", -26, (ui_kieli([["E5", "G5"], ["D5", "G5"], ["C5", "G5"]], 0.55, 0.11, 0.42, 1.6), 3),
      (ui_puu([880, 660], 0.45, 0.10, 1.1, 0.5), 3),
      (lambda v: pirtti(Raita().lisaa(0, huuliharppu(("G4", "A4", "H4")[v], 0.12, 0.42, 0, -20, siemen=v))
                        .lisaa(0.13, huuliharppu(("C5", "D5", "E5")[v], 0.24, 0.45, 0, -10, siemen=v + 5)), -17, 0.5), 3))


def mittari(tyyli):
    """Muunnelma 0 = nousee, 1 = laskee."""
    def f(v):
        r = Raita()
        s = (["C5", "E5", "G5"], ["E5", "C5", "A4"])[v]
        for i, m in enumerate(s):
            if tyyli == "kantele":
                r.lisaa(i * 0.075, kantele(m, 1.2, 0.5, 0.12 if i < 2 else 0.4, siemen=i + v * 4))
            elif tyyli == "puu":
                r.lisaa(i * 0.08, puu(440 * 2 ** ((sav(m) - 69) / 12), 0.55, 1.5, i, kirkas=0.5))
            elif i != 1:
                r.lisaa(i * 0.055, haitari(m, 0.07 if i < 2 else 0.13, 0.5, "mm", siemen=i + v * 4, naksu=0.6))
        return huone(r.x, 0.35, -20)
    return f


kohta("mittari", -27, (mittari("kantele"), 2), (mittari("puu"), 2), (mittari("haitari"), 2))


# --- tallennus

def aanekkyys(x):
    """Hetkellisen äänekkyyden (400 ms, ITU-R BS.1770 K-painotus) huippu, LUFS."""
    from scipy.signal import lfilter
    b1, a1 = [1.53512485958697, -2.69169618940638, 1.19839281085285], [1.0, -1.69065929318241, 0.73248077421585]
    b2, a2 = [1.0, -2.0, 1.0], [1.0, -1.99004745483398, 0.99007225036621]
    y = np.pad(x, ((0, max(0, int(0.4 * SR) - len(x))), (0, 0)))
    y = lfilter(b2, a2, lfilter(b1, a1, y, axis=0), axis=0)
    e = np.cumsum(np.concatenate([[0.0], (y ** 2).sum(1)]))
    w = int(0.4 * SR)
    ka = (e[w:] - e[:-w])[::480] / w
    return -0.691 + 10 * math.log10(max(ka.max(), 1e-12))


def tee(tyo):
    nimi, e, v, kansio = tyo
    taso, ehd = AANET[nimi]
    x = ehd[e][0](v)
    huippu = np.abs(x).max(1)
    j = np.nonzero(huippu > huippu.max() * db(-60))[0][-1] + 1
    x = x[:j].copy()
    m = max(2, min(int(0.12 * SR), j // 5))
    x[-m:] *= (0.5 + 0.5 * np.cos(np.linspace(0, np.pi, m)))[:, None]
    x *= db(taso - aanekkyys(x))
    rajattu = max(0.0, 20 * math.log10(np.abs(x).max() / db(-2.0)))
    x *= db(-rajattu)
    f = os.path.join(kansio, "%s_%d_%d.wav" % (nimi, e + 1, v))
    d = np.clip(np.round(x * 8388607), -8388608, 8388607).astype("<i4")
    b = np.frombuffer(d.tobytes(), np.uint8).reshape(-1, 4)[:, :3].tobytes()
    with wave.open(f, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(3)
        w.setframerate(SR)
        w.writeframes(b)
    return "%-22s %5.2f s  %6.1f LUFS  huippu %5.1f dBFS%s" % (os.path.basename(f), len(x) / SR, aanekkyys(x),
                                                             20 * math.log10(np.abs(x).max()),
                                                             "  (huippu rajoitti %.1f dB)" % rajattu if rajattu > 0.05 else "")


if __name__ == "__main__":
    kansio = sys.argv[1]
    os.makedirs(kansio, exist_ok=True)
    tyot = [(n, e, v, kansio) for n in (sys.argv[2:] or AANET) for e, (_, m) in enumerate(AANET[n][1]) for v in range(m)]
    with ProcessPoolExecutor(4) as p:
        for rivi in p.map(tee, tyot):
            print(rivi)
