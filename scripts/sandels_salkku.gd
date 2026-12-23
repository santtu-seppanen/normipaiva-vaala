extends RefCounted
## Umpinainen Sandels-salkku (24 x 0,5 l makaavana: X 0,41, Y 0,17, Z 0,27 m, origo pohjan keskellä) klubitalolle, tupareihin,
## Sandels-lamppuun ja Neittävän Openin korokkeeseen (docs/porukan-varusteet.md). Sama pakkaus kuin Jonin rinkassa
## (porukan_varusteet.gd), painatukset assets/porukka/sandels_salkku.png (tools/porukka_painatus.py).

const Varusteet := preload("res://scripts/porukan_varusteet.gd")
const Lukko := preload("res://scripts/lukko.gd")
const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")

const KOKO := Vector3(0.41, 0.17, 0.27)
const KORKEUS := 0.17
const KAHVA := Vector2(0.121, 0.0)  # kantokahvan reiän keskikohta päädyssä: korkeus Y ja Z
const KAHVA_KOKO := Vector2(0.0425, 0.0145)  # reiän puolileveys ja puolikorkeus
const R := 0.0055  # taitteen pyöristys
const ATLAS := Vector2(1648, 984)

static var _aineet := {}


static func _aine(kosteus: float) -> ShaderMaterial:
	var avain := "s%.2f" % kosteus
	if not Lukko.on(_aineet, avain):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/porukka_pahvi.gdshader")
		m.set_shader_parameter("painatus", load("res://assets/porukka/sandels_salkku.png"))
		m.set_shader_parameter("pohja", 0.0)
		m.set_shader_parameter("kosteus", kosteus)
		if kosteus > 0.5:  # seissyt kosteassa: raja noussut korkealle
			m.set_shader_parameter("kosteusraja", Vector2(0.105, 0.070))
		Lukko.aseta(_aineet, avain, m)
	return Lukko.hae(_aineet, avain)


## Salkku. laji 0..2 = eri kolhut, auki = kansi revitty oikeasta päästä ja osa tölkeistä juotu, kosteus = alareunan tummuma.
static func salkku(laji := 0, auki := false, kosteus := 0.15) -> Node3D:
	var n := Node3D.new()
	n.name = "Salkku"
	Varusteet._osa(n, "Salkku%d%s" % [laji, "Auki" if auki else ""], _verkko.bind(laji, auki), _aine(kosteus))
	if auki:
		for q: Vector3 in [Vector3(0.033, 0, -0.099), Vector3(0.033, 0, -0.033), Vector3(0.033, 0, 0.033), Vector3(0.033, 0, 0.099), Vector3(0.099, 0, -0.099), Vector3(0.099, 0, -0.033),
				Vector3(0.0985, 0, 0.099), Vector3(0.1645, 0, -0.098)]:
			var t: Node3D = Varusteet.tolkki(false)
			n.add_child(t)
			t.position = Vector3(q.x, 0.0035, q.z * 0.985)
			t.rotation.y = q.x * 90.0 + q.z * 40.0
	return n


# --- Verkko ---------------------------------------------------------------------------------------------------------

## Jako särmästä särmään: tiheä taitteessa, tasainen välissä. Samat jaot vierekkäisillä tahkoilla, joten saumat osuvat yhteen.
static func _jako(puoli: float, valeja: int) -> PackedFloat32Array:
	var a := PackedFloat32Array([-puoli, -puoli + R * 0.4, -puoli + R])
	for i in range(1, valeja):
		a.append(lerpf(-puoli + R, puoli - R, float(i) / valeja))
	a.append_array([puoli - R, puoli - R * 0.4, puoli])
	return a


## Tahkon piste (keskipisteen kehys) pyöristettynä: [paikka, normaali].
static func _pyorea(p: Vector3) -> Array:
	var h := KOKO * 0.5
	var sis := p.clamp(-h + Vector3.ONE * R, h - Vector3.ONE * R)
	var d := (p - sis).normalized()
	return [sis + d * R, d]


## Kolhut ja tölkkien pullistama: siirtymä ulospäin (m). d = tahkon normaali.
static func _kolhu(p: Vector3, d: Vector3, laji: int) -> float:
	var h := KOKO * 0.5
	var a := p / h
	var keski := 1.0
	for i in 3:
		if absf(d[i]) < 0.7:
			keski *= 1.0 - pow(clampf(absf(a[i]), 0.0, 1.0), 2.0)
	var out := 0.0
	if absf(d.y) > 0.7:
		out = -0.0016 * keski  # kansi painuu tölkkien varaan
	elif absf(d.z) > 0.7:
		out = keski * (0.0022 + 0.0007 * cos(TAU * p.x / 0.066))
	else:
		out = keski * 0.0016
	var kolhut: Array = [
		[[Vector3(1, 1, 1), 0.012, 0.030], [Vector3(-1, -1, 1), 0.007, 0.022], [Vector3(-0.35, 0.96, 1), 0.004, 0.020]],
		[[Vector3(-1, 1, 1), 0.010, 0.026], [Vector3(1, -1, -1), 0.010, 0.030], [Vector3(0.45, -0.2, 1), 0.0045, 0.030]],
		[[Vector3(-1, 1, -1), 0.012, 0.030], [Vector3(1, -1, 1), 0.008, 0.024], [Vector3(1, 0.1, -0.7), 0.005, 0.024]]][laji % 3]
	for k: Array in kolhut:
		out -= float(k[1]) * exp(-(p - (k[0] as Vector3) * h).length_squared() / (float(k[2]) * float(k[2])))
	return out


## Kulumat taitteissa: 1 särmällä, 0 tahkon keskellä.
static func _kuluma(p: Vector3, d: Vector3) -> Color:
	var h := KOKO * 0.5
	var lahin := 1.0
	for i in 3:
		if absf(d[i]) < 0.72:
			lahin = minf(lahin, h[i] - absf(p[i]))
	return Color(0.93 * exp(-pow(maxf(lahin, 0.0) / 0.0062, 2.0)), 0, 0)


static func _uv(p: Vector3, tahko: Vector3) -> Vector2:
	var h := KOKO * 0.5
	var q: Vector2
	if tahko.y > 0.5:  # kansi: kuvan yläreuna salkun oikeaan päähän (+X)
		q = Vector2((p.z + h.z) / KOKO.z * 648.0, (h.x - p.x) / KOKO.x * 984.0)
	elif tahko.y < -0.5:
		q = Vector2(1330.0 + (p.x + h.x) / KOKO.x * 290.0, 430.0 + (p.z + h.z) / KOKO.z * 370.0)
	elif absf(tahko.z) > 0.5:
		q = Vector2(656.0 + (0.5 + signf(tahko.z) * p.x / KOKO.x) * 984.0, (h.y - p.y) / KOKO.y * 408.0)
	else:
		q = Vector2(656.0 + (0.5 - signf(tahko.x) * p.z / KOKO.z) * 648.0, 416.0 + (h.y - p.y) / KOKO.y * 408.0)
	return q / ATLAS


## Tahko pisteruudukosta (keskipisteen kehys): pyöristys, kolhut, painatus ja kulumat. Kiertosuunta valitaan tahkon mukaan.
static func _tahko(k: Object, pisteet: Array, tahko: Vector3, laji: int) -> void:
	var rp: Array = []
	var rt: Array = []
	var rc: Array = []
	var nor := PackedVector3Array()
	for r: PackedVector3Array in pisteet:
		var a := PackedVector3Array()
		var b := PackedVector2Array()
		var c := PackedColorArray()
		for p: Vector3 in r:
			var q := _pyorea(p)
			a.append(q[0] + q[1] * _kolhu(q[0], tahko, laji) + Vector3(0, KORKEUS * 0.5, 0))
			b.append(_uv(p.clamp(KOKO * -0.4985, KOKO * 0.4985), tahko))
			c.append(_kuluma(q[0], tahko))
			nor.append(q[1])
		rp.append(a)
		rt.append(b)
		rc.append(c)
	var alku: int = k.v.size()
	var suunta := ((pisteet[0][1] - pisteet[0][0]) as Vector3).cross(pisteet[1][0] - pisteet[0][0])
	k.hila(rp, rt, {"varit": rc, "kaanna": suunta.dot(tahko) < 0.0})
	# Verkosta laskettu normaali tahkolla, taitteessa pyöristyksen normaali: vierekkäiset tahkot jatkuvat saumatta.
	for i in nor.size():
		var w := smoothstep(0.90, 1.0, nor[i].dot(tahko))
		k.n[alku + i] = nor[i].lerp(k.n[alku + i], w).normalized()


static func _tasot(us: PackedFloat32Array, vs: PackedFloat32Array, piste: Callable) -> Array:
	var out: Array = []
	for v: float in vs:
		var r := PackedVector3Array()
		for u: float in us:
			r.append(piste.call(u, v))
		out.append(r)
	return out


## Paljas ruskea pahvi: kaksi riviä tai useampia, COLOR.g = 1. pimeys = COLOR.b (laatikon sisus).
static func _paljas(k: Object, rivit: Array, pimeys := 0.0) -> void:
	var t: Array = []
	var c: Array = []
	for r: PackedVector3Array in rivit:
		var b := PackedVector2Array()
		var e := PackedColorArray()
		for p: Vector3 in r:
			b.append(Vector2(0.9, 0.7))
			e.append(Color(0, 1, pimeys))
		t.append(b)
		c.append(e)
	k.hila(rivit, t, {"varit": c})


static func _verkko(laji: int, auki: bool) -> ArrayMesh:
	var k := Varusteet.Pinta.new()
	var h := KOKO * 0.5
	var ax := _jako(h.x, 18)
	var ay := _jako(h.y, 8)
	var az := _jako(h.z, 12)
	for s: float in [1.0, -1.0]:
		_tahko(k, _tasot(ax, ay, func(u: float, v: float) -> Vector3: return Vector3(u, v, h.z * s)), Vector3(0, 0, s), laji)
		_paaty(k, s, ay, az, laji, not auki or s < 0.0)
	_tahko(k, _tasot(ax, az, func(u: float, v: float) -> Vector3: return Vector3(u, -h.y, v)), Vector3.DOWN, laji)
	if auki:
		_revitty(k, az, laji)
	else:
		_tahko(k, _tasot(ax, az, func(u: float, v: float) -> Vector3: return Vector3(u, h.y, v)), Vector3.UP, laji)
	return k.verkko()


## Pääty, jossa on kantokahvan reikä: renkaat reunasta reiän reunaan, sisään taitettu kieleke ja pimeä sisus.
static func _paaty(k: Object, s: float, ay: PackedFloat32Array, az: PackedFloat32Array, laji: int, pimea: bool) -> void:
	var h := KOKO * 0.5
	var keha := PackedVector2Array()  # (z, y) alareunasta kiertäen
	for i in az.size() - 1:
		keha.append(Vector2(az[i], -h.y))
	for i in ay.size() - 1:
		keha.append(Vector2(h.z, ay[i]))
	for i in range(az.size() - 1, 0, -1):
		keha.append(Vector2(az[i], h.y))
	for i in range(ay.size() - 1, -1, -1):
		keha.append(Vector2(-h.z, ay[i]))
	var kk := Vector2(KAHVA.y, KAHVA.x - h.y)
	var reika := PackedVector2Array()
	for q: Vector2 in keha:  # säde kahvan keskeltä reunan pisteeseen osuu reiän pyöreäpäiseen ääriviivaan
		var d := (q - kk).normalized()
		var a := KAHVA_KOKO.x - KAHVA_KOKO.y
		var r := KAHVA_KOKO.y
		var t := r / maxf(absf(d.y), 0.0001)
		if absf(d.x) * t > a:
			var c := Vector2(signf(d.x) * a, 0)
			var b := d.dot(c)
			t = b + sqrt(maxf(0.0, b * b - c.length_squared() + r * r))
		reika.append(kk + d * t)
	var renkaat: Array = []
	for e: Vector2 in [Vector2(0, 0), Vector2(R * 0.4, 0), Vector2(R, 0), Vector2(R, 0.2), Vector2(R, 0.45), Vector2(R, 0.7), Vector2(R, 0.9), Vector2(R, 1.0)]:
		var rivi := PackedVector3Array()
		for i in keha.size():
			var q := keha[i] * Vector2((h.z - e.x) / h.z, (h.y - e.x) / h.y)
			q = q.lerp(reika[i], e.y)
			rivi.append(Vector3(h.x * s, q.y, q.x))
		renkaat.append(rivi)
	_tahko(k, renkaat, Vector3(s, 0, 0), laji)
	# Reiän leikkauspinta ja pimeä sisus.
	var ylos := Vector3(0, h.y, 0)
	var rivit: Array = []
	for d: float in [0.0, 0.0032]:
		var r := PackedVector3Array()
		for q: Vector2 in reika:
			r.append(Vector3((h.x + 0.0012 - d) * s, q.y, q.x) + ylos)
		rivit.append(r)
	_paljas(k, rivit)
	# Kieleke: taitettu yläreunasta sisään, reiän muotoinen.
	var kieli: Array = []
	for i in 5:
		var f := i / 4.0
		var r := PackedVector3Array()
		for j in 9:
			var u := j / 4.0 - 1.0
			var lev := KAHVA_KOKO.x * (0.80 - 0.10 * f * f)
			var syv := KAHVA_KOKO.y * 1.9 * f
			r.append(Vector3((h.x - 0.003 - syv * 0.80) * s, KAHVA.x + KAHVA_KOKO.y - 0.0004 - syv * 0.60, u * lev))
		kieli.append(r)
	_paljas(k, kieli)
	if pimea:  # suljetun laatikon sisus: takaseinä ja reunat, ettei kuoren sisäpinta näy reiästä
		var z := KAHVA_KOKO.x + 0.004
		var y := Vector2(KAHVA.x - KAHVA_KOKO.y - 0.004, KAHVA.x + KAHVA_KOKO.y + 0.004)
		var x := Vector2((h.x - 0.001) * s, (h.x - 0.034) * s)
		var kaukalo: Array = []
		for e: Array in [[x.x, 0.0], [x.y, 1.0]]:
			kaukalo.append(PackedVector3Array([Vector3(e[0], y.x, -z), Vector3(e[0], y.x, z), Vector3(e[0], y.y, z), Vector3(e[0], y.y, -z), Vector3(e[0], y.x, -z)]))
		_paljas(k, kaukalo, 0.9)
		_paljas(k, [PackedVector3Array([Vector3(x.y, y.x, -z), Vector3(x.y, y.x, z)]), PackedVector3Array([Vector3(x.y, y.y, -z), Vector3(x.y, y.y, z)])], 1.0)


## Kansi revitty auki oikeasta päästä: repeämän reuna, auennut kappale pystyssä päädyn yllä ja sisäseinät.
static func _revitty(k: Object, az: PackedFloat32Array, laji: int) -> void:
	var h := KOKO * 0.5
	var reuna := func(z: float) -> float: return -0.006 + 0.010 * sin(z * 47.0 + 0.6) + 0.006 * sin(z * 131.0) + 0.0028 * sin(z * 371.0 + 1.0)
	var pisteet: Array = []
	var us := PackedFloat32Array([0.0, 0.0125, 0.03, 0.12, 0.24, 0.36, 0.48, 0.60, 0.72, 0.82, 0.90, 0.96, 1.0])
	for z: float in az:
		var r := PackedVector3Array()
		for u: float in us:
			r.append(Vector3(lerpf(-h.x, reuna.call(z), u), h.y, z))
		pisteet.append(r)
	_tahko(k, pisteet, Vector3.UP, laji)
	# Repeämän paljas reuna: kannen paksuus ja alapinta.
	var yla := PackedVector3Array()
	var ala := PackedVector3Array()
	var taka := PackedVector3Array()
	for z: float in az:
		var x: float = reuna.call(z)
		yla.append(Vector3(x, KORKEUS - 0.0016, z))
		ala.append(Vector3(x + 0.004, KORKEUS - 0.0046, z))
		taka.append(Vector3(x - 0.05, KORKEUS - 0.0046, z))
	_paljas(k, [yla, ala, taka])
	# Sisäseinät 3 mm kuoren sisäpuolella, yläreunan leikkauspinta ja pohja; vasemmalla pimeä väli kannen alla.
	var x0 := -0.03
	var x1 := h.x - 0.0035
	var z1 := h.z - 0.0035
	var polku: Array = [[Vector3(x0, 0, z1), Vector3(x1, 0, z1), Vector3(0, 0, 1)], [Vector3(x1, 0, z1), Vector3(x1, 0, -z1), Vector3(1, 0, 0)], [Vector3(x1, 0, -z1), Vector3(x0, 0, -z1), Vector3(0, 0, -1)]]
	for e: Array in polku:
		var rivit: Array = [PackedVector3Array(), PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
		for i in 13:
			var p: Vector3 = (e[0] as Vector3).lerp(e[1], i / 12.0)
			rivit[0].append(p + (e[2] as Vector3) * 0.0022 + Vector3(0, KORKEUS - 0.0035, 0))
			rivit[1].append(p + Vector3(0, KORKEUS - 0.0022, 0))
			rivit[2].append(p + Vector3(0, 0.09, 0))
			rivit[3].append(p + Vector3(0, 0.0032, 0))
		_paljas(k, rivit)
	for e: Array in [[Vector3(x0, 0.0032, -z1), Vector3(x1, 0.0032, -z1), Vector3(x0, 0.0032, z1), Vector3(x1, 0.0032, z1)], [Vector3(x0, 0.0032, -z1), Vector3(x0, 0.0032, z1), Vector3(x0, KORKEUS - 0.003, -z1), Vector3(x0, KORKEUS - 0.003, z1)]]:
		_paljas(k, [PackedVector3Array([e[0], e[1]]), PackedVector3Array([e[2], e[3]])])
	# Auennut kappale: sarana oikean päädyn yläreunassa, kaartuu ylös ja ulos. Ulkopinnassa kannen painatus.
	var ulko: Array = []
	var sisa: Array = []
	var uv: Array = []
	var c1: Array = []
	var c2: Array = []
	var paikka := Vector3(h.x - 0.002, KORKEUS - 0.002, 0)
	const NF := 12
	for i in NF + 1:
		var f := i / float(NF)
		var kulma := 0.95 + 0.85 * f  # vaakatasosta ylös, kärki taipuu taakse
		if i > 0:
			paikka += Vector3(cos(kulma), sin(kulma), 0) * (0.150 / NF)
		var a := PackedVector3Array()
		var b := PackedVector3Array()
		var t := PackedVector2Array()
		var c := PackedColorArray()
		var d := PackedColorArray()
		for j in 33:
			var u := j / 32.0
			var z := lerpf(-h.z + 0.003, h.z - 0.003, u) * (1.0 - 0.10 * f * f)
			var pit: float = (h.x - (reuna.call(z) as float)) / 0.211 * (1.0 - 0.22 * pow(absf(u * 2.0 - 1.0), 5.0))
			var q := Vector3(paikka.x, paikka.y, z)
			var no := Vector3(sin(kulma), -cos(kulma), 0)
			q += Vector3(cos(kulma), sin(kulma), 0) * (0.150 * f * f * (pit - 1.0)) + no * (0.006 * f * sin(u * 7.0 + 1.0) + 0.0015 * f * sin(u * 23.0))
			a.append(q + no * 0.0015)
			b.append(q - no * 0.0015)
			t.append(_uv(Vector3(h.x - 0.004 - 0.150 * f, h.y, z), Vector3.UP))
			c.append(Color(0.8 if i == 0 else (0.95 if i == NF else (0.7 if j == 0 or j == 32 else 0.0)), 0, 0))
			d.append(Color(0, 1, 0))
		ulko.append(a)
		sisa.append(b)
		uv.append(t)
		c1.append(c)
		c2.append(d)
	k.hila(ulko, uv, {"varit": c1, "kaanna": true})
	k.hila(sisa, uv, {"varit": c2})
	k.hila([ulko[NF], sisa[NF]], [uv[NF], uv[NF]], {"varit": [c2[0], c2[0]]})


# --- Paikkojen osat ---------------------------------------------------------------------------------------------------

## Kaksi salkkua päällekkäin radion jalaksi (tuparit_game.gd); yläpinta 2 x KORKEUS.
static func jalusta() -> Node3D:
	var n := Node3D.new()
	n.name = "Radiojalusta"
	for i in 2:
		var s := salkku(i + 1, false, 0.0)
		n.add_child(s)
		s.position = Vector3(0.006 * i, KORKEUS * i, -0.004 * i)
		s.rotation.y = 0.055 * i
	return n


## Klubitalon pino: alin kosteasta maasta tummunut, ylin revitty auki.
static func pino() -> Node3D:
	var n := Node3D.new()
	n.name = "Sandelspino"
	for i in 3:
		var s := salkku(i, i == 2, [0.95, 0.35, 0.1][i])
		n.add_child(s)
		s.position = Vector3(0.02 * i - 0.02, KORKEUS * i, 0)
		s.rotation.y = 0.12 * (i - 1) + (PI if i == 1 else 0.0)
	return n


## Sandels-lampun jalka: salkku pystyssä päädyllään, kansi (eversti) eteen +Z. Kantokahvan reikä on origon yllä, joten mailan
## varsi menee siitä sisään; varsi on tuettu jesarilla. Yläpinta = KOKO.x.
static func lampun_jalka(varsi_r: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Lampunjalka"
	var s := salkku(0, false, 0.0)
	n.add_child(s)
	s.transform = Transform3D(Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)), Vector3(0, KOKO.x * 0.5, -KAHVA.x))
	Varusteet._osa(n, "LampunjalkaJesari", func() -> ArrayMesh:
		var k := Varusteet.Pinta.new()
		var y := KOKO.x
		var etu := KORKEUS - KAHVA.x
		for e: Array in [[-0.031, 0.05, 0.10], [0.033, 0.07, 0.085]]:  # kaksi kaistaa yli etureunasta takareunaan varren molemmin puolin
			var p := PackedVector3Array()
			var no := PackedVector3Array()
			for q: Array in [[y - float(e[1]), etu, 0.0], [y - float(e[1]) * 0.55, etu, 0.0], [y - 0.012, etu, 0.0], [y - 0.0035, etu - 0.0005, 0.35], [y - 0.0005, etu - 0.0035, 1.2], [y, etu - 0.012, PI * 0.5],
					[y, 0.0, PI * 0.5], [y, -0.06, PI * 0.5], [y, -KAHVA.x + 0.012, PI * 0.5], [y - 0.0005, -KAHVA.x + 0.0035, 1.95], [y - 0.0035, -KAHVA.x + 0.0005, 2.8], [y - 0.012, -KAHVA.x, PI], [y - float(e[2]), -KAHVA.x, PI]]:
				var nn := Vector3(0, sin(q[2]), cos(q[2]))
				p.append(Vector3(e[0], q[0], q[1]) + nn * 0.0034)
				no.append(nn)
			k.teippi(p, no, 0.036)
		# Kaulus: monta kierrosta varren ympäri, helma levittäytyy kannelle.
		k.sorvi([Vector2(varsi_r + 0.030, y + 0.0030), Vector2(varsi_r + 0.017, y + 0.0055), Vector2(varsi_r + 0.0075, y + 0.013), Vector2(varsi_r + 0.0045, y + 0.026), Vector2(varsi_r + 0.0040, y + 0.045),
			Vector2(varsi_r + 0.0028, y + 0.047), Vector2(varsi_r + 0.0024, y + 0.068), Vector2(varsi_r * 0.8, y + 0.069)], 28,
			func(p: Vector3, a: float, i: int) -> Vector3: return p + Vector3(sin(a), 0, cos(a)) * (0.0016 * sin(a * 3.0 + i) + (0.006 * sin(a * 5.0) if i == 0 else 0.0)))
		return k.verkko(Varusteet.nauha_aine(0, Varusteet.HOPEA)))
	return n


## Openin puhujakoroke: seitsemän salkkua limittäin kahdella aluspuulla, päällä lankut. Origo maassa, yläpinta KOROKE_H, etu -Z.
const KOROKE_H := 0.39

static func koroke() -> Node3D:
	var n := Node3D.new()
	n.name = "Koroke"
	var y0 := KOROKE_H - 0.03 - KORKEUS * 2.0
	for z: float in [-0.16, 0.16]:
		B.mesh(n, B.boxm(Vector3(0.92, 0.14, 0.09)), Vector3(0, y0 - 0.07, z), Color.WHITE).material_override = K.puu(Color(0.36, 0.28, 0.20), 0, 0.85)
	var i := 0
	for q: Array in [[-0.2065, -0.1365, 0.0], [0.2065, -0.1365, PI], [-0.2065, 0.1365, 0.0], [0.2065, 0.1365, 0.0]]:
		var s := salkku(i, false, 0.6)
		n.add_child(s)
		s.position = Vector3(q[0], y0, q[1])
		s.rotation.y = float(q[2]) + 0.012 * (i - 1)
		i += 1
	for x: float in [-0.274, 0.0, 0.274]:
		var s := salkku(i, false, 0.1)
		n.add_child(s)
		s.position = Vector3(x, y0 + KORKEUS, -0.03)
		s.rotation.y = PI * 0.5 + 0.016 * (i - 5)
		i += 1
	for j in 3:  # höyläämättömät lankut, päät eri mitassa
		B.mesh(n, B.boxm(Vector3(0.95 - 0.03 * (j % 2), 0.03, 0.148)), Vector3(0.012 * (j - 1), KOROKE_H - 0.015, -0.03 + (j - 1) * 0.152), Color.WHITE).material_override = K.puu(Color(0.62, 0.48, 0.32).darkened(0.10 * (j % 2)), 0, 0.8)
	return n
