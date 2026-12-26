extends RefCounted
## 90-luvun järjestelmäkamera ja 70–210 mm työntözoomi karhukätkön kameralaudalla (karhu_game.gd). Mitat oikeista (runko 141 x 92 x 48 mm,
## objektiivi 151 mm, halkaisija 72 mm); merkki on keksitty. Kehys: origo rungon keskellä filmin tasolla, -Z katsottavaan päin, +Y ylös,
## etsin takana ylhäällä. Osat liikkuvat: "Vipu" (filmin siirto), "Rengas" (zoom liukuu ja tarkennus kiertyy), "Laukaisin".
## RUNKO ja PUTKI ovat käsien otteiden kehykset (akseli +Y) kuvakirkon kiikarin tapaan.

const Muoto := preload("res://scripts/muoto.gd")
const Kiikari := preload("res://scripts/kiikari.gd")

const ETSIN := Vector3(0, 0.047, 0.031)  # okulaarin keskipiste
const RUNKO := Transform3D(Basis(), Vector3(0.0365, -0.010, 0.002))  # oikea käsi rungon päässä: akseli pystyssä
const RUNKO_R := 0.040
const PEUKALO_R := 0.028
const PUTKI := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), Vector3(0, 0, -0.098))  # vasen käsi zoomirenkaalla
const PUTKI_R := 0.0365
const VIPU := Vector3(0.0475, 0.0445, 0.006)
const PITUUS := 0.196  # rungosta objektiivin eteen (m)


static func malli() -> Node3D:
	var n := Node3D.new()
	n.name = "Kamera"
	var musta: Material = Kiikari._aine(Color(0.032, 0.032, 0.034), 0.42)
	var nahka: Material = Kiikari._aine(Color(0.045, 0.043, 0.042), 0.85)
	var kromi: Material = Kiikari._aine(Color(0.66, 0.67, 0.68), 0.28, 0.75)
	var kumi: Material = Kiikari._aine(Color(0.04, 0.04, 0.042), 0.93)
	var valk: Material = Kiikari._aine(Color(0.90, 0.89, 0.85), 0.6)
	var puna: Material = Kiikari._aine(Color(0.80, 0.10, 0.07), 0.5)
	var lasi: Material = Kiikari._aine(Color(0.10, 0.05, 0.16), 0.03, 0.7)
	var m := Muoto.new()
	# Runko: pyöristetyt päät, nahkoitettu keskiosa, mustat ylä- ja pohjalevyt
	var kerros := func(y: float, lev: float, syv: float) -> PackedVector3Array:
		return Muoto.soikio(Vector3(0, y, 0), Vector3(lev, 0, 0), Vector3(0, 0, syv), 44, 6.0)
	m.loft([kerros.call(-0.046, 0.0665, 0.0165), kerros.call(-0.0445, 0.0695, 0.0188), kerros.call(-0.034, 0.0700, 0.0192)], musta)
	m.loft([kerros.call(-0.034, 0.0705, 0.0197), kerros.call(0.0235, 0.0705, 0.0197)], nahka, false)
	m.loft([kerros.call(0.0235, 0.0700, 0.0192), kerros.call(0.0355, 0.0695, 0.0188), kerros.call(0.0385, 0.0665, 0.0162)], musta)
	# Kahvakohouma rungon oikeassa päässä edessä
	m.loft([Muoto.soikio(Vector3(0.054, -0.032, -0.0185), Vector3(0.0115, 0, 0), Vector3(0, 0, 0.0050), 18, 3.0), Muoto.soikio(Vector3(0.054, 0.0, -0.0190), Vector3(0.0120, 0, 0), Vector3(0, 0, 0.0065), 18, 3.0),
		Muoto.soikio(Vector3(0.054, 0.022, -0.0185), Vector3(0.0115, 0, 0), Vector3(0, 0, 0.0045), 18, 3.0)], nahka)
	# Prismakotelo ja salamakenkä
	m.loft([Muoto.soikio(Vector3(0, 0.0365, 0.001), Vector3(0.0270, 0, 0), Vector3(0, 0, 0.0235), 24, 4.0), Muoto.soikio(Vector3(0, 0.050, 0.002), Vector3(0.0215, 0, 0), Vector3(0, 0, 0.0220), 24, 4.0),
		Muoto.soikio(Vector3(0, 0.0605, 0.004), Vector3(0.0130, 0, 0), Vector3(0, 0, 0.0150), 24, 4.0), Muoto.soikio(Vector3(0, 0.0620, 0.004), Vector3(0.0105, 0, 0), Vector3(0, 0, 0.0125), 24, 4.0)], musta)
	for s: float in [-1.0, 1.0]:
		m.levy(PackedVector2Array([Vector2(0.0620, -0.004), Vector2(0.0620, 0.015), Vector2(0.0650, 0.015), Vector2(0.0650, -0.004)]), 0.0012, 0.0004, kromi, s * 0.0095)
	m.tanko(Vector3(-0.0095, 0.0626, 0.005), Vector3(0.0095, 0.0626, 0.005), 0.0009, kromi)
	# Etsimen okulaari kumireunoineen
	m.loft([Muoto.soikio(ETSIN + Vector3(0, 0, -0.010), Vector3(0.0125, 0, 0), Vector3(0, 0.0090, 0), 22, 4.0), Muoto.soikio(ETSIN, Vector3(0.0130, 0, 0), Vector3(0, 0.0095, 0), 22, 4.0)], kumi)
	m.loft([Muoto.soikio(ETSIN + Vector3(0, 0, 0.0001), Vector3(0.0085, 0, 0), Vector3(0, 0.0055, 0), 22, 4.0), Muoto.soikio(ETSIN + Vector3(0, 0, 0.0004), Vector3(0.0080, 0, 0), Vector3(0, 0.0050, 0), 22, 4.0)], lasi)
	# Kelauskampi (vasen), valotusaikapyörä ja laskuri (oikea)
	m.sorvi(Vector3(-0.0505, 0.0380, 0.001), Vector3.UP, [Vector2(0, 0), Vector2(0.0118, 0), Vector2(0.0118, 0.0065), Vector2(0.0108, 0.0075), Vector2(0, 0.0075)], musta, 26)
	m.tanko(Vector3(-0.0590, 0.0463, 0.001), Vector3(-0.0430, 0.0463, 0.001), 0.0014, kromi)
	m.sorvi(Vector3(-0.0425, 0.0463, 0.001), Vector3.UP, [Vector2(0, 0), Vector2(0.0030, 0), Vector2(0.0030, 0.0050), Vector2(0, 0.0055)], kromi, 14)
	m.sorvi(Vector3(0.0290, 0.0380, 0.001), Vector3.UP, [Vector2(0, 0), Vector2(0.0092, 0), Vector2(0.0092, 0.0060), Vector2(0.0085, 0.0068), Vector2(0, 0.0068)], musta, 26)
	for i in 24:
		var a := i * TAU / 24.0
		m.tanko(Vector3(0.0290 + cos(a) * 0.0092, 0.0385, 0.001 + sin(a) * 0.0092), Vector3(0.0290 + cos(a) * 0.0092, 0.0438, 0.001 + sin(a) * 0.0092), 0.0005, kromi, -1.0, 4)
	for i in 8:
		var a := i * TAU / 8.0
		m.tanko(Vector3(0.0290 + cos(a) * 0.0060, 0.0449, 0.001 + sin(a) * 0.0060), Vector3(0.0290 + cos(a) * 0.0076, 0.0449, 0.001 + sin(a) * 0.0076), 0.0004, puna if i == 0 else valk, -1.0, 4)
	m.sorvi(Vector3(0.0630, 0.0383, 0.010), Vector3.UP, [Vector2(0, 0), Vector2(0.0048, 0), Vector2(0.0048, 0.0012), Vector2(0, 0.0014)], valk, 16)
	# Hihnan lenkit
	for s: float in [-1.0, 1.0]:
		m.jousi(Vector3(s * 0.0715, 0.030, -0.001), Vector3(s * 0.0715, 0.030, 0.0005), 0.0048, 0.0008, 1.0, kromi)
	# Objektiivin kiinnitys, himmenninrengas ja takaputki
	var e := Vector3(0, 0, -1)
	var o := Vector3(0, -0.004, -0.0185)
	m.sorvi(o, e, [Vector2(0, 0), Vector2(0.0318, 0), Vector2(0.0322, 0.004)], kromi, 40)
	m.sorvi(o + e * 0.004, e, [Vector2(0.0322, 0), Vector2(0.0332, 0.0015), Vector2(0.0332, 0.0110), Vector2(0.0318, 0.0120)], musta, 40)
	for i in 30:
		var a := i * TAU / 30.0
		var d := Vector3(cos(a), sin(a), 0) * 0.0332
		m.tanko(o + d + e * 0.0065, o + d + e * 0.0145, 0.0007, musta, -1.0, 4)
	m.sorvi(o + e * 0.016, e, [Vector2(0.0312, 0), Vector2(0.0312, 0.118)], musta, 40)
	for i in 7:  # polttovälien viivat takaputkessa (jäävät näkyviin renkaan liukuessa)
		var a := PI / 2.0 + (i - 3) * 0.16
		m.tanko(o + Vector3(cos(a), sin(a), 0) * 0.0313 + e * 0.018, o + Vector3(cos(a), sin(a), 0) * 0.0313 + e * 0.030, 0.0004, puna if i == 3 else valk, -1.0, 4)
	m.solmu(n, "Runko")
	# Zoomi- ja tarkennusrengas etuosineen: liukuu eteen- ja taaksepäin
	var r := Node3D.new()
	r.name = "Rengas"
	r.position = o
	n.add_child(r)
	var z := Muoto.new()
	z.sorvi(e * 0.050, e, [Vector2(0.0316, 0), Vector2(0.0350, 0.0010), Vector2(0.0356, 0.0030)], musta, 44)
	z.sorvi(e * 0.053, e, [Vector2(0.0358, 0), Vector2(0.0365, 0.0010), Vector2(0.0365, 0.0550), Vector2(0.0358, 0.0560)], kumi, 44)
	for i in 13:  # kumirenkaan urat
		z.jousi(e * (0.056 + i * 0.0040), e * (0.05605 + i * 0.0040), 0.0365, 0.0007, 1.0, kumi)
	z.sorvi(e * 0.109, e, [Vector2(0.0355, 0), Vector2(0.0360, 0.002), Vector2(0.0360, 0.030), Vector2(0.0366, 0.032), Vector2(0.0366, 0.040)], musta, 44)
	z.jousi(e * 0.113, e * 0.11305, 0.0361, 0.0006, 1.0, puna)
	# Vastavalosuoja ja etulinssi
	z.sorvi(e * 0.149, e, [Vector2(0.0366, 0), Vector2(0.0392, 0.002), Vector2(0.0404, 0.034), Vector2(0.0396, 0.035), Vector2(0.0380, 0.033), Vector2(0.0360, 0.004), Vector2(0.0330, 0.002)], musta, 44)
	z.sorvi(e * 0.142, e, [Vector2(0.0330, 0), Vector2(0.0230, 0.0040), Vector2(0.0110, 0.0060), Vector2(0, 0.0066)], lasi, 34, 80.0)
	z.solmu(r, "Rengasosa")
	# Laukaisin ja filminsiirtovipu omina solmuinaan
	var l := Node3D.new()
	l.name = "Laukaisin"
	l.position = VIPU + Vector3(0, 0.0065, 0)
	n.add_child(l)
	var q := Muoto.new()
	q.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(0.0050, 0), Vector2(0.0050, 0.0022), Vector2(0.0040, 0.0028), Vector2(0, 0.0022)], kromi, 18)
	q.solmu(l, "Nappi")
	var v := Node3D.new()
	v.name = "Vipu"
	v.position = VIPU
	n.add_child(v)
	var w := Muoto.new()
	w.sorvi(Vector3(0, -0.0065, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.0098, 0), Vector2(0.0098, 0.0110), Vector2(0.0090, 0.0120), Vector2(0, 0.0120)], musta, 26)
	w.loft([Muoto.soikio(Vector3(0.002, 0.0020, 0.004), Vector3(0, 0.0018, 0), Vector3(0.0042, 0, -0.0042), 12, 3.0), Muoto.soikio(Vector3(0.012, 0.0020, 0.0135), Vector3(0, 0.0018, 0), Vector3(0.0030, 0, -0.0042), 12, 3.0),
		Muoto.soikio(Vector3(0.024, 0.0010, 0.0185), Vector3(0, 0.0032, 0), Vector3(0.0008, 0, -0.0042), 12, 3.0), Muoto.soikio(Vector3(0.0300, 0.0010, 0.0190), Vector3(0, 0.0026, 0), Vector3(0.0004, 0, -0.0030), 12, 3.0)], musta)
	w.solmu(v, "Vipuosa")
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# Merkki prisman otsassa ja objektiivin renkaassa (keksitty)
	var t := Label3D.new()
	t.text = "KAINO"
	t.font_size = 64
	t.pixel_size = 0.00011
	t.modulate = Color(0.92, 0.92, 0.9)
	t.position = Vector3(0, 0.0470, -0.0222)
	t.rotation = Vector3(0.22, PI, 0)
	n.add_child(t)
	return n


## Zoomi 0..1 (70..210 mm) ja tarkennus 0..1: rengas liukuu 28 mm ja kiertyy.
static func aseta(n: Node3D, zoomi: float, tarkennus: float, vipu := 0.0, painettu := 0.0) -> void:
	var r: Node3D = n.get_node("Rengas")
	r.position.z = -0.0185 + 0.014 - 0.028 * (1.0 - zoomi)
	r.rotation.z = -0.9 + 1.8 * tarkennus
	(n.get_node("Vipu") as Node3D).rotation.y = -2.1 * vipu
	(n.get_node("Laukaisin") as Node3D).position.y = VIPU.y + 0.0065 - 0.0016 * painettu


## Hernepussi: kangaspussi, johon objektiivi painuu (kouru z-akselin suunnassa). Pehmeä osa: esineet saavat upota siihen.
static func hernepussi(vari := Color(0.30, 0.31, 0.19)) -> Node3D:
	var n := Node3D.new()
	n.name = "Hernepussi"
	n.set_meta("pehmea", true)
	var kangas: Material = load("res://scripts/kalusteet.gd").kangas(vari, 0, vari.darkened(0.2), Color.BLACK, 0.02, 0.4)
	var g := []
	for i in 21:
		var rivi := PackedVector3Array()
		var u := i / 20.0 * 2.0 - 1.0
		for j in 32:
			var a := j / 31.0 * TAU
			var kapea := pow(maxf(1.0 - pow(absf(u), 4.0), 0.0), 0.45)
			var x := u * 0.125
			var y := 0.036 * sin(a) * kapea + 0.036
			var z := 0.078 * cos(a) * kapea * (1.0 + 0.05 * sin(u * 9.0))
			y -= 0.026 * exp(-pow(x / 0.044, 2.0)) * smoothstep(0.0, 1.0, sin(a))  # objektiivin painama kouru
			y += 0.0025 * sin(x * 90.0 + cos(a) * 5.0) * maxf(sin(a), 0.0)
			rivi.append(Vector3(x, maxf(y, 0.0), z))
		g.append(rivi)
	var m := Muoto.new()
	m.hila(g, kangas, true)
	m.solmu(n, "Pussi")
	(n.get_child(0) as Node).set_meta("pehmea", true)
	return n


## Filmirullan muovipurkki (kansi harmaa).
static func filmipurkki() -> Node3D:
	var n := Node3D.new()
	var m := Muoto.new()
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(0.0152, 0), Vector2(0.0158, 0.001), Vector2(0.0158, 0.044)], Kiikari._aine(Color(0.06, 0.06, 0.065), 0.4), 24)
	m.sorvi(Vector3(0, 0.044, 0), Vector3.UP, [Vector2(0.0158, 0), Vector2(0.0170, 0.0005), Vector2(0.0170, 0.0060), Vector2(0.0160, 0.0070), Vector2(0, 0.0070)], Kiikari._aine(Color(0.62, 0.63, 0.62), 0.5), 24)
	m.solmu(n, "Purkki")
	return n
