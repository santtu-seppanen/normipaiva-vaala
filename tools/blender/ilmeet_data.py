#!/usr/bin/env python3
"""Kasvojen ilmeyksiköt pelille (scripts/ilmeet.gd): MakeHumanin ilmetargetit (CC0, MPFB 2:n mukana) yhdeksi tiedostoksi.

Tavallinen Python, ei Blenderiä:  python3 tools/blender/ilmeet_data.py [MPFB:n data-kansio] [tulos]
Oletus: ~/Library/Application Support/Blender/5.2/extensions/blender_org/mpfb/data -> assets/characters/mpfb/ilmeet.bin

Target on lista "perusverkon piste dx dy dz" (desimetrejä, x hahmon vasen, y ylös, z eteen). Pelin glb-rungoissa pisteiden
järjestys on eri (viejä jakaa pisteet saumoissa), mutta UV-koordinaatit ovat MakeHumanin perusverkon: peli hakee jokaiselle
rungon pisteelle perusverkon pisteen UV:n perusteella (uv-taulu alla). Sama tiedosto käy kaikille ruumiintyypeille.

Hampaat ja kieli: pelin rungossa niitä ei ole, mutta perusverkossa on apugeometria (helper-upper-teeth, helper-lower-teeth,
helper-tongue), jota ilmeyksiköt liikuttavat. Ne viedään mukaan kolmioina, ja peli rakentaa niistä oman verkon.
Suun sisäpinta: rungon pisteet, joihin pääsee suun pohjalta (piste 707) ylittämättä huulten etupintaa (z < 1,40 dm).
Peli tummentaa ne (mpfb_skin.gdshader suu_sisa): muuten iho-tekstuurin punainen sisäpinta loistaa suusta.

Tiedosto (little-endian): "ILM2", n_pisteet, n_uv, n_yksikot (u32)
  pisteet: n × (u32 perusverkon indeksi, f32 x, y, z desimetreinä)       # yksiköiden liikuttamat, suun sisäpinta, hampaat, kieli
  uv:      n × (f32 u, f32 v (glTF: 1 - obj), u32 k = indeksi pisteet-tauluun)   # vain rungon pisteille
  yksiköt: u8 nimen pituus, nimi, u32 m, m × (u16 k, i16 dx, dy, dz tuhannesosadesimetreinä = 0,1 mm)
  sisäpinta: u32 m, m × u16 k
  osat (u32 lkm): u8 nimen pituus, nimi ("hampaat", "kieli"), u32 kolmioita, 3 × u16 k kolmiota kohden
"""
import gzip
import os
import struct
import sys

data = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser(
    "~/Library/Application Support/Blender/5.2/extensions/blender_org/mpfb/data")
out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(__file__), "../../assets/characters/mpfb/ilmeet.bin")
RUNKO = 13380  # perusverkon rungon pisteet 0..13379; loput ovat apugeometriaa (hampaat, kieli, silmät, nivelkuutiot)

OSAT = {"hampaat": ("helper-upper-teeth", "helper-lower-teeth"), "kieli": ("helper-tongue",)}
SISA_ALKU, SISA_Z = 707, 1.40

verts, vts, vt_of = [], [], {}
faces, grp = {}, ""
for line in open(os.path.join(data, "3dobjs/base.obj")):
    p = line.split()
    if not p:
        continue
    if p[0] == "g":
        grp = p[1]
    if p[0] == "f":
        faces.setdefault(grp, []).append([int(c.split("/")[0]) - 1 for c in p[1:]])
    if p[0] == "v":
        verts.append(tuple(float(x) for x in p[1:4]))
    elif p[0] == "vt":
        vts.append((float(p[1]), float(p[2])))
    elif p[0] == "f":
        for c in p[1:]:
            a = c.split("/")
            vt_of.setdefault(int(a[0]) - 1, set()).add(int(a[1]) - 1)

apu = {i for gs in OSAT.values() for g in gs for f in faces[g] for i in f}
adj = {}
for f in faces["body"]:
    for a in f:
        adj.setdefault(a, set()).update(b for b in f if b != a)
sisa, pino = {SISA_ALKU}, [SISA_ALKU]
while pino:
    for b in adj[pino.pop()]:
        if b not in sisa and verts[b][2] < SISA_Z and abs(verts[b][0]) < 0.45 and 6.0 < verts[b][1] < 7.1:
            sisa.add(b)
            pino.append(b)
assert 200 < len(sisa) < 500 and min(verts[i][2] for i in sisa) > 0.4, "suun sisäpinnan täyttö karkasi"

tdir = os.path.join(data, "targets/expression/units/caucasian")
units = {}
for f in sorted(os.listdir(tdir)):
    if not f.endswith(".target.gz"):
        continue
    d = {}
    for line in gzip.open(os.path.join(tdir, f), "rt"):
        p = line.split()
        if len(p) != 4 or p[0].startswith("#"):
            continue
        i = int(p[0])
        if i < RUNKO or i in apu:
            d[i] = tuple(round(float(x) * 1000) for x in p[1:4])
    units[f[:-len(".target.gz")]] = d

used = sorted({i for d in units.values() for i in d} | sisa | apu)
k_of = {i: k for k, i in enumerate(used)}
assert len(used) < 65536
uv = [(vts[t][0], 1.0 - vts[t][1], k_of[i]) for i in used if i < RUNKO for t in sorted(vt_of.get(i, ()))]

b = bytearray(b"ILM2")
b += struct.pack("<III", len(used), len(uv), len(units))
for i in used:
    b += struct.pack("<Ifff", i, *verts[i])
for u, v, k in uv:
    b += struct.pack("<ffI", u, v, k)
for name, d in units.items():
    n = name.encode()
    b += struct.pack("<B", len(n)) + n + struct.pack("<I", len(d))
    for i in sorted(d):
        b += struct.pack("<Hhhh", k_of[i], *d[i])
b += struct.pack("<I", len(sisa))
for i in sorted(sisa):
    b += struct.pack("<H", k_of[i])
b += struct.pack("<I", len(OSAT))
for name, gs in OSAT.items():
    tris = []
    for g in gs:
        for f in faces[g]:
            for j in range(1, len(f) - 1):
                tris.append((f[0], f[j], f[j + 1]))
    n = name.encode()
    b += struct.pack("<B", len(n)) + n + struct.pack("<I", len(tris))
    for t in tris:
        b += struct.pack("<HHH", *(k_of[i] for i in t))
    print("  osa %s: %d kolmiota" % (name, len(tris)))
print("  suun sisäpinta: %d pistettä" % len(sisa))
open(out, "wb").write(b)
print("ilmeet: %d yksikköä, %d pistettä, %d uv-riviä, %d tavua -> %s" % (len(units), len(used), len(uv), len(b), os.path.normpath(out)))
for name, d in units.items():
    m = max(d.values(), key=lambda t: t[0] ** 2 + t[1] ** 2 + t[2] ** 2)
    print("  %-30s %5d pistettä, suurin siirto %5.1f mm" % (name, len(d), (m[0] ** 2 + m[1] ** 2 + m[2] ** 2) ** 0.5 * 0.1))
