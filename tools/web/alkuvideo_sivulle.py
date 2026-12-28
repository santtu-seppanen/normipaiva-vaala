#!/usr/bin/env python3
"""Alkuvideo selaimen omalle toistimelle: pelin videosta mp4 ja webm pelin sivun viereen ja window.alkuvideo sivulle.

Säikeetön peli jumittaa sivun pelisilmukan maailman rakennuksen ajaksi, joten pelin oma video nykisi. Selaimen <video>
pyörii siitä huolimatta: se alkaa heti valinnasta "Aloita peli", ja peli rakentuu sen alla (scripts/alkuvideo.gd). Videota ei
voi ohittaa, koska se peittää latauksen. Jos se ei lähde tai jää jumiin, sivu luopuu siitä ja latausruutu tulee esiin.

Käyttö (repon juuressa): python3 tools/web/alkuvideo_sivulle.py <web-kansio>   (vaatii ffmpegin)
"""
import hashlib
import os
import subprocess
import sys

LAHDE = 'assets/video/alkuvideo.ogv'
# mp4 toimii kaikissa tavallisissa selaimissa, webm niissä, joissa ei ole H.264:ää (esim. Chromium ja osa Linuxeista).
MUODOT = {'mp4': ['-c:v', 'libx264', '-preset', 'slow', '-crf', '25', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '128k', '-movflags', '+faststart'],
          'webm': ['-c:v', 'libvpx-vp9', '-crf', '38', '-b:v', '0', '-deadline', 'good', '-cpu-used', '4', '-row-mt', '1', '-c:a', 'libopus', '-b:a', '96k']}

SIVULLE = """<script>
// Alkuvideo pelin päällä (tools/web/alkuvideo_sivulle.py, scripts/alkuvideo.gd). tila: soi, loppui tai virhe.
window.alkuvideo = { tila: '', video: null, laatikko: null, lataus: null,
	valmistele: function () {
		if (this.video) return;
		const v = this.video = document.createElement('video');
		v.playsInline = true; v.preload = 'auto';
		for (const [paate, tyyppi] of [['mp4', 'video/mp4; codecs="avc1.64001f, mp4a.40.2"'], ['webm', 'video/webm; codecs="vp9, opus"']]) {
			const s = document.createElement('source');
			s.src = 'alkuvideo.' + paate + '?v=%s'; s.type = tyyppi; v.append(s);
			s.onerror = paate === 'webm' ? this.virhe.bind(this) : null;  // viimeinenkään ei kelpaa
		}
		v.onended = () => { if (this.tila === 'soi') this.tila = 'loppui'; };
	},
	soita: function (voima) {
		this.valmistele();
		const v = this.video, k = this.laatikko = document.createElement('div');
		this.tila = 'soi';
		k.style.cssText = 'position:fixed;inset:0;width:100%%;height:100%%;margin:0;padding:0;border:0;background:#000;z-index:10';
		v.style.cssText = 'display:block;width:100%%;height:100%%;object-fit:contain;transition:opacity .4s;opacity:1';
		k.append(v); document.body.append(k);
		if (document.fullscreenElement && k.showPopover) { k.popover = 'manual'; k.showPopover(); }  // koko näytön pelin päälle
		for (const t of this.syotteet) addEventListener(t, this.nielaise, { capture: true, passive: false });
		v.muted = false; v.volume = voima;
		if (v.currentTime > 0) v.currentTime = 0;
		v.play().catch(() => { if (this.tila !== 'soi') return; v.muted = true; return v.play(); }).catch(() => this.virhe());
		let paikka = -1, seissyt = 0;  // hidas yhteys: 10 s paikallaan seissyt video jätetään kesken
		const vahti = setInterval(() => {
			if (this.laatikko !== k || this.tila !== 'soi') return clearInterval(vahti);
			seissyt = v.currentTime !== paikka || document.hidden ? 0 : seissyt + 1; paikka = v.currentTime;
			if (seissyt >= 10) this.virhe();
		}, 1000);
	},
	syotteet: ['keydown', 'keyup', 'mousedown', 'touchstart'],
	nielaise: function (e) {  // painallukset eivät mene videon alla olevaan peliin; selaimen omat näppäimet toimivat
		e.stopImmediatePropagation();
		if (!(e.ctrlKey || e.metaKey || e.altKey || /^F[0-9]/.test(e.key || ''))) e.preventDefault();
	},
	kerro: function (osuus, huomautus) {  // lataus kesken videon jälkeen: samannäköinen kuin pelin latausruutu (main.gd _loading_show)
		if (!this.laatikko) return;
		if (!this.lataus) {
			const l = this.lataus = document.createElement('div');
			l.style.cssText = 'position:absolute;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:14px;'
				+ 'padding:0 20px;background:#0d0f14;color:#fff;font:600 20px "Open Sans","Noto Sans",system-ui,sans-serif;text-align:center;transition:opacity .4s';
			l.innerHTML = '<div style="font-size:min(64px,12vw);line-height:1.2;color:#fc3">NORMIPÄIVÄ</div>'
				+ '<div style="font-size:min(22px,5vw);color:#ccc">V A A L A S S A</div>'
				+ '<div style="width:min(560px,100%%);height:22px;background:#2e3038"><div style="height:100%%;background:#fc3;'
				+ 'transform-origin:left;transform:scaleX(0);transition:transform .4s"></div></div>'
				+ '<div></div><div style="min-height:3em;font-size:18px;line-height:1.5;color:#fc3;white-space:pre-line"></div>';
			this.laatikko.append(l);
		}
		const [, , palkki, teksti, huom] = this.lataus.children;
		palkki.firstChild.style.transform = 'scaleX(' + osuus + ')';
		teksti.textContent = 'Ladataan ' + Math.floor(osuus * 100) + ' %%';
		huom.textContent = huomautus;
	},
	virhe: function () { if (this.tila === 'soi') { this.tila = 'virhe'; this.pois(); } },
	pois: function () {
		const k = this.laatikko, v = this.video, l = this.lataus;
		if (!k) return;
		this.laatikko = this.lataus = null;
		for (const t of this.syotteet) removeEventListener(t, this.nielaise, true);
		v.style.opacity = 0;
		if (l) { l.style.opacity = 0; v.style.display = 'none'; }
		const alku = v.volume, t0 = performance.now(), h = setInterval(() => {
			const a = Math.min(1, (performance.now() - t0) / 400);
			v.volume = alku * (1 - a);
			if (a < 1) return;
			clearInterval(h); v.pause(); k.remove(); document.getElementById('canvas').focus();
		}, 30);
	}
};
</script>
"""


def main():
    kansio = sys.argv[1]
    for paate, asetukset in MUODOT.items():
        kohde = os.path.join(kansio, 'alkuvideo.' + paate)
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', LAHDE, *asetukset, kohde], check=True)
        print('alkuvideo_sivulle: %s %.1f Mt' % (kohde, os.path.getsize(kohde) / 1e6))
    with open(LAHDE, 'rb') as f:
        tiiviste = hashlib.md5(f.read()).hexdigest()[:10]
    sivu = os.path.join(kansio, 'index.html')
    with open(sivu, encoding='utf-8') as f:
        html = f.read()
    if html.count('</head>') != 1:
        sys.exit('index.html: </head> %d kertaa' % html.count('</head>'))
    with open(sivu, 'w', encoding='utf-8') as f:
        f.write(html.replace('</head>', SIVULLE % tiiviste + '</head>'))
    return 0


if __name__ == '__main__':
    sys.exit(main())
