#!/usr/bin/env python3
"""Sivun ennakkokäännös (tools/web/varjostimet.js) pienillä varjostimilla ilman peliä: piirtääkö valmiina saatu ohjelma saman
kuvan, ja toimiiko piirto myös silloin, kun luettelo ei osu, puuttuu tai on viallinen? Kestää muutaman sekunnin.

Käyttö: python3 tools/testit/varjostimet_ennakkoon.py [--selain=<polku>]
"""
import functools
import http.server
import json
import os
import shutil
import subprocess
import sys
import tempfile
import threading

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'web'))
import varjostimet_sivulle as vs  # noqa: E402

V = '#version 300 es\nin vec2 p; out vec2 uv; uniform float koko;\nvoid main() { uv = p; gl_Position = vec4(p * koko, 0.0, 1.0); }'
F = ('#version 300 es\nprecision highp float;\nin vec2 uv; out vec4 c; uniform sampler2D kuva; layout(std140) uniform Lohko { vec4 vari; };\n'
     'void main() { c = vari * texture(kuva, uv) + vec4(%s); }')
PALAUTE = '#version 300 es\nin vec2 p; out vec2 uv; uniform float koko;\nvoid main() { uv = p * koko; }'
TYHJA = '#version 300 es\nprecision highp float;\nout vec4 c;\nvoid main() { c = vec4(1.0); }'
# Tapaus: [nimi, sivun alkuun, odotettu tila, osumat, ohi]. Peli tekee joka tapauksessa samat neljä ohjelmaa: kaksi luettelosta
# (toinen niistä palautteen kanssa), saman uudelleen ja yhden, jota luettelossa ei ole.
ALKUUN_LAATU = "localStorage.setItem('normipaiva_laatu', '%s');"
TAPAUKSET = [
    ['osuu', ALKUUN_LAATU % 1, 'kääntyy', 2, 2],
    ['ensimmäinen lataus', 'localStorage.clear();', 'kääntyy', 2, 2],
    ['eri laatu', ALKUUN_LAATU % 2, 'eri laatu', 0, 4],
    ['ei rinnakkaista kääntämistä', "const x = WebGL2RenderingContext.prototype.getExtension; WebGL2RenderingContext.prototype.getExtension = "
     "function (n) { return n === 'KHR_parallel_shader_compile' ? null : x.call(this, n); }; varjostimet_aina = false;", 'selain ei käännä rinnakkain', 0, 4],
    ['luettelo puuttuu', "const h = window.fetch; window.fetch = (u, ...a) => h(u.replace('varjostimet.bin', 'puuttuu'), ...a);", '', 0, 4],
    ['luettelo rikki', "const h = window.fetch; window.fetch = (u, ...a) => h(u.replace('varjostimet.bin', 'index.html'), ...a);", '', 0, 4],
    ['ohjelma ei käänny luettelosta', "const g = WebGL2RenderingContext.prototype.linkProgram; let n = 0; WebGL2RenderingContext.prototype."
     "linkProgram = function (p) { if (n++ > 0) g.call(this, p); };", 'kääntyy', 1, 3],
]
SIVU = r"""<!doctype html><html><head><meta charset="utf-8"><script>localStorage.clear(); window.varjostimet_aina = true; %s</script>
%s</head><body><canvas id="canvas" width="8" height="8"></canvas><script>
const [V, F, PALAUTE, TYHJA] = %s;
(async () => {
	const virheet = [];
	try {
		for (let i = 0; i < 100 && !(varjostimet.yhteensa && varjostimet.annettu === varjostimet.yhteensa); i++) await new Promise((r) => setTimeout(r, 10));
		const gl = document.getElementById('canvas').getContext('webgl2', { antialias: true });
		const vari = (v, f, palaute) => {  // samat kutsut kuin Godotissa (shader_gles3.cpp)
			const p = gl.createProgram();
			for (const [tyyppi, teksti] of [[gl.VERTEX_SHADER, v], [gl.FRAGMENT_SHADER, f]]) {
				const s = gl.createShader(tyyppi); gl.shaderSource(s, teksti); gl.compileShader(s);
				if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) { if (!teksti.includes('RIKKI')) virheet.push('ei käänny: ' + gl.getShaderInfoLog(s)); return null; }
				gl.attachShader(p, s); gl.deleteShader(s);
			}
			if (palaute) gl.transformFeedbackVaryings(p, ['uv'], gl.INTERLEAVED_ATTRIBS);
			gl.linkProgram(p);
			if (!gl.getProgramParameter(p, gl.LINK_STATUS)) virheet.push('ei linkity: ' + gl.getProgramInfoLog(p));
			return p;
		};
		const puskuri = gl.createBuffer(), lohko = gl.createBuffer(), kuva = gl.createTexture();
		gl.bindBuffer(gl.ARRAY_BUFFER, puskuri); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
		gl.bindTexture(gl.TEXTURE_2D, kuva); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, 1, 1, 0, gl.RGBA, gl.UNSIGNED_BYTE, new Uint8Array([255, 128, 0, 255]));
		gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.NEAREST);
		const piirra = (p, odotettu) => {
			gl.useProgram(p); gl.uniform1i(gl.getUniformLocation(p, 'kuva'), 0); gl.uniform1f(gl.getUniformLocation(p, 'koko'), 1);
			gl.bindBufferBase(gl.UNIFORM_BUFFER, 3, lohko); gl.bufferData(gl.UNIFORM_BUFFER, new Float32Array([0.5, 1, 1, 1]), gl.STATIC_DRAW);
			gl.uniformBlockBinding(p, gl.getUniformBlockIndex(p, 'Lohko'), 3);
			const a = gl.getAttribLocation(p, 'p'); gl.enableVertexAttribArray(a); gl.vertexAttribPointer(a, 2, gl.FLOAT, false, 0, 0);
			gl.drawArrays(gl.TRIANGLES, 0, 3);
			const c = new Uint8Array(4); gl.readPixels(4, 4, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, c);
			if (odotettu.some((x, i) => Math.abs(x - c[i]) > 1)) virheet.push('väri ' + c + ', piti olla ' + odotettu);
		};
		const a = vari(V, F.replace('%%s', '0.0')); piirra(a, [128, 128, 0, 255]);
		const b = vari(PALAUTE, TYHJA, true);
		if (gl.getProgramParameter(b, gl.TRANSFORM_FEEDBACK_VARYINGS) !== 1) virheet.push('palaute puuttuu');
		piirra(vari(V, F.replace('%%s', '0.0')), [128, 128, 0, 255]);  // sama uudelleen: luettelossa vain kerran
		piirra(vari(V, F.replace('%%s', '0.0, 0.0, 1.0, 0.0')), [128, 128, 255, 255]);  // ei luettelossa
		if (vari(V, 'RIKKI') !== null) virheet.push('viallisen varjostimen virhe jäi huomaamatta');
		gl.deleteProgram(a); gl.useProgram(null);
		if (gl.getError()) virheet.push('WebGL-virhe');
	} catch (e) { virheet.push(String(e)); }
	fetch('/tulos', { method: 'POST', body: JSON.stringify([varjostimet, virheet]) });
})();
</script></body></html>"""


def aja(selain, kansio, alkuun):
    tulos, loppu = [], threading.Event()

    class Palvelin(http.server.SimpleHTTPRequestHandler):
        def do_POST(self):
            tulos.extend(json.loads(self.rfile.read(int(self.headers['Content-Length']))))
            self.send_response(204)
            self.end_headers()
            loppu.set()

        def log_message(self, *a):
            pass

    f = F % '0.0'
    data = vs.luettelo({'asetukset': {'alpha': True, 'antialias': False, 'preserveDrawingBuffer': True}, 'laatu': '1'},
                       [[t, s] for t, s in zip(tunnisteet(selain, [V, f, PALAUTE, TYHJA]), [V, f, PALAUTE, TYHJA])], [[0, 1], [2, 3, [['uv'], 35980]]])
    with open(os.path.join(kansio, 'varjostimet.bin'), 'wb') as g:
        g.write(data)
    with open(os.path.join(kansio, 'index.html'), 'w', encoding='utf-8') as g:
        g.write(SIVU % (alkuun, vs.koodi('testi'), json.dumps([V, F, PALAUTE, TYHJA])))
    srv = http.server.ThreadingHTTPServer(('127.0.0.1', 0), functools.partial(Palvelin, directory=kansio))
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    p = subprocess.Popen(komento(selain, kansio) + ['http://127.0.0.1:%d/index.html' % srv.server_address[1]], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    loppu.wait(40)
    p.terminate()
    p.wait(10)
    srv.shutdown()
    return tulos


def komento(selain, kansio):
    return [selain, '--headless=new', '--user-data-dir=' + os.path.join(kansio, 'profiili'), '--no-first-run', '--use-angle=swiftshader',
            '--enable-unsafe-swiftshader'] + ['--no-sandbox'] * (bool(os.environ.get('CI')) or os.geteuid() == 0)


_tunnisteet = {}


def tunnisteet(selain, tekstit):
    """Samat tunnisteet kuin sivulla: varjostimet.js laskee ne itse."""
    if not _tunnisteet:
        k = tempfile.mkdtemp(prefix='varjostimet_')
        with open(os.path.join(k, 'a.html'), 'w', encoding='utf-8') as g:
            g.write('<html><head>%s</head><body><script>document.body.textContent = "#" + JSON.stringify(%s.map(varjostimet.tunniste)) + "#"</script></body></html>'
                    % (vs.koodi('x'), json.dumps(tekstit)))
        ulos = subprocess.run(komento(selain, k) + ['--dump-dom', 'file://' + os.path.join(k, 'a.html')], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, timeout=60).stdout
        _tunnisteet.update(zip(tekstit, json.loads(ulos.rsplit('#', 2)[1])))
        shutil.rmtree(k, ignore_errors=True)
    return [_tunnisteet[t] for t in tekstit]


def main():
    opt = dict(a[2:].split('=', 1) for a in sys.argv[1:] if a.startswith('--') and '=' in a)
    selain = opt.get('selain') or next((s for s in vs.SELAIMET if shutil.which(s)), None)
    if selain is None:
        print('VE ei tarkistettu: Chromea ei löydy')
        return 2
    vikoja = 0
    for nimi, alkuun, tila, osumat, ohi in TAPAUKSET:
        kansio = tempfile.mkdtemp(prefix='varjostimet_')
        tulos = aja(selain, kansio, alkuun)
        shutil.rmtree(kansio, ignore_errors=True)
        viat = ['sivu ei vastannut'] if not tulos else tulos[1] + [
            '%s oli %r, piti olla %r' % (k, tulos[0][k], o) for k, o in (('tila', tila), ('osumat', osumat), ('ohi', ohi)) if tulos[0][k] != o]
        print('VE %s %s%s' % ('VIKA' if viat else 'OK', nimi, ''.join('\n     ' + v for v in viat)), flush=True)
        vikoja += bool(viat)
    print('VE valmis, vikoja %d' % vikoja)
    return 1 if vikoja else 0


if __name__ == '__main__':
    sys.exit(main())
