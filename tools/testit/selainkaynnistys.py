#!/usr/bin/env python3
"""Käynnistyykö selainversio oikeassa selaimessa (V-800)?

Käyttö: python3 tools/testit/selainkaynnistys.py <web-kansio> [--selain=<polku>] [--aikaraja=<s>]

Tarjoilee viedyn selainversion (build/web) paikallisesti, avaa sen päättömässä Chromessa (WebGL ohjelmistopiirrolla, ei
näytönohjainta) ja lukee konsolia. Sivu napsauttaa päävalikosta "Aloita peli" kuten pelaaja: sivun alkuvideo alkaa, maailma
rakentuu sen alla, ja peli alkaa videon loputtua (docs/kehitys.md "Selainversion lataus"). Jokaisen vaiheen kesto tulostuu
(--ajastus), samoin siinä käännettyjen varjostinohjelmien määrä ja niiden odotus (oma laskuri sivulla: ruutu voi seistä pelkän
käännöksen takia). Kunnossa, kun viimeinen vaihe (valikko) tulostuu ja video on toistunut loppuun. Vika: aikaraja (jumi kertoo
viimeisen vaiheen), skriptivirhe, moottorin kaatuminen, toistumatta jäänyt video, valikon biisi, joka ei soi tai jää
videon alle, tai varjostinluettelo (varjostimet.bin), joka ei osu. Säikeettömän selainversion jumit eivät näy työpöydällä: 8.–25.12.2026 lataus jäi ikuisesti vaiheeseen "Pyörä…".
"""
import functools
import http.server
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import threading
import time

VALMIS = 'AJASTUS main: valikko ja aamu'  # main.gd _ready: viimeinen vaihe
# Hiiren lukitus vaatii oikean painalluksen, jota testi ei voi antaa: ei vika.
VIKA = re.compile(r'SCRIPT ERROR|Aborted\(|RuntimeError|Uncaught(?!.*(Pointer ?Lock|user gesture))|out of memory|Unable to load', re.I)
SELAIMET = ('google-chrome', 'google-chrome-stable', 'chromium', 'chromium-browser',
            '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome')
# Varjostimien laskuri: ohjelmat ja aika, jonka peli odottaa käännöstä (linkProgram ja tilan kysely), edellisestä rivistä.
LASKURI = """<script>
(function () {
	const P = WebGL2RenderingContext.prototype; let n = 0, ms = 0, kaikki = 0;
	for (const f of ['compileShader', 'linkProgram', 'getProgramParameter', 'getShaderParameter']) {
		const alku = P[f];
		P[f] = function () {
			const t = performance.now(); const r = alku.apply(this, arguments); ms += performance.now() - t;
			if (f === 'linkProgram') { n++; kaikki++; }
			return r;
		};
	}
	const log = console.log;
	console.log = function (...a) {
		if (String(a[0]).includes('AJASTUS')) { a[0] = String(a[0]).trimEnd() + ' | varjostimia ' + n + ' (yht. ' + kaikki + '), käännös ' + Math.round(ms) + ' ms'; n = 0; ms = 0; }
		if (String(a[0]).includes('AJASTUS main: valikko ja aamu') && window.varjostimet) log('SELAIN varjostimet ' + JSON.stringify(window.varjostimet));
		log.apply(console, a);
		if (String(a[0]).includes('AJASTUS main: moottori ja skriptit')) setTimeout(aloita, 2000);  // valikko on ruudulla
	};
	// Valikon ylin nappi "Aloita peli" (menu.gd): suunnittelukoko 1280 x 720, nappi keskellä korkeudella 343.
	function aloita() {
		const c = document.getElementById('canvas'), r = c.getBoundingClientRect(), k = Math.min(r.width / 1280, r.height / 720);
		const t = { bubbles: true, cancelable: true, clientX: r.left + r.width / 2, clientY: r.top + r.height / 2 + (343 - 360) * k };
		for (const n of ['mousemove', 'mousedown', 'mouseup']) c.dispatchEvent(new MouseEvent(n, Object.assign({ button: 0, buttons: n === 'mousedown' ? 1 : 0 }, t)));
		biisi('valikossa'); log('SELAIN napsautus: Aloita peli');
	}
	// Valikon biisi (sivun_biisi.gd): soi valikossa ja loppuu ennen kuin video alkaa.
	function biisi(missa) {
		const b = window.biisi;
		log('SELAIN biisi ' + missa + ': ' + (b && !b.soitin.paused && (b.soi || b.vahvistin.gain.value > 0.01) ? 'soi' : 'hiljaa'));
	}
	let ed = '';
	setInterval(() => {
		const v = window.alkuvideo;
		if (v && v.tila !== ed) { ed = v.tila; log('SELAIN alkuvideo ' + ed + (v.video ? ' ' + v.video.currentTime.toFixed(1) + ' s' : '')); if (ed === 'soi') setTimeout(biisi, 500, 'videon alla'); }
	}, 100);
})();
</script>"""
PELIN_ARGUMENTIT = '"args":["--","--ajastus"]'
# loput.pck (tools/web/jaa_paketti.py) annetaan vasta, kun maailma on rakennettu: hitaalla yhteydellä käy samoin, ja
# alkulatauksesta puuttuva tiedosto tai ääni tulee esiin virheenä. Myös valmiin välimuistin pitää osua: puudataa ei ole
# paketissa, joten ohi menevä välimuisti jättäisi metsän pois.
MAAILMA = 'AJASTUS main: pyörä'
OSUMIA = 0.9  # näin suuri osa pelin varjostimista pitää olla sivun luettelossa (tools/web/varjostimet_sivulle.py)
PUUTTUVA = re.compile(r'Ääni vielä hakematta|No loader found|Failed loading resource|Cannot open file|resource file not found|välimuisti: \S+\s+OHI', re.I)
maailma_valmis = threading.Event()


class Palvelin(http.server.SimpleHTTPRequestHandler):
    def do_GET(self):
        if self.path.startswith('/loput.pck'):
            maailma_valmis.wait()
        if self.path.split('?')[0] != '/testi.html':
            return super().do_GET()
        with open(os.path.join(self.directory, 'index.html'), encoding='utf-8') as f:
            sivu, n = re.subn(r'"args":\[\]', PELIN_ARGUMENTIT, f.read())
        if n != 1:
            print('SELAIN VIKA index.html: "args":[] löytyi %d kertaa' % n, flush=True)
        # Ohjelmistopiirrolla Chrome ei kerro kääntävänsä rinnakkain, joten varjostinluettelo otetaan käyttöön silti.
        sivu = sivu.replace('<head>', '<head><script>window.varjostimet_aina = true;</script>', 1).replace('<body>', '<body>' + LASKURI, 1)
        data = sivu.encode()
        self.send_response(200)
        self.send_header('Content-Type', 'text/html; charset=utf-8')
        self.send_header('Content-Length', str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def log_message(self, *a):
        pass


def main():
    kansio = next(a for a in sys.argv[1:] if not a.startswith('--'))
    opt = dict(a[2:].split('=', 1) for a in sys.argv[1:] if a.startswith('--') and '=' in a)
    aikaraja = float(opt.get('aikaraja', 480))
    selain = opt.get('selain') or next((s for s in SELAIMET if shutil.which(s)), None)
    if selain is None:
        print('SELAIN ei tarkistettu: Chromea ei löydy')
        return 2
    srv = http.server.ThreadingHTTPServer(('127.0.0.1', 0), functools.partial(Palvelin, directory=kansio))
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    profiili = tempfile.mkdtemp(prefix='selain_')
    cmd = [selain, '--headless=new', '--user-data-dir=' + profiili, '--no-first-run', '--mute-audio', '--window-size=640,360',
           '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--enable-logging=stderr', '--v=0',
           '--autoplay-policy=no-user-gesture-required']  # testin napsautus ei ole selaimelle oikea painallus: video saa alkaa
    if os.environ.get('CI'):
        cmd.append('--no-sandbox')  # CI-koneen nimiavaruudet on rajattu; sivu on oma
    cmd.append('http://127.0.0.1:%d/testi.html' % srv.server_address[1])
    p = subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True, errors='replace')
    t0 = time.time()
    tila = {'tulos': 'aikaraja', 'viimeinen': '(ei yhtään vaihetta)'}
    puuttuvat = []
    video = ''
    ennakkoon = None
    threading.Timer(aikaraja, p.terminate).start()
    for rivi in p.stderr:
        if 'CONSOLE' not in rivi:
            continue
        teksti = rivi.split('CONSOLE', 1)[1].split('"', 1)[-1].rsplit('", source:', 1)[0].strip()
        print('%6.1f s  %s' % (time.time() - t0, teksti[:300]), flush=True)
        if 'AJASTUS' in teksti:
            tila['viimeinen'] = teksti[:60]
        if teksti.startswith('SELAIN alkuvideo'):
            video = teksti.split()[2]
        if teksti.startswith('SELAIN varjostimet '):
            ennakkoon = json.loads(teksti.split(' ', 2)[2].replace('\\"', '"'))
        if teksti in ('SELAIN biisi valikossa: hiljaa', 'SELAIN biisi videon alla: soi'):
            tila['tulos'] = 'virhe: ' + teksti
            break
        if MAAILMA in teksti:
            maailma_valmis.set()
        if PUUTTUVA.search(teksti):
            puuttuvat.append(teksti[:200])
        if VIKA.search(teksti):
            tila['tulos'] = 'virhe: ' + teksti[:200]
            break
        if VALMIS in teksti:
            if puuttuvat:
                tila['tulos'] = '%d tiedostoa puuttui alkulatauksesta (jaa_paketti.py ALKU, valmis_valimuisti)' % len(puuttuvat)
            elif ennakkoon and ennakkoon['osumat'] < OSUMIA * (ennakkoon['osumat'] + ennakkoon['ohi']):
                tila['tulos'] = 'peli sai vain osan varjostimista valmiina (varjostimet_sivulle.py): %s' % ennakkoon
            else:
                tila['tulos'] = 'ok' if video == 'loppui' else 'alkuvideo ei toistunut loppuun (tila "%s", alkuvideo_sivulle.py)' % video
            break
    p.terminate()
    try:
        p.wait(10)
    except subprocess.TimeoutExpired:
        p.kill()
    srv.shutdown()
    shutil.rmtree(profiili, ignore_errors=True)
    if tila['tulos'] == 'ok':
        print('SELAIN OK: peli latautui selaimessa %.0f s' % (time.time() - t0), flush=True)
    else:
        print('SELAIN VIKA %s, viimeinen vaihe: %s (%.0f s)' % (tila['tulos'], tila['viimeinen'], time.time() - t0), flush=True)
    os._exit(0 if tila['tulos'] == 'ok' else 1)  # ajastin ei jää odottamaan


if __name__ == '__main__':
    sys.exit(main())
