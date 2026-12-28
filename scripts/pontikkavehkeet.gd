extends RefCounted
## Pontikankeiton vehkeet: maitotonkka, keitin (kolmijalka, tonkka tulella, kupariputki, vannesaavi kierukoineen), tulisija, mäskitynnyri,
## hämmennin, sokerisäkit ja kuusenhavut. Käyttäjät: Korpi-Kallen leiri (korpikeittaja.gd), kantokeikan kuormat (kalle_keikka.gd,
## kalle_kuorma.gd), Vilin hämmennys (santtu_tyo.gd "mela") ja mopo (vili.gd). Esikuvat: docs/tekijanoikeudet.md. Verkot ovat välimuistissa.

const B := preload("res://scripts/build.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Lukko := preload("res://scripts/lukko.gd")
const Tk := preload("res://scripts/pihatyokalut.gd")
const Halkopino := preload("res://scripts/halkopino.gd")
const Kiuaskivi := preload("res://scripts/kiuaskivi.gd")
const Varusteet := preload("res://scripts/porukan_varusteet.gd")
const Tuli := preload("res://scripts/tuli.gd")

const TONKKA_R := 0.175  # 40 litran tonkan säde
const PANNU_Y := 0.27  # tonkan pohja kolmijalan päällä
const SAAVI := Vector3(1.18, 0, 0.16)  # jäähdytyssaavin paikka tulisijan keskeltä
const SAAVI_R := 0.30
const SAAVI_H := 0.44
const KANTO_H := 0.28  # saavin alla oleva kanto maan pinnasta
const ULOS := Vector3(0.80, 0, 0.60)  # suunta, johon tisleen putki tulee saavista
const TIPPA := 0.475  # putken pään etäisyys saavin keskeltä
const ULOS_Y := KANTO_H + 0.075
const TYNNYRI_R := 0.20  # 60 litran muovitynnyri
const TYNNYRI_H := 0.60
const MASKI_Y := 0.42  # mäskin pinta tynnyrin pohjasta
const MELA_R := 0.0140
const MELA_PITUUS := 1.18
const SAKKI_X := 0.20  # täyden säkin puolileveys
const SAKKI_L := 0.62
const SAKKI_T := 0.068  # puolipaksuus

static var _verkot := {}
static var _aineet := {}


static func _aine(nimi: String) -> Material:
	var m: Material = Lukko.hae(_aineet, nimi)
	if m == null:
		var o: Dictionary = {
			"alumiini": {"vari": Color(0.60, 0.61, 0.62), "karheus": 0.40, "metalli": 0.55, "lika": 0.35},
			"nokipelti": {"vari": Color(0.52, 0.52, 0.52), "karheus": 0.48, "metalli": 0.5, "lika": 0.6, "noki": 0.40},
			"taikina": {"vari": Color(0.80, 0.70, 0.50), "karheus": 0.9, "lika": 0.42},
			"kupari": {"vari": Color(0.62, 0.29, 0.15), "karheus": 0.36, "metalli": 0.75, "lika": 0.42},
			"kapari": {"vari": Color(0.30, 0.16, 0.10), "karheus": 0.55, "metalli": 0.5, "lika": 0.5},  # tummuneet juotosmuhvit
			"noki": {"vari": Color(0.035, 0.032, 0.03), "karheus": 0.9, "metalli": 0.2, "lika": 0.5, "ruoste": 0.55},
			"muovi": {"vari": Color(0.018, 0.145, 0.42), "karheus": 0.42, "lika": 0.45},
			"mustamuovi": {"vari": Color(0.035, 0.036, 0.04), "karheus": 0.5, "lika": 0.4},
			"sinkki": {"vari": Color(0.50, 0.51, 0.52), "karheus": 0.42, "metalli": 0.6, "lika": 0.45, "ruoste": 0.2},
			"maski": {"vari": Color(0.47, 0.33, 0.15), "karheus": 0.28, "lika": 0.55},
			"vaahto": {"vari": Color(0.80, 0.73, 0.55), "karheus": 0.8, "lika": 0.3},
			"tuhka": {"vari": Color(0.23, 0.22, 0.21), "karheus": 1.0, "lika": 0.9},
			"nahka": {"vari": Color(0.16, 0.085, 0.045), "karheus": 0.62, "lika": 0.55},
			"mustarauta": {"vari": Color(0.045, 0.045, 0.05), "karheus": 0.45, "metalli": 0.3, "lika": 0.5, "ruoste": 0.25},
			"ranka": {"vari": Color(0.29, 0.225, 0.155), "karheus": 0.95, "lika": 0.75},
			"kuori": {"vari": Color(0.20, 0.135, 0.085), "karheus": 0.95, "lika": 0.7},
		}[nimi]
		m = B.shader_mat("res://shaders/leikkuri.gdshader", o)
		Lukko.aseta(_aineet, nimi, m)
	return m


static func _solmu(nimi: String, tee: Callable) -> Node3D:
	var v: ArrayMesh = Lukko.hae(_verkot, nimi)
	if v == null:
		var m := Muoto.new()
		tee.call(m)
		v = m.verkko()
		Lukko.aseta(_verkot, nimi, v)
	var n := Node3D.new()
	n.name = nimi
	var mi := MeshInstance3D.new()
	mi.name = "Verkko"
	mi.mesh = v
	n.add_child(mi)
	return n


# --- Tonkka ja pannu ------------------------------------------------------------------------------------------------

## 40 litran alumiininen maitotonkka: jalkarengas, palle, olka, kaula, leveälierinen kansi ja kaksi korvaa (±X). k = koon kerroin.
static func tonkka(k := 1.0, nokinen := false, taikina := false) -> Node3D:
	return _solmu("Tonkka_%.2f_%s_%s" % [k, nokinen, taikina], func(m: Muoto) -> void:
		_tonkka(m, k, _aine("nokipelti" if nokinen else "alumiini"), taikina))


static func _tonkka(m: Muoto, k: float, pelti: Material, taikina: bool) -> void:
	var r := TONKKA_R
	var p := func(q: Array) -> Array:
		return q.map(func(v: Array) -> Vector2: return Vector2(v[0], v[1]) * k)
	m.sorvi(Vector3.ZERO, Vector3.UP, p.call([[0, 0.024], [r - 0.012, 0.024], [r - 0.006, 0.0], [r + 0.001, 0.0], [r + 0.0035, 0.004], [r + 0.0035, 0.030], [r - 0.001, 0.036],
		[r, 0.06], [r + 0.001, 0.22], [r, 0.374], [r + 0.0045, 0.380], [r + 0.0055, 0.388], [r + 0.0045, 0.396], [r, 0.402], [r, 0.416], [r - 0.004, 0.432], [r - 0.018, 0.452], [r - 0.044, 0.477],
		[r - 0.066, 0.497], [r - 0.077, 0.514], [r - 0.080, 0.532], [r - 0.080, 0.584], [r - 0.074, 0.590], [r - 0.071, 0.596], [r - 0.074, 0.601], [r - 0.084, 0.600], [r - 0.084, 0.45], [0, 0.45]]), pelti, 40, 38.0)
	# Kansi: tasainen laki, kupera lieri ja sen kääntynyt reuna.
	m.sorvi(Vector3.ZERO, Vector3.UP, p.call([[0, 0.640], [0.074, 0.640], [0.081, 0.637], [0.092, 0.625], [0.108, 0.617], [0.120, 0.610], [0.1255, 0.603], [0.1255, 0.598], [0.122, 0.597], [0.112, 0.604],
		[0.095, 0.612], [0, 0.612]]), pelti, 40, 38.0)
	for s: float in [-1.0, 1.0]:  # korvat: litteä rauta olan reunasta kaulan tyveen
		var q := [Vector3(r - 0.003, 0.412, 0), Vector3(r + 0.014, 0.418, 0), Vector3(r + 0.021, 0.440, 0), Vector3(r + 0.017, 0.487, 0), Vector3(r - 0.004, 0.516, 0), Vector3(r - 0.032, 0.514, 0),
			Vector3(r - 0.052, 0.494, 0), Vector3(r - 0.060, 0.470, 0)].map(func(v: Vector3) -> Vector3: return Vector3(v.x * s, v.y, 0) * k)
		m.putki(q, 0.0062 * k, pelti, 8, 4)
		m.levy(PackedVector2Array([Vector2(-0.016, 0.396) * k, Vector2(0.016, 0.396) * k, Vector2(0.016, 0.428) * k, Vector2(-0.016, 0.428) * k]), 0.003 * k, 0.001 * k, pelti, (r + 0.0015) * s * k)
	if taikina:  # kannen ja kaulan rako tukittu ruistaikinalla: epätasainen makkara, josta on valunut palleroita
		var kehat := []
		for i in 52:
			var a := TAU * i / 52.0
			var u := Vector3(cos(a), 0, sin(a))
			var t := 0.0125 + 0.0032 * sin(a * 5.0 + 1.0) + 0.0022 * sin(a * 13.0)
			var valu := maxf(0.0, sin(a * 3.0 + 0.6) * sin(a * 7.0)) * 0.016
			var c := u * (0.113 + 0.0025 * sin(a * 9.0)) + Vector3(0, 0.592 - valu * 0.5, 0)
			kehat.append(Muoto.soikio(c * k, u * t * 1.05 * k, Vector3(0, t * 0.95, 0) * k, 10, 2.0, Vector3(0, -t * 0.95 - valu, 0) * k))
		m.hila(kehat, _aine("taikina"), true, 60.0)


## Kolmijalka harjateräksestä: rengas ja kolme harottavaa jalkaa, nokinen. Rengas on korkeudella PANNU_Y.
static func kolmijalka() -> Node3D:
	return _solmu("Kolmijalka", func(m: Muoto) -> void:
		var noki := _aine("noki")
		var y := PANNU_Y - 0.008
		var keha := []
		for i in 28:
			var a := TAU * i / 28.0
			keha.append(Vector3(cos(a) * 0.168, y, sin(a) * 0.168))
		m.putki(keha, 0.0078, noki, 8, 1, true)
		for i in 3:
			var a := TAU * i / 3.0 + 0.5
			var u := Vector3(cos(a), 0, sin(a))
			m.putki([u * 0.10 + Vector3(0, y - 0.004, 0), u * 0.178 + Vector3(0, y - 0.008, 0), u * 0.235 + Vector3(0, -0.06, 0)], 0.0078, noki, 8, 1))


static func _kivi(k: int, koko: Vector3) -> ArrayMesh:
	var nimi := "kivi%d" % k
	var v: ArrayMesh = Lukko.hae(_verkot, nimi)
	if v == null:
		v = Kiuaskivi.muoto(300 + k, koko, 18, 11)
		Lukko.aseta(_verkot, nimi, v)
	return v


## Nuotiopaikka: nokiset luonnonkivet kehänä (aukko suuntaan aukko, rad), tuhka, hiillos, palavat puut ja liekit pannun alla.
static func tulisija(aukko: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Tulisija"
	var a := aukko + 0.62
	var k := 0
	while a < aukko + TAU - 0.55:
		var koko := Vector3(0.105 + 0.022 * sin(k * 2.3), 0.085 + 0.02 * sin(k * 3.7 + 1.0), 0.09 + 0.018 * cos(k * 1.9))
		var kivi := MeshInstance3D.new()
		kivi.name = "Kivi%d" % k
		kivi.mesh = _kivi(k, koko)
		kivi.material_override = Kiuaskivi.aine(Color(0.40, 0.385, 0.365).lightened(0.10 * sin(k * 2.9)), k * 13 + 3, {"noki": 0.35 + 0.25 * sin(k * 4.1)})
		var r := 0.43 + 0.02 * sin(k * 5.1)
		kivi.position = Vector3(cos(a) * r, koko.y * 0.55, sin(a) * r)
		kivi.rotation = Vector3(0.15 * sin(k * 3.0), -a + PI / 2.0 + 0.3 * sin(k * 1.3), 0.12 * cos(k * 2.0))
		n.add_child(kivi)
		a += (koko.x * 2.0 + 0.012) / r
		k += 1
	n.add_child(_solmu("Tuhka", func(m: Muoto) -> void:
		var tuhka := _aine("tuhka")
		var renkaat := []
		for q: Array in [[0.40, -0.02], [0.36, 0.008], [0.24, 0.026], [0.10, 0.038], [0.004, 0.042]]:
			var rengas := PackedVector3Array()
			for i in 28:
				var b := TAU * i / 28.0
				rengas.append(Vector3(cos(b) * q[0], float(q[1]) + 0.007 * sin(b * 4.0 + float(q[0]) * 20.0), sin(b) * q[0]))
			renkaat.append(rengas)
		m.hila(renkaat, tuhka)
		for i in 16:  # hiilet
			var b := i * 2.4
			var p := Vector3(cos(b), 0, sin(b)) * (0.10 + 0.014 * i) + Vector3(0, 0.036 - 0.0008 * i, 0)
			var x := Vector3(cos(i * 1.7), 0, sin(i * 1.7)) * 0.021
			m.loft([Muoto.soikio(p - x, Vector3(0, 0.010, 0), x.cross(Vector3.UP).normalized() * 0.012, 6, 3.5), Muoto.soikio(p + x, Vector3(0, 0.012, 0), x.cross(Vector3.UP).normalized() * 0.010, 6, 3.5)],
				_aine("noki"))))
	var tuli := Node3D.new()
	tuli.name = "Tuli"
	n.add_child(tuli)
	var hehku := MultiMesh.new()
	hehku.transform_format = MultiMesh.TRANSFORM_3D
	hehku.use_colors = true
	hehku.mesh = Kiuaskivi.muoto(411, Vector3(0.017, 0.011, 0.013), 7, 5)
	hehku.instance_count = 70
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 70:  # hiilloksen palat: keskellä kirkkaimmat, reunoilla tummanpunaiset
		var b := i * 2.4 + 0.4
		var e := 0.025 + 0.0245 * sqrt(float(i))
		var koko := rng.randf_range(0.65, 1.25)
		hehku.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(rng.randf() * TAU, i, rng.randf() * 0.6)).scaled(Vector3.ONE * koko), Vector3(cos(b), 0, sin(b)) * e + Vector3(0, 0.044 - e * 0.07, 0)))
		var kuuma := clampf(1.15 - e / 0.21 + rng.randf_range(-0.30, 0.25), 0.0, 1.0)
		hehku.set_instance_color(i, Color(0.05, 0.02, 0.015).lerp(Color(0.62, 0.06, 0.01), minf(kuuma * 2.0, 1.0)).lerp(Color(1.0, 0.36, 0.06), maxf(kuuma * 2.0 - 1.0, 0.0)))
	var hm := MultiMeshInstance3D.new()
	hm.multimesh = hehku
	var ha := StandardMaterial3D.new()
	ha.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ha.vertex_color_use_as_albedo = true
	ha.vertex_color_is_srgb = true
	ha.albedo_color = Color(1.35, 1.35, 1.35)
	hm.material_override = ha
	hm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tuli.add_child(hm)
	# Puut syötetään aukosta: päät pannun alla, tyvet kivien yli ulkona.
	var suunta := Vector3(cos(aukko), 0, sin(aukko))
	var sivu := Vector3(-suunta.z, 0, suunta.x)
	for q: Array in [[-0.095, 0.030, 0.0, 0.50, 62], [0.005, 0.030, 0.10, 0.56, 60], [0.110, 0.030, -0.12, 0.46, 79], [-0.045, 0.114, -0.20, 0.44, 68]]:
		var h := Halkopino.halko(q[4], 0.085, q[3])
		var d := (suunta + sivu * float(q[2])).normalized()
		h.basis = Basis(d.cross(Vector3.UP).normalized() * -1.0, Vector3.UP, d)
		h.position = suunta * (0.03 + float(q[3]) * 0.5) + sivu * float(q[0]) + Vector3(0, float(q[1]) - 0.02, 0)
		n.add_child(h)
		for w: Array in [[0.215, 1.03, Color(0.12, 0.07, 0.04)], [0.17, 1.07, Color(0.022, 0.019, 0.018)]]:  # tulessa ollut pää: ruskettunut ja hiiltynyt
			var hiili := Halkopino.halko(q[4], 0.085, w[0])
			hiili.basis = h.basis * Basis.from_scale(Vector3(w[1], w[1], 1.0))
			hiili.position = h.position - d * (float(q[3]) * 0.5 - float(w[0]) * 0.5 + 0.002 * float(w[1])) - Vector3(0, Halkopino.RIVI * 0.5 * (float(w[1]) - 1.0), 0)
			hiili.material_override = Varusteet.kiilto(w[2], 0.0, 0.92)
			n.add_child(hiili)
	Tuli.liekit(tuli, 0.95, 0.05)
	tuli.get_node("Savu").free()  # leirin savu on omansa (korpikeittaja.gd)
	var valo: OmniLight3D = tuli.get_node("Hehku")
	valo.position = suunta * 0.34 + Vector3(0, 0.34, 0)
	valo.light_energy = 1.2
	valo.omni_range = 4.5
	return n


## Koko keitin: kolmijalka, nokinen tonkka taikinatiivisteineen, kupariputki saaviin, tukihaarukka, vannesaavi kannon päällä vesineen ja
## kierukoineen, tisleen putki, suppilo ja pullo paikallaan (pullon lisää kutsuja kohtaan tippa()). Origo tulisijan keskellä.
static func keitin() -> Node3D:
	var n := Node3D.new()
	n.name = "Keitin"
	n.add_child(kolmijalka())
	var pannu := tonkka(1.0, true, true)
	pannu.position.y = PANNU_Y
	pannu.rotation.y = 1.1
	n.add_child(pannu)
	var kanto := Tk.polkky(KANTO_H + 0.16, 0.35, 0.40, 9, 0.16, 0.8)  # maa laskee saavin kohdalla
	kanto.position = SAAVI - Vector3(0, 0.16, 0)
	n.add_child(kanto)
	var s := saavi()
	s.position = SAAVI + Vector3(0, KANTO_H, 0)
	n.add_child(s)
	n.add_child(_solmu("Putkisto", _putkisto))
	return n


## Kupariputki kannesta kaarena saaviin, kierukka vedessä ja tisleen putki kimpien läpi ulos (keittimen kehyksessä).
static func _putkisto(m: Muoto) -> void:
	var kupari := _aine("kupari")
	var muhvi := _aine("kapari")
	var r := 0.0095
	var kr := 0.165
	var ulos := ULOS.normalized()
	var d := Vector3(SAAVI.x, 0, SAAVI.z).normalized()
	var a0 := atan2(-d.z, -d.x)  # putki tulee veteen saavin tulenpuoleisella reunalla
	var kansi := PANNU_Y + 0.640
	# Kannen läpivienti: juotettu laippa, muhvi ja ruistaikina juuressa.
	m.sorvi(Vector3(0, kansi - 0.002, 0), Vector3.UP, [Vector2(0.050, 0), Vector2(0.046, 0.008), Vector2(0.032, 0.013), Vector2(0.022, 0.019), Vector2(0.0135, 0.022), Vector2(0, 0.022)], _aine("taikina"), 18, 60.0)
	m.tanko(Vector3(0, kansi, 0), Vector3(0, kansi + 0.055, 0), r + 0.0038, muhvi, -1.0, 14)
	var ylos := d * 0.100 + Vector3(0, kansi + 0.231, 0)
	var sisaan := SAAVI + Vector3(cos(a0) * kr, KANTO_H + SAAVI_H + 0.10, sin(a0) * kr)
	var kohti := (sisaan - ylos).normalized()
	var pts := [Vector3(0, kansi, 0), Vector3(0, kansi + 0.10, 0), Vector3(0, kansi + 0.165, 0), Vector3(0, kansi + 0.200, 0) + d * 0.012, Vector3(0, kansi + 0.226, 0) + d * 0.036, Vector3(0, kansi + 0.236, 0) + d * 0.066, ylos]
	for t: float in [0.2, 0.4, 0.6, 0.8]:  # pitkä osa painuu hieman
		pts.append(ylos.lerp(sisaan, t) + Vector3(0, -0.012 * sin(PI * t), 0))
	pts.append_array([sisaan - kohti * 0.045 + Vector3(0, 0.004, 0), sisaan + Vector3(0, -0.012, 0) - d * 0.006, sisaan + Vector3(0, -0.045, 0)])
	var pinta := KANTO_H + SAAVI_H - 0.065
	pts.append(Vector3(sisaan.x, pinta + 0.012, sisaan.z))
	m.putki(pts, r, kupari, 12, 5)
	for q: Array in [[ylos + kohti * 0.02, kohti], [sisaan + Vector3(0, -0.070, 0), Vector3.DOWN]]:  # juotosmuhvit
		m.sorvi(q[0], q[1], [Vector2(r, 0), Vector2(r + 0.0032, 0.002), Vector2(r + 0.0032, 0.030), Vector2(r, 0.032)], muhvi, 14, 50.0)
	# Kierukka: laskee vedessä neljä kierrosta ja kääntyy ulos kimpien läpi.
	var a1 := atan2(ulos.z, ulos.x)
	var kierros := fposmod(a1 - a0, TAU) + TAU * 3.0
	var kela := [Vector3(sisaan.x, pinta + 0.012, sisaan.z), Vector3(sisaan.x, pinta - 0.012, sisaan.z)]
	var osia := 84
	for i in range(3, osia + 1):
		var t := float(i) / osia
		var a := a0 + kierros * t
		kela.append(SAAVI + Vector3(cos(a) * kr, lerpf(pinta - 0.022, ULOS_Y, t), sin(a) * kr))
	m.putki(kela, r, kupari, 10, 1)
	var paa := SAAVI + ulos * TIPPA + Vector3(0, ULOS_Y, 0)
	m.putki([SAAVI + ulos * 0.255 + Vector3(0, ULOS_Y, 0), SAAVI + ulos * 0.34 + Vector3(0, ULOS_Y - 0.001, 0), paa - ulos * 0.050 + Vector3(0, -0.002, 0), paa - ulos * 0.018 + Vector3(0, -0.007, 0), paa - ulos * 0.003 + Vector3(0, -0.020, 0), paa + Vector3(0, -0.034, 0)],
		0.0075, kupari, 12, 4)
	m.sorvi(SAAVI + ulos * 0.268 + Vector3(0, ULOS_Y, 0), ulos, [Vector2(0, 0), Vector2(0.028, 0.002), Vector2(0.030, 0.012), Vector2(0.019, 0.024), Vector2(0, 0.026)], _aine("taikina"), 12)
	# Tukihaarukka putken alla: koivunranka, jossa on oksanhaara.
	var tuki := ylos.lerp(sisaan, 0.62) + Vector3(0, -r - 0.004, 0)
	var kuori := _aine("kuori")
	var sivu := d.cross(Vector3.UP).normalized()
	m.putki([Vector3(tuki.x + 0.03, -0.12, tuki.z + 0.02), Vector3(tuki.x + 0.018, 0.35, tuki.z), tuki + Vector3(0.004, -0.05, 0), tuki + sivu * 0.030 + Vector3(0, 0.012, 0), tuki + sivu * 0.062 + Vector3(0, 0.085, 0)],
		func(t: float) -> float: return lerpf(0.017, 0.0085, t), kuori, 9, 5)
	m.putki([tuki + Vector3(0.006, -0.075, 0), tuki - sivu * 0.022 + Vector3(0, -0.004, 0), tuki - sivu * 0.055 + Vector3(0, 0.07, 0)], func(t: float) -> float: return lerpf(0.012, 0.0075, t), kuori, 8, 4)


static func _rengas(c: Vector3, r: float, n: int) -> Array:
	var out := []
	for i in n:
		out.append(c + Vector3(cos(TAU * i / n) * r, 0, sin(TAU * i / n) * r))
	return out


## Kohta, josta tisle tippuu (keittimen kehyksessä): putken pää.
static func tippa() -> Vector3:
	return SAAVI + ULOS.normalized() * TIPPA + Vector3(0, ULOS_Y - 0.036, 0)


## Vannesaavi: kimmet, kaksi korvaa, kolme vannetta, pohja ja kylmä vesi, jonka läpi kierukan ylin kierros näkyy.
static func saavi() -> Node3D:
	var n := _solmu("Saavi", func(m: Muoto) -> void:
		var kpl := 22
		var r0 := SAAVI_R - 0.035
		var paks := 0.0105
		for i in kpl:
			var a := TAU * i / kpl
			var u := Vector3(sin(a), 0, cos(a))
			var sivu := Vector3(cos(a), 0, -sin(a))
			var korva := i % 11 == 0
			var renkaat := []
			for q: Array in [[0.0, r0], [SAAVI_H * 0.5, (r0 + SAAVI_R) / 2.0], [SAAVI_H, SAAVI_R]] + ([[SAAVI_H + 0.075, SAAVI_R + 0.005], [SAAVI_H + 0.090, SAAVI_R + 0.006]] if korva else []):
				var lev: float = q[1] * tan(PI / kpl) - 0.0006
				if q[0] > SAAVI_H + 0.08:
					lev *= 0.6
				renkaat.append(Muoto.soikio(Vector3(0, q[0], 0) + u * (float(q[1]) - paks), sivu * lev, u * paks, 12, 5.5))
			m.loft(renkaat, Tk._puu([Color(0.40, 0.29, 0.18), Color(0.35, 0.25, 0.155), Color(0.44, 0.325, 0.205), Color(0.37, 0.285, 0.19)][i * 7 % 4], float(i % 6), 0.8))
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0.022), Vector2(r0 - paks, 0.022), Vector2(r0 - paks, 0.045), Vector2(0, 0.045)], Tk._puu(Color(0.30, 0.21, 0.13)), 26)
		for y: float in [0.055, 0.215, 0.385]:
			var r := lerpf(r0, SAAVI_R, y / SAAVI_H) + 0.0008
			m.sorvi(Vector3(0, y, 0), Vector3.UP, [Vector2(r, 0), Vector2(r + 0.003, 0.0008), Vector2(r + 0.0052, 0.0255), Vector2(r + 0.002, 0.0265)], Tk._aine("vanne"), 44, 50.0))
	var vesi := MeshInstance3D.new()
	vesi.name = "Vesi"
	vesi.mesh = B.cyl(SAAVI_R - 0.028, SAAVI_R - 0.028, 0.002, 36)
	vesi.position.y = SAAVI_H - 0.075
	var a: StandardMaterial3D = Lukko.hae(_aineet, "vesi")
	if a == null:
		a = StandardMaterial3D.new()
		a.albedo_color = Color(0.045, 0.075, 0.072, 0.72)
		a.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		a.roughness = 0.06
		a.metallic_specular = 0.6
		Lukko.aseta(_aineet, "vesi", a)
	vesi.material_override = a
	n.add_child(vesi)
	return n


## Peltisuppilo pullon suulle: nokka kaulan sisällä, y = 0 pullon suun tasalla.
static func suppilo() -> Node3D:
	return _solmu("Suppilo", func(m: Muoto) -> void:
		var pelti := _aine("sinkki")
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0052, -0.045), Vector2(0.0062, -0.045), Vector2(0.0085, 0.004), Vector2(0.0130, 0.018), Vector2(0.0510, 0.078), Vector2(0.0530, 0.090), Vector2(0.0545, 0.0915),
			Vector2(0.0545, 0.0940), Vector2(0.0525, 0.0945), Vector2(0.0515, 0.092), Vector2(0.0495, 0.079), Vector2(0.0118, 0.019), Vector2(0.0074, 0.005), Vector2(0.0052, -0.045)], pelti, 30, 35.0)
		m.putki([Vector3(0.0530, 0.086, -0.006), Vector3(0.066, 0.086, -0.012), Vector3(0.074, 0.084, 0), Vector3(0.066, 0.086, 0.012), Vector3(0.0530, 0.086, 0.006)], 0.0016, pelti, 7, 4))  # ripustuslenkki


# --- Mäskitynnyri ---------------------------------------------------------------------------------------------------

## Sinisen 60 litran muovitynnyrin runko, origo keskellä: valettu jalkarengas, pyöristetty pohja, kaksi vahvikerengasta, kapeneva kaulaura ja
## suun laippa, johon kiristysvanne tarttuu. auki = sisäpinta näkyy mäskin alle asti.
static func _tynnyrin_runko(m: Muoto, auki: bool) -> void:
	var muovi := _aine("muovi")
	var r := TYNNYRI_R
	var h := TYNNYRI_H / 2.0
	var p := [Vector2(0, -h + 0.014), Vector2(r - 0.040, -h + 0.012), Vector2(r - 0.034, -h + 0.002), Vector2(r - 0.030, -h), Vector2(r - 0.018, -h), Vector2(r - 0.013, -h + 0.004), Vector2(r - 0.008, -h + 0.018),
		Vector2(r - 0.0035, -h + 0.036), Vector2(r - 0.001, -h + 0.055), Vector2(r, -h + 0.080), Vector2(r, -0.120), Vector2(r + 0.0035, -0.112), Vector2(r + 0.0045, -0.104), Vector2(r + 0.0035, -0.096), Vector2(r, -0.088),
		Vector2(r, 0.108), Vector2(r + 0.0035, 0.116), Vector2(r + 0.0045, 0.124), Vector2(r + 0.0035, 0.132), Vector2(r, 0.140), Vector2(r, 0.226), Vector2(r - 0.002, 0.236), Vector2(r - 0.002, 0.256), Vector2(r + 0.001, 0.263),
		Vector2(r + 0.0065, 0.267), Vector2(r + 0.0075, 0.272), Vector2(r + 0.0075, 0.283), Vector2(r + 0.0055, 0.288), Vector2(r - 0.003, 0.288), Vector2(r - 0.0045, 0.284)]
	p.append_array([Vector2(r - 0.0045, 0.05), Vector2(0, 0.05)] if auki else [Vector2(r - 0.0045, 0.27), Vector2(0, 0.27)])
	m.sorvi(Vector3.ZERO, Vector3.UP, p, muovi, 48, 38.0)
	for i in 9:  # valettu litra-asteikko kyljessä: pitkä viiva joka kolmas
		var y := -0.21 + i * 0.05
		if absf(y + 0.104) < 0.018 or absf(y - 0.124) < 0.018:
			continue
		var lev := 0.022 if i % 3 == 0 else 0.012
		var g := []
		for k in 5:
			var a := PI / 2.0 + (k / 4.0 - 0.5) * 2.0 * lev / r
			var u := Vector3(cos(a), 0, sin(a))
			g.append(Muoto.soikio(u * r + Vector3(0, y, 0), u * 0.0014, Vector3(0, 0.0016, 0), 8, 3.0))
		m.loft(g, muovi)
	# Muotin sauma kylkien poikki.
	for s: float in [-1.0, 1.0]:
		m.tanko(Vector3(s * r, -h + 0.075, 0), Vector3(s * r, 0.225, 0), 0.0011, muovi, -1.0, 6)


## Musta kansi, origo tynnyrin keskellä: laippa kiristysvanteen alla, upotettu keskiosa ja kaksi vahvikerengasta.
static func _kansi(m: Muoto) -> void:
	var r := TYNNYRI_R
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0.268), Vector2(r - 0.010, 0.268), Vector2(r - 0.008, 0.2885), Vector2(r + 0.0070, 0.2885), Vector2(r + 0.0085, 0.291), Vector2(r + 0.0080, 0.2965), Vector2(r + 0.005, 0.300),
		Vector2(r - 0.014, 0.300), Vector2(r - 0.018, 0.297), Vector2(r - 0.022, 0.284), Vector2(r - 0.027, 0.2805), Vector2(0.118, 0.2805), Vector2(0.115, 0.2845), Vector2(0.105, 0.2845), Vector2(0.102, 0.2805),
		Vector2(0.050, 0.2805), Vector2(0.047, 0.2840), Vector2(0.041, 0.2840), Vector2(0.038, 0.2805), Vector2(0, 0.2805)], _aine("mustamuovi"), 48, 38.0)


## Sinkitty kiristysvanne kannen ja suun laipan ympäri, lukkovipu +Z-puolella.
static func _kiristysvanne(m: Muoto) -> void:
	var sinkki := _aine("sinkki")
	var r := TYNNYRI_R + 0.0085
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(r - 0.004, 0.2655), Vector2(r + 0.0015, 0.2650), Vector2(r + 0.0035, 0.2700), Vector2(r + 0.0040, 0.2820), Vector2(r + 0.0035, 0.2960), Vector2(r + 0.0010, 0.3015),
		Vector2(r - 0.007, 0.3020), Vector2(r - 0.007, 0.3005)], sinkki, 48, 50.0)
	var g := []  # vipu: kaareva latta kiinni vanteessa, kärki hieman irti
	for k in 9:
		var t := k / 8.0
		var a := PI / 2.0 - 0.10 + t * 0.62
		var u := Vector3(cos(a), 0, sin(a))
		g.append(Muoto.soikio(u * (r + 0.0075 + 0.010 * t * t) + Vector3(0, 0.283, 0), Vector3(0, lerpf(0.0085, 0.0060, t), 0), u * 0.0016, 10, 4.0))
	m.loft(g, sinkki)
	for a: float in [PI / 2.0 - 0.10, PI / 2.0 + 0.07]:  # nivelet
		var u := Vector3(cos(a), 0, sin(a))
		m.tanko(u * (r + 0.007) + Vector3(0, 0.270, 0), u * (r + 0.007) + Vector3(0, 0.297, 0), 0.0042, sinkki, -1.0, 10)


## Suljettu tynnyri, origo keskellä (kantokeikan kuorma).
static func tynnyri() -> Node3D:
	return _solmu("Tynnyri", func(m: Muoto) -> void:
		_tynnyrin_runko(m, false)
		_kansi(m)
		_kiristysvanne(m))


## Avoin mäskitynnyri: sama runko, sisällä käyvä mäski (solmu Maski, pinta MASKI_Y pohjasta) ja kansi vanteineen nojallaan kyljessä. Origo pohjassa.
static func maskitynnyri() -> Node3D:
	var n := _solmu("Maskitynnyri", func(m: Muoto) -> void:
		m.tf = Transform3D(Basis.IDENTITY, Vector3(0, 0.30, 0))
		_tynnyrin_runko(m, true)
		m.tf = Transform3D.IDENTITY)
	n.add_child(_solmu("Maski", func(m: Muoto) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 41
		var renkaat := []  # pinta: loiva kuhmuinen mäski
		for r: float in [0.195, 0.15, 0.10, 0.05, 0.003]:
			var q := PackedVector3Array()
			for i in 36:
				var a := TAU * i / 36.0
				q.append(Vector3(cos(a) * r, MASKI_Y + 0.0035 * sin(a * 3.0 + r * 40.0) * (1.0 - r / 0.2), sin(a) * r))
			renkaat.append(q)
		m.hila(renkaat, _aine("maski"))
		for i in 90:  # vaahtokuplat: reunoilla tiheässä, keskellä harvassa
			var a := rng.randf() * TAU
			var k := rng.randf_range(0.005, 0.016)
			var r := 0.192 - k - pow(rng.randf(), 2.2) * 0.15
			m.sorvi(Vector3(cos(a) * r, MASKI_Y - 0.001, sin(a) * r), Vector3.UP, [Vector2(k, 0), Vector2(k * 0.8, k * 0.35), Vector2(k * 0.4, k * 0.55), Vector2(0, k * 0.6)], _aine("vaahto"), 8, 80.0)))
	var kansi := _solmu("Tynnyrinkansi", func(m: Muoto) -> void:
		m.tf = Transform3D(Basis.IDENTITY, Vector3(0, -0.268, 0))
		_kansi(m)
		_kiristysvanne(m))
	# Kansi pystyssä nojaa kylkeen +X-puolella: alareuna maassa, yläreuna runkoa vasten.
	var kalle := 0.26
	var kr := TYNNYRI_R + 0.0125
	kansi.transform = Transform3D(Basis(Vector3.BACK, kalle - PI / 2.0), Vector3(TYNNYRI_R + 0.010 + kr * sin(kalle), kr * cos(kalle) - 0.004, 0.02))
	n.add_child(kansi)
	return n


## Hämmennin: käsin veistetty lapa ja pitkä varsi (+Y), alaosa mäskin tahrima. Origo lavan kärjessä.
static func mela() -> Node3D:
	return _solmu("Mela", func(m: Muoto) -> void:
		var puu := Tk._puu(Color(0.50, 0.36, 0.21), 3.0, 0.75)
		var g := []
		for q: Array in [[0.0, 0.030, 0.0045], [0.010, 0.040, 0.0065], [0.06, 0.046, 0.0085], [0.18, 0.044, 0.0100], [0.235, 0.030, 0.0125], [0.275, 0.0165, 0.0140], [0.32, 0.0145, 0.0145], [0.70, MELA_R, MELA_R],
				[1.10, 0.0138, 0.0138], [1.165, 0.0145, 0.0145], [1.176, 0.0120, 0.0120], [MELA_PITUUS, 0.006, 0.006]]:
			g.append(Muoto.soikio(Vector3(0, q[0], 0), Vector3(q[1], 0, 0), Vector3(0, 0, q[2]), 16, 2.0 if q[0] > 0.25 else 2.6))
		m.loft(g, puu)
		# Mäskin tahrima alaosa: tumma märkä pinta juuri puun päällä.
		var marka := []
		for q: Array in [[-0.0004, 0.0302, 0.0050], [0.010, 0.0406, 0.0071], [0.06, 0.0466, 0.0091], [0.18, 0.0446, 0.0106], [0.235, 0.0306, 0.0131], [0.275, 0.0171, 0.0146], [0.36, 0.0150, 0.0150], [0.415, 0.0147, 0.0147], [0.418, 0.0139, 0.0139]]:
			marka.append(Muoto.soikio(Vector3(0, q[0], 0), Vector3(q[1], 0, 0), Vector3(0, 0, q[2]), 16, 2.0 if q[0] > 0.25 else 2.6))
		m.loft(marka, _aine("maski")))

## Pieni tonkka mopon tarakalla: putkitarakka, tonkka ja nahkahihnat solkineen. Origo tarakan tason keskellä, z = ajosuunnassa taakse.
const TARAKKA_K := 0.60  # tonkan koko: n. 10 litraa


static func tarakkatonkka() -> Node3D:
	var n := Node3D.new()
	n.name = "Tarakkatonkka"
	var t := tonkka(TARAKKA_K)
	t.rotation.y = 0.35
	n.add_child(t)
	n.add_child(_solmu("Tarakka", func(m: Muoto) -> void:
		var rauta := _aine("mustarauta")
		var nahka := _aine("nahka")
		var kehys := [Vector3(-0.115, -0.007, -0.16), Vector3(-0.115, -0.007, 0.10), Vector3(-0.085, -0.007, 0.135), Vector3(0.085, -0.007, 0.135), Vector3(0.115, -0.007, 0.10), Vector3(0.115, -0.007, -0.16)]
		m.putki(kehys, 0.007, rauta, 9, 5)
		for x: float in [-0.055, 0.0, 0.055]:
			m.tanko(Vector3(x, -0.008, -0.155), Vector3(x, -0.008, 0.134), 0.0048, rauta, -1.0, 8)
		for z: float in [-0.15, 0.0]:
			m.tanko(Vector3(-0.115, -0.010, z), Vector3(0.115, -0.010, z), 0.0052, rauta, -1.0, 8)
		var r := TONKKA_R * TARAKKA_K
		for y: float in [0.075, 0.185]:  # vyöt kyljen ympäri, solki takana
			m.sorvi(Vector3(0, y - 0.011, 0), Vector3.UP, [Vector2(r, 0), Vector2(r + 0.0028, 0.0008), Vector2(r + 0.0032, 0.011), Vector2(r + 0.0028, 0.0212), Vector2(r, 0.022)], nahka, 36, 50.0)
			for q: Array in [[Vector3(-0.012, -0.015, 0), Vector3(0.012, -0.015, 0)], [Vector3(0.012, -0.015, 0), Vector3(0.012, 0.015, 0)], [Vector3(0.012, 0.015, 0), Vector3(-0.012, 0.015, 0)], [Vector3(-0.012, 0.015, 0), Vector3(-0.012, -0.015, 0)], [Vector3(-0.002, 0, 0.001), Vector3(0.013, 0, 0.002)]]:
				m.tanko((q[0] as Vector3) + Vector3(0, y, r + 0.0045), (q[1] as Vector3) + Vector3(0, y, r + 0.0045), 0.0017, _aine("sinkki"), -1.0, 6)
		for s: float in [-1.0, 1.0]:  # hihna olan yli kannen alta tarakan kehykseen
			var g := []
			for q: Array in [[r + 0.012, -0.012, 0.0], [r + 0.0055, 0.03, 0.0], [r + 0.0050, 0.20, 0.0], [r + 0.0050, 0.243, 0.0], [r - 0.002, 0.262, 0.0], [r - 0.024, 0.288, 0.0], [r - 0.040, 0.306, 0.0]]:
				var ulos := Vector3(1.0, 0.0, 0.0) if q[1] < 0.24 else Vector3(0.62, 0.78, 0.0)
				g.append(Muoto.soikio(Vector3(float(q[0]) * s, q[1], 0), Vector3(0, 0, 0.011), Vector3(ulos.x * s, ulos.y, 0) * 0.0016, 10, 5.0))
			m.loft(g, nahka)
		m.sorvi(Vector3(0, 0.302, 0), Vector3.UP, [Vector2(0.0605, 0), Vector2(0.0640, 0.001), Vector2(0.0640, 0.018), Vector2(0.0605, 0.019)], nahka, 30, 50.0)))  # kaulahihna
	return n


## Laakakivi pullon alla: yläpinta y = 0, alaosa maan sisässä.
static func laakakivi() -> Node3D:
	var n := _solmu("Laakakivi", func(m: Muoto) -> void:
		var g := []
		for q: Array in [[-0.15, 0.90], [-0.05, 1.0], [-0.014, 0.97], [-0.003, 0.90], [0.0, 0.80]]:
			var kehat := PackedVector3Array()
			for i in 28:
				var a := TAU * i / 28.0
				var k: float = q[1] * (1.0 + 0.05 * sin(a * 3.0 + 1.0) + 0.03 * sin(a * 5.0))
				kehat.append(Vector3(cos(a) * 0.115 * k, q[0], sin(a) * 0.056 * k))
			g.append(kehat)
		m.loft(g, Kiuaskivi.aine(Color(0.36, 0.35, 0.33), 77, {"noki": 0.0})))
	return n


## Katoksen seiväs: kuorellinen ranka oksantynkineen, latvassa pressun sidontanaru. Origo maan pinnassa, tyvi maassa.
static func seivas(korkeus: float, siemen := 0) -> Node3D:
	return _solmu("Seivas_%.2f_%d" % [korkeus, siemen], func(m: Muoto) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = siemen * 77 + 5
		var kuori := _aine("ranka")
		var pts := []
		for i in 6:
			var t := i / 5.0
			pts.append(Vector3(0.012 * sin(t * 5.0 + siemen * 2.1) * sin(PI * t), lerpf(-0.20, korkeus, t), 0.012 * cos(t * 4.0 + siemen) * sin(PI * t)))
		m.putki(pts, func(t: float) -> float: return lerpf(0.036, 0.023, t) * (1.0 + 0.03 * sin(t * 40.0 + siemen)), kuori, 11, 6)
		for i in 7:  # oksantyngät
			var y := rng.randf_range(0.35, korkeus - 0.25)
			var a := rng.randf() * TAU
			var u := Vector3(cos(a), rng.randf_range(0.3, 0.7), sin(a)).normalized()
			var p := Vector3(0, y, 0) + Vector3(u.x, 0, u.z) * 0.018
			m.tanko(p, p + u * rng.randf_range(0.022, 0.045), 0.0075, kuori, 0.0055, 7)
		var kierre := []
		for i in 33:
			var t := i / 32.0
			kierre.append(Vector3(cos(t * TAU * 4.0) * 0.0295, korkeus - 0.125 + t * 0.036, sin(t * TAU * 4.0) * 0.0295))
		m.putki(kierre, 0.0045, koysi(), 6, 1))


static func koysi() -> Material:
	return B.shader_mat("res://shaders/koysi.gdshader", {"vari": Color(0.50, 0.39, 0.23), "tapa": 1, "nousu": 0.03})


const LANKKU_Y := Halkopino.RIVI + 0.012  # lankun yläpinta


## Sahalauta kahden halon päällä pulloille: pituus X.
static func lankku() -> Node3D:
	return _solmu("Lankku", func(m: Muoto) -> void:
		m.loft([Muoto.soikio(Vector3(-0.42, LANKKU_Y - 0.016, 0), Vector3(0, 0, 0.082), Vector3(0, 0.016, 0), 16, 9.0), Muoto.soikio(Vector3(0.42, LANKKU_Y - 0.016, 0.006), Vector3(0, 0, 0.080), Vector3(0, 0.016, 0), 16, 9.0)],
			B.shader_mat("res://shaders/lauta.gdshader", {"vari": Color(0.46, 0.38, 0.28), "akseli": Vector3.RIGHT, "karheus": 0.85, "siemen": 5.0})))


# --- Sokerisäkit ----------------------------------------------------------------------------------------------------

## Säkin verkko poikkileikkauksista: kehys(t) -> [keskikohta, puolileveys, puolipaksuus] vektoreina, t = 0 suu .. 1 pohja. Etupuoli on
## puolipaksuuden suuntaan, ja painokuva (tools/sokerisakki_painatus.py) kulkee pinnan mukana.
static func _sakkiverkko(nimi: String, kehys: Callable, v0 := 0.0, v1 := 1.0) -> ArrayMesh:
	var v: ArrayMesh = Lukko.hae(_verkot, nimi)
	if v != null:
		return v
	const N := 48
	const M := 40
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var pisteet := []
	var uvt := []
	for i in M + 1:
		var t := float(i) / M
		var q: Array = kehys.call(t)
		var c: Vector3 = q[0]
		var x: Vector3 = q[1]
		var z: Vector3 = q[2]
		var paa := minf(t, 1.0 - t)  # etäisyys lähimpään päähän
		var rivi := PackedVector3Array()
		var ur := PackedVector2Array()
		for j in N + 1:
			var a := PI - TAU * j / N  # etupuoli vasemmalta oikealle, sitten takapuoli
			var cx := signf(cos(a)) * pow(absf(cos(a)), 2.0 / 2.7)
			var sz := signf(sin(a)) * pow(absf(sin(a)), 2.0 / 2.7)
			if j == 0 or j == N:
				cx = -1.0
				sz = 0.0
			# Paperin rypyt: pitkittäiset laskokset päiden saumoista ja lommot kyljissä.
			var rypy := (0.05 * sin(cx * 21.0 + sz * 3.0) + 0.03 * sin(cx * 37.0 + 1.0)) * exp(-paa * 9.0) + 0.022 * sin(cx * 4.0 + t * 15.0 + sz * 2.0) + 0.012 * sin(cx * 9.0 - t * 31.0 + sz * 4.0)
			var ohut := smoothstep(0.0, 0.09, paa)
			rivi.append(c + x * cx * (1.0 + 0.012 * sin(t * 23.0 + cx)) + z * sz * (1.0 + rypy * ohut * 1.6))
			ur.append(Vector2(0.25 + 0.25 * cx if j <= N / 2 else 0.75 - 0.25 * cx, lerpf(v0, v1, t)))
		pisteet.append(rivi)
		uvt.append(ur)
	for i in M:
		for j in N:
			for k: Vector2i in [Vector2i(i, j), Vector2i(i, j + 1), Vector2i(i + 1, j + 1), Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i + 1, j)]:
				st.set_uv(uvt[k.x][k.y])
				st.add_vertex(pisteet[k.x][k.y])
	st.generate_normals()
	st.generate_tangents()
	v = st.commit()
	Lukko.aseta(_verkot, nimi, v)
	return v


static func paperi() -> StandardMaterial3D:
	var m: StandardMaterial3D = Lukko.hae(_aineet, "paperi")
	if m == null:
		m = StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/mokki/sokerisakki.png")
		m.albedo_color = Color(0.86, 0.85, 0.83)
		m.roughness = 0.88
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		Lukko.aseta(_aineet, "paperi", m)
	return m


static func _sakkisolmu(nimi: String, v: ArrayMesh) -> Node3D:
	var n := Node3D.new()
	n.name = nimi
	var mi := MeshInstance3D.new()
	mi.name = "Verkko"
	mi.mesh = v
	mi.material_override = paperi()
	n.add_child(mi)
	return n


## Säkin paksuus pituuden suunnassa (0..1): täysi keskeltä, päät litistyvät saumaan.
static func _tayte(t: float) -> float:
	return maxf(pow(sin(PI * clampf((t - 0.045) / 0.91, 0.0, 1.0)), 0.42), 0.045)


## Täysi säkki lappeellaan: alapinta y = 0, pituus Z (suu -Z), painatus ylös.
static func sakki(siemen := 0) -> Node3D:
	return _sakkisolmu("Sakki", _sakkiverkko("sakki%d" % siemen, func(t: float) -> Array:
		var p := _tayte(t)
		var l := SAKKI_X * (1.03 - 0.07 * p) + 0.004 * sin(t * 9.0 + siemen * 2.0)
		var y := SAKKI_T * lerpf(0.72, 1.0, p) - 0.020 * pow(absf(2.0 * t - 1.0), 5.0)  # päät roikkuvat hieman
		return [Vector3(0.008 * sin(t * 5.0 + siemen), y, (t - 0.5) * SAKKI_L), Vector3(l, 0.006 * sin(siemen * 1.7 + t * 4.0), 0), Vector3(0, SAKKI_T * p, 0)]))


## Säkki taittuneena olan yli: origo taitteen alapinnalla olan päällä, +X oikealle, +Y ylös, +Z taakse. Sokeri on valunut roikkuviin päihin.
const OLKA_R := 0.125
const OLKA_KULMA := 1.20


static func sakki_olalla() -> Node3D:
	return _sakkisolmu("SakkiOlalla", _sakkiverkko("sakki_olalla", olkakehys))


## Olalle taittuneen säkin poikkileikkaus kohdassa t (0 = suu edessä alhaalla): [keskikohta, puolileveys, puolipaksuus ulospäin].
static func olkakehys(t: float) -> Array:
	var s := (t - 0.5) * SAKKI_L
	var kaari := OLKA_R * OLKA_KULMA
	var a := clampf(s / OLKA_R, -OLKA_KULMA, OLKA_KULMA)
	var paa := smoothstep(0.02, 0.24, absf(s))
	var paks := lerpf(0.036, 0.060, paa)
	var suunta := Vector3(0, -sin(a), cos(a))
	var normaali := Vector3(0, cos(a), sin(a))
	var c := Vector3(0, 0.036 - OLKA_R, 0) + normaali * OLKA_R + suunta * (s - clampf(s, -kaari, kaari)) + normaali * (paks - 0.036)
	return [c, Vector3(lerpf(0.108, 0.170, paa) * (1.0 + 0.10 * smoothstep(0.26, 0.31, absf(s))), 0, 0), normaali * paks * maxf(_tayte(t), 0.05)]


## Avattu säkki pystyssä: alaosa täynnä, suu kääritty auki ja sokerissa peltikauha.
static func sakki_auki() -> Node3D:
	var n := _sakkisolmu("SakkiAuki", _sakkiverkko("sakki_auki", func(t: float) -> Array:
		var h := 0.40 * (1.0 - t)
		var l: float = lerpf(0.150, 0.172, smoothstep(0.0, 0.25, h)) * (1.0 if t < 0.94 else sqrt(maxf(1.0 - pow((t - 0.94) / 0.075, 2.0), 0.05)))
		var p: float = l * lerpf(0.74, 0.62, h / 0.40)
		return [Vector3(0.012 * sin(h * 9.0), h, 0.008 * sin(h * 7.0)), Vector3(l, 0, 0), Vector3(0, 0, p)], 0.32, 1.0))
	var suu := _solmu("Sakinsuu", func(m: Muoto) -> void:
		var paperi_ := _aine_paperi()
		var kehat := []
		for i in 40:
			var a := TAU * i / 40.0
			var u := _sakin_suu(a) + Vector3(-0.005, 0, 0.003)
			kehat.append(Muoto.soikio(u + Vector3(0, 0.396 + 0.006 * sin(a * 3.0 + 1.0), 0), Vector3(cos(a), 0, sin(a)) * 0.0135, Vector3(0, 0.023 + 0.005 * sin(a * 5.0), 0), 10, 2.4))
		m.hila(kehat, paperi_, true, 60.0)
		var renkaat := []
		for q: Array in [[0.99, 0.352], [0.75, 0.366], [0.45, 0.384], [0.2, 0.392], [0.01, 0.394]]:
			var r := PackedVector3Array()
			for i in 32:
				var a := TAU * i / 32.0
				r.append(_sakin_suu(a) * (float(q[0]) * 0.96) + Vector3(-0.005, float(q[1]) + 0.006 * sin(a * 2.0 + 0.7) * float(q[0]), 0.003))
			renkaat.append(r)
		m.hila(renkaat, Varusteet.kiilto(Color(0.93, 0.93, 0.92), 0.0, 0.75))
		# Kauha pystyssä sokerissa.
		m.tf = Transform3D(Basis(Vector3.RIGHT, 0.5) * Basis(Vector3.BACK, 0.35), Vector3(0.045, 0.39, 0.01))
		m.sorvi(Vector3(0, -0.02, 0), Vector3.UP, [Vector2(0.030, 0), Vector2(0.031, 0.055), Vector2(0.0295, 0.055), Vector2(0.0285, 0.0)], _aine("sinkki"), 18, 40.0)
		m.tanko(Vector3(0.0, 0.05, 0.030), Vector3(0, 0.155, 0.040), 0.0065, Tk._puu(Color(0.42, 0.28, 0.16)), 0.0055, 10)
		m.tf = Transform3D.IDENTITY)
	n.add_child(suu)
	return n


## Avatun säkin suun reunaviiva (sama superellipsi kuin _sakkiverkko:n yläpäässä).
static func _sakin_suu(a: float) -> Vector3:
	return Vector3(signf(cos(a)) * pow(absf(cos(a)), 2.0 / 2.7) * 0.171, 0, signf(sin(a)) * pow(absf(sin(a)), 2.0 / 2.7) * 0.106)


static func _aine_paperi() -> StandardMaterial3D:
	return Varusteet.kiilto(Color(0.80, 0.74, 0.61), 0.0, 0.9)


# --- Kuusenhavut ----------------------------------------------------------------------------------------------------

## Kuusen oksa lappeellaan: ruoto kaartuu +Z-suuntaan, sivuversot ja neulaset kolmioina. Origo ruodon keskellä alapinnalla.
static func havu(pituus: float, siemen := 1) -> Node3D:
	var nimi := "havu%.2f_%d" % [pituus, siemen]
	var v: ArrayMesh = Lukko.hae(_verkot, nimi)
	if v == null:
		v = _havuverkko(pituus, siemen)
		Lukko.aseta(_verkot, nimi, v)
	var mat: StandardMaterial3D = Lukko.hae(_aineet, "havu")
	if mat == null:
		mat = StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = 0.85
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		Lukko.aseta(_aineet, "havu", mat)
	var n := Node3D.new()
	n.name = "Havu"
	var mi := MeshInstance3D.new()
	mi.mesh = v
	mi.material_override = mat
	n.add_child(mi)
	return n


static func _havuverkko(pituus: float, siemen: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen * 131 + 7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kolmio := func(a: Vector3, b: Vector3, c: Vector3, vari: Color) -> void:
		var nrm := (b - a).cross(c - a).normalized()
		if nrm.y < 0.0:
			nrm = -nrm
		st.set_color(vari)
		st.set_normal((nrm + Vector3(0, 0.6, 0)).normalized())
		for p: Vector3 in [a, b, c]:
			st.add_vertex(p)
	var verso := func(a: Vector3, b: Vector3, paks: float, neula: float) -> void:
		var d := (b - a).normalized()
		var x := d.cross(Vector3.UP).normalized()
		var y := x.cross(d)
		var ruskea := Color(0.33, 0.22, 0.13)
		for k in 3:  # varsi: kolmisivuinen, kapenee kärkeen
			var u := x * cos(TAU * k / 3.0) + y * sin(TAU * k / 3.0)
			var w := x * cos(TAU * (k + 1) / 3.0) + y * sin(TAU * (k + 1) / 3.0)
			kolmio.call(a + u * paks, a + w * paks, b, ruskea)
		var maara := int(a.distance_to(b) / 0.0052)
		for i in maara:
			var t := (i + rng.randf()) / maara
			var c := a.lerp(b, t)
			for s: float in [-1.0, 1.0, 0.0]:  # kaksi sivuriviä ja päällimmäinen rivi
				var ulos := x * s + y * (0.25 if s != 0.0 else 1.0) + x * rng.randf_range(-0.35, 0.35) + y * rng.randf_range(-0.2, 0.2)
				var l := neula * rng.randf_range(0.8, 1.15) * (1.0 - 0.45 * t * t)
				var karki := c + (ulos.normalized() * 0.80 + d * 0.62).normalized() * l
				var lev := d * 0.0017
				kolmio.call(c - lev, c + lev, karki, Color(0.10, 0.23, 0.10).lerp(Color(0.26, 0.42, 0.17), clampf(t * 0.5 + rng.randf_range(-0.12, 0.3), 0.0, 1.0)))
	var kaari := func(t: float) -> Vector3:
		return Vector3(0.05 * pituus * sin(t * 2.4 + siemen), 0.02 + 0.035 * pituus * sin(PI * t), (t - 0.5) * pituus)
	for i in 6:
		verso.call(kaari.call(i / 6.0), kaari.call((i + 1) / 6.0), 0.0055 * (1.0 - i / 7.0), 0.017)
	var pareja := int(pituus / 0.062)
	for i in pareja:
		var t := 0.10 + 0.86 * float(i) / pareja
		for s: float in [-1.0, 1.0]:
			var a: Vector3 = kaari.call(t + 0.015 * s)
			var l := pituus * 0.40 * (1.0 - 0.72 * t) * rng.randf_range(0.85, 1.12)
			var d := Vector3(s * 0.80, -0.05, 0.60).normalized()
			var b := a + d * l + Vector3(0, -0.10 * l, 0)
			verso.call(a, b, 0.0028, 0.016)
			for q: float in [0.35, 0.62]:  # pikkuversot
				if l < 0.09:
					continue
				for s2: float in [-1.0, 1.0]:
					var a2 := a.lerp(b, q)
					verso.call(a2, a2 + d.rotated(Vector3.UP, 0.75 * s2) * l * 0.34 * (1.1 - q), 0.0018, 0.014)
	return st.commit()
