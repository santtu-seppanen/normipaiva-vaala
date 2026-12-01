"""Korjaa assets/kajaani/maasto.bin:n korkeusmallin lehtisaumat (kerran ajettava korjaus valmiiseen leivokseen).

Vanha kajaani.py (Dem.at) antoi NaN:n pisteille, jotka osuivat kahden 6 x 6 km lehden väliseen 2 m kaistaan, ja ne
täytettiin koko kartan keskiarvolla (146,2 m). Sauma kulkee vinona viivana kartan läpi (TM35-ruudukko on kiertynyt
paikalliseen kehykseen nähden): talojen vierelle jopa 20 m kuoppa tai harjanne (laservertailu 2026: laserin maanpinta
tasainen, saumaruutujen naapurit laserin mukaisia; talot olivat paikallaan jo 1987 ilmakuvassa). Korjaus: saumaruutu =
naapurien keskiarvo (sama kuin korkeusmallin interpolointi sauman yli). Vesiruutuihin ei kosketa (niiden pohja on laskettu
vedenpinnasta). Uusi leivonta (kajaani.py) lukee saumat oikein, jolloin tätä ei tarvita.

Ajo: python3 tools/kartta/kajaani_saumat.py [assets/kajaani/maasto.bin]
"""
import struct
import sys

import numpy as np

WATER = 4  # kajaani.py CODES["water"]

path = sys.argv[1] if len(sys.argv) > 1 else "assets/kajaani/maasto.bin"
raw = bytearray(open(path, "rb").read())
assert raw[:4] == b"KAJ1"
nx, nz = struct.unpack("<II", raw[4:12])
n = nx * nz
h = np.frombuffer(bytes(raw[24:24 + n * 4]), dtype="<f4").reshape(nz, nx).copy()
codes = np.frombuffer(bytes(raw[24 + n * 8:24 + n * 9]), dtype=np.uint8).reshape(nz, nx)
land = codes != WATER

# Täyttöarvo: sama liukuluku satoihin maaruutuihin (luonnollinen maasto ei toistu tarkalleen).
# Sauma on viiva (ruudulla 2 saman arvon naapuria), tasoitettu piha tai aukio on alue (lähes 8): yleisistä arvoista
# valitaan viivamainen.
vals, counts = np.unique(h[land], return_counts=True)
fill = None
for v in vals[np.argsort(-counts)][:8]:
    m = (h == v) & land
    if m.sum() < 100:
        break
    same = sum(np.roll(np.roll(m, dj, 0), di, 1) for dj in (-1, 0, 1) for di in (-1, 0, 1) if dj or di)
    avg = float(same[m].mean())
    print("ehdokas %.3f: %d ruutua, saman arvon naapureita keskimäärin %.1f" % (v, int(m.sum()), avg))
    if avg <= 3.0:
        fill = v
        break
if fill is None:
    print("saumoja ei löytynyt")
    sys.exit(0)
bad = (h == fill) & land
print("täyttöarvo %.3f, %d maaruutua" % (fill, int(bad.sum())))
fixed = 0
for _ in range(4):  # risteyksissä naapuritkin ovat saumaa: toistetaan
    todo = np.argwhere(bad)
    if len(todo) == 0:
        break
    new = {}
    for j, i in todo:
        nb = [h[j + dj, i + di] for dj in (-1, 0, 1) for di in (-1, 0, 1)
              if (dj or di) and 0 <= j + dj < nz and 0 <= i + di < nx and not bad[j + dj, i + di] and land[j + dj, i + di]]
        if nb:
            new[(j, i)] = sum(nb) / len(nb)
    for (j, i), v in new.items():
        h[j, i] = v
        bad[j, i] = False
        fixed += 1
print("korjattu %d ruutua, jäljellä %d" % (fixed, int(bad.sum())))
raw[24:24 + n * 4] = h.astype("<f4").tobytes()
open(path, "wb").write(bytes(raw))
