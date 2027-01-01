extends RefCounted
## Varuskunnan paloasema (OSM 150785257) rinnetalona: MML:n laserkeilaus 2020 (yläpiha 25,5 m, alapiha 15,5 m, matala osa 32,4 m ja
## korkea takaosa 35,9 m, N2000 − 155 m) ja Kajaanin ilmakuvat 1974, 1987 ja 2021 (tasakatto, alarinteen puolella ajopiha).
## Julkisivusta ei ole kuvaa: paloautojen taitto-ovet alapihalle ja ikkunarivit ovat arvio saman ajan paloasemien mukaan.
## Seinät, ikkunat ja katot tekee retki_varuskunta.gd kahtena talona (talot), ovet ja luiska tehdään täällä.

const B := preload("res://scripts/build.gd")

const ID := 150785257
const MATALA := 32.4  # räystäs, m kartan nollasta (kuten ez)
const KORKEA := 35.9
const OVI := Vector2(3.6, 3.8)
const OVET := [17.0, 21.6, 26.2, 30.8]  # ovien keskikohdat, m lounaisseinän luoteispäästä (tasainen osa alapihaa)
const LUISKA := 4.5
## Alapiha Kajaanin kehyksessä: ilmakuvissa 1987 ja 2021 kivetty alue lounaisseinästä alarinteeseen.
const PIHA := [[-1258.0, 2585.0], [-1238.0, 2600.5], [-1244.0, 2612.5], [-1255.0, 2615.0], [-1271.0, 2614.0], [-1283.0, 2612.0], [-1284.0, 2598.0],
	[-1280.0, 2583.0], [-1268.0, 2579.0]]


## Talo kahtena osana: matala pääosa ja korkea takaosa, joka jatkuu metrin pääosan sisään. "naapuri" = toisen osan pohja: sen sisään
## jäävät ikkunat jätetään pois. Käyntiovi ja kyltti ovat takaosassa yläpihalla.
static func talot(bd: Dictionary) -> Array:
	var p: Array = bd.pts
	var sisaan := (Vector2(p[2][0], p[2][1]) - Vector2(p[3][0], p[3][1])).normalized()
	var paa := bd.duplicate()
	paa.pts = [p[0], p[1], p[2], p[5], p[6], p[7]]
	paa.ez = MATALA
	var taka := bd.duplicate()
	taka.pts = [[p[2][0] + sisaan.x, p[2][1] + sisaan.y], p[3], p[4], [p[5][0] + sisaan.x, p[5][1] + sisaan.y]]
	taka.ez = KORKEA
	paa.naapuri = taka.pts
	taka.naapuri = paa.pts
	paa.ovi = false
	taka.ovisivu = 1  # koillisseinä yläpihalle
	return [paa, taka]


## Paloautojen ovet lounaisseinään (a → b, ulos) ja betoniluiska niiden eteen. v = retki_varuskunta.gd. Palauttaa ovet
## [seinän piste, alareuna y] ja luiskan törmäyspinnan kolmiot.
static func alapiha(v: Node3D, a: Vector2, b: Vector2, ulos: Vector2) -> Dictionary:
	var dir := (b - a).normalized()
	var lattia := -INF
	for u: float in OVET:
		lattia = maxf(lattia, v._maa_edessa(a + dir * u, dir, ulos, OVI.x / 2.0) + 0.05)
	var osat := B.Batch.new()
	var kanta := Basis(Vector3.UP, atan2(ulos.x, ulos.y))
	var ovet: Array = []
	for u: float in OVET:
		var q := a + dir * u
		ovet.append([q, lattia])
		_ovi(osat, Transform3D(kanta, Vector3(q.x, lattia, q.y)))
	var mi := MeshInstance3D.new()
	mi.name = "PaloasemanOvet"
	mi.mesh = osat.commit()
	mi.material_override = B.vcol_srgb_mat()
	v.add_child(mi)
	return {"ovet": ovet, "luiska": _luiska(v, a, dir, ulos, lattia)}


## Nelilehtinen taitto-ovi: +Z ulos, origo kynnyksen keskellä seinän pinnassa. Lehdissä ikkunarivi ja vaakaprässäys, alla kumilista.
static func _ovi(osat: RefCounted, xf: Transform3D) -> void:
	var lisaa := func(koko: Vector3, p: Vector3, vari: Color) -> void: osat.add(B.boxm(koko), xf * Transform3D(Basis(), p), vari)
	var karmi := Color(0.23, 0.24, 0.25)
	var puna := Color(0.56, 0.12, 0.09)
	lisaa.call(Vector3(OVI.x + 0.36, 0.2, 0.2), Vector3(0, OVI.y + 0.1, 0.06), karmi)
	for s: float in [-1.0, 1.0]:
		lisaa.call(Vector3(0.18, OVI.y, 0.2), Vector3(s * (OVI.x / 2.0 + 0.09), OVI.y / 2.0, 0.06), karmi)
	lisaa.call(Vector3(OVI.x, OVI.y, 0.04), Vector3(0, OVI.y / 2.0, 0.05), Color(0.1, 0.1, 0.1))  # raot lehtien välissä
	var l := OVI.x / 4.0
	for i in 4:
		var x := (i - 1.5) * l
		lisaa.call(Vector3(l - 0.025, 1.72, 0.06), Vector3(x, 0.95, 0.08), puna)
		lisaa.call(Vector3(l - 0.025, 1.05, 0.06), Vector3(x, OVI.y - 0.53, 0.08), puna)
		for s: float in [-1.0, 1.0]:  # ikkunan pystypuitteet
			lisaa.call(Vector3(0.12, 0.94, 0.06), Vector3(x + s * (l / 2.0 - 0.0725), 2.28, 0.08), puna)
		lisaa.call(Vector3(l - 0.26, 0.94, 0.02), Vector3(x, 2.28, 0.075), Color(0.13, 0.18, 0.23))
		lisaa.call(Vector3(l - 0.26, 0.035, 0.05), Vector3(x, 2.28, 0.08), puna)
		for k in 5:
			lisaa.call(Vector3(l - 0.16, 0.05, 0.02), Vector3(x, 0.35 + k * 0.3, 0.115), puna.darkened(0.22))
		for k in 2:
			lisaa.call(Vector3(l - 0.16, 0.05, 0.02), Vector3(x, OVI.y - 0.35 - k * 0.35, 0.115), puna.darkened(0.22))
	lisaa.call(Vector3(OVI.x, 0.09, 0.08), Vector3(0, 0.045, 0.08), Color(0.07, 0.07, 0.07))
	for s: float in [-1.0, 1.0]:  # vetimet keskimmäisissä lehdissä
		lisaa.call(Vector3(0.035, 0.34, 0.05), Vector3(s * 0.09, 1.25, 0.14), Color(0.62, 0.63, 0.64))
	lisaa.call(Vector3(0.42, 0.1, 0.24), Vector3(0, OVI.y + 0.36, 0.14), Color(0.8, 0.8, 0.76))  # valaisin oven yllä


## Betonilaatta ovien edessä: seinällä lattian tasossa, laskee pihaan 4,5 m:n matkalla. Maa on epätasainen, joten pinta on aina
## vähintään 4 cm maasta, ja reunat ulottuvat maan sisään.
static func _luiska(v: Node3D, a: Vector2, dir: Vector2, ulos: Vector2, lattia: float) -> PackedVector3Array:
	var u0: float = OVET[0] - OVI.x / 2.0 - 0.5
	var u1: float = OVET[-1] + OVI.x / 2.0 + 0.5
	var nu := ceili((u1 - u0) / 1.5)
	var nd := 4
	var r: Array = []
	for i in nu + 1:
		var rivi: Array[Vector3] = []
		for k in nd + 1:
			var d := LUISKA * k / nd
			var q := a + dir * lerpf(u0, u1, float(i) / nu) + ulos * d
			var loppu := a + dir * lerpf(u0, u1, float(i) / nu) + ulos * LUISKA
			rivi.append(Vector3(q.x, maxf(lerpf(lattia, v.h(loppu.x, loppu.y) + 0.04, float(k) / nd), v.h(q.x, q.y) + 0.04), q.y))
		r.append(rivi)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var pinta := PackedVector3Array()
	var nelio := func(p: Array, suunta: Vector3, tormaa: bool) -> void:
		if Plane(p[0], p[1], p[2]).normal.dot(suunta) < 0.0:
			p = [p[0], p[3], p[2], p[1]]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(p[k])
			if tormaa:
				pinta.append(p[k])
	var ala := Vector3(0, -0.35, 0)
	for i in nu:
		for k in nd:
			nelio.call([r[i][k], r[i + 1][k], r[i + 1][k + 1], r[i][k + 1]], Vector3.UP, true)
		nelio.call([r[i][nd], r[i + 1][nd], r[i + 1][nd] + ala, r[i][nd] + ala], Vector3(ulos.x, 0, ulos.y), false)
	for k in nd:
		for paa: Array in [[r[0], -1.0], [r[nu], 1.0]]:
			nelio.call([paa[0][k], paa[0][k + 1], paa[0][k + 1] + ala * 2.0, paa[0][k] + ala * 2.0], Vector3(dir.x, 0, dir.y) * paa[1], false)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "PaloasemanLuiska"
	mi.mesh = st.commit()
	mi.material_override = B.shader_mat("res://shaders/ground.gdshader", {"color_a": Color(0.42, 0.42, 0.41), "color_b": Color(0.54, 0.54, 0.52), "scale": 0.35,
		"fine_scale": 3.0, "bump": 0.15, "roughness_v": 0.95, "stripes": 0.0})
	v.add_child(mi)
	return pinta
