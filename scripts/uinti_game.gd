extends CanvasLayer
## Oulujoen uintikilpailu (#183): Vaalan nuoret pitivät joessa ponkkarit ja uintikilpailuja. Pelaaja hyppää ponkkarilta
## (aika oikeaan kohtaan: Väli / hiiri, kun liukuva merkki on vihreällä) ja uipi sitten kahta kilpailijaa vastaan:
## A ja D (tai vasen ja oikea) vuorotellen vetävät käsiä; sama näppäin kahdesti peräkkäin roiskii eikä vie eteenpäin.
## Veden vastus hidastaa, joten vuoroin painaminen tasaisessa tahdissa on nopeinta. Maali on poiju oikealla.
## finished(sija: int, aika: float). Esc / F lopettaa kesken (sija 0).

signal finished(place: int, time: float)

const MG := preload("res://scripts/mg_draw.gd")
const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Lavastus := preload("res://scripts/minilavastus.gd")
const Roiskeet := preload("res://scripts/roiskeet.gd")
const Looks := preload("res://scripts/looks.gd")
const Cutscene := preload("res://scripts/cutscene.gd")
const Riemu := preload("res://scripts/riemu.gd")
const W := 1280.0
const H := 720.0
const GOAL := 100.0  # matka (m)
const INK := Color(0.08, 0.06, 0.05)
const NAMES := ["SÄÄ", "Jere", "Mikko"]
const M := 0.42  # pelin metri lavastuksessa: uimarin vauhti näyttää uinnilta eikä moottoriveneeltä
const RATA := 1.7  # ratojen väli; pelaaja lähinnä kameraa (z = 0), muut -Z-suunnassa
const LAITURI_Y := 0.85
const CAPS := [Color(0.9, 0.2, 0.2), Color(0.2, 0.5, 0.9), Color(0.95, 0.8, 0.2)]

var drunk := 0.0
var _root: Control
var _keys: Control
var _t := 0.0
var _phase := "intro"  # intro | jump | dive | swim | done
var _pt := 0.0
var _x := [0.0, 0.0, 0.0]  # matka (m)
var _v := [0.0, 0.0, 0.0]
var _stroke := [0.0, 0.0, 0.0]  # käsien vaihe
var _last := ""  # viimeksi painettu puoli
var _rate := [0.0, 0.0]  # AI:n vedot sekunnissa
var _ai_t := [0.0, 0.0]
var _meter := 0.0  # hyppymittarin merkki 0..1
var _jump_q := 0.0  # hypyn laatu 0..1
var _place := 0
var _order: Array = []
var _time := 0.0
var _splash := 0.0
var _say := ""
var _say_t := 0.0
var _finished := false
var _lava: Node
var _uimarit: Array[Node3D] = []
var _vaahdot: Array[CPUParticles3D] = []
var _kastui := [false, false, false]
var _veto := [0.0, 0.0, 0.0]  # edellisen ruudun käsien vaihe: uusi veto roiskauttaa
var _kannustajat: Array[Node3D] = []
var _kam := Vector3(3.4, 1.9, 5.2)
var _kohde := Vector3(-0.8, 0.9, -1.2)


func _ready() -> void:
	add_to_group("esc_lopettaa")
	layer = 6
	_lavasta()
	_root = Control.new()
	_root.anchor_right = 1.0
	_root.anchor_bottom = 1.0
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.draw.connect(_draw_root)
	_root.gui_input.connect(_gui)
	add_child(_root)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	add_child(_keys)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_rate = [randf_range(2.3, 2.8), randf_range(2.0, 2.6)]
	_phase = "jump"
	_speak("Ponkkarilta hyppäämään! Osu vihreälle.")


func _speak(t: String) -> void:
	_say = t
	_say_t = 3.0


func _gui(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		if _phase == "jump":
			_jump()
		elif _phase == "swim":
			_pull("L" if _last != "L" else "R")


func _input(ev: InputEvent) -> void:
	if _finished or not (ev is InputEventKey) or not ev.pressed or ev.echo:
		return
	match ev.keycode:
		KEY_ESCAPE, KEY_F:
			_end(0)
		KEY_SPACE, KEY_ENTER:
			if _phase == "jump":
				_jump()
			elif _phase == "done":
				_end(_place)
		KEY_A, KEY_LEFT:
			_pull("L")
		KEY_D, KEY_RIGHT:
			_pull("R")
	get_viewport().set_input_as_handled()


func _jump() -> void:
	var d := absf(_meter - 0.62)
	_jump_q = clampf(1.0 - d / 0.38, 0.0, 1.0)
	_phase = "dive"
	_pt = 0.0
	Sfx.play("whoosh", -6.0, 0.9 + _jump_q * 0.3)
	_speak("Loistava hyppy!" if _jump_q > 0.75 else ("Ihan ok." if _jump_q > 0.35 else "Mahalasku!"))
	_x[0] = 0.0
	_v[0] = 2.0 + _jump_q * 4.5
	for i in [1, 2]:
		_v[i] = randf_range(2.0, 4.5)


func _pull(side: String) -> void:
	if _phase != "swim":
		return
	if side == _last:
		_splash = 0.4
		_v[0] *= 0.93
		Sfx.play("airo_kova", -10.0, 1.2)
		return
	_last = side
	_stroke[0] = 1.0
	_v[0] = minf(_v[0] + (1.05 - drunk * 0.2), 5.6)
	Sfx.play("airo", -9.0, randf_range(1.0, 1.25))


func _end(place: int) -> void:
	if _finished:
		return
	_finished = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	finished.emit(place, _time)
	queue_free()


func _process(delta: float) -> void:
	if _finished:
		return
	_t += delta
	_pt += delta
	_say_t = maxf(0.0, _say_t - delta)
	_splash = maxf(0.0, _splash - delta)
	for i in 3:
		_stroke[i] = maxf(0.0, _stroke[i] - delta * 3.0)
	match _phase:
		"jump":
			_meter = 0.5 + 0.5 * sin(_t * 3.4 + drunk * sin(_t * 9.0))
		"dive":
			_x[0] += _v[0] * delta
			for i in [1, 2]:
				_x[i] += _v[i] * delta
			_v[0] *= exp(-0.5 * delta)
			if _pt > 0.9:
				_phase = "swim"
				_time = 0.0
				_speak("Nyt A ja D vuorotellen!")
		"swim":
			_time += delta
			_v[0] *= exp(-0.65 * delta)
			for i in [1, 2]:
				_ai_t[i - 1] -= delta
				if _ai_t[i - 1] <= 0.0:
					_ai_t[i - 1] = 1.0 / _rate[i - 1] * randf_range(0.85, 1.2)
					_v[i] = minf(_v[i] + 1.0 * randf_range(0.8, 1.05), 5.4)
					_stroke[i] = 1.0
				_v[i] *= exp(-0.65 * delta)
			for i in 3:
				_x[i] += _v[i] * delta
				if _x[i] >= GOAL and not _order.has(i):
					_order.append(i)
					if i == 0:
						_place = _order.size()
						_phase = "done"
						_pt = 0.0
						Sfx.palaute("voitto" if _place == 1 else "onnistuminen")
						_speak(["Voitto!", "Toinen sija, hyvä!", "Kolmas. Treenaa lisää."][_place - 1])
						Riemu.juhli(self, _kannustajat, [3, 2, 1][_place - 1], 3.5)
						if _place == 1:
							Roiskeet.konfetti3d(_lava.stage, Vector3(GOAL * M + 2.0, 2.4, -2.4), [Color(0.1, 0.32, 0.75), Color(0.98, 0.98, 0.95), Color(0.95, 0.75, 0.15)])
			if _order.size() >= 2 and not _order.has(0) and _phase == "swim":
				_place = 3
				_phase = "done"
				_pt = 0.0
				Sfx.palaute("havio")
				_speak("Kolmas. Treenaa lisää.")
	_paivita_lava(delta)
	_update_keys()
	_root.queue_redraw()


func _update_keys() -> void:
	match _phase:
		"jump":
			_keys.set_text("[Väli] Hyppää ponkkarilta   [Esc] Lopeta")
		"swim":
			_keys.set_text("[A] ja [D] vuorotellen vetää   [Esc] Lopeta")
		"done":
			_keys.set_text("[Väli] Valmis")
		_:
			_keys.set_text("[Esc] Lopeta")


# --- 3D-lavastus ------------------------------------------------------------------------

## Oulujoki Vaalassa kesäpäivänä: ponkkarilaituri, kaksi köysiväliä poijuineen, maaliportti ja vastarannan metsä.
## Uinti kulkee +X-suuntaan, vedenpinta on y = 0.
func _lavasta() -> void:
	_lava = Lavastus.luo(self, {"yla": Color(0.22, 0.46, 0.82), "ala": Color(0.8, 0.89, 0.95), "usva": Color(0.76, 0.86, 0.93), "tiheys": 0.0035,
		"aurinko": Vector3(-38, -32, 0), "varjoteho": 0.6, "fov": 42.0})
	var st: Node3D = _lava.stage
	_lava.vesi(Vector2(260, 160), Vector3(20, 0, -60), Color(0.05, 0.2, 0.22), Color(0.62, 0.78, 0.9), {"lapi": 0.5})
	var rng := RandomNumberGenerator.new()
	rng.seed = 183
	# Vastaranta: matala törmä, rantaheinikko ja metsä.
	_lava.pinta(50, 5, func(u: float, v: float) -> Vector3:
		var x := lerpf(-70.0, 110.0, u)
		return Vector3(x, -0.3 + 2.2 * smoothstep(0.0, 1.0, v) + 0.5 * sin(x * 0.21) * v, -62.0 - v * 22.0 + 2.5 * sin(x * 0.13)),
		Lavastus.maapinta(), func(_u: float, v: float, p: Vector3) -> Color:
			return Color(0.62, 0.55, 0.4).lerp(Color(0.3, 0.42, 0.18), smoothstep(0.05, 0.3, v + 0.06 * sin(p.x))))
	var puut := []
	for k in 190:
		var z := rng.randf_range(-84.0, -67.0)
		puut.append([Vector3(rng.randf_range(-62.0, 104.0), 0.7, z), rng.randf_range(6.0, 12.5), ["koivu", "kuusi", "manty", "koivu", "kuusi"][k % 5]])
	_lava.metsa(puut)
	# Punainen rantasauna ja vene vastarannalla.
	var sauna := Node3D.new()
	sauna.position = Vector3(26, 1.0, -65.5)
	st.add_child(sauna)
	B.mesh(sauna, B.boxm(Vector3(5, 2.4, 3.6)), Vector3(0, 1.2, 0), Color(0.6, 0.17, 0.12))
	for s: float in [-1.0, 1.0]:
		B.mesh(sauna, B.boxm(Vector3(5.6, 0.12, 2.5)), Vector3(0, 2.95, s * 1.0), Color(0.24, 0.23, 0.24), Vector3(s * 34.0, 0, 0))
		B.mesh(sauna, B.boxm(Vector3(0.12, 2.4, 0.12)), Vector3(s * 2.5, 1.2, 1.82), Color(0.95, 0.94, 0.9))
	B.mesh(sauna, B.boxm(Vector3(0.9, 0.7, 0.06)), Vector3(-1.2, 1.45, 1.82), Color(0.95, 0.94, 0.9))
	B.mesh(sauna, B.boxm(Vector3(0.72, 0.52, 0.08)), Vector3(-1.2, 1.45, 1.83), Color(0.16, 0.24, 0.3))
	B.mesh(sauna, B.boxm(Vector3(0.5, 1.0, 0.5)), Vector3(1.4, 3.6, -0.4), Color(0.5, 0.3, 0.24))
	_lava.pilvet(6, Vector3(-0.15, 0.2, -1).normalized(), 1.5)
	_laituri(st)
	_koydet(st)
	_maali(st)
	for i in 3:
		var look: Dictionary = Cutscene.swim_look(Looks.player() if i == 0 else Looks.PLAYER)
		look.merge({"pants": CAPS[i], "hair_color": [look.get("hair_color"), Color(0.75, 0.6, 0.3), Color(0.15, 0.1, 0.08)][i]}, true)
		if i > 0:
			look.merge({"height": 1.74 + 0.05 * i, "belly": 0.0}, true)
			look.erase("tattoo")
		var ch := Looks.make(st, look)
		_uimarit.append(ch)
		_vaahdot.append(_vaahto(st))
	for k in 2:  # kaverit kannustavat maalilaiturilla
		var ch := Looks.make(st, [{"shirt": Color(0.95, 0.85, 0.3), "pants": Color(0.25, 0.35, 0.6), "shorts_y": 0.62, "hair": "Hair_Long", "hair_color": Color(0.62, 0.42, 0.22),
			"model": "female", "shoe": "lenkkari", "height": 1.66}, {"shirt": Color(0.3, 0.6, 0.45), "pants": Color(0.2, 0.2, 0.24), "hair": "Hair_SimpleParted",
			"hair_color": Color(0.3, 0.2, 0.12), "shoe": "lenkkari", "height": 1.78}][k])
		ch.position = Vector3(GOAL * M + 2.3 + k * 1.0, 0.45, -1.2 - k * 1.5)
		ch.rotation.y = PI / 2.0 + 0.5  # kasvot uimareihin (-X) ja hieman kameraan
		ch.play("Idle", 0.0)
		_kannustajat.append(ch)
	_paivita_lava(1.0)


## Ponkkarilaituri: harmaantuneet lankut, paalut vedessä ja sinivalkoinen hyppylauta pelaajan radalla.
func _laituri(st: Node3D) -> void:
	var puu := Color(0.56, 0.47, 0.37)
	for k in 24:
		B.mesh(st, B.boxm(Vector3(0.155, 0.05, 6.4)), Vector3(-0.55 - k * 0.165, LAITURI_Y - 0.025 + 0.004 * (k * 7 % 3), -1.9), puu.darkened(0.05 * (k * 5 % 4)))
	for z: float in [1.1, -1.9, -4.9]:
		B.mesh(st, B.boxm(Vector3(4.1, 0.16, 0.12)), Vector3(-2.45, LAITURI_Y - 0.13, z), puu.darkened(0.3))
		for x: float in [-0.75, -4.2]:
			B.mesh(st, B.cyl(0.09, 0.1, 2.4), Vector3(x, LAITURI_Y - 1.0, z), puu.darkened(0.38))
	for i in 3:  # lähtöpaikkojen numerolaatat ja hyppylauta
		var z := -i * RATA
		B.mesh(st, B.boxm(Vector3(1.5, 0.05, 0.5)), Vector3(-0.75, LAITURI_Y + 0.03, z), Color(0.9, 0.92, 0.94))
		B.mesh(st, B.boxm(Vector3(0.28, 0.052, 0.5)), Vector3(-0.14, LAITURI_Y + 0.031, z), CAPS[i])
		var l := B.sign_plate(st, str(i + 1), Color(0.97, 0.97, 0.95), INK, 0.26, 46, CAPS[i], "lihava", {"laji": Kyltit.EMALI})
		l.position = Vector3(-0.44, LAITURI_Y - 0.16, z)
		l.rotation.y = PI / 2.0
	# Tikkaat, pyyhkeet ja kassi laiturilla.
	for s: float in [-0.2, 0.2]:
		B.tube(st, Vector3(-3.3 + s, LAITURI_Y + 0.7, 1.36), Vector3(-3.3 + s, -0.5, 1.36), 0.022, Color(0.82, 0.84, 0.86))
	for k in 4:
		B.tube(st, Vector3(-3.5, LAITURI_Y - 0.2 - k * 0.27, 1.36), Vector3(-3.1, LAITURI_Y - 0.2 - k * 0.27, 1.36), 0.018, Color(0.82, 0.84, 0.86))
	for k in 6:
		B.mesh(st, B.boxm(Vector3(0.13, 0.015, 0.7)), Vector3(-2.75 + k * 0.13, LAITURI_Y + 0.012, 0.55), Color(0.9, 0.35, 0.3) if k % 2 == 0 else Color(0.97, 0.95, 0.9))
	B.mesh(st, B.boxm(Vector3(0.5, 0.26, 0.26)), Vector3(-3.6, LAITURI_Y + 0.13, 0.2), Color(0.16, 0.3, 0.55))
	B.tube(st, Vector3(-3.78, LAITURI_Y + 0.26, 0.2), Vector3(-3.42, LAITURI_Y + 0.26, 0.2), 0.02, Color(0.95, 0.95, 0.95))


## Rataköydet: punavalkoiset kohot nauhana ja välipoijut 25, 50 ja 75 m kohdalla.
func _koydet(st: Node3D) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var koho := CylinderMesh.new()
	koho.top_radius = 0.055
	koho.bottom_radius = 0.055
	koho.height = 0.2
	koho.radial_segments = 10
	mm.mesh = koho
	var n := int(GOAL * M / 0.24)
	mm.instance_count = n * 3
	for i in n * 3:
		var rivi := i / n
		var k := i % n
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.5 + k * 0.24, 0.012 * sin(k * 0.7 + rivi), RATA * 0.5 - rivi * RATA)
			if rivi < 3 else Vector3.ZERO))
		mm.set_instance_color(i, Color(0.88, 0.16, 0.12) if (k / 4) % 2 == 0 else Color(0.97, 0.97, 0.95))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := Lavastus.maapinta()
	m.roughness = 0.35
	m.metallic_specular = 0.5
	mi.material_override = m
	st.add_child(mi)
	for k in 3:
		var p := Vector3((k + 1) * 25.0 * M, 0, -RATA * 2.5 - 0.6)
		B.mesh(st, B.sphere(0.26, 18), p + Vector3(0, 0.05, 0), Color(1.0, 0.5, 0.1))
		B.mesh(st, B.cyl(0.02, 0.02, 0.8), p + Vector3(0, 0.6, 0), Color(0.9, 0.9, 0.9))
		B.sign_plate(st, "%d m" % ((k + 1) * 25), Color(0.98, 0.96, 0.9), INK, 0.3, 50, Color(1.0, 0.5, 0.1), "lihava").position = p + Vector3(0, 1.1, 0)


## Maalilaituri, portti ja MAALI-banderolli.
func _maali(st: Node3D) -> void:
	var x := GOAL * M + 0.7
	var puu := Color(0.56, 0.47, 0.37)
	for k in 18:
		B.mesh(st, B.boxm(Vector3(0.155, 0.05, 6.6)), Vector3(x + 0.1 + k * 0.165, 0.42, -1.9), puu.darkened(0.05 * (k * 5 % 4)))
	for z: float in [1.2, -5.0]:
		B.mesh(st, B.boxm(Vector3(3.0, 0.14, 0.12)), Vector3(x + 1.5, 0.32, z), puu.darkened(0.3))
		B.mesh(st, B.cyl(0.06, 0.07, 3.6), Vector3(x + 2.6, 1.5, z), Color(0.93, 0.93, 0.9))
	var b := B.sign_plate(st, "M A A L I", Color(0.8, 0.12, 0.12), Color(0.99, 0.97, 0.9), 0.62,
			130, Color(0.99, 0.97, 0.9), "lihava", {"laji": Kyltit.KANGAS, "ruuvit": 0.0})
	b.position = Vector3(x + 2.58, 2.75, -1.9)
	b.rotation.y = -PI / 2.0
	for k in 13:  # lippusiima portin yllä
		var z := lerpf(1.2, -5.0, k / 12.0)
		var y := 3.28 - 0.25 * sin(k / 12.0 * PI)
		B.mesh(st, B.cyl(0.0, 0.11, 0.24, 3), Vector3(x + 2.6, y - 0.1, z), [Color(0.95, 0.95, 0.95), Color(0.1, 0.3, 0.7)][k % 2], Vector3(180, 0, 0)).scale = Vector3(0.12, 1, 1)


## Uimarin jättämä vaahtovana: litteitä läikkiä veden pinnalla.
func _vaahto(st: Node3D) -> CPUParticles3D:
	var p := Roiskeet.usva3d(st, Vector3(0, 0.02, 0), Vector3(0.12, 0.0, 0.2), 34, Color(0.93, 0.98, 1.0, 0.5))
	var q := QuadMesh.new()
	q.orientation = PlaneMesh.FACE_Y
	q.size = Vector2(0.42, 0.42)
	var m: StandardMaterial3D = (p.mesh as QuadMesh).material.duplicate()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	q.material = m
	p.mesh = q
	p.preprocess = 0.0
	p.lifetime = 1.8
	p.local_coords = false
	p.initial_velocity_min = 0.0
	p.initial_velocity_max = 0.1
	p.emitting = false
	return p


func _paivita_lava(delta: float) -> void:
	for i in 3:
		var ch := _uimarit[i]
		var z := -i * RATA
		var x: float = minf(_x[i], GOAL + 0.4) * M
		var pinta := 0.07 + 0.02 * sin(_t * 1.7 + i * 2.0)
		if _phase in ["intro", "jump"]:
			ch.transform = Transform3D(Basis(Vector3.UP, -PI / 2.0 + 0.25), Vector3(-0.3, LAITURI_Y + 0.055, z))
			ch.play("Idle", 0.2)
			_vaahdot[i].emitting = false
			continue
		var u := clampf(_pt / 0.75, 0.0, 1.0) if _phase == "dive" else 1.0
		var kaato := 0.0
		if u < 1.0:
			# Sukellus: ponnistus laudalta kaareen ja kädet edellä veteen; huono hyppy menee mahalleen.
			var nokka: float = 1.1 if i > 0 else lerpf(0.05, 1.15, _jump_q)
			ch.play("Swim_Fwd", 0.12, 0.2)
			_kadet_eteen(ch)
			kaato = lerpf(0.5, -nokka, smoothstep(0.1, 0.8, u))
			ch.position = Vector3(lerpf(-0.2, x, u), lerpf(LAITURI_Y + 0.75, Cutscene.SWIM_Y, u * u) + 0.75 * sin(u * PI), z)
		else:
			ch.clear_ik()
			var perilla: bool = _x[i] >= GOAL
			ch.play("Swim_Idle" if perilla else "Swim_Fwd", 0.25, 1.0 if perilla else clampf(0.55 + _v[i] * 0.22, 0.6, 1.8))
			ch.position = Vector3(x, (Cutscene.TREAD_Y if perilla else Cutscene.SWIM_Y) + pinta, z)
			if _phase == "dive":
				ch.position.y -= 0.35 * (1.0 - clampf((_pt - 0.75) / 0.5, 0.0, 1.0))
		ch.basis = Basis(Vector3.UP, -PI / 2.0 if _x[i] < GOAL else 0.4) * Basis(Vector3.RIGHT, kaato)
		var vedessa: bool = u >= 1.0
		if vedessa and not _kastui[i]:  # molskahdus
			_kastui[i] = true
			_roisku(ch.position, 40, 3.2 if i > 0 else lerpf(4.6, 3.0, _jump_q))
		_vaahdot[i].emitting = vedessa and _v[i] > 0.4 and _x[i] < GOAL
		_vaahdot[i].position = Vector3(x - 0.5, 0.025, z)
		if _stroke[i] > _veto[i] and vedessa:
			_roisku(Vector3(x + 0.55, 0.02, z + (0.3 if int(_t * 10.0) % 2 == 0 else -0.3)), 9, 1.5)
		_veto[i] = _stroke[i]
	for k in _kannustajat.size():
		_kannustajat[k].play("Dance" if _x[0] > GOAL * 0.55 else "Idle", 0.4)
	# Kamera: laiturilla koko rivi, uidessa veden tasolla vierellä, maalissa portti taustalla.
	var px: float = _uimarit[0].position.x
	var kam := Vector3(3.9, 1.8, 4.9)
	var kohde := Vector3(-0.4, 1.35, -1.4)
	if _phase == "dive":
		kam = Vector3(4.6, 1.5, 5.2)
		kohde = Vector3(0.9, 1.15, -1.0)
	elif _phase in ["swim", "done"]:
		kam = Vector3(px - 1.5, 1.3, 3.3)
		kohde = Vector3(px + 0.9, 0.2, -1.0) if _phase == "swim" else Vector3(px + 0.7, 0.75, -1.0)
	var tahti := 1.0 - exp(-delta * (3.2 if _phase != "jump" else 20.0))
	_kam = _kam.lerp(kam, tahti)
	_kohde = _kohde.lerp(kohde, tahti)
	_lava.cam.position = _kam
	_lava.cam.look_at(_kohde)


## Sukeltajan kädet suorina pään jatkeena.
func _kadet_eteen(ch: Node3D) -> void:
	var sk: Skeleton3D = ch.skeleton
	var paa: Vector3 = ch.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("Head")).origin
	for lr: String in ["_l", "_r"]:
		var s := 1.0 if lr == "_r" else -1.0
		ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, paa + Vector3(s * 0.07, 0.06, -0.48), paa + Vector3(s * 0.6, -0.1, -0.1))


func _roisku(p: Vector3, maara: int, nopeus: float) -> void:
	Roiskeet.polly3d(_lava.stage, Vector3(p.x, 0.03, p.z), Color(0.93, 0.98, 1.0, 0.9), maara, nopeus, 0.05, false, -9.0, 0.7)


# --- Piirto (vain käyttöliittymä) --------------------------------------------------------

func _draw_root() -> void:
	var sz := _root.size
	var s := minf(sz.x / W, sz.y / H)
	var o := (sz - Vector2(W, H) * s) / 2.0
	var ci := _root
	ci.draw_set_transform(o, 0.0, Vector2(s, s))
	for i in 3:
		var p: Vector2 = _lava.ruutu(_uimarit[i].position + Vector3(0, 0.62 if _phase not in ["intro", "jump"] else 2.05, 0))
		if p != Vector2.INF:
			p = (p - o) / s
			ci.draw_string_outline(ThemeDB.fallback_font, p - Vector2(60, 0), NAMES[i], HORIZONTAL_ALIGNMENT_CENTER, 120, 19, 6, Color(0.05, 0.1, 0.18, 0.85))
			ci.draw_string(ThemeDB.fallback_font, p - Vector2(60, 0), NAMES[i], HORIZONTAL_ALIGNMENT_CENTER, 120, 19, CAPS[i].lightened(0.45))
	_draw_front(ci)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_front(ci: CanvasItem) -> void:
	# Etäisyys- ja aikamittari ylhäällä, hyppymittari ja puhekupla.
	var font := ThemeDB.fallback_font
	MG.box(ci, Rect2(40, 20, 400, 62), Color(0.05, 0.1, 0.18, 0.8), 10, 6, Color(0.5, 0.8, 1.0), 2)
	ci.draw_string(font, Vector2(56, 48), "Oulujoen uintikilpailu · %d m" % int(GOAL), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.85, 0.95, 1.0))
	ci.draw_string(font, Vector2(56, 72), "Matka %d m · aika %.1f s" % [int(minf(_x[0], GOAL)), _time], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.95, 0.7))
	if _phase == "jump":
		var bar := Rect2(440, 590, 400, 34)
		MG.box(ci, bar.grow(6), Color(0.05, 0.1, 0.18, 0.85), 10, 6, Color.WHITE, 2)
		ci.draw_rect(bar, Color(0.25, 0.25, 0.3))
		ci.draw_rect(Rect2(bar.position.x + bar.size.x * 0.48, bar.position.y, bar.size.x * 0.28, bar.size.y), Color(0.3, 0.75, 0.35))
		var mx := bar.position.x + _meter * bar.size.x
		ci.draw_rect(Rect2(mx - 5, bar.position.y - 8, 10, bar.size.y + 16), Color(1.0, 0.9, 0.3))
		ci.draw_string_outline(font, Vector2(bar.position.x, bar.position.y - 14), "HYPPY OIKEASSA KOHTAA", HORIZONTAL_ALIGNMENT_CENTER, bar.size.x, 20, 7, Color(0.05, 0.1, 0.18, 0.85))
		ci.draw_string(font, Vector2(bar.position.x, bar.position.y - 14), "HYPPY OIKEASSA KOHTAA", HORIZONTAL_ALIGNMENT_CENTER, bar.size.x, 20, Color.WHITE)
	# Matkan kulku: kolme pistettä janalla.
	var jana := Rect2(480, 40, 760, 8)
	MG.box(ci, jana.grow(12), Color(0.05, 0.1, 0.18, 0.7), 12)
	ci.draw_rect(jana, Color(0.3, 0.55, 0.7))
	for k in range(1, 4):
		ci.draw_line(Vector2(jana.position.x + jana.size.x * k * 0.25, 38), Vector2(jana.position.x + jana.size.x * k * 0.25, 50), Color(1, 1, 1, 0.5), 2.0)
	for i in [2, 1, 0]:
		var p := Vector2(jana.position.x + jana.size.x * clampf(_x[i] / GOAL, 0.0, 1.0), 44)
		ci.draw_circle(p, 11.0 if i == 0 else 8.0, Color(0.05, 0.1, 0.18))
		ci.draw_circle(p, 9.0 if i == 0 else 6.0, CAPS[i])
	if _phase == "swim":  # seuraavaksi painettava näppäin on kirkas
		for k in 2:
			var vuoro: bool = _last != ["L", "R"][k]
			var r := Rect2(576 + k * 76, 108, 52, 48)
			MG.box(ci, r, Color(0.98, 0.96, 0.9, 1.0 if vuoro else 0.35), 9, 5 if vuoro else 0, Color(0.15, 0.3, 0.5, 1.0 if vuoro else 0.4), 3)
			ci.draw_string(font, r.position + Vector2(0, 35), ["A", "D"][k], HORIZONTAL_ALIGNMENT_CENTER, 52, 30, Color(INK, 1.0 if vuoro else 0.4))
		if _splash > 0.0:
			ci.draw_string(font, Vector2(540, 190), "ROISKE!", HORIZONTAL_ALIGNMENT_CENTER, 200, 22, Color(1.0, 0.6, 0.5))
	if _say != "" and _say_t > 0.0 and _phase != "done":
		MG.box(ci, Rect2(40, 96, 400, 42), Color(0.05, 0.1, 0.18, 0.8), 10, 6, Color(0.5, 0.8, 1.0), 2)
		ci.draw_string(font, Vector2(40, 124), _say, HORIZONTAL_ALIGNMENT_CENTER, 400, 18, Color.WHITE)
	if _phase == "done":
		var r := Rect2(40, 100, 520, 190)
		MG.box(ci, r, Color(0.99, 0.96, 0.85), 14, 10, Color(0.15, 0.3, 0.5), 4)
		var title: String = ["VOITTO!", "TOINEN SIJA", "KOLMAS SIJA"][clampi(_place - 1, 0, 2)]
		MG.sign(ci, Rect2(r.position + Vector2(110, 18), Vector2(300, 52)), title, Color(0.15, 0.4, 0.6), Color.WHITE, 28)
		ci.draw_string(font, r.position + Vector2(0, 118), "Aikasi %.1f s" % _time, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 30, INK)
		ci.draw_string(font, r.position + Vector2(0, 160), "Nuoret hurraavat rannalla.", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, Color(0.4, 0.35, 0.3))
