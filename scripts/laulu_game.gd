extends CanvasLayer
## Karaoken laulupeli (karaoke_game.gd käynnistää, kaikki karaokepaikat): pelaaja ohjaa omaa ääntään.
## Sanat kulkevat sävelviivana oikealta vasemmalle; hiiri (tai eteen/taakse-näppäimet) nostaa ja laskee ääntä, ja
## välilyönti tai hiiren nappi laulaa. Vireessä biisin oma lauluraita kuuluu puhtaana, ohi laulettuna se vääntyy yhtä monta
## puolisävelaskelta väärään (PitchShift omalla väylällä), ja hiljaa ollessa kuuluu vain säestys. Paikan oma kappale
## (tavuista()) syntetisoidaan: rumpu, basso ja lauluääni, joka liukuu pelaajan sävelellä. Ilma loppuu, jos
## nappia ei päästä säkeiden välissä. Jokainen säe arvioidaan; kolme hyvää peräkkäin saa salin hurmokseen (valot, yleisö).
## Humala: yksi tuoppi vakauttaa jännittävän äänen, useampi saa sen vaeltamaan ja nikottelemaan.
## Lava näkyy 3D:nä: sali (siitari_interior.gd, taneli_interior.gd) antaa laulu_paikka()-tiedoissa laulajan, kamerat ja
## ruudun: laulaja mikin takana, välillä kuva saliin. Ilman lavaa kamera on kutsujan (ilta_karaoke.gd).

signal finished(score: float)
signal line(text: String)

const B := preload("res://scripts/build.gd")
const W := 1280.0
const KAISTA := Rect2(30.0, 474.0, 1220.0, 180.0)
const NYT_X := 270.0  # laulukohta kaistalla
const PX_S := 190.0  # kaistan nopeus (px/s)
const ALA := -7.0  # näkyvä sävelalue (puolisävelaskelia C4:stä)
const YLA := 9.0
const VIIVA_Y := Vector2(494.0, 612.0)  # sävelalueen ylä- ja alareuna; sanat sen alla
const TARKKA := 1.0  # täysi laatu, kun ero viivaan on enintään näin monta puolisävelaskelta
const OHI := 3.5  # nolla, kun ero on tämän verran
const ARMO := 0.14  # nuotin alussa kelpaa myös edellinen sävel (s)
const NAPPAIN_V := 17.0  # näppäinten nopeus (puolisävelaskelta/s)
const ILMA_S := 7.0  # keuhkollinen (s)
const VETO_S := 1.5  # täysi sisäänhengitys (s)
const SAE_MIN := 2.4  # arvioitava säe on vähintään näin pitkä (s)
const HYVA := 0.72
const KELPO := 0.45
const HURMA_LISA := 0.012  # hurmoksessa lauletun säkeen lisäpisteet
const VAYLA := "Laulu"
const SYL := 0.42  # syntetisoidun kappaleen tavun perusmitta (s)
const LEAD := 2.4  # sen sisääntulo ennen ensimmäistä tavua (s)
const RATE := 22050.0
const C4 := 261.63

var drunk := 0.0
var biisi := {}  # oulujarvibiisit.gd SONGS-rivi: karaoke, laulu, lines, savel
var lava: Node3D  # sali, jolla on laulu_paikka(), hurma ja yleiso_mukana(), tai null
var paikka := {}  # lava.laulu_paikka(): laulaja, kohta, katto, kuva, sali, spotti, ruutu, huuto
var laulaja: Node3D  # ilman lavaa: hahmo, jonka suu liikkuu
var vuorossa: Array = []  # lavalla säkeistöä laulavat hahmot (tuparit: Joni, Esa tai kaikki); tyhjä = lavan kävelijä
var score := 0.0

var _n: Array = []  # nuotit: {t, e, a, b, text, rivi, sae}
var _sakeet: Array = []  # {e: loppuaika, sum, w, arvio}
var _t := 0.0
var _loppu := 0.0
var _done := false
var _oma := 0.0  # pelaajan tavoittelema sävel
var _aani := 0.0  # kuuluva sävel: horjunta ja nikotus mukana
var _hiiri := false  # viimeksi liikutettu ohjain
var _laulaa := false
var _ilma := 1.0
var _haukkoo := false
var _q := 0.0  # nykyisen kohdan laatu 0..1
var _virhe := 0.0
var _sum := 0.0
var _paino := 0.0
var _putki := 0
var _hurma := 0.0  # 0..1, valot ja yleisö
var _lisa := 0.0
var _nikka_t := 5.0
var _nikka := 0.0
var _arvio := ""
var _arvio_t := 0.0
var _arvio_col := Color.WHITE
var _jalki: Array = []  # [aika, sävel, laatu]
var _rivi := -1
var _sali_t := 0.0  # kuva saliin vielä näin kauan (s)
var _saestys: AudioStreamPlayer
var _laulu: AudioStreamPlayer
var _fx: AudioEffectPitchShift
var _cam: Camera3D
var _katto: Node3D
var _ruutu := [30, 380.0]  # baarin ruudun fontti ja leveys ennen peliä
var _ui: Control
var _keys: Control
var _vanha_hiiri := Input.MOUSE_MODE_VISIBLE
var _pb: AudioStreamGeneratorPlayback  # syntetisoitu kappale
var _synt := false
var _audio_t := 0.0
var _vaihe := [0.0, 0.0, 0.0]  # laulu, basso, rumpu
var _suodin := [0.0, 0.0, 0.0, 0.0]  # kaksi äänitien resonanssia
var _voima := 0.0
var botti := false  # testi ohjaa: botti_savel ja botti_laulaa
var botti_savel := 0.0
var botti_laulaa := false
var botti_ohjaus: Callable  # asettaa edelliset pelin omassa ruudussa (ruudun myöhässä oleva sävel kuului vinona, V-609)


func _ready() -> void:
	layer = 20
	_rakenna_nuotit()
	_rakenna_lava()
	_rakenna_aani()
	_ui = Control.new()
	_ui.size = Vector2(W, 720.0)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.draw.connect(_piirra)
	add_child(_ui)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	add_child(_keys)
	_keys.set_text("[Hiiri] tai %s ääni ylös ja alas · [Välilyönti] tai hiiren nappi laulaa · päästä ja hengitä · %s lopeta" % [
		Settings.pair("forward", "back"), Settings.cap("mount", "Esc")])
	_vanha_hiiri = Input.mouse_mode
	CamCtl.free_mouse = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_oma = float(_n[0].a)
	_saestys.play()
	if _synt:
		_pb = _saestys.get_stream_playback()
	else:
		_laulu.play()


func _exit_tree() -> void:
	CamCtl.free_mouse = false
	Input.mouse_mode = _vanha_hiiri
	if is_instance_valid(_katto):
		_katto.queue_free()
	if is_instance_valid(_cam):
		_cam.queue_free()
	if is_instance_valid(lava):
		lava.hurma = 0.0
		lava.walker._cam.current = true
		paikka.ruutu.font_size = _ruutu[0]
		paikka.ruutu.width = _ruutu[1]


# --- Rakennus -------------------------------------------------------------------------------------------------------

func _rakenna_nuotit() -> void:
	var i := 0
	var sae_alku := -1.0
	for li in (biisi.lines as Array).size():
		var rivi: Array = biisi.lines[li]
		if sae_alku < 0.0:
			sae_alku = float(rivi[0][1])
			_sakeet.append({"e": 0.0, "sum": 0.0, "w": 0.0, "arvio": ""})
		for w: Array in rivi:
			var s: Array = biisi.savel[i]
			_n.append({"t": float(w[1]), "e": float(w[2]), "a": float(s[0]), "b": float(s[1]), "text": w[0], "rivi": li,
				"sae": _sakeet.size() - 1})
			i += 1
		var e := float(rivi[rivi.size() - 1][2])
		_sakeet[_sakeet.size() - 1].e = e
		if e - sae_alku >= SAE_MIN:
			sae_alku = -1.0
	for n: Dictionary in _n:
		_paino += float(n.e) - float(n.t)
	_loppu = float(_n[_n.size() - 1].e) + 1.4


## Tavuista tehty kappale ([[tavu, puolisävelaskelia G3:sta, kesto tavuina], ...] riveittäin) biisiksi: tavu = nuotti.
static func tavuista(song: Array, nimi: String) -> Dictionary:
	var lines := []
	var savel := []
	var t := LEAD
	for rivi: Array in song:
		var out := []
		for s: Array in rivi:
			var d := float(s[2]) * SYL
			out.append([s[0], t, t + d * 0.92])
			savel.append([float(s[1]) - 5.0, float(s[1]) - 5.0])
			t += d
		lines.append(out)
		t += SYL * 2.0  # hengitystauko
	return {"title": nimi, "lines": lines, "savel": savel}


## Rivin sanat tekstinä: "Mo-" jatkuu seuraavaan tavuun.
static func rivi_teksti(rivi: Array) -> String:
	var out := ""
	for w: Array in rivi:
		var s: String = w[0]
		out += s.trim_suffix("-") + ("" if s.ends_with("-") else " ")
	return out.strip_edges()


## Kamera lavan eteen ja katto (salit ovat pelissä avoimia ylhäältä kuvaavalle kameralle). Laulaja kääntyy saliin päin.
func _rakenna_lava() -> void:
	if lava == null:
		return
	paikka = lava.laulu_paikka()
	_katto = Node3D.new()
	lava.add_child(_katto)
	var puu := Color(0.24, 0.17, 0.12)
	for k: Array in paikka.katto:
		B.mesh(_katto, B.boxm(k[0]), k[1], puu.darkened(k[2]))
	_cam = Camera3D.new()
	_cam.near = 0.05
	lava.add_child(_cam)
	_cam.current = true
	var kohta: Vector3 = paikka.kohta
	var spotti := SpotLight3D.new()  # laulajan valo salin puolelta
	spotti.position = kohta + Vector3(2.4, 2.25, 1.0)
	spotti.light_color = Color(1.0, 0.88, 0.7)
	spotti.light_energy = 2.6
	spotti.spot_range = 5.0
	spotti.spot_angle = 26.0
	_katto.add_child(spotti)
	spotti.look_at(lava.to_global(kohta + Vector3(0.1, 1.15, 0)))
	lava.walker.position = kohta
	_ruutu = [paikka.ruutu.font_size, paikka.ruutu.width]
	paikka.ruutu.width = 240.0
	paikka.ruutu.font_size = 24  # pitkätkin rivit mahtuvat ruudun levylle
	lava.walker.rotation.y = B.yaw_to(Vector3(1, 0, 0))  # mikkiteline on laulajan +X-puolella
	lava.walker._body.play("Idle_Talking", 0.3)
	_kuvaa(0.0)


func _rakenna_aani() -> void:
	_saestys = AudioStreamPlayer.new()
	_saestys.bus = "Music" if AudioServer.get_bus_index("Music") >= 0 else "Master"
	add_child(_saestys)
	_synt = not biisi.has("karaoke")
	if _synt:
		var gen := AudioStreamGenerator.new()
		gen.mix_rate = RATE
		gen.buffer_length = 0.12
		_saestys.stream = gen
		_saestys.volume_db = -4.0
		return
	var bi := AudioServer.get_bus_index(VAYLA)
	if bi < 0:
		bi = AudioServer.bus_count
		AudioServer.add_bus(bi)
		AudioServer.set_bus_name(bi, VAYLA)
		AudioServer.set_bus_send(bi, "Music" if AudioServer.get_bus_index("Music") >= 0 else "Master")
		AudioServer.add_bus_effect(bi, AudioEffectPitchShift.new())
	_fx = AudioServer.get_bus_effect(bi, 0)
	_fx.pitch_scale = 1.0
	_saestys.stream = load(biisi.karaoke)
	_saestys.volume_db = -5.0
	_laulu = AudioStreamPlayer.new()
	_laulu.stream = load(biisi.laulu)
	_laulu.volume_db = -60.0
	_laulu.bus = VAYLA
	add_child(_laulu)


# --- Peli -----------------------------------------------------------------------------------------------------------

## Nuotin sävel hetkellä t: alkusävel, liuku keskikolmanneksella ja loppusävel.
static func savel(n: Dictionary, t: float) -> float:
	return lerpf(n.a, n.b, smoothstep(0.33, 0.67, (t - float(n.t)) / maxf(float(n.e) - float(n.t), 0.01)))


func nuotti(t: float) -> int:
	for i in _n.size():
		if t >= float(_n[i].t) and t < float(_n[i].e):
			return i
	return -1


## Äänen horjunta (puolisävelaskelia): selvin päin pieni jännitys, noin yhdestä tuopista vakain, siitä ylös kasvava vaellus.
static func horjunta(d: float) -> float:
	return lerpf(0.55, 0.12, d / 0.15) if d < 0.15 else 0.12 + (d - 0.15) * 6.5


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hiiri = true


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	if not _synt and _saestys.playing:
		# Miksauksesta kulunut aika rajataan: jos ääni katkeaa (kone nukkuu, välilehti taustalla), laulu odottaa eikä hyppää loppuun.
		var tp := _saestys.get_playback_position() + minf(AudioServer.get_time_since_last_mix(), 0.2) - AudioServer.get_output_latency()
		if absf(tp - _t) > 0.08:
			_t = lerpf(_t, tp, 0.25)
	_ohjaus(delta)
	_pisteet(delta)
	_kuulu(delta)
	_nayta(delta)
	if _t > _loppu:
		_lopeta()
	elif _t > 0.3 and (Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE)):
		_lopeta()


func _ohjaus(delta: float) -> void:
	var haluaa := Input.is_key_pressed(KEY_SPACE) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if botti:
		if botti_ohjaus.is_valid():
			botti_ohjaus.call()
		_oma = botti_savel
		haluaa = botti_laulaa
	else:
		var k := Input.get_axis("back", "forward")
		if absf(k) > 0.1:
			_hiiri = false
			_oma += k * NAPPAIN_V * delta
		elif _hiiri:
			var my := _ui.get_local_mouse_position().y
			_oma = lerpf(_oma, _savel_y(my), 1.0 - exp(-22.0 * delta))
		_oma = clampf(_oma, ALA, YLA)
	# Hengitys: laulaminen kuluttaa, tauko täyttää; tyhjillä keuhkoilla haukotaan puoleenväliin asti.
	_laulaa = haluaa and not _haukkoo
	if _laulaa:
		_ilma -= delta / ILMA_S
		if _ilma <= 0.0:
			_ilma = 0.0
			_haukkoo = true
			_laulaa = false
			_kerro("Ilma loppui!", Color(0.6, 0.8, 1.0))
	else:
		_ilma = minf(_ilma + delta / VETO_S, 1.0)
		if _haukkoo and _ilma >= 0.5:
			_haukkoo = false
	# Humala: vaellus ja nikotus.
	_nikka_t -= delta
	if drunk > 0.35 and _nikka_t <= 0.0:
		_nikka_t = randf_range(3.5, 7.0) / (0.5 + drunk)
		_nikka = 1.0
	_nikka = maxf(_nikka - delta * 4.0, 0.0)
	var h := horjunta(drunk)
	_aani = _oma + h * (0.65 * sin(_t * 2.3) + 0.35 * sin(_t * 5.9 + 1.0)) + 5.0 * _nikka


func _pisteet(delta: float) -> void:
	var i := nuotti(_t)
	if i >= 0:
		var n: Dictionary = _n[i]
		_virhe = _aani - savel(n, _t)
		var d := absf(_virhe)
		if i > 0 and _t - float(n.t) < ARMO:
			d = minf(d, absf(_aani - float(_n[i - 1].b)))
		_q = clampf((OHI - d) / (OHI - TARKKA), 0.0, 1.0) if _laulaa else 0.0
		_sum += _q * delta
		var s: Dictionary = _sakeet[n.sae]
		s.sum += _q * delta
		s.w += delta
	else:
		_q = 0.0
	for s: Dictionary in _sakeet:
		if s.arvio == "" and _t > float(s.e):
			_arvioi(s)
	if _t < _loppu:
		score = clampf(_sum / maxf(_paino, 0.01) + _lisa, 0.0, 1.0)


func _arvioi(s: Dictionary) -> void:
	var q: float = float(s.sum) / maxf(float(s.w), 0.01)
	if q >= HYVA:
		_putki += 1
		s.arvio = "hyva"
		if _hurma > 0.0:
			_lisa += HURMA_LISA
		if _putki == 3:
			_kerro(paikka.get("huuto", "KOKO TALO RAIKUU!"), Color(1.0, 0.85, 0.25))
			_hurmos(true)
		else:
			_kerro(["Komeasti!", "Osuu ja uppoaa!", "Vireessä!"].pick_random(), Color(0.5, 1.0, 0.5))
	elif q >= KELPO:
		s.arvio = "kelpo"
		_putki = 0
		_kerro("Ihan jees", Color(1.0, 0.95, 0.7))
	else:
		s.arvio = "huono"
		_putki = 0
		_kerro("Korvat soi...", Color(1.0, 0.45, 0.4))
		if _hurma > 0.0:
			_hurmos(false)


func _hurmos(on: bool) -> void:
	_hurma = 1.0 if on else 0.0
	if on:
		_sali_t = 2.6
		Sfx.play("aplodit_sali" if lava != null else "aplodit", -10.0)
	if lava != null:
		lava.hurma = _hurma
		lava.yleiso_mukana(on)


func _kerro(teksti: String, col: Color) -> void:
	_arvio = teksti
	_arvio_col = col
	_arvio_t = 1.5


## Lauluraita: kuuluu vain laulaessa, ja sävelvirhe vääntää sitä.
func _kuulu(delta: float) -> void:
	if _synt:
		_syntetisoi()
		return
	var db := -1.0 if _laulaa else -60.0
	_laulu.volume_db = move_toward(_laulu.volume_db, db, delta * (900.0 if _laulaa else 400.0))
	var v := 0.0 if absf(_virhe) < TARKKA else _virhe - signf(_virhe) * TARKKA * 0.5
	var tavoite := pow(2.0, clampf(v, -9.0, 9.0) / 12.0)
	_fx.pitch_scale = lerpf(_fx.pitch_scale, tavoite, 1.0 - exp(-25.0 * delta))


## Paikan oma kappale: rumpu ja basso tahdissa, hiljainen ohjausmelodia ja pelaajan ääni (saha ja kaksi äänitien
## resonanssia, "aa") omalla sävelellään.
func _syntetisoi() -> void:
	if _pb == null:
		return
	var i := nuotti(_t)
	var opas := C4 * pow(2.0, savel(_n[i], _t) / 12.0) if i >= 0 else 0.0
	var hz := C4 * pow(2.0, _aani / 12.0) * (1.0 + 0.006 * sin(_t * 34.0))
	var tahti := SYL * 2.0
	var kohde := 1.0 if _laulaa else 0.0
	var k1 := 2.0 * sin(PI * 720.0 / RATE)
	var k2 := 2.0 * sin(PI * 1180.0 / RATE)
	for k in _pb.get_frames_available():
		_audio_t += 1.0 / RATE
		var bt := fmod(_audio_t, tahti)
		var s := sin(_vaihe[2]) * exp(-bt * 18.0) * 0.45
		_vaihe[2] = fmod(_vaihe[2] + TAU * (55.0 + 90.0 * exp(-bt * 30.0)) / RATE, TAU)
		var basso: float = [98.0, 130.8, 110.0, 146.8][int(_audio_t / (tahti * 4.0)) % 4]
		_vaihe[1] = fmod(_vaihe[1] + basso / RATE, 1.0)
		s += (absf(_vaihe[1] * 2.0 - 1.0) * 2.0 - 1.0) * 0.16
		if opas > 0.0:
			s += sin(_audio_t * opas * TAU) * 0.03
		_voima += (kohde - _voima) * 0.003
		if _voima > 0.001:
			_vaihe[0] = fmod(_vaihe[0] + hz / RATE, 1.0)
			var saha: float = (_vaihe[0] * 2.0 - 1.0) * _voima
			_suodin[1] += k1 * (saha - _suodin[0] - 0.22 * _suodin[1])
			_suodin[0] += k1 * _suodin[1]
			_suodin[3] += k2 * (saha - _suodin[2] - 0.2 * _suodin[3])
			_suodin[2] += k2 * _suodin[3]
			s += _suodin[1] * 0.1 + _suodin[3] * 0.06 + _suodin[0] * 0.05
		_pb.push_frame(Vector2(s, s))


func _nayta(delta: float) -> void:
	_arvio_t = maxf(_arvio_t - delta, 0.0)
	_jalki.append([_t, _aani, _q if _laulaa else -1.0])
	while not _jalki.is_empty() and _t - float(_jalki[0][0]) > 1.3:
		_jalki.pop_front()
	if _laulaa:
		for k in _laulavat():
			if is_instance_valid(k) and k.get("ilmeet") != null:
				k.ilmeet.puhu(maxf(0.12, delta * 2.0))  # yli seuraavan ruudun myös hitaalla koneella
	for n: Dictionary in _n:
		if _t < float(n.e) + 0.3:
			if int(n.rivi) != _rivi:
				_rivi = n.rivi
				line.emit(rivi_teksti(biisi.lines[_rivi]))
			break
	_kuvaa(delta)
	_ui.queue_redraw()


## Hahmot, joiden suu liikkuu nyt (kasvot: ilmeet.gd): säkeistön laulajat, muuten lavan kävelijä ja duetossa Helena.
func _laulavat() -> Array:
	if not vuorossa.is_empty():
		return vuorossa
	return [laulaja] if lava == null else [lava.walker._body] + paikka.get("kuoro", [])


## Kuva: laulaja viistosti edestä (kasvot kaistan yläpuolella), alkusoiton ja hurmoksen alun ajan laulajan takaa saliin.
func _kuvaa(delta: float) -> void:
	_sali_t = maxf(_sali_t - delta, 0.0)
	if lava == null:
		return
	var salissa := _t < float(_n[0].t) - 1.2 or _sali_t > 0.0
	var k: Array = paikka.sali if salissa else paikka.kuva  # [kameran paikka, katseen kohta, fov]
	_cam.fov = k[2]
	_cam.position = k[0] + (Vector3(0, 0.03 * sin(_t), 0) if salissa else Vector3(0.12 * sin(_t * 0.35), 0, 0.2 * sin(_t * 0.23)))
	_cam.look_at(lava.to_global(k[1]))


func _lopeta() -> void:
	_done = true
	_saestys.stop()
	if _laulu != null:  # syntetisoidussa kappaleessa ei ole lauluraitaa
		_laulu.stop()
	finished.emit(score)


# --- Piirto ---------------------------------------------------------------------------------------------------------

func _y(p: float) -> float:
	return remap(p, ALA, YLA, VIIVA_Y.y, VIIVA_Y.x)


func _savel_y(y: float) -> float:
	return remap(y, VIIVA_Y.y, VIIVA_Y.x, ALA, YLA)


func _x(t: float) -> float:
	return NYT_X + (t - _t) * PX_S


func _piirra() -> void:
	var c := _ui
	var f := ThemeDB.fallback_font
	var tausta := StyleBoxFlat.new()
	tausta.bg_color = Color(0.05, 0.04, 0.11, 0.8)
	tausta.set_corner_radius_all(14)
	tausta.set_border_width_all(2)
	tausta.border_color = Color(1.0, 0.8, 0.3, 0.9) if _hurma > 0.0 else Color(0.5, 0.5, 0.75, 0.6)
	c.draw_style_box(tausta, KAISTA)
	for p in range(int(ALA) + 1, int(YLA), 2):
		c.draw_line(Vector2(130.0, _y(p)), Vector2(KAISTA.end.x - 14.0, _y(p)), Color(1, 1, 1, 0.06), 1.0)
	# Sävelviiva ja sanat.
	for i in _n.size():
		var n: Dictionary = _n[i]
		var x0 := _x(n.t)
		var x1 := _x(n.e)
		if x1 < 130.0 or x0 > KAISTA.end.x - 14.0:
			continue
		var nyt: bool = _t >= float(n.t) and _t < float(n.e)
		var pts := PackedVector2Array()
		for k in 13:
			var t := lerpf(n.t, n.e, k / 12.0)
			var x := _x(t)
			if x >= 130.0 and x <= KAISTA.end.x - 14.0:
				pts.append(Vector2(x, _y(savel(n, t))))
		var col := Color(1.0, 0.82, 0.3) if nyt else (Color(0.45, 0.45, 0.6) if _t > float(n.e) else Color(0.5, 0.72, 1.0))
		if pts.size() > 1:
			c.draw_polyline(pts, Color(0, 0, 0, 0.5), 18.0, true)
			c.draw_polyline(pts, col.darkened(0.35), 14.0, true)
			c.draw_polyline(pts, col, 9.0, true)
		if x0 >= 130.0 and x0 < KAISTA.end.x - 60.0:
			var sc := Color.WHITE if not nyt else Color(1.0, 0.9, 0.35)
			# Sana mahtuu ennen seuraavaa: pienempi fontti lyhyillä nuoteilla.
			var tila := (_x(_n[i + 1].t) if i + 1 < _n.size() else INF) - x0 - 9.0
			var lev := f.get_string_size(n.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x
			var fs := clampi(int(23.0 * minf(1.0, tila / lev)), 13, 23)
			if x0 + lev * fs / 23.0 > KAISTA.end.x - 10.0:
				continue
			c.draw_string(f, Vector2(x0, 642.0), n.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(sc, 0.45 if _t > float(n.e) else 1.0))
	# Laulukohta, oman äänen jälki ja pallo.
	c.draw_line(Vector2(NYT_X, KAISTA.position.y + 8.0), Vector2(NYT_X, 618.0), Color(1, 1, 1, 0.45), 2.0)
	for k in range(1, _jalki.size()):
		if float(_jalki[k][2]) < 0.0 or float(_jalki[k - 1][2]) < 0.0:
			continue
		var a := Vector2(_x(_jalki[k - 1][0]), _rajaa_y(_jalki[k - 1][1]))
		if a.x < 130.0:
			continue
		c.draw_line(a, Vector2(_x(_jalki[k][0]), _rajaa_y(_jalki[k][1])), Color(_laatuvari(_jalki[k][2]), 0.85), 4.0)
	var pallo := Vector2(NYT_X, _rajaa_y(_aani))
	var pc := _laatuvari(_q) if nuotti(_t) >= 0 else Color(0.85, 0.9, 1.0)
	if _laulaa:
		c.draw_circle(pallo, 21.0 + 3.0 * sin(_t * 18.0), Color(pc, 0.3))
	c.draw_circle(pallo, 13.0, Color(0.05, 0.05, 0.08))
	c.draw_circle(pallo, 11.0, pc if _laulaa else Color(0.45, 0.47, 0.55))
	c.draw_circle(pallo - Vector2(3.5, 4.0), 3.5, Color(1, 1, 1, 0.7))
	# Ilma: mittari kaistan vasemmassa reunassa.
	var m := Rect2(62.0, 506.0, 24.0, 106.0)
	c.draw_rect(m.grow(3.0), Color(0, 0, 0, 0.6))
	var ic := Color(1.0, 0.35, 0.3) if _haukkoo or _ilma < 0.2 else Color(0.45, 0.8, 1.0)
	c.draw_rect(Rect2(m.position.x, m.end.y - m.size.y * _ilma, m.size.x, m.size.y * _ilma), ic)
	c.draw_rect(Rect2(m.position.x + 3.0, m.end.y - m.size.y * _ilma, 5.0, m.size.y * _ilma), Color(1, 1, 1, 0.25))
	c.draw_string(f, Vector2(44.0, 498.0), "ILMA", HORIZONTAL_ALIGNMENT_CENTER, 60.0, 16, Color(1, 1, 1, 0.85))
	c.draw_string(f, Vector2(34.0, 640.0), "HENGITÄ!" if _haukkoo else "%d s" % ceili(_ilma * ILMA_S), HORIZONTAL_ALIGNMENT_CENTER, 90.0, 16, ic)
	# Tilanne ylhäällä ja säkeen arvio kaistan yllä.
	# Oikealla laatassa: vasemmalla ylhäällä on karaokeruudun sanat (V-751).
	var tila := "KARAOKE · %s    %d %%" % [biisi.title, roundi(score * 100.0)]
	var tw := f.get_string_size(tila, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	var tr := Rect2(W - tw - 48.0, 16.0, tw + 32.0, 72.0)
	c.draw_rect(tr, Color(0.05, 0.05, 0.1, 0.72))
	c.draw_rect(tr, Color(1.0, 0.82, 0.25, 0.6), false, 1.5)
	c.draw_string(f, tr.position + Vector2(16.0, 28.0), tila, HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
	for k in 3:
		var pp := Vector2(tr.get_center().x - 30.0 + k * 30.0, tr.position.y + 52.0)
		c.draw_circle(pp, 11.0, Color(0, 0, 0, 0.6))
		c.draw_circle(pp, 8.0, Color(1.0, 0.82, 0.25) if _putki > k else Color(0.3, 0.3, 0.38))
	if _arvio_t > 0.0:
		var a := clampf(_arvio_t / 0.4, 0.0, 1.0)
		var koko := 46 if _arvio.ends_with("RAIKUU!") else 34
		var ay := 456.0 - (1.5 - _arvio_t) * 10.0
		c.draw_string_outline(f, Vector2(0, ay), _arvio, HORIZONTAL_ALIGNMENT_CENTER, W, koko, 10, Color(0, 0, 0, a))
		c.draw_string(f, Vector2(0, ay), _arvio, HORIZONTAL_ALIGNMENT_CENTER, W, koko, Color(_arvio_col, a))


func _rajaa_y(p: float) -> float:
	return clampf(_y(p), KAISTA.position.y + 14.0, 618.0)


static func _laatuvari(q: float) -> Color:
	return Color(1.0, 0.3, 0.25).lerp(Color(1.0, 0.85, 0.3), clampf(q * 2.0, 0.0, 1.0)) if q < 0.5 else Color(1.0, 0.85, 0.3).lerp(Color(0.35, 1.0, 0.45), q * 2.0 - 1.0)
