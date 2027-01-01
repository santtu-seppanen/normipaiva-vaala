#!/usr/bin/env python3
"""Varjostimet ennakkoon: nauhoittaa viedystä selainversiosta, mitä varjostimia uuden pelin lataus kääntää, ja lisää sivulle
luettelon (varjostimet.bin) ja koodin (varjostimet.js), joka antaa ne selaimelle heti sivun auettua.

Käyttö (repon juuressa, muiden sivulle-työkalujen jälkeen): python3 tools/web/varjostimet_sivulle.py <web-kansio>
        [--valmis=<varjostimet.bin>: ei nauhoitusta] [--selain=<polku>] [--aikaraja=<s>]

Nauhoitus pelaa sivua päättömässä Chromessa (ohjelmistopiirto, n. 2 min) latauksen loppuun ja pihan ensimmäisiin ruutuihin.
Luettelossa on käännettävä lähdekoodi riveittäin (samat rivit kerran) ja pelin lähdekoodin tunniste, ja peli saa valmiin ohjelman
vain, kun sen oma lähdekoodi on täsmälleen sama. Vanhentunut luettelo ei siis riko mitään, vain hidastaa; siksi se tehdään joka viennissä.
"""
import functools
import gzip
import hashlib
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

KANSIO = os.path.dirname(os.path.abspath(__file__))
SELAIMET = ('google-chrome', 'google-chrome-stable', 'chromium', 'chromium-browser')
VALMIS = 'AJASTUS main: valikko ja aamu'  # main.gd _ready: viimeinen vaihe
LOPUKSI_S = 10  # pihan ensimmäiset ruudut latauksen jälkeen
KAYNNISTYS_S = 120  # tässä ajassa sivun pitää olla auennut (tavallisesti alle 10 s)
ALLE = 100  # tätä vähemmän ohjelmia = nauhoitus ei onnistunut
NAUHURI = r"""<script>
(function () {
	const P = WebGL2RenderingContext.prototype, C = HTMLCanvasElement.prototype, tunniste = window.varjostimet.tunniste;
	const lahteet = new Map(), numerot = new Map(), ohjelmat = [], jono = [];
	let asetukset = null;
	const posti = (minne, mita) => jono.push(fetch(minne, { method: 'POST', body: mita }));
	function ennen(f, fn) { const alku = P[f]; P[f] = function () { fn.apply(this, arguments); return alku.apply(this, arguments); }; }
	const kontekstiin = C.getContext;
	C.getContext = function (tyyppi, a) {
		const c = kontekstiin.apply(this, arguments);
		if (c && this.id === 'canvas' && tyyppi === 'webgl2') asetukset = c.getContextAttributes();
		return c;
	};
	const lahde = P.shaderSource;
	P.shaderSource = function (s, teksti) {
		lahde.call(this, s, teksti);
		const t = tunniste(teksti);
		// Kääntyvä teksti kysytään selaimelta: sivu vaihtaa osan tyhjiin (export_presets.cfg html/head_include).
		if (!numerot.has(t)) { numerot.set(t, numerot.size); posti('/lahde/' + numerot.get(t), JSON.stringify([t, this.getShaderSource(s)])); }
		lahteet.set(s, numerot.get(t));
	};
	ennen('attachShader', function (p, s) { p[this.getShaderParameter(s, this.SHADER_TYPE) === this.VERTEX_SHADER ? '_nv' : '_nf'] = lahteet.get(s); });
	ennen('transformFeedbackVaryings', (p, nimet, tapa) => { p._np = [nimet, tapa]; });
	ennen('linkProgram', (p) => ohjelmat.push(p._np ? [p._nv, p._nf, p._np] : [p._nv, p._nf]));
	const log = console.log;
	console.log = function (...a) {
		log.apply(console, a);
		const s = String(a[0]).trimEnd();
		if (s.includes('AJASTUS')) posti('/loki', s);
		if (s.includes('AJASTUS main: moottori ja skriptit')) setTimeout(aloita, 2000);
		if (s.includes('%s')) setTimeout(async () => { await Promise.all(jono); posti('/loppu', JSON.stringify({ asetukset, laatu: localStorage.getItem('normipaiva_laatu') || '1', ohjelmat })); }, %d);
	};
	// Valikon ylin nappi "Aloita peli" (kuten tools/testit/selainkaynnistys.py).
	function aloita() {
		const c = document.getElementById('canvas'), r = c.getBoundingClientRect(), k = Math.min(r.width / 1280, r.height / 720);
		const t = { bubbles: true, cancelable: true, clientX: r.left + r.width / 2, clientY: r.top + r.height / 2 + (343 - 360) * k };
		for (const x of ['mousemove', 'mousedown', 'mouseup']) c.dispatchEvent(new MouseEvent(x, Object.assign({ button: 0, buttons: x === 'mousedown' ? 1 : 0 }, t)));
	}
})();
</script>"""


def koodi(tunnus):
    with open(os.path.join(KANSIO, 'varjostimet.js'), encoding='utf-8') as f:
        js = f.read()
    if js.count('%s') != 1:
        sys.exit('varjostimet_sivulle: varjostimet.js: %%s %d kertaa' % js.count('%s'))
    return '<script id="varjostimet">\n' + js.replace('%s', tunnus) + '</script>\n'


def nauhoita(kansio, selain, aikaraja):
    """Pelaa sivua latauksen loppuun. Palauttaa (asetukset ja laatu, [(tunniste, lähdekoodi)], ohjelmat)."""
    lahteet, tulos, loppu = {}, {}, threading.Event()
    viimeinen = ['(ei yhtään vaihetta)']

    class Palvelin(http.server.SimpleHTTPRequestHandler):
        def do_GET(self):
            if self.path != '/nauhoitus.html':
                return super().do_GET()
            with open(os.path.join(kansio, 'index.html'), encoding='utf-8') as f:
                sivu, n = re.subn(r'"args":\[\]', '"args":["--","--ajastus"]', f.read())
            if n != 1 or sivu.count('</head>') != 1:
                viimeinen[0] = 'index.html: "args":[] %d kertaa, </head> %d kertaa' % (n, sivu.count('</head>'))
                loppu.set()
            data = sivu.replace('</head>', koodi('nauhoitus') + NAUHURI % (VALMIS, LOPUKSI_S * 1000) + '</head>').encode()
            self.send_response(200)
            self.send_header('Content-Type', 'text/html; charset=utf-8')
            self.send_header('Content-Length', str(len(data)))
            self.end_headers()
            self.wfile.write(data)

        def do_POST(self):
            data = self.rfile.read(int(self.headers['Content-Length']))
            if self.path.startswith('/lahde/'):
                lahteet[int(self.path[7:])] = json.loads(data)
            elif self.path == '/loki':
                viimeinen[0] = data.decode('utf-8', 'replace')[:100]
            self.send_response(204)
            self.end_headers()
            if self.path == '/loppu':
                tulos.update(json.loads(data))
                loppu.set()

        def log_message(self, *a):
            pass

    srv = http.server.ThreadingHTTPServer(('127.0.0.1', 0), functools.partial(Palvelin, directory=kansio))
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    profiili = tempfile.mkdtemp(prefix='varjostimet_')
    cmd = [selain, '--headless=new', '--user-data-dir=' + profiili, '--no-first-run', '--mute-audio', '--window-size=640,360',
           '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--autoplay-policy=no-user-gesture-required']
    if os.environ.get('CI') or os.geteuid() == 0:
        cmd.append('--no-sandbox')  # testikoneen nimiavaruudet on rajattu; sivu on oma
    osoite = 'http://127.0.0.1:%d/nauhoitus.html' % srv.server_address[1]
    alkutila, loppuu = viimeinen[0], time.monotonic() + aikaraja
    for yritys in range(2):
        p = subprocess.Popen(cmd + [osoite], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        # Testikoneen Chrome jäi kerran käynnistyessään jumiin (31.12.2026): ilman yhtään vaihetta se käynnistetään kerran uudelleen.
        if yritys == 0 and not loppu.wait(min(KAYNNISTYS_S, aikaraja)) and viimeinen[0] == alkutila and not lahteet:
            print('varjostimet_sivulle: sivu ei auennut %d s:ssa, selain uudelleen' % KAYNNISTYS_S, flush=True)
        else:
            loppu.wait(max(loppuu - time.monotonic(), 0))
        p.terminate()
        try:
            p.wait(10)
        except subprocess.TimeoutExpired:
            p.kill()
        if viimeinen[0] != alkutila or lahteet or loppu.is_set():
            break
    srv.shutdown()
    shutil.rmtree(profiili, ignore_errors=True)
    if len(tulos.get('ohjelmat', [])) < ALLE or not tulos.get('asetukset'):
        sys.exit('varjostimet_sivulle: nauhoitus ei onnistunut, viimeinen vaihe: ' + viimeinen[0])
    return {k: tulos[k] for k in ('asetukset', 'laatu')}, [lahteet[i] for i in range(len(lahteet))], tulos['ohjelmat']


def luettelo(tiedot, lahteet, ohjelmat):
    rivit, tekstit = {}, {}
    numero = [tekstit.setdefault(teksti, len(tekstit)) for _, teksti in lahteet]
    numeroina = [[rivit.setdefault(r, len(rivit)) for r in teksti.split('\n')] for teksti in tekstit]
    data = json.dumps({**tiedot, 'rivit': list(rivit), 'lahteet': numeroina, 'tunnisteet': [[t, n] for (t, _), n in zip(lahteet, numero)],
                       'ohjelmat': [[numero[o[0]], numero[o[1]]] + o[2:] for o in ohjelmat]}, separators=(',', ':'), ensure_ascii=False).encode()
    return gzip.compress(data, 9, mtime=0)


def lisaa(kansio, data):
    """Luettelo ja koodi viedyn sivun viereen."""
    with open(os.path.join(kansio, 'varjostimet.bin'), 'wb') as f:
        f.write(data)
    sivu = os.path.join(kansio, 'index.html')
    with open(sivu, encoding='utf-8') as f:
        html = f.read()
    if html.count('</head>') != 1 or 'id="varjostimet"' in html:
        sys.exit('varjostimet_sivulle: index.html: </head> %d kertaa, tai varjostimet on jo lisätty' % html.count('</head>'))
    with open(sivu, 'w', encoding='utf-8') as f:
        f.write(html.replace('</head>', koodi(hashlib.md5(data).hexdigest()[:10]) + '</head>'))


def main():
    kansio = next(a for a in sys.argv[1:] if not a.startswith('--'))
    opt = dict(a[2:].split('=', 1) for a in sys.argv[1:] if a.startswith('--') and '=' in a)
    if 'valmis' in opt:
        with open(opt['valmis'], 'rb') as f:
            data = f.read()
    else:
        selain = opt.get('selain') or next((s for s in SELAIMET if shutil.which(s)), None)
        if selain is None:
            sys.exit('varjostimet_sivulle: Chromea ei löydy')
        tiedot, lahteet, ohjelmat = nauhoita(kansio, selain, float(opt.get('aikaraja', 480)))
        data = luettelo(tiedot, lahteet, ohjelmat)
        print('varjostimet_sivulle: %d ohjelmaa, %d lähdekoodia' % (len(ohjelmat), len(lahteet)))
    lisaa(kansio, data)
    print('varjostimet_sivulle: %s/varjostimet.bin %.0f kt' % (kansio, len(data) / 1e3))
    return 0


if __name__ == '__main__':
    sys.exit(main())
