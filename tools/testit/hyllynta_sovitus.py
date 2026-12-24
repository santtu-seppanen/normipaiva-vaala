#!/usr/bin/env python3
"""Rintojen hyllynnän jousen arvojen sovitus (Elastic.JIGGLE rinta: iso_hz, iso_side).

Lukee tools/testit/hyllynta.tscn:n tallentamat radat (rata_<hahmo>_<liike>.csv: rintojen keskipiste maailmassa
1/60 s:n askelin) ja laskee saman jousen kuin Character._update_jiggle eri arvoilla. Tulostaa suurimman siirron
(mm: sivu, pysty, etu-taka) liikkeittäin, jotta arvot valitaan laskemalla eikä kokeilemalla pelissä.

Käyttö: python3 tools/testit/hyllynta_sovitus.py <ajokansio> <hahmo> <suurin siirto mm> [hz:side[:zeta[:hz_side]] ...]
Tuloste liikkeittäin: suhteellinen siirto (hyllyntä vartalon suhteen, sivu/pysty/etu-taka) ja näkyvä liike maailmassa
(ajopiste + siirto, puolet huipusta huippuun; suluissa jäykkä rinta). Yli 3 Hz:n ravistuksessa pehmeä jousi (ominaistaajuus
alle ravistuksen) kasvattaa suhteellista siirtoa mutta pienentää näkyvää liikettä: rinta jää paikalleen, kun vartalo
ravistaa alla.
Esim.:  python3 tools/testit/hyllynta_sovitus.py /tmp/ajot/hyllynta_2026... tanssija 34.5 3.5:0.35 3.1:0.6
"""
import csv
import math
import sys

DT = 1.0 / 60.0
ZETA = 0.12
LIIKKEET = ["ravistus", "kavely", "holkka", "juoksu"]


def aja(pts, hz, side, m, zeta=ZETA, hz_side=None):
    # Pysty- ja vaakasuunnalle oma jäykkyys (hz_side; None = sama kuin pysty), vaimennussuhde sama.
    ky = (2 * math.pi * hz) ** 2
    kh = (2 * math.pi * (hz_side or hz)) ** 2
    k = [kh, ky, kh]
    c = [2 * zeta * math.sqrt(kk) for kk in k]
    steps = 4  # ceil(DT / (1/240))
    x = [0.0, 0.0, 0.0]
    v = [0.0, 0.0, 0.0]
    vel0 = [0.0, 0.0, 0.0]
    out = []
    for i in range(1, len(pts)):
        vel = [(pts[i][a] - pts[i - 1][a]) / DT for a in range(3)]
        acc = [(vel[a] - vel0[a]) / DT for a in range(3)] if i > 1 else [0.0, 0.0, 0.0]
        n = math.sqrt(sum(a * a for a in acc))
        if n > 150.0:
            acc = [a * 150.0 / n for a in acc]
        vel0 = vel
        acc = [acc[0] * side, acc[1], acc[2] * side]
        h = DT / steps
        for _ in range(steps):
            for a in range(3):
                v[a] += (-k[a] * x[a] - c[a] * v[a] - acc[a]) * h
                x[a] += v[a] * h
        xl = math.sqrt(sum(a * a for a in x))
        if xl > 3 * m:
            x = [a * 3 * m / xl for a in x]
            v = [0.0, 0.0, 0.0]
            xl = 3 * m
        s = m * math.tanh(xl / m) / xl if xl > 0 else 0.0
        out.append([a * s * 1000.0 for a in x])
    return out


def puoliväli(arvot):
    return (max(arvot) - min(arvot)) / 2.0


def main():
    kansio, hahmo, m = sys.argv[1], sys.argv[2], float(sys.argv[3]) / 1000.0
    arvot = [tuple(float(t) for t in a.split(":")) for a in sys.argv[4:]] or [(3.5, 0.35)]
    print("%-22s" % "hz:side:zeta:hz_side" + "".join("%-40s" % l for l in LIIKKEET))
    print("%-22s" % "" + "".join("%-40s" % "suht. sivu/pysty/etu | näkyvä sivu/pysty" for _ in LIIKKEET))
    for arvo in arvot:
        hz, side = arvo[0], arvo[1]
        zeta = arvo[2] if len(arvo) > 2 else ZETA
        hz_side = arvo[3] if len(arvo) > 3 else None
        rivi = "%-22s" % ("%.2f:%.2f:%.2f:%.2f" % (hz, side, zeta, hz_side or hz))
        for l in LIIKKEET:
            rows = list(csv.DictReader(open("%s/rata_%s_%s.csv" % (kansio, hahmo, l))))
            rows = [r for r in rows if r["mitattu"] == "1"]
            pts = [(float(r["x"]), float(r["y"]), float(r["z"])) for r in rows]
            out = aja(pts, hz, side, m, zeta, hz_side)
            n0 = len(out) // 2  # alun asettuminen pois (jousi lähtee levosta kesken liikkeen)
            h = [max(abs(o[a]) for o in out[n0:]) for a in range(3)]
            # Näkyvä liike: rinnan keskikohdan rata maailmassa (ajopiste + jousen siirto), puolet huipusta huippuun (mm).
            # Vertailuna jäykkä rinta (pelkkä ajopiste) suluissa. Sivu = maailman x, kun hahmo katsoo +Z:aan.
            nak = [puoliväli([pts[i + 1][a] * 1000.0 + out[i][a] for i in range(n0, len(out))]) for a in (0, 1)]
            jay = [puoliväli([pts[i + 1][a] * 1000.0 for i in range(n0, len(out))]) for a in (0, 1)]
            rivi += "%-40s" % ("%.1f/%.1f/%.1f | %.1f/%.1f (%.1f/%.1f)" % (h[0], h[1], h[2], nak[0], nak[1], jay[0], jay[1]))
        print(rivi)


if __name__ == "__main__":
    main()
