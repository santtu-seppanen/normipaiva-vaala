#!/usr/bin/env python3
"""Jumittaako selainversio kesken pelin? Pelaa vietyä peliä oikeassa selaimessa ajurin mukaan ja tulostaa ruutujen kestot.

Käyttö: python3 tools/testit/selain_mittaus.py <web-kansio | https-osoite/> [--ajuri=tools/testit/selain_ajuri_jarvi.gd]
        [--piirto=swiftshader|d3d11-warp|d3d11|...] [--selain=<polku, myös firefox>] [--aikaraja=<s>] [--korvaa=<res-polku>=<tiedosto>]
        [--kuvat=<kansio ajurin lähettämille kuville>] [--varjostimet=<varjostimet.bin, jota sivulla ei vielä ole>]

Tekee pelistä väliaikaisen kopion, jossa ajuri (GDScript, extends Node) lisätään puuhun, kun loput.pck on liitetty. Sivu
napsauttaa "Aloita peli" kuten pelaaja. Rivin alussa on aika sivun avaamisesta. Ajuri tulostaa rivejä "MITTA ...", ja sivu lisää niihin, montako varjostinohjelmaa
rivin aikana käännettiin ja kauanko peli odotti niitä. "MITTA LOPPU" päättää ajon. Raja: yksi ruutu yli JUMI_MS on vika
(Chrome näyttää "Sivu ei vastaa", kun sivu ei ole vastannut noin 15 sekuntiin). Windowsin selaimet piirtävät Direct3D:llä,
ja sen kääntäjä on paljon hitaampi kuin täällä: aja Windowsissa --piirto=d3d11-warp (.github/workflows/selain_windows.yml).
"""
import base64
import functools
import glob
import hashlib
import http.server
import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import threading
import time
import urllib.error
import urllib.request

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'web'))
import jaa_paketti  # noqa: E402
import varjostimet_sivulle  # noqa: E402

JUURI = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
TIEDOSTOT = ('index.html', 'index.js', 'index.wasm', 'index.pck', 'loput.pck')
JUMI_MS = 5000
SELAIMET = ('google-chrome', 'google-chrome-stable', 'chromium', 'chromium-browser', '/opt/pw-browsers/chromium',
            r'C:\Program Files\Google\Chrome\Application\chrome.exe', '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome')
# Firefox: WebGL myös ilman näytönohjainta, video saa alkaa ilman painallusta, ei aloitussivuja.
FIREFOX = {'network.proxy.type': '0', 'webgl.force-enabled': 'true', 'webgl.forbid-software': 'false', 'webgl.angle.force-warp': 'true',
           'media.autoplay.default': '0', 'dom.max_script_run_time': '0',
           'browser.shell.checkDefaultBrowser': 'false', 'datareporting.policy.dataSubmissionEnabled': 'false',
           'browser.aboutwelcome.enabled': 'false', 'app.update.enabled': 'false'}
LIITOS = '\t\t\t_odottaa = false\n\t\t\treturn\n'
AJURI = ('\t\t\t_odottaa = false\n\t\t\tpuu.root.add_child.call_deferred((load("res://selain_ajuri.gd") as GDScript).new())\n'
         '\t\t\treturn\n')
SIVULLE = r"""<script>
(function () {
	const P = WebGL2RenderingContext.prototype, log = console.log;
	let n = 0, ms = 0, uudet = [];
	const ryhmat = {};  // koko ajo: [ohjelmia, odotus ms] ryhmittäin
	const lahteet = new Map();
	const laheta = (s) => fetch('/loki', { method: 'POST', body: (performance.now() / 1000).toFixed(1) + ' s  ' + s });
	function vali(f, fn) { const alku = P[f]; P[f] = function () { const t = performance.now(), r = alku.apply(this, arguments); fn(performance.now() - t, arguments, this); return r; }; }
	vali('shaderSource', (d, a) => lahteet.set(a[0], a[1]));
	vali('attachShader', (d, a) => (a[0]._osat = a[0]._osat || []).push(a[1]));
	for (const f of ['compileShader', 'getShaderParameter']) vali(f, (d, a) => { ms += d; a[0]._ms = (a[0]._ms || 0) + d; });
	vali('getProgramParameter', (d, a) => { ms += d; if (a[0]._ryhma) a[0]._ryhma[1] += d; if (d > 1000) laheta('HIDAS varjostin ' + Math.round(d) + ' ms: ' + a[0]._nimi); });
	vali('linkProgram', (d, a) => {
		n++; ms += d;
		const s = (a[0]._osat || []).map((x) => lahteet.get(x) || '').join('');
		const versio = [...new Set(s.match(/^#define (?!DISABLE_LIGHTMAP)(DISABLE|USE|BASE|ADDITIVE|MODE|LIGHT|SHADOW)[A-Z0-9_]*/gm) || [])].map((x) => x.slice(8));
		a[0]._nimi = [...new Set(s.match(/\bm_[a-z0-9_]+/g) || [])].slice(0, 4).join(' ') + '  [' + versio.join(' ') + ']';
		uudet.push(a[0]._nimi);
		const r = /#define BASE_PASS/.test(s) && !/#define DISABLE_LIGHTMAP/.test(s) ? 'oletusversiot (ei piirretä)' : !/#define (BASE_PASS|ADDITIVE_)/.test(s) ? 'muut'
			: /#define MODE_RENDER_DEPTH/.test(s) ? 'syvyys ja varjot' : 'pinnat';
		a[0]._ryhma = ryhmat[r] = ryhmat[r] || [0, 0];
		a[0]._ryhma[0]++; a[0]._ryhma[1] += d + (a[0]._osat || []).reduce((x, y) => x + (y._ms || 0), 0);
	});
	for (const f of ['readPixels', 'getBufferSubData', 'clientWaitSync', 'texImage2D', 'texStorage3D', 'bufferData'])
		vali(f, (d) => { if (d > 300) laheta('HIDAS ' + f + ' ' + Math.round(d) + ' ms'); });
	function kirjaa(s) {
		if (s.includes('MITTA LOPPU')) for (const r in ryhmat) laheta('RYHMÄ ' + r + ': ' + ryhmat[r][0] + ' ohjelmaa, ' + Math.round(ryhmat[r][1]) + ' ms');
		if (/MITTA/.test(s)) { for (const u of uudet) laheta('   uusi varjostin: ' + u); laheta(s + ' | varjostimia ' + n + ', ' + Math.round(ms) + ' ms'); n = 0; ms = 0; uudet = []; }
		else if (/AJASTUS (main|ruutu)/.test(s)) laheta(s + ' | varjostimia ' + n + ', ' + Math.round(ms) + ' ms');
		else if (/SCRIPT ERROR|Aborted\(|RuntimeError|out of memory|CONTEXT_LOST/i.test(s)) laheta('VIRHE ' + s.slice(0, 400));
		if (s.includes('AJASTUS main: moottori ja skriptit')) {
			const g = document.createElement('canvas').getContext('webgl2'), e = g && g.getExtension('WEBGL_debug_renderer_info');
			laheta('PIIRTO ' + (e ? g.getParameter(e.UNMASKED_RENDERER_WEBGL) : 'ei tiedossa'));
			setTimeout(aloita, 2000);
		}
	}
	for (const k of ['log', 'error', 'warn']) { const alku = console[k]; console[k] = function (...a) { alku.apply(console, a); kirjaa(String(a[0]).trimEnd()); }; }
	addEventListener('error', (e) => kirjaa('RuntimeError ' + e.message));
	// Valikon ylin nappi "Aloita peli" (kuten selainkaynnistys.py).
	function aloita() {
		const c = document.getElementById('canvas'), r = c.getBoundingClientRect(), k = Math.min(r.width / 1280, r.height / 720);
		const t = { bubbles: true, cancelable: true, clientX: r.left + r.width / 2, clientY: r.top + r.height / 2 + (343 - 360) * k };
		for (const x of ['mousemove', 'mousedown', 'mouseup']) c.dispatchEvent(new MouseEvent(x, Object.assign({ button: 0, buttons: x === 'mousedown' ? 1 : 0 }, t)));
		laheta('napsautus: Aloita peli');
	}
})();
</script>"""


def valmistele(lahde, kohde, ajuri, korvaa):
    """Pelin kopio kansioon kohde: ajuri ja korvaavat skriptit index.pck:hon, mittari sivulle."""
    for f in TIEDOSTOT + ('varjostimet.bin',) * lahde.startswith('https://'):
        if lahde.startswith('https://'):
            pyynto = urllib.request.Request(lahde.rstrip('/') + '/' + ('' if f == 'index.html' else f), headers={'User-Agent': 'Mozilla/5.0'})
            try:
                with urllib.request.urlopen(pyynto, timeout=300) as r, open(os.path.join(kohde, f), 'wb') as g:
                    shutil.copyfileobj(r, g)
            except urllib.error.HTTPError:
                if f != 'varjostimet.bin':  # puuttuu ennen 29.12.2026 julkaistusta versiosta
                    raise
        else:
            shutil.copy(os.path.join(lahde, f), kohde)
    if os.path.isdir(lahde):  # sivun alkuvideo, jos se on kansiossa (muuten sivu luopuu siitä ja latausruutu näkyy)
        for f in glob.glob(os.path.join(lahde, 'alkuvideo.*')) + glob.glob(os.path.join(lahde, 'varjostimet.bin')):
            shutil.copy(f, kohde)
    paketti = os.path.join(kohde, 'index.pck')
    otsake, tiedostot = jaa_paketti.lue(paketti)
    with open(paketti, 'rb') as f:
        data = f.read()
    with open(os.path.join(JUURI, 'scripts', 'loput.gd'), encoding='utf-8') as f:
        loput = f.read().replace('\r\n', '\n')
    if loput.count(LIITOS) != 1:
        sys.exit('SELAIN VIKA scripts/loput.gd: ajurin liitoskohta muuttunut')
    uudet = {'scripts/loput.gd': loput.replace(LIITOS, AJURI).encode()}
    for nimi, polku in [('selain_ajuri.gd', ajuri)] + korvaa:
        with open(polku, 'rb') as f:
            uudet[nimi] = f.read()
    for nimi, sisalto in uudet.items():
        tiedostot.pop(nimi + '.remap', None)
        tiedostot.pop(nimi + 'c', None)
        tiedostot[nimi] = (len(data), len(sisalto), hashlib.md5(sisalto).digest() + struct.pack('<I', 0))
        data += sisalto
    with open(paketti + '.lahde', 'wb') as f:
        f.write(data)
    jaa_paketti.kirjoita(paketti, otsake, paketti + '.lahde', tiedostot)
    os.remove(paketti + '.lahde')
    sivu_ = os.path.join(kohde, 'index.html')
    with open(sivu_, encoding='utf-8') as f:
        sivu = f.read()
    sivu = re.sub(r'"index\.pck":\d+', '"index.pck":%d' % os.path.getsize(paketti), sivu)
    sivu, n = re.subn(r'"args":\[\]', '"args":["--","--ajastus"]', sivu)
    if n != 1:
        sys.exit('SELAIN VIKA index.html: "args":[] löytyi %d kertaa' % n)
    with open(sivu_, 'w', encoding='utf-8') as f:
        f.write(sivu.replace('<body>', '<body>' + SIVULLE, 1))


def main():
    sys.stdout.reconfigure(encoding='utf-8')
    lahde = next(a for a in sys.argv[1:] if not a.startswith('--'))
    opt = dict(a[2:].split('=', 1) for a in sys.argv[1:] if a.startswith('--') and '=' in a and not a.startswith('--korvaa='))
    korvaa = [tuple(a[len('--korvaa='):].split('=', 1)) for a in sys.argv[1:] if a.startswith('--korvaa=')]
    selain = opt.get('selain') or next((shutil.which(s) or s for s in SELAIMET if shutil.which(s) or os.path.exists(s)), None)
    if selain is None:
        print('SELAIN ei tarkistettu: Chromea ei löydy')
        return 2
    piirto = opt.get('piirto', 'swiftshader')
    kansio = tempfile.mkdtemp(prefix='selain_mittaus_')
    valmistele(lahde, kansio, opt.get('ajuri', os.path.join(JUURI, 'tools', 'testit', 'selain_ajuri_jarvi.gd')), korvaa)
    if 'varjostimet' in opt:
        with open(opt['varjostimet'], 'rb') as f:
            varjostimet_sivulle.lisaa(kansio, f.read())
    if piirto == 'swiftshader' and 'firefox' not in os.path.basename(selain).lower():  # Chrome ei kerro sillä kääntävänsä rinnakkain
        with open(os.path.join(kansio, 'index.html'), encoding='utf-8') as f:
            sivu = f.read()
        with open(os.path.join(kansio, 'index.html'), 'w', encoding='utf-8') as f:
            f.write(sivu.replace('<head>', '<head><script>window.varjostimet_aina = true;</script>', 1))
    loppu = threading.Event()
    rivit = []

    class Palvelin(http.server.SimpleHTTPRequestHandler):
        def do_POST(self):
            data = self.rfile.read(int(self.headers['Content-Length']))
            self.send_response(204)
            self.end_headers()
            if self.path.startswith('/kuva/'):  # ajuri: fetch('/kuva/<nimi>.png', {method: 'POST', body: <base64>})
                if 'kuvat' in opt:
                    with open(os.path.join(opt['kuvat'], os.path.basename(self.path)), 'wb') as g:
                        g.write(base64.b64decode(data))
                return
            teksti = data.decode('utf-8', 'replace')
            rivit.append(teksti)
            print(teksti[:600], flush=True)
            if 'MITTA LOPPU' in teksti or 'VIRHE' in teksti:
                loppu.set()

        def log_message(self, *a):
            pass

    srv = http.server.ThreadingHTTPServer(('127.0.0.1', 0), functools.partial(Palvelin, directory=kansio))
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    cmd = [selain, '--headless=new', '--user-data-dir=' + os.path.join(kansio, 'profiili'), '--no-first-run', '--mute-audio',
           '--window-size=' + opt.get('koko', '640,360'), '--use-angle=' + piirto, '--ignore-gpu-blocklist',
           '--autoplay-policy=no-user-gesture-required']
    if piirto == 'swiftshader':
        cmd.append('--enable-unsafe-swiftshader')
    if os.environ.get('CI') or (hasattr(os, 'geteuid') and os.geteuid() == 0):
        cmd.append('--no-sandbox')  # testikoneen nimiavaruudet on rajattu; sivu on oma
    if 'firefox' in os.path.basename(selain).lower():
        profiili = os.path.join(kansio, 'profiili')
        os.makedirs(profiili)
        with open(os.path.join(profiili, 'user.js'), 'w') as f:
            f.write(''.join('user_pref("%s", %s);\n' % a for a in FIREFOX.items()))
        cmd = [selain] + ['--headless'] * ('DISPLAY' not in os.environ) + ['--no-remote', '--profile', profiili]
    cmd.append('http://127.0.0.1:%d/index.html' % srv.server_address[1])
    p = subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    valmis = loppu.wait(float(opt.get('aikaraja', 900)))
    p.terminate()
    try:
        p.wait(10)
    except subprocess.TimeoutExpired:
        p.kill()
    srv.shutdown()
    shutil.rmtree(kansio, ignore_errors=True)
    pisimmat = [(int(x.group(2)), x.group(1)) for r in rivit for x in [re.search(r'MITTA (.*?): \d+ ms, pisin (\d+)', r)] if x]
    pisimmat += [(int(x.group(1)), 'lataus') for r in rivit for x in [re.search(r'AJASTUS ruutu: piirto (\d+) ms', r)] if x]
    viat = ['ajo ei päässyt loppuun'] * (not valmis) + [r[:200] for r in rivit if 'VIRHE' in r] \
        + ['%s: ruutu kesti %.1f s' % (nimi, k / 1000) for k, nimi in pisimmat if k > JUMI_MS]
    for v in viat:
        print('SELAIN VIKA ' + v)
    if not viat:
        print('SELAIN OK: pisin ruutu %.1f s (%s)' % (max(pisimmat)[0] / 1000, max(pisimmat)[1]))
    sys.stdout.flush()
    os._exit(1 if viat else 0)


if __name__ == '__main__':
    sys.exit(main())
