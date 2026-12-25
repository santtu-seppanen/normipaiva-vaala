extends RefCounted
## Kajaanin baarien kalusteet: jukeboksi (singlelevyautomaatti 80-luvulta: valokehys, nimilaput,
## levypino lasin takana ja kaiuttimet) ja pajatso (RAY:n tiikkikehyksinen seinäkone, sama lauta kuin pajatso_game.gd:ssä).
## Esikuvat Wikimedia Commons (docs/tekijanoikeudet.md); valmistajien merkkejä ei ole. Paikallinen origo on lattiassa
## seinän vieressä: selkä z = 0, etupuoli +Z. Verkot lasketaan kerran ja jaetaan.
## Käyttö: Baaripelit.jukeboksi(parent, "JUKEBOKSI"), Baaripelit.pajatso(parent, "PAJATSO"); palauttaa solmun.

const B := preload("res://scripts/build.gd")
const Ketjumerkit := preload("res://scripts/ketjumerkit.gd")
const Lukko := preload("res://scripts/lukko.gd")
const Malli := preload("res://scripts/mopo_malli.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Pajatso := preload("res://scripts/pajatso_game.gd")
const Vehicles := preload("res://scripts/vehicles.gd")

## Jukeboksin valokehyksen oikea puoli alhaalta keskeltä ylös keskelle (x, y); vasen on peilikuva.
const KEHYS := [Vector2(0, 0.43), Vector2(0.2, 0.43), Vector2(0.38, 0.43), Vector2(0.475, 0.437), Vector2(0.517, 0.48), Vector2(0.497, 0.57),
	Vector2(0.462, 0.7), Vector2(0.443, 0.84), Vector2(0.445, 0.98), Vector2(0.466, 1.1), Vector2(0.474, 1.185), Vector2(0.43, 1.225),
	Vector2(0.34, 1.232), Vector2(0.18, 1.232), Vector2(0, 1.232)]
## Kehyksen etureunan syvyys korkeuden mukaan [y, z]: lasi viistoon, nimilaput pystyssä, otsa hieman eteen.
const SYVYYS := [[0.43, 0.6], [0.58, 0.545], [0.74, 0.482], [0.86, 0.455], [1.0, 0.447], [1.12, 0.455], [1.24, 0.475]]
const VALOT := [Color(0.9, 0.13, 0.05), Color(0.16, 0.55, 0.16), Color(0.95, 0.34, 0.05), Color(0.16, 0.55, 0.16), Color(0.9, 0.13, 0.05),
	Color(0.95, 0.34, 0.05), Color(0.16, 0.55, 0.16)]
const JUKE_KOKO := Vector3(1.06, 1.26, 0.6)

## Pajatson laudan mittakaava (m / pajatso_game.gd:n pikseli) ja kaapin paikka seinällä.
const PX := 0.00108
const PAJATSO_ALA := 0.98
const PAJATSO_SYV := 0.2
const REUNA_Y := 74.0  # px, ylä- ja alakehys

static var _verkot := {}


static func jukeboksi(parent: Node3D, nimi := "JUKEBOKSI") -> Node3D:
	var n := _pohja(parent, "Jukeboksi", "juke", _laske_juke)
	_tekstit(n, nimi, Vector3(-0.2, 1.165, _syvyys(1.165) - 0.006), 0.00125, 36, Color(1.0, 0.82, 0.4))
	_tekstit(n, "23", Vector3(0.12, 1.165, _syvyys(1.165) - 0.004), 0.00125, 34, Color(1.0, 0.12, 0.08))
	_tormays(n, JUKE_KOKO)
	return n


static func pajatso(parent: Node3D, nimi := "PAJATSO") -> Node3D:
	var n := _pohja(parent, "Pajatso", "pajatso", _laske_pajatso)
	# RAY:n apila (vuosikertomus 1996) tekstin vasemmalla puolella
	var kyltti := B.sign_plate(n, "\u2003\u2002" + nimi, Color(0.96, 0.94, 0.88), Color(0.10, 0.10, 0.12), 0.24, 36, Color(0.80, 0.06, 0.16), "lihava")
	var apila: Node3D = Ketjumerkit.merkki(kyltti, "apila", 0.17, {"osa": true})
	apila.position = Vector3(-float(kyltti.get_meta("width")) / 2.0 + 0.19, 0.0, float(kyltti.get_meta("paksuus")) / 2.0 + 0.001)
	kyltti.position = Vector3(0, PAJATSO_ALA + _pajatson_korkeus() + 0.2, 0.03)
	_tormays(n, Vector3(0.82, 1.9, PAJATSO_SYV + 0.04))
	return n


static func _pohja(parent: Node3D, nimi: String, avain: String, laske: Callable) -> Node3D:
	if not Lukko.on(_verkot, avain):
		Lukko.aseta(_verkot, avain, laske.call())
	var n := Node3D.new()
	n.name = nimi
	parent.add_child(n)
	for osa: String in (Lukko.hae(_verkot, avain) as Dictionary):
		var mi := MeshInstance3D.new()
		mi.name = osa
		mi.mesh = Lukko.hae(_verkot, avain)[osa]
		if osa == "Lasi":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
	return n


static func _tormays(n: Node3D, koko: Vector3) -> void:
	var sb := StaticBody3D.new()
	sb.add_child(B.box_shape(koko, Vector3(0, koko.y / 2.0, koko.z / 2.0)))
	n.add_child(sb)


static func _tekstit(n: Node3D, teksti: String, at: Vector3, px: float, koko: int, vari: Color) -> void:
	var l := B.label(n, teksti, at, koko, vari)
	l.pixel_size = px
	l.outline_size = 0


## Taustavalaistu pinta: himmeä omassa valossaan, ei puhki pimeässäkään.
static func _valo(vari: Color, teho := 0.7) -> StandardMaterial3D:
	var avain := "valo" + vari.to_html() + str(teho)
	if not Lukko.on(_verkot, avain):
		var m := StandardMaterial3D.new()
		m.albedo_color = vari * 0.6
		m.emission_enabled = true
		m.emission = vari
		m.emission_energy_multiplier = teho
		m.roughness = 0.35
		Lukko.aseta(_verkot, avain, m)
	return Lukko.hae(_verkot, avain)


static func _syvyys(y: float) -> float:
	for i in range(1, SYVYYS.size()):
		if y <= SYVYYS[i][0]:
			return lerpf(SYVYYS[i - 1][1], SYVYYS[i][1], clampf((y - SYVYYS[i - 1][0]) / (SYVYYS[i][0] - SYVYYS[i - 1][0]), 0.0, 1.0))
	return SYVYYS[-1][1]


## Kehyksen sisäpuolen puolileveys korkeudella y (kotelo jää kehyksen taakse).
static func _leveys(y: float) -> float:
	for i in range(4, 11):
		if y <= KEHYS[i + 1].y:
			return lerpf(KEHYS[i].x, KEHYS[i + 1].x, clampf((y - KEHYS[i].y) / (KEHYS[i + 1].y - KEHYS[i].y), 0.0, 1.0))
	return KEHYS[11].x


## Suorakulmainen kappale pyöristetyin reunoin: a ja b = vastakkaiset nurkat.
static func _laatikko(u: Muoto, a: Vector3, b: Vector3, mat: Material, r := 0.004) -> void:
	var piiri := PackedVector2Array([Vector2(a.z, a.y), Vector2(b.z, a.y), Vector2(b.z, b.y), Vector2(a.z, b.y)])
	u.levy(piiri, absf(b.x - a.x) / 2.0, r, mat, (a.x + b.x) / 2.0, 2)


## Litteä suorakulmio kohti +Z:aa; z voi olla luku tai Callable(y) (viisto pinta).
static func _lappu(u: Muoto, x0: float, y0: float, x1: float, y1: float, z: Variant, mat: Material) -> void:
	var za: float = (z as Callable).call(y0) if z is Callable else float(z)
	var zb: float = (z as Callable).call(y1) if z is Callable else float(z)
	var o := u._pinta(mat)
	var nn := Vector3(0, za - zb, y1 - y0).normalized()
	var p := [Vector3(x0, y0, za), Vector3(x1, y0, za), Vector3(x1, y1, zb), Vector3(x0, y1, zb)]
	Muoto._kolmio(o, p[0], p[1], p[2], nn, nn, nn)
	Muoto._kolmio(o, p[0], p[2], p[3], nn, nn, nn)


# --- Jukeboksi ------------------------------------------------------------------------------------------------------------

static func _laske_juke() -> Dictionary:
	var u := Muoto.new()
	var musta := Malli._m("musta")
	var kromi := Malli._m("kromi")
	var alu := Malli._m("alu")
	var messinki := Vehicles._mat("baari_messinki", Color(0.78, 0.6, 0.28), 0.6, 0.3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var kotelo_m := Vehicles._mat("baari_kotelo", Color(0.085, 0.07, 0.065), 0.0, 0.45)
	# Kotelo: jalusta kehystä kapeampi, lasin takana syvennys levypinolle, nimilaput ja otsa.
	u.levy(PackedVector2Array([Vector2(0.03, 0.02), Vector2(0.5, 0.02), Vector2(0.535, 0.1), Vector2(0.545, 0.4), Vector2(0.03, 0.4)]), 0.43, 0.012, kotelo_m)
	var kotelo := PackedVector2Array([Vector2(0.02, 0.4), Vector2(0.585, 0.4), Vector2(0.585, 0.445), Vector2(0.2, 0.445), Vector2(0.2, 0.765)])
	for y: float in [0.765, 0.86, 1.0, 1.12, 1.24]:
		kotelo.append(Vector2(_syvyys(y) - 0.022, y))
	kotelo.append(Vector2(0.02, 1.24))
	u.levy(kotelo, func(p: Vector2) -> float: return _leveys(p.y) - 0.012, 0.008, kotelo_m)
	for s: float in [-1.0, 1.0]:  # syvennyksen kyljet kotelon linjassa
		var kylki := []
		for y: float in [0.43, 0.5, 0.58, 0.66, 0.74, 0.8]:
			var ul := (_leveys(y) - 0.012) * s
			kylki.append(PackedVector3Array([Vector3(ul, y, 0.15), Vector3(ul, y, _syvyys(y) - 0.022), Vector3(ul - 0.018 * s, y, _syvyys(y) - 0.022), Vector3(ul - 0.018 * s, y, 0.15)]))
		u.loft(kylki, kotelo_m)
	_kehys(u, messinki)
	# Syvennyksen taustakuva (rumpusetti) ja levypino kiskoilla.
	_lappu(u, -0.435, 0.447, 0.435, 0.765, 0.202, _valo(Color(0.3, 0.13, 0.36), 0.5))
	for r: Array in [[-0.33, 0.57, 0.1], [-0.12, 0.67, 0.07], [0.08, 0.68, 0.065], [0.3, 0.6, 0.1]]:
		u.sorvi(Vector3(r[0], r[1], 0.2), Vector3.BACK, [Vector2(float(r[2]) + 0.008, 0.0), Vector2(float(r[2]) + 0.008, 0.012), Vector2(r[2], 0.012)], kromi, 24)
		u.sorvi(Vector3(r[0], r[1], 0.206), Vector3.BACK, [Vector2(r[2], 0.0), Vector2(0, 0.0005)], _valo(Color(0.85, 0.42, 0.12), 0.45), 24)
	var vinyyli := Vehicles._mat("baari_vinyyli", Color(0.13, 0.13, 0.14), 0.35, 0.25)
	var reuna := Vehicles._mat("baari_levyreuna", Color(0.42, 0.42, 0.45), 0.4, 0.3)
	for k in 46:
		var x := -0.33 + k * 0.0102
		u.sorvi(Vector3(x, 0.575, 0.37), Vector3.RIGHT, [Vector2(0, 0), Vector2(0.0855, 0.0), Vector2(0.0855, 0.0028), Vector2(0, 0.0028)], vinyyli, 20)
		u.sorvi(Vector3(x, 0.575, 0.37), Vector3.RIGHT, [Vector2(0.0855, 0.0), Vector2(0.088, 0.0014), Vector2(0.0855, 0.0028)], reuna, 20)
	for z: float in [0.31, 0.43]:
		u.tanko(Vector3(-0.39, 0.497, z), Vector3(0.36, 0.497, z), 0.008, kromi)
	u.tanko(Vector3(-0.36, 0.575, 0.37), Vector3(0.3, 0.575, 0.37), 0.012, alu)
	for x: float in [-0.365, 0.17]:
		_laatikko(u, Vector3(x - 0.008, 0.447, 0.29), Vector3(x + 0.008, 0.6, 0.45), alu)
	# Soittokoneisto: levynvaihtaja, moottori ja äänivarsi.
	_laatikko(u, Vector3(0.2, 0.447, 0.3), Vector3(0.36, 0.53, 0.46), alu, 0.008)
	u.tanko(Vector3(0.225, 0.6, 0.38), Vector3(0.265, 0.6, 0.38), 0.05, musta, -1.0, 20)
	u.tanko(Vector3(0.265, 0.6, 0.38), Vector3(0.275, 0.6, 0.38), 0.03, _valo(Color(0.9, 0.1, 0.08), 0.5), -1.0, 16)
	u.putki([Vector3(0.33, 0.53, 0.34), Vector3(0.33, 0.62, 0.34), Vector3(0.28, 0.655, 0.37)], 0.006, kromi)
	u.tanko(Vector3(-0.42, 0.752, 0.43), Vector3(0.42, 0.752, 0.43), 0.007, _valo(Color(0.85, 0.9, 1.0), 1.2))  # valoputki
	# Nimilaput: kahdeksan telinettä, kymmenen lappua, joissa artisti ja kappale.
	var lappuja := [_valo(Color(0.95, 0.86, 0.66), 0.55), _valo(Color(0.96, 0.93, 0.84), 0.6), _valo(Color(0.93, 0.7, 0.55), 0.5)]
	var muste := Vehicles._mat("baari_muste", Color(0.12, 0.05, 0.05), 0.0, 0.8)
	var pinta := func(y: float) -> float: return _syvyys(y) - 0.0205
	for c in 8:
		var x := (c - 3.5) * 0.1035
		_laatikko(u, Vector3(x - 0.0495, 0.782, 0.42), Vector3(x - 0.0445, 0.998, pinta.call(0.8) + 0.008), kromi, 0.0015)
		for r in 10:
			var y := 0.789 + r * 0.0205
			var m: Material = lappuja[0 if rng.randf() < 0.5 else (1 if rng.randf() < 0.75 else 2)]
			_lappu(u, x - 0.041, y, x + 0.045, y + 0.0185, func(h: float) -> float: return pinta.call(h) + 0.002, m)
			for t in 2:
				var w := rng.randf_range(0.012, 0.034)
				_lappu(u, x + 0.002 - w, y + 0.0035 + t * 0.0075, x + 0.002 + w, y + 0.007 + t * 0.0075, func(h: float) -> float: return pinta.call(h) + 0.0027, muste)
	# Otsa: valintanäppäimet, näyttö, kolikkoaukko ja kaiutinverho.
	for k in 20:
		var x := -0.3 + k * 0.0205
		_laatikko(u, Vector3(x, 1.035, 0.42), Vector3(x + 0.016, 1.06, _syvyys(1.05) - 0.012), Malli._m("harmaa"), 0.002)
	_lappu(u, -0.375, 1.09, 0.2, 1.21, func(h: float) -> float: return _syvyys(h) - 0.0195, messinki)
	_lappu(u, -0.371, 1.094, 0.196, 1.206, func(h: float) -> float: return _syvyys(h) - 0.019, Vehicles._mat("baari_naytto", Color(0.03, 0.012, 0.02), 0.0, 0.15))
	_laatikko(u, Vector3(0.24, 1.04, 0.42), Vector3(0.37, 1.2, _syvyys(1.12) - 0.012), kromi, 0.005)
	_lappu(u, 0.262, 1.09, 0.268, 1.15, _syvyys(1.12) - 0.0112, muste)
	_lappu(u, 0.29, 1.1, 0.352, 1.14, _syvyys(1.12) - 0.0112, _valo(Color(1.0, 0.75, 0.3), 0.6))
	# Kaiuttimet jalustassa ja potkulevy.
	for q: Array in [[-0.125, 0.23, 0.1], [0.125, 0.23, 0.1], [-0.325, 0.25, 0.062], [0.325, 0.25, 0.062]]:
		var ul := Vector3(0, -0.033, 1.0).normalized()
		_kaiutin(u, Vector3(q[0], q[1], lerpf(0.535, 0.545, (float(q[1]) - 0.1) / 0.3) + 0.002), ul, q[2], kromi, Vehicles._mat("baari_kartio", Color(0.34, 0.32, 0.31), 0.0, 0.7))
	_lappu(u, -0.41, 0.03, 0.41, 0.09, func(h: float) -> float: return lerpf(0.5005, 0.536, (h - 0.02) / 0.08) , alu)
	var lasi := Muoto.new()
	_lappu(lasi, -0.45, 0.46, 0.45, 0.768, func(h: float) -> float: return _syvyys(h) - 0.012, Vehicles._mat("baari_lasi", Color(0.8, 0.88, 1.0), 0.2, 0.05, 0.055))
	return {"Kaappi": u.verkko(), "Lasi": lasi.verkko()}


static func _kaiutin(u: Muoto, at: Vector3, ul: Vector3, r: float, rengas: Material, kartio: Material) -> void:
	u.sorvi(at, ul, [Vector2(r, 0.0), Vector2(r, 0.006), Vector2(r * 0.93, 0.01), Vector2(r * 0.86, 0.006)], rengas, 28)
	u.sorvi(at, ul, [Vector2(r * 0.86, 0.006), Vector2(r * 0.78, 0.009), Vector2(r * 0.7, 0.005), Vector2(r * 0.3, 0.001), Vector2(r * 0.28, 0.003),
		Vector2(r * 0.15, 0.007), Vector2(0, 0.009)], kartio, 28)


## Valokehys: värilliset muovilohkot messinkilistojen välissä ja lamput kuplina.
static func _kehys(u: Muoto, messinki: Material) -> void:
	var ohje := []
	for p: Vector2 in KEHYS:
		ohje.append(Vector3(p.x, p.y, _syvyys(p.y)))
	var polku := Muoto.kaari(ohje, 6)
	var n := polku.size()
	var lohko := (n - 1) / float(VALOT.size())
	for s: float in [-1.0, 1.0]:
		var renkaat := []
		var sisa := []
		var ulko := []
		for i in n:
			var t := (polku[mini(i + 1, n - 1)] - polku[maxi(i - 1, 0)]).normalized()
			if i == 0 or i == n - 1:
				t = Vector3(1.0 if i == 0 else -1.0, 0, 0)  # puolikkaat kohtaavat keskellä kohtisuorassa
			var e := Vector3(0, SYVYYS[0][1] - SYVYYS[3][1], 0.43) if polku[i].y < 0.8 else Vector3(0, -0.02, 0.4)
			e = (e - t * e.dot(t)).normalized()
			var o := t.cross(e).normalized()  # kehyksestä ulospäin
			var pt := func(v: Vector3) -> Vector3: return Vector3(v.x * s, v.y, v.z)
			var r := Muoto.soikio(polku[i], o * 0.034, e * 0.024, 12, 3.5)
			for k in r.size():
				r[k] = pt.call(r[k])
			renkaat.append(r)
			sisa.append(pt.call(polku[i] - o * 0.036 + e * 0.012))
			ulko.append(pt.call(polku[i] + o * 0.036 + e * 0.012))
		for k in VALOT.size():
			var a := roundi(k * lohko)
			var b := roundi((k + 1) * lohko)
			var c: Color = VALOT[k]
			u.loft(renkaat.slice(a, b + 1), _valo(c, 0.32))
			for j in 3:  # lamput hehkuvat muovin läpi
				var i := clampi(roundi(lerpf(a, b, (j + 0.5) / 3.0)), 1, n - 2)
				var kesk := Muoto._keski(renkaat[i])
				var et := Vector3(0, 0.33, 0.94) if polku[i].y < 0.8 else Vector3.BACK
				u.sorvi(kesk + et * 0.022, et, [Vector2(0.014, 0.0), Vector2(0.012, 0.004), Vector2(0.007, 0.006), Vector2(0, 0.007)], _valo(c.lerp(Color.WHITE, 0.45), 1.3), 12)
			if k > 0:
				var q: PackedVector3Array = renkaat[a]
				var kk := Muoto._keski(q)
				var iso := []
				for d: int in [a - 1, a]:
					var w: PackedVector3Array = (renkaat[a] as PackedVector3Array).duplicate()
					var siirto := (Muoto._keski(renkaat[a]) - Muoto._keski(renkaat[a - 1])).normalized() * (0.004 if d == a else -0.004)
					for m in w.size():
						w[m] = kk + (w[m] - kk) * 1.06 + siirto
					iso.append(w)
				u.loft(iso, messinki)
		u.putki(sisa, 0.0045, messinki, 6, 1)
		u.putki(ulko, 0.0045, messinki, 6, 1)


# --- Pajatso --------------------------------------------------------------------------------------------------------------

static func _pajatson_korkeus() -> float:
	return (Pajatso.BH + REUNA_Y * 2.0) * PX


## Laudan piste (pajatso_game.gd:n pikselit) kaapin etupintaan.
static func _lp(px: float, py: float) -> Vector2:
	return Vector2((px - Pajatso.BW / 2.0 - (Pajatso.FRAME_RIGHT - Pajatso.FRAME) / 2.0) * PX, PAJATSO_ALA + (Pajatso.BH + REUNA_Y - py) * PX)


static func _alue(u: Muoto, r: Rect2, z: float, mat: Material) -> void:
	var a := _lp(r.position.x, r.end.y)
	var b := _lp(r.end.x, r.position.y)
	_lappu(u, a.x, a.y, b.x, b.y, z, mat)


## Viiva laudalla a -> b (px), leveys px.
static func _viiva(u: Muoto, a: Vector2, b: Vector2, w: float, z: float, mat: Material) -> void:
	var p := _lp(a.x, a.y)
	var q := _lp(b.x, b.y)
	var s := (q - p).normalized().orthogonal() * w * PX / 2.0
	var k := [p + s, q + s, q - s, p - s]
	var o := u._pinta(mat)
	var v := k.map(func(c: Vector2) -> Vector3: return Vector3(c.x, c.y, z))
	Muoto._kolmio(o, v[0], v[1], v[2], Vector3.BACK, Vector3.BACK, Vector3.BACK)
	Muoto._kolmio(o, v[0], v[2], v[3], Vector3.BACK, Vector3.BACK, Vector3.BACK)


static func _laske_pajatso() -> Dictionary:
	var u := Muoto.new()
	var tiikki := Vehicles._mat("baari_tiikki", Color(0.42, 0.23, 0.1), 0.0, 0.45)
	var tiikki2 := Vehicles._mat("baari_tiikki2", Color(0.36, 0.19, 0.08), 0.0, 0.45)
	var puna := Vehicles._mat("baari_puna", Color(0.5, 0.05, 0.045), 0.0, 0.4)
	var harmaa := Vehicles._mat("baari_harmaa", Color(0.66, 0.67, 0.7), 0.2, 0.4)
	var valko := Vehicles._mat("baari_valko", Color(0.9, 0.9, 0.87), 0.0, 0.5)
	var musta := Malli._m("musta")
	var kromi := Malli._m("kromi")
	var alu := Malli._m("alu")
	var kolikko := Vehicles._mat("baari_kolikko", Color(0.8, 0.66, 0.36), 0.55, 0.35)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var BW: float = Pajatso.BW
	var BH: float = Pajatso.BH
	var va := _lp(-Pajatso.FRAME, BH + REUNA_Y)
	var oy := _lp(BW + Pajatso.FRAME_RIGHT, -REUNA_Y)
	var la := _lp(0, BH)
	var lb := _lp(BW, 0)
	var z := PAJATSO_SYV - 0.035  # laudan pinta, kehys 35 mm edempänä
	# Kaappi ja kehys: pystypuut ylhäältä alas, vaakapuut väliin.
	_laatikko(u, Vector3(va.x + 0.004, va.y + 0.004, 0.0), Vector3(oy.x - 0.004, oy.y - 0.004, z - 0.002), tiikki2, 0.003)
	_laatikko(u, Vector3(va.x, va.y, z - 0.03), Vector3(la.x, oy.y, PAJATSO_SYV), tiikki, 0.004)
	_laatikko(u, Vector3(lb.x, va.y, z - 0.03), Vector3(oy.x, oy.y, PAJATSO_SYV), tiikki, 0.004)
	_laatikko(u, Vector3(la.x, lb.y, z - 0.03), Vector3(lb.x, oy.y, PAJATSO_SYV - 0.002), tiikki2, 0.004)
	_laatikko(u, Vector3(la.x, va.y, z - 0.03), Vector3(lb.x, la.y, PAJATSO_SYV - 0.002), tiikki2, 0.004)
	# Lauta: punainen, rakonauha, suppilo ja kolikkoputket.
	_alue(u, Rect2(0, 0, BW, BH), z, puna)
	_alue(u, Rect2(0, Pajatso.BAND_Y - 26.0, BW, 96), z + 0.001, valko)
	for i in Pajatso.SLOTS.size():
		var sx: float = Pajatso.SLOTS[i]
		_alue(u, Rect2(sx - 15, Pajatso.BAND_Y, 30, 26), z + 0.002, musta)
		_alue(u, Rect2(sx - 20, Pajatso.BAND_Y + 34, 40, 22), z + 0.002, puna if Pajatso.PRIZES[i] >= 14 else musta)
		_alue(u, Rect2(sx - 7, Pajatso.BAND_Y + 40, 14, 10), z + 0.0025, valko)
		for s: float in [-1.0, 1.0]:
			var t := _lp(sx + s * Pajatso.PIN_DX, Pajatso.BAND_Y - 8.0)
			u.tanko(Vector3(t.x, t.y, z), Vector3(t.x, t.y, z + 0.014), 0.0032, kromi, -1.0, 8)
	var putken_yla := func(x: float) -> float: return Pajatso.BAND_Y + 84.0 + 62.0 * (absf(x - BW / 2.0) / (BW / 2.0))
	_viiva(u, Vector2(4, putken_yla.call(0.0)), Vector2(BW / 2.0, putken_yla.call(BW / 2.0)), 7.0, z + 0.004, musta)
	_viiva(u, Vector2(BW / 2.0, putken_yla.call(BW / 2.0)), Vector2(BW - 4, putken_yla.call(BW)), 7.0, z + 0.004, musta)
	for i in Pajatso.TUBE_X.size():
		var x: float = Pajatso.TUBE_X[i]
		var yla: float = putken_yla.call(x) + 8.0
		_alue(u, Rect2(x - 21, yla, 42, BH - 62.0 - yla), z + 0.0015, harmaa)
		for s: float in [-1.0, 1.0]:
			_alue(u, Rect2(x + s * 21.0 - 1.5, yla, 3, BH - 62.0 - yla), z + 0.002, musta)
		var tilaa := int((BH - 80.0 - yla) / 15.0)
		var kpl := clampi(rng.randi_range(4, 9) + int(9.0 * (1.0 - absf(x - BW / 2.0) / 220.0)), 3, tilaa)
		for k in kpl:
			var c := _lp(x + rng.randf_range(-1.5, 1.5), BH - 74.0 - k * 15.0)
			u.tanko(Vector3(c.x, c.y, z + 0.0025), Vector3(c.x, c.y, z + 0.0045 + 0.001 * (k % 2)), Pajatso.COIN_R * PX, kolikko, -1.0, 12)
	_alue(u, Rect2(0, BH - 62, BW, 62), z + 0.003, musta)
	for s: float in [-1.0, 1.0]:  # laidan kuviot ja kolikkokanavan ohjurit
		var c := BW / 2.0
		_viiva(u, Vector2(c + s * 30, 34), Vector2(c + s * 285, 84), 26.0, z + 0.001, valko)
		_viiva(u, Vector2(c + s * 262, Pajatso.BAND_Y + 150), Vector2(c + s * 262, BH - 70), 5.0, z + 0.003, kromi)
	for g: Vector2 in Pajatso.GUIDES:
		var t := _lp(g.x, g.y)
		u.tanko(Vector3(t.x, t.y, z), Vector3(t.x, t.y, z + 0.016), 0.004, kromi, -1.0, 8)
	# Lasin lista, ikärajakyltti, vaihtokone, laukaisin ja syöttöaukko.
	for r: Rect2 in [Rect2(-5, -5, BW + 10, 6), Rect2(-5, BH - 1, BW + 10, 6), Rect2(-5, 0, 6, BH), Rect2(BW - 1, 0, 6, BH)]:
		var a := _lp(r.position.x, r.end.y)
		var b := _lp(r.end.x, r.position.y)
		_laatikko(u, Vector3(a.x, a.y, z), Vector3(b.x, b.y, PAJATSO_SYV + 0.002), alu, 0.001)
	var kx := BW + Pajatso.FRAME_RIGHT / 2.0
	_alue(u, Rect2(kx - 27, 120, 54, 170), PAJATSO_SYV + 0.001, musta)
	for k in 5:
		_alue(u, Rect2(kx - 19, 140 + k * 28, 38 - (k % 2) * 10, 8 if k != 2 else 16), PAJATSO_SYV + 0.0015, valko)
	var vk := _lp(kx, 400)
	u.sorvi(Vector3(vk.x, vk.y, PAJATSO_SYV - 0.002), Vector3.BACK, [Vector2(0.026, 0), Vector2(0.026, 0.006), Vector2(0.021, 0.009), Vector2(0, 0.009)], kromi, 24)
	_laatikko(u, Vector3(vk.x - 0.005, vk.y - 0.022, PAJATSO_SYV), Vector3(vk.x + 0.005, vk.y + 0.022, PAJATSO_SYV + 0.024), kromi, 0.003)
	var lp := _lp(BW + Pajatso.FRAME_RIGHT, Pajatso.LAUNCH.y)
	_laatikko(u, Vector3(lp.x - 0.002, lp.y - 0.05, 0.09), Vector3(lp.x + 0.004, lp.y + 0.05, 0.15), kromi, 0.002)
	u.tanko(Vector3(lp.x + 0.004, lp.y, 0.115), Vector3(lp.x + 0.004, lp.y, 0.125), 0.024, alu, -1.0, 24)
	var sa := _lp(Pajatso.SLOT_IN.x, -REUNA_Y)
	_laatikko(u, Vector3(sa.x - 0.02, sa.y - 0.004, 0.13), Vector3(sa.x + 0.02, sa.y + 0.03, 0.19), kromi, 0.003)
	for y: float in [90.0, BH - 90.0]:  # saranat vasemmassa kyljessä
		var h := _lp(-Pajatso.FRAME, y)
		u.tanko(Vector3(h.x - 0.004, h.y - 0.03, PAJATSO_SYV - 0.03), Vector3(h.x - 0.004, h.y + 0.03, PAJATSO_SYV - 0.03), 0.006, kromi)
	# Voittokouru: teräsaukko alakehyksessä ja huuli, josta kolikot poimitaan.
	var ka := _lp(BW * 0.24, BH + 58.0)
	var kb := _lp(BW * 0.76, BH + 16.0)
	_laatikko(u, Vector3(ka.x, ka.y, PAJATSO_SYV - 0.01), Vector3(kb.x, kb.y, PAJATSO_SYV + 0.004), kromi, 0.003)
	_lappu(u, ka.x + 0.012, ka.y + 0.01, kb.x - 0.012, kb.y - 0.008, PAJATSO_SYV + 0.0048, musta)
	u.putki([Vector3(ka.x + 0.01, ka.y + 0.006, PAJATSO_SYV + 0.004), Vector3(ka.x + 0.02, ka.y + 0.008, PAJATSO_SYV + 0.026), Vector3(kb.x - 0.02, ka.y + 0.008, PAJATSO_SYV + 0.026),
		Vector3(kb.x - 0.01, ka.y + 0.006, PAJATSO_SYV + 0.004)], 0.006, kromi, 8, 3)
	var lasi := Muoto.new()
	_lappu(lasi, la.x, la.y, lb.x, lb.y, PAJATSO_SYV - 0.006, Vehicles._mat("baari_lasi", Color(0.8, 0.88, 1.0), 0.2, 0.05, 0.055))
	return {"Kaappi": u.verkko(), "Lasi": lasi.verkko()}
