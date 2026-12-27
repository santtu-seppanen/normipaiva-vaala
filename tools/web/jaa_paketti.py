#!/usr/bin/env python3
"""Jakaa viedyn selainpaketin kahtia: index.pck (alkulataus) ja loput.pck (haetaan taustalla pelin jo käynnistyttyä).

Selain lataa index.pck:n kokonaan ennen kuin peli käynnistyy. Suuri osa siitä (äänet, alkuvideo, myöhemmin tarvittavat
hahmot ja kuvat) ei ole tarpeen, ennen kuin maailma on rakennettu, joten ne siirretään omaan pakettiinsa. Sivulle lisätään
window.loput, jonka taustasäie (Worker) hakee paketin, ja scripts/loput.gd liittää sen peliin ennen kuin peli alkaa.

Käyttö (repon juuressa): python3 tools/web/jaa_paketti.py <web-kansio>
Paluuarvo 1, jos skripti lataa preload:lla tiedoston, joka jäisi loput.pck:hon (skripti ei silloin kääntyisi).
"""
import fnmatch
import hashlib
import os
import re
import struct
import sys

# Loppuihin menevät tiedostot (lähdepolut). Uuden pelin maailman rakennus ei saa avata näitä: CI:n selaintesti
# (tools/testit/selainkaynnistys.py) pidättää loput.pck:ta, kunnes maailma on rakennettu, ja huomaa puuttuvan tiedoston.
LOPUT = ['*.ogg', '*.mp3', '*.wav', '*.ogv', 'assets/potti/*', 'assets/porukka/sandels_*', 'assets/juomat/*',
         'assets/karhu_koppa.png', 'assets/pitsa_polaroidit.png', 'assets/characters/nahkaliivi_kuvio.png',
         'assets/characters/pentin_kuvio.png', 'assets/characters/mpfb/f_*.glb', 'assets/characters/mpfb/m_slim*.glb',
         'assets/characters/mpfb/tex/skin_f_*', 'assets/characters/mpfb/tex/skin_m_slim.jpg',
         'assets/characters/mpfb/tex/shoes04_*', 'assets/characters/mpfb/tex/shoes01_normal.jpg',
         'assets/characters/mpfb/tex/short04_diffuse.png']
# Poikkeukset: päävalikon tunnusmusiikki ja nappien äänet, ja naisten perusrunko (Tiina on mökin pihassa).
ALKU = ['assets/music/normipaiva.mp3', 'assets/sounds/nappi_*', 'assets/characters/mpfb/f_norm*',
        'assets/characters/mpfb/tex/skin_f_norm*', 'assets/characters/mpfb/tex/skin_f_old.jpg', 'assets/juomat/tolkki_kontio.png',
        'assets/juomat/tolkki_lapin_kuuma.png',
        # Silmukat, jotka solmut ottavat soittimeensa jo rakennettaessa (moottorit, laituri, pumppu, nuotio)
        *['assets/sounds/%s.ogg' % a for a in ('auto_ajo', 'auto_tyhja', 'auto_veto', 'mopo_ajo', 'mopo_tyhja', 'mopo_veto', 'bussi_tyhja',
                                               'leikkuri', 'leikkuri_kuorma', 'nuotio', 'pumppu', 'tausta_ranta_vene')]]

SIVULLE = """<script>
// Pelin loput tiedostot (tools/web/jaa_paketti.py, scripts/loput.gd). Säikeetön peli jumittaa sivun maailman rakennuksen
// ajaksi, joten haku on omassa säikeessään. Katkennut lataus yritetään uudelleen.
window.loput = { koko: %d, saatu: 0, tila: '', data: null,
	hae: function () {
		if (this.tila) return;
		this.tila = 'hakee';
		const koodi = 'onmessage = async function (e) {' +
			'for (let odota = 1000; ; odota = Math.min(odota * 2, 15000)) try {' +
			'const v = await fetch(e.data.url); if (!v.ok) throw v.status;' +
			'const data = new Uint8Array(e.data.koko), r = v.body.getReader(); let n = 0;' +
			'for (;;) { const p = await r.read(); if (p.done) break; data.set(p.value, n); n += p.value.length; postMessage(n); }' +
			'if (n !== data.length) throw n; postMessage(data.buffer, [data.buffer]); return;' +
			'} catch (x) { postMessage(0); await new Promise(function (r) { setTimeout(r, odota); }); } }';
		const w = new Worker(URL.createObjectURL(new Blob([koodi], { type: 'text/javascript' })));
		w.onmessage = function (e) {
			if (typeof e.data === 'number') { window.loput.saatu = e.data; return; }
			window.loput.data = e.data; window.loput.saatu = window.loput.koko; window.loput.tila = 'haettu'; w.terminate();
		};
		w.postMessage({ url: new URL('loput.pck?v=%s', location.href).href, koko: this.koko });
	},
	liita: function (polku) { engine.copyToFS(polku, this.data); this.data = null; this.tila = 'valmis'; }
};
</script>
"""


def osuu(polku, kuviot):
    return any(fnmatch.fnmatch(polku, k) for k in kuviot)


def lue(polku):
    """Paketin otsake ja tiedostot {polku: (alkutavu, koko, tiiviste ja liput)} (pakettimuodot 3 ja 4)."""
    with open(polku, 'rb') as f:
        otsake = f.read(104)
        tunnus, versio = struct.unpack('<4sI', otsake[:8])
        liput, alku, hakemisto = struct.unpack('<IQQ', otsake[20:40])
        if tunnus != b'GDPC' or versio not in (3, 4) or liput & 1:
            sys.exit('tuntematon pakettimuoto %s %d (liput %d)' % (tunnus, versio, liput))
        f.seek(hakemisto)
        out = {}
        for _ in range(struct.unpack('<I', f.read(4))[0]):
            pituus, = struct.unpack('<I', f.read(4))
            nimi = f.read(pituus).rstrip(b'\0').decode()
            paikka, koko = struct.unpack('<QQ', f.read(16))
            out[nimi] = (alku + paikka, koko, f.read(20))
    return otsake, out


def kirjoita(kohde, otsake, lahde, tiedostot):
    """Samat tiedostot samoilla tiivisteillä uuteen pakettiin: otsake, tiedostot 32 tavun rajoille ja hakemisto loppuun."""
    with open(lahde, 'rb') as f, open(kohde, 'wb') as g:
        alku = 128
        g.write(b'\0' * alku)
        rivit = []
        for nimi, (paikka, koko, loppu) in sorted(tiedostot.items()):
            f.seek(paikka)
            rivit.append((nimi, g.tell() - alku, koko, loppu))
            g.write(f.read(koko))
            g.write(b'\0' * (-g.tell() % 32))
        hakemisto = g.tell()
        g.write(struct.pack('<I', len(rivit)))
        for nimi, paikka, koko, loppu in rivit:
            n = nimi.encode()
            n += b'\0' * (-len(n) % 4)
            g.write(struct.pack('<I', len(n)) + n + struct.pack('<QQ', paikka, koko) + loppu)
        g.seek(0)
        g.write(otsake[:20] + struct.pack('<IQQ', struct.unpack('<I', otsake[20:24])[0] | 2, alku, hakemisto) + otsake[40:])


def lahteet(polku, tiedostot):
    """Paketin tiedosto -> lähdepolku: tuodun resurssin tiedosto (.godot/imported/...) kuuluu samaan pakettiin kuin sen
    .import, jotta ResourceLoader.exists on tosi vasta, kun koko resurssi on ladattavissa."""
    out = {n: n for n in tiedostot}
    with open(polku, 'rb') as f:
        for n, (paikka, koko, _) in tiedostot.items():
            if n.endswith(('.import', '.remap')):
                f.seek(paikka)
                out[n] = n.rsplit('.', 1)[0]
                for m in re.findall(r'path(?:\.\w+)?="(?:res://)?([^"]+)"', f.read(koko).decode('utf-8', 'replace')):
                    for ehdokas in (m, 'res://' + m):
                        if ehdokas in tiedostot:
                            out[ehdokas] = out[n]
    return {n: p.replace('res://', '', 1) for n, p in out.items()}


def preloadit():
    out = set()
    for kansio, _, nimet in os.walk('scripts'):
        for n in (n for n in nimet if n.endswith('.gd')):
            with open(os.path.join(kansio, n), encoding='utf-8') as f:
                out.update((n, p) for p in re.findall(r'preload\("res://([^"]+)"', f.read()))
    return out


def loppuihin(polku):
    return osuu(polku, LOPUT) and not osuu(polku, ALKU)


def main():
    kansio = sys.argv[1]
    viat = ['%s: %s' % (n, p) for n, p in sorted(preloadit()) if loppuihin(p)]
    for v in viat:
        print('PRELOAD loput.pck:n tiedostoon %s' % v)
    if viat:
        return 1
    pck, loput = os.path.join(kansio, 'index.pck'), os.path.join(kansio, 'loput.pck')
    otsake, kaikki = lue(pck)
    lahde = lahteet(pck, kaikki)
    myohemmin = {n: t for n, t in kaikki.items() if loppuihin(lahde[n])}
    kirjoita(loput, otsake, pck, myohemmin)
    kirjoita(pck + '.uusi', otsake, pck, {n: t for n, t in kaikki.items() if n not in myohemmin})
    os.replace(pck + '.uusi', pck)
    koko, koko2 = os.path.getsize(pck), os.path.getsize(loput)
    with open(loput, 'rb') as f:
        tiiviste = hashlib.md5(f.read()).hexdigest()[:10]
    sivu = os.path.join(kansio, 'index.html')
    with open(sivu, encoding='utf-8') as f:
        html = f.read()
    html, n = re.subn(r'"index\.pck":\d+', '"index.pck":%d' % koko, html)
    if n != 1 or html.count('</head>') != 1:
        sys.exit('index.html: "index.pck" %d kertaa, </head> %d kertaa' % (n, html.count('</head>')))
    with open(sivu, 'w', encoding='utf-8') as f:
        f.write(html.replace('</head>', SIVULLE % (koko2, tiiviste) + '</head>'))
    print('jaa_paketti: index.pck %d tiedostoa %.1f Mt, loput.pck %d tiedostoa %.1f Mt' % (len(kaikki) - len(myohemmin), koko / 1e6,
                                                                                         len(myohemmin), koko2 / 1e6))
    return 0


if __name__ == '__main__':
    sys.exit(main())
