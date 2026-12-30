extends RefCounted
## Kaisuan kaksiroottorinen keskikarhotin nostolaitteeseen. Esikuvat Wikimedia Commonsin valokuvista (docs/tekijanoikeudet.md): Claas
## Liner 430 S ja 2900, Krone Swadro 395, Fella TS 4000 ja Deutz-Fahr SwatMaster. Punainen runko, sinkityt varret, joiden päissä on
## neljä jousipiikkiparia, valurautainen nokkapesä, renkaat piikkien sisäpuolella, keltainen nivelakselin suojus ja turvakaaret.
## Kehys kuten kaisua_koneet.gd: -Z eteen (nostolaite), +X oikea, y = 0 maan pinta työasennossa.
## Roottorit pyörivät vastakkain, etureuna sisäänpäin: heinä kulkee keskelle. Nokka kääntää varren akselinsa ympäri, joten piikit
## nousevat karheen kohdalla ylös, kulkevat takana koholla ja laskeutuvat ulkoreunalla (varret()).
## Kuvat: tools/testit/mallikuvat.tscn --malli=karhotin,karhotin_piikit.

const B := preload("res://scripts/build.gd")
const V := preload("res://scripts/vehicles.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Pikku := preload("res://scripts/pikkuesineet.gd")
const Sato := preload("res://scripts/satokoneet.gd")

const PUNA := Color(0.62, 0.05, 0.035)
const ROOTTORI := Vector3(1.55, 0.50, 1.75)  # oikea roottori: varren akselin korkeus maasta
const VARSIA := 10
const SADE := 1.42        # varren pää
const PIIKIT := [1.00, 1.125, 1.25, 1.375]  # piikkiparien paikat varrella
const PIIKKI := 0.475     # piikin kärki varren akselista alaspäin: 25 mm maasta
const PYORA_R := 0.20
const NOSTO := 1.45       # rad: piikit melkein vaakaan taakse


static func _puna() -> Material:
	return Pikku._maali(PUNA, 0.38)


static func _sinkki() -> Material:
	return Pikku._metalli(Color(0.66, 0.68, 0.70), 0.42)


static func _valu() -> Material:
	return Pikku._maali(Color(0.36, 0.035, 0.028), 0.6)


static func _keltainen() -> Material:
	return Pikku._maali(Color(0.86, 0.60, 0.04), 0.5)


## Punavalkoinen varoituskilpi taaksepäin (+Z): vinoraidat leikataan kilven rajoihin.
static func _kilpi(m: Muoto, p: Vector3, lev: float, kork: float, s: float) -> void:
	Sato._pala(m, p, Vector3(lev + 0.012, kork + 0.012, 0.004), Pikku._maali(Color(0.86, 0.86, 0.84), 0.35))
	var raja := PackedVector2Array([Vector2(-lev, -kork) / 2.0, Vector2(lev, -kork) / 2.0, Vector2(lev, kork) / 2.0, Vector2(-lev, kork) / 2.0])
	var puna := Pikku._maali(Color(0.75, 0.03, 0.03), 0.35)
	for k in range(-3, 4):
		var y := k * 0.18
		var raita := PackedVector2Array([Vector2(-lev, y - lev * s - 0.045), Vector2(lev, y + lev * s - 0.045), Vector2(lev, y + lev * s + 0.045), Vector2(-lev, y - lev * s + 0.045)])
		for q in Geometry2D.intersect_polygons(raita, raja):
			var r := PackedVector3Array()
			for v in q:
				r.append(p + Vector3(v.x, v.y, 0.0028))
			m.kansi(r, Vector3.BACK, puna)


## Nivelakselin suojus: keltainen putki, suppilot päissä ja ketju. Ristinivelten haarukat näkyvät päissä.
static func _nivelakseli(m: Muoto, a: Vector3, b: Vector3, r := 0.036) -> void:
	var d := (b - a).normalized()
	var kelt := _keltainen()
	m.tanko(a, b, 0.016, Sato._teras(), -1.0, 8)
	m.tanko(a + d * 0.09, a.lerp(b, 0.55), r, kelt, -1.0, 14)
	m.tanko(a.lerp(b, 0.5), b - d * 0.09, r * 0.86, kelt, -1.0, 14)
	for q: Array in [[a, d], [b, -d]]:
		var o: Vector3 = q[0]
		var e: Vector3 = q[1]
		m.sorvi(o, e, [Vector2(0.046, 0.045), Vector2(0.066, 0.02), Vector2(0.070, 0.022), Vector2(0.050, 0.06), Vector2(r, 0.13)], kelt, 16)
		m.sorvi(o, e, [Vector2(0, -0.03), Vector2(0.030, -0.03), Vector2(0.034, 0.0), Vector2(0.030, 0.05), Vector2(0, 0.05)], Sato._teras(0.5), 10)


## Teleskooppinen nivelakseli voimanotosta koneen vaihteeseen: ulko- ja sisäputki omina solmuinaan, puolikkaan pituus pit.
## Palauttaa koneen osiin lisättävät avaimet; asento: akselin_asento().
static func akseli(root: Node3D, b: Vector3, pit: float, r := 0.036) -> Dictionary:
	var v: Array[Node3D] = []
	for k in 2:
		var n := Node3D.new()
		n.name = "Nivelakseli%d" % k
		root.add_child(n)
		Pikku._osa(n, "nivelakseli_%d_%d_%d" % [k, roundi(pit * 1000.0), roundi(r * 1000.0)], func(m: Muoto) -> void: _akselipuoli(m, pit, r if k == 0 else r * 0.86, r))
		v.append(n)
	var osat := {"akseli": v, "voima": b}
	akselin_asento(osat, AKSELI_PARKISSA)
	return osat


const AKSELI_PARKISSA := Vector3(0, 0.62, -0.10)


static func _akselipuoli(m: Muoto, pit: float, r: float, suppilo: float) -> void:
	var kelt := _keltainen()
	m.tanko(Vector3(0, 0, -0.09), Vector3(0, 0, -pit), r, kelt, -1.0, 14)
	m.sorvi(Vector3.ZERO, Vector3.FORWARD, [Vector2(0.046, 0.045), Vector2(0.066, 0.02), Vector2(0.070, 0.022), Vector2(0.050, 0.06), Vector2(suppilo, 0.13)], kelt, 16)
	m.sorvi(Vector3.ZERO, Vector3.FORWARD, [Vector2(0, -0.03), Vector2(0.030, -0.03), Vector2(0.034, 0.0), Vector2(0.030, 0.05), Vector2(0, 0.05)], Sato._teras(0.5), 10)


## a = traktorin voimanotto koneen kehyksessä.
static func akselin_asento(parts: Dictionary, a: Vector3) -> void:
	var b: Vector3 = parts.voima
	(parts.akseli[0] as Node3D).transform = Transform3D(Basis.looking_at(b - a, Vector3.UP), a)
	(parts.akseli[1] as Node3D).transform = Transform3D(Basis.looking_at(a - b, Vector3.UP), b)


static func _runko(m: Muoto) -> void:
	var puna := _puna()
	var musta := Sato._mustaa()
	var teras := Sato._teras()
	# Kolmipistekehä: kaksi vinoa lattaa vetotapeista työntövarren haarukkaan, poikkiputki ja tapit sokkineen.
	for s: float in [-1.0, 1.0]:
		var ala := Vector3(s * 0.36, 0.50, 0.0)
		for dx: float in [-0.045, 0.045]:
			Sato._pelti(m, [Vector2(-0.055, 0.44), Vector2(0.075, 0.44), Vector2(0.075, 0.60), Vector2(-0.02, 0.60), Vector2(-0.055, 0.55)], ala.x + dx, 0.014, puna, 0.02)
		m.tanko(ala - Vector3(0.085, 0, 0), ala + Vector3(0.085, 0, 0), 0.0145, teras, -1.0, 12)
		m.sorvi(ala + Vector3(s * 0.085, 0, 0), Vector3(s, 0, 0), [Vector2(0, 0), Vector2(0.024, 0), Vector2(0.024, 0.010), Vector2(0, 0.010)], teras, 12)
		m.jousi(ala + Vector3(s * 0.066, 0.014, 0), ala + Vector3(s * 0.072, 0.014, 0), 0.020, 0.0025, 1.0, teras)
		Sato._palkki(m, Vector3(s * 0.345, 0.56, 0.045), Vector3(s * 0.055, 1.02, 0.17), Vector3(0.034, 0.021, 0), Vector3(0, 0, 0.030), puna)
		Sato._palkki(m, Vector3(s * 0.30, 0.53, 0.075), Vector3(s * 0.07, 0.86, 0.60), Vector3(0.024, 0, 0), Vector3(0, 0.024, 0), puna)  # takatuki palkkiin
		Sato._pelti(m, [Vector2(0.10, 0.93), Vector2(0.26, 0.93), Vector2(0.25, 1.07), Vector2(0.17, 1.10), Vector2(0.10, 1.06)], s * 0.040, 0.014, puna, 0.02)
	Sato._palkki(m, Vector3(-0.21, 0.80, 0.10), Vector3(0.21, 0.80, 0.10), Vector3(0, 0.032, 0), Vector3(0, 0, 0.032), puna)  # nivelakselin nousuvaran yllä
	m.tanko(Vector3(-0.075, 1.045, 0.165), Vector3(0.075, 1.045, 0.165), 0.0125, teras, -1.0, 12)
	# Pääpalkki nousee kehältä keskelle ja päättyy levitysnivelen torniin.
	var pp := [Vector3(0, 0.90, 0.14), Vector3(0, 0.99, 0.62), Vector3(0, 1.03, 1.10), Vector3(0, 1.03, 1.90)]
	var r := []
	for i in pp.size():
		var ed: Vector3 = pp[maxi(i - 1, 0)]
		var se: Vector3 = pp[mini(i + 1, pp.size() - 1)]
		var d := (se - ed).normalized()
		var y := d.cross(Vector3.LEFT).normalized()
		if y.y < 0.0:
			y = -y
		r.append(Muoto.soikio(pp[i], Vector3(0.070, 0, 0), y * (0.085 if i > 0 else 0.070), 24, 9.0))
	m.loft(r, puna, true, 25.0)
	for s: float in [-1.0, 1.0]:
		Pikku.tasoteksti(m, "KARHU 620", 0.080, Vector3(s * 0.0712, 1.045, 0.86), Pikku._maali(Color(0.92, 0.91, 0.87), 0.4), Vector3(0, 0.06 * -s, -s).normalized(), Vector3(0, 1, -0.06).normalized())
		Sato._pelti(m, [Vector2(1.58, 0.90), Vector2(1.92, 0.90), Vector2(1.92, 1.10), Vector2(1.83, 1.34), Vector2(1.67, 1.34), Vector2(1.58, 1.10)], s * 0.095, 0.016, puna, 0.03)
	m.tanko(Vector3(-0.12, 1.28, 1.75), Vector3(0.12, 1.28, 1.75), 0.016, teras, -1.0, 12)
	# Keskivaihde: kulmavaihteen valukuori, ripoja ja öljytulppa. Akseli sisään edestä, ulos sivuille.
	var valu := _valu()
	m.sorvi(Vector3(0, 0.80, 1.55), Vector3.UP, [Vector2(0, -0.13), Vector2(0.11, -0.13), Vector2(0.135, -0.10), Vector2(0.135, 0.06), Vector2(0.115, 0.10), Vector2(0, 0.10)], valu, 20)
	for e: Vector3 in [Vector3.FORWARD, Vector3.LEFT, Vector3.RIGHT]:
		m.sorvi(Vector3(0, 0.79, 1.55) + e * 0.10, e, [Vector2(0.085, 0), Vector2(0.080, 0.06), Vector2(0.095, 0.065), Vector2(0.095, 0.085), Vector2(0.045, 0.085), Vector2(0.040, 0.115), Vector2(0, 0.115)], valu, 18)
	for k in 6:
		var a := k * TAU / 6.0 + 0.3
		Sato._pala(m, Vector3(cos(a) * 0.136, 0.78, 1.55 + sin(a) * 0.136), Vector3(0.014, 0.13, 0.014), valu)
	# Nivelakselin kannatinketju palkista.
	m.putki([Vector3(0.0, 0.93, 0.42), Vector3(0.045, 0.80, 0.43), Vector3(0.0, 0.655, 0.44), Vector3(-0.045, 0.80, 0.43), Vector3(0.0, 0.93, 0.42)], 0.004, teras, 5, 4)
	# Hydrauliletkut kehältä sylintereille ja pikaliittimet telineessä.
	for s: float in [-1.0, 1.0]:
		m.putki([Vector3(s * 0.05, 1.13, 0.10), Vector3(s * 0.06, 1.16, 0.22), Vector3(s * 0.045, 1.125, 0.50), Vector3(s * 0.045, 1.135, 1.10), Vector3(s * 0.11, 1.19, 1.55), Vector3(s * 0.20, 1.30, 1.72)], 0.0085, musta, 7, 6)
		m.tanko(Vector3(s * 0.05, 1.13, 0.12), Vector3(s * 0.05, 1.125, 0.03), 0.013, teras, -1.0, 10)
		m.tanko(Vector3(s * 0.05, 1.125, 0.03), Vector3(s * 0.05, 1.122, -0.01), 0.016, Pikku._maali(Color(0.70, 0.06, 0.05), 0.5) if s > 0.0 else Pikku._maali(Color(0.07, 0.16, 0.5), 0.5), -1.0, 10)
		_sivupalkki(m, s)
	# Valot ja kilvet takapuomissa.
	m.putki([Vector3(-0.98, 1.12, 2.02), Vector3(-0.90, 1.16, 2.06), Vector3(0.90, 1.16, 2.06), Vector3(0.98, 1.12, 2.02)], 0.017, musta, 10, 4)
	for s: float in [-1.0, 1.0]:
		Sato._palkki(m, Vector3(s * 0.085, 1.08, 1.88), Vector3(s * 0.085, 1.16, 2.06), Vector3(0.006, 0, 0), Vector3(0, 0.018, -0.008), musta)
		_kilpi(m, Vector3(s * 0.80, 1.09, 2.085), 0.28, 0.42, s)
		Sato._pala(m, Vector3(s * 0.54, 1.115, 2.09), Vector3(0.19, 0.095, 0.045), musta)
		Sato._pala(m, Vector3(s * 0.505, 1.115, 2.116), Vector3(0.105, 0.080, 0.010), Pikku._maali(Color(0.62, 0.02, 0.02), 0.15))
		Sato._pala(m, Vector3(s * 0.595, 1.115, 2.116), Vector3(0.060, 0.080, 0.010), Pikku._maali(Color(0.9, 0.42, 0.03), 0.15))


## Yksi puoli: taittuva sivupalkki nivelineen, nostosylinteri, vetotanko, sivuakseli, roottorin vaihde, alusta ja turvakaari.
static func _sivupalkki(m: Muoto, s: float) -> void:
	var puna := _puna()
	var teras := Sato._teras()
	var valu := _valu()
	var o := Vector3(s * ROOTTORI.x, 0, ROOTTORI.z)
	var nivel := Vector3(s * 0.17, 1.0, 1.75)
	m.tanko(nivel - Vector3(0, 0, 0.115), nivel + Vector3(0, 0, 0.115), 0.022, teras, -1.0, 14)
	for z: float in [-0.085, 0.085]:
		Sato._palkki(m, nivel + Vector3(-s * 0.10, 0, z), nivel + Vector3(s * 0.05, 0, z), Vector3(0, 0.055, 0), Vector3(0, 0, 0.008), puna)
	var r := []
	for q: Array in [[0.20, 1.00, 0.075, 0.070], [0.55, 0.985, 0.075, 0.070], [1.30, 0.92, 0.062, 0.060], [1.62, 0.90, 0.055, 0.056]]:
		r.append(Muoto.soikio(Vector3(s * q[0], q[1], 1.75), Vector3(0, 0, q[3]), Vector3(0, q[2], 0), 24, 9.0))
	m.loft(r, puna, true, 25.0)
	Sato._sylinteri(m, Vector3(s * 0.05, 1.28, 1.75), Vector3(s * 0.86, 1.06, 1.75), 0.030, 0.62)
	for z: float in [-0.03, 0.03]:
		Sato._palkki(m, Vector3(s * 0.82, 1.02, 1.75 + z), Vector3(s * 0.86, 1.10, 1.75 + z), Vector3(0.045, 0, 0), Vector3(0, 0, 0.006), puna)
	m.tanko(Vector3(s * 0.075, 0.925, 0.52), Vector3(s * 1.06, 0.90, 1.70), 0.021, puna, -1.0, 12)  # vetotanko pääpalkista
	_nivelakseli(m, Vector3(s * 0.23, 0.79, 1.55), Vector3(s * 1.36, 0.755, 1.73), 0.033)
	# Roottorin kulmavaihde ja nokkapesän yläosa: ei pyöri.
	m.sorvi(o + Vector3(0, 0.60, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.215, 0), Vector2(0.225, 0.020), Vector2(0.200, 0.045), Vector2(0.135, 0.075), Vector2(0.120, 0.21), Vector2(0.100, 0.235), Vector2(0, 0.235)], valu, 28)
	m.sorvi(o + Vector3(-s * 0.10, 0.755, 0), Vector3(-s, 0, 0), [Vector2(0.075, 0), Vector2(0.070, 0.055), Vector2(0.085, 0.06), Vector2(0.085, 0.080), Vector2(0, 0.080)], valu, 16)
	for k in 8:
		var a := k * TAU / 8.0 + 0.2
		var e := Vector3(cos(a), 0, sin(a))
		Sato._palkki(m, o + e * 0.12 + Vector3(0, 0.735, 0), o + e * 0.205 + Vector3(0, 0.632, 0), e.cross(Vector3.UP) * 0.006, Vector3(0, 0.022, 0), valu)
		m.sorvi(o + e * 0.180 + Vector3(0, 0.645, 0), Vector3.UP, [Vector2(0.010, 0), Vector2(0.010, 0.012), Vector2(0, 0.012)], teras, 6)
	m.sorvi(o + Vector3(0, 0.835, 0), Vector3.UP, [Vector2(0.018, 0), Vector2(0.018, 0.02), Vector2(0, 0.02)], _keltainen(), 8)  # öljytulppa
	# Alusta roottorin alla: pystyakseli navan läpi, neljä vartta ja renkaan haarukat.
	m.tanko(o + Vector3(0, 0.30, 0), o + Vector3(0, 0.46, 0), 0.055, puna, -1.0, 16)
	Sato._pala(m, o + Vector3(0, 0.325, 0), Vector3(0.20, 0.055, 0.26), puna)
	for w in _pyorat(s):
		var p: Vector3 = w
		var d := Vector3(p.x - o.x, 0, p.z - o.z)
		Sato._palkki(m, o + Vector3(0, 0.325, 0) + d.normalized() * 0.08, Vector3(p.x, 0.33, p.z), Vector3(0, 0.026, 0), d.normalized().cross(Vector3.UP) * 0.024, puna)
		var sis: float = -signf(p.x)
		Sato._palkki(m, Vector3(p.x + sis * 0.082, 0.345, p.z), Vector3(p.x + sis * 0.082, PYORA_R, p.z), Vector3(0.010, 0, 0), Vector3(0, 0, 0.024), puna)
		Sato._palkki(m, Vector3(p.x - sis * 0.01, 0.335, p.z), Vector3(p.x + sis * 0.092, 0.335, p.z), Vector3(0, 0.018, 0), Vector3(0, 0, 0.026), puna)
		m.tanko(Vector3(p.x + sis * 0.095, PYORA_R, p.z), Vector3(p.x, PYORA_R, p.z), 0.013, teras, -1.0, 10)
	# Turvakaari ulkokehällä ja sen kolme kannatinta vaihteesta.
	var kaari := []
	for k in 17:
		var a := lerpf(-1.95, 1.60, k / 16.0)  # edestä ulkoreunan kautta taakse
		kaari.append(o + Vector3(s * cos(a) * 1.50, 0.70, sin(a) * 1.50))
	m.putki(kaari, 0.0165, puna, 8, 3)
	for a: float in [-1.60, -0.45, 1.05]:
		var e := Vector3(s * cos(a), 0, sin(a))
		m.putki([o + e * 0.12 + Vector3(0, 0.78, 0), o + e * 0.55 + Vector3(0, 0.775, 0), o + e * 1.35 + Vector3(0, 0.725, 0), o + e * 1.50 + Vector3(0, 0.70, 0)], 0.0145, puna, 8, 4)


## Kannatinpyörien keskipisteet (oikea s = 1, vasen s = -1).
static func _pyorat(s: float) -> Array:
	var o := Vector3(s * ROOTTORI.x, PYORA_R, ROOTTORI.z)
	return [o + Vector3(-0.30, 0, -0.42), o + Vector3(0.30, 0, -0.42), o + Vector3(-0.40, 0, 0.32), o + Vector3(0.40, 0, 0.32)]


## Pyörivä nokkapesä: valurautainen rumpu ja varsien laakeriholkit pultteineen.
static func _napa(m: Muoto) -> void:
	var valu := _puna()
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, -0.075), Vector2(0.16, -0.075), Vector2(0.215, -0.045), Vector2(0.235, -0.01), Vector2(0.235, 0.035), Vector2(0.205, 0.075), Vector2(0.10, 0.092), Vector2(0, 0.092)], valu, 40)
	for k in VARSIA:
		var a := TAU * k / VARSIA
		var e := Vector3(cos(a), 0, sin(a))
		m.sorvi(e * 0.19, e, [Vector2(0.044, 0), Vector2(0.040, 0.10), Vector2(0.046, 0.105), Vector2(0.046, 0.135), Vector2(0.0225, 0.135)], valu, 16)
		var n := e.cross(Vector3.UP)
		for q: float in [-1.0, 1.0]:
			Sato._palkki(m, e * 0.21 + n * q * 0.035, e * 0.29 + n * q * 0.030, Vector3(0, 0.030, 0), n * 0.007, valu)
		m.sorvi(e * 0.245 + Vector3(0, 0.038, 0), Vector3.UP, [Vector2(0.011, 0), Vector2(0.011, 0.012), Vector2(0, 0.012)], Sato._teras(), 6)


## Yksi varsi +X-suuntaan akselinsa ympärillä: sinkitty putki, neljä kelaa ja jousipiikkiparit alas. s = puoli: kela on varren
## jättöpuolella (oikealla roottorilla +Z), ja piikin alapää taipuu jättöpuolelle.
static func _varsi(m: Muoto, s: float) -> void:
	var sinkki := _sinkki()
	var jousi := Pikku._metalli(Color(0.42, 0.43, 0.45), 0.45)
	var puna := Pikku._maali(Color(0.72, 0.07, 0.04), 0.45)
	m.sorvi(Vector3(0.30, 0, 0), Vector3.RIGHT, [Vector2(0.0215, 0), Vector2(0.0215, SADE - 0.30 - 0.004), Vector2(0.018, SADE - 0.30), Vector2(0, SADE - 0.30)], sinkki, 12)
	m.sorvi(Vector3(0.90, 0, 0), Vector3.RIGHT, [Vector2(0.0215, 0), Vector2(0.030, 0.004), Vector2(0.030, 0.030), Vector2(0.0215, 0.034)], sinkki, 12)  # kaulus
	for x: float in PIIKIT:
		# Muovipuola ja kela sen ympärillä, kiinnityspultti päällä.
		m.sorvi(Vector3(x - 0.044, 0, 0), Vector3.RIGHT, [Vector2(0.0215, 0), Vector2(0.040, 0), Vector2(0.040, 0.011), Vector2(0.030, 0.012), Vector2(0.030, 0.076), Vector2(0.040, 0.077), Vector2(0.040, 0.088), Vector2(0.0215, 0.088)], puna, 11)
		var p := []
		for k in 6:  # langan kierrokset kahdessa ryhmässä
			var a := x + (-0.030 + k * 0.0075 if k < 3 else 0.015 + (k - 3) * 0.0075)
			p.append_array([Vector2(0.032, a - 0.0036), Vector2(0.0385, a)])
		p.append(Vector2(0.032, x + 0.0336))
		m.sorvi(Vector3.ZERO, Vector3.RIGHT, p, jousi, 10, 80.0)
		m.tanko(Vector3(x, 0.020, 0), Vector3(x, 0.052, 0), 0.0085, Sato._teras(), -1.0, 6)
		for q: float in [-1.0, 1.0]:
			var z := s * 0.034
			var kx := x + q * 0.030
			m.putki([Vector3(kx, 0.002, z), Vector3(kx, -0.05, z * 1.02), Vector3(kx, -0.23, z * 0.80), Vector3(kx, -0.31, z * 0.95), Vector3(kx, -PIIKKI, z + s * 0.055)], 0.0048, jousi, 5, 2)


## Varsien asennot kulmalla spin (rad): oikea roottori kiertyy +Y:n ympäri, vasen peilikuvana. Nokka nostaa piikit.
static func varret(parts: Dictionary, spin: float) -> void:
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var mm: MultiMesh = (parts.varret[i] as MultiMeshInstance3D).multimesh
		for k in VARSIA:
			# a = varren suunta: 0 = ulos, PI/2 = eteen, PI = sisään karheelle, 3PI/2 = taakse (sama luku molemmilla puolilla).
			var a := fposmod(spin + TAU * k / VARSIA, TAU)
			var nosto := smoothstep(PI * 0.98, PI * 1.22, a) * (1.0 - smoothstep(PI * 1.72, PI * 1.98, a))
			var e := Vector3(s * cos(a), 0, -sin(a))
			var b := Basis(e, Vector3.UP, e.cross(Vector3.UP))
			mm.set_instance_transform(k, Transform3D(b * Basis(Vector3.RIGHT, s * nosto * NOSTO), Vector3(s * ROOTTORI.x, ROOTTORI.y, ROOTTORI.z)))
		(parts.spin[i] as Node3D).rotation.y = s * spin


## Verkot valmiiksi pienissä erissä tilan rakennusvaiheessa (kaisua.gd), kuten satokoneet.gd esivaiheet().
static func esivaiheet() -> Array[Callable]:
	var v: Array[Callable] = []
	for q: Array in [["karhotin_runko", _runko], ["karhotin_napa", _napa], ["karhotin_varsi1", func(m: Muoto) -> void: _varsi(m, 1.0)],
			["karhotin_varsi-1", func(m: Muoto) -> void: _varsi(m, -1.0)]]:
		v.append(func() -> void:
			var n := Node3D.new()
			Pikku._osa(n, q[0], q[1])
			n.free())
	return v


static func tee(root: Node3D) -> Dictionary:
	Pikku._osa(root, "karhotin_runko", _runko)
	var navat: Array[Node3D] = []
	var varret_: Array = []
	var pyorat: Array[Node3D] = []
	for s: float in [1.0, -1.0]:
		var n := Node3D.new()
		n.name = "RoottoriO" if s > 0.0 else "RoottoriV"
		n.position = ROOTTORI * Vector3(s, 1, 1)
		root.add_child(n)
		Pikku._osa(n, "karhotin_napa", _napa)
		navat.append(n)
		var apu := Node3D.new()
		var mi := Pikku._osa(apu, "karhotin_varsi%d" % int(s), func(m: Muoto) -> void: _varsi(m, s))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mi.mesh
		mm.instance_count = VARSIA
		apu.free()
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "VarretO" if s > 0.0 else "VarretV"
		mmi.multimesh = mm
		mmi.custom_aabb = AABB(Vector3(s * ROOTTORI.x - 1.5, 0, ROOTTORI.z - 1.5), Vector3(3, 1.1, 3))
		root.add_child(mmi)
		varret_.append(mmi)
		for p: Vector3 in _pyorat(s):
			var w := V.wheel(root, p, PYORA_R, 0.13, 0, V.paint(Color(0.80, 0.79, 0.74)), 0.55)
			w.set_meta("sade", PYORA_R)
			pyorat.append(w)
	var tuki := Node3D.new()  # seisontatuki: alhaalla parkissa, vedetty ylös traktorin perässä (kaisua_ajoneuvo.gd hitch)
	tuki.name = "Seisontatuki"
	root.add_child(tuki)
	Pikku._osa(tuki, "karhotin_tuki", _tuki)
	var parts := {"spin": navat, "varret": varret_, "wheels": pyorat, "tuki": tuki, "tappi": Vector3(0, 1.045, 0.165)}
	parts.merge(akseli(root, Vector3(0, 0.785, 1.32), 0.92))
	varret(parts, 0.17)
	return parts


## Seisontatuki pääpalkin kyljessä: neliöputki ja maalaatta. Holkki kulkee mukana, koska siirto on lyhyt.
static func _tuki(m: Muoto) -> void:
	var musta := Sato._mustaa()
	Sato._palkki(m, Vector3(0.115, 0.012, 0.40), Vector3(0.115, 0.82, 0.40), Vector3(0.021, 0, 0), Vector3(0, 0, 0.021), Sato._teras(0.5))
	Sato._pala(m, Vector3(0.115, 0.007, 0.40), Vector3(0.13, 0.014, 0.13), Sato._teras(0.5))
	Sato._palkki(m, Vector3(0.05, 0.80, 0.40), Vector3(0.14, 0.80, 0.40), Vector3(0, 0.03, 0), Vector3(0, 0, 0.03), musta)
