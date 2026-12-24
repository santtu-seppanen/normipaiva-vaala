extends RefCounted
## Karolineburgin kartanon salin osat 1830-luvulta (karolineburg_game.gd): seinät, ikkunat, muotokuvat, lampetit, pöydät liinoineen,
## tuolit, senkki ja kaappikello. Arvio aikakauden suomalaisesta kartanosta; salista ei ole kuvaa. Juuri lattialla, +Z = etupuoli
## (tuolin etupuoli on -Z kuten istujalla).

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Muoto := preload("res://scripts/muoto.gd")
const MUOTOKUVA := preload("res://shaders/muotokuva.gdshader")
const MATTO := preload("res://shaders/matto.gdshader")

const MAHONKI := Color(0.3, 0.13, 0.07)
const VALKO := Color(0.9, 0.88, 0.82)
const LIINA := Color(0.93, 0.91, 0.86)


static func messinki() -> Material:
	return K.rosteri(Color(0.78, 0.6, 0.27))


static func kulta() -> StandardMaterial3D:
	return K.emali(Color(0.72, 0.52, 0.2))


## Muotokuva kullatuissa kehyksissä (takapinta z = 0, juuri kuvan keskellä). siemen > 5: rouva, muuten herra.
static func muotokuva(koko: Vector2, siemen: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Muotokuva"
	var k := kulta()
	var kv := K.emali(Color(0.86, 0.68, 0.32))
	for a: Array in [[0.0, 0.11, 0.04, k], [0.012, 0.05, 0.062, kv], [0.085, 0.03, 0.07, kv]]:  # ulkoneva kehys kolmena listana sisältä ulos
		var u: float = a[0]
		var lev: float = a[1]
		for s: float in [-1.0, 1.0]:
			S.laatikko(n, Vector3(koko.x + 2.0 * (u + lev), lev, a[2]), Vector3(0, s * (koko.y / 2.0 + u + lev / 2.0), a[2] / 2.0), a[3])
			S.laatikko(n, Vector3(lev, koko.y + 2.0 * u, a[2]), Vector3(s * (koko.x / 2.0 + u + lev / 2.0), 0, a[2] / 2.0), a[3])
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:  # kulmaruusukkeet
			var c := Vector3(sx * (koko.x / 2.0 + 0.055), sy * (koko.y / 2.0 + 0.055), 0.06)
			S.osa(n, B.sphere(0.045, 12), c, kv).scale = Vector3(1, 1, 0.5)
			for i in 6:
				S.osa(n, B.sphere(0.02, 8), c + Vector3(cos(i * PI / 3.0), sin(i * PI / 3.0), 0) * 0.045, k)
	var q := QuadMesh.new()
	q.size = koko
	var m := MeshInstance3D.new()
	m.mesh = q
	m.position.z = 0.03
	var sm := ShaderMaterial.new()
	sm.shader = MUOTOKUVA
	sm.set_shader_parameter("seed", siemen)
	m.material_override = sm
	n.add_child(m)
	# Ripustusnyörit kattolistan alta
	for s: float in [-1.0, 1.0]:
		K.putki(n, Vector3(s * koko.x * 0.3, koko.y / 2.0 + 0.11, 0.02), Vector3(0, koko.y / 2.0 + 0.42, 0.02), 0.004, B.mat(Color(0.35, 0.08, 0.08)), 5)
	S.osa(n, B.sphere(0.018, 8), Vector3(0, koko.y / 2.0 + 0.42, 0.02), kv)
	return n


## Lampetti: soikea messinkikilpi, kaartuva varsi ja tippakuppi. Kynttilän paikka: get_meta("kynttila").
static func lampetti() -> Node3D:
	var n := Node3D.new()
	n.name = "Lampetti"
	var m := messinki()
	S.osa(n, B.sphere(0.075, 18), Vector3(0, 0.02, 0.008), m).scale = Vector3(0.8, 1.7, 0.16)
	S.osa(n, B.sphere(0.05, 16), Vector3(0, 0.03, 0.016), K.kromi()).scale = Vector3(0.75, 1.6, 0.14)
	S.osa(n, B.sphere(0.016, 10), Vector3(0, 0.165, 0.01), m)
	K.putkiketju(n, [Vector3(0, -0.05, 0.015), Vector3(0, -0.09, 0.05), Vector3(0, -0.09, 0.09), Vector3(0, -0.055, 0.12)], 0.007, m, 8)
	var mu := Muoto.new()
	mu.sorvi(Vector3(0, -0.06, 0.12), Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.01, 0.002), Vector2(0.034, 0.008), Vector2(0.036, 0.012), Vector2(0.014, 0.012),
		Vector2(0.013, 0.035), Vector2(0.018, 0.04), Vector2(0.0, 0.04)], m, 16)
	mu.solmu(n, "Tippakuppi")
	n.set_meta("kynttila", Vector3(0, -0.022, 0.12))
	return n


## Kolmihaarainen kynttelikkö (juuri pöydän pinnassa). get_meta("kynttilat") = kynttilöiden alapäät.
static func kynttelikko() -> Node3D:
	var n := Node3D.new()
	n.name = "Kynttelikko"
	var m := messinki()
	var mu := Muoto.new()
	mu.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.075, 0.0), Vector2(0.077, 0.008), Vector2(0.06, 0.016), Vector2(0.05, 0.028), Vector2(0.022, 0.04),
		Vector2(0.012, 0.06), Vector2(0.02, 0.075), Vector2(0.012, 0.09), Vector2(0.01, 0.15), Vector2(0.014, 0.2), Vector2(0.024, 0.215), Vector2(0.014, 0.23), Vector2(0.012, 0.25)], m, 20)
	var kohdat := []
	for k in 3:
		var ox := (k - 1) * 0.12
		var ala := Vector3(ox, 0.255 + (0.03 if k == 1 else 0.0), 0)
		if k != 1:
			K.putkiketju(n, [Vector3(0, 0.215, 0), Vector3(ox * 0.45, 0.195, 0), Vector3(ox * 0.85, 0.205, 0), Vector3(ox, 0.24, 0)], 0.006, m, 8)
		mu.sorvi(ala - Vector3(0, 0.02, 0), Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.008, 0.002), Vector2(0.03, 0.01), Vector2(0.032, 0.014), Vector2(0.013, 0.014), Vector2(0.012, 0.032),
			Vector2(0.017, 0.037), Vector2(0.0, 0.037)], m, 16)
		kohdat.append(ala + Vector3(0, 0.016, 0))
	mu.solmu(n, "Jalka")
	n.set_meta("kynttilat", kohdat)
	return n


## Sorvattu pöydän- tai kaapinjalka: lattiasta korkeuteen h, paksuus r.
static func _jalka(mu: Muoto, at: Vector3, h: float, r: float, mat: Material) -> void:
	mu.sorvi(at, Vector3.UP, [Vector2(0.0, 0.0), Vector2(r * 0.55, 0.0), Vector2(r * 0.7, h * 0.03), Vector2(r * 0.5, h * 0.07), Vector2(r * 0.62, h * 0.3), Vector2(r * 0.85, h * 0.62),
		Vector2(r * 0.95, h * 0.68), Vector2(r * 0.6, h * 0.7), Vector2(r * 1.05, h * 0.74), Vector2(r * 0.7, h * 0.78), Vector2(r, h * 0.8), Vector2(r, h), Vector2(0.0, h)], mat, 18)


## Ruokapöytä valkoisella damastiliinalla: sorvatut jalat, sarja ja liina, jonka reuna laskeutuu laskoksina. Liinan pinta 0,773.
static func poyta(koko: Vector2) -> Node3D:
	var n := Node3D.new()
	n.name = "Ruokapoyta"
	var pm := K.puu(MAHONKI, 1, 0.35)
	var mu := Muoto.new()
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_jalka(mu, Vector3(sx * (koko.x / 2.0 - 0.1), 0, sz * (koko.y / 2.0 - 0.1)), 0.71, 0.045, pm)
	mu.solmu(n, "Jalat")
	S.puu(n, Vector3(koko.x, 0.05, koko.y), Vector3(0, 0.735, 0), MAHONKI, Vector3.ZERO, 0.35)
	for s: float in [-1.0, 1.0]:
		S.puu(n, Vector3(koko.x - 0.2, 0.09, 0.025), Vector3(0, 0.665, s * (koko.y / 2.0 - 0.09)), MAHONKI)
		S.puu(n, Vector3(0.025, 0.09, koko.y - 0.2), Vector3(s * (koko.x / 2.0 - 0.09), 0.665, 0), MAHONKI)
	var damasti := K.kangas(LIINA, 4, LIINA.lightened(0.25), LIINA, 0.16)
	S.laatikko(n, Vector3(koko.x + 0.06, 0.012, koko.y + 0.06), Vector3(0, 0.767, 0), damasti)
	n.add_child(_helma(Vector2(koko.x + 0.06, koko.y + 0.06), 0.77, 0.23, damasti))
	return n


## Liinan roikkuva reuna pöydän ympäri: laskokset syvenevät alaspäin, ja kulmissa kangas roikkuu alempana. Pehmeää kangasta: istujan
## polvet saavat painua sen alle ja läpi (meta "pehmea").
static func _helma(koko: Vector2, y: float, pudotus: float, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var piiri := 2.0 * (koko.x + koko.y)
	var kpl := int(piiri / 0.022)
	var rivit := 5
	for i in kpl + 1:
		var u := piiri * i / kpl
		var p := Vector2.ZERO
		var ulos := Vector2.ZERO
		var kulma := 0.0  # etäisyys lähimpään kulmaan
		if u < koko.x:
			p = Vector2(-koko.x / 2.0 + u, koko.y / 2.0)
			ulos = Vector2(0, 1)
			kulma = minf(u, koko.x - u)
		elif u < koko.x + koko.y:
			var v := u - koko.x
			p = Vector2(koko.x / 2.0, koko.y / 2.0 - v)
			ulos = Vector2(1, 0)
			kulma = minf(v, koko.y - v)
		elif u < 2.0 * koko.x + koko.y:
			var v := u - koko.x - koko.y
			p = Vector2(koko.x / 2.0 - v, -koko.y / 2.0)
			ulos = Vector2(0, -1)
			kulma = minf(v, koko.x - v)
		else:
			var v := u - 2.0 * koko.x - koko.y
			p = Vector2(-koko.x / 2.0, -koko.y / 2.0 + v)
			ulos = Vector2(-1, 0)
			kulma = minf(v, koko.y - v)
		var kf := 1.0 - smoothstep(0.0, 0.16, kulma)
		if kf > 0.0:  # kulmassa kangas kääntyy pyöreänä kartiona
			ulos = (ulos + p.sign() * kf * 0.7).normalized()
		for r in rivit + 1:
			var t := float(r) / rivit
			var aalto := (sin(u * 21.0) * 0.6 + sin(u * 33.0 + 1.3) * 0.4) * 0.011 * t
			var q := p + ulos * (aalto + 0.006 * t + kf * 0.035 * t)
			st.set_smooth_group(0)
			st.add_vertex(Vector3(q.x, y - t * (pudotus + kf * 0.07), q.y))
	for i in kpl:
		for r in rivit:
			var a := i * (rivit + 1) + r
			for x: int in [a, a + rivit + 1, a + 1, a + 1, a + rivit + 1, a + rivit + 2]:
				st.add_index(x)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Helma"
	mi.mesh = st.commit()
	var m := mat.duplicate() as ShaderMaterial
	mi.material_override = m
	mi.set_meta("pehmea", true)
	return mi


## Empiretuoli: kaartuva selkänoja, sapelijalat takana, sorvatut etujalat ja punainen istuintyyny (pinta 0,48). Etupuoli -Z.
static func tuoli() -> Node3D:
	var n := Node3D.new()
	n.name = "Empiretuoli"
	var pm := K.puu(MAHONKI, 1, 0.35)
	S.puu(n, Vector3(0.46, 0.055, 0.44), Vector3(0, 0.425, 0), MAHONKI, Vector3.ZERO, 0.35)
	var pehmuste := S.pehmuste(Vector3(0.41, 0.035, 0.4), 0.015, 0.0)
	S.osa(n, pehmuste, Vector3(0, 0.4625, 0), K.kangas(Color(0.42, 0.08, 0.1), 5))
	var mu := Muoto.new()
	for sx: float in [-0.195, 0.195]:
		_jalka(mu, Vector3(sx, 0, -0.185), 0.4, 0.028, pm)
		mu.putki([Vector3(sx, 0.0, 0.27), Vector3(sx, 0.2, 0.215), Vector3(sx, 0.42, 0.2), Vector3(sx, 0.7, 0.215), Vector3(sx, 0.98, 0.265)], 0.019, pm, 8, 4)
	mu.solmu(n, "Rungon puut")
	for a: Array in [[0.93, 0.12, 0.253], [0.7, 0.05, 0.217]]:  # leveä ylälauta ja poikkipuu
		S.puu(n, Vector3(0.43, a[1], 0.022), Vector3(0, a[0], a[2]), MAHONKI, Vector3(8.0 if a[0] > 0.8 else 3.0, 0, 0), 0.35)
	S.laatikko(n, Vector3(0.16, 0.012, 0.026), Vector3(0, 0.93, 0.253), messinki(), Vector3(8, 0, 0))
	return n


## Kaappikello (juuri lattialla seinää vasten): maalattu kaappi, lasiluukku, messinkitaulu ja heiluri.
static func kaappikello(aika := 19.5 * 60.0) -> Node3D:
	var n := Node3D.new()
	n.name = "Kaappikello"
	var c := Color(0.17, 0.25, 0.23)
	var k := K.emali(c)
	var kv := kulta()
	S.laatikko(n, Vector3(0.52, 0.4, 0.27), Vector3(0, 0.2, 0.14), k)
	S.laatikko(n, Vector3(0.56, 0.05, 0.3), Vector3(0, 0.025, 0.15), k)
	S.laatikko(n, Vector3(0.36, 1.1, 0.22), Vector3(0, 0.95, 0.12), k)
	S.laatikko(n, Vector3(0.5, 0.5, 0.27), Vector3(0, 1.75, 0.14), k)
	for y: float in [0.41, 1.5, 2.0]:
		S.laatikko(n, Vector3(0.56, 0.035, 0.31), Vector3(0, y, 0.15), kv)
	S.osa(n, B.cyl(0.25, 0.25, 0.27, 28), Vector3(0, 2.0, 0.14), k, Vector3(90, 0, 0)).scale = Vector3(1, 1, 0.55)
	S.osa(n, B.sphere(0.035, 12), Vector3(0, 2.17, 0.16), kv)
	S.aseta(n, S.kello(0.17, aika, Color(0.72, 0.54, 0.24)), Vector3(0, 1.75, 0.275))
	# Heiluri lasin takana
	S.laatikko(n, Vector3(0.2, 0.75, 0.006), Vector3(0, 0.98, 0.232), B.mat(Color(0.03, 0.03, 0.03)))
	for s: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.02, 0.79, 0.014), Vector3(s * 0.11, 0.98, 0.236), kv)
		S.laatikko(n, Vector3(0.24, 0.02, 0.014), Vector3(0, 0.98 + s * 0.385, 0.236), kv)
	K.putki(n, Vector3(0, 1.34, 0.24), Vector3(0.02, 0.78, 0.24), 0.004, messinki(), 6)
	S.osa(n, B.cyl(0.055, 0.055, 0.008, 22), Vector3(0.022, 0.74, 0.242), messinki(), Vector3(90, 0, 0))
	return n


## Tarjoilusenkki (pituus X, etupuoli +Z, kansi 0,885): mahonkirunko, vetolaatikkorivi, peiliovet, pilarit ja pitsireunainen liina.
static func senkki(lev: float, syv := 0.7) -> Node3D:
	var n := Node3D.new()
	n.name = "Senkki"
	var c := MAHONKI
	var z := syv / 2.0
	S.puu(n, Vector3(lev, 0.72, syv), Vector3(0, 0.46, 0), c, Vector3.ZERO, 0.35)
	S.puu(n, Vector3(lev + 0.06, 0.06, syv + 0.04), Vector3(0, 0.07, 0), c.darkened(0.25))
	S.puu(n, Vector3(lev + 0.1, 0.04, syv + 0.06), Vector3(0, 0.86, 0), c.lightened(0.06), Vector3.ZERO, 0.3)
	var mu := Muoto.new()
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			mu.sorvi(Vector3(sx * (lev / 2.0 - 0.06), 0, sz * (z - 0.06)), Vector3.UP, [Vector2(0, 0), Vector2(0.035, 0), Vector2(0.05, 0.02), Vector2(0.03, 0.045), Vector2(0, 0.05)], K.puu(c, 1))
	var kpl := roundi(lev / 1.2)
	var w := lev / kpl
	var mes := messinki()
	for i in kpl + 1:  # pilasterit messinkikannoin
		var x := clampf(-lev / 2.0 + i * w, -lev / 2.0 + 0.035, lev / 2.0 - 0.035)
		S.puu(n, Vector3(0.06, 0.7, 0.03), Vector3(x, 0.46, z + 0.012), c.lightened(0.04))
		for y: float in [0.125, 0.79]:
			S.laatikko(n, Vector3(0.068, 0.03, 0.04), Vector3(x, y, z + 0.014), mes)
	for i in kpl:
		var x := -lev / 2.0 + (i + 0.5) * w
		S.puu(n, Vector3(w - 0.12, 0.13, 0.02), Vector3(x, 0.745, z + 0.008), c.lightened(0.08), Vector3.ZERO, 0.3)
		for s: float in [-1.0, 1.0]:  # laatikon renkaat
			S.osa(n, B.cyl(0.018, 0.018, 0.008, 14), Vector3(x + s * w * 0.24, 0.755, z + 0.02), mes, Vector3(90, 0, 0))
			K.putkiketju(n, [Vector3(x + s * w * 0.24 - 0.02, 0.752, z + 0.026), Vector3(x + s * w * 0.24 - 0.014, 0.73, z + 0.03), Vector3(x + s * w * 0.24 + 0.014, 0.73, z + 0.03),
				Vector3(x + s * w * 0.24 + 0.02, 0.752, z + 0.026)], 0.003, mes, 6)
			# Peiliovi: kehys ja koholla oleva keskipeili
			var ox := x + s * (w - 0.12) * 0.25
			var ow := (w - 0.14) * 0.5
			S.puu(n, Vector3(ow, 0.52, 0.016), Vector3(ox, 0.395, z + 0.006), c, Vector3.ZERO, 0.35)
			S.puu(n, Vector3(ow - 0.13, 0.38, 0.012), Vector3(ox, 0.395, z + 0.018), c.lightened(0.1), Vector3.ZERO, 0.3)
			for t: float in [-1.0, 1.0]:
				S.puu(n, Vector3(0.014, 0.41, 0.012), Vector3(ox + t * (ow - 0.115) / 2.0, 0.395, z + 0.02), c.darkened(0.3))
				S.puu(n, Vector3(ow - 0.1, 0.014, 0.012), Vector3(ox, 0.395 + t * 0.198, z + 0.02), c.darkened(0.3))
			S.osa(n, B.sphere(0.013, 10), Vector3(x + s * 0.045, 0.42, z + 0.026), mes)
		S.laatikko(n, Vector3(0.014, 0.034, 0.006), Vector3(x + 0.045, 0.36, z + 0.018), mes)  # avainkilpi
	# Liina ja sen pitsireuna etureunan yli
	S.laatikko(n, Vector3(lev, 0.006, syv + 0.05), Vector3(0, 0.883, 0), K.kangas(LIINA, 4, LIINA.lightened(0.25), LIINA, 0.16))
	S.laatikko(n, Vector3(lev, 0.1, 0.004), Vector3(0, 0.836, z + 0.034), K.pitsi(LIINA, 0.035))
	return n


## Kattaus istujan eteen: lautanen sinisin reunoin, hopeahaarukka ja veitsi, viinilasi ja taiteltu lautasliina. Juuri liinan pinnassa,
## istuja suunnassa +Z.
static func kattaus(lasi := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Kattaus"
	var pos := K.emali(Color(0.94, 0.94, 0.95))
	var sini := K.emali(Color(0.13, 0.22, 0.5))
	var hopea := K.rosteri(Color(0.82, 0.82, 0.84))
	var mu := Muoto.new()
	mu.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(0.065, 0), Vector2(0.075, 0.006), Vector2(0.118, 0.016), Vector2(0.121, 0.018)], pos, 28)
	mu.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.121, 0.018), Vector2(0.1165, 0.0195), Vector2(0.109, 0.0175)], sini, 28)
	mu.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.109, 0.0175), Vector2(0.088, 0.0135)], pos, 28)
	mu.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.088, 0.0135), Vector2(0.083, 0.0125)], sini, 28)
	mu.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.083, 0.0125), Vector2(0.074, 0.008), Vector2(0.0, 0.007)], pos, 28)
	# Haarukka istujan vasemmalla (-X on istujan oikea, kun hän katsoo -Z:aan): varsi ja kolme piikkiä. Veitsi: kahva ja terä.
	mu.solmu(n, "Lautanen")
	var h := Vector3(0.16, 0.003, 0.0)
	S.laatikko(n, Vector3(0.012, 0.003, 0.1), h + Vector3(0, 0, 0.045), hopea)
	S.laatikko(n, Vector3(0.026, 0.003, 0.02), h + Vector3(0, 0, -0.012), hopea)
	for k in 3:
		S.laatikko(n, Vector3(0.004, 0.003, 0.055), h + Vector3((k - 1) * 0.0105, 0, -0.045), hopea)
	S.laatikko(n, Vector3(0.016, 0.009, 0.085), Vector3(-0.16, 0.005, 0.055), B.mat(Color(0.2, 0.13, 0.08)))
	S.laatikko(n, Vector3(0.018, 0.002, 0.115), Vector3(-0.16, 0.003, -0.045), hopea)
	# Taiteltu lautasliina: kaksi päällekkäistä kolmiota
	S.laatikko(n, Vector3(0.1, 0.008, 0.14), Vector3(0.255, 0.004, 0.0), K.kangas(LIINA, 5), Vector3(0, 10, 0))
	S.laatikko(n, Vector3(0.07, 0.007, 0.13), Vector3(0.25, 0.011, 0.004), K.kangas(LIINA.lightened(0.2), 5), Vector3(0, 22, 0))
	if lasi:
		var g := Muoto.new()
		g.sorvi(Vector3(-0.15, 0, -0.17), Vector3.UP, [Vector2(0, 0), Vector2(0.03, 0.001), Vector2(0.028, 0.004), Vector2(0.006, 0.009), Vector2(0.0045, 0.05), Vector2(0.007, 0.056),
			Vector2(0.022, 0.066), Vector2(0.032, 0.085), Vector2(0.034, 0.11), Vector2(0.031, 0.125)], K.lasi(Color(0.86, 0.92, 0.95), 0.4), 18)
		g.sorvi(Vector3(-0.15, 0, -0.17), Vector3.UP, [Vector2(0, 0.064), Vector2(0.02, 0.068), Vector2(0.0295, 0.086), Vector2(0.03, 0.095), Vector2(0, 0.095)], K.emali(Color(0.3, 0.02, 0.05)), 16)
		g.solmu(n, "Viinilasi").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Verhokappa: kangas riippuu tangosta kaarina (leveys w, syvyys syv). Juuri tangon keskellä.
static func kappa(w: float, syv: float, mat: Material, kaaria := 2) -> Node3D:
	var n := Node3D.new()
	n.name = "Kappa"
	var kw := w / kaaria
	for k in kaaria:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nu := 18
		var nv := 14
		for i in nu + 1:
			var u := float(i) / nu
			var kaari := sin(PI * u)
			for j in nv + 1:
				var v := float(j) / nv
				st.set_smooth_group(0)
				st.add_vertex(Vector3((u - 0.5) * kw * 1.03, -v * (0.06 + (syv - 0.06) * kaari), 0.02 + (0.05 * sin(PI * v) + 0.016 * sin(v * 26.0)) * (0.35 + 0.65 * kaari)))
		for i in nu:
			for j in nv:
				var a := i * (nv + 1) + j
				for x: int in [a, a + nv + 1, a + 1, a + 1, a + nv + 1, a + nv + 2]:
					st.add_index(x)
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = mat
		mi.position.x = (k - (kaaria - 1) * 0.5) * kw
		n.add_child(mi)
	for k in kaaria + 1:  # tupsut kaarien välissä
		var x := (k - kaaria * 0.5) * kw
		K.putki(n, Vector3(x, 0.0, 0.06), Vector3(x, -0.12, 0.06), 0.005, kulta(), 6)
		S.osa(n, B.cyl(0.012, 0.024, 0.07, 10), Vector3(x, -0.15, 0.06), kulta())
	return n


## Solmittu matto lattialle (puolikas m).
static func matto(puoli: Vector2) -> Node3D:
	var n := Node3D.new()
	n.name = "Matto"
	var m := ShaderMaterial.new()
	m.shader = MATTO
	m.set_shader_parameter("puoli", puoli)
	S.laatikko(n, Vector3(puoli.x * 2.0, 0.012, puoli.y * 2.0), Vector3(0, 0.006, 0), m)
	for s: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.06, 0.004, puoli.y * 1.98), Vector3(s * (puoli.x + 0.03), 0.003, 0), K.pitsi(Color(0.75, 0.68, 0.52), 0.014))
	return n
