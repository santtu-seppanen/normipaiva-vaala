extends CharacterBody3D
## Liikenteen auto: ajaa oikeaa kaistaa joko Kajaanin katuverkossa (setup_graph, satunnaiset käännökset risteyksissä)
## tai Vaalan mopomatkan tiellä (setup_line, tien näytteitä pitkin). Jarruttaa, kun pelaaja on edessä, mutta
## pysähtymismatka on pitkä: eteen hyppäävä jää alle (hit-signaali, kun auto osuu kovassa vauhdissa).
## Hiljaa liikkuva auto vain tönäisee pelaajan kumoon (stun), eikä siihen kuole.
## Pitää välimatkan edellä samaan suuntaan ajavaan (ryhmä "liikenne"): jonot eivät ajele
## toistensa läpi. Katuverkossa nopeus tien mukaan: maantiellä kovempaa kuin asuinkadulla (setup_graph fast).

const B := preload("res://scripts/build.gd")
const Vehicles := preload("res://scripts/vehicles.gd")
const Terrain := preload("res://scripts/terrain.gd")
const Moottori := preload("res://scripts/moottori.gd")

const COLORS := [Color(0.85, 0.85, 0.87), Color(0.08, 0.08, 0.1), Color(0.15, 0.25, 0.5), Color(0.55, 0.56, 0.58),
	Color(0.5, 0.1, 0.1), Color(0.2, 0.35, 0.25), Color(0.75, 0.7, 0.55), Color(0.9, 0.9, 0.9)]
const VAN_COLORS := [Color(0.92, 0.92, 0.9), Color(0.85, 0.85, 0.87), Color(0.12, 0.2, 0.42), Color(0.55, 0.12, 0.1)]
const LOOK := 16.0      # jarrutusetäisyys edessä
const BRAKE := 7.0
const HIT_SPEED := 8.0   # tätä kovempaa osuessa pelaaja kuolee (~29 km/h)
const BUMP_SPEED := 1.0  # tätä kovempaa (mutta alle HIT_SPEED) auto tönäisee pelaajan kumoon
const GROUP := "liikenne"
const FOLLOW_LOOK := 22.0  # edellä ajavan huomioiminen
const FOLLOW_GAP := 7.0    # pysähtyy tähän etäisyyteen (keskipisteiden väli)
const STREET_SPEED := 0.72  # asuinkadulla osuus maantienopeudesta

signal hit

var target_fn: Callable  # palauttaa pelaajan solmun (jalan, pyörä tai mopo)
var van := false  # pakettiauto henkilöauton sijaan
var pentti := false  # Pentin tuunattu pakettiauto, Pentti ratissa (#299, rikos/pentti.gd piilottaa sen pysäkkiaikana)
var color := Color.WHITE  # maalin väri (rikos/autovarkaus.gd: kaapattu auto samanvärisenä)
var malli := ""  # henkilöauton malli (Vehicles.MALLIT); kaapattu ja hylätty auto perii sen
## Pillurallin tuunattu auto (#16, rikos/pilluralli.gd): >= 0 = Vehicles.tuunaa-variantti. Silloin malli ja color annetaan
## valmiina (saab, lada tai volvo), kuski on kuski_look ja tuunaus sisältää kaiuttimet (basso pumppaa).
var tuunattu := -1
var kuski_look := {}
var tuunaus := {}
var kuski_node: Node3D
const JUMI_S := 4.0
var _jumi_t := 0.0
var _ohita_t := 0.0
var cruise := 11.0
var lane := 1.7
var ground_fn: Callable  # (x, z) -> y; kutsuja antaa kartan maaston, oletuksena Terrain.h (ilman korkeusmallia 0)

var _speed := 0.0
var _honk_t := 0.0
var _engine: AudioStreamPlayer3D
# Tieverkko
var _nodes: Array[Vector3] = []
var _adj: Array = []
var _fast: Array = []  # solmu maantiellä (road) vai asuinkadulla (street)
var _cur := 0
var _prev := -1
# Tieviiva
var _line: Array = []   # Vector3-pisteet
var _dir := 1
var _t := 0.0           # paikka viivalla (näyteindeksi, liukuluku)
var line_ended: Callable  # kutsutaan, kun auto ajaa viivan päähän (siirto uuteen paikkaan)


func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 0  # ei tönäise pelaajaa: osuma tarkistetaan itse
	collision_mask = 0
	add_to_group(GROUP)
	if tuunattu < 0:
		color = VAN_COLORS.pick_random() if van else COLORS.pick_random()
	if tuunattu >= 0:
		Vehicles.henkiloauto(self, malli, color)
		tuunaus = Vehicles.tuunaa(self, malli, tuunattu)
		kuski_node = Vehicles.kuski(self, malli, kuski_look)
	elif pentti:
		van = true
		color = Vehicles.PENTTI_VARI
		Vehicles.pentin_auto(self)
		Vehicles.kuski(self, "hiace", load("res://scripts/looks.gd").PENTTI)
	elif van:
		Vehicles.van(self, color)
		Vehicles.kuski(self, "hiace")  # kuski ohjaamossa etupyörän päällä
	else:
		malli = Vehicles.MALLIT.pick_random()
		Vehicles.henkiloauto(self, malli, color)
		Vehicles.kuski(self, malli)  # kuski ratissa (ISTUIMET, kuten Volvossa)
	_engine = Moottori.silmukka(self, "auto", -5.0)
	_engine.set_meta("saato", randf_range(0.78, 0.86) if van else randf_range(0.88, 1.1))  # jokainen auto hieman omalla äänellään
	if not can_process():
		_engine.stop()


## Pois päältä kytketty auto (mopo_trip.gd luo autot valmiiksi PROCESS_MODE_DISABLED-tilaan) ei hurise taustalla:
## AudioStreamPlayer3D soi muuten, vaikka solmu ei käy. stop/play eikä stream_paused: puun pausen purku
## (NOTIFICATION_UNPAUSED) nollaa stream_paused-tilan.
func _notification(what: int) -> void:
	if _engine == null:
		return
	if what == NOTIFICATION_DISABLED:
		_engine.stop()
	elif what == NOTIFICATION_ENABLED and not _engine.playing:
		_engine.play()


## Vaihtaa auton korin toiseksi (#104, rikos/amikset.gd: pelaajan maalaama Talbot Horizon liikenteeseen): vanha kori,
## pyörät ja kuski pois, rakenna(self) tekee uudet. Moottoriääni, reitti ja nopeus säilyvät.
func vaihda_kori(rakenna: Callable, uusi_malli: String) -> void:
	for c in get_children():
		if c != _engine:
			remove_child(c)
			c.queue_free()
	van = false
	malli = uusi_malli
	kuski_node = null
	rakenna.call(self)


func setup_graph(nodes: Array[Vector3], adj: Array, start: int, fast: Array = []) -> void:
	_nodes = nodes
	_adj = adj
	_fast = fast
	_cur = start
	_prev = -1
	position = nodes[start]
	_speed = cruise * 0.5
	_advance()


func setup_line(pts: Array, t: float, dir: int) -> void:
	_line = pts
	_t = t
	_dir = dir
	_speed = cruise
	_place_on_line(0.0)


func _advance() -> void:
	var opts: Array = _adj[_cur].filter(func(n: int) -> bool: return n != _prev)
	if opts.is_empty():
		opts = _adj[_cur]
	if opts.is_empty():
		return
	_prev = _cur
	_cur = opts.pick_random()


func _physics_process(delta: float) -> void:
	var tgt: Node3D = target_fn.call() if target_fn.is_valid() else null
	var want := cruise
	var fwd := -global_transform.basis.z
	if tgt != null and is_instance_valid(tgt):
		var to := tgt.global_position - global_position
		to.y = 0.0
		var ahead := to.dot(fwd)
		var side := absf(to.dot(fwd.cross(Vector3.UP)))
		if ahead > 0.0 and ahead < LOOK and side < 2.2:
			want = 0.0  # pelaaja edessä: jarrutus ja tööttäys
			_honk_t -= delta
			if _honk_t <= 0.0:
				# Vauhdilla kohti: torvi pohjassa ohi asti, hiljaa ajava antaa lyhyet töräykset.
				Sfx.play_on(self, "torvi_ohi" if absf(_speed) > 14.0 else "torvi", 2.0, randf_range(0.95, 1.05))
				_honk_t = randf_range(2.5, 4.0) if absf(_speed) <= 14.0 else 7.0
		# Osuma: pelaaja auton ääriviivojen sisällä ja auto liikkuu.
		# Pelaaja kaapatussa autossa (car): kolarin hoitaa rikos/autovarkaus.gd, ei alle jäämistä.
		if tgt.get("car") != true and absf(_speed) > BUMP_SPEED and ahead > -2.4 and ahead < 2.6 and side < 1.25:
			if absf(_speed) > HIT_SPEED:
				hit.emit()
			elif tgt.has_method("stun") and not tgt.is_stunned():
				tgt.stun(to.normalized() if to.length() > 0.1 else fwd)
				Sfx.play_on(self, "torvi", 2.0, 0.94)
			_speed = 0.0
	var follow := _follow_speed(fwd)
	if tuunattu >= 0:
		# Pillurallin autot (kierros viivalla) eivät saa jäädä jumiin risteyksen toista autoa vasten (molemmat näkevät
		# toisensa edessä): seistyään JUMI_S sekuntia ne ajavat hetken välittämättä edellä ajavasta.
		_jumi_t = _jumi_t + delta if _speed < 0.3 and follow < 0.5 else 0.0
		if _jumi_t > JUMI_S:
			_ohita_t = 2.5
			_jumi_t = 0.0
		if _ohita_t > 0.0:
			_ohita_t -= delta
			follow = INF
	want = minf(want, follow)
	_speed = move_toward(_speed, want, (BRAKE if want < _speed else 3.0) * delta)
	if not _line.is_empty():
		_place_on_line(_speed * delta)
	elif not _nodes.is_empty():
		_drive_graph(delta)
	if _engine != null:
		Moottori.aja(_engine, _speed, 1.0 if want > _speed + 0.2 else (0.3 if want > 0.5 else 0.0), delta)


## Edellä samaan suuntaan ajava ajoneuvo: nopeus, jolla pysähdytään FOLLOW_GAP päähän siitä.
func _follow_speed(fwd: Vector3) -> float:
	var best := INF
	for o in get_tree().get_nodes_in_group(GROUP):
		if o == self or not (o is Node3D) or not o.is_inside_tree():
			continue
		var to: Vector3 = (o as Node3D).global_position - global_position
		to.y = 0.0
		var ahead := to.dot(fwd)
		if ahead <= 0.5 or ahead > FOLLOW_LOOK:
			continue
		if absf(to.dot(fwd.cross(Vector3.UP))) > 1.9:
			continue  # vastaantuleva kaista tai sivukatu
		var ofwd := -(o as Node3D).global_transform.basis.z
		if ofwd.dot(fwd) < 0.3:
			continue  # risteävä tai vastaan tuleva
		best = minf(best, ahead)
	if best == INF:
		return INF
	return maxf(0.0, (best - FOLLOW_GAP) * 1.1)


func _drive_graph(delta: float) -> void:
	var a: Vector3 = _nodes[_prev] if _prev >= 0 else global_position
	var b: Vector3 = _nodes[_cur]
	var seg := Vector3(b.x - a.x, 0, b.z - a.z)
	var right := seg.normalized().cross(Vector3.UP)
	var goal := b + right * lane
	var to_g := goal - global_position
	to_g.y = 0.0
	if to_g.length() < 3.0:
		_advance()
		return
	var yaw := B.yaw_to(to_g)
	rotation.y = rotate_toward(rotation.y, yaw, 2.5 * delta)
	var slow := clampf(1.0 - absf(wrapf(yaw - rotation.y, -PI, PI)) / 1.2, 0.3, 1.0)
	var limit := cruise
	if not _fast.is_empty() and _prev >= 0 and not (_fast[_prev] and _fast[_cur]):
		limit *= STREET_SPEED
	_speed = minf(_speed, limit * slow + 1.0)
	global_position += -global_transform.basis.z * _speed * delta
	global_position.y = ground_fn.call(global_position.x, global_position.z) if ground_fn.is_valid() \
		else Terrain.h(global_position.x, global_position.z)


## Viivalla: näytteiden väli on vakio (vaala.gd STEP 2 m), joten matka / 2 = näytteitä.
func _place_on_line(dist: float) -> void:
	_t += _dir * dist / 2.0
	if _t < 1.0 or _t > _line.size() - 2.0:
		if line_ended.is_valid():
			line_ended.call(self)
		_t = clampf(_t, 1.0, _line.size() - 2.0)
	var i := int(_t)
	var u := _t - i
	var a: Vector3 = _line[i]
	var b: Vector3 = _line[i + 1]
	var p := a.lerp(b, u)
	# Suunta liukuu pisteestä toiseen (pisteen suunta = naapurien väli). Pelkkä välin suunta vaihtui pisteessä kerralla, ja
	# kaistan verran sivussa kulkeva auto hypähti kadunkulmassa jopa puoli metriä.
	var ennen: Vector3 = _line[maxi(i - 1, 0)]
	var jalkeen: Vector3 = _line[mini(i + 2, _line.size() - 1)]
	var d := (b - ennen).lerp(jalkeen - a, u)
	d.y = 0.0
	if d.length() < 0.2:  # viiva kääntyy pisteessä takaisin: välin oma suunta
		d = b - a
		d.y = 0.0
	d = d.normalized() * _dir
	var right := d.cross(Vector3.UP)
	position = p + right * lane
	rotation.y = atan2(-d.x, -d.z)


func set_line_t(t: float, dir: int) -> void:
	_t = t
	_dir = dir



