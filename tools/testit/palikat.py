#!/usr/bin/env python3
"""Etsii mallit, jotka on tehty pelkistä perusmuodoista (laatikko, lieriö, pallo): funktiot, joissa on vähintään --osia perusmuotoa
eikä yhtään tarkkaa muotoa (sorvaus, viistottu levy, letku, loft, oma verkko tai varjostin, glb). Tulos on mallikatsaus.gd:n lista.
Ajo: python3 tools/testit/palikat.py [--osia=3] [--seka] > lista.txt; rivi: skripti funktio rivi osia.
--seka = funktiot, joissa on sekä perusmuotoja että tarkkoja muotoja (yksikin hyvä osa piilotti ennen muut: Korpi-Kallen keitin). Yhden
osan esineet (istumapölkky) löytyvät vain --osia=1:llä tai kuvaamalla paikat pelissä läheltä (docs/kehitys.md)."""
import glob
import os
import re
import sys

PERUS = re.compile(r'\b(?:B|Build)\.(?:boxm|cyl|sphere|capsule|box|solid|tube)\(|\b(?:Box|Cylinder|Sphere|Capsule|Prism|Torus)Mesh\.new\(')
TARKKA = re.compile(r'\b(?:sorvi|levy|letku|pehmuste|loft|soikio|kaari|kayra|johtoverkko|pyorista|kentta|SurfaceTool|ArrayMesh|shader_mat|'
                    r'ShaderMaterial|lathe|verkko|pursota)\b|\.(?:glb|gltf|obj)"')
JUURI = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')


def funktiot(polku):
    nimi, alku, runko = None, 0, []
    for i, r in enumerate(open(polku, encoding='utf-8').read().split('\n') + ['func _loppu():']):
        m = re.match(r'(?:static )?func (\w+)', r)
        if m:
            if nimi:
                yield nimi, alku, '\n'.join(x for x in runko if not x.strip().startswith('#'))
            nimi, alku, runko = m.group(1), i + 1, []
        runko.append(r)


def main():
    osia = next((int(a.split('=')[1]) for a in sys.argv if a.startswith('--osia=')), 3)
    for p in sorted(glob.glob(os.path.join(JUURI, 'scripts', '**', '*.gd'), recursive=True)):
        for nimi, rivi, t in funktiot(p):
            n = len(PERUS.findall(t))
            if n >= osia and bool(TARKKA.search(t)) == ('--seka' in sys.argv):
                print(os.path.relpath(p, os.path.join(JUURI, 'scripts'))[:-3], nimi, rivi, n)


if __name__ == '__main__':
    main()
