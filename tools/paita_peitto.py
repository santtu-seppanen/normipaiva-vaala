#!/usr/bin/env python3
"""Paidan alle jäävän olkapään maski ihon UV-avaruudessa: assets/characters/mpfb/tex/paita_peitto.png (harmaasävy, 0–255).

Paita on ihon pinnan kopio 17 mm irti (tools/blender/luo_hahmot.py shirt). Kun käsi nousee eteen tai ylös, pinta taittuu
olkanivelessä ja paisutettu kopio painuu ihon sisään: iho näkyi paidan läpi olkapäällä. Ihon varjostin
(shaders/mpfb_skin.gdshader peitto_olka) vetää ihoa sisään maskin verran, kun päällä on paita.

Kaikilla MPFB-vartaloilla on sama UV, joten maski lasketaan jokaisesta ja niistä otetaan pienin arvo (kaula-aukon ja
hihansuun reuna jää kaikilla nollaan). Ajo: python3 tools/paita_peitto.py [kansio_kuville]

Samalla syntyy käden maski tex/kinnas_peitto.png (toppatakki.gd kintaat): kintaan alla iho värjätään kintaan väriseksi, ettei se
näy nyrkin taitteista neuloksen läpi.
"""
import json
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image

JUURI = Path(__file__).resolve().parent.parent / "assets/characters/mpfb"
KOKO = 256
SADE = (0.085, 0.125)  # m olkanivelestä: täysi paino, nolla
HIHA = (0.015, 0.05)  # m hihansuusta sisäänpäin: nolla, täysi
AUKKO = (0.012, 0.04)  # m kaula-aukon reunasta alaspäin: nolla, täysi
RANNE = (0.115, 0.100)  # m ranteesta kyynärpäähän päin: nolla, täysi (hihan alla)
TYYPIT = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
OSIA = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def lue(polku):
    d = polku.read_bytes()
    n = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + n])
    return j, d[20 + n + 8:]


def taulu(j, b, i):
    a = j["accessors"][i]
    v = j["bufferViews"][a["bufferView"]]
    k = OSIA[a["type"]]
    t = np.dtype(TYYPIT[a["componentType"]])
    alku = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    vali = v.get("byteStride", t.itemsize * k)
    if vali == t.itemsize * k:
        return np.frombuffer(b, t, a["count"] * k, alku).reshape(a["count"], k)
    return np.array([np.frombuffer(b, t, k, alku + vali * q) for q in range(a["count"])])


def matriisi(s):
    m = np.eye(4)
    if "matrix" in s:
        return np.array(s["matrix"]).reshape(4, 4).T
    x, y, z, w = s.get("rotation", [0, 0, 0, 1])
    m[:3, :3] = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                          [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                          [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]) * np.array(s.get("scale", [1, 1, 1]))
    m[:3, 3] = s.get("translation", [0, 0, 0])
    return m


def luut(j):
    maailma = {}

    def kulje(i, m):
        w = m @ matriisi(j["nodes"][i])
        maailma[j["nodes"][i].get("name", str(i))] = w
        for c in j["nodes"][i].get("children", []):
            kulje(c, w)
    for i in j["scenes"][j.get("scene", 0)]["nodes"]:
        kulje(i, np.eye(4))
    return maailma


def liuku(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def maski(laji, kinnas=False):
    j, b = lue(JUURI / (laji + ".glb"))
    w = luut(j)
    olka = np.abs(w["upperarm_l"][:3, 3])
    kyyn = np.abs(w["lowerarm_l"][:3, 3])
    kaula = w["neck_01"][1, 3]
    hiha = olka[0] + (kyyn[0] - olka[0]) * 0.55  # luo_hahmot.py mid_sleeve
    z0 = kaula - 0.035  # luo_hahmot.py neck_hole
    runko = next(n for n in j["nodes"] if "mesh" in n and "body" in (n["name"] + j["meshes"][n["mesh"]]["name"]).lower())
    pr = j["meshes"][runko["mesh"]]["primitives"][0]
    p = taulu(j, b, pr["attributes"]["POSITION"]).astype(float)
    uv = taulu(j, b, pr["attributes"]["TEXCOORD_0"]).astype(float)
    ix = taulu(j, b, pr["indices"]).reshape(-1, 3).astype(int)
    ax = np.abs(p[:, 0])
    d = np.linalg.norm(np.stack([ax, p[:, 1], p[:, 2]], 1) - np.array([olka[0], olka[1], w["upperarm_l"][2, 3]]), axis=1)
    reuna = z0 + 0.8 * np.maximum(ax - 0.085, 0) - p[:, 1]
    m = (1 - liuku(*SADE, d)) * liuku(*HIHA, hiha - ax) * liuku(*AUKKO, reuna)
    if kinnas:
        ranne = abs(w["hand_l"][0, 3])
        m = liuku(ranne - RANNE[0], ranne - RANNE[1], ax)
    kuva = np.zeros((KOKO, KOKO))
    osuma = np.zeros((KOKO, KOKO), bool)
    for t in ix:
        q = uv[t] * KOKO
        ala = (q[1, 0] - q[0, 0]) * (q[2, 1] - q[0, 1]) - (q[1, 1] - q[0, 1]) * (q[2, 0] - q[0, 0])
        if abs(ala) < 1e-9:
            continue
        x0, y0 = np.maximum(np.floor(q.min(0)).astype(int) - 1, 0)
        x1, y1 = np.minimum(np.ceil(q.max(0)).astype(int) + 1, KOKO - 1)
        yy, xx = np.mgrid[y0:y1 + 1, x0:x1 + 1] + 0.5
        b1 = ((xx - q[0, 0]) * (q[2, 1] - q[0, 1]) - (yy - q[0, 1]) * (q[2, 0] - q[0, 0])) / ala
        b2 = ((q[1, 0] - q[0, 0]) * (yy - q[0, 1]) - (q[1, 1] - q[0, 1]) * (xx - q[0, 0])) / ala
        b0 = 1 - b1 - b2
        ok = (b0 > -0.02) & (b1 > -0.02) & (b2 > -0.02)
        a = np.clip(b0 * m[t[0]] + b1 * m[t[1]] + b2 * m[t[2]], 0, 1)
        kuva[y0:y1 + 1, x0:x1 + 1] = np.where(ok, np.maximum(kuva[y0:y1 + 1, x0:x1 + 1], a), kuva[y0:y1 + 1, x0:x1 + 1])
        osuma[y0:y1 + 1, x0:x1 + 1] |= ok
    # Saareke levenee reunojen yli, jotta suodatus ei laske painoa saumassa (sauman kaksi puolta liikkuisivat eri verran).
    for _ in range(6):
        summa = np.zeros_like(kuva)
        maara = np.zeros_like(kuva)
        for dx, dy in [(1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)]:
            summa += np.roll(np.where(osuma, kuva, 0), (dy, dx), (0, 1))
            maara += np.roll(osuma, (dy, dx), (0, 1))
        uusi = ~osuma & (maara > 0)
        kuva[uusi] = (summa / np.maximum(maara, 1))[uusi]
        osuma |= uusi
    return kuva, osuma


def main():
    lajit = sorted(q.stem for q in JUURI.glob("*.glb") if not q.stem.endswith("_lisa"))
    kaikki = {n: maski(n) for n in lajit}
    pienin = np.min([k for k, _ in kaikki.values()], axis=0)
    for n, (k, _) in kaikki.items():
        print("%-12s täysi paino %.2f %%, ero pienimpään enintään %.2f" % (n, (k > 0.95).mean() * 100, (k - pienin).max()))
        if len(sys.argv) > 1:
            Image.fromarray((k * 255).astype("u1")).save(Path(sys.argv[1]) / (n + ".png"))
    Image.fromarray((pienin * 255 + 0.5).astype("u1")).save(JUURI / "tex/paita_peitto.png", optimize=True)
    print("tex/paita_peitto.png: painoa %.2f %% kuvasta" % ((pienin > 0.02).mean() * 100))
    kadet = np.max([maski(n, True)[0] for n in lajit], axis=0)
    Image.fromarray((kadet * 255 + 0.5).astype("u1")).save(JUURI / "tex/kinnas_peitto.png", optimize=True)
    print("tex/kinnas_peitto.png: painoa %.2f %% kuvasta" % ((kadet > 0.02).mean() * 100))


main()
