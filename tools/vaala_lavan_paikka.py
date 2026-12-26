#!/usr/bin/env python3
"""Oulujärven lavan oikea paikka Vaalan 1:1-karttaan (V-104, issue 440). Ajetaan kerran; toinen ajo ei muuta mitään.

Lähteet: MML:n ortokuva 2010 (lehti R4334E, docs/kuvat/lava_ilmakuva_2010.jpg): rakennuksen keskipiste 64.55047 N, 26.82250 E eli
(7440, -5011) kartan kehyksessä; maastokartta 1996 (lehti 342310): (7437, -5012). Laserkeilauksessa 2011 taloa ei enää ole.
tools/vaala_lava.py laski paikan niemen merkinnästä (50 m pohjoisempana). Aita, portti, parkki ja tie olivat jo oikein, joten vain
lavan keskipiste ja sen ympärille raivattu piha (maasto.bin: metsä -> piha) muuttuvat. Koko on ennallaan 28 x 36 m.
"""
import os
import re
import struct

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TIE = os.path.join(ROOT, "assets", "vaala", "yksi", "tie.json")
MAASTO = os.path.join(ROOT, "assets", "vaala", "yksi", "maasto.bin")
C = (7440.0, -5011.0)
LATLON = (64.55047, 26.8225)
SIZE = (28.0, 36.0)
PIHA = {"w": 6.0, "e": 14.0, "n": 14.0, "s": 5.0}  # piha seinistä ulospäin (ortokuvan hiekkapiha: pohjoinen ja itä leveimmät)
FOREST, YARD = 0, 4

s = open(TIE, encoding="utf-8").read()
s, n = re.subn(r'"lava":\{"x":[-\d.]+,"z":[-\d.]+,', '"lava":{"x":%s,"z":%s,' % C, s, count=1)
s, m = re.subn(r'("lava":\{[^}]*?)"lat":[\d.]+,"lon":[\d.]+', lambda q: q.group(1) + '"lat":%s,"lon":%s' % LATLON, s, count=1)
assert n == 1 and m == 1, "tie.json: lava puuttuu"
open(TIE, "w", encoding="utf-8").write(s)

raw = bytearray(open(MAASTO, "rb").read())
nx, nz = struct.unpack_from("<ii", raw, 0)
x0, z0, cell = struct.unpack_from("<fff", raw, 8)
codes = 20 + nx * nz * 4
lo = (C[0] - SIZE[0] / 2 - PIHA["w"], C[1] - SIZE[1] / 2 - PIHA["n"])
hi = (C[0] + SIZE[0] / 2 + PIHA["e"], C[1] + SIZE[1] / 2 + PIHA["s"])
muutettu = 0
for j in range(nz):
    z = z0 + j * cell
    if not lo[1] <= z <= hi[1]:
        continue
    for i in range(nx):
        if lo[0] <= x0 + i * cell <= hi[0] and raw[codes + j * nx + i] == FOREST:
            raw[codes + j * nx + i] = YARD
            muutettu += 1
open(MAASTO, "wb").write(raw)
print("lava %s, pihaksi %d ruutua" % (C, muutettu))
