extends Node3D
## Vaalan Karhun urheilutalo diskona (erillinen tasku kuten apteekki ja Siitarin baari): hämärä sali, jonka keskellä tytöt
## tanssivat ryhmässä ja jonka ympärillä pojat kiertävät rinkiä kävellen (välillä pysähtyen juttelemaan); seinillä teinejä,
## takaseinällä DJ-pöytä kaiuttimineen, oikeassa takanurkassa kahvio (limsaa ja makkaraa) ja ovella kaksi Karhun valvojaa.
## Sali on sama liikuntasali kuin päivällä: kenttäviivat, korit, puolapuut, tulostaulu, patjapino ja penkit (sisustus arvio).
## Valot: pyörivä peilipallo kohdevaloineen ja värivalot, jotka vaihtavat väriä biisin tahdissa. Kävely player_walker.gd:llä
## ylhäältä kuvattuna. Ulko-ovelta exited (main.gd palauttaa Vaalaan), kahviolta ja DJ:ltä acted.
## Paikallinen +X = ulko-ovi, -Z = takaseinä (DJ, kahvio), +Z = kameran puoli (matala etuseinä).

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Juomat := preload("res://scripts/juomat.gd")
const Looks := preload("res://scripts/looks.gd")
const Shoes := preload("res://scripts/shoes.gd")
const Walker := preload("res://scripts/player_walker.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Ravintola := preload("res://scripts/ravintola.gd")

const HALF := Vector2(13.0, 8.5)
const WALL_H := 5.0
const DC := Vector3(-1.5, 0.0, 0.8)     # tanssilattian keskikohta
const RING_R := 5.4                     # poikien rinkin säde
const BOYS := 9
const GIRLS := 9
const VALO := 2.6                       # värivalon perusteho
const GIRL_LINES := ["Tää on kyllä paras biisi!", "Tuu tanssimaan!", "Älä jää seinustalle, Jonna!", "Kuka toi on, onks toi uus?",
	"Mä en oo ikinä nähny tota liikettä.", "Pojat vaan kiertää eikä kukaan uskalla!"]
const BOY_LINES := ["Mä en tanssi.", "Kierretään vielä yks kierros.", "Kato, Jonna kattoo tänne.", "Onkohan ton limsa jo loppu?",
	"Eiks toi DJ osaa muuta?", "Mun mopo hajos taas."]
const STAFF_LINES := ["Kengät jalassa saa olla, mutta ei mopoja sisälle.", "Disko loppuu yhdeltätoista, kotiin sitten.",
	"Ei juoda täällä mitään vahvempaa kuin limsaa.", "Hyvää tanssi-iltaa, nuoriso!"]
const KIOSK_LINES := ["Limsa kaks viiskyt, makkara kolme.", "Makkaraa vielä, kuumana!", "Käteisellä, kortti ei kulje tällä kioskilla."]
const DJ_LINES := ["Seuraavaksi vähän tahtia!", "Toivebiisit kuuluu tiskille.", "Nyt kaikki ylös!"]

signal exited
signal acted(kind: String)

## Toimintopisteet: id -> [paikka, vihje].
var spots := {
	"ovi": [Vector3(12.2, 0, 2.4), "[E] Ulos pihalle"],
	"kahvio": [Vector3(9.9, 0, -5.8), "[E] Kahvio: limsaa ja makkaraa"],
	"dj": [Vector3(-6.2, 0, -6.4), "[E] DJ: toivebiisi"],
}
var spot := ""
var hint := ""
var active := false
var busy := false
var walker: CharacterBody3D
var built := false
var _enter_frame := -1
var _t := 0.0
var _music: AudioStreamPlayer
var _colored: Array[OmniLight3D] = []
var _ball: Node3D
var _kannut: Array[StandardMaterial3D] = []  # orren valonheittimien linssit (väri kuten _colored)
var _ikkunat: Array[Node3D] = []
var _kello: Node3D
var _girls: Array[Node3D] = []
var _boys: Array[Dictionary] = []      # {n: hahmo, a: kulma, pause: s, walk: s}
var _talkers: Array = []               # [hahmo, kupla, rivit]
var _chat_t := 5.0
var _rng := RandomNumberGenerator.new()


## Rakennetaan vasta ensimmäisellä käynnillä.
func ensure_built() -> void:
	if built:
		return
	built = true
	_rng.seed = 5309
	_build_room()
	_build_stage()
	_build_kiosk()
	S.yhdista(self)
	_build_lights()
	_build_tyontekijat()
	_build_crowd()
	walker = Walker.new()
	walker.position = spots.ovi[0]
	walker.bounds = [Rect2(-HALF, HALF * 2.0)]
	add_child(walker)
	_music = AudioStreamPlayer.new()
	var st: AudioStream = load("res://scripts/headphones.gd").random_90s()
	if st != null:
		_music.stream = st
		_music.bus = "Music"
		_music.volume_db = -4.0
		add_child(_music)
		_music.finished.connect(_music.play)


func enter() -> void:
	ensure_built()
	active = true
	_enter_frame = Engine.get_process_frames()
	walker.position = spots.ovi[0] + Vector3(-1.4, 0, 0)
	walker.rotation.y = B.yaw_to(Vector3(-1, 0, 0))
	walker.activate()
	S.paivita_taivas(_ikkunat, S.kello_min(self))
	S.aseta_kello(_kello, S.kello_min(self))
	if _music.stream != null and not _music.playing:
		_music.play()
	_say(0)


func leave() -> void:
	active = false
	if built:
		walker.controls_enabled = false
		_music.stop()


## Valikosta palatessa sama E-painallus ei saa avata uutta toimintoa.
func block_interact() -> void:
	_enter_frame = Engine.get_process_frames()


func _process(delta: float) -> void:
	if not built:
		return
	_t += delta
	for i in _colored.size():
		_colored[i].light_color = Color.from_hsv(fmod(_t * 0.09 + i * 0.19, 1.0), 0.85, 1.0)
		_colored[i].light_energy = VALO * (0.9 + 0.6 * maxf(sin(_t * 4.1 + i * 1.7), 0.0))  # tahtiin sykkivä (n. 130 bpm / 2)
	for i in _kannut.size():
		_kannut[i].albedo_color = _colored[i].light_color.lightened(0.35)
	_ball.rotation.y += delta * 0.7
	for b: Dictionary in _boys:
		_update_boy(b, delta)
	if not active or busy or not walker.controls_enabled:
		hint = ""
		return
	_chat_t -= delta
	if _chat_t <= 0.0:
		_chat_t = randf_range(5.0, 9.0)
		_say(_rng.randi() % _talkers.size())
	var p := walker.position
	var best := ""
	var bd := 1.5
	for id in spots:
		var d := Vector2(p.x - spots[id][0].x, p.z - spots[id][0].z).length()
		if d < bd:
			bd = d
			best = id
	hint = ""
	spot = best
	if best == "":
		return
	hint = spots[best][1]
	if not Input.is_action_just_pressed("interact") or Engine.get_process_frames() == _enter_frame:
		return
	if best == "ovi":
		exited.emit()
	else:
		acted.emit(best)


## Poikien rinki: kulma etenee tasaisesti vastapäivään, välillä poika pysähtyy juttelemaan ja jatkaa sitten.
func _update_boy(b: Dictionary, delta: float) -> void:
	var n: Node3D = b.n
	if b.pause > 0.0:
		b.pause -= delta
		if b.pause <= 0.0:
			n.play("Walk", 0.3, 1.0)
			b.walk = _rng.randf_range(9.0, 18.0)
		return
	b.a += delta * 0.175  # 5,4 m * 0.175 = 0,95 m/s
	b.walk -= delta
	if b.walk <= 0.0:
		b.pause = _rng.randf_range(2.5, 5.5)
		n.play("Idle_Talking", 0.3)
	var a: float = b.a
	n.position = DC + Vector3(cos(a), 0, sin(a)) * (RING_R + b.off)
	# Kulku vastapäivään (kulma kasvaa): tangentti (-sin a, cos a); kasvokulma pelin yaw-sovinnolla.
	n.rotation.y = B.yaw_to(Vector3(-sin(a), 0, cos(a))) if b.pause <= 0.0 else B.yaw_to(DC - n.position)


func _say(i: int) -> void:
	var t: Array = _talkers[i]
	var lines: Array = t[2]
	t[1].text = lines[_rng.randi() % lines.size()]
	t[1].set_meta("t", 3.6)
	var hud := get_tree().create_timer(3.6)
	hud.timeout.connect(func() -> void:
		if is_instance_valid(t[1]):
			t[1].text = "")


func _teen(parent: Node3D, female: bool, pos: Vector3, face: Vector3, anim: String, lines := []) -> Node3D:
	var shirts := [Color(0.85, 0.2, 0.3), Color(0.2, 0.35, 0.75), Color(0.95, 0.85, 0.3), Color(0.25, 0.55, 0.3), Color(0.95, 0.95, 0.95),
		Color(0.5, 0.2, 0.55), Color(0.12, 0.12, 0.14), Color(0.85, 0.5, 0.2), Color(0.9, 0.45, 0.65), Color(0.3, 0.7, 0.8)]
	var hairs := ["Hair_SimpleParted", "Hair_Buzzed", "Hair_Long", "Hair_Buns"]
	var hiukset := [Color(0.9, 0.8, 0.52), Color(0.78, 0.63, 0.38), Color(0.55, 0.4, 0.24), Color(0.36, 0.24, 0.14), Color(0.2, 0.13, 0.08),
		Color(0.09, 0.07, 0.07), Color(0.62, 0.28, 0.1), Color(0.55, 0.12, 0.16)]  # viimeinen: henna
	var look := {"model": "female" if female else "male", "shirt": shirts[_rng.randi() % shirts.size()],
		"pants": (Color(0.16, 0.18, 0.3) if _rng.randf() < 0.6 else Color(0.1, 0.1, 0.12)) if not female else Color(0.12, 0.12, 0.16),
		"hair": hairs[_rng.randi() % hairs.size()] if female else hairs[_rng.randi() % 2],
		"hair_color": hiukset[_rng.randi() % hiukset.size()],
		"height": _rng.randf_range(1.55, 1.66) if female else _rng.randf_range(1.62, 1.78), "belly": 0.0}
	look["shoe"] = Shoes.random_type(_rng, "nuori", female)
	var c := Looks.make(parent, look)
	c.position = pos
	c.rotation.y = B.yaw_to(face - pos)
	c.play(anim, 0.0, _rng.randf_range(0.85, 1.12) if anim == "Dance" else 1.0)
	if not lines.is_empty():
		var bub := B.bubble(c, Vector3(0, 1.85, 0), Color.WHITE, 0.7)
		_talkers.append([c, bub, lines])
	return c


func _solid(size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	return B.solid(self, size, pos, col)


# --- Sali -----------------------------------------------------------------------------------------------------------

## Liikuntasali: lamelliparketti kenttäviivoineen, kalkkihiekkatiiliseinät ja puupaneeli alaosassa, puolapuut takaseinällä, korit
## päädyissä, ylhäällä ikkunat suojarimojen takana, tulostaulu, voimistelupenkit ja patjapino. Sali on pimennetty diskoa varten.
func _build_room() -> void:
	var seina := K.tapetti(Color(0.1, 0.1, 0.12), Color(0.2, 0.2, 0.23), Color(0.24, 0.24, 0.27), 5, 0.26, 0.15, 1.3, Color(0.2, 0.125, 0.07))
	var ikkunat := [-5.6, 3.6, 6.6]
	var aukot := ikkunat.map(func(z: float) -> Array: return [z + HALF.y - 1.0, z + HALF.y + 1.0, 3.1, 4.4])
	S.huone(self, HALF, WALL_H, K.lattia(1, Color(0.4, 0.225, 0.1), Color(0.31, 0.165, 0.07), 0.16), seina, {
		"oikea": [[HALF.y + 1.2, HALF.y + 3.6, 0.0, 2.3]], "vasen": aukot}, Color(0.12, 0.08, 0.05), S.ETU_H, 0.12)
	for z: float in ikkunat:
		var ik := S.ikkuna(2.0, 1.3, 2, 1, Color(0.5, 0.5, 0.48))
		S.aseta(self, ik, Vector3(-HALF.x, 3.1, z), Vector3(1, 0, 0))
		_ikkunat.append(ik)
		for i in 7:  # pallolta suojaavat rimat
			S.puu(self, Vector3(0.03, 1.42, 0.03), Vector3(-HALF.x + 0.12, 3.76, z - 0.9 + i * 0.3), Color(0.3, 0.2, 0.12))
		for y: float in [3.15, 4.36]:
			S.puu(self, Vector3(0.12, 0.04, 2.1), Vector3(-HALF.x + 0.06, y, z), Color(0.3, 0.2, 0.12))
	_kenttaviivat()
	_puolapuut([-12.3, -11.3, -10.3, -9.3, -8.3, -7.3, -6.3, -5.3, -4.3, 0.9, 1.9, 2.9, 3.9, 4.9, 5.9, 6.9, 7.9])
	_kori(-1.0)
	_kori(1.0)
	_tulostaulu(Vector3(-1.75, 3.95, -HALF.y))
	_patjat(Vector3(-11.8, 0, 7.45))
	_penkki(Vector3(-12.62, 0, 4.1), 3.6)
	_penkki(Vector3(-12.62, 0, -2.4), 3.0)
	# Katon varjokansi: sali on pimeä (katto ei näy kamerassa, mutta estää auringon valon).
	var ceil_m := B.mesh(self, B.boxm(Vector3(HALF.x * 2.0 + 2.0, 0.1, HALF.y * 2.0 + 2.0)), Vector3(0, WALL_H + 0.3, 0), Color(0.05, 0.05, 0.06))
	ceil_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	ceil_m.set_meta("liikkuu", true)  # ei yhteiseen verkkoon: vain varjo
	# Ulko-ovi, naulakot ja ilmoitukset oikealla seinällä.
	var oik := Vector3(-1, 0, 0)
	S.aseta(self, S.pariovi(2.4, 2.3, Color(0.35, 0.2, 0.1), Color(0.5, 0.48, 0.42)), Vector3(HALF.x, 0, 2.4), oik)
	S.aseta(self, S.poistumiskyltti("ULOS"), Vector3(HALF.x, 2.56, 2.4), oik)
	S.aseta(self, S.kuramatto(Vector2(2.2, 1.0)), Vector3(HALF.x - 0.62, 0, 2.4), oik)
	var takit := [Color(0.12, 0.2, 0.45), Color(0.45, 0.1, 0.12), Color(0.1, 0.1, 0.12)]
	for i in 3:
		S.aseta(self, K.naulakko(4, takit[i], Color(0.3, 0.2, 0.12)), Vector3(HALF.x, 1.62, 4.75 + i * 1.15), oik)
	S.aseta(self, S.sammutin(), Vector3(HALF.x, 0.55, 0.85), oik)
	S.aseta(self, S.ilmoitustaulu(Vector2(1.4, 0.9), 91, "VAALAN KARHU"), Vector3(-HALF.x, 1.95, 0.55), Vector3(1, 0, 0))
	S.aseta(self, S.tietojuliste("NUORISODISKO", 3, Color(0.12, 0.08, 0.3), Color(1.0, 0.8, 0.2), Vector2(0.7, 0.98), {"alaotsikko": "pe klo 19–23"}),
		Vector3(-HALF.x, 1.95, -4.4), Vector3(1, 0, 0))
	_kello = S.kello(0.24)
	S.aseta(self, _kello, Vector3(9.4, 3.4, -HALF.y), Vector3(0, 0, 1))
	var banner := B.sign_plate(self, "VAALAN KARHU ry\nNUORISODISKO", Color(0.1, 0.25, 0.5), Color(1, 0.95, 0.4), 0.5, 70, Color.WHITE, "lihava",
			{"laji": Kyltit.KANGAS, "ruuvit": 0.0})
	banner.position = Vector3(2.9, 4.0, -HALF.y + 0.04)
	_viirit()


## Kenttäviivat: koripallo (keltainen), lentopallo (valkoinen) ja sulkapallo (sininen) kaarineen samaan verkkoon.
func _kenttaviivat() -> void:
	var e := S.Era.new()
	var kelta := Color(0.6, 0.48, 0.14)
	var valk := Color(0.55, 0.54, 0.5)
	var sini := Color(0.14, 0.26, 0.5)
	var viiva := func(a: Vector2, b: Vector2, c: Color, y := 0.003, lev := 0.05) -> void:
		var d := b - a
		e.laatikko(Vector3(d.length() + lev, 0.002, lev), Vector3((a.x + b.x) * 0.5, y, (a.y + b.y) * 0.5), c, Vector3(0, -rad_to_deg(d.angle()), 0))
	var suora := func(hx: float, hz: float, c: Color, y: float) -> void:
		for s: float in [-1.0, 1.0]:
			viiva.call(Vector2(-hx, s * hz), Vector2(hx, s * hz), c, y)
			viiva.call(Vector2(s * hx, -hz), Vector2(s * hx, hz), c, y)
	var kaari := func(k: Vector2, r: float, a0: float, a1: float, n: int, c: Color, y: float) -> void:
		for i in n:
			var p := k + Vector2.from_angle(deg_to_rad(lerpf(a0, a1, float(i) / n))) * r
			var q := k + Vector2.from_angle(deg_to_rad(lerpf(a0, a1, float(i + 1) / n))) * r
			viiva.call(p, q, c, y)
	suora.call(HALF.x - 0.9, HALF.y - 1.3, kelta, 0.003)
	viiva.call(Vector2(0, -HALF.y + 1.3), Vector2(0, HALF.y - 1.3), kelta)
	kaari.call(Vector2.ZERO, 1.8, 0.0, 360.0, 36, kelta, 0.003)
	for s: float in [-1.0, 1.0]:
		var paa := s * (HALF.x - 0.9)
		for z: float in [-1.8, 1.8]:
			viiva.call(Vector2(paa, z), Vector2(paa - s * 5.0, z), kelta)
		viiva.call(Vector2(paa - s * 5.0, -1.8), Vector2(paa - s * 5.0, 1.8), kelta)
		kaari.call(Vector2(paa - s * 5.0, 0), 1.8, 90.0 if s > 0.0 else -90.0, 270.0 if s > 0.0 else 90.0, 18, kelta, 0.003)
	suora.call(9.0, 4.5, valk, 0.005)
	for x: float in [-3.0, 3.0]:
		viiva.call(Vector2(x, -4.5), Vector2(x, 4.5), valk, 0.005)
	for s: float in [-1.0, 1.0]:
		for z: float in [-3.05, 3.05]:
			viiva.call(Vector2(s * 7.4 - 2.6, z), Vector2(s * 7.4 + 2.6, z), sini, 0.007, 0.04)
		for x: float in [4.8, 10.0]:
			viiva.call(Vector2(s * x, -3.05), Vector2(s * x, 3.05), sini, 0.007, 0.04)
	e.valmis(self, "Kenttaviivat").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Puolapuut takaseinällä: metrin levyiset lohkot (xs = keskikohdat), pystypuut ja 14 pyöreää puolaa.
func _puolapuut(xs: Array) -> void:
	var e := S.Era.new()
	var c := Color(0.42, 0.28, 0.15)
	var z := -HALF.y
	for x: float in xs:
		for s: float in [-1.0, 1.0]:
			e.laatikko(Vector3(0.035, 2.7, 0.12), Vector3(x + s * 0.48, 1.47, z + 0.09), c.darkened(0.15))
		for i in 14:
			var ulos := 0.05 if i < 13 else 0.11  # ylin puola on muita ulompana
			e.b.add(B.cyl(0.02, 0.02, 0.93, 8), Transform3D(Basis(Vector3.BACK, PI / 2.0) * Basis.from_scale(Vector3(1.0, 1.0, 0.75)), Vector3(x, 0.26 + i * 0.19, z + 0.07 + ulos)),
				c.lightened(0.05 * ((i * 3 + int(x)) % 3)))
	e.valmis(self, "Puolapuut")


## Koripallokori päätyseinän keskellä (s = -1 vasen, 1 oikea): putkiteline, levy kehyksineen, rengas ja verkko.
func _kori(s: float) -> void:
	var x := s * (HALF.x - 1.15)
	var m := K.emali(Color(0.3, 0.32, 0.35))
	for z: float in [-0.5, 0.5]:
		K.putki(self, Vector3(s * HALF.x, 3.75, z), Vector3(x + s * 0.03, 3.6, z * 0.8), 0.025, m)
		K.putki(self, Vector3(s * HALF.x, 2.7, z), Vector3(x + s * 0.03, 3.05, z * 0.8), 0.02, m)
	var e := S.Era.new()
	e.laatikko(Vector3(0.03, 1.05, 1.8), Vector3(x, 3.42, 0), Color(0.62, 0.62, 0.6))
	var et := x - s * 0.0165
	var ora := Color(0.75, 0.28, 0.06)
	for y: float in [2.92, 3.92]:
		e.laatikko(Vector3(0.004, 0.05, 1.8), Vector3(et, y, 0), ora)
	for z: float in [-0.875, 0.875]:
		e.laatikko(Vector3(0.004, 1.05, 0.05), Vector3(et, 3.42, z), ora)
	for y: float in [3.1, 3.55]:
		e.laatikko(Vector3(0.004, 0.05, 0.62), Vector3(et, y, 0), ora)
	for z: float in [-0.285, 0.285]:
		e.laatikko(Vector3(0.004, 0.45, 0.05), Vector3(et, 3.33, z), ora)
	var k := Vector3(x - s * 0.4, 3.05, 0)
	e.laatikko(Vector3(0.17, 0.05, 0.12), Vector3(x - s * 0.09, 3.04, 0), ora)
	for i in 24:
		var a := TAU * i / 24.0
		var p := k + Vector3(cos(a), 0, sin(a)) * 0.23
		e.laatikko(Vector3(0.018, 0.018, 0.064), p, ora, Vector3(0, -rad_to_deg(a), 0))
	# Verkko: ristikkäiset narut renkaasta kapeaan alareunaan.
	for i in 12:
		for d: float in [-1.0, 1.0]:
			var a0 := TAU * i / 12.0
			var a1 := a0 + d * TAU / 12.0
			var a2 := a0 + d * TAU / 6.0
			var p0 := k + Vector3(cos(a0) * 0.225, -0.01, sin(a0) * 0.225)
			var p1 := k + Vector3(cos(a1) * 0.165, -0.2, sin(a1) * 0.165)
			var p2 := k + Vector3(cos(a2) * 0.135, -0.4, sin(a2) * 0.135)
			for v: Array in [[p0, p1], [p1, p2]]:
				var dd: Vector3 = v[1] - v[0]
				e.b.add(B.cyl(0.004, 0.004, dd.length(), 4), Transform3D(Basis(Quaternion(Vector3.UP, dd.normalized())), ((v[0] as Vector3) + v[1]) * 0.5), Color(0.75, 0.75, 0.72))
	e.valmis(self, "Kori")


## Tulostaulu: musta peltikotelo, joukkueet, pisteet ja aika hehkuvin numeroin.
func _tulostaulu(at: Vector3) -> void:
	var n := Node3D.new()
	n.name = "Tulostaulu"
	n.position = at
	add_child(n)
	S.laatikko(n, Vector3(1.9, 0.95, 0.1), Vector3(0, 0, 0.05), K.emali(Color(0.07, 0.08, 0.1)))
	for s: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(1.94, 0.03, 0.12), Vector3(0, s * 0.475, 0.055), K.emali(Color(0.4, 0.4, 0.42)))
		S.laatikko(n, Vector3(0.5, 0.36, 0.004), Vector3(s * 0.6, -0.1, 0.102), B.mat(Color(0.02, 0.02, 0.02)))
	S.laatikko(n, Vector3(0.5, 0.26, 0.004), Vector3(0, 0.2, 0.102), B.mat(Color(0.02, 0.02, 0.02)))
	S.teksti(n, "KARHU", Vector3(-0.6, 0.24, 0.105), 13, Color(0.9, 0.88, 0.75))
	S.teksti(n, "VIERAS", Vector3(0.6, 0.24, 0.105), 13, Color(0.9, 0.88, 0.75))
	S.teksti(n, "ERÄ 4", Vector3(0, -0.12, 0.105), 11, Color(0.9, 0.88, 0.75))
	S.teksti(n, "72", Vector3(-0.6, -0.1, 0.106), 34, Color(1.0, 0.3, 0.12))
	S.teksti(n, "58", Vector3(0.6, -0.1, 0.106), 34, Color(1.0, 0.3, 0.12))
	S.teksti(n, "00:00", Vector3(0, 0.2, 0.106), 20, Color(1.0, 0.75, 0.15))


## Patjapino vaunulla: siniset voimistelupatjat ja päällä paksu alastulopatja.
func _patjat(at: Vector3) -> void:
	var e := S.Era.new()
	e.laatikko(Vector3(1.95, 0.04, 1.2), at + Vector3(0, 0.13, 0), Color(0.35, 0.24, 0.13))
	for sx: float in [-0.85, 0.85]:
		for sz: float in [-0.5, 0.5]:
			e.lierio(0.05, 0.05, 0.04, at + Vector3(sx, 0.05, sz), Color(0.08, 0.08, 0.08), Vector3(90, 0, 0), 14)
	for i in 6:
		var y := 0.18 + i * 0.062
		var o := Vector3(0.02 * ((i * 5) % 3 - 1), y, 0.015 * ((i * 7) % 3 - 1))
		e.laatikko(Vector3(1.9, 0.052, 1.15), at + o, Color(0.1, 0.22, 0.5).lightened(0.05 * (i % 2)), Vector3(0, (i % 3) - 1.0, 0))
	e.laatikko(Vector3(1.8, 0.24, 1.1), at + Vector3(0.03, 0.66, 0), Color(0.5, 0.12, 0.1), Vector3(0, -3, 0))
	for s: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.24, 0.05, 0.012), at + Vector3(s * 0.45, 0.68, 0.558), Color(0.8, 0.78, 0.7), Vector3(0, -3, 0))
	e.valmis(self, "Patjat")
	S.este(self, Vector3(2.0, 0.8, 1.25), at + Vector3(0, 0.4, 0))


## Matala voimistelupenkki seinän vieressä (Z-suuntaan, pituus L).
func _penkki(at: Vector3, L: float) -> void:
	var c := Color(0.42, 0.28, 0.15)
	S.puu(self, Vector3(0.26, 0.035, L), at + Vector3(0, 0.33, 0), c)
	S.puu(self, Vector3(0.04, 0.1, L - 0.3), at + Vector3(0, 0.12, 0), c.darkened(0.15))
	for i in 3:
		var z := (i - 1) * (L * 0.5 - 0.25)
		S.puu(self, Vector3(0.24, 0.05, 0.06), at + Vector3(0, 0.025, z), c.darkened(0.2))
		S.puu(self, Vector3(0.12, 0.27, 0.05), at + Vector3(0, 0.18, z), c.darkened(0.1))
	S.este(self, Vector3(0.28, 0.35, L), at + Vector3(0, 0.175, 0))


## Viirinauha takaseinän yläreunassa ja ilmapallot naruissa kulmissa.
func _viirit() -> void:
	var e := S.Era.new()
	var varit := [Color(0.85, 0.2, 0.25), Color(0.95, 0.8, 0.25), Color(0.2, 0.5, 0.85), Color(0.3, 0.7, 0.35), Color(0.85, 0.45, 0.75)]
	var k := 0
	for v: Array in [[-HALF.x, -7.2], [-7.2, -2.9], [-0.6, 5.6], [5.6, HALF.x]]:
		var n := int((float(v[1]) - float(v[0])) / 0.34)
		for i in n:
			var u := (i + 0.5) / n
			var x := lerpf(v[0], v[1], u)
			var y := 4.78 - 0.34 * 4.0 * u * (1.0 - u)
			e.b.add(B.cyl(0.0, 0.15, 0.24, 3), Transform3D(Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3(0.9, 1.0, 0.02)), Vector3(x, y - 0.13, -HALF.y + 0.03)), varit[k % 5])
			e.laatikko(Vector3((float(v[1]) - float(v[0])) / n + 0.02, 0.008, 0.008), Vector3(x, y, -HALF.y + 0.03), Color(0.7, 0.7, 0.68),
				Vector3(0, 0, rad_to_deg(atan(-0.34 * 4.0 * (1.0 - 2.0 * u) / (float(v[1]) - float(v[0]))))))
			k += 1
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for q: Vector3 in [Vector3(-2.9, 3.2, -8.1), Vector3(8.75, 3.3, -8.1), Vector3(-12.6, 3.3, -8.1)]:
		var solmu := q + Vector3(0, -0.9, -0.3)
		for i in 5:
			var p := q + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.25, 0.3), rng.randf_range(-0.1, 0.18))
			e.pallo(0.15, p, varit[(k + i) % 5], Vector3(1.0, 1.2, 1.0))
			e.lierio(0.0, 0.02, 0.025, p + Vector3(0, -0.185, 0), varit[(k + i) % 5], Vector3.ZERO, 8)
			var d := solmu - (p + Vector3(0, -0.19, 0))
			e.b.add(B.cyl(0.002, 0.002, d.length(), 4), Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), p + Vector3(0, -0.19, 0) + d * 0.5), Color(0.8, 0.8, 0.78))
	var m := B.vcol_srgb_mat().duplicate() as StandardMaterial3D
	m.roughness = 0.45
	e.valmis(self, "Koristeet", m)


# --- DJ ja kahvio ---------------------------------------------------------------------------------------------------

## DJ-pöytä mustan kankaan alla: kaksi levysoitinta (lautanen, levy, äänivarsi, vauhtisäädin), mikseri liukuineen, kuulokkeet ja lamppu,
## vieressä levylaatikot, sivuilla kaiutintornit ja seinällä valokisko.
func _build_stage() -> void:
	var c := Vector3(-6.2, 0, -7.3)
	S.este(self, Vector3(3.4, 1.0, 1.1), c + Vector3(0, 0.5, 0))
	var kangas := K.kangas(Color(0.07, 0.07, 0.09), 5)
	S.laatikko(self, Vector3(3.36, 1.0, 1.06), c + Vector3(0, 0.5, 0), kangas)
	for i in 23:  # pöytäliinan laskokset
		var x := -1.65 + i * 0.15
		S.osa(self, B.cyl(0.028, 0.05, 0.99, 8), c + Vector3(x, 0.495, 0.515), kangas)
	S.laatikko(self, Vector3(3.44, 0.035, 1.14), c + Vector3(0, 1.012, 0), kangas)
	var kyl := B.sign_plate(self, "DISKO KARHU", Color(0.12, 0.05, 0.25), Color(1.0, 0.85, 0.25), 0.34, 60, Color(0.9, 0.3, 0.6), "cooper", {"ruuvit": 0.0, "hehku": 0.8})
	kyl.position = c + Vector3(0, 0.6, 0.6)
	var y := 1.03
	var e := S.Era.new()
	for dx: float in [-1.0, 1.0]:
		var p := c + Vector3(dx * 0.85, y, 0.02)
		e.laatikko(Vector3(0.46, 0.09, 0.36), p + Vector3(0, 0.065, 0), Color(0.3, 0.31, 0.33))
		for q: Vector2 in [Vector2(-0.2, -0.15), Vector2(0.2, -0.15), Vector2(-0.2, 0.15), Vector2(0.2, 0.15)]:
			e.lierio(0.022, 0.026, 0.022, p + Vector3(q.x, 0.011, q.y), Color(0.06, 0.06, 0.06))
		var l := p + Vector3(-0.055, 0.11, 0)
		e.lierio(0.166, 0.166, 0.02, l + Vector3(0, 0.008, 0), Color(0.6, 0.61, 0.63), Vector3.ZERO, 32)
		e.lierio(0.15, 0.15, 0.004, l + Vector3(0, 0.02, 0), Color(0.03, 0.03, 0.035), Vector3.ZERO, 32)
		for r: float in [0.13, 0.105, 0.08]:
			e.lierio(r, r, 0.0006, l + Vector3(0, 0.0223 + (0.13 - r) * 0.01, 0), Color(0.07, 0.07, 0.075) if r != 0.105 else Color(0.03, 0.03, 0.035), Vector3.ZERO, 32)
		e.lierio(0.048, 0.048, 0.001, l + Vector3(0, 0.0235, 0), Color(0.85, 0.25, 0.15) if dx < 0.0 else Color(0.2, 0.5, 0.85), Vector3.ZERO, 24)
		e.lierio(0.003, 0.003, 0.02, l + Vector3(0, 0.03, 0), Color(0.8, 0.8, 0.8), Vector3.ZERO, 8)
		# Äänivarsi: jalka, varsi levyn reunalle ja rasia.
		var j := p + Vector3(0.17, 0.11, -0.11)
		e.lierio(0.026, 0.03, 0.035, j + Vector3(0, 0.0175, 0), Color(0.5, 0.5, 0.52), Vector3.ZERO, 16)
		var karki := l + Vector3(0.09, 0.034, 0.075)
		var d := karki - (j + Vector3(0, 0.045, 0))
		e.b.add(B.cyl(0.004, 0.004, d.length(), 8), Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), j + Vector3(0, 0.045, 0) + d * 0.5), Color(0.75, 0.75, 0.77))
		e.laatikko(Vector3(0.016, 0.014, 0.035), karki, Color(0.06, 0.06, 0.06), Vector3(0, -30, 0))
		e.laatikko(Vector3(0.022, 0.004, 0.13), p + Vector3(0.195, 0.112, 0.08), Color(0.08, 0.08, 0.08))
		e.laatikko(Vector3(0.026, 0.012, 0.014), p + Vector3(0.195, 0.118, 0.07), Color(0.7, 0.7, 0.72))
		e.lierio(0.013, 0.013, 0.012, p + Vector3(-0.2, 0.116, 0.15), Color(0.8, 0.8, 0.8), Vector3.ZERO, 14)
	# Mikseri: kalteva paneeli, viisi kanavaa nuppeineen, liukusäätimet ja valopylväät.
	var mk := c + Vector3(0, y, 0.02)
	e.laatikko(Vector3(0.62, 0.09, 0.42), mk + Vector3(0, 0.045, 0), Color(0.1, 0.1, 0.12))
	for i in 5:
		var x := -0.23 + i * 0.1
		for r in 3:
			e.lierio(0.011, 0.013, 0.016, mk + Vector3(x, 0.098, -0.16 + r * 0.05), [Color(0.8, 0.2, 0.2), Color(0.25, 0.45, 0.8), Color(0.8, 0.8, 0.8)][r], Vector3.ZERO, 12)
		e.laatikko(Vector3(0.008, 0.002, 0.13), mk + Vector3(x, 0.091, 0.08), Color(0.02, 0.02, 0.02))
		e.laatikko(Vector3(0.022, 0.014, 0.012), mk + Vector3(x, 0.098, 0.04 + 0.02 * ((i * 3) % 5)), Color(0.88, 0.88, 0.86))
	e.laatikko(Vector3(0.14, 0.014, 0.014), mk + Vector3(0, 0.098, 0.185), Color(0.88, 0.88, 0.86))
	for i in 12:
		for s in 2:
			S.laatikko(self, Vector3(0.016, 0.003, 0.007), mk + Vector3(0.262 + s * 0.022, 0.092, 0.02 - i * 0.0145), K.hehku(Color(0.2, 1.0, 0.35) if i < 8 else (Color(1.0, 0.8, 0.2) if i < 10 else Color(1.0, 0.2, 0.15)), 1.5))
	# Kuulokkeet, biisilista ja levynkannet pöydällä.
	var ku := c + Vector3(0.42, y, 0.38)
	for s: float in [-1.0, 1.0]:
		e.lierio(0.042, 0.042, 0.03, ku + Vector3(s * 0.075, 0.04, 0), Color(0.08, 0.08, 0.09), Vector3(0, 0, 90), 18)
		e.lierio(0.036, 0.036, 0.012, ku + Vector3(s * 0.055, 0.04, 0), Color(0.3, 0.3, 0.32), Vector3(0, 0, 90), 18)
	for i in 9:
		var a := PI * i / 8.0
		e.laatikko(Vector3(0.012, 0.03, 0.022), ku + Vector3(cos(a) * 0.09, 0.02, -0.02 - sin(a) * 0.1), Color(0.1, 0.1, 0.11), Vector3(0, rad_to_deg(a), 0))
	e.laatikko(Vector3(0.21, 0.002, 0.297), c + Vector3(-0.42, y + 0.001, 0.36), Color(0.94, 0.93, 0.88), Vector3(0, 12, 0))
	for i in 9:
		e.laatikko(Vector3(0.12 + 0.02 * (i % 3), 0.0006, 0.005), c + Vector3(-0.44, y + 0.0025, 0.25 + i * 0.026), Color(0.3, 0.3, 0.4), Vector3(0, 12, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for q: Array in [[-1.45, 0.1], [1.42, -0.1]]:
		for i in 4:
			e.laatikko(Vector3(0.315, 0.004, 0.315), c + Vector3(q[0], y + 0.003 + i * 0.0045, q[1]), Color.from_hsv(rng.randf(), 0.6, 0.6), Vector3(0, rng.randf_range(-20, 20), 0))
	# Levylaatikot lattialla pöydän päässä: puukorit täynnä LP-levyjen kansia.
	for i in 2:
		var p := c + Vector3(-2.05, 0, -0.3 + i * 0.5)
		for s: float in [-1.0, 1.0]:
			e.laatikko(Vector3(0.36, 0.26, 0.015), p + Vector3(0, 0.14, s * 0.2), Color(0.5, 0.36, 0.2))
			e.laatikko(Vector3(0.015, 0.26, 0.4), p + Vector3(s * 0.175, 0.14, 0), Color(0.5, 0.36, 0.2))
		e.laatikko(Vector3(0.35, 0.015, 0.4), p + Vector3(0, 0.0125, 0), Color(0.45, 0.32, 0.18))
		for k in 24:
			e.laatikko(Vector3(0.31, 0.31, 0.006), p + Vector3(0, 0.178, -0.175 + k * 0.0148), Color.from_hsv(rng.randf(), rng.randf_range(0.2, 0.7), rng.randf_range(0.3, 0.8)), Vector3(rng.randf_range(-9, 3), 0, 0))
	S.este(self, Vector3(0.4, 0.4, 0.95), c + Vector3(-2.05, 0.2, -0.05))
	e.valmis(self, "DJPoyta")
	# Kaapelit pöydältä kaiuttimiin ja lattialla.
	for s: float in [-1.0, 1.0]:
		var x0 := c.x + s * 1.6
		K.putkiketju(self, [Vector3(x0, 0.5, c.z - 0.4), Vector3(x0 + s * 0.12, 0.02, c.z - 0.3), Vector3(x0 + s * 0.55, 0.012, c.z + 0.1), Vector3(x0 + s * 0.95, 0.012, c.z - 0.2)], 0.009, Ravintola.musta())
		for t in 2:
			var ka := Ravintola.kaiutin(Vector3(0.95, 1.1, 0.8), false)
			S.aseta(self, ka, Vector3(c.x + s * 3.0, t * 1.1, -7.5), Vector3(-s * 0.18, 0, 1))
		S.este(self, Vector3(1.05, 2.2, 0.9), Vector3(c.x + s * 3.0, 1.1, -7.5))
	S.aseta(self, Ravintola.valokisko(3.2, [Color(1.0, 0.25, 0.3), Color(0.3, 0.5, 1.0), Color(1.0, 0.8, 0.3), Color(0.3, 1.0, 0.5)]), Vector3(c.x, 3.5, -HALF.y), Vector3(0, 0, 1))


## Kahvio oikeassa takanurkassa: tiski, kuuma makkara, limsapullot, kahvitermos, pullat ja kassalipas, takana hinnasto ja limukorit.
func _build_kiosk() -> void:
	var x := HALF.x - 1.2
	var zk := -HALF.y + 3.4
	var h := 1.155
	S.aseta(self, S.tiski(5.6, 1.0, h, Color(0.62, 0.6, 0.52), Color(0.45, 0.12, 0.1), 0), Vector3(x, 0, zk), Vector3(-1, 0, 0))
	# Makkarakeitin: rosterikattila levyllä, kansi raollaan ja makkarat liemessä.
	var k := Vector3(x, h, -HALF.y + 2.2)
	S.laatikko(self, Vector3(0.6, 0.07, 0.6), k + Vector3(0, 0.035, 0), K.emali(Color(0.75, 0.74, 0.7)))
	S.osa(self, B.cyl(0.27, 0.27, 0.26, 28), k + Vector3(0, 0.2, 0), K.rosteri())
	S.osa(self, B.cyl(0.285, 0.285, 0.016, 28), k + Vector3(0, 0.328, 0), K.rosteri(Color(0.8, 0.8, 0.81)))
	var e := S.Era.new()
	e.lierio(0.255, 0.255, 0.004, k + Vector3(0, 0.337, 0), Color(0.42, 0.28, 0.17), Vector3.ZERO, 28)
	for i in 8:
		var p := k + Vector3(-0.15 + (i % 4) * 0.1, 0.345, -0.09 + (i / 4) * 0.17)
		e.b.add(B.capsule(0.022, 0.16), Transform3D(Basis(Vector3.UP, 0.4 * ((i * 5) % 3 - 1)) * Basis(Vector3.RIGHT, PI / 2.0), p), Color(0.62, 0.24, 0.14))
	for s: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.05, 0.02, 0.12), k + Vector3(s * 0.295, 0.26, 0), Color(0.08, 0.08, 0.08))
	e.lierio(0.02, 0.02, 0.02, k + Vector3(-0.302, 0.035, 0.15), Color(0.1, 0.1, 0.1), Vector3(0, 0, 90), 14)
	# Pihdit, sämpylät tarjottimella, sinappi ja ketsuppi, servietit.
	e.laatikko(Vector3(0.42, 0.012, 0.3), Vector3(x - 0.05, h + 0.006, k.z + 0.58), Color(0.6, 0.61, 0.62))
	for i in 9:
		e.pallo(0.055, Vector3(x - 0.17 + (i % 3) * 0.12, h + 0.045 + (0.05 if i == 4 else 0.0), k.z + 0.49 + (i / 3) * 0.09), Color(0.78, 0.55, 0.28), Vector3(1.0, 0.65, 0.8))
	for q: Array in [[0.0, Color(0.9, 0.7, 0.1)], [0.09, Color(0.75, 0.08, 0.06)]]:
		var p := Vector3(x - 0.36, h, k.z + 0.34 + float(q[0]) * 0.0) + Vector3(0, 0, float(q[0]))
		e.lierio(0.03, 0.034, 0.15, p + Vector3(0, 0.075, 0), q[1], Vector3.ZERO, 16)
		e.lierio(0.004, 0.02, 0.05, p + Vector3(0, 0.175, 0), q[1], Vector3.ZERO, 12)
	e.laatikko(Vector3(0.1, 0.09, 0.12), Vector3(x + 0.28, h + 0.045, k.z + 0.42), Color(0.55, 0.56, 0.58))
	e.laatikko(Vector3(0.085, 0.1, 0.105), Vector3(x + 0.28, h + 0.05, k.z + 0.42), Color(0.95, 0.95, 0.93))
	# Kassalipas ja kahvitermos kuppipinoineen tiskin etupäässä.
	var kz := zk + 2.45
	e.laatikko(Vector3(0.22, 0.09, 0.3), Vector3(x + 0.25, h + 0.045, kz), Color(0.12, 0.25, 0.45))
	e.laatikko(Vector3(0.05, 0.012, 0.1), Vector3(x + 0.25, h + 0.096, kz), Color(0.75, 0.75, 0.75))
	e.lierio(0.085, 0.085, 0.3, Vector3(x - 0.05, h + 0.15, kz), Color(0.7, 0.71, 0.72), Vector3.ZERO, 24)
	e.lierio(0.05, 0.086, 0.05, Vector3(x - 0.05, h + 0.325, kz), Color(0.08, 0.08, 0.09), Vector3.ZERO, 24)
	e.laatikko(Vector3(0.09, 0.025, 0.04), Vector3(x - 0.13, h + 0.335, kz), Color(0.08, 0.08, 0.09))
	for i in 9:
		e.lierio(0.036, 0.026, 0.012, Vector3(x - 0.27, h + 0.045 + i * 0.012, kz + 0.02), Color(0.93, 0.92, 0.88), Vector3.ZERO, 18)
	# Limukorit tiskin takana.
	for i in 5:
		var p := Vector3(HALF.x - 0.24, 0.14 + (i % 3) * 0.28, -HALF.y + (0.4 if i < 3 else 0.88))
		var kc := Color(0.7, 0.12, 0.1) if i % 2 == 0 else Color(0.85, 0.6, 0.1)
		e.laatikko(Vector3(0.38, 0.27, 0.44), p, kc)
		e.laatikko(Vector3(0.384, 0.05, 0.2), p + Vector3(0, 0.05, 0), kc.darkened(0.55))
		for b in 12:
			e.lierio(0.014, 0.014, 0.05, p + Vector3(-0.13 + (b % 3) * 0.13, 0.15, -0.15 + (b / 3) * 0.1), Color(0.75, 0.6, 0.2), Vector3.ZERO, 8)
	e.valmis(self, "Kahvio")
	# Limsat tiskillä, etiketit saliin päin: isot pullot takana, pikkupullot ja tölkit edessä.
	Juomat.baaririvi(self, Vector3(HALF.x - 1.05, 1.155, -HALF.y + 3.5), Vector3(HALF.x - 1.05, 1.155, -HALF.y + 5.4), -PI / 2.0, 5,
		["muovi:jaffis", "muovi:kolaa"], 0.15, {"seg": 20, "sama": [2, 4]})
	Juomat.baaririvi(self, Vector3(HALF.x - 1.3, 1.155, -HALF.y + 3.55), Vector3(HALF.x - 1.3, 1.155, -HALF.y + 5.4), -PI / 2.0, 8,
		["limu:jaffis", "limu:kolaa", "tolkki:pantteri"], 0.13, {"seg": 20, "sama": [2, 4]})
	B.sign_plate(self, "KAHVIO", Color(0.65, 0.12, 0.1), Color(1, 0.95, 0.85), 0.45, 60, Color.WHITE, "cooper").position = Vector3(HALF.x - 1.35, 2.9, -HALF.y + 0.04)
	S.aseta(self, Ravintola.liitutaulu("KAHVIO", [["Limsa", "2,50"], ["Makkara", "3,00"], ["Kahvi", "2,00"], ["Pulla", "2,00"]], Vector2(0.95, 0.95)),
		Vector3(HALF.x, 2.05, zk), Vector3(-1, 0, 0))


## DJ (ensimmäinen puhuja: tervehdys sisään tullessa) ja kahvion myyjä tiskin ja seinän välissä.
func _build_tyontekijat() -> void:
	var dj := _teen(self, false, Vector3(-6.2, 0, -8.05), Vector3(-6.2, 0, -5), "Idle_Talking", DJ_LINES)
	dj.name = "DJ"
	var seller := Looks.make(self, {"model": "female", "shirt": Color(0.9, 0.9, 0.92), "pants": Color(0.2, 0.2, 0.25), "shoes": Color(0.95, 0.95, 0.95),
		"shoe": "lenkkari", "hair": "Hair_Buns", "hair_color": Color(0.45, 0.35, 0.25), "height": 1.64, "belly": 0.3})
	seller.position = Vector3(HALF.x - 0.35, 0, -HALF.y + 3.4)
	seller.rotation.y = B.yaw_to(Vector3(-1, 0, 0))
	seller.play("Idle_Talking", 0.0)
	var bub := B.bubble(seller, Vector3(0, 1.85, 0), Color.WHITE, 0.7)
	_talkers.append([seller, bub, KIOSK_LINES])


## Valot: värivalot katossa, orrella valonheittimet samoissa väreissä, peilipallo ja sen pyörivät kohdevalot.
func _build_lights() -> void:
	for p in [Vector3(-8, 4.2, -3.5), Vector3(5, 4.2, -3.5), Vector3(-8, 4.2, 5), Vector3(5, 4.2, 5), Vector3(-1.5, 4.2, 0.8)]:
		var l := OmniLight3D.new()
		l.position = p
		l.omni_range = 13.0
		l.light_energy = VALO
		l.light_specular = 0.25  # lakattu lattia: ei valopilkkua joka lampusta
		add_child(l)
		_colored.append(l)
	# Orsi seinästä seinään: peilipallo ja neljä valonheitintä.
	var orsi_y := 4.86
	K.putki(self, Vector3(-HALF.x, orsi_y, DC.z), Vector3(HALF.x, orsi_y, DC.z), 0.03, K.emali(Color(0.25, 0.25, 0.27)))
	for i in 4:
		var x: float = [-7.6, -4.4, 1.4, 4.6][i]
		var kannu := Node3D.new()
		kannu.position = Vector3(x, orsi_y - 0.24, DC.z)
		kannu.rotation = Vector3(deg_to_rad(22.0 if i % 2 == 0 else -22.0), 0, 0)
		kannu.set_meta("liikkuu", true)
		add_child(kannu)
		S.osa(kannu, B.cyl(0.085, 0.1, 0.3, 18), Vector3.ZERO, Ravintola.musta())
		S.laatikko(kannu, Vector3(0.23, 0.02, 0.02), Vector3(0, 0.03, 0), Ravintola.musta())
		for s: float in [-1.0, 1.0]:
			S.laatikko(kannu, Vector3(0.012, 0.22, 0.03), Vector3(s * 0.115, 0.13, 0), Ravintola.musta())
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_kannut.append(m)
		S.osa(kannu, B.cyl(0.092, 0.092, 0.004, 18), Vector3(0, -0.152, 0), m)
	_ball = Node3D.new()
	_ball.position = Vector3(DC.x, 4.1, DC.z)
	add_child(_ball)
	_ball.add_child(Ravintola.peilipallo(0.42))
	B.mesh(_ball, B.cyl(0.012, 0.012, orsi_y - 4.5, 6), Vector3(0, 0.42 + (orsi_y - 4.5) * 0.5, 0), Color(0.3, 0.3, 0.32))
	S.osa(_ball, B.cyl(0.05, 0.05, 0.08, 14), Vector3(0, 0.44, 0), Ravintola.musta())
	for k in 6:
		var sp := SpotLight3D.new()
		sp.spot_angle = 11.0
		sp.spot_range = 14.0
		sp.light_energy = 12.0
		sp.light_color = Color.from_hsv(k / 6.0, 0.8, 1.0)
		sp.rotation = Vector3(-1.1 - 0.1 * (k % 2), TAU * k / 6.0, 0)
		_ball.add_child(sp)


## Väki: tytöt tanssivat keskellä, pojat kiertävät rinkiä, loput seisoskelevat seinillä; valvojat ovella.
func _build_crowd() -> void:
	# Tytöt: keskellä yksi, sisärenkaassa neljä ja ulkorenkaassa neljä; kasvot vuoroin sisään- ja ulospäin.
	var gi := 0
	for ring in [[0, 0.0, 1], [1, 1.3, 4], [2, 2.5, 4]]:
		var n: int = ring[2]
		for k in n:
			var a: float = TAU * k / n + float(ring[0]) * 0.5
			var pos := DC + Vector3(cos(a), 0, sin(a)) * float(ring[1])
			var face := DC if gi % 2 == 0 else pos + (pos - DC)
			var lines: Array = GIRL_LINES if gi % 4 == 1 else []
			var g := _teen(self, true, pos, face, "Dance", lines)
			_girls.append(g)
			gi += 1
	# Pojat: kiertävät rinkiä (kulma etenee _update_boy:ssa); vaihtelevat vaiheet ja pienet säde-erot.
	for k in BOYS:
		var a := TAU * k / BOYS
		var off := _rng.randf_range(-0.35, 0.35)
		var pos := DC + Vector3(cos(a), 0, sin(a)) * (RING_R + off)
		var lines: Array = BOY_LINES if k % 3 == 0 else []
		var b := _teen(self, false, pos, pos + Vector3(-sin(a), 0, cos(a)), "Walk", lines)
		_boys.append({"n": b, "a": a, "off": off, "pause": 0.0, "walk": _rng.randf_range(4.0, 14.0)})
	# Seinustalla seisovat: takaseinän ja vasemman seinän vieressä sekä kahvion lähellä.
	var wall_spots := [[Vector3(-11.8, 0, -3.0), true, "Idle_Talking"], [Vector3(-11.8, 0, -1.8), true, "Idle_Talking"],
		[Vector3(-11.6, 0, 3.5), false, "Idle"], [Vector3(-11.6, 0, 4.7), false, "Idle_Talking"], [Vector3(3.0, 0, -7.6), true, "Idle"],
		[Vector3(4.2, 0, -7.4), false, "Idle_Talking"], [Vector3(8.0, 0, -3.4), true, "Idle_Talking"], [Vector3(8.0, 0, -2.2), false, "Idle"],
		[Vector3(-1.5, 0, 7.5), true, "Idle"], [Vector3(0.0, 0, 7.4), true, "Idle_Talking"]]
	for w in wall_spots:
		var pos: Vector3 = w[0]
		var face := Vector3(pos.x + (3.0 if pos.x < -11.0 else 0.0), 0, pos.z + (3.0 if pos.z < -7.0 else (-3.0 if pos.z > 7.0 else 0.0)))
		_teen(self, w[1], pos, face if face != pos else DC, w[2])
	# Valvojat (Karhun liivit) ovella.
	for k in 2:
		var s := Looks.make(self, {"model": "female" if k == 0 else "male", "shirt": Color(0.1, 0.25, 0.5), "pants": Color(0.18, 0.18, 0.2), "shoes": Color(0.1, 0.1, 0.12),
			"shoe": "lenkkari", "hair": "Hair_SimpleParted", "hair_color": Color(0.4, 0.38, 0.35), "height": 1.7 + k * 0.08, "belly": 0.35})
		s.position = Vector3(10.6, 0, 0.0 + k * 5.4)
		s.rotation.y = B.yaw_to(Vector3(-1, 0, 0.3))
		s.play("Idle_Talking" if k == 0 else "Idle", 0.0)
		var bub := B.bubble(s, Vector3(0, 1.9, 0), Color.WHITE, 0.7)
		_talkers.append([s, bub, STAFF_LINES])
