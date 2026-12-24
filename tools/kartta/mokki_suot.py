"""Mökin kävelyalueen suot (assets/mokki/kartta.json) MML:n maastotietokannasta.

OSM:ssä mökin lähellä ei ole soita: lähin on 770 m kävelyalueen ulkopuolella. Maastotietokannassa (CC BY 4.0, lehti
R4333L) kävelyalueelle ulottuu kolme: avosuo Likasen rannalla (35411) sekä puustoiset suot (35412) järven länsipäässä ja
lammen ympärillä. Ne kirjoitetaan kohteiksi kind "bog", type "mml_35411" tai "mml_35412" karttakehyksessä (ks.
LUEMINUT.md), reunaviiva 1 m:n tarkkuudella harvennettuna. Uusi ajo korvaa vanhat mml_-suot, muut kohteet säilyvät.

    python tools/kartta/mokki_suot.py --valimuisti <kansio>
"""
import argparse
import json
import math
import os

import tarkka

PATH = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "mokki", "kartta.json")
LEHDET = ["R4333L"]
SUOT = (35411, 35412, 35421, 35422)  # avosuo ja puustoinen suo, helppo- ja vaikeakulkuinen
ZONES = [(0, 90, 210), (-370, 40, 260), (-680, 100, 240)]  # mokki.gd WALK_ZONES (karttakehys)


def harvenna(p, eps):
    """Douglas-Peucker avoimelle viivalle."""
    if len(p) < 3:
        return p
    a, b = p[0], p[-1]
    dx, dy = b[0] - a[0], b[1] - a[1]
    pit = math.hypot(dx, dy)
    d = [abs((q[0] - a[0]) * dy - (q[1] - a[1]) * dx) / pit if pit > 1e-6 else math.dist(q, a) for q in p]
    i = max(range(len(p)), key=lambda k: d[k])
    return harvenna(p[:i + 1], eps)[:-1] + harvenna(p[i:], eps) if d[i] > eps else [a, b]


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--valimuisti", required=True, help="lataus- ja purkukansio (maastotietokanta n. 60 Mt)")
    ap.add_argument("--out", default=PATH)
    a = ap.parse_args()
    d = json.load(open(PATH, encoding="utf-8"))
    d["features"] = [f for f in d["features"] if not str(f.get("type", "")).startswith("mml_")]
    n = 0
    for luokka, _t, renkaat, rec in tarkka.mtk(a.valimuisti, LEHDET, "m_p"):
        if luokka not in SUOT:
            continue
        x, z = tarkka.tm_to_frame([q[0] for q in renkaat[0]], [q[1] for q in renkaat[0]])
        ring = [(float(u), float(v)) for u, v in zip(x, z)]
        if min(math.hypot(p[0] - cx, p[1] - cz) - r for p in ring for cx, cz, r in ZONES) >= 0:
            continue
        h = len(ring) // 2
        ring = harvenna(ring[:h + 1], 1.0)[:-1] + harvenna(ring[h:], 1.0)
        d["features"].append({"kind": "bog", "name": "", "type": "mml_%d" % luokka, "id": str(rec.get("KOHDEOSO", "")),
                              "pts": [[round(u, 1), round(v, 1)] for u, v in ring]})
        n += 1
        print("suo %d: %d pistettä, reikiä %d" % (luokka, len(ring), len(renkaat) - 1))
    lisays = " Kävelyalueen suot: MML maastotietokanta (CC BY 4.0, lehti R4333L), tools/kartta/mokki_suot.py."
    if lisays not in d["source"]:
        d["source"] += lisays
    with open(a.out, "w", encoding="utf-8", newline="") as f:
        json.dump(d, f, ensure_ascii=False, separators=(",", ":"))
    print("%d suota -> %s" % (n, a.out))


if __name__ == "__main__":
    main()
