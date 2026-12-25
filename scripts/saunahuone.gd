extends RefCounted
## Saunan huoneen osat (docs/sisatilat.md): kuusipaneeli, laattalattia kaatoineen, lauteiden puut, sähkökiuas ja puukiuas kivineen,
## suojakaide, kiulu, mittarit, tiimalasi, valaisin, ikkuna ja ovi. Käyttäjät: naisen sauna (loyly_game.gd) ja Paapelin mökin sauna
## (mokki_interior.gd). Vain huonetta: hahmot, höyry, valot ja kamera ovat käyttäjän omia.
## Sopimus kuten sisustus.gd:ssä: juuri lattian tasolla tai seinäesineessä takapinnan keskellä (z = 0), paikallinen +Z on etupuoli.
## Esikuvat (vain muodot ja värit, Wikimedia Commons): "Sähkökiuas.png" (huoneistosauna: kivet kekona, matala puinen suojakaide,
## oksainen kuusipaneeli pystyyn, laattalattia), "Sauna stove.jpg" ja "Finnish kiuas.JPG" (kiukaan reunus ja kivet),
## "Finnish Sauna - panoramio.jpg" (selkänojan rimat ja ikkuna), "Sauna-saunasetti.jpg" (kiulu ja kauha).

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Kiuaskivi := preload("res://scripts/kiuaskivi.gd")

const SHADER := "res://shaders/sauna_pinta.gdshader"
const KUUSI := Color(0.8, 0.65, 0.45)
const KUUSI_SYY := Color(0.56, 0.36, 0.18)
const HAAPA := Color(0.86, 0.74, 0.55)  # lauteiden vaalea puu
const HAAPA_SYY := Color(0.66, 0.48, 0.28)
const RUNKO := Color(0.6, 0.42, 0.24)  # pilarit ja reunalaudat
const KIVET := [Color(0.36, 0.36, 0.36), Color(0.27, 0.28, 0.28), Color(0.44, 0.42, 0.39)]


# --- Pinnat ---------------------------------------------------------------------------------------------------------

## Ponttipaneeli. akseli = lautojen suunta (0 x, 1 y, 2 z), lisa = varjostimen muut uniformit (kuuma, katonraja, oksia, v1 ...).
static func paneeli(akseli := 1, lisa := {}) -> ShaderMaterial:
	var o := {"laji": 0, "v1": KUUSI, "v2": KUUSI_SYY, "akseli": akseli}
	o.merge(lisa, true)
	return B.shader_mat(SHADER, o)


## Pieni lattialaatta. marka = kaivon paikka ja märän alueen säde.
static func laatta(c := Color(0.6, 0.6, 0.57), sauma := Color(0.33, 0.32, 0.3), koko := 0.1, marka := Vector4.ZERO) -> ShaderMaterial:
	return B.shader_mat(SHADER, {"laji": 1, "v1": c, "v2": sauma, "koko": koko, "karheus": 0.38, "marka": marka})


## Yksittäisen laudan tai riman puu: jokaisella siemenellä omat lustot.
static func lautapuu(c: Color, akseli: int, siemen: float, syy := KUUSI_SYY, oksia := 0.25) -> ShaderMaterial:
	return B.shader_mat(SHADER, {"laji": 2, "v1": c, "v2": syy, "akseli": akseli, "siemen": siemen, "oksia": oksia, "karheus": 0.58})


## Höylätty lauta: syyt pisimmän sivun suuntaan.
static func lauta(p: Node3D, koko: Vector3, pos: Vector3, c := RUNKO, siemen := 1.0, rot := Vector3.ZERO, syy := KUUSI_SYY) -> MeshInstance3D:
	var a := 0 if koko.x >= koko.y and koko.x >= koko.z else (1 if koko.y >= koko.z else 2)
	return S.laatikko(p, koko, pos, lautapuu(c, a, siemen + absf(pos.x) * 3.1 + absf(pos.y) * 7.7 + absf(pos.z) * 5.3, syy), rot)


## Seinälevy nurkasta nurkkaan. aukot = [[u0, u1, y0, y1], ...] levyn pitkää akselia (x tai z) pitkin, eivät saa limittyä.
static func seina(p: Node3D, a: Vector3, b: Vector3, mat: ShaderMaterial, aukot := []) -> void:
	var lo := a.min(b)
	var hi := a.max(b)
	var pitka := 0 if hi.x - lo.x >= hi.z - lo.z else 2
	var js: Array = aukot.duplicate()
	js.sort_custom(func(m: Array, n: Array) -> bool: return m[0] < n[0])
	var osa := func(u0: float, u1: float, y0: float, y1: float) -> void:
		if u1 - u0 < 0.002 or y1 - y0 < 0.002:
			return
		var q0 := lo
		var q1 := hi
		q0[pitka] = u0
		q1[pitka] = u1
		q0.y = y0
		q1.y = y1
		S.pinta(p, q1 - q0, (q0 + q1) / 2.0, mat)
	var u: float = lo[pitka]
	for w: Array in js:
		osa.call(u, w[0], lo.y, hi.y)
		osa.call(w[0], w[1], lo.y, float(w[2]))
		osa.call(w[0], w[1], float(w[3]), hi.y)
		u = w[1]
	osa.call(u, float(hi[pitka]), lo.y, hi.y)


## Laattalattia, joka viettää joka reunasta kaivoon: reunat korkeudella y0, kaivon reuna korkeudella y1.
static func kaatolattia(p: Node3D, r: Rect2, kaivo: Vector2, y0: float, y1: float, mat: ShaderMaterial) -> MeshInstance3D:
	var k := 0.075
	var ulko := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	var sisa := [kaivo + Vector2(-k, -k), kaivo + Vector2(k, -k), kaivo + Vector2(k, k), kaivo + Vector2(-k, k)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var j := (i + 1) % 4
		var a := Vector3(ulko[i].x, y0, ulko[i].y)
		var b := Vector3(ulko[j].x, y0, ulko[j].y)
		var c := Vector3(sisa[j].x, y1, sisa[j].y)
		var d := Vector3(sisa[i].x, y1, sisa[i].y)
		st.set_normal((d - a).cross(b - a).normalized())
		for v: Vector3 in [a, b, c, a, c, d]:
			st.add_vertex(v)
	var mi := S.osa(p, st.commit(), Vector3.ZERO, mat)
	mi.name = "Lattia"
	return mi


## Lattiakaivo: rosterikehys ja ritilä (yläpinta y = 0), tumma kuilu alla.
static func lattiakaivo(p: Node3D, pos: Vector3) -> void:
	var te := K.rosteri()
	S.laatikko(p, Vector3(0.15, 0.004, 0.15), pos + Vector3(0, -0.012, 0), B.mat(Color(0.03, 0.03, 0.03)))
	for s: float in [-1.0, 1.0]:
		S.laatikko(p, Vector3(0.16, 0.012, 0.016), pos + Vector3(0, -0.005, s * 0.072), te)
		S.laatikko(p, Vector3(0.016, 0.012, 0.13), pos + Vector3(s * 0.072, -0.005, 0), te)
	for i in 6:
		S.laatikko(p, Vector3(0.128, 0.006, 0.011), pos + Vector3(0, -0.004, -0.0525 + i * 0.021), te)
	S.laatikko(p, Vector3(0.011, 0.006, 0.128), pos + Vector3(0, -0.005, 0), te)


# --- Kiuas ----------------------------------------------------------------------------------------------------------

## Lohkottu kiuaskivi: pallo, josta tasot leikkaavat lapekkaan murikan (lohkopinnat ja pyöristyneet särmät). Puoliakselit puoli.
static func murikka(siemen: int, puoli: Vector3) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen * 6151 + 29
	var pallo := SphereMesh.new()
	pallo.radius = 1.0
	pallo.height = 2.0
	pallo.radial_segments = 16
	pallo.rings = 10
	var tasot: Array[Vector4] = []
	for k in 9:
		var n := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		tasot.append(Vector4(n.x, n.y, n.z, rng.randf_range(0.6, 0.86)))
	var arr := pallo.get_mesh_arrays()
	var pts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in pts.size():
		var p := pts[i]
		for t in tasot:
			var n := Vector3(t.x, t.y, t.z)
			p -= n * maxf(p.dot(n) - t.w, 0.0)
		pts[i] = p * puoli * 1.18
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in arr[Mesh.ARRAY_INDEX]:
		st.add_vertex(pts[i])
	st.index()
	st.generate_normals()
	return st.commit()


## Kivikeko suorakaiteen muotoiseen koriin (puolikkaat ala, pohja y0): jokainen kivi pudotetaan arvotuista kohdista siihen, jossa se jää
## alimmaksi muiden päälle. Keon huippu enintään y_max keskellä ja 5 cm alempana reunoilla. Kolme sävyä = kolme verkkoa.
static func kivikeko(p: Node3D, keskus: Vector3, ala: Vector2, y0: float, y_max: float, siemen := 1, kivia := 60, koko := 0.042) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen * 977 + 5
	var pinot: Array[SurfaceTool] = []
	for k in 3:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		pinot.append(st)
	var kivet: Array[Vector4] = []  # keskipiste ja säde
	for i in kivia:
		var r := koko * rng.randf_range(0.78, 1.18)
		var paras := Vector4(0, 99.0, 0, r)
		for y in 26:
			var q := Vector2(rng.randf_range(-1, 1) * (ala.x - r), rng.randf_range(-1, 1) * (ala.y - r))
			var lepo := y0 + r * 0.7
			for e in kivet:
				var v := (e.w + r) * 0.86
				var d := Vector2(e.x, e.z).distance_to(q)
				if d < v:
					lepo = maxf(lepo, e.y + sqrt(v * v - d * d) * 0.78)
			if lepo < paras.y:
				paras = Vector4(q.x, lepo, q.y, r)
		var reuna := maxf(absf(paras.x) / ala.x, absf(paras.z) / ala.y)
		if paras.y + r * 0.8 > y_max - 0.05 * reuna * reuna:
			continue
		kivet.append(paras)
		var kanta := Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5)))
		pinot[i % 3].append_from(murikka(siemen * 100 + i, Vector3(r * 1.12, r * 0.8, r)), 0,
			Transform3D(kanta, Vector3(paras.x, paras.y, paras.z)))
	for k in 3:
		var mi := S.osa(p, pinot[k].commit(), keskus, Kiuaskivi.aine(KIVET[k], 11 + k * 7, {"tapla": 0.45, "noki": 0.12 * k}))
		mi.name = "Kiuaskivet"


static func _kehys(y: float, lev: float, syv: float, eks := 12.0) -> PackedVector3Array:
	return Muoto.soikio(Vector3(0, y, 0), Vector3(lev / 2.0, 0, 0), Vector3(0, 0, syv / 2.0), 36, eks)


## Sähkökiuas (huoneistosauna): maalattu vaippa ilmarakoineen, rosterireunus, hehkuvat vastukset kivien raoissa, säätökotelo
## (aika ja lämpö) alhaalla edessä, jalat. koko = leveys, reunuksen korkeus, syvyys; kivet nousevat korkeudelle kivi_y.
static func sahkokiuas(koko := Vector3(0.46, 0.8, 0.46), kivi_y := 0.88, c := Color(0.36, 0.36, 0.36)) -> Node3D:
	var n := Node3D.new()
	n.name = "Sahkokiuas"
	var w := koko.x
	var h := koko.y
	var d := koko.z
	var vaippa := StandardMaterial3D.new()  # vasaralakka
	vaippa.albedo_color = c
	vaippa.metallic = 0.25
	vaippa.roughness = 0.46
	var kotelo := K.emali(Color(0.14, 0.14, 0.145))
	var te := K.rosteri(Color(0.74, 0.74, 0.74))
	var musta := B.mat(Color(0.03, 0.03, 0.03))
	var m := Muoto.new()
	m.loft([_kehys(0.11, w - 0.05, d - 0.05), _kehys(0.235, w - 0.05, d - 0.05)], kotelo)
	m.loft([_kehys(0.25, w - 0.012, d - 0.012), _kehys(0.256, w, d), _kehys(h - 0.012, w, d)], vaippa, false)
	m.loft([_kehys(0.262, w - 0.03, d - 0.03), _kehys(0.25, w - 0.03, d - 0.03)], musta)
	# Reunus: taitettu rosterilista vaipan yläreunassa ja kivitilan sisäseinä.
	m.loft([_kehys(h - 0.03, w + 0.006, d + 0.006), _kehys(h - 0.004, w + 0.006, d + 0.006), _kehys(h, w, d), _kehys(h, w - 0.07, d - 0.07),
		_kehys(h - 0.012, w - 0.078, d - 0.078), _kehys(h - 0.14, w - 0.08, d - 0.08)], te, false, 30.0)
	m.loft([_kehys(h - 0.14, w - 0.08, d - 0.08), _kehys(h - 0.13, w - 0.08, d - 0.08)], musta)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			m.tanko(Vector3(sx * (w * 0.5 - 0.06), 0.0, sz * (d * 0.5 - 0.06)), Vector3(sx * (w * 0.5 - 0.06), 0.115, sz * (d * 0.5 - 0.06)), 0.013, musta)
	m.solmu(n, "Runko")
	# Ilmaraot vaipan joka sivulla ala- ja yläosassa ja kaksi prässättyä uraa.
	var raot := S.Era.new()
	for s in 4:
		var a := s * PI / 2.0
		var et := d / 2.0 if s % 2 == 0 else w / 2.0
		var lev := w if s % 2 == 0 else d
		var ulos := Vector3(sin(a), 0, cos(a))
		var sivu := Vector3(cos(a), 0, -sin(a))
		for i in 9:
			var x := (i - 4) * lev * 0.085
			for y: float in [0.31, h - 0.095]:
				raot.laatikko(Vector3(0.012, 0.055, 0.003), ulos * et + sivu * x + Vector3(0, y, 0), Color(0.03, 0.03, 0.03), Vector3(0, s * 90.0, 0))
		for y: float in [0.38, h - 0.165]:
			raot.laatikko(Vector3(lev * 0.86, 0.004, 0.0025), ulos * et + Vector3(0, y, 0), Color(0.16, 0.16, 0.16), Vector3(0, s * 90.0, 0))
	raot.valmis(n, "Ilmaraot")
	# Säätönupit asteikkoineen, merkkivalo ja nimikilpi (ilman tekstiä).
	var zk := d / 2.0 - 0.025
	var e := S.Era.new()
	for i in 2:
		var x := -0.1 + 0.115 * i
		e.lierio(0.034, 0.034, 0.003, Vector3(x, 0.172, zk + 0.001), Color(0.86, 0.86, 0.84), Vector3(90, 0, 0), 24)
		e.lierio(0.021, 0.024, 0.024, Vector3(x, 0.172, zk + 0.012), Color(0.07, 0.07, 0.07), Vector3(90, 0, 0), 16)
		e.laatikko(Vector3(0.004, 0.018, 0.002), Vector3(x, 0.18, zk + 0.025), Color(0.92, 0.92, 0.9))
		for k in 9:
			var a := deg_to_rad(-120.0 + k * 30.0)
			e.laatikko(Vector3(0.002, 0.006, 0.001), Vector3(x + sin(a) * 0.029, 0.172 + cos(a) * 0.029, zk + 0.003), Color(0.12, 0.12, 0.12), Vector3(0, 0, -rad_to_deg(a)))
	e.laatikko(Vector3(0.075, 0.022, 0.002), Vector3(0.0, 0.52, d / 2.0 + 0.001), Color(0.78, 0.78, 0.76))
	e.laatikko(Vector3(0.055, 0.004, 0.001), Vector3(0.0, 0.52, d / 2.0 + 0.0025), Color(0.6, 0.1, 0.08))
	e.valmis(n, "Saadot")
	S.osa(n, B.cyl(0.006, 0.006, 0.008, 10), Vector3(0.115, 0.172, zk + 0.003), K.hehku(Color(1.0, 0.16, 0.06), 1.6), Vector3(90, 0, 0))
	# Vastukset: hiusneulan muotoiset lenkit, joiden taitteet näkyvät kivien raoista.
	var v := Muoto.new()
	var hehku := K.hehku(Color(1.0, 0.2, 0.04), 1.3)
	for x: float in [-0.1, 0.0, 0.1]:
		v.putki([Vector3(x, h - 0.1, -d * 0.33), Vector3(x + 0.01, h + 0.005, -d * 0.24), Vector3(x + 0.015, h + 0.03, 0.0), Vector3(x + 0.01, h + 0.005, d * 0.24),
			Vector3(x, h - 0.1, d * 0.33)], 0.0052, hehku, 7, 4)
	v.solmu(n, "Vastukset").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kivikeko(n, Vector3.ZERO, Vector2(w / 2.0 - 0.042, d / 2.0 - 0.042), h - 0.12, kivi_y, 3)
	return n


## Puukiuas savupiippuineen (mökin sauna): musta vasaralakkavaippa pyöristetyin kulmin jaloillaan, edessä (+Z) valurautainen
## tulipesän luukku kierrejousikahvoineen ja hehkuvine rakoineen, tuhkalaatikko ja ilmaraot; päällä kivitila pystytankoineen ja kivet
## kekona; savupiippu kivien läpi ylös, pellin vipu ja liitoskaulus. koko = leveys, korkeus kivitilan yläreunaan, syvyys; piippu = piipun
## keskikohta (x, z) ja pään korkeus (y); kivi_y = keon huippu. Juuri lattiassa.
static func puukiuas(koko := Vector3(0.6, 0.72, 0.55), piippu := Vector3(-0.2, 2.2, -0.15), kivi_y := 0.86) -> Node3D:
	var n := Node3D.new()
	n.name = "Puukiuas"
	var w := koko.x
	var h := koko.y
	var d := koko.z
	var vaippa := StandardMaterial3D.new()  # vasaralakka
	vaippa.albedo_color = Color(0.09, 0.09, 0.095)
	vaippa.metallic = 0.35
	vaippa.roughness = 0.5
	var rauta := StandardMaterial3D.new()  # valurauta
	rauta.albedo_color = Color(0.06, 0.06, 0.065)
	rauta.metallic = 0.45
	rauta.roughness = 0.75
	var kromi := K.kromi()
	var jalka := 0.09
	var vy := h - 0.14  # vaipan yläreuna: kivitila sen yllä
	var m := Muoto.new()
	m.loft([_kehys(jalka, w - 0.02, d - 0.02), _kehys(jalka + 0.01, w, d), _kehys(vy - 0.01, w, d), _kehys(vy, w - 0.02, d - 0.02)], vaippa, true, 30.0)
	# Kivitila: reunus vaipan päällä, yläkehä ja pystytangot 5 cm välein.
	m.loft([_kehys(vy - 0.004, w + 0.014, d + 0.014), _kehys(vy + 0.022, w + 0.014, d + 0.014), _kehys(vy + 0.022, w - 0.03, d - 0.03),
		_kehys(vy - 0.004, w - 0.03, d - 0.03)], rauta, false, 30.0)
	m.loft([_kehys(h - 0.016, w + 0.006, d + 0.006), _kehys(h, w + 0.006, d + 0.006), _kehys(h, w - 0.014, d - 0.014),
		_kehys(h - 0.016, w - 0.014, d - 0.014)], rauta, false, 30.0)
	var kehp := _kehys(0.0, w - 0.004, d - 0.004, 12.0)
	var pit := 0.0
	for i in kehp.size():
		pit += kehp[i].distance_to(kehp[(i + 1) % kehp.size()])
	var tankoja := int(pit / 0.05)
	var kertynyt := 0.0
	var seuraava := 0.0
	for i in kehp.size():
		var a := kehp[i]
		var b := kehp[(i + 1) % kehp.size()]
		var l := a.distance_to(b)
		while seuraava <= kertynyt + l and tankoja > 0:
			var q := a.lerp(b, (seuraava - kertynyt) / l)
			m.tanko(Vector3(q.x, vy + 0.02, q.z), Vector3(q.x, h - 0.014, q.z), 0.006, rauta, -1.0, 6)
			seuraava += pit / tankoja
		kertynyt += l
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var j := Vector3(sx * (w / 2.0 - 0.06), 0, sz * (d / 2.0 - 0.06))
			m.tanko(j, j + Vector3(0, jalka + 0.005, 0), 0.016, rauta, 0.013)
			m.tanko(j, j + Vector3(0, 0.008, 0), 0.026, rauta)
	# Savupiippu: kaulus kivien yllä, pellin vipu puunupilla ja pään reunus.
	var pp := Vector3(piippu.x, 0, piippu.z)
	m.tanko(pp + Vector3(0, vy, 0), pp + Vector3(0, piippu.y, 0), 0.06, vaippa, -1.0, 20)
	m.tanko(pp + Vector3(0, kivi_y - 0.02, 0), pp + Vector3(0, kivi_y + 0.03, 0), 0.068, rauta, -1.0, 20)
	m.tanko(pp + Vector3(0, 1.3, 0), pp + Vector3(0, 1.33, 0), 0.066, rauta, -1.0, 20)
	m.tanko(pp + Vector3(0, piippu.y - 0.03, 0), pp + Vector3(0, piippu.y, 0), 0.065, rauta, -1.0, 20)
	m.tanko(pp + Vector3(0, 1.18, 0.0), pp + Vector3(0, 1.18, 0.15), 0.006, rauta, -1.0, 6)
	m.sorvi(pp + Vector3(0, 1.18, 0.14), Vector3(0, 0, 1), [Vector2(0, 0), Vector2(0.012, 0), Vector2(0.015, 0.03), Vector2(0.01, 0.045),
		Vector2(0, 0.046)], K.puu(Color(0.35, 0.2, 0.1), 2), 12)
	# Etupuoli: luukku kehyksineen, tuhkalaatikko ja ilmaraot.
	var ez := d / 2.0
	var ly := jalka + (vy - jalka) * 0.52  # luukun keskikohta
	m.loft([Muoto.soikio(Vector3(0, ly, ez - 0.004), Vector3(0.17, 0, 0), Vector3(0, 0.13, 0), 24, 8.0),
		Muoto.soikio(Vector3(0, ly, ez + 0.012), Vector3(0.17, 0, 0), Vector3(0, 0.13, 0), 24, 8.0),
		Muoto.soikio(Vector3(0, ly, ez + 0.012), Vector3(0.145, 0, 0), Vector3(0, 0.105, 0), 24, 8.0),
		Muoto.soikio(Vector3(0, ly, ez + 0.006), Vector3(0.145, 0, 0), Vector3(0, 0.105, 0), 24, 8.0)], rauta, false)
	m.loft([Muoto.soikio(Vector3(0, ly, ez + 0.008), Vector3(0.14, 0, 0), Vector3(0, 0.1, 0), 24, 8.0),
		Muoto.soikio(Vector3(0, ly, ez + 0.024), Vector3(0.138, 0, 0), Vector3(0, 0.098, 0), 24, 8.0),
		Muoto.soikio(Vector3(0, ly, ez + 0.026), Vector3(0.125, 0, 0), Vector3(0, 0.085, 0), 24, 8.0)], rauta, true, 40.0)
	for s: float in [-1.0, 1.0]:  # luukun valetut rivat ja saranatapit
		m.tanko(Vector3(-0.09, ly + s * 0.045, ez + 0.026), Vector3(0.09, ly + s * 0.045, ez + 0.026), 0.005, rauta, -1.0, 6)
		m.tanko(Vector3(-0.148, ly + s * 0.07, ez + 0.012), Vector3(-0.148, ly + s * 0.07 + 0.03 * s, ez + 0.012), 0.008, rauta, -1.0, 8)
	m.tanko(Vector3(0.1, ly, ez + 0.026), Vector3(0.1, ly, ez + 0.06), 0.006, rauta, -1.0, 6)
	m.tanko(Vector3(0.1, ly, ez + 0.06), Vector3(0.17, ly, ez + 0.06), 0.006, rauta, -1.0, 6)
	var kierre := []
	for i in 61:
		var t := i / 60.0
		kierre.append(Vector3(0.11 + 0.06 * t, ly + 0.013 * cos(t * TAU * 9.0), ez + 0.06 + 0.013 * sin(t * TAU * 9.0)))
	m.putki(kierre, 0.0032, kromi, 6, 1)
	var ty := jalka + 0.055  # tuhkalaatikko
	m.loft([Muoto.soikio(Vector3(0, ty, ez + 0.002), Vector3(0.15, 0, 0), Vector3(0, 0.032, 0), 20, 10.0),
		Muoto.soikio(Vector3(0, ty, ez + 0.012), Vector3(0.15, 0, 0), Vector3(0, 0.032, 0), 20, 10.0),
		Muoto.soikio(Vector3(0, ty, ez + 0.014), Vector3(0.14, 0, 0), Vector3(0, 0.024, 0), 20, 10.0)], rauta, true)
	m.tanko(Vector3(-0.04, ty, ez + 0.014), Vector3(-0.04, ty, ez + 0.035), 0.005, kromi, -1.0, 6)
	m.tanko(Vector3(0.04, ty, ez + 0.014), Vector3(0.04, ty, ez + 0.035), 0.005, kromi, -1.0, 6)
	m.tanko(Vector3(-0.045, ty, ez + 0.035), Vector3(0.045, ty, ez + 0.035), 0.006, kromi, -1.0, 6)
	m.solmu(n, "Runko")
	var e := S.Era.new()
	for i in 6:  # ilmaraot luukun yllä
		e.laatikko(Vector3(0.03, 0.01, 0.003), Vector3(-0.1 + i * 0.04, vy - 0.045, ez + 0.0005), Color(0.015, 0.015, 0.015))
	e.valmis(n, "Ilmaraot")
	# Tulen kajo luukun raoista ja ilmansäätimen raosta (hehku ei heitä varjoa).
	var kajo := Muoto.new()
	kajo.loft([Muoto.soikio(Vector3(0, ly, ez + 0.0065), Vector3(0.143, 0, 0), Vector3(0, 0.103, 0), 24, 8.0),
		Muoto.soikio(Vector3(0, ly, ez + 0.0065), Vector3(0.139, 0, 0), Vector3(0, 0.099, 0), 24, 8.0)], K.hehku(Color(1.0, 0.36, 0.08), 1.2), false)
	kajo.solmu(n, "Kajo").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kivikeko(n, Vector3.ZERO, Vector2(w / 2.0 - 0.03, d / 2.0 - 0.03), vy + 0.004, kivi_y, 7, 70, 0.045)
	return n


## Matala suojakaide kiukaan ympärille: tolpat pisteissä, kaksi vaakajuoksua ja pystyrimat. pisteet = Vector2(x, z) järjestyksessä;
## ensimmäinen ja viimeinen ovat seinässä (ei tolppaa).
static func kaide(p: Node3D, pisteet: Array, h := 0.56, c := KUUSI) -> void:
	for i in pisteet.size() - 1:
		var a: Vector2 = pisteet[i]
		var b: Vector2 = pisteet[i + 1]
		var l := a.distance_to(b)
		var n := Node3D.new()
		n.name = "Kaide"
		n.position = Vector3((a.x + b.x) / 2.0, 0, (a.y + b.y) / 2.0)
		n.rotation.y = -(b - a).angle()
		p.add_child(n)
		for y: float in [h - 0.04, 0.2]:
			lauta(n, Vector3(l, 0.055, 0.021), Vector3(0, y, 0), c, i * 3.0 + y)
		var kpl := maxi(int(l / 0.105), 1)
		for k in kpl:
			var x := -l / 2.0 + l * (k + 0.5) / kpl
			lauta(n, Vector3(0.042, h - 0.14, 0.016), Vector3(x, 0.08 + (h - 0.14) / 2.0 + 0.045, 0.019), c, i * 11.0 + k)
	for i in range(1, pisteet.size() - 1):
		var q: Vector2 = pisteet[i]
		lauta(p, Vector3(0.045, h, 0.045), Vector3(q.x, h / 2.0, q.y), c.darkened(0.08), i * 5.0)


# --- Astiat ja seinätavarat -----------------------------------------------------------------------------------------

## Kimpikiulu: kimmet, kaksi kuparivannetta, yksi pitkä kimpi kahvana (+X) ja vesi. r1 = suun ja r0 = pohjan säde.
static func kiulu(r1 := 0.13, r0 := 0.11, h := 0.2, c := Color(0.68, 0.48, 0.28)) -> Node3D:
	var n := Node3D.new()
	n.name = "Kiulu"
	var m := Muoto.new()
	var puu := K.puu(c, 1, 0.55)
	var kupari := StandardMaterial3D.new()
	kupari.albedo_color = Color(0.78, 0.45, 0.26)
	kupari.metallic = 0.8
	kupari.roughness = 0.32
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0.012), Vector2(r0 - 0.004, 0.012), Vector2(r0, 0), Vector2(r1 - 0.003, h - 0.003), Vector2(r1 - 0.006, h),
		Vector2(r1 - 0.014, h), Vector2(r0 - 0.012, 0.03), Vector2(0, 0.03)], puu, 18, 12.0)
	for y: float in [0.18, 0.74]:
		var r := lerpf(r0, r1, y)
		m.sorvi(Vector3(0, h * y, 0), Vector3.UP, [Vector2(r + 0.0, 0), Vector2(r + 0.0025, 0.001), Vector2(r + 0.0036, 0.019), Vector2(r + 0.001, 0.02)], kupari, 24, 50.0)
	m.solmu(n, "Kimmet")
	S.osa(n, B.boxm(Vector3(0.012, 0.15, 0.05)), Vector3(r1 - 0.002, h + 0.035, 0), puu, Vector3(0, 0, -5))
	S.osa(n, B.cyl(0.0135, 0.0135, 0.0125, 14), Vector3(r1 + 0.001, h + 0.078, 0), B.mat(Color(0.16, 0.1, 0.05)), Vector3(0, 0, 85))
	S.osa(n, B.cyl(r1 - 0.016, r1 - 0.016, 0.004, 20), Vector3(0, h - 0.012, 0), K.lasi(Color(0.32, 0.44, 0.48), 0.75))
	return n


## Lämpö- ja kosteusmittari samalla puulevyllä: valkoiset taulut, asteikot, punaiset viisarit ja messinkikehys.
static func mittaripari(lampo := 82.0, kosteus := 28.0) -> Node3D:
	var n := Node3D.new()
	n.name = "Mittarit"
	lauta(n, Vector3(0.15, 0.3, 0.018), Vector3(0, 0, 0.009), Color(0.7, 0.5, 0.3), 4.0)
	var messinki := StandardMaterial3D.new()
	messinki.albedo_color = Color(0.8, 0.6, 0.3)
	messinki.metallic = 0.8
	messinki.roughness = 0.3
	var e := S.Era.new()
	var m := Muoto.new()
	for i in 2:
		var y := 0.068 - 0.136 * i
		m.sorvi(Vector3(0, y, 0.018), Vector3(0, 0, 1), [Vector2(0.06, 0), Vector2(0.06, 0.009), Vector2(0.057, 0.012), Vector2(0.052, 0.01), Vector2(0.052, 0.004)], messinki, 28, 30.0)
		e.lierio(0.053, 0.053, 0.004, Vector3(0, y, 0.021), Color(0.95, 0.94, 0.88), Vector3(90, 0, 0), 28)
		for k in 13:
			var a := deg_to_rad(-135.0 + k * 22.5)
			var iso := k % 3 == 0
			var vari := Color(0.1, 0.1, 0.1)
			if (i == 0 and k >= 9) or (i == 1 and k >= 8):
				vari = Color(0.78, 0.1, 0.06)
			e.laatikko(Vector3(0.0032 if iso else 0.002, 0.012 if iso else 0.007, 0.001), Vector3(sin(a) * 0.043, y + cos(a) * 0.043, 0.0235), vari, Vector3(0, 0, -rad_to_deg(a)))
		var va := deg_to_rad(-135.0 + 270.0 * (lampo / 120.0 if i == 0 else kosteus / 100.0))
		e.laatikko(Vector3(0.0036, 0.05, 0.0014), Vector3(sin(va) * 0.016, y + cos(va) * 0.016, 0.0255), Color(0.75, 0.08, 0.05), Vector3(0, 0, -rad_to_deg(va)))
		e.lierio(0.005, 0.005, 0.004, Vector3(0, y, 0.0265), Color(0.1, 0.1, 0.1), Vector3(90, 0, 0))
	m.solmu(n, "Kehykset")
	e.valmis(n, "Taulut")
	return n


## Saunan tiimalasi (15 min) seinälevyllä: kääntyvä puukehys, kaksi lasikupua ja hiekka.
static func tiimalasi() -> Node3D:
	var n := Node3D.new()
	n.name = "Tiimalasi"
	var c := Color(0.66, 0.46, 0.27)
	lauta(n, Vector3(0.075, 0.3, 0.016), Vector3(0, 0, 0.008), c, 2.0)
	for s: float in [-1.0, 1.0]:
		lauta(n, Vector3(0.09, 0.016, 0.075), Vector3(0, s * 0.105, 0.056), c.lightened(0.08), 3.0 + s)
		S.osa(n, B.cyl(0.0045, 0.0045, 0.2, 8), Vector3(s * 0.037, 0, 0.056), K.puu(c, 1))
	S.osa(n, B.cyl(0.012, 0.012, 0.02, 10), Vector3(0, 0, 0.024), K.kromi(), Vector3(90, 0, 0))
	var m := Muoto.new()
	var hiekka := B.mat(Color(0.72, 0.28, 0.16))
	m.sorvi(Vector3(0, -0.095, 0.056), Vector3.UP, [Vector2(0, 0.001), Vector2(0.024, 0.002), Vector2(0.026, 0.03), Vector2(0.018, 0.046), Vector2(0, 0.056)], hiekka, 14, 60.0)
	m.sorvi(Vector3(0, 0.006, 0.056), Vector3.UP, [Vector2(0, 0), Vector2(0.004, 0.004), Vector2(0.02, 0.034), Vector2(0, 0.031)], hiekka, 14, 30.0)
	m.solmu(n, "Hiekka")
	var g := Muoto.new()
	g.sorvi(Vector3(0, -0.097, 0.056), Vector3.UP, [Vector2(0.02, 0), Vector2(0.029, 0.008), Vector2(0.029, 0.05), Vector2(0.018, 0.08), Vector2(0.0045, 0.097), Vector2(0.018, 0.114),
		Vector2(0.029, 0.144), Vector2(0.029, 0.186), Vector2(0.02, 0.194)], K.lasi(Color(0.8, 0.9, 0.92), 0.28), 16, 60.0)
	g.solmu(n, "Lasi").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Saunavalaisin: posliinikanta ja paksu opaalilasi. Juuri katossa tai seinässä, valaisin osoittaa -Y (katto) tai +Z (seinä = true).
## Vain hehkuva pinta: valo on käyttäjän oma.
static func valaisin(seina_ := false, energia := 1.6) -> Node3D:
	var n := Node3D.new()
	n.name = "Valaisin"
	var m := Muoto.new()
	var ulos := Vector3(0, 0, 1) if seina_ else Vector3.DOWN
	m.sorvi(Vector3.ZERO, ulos, [Vector2(0, 0), Vector2(0.066, 0), Vector2(0.066, 0.02), Vector2(0.058, 0.034), Vector2(0.05, 0.036)], K.emali(Color(0.93, 0.92, 0.88)), 24, 30.0)
	m.sorvi(Vector3.ZERO, ulos, [Vector2(0.046, 0.03), Vector2(0.05, 0.04), Vector2(0.062, 0.06), Vector2(0.064, 0.09), Vector2(0.056, 0.118), Vector2(0.034, 0.136), Vector2(0, 0.142)],
		K.hehku(Color(1.0, 0.86, 0.62), energia), 24, 60.0)
	m.solmu(n, "Kupu").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Pyöreä poistoilmaventtiili seinään: lautanen ja reunus.
static func venttiili(r := 0.055) -> Node3D:
	var n := Node3D.new()
	n.name = "Venttiili"
	var m := Muoto.new()
	var c := K.emali(Color(0.9, 0.88, 0.82))
	m.sorvi(Vector3.ZERO, Vector3(0, 0, 1), [Vector2(r + 0.02, 0), Vector2(r + 0.018, 0.008), Vector2(r, 0.012), Vector2(r - 0.004, 0.002)], c, 24, 40.0)
	m.sorvi(Vector3.ZERO, Vector3(0, 0, 1), [Vector2(r - 0.002, 0.001), Vector2(0, 0.0012)], B.mat(Color(0.04, 0.04, 0.04)), 24)
	m.sorvi(Vector3(0, 0, 0.012), Vector3(0, 0, 1), [Vector2(0, 0), Vector2(r - 0.012, 0), Vector2(r - 0.013, 0.006), Vector2(r * 0.4, 0.012), Vector2(0, 0.012)], c, 24, 40.0)
	m.solmu(n, "Lautanen")
	return n


## Pitkävartinen selkäharja naulassa (varsi alas, harjakset huoneeseen).
static func selkaharja() -> Node3D:
	var n := Node3D.new()
	n.name = "Selkaharja"
	var c := Color(0.74, 0.55, 0.33)
	S.osa(n, B.cyl(0.004, 0.004, 0.05, 8), Vector3(0, 0.0, 0.025), K.kromi(), Vector3(90, 0, 0))
	lauta(n, Vector3(0.026, 0.34, 0.014), Vector3(0, -0.15, 0.024), c, 6.0)
	var m := Muoto.new()
	var piiri := PackedVector2Array()  # (z, y) -> käännetään leveydeksi
	for k in 18:
		var a := TAU * k / 18.0
		piiri.append(Vector2(cos(a) * 0.034, sin(a) * 0.065))
	m.tf = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, -0.37, 0.026))
	m.levy(piiri, 0.01, 0.004, K.puu(c, 1))
	m.solmu(n, "Lapa")
	var h := S.Era.new()
	for i in 5:
		for j in 9:
			var q := Vector2((i - 2) * 0.012, (j - 4) * 0.0125)
			if pow(q.x / 0.03, 2.0) + pow(q.y / 0.058, 2.0) < 1.0:
				h.lierio(0.0035, 0.005, 0.022, Vector3(q.x, -0.37 + q.y, 0.047), Color(0.85, 0.75, 0.55), Vector3(90, 0, 0), 5)
	h.valmis(n, "Harjakset")
	return n


## Saunan pieni ikkuna: juuri aukon alareunan keskellä seinän sisäpinnassa. Mäntykarmi, huurteinen lasi ja ulkona taivas ja metsä
## (sisustus.gd _maisema; meta "taivas" kuten S.ikkuna, joten S.paivita_taivas toimii).
static func ikkuna(w: float, h: float, c := Color(0.62, 0.43, 0.24), huurre := 0.16) -> Node3D:
	var n := Node3D.new()
	n.name = "Ikkuna"
	var t := S.T
	for s: float in [-1.0, 1.0]:
		lauta(n, Vector3(0.022, h, t), Vector3(s * (w / 2.0 - 0.011), h / 2.0, -t / 2.0), c, 3.0 + s)
		lauta(n, Vector3(0.055, h + 0.1, 0.018), Vector3(s * (w / 2.0 + 0.021), h / 2.0, 0.009), c, 7.0 + s)
	lauta(n, Vector3(w, 0.022, t), Vector3(0, h - 0.011, -t / 2.0), c, 1.0)
	lauta(n, Vector3(w, 0.022, t), Vector3(0, 0.011, -t / 2.0), c, 2.0)
	for y: float in [-0.022, h + 0.022]:
		lauta(n, Vector3(w + 0.1, 0.055, 0.02), Vector3(0, y, 0.01), c, 9.0 + y)
	for s: float in [-1.0, 1.0]:  # puite
		lauta(n, Vector3(0.03, h - 0.044, 0.03), Vector3(s * (w / 2.0 - 0.037), h / 2.0, -t * 0.6), c.lightened(0.1), 11.0 + s)
	for y: float in [0.037, h - 0.037]:
		lauta(n, Vector3(w - 0.044, 0.03, 0.03), Vector3(0, y, -t * 0.6), c.lightened(0.1), 13.0 + y)
	var lasi := S.laatikko(n, Vector3(w - 0.09, h - 0.09, 0.005), Vector3(0, h / 2.0, -t * 0.62), K.lasi(Color(0.86, 0.92, 0.96), huurre))
	lasi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.set_meta("taivas", S._maisema(n, Vector2(w, h)))
	return n


## Kerrostalosaunan ovi seinän pinnassa: mäntykarmi, savulasi puukehyksessä, puuvedin ja saranat. Juuri lattiassa oven keskellä.
static func lasiovi(w := 0.72, h := 1.94, c := Color(0.72, 0.53, 0.33)) -> Node3D:
	var n := Node3D.new()
	n.name = "Saunanovi"
	for s: float in [-1.0, 1.0]:
		lauta(n, Vector3(0.06, h + 0.06, 0.045), Vector3(s * (w / 2.0 + 0.03), h / 2.0 + 0.03, 0.0225), c.darkened(0.08), 2.0 + s)
		lauta(n, Vector3(0.075, h - 0.03, 0.03), Vector3(s * (w / 2.0 - 0.045), h / 2.0 + 0.005, 0.02), c, 5.0 + s)
	lauta(n, Vector3(w + 0.12, 0.06, 0.047), Vector3(0, h + 0.03, 0.0235), c.darkened(0.08), 4.0)
	lauta(n, Vector3(w, 0.022, 0.05), Vector3(0, 0.011, 0.025), c.darkened(0.2), 4.5)
	for y: float in [0.1, h - 0.055]:
		lauta(n, Vector3(w - 0.165, 0.09, 0.03), Vector3(0, y, 0.02), c, 8.0 + y)
	S.laatikko(n, Vector3(w - 0.15, h - 0.2, 0.006), Vector3(0, h / 2.0 + 0.02, 0.006), B.mat(Color(0.05, 0.035, 0.025)))
	S.laatikko(n, Vector3(w - 0.15, h - 0.2, 0.006), Vector3(0, h / 2.0 + 0.02, 0.016), K.lasi(Color(0.34, 0.2, 0.1), 0.6))
	# Vedin: kaksi puutappia ja pyöreä tanko; kuulasalpa ja saranat.
	for s: float in [-1.0, 1.0]:
		S.osa(n, B.cyl(0.011, 0.011, 0.05, 10), Vector3(-w / 2.0 + 0.045, 1.05 + s * 0.1, 0.055), K.puu(c.darkened(0.25), 1), Vector3(90, 0, 0))
		S.osa(n, B.cyl(0.009, 0.009, 0.09, 10), Vector3(w / 2.0 + 0.002, h * (0.5 + s * 0.38), 0.048), K.kromi())
	S.osa(n, B.cyl(0.014, 0.014, 0.28, 12), Vector3(-w / 2.0 + 0.045, 1.05, 0.085), K.puu(c.darkened(0.2), 1))
	return n
