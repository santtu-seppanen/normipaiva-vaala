"""Vaalan ja Neittävän kattojen värit MML:n ortokuvasta -> assets/vaala/<yksi|neittava>/tie.json ("rc": [r, g, b], 0–1).

Sama menetelmä kuin Kajaanissa (tools/kartta/kajaani_katot.py): kallistuksen siirtymä reunasovituksella, siirretty pohja
1 m pienennettynä, luminanssin 20–80 % pikselien mediaani, utu pois ja valkotasapaino asfaltista. Kehys on mökin
karttakehys (origo Kaisuantie 62), jonka kaava on sama kuin Kajaanin, joten Kajaanin moduulit ajetaan origo vaihdettuna.

Aineisto: MML:n ortokuva 0,5 m (CC BY 4.0), vuosi 2010 (Vaalan vanhin värikuva Kapsissa, lähimpänä 90-lukua; seuraava
on 2025), lehdet R4334E ja R4333F (Vaala) ja R4333D (Neittävä):
  https://kartat.kapsi.fi/files/orto/etrs-tm35fin/mara_v_25000_50/2010/R43/10m/1/<lehti>.jp2
Talon korkeus siirtymää varten laserräystäästä (tools/vaala_katot.py, "ez") ja korkeusmallista.
Ajo: venv/bin/python tools/vaala_katot_varit.py --orto <kansio> --cache <välimuisti> [--kartta yksi] [--kuva tarkistus.png]
"""
import argparse
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "kartta"))
import kajaani as K  # noqa: E402
import kajaani_katot as KK  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LAT0, LON0 = 64.5054523, 26.6672225
SHEETS = ["R4334E", "R4333F", "R4333D"]
YEAR = "2010"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--orto", required=True)
    ap.add_argument("--cache", required=True, help="välimuisti, jossa dem/<lehti>.tif (vaala_bake.py --cache)")
    ap.add_argument("--kartta", default="yksi")
    ap.add_argument("--gamma", type=float, default=1.5)
    ap.add_argument("--kuva", help="tarkistuskuva: ortokuva, pohjat ja lasketut värit")
    ap.add_argument("--kuva-alue", nargs=4, type=float, default=[7700.0, -6150.0, 8300.0, -5550.0])
    a = ap.parse_args()
    K.LAT0, K.LON0 = LAT0, LON0  # kajaani_puut.local_to_tm ja K.Dem lukevat origon moduulista
    path = os.path.join(ROOT, "assets", "vaala", a.kartta, "tie.json")
    d = json.load(open(path, encoding="utf-8"))
    bl = [b for b in d["buildings"] if len(b["pts"]) >= 3]
    dem = K.Dem(os.path.join(a.cache, "dem"), [s for s in SHEETS + ["R4334C"]
                                               if os.path.exists(os.path.join(a.cache, "dem", s + ".tif"))])
    hts = {}
    for b in bl:
        g = min(dem.local(p[0], p[1]) for p in b["pts"])
        hts[b["id"]] = float(np.clip(b["ez"] - g if "ez" in b else (b.get("h") or 5.0), 2.0, 40.0))
    roads = [{"type": r.get("hw", ""), "w": float(r.get("w", 6.0)), "pts": r["pts"]} for r in d.get("side_roads", [])]
    orto = KK.Orto(a.orto, SHEETS, *KK.bbox_tm(bl, 40.0))
    orto.calibrate(roads, a.gamma)
    sh = orto.displacement(bl, hts)
    if sh:
        hs = np.array([hts[k] for k in sh])
        dd = np.hypot(*np.array(list(sh.values())).T) * orto.ps
        print("siirtymä: %d taloa, mediaani %s m (< 6 m / 6–12 m / > 12 m)" % (len(sh), " / ".join(
            "%.1f" % np.median(dd[m]) if m.any() else "-" for m in (hs < 6, (hs >= 6) & (hs <= 12), hs > 12))))
    n = 0
    cols, shifts = {}, {}
    for b in d["buildings"]:
        b.pop("rc", None)
        if len(b["pts"]) < 3:
            continue
        shifts[b["id"]] = sh.get(b["id"], (0.0, 0.0))
        c, _r = orto.roof(b["pts"], shifts[b["id"]])
        if c is not None:
            # 2010 ortokuvan varjot ja tumma sävy: alle 0,14:n luminanssi nostetaan sävyä säilyttäen (V-102)
            c = np.asarray(c, dtype=float)
            lum = float(0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2])
            if lum < 0.14:
                c = np.clip(c * (0.14 / max(lum, 0.02)) if lum > 0.02 else np.full(3, 0.14), 0.0, 1.0)
            b["rc"] = [round(float(v), 3) for v in c]  # 0–1 (kuten kajaani/katot.json)
            cols[str(b["id"])] = c
            n += 1
    d["katot_lahde"] = "MML ortokuva 0,5 m (CC BY 4.0), vuosi %s, lehdet %s (%s). Tehty: tools/vaala_katot_varit.py." % (
        YEAR, " ".join(orto.used), KK.MIRROR)
    raw = open(path, encoding="utf-8").read()
    open(path, "w", encoding="utf-8", newline="").write(
        json.dumps(d, ensure_ascii=False, separators=(",", ":")) + ("\n" if raw.endswith("\n") else ""))
    print("kattoväri %d / %d talolle -> %s" % (n, len(d["buildings"]), path))
    if a.kuva:
        KK.check_image(a.kuva, a.kuva_alue, orto, bl, cols, shifts, set())


if __name__ == "__main__":
    main()
