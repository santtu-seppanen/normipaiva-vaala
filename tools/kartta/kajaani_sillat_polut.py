"""Kahden sillan välisen polun penger (assets/kajaani/sillat.json "maa"), ilman laseraineistoa.

kajaani_sillat.py korjaa vain maaston solmut, joissa laserin maa on yli 3 m mallin yläpuolella. Sotkamontien vieressä
radan ja ohitustien ylittävien kävelysiltojen välinen polku (OSM 120533658) jäi siksi 2,5 m kuoppaan, vaikka molempien
siltojen kannet on mitattu laserista (153,15 ja 152,87 m). Tässä polku, jonka molemmat päät ovat laserkansien päissä,
nostetaan kansien väliselle suoralle: solmut (4 m ruudukko) polun leveydeltä ja yhden solmuvälin sen molemmin puolin.

Ajo kajaani_sillat.py:n jälkeen (toinen ajo ei muuta mitään): python3 tools/kartta/kajaani_sillat_polut.py
"""
import json, math, os, struct

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
SILLAT = os.path.join(ROOT, "assets/kajaani/sillat.json")
KUOPPA = 1.0  # m: polku korjataan, kun maasto sen keskilinjalla on jossain näin paljon kansien välisen suoran alla
EROT = 0.3  # m: näin paljon matalammalla olevat solmut nostetaan

kartta = json.load(open(os.path.join(ROOT, "assets/kajaani/kartta.json")))
sillat = json.load(open(SILLAT))
with open(os.path.join(ROOT, "assets/kajaani/maasto.bin"), "rb") as f:
    assert f.read(4) == b"KAJ1"
    nx, nz = struct.unpack("<II", f.read(8))
    x0, z0, solmu = struct.unpack("<fff", f.read(12))
    H = struct.unpack("<%df" % (nx * nz), f.read(nx * nz * 4))

paat = {}  # sillan pään solmu -> kannen korkeus laserista
for r in kartta["roads"]:
    k = sillat["kannet"].get(str(r["id"]))
    if int(r.get("bridge", 0)) == 1 and k:
        paat[tuple(r["pts"][0])] = k[0][1]
        paat[tuple(r["pts"][-1])] = k[-1][1]

maa = {(i, j): h for i, j, h in sillat["maa"]}
for r in kartta["roads"]:
    pts = [tuple(p) for p in r["pts"]]
    if int(r.get("bridge", 0)) == 1 or int(r.get("foot", 0)) != 1 or pts[0] not in paat or pts[-1] not in paat:
        continue
    pit = [math.dist(a, b) for a, b in zip(pts, pts[1:])]
    ya, yb, koko = paat[pts[0]], paat[pts[-1]], sum(pit)
    ehdot = []
    raja = float(r["w"]) / 2.0 + solmu
    for j in range(nz):
        z = z0 + j * solmu
        if not min(p[1] for p in pts) - raja <= z <= max(p[1] for p in pts) + raja:
            continue
        for i in range(nx):
            x = x0 + i * solmu
            if not min(p[0] for p in pts) - raja <= x <= max(p[0] for p in pts) + raja:
                continue
            paras, alku = None, 0.0
            for a, b, s in zip(pts, pts[1:], pit):
                t = ((x - a[0]) * (b[0] - a[0]) + (z - a[1]) * (b[1] - a[1])) / (s * s)
                if 0.0 <= t <= 1.0:  # vain polun kohdalla: sillan alle ei nosteta mitään
                    d = math.hypot(a[0] + (b[0] - a[0]) * t - x, a[1] + (b[1] - a[1]) * t - z)
                    if d <= raja and (paras is None or d < paras[0]):
                        paras = (d, alku + s * t)
                alku += s
            if paras is not None:
                y = round(ya + (yb - ya) * paras[1] / koko, 2)
                ehdot.append((paras[0], i, j, y, y - maa.get((i, j), H[j * nx + i])))
    kuoppa = max((e[4] for e in ehdot if e[0] <= solmu / 2.0), default=0.0)
    nosto = [e for e in ehdot if e[4] > EROT] if kuoppa > KUOPPA else []
    print("polku %d: %.0f m, %.2f -> %.2f m, syvin kohta %.2f m, %d/%d solmua nostettu" % (r["id"], koko, ya, yb, kuoppa,
          len(nosto), len(ehdot)))
    for d, i, j, y, ero in nosto:
        maa[(i, j)] = y
sillat["maa"] = [[i, j, h] for (i, j), h in sorted(maa.items())]
json.dump(sillat, open(SILLAT, "w"), separators=(",", ":"), ensure_ascii=False)
