extends Node3D
## Tikanheitto mökin pihalla, minipeli: heittoviivalta katsotaan männyn tikkataulua, tähdätään hiirellä
## (kosketuksella vetämällä) ja heitetään vasemmalla napilla / E. Käsi huojuu, humalassa enemmän; oikea nappi
## pohjassa (kosketuksella Keskity) rauhoittaa hetkeksi. Kolme kierrosta, kolme tikkaa kierroksella; lopuksi
## verrataan Santun tulokseen. Taulu on oikean tikkataulun mittainen ja pisteytys kuten oikeassa (tuplat, triplat,
## bull). F lopettaa. mokki.gd:n lapsi identiteettimuunnoksella: koordinaatit ovat mökin paikallisia.
## finished(total, santtu): pelaajan ja Santun pisteet (total < 0 = lopetettiin kesken).
## mode "mokki": suomalainen mökkitikka toisessa männyssä: renkaat 1–10 kuin ampumataulussa (keskellä 10), viisi tikkaa
## kierroksella, kolme kierrosta, pisteet yhteen.
## Säännöt molemmissa: kisan aikana juodaan BEERS kaljaa (Santtu tarjoaa), tasaisesti heittojen väliin. Jokainen kalja
## nostaa pelin humalaa (drunk) BEER_DRUNK:lla imeytyen hetkessä: käsi ja koko kroppa huojuu enemmän, keskittyminen
## auttaa vähemmän, ja humalassa (yli LURCH_FROM) tulee satunnaisia isoja horjahduksia, jotka heilauttavat kuvaa ja
## tähtäystä. Juodut kaljat (beers) main.gd kirjaa tiloihin (_drink) pelin jälkeen, myös kesken lopetetusta.

signal finished(total: int, santtu: int)

const Roiskeet := preload("res://scripts/roiskeet.gd")
const Riemu := preload("res://scripts/riemu.gd")
const B := preload("res://scripts/build.gd")

## Sektorit ylhäältä myötäpäivään.
const ORDER := [20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5]
## Säteet metreinä (oikea tikkataulu): bull, ulkobull, triplan sisä/ulko, tuplan sisä/ulko, taulun reuna.
const R_BULL := 0.00635
const R_OUTER_BULL := 0.0159
const R_TRIPLE := [0.099, 0.107]
const R_DOUBLE := [0.162, 0.170]
const R_BOARD := 0.225
## Taulujen pinnan syvyydet (etupinta -Z): rungon etupinta z ≈ 0, värialueet FACE_Z ja numerot LABEL_Z. Välien on
## oltava millejä, ei kymmenyksiä: alle millin raot välkkyvät kaukaa ja liikkuessa (syvyystarkkuus ja varjot).
const FACE_Z := -0.004
const LABEL_Z := -0.008
const THROW_DIST := 2.37
const EYE_UP := 0.2  # silmät taulun keskustan yläpuolella
const DARTS := 3
const ROUNDS := 3
const SENS := 0.0009
const FLIGHT := 0.28
const M_R := 0.21  # mökkitikkataulun säde (Summer Sport -taulu 42 cm)
const M_RING := M_R / 10.0  # rengasväli: keskus 10, uloin 1
const M_DARTS := 5
const M_THROW_DIST := 5.0  # suomalaisen tikanheiton heittomatka miehillä (fi.wikipedia Tikanheitto)
const BEERS := 6  # pakolliset kaljat kisan aikana
const BEER_DRUNK := 0.12  # humalan nousu kaljasta (sama kuin main.gd _drink)
const ABSORB := 0.05  # humalan imeytyminen pelissä (humalaa / s)
const DRINK_TIME := 1.9  # kaljan juonti (s)
const LURCH_FROM := 0.3  # tästä humalasta alkaen isoja horjahduksia

## Taulun keskipiste ja kehys mökin koordinaateissa (mokki.gd asettaa ennen add_childia).
var board_center := Vector3.ZERO
var drunk := 0.0  # 0..1, humalatila lisää huojuntaa ja hajontaa
var mode := "darts"  # "darts" tai "mokki" (mökkitikka)

var _aim := Vector2.ZERO  # tähtäyspiste taulun tasossa (x oikealle, y ylös)
var _t := 0.0
var _focus := 0.0  # 0..1 keskittyminen (oikea nappi), kestää hetken
var _focus_left := 2.5
var _round := 0
var _dart := 0
var _rounds: Array = []  # kierrosten pisteet
var _thrown: Array = []  # taululla olevat tikat
var _flying: Dictionary = {}
var _phase := "aim"  # aim | fly | pause | end
var _pause_t := 0.0
var _santtu := 0
var _saved_cam := []
var _santtu_ennen := []  # Santun solmu, paikka ja animaatio ennen loppukuvaa
var beers := 0  # juodut kaljat (main.gd kirjaa tiloihin)
var _drunk_target := 0.0
var _drink_t := 0.0
var _bottle: Node3D
var _cam_base := Transform3D.IDENTITY
var _lurch := Vector2.ZERO  # horjahduksen siirtymä taulun tasossa (m)
var _lurch_v := Vector2.ZERO
var _lurch_cd := 4.0
var _base_fov := 26.0

var _cam: Camera3D
var _cross: Control
var _layer: CanvasLayer
var _title: Label
var _score_l: Label
var _sub: Label
var _sub_t := 0.0


func _ready() -> void:
	_cam = Camera3D.new()
	_cam.near = 0.05
	_cam.fov = 26.0  # taulu isona, kuin katse keskittyisi siihen
	add_child(_cam)
	var dist := M_THROW_DIST if mode == "mokki" else THROW_DIST
	if mode == "mokki":
		_cam.fov = 16.0  # viiden metrin päästä taulu näkyy pienempänä; kapeampi kuva pitää renkaat luettavina
	var eye := board_center + Vector3(0, EYE_UP, -dist)
	_cam.transform = Transform3D(Basis.looking_at(board_center + Vector3(0, 0.03, 0) - eye, Vector3.UP), eye)
	_cam_base = _cam.transform
	_base_fov = _cam.fov
	_cam.current = true
	_drunk_target = drunk
	_bottle = _bottle_mesh()
	_bottle.visible = false
	_cam.add_child(_bottle)
	_build_hud()
	_saved_cam = [CamCtl.yaw, CamCtl.pitch]
	CamCtl.need_mouse = true
	if Touch.active:
		Touch.look.connect(_move_aim)
		Touch.set_extra([[-1, "Keskity"]])
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_santtu = _simulate_santtu() if mode == "darts" else _simulate_santtu_mokki()
	if mode == "mokki":
		_say("Mökkitikka: kolme kierrosta, viisi tikkaa. Kymppi keskellä. Säännöt: kisan aikana juodaan kuusi kaljaa, Santtu tarjoaa!", 3.5)
	else:
		_say("Tikanheitto: kolme kierrosta, kolme tikkaa. Säännöt: kisan aikana juodaan kuusi kaljaa, Santtu tarjoaa!", 3.5)
	_phase = "pause"  # ensimmäinen kalja ennen ensimmäistä heittoa (_to_aim)
	_pause_t = 1.2


func _exit_tree() -> void:
	if not _santtu_ennen.is_empty() and is_instance_valid(_santtu_ennen[0]):
		_santtu_ennen[0].transform = _santtu_ennen[1]
		_santtu_ennen[0].play(_santtu_ennen[2], 0.0)
	CamCtl.need_mouse = false
	if Touch.active:
		Touch.look.disconnect(_move_aim)
		Touch.set_extra([])


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or _phase == "end" or Touch.active:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_move_aim(event.relative)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_throw()


func _move_aim(rel: Vector2) -> void:
	if get_tree().paused or _phase == "end":
		return
	var sens: float = SENS * Settings.get_v("mouse_sens")
	var inv := -1.0 if Settings.get_v("invert_y") else 1.0
	_aim += Vector2(rel.x, -rel.y * inv) * sens
	_aim = _aim.limit_length(R_BOARD + 0.1)


func _process(delta: float) -> void:
	_t += delta
	if Input.is_action_just_pressed("mount") and _phase != "end":
		_end(true)
		return
	if Input.is_action_just_pressed("interact") and _phase == "aim":
		_throw()
	# Keskittyminen: oikea nappi pohjassa rauhoittaa, mutta vain hetken (sitten käsi alkaa täristä).
	var hold: bool = (Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Touch.aim) and _phase == "aim"
	if hold and _focus_left > 0.0:
		_focus = move_toward(_focus, 1.0, delta * 3.0)
		_focus_left -= delta
	else:
		_focus = move_toward(_focus, 0.0, delta * 4.0)
		if not hold:
			_focus_left = minf(2.5, _focus_left + delta * 0.8)
	drunk = move_toward(drunk, minf(_drunk_target, 1.0), ABSORB * delta)
	_update_lurch(delta)
	match _phase:
		"fly":
			_update_flight(delta)
		"pause":
			_pause_t -= delta
			if _pause_t <= 0.0:
				if _round == 0 and _dart == 0 and _rounds.is_empty():
					_to_aim()
				else:
					_next_round()
		"drink":
			_update_drink(delta)
	_update_cam()
	_update_hud(delta)


## Heittovuoro, ellei ole kaljan aika: kaljat jaetaan tasaisesti heittojen väliin (ensimmäinen ennen ensimmäistä).
func _to_aim() -> void:
	var done := _round * _darts() + _dart
	if beers < BEERS and done >= (beers * _darts() * ROUNDS) / BEERS:
		_phase = "drink"
		_drink_t = 0.0
		_bottle.visible = true
		Sfx.play("tolkki", -5.0)
		_say("Santtu ojentaa kaljan (%d/%d). Kippis!" % [beers + 1, BEERS] if beers > 0 else "Santtu ojentaa kaljan. Kippis!", 1.8)
		return
	_phase = "aim"


## Kaljan juonti: pullo nousee kuvaan ja kallistuu suulle, katse nousee; lopuksi humala alkaa imeytyä.
func _update_drink(delta: float) -> void:
	var was := _drink_t
	_drink_t += delta
	if was < 0.5 and _drink_t >= 0.5:
		Sfx.play("kaato", -7.0)
	if _drink_t < DRINK_TIME:
		return
	_bottle.visible = false
	beers += 1
	_drunk_target += BEER_DRUNK
	if beers == BEERS:
		_say("Kuudes kalja alas. Nyt ei enää juoda, nyt heitetään!", 1.8)
	_to_aim()


## Iso horjahdus: humalassa satunnainen tönäisy, joka vaimenee jousena (heilahtaa yli ja takaisin).
func _update_lurch(delta: float) -> void:
	_lurch_v += (-16.0 * _lurch - 4.5 * _lurch_v) * delta
	_lurch += _lurch_v * delta
	if drunk < LURCH_FROM or _phase != "aim":
		return
	_lurch_cd -= delta * drunk
	if _lurch_cd > 0.0:
		return
	_lurch_cd = randf_range(1.6, 3.6)
	var dir := Vector2.from_angle(randf() * TAU)
	_lurch_v += dir * randf_range(0.35, 0.6) * drunk * (1.4 if mode == "mokki" else 1.0)
	Sfx.play("step_grass", -2.0, 0.7)
	if randf() < 0.4:
		_say(["Hups.", "Oho, maa kallistuu.", "Wuu-uu.", "Kuka liikutti taulua?"][randi() % 4], 1.2)


## Kamera huojuu humalan mukaan (koko kroppa), horjahdus kallistaa ja kaljan juonti nostaa katseen.
func _update_cam() -> void:
	var roll := sin(_t * 0.55) * 0.02 * drunk + _lurch.x * 0.5
	var pitch := sin(_t * 0.8 + 0.7) * 0.012 * drunk + _lurch.y * 0.25
	_cam.fov = _base_fov
	if _phase == "drink":
		# Juodessa katse irtoaa taulusta: kuvakulma levenee (kapealla tähtäyskuvalla pullo täyttäisi ruudun).
		var k := sin(clampf(_drink_t / DRINK_TIME, 0.0, 1.0) * PI)
		_cam.fov = lerpf(_base_fov, 62.0, minf(1.0, _drink_t * 3.0) * minf(1.0, (DRINK_TIME - _drink_t) * 3.0))
		pitch += 0.3 * k
		_bottle.position = Vector3(0.1 - 0.06 * k, -0.24 + 0.13 * k, -0.34)
		_bottle.rotation = Vector3(-0.2 + 1.15 * k, 0, -0.3 * (1.0 - k))
	_cam.transform = Transform3D(_cam_base.basis * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.FORWARD, roll), _cam_base.origin)


## Ruskea kaljapullo (0,33 l) lähikuvaan: runko, olka, kaula, kultainen korkki ja vaalea etiketti.
func _bottle_mesh() -> Node3D:
	var n := Node3D.new()
	var glass := Color(0.36, 0.2, 0.06)
	B.mesh(n, B.cyl(0.031, 0.031, 0.13, 20), Vector3(0, 0.065, 0), glass)
	B.mesh(n, B.cyl(0.013, 0.031, 0.04, 20), Vector3(0, 0.15, 0), glass)
	B.mesh(n, B.cyl(0.013, 0.013, 0.05, 16), Vector3(0, 0.195, 0), glass.lightened(0.08))
	B.mesh(n, B.cyl(0.0145, 0.0145, 0.012, 16), Vector3(0, 0.224, 0), Color(0.8, 0.66, 0.2))
	B.mesh(n, B.cyl(0.0318, 0.0318, 0.06, 20), Vector3(0, 0.07, 0), Color(0.92, 0.88, 0.72))
	B.mesh(n, B.cyl(0.0322, 0.0322, 0.012, 20), Vector3(0, 0.085, 0), Color(0.75, 0.1, 0.08))
	return n


## Huojunta: hengitys ja käden vapina, humalassa moninkertainen, keskittyessä pieni.
func _sway() -> Vector2:
	# Keskittyminen auttaa humalassa vähemmän (selvänä 0,3, täydessä humalassa 0,8 huojunnasta jää).
	var amp := (0.012 + 0.05 * drunk) * lerpf(1.0, 0.3 + 0.5 * drunk, _focus) * (1.5 if mode == "mokki" else 1.0)
	var shake := 0.0 if _focus_left > 0.0 else 0.006
	return Vector2(sin(_t * 1.3) + 0.5 * sin(_t * 3.1 + 1.0), cos(_t * 1.1) + 0.5 * sin(_t * 2.7)) * amp \
		+ Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake + _lurch


func _board_point(p: Vector2) -> Vector3:
	return board_center + Vector3(-p.x, p.y, 0)  # taulu katsoo -Z:aan: pelaajan oikea on mökin -X


func _throw() -> void:
	if _phase != "aim" or get_tree().paused:
		return
	var spread := (0.011 + 0.03 * drunk) * (1.6 if mode == "mokki" else 1.0)  # viisi metriä: hajonta isompi
	var hit := _aim + _sway() + Vector2(randfn(0.0, spread), randfn(0.0, spread))
	var dart := _dart_mesh()
	add_child(dart)
	_flying = {"node": dart, "from": _cam.position + Vector3(0.12, -0.15, 0.3), "hit": hit, "t": 0.0}
	_phase = "fly"
	Sfx.play("whoosh", -6.0, 1.4)


func _update_flight(delta: float) -> void:
	_flying.t += delta / (FLIGHT * 1.6 if mode == "mokki" else FLIGHT)
	var to := _board_point(_flying.hit) + Vector3(0, 0, -0.11)  # kärjen pää (-0,10 m) uppoaa sentin tauluun
	var k: float = minf(_flying.t, 1.0)
	var p: Vector3 = _flying.from.lerp(to, k) + Vector3(0, sin(k * PI) * 0.08, 0)
	var node: Node3D = _flying.node
	node.transform = Transform3D(Basis.looking_at(Vector3(0, 0, 1), Vector3.UP), p)  # kärki (-Z malli) tauluun
	if _flying.t < 1.0:
		return
	var res := score(_flying.hit) if mode == "darts" else score_mokki(_flying.hit)
	_thrown.append(node)
	if res[0] == 0:
		node.queue_free()  # ohi taulun: tikka putoaa nurmikolle
		_thrown.erase(node)
	if _rounds.size() <= _round:
		_rounds.append(0)
	_rounds[_round] += res[0]
	Sfx.play("step_wood" if res[0] > 0 else "step_grass", -4.0, 1.6)
	_say(res[1], 1.6)
	if res[0] > 0:  # sisalia pölähtää osumakohdasta
		Roiskeet.polly3d(self, to, Color(0.75, 0.62, 0.42), 7, 0.6, 0.008, false, -3.0, 0.5)
	_dart += 1
	if _dart >= _darts():
		_phase = "pause"
		_pause_t = 1.6
	else:
		_to_aim()


func _next_round() -> void:
	for d in _thrown:
		d.queue_free()
	_thrown.clear()
	_dart = 0
	_round += 1
	if _round >= ROUNDS:
		_end(false)
	else:
		_say("Kierros %d." % (_round + 1), 1.5)
		_to_aim()


func _darts() -> int:
	return M_DARTS if mode == "mokki" else DARTS


## Mökkitikan pisteet: renkaat 1–10 keskeltä ulos, kymppi keskellä (M_RING levyiset renkaat).
static func score_mokki(p: Vector2) -> Array:
	var r := p.length()
	if r > M_R:
		return [0, "Ohi taulun."]
	var n: int = 10 - int(r / M_RING)
	return [n, "KYMPPI!" if n == 10 else "%d" % n]


## Santtu heittää mökkitikkaa keskustaan vakaalla kädellä (5 x 3 tikkaa).
static func _simulate_santtu_mokki() -> int:
	var total := 0
	for i in M_DARTS * ROUNDS:
		total += score_mokki(Vector2(randfn(0.0, 0.06), randfn(0.0, 0.06)))[0]
	return total


## Pisteet ja selite osumakohdasta taulun tasossa (metreinä, x oikealle, y ylös).
static func score(p: Vector2) -> Array:
	var r := p.length()
	if r <= R_BULL:
		return [50, "BULLSEYE! 50"]
	if r <= R_OUTER_BULL:
		return [25, "Bull 25"]
	if r > R_DOUBLE[1]:
		return [0, "Ohi taulun." if r > R_BOARD else "Reunaan, ei pisteitä."]
	var a := fposmod(90.0 - rad_to_deg(atan2(p.y, p.x)) + 9.0, 360.0)
	var n: int = ORDER[int(a / 18.0) % 20]
	if r > R_TRIPLE[0] and r <= R_TRIPLE[1]:
		return [n * 3, "Tripla %d = %d" % [n, n * 3]]
	if r > R_DOUBLE[0]:
		return [n * 2, "Tupla %d = %d" % [n, n * 2]]
	return [n, "%d" % n]


## Santtu heittää triplakahtakymppiä kohti vakaalla kädellä (tulos arvotaan ennen omaa vuoroa).
static func _simulate_santtu() -> int:
	var total := 0
	for i in DARTS * ROUNDS:
		var p := Vector2(0, 0.103) + Vector2(randfn(0.0, 0.035), randfn(0.0, 0.035))
		total += score(p)[0]
	return total


func _end(quit: bool) -> void:
	_phase = "end"
	var total := 0
	for s in _rounds:
		total += s
	if quit:
		_say("Lopetit tikanheiton.", 1.5)
	elif total > _santtu:
		_say("Yhteensä %d, Santtu %d. Voitit Santun!" % [total, _santtu], 3.0)
		Sfx.palaute("voitto")
	elif total == _santtu:
		_say("Yhteensä %d, Santtu %d. Tasapeli!" % [total, _santtu], 3.0)
		Sfx.palaute("onnistuminen")
	else:
		_say("Yhteensä %d, Santtu %d. Santtu vei tällä kertaa." % [total, _santtu], 3.0)
		Sfx.palaute("havio")
	if not quit:
		_santtu_kuvaan(total)
	get_tree().create_timer(3.8 if not quit else 0.8).timeout.connect(func() -> void:
		CamCtl.yaw = _saved_cam[0]
		CamCtl.pitch = _saved_cam[1]
		finished.emit(-1 if quit else total, _santtu)
		queue_free())


## Loppukuva: Santtu seisoo taulun vieressä, ja kamera loittonee niin, että tikat ja hän mahtuvat kuvaan. Voittanut Santtu
## tuulettaa, hävinnyt taputtaa.
func _santtu_kuvaan(total: int) -> void:
	var talo := get_parent()
	if talo == null or not talo.has_method("watcher_node"):
		return
	var s: Node3D = talo.watcher_node("santtu")
	if s == null or not s.is_visible_in_tree():
		return  # Santtu on asioilla
	_santtu_ennen = [s, s.transform, s.current()]
	var eye := _cam_base.origin
	var p := Vector3(board_center.x + 1.0, 0.0, board_center.z - 0.35)
	var maa: float = talo.call("h", p.x, p.z) if talo.has_method("h") else board_center.y - 1.5
	p.y = maa
	s.position = p
	s.rotation = Vector3(0, B.yaw_to(Vector3(eye.x - p.x, 0, eye.z - p.z)), 0)
	s.play("Idle", 0.0)
	_cross.visible = false
	_cam_base = Transform3D(Basis.looking_at(Vector3(board_center.x + 0.55, maa + 1.15, board_center.z) - eye, Vector3.UP), eye)
	create_tween().tween_property(self, "_base_fov", rad_to_deg(2.0 * atan(1.12 / absf(board_center.z - eye.z))), 0.5).set_trans(Tween.TRANS_SINE)
	Riemu.juhli(self, [s], 2 if total > _santtu else (3 if total < _santtu else 1), 3.2)


func _dart_mesh() -> Node3D:
	if mode == "mokki":
		return _mokki_dart_mesh()
	# Tikka: kärki +Z (look_at osoittaa -Z:n kohteeseen, joten malli rakennetaan -Z:aan).
	# Pelin mittakaavassa noin kaksinkertainen, jotta tikat erottuvat taulusta heittoviivalta.
	var d := Node3D.new()
	var s := 2.0
	B.mesh(d, B.cyl(0.0015 * s, 0.0005 * s, 0.03 * s, 6), Vector3(0, 0, -0.07 * s + 0.07), Color(0.8, 0.8, 0.82), Vector3(90, 0, 0))
	B.mesh(d, B.cyl(0.004 * s, 0.004 * s, 0.05 * s, 8), Vector3(0, 0, -0.035 * s + 0.07), Color(0.75, 0.62, 0.2), Vector3(90, 0, 0))
	B.mesh(d, B.cyl(0.0015 * s, 0.0015 * s, 0.04 * s, 6), Vector3(0, 0, 0.01 * s + 0.07), Color(0.1, 0.1, 0.1), Vector3(90, 0, 0))
	for k in 2:
		var fl := Vector3(0.024 * s if k == 0 else 0.002, 0.002 if k == 0 else 0.024 * s, 0.03 * s)
		B.mesh(d, B.boxm(fl), Vector3(0, 0, 0.03 * s + 0.07), Color(1.0, 0.85, 0.1))
	return d


## Jykevä mökkitikka (esikuva Tikkataulu.JPG): lyhyt paksu harmaa metallirunko, lyhyt kärki ja isot punaiset
## muoviset ristisulat (neljä siipeä). Kärki -Z:aan kuten _dart_mesh; pelin mittakaavassa noin kaksinkertainen.
func _mokki_dart_mesh() -> Node3D:
	var d := Node3D.new()
	var s := 2.2
	var metal := Color(0.5, 0.52, 0.55)
	var red := Color(0.86, 0.12, 0.1)
	B.mesh(d, B.cyl(0.0022 * s, 0.0008 * s, 0.022 * s, 8), Vector3(0, 0, -0.06 * s + 0.07), Color(0.82, 0.82, 0.84), Vector3(90, 0, 0))  # kärki
	B.mesh(d, B.cyl(0.0075 * s, 0.006 * s, 0.035 * s, 12), Vector3(0, 0, -0.032 * s + 0.07), metal, Vector3(90, 0, 0))  # paksu runko
	B.mesh(d, B.cyl(0.0035 * s, 0.0035 * s, 0.025 * s, 8), Vector3(0, 0, -0.003 * s + 0.07), red, Vector3(90, 0, 0))  # muovivarsi
	for k in 2:
		var fl := Vector3(0.034 * s if k == 0 else 0.0025, 0.0025 if k == 0 else 0.034 * s, 0.032 * s)
		B.mesh(d, B.boxm(fl), Vector3(0, 0, 0.022 * s + 0.07), red)  # ristisulat
	return d


## Oikean näköinen tikkataulu (sektorit, tupla- ja triplarenkaat, bull, numerot). Etupinta -Z:aan, x = taulun
## vasen (katsojan oikea on -X), y ylös. Käytetään sekä pihan tauluna (mokki.gd) että minipelissä.
## Suomalainen mökkitikkataulu (esikuva fi.wikipedia "Tikanheitto", Commons Tikkataulu.JPG): pyöreä taulu, renkaat
## vuorotellen valkoinen ja vihreä (1 valkoinen, 2 vihreä, ... 10 vihreä keskellä), vihreä reunus, numerot pysty- ja
## vaakarivissä renkaan vastavärillä (valkoisella vihreä, vihreällä valkoinen). Roikkuu naulassa koukusta.
## Etupinta -Z:aan kuten make_board.
static func make_mokki_board(parent: Node3D) -> Node3D:
	var board := Node3D.new()
	parent.add_child(board)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3(0, 0, -1))
	var disc := func(r0: float, r1: float, col: Color, z: float) -> void:
		st.set_color(col)
		var seg := 64
		for k in seg:
			var t0 := TAU * k / seg
			var t1 := TAU * (k + 1) / seg
			var p00 := Vector3(-cos(t0) * r0, sin(t0) * r0, z)
			var p01 := Vector3(-cos(t0) * r1, sin(t0) * r1, z)
			var p10 := Vector3(-cos(t1) * r0, sin(t1) * r0, z)
			var p11 := Vector3(-cos(t1) * r1, sin(t1) * r1, z)
			for v in [p00, p11, p01, p00, p10, p11]:
				st.add_vertex(v)
	var white := Color(0.94, 0.94, 0.9)
	var green := Color(0.17, 0.52, 0.2)
	# Renkaat eivät mene päällekkäin, joten ne ovat samassa tasossa FACE_Z:ssa rungon etupinnan edessä (rako
	# vähintään 3 mm: 0,3 mm:n rako välkkyi liikkuessa, kun runko ja renkaat taistelivat syvyydestä).
	disc.call(M_R, M_R + 0.012, green, FACE_Z)  # vihreä reunus
	for k in range(1, 11):  # rengas k: säde M_RING * (11 - k - 1) … M_RING * (11 - k)
		var r1 := M_RING * (11 - k)
		disc.call(r1 - M_RING if k < 10 else 0.0, r1, white if k % 2 == 1 else green, FACE_Z)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.9
	mi.material_override = mat
	board.add_child(mi)
	# Taulun runko (puristettu kuitulevy) ja naula koukkuineen yläreunassa.
	B.mesh(board, B.cyl(M_R + 0.012, M_R + 0.012, 0.025, 48), Vector3(0, 0, 0.0128), Color(0.2, 0.42, 0.18), Vector3(90, 0, 0))
	B.mesh(board, B.boxm(Vector3(0.01, 0.03, 0.004)), Vector3(0, M_R + 0.02, 0.002), Color(0.5, 0.5, 0.52))
	B.mesh(board, B.cyl(0.004, 0.004, 0.05, 8), Vector3(0, M_R + 0.035, -0.0), Color(0.45, 0.45, 0.47), Vector3(90, 0, 0))
	for k in range(1, 10):  # rengasnumerot ylös, alas, vasemmalle ja oikealle renkaan vastavärillä
		var rr := M_RING * (10 - k) + M_RING * 0.5
		for d in [Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0)]:
			var lab := Label3D.new()
			lab.text = str(k)
			lab.font_size = 64
			lab.pixel_size = 0.00042
			lab.modulate = green if k % 2 == 1 else white
			lab.outline_size = 0
			lab.position = Vector3(-d.x * rr, d.y * rr, LABEL_Z)
			lab.rotation.y = PI
			board.add_child(lab)
	return board


static func make_board(parent: Node3D) -> Node3D:
	var board := Node3D.new()
	parent.add_child(board)
	var cols := {"black": Color(0.08, 0.08, 0.08), "cream": Color(0.93, 0.88, 0.72), "red": Color(0.78, 0.08, 0.08),
		"green": Color(0.05, 0.45, 0.2)}
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3(0, 0, -1))
	var ring := func(r0: float, r1: float, a0: float, a1: float, col: Color, z: float) -> void:
		st.set_color(col)
		var seg := 4
		for k in seg:
			var t0 := deg_to_rad(lerpf(a0, a1, float(k) / seg))
			var t1 := deg_to_rad(lerpf(a0, a1, float(k + 1) / seg))
			var p00 := Vector3(-cos(t0) * r0, sin(t0) * r0, z)
			var p01 := Vector3(-cos(t0) * r1, sin(t0) * r1, z)
			var p10 := Vector3(-cos(t1) * r0, sin(t1) * r0, z)
			var p11 := Vector3(-cos(t1) * r1, sin(t1) * r1, z)
			for v in [p00, p11, p01, p00, p10, p11]:
				st.add_vertex(v)
	# Musta numerorengas ja reunus.
	for i in 40:
		ring.call(R_DOUBLE[1], R_BOARD, i * 9.0, (i + 1) * 9.0, cols.black, FACE_Z)
	for i in 20:
		# Sektori i on keskeltä kulmassa 90° - 18° * i (myötäpäivään ylhäältä).
		var ac := 90.0 - 18.0 * i
		var a0 := ac - 9.0
		var a1 := ac + 9.0
		var dark := i % 2 == 0
		ring.call(R_OUTER_BULL, R_TRIPLE[0], a0, a1, cols.black if dark else cols.cream, FACE_Z)
		ring.call(R_TRIPLE[0], R_TRIPLE[1], a0, a1, cols.red if dark else cols.green, FACE_Z)
		ring.call(R_TRIPLE[1], R_DOUBLE[0], a0, a1, cols.black if dark else cols.cream, FACE_Z)
		ring.call(R_DOUBLE[0], R_DOUBLE[1], a0, a1, cols.red if dark else cols.green, FACE_Z)
	for i in 20:
		ring.call(R_BULL, R_OUTER_BULL, i * 18.0, (i + 1) * 18.0, cols.green, FACE_Z)
		ring.call(0.0, R_BULL, i * 18.0, (i + 1) * 18.0, cols.red, FACE_Z)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true  # pistevärit ovat sRGB-värejä (muuten kerma harmaantuu ja punainen tummuu)
	mat.roughness = 0.85
	mi.material_override = mat
	board.add_child(mi)
	# Taulun runko ja numerot.
	B.mesh(board, B.cyl(R_BOARD + 0.01, R_BOARD + 0.01, 0.04, 32), Vector3(0, 0, 0.021), Color(0.12, 0.12, 0.12),
		Vector3(90, 0, 0))
	for i in 20:
		var ac := deg_to_rad(90.0 - 18.0 * i)
		var lab := Label3D.new()
		lab.text = str(ORDER[i])
		lab.font_size = 48
		lab.pixel_size = 0.0006
		lab.modulate = Color(0.95, 0.95, 0.95)
		lab.outline_size = 0
		lab.position = Vector3(-cos(ac) * 0.197, sin(ac) * 0.197, LABEL_Z)
		lab.rotation.y = PI  # teksti -Z:n suuntaan
		board.add_child(lab)
	return board


func _build_hud() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 5
	add_child(_layer)
	_cross = Control.new()
	_cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_cross)
	for spec in [[Vector2(18, 2), Vector2(-13, 0)], [Vector2(18, 2), Vector2(13, 0)], [Vector2(2, 18), Vector2(0, -13)],
			[Vector2(2, 18), Vector2(0, 13)], [Vector2(3, 3), Vector2.ZERO]]:
		var r := ColorRect.new()
		var sz: Vector2 = spec[0]
		var off: Vector2 = spec[1]
		r.color = Color(1, 0.25, 0.2, 0.95) if off == Vector2.ZERO else Color(1, 1, 1, 0.9)
		r.position = off - sz / 2.0
		r.size = sz
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cross.add_child(r)
	_title = _label(26, 0.0, 44, 84, HORIZONTAL_ALIGNMENT_CENTER)
	_score_l = _label(22, 0.0, 12, 120, HORIZONTAL_ALIGNMENT_LEFT)
	_sub = _label(30, 1.0, -170, -120, HORIZONTAL_ALIGNMENT_CENTER)
	_sub.add_theme_color_override("font_color", Color(1.0, 0.92, 0.6))
	var keys: Control = preload("res://scripts/hint_bar.gd").new()  # näppäinohjeet hattuina, näppäimet asetuksista
	keys.compact = true
	keys.centered = true
	_layer.add_child(keys)
	keys.set_text("%s heitä   [Hiiri oikea] keskity (pidä pohjassa, hetken)   %s lopeta" % [
		Settings.cap("interact", "Hiiri vasen"), Settings.cap("mount")])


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
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(l)
	return l


func _say(text: String, seconds: float) -> void:
	_sub.text = text
	_sub_t = seconds


func _update_hud(delta: float) -> void:
	var pt := _board_point(_aim + _sway())
	_cross.visible = _phase == "aim"
	_cross.position = _cam.unproject_position(to_global(pt))
	var left := "➶ ".repeat(_darts() - _dart) if _phase == "aim" else ""
	_title.text = "%s · kierros %d/%d   %s" % ["MÖKKITIKKA" if mode == "mokki" else "TIKANHEITTO", mini(_round + 1, ROUNDS), ROUNDS, left]
	var lines := PackedStringArray()
	var total := 0
	for i in _rounds.size():
		lines.append("Kierros %d: %d" % [i + 1, _rounds[i]])
		total += _rounds[i]
	lines.append("Yhteensä: %d" % total)
	lines.append("Santtu: %d" % _santtu)
	_score_l.text = "\n".join(lines)
	if _sub_t > 0.0:
		_sub_t -= delta
		if _sub_t <= 0.0:
			_sub.text = ""
