extends Node3D
## Vaalan Karhun urheilutalo diskona (erillinen tasku kuten apteekki ja Siitarin baari): hämärä sali, jonka keskellä tytöt
## tanssivat ryhmässä ja jonka ympärillä pojat kiertävät rinkiä kävellen (välillä pysähtyen juttelemaan); seinillä teinejä,
## takaseinällä DJ-pöytä kaiuttimineen, oikeassa takanurkassa kahvio (limsaa ja makkaraa) ja ovella kaksi Karhun valvojaa.
## Valot: pyörivä peilipallo kohdevaloineen ja värivalot, jotka vaihtavat väriä biisin tahdissa. Kävely player_walker.gd:llä
## ylhäältä kuvattuna. Ulko-ovelta exited (main.gd palauttaa Vaalaan), kahviolta ja DJ:ltä acted.
## Paikallinen +X = ulko-ovi, -Z = takaseinä (DJ, kahvio), +Z = kameran puoli (matala etuseinä).

const B := preload("res://scripts/build.gd")
const Juomat := preload("res://scripts/juomat.gd")
const Looks := preload("res://scripts/looks.gd")
const Shoes := preload("res://scripts/shoes.gd")
const Walker := preload("res://scripts/player_walker.gd")

const HALF := Vector2(13.0, 8.5)
const WALL_H := 5.0
const DC := Vector3(-1.5, 0.0, 0.8)     # tanssilattian keskikohta
const RING_R := 5.4                     # poikien rinkin säde
const BOYS := 9
const GIRLS := 9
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
	_build_lights()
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
		_colored[i].light_energy = 4.5 + 3.0 * maxf(sin(_t * 4.1 + i * 1.7), 0.0)  # tahtiin sykkivä (n. 130 bpm / 2)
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
	var look := {"model": "female" if female else "male", "shirt": shirts[_rng.randi() % shirts.size()],
		"pants": (Color(0.16, 0.18, 0.3) if _rng.randf() < 0.6 else Color(0.1, 0.1, 0.12)) if not female else Color(0.12, 0.12, 0.16),
		"hair": hairs[_rng.randi() % hairs.size()] if female else hairs[_rng.randi() % 2],
		"hair_color": Color(_rng.randf_range(0.1, 0.85), _rng.randf_range(0.08, 0.65), 0.1),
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


func _wall(a: Vector2, b: Vector2, h: float, col: Color, collide_h := WALL_H) -> void:
	B.wall(self, a, b, h, col, collide_h)


func _solid(size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	return B.solid(self, size, pos, col)


func _build_room() -> void:
	var navy := Color(0.04, 0.045, 0.09)
	var wood := Color(0.1, 0.065, 0.04)
	B.mesh(self, B.boxm(Vector3(90, 0.2, 90)), Vector3(0, -0.2, 0), Color(0.03, 0.03, 0.04))
	# Lattia: tumma parketti ja salin kenttäviivat himmeinä.
	B.mesh(self, B.boxm(Vector3(HALF.x * 2.0, 0.1, HALF.y * 2.0)), Vector3(0, -0.05, 0), wood)
	for k in 10:
		B.mesh(self, B.boxm(Vector3(HALF.x * 2.0, 0.005, 0.03)), Vector3(0, 0.003, -HALF.y + 0.85 + k * 1.7), Color(0.07, 0.045, 0.03))
	var line := Color(0.4, 0.38, 0.3)
	B.mesh(self, B.boxm(Vector3(HALF.x * 2.0 - 3.0, 0.01, 0.08)), Vector3(0, 0.006, -HALF.y + 1.4), line)
	B.mesh(self, B.boxm(Vector3(HALF.x * 2.0 - 3.0, 0.01, 0.08)), Vector3(0, 0.006, HALF.y - 1.4), line)
	for sx in [-1.0, 1.0]:
		B.mesh(self, B.boxm(Vector3(0.08, 0.01, HALF.y * 2.0 - 2.8)), Vector3(sx * (HALF.x - 1.5), 0.006, 0), line)
	# Seinät: taka ja päädyt täyskorkeat, etuseinä matala (kamera); oviaukko oikeassa päädyssä (z 1,2...3,6).
	_wall(Vector2(-HALF.x, -HALF.y), Vector2(HALF.x, -HALF.y), WALL_H, navy)
	_wall(Vector2(-HALF.x, -HALF.y), Vector2(-HALF.x, HALF.y), WALL_H, navy)
	_wall(Vector2(HALF.x, -HALF.y), Vector2(HALF.x, 1.2), WALL_H, navy)
	_wall(Vector2(HALF.x, 3.6), Vector2(HALF.x, HALF.y), WALL_H, navy)
	_wall(Vector2(-HALF.x, HALF.y), Vector2(HALF.x, HALF.y), 0.6, navy)
	# Rima- ja kiipeilytikkaat takaseinällä, korit sivuseinillä.
	for k in 7:
		var bx: float = -11.0 + k * 3.0 if k < 3 else 1.0 + (k - 3) * 2.4
		B.mesh(self, B.boxm(Vector3(2.4, 3.4, 0.08)), Vector3(bx, 1.9, -HALF.y + 0.12), Color(0.36, 0.25, 0.14))
		for r in 8:
			B.mesh(self, B.boxm(Vector3(2.3, 0.05, 0.1)), Vector3(bx, 0.55 + r * 0.4, -HALF.y + 0.18), Color(0.55, 0.4, 0.22))
	for sx in [-1.0, 1.0]:
		B.mesh(self, B.boxm(Vector3(0.08, 1.0, 1.4)), Vector3(sx * (HALF.x - 0.15), 3.3, -2.0), Color(0.85, 0.85, 0.85))
		B.mesh(self, B.cyl(0.25, 0.25, 0.05, 12), Vector3(sx * (HALF.x - 0.7), 3.0, -2.0), Color(0.9, 0.35, 0.1))
	# Katon varjokansi: sali on pimeä (katto ei näy kamerassa, mutta estää auringon valon).
	var ceil_m := B.mesh(self, B.boxm(Vector3(HALF.x * 2.0 + 2.0, 0.1, HALF.y * 2.0 + 2.0)), Vector3(0, WALL_H + 0.3, 0), Color(0.05, 0.05, 0.06))
	ceil_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	# Ovi: lasiovi ja ULOS-merkki.
	B.mesh(self, B.boxm(Vector3(0.08, 2.3, 2.4)), Vector3(HALF.x - 0.02, 1.15, 2.4), Color(0.4, 0.45, 0.5))
	B.mesh(self, B.boxm(Vector3(0.1, 2.1, 2.2)), Vector3(HALF.x - 0.03, 1.1, 2.4), Color(0.25, 0.55, 0.45)).material_override = B.unshaded(Color(0.4, 0.9, 0.6))
	B.label(self, "ULOS", Vector3(HALF.x - 0.15, 2.6, 2.4), 40, Color(0.3, 1.0, 0.4)).rotation.y = -PI / 2.0
	var banner := B.sign_plate(self, "VAALAN KARHU ry\nNUORISODISKO", Color(0.1, 0.25, 0.5), Color(1, 0.95, 0.4), 0.5, 70, Color.WHITE, "Helvetica Neue")
	banner.position = Vector3(2.0, 4.0, -HALF.y + 0.16)


## DJ-pöytä, kaiutintornit ja levysoittimet takaseinän vasemmassa osassa.
func _build_stage() -> void:
	_solid(Vector3(3.4, 1.0, 1.1), Vector3(-6.2, 0.5, -7.3), Color(0.12, 0.12, 0.14))
	B.mesh(self, B.boxm(Vector3(3.4, 0.06, 1.2)), Vector3(-6.2, 1.03, -7.3), Color(0.2, 0.2, 0.24))
	for dx in [-1.0, 1.0]:
		B.mesh(self, B.cyl(0.4, 0.4, 0.05, 16), Vector3(-6.2 + dx * 0.95, 1.09, -7.3), Color(0.05, 0.05, 0.06))
		B.mesh(self, B.cyl(0.06, 0.06, 0.06, 8), Vector3(-6.2 + dx * 0.95, 1.12, -7.3), Color(0.9, 0.2, 0.2))
	B.mesh(self, B.boxm(Vector3(0.7, 0.12, 0.5)), Vector3(-6.2, 1.12, -7.3), Color(0.1, 0.1, 0.12))  # mikseri
	for k in 4:
		B.mesh(self, B.boxm(Vector3(0.06, 0.14, 0.06)), Vector3(-6.45 + k * 0.17, 1.2, -7.3), Color(0.9, 0.8, 0.2)).material_override = B.unshaded(Color(0.2, 1.0, 0.4))
	for sx in [-9.2, -3.2]:
		_solid(Vector3(1.1, 2.2, 0.9), Vector3(sx, 1.1, -7.5), Color(0.06, 0.06, 0.07))
		B.mesh(self, B.cyl(0.38, 0.38, 0.05, 16), Vector3(sx, 0.7, -7.02), Color(0.15, 0.15, 0.17)).rotation.x = PI / 2.0
		B.mesh(self, B.cyl(0.38, 0.38, 0.05, 16), Vector3(sx, 1.6, -7.02), Color(0.15, 0.15, 0.17)).rotation.x = PI / 2.0
	var dj := _teen(self, false, Vector3(-6.2, 0, -8.05), Vector3(-6.2, 0, -5), "Idle_Talking", DJ_LINES)
	dj.name = "DJ"


## Kahvio oikeassa takanurkassa: tiski, kuuma makkara, limsapullot ja kioskin myyjä.
func _build_kiosk() -> void:
	_solid(Vector3(1.0, 1.1, 5.6), Vector3(HALF.x - 1.2, 0.55, -HALF.y + 3.4), Color(0.85, 0.85, 0.8))
	B.mesh(self, B.boxm(Vector3(1.2, 0.07, 5.8)), Vector3(HALF.x - 1.2, 1.12, -HALF.y + 3.4), Color(0.55, 0.15, 0.12))
	B.mesh(self, B.cyl(0.35, 0.35, 0.3, 14), Vector3(HALF.x - 1.2, 1.3, -HALF.y + 2.2), Color(0.7, 0.7, 0.72))  # makkarakeitin
	# Limsat tiskillä, etiketit saliin päin: isot pullot takana, pikkupullot ja tölkit edessä.
	Juomat.baaririvi(self, Vector3(HALF.x - 1.05, 1.155, -HALF.y + 3.5), Vector3(HALF.x - 1.05, 1.155, -HALF.y + 5.6), -PI / 2.0, 5,
		["muovi:jaffis", "muovi:kolaa"], 0.15, {"seg": 20, "sama": [2, 4]})
	Juomat.baaririvi(self, Vector3(HALF.x - 1.3, 1.155, -HALF.y + 3.55), Vector3(HALF.x - 1.3, 1.155, -HALF.y + 5.5), -PI / 2.0, 8,
		["limu:jaffis", "limu:kolaa", "tolkki:pantteri"], 0.13, {"seg": 20, "sama": [2, 4]})
	B.sign_plate(self, "KAHVIO", Color(0.65, 0.12, 0.1), Color(1, 0.95, 0.85), 0.45, 60, Color.WHITE, "Helvetica Neue").position = Vector3(HALF.x - 1.0, 2.9, -HALF.y + 0.18)
	var price := B.sign_plate(self, "Limsa 2,50 · Makkara 3,00", Color(0.97, 0.97, 0.95), Color(0.1, 0.1, 0.1), 0.2, 30, Color(0.5, 0.5, 0.5), "Helvetica Neue")
	price.position = Vector3(HALF.x - 0.2, 2.1, -HALF.y + 3.4)
	price.rotation.y = -PI / 2.0
	var seller := Looks.make(self, {"model": "female", "shirt": Color(0.9, 0.9, 0.92), "pants": Color(0.2, 0.2, 0.25), "shoes": Color(0.95, 0.95, 0.95),
		"shoe": "lenkkari", "hair": "Hair_Buns", "hair_color": Color(0.45, 0.35, 0.25), "height": 1.64, "belly": 0.3})
	seller.position = Vector3(HALF.x - 0.35, 0, -HALF.y + 3.4)
	seller.rotation.y = B.yaw_to(Vector3(-1, 0, 0))
	seller.play("Idle_Talking", 0.0)
	var bub := B.bubble(seller, Vector3(0, 1.85, 0), Color.WHITE, 0.7)
	_talkers.append([seller, bub, KIOSK_LINES])


## Valot: värivalot katossa, peilipallo ja sen pyörivät kohdevalot.
func _build_lights() -> void:
	for p in [Vector3(-8, 4.2, -3.5), Vector3(5, 4.2, -3.5), Vector3(-8, 4.2, 5), Vector3(5, 4.2, 5), Vector3(-1.5, 4.2, 0.8)]:
		var l := OmniLight3D.new()
		l.position = p
		l.omni_range = 13.0
		l.light_energy = 5.0
		add_child(l)
		_colored.append(l)
	_ball = Node3D.new()
	_ball.position = Vector3(DC.x, 4.3, DC.z)
	add_child(_ball)
	var ball := MeshInstance3D.new()
	ball.mesh = B.sphere(0.5, 12)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.85, 0.87, 0.92)
	m.metallic = 1.0
	m.roughness = 0.15
	m.emission_enabled = true
	m.emission = Color(0.25, 0.25, 0.3)
	ball.material_override = m
	_ball.add_child(ball)
	B.mesh(_ball, B.cyl(0.015, 0.015, 0.8, 6), Vector3(0, 0.9, 0), Color(0.3, 0.3, 0.32))
	for k in 6:
		var sp := SpotLight3D.new()
		sp.spot_angle = 11.0
		sp.spot_range = 14.0
		sp.light_energy = 18.0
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
