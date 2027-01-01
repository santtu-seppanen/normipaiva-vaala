extends Node3D
## Golfkierros pelimaailmassa 3D:nä (golf_rata.gd = rata oikeassa maastossa, golf_fysiikka.gd = pallon rata, golf_lyonti.gd =
## lyöntiliike). Kutsuja luo pelin, antaa radan ja pelaajat ja lisää pelin radan lapseksi (sama kehys).
##
## Lyönti kolmella painalluksella: 1) heilahdus käyntiin, voima nousee mittarissa ja maila taakse, 2) voima lukkoon, mittari
## palaa, 3) osuma viivan kohdalla. Aikainen painallus vetää vasemmalle, myöhäinen oikealle, ja huono osuma on ohut.
## Vastustajat käyttävät samaa fysiikkaa: he etsivät voiman ja suunnan laskemalla, ja taso (taso.suunta, taso.voima,
## taso.kaarre) lisää virheen. Vuoro: aukeama edellisen reiän tuloksen mukaan, sitten kauimpana kupista oleva.
##
## laji "kierros" = väylät `vaylat` (tuloskortti lopussa), "harjoitus" = `palloja` lyöntiä suoraan pellolle (pisin lasketaan).
## finished(tulos): {laji, luovutti, tulokset: {id: [lyönnit]}, sijat: [id...], pisin, holarit}.

signal finished(tulos: Dictionary)

const B := preload("res://scripts/build.gd")
const MG := preload("res://scripts/mg_draw.gd")
const Looks := preload("res://scripts/looks.gd")
const Liiketyyli := preload("res://scripts/liiketyyli.gd")
const Fys := preload("res://scripts/golf_fysiikka.gd")
const HIIRI := 0.0011  # rad/px: hiirellä tähtäys
const Mallit := preload("res://scripts/golf_mallit.gd")
const Lyonti := preload("res://scripts/golf_lyonti.gd")
const Rata := preload("res://scripts/golf_rata.gd")
const Riemu := preload("res://scripts/riemu.gd")
const Kupla := preload("res://scripts/bubble.gd")

const MAILAJARJ := ["rauta", "wedge", "putti"]
const NOUSU := 1.15  # voima 0 -> 1 (s)
const OSUMA_ALA := -0.12  # mittari kulkee näin pitkälle viivan yli ennen osumaa
const PUHDAS := 0.14  # |virhe| alle tämän = puhdas osuma
const ANNETTU := 0.45  # lyhyempi putti annetaan (m)
const NIMET := {-3: "ALBATROSSI", -2: "KOTKA", -1: "BIRDIE", 0: "PAR", 1: "BOGI", 2: "TUPLABOGI", 3: "TRIPLA"}
const PINTANIMI := {"tii": "tii", "vayla": "väylä", "griini": "griini", "raffi": "pitkä heinä", "metsa": "metsä", "sora": "sora",
	"asfaltti": "asfaltti", "nurmikko": "nurmikko"}

var rata: Node3D  # golf_rata.gd (setup ja rakenna tehty)
## [{id, nimi, look, ihminen, taso: {suunta, voima, kaarre, katto}, jutut: {hyva, huono, vesi, reika, muut}}]
var pelaajat: Array = []
var laji := "kierros"
var vaylat: Array = []  # tyhjä = kaikki
var palloja := 5  # harjoitus
var harjoitus_paikka := Vector3.ZERO
var harjoitus_suunta := Vector3(-1, 0, 0)
var drunk := 0.0
var tuulta := 3.0  # suurin tuuli (m/s)
var siemen := 0  # 0 = satunnainen
var kerronta := {}  # {alku: [...], vayla: {0: "..."}, loppu: ...}
var automaatti := false  # testi: ihmisen lyönnit laskee tekoäly
var nopeus := 1.0  # testi: toisto nopeampi
## Kilpailu (Neittävän Open): edellisen ryhmän tulokset [{id, nimi, look, taso, jutut, valmiit: [lyönnit väylittäin]}]. Tyhjä = tavallinen
## kierros. Jokaisen väylän jälkeen näytetään tulostaulu, ja kärjen tasatulos ratkaistaan uusintaväylällä.
var kilpailijat: Array = []
var kisan_nimi := ""
var osuma_cb := Callable()  # (tapahtuma) -> void: seinä, ikkuna, auto (yögolf)

var _rng := RandomNumberGenerator.new()
var _cam: Camera3D
var _prev_cam: Camera3D
var _hud: CanvasLayer
var _hud_c: Control
var _keys: Control
var _pallo: Node3D
var _vana: MeshInstance3D
var _vana_p := PackedVector3Array()
var _lyo: RefCounted  # golf_lyonti.gd: lyövä hahmo
var _vuorossa: Dictionary = {}
var _vaihe := ""  # esittely, tahtays, voima, osuma, lento, tulos, kortti
var viimeisin := {}  # viimeisin lyönti (testi)
var _ohi := false
var _maila := "rauta"
var _suunta := Vector3(0, 0, 1)
var _mittari := 0.0
var _voima := 0.0
var _osuma_t := 0.0
var _painettu := false
var _virhe := 0.0
var _tarve := 0.0  # voima, jolla pallo yltää kohteeseen
var _kohde := Vector3.ZERO
var _teksti := ""
var _teksti_t := 0.0
var _iso := ""
var iso_y := 0.30  # ison sanan korkeus ruudulla (yögolf: alalaidassa, asukas huutaa ylhäällä)
var _iso_t := 0.0
var _t := 0.0
var _ohita := false
var _ck := Transform3D()  # kameran tavoite
var _cv := 6.0  # kameran seurannan nopeus
var _fov := 55.0
var _tarina := 0.0
var _hiukkaset: Array = []
var _pisin := 0.0
var _harj: Array = []
var _holarit: Array = []
var _kortti := false
var _hiiri_tahtaa := false  # pelaajan oma tähtäys käynnissä
var _taulu := -1  # tulostaulu näkyvissä: pelattuja väyliä
var _uusinta := ""  # uusintaväylän voittaja (id)


func _ready() -> void:
	add_to_group("minipeli")
	if siemen != 0:
		_rng.seed = siemen
	else:
		_rng.randomize()
	_prev_cam = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_cam.fov = _fov
	_cam.near = 0.06
	_cam.far = 1200.0
	add_child(_cam)
	_cam.current = true
	_pallo = Node3D.new()
	_pallo.name = "Pallo"
	add_child(_pallo)
	_pallo.add_child(Mallit.pallo(1.0))
	_vana = MeshInstance3D.new()
	_vana.mesh = ImmediateMesh.new()
	var vm := StandardMaterial3D.new()
	vm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vm.vertex_color_use_as_albedo = true
	vm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_vana.material_override = vm
	_vana.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_vana)
	for p: Dictionary in pelaajat:
		_luo_pelaaja(p)
	if vaylat.is_empty():
		vaylat = range(rata.vaylia())
	_build_hud()
	_peli()


func _luo_pelaaja(p: Dictionary) -> void:
	var c := Looks.make(self, p.look)
	Liiketyyli.rento(c)
	c.play("Idle", 0.0)
	p.hahmo = c
	p.kupla = B.bubble(c, Vector3(0, float((p.look as Dictionary).get("height", 1.8)) + 0.28, 0))
	p.kupla_t = 0.0
	p.tulos = []
	p.lyonnit = 0
	p.valmis = false
	p.pallo = Vector3.ZERO
	if not p.has("taso"):
		p.taso = {"suunta": 0.25, "voima": 0.05, "kaarre": 0.0, "katto": 1.0}


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 6
	add_child(_hud)
	_hud_c = Control.new()
	_hud_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_c.mouse_filter = Control.MOUSE_FILTER_IGNORE  # hiiren liike tähtää (_unhandled_input), klikkaus luetaan _process:ssa
	_hud_c.draw.connect(_draw_hud)
	_hud.add_child(_hud_c)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.oma_hiiri = {"jump": "Hiiri vasen"}  # paina
	_keys.compact = true
	_keys.centered = true
	_hud.add_child(_keys)


# --- Pelin kulku ------------------------------------------------------------------------------------------------------

func _peli() -> void:
	await get_tree().process_frame
	if laji == "harjoitus":
		await _harjoitus()
	else:
		for k in vaylat.size():
			await _pelaa_vayla(vaylat[k])
			if _ohi:
				return
			if not kilpailijat.is_empty():
				await _tulostaulu(k + 1)
				if _ohi:
					return
		if not kilpailijat.is_empty():
			await _uusintavayla()
			if _ohi:
				return
		else:
			await _tuloskortti()
	if not _ohi:
		_lopeta(false)


func _pelaa_vayla(i: int) -> void:
	rata.valitse(i)
	var a := _rng.randf() * TAU
	rata.tuuli = Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.0, tuulta)
	var tii: Vector3 = rata.tii_paikka()
	for p: Dictionary in pelaajat:
		p.lyonnit = 0
		p.valmis = false
		p.pallo = tii + Vector3.UP * (Fys.R + 0.014)
		p.avattu = false
	_pallo.visible = false
	_kohde = rata.kohde(tii, Fys.matka("rauta", 1.0))
	_suunta = _vaaka(_kohde - tii)
	_vuorossa = _aukeama()
	_ryhma(tii, _suunta, _vuorossa)
	await _esittely(i)
	while not _ohi:
		var p := _seuraava()
		if p.is_empty():
			break
		await _vuoro(p)
	if _ohi:
		return
	for p: Dictionary in pelaajat:
		p.tulos.append(p.lyonnit)
	_vaihe = "tulos"
	await _odota(1.2)


# --- Kilpailu ---------------------------------------------------------------------------------------------------------

## Kaikkien tilanne n väylän jälkeen, paras ensin: [{id, nimi, summa, tulos}]. Tasatilanteessa myöhempi väylä ratkaisee järjestyksen.
func tilanne(n: int) -> Array:
	var o: Array = []
	for p: Dictionary in pelaajat + kilpailijat:
		var t: Array = (p.get("valmiit", p.get("tulos", [])) as Array).slice(0, n)
		var s := 0
		for x: int in t:
			s += x
		o.append({"id": p.id, "nimi": p.nimi, "summa": s, "tulos": t})
	o.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.summa != b.summa:
			return a.summa < b.summa
		for k in range(n - 1, -1, -1):
			if a.tulos[k] != b.tulos[k]:
				return a.tulos[k] < b.tulos[k]
		return a.id == "pelaaja")
	if _uusinta != "":
		for k in o.size():
			if o[k].id == _uusinta:
				o.push_front(o.pop_at(k))
				break
	return o


func _tulostaulu(n: int) -> void:
	_vaihe = "taulu"
	_taulu = n
	Sfx.play("paperi", -6.0)
	_ck = _kamera_kohta(rata.kuppi + Vector3(7, 3.0, 9), rata.kuppi + Vector3.UP)
	_leikkaa()
	await _odota(0.8)
	_ohita = false
	var t0 := _t
	while not _ohi and not _ohita:
		await get_tree().process_frame
		if automaatti and _t - t0 > 1.0:
			break
	_taulu = -1


## Kärjen tasatulos, jossa ihminen on mukana: lyhin väylä uudestaan kaksin, kunnes toinen voittaa. Kolmannen tasapelin jälkeen Esan
## mittanauha: ihminen voittaa, koska hänen pallonsa on aina lähempänä (Esan mukaan).
func _uusintavayla() -> void:
	var j := tilanne(vaylat.size())
	var tasan := j.filter(func(x: Dictionary) -> bool: return x.summa == j[0].summa)
	var oma: Array = pelaajat.filter(func(p: Dictionary) -> bool: return p.get("ihminen", false))
	if tasan.size() < 2 or oma.is_empty() or not tasan.any(func(x: Dictionary) -> bool: return x.id == oma[0].id):
		return
	var vid: String = (tasan.filter(func(x: Dictionary) -> bool: return x.id != oma[0].id)[0] as Dictionary).id
	var alku := pelaajat.duplicate()
	var vastus: Dictionary = {}
	for p: Dictionary in pelaajat + kilpailijat:
		if p.id == vid:
			vastus = p
	var uusi: bool = not vastus.has("hahmo")
	if uusi:
		_luo_pelaaja(vastus)
	for p: Dictionary in alku:
		if p != oma[0] and p != vastus:
			p.hahmo.visible = false
	var ennen := {"o": (oma[0].tulos as Array).duplicate(), "v": (vastus.tulos as Array).duplicate()}
	pelaajat = [oma[0], vastus]
	var lyhin: int = vaylat[0]
	for i: int in vaylat:
		if int(rata.vayla(i).par) < int(rata.vayla(lyhin).par):
			lyhin = i
	_iso = "UUSINTAVÄYLÄ"
	_iso_t = 3.0
	for kierros in 3:
		_sano_teksti("%s ja sinä tasan. Yksi väylä, kaksi lyöjää." % vastus.nimi if kierros == 0 else "Yhä tasan. Sama väylä uudestaan.", 4.0)
		await _pelaa_vayla(lyhin)
		if _ohi:
			return
		var a: int = oma[0].tulos[-1]
		var b: int = vastus.tulos[-1]
		if a != b:
			_uusinta = oma[0].id if a < b else vid
			break
	if _uusinta == "":
		_uusinta = oma[0].id
	oma[0].tulos = ennen.o
	vastus.tulos = ennen.v
	pelaajat = alku
	for p: Dictionary in alku:
		p.hahmo.visible = true
	await _tulostaulu(vaylat.size())


## Tulostaulu: vanerilevy puutolpissa, liitu ja jokaisen lyönnit väylittäin. Oma rivi on alleviivattu.
func _piirra_taulu(ci: CanvasItem, s: Vector2) -> void:
	var j := tilanne(_taulu)
	var w := minf(780.0, s.x - 60.0)
	var h := 128.0 + 44.0 * j.size()
	var r := Rect2((s.x - w) / 2.0, (s.y - h) / 2.0 - 26.0, w, h)
	for x: float in [r.position.x + 60.0, r.end.x - 84.0]:  # riukutolpat
		ci.draw_rect(Rect2(x, r.position.y - 26.0, 24.0, h + 150.0), Color(0.36, 0.26, 0.17))
		ci.draw_rect(Rect2(x, r.position.y - 26.0, 7.0, h + 150.0), Color(0.52, 0.39, 0.26))
	MG.wood(ci, r, Color(0.20, 0.25, 0.21), 17.0, 5)
	ci.draw_rect(r, Color(0.45, 0.32, 0.2), false, 9.0)
	ci.draw_rect(r.grow(-5.0), Color(0.1, 0.12, 0.1, 0.6), false, 2.0)
	for q: Vector2 in [Vector2(14, 14), Vector2(w - 14, 14), Vector2(14, h - 14), Vector2(w - 14, h - 14)]:
		ci.draw_circle(r.position + q, 4.0, Color(0.72, 0.72, 0.70))
	var f := ThemeDB.fallback_font
	var liitu := Color(0.95, 0.95, 0.88)
	ci.draw_string(f, r.position + Vector2(0, 44), kisan_nimi, HORIZONTAL_ALIGNMENT_CENTER, w, 30, Color(1.0, 0.86, 0.45))
	ci.draw_string(f, r.position + Vector2(0, 68), "väylän %d jälkeen, liitu: Esa" % _taulu if _taulu < vaylat.size() else "LOPPUTULOS" + (", uusintaväylä pelattu" if _uusinta != "" else ""),
		HORIZONTAL_ALIGNMENT_CENTER, w, 16, liitu.darkened(0.2))
	var n := vaylat.size()
	var x0 := r.position.x + 300.0
	var sar := (w - 300.0 - 130.0) / maxf(n, 1.0)
	var y := r.position.y + 96.0
	for k in n:
		ci.draw_string(f, Vector2(x0 + sar * k, y), "%d" % (int(vaylat[k]) + 1), HORIZONTAL_ALIGNMENT_CENTER, sar, 17, liitu.darkened(0.25))
	ci.draw_string(f, Vector2(x0 + sar * n, y), "yht.", HORIZONTAL_ALIGNMENT_CENTER, 100, 17, liitu.darkened(0.25))
	for k in j.size():
		var e: Dictionary = j[k]
		var yy := y + 36.0 + 44.0 * k
		var oma: bool = e.id == "pelaaja"
		var c := Color(1.0, 0.9, 0.55) if oma else liitu
		ci.draw_string(f, Vector2(r.position.x + 40, yy), "%d." % (k + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, c)
		ci.draw_string(f, Vector2(r.position.x + 86, yy), String(e.nimi), HORIZONTAL_ALIGNMENT_LEFT, 200, 24, c)
		for i in (e.tulos as Array).size():
			var ero: int = int(e.tulos[i]) - int(rata.vayla(vaylat[i]).par)
			var cx := x0 + sar * (i + 0.5)
			if ero < 0:  # alle par: ympyrä
				ci.draw_arc(Vector2(cx, yy - 8), 17, 0, TAU, 28, Color(0.55, 0.95, 0.6), 2.0, true)
			ci.draw_string(f, Vector2(x0 + sar * i, yy), str(e.tulos[i]), HORIZONTAL_ALIGNMENT_CENTER, sar, 24, c)
		ci.draw_string(f, Vector2(x0 + sar * n, yy), str(e.summa), HORIZONTAL_ALIGNMENT_CENTER, 100, 27, c)
		if oma:
			ci.draw_line(Vector2(r.position.x + 38, yy + 8), Vector2(r.end.x - 38, yy + 7), Color(1.0, 0.9, 0.55, 0.55), 2.0)


## Aukeama: edellisen reiän paras ensin (ensimmäisellä reiällä listan järjestys).
func _aukeama() -> Dictionary:
	var j := pelaajat.duplicate()
	var alku := {}
	for k in j.size():
		alku[j[k].id] = k
	j.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var x: Array = a.tulos
		var y: Array = b.tulos
		if x.is_empty() or x[-1] == y[-1]:
			return alku[a.id] < alku[b.id]
		return x[-1] < y[-1])
	for k in j.size():
		j[k].jarj = k
	return j[0]


func _seuraava() -> Dictionary:
	var paras := {}
	var pd := -1.0
	for p: Dictionary in pelaajat:
		if p.valmis:
			continue
		var d: float = 10000.0 - p.jarj if not p.avattu else _etaisyys(p.pallo)
		if d > pd:
			pd = d
			paras = p
	return paras


func _etaisyys(p: Vector3) -> float:
	return Vector2(p.x - rata.kuppi.x, p.z - rata.kuppi.z).length()


static func _vaaka(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z).normalized()


func _vuoro(p: Dictionary) -> void:
	_vuorossa = p
	_tarina = 0.0
	_pallo.visible = true
	_pallo.position = p.pallo
	_vana_p.clear()
	_piirra_vana()
	var ratkaisu := _ratkaise(p)
	_maila = ratkaisu.maila
	_suunta = ratkaisu.suunta
	_kohde = ratkaisu.kohde
	_paivita_tarve()
	_ryhma(p.pallo, _suunta, p)
	_asetu(p)
	_kamera_tahtays(true)
	var ihminen: bool = p.get("ihminen", false) and not automaatti
	if ihminen:
		await _ihminen(p)
	else:
		_vaihe = "vastustaja"
		if p.avattu == false and not (p.get("jutut", {}) as Dictionary).get("avaus", []).is_empty() and _rng.randf() < 0.6:
			_sano(p, (p.jutut.avaus as Array)[_rng.randi() % (p.jutut.avaus as Array).size()])
		await _odota(1.1)
		if _ohi:
			return
		var taso: Dictionary = p.taso
		var kk: float = taso.get("putti", 1.0) if _maila == "putti" else 1.0
		_virhe = clampf(_rng.randfn(0.0, float(taso.suunta) * kk), -1.0, 1.0)
		if _maila == "rauta" and _rng.randf() < float(taso.get("kaarre", 0.0)):
			_virhe = _rng.randf_range(0.7, 1.0)
		_voima = clampf(ratkaisu.voima * (1.0 + _rng.randfn(0.0, float(taso.voima) * kk)), 0.03, 1.05)
		if automaatti and p.get("ihminen", false):
			_virhe *= 0.4
		await _taakse(0.75)
		await _alas(0.36)
	if _ohi:
		return
	await _lyonti(p)


## Voima, jolla pallo yltää kohteeseen valitulla mailalla (merkki mittarissa).
func _paivita_tarve() -> void:
	var p: Vector3 = _vuorossa.pallo
	var d := Vector2(_kohde.x - p.x, _kohde.z - p.z).length()
	var pn: String = rata.pinta(p.x, p.z)
	_tarve = Fys.voima(_maila, d, pn) if _maila != "putti" else Fys.voima("putti", d + 0.2)


# --- Ihmisen lyönti ---------------------------------------------------------------------------------------------------

func _ihminen(p: Dictionary) -> void:
	while not _ohi:
		_vaihe = "tahtays"
		_hiiri_tahtaa = true
		_painettu = false
		_mittari = 0.0
		_asetu(p)
		while not _ohi and not _painettu:
			await get_tree().process_frame
			var dt := get_process_delta_time()
			var a := Input.get_axis("left", "right")
			if absf(a) > 0.1:
				suuntaa(a * dt * (0.10 if Input.is_action_pressed("sprint") else 0.34) * (0.5 if _maila == "putti" else 1.0))
			if Input.is_action_just_pressed("forward") or Syote.rulla() > 0:
				vaihda_maila(-1)
			elif Input.is_action_just_pressed("back") or Syote.rulla() < 0:
				vaihda_maila(1)
			if drunk > 0.05:
				suuntaa(sin(_t * 1.7) * drunk * dt * 0.12)
			_kamera_tahtays()
			_lyo.asento(0.0, 1.0)
		if _ohi:
			return
		# Voima: mittari nousee ja maila nousee mukana.
		_vaihe = "voima"
		_painettu = false
		_kamera_lyonti()
		while not _ohi and not _painettu and _mittari < 1.0:
			await get_tree().process_frame
			_mittari = minf(1.0, _mittari + get_process_delta_time() / NOUSU * (1.0 + drunk * 0.35 * sin(_t * 5.0)))
			_lyo.asento(minf(1.0, _mittari * 1.15 + 0.02), _mittari)
		_voima = _mittari  # yläraja: täysi voima lukkiutuu itsestään
		if _ohi:
			return
		if _voima < 0.03:
			_sano_teksti("Heilahdus keskeytyi.", 1.2)
			continue
		break
	# Osuma: mittari palaa viivalle, painallus sen kohdalla.
	_vaihe = "osuma"
	_painettu = false
	_virhe = 99.0
	var kesto := (0.46 + 0.52 * _voima) * (1.0 if _maila != "putti" else 1.15)
	var osuma_h := kesto + 0.06
	_osuma_t = 0.0
	var viuhu := false
	while not _ohi and _osuma_t < osuma_h:
		await get_tree().process_frame
		_osuma_t += get_process_delta_time() * (1.0 + drunk * 0.3 * sin(_t * 7.0))
		_mittari = maxf(_voima * (1.0 - _osuma_t / kesto), OSUMA_ALA)
		if _painettu and _virhe > 90.0:
			var m := _voima * (1.0 - _osuma_t / kesto)
			_virhe = clampf(-m / 0.24, -1.0, 1.0)
			if absf(_virhe) < PUHDAS:
				_virhe = 0.0
			Sfx.nappi("valinta", -8.0, 1.4)
		var s := _osuma_t - (osuma_h - 0.3)
		if s > 0.0:
			if not viuhu and _maila != "putti":
				viuhu = true
				Sfx.play("golf_viuhu", lerpf(-22.0, -9.0, _voima))
			_lyo.asento(Lyonti.alas_vaihe(minf(s, 0.299)), _voima)
	if _virhe > 90.0:
		_virhe = 1.0 if _rng.randf() < 0.7 else -1.0  # ei painallusta: myöhässä


## Painallus (näppäin, hiiri tai testi).
func paina() -> void:
	match _vaihe:
		"tahtays", "voima", "osuma":
			_painettu = true
		_:
			_ohita = true


func suuntaa(rad: float) -> void:
	_suunta = _suunta.rotated(Vector3.UP, -rad)
	var p: Vector3 = _vuorossa.pallo
	var d := Vector2(_kohde.x - p.x, _kohde.z - p.z).length()
	var k := p + _suunta * d
	_kohde = Vector3(k.x, rata.maa(k.x, k.z), k.z)
	_lyo.aseta(p, _suunta, _maa3)


func vaihda_maila(d: int) -> void:
	var i := clampi(MAILAJARJ.find(_maila) + d, 0, 2)
	if MAILAJARJ[i] == _maila:
		return
	_maila = MAILAJARJ[i]
	Sfx.nappi("liike")
	_laske_kohde()
	_asetu(_vuorossa)


## Kohde nykyisellä mailalla ja suunnalla: kuppi, jos suunta osuu sinne, muuten mailan täysi kantama.
func _laske_kohde() -> void:
	var p: Vector3 = _vuorossa.pallo
	var yli := Fys.matka(_maila, 1.0, rata.pinta(p.x, p.z)) if _maila != "putti" else 48.0
	var d := minf(_etaisyys(p), yli)
	var k := p + _suunta * d
	_kohde = Vector3(k.x, rata.maa(k.x, k.z), k.z)
	_paivita_tarve()


# --- Vastustajan ratkaisu ---------------------------------------------------------------------------------------------

## Maila, suunta ja voima, jolla pallo päätyy kohteeseen ilman virhettä: kokeillaan samalla fysiikalla ja korjataan.
func _ratkaise(p: Dictionary) -> Dictionary:
	var q: Vector3 = p.pallo
	var pn: String = rata.pinta(q.x, q.z)
	var d := _etaisyys(q)
	var katto: float = p.taso.get("katto", 1.0)
	var m := "rauta"
	if pn == "griini" or (d < 11.0 and pn == "vayla"):
		m = "putti"
	elif d < Fys.matka("wedge", 0.97, pn):
		m = "wedge"
	var yli := Fys.matka(m, 1.0, pn) * (katto if m == "rauta" else 1.0)
	var koh: Vector3 = rata.kohde(q, yli) if m == "rauta" else rata.kuppi
	var su := _vaaka(koh - q)
	var kd := Vector2(koh.x - q.x, koh.z - q.z).length()
	if kd > yli:
		koh = q + su * yli
		koh.y = rata.maa(koh.x, koh.z)
		kd = yli
	var v := Fys.voima(m, kd + (0.25 if m == "putti" else 0.0), pn if m != "putti" else "vayla")
	var paras := {"maila": m, "suunta": su, "voima": v, "kohde": koh}
	var pv := INF
	var kulmat := [0.0]
	for kierros in 5:
		var s := su.rotated(Vector3.UP, kulmat[0])
		var l: Array = Fys.lahto(m, v, s, 0.0, pn)
		var r: Dictionary = Fys.laske(rata, q, l[0], l[1], rata.tuuli)
		var e := Vector2(r.loppu.x - koh.x, r.loppu.z - koh.z).length()
		if r.tila == "reika":
			return {"maila": m, "suunta": s, "voima": v, "kohde": koh}
		if r.tila == "vesi":
			e += 60.0
		if e < pv:
			pv = e
			paras = {"maila": m, "suunta": s, "voima": v, "kohde": koh}
		if e < (0.12 if m == "putti" else 2.0):
			break
		var ero := Vector3(r.loppu.x - q.x, 0, r.loppu.z - q.z)
		var pit := maxf(ero.dot(su), 0.3)
		var sivu := ero.dot(su.cross(Vector3.UP))
		kulmat[0] += clampf(atan2(sivu, pit), -0.25, 0.25) * 0.9
		if r.tila == "vesi":
			v = minf(v * 1.12, katto)
		else:
			var tav := kd + (0.22 if m == "putti" else 0.0)
			v = clampf(Fys.voima(m, clampf(Fys.matka(m, v, pn) * tav / pit, 0.2, yli), pn if m != "putti" else "vayla"), 0.02, 1.0)
	# Puu tai vesi tiellä: haetaan suunta, josta pääsee läpi.
	if pv > 14.0 and m != "putti":
		for k: float in [-0.10, 0.10, -0.2, 0.2, -0.32, 0.32]:
			var s := su.rotated(Vector3.UP, k)
			for vv: float in [v, minf(v * 1.1, 1.0), v * 0.6]:
				var l: Array = Fys.lahto(m, vv, s, 0.0, pn)
				var r: Dictionary = Fys.laske(rata, q, l[0], l[1], rata.tuuli)
				var e := Vector2(r.loppu.x - koh.x, r.loppu.z - koh.z).length() + (60.0 if r.tila == "vesi" else 0.0)
				if e < pv - 2.0:
					pv = e
					paras = {"maila": m, "suunta": s, "voima": vv, "kohde": koh}
	return paras


# --- Hahmot -----------------------------------------------------------------------------------------------------------

func _maa3(p: Vector3) -> float:
	return rata.maa(p.x, p.z)


## Lyöjä pallon viereen maila kädessä.
func _asetu(p: Dictionary) -> void:
	if _lyo == null or _lyo.ch != p.hahmo:
		if _lyo != null:
			_lyo.vapauta()
			_lyo.ch.play("Idle", 0.0)
		_lyo = Lyonti.new(p.hahmo, _maila)
	elif _lyo.tyyppi != _maila:
		_lyo.vaihda(_maila)
	p.hahmo.visible = true
	_lyo.aseta(p.pallo, _suunta, _maa3)
	_lyo.asento(0.0, 1.0)


## Muut seisovat sivussa lyöjää vastapäätä (oikealla puolella), kasvot palloon.
func _ryhma(pallo: Vector3, suunta: Vector3, lyoja: Dictionary) -> void:
	var o := suunta.cross(Vector3.UP).normalized()
	var k := 0
	var lahella := _etaisyys(pallo) < 9.0
	for p: Dictionary in pelaajat:
		if p == lyoja:
			continue
		var c: Node3D = p.hahmo
		if _lyo != null and _lyo.ch == c:
			_lyo.vapauta()
			_lyo = null
			c.play("Idle", 0.0)
		var q := pallo + o * (2.6 + 0.95 * k) + suunta * (1.5 - 0.35 * k)
		if lahella:  # griinillä kupin takana sivussa, ei puttilinjalla
			q = rata.kuppi + suunta * (2.2 + 0.5 * k) + o * (1.5 + 1.0 * k) * (1.0 if k % 2 == 0 else -1.0)
		q.y = rata.maa(q.x, q.z)
		c.position = q
		c.rotation.y = B.yaw_to(_vaaka(pallo - q))
		k += 1


func _sano(p: Dictionary, teksti: String, s := 0.0) -> void:
	for q: Dictionary in pelaajat:
		(q.kupla as Label3D).text = ""
	(p.kupla as Label3D).text = teksti
	p.kupla_t = s if s > 0.0 else maxf(2.4, 1.0 + teksti.length() * 0.065)


## Satunnainen kommentti lajin mukaan: lyöjän oma tai toisen pelaajan ("muut").
func _kommentti(lyoja: Dictionary, mika: String, osuus := 0.75) -> void:
	if _rng.randf() > osuus:
		return
	var ehd: Array = []
	for t: String in (lyoja.get("jutut", {}) as Dictionary).get(mika, []):
		ehd.append([lyoja, t])
	for p: Dictionary in pelaajat:
		if p != lyoja:
			for t: String in (p.get("jutut", {}) as Dictionary).get("muut_" + mika, []):
				ehd.append([p, _puhuttele(t, lyoja)])
	if ehd.is_empty():
		return
	var e: Array = ehd[_rng.randi() % ehd.size()]
	_sano(e[0], e[1])


## Lyöjän nimi repliikkiin. Pelaajalla ei ole nimeä: puhuttelu jää pois ("Hyvä, %s!" -> "Hyvä!"), eikä kukaan sano
## häntä "Sinäksi" (V-756).
static func _puhuttele(teksti: String, lyoja: Dictionary) -> String:
	if not lyoja.get("ihminen", false):
		return teksti.replace("%s", lyoja.nimi)
	return teksti.replace(", %s", "").replace("%s! ", "Oho! ").replace("%s", "sinä")


# --- Lyönti ja lento --------------------------------------------------------------------------------------------------

func _taakse(s: float) -> void:
	_kamera_lyonti()
	var t := 0.0
	while not _ohi and t < s:
		await get_tree().process_frame
		t += get_process_delta_time() * _kerroin()
		var x := smoothstep(0.0, 1.0, clampf(t / s, 0.0, 1.0))
		_lyo.asento(x, _voima)


func _alas(s: float) -> void:
	if _maila != "putti":
		Sfx.play("golf_viuhu", lerpf(-22.0, -10.0, _voima))
	var t := 0.0
	while not _ohi and t < s:
		await get_tree().process_frame
		t += get_process_delta_time() * _kerroin()
		_lyo.asento(Lyonti.alas_vaihe(minf(t / s * 0.3, 0.299)), _voima)


func _kerroin() -> float:
	return nopeus * (3.0 if _ohita and not _vuorossa.get("ihminen", false) else 1.0)


func _lyonti(p: Dictionary) -> void:
	_vaihe = "lento"
	_ohita = false
	p.lyonnit += 1
	p.avattu = true
	var alku: Vector3 = p.pallo
	var pn: String = rata.pinta(alku.x, alku.z)
	var l: Array = Fys.lahto(_maila, _voima, _suunta, _virhe, pn)
	var r: Dictionary = Fys.laske(rata, alku, l[0], l[1], rata.tuuli if _maila != "putti" else Vector3.ZERO)
	viimeisin = {"maila": _maila, "voima": _voima, "virhe": _virhe, "pinta": pn, "tapahtumat": r.tapahtumat, "tila": r.tila}
	var kova := clampf(_voima, 0.15, 1.0)
	if _maila == "putti":
		Sfx.play("golf_putti", lerpf(-16.0, -6.0, kova))
	elif absf(_virhe) > 0.75:
		Sfx.play("golf_ohut", lerpf(-12.0, -4.0, kova))
	else:
		Sfx.play("golf_lyonti", lerpf(-12.0, -2.0, kova))
	if _maila != "putti":
		_turve(alku, _suunta, kova)
		if absf(_virhe) < 0.01 and p.get("ihminen", false):
			_iso_teksti("PUHDAS OSUMA", 1.2)
	_kamera_osuma()
	var polku: PackedVector3Array = r.polku
	var tap: Array = r.tapahtumat
	var ti := 0
	var t := 0.0
	var n := polku.size()
	var saatto := 0.0
	var laskeutuu := _laskeutuminen(polku, tap)
	var griinikamera := false
	while not _ohi and int(t * 60.0) < n:
		await get_tree().process_frame
		var dt := get_process_delta_time() * _kerroin()
		t += dt
		saatto += dt
		_lyo.asento(Lyonti.alas_vaihe(0.3 + saatto), _voima)
		var x := minf(t * 60.0, n - 1)
		var i := mini(int(x), n - 1)
		var q := polku[i].lerp(polku[mini(i + 1, n - 1)], x - i)
		_pallo.position = q
		_pallo.rotate_x(dt * 18.0)
		_vana_p.append(q)
		if _vana_p.size() > 46:
			_vana_p.remove_at(0)
		_piirra_vana()
		while ti < tap.size() and int(tap[ti][0]) <= i:
			_tapahtuma(tap[ti], p)
			ti += 1
		if _maila == "putti":
			_kamera_putti(q)
		else:
			if not griinikamera and i > laskeutuu - 66 and t > 1.4 and _etaisyys(polku[n - 1]) < 26.0:
				griinikamera = true
				_kamera_griini(polku[mini(laskeutuu, n - 1)], q)
			if griinikamera:
				_kamera_seuraa(q, true)
			elif t > 0.45:
				_kamera_perassa(q, polku[mini(i + 8, n - 1)] - q, t)
			else:
				_kamera_seuraa(q, false)
	if _ohi:
		return
	_vana_p.clear()
	_piirra_vana()
	await _tulos(p, r, alku)


## Ensimmäisen maakosketuksen indeksi (kameran vaihto ennen sitä).
func _laskeutuminen(polku: PackedVector3Array, tap: Array) -> int:
	for e: Array in tap:
		if e[1] in ["maa", "vesi", "seina", "runko"]:
			return int(e[0])
	return polku.size() - 1


func _tapahtuma(e: Array, _p: Dictionary) -> void:
	var gp := rata.to_global(e[2]) as Vector3
	var v: float = e[3]
	match e[1]:
		"maa":
			var pn: String = e[4]
			var db := lerpf(-20.0, -4.0, clampf(v / 14.0, 0.0, 1.0))
			if pn in ["asfaltti", "sora"]:
				Sfx.play_at(gp, "pingis", db + 2.0, 0.8)
			else:
				Sfx.play_at(gp, "golf_nurmi", db)
				if v > 3.0:
					_polyt(e[2], v / 14.0, Color(0.42, 0.45, 0.2))
		"vesi":
			Sfx.play_at(gp, "molskahdus", -4.0, 1.5)
			_roiske(e[2])
		"runko":
			Sfx.play_at(gp, "koputus", 0.0, 1.5)
			_iso_teksti("KLONK", 0.9)
		"oksa":
			Sfx.play_at(gp, "oksa", -8.0, 1.2)
			_polyt(e[2], 0.6, Color(0.2, 0.36, 0.12))
		"seina":
			Sfx.play_at(gp, "vasara", -4.0, 1.3)
			if osuma_cb.is_valid():
				osuma_cb.call(e)
		"reika":
			Sfx.play_at(gp, "golf_reika", 2.0)
		"reuna":
			Sfx.play_at(gp, "golf_reika", -10.0, 1.5)
			_iso_teksti("REUNASTA YLI", 1.0)


func _tulos(p: Dictionary, r: Dictionary, alku: Vector3) -> void:
	var loppu: Vector3 = r.loppu
	var matka := Vector2(loppu.x - alku.x, loppu.z - alku.z).length()
	var par: int = rata.vayla().par
	if laji == "harjoitus":
		_harj.append(matka if r.tila == "maa" else 0.0)
		_pisin = maxf(_pisin, matka if r.tila == "maa" else 0.0)
		_sano_teksti("%d m%s" % [roundi(matka), ", tähän asti pisin" if is_equal_approx(matka, _pisin) and _harj.size() > 1 else ""], 1.6)
		await _odota(1.3)
		return
	match r.tila:
		"reika":
			p.valmis = true
			p.pallo = loppu
			var ero: int = p.lyonnit - par
			if p.lyonnit == 1:
				_holarit.append(p.id)
				_iso_teksti("HOLARI!", 3.5)
				Sfx.palaute("legenda")
			else:
				_iso_teksti(NIMET.get(ero, "+%d" % ero), 1.8)
				if p.get("ihminen", false):
					Sfx.palaute("onnistuminen" if ero <= 0 else "mittari_ylos")
			if ero < 0 or p.lyonnit == 1:  # muut taputtavat birdielle ja tuulettavat holarille; mailat ovat bägissä
				Riemu.juhli(self, pelaajat.filter(func(q: Dictionary) -> bool: return q != p).map(func(q: Dictionary) -> Node3D: return q.hahmo),
					3 if p.lyonnit == 1 else 2, 3.4 if p.lyonnit == 1 else 1.8)
			_kommentti(p, "reika", 0.8)
			await _odota(1.9 if p.get("ihminen", false) else 1.3)
		"vesi", "ulkona":
			p.lyonnit += 1
			var k: Vector3 = r.kuiva
			var takas := _vaaka(alku - k)
			k += takas * 1.6
			p.pallo = Vector3(k.x, rata.maa(k.x, k.z) + Fys.R, k.z)
			_sano_teksti(("Lampeen. Yksi rangaistuslyönti, uusi pallo rantaan." if r.tila == "vesi" else "Ulkona. Yksi rangaistuslyönti."), 2.4)
			_kommentti(p, "vesi", 0.95)
			await _odota(2.1)
		_:
			p.pallo = loppu
			var d := _etaisyys(loppu)
			var pn: String = rata.pinta(loppu.x, loppu.z)
			if pn == "griini" and d < ANNETTU:
				p.lyonnit += 1
				p.valmis = true
				_sano_teksti("%d cm kuppiin: annettu. %s %d lyöntiä." % [roundi(d * 100.0), p.nimi, p.lyonnit], 1.8)
				await _odota(1.4)
			else:
				if _maila == "putti":
					_kommentti(p, "huono" if d > 2.0 else "putti", 0.35)
				else:
					_kommentti(p, "hyva" if pn in ["griini", "vayla", "asfaltti"] and absf(_virhe) < 0.6 else "huono", 0.6)
				var siirto := _vapautus(p)
				_sano_teksti("Esan sääntö: kuusen alta saa siirtää." if siirto else "%s: %d m, %s. Kuppiin %s." % [p.nimi, roundi(matka), PINTANIMI.get(pn, pn),
					"%.1f m" % d if d < 10.0 else "%d m" % roundi(d)] if matka > 1.0 or d > 1.0 else "%s: kuppiin %.1f m." % [p.nimi, d], 1.8)
				await _odota(1.0)
	if not p.valmis and p.lyonnit >= par * 2 + 2:
		p.valmis = true
		p.lyonnit += 1
		_sano_teksti("%s pallon. %d lyöntiä." % ["Nostat" if p.get("ihminen", false) else "%s nostaa" % p.nimi, p.lyonnit], 1.8)
		await _odota(1.4)


## Paikallissääntö: pallo aivan rungon tai seinän vieressä siirretään rangaistuksetta mailanmitan päähän, ei lähemmäs kuppia.
func _vapautus(p: Dictionary) -> bool:
	var q: Vector3 = p.pallo
	if _vapaa(q):
		return false
	var pois := _vaaka(q - rata.kuppi)
	for r: float in [1.2, 1.8, 2.6, 3.4]:
		for k in 12:
			var s := pois.rotated(Vector3.UP, (k + 1) / 2 * (0.5 if k % 2 == 0 else -0.5))
			var u := q + s * r
			u.y = rata.maa(u.x, u.z) + Fys.R
			if _vapaa(u) and rata.vesi(u.x, u.z) < u.y - 5.0:
				p.pallo = u
				return true
	return false


func _vapaa(q: Vector3) -> bool:
	for t: Vector4 in rata.puuruudut.get(Vector2i(floori(q.x / 4.0), floori(q.z / 4.0)), []):
		if Vector2(q.x - t.x, q.z - t.z).length() < 0.9:
			return false
	for k in 8:
		var s := Vector3(0, 0, 1).rotated(Vector3.UP, k * TAU / 8.0)
		if not rata.este(q + Vector3.UP * 0.4, q + Vector3.UP * 0.4 + s * 0.9).is_empty():
			return false
	return true


func _harjoitus() -> void:
	var p: Dictionary = pelaajat[0]
	for q: Dictionary in pelaajat:
		if q.get("ihminen", false):
			p = q
	p.lyonnit = 0
	p.avattu = true
	_vaihe = "esittely"
	for t: String in kerronta.get("alku", []):
		_sano_teksti(t, 2.6)
		p.pallo = harjoitus_paikka
		_ck = _kamera_kohta(harjoitus_paikka - harjoitus_suunta * 5.0 + Vector3.UP * 2.0, harjoitus_paikka + harjoitus_suunta * 12.0)
		await _odota(2.4)
	for k in palloja:
		if _ohi:
			return
		p.pallo = Vector3(harjoitus_paikka.x, rata.maa(harjoitus_paikka.x, harjoitus_paikka.z) + Fys.R, harjoitus_paikka.z)
		p.lyonnit = k
		await _vuoro(p)
	if _ohi:
		return
	_vaihe = "tulos"
	_sano_teksti("Pisin %d m." % roundi(_pisin), 2.4)
	await _odota(2.2)


func _odota(s: float) -> void:
	var t := 0.0
	_ohita = false
	while not _ohi and t < s:
		await get_tree().process_frame
		t += get_process_delta_time() * nopeus
		if _ohita and t > 0.25:
			_ohita = false
			return


func _lopeta(luovutti: bool) -> void:
	if _ohi and not luovutti:
		return
	_ohi = true
	var tul := {}
	for p: Dictionary in pelaajat:
		tul[p.id] = (p.tulos as Array).duplicate()
	if is_instance_valid(_prev_cam):
		_prev_cam.current = true
	var t := {"laji": laji, "luovutti": luovutti, "tulokset": tul, "sijat": sijat(), "pisin": _pisin, "lyonnit": _harj.duplicate(),
		"holarit": _holarit.duplicate(), "par": _par_yht(), "uusinta": _uusinta,
		"kisa": [] if kilpailijat.is_empty() or luovutti else tilanne(vaylat.size())}
	t.merge(_lisatulos())
	finished.emit(t)
	queue_free()


## Aliluokan omat tulokset finished-sanakirjaan (yogolf_game.gd: ikkunat, partiot ja sakot).
func _lisatulos() -> Dictionary:
	return {}


## Pelaajien järjestys tuloksen mukaan (tasatilanteessa viimeinen reikä ratkaisee).
func sijat() -> Array:
	var j := pelaajat.duplicate()
	j.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var x := _summa(a)
		var y := _summa(b)
		if x == y and not (a.tulos as Array).is_empty():
			return a.tulos[-1] < b.tulos[-1]
		return x < y)
	return j.map(func(p: Dictionary) -> String: return p.id)


static func _summa(p: Dictionary) -> int:
	var s := 0
	for x: int in p.tulos:
		s += x
	return s


func _par_yht() -> int:
	var s := 0
	for i: int in vaylat:
		s += int(rata.vayla(i).par)
	return s


# --- Kamera -----------------------------------------------------------------------------------------------------------

func _kamera_kohta(p: Vector3, k: Vector3) -> Transform3D:
	var q := p
	q.y = maxf(q.y, rata.maa(q.x, q.z) + 0.45)
	var d := (k - q).normalized()
	return Transform3D(Basis.looking_at(d if absf(d.y) < 0.99 else Vector3(0.01, d.y, 0.1).normalized(), Vector3.UP), q)


func _leikkaa() -> void:
	_cam.transform = _ck
	_cam.fov = _fov


func _kamera_tahtays(heti := false) -> void:
	var p: Vector3 = _vuorossa.pallo
	if _maila == "putti":
		var d := clampf(_etaisyys(p), 0.6, 12.0)
		_fov = 48.0
		_ck = _rajaa(p, 2.5 + d * 0.06, 0.62, 1.05 + d * 0.04, 0.69)
	else:
		_fov = 52.0
		_ck = _rajaa(p, 4.8, 1.0, 1.5, 0.70)
	_cv = 7.0
	if heti:
		_leikkaa()


## Kamera pallon takana (taka, sivu, ylos metreinä) lyöntisuuntaan; kallistus lasketaan niin, että pallo on ruudun korkeudella y
## (0 = yläreuna, 1 = alareuna): mittari alareunassa ei peitä palloa.
func _rajaa(p: Vector3, taka: float, sivu: float, ylos: float, y: float) -> Transform3D:
	var o := _suunta.cross(Vector3.UP).normalized()
	var q := p - _suunta * taka + o * sivu + Vector3.UP * ylos
	q.y = maxf(q.y, rata.maa(q.x, q.z) + 0.45)
	var alas := atan2(q.y - p.y, taka) - atan((y - 0.5) * 2.0 * tan(deg_to_rad(_fov * 0.5)))
	var s := (_suunta * 12.0 - o * sivu * 0.7).normalized()
	return Transform3D(Basis.looking_at((s - Vector3.UP * tan(alas)).normalized(), Vector3.UP), q)


## Lyönnin ajaksi lähemmäs: lyöjä kokonaan ja pallo selvästi näkyvissä.
func _kamera_lyonti() -> void:
	if _maila == "putti":
		return
	var p: Vector3 = _vuorossa.pallo
	var o := _suunta.cross(Vector3.UP).normalized()
	_ck = _kamera_kohta(p - _suunta * 2.6 + o * 1.9 + Vector3.UP * 1.2, p + _suunta * 0.9 - o * 0.3 + Vector3.UP * 0.5)
	_fov = 50.0
	_cv = 3.2


func _kamera_osuma() -> void:
	_tarina = 0.35 * _voima if _maila != "putti" else 0.0
	_cv = 9.0


func _kamera_seuraa(q: Vector3, tasainen: bool) -> void:
	_ck = Transform3D(_kamera_kohta(_ck.origin, q + Vector3.UP * (0.3 if tasainen else 0.0)).basis, _ck.origin)
	_cv = 5.0 if tasainen else 9.0


## Lennon seuranta pallon takaa ja yläpuolelta; puunlatvojen yli.
func _kamera_perassa(q: Vector3, liike: Vector3, t: float) -> void:
	var s := _vaaka(liike) if Vector2(liike.x, liike.z).length() > 0.05 else _vaaka(_ck.basis * Vector3(0, 0, -1))
	var tak := lerpf(4.0, 10.0, clampf((t - 0.45) / 1.2, 0.0, 1.0))
	var p := q - s * tak + Vector3.UP * (1.6 + tak * 0.16)
	p.y = maxf(p.y, rata.maa(p.x, p.z) + 1.5)
	for b in rata.puuruudut.get(Vector2i(floori(p.x / 4.0), floori(p.z / 4.0)), []):
		if Vector2(p.x - b.x, p.z - b.z).length() < 2.2:
			p.y = maxf(p.y, b.y + b.w + 0.8)
	_ck = _kamera_kohta(p, q + s * 3.0)
	_fov = 58.0
	_cv = 4.5


## Leikkaus griinin reunalle: pallo tulee kameraa kohti, kuppi ja lippu kuvassa.
func _kamera_griini(lasku: Vector3, q: Vector3) -> void:
	var k: Vector3 = rata.kuppi
	var tulo := _vaaka(k - _vuorossa.pallo)
	var o := tulo.cross(Vector3.UP).normalized()
	var ulos := maxf(7.5, (lasku - k).dot(tulo) + 6.0)
	_ck = _kamera_kohta(k + tulo * ulos + o * 3.6 + Vector3.UP * 2.3, q)
	_fov = 50.0
	_leikkaa()


func _kamera_putti(q: Vector3) -> void:
	var k: Vector3 = rata.kuppi
	var d := Vector2(k.x - q.x, k.z - q.z).length()
	var s := _vaaka(k - q) if d > 0.25 else _suunta
	if _suunta.dot(s) < 0.2:
		s = _suunta
	var o := s.cross(Vector3.UP).normalized()
	_ck = _kamera_kohta(q - s * 1.9 + o * 0.55 + Vector3.UP * 0.95, q.lerp(k, 0.45))
	_fov = 46.0
	_cv = 3.0


## Väylän esittely: kamera lentää kupilta tiille, kyltti ja par ruudulla.
func _esittely(i: int) -> void:
	_vaihe = "esittely"
	var tii: Vector3 = rata.tii_paikka()
	var l: PackedVector2Array = rata._linjat[i]
	var reitti := Curve3D.new()
	var pts: Array = [rata.kuppi + Vector3.UP * 5.0]
	for k in range(l.size() - 2, -1, -2):
		pts.append(Vector3(l[k].x, rata.maa(l[k].x, l[k].y) + 11.0, l[k].y))
	pts.append(tii - _suunta * 6.0 + Vector3.UP * 3.2)
	for k in pts.size():
		var t: Vector3 = (pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]) / 6.0
		reitti.add_point(pts[k], -t, t)
	var pit := reitti.get_baked_length()
	var kesto := clampf(pit / 34.0, 3.4, 6.0)
	var juttu: String = (kerronta.get("vayla", {}) as Dictionary).get(i, "")
	if juttu != "":
		_sano_teksti(juttu, kesto + 0.5)
	var t := 0.0
	_ohita = false
	while not _ohi and t < kesto and not _ohita:
		await get_tree().process_frame
		t += get_process_delta_time() * nopeus
		var x := smoothstep(0.0, 1.0, clampf(t / kesto, 0.0, 1.0))
		var p := reitti.sample_baked(x * pit)
		var k: Vector3 = (rata.kuppi as Vector3).lerp(tii + _suunta * 14.0, smoothstep(0.45, 1.0, x))
		if x < 0.55:  # alussa katse lipussa takaviistosta
			k = (rata.kuppi as Vector3).lerp(rata.kuppi + (tii - rata.kuppi) * 0.35, x / 0.55) + Vector3.UP * 1.4
			p += _vaaka(rata.kuppi - tii) * 17.0 * (1.0 - x / 0.55)
		_ck = _kamera_kohta(p, k)
		_cv = 60.0
		_fov = 60.0
		if t < 0.05:
			_leikkaa()
	_ohita = false


# --- Näkyvät tehosteet ------------------------------------------------------------------------------------------------

func _piirra_vana() -> void:
	var im: ImmediateMesh = _vana.mesh
	im.clear_surfaces()
	var n := _vana_p.size()
	if n < 3:
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var c := _cam.position
	for i in n:
		var p := _vana_p[i]
		var d := (_vana_p[mini(i + 1, n - 1)] - _vana_p[maxi(i - 1, 0)])
		var s := d.cross(c - p)
		if s.length() < 0.00001:
			continue
		var x := float(i) / (n - 1)
		var w := clampf(p.distance_to(c) * 0.0022, 0.006, 0.16) * x
		s = s.normalized() * w
		im.surface_set_color(Color(1, 1, 1, 0.75 * x * x))
		im.surface_add_vertex(p + s)
		im.surface_set_color(Color(1, 1, 1, 0.75 * x * x))
		im.surface_add_vertex(p - s)
	im.surface_end()


func _pilvi(p: Vector3, maara: int, vari: Color, koko: float, suunta: Vector3, v0: float, v1: float, haja: float, kesto: float, mesh: Mesh = null) -> void:
	var c := CPUParticles3D.new()
	c.one_shot = true
	c.explosiveness = 0.95
	c.amount = maara
	c.lifetime = kesto
	c.direction = suunta
	c.spread = haja
	c.initial_velocity_min = v0
	c.initial_velocity_max = v1
	c.gravity = Vector3(0, -9.0, 0)
	c.scale_amount_min = koko * 0.5
	c.scale_amount_max = koko
	c.angular_velocity_min = -400.0
	c.angular_velocity_max = 400.0
	var m := mesh
	if m == null:
		m = B.boxm(Vector3(0.012, 0.004, 0.03))
	c.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = vari
	mat.roughness = 0.95
	c.material_override = mat
	add_child(c)
	c.position = p
	c.emitting = true
	get_tree().create_timer(kesto + 0.5, false).timeout.connect(c.queue_free)


## Turve lentää raudalla: nurmenkorsia ja multaa lyönnin suuntaan.
func _turve(p: Vector3, s: Vector3, k: float) -> void:
	_pilvi(p, 34, Color(0.24, 0.36, 0.1), 1.5, (s + Vector3.UP * 0.9).normalized(), 1.5 * k, 5.5 * k, 26.0, 0.9)
	_pilvi(p, 16, Color(0.2, 0.13, 0.07), 1.3, (s + Vector3.UP * 0.7).normalized(), 1.2 * k, 4.5 * k, 22.0, 0.8, B.boxm(Vector3(0.018, 0.012, 0.018)))


func _polyt(p: Vector3, k: float, vari: Color) -> void:
	_pilvi(p, 12, vari, 1.6, Vector3.UP, 0.8, 2.6 * clampf(k, 0.3, 1.0), 50.0, 0.7)


func _roiske(p: Vector3) -> void:
	var pisara := SphereMesh.new()
	pisara.radius = 0.02
	pisara.height = 0.05
	_pilvi(p, 40, Color(0.75, 0.86, 0.95), 2.2, Vector3.UP, 2.0, 6.5, 24.0, 1.2, pisara)
	for k in 3:
		var r := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.92
		t.outer_radius = 1.0
		r.mesh = t
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.9, 0.95, 1.0, 0.55)
		r.material_override = m
		r.position = p + Vector3.UP * 0.03
		r.scale = Vector3(0.05, 0.05, 0.05)
		add_child(r)
		var tw := create_tween()
		tw.tween_interval(k * 0.22)
		tw.tween_property(r, "scale", Vector3(1.6, 0.05, 1.6), 1.5)
		tw.parallel().tween_property(m, "albedo_color:a", 0.0, 1.5)
		tw.tween_callback(r.queue_free)


func _sano_teksti(t: String, s: float) -> void:
	_teksti = t
	_teksti_t = s


func _iso_teksti(t: String, s: float) -> void:
	_iso = t
	_iso_t = s


# --- Joka ruutu -------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	if _ohi:
		return
	if Lopetus.pyydetty(_vaihe != "kortti"):
		_lopeta(true)
		return
	if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("interact") or Syote.klikattu():
		paina()
	_teksti_t -= delta
	_iso_t -= delta
	_tarina = maxf(0.0, _tarina - delta * 1.6)
	for p: Dictionary in pelaajat:
		if p.kupla_t > 0.0:
			p.kupla_t -= delta
			if p.kupla_t <= 0.0:
				(p.kupla as Label3D).text = ""
	var k := 1.0 - exp(-_cv * delta * minf(_kerroin(), 4.0))
	_cam.transform = Transform3D(Basis(_cam.basis.get_rotation_quaternion().slerp(_ck.basis.get_rotation_quaternion(), k)),
		_cam.position.lerp(_ck.origin, k))
	if _tarina > 0.0:
		_cam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.012 * _tarina
	_cam.fov = lerpf(_cam.fov, _fov, k)
	# Pallo näkyy kaukaakin: vähintään noin 9 pikseliä, lähellä hieman oikeaa isompi.
	var d := _cam.position.distance_to(_pallo.position)
	var px := 2.0 * d * tan(deg_to_rad(_cam.fov * 0.5)) / maxf(_hud_c.size.y, 200.0)
	_pallo.scale = Vector3.ONE * maxf(1.25 if _vaihe != "lento" or _maila != "putti" else 1.1, 8.0 * px / (2.0 * Mallit.PALLO_R))
	_nappaimet()
	_hud_c.queue_redraw()


## Hiiri sivulle kääntää lyönnin suuntaa (kuten GTA Onlinen golfissa), liikenäppäimet tekevät saman.
func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion and _vaihe == "tahtays" and not _ohi and _hiiri_tahtaa and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED \
			and not get_tree().paused and not Touch.active:
		suuntaa(CamCtl.liike(ev).x * HIIRI * float(Settings.get_v("mouse_sens_fps")) * (0.5 if _maila == "putti" else 1.0))
		get_viewport().set_input_as_handled()


func _nappaimet() -> void:
	match _vaihe:
		"tahtays":
			_keys.set_text("[Hiiri] tai %s tähtää   [Rulla] tai %s maila   %s heilahdus käyntiin   %s lopeta" % [Settings.pair("left", "right"),
				Settings.pair("forward", "back"), Settings.cap("interact"), Lopetus.cap()])
		"voima":
			_keys.set_text("%s voima lukkoon" % Settings.cap("interact"))
		"osuma":
			_keys.set_text("%s osuma viivan kohdalla" % Settings.cap("interact"))
		"taulu", "kortti":
			_keys.set_text("%s jatka" % Settings.cap("interact"))
		_:
			_keys.set_text("%s nopeammin   %s lopeta" % [Settings.cap("interact"), Lopetus.cap()])


# --- Käyttöliittymä ---------------------------------------------------------------------------------------------------

const PUU := Color(0.42, 0.29, 0.17)
const LUU := Color(0.98, 0.94, 0.84)


func _kirj(ci: CanvasItem, p: Vector2, t: String, koko: int, vari := LUU, w := -1.0, tas := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var f := ThemeDB.fallback_font
	ci.draw_string_outline(f, p, t, tas, w, koko, 5, Color(0.08, 0.05, 0.03, 0.85))
	ci.draw_string(f, p, t, tas, w, koko, vari)


func _draw_hud() -> void:
	var ci := _hud_c
	var s := ci.size
	Kupla.lisa_rects = []  # taulut, joiden päälle puhekupla ei mene (V-751)
	if _kortti:
		_piirra_kortti(ci, s)
		return
	if _taulu >= 0:
		_piirra_taulu(ci, s)
		return
	if laji != "harjoitus":
		_piirra_vaylakyltti(ci)
		_piirra_tulokset(ci, s)
	else:
		_piirra_harjoitus(ci)
	if _vaihe in ["tahtays", "voima", "osuma", "vastustaja"]:
		_piirra_kohde(ci, s)
	if _vaihe in ["tahtays", "voima", "osuma"]:
		_piirra_mittari(ci, s)
	if _teksti_t > 0.0 and _teksti != "":
		var f := ThemeDB.fallback_font
		var w := minf(f.get_string_size(_teksti, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 48.0, s.x * 0.62)
		var rivit := ceili(f.get_string_size(_teksti, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x / (w - 40.0))
		var r := Rect2((s.x - w) / 2.0, 22, w, 22 + 28 * rivit)
		Kupla.lisa_rects.append(r)
		MG.box(ci, r, Color(0.98, 0.94, 0.82, 0.95), 10, 4, Color(0.35, 0.25, 0.15), 2)
		ci.draw_multiline_string(f, r.position + Vector2(20, 32), _teksti, HORIZONTAL_ALIGNMENT_CENTER, w - 40.0, 22, -1, Color(0.2, 0.14, 0.08))
	if _iso_t > 0.0:
		var a := clampf(_iso_t * 3.0, 0.0, 1.0)
		var f := ThemeDB.fallback_font
		var p := Vector2(0, s.y * iso_y)
		ci.draw_string_outline(f, p, _iso, HORIZONTAL_ALIGNMENT_CENTER, s.x, 58, 14, Color(0.15, 0.08, 0.03, a))
		ci.draw_string(f, p, _iso, HORIZONTAL_ALIGNMENT_CENTER, s.x, 58, Color(1.0, 0.86, 0.32, a))


## Väylän puukyltti vasemmassa yläkulmassa: numero, nimi, par, lyönti, matka kuppiin ja tuuli viirinä.
func _piirra_vaylakyltti(ci: CanvasItem) -> void:
	var v: Dictionary = rata.vayla()
	var nimi := "%d  %s" % [rata.nyt + 1, String(v.nimi).to_upper()]
	# Kyltti nimen mukaan: tuuliviiri (68 px oikeassa reunassa) ei jää pitkän nimen päälle.
	var r := Rect2(18, 16, maxf(290.0, 18.0 + ThemeDB.fallback_font.get_string_size(nimi, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 82.0), 108)
	Kupla.lisa_rects.append(r)
	MG.wood(ci, r, PUU, 38.0, 3)
	ci.draw_rect(r, Color(0.2, 0.12, 0.06), false, 3.0)
	for q: Vector2 in [Vector2(9, 9), Vector2(r.size.x - 9, 9), Vector2(9, r.size.y - 9), Vector2(r.size.x - 9, r.size.y - 9)]:
		ci.draw_circle(r.position + q, 3.5, Color(0.72, 0.72, 0.7))
		ci.draw_line(r.position + q - Vector2(2.4, 1.2), r.position + q + Vector2(2.4, 1.2), Color(0.3, 0.3, 0.3), 1.2)
	_kirj(ci, r.position + Vector2(18, 34), nimi, 22)
	_kirj(ci, r.position + Vector2(18, 62), "Par %d   %d m" % [v.par, roundi(rata.pituus())], 18, Color(0.95, 0.85, 0.62))
	if not _vuorossa.is_empty() and _vaihe != "esittely":
		var d := _etaisyys(_vuorossa.pallo)
		_kirj(ci, r.position + Vector2(18, 92), "Lyönti %d   kuppiin %s" % [int(_vuorossa.lyonnit) + (0 if _vaihe in ["lento", "tulos"] else 1),
			"%.1f m" % d if d < 10.0 else "%d m" % roundi(d)], 18)
	# Tuuliviiri: nuolen suunta kameran mukaan.
	var tu: Vector3 = rata.tuuli
	var c := r.position + Vector2(r.size.x - 40, 36)
	var l := _cam.global_basis.inverse() * (rata.global_basis * tu)
	var a := Vector2(l.x, l.z)
	ci.draw_circle(c, 22, Color(0.12, 0.08, 0.05, 0.55))
	ci.draw_arc(c, 22, 0, TAU, 28, LUU, 1.6)
	if a.length() > 0.25:
		a = a.normalized()
		var n := Vector2(-a.y, a.x)
		ci.draw_colored_polygon(PackedVector2Array([c + a * 17, c - a * 12 + n * 9, c - a * 6, c - a * 12 - n * 9]), Color(0.95, 0.42, 0.12))
	_kirj(ci, c + Vector2(-34, 41), "%.0f m/s" % tu.length(), 15, LUU, 68, HORIZONTAL_ALIGNMENT_CENTER)


## Pelaajat ja lyönnit oikeassa yläkulmassa: tämä väylä, koko kierros parin suhteen, vuorossa oleva korostettu.
func _piirra_tulokset(ci: CanvasItem, s: Vector2) -> void:
	var w := 226.0
	var r := Rect2(s.x - w - 18, 16, w, 14 + 27 * pelaajat.size())
	Kupla.lisa_rects.append(r)
	MG.box(ci, r, Color(0.1, 0.08, 0.06, 0.72), 8, 0, Color(1, 1, 1, 0.16), 1)
	var par := 0
	for k in mini((pelaajat[0].tulos as Array).size(), vaylat.size()):  # uusintaväylällä pelattuja on enemmän kuin väyliä
		par += int(rata.vayla(vaylat[k]).par)
	for k in pelaajat.size():
		var p: Dictionary = pelaajat[k]
		var y := r.position.y + 27.0 + 27.0 * k
		var oma: bool = p == _vuorossa and _vaihe != "esittely"
		if oma:
			MG.box(ci, Rect2(r.position.x + 5, y - 19, w - 10, 25), Color(0.86, 0.55, 0.15, 0.5), 5)
		var f := ThemeDB.fallback_font
		ci.draw_string(f, Vector2(r.position.x + 14, y), String(p.nimi), HORIZONTAL_ALIGNMENT_LEFT, 110, 18, LUU)
		ci.draw_string(f, Vector2(r.position.x + 122, y), "%d%s" % [p.lyonnit, "" if not p.valmis else " ●"], HORIZONTAL_ALIGNMENT_LEFT, 50, 18, Color(1, 0.86, 0.5))
		if not (p.tulos as Array).is_empty():
			var e := _summa(p) - par
			ci.draw_string(f, Vector2(r.position.x + 160, y), "E" if e == 0 else "%+d" % e, HORIZONTAL_ALIGNMENT_RIGHT, 52, 18,
				Color(0.6, 0.95, 0.6) if e <= 0 else Color(0.95, 0.75, 0.65))


func _piirra_harjoitus(ci: CanvasItem) -> void:
	var r := Rect2(18, 16, 250, 84)
	MG.wood(ci, r, PUU, 38.0, 5)
	ci.draw_rect(r, Color(0.2, 0.12, 0.06), false, 3.0)
	_kirj(ci, r.position + Vector2(16, 34), "JONIN HARJOITUSPELTO", 19)
	_kirj(ci, r.position + Vector2(16, 64), "Pallo %d/%d   pisin %d m" % [mini(_harj.size() + 1, palloja), palloja, roundi(_pisin)], 18, Color(0.95, 0.85, 0.62))


## Kohteen merkki maailmassa: nuoli ja matka siinä, mihin tähdätään.
func _piirra_kohde(ci: CanvasItem, s: Vector2) -> void:
	var g := rata.to_global(_kohde) as Vector3
	if _cam.is_position_behind(g):
		return
	var p := _cam.unproject_position(g)
	if p.x < -40 or p.x > s.x + 40:
		return
	var vari := Color(1.0, 0.62, 0.15)
	if _maila == "putti":
		# Puttilinja: pisteitä pallosta kohteeseen maan pinnassa.
		var a: Vector3 = _vuorossa.pallo
		var d := Vector2(_kohde.x - a.x, _kohde.z - a.z).length()
		for k in range(1, 15):
			var q := a + _suunta * (d * k / 14.0)
			q.y = rata.maa(q.x, q.z) + 0.02
			var gq := rata.to_global(q) as Vector3
			if not _cam.is_position_behind(gq):
				ci.draw_circle(_cam.unproject_position(gq), lerpf(4.2, 2.2, k / 14.0), Color(1, 1, 1, 0.8))
		_piirra_kallistus(ci, s)
		return
	var y := sin(_t * 4.0) * 3.0
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -6 + y), p + Vector2(-9, -24 + y), p + Vector2(0, -19 + y), p + Vector2(9, -24 + y)]), vari)
	ci.draw_polyline(PackedVector2Array([p + Vector2(0, -6 + y), p + Vector2(-9, -24 + y), p + Vector2(0, -19 + y), p + Vector2(9, -24 + y), p + Vector2(0, -6 + y)]), Color(0.2, 0.1, 0.02), 1.6)
	var a2: Vector3 = _vuorossa.pallo
	_kirj(ci, p + Vector2(-60, -32 + y), "%d m" % roundi(Vector2(_kohde.x - a2.x, _kohde.z - a2.z).length()), 18, LUU, 120, HORIZONTAL_ALIGNMENT_CENTER)


## Griinin kallistus puttilinjalla: sivulle ja ylös tai alas senttiä metrillä.
func _piirra_kallistus(ci: CanvasItem, s: Vector2) -> void:
	if _vaihe != "tahtays":
		return
	var a: Vector3 = _vuorossa.pallo
	var m := a.lerp(_kohde, 0.5)
	var o := _suunta.cross(Vector3.UP).normalized()
	var sivu: float = (rata.maa(m.x + o.x, m.z + o.z) - rata.maa(m.x - o.x, m.z - o.z)) * 50.0  # cm / m, + = oikea ylempänä
	var pit: float = (rata.maa(_kohde.x, _kohde.z) - (a.y - Fys.R)) / maxf(Vector2(_kohde.x - a.x, _kohde.z - a.z).length(), 0.5) * 100.0
	var t := ("viettää %s %.1f cm/m" % ["vasemmalle" if sivu > 0.0 else "oikealle", absf(sivu)]) if absf(sivu) > 0.3 else "sivusuunnassa tasainen"
	t += ", %s" % ("ylämäkeen" if pit > 0.4 else "alamäkeen" if pit < -0.4 else "tasaista")
	_kirj(ci, Vector2(0, s.y - 166), "Griini " + t, 18, LUU, s.x, HORIZONTAL_ALIGNMENT_CENTER)


## Lyöntimittari: osumaviiva vasemmalla, voima oikealle, lippu = tarvittava voima, vihreä kaista = puhdas osuma.
func _piirra_mittari(ci: CanvasItem, s: Vector2) -> void:
	var w := minf(620.0, s.x - 80.0)
	var r := Rect2((s.x - w) / 2.0, s.y - 152, w, 104)
	Kupla.lisa_rects.append(r)
	MG.box(ci, r, Color(0.1, 0.08, 0.06, 0.8), 10, 0, Color(1, 1, 1, 0.16), 1)
	var p: Vector3 = _vuorossa.pallo
	var pn: String = rata.pinta(p.x, p.z)
	var yli := Fys.matka(_maila, 1.0, pn)
	_piirra_maila(ci, r.position + Vector2(40, 30))
	_kirj(ci, r.position + Vector2(70, 32), "%s" % Fys.MAILAT[_maila].nimi, 20)
	_kirj(ci, r.position + Vector2(180, 32), "enintään %d m" % roundi(yli) if _maila != "putti" else "vierittäen", 17, Color(0.95, 0.85, 0.62))
	_kirj(ci, r.position + Vector2(r.size.x - 250, 32), "Pallo: %s" % PINTANIMI.get(pn, pn), 17, LUU, 232, HORIZONTAL_ALIGNMENT_RIGHT)
	var b := Rect2(r.position + Vector2(20, 48), Vector2(r.size.x - 40, 26))
	var nolla := b.position.x + b.size.x * 0.14
	var yks := b.end.x - 6.0
	var kohta := func(x: float) -> float: return nolla + (yks - nolla) * x
	MG.box(ci, b, Color(0.22, 0.19, 0.15), 6)
	for k in 20:
		var x0: float = kohta.call(k / 20.0)
		var x1: float = kohta.call((k + 1) / 20.0)
		var c := Color(0.36, 0.62, 0.25).lerp(Color(0.9, 0.7, 0.18), clampf(k / 12.0, 0.0, 1.0)).lerp(Color(0.86, 0.28, 0.14), clampf((k - 12) / 8.0, 0.0, 1.0))
		ci.draw_rect(Rect2(x0 + 1, b.position.y + 4, x1 - x0 - 2, b.size.y - 8), c.darkened(0.45))
		if _vaihe != "tahtays" and (k + 1) / 20.0 <= (_mittari if _vaihe == "voima" else _voima) + 0.025:
			ci.draw_rect(Rect2(x0 + 1, b.position.y + 4, x1 - x0 - 2, b.size.y - 8), c)
	# Puhtaan osuman kaista ja viiva.
	var pu := PUHDAS * 0.24
	ci.draw_rect(Rect2(kohta.call(-pu), b.position.y - 3, float(kohta.call(pu)) - float(kohta.call(-pu)), b.size.y + 6), Color(0.35, 0.95, 0.4, 0.55))
	ci.draw_line(Vector2(nolla, b.position.y - 7), Vector2(nolla, b.end.y + 7), Color(1, 1, 1), 3.0)
	# Tarvittava voima: pieni lippu.
	if _tarve <= 1.0:
		var x: float = kohta.call(clampf(_tarve, 0.0, 1.0))
		ci.draw_line(Vector2(x, b.position.y - 14), Vector2(x, b.end.y + 2), LUU, 2.0)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x, b.position.y - 14), Vector2(x + 14, b.position.y - 9), Vector2(x, b.position.y - 4)]), Color(0.95, 0.42, 0.12))
	for q: float in [0.25, 0.5, 0.75, 1.0]:
		var t := "%d" % roundi(Fys.matka(_maila, q, pn))
		_kirj(ci, Vector2(float(kohta.call(q)) - 30.0, b.end.y + 20), t, 14, Color(0.85, 0.8, 0.7), 60, HORIZONTAL_ALIGNMENT_CENTER)
	if _vaihe in ["voima", "osuma"]:
		var x: float = kohta.call(_mittari)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 8, b.position.y - 10), Vector2(x + 8, b.position.y - 10), Vector2(x, b.position.y + 3)]), Color.WHITE)
		ci.draw_line(Vector2(x, b.position.y), Vector2(x, b.end.y), Color.WHITE, 3.0)


## Mailan lapa kuvakkeena (rauta, wedge, putteri).
func _piirra_maila(ci: CanvasItem, c: Vector2) -> void:
	var t := Color(0.78, 0.8, 0.82)
	ci.draw_line(c + Vector2(12, -20), c + Vector2(6, 6), Color(0.6, 0.62, 0.65), 3.0)
	var m := PackedVector2Array([c + Vector2(8, 2), c + Vector2(6, 12), c + Vector2(-14, 12), c + Vector2(-18, 4), c + Vector2(-14, 0)])
	if _maila == "wedge":
		m = PackedVector2Array([c + Vector2(8, 0), c + Vector2(6, 13), c + Vector2(-12, 14), c + Vector2(-19, 4), c + Vector2(-13, -5)])
	elif _maila == "putti":
		m = PackedVector2Array([c + Vector2(8, 4), c + Vector2(8, 12), c + Vector2(-20, 12), c + Vector2(-20, 5)])
	ci.draw_colored_polygon(m, t)
	m.append(m[0])
	ci.draw_polyline(m, Color(0.25, 0.25, 0.27), 1.6)
	if _maila != "putti":
		for k in 3:
			ci.draw_line(c + Vector2(-11 + k, 3 + k * 3), c + Vector2(3, 3 + k * 3), Color(0.45, 0.46, 0.48), 1.0)


func _tuloskortti() -> void:
	_vaihe = "kortti"
	_kortti = true
	var oma := ""
	for p: Dictionary in pelaajat:
		if p.get("ihminen", false):
			oma = p.id
	var j := sijat()
	Sfx.palaute("voitto" if j[0] == oma else "havio" if j[-1] == oma else "onnistuminen")
	_ck = _kamera_kohta(rata.kuppi + Vector3(7, 3.0, 9), rata.kuppi + Vector3.UP)
	_leikkaa()
	await _odota(2.0)
	_ohita = false
	while not _ohi and not _ohita:
		await get_tree().process_frame
		if automaatti:
			break
	if automaatti:
		await _odota(1.0)


## Tuloskortti: pahville lyijykynällä, väylät, par, lyönnit ja sijat.
func _piirra_kortti(ci: CanvasItem, s: Vector2) -> void:
	var w := minf(760.0, s.x - 60.0)
	var h := 170.0 + 46.0 * pelaajat.size()
	var r := Rect2((s.x - w) / 2.0, (s.y - h) / 2.0 - 20.0, w, h)
	ci.draw_set_transform(r.get_center(), -0.014, Vector2.ONE)
	var o := Rect2(-r.size / 2.0, r.size)
	MG.box(ci, o.grow(0), Color(0.86, 0.78, 0.6), 4, 14, Color(0.55, 0.44, 0.28), 2)
	for k in 26:  # pahvin kuitua
		var y := o.position.y + fposmod(k * 37.3, o.size.y)
		ci.draw_line(Vector2(o.position.x + fposmod(k * 91.7, o.size.x * 0.7), y), Vector2(o.position.x + fposmod(k * 91.7, o.size.x * 0.7) + 60 + (k * 13) % 90, y + 1), Color(0.6, 0.48, 0.3, 0.16), 1.5)
	var f := ThemeDB.fallback_font
	var kyna := Color(0.16, 0.17, 0.24)
	ci.draw_string(f, o.position + Vector2(24, 42), String(rata.data.nimi).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, kyna)
	ci.draw_string(f, o.position + Vector2(24, 66), "tuloskortti, pahvia, kirjoitti Esa", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, kyna.lightened(0.25))
	var n := vaylat.size()
	var sar := (w - 330.0) / maxf(n, 1.0)
	var x0 := o.position.x + 190.0
	var y0 := o.position.y + 92.0
	for k in n:
		ci.draw_string(f, Vector2(x0 + sar * k, y0), "%d" % (int(vaylat[k]) + 1), HORIZONTAL_ALIGNMENT_CENTER, sar, 20, kyna)
		ci.draw_string(f, Vector2(x0 + sar * k, y0 + 24), "par %d" % int(rata.vayla(vaylat[k]).par), HORIZONTAL_ALIGNMENT_CENTER, sar, 15, kyna.lightened(0.25))
	ci.draw_string(f, Vector2(x0 + sar * n, y0), "Yht.", HORIZONTAL_ALIGNMENT_CENTER, 90, 20, kyna)
	ci.draw_string(f, Vector2(x0 + sar * n, y0 + 24), "par %d" % _par_yht(), HORIZONTAL_ALIGNMENT_CENTER, 90, 15, kyna.lightened(0.25))
	ci.draw_line(Vector2(o.position.x + 20, y0 + 34), Vector2(o.end.x - 20, y0 + 35), kyna, 2.0)
	var j := sijat()
	for k in j.size():
		var p: Dictionary = pelaajat.filter(func(q: Dictionary) -> bool: return q.id == j[k])[0]
		var y := y0 + 64.0 + 46.0 * k
		if p.get("ihminen", false):
			MG.box(ci, Rect2(o.position.x + 14, y - 27, w - 28, 38), Color(0.95, 0.75, 0.25, 0.4), 6)
		ci.draw_string(f, Vector2(o.position.x + 24, y), "%d. %s" % [k + 1, p.nimi], HORIZONTAL_ALIGNMENT_LEFT, 170, 24, kyna)
		for q in (p.tulos as Array).size():
			var c := Vector2(x0 + sar * (q + 0.5), y - 8)
			var e: int = p.tulos[q] - int(rata.vayla(vaylat[q]).par)
			if e < 0:  # birdie ympyröidään, bogi neliöidään
				ci.draw_arc(c, 18, 0.2, TAU + 0.1, 26, kyna, 2.0)
			elif e > 0:
				ci.draw_rect(Rect2(c - Vector2(17, 17), Vector2(34, 34)), kyna, false, 1.8)
			ci.draw_string(f, Vector2(x0 + sar * q, y), "%d" % p.tulos[q], HORIZONTAL_ALIGNMENT_CENTER, sar, 24, kyna)
		ci.draw_string(f, Vector2(x0 + sar * n, y), "%d" % _summa(p), HORIZONTAL_ALIGNMENT_CENTER, 90, 26, kyna)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _exit_tree() -> void:
	Kupla.lisa_rects = []
