extends RefCounted
## Mökin pihan käsityökalut (V-929): halkaisukirves, kaarisaha, talikko, jakoavain, tikka, mato-onki ja vesikiulu. Käyttäjät: Santun
## puuhat (santtu_tyo.gd) ja pihalla odottavat työkalut (mokki.gd). Esikuvat: docs/tekijanoikeudet.md.
## Kehys: varsi +Y kädestä poispäin (docs/ote.md), ellei funktion kohdalla sanota muuta. Verkot ovat välimuistissa.

const B := preload("res://scripts/build.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Lukko := preload("res://scripts/lukko.gd")
const Puupinta := preload("res://scripts/puupinta.gd")
const Varusteet := preload("res://scripts/porukan_varusteet.gd")

const KIRVES_PITUUS := 0.74
const KIRVES_PAA := 0.70  # terän keskikorkeus varrella
const KIRVES_R := 0.0165
const SAHA_TERA := 0.61  # 24 tuuman terä: takatappi x = 0, etutappi x = SAHA_TERA
const SAHA_R := 0.0125
const SAHA_KAHVA := Vector3(-0.012, 0.095, 0)  # oikean käden ote takapystyssä
const SAHA_ETU := Vector3(0.43, 0.187, 0)  # vasemman käden ote kaaren päällä
const TALIKKO_KARKI := 1.13  # piikkien kärki D-kahvan keskeltä
const TALIKKO_R := 0.0165
const TALIKKO_KAHVA_R := 0.0145
const AVAIN_R := 0.0115
const TIKKA_R := 0.0036
const ONKI_R := 0.0125
const KIULU_KAHVA_R := 0.013  # kanto.gd KAHVA_R

const HALKO_R := 0.078  # pölkylle nostettava halko

const SIVUUN := Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(1, 0, 0))  # Muoto.levy: silhuetti (x, y) XY-tasoon, paksuus Z

const VARSI := Color(0.66, 0.47, 0.27)
const KIMMET := [Color(0.60, 0.43, 0.25), Color(0.54, 0.37, 0.21), Color(0.65, 0.48, 0.30)]

static var _verkot := {}
static var _aineet := {}


static func _aine(nimi: String) -> ShaderMaterial:
	var m: ShaderMaterial = Lukko.hae(_aineet, nimi)
	if m == null:
		var o: Dictionary = {
			"oranssi": {"vari": Color(0.86, 0.24, 0.03), "karheus": 0.38, "lika": 0.35, "lohkeama": 0.45, "pohja": Color(0.34, 0.33, 0.32)},
			"punainen": {"vari": Color(0.50, 0.05, 0.035), "karheus": 0.5, "lika": 0.5, "lohkeama": 0.75, "pohja": Color(0.24, 0.23, 0.22)},
			"vihrea": {"vari": Color(0.07, 0.22, 0.10), "karheus": 0.42, "lika": 0.5, "lohkeama": 0.55, "pohja": Color(0.33, 0.28, 0.24)},
			"valkoinen": {"vari": Color(0.78, 0.77, 0.72), "karheus": 0.45, "lika": 0.5},
			"musta": {"vari": Color(0.05, 0.05, 0.052), "karheus": 0.5, "lika": 0.4, "lohkeama": 0.35, "pohja": Color(0.3, 0.29, 0.28)},
			"teras": {"vari": Color(0.46, 0.46, 0.46), "karheus": 0.4, "metalli": 0.7, "lika": 0.4, "ruoste": 0.12},
			"multa": {"vari": Color(0.36, 0.34, 0.32), "karheus": 0.6, "metalli": 0.45, "lika": 0.9, "ruoste": 0.42},
			"fosfaatti": {"vari": Color(0.125, 0.125, 0.13), "karheus": 0.42, "metalli": 0.5, "lika": 0.35, "lohkeama": 0.3, "pohja": Color(0.45, 0.45, 0.45)},
			"vanne": {"vari": Color(0.20, 0.185, 0.17), "karheus": 0.55, "metalli": 0.5, "lika": 0.5, "ruoste": 0.45},
		}[nimi]
		m = B.shader_mat("res://shaders/leikkuri.gdshader", o)
		Lukko.aseta(_aineet, nimi, m)
	return m


## Suorasyinen puu: syyt akselin Y suuntaan.
static func _puu(vari: Color, siemen := 0.0, karheus := 0.6) -> ShaderMaterial:
	var avain := "puu%s/%.1f" % [vari.to_html(), siemen]
	var m: ShaderMaterial = Lukko.hae(_aineet, avain)
	if m == null:
		m = B.shader_mat("res://shaders/lauta.gdshader", {"vari": vari, "akseli": Vector3.UP, "karheus": karheus, "siemen": siemen})
		Lukko.aseta(_aineet, avain, m)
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


static func _kiilto(c := Color(0.74, 0.76, 0.78), karheus := 0.26) -> StandardMaterial3D:
	return Varusteet.kiilto(c, 0.9, karheus)


## Litteä kaksipuolinen kolmio XY-tasossa korkeudella ±z (sahan ja kirveen ohuet reunat).
static func _kolmio2(m: Muoto, a: Vector2, b: Vector2, c: Vector2, z: float, mat: Material) -> void:
	var o := m._pinta(mat)
	for s: float in [-1.0, 1.0]:
		var n := Vector3(0, 0, s)
		Muoto._kolmio(o, Vector3(a.x, a.y, s * z), Vector3(b.x, b.y, s * z), Vector3(c.x, c.y, s * z), n, n, n)


## Halkaisukirves: kaareva koivuvarsi (y 0 = varren pää), kiilamainen taottu pää, josta punainen maali on kulunut, ja hiottu terä +X:ään.
static func kirves() -> Node3D:
	return _solmu("Halkaisukirves", func(m: Muoto) -> void:
		var varsi := []
		for q: Array in [[0.0, 0.012, 0.0170, 0.0120], [0.010, 0.012, 0.0235, 0.0145], [0.040, 0.008, 0.0215, 0.0140], [0.085, 0.0, 0.0175, 0.0128],
				[0.20, -0.007, 0.0178, 0.0130], [0.36, -0.006, 0.0185, 0.0132], [0.52, 0.0, 0.0200, 0.0135], [0.64, 0.002, 0.0235, 0.0130],
				[0.725, 0.002, 0.0235, 0.0125], [KIRVES_PITUUS, 0.002, 0.0225, 0.0118]]:
			varsi.append(Muoto.soikio(Vector3(q[1], q[0], 0), Vector3(q[2], 0, 0), Vector3(0, 0, q[3]), 18, 2.4))
		m.loft(varsi, _puu(VARSI))
		m.tanko(Vector3(-0.006, KIRVES_PITUUS - 0.004, 0), Vector3(-0.006, KIRVES_PITUUS + 0.001, 0), 0.0045, _aine("teras"))  # kiila
		# Pää: hamara, silmä ja leviävä kiila.
		m.tf = Transform3D(SIVUUN, Vector3.ZERO)
		var paa := Muoto.pyorista([[Vector2(-0.052, 0.664), 0.006], [Vector2(-0.054, 0.728), 0.006], [Vector2(0.030, 0.731), 0.015],
			[Vector2(0.118, 0.752), 0.003], [Vector2(0.131, 0.700), 0.05], [Vector2(0.116, 0.646), 0.003], [Vector2(0.034, 0.666), 0.015]], 0.006, 5)
		# Posket: paksu hamara, silmän kohdalla pullistuma, terää kohti ohenee koverasti.
		var paksuus := func(p: Vector2) -> float:
			var t := smoothstep(0.018, 0.128, p.x)
			return lerpf(0.0265 + 0.0035 * exp(-pow(p.x / 0.022, 2.0)), 0.0012, pow(t, 0.72))
		m.levy(paa, paksuus, 0.0012, _aine("punainen"), 0.0, 3)
		m.tf = Transform3D.IDENTITY
		# Hiottu teränsuu kiiltää molemmin puolin.
		var kaari := PackedVector2Array()
		for k in 13:
			var f := k / 12.0
			kaari.append(Vector2(0.1175 + 0.0135 * sin(PI * f), lerpf(0.6475, 0.7505, f)))
		for k in 12:
			var s0 := Vector2(kaari[k].x - 0.017, lerpf(kaari[k].y, 0.70, 0.05))
			var s1 := Vector2(kaari[k + 1].x - 0.017, lerpf(kaari[k + 1].y, 0.70, 0.05))
			for s: float in [-1.0, 1.0]:
				var o := m._pinta(_kiilto())
				var n := Vector3(0.22, 0, s).normalized()
				var w0: float = paksuus.call(s0) + 0.0006
				var a := Vector3(kaari[k].x + 0.001, kaari[k].y, s * 0.0003)
				var b := Vector3(kaari[k + 1].x + 0.001, kaari[k + 1].y, s * 0.0003)
				Muoto._kolmio(o, a, b, Vector3(s1.x, s1.y, s * w0), n, n, n)
				Muoto._kolmio(o, a, Vector3(s1.x, s1.y, s * w0), Vector3(s0.x, s0.y, s * w0), n, n, n))


## Kaarisaha 24": oranssi putkikaari, valkoinen kiristysvipu ja hammastettu terä. Terä on x-akselilla (taka 0, etu tera), kaari +Y.
## Pidempi terä (30" = 0,76 m, saw_game.gd) venyttää kaaren suoraa osaa ja korkeus pystyjä; silloin vipu on etupäässä, jotta
## molemmat kädet mahtuvat takapystyyn.
static func kaarisaha(tera := SAHA_TERA, korkeus := 0.205) -> Node3D:
	var pitka := tera > SAHA_TERA + 0.01
	return _solmu("Kaarisaha" if not pitka else "Kaarisaha_%d_%d" % [roundi(tera * 1000.0), roundi(korkeus * 1000.0)], func(m: Muoto) -> void:
		var maali := _aine("oranssi")
		m.putki([Vector3(0.0, 0.006, 0), Vector3(-0.009, 0.045, 0), Vector3(-0.012, 0.095, 0), Vector3(-0.007, 0.150, 0), Vector3(0.026, 0.193, 0), Vector3(0.080, 0.205, 0),
			Vector3(0.20, 0.200, 0), Vector3(0.36, 0.191, 0), Vector3(0.50, 0.181, 0), Vector3(0.565, 0.160, 0), Vector3(0.598, 0.115, 0), Vector3(0.609, 0.055, 0), Vector3(SAHA_TERA, 0.006, 0)].map(func(q: Vector3) -> Vector3:
				return Vector3(q.x + (tera - SAHA_TERA) * clampf((q.x - 0.08) / 0.42, 0.0, 1.0), q.y if q.y < 0.05 else 0.05 + (q.y - 0.05) * (korkeus - 0.05) / 0.155, 0)),
			SAHA_R, maali, 14, 6)
		# Litistetyt päät, joiden halkiossa terä on tapeilla.
		for x: float in [0.0, tera]:
			m.loft([Muoto.soikio(Vector3(x, 0.040, 0), Vector3(0.0122, 0, 0), Vector3(0, 0, 0.0122), 16, 2.2), Muoto.soikio(Vector3(x, 0.018, 0), Vector3(0.0150, 0, 0), Vector3(0, 0, 0.0085), 16, 3.0),
				Muoto.soikio(Vector3(x, -0.014, 0), Vector3(0.0145, 0, 0), Vector3(0, 0, 0.0075), 16, 3.4)], maali)
			m.tanko(Vector3(x, 0.0, -0.0115), Vector3(x, 0.0, 0.0115), 0.0034, _aine("teras"), -1.0, 12)
			for s: float in [-1.0, 1.0]:
				m.tanko(Vector3(x, 0.0, s * 0.0078), Vector3(x, 0.0, s * 0.0110), 0.0062, _aine("teras"), -1.0, 6)  # mutteri
		if pitka:
			m.tf = Transform3D(Basis(Vector3.UP, PI), Vector3(tera, 0, 0))
		# Kiristysvipu takapystyn ulkopuolella (−X), nivel alapäässä.
		m.loft([Muoto.soikio(Vector3(-0.0185, 0.004, 0), Vector3(0.0045, 0, 0), Vector3(0, 0, 0.0100), 14, 3.0), Muoto.soikio(Vector3(-0.0255, 0.030, 0), Vector3(0.0040, 0, 0), Vector3(0, 0, 0.0115), 14, 3.0),
			Muoto.soikio(Vector3(-0.0300, 0.052, 0), Vector3(0.0032, 0, 0), Vector3(0, 0, 0.0105), 14, 3.0), Muoto.soikio(Vector3(-0.0340, 0.062, 0), Vector3(0.0024, 0, 0), Vector3(0, 0, 0.0085), 14, 3.0)], _aine("valkoinen"))
		m.tanko(Vector3(-0.016, 0.006, -0.0125), Vector3(-0.016, 0.006, 0.0125), 0.0030, _aine("teras"), -1.0, 10)
		m.tf = Transform3D.IDENTITY
		# Terä: selkä y = 0,008, hampaat alaspäin neljän ryhmissä ja välissä purunpoistohammas.
		var teras := _kiilto(Color(0.60, 0.62, 0.64), 0.34)
		var a := 0.004
		var l := tera - 0.004
		var o := m._pinta(teras)
		for s: float in [-1.0, 1.0]:
			var n := Vector3(0, 0, s)
			Muoto._kolmio(o, Vector3(a, 0.008, s * 0.0006), Vector3(l, 0.008, s * 0.0006), Vector3(l, -0.008, s * 0.0006), n, n, n)
			Muoto._kolmio(o, Vector3(a, 0.008, s * 0.0006), Vector3(l, -0.008, s * 0.0006), Vector3(a, -0.008, s * 0.0006), n, n, n)
		var x := a + 0.012
		var i := 0
		while x < l - 0.018:
			if i % 5 == 4:  # purunpoistohammas: kaksi lyhyttä kärkeä leveän kolon välissä
				for d: float in [0.0035, 0.0085]:
					_kolmio2(m, Vector2(x + d - 0.0022, -0.008), Vector2(x + d + 0.0022, -0.008), Vector2(x + d, -0.0135), 0.0006, teras)
				x += 0.012
			else:
				_kolmio2(m, Vector2(x, -0.008), Vector2(x + 0.0072, -0.008), Vector2(x + 0.0036, -0.0155), 0.0009 if i % 2 else 0.0005, teras)
				x += 0.0076
			i += 1)


## Talikko: D-kahva (poikkipuu X-suuntaan origossa), koivuvarsi, teräsholkki ja neljä kaarevaa piikkiä. Piikit kaartuvat +Z:aan (lapion kovera puoli −Z).
static func talikko() -> Node3D:
	return _solmu("Talikko", func(m: Muoto) -> void:
		var musta := _aine("musta")
		m.sorvi(Vector3(-0.052, 0, 0), Vector3.RIGHT, [Vector2(0, 0), Vector2(0.0125, 0), Vector2(0.0140, 0.004), Vector2(TALIKKO_KAHVA_R, 0.052), Vector2(0.0140, 0.100), Vector2(0.0125, 0.104), Vector2(0, 0.104)], Varusteet.visa(), 18)
		for s: float in [-1.0, 1.0]:
			m.loft([Muoto.soikio(Vector3(s * 0.0570, -0.018, 0), Vector3(0.0045, 0, 0), Vector3(0, 0, 0.0125), 14, 2.6), Muoto.soikio(Vector3(s * 0.0580, 0.0, 0), Vector3(0.0055, 0, 0), Vector3(0, 0, 0.0165), 14, 2.6),
				Muoto.soikio(Vector3(s * 0.0560, 0.030, 0), Vector3(0.0050, 0, 0), Vector3(0, 0, 0.0130), 14, 2.6), Muoto.soikio(Vector3(s * 0.0400, 0.068, 0), Vector3(0.0062, 0.003, 0), Vector3(0, 0, 0.0115), 14, 2.6),
				Muoto.soikio(Vector3(s * 0.0140, 0.100, 0), Vector3(0.0100, 0.006, 0), Vector3(0, 0, 0.0130), 14, 2.6)], musta)
			m.tanko(Vector3(s * 0.0600, 0, 0), Vector3(s * 0.0655, 0, 0), 0.0055, _aine("teras"), 0.0042, 12)
		m.sorvi(Vector3(0, 0.090, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.0170, 0), Vector2(0.0200, 0.008), Vector2(0.0195, 0.070), Vector2(0.0178, 0.074), Vector2(0.0160, 0.074)], musta, 18)
		var varsi := []
		for q: Array in [[0.150, 0.0, 0.0162], [0.30, 0.001, 0.0165], [0.50, 0.002, 0.0168], [0.66, 0.001, 0.0172], [0.76, 0.0, 0.0165]]:
			varsi.append(Muoto.soikio(Vector3(0, q[0], q[1]), Vector3(q[2], 0, 0), Vector3(0, 0, q[2]), 18))
		m.loft(varsi, _puu(VARSI))
		# Holkki ja niitit, siitä haarukan niska.
		var rauta := _aine("multa")
		m.sorvi(Vector3(0, 0.660, 0), Vector3.UP, [Vector2(0.0172, 0), Vector2(0.0190, 0.001), Vector2(0.0190, 0.110), Vector2(0.0125, 0.165), Vector2(0.0110, 0.195), Vector2(0, 0.195)], rauta, 18)
		for y: float in [0.690, 0.735]:
			for s: float in [-1.0, 1.0]:
				m.sorvi(Vector3(0, y, s * 0.0185), Vector3(0, 0, s), [Vector2(0.0042, 0), Vector2(0.0034, 0.0016), Vector2(0, 0.0022)], _aine("teras"), 10)
		# Piikit: ulommat lähtevät hartiasta kaartuen, kaikki kaartuvat hieman ja teroittuvat.
		for s: float in [-1.0, 1.0]:
			var ulko := [Vector3(0, 0.846, 0), Vector3(s * 0.045, 0.852, 0), Vector3(s * 0.082, 0.862, 0.001), Vector3(s * 0.098, 0.892, 0.004), Vector3(s * 0.100, 0.960, 0.013), Vector3(s * 0.100, 1.050, 0.020), Vector3(s * 0.099, TALIKKO_KARKI, 0.016)]
			var sisa := [Vector3(s * 0.020, 0.852, 0), Vector3(s * 0.032, 0.868, 0.001), Vector3(s * 0.034, 0.892, 0.004), Vector3(s * 0.034, 0.960, 0.013), Vector3(s * 0.034, 1.050, 0.020), Vector3(s * 0.034, TALIKKO_KARKI, 0.016)]
			for piikki: Array in [ulko, sisa]:
				m.putki(piikki, func(t: float) -> float: return lerpf(0.0068, 0.0052, t) if t < 0.86 else lerpf(0.0052, 0.0008, (t - 0.86) / 0.14), rauta, 10, 6))


## Jakoavain 8": fosfatoitu runko, uritettu varsi ja reikä, liikkuva leuka ja kierukka. Origo otteen keskellä, leuat +Y:ssä.
static func jakoavain() -> Node3D:
	return _solmu("Jakoavain", func(m: Muoto) -> void:
		var musta := _aine("fosfaatti")
		var kirkas := _kiilto(Color(0.56, 0.57, 0.58), 0.32)
		m.tf = Transform3D(SIVUUN, Vector3.ZERO)
		var varsi := Muoto.pyorista([[Vector2(-0.0125, -0.080), 0.011], [Vector2(-0.0095, 0.020), 0.03], [Vector2(-0.0110, 0.052), 0.03], [Vector2(-0.0250, 0.078), 0.010], [Vector2(-0.0275, 0.108), 0.006],
			[Vector2(-0.0200, 0.127), 0.004], [Vector2(-0.0100, 0.129), 0.002], [Vector2(-0.0070, 0.100), 0.004], [Vector2(0.0225, 0.0925), 0.004], [Vector2(0.0245, 0.080), 0.008], [Vector2(0.0110, 0.050), 0.03],
			[Vector2(0.0095, 0.020), 0.03], [Vector2(0.0125, -0.080), 0.011]], 0.006, 5)
		m.levy(varsi, func(p: Vector2) -> float: return lerpf(0.0048, 0.0078, smoothstep(0.03, 0.075, p.y)), 0.0016, musta, 0.0, 3)
		# Liikkuva leuka johteessaan.
		var leuka := Muoto.pyorista([[Vector2(-0.0025, 0.0975), 0.001], [Vector2(0.0010, 0.1250), 0.003], [Vector2(0.0100, 0.1240), 0.006], [Vector2(0.0265, 0.0985), 0.004], [Vector2(0.0265, 0.0900), 0.002], [Vector2(-0.0025, 0.0905), 0.001]], 0.002, 4)
		m.levy(leuka, 0.0070, 0.0010, kirkas, 0.0, 3)
		m.tf = Transform3D.IDENTITY
		# Varren painettu ura (I-poikkileikkaus) ja ripustusreikä: tummat upotukset molemmin puolin.
		for s: float in [-1.0, 1.0]:
			m.loft([Muoto.soikio(Vector3(0, -0.050, s * 0.0044), Vector3(0.0052, 0, 0), Vector3(0, 0, 0.0008), 14, 3.0), Muoto.soikio(Vector3(0, 0.044, s * 0.0052), Vector3(0.0050, 0, 0), Vector3(0, 0, 0.0008), 14, 3.0)], _aine("musta"))
			m.sorvi(Vector3(0, -0.0665, s * 0.0040), Vector3(0, 0, s), [Vector2(0.0078, 0), Vector2(0.0078, 0.0010), Vector2(0.0056, 0.0016), Vector2(0.0054, 0.0)], kirkas, 18)
			m.sorvi(Vector3(0, -0.0665, s * 0.0042), Vector3(0, 0, s), [Vector2(0.0056, 0.0), Vector2(0, 0.0002)], _aine("musta"), 18)
		# Kierukka ikkunassaan.
		m.tanko(Vector3(-0.0030, 0.0790, 0), Vector3(0.0150, 0.0835, 0), 0.0060, kirkas, -1.0, 16)
		for k in 6:
			var c := Vector3(-0.0030, 0.0790, 0).lerp(Vector3(0.0150, 0.0835, 0), (k + 0.5) / 6.0)
			m.sorvi(c - Vector3(0.0009, 0.0002, 0), Vector3(0.0018, 0.00045, 0), [Vector2(0.0060, 0), Vector2(0.0088, 0.0004), Vector2(0.0088, 0.0014), Vector2(0.0060, 0.0018)], kirkas, 18))


## Tikka: teräskärki +Y:hyn, pyälletty messinkirunko (origo rungon keskellä), varsi ja neljä siipeä.
static func tikka(vari := Color(0.72, 0.06, 0.05)) -> Node3D:
	return _solmu("Tikka_" + vari.to_html(false), func(m: Muoto) -> void:
		var messinki := _kiilto(Color(0.72, 0.55, 0.27), 0.34)
		var runko := [Vector2(0.0011, -0.026), Vector2(0.0026, -0.026), Vector2(0.0031, -0.022)]
		for k in 9:  # pyällyksen renkaat
			var y := -0.018 + k * 0.0037
			runko.append_array([Vector2(TIKKA_R, y), Vector2(TIKKA_R, y + 0.0022), Vector2(0.0030, y + 0.0026), Vector2(0.0030, y + 0.0034)])
		runko.append_array([Vector2(0.0031, 0.019), Vector2(0.0024, 0.025), Vector2(0.0012, 0.027)])
		m.sorvi(Vector3.ZERO, Vector3.UP, runko, messinki, 14, 30.0)
		m.tanko(Vector3(0, 0.026, 0), Vector3(0, 0.060, 0), 0.0011, _kiilto(Color(0.70, 0.72, 0.74), 0.2), 0.0001, 8)
		var musta := _aine("musta")
		m.tanko(Vector3(0, -0.026, 0), Vector3(0, -0.068, 0), 0.0021, musta, 0.0024, 10)
		var siipi := Varusteet.kiilto(vari, 0.0, 0.45)
		for k in 4:
			var d := Vector3.RIGHT.rotated(Vector3.UP, PI / 4.0 + k * PI / 2.0)
			var n := d.cross(Vector3.UP)
			var o := m._pinta(siipi)
			var p := [Vector3(0, -0.058, 0) + d * 0.0018, Vector3(0, -0.068, 0) + d * 0.0165, Vector3(0, -0.091, 0) + d * 0.0175, Vector3(0, -0.098, 0) + d * 0.010, Vector3(0, -0.097, 0) + d * 0.0004]
			for s: float in [-1.0, 1.0]:
				for t in 3:
					Muoto._kolmio(o, p[0] + n * s * 0.0002, p[t + 1] + n * s * 0.0002, p[t + 2] + n * s * 0.0002, n * s, n * s, n * s))


## Mato-onki: bambuvapa (+Y, origo otteessa, tyvi −0,28), joka taipuu kärjestä −Z:aan päin. PITUUS on otteesta kärkeen.
const ONKI_PITUUS := 2.9
const ONKI_TAIPUMA := 0.16


static func onki_kohta(s: float) -> Vector3:
	return Vector3(0, s * ONKI_PITUUS, -ONKI_TAIPUMA * pow(maxf(s, 0.0), 2.4))


static func onki() -> Node3D:
	return _solmu("Onki", func(m: Muoto) -> void:
		var bambu := Varusteet._aine(0, Color(0.74, 0.58, 0.30), Color(0.50, 0.33, 0.13), 0.35)
		var solmu := Varusteet.kiilto(Color(0.36, 0.23, 0.10), 0.0, 0.5)
		var sade := func(s: float) -> float: return lerpf(ONKI_R, 0.0022, pow(clampf(s, 0.0, 1.0), 0.85))
		var renkaat := []
		for k in 25:
			var s := lerpf(-0.28 / ONKI_PITUUS, 1.0, k / 24.0)
			var r: float = sade.call(s)
			renkaat.append(Muoto.soikio(onki_kohta(s), Vector3(r, 0, 0), Vector3(0, 0, r), 12))
		m.loft(renkaat, bambu)
		# Bambun nivelet, tiheämmässä kärkeä kohti.
		var s := -0.28 / ONKI_PITUUS + 0.035
		while s < 0.97:
			if absf(s) > 0.02:  # ei nyrkin alle
				var r: float = sade.call(s)
				var p := onki_kohta(s)
				var d := (onki_kohta(s + 0.01) - p).normalized()
				m.sorvi(p - d * 0.003, d, [Vector2(r, 0), Vector2(r * 1.16 + 0.0004, 0.002), Vector2(r * 1.05, 0.0033), Vector2(r * 1.13 + 0.0003, 0.0046), Vector2(r, 0.0062)], solmu, 12)
			s += lerpf(0.088, 0.050, clampf(s, 0.0, 1.0))
		# Siima on kierretty vavan ympärille tyveen ja solmittu kärkeen.
		var siima := Varusteet.kiilto(Color(0.80, 0.82, 0.80), 0.0, 0.3)
		for k in 9:
			m.sorvi(onki_kohta(0.058) + Vector3(0, k * 0.0016, 0), Vector3(0.05, 1, 0), [Vector2(0.0118, 0), Vector2(0.0124, 0.0004), Vector2(0.0118, 0.0009)], siima, 12))


## Koho: korkkinen, punavalkoinen, tikku läpi. Origo vesirajassa.
static func koho() -> Node3D:
	return _solmu("Koho", func(m: Muoto) -> void:
		var pun := Varusteet.kiilto(Color(0.80, 0.07, 0.04), 0.0, 0.28)
		var valk := Varusteet.kiilto(Color(0.90, 0.88, 0.82), 0.0, 0.3)
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0125, 0.0), Vector2(0.0120, 0.006), Vector2(0.0090, 0.014), Vector2(0.0040, 0.020), Vector2(0.0024, 0.021)], pun, 18)
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0126, 0.001), Vector2(0.0128, -0.001), Vector2(0.0126, -0.003)], Varusteet.kiilto(Color(0.04, 0.04, 0.04), 0.0, 0.4), 18)
		m.sorvi(Vector3.ZERO, Vector3.DOWN, [Vector2(0.0125, 0.002), Vector2(0.0110, 0.010), Vector2(0.0070, 0.022), Vector2(0.0024, 0.032)], valk, 18)
		m.tanko(Vector3(0, -0.046, 0), Vector3(0, 0.044, 0), 0.0022, Varusteet.kiilto(Color(0.62, 0.44, 0.22), 0.0, 0.5), 0.0016, 8)
		m.tanko(Vector3(0, 0.036, 0), Vector3(0, 0.046, 0), 0.0028, pun, 0.0020, 8))


## Vesikiulu: kimmet, kaksi rautavannetta, sanka ja puinen kahva. Origo kahvan keskellä, sanka Z-suunnassa (kanto.gd "sanko").
static func vesikiulu() -> Node3D:
	var n := _solmu("Vesikiulu", func(m: Muoto) -> void:
		var h := 0.235
		var r0 := 0.108
		var r1 := 0.132
		var pohja := Vector3(0, -0.425, 0)
		# Kimmet: jokainen omana lautanaan, sauma välissä. Kaksi vastakkaista kimpeä on korkeampia (sangan korvat, ±Z).
		var kpl := 16
		for i in kpl:
			var a := TAU * i / kpl
			var ulos := Vector3(sin(a), 0, cos(a))
			var sivu := Vector3(cos(a), 0, -sin(a))
			var korva := i % 8 == 0
			var renkaat := []
			for q: Array in [[0.0, r0], [h * 0.5, (r0 + r1) / 2.0], [h, r1]] + ([[h + 0.035, r1 + 0.003], [h + 0.043, r1 + 0.003]] if korva else []):
				var lev: float = q[1] * tan(PI / kpl) - 0.0004
				if q[0] > h + 0.04:
					lev *= 0.72
				var kk := pohja + Vector3(0, q[0], 0) + ulos * (float(q[1]) - 0.006)
				renkaat.append(Muoto.soikio(kk, sivu * lev, ulos * 0.0062, 12, 5.0))
			m.loft(renkaat, _puu(KIMMET[i * 7 % 3], float(i % 5)))
		m.sorvi(pohja, Vector3.UP, [Vector2(0, 0.010), Vector2(r0 - 0.006, 0.010), Vector2(r0 - 0.006, 0.024), Vector2(0, 0.024)], _puu(KIMMET[0]), 24)
		var rauta := _aine("vanne")
		for y: float in [0.045, 0.165]:
			var r := lerpf(r0, r1, y / h) + 0.0006
			m.sorvi(pohja + Vector3(0, y, 0), Vector3.UP, [Vector2(r, 0), Vector2(r + 0.0022, 0.0006), Vector2(r + 0.0050, 0.0194), Vector2(r + 0.0022, 0.020)], rauta, 32, 50.0)
		var korvay := pohja.y + h + 0.018
		var sanka := []
		for k in 15:
			var a := PI * k / 14.0
			sanka.append(Vector3(0, korvay * (1.0 - pow(sin(a), 0.75)), 0.146 * cos(a)))
		m.putki(sanka, 0.0032, rauta, 10, 3)
		for s: float in [-1.0, 1.0]:
			m.jousi(Vector3(0, korvay, s * 0.128), Vector3(0, korvay, s * 0.148), 0.0075, 0.0028, 1.2, rauta)
		m.sorvi(Vector3(0, 0, -0.056), Vector3(0, 0, 1), [Vector2(0, 0), Vector2(0.0110, 0), Vector2(KIULU_KAHVA_R, 0.008), Vector2(KIULU_KAHVA_R, 0.104), Vector2(0.0110, 0.112), Vector2(0, 0.112)], Varusteet.visa(true), 16))
	var vesi := MeshInstance3D.new()
	vesi.name = "Vesi"
	vesi.mesh = B.cyl(0.115, 0.115, 0.002, 28)
	vesi.position = Vector3(0, -0.245, 0)
	vesi.material_override = Varusteet.kiilto(Color(0.05, 0.09, 0.10), 0.3, 0.05)
	n.add_child(vesi)
	return n


## Halkaistava pölkky (0,30 m): origo alapinnan keskellä. Kuori ja sahatut päät kuten halkopinossa.
static func halko() -> Node3D:
	return _solmu("Halko", func(m: Muoto) -> void:
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(HALKO_R - 0.004, 0), Vector2(HALKO_R, 0.004), Vector2(HALKO_R, 0.296),
			Vector2(HALKO_R - 0.004, 0.30), Vector2(0, 0.30)], Puupinta.koivu(HALKO_R, 5), 24))


## Halkaistun pölkyn puolikas: akseli Y, origo alapinnan keskellä, tuore halkaisupinta -X:ään ja kuori +X:ään.
static func puolikas() -> Node3D:
	return _solmu("Puolikas", func(m: Muoto) -> void:
		var kuori := Puupinta.koivu(HALKO_R, 5)
		var tuore := _puu(Color(0.74, 0.56, 0.34), 4.0, 0.8)
		var rivit := []
		var paadyt := []
		for y: float in [0.0, 0.30]:
			var r := PackedVector3Array()
			for k in 13:
				var a := -PI / 2.0 + PI * k / 12.0
				r.append(Vector3(cos(a) * HALKO_R, y, sin(a) * HALKO_R))
			rivit.append(r)
			paadyt.append(r)
		m.avoin(rivit, kuori, Vector3.RIGHT)
		m.kansi(paadyt[0], Vector3.DOWN, tuore)
		m.kansi(paadyt[1], Vector3.UP, tuore)
		# Halkaisupinta ei ole aivan suora: repeämä kulkee syitä pitkin.
		var pinta := []
		for i in 7:
			var y := 0.30 * i / 6.0
			var r := PackedVector3Array()
			for k in 7:
				var z := lerpf(-HALKO_R, HALKO_R, k / 6.0)
				var reuna: bool = k == 0 or k == 6 or i == 0 or i == 6
				r.append(Vector3(0.0 if reuna else -0.0035 * sin(k * 2.3 + 0.6) - 0.002 * sin(i * 1.1 + k), y, z))
			pinta.append(r)
		m.avoin(pinta, tuore, Vector3.LEFT, 20.0))


## Männyn pölkky istuimeksi tai pilkkomiseen: origo alapinnan keskellä, sahauspinta y = korkeus. Epäsäännöllinen kehä, levenevä tyvi,
## rosoinen kaarnan reuna sahauspinnan ympärillä ja oksantynkä. maassa = kuinka syvällä maassa alapää on (m), 0 = lattialla.
static func polkky(korkeus: float, r_yla: float, r_ala: float, siemen := 0, maassa := 0.05, harmaa := 1.0) -> Node3D:
	return _solmu("Polkky_%.3f_%.3f_%.3f_%d_%.2f_%.2f" % [korkeus, r_yla, r_ala, siemen, maassa, harmaa], func(m: Muoto) -> void:
		var s := siemen * 1.7
		var kuori := Puupinta.vanha(r_yla, siemen, harmaa, maassa)
		var puu := Puupinta.vanha(r_yla * 1.03, siemen, harmaa)
		var nila := _puu(Color(0.17, 0.105, 0.065), 2.0, 0.95)
		const N := 72
		var sade := func(a: float, y: float) -> float:
			var t := clampf(y / korkeus, 0.0, 1.0)
			var r := lerpf(r_ala, r_yla, 1.0 - pow(1.0 - t, 2.2))
			return r * (1.0 + 0.020 * sin(2.0 * a + s) + 0.014 * sin(3.0 * a + 2.1 * s) + 0.007 * sin(7.0 * a + s)) + 0.0022 * sin(13.0 * a + y * 21.0 + s)
		# Kaarnan yläreuna on murtunut: paikoin sahauspinnan tasossa, paikoin sentin alempana.
		var repale := func(a: float) -> float:
			return -0.001 - 0.0055 * absf(sin(5.5 * a + s) * sin(2.5 * a + 1.0)) - 0.0028 * (0.5 + 0.5 * sin(23.0 * a + s))
		var keha := func(y: Callable, r: Callable) -> PackedVector3Array:
			var o := PackedVector3Array()
			for k in N:
				var a := TAU * k / N
				var q: float = r.call(a)
				o.append(Vector3(cos(a) * q, y.call(a), sin(a) * q))
			return o
		var rivit := []
		for i in 10:
			var y := (korkeus - 0.014) * i / 9.0
			rivit.append(keha.call(func(_a: float) -> float: return y, func(a: float) -> float: return sade.call(a, y)))
		rivit.append(keha.call(func(a: float) -> float: return korkeus + repale.call(a), func(a: float) -> float: return sade.call(a, korkeus) - 0.0015))
		m.hila(rivit, kuori, false, 60.0)
		var sisa := func(a: float) -> float: return sade.call(a, korkeus) - 0.0125
		m.hila([rivit[-1], keha.call(func(a: float) -> float: return korkeus + repale.call(a) - 0.0015, sisa),
			keha.call(func(_a: float) -> float: return korkeus - 0.012, func(a: float) -> float: return sisa.call(a) - 0.0005)], nila, false, 35.0)
		# Sahauspinta: pyöristynyt särmä ja loivaa epätasaisuutta (alle 2 mm, istujan korkeus lasketaan tästä).
		var pinta := [keha.call(func(_a: float) -> float: return korkeus - 0.012, func(a: float) -> float: return sisa.call(a) - 0.0005)]
		for q: Array in [[0.996, -0.0025], [0.985, -0.0006], [0.86, 0.0], [0.62, 0.0], [0.36, 0.0], [0.12, 0.0], [0.0, 0.0]]:
			pinta.append(keha.call(func(a: float) -> float: return korkeus + q[1] - 0.0012 * (0.5 + 0.5 * sin(a * 2.0 + q[0] * 6.0 + s)) * float(q[0] > 0.0),
				func(a: float) -> float: return sisa.call(a) * q[0]))
		m.hila(pinta, puu, false, 40.0)
		# Oksantynkä kyljessä: kaarnan kaulus ja sahattu, tummunut pää.
		var oa := 0.9 + siemen * 2.4
		var oy := korkeus * (0.52 + 0.11 * (siemen % 3))
		var ulos := Vector3(cos(oa), 0.10, sin(oa)).normalized()
		var juuri: Vector3 = Vector3(cos(oa), 0, sin(oa)) * (float(sade.call(oa, oy)) - 0.012) + Vector3(0, oy, 0)
		m.sorvi(juuri, ulos, [Vector2(0.045, 0), Vector2(0.036, 0.014), Vector2(0.027, 0.021), Vector2(0.021, 0.021), Vector2(0.020, 0.018)], kuori, 20, 60.0)
		m.sorvi(juuri, ulos, [Vector2(0.0205, 0.012), Vector2(0.0200, 0.022), Vector2(0.018, 0.0235), Vector2(0, 0.0238)], _puu(Color(0.27, 0.21, 0.16), 3.0, 0.9), 18, 40.0))


## Kottikärryt: maalattu peltilava, putkirunko, U-jalat, ilmarengas ja kumikahvat. Pyörä -Z:aan, kahvat +Z:aan, lavan pohja y = KARRY_POHJA.
const KARRY_POHJA := 0.42


static func kottikarryt() -> Node3D:
	return _solmu("Kottikarryt", func(m: Muoto) -> void:
		var vihrea := _aine("vihrea")
		var runko := _aine("musta")
		var kumi := Varusteet.kiilto(Color(0.045, 0.045, 0.047), 0.0, 0.85)
		# Lava: pohja, viistot laidat ja rullattu reuna; edestä loivempi. Ulko- ja sisäpinta erikseen (2 mm pelti).
		var ala := Muoto.soikio(Vector3(0, KARRY_POHJA - 0.002, -0.03), Vector3(0.205, 0, 0), Vector3(0, 0, 0.255), 36, 6.0)
		var yla := Muoto.soikio(Vector3(0, KARRY_POHJA + 0.20, -0.06), Vector3(0.31, 0, 0), Vector3(0, 0, 0.43), 36, 6.0)
		var sis_ala := Muoto.soikio(Vector3(0, KARRY_POHJA, -0.03), Vector3(0.203, 0, 0), Vector3(0, 0, 0.253), 36, 6.0)
		var sis_yla := Muoto.soikio(Vector3(0, KARRY_POHJA + 0.20, -0.06), Vector3(0.308, 0, 0), Vector3(0, 0, 0.428), 36, 6.0)
		m.hila([ala, yla], vihrea)
		m.hila([sis_ala, sis_yla], _aine("multa"), false, Muoto.TAITE, null, true)
		m.kansi(ala, Vector3.DOWN, vihrea)
		m.kansi(sis_ala, Vector3.UP, _aine("multa"))
		var reuna := Array(yla)
		reuna.append(yla[0])
		m.putki(reuna, 0.007, vihrea, 8, 1)
		# Runko: yhtenäinen putki pyörän haarukasta lavan alta kahvoihin, U-jalat ja poikkituki.
		m.putket([Vector3(0.062, 0.18, -0.70), Vector3(0.075, 0.24, -0.62), Vector3(0.15, KARRY_POHJA - 0.03, -0.32), Vector3(0.175, KARRY_POHJA - 0.022, 0.10), Vector3(0.24, 0.47, 0.42), Vector3(0.285, 0.56, 0.74), Vector3(0.29, 0.575, 0.90)], 0.0145, runko, 12, 5)
		m.putket([Vector3(0.168, KARRY_POHJA - 0.03, 0.02), Vector3(0.19, 0.22, 0.08), Vector3(0.205, 0.03, 0.14), Vector3(0.205, 0.014, 0.17), Vector3(0.205, 0.014, 0.27), Vector3(0.205, 0.03, 0.30), Vector3(0.215, 0.25, 0.33), Vector3(0.235, 0.455, 0.37)], 0.0125, runko, 10, 4)
		m.tanko(Vector3(-0.197, 0.17, 0.10), Vector3(0.197, 0.17, 0.10), 0.009, runko)
		for s: float in [-1.0, 1.0]:
			var d := Vector3(s * 0.005, 0.015, 0.16).normalized()
			var a := Vector3(s * 0.286, 0.563, 0.775)
			m.sorvi(a, d, [Vector2(0, 0), Vector2(0.021, 0), Vector2(0.021, 0.006), Vector2(0.0175, 0.012), Vector2(0.0175, 0.125), Vector2(0.021, 0.132), Vector2(0.019, 0.142), Vector2(0, 0.142)], kumi, 16)
		# Pyörä: ilmarengas, prässätty vanne ja akseli.
		var c := Vector3(0, 0.18, -0.70)
		var keha := []
		for k in 33:
			var a := TAU * k / 32.0
			keha.append(c + Vector3(0, sin(a), cos(a)) * 0.143)
		m.putki(keha, 0.037, kumi, 14, 1)
		m.sorvi(c - Vector3(0.030, 0, 0), Vector3.RIGHT, [Vector2(0.112, 0), Vector2(0.118, 0.002), Vector2(0.105, 0.012), Vector2(0.085, 0.016), Vector2(0.030, 0.006), Vector2(0.028, -0.004), Vector2(0, -0.004)], vihrea, 28)
		m.sorvi(c + Vector3(0.030, 0, 0), Vector3.LEFT, [Vector2(0.112, 0), Vector2(0.118, 0.002), Vector2(0.105, 0.012), Vector2(0.085, 0.016), Vector2(0.030, 0.006), Vector2(0.028, -0.004), Vector2(0, -0.004)], vihrea, 28)
		m.tanko(c - Vector3(0.078, 0, 0), c + Vector3(0.078, 0, 0), 0.008, _aine("teras")))


## Naula laudassa: kanta y = 0, varsi alas.
static func naula() -> Node3D:
	return _solmu("Naula", func(m: Muoto) -> void:
		var t := _kiilto(Color(0.62, 0.63, 0.64), 0.35)
		m.sorvi(Vector3(0, -0.075, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.0018, 0.006), Vector2(0.0018, 0.0730), Vector2(0.0044, 0.0736), Vector2(0.0044, 0.0750), Vector2(0, 0.0750)], t, 12, 30.0))


## Multakimpale talikon piikeillä: epätasainen paakku ja muutama korsi.
static func multa() -> Node3D:
	return _solmu("Multa", func(m: Muoto) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 4
		var aine := _puu(Color(0.13, 0.085, 0.05), 3.0, 0.95)
		for k in 9:
			var c := Vector3(rng.randf_range(-0.075, 0.075), rng.randf_range(-0.07, 0.06), rng.randf_range(-0.045, -0.01))
			var r := rng.randf_range(0.028, 0.05)
			var renkaat := []
			for i in 6:
				var a := PI * (i + 0.4) / 5.8
				renkaat.append(Muoto.soikio(c + Vector3(0, -cos(a) * r, 0), Vector3(sin(a) * r * rng.randf_range(0.8, 1.2), 0, 0), Vector3(0, rng.randf_range(-0.004, 0.004), sin(a) * r * rng.randf_range(0.6, 0.95)), 9))
			m.loft(renkaat, aine)
		var korsi := _puu(Color(0.62, 0.52, 0.28), 1.0)
		for k in 14:
			var c := Vector3(rng.randf_range(-0.09, 0.09), rng.randf_range(-0.08, 0.07), rng.randf_range(-0.085, -0.03))
			var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-0.4, 0.4)).normalized() * 0.045
			m.tanko(c - d, c + d, 0.0011, korsi, -1.0, 5))
