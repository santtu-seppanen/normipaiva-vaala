#!/usr/bin/env python3
"""Käynnistyykö selainversio oikeassa selaimessa (V-800)?

Käyttö: python3 tools/testit/selainkaynnistys.py <web-kansio> [--selain=<polku>] [--aikaraja=<s>]

Tarjoilee viedyn selainversion (build/web) paikallisesti, avaa sen päättömässä Chromessa (WebGL ohjelmistopiirrolla, ei
näytönohjainta) ja lukee konsolia. Peli saa argumentit --ei-ennakkovalikkoa ja --ajastus: maailma rakennetaan heti
latausruudussa kuten "Jatka peliä" -valinnan jälkeen, ja jokaisen vaiheen kesto tulostuu. Kunnossa, kun viimeinen vaihe
(valikko) tulostuu. Vika: aikaraja (jumi kertoo viimeisen vaiheen), skriptivirhe tai moottorin kaatuminen. Säikeettömän
selainversion jumit eivät näy työpöydällä: 8.–25.12.2026 lataus jäi ikuisesti vaiheeseen "Pyörä…".
"""
import functools
import http.server
import os
import re
import shutil
import subprocess
import sys
import tempfile
import threading
import time

VALMIS = 'AJASTUS main: valikko ja aamu'  # main.gd _ready: viimeinen vaihe
VIKA = re.compile(r'SCRIPT ERROR|Aborted\(|RuntimeError|Uncaught|out of memory|Unable to load', re.I)
SELAIMET = ('google-chrome', 'google-chrome-stable', 'chromium', 'chromium-browser',
            '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome')
PELIN_ARGUMENTIT = '"args":["--","--ei-ennakkovalikkoa","--ajastus"]'


class Palvelin(http.server.SimpleHTTPRequestHandler):
    def do_GET(self):
        if self.path.split('?')[0] != '/testi.html':
            return super().do_GET()
        with open(os.path.join(self.directory, 'index.html'), encoding='utf-8') as f:
            sivu, n = re.subn(r'"args":\[\]', PELIN_ARGUMENTIT, f.read())
        if n != 1:
            print('SELAIN VIKA index.html: "args":[] löytyi %d kertaa' % n, flush=True)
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
           '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--enable-logging=stderr', '--v=0']
    if os.environ.get('CI'):
        cmd.append('--no-sandbox')  # CI-koneen nimiavaruudet on rajattu; sivu on oma
    cmd.append('http://127.0.0.1:%d/testi.html' % srv.server_address[1])
    p = subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True, errors='replace')
    t0 = time.time()
    tila = {'tulos': 'aikaraja', 'viimeinen': '(ei yhtään vaihetta)'}
    threading.Timer(aikaraja, p.terminate).start()
    for rivi in p.stderr:
        if 'CONSOLE' not in rivi:
            continue
        teksti = rivi.split('CONSOLE', 1)[1].split('"', 1)[-1].rsplit('", source:', 1)[0].strip()
        print('%6.1f s  %s' % (time.time() - t0, teksti[:300]), flush=True)
        if 'AJASTUS' in teksti:
            tila['viimeinen'] = teksti[:60]
        if VIKA.search(teksti):
            tila['tulos'] = 'virhe: ' + teksti[:200]
            break
        if VALMIS in teksti:
            tila['tulos'] = 'ok'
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
