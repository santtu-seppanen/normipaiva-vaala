extends Node3D
## Laiturin korjaus (scripts/laituri_game.gd) ilman koko peliä: vaiheet, naulauksen säännöt ja kuvat.
## aja.sh tscn tools/testit/laituri_peli.tscn
## Tarkistaa: magneetti vie tähtäimen naulaan, vasaran lyöntipinta osuu naulan kantaan, napautus kiinnittää, kova isku pideltyyn
## naulaan osuu peukaloon, naula uppoaa napautuksella ja kahdella täydellä iskulla, pelkkä naputtelu riittää, tuuli ja
## huojunta eivät vie tähtäintä naulasta, vino naula irtoaa molemmilla napeilla ja koko laituri valmistuu.

const B := preload("res://scripts/build.gd")
const LaituriGame := preload("res://scripts/laituri_game.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Pose := preload("res://scripts/pose.gd")
const Nivelet := preload("res://scripts/nivelet.gd")
const Auto := preload("res://tools/testit/laituri_auto.gd")

var vikoja := 0
var out := "user://laituri_peli"
var g: Node3D
## Kuinka kauas etummaisen laudan etureunasta laudoitus jatkuu pelaajan puolelle (laituri: koko matkan; lauteet: 0).
var etuvara := 100.0
## Lisäkuvien kamerat kohteesta katsoen (_kulmat). lauteet_peli.gd perii tämän testin ja vaihtaa paikan, pelin ja kamerat.
var kulmat := [["2vasen", Vector3(0.75, 0.3, 0.1)], ["3edesta", Vector3(0.05, 0.3, 0.8)], ["4ylhaalta", Vector3(0.0, 0.85, -0.05)], ["5kaukaa", Vector3(1.6, 0.9, 0.4)]]


class Isanta extends Node3D:
	func h(_x: float, _z: float) -> float:
		return -1.0


func _ok(cond: bool, t: String) -> void:
	print(("LG OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(s: float) -> void:
	var t0: float = g._t
	while g._t - t0 < s:
		await get_tree().process_frame


func _snap(nimi: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join("lg_%s.png" % nimi))


func _katso(p: Vector3) -> void:
	var a: Vector2 = g._aim_to(p)
	g._yaw = a.x
	g._pitch = a.y
	g._katse = Vector3.INF
	g._hiiri_t = 0.0


## Yksi isku: nappi pohjassa s sekuntia, sitten irti ja odotus, että vasara on taas koholla.
func _lyo(s: float) -> void:
	g.sim_press = true
	g._action()
	await _wait(s)
	g.sim_press = false
	await _frames(2)
	while is_instance_valid(g) and g._swing_t >= 0.0:
		await get_tree().process_frame


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_rakenna()
	await _frames(20)
	if args.has("--osa=kadet"):
		await _kadet_testi()
		return
	await _pelaa()


## Paikka ja peli (g) valmiiksi.
func _rakenna() -> void:
	_ymparisto()
	var isanta := Isanta.new()
	add_child(isanta)
	var patch := Node3D.new()
	isanta.add_child(patch)
	for k in range(-6, 12):  # laiturin muut lankut
		if k < 0 or k >= LaituriGame.SLOTS:
			Mokki.deck_plank(isanta, Vector3(0, 0.26, k * LaituriGame.PITCH), Mokki.DOCK_WOOD.lightened(0.06 * (absi(k * 7) % 3) - 0.03), k + 20)
	for x in [-0.55, 0.55]:
		B.mesh(isanta, B.boxm(Vector3(0.1, 0.12, 10.0)), Vector3(x, 0.18, 1.5), Mokki.DOCK_WOOD.darkened(0.25))
	g = LaituriGame.new()
	g.kota = isanta
	g.watcher_spots = {}
	g.state = LaituriGame.new_state()
	g.patch = patch
	g.position = Vector3(0, LaituriGame.DECK_Y, 0)
	isanta.add_child(g)


## Koko peli läpi: vaiheet, naulauksen säännöt ja kuvat.
func _pelaa() -> void:
	await _snap("01_alku")
	# Laho lauta irti ja uusi tilalle.
	_katso(Vector3(0.15, 0.03, 0.0))
	await _frames(3)
	for i in LaituriGame.PRY_CLICKS:
		g._action()
		if i == 1:
			await _wait(0.08)
			await _snap("02_vaanto")
		await _wait(0.25)
	_ok(g.state[0].s == "tyhja", "laho lauta irtosi %d väännöllä" % LaituriGame.PRY_CLICKS)
	await _wait(0.7)
	await _snap("03_tyhja_haamu")
	g._action()
	_ok(g.state[0].s == "uusi", "uusi lauta paikallaan")
	await _wait(1.6)
	var np: Vector3 = g._nail_pos(0, 1)
	var d0: float = (g._aim()[0] as Vector3).distance_to(np)
	_ok(d0 < 0.03, "katse liukui naulan luo (%.3f m)" % d0)
	_ok(g._kasi_pois < 0.05, "käsi pitää naulaa")
	await _snap("04_naula_kadessa")
	var kanta_px: float = g._cam.unproject_position(g.to_global(np)).distance_to(g._cam.unproject_position(g.to_global(g._kanta(0, 1))))
	_ok(kanta_px >= 40.0, "naula ruudulla %.0f px" % kanta_px)
	# Magneetti: tähtäin 20 cm sivussa hakeutuu naulaan.
	_katso(np + Vector3(-0.17, 0, 0.1 * g.jako / LaituriGame.PITCH))  # sama lauta kapeammallakin jaolla
	await _frames(2)
	var d1: float = (g._aim()[0] as Vector3).distance_to(np)
	await _wait(1.2)
	var d2: float = (g._aim()[0] as Vector3).distance_to(np)
	_ok(d1 > 0.12 and d2 < 0.03, "magneetti %.3f -> %.3f m" % [d1, d2])
	# Kova isku pideltyyn naulaan = peukalo.
	g.sim_press = true
	g._action()
	await _wait(0.5)
	await _snap("05_koholla_peukalo_vaarassa")
	g.sim_press = false
	await _frames(2)
	while g._swing_t >= 0.0:
		await get_tree().process_frame
	_ok(g.thumbs == 1 and g.state[0].nails[1] == 0.0, "kova isku pideltyyn naulaan osuu peukaloon")
	await _snap("06_peukalo")
	await _wait(1.2)
	# Napautus kiinnittää, kaksi täyttä iskua upottaa.
	await _lyo(0.03)
	_ok(is_equal_approx(g.state[0].nails[1], LaituriGame.PIDOSSA) and g.thumbs == 1, "napautus kiinnitti naulan (%.2f)" % g.state[0].nails[1])
	await _wait(0.5)
	_ok(g._kasi_pois > 0.98, "käsi pois, kun naula pysyy itse")
	await _snap("07_pystyssa")
	g.sim_press = true
	g._action()
	await _wait(0.62)
	await _snap("08_koholla")
	g.sim_press = false
	# Lyöntipinta osuu kantaan: mittaa pienin etäisyys iskun aikana.
	var lahin := INF
	await _frames(2)
	var kuvattu := false
	while g._swing_t >= 0.0:
		var pinta: Vector3 = g._hammer.transform * LaituriGame.VASARA_KANTA
		var ero: float = pinta.distance_to(g._kanta(0, 1))
		lahin = minf(lahin, ero)
		if g._osuttu and not kuvattu:
			kuvattu = true
			await _snap("09_osuma")
		await get_tree().process_frame
	_ok(lahin < 0.012, "vasaran lyöntipinta osuu naulan kantaan (%.4f m)" % lahin)
	_ok(g.state[0].nails[1] > 0.55 and g.state[0].nails[1] < 0.7, "täysi isku upotti %.2f asti" % g.state[0].nails[1])
	await _lyo(0.62)
	_ok(g.state[0].nails[1] >= 1.0, "toinen täysi isku upotti kannan pintaan (%.2f)" % g.state[0].nails[1])
	# Katse siirtyy itse toiseen naulaan; pelkkä naputtelu riittää.
	await _wait(1.6)
	var d3: float = (g._aim()[0] as Vector3).distance_to(g._nail_pos(0, 0))
	_ok(d3 < 0.05, "katse siirtyi laudan toiseen naulaan (%.3f m)" % d3)
	await _snap("10_toinen_naula")
	var iskut := 0
	while g.state[0].s != "valmis" and iskut < 12:
		await _lyo(0.02)
		iskut += 1
	_ok(g.state[0].s == "valmis" and iskut <= 7 and g.thumbs == 1, "pelkkä naputtelu upotti naulan %d iskulla" % iskut)
	# Vino naula: tähtäin 15 cm sivussa ja kova isku voi taivuttaa; irtoaa kummallakin napilla.
	await _wait(1.0)
	_katso(Vector3(0.1, 0.03, g.jako))
	await _frames(3)
	for i in LaituriGame.PRY_CLICKS + 1:
		g._action()
		await _wait(0.3)
	_ok(g.state[1].s == "uusi", "toinen lauta paikallaan")
	await _wait(1.4)
	for nappi in ["vasen", "oikea"]:
		g.state[1].nails[1] = 0.5
		g.state[1].bent[1] = true
		g._refresh()
		await _wait(0.3)
		if nappi == "vasen":
			await _snap("11_vino")
			g._action()
		else:
			g._alt_action()
		_ok(not g.state[1].bent[1] and g.state[1].nails[1] == 0.0, "vino naula irti (%s nappi)" % nappi)
		await _wait(0.4)
	# Puuska ja huojunta: tähtäin pysyy naulassa.
	g._gust_t = 0.0
	g._gust_len = 2.0
	g._gust_dir = Vector2(1, 0.4)
	g._gust_amt = 0.055
	var pahin := 0.0
	var t0: float = g._t
	while g._t - t0 < 2.0:
		await get_tree().process_frame
		pahin = maxf(pahin, (g._aim()[0] as Vector3).distance_to(g._nail_pos(1, 1)))
	_ok(pahin < LaituriGame.NAIL_HIT, "puuskassa tähtäin enintään %.3f m naulasta" % pahin)
	# Loput laudat: täydet iskut, lasketaan iskut ja aika.
	var t1: float = g._t
	var n: int = await Auto.pelaa(g)
	_ok(g.all_done and LaituriGame.is_done(g.state), "%s %d iskua, %.0f s kahdelle laudalle" % [g.sanat.valmis, n, g._t - t1])
	await _wait(0.6)
	await _snap("12_valmis")
	print("LG valmis, vikoja %d, kuvat %s" % [vikoja, out])
	get_tree().quit()


## Kuva pelin kamerasta ja lisäksi sivulta, edestä ja ylhäältä kohdan p ympäriltä.
func _kulmat(nimi: String, p: Vector3) -> void:
	await _snap("k_%s_1peli" % nimi)
	var cam := Camera3D.new()
	cam.fov = 40.0
	cam.near = 0.02
	add_child(cam)
	cam.current = true
	g._layer.visible = false
	for v in kulmat:
		var q: Vector3 = g.to_global(p)
		cam.look_at_from_position(q + v[1], q)
		await _frames(1)
		await _snap("k_%s_%s" % [nimi, v[0]])
	g._cam.current = true
	cam.queue_free()
	g._layer.visible = true


## Käden ihon pisteet (pelin kehys) ja alin kohta laudasta.
func _iho(lr: String, sormet: Array) -> PackedVector3Array:
	var luut: Array = []
	for fn: String in sormet:
		if fn == "hand":
			luut.append("hand" + lr)
		else:
			for k in ["01", "02", "03"]:
				luut.append("%s_%s%s" % [fn, k, lr])
	return Pose.limb_points(g._hahmo, g, luut, 1)


func _mittaa(nimi: String, esine: Transform3D, ote: Dictionary, lr: String) -> void:
	var sk: Skeleton3D = g._hahmo.skeleton
	var kasi: Transform3D = g._hahmo.transform * g._hahmo.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("hand" + lr))
	var toivottu: Transform3D = esine * (ote.kasi as Transform3D)
	var kulma := rad_to_deg(kasi.basis.orthonormalized().get_rotation_quaternion().angle_to(toivottu.basis.orthonormalized().get_rotation_quaternion()))
	var alin := INF
	for q in _iho(lr, ["hand", "index", "middle", "ring", "pinky", "thumb"]):
		if q.z > -g.lauta.z / 2.0 - etuvara:  # laudoituksen päällä (lauteiden etureunan edessä on ilmaa: läpimenot erikseen)
			alin = minf(alin, q.y - 0.031)
	var ero := kasi.origin.distance_to(toivottu.origin)
	_ok(ero < 0.003 and kulma < 5.0 and alin > -0.001, "käsi %s %s: siirtymä otteesta %.1f mm, kierto %.1f°, alin kohta laudasta %.1f mm" % [nimi, lr, ero * 1000.0, kulma, alin * 1000.0])


## Nivelrajaloki asennoittain (NIVEL_LOKI=1): "jo kirjattu" -muisti tyhjäksi ja asento ratkaistaan uudelleen, jolloin tämän rivin
## jälkeen tulostuvat NIVELRAJA-rivit kuuluvat juuri tähän asentoon eivätkä sitä edeltäneeseen siirtymään.
func _asento(nimi: String) -> void:
	if not Nivelet.loki:
		return
	print("LG asento ", nimi)
	Nivelet._logged.clear()
	g._kadet()
	g._hahmo.refresh_pose()
	print("LG asento loppu")
	Nivelet._logged.clear()


## Pelaajan hahmon kädet: naulan pito, nosto, osuma ja sorkkarauta neljästä suunnasta sekä mitat paistetusta verkosta.
func _kadet_testi() -> void:
	for x in [-0.4, 0.45, 0.15]:
		_katso(Vector3(x, 0.03, 0.0))
		await _wait(1.2)
		_asento("rauta x %.2f" % x)
		_mittaa("rauta x %.2f" % x, g._bar.transform, g._ote_rauta_r, "_r")
		_mittaa("rauta x %.2f" % x, g._bar.transform, g._ote_rauta_l, "_l")
	await _kulmat("rauta", Vector3(0.0, 0.2, -0.3))
	# Vääntö: molemmat kädet pysyvät raudassa koko liikkeen.
	g.set_process(false)
	for s: float in [0.25, 0.5, 0.75, 1.0]:
		for i in 25:
			g._pose_bar(s)
		g._kadet()
		g._hahmo.refresh_pose()
		_asento("vääntö %.2f" % s)
		_mittaa("vääntö %.2f" % s, g._bar.transform, g._ote_rauta_r, "_r")
		_mittaa("vääntö %.2f" % s, g._bar.transform, g._ote_rauta_l, "_l")
	await _kulmat("vaanto", Vector3(0.0, 0.1, -0.4))
	g.set_process(true)
	g.state[0].s = "uusi"
	g._refresh()
	for k in [1, 0]:
		var np: Vector3 = g._nail_pos(0, k)
		g._katse = np  # katse liukuu naulaan kuten pelissä: suora kääntö jäisi yaw_limitin takia laudan reunalle
		g._hiiri_t = 0.0
		await _wait(1.8)
		var nimi := "oikea" if k == 0 else "vasen"
		_asento("pito " + nimi)
		_mittaa("naula " + nimi, g._kasi, g._ote_naula, "_l")
		_mittaa("vasara " + nimi, g._hammer.transform, g._ote_vasara, "_r")
		for fn in ["index", "thumb", "middle", "ring", "pinky", "hand"]:
			var rako := INF
			for q in _iho("_l", [fn]):
				if absf(q.y - np.y - LaituriGame.NAULA_OTE_Y) < 0.01:
					rako = minf(rako, Vector2(q.x - np.x, q.z - np.z).length() - LaituriGame.NAULA_R)
			_ok(absf(rako) < 0.002 if fn in ["index", "thumb"] else rako > 0.004, "rako naulaan %s %.1f mm" % [fn, rako * 1000.0])
		await _kulmat("pito_" + nimi, np + Vector3(0, 0.05, 0))
		# Käsi irtoaa naulasta: välivaiheet pelin kamerasta (käsi häipyy lepoon, ei kulje kameran tai vasaran läpi).
		g.set_process(false)
		for e: float in [0.3, 0.55, 0.8]:
			g._kasi_pois = e
			g._update_tools(0.0)
			g._kadet()
			g._hahmo.refresh_pose()
			await _frames(2)
			await _snap("k_irti_%s_%d" % [nimi, roundi(e * 100.0)])
		g._kasi_pois = 0.0
		g._update_tools(0.0)
		g._kadet()
		g.set_process(true)
		await _wait(0.4)
		g.sim_press = true
		g._action()
		await _wait(0.6)
		_asento("nosto " + nimi)
		_mittaa("nosto " + nimi, g._hammer.transform, g._ote_vasara, "_r")
		await _kulmat("nosto_" + nimi, np + Vector3(0, 0.12, 0))
		g._nosto = -1.0
		g.sim_press = false
		g._pose_hammer(0.0)
		g._vasara_at = g._kanta(0, k)
		g._pose_hammer(0.0)
		g._kadet()
		g._hahmo.refresh_pose()
		_asento("osuma " + nimi)
		_mittaa("osuma " + nimi, g._hammer.transform, g._ote_vasara, "_r")
		g.set_process(false)
		await _kulmat("osuma_" + nimi, np + Vector3(0, 0.05, 0))
		g.set_process(true)
	print("LG valmis, vikoja %d, kuvat %s" % [vikoja, out])
	get_tree().quit()


func _ymparisto() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.6, 0.72, 0.82)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	env.environment.ambient_light_energy = 0.55
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 40, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.2
	add_child(sun)
	B.mesh(self, B.boxm(Vector3(30, 0.1, 30)), Vector3(0, -0.5, 0), Color(0.2, 0.32, 0.38))
