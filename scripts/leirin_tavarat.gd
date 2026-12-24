extends RefCounted
## Jonin ja Esan leirin tavarat nuotion ympärillä: Esan nokipannu laakakivellä tulen reunassa, eräreppu penkin päässä sekä
## hakkuupölkky, kirves ja muutama halko. Sama asetelma leirissä (laavu_porukka.gd) ja sen välikohtauksissa
## (porukka_kohtaus.gd). Kehys: origo nuotiossa maassa, +Z järvelle, +X saunalle.

const B := preload("res://scripts/build.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Varusteet := preload("res://scripts/porukan_varusteet.gd")
const Halkopino := preload("res://scripts/halkopino.gd")

const PANNU := Vector3(0.76, 0, 0.68)  # laakakivi tulen kivikehän ulkopuolella, Esan jalkojen ja makkaratikun välissä
const REPPU := Vector3(1.86, 0, 1.24)  # penkin järvenpuoleinen pää
const POLKKY := Vector3(-3.15, 0, 0.75)  # laavun puoleisen penkin takana
const POLKKY_K := 0.36
const POLKKY_R := 0.19


## maa: Callable(x, z) -> maan korkeus kehyksessä. tormays = kappaleet pölkylle ja repulle (vain pelimaailman leiri).
static func lisaa(parent: Node3D, maa: Callable, tormays := false) -> Node3D:
	var n := Node3D.new()
	n.name = "Tavarat"
	parent.add_child(n)
	_pannu(n, maa)
	var reppu := Varusteet.reppu()
	n.add_child(reppu)
	reppu.position = _alla(REPPU, maa, 0.13)
	reppu.rotation = Vector3(-0.05, -0.62, 0.03)
	_polkky(n, maa)
	if tormays:
		for e: Array in [[POLKKY, POLKKY_R + 0.04, 0.5], [REPPU, 0.17, 0.4]]:
			var k := StaticBody3D.new()
			n.add_child(k)
			var muoto := CylinderShape3D.new()
			muoto.radius = e[1]
			muoto.height = e[2]
			var cs := CollisionShape3D.new()
			cs.shape = muoto
			k.add_child(cs)
			k.position = _alla(e[0], maa, 0.0) + Vector3(0, e[2] * 0.5, 0)
	return n


## Paikka maan pinnalla: alin maan korkeus esineen alta (loiva rinne ei jätä reunaa ilmaan).
static func _alla(p: Vector3, maa: Callable, r: float) -> Vector3:
	var y: float = maa.call(p.x, p.z)
	if r > 0.0:
		for a: Vector2 in [Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
			y = minf(y, maa.call(p.x + a.x, p.z + a.y))
	return Vector3(p.x, y, p.z)


static func _pannu(n: Node3D, maa: Callable) -> void:
	var p := _alla(PANNU, maa, 0.12)
	var kivi := MeshInstance3D.new()
	kivi.name = "Laakakivi"
	var m := Muoto.new()
	var harmaa := Varusteet._aine(10, Color(0.42, 0.41, 0.39), Color(0.26, 0.26, 0.25), 0.92)
	var renkaat: Array = []
	for q: Array in [[-0.05, 0.118], [0.020, 0.146], [0.052, 0.140], [0.064, 0.122]]:
		var r := Muoto.soikio(Vector3(0, q[0], 0), Vector3(q[1], 0, 0), Vector3(0, 0, q[1] * 0.86), 22, 2.5)
		for i in r.size():  # epäsäännöllinen reuna
			var a := TAU * i / r.size()
			r[i] *= Vector3(1.0 + 0.07 * sin(a * 3.0 + 0.7) + 0.04 * sin(a * 7.0), 1.0, 1.0 + 0.07 * sin(a * 3.0 + 0.7) + 0.04 * sin(a * 7.0))
		renkaat.append(r)
	m.loft(renkaat, harmaa)
	kivi.mesh = m.verkko()
	n.add_child(kivi)
	kivi.position = p
	kivi.rotation.y = 0.5
	var pannu := Varusteet.pannu()
	n.add_child(pannu)
	pannu.position = p + Vector3(0, 0.0645, 0)
	pannu.rotation.y = 0.9  # nokka järvelle


static func _polkky(n: Node3D, maa: Callable) -> void:
	var p := _alla(POLKKY, maa, POLKKY_R)
	var g := Node3D.new()
	g.name = "Hakkuupolkky"
	n.add_child(g)
	g.position = p
	var m := Muoto.new()
	var kaarna := Varusteet._aine(11, Color(0.30, 0.21, 0.145), Color(0.13, 0.095, 0.07), 0.95)
	var paa := Varusteet._aine(12, Color(0.76, 0.60, 0.39), Color(0.47, 0.31, 0.17), 0.85, POLKKY_R)
	var renkaat: Array = []
	for q: Array in [[-0.06, 1.12], [0.03, 1.07], [0.12, 1.0], [POLKKY_K - 0.012, 0.99], [POLKKY_K - 0.002, 0.965]]:
		renkaat.append(_rengas(q[0], q[1]))
	m.loft(renkaat, kaarna, false)
	m.kansi(_rengas(POLKKY_K - 0.002, 0.965), Vector3.UP, paa)
	var mi := MeshInstance3D.new()
	mi.mesh = m.verkko()
	g.add_child(mi)
	# Kirves iskettynä pölkkyyn: terä uppoaa pari senttiä, varsi viistosti ylös poispäin nuotiosta.
	var k := Varusteet.kirves()
	g.add_child(k)
	var sivu := Vector3(-0.45, 0, 0.89).normalized()
	var kulma := deg_to_rad(24.0)
	var y := -sivu * cos(kulma) - Vector3.UP * sin(kulma)  # varren päästä terään
	var x := sivu * sin(kulma) - Vector3.UP * cos(kulma)  # hamarasta terän reunaan
	k.basis = Basis(x, y, x.cross(y))
	k.position = Vector3(0.03, POLKKY_K - 0.024, 0.0) - k.basis * Vector3(0.115, 0.575, 0.0)
	for h: Array in [[3, Vector3(0.34, 0, 0.20), 0.7], [8, Vector3(0.26, 0, -0.28), 2.3], [12, Vector3(-0.10, 0, -0.38), 1.35], [5, Vector3(0.45, 0, -0.08), 0.15]]:
		var ha := Halkopino.halko(h[0], 0.105, 0.36)
		g.add_child(ha)
		var q: Vector3 = p + h[1]
		ha.position = _alla(q, maa, 0.06) - p + Vector3(0, -0.004, 0)
		ha.rotation.y = h[2]


## Pölkyn poikkileikkaus: ei täysin pyöreä.
static func _rengas(y: float, k: float) -> PackedVector3Array:
	var r := PackedVector3Array()
	for i in 28:
		var a := TAU * i / 28.0
		var s := POLKKY_R * k * (1.0 + 0.035 * sin(a * 2.0 + 0.6) + 0.018 * sin(a * 5.0) + 0.010 * sin(a * 11.0))
		r.append(Vector3(cos(a) * s, y, -sin(a) * s))
	return r
