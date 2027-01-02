extends Node3D
## Metsästys mökin metsässä, FPS-minipeli: istutaan riistapolun metsästyslavalla haulikon kanssa ja tähdätään
## hiirellä aukealle tulevaa riistaa (jänis, riekko, metso, lentävä kyyhky). Vasen nappi / E ampuu, oikea nappi
## tähtää tarkemmin (zoom). Kaksi piippua, sitten lataus. Laukaus säikäyttää lähellä olevat eläimet pakoon.
## Hirveen ei ole lupaa: sen ampuminen lopettaa jahdin nolosti. F lopettaa.
## mokki.gd:n lapsi identiteettimuunnoksella: kaikki koordinaatit ovat mökin paikallisia (maasto Mokki.h()).
## finished(bag, moose): bag = saaliiden lajiavaimet (SPECIES), moose = ammuttiinko hirvi.

signal finished(bag: Array, moose: bool)

const Roiskeet := preload("res://scripts/roiskeet.gd")
const B := preload("res://scripts/build.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Riista := preload("res://scripts/riista.gd")
const Omat := preload("res://scripts/omat_tyokalut.gd")
const OmaKadet := preload("res://scripts/oma_kadet.gd")

const SENS := 0.0028
const TIME := 90.0
const SHELLS := 8
const RELOAD := 1.6
const SPREAD := 0.018  # haulikuvion säde / etäisyys
const MAX_RANGE := 45.0
## Eläimet ovat pelin vuoksi reilusti luonnollista kokoaan isompia, jotta ne erottuvat metsästä.
const SIZE := 1.5
## Aukea metsästyslavan edessä (lännessä); mokki.gd jättää sen ja näkölinjan puuttomaksi.
const GLADE := Mokki.HUNT_GLADE
const GLADE_R := Mokki.HUNT_GLADE_R
## Lajit: nimi, partitiivi, osumasäde, keskipisteen korkeus, kävely- ja pakonopeus, arvontapaino.
const SPECIES := {
	"janis": {"nom": "jänis", "part": "jäniksen", "r": 0.28, "cy": 0.25, "speed": 1.6, "flee": 6.5, "w": 3},
	"riekko": {"nom": "riekko", "part": "riekon", "r": 0.2, "cy": 0.2, "speed": 0.7, "flee": 5.0, "takeoff": true, "w": 3},
	"metso": {"nom": "metso", "part": "metson", "r": 0.36, "cy": 0.45, "speed": 0.6, "flee": 5.5, "takeoff": true, "w": 2},
	"kyyhky": {"nom": "kyyhky", "part": "kyyhkyn", "r": 0.24, "cy": 0.0, "speed": 7.5, "flee": 9.0, "air": true, "w": 2},
	"hirvi": {"nom": "hirvi", "part": "hirven", "r": 0.9, "cy": 1.45, "speed": 1.1, "flee": 4.0, "forbidden": true, "w": 0},
}
const HIT_LINES := ["Osui!", "Nappiin!", "Siinä se.", "Pekka ois ylpeä.", "Neljätoista kyyhkyä, sano Pekka. No, tässä yks."]
const MISS_LINES := ["Ohi.", "Hauleja metsään.", "Karkas.", "Liian kaukana.", "Vain oksat putosi."]

# Kädet haulikossa (oma_kadet.gd ote): kierto varren ympäri ja kyynärpään suunta, haettu haulikko_kuvat.tscn --hae.
const OTE_KAHVA := [6.021, Vector3(1.0, 0.6, 0.1)]
const OTE_ETU := [0.262, Vector3(0.6, -0.8, 0.2)]
const OTE_PATRUUNAT := [0.0, Vector3(1.0, 0.1, 0.1)]
const PATRUUNAT_R := 0.0150  # kaksi patruunaa vierekkäin nyrkissä
const PATRUUNAT_ETAISYYS := 0.052  # nyrkin keskeltä patruunoiden kantaan (eteenpäin), kun niitä viedään pesään
const TASKU := Vector3(-0.20, -0.52, -0.16)  # vasen käsi hakee patruunat takin taskusta (kameran kehys)

var bag: Array = []
var _moose := false
var _eye := Vector3.ZERO
var _yaw := 0.0  # 0 = +Z
var _yaw_center := 0.0
var _pitch := -0.05
var _t := 0.0
var _time := TIME
var _shells := SHELLS
var _loaded := 2
var _reload_t := 0.0
var _shake := 0.0
var _recoil := 0.0
var _zoom := 0.0
var _animals: Array = []
var _spawn_t := 1.2
var _moose_spawned := false
var _phase := "hunt"  # hunt | end
var _end_t := 0.0
var _saved_cam := []

var _cam: Camera3D
var _gun: Node3D
var _piiput: Node3D
var _vipu: Node3D
var _pesat: Array = []  # patruunat piipuissa [vasen, oikea]
var _kourassa: Array = []  # vasemmassa kädessä tuotavat patruunat
var _hylsyt: Array = []  # lentävät tyhjät hylsyt [solmu, nopeus, pyöriminen, aika]
var _heitetty := true  # tyhjät jo ulkona tästä latauksesta
var _omat: OmaKadet
var _ote_kahva := {}
var _ote_etu := {}
var _ote_patr := {}
# oma_kadet.gd:n tarvitsemat (kuten kota_minigame.gd): silmä, katseen keskisuunta ja paikallaan istuminen.
var eye: Vector3:
	get:
		return _eye
var yaw_center: float:
	get:
		return _yaw_center
var walk_ring := Vector2.ZERO
var _flash: Node3D
var _ambience: AudioStreamPlayer3D
var _layer: CanvasLayer
var _task: Label
var _ammo: Label
var _clock: Label
var _bag_label: Label
var _sub: Label
var _sub_t := 0.0


func _ready() -> void:
	var hx := Mokki.HUNT_LOCAL.x
	var hz := Mokki.HUNT_LOCAL.z
	_eye = Vector3(hx, Mokki.h(hx, hz) + 1.1 + 1.25, hz)
	_yaw_center = atan2(GLADE.x - hx, GLADE.y - hz)
	_yaw = _yaw_center
	_cam = Camera3D.new()
	_cam.near = 0.05
	add_child(_cam)
	_cam.current = true
	_build_gun()
	_build_hud()
	_ambience = Sfx.loop_on(self, "tausta_metsa", -4.0)
	if _ambience != null:
		_ambience.position = _eye
	_saved_cam = [CamCtl.yaw, CamCtl.pitch]
	CamCtl.need_mouse = true
	if Touch.active:
		# Kosketus: veto tähtää, Toiminto ampuu, Tähtää-nappi pohjassa = tarkka tähtäys, Pyörä lopettaa.
		Touch.look.connect(_aim)
		Touch.set_extra([[-1, "Tähtää"]])
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_say("Istut metsästyslavalla. Aukealla liikkuu jotain...", 3.0)
	_update_camera(0.0)


func _exit_tree() -> void:
	CamCtl.need_mouse = false
	if Touch.active:
		Touch.look.disconnect(_aim)
		Touch.set_extra([])


func _aim(rel: Vector2) -> void:
	if get_tree().paused or _phase != "hunt":
		return
	var sens: float = SENS * Settings.get_v("mouse_sens_fps") * lerpf(1.0, 0.45, _zoom)
	var inv := -1.0 if Settings.get_v("invert_y") else 1.0
	_yaw = clampf(_yaw - rel.x * sens, _yaw_center - 1.1, _yaw_center + 1.1)
	_pitch = clampf(_pitch - rel.y * inv * sens, -0.6, 0.9)


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or _phase != "hunt":
		return
	if Touch.active:
		return  # kosketuksen hiiriemulaatio ei tähtää eikä ammu (ks. _aim ja Toiminto-nappi)
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_aim(CamCtl.liike(event))
	elif Settings.klikkaus(event) \
			and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_shoot()


func _process(delta: float) -> void:
	_t += delta
	if _phase == "hunt":
		_time -= delta
		Sfx.aika(_time)
		var nt := Syote.tahtays(delta) * SENS * (0.45 if _zoom > 0.5 else 1.0)  # myös liikenäppäimillä (V-1006)
		_yaw = clampf(_yaw - nt.x, _yaw_center - 1.1, _yaw_center + 1.1)
		_pitch = clampf(_pitch - nt.y, -0.6, 0.9)
		if Lopetus.pyydetty():
			_finish("Lopetit jahdin.")
		elif Input.is_action_just_pressed("interact"):
			_shoot()
		elif _time <= 0.0:
			_finish("Hämärtää. Jahti päättyi.")
		elif _shells <= 0 and _loaded <= 0:
			_finish("Patruunat loppuivat.")
	else:
		_end_t += delta
		if _end_t > 2.8:
			_quit()
			return
	var aiming := (Settings.hiiri_alhaalla("jump") or Input.is_action_pressed("jump") or Touch.aim) and _phase == "hunt"
	_zoom = move_toward(_zoom, 1.0 if aiming else 0.0, delta * 5.0)
	if _reload_t > 0.0:
		_reload_t -= delta
		if _reload_t <= 0.0:
			_loaded = mini(2, _shells)
			_shells -= _loaded
	_spawn(delta)
	_update_animals(delta)
	_update_camera(delta)
	_lenna_hylsyt(delta)
	_update_hud(delta)


# --- Ammunta ------------------------------------------------------------------------

func _shoot() -> void:
	if _phase != "hunt" or _reload_t > 0.0:
		return
	if _loaded <= 0:
		if _shells > 0:
			_reload_t = RELOAD
			Sfx.play("haulikko_lataus", -2.0)
		else:
			Sfx.nappi("liike")
		return
	_loaded -= 1
	if _loaded == 0 and _shells > 0:
		_reload_t = RELOAD
		get_tree().create_timer(0.45, false).timeout.connect(func() -> void:  # laukauksen jälkeen piiput auki ja uudet panokset
			if is_inside_tree():
				Sfx.play("haulikko_lataus", -2.0))
	Sfx.play("haulikko", 1.0, randf_range(0.97, 1.03))
	_shake = 1.0
	_recoil = 1.0
	_flash.position.x = 0.011 if _loaded == 1 else -0.011  # ensin oikea piippu, sitten vasen
	_flash.visible = true
	get_tree().create_timer(0.06, false).timeout.connect(func() -> void:
		if is_instance_valid(_flash):
			_flash.visible = false)
	var o := _cam.global_position
	var fwd := -_cam.global_transform.basis.z
	var best: Dictionary = {}
	var best_d := INF
	for a in _animals:
		if a.state == "dead":
			continue
		var sp: Dictionary = SPECIES[a.kind]
		var c: Vector3 = to_global(a.pos + Vector3(0, sp.cy * SIZE, 0))
		var v := c - o
		var along := v.dot(fwd)
		if along <= 0.0 or along > MAX_RANGE:
			continue
		var perp := (v - fwd * along).length()
		if perp < sp.r * SIZE + SPREAD * along * 0.6 and along < best_d:
			best = a
			best_d = along
	if not best.is_empty():
		# Pitkältä matkalta haulikko vain haavoittaa: eläin pakenee.
		if best_d > 30.0 and randf() < 0.5:
			_say("Liian kaukana, %s pakeni." % SPECIES[best.kind].nom, 2.0)
		else:
			_kill(best)
	else:
		_say(MISS_LINES.pick_random(), 1.5)
		# Hauliparvi lehvistöön: oksanpätkiä ja lehtiä tähtäyskohdasta.
		var pudotus := to_local(o + fwd * 9.0)
		Roiskeet.palat3d(self, pudotus, Color(0.3, 0.42, 0.16), 14, 1.6, Vector3(0.09, 0.01, 0.05), Vector3.UP)
	# Ruudinsavu piipun suulla.
	Roiskeet.polly3d(self, to_local(o + fwd * 1.3 - _cam.global_transform.basis.y * 0.12), Color(0.8, 0.8, 0.78), 16, 0.9, 0.05, false, 0.4, 1.1)
	# Laukaus säikäyttää lähistön eläimet.
	for a in _animals:
		if a.state in ["walk", "pause"] and a.pos.distance_to(_eye) < 38.0:
			_scare(a)


func _kill(a: Dictionary) -> void:
	var sp: Dictionary = SPECIES[a.kind]
	a.state = "dead"
	a.t = 0.0
	if sp.get("forbidden", false):
		_moose = true
		Sfx.palaute("havio")
		_finish("HIRVI!? Ei meillä oo hirvilupaa! Santtu ei tykkää tästä yhtään.")
		return
	bag.append(a.kind)
	var osuma: Vector3 = a.pos + Vector3(0, sp.cy * SIZE, 0)
	if a.kind == "janis":
		Roiskeet.polly3d(self, osuma, Color(0.66, 0.6, 0.5), 18, 1.4, 0.05, false, -4.0, 0.9)
	else:  # linnusta pöllähtää höyheniä
		var sulka: Color = {"riekko": Color(0.95, 0.94, 0.9), "metso": Color(0.16, 0.17, 0.2)}.get(a.kind, Color(0.6, 0.64, 0.72))
		Roiskeet.palat3d(self, osuma, sulka, 26, 2.0, Vector3(0.12, 0.006, 0.04), Vector3.UP)
	Sfx.palaute("onnistuminen")
	_say("%s – %s" % [sp.nom.capitalize(), HIT_LINES.pick_random()], 2.2)


func _scare(a: Dictionary) -> void:
	var sp: Dictionary = SPECIES[a.kind]
	var away: Vector3 = a.pos - _eye
	away.y = 0.0
	a.dir = (away.normalized() + a.dir * 0.5).normalized()
	a.speed = sp.flee
	a.state = "fly" if sp.get("takeoff", false) else "flee"
	a.vy = 3.5 if a.state == "fly" else 0.0


# --- Eläimet ------------------------------------------------------------------------

func _spawn(delta: float) -> void:
	if _phase != "hunt":
		return
	_spawn_t -= delta
	var alive := _animals.filter(func(a): return a.state != "dead").size()
	if _spawn_t > 0.0 or alive >= 3:
		return
	_spawn_t = randf_range(2.5, 5.5)
	var kind := _pick_kind()
	var sp: Dictionary = SPECIES[kind]
	var side := 1.0 if randf() < 0.5 else -1.0
	var start := GLADE + Vector2(randf_range(-8.0, 4.0), side * (GLADE_R + 3.0))
	var end := GLADE + Vector2(randf_range(-8.0, 4.0), -side * (GLADE_R + 3.0))
	var pos := Vector3(start.x, Mokki.h(start.x, start.y), start.y)
	if sp.get("air", false):
		start = GLADE + Vector2(randf_range(-6.0, 8.0), side * 32.0)
		end = GLADE + Vector2(randf_range(-6.0, 8.0), -side * 32.0)
		pos = Vector3(start.x, _eye.y + randf_range(5.0, 9.0), start.y)
	var dir := Vector3(end.x - start.x, 0, end.y - start.y).normalized()
	var node := _model(kind)
	node.scale = Vector3.ONE * SIZE
	add_child(node)
	_animals.append({"kind": kind, "node": node, "pos": pos, "dir": dir, "speed": sp.speed, "state": "walk",
		"t": randf() * 5.0, "pause_t": randf_range(2.0, 5.0), "vy": 0.0})


func _pick_kind() -> String:
	if not _moose_spawned and _t > 20.0 and randf() < 0.12:
		_moose_spawned = true
		return "hirvi"
	var total := 0
	for k in SPECIES:
		total += SPECIES[k].w
	var r := randi() % total
	for k in SPECIES:
		r -= SPECIES[k].w
		if r < 0:
			return k
	return "janis"


func _update_animals(delta: float) -> void:
	for a in _animals.duplicate():
		var sp: Dictionary = SPECIES[a.kind]
		var node: Node3D = a.node
		a.t += delta
		match a.state:
			"walk", "flee":
				if sp.get("air", false):
					a.pos += a.dir * a.speed * delta
				else:
					a.pos += a.dir * a.speed * delta
					a.pos.y = Mokki.h(a.pos.x, a.pos.z)
					# Välillä pysähdytään syömään (paitsi paossa).
					if a.state == "walk" and a.kind != "hirvi":
						a.pause_t -= delta
						if a.pause_t <= 0.0:
							a.state = "pause"
							a.pause_t = randf_range(1.0, 2.5)
			"pause":
				a.pos.y = Mokki.h(a.pos.x, a.pos.z)
				a.pause_t -= delta
				if a.pause_t <= 0.0:
					a.state = "walk"
					a.pause_t = randf_range(2.0, 5.0)
			"fly":
				a.vy = move_toward(a.vy, 1.2, delta * 2.0)
				a.pos += a.dir * a.speed * delta + Vector3(0, a.vy * delta, 0)
			"dead":
				var ground := Mokki.h(a.pos.x, a.pos.z)
				if a.pos.y > ground:
					a.vy -= 12.0 * delta
					a.pos.y = maxf(ground, a.pos.y + a.vy * delta)
				a.kaato = move_toward(a.get("kaato", 0.0), 1.0, delta * (1.3 if a.kind == "hirvi" else 4.0))
		node.position = a.pos
		_asento(a)
		if a.state == "dead":
			_kaatunut(a.kind, node, a.kaato)
		# Kaukana tai korkealla olevat poistuvat.
		var d2 := Vector2(a.pos.x - GLADE.x, a.pos.z - GLADE.y).length()
		if a.state != "dead" and (d2 > 40.0 or a.pos.y > _eye.y + 25.0):
			node.queue_free()
			_animals.erase(a)


## Mallit (riista.gd), katse +Z.
func _model(kind: String) -> Node3D:
	return Riista.luo(kind)


func _asento(a: Dictionary) -> void:
	var node: Node3D = a.node
	if a.state != "dead":
		node.rotation.y = atan2(a.dir.x, a.dir.z)
	var lento: bool = a.state != "dead" and (SPECIES[a.kind].get("air", false) or a.state == "fly")
	Riista.liiku(node, a.kind, a.state, a.t, lento)


## Kaadettu eläin kellahtaa kyljelleen (k 0..1) ja jää maan pinnalle, ei puoliksi maan sisään.
func _kaatunut(kind: String, node: Node3D, k: float) -> void:
	Riista.kaada(node, kind, k)


# --- Loppu -----------------------------------------------------------------------------

func _finish(why: String) -> void:
	if _phase != "hunt":
		return
	_phase = "end"
	_end_t = 0.0
	var names := bag.map(func(k): return SPECIES[k].nom)
	_task.text = why
	_say("Saalis: %s" % (", ".join(names) if not names.is_empty() else "ei mitään"), 3.0)


func _quit() -> void:
	CamCtl.yaw = _saved_cam[0]
	CamCtl.pitch = _saved_cam[1]
	set_process(false)
	finished.emit(bag, _moose)
	queue_free()


# --- Kamera, ase ja HUD ------------------------------------------------------------------

func _update_camera(delta: float) -> void:
	# Hengitys ja käsien huojunta, tähdätessä (zoom) rauhallisempi.
	var calm := lerpf(1.0, 0.35, _zoom)
	var sway_y := (0.008 * sin(_t * 1.1) + 0.004 * sin(_t * 2.9 + 1.3)) * calm
	var sway_p := (0.006 * sin(_t * 1.6 + 0.4) + 0.003 * sin(_t * 0.7)) * calm
	_shake = maxf(0.0, _shake - delta * 5.0)
	_recoil = maxf(0.0, _recoil - delta * 4.0)
	var kick := _recoil * _recoil * 0.06
	var yaw := _yaw + sway_y + randf_range(-1, 1) * _shake * 0.006
	var pitch := _pitch + sway_p + kick
	var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	_cam.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), _eye)
	_cam.fov = lerpf(Settings.get_v("fov") * 0.8, 24.0, _zoom)  # haulikon jyvän yli katsotaan vähän kapeammin
	_ase_asento()


## Haulikon asento kamerassa ja kädet siinä. Tähdätessä kisko on silmän linjalla ja jyvä juuri tähtäyspisteen alla. Ladatessa piiput
## taittuvat saranasta, tyhjät hylsyt lentävät ulos ja vasen käsi hakee uudet taskusta.
func _ase_asento() -> void:
	var t := RELOAD - _reload_t if _reload_t > 0.0 else 0.0
	var auki := smoothstep(0.30, 0.52, t) - smoothstep(1.36, 1.50, t)
	var lataus := smoothstep(0.20, 0.50, t) - smoothstep(1.42, 1.60, t)
	var z := _zoom * (1.0 - lataus)
	var paikka := Vector3(lerpf(0.115, 0.0, z), lerpf(-0.150, -0.046, z), lerpf(-0.40, -0.30, z)).lerp(Vector3(0.05, -0.165, -0.42), lataus)
	var kulma := Vector3(lerpf(0.03, 0.021, z), lerpf(0.10, 0.0, z), lerpf(0.04, 0.0, z)).lerp(Vector3(0.20, 0.30, -0.22), lataus)
	_gun.position = paikka + Vector3(0, 0, _recoil * 0.05)
	_gun.rotation = kulma + Vector3(_recoil * 0.10, 0, 0)
	_piiput.rotation.x = Omat.AUKI * auki
	_vipu.rotation.y = -0.55 * clampf(smoothstep(0.24, 0.34, t) - smoothstep(1.44, 1.52, t), 0.0, 1.0)
	var uusia := mini(2, _shells)
	var sisalla := t > 1.14
	for i in 2:
		(_pesat[i] as Node3D).visible = t < 0.44 or (sisalla and i < uusia)
	if t > 0.44 and t < 0.9 and not _heitetty:
		_heitetty = true
		_heita_hylsyt()
	elif t <= 0.0:
		_heitetty = false
	# Vasen käsi: etutukista taskuun, patruunat pesiin ja takaisin etutukkiin.
	var cam := _cam.transform
	var ase := cam * _gun.transform
	var sis := ase * Transform3D(Basis.IDENTITY, _piiput.position) * Transform3D(_piiput.basis, Vector3.ZERO) * Transform3D(Basis.IDENTITY, -Omat.SARANA)
	var etu := sis * _varsi(Omat.ETU_OTE, Vector3.FORWARD)
	var tasku := cam * _varsi(TASKU, Vector3(0.25, 0.55, -0.8))
	var pesalla := sis * _varsi(Vector3(0, 0.004, PATRUUNAT_ETAISYYS + 0.075 * (1.0 - smoothstep(1.02, 1.13, t))), Vector3.FORWARD)
	var vasen := etu
	var ote := _ote_etu
	if t > 0.50 and t < 1.36:
		if t < 0.75:
			vasen = etu.interpolate_with(tasku, smoothstep(0.50, 0.72, t))
		elif t < 1.14:
			vasen = tasku.interpolate_with(pesalla, smoothstep(0.78, 1.02, t))
			ote = _ote_patr
		else:
			vasen = pesalla.interpolate_with(etu, smoothstep(1.14, 1.34, t))
			ote = _ote_patr if t < 1.22 else _ote_etu
	for i in 2:
		var p: Node3D = _kourassa[i]
		p.visible = t > 0.75 and not sisalla and i < uusia
		if p.visible:
			p.transform = cam.affine_inverse() * vasen * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, PATRUUNAT_ETAISYYS, 0)) * Transform3D(Basis.IDENTITY, Vector3((i * 2 - 1) * Omat.PATRUUNA_X * 0.76, 0, 0))
	_omat.paivita(0.1, {"_r": [_ote_kahva, ase * _varsi(Omat.TUKKI_OTE, Omat.TUKKI_SUUNTA)], "_l": [ote, vasen]})


## Otteen kehys: akseli (peukalon puoli) on +Y.
static func _varsi(kohta: Vector3, suunta: Vector3) -> Transform3D:
	var y := suunta.normalized()
	var x := Vector3.RIGHT
	var zz := x.cross(y).normalized()
	return Transform3D(Basis(y.cross(zz).normalized(), y, zz), kohta)


## Ulosheittäjä viskaa kaksi tyhjää hylsyä olan yli.
func _heita_hylsyt() -> void:
	var x := _cam.transform * _gun.transform * _piiput.transform
	for i in 2:
		var h := Omat.patruuna(true)
		add_child(h)
		h.transform = x * Transform3D(Basis.IDENTITY, -Omat.SARANA + Vector3((i * 2 - 1) * Omat.PATRUUNA_X, 0, 0.03))
		var v := _cam.transform.basis * Vector3(randf_range(0.25, 0.5) + 0.25 * i, randf_range(1.3, 1.6), randf_range(0.7, 1.0))
		_hylsyt.append([h, v, Vector3(randf_range(-14, -8), randf_range(-3, 3), randf_range(-3, 3)), 0.0])


func _lenna_hylsyt(delta: float) -> void:
	for h: Array in _hylsyt.duplicate():
		var n: Node3D = h[0]
		h[1] = (h[1] as Vector3) + Vector3(0, -9.8 * delta, 0)
		h[3] = float(h[3]) + delta
		n.position += (h[1] as Vector3) * delta
		n.rotate_object_local(Vector3.RIGHT, (h[2] as Vector3).x * delta)
		n.rotate_object_local(Vector3.UP, (h[2] as Vector3).y * delta)
		if float(h[3]) > 1.6:
			n.queue_free()
			_hylsyt.erase(h)


func _build_gun() -> void:
	_gun = Omat.haulikko()
	_cam.add_child(_gun)
	_piiput = _gun.get_node("piiput")
	_vipu = _gun.get_node("vipu")
	_pesat = _gun.get_meta("patruunat")
	for i in 2:
		var p := Omat.patruuna()
		p.visible = false
		_cam.add_child(p)
		_kourassa.append(p)
	_omat = OmaKadet.new(self)
	_omat.kaanto = 1.0  # istuja kääntyy aseen mukana
	_ote_kahva = _omat.ote("_r", Omat.TUKKI_R, Vector3.ZERO, OTE_KAHVA[0], OTE_KAHVA[1])
	_ote_etu = _omat.ote("_l", Omat.ETU_R, Vector3.ZERO, OTE_ETU[0], OTE_ETU[1])
	_ote_patr = _omat.ote("_l", PATRUUNAT_R, Vector3.ZERO, OTE_PATRUUNAT[0], OTE_PATRUUNAT[1])
	_flash = Node3D.new()
	_flash.position = Vector3(0, 0, -0.75)
	_flash.visible = false
	_gun.add_child(_flash)
	var fm := MeshInstance3D.new()
	fm.mesh = B.sphere(0.07, 8)
	fm.material_override = B.unshaded(Color(2.0, 1.4, 0.5))
	_flash.add_child(fm)
	var fl := OmniLight3D.new()
	fl.light_color = Color(1.0, 0.7, 0.3)
	fl.light_energy = 4.0
	fl.omni_range = 6.0
	_flash.add_child(fl)


func _build_hud() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 5
	add_child(_layer)
	for spec in [[Vector2(22, 2), Vector2(-17, 0)], [Vector2(22, 2), Vector2(17, 0)], [Vector2(2, 22), Vector2(0, -17)],
			[Vector2(2, 22), Vector2(0, 17)], [Vector2(3, 3), Vector2.ZERO]]:
		var r := ColorRect.new()
		var sz: Vector2 = spec[0]
		var off: Vector2 = spec[1]
		r.color = Color(1, 0.3, 0.2, 0.9) if off == Vector2.ZERO else Color(1, 1, 1, 0.85)
		r.anchor_left = 0.5
		r.anchor_right = 0.5
		r.anchor_top = 0.5
		r.anchor_bottom = 0.5
		r.offset_left = off.x - sz.x / 2.0
		r.offset_right = off.x + sz.x / 2.0
		r.offset_top = off.y - sz.y / 2.0
		r.offset_bottom = off.y + sz.y / 2.0
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_layer.add_child(r)
	_task = _label(26, 0.0, 44, 84, HORIZONTAL_ALIGNMENT_CENTER)
	_task.text = "METSÄSTYS – hirveen ei ole lupaa!"
	_ammo = _label(24, 1.0, -110, -76, HORIZONTAL_ALIGNMENT_LEFT)
	_clock = _label(24, 0.0, 12, 44, HORIZONTAL_ALIGNMENT_RIGHT)
	_bag_label = _label(22, 0.0, 12, 44, HORIZONTAL_ALIGNMENT_LEFT)
	_sub = _label(28, 1.0, -170, -120, HORIZONTAL_ALIGNMENT_CENTER)
	_sub.add_theme_color_override("font_color", Color(1.0, 0.92, 0.6))
	var keys: Control = preload("res://scripts/hint_bar.gd").new()  # näppäinohjeet hattuina, näppäimet asetuksista
	keys.compact = true
	keys.centered = true
	_layer.add_child(keys)
	keys.set_text("%s ammu   %s tarkka tähtäys (pidä pohjassa)   %s lopeta" % [
		Settings.cap("interact", "Hiiri vasen"), Settings.cap("jump", "Hiiri oikea"), Lopetus.cap()])


func _label(size: int, anchor_y: float, top: float, bottom: float, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.anchor_right = 1.0
	l.anchor_top = anchor_y
	l.anchor_bottom = anchor_y
	l.offset_left = 24
	l.offset_right = -24
	l.offset_top = top
	l.offset_bottom = bottom
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(l)
	return l


func _say(text: String, seconds: float) -> void:
	_sub.text = text
	_sub_t = seconds


func _update_hud(delta: float) -> void:
	var barrels := "●".repeat(_loaded) + "○".repeat(2 - _loaded)
	_ammo.text = "Piiput %s   Patruunoita %d%s" % [barrels, _shells, "   LATAA..." if _reload_t > 0.0 else ""]
	_clock.text = "%d s" % ceili(maxf(_time, 0.0))
	var names := bag.map(func(k): return SPECIES[k].nom)
	_bag_label.text = "Saalis: %s" % (", ".join(names) if not names.is_empty() else "–")
	if _sub_t > 0.0:
		_sub_t -= delta
		if _sub_t <= 0.0:
			_sub.text = ""
