#!/usr/bin/env python3
"""Vertaa tarkkuus_kartta.gd:n kuvia: <ajokansio> [<tuloskansio>]. Ajokansiossa on alikansio paikkaa kohden (vanha, peli, origo).
välke = pikselit, jotka vaihtuvat selvästi, kun kamera siirtyy 1 mm; kohina = sama ilman kameran liikettä (_v),
ero = selvästi eri väriset pikselit kuin origossa.
Yksittäiset reunapikselit suodatetaan (3 x 3 -naapurustosta vähintään 7 mukana), joten jäljelle jäävät pinnat, jotka katoavat tai
välkkyvät. Tuloskansioon kuva näkymittäin: origo | peli | vanha. Vaatii: pillow, numpy."""
import glob
import os
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image

RAJA = 30
kansio = sys.argv[1]
ulos = sys.argv[2] if len(sys.argv) > 2 else None
paikat = [p for p in ("vanha", "peli", "origo") if os.path.isdir(f"{kansio}/{p}")]


def yhtenaiset(m):
    p = np.pad(m.astype(np.uint8), 1)
    s = sum(p[1 + dy:p.shape[0] - 1 + dy, 1 + dx:p.shape[1] - 1 + dx] for dy in (-1, 0, 1) for dx in (-1, 0, 1))
    return int((m & (s >= 7)).sum())


def sarja(p, n):
    return [np.asarray(Image.open(f).convert("RGB")).astype(np.int16) for f in sorted(glob.glob(f"{kansio}/{p}/{n}_?.png"))]


def valke(s):
    m = np.zeros(s[0].shape[:2], bool)
    for a, b in zip(s, s[1:]):
        m |= np.abs(a - b).max(axis=2) > RAJA
    return yhtenaiset(m)


def nakyma(f):
    n = os.path.basename(f)[:-6]
    s = {p: sarja(p, n) for p in paikat}
    if len({len(v) for v in s.values()}) != 1:
        return None
    if any(q.std() < 3.0 for v in s.values() for q in v):
        print("TYHJÄ KUVA, jätetään pois:", n)
        return None
    v = {p: valke(s[p]) for p in paikat}
    k = {p: valke([s[p][0], np.asarray(Image.open(f"{kansio}/{p}/{n}_v.png").convert("RGB")).astype(np.int16)]) for p in paikat}
    e = {p: yhtenaiset(np.abs(s[p][0] - s["origo"][0]).max(axis=2) > RAJA) for p in paikat}
    if ulos:
        os.makedirs(ulos, exist_ok=True)
        Image.fromarray(np.concatenate([s[p][0] for p in reversed(paikat)], axis=1).astype(np.uint8)).save(f"{ulos}/{n}.png")
    return (v["vanha"] - v["origo"], n, v, e, k)


with ProcessPoolExecutor(2) as pool:
    rivit = [r for r in pool.map(nakyma, sorted(glob.glob(f"{kansio}/{paikat[-1]}/*_0.png"))) if r]
print(f"{'näkymä':28}" + "".join(f" | välke {p:6}" for p in paikat) + "".join(f" | ero {p:5}" for p in paikat[:-1])
      + "".join(f" | kohina {p:5}" for p in paikat))
for _, n, v, e, k in sorted(rivit, reverse=True)[:25]:
    print(f"{n:28}" + "".join(f" | {v[p]:12}" for p in paikat) + "".join(f" | {e[p]:9}" for p in paikat[:-1]) + "".join(f" | {k[p]:12}" for p in paikat))
print(f"{'yhteensä %d näkymää' % len(rivit):28}" + "".join(f" | {sum(r[2][p] for r in rivit):12}" for p in paikat)
      + "".join(f" | {sum(r[3][p] for r in rivit):9}" for p in paikat[:-1])
      + "".join(f" | {sum(r[4][p] for r in rivit):12}" for p in paikat))
print(f"{'mediaani':28}" + "".join(f" | {int(np.median([r[2][p] for r in rivit])):12}" for p in paikat))
print("näkymiä, joissa välke on yli kaksinkertainen origoon nähden (ja yli 500): "
      + ", ".join(f"{p} {sum(r[2][p] > 2 * r[2]['origo'] and r[2][p] > 500 for r in rivit)}" for p in paikat[:-1]))
print("suurimmat origossa: " + ", ".join(f"{r[1]} {r[2]}" for r in sorted(rivit, key=lambda r: -r[2]["origo"])[:4]))
