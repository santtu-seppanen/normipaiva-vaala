extends RefCounted
## Matkojen välianimaatiot cutscene.gd:n kameralla (cs): mopo, taksi, bussi, oma auto ja juna. Maisema: matkamaisema.gd.
## Jokainen matka on leikattu 3–5 kuvasta: ohiajo pientareelta kukkien takaa, ihmiset läheltä (tuulilasin, ikkunan tai vaunun
## sisältä) ja lopuksi avoin kuva järven tai kaupungin suuntaan. Tekstit kuuluvat kuviin, eivät kelloon. Matkan voi ohittaa
## (interact, Esc tai Enter); kohdekartan rakentumista odotetaan silti (ready). Kuvaus: docs/kehitys.md (Matkojen välianimaatiot).

const LASI := preload("res://shaders/auto_lasi.gdshader")
const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Vehicles := preload("res://scripts/vehicles.gd")
const LinjaAuto := preload("res://scripts/linja_auto.gd")
const Train := preload("res://scripts/train.gd")
const Junamalli := preload("res://scripts/junamalli.gd")
const Moottori := preload("res://scripts/moottori.gd")
const Maisema := preload("res://scripts/matkamaisema.gd")
const Ilmeet := preload("res://scripts/ilmeet.gd")
const Pose := preload("res://scripts/pose.gd")
const Ohje := preload("res://scripts/hint_bar.gd")
const Lakit := preload("res://scripts/lakit.gd")

const PAIKKA := Vector3(-9000, 0, -3400)  # lavaste kartan ulkopuolella
const KAISTA := 1.8
const KULTA := Color(1.0, 0.8, 0.2)
const KONNARI := {"kuka": "konnari", "shirt": Color(0.13, 0.17, 0.3), "tuck": true, "pants": Color(0.1, 0.12, 0.2), "shoes": Color(0.07, 0.06, 0.06),
	"shoe": "nauhakenka", "hair": "Hair_SimpleParted", "hair_color": Color(0.42, 0.38, 0.34), "beard": true, "parta": "viikset", "height": 1.8, "belly": 0.35}
## Keulan valojen paikka (x, y, z) ajoneuvon kehyksessä: hehkut ja illalla valokeila.
const VALOT := {"mercedes": Vector3(0.62, 0.68, -2.28), "bussi": Vector3(0.95, 0.72, -6.02), "mopo": Vector3(0.0, 0.93, -0.66),
	"auto": Vector3(0.58, 0.66, -2.2), "hiace": Vector3(0.6, 0.79, -2.26)}
const KUPLA_AUTOSSA := 1.76  # kuplan keskikohta auton kehyksessä: taksikuvun yläpuolella, yläpalkin alla

var cs: Node3D
var m: Node3D  # maisema
var ilta := false
var _ohi := false
var _napit := {}
var _ohje: Control
var _kupla: Label3D


func _init(c: Node3D) -> void:
	cs = c


# --- Kehys -----------------------------------------------------------------------------------------------------------

func _aloita(otsikko: String, ala: String, valinnat: Dictionary, musiikki := 0.7) -> void:
	cs._begin()
	Sfx.music_play(musiikki)
	ilta = bool(valinnat.get("ilta", cs.sun != null and cs.sun.light_energy < 0.62))  # valinnat.ilta: kohtaus päättää itse
	await cs._fade_to(1.0, 0.4)
	valinnat["ilta"] = ilta
	m = Maisema.luo(cs._props, PAIKKA, valinnat)
	_kupla = B.bubble(cs._props, Vector3.ZERO, Color.WHITE, 1.0, false)
	_kupla.no_depth_test = true
	_ohje = Ohje.new()
	_ohje.compact = true
	cs._fade.get_parent().add_child(_ohje)
	cs._fade.get_parent().move_child(_ohje, cs._fade.get_index())
	_ohje.set_text(Settings.cap("interact") + " Ohita")
	cs._title.add_theme_color_override("font_color", KULTA)
	cs._title.add_theme_font_size_override("font_size", 90)
	cs._title.text = otsikko
	cs._sub.text = ala
	cs._cam.current = true


## Kuvat peräkkäin. kuva = {"s": kesto, "kam": func(u, t, t0) -> [paikka, kohde, fov], "ala": [tekstit], "kupla": [tekstit],
## "puhuja": hahmo, "aani": puhujan ääniryhmä (Sfx.speak), "sanoo": [ryhmä, teksti, hahmo tai null] = tekstityksen lainaus ääneen kuvan
## alussa, "kohta": func(t) -> kuplan paikka, "alku": func, "test": testikohta}. t = ajoneuvon kehys maailmassa, t0 = kuvan alun kuljettu matka. askel(t, matka, delta) siirtää ajoneuvon.
func _aja(kuvat: Array, vauhti: float, askel: Callable, kaista := KAISTA, alku := 0.0) -> void:
	var matka := alku
	var eka := true
	for k: Dictionary in kuvat:
		_aanen_mukaan(k)
		var kulunut := 0.0
		var t0 := matka
		if k.has("alku"):
			k.alku.call()
		if k.has("sanoo"):
			Sfx.speak(k.sanoo[0], k.sanoo[1], k.sanoo[2])
		var testattu: bool = not k.has("test")
		while kulunut < float(k.s):
			if _ohitus():
				_lopeta_tekstit()
				return
			var t: Transform3D = m.global_transform * m.tf(matka, kaista)
			var u := kulunut / float(k.s)
			askel.call(t, matka, kulunut)
			_tekstit(k, u, t)
			var c: Array = k.kam.call(u, t, t0)
			cs._cam.fov = c[2]
			cs._cam.global_position = c[0]
			cs._cam.look_at(c[1], Vector3.UP)
			cs._title.position.y = cs.get_viewport().get_visible_rect().size.y * 0.13  # otsikko ylhäällä: ei peitä ajoneuvoa
			if eka:
				eka = false
				cs._fade_to(0.0, 0.6)
			if not testattu and u >= 0.5:
				testattu = true
				await cs._testikohta(k.test)
			await cs.get_tree().process_frame
			var d := minf(cs.get_process_delta_time() / maxf(Engine.time_scale, 0.001) * cs.pikakelaus, 0.1)
			kulunut += d
			matka += vauhti * d
		cs._title.text = ""
	_lopeta_tekstit()


func _lopeta_tekstit() -> void:
	cs._title.text = ""
	if is_instance_valid(_kupla):
		_kupla.text = ""


## Kuplarivit äänen mukaan: jokainen rivi näkyy vähintään tasaosuutensa kuvan kestosta ja aina äänensä loppuun, joten kuva
## pitenee tarvittaessa. k.rajat = rivien loppuhetket (s).
func _aanen_mukaan(k: Dictionary) -> void:
	if k.has("sanoo") and k.sanoo[2] != null:  # puhuja ei kuvassa: ääni saa jatkua seuraavaan kuvaan
		var lainaus: float = Sfx.voice_length(k.sanoo[0], k.sanoo[1])
		if lainaus > 0.0:
			k.s = maxf(float(k.s), lainaus + cs.VOICE_TAIL)
	var kuplat: Array = k.get("kupla", [])
	if kuplat.is_empty():
		return
	var osa := float(k.s) / kuplat.size()
	var rajat: Array[float] = []
	var summa := 0.0
	for rivi: String in kuplat:
		var aani: float = Sfx.voice_length(k.get("aani", "muu"), rivi)
		summa += maxf(osa, aani + cs.VOICE_TAIL if aani > 0.0 else 0.0)
		rajat.append(summa)
	k.s = summa
	k.rajat = rajat


func _tekstit(k: Dictionary, u: float, t: Transform3D) -> void:
	var ala: Array = k.get("ala", [])
	if not ala.is_empty():
		cs._sub.text = ala[mini(int(u * ala.size()), ala.size() - 1)]
	var kuplat: Array = k.get("kupla", [])
	var i := 0
	while i < kuplat.size() - 1 and u * float(k.s) >= float(k.rajat[i]):
		i += 1
	var teksti: String = "" if kuplat.is_empty() else kuplat[i]
	if _kupla.text != teksti:
		_kupla.voice = k.get("aani", "muu")
		_kupla.text = teksti
		if k.get("puhuja") != null:
			Ilmeet.repliikki(k.puhuja, teksti)
	if teksti != "":
		_kupla.global_position = k.kohta.call(t)


## Ohitus: painallus, joka alkoi matkan aikana (edellisen ruudun tilaan verrattuna, kuten cutscene.gd _muutto_ohitus).
func _ohitus() -> bool:
	if not _ohi:
		for a: String in ["interact", "ui_cancel", "ui_accept"]:
			var nyt := Input.is_action_pressed(a)
			if nyt and not bool(_napit.get(a, true)):
				_ohi = true
			_napit[a] = nyt
	return _ohi


func _lopeta(done: Callable, ready := Callable()) -> void:
	if is_instance_valid(_ohje):
		_ohje.set_text("")
	await cs._wait_ready(ready)
	await cs._end(func() -> void:
		cs._cam.fov = 50.0
		if is_instance_valid(_ohje):
			_ohje.queue_free()
		cs._title.add_theme_font_size_override("font_size", 150)
		done.call())


## Matkan viimeinen kuva oikealla kartalla: juna jarruttaa rautatieaseman laituriin tai bussi ajaa linja-autoasemalle (Kajaani) tai
## matkakeskukseen (Vaala). nayta (main.gd _saapumiskartta) liittää kohdekartan mustassa ruudussa ja palauttaa sen solmun.
## Ohitettu matka menee suoraan perille.
func _saapuminen(laji: String, kohde: String, rivi: String, ready: Callable, nayta: Callable) -> void:
	if _ohi or not nayta.is_valid():
		return
	await cs._fade_to(1.0, 0.4)
	cs._title.text = ""
	cs._sub.text = "Ladataan…"
	await cs._wait_ready(ready)
	cs._sub.text = "Ladataan…"
	for i in 2:
		await cs.get_tree().process_frame
	var w: Node3D = nayta.call()  # liitos jumittaa hetken
	m.visible = false
	var cam: Array = _juna_asemalle(w) if laji == "juna" else _bussi_asemalle(w, kohde)
	var aja: Callable = cam[4]
	cs._cam.global_position = cam[0]
	cs._cam.look_at(cam[2], Vector3.UP)
	cs._cam.fov = cam[3]
	aja.call(0.0)
	if w.has_method("_cull"):  # Kajaanin väki näkyviin kameran ympäriltä (kartta ei ole vielä aktiivinen)
		w._cull(1.0)
	await cs._tasaantuu()
	cs._sub.text = rivi
	cs._fade_to(0.0, 0.5)
	var aika := 0.0
	const KESTO := 5.0
	while aika < KESTO and not _ohitus():
		var u := smoothstep(0.0, 1.0, aika / KESTO)
		aja.call(aika)
		cs._cam.global_position = (cam[0] as Vector3).lerp(cam[1], u)
		cs._cam.look_at(cam[2], Vector3.UP)
		await cs.get_tree().process_frame
		aika += cs.get_process_delta_time()
	cs._sub.text = ""


## [kameran alku, loppu, kohde, polttoväli, askel(aika)]: kamera aseman puolella laiturin päässä, juna tulee sitä kohti.
func _juna_asemalle(w: Node3D) -> Array:
	var tr: Node3D = w.train
	tr.random = false
	# Vaalassa laituri on 180 m pitkä ja asema sen toisessa päässä: juna tulee siitä suunnasta, että veturi pysähtyy aseman
	# kohdalle, ja kamera rajataan aseman eikä laiturin keskikohdan mukaan.
	var asema: Vector3 = w.station_keski()
	var ta: float = tr.nearest_t(asema)
	var ero: float = ta - float(w.station_t)
	tr.saavu(w.station_t, 42.0 if absf(ero) < 15.0 else 28.0, 1 if ero > 15.0 else 0)
	var p: Vector3 = tr.point_t(ta)
	var d: Vector3 = tr.dir_t(w.station_t) * float(tr._dir)  # ajosuunta: veturi tulee kameraa kohti ja ohi
	var c := 50.0 if absf(ero) < 15.0 else 34.0
	var s := asema - p
	s = (s - d * s.dot(d)) * Vector3(1, 0, 1)
	s = s.normalized()
	var g := func(q: Vector3) -> Vector3: return w.to_global(q)
	return [g.call(p + d * c + s * 3.4 + Vector3(0, 4.6, 0)), g.call(p + d * (c - 3.0) + s * 3.8 + Vector3(0, 3.8, 0)), g.call(p + s * 8.0 + Vector3(0, 3.0, 0)), 52.0,
		func(_a: float) -> void: pass]


func _bussi_asemalle(w: Node3D, kohde: String) -> Array:
	if kohde == "kajaani":  # aseman oma liikenne ajaa bussin laituriin 1
		var bt: Node3D = w.bus_traffic
		var q: Vector2 = bt.saavu("L1", "KAJAANI", 24.0)
		var y: float = bt.ground.call(q.x, q.y)
		var p := Vector3(q.x, y, q.y)
		return [bt.to_global(p + Vector3(-15.0, 2.9, 4.4)), bt.to_global(p + Vector3(-13.5, 2.5, 4.0)), bt.to_global(p + Vector3(4.0, 2.1, -1.6)), 54.0,
			func(_a: float) -> void: pass]
	# Vaala: matkakeskuksen edusta torin puolella, ovet rakennukseen päin ja etuovi pysäkin kohdalla.
	var f: Vector3 = w.bus_stop_out
	var ax := Vector3(-f.z, 0, f.x)
	var stop: Vector3 = w.bus_stop + f * 2.0 + ax * LinjaAuto.DOOR_FRONT
	var lv: Array = LinjaAuto.LIVERIES[0]
	var bn := LinjaAuto.build(cs._props, lv[0], lv[1], lv[2], "OULU", "KAJ-412", true)
	var aja := func(aika: float) -> void:
		const JARRU := 1.6
		const PYS := 4.2  # pysähdys tässä kohdassa kuvaa
		var j := maxf(PYS - aika, 0.0)
		var s := 0.5 * JARRU * j * j
		var p := stop - ax * s
		p.y = w.h(p.x, p.z) + 0.06
		bn.global_transform = w.global_transform * Transform3D(Basis.looking_at(ax, Vector3.UP), p)
		LinjaAuto.roll(bn, -s)
		LinjaAuto.set_doors(bn, clampf((aika - PYS) / 0.8, 0.0, 1.0))
	var yl := func(q: Vector3, k: float) -> Vector3: return w.to_global(Vector3(q.x, w.h(q.x, q.z) + k, q.z))
	return [yl.call(stop + ax * 23.0 + f * 17.0, 3.6), yl.call(stop + ax * 21.0 + f * 15.5, 3.1), yl.call(stop - f * 4.0 + ax * 3.0, 2.8), 52.0, aja]


## Kamera pientareella matkan kohdassa s, sivu m keskiviivasta, ylos m maasta.
func _pientareella(s: float, sivu: float, ylos: float) -> Vector3:
	return m.global_transform * m.maassa(sivu, -s, ylos)


## Ohiajo pientareelta: pitkä polttoväli kaukaa, ja ajoneuvo menee kameran ohi vasta kuvan viimeisillä hetkillä.
func _ohiajo(sec: float, vauhti: float, sivu: float, ylos: float, y: float, fov0 := 22.0, fov1 := 46.0) -> Dictionary:
	return {"s": sec, "kam": func(u: float, t: Transform3D, t0: float) -> Array:
		return [_pientareella(t0 + sec * vauhti + 5.0, sivu, ylos), t.origin + Vector3(0, y, 0), lerpf(fov0, fov1, u * u * u)]}


## Ikkunalasit kirkkaiksi: kasvot näkyvät tuulilasin läpi (pelimaailman tumma lasi himmentää ne).
func _kirkkaat_lasit(auto: Node3D) -> void:
	for mi: MeshInstance3D in auto.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count() if mi.mesh != null else 0:  # auton osat on yhdistetty pinnoiksi (vehicles.gd _merge_parts)
			var lasi := mi.get_active_material(i) as ShaderMaterial
			if lasi != null and lasi.shader == LASI:
				var kl: ShaderMaterial = lasi.duplicate()
				kl.set_shader_parameter("peitto", 0.1)
				var lika: Variant = lasi.get_shader_parameter("lika")
				kl.set_shader_parameter("lika", 0.3 * float(lika if lika != null else 0.0))  # pölykalvon reuna ei peitä kasvoja
				if mi.material_override != null:
					mi.material_override = kl
				else:
					mi.set_surface_override_material(i, kl)
				continue
			var mat := mi.get_active_material(i) as StandardMaterial3D
			if mat == null or mat.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA or mat.albedo_color.a > 0.95 or mat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
				continue
			var k: StandardMaterial3D = mat.duplicate()
			k.albedo_color = Color(0.75, 0.85, 0.9, 0.08)
			if mi.material_override != null:
				mi.material_override = k
			else:
				mi.set_surface_override_material(i, k)


## Ajovalot: hehkut keulaan (90-luvulla valot palavat maantiellä päivälläkin) ja illalla keila tielle.
func _ajovalot(auto: Node3D, p: Vector3) -> void:
	for sx: float in ([-1.0, 1.0] if p.x > 0.0 else [1.0]):
		var q := MeshInstance3D.new()
		var qm: QuadMesh = Maisema._pilvi_quad(Color(1.0, 0.93, 0.75, 0.85 if ilta else 0.6))
		qm.size = Vector2.ONE * (0.75 if ilta else 0.24)
		(qm.material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		(qm.material as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		q.mesh = qm
		q.position = Vector3(p.x * sx, p.y, p.z - 0.06)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		auto.add_child(q)
	if ilta:
		var l := SpotLight3D.new()
		l.position = Vector3(0, p.y, p.z)
		l.rotation_degrees.x = -5.0
		l.spot_range = 34.0
		l.spot_angle = 24.0
		l.light_color = Color(1.0, 0.92, 0.72)
		l.light_energy = 7.0
		auto.add_child(l)


## Vastaantulija: auto, joka ajaa vastaan omalla kaistallaan. Palauttaa askeleen func(aika) kutsuttavaksi.
func _vastaantulija(kohtaus_s: float, kohtaus_t: float) -> Callable:
	var a := Node3D.new()
	m.add_child(a)
	Vehicles.lada(a, Color(0.75, 0.62, 0.32), "OHX-271")
	Vehicles.kuski(a, "lada", {"shirt": Color(0.3, 0.4, 0.3), "pants": Color(0.2, 0.2, 0.25), "shoes": Color(0.1, 0.1, 0.1), "shoe": "nauhakenka",
		"hair": "Hair_Buzzed", "hair_color": Color(0.5, 0.45, 0.4), "height": 1.74})
	_ajovalot(a, VALOT.auto)
	return func(aika: float) -> void:
		var t: Transform3D = m.tf(kohtaus_s - (aika - kohtaus_t) * 19.0, -KAISTA)
		a.transform = Transform3D(t.basis * Basis(Vector3.UP, PI), t.origin)
		a.visible = aika < kohtaus_t + 5.0


func _pyorita(pyorat: Array, matka: float, sade: float) -> void:
	for w: Node3D in pyorat:
		w.rotation.x = -matka / sade


# --- Mopo ------------------------------------------------------------------------------------------------------------

func mopo(suunta: String, kyytilainen: Dictionary, txt: Array, done: Callable, ready: Callable) -> void:
	var vaalaan := suunta == "vaala"
	await _aloita(txt[0], txt[1], {"siemen": 7 if vaalaan else 11, "jarvi": 1.0 if vaalaan else 0.0, "kyltti": [txt[2], -66.0], "lato": -104.0,
		"pellot": [[-1.0, -165.0, -48.0]] if vaalaan else [[1.0, -165.0, -48.0]], "pituus": 240.0,
		"ohiajo": [1.5 + 2.6 * 12.0 + 5.0, 6.4]}, 0.8)
	var Mopo: GDScript = load("res://scripts/mopo.gd")
	var pyora := Node3D.new()
	m.add_child(pyora)
	var pyorat: Array = Mopo.build_model(pyora, "pappa", Mopo.MopoMalli.PUNAINEN, {"kori": kyytilainen.is_empty()})  # kyytiläinen korin paikalla
	var kuski: Node3D = Mopo.make_rider(pyora)
	if not kyytilainen.is_empty():
		Mopo.make_passenger(pyora, kyytilainen)
	_ajovalot(pyora, VALOT.mopo)
	var kone := Moottori.soitin(cs._props, "mopo", -5.0)
	Moottori.kierrokset(kone, 3.7)  # 45 km/h: lähes täydet kierrokset
	kone.play()
	var asento := [false]
	var pelto := -1.0 if vaalaan else 1.0
	await _aja([
		_ohiajo(2.6, 12.0, 6.4, 0.6, 0.95),
		{"s": 2.9, "kam": func(u: float, t: Transform3D, _t0: float) -> Array:
			return [t * Vector3(-pelto * lerpf(4.6, 3.7, u), 1.25, lerpf(1.2, -1.6, u)), t * Vector3(0, 1.0, -0.25), 46.0]},
		{"s": 2.8, "kam": func(u: float, t: Transform3D, _t0: float) -> Array:
			return [t * Vector3(lerpf(0.75, 1.15, u), 1.5, lerpf(-2.7, -2.3, u)), t * Vector3(0.02, 1.33, 0.1), 36.0]},
	], 12.0, func(t: Transform3D, matka: float, aika: float) -> void:
		pyora.global_transform = t * Transform3D(Basis(Vector3.BACK, sin(aika * 1.7) * 0.03), Vector3.ZERO)
		_pyorita(pyorat, matka, 0.3)
		if not asento[0]:
			asento[0] = true
			Mopo.pose_rider(kuski), 1.5)
	kone.stop()
	cs._sub.text = ""
	await _lopeta(done, ready)


# --- Taksi -----------------------------------------------------------------------------------------------------------

func _taksin_vaki(taksi: Node3D) -> Array:
	var k := Vehicles.kuski(taksi, "mercedes", Looks.TAXI_DRIVER.merged({"kuka": "taksikuski"}))
	var me := Looks.make(taksi, Looks.player())
	Looks.add_cap(me)
	me.play("Sitting_Idle", 0.0)
	Vehicles.istuta(me, "mercedes", "etu")
	_kirkkaat_lasit(taksi)
	return [k, me]


func _tuulilasista(u: float, t: Transform3D, _t0: float) -> Array:
	return [t * Vector3(lerpf(-0.14, 0.16, u), 1.32, lerpf(-2.55, -2.35, u)), t * Vector3(0.0, 1.29, 0.1), 35.0]


func taksi(otsikko: String, ala: String, rivit: Array, done: Callable, rekka: bool) -> void:
	await _aloita(otsikko, ala, {"siemen": 41, "valot": true, "kaupunki": true, "piiput": true, "pellot": [[1.0, -120.0, -10.0]], "lato": -70.0, "pituus": 300.0,
		"ohiajo": [2.8 * 17.0 + 5.0, 6.6]}, 0.8)
	var auto := Node3D.new()
	m.add_child(auto)
	var pyorat: Array = []
	var puhuja: Node3D = null
	if rekka:
		load("res://scripts/rekka.gd").rakenna(auto, Color(0.15, 0.3, 0.65))
		puhuja = Vehicles.kuski(auto, "rekka", Looks.TAXI_DRIVER)
	else:
		pyorat = Vehicles.taxi(auto)
		puhuja = _taksin_vaki(auto)[0]
		_ajovalot(auto, VALOT.mercedes)
	var kone := Moottori.soitin(cs._props, "auto", -7.0)
	Moottori.kierrokset(kone, 2.0)
	kone.play()
	var vastaan := _vastaantulija(58.0, 3.4)
	var aani := "rekkakuski" if rekka else "taksikuski"
	var yla := 4.6 if rekka else KUPLA_AUTOSSA  # kupla kuljettajan pään ja taksikuvun yllä
	var eka: Array = rivit.slice(0, maxi(1, rivit.size() - 1))
	await _aja([
		_ohiajo(2.8, 17.0, 6.6, 0.7, 0.8 if not rekka else 1.8).merged({"ala": [ala]}),
		{"s": 2.5 * eka.size(), "ala": [""], "kupla": eka, "puhuja": puhuja, "aani": aani, "kohta": func(t: Transform3D) -> Vector3: return t * Vector3(-0.35, yla, 0.0),
			"kam": _tuulilasista if not rekka else func(u: float, t: Transform3D, _t0: float) -> Array:
				return [t * Vector3(lerpf(6.5, 5.0, u), 2.6, -13.0), t * Vector3(0, 2.4, -3.0), 45.0]},
		{"s": 2.8, "ala": [""], "kupla": rivit.slice(-1) if rivit.size() > 1 else [], "puhuja": puhuja, "aani": aani,
			"kohta": func(t: Transform3D) -> Vector3: return t * Vector3(-0.35, yla + 0.35, 0.0),
			"kam": func(u: float, t: Transform3D, _t0: float) -> Array:
				return [t * Vector3(lerpf(-3.0, -1.6, u), lerpf(1.7, 3.6, u), lerpf(7.0, 9.5, u)), t * Vector3(0.6, 1.3, -14.0), 50.0]},
	], 17.0, func(t: Transform3D, matka: float, aika: float) -> void:
		auto.global_transform = t
		_pyorita(pyorat, matka, 0.31)
		vastaan.call(matka / 17.0))
	kone.stop()
	await _lopeta(done)


## Paluu baarista mökille: matka tilastoineen, väsynyt sankari etupenkillä ja lopuksi mökin takapiha, johon taksi jättää
## hänet (samat paikat kuin alkukohtaus.gd _piha). mokki = mokki.gd-solmu.
func taksi_kotiin(mokki: Node3D, stats: String, rivit: Array, done: Callable) -> void:
	await _aloita("TAKAISIN MÖKILLE", stats, {"siemen": 43, "pellot": [[-1.0, -130.0, -20.0]], "lato": -75.0, "pituus": 240.0}, 0.8)
	Sfx.music_play(0.8, Sfx.MUSIC_CHORUS)
	var auto := Node3D.new()
	m.add_child(auto)
	var pyorat: Array = Vehicles.taxi(auto)
	var vaki := _taksin_vaki(auto)
	var me: Node3D = vaki[1]
	me.set_override("neck_01", Vector3.RIGHT, 0.42)  # pää retkottaa: ilta takana
	me.set_override("Head", Vector3.BACK, 0.22)
	if me.ilmeet != null:
		me.ilmeet.aseta({"silma_v": 0.55, "silma_o": 0.55, "suu_alas": 0.35, "kulmat_sisa": 0.3})  # silmät puoliummessa
	_ajovalot(auto, VALOT.mercedes)
	var kone := Moottori.soitin(cs._props, "auto", -7.0)
	Moottori.kierrokset(kone, 2.0)
	kone.play()
	await _aja([
		{"s": 4.0, "kam": func(u: float, t: Transform3D, _t0: float) -> Array:
			return [t * Vector3(lerpf(2.9, 2.1, u), 0.95, lerpf(-8.0, -6.2, u)), t * Vector3(-0.2, 0.95, 0.0), 42.0]},
		{"s": 2.3 * maxi(1, rivit.size() - 1), "kupla": rivit.slice(0, maxi(1, rivit.size() - 1)), "puhuja": vaki[0], "aani": "taksikuski",
			"kohta": func(t: Transform3D) -> Vector3: return t * Vector3(-0.35, KUPLA_AUTOSSA, 0.0), "kam": _tuulilasista},
	], 16.0, func(t: Transform3D, matka: float, _aika: float) -> void:
		auto.global_transform = t
		_pyorita(pyorat, matka, 0.31))
	kone.stop()
	if not _ohi:
		await cs._fade_to(1.0, 0.45)
		await _takapiha(mokki, rivit)
	await _lopeta(done)


func _takapiha(mokki: Node3D, rivit: Array) -> void:
	m.queue_free()
	for n: Variant in cs.hide_nodes:
		if is_instance_valid(n):
			n.visible = false
	var Mk: GDScript = load("res://scripts/mokki.gd")
	var ank := Node3D.new()
	cs._props.add_child(ank)
	ank.global_transform = mokki.global_transform
	var maa := func(x: float, z: float) -> Vector3: return Vector3(x, Mk.h(x, z), z)
	var tie_a := Vector3(1.0, 0, -4.5)
	var pois: Vector3 = (Mk.RIDE_LOCAL - tie_a).normalized()
	var me := Looks.make(ank, Looks.player())
	Looks.add_cap(me)
	me.position = maa.call(1.4, -7.2)
	me.rotation.y = B.yaw_to(pois)
	me.play("Idle", 0.0)
	me.set_override("neck_01", Vector3.RIGHT, 0.3)
	var auto := Node3D.new()
	ank.add_child(auto)
	var a := tie_a + pois * 6.5
	var auto_yaw := B.yaw_to(pois)
	Vehicles.maan_mukaan(auto, a, auto_yaw, Mk.h)  # piha on rinteessä: auto maan mukaan kallelleen
	var pyorat: Array = Vehicles.taxi(auto)
	Vehicles.kuski(auto, "mercedes", Looks.TAXI_DRIVER)
	_ajovalot(auto, VALOT.mercedes)
	var kam: Vector3 = mokki.to_global(maa.call(5.8, -5.4) + Vector3(0, 1.9, 0))
	var kohde: Vector3 = mokki.to_global(maa.call(-0.8, -11.5) + Vector3(0, 0.95, 0))
	cs._cam.fov = 50.0
	cs._cam.global_position = kam
	cs._cam.look_at(kohde, Vector3.UP)
	cs._sub.text = "Taksi jätti sinut Paapelin pihaan."
	_kupla.voice = "taksikuski"
	_kupla.text = rivit[-1]
	_kupla.global_position = auto.global_position + Vector3(0, 2.1, 0)
	Sfx.music_stop(1.5)
	cs._fade_to(0.0, 0.5)
	var hyvasti := maxf(2.4, Sfx.voice_length("taksikuski", rivit[-1]) + 0.2)
	var s := 0.0
	while s < 5.0 and not _ohitus():
		var k := clampf((s - 1.8) / 4.6, 0.0, 1.0)
		var p := a + pois * 20.0 * k * k
		Vehicles.maan_mukaan(auto, p, auto_yaw, Mk.h)
		_pyorita(pyorat, 20.0 * k * k, 0.31)
		cs._cam.global_position = kam + Vector3(0, s * 0.03, 0)
		if s > hyvasti:
			_kupla.text = ""
		await cs.get_tree().process_frame
		s += minf(cs.get_process_delta_time() * cs.pikakelaus, 0.1)
	_kupla.text = ""


# --- Bussi ja oma auto: valtatie 22 Oulujärven rannalla ---------------------------------------------------------------

func _valtatie(kohde: String) -> Dictionary:
	var vaalaan := kohde == "vaala"
	var jarvi := -1.0 if vaalaan else 1.0  # Kajaanista Vaalaan järvi vasemmalla, takaisin oikealla
	return {"siemen": 22 if vaalaan else 23, "jarvi": jarvi, "kyltti": ["VAALA  35\nOULU  110" if vaalaan else "KAJAANI  40\nPALTAMO  15", -128.0],
		"pellot": [[-jarvi, -190.0, -70.0]], "lato": -120.0, "pituus": 300.0, "piiput": not vaalaan}


func bussi(kohde: String, rivit: Array, done: Callable, ready: Callable, nayta := Callable()) -> void:
	var vaalaan := kohde == "vaala"
	var jarvi := -1.0 if vaalaan else 1.0
	await _aloita("VAALAAN" if vaalaan else "KAJAANIIN", "", _valtatie(kohde).merged({"ohiajo": [2.9 * 18.0 + 5.0, 7.6]}), 0.6)
	var auto := Node3D.new()
	m.add_child(auto)
	var lv: Array = LinjaAuto.LIVERIES[0]
	var bn := LinjaAuto.build(auto, lv[0], lv[1], lv[2], "OULU" if vaalaan else "KAJAANI", "KAJ-412", true)
	_ajovalot(auto, VALOT.bussi)
	var me := Looks.make(bn, Looks.player())  # ikkunapaikalla järven puolella, kolmannella penkkirivillä
	Looks.add_cap(me)
	me.name = "Matkustaja"
	me.play("Sitting_Idle", 0.0)
	Pose.seat(me, Vector3(0, 0, -1), Vector3(jarvi * LinjaAuto.ISTUIN_X[0], LinjaAuto.FLOOR + 0.48, -1.98))
	Pose.feet_to_floor(me, LinjaAuto.FLOOR, Vector3(0, 0, -1))
	me.set_override("neck_01", Vector3.UP, -jarvi * 0.35)  # katse ikkunasta järvelle
	var sisavalo := OmniLight3D.new()
	sisavalo.position = Vector3(-jarvi * 0.4, LinjaAuto.FLOOR + 1.3, -2.6)
	sisavalo.omni_range = 4.0
	sisavalo.light_energy = 0.35
	sisavalo.light_color = Color(1.0, 0.94, 0.84)
	bn.add_child(sisavalo)
	var kone := Moottori.soitin(cs._props, "bussi", -4.0)
	Moottori.kierrokset(kone, 1.6)
	kone.play()
	var f := LinjaAuto.FLOOR
	await _aja([
		_ohiajo(2.9, 18.0, 7.6, 0.8, 1.6, 26.0, 50.0).merged({"ala": [rivit[0]], "sanoo": ["bussikuski", String(rivit[0]).get_slice("\"", 1), null]}),
		{"s": 3.6, "ala": [rivit[1]], "kam": func(u: float, t: Transform3D, _t0: float) -> Array:  # käytävän yli: sankari ja järvi ikkunassa
			return [t * Vector3(-jarvi * lerpf(0.5, 0.36, u), f + 1.42, lerpf(-3.12, -3.0, u)), t * Vector3(jarvi * 0.86, f + 1.12, -1.75), 52.0]},
		{"s": 2.7, "ala": [rivit[2]], "kam": func(u: float, t: Transform3D, _t0: float) -> Array:
			return [t * Vector3(-jarvi * lerpf(7.5, 6.0, u), lerpf(2.6, 5.0, u), lerpf(-15.0, -12.5, u)), t * Vector3(jarvi * 2.0, 1.4, 2.0), 48.0]},
		{"s": 2.7, "ala": [rivit[3]], "kam": func(u: float, t: Transform3D, _t0: float) -> Array:
			return [t * Vector3(-jarvi * lerpf(2.0, 1.2, u), lerpf(4.2, 5.4, u), lerpf(12.5, 15.0, u)), t * Vector3(0, 1.4, -14.0), 50.0]},
	], 18.0, func(t: Transform3D, matka: float, aika: float) -> void:
		auto.global_transform = t
		LinjaAuto.roll(bn, matka)
		bn.position.y = sin(aika * 7.0) * 0.012)
	kone.stop()
	await _saapuminen("bussi", kohde, rivit[4], ready, nayta)
	await _lopeta(done, ready)


func oma_auto(kohde: String, tiedot: Dictionary, done: Callable, ready: Callable) -> void:
	var jarvi := -1.0 if kohde == "vaala" else 1.0
	await _aloita(tiedot.get("title", ""), "", _valtatie(kohde), 0.7)
	var auto := Node3D.new()
	m.add_child(auto)
	var malli: String = tiedot.get("malli", "saab")
	var pyorat: Array = Vehicles.henkiloauto(auto, malli, tiedot.get("vari", Color.WHITE), tiedot.get("kilpi", ""))
	var kuski := Vehicles.kuski(auto, malli, Looks.player())
	if kuski != null:
		Looks.add_cap(kuski)
	_kirkkaat_lasit(auto)
	var mitat: Dictionary = Vehicles.TUUNAUS_MITAT.get("volvo" if malli == "volvo_farmari" else malli, Vehicles.TUUNAUS_MITAT.saab)
	var karry: Node3D = cs._perakarry(auto, float(mitat.back))
	_ajovalot(auto, VALOT.auto)
	cs.oma_auto_cast = {"auto": auto, "karry": karry, "kuski": kuski}
	var kone := Moottori.soitin(cs._props, "auto", -5.0)
	Moottori.kierrokset(kone, 2.0)  # maantievauhti isolla vaihteella
	kone.play()
	var rivit: Array = tiedot.get("repliikit", [])
	var r := func(i: int) -> Array: return [rivit[mini(i, rivit.size() - 1)]] if not rivit.is_empty() else []
	await _aja([
		{"s": 3.2, "ala": r.call(0), "kam": func(u: float, t: Transform3D, _t0: float) -> Array:  # kyljestä matalalta: auto, aisa ja kärry
			return [t * Vector3(-jarvi * lerpf(7.0, 6.2, u), 1.2, lerpf(-0.5, 2.6, u)), t * Vector3(0, 0.85, 1.7), 50.0]},
		{"s": 2.7, "ala": r.call(1), "test": "auto_ajo", "kam": func(u: float, t: Transform3D, _t0: float) -> Array:
			return [t * Vector3(lerpf(0.4, 0.1, u), 1.3, lerpf(-2.5, -2.3, u)), t * Vector3(-0.2, 1.1, 0.1), 30.0]},
		{"s": 2.9, "ala": r.call(2), "kam": func(u: float, t: Transform3D, _t0: float) -> Array:
			return [t * Vector3(-jarvi * lerpf(5.5, 4.5, u), lerpf(2.0, 4.4, u), lerpf(-10.5, -9.0, u)), t * Vector3(jarvi * 1.4, 0.9, 1.6), 48.0]},
	], 17.0, func(t: Transform3D, matka: float, _aika: float) -> void:
		auto.global_transform = t
		_pyorita(pyorat, matka, 0.32)
		_pyorita(karry.get_meta("pyorat"), matka, 0.28))
	kone.stop()
	await _lopeta(done, ready)


# --- Pentin kiertue ---------------------------------------------------------------------------------------------------

## Kiertueen yö (pelin kello, min): ilta-aurinko, yön sininen hetki ja auringonnousu järven yllä (kesäyö, cutscene.gd _kello_valo).
const KIERTUE_KELLO := [22.2 * 60.0, 28.8 * 60.0]  # 22.12 -> 4.48: aurinko noin 6° horisontin yllä
const KIERTUE_VAUHTI := 19.0
## Katon lisävalot (vehicles.gd pentin_auto: neljä lamppua katon etureunassa) auton kehyksessä.
const KIERTUE_LISAVALOT := Vector3(0.45, 2.06, -1.1)


## Pentin kiertue (rikos/pentti.gd, joka kolmas kyyti): BangBus ajaa kesäyön läpi Kajaanista Kuhmon kautta Suomussalmelle.
## Pentti ratissa laulaa humppaa ja pelaaja istuu etupenkillä. Kuvat: ohiajo pientareen kukkien takaa illan kajossa, tuulilasin
## läpi (kojelaudan valo kasvoilla), matala sivukuva järven rannassa, kuljettajan sivuikkunasta ja lopuksi nouseva kuva, jossa
## auto ajaa kotiin päin tienviitan ohi aamuauringossa. Kello kulkee kuvien mukana (aikaviive), lisävalot palavat yön ajan.
func pentti_kiertue(stats: String, rivit: Array, done: Callable) -> void:
	var kello0: float = cs.get_parent().clock_min if cs.get_parent() != null and "clock_min" in cs.get_parent() else -1.0
	cs._kello_valo(KIERTUE_KELLO[0])
	await _aloita("PENTIN KIERTUE", stats, {"siemen": 57, "jarvi": 1.0, "kyltti": ["VAALA  190\nKAJAANI  110", -365.0],
		"pellot": [[-1.0, -260.0, -150.0]], "lato": -200.0, "pituus": 520.0, "valot": true, "ohiajo": [3.0 * KIERTUE_VAUHTI + 5.0, 6.4],
		"ilta": true}, 0.0)
	var synth := preload("res://scripts/humppa_synth.gd")
	var wav: AudioStream = synth.cached(synth.SONGS[0]) if not synth.SONGS.is_empty() else null
	if wav != null:
		Sfx.music_play(0.8, 0.0, "pentti_humppa", wav)
	else:
		Sfx.music_play(0.8, Sfx.MUSIC_CHORUS)
	var auto := Node3D.new()
	m.add_child(auto)
	var built: Dictionary = Vehicles.pentin_auto(auto)
	var pyorat: Array = built.wheels
	var pentti := Vehicles.kuski(auto, "hiace", Looks.PENTTI)
	var me := Looks.make(auto, Looks.player())
	Looks.add_cap(me)
	me.play("Sitting_Idle", 0.0)
	Vehicles.istuta(me, "hiace", "etu")
	_kirkkaat_lasit(auto)
	_ajovalot(auto, VALOT.hiace)
	var lisa := _lisavalot(auto)
	# Kojelaudan lämmin valo ohjaamossa: kasvot näkyvät tuulilasin läpi yölläkin.
	var koje := OmniLight3D.new()
	koje.light_color = Color(1.0, 0.7, 0.4)
	koje.omni_range = 1.6
	koje.light_energy = 0.0
	koje.position = Vector3(0, 1.05, -1.75)
	auto.add_child(koje)
	var kone := Moottori.soitin(cs._props, "auto", -9.0)
	Moottori.kierrokset(kone, 2.2)
	kone.play()
	var vastaan := _vastaantulija(150.0, 6.6)
	var kupla := func(t: Transform3D) -> Vector3: return t * Vector3(-0.3, 2.5, -1.0)  # lisävalojen yllä
	var n := rivit.size()
	var kuvat := [
		_ohiajo(3.0, KIERTUE_VAUHTI, 6.4, 0.8, 1.2),
		{"s": 2.6 * 2, "ala": [""], "kupla": rivit.slice(0, 2), "puhuja": pentti, "aani": "pentti", "kohta": kupla,
			"kam": func(u: float, t: Transform3D, _t0: float) -> Array:
				return [t * Vector3(lerpf(-0.12, 0.12, u), 1.68, lerpf(-2.8, -2.6, u)), t * Vector3(0.0, 1.4, -0.95), 32.0]},
		{"s": 3.4, "kupla": rivit.slice(2, 3), "puhuja": pentti, "aani": "pentti", "kohta": kupla,
			"kam": func(u: float, t: Transform3D, _t0: float) -> Array:  # matalalta järven puolelta: liekit, banderolli ja järvi
				return [t * Vector3(lerpf(5.2, 4.4, u), 0.55, lerpf(-6.0, 1.5, u)), t * Vector3(0.0, 1.1, -0.4), 46.0]},
		{"s": 2.6 * maxi(1, n - 4), "kupla": rivit.slice(3, maxi(4, n - 1)), "puhuja": pentti, "aani": "pentti", "kohta": kupla,
			"kam": func(u: float, t: Transform3D, _t0: float) -> Array:  # kuljettajan sivuikkunasta: Pentti laulaa, kyytiläinen takana
				return [t * Vector3(-1.85, 1.6, lerpf(-1.4, -0.85, u)), t * Vector3(0.15, 1.47, -1.0), 32.0]},
		{"s": 4.2, "kupla": rivit.slice(-1), "puhuja": pentti, "aani": "pentti", "kohta": func(t: Transform3D) -> Vector3: return t * Vector3(-0.3, 2.9, -1.0),
			"kam": func(u: float, t: Transform3D, _t0: float) -> Array:  # takaa nousten: tie, järvi ja nouseva aurinko edessä
				return [t * Vector3(lerpf(-1.8, -3.2, u), lerpf(1.9, 7.5, u), lerpf(7.0, 13.0, u)), t * Vector3(1.5, 1.0, -22.0), 52.0]},
	]
	var kesto := 0.0
	for k: Dictionary in kuvat:
		kesto += float(k.s)
	var aika := [0.0]
	await _aja(kuvat, KIERTUE_VAUHTI, func(t: Transform3D, matka: float, _kulunut: float) -> void:
		auto.global_transform = t
		_pyorita(pyorat, matka, 0.31)
		vastaan.call(matka / KIERTUE_VAUHTI)
		aika[0] = matka / KIERTUE_VAUHTI
		var u := clampf(aika[0] / kesto, 0.0, 1.0)
		var kello := lerpf(KIERTUE_KELLO[0], KIERTUE_KELLO[1], u)
		cs._kello_valo(kello)
		# Aurinko kiertää aikaviiveessä tien suuntaan: aamulla se nousee edestä hieman oikealta (järven puolelta) ja näkyy
		# loppukuvassa taivaalla (sky.gdshader piirtää kiekon valon suuntaan). Korkeus pelin kellosta (_day_rhythm).
		if cs.sun != null:
			var eteen := -t.basis.z
			eteen.y = 0.0
			var kohti := eteen.normalized().rotated(Vector3.UP, lerpf(1.6, -0.3, u))
			var e := deg_to_rad(maxf(cs.get_parent()._sun_elevation(kello), 2.0)) if cs.get_parent().has_method("_sun_elevation") else 0.1
			kohti = (kohti * cos(e) + Vector3.UP * sin(e)).normalized()
			cs.sun.global_basis = Basis.looking_at(-kohti, Vector3.UP)
		# Yö: lisävalot ja kojelauta palavat sinisen hetken ajan ja sammuvat aamun valjetessa.
		var yo := smoothstep(22.4 * 60.0, 23.4 * 60.0, kello) * (1.0 - smoothstep(27.7 * 60.0, 28.3 * 60.0, kello))
		koje.light_energy = 0.9 * yo
		for l: Node3D in lisa:
			l.visible = yo > 0.3)
	kone.stop()
	await _lopeta(func() -> void:
		if kello0 >= 0.0:
			cs._kello_valo(kello0)
		done.call())


## Katon lisävalot palamaan: hehku lamppuihin ja yksi keila tielle. Palauttaa solmut (näkyvyys yön mukaan).
func _lisavalot(auto: Node3D) -> Array:
	var out: Array = []
	for k in 4:
		var q := MeshInstance3D.new()
		var qm: QuadMesh = Maisema._pilvi_quad(Color(1.0, 0.95, 0.8, 0.9))
		qm.size = Vector2.ONE * 0.55
		(qm.material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		(qm.material as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		q.mesh = qm
		q.position = Vector3(-KIERTUE_LISAVALOT.x + k * KIERTUE_LISAVALOT.x * 2.0 / 3.0, KIERTUE_LISAVALOT.y, KIERTUE_LISAVALOT.z)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		auto.add_child(q)
		out.append(q)
	var l := SpotLight3D.new()
	l.position = Vector3(0, KIERTUE_LISAVALOT.y, KIERTUE_LISAVALOT.z - 0.1)
	l.rotation_degrees.x = -7.0
	l.spot_range = 55.0
	l.spot_angle = 30.0
	l.light_color = Color(1.0, 0.95, 0.8)
	l.light_energy = 5.0
	auto.add_child(l)
	out.append(l)
	return out


# --- Juna ------------------------------------------------------------------------------------------------------------

func juna(kohde: String, rivit: Array, done: Callable, ready: Callable, nayta := Callable()) -> void:
	var vaalaan := kohde == "vaala"
	await _aloita("VAALAAN" if vaalaan else "KAJAANIIN", "", {"laji": "rata", "siemen": 4 if vaalaan else 19, "jarvi": 1.0, "pituus": 420.0,
		"pellot": [[-1.0, -330.0, -210.0]], "lato": -262.0, "aukot": [[1.0, -275.0, -165.0]], "piiput": not vaalaan}, 0.6)
	var vaunut: Array = []  # [solmu, keskikohta veturin keulasta]
	var off := 0.0
	for sp: Array in [["veturi", 14.0], ["vaunu", 26.4], ["vaunu", 26.4], ["ravintola", 26.4], ["vaunu", 26.4]]:  # sama juna kuin asemilla (train.gd _spawn)
		var n := Node3D.new()
		m.add_child(n)
		if sp[0] == "veturi":
			Train.build_diesel(n, sp[1])
			n.add_child(_dieselsavu())
		else:
			Train.build_coach(n, sp[1], sp[0] == "ravintola")
		vaunut.append([n, off + float(sp[1]) / 2.0])
		off += float(sp[1]) + Junamalli.VALI
	var sisus := Node3D.new()
	m.add_child(sisus)
	var vaki := _vaunun_sisus(sisus)
	sisus.visible = false
	var jyly := AudioStreamPlayer.new()
	jyly.stream = Sfx.stream("juna_sisalla")
	jyly.bus = "SFX"
	cs._props.add_child(jyly)
	jyly.play()
	var sisalla := func(on: bool) -> void:
		sisus.visible = on
		(vaunut[1][0] as Node3D).visible = not on  # ulkokuori pois: aurinko paistaa ikkunoista sisään
	var konnari: Node3D = vaki[1]
	await _aja([
		{"s": 2.8, "kam": func(u: float, t: Transform3D, t0: float) -> Array:
			return [_pientareella(t0 + 66.0, 7.4, 1.2), t * Vector3(0, 2.0, lerpf(0.0, 6.0, u)), lerpf(26.0, 46.0, u * u)]},
		{"s": 4.0, "ala": [rivit[0]], "alku": sisalla.bind(true), "sanoo": ["konnari", String(rivit[0]).get_slice("\"", 1), konnari],
			"kam": func(u: float, _t: Transform3D, _t0: float) -> Array:
				var t := sisus.global_transform
				return [t * Vector3(-1.12, 2.62 - u * 0.05, lerpf(1.35, 1.2, u)), t * Vector3(0.55, 2.3, -0.35), 58.0]},
		# Kamera on junan ja rannan puurivin (sivulla 10,5 m tai enemmän) välissä: puut eivät jää eteen, vaikka konnarin ääni venyttää
		# edellistä kuvaa ja tämä kuva osuu eri kohtaan rataa.
		{"s": 2.8, "ala": [rivit[1]], "alku": sisalla.bind(false), "kam": func(u: float, t: Transform3D, _t0: float) -> Array:
			return [t * Vector3(lerpf(8.4, 7.4, u), lerpf(2.6, 6.2, u), lerpf(-21.0, -15.0, u)), t * Vector3(0.8, 1.9, 16.0), 52.0]},
		{"s": 5.2, "ala": [rivit[2], rivit[3]], "kam": func(u: float, t: Transform3D, _t0: float) -> Array:
			return [t * Vector3(lerpf(5.2, 3.8, u), lerpf(6.4, 7.4, u), lerpf(30.0, 24.0, u)), t * Vector3(-1.0, 2.2, -22.0), 52.0]},
	], 21.0, func(_t: Transform3D, matka: float, _aika: float) -> void:
		for vn: Array in vaunut:  # jokainen vaunu omassa kohdassaan radalla: juna taipuu mutkassa
			vn[0].transform = m.tf(matka - float(vn[1]) + 7.0)
			vn[0].position.y += 0.22
		sisus.transform = (vaunut[1][0] as Node3D).transform, 0.0, 30.0)
	jyly.stop()
	await _saapuminen("juna", kohde, rivit[4], ready, nayta)
	await _lopeta(done, ready)


func _dieselsavu() -> CPUParticles3D:
	var s: CPUParticles3D = m._savu(Junamalli.PAKOPUTKI, 0.9, Color(0.28, 0.28, 0.3, 0.42))
	s.lifetime = 1.8
	s.amount = 22
	s.preprocess = 1.8
	s.gravity = Vector3(0, 0.4, 0)
	s.direction = Vector3(0, 1, 0)
	return s


## Pikajunan 2. luokan avo-osasto vaunun kehyksessä: vastakkaiset siniset plyysipenkit, pöytä ikkunan alla, verhot, hattuhylly ja
## käytävä. Sankari istuu ikkunan vieressä järven puolella (+X) menosuuntaan, konnari seisoo käytävällä. Palauttaa [sankari, konnari].
func _vaunun_sisus(p: Node3D) -> Array:
	var lattia := 1.38
	var seina := B.mat(Color(0.79, 0.74, 0.64))
	var puu := B.mat(Color(0.5, 0.34, 0.2))
	var alu := Vehicles.chrome()
	var plyysi := B.shader_mat("res://shaders/ground.gdshader", {"color_a": Color(0.13, 0.2, 0.42), "color_b": Color(0.2, 0.29, 0.55), "scale": 1.6,
		"fine_scale": 7.0, "bump": 0.12, "roughness_v": 1.0})
	var osa := func(koko: Vector3, paikka: Vector3, mat: Material, c := 0.0, rot := Vector3.ZERO) -> MeshInstance3D:
		var mi: MeshInstance3D = Vehicles._bevel_box(p, koko, paikka, c, mat) if c > 0.0 else Vehicles.part(p, B.boxm(koko), paikka, mat)
		mi.rotation_degrees += rot
		return mi
	osa.call(Vector3(2.9, 0.06, 6.4), Vector3(0, lattia - 0.03, 0), B.mat(Color(0.34, 0.31, 0.29)))
	osa.call(Vector3(0.62, 0.012, 6.4), Vector3(-0.42, lattia + 0.006, 0), B.mat(Color(0.42, 0.14, 0.14)))  # käytävän matto
	osa.call(Vector3(2.9, 0.05, 6.4), Vector3(0, 3.62, 0), B.mat(Color(0.88, 0.86, 0.8)))
	# Ikkunaseinä: ikkunat samoissa kohdissa ja samankokoisina kuin ulkokuoressa (juna_vaunu.gdshader): väli 1,9 m, leveys 1,2, y 2,16–3,11.
	var x := 1.43
	var jako := Junamalli.IKKUNAVALI
	for sx: float in [1.0, -1.0]:
		osa.call(Vector3(0.08, 2.16 - lattia, 6.4), Vector3(sx * x, (2.16 + lattia) / 2.0, 0), seina)
		osa.call(Vector3(0.08, 3.62 - 3.11, 6.4), Vector3(sx * x, (3.62 + 3.11) / 2.0, 0), seina)
		for z: float in [-1.5, -0.5, 0.5, 1.5]:
			osa.call(Vector3(0.08, 0.95, jako - 1.2), Vector3(sx * x, 2.635, z * jako), seina)
		for z: float in [-jako, 0.0, jako]:
			for sy: float in [2.16, 3.11]:
				osa.call(Vector3(0.05, 0.045, 1.26), Vector3(sx * (x - 0.04), sy, z), alu)
			if z != 0.0:  # avattava yläruutu joka toisessa ikkunassa
				osa.call(Vector3(0.03, 0.035, 1.2), Vector3(sx * (x + 0.02), 2.90, z), alu)
			for sz: float in [-0.61, 0.61]:
				osa.call(Vector3(0.05, 0.95, 0.045), Vector3(sx * (x - 0.04), 2.635, z + sz), alu)
				osa.call(Vector3(0.02, 1.0, 0.18), Vector3(sx * (x - 0.085), 2.62, z + sz * 1.05 - signf(sz) * 0.0675), B.mat(Color(0.6, 0.41, 0.32)))  # verhon tausta: laskosten väli ei jää auki
				for k in 4:  # laskostettu verho
					osa.call(Vector3(0.05, 1.0, 0.05), Vector3(sx * (x - 0.09 - 0.018 * (k % 2)), 2.62, z + sz * 1.05 - signf(sz) * k * 0.045), B.mat(Color(0.71, 0.5, 0.39).darkened(0.12 * (k % 2))), 0.02)
		# Kattokaari: vino levy seinän ja katon välissä.
		(osa.call(Vector3(0.40, 0.03, 6.4), Vector3(sx * 1.24, 3.49, 0), B.mat(Color(0.86, 0.83, 0.75))) as Node3D).rotation_degrees.z = -sx * 42.0
		osa.call(Vector3(0.05, 0.05, 6.4), Vector3(sx * (x - 0.06), 2.0, 0), puu)  # ikkunalista
		osa.call(Vector3(0.14, 0.22, 6.2), Vector3(sx * (x - 0.08), lattia + 0.14, 0), B.mat(Color(0.55, 0.52, 0.47)))  # lämpöpatteri
	# Päätyseinä: ovi käytävän kohdalla, ovessa ikkuna ja seinällä juliste.
	osa.call(Vector3(1.56, 2.24, 0.06), Vector3(0.67, lattia + 1.12, -3.2), seina)
	osa.call(Vector3(0.66, 2.24, 0.06), Vector3(-1.1, lattia + 1.12, -3.2), seina)
	osa.call(Vector3(0.68, 0.26, 0.06), Vector3(-0.44, lattia + 2.11, -3.2), seina)
	osa.call(Vector3(0.66, 1.98, 0.05), Vector3(-0.44, lattia + 0.99, -3.19), puu)
	osa.call(Vector3(0.4, 0.7, 0.06), Vector3(-0.44, lattia + 1.35, -3.18), B.mat(Color(0.45, 0.55, 0.62)))
	osa.call(Vector3(0.05, 0.16, 0.05), Vector3(-0.2, lattia + 0.95, -3.15), alu)
	osa.call(Vector3(0.62, 0.44, 0.02), Vector3(0.75, lattia + 1.72, -3.16), B.mat(Color(0.2, 0.42, 0.62)))
	osa.call(Vector3(0.62, 0.14, 0.022), Vector3(0.75, lattia + 1.57, -3.159), B.mat(Color(0.16, 0.36, 0.2)))
	osa.call(Vector3(0.12, 0.12, 0.022), Vector3(0.9, lattia + 1.82, -3.158), B.mat(Color(0.98, 0.85, 0.4)))
	# Käytävän toisen puolen yhden hengen penkit.
	for z: float in [-1.75, 2.6]:
		osa.call(Vector3(0.56, 0.16, 0.5), Vector3(-1.1, lattia + 0.4, z), plyysi, 0.05)
		osa.call(Vector3(0.56, 0.3, 0.42), Vector3(-1.1, lattia + 0.16, z), B.mat(Color(0.2, 0.2, 0.22)))
		(osa.call(Vector3(0.56, 0.82, 0.13), Vector3(-1.1, lattia + 0.86, z - 0.29), plyysi, 0.05) as Node3D).rotation_degrees.x = -7.0
		(osa.call(Vector3(0.4, 0.24, 0.15), Vector3(-1.1, lattia + 1.14, z - 0.325), B.mat(Color(0.93, 0.92, 0.88)), 0.02) as Node3D).rotation_degrees.x = -7.0
	# Hattuhylly: metalliputket ja matkalaukku.
	for k in 4:
		B.tube(p, Vector3(x - 0.12 - k * 0.11, 3.22, -3.1), Vector3(x - 0.12 - k * 0.11, 3.22, 3.1), 0.012, Color(0.75, 0.76, 0.78))
	osa.call(Vector3(0.38, 0.24, 0.62), Vector3(x - 0.28, 3.36, -0.95), B.mat(Color(0.4, 0.23, 0.13)), 0.03)
	osa.call(Vector3(0.36, 0.2, 0.5), Vector3(x - 0.28, 3.34, 0.5), B.mat(Color(0.16, 0.3, 0.22)), 0.04)
	# Penkit: kaksi vastakkain pöydän ympärillä ja selkänojat takana olevillekin.
	for s: Array in [[0.95, 1.0], [-0.95, -1.0], [-3.0, 1.0], [3.0, -1.0]]:
		var z: float = s[0]
		var d: float = s[1]  # selkänoja puolella d
		osa.call(Vector3(1.08, 0.16, 0.5), Vector3(0.84, lattia + 0.4, z), plyysi, 0.05)
		osa.call(Vector3(1.08, 0.3, 0.42), Vector3(0.84, lattia + 0.16, z), B.mat(Color(0.2, 0.2, 0.22)))
		var noja: MeshInstance3D = osa.call(Vector3(1.08, 0.82, 0.13), Vector3(0.84, lattia + 0.86, z + d * 0.29), plyysi, 0.05)
		noja.rotation_degrees.x = d * 7.0
		for kx: float in [0.56, 1.12]:  # niskaliina
			var liina: MeshInstance3D = osa.call(Vector3(0.4, 0.24, 0.15), Vector3(kx, lattia + 1.14, z + d * 0.325), B.mat(Color(0.93, 0.92, 0.88)), 0.02)
			liina.rotation_degrees.x = d * 7.0
		osa.call(Vector3(0.05, 0.3, 0.46), Vector3(0.27, lattia + 0.6, z), puu, 0.015)  # käsinoja
	osa.call(Vector3(0.56, 0.035, 0.62), Vector3(x - 0.33, lattia + 0.72, 0), puu, 0.012)  # pöytä
	B.tube(p, Vector3(x - 0.2, lattia + 0.7, 0), Vector3(x - 0.05, lattia + 0.35, 0), 0.018, Color(0.6, 0.61, 0.63))
	var Juomat: GDScript = load("res://scripts/juomat.gd")
	var tl: Node3D = Juomat.tee("tolkki:karjula")
	tl.position = Vector3(x - 0.3, lattia + 0.738, -0.16)
	p.add_child(tl)
	osa.call(Vector3(0.22, 0.008, 0.3), Vector3(x - 0.36, lattia + 0.742, 0.14), B.mat(Color(0.88, 0.87, 0.82)), 0.0, Vector3(0, 14, 0))  # lehti
	var valo := OmniLight3D.new()
	valo.position = Vector3(-0.3, 3.45, 0.4)
	valo.omni_range = 4.5
	valo.light_energy = 0.7
	valo.light_color = Color(1.0, 0.92, 0.78)
	p.add_child(valo)
	# Varjostimet: ulkokuori on kuvan ajan piilossa, joten katto ja päädyt varjostetaan näkymättömillä kappaleilla (aurinko vain ikkunoista).
	for v: Array in [[Vector3(3.2, 0.7, 6.8), Vector3(0, 3.98, 0)], [Vector3(3.2, 2.6, 0.1), Vector3(0, 2.6, 3.35)], [Vector3(3.2, 2.6, 0.1), Vector3(0, 2.6, -3.35)]]:
		(osa.call(v[0], v[1], seina) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var lamppu := Vehicles.part(p, B.boxm(Vector3(0.24, 0.05, 1.3)), Vector3(-0.3, 3.58, 0), B.unshaded(Color(1.0, 0.95, 0.85)))
	lamppu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var me := Looks.make(p, Looks.player())
	Looks.add_cap(me)
	me.play("Sitting_Idle", 0.0)
	Pose.seat(me, Vector3(0, 0, -1), Vector3(1.02, lattia + 0.49, 0.88))
	Pose.feet_to_floor(me, lattia, Vector3(0, 0, -1))
	me.set_override("neck_01", Vector3.UP, 0.35)  # katse konnariin
	var kn := Looks.make(p, KONNARI)
	kn.position = Vector3(-0.28, lattia, -0.75)
	kn.rotation.y = B.yaw_to(Vector3(1.2, 0, 1.5))
	kn.play("Idle_Talking", 0.0)
	Lakit.koppalakki(kn, "konnari")
	return [me, kn]
