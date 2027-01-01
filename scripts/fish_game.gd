extends Node3D
## Kalastus soutuveneellä Likasella: laiturista vesille, soudetaan (W/S airot, A/D käännös) kalaparvien
## kohdalle (renkaat ja kuplat pinnalla), heitetään virveli (pidä E: heiton pituus, päästä: heitto), odotetaan
## nykäisyä (koho sukeltaa: E heti, muuten kala vie syötin) ja väsytetään kala: pidä E kelataksesi. Siiman
## kireys pidetään vihreällä: liian kireä katkeaa, liian löysä ja kala karkaa. Isot kalat (hauki) rimpuilevat
## rajummin ja ovat useammin kaukana rannasta ja parvien luona. F soutaa takaisin laiturille ja lopettaa.
## Humala tärisyttää kelauskättä ja veneen ohjausta.
## mokki.gd:n lapsi identiteettimuunnoksella: koordinaatit ovat mökin paikallisia (Mokki.h(), vesi Mokki.water_level()).
## finished(catch): [{"nom", "name", "kg"}, ...]

signal finished(catch: Array)

const Roiskeet := preload("res://scripts/roiskeet.gd")
const Kala := preload("res://scripts/kala3d.gd")
const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Soutuvene := preload("res://scripts/soutuvene.gd")
const Vapa := preload("res://scripts/vapa.gd")
## Peliohjaimen poikkeukset (syote.gd): vasen tatti on portaaton.
const OHJAIN := {"analogi": true}

const MAX_SPEED := 2.4
const ROW_ACCEL := 1.8
const DRAG := 0.45
const TURN := 0.9
const CAST_MIN := 4.0
const CAST_MAX := 17.0
## Lajit (Mokki.FISH:n nimet) ja voima: rimpuilun rajuus ja väsytyksen pituus.
const POWER := {"särki": 0.25, "ahven": 0.4, "lahna": 0.6, "made": 0.65, "hauki": 1.0}
const JUNK_CHANCE := 0.08

var drunk := 0.0
var catch: Array = []

var _wl := 0.0             # vedenpinta (mökin paikallinen y)
var _lake := -1
var _pos := Vector3.ZERO   # veneen paikka vedessä (y = pinta)
var _yaw := 0.0            # veneen keula -Z:n suuntaan kiertokulmalla
var _speed := 0.0
var _turn_v := 0.0
var _row_t := 0.0
var _state := "row"        # row | charge | wait | bite | reel | end
var _charge := 0.0
var _t := 0.0
var _bite_at := 0.0
var _fish := {}
var _dist := 0.0           # kalan etäisyys veneestä väsytyksessä
var _tension := 0.3
var _slack_t := 0.0
var _surge := 0.0
var _surge_t := 0.0
var _end_t := 0.0
var _shoals: Array[Vector3] = []
var _shoal_nodes: Array[Node3D] = []
var _bob := Vector3.ZERO
var _msg_t := 0.0
var _saalis: Node3D  # juuri saatu kala siiman päässä (_nosta_kala)
var _saalis_t := 0.0
var _saalis_pit := 0.3
var _saalis_alku := Vector3.ZERO
var _kamera_heti := false  # leikkaus takaisin veneen taakse ilman ajoa

var _boat: Node3D
var _oars: Array[Node3D] = []
var _rower: Node3D
var _rod: Node3D
var _bobber: Node3D
var _line: MeshInstance3D
var _line_mesh: ImmediateMesh
var _cam: Camera3D
var _ui: CanvasLayer
var _hint: Control  # näppäinohjeet hattuina (hint_bar.gd)
var _msg: Label
var _bag_label: Label
var _bar_bg: ColorRect
var _bar: ColorRect
var _green: ColorRect
var _needle: ColorRect
var _power: ColorRect
var _dist_label: Label


## Laiturin pää ja suunta järvelle (oletus Likasen laituri; Keskimmäisellä mokki.north_dock).
var dock := Mokki.DOCK_LOCAL
var dock_dir := Vector2(0, 1)


func _ready() -> void:
	add_to_group("ohjain")
	_lake = Mokki.water_at(dock.x + dock_dir.x * 2.0, dock.z + dock_dir.y * 2.0)
	_wl = Mokki.water_level(_lake) if _lake >= 0 else Mokki.water_y()
	var sd := dock_dir.orthogonal()
	_pos = Vector3(dock.x + sd.x * 1.8 + dock_dir.x, _wl, dock.z + sd.y * 1.8 + dock_dir.y)
	_yaw = atan2(-dock_dir.x, -dock_dir.y)  # keula järvelle
	_boat = Node3D.new()
	add_child(_boat)
	_oars = Soutuvene.rakenna(_boat)
	_rower = Looks.make(_boat, Looks.player())
	Looks.add_cap(_rower)
	Soutuvene.istu(_rower)  # kasvot keulaan päin, jotta pelaaja näkee soutajan selän ja menosuunnan
	_rod = Node3D.new()
	_boat.add_child(_rod)
	Vapa.virveli(_rod)
	# Tyvi sylissä vatsan edessä ja vapa niin pystyssä, että kyynärvarret tulevat siihen poikittain (ranteet suorina).
	_rod.position = Vector3(0.0, 0.42, Soutuvene.TUHTO.y - 0.31)
	_rod.rotation = Vector3(-0.7, 0, 0)  # kärki keulaan (-Z), heiton suuntaan
	_rod.visible = false
	_bobber = Node3D.new()
	add_child(_bobber)
	B.mesh(_bobber, B.sphere(0.07, 8), Vector3(0, 0.03, 0), Color(0.95, 0.15, 0.1))
	B.mesh(_bobber, B.sphere(0.05, 8), Vector3(0, 0.1, 0), Color(0.95, 0.95, 0.95))
	B.mesh(_bobber, B.cyl(0.008, 0.008, 0.12, 4), Vector3(0, 0.18, 0), Color(0.95, 0.9, 0.2))
	_bobber.visible = false
	_line_mesh = ImmediateMesh.new()
	_line = MeshInstance3D.new()
	_line.mesh = _line_mesh
	_line.material_override = B.unshaded(Color(0.9, 0.9, 0.85, 0.8))
	add_child(_line)
	_cam = Camera3D.new()
	_cam.fov = 65.0
	_cam.far = 1500.0
	add_child(_cam)
	_cam.current = true
	_spawn_shoals()
	_build_ui()
	_say("Soutuvene Likasella. %s/%s airot, %s/%s käännös. Soutele kalaparven kohdalle (renkaat pinnalla)." % [
		Settings.napin_nimi("forward"), Settings.napin_nimi("back"), Settings.napin_nimi("left"), Settings.napin_nimi("right")], 4.5)


func _spawn_shoals() -> void:
	var tries := 0
	while _shoals.size() < 5 and tries < 400:
		tries += 1
		var p := _pos + Vector3(randf_range(-70, 70), 0, randf_range(0, 110))
		if Mokki.water_at(p.x, p.z) != _lake or _shore_dist(p) < 8.0:
			continue
		p.y = _wl
		_shoals.append(p)
		var n := Node3D.new()
		n.position = p
		add_child(n)
		for r in 3:
			var ring := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.9 + r * 0.9
			tm.outer_radius = 1.0 + r * 0.9
			tm.rings = 24
			tm.ring_segments = 4
			ring.mesh = tm
			ring.scale = Vector3(1, 0.05, 1)
			ring.material_override = B.unshaded(Color(0.85, 0.92, 0.95, 0.35))
			ring.position.y = 0.02
			n.add_child(ring)
		_shoal_nodes.append(n)


## Etäisyys rantaan (karkea: säteittäinen haku 8 suuntaan).
func _shore_dist(p: Vector3) -> float:
	for r in [2.0, 4.0, 8.0, 14.0, 20.0, 30.0]:
		for k in 8:
			var a := k * TAU / 8.0
			if Mokki.water_at(p.x + cos(a) * r, p.z + sin(a) * r) != _lake:
				return r
	return 40.0


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 15
	add_child(_ui)
	_hint = preload("res://scripts/hint_bar.gd").new()  # näppäinohjeet hattuina, näppäimet asetuksista
	_hint.compact = true
	_hint.centered = true
	_ui.add_child(_hint)
	_msg = _mk_label(Vector2(0, 90), 32, HORIZONTAL_ALIGNMENT_CENTER)
	_bag_label = _mk_label(Vector2(20, 14), 24, HORIZONTAL_ALIGNMENT_LEFT)
	_dist_label = _mk_label(Vector2(0, 470), 24, HORIZONTAL_ALIGNMENT_CENTER)
	_bar_bg = ColorRect.new()
	_bar_bg.color = Color(0, 0, 0, 0.6)
	_bar_bg.position = Vector2(390, 510)
	_bar_bg.size = Vector2(500, 36)
	_ui.add_child(_bar_bg)
	_green = ColorRect.new()
	_green.color = Color(0.2, 0.7, 0.3, 0.8)
	_green.position = Vector2(390 + 500 * 0.35, 510)
	_green.size = Vector2(500 * 0.45, 36)
	_ui.add_child(_green)
	_bar = ColorRect.new()
	_bar.color = Color(0.9, 0.2, 0.15, 0.8)
	_bar.position = Vector2(390 + 500 * 0.9, 510)
	_bar.size = Vector2(50, 36)
	_ui.add_child(_bar)
	_needle = ColorRect.new()
	_needle.color = Color(1, 1, 1)
	_needle.size = Vector2(6, 48)
	_ui.add_child(_needle)
	_power = ColorRect.new()
	_power.color = Color(1.0, 0.8, 0.2)
	_power.position = Vector2(390, 560)
	_power.size = Vector2(0, 14)
	_ui.add_child(_power)
	_show_bar(false)


func _mk_label(pos: Vector2, size: int, align: HorizontalAlignment) -> Label:
	return B.ui_label(_ui, pos, size, align)


func _show_bar(on: bool) -> void:
	for c in [_bar_bg, _green, _bar, _needle]:
		c.visible = on


func _say(text: String, t := 2.5) -> void:
	_msg.text = text
	_msg_t = t


func _process(delta: float) -> void:
	_t += delta
	_msg_t -= delta
	if _msg_t <= 0.0:
		_msg.text = ""
	for n in _shoal_nodes:
		for i in n.get_child_count():
			var r := n.get_child(i) as Node3D
			var k := fmod(_t * 0.4 + i / 3.0, 1.0)
			r.scale = Vector3(0.5 + k, 0.05, 0.5 + k)
	_row(delta)
	_paivita_saalis(delta)
	match _state:
		"row":
			_hint.set_text("%s soutu   %s käännös   %s heitä virveli (pidä pohjassa)   %s takaisin laiturille" % [
				Settings.pair("forward", "back"), Settings.pair("left", "right"), Settings.cap("interact"), Lopetus.cap()])
			if Input.is_action_just_pressed("interact") and absf(_speed) < 0.6:  # aloittava E (pohjassa) ei heitä heti
				_state = "charge"
				_charge = 0.0
				_rod.visible = true
			elif Input.is_action_just_pressed("interact"):
				_say("Pysäytä vene ennen heittoa.", 1.5)
		"charge":
			_charge = minf(_charge + delta * 0.8, 1.0)
			_power.size.x = 500.0 * _charge
			_hint.set_text("%s päästä irti: heitto (%d m)" % [Settings.cap("interact"), roundi(lerpf(CAST_MIN, CAST_MAX, _charge))])
			if not Input.is_action_pressed("interact"):
				_cast()
		"wait":
			_hint.set_text("Odota nykäisyä... (soutaminen kelaa siiman sisään)")
			_bobber.position = _bob + Vector3(0, sin(_t * 2.0) * 0.02, 0)
			if absf(_speed) > 0.8:
				_reel_in("Kelasit siiman sisään.")
			elif _t >= _bite_at:
				_state = "bite"
				_bite_at = _t + lerpf(0.9, 0.6, drunk)
				Sfx.play("airo", -3.0, 1.3)
				_roiskahdus(0.8)
				_say("NYKÄISY! Nyt %s!" % Settings.nappi("interact"), 1.0)
			elif fmod(_t, 3.0) < delta and randf() < 0.35:
				_bobber.position.y -= 0.05  # pikku nypläys
		"bite":
			_bobber.position = _bob + Vector3(0, -0.12 + sin(_t * 30.0) * 0.04, 0)
			_hint.set_text("%s tartu!" % Settings.cap("interact"))
			if Input.is_action_just_pressed("interact"):
				_hook()
			elif _t > _bite_at:
				_reel_in(["Kala vei syötin.", "Liian myöhään. Mato meni.", "Koho pomppasi takaisin tyhjänä."].pick_random())
		"reel":
			_reel(delta)
		"end":
			_end_t -= delta
			if _end_t <= 0.0:
				finished.emit(catch)
				queue_free()
				return
	if _state in ["row", "wait"] and Lopetus.pyydetty():
		_state = "end"
		_end_t = 1.2
		_rod.visible = false
		_bobber.visible = false
		_say("Soudat takaisin laiturille." if not catch.is_empty() else "Soudat tyhjin käsin laiturille.", 1.5)
	_update_line()
	var names := []
	for c in catch:
		names.append("%s %s kg" % [c.nom, ("%.1f" % c.kg).replace(".", ",")])
	_bag_label.text = "Saalis: " + (", ".join(names) if not names.is_empty() else "–")
	if _state != "charge":
		_power.size.x = 0.0


## Soutu: W/S airoilla, A/D kääntää (toinen airo vetää). Ranta pysäyttää. Kamera veneen takaa.
func _row(delta: float) -> void:
	var fwd_in := 0.0
	var turn_in := 0.0
	if _state in ["row", "wait"]:
		fwd_in = Input.get_axis("back", "forward")
		turn_in = Input.get_axis("right", "left")
	var wob := sin(_t * 0.8) * 0.35 * drunk
	_speed = move_toward(_speed, fwd_in * MAX_SPEED, (ROW_ACCEL if absf(fwd_in) > 0.1 else DRAG) * delta)
	_turn_v = lerpf(_turn_v, (turn_in + wob) * TURN, 1.0 - exp(-3.0 * delta))
	_yaw += _turn_v * delta
	var fwd := Vector3(-sin(_yaw), 0, -cos(_yaw))
	var next := _pos + fwd * _speed * delta
	if Mokki.water_at(next.x, next.z) != _lake or Mokki.water_at(next.x + fwd.x * 1.8, next.z + fwd.z * 1.8) != _lake:
		if absf(_speed) > 1.0:
			Sfx.play("body_fall", -10.0, 1.4)
			_say("Kolahti rantaan.", 1.2)
		_speed = -_speed * 0.3
	else:
		_pos = next
	var rowing := absf(fwd_in) > 0.1 or absf(turn_in) > 0.1
	var vetoja := floorf(_row_t)
	if rowing:
		_row_t += delta * 0.6 * (-1.0 if fwd_in < -0.1 else 1.0)  # 0,6 vetoa sekunnissa; taaksepäin airot kiertävät toisin päin
	if rowing and floorf(_row_t) != vetoja:
		Sfx.play("airo", -8.0)
	_boat.position = _pos + Vector3(0, 0.12 + sin(_t * 1.3) * 0.03, 0)
	_boat.rotation = Vector3(sin(_t * 0.9) * 0.02, _yaw, sin(_t * 1.1) * 0.03 + _turn_v * 0.04)
	# Käännös paikallaan: vain ulompi airo vetää.
	pose(rowing and (turn_in < 0.1 or absf(fwd_in) > 0.1), rowing and (turn_in > -0.1 or absf(fwd_in) > 0.1))
	var back := -fwd
	var cam_to := _pos + fwd * 3.0 + Vector3(0, 0.6, 0)
	var want := _pos + back * 6.5 + Vector3(0, 3.4, 0)
	if _state in ["wait", "bite", "reel"]:
		cam_to = (_pos + _bob) / 2.0
		want = _pos - (_bob - _pos).normalized() * 5.0 + Vector3(0, 3.0, 0)
	var leikkaus := _t <= 0.1 or _kamera_heti
	_kamera_heti = false
	if is_instance_valid(_saalis):
		leikkaus = _saalis_t < delta * 2.0
		var sivu := fwd.cross(Vector3.UP)
		var karki := to_local(_rod.to_global(Vector3(0, Vapa.PITUUS, 0)))
		var kala := karki - Vector3(0, 0.42 + _saalis_pit * 0.5, 0)  # kalan keskikohta: katse sen ja soutajan kasvojen väliin
		cam_to = kala.lerp(_pos + Vector3(0, 1.0, 0) - fwd * 0.3, 0.42)
		want = kala + fwd * (1.0 + _saalis_pit * 0.9) + sivu * 1.35 - Vector3(0, 0.25, 0)
	_cam.position = want if leikkaus else _cam.position.lerp(want, 1.0 - exp(-3.0 * delta))
	_cam.look_at(to_global(cam_to), Vector3.UP)


## Airot ja soutaja soudun vaiheeseen _row_t (1 = yksi veto): kädet airoissa tai heiton aikana vavassa.
func pose(vasen: bool, oikea: bool) -> void:
	var heittaa := _rod.visible
	if heittaa:
		Soutuvene.airot(_oars, 0.5)  # lavat taakse ja kahvat eteen pois vavan tieltä
	else:
		Soutuvene.airot(_oars, _row_t, [vasen, oikea])
	Soutuvene.istu(_rower, 0.5 - 0.5 * cos(_row_t * TAU) if (vasen or oikea) and not heittaa else 0.25)
	if not heittaa:
		Soutuvene.tartu(_rower, _oars)
		return
	# Virveli: oikea käsi kelan yläpuolella ja vasen vavan tyvessä, peukalot ylöspäin.
	for o: Array in [["_r", 1.0, Vapa.OIKEA], ["_l", -1.0, Vapa.VASEN]]:
		var sormet := Vector3(-0.5 * o[1], 0.25, -0.87)  # kyynärvarren suunta: ranteet pysyvät suorina
		Soutuvene.ota(_rower, o[0], _rod.transform * Vector3(0, o[2].x, 0), _rod.basis.y, o[2].y, _rod.basis.y.cross(sormet) * o[1], sormet, Vector3(0.4 * o[1], 0.3, Soutuvene.TUHTO.y))


func _cast() -> void:
	var fwd := Vector3(-sin(_yaw), 0, -cos(_yaw))
	var side := fwd.cross(Vector3.UP)
	var d := lerpf(CAST_MIN, CAST_MAX, _charge) * randf_range(0.9, 1.05)
	var dir := (fwd + side * randf_range(-0.25, 0.25) * (1.0 + drunk)).normalized()
	_bob = _pos + dir * d
	if Mokki.water_at(_bob.x, _bob.z) != _lake:
		_say("Heitto meni rantaruovikkoon! Kelaa ja yritä uudestaan.", 2.0)
		_rod.visible = false
		_state = "row"
		return
	_bob.y = _wl
	_bobber.position = _bob
	_bobber.visible = true
	Sfx.play("whoosh", -6.0, 0.8)
	Sfx.play("airo", -8.0, 1.4)
	_roiskahdus(0.7)
	# Kalaparven lähellä nappaa nopeasti, muualla odotellaan.
	var near := 99.0
	for sh in _shoals:
		near = minf(near, Vector2(sh.x - _bob.x, sh.z - _bob.z).length())
	_bite_at = _t + (randf_range(1.5, 4.5) if near < 5.0 else randf_range(7.0, 16.0))
	_state = "wait"
	_fish = _pick_fish(near < 5.0, _shore_dist(_bob))


func _pick_fish(shoal: bool, shore: float) -> Dictionary:
	if randf() < JUNK_CHANCE:
		return {"junk": true, "power": 0.2}
	# Painotus: rannan lähellä pikkukalaa, ulompana ja parvella isompaa (hauki).
	var weights := {"särki": 3.0, "ahven": 3.0, "lahna": 1.0 + shore / 20.0, "made": 0.6 + shore / 30.0,
		"hauki": 0.3 + shore / 15.0 + (1.2 if shoal else 0.0)}
	var total := 0.0
	for k in weights:
		total += weights[k]
	var r := randf() * total
	var nom := "särki"
	for k in weights:
		r -= weights[k]
		if r <= 0.0:
			nom = k
			break
	for f in Mokki.FISH:
		if f.nom == nom:
			var kg: float = f.kg * randf_range(0.6, 1.7) * (1.25 if shoal else 1.0)
			return {"nom": nom, "name": f.name, "kg": kg, "power": minf(POWER[nom] * clampf(kg / f.kg, 0.7, 1.3), 1.15)}
	return {"junk": true, "power": 0.2}


func _hook() -> void:
	_state = "reel"
	_dist = Vector2(_bob.x - _pos.x, _bob.z - _pos.z).length()
	_tension = 0.5
	_slack_t = 0.0
	_surge_t = 0.8
	_show_bar(true)
	Sfx.play("alert", -6.0, 1.5)
	_say("Tärppi! Pidä %s pohjassa: kelaa. Kireys vihreällä!" % Settings.nappi("interact"), 2.0)


## Väsytys: E kelaa (kireys nousee, kala lähestyy vihreällä), irti päästäminen löysää. Kala rimpuilee
## satunnaisin syöksyin (vetää siimaa ulos ja kiristää). Katkeaa punaisella, karkaa löysällä.
func _reel(delta: float) -> void:
	var p: float = _fish.power
	var reeling := Input.is_action_pressed("interact")
	_surge_t -= delta
	if _surge_t <= 0.0:
		_surge_t = randf_range(0.6, 2.2) / (0.5 + p)
		_surge = randf_range(0.4, 1.0) * p
		Sfx.play("airo_kova", -8.0, randf_range(1.0, 1.2))
		_roiskahdus(0.6 + _surge * 1.4)
		if _surge > 0.35:
			Sfx.play("kela", -10.0, randf_range(0.95, 1.1))  # kala vie siimaa: kelan räikkä
	_surge = move_toward(_surge, 0.0, delta * 1.2)
	var shake := (sin(_t * 17.0) * 0.5 + sin(_t * 7.3)) * 0.04 * drunk
	_tension += ((0.55 if reeling else -0.7) + _surge * 0.9 + shake * 10.0) * delta
	_tension = clampf(_tension, 0.0, 1.05)
	var green := _tension >= 0.35 and _tension <= 0.8
	if reeling and green:
		_dist -= (3.6 - p * 1.3) * delta
	_dist += _surge * 0.9 * delta
	_slack_t = _slack_t + delta if _tension < 0.15 else 0.0
	# Koho ja kala lähestyvät venettä.
	var to_boat := Vector3(_pos.x - _bob.x, 0, _pos.z - _bob.z)
	var cur := to_boat.length()
	if cur > 0.01:
		_bob += to_boat / cur * (cur - maxf(_dist, 0.8))
	_bob.y = _wl
	_bobber.position = _bob + Vector3(sin(_t * 9.0) * 0.1 * p, -0.05, cos(_t * 11.0) * 0.1 * p)
	_needle.position = Vector2(390 + 500 * clampf(_tension, 0.0, 1.0) - 3, 504)
	_dist_label.text = "%.1f m" % maxf(_dist, 0.0)
	_hint.set_text("%s kelaa (pidä pohjassa, päästä: löysää) – pidä neula vihreällä" % Settings.cap("interact"))
	if _tension >= 1.0:
		Sfx.play("kela", 0.0)
		_end_reel("PAM! Siima katkesi. " + ("Se oli iso..." if p > 0.7 else "Liian kireällä."))
	elif _slack_t > 1.6:
		_end_reel("Siima löystyi ja kala karkasi.")
	elif _dist <= 0.9:
		_land()


func _land() -> void:
	if _fish.get("junk", false):
		Sfx.play("roiske", -1.0)
		_end_reel("Vedit ylös %s. Ei syötävää." % Mokki.FISH_JUNK.pick_random())
		return
	_roiskahdus(1.6)
	Sfx.palaute("onnistuminen")
	catch.append({"nom": _fish.nom, "name": _fish.name, "kg": _fish.kg})
	var big := " Komea!" if _fish.nom == "hauki" or _fish.kg > 1.5 else ""
	_end_reel("Sait %s! %s kg.%s" % [_fish.name, ("%.1f" % _fish.kg).replace(".", ","), big])
	_nosta_kala()


## Saalis nousee vedestä siiman päässä keulan päälle ja sätkii: lähikuva edestä, soutaja vapoineen kalan takana.
func _nosta_kala() -> void:
	_saalis_pois()
	_saalis = Node3D.new()
	_saalis.position = _bob
	add_child(_saalis)
	_saalis_pit = clampf(0.16 + pow(float(_fish.kg), 0.33) * 0.32, 0.2, 0.85)
	var k := Kala.luo(_saalis, _fish.nom, _saalis_pit)
	k.rotation.x = PI  # koukku suussa: pää ylös, pyrstö alas; solmun origo suussa
	k.position.y = -_saalis_pit
	_saalis_t = 0.0
	_saalis_alku = _bob
	_rod.visible = true
	var ilm := _rower.get_node_or_null("Ilmeet")
	if ilm != null:
		ilm.hetki("hymy", 3.4)


func _saalis_pois() -> void:
	if is_instance_valid(_saalis):
		_saalis.queue_free()
		_saalis = null
		if _state == "row":
			_rod.visible = false
		_kamera_heti = true


func _paivita_saalis(delta: float) -> void:
	if not is_instance_valid(_saalis):
		return
	_saalis_t += delta
	if _saalis_t > 2.9 or _state != "row" or absf(_speed) > 0.5:  # soutamaan lähtevä pelaaja ei odota
		_saalis_pois()
		return
	var nousu := smoothstep(0.0, 0.5, _saalis_t)
	var satky := sin(_saalis_t * 19.0) * 0.32 * (1.0 - smoothstep(0.8, 2.0, _saalis_t))
	var heilu := sin(_saalis_t * 2.6) * 0.1 * (1.0 - 0.3 * _saalis_t)
	var karki := to_local(_rod.to_global(Vector3(0, Vapa.PITUUS, 0)))
	_saalis.position = _saalis_alku.lerp(karki + Vector3(heilu, -0.42, 0), nousu)
	_saalis.rotation = Vector3(satky * 0.5, _yaw + PI / 2.0 - 0.75 + sin(_saalis_t * 1.7) * 0.25, satky + heilu)
	if fmod(_saalis_t, 0.16) < delta and _saalis_t < 2.2:
		Roiskeet.polly3d(self, _saalis.position - Vector3(0, _saalis_pit, 0), Color(0.85, 0.93, 1.0), 4, 0.5, 0.022, false, -9.0, 0.5)


## Vesiroiske kohon kohdalla (kala, koho tai syöksy).
func _roiskahdus(voima: float) -> void:
	Roiskeet.polly3d(self, _bob + Vector3(0, 0.05, 0), Color(0.85, 0.93, 1.0), int(10 + voima * 16), 1.4 + voima, 0.03 + voima * 0.012,
		false, -9.0, 0.8)


func _end_reel(text: String) -> void:
	_say(text, 2.8)
	_reel_in("")


func _reel_in(text: String) -> void:
	if text != "":
		_say(text, 2.0)
	_state = "row"
	_bobber.visible = false
	_rod.visible = false
	_show_bar(false)
	_dist_label.text = ""


## Siima vavan kärjestä kohoon (taipuu keskeltä alas).
func _update_line() -> void:
	_line_mesh.clear_surfaces()
	var saalis := is_instance_valid(_saalis)
	if not (_bobber.visible or saalis) or not _rod.visible:
		return
	var tip := _rod.to_global(Vector3(0, Vapa.PITUUS, 0))
	tip = to_local(tip)
	var end := _saalis.position if saalis else _bobber.position + Vector3(0, 0.2, 0)
	_line_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	var sag := 0.0 if saalis else 0.6 if _state != "reel" else 0.1 + (1.0 - _tension) * 0.3
	var prev := tip
	for i in range(1, 11):
		var t := i / 10.0
		var q := tip.lerp(end, t) - Vector3(0, sin(t * PI) * sag, 0)
		_line_mesh.surface_add_vertex(prev)
		_line_mesh.surface_add_vertex(q)
		prev = q
	_line_mesh.surface_end()
