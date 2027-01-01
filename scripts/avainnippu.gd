extends Object
## Avainnippu (cutscene.gd: mopon, auton ja talon avaimet): kaksi kierrosta kiertyvä jousirengas, muovikantainen auton avain
## hammastettuine terineen, Abloy-tyyppinen kotiavain (puolipyöreä varsi, kaarevat lovet) ja tikattu punainen nahkalätkä niittineen.
## Origo renkaan keskellä, avaimet roikkuvat -Y:hyn, lappeet ±Z. Yksi verkko, joka lasketaan kerran.

const Muoto := preload("res://scripts/muoto.gd")

const RENGAS := 0.0145  # renkaan säde (m)

static var _verkko: ArrayMesh


static func tee() -> Node3D:
	var n := Node3D.new()
	n.name = "Avainnippu"
	if _verkko == null:
		_verkko = _rakenna()
	var mi := MeshInstance3D.new()
	mi.mesh = _verkko
	n.add_child(mi)
	return n


static func _aine(c: Color, metalli: float, karheus: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metalli
	m.roughness = karheus
	return m


## Avaimen kanta: litteä levy, jossa on pyöreä reikä origossa. ulko(kulma) -> säde reiän keskeltä.
static func _kanta(m: Muoto, ulko: Callable, reika: float, paksu: float, mat: Material) -> void:
	var g := []
	for i in 40:
		var a := TAU * i / 40.0
		var s := Vector3(sin(a), -cos(a), 0)
		var u: float = ulko.call(a)
		var z := Vector3(0, 0, paksu / 2.0)
		var v := minf(0.0006, paksu * 0.3)
		g.append(PackedVector3Array([s * reika - z, s * (u - v) - z, s * u - z * 0.5, s * u + z * 0.5, s * (u - v) + z, s * reika + z]))
	m.hila(g, mat, true, 35.0)


static func _rakenna() -> ArrayMesh:
	var m := Muoto.new()
	var teras := _aine(Color(0.72, 0.72, 0.7), 0.65, 0.28)
	var messinki := _aine(Color(0.76, 0.62, 0.34), 0.6, 0.32)
	var muovi := _aine(Color(0.055, 0.055, 0.06), 0.0, 0.45)
	var nahka := _aine(Color(0.52, 0.09, 0.07), 0.0, 0.62)
	var lanka := _aine(Color(0.85, 0.78, 0.62), 0.0, 0.8)
	# Jousirengas: kaksi kierrosta päällekkäin.
	var kela := []
	for i in 49:
		var a := TAU * 2.0 * i / 48.0
		kela.append(Vector3(sin(a) * RENGAS, cos(a) * RENGAS, (i / 48.0 - 0.5) * 0.0022))
	m.putki(kela, 0.00095, teras, 8, 1)
	# Auton avain: musta muovikanta (leveä, pyöristetty) ja molemmin puolin hammastettu terä.
	m.tf = Transform3D(Basis(Vector3.BACK, -0.30), Vector3(-0.006, -0.0132, 0.0016))
	_kanta(m, func(a: float) -> float:
		var d := Vector2(sin(a), -cos(a))
		return minf(0.0115 / maxf(absf(d.x), 0.001), (0.0055 if d.y > 0.0 else 0.0225) / maxf(absf(d.y), 0.001)) * (0.94 if absf(d.x * d.y) > 0.3 else 1.0), 0.0028, 0.0046, muovi)
	var tera := PackedVector2Array()
	var hammas := [0.0, 0.0011, 0.0004, 0.0015, 0.0008, 0.0002, 0.0013, 0.0006]
	for i in 8:
		tera.append(Vector2(-0.0036 + float(hammas[i]), -0.024 - i * 0.0038))
		tera.append(Vector2(-0.0036 + float(hammas[i]), -0.0262 - i * 0.0038))
	tera.append(Vector2(0.0, -0.0555))
	for i in range(7, -1, -1):
		tera.append(Vector2(0.0036 - float(hammas[(i * 3 + 2) % 8]), -0.0262 - i * 0.0038))
		tera.append(Vector2(0.0036 - float(hammas[(i * 3 + 2) % 8]), -0.024 - i * 0.0038))
	tera.append(Vector2(0.0036, -0.0215))
	tera.append(Vector2(-0.0036, -0.0215))
	var kaanto := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO)  # silhuetin z -> x, paksuus z:n suuntaan
	var t0 := m.tf
	m.tf = t0 * kaanto
	m.levy(tera, 0.0010, 0.0003, teras, 0.0, 1)
	m.tf = t0
	# Kotiavain: messinkinen kolmiapilakanta ja puolipyöreä varsi, jossa kaarevat lovet.
	m.tf = Transform3D(Basis(Vector3.BACK, 0.22), Vector3(0.005, -0.0136, -0.0022))
	_kanta(m, func(a: float) -> float:
		var d := Vector2(sin(a), -cos(a))
		return clampf(0.0105 + 0.0035 * -d.y + 0.0012 * cos(a * 3.0), 0.0052, 0.0145) if d.y < 0.35 else 0.0056, 0.0026, 0.0024, messinki)
	var varsi := []
	for i in 34:
		var y := -0.0135 - i * 0.00092
		var lovi := 0.0
		if i > 6 and i < 32:
			lovi = [0.0, 0.0016, 0.0022, 0.0009, 0.0025, 0.0013][int((i - 7) / 5.0) % 6] * sin(PI * fposmod(i - 7, 5.0) / 5.0)
		var r := PackedVector3Array()
		var sade := 0.0032 if i < 32 else 0.0024
		for k in 13:
			var a := PI * k / 12.0
			r.append(Vector3(cos(a) * sade, y, minf(sin(a) * sade, sade - lovi * absf(cos(a) * 0.4 + 0.6))))
		varsi.append(r)
	m.loft(varsi, messinki, true, 30.0)
	# Nahkalätkä: pisaran muotoinen, tikkaus reunassa ja niitti.
	m.tf = Transform3D(Basis(Vector3.BACK, 0.62) * Basis(Vector3.RIGHT, 0.12), Vector3(0.0105, -0.0098, 0.0042)) * kaanto
	var lappu := Muoto.pyorista([Vector2(-0.0055, 0.004), Vector2(-0.0055, -0.007), Vector2(-0.0135, -0.018), Vector2(-0.0135, -0.047), Vector2(0.0135, -0.047), Vector2(0.0135, -0.018), Vector2(0.0055, -0.007), Vector2(0.0055, 0.004)], 0.005, 4)
	m.levy(lappu, 0.0013, 0.0006, nahka, 0.0, 2)
	for s: float in [-1.0, 1.0]:
		var tikki := [Vector2(-0.0112, -0.0195), Vector2(-0.0112, -0.0445), Vector2(0.0112, -0.0445), Vector2(0.0112, -0.0195)]
		for k in 3:
			var a: Vector2 = tikki[k]
			var b: Vector2 = tikki[k + 1]
			var kpl := roundi(a.distance_to(b) / 0.0032)
			for i in kpl:
				var u := a.lerp(b, (i + 0.2) / kpl)
				var v := a.lerp(b, (i + 0.8) / kpl)
				m.tanko(Vector3(s * 0.0013, u.y, u.x), Vector3(s * 0.0013, v.y, v.x), 0.00032, lanka, -1.0, 6)
		m.sorvi(Vector3(s * 0.0012, -0.002, 0), Vector3(s, 0, 0), [Vector2(0.0026, 0.0), Vector2(0.0024, 0.0006), Vector2(0.0, 0.001)], messinki, 14)
	return m.verkko()
