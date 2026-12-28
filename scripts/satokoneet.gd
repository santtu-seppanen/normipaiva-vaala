extends RefCounted
## Kaisuan leikkuupuimuri ja pyöröpaalain (V-943). Esikuvat Wikimedia Commonsin valokuvista: suomalainen Sampo 30 kyljestä ja Sampo 20
## edestä (keltainen pelti, punainen kela, avoin ohjaamotasanne, hihnat kyljessä, tikkaat ja purkuputki vasemmalla, säleikkö ja
## polttoainesäiliö oikealla), Welger- ja Hesston-paalaimet (A-aisa, noukin, telakammio, valkoinen vinoraita, nouseva takaluukku).
## Kehys kuten kaisua_koneet.gd: -Z eteen, +X oikea. Liikkuvat osat ovat omia solmujaan, muu on yksi verkko, joka tehdään kerran.
## Kuvat: tools/testit/mallikuvat.tscn --malli=puimuri,paalain.

const B := preload("res://scripts/build.gd")
const V := preload("res://scripts/vehicles.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Pikku := preload("res://scripts/pikkuesineet.gd")

const KELTAINEN := Color(0.80, 0.47, 0.035)
const PUNAINEN := Color(0.50, 0.045, 0.04)
const PAALAIN_PUNA := Color(0.60, 0.055, 0.035)


static func _mustaa() -> Material:
	return Pikku._maali(Color(0.028, 0.028, 0.030), 0.6)


static func _teras(k := 0.4) -> Material:
	return Pikku._metalli(Color(0.56, 0.57, 0.59), k)


## Suora särmiö keskipisteestä ja koosta.
static func _pala(m: Muoto, p: Vector3, k: Vector3, mat: Material) -> void:
	_palkki(m, p - Vector3(0, k.y / 2.0, 0), p + Vector3(0, k.y / 2.0, 0), Vector3(k.x / 2.0, 0, 0), Vector3(0, 0, k.z / 2.0), mat)


## Palkki pisteestä a pisteeseen b: u ja v = puolikkaat poikkileikkauksen suuntaan. k1 = loppupään koko suhteessa alkuun.
static func _palkki(m: Muoto, a: Vector3, b: Vector3, u: Vector3, v: Vector3, mat: Material, k1 := 1.0) -> void:
	if u.cross(v).dot(b - a) > 0.0:
		v = -v
	var r := []
	for q: Array in [[a, 1.0], [b, k1]]:
		var p: Vector3 = q[0]
		var k: float = q[1]
		r.append(PackedVector3Array([p + (u + v) * k, p + (-u + v) * k, p + (-u - v) * k, p + (u - v) * k]))
	m.loft(r, mat, true, 30.0)


## Pelti sivukuvana (z, y): paksuus x:n suunnassa, nurkat pyöristetty.
static func _pelti(m: Muoto, pts: Array, x: float, paks: float, mat: Material, r := 0.02) -> void:
	m.levy(Muoto.pyorista(pts, r, 2), paks / 2.0, minf(minf(0.010, paks * 0.35), r * 0.45), mat, x, 2)


## Kylkiluukku: tumma sauma ja pelti sen päällä. s = kylki (-1 tai 1), x = pinnan paikka.
static func _luukku(m: Muoto, pts: Array, s: float, x: float, mat: Material, salpa := Vector2.INF) -> void:
	var kesk := Vector2.ZERO
	for p: Vector2 in pts:
		kesk += p / pts.size()
	var iso := pts.map(func(p: Vector2) -> Vector2: return p + (p - kesk).normalized() * 0.012)
	_pelti(m, iso, s * (x + 0.001), 0.006, _mustaa(), 0.03)
	_pelti(m, pts, s * (x + 0.007), 0.016, mat, 0.025)
	if salpa != Vector2.INF:
		var p := Vector3(s * (x + 0.014), salpa.y, salpa.x)
		m.sorvi(p, Vector3(s, 0, 0), [Vector2(0, 0), Vector2(0.026, 0), Vector2(0.024, 0.008), Vector2(0, 0.010)], _teras(), 12)
		_pala(m, p + Vector3(s * 0.012, 0, 0), Vector3(0.010, 0.014, 0.085), _mustaa())


## Säleikkö luukussa: tumma aukko ja pystysäleet. a ja b = alueen kulmat (z, y).
static func _saleikko(m: Muoto, a: Vector2, b: Vector2, s: float, x: float, mat: Material, jako := 0.026) -> void:
	_pala(m, Vector3(s * (x + 0.001), (a.y + b.y) / 2.0, (a.x + b.x) / 2.0), Vector3(0.004, b.y - a.y, b.x - a.x), Pikku._maali(Color(0.012, 0.011, 0.010), 0.95))
	var n := int((b.x - a.x) / jako)
	for k in n:
		var z := a.x + (k + 0.5) * (b.x - a.x) / n
		_palkki(m, Vector3(s * (x + 0.006), a.y, z), Vector3(s * (x + 0.006), b.y, z), Vector3(0.004, 0, 0.005), Vector3(-0.0012, 0, 0.0015), mat)


## Hihnapyörä x-akselilla kohdassa (z, y): urallinen kehä, napa ja puolat.
static func _pyora(m: Muoto, x: float, c: Vector2, r: float, mat: Material, lev := 0.045, puolia := 5) -> void:
	var o := Vector3(x, c.y, c.x)
	var h := lev / 2.0
	var s := Vector3.RIGHT
	if r < 0.11:
		m.sorvi(o, s, [Vector2(0, -h), Vector2(r, -h), Vector2(r - 0.014, 0), Vector2(r, h), Vector2(r * 0.55, h), Vector2(r * 0.45, h - 0.008), Vector2(0, h - 0.008)], mat, 20, 35.0)
	else:
		m.sorvi(o, s, [Vector2(r - 0.032, -h), Vector2(r, -h), Vector2(r - 0.014, 0), Vector2(r, h), Vector2(r - 0.032, h), Vector2(r - 0.032, -h)], mat, 28, 35.0)
		for k in puolia:
			var a := k * TAU / puolia + r * 7.0
			var d := Vector3(0, sin(a), cos(a))
			_palkki(m, o + d * 0.03, o + d * (r - 0.028), Vector3(h * 0.55, 0, 0), d.cross(s) * 0.020, mat, 0.8)
	m.tanko(o - s * (h + 0.012), o + s * (h + 0.012), 0.040, mat, -1.0, 12)
	m.tanko(o - s * (h + 0.030), o + s * (h + 0.030), 0.017, _teras(), -1.0, 8)


## Kiilahihna pyörien ympäri: pyorat = [[Vector2(z, y), säde], ...]. Reitti on ympyröiden kupera kuori.
static func _hihna(m: Muoto, x: float, pyorat: Array, r := 0.010) -> void:
	var p := PackedVector2Array()
	for q: Array in pyorat:
		for k in 24:
			var a := k * TAU / 24.0
			p.append((q[0] as Vector2) + Vector2(cos(a), sin(a)) * (float(q[1]) - 0.004))
	var kuori := Geometry2D.convex_hull(p)
	kuori.remove_at(kuori.size() - 1)
	m.putki(Array(kuori).map(func(v: Vector2) -> Vector3: return Vector3(x, v.y, v.x)), r, Pikku._maali(Color(0.035, 0.034, 0.034), 0.85), 6, 1, true)


## Hydraulisylinteri a -> b: musta putki, kiiltävä varsi ja silmukat päissä (tapit x-akselilla).
static func _sylinteri(m: Muoto, a: Vector3, b: Vector3, r: float, osuus := 0.6, mat: Material = null) -> void:
	var c := a.lerp(b, osuus)
	m.tanko(a, c, r, mat if mat != null else _mustaa(), -1.0, 14)
	m.tanko(c - (c - a).normalized() * 0.03, c, r * 1.15, _mustaa(), -1.0, 14)
	m.tanko(c, b, r * 0.48, Pikku._metalli(Color(0.80, 0.81, 0.83), 0.08), -1.0, 12)
	for p: Vector3 in [a, b]:
		m.tanko(p - Vector3(r * 1.1, 0, 0), p + Vector3(r * 1.1, 0, 0), r * 0.95, _mustaa(), -1.0, 12)


static func _kylkiteksti(m: Muoto, t: String, kork: float, s: float, x: float, z: float, y: float, mat: Material, kallio := 0.0) -> void:
	var oik := Vector3(0, sin(kallio), -s * cos(kallio))
	Pikku.tasoteksti(m, t, kork, Vector3(s * x, y, z), mat, oik, Vector3(s, 0, 0).cross(oik))


static func _pinta(r: float, kulma: float, x: float, kesk: Vector2) -> Vector3:
	return Vector3(x, kesk.y + sin(kulma) * r, kesk.x + cos(kulma) * r)


# --- Puimuri ---------------------------------------------------------------------------------------------------------------

const SAILIO_Z := Vector2(-0.07, 1.87)


static func _runko(m: Muoto) -> void:
	var kel := Pikku._maali(KELTAINEN, 0.38)
	var kel2 := Pikku._maali(KELTAINEN.darkened(0.10), 0.45)
	var pun := Pikku._maali(PUNAINEN, 0.42)
	var musta := _mustaa()
	var teras := _teras()
	var sinkki := Pikku._metalli(Color(0.50, 0.51, 0.52), 0.6)
	# Puintikoneisto ja olkikoppa (sivukuva z, y).
	_pelti(m, [Vector2(-0.02, 1.15), Vector2(-0.02, 2.62), Vector2(2.46, 2.62), Vector2(2.46, 1.12), Vector2(1.9, 0.98), Vector2(0.5, 0.98)], 0.0, 1.62, kel, 0.03)
	_pelti(m, [Vector2(2.40, 2.68), Vector2(3.45, 2.76), Vector2(4.42, 2.68), Vector2(4.42, 1.78), Vector2(3.52, 1.42), Vector2(2.95, 1.10), Vector2(2.40, 1.10)], 0.0, 1.74, kel, 0.04)
	_pelti(m, [Vector2(0.75, 1.0), Vector2(2.95, 1.14), Vector2(2.95, 0.90), Vector2(2.2, 0.80), Vector2(1.0, 0.72)], 0.0, 1.16, sinkki, 0.03)  # seulasto
	for s: float in [-1.0, 1.0]:
		# Olkikopan luukut, prässätyt vaot ja saranat.
		_luukku(m, [Vector2(2.52, 2.60), Vector2(3.42, 2.67), Vector2(3.42, 1.46), Vector2(2.95, 1.20), Vector2(2.52, 1.20)], s, 0.870, kel2, Vector2(2.62, 1.95))
		_luukku(m, [Vector2(3.49, 2.67), Vector2(4.35, 2.60), Vector2(4.35, 1.84), Vector2(3.49, 1.51)], s, 0.870, kel, Vector2(4.25, 2.2))
		for y: float in [1.62, 2.18]:
			_palkki(m, Vector3(s * 0.890, y, 2.60), Vector3(s * 0.890, y + 0.02, 3.36), Vector3(0.010, 0, 0), Vector3(0, 0.022, 0), kel2)
		_palkki(m, Vector3(s * 0.892, 1.38, 3.12), Vector3(s * 0.892, 2.60, 3.12), Vector3(0.012, 0, 0), Vector3(0, 0, 0.022), kel2)
		for y: float in [1.75, 2.45]:
			m.tanko(Vector3(s * 0.895, y - 0.05, 3.455), Vector3(s * 0.895, y + 0.05, 3.455), 0.014, kel2, -1.0, 8)
		# Runkopalkit ja taka-akselin tuki.
		_palkki(m, Vector3(s * 0.62, 1.03, -0.10), Vector3(s * 0.62, 1.03, 3.25), Vector3(0.05, 0, 0), Vector3(0, 0.07, 0), kel2)
		_palkki(m, Vector3(s * 0.52, 1.02, 3.12), Vector3(s * 0.22, 0.52, 3.02), Vector3(0.045, 0, 0), Vector3(0, 0, 0.07), kel2)
		_palkki(m, Vector3(s * 0.62, 1.05, 2.45), Vector3(s * 0.24, 0.54, 2.96), Vector3(0.03, 0, 0), Vector3(0, 0.035, 0), kel2)
		# Etuakselin vetokotelot.
		_pelti(m, [Vector2(-0.16, 0.56), Vector2(-0.16, 1.22), Vector2(0.16, 1.22), Vector2(0.16, 0.56)], s * 0.93, 0.16, kel2, 0.07)
		_palkki(m, Vector3(s * 0.72, 1.16, 0.0), Vector3(s * 0.92, 1.16, 0.0), Vector3(0, 0.08, 0), Vector3(0, 0, 0.09), kel2)
	_pala(m, Vector3(0, 0.74, 0), Vector3(1.75, 0.20, 0.20), kel2)
	m.sorvi(Vector3(-0.18, 0.74, 0.02), Vector3.RIGHT, [Vector2(0, 0), Vector2(0.14, 0), Vector2(0.20, 0.08), Vector2(0.20, 0.28), Vector2(0.14, 0.36), Vector2(0, 0.36)], musta, 20)
	_pala(m, Vector3(0, 0.46, 3.0), Vector3(1.70, 0.13, 0.13), kel2)
	m.tanko(Vector3(0, 0.50, 2.86), Vector3(0, 0.50, 3.14), 0.055, musta, -1.0, 12)
	m.tanko(Vector3(-0.80, 0.42, 3.20), Vector3(0.80, 0.42, 3.20), 0.018, teras, -1.0, 8)  # raidetanko
	_sylinteri(m, Vector3(-0.10, 0.56, 3.19), Vector3(0.62, 0.45, 3.19), 0.030, 0.62)
	# Olkien poisto perässä: tumma aukko ja kumiliuskat, valot, heijastimet ja hitaan ajoneuvon kolmio.
	_pala(m, Vector3(0, 1.98, 4.422), Vector3(1.50, 0.42, 0.006), Pikku._maali(Color(0.010, 0.009, 0.008), 0.95))
	for k in 9:
		var x := (k - 4) * 0.166
		var dz := 0.010 * sin(k * 2.3)
		var kumi := Pikku._maali(Color(0.05, 0.05, 0.052), 0.8)
		_palkki(m, Vector3(x, 2.18, 4.432), Vector3(x + 0.004 * cos(k * 3.0), 1.62, 4.455 + dz), Vector3(0.078, 0, 0), Vector3(0, 0, 0.004), kumi)
	_pala(m, Vector3(0, 2.20, 4.440), Vector3(1.54, 0.05, 0.03), kel2)
	for s: float in [-1.0, 1.0]:
		Pikku.laatta(m, s * 0.70, 2.44, Vector2(0.15, 0.09), 4.445, 0.04, musta, 0.01)
		Pikku.laatta(m, s * 0.70, 2.44, Vector2(0.13, 0.07), 4.456, 0.02, Pikku._maali(Color(0.62, 0.02, 0.015), 0.12), 0.01)
	m.loft(_kolmio(Vector3(0, 2.44, 4.428), 0.20), Pikku._maali(Color(0.55, 0.02, 0.02), 0.3), true, 20.0)
	m.loft(_kolmio(Vector3(0, 2.44, 4.434), 0.125), Pikku._maali(Color(0.95, 0.30, 0.04), 0.5), true, 20.0)
	# Oikea kylki: moottorin luukut säleikköineen ja polttoainesäiliö.
	_pelti(m, [Vector2(0.60, 2.58), Vector2(2.40, 2.58), Vector2(2.40, 1.20), Vector2(0.92, 1.12), Vector2(0.76, 1.70)], 0.90, 0.20, kel2, 0.04)
	_luukku(m, [Vector2(0.72, 2.52), Vector2(1.84, 2.52), Vector2(1.84, 1.94), Vector2(0.80, 1.94)], 1.0, 1.0, kel, Vector2(1.78, 2.23))
	_luukku(m, [Vector2(0.82, 1.88), Vector2(1.84, 1.88), Vector2(1.84, 1.26), Vector2(0.98, 1.22)], 1.0, 1.0, kel, Vector2(1.78, 1.57))
	_luukku(m, [Vector2(1.90, 2.52), Vector2(2.35, 2.52), Vector2(2.35, 1.28), Vector2(1.90, 1.26)], 1.0, 1.0, kel, Vector2(1.96, 1.9))
	for q: Array in [[0.92, 2.27, 2.45], [0.92, 2.00, 2.18], [1.02, 1.62, 1.80], [1.06, 1.34, 1.52]]:
		_saleikko(m, Vector2(q[0], q[1]), Vector2(1.70, q[2]), 1.0, 1.015, kel2)
	Pikku.tasoteksti(m, "DIESEL", 0.05, Vector3(1.018, 2.30, 2.13), pun, Vector3(0, 0, -1))
	_pelti(m, [Vector2(-0.70, 1.72), Vector2(-0.70, 2.20), Vector2(0.52, 2.20), Vector2(0.52, 1.72)], 0.985, 0.36, kel, 0.07)
	for z: float in [-0.42, 0.24]:
		for sx: float in [-1.0, 1.0]:
			_palkki(m, Vector3(0.985 + sx * 0.186, 1.70, z), Vector3(0.985 + sx * 0.186, 2.22, z), Vector3(0.004, 0, 0), Vector3(0, 0, 0.022), musta)
		_pala(m, Vector3(0.985, 2.206, z), Vector3(0.37, 0.008, 0.044), musta)
		_pala(m, Vector3(0.90, 1.70, z), Vector3(0.52, 0.04, 0.05), kel2)
	m.sorvi(Vector3(1.05, 2.20, -0.10), Vector3.UP, [Vector2(0, 0), Vector2(0.045, 0), Vector2(0.045, 0.03), Vector2(0.055, 0.03), Vector2(0.055, 0.055), Vector2(0.045, 0.062), Vector2(0, 0.062)], musta, 18)
	# Vasen kylki: puintikelan, puhaltimen ja seulojen hihnat, elevaattori ja suojapelti.
	var p1 := Vector2(0.52, 1.62)
	var p2 := Vector2(1.72, 2.06)
	var p3 := Vector2(1.30, 1.34)
	var p4 := Vector2(1.95, 1.22)
	var p5 := Vector2(2.18, 1.72)
	_pyora(m, -0.875, p1, 0.31, kel2, 0.05, 6)
	_pyora(m, -0.875, p2, 0.15, musta, 0.05)
	_pyora(m, -0.875, p3, 0.085, musta, 0.05)
	_hihna(m, -0.875, [[p1, 0.31], [p2, 0.15], [p3, 0.085]], 0.013)
	_pyora(m, -0.945, p2, 0.10, musta, 0.04)
	_pyora(m, -0.945, p4, 0.17, pun, 0.04)
	_pyora(m, -0.945, p5, 0.12, kel2, 0.04)
	_hihna(m, -0.945, [[p2, 0.10], [p4, 0.17], [p5, 0.12]])
	_palkki(m, Vector3(-0.835, 1.52, 1.18), Vector3(-0.835, 1.92, 1.52), Vector3(0.018, 0, 0), Vector3(0, 0.022, -0.022), pun)  # kiristimen varsi
	_pyora(m, -0.875, Vector2(1.05, 1.70), 0.07, musta, 0.05)
	_luukku(m, [Vector2(0.12, 2.54), Vector2(2.34, 2.54), Vector2(2.34, 2.30), Vector2(0.12, 2.12)], -1.0, 0.812, kel2, Vector2(1.2, 2.42))
	# Rajaiselevaattori: punainen vino kotelo pyöristetyin päin.
	_pelti(m, [Vector2(2.62, 0.90), Vector2(2.86, 0.92), Vector2(2.40, 2.96), Vector2(2.18, 2.92)], -0.985, 0.14, pun, 0.07)
	m.sorvi(Vector3(-1.07, 1.02, 2.73), Vector3.RIGHT, [Vector2(0, 0), Vector2(0.07, 0), Vector2(0.07, 0.03), Vector2(0, 0.03)], musta, 14)
	_pala(m, Vector3(-0.93, 2.90, 2.10), Vector3(0.14, 0.16, 0.36), pun)


## Tasasivuinen kolmiolevy (kärki ylös) xy-tasossa kahtena renkaana.
static func _kolmio(c: Vector3, r: float) -> Array:
	var out := []
	for z: float in [-0.003, 0.003]:
		var q := PackedVector3Array()
		for k in 3:
			var a := PI / 2.0 + k * TAU / 3.0
			q.append(c + Vector3(cos(a) * r, sin(a) * r - r * 0.2, z))
		out.append(q)
	return out


static func _suorakaide(hx: float, z0: float, z1: float, y: float) -> PackedVector3Array:
	return PackedVector3Array([Vector3(hx, y, z0), Vector3(-hx, y, z0), Vector3(-hx, y, z1), Vector3(hx, y, z1)])


## Viljasäiliö: alhaalta kapeneva, prässätyt vaot, tukipuut ja ikkuna kuljettajan takana.
static func _sailio(m: Muoto) -> void:
	var kel := Pikku._maali(KELTAINEN, 0.38)
	var kel2 := Pikku._maali(KELTAINEN.darkened(0.10), 0.45)
	var pun := Pikku._maali(PUNAINEN, 0.42)
	var musta := _mustaa()
	var z0 := SAILIO_Z.x
	var z1 := SAILIO_Z.y
	m.hila([_suorakaide(0.76, 0.14, 1.66, 2.58), _suorakaide(0.97, z0, z1, 2.90), _suorakaide(0.97, z0, z1, 3.72), _suorakaide(1.0, z0 - 0.03, z1 + 0.03, 3.73), _suorakaide(1.0, z0 - 0.03, z1 + 0.03, 3.77),
		_suorakaide(0.94, z0 + 0.03, z1 - 0.03, 3.77), _suorakaide(0.94, z0 + 0.03, z1 - 0.03, 2.935)], kel, false, 25.0)
	m.kansi(_suorakaide(0.94, z0 + 0.03, z1 - 0.03, 2.935), Vector3.UP, Pikku._maali(Color(0.30, 0.20, 0.08), 0.8))
	for y: float in [3.10, 3.50]:  # vaakavaot
		for s: float in [-1.0, 1.0]:
			_palkki(m, Vector3(s * 0.975, y, z0 + 0.05), Vector3(s * 0.975, y, z1 - 0.05), Vector3(0.014, 0, 0), Vector3(0, 0.020, 0), kel2)
		_palkki(m, Vector3(-0.90, y, z1 + 0.004), Vector3(0.90, y, z1 + 0.004), Vector3(0, 0.020, 0), Vector3(0, 0, 0.014), kel2)
	for s: float in [-1.0, 1.0]:
		for z: float in [z0 + 0.62, z0 + 1.30]:
			_palkki(m, Vector3(s * 0.976, 2.92, z), Vector3(s * 0.976, 3.72, z), Vector3(0.014, 0, 0), Vector3(0, 0, 0.018), kel2)
		_pala(m, Vector3(s * 0.983, 3.30, 0.90), Vector3(0.018, 0.30, 0.96), kel)  # tausta tekstille
		_kylkiteksti(m, "SAMPO", 0.150, s, 0.9930, 0.90, 3.345, pun)
		_kylkiteksti(m, "30", 0.105, s, 0.9930, 0.90, 3.205, pun)
	_palkki(m, Vector3(-0.94, 3.66, 0.90), Vector3(0.94, 3.66, 0.90), Vector3(0, 0.02, 0), Vector3(0, 0, 0.02), kel2)
	Pikku.tasoteksti(m, "SAMPO", 0.10, Vector3(-0.50, 3.60, z0 - 0.002), pun, Vector3.LEFT)
	Pikku.tasoteksti(m, "30", 0.08, Vector3(-0.50, 3.48, z0 - 0.002), pun, Vector3.LEFT)
	Pikku.laatta(m, 0.46, 3.36, Vector2(0.40, 0.30), z0 - 0.004 + 0.006, 0.012, musta, 0.03)
	m.tf = Transform3D(Basis(Vector3.UP, PI), Vector3(0.46, 3.36, z0 - 0.012))
	Pikku.laatta(m, 0, 0, Vector2(0.36, 0.26), 0.0, 0.004, Pikku._maali(Color(0.10, 0.12, 0.13), 0.06), 0.02)
	m.tf = Transform3D.IDENTITY
	# Purkuputken pystyosa säiliön vasemmassa takakulmassa: putki kääntyy sen päällä.
	m.sorvi(Vector3(-0.95, 2.60, 1.80), Vector3.UP, [Vector2(0, 0), Vector2(0.165, 0), Vector2(0.165, 0.60), Vector2(0.195, 0.61), Vector2(0.195, 0.69), Vector2(0, 0.69)], kel2, 20)
	for k in 8:
		var a := k * TAU / 8.0
		m.tanko(Vector3(-0.95 + cos(a) * 0.180, 3.28, 1.80 + sin(a) * 0.180), Vector3(-0.95 + cos(a) * 0.180, 3.305, 1.80 + sin(a) * 0.180), 0.010, _teras(), -1.0, 6)


## Moottorin yläosat: jäähdyttimen verkko, pakoputki läppineen (savu kohdassa 0,6 / 3,8 / 2,9) ja ilman esipuhdistin.
static func _moottori(m: Muoto) -> void:
	var kel := Pikku._maali(KELTAINEN, 0.38)
	var musta := _mustaa()
	var ruoste := Pikku._metalli(Color(0.26, 0.17, 0.12), 0.75)
	_pelti(m, [Vector2(1.98, 2.60), Vector2(2.10, 3.26), Vector2(2.52, 3.20), Vector2(2.56, 2.66)], 0.52, 0.66, kel, 0.03)
	for s: float in [-1.0, 1.0]:  # ritilät kyljissä
		var x := 0.52 + s * 0.332
		_pelti(m, [Vector2(2.08, 2.72), Vector2(2.16, 3.19), Vector2(2.46, 3.14), Vector2(2.49, 2.74)], x, 0.004, Pikku._maali(Color(0.012, 0.012, 0.012), 0.9), 0.02)
		for k in 11:
			var y := 2.76 + k * 0.038
			m.tanko(Vector3(x + s * 0.003, y, 2.09 + (y - 2.72) * 0.17), Vector3(x + s * 0.003, y, 2.485 - (y - 2.72) * 0.06), 0.003, musta, -1.0, 5)
		for k in 10:
			var z := 2.13 + k * 0.036
			m.tanko(Vector3(x + s * 0.004, 2.74, z), Vector3(x + s * 0.004, 3.15, z), 0.003, musta, -1.0, 5)
	m.sorvi(Vector3(0.6, 2.68, 2.90), Vector3.UP, [Vector2(0, 0), Vector2(0.040, 0), Vector2(0.040, 0.14), Vector2(0.085, 0.17), Vector2(0.085, 0.62), Vector2(0.040, 0.66), Vector2(0.036, 1.02), Vector2(0.029, 1.02), Vector2(0.029, 0.90), Vector2(0, 0.90)], ruoste, 18, 40.0)
	m.tf = Transform3D(Basis(Vector3.RIGHT, -0.75), Vector3(0.6, 3.705, 2.935))
	m.sorvi(Vector3(0, 0, -0.035), Vector3.UP, [Vector2(0, 0), Vector2(0.044, 0), Vector2(0.044, 0.005), Vector2(0, 0.005)], ruoste, 16)
	m.tf = Transform3D.IDENTITY
	m.sorvi(Vector3(-0.30, 2.68, 3.02), Vector3.UP, [Vector2(0, 0), Vector2(0.075, 0), Vector2(0.075, 0.10), Vector2(0.200, 0.12), Vector2(0.205, 0.14), Vector2(0.10, 0.155), Vector2(0.10, 0.175), Vector2(0.165, 0.19), Vector2(0.170, 0.21),
		Vector2(0.09, 0.225), Vector2(0.09, 0.245), Vector2(0.130, 0.26), Vector2(0.130, 0.28), Vector2(0.05, 0.30), Vector2(0, 0.305)], kel, 26, 40.0)


## Ohjaamotasanne: karkea kansi, punaiset kaiteet, istuin, ohjauspylväs mittareineen, vivut, valot ja tikkaat. Mitat ovat
## kaisua_koneet.gd:n vakioista, koska kuskin asento (kaisua_ajoneuvo.gd kuski) lasketaan niistä.
static func _tasanne(m: Muoto, istuin: Vector3, pylvas: Vector3, ratti: Vector3, kallio: float) -> void:
	var kel := Pikku._maali(KELTAINEN, 0.38)
	var kel2 := Pikku._maali(KELTAINEN.darkened(0.10), 0.45)
	var pun := Pikku._maali(PUNAINEN, 0.42)
	var musta := _mustaa()
	var teras := _teras()
	_pala(m, Vector3(0, 2.262, -0.665), Vector3(1.50, 0.070, 1.27), kel)
	_pala(m, Vector3(0, 2.2985, -0.665), Vector3(1.44, 0.003, 1.21), Pikku._maali(Color(0.09, 0.09, 0.09), 0.85))
	for k in 20:  # liukuesteen harjat
		_pala(m, Vector3(0, 2.300, -1.24 + k * 0.060), Vector3(1.40, 0.003, 0.012), teras)
	_pelti(m, [Vector2(-1.22, 2.23), Vector2(-0.02, 2.23), Vector2(-0.02, 1.62), Vector2(-0.22, 1.70), Vector2(-0.48, 2.06)], 0.0, 1.16, kel2, 0.03)
	# Kaiteet: oikealla koko sivu, vasemmalla vain istuimen kohta (tikkaiden aukko edessä), edessä matala.
	m.putki([Vector3(0.72, 2.28, -1.24), Vector3(0.72, 2.98, -1.24), Vector3(0.72, 3.08, -1.14), Vector3(0.72, 3.08, -0.24), Vector3(0.72, 2.98, -0.13), Vector3(0.72, 2.28, -0.13)], 0.017, pun, 10, 4)
	m.putki([Vector3(-0.72, 2.28, -0.74), Vector3(-0.72, 2.98, -0.74), Vector3(-0.72, 3.08, -0.65), Vector3(-0.72, 3.08, -0.24), Vector3(-0.72, 2.98, -0.13), Vector3(-0.72, 2.28, -0.13)], 0.017, pun, 10, 4)
	m.tanko(Vector3(0.72, 2.70, -1.24), Vector3(0.72, 2.70, -0.13), 0.013, pun, -1.0, 8)
	m.tanko(Vector3(-0.72, 2.70, -0.74), Vector3(-0.72, 2.70, -0.13), 0.013, pun, -1.0, 8)
	m.putki([Vector3(0.72, 2.80, -1.24), Vector3(0.40, 2.80, -1.26), Vector3(-0.40, 2.80, -1.26), Vector3(-0.68, 2.80, -1.25), Vector3(-0.72, 2.74, -1.24), Vector3(-0.72, 2.28, -1.24)], 0.017, pun, 10, 4)
	# Istuin: punainen jalusta, palje ja mustat pehmusteet.
	_pelti(m, [Vector2(-0.68, 2.29), Vector2(-0.30, 2.29), Vector2(-0.32, 2.42), Vector2(-0.66, 2.42)], 0.0, 0.34, pun, 0.02)
	for k in 3:
		_pelti(m, [Vector2(-0.64 + 0.010 * (k % 2), 2.42 + k * 0.038), Vector2(-0.34 - 0.010 * (k % 2), 2.42 + k * 0.038), Vector2(-0.34 - 0.010 * (k % 2), 2.455 + k * 0.038), Vector2(-0.64 + 0.010 * (k % 2), 2.455 + k * 0.038)], 0.0, 0.30, musta, 0.012)
	var nahka := Pikku._maali(Color(0.045, 0.043, 0.042), 0.5)
	var y := istuin.y - 0.005
	m.levy(Muoto.pyorista([Vector2(-0.71, y - 0.065), Vector2(-0.29, y - 0.065), Vector2(-0.29, y - 0.002), Vector2(-0.69, y), Vector2(-0.725, y - 0.025)], 0.024, 3), 0.215, 0.016, nahka, 0.0, 4)
	m.levy(Muoto.pyorista([Vector2(-0.292, y), Vector2(-0.225, y + 0.33), Vector2(-0.165, y + 0.33), Vector2(-0.220, y - 0.01)], 0.024, 3), 0.215, 0.016, nahka, 0.0, 4)
	# Ohjauspylväs, kotelo ja mittaritaulu.
	m.tanko(pylvas, ratti, 0.026, musta, -1.0, 12)
	_pelti(m, [Vector2(-1.27, 2.29), Vector2(-1.10, 2.29), Vector2(-1.04, 2.62), Vector2(-1.12, 2.74), Vector2(-1.22, 2.70)], 0.0, 0.15, kel, 0.02)
	m.tf = Transform3D(Basis(Vector3.RIGHT, -0.75), Vector3(0, 2.86, -1.20))
	Pikku.laatta(m, 0, 0, Vector2(0.44, 0.17), 0.03, 0.06, kel2, 0.03)
	for q: Array in [[-0.13, 0.050], [0.0, 0.040], [0.12, 0.040]]:
		m.sorvi(Vector3(q[0], 0, 0.028), Vector3.BACK, [Vector2(0, 0), Vector2(q[1], 0), Vector2(q[1], 0.012), Vector2(float(q[1]) - 0.006, 0.012), Vector2(float(q[1]) - 0.006, 0.006), Vector2(0, 0.006)], musta, 20)
		m.sorvi(Vector3(q[0], 0, 0.032), Vector3.BACK, [Vector2(0, 0), Vector2(float(q[1]) - 0.007, 0), Vector2(float(q[1]) - 0.007, 0.004), Vector2(0, 0.004)], Pikku._maali(Color(0.80, 0.79, 0.74), 0.3), 20)
		m.tanko(Vector3(q[0], 0, 0.038), Vector3(float(q[0]) - 0.020, 0.022, 0.038), 0.002, Pikku._maali(Color(0.6, 0.05, 0.03), 0.4), -1.0, 4)
	m.tf = Transform3D.IDENTITY
	m.tanko(Vector3(0, 2.72, -1.17), Vector3(0, 2.86, -1.21), 0.03, kel2, -1.0, 10)
	m.sorvi(ratti - Basis(Vector3.RIGHT, kallio) * Vector3(0, 0.025, 0), Basis(Vector3.RIGHT, kallio) * Vector3.UP, [Vector2(0, 0), Vector2(0.045, 0), Vector2(0.045, 0.030), Vector2(0.030, 0.045), Vector2(0, 0.048)], musta, 18)
	for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK]:  # puolat kello 3, 9 ja 6: otteet (kymmentä vaille kaksi) vapaana
		m.tanko(ratti, ratti + Basis(Vector3.RIGHT, kallio) * d * 0.18, 0.011, musta, 0.009, 8)
	# Vivut oikean kaiteen vieressä.
	_pelti(m, [Vector2(-0.98, 2.29), Vector2(-0.52, 2.29), Vector2(-0.56, 2.52), Vector2(-0.94, 2.52)], 0.62, 0.12, kel2, 0.03)
	for k in 4:
		var a := Vector3(0.62, 2.51, -0.89 + k * 0.095)
		var b := a + Vector3(-0.01, 0.27, -0.05 + 0.035 * k)
		m.tanko(a, b, 0.007, teras, -1.0, 8)
		m.sorvi(b - Vector3(0, 0.014, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.014, 0.004), Vector2(0.021, 0.022), Vector2(0.016, 0.038), Vector2(0, 0.043)], [pun, musta, musta, Pikku._maali(Color(0.75, 0.62, 0.08), 0.4)][k], 14, 70.0)
	# Ajovalot kaiteen kulmissa.
	for s: float in [-1.0, 1.0]:
		var c := Vector3(s * 0.60, 3.04, -1.28)
		m.tanko(Vector3(s * 0.60, 2.80, -1.255), c, 0.013, musta, -1.0, 8)
		m.sorvi(c + Vector3(0, 0, 0.055), Vector3.FORWARD, [Vector2(0, 0), Vector2(0.05, 0.006), Vector2(0.082, 0.045), Vector2(0.090, 0.085), Vector2(0.090, 0.10), Vector2(0.080, 0.10), Vector2(0.078, 0.092)], musta, 22, 60.0)
		m.sorvi(c + Vector3(0, 0, -0.035), Vector3.FORWARD, [Vector2(0, 0), Vector2(0.079, 0), Vector2(0.074, 0.010), Vector2(0.04, 0.018), Vector2(0, 0.021)], Pikku._maali(Color(0.78, 0.79, 0.77), 0.05), 22, 70.0)
	# Tikkaat vasemmalla, eturenkaan edessä: U-profiilit ja viisi askelmaa.
	for z: float in [-1.27, -0.83]:
		_palkki(m, Vector3(-1.02, 0.46, z), Vector3(-0.79, 2.28, z), Vector3(0.055, 0, 0), Vector3(0, 0, 0.010), kel)
	for k in 5:
		var t := 0.06 + k * 0.205
		var c := Vector3(-1.02, 0.46, -1.05).lerp(Vector3(-0.79, 2.28, -1.05), t)
		_pala(m, c, Vector3(0.13, 0.022, 0.42), kel2)
		for i in 5:
			_pala(m, c + Vector3(0, 0.013, -0.16 + i * 0.08), Vector3(0.12, 0.004, 0.012), teras)


## Syöttökuilu, leikkuupöytä, jakokärjet, terä ja vasemman päädyn hihnat (kela ja ruuvi ovat omia solmujaan).
static func _poyta(m: Muoto) -> void:
	var kel := Pikku._maali(KELTAINEN, 0.38)
	var kel2 := Pikku._maali(KELTAINEN.darkened(0.10), 0.45)
	var musta := _mustaa()
	var teras := _teras()
	var kulunut := Pikku._metalli(Color(0.44, 0.42, 0.40), 0.35)
	_pelti(m, [Vector2(0.10, 1.78), Vector2(-0.16, 1.80), Vector2(-1.76, 1.04), Vector2(-1.93, 1.00), Vector2(-1.93, 0.34), Vector2(-1.72, 0.34), Vector2(0.10, 1.06)], 0.0, 1.14, kel, 0.03)
	for t: float in [0.10, 0.36, 0.62, 0.88]:  # kuilun kannen poikkijäykisteet
		var p := Vector2(-0.16, 1.80).lerp(Vector2(-1.76, 1.04), t)
		_palkki(m, Vector3(-0.54, p.y + 0.012, p.x), Vector3(0.54, p.y + 0.012, p.x), Vector3(0, 0.010, 0.005), Vector3(0, -0.012, 0.024), kel2)
	_luukku(m, [Vector2(-0.20, 1.60), Vector2(-1.62, 0.92), Vector2(-1.62, 0.62), Vector2(-0.20, 1.26)], 1.0, 0.570, kel2, Vector2(-0.9, 1.10))
	_luukku(m, [Vector2(-0.10, 1.66), Vector2(-1.80, 0.86), Vector2(-1.80, 0.66), Vector2(-0.10, 1.40)], -1.0, 0.600, Pikku._maali(PUNAINEN, 0.42))  # ketjusuoja
	for s: float in [-1.0, 1.0]:
		_sylinteri(m, Vector3(s * 0.66, 0.60, -0.14), Vector3(s * 0.66, 0.52, -1.80), 0.045, 0.6, kel2)
	# Pöydän kouru: ohut pelti takaseinästä pohjaan koko leveydellä.
	var kouru := PackedVector2Array([Vector2(-1.93, 1.06), Vector2(-1.90, 1.06), Vector2(-1.90, 0.38), Vector2(-2.02, 0.16), Vector2(-2.90, 0.15), Vector2(-2.90, 0.18), Vector2(-2.05, 0.19), Vector2(-1.93, 0.40)])
	var r := []
	for x: float in [-2.10, 2.10]:
		var q := PackedVector3Array()
		for p in kouru:
			q.append(Vector3(x, p.y, p.x))
		r.append(q)
	m.loft(r, kel, true, 25.0)
	_pala(m, Vector3(0, 1.075, -1.915), Vector3(4.44, 0.090, 0.090), kel2)
	_pala(m, Vector3(0, 0.62, -1.882), Vector3(4.20, 0.050, 0.040), kel2)
	for k in 7:
		if k != 3:
			_pala(m, Vector3((k - 3) * 0.66, 0.72, -1.880), Vector3(0.050, 0.66, 0.036), kel2)
	for s: float in [-1.0, 1.0]:
		_pelti(m, [Vector2(-1.87, 1.12), Vector2(-1.87, 0.26), Vector2(-2.03, 0.13), Vector2(-2.95, 0.13), Vector2(-3.02, 0.34), Vector2(-2.42, 0.74), Vector2(-2.24, 1.12)], s * 2.10, 0.034, kel, 0.03)
		# Jakokärki ja sen ohjainrauta.
		var kar := []
		for q: Array in [[-2.88, 0.13, 0.56, 0.055], [-3.12, 0.12, 0.36, 0.045], [-3.36, 0.11, 0.21, 0.026], [-3.50, 0.10, 0.125, 0.008]]:
			kar.append(PackedVector3Array([Vector3(s * 2.10 + float(q[3]), q[1], q[0]), Vector3(s * 2.10 - float(q[3]), q[1], q[0]), Vector3(s * 2.10 - float(q[3]) * 0.35, q[2], q[0]), Vector3(s * 2.10 + float(q[3]) * 0.35, q[2], q[0])]))
		m.loft(kar, kel, true, 28.0)
		m.putki([Vector3(s * 2.10, 0.12, -3.49), Vector3(s * 2.13, 0.30, -3.42), Vector3(s * 2.17, 0.58, -3.12), Vector3(s * 2.16, 0.82, -2.66), Vector3(s * 2.13, 0.92, -2.28)], 0.008, kel2, 7, 4)
		# Kelan kannatin reikineen ja nostosylinteri.
		_pelti(m, [Vector2(-1.90, 1.16), Vector2(-1.90, 1.03), Vector2(-2.60, 1.30), Vector2(-2.86, 1.35), Vector2(-2.86, 1.45), Vector2(-2.60, 1.45)], s * 2.165, 0.045, kel, 0.03)
		for k in 6:
			m.sorvi(Vector3(s * 2.186, 1.16 + k * 0.046, -2.06 - k * 0.095), Vector3(s, 0, 0), [Vector2(0, 0), Vector2(0.014, 0), Vector2(0.014, 0.002), Vector2(0, 0.002)], musta, 10)
		_sylinteri(m, Vector3(s * 2.165, 0.66, -1.99), Vector3(s * 2.165, 1.22, -2.40), 0.026, 0.58)
		m.sorvi(Vector3(s * 2.13, 1.40, -2.72), Vector3(s, 0, 0), [Vector2(0, 0), Vector2(0.055, 0), Vector2(0.055, 0.07), Vector2(0.040, 0.085), Vector2(0, 0.085)], musta, 16)
	# Terä: sormet, terälaput ja kulmarauta.
	_pala(m, Vector3(0, 0.160, -2.895), Vector3(4.16, 0.022, 0.060), kulunut)
	for i in 42:
		var x := -2.05 + i * 0.1
		m.sorvi(Vector3(x, 0.175, -2.90), Vector3(0, 0.02, -1), [Vector2(0, 0), Vector2(0.015, 0), Vector2(0.012, 0.06), Vector2(0.003, 0.125), Vector2(0, 0.126)], kulunut, 6, 60.0)
		var lappu := []
		for y: float in [0.186, 0.190]:
			lappu.append(PackedVector3Array([Vector3(x + 0.096, y, -2.905), Vector3(x + 0.004, y, -2.905), Vector3(x + 0.040, y, -2.985), Vector3(x + 0.060, y, -2.985)]))
		m.loft(lappu, teras, true, 20.0)
	# Vasemman päädyn voimansiirto: akseli kuilulta, hihnapyörät ruuville, kelalle ja terän heiluriin.
	m.tanko(Vector3(-0.60, 0.86, -1.82), Vector3(-2.24, 0.86, -1.82), 0.020, teras, -1.0, 10)
	var a := Vector2(-1.82, 0.86)
	var ru := Vector2(-2.25, 0.45)
	var ke := Vector2(-2.72, 1.40)
	var va := Vector2(-2.02, 1.10)
	_pyora(m, -2.215, a, 0.10, musta, 0.04)
	_pyora(m, -2.215, ru, 0.20, kel2, 0.04)
	_hihna(m, -2.215, [[a, 0.10], [ru, 0.20]])
	_pyora(m, -2.265, a, 0.075, musta, 0.034)
	_pyora(m, -2.265, va, 0.13, kel2, 0.034)
	_hihna(m, -2.265, [[a, 0.075], [va, 0.13]], 0.008)
	_pyora(m, -2.235, ke, 0.17, kel2, 0.034)
	_pyora(m, -2.235, va, 0.06, musta, 0.034)
	_hihna(m, -2.235, [[ke, 0.17], [va, 0.06]], 0.008)
	_pelti(m, [Vector2(-2.62, 0.16), Vector2(-2.62, 0.42), Vector2(-2.86, 0.36), Vector2(-2.86, 0.16)], -2.17, 0.10, musta, 0.03)
	_palkki(m, Vector3(-2.24, 0.45, -2.25), Vector3(-2.24, 0.27, -2.74), Vector3(0.010, 0, 0), Vector3(0, 0.018, 0), teras)


## Kelan vakio-osat: kuusikulmaiset päätypellit, akseli ja tuet. Lavat (piikit aina alaspäin) ovat omia solmujaan.
const KELA_R := 0.52
const LAPOJA := 6


static func _kela(m: Muoto) -> void:
	var pun := Pikku._maali(PUNAINEN, 0.42)
	var pun2 := Pikku._maali(PUNAINEN.darkened(0.15), 0.5)
	var teras := _teras()
	m.tanko(Vector3(-2.06, 0, 0), Vector3(2.06, 0, 0), 0.032, teras, -1.0, 12)
	for x: float in [-1.99, 1.99]:
		var kuusi := []
		for k in LAPOJA:
			var a := (k + 0.5) * TAU / LAPOJA + TAU / 12.0
			kuusi.append(Vector2(cos(a), sin(a)) * 0.605)
		_pelti(m, kuusi, x, 0.012, pun, 0.03)
		for k in LAPOJA:
			var d := Vector3(0, sin(k * TAU / LAPOJA), cos(k * TAU / LAPOJA))
			_palkki(m, Vector3(x, 0, 0) + d * 0.06, Vector3(x, 0, 0) + d * 0.50, Vector3(0.016, 0, 0), d.cross(Vector3.RIGHT) * 0.016, pun2)
		m.tanko(Vector3(x - 0.03, 0, 0), Vector3(x + 0.03, 0, 0), 0.085, pun2, -1.0, 18)
	for x: float in [-0.66, 0.66]:
		for k in LAPOJA:
			var d := Vector3(0, sin(k * TAU / LAPOJA), cos(k * TAU / LAPOJA))
			_palkki(m, Vector3(x, 0, 0) + d * 0.03, Vector3(x, 0, 0) + d * (KELA_R - 0.02), Vector3(0.004, 0, 0), d.cross(Vector3.RIGHT) * 0.014, pun2)
		m.tanko(Vector3(x - 0.02, 0, 0), Vector3(x + 0.02, 0, 0), 0.055, pun2, -1.0, 14)


static func _lapa(m: Muoto) -> void:
	var pun := Pikku._maali(PUNAINEN, 0.42)
	var piikki := _teras(0.3)
	m.tanko(Vector3(-1.97, 0, 0), Vector3(1.97, 0, 0), 0.019, pun, -1.0, 10)
	for i in 26:
		var x := -1.90 + i * 0.152
		m.tanko(Vector3(x - 0.014, 0, 0), Vector3(x + 0.014, 0, 0), 0.026, piikki, -1.0, 8)
		m.putki([Vector3(x, -0.018, 0.0), Vector3(x, -0.11, 0.010), Vector3(x, -0.20, 0.035)], 0.0042, piikki, 5, 3)


## Syöttöruuvi: putki, vastakkaiskätiset kierteet reunoilta keskelle ja keskellä sormet.
static func _ruuvi(m: Muoto) -> void:
	var kel := Pikku._maali(KELTAINEN.darkened(0.05), 0.4)
	var kierre := Pikku._kaksipuolinen(Color(0.44, 0.40, 0.34), 0.35)
	var teras := _teras(0.25)
	m.sorvi(Vector3(-2.04, 0, 0), Vector3.RIGHT, [Vector2(0, 0), Vector2(0.125, 0), Vector2(0.125, 4.08), Vector2(0, 4.08)], kel, 24)
	for s: float in [-1.0, 1.0]:
		var g := []
		var n := 96
		for k in n + 1:
			var t := float(k) / n
			var x := s * lerpf(2.0, 0.46, t)
			var a := t * TAU * 4.2 * s
			var d := Vector3(0, sin(a), cos(a))
			g.append(PackedVector3Array([Vector3(x, 0, 0) + d * 0.120, Vector3(x, 0, 0) + d * 0.180, Vector3(x, 0, 0) + d * 0.240]))
		m.avoin(g, kierre, Vector3(s, 0, 0), 60.0)
	for k in 10:
		var a := k * 2.39996
		var d := Vector3(0, sin(a), cos(a))
		var x := -0.38 + k * 0.084
		m.tanko(Vector3(x, 0, 0) + d * 0.12, Vector3(x, 0, 0) + d * 0.236, 0.0075, teras, 0.006, 8)


## Purkuputki nivelestä: kulma, vanteet, tukivaijeri ja kumisuu.
static func _purkuputki(m: Muoto) -> void:
	var kel := Pikku._maali(KELTAINEN, 0.38)
	var kel2 := Pikku._maali(KELTAINEN.darkened(0.10), 0.45)
	var musta := _mustaa()
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(0.185, 0), Vector2(0.185, 0.045), Vector2(0.150, 0.055), Vector2(0.150, 0.36), Vector2(0.10, 0.44), Vector2(0, 0.46)], kel, 24)
	var a := Vector3(0, 0.30, 0.02)
	var b := Vector3(0, 0.55, 3.2)
	var d := (b - a).normalized()
	m.sorvi(a, d, [Vector2(0, 0), Vector2(0.125, 0), Vector2(0.125, a.distance_to(b)), Vector2(0.112, a.distance_to(b)), Vector2(0.112, a.distance_to(b) - 0.5), Vector2(0, a.distance_to(b) - 0.5)], kel, 24)
	for t: float in [0.10, 0.46, 0.80]:
		var c := a.lerp(b, t)
		m.sorvi(c, d, [Vector2(0.124, 0), Vector2(0.140, 0.004), Vector2(0.140, 0.040), Vector2(0.124, 0.044)], kel2, 24)
	m.putki([a.lerp(b, 0.12) + Vector3(0, 0.13, 0), a.lerp(b, 0.30) + Vector3(0, 0.22, 0), a.lerp(b, 0.62) + Vector3(0, 0.21, 0), a.lerp(b, 0.82) + Vector3(0, 0.13, 0)], 0.007, musta, 6, 5)
	# Suu: kumikaulus kääntyy alas (vilja valuu kohdasta spout_tip 0 / 0,25 / 3,35).
	var suu := []
	for q: Array in [[0.0, 0.0, 0.132], [0.12, -0.30, 0.140], [0.22, -0.80, 0.145], [0.24, -1.15, 0.138]]:
		var ak := d.rotated(Vector3.RIGHT, -float(q[1]))
		var c := b + d * 0.0 + Vector3(0, -float(q[0]) * 0.55 * absf(float(q[1])), float(q[0]) * 0.85)
		suu.append(Muoto.soikio(c, Vector3(float(q[2]), 0, 0), ak.cross(Vector3.RIGHT).normalized() * float(q[2]), 20))
	m.loft(suu, Pikku._kaksipuolinen(Color(0.035, 0.035, 0.037), 0.8), false, 60.0)


## Leikkuupuimuri. Palauttaa {"front": [pyörät], "rear": [ohjausnivelet], "rear_spin": [pyörät], "reel": kela, "bats": [kelan lavat],
## "auger": ruuvi, "spout": purkuputken nivel, "grain": säiliön jyväpinta, "spout_tip": putken pää}. k = kaisua_koneet.gd (mitat).
static func puimuri(parent: Node3D, istuin: Vector3, pylvas: Vector3, ratti: Vector3, kallio: float, akselivali: float) -> Dictionary:
	var body := Node3D.new()
	parent.add_child(body)
	Pikku._osa(body, "puimuri_runko", _runko)
	Pikku._osa(body, "puimuri_sailio", _sailio)
	Pikku._osa(body, "puimuri_moottori", _moottori)
	Pikku._osa(body, "puimuri_tasanne", func(m: Muoto) -> void: _tasanne(m, istuin, pylvas, ratti, kallio))
	Pikku._osa(body, "puimuri_poyta", _poyta)
	var vanne := V.paint(Color(0.46, 0.05, 0.045))
	var front: Array[Node3D] = []
	var rear: Array[Node3D] = []
	var spin: Array[Node3D] = []
	for sx in [-1.0, 1.0]:
		front.append(V.wheel(parent, Vector3(sx * 1.25, 0.72, 0), 0.72, 0.42, 20, vanne, 0.55))
		var piv := Node3D.new()
		piv.position = Vector3(sx * 0.95, 0.42, akselivali)
		parent.add_child(piv)
		rear.append(piv)
		spin.append(V.wheel(piv, Vector3.ZERO, 0.42, 0.24, 14, vanne, 0.6))
	var reel := Node3D.new()
	reel.position = Vector3(0, 1.4, -2.72)
	parent.add_child(reel)
	Pikku._osa(reel, "puimuri_kela", _kela)
	var bats: Array[Node3D] = []
	for k in LAPOJA:
		var a := k * TAU / LAPOJA
		var lapa := Node3D.new()
		lapa.position = Vector3(0, sin(a), cos(a)) * KELA_R
		reel.add_child(lapa)
		Pikku._osa(lapa, "puimuri_lapa", _lapa)
		bats.append(lapa)
	var auger := Node3D.new()
	auger.position = Vector3(0, 0.45, -2.25)
	parent.add_child(auger)
	Pikku._osa(auger, "puimuri_ruuvi", _ruuvi)
	# Viljasäiliön jyväpinta (kaisua_ajoneuvo.gd skaalaa täyttöasteen mukaan).
	var grain := MeshInstance3D.new()
	grain.mesh = B.boxm(Vector3(1.86, 1.0, 1.86))
	grain.material_override = Pikku._maali(Color(0.62, 0.46, 0.20), 0.95)
	grain.position = Vector3(0, 2.96, 0.9)
	grain.scale = Vector3(1, 0.01, 1)
	parent.add_child(grain)
	# Purkuputki kääntyy säiliön vasemmassa takakulmassa, kuljetusasennossa taaksepäin kylkeä pitkin.
	var spout := Node3D.new()
	spout.position = Vector3(-0.95, 3.3, 1.8)
	parent.add_child(spout)
	Pikku._osa(spout, "puimuri_purkuputki", _purkuputki)
	var tip := Node3D.new()
	tip.position = Vector3(0, 0.25, 3.35)
	spout.add_child(tip)
	return {"front": front, "rear": rear, "rear_spin": spin, "reel": reel, "bats": bats, "auger": auger, "spout": spout, "grain": grain, "spout_tip": tip}


## Verkot valmiiksi pienissä erissä (kaisua.gd rakentaa tilan vaiheittain valikon takana): jokainen palautettu kutsu tekee osan
## koneista, noin 10–40 ms. Ilman tätä verkot syntyvät koneen luonnissa yhdellä kertaa.
static func esivaiheet() -> Array[Callable]:
	var v: Array[Callable] = []
	for q: Array in [[["puimuri_runko", _runko]], [["puimuri_poyta", _poyta]], [["puimuri_sailio", _sailio], ["puimuri_moottori", _moottori], ["puimuri_purkuputki", _purkuputki], ["puimuri_kela", _kela], ["puimuri_lapa", _lapa],
			["puimuri_ruuvi", _ruuvi]], [["paalain_runko", _paalain_runko]], [["paalain_luukku", _takaluukku], ["paalain_noukin", _noukin]]]:
		v.append(func() -> void:
			var n := Node3D.new()
			for o: Array in q:
				Pikku._osa(n, o[0], o[1])
			n.free())
	return v


# --- Paalain ----------------------------------------------------------------------------------------------------------------

const KAMMIO := Vector2(2.55, 1.05)  # paalikammion keskipiste (z, y)
const KAMMIO_R := 0.80


## Kammion kaareva pelti kulmasta a0 kulmaan a1 (astetta, 0 = taakse, 90 = ylös) ja telat sen sisällä. o = solmun origo (z, y).
static func _kaaripelti(m: Muoto, a0: float, a1: float, telat: Array, o: Vector2, mat: Material, mat2: Material) -> void:
	var c := KAMMIO - o
	var pelti := Pikku._kaksipuolinen(PAALAIN_PUNA, 0.42)
	var g := []
	var n := 7
	for k in n + 1:
		var a := deg_to_rad(lerpf(a0, a1, float(k) / n))
		g.append(PackedVector3Array([_pinta(KAMMIO_R, a, -0.70, c), _pinta(KAMMIO_R, a, 0.70, c)]))
	var kes := deg_to_rad((a0 + a1) / 2.0)
	m.avoin(g, pelti, Vector3(0, sin(kes), cos(kes)), 12.0)  # särmätty: taitteet näkyvät
	for k in n + 1:
		var p := _pinta(KAMMIO_R + 0.012, deg_to_rad(lerpf(a0, a1, float(k) / n)), 0.0, c)
		var t := deg_to_rad(lerpf(a0, a1, float(k) / n))
		if k in [0, 2, 4, 7]:
			_palkki(m, p - Vector3(0.70, 0, 0), p + Vector3(0.70, 0, 0), Vector3(0, sin(t), cos(t)) * 0.014, Vector3(0, cos(t), -sin(t)) * 0.030, mat2)
	var tela := _teras(0.35)
	for a: float in telat:
		var p := _pinta(0.695, deg_to_rad(a), 0.0, c)
		m.tanko(p - Vector3(0.685, 0, 0), p + Vector3(0.685, 0, 0), 0.078, tela, -1.0, 16)
		for k in 8:  # telan harjat
			var d := Vector3(0, sin(k * TAU / 8.0), cos(k * TAU / 8.0))
			_palkki(m, p + d * 0.078 - Vector3(0.675, 0, 0), p + d * 0.078 + Vector3(0.675, 0, 0), d * 0.010, d.cross(Vector3.RIGHT) * 0.008, tela)
		for s: float in [-1.0, 1.0]:
			m.sorvi(p + Vector3(s * 0.755, 0, 0), Vector3(s, 0, 0), [Vector2(0, 0), Vector2(0.048, 0), Vector2(0.046, 0.010), Vector2(0.022, 0.012), Vector2(0.020, 0.020), Vector2(0, 0.020)], mat, 14)


static func _paalain_runko(m: Muoto) -> void:
	var pun := Pikku._maali(PAALAIN_PUNA, 0.40)
	var pun2 := Pikku._maali(PAALAIN_PUNA.darkened(0.18), 0.5)
	var valko := Pikku._maali(Color(0.78, 0.77, 0.73), 0.4)
	var musta := _mustaa()
	var teras := _teras()
	var kelt := Pikku._maali(Color(0.80, 0.58, 0.05), 0.5)
	# Aisa: silmä vetokoukun korkeudella, kaksi palkkia haarautuu runkoon.
	m.sorvi(Vector3(0, 0.395, 0.0), Vector3.UP, [Vector2(0.030, 0), Vector2(0.062, 0), Vector2(0.062, 0.05), Vector2(0.030, 0.05), Vector2(0.030, 0)], teras, 20)
	_pala(m, Vector3(0, 0.42, 0.13), Vector3(0.10, 0.045, 0.16), pun2)
	for s: float in [-1.0, 1.0]:
		_palkki(m, Vector3(s * 0.045, 0.43, 0.16), Vector3(s * 0.46, 0.58, 1.72), Vector3(0.045, 0, 0), Vector3(0, 0.060, 0), pun)
	_pala(m, Vector3(0, 0.525, 1.05), Vector3(0.50, 0.09, 0.09), pun2)
	_pala(m, Vector3(0, 0.60, 1.74), Vector3(1.50, 0.14, 0.12), pun)
	# Tukijalka nostettuna aisan oikealla puolella.
	m.tanko(Vector3(0.30, 0.36, 0.72), Vector3(0.30, 0.98, 0.72), 0.034, musta, -1.0, 14)
	m.sorvi(Vector3(0.30, 0.33, 0.72), Vector3.UP, [Vector2(0, 0), Vector2(0.09, 0), Vector2(0.09, 0.012), Vector2(0.03, 0.03), Vector2(0, 0.03)], musta, 16)
	m.putki([Vector3(0.30, 0.98, 0.72), Vector3(0.30, 1.03, 0.72), Vector3(0.38, 1.04, 0.72), Vector3(0.39, 1.10, 0.72)], 0.010, teras, 7, 3)
	# Nivelakseli keltaisessa suojaputkessa, suppilot päissä, ja kulmavaihde.
	var pa := Vector3(0, 0.60, -0.40)
	var pb := Vector3(0, 0.72, 1.30)
	var d := (pb - pa).normalized()
	var l := pa.distance_to(pb)
	m.sorvi(pa, d, [Vector2(0, 0), Vector2(0.030, 0), Vector2(0.030, 0.10), Vector2(0.075, 0.12), Vector2(0.052, 0.22), Vector2(0.044, 0.24), Vector2(0.044, l * 0.55), Vector2(0.038, l * 0.555), Vector2(0.038, l - 0.24), Vector2(0.052, l - 0.22), Vector2(0.075, l - 0.10), Vector2(0.030, l - 0.09), Vector2(0.030, l), Vector2(0, l)], kelt, 18, 35.0)
	for q: Array in [[pa, 1.0], [pb, -1.0]]:
		m.tanko(q[0], (q[0] as Vector3) + d * float(q[1]) * 0.11, 0.040, teras, -1.0, 8)
	_pelti(m, [Vector2(1.30, 0.62), Vector2(1.30, 0.88), Vector2(1.62, 0.90), Vector2(1.66, 0.62)], 0.0, 0.26, musta, 0.05)
	m.tanko(Vector3(0, 0.76, 1.48), Vector3(-0.80, 0.76, 1.48), 0.032, teras, -1.0, 12)
	# Hydrauliletkut ja valojohto aisan yllä.
	for k in 3:
		var x := -0.10 + k * 0.045
		m.putki([Vector3(x, 0.78, -0.10), Vector3(x + 0.02, 0.88, 0.25), Vector3(x - 0.03, 0.70 + 0.02 * k, 0.78), Vector3(x - 0.10, 0.92, 1.30), Vector3(x - 0.10, 1.14, 1.74)], 0.011 if k < 2 else 0.006, musta, 7, 5)
		if k < 2:
			m.tanko(Vector3(x, 0.775, -0.17), Vector3(x, 0.78, -0.09), 0.016, [Pikku._maali(Color(0.6, 0.05, 0.04), 0.4), Pikku._maali(Color(0.05, 0.15, 0.5), 0.4)][k], -1.0, 10)
	# Kammion kiinteä puolisko: sivulevyt, etupelti ja telat.
	for s: float in [-1.0, 1.0]:
		_pelti(m, [Vector2(2.56, 1.87), Vector2(2.18, 1.80), Vector2(1.86, 1.52), Vector2(1.73, 1.05), Vector2(1.80, 0.60), Vector2(2.05, 0.32), Vector2(2.56, 0.30)], s * 0.72, 0.036, pun2, 0.05)
	_kaaripelti(m, 92.0, 200.0, [104.0, 134.0, 164.0, 194.0], Vector2.ZERO, musta, pun2)
	for s: float in [-1.0, 1.0]:
		# Kyljen suojakotelo, valkoinen vinoraita ja teksti, saranat ja salpa.
		_pelti(m, [Vector2(2.44, 1.74), Vector2(2.08, 1.66), Vector2(1.76, 1.36), Vector2(1.66, 0.94), Vector2(1.72, 0.56), Vector2(2.44, 0.56)], s * 0.805, 0.10, pun, 0.07)
		_pelti(m, [Vector2(2.37, 1.66), Vector2(2.22, 1.63), Vector2(2.02, 0.62), Vector2(2.17, 0.62)], s * 0.856, 0.006, valko, 0.008)
		_kylkiteksti(m, "WELGER", 0.105, s, 0.8605, 2.195, 1.10, Pikku._maali(Color(0.03, 0.03, 0.035), 0.5), 1.763 if s > 0.0 else 1.379)
		_kylkiteksti(m, "RP 12", 0.062, s, 0.8565, 1.875, 0.66, valko)
		for y: float in [0.80, 1.50]:
			m.tanko(Vector3(s * 0.84, y - 0.05, 2.450), Vector3(s * 0.84, y + 0.05, 2.450), 0.015, musta, -1.0, 8)
		m.sorvi(Vector3(s * 0.855, 1.06, 1.80), Vector3(s, 0, 0), [Vector2(0, 0), Vector2(0.024, 0), Vector2(0.022, 0.010), Vector2(0, 0.012)], musta, 12)
		_sylinteri(m, Vector3(s * 0.775, 0.62, 2.535), Vector3(s * 0.775, 1.66, 2.535), 0.030, 0.66)  # luukun nosto
	_pelti(m, [Vector2(1.33, 0.70), Vector2(1.40, 0.92), Vector2(1.90, 1.12), Vector2(1.90, 0.60), Vector2(1.44, 0.60)], -0.800, 0.085, pun, 0.06)  # ketjukotelo akselin päässä
	# Sidontalaatikko edessä ylhäällä: kansi ja lankakerät ikkunan takana.
	_pelti(m, [Vector2(1.44, 1.24), Vector2(1.40, 1.60), Vector2(1.66, 1.78), Vector2(1.92, 1.72), Vector2(1.72, 1.24)], 0.0, 1.30, pun, 0.04)
	_pala(m, Vector3(0, 1.42, 1.405), Vector3(1.10, 0.18, 0.012), Pikku._maali(Color(0.05, 0.05, 0.052), 0.2))
	for k in 4:
		m.sorvi(Vector3(-0.42 + k * 0.28, 1.335, 1.40), Vector3.UP, [Vector2(0, 0), Vector2(0.095, 0.004), Vector2(0.105, 0.03), Vector2(0.105, 0.13), Vector2(0.095, 0.156), Vector2(0, 0.16)], Pikku._maali([Color(0.10, 0.28, 0.55), Color(0.62, 0.46, 0.20)][k % 2], 0.95), 18)
	# Noukin: kylkilevyt, suojanauhat piikkien välissä, tuulisuoja ja tukipyörät. Pyörivä osa on oma solmunsa (0 / 0,24 / 1,95).
	var n := Vector3(0, 0.24, 1.95)
	for s: float in [-1.0, 1.0]:
		_pelti(m, [Vector2(1.68, 0.20), Vector2(1.76, 0.44), Vector2(2.02, 0.52), Vector2(2.24, 0.44), Vector2(2.20, 0.12), Vector2(1.90, 0.03)], s * 0.955, 0.020, pun, 0.05)
		m.sorvi(Vector3(s * 1.035 - 0.035, 0.15, 1.62), Vector3.RIGHT, [Vector2(0, 0.010), Vector2(0.070, 0.010), Vector2(0.080, 0), Vector2(0.135, 0.004), Vector2(0.150, 0.020), Vector2(0.150, 0.050), Vector2(0.135, 0.066), Vector2(0.080, 0.070), Vector2(0.070, 0.060), Vector2(0, 0.060)], musta, 24, 35.0)
		_palkki(m, Vector3(s * 0.975, 0.16, 1.62), Vector3(s * 0.975, 0.34, 1.88), Vector3(0.008, 0, 0), Vector3(0, 0.020, -0.014), pun2)
	for k in 13:
		var x := -0.90 + k * 0.15
		var nauha := []
		for i in 9:
			var a := deg_to_rad(lerpf(60.0, 262.0, i / 8.0))
			nauha.append(PackedVector3Array([n + Vector3(x - 0.042, sin(a) * 0.185, cos(a) * 0.185), n + Vector3(x + 0.042, sin(a) * 0.185, cos(a) * 0.185)]))
		m.avoin(nauha, Pikku._kaksipuolinen(Color(0.50, 0.50, 0.50), 0.4), Vector3(0, 0.2, -1), 60.0)
	m.tanko(Vector3(-0.94, 0.62, 1.68), Vector3(0.94, 0.62, 1.68), 0.018, pun2, -1.0, 10)
	for k in 12:
		var x := -0.88 + k * 0.16
		m.putki([Vector3(x, 0.62, 1.68), Vector3(x, 0.55, 1.62), Vector3(x, 0.44, 1.80), Vector3(x, 0.46, 2.05)], 0.0055, teras, 5, 3)
	# Akseli, runkopalkit ja kiilat.
	_pala(m, Vector3(0, 0.36, 2.70), Vector3(1.80, 0.11, 0.11), pun2)
	for s: float in [-1.0, 1.0]:
		_palkki(m, Vector3(s * 0.62, 0.36, 2.62), Vector3(s * 0.62, 0.58, 1.78), Vector3(0.04, 0, 0), Vector3(0, 0.050, 0), pun2)


## Paalaimen noukkimen pyörivä osa: neljä piikkitankoa akselin ympärillä.
static func _noukin(m: Muoto) -> void:
	var pun := Pikku._maali(PAALAIN_PUNA.darkened(0.2), 0.5)
	var piikki := _teras(0.3)
	m.tanko(Vector3(-0.92, 0, 0), Vector3(0.92, 0, 0), 0.045, pun, -1.0, 14)
	for k in 4:
		var a := TAU * k / 4.0
		var d := Vector3(0, sin(a), cos(a))
		var t := Vector3(0, cos(a), -sin(a))
		m.tanko(d * 0.115 - Vector3(0.91, 0, 0), d * 0.115 + Vector3(0.91, 0, 0), 0.013, pun, -1.0, 8)
		for x: float in [-0.88, 0.0, 0.88]:
			_palkki(m, Vector3(x, 0, 0) + d * 0.03, Vector3(x, 0, 0) + d * 0.115, Vector3(0.006, 0, 0), t * 0.018, pun)
		for i in 12:
			var x := -0.825 + i * 0.15
			m.tanko(Vector3(x - 0.018, 0, 0) + d * 0.115, Vector3(x + 0.018, 0, 0) + d * 0.115, 0.020, piikki, -1.0, 8)
			m.tanko(Vector3(x, 0, 0) + d * 0.13, Vector3(x, 0, 0) + d * 0.255 - t * 0.02, 0.0042, piikki, 0.0032, 5)


## Takaluukku nivelen (0 / 1,78 / 2,55) kehyksessä: sivulevyt, särmätty kaaripelti, telat, valot ja teksti.
static func _takaluukku(m: Muoto) -> void:
	var o := Vector2(2.55, 1.78)
	var pun := Pikku._maali(PAALAIN_PUNA, 0.40)
	var pun2 := Pikku._maali(PAALAIN_PUNA.darkened(0.18), 0.5)
	var valko := Pikku._maali(Color(0.78, 0.77, 0.73), 0.4)
	var musta := _mustaa()
	var sivu := func(pts: Array) -> Array: return pts.map(func(v: Vector2) -> Vector2: return v - o)
	for s: float in [-1.0, 1.0]:
		_pelti(m, sivu.call([Vector2(2.59, 1.87), Vector2(2.93, 1.80), Vector2(3.24, 1.52), Vector2(3.38, 1.05), Vector2(3.27, 0.58), Vector2(3.02, 0.32), Vector2(2.72, 0.26), Vector2(2.59, 0.34)]), s * 0.72, 0.036, pun, 0.05)
		_pelti(m, sivu.call([Vector2(2.66, 1.74), Vector2(2.88, 1.69), Vector2(3.12, 1.46), Vector2(3.24, 1.05), Vector2(3.14, 0.64), Vector2(2.94, 0.45), Vector2(2.66, 0.45)]), s * 0.742, 0.024, pun2, 0.05)
		for q: Array in [[Vector2(2.66, 1.05), Vector2(3.22, 1.05)], [Vector2(2.66, 1.42), Vector2(3.12, 1.42)], [Vector2(2.66, 0.70), Vector2(3.14, 0.70)]]:
			var a: Vector2 = q[0] - o
			var b: Vector2 = q[1] - o
			_palkki(m, Vector3(s * 0.762, a.y, a.x), Vector3(s * 0.762, b.y, b.x), Vector3(0.012, 0, 0), Vector3(0, 0.020, 0), pun)
		m.tanko(Vector3(s * 0.70, 0.0, 0.0), Vector3(s * 0.80, 0.0, 0.0), 0.045, musta, -1.0, 14)  # saranatappi
	_kaaripelti(m, 88.0, -66.0, [76.0, 46.0, 16.0, -14.0, -44.0], o, musta, pun2)
	# Tekstikilpi, valot ja heijastimet takana.
	var c := KAMMIO - o
	m.tf = Transform3D(Basis(Vector3.RIGHT, 0.0), Vector3(0, c.y + 0.02, c.x + KAMMIO_R + 0.032))
	Pikku.laatta(m, 0, 0.0, Vector2(1.02, 0.20), 0.0, 0.05, valko, 0.02)
	Pikku.tasoteksti(m, "WELGER", 0.130, Vector3(0, 0.0, 0.001), Pikku._maali(Color(0.03, 0.03, 0.035), 0.5))
	m.tf = Transform3D.IDENTITY
	for s: float in [-1.0, 1.0]:
		var p := Vector3(s * 0.58, c.y - 0.50, c.x + 0.71)
		Pikku.laatta(m, p.x, p.y, Vector2(0.22, 0.10), p.z, 0.10, musta, 0.012)
		Pikku.laatta(m, p.x - s * 0.045, p.y, Vector2(0.10, 0.08), p.z + 0.008, 0.02, Pikku._maali(Color(0.62, 0.02, 0.015), 0.12), 0.01)
		Pikku.laatta(m, p.x + s * 0.055, p.y, Vector2(0.08, 0.08), p.z + 0.008, 0.02, Pikku._maali(Color(0.85, 0.32, 0.03), 0.12), 0.01)


## Pyöröpaalain. Palauttaa {"spin": [noukin], "gate": takaluukku, "wheels": [pyörät]}.
static func paalain(root: Node3D) -> Dictionary:
	var frame := Node3D.new()
	root.add_child(frame)
	Pikku._osa(frame, "paalain_runko", _paalain_runko)
	var pickup := Node3D.new()
	pickup.position = Vector3(0, 0.24, 1.95)
	root.add_child(pickup)
	Pikku._osa(pickup, "paalain_noukin", _noukin)
	var gate := Node3D.new()
	gate.name = "Takaluukku"
	gate.position = Vector3(0, 1.78, 2.55)
	root.add_child(gate)
	Pikku._osa(gate, "paalain_luukku", _takaluukku)
	var wheels: Array[Node3D] = []
	for sx in [-1.0, 1.0]:
		wheels.append(V.wheel(root, Vector3(sx * 0.98, 0.36, 2.7), 0.36, 0.22, 14, V.paint(Color(0.78, 0.77, 0.72)), 0.6))
	return {"spin": [pickup], "gate": gate, "wheels": wheels}
