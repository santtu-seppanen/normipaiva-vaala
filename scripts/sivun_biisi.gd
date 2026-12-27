extends RefCounted
## Valikon biisi selaimen omalla toistimella (audio.gd valikkobiisi). Säikeetön peli miksaa äänensä
## pelisilmukassa, joten maailman rakennus valikon takana katkoi biisin. Sivun toistin ja sen häivytykset pyörivät
## selaimen äänisäikeessä. Biisi annetaan sivulle pelin paketista, joten mitään ei ladata uudelleen.

const SIVULLE := """window.biisi = {
	alusta: function (b64) {
		const s = atob(b64), data = new Uint8Array(s.length);
		for (let i = 0; i < s.length; i++) data[i] = s.charCodeAt(i);
		this.soitin = new Audio(URL.createObjectURL(new Blob([data], { type: 'audio/mpeg' })));
		this.soitin.loop = true;
		const k = this.konteksti = new (window.AudioContext || window.webkitAudioContext)();
		this.vahvistin = k.createGain();
		this.vahvistin.gain.value = 0;
		k.createMediaElementSource(this.soitin).connect(this.vahvistin);
		this.vahvistin.connect(k.destination);
		this.soi = this.kuuluu = false;
		this.liuku = [0, 0, 0, 0];  // alkuhetki, alkuarvo, loppuhetki, loppuarvo (Firefox ei kerro liu'un arvoa)
		// Selain päästää äänen kuuluviin vasta pelaajan ensimmäisestä painalluksesta.
		for (const t of ['pointerdown', 'pointerup', 'keydown', 'touchend']) addEventListener(t, () => this.herata(), true);
		document.addEventListener('visibilitychange', () => { if (document.hidden) this.soitin.pause(); else this.herata(); });
	},
	// Painallus voi olla "Aloita peli", joka lopettaa biisin: ensin hetki hiljaa, jotta se ei ehdi vilahtaa videon alle.
	herata: function () {
		if (!this.soi || document.hidden || !this.soitin.paused && this.konteksti.state === 'running') return;
		Promise.all([this.konteksti.resume(), this.soitin.play()]).then(() => {
			if (!this.soi) return this.soitin.pause();
			if (!this.kuuluu) this.soitin.currentTime = 0;  // Firefox voi pyörittää soitinta jo ennen painallusta
			this.kuuluu = true;
			this.liu(this.voimakkuus, this.nousu, 0.5);
		}, () => {});
	},
	liu: function (arvo, kesto, viive) {
		const g = this.vahvistin.gain, [t0, a0, t1, a1] = this.liuku, nyt = this.konteksti.currentTime;
		const alku = nyt >= t1 ? a1 : nyt <= t0 ? a0 : a0 + (a1 - a0) * (nyt - t0) / (t1 - t0);
		const alkaa = nyt + (viive || 0), loppuu = alkaa + Math.max(kesto, 0.02);
		g.cancelScheduledValues(0);
		g.setValueAtTime(alku, nyt);
		g.setValueAtTime(alku, alkaa);
		g.linearRampToValueAtTime(arvo, loppuu);
		this.liuku = [alkaa, alku, loppuu, arvo];
	},
	soita: function (voimakkuus, nousu) {
		clearTimeout(this.ajastin);
		if (!this.soi) this.soitin.currentTime = 0;
		this.soi = true; this.voimakkuus = voimakkuus; this.nousu = nousu;
		if (this.soitin.paused || this.konteksti.state !== 'running') this.herata(); else this.liu(voimakkuus, nousu);
	},
	saada: function (voimakkuus) { this.voimakkuus = voimakkuus; if (this.soi && !this.soitin.paused) this.liu(voimakkuus, 0.05); },
	lopeta: function (lasku) {
		if (!this.soi) return;
		this.soi = false;
		this.liu(0, lasku);
		this.ajastin = setTimeout(() => this.soitin.pause(), lasku * 1000 + 100);
	}
};"""

static var soi := false
static var _valmis := false


## Biisi soimaan tai takaisin täyteen voimakkuuteen; false = sivu ei soita sitä. hae() antaa biisin (mp3) ensimmäisellä kerralla.
static func aloita(hae: Callable, db: float, nousu: float) -> bool:
	if not OS.has_feature("web"):
		return false
	if not _valmis:
		var mp3 := hae.call() as AudioStreamMP3
		if mp3 == null:
			return false
		JavaScriptBridge.eval(SIVULLE, true)
		_valmis = bool(JavaScriptBridge.eval("(() => { try { window.biisi.alusta('%s'); return true; } catch (e) { console.warn('biisi: ' + e); return false; } })()"
			% Marshalls.raw_to_base64(mp3.data), true))
		if not _valmis:
			return false
	soi = true
	JavaScriptBridge.eval("window.biisi.soita(%f, %f)" % [_voimakkuus(db), nousu], true)
	return true


static func lopeta(lasku: float) -> void:
	if soi:
		soi = false
		JavaScriptBridge.eval("window.biisi.lopeta(%f)" % lasku, true)


## Äänenvoimakkuuden säätö asetuksista.
static func saada(db: float) -> void:
	if soi:
		JavaScriptBridge.eval("window.biisi.saada(%f)" % _voimakkuus(db), true)


static func _voimakkuus(db: float) -> float:
	for vayla: String in ["Music", "Master"]:
		var i := AudioServer.get_bus_index(vayla)
		if i >= 0:
			if AudioServer.is_bus_mute(i):
				return 0.0
			db += AudioServer.get_bus_volume_db(i)
	return db_to_linear(db)
