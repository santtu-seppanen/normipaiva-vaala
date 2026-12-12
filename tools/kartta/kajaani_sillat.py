"""Kajaanin siltojen kannet ja siltojen välisten penkereiden maanpinta laserkeilauksesta (assets/kajaani/sillat.json).

MML:n automaattisessa luokittelussa sillan kansi on maaluokassa (2), joten kannen korkeus saadaan suoraan maapisteiden
mediaanista tien keskiviivalta (1,5 m kaista, 4 m välein). Korkeusmallissa (2 m) sillat on poistettu ja alla oleva maa
interpoloitu; Sotkamontien eritasoliittymässä myös siltojen välinen 5 m penger puuttuu mallista (malli 147 m, laser 153 m).
Siksi lisäksi korjataan maaston solmut (4 m ruudukko, kartta.json grid) silloista enintään KORJ_SADE m päässä, kun
laserin maa on yli KORJ_ERO m korkeammalla, solmu ei ole sillan kannen alla eikä vedessä.

Aikakausi: laser on vuodelta 2020; kaikki kolme radan ylittävää siltaa (Sotkamontie, kevyen liikenteen silta aseman
länsipuolella, Varistie) näkyvät jo Kajaanin 1987 ilmakuvassa samanlaisina.

Ajo (laser LUEMINUT.md vaihe 3): python3 tools/kartta/kajaani_sillat.py <laz-kansio>
"""
import glob, json, math, os, struct, sys
import numpy as np
import laspy
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from kartta import tm35

ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
LAT0, LON0, M = 64.2199934, 27.7385040, 111320.0
KAISTA = 1.5      # m keskiviivasta
VALI = 4.0        # kannen näyteväli
KORJ_SADE = 60.0  # m sillasta
PAA_SADE = 16.0   # m sillan päästä
PAA_ERO = 0.5     # m
KUOPPA = 2.0      # m: kannen näyte, jonka molemmin puolin on näin paljon korkeampi kansi, on maata kannen alla
KORJ_ERO = 3.0    # m (pienemmät erot ovat järven pohjaa ja 2020 maanrakennusta)

kartta = json.load(open(os.path.join(ROOT, "assets/kajaani/kartta.json")))
x0, z0, x1, z1 = -2600.0, -2200.0, 1600.0, 1400.0
e0, n0 = tm35(LAT0, LON0)


def terms(e, n):
    de, dn = (e - e0) / 1000.0, (n - n0) / 1000.0
    return [np.ones_like(de), de, dn, de * de, de * dn, dn * dn]


src, dst = [], []
for i in range(9):
    for j in range(9):
        x = x0 + (x1 - x0) * i / 8.0
        z = z0 + (z1 - z0) * j / 8.0
        e, n = tm35(LAT0 - z / M, LON0 + x / (math.cos(LAT0 * math.pi / 180.0) * M))
        src.append([float(t) for t in terms(np.float64(e), np.float64(n))])
        dst.append((x, z))
coef = np.linalg.lstsq(np.array(src), np.array(dst), rcond=None)[0]

sillat = [r for r in kartta["roads"] if int(r.get("bridge", 0)) == 1 and len(r["pts"]) >= 2]
polyt = [np.array(r["pts"], float) for r in sillat]
lo = np.min([p.min(0) for p in polyt], 0) - KORJ_SADE
hi = np.max([p.max(0) for p in polyt], 0) + KORJ_SADE

xs, zs, hs = [], [], []
for f in sorted(glob.glob(os.path.join(sys.argv[1], "*.laz"))):
    las = laspy.read(f)
    k = np.asarray(las.classification) == 2
    loc = np.stack(terms(np.asarray(las.x)[k], np.asarray(las.y)[k]), axis=1) @ coef
    m = (loc[:, 0] > lo[0]) & (loc[:, 0] < hi[0]) & (loc[:, 1] > lo[1]) & (loc[:, 1] < hi[1])
    xs.append(loc[m, 0]); zs.append(loc[m, 1]); hs.append(np.asarray(las.z)[k][m])
P = np.stack([np.concatenate(xs), np.concatenate(zs)], 1)
PH = np.concatenate(hs)
print("maapisteitä", len(PH))


def proj(poly, xy):
    """Etäisyys murtoviivaan ja kaarenpituus sen alusta."""
    best_d = np.full(len(xy), 1e9)
    best_s = np.zeros(len(xy))
    acc = 0.0
    for i in range(len(poly) - 1):
        a, b = poly[i], poly[i + 1]
        L = float(np.linalg.norm(b - a))
        if L < 1e-6:
            continue
        u = (b - a) / L
        q = xy - a
        s = np.clip(q @ u, 0, L)
        d = np.linalg.norm(q - np.outer(s, u), axis=1)
        m = d < best_d
        best_d[m] = d[m]
        best_s[m] = acc + s[m]
        acc += L
    return best_d, best_s, acc


kannet = {}
for r, poly in zip(sillat, polyt):
    bb0, bb1 = poly.min(0) - 5, poly.max(0) + 5
    m = (P[:, 0] > bb0[0]) & (P[:, 0] < bb1[0]) & (P[:, 1] > bb0[1]) & (P[:, 1] < bb1[1])
    d, s, L = proj(poly, P[m])
    ph = PH[m]
    prof = []
    n = max(1, int(round(L / VALI)))
    for k in range(n + 1):
        sk = L * k / n
        w = (d < KAISTA) & (np.abs(s - sk) < VALI * 0.6)
        if w.sum() >= 2:
            prof.append([round(sk, 1), round(float(np.median(ph[w])), 2)])
    # Kapealla sillalla laser osuu paikoin kannen alle maahan tai veteen (keskiviiva sivussa kannesta): näyte, jonka
    # molemmin puolin on yli KUOPPA m korkeampi näyte, ei ole kansi (kannessa ei ole kuoppia). Pudotetut korvataan
    # naapureiden välillä; jos kansi ja maa vuorottelevat (yli 4 vaihtoa), kansiprofiili hylätään (peli käyttää vanhaa suoraa kantta).
    pois = [any(q[1] > p[1] + KUOPPA for q in prof[:k]) and any(q[1] > p[1] + KUOPPA for q in prof[k + 1:])
            for k, p in enumerate(prof)]
    hyva = [p for p, x in zip(prof, pois) if not x]
    vaihdot = sum(1 for a, b in zip(pois, pois[1:]) if a != b)
    if vaihdot > 4 or not hyva or hyva[0] is not prof[0] or hyva[-1] is not prof[-1]:
        print("  hylätty: kansi ja maa vuorottelevat", sum(pois), "/", len(prof), "vaihtoja", vaihdot)
        hyva = []
    if len(hyva) >= 2:
        kannet[str(r["id"])] = hyva
    print(r["id"], r.get("name") or r["type"], "L %.0f" % L, "näytteitä", len(prof), "/", n + 1,
          "y %.1f..%.1f" % (min(p[1] for p in prof), max(p[1] for p in prof)) if prof else "")

# Maaston korjaus: kartan korkeusruudukon solmut (maasto.bin).
f = open(os.path.join(ROOT, "assets/kajaani/maasto.bin"), "rb")
assert f.read(4) == b"KAJ1"
nx, nz = struct.unpack("<II", f.read(8))
gx0, gz0, cell = struct.unpack("<fff", f.read(12))
H = np.frombuffer(f.read(nx * nz * 4), dtype="<f4").reshape(nz, nx)
f.read(nx * nz * 4)  # vedenpinta
CODES = np.frombuffer(f.read(nx * nz), dtype=np.uint8).reshape(nz, nx)
VESI = 4  # kajaani.gd enum
# Korjaus vain radan ylittävien siltojen ympäristöön (ja niiden lähellä oleviin siltoihin, Sotkamontien
# eritasoliittymä): muualla laserin ja mallin ero on myöhempää maanrakennusta (esim. Puutavarantien varsi).
def ylittaa_radan(poly):
    for rl in kartta["rails"]:
        q = np.array(rl["pts"], float)
        for i in range(len(poly) - 1):
            for j in range(len(q) - 1):
                a, b, c, e = poly[i], poly[i + 1], q[j], q[j + 1]
                den = (b[0] - a[0]) * (e[1] - c[1]) - (b[1] - a[1]) * (e[0] - c[0])
                if abs(den) < 1e-9:
                    continue
                t = ((c[0] - a[0]) * (e[1] - c[1]) - (c[1] - a[1]) * (e[0] - c[0])) / den
                u = ((c[0] - a[0]) * (b[1] - a[1]) - (c[1] - a[1]) * (b[0] - a[0])) / den
                if 0 <= t <= 1 and 0 <= u <= 1:
                    return True
    return False


rata = [poly for poly in polyt if ylittaa_radan(poly)]
lahella = [r for r, poly in zip(sillat, polyt)
           if any(proj(rp, poly)[0].min() < 150.0 for rp in rata)]
print("radan ylittäviä siltoja", len(rata), "korjattavia siltoja", len(lahella))
korj = []
for r in lahella:
    poly = np.array(r["pts"], float)
    i0 = max(0, int((poly[:, 0].min() - KORJ_SADE - gx0) / cell)); i1 = min(nx - 1, int((poly[:, 0].max() + KORJ_SADE - gx0) / cell) + 1)
    j0 = max(0, int((poly[:, 1].min() - KORJ_SADE - gz0) / cell)); j1 = min(nz - 1, int((poly[:, 1].max() + KORJ_SADE - gz0) / cell) + 1)
    for j in range(j0, j1 + 1):
        for i in range(i0, i1 + 1):
            korj.append((i, j))
for r in sillat:
    for e in (r["pts"][0], r["pts"][-1]):
        ci, cj = int(round((e[0] - gx0) / cell)), int(round((e[1] - gz0) / cell))
        for j in range(cj - 5, cj + 6):
            for i in range(ci - 5, ci + 6):
                if 0 <= i < nx and 0 <= j < nz:
                    korj.append((i, j))
korj = sorted(set(korj))
nodes = np.array([[gx0 + i * cell, gz0 + j * cell] for i, j in korj])
# Ei minkään sillan kannen alla (päiden ulkopuolella saa korjata). Sillan päiden lähellä (PAA_SADE m) pienempikin ero
# korjataan, ettei tie nouse kannelle portaana (mallissa sillan poisto ulottuu usein päiden yli).
alla = np.zeros(len(nodes), bool)
lahella_paata = np.zeros(len(nodes), bool)
for r, poly in zip(sillat, polyt):
    d, s_, L = proj(poly, nodes)
    alla |= (d < float(r["w"]) / 2.0 + 3.0) & (s_ > cell) & (s_ < L - cell)
for r in sillat:
    for e in (r["pts"][0], r["pts"][-1]):
        lahella_paata |= np.linalg.norm(nodes - np.array(e, float), axis=1) < PAA_SADE
# Laserin maa solmussa: mediaani 2,5 m säteellä.
from scipy.spatial import cKDTree
tree = cKDTree(P)
out = []
for (i, j), nd, a, lp in zip(korj, nodes, alla, lahella_paata):
    vesi = CODES[j, i] == VESI if lp else (CODES[max(0, j - 1):j + 2, max(0, i - 1):i + 2] == VESI).any()
    if a or vesi:
        continue
    idx = tree.query_ball_point(nd, 2.5)
    if len(idx) < 4:
        continue
    y = float(np.median(PH[idx]))
    if y - float(H[j, i]) > (PAA_ERO if lp else KORJ_ERO):
        out.append([i, j, round(y, 2)])
print("maaston korjattuja solmuja", len(out))
for i, j, y in out:
    print("  korj (%.0f, %.0f) %.1f -> %.1f" % (gx0 + i * cell, gz0 + j * cell, H[j, i], y))
json.dump({"lahde": "MML laserkeilaus 2020 (CC BY 4.0), tools/kartta/kajaani_sillat.py", "kannet": kannet, "maa": out},
          open(os.path.join(ROOT, "assets/kajaani/sillat.json"), "w"), separators=(",", ":"))
