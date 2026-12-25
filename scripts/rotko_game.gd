extends CanvasLayer
## Hiidenportin rotko (#250 P13): kiipeä rotkon seinää otteesta toiseen. Klikkaa ote kättesi ulottuvilla (raja REACH). Jokainen ote ja roikkuminen
## kuluttaa voimia; tasanteella (puinen lepolava) voimat palautuvat. Löystyvä (punertava) ote murtuu hetkessä. Humala (drunk 0..1) lisää
## lipsumista. Putoaminen palauttaa viimeiseen tasanteeseen. Ylin lava = perillä.
## finished(top: bool, falls: int): päästiinkö ylös, putoamiset. Esc lopettaa kesken.

signal finished(top: bool, falls: int)

const Roiskeet := preload("res://scripts/roiskeet.gd")
const MG := preload("res://scripts/mg_draw.gd")
const B := preload("res://scripts/build.gd")
const Lavastus := preload("res://scripts/minilavastus.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const W := 1280.0
const H := 720.0
const INK := Color(0.1, 0.08, 0.06)
const REACH := 170.0
const STAGE_H := 520.0  # tasanteiden väli (ylöspäin)
const STAGES := 3
const HOLDS_PER := 4
const M := 150.0  # kuvapistettä metrille: otteiden 2D-kartta seinällä (z = 0), y ylös
const LAVA_DY := 1.0  # lavan pinta on lepolavan pisteen alla (piste = rinnan korkeus)
const ROIKKU := 1.98  # käden korkeus jalkojen yllä otteessa
const VARTALO_Z := 0.40  # hahmon juuri seinän pinnasta (-Z = seinä)
const LAVA_X := 0.42  # lepolava on otteiden sivulla: kiipeäjä mahtuu sen ohi

var drunk := 0.0
var _t := 0.0
var _holds: Array = []  # {p: Vector2 (maailma, y ylös negatiivinen), landing: bool, loose: bool, hang: float}
var _cur := 0  # nykyinen ote (indeksi _holds)
var _last_landing := 0
var _stamina := 1.0
var _cam := 0.0
var _falls := 0
var _fall_t := 0.0
var _fall_from := Vector2.ZERO
var _fall_to := Vector2.ZERO
var _msg := ""
var _msg_t := 0.0
var _sparks: Array = []
var _mouse := Vector2(W / 2.0, H / 2.0)
var _top := false
var _finished := false
var _root: Control
var _keys: Control
var _lava: Node
var _me: Node3D
var _kivet: Array[MeshInstance3D] = []  # otteiden kivet (null lavoilla)
var _kasi := {"_l": Vector3.ZERO, "_r": Vector3.ZERO}  # käsien paikat seinällä (liukuvat)
var _edel := 0  # edellinen ote: toinen käsi pitää siitä
var _juuri := Vector3.ZERO
var _kohina := FastNoiseLite.new()


func _ready() -> void:
	add_to_group("esc_lopettaa")
	CamCtl.free_mouse = true  # muuten kameraohjain lukitsee hiiren takaisin eikä etsin/ote seuraa kursoria
	layer = 6
	_build_holds()
	_cam = _holds[0].p.y
	_lavasta()
	_root = Control.new()
	_root.anchor_right = 1.0
	_root.anchor_bottom = 1.0
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.draw.connect(_draw_root)
	add_child(_root)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	add_child(_keys)
	_say("Klikkaa ote ulottuvilta. Punertava murtuu.", 3.5)


## Otteet maailmassa: tasanteet kerroksen välein ja niiden välissä siksak-otteet. Lähes kaikki otteet ovat ulottuvilla edellisestä.
func _build_holds() -> void:
	_holds.append({"p": Vector2(W / 2.0, 0.0), "landing": true, "loose": false, "hang": 0.0})
	for s in STAGES:
		var base := -STAGE_H * s
		for k in HOLDS_PER:
			var x := W / 2.0 + (1.0 if (k + s) % 2 == 0 else -1.0) * (35.0 + (k * 37 + s * 53) % 30)
			var y := base - (k + 1) * (STAGE_H / (HOLDS_PER + 1.0))
			_holds.append({"p": Vector2(x, y), "landing": false, "loose": (k == 2 and s > 0), "hang": 0.0})
		# Lava on viimeisen otteen vastakkaisella puolella, jotta kiipeäjä mahtuu nousemaan sen vierestä.
		_holds.append({"p": Vector2(W / 2.0 + (60.0 if s % 2 == 0 else -60.0), -STAGE_H * (s + 1)), "landing": true, "loose": false, "hang": 0.0})


func _input(ev: InputEvent) -> void:
	if _finished:
		return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode == KEY_ESCAPE or ev.keycode == KEY_F or (_top and (ev.keycode == KEY_SPACE or ev.keycode == KEY_ENTER or ev.keycode == KEY_E)):
			_end()
		get_viewport().set_input_as_handled()
	elif ev is InputEventMouseMotion:
		_mouse = _root.get_local_mouse_position()
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		_mouse = _root.get_local_mouse_position()
		if _top:
			_end()
		else:
			_grab(_mouse)


func _exit_tree() -> void:
	CamCtl.free_mouse = false


func _end() -> void:
	if _finished:
		return
	_finished = true
	finished.emit(_top, _falls)
	queue_free()


func _say(t: String, d := 2.0) -> void:
	_msg = t
	_msg_t = d


func _screen(p: Vector2) -> Vector2:
	return _lava.ruutu(_seinalla(p) + Vector3(0, 0, 0.1))


## Otteen 2D-piste seinän pinnalla (metreinä).
func _seinalla(p: Vector2) -> Vector3:
	return Vector3((p.x - W / 2.0) / M, -p.y / M, 0.0)


func _grab(at: Vector2) -> void:
	if _fall_t > 0.0 or _top:
		return
	var cur: Vector2 = _holds[_cur].p
	var best := -1
	var bd := 40.0  # napsautuksen tarkkuus
	for i in _holds.size():
		if i == _cur:
			continue
		var p: Vector2 = _holds[i].p
		if p.distance_to(cur) > REACH:
			continue
		var d := _screen(p).distance_to(at)
		if d < bd:
			bd = d
			best = i
	if best < 0:
		return
	_edel = _cur
	_cur = best
	_stamina -= 0.1
	Sfx.play("door_close", -14.0, 1.3 + randf() * 0.3)
	MG.sparks_burst(_sparks, _screen(_holds[best].p), Color(0.8, 0.78, 0.7), 5)
	if _holds[best].landing:
		_last_landing = best
		if best == _holds.size() - 1:
			_top = true
			_say("Ylhäällä! Klikkaa tai paina Väli.", 99.0)
			MG.sparks_burst(_sparks, _screen(_holds[best].p) + Vector2(0, -60), Color(1.0, 0.9, 0.4), 28)
			Sfx.palaute("onnistuminen")
		else:
			_say("Lepolava. Voimat palautuvat.", 1.8)
	elif randf() < 0.06 + drunk * 0.35:
		_fall("Käsi lipesi!")


func _fall(why: String) -> void:
	_falls += 1
	_fall_t = 0.9
	_fall_from = _holds[_cur].p
	_fall_to = _holds[_last_landing].p
	_cur = _last_landing
	_edel = _cur
	_stamina = 1.0
	for h in _holds:
		h.hang = 0.0
	_say("%s Putosit lavalle." % why, 2.2)
	Sfx.palaute("virhe")


func _process(delta: float) -> void:
	if _finished:
		return
	delta = minf(delta, 0.05)
	_t += delta
	_msg_t = maxf(0.0, _msg_t - delta)
	MG.sparks_step(_sparks, delta)
	var focus: float = _holds[_cur].p.y
	if _fall_t > 0.0:
		_fall_t -= delta
		focus = lerpf(_fall_to.y, _fall_from.y, clampf(_fall_t / 0.9, 0.0, 1.0))
	_cam = lerpf(_cam, focus, minf(1.0, delta * 5.0))
	if _fall_t <= 0.0 and not _top:
		var h: Dictionary = _holds[_cur]
		if h.landing:
			_stamina = minf(1.0, _stamina + delta * 0.5)
		else:
			_stamina -= delta * (0.07 + drunk * 0.06)
			h.hang += delta
			if h.loose and h.hang > 1.1:
				_fall("Ote murtui!")
			elif _stamina <= 0.0:
				_fall("Voimat loppuivat!")
	_paivita_hahmo(delta)
	_paivita_kamera()
	_keys.set_text("[Klikkaus] Tartu otteeseen   [Esc] Lopeta" if not _top else "[Väli] Valmis")
	_root.queue_redraw()


# --- 3D-lavastus --------------------------------------------------------------------------

func _lavasta() -> void:
	_kohina.seed = 4
	_kohina.frequency = 0.22
	_lava = Lavastus.luo(self, {"yla": Color(0.3, 0.52, 0.82), "ala": Color(0.86, 0.9, 0.92), "usva": Color(0.66, 0.74, 0.8), "tiheys": 0.012,
		"aurinko": Vector3(-44, -17, 0), "varjoteho": 0.5, "fov": 38.0})
	var huippu := STAGE_H * STAGES / M - LAVA_DY  # seinän reuna = ylimmän lavan taso
	# Kiivettävä seinä: tasainen otteiden kohdalla, lohkareinen sivuilla.
	_lava.kallio(64, 72, func(u: float, v: float) -> Vector3:
		var x := lerpf(-6.5, 6.5, u)
		var y := lerpf(-4.0, huippu, v)
		return Vector3(x, y, _pinta_z(x, y)), Color(0.6, 0.57, 0.54), 0.45)
	# Reunan yläpinta ja metsä sen päällä.
	_lava.kallio(40, 14, func(u: float, v: float) -> Vector3:
		var x := lerpf(-9.0, 9.0, u)
		var z := lerpf(0.0, -9.0, v)
		return Vector3(x, huippu + 0.25 * _kohina.get_noise_2d(x * 2.0, z * 2.0) * minf(v * 6.0, 1.0) + v * 0.5, z + _pinta_z(x, huippu) * (1.0 - v)),
		Color(0.42, 0.44, 0.38), 1.0)
	# Rotkon sivuseinät tulevat kameraa kohti ja kehystävät kuvan.
	for sx: float in [-1.0, 1.0]:
		_lava.kallio(26, 60, func(u: float, v: float) -> Vector3:
			var z := lerpf(-0.5, 9.0, u)
			var y := lerpf(-4.0, huippu + 0.8, v)
			return Vector3(sx * (4.5 + u * 1.1 - _lohko(z * 1.2 + sx * 40.0, y) * 1.1), y, z),
			Color(0.45, 0.44, 0.45), 0.6)
	# Pohja: puro, lohkareita ja saniaisia usvassa.
	_lava.vesi(Vector2(14, 16), Vector3(0, -3.4, 5.0), Color(0.05, 0.11, 0.12), Color(0.4, 0.52, 0.56))
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for k in 16:
		var st: MeshInstance3D = _lava.kallio(8, 6, _lohkare.bind(rng.randf() * 90.0), Color(0.5, 0.49, 0.48), 0.9)
		st.position = Vector3(rng.randf_range(-4.2, 4.2), -3.3, rng.randf_range(0.7, 3.4))
		st.scale = Vector3.ONE * rng.randf_range(0.35, 0.9)
	_lava.ruoho(Rect2(-9, -8.5, 18, 8.2), 1500, func(_x: float, z: float) -> float: return huippu - z * 0.055, 0.32)
	var puut := []
	for k in 34:
		var laji: String = ["kuusi", "kuusi", "manty", "koivu"][k % 4]
		puut.append([Vector3(rng.randf_range(-10.0, 10.0), huippu, rng.randf_range(-8.5, -2.2)), rng.randf_range(4.5, 8.5), laji])
	for sx: float in [-1.0, 1.0]:
		for k in 4:
			puut.append([Vector3(sx * rng.randf_range(6.6, 8.5), huippu + 0.6, 0.5 + k * 1.9), rng.randf_range(3.5, 6.0), "kuusi"])
	_lava.metsa(puut)
	for i in _holds.size():
		_kivet.append(null)
		if _holds[i].landing:
			_tee_lava(i)
		else:
			_kivet[i] = _tee_ote(i)
	_me = Looks.make(_lava.stage, Looks.player())
	Looks.add_cap(_me)  # sama päähine kuin ulkona (V-756)
	_me.play("Idle", 0.0)
	_juuri = _juuren_paikka()
	for lr: String in _kasi:
		_kasi[lr] = _kaden_kohde(lr)
	_paivita_hahmo(1.0)
	_paivita_kamera()
	Roiskeet.usva3d(_lava.stage, Vector3(0, -2.8, 2.0))


## Lohkareisuus -1..1: solukohina antaa kulmikkaat hyllyt.
func _lohko(a: float, b: float) -> float:
	return _kohina.get_noise_2d(floorf(a * 1.1) * 7.3, floorf(b * 1.6) * 5.1) * 1.4 + _kohina.get_noise_2d(a * 3.0, b * 3.0) * 0.35


## Seinän pinta kohdassa (x, y): otteiden kohdalla (|x| < 0,9) lähes suora, jotta kädet, polvet ja lavat osuvat kohdalleen.
func _pinta_z(x: float, y: float) -> float:
	var sivu := smoothstep(0.7, 2.2, absf(x))
	return -0.03 + 0.05 * _kohina.get_noise_2d(x * 5.0, y * 5.0) + sivu * (0.25 + 0.75 * _lohko(x, y))


func _lohkare(u: float, v: float, siemen: float) -> Vector3:
	var a := u * TAU
	var fi := v * PI
	var k := 0.8 + 0.5 * _kohina.get_noise_3d(cos(a) * sin(fi) * 3.0 + siemen, cos(fi) * 3.0, sin(a) * sin(fi) * 3.0)
	return Vector3(cos(a) * sin(fi), -cos(fi) * 0.7, sin(a) * sin(fi)) * k


func _tee_ote(i: int) -> MeshInstance3D:
	var h: Dictionary = _holds[i]
	var ote: MeshInstance3D = _lava.kallio(10, 7, _lohkare.bind(float(i) * 7.0), Color(1.0, 0.42, 0.3) if h.loose else Color(1.3, 1.25, 1.12), 0.0)
	ote.position = _seinalla(h.p)
	ote.scale = Vector3(0.2, 0.115, 0.15)
	# Magnesiumjälki seinässä otteen ympärillä näyttää, mistä muut ovat kiivenneet.
	var jalki := Roiskeet.tahra(Color(1.0, 0.5, 0.4, 0.5) if h.loose else Color(1, 1, 1, 0.5))
	jalki.position = _seinalla(h.p) + Vector3(0.02, -0.02, 0.05)
	jalki.scale = Vector3.ONE * 0.75
	_lava.stage.add_child(jalki)
	return ote


## Lepolava: lankut kannattimien varassa, kaiteen tolpat ja köysi. Ylin "lava" on seinän reuna, joten sitä ei tehdä.
func _tee_lava(i: int) -> void:
	if i == _holds.size() - 1:
		return
	var p := _seinalla(_holds[i].p) + Vector3(0, -LAVA_DY, 0)
	var suunta := 0.0 if i == 0 else signf(p.x)
	var x0 := -1.5 if i == 0 else 0.12  # lavan sisäreuna mitattuna keskiviivasta sivulle
	var puu := Color(0.62, 0.45, 0.28)
	var n := 6
	for k in n:
		var l := 3.0 if i == 0 else 2.1
		var c := Vector3(0, 0, 0) if i == 0 else Vector3(suunta * (x0 + l / 2.0), 0, 0)
		var lk := B.mesh(_lava.stage, B.boxm(Vector3(l, 0.05, 0.155)), Vector3(c.x, p.y - 0.025, 0.12 + k * 0.165), puu.darkened(0.04 * (k * 5 % 4)))
		lk.rotation.y = 0.004 * ((k * 3) % 5 - 2)
	var paat: Array = [-1.35, 1.35] if i == 0 else [suunta * (x0 + 0.5), suunta * (x0 + 1.95)]
	for x: float in paat:
		B.mesh(_lava.stage, B.boxm(Vector3(0.09, 0.09, 1.1)), Vector3(x, p.y - 0.1, 0.52), puu.darkened(0.3))
		B.tube(_lava.stage, Vector3(x, p.y - 0.12, 0.95), Vector3(x, p.y - 0.95, 0.02), 0.04, puu.darkened(0.35))
	var ulko: Array = paat if i == 0 else [paat[1]]
	for x: float in ulko:
		B.mesh(_lava.stage, B.cyl(0.035, 0.04, 1.0), Vector3(x, p.y + 0.48, 0.98), puu.darkened(0.15))
		B.tube(_lava.stage, Vector3(x, p.y + 0.9, 0.98), Vector3(x, p.y + 1.05, 0.0), 0.014, Color(0.85, 0.78, 0.55))


## Hahmon juuri (jalkojen taso) nykyisessä otteessa: lavalla seisoo sen päällä, otteessa roikkuu kahden otteen välissä.
func _juuren_paikka() -> Vector3:
	var h: Dictionary = _holds[_cur]
	var p := _seinalla(h.p)
	if h.landing:
		var sivu := 0.0 if _cur == 0 else signf(p.x) * LAVA_X
		return Vector3(p.x + sivu, p.y - LAVA_DY, VARTALO_Z + 0.05 if _cur < _holds.size() - 1 else -0.5)
	var y := p.y - ROIKKU
	if _cur <= HOLDS_PER:  # alin lava on suoraan alla: jalat eivät mene sen läpi
		y = maxf(y, -LAVA_DY)
	return Vector3(p.x * 0.5, y, VARTALO_Z)


func _kaden_kohde(lr: String) -> Vector3:
	var s := 1.0 if lr == "_r" else -1.0
	var p := _seinalla(_holds[_cur].p)
	if _holds[_cur].landing:
		return _juuren_paikka() + Vector3(s * 0.26, 0.95, 0.0)
	var oma := signf(p.x) == s
	if oma:
		return p
	# Toinen käsi: edellinen ote, jos se on olkavarren mitassa, muuten seinän hylly vartalon sivulla.
	var e := _seinalla(_holds[_edel].p)
	if not _holds[_edel].landing and signf(e.x) == s and p.y - e.y < 0.95:
		return e
	return Vector3(_juuren_paikka().x + s * 0.3, p.y - 0.42, 0.0)


func _paivita_hahmo(delta: float) -> void:
	var putoaa := _fall_t > 0.0
	var lavalla: bool = _holds[_cur].landing
	var tahti := 1.0 - exp(-delta * 9.0)
	if putoaa:
		var f := clampf(_fall_t / 0.9, 0.0, 1.0)
		var alku := _seinalla(_fall_from) + Vector3(0, -ROIKKU, VARTALO_Z)
		_juuri = _juuren_paikka().lerp(alku, f * f) + Vector3(0, 0, 0.35 * sin(f * PI))
	else:
		_juuri = _juuri.lerp(_juuren_paikka(), tahti)
	_me.position = _juuri
	_me.rotation.y = PI * 0.92 if _top else 0.0  # -Z = kasvot seinään; huipulla kääntyy katsomaan maisemaa
	if putoaa or lavalla:
		for lr: String in ["_l", "_r"]:
			_me.clear_ik_chain("arm" + lr)
			_me.clear_ik_chain("leg" + lr)
			_kasi[lr] = _kaden_kohde(lr)
		_me.play("Jump" if putoaa else ("Dance" if _top else "Idle"), 0.15)
		return
	_me.play("Idle", 0.2)
	var inv: Transform3D = _me.transform.affine_inverse()
	var vapina := 0.012 * (1.0 - _stamina) * sin(_t * 31.0)
	for lr: String in ["_l", "_r"]:
		var s := 1.0 if lr == "_r" else -1.0
		_kasi[lr] = (_kasi[lr] as Vector3).lerp(_kaden_kohde(lr), 1.0 - exp(-delta * 13.0))
		# Ranne otteen alapuolella ja irti seinästä: sormet ylös otteen päälle, kämmen seinään.
		var ranne: Vector3 = _kasi[lr] + Vector3(vapina, -0.075, 0.125)
		_me.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, inv * ranne, inv * (_juuri + Vector3(s * 0.75, 0.95, 0.25)))
		_me.set_ik_orient("arm" + lr, Pose.palm_basis(_me, lr, Vector3(-s * 0.1, 1.0, -0.35), Vector3(0, -0.2, -1)), 1.0)
		# Jalat seinää vasten: saman puolen jalka ylempänä kuin käsi on alempana.
		var yla := 0.42 if signf(_seinalla(_holds[_cur].p).x) != s else 0.12
		var jalka := Vector3(_juuri.x + s * 0.17, _juuri.y + yla, 0.24)
		_me.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, inv * jalka, inv * (_juuri + Vector3(s * 0.5, yla + 0.55, -0.2)))


func _paivita_kamera() -> void:
	var y := -_cam / M
	var c: Camera3D = _lava.cam
	c.position = Vector3(0.5 + 0.12 * sin(_t * 0.4), y - 0.55, 6.9)
	c.look_at(Vector3(0.05, y + 0.25, 0.0))


# --- Piirto -------------------------------------------------------------------------------

func _draw_root() -> void:
	# Ulottuvilla olevat otteet: hohtava rengas, löysä ote punaisena.
	var cur: Vector2 = _holds[_cur].p
	for i in _holds.size():
		var near: bool = _holds[i].p.distance_to(cur) <= REACH and i > _cur
		if not near or _top or _fall_t > 0.0:
			continue
		var p := _screen(_holds[i].p)
		if p == Vector2.INF:
			continue
		var col := Color(1.0, 0.45, 0.32) if _holds[i].loose else Color(1.0, 0.95, 0.5)
		var osoitettu := p.distance_to(_mouse) < 40.0
		var a := (0.95 if osoitettu else 0.55) + 0.2 * sin(_t * 5.0)
		Roiskeet.tapla(_root, p, 58.0 if osoitettu else 44.0, Color(col, 0.3 * a))
		_root.draw_arc(p, 27.0 + 2.0 * sin(_t * 5.0), 0.0, TAU, 40, Color(col, a), 3.0, true)
		if _holds[i].landing:
			_root.draw_string_outline(ThemeDB.fallback_font, p + Vector2(-60, -38), "LAVA", HORIZONTAL_ALIGNMENT_CENTER, 120, 18, 6, Color(0.1, 0.08, 0.06, a))
			_root.draw_string(ThemeDB.fallback_font, p + Vector2(-60, -38), "LAVA", HORIZONTAL_ALIGNMENT_CENTER, 120, 18, Color(col, a))
	# Taivasraita ja kyltti ylhäällä: matka-asteikko vasemmalla.
	var prog := clampf(-_holds[_cur].p.y / (STAGE_H * STAGES), 0.0, 1.0)
	MG.box(_root, Rect2(30, 120, 24, 480), Color(0.14, 0.12, 0.1), 6, 0, Color.WHITE, 2)
	MG.ball(_root, Vector2(42, 600.0 - 480.0 * prog), 14.0, Color(1.0, 0.8, 0.3), 0.6)
	# Voimamittari.
	MG.sign(_root, Rect2(W - 330, 40, 280, 40), "VOIMAT", Color(0.14, 0.12, 0.1), Color(1.0, 0.9, 0.5), 22, Color(0.8, 0.7, 0.4))
	MG.box(_root, Rect2(W - 330, 88, 280, 26), Color(0.14, 0.12, 0.1), 8, 0, Color.WHITE, 2)
	MG.box(_root, Rect2(W - 326, 92, 272.0 * clampf(_stamina, 0.0, 1.0), 18), Color(0.4, 0.8, 0.35) if _stamina > 0.3 else Color(0.9, 0.35, 0.25), 6)
	if _falls > 0:
		MG.sign(_root, Rect2(100, 40, 240, 40), "PUTOAMISIA %d" % _falls, Color(0.14, 0.12, 0.1), Color.WHITE, 20, Color(0.8, 0.7, 0.4))
	if _msg_t > 0.0:
		MG.sign(_root, Rect2(W / 2.0 - 300, 100, 600, 56), _msg, Color(0.14, 0.12, 0.1, 0.92), Color.WHITE, 24, Color(0.8, 0.7, 0.4))
	MG.sparks_draw(_root, _sparks)
