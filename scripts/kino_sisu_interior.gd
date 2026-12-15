extends Node3D
## Kino Sisu (#60): Kainuun Kansanpirtin (Linnankatu 2) sali, jossa toimi elokuvateatteri (Bio Linna / Kino Sisu noin
## 1981–2003). Talo on talkoilla 1952–1956 rakennettu tanssitalo (fi.wikipedia Kainuun Kansanpirtti). Sisältä ei löytynyt
## kuvia, joten asu on arvio vanhasta tanssisalista: puulattia, paneloidut seinät, lava ja esiripun edessä kangas,
## puiset riviistuimet, takana parvi ja sen keskellä projektorikoppi, jossa kaksi 35 mm projektoria (kelanvaihto).
## Salin akseli on sivuttain (kävelykamera katsoo +Z:sta): kangas ja lava -X-päässä, parvi ja koppi +X-päässä,
## matala etuseinä +Z:ssa (ovi ja lippupöytä), kahvio ja parven portaat -Z-seinällä. Istujien etusuunta -X.
## main.gd: tila "in_sisu"; kassa -> keskustelu "isanta", paikka -> istu ja katso, pariskunta -> keskustelu,
## koppi -> kelanvaihto (kino_kelanvaihto_game.gd ohjaa koppia booth_*-funktioilla), ovi -> ulos.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Walker := preload("res://scripts/player_walker.gd")

const HALF := Vector2(9.0, 7.0)
const WALL_H := 6.0
const SEAT_Y := 0.45
const ROWS := 6
const ROW_X0 := -3.2  # ensimmäinen rivi (lähinnä kangasta)
const ROW_STEP := 0.95
const SEAT_STEP := 0.55
const BLOCK_Z := 0.9  # lohkon sisäreuna (keskikäytävä |z| < 0,65)
const PER_ROW := 8
const STAGE_X := -HALF.x + 2.2  # lavan etureuna
const SCREEN_X := -HALF.x + 0.9
const SCREEN_C := Vector3(SCREEN_X, 2.85, 0)
const SCREEN_SIZE := Vector2(7.2, 3.1)
const BALC_X := HALF.x - 3.0  # parven etureuna
const BALC_Y := 3.0  # parven lattia
const BOOTH_X := HALF.x - 2.4  # kopin etuseinä
const PORT_Y := BALC_Y + 1.35
const PORT_Z := 0.78  # projektorien aukot z = ±PORT_Z (A +Z = kopista katsoen vasemmalla, B -Z)
const MY_SEAT := Vector2i(1, 3)  # pelaajan tuoli: +Z-lohko (1), rivi 3, sisin paikka
const COUPLE := [Vector3i(0, 5, 4), Vector3i(0, 5, 5)]  # takarivin pariskunta (-Z-lohko)
const SHOW_LEN := 22.0  # katsojana: esityksen kesto (s), isäntä vaihtaa kelat itse
## Keksityt elokuvat (ei oikeita nimiä): laatuelokuva ja toimintaleffa, päivän mukaan.
const FILMS := {
	"laatu": [["Valkoinen kesä", "ranskalainen draama: vanha kalastaja opettaa pojanpojalleen purjehdusta"],
		["Kirjeitä Odessaan", "neuvostoliittolainen elokuva: kaksi veljeä, yksi kirje vuodessa"],
		["Talon hiljaisuus", "ruotsalainen draama: sisarukset tyhjentävät lapsuudenkotinsa"]],
	"toiminta": [["Kova Kuuma Kaupunki", "amerikkalainen toimintaleffa: poliisi, helikopteri ja liian monta räjähdystä"],
		["Teräsnyrkki III", "amerikkalainen toimintaleffa: sama mies, sama nyrkki, uusi satama"],
		["Viimeinen Ajo", "amerikkalainen takaa-ajo: kuorma-auto, aavikko ja sekunnit"]],
}
const AUDIENCE := [
	[1, 0, 2, {"shirt": Color(0.2, 0.3, 0.5), "pants": Color(0.2, 0.2, 0.25), "hair": "Hair_SimpleParted", "hair_color": Color(0.35, 0.25, 0.15), "height": 1.78}],
	[1, 0, 3, {"model": "female", "shirt": Color(0.75, 0.3, 0.35), "pants": Color(0.2, 0.25, 0.4), "hair": "Hair_Long", "hair_color": Color(0.2, 0.14, 0.1), "height": 1.65}],
	[0, 1, 1, {"shirt": Color(0.15, 0.15, 0.15), "pants": Color(0.15, 0.2, 0.35), "hair": "Hair_Long", "hair_color": Color(0.12, 0.1, 0.08), "height": 1.82}],
	[0, 2, 3, {"model": "female", "shirt": Color(0.4, 0.55, 0.35), "pants": Color(0.25, 0.22, 0.2), "hair": "Hair_Buns", "hair_color": Color(0.75, 0.6, 0.35), "height": 1.63}],
	[1, 2, 5, {"shirt": Color(0.55, 0.4, 0.2), "pants": Color(0.3, 0.3, 0.32), "hair": "Hair_SimpleParted", "hair_color": Color(0.5, 0.35, 0.2), "height": 1.75, "belly": 0.4}],
	[1, 4, 1, {"model": "female", "shirt": Color(0.25, 0.35, 0.55), "pants": Color(0.18, 0.18, 0.2), "hair": "Hair_Long", "hair_color": Color(0.85, 0.72, 0.4), "height": 1.68}],
	[0, 3, 0, {"shirt": Color(0.6, 0.15, 0.15), "pants": Color(0.2, 0.22, 0.3), "hair": "Hair_Buzzed", "hair_color": Color(0.3, 0.22, 0.14), "height": 1.8}],
]
## Takarivin vanha pariskunta (harmaat hiukset, juhlavaatteet).
const COUPLE_LOOKS := [
	{"shirt": Color(0.3, 0.3, 0.33), "pants": Color(0.25, 0.25, 0.28), "hair": "Hair_SimpleParted", "hair_color": Color(0.82, 0.82, 0.8), "height": 1.72, "belly": 0.5},
	{"model": "female", "shirt": Color(0.45, 0.2, 0.3), "pants": Color(0.2, 0.18, 0.22), "hair": "Hair_Buns", "hair_color": Color(0.88, 0.87, 0.85), "height": 1.6},
]

var spots := {
	"ovi": [Vector3(3.6, 0, 6.3), "[E] Ulos Linnankadulle"],
	"kassa": [Vector3(0.4, 0, 5.35), "[E] Lippuluukku"],
	"paikka": [Vector3(ROW_X0 + MY_SEAT.y * ROW_STEP, 0, 0.0), "[E] Istu katsomaan"],
	"pariskunta": [Vector3(2.45, 0, -3.3), "[E] Juttele takarivin pariskunnan kanssa"],
	"koppi": [Vector3(2.0, 0, -6.1), "[E] Portaat parvelle ja projektorikoppiin"],
	"kahvio": [Vector3(0.5, 0, -5.4), "[E] Kahvio"],
}

signal exited(where: String)
signal acted(kind: String)
signal show_event(kind: String)  # "loppu" (katsojana esitys loppui)

var active := false
var busy := false
var walker: CharacterBody3D
var hint := ""
var built := false
var host: Node3D  # kinon isäntä lippuluukulla
var audience: Array = []
var couple: Array = []
var show_phase := ""  # "" / "esitys" (katsojana) / "koppi" (kelanvaihto)
var film_kind := "laatu"
var me_seated: Node3D
var booth_cam: Camera3D
var _show_t := 0.0
var _screen_mat: ShaderMaterial
var _beams: Array = []  # [A, B]
var _run_lamps: Array = []  # projektorin käyntivalo (moottori)
var _lamp_glow: Array = []  # lamppukotelon ikkuna (valo päällä)
var _sprockets: Array = []  # näkyvät hammasrattaat (pyörivät moottorin käydessä)
var _running := [false, false]
var _show_cam: Camera3D
var _proj_snd: AudioStreamPlayer
var _hall_lights: Array = []
var _bubbles := {}
var _enter_frame := -1


func ensure_built() -> void:
	if built:
		return
	built = true
	_build_room()
	_build_stage()
	_build_chairs()
	_build_balcony()
	_build_booth()
	_build_lobby()
	_build_people()
	walker = Walker.new()
	walker.position = spots.ovi[0]
	walker.bounds = [Rect2(Vector2(STAGE_X + 0.1, -HALF.y), Vector2(BALC_X - 0.25 - STAGE_X, HALF.y * 2.0))]
	add_child(walker)
	_show_cam = Camera3D.new()
	_show_cam.fov = 52.0
	add_child(_show_cam)
	_show_cam.look_at_from_position(to_global(Vector3(1.9, 2.3, 2.6)), to_global(SCREEN_C + Vector3(0, -0.4, 0.6)))
	booth_cam = Camera3D.new()
	booth_cam.fov = 34.0
	add_child(booth_cam)
	booth_cam.look_at_from_position(to_global(Vector3(HALF.x - 0.45, PORT_Y + 0.12, 0)), to_global(SCREEN_C))
	_proj_snd = AudioStreamPlayer.new()
	_proj_snd.bus = "SFX"
	_proj_snd.stream = Sfx.stream("spokes_loop")
	_proj_snd.pitch_scale = 0.55
	_proj_snd.volume_db = -18.0
	add_child(_proj_snd)


func enter() -> void:
	ensure_built()
	for who in _bubbles:
		_bubbles[who].text = ""
	active = true
	busy = false
	stop_show()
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


## Koko yleisölle (kelanvaihdon palaute): joka toinen sanoo jotain.
func audience_say(lines: Array, t := 2.5) -> void:
	for i in audience.size():
		if i % 2 == 0 or lines.size() > 2:
			say(audience[i], lines[i % lines.size()], t)


func film_today(day: int, kind := "") -> Array:
	var list: Array = FILMS[kind if kind != "" else film_kind]
	return list[posmod(day, list.size())]


## Katsojana: pelaaja istuu omalle paikalleen, valot himmenevät ja esitys alkaa (isäntä vaihtaa kelat itse).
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
	_lights(false)
	set_screen(1.0, 0)
	set_running(0, true)
	set_beam(0)
	_proj_snd.play()
	say(host, "Valot pois. Hyvää elokuvaa!", 2.5)


## Kelanvaihto: pelaaja kopissa (ensimmäisen persoonan kamera projektorien välissä), sali pimeänä.
func start_booth() -> void:
	busy = true
	walker.controls_enabled = false
	walker.visible = false
	booth_cam.current = true
	show_phase = "koppi"
	_lights(false)
	_proj_snd.play()


func stop_show() -> void:
	if not built:
		return
	show_phase = ""
	set_screen(0.0, 0)
	set_cue(0.0)
	for i in 2:
		set_running(i, false)
	set_beam(-1)
	_proj_snd.stop()
	_lights(true)
	if me_seated != null:
		me_seated.visible = false
	walker.visible = true


## Esitys ohi: pelaaja seisomaan käytävälle (katsojana) tai portaiden juurelle (kopista).
func end_show(from_booth := false) -> void:
	stop_show()
	busy = false
	walker.position = spots.koppi[0] if from_booth else spots.paikka[0]
	walker.activate()
	block_interact()


## Kangas: mode 0 valot (himmeä), 1 elokuva, 2 alkunauha (laskuri), 3 valkoinen (filmi loppui), 4 musta.
## scene = kelan numero (eri kohtaus joka kelalla).
func set_screen(mode: float, scene: int) -> void:
	_screen_mat.set_shader_parameter("mode", mode)
	_screen_mat.set_shader_parameter("scene", float(scene))
	_screen_mat.set_shader_parameter("action", 1.0 if film_kind == "toiminta" else 0.0)


func set_screen_time(bt: float) -> void:
	_screen_mat.set_shader_parameter("bt", bt)


## Vaihtomerkki kankaan oikeassa yläkulmassa (0..1).
func set_cue(v: float) -> void:
	_screen_mat.set_shader_parameter("cue", v)


## Projektorin moottori (käyntivalo, rattaat).
func set_running(i: int, on: bool) -> void:
	_running[i] = on
	(_run_lamps[i] as MeshInstance3D).material_override = B.unshaded(Color(1.0, 0.65, 0.1) if on else Color(0.25, 0.18, 0.1))


## Kumman projektorin valo kankaalle (sulkija auki): 0 = A, 1 = B, -1 = ei kumpikaan.
func set_beam(i: int) -> void:
	for k in 2:
		(_beams[k] as MeshInstance3D).visible = k == i
		(_lamp_glow[k] as MeshInstance3D).material_override = B.unshaded(Color(1.0, 0.85, 0.5) if k == i else Color(0.3, 0.22, 0.15))


func _lights(on: bool) -> void:
	for l: OmniLight3D in _hall_lights:
		l.light_energy = l.get_meta("e") * (1.0 if on else 0.12)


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
	_screen_mat.set_shader_parameter("t", Time.get_ticks_msec() / 1000.0)
	for i in 2:
		if _running[i]:
			for s: Node3D in _sprockets[i]:
				s.rotate_object_local(Vector3.UP, delta * 6.0)
	if show_phase == "esitys":
		_show_t += delta
		set_screen_time(_show_t)
		# Isäntä vaihtaa kelan puolivälissä: kohtaus vaihtuu ja valo siirtyy B:lle.
		var reel := 0 if _show_t < SHOW_LEN / 2.0 else 1
		if reel == 1 and not _running[1]:
			set_running(1, true)
			set_beam(1)
			set_running(0, false)
			set_screen(1.0, 1)
		if _show_t >= SHOW_LEN:
			show_event.emit("loppu")
	if not active or busy or not walker.controls_enabled:
		hint = ""
		return
	var p := walker.position
	var best := ""
	var bd := 1.3
	for id in spots:
		var d := Vector2(p.x - spots[id][0].x, p.z - spots[id][0].z).length()
		if d < bd:
			bd = d
			best = id
	hint = "" if best == "" else spots[best][1]
	if best == "" or not Input.is_action_just_pressed("interact") or Engine.get_process_frames() == _enter_frame:
		return
	if best == "ovi":
		exited.emit("ovi")
	else:
		acted.emit(best)


# --- Rakennus ---------------------------------------------------------------------------------------------------

func _build_room() -> void:
	B.mesh(self, B.boxm(Vector3(80, 0.2, 80)), Vector3(0, -0.2, 0), Color(0.05, 0.05, 0.06))
	# Tanssilattia: vaaleat lankut x-suunnassa, saumat ja kulumaa keskellä.
	B.mesh(self, B.boxm(Vector3(HALF.x * 2.0, 0.1, HALF.y * 2.0)), Vector3(0, -0.05, 0), Color(0.62, 0.46, 0.3))
	for k in int(HALF.y * 2.0 / 0.18):
		var z := -HALF.y + 0.09 + k * 0.18
		B.mesh(self, B.boxm(Vector3(HALF.x * 2.0, 0.004, 0.012)), Vector3(0, 0.002, z), Color(0.48, 0.34, 0.21))
	for k in 9:
		B.mesh(self, B.boxm(Vector3(0.012, 0.004, HALF.y * 2.0)), Vector3(-HALF.x + 1.0 + k * 2.0 + (k % 2) * 0.6, 0.003, 0), Color(0.5, 0.36, 0.22))
	var worn := B.mesh(self, B.cyl(3.2, 3.2, 0.004, 32), Vector3(-0.8, 0.004, 0), Color(0.68, 0.53, 0.36))  # tanssien kuluma
	worn.scale = Vector3(1.3, 1, 1.0)
	B.mesh(self, B.boxm(Vector3(BALC_X - STAGE_X, 0.008, 1.2)), Vector3((BALC_X + STAGE_X) / 2.0, 0.008, 0), Color(0.42, 0.1, 0.1))  # käytävämatto
	var plaster := Color(0.9, 0.82, 0.6)  # okra-kerma (talo ulkoa okra)
	var panel := Color(0.48, 0.32, 0.18)
	for w in [[Vector2(-HALF.x, -HALF.y), Vector2(HALF.x, -HALF.y)], [Vector2(-HALF.x, -HALF.y), Vector2(-HALF.x, HALF.y)],
			[Vector2(HALF.x, -HALF.y), Vector2(HALF.x, HALF.y)]]:
		B.wall(self, w[0], w[1], WALL_H, plaster, WALL_H)
	# Seinäpaneeli 1,3 m (pystylaudat) ja listat, pilasterit ja korkeat ikkunat pimennysverhoin -Z-seinällä.
	var zw := -HALF.y + 0.1
	B.mesh(self, B.boxm(Vector3(HALF.x * 2.0, 1.3, 0.04)), Vector3(0, 0.65, zw), panel)
	B.mesh(self, B.boxm(Vector3(HALF.x * 2.0, 0.06, 0.07)), Vector3(0, 1.32, zw + 0.02), panel.darkened(0.3))
	for k in int(HALF.x * 2.0 / 0.25):
		B.mesh(self, B.boxm(Vector3(0.012, 1.3, 0.01)), Vector3(-HALF.x + 0.12 + k * 0.25, 0.65, zw + 0.025), panel.darkened(0.25))
	B.mesh(self, B.boxm(Vector3(0.04, 1.3, HALF.y * 2.0)), Vector3(-HALF.x + 0.1, 0.65, 0), panel)
	for px: float in [-5.0, -1.0, 3.0]:
		B.mesh(self, B.boxm(Vector3(0.45, WALL_H, 0.12)), Vector3(px, WALL_H / 2.0, zw + 0.04), plaster.darkened(0.08))
		var win_x := px + 2.0
		if win_x < BALC_X - 0.5:
			B.mesh(self, B.boxm(Vector3(1.3, 2.6, 0.04)), Vector3(win_x, 3.6, zw + 0.03), Color(0.25, 0.27, 0.3))
			for cs: float in [-1.0, 1.0]:
				var cur := B.mesh(self, B.boxm(Vector3(0.8, 2.9, 0.08)), Vector3(win_x + cs * 0.4, 3.55, zw + 0.1), Color(0.3, 0.08, 0.1))
				cur.rotation_degrees.y = cs * 3.0
			B.mesh(self, B.boxm(Vector3(1.9, 0.18, 0.12)), Vector3(win_x, 5.05, zw + 0.12), Color(0.35, 0.22, 0.12))
	# Matala etuseinä (kamera +Z:ssa) ja ovi.
	B.wall(self, Vector2(-HALF.x, HALF.y), Vector2(2.6, HALF.y), 0.55, plaster.darkened(0.05), 0.55)
	B.wall(self, Vector2(4.6, HALF.y), Vector2(HALF.x, HALF.y), 0.55, plaster.darkened(0.05), 0.55)
	var out_sign := B.sign_plate(self, "ULOS →", Color(0.1, 0.45, 0.2), Color.WHITE, 0.22, 34)
	out_sign.position = Vector3(3.6, 0.8, HALF.y - 0.05)
	out_sign.rotation.x = -0.6
	B.mesh(self, B.boxm(Vector3(2.0, 0.015, 1.1)), Vector3(3.6, 0.012, HALF.y - 0.6), Color(0.15, 0.15, 0.16))
	# Katto alaspäin (kävelykamera näkee läpi), kattopaneelit ja pallovalaisimet.
	var ceil := MeshInstance3D.new()
	var cq := QuadMesh.new()
	cq.size = Vector2(HALF.x * 2.0, HALF.y * 2.0)
	ceil.mesh = cq
	ceil.position = Vector3(0, WALL_H, 0)
	ceil.rotation_degrees.x = 90.0
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.75, 0.7, 0.58)
	ceil.material_override = cmat
	add_child(ceil)
	for k in 4:
		var beam := MeshInstance3D.new()
		var bq := QuadMesh.new()
		bq.size = Vector2(0.3, HALF.y * 2.0)
		beam.mesh = bq
		beam.position = Vector3(-6.0 + k * 3.6, WALL_H - 0.02, 0)
		beam.rotation_degrees.x = 90.0
		beam.material_override = B.unshaded(Color(0.5, 0.4, 0.28))
		add_child(beam)
	for lp: Vector3 in [Vector3(-4.5, 5.4, -2.5), Vector3(-4.5, 5.4, 2.5), Vector3(0, 5.4, -2.5), Vector3(0, 5.4, 2.5), Vector3(3.5, 5.4, -3.5)]:  # kopin katseluaukon näkölinjan yläpuolella
		var globe := B.mesh(self, B.sphere(0.28, 14), lp, Color(1, 0.95, 0.85))
		globe.material_override = B.unshaded(Color(1.0, 0.93, 0.78))
		var l := OmniLight3D.new()
		l.position = lp + Vector3(0, -0.4, 0)
		l.omni_range = 8.0
		l.light_energy = 0.45
		l.set_meta("e", 0.45)
		l.light_color = Color(1.0, 0.9, 0.75)
		add_child(l)
		_hall_lights.append(l)


## Lava (tanssiorkesterin lava), esiripun edessä valkokangas mustin reunuksin, viininpunaiset verhot ja kappa.
func _build_stage() -> void:
	var sw := HALF.y * 2.0 - 2.0
	B.solid(self, Vector3(STAGE_X + HALF.x, 0.8, sw), Vector3((STAGE_X - HALF.x) / 2.0, 0.4, 0), Color(0.36, 0.24, 0.15))
	B.mesh(self, B.boxm(Vector3(0.05, 0.8, sw)), Vector3(STAGE_X + 0.02, 0.4, 0), Color(0.25, 0.16, 0.1))
	for k in 3:  # portaat lavalle sivussa
		B.solid(self, Vector3(0.3, 0.27 * (k + 1), 1.0), Vector3(STAGE_X + 0.9 - k * 0.3, 0.135 * (k + 1), -HALF.y + 1.6), Color(0.36, 0.24, 0.15))
	# Prosceniumkaari: pilarit ja palkki.
	for zs: float in [-1.0, 1.0]:
		B.mesh(self, B.boxm(Vector3(0.5, WALL_H, 0.8)), Vector3(-HALF.x + 1.5, WALL_H / 2.0, zs * (sw / 2.0 + 0.1)), Color(0.85, 0.76, 0.55))
	B.mesh(self, B.boxm(Vector3(0.5, 1.0, sw + 1.4)), Vector3(-HALF.x + 1.5, WALL_H - 0.5, 0), Color(0.85, 0.76, 0.55))
	var red := Color(0.45, 0.07, 0.1)
	for k in 30:  # esirippu kankaan takana
		var z := -sw / 2.0 + 0.2 + k * (sw - 0.4) / 29.0
		B.mesh(self, B.boxm(Vector3(0.1, 4.6, 0.42)), Vector3(-HALF.x + 0.5 + (k % 2) * 0.06, 0.8 + 2.3, z), red.lightened(0.07 if k % 2 else 0.0))
	B.mesh(self, B.boxm(Vector3(0.04, SCREEN_SIZE.y + 0.35, SCREEN_SIZE.x + 0.4)), SCREEN_C + Vector3(-0.04, 0, 0), Color(0.03, 0.03, 0.03))
	var q := QuadMesh.new()
	q.size = SCREEN_SIZE
	var sm := MeshInstance3D.new()
	sm.mesh = q
	sm.position = SCREEN_C
	sm.rotation.y = PI / 2.0  # kasvot +X (u kasvaa -Z:aan = katsojan oikealle)
	_screen_mat = ShaderMaterial.new()
	_screen_mat.shader = _screen_shader()
	sm.material_override = _screen_mat
	add_child(sm)
	# Kankaan telineen jalat lavalla.
	for zs: float in [-1.0, 1.0]:
		B.mesh(self, B.boxm(Vector3(0.06, SCREEN_C.y - 0.8, 0.06)), Vector3(SCREEN_X - 0.1, (SCREEN_C.y + 0.8) / 2.0 - 0.3, zs * (SCREEN_SIZE.x / 2.0 + 0.1)), Color(0.1, 0.1, 0.1))
	var ks := B.sign_plate(self, "KINO SISU", Color(0.1, 0.1, 0.12), Color(0.98, 0.85, 0.3), 0.38, 52)
	ks.position = Vector3(-HALF.x + 1.78, WALL_H - 0.5, 0)
	ks.rotation.y = PI / 2.0


## Puiset riviistuimet kahdessa lohkossa: rautaiset sivukappaleet, puinen istuin ja kaksi selkälautaa.
## Selkä +X:n puolella (kasvot kohti kangasta -X). Törmäys rivilohkoittain.
func _build_chairs() -> void:
	for blk in 2:
		for row in ROWS:
			for j in PER_ROW:
				_chair(_seat_pos(blk, row, j))
			var z0 := _seat_pos(blk, row, 0).z
			var z1 := _seat_pos(blk, row, PER_ROW - 1).z
			var body := StaticBody3D.new()
			body.position = Vector3(ROW_X0 + row * ROW_STEP + 0.02, 0.45, (z0 + z1) / 2.0)
			body.add_child(B.box_shape(Vector3(0.5, 0.9, absf(z1 - z0) + 0.5)))
			add_child(body)


func _seat_pos(blk: int, row: int, j: int) -> Vector3:
	var s := -1.0 if blk == 0 else 1.0
	return Vector3(ROW_X0 + row * ROW_STEP, SEAT_Y, s * (BLOCK_Z + j * SEAT_STEP))


func _chair(p: Vector3) -> void:
	var iron := Color(0.16, 0.17, 0.16)
	var wood := Color(0.55, 0.36, 0.2)
	for lz: float in [-0.24, 0.24]:
		B.mesh(self, B.boxm(Vector3(0.42, 0.04, 0.025)), Vector3(p.x, 0.02, p.z + lz), iron)  # jalka
		B.mesh(self, B.boxm(Vector3(0.03, SEAT_Y + 0.5, 0.025)), Vector3(p.x + 0.16, (SEAT_Y + 0.5) / 2.0, p.z + lz), iron)
		B.mesh(self, B.boxm(Vector3(0.03, SEAT_Y - 0.06, 0.025)), Vector3(p.x - 0.14, (SEAT_Y - 0.06) / 2.0, p.z + lz), iron)
	B.mesh(self, B.boxm(Vector3(0.42, 0.04, 0.46)), Vector3(p.x, SEAT_Y - 0.02, p.z), wood)
	B.mesh(self, B.boxm(Vector3(0.42, 0.006, 0.46)), Vector3(p.x, SEAT_Y + 0.001, p.z), wood.lightened(0.1))
	for k in 2:
		B.mesh(self, B.boxm(Vector3(0.025, 0.14, 0.46)), Vector3(p.x + 0.19, SEAT_Y + 0.22 + k * 0.2, p.z), wood.darkened(0.05 * k))


## Istuttaa hahmon tuoliin p (istuimen yläpinta), kasvot kankaalle (-X), jalat lattialle.
func _seat(c: Node3D, p: Vector3) -> void:
	c.play("Sitting_Idle", 0.0)
	c.anim.advance(randf_range(0.0, 2.0))
	Pose.seat(c, Vector3(-1, 0, 0), p)
	Pose.feet_to_floor(c, 0.0, Vector3(-1, 0, 0))


## Parvi +X-päässä: lattia pilarien varassa, puinen kaide ja portaat -Z-seinää pitkin.
func _build_balcony() -> void:
	var depth := HALF.x - BALC_X
	var wood := Color(0.42, 0.28, 0.16)
	B.mesh(self, B.boxm(Vector3(depth, 0.25, HALF.y * 2.0)), Vector3(BALC_X + depth / 2.0, BALC_Y - 0.125, 0), Color(0.55, 0.42, 0.28))
	B.mesh(self, B.boxm(Vector3(0.08, 0.3, HALF.y * 2.0)), Vector3(BALC_X, BALC_Y - 0.15, 0), wood.darkened(0.2))
	for zc: float in [-5.0, -2.0, 2.0, 5.0]:
		B.solid(self, Vector3(0.25, BALC_Y, 0.25), Vector3(BALC_X + 0.15, BALC_Y / 2.0, zc), Color(0.85, 0.76, 0.55))
	# Kaide: käsijohde, pinnat ja paneeli.
	B.mesh(self, B.boxm(Vector3(0.1, 0.06, HALF.y * 2.0)), Vector3(BALC_X + 0.05, BALC_Y + 0.95, 0), wood)
	B.mesh(self, B.boxm(Vector3(0.04, 0.5, HALF.y * 2.0)), Vector3(BALC_X + 0.05, BALC_Y + 0.25, 0), wood.darkened(0.1))
	for k in int(HALF.y * 2.0 / 0.3):
		B.mesh(self, B.boxm(Vector3(0.03, 0.42, 0.03)), Vector3(BALC_X + 0.05, BALC_Y + 0.71, -HALF.y + 0.15 + k * 0.3), wood)
	# Seinä parven alla (narikka) ja ovi.
	B.wall(self, Vector2(BALC_X + 0.4, -HALF.y), Vector2(BALC_X + 0.4, HALF.y), BALC_Y - 0.25, Color(0.8, 0.72, 0.52), BALC_Y)
	B.mesh(self, B.boxm(Vector3(0.05, 2.1, 1.0)), Vector3(BALC_X + 0.28, 1.05, 3.5), Color(0.42, 0.28, 0.16))
	var nk := B.sign_plate(self, "NARIKKA", Color(0.95, 0.92, 0.85), Color(0.2, 0.15, 0.1), 0.16, 26)
	nk.position = Vector3(BALC_X + 0.27, 2.35, 3.5)
	nk.rotation.y = -PI / 2.0
	# Portaat -Z-seinää pitkin lattialta parvelle (12 askelmaa).
	var n := 12
	var run := (BALC_X - 2.3) / float(n)
	for k in n:
		var h := BALC_Y * float(k + 1) / float(n)
		B.mesh(self, B.boxm(Vector3(run, 0.06, 0.9)), Vector3(2.3 + (k + 0.5) * run, h - 0.03, -HALF.y + 0.6), wood.lightened(0.1))
		B.mesh(self, B.boxm(Vector3(0.03, h, 0.9)), Vector3(2.3 + k * run + 0.015, h / 2.0, -HALF.y + 0.6), wood.darkened(0.2))
	var stair_body := StaticBody3D.new()
	stair_body.position = Vector3((2.3 + BALC_X) / 2.0, 0.5, -HALF.y + 0.6)
	stair_body.add_child(B.box_shape(Vector3(BALC_X - 2.3, 1.0, 0.9)))
	add_child(stair_body)
	B.tube(self, Vector3(2.3, 1.0, -HALF.y + 1.08), Vector3(BALC_X, BALC_Y + 1.0, -HALF.y + 1.08), 0.025, wood.darkened(0.2))


## Projektorikoppi parven keskellä: rapatut seinät, etuseinässä kaksi projektoriaukkoa ja niiden välissä
## katseluaukko. Sisällä kaksi 35 mm projektoria jalustoillaan (A = -Z, B = +Z): lamppukotelo savuhormeineen,
## koneisto, objektiivi aukon läpi, ylä- ja alakelakotelo ja käyntivalo. Valokeilat aukoista kankaalle.
func _build_booth() -> void:
	var bw := 3.2  # kopin leveys z-suunnassa
	var bh := 2.6
	var wall := Color(0.78, 0.74, 0.62)
	var y0 := BALC_Y
	# Etuseinä aukkoineen (palat aukkojen ympärillä).
	var fx := BOOTH_X
	var hole_y0 := PORT_Y - 0.25
	var hole_y1 := PORT_Y + 0.25
	B.mesh(self, B.boxm(Vector3(0.15, hole_y0 - y0, bw)), Vector3(fx, (hole_y0 + y0) / 2.0, 0), wall)
	B.mesh(self, B.boxm(Vector3(0.15, y0 + bh - hole_y1, bw)), Vector3(fx, (hole_y1 + y0 + bh) / 2.0, 0), wall)
	# Aukot: B (z -PORT_Z, 0,3 leveä), katseluaukko (z 0, 1,0 leveä), A (z +PORT_Z).
	var cuts := [[-bw / 2.0, -PORT_Z - 0.15], [-PORT_Z + 0.15, -0.5], [0.5, PORT_Z - 0.15], [PORT_Z + 0.15, bw / 2.0]]
	for c: Array in cuts:
		B.mesh(self, B.boxm(Vector3(0.15, hole_y1 - hole_y0, c[1] - c[0])), Vector3(fx, PORT_Y, (c[0] + c[1]) / 2.0), wall)
	var glass := B.mesh(self, B.boxm(Vector3(0.01, 0.5, 1.0)), Vector3(fx, PORT_Y, 0), Color(0.6, 0.7, 0.75))
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.6, 0.7, 0.8, 0.12)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.metallic_specular = 1.0
	gm.roughness = 0.05
	glass.material_override = gm
	# Sivu- ja takaseinä sekä katto (katto vain kopin sisältä näkyvä taso).
	for zs: float in [-1.0, 1.0]:
		B.mesh(self, B.boxm(Vector3(HALF.x - fx, bh, 0.12)), Vector3((fx + HALF.x) / 2.0, y0 + bh / 2.0, zs * bw / 2.0), wall)
	B.mesh(self, B.boxm(Vector3(HALF.x - fx + 0.1, 0.1, bw + 0.1)), Vector3((fx + HALF.x) / 2.0, y0 + bh + 0.05, 0), wall.darkened(0.2))
	B.mesh(self, B.boxm(Vector3(HALF.x - fx, 0.02, bw)), Vector3((fx + HALF.x) / 2.0, y0 + 0.01, 0), Color(0.3, 0.3, 0.3))  # koppi: harmaa lattia
	var bulb := B.mesh(self, B.sphere(0.06, 10), Vector3(HALF.x - 0.8, y0 + bh - 0.2, 0), Color(1, 0.9, 0.7))
	bulb.material_override = B.unshaded(Color(1.0, 0.9, 0.7))
	var bl := OmniLight3D.new()
	bl.position = Vector3(HALF.x - 0.9, y0 + bh - 0.35, 0)
	bl.omni_range = 3.5
	bl.light_energy = 0.55
	bl.light_color = Color(1.0, 0.85, 0.6)
	add_child(bl)
	var ks := B.sign_plate(self, "KONEHUONE\nASIATTOMILTA PÄÄSY KIELLETTY", Color(0.95, 0.92, 0.85), Color(0.6, 0.1, 0.1), 0.14, 22)
	ks.position = Vector3(fx - 0.08, y0 + bh - 0.35, 0)
	ks.rotation.y = -PI / 2.0
	# Vaihtokytkimet katseluaukon alla (koppiin päin).
	B.mesh(self, B.boxm(Vector3(0.08, 0.16, 0.36)), Vector3(fx + 0.12, PORT_Y - 0.42, 0), Color(0.2, 0.22, 0.2))
	for k in 2:
		var btn := B.mesh(self, B.cyl(0.025, 0.025, 0.03, 10), Vector3(fx + 0.17, PORT_Y - 0.42, (k - 0.5) * 0.18), Color(0.7, 0.1, 0.1) if k == 0 else Color(0.1, 0.5, 0.15), Vector3(0, 0, 90))
		btn.name = "nappi_%d" % k
	for i in 2:
		_projector(i, Vector3(fx + 0.62, y0, (1.0 if i == 0 else -1.0) * PORT_Z))


func _projector(i: int, base: Vector3) -> void:
	var cast := Color(0.24, 0.3, 0.28)  # valurauta, vihertävä harmaa
	var dark := Color(0.1, 0.1, 0.11)
	var lens_y := PORT_Y
	# Jalusta ja jalka.
	B.mesh(self, B.boxm(Vector3(0.9, 0.08, 0.5)), base + Vector3(0.15, 0.04, 0), cast.darkened(0.2))
	B.mesh(self, B.boxm(Vector3(0.3, lens_y - base.y - 0.35, 0.28)), base + Vector3(0.1, (lens_y - base.y - 0.35) / 2.0 + 0.08, 0), cast)
	# Koneisto (pää) ja objektiivi aukon läpi.
	var head := Vector3(base.x, lens_y, base.z)
	B.mesh(self, B.boxm(Vector3(0.36, 0.5, 0.26)), head + Vector3(0, -0.02, 0), cast)
	B.mesh(self, B.boxm(Vector3(0.37, 0.04, 0.27)), head + Vector3(0, 0.23, 0), cast.lightened(0.15))
	B.mesh(self, B.cyl(0.055, 0.055, 0.42, 16), Vector3(BOOTH_X - 0.02, lens_y, base.z), dark, Vector3(0, 0, 90))
	var lglass := B.mesh(self, B.cyl(0.045, 0.045, 0.01, 16), Vector3(BOOTH_X - 0.235, lens_y, base.z), Color(0.8, 0.85, 1.0), Vector3(0, 0, 90))
	lglass.material_override = B.unshaded(Color(0.6, 0.65, 0.75))
	# Avattava sivuluukku ja näkyvät rattaat (pyörivät moottorin käydessä) koppiin päin.
	var side := -1.0 if i == 1 else 1.0  # kopin keskelle päin: A (+Z) -> -Z
	var gears: Array = []
	for g in 2:
		var gear := Node3D.new()
		gear.position = head + Vector3(-0.02 + g * 0.06, 0.08 - g * 0.2, side * -0.14)
		gear.rotation_degrees.x = 90.0
		add_child(gear)
		B.mesh(gear, B.cyl(0.06, 0.06, 0.02, 14), Vector3.ZERO, Color(0.7, 0.7, 0.72))
		for s in 4:
			var a := TAU * s / 4.0
			B.mesh(gear, B.boxm(Vector3(0.1, 0.022, 0.012)), Vector3.ZERO, Color(0.35, 0.35, 0.37), Vector3(0, rad_to_deg(a), 0))
		gears.append(gear)
	_sprockets.append(gears)
	# Lamppukotelo takana: pystylieriö, ikkuna sivussa ja savuhormi kattoon.
	var lamp := head + Vector3(0.5, 0.05, 0)
	B.mesh(self, B.cyl(0.2, 0.2, 0.62, 20), lamp, Color(0.18, 0.2, 0.2))
	B.mesh(self, B.cyl(0.21, 0.21, 0.04, 20), lamp + Vector3(0, 0.31, 0), Color(0.3, 0.32, 0.32))
	B.mesh(self, B.cyl(0.07, 0.07, BALC_Y + 2.6 - lamp.y - 0.31, 12), Vector3(lamp.x, (lamp.y + 0.31 + BALC_Y + 2.6) / 2.0, lamp.z), Color(0.5, 0.5, 0.5))
	var glow := B.mesh(self, B.boxm(Vector3(0.12, 0.1, 0.02)), lamp + Vector3(-0.02, 0.05, side * -0.2), Color(0.3, 0.22, 0.15))
	_lamp_glow.append(glow)
	# Ylä- ja alakelakotelo (pyöreät kotelot, akseli z-suunnassa).
	for up: float in [1.0, -1.0]:
		var mc := head + Vector3(0.05 if up > 0 else -0.05, up * 0.62 - (0.0 if up > 0 else 0.05), 0)
		B.mesh(self, B.cyl(0.36, 0.36, 0.13, 28), mc, cast, Vector3(90, 0, 0))
		B.mesh(self, B.cyl(0.3, 0.3, 0.135, 28), mc, cast.lightened(0.1), Vector3(90, 0, 0))
		B.mesh(self, B.cyl(0.05, 0.05, 0.14, 10), mc, dark, Vector3(90, 0, 0))
	var run := B.mesh(self, B.sphere(0.03, 10), head + Vector3(-0.1, 0.18, side * -0.135), Color(0.25, 0.18, 0.1))
	_run_lamps.append(run)
	var tag := B.sign_plate(self, "A" if i == 0 else "B", Color(0.95, 0.92, 0.85), Color(0.1, 0.1, 0.1), 0.06, 30)
	tag.position = head + Vector3(0.05, -0.15, side * -0.135)
	tag.rotation.y = PI if side > 0.0 else 0.0
	tag.scale = Vector3.ONE * 0.4
	# Valokeila: kartio aukosta kankaalle.
	var lens := Vector3(BOOTH_X - 0.24, lens_y, base.z)
	var L := (SCREEN_C - lens).length()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.04
	cm.bottom_radius = 1.5
	cm.height = L
	cm.cap_top = false
	cm.cap_bottom = false
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.albedo_color = Color(1.0, 0.95, 0.8, 0.035)
	var beam := MeshInstance3D.new()
	beam.mesh = cm
	beam.material_override = bm
	add_child(beam)
	beam.position = (SCREEN_C + lens) / 2.0
	var y := (lens - SCREEN_C).normalized()
	var x := y.cross(Vector3.UP).normalized()
	beam.basis = Basis(x, y, x.cross(y))
	beam.visible = false
	_beams.append(beam)


## Lippuluukku oven vieressä (pöytä, kassakone, lippurulla, juliste) ja kahvio -Z-seinällä.
func _build_lobby() -> void:
	var tc := Vector3(0.4, 0, 6.15)
	B.solid(self, Vector3(1.8, 0.95, 0.6), tc + Vector3(0, 0.475, 0), Color(0.45, 0.3, 0.18))
	B.mesh(self, B.boxm(Vector3(1.85, 0.04, 0.66)), tc + Vector3(0, 0.97, 0), Color(0.3, 0.2, 0.12))
	B.mesh(self, B.boxm(Vector3(0.36, 0.2, 0.3)), tc + Vector3(-0.45, 1.09, 0), Color(0.25, 0.25, 0.27))  # kassakone
	B.mesh(self, B.boxm(Vector3(0.3, 0.06, 0.18)), tc + Vector3(-0.45, 1.21, -0.05), Color(0.6, 0.6, 0.6), Vector3(-25, 0, 0))
	B.mesh(self, B.cyl(0.07, 0.07, 0.06, 16), tc + Vector3(0.4, 1.06, 0), Color(0.95, 0.55, 0.3), Vector3(90, 0, 0))  # lippurulla
	var lk := B.sign_plate(self, "LIPUT 5 mk", Color(0.97, 0.96, 0.9), Color(0.15, 0.15, 0.15), 0.14, 24)
	lk.position = tc + Vector3(0, 0.7, -0.31)
	lk.rotation.y = PI
	var pt := B.sign_plate(self, "KINO SISU\nTÄNÄÄN KLO 19\nLAATUA JA VAUHTIA", Color(0.1, 0.1, 0.12), Color(0.98, 0.85, 0.3), 0.2, 26)
	pt.position = Vector3(-3.0, 1.95, -HALF.y + 0.16)  # ikkunan alla
	# Kahvio: tiski, kahvinkeitin, pullalautanen ja KAHVIO-kyltti.
	var cc := Vector3(0.5, 0, -6.35)
	B.solid(self, Vector3(2.2, 1.0, 0.55), cc + Vector3(0, 0.5, 0), Color(0.6, 0.5, 0.35))
	B.mesh(self, B.boxm(Vector3(2.25, 0.04, 0.6)), cc + Vector3(0, 1.02, 0), Color(0.75, 0.72, 0.65))
	B.mesh(self, B.cyl(0.13, 0.13, 0.42, 16), cc + Vector3(-0.6, 1.25, -0.05), Color(0.75, 0.75, 0.78))
	B.mesh(self, B.cyl(0.02, 0.02, 0.08, 8), cc + Vector3(-0.6, 1.12, 0.1), Color(0.2, 0.2, 0.2), Vector3(90, 0, 0))
	B.mesh(self, B.cyl(0.18, 0.18, 0.015, 20), cc + Vector3(0.3, 1.05, 0.05), Color(0.95, 0.95, 0.92))
	for k in 5:
		var bun := B.mesh(self, B.sphere(0.045, 10), cc + Vector3(0.22 + (k % 3) * 0.07, 1.08, 0.0 + (k / 3) * 0.08), Color(0.8, 0.55, 0.25))
		bun.scale = Vector3(1, 0.6, 1)
	for k in 4:
		B.mesh(self, B.cyl(0.035, 0.03, 0.06, 10), cc + Vector3(0.75 + (k % 2) * 0.09, 1.07, -0.05 + (k / 2) * 0.09), Color(0.95, 0.95, 0.95))
	var kh := B.sign_plate(self, "KAHVIO", Color(0.55, 0.12, 0.12), Color(1, 0.95, 0.85), 0.24, 34)
	kh.position = cc + Vector3(0, 1.85, -0.2)


func _build_people() -> void:
	host = Looks.make(self, {"shirt": Color(0.85, 0.83, 0.78), "pants": Color(0.18, 0.18, 0.2), "shoes": Color(0.12, 0.1, 0.08),
		"hair": "Hair_SimpleParted", "hair_color": Color(0.45, 0.42, 0.4), "height": 1.76, "belly": 0.3})
	host.position = Vector3(0.4, 0, 6.65)
	host.rotation.y = B.yaw_to(Vector3(0, 0, -1))
	host.play("Idle", 0.0)
	_bubbles[host] = B.bubble(host, Vector3(0, 1.95, 0), Color.WHITE, 0.7)
	for a: Array in AUDIENCE:
		var look: Dictionary = (a[3] as Dictionary).duplicate()
		look.merge({"shoes": Color(0.15, 0.13, 0.12)})
		var c := Looks.make(self, look)
		_seat(c, _seat_pos(a[0], a[1], a[2]))
		_bubbles[c] = B.bubble(c, Vector3(0, 1.45, 0), Color.WHITE, 0.6)
		audience.append(c)
	for k in 2:
		var look: Dictionary = (COUPLE_LOOKS[k] as Dictionary).duplicate()
		look.merge({"shoes": Color(0.1, 0.08, 0.07)})
		var c := Looks.make(self, look)
		var cs: Vector3i = COUPLE[k]
		_seat(c, _seat_pos(cs.x, cs.y, cs.z))
		_bubbles[c] = B.bubble(c, Vector3(0, 1.45, 0), Color.WHITE, 0.6)
		couple.append(c)


## Kankaan varjostin. mode 0 = valot (himmeä kangas), 1 = elokuva, 2 = alkunauha (pyörivä laskurikehä),
## 3 = valkoinen (filmi loppui, häntänauha läpi), 4 = musta. scene = kelan numero (kohtaus vaihtuu kelan mukana),
## action 1 = toimintaleffa (värikäs, tulileimahduksia), 0 = laatuelokuva (mustavalkoinen). cue = vaihtomerkki
## oikeassa yläkulmassa (ympyrä, kuten oikeissa filmikopioissa). t = aika, bt = aika kelan alusta.
func _screen_shader() -> Shader:
	var s := Shader.new()
	s.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float mode = 0.0;
uniform float scene = 0.0;
uniform float action = 0.0;
uniform float cue = 0.0;
uniform float t = 0.0;
uniform float bt = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec3 film(vec2 uv, float sc) {
	vec3 col;
	float k = mod(sc, 4.0);
	float pan = bt * 0.02;
	if (k < 0.5) {
		// Ranta: taivas, meri ja vene.
		col = mix(vec3(0.95, 0.8, 0.6), vec3(0.45, 0.6, 0.85), clamp(1.0 - uv.y * 1.8, 0.0, 1.0));
		if (uv.y > 0.55) col = mix(vec3(0.25, 0.4, 0.55), vec3(0.12, 0.22, 0.35), (uv.y - 0.55) * 2.0);
		vec2 b = uv - vec2(0.3 + pan, 0.56);
		if (abs(b.x) < 0.08 && b.y > -0.01 && b.y < 0.025 - abs(b.x) * 0.2) col = vec3(0.2, 0.15, 0.1);
		if (abs(b.x - 0.01) < 0.004 && b.y < 0.0 && b.y > -0.16) col = vec3(0.2, 0.15, 0.1);
		if (b.x > -0.06 && b.x < 0.01 && b.y < -0.02 && b.y > -0.15 + (0.01 - b.x) * 1.6) col = vec3(0.92, 0.9, 0.82);
	} else if (k < 1.5) {
		// Kaupunki yöllä: talojen siluetit ja ikkunat.
		col = mix(vec3(0.15, 0.12, 0.25), vec3(0.05, 0.05, 0.1), uv.y);
		float bx = floor((uv.x + pan) * 9.0);
		float h = 0.35 + 0.3 * hash(vec2(bx, 1.0));
		if (uv.y > h) {
			col = vec3(0.06, 0.06, 0.08);
			vec2 w = fract(vec2((uv.x + pan) * 54.0, uv.y * 30.0));
			if (w.x > 0.3 && w.x < 0.7 && w.y > 0.3 && w.y < 0.7 && hash(floor(vec2((uv.x + pan) * 54.0, uv.y * 30.0))) > 0.55) col = vec3(0.95, 0.8, 0.4);
		}
	} else if (k < 2.5) {
		// Kasvot lähikuvassa: iho, hiukset ja silmät.
		col = vec3(0.35, 0.3, 0.28);
		vec2 f = (uv - vec2(0.5, 0.52)) * vec2(1.9, 1.0);
		float d = length(f);
		if (d < 0.36) col = vec3(0.85, 0.65, 0.52) * (1.0 - d * 0.8);
		if (d < 0.4 && f.y < -0.12) col = vec3(0.2, 0.13, 0.08);
		for (int e = 0; e < 2; e++) {
			vec2 ep = f - vec2(e == 0 ? -0.13 : 0.13, -0.03);
			if (length(ep * vec2(1.0, 2.0)) < 0.05) col = vec3(0.1);
		}
		if (abs(f.y - 0.17) < 0.012 && abs(f.x) < 0.09) col = vec3(0.5, 0.2, 0.2);
	} else {
		// Tie ja auto aavikolla.
		col = mix(vec3(0.95, 0.75, 0.45), vec3(0.5, 0.65, 0.9), clamp(1.0 - uv.y * 2.0, 0.0, 1.0));
		if (uv.y > 0.5) col = vec3(0.75, 0.6, 0.4);
		float rw = (uv.y - 0.5) * 1.2;
		if (uv.y > 0.5 && abs(uv.x - 0.5) < rw) col = vec3(0.3, 0.3, 0.32);
		if (uv.y > 0.5 && abs(uv.x - 0.5) < rw * 0.04 && fract(uv.y * 14.0 - bt * 3.0) < 0.5) col = vec3(0.95);
		vec2 c = uv - vec2(0.5 + 0.08 * sin(bt * 0.7), 0.72);
		if (abs(c.x) < 0.07 && c.y > -0.05 && c.y < 0.03) col = vec3(0.6, 0.1, 0.1);
		if (abs(c.x) < 0.045 && c.y > -0.09 && c.y < -0.04) col = vec3(0.25, 0.3, 0.35);
	}
	return col;
}
void fragment() {
	vec2 uv = UV;
	vec3 col = vec3(0.17, 0.16, 0.15);
	float fr = floor(t * 24.0);
	if (mode > 0.5 && mode < 1.5) {
		col = film(uv, scene);
		if (action < 0.5) {
			col = vec3(dot(col, vec3(0.3, 0.59, 0.11))) * vec3(1.05, 1.0, 0.92);
		} else {
			float fl = step(0.93, hash(vec2(floor(bt * 2.0), 7.0)));
			col = mix(col, vec3(1.0, 0.6, 0.15), fl * smoothstep(0.5, 0.0, length(uv - vec2(0.6, 0.45))));
		}
		col *= 0.92 + 0.08 * hash(vec2(fr, 3.0));
		col += (hash(uv * vec2(640.0, 360.0) + fr) - 0.5) * 0.08;
		float sx = hash(vec2(floor(t * 4.0), 1.0));
		col += 0.25 * smoothstep(0.0015, 0.0, abs(uv.x - sx));
		col *= 1.0 - 0.55 * dot(uv - 0.5, uv - 0.5);
	} else if (mode > 1.5 && mode < 2.5) {
		// Alkunauha: harmaa kehä, pyörivä sektori ja hiusristikko.
		vec2 p = (uv - 0.5) * vec2(2.32, 1.0);
		col = vec3(0.55);
		float a = atan(p.x, -p.y) / 6.2832 + 0.5;
		if (a < fract(t)) col = vec3(0.35);
		float r = length(p);
		col = mix(col, vec3(0.05), smoothstep(0.006, 0.0, abs(r - 0.38)) + smoothstep(0.006, 0.0, abs(r - 0.33)));
		col = mix(col, vec3(0.05), smoothstep(0.004, 0.0, abs(p.x)) + smoothstep(0.004, 0.0, abs(p.y)));
		col += (hash(uv * 300.0 + fr) - 0.5) * 0.1;
	} else if (mode > 2.5 && mode < 3.5) {
		col = vec3(0.98, 0.97, 0.93) * (0.8 + 0.2 * hash(vec2(fr, 2.0)));
		col -= 0.3 * smoothstep(0.003, 0.0, abs(uv.x - hash(vec2(floor(t * 9.0), 4.0))));
	} else if (mode > 3.5) {
		col = vec3(0.01);
	}
	// Vaihtomerkki: täytetty ympyrä ja tumma reuna oikeassa yläkulmassa.
	if (cue > 0.01 && mode > 0.5 && mode < 1.5) {
		vec2 q = (uv - vec2(0.88, 0.15)) * vec2(2.32, 1.0);
		float rr = length(q);
		col = mix(col, vec3(1.0, 0.98, 0.9), cue * smoothstep(0.09, 0.082, rr));
		col = mix(col, vec3(0.05), cue * smoothstep(0.004, 0.0, abs(rr - 0.092)));
	}
	ALBEDO = col;
}
"""
	return s
