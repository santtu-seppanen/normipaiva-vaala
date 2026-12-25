extends RefCounted
## Tervauksen välineet (terva_game.gd, mokki.gd savusaunan seinusta): 9 litran peltisanko, jossa terva höyryää lämpimänä, ja leveä
## tervaharja. Esikuvat: Sokevan tervaharja (puurunko, valkofiiberi, 7 riviä) ja 9 litran tervasanko (pelti, lankasanka, etiketti).

const B := preload("res://scripts/build.gd")
const Kivi := preload("res://scripts/kiuaskivi.gd")

# Harja: origo kahvan päässä, +Y karvoihin päin, +X harjan leveys, +Z paksuus.
const VARSI_R := 0.0145
const RUNKO_Y := 0.32  # puurungon alapinta (kahvan puoli)
## Varren suunta, kun karvat ovat suoraan seinää vasten ja runko pystyssä: nousu ja kääntö seinän normaalista (rad). Varsi lähtee
## rungosta tässä kulmassa, joten käsi jää alas oikealle eikä ranne väänny (haettu testillä: terva_peli.tscn --osa=ote).
const VINO := Vector2(0.35, 0.6)
const RUNKO := Vector3(0.16, 0.024, 0.062)
const TYVI := 0.022  # karvojen tyvi rungon alapinnasta
const KARVA := 0.062
const OTE_Y := 0.085  # käden paikka varressa
# Teline seinän edessä (seinän kehys, mokki.gd tervaseinan_kehys): kaksi lankkua pölkyn ja kahden pukin päällä vaakasuorassa.
const TELINE_Y := -0.06  # lankkujen yläpinta saunan lattiasta
const TELINE_Z := -0.9  # keskilinjan etäisyys seinästä
const TELINE_X := 1.78  # lankkujen puolikas
const LANKKU := Vector2(0.195, 0.045)

# Sanko: origo pohjan keskellä.
const SANKO_R := 0.128
const SANKO_POHJA := 0.12
const SANKO_H := 0.23
const PINTA_Y := 0.145  # tervan pinta
const SANKA_Y := 0.352  # puurullan akselin korkeus pohjasta, sanka pystyssä
const RULLA_R := 0.0115
const VALI := 0.0048  # tervan raja irti sisäpinnasta: sorvatun kyljen tahkot käyvät ympyrän sisäpuolella

const PUU := Color(0.66, 0.5, 0.31)
const TERVA := Color(0.026, 0.014, 0.008)


static func terva_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = TERVA
	m.roughness = 0.2
	m.metallic_specular = 0.4
	return m


## Tervaharja. Metatiedossa "karvat" = karvojen materiaali (taipuma, etaisyys, terva).
static func harja() -> Node3D:
	var n := Node3D.new()
	# Sorvattu koivuvarsi: pää pyöreä, keskellä hieman paksumpi, kaulan kohdalla ohuempi.
	var prof: Array = [Vector2(0, -0.004), Vector2(0.008, -0.003), Vector2(0.0128, 0.003), Vector2(0.0142, 0.012), Vector2(0.0145, 0.05), Vector2(0.0145, 0.14),
		Vector2(0.0135, 0.22), Vector2(0.0122, 0.275), Vector2(0.0128, 0.3), Vector2(0.0145, RUNKO_Y + 0.004), Vector2(0, RUNKO_Y + 0.004)]
	B.mesh(n, Kivi.sorvi(prof), Vector3.ZERO, PUU)
	# Tervaisia sormenjälkiä ja valumia varressa rungon lähellä.
	for q: Array in [[0.285, 0.0127, 0.02], [0.25, 0.0131, 0.006], [0.215, 0.0137, 0.004]]:
		B.mesh(n, B.cyl(q[1], q[1] + 0.0004, q[2], 16), Vector3(0, q[0], 0), Color(0.12, 0.065, 0.032))
	# Puurunko varren päässä vinossa: pyöristetyt päät ja viiste yläreunassa. Kehys: origo rungon alapinnassa, +Y karvoihin.
	var runko := Node3D.new()
	runko.transform = paa()
	n.add_child(runko)
	var puu := PUU.darkened(0.12)
	var ry := RUNKO.y / 2.0
	B.mesh(runko, B.boxm(Vector3(RUNKO.x - 0.02, RUNKO.y, RUNKO.z)), Vector3(0, ry, 0), puu)
	for sx: float in [-1.0, 1.0]:
		B.mesh(runko, B.boxm(Vector3(0.012, RUNKO.y, RUNKO.z - 0.012)), Vector3(sx * (RUNKO.x / 2.0 - 0.006), ry, 0), puu)
		for sz: float in [-1.0, 1.0]:
			B.mesh(runko, B.cyl(0.0075, 0.0075, RUNKO.y, 12), Vector3(sx * (RUNKO.x / 2.0 - 0.0085), ry, sz * (RUNKO.z / 2.0 - 0.0075)), puu)
	B.mesh(runko, B.boxm(Vector3(RUNKO.x - 0.026, 0.005, RUNKO.z - 0.012)), Vector3(0, -0.002, 0), PUU)
	B.mesh(runko, B.sphere(0.021, 16), Vector3(0, 0.0, 0), PUU.darkened(0.06)).scale = Vector3(1.15, 0.8, 1.0)  # varren kanta
	# Terva on tummentanut rungon karvojen puolelta.
	B.mesh(runko, B.boxm(Vector3(RUNKO.x + 0.001, 0.007, RUNKO.z + 0.001)), Vector3(0, TYVI - 0.0025, 0), Color(0.1, 0.055, 0.028))
	var karvat := MeshInstance3D.new()
	karvat.mesh = _karvat()
	var m := B.shader_mat("res://shaders/tervaharja.gdshader", {"pituus": KARVA, "leveys": RUNKO.x})
	vapaat(m)
	karvat.material_override = m
	karvat.position = Vector3(0, TYVI, 0)
	runko.add_child(karvat)
	n.set_meta("karvat", m)
	return n


## Rungon kehys varren kehyksessä: origo rungon alapinnassa, +Y karvojen suunta, +X harjan leveys.
static func paa() -> Transform3D:
	var y := varren_suunta(VINO.x, VINO.y)
	var x := (Vector3.UP - y * y.y).normalized()
	var seinalla := Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT)  # rungon kehys seinää vasten: leveys ylös, karvat +Z
	return Transform3D(Basis(x, y, x.cross(y)).inverse() * seinalla, Vector3(0, RUNKO_Y, 0))


## Varren suunta (kädestä harjaan) seinän kehyksessä: nousu ylös ja sivu vasemmalle seinän normaalista (rad).
static func varren_suunta(nousu: float, sivu: float) -> Vector3:
	return Vector3(sin(sivu) * cos(nousu), sin(nousu), cos(sivu) * cos(nousu))


## Karvojen kärkien keskikohta varren kehyksessä.
static func karki() -> Vector3:
	return paa() * Vector3(0, TYVI + KARVA, 0)


## Karvat suorina (harja ilmassa).
static func vapaat(m: ShaderMaterial) -> void:
	var e := PackedFloat32Array()
	e.resize(9)
	e.fill(KARVA)
	m.set_shader_parameter("etaisyys", e)
	m.set_shader_parameter("taipuma", Vector3.ZERO)


## 7 riviä karvatuppoja: jokainen tuppo on viisi kärkeä kohti suippenevaa kuitukimppua.
static func _karvat() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for rivi in 7:
		for k in 17:
			var x0 := (k - 8.0) * 0.0092 + (0.0023 if rivi % 2 == 0 else -0.0023)
			var z0 := (rivi - 3.0) * 0.0082
			for kimppu in 5:
				var savy := rng.randf()
				var tyvi := Vector3(x0 + rng.randf_range(-0.002, 0.002), 0, z0 + rng.randf_range(-0.002, 0.002))
				var karki := tyvi + Vector3(rng.randf_range(-0.0035, 0.0035) + x0 * 0.05, KARVA * rng.randf_range(0.94, 1.0), rng.randf_range(-0.0035, 0.0035) + z0 * 0.12)
				var kulma := rng.randf() * PI
				var s := Vector3(cos(kulma), 0, sin(kulma))
				var nrm := Vector3(-s.z, 0.25, s.x).normalized()
				for osa in 3:
					var ta := osa / 3.0
					var tb := (osa + 1) / 3.0
					var wa := lerpf(0.0026, 0.0012, ta)
					var wb := lerpf(0.0026, 0.0012, tb)
					var a := tyvi.lerp(karki, ta)
					var b := tyvi.lerp(karki, tb)
					for q: Array in [[a - s * wa, ta], [b - s * wb, tb], [b + s * wb, tb], [a - s * wa, ta], [b + s * wb, tb], [a + s * wa, ta]]:
						st.set_color(Color(q[1], savy, 0))
						st.set_normal(nrm)
						st.add_vertex(q[0])
	return st.commit()


## Tervasanko: pelti, vaalea yläreuna, puukuvioinen etiketti, lankasanka puurullalla ja kylkeä pitkin valunutta tervaa.
## sanka_ylos = kannettaessa, muuten sanka lepää reunaa vasten. Metatiedossa "pinta" = tervan pinta (väreilyä varten).
static func sanko(sanka_ylos := false) -> Node3D:
	var n := Node3D.new()
	var r_y := func(y: float) -> float: return lerpf(SANKO_POHJA, SANKO_R, y / SANKO_H)
	var pelti := StandardMaterial3D.new()
	pelti.albedo_color = Color(0.8, 0.79, 0.75)
	pelti.metallic = 0.35
	pelti.roughness = 0.42
	var h := SANKO_H
	var prof: Array = [Vector2(0, 0.004), Vector2(SANKO_POHJA - 0.006, 0.004), Vector2(SANKO_POHJA - 0.004, 0), Vector2(SANKO_POHJA + 0.003, 0), Vector2(SANKO_POHJA + 0.003, 0.007),
		Vector2(r_y.call(0.01), 0.01), Vector2(r_y.call(h * 0.8), h * 0.8), Vector2(r_y.call(h * 0.815) + 0.0025, h * 0.815), Vector2(r_y.call(h * 0.83), h * 0.83),
		Vector2(r_y.call(h - 0.012), h - 0.012), Vector2(SANKO_R + 0.005, h - 0.009), Vector2(SANKO_R + 0.006, h - 0.004), Vector2(SANKO_R + 0.003, h),
		Vector2(SANKO_R - 0.002, h - 0.001), Vector2(SANKO_POHJA - 0.003, 0.008), Vector2(0, 0.008)]
	B.mesh(n, Kivi.sorvi(prof), Vector3.ZERO, Color.WHITE).material_override = pelti
	# Etiketti: tummanruskea puukuvioinen paperi kyljen ympäri ja vaalea kirjoitus kaarella.
	var et: Array = []
	for y: float in [0.022, 0.026, h * 0.78 - 0.004, h * 0.78]:
		et.append(Vector2(r_y.call(y) + (0.0009 if y > 0.023 and y < h * 0.78 - 0.002 else 0.0002), y))
	B.mesh(n, Kivi.sorvi(et), Vector3.ZERO, Color(0.27, 0.13, 0.07))
	for k in 14:  # lautojen raot etiketin kuvassa
		var a := TAU * k / 14.0
		var rr: float = r_y.call(h * 0.4) + 0.0008
		var rako := B.mesh(n, B.boxm(Vector3(0.0022, h * 0.68, 0.001)), Vector3(sin(a) * rr, h * 0.435, cos(a) * rr), Color(0.15, 0.07, 0.04))
		rako.rotation = Vector3(atan((SANKO_R - SANKO_POHJA) / h), a, 0)
	for puoli: float in [0.0, PI]:
		_kaariteksti(n, "TERVA", 0.108, puoli, 66, 0.041, Color(0.95, 0.9, 0.78), r_y)
		_kaariteksti(n, "9 LITRAA", 0.052, puoli, 26, 0.0165, Color(0.93, 0.84, 0.6), r_y)
		_kaariteksti(n, "AITOA MÄNTYTERVAA", 0.158, puoli, 22, 0.0128, Color(0.93, 0.84, 0.6), r_y)
	# Korvat ja sanka (X-suunnassa).
	var lanka := Color(0.56, 0.57, 0.6)
	var korva_y := h - 0.03
	for s: float in [-1.0, 1.0]:
		B.mesh(n, B.cyl(0.012, 0.012, 0.004, 14), Vector3(s * (r_y.call(korva_y) + 0.002), korva_y, 0), Color(0.7, 0.7, 0.7), Vector3(0, 0, 90))
		B.mesh(n, B.cyl(0.004, 0.004, 0.012, 8), Vector3(s * (r_y.call(korva_y) + 0.006), korva_y, 0), lanka, Vector3(0, 0, 90))
	var sanka := Node3D.new()
	sanka.name = "Sanka"
	sanka.position = Vector3(0, korva_y, 0)
	n.add_child(sanka)
	var kr := SANKO_R + 0.006
	var kh := SANKA_Y - korva_y
	var ed := Vector3(-kr, 0, 0)
	for k in range(1, 17):
		var a := PI * k / 16.0
		var p := Vector3(-kr * cos(a), kh * pow(sin(a), 0.8), 0)
		if absf(p.x) > 0.052 or absf(ed.x) > 0.052:
			B.tube(sanka, ed, p, 0.0019, lanka)
		ed = p
	B.tube(sanka, Vector3(-0.06, kh, 0), Vector3(0.06, kh, 0), 0.0019, lanka)
	B.mesh(sanka, B.cyl(RULLA_R, RULLA_R, 0.1, 16), Vector3(0, kh, 0), PUU, Vector3(0, 0, 90))
	if not sanka_ylos:
		sanka.rotation.x = 1.86
	# Terva: kiiltävä pinta ja sen reuna pellissä; kyljessä valumia ja reunalla harjan pyyhkäisyn jälki.
	var tm := terva_mat()
	var pinta := B.mesh(n, B.cyl(r_y.call(PINTA_Y) - 0.003, r_y.call(PINTA_Y) - 0.003, 0.004, 32), Vector3(0, PINTA_Y - 0.002, 0), Color.WHITE)
	pinta.material_override = tm
	n.set_meta("pinta", pinta)
	n.add_child(_sisaraja(r_y, tm))
	for q: Array in [[0.5, 0.11, 0.009], [0.62, 0.06, 0.006], [0.42, 0.045, 0.005], [3.4, 0.08, 0.007], [3.55, 0.035, 0.005]]:
		_valunut(n, q[0], q[1], q[2], r_y, tm)
	for k in 17:  # reunalle pyyhitty terva: yhtenäinen paksu juova, ohenee päistään
		var u := k / 16.0
		var a := 0.33 + 0.4 * u
		var h2 := B.mesh(n, B.sphere(1.0, 10), Vector3(sin(a) * (SANKO_R + 0.002), h - 0.0015, cos(a) * (SANKO_R + 0.002)), Color.WHITE)
		h2.scale = Vector3(0.0062, 0.0048, 0.0062) * (0.35 + 0.65 * sqrt(sin(PI * u)))
		h2.material_override = tm
	return n


## Tervan raja sangon sisäpinnassa: yhtenäinen rengas pinnasta ylös, yläreuna aaltoilee (terva on laskenut käytössä).
static func _sisaraja(r_y: Callable, tm: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 72
	var ala: float = r_y.call(PINTA_Y) - VALI
	for k in n:
		var v: Array = []
		for a: float in [TAU * k / n, TAU * (k + 1) / n]:
			var hh := 0.02 + 0.009 * sin(a * 3.0 + 0.7) + 0.005 * sin(a * 7.0) + 0.003 * sin(a * 17.0)
			var suunta := Vector3(sin(a), 0, cos(a))
			v.append([suunta * ala + Vector3(0, PINTA_Y - 0.002, 0), suunta * (r_y.call(PINTA_Y + hh) - VALI) + Vector3(0, PINTA_Y + hh, 0), -suunta])
		for q: Array in [[v[0][0], v[0][2]], [v[1][0], v[1][2]], [v[1][1], v[1][2]], [v[0][0], v[0][2]], [v[1][1], v[1][2]], [v[0][1], v[0][2]]]:
			st.set_normal(q[1])
			st.add_vertex(q[0])
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := (tm as StandardMaterial3D).duplicate() as StandardMaterial3D
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	return m


## Kylkeä pitkin valunut terva kulmassa a: kapea nauha reunalta alas ja pisara päässä.
static func _valunut(n: Node3D, a: float, matka: float, leveys: float, r_y: Callable, tm: Material) -> void:
	var osia := 5
	for k in osia:
		var y := SANKO_H - 0.004 - matka * (k + 0.5) / osia
		var rr: float = r_y.call(y) + 0.0012 + (0.004 if y > SANKO_H - 0.012 else 0.0)
		var m := B.mesh(n, B.boxm(Vector3(leveys * (1.0 - 0.12 * k), matka / osia + 0.001, 0.0022)), Vector3(sin(a) * rr, y, cos(a) * rr), Color.WHITE)
		m.rotation.y = a
		m.material_override = tm
	var py := SANKO_H - 0.004 - matka
	var p := B.mesh(n, B.sphere(leveys * 0.62, 10), Vector3(sin(a) * (r_y.call(py) + 0.0012), py, cos(a) * (r_y.call(py) + 0.0012)), Color.WHITE)
	p.scale = Vector3(1, 1.5, 0.45)
	p.rotation.y = a
	p.material_override = tm


## Kirjaimet sangon kyljen kaarella, jokainen omassa suunnassaan (suora teksti irtoaisi kyljestä reunoistaan).
static func _kaariteksti(n: Node3D, teksti: String, y: float, keski: float, koko: int, vali: float, vari: Color, r_y: Callable) -> void:
	var rr: float = r_y.call(y) + 0.0016
	for k in teksti.length():
		if teksti[k] == " ":
			continue
		var a := keski + (k - (teksti.length() - 1) / 2.0) * vali / rr
		var l := Label3D.new()
		l.text = teksti[k]
		l.font_size = koko
		l.pixel_size = 0.0008
		l.outline_size = 0
		l.modulate = vari
		l.shaded = true
		l.double_sided = false
		l.position = Vector3(sin(a) * rr, y, cos(a) * rr)
		l.rotation = Vector3(0, a, 0)
		n.add_child(l)


## Sangon kansi: pyöreä peltilevy, alapuoli tervassa.
static func kansi() -> Node3D:
	var n := Node3D.new()
	var pelti := StandardMaterial3D.new()
	pelti.albedo_color = Color(0.8, 0.79, 0.75)
	pelti.metallic = 0.35
	pelti.roughness = 0.42
	var r := SANKO_R + 0.004
	var prof: Array = [Vector2(0, 0.004), Vector2(r - 0.016, 0.004), Vector2(r - 0.013, 0.0), Vector2(r - 0.003, 0.0), Vector2(r, 0.004), Vector2(r, 0.01), Vector2(r - 0.004, 0.011),
		Vector2(r - 0.012, 0.008), Vector2(0, 0.008)]
	B.mesh(n, Kivi.sorvi(prof), Vector3.ZERO, Color.WHITE).material_override = pelti
	var t := B.mesh(n, B.cyl(r - 0.03, r - 0.026, 0.0016, 28), Vector3(0.006, 0.0088, -0.004), Color.WHITE)
	t.material_override = terva_mat()
	return n


## Teline seinän edessä: kaksi lankkua, joita kannattaa ylärinteessä pölkky ja alarinteessä kaksi pukkia. Seinän kehys
## (mokki.gd tervaseinan_kehys); maa = maan korkeus kehyksen kohdassa Vector2(x, z), pukin jalat ulottuvat rinteeseen.
static func teline(maa: Callable) -> StaticBody3D:
	var n := StaticBody3D.new()
	var uusi := B.shader_mat("res://shaders/lauta.gdshader", {"vari": Color(0.6, 0.47, 0.31), "akseli": Vector3.UP, "karheus": 0.85})
	var vanha := B.shader_mat("res://shaders/lauta.gdshader", {"vari": Color(0.43, 0.37, 0.29), "akseli": Vector3.UP, "karheus": 0.9})
	var ala := TELINE_Y - LANKKU.y
	for s: float in [-1.0, 1.0]:
		var z := TELINE_Z + s * (LANKKU.x / 2.0 + 0.005)
		var ero := 0.05 * s  # lankut eivät ole tasan
		_rima(n, Vector3(-TELINE_X + ero, ala + LANKKU.y / 2.0, z), Vector3(TELINE_X + ero, ala + LANKKU.y / 2.0, z), Vector2(LANKKU.x, LANKKU.y), uusi if s > 0.0 else vanha)
	# Tervatippoja lankuilla.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in 16:
		var r := rng.randf_range(0.003, 0.011)
		var s := 1.0 if k % 2 == 0 else -1.0
		B.mesh(n, B.cyl(r, r, 0.0014, 12), Vector3(rng.randf_range(-1.6, 1.6), TELINE_Y + 0.0005, TELINE_Z + s * rng.randf_range(0.02, 0.18)), TERVA)
	# Pölkky ylärinteessä: poikittain lankkujen alla, alapuoli maassa.
	var px := -1.42
	var py := (ala + float(maa.call(Vector2(px, TELINE_Z)))) / 2.0
	var pr := maxf(0.09, ala - py)
	B.mesh(n, B.cyl(pr, pr, 0.56, 18), Vector3(px, ala - pr, TELINE_Z), Color(0.36, 0.27, 0.19), Vector3(90, 0, 0))
	for s: float in [-1.0, 1.0]:
		B.mesh(n, B.cyl(pr - 0.012, pr - 0.012, 0.004, 18), Vector3(px, ala - pr, TELINE_Z + s * 0.281), Color(0.62, 0.5, 0.34), Vector3(90, 0, 0))
	n.add_child(B.box_shape(Vector3(2.0 * TELINE_X, LANKKU.y, 2.0 * LANKKU.x + 0.01), Vector3(0, ala + LANKKU.y / 2.0, TELINE_Z)))
	n.add_child(B.box_shape(Vector3(2.0 * pr, 2.0 * pr, 0.56), Vector3(px, ala - pr, TELINE_Z)))
	for x: float in [0.02, 1.45]:
		_pukki(n, x, ala, maa, vanha)
	return n


## Pukki: poikkipuu lankkujen alla ja neljä haralla olevaa jalkaa, joita sivulaudat sitovat.
static func _pukki(n: StaticBody3D, x: float, yla: float, maa: Callable, m: Material) -> void:
	var puoli := 0.33
	_rima(n, Vector3(x, yla - 0.049, TELINE_Z - puoli), Vector3(x, yla - 0.049, TELINE_Z + puoli), Vector2(0.048, 0.098), m)
	var kork: float = yla - float(maa.call(Vector2(x, TELINE_Z)))
	for sz: float in [-1.0, 1.0]:
		var keskella: Array = []
		for sx: float in [-1.0, 1.0]:
			var a := Vector3(x + sx * 0.036, yla - 0.012, TELINE_Z + sz * (puoli - 0.07))
			var jx := x + sx * (0.05 + 0.3 * kork)
			var jz := TELINE_Z + sz * (puoli + 0.02)
			var b := Vector3(jx, float(maa.call(Vector2(jx, jz))) - 0.03, jz)
			_rima(n, a, b, Vector2(0.072, 0.024), m, Vector3(0, 0, 1))
			keskella.append(a.lerp(b, 0.62) + Vector3(0, 0, sz * 0.026))
		if kork > 0.35:  # sivulauta jalkojen ulkopinnassa
			var ulos: Vector3 = ((keskella[1] as Vector3) - (keskella[0] as Vector3)).normalized() * 0.05
			_rima(n, keskella[0] - ulos, keskella[1] + ulos, Vector2(0.024, 0.07), m, Vector3(0, 0, 1))
	n.add_child(B.box_shape(Vector3(0.12 + 0.5 * kork, kork, 2.0 * puoli), Vector3(x, yla - kork / 2.0, TELINE_Z)))


## Sahatavara pisteestä a pisteeseen b: koko = poikkileikkaus (x = leveys, y = paksuus), levea = leveän sivun suunta. Kappaleen
## +Y on pituussuunta (lauta.gdshader akseli).
static func _rima(n: Node3D, a: Vector3, b: Vector3, koko: Vector2, m: Material, levea := Vector3.ZERO) -> void:
	var y := (b - a).normalized()
	if levea == Vector3.ZERO:
		levea = Vector3(0, 0, 1) if absf(y.z) < 0.5 else Vector3.RIGHT
	var x := (levea - y * levea.dot(y)).normalized()
	var r := MeshInstance3D.new()
	r.mesh = B.boxm(Vector3(koko.x, a.distance_to(b), koko.y))
	r.material_override = m
	r.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2.0)
	n.add_child(r)
