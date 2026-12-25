#!/usr/bin/env python3
"""Korjaa kylttien fontit (assets/fontit/*.woff2) etäisyyskentälle. Godotin etäisyyskenttäfontti (scripts/kyltit.gd fontti) rikkoo merkin,
jonka ääriviivat menevät päällekkäin (Jostin e), kiertävät väärin päin (Libre Caslon Textin å) tai joissa on lähes nollan mittaisia
osia (Jostin ä, Archivo Blackin 5). Muoto ei muutu näkyvästi.

Ajo repon juuressa: pip install fonttools skia-pathops brotli && python3 tools/kyltti_fontit.py <alkuperäisten kansio>
Tarkistus: tools/testit/aja.sh tscn tools/testit/kyltit_fontit.tscn
"""
import array
import math
import sys

from fontTools.pens.areaPen import AreaPen
from fontTools.pens.pointInsidePen import PointInsidePen
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.reverseContourPen import ReverseContourPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont
from fontTools.ttLib.removeOverlaps import removeOverlaps
from fontTools.ttLib.tables._g_l_y_f import GlyphCoordinates

# fontti: (poista päällekkäisyydet, korjaa kierresuunnat, lyhyin osa em:n osana, merkit joista lyhyet osat poistetaan; None = kaikki)
FONTIT = {
    "funkis": (True, False, 0.007, None),
    "antiikva": (True, True, 0.0, ""),
    "lihava": (False, False, 0.004, "5"),
}


def aariviivat(gs, nimi):
    p = DecomposingRecordingPen(gs)
    gs[nimi].draw(p)
    osat, nyt = [], []
    for op, a in p.value:
        nyt.append((op, a))
        if op == "closePath":
            osat.append(nyt)
            nyt = []
    return osat


def piirra(osa, kyna):
    for op, a in osa:
        getattr(kyna, op)(*a)


def kierresuunnat(t):
    """Ulkoreuna myötäpäivään, reikä vastapäivään (reikä = piste parittoman monen muun ääriviivan sisällä)."""
    gs = t.getGlyphSet()
    for nimi in set(t.getBestCmap().values()):
        osat = aariviivat(gs, nimi)
        kaanna = []
        for i, o in enumerate(osat):
            ala = AreaPen(gs)
            piirra(o, ala)
            syv = 0
            for j, m in enumerate(osat):
                if j != i:
                    s = PointInsidePen(gs, o[0][1][0])
                    piirra(m, s)
                    syv += bool(s.getResult())
            kaanna.append((ala.value > 0) != (syv % 2 == 1) and abs(ala.value) > 1)
        if any(kaanna):
            k = TTGlyphPen(None)
            for o, v in zip(osat, kaanna):
                piirra(o, ReverseContourPen(k) if v else k)
            t["glyf"][nimi] = k.glyph()


def lyhyet_pois(t, raja, merkit):
    """Poistaa pisteen, joka on alle rajan päässä edellisestä (ensin ohjauspiste, käyrän päätepiste jää)."""
    glyf, cm, em = t["glyf"], t.getBestCmap(), t["head"].unitsPerEm
    for nimi in {n for c, n in cm.items() if merkit is None or chr(c) in merkit}:
        g = glyf[nimi]
        if g.isComposite() or g.numberOfContours < 1:
            continue
        uudet, liput, loput, alku = [], [], [], 0
        for loppu in g.endPtsOfContours:
            p = [(tuple(g.coordinates[i]), g.flags[i]) for i in range(alku, loppu + 1)]
            i = 0
            while i < len(p) and len(p) > 4:
                a, b = p[i], p[(i + 1) % len(p)]
                if math.dist(a[0], b[0]) < raja * em:
                    pois = i if (b[1] & 1) and not (a[1] & 1) else (i + 1) % len(p)
                    p.pop(pois)
                    i = max(i - 1, 0)
                else:
                    i += 1
            uudet += [q for q, _ in p]
            liput += [f for _, f in p]
            loput.append(len(uudet) - 1)
            alku = loppu + 1
        g.coordinates, g.flags, g.endPtsOfContours = GlyphCoordinates(uudet), array.array("B", liput), loput
        g.recalcBounds(glyf)


for fontti, (paallekkain, kierto, raja, merkit) in FONTIT.items():
    t = TTFont(f"{sys.argv[1]}/{fontti}.woff2")
    if paallekkain:
        removeOverlaps(t)
    if kierto:
        kierresuunnat(t)
    if raja > 0.0:
        lyhyet_pois(t, raja, merkit)
    t.flavor = "woff2"
    t.save(f"assets/fontit/{fontti}.woff2")
    print(fontti)
