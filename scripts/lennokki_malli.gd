extends RefCounted
## Utajärven rakkareiden lennokki (kerhon kauko-ohjattava kone, kaisua_lennokit.gd ja lennokki_game.gd): muoto käyttäjän
## toisen kuvan mukaan (2026-12-25). Tasaisen harmaa, paksu ja kulmista pyöristetty runko, nokka viistottu ylhäältä matalaksi
## huuleksi, kapeat suorat siivet keskellä rungon alareunassa ja perässä kolme kapeaa evää (yksi ylös, kaksi viistoon alas).
## Perässä tumma suutin. Kerhon tunnus UR ja numero rungon kyljessä ovat omia.
##
## Akselit: -Z = nokka, +X = oikea siipi, origo rungon keskellä. Mitat metreinä (pituus 3,4, kärkiväli 4,1).

const V := preload("res://scripts/vehicles.gd")
const B := preload("res://scripts/build.gd")

const PITUUS := 3.4
const SIIPI := Vector3(1.12, -0.15, 0.06)  # oikean siiven keskikohta


## Palauttaa {"root", "keula"}. keula = true: nokka on oma osansa saranalla (lennokit_vaalassa.gd avaa sen). siivet = false: oikea siipi puuttuu (irtosiipi lentää erikseen).
static func luo(isa: Node, nro := 1, merkit := true, siivet := true, keula := false) -> Dictionary:
	var root := Node3D.new()
	isa.add_child(root)
	var harmaa := V._mat("lennokki_harmaa", Color(0.66, 0.67, 0.68), 0.05, 0.6)
	var ala := V._mat("lennokki_ala", Color(0.44, 0.45, 0.46), 0.05, 0.7)
	var musta := V._mat("lennokki_musta", Color(0.05, 0.05, 0.055), 0.1, 0.6)
	var kaaret: Array = []
	# [z, puolileveys, ala, ylä, alakulman säde, yläkulman säde]
	for k: Array in [[-1.7, 0.17, -0.19, -0.125, 0.025, 0.03], [-1.67, 0.21, -0.215, -0.09, 0.03, 0.05], [-1.56, 0.245, -0.23, -0.01, 0.04, 0.09],
			[-1.36, 0.27, -0.235, 0.12, 0.04, 0.13], [-1.16, 0.28, -0.235, 0.2, 0.04, 0.14], [-0.98, 0.285, -0.235, 0.225, 0.04, 0.14],
			[0.85, 0.285, -0.235, 0.225, 0.04, 0.14], [1.2, 0.265, -0.21, 0.215, 0.05, 0.14], [1.48, 0.225, -0.16, 0.185, 0.07, 0.13],
			[1.63, 0.18, -0.11, 0.145, 0.08, 0.11], [1.7, 0.13, -0.06, 0.095, 0.06, 0.07]]:
		kaaret.append(_poikki(k[0], k[1], k[2], k[3], k[4], k[5]))
	_loft(root, kaaret if not keula else kaaret.slice(5), harmaa)
	if keula:
		V.part(root, B.boxm(Vector3(0.46, 0.36, 0.02)), Vector3(0, -0.005, -0.985), musta)  # tyhjä lasti
	V.part(root, B.boxm(Vector3(0.42, 0.012, 2.5 if not keula else 1.8)), Vector3(0, -0.236, -0.15 if not keula else 0.0), ala)  # tummempi vatsalevy
	for sx: float in ([-1.0, 1.0] if siivet else [-1.0]):
		_kapea(root, sx, harmaa)
	# Evät: ylös ja viistoon alas, taaksepäin nojaavat ja kärkeä kohti kapenevat.
	for a: float in [0.0, TAU / 3.0, -TAU / 3.0]:
		_eva(root, a, harmaa)
	V.part(root, B.cyl(0.075, 0.085, 0.1, 18), Vector3(0, 0.017, 1.73), musta, Vector3(PI / 2.0, 0, 0))
	V._merge_parts(root, 0, "lennokki2/%s/%s" % [siivet, keula])
	var nokka: Node3D = null
	if keula:
		nokka = Node3D.new()
		nokka.position = Vector3(0, 0.225, -0.98)
		root.add_child(nokka)
		var osat: Array = []
		for kr: PackedVector3Array in kaaret.slice(0, 6):
			var o := PackedVector3Array()
			for q: Vector3 in kr:
				o.append(q - nokka.position)
			osat.append(o)
		_loft(nokka, osat, harmaa)
	if merkit:
		for sx: float in [-1.0, 1.0]:
			var l := B.label(root, "UR %d" % nro, Vector3(sx * 0.288, 0.0, 0.95 - 0.35), 96, Color(0.2, 0.21, 0.23))
			l.pixel_size = 0.0022
			l.rotation.y = sx * PI / 2.0
			l.double_sided = false
	return {"root": root, "keula": nokka}


## Irronnut oikea siipi (räjähdyksessä): origo siiven keskellä (SIIPI).
static func irtosiipi(isa: Node) -> Node3D:
	var n := Node3D.new()
	isa.add_child(n)
	var sisus := Node3D.new()
	sisus.position = -SIIPI
	n.add_child(sisus)
	_kapea(sisus, 1.0, V._mat("lennokki_harmaa", Color(0.66, 0.67, 0.68), 0.05, 0.6))
	return n


## Hylystä irti lentänyt moottori (vierii pellolla), akseli X.
static func moottori(isa: Node3D) -> void:
	var musta := V._mat("lennokki_moottori", Color(0.12, 0.11, 0.1), 0.4, 0.6)
	V.part(isa, B.cyl(0.14, 0.14, 0.42, 16), Vector3.ZERO, musta, Vector3(0, 0, PI / 2.0))
	for x: float in [-0.16, 0.0, 0.16]:
		V.part(isa, B.cyl(0.155, 0.155, 0.035, 16), Vector3(x, 0, 0), V._mat("lennokki_rengas", Color(0.35, 0.3, 0.26), 0.6, 0.5), Vector3(0, 0, PI / 2.0))


## Palanut kone: noki kaikkien osien päälle.
static func nokea(root: Node3D, vahvuus := 0.8) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.025, 0.022, 0.02, vahvuus)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	for q: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		q.material_overlay = m


# --- Muodot ----------------------------------------------------------------------------------------------------------

## Pinta peräkkäisten kehien välille ja päät umpeen. Kolmion kiertosuunta valitaan ulospäin (kehän keskeltä).
static func _loft(isa: Node3D, kaaret: Array, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kesk: Array = []
	for k: PackedVector3Array in kaaret:
		var s := Vector3.ZERO
		for q in k:
			s += q
		kesk.append(s / k.size())
	for i in kaaret.size() - 1:
		var a: PackedVector3Array = kaaret[i]
		var b: PackedVector3Array = kaaret[i + 1]
		var c: Vector3 = (kesk[i] + kesk[i + 1]) / 2.0
		for j in a.size():
			var j1 := (j + 1) % a.size()
			_kolmio(st, a[j], a[j1], b[j1], c)
			_kolmio(st, a[j], b[j1], b[j], c)
	var eka: PackedVector3Array = kaaret[0]
	var vika: PackedVector3Array = kaaret[-1]
	for j in range(1, eka.size() - 1):
		_kolmio(st, eka[0], eka[j], eka[j + 1], kesk[1])
		_kolmio(st, vika[0], vika[j], vika[j + 1], kesk[-2])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	isa.add_child(mi)
	return mi


static func _kolmio(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, sisus: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length() < 1e-9:
		return
	n = n.normalized()
	var ulos := n.dot((a + b + c) / 3.0 - sisus) > 0.0
	if not ulos:
		n = -n
	for q: Vector3 in ([a, c, b] if ulos else [a, b, c]):  # Godotin etupuoli on myötäpäivään
		st.set_normal(n)
		st.add_vertex(q)


## Rungon poikkileikkaus: suorakaide, jonka ala- ja yläkulmat on pyöristetty eri säteillä (4 väliä kulmaa kohti).
static func _poikki(z: float, w: float, ala: float, yla: float, ra: float, ry: float) -> PackedVector3Array:
	var o := PackedVector3Array()
	for k: Array in [[w - ra, ala + ra, ra, -PI / 2.0], [w - ry, yla - ry, ry, 0.0], [-w + ry, yla - ry, ry, PI / 2.0], [-w + ra, ala + ra, ra, PI]]:
		for i in 5:
			var a: float = k[3] + PI / 2.0 * i / 4.0
			o.append(Vector3(k[0] + cos(a) * k[2], k[1] + sin(a) * k[2], z))
	return o


## Kapea levy-osa kahden akselin tasossa: kohdat [matka tyvestä, etureuna z, takareuna z, paksuus]; kehys = tyvi ja akselit
## (x = pituus, y = paksuus, z = jänne).
static func _lapa(isa: Node3D, kehys: Transform3D, kohdat: Array, mat: Material) -> void:
	var kaaret: Array = []
	for k: Array in kohdat:
		var o := PackedVector3Array()
		var j: float = k[2] - k[1]
		var t: float = k[3]
		for q: Array in [[0.0, 0.0], [0.12, 0.42], [0.38, 0.5], [0.72, 0.32], [1.0, 0.03], [1.0, -0.03], [0.72, -0.3], [0.38, -0.42], [0.12, -0.36]]:
			o.append(kehys * Vector3(k[0], q[1] * t, k[1] + q[0] * j))
		kaaret.append(o)
	_loft(isa, kaaret, mat)


## Siipi: kapea ja suora, hieman taaksepäin nojaava, pyöreä kärki.
static func _kapea(isa: Node3D, sx: float, mat: Material) -> void:
	var kehys := Transform3D(Basis(Vector3(sx, 0, 0), Vector3.UP, Vector3(0, 0, 1)), Vector3(0, SIIPI.y, 0))
	_lapa(isa, kehys, [[0.16, -0.22, 0.2, 0.06], [1.1, -0.1, 0.24, 0.05], [1.92, 0.01, 0.27, 0.036], [2.0, 0.05, 0.265, 0.03],
		[2.05, 0.12, 0.24, 0.02]], mat)


static func _eva(isa: Node3D, kulma: float, mat: Material) -> void:
	var b := Basis(Vector3.BACK, kulma) * Basis(Vector3.UP, Vector3.LEFT, Vector3.BACK)
	_lapa(isa, Transform3D(b, Vector3(0, 0.015, 0)), [[0.12, 1.12, 1.52, 0.05], [0.62, 1.42, 1.68, 0.032], [0.72, 1.5, 1.7, 0.024], [0.75, 1.56, 1.69, 0.016]], mat)
