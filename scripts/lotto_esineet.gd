extends RefCounted
## Veikkaus-pisteen esineet (myymala.gd kuponkipiste, lotto_kuponki.gd): kuulakärkikynä kuulaketjussa, kynän pidike, kuponkiarkki, joka
## rypistyy palloksi (kuponki.gdshader) ja lokeroissa seisovat kupongit. Kynän origo on kärjessä ja runko +Y:hyn; tason kehys on
## kirjoitustason pinta: origo keskellä, +X oikealle, +Y ylös tasosta ja +Z lukijaan.

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Paperi := preload("res://scripts/lotto_paperi.gd")
const PINTA := preload("res://shaders/kuponki.gdshader")

const KYNA_R := 0.0052
const KYNA_L := 0.136
const PIDIKE := Vector3(0.335, 0.0, -0.105)  # tason kehyksessä
const REIKA := Vector3(0.0, 0.030, 0.006)  # kynän kärki pidikkeessä
const LENKKI := Vector3(0.020, 0.010, 0.022)  # ketjun kiinnitys pidikkeen kyljessä
const KETJU := 0.46  # ketjun pituus (m)
const HELMI := 0.0040  # kuulien väli
const LOKERO_Y := 1.2075  # lokeron pohja pisteen kehyksessä
const LOKERO_KULMA := 82.0


## Mainoskynä ketjussa: valkoinen runko, sininen ote ja metallinen lenkki päässä.
static func kyna(p: Node3D) -> Node3D:
	var n := Node3D.new()
	n.name = "Ketjukyna"
	p.add_child(n)
	var m := Muoto.new()
	var valko := K.emali(Color(0.94, 0.93, 0.90))
	var sini := K.emali(Color(0.09, 0.22, 0.58))
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0003, 0.0), Vector2(0.0009, 0.0024), Vector2(0.0012, 0.0055)], K.rosteri(Color(0.82, 0.83, 0.85)), 14)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0015, 0.0055), Vector2(0.0030, 0.0120), Vector2(0.0047, 0.0210)], K.rosteri(Color(0.80, 0.81, 0.83)), 20)
	var ote: Array = [Vector2(0.0049, 0.0210)]
	for i in 7:  # kumiotteen urat
		ote.append_array([Vector2(0.0052, 0.0225 + i * 0.0038), Vector2(0.0052, 0.0250 + i * 0.0038), Vector2(0.00485, 0.0257 + i * 0.0038)])
	m.sorvi(Vector3.ZERO, Vector3.UP, ote, B.mat(Color(0.10, 0.20, 0.52)), 20)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0049, 0.0490), Vector2(0.0050, 0.0510), Vector2(0.0050, 0.1210), Vector2(0.0047, 0.1230)], valko, 20)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0051, 0.1225), Vector2(0.0051, 0.1310), Vector2(0.0034, 0.1335), Vector2(0.0, 0.1340)], sini, 20)
	m.solmu(n, "Runko")
	var r := TorusMesh.new()
	r.inner_radius = 0.0013
	r.outer_radius = 0.0025
	r.rings = 18
	r.ring_segments = 8
	S.osa(n, r, Vector3(0, KYNA_L - 0.0006, 0), K.rosteri(Color(0.82, 0.83, 0.85)), Vector3(90, 0, 0))
	var t := S.teksti(n, "VEIKKAUS", Vector3(0, 0.086, 0.00515), 3, Color(0.09, 0.22, 0.58), "lihava")
	t.rotation = Vector3(0, 0, PI / 2.0)
	t.pixel_size *= 0.24
	return n


## Pidike tasossa: sininen jalusta, kromattu holkki ja ketjun lenkki.
static func pidike(p: Node3D) -> Node3D:
	var n := Node3D.new()
	n.name = "Kynanpidike"
	p.add_child(n)
	n.position = PIDIKE
	var m := Muoto.new()
	var sini := K.emali(Color(0.09, 0.22, 0.58))
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.030, 0.0), Vector2(0.030, 0.006), Vector2(0.027, 0.0095), Vector2(0.0125, 0.013), Vector2(0.0115, 0.014)], sini, 30)
	var h := kynan_paikka().basis.y  # holkki kynän suuntaan
	var a := REIKA - h * 0.020
	m.sorvi(a, h, [Vector2(0.0098, 0.0), Vector2(0.0092, 0.030), Vector2(0.0098, 0.034), Vector2(0.0090, 0.0355), Vector2(0.0068, 0.0350), Vector2(0.0064, 0.0150), Vector2(0.0, 0.0150)], K.rosteri(Color(0.82, 0.83, 0.85)), 24)
	m.solmu(n, "Jalusta")
	var r := TorusMesh.new()
	r.inner_radius = 0.0022
	r.outer_radius = 0.0040
	r.rings = 20
	r.ring_segments = 8
	S.osa(n, r, LENKKI - Vector3(0.002, 0.001, 0.002), K.rosteri(Color(0.82, 0.83, 0.85)), Vector3(0, 45, 90))
	return n


## Kynä pidikkeessä (tason kehyksessä pidikkeen paikan suhteen): pää pelaajaan ja oikealle.
static func kynan_paikka() -> Transform3D:
	var y := Vector3(0.30, 1.0, 0.42).normalized()
	var x := y.cross(Vector3(0, 0, 1)).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), REIKA)


static func ketju(p: Node3D) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var kuula := SphereMesh.new()
	kuula.radius = 0.00165
	kuula.height = 0.0033
	kuula.radial_segments = 10
	kuula.rings = 5
	mm.mesh = kuula
	mm.instance_count = int(KETJU / HELMI) + 1
	var n := MultiMeshInstance3D.new()
	n.name = "Kuulaketju"
	n.multimesh = mm
	n.material_override = K.rosteri(Color(0.82, 0.83, 0.85))
	p.add_child(n)
	return n


const PAINO := Vector3(0, -0.96126170, -0.27563736)  # alaspäin tason kehyksessä (taso on 16 astetta kallellaan)


## Ketju pisteestä a (kynän lenkki) pisteeseen b (pidike) tason kehyksessä: ketju roikkuu painovoimasta ja makaa tasolla. Ensimmäinen
## kutsu asettaa sen lepoon, seuraavat laskevat yhden askeleen.
static func ripusta(n: MultiMeshInstance3D, a: Vector3, b: Vector3) -> void:
	var osia := 46
	var uusi := not n.has_meta("p")
	var p: PackedVector3Array = n.get_meta("p", PackedVector3Array())
	var e: PackedVector3Array = n.get_meta("e", PackedVector3Array())
	if uusi:
		for i in osia + 1:
			var t := float(i) / osia
			p.append(a.lerp(b, t) + Vector3(0.05, 0.0, 0.06) * sin(PI * t))
		e = p.duplicate()
	var vali := KETJU / osia
	for askel in (160 if uusi else 2):
		for i in range(1, osia):
			var v := (p[i] - e[i]) * (0.90 if p[i].y > 0.0019 else 0.45)
			e[i] = p[i]
			p[i] += v + PAINO * 9.8 / 14400.0
		for kierros in 14:
			p[0] = a
			p[osia] = b
			for i in osia:
				var d := p[i + 1] - p[i]
				var korj := d * (0.5 * (1.0 - vali / maxf(d.length(), 0.00001)))
				p[i] += korj
				p[i + 1] -= korj
			for i in range(1, osia):
				p[i].y = maxf(p[i].y, 0.0017)
	p[0] = a
	p[osia] = b
	n.set_meta("p", p)
	n.set_meta("e", e)
	var mm := n.multimesh
	for i in mm.instance_count:
		var t := float(i) / (mm.instance_count - 1) * osia
		var k := mini(int(t), osia - 1)
		mm.set_instance_transform(i, Transform3D(Basis(), p[k].lerp(p[k + 1], t - k)))


## Kuponkiarkki, jonka kuva on t. Verkko on tiheä rypistystä varten.
static func arkki(p: Node3D, t: Texture2D, tihea := true) -> MeshInstance3D:
	var q := PlaneMesh.new()
	q.size = Paperi.MITAT
	q.subdivide_width = 54 if tihea else 4
	q.subdivide_depth = 26 if tihea else 1
	var m := ShaderMaterial.new()
	m.shader = PINTA
	m.set_shader_parameter("kuva", t)
	m.set_shader_parameter("koko", Paperi.MITAT)
	var n := MeshInstance3D.new()
	n.name = "Kuponki"
	n.mesh = q
	n.material_override = m
	n.extra_cull_margin = 0.05
	p.add_child(n)
	return n


## Kuponki lokerossa pisteen kehyksessä: pystyssä oikea laita ylöspäin, jolloin logot ovat luettavissa. x = nipun keskikohta, k = järjestys takaa.
static func lokerossa(x: float, k: int) -> Transform3D:
	var a := deg_to_rad(LOKERO_KULMA)
	var ylos := Vector3(0, sin(a), -cos(a))
	var eteen := Vector3(0, cos(a), sin(a))
	return Transform3D(Basis(ylos, eteen, Vector3.RIGHT), Vector3(x, LOKERO_Y, 0.046 + k * 0.011 + 0.110 * cos(a)) + ylos * (Paperi.MITAT.x / 2.0))
