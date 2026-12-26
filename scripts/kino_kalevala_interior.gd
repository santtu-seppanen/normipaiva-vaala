extends Node3D
## Kino Kalevala (#59): Kajaanin pääkirjaston monitoimisali Kalevala (valmistui 1986), jossa elokuvakerho pyöritti
## puolikunnallista elokuvatoimintaa 1986–1998 (kajaaninelokuvakerho.com, kerhon historiikki: sali ei ollut paras
## mahdollinen elokuville). Salista ei löytynyt kuvia: monitoimisalin asu on arvio (pinottavat tuolit riveissä, matala
## lava, valkokangas ja punaiset verhot, 16 mm projektori pyörällisellä pöydällä keskikäytävällä, lippupöytä ovella).
## Paikallinen +Z = sisäänkäynti (matala etuseinä kameraa varten), -Z = lava ja kangas. Kävely player_walker.gd:llä.
## main.gd: tila "in_kino"; kassa -> keskustelu "kerholainen", paikka -> istu ja katso, projektori -> filmin liimaus
## (kino_liimaus_game.gd), ovi -> ulos. Esityksen vaiheet show_phase: "" / "esitys" / "katkennut" / "jatkuu".

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Walker := preload("res://scripts/player_walker.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Ravintola := preload("res://scripts/ravintola.gd")
const Osat := preload("res://scripts/elokuvasali.gd")
const Puristin := preload("res://scripts/filmipuristin.gd")

const HALF := Vector2(8.0, 7.0)
const SISA := HALF - Vector2(0.1, 0.1)  # seinien sisäpinta
const WALL_H := 4.5
const SEAT_Y := 0.46
const ROWS := 6
const ROW_Z0 := -3.6
const ROW_STEP := 1.0
const SEAT_STEP := 0.55
const BLOCK_X := 1.2  # lohkon sisäreuna (keskikäytävä |x| < 1,2)
const PER_ROW := 9
const SCREEN_Z := -HALF.y + 0.18
const SCREEN_C := Vector3(0, 2.35, SCREEN_Z)
const LENS := Vector3(0, 1.28, 2.95)
const MY_SEAT := Vector2i(1, 4)  # pelaajan tuoli: oikea lohko (1), rivi 4, sisin paikka
const KERHO_POYTA := Vector3(-5.2, 0, 4.55)
const KERHO_KATKO := Vector3(-0.64, 0, 3.72)
const BREAK_AFTER := 9.0  # esitystä ennen katkeamista (s)
## Keksityt elokuvat (ei oikeita elokuvia tai nimiä), päivän mukaan.
const FILMS := [
	["Hiljainen ranta", "kotimainen draama: majakanvartijan tytär ja kesä, joka ei lopu"],
	["Talvisaaren mies", "jännitys: jäätie, kadonnut postiauto ja liian hiljainen kylä"],
	["Pohjoinen tuuli", "dokumentti: poromiehen vuosi tunturissa, kertojana vanha radioääni"],
]
const AUDIENCE := [
	[0, 1, 3, {"model": "female", "shirt": Color(0.5, 0.2, 0.25), "pants": Color(0.2, 0.2, 0.25), "hair": "Hair_Buns", "iakas": true, "hair_color": Color(0.5, 0.5, 0.48), "height": 1.62}],
	[0, 1, 4, {"shirt": Color(0.3, 0.32, 0.4), "pants": Color(0.25, 0.22, 0.2), "hair": "Hair_SimpleParted", "iakas": true, "hair_color": Color(0.6, 0.6, 0.58), "height": 1.74, "belly": 0.5}],
	[1, 2, 1, {"shirt": Color(0.15, 0.15, 0.15), "pants": Color(0.15, 0.2, 0.35), "hair": "Hair_Long", "hair_color": Color(0.15, 0.12, 0.1), "height": 1.8}],
	[1, 2, 3, {"model": "female", "shirt": Color(0.75, 0.6, 0.3), "pants": Color(0.2, 0.25, 0.4), "hair": "Hair_Long", "hair_color": Color(0.85, 0.72, 0.4), "height": 1.66}],
	[0, 3, 6, {"shirt": Color(0.4, 0.5, 0.35), "pants": Color(0.3, 0.3, 0.32), "hair": "Hair_SimpleParted", "hair_color": Color(0.35, 0.25, 0.15), "height": 1.78}],
	[1, 4, 4, {"model": "female", "shirt": Color(0.3, 0.45, 0.6), "pants": Color(0.18, 0.18, 0.2), "hair": "Hair_Buns", "hair_color": Color(0.3, 0.2, 0.12), "height": 1.64}],
	[0, 5, 1, {"shirt": Color(0.6, 0.15, 0.15), "pants": Color(0.2, 0.22, 0.3), "hair": "Hair_SimpleParted", "hair_color": Color(0.7, 0.55, 0.3), "height": 1.72}],
]

var spots := {
	"ovi": [Vector3(5.5, 0, 6.1), "[E] Ulos Seminaarinkadulle"],
	"kassa": [Vector3(-5.2, 0, 6.2), "[E] Lippupöytä"],
	"paikka": [Vector3(0.55, 0, ROW_Z0 + MY_SEAT.y * ROW_STEP), "[E] Istu katsomaan"],
	"projektori": [Vector3(0.0, 0, 4.25), "[E] Projektori"],
}

signal exited(where: String)
signal acted(kind: String)
signal show_event(kind: String)  # "katko" (filmi katkesi), "loppu" (esitys loppui)

var active := false
var busy := false
var walker: CharacterBody3D
var hint := ""
var built := false
var clubber: Node3D  # kerholainen lippupöydässä, katkon aikana projektorin vieressä
var liimaus := {}  # liimauspöydän osat (filmipuristin.gd poyta), peli kino_liimaus_game.gd
var audience: Array = []
var show_phase := ""
var will_break := true  # main.gd: katkeaako tämä esitys
var me_seated: Node3D
var _show_t := 0.0
var _screen_mat: ShaderMaterial
var _beam: MeshInstance3D
var _reels: Array = []
var _show_cam: Camera3D
var _proj_snd: AudioStreamPlayer
var _bubbles := {}
var _enter_frame := -1
var _spot := ""


func ensure_built() -> void:
	if built:
		return
	built = true
	_build_room()
	_build_stage()
	_build_chairs()
	_build_projector()
	liimaus = Puristin.poyta(self)
	_build_lobby()
	S.yhdista(self)
	_build_people()
	walker = Walker.new()
	walker.position = spots.ovi[0]
	walker.bounds = [Rect2(-HALF, HALF * 2.0)]
	add_child(walker)
	_show_cam = Camera3D.new()
	_show_cam.fov = 55.0
	add_child(_show_cam)
	_show_cam.look_at_from_position(to_global(Vector3(2.2, 2.5, 4.6)), to_global(Vector3(-0.3, 1.7, SCREEN_Z)))
	_proj_snd = AudioStreamPlayer.new()
	_proj_snd.bus = "SFX"
	_proj_snd.stream = Sfx.stream("projektori")
	_proj_snd.volume_db = -10.0
	add_child(_proj_snd)


func enter() -> void:
	ensure_built()
	for who in _bubbles:
		_bubbles[who].text = ""
	active = true
	busy = false
	show_phase = ""
	_set_screen(0.0)
	_enter_frame = Engine.get_process_frames()
	walker.visible = true
	walker.position = (spots.ovi[0] as Vector3) + Vector3(0, 0, -0.9)
	walker.rotation.y = B.yaw_to(Vector3(0, 0, -1))
	walker.activate()


func leave() -> void:
	active = false
	stop_show()
	if walker != null:
		walker.controls_enabled = false


func block_interact() -> void:
	_enter_frame = Engine.get_process_frames()


func say(who: Node3D, text: String, t := 3.6) -> void:
	if not _bubbles.has(who):
		return
	var b: Label3D = _bubbles[who]
	b.text = text
	b.set_meta("t", t)


func film_today(day: int) -> Array:
	return FILMS[posmod(day, FILMS.size())]


## Pelaaja istuu omalle paikalleen (erillinen istuva hahmo, kävelijä piiloon) ja esitys alkaa.
func start_show() -> void:
	busy = true
	walker.controls_enabled = false
	walker.visible = false
	if me_seated == null:
		me_seated = Looks.make(self, Looks.player())
		Looks.add_cap(me_seated)
		_seat(me_seated, _seat_pos(MY_SEAT.x, MY_SEAT.y, 0))
	me_seated.visible = true
	_show_cam.current = true
	show_phase = "esitys"
	_show_t = 0.0
	_set_screen(1.0)
	_beam.visible = true
	_proj_snd.play()
	say(clubber, "Valot pois! Esitys alkaa.", 2.5)


## Filmi katkesi: kangas valkoiseksi, projektori pysähtyy, yleisö buuaa.
func break_film() -> void:
	show_phase = "katkennut"
	_show_t = 0.0
	_set_screen(2.0)
	Puristin.palauta(liimaus)
	Puristin.katko(liimaus, true)
	_proj_snd.stop()
	Sfx.play("rattle_hard", -6.0, 0.8)
	say(clubber, "Filmi katkesi! Osaako joku liimata? Puristin on projektorin vieressä.", 5.0)
	for i in audience.size():
		if i % 2 == 0:
			say(audience[i], ["Buuu!", "Ei taas!", "Valot!", "No voi..."][i % 4], 3.0)
	show_event.emit("katko")


## Pelaaja ylös projektorin taakse liimaamaan (kävelijä näkyviin, oma kamera).
func stand_to_projector() -> void:
	me_seated.visible = false
	walker.visible = true
	_kerholainen_paikalle(true)
	walker.position = spots.projektori[0]
	walker.rotation.y = B.yaw_to(Vector3(0, 0, -1))
	walker.activate()
	walker.controls_enabled = false


## Kerholainen katkenneen filmin ääreen kärryn vasemmalle puolelle tai takaisin lippupöytään.
func _kerholainen_paikalle(projektorilla: bool) -> void:
	clubber.position = KERHO_KATKO if projektorilla else KERHO_POYTA
	var kohti := Vector3(0.25, 0, 3.72) - KERHO_KATKO if projektorilla else Vector3(0, 0, 1)
	clubber.rotation.y = B.yaw_to(kohti.normalized())


## Liimattu filmi jatkuu: takaisin paikalle, yleisö taputtaa.
func resume_show() -> void:
	walker.visible = false
	me_seated.visible = true
	_kerholainen_paikalle(false)
	Puristin.katko(liimaus, false)
	_show_cam.current = true
	show_phase = "jatkuu"
	_show_t = 0.0
	_set_screen(1.0)
	_beam.visible = true
	_proj_snd.play()
	for i in audience.size():
		say(audience[i], ["Bravo!", "*taputtaa*", "Hyvä!", "Kiitos!"][i % 4], 3.0)
	say(clubber, "Kiitos! Ilman sinua tää ilta olis ollu siinä.", 4.0)


func stop_show() -> void:
	if not built:
		return
	show_phase = ""
	_set_screen(0.0)
	_kerholainen_paikalle(false)
	Puristin.katko(liimaus, false)
	_beam.visible = false
	_proj_snd.stop()
	if me_seated != null:
		me_seated.visible = false
	walker.visible = true


## Esitys ohi tai keskeytetty: pelaaja seisomaan käytävälle.
func end_show() -> void:
	stop_show()
	busy = false
	walker.position = spots.paikka[0]
	walker.activate()
	block_interact()


func _set_screen(mode: float) -> void:
	_screen_mat.set_shader_parameter("mode", mode)
	_screen_mat.set_shader_parameter("bt", 0.0)


func _process(delta: float) -> void:
	if not built:
		return
	for who in _bubbles:
		var b: Label3D = _bubbles[who]
		if b.text == "":
			continue
		var left: float = b.get_meta("t") - delta
		b.set_meta("t", left)
		if left <= 0.0:
			b.text = ""
	var t := Time.get_ticks_msec() / 1000.0
	_screen_mat.set_shader_parameter("t", t)
	if show_phase != "":
		_show_t += delta
		_screen_mat.set_shader_parameter("bt", _show_t)
		if show_phase in ["esitys", "jatkuu"]:
			for r: Node3D in _reels:
				r.rotate_object_local(Vector3.UP, delta * (4.0 if r.get_meta("front") else 2.5))
		if show_phase == "esitys" and will_break and _show_t >= BREAK_AFTER:
			break_film()
		elif (show_phase == "esitys" and not will_break and _show_t >= BREAK_AFTER * 2.0) or (show_phase == "jatkuu" and _show_t >= BREAK_AFTER):
			show_event.emit("loppu")
	if not active or busy or not walker.controls_enabled:
		hint = ""
		return
	var p := walker.position
	var best := ""
	var bd := 1.4
	for id in spots:
		var d := Vector2(p.x - spots[id][0].x, p.z - spots[id][0].z).length()
		if d < bd:
			bd = d
			best = id
	_spot = best
	hint = "" if best == "" else spots[best][1]
	if best == "" or not Input.is_action_just_pressed("interact") or Engine.get_process_frames() == _enter_frame:
		return
	if best == "ovi":
		exited.emit("ovi")
	else:
		acted.emit(best)


# --- Rakennus ---------------------------------------------------------------------------------------------------

const VAS := Vector3(1, 0, 0)  # -X-seinällä oleva katsoo +X
const OIK := Vector3(-1, 0, 0)
const ETEEN := Vector3(0, 0, -1)
const SEINA := Color(0.86, 0.84, 0.76)
const RIMA := Color(0.44, 0.27, 0.14)
const SAMETTI := Color(0.45, 0.04, 0.06)
const OVI_X := 5.5
const KAYTAVA_Z := 2.9  # koulun käytävän ovi oikealla seinällä


## Koulun juhlasali: lamelliparketti, sivuseinillä pystyrimat 2,2 m, akustiikkakatto valokiskoineen, seinävalaisimet, käytävän ovi,
## patterit ja ulko-ovi matalassa etuseinässä.
func _build_room() -> void:
	var sm := K.tapetti(SEINA, SEINA, SEINA, 3, 0.3, 0.15)
	var ku := KAYTAVA_Z + SISA.y
	S.huone(self, SISA, WALL_H, K.lattia(1, Color(0.42, 0.26, 0.13), Color(0.6, 0.41, 0.23), 0.36), sm,
		{"etu": [[SISA.x + OVI_X - 1.0, SISA.x + OVI_X + 1.0, 0.0, S.ETU_H]], "oikea": [[ku - 0.5, ku + 0.5, 0.0, 2.1]]}, Color(0.26, 0.16, 0.09))
	# Akustiikkarimat: tumma pohja, rimat ja ylälista (käytävän oven kohta auki).
	var rp := []
	for sx: float in [-1.0, 1.0]:
		var palat := [[-SISA.y, SISA.y]] if sx < 0.0 else [[-SISA.y, KAYTAVA_Z - 0.62], [KAYTAVA_Z + 0.62, SISA.y]]
		for q: Array in palat:
			var l: float = q[1] - q[0]
			S.puu(self, Vector3(0.015, 2.12, l), Vector3(sx * (SISA.x - 0.0075), 1.17, (q[0] + q[1]) / 2.0), RIMA.darkened(0.55))
			S.puu(self, Vector3(0.065, 0.05, l), Vector3(sx * (SISA.x - 0.0325), 2.245, (q[0] + q[1]) / 2.0), RIMA.darkened(0.2))
			for k in int(l / 0.105):
				rp.append(Transform3D(Basis.IDENTITY, Vector3(sx * (SISA.x - 0.0325), 1.17, q[0] + 0.05 + k * 0.105)))
	Osat.monta(self, B.boxm(Vector3(0.035, 2.12, 0.058)), K.puu(RIMA, 1, 0.45), rp, "Rimat")
	# Seinävalaisimet: puinen kilpi ja opaalilasinen kouru ylös ja alas
	for sx: float in [-1.0, 1.0]:
		for lz: float in [-4.0, 0.0, 4.0]:
			S.puu(self, Vector3(0.025, 0.34, 0.2), Vector3(sx * (SISA.x - 0.0125), 2.78, lz), RIMA.darkened(0.1))
			S.osa(self, B.cyl(0.075, 0.06, 0.26, 20), Vector3(sx * (SISA.x - 0.1), 2.78, lz), B.unshaded(Color(1.0, 0.88, 0.65)))
			for y: float in [-0.135, 0.135]:
				S.osa(self, B.cyl(0.08, 0.08, 0.014, 20), Vector3(sx * (SISA.x - 0.1), 2.78 + y, lz), Ravintola.messinki())
	for q: Array in [[Vector2(-SISA.x, -SISA.y), Vector2(SISA.x, -SISA.y)], [Vector2(SISA.x, -SISA.y), Vector2(SISA.x, SISA.y)], [Vector2(-SISA.x, SISA.y), Vector2(-SISA.x, -SISA.y)]]:
		S.lista(self, q[0], q[1], WALL_H - 0.12, 0.12, 0.05, Color(0.7, 0.66, 0.56))
	# Käytävämatto: tummanpunainen, vaaleat reunaraidat ja messinkilistat päissä.
	var mz0 := -HALF.y + 1.75
	var mz1 := 5.0
	S.laatikko(self, Vector3(1.5, 0.012, mz1 - mz0), Vector3(0, 0.006, (mz0 + mz1) / 2.0), K.kangas(Color(0.42, 0.08, 0.09), 5))
	for sx: float in [-1.0, 1.0]:
		S.laatikko(self, Vector3(0.03, 0.0135, mz1 - mz0), Vector3(sx * 0.67, 0.0068, (mz0 + mz1) / 2.0), K.kangas(Color(0.72, 0.55, 0.3), 5))
	for z: float in [mz0, mz1]:
		S.laatikko(self, Vector3(1.52, 0.016, 0.05), Vector3(0, 0.008, z), Ravintola.messinki())
	# Ovet, kyltit ja seinien varusteet
	S.aseta(self, S.etuovi(2.0, RIMA.darkened(0.1), "ULOS"), Vector3(OVI_X, 0, SISA.y), ETEEN)
	S.aseta(self, S.kuramatto(Vector2(1.8, 1.0)), Vector3(OVI_X, 0, SISA.y - 0.62))
	S.aseta(self, S.ovi(1.0, 2.1, 0, Color(0.33, 0.45, 0.47), Color(0.26, 0.16, 0.09), {"lasi": true}), Vector3(SISA.x, 0, KAYTAVA_Z), OIK)
	S.aseta(self, S.poistumiskyltti(), Vector3(SISA.x, 2.42, KAYTAVA_Z), OIK)
	S.aseta(self, S.sammutin(), Vector3(SISA.x - 0.065, 0.55, KAYTAVA_Z + 0.95), OIK)
	S.aseta(self, S.sahko(0), Vector3(SISA.x - 0.065, 1.1, KAYTAVA_Z - 0.8), OIK)
	S.aseta(self, S.kello(0.17, 18.0 * 60.0 + 50.0), Vector3(-SISA.x, 3.45, 2.0), VAS)
	# Katto: akustiikkalevyt ja valokiskot näkyvät vain alhaalta (kävelykamera katsoo katon läpi).
	Osat.alakatto(self, SISA * 2.0, Vector3(0, WALL_H, 0), K.lattia(4, Color(0.34, 0.32, 0.29), Color(0.31, 0.29, 0.27), 0.6))
	for k in 5:
		Osat.alakatto(self, Vector2(SISA.x * 2.0 - 1.0, 0.12), Vector3(0, WALL_H - 0.02, -5.0 + k * 2.5), B.unshaded(Color(0.42, 0.4, 0.36)))
	# Valot: salissa hämärä, lavalla ja lippupöydällä enemmän.
	for lp: Vector3 in [Vector3(-4, 3.6, 3), Vector3(4, 3.6, 3), Vector3(-4, 3.6, -2), Vector3(4, 3.6, -2), Vector3(0, 3.6, 5)]:
		S.valo(self, lp, Color(1.0, 0.9, 0.78), 0.35, 7.5)


## Koulun näyttämö: korotettu lava, valkokangas mustin reunuksin, samettiesirippu ja kappa hapsuineen, takana tumma taustaverho,
## sivulla pystypiano, kaiuttimet ja kukkakori.
func _build_stage() -> void:
	S.este(self, Vector3(12.0, 0.35, 1.6), Vector3(0, 0.175, -HALF.y + 0.8))
	S.pinta(self, Vector3(12.0, 0.04, 1.52), Vector3(0, 0.33, -HALF.y + 0.86), K.lattia(6, Color(0.3, 0.19, 0.11), Color(0.4, 0.27, 0.16), 0.12))
	S.puu(self, Vector3(12.0, 0.31, 0.03), Vector3(0, 0.155, -HALF.y + 1.575), RIMA)
	S.puu(self, Vector3(12.05, 0.045, 0.06), Vector3(0, 0.335, -HALF.y + 1.605), RIMA.darkened(0.35))
	for sx: float in [-1.0, 1.0]:
		S.puu(self, Vector3(0.03, 0.31, 1.5), Vector3(sx * 5.985, 0.155, -HALF.y + 0.85), RIMA.darkened(0.1))
		S.puu(self, Vector3(0.9, 0.17, 0.3), Vector3(sx * 5.1, 0.085, -HALF.y + 1.78), RIMA.lightened(0.05))  # askelma lavalle
	var e := S.Era.new()
	for k in 7:
		e.laatikko(Vector3(0.02, 0.3, 0.012), Vector3(-5.1 + k * 1.7, 0.155, -HALF.y + 1.594), RIMA.darkened(0.3))
	# Kankaan musta reunus ja ripustus
	e.laatikko(Vector3(6.9, 3.2, 0.04), SCREEN_C + Vector3(0, 0, -0.03), Color(0.035, 0.035, 0.035))
	e.lierio(0.045, 0.045, 7.0, SCREEN_C + Vector3(0, 1.62, 0.0), Color(0.55, 0.55, 0.54), Vector3(0, 0, 90), 14)
	e.lierio(0.022, 0.022, 6.95, SCREEN_C + Vector3(0, -1.62, 0.0), Color(0.12, 0.12, 0.12), Vector3(0, 0, 90), 12)
	e.valmis(self, "Näyttämön osat")
	var q := QuadMesh.new()
	q.size = Vector2(6.4, 2.75)
	var kangas := MeshInstance3D.new()
	kangas.name = "Valkokangas"
	kangas.mesh = q
	kangas.position = SCREEN_C
	_screen_mat = ShaderMaterial.new()
	_screen_mat.shader = _screen_shader()
	kangas.material_override = _screen_mat
	add_child(kangas)
	for side: float in [-1.0, 1.0]:
		var v := Osat.verho(1.55, 3.72, SAMETTI, 2.5)
		v.position = Vector3(side * 4.15, 4.12, -HALF.y + 0.42)
		add_child(v)
		S.aseta(self, Ravintola.kaiutin(Vector3(0.42, 0.85, 0.36), false), Vector3(side * 5.35, 0.35, -HALF.y + 1.1), Vector3(-side * 0.3, 0, 1).normalized())
	S.aseta(self, Osat.kappa(10.0, 0.6, 8, SAMETTI.lightened(0.05)), Vector3(0, 4.22, -HALF.y + 0.62))
	S.puu(self, Vector3(10.2, 0.14, 0.1), Vector3(0, 4.27, -HALF.y + 0.58), RIMA.darkened(0.2))
	S.aseta(self, Ravintola.neon("KINO KALEVALA", Color(1.0, 0.82, 0.3), Vector2(2.6, 0.4), Color(1.0, 0.25, 0.2)), Vector3(0, 4.06, -HALF.y + 0.68))
	S.aseta(self, S.lattiakasvi(1, 0.9, 6), Vector3(-6.7, 0, -SISA.y + 0.5))
	S.aseta(self, _piano(), Vector3(6.85, 0, -4.6), OIK)


## Koulun pystypiano (+Z soittajaan päin): kaappi, koskettimet, nuottiteline ja kansi, polkimet ja jakkara.
func _piano() -> Node3D:
	var n := Node3D.new()
	n.name = "Piano"
	var c := Color(0.2, 0.1, 0.055)
	S.puu(n, Vector3(1.46, 1.2, 0.36), Vector3(0, 0.62, -0.16), c, Vector3.ZERO, 0.25)
	S.puu(n, Vector3(1.54, 0.035, 0.42), Vector3(0, 1.235, -0.15), c.lightened(0.05), Vector3.ZERO, 0.25)
	S.puu(n, Vector3(1.46, 0.12, 0.3), Vector3(0, 0.68, 0.16), c, Vector3.ZERO, 0.25)
	for sx: float in [-1.0, 1.0]:
		S.puu(n, Vector3(0.06, 0.62, 0.08), Vector3(sx * 0.69, 0.31, 0.25), c, Vector3.ZERO, 0.25)
		S.puu(n, Vector3(0.07, 0.17, 0.31), Vector3(sx * 0.695, 0.78, 0.165), c.lightened(0.04), Vector3.ZERO, 0.25)
	S.puu(n, Vector3(1.0, 0.24, 0.02), Vector3(0, 0.99, 0.055), c.lightened(0.06), Vector3(-14, 0, 0), 0.25)
	var e := S.Era.new()
	for k in 52:
		e.laatikko(Vector3(0.0235, 0.02, 0.15), Vector3(-0.624 + k * 0.02445, 0.752, 0.22), Color(0.93, 0.91, 0.84))
		if k % 7 not in [2, 6]:
			e.laatikko(Vector3(0.011, 0.02, 0.095), Vector3(-0.612 + k * 0.02445, 0.768, 0.193), Color(0.06, 0.06, 0.07))
	for sx: float in [-0.07, 0.07]:
		e.laatikko(Vector3(0.045, 0.014, 0.13), Vector3(sx, 0.07, 0.08), Color(0.72, 0.56, 0.25))
	e.laatikko(Vector3(0.21, 0.29, 0.006), Vector3(-0.11, 1.03, 0.09), Color(0.95, 0.93, 0.86), Vector3(-14, 0, 0))
	e.laatikko(Vector3(0.21, 0.29, 0.006), Vector3(0.105, 1.03, 0.09), Color(0.95, 0.93, 0.86), Vector3(-14, 0, 0))
	for p in 2:
		for k in 6:
			e.laatikko(Vector3(0.17, 0.012, 0.002), Vector3(-0.11 + p * 0.215, 1.13 - k * 0.04, 0.069 + k * 0.01), Color(0.55, 0.54, 0.52), Vector3(-14, 0, 0))
	e.valmis(n)
	S.aseta(n, K.jakkara(c.lightened(0.05), false), Vector3(0, 0, 0.72))
	S.este(n, Vector3(1.5, 1.25, 0.55), Vector3(0, 0.62, -0.05))
	return n


## Pinottavat tuolit kahdessa lohkossa: putkijalat, punainen kangasistuin ja -selkä. Selkä +Z:n puolella (kasvot
## kohti kangasta -Z). Törmäys rivilohkoittain. Ylimääräiset tuolit pinossa takaseinän nurkassa.
func _build_chairs() -> void:
	var paikat := []
	for blk in 2:
		for row in ROWS:
			for j in PER_ROW:
				paikat.append(_seat_pos(blk, row, j))
			var x0 := _seat_pos(blk, row, 0).x
			var x1 := _seat_pos(blk, row, PER_ROW - 1).x
			var body := StaticBody3D.new()
			body.position = Vector3((x0 + x1) / 2.0, 0.45, ROW_Z0 + row * ROW_STEP + 0.02)
			body.add_child(B.box_shape(Vector3(absf(x1 - x0) + 0.5, 0.9, 0.5)))
			add_child(body)
	Osat.putkituolit(self, paikat, Vector3(0, 0, -1), SEAT_Y)
	var pino := []
	for k in 6:
		pino.append(Vector3(7.3, SEAT_Y + k * 0.075, 4.75 + k * 0.012))
	Osat.putkituolit(self, pino, Vector3(-1, 0, 0), SEAT_Y)
	S.este(self, Vector3(0.6, 1.4, 0.55), Vector3(7.3, 0.7, 4.75))


func _seat_pos(blk: int, row: int, j: int) -> Vector3:
	var s := -1.0 if blk == 0 else 1.0
	return Vector3(s * (BLOCK_X + j * SEAT_STEP), SEAT_Y, ROW_Z0 + row * ROW_STEP)


## Istuttaa hahmon tuoliin p (istuimen yläpinta), kasvot kankaalle (-Z), jalat lattialle.
func _seat(c: Node3D, p: Vector3) -> void:
	c.play("Sitting_Idle", 0.0)
	c.anim.advance(randf_range(0.0, 2.0))
	Pose.seat(c, Vector3(0, 0, -1), p)
	Pose.feet_to_floor(c, 0.0, Vector3(0, 0, -1))


## 16 mm projektori pyörällisellä AV-kärryllä keskikäytävällä: valettu runko, linssi kohti kangasta, filmirata hammasrattaineen,
## lamppukotelo ritilöineen, kaksi kelaa varsissa (etu- ja takakela pyörivät esityksen aikana), valokeila linssistä kankaalle.
## Kärryn alahyllyllä filmipurkit, varakela ja jatkojohto, kannella oikealla liimauspuristin (filmipuristin.gd poyta).
func _build_projector() -> void:
	var tc := Vector3(0.15, 0, 3.4)  # kärry; projektori sen vasemmassa laidassa (x = 0), oikealla tilaa liimauspuristimelle
	S.este(self, Vector3(0.8, 0.85, 0.6), tc + Vector3(0, 0.425, 0))
	var e := S.Era.new()
	var putki := Color(0.6, 0.61, 0.62)
	for lx: float in [-0.36, 0.36]:
		for lz: float in [-0.26, 0.26]:
			e.lierio(0.014, 0.014, 0.78, tc + Vector3(lx, 0.47, lz), putki, Vector3.ZERO, 10)
			e.lierio(0.038, 0.038, 0.024, tc + Vector3(lx, 0.038, lz), Color(0.08, 0.08, 0.08), Vector3(0, 0, 90), 16)
			e.lierio(0.016, 0.016, 0.03, tc + Vector3(lx, 0.038, lz), putki, Vector3(0, 0, 90), 10)
			e.laatikko(Vector3(0.034, 0.05, 0.02), tc + Vector3(lx, 0.075, lz), putki.darkened(0.2))
	for y: float in [0.22, 0.846]:
		S.puu(self, Vector3(0.8, 0.022, 0.6), tc + Vector3(0, y, 0), Color(0.62, 0.45, 0.27))
		for lz: float in [-0.305, 0.305]:
			e.laatikko(Vector3(0.82, 0.045, 0.012), tc + Vector3(0, y + 0.006, lz), putki)
		for lx: float in [-0.405, 0.405]:
			e.laatikko(Vector3(0.012, 0.045, 0.62), tc + Vector3(lx, y + 0.006, 0), putki)
	for lz: float in [-0.2, 0.2]:  # työntökahva
		e.lierio(0.012, 0.012, 0.09, tc + Vector3(0.455, 0.82, lz), putki, Vector3(0, 0, 90), 10)
	e.lierio(0.014, 0.014, 0.42, tc + Vector3(0.5, 0.82, 0), Color(0.12, 0.12, 0.12), Vector3(90, 0, 0), 10)
	S.aseta(self, Osat.filmipurkit(4, 0.17, 5), tc + Vector3(-0.18, 0.231, 0.0), Vector3(0, 0, 1))
	var vara := Osat.kela(0.17, 0.0)
	S.aseta(self, vara, tc + Vector3(0.2, 0.25, 0.02))
	for k in 5:  # jatkojohtovyyhti hyllyllä
		S.osa(self, Osat.rengas(0.075 + k * 0.004, 0.088 + k * 0.004, 0.011), tc + Vector3(0.21, 0.275 + k * 0.011, 0.0), B.mat(Color(0.82, 0.4, 0.1)))
	# Runko: jalusta, valettu kotelo, etuosa linsseineen ja lamppukotelo takana.
	var body := Vector3(0, 1.08, tc.z)
	var r := Color(0.3, 0.34, 0.35)
	var dark := Color(0.09, 0.09, 0.1)
	var y0 := 0.86
	e.laatikko(Vector3(0.3, 0.05, 0.54), Vector3(0, y0 + 0.045, body.z), dark)
	for fx: float in [-0.12, 0.12]:
		for fz: float in [-0.22, 0.22]:
			e.lierio(0.018, 0.022, 0.022, Vector3(fx, y0 + 0.011, body.z + fz), Color(0.05, 0.05, 0.05), Vector3.ZERO, 12)
	e.laatikko(Vector3(0.16, 0.36, 0.46), Vector3(-0.055, y0 + 0.25, body.z), r)  # käyttökoneisto
	e.laatikko(Vector3(0.166, 0.02, 0.47), Vector3(-0.055, y0 + 0.435, body.z), r.lightened(0.12))
	e.laatikko(Vector3(0.13, 0.27, 0.2), Vector3(0.085, y0 + 0.215, body.z + 0.12), r.darkened(0.12))  # lamppukotelo
	for k in 6:
		e.laatikko(Vector3(0.004, 0.014, 0.15), Vector3(0.151, y0 + 0.13 + k * 0.032, body.z + 0.12), dark)
	e.laatikko(Vector3(0.012, 0.3, 0.42), Vector3(0.03, y0 + 0.25, body.z - 0.02), Color(0.62, 0.63, 0.61))  # filmiradan levy
	e.laatikko(Vector3(0.05, 0.11, 0.028), Vector3(0.062, y0 + 0.34, body.z - 0.17), Color(0.74, 0.74, 0.72))  # filmiportti
	# Objektiivi (LENS = keilan alku)
	var ly := LENS.y - 0.08
	e.lierio(0.05, 0.05, 0.16, Vector3(0.0, ly, LENS.z + 0.06), dark, Vector3(90, 0, 0), 24)
	e.lierio(0.058, 0.058, 0.035, Vector3(0.0, ly, LENS.z + 0.03), Color(0.2, 0.2, 0.21), Vector3(90, 0, 0), 24)
	e.lierio(0.062, 0.062, 0.02, Vector3(0.0, ly, LENS.z + 0.1), Color(0.68, 0.66, 0.6), Vector3(90, 0, 0), 24)
	e.laatikko(Vector3(0.12, 0.12, 0.05), Vector3(0.0, ly, LENS.z + 0.155), r)
	var glass := S.osa(self, B.cyl(0.042, 0.042, 0.01, 20), Vector3(0.0, ly, LENS.z - 0.022), B.unshaded(Color(0.95, 0.95, 0.85)), Vector3(90, 0, 0))
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Säätimet
	for k in 3:
		e.lierio(0.019, 0.022, 0.02, Vector3(0.036 + 0.12, y0 + 0.06, body.z - 0.2 + k * 0.07), Color(0.75, 0.74, 0.7), Vector3(0, 0, 90), 16)
	e.laatikko(Vector3(0.004, 0.05, 0.12), Vector3(-0.137, y0 + 0.32, body.z + 0.08), Color(0.75, 0.6, 0.28))
	# Varret ja kelat: etukela (filmi purkautuu) ja takakela (filmi kertyy); akseli x-suunnassa.
	var kelat := []
	for k in 2:
		var arm_z := body.z + (-0.22 if k == 0 else 0.22)
		var kp := Vector3(0.055, body.y + 0.6, arm_z + (-0.08 if k == 0 else 0.08))
		Osat.sauva(e, Vector3(-0.012, y0 + 0.4, body.z + (-0.12 if k == 0 else 0.12)), kp + Vector3(-0.045, 0, 0), 0.018, 0.045, r.lightened(0.05))
		e.lierio(0.03, 0.03, 0.03, kp + Vector3(-0.04, 0, 0), Color(0.7, 0.7, 0.68), Vector3(0, 0, 90), 16)
		var reel := Osat.kela(0.24, 0.78 if k == 0 else 0.4)
		reel.position = kp
		reel.rotation_degrees.z = 90.0  # kelan akseli x-suunnassa
		reel.set_meta("front", k == 0)
		reel.set_meta("liikkuu", true)
		add_child(reel)
		_reels.append(reel)
		kelat.append(kp)
	# Filmirata: etukelalta ylähammasrattaan, portin ja alarattaan kautta takakelalle.
	var px := 0.06
	var rattaat := [Vector3(px, y0 + 0.42, body.z - 0.1), Vector3(px, y0 + 0.2, body.z - 0.09), Vector3(px, y0 + 0.17, body.z + 0.02), Vector3(px, y0 + 0.4, body.z + 0.16)]
	for q: Vector3 in rattaat:
		e.lierio(0.024, 0.024, 0.03, q, Color(0.76, 0.76, 0.74), Vector3(0, 0, 90), 16)
		e.lierio(0.03, 0.03, 0.004, q + Vector3(0.014, 0, 0), Color(0.6, 0.6, 0.58), Vector3(0, 0, 90), 16)
	var ek: Vector3 = kelat[0]
	var tk: Vector3 = kelat[1]
	Osat.nauha(e, [Vector3(px, ek.y - 0.13, ek.z + 0.15), Vector3(px, y0 + 0.44, body.z - 0.122), Vector3(px, y0 + 0.415, body.z - 0.155), Vector3(px, y0 + 0.39, body.z - 0.168),
		Vector3(px, y0 + 0.29, body.z - 0.168), Vector3(px, y0 + 0.23, body.z - 0.14), Vector3(px, y0 + 0.18, body.z - 0.1), Vector3(px, y0 + 0.146, body.z + 0.02),
		Vector3(px, y0 + 0.19, body.z + 0.044), Vector3(px, y0 + 0.4, body.z + 0.184), Vector3(px, tk.y - 0.11, tk.z + 0.08)], 0.017)
	e.valmis(self, "Projektori")
	# Virtajohto projektorin takaa kärryn reunan yli (liimauspuristin on oikealla) ja lattiaa pitkin oikealle seinälle, teipattu lattiaan
	var kaapeli := [Vector3(-0.09, 0.905, 3.67), Vector3(-0.09, 0.90, 3.735), Vector3(-0.09, 0.80, 3.75), Vector3(-0.08, 0.2, 3.76), Vector3(0.02, 0.012, 3.86), Vector3(1.0, 0.012, 3.96), Vector3(2.4, 0.012, 3.9), Vector3(7.6, 0.012, 3.95), Vector3(7.8, 0.05, 3.95), Vector3(7.82, 0.3, 3.95)]
	K.putkiketju(self, kaapeli, 0.007, B.mat(Color(0.1, 0.1, 0.1)))
	for x: float in [1.5, 3.0, 4.6, 6.2]:
		S.laatikko(self, Vector3(0.05, 0.002, 0.16), Vector3(x, 0.02, 3.92), B.mat(Color(0.75, 0.72, 0.6)))
	S.aseta(self, S.sahko(1), Vector3(SISA.x - 0.065, 0.32, 3.95), OIK)
	_beam = Osat.keila(self, LENS, SCREEN_C, 1.4, 0.07)


## Lippupöytä ovella: taittopöytä liinoineen, rahalipas, lippurulla, ohjelmalehtiset ja termoskannu mukeineen, seinällä ohjelmavitriini,
## julisteet ja ilmoitustaulu, naulakko päällysvaatteille.
func _build_lobby() -> void:
	var tc := Vector3(-5.2, 0, 5.3)
	S.este(self, Vector3(1.6, 0.75, 0.7), tc + Vector3(0, 0.375, 0))
	S.puu(self, Vector3(1.6, 0.028, 0.7), tc + Vector3(0, 0.75, 0), Color(0.58, 0.42, 0.25))
	var e := S.Era.new()
	for sx: float in [-1.0, 1.0]:  # taittojalat
		for sz: float in [-0.28, 0.28]:
			Osat.putki(e, tc + Vector3(sx * 0.7, 0.012, sz), tc + Vector3(sx * 0.66, 0.735, sz), 0.0125, Color(0.35, 0.36, 0.37), 10)
		Osat.putki(e, tc + Vector3(sx * 0.69, 0.2, -0.28), tc + Vector3(sx * 0.69, 0.2, 0.28), 0.01, Color(0.35, 0.36, 0.37), 10)
	# Liina: pinta ja etuhelma laskoksin (katsojan puolella +Z)
	S.laatikko(self, Vector3(1.64, 0.004, 0.74), tc + Vector3(0, 0.767, 0), K.kangas(Color(0.2, 0.32, 0.27), 5))
	for q: Array in [[Vector3(0, 0.768, 0.368), Vector3(0, 0, 1), 1.64], [Vector3(-0.818, 0.768, 0), Vector3(-1, 0, 0), 0.74], [Vector3(0.818, 0.768, 0), Vector3(1, 0, 0), 0.74]]:
		var h := Osat.verho(q[2], 0.42, Color(0.2, 0.32, 0.27), 1.0)
		h.scale.z = 0.5
		S.aseta(self, h, tc + q[0], q[1])
	var y := 0.77
	# Rahalipas auki: lokerot, kolikot ja setelit
	var rl := tc + Vector3(-0.42, y, 0.05)
	e.laatikko(Vector3(0.32, 0.012, 0.23), rl + Vector3(0, 0.006, 0), Color(0.16, 0.26, 0.42))
	for q: Array in [[Vector3(0.32, 0.075, 0.008), Vector3(0, 0.04, 0.112)], [Vector3(0.32, 0.075, 0.008), Vector3(0, 0.04, -0.112)], [Vector3(0.008, 0.075, 0.23), Vector3(-0.157, 0.04, 0)], [Vector3(0.008, 0.075, 0.23), Vector3(0.157, 0.04, 0)]]:
		e.laatikko(q[0], rl + q[1], Color(0.16, 0.26, 0.42))
	e.laatikko(Vector3(0.32, 0.2, 0.012), rl + Vector3(0, 0.155, 0.145), Color(0.18, 0.29, 0.46), Vector3(18, 0, 0))
	for k in 3:
		e.laatikko(Vector3(0.006, 0.05, 0.1), rl + Vector3(-0.075 + k * 0.075, 0.035, -0.055), Color(0.7, 0.7, 0.68))
	for k in 14:
		e.lierio(0.0125, 0.0125, 0.003, rl + Vector3(-0.115 + (k % 4) * 0.076, 0.016 + (k / 4) * 0.0035, -0.055 + (k % 3) * 0.018), Color(0.78, 0.76, 0.7) if k % 2 else Color(0.76, 0.6, 0.3), Vector3.ZERO, 12)
	for k in 4:
		e.laatikko(Vector3(0.14, 0.0015, 0.07), rl + Vector3(-0.07 + (k % 2) * 0.15, 0.016 + k * 0.002, 0.055), [Color(0.5, 0.62, 0.66), Color(0.72, 0.56, 0.44), Color(0.5, 0.62, 0.66), Color(0.55, 0.66, 0.5)][k], Vector3(0, k * 3.0 - 4.0, 0))
	# Lippurulla telineessä, leimasin ja kynä
	var lr := tc + Vector3(0.08, y + 0.085, 0.05)
	e.lierio(0.07, 0.07, 0.042, lr, Color(0.9, 0.74, 0.32), Vector3(0, 0, 90), 24)
	e.lierio(0.02, 0.02, 0.046, lr, Color(0.85, 0.8, 0.68), Vector3(0, 0, 90), 12)
	e.laatikko(Vector3(0.04, 0.0025, 0.2), lr + Vector3(0, -0.068, 0.1), Color(0.9, 0.74, 0.32))
	for s: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.006, 0.1, 0.035), lr + Vector3(s * 0.028, -0.035, 0), Color(0.25, 0.26, 0.27))
	e.laatikko(Vector3(0.08, 0.01, 0.14), lr + Vector3(0, -0.08, 0), Color(0.25, 0.26, 0.27))
	for k in 8:  # ohjelmalehtiset viuhkana
		e.laatikko(Vector3(0.105, 0.0018, 0.15), tc + Vector3(0.34, y + 0.002 + k * 0.002, 0.12), Color(0.95, 0.9, 0.66) if k % 2 else Color(0.93, 0.87, 0.6), Vector3(0, k * 6.0 - 20.0, 0))
	# Termoskannu ja pahvimukit
	var tk := tc + Vector3(0.6, y, -0.1)
	e.lierio(0.062, 0.07, 0.24, tk + Vector3(0, 0.12, 0), Color(0.62, 0.16, 0.12), Vector3.ZERO, 24)
	e.lierio(0.045, 0.06, 0.05, tk + Vector3(0, 0.265, 0), Color(0.12, 0.12, 0.12), Vector3.ZERO, 24)
	e.lierio(0.03, 0.03, 0.02, tk + Vector3(0, 0.3, 0), Color(0.12, 0.12, 0.12), Vector3.ZERO, 16)
	e.laatikko(Vector3(0.018, 0.15, 0.024), tk + Vector3(-0.1, 0.16, 0), Color(0.12, 0.12, 0.12))
	for yy: float in [0.09, 0.23]:
		e.laatikko(Vector3(0.045, 0.018, 0.024), tk + Vector3(-0.075, yy, 0), Color(0.12, 0.12, 0.12))
	for k in 6:
		e.lierio(0.036, 0.027, 0.075, tk + Vector3(0.12, 0.0375 + k * 0.012, 0.06), Color(0.95, 0.94, 0.9), Vector3.ZERO, 18)
	e.valmis(self, "Lippupöydän tavarat")
	var lk := B.sign_plate(self, "LIPUT 4 mk", Color(0.97, 0.96, 0.9), Color(0.15, 0.15, 0.15), 0.14,
			24, Color(0.15, 0.15, 0.15), "tussi", {"laji": Kyltit.PAPERI, "ruuvit": 0.0})
	lk.position = tc + Vector3(0, 0.56, 0.405)
	# Seinä oven vieressä: rimojen päällä taustalevy, vitriini, julisteet ja ilmoitustaulu.
	var wx := -SISA.x + 0.066
	S.aseta(self, Osat.juliste("HILJAINEN\nRANTA", 6, Vector2(0.62, 0.9), "TÄNÄÄN KLO 19", Ravintola.messinki()), Vector3(wx, 1.45, 5.95), VAS)
	S.aseta(self, Osat.juliste("TALVISAAREN\nMIES", 7, Vector2(0.62, 0.9), "TULOSSA", Ravintola.messinki()), Vector3(wx, 1.45, 5.0), VAS)
	S.aseta(self, Osat.juliste("POHJOINEN\nTUULI", 8, Vector2(0.62, 0.9), "TULOSSA", Ravintola.messinki()), Vector3(wx, 1.45, 4.05), VAS)
	S.aseta(self, S.ilmoitustaulu(Vector2(1.2, 0.85), 4, "ELOKUVAKERHO KINO KALEVALA"), Vector3(wx, 1.5, 2.6), VAS)
	for q: Array in [[1.0, Color(0.25, 0.3, 0.4)], [0.2, Color(0.4, 0.28, 0.17)]]:
		S.aseta(self, K.naulakko(4, q[1], RIMA.lightened(0.15)), Vector3(wx, 1.7, q[0]), VAS)
	S.aseta(self, S.roskakori(1), Vector3(-7.5, 0, 6.5))
	S.aseta(self, S.lattiakasvi(0, 1.3, 9), Vector3(3.9, 0, 6.35))


func _build_people() -> void:
	clubber = Looks.make(self, {"shirt": Color(0.12, 0.12, 0.14), "pants": Color(0.2, 0.25, 0.4), "shoes": Color(0.15, 0.12, 0.1),
		"hair": "Hair_Long", "hair_color": Color(0.3, 0.22, 0.14), "height": 1.78})
	_kerholainen_paikalle(false)
	clubber.play("Idle", 0.0)
	_bubbles[clubber] = B.bubble(clubber, Vector3(0, 1.95, 0), Color.WHITE, 0.7)
	for a: Array in AUDIENCE:
		var look: Dictionary = (a[3] as Dictionary).duplicate()
		look.merge({"shoes": Color(0.15, 0.13, 0.12)})
		var c := Looks.make(self, look)
		_seat(c, _seat_pos(a[0], a[1], a[2]))
		_bubbles[c] = B.bubble(c, Vector3(0, 1.45, 0), Color.WHITE, 0.6)
		audience.append(c)


## Kankaan varjostin: mode 0 = valot (himmeä kangas), 1 = elokuva (keksitty seepiamaisema: taivas, aurinko,
## metsäiset kukkulat, järvi; filmin rae, välke, naarmut ja vinjetti), 2 = katkennut (valkoinen välkkyvä valo ja
## palava reikä keskellä). t = aika, bt = aika vaiheen alusta.
func _screen_shader() -> Shader:
	var s := Shader.new()
	s.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float mode = 0.0;
uniform float t = 0.0;
uniform float bt = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 uv = UV;
	vec3 col = vec3(0.2, 0.2, 0.21);
	float fr = floor(t * 24.0);
	if (mode > 0.5 && mode < 1.5) {
		float pan = bt * 0.015;
		col = mix(vec3(0.98, 0.78, 0.5), vec3(0.4, 0.58, 0.85), clamp(1.0 - uv.y * 1.7, 0.0, 1.0));
		float sd = length((uv - vec2(0.7, 0.3)) * vec2(2.3, 1.0));
		col += vec3(1.0, 0.85, 0.5) * smoothstep(0.09, 0.05, sd) + vec3(0.3, 0.2, 0.05) * smoothstep(0.3, 0.05, sd);
		float h1 = 0.5 + 0.06 * sin((uv.x + pan) * 9.0) + 0.025 * sin((uv.x + pan) * 31.0);
		if (uv.y > h1) col = vec3(0.16, 0.28, 0.2);
		float h2 = 0.6 + 0.012 * sin(uv.x * 4.0 + 1.0);
		if (uv.y > h2) {
			col = mix(vec3(0.35, 0.5, 0.62), vec3(0.2, 0.32, 0.45), (uv.y - h2) * 3.0);
			col += 0.1 * step(0.97, hash(vec2(floor(uv.x * 120.0 + bt * 3.0), floor(uv.y * 80.0))));
		}
		if (uv.y > 0.86 + 0.02 * sin(uv.x * 7.0 + pan * 4.0)) col = vec3(0.12, 0.18, 0.1);
		col = mix(col, vec3(dot(col, vec3(0.3, 0.59, 0.11))) * vec3(1.1, 0.95, 0.75), 0.35);
		col *= 0.9 + 0.1 * hash(vec2(fr, 3.0));
		col += (hash(uv * vec2(640.0, 360.0) + fr) - 0.5) * 0.09;
		float sx = hash(vec2(floor(t * 5.0), 1.0));
		col += 0.35 * smoothstep(0.002, 0.0, abs(uv.x - sx));
		col *= 1.0 - 0.6 * dot(uv - 0.5, uv - 0.5);
	} else if (mode > 1.5) {
		col = vec3(0.97, 0.95, 0.9) * (0.7 + 0.3 * hash(vec2(fr, 2.0)));
		float sx = hash(vec2(floor(t * 9.0), 4.0));
		col -= 0.4 * smoothstep(0.003, 0.0, abs(uv.x - sx));
		float r = length((uv - vec2(0.55, 0.45)) * vec2(2.3, 1.0));
		float rad = min(bt * 0.06, 0.32);
		col = mix(col, vec3(1.0, 0.55, 0.1), smoothstep(rad + 0.03, rad, r));
		col = mix(col, vec3(0.25, 0.1, 0.03), smoothstep(rad, rad - 0.02, r));
		col = mix(col, vec3(0.02), smoothstep(rad - 0.03, rad - 0.06, r));
	}
	ALBEDO = col;
}
"""
	return s
