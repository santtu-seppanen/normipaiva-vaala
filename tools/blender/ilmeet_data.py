#!/usr/bin/env python3
"""Kasvojen ilmeyksiköt pelille (scripts/ilmeet.gd): MakeHumanin ilmetargetit (CC0, MPFB 2:n mukana) yhdeksi tiedostoksi.

Tavallinen Python, ei Blenderiä:  python3 tools/blender/ilmeet_data.py [MPFB:n data-kansio] [tulos] [asset-kansio]
Oletus: ~/Library/Application Support/Blender/5.2/extensions/blender_org/mpfb/data -> assets/characters/mpfb/ilmeet.bin,
asset-kansio (hampaat ja kieli, MakeHumanin system assets -paketti) .../extensions/.user/blender_org/mpfb/data

Target on lista "perusverkon piste dx dy dz" (desimetrejä, x hahmon vasen, y ylös, z eteen). Pelin glb-rungoissa pisteiden
järjestys on eri (viejä jakaa pisteet saumoissa), mutta UV-koordinaatit ovat MakeHumanin perusverkon: peli hakee jokaiselle
rungon pisteelle perusverkon pisteen UV:n perusteella (uv-taulu alla). Sama tiedosto käy kaikille ruumiintyypeille.

Hampaat ja kieli: pelin rungossa niitä ei ole. MakeHumanin assetit teeth_base ja tongue01 (CC0) on sidottu perusverkon
apugeometriaan (helper-upper-teeth, helper-lower-teeth, helper-tongue) mhclo-tiedostolla: piste = kolmen apupisteen
painotettu summa + siirto, jonka mittakaava tulee kahden apupisteen välistä. Ilmeyksiköt liikuttavat apugeometriaa
(vain mouth-open: alahampaat ja kieli seuraavat leukaa), joten assetin pisteiden paikat ja yksikkösiirrot lasketaan
tässä valmiiksi ja peli rakentaa niistä oman verkon. Tekstuurit: assets/characters/mpfb/tex/teeth.png, tongue01_diffuse.png.
Suun sisäpinta: rungon pisteet, joihin pääsee suun pohjalta (piste 707) ylittämättä huulten etupintaa (z < 1,40 dm).
Peli tummentaa ne (mpfb_skin.gdshader suu_sisa): muuten iho-tekstuurin punainen sisäpinta loistaa suusta.

Tiedosto (little-endian): "ILM3", n_pisteet, n_uv, n_yksikot (u32)
  pisteet: n × (u32 perusverkon indeksi, f32 x, y, z desimetreinä)       # yksiköiden liikuttamat, suun sisäpinta, hampaat, kieli
                                                                        # (assetin piste: indeksi 0x80000000 + juokseva)
  uv:      n × (f32 u, f32 v (glTF: 1 - obj), u32 k = indeksi pisteet-tauluun)   # vain rungon pisteille
  yksiköt: u8 nimen pituus, nimi, u32 m, m × (u16 k, i16 dx, dy, dz tuhannesosadesimetreinä = 0,1 mm)
  sisäpinta: u32 m, m × u16 k
  osat (u32 lkm): u8 nimen pituus, nimi ("hampaat", "kieli"), u32 pisteitä, n × (u16 k, f32 u, f32 v (glTF)),
                  u32 kolmioita, 3 × u16 osan pisteen indeksi kolmiota kohden (obj:n kiertosuunta)
"""
import gzip
import os
import struct
import sys

data = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser(
    "~/Library/Application Support/Blender/5.2/extensions/blender_org/mpfb/data")
out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(__file__), "../../assets/characters/mpfb/ilmeet.bin")
assetit = sys.argv[3] if len(sys.argv) > 3 else os.path.expanduser(
    "~/Library/Application Support/Blender/5.2/extensions/.user/blender_org/mpfb/data")
RUNKO = 13380  # perusverkon rungon pisteet 0..13379; loput ovat apugeometriaa (hampaat, kieli, silmät, nivelkuutiot)

OSAT = {"hampaat": "teeth/teeth_base/teeth_base", "kieli": "tongue/tongue01/tongue01"}
ASSET = 0x80000000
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
        d[int(p[0])] = tuple(float(x) for x in p[1:4])
    units[f[:-len(".target.gz")]] = d


def lue_asset(polku):
    """mhclo + obj -> (sidokset, mittakaavat, uv-pisteet [(v, u, v)], kolmiot). Sidos: (i0, i1, i2, w0, w1, w2, dx, dy, dz)."""
    sid, sk, obj = [], {}, None
    lisenssi = False
    for line in open(polku + ".mhclo"):
        p = line.split()
        if line.startswith("#"):
            lisenssi = lisenssi or "CC0" in line
            continue
        if not p:
            continue
        if p[0] in ("x_scale", "y_scale", "z_scale"):
            sk["xyz".index(p[0][0])] = (int(p[1]), int(p[2]), float(p[3]))
        elif p[0] == "obj_file":
            obj = os.path.join(os.path.dirname(polku), p[1])
        elif p[0].lstrip("-").isdigit():
            if len(p) == 1:
                sid.append((int(p[0]), 0, 0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0))
            else:
                sid.append(tuple(int(x) for x in p[:3]) + tuple(float(x) for x in p[3:9]))
    assert lisenssi, polku + ": CC0-merkintä puuttuu, tarkista lisenssi"
    vt, pis, paikka, tris, nv = [], [], {}, [], 0
    for line in open(obj):
        p = line.split()
        if not p:
            continue
        if p[0] == "v":
            nv += 1
        elif p[0] == "vt":
            vt.append((float(p[1]), 1.0 - float(p[2])))
        elif p[0] == "f":
            ks = []
            for c in p[1:]:
                a = c.split("/")
                key = (int(a[0]) - 1, int(a[1]) - 1)
                if key not in paikka:
                    paikka[key] = len(pis)
                    pis.append((key[0],) + vt[key[1]])
                ks.append(paikka[key])
            for j in range(1, len(ks) - 1):
                tris.append((ks[0], ks[j], ks[j + 1]))
    assert nv == len(sid), "%s: %d pistettä, %d sidosta" % (polku, nv, len(sid))
    return sid, sk, pis, tris


def sovita(sid, sk, P):
    """Assetin pisteiden paikat perusverkon pisteistä P (lista tai sanakirja indeksi -> (x, y, z)). Siirron mittakaava
    otetaan aina lepoasennosta (verts) kuten MakeHumanissa: y-mittakaavan pisteet ovat ala- ja ylähampaissa, joten
    ilmeen mukaan laskettuna suun avaus venyttäisi hampaita."""
    m = [abs(verts[a][ax] - verts[b][ax]) / den for ax, (a, b, den) in sorted(sk.items())]
    return [tuple(w0 * P[i0][ax] + w1 * P[i1][ax] + w2 * P[i2][ax] + (dx, dy, dz)[ax] * m[ax] for ax in range(3))
            for i0, i1, i2, w0, w1, w2, dx, dy, dz in sid]


osat = {}
asset_pos, asset_d = [], {name: {} for name in units}  # juokseva assetin piste -> paikka; yksikkö -> {piste: siirto}
for nimi, rel in OSAT.items():
    sid, sk, pis, tris = lue_asset(os.path.join(assetit, rel))
    tarvitaan = {i for s in sid for i in s[:3]}
    lepo = sovita(sid, sk, verts)
    alku = len(asset_pos)
    asset_pos += lepo
    for name, d in units.items():
        if not tarvitaan & d.keys():
            continue
        P = {i: tuple(verts[i][ax] + d.get(i, (0.0, 0.0, 0.0))[ax] for ax in range(3)) for i in tarvitaan}
        for j, (a, b_) in enumerate(zip(lepo, sovita(sid, sk, P))):
            dd = tuple(b_[ax] - a[ax] for ax in range(3))
            if max(abs(x) for x in dd) > 5e-5:
                asset_d[name][alku + j] = dd
    osat[nimi] = (alku, pis, tris)
    print("  osa %s: %d pistettä (%d uv-pistettä), %d kolmiota" % (nimi, len(lepo), len(pis), len(tris)))

runko_d = {name: {i: v for i, v in d.items() if i < RUNKO} for name, d in units.items()}
used = sorted({i for d in runko_d.values() for i in d} | sisa)
k_of = {i: k for k, i in enumerate(used)}
for j in range(len(asset_pos)):
    k_of[ASSET + j] = len(used) + j
n_pist = len(used) + len(asset_pos)
assert n_pist < 65536
uv = [(vts[t][0], 1.0 - vts[t][1], k_of[i]) for i in used if i < RUNKO for t in sorted(vt_of.get(i, ()))]

b = bytearray(b"ILM3")
b += struct.pack("<III", n_pist, len(uv), len(units))
for i in used:
    b += struct.pack("<Ifff", i, *verts[i])
for j, pp in enumerate(asset_pos):
    b += struct.pack("<Ifff", ASSET + j, *pp)
for u, v, k in uv:
    b += struct.pack("<ffI", u, v, k)
for name in units:
    d = dict(runko_d[name])
    d.update({ASSET + j: v for j, v in asset_d[name].items()})
    n = name.encode()
    b += struct.pack("<B", len(n)) + n + struct.pack("<I", len(d))
    for i in sorted(d):
        b += struct.pack("<Hhhh", k_of[i], *(round(x * 1000) for x in d[i]))
b += struct.pack("<I", len(sisa))
for i in sorted(sisa):
    b += struct.pack("<H", k_of[i])
b += struct.pack("<I", len(osat))
for name, (alku, pis, tris) in osat.items():
    n = name.encode()
    b += struct.pack("<B", len(n)) + n + struct.pack("<I", len(pis))
    for v, uu, vv in pis:
        b += struct.pack("<Hff", k_of[ASSET + alku + v], uu, vv)
    b += struct.pack("<I", len(tris))
    for t in tris:
        b += struct.pack("<HHH", *t)
print("  suun sisäpinta: %d pistettä" % len(sisa))
open(out, "wb").write(b)
print("ilmeet: %d yksikköä, %d pistettä (runko %d, hampaat ja kieli %d), %d uv-riviä, %d tavua -> %s" % (
    len(units), n_pist, len(used), len(asset_pos), len(uv), len(b), os.path.normpath(out)))
for name in units:
    d = list(runko_d[name].values())
    m = max(d, key=lambda t: t[0] ** 2 + t[1] ** 2 + t[2] ** 2)
    print("  %-30s %5d rungon pistettä, suurin siirto %5.1f mm, hampaiden ja kielen pisteitä %d" % (
        name, len(d), (m[0] ** 2 + m[1] ** 2 + m[2] ** 2) ** 0.5 * 100, len(asset_d[name])))
