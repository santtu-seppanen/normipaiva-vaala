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
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Walker := preload("res://scripts/player_walker.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Ravintola := preload("res://scripts/ravintola.gd")
const Osat := preload("res://scripts/elokuvasali.gd")

const HALF := Vector2(9.0, 7.0)
const SISA := HALF - Vector2(0.1, 0.1)  # seinien sisäpinta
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
const SEINA_X := BALC_X + 0.4  # seinä parven alla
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
	{"shirt": Color(0.3, 0.3, 0.33), "pants": Color(0.25, 0.25, 0.28), "hair": "Hair_SimpleParted", "old": true, "hair_color": Color(0.82, 0.82, 0.8), "height": 1.72, "belly": 0.5},
	{"model": "female", "shirt": Color(0.45, 0.2, 0.3), "pants": Color(0.2, 0.18, 0.22), "hair": "Hair_Buns", "old": true, "hair_color": Color(0.88, 0.87, 0.85), "height": 1.6},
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
	S.yhdista(self)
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
	_proj_snd.stream = Sfx.stream("projektori")
	_proj_snd.volume_db = -14.0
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

const VAS := Vector3(1, 0, 0)  # -X-seinällä oleva katsoo +X
const OIK := Vector3(-1, 0, 0)
const ETEEN := Vector3(0, 0, -1)
const RAPPAUS := Color(0.9, 0.82, 0.6)  # okra-kerma (talo ulkoa okra)
const PANEELI := Color(0.42, 0.26, 0.14)
const SAMETTI := Color(0.4, 0.035, 0.06)
const IKKUNAT := [-3.0, 1.0, 5.0]  # pimennysverhojen paikat -Z-seinällä
const OVI_X := 3.6
const NARIKKA := Vector2(0.4, 2.6)  # narikan luukku z-suunnassa


func _build_room() -> void:
	var sm := K.tapetti(RAPPAUS, RAPPAUS, RAPPAUS, 3, 0.3, 0.3, 1.32, PANEELI)
	sm.set_shader_parameter("paneeli_laji", 1)
	S.huone(self, SISA, WALL_H, K.lattia(6, Color(0.6, 0.4, 0.22), Color(0.72, 0.51, 0.3), 0.12), sm,
		{"etu": [[SISA.x + OVI_X - 1.0, SISA.x + OVI_X + 1.0, 0.0, S.ETU_H]]}, PANEELI.darkened(0.35))
	var vt := Vector2(-SISA.x, -SISA.y)
	var ot := Vector2(SISA.x, -SISA.y)
	var ve := Vector2(-SISA.x, SISA.y)
	var oe := Vector2(SISA.x, SISA.y)
	for q: Array in [[vt, ot], [ot, oe], [ve, vt]]:
		S.lista(self, q[0], q[1], 1.31, 0.06, 0.045, PANEELI.darkened(0.2))
	# Kattolista kolmena portaana ja hammasrivi.
	var e := S.Era.new()
	var kerma := RAPPAUS.lightened(0.25)
	for q: Array in [[0.0, 0.16, 0.14], [0.16, 0.1, 0.09], [0.26, 0.07, 0.05]]:
		var y: float = WALL_H - q[0] - q[1] / 2.0
		var d: float = q[2]
		e.laatikko(Vector3(SISA.x * 2.0, q[1], d), Vector3(0, y, -SISA.y + d / 2.0), kerma)
		for sx: float in [-1.0, 1.0]:
			e.laatikko(Vector3(d, q[1], SISA.y * 2.0), Vector3(sx * (SISA.x - d / 2.0), y, 0), kerma)
	for k in int(SISA.x * 2.0 / 0.2):
		e.laatikko(Vector3(0.09, 0.07, 0.05), Vector3(-SISA.x + 0.1 + k * 0.2, WALL_H - 0.21, -SISA.y + 0.115), kerma.darkened(0.04))
	# Pilasterit: jalusta, varsi (sama pinta kuin seinä) ja kapiteeli.
	for px: float in [-5.0, -1.0, 3.0]:
		S.pinta(self, Vector3(0.44, WALL_H - 0.3, 0.12), Vector3(px, (WALL_H - 0.3) / 2.0, -SISA.y + 0.06), sm)
		e.laatikko(Vector3(0.52, 0.12, 0.17), Vector3(px, WALL_H - 0.4, -SISA.y + 0.085), kerma)
		e.laatikko(Vector3(0.48, 0.05, 0.15), Vector3(px, WALL_H - 0.52, -SISA.y + 0.075), kerma.darkened(0.05))
		e.laatikko(Vector3(0.47, 0.025, 0.14), Vector3(px, WALL_H - 0.62, -SISA.y + 0.07), kerma)
		e.laatikko(Vector3(0.5, 0.2, 0.15), Vector3(px, 0.1, -SISA.y + 0.075), PANEELI.darkened(0.3))
		for ux: float in [-0.12, 0.0, 0.12]:
			e.laatikko(Vector3(0.035, WALL_H - 2.3, 0.006), Vector3(px + ux, (WALL_H - 0.7 + 1.5) / 2.0, -SISA.y + 0.122), RAPPAUS.darkened(0.14))
	e.valmis(self, "Listat")
	# Pimennysverhot tangossa, reunalauta ja patteri ikkunan alla.
	for wx: float in IKKUNAT:
		for sx: float in [-1.0, 1.0]:
			var v := Osat.verho(0.82, 2.95, SAMETTI.darkened(0.25), 1.7)
			v.position = Vector3(wx + sx * 0.39, 5.02, -SISA.y + 0.12)
			add_child(v)
		S.puu(self, Vector3(1.85, 0.2, 0.022), Vector3(wx, 5.06, -SISA.y + 0.22), PANEELI)
		S.puu(self, Vector3(1.9, 0.025, 0.25), Vector3(wx, 5.17, -SISA.y + 0.125), PANEELI.darkened(0.15))
		for sx: float in [-1.0, 1.0]:
			S.puu(self, Vector3(0.022, 0.2, 0.22), Vector3(wx + sx * 0.92, 5.06, -SISA.y + 0.11), PANEELI)
	S.aseta(self, K.patteri(1.3, true), Vector3(-3.0, 0.14, -SISA.y))
	# Seinävalaisimet pilastereissa
	for px: float in [-5.0, -1.0, 3.0]:
		S.aseta(self, K.seinalamppu(1), Vector3(px, 2.55, -SISA.y + 0.12))
	# Käytävämatto: tummanpunainen, reunaraidat ja messinkilistat päissä.
	var mx0 := STAGE_X + 0.35
	var mx1 := SEINA_X - 0.1
	S.laatikko(self, Vector3(mx1 - mx0, 0.012, 1.2), Vector3((mx0 + mx1) / 2.0, 0.006, 0), K.kangas(Color(0.4, 0.07, 0.09), 5))
	for sz: float in [-1.0, 1.0]:
		S.laatikko(self, Vector3(mx1 - mx0, 0.0135, 0.035), Vector3((mx0 + mx1) / 2.0, 0.0068, sz * 0.52), K.kangas(Color(0.74, 0.55, 0.26), 5))
	for x: float in [mx0, mx1]:
		S.laatikko(self, Vector3(0.05, 0.016, 1.22), Vector3(x, 0.008, 0), Ravintola.messinki())
	# Ulko-ovi matalassa etuseinässä, matto ja sammutin.
	S.aseta(self, S.etuovi(2.0, PANEELI, "ULOS"), Vector3(OVI_X, 0, SISA.y), ETEEN)
	S.aseta(self, S.kuramatto(Vector2(1.8, 1.0)), Vector3(OVI_X, 0, SISA.y - 0.62))
	S.aseta(self, S.sammutin(), Vector3(1.85, 0.66, -SISA.y))  # kyltti panelin listan (1,31 m) yläpuolelle
	# Katto: maalatut laudat ja palkit näkyvät vain alhaalta (kävelykamera katsoo katon läpi).
	Osat.alakatto(self, SISA * 2.0, Vector3(0, WALL_H, 0), K.lattia(2, Color(0.8, 0.74, 0.6), Color(0.72, 0.63, 0.46), 0.14))
	for k in 4:
		Osat.alakatto(self, Vector2(0.3, SISA.y * 2.0), Vector3(-6.0 + k * 3.6, WALL_H - 0.02, 0), K.puu(Color(0.44, 0.3, 0.17), 2))
	# Opaalipallot messinkivarsissa.
	for lp: Vector3 in [Vector3(-4.5, 5.4, -2.5), Vector3(-4.5, 5.4, 2.5), Vector3(0, 5.4, -2.5), Vector3(0, 5.4, 2.5), Vector3(3.5, 5.4, -3.5)]:  # kopin katseluaukon näkölinjan yläpuolella
		var globe := B.mesh(self, B.sphere(0.24, 18), lp, Color(1, 0.95, 0.85))
		globe.material_override = B.unshaded(Color(1.0, 0.93, 0.78))
		globe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		S.osa(self, B.cyl(0.075, 0.1, 0.06, 18), lp + Vector3(0, 0.235, 0), Ravintola.messinki())
		S.osa(self, B.cyl(0.009, 0.009, 0.3, 8), lp + Vector3(0, 0.41, 0), Ravintola.messinki())
		S.osa(self, B.cyl(0.03, 0.07, 0.05, 18), lp + Vector3(0, 0.57, 0), Ravintola.messinki())
		var l := OmniLight3D.new()
		l.position = lp + Vector3(0, -0.4, 0)
		l.omni_range = 8.0
		l.light_energy = 0.45
		l.set_meta("e", 0.45)
		l.light_color = Color(1.0, 0.9, 0.75)
		add_child(l)
		_hall_lights.append(l)


## Lava (tanssiorkesterin lava), sen edessä paneloitu etulevy ja jalkavalot, prosceniumkaari kullatuin listoin, esirippu kankaan takana
## ja sivuilla, kappa hapsuineen, kankaan teline ja kaiuttimet.
func _build_stage() -> void:
	var sw := HALF.y * 2.0 - 2.0
	var syv := STAGE_X + SISA.x
	var cx := (STAGE_X - SISA.x) / 2.0
	S.este(self, Vector3(syv, 0.8, sw), Vector3(cx, 0.4, 0))
	S.pinta(self, Vector3(syv, 0.05, sw + 0.06), Vector3(cx + 0.03, 0.775, 0), K.lattia(2, Color(0.3, 0.19, 0.11), Color(0.5, 0.35, 0.21), 0.14))
	S.puu(self, Vector3(0.05, 0.75, sw), Vector3(STAGE_X - 0.03, 0.375, 0), PANEELI)
	var e := S.Era.new()
	var kulta := Color(0.72, 0.54, 0.22)
	var n := 10
	for k in n:  # etulevyn peilit
		var z := -sw / 2.0 + (k + 0.5) * sw / n
		e.laatikko(Vector3(0.012, 0.42, sw / n - 0.2), Vector3(STAGE_X + 0.001, 0.4, z), PANEELI.lightened(0.09))
		for sz: float in [-1.0, 1.0]:
			e.laatikko(Vector3(0.02, 0.46, 0.022), Vector3(STAGE_X + 0.004, 0.4, z + sz * (sw / n / 2.0 - 0.09)), PANEELI.darkened(0.25))
		for sy: float in [-1.0, 1.0]:
			e.laatikko(Vector3(0.02, 0.022, sw / n - 0.16), Vector3(STAGE_X + 0.004, 0.4 + sy * 0.22, z), PANEELI.darkened(0.25))
	e.laatikko(Vector3(0.03, 0.09, sw), Vector3(STAGE_X + 0.01, 0.045, 0), PANEELI.darkened(0.4))
	e.laatikko(Vector3(0.05, 0.03, sw + 0.06), Vector3(STAGE_X + 0.04, 0.79, 0), kulta)
	for k in 9:  # jalkavalot lavan reunassa
		var z := -4.8 + k * 1.2
		e.laatikko(Vector3(0.12, 0.09, 0.22), Vector3(STAGE_X - 0.09, 0.845, z), Color(0.1, 0.1, 0.1), Vector3(0, 0, -14))
	# Portaat lavalle sivussa
	for k in 3:
		var h := 0.27 * (k + 1)
		var sx := STAGE_X + 0.75 - k * 0.3
		S.este(self, Vector3(0.3, h, 1.0), Vector3(sx, h / 2.0, -HALF.y + 1.6))
		S.puu(self, Vector3(0.34, 0.035, 1.04), Vector3(sx + 0.01, h - 0.0175, -HALF.y + 1.6), PANEELI.lightened(0.18))
		S.puu(self, Vector3(0.022, h - 0.03, 1.0), Vector3(sx + 0.14, (h - 0.03) / 2.0, -HALF.y + 1.6), PANEELI)
		e.laatikko(Vector3(0.018, 0.02, 1.04), Vector3(sx + 0.178, h - 0.01, -HALF.y + 1.6), kulta)
		for sz: float in [-1.0, 1.0]:
			S.puu(self, Vector3(0.3, h - 0.03, 0.025), Vector3(sx, (h - 0.03) / 2.0, -HALF.y + 1.6 + sz * 0.49), PANEELI.darkened(0.12))
	# Prosceniumkaari: uurretut pilarit, palkki ja kullatut listat.
	var pm := K.tapetti(RAPPAUS.darkened(0.04), RAPPAUS, RAPPAUS, 3, 0.3, 0.1)
	var ax := -HALF.x + 1.5
	for zs: float in [-1.0, 1.0]:
		var pz := zs * (sw / 2.0 + 0.1)
		S.pinta(self, Vector3(0.5, WALL_H - 1.0, 0.8), Vector3(ax, (WALL_H - 1.0) / 2.0, pz), pm)
		for k in 5:
			e.laatikko(Vector3(0.012, 3.4, 0.05), Vector3(ax + 0.251, 2.95, pz - 0.24 + k * 0.12), RAPPAUS.darkened(0.2))
		for q: Array in [[0.12, 0.24, 0.07], [1.15, 0.05, 0.04], [WALL_H - 1.12, 0.22, 0.06], [WALL_H - 1.28, 0.05, 0.035]]:
			e.laatikko(Vector3(0.5 + q[2] * 2.0, q[1], 0.8 + q[2] * 2.0), Vector3(ax, q[0], pz), RAPPAUS.lightened(0.2))
		e.laatikko(Vector3(0.58, 0.03, 0.88), Vector3(ax, WALL_H - 1.24, pz), kulta)
	S.pinta(self, Vector3(0.5, 1.0, sw + 1.4), Vector3(ax, WALL_H - 0.5, 0), pm)
	for y: float in [WALL_H - 0.97, WALL_H - 0.36]:
		e.laatikko(Vector3(0.05, 0.035, sw + 1.4), Vector3(ax + 0.27, y, 0), kulta)
	e.laatikko(Vector3(0.1, 0.09, sw + 1.4), Vector3(ax + 0.29, WALL_H - 0.3, 0), RAPPAUS.lightened(0.2))
	for k in int((sw + 1.2) / 0.5):  # rosetit palkissa, nimen molemmin puolin
		var z := -(sw + 1.2) / 2.0 + 0.3 + k * 0.5
		if absf(z) > 1.45:
			e.lierio(0.075, 0.09, 0.03, Vector3(ax + 0.262, WALL_H - 0.66, z), RAPPAUS.lightened(0.22), Vector3(0, 0, -90), 12)
			e.pallo(0.03, Vector3(ax + 0.28, WALL_H - 0.66, z), kulta)
	# Kankaan teline: musta kehys, jalat ja painot.
	var musta := Color(0.03, 0.03, 0.03)
	e.laatikko(Vector3(0.04, SCREEN_SIZE.y + 0.35, SCREEN_SIZE.x + 0.4), SCREEN_C + Vector3(-0.04, 0, 0), musta)
	for zs: float in [-1.0, 1.0]:
		var jz := zs * (SCREEN_SIZE.x / 2.0 + 0.1)
		e.laatikko(Vector3(0.06, SCREEN_C.y - 0.8, 0.06), Vector3(SCREEN_X - 0.1, (SCREEN_C.y + 0.8) / 2.0, jz), Color(0.1, 0.1, 0.1))
		e.laatikko(Vector3(0.7, 0.05, 0.06), Vector3(SCREEN_X - 0.1, 0.825, jz), Color(0.1, 0.1, 0.1))
	e.valmis(self, "Lavan osat")
	for k in 9:
		S.laatikko(self, Vector3(0.006, 0.055, 0.17), Vector3(STAGE_X - 0.152, 0.86, -4.8 + k * 1.2), K.hehku(Color(1.0, 0.75, 0.4), 0.7), Vector3(0, 0, -14))
	var q := QuadMesh.new()
	q.size = SCREEN_SIZE
	var kangas := MeshInstance3D.new()
	kangas.name = "Valkokangas"
	kangas.mesh = q
	kangas.position = SCREEN_C
	kangas.rotation.y = PI / 2.0  # kasvot +X (u kasvaa -Z:aan = katsojan oikealle)
	_screen_mat = ShaderMaterial.new()
	_screen_mat.shader = _screen_shader()
	kangas.material_override = _screen_mat
	add_child(kangas)
	# Esirippu: takaverho koko lavan leveydeltä ja kootut sivuverhot kankaan reunoilla, sidenauhat.
	S.aseta(self, Osat.verho(sw - 0.7, 4.7, SAMETTI.darkened(0.35), 3.0), Vector3(-SISA.x + 0.16, 5.5, 0), VAS)
	for zs: float in [-1.0, 1.0]:
		S.aseta(self, Osat.verho(1.75, 4.32, SAMETTI, 2.6), Vector3(SCREEN_X + 0.32, 5.14, zs * (SCREEN_SIZE.x / 2.0 + 1.08)), VAS)
		S.aseta(self, Ravintola.kaiutin(Vector3(0.7, 1.25, 0.5), false), Vector3(STAGE_X - 0.62, 0.8, zs * 5.0), Vector3(1, 0, -zs * 0.35).normalized())
	S.aseta(self, Osat.kappa(sw - 0.65, 0.72, 9, SAMETTI.lightened(0.05)), Vector3(ax + 0.02, WALL_H - 0.98, 0), VAS)
	S.aseta(self, Ravintola.neon("KINO SISU", Color(1.0, 0.82, 0.3), Vector2(2.5, 0.56), Color(1.0, 0.25, 0.2)), Vector3(ax + 0.255, WALL_H - 0.66, 0), VAS)


## Puiset riviistuimet kahdessa lohkossa: taivutettu vaneri ja valurautaiset sivukappaleet. Tyhjien paikkojen istuimet ovat nousseet
## ylös, paitsi pelaajan paikka. Selkä +X:n puolella (kasvot kohti kangasta -X). Törmäys rivilohkoittain.
func _build_chairs() -> void:
	var varatut := {Vector2i(MY_SEAT.x * 100 + MY_SEAT.y, 0): true}
	for a: Array in AUDIENCE:
		varatut[Vector2i(a[0] * 100 + a[1], a[2])] = true
	for c: Vector3i in COUPLE:
		varatut[Vector2i(c.x * 100 + c.y, c.z)] = true
	var paikat := []
	var ylhaalla := {}
	var rivit := []
	for blk in 2:
		for row in ROWS:
			for j in PER_ROW:
				if not varatut.has(Vector2i(blk * 100 + row, j)):
					ylhaalla[paikat.size()] = true
				paikat.append(_seat_pos(blk, row, j))
			var z0 := _seat_pos(blk, row, 0).z
			var z1 := _seat_pos(blk, row, PER_ROW - 1).z
			rivit.append([_seat_pos(blk, row, 0), _seat_pos(blk, row, PER_ROW - 1)])
			var body := StaticBody3D.new()
			body.position = Vector3(ROW_X0 + row * ROW_STEP + 0.02, 0.45, (z0 + z1) / 2.0)
			body.add_child(B.box_shape(Vector3(0.5, 0.9, absf(z1 - z0) + 0.5)))
			add_child(body)
			# Rivinumero käytävän puolella
			var l := S.teksti(self, str(row + 1), Vector3(ROW_X0 + row * ROW_STEP + 0.225, 0.8, z0 - signf(z0) * (SEAT_STEP / 2.0 + 0.022)), 40, Color(0.12, 0.08, 0.03))
			l.pixel_size = 0.001
			l.rotation.y = PI if z0 > 0.0 else 0.0
			S.osa(self, B.cyl(0.03, 0.03, 0.006, 16), Vector3(ROW_X0 + row * ROW_STEP + 0.225, 0.8, z0 - signf(z0) * (SEAT_STEP / 2.0 + 0.017)), Ravintola.messinki(), Vector3(90, 0, 0))
	Osat.puuistuimet(self, paikat, Vector3(-1, 0, 0), ylhaalla, rivit, SEAT_STEP, SEAT_Y)


func _seat_pos(blk: int, row: int, j: int) -> Vector3:
	var s := -1.0 if blk == 0 else 1.0
	return Vector3(ROW_X0 + row * ROW_STEP, SEAT_Y, s * (BLOCK_Z + j * SEAT_STEP))


## Istuttaa hahmon tuoliin p (istuimen yläpinta), kasvot kankaalle (-X), jalat lattialle.
func _seat(c: Node3D, p: Vector3) -> void:
	c.play("Sitting_Idle", 0.0)
	c.anim.advance(randf_range(0.0, 2.0))
	Pose.seat(c, Vector3(-1, 0, 0), p)
	Pose.feet_to_floor(c, 0.0, Vector3(-1, 0, 0))


## Parvi +X-päässä: lankkulattia pyöreiden pilarien varassa, sorvattu kaide, istuinrivit kopin sivuilla, parven alla seinä narikan
## luukkuineen ja portaat -Z-seinää pitkin.
func _build_balcony() -> void:
	var depth := SISA.x - BALC_X
	var puu := PANEELI
	S.pinta(self, Vector3(depth, 0.25, SISA.y * 2.0), Vector3(BALC_X + depth / 2.0, BALC_Y - 0.125, 0), K.lattia(6, Color(0.46, 0.31, 0.18), Color(0.56, 0.4, 0.24), 0.14))
	S.puu(self, Vector3(0.08, 0.34, SISA.y * 2.0), Vector3(BALC_X, BALC_Y - 0.17, 0), puu)
	var e := S.Era.new()
	var kerma := RAPPAUS.lightened(0.2)
	for y: float in [BALC_Y - 0.33, BALC_Y - 0.02]:
		e.laatikko(Vector3(0.12, 0.045, SISA.y * 2.0), Vector3(BALC_X, y, 0), puu.darkened(0.3))
	for zc: float in [-5.0, -2.0, 2.0, 5.0]:  # pilarit
		var px := BALC_X + 0.15
		S.este(self, Vector3(0.25, BALC_Y, 0.25), Vector3(px, BALC_Y / 2.0, zc))
		e.lierio(0.095, 0.115, BALC_Y - 0.5, Vector3(px, (BALC_Y - 0.25) / 2.0, zc), kerma, Vector3.ZERO, 20)
		e.laatikko(Vector3(0.3, 0.08, 0.3), Vector3(px, 0.04, zc), kerma.darkened(0.1))
		e.lierio(0.12, 0.14, 0.07, Vector3(px, 0.115, zc), kerma, Vector3.ZERO, 20)
		e.lierio(0.145, 0.1, 0.1, Vector3(px, BALC_Y - 0.37, zc), kerma, Vector3.ZERO, 20)
		e.laatikko(Vector3(0.3, 0.07, 0.3), Vector3(px, BALC_Y - 0.285, zc), kerma)
	# Kaide: paneeli, sorvatut pinnat ja leveä käsijohde.
	S.puu(self, Vector3(0.13, 0.055, SISA.y * 2.0), Vector3(BALC_X + 0.05, BALC_Y + 0.95, 0), puu.lightened(0.08))
	S.puu(self, Vector3(0.04, 0.46, SISA.y * 2.0), Vector3(BALC_X + 0.05, BALC_Y + 0.23, 0), puu.darkened(0.05))
	S.puu(self, Vector3(0.09, 0.035, SISA.y * 2.0), Vector3(BALC_X + 0.05, BALC_Y + 0.475, 0), puu.darkened(0.15))
	for k in 12:
		var z := -SISA.y + (k + 0.5) * SISA.y * 2.0 / 12.0
		e.laatikko(Vector3(0.012, 0.28, 0.86), Vector3(BALC_X + 0.026, BALC_Y + 0.23, z), puu.lightened(0.07))
	var pinna := S.Era.new()
	for q: Array in [[0.0, 0.05, 0.016], [0.05, 0.03, 0.011], [0.08, 0.13, 0.019], [0.21, 0.03, 0.01], [0.24, 0.1, 0.015], [0.34, 0.03, 0.01], [0.37, 0.07, 0.016]]:
		pinna.lierio(q[2], q[2], q[1], Vector3(0, q[0] + q[1] / 2.0, 0), puu.lightened(0.1), Vector3.ZERO, 8)
	var pt := []
	for k in int(SISA.y * 2.0 / 0.17):
		pt.append(Transform3D(Basis.IDENTITY, Vector3(BALC_X + 0.05, BALC_Y + 0.485, -SISA.y + 0.08 + k * 0.17)))
	var pinna_mesh := pinna.b.commit()
	Osat.monta(self, pinna_mesh, B.vcol_srgb_mat(), pt, "Kaiteen pinnat")
	# Istuinrivit parvella kopin molemmin puolin
	var paikat := []
	var ylh := {}
	var rivit := []
	for px: float in [7.25, 8.2]:
		for a: Array in [[2.25, 7], [-5.55, 6]]:
			for j: int in a[1]:
				ylh[paikat.size()] = true
				paikat.append(Vector3(px, BALC_Y + SEAT_Y, a[0] + j * SEAT_STEP))
			rivit.append([Vector3(px, BALC_Y + SEAT_Y, a[0]), Vector3(px, BALC_Y + SEAT_Y, a[0] + (a[1] - 1) * SEAT_STEP)])
	Osat.puuistuimet(self, paikat, Vector3(-1, 0, 0), ylh, rivit, SEAT_STEP, SEAT_Y)
	# Seinä parven alla: narikan luukku, ovi, julisteet ja kello.
	var sm := K.tapetti(RAPPAUS.darkened(0.08), RAPPAUS, RAPPAUS, 3, 0.3, 0.3, 1.32, PANEELI)
	sm.set_shader_parameter("paneeli_laji", 1)
	var u := func(z: float) -> float: return z + SISA.y
	S.seina(self, Vector2(SEINA_X, -SISA.y), Vector2(SEINA_X, SISA.y), BALC_Y - 0.25, sm, [[u.call(NARIKKA.x), u.call(NARIKKA.y), 1.0, 2.15], [u.call(3.05), u.call(3.95), 0.0, 2.1]])
	S.lista(self, Vector2(SEINA_X, -SISA.y), Vector2(SEINA_X, SISA.y), 0.0, 0.1, 0.018, PANEELI.darkened(0.35), [[u.call(2.95), u.call(4.05)]])
	S.lista(self, Vector2(SEINA_X, -SISA.y), Vector2(SEINA_X, SISA.y), 1.31, 0.06, 0.045, PANEELI.darkened(0.2), [[u.call(NARIKKA.x - 0.08), u.call(4.05)]])
	S.aseta(self, S.ovi(0.9, 2.1, 1, PANEELI.lightened(0.1), PANEELI.darkened(0.15), {"maalattu": false}), Vector3(SEINA_X, 0, 3.5), OIK)
	var nz := (NARIKKA.x + NARIKKA.y) / 2.0
	var nl := NARIKKA.y - NARIKKA.x
	S.puu(self, Vector3(0.42, 0.04, nl + 0.16), Vector3(SEINA_X + 0.0, 1.02, nz), puu.lightened(0.14))
	for sz: float in [-1.0, 1.0]:
		S.puu(self, Vector3(0.18, 1.2, 0.07), Vector3(SEINA_X + 0.06, 1.58, nz + sz * (nl / 2.0 + 0.03)), puu)
	S.puu(self, Vector3(0.18, 0.08, nl + 0.2), Vector3(SEINA_X + 0.06, 2.18, nz), puu)
	S.valo(self, Vector3(SEINA_X + 0.8, 2.2, nz), Color(1.0, 0.85, 0.6), 0.5, 2.4)
	for q: Array in [[0.7, Color(0.24, 0.24, 0.27)], [1.25, Color(0.42, 0.3, 0.18)], [1.8, Color(0.33, 0.12, 0.14)], [2.35, Color(0.2, 0.3, 0.24)]]:  # takit luukun takana
		S.aseta(self, K.naulakko(3, q[1]), Vector3(SEINA_X + 1.3, 1.95, q[0]), OIK)
	S.laatikko(self, Vector3(0.05, 2.6, 3.4), Vector3(SEINA_X + 1.33, 1.35, nz), K.emali(Color(0.62, 0.55, 0.4)))
	var lappu := B.sign_plate(self, "NARIKKA", Color(0.95, 0.92, 0.85), Color(0.2, 0.15, 0.1), 0.16, 26, Color(0.2, 0.15, 0.1), "funkis", {"laji": Kyltit.EMALI})
	lappu.position = Vector3(SEINA_X - 0.02, 2.4, nz)
	lappu.rotation.y = -PI / 2.0
	for q: Array in [["KOVA KUUMA\nKAUPUNKI", 3, -1.2, "ESITYKSESSÄ"], ["TALON\nHILJAISUUS", 2, -2.5, "TULOSSA"], ["TERÄSNYRKKI III", 4, -3.45, "TULOSSA"]]:
		S.aseta(self, Osat.juliste(q[0], q[1], Vector2(0.62, 0.9), q[3], Ravintola.messinki()), Vector3(SEINA_X, 1.95, q[2]), OIK)
	S.aseta(self, S.poistumiskyltti(), Vector3(SEINA_X, 2.42, 3.5), OIK)
	S.aseta(self, S.kello(0.17, 18.0 * 60.0 + 52.0), Vector3(SEINA_X, 2.25, -0.3), OIK)
	S.aseta(self, S.rimapenkki(1.3, PANEELI.lightened(0.1)), Vector3(SEINA_X - 0.3, 0, 6.0), OIK)
	# Portaat -Z-seinää pitkin lattialta parvelle (12 askelmaa): reisilankut, askelmat, nousut ja sorvatut pinnat.
	var n := 12
	var run := (BALC_X - 2.3) / float(n)
	var pz := -HALF.y + 0.6
	var askel := []
	var nousu := []
	for k in n:
		var h := BALC_Y * float(k + 1) / float(n)
		askel.append(Transform3D(Basis.IDENTITY, Vector3(2.3 + (k + 0.5) * run - 0.012, h - 0.02, pz)))
		nousu.append(Transform3D(Basis.IDENTITY, Vector3(2.3 + k * run + 0.011, h - 0.02 - BALC_Y / n / 2.0, pz)))
		e.laatikko(Vector3(0.02, 0.018, 0.92), Vector3(2.3 + k * run - 0.018, h - 0.009, pz), Color(0.6, 0.46, 0.2))
	Osat.monta(self, B.boxm(Vector3(run + 0.025, 0.04, 0.9)), K.puu(puu.lightened(0.16), 2, 0.5), askel, "Askelmat")
	Osat.monta(self, B.boxm(Vector3(0.022, BALC_Y / n, 0.88)), K.puu(puu.darkened(0.08), 2, 0.55), nousu, "Nousut")
	var kulma := atan2(BALC_Y, BALC_X - 2.3)
	var pit := Vector2(BALC_Y, BALC_X - 2.3).length()
	for sz: float in [-1.0, 1.0]:
		S.puu(self, Vector3(pit + 0.1, 0.32, 0.04), Vector3((2.3 + BALC_X) / 2.0 + 0.05, BALC_Y / 2.0 - 0.06, pz + sz * 0.46), puu, Vector3(0, 0, rad_to_deg(kulma)))
	var pp := []
	for k in n:
		var x := 2.3 + (k + 0.5) * run
		pp.append(Transform3D(Basis.from_scale(Vector3(1.1, 2.0, 1.1)), Vector3(x, BALC_Y * (k + 1) / n, pz + 0.43)))
	Osat.monta(self, pinna_mesh, B.vcol_srgb_mat(), pp, "Porraspinnat")
	S.puu(self, Vector3(pit + 0.15, 0.05, 0.075), Vector3((2.3 + BALC_X) / 2.0, BALC_Y / 2.0 + 1.02, pz + 0.43), puu.lightened(0.08), Vector3(0, 0, rad_to_deg(kulma)))
	S.puu(self, Vector3(0.1, 1.15, 0.1), Vector3(2.24, 0.575, pz + 0.43), puu)
	e.pallo(0.062, Vector3(2.24, 1.2, pz + 0.43), puu.lightened(0.1))
	e.laatikko(Vector3(0.13, 0.03, 0.13), Vector3(2.24, 1.145, pz + 0.43), puu.darkened(0.2))
	e.valmis(self, "Parven osat")
	var stair_body := StaticBody3D.new()
	stair_body.position = Vector3((2.3 + BALC_X) / 2.0, 0.5, pz)
	stair_body.add_child(B.box_shape(Vector3(BALC_X - 2.3, 1.0, 0.9)))
	add_child(stair_body)


## Projektorikoppi parven keskellä: rapatut seinät, etuseinässä kaksi projektoriaukkoa ja niiden välissä
## katseluaukko. Sisällä kaksi 35 mm projektoria jalustoillaan (A = +Z, B = -Z), katseluaukon ympärillä kello, ohjelappu, vaihtokytkimet ja
## filmipurkit, takaseinällä kelaushylly. Valokeilat aukoista kankaalle.
func _build_booth() -> void:
	var bw := 3.2  # kopin leveys z-suunnassa
	var bh := 2.6
	var y0 := BALC_Y
	var wm := K.tapetti(Color(0.76, 0.73, 0.62), RAPPAUS, RAPPAUS, 3, 0.3, 0.25)
	var fx := BOOTH_X
	var hole_y0 := PORT_Y - 0.25
	var hole_y1 := PORT_Y + 0.25
	S.pinta(self, Vector3(0.15, hole_y0 - y0, bw), Vector3(fx, (hole_y0 + y0) / 2.0, 0), wm)
	S.pinta(self, Vector3(0.15, y0 + bh - hole_y1, bw), Vector3(fx, (hole_y1 + y0 + bh) / 2.0, 0), wm)
	# Aukot: B (z -PORT_Z, 0,3 leveä), katseluaukko (z 0, 1,0 leveä), A (z +PORT_Z).
	for c: Array in [[-bw / 2.0, -PORT_Z - 0.15], [-PORT_Z + 0.15, -0.5], [0.5, PORT_Z - 0.15], [PORT_Z + 0.15, bw / 2.0]]:
		S.pinta(self, Vector3(0.15, hole_y1 - hole_y0, c[1] - c[0]), Vector3(fx, PORT_Y, (c[0] + c[1]) / 2.0), wm)
	S.laatikko(self, Vector3(0.008, 0.5, 1.0), Vector3(fx, PORT_Y, 0), K.lasi(Color(0.6, 0.7, 0.8), 0.1))
	var e := S.Era.new()
	var rauta := Color(0.2, 0.22, 0.22)
	for q: Array in [[0.0, 1.0], [PORT_Z, 0.3], [-PORT_Z, 0.3]]:  # aukkojen karmit molemmin puolin seinää
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				e.laatikko(Vector3(0.02, 0.035, q[1] + 0.07), Vector3(fx + sx * 0.08, PORT_Y + sy * 0.262, q[0]), rauta)
			for sz: float in [-1.0, 1.0]:
				e.laatikko(Vector3(0.02, 0.5, 0.03), Vector3(fx + sx * 0.08, PORT_Y, q[0] + sz * (q[1] / 2.0 + 0.01)), rauta)
	# Paloluukkujen kiskot saliin päin
	for q: float in [PORT_Z, -PORT_Z]:
		e.laatikko(Vector3(0.012, 0.3, 0.32), Vector3(fx - 0.095, PORT_Y + 0.44, q), Color(0.3, 0.32, 0.31))
		e.laatikko(Vector3(0.02, 0.02, 0.1), Vector3(fx - 0.105, PORT_Y + 0.33, q), Color(0.6, 0.6, 0.58))
	for zs: float in [-1.0, 1.0]:
		S.pinta(self, Vector3(HALF.x - fx, bh, 0.12), Vector3((fx + HALF.x) / 2.0, y0 + bh / 2.0, zs * bw / 2.0), wm)
	S.laatikko(self, Vector3(HALF.x - fx + 0.2, 0.08, bw + 0.24), Vector3((fx + HALF.x) / 2.0, y0 + bh + 0.04, 0), B.mat(Color(0.5, 0.46, 0.36)))
	S.pinta(self, Vector3(HALF.x - fx, 0.02, bw - 0.12), Vector3((fx + HALF.x) / 2.0, y0 + 0.012, 0), K.lattia(0, Color(0.27, 0.3, 0.28), Color(0.34, 0.36, 0.33), 0.5))
	var bulb := B.mesh(self, B.sphere(0.05, 12), Vector3(HALF.x - 0.8, y0 + bh - 0.2, 0), Color(1, 0.9, 0.7))
	bulb.material_override = B.unshaded(Color(1.0, 0.9, 0.7))
	S.osa(self, B.cyl(0.02, 0.028, 0.12, 12), Vector3(HALF.x - 0.8, y0 + bh - 0.09, 0), K.emali(Color(0.1, 0.1, 0.1)))
	S.valo(self, Vector3(HALF.x - 0.9, y0 + bh - 0.35, 0), Color(1.0, 0.85, 0.6), 0.55, 3.5)
	var ks := B.sign_plate(self, "KONEHUONE\nASIATTOMILTA PÄÄSY KIELLETTY", Color(0.95, 0.92, 0.85), Color(0.6, 0.1, 0.1), 0.14,
			22, Color(0.6, 0.1, 0.1), "virallinen", {"laji": Kyltit.EMALI, "otsikko": true})
	ks.position = Vector3(fx - 0.09, y0 + bh - 0.35, 0)
	ks.rotation.y = -PI / 2.0
	# Kopin etuseinä sisältä: vaihtokytkimet, kello, ohjelappu, sulaketaulu ja johtoputket.
	e.laatikko(Vector3(0.05, 0.18, 0.4), Vector3(fx + 0.1, PORT_Y - 0.42, 0), Color(0.22, 0.26, 0.24))
	e.laatikko(Vector3(0.006, 0.14, 0.36), Vector3(fx + 0.127, PORT_Y - 0.42, 0), Color(0.3, 0.35, 0.32))
	for k in 2:
		e.lierio(0.036, 0.036, 0.006, Vector3(fx + 0.132, PORT_Y - 0.42, (k - 0.5) * 0.18), Color(0.7, 0.7, 0.68), Vector3(0, 0, 90), 16)
		e.laatikko(Vector3(0.002, 0.018, 0.05), Vector3(fx + 0.131, PORT_Y - 0.36, (k - 0.5) * 0.18), Color(0.93, 0.9, 0.78))
	e.lierio(0.011, 0.011, 0.9, Vector3(fx + 0.09, PORT_Y - 0.95, 0.1), Color(0.55, 0.55, 0.53), Vector3.ZERO, 8)
	e.laatikko(Vector3(0.09, 0.3, 0.24), Vector3(fx + 0.12, PORT_Y + 0.5, 1.28), Color(0.3, 0.33, 0.31))
	for k in 6:
		e.lierio(0.017, 0.017, 0.03, Vector3(fx + 0.17, PORT_Y + 0.56 - float(k / 3) * 0.11, 1.21 + (k % 3) * 0.07), Color(0.92, 0.9, 0.85), Vector3(0, 0, 90), 12)
	e.laatikko(Vector3(0.003, 0.2, 0.15), Vector3(fx + 0.078, PORT_Y + 0.42, -0.36), Color(0.93, 0.9, 0.8))
	for k in 8:
		e.laatikko(Vector3(0.002, 0.005, 0.11 - (k % 3) * 0.02), Vector3(fx + 0.0805, PORT_Y + 0.485 - k * 0.018, -0.36 + (k % 3) * 0.01), Color(0.25, 0.25, 0.3))
	e.valmis(self, "Kopin osat")
	S.aseta(self, S.kello(0.085, 18.0 * 60.0 + 52.0), Vector3(fx + 0.076, PORT_Y + 0.42, 0.02), VAS)
	for k in 2:
		var btn := B.mesh(self, B.cyl(0.025, 0.025, 0.03, 16), Vector3(fx + 0.147, PORT_Y - 0.42, (k - 0.5) * 0.18), Color(0.7, 0.1, 0.1) if k == 0 else Color(0.1, 0.5, 0.15), Vector3(0, 0, 90))
		btn.name = "nappi_%d" % k
		btn.set_meta("liikkuu", true)
	# Takaseinän hylly: kelauslaite, kelat ja filmipurkit.
	S.puu(self, Vector3(0.34, 0.035, 1.6), Vector3(SISA.x - 0.18, y0 + 0.9, 0), PANEELI.lightened(0.1))
	for sz: float in [-1.0, 1.0]:
		S.puu(self, Vector3(0.3, 0.88, 0.04), Vector3(SISA.x - 0.18, y0 + 0.44, sz * 0.74), PANEELI)
	for q: Array in [[5, 0.5, 1], [3, -0.55, 2]]:
		S.aseta(self, Osat.filmipurkit(q[0], 0.16, q[2]), Vector3(SISA.x - 0.18, y0 + 0.918, q[1]), OIK)
	S.aseta(self, Osat.filmipurkit(4, 0.18, 7), Vector3(fx + 0.32, y0 + 0.02, 0.05), VAS)
	for i in 2:
		_projector(i, Vector3(fx + 0.62, y0, (1.0 if i == 0 else -1.0) * PORT_Z))


## 35 mm projektori: valurautainen jalusta, koneisto luukkuineen, hammasrattaat ja filmirata kopin keskelle päin, objektiivi aukkoon,
## lamppukotelo jäähdytysrivoin ja hormeineen, ylä- ja alakelakotelo filmeineen.
func _projector(i: int, base: Vector3) -> void:
	var cast := Color(0.25, 0.32, 0.29)  # valurauta, vihertävä vasaralakka
	var dark := Color(0.09, 0.09, 0.1)
	var side := -1.0 if i == 0 else 1.0  # kopin keskelle päin: A (+Z) -> -Z
	var lens_y := PORT_Y
	var head := Vector3(base.x, lens_y, base.z)
	var v := S.Era.new()  # maalattu valurauta
	var m := S.Era.new()  # muut osat verteksivärein
	# Jalusta: laatta, säätöruuvit, kapeneva pylväs ja poikkipalkki lampulle.
	v.laatikko(Vector3(0.95, 0.06, 0.46), base + Vector3(0.18, 0.05, 0), cast)
	for q: Vector2 in [Vector2(-0.24, 0.19), Vector2(-0.24, -0.19), Vector2(0.6, 0.19), Vector2(0.6, -0.19)]:
		m.lierio(0.03, 0.036, 0.04, base + Vector3(q.x, 0.02, q.y), dark, Vector3.ZERO, 12)
		m.lierio(0.014, 0.014, 0.05, base + Vector3(q.x, 0.095, q.y), Color(0.65, 0.65, 0.63), Vector3.ZERO, 6)
	var ph := lens_y - base.y - 0.36
	v.lierio(0.12, 0.17, ph, base + Vector3(0.1, ph / 2.0 + 0.08, 0), cast, Vector3.ZERO, 20)
	v.laatikko(Vector3(0.86, 0.07, 0.22), Vector3(base.x + 0.24, lens_y - 0.3, base.z), cast)
	v.laatikko(Vector3(0.3, 0.16, 0.2), base + Vector3(0.1, 0.55, 0), cast)
	# Koneisto: kotelo, kansi, luukku ikkunoineen ja saranat (koppiin päin).
	v.laatikko(Vector3(0.36, 0.5, 0.2), head + Vector3(0, -0.02, -side * 0.03), cast)
	v.laatikko(Vector3(0.38, 0.03, 0.27), head + Vector3(0, 0.24, 0), cast)
	v.laatikko(Vector3(0.38, 0.03, 0.27), head + Vector3(0, -0.28, 0), cast)
	v.laatikko(Vector3(0.02, 0.5, 0.05), head + Vector3(-0.17, -0.02, side * 0.095), cast)
	v.laatikko(Vector3(0.02, 0.5, 0.05), head + Vector3(0.17, -0.02, side * 0.095), cast)
	m.laatikko(Vector3(0.32, 0.46, 0.004), head + Vector3(0, -0.02, side * 0.072), Color(0.62, 0.62, 0.56))
	m.laatikko(Vector3(0.05, 0.19, 0.03), head + Vector3(-0.075, 0.0, side * 0.088), Color(0.75, 0.75, 0.73))  # filmiportti
	m.laatikko(Vector3(0.012, 0.21, 0.04), head + Vector3(-0.045, 0.0, side * 0.09), dark)
	for q: Vector2 in [Vector2(-0.12, 0.17), Vector2(0.1, 0.02), Vector2(-0.12, -0.2), Vector2(0.11, -0.2)]:  # ohjausrullat
		m.lierio(0.016, 0.016, 0.034, head + Vector3(q.x, q.y, side * 0.092), Color(0.78, 0.78, 0.76), Vector3(90, 0, 0), 12)
	for q: Vector2 in [Vector2(0.14, 0.18), Vector2(0.14, -0.08)]:  # luukun saranat ja salpa
		m.lierio(0.009, 0.009, 0.05, head + Vector3(q.x + 0.046, q.y, side * 0.09), Color(0.7, 0.7, 0.68), Vector3.ZERO, 8)
	# Filmi ylhäältä koneiston läpi alas
	var f := Color(0.15, 0.09, 0.06)
	var rata := [Vector2(0.03, 0.3), Vector2(-0.01, 0.17), Vector2(-0.06, 0.12), Vector2(-0.085, 0.07), Vector2(-0.085, -0.09), Vector2(-0.03, -0.13), Vector2(0.03, -0.17), Vector2(-0.02, -0.32)]
	for k in rata.size() - 1:
		var a := Vector3(rata[k].x, rata[k].y, side * 0.092)
		var b := Vector3(rata[k + 1].x, rata[k + 1].y, side * 0.092)
		var d := b - a
		m.laatikko(Vector3(d.length() + 0.004, 0.0015, 0.03), head + (a + b) / 2.0, f, Vector3(0, 0, rad_to_deg(atan2(d.y, d.x))))
	# Objektiivi: putki, säätörenkaat ja etulinssi aukon läpi
	m.lierio(0.055, 0.055, 0.4, Vector3(BOOTH_X - 0.02, lens_y, base.z), dark, Vector3(0, 0, 90), 24)
	for q: Array in [[-0.2, 0.062, 0.03], [0.02, 0.065, 0.05], [0.14, 0.072, 0.06]]:
		m.lierio(q[1], q[1], q[2], Vector3(BOOTH_X + q[0], lens_y, base.z), Color(0.7, 0.68, 0.6) if q[2] < 0.04 else Color(0.18, 0.18, 0.19), Vector3(0, 0, 90), 24)
	var lglass := B.mesh(self, B.cyl(0.045, 0.045, 0.01, 20), Vector3(BOOTH_X - 0.222, lens_y, base.z), Color(0.8, 0.85, 1.0), Vector3(0, 0, 90))
	lglass.material_override = B.unshaded(Color(0.6, 0.65, 0.75))
	# Näkyvät hammasrattaat (pyörivät moottorin käydessä)
	var gears: Array = []
	for g in 2:
		var gear := Node3D.new()
		gear.position = head + Vector3(-0.01 + g * 0.04, 0.12 - g * 0.24, side * 0.1)
		gear.rotation_degrees.x = 90.0
		gear.set_meta("liikkuu", true)
		add_child(gear)
		var ge := S.Era.new()
		ge.lierio(0.042, 0.042, 0.03, Vector3.ZERO, Color(0.72, 0.72, 0.74), Vector3.ZERO, 20)
		ge.lierio(0.03, 0.03, 0.034, Vector3.ZERO, Color(0.35, 0.35, 0.37), Vector3.ZERO, 20)
		ge.lierio(0.01, 0.01, 0.05, Vector3.ZERO, Color(0.8, 0.8, 0.8), Vector3.ZERO, 8)
		for s in 12:
			var a := TAU * s / 12.0
			ge.laatikko(Vector3(0.012, 0.005, 0.006), Vector3(cos(a) * 0.045, 0.01, -sin(a) * 0.045), Color(0.8, 0.8, 0.82), Vector3(0, rad_to_deg(a), 0))
		for s in 3:
			ge.laatikko(Vector3(0.056, 0.036, 0.007), Vector3.ZERO, Color(0.72, 0.72, 0.74), Vector3(0, s * 60.0, 0))
		ge.valmis(gear)
		gears.append(gear)
	_sprockets.append(gears)
	# Moottori ja käsipyörä
	m.lierio(0.075, 0.075, 0.2, head + Vector3(0.12, -0.42, side * 0.04), Color(0.2, 0.22, 0.22), Vector3(0, 0, 90), 20)
	S.osa(self, Osat.rengas(0.05, 0.068, 0.014), head + Vector3(0.235, -0.12, side * 0.14), K.kromi(), Vector3(90, 0, 0))
	m.laatikko(Vector3(0.11, 0.012, 0.01), head + Vector3(0.235, -0.12, side * 0.14), Color(0.75, 0.75, 0.73))
	# Lamppukotelo: lieriö, jäähdytysrivat, luukku, ikkuna ja hormi kattoon
	var lamp := head + Vector3(0.5, 0.05, 0)
	v.lierio(0.19, 0.19, 0.6, lamp, cast, Vector3.ZERO, 28)
	for k in 5:
		v.lierio(0.203, 0.203, 0.012, lamp + Vector3(0, 0.16 + k * 0.03, 0), cast, Vector3.ZERO, 28)
	v.lierio(0.21, 0.21, 0.03, lamp + Vector3(0, -0.3, 0), cast, Vector3.ZERO, 28)
	v.lierio(0.1, 0.2, 0.09, lamp + Vector3(0, 0.345, 0), cast, Vector3.ZERO, 28)
	m.lierio(0.07, 0.07, BALC_Y + 2.6 - lamp.y - 0.38, Vector3(lamp.x, (lamp.y + 0.38 + BALC_Y + 2.6) / 2.0, lamp.z), Color(0.55, 0.56, 0.56), Vector3.ZERO, 16)
	m.lierio(0.077, 0.077, 0.02, Vector3(lamp.x, lamp.y + 0.6, lamp.z), Color(0.42, 0.43, 0.43), Vector3.ZERO, 16)
	m.laatikko(Vector3(0.16, 0.14, 0.014), lamp + Vector3(-0.02, 0.05, side * 0.188), dark)
	m.laatikko(Vector3(0.03, 0.012, 0.05), lamp + Vector3(0.1, -0.12, side * 0.2), Color(0.75, 0.75, 0.73))
	var glow := B.mesh(self, B.boxm(Vector3(0.12, 0.1, 0.012)), lamp + Vector3(-0.02, 0.05, side * 0.194), Color(0.3, 0.22, 0.15))
	glow.set_meta("liikkuu", true)
	_lamp_glow.append(glow)
	# Ylä- ja alakelakotelo: pyöreä kotelo, reunus, luukku ikkunoineen, joista filmi näkyy
	for up: float in [1.0, -1.0]:
		var mc := head + Vector3(0.05 if up > 0 else -0.05, up * 0.62 - (0.0 if up > 0 else 0.05), 0)
		v.lierio(0.34, 0.34, 0.12, mc, cast, Vector3(90, 0, 0), 36)
		v.lierio(0.355, 0.355, 0.018, mc + Vector3(0, 0, side * 0.055), cast, Vector3(90, 0, 0), 36)
		v.laatikko(Vector3(0.09, 0.12, 0.1), mc + Vector3(-0.02 if up > 0 else 0.03, -up * 0.35, 0), cast)
		for k in 3:
			var a := TAU * (k / 3.0 + 0.08)
			var c := mc + Vector3(cos(a) * 0.19, sin(a) * 0.19, side * 0.0605)
			m.lierio(0.07, 0.07, 0.006, c, Color(0.62, 0.62, 0.6), Vector3(90, 0, 0), 20)
			m.lierio(0.06, 0.06, 0.009, c, f.lightened(0.05), Vector3(90, 0, 0), 20)
		m.lierio(0.035, 0.035, 0.03, mc + Vector3(0, 0, side * 0.07), dark, Vector3(90, 0, 0), 16)
		m.laatikko(Vector3(0.05, 0.02, 0.02), mc + Vector3(0.335, 0, side * 0.07), Color(0.75, 0.75, 0.73))
	v.valmis(self, "Projektorin runko", K.emali(cast))
	m.valmis(self, "Projektorin osat")
	var run := B.mesh(self, B.sphere(0.02, 12), head + Vector3(0.1, 0.2, side * 0.09), Color(0.25, 0.18, 0.1))
	run.set_meta("liikkuu", true)
	_run_lamps.append(run)
	var tag := S.laatikko(self, Vector3(0.07, 0.07, 0.006), head + Vector3(0.0, -0.32, side * 0.125), K.emali(Color(0.95, 0.92, 0.85)))
	var tl := S.teksti(tag, "A" if i == 0 else "B", Vector3(0, 0, side * 0.004), 60, Color(0.1, 0.1, 0.1))
	tl.pixel_size = 0.0009
	tl.rotation.y = PI if side < 0.0 else 0.0
	_beams.append(Osat.keila(self, Vector3(BOOTH_X - 0.24, lens_y, base.z), SCREEN_C, 1.5, 0.035))


## Lippuluukku oven vieressä (tiski, kassakone, lippurullat, kello ja hinnasto) ja kahvio -Z-seinällä.
func _build_lobby() -> void:
	var tc := Vector3(0.4, 0, 6.15)
	S.aseta(self, Ravintola.tiski(1.85, 0.62, 0.925, PANEELI, PANEELI.darkened(0.35), false), tc, ETEEN)
	S.aseta(self, S.kassakone(Color(0.72, 0.7, 0.62)), tc + Vector3(-0.5, 0.98, 0.02), Vector3(0, 0, 1))
	var e := S.Era.new()
	for q: Array in [[0.2, Color(0.93, 0.5, 0.25)], [0.4, Color(0.55, 0.75, 0.5)]]:  # lippurullat telineessä
		var rp := tc + Vector3(q[0], 1.06, 0.0)
		e.lierio(0.065, 0.065, 0.04, rp, q[1], Vector3(0, 0, 90), 24)
		e.lierio(0.018, 0.018, 0.044, rp, Color(0.85, 0.8, 0.68), Vector3(0, 0, 90), 12)
		e.laatikko(Vector3(0.038, 0.0025, 0.16), rp + Vector3(0, -0.0635, 0.09), q[1])
		for s: float in [-1.0, 1.0]:
			e.laatikko(Vector3(0.006, 0.09, 0.03), rp + Vector3(s * 0.027, -0.035, 0), Color(0.25, 0.26, 0.27))
		e.laatikko(Vector3(0.07, 0.008, 0.13), rp + Vector3(0, -0.076, 0), Color(0.25, 0.26, 0.27))
	e.laatikko(Vector3(0.28, 0.07, 0.2), tc + Vector3(0.02 - 0.12, 1.015, 0.12), Color(0.16, 0.3, 0.24))  # rahalipas
	e.laatikko(Vector3(0.09, 0.012, 0.02), tc + Vector3(-0.1, 1.056, 0.12), Color(0.75, 0.75, 0.72))
	for k in 6:  # ohjelmalehtiset tiskillä
		e.laatikko(Vector3(0.12, 0.002, 0.17), tc + Vector3(0.68, 0.982 + k * 0.002, -0.06), Color(0.93, 0.88, 0.68).darkened(0.04 * (k % 2)), Vector3(0, k * 5.0 - 12.0, 0))
	e.valmis(self, "Lipputiskin tavarat")
	var lk := B.sign_plate(self, "LIPUT 5 mk", Color(0.97, 0.96, 0.9), Color(0.15, 0.15, 0.15), 0.14,
			24, Color(0.15, 0.15, 0.15), "tussi", {"laji": Kyltit.PAPERI, "ruuvit": 0.0})
	lk.position = tc + Vector3(0, 0.6, -0.345)
	lk.rotation.y = PI
	# Ohjelmavitriinit seinällä pilasterien välissä
	for q: Array in [["VALKOINEN\nKESÄ", 0, -4.25, "TÄNÄÄN KLO 19"], ["VIIMEINEN AJO", 5, -1.75, "TÄNÄÄN KLO 21"]]:
		S.aseta(self, Osat.juliste(q[0], q[1], Vector2(0.68, 0.98), q[3], Ravintola.messinki()), Vector3(q[2], 2.15, -SISA.y))
	# Kahvio: tiski, keitin, vitriini, kupit, pullalautanen kuvun alla ja hinnasto.
	var cc := Vector3(0.5, 0, -6.35)
	S.aseta(self, Ravintola.tiski(2.25, 0.6, 0.975, Color(0.5, 0.36, 0.22), Color(0.72, 0.7, 0.62), false), cc)
	S.aseta(self, K.kahvinkeitin(), cc + Vector3(-0.85, 1.03, -0.02))
	var k2 := S.Era.new()
	for k in 6:
		Ravintola.kahvikuppi(k2, cc + Vector3(-0.5 + (k % 3) * 0.11, 1.03, -0.1 + float(k / 3) * 0.13), 30.0 + k * 37.0, Color(0.96, 0.95, 0.92), false)
	var lp := cc + Vector3(0.1, 1.03, 0.02)
	k2.lierio(0.17, 0.12, 0.014, lp + Vector3(0, 0.007, 0), Color(0.95, 0.94, 0.9), Vector3.ZERO, 28)
	for k in 7:
		var a := TAU * k / 6.0
		var r := 0.0 if k == 6 else 0.085
		var pp := lp + Vector3(cos(a) * r, 0.036 if k < 6 else 0.07, sin(a) * r)
		k2.pallo(0.04, pp, Color(0.72, 0.43, 0.18), Vector3(1.0, 0.68, 1.0))
		for s in 3:
			k2.laatikko(Vector3(0.007, 0.007, 0.007), pp + Vector3((s - 1) * 0.013, 0.027, (s % 2) * 0.011 - 0.005), Color(0.97, 0.96, 0.92), Vector3(20 * s, 30 * s, 0))
	k2.lierio(0.05, 0.05, 0.13, cc + Vector3(0.36, 1.095, 0.1), Color(0.9, 0.88, 0.82), Vector3.ZERO, 20)  # sokeripurkki
	k2.lierio(0.052, 0.052, 0.015, cc + Vector3(0.36, 1.165, 0.1), Color(0.65, 0.1, 0.1), Vector3.ZERO, 20)
	k2.valmis(self, "Kahvion tavarat")
	var kupu := S.osa(self, B.sphere(0.155, 24), lp + Vector3(0, 0.0, 0), K.lasi(Color(0.85, 0.92, 0.95), 0.16))
	kupu.scale.y = 0.95
	# Karkkivitriini
	var vk := cc + Vector3(0.78, 1.03, 0.0)
	for q: Array in [[Vector3(0.55, 0.02, 0.34), Vector3(0, 0.01, 0)], [Vector3(0.55, 0.012, 0.3), Vector3(0, 0.17, -0.01)], [Vector3(0.55, 0.015, 0.34), Vector3(0, 0.335, 0)]]:
		S.laatikko(self, q[0], vk + q[1], K.rosteri())
	for q: Array in [[Vector3(0.55, 0.31, 0.005), Vector3(0, 0.175, 0.168)], [Vector3(0.005, 0.31, 0.33), Vector3(-0.272, 0.175, 0)], [Vector3(0.005, 0.31, 0.33), Vector3(0.272, 0.175, 0)]]:
		S.laatikko(self, q[0], vk + q[1], K.lasi(Color(0.85, 0.92, 0.95), 0.14))
	var ke := S.Era.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 52
	for y: float in [0.02, 0.176]:
		for j in 9:
			for z in 2:
				var c := Color.from_hsv([0.0, 0.08, 0.58, 0.14, 0.33, 0.9][rng.randi_range(0, 5)], 0.72, rng.randf_range(0.45, 0.85))
				ke.laatikko(Vector3(0.045, 0.02, 0.1), vk + Vector3(-0.23 + j * 0.057, y + 0.012, -0.07 + z * 0.13), c, Vector3(0, rng.randf_range(-5, 5), 0))
				ke.laatikko(Vector3(0.047, 0.004, 0.035), vk + Vector3(-0.23 + j * 0.057, y + 0.0215, -0.07 + z * 0.13), Color(0.95, 0.93, 0.85))
	ke.valmis(self, "Makeiset")
	var kh := B.sign_plate(self, "KAHVIO", Color(0.55, 0.12, 0.12), Color(1, 0.95, 0.85), 0.24,
			34, Color(1, 0.95, 0.85), "cooper", {"laji": Kyltit.AKRYYLI, "ruuvit": 0.0, "hehku": 0.7})
	kh.position = cc + Vector3(-0.35, 1.78, -0.52)
	S.aseta(self, Ravintola.liitutaulu("HINNAT", [["Kahvi", "4,00"], ["Pulla", "3,00"], ["Limsa", "6,00"], ["Karkit", "5,00"]], Vector2(0.5, 0.54)), Vector3(cc.x + 0.75, 1.7, -SISA.y))
	S.aseta(self, S.roskakori(1), Vector3(-1.05, 0, -6.55))
	for q: Array in [[Vector3(-SISA.x + 2.75, 0, 6.4), 0, 1.5], [Vector3(-1.0, 0, 6.45), 1, 1.1]]:
		S.aseta(self, S.lattiakasvi(q[1], q[2], 3 + q[1]), q[0])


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
