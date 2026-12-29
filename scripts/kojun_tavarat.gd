extends RefCounted
## Torikojujen, kirppispöydän ja Reiskan työpukin tavarat (V-974; rikos/getaway.gd ja rikos/koju.gd): VHS- ja VHS-C-kasetit,
## peltiteline, pöytäliina, pilottilasit, viiksikortti, huppari, levylaatikko, autostereot, C-kasetit, kaukosäädin, pöytälamppu,
## teippirulla ja pukit. Esikuvat: docs/tekijanoikeudet.md. Verkot tehdään kerran ja jaetaan (pikkuesineet.gd _osa).
## Pöydällä olevien juuri on alapinnan keskellä, ja asiakas on +Z-puolella. Kuvat: mallikuvat.tscn --malli=koju-…

const Muoto := preload("res://scripts/muoto.gd")
const Pikku := preload("res://scripts/pikkuesineet.gd")

const VHS := Vector3(0.187, 0.103, 0.025)
const VHSC := Vector3(0.092, 0.059, 0.023)
const KASETTI := Vector3(0.1004, 0.0638, 0.0087)
const KOTELO := Vector3(0.109, 0.070, 0.0165)
const LP := 0.315

const LAPPEELLAAN := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))  # pystyyn tehty (etu +Z) selälleen, yläreuna -Z


static func _musta(k := 0.45) -> Material:
	return Pikku._maali(Color(0.028, 0.029, 0.032), k)


static func _pala(m: Muoto, p: Vector3, k: Vector3, mat: Material) -> void:
	var h := k / 2.0
	var r := []
	for z: float in [-h.z, h.z]:
		r.append(PackedVector3Array([p + Vector3(-h.x, -h.y, z), p + Vector3(h.x, -h.y, z), p + Vector3(h.x, h.y, z), p + Vector3(-h.x, h.y, z)]))
	m.loft(r, mat, true, 30.0)


## Suorakulmainen puu pisteestä a pisteeseen b, koko = (vaakaleveys, korkeus) poikkileikkauksessa.
static func _puu(m: Muoto, a: Vector3, b: Vector3, koko: Vector2, mat: Material, sivu := Vector3.ZERO) -> void:
	var t := (b - a).normalized()
	var x := sivu if sivu != Vector3.ZERO else t.cross(Vector3.UP).normalized()
	x = (x - t * x.dot(t)).normalized() * koko.x / 2.0
	var y := x.normalized().cross(t) * koko.y / 2.0
	var r := []
	for p: Vector3 in [a, b]:
		r.append(PackedVector3Array([p - x - y, p + x - y, p + x + y, p - x + y]))
	m.loft(r, mat, true, 30.0)


## Pyörähdyspinta, joka näkyy sisäpuolelta (kuvun sisus). Profiili kuten Muoto.sorvi: Vector2(säde, etäisyys akselilla).
static func _sisapinta(m: Muoto, a: Vector3, suunta: Vector3, profiili: Array, mat: Material, seg := 32) -> void:
	var x := suunta.cross(Vector3.RIGHT if absf(suunta.x) < 0.9 else Vector3.UP).normalized()
	var y := suunta.cross(x)
	var g := []
	for q: Vector2 in profiili:
		g.append(Muoto.soikio(a + suunta * q.y, x * q.x, y * q.x, seg))
	m.hila(g, mat, false, 60.0, null, true)


## Selälleen käännetty lapsi: malli tehdään pystyyn etupuoli +Z, takapinta z = 0.
static func _lappeelleen(m: Muoto, p: Vector3, kulma := 0.0) -> Transform3D:
	var o := m.tf
	m.tf = o * Transform3D(Basis(Vector3.UP, kulma) * LAPPEELLAAN, p)
	return o


## Malli pöydälle: pohja lasketaan pinnan y = p.y päälle verkon mitoista, ja kaukaa pientavaroita ei piirretä.
static func aseta(isa: Node3D, malli: Node3D, p: Vector3, kierto := 0.0, asento := Basis.IDENTITY, nakyy := 45.0) -> Node3D:
	isa.add_child(malli)
	malli.transform = Transform3D(Basis(Vector3.UP, kierto) * asento, Vector3.ZERO)
	var ala := INF
	var pino: Array = [[malli, malli.transform]]
	while not pino.is_empty():
		var q: Array = pino.pop_back()
		var n: Node = q[0]
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			(n as MeshInstance3D).visibility_range_end = nakyy
			var ab := (n as MeshInstance3D).mesh.get_aabb()
			for k in 8:
				ala = minf(ala, ((q[1] as Transform3D) * ab.get_endpoint(k)).y)
		for c in n.get_children():
			if c is Node3D:
				pino.append([c, (q[1] as Transform3D) * (c as Node3D).transform])
	malli.position = p - Vector3(0, ala, 0)
	return malli


# --- Videokasetit ------------------------------------------------------------------------------------------------------------

## Kelan napa ikkunan takana: valkoinen hammastettu rengas.
static func _kela(m: Muoto, p: Vector3, r: float, ruskea: float) -> void:
	m.sorvi(p, Vector3.BACK, [Vector2(r * 1.02, 0), Vector2(ruskea, 0), Vector2(ruskea, 0.0002), Vector2(r * 1.02, 0.0002)], Pikku._maali(Color(0.09, 0.05, 0.035), 0.12), 28)
	m.sorvi(p, Vector3.BACK, [Vector2(r * 0.62, 0), Vector2(r, 0), Vector2(r, 0.0005), Vector2(r * 0.62, 0.0005)], Pikku._maali(Color(0.85, 0.85, 0.83), 0.4), 28)
	for k in 6:
		var a := TAU * k / 6.0
		m.tanko(p + Vector3(cos(a), sin(a), 0) * r * 0.62 + Vector3(0, 0, 0.0002), p + Vector3(cos(a), sin(a), 0) * r * 0.42 + Vector3(0, 0, 0.0002), r * 0.07, Pikku._maali(Color(0.85, 0.85, 0.83), 0.4), -1.0, 5)


## VHS-kasetti pystyssä (alareuna y = 0, takapinta z = 0): kaksi ikkunaa kelojen kohdalla, tarra keskellä ja nauhaluukku ylhäällä.
static func _vhs_osa(m: Muoto, vari: Color, teksti: String) -> void:
	var k := VHS
	Pikku.laatta(m, 0, k.y / 2.0, Vector2(k.x, k.y), k.z, k.z, _musta(0.55), 0.0030, 0.0010)
	for y: float in [0.0865, 0.0895]:  # luukun saranan urat
		Pikku.laatta(m, 0, y, Vector2(k.x - 0.006, 0.0010), k.z + 0.0005, 0.0010, Pikku._maali(Color(0.008, 0.008, 0.009), 0.8), 0.0003, 0.0001)
	for s: float in [-1.0, 1.0]:
		Pikku.laatta(m, s * 0.062, 0.046, Vector2(0.046, 0.060), k.z + 0.0004, 0.0010, Pikku._maali(Color(0.035, 0.034, 0.036), 0.08), 0.006, 0.0003)
		_kela(m, Vector3(s * 0.060, 0.046, k.z + 0.0005), 0.0125, 0.0215 if s < 0.0 else 0.0165)
		for r in 5:  # sormiurat päissä
			Pikku.laatta(m, s * 0.0895, 0.026 + r * 0.010, Vector2(0.0045, 0.0045), k.z + 0.0003, 0.0008, _musta(0.8), 0.001, 0.0002)
	Pikku.laatta(m, 0, 0.044, Vector2(0.074, 0.062), k.z + 0.0004, 0.0008, Pikku._maali(Color(0.88, 0.87, 0.82), 0.7), 0.0015, 0.0002)
	Pikku.laatta(m, 0, 0.0665, Vector2(0.074, 0.0165), k.z + 0.0006, 0.0008, Pikku._maali(vari, 0.6), 0.0015, 0.0002)
	Pikku.tasoteksti(m, teksti, 0.0075, Vector3(0, 0.0665, k.z + 0.0008), Pikku._maali(Color(0.95, 0.94, 0.90), 0.7))
	for i in 3:
		Pikku.laatta(m, 0, 0.026 + i * 0.010, Vector2(0.062, 0.0006), k.z + 0.0009, 0.0008, Pikku._maali(Color(0.35, 0.36, 0.42), 0.8), 0.0002, 0.0001)


## VHS-C-kasetti pystyssä: ikkuna ja kela vasemmalla, keltamusta tyyppikaista ja oikealla nimilappu (esikuva JVC EHG 30).
static func _vhsc_osa(m: Muoto, vari: Color) -> void:
	var k := VHSC
	var kelta := Pikku._maali(Color(0.72, 0.58, 0.18), 0.6)
	Pikku.laatta(m, 0, k.y / 2.0, Vector2(k.x, k.y), k.z, k.z, Pikku._maali(Color(0.055, 0.062, 0.078), 0.45), 0.0026, 0.0009)
	Pikku.laatta(m, 0, 0.0535, Vector2(k.x - 0.006, 0.0009), k.z + 0.0005, 0.0010, _musta(0.9), 0.0003, 0.0001)
	Pikku.laatta(m, -0.0300, 0.0290, Vector2(0.0215, 0.0345), k.z + 0.0003, 0.0008, Pikku._maali(Color(0.05, 0.036, 0.032), 0.06), 0.0035, 0.0002)
	_kela(m, Vector3(-0.0275, 0.0265, k.z + 0.0004), 0.0075, 0.0100)
	Pikku.laatta(m, -0.0100, 0.0290, Vector2(0.0175, 0.0345), k.z + 0.0004, 0.0008, _musta(0.5), 0.0012, 0.0002)
	Pikku.tasoteksti(m, "30", 0.0070, Vector3(-0.0110, 0.0255, k.z + 0.0006), kelta)
	Pikku.tasoteksti(m, "KOMPAKTI", 0.0021, Vector3(-0.0100, 0.0175, k.z + 0.0006), kelta)
	Pikku.laatta(m, 0.0215, 0.0290, Vector2(0.0420, 0.0360), k.z + 0.0004, 0.0008, Pikku._maali(Color(0.90, 0.90, 0.89), 0.75), 0.0012, 0.0002)
	Pikku.laatta(m, 0.0215, 0.0420, Vector2(0.0420, 0.0100), k.z + 0.0005, 0.0008, Pikku._maali(vari, 0.7), 0.0012, 0.0002)
	Pikku.tasoteksti(m, "VIDEO", 0.0042, Vector3(0.0120, 0.0420, k.z + 0.0007), Pikku._maali(Color(0.94, 0.94, 0.93), 0.7))
	for i in 3:
		Pikku.laatta(m, 0.0215, 0.0320 - i * 0.0065, Vector2(0.0370, 0.0005), k.z + 0.0009, 0.0008, Pikku._maali(Color(0.30, 0.30, 0.36), 0.8), 0.0001, 0.0001)
	Pikku.laatta(m, -0.0350, 0.0045, Vector2(0.0060, 0.0040), k.z + 0.0004, 0.0010, Pikku._maali(Color(0.05, 0.42, 0.14), 0.5), 0.0008, 0.0002)  # tallennuksen esto


const ELOKUVAT := [["KORPISODAN SANKARIT", Color(0.42, 0.07, 0.06), Color(0.86, 0.66, 0.20)], ["TUKKIJÄTKÄN MORSIAN", Color(0.10, 0.30, 0.16), Color(0.90, 0.86, 0.70)],
	["YÖJUNA KONTIOMÄELLE", Color(0.06, 0.09, 0.24), Color(0.82, 0.84, 0.90)], ["KARATE KAINUUSSA 2", Color(0.80, 0.42, 0.06), Color(0.10, 0.07, 0.06)],
	["UITTOMIEHEN KOSTO", Color(0.10, 0.10, 0.11), Color(0.78, 0.13, 0.10)], ["LEMPEÄ OULUJÄRVI", Color(0.12, 0.44, 0.52), Color(0.95, 0.92, 0.80)]]


## Elokuvakasetti pahvikotelossa (keksityt nimet), pystyssä: kansikuva +Z, selkä alareunassa y = 0 (näkyy pinossa asiakkaalle).
static func _elokuva(m: Muoto, i: int) -> void:
	var e: Array = ELOKUVAT[i % ELOKUVAT.size()]
	var w := 0.192
	var h := 0.107
	var d := 0.028
	var pohja := Pikku._maali(e[1], 0.55)
	var kirjain := Pikku._maali(e[2], 0.6)
	Pikku.laatta(m, 0, h / 2.0, Vector2(w, h), d, d, pohja, 0.0012, 0.0006)
	# Kansi: taivasraita, kiekko (aurinko tai kuu) ja mäki, otsikko päällä.
	Pikku.laatta(m, 0, 0.040, Vector2(w - 0.010, 0.060), d + 0.0002, 0.0005, Pikku._maali((e[1] as Color).lightened(0.18), 0.55), 0.001, 0.0001)
	m.sorvi(Vector3(0.045, 0.045, d + 0.0002), Vector3.BACK, [Vector2(0, 0), Vector2(0.018, 0), Vector2(0.018, 0.0003), Vector2(0, 0.0003)], kirjain, 28)
	var maki := []
	for k in 13:
		var x := lerpf(-0.090, 0.090, k / 12.0)
		maki.append(Vector2(x, 0.026 + 0.010 * sin(x * 38.0 + i * 1.7) + 0.004 * sin(x * 90.0)))
	var piiri := PackedVector3Array([Vector3(0.090, 0.011, d + 0.0007), Vector3(-0.090, 0.011, d + 0.0007)])
	for q: Vector2 in maki:
		piiri.append(Vector3(q.x, q.y, d + 0.0007))
	m.kansi(piiri, Vector3.BACK, Pikku._maali((e[1] as Color).darkened(0.45), 0.6))
	Pikku.tasoteksti(m, e[0], 0.0095, Vector3(0, 0.086, d + 0.0004), kirjain)
	# Selkä: otsikko alareunan pinnassa (-Y), lukusuunta +X.
	Pikku.tasoteksti(m, e[0], minf(0.0095, 0.165 / (e[0] as String).length()), Vector3(-0.012, -0.0003, d / 2.0), kirjain, Vector3.RIGHT, Vector3.BACK)
	Pikku.tasoteksti(m, "VHS", 0.0060, Vector3(0.083, -0.0003, d / 2.0), kirjain, Vector3.RIGHT, Vector3.BACK)


## Elokuvapino lappeellaan, selät asiakkaaseen (+Z). kpl kasettia, siemen kiertää nimiä.
static func elokuvapino(kpl := 5, siemen := 0) -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "koju_elokuvat%d/%d" % [kpl, siemen], func(m: Muoto) -> void:
		for i in kpl:
			var o := m.tf
			m.tf = o * Transform3D(Basis(Vector3.UP, 0.05 * sin(i * 2.3 + siemen)), Vector3(0.006 * sin(i * 4.1 + siemen), i * 0.0287, 0.004 * cos(i * 3.0)))
			var o2 := _lappeelleen(m, Vector3(0, 0, 0.0535))
			_elokuva(m, i + siemen)
			m.tf = o2
			m.tf = o)
	return n


## Elokuvat pystyssä rivissä kansi asiakkaaseen, nojaa vähän taaksepäin.
static func elokuva(i: int) -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "koju_elokuva%d" % i, func(m: Muoto) -> void:
		m.tf = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-9.0)), Vector3(0, 0.0045, 0))
		_elokuva(m, i)
		m.tf = Transform3D.IDENTITY)
	return n


## Tyhjä VHS-kasetti lappeellaan.
static func vhs(vari := Color(0.12, 0.22, 0.55), teksti := "E-180") -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "koju_vhs%s%s" % [vari.to_html(), teksti], func(m: Muoto) -> void:
		var o := _lappeelleen(m, Vector3(0, 0, VHS.y / 2.0))
		_vhs_osa(m, vari, teksti)
		m.tf = o)
	return n


## VHS-C-kasetteja lappeellaan: kpl päällekkäin hieman vinossa.
static func vhsc(kpl := 1, vari := Color(0.17, 0.25, 0.52)) -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "koju_vhsc%d%s" % [kpl, vari.to_html()], func(m: Muoto) -> void:
		for i in kpl:
			var o := m.tf
			m.tf = o * Transform3D(Basis(Vector3.UP, 0.16 * sin(i * 2.1 + 0.6)), Vector3(0, i * (VHSC.z + 0.0012), 0))
			var o2 := _lappeelleen(m, Vector3(0, 0, VHSC.y / 2.0))
			_vhsc_osa(m, vari if i % 2 == 0 else Color(0.62, 0.10, 0.12))
			m.tf = o2
			m.tf = o)
	return n


## Kameran peltiteline tankoon (sama kuin mopo.gd set_kamera): taitettu 3 mm:n pelti, kiinnitysreiät ja kaksi letkunkiristintä.
static func peltiteline() -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "koju_peltiteline", func(m: Muoto) -> void:
		var pelti := Pikku._metalli(Color(0.60, 0.61, 0.63), 0.42)
		var reika := _musta(0.9)
		# Sivukuva (z, y): vaakalevy maassa ja ylös taitettu korva takana.
		m.levy(Muoto.pyorista([[Vector2(0.080, 0.0), 0.0008], [Vector2(0.080, 0.003), 0.0008], [Vector2(-0.077, 0.003), 0.0008], [Vector2(-0.077, 0.058), 0.0008], [Vector2(-0.080, 0.058), 0.0008], [Vector2(-0.080, 0.0), 0.0025]], 0.001, 3), 0.026, 0.0005, pelti)
		for z: float in [-0.045, 0.0, 0.050]:
			m.kansi(Muoto.soikio(Vector3(0, 0.0032, z), Vector3(0.0034, 0, 0), Vector3(0, 0, 0.0034 if z != 0.0 else 0.012), 18), Vector3.UP, reika)
		for x: float in [-0.013, 0.013]:
			m.kansi(Muoto.soikio(Vector3(x, 0.040, -0.0768), Vector3(0.0034, 0, 0), Vector3(0, 0.0034, 0), 18), Vector3.BACK, reika)
		for s: float in [-1.0, 1.0]:  # letkunkiristimet vieressä
			var c := Vector3(0.062, 0, s * 0.032)
			m.sorvi(c, Vector3.UP, [Vector2(0.0168, 0), Vector2(0.0174, 0), Vector2(0.0174, 0.0090), Vector2(0.0168, 0.0090), Vector2(0.0168, 0)], Pikku._metalli(Color(0.74, 0.75, 0.77), 0.3), 28)
			m.tanko(c + Vector3(0.012, 0.0045, 0.0170), c + Vector3(-0.012, 0.0045, 0.0190), 0.0036, Pikku._metalli(Color(0.62, 0.63, 0.65), 0.35), -1.0, 8))
	return n


# --- Kankaat -----------------------------------------------------------------------------------------------------------------

## Pöytäliina: kansi pöydän päällä (yläpinta y = kork + 0,004) ja laskoksilla roikkuva helma lasku verran, kulmissa pidempi.
static func liina(lev: float, syv: float, kork: float, lasku: float, vari: Color, reuna: Color) -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "koju_liina%.2f/%.2f/%.2f/%.2f/%s" % [lev, syv, kork, lasku, vari.to_html()], func(m: Muoto) -> void:
		# Kehän pisteet: [paikka, ulkonormaali, kulmaisuus, matka].
		var keha := []
		var r := 0.012
		var a := Vector2(lev / 2.0 - r, syv / 2.0 - r)
		var kulmat := [Vector2(a.x, a.y), Vector2(-a.x, a.y), Vector2(-a.x, -a.y), Vector2(a.x, -a.y)]
		var s := 0.0
		for k in 4:
			for i in 13:
				var kul := PI / 2.0 * (k + i / 12.0)
				var d := Vector2(cos(kul), sin(kul))
				keha.append([kulmat[k] + d * r, d, 1.0 - 0.30 * absf(i - 6.0) / 6.0, s])  # helma laskeutuu kulmassa kärkeen
			var q0: Vector2 = kulmat[k]
			var q1: Vector2 = kulmat[(k + 1) % 4]
			var pit := q0.distance_to(q1)
			var d2 := Vector2(cos(PI / 2.0 * (k + 1)), sin(PI / 2.0 * (k + 1)))
			var kpl := int(pit / 0.018)
			for i in range(1, kpl):
				var u := float(i) / kpl
				var lahin := minf(u, 1.0 - u) * pit
				keha.append([q0.lerp(q1, u) + d2 * r, d2, 0.70 * exp(-lahin / 0.055), s + u * pit])
			s += pit
		var kangas := Pikku._kaksipuolinen(vari, 0.9)
		var nauha := Pikku._kaksipuolinen(reuna, 0.9)
		var rengas := func(t: float) -> PackedVector3Array:
			var out := PackedVector3Array()
			for q: Array in keha:
				var c: float = q[2]
				var w: float = q[3]
				var laskos := sin(w * 34.0 + 1.6 * sin(w * 7.3)) * 0.011 + sin(w * 61.0 + 2.0) * 0.003
				var ulos := 0.004 + t * (0.016 + 0.040 * c) + smoothstep(0.0, 0.7, t) * laskos * (1.0 - 0.8 * c)
				var p: Vector2 = q[0] + q[1] * ulos
				out.append(Vector3(p.x, kork + 0.004 - t * lasku * (1.0 + 0.24 * c), p.y))
			return out
		var sisa := PackedVector3Array()
		for q: Array in keha:
			var p: Vector2 = q[0] - q[1] * 0.004
			sisa.append(Vector3(p.x, kork + 0.004, p.y))
		m.kansi(sisa, Vector3.UP, kangas)
		var rr := [sisa]
		for t: float in [0.0, 0.03, 0.12, 0.28, 0.46, 0.64, 0.80]:
			var g: PackedVector3Array = rengas.call(t)
			if t == 0.0:
				for i in g.size():
					g[i].y -= 0.0015
			rr.append(g)
		m.hila(rr, kangas, false, 70.0)
		m.hila([rengas.call(0.80), rengas.call(0.90)], nauha, false, 70.0)
		m.hila([rengas.call(0.90), rengas.call(1.0)], kangas, false, 70.0))
	return n


## Kojun etuhelma: laskostettu kangas roikkuu yläreunasta (y = 0) alas, pinta z = 0:n molemmin puolin (enintään 2 cm).
static func helma(lev: float, kork: float, vari: Color) -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "koju_helma%.2f/%.2f/%s" % [lev, kork, vari.to_html()], func(m: Muoto) -> void:
		var g := []
		var nx := int(lev / 0.014)
		for i in nx + 1:
			var x := (float(i) / nx - 0.5) * lev
			var rivi := PackedVector3Array()
			for j in 9:
				var v := j / 8.0
				var laskos := (0.35 + 0.65 * v) * (0.013 * sin(x * 42.0 + 1.3 * sin(x * 6.0)) + 0.004 * sin(x * 77.0 + 1.0))
				rivi.append(Vector3(x, -v * kork * (1.0 + 0.008 * sin(x * 21.0)), laskos))
			g.append(rivi)
		m.avoin(g, Pikku._kaksipuolinen(vari, 0.9), Vector3.BACK, 70.0)
		m.tanko(Vector3(-lev / 2.0, 0.0, 0), Vector3(lev / 2.0, 0.0, 0), 0.006, Pikku._maali(vari.darkened(0.3), 0.9), -1.0, 8))  # yläreunan kuja
	return n


# --- Kirppiksen tavarat -----------------------------------------------------------------------------------------------------

## Pilottilasit pöydällä sangat auki, linssit asiakkaaseen (sama muoto kuin hahmon lasit looks.gd add_pilotit).
static func pilottilasit() -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "koju_pilotit", func(m: Muoto) -> void:
		var kulta := Pikku._metalli(Color(0.85, 0.66, 0.28), 0.2)
		var lasi := Pikku._maali(Color(0.035, 0.040, 0.042), 0.05)
		var muovi := Pikku._maali(Color(0.10, 0.06, 0.04), 0.3)
		var cy := 0.0265
		var reuna := func(s: float, t: float) -> Vector3:
			var lx := 0.0285 * cos(t)
			var sy := sin(t)
			var ly := 0.0185 * pow(sy, 0.7) if sy > 0.0 else -0.0235 * pow(-sy, 0.85) * (0.8 + 0.28 * cos(t))
			return Vector3(s * (0.0345 + lx), cy + ly, -1.5 * (lx * lx + ly * ly) - 0.14 * maxf(lx, 0.0))
		for s: float in [-1.0, 1.0]:
			var kesk := Vector3(s * 0.0345, cy, 0.0006)
			var g := []
			for f: float in [0.02, 0.5, 1.0]:
				var q := PackedVector3Array()
				for i in 36:
					q.append(kesk.lerp(reuna.call(s, TAU * i / 36.0), f))
				g.append(q)
			m.hila(g, Pikku._kaksipuolinen(Color(0.035, 0.040, 0.042), 0.08), false, 60.0)
			m.kansi(g[0], Vector3.BACK, lasi)
			var keha := []
			for i in 36:
				keha.append(reuna.call(s, TAU * i / 36.0))
			m.putki(keha, 0.0010, kulta, 6, 1, true)
			var ylos: Vector3 = reuna.call(s, deg_to_rad(28.0))
			var sarana := ylos + Vector3(s * 0.006, 0.001, -0.004)
			m.putki([ylos, sarana], 0.0014, kulta, 6, 1)
			m.putki([sarana, sarana + Vector3(-s * 0.002, -0.001, -0.050), sarana + Vector3(-s * 0.005, -0.004, -0.090)], 0.0009, kulta, 6, 3)
			m.putki([sarana + Vector3(-s * 0.005, -0.004, -0.088), sarana + Vector3(-s * 0.007, -0.013, -0.108), Vector3(sarana.x - s * 0.009, 0.0024, sarana.z - 0.124)], 0.0021, muovi, 8, 4)
			m.tanko(Vector3(s * 0.0090, cy - 0.004, -0.0045), Vector3(s * 0.0105, cy - 0.013, -0.0060), 0.0026, Pikku._maali(Color(0.80, 0.78, 0.70), 0.2), -1.0, 8)  # nenätyynyt
		var a1: Vector3 = reuna.call(-1.0, deg_to_rad(112.0))
		var a2: Vector3 = reuna.call(1.0, deg_to_rad(112.0))
		m.tanko(a1, a2, 0.0010, kulta, -1.0, 6)
		var b1: Vector3 = reuna.call(-1.0, deg_to_rad(165.0))
		var b2: Vector3 = reuna.call(1.0, deg_to_rad(165.0))
		m.putki([b1, (b1 + b2) / 2.0 + Vector3(0, 0.0035, 0.001), b2], 0.0010, kulta, 6, 5))
	return n


## Tekoviikset pahvikortilla: kortti nojaa takatukeen (35° pystystä), viikset karvoina ja hinta tussilla.
static func viiksikortti() -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "koju_viikset", func(m: Muoto) -> void:
		var pahvi := Pikku._maali(Color(0.86, 0.82, 0.70), 0.85)
		var pun := Pikku._maali(Color(0.66, 0.10, 0.08), 0.8)
		var tuki := Vector3(0, 0.0, 0)
		var kal := Basis(Vector3.RIGHT, deg_to_rad(-32.0))
		_puu(m, Vector3(0, 0.086, -0.0555), Vector3(0, 0.001, -0.090), Vector2(0.040, 0.0012), pahvi, Vector3.RIGHT)  # takatuki
		m.tf = Transform3D(kal, tuki)
		Pikku.laatta(m, 0, 0.060, Vector2(0.095, 0.120), 0.0008, 0.0014, pahvi, 0.004, 0.0002)
		Pikku.laatta(m, 0, 0.105, Vector2(0.095, 0.028), 0.0010, 0.0008, pun, 0.004, 0.0001)
		Pikku.tasoteksti(m, "HERRAN VIIKSET", 0.0072, Vector3(0, 0.105, 0.0012), Pikku._maali(Color(0.95, 0.92, 0.82), 0.8))
		Pikku.tasoteksti(m, "10,-", 0.0130, Vector3(0.020, 0.018, 0.0012), Pikku._maali(Color(0.05, 0.05, 0.06), 0.9))
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var karvat := [Pikku._maali(Color(0.075, 0.045, 0.028), 0.55), Pikku._maali(Color(0.12, 0.075, 0.045), 0.5), Pikku._maali(Color(0.045, 0.028, 0.02), 0.6)]
		for s: float in [-1.0, 1.0]:
			# Tyvi keskellä; karvat kaartuvat ulos ja alas, kärki kohoaa hieman (tuuhea viikset).
			for k in 120:
				var u := rng.randf()
				var v := rng.randf_range(-1.0, 1.0)
				var a := Vector3(s * lerpf(0.0008, 0.020, u), 0.062 + v * 0.0050 * (1.0 - 0.3 * u), 0.0022 + 0.0030 * (1.0 - v * v))
				var pit := lerpf(0.0150, 0.0105, u)
				var b := a + Vector3(s * pit * 0.62, -pit * 0.42 + v * 0.0012, 0.0016)
				var c := a + Vector3(s * pit * 1.25, -pit * 0.62 + v * 0.0020 + 0.0012 * u, -0.0006)
				c.z = maxf(c.z, 0.0016)
				m.putki([a, b, c], func(t: float) -> float: return lerpf(0.0011, 0.0003, t * t), karvat[k % 3], 5, 2)
		m.tf = Transform3D.IDENTITY)
	return n


## Viikattu huppari: vartalo kahteen kertaan taitettuna, huppu päällä takareunassa, nyörit ja pussitasku. 0,34 x 0,30 m.
static func huppari(vari := Color(0.17, 0.22, 0.17)) -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "koju_huppari%s" % vari.to_html(), func(m: Muoto) -> void:
		var kangas := Pikku._maali(vari, 0.95)
		var resori := Pikku._maali(vari.darkened(0.25), 0.95)
		var taso := func(c: Vector3, a: Vector2, eks: float, aalto: float, vaihe: float) -> PackedVector3Array:
			var r := Muoto.soikio(c, Vector3(a.x, 0, 0), Vector3(0, 0, -a.y), 56, eks)
			for i in r.size():
				var d := (r[i] - c).normalized()
				r[i] += Vector3(d.x, 0, d.z) * aalto * sin(i * 0.9 + vaihe) + Vector3(0, aalto * 0.8 * sin(i * 0.55 + vaihe * 2.0), 0)
			return r
		# Kaksi taitosta päällekkäin: pyöreät reunat ja rako välissä.
		for k in 2:
			var y0 := 0.0012 + k * 0.026
			var ko := Vector2(0.170 - k * 0.004, 0.148 - k * 0.003)
			var r := []
			for q: Array in [[0.0, 0.955], [0.0035, 0.985], [0.012, 1.0], [0.0205, 0.990], [0.0265, 0.955], [0.0290, 0.86], [0.0300, 0.60], [0.0302, 0.2]]:
				var g: PackedVector3Array = taso.call(Vector3(0.002 * k, y0 + q[0], 0.002 * k), ko * float(q[1]), 6.0, 0.0012 if q[0] > 0.002 and q[1] > 0.5 else 0.0, k * 1.9)
				g.reverse()
				r.append(g)
			m.loft(r, kangas, true, 60.0)
		# Vyötärön resori etureunassa ja hihansuut sivuilla alimman taitoksen välissä.
		for i in 40:
			var x := lerpf(-0.128, 0.128, i / 39.0)
			m.tanko(Vector3(x, 0.0135, 0.1455), Vector3(x, 0.0215, 0.1475), 0.0026, resori, -1.0, 5)
		# Huppu: litistetty pussi, jonka suu aukeaa eteen; reunassa paksu kuja.
		var y1 := 0.0560
		var h := []
		for q: Array in [[0.0, 0.92], [0.006, 1.0], [0.014, 0.98], [0.021, 0.86], [0.0245, 0.60], [0.0255, 0.25]]:
			var g: PackedVector3Array = taso.call(Vector3(0, y1 + q[0], -0.066), Vector2(0.118, 0.080) * float(q[1]), 2.7, 0.0015 if q[1] > 0.5 else 0.0, 0.7)
			g.reverse()
			h.append(g)
		m.loft(h, kangas, true, 60.0)
		var suu := [Vector3(-0.092, y1 + 0.006, -0.040), Vector3(-0.070, y1 + 0.013, 0.004), Vector3(-0.030, y1 + 0.012, 0.028), Vector3(0.0, y1 + 0.008, 0.036), Vector3(0.030, y1 + 0.012, 0.028), Vector3(0.070, y1 + 0.013, 0.004), Vector3(0.092, y1 + 0.006, -0.040)]
		m.putki(suu, 0.0085, kangas, 10, 5)
		for s: float in [-1.0, 1.0]:  # hupun keskikaitaleen saumat suulta niskaan
			m.putki([Vector3(s * 0.036, y1 + 0.0205, 0.004), Vector3(s * 0.038, y1 + 0.0240, -0.024), Vector3(s * 0.037, y1 + 0.0252, -0.060), Vector3(s * 0.034, y1 + 0.0235, -0.104), Vector3(s * 0.030, y1 + 0.0130, -0.140)], 0.0016, resori, 6, 5)
		# Nyörit: ulos kujan reiästä rinnalle, metallipäät.
		var nyori := Pikku._maali(Color(0.80, 0.79, 0.74), 0.9)
		for s: float in [-1.0, 1.0]:
			var p := [Vector3(s * 0.034, y1 + 0.014, 0.034), Vector3(s * 0.036, y1 + 0.0035, 0.046), Vector3(s * 0.030, y1 + 0.0025, 0.075), Vector3(s * 0.042, y1 + 0.0025, 0.100 + 0.010 * s)]
			m.putki(p, 0.0021, nyori, 7, 5)
			m.tanko(p[3], p[3] + Vector3(s * 0.004, 0, 0.012), 0.0024, Pikku._metalli(Color(0.72, 0.73, 0.75), 0.3), -1.0, 8)
		# Pussitaskun yläreuna ja saumat etuosassa.
		for q: Array in [[Vector3(-0.060, y1 + 0.0012, 0.080), Vector3(0.060, y1 + 0.0012, 0.080)], [Vector3(-0.060, y1 + 0.0012, 0.080), Vector3(-0.092, y1 + 0.0004, 0.122)], [Vector3(0.060, y1 + 0.0012, 0.080), Vector3(0.092, y1 + 0.0004, 0.122)]]:
			m.tanko(q[0], q[1], 0.0016, resori, -1.0, 6))
	return n


## Levylaatikko: pahvinen banaanilaatikko, jossa LP-levyjä pystyssä. Etummaisen kansi näkyy (keksitty yhtye).
static func levylaatikko() -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "koju_levyt", func(m: Muoto) -> void:
		var pahvi := Pikku._maali(Color(0.62, 0.47, 0.30), 0.95)
		var sisus := Pikku._maali(Color(0.50, 0.37, 0.23), 0.95)
		var w := 0.350
		var d := 0.260
		var h := 0.200
		_pala(m, Vector3(0, 0.003, 0), Vector3(w, 0.006, d), sisus)
		for s: float in [-1.0, 1.0]:
			_pala(m, Vector3(0, h / 2.0, s * (d / 2.0 - 0.0025)), Vector3(w, h, 0.005), pahvi)
			_pala(m, Vector3(s * (w / 2.0 - 0.0025), h / 2.0, 0), Vector3(0.005, h, d - 0.010), pahvi)
			m.kansi(Muoto.soikio(Vector3(s * (w / 2.0 + 0.0003), h * 0.74, 0), Vector3(0, 0, 0.042), Vector3(0, 0.013, 0), 24, 3.0), Vector3(s, 0, 0), _musta(0.95))  # kantoreikä
		var sini := Pikku._maali(Color(0.10, 0.20, 0.48), 0.9)
		Pikku.laatta(m, 0, 0.150, Vector2(w - 0.030, 0.020), d / 2.0 + 0.0004, 0.0008, sini, 0.002, 0.0001)
		Pikku.tasoteksti(m, "KAINUUN HEDELMÄ", 0.023, Vector3(0, 0.095, d / 2.0 + 0.0006), sini)
		Pikku.tasoteksti(m, "LP-LEVYT 5,-", 0.019, Vector3(0.004, 0.040, d / 2.0 + 0.0008), Pikku._maali(Color(0.03, 0.03, 0.035), 0.9))
		var varit := [Color(0.62, 0.14, 0.12), Color(0.14, 0.24, 0.46), Color(0.82, 0.72, 0.42), Color(0.10, 0.10, 0.12), Color(0.24, 0.42, 0.28), Color(0.86, 0.84, 0.78), Color(0.74, 0.40, 0.14), Color(0.36, 0.20, 0.42)]
		var o := m.tf
		for i in 26:
			var z := d / 2.0 - 0.026 - i * 0.0069
			var kal := deg_to_rad(-9.0 - 3.0 * sin(i * 1.7))
			m.tf = o * Transform3D(Basis(Vector3.RIGHT, kal), Vector3(0.006 * sin(i * 2.9), 0.0065, z))
			var c: Color = varit[(i * 5 + i / 3) % 8]
			_pala(m, Vector3(0, LP / 2.0 + 0.002 * sin(i * 5.3) + 0.002, 0), Vector3(LP, LP, 0.0034), Pikku._maali(c, 0.6))
			if i == 0:
				var f := 0.0017 + 0.0004
				var y0 := 0.0
				Pikku.laatta(m, 0, 0.168, Vector2(LP - 0.012, 0.280), f + 0.0002, 0.0006, Pikku._maali(Color(0.90, 0.58, 0.20), 0.6), 0.001, 0.0001)
				m.sorvi(Vector3(0.055, 0.215, f + 0.0002), Vector3.BACK, [Vector2(0, 0), Vector2(0.044, 0), Vector2(0.044, 0.0004), Vector2(0, 0.0004)], Pikku._maali(Color(0.95, 0.88, 0.62), 0.6), 36)
				Pikku.laatta(m, 0, 0.110, Vector2(LP - 0.012, 0.160), f + 0.0008, 0.0006, Pikku._maali(Color(0.40, 0.09, 0.10), 0.6), 0.001, 0.0001)
				Pikku.tasoteksti(m, "TANSSIORKESTERI KAJAVA", 0.0150, Vector3(0, 0.288, f + 0.0006), Pikku._maali(Color(0.28, 0.05, 0.06), 0.6))
		m.tf = o)
	return n


# --- Oman pöydän tavarat ----------------------------------------------------------------------------------------------------

## Autoradio (DIN 178 x 50): peltirunko, musta etulevy, kasettiluukku, viisi asemanappia ja takana johdot.
## laji 0 = kaksi nuppia ja viisariasteikko (80-luku), 1 = vihreä numeronäyttö, 2 = ulos vedettävä kahvalla (hopeinen etulevy).
static func autoradio(laji := 0) -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "koju_autoradio%d" % laji, func(m: Muoto) -> void:
		var pelti := Pikku._metalli(Color(0.66, 0.67, 0.68), 0.45)
		var etu := _musta(0.38) if laji != 2 else Pikku._metalli(Color(0.50, 0.51, 0.53), 0.4)
		var vaal := Pikku._maali(Color(0.82, 0.83, 0.82), 0.5)
		var nappi := Pikku._maali(Color(0.13, 0.13, 0.14), 0.4) if laji != 2 else _musta(0.4)
		var y := 0.0275
		_pala(m, Vector3(0, y, -0.001), Vector3(0.178, 0.050, 0.140), pelti)
		for x: float in [-0.055, 0.0, 0.055]:  # kannen jäähdytysraot
			for k in 4:
				_pala(m, Vector3(x, y + 0.0251, -0.040 + k * 0.012), Vector3(0.034, 0.0006, 0.0032), _musta(0.9))
		var zf := 0.080
		Pikku.laatta(m, 0, y, Vector2(0.188, 0.055), zf, 0.012, etu, 0.003, 0.0015)
		# Kasettiluukku keskellä ylhäällä.
		Pikku.laatta(m, 0.004, y + 0.0105, Vector2(0.104, 0.0185), zf + 0.0004, 0.001, _musta(0.75), 0.0015, 0.0003)
		Pikku.laatta(m, 0.004, y + 0.0105, Vector2(0.100, 0.0135), zf + 0.0010, 0.001, Pikku._maali(Color(0.065, 0.065, 0.07), 0.3), 0.001, 0.0003)
		Pikku.tasoteksti(m, "AUTOSTEREO", 0.0030, Vector3(0.004, y + 0.0105, zf + 0.0012), vaal)
		if laji == 0:
			Pikku.laatta(m, 0.004, y - 0.0065, Vector2(0.100, 0.0110), zf + 0.0006, 0.001, Pikku._maali(Color(0.72, 0.66, 0.46), 0.3), 0.001, 0.0002)
			for k in 21:
				_pala(m, Vector3(-0.042 + k * 0.0046, y - (0.0045 if k % 5 == 0 else 0.0037), zf + 0.0008), Vector3(0.0004, 0.0042 if k % 5 == 0 else 0.0022, 0.0003), _musta(0.8))
			_pala(m, Vector3(0.018, y - 0.0065, zf + 0.0010), Vector3(0.0009, 0.0100, 0.0006), Pikku._maali(Color(0.80, 0.08, 0.05), 0.4))
			Pikku.tasoteksti(m, "88  92  96  100  104", 0.0026, Vector3(0.004, y - 0.0098, zf + 0.0008), _musta(0.8))
		else:
			Pikku.laatta(m, -0.020, y - 0.0065, Vector2(0.052, 0.0115), zf + 0.0006, 0.001, Pikku._maali(Color(0.05, 0.085, 0.06) if laji == 1 else Color(0.10, 0.06, 0.02), 0.12), 0.001, 0.0002)
			Pikku.tasoteksti(m, "98.6", 0.0068, Vector3(-0.016, y - 0.0065, zf + 0.0008), Pikku._maali(Color(0.30, 0.95, 0.45) if laji == 1 else Color(1.0, 0.60, 0.15), 0.3))
			for k in 2:
				Pikku.laatta(m, 0.020 + k * 0.018, y - 0.0065, Vector2(0.015, 0.0090), zf + 0.0018, 0.002, nappi, 0.001, 0.0005)
		for k in 5:
			Pikku.laatta(m, -0.036 + k * 0.020, y - 0.0195, Vector2(0.0175, 0.0068), zf + 0.0020, 0.0025, nappi, 0.0010, 0.0006)
			Pikku.tasoteksti(m, str(k + 1), 0.0028, Vector3(-0.036 + k * 0.020, y - 0.0195, zf + 0.0021), vaal)
		for s: float in [-1.0, 1.0]:
			if laji == 2 and s > 0.0:
				continue
			var c := Vector3(s * 0.072, y + 0.001, zf)
			m.sorvi(c, Vector3.BACK, [Vector2(0, 0), Vector2(0.0125, 0), Vector2(0.0125, 0.004), Vector2(0.0110, 0.005), Vector2(0.0092, 0.005), Vector2(0.0088, 0.0150), Vector2(0.0078, 0.0160), Vector2(0, 0.0160)], nappi, 26)
			m.sorvi(c, Vector3.BACK, [Vector2(0.0128, 0), Vector2(0.0134, 0), Vector2(0.0134, 0.0012), Vector2(0.0128, 0.0012)], Pikku._metalli(Color(0.75, 0.76, 0.78), 0.25), 26)
			_pala(m, c + Vector3(0, 0.0050, 0.0162), Vector3(0.0008, 0.0056, 0.0005), vaal)
		if laji == 2:
			m.putki([Vector3(0.052, y - 0.018, zf + 0.001), Vector3(0.055, y - 0.018, zf + 0.020), Vector3(0.087, y - 0.018, zf + 0.020), Vector3(0.090, y - 0.018, zf + 0.001)], 0.0028, _musta(0.5), 8, 3)
		# Johdot ja liitin takana.
		var varit := [Color(0.70, 0.08, 0.06), Color(0.05, 0.05, 0.05), Color(0.80, 0.68, 0.08), Color(0.10, 0.25, 0.60), Color(0.85, 0.85, 0.82), Color(0.15, 0.45, 0.18)]
		for k in 6:
			var x0 := -0.040 + k * 0.0042
			var p := [Vector3(x0, y - 0.006, -0.070), Vector3(x0 - 0.002, 0.012, -0.086), Vector3(x0 + 0.010 * sin(k * 1.9), 0.0022, -0.104), Vector3(x0 + 0.018 + 0.010 * sin(k * 2.3), 0.0018, -0.124 - 0.004 * (k % 3))]
			m.putki(p, 0.0011, Pikku._maali(varit[k], 0.5), 6, 4)
			m.tanko(p[3], p[3] + Vector3(0.003, 0, -0.006), 0.0005, Pikku._metalli(Color(0.80, 0.50, 0.25), 0.3), -1.0, 5)
		m.sorvi(Vector3(0.050, y, -0.071), Vector3.FORWARD, [Vector2(0, 0), Vector2(0.0065, 0), Vector2(0.0065, 0.012), Vector2(0.0050, 0.012), Vector2(0.0050, 0.003), Vector2(0, 0.003)], pelti, 18))  # antenniliitin
	return n


## C-kasetti pystyssä: ikkuna, kaksi napareikää, tarra ja alareunan levennys.
static func _kasetti_osa(m: Muoto, vari: Color) -> void:
	var k := KASETTI
	Pikku.laatta(m, 0, k.y / 2.0, Vector2(k.x, k.y), k.z, k.z, _musta(0.42), 0.0022, 0.0006)
	Pikku.laatta(m, 0, 0.0375, Vector2(0.090, 0.0430), k.z + 0.0003, 0.0008, Pikku._maali(Color(0.90, 0.88, 0.80), 0.7), 0.0025, 0.0002)
	Pikku.laatta(m, 0, 0.0330, Vector2(0.090, 0.0200), k.z + 0.0004, 0.0008, Pikku._maali(vari, 0.6), 0.0015, 0.0002)
	Pikku.laatta(m, 0, 0.0330, Vector2(0.0660, 0.0140), k.z + 0.0006, 0.0010, _musta(0.35), 0.0065, 0.0003)
	Pikku.laatta(m, 0, 0.0330, Vector2(0.0250, 0.0090), k.z + 0.0008, 0.0008, Pikku._maali(Color(0.10, 0.065, 0.05), 0.08), 0.001, 0.0002)
	for s: float in [-1.0, 1.0]:
		_kela(m, Vector3(s * 0.0213, 0.0330, k.z + 0.0007), 0.0052, 0.0056)
	for y: float in [0.0530, 0.0490]:
		Pikku.laatta(m, 0, y, Vector2(0.078, 0.0005), k.z + 0.0008, 0.0008, Pikku._maali(Color(0.40, 0.20, 0.20), 0.8), 0.0001, 0.0001)
	var o := m.tf
	m.tf = o * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, 0, k.z / 2.0))
	m.levy(Muoto.pyorista([Vector2(-0.034, 0.0), Vector2(0.034, 0.0), Vector2(0.031, 0.0125), Vector2(-0.031, 0.0125)], 0.001, 2), k.z / 2.0 + 0.0014, 0.0005, _musta(0.42))
	m.tf = o


const KASETTIVARIT := [Color(0.62, 0.10, 0.09), Color(0.10, 0.20, 0.50), Color(0.88, 0.86, 0.78), Color(0.11, 0.11, 0.12), Color(0.86, 0.62, 0.12), Color(0.14, 0.42, 0.26), Color(0.46, 0.18, 0.44)]


## Kasettikotelo lappeellaan: kirkas muovi, sisälehti kannessa ja selässä (+Z).
static func _kotelo(m: Muoto, c: Color) -> void:
	var k := KOTELO
	Pikku.laatta(m, 0, k.y / 2.0, Vector2(k.x, k.y), k.z, k.z, Pikku._maali(Color(0.30, 0.31, 0.33), 0.12), 0.0016, 0.0006)
	Pikku.laatta(m, 0, k.y / 2.0 - 0.0025, Vector2(k.x - 0.006, k.y - 0.009), k.z + 0.0002, 0.0006, Pikku._maali(c, 0.25), 0.0006, 0.0001)
	Pikku.laatta(m, 0, k.y * 0.60, Vector2(k.x - 0.026, 0.0100), k.z + 0.0004, 0.0006, Pikku._maali(Color(0.92, 0.90, 0.84), 0.3), 0.0006, 0.0001)
	_pala(m, Vector3(0, -0.0001, k.z / 2.0), Vector3(k.x - 0.006, 0.0006, k.z - 0.0045), Pikku._maali(Color(0.90, 0.89, 0.83), 0.3))
	_pala(m, Vector3(-0.034, -0.0003, k.z / 2.0), Vector3(0.026, 0.0006, k.z - 0.0045), Pikku._maali(c, 0.3))
	_pala(m, Vector3(0.014, -0.0004, k.z / 2.0), Vector3(0.052, 0.0004, 0.0012), Pikku._maali(Color(0.20, 0.20, 0.30), 0.6))


## Kasettipino: kpl koteloa lappeellaan selät asiakkaaseen, ja päällä haluttaessa kasetti ilman koteloa.
static func kasettipino(kpl := 5, siemen := 0, irto := true) -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "koju_kasetit%d/%d/%s" % [kpl, siemen, irto], func(m: Muoto) -> void:
		var o := m.tf
		for i in kpl:
			m.tf = o * Transform3D(Basis(Vector3.UP, 0.07 * sin(i * 2.6 + siemen)), Vector3(0.004 * sin(i * 3.7 + siemen), i * (KOTELO.z + 0.0012), 0))
			var o2 := _lappeelleen(m, Vector3(0, 0, KOTELO.y / 2.0))
			_kotelo(m, KASETTIVARIT[(i * 3 + siemen) % KASETTIVARIT.size()])
			m.tf = o2
		if irto:
			m.tf = o * Transform3D(Basis(Vector3.UP, 0.35), Vector3(0.004, kpl * (KOTELO.z + 0.0012) + 0.0016, 0.002))
			var o3 := _lappeelleen(m, Vector3(0, 0, KASETTI.y / 2.0))
			_kasetti_osa(m, KASETTIVARIT[(siemen + 1) % KASETTIVARIT.size()])
			m.tf = o3
		m.tf = o)
	return n


## Kasetit rivissä pahvilaatikossa, selät ylöspäin (kpl kappaletta x-suunnassa).
static func kasettilaatikko(kpl := 16, siemen := 0) -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "koju_kasettilaatikko%d/%d" % [kpl, siemen], func(m: Muoto) -> void:
		var pahvi := Pikku._maali(Color(0.64, 0.50, 0.33), 0.95)
		var vali := KOTELO.z + 0.0011
		var w := kpl * vali + 0.014
		var d := KOTELO.x + 0.016
		var h := 0.052
		_pala(m, Vector3(0, 0.002, 0), Vector3(w, 0.004, d), pahvi)
		for s: float in [-1.0, 1.0]:
			_pala(m, Vector3(0, h / 2.0, s * (d / 2.0 - 0.002)), Vector3(w, h, 0.004), pahvi)
			_pala(m, Vector3(s * (w / 2.0 - 0.002), h / 2.0, 0), Vector3(0.004, h, d - 0.008), pahvi)
		Pikku.tasoteksti(m, "KASETIT 3 KPL 10,-", minf(0.016, w * 0.055), Vector3(0, h * 0.5, d / 2.0 + 0.0004), Pikku._maali(Color(0.04, 0.04, 0.05), 0.9))
		var o := m.tf
		for i in kpl:
			var x := (i - (kpl - 1) / 2.0) * vali
			# Selkä (-Y) ylös: kotelon leveys z-suuntaan, kansi +X.
			m.tf = o * Transform3D(Basis(Vector3(0, 0, -1), Vector3(0, -1, 0), Vector3(-1, 0, 0)), Vector3(x + KOTELO.z / 2.0, 0.0755 + 0.0015 * sin(i * 4.7), 0.002 * sin(i * 2.2)))
			_kotelo(m, KASETTIVARIT[(i * 5 + i / 4 + siemen) % KASETTIVARIT.size()])
		m.tf = o)
	return n


## Television kaukosäädin: pyöreäreunainen musta kuori, numeronapit, punainen virtanappi ja punainen infrapunaikkuna päässä (-Z).
static func kaukosaadin() -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "koju_kaukosaadin", func(m: Muoto) -> void:
		var kuori := Pikku._maali(Color(0.060, 0.060, 0.066), 0.5)
		var r := []
		for q: Array in [[-0.0850, 0.80, 0.70], [-0.0835, 0.95, 0.92], [-0.0800, 1.0, 1.0], [0.0500, 0.98, 1.0], [0.0800, 0.95, 0.92], [0.0838, 0.88, 0.80], [0.0850, 0.74, 0.60]]:
			r.append(Muoto.soikio(Vector3(0, 0.0095, q[0]), Vector3(0.0255 * q[1], 0, 0), Vector3(0, 0.0095 * q[2], 0), 28, 5.0))
		m.loft(r, kuori, true, 35.0)
		var o := _lappeelleen(m, Vector3(0, 0.0190, 0))
		var vaal := Pikku._maali(Color(0.78, 0.78, 0.76), 0.6)
		var harmaa := Pikku._maali(Color(0.36, 0.37, 0.39), 0.6)
		Pikku.laatta(m, 0.0140, 0.0700, Vector2(0.0085, 0.0060), 0.0016, 0.003, Pikku._maali(Color(0.72, 0.07, 0.05), 0.45), 0.0015, 0.0006)
		for rivi in 4:
			for s in 3:
				if rivi == 3 and s != 1:
					continue
				var p := Vector2(-0.0140 + s * 0.0140, 0.0520 - rivi * 0.0120)
				Pikku.laatta(m, p.x, p.y, Vector2(0.0095, 0.0065), 0.0014, 0.003, harmaa, 0.0015, 0.0006)
				Pikku.tasoteksti(m, str((rivi * 3 + s + 1) if rivi < 3 else 0), 0.0032, Vector3(p.x, p.y, 0.0016), vaal)
		for s: float in [-1.0, 1.0]:  # ääni ja kanava
			for k in 2:
				Pikku.laatta(m, s * 0.0120, -0.0040 - k * 0.0095, Vector2(0.0135, 0.0075), 0.0016, 0.003, harmaa, 0.002, 0.0006)
				Pikku.tasoteksti(m, "+" if k == 0 else "-", 0.0045, Vector3(s * 0.0120, -0.0040 - k * 0.0095, 0.0018), vaal)
		for k in 4:  # teksti-TV:n värinapit
			Pikku.laatta(m, -0.0165 + k * 0.0110, -0.0300, Vector2(0.0080, 0.0045), 0.0013, 0.003, Pikku._maali([Color(0.70, 0.08, 0.06), Color(0.10, 0.48, 0.16), Color(0.82, 0.68, 0.08), Color(0.10, 0.22, 0.62)][k], 0.5), 0.0012, 0.0005)
		Pikku.tasoteksti(m, "TELE", 0.0050, Vector3(0, -0.0640, 0.0004), vaal)
		m.tf = o
		m.kansi(Muoto.soikio(Vector3(0, 0.0095, -0.0851), Vector3(0.0120, 0, 0), Vector3(0, 0.0042, 0), 20, 4.0), Vector3.FORWARD, Pikku._maali(Color(0.20, 0.02, 0.03), 0.08)))
	return n


## Pöytälamppu (ei pala): raskas jalka, taipuisa putkivarsi, emalipeltinen kupu, polttimo ja johto kiepillä jalan vieressä.
static func poytalamppu(vari := Color(0.72, 0.17, 0.10)) -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "koju_lamppu%s" % vari.to_html(), func(m: Muoto) -> void:
		var maali := Pikku._maali(vari, 0.25)
		var valko := Pikku._maali(Color(0.90, 0.89, 0.85), 0.3)
		var kromi := Pikku._metalli(Color(0.76, 0.77, 0.79), 0.2)
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(0.068, 0), Vector2(0.070, 0.004), Vector2(0.069, 0.012), Vector2(0.060, 0.020), Vector2(0.030, 0.028), Vector2(0.012, 0.032), Vector2(0.010, 0.040), Vector2(0, 0.040)], maali, 40)
		m.sorvi(Vector3(0.036, 0.0265, 0.030), Vector3.UP, [Vector2(0, -0.004), Vector2(0.0065, -0.004), Vector2(0.0065, 0.004), Vector2(0.005, 0.0055), Vector2(0, 0.0055)], _musta(0.4), 16)  # katkaisin
		var v := Muoto.kaari([Vector3(0, 0.036, 0), Vector3(0, 0.130, -0.006), Vector3(0, 0.230, -0.014), Vector3(0, 0.300, 0.004), Vector3(0, 0.328, 0.046), Vector3(0, 0.318, 0.078)], 14)
		var vali := v.size() - 1  # spiraaliputken renkaat
		m.putki(Array(v), func(t: float) -> float: return 0.0052 if int(roundf(t * vali)) % 2 == 0 else 0.0042, kromi, 10, 1)
		var a := v[-1]
		var d := Vector3(0, -0.80, 0.60).normalized()
		m.sorvi(a - d * 0.004, d, [Vector2(0, 0), Vector2(0.013, 0), Vector2(0.0165, 0.003), Vector2(0.0175, 0.040), Vector2(0.024, 0.050), Vector2(0.046, 0.072), Vector2(0.066, 0.112), Vector2(0.0675, 0.114),
			Vector2(0.0665, 0.1150), Vector2(0.0645, 0.1120)], maali, 40)
		_sisapinta(m, a - d * 0.004, d, [Vector2(0.0645, 0.1120), Vector2(0.0445, 0.0735), Vector2(0.0225, 0.052), Vector2(0.0002, 0.050)], valko, 40)
		m.sorvi(a - d * 0.004, d, [Vector2(0, 0.050), Vector2(0.013, 0.050), Vector2(0.013, 0.058), Vector2(0.021, 0.074), Vector2(0.0235, 0.086), Vector2(0.018, 0.099), Vector2(0.008, 0.106), Vector2(0, 0.107)], Pikku._maali(Color(0.93, 0.92, 0.86), 0.12), 24)
		var johto := [Vector3(0, 0.006, -0.066)]
		for k in 26:
			var u := k / 25.0
			var kul := -PI / 2.0 + u * TAU * 2.4
			johto.append(Vector3(-0.108 + 0.034 * cos(kul) * (1.0 - 0.12 * u), 0.0030 + 0.0052 * floorf(u * 2.4 + 0.02) + 0.001 * sin(k * 1.3), -0.050 + 0.030 * sin(kul)))
		m.putki(johto, 0.0025, _musta(0.5), 7, 3)
		var t: Vector3 = johto[-1]
		m.tanko(t, t + Vector3(-0.008, 0.001, 0.026), 0.0085, _musta(0.45), 0.0065, 14)  # pistoke
		for s: float in [-1.0, 1.0]:
			m.tanko(t + Vector3(-0.008 + s * 0.0045, 0.001, 0.026), t + Vector3(-0.012 + s * 0.0045, 0.001, 0.043), 0.0020, kromi, -1.0, 8))
	return n


# --- Reiskan työpukki --------------------------------------------------------------------------------------------------------

const TASO := 0.75  # työtason yläpinta


## Kaksi sahapukkia ja lankut (1,1 x 0,42 m, yläpinta TASO), maalin ja sahan jälkiä. +Z = Reiskan asiakkaan puoli.
static func tyotaso() -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "koju_tyotaso", func(m: Muoto) -> void:
		var pysty := Pikku._puu(Color(0.52, 0.40, 0.26), Vector3.UP, 3.0, 0.85)
		var poikki := Pikku._puu(Color(0.55, 0.42, 0.27), Vector3.BACK, 7.0, 0.85)
		var pitka := [Pikku._puu(Color(0.60, 0.46, 0.29), Vector3.RIGHT, 1.0, 0.85), Pikku._puu(Color(0.54, 0.40, 0.25), Vector3.RIGHT, 5.0, 0.85)]
		var y := TASO - 0.036  # pukin yläpinta
		for sx: float in [-1.0, 1.0]:
			var x := sx * 0.36
			_puu(m, Vector3(x, y - 0.035, -0.26), Vector3(x, y - 0.035, 0.26), Vector2(0.045, 0.070), poikki)
			for sz: float in [-1.0, 1.0]:
				var ala := []
				for q: float in [-1.0, 1.0]:
					var a := Vector3(x + q * 0.034, y - 0.004, sz * 0.190)
					var b := Vector3(x + q * 0.170, 0.0, sz * 0.245)
					_puu(m, a, b, Vector2(0.060, 0.022), pysty, Vector3(0, 0, 1))
					ala.append(a.lerp(b, 0.60) + Vector3(0, 0, sz * 0.040))
				_puu(m, ala[0] + Vector3(-0.030, 0, 0), ala[1] + Vector3(0.030, 0, 0), Vector2(0.020, 0.060), pitka[1], Vector3(0, 0, 1))
		for k in 3:
			_puu(m, Vector3(-0.55 + 0.012 * k, TASO - 0.018, -0.142 + k * 0.142), Vector3(0.55 - 0.017 * ((k * 2) % 3), TASO - 0.018, -0.142 + k * 0.142), Vector2(0.137, 0.036), pitka[k % 2])
		var tahra := Pikku._maali(Color(0.74, 0.74, 0.70), 0.7)
		for q: Array in [[-0.36, 0.05, 0.030], [-0.31, 0.09, 0.013], [0.44, -0.12, 0.022]]:
			m.kansi(Muoto.soikio(Vector3(q[0], TASO + 0.0004, q[1]), Vector3(q[2], 0, q[2] * 0.3), Vector3(-q[2] * 0.2, 0, q[2] * 0.7), 18), Vector3.UP, tahra))
	return n


## Hopeinen ilmastointiteippi ("jeesusteippi") kyljellään: pahvihylsy, kerrokset kyljessä ja irti oleva pää.
static func teippirulla() -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "koju_teippi", func(m: Muoto) -> void:
		var hopea := Pikku._metalli(Color(0.55, 0.56, 0.58), 0.45)
		var h := 0.048
		var prof := [Vector2(0.0405, 0.0004), Vector2(0.0535, 0.0004), Vector2(0.0545, 0.0012), Vector2(0.0545, h - 0.0012), Vector2(0.0535, h - 0.0004)]
		for k in 12:  # kerrokset kyljessä
			prof.append(Vector2(0.0525 - k * 0.00108, h - 0.0002 - (0.0005 if k % 2 == 0 else 0.0)))
		m.sorvi(Vector3.ZERO, Vector3.UP, prof, hopea, 48)
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0382, 0.0), Vector2(0.0406, 0.0), Vector2(0.0406, h + 0.0004), Vector2(0.0382, h + 0.0004), Vector2(0.0380, h - 0.001), Vector2(0.0380, 0.001), Vector2(0.0382, 0.0)], Pikku._maali(Color(0.62, 0.48, 0.32), 0.9), 48)
		# Irti oleva pää: kaareva suikale ulkokehältä.
		var g := []
		for i in 9:
			var u := i / 8.0
			var a := -0.35 + u * 0.35
			var rr := 0.0549 + 0.016 * u * u
			g.append(PackedVector3Array([Vector3(cos(a) * rr, 0.0010, sin(a) * rr), Vector3(cos(a) * rr, h - 0.0010, sin(a) * rr)]))
		m.avoin(g, Pikku._kaksipuolinen(Color(0.58, 0.59, 0.61), 0.45), Vector3.RIGHT, 60.0))
	return n


# --- Kojut koottuina ---------------------------------------------------------------------------------------------------------

const KOJU_KANSI := 0.86  # Video-Kainuun pöydän yläpinta
const KIRPPIS_KANSI := 0.774  # kirppispöydän liinan yläpinta
const OMA_KANSI := 0.78  # oman pöydän yläpinta


## Torin kojujen ja kirppispöydän mallit yksitellen: kajaani.gd tekee verkot kartan rakennuksessa (taustalla), ettei peli nykäise perillä.
static func mallit() -> Array[Callable]:
	var o: Array[Callable] = [vhs, vhsc.bind(3), vhsc.bind(1, Color(0.62, 0.10, 0.12)), elokuvapino.bind(5, 0), elokuvapino.bind(3, 3), peltiteline, pilottilasit, viiksikortti, huppari, levylaatikko]
	for i in 6:
		o.append(elokuva.bind(i))
	return o


## Video-Kainuun tavarat 2,0 x 0,8 m:n pöydälle (keskikohta z = 0,3). Kasettiradion paikka x −0,27…0,17 jää vapaaksi (koju.gd).
static func videokojun_tavarat(isa: Node3D, kamera: Node3D) -> void:
	var y := KOJU_KANSI
	aseta(isa, kamera, Vector3(-0.76, y, 0.34), deg_to_rad(148.0))
	aseta(isa, vhsc(3), Vector3(-0.54, y, 0.50), 0.2)
	aseta(isa, vhsc(1, Color(0.62, 0.10, 0.12)), Vector3(-0.42, y, 0.55), -0.35)
	aseta(isa, vhs(), Vector3(-0.44, y, 0.34), 0.12)
	aseta(isa, elokuvapino(5, 0), Vector3(0.32, y, 0.44), -0.06)
	aseta(isa, elokuvapino(3, 3), Vector3(0.55, y, 0.42), 0.10)
	aseta(isa, peltiteline(), Vector3(0.80, y, 0.48), 0.35)
	aseta(isa, peltiteline(), Vector3(0.78, y, 0.26), -0.5)
	for i in 6:
		aseta(isa, elokuva(i), Vector3(-0.56 + i * 0.225, y, 0.06), 0.03 * sin(i * 2.0))


## Ailin kirppispöydän tavarat 1,4 x 0,7 m:n liinalle (keskikohta z = 0). termos ja muki ovat Ailin omat.
static func kirppiksen_tavarat(isa: Node3D, termos: Node3D, muki: Node3D) -> void:
	var y := KIRPPIS_KANSI
	aseta(isa, pilottilasit(), Vector3(-0.44, y, 0.20), 0.25)
	aseta(isa, viiksikortti(), Vector3(-0.23, y, 0.20), -0.12)
	aseta(isa, huppari(), Vector3(0.05, y, 0.10), 0.05)
	aseta(isa, levylaatikko(), Vector3(0.46, y, 0.05), -0.08)
	aseta(isa, termos, Vector3(-0.56, y, -0.20))
	aseta(isa, muki, Vector3(-0.43, y, -0.22), 2.4)


## Pelaajan oman pöydän tavarat 1,4 x 0,7 m:n pöydälle. Kasettiradion paikka x −0,09…0,29, z 0,05…0,25 jää vapaaksi (koju.gd).
static func oman_poydan_tavarat(isa: Node3D) -> void:
	var y := OMA_KANSI
	aseta(isa, autoradio(0), Vector3(-0.55, y, 0.14), 0.10)
	aseta(isa, autoradio(1), Vector3(-0.31, y, 0.16), -0.06)
	aseta(isa, autoradio(2), Vector3(0.02, y, -0.16), 0.08)
	aseta(isa, kasettilaatikko(), Vector3(-0.38, y, -0.20), 0.05)
	aseta(isa, kasettipino(5, 0), Vector3(0.41, y, 0.20), -0.15)
	aseta(isa, kaukosaadin(), Vector3(0.55, y, 0.17), 0.25)
	aseta(isa, poytalamppu(), Vector3(0.56, y, -0.14), -0.35)


## Reiskan työtason tavarat: kaksi peltitelinettä, teippirulla ja kyljellään lepäävä vasara (varsi x-suunnassa).
static func tyotason_tavarat(isa: Node3D, vasara: Node3D) -> void:
	aseta(isa, peltiteline(), Vector3(-0.26, TASO, 0.02), 0.5)
	aseta(isa, peltiteline(), Vector3(-0.42, TASO, -0.08), -0.2)
	aseta(isa, teippirulla(), Vector3(0.14, TASO, 0.08))
	aseta(isa, vasara, Vector3(0.12, TASO, -0.12), 0.15, Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)))
