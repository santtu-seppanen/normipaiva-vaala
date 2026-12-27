#!/usr/bin/env python3
"""Tarkistaa, että vientipaketissa (.pck) ovat kaikki pelin datatiedostot.

Godot vie itse vain resurssit (skriptit, kuvat, äänet, json). Omat .bin-tiedostot (maastot, puut, ilmeet) tulevat mukaan vain,
jos export_presets.cfg:n include_filter mainitsee ne. Kajaanin ja rallin .bin-tiedostot puuttuivat paketeista 25.12.2026 asti,
eikä mikään testi huomannut sitä, koska testit ajetaan projektikansiosta (V-842).

Windows- ja Mac-paketit tarkistetaan asetuksista: niiden include_filterin pitää olla sama kuin tarkistetun selainpaketin.

Selaimen kokeiluversiosta (#526) puuttuvat tarkoituksella Vaalan, Kajaanin ja retkien tiedostot: ne, jotka vain Web-asetuksen
exclude_filter jättää pois. Puudatan tilalla pitää olla valmiit puut (LEIVOTTU). Niihin ei saa viitata preload:lla, koska silloin skripti ei käänny selaimessa.

Käyttö (repon juuressa): python3 tools/testit/vientipaketti.py <paketti.pck>
  paketti ilman vientipohjia: godot --headless --path . --export-pack Web <paketti.pck>
Paluuarvo 1 ja rivit PUUTTUU, jos jokin puuttuu.
"""
import fnmatch
import os
import re
import struct
import sys

VAATII = re.compile(r'res://((?:assets|shaders)/[A-Za-z0-9_/.-]+\.(?:json|bin|ogv|mp3|ogg|wav|png|jpg|glb|gltf|woff2|gdshader))')


# Vanha hahmomalli (look "mpfb": false) on vain testien vertailukohta: sen verkot ja tekstuurit jätetään paketista (V-182).
VAIN_TESTIT = re.compile(r'^assets/characters/(?:Superhero_|T_|hair/)')


def sisallys(polku):
    """Paketin tiedostot ja koot (.pck, pakettimuodot 2–4)."""
    f = open(polku, 'rb')
    tunnus, versio = struct.unpack('<4sI', f.read(8))
    if tunnus != b'GDPC' or versio < 2:
        sys.exit('tuntematon pakettimuoto %s %d' % (tunnus, versio))
    f.read(12 + 12)  # Godotin versio, liput ja tiedostojen alku
    if versio >= 3:
        hakemisto, = struct.unpack('<Q', f.read(8))
        f.seek(hakemisto)
    else:
        f.read(64)
    out = {}
    for _ in range(struct.unpack('<I', f.read(4))[0]):
        pituus, = struct.unpack('<I', f.read(4))
        nimi = f.read(pituus).rstrip(b'\0').decode()
        _paikka, koko = struct.unpack('<QQ', f.read(16))
        f.read(20)
        out[nimi.replace('res://', '', 1)] = koko
    return out


def tarvitaan():
    """Polut, joihin pelin koodi viittaa ja jotka ovat levyllä, sekä kaikki .bin-datat (glTF-mallien omat .bin:it eivät: ne
    on muunnettu mallin tuonnissa)."""
    out = set()
    for juuri in ('scripts', 'shaders'):
        for kansio, _, nimet in os.walk(juuri):
            for n in nimet:
                if n.endswith(('.gd', '.gdshader', '.gdshaderinc')):
                    with open(os.path.join(kansio, n), encoding='utf-8') as f:
                        out.update(p for p in VAATII.findall(f.read()) if os.path.exists(p) and not VAIN_TESTIT.match(p))
    for kansio, _, nimet in os.walk('assets'):
        for n in nimet:
            if n.endswith('.bin') and n[:-4] + '.gltf' not in nimet:
                out.add(os.path.join(kansio, n).replace(os.sep, '/'))
    return out


# Raskaat raakadatat, joiden sijaan selainpaketissa on valmis tulos (tools/selain_valimuistit.gd).
LEIVOTTU = {'assets/mokki/puut.bin': 'valmis_valimuisti/puut_mokki.res.zst',
            'assets/vaala/neittava/puut.bin': 'valmis_valimuisti/puut_neittava.res.zst'}


def suodattimet():
    """Pakettien include_filterit ilman leivottuja välimuisteja, jotka ovat vain selainpaketissa."""
    with open('export_presets.cfg', encoding='utf-8') as f:
        return [s.replace(', valmis_valimuisti/*.zst', '') for s in re.findall(r'^include_filter="(.*)"$', f.read(), re.M)]


def kokeilusta_pois():
    """Kuviot, jotka jätetään pois vain selainpaketista."""
    with open('export_presets.cfg', encoding='utf-8') as f:
        osat = re.split(r'^\[preset\.\d+\]$', f.read(), flags=re.M)[1:]
    kuviot = {re.search(r'^name="(.*)"$', o, re.M).group(1):
              set(re.search(r'^exclude_filter="(.*)"$', o, re.M).group(1).split(', ')) for o in osat}
    return kuviot['Web'] - kuviot['Windows']


def preloadit(kuviot):
    """Skriptien preload-viittaukset tiedostoihin, jotka puuttuvat selainpaketista."""
    out = []
    for kansio, _, nimet in os.walk('scripts'):
        for n in (n for n in nimet if n.endswith('.gd')):
            with open(os.path.join(kansio, n), encoding='utf-8') as f:
                out += ['%s: %s' % (n, p) for p in re.findall(r'preload\("res://([^"]+)"', f.read())
                        if any(fnmatch.fnmatch(p, k) for k in kuviot)]
    return out


def main():
    on = sisallys(sys.argv[1])
    pois = kokeilusta_pois()
    vuotaa = [p for p in on if any(fnmatch.fnmatch(p, k) for k in pois)]
    for p in vuotaa:
        print('TURHAAN MUKANA %s' % p)
    preload = preloadit(pois)
    for p in preload:
        print('PRELOAD puuttuvaan tiedostoon %s' % p)
    puuttuu = [p for p in sorted(tarvitaan()) if not any(fnmatch.fnmatch(p, k) for k in pois) and not any(p + paate in on for paate in ('', '.import', '.remap'))]
    puuttuu += ['%s (eikä %s)' % (tulos, raaka) for raaka, tulos in LEIVOTTU.items() if raaka not in on and tulos not in on]
    for p in puuttuu:
        print('PUUTTUU %s' % p)
    print('vientipaketti: %d tiedostoa, %.0f Mt, puuttuu %d' % (len(on), sum(on.values()) / 1e6, len(puuttuu)))
    eri = len(set(suodattimet())) != 1
    if eri:
        print('ERI include_filter: export_presets.cfg:n kaikissa paketeissa pitää olla samat datatiedostot')
    sys.exit(1 if puuttuu or eri or vuotaa or preload else 0)


if __name__ == '__main__':
    main()
