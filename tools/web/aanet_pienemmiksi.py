#!/usr/bin/env python3
"""Pakkaa pelin äänet tiiviimmin selainversiota varten (CI:n pages.yml ennen tuontia; kirjoittaa tiedostojen päälle).

Selain lataa kaikki äänet ennen pelin alkua, joten niiden koko on suoraan latausaikaa. Työpöytäpaketteihin jäävät
alkuperäiset. Näytteenottotaajuus ja kanavat säilyvät: silmukoiden pituus ei saa muuttua. Tiedosto vaihdetaan vain, jos se
pienenee vähintään 15 % ja kesto on sama.

Käyttö (repon kopiossa, ei työkansiossa): python3 tools/web/aanet_pienemmiksi.py <projektin kansio>
"""
import json
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

RAJA = {('vorbis', 2): 130, ('vorbis', 1): 80, ('mp3', 2): 128, ('mp3', 1): 64}  # kbit/s: tätä pienemmät jätetään
ASETUS = {('vorbis', 2): ['-c:a', 'libvorbis', '-q:a', '2.5'], ('vorbis', 1): ['-c:a', 'libvorbis', '-q:a', '2.5'],
          ('mp3', 2): ['-c:a', 'libmp3lame', '-b:a', '112k'], ('mp3', 1): ['-c:a', 'libmp3lame', '-b:a', '56k']}
KESTO_ERO = 0.06  # s: mp3-kehys on 26 ms


def tiedot(polku):
    r = subprocess.run(['ffprobe', '-v', 'error', '-select_streams', 'a:0', '-show_entries',
                        'stream=codec_name,channels,sample_rate,duration', '-of', 'json', polku], capture_output=True, text=True)
    s = json.loads(r.stdout)['streams'][0]
    return s['codec_name'], int(s['channels']), int(s['sample_rate']), float(s['duration'])


def pakkaa(polku):
    ennen = os.path.getsize(polku)
    codec, kanavia, taajuus, kesto = tiedot(polku)
    avain = (codec, kanavia)
    if avain not in RAJA or ennen * 8 / kesto / 1000 < RAJA[avain]:
        return ennen, ennen, None
    uusi = polku + '.uusi' + os.path.splitext(polku)[1]
    r = subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', polku, '-map', '0:a:0', '-map_metadata', '-1', '-ar', str(taajuus),
                        '-ac', str(kanavia), *ASETUS[avain], uusi], capture_output=True, text=True)
    vika = r.stderr.strip()[:200] if r.returncode else None
    if vika is None:
        ero = abs(tiedot(uusi)[3] - kesto)
        if ero > (KESTO_ERO if codec == 'mp3' else 0.001):
            vika = 'kesto muuttui %.3f s' % ero
    jalkeen = os.path.getsize(uusi) if vika is None else ennen
    if vika is None and jalkeen < ennen * 0.85:
        os.replace(uusi, polku)
        return ennen, jalkeen, None
    if os.path.exists(uusi):
        os.remove(uusi)
    return ennen, ennen, vika and '%s: %s' % (polku, vika)


def main():
    polut = [os.path.join(k, n) for k, _, nimet in os.walk(os.path.join(sys.argv[1], 'assets')) for n in nimet if n.endswith(('.ogg', '.mp3'))]
    with ThreadPoolExecutor(os.cpu_count()) as ex:
        tulos = list(ex.map(pakkaa, polut))
    viat = [t[2] for t in tulos if t[2]]
    for v in viat:
        print("AANI %s (alkuperäinen jäi)" % v)
    print('aanet_pienemmiksi: %d tiedostoa, %d pienennettyä, %.1f Mt -> %.1f Mt' % (
        len(polut), sum(t[1] < t[0] for t in tulos), sum(t[0] for t in tulos) / 1e6, sum(t[1] for t in tulos) / 1e6))
    return 1 if len(viat) > len(polut) // 20 else 0


if __name__ == '__main__':
    sys.exit(main())
