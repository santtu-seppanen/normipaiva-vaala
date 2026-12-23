extends "res://scripts/golf_rata.gd"
## Yögolfin väylä Vaalan keskustassa (yogolf_game.gd): Siitarin parkista Vaalantietä torille, noin 250 m, par 5. Pinta on oikea
## Vaalan kartta (vaala.gd h ja maankäyttö), talot ja lyhtypylväät ovat paikallaan. Tämä lisää tien laitaan parkkeeratut autot,
## Siitarin kynnysmaton tiiksi, torikauppiaan tekonurmen griiniksi ja katuvaloihin valon.

const Vehicles := preload("res://scripts/vehicles.gd")

const YO := {"nimi": "Vaalan yögolf", "vaylat": [
	{"nimi": "Siitarista torille", "par": 5, "tii": Vector2(8127.0, -5889.0), "kuppi": Vector2(8280.0, -6060.0), "alku": Vector2(8125.0, -5920.5),
		"linja": [Vector2(8140, -5932), Vector2(8192, -5968), Vector2(8262, -6018), Vector2(8272, -6036)], "leveys": 7.0, "griini": 4.4,
		"mutka": true, "vaylapinta": "asfaltti"}]}
## Tien keskilinja (OSM 5108927, vaala_raitti.gd ROAD): partioauto ajaa tätä pitkin ympyrästä Siitarille päin.
const TIE := [Vector2(8110.0, -5909.0), Vector2(8140.0, -5932.0), Vector2(8192.0, -5968.0), Vector2(8262.0, -6018.0), Vector2(8306.0, -6050.0)]
## Parkkeeratut autot: [malli, väri, matka TIEn alusta (m), puoli (1 = lyöjän oikealla)].
const AUTOT := [["lada", Color(0.75, 0.2, 0.14), 62.0, 1.0], ["volvo_farmari", Color(0.86, 0.85, 0.8), 96.0, -1.0],
	["saab", Color(0.2, 0.34, 0.26), 131.0, 1.0], ["pony", Color(0.82, 0.68, 0.24), 166.0, -1.0], ["lada", Color(0.62, 0.66, 0.7), 193.0, 1.0]]
const LAITA := 4.9  # auton keskilinja tien keskeltä

var vaala: Node3D
var autot: Array = []
var valot: Array = []


func rakenna_yo(vl: Node3D) -> void:
	vaala = vl
	_vesi0 = func(_x: float, _z: float) -> float: return -INF
	pinta_ulko = _pinta
	setup(YO, func(x: float, z: float) -> float: return vl.h(x, z), Callable(), Callable(), [vl.forest] if vl.forest != null else [])
	_yo_tii()
	_yo_griini()
	for a: Array in AUTOT:
		_auto(a)
	_katuvalot()


func _pinta(x: float, z: float) -> String:
	var c: int = vaala.drive_code(Vector3(x, vaala.h(x, z), z))
	if c == vaala.ROAD:
		return "asfaltti"
	if c == vaala.SHOULDER:
		return "sora"
	return "metsa" if c == vaala.FOREST else "nurmikko"


static func tiella(s: float) -> Array:
	return pisteessa(PackedVector2Array(TIE), s)


func _auto(a: Array) -> void:
	var t: Array = tiella(a[2])
	var d: Vector2 = t[1]
	var p: Vector2 = t[0] + Vector2(-d.y, d.x) * LAITA * float(a[3])
	var auto := StaticBody3D.new()
	auto.name = "YoAuto%d" % autot.size()
	add_child(auto)
	auto.position = Vector3(p.x, maa(p.x, p.y) + 0.02, p.y)
	auto.rotation.y = B.yaw_to(Vector3(d.x, 0, d.y) * (1.0 if a[3] > 0.0 else -1.0))
	var nx := Vector3(maa(p.x - 1, p.y) - maa(p.x + 1, p.y), 2.0, maa(p.x, p.y - 1) - maa(p.x, p.y + 1)).normalized()
	auto.global_basis = Basis(Quaternion(Vector3.UP, nx)) * auto.global_basis
	auto.add_child(B.box_shape(Vector3(1.66, 0.62, 4.2), Vector3(0, 0.55, 0.05)))
	auto.add_child(B.box_shape(Vector3(1.3, 0.55, 2.0), Vector3(0, 1.12, 0.3)))
	Vehicles.henkiloauto(auto, a[0], a[1])
	autot.append(auto)


func _yo_tii() -> void:
	var c: Vector2 = vayla(0).tii
	var d2 := (vayla(0).alku as Vector2) - c
	var n := Node3D.new()
	n.name = "Kynnysmatto"
	add_child(n)
	n.transform = Transform3D(Basis.looking_at(Vector3(d2.x, 0, d2.y).normalized(), Vector3.UP), Vector3(c.x, maa(c.x, c.y), c.y))
	B.mesh(n, B.boxm(Vector3(0.95, 0.016, 0.62)), Vector3(0.05, 0.004, 0.05), Color(0.16, 0.13, 0.11))
	B.mesh(n, B.boxm(Vector3(0.87, 0.018, 0.54)), Vector3(0.05, 0.005, 0.05), Color(0.36, 0.25, 0.15))
	var t := B.label(n, "SIITARI", Vector3(0.05, 0.0165, 0.05), 26, Color(0.12, 0.09, 0.07))
	t.rotation_degrees = Vector3(-90, 0, 0)
	for s: float in [-1.0, 1.0]:
		var k: Node3D = Leiri.sandels()
		k.position = Vector3(s * 1.0, 0.0, -0.55)
		n.add_child(k)


## Griini: torikauppiaan vihreä tekonurmi, lippuna rannalta löytynyt viiri numerolla 19, reikänä kahvipurkki.
func _yo_griini() -> void:
	var v := vayla(0)
	var c: Vector2 = v.kuppi
	_kiekko(c, float(v.griini) / 1.2, 1.0, "Griini1", 0.012)
	var y := maa(c.x, c.y) + 0.012
	var k := Mallit.kuppi()
	k.position = Vector3(c.x, y, c.y)
	add_child(k)
	var l := Mallit.lippu(19, Color(0.86, 0.16, 0.12))
	l.name = "Lippu1"
	l.position = Vector3(c.x, y - 0.02, c.y)
	add_child(l)
	_viirit.append(l.get_node("Viiri"))
	var valo := OmniLight3D.new()  # Zabukin mainosvalo torille: griini näkyy tiiltä asti
	valo.light_color = Color(1.0, 0.86, 0.6)
	valo.light_energy = 2.2
	valo.omni_range = 11.0
	valo.position = Vector3(c.x - 1.5, y + 4.2, c.y + 1.0)
	add_child(valo)
	valot.append(valo)


## Vaalantien lyhdyt (vaala.gd _build_lamps: 30 m välein, 7,4 m) palavat: natriumvalo ja himmeä keila.
func _katuvalot() -> void:
	var last := -INF
	for i in vaala.road.size():
		var s: float = vaala.road[i][3]
		if s < vaala.data.s_b or s - last < 30.0 or vaala.road[i][6] == 1:
			continue
		last = s
		var p: Vector3 = vaala.road_pos(i)
		if vayla_sd(Vector2(p.x, p.z)) > 14.0:
			continue
		var oikea: Vector3 = vaala.road_dir(i).cross(Vector3.UP)
		var at: Vector3 = p - oikea * (float(vaala.road[i][4]) + 1.0)
		at.y = vaala.h(at.x, at.z) + 7.25
		_lyhty(at)


func _lyhty(at: Vector3) -> void:
	var v := SpotLight3D.new()
	v.light_color = Color(1.0, 0.72, 0.38)
	v.light_energy = 7.0
	v.spot_range = 17.0
	v.spot_angle = 62.0
	v.spot_attenuation = 0.8
	add_child(v)
	v.position = at
	v.rotation_degrees = Vector3(-90, 0, 0)
	valot.append(v)
	var h := B.mesh(self, B.boxm(Vector3(0.62, 0.05, 0.32)), at + Vector3(0, 0.03, 0), Color.WHITE)
	h.material_override = B.unshaded(Color(1.0, 0.84, 0.55))
