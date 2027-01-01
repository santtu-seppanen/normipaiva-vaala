extends Object
## 90-luvun autotalli (cutscene.gd _build_garage: karburaattorin kohtaus ja viinibileiden takaumat): betonilattia öljyläikkineen,
## maalatut harkkoseinät, lautakatto palkkeineen, työpöytä ruuvipenkkeineen, piirretyt työkalujen ääriviivat taulussa, hyllyt,
## renkaat ja loisteputki. Huone 7 × 8 m, etuseinä (+Z) auki pihalle, lattia y = 0. Työkalut ovat pelin omia malleja (tyokalut.gd,
## pihatyokalut.gd). Juomat, radion teksti ja ihmiset kuuluvat kohtaukseen.

const B := preload("res://scripts/build.gd")
const S := preload("res://scripts/sisustus.gd")
const K := preload("res://scripts/kalusteet.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Tyokalut := preload("res://scripts/tyokalut.gd")
const Pihatyokalut := preload("res://scripts/pihatyokalut.gd")
const AutoOsat := preload("res://scripts/auto_osat.gd")
const Kanto := preload("res://scripts/kanto.gd")
const Mokkikoti := preload("res://scripts/mokkikoti.gd")

const HUONE := Vector3(6.8, 3.0, 8.0)
const POYTA := Vector3(-2.1, 0.9, -3.5)  # työpöydän kannen yläpinta, keskellä
const TAULU_Z := -3.87  # työkalutaulun etupinta
const RADIO := Vector3(-1.98, 0.9, -3.62)
const PUU := Color(0.5, 0.35, 0.2)

static var _verkot := {}


static func _aine(c: Color, metalli: float, karheus: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metalli
	m.roughness = karheus
	return m


## Valmis verkko muistista: tee(m: Muoto) kerää osat ensimmäisellä kerralla.
static func _malli(p: Node3D, nimi: String, tee: Callable, tf := Transform3D.IDENTITY) -> MeshInstance3D:
	if not _verkot.has(nimi):
		var m := Muoto.new()
		tee.call(m)
		_verkot[nimi] = m.verkko()
	var mi := MeshInstance3D.new()
	mi.name = nimi.capitalize()
	mi.mesh = _verkot[nimi]
	mi.transform = tf
	p.add_child(mi)
	return mi


static func rakenna(g: Node3D) -> void:
	_kuori(g)
	_tyopoyta(g)
	_taulu(g)
	_hyllyt(g)
	_lattialla(g)


static func _kuori(g: Node3D) -> void:
	S.laatikko(g, Vector3(7.0, 0.1, 8.0), Vector3(0, -0.05, 0), B.shader_mat("res://shaders/tallipinta.gdshader", {"laji": 0}))
	var seina := B.shader_mat("res://shaders/tallipinta.gdshader", {"laji": 1, "savy": Color(0.66, 0.6, 0.46)})
	for x: float in [-3.5, 3.5]:
		S.laatikko(g, Vector3(0.2, 3, 8), Vector3(x, 1.5, 0), seina)
	S.laatikko(g, Vector3(7, 3, 0.2), Vector3(0, 1.5, -4), seina)
	S.laatikko(g, Vector3(7.2, 0.12, 8.2), Vector3(0, 3.09, 0), _aine(Color(0.2, 0.2, 0.2), 0.0, 0.9))
	# Katto: raakalaudat ja palkit.
	S.puu(g, Vector3(6.8, 0.02, 7.98), Vector3(0, 3.02, 0), Color(0.52, 0.4, 0.26))
	for i in 7:
		S.puu(g, Vector3(6.8, 0.16, 0.055), Vector3(0, 2.93, -3.3 + i * 1.1), Color(0.44, 0.32, 0.2))
	S.puu(g, Vector3(6.8, 0.09, 0.02), Vector3(0, 0.045, -3.89), Color(0.3, 0.24, 0.17))
	# Oviaukon karmit ja ylälaudoitus (ovi auki ylhäällä).
	for x: float in [-3.36, 3.36]:
		S.puu(g, Vector3(0.09, 2.85, 0.12), Vector3(x, 1.425, 3.92), Color(0.36, 0.25, 0.16), Vector3.ZERO, 0.8)
	S.puu(g, Vector3(6.8, 0.2, 0.12), Vector3(0, 2.75, 3.92), Color(0.36, 0.25, 0.16), Vector3.ZERO, 0.8)
	# Loisteputki kattopalkin alla ja lämmin työvalo.
	var lp := S.loisteputki(1.25)
	lp.position = Vector3(-0.2, 2.84, -1.1)
	g.add_child(lp)
	var valo := OmniLight3D.new()
	valo.position = Vector3(-0.2, 2.7, -0.6)
	valo.light_color = Color(1.0, 0.92, 0.78)
	valo.light_energy = 1.5
	valo.omni_range = 9.0
	valo.shadow_enabled = true
	g.add_child(valo)


static func _tyopoyta(g: Node3D) -> void:
	var p := POYTA
	# Kansi kolmesta leveästä lankusta, etureunassa kulunut lista; jalat 95 mm parrusta, alahylly.
	for i in 3:
		S.puu(g, Vector3(2.4, 0.055, 0.226), Vector3(p.x, p.y - 0.0275, p.z - 0.229 + i * 0.229), PUU.darkened(0.06 * i), Vector3.ZERO, 0.75)
	S.puu(g, Vector3(2.4, 0.11, 0.028), Vector3(p.x, p.y - 0.113, p.z + 0.31), PUU.darkened(0.2), Vector3.ZERO, 0.8)
	for x: float in [-1.12, 0.0, 1.12]:
		for z: float in [-0.27, 0.25]:
			S.puu(g, Vector3(0.09, p.y - 0.055, 0.09), Vector3(p.x + x, (p.y - 0.055) / 2.0, p.z + z), PUU.darkened(0.25), Vector3.ZERO, 0.85)
	S.puu(g, Vector3(2.3, 0.022, 0.56), Vector3(p.x, 0.24, p.z), PUU.darkened(0.3), Vector3.ZERO, 0.9)
	# Vetolaatikot oikealla kannen alla, kyljissä sivulevyt.
	for sx: float in [-0.262, 0.262]:
		S.puu(g, Vector3(0.018, 0.46, 0.52), Vector3(p.x + 0.56 + sx, p.y - 0.39, p.z + 0.02), PUU.darkened(0.1), Vector3.ZERO, 0.8)
	for i in 3:
		var y := p.y - 0.24 - i * 0.15
		S.puu(g, Vector3(0.5, 0.135, 0.5), Vector3(p.x + 0.56, y, p.z + 0.03), PUU.lightened(0.05), Vector3.ZERO, 0.7)
		K.putki(g, Vector3(p.x + 0.49, y, p.z + 0.305), Vector3(p.x + 0.63, y, p.z + 0.305), 0.007, K.kromi())
		for sx: float in [-0.07, 0.07]:
			K.putki(g, Vector3(p.x + 0.56 + sx, y, p.z + 0.275), Vector3(p.x + 0.56 + sx, y, p.z + 0.306), 0.006, K.kromi())
	# Alahyllyllä maalipurkit, akku ja kanisteri.
	var e := S.Era.new()
	for o: Array in [[-1.0, 0.09, 0.2, Color(0.75, 0.75, 0.73), Color(0.65, 0.12, 0.1)], [-0.79, 0.09, 0.2, Color(0.72, 0.72, 0.7), Color(0.15, 0.3, 0.55)], [-0.88, 0.06, 0.13, Color(0.75, 0.75, 0.73), Color(0.85, 0.7, 0.2)]]:
		var c := Vector3(p.x + float(o[0]), 0.251 + float(o[2]) / 2.0 + (0.2 if o[1] == 0.06 else 0.0), p.z + 0.08)
		e.lierio(o[1], o[1], o[2], c, o[3], Vector3.ZERO, 20)
		e.lierio(float(o[1]) + 0.001, float(o[1]) + 0.001, float(o[2]) * 0.62, c, o[4], Vector3.ZERO, 20)
		e.lierio(float(o[1]) + 0.004, float(o[1]) + 0.004, 0.012, c + Vector3(0, float(o[2]) / 2.0, 0), Color(0.62, 0.62, 0.6), Vector3.ZERO, 20)
	e.laatikko(Vector3(0.24, 0.17, 0.17), Vector3(p.x - 0.42, 0.336, p.z + 0.02), Color(0.06, 0.06, 0.07))
	e.laatikko(Vector3(0.245, 0.02, 0.175), Vector3(p.x - 0.42, 0.43, p.z + 0.02), Color(0.16, 0.16, 0.17))
	for s: float in [-1.0, 1.0]:
		e.lierio(0.009, 0.011, 0.025, Vector3(p.x - 0.42 + s * 0.085, 0.45, p.z + 0.06), Color(0.45, 0.45, 0.44), Vector3.ZERO, 12)
	e.valmis(g, "Alahylly")
	var kan := Kanto.kanisteri()
	kan.rotation.y = PI / 2.0
	kan.position = Vector3(p.x + 0.09, 0.0, p.z + 0.02)
	g.add_child(kan)
	var alin := INF
	for mi: MeshInstance3D in kan.find_children("*", "MeshInstance3D", true, false):
		alin = minf(alin, (mi.transform * mi.mesh.get_aabb()).position.y)
	kan.position.y = 0.253 - alin
	_malli(g, "ruuvipenkki", _ruuvipenkki, Transform3D(Basis.IDENTITY, Vector3(p.x + 0.95, p.y, p.z + 0.2)))
	_malli(g, "tyokalupakki", _tyokalupakki, Transform3D(Basis(Vector3.UP, 0.12), Vector3(p.x + 0.59, p.y, p.z - 0.07)))
	var ra := Mokkikoti.kasettiradio()
	ra.position = RADIO
	ra.rotation.y = 0.15
	g.add_child(ra)
	var ok := Tyokalut.oljykannu()
	ok.position = Vector3(p.x - 0.31, p.y, p.z + 0.12)
	ok.rotation.y = -0.6
	g.add_child(ok)
	# Räikkä ja rätti pöydällä.
	var rk := Tyokalut.raikka()
	rk.transform = Transform3D(Basis(Vector3.UP, 1.9) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(p.x + 0.02, p.y + 0.017, p.z + 0.17))
	g.add_child(rk)
	S.laatikko(g, Vector3(0.24, 0.006, 0.17), Vector3(p.x - 0.12, p.y + 0.003, p.z + 0.2), K.kangas(Color(0.55, 0.2, 0.16), 5), Vector3(0, 24, 0))


## Ruuvipenkki: vihreä valurunko pyörivällä alustalla, kiinteä ja liikkuva leuka teräspaloineen, ruuvi ja vääntötanko. Etu +Z.
static func _ruuvipenkki(m: Muoto) -> void:
	var valu := _aine(Color(0.1, 0.24, 0.19), 0.15, 0.5)
	var teras := _aine(Color(0.6, 0.6, 0.59), 0.6, 0.32)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.075, 0.0), Vector2(0.077, 0.004), Vector2(0.074, 0.018), Vector2(0.058, 0.024), Vector2(0.055, 0.034), Vector2(0.0, 0.034)], valu, 32, 30.0)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		m.sorvi(Vector3(cos(a) * 0.064, 0.018, sin(a) * 0.064), Vector3.UP, [Vector2(0.008, 0.0), Vector2(0.008, 0.006), Vector2(0.0, 0.007)], teras, 6)
	# Runko ja liikkuvan leuan luisti sivukuvina (z, y).
	m.levy(Muoto.pyorista([Vector2(-0.075, 0.03), Vector2(0.045, 0.03), Vector2(0.045, 0.075), Vector2(-0.005, 0.082), Vector2(-0.012, 0.142), Vector2(-0.048, 0.142), Vector2(-0.07, 0.10)], 0.008, 4), 0.042, 0.006, valu, 0.0, 3)
	m.levy(Muoto.pyorista([Vector2(0.0, 0.085), Vector2(0.09, 0.05), Vector2(0.112, 0.05), Vector2(0.112, 0.088), Vector2(0.075, 0.142), Vector2(0.034, 0.142), Vector2(0.03, 0.095)], 0.008, 4), 0.040, 0.006, valu, 0.0, 3)
	for z: float in [-0.0085, 0.0305]:
		m.levy(PackedVector2Array([Vector2(z - 0.004, 0.112), Vector2(z + 0.004, 0.112), Vector2(z + 0.004, 0.1445), Vector2(z - 0.004, 0.1445)]), 0.046, 0.0008, teras, 0.0, 1)
	m.tanko(Vector3(0, 0.069, 0.10), Vector3(0, 0.069, 0.165), 0.011, teras, -1.0, 16)
	m.sorvi(Vector3(0, 0.069, 0.138), Vector3.BACK, [Vector2(0.011, 0.0), Vector2(0.018, 0.002), Vector2(0.019, 0.022), Vector2(0.015, 0.027), Vector2(0.0, 0.028)], teras, 20)
	var d := Vector3(0.75, -0.66, 0).normalized()
	var c := Vector3(0.012, 0.059, 0.152)
	m.tanko(c - d * 0.085, c + d * 0.085, 0.0055, teras, -1.0, 12)
	for s: float in [-1.0, 1.0]:
		m.sorvi(c + d * s * 0.083, d * s, [Vector2(0.0055, 0.0), Vector2(0.0095, 0.002), Vector2(0.0095, 0.009), Vector2(0.0, 0.012)], teras, 14)


## Avattava peltinen työkalupakki kiinni: punainen runko, kolme limittäistä lokeroa saranavarsineen ja putkikahvat. Etu +Z.
static func _tyokalupakki(m: Muoto) -> void:
	var pun := _aine(Color(0.58, 0.06, 0.045), 0.1, 0.42)
	var tumma := _aine(Color(0.34, 0.035, 0.03), 0.1, 0.5)
	var teras := _aine(Color(0.62, 0.62, 0.6), 0.6, 0.35)
	var laatikko := func(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, r: float, mat: Material) -> void:
		var tf0 := m.tf
		m.tf = Transform3D(Basis.IDENTITY, Vector3((x0 + x1) / 2.0, 0, 0))
		m.levy(Muoto.pyorista([Vector2(z0, y0), Vector2(z1, y0), Vector2(z1, y1), Vector2(z0, y1)], r, 3), (x1 - x0) / 2.0, 0.002, mat, 0.0, 1)
		m.tf = tf0
	laatikko.call(-0.23, 0.23, 0.0, 0.085, -0.1, 0.1, 0.006, pun)
	for s: float in [-1.0, 1.0]:
		laatikko.call(-0.23, 0.23, 0.088, 0.142, minf(s * 0.004, s * 0.1), maxf(s * 0.004, s * 0.1), 0.005, pun)
		laatikko.call(-0.23, 0.23, 0.145, 0.199, minf(s * 0.004, s * 0.1), maxf(s * 0.004, s * 0.1), 0.005, pun)
		laatikko.call(-0.232, 0.232, 0.199, 0.206, minf(s * 0.003, s * 0.102), maxf(s * 0.003, s * 0.102), 0.002, tumma)
		laatikko.call(-0.226, 0.226, 0.083, 0.146, s * 0.05 - 0.044, s * 0.05 + 0.044, 0.002, tumma)
		for sx: float in [-1.0, 1.0]:  # saranavarret päädyissä
			var a := Vector3(sx * 0.2325, 0.06, s * 0.02)
			var b := Vector3(sx * 0.2325, 0.182, s * 0.072)
			m.tanko(a, b, 0.0045, teras, -1.0, 6)
			for q: Vector3 in [a, a.lerp(b, 0.5), b]:
				m.sorvi(q, Vector3(sx, 0, 0), [Vector2(0.008, 0.0), Vector2(0.0075, 0.004), Vector2(0.0, 0.0055)], teras, 12)
		m.putki([Vector3(-0.09, 0.204, s * 0.028), Vector3(-0.09, 0.232, s * 0.022), Vector3(-0.078, 0.243, s * 0.018), Vector3(0.078, 0.243, s * 0.018), Vector3(0.09, 0.232, s * 0.022), Vector3(0.09, 0.204, s * 0.028)], 0.0058, teras, 10, 3)


## Kiinto-lenkkiavain: etupuoli +Z, varsi Y, lenkki ylhäällä (origo lenkin keskellä). l = pituus, a = avainväli.
static func _kiintoavain(m: Muoto, l: float, a: float, mat: Material) -> void:
	var paksu := a * 0.32
	var g := []
	for i in 28:  # lenkki: 12-kulmainen reikä
		var k := TAU * i / 28.0
		var s := Vector3(cos(k), sin(k), 0)
		var z := Vector3(0, 0, paksu * 1.25)
		var ri := a * (0.52 if i % 2 == 0 else 0.56)
		g.append(PackedVector3Array([s * ri - z, s * a * 0.86 - z * 0.8, s * a * 0.9, s * a * 0.86 + z * 0.8, s * ri + z]))
	m.hila(g, mat, true, 35.0)
	var tf0 := m.tf
	m.tf = tf0 * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO)
	m.levy(Muoto.pyorista([Vector2(-a * 0.36, -a * 0.78), Vector2(-a * 0.3, -l * 0.5), Vector2(-a * 0.38, -l + a * 0.9), Vector2(a * 0.38, -l + a * 0.9), Vector2(a * 0.3, -l * 0.5), Vector2(a * 0.36, -a * 0.78)], a * 0.08, 2), paksu * 0.7, paksu * 0.3, mat, 0.0, 2)
	# Kiintopää: haarukka 15 astetta vinossa.
	var hk := Transform3D(Basis(Vector3.RIGHT, 0.26), Vector3(0, -l, 0))
	m.tf = m.tf * hk
	m.levy(PackedVector2Array([Vector2(-a * 1.0, a * 0.35), Vector2(-a * 0.6, a * 1.0), Vector2(a * 0.6, a * 1.0), Vector2(a * 1.0, a * 0.35), Vector2(a * 1.02, -a * 0.35), Vector2(a * 0.72, -a * 0.85), Vector2(a * 0.5, -a * 0.8),
		Vector2(a * 0.5, a * 0.2), Vector2(a * 0.3, a * 0.38), Vector2(-a * 0.3, a * 0.38), Vector2(-a * 0.5, a * 0.2), Vector2(-a * 0.5, -a * 0.8), Vector2(-a * 0.72, -a * 0.85), Vector2(-a * 1.02, -a * 0.35)]), paksu, paksu * 0.25, mat, 0.0, 1)
	m.tf = tf0


## Ruuvitaltta: kärki alas (-Y), origo kahvan alapäässä.
static func _taltta(m: Muoto, c: Material, teras: Material, l: float) -> void:
	m.tanko(Vector3(0, 0.004, 0), Vector3(0, -l, 0), 0.0032, teras, -1.0, 10)
	var kahva := []
	for o: Vector2 in [Vector2(0.0, 0.006), Vector2(0.004, 0.0105), Vector2(0.02, 0.0108), Vector2(0.028, 0.0135), Vector2(0.075, 0.0142), Vector2(0.092, 0.013), Vector2(0.099, 0.008)]:
		var r := PackedVector3Array()
		for i in 24:
			var a := TAU * i / 24.0
			var s := o.y * (1.0 if i % 4 < 2 else 0.88)
			r.append(Vector3(cos(a) * s, o.x, sin(a) * s))
		kahva.append(r)
	m.loft(kahva, c, true, 35.0)


## Yhdistelmäpihdit: leuat ylhäällä, punaiset muovikahvat. Etu +Z.
static func _pihdit(m: Muoto) -> void:
	var teras := _aine(Color(0.5, 0.5, 0.5), 0.6, 0.35)
	var pun := _aine(Color(0.6, 0.08, 0.06), 0.0, 0.5)
	m.sorvi(Vector3(0, 0, -0.007), Vector3.BACK, [Vector2(0.0, 0.0), Vector2(0.012, 0.0), Vector2(0.0125, 0.007), Vector2(0.012, 0.014), Vector2(0.004, 0.0145), Vector2(0.0, 0.0148)], teras, 24)
	for s: float in [-1.0, 1.0]:
		var tf0 := m.tf
		m.tf = tf0 * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO)
		m.levy(PackedVector2Array([Vector2(s * 0.0008, 0.004), Vector2(s * 0.012, 0.002), Vector2(s * 0.011, 0.025), Vector2(s * 0.006, 0.046), Vector2(s * 0.0008, 0.047)]), 0.0055, 0.001, teras, 0.0, 1)
		m.tf = tf0
		m.putki([Vector3(s * 0.004, -0.006, 0), Vector3(s * 0.014, -0.028, 0), Vector3(s * 0.022, -0.06, 0), Vector3(s * 0.021, -0.095, 0), Vector3(s * 0.017, -0.125, 0)], func(t: float) -> float: return 0.0048 + 0.0022 * sin(PI * clampf(t * 1.1, 0.0, 1.0)), pun, 10, 5)


## Työkalutaulu: maalattu vaneri, työkalujen ääriviivat valkoisella ja työkalut koukuissaan. Yksi paikka on tyhjä (avain autossa).
static func _taulu(g: Node3D) -> void:
	S.laatikko(g, Vector3(2.2, 1.12, 0.022), Vector3(-2.1, 1.84, TAULU_Z - 0.011), _aine(Color(0.27, 0.35, 0.33), 0.0, 0.7))
	for y: float in [1.29, 2.39]:
		S.puu(g, Vector3(2.24, 0.035, 0.034), Vector3(-2.1, y, TAULU_Z - 0.005), PUU.darkened(0.15), Vector3.ZERO, 0.8)
	var teras := _aine(Color(0.62, 0.62, 0.61), 0.6, 0.32)
	var piirto := _aine(Color(0.78, 0.8, 0.76), 0.0, 0.9)
	var x0 := -3.08
	# Kiintoavainsarja 10–24 mm: viides on poissa, vain ääriviiva näkyy.
	_malli(g, "avainsarja", func(m: Muoto) -> void:
		for i in 10:
			var a := 0.010 + i * 0.0017
			var l := 0.13 + i * 0.017
			var c := Vector3(i * 0.088 - 0.396, 0, 0.012)
			m.tf = Transform3D(Basis.IDENTITY, c)
			if i != 5:
				_kiintoavain(m, l, a, teras)
			else:  # kehä, varsi ja kita piirrettynä
				m.tf = Transform3D(Basis.IDENTITY, c - Vector3(0, 0, 0.0112))
				var pts := []
				for k in 25:
					var w := lerpf(-PI / 2.0 + 0.45, PI * 1.5 - 0.45, k / 24.0)
					pts.append(Vector3(cos(w) * a, sin(w) * a, 0))
				pts.append(Vector3(-a * 0.42, -l + a, 0))
				pts.append(Vector3(-a * 1.05, -l, 0))
				pts.append(Vector3(-a * 0.8, -l - a, 0))
				pts.append(Vector3(0, -l - a * 0.1, 0))
				pts.append(Vector3(a * 0.8, -l - a, 0))
				pts.append(Vector3(a * 1.05, -l, 0))
				pts.append(Vector3(a * 0.42, -l + a, 0))
				pts.append(pts[0])
				m.putki(pts, 0.0011, piirto, 6, 1)
			m.tf = Transform3D(Basis.IDENTITY, c - Vector3(0, 0, 0.012))
			m.tanko(Vector3.ZERO, Vector3(0, 0, 0.022), 0.0022, teras, -1.0, 8), Transform3D(Basis.IDENTITY, Vector3(-2.6, 2.28, TAULU_Z)))
	# Vasarat, jakoavain ja kaarisaha koukuissa.
	var ripusta := func(n: Node3D, tf: Transform3D) -> void:
		n.transform = tf
		g.add_child(n)
	for i in 2:
		ripusta.call(Tyokalut.vasara(), Transform3D(Basis(Vector3.UP, PI * i), Vector3(-1.98 + i * 0.17, 1.96, TAULU_Z + 0.028)))
	ripusta.call(Pihatyokalut.jakoavain(), Transform3D(Basis(Vector3.BACK, 0.0), Vector3(-1.62, 2.12, TAULU_Z + 0.014)))
	ripusta.call(Pihatyokalut.kaarisaha(), Transform3D(Basis(Vector3.BACK, 0.0), Vector3(-1.75, 1.46, TAULU_Z + 0.02)))
	# Ruuvitalttojen teline ja pihdit.
	S.puu(g, Vector3(0.52, 0.03, 0.05), Vector3(-2.72, 1.74, TAULU_Z + 0.025), PUU.lightened(0.1))
	_malli(g, "taltat", func(m: Muoto) -> void:
		var varit := [Color(0.68, 0.08, 0.05), Color(0.8, 0.6, 0.1), Color(0.68, 0.08, 0.05), Color(0.08, 0.2, 0.45), Color(0.8, 0.6, 0.1), Color(0.05, 0.05, 0.06)]
		for i in 6:
			m.tf = Transform3D(Basis.IDENTITY, Vector3(i * 0.082 - 0.205, 0, 0))
			_taltta(m, _aine(varit[i], 0.0, 0.35), teras, 0.09 + 0.018 * (i % 4)), Transform3D(Basis.IDENTITY, Vector3(-2.72, 1.757, TAULU_Z + 0.028)))
	for i in 2:
		_malli(g, "pihdit", _pihdit, Transform3D(Basis(Vector3.BACK, 0.0), Vector3(-2.30 + i * 0.11, 1.79, TAULU_Z + 0.009)))
	var e := S.Era.new()
	for q: Vector2 in [Vector2(-1.98, 2.2), Vector2(-1.81, 2.2), Vector2(-1.62, 2.2), Vector2(-1.64, 1.65), Vector2(-1.35, 1.635), Vector2(-2.30, 1.8), Vector2(-2.19, 1.8)]:
		e.lierio(0.003, 0.003, 0.05, Vector3(q.x, q.y, TAULU_Z + 0.022), Color(0.5, 0.5, 0.5), Vector3(90, 0, 0), 8)
	e.valmis(g, "Koukut")


static func _hyllyt(g: Node3D) -> void:
	# Seinähylly taulun yllä: öljyt, vahat ja purkit; kannattimet.
	S.puu(g, Vector3(2.3, 0.025, 0.26), Vector3(-2.1, 2.52, -3.77), PUU, Vector3.ZERO, 0.8)
	var teras := _aine(Color(0.4, 0.4, 0.4), 0.5, 0.45)
	for x: float in [-3.0, -2.1, -1.2]:
		K.putki(g, Vector3(x, 2.507, -3.66), Vector3(x, 2.41, -3.89), 0.006, teras)
	var e := S.Era.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 73
	S.pakkausrivi(e, -3.18, -1.02, 2.533, -3.74, 0.24, rng, [Color(0.75, 0.1, 0.08), Color(0.1, 0.25, 0.55), Color(0.85, 0.65, 0.1), Color(0.12, 0.4, 0.22), Color(0.2, 0.2, 0.22)], [1, 3, 1, 0, 3], 1)
	e.valmis(g, "Purkit")
	# Oikealla seinällä puuhylly: varaosalaatikot ja talvirenkaiden ketjut.
	var h := S.avohylly(1.5, 1.9, 0.42, 4, PUU.darkened(0.1), PUU.darkened(0.25), true, false)
	h.get_node("Hintalaput").free()
	S.aseta(g, h, Vector3(3.39, 0, -2.6), Vector3(-1, 0, 0))
	var e2 := S.Era.new()
	for i in 4:
		var y: float = (h.get_meta("tasot") as Array)[i]
		if i == 3:
			S.pakkausrivi(e2, -0.68, 0.68, y, 0.3, 0.26, rng, [Color(0.7, 0.12, 0.1), Color(0.15, 0.3, 0.5), Color(0.8, 0.62, 0.15)], [1, 0, 3], 1)
			continue
		var x := -0.66
		while x < 0.5:
			var w := rng.randf_range(0.22, 0.36)
			var kork := rng.randf_range(0.17, 0.27)
			var c := [Color(0.55, 0.42, 0.28), Color(0.5, 0.38, 0.25), Color(0.2, 0.28, 0.34), Color(0.6, 0.47, 0.32)][rng.randi() % 4] as Color
			if x + w > 0.68:
				break
			e2.laatikko(Vector3(w, kork, 0.3), Vector3(x + w / 2.0, y + kork / 2.0, 0.2), c)
			e2.laatikko(Vector3(w * 0.24, kork + 0.001, 0.302), Vector3(x + w / 2.0, y + kork / 2.0, 0.2), c.lightened(0.12))
			e2.laatikko(Vector3(w * 0.42, 0.05, 0.002), Vector3(x + w * 0.42, y + kork * 0.55, 0.352), Color(0.9, 0.89, 0.82))
			x += w + rng.randf_range(0.02, 0.07)
	e2.valmis(h, "Laatikot")
	# Vasemmalla seinällä kalenteri, sulakerasia, pistorasia, letkukela ja lumilapio.
	var ju := K.juliste("RALLI-SM", Color(0.16, 0.3, 0.5), Color(0.98, 0.9, 0.5), 2, Vector2(0.5, 0.7))
	S.aseta(g, ju, Vector3(-3.395, 1.75, -0.55), Vector3(1, 0, 0))
	S.aseta(g, S.sahko(0), Vector3(-3.4, 1.15, -2.7), Vector3(1, 0, 0))
	S.aseta(g, S.sahko(0), Vector3(-0.75, 1.15, -3.9), Vector3(0, 0, 1))
	_malli(g, "jatkojohto", func(m: Muoto) -> void:
		var or_ := _aine(Color(0.8, 0.3, 0.05), 0.0, 0.55)
		var pts := []
		for i in 241:
			var a := TAU * 10.0 * i / 240.0
			var r := 0.135 + 0.012 * sin(i * 0.61)
			pts.append(Vector3(0.012 + 0.03 * (0.5 + 0.5 * sin(i * 0.37)), cos(a) * r * 1.1, sin(a) * r))
		m.putki(pts, 0.0045, or_, 6, 1)
		m.tanko(Vector3(-0.004, 0.128, 0), Vector3(0.07, 0.128, 0), 0.007, _aine(Color(0.45, 0.33, 0.2), 0.0, 0.8), -1.0, 10), Transform3D(Basis.IDENTITY, Vector3(-3.4, 1.7, 0.55)))


static func _lattialla(g: Node3D) -> void:
	# Kesärenkaat pinossa nurkassa.
	var r := 0.29
	var w := 0.165
	var pyora := Node3D.new()  # sama verkko neljästi; vanne näkyy vain päällimmäisestä
	AutoOsat.rengas(pyora, r, w, 0.17, 32)
	for i in 4:
		var n: Node3D = pyora.duplicate() if i < 3 else pyora
		n.transform = Transform3D(Basis(Vector3.UP, i * 0.7) * Basis(Vector3.BACK, PI / 2.0), Vector3(-3.02 + 0.012 * (i % 2), w * (i + 0.5), -2.42 + 0.01 * i))
		g.add_child(n)
	AutoOsat.vanne(pyora, 1.0, w, 0.17, "pelti", 8, _aine(Color(0.62, 0.63, 0.64), 0.4, 0.45))
	# Hallitunkki seinän vieressä ja tippuva öljyastia auton alla.
	_malli(g, "tunkki", _tunkki, Transform3D(Basis(Vector3.UP, 0.5), Vector3(-0.35, 0, -3.3)))
	_malli(g, "oljyastia", func(m: Muoto) -> void:
		var musta := _aine(Color(0.07, 0.07, 0.075), 0.0, 0.6)
		var oljy := _aine(Color(0.025, 0.02, 0.015), 0.2, 0.08)
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.16, 0.0), Vector2(0.195, 0.085), Vector2(0.2, 0.09), Vector2(0.194, 0.09), Vector2(0.158, 0.012), Vector2(0.0, 0.012)], musta, 36, 30.0)
		m.sorvi(Vector3(0, 0.03, 0), Vector3.UP, [Vector2(0.166, 0.0), Vector2(0.0, 0.0002)], oljy, 36), Transform3D(Basis.IDENTITY, Vector3(-1.2, 0, -2.55)))


## Hallitunkki: punaiset kyljet, pyörät, nostovarsi lautasineen ja pitkä kahva. Etu +Z.
static func _tunkki(m: Muoto) -> void:
	var pun := _aine(Color(0.6, 0.07, 0.05), 0.1, 0.45)
	var teras := _aine(Color(0.45, 0.45, 0.45), 0.6, 0.4)
	for s: float in [-1.0, 1.0]:
		m.levy(Muoto.pyorista([Vector2(-0.24, 0.045), Vector2(0.24, 0.035), Vector2(0.25, 0.07), Vector2(0.05, 0.095), Vector2(-0.12, 0.125), Vector2(-0.24, 0.115)], 0.01, 3), 0.004, 0.0015, pun, s * 0.095, 1)
		m.sorvi(Vector3(s * 0.075, 0.038, 0.2), Vector3(s, 0, 0), [Vector2(0.0, -0.018), Vector2(0.034, -0.018), Vector2(0.038, -0.014), Vector2(0.038, 0.014), Vector2(0.034, 0.018), Vector2(0.0, 0.018)], teras, 24)
		m.sorvi(Vector3(s * 0.112, 0.032, -0.2), Vector3(s, 0, 0), [Vector2(0.0, -0.011), Vector2(0.032, -0.011), Vector2(0.032, 0.011), Vector2(0.0, 0.012)], teras, 24)
	m.tanko(Vector3(-0.1, 0.038, 0.2), Vector3(0.1, 0.038, 0.2), 0.009, teras, -1.0, 12)
	m.tanko(Vector3(-0.12, 0.032, -0.2), Vector3(0.12, 0.032, -0.2), 0.009, teras, -1.0, 12)
	m.levy(Muoto.pyorista([Vector2(-0.12, 0.06), Vector2(0.17, 0.085), Vector2(0.17, 0.115), Vector2(-0.12, 0.115)], 0.01, 3), 0.045, 0.004, pun, 0.0, 1)
	m.sorvi(Vector3(0, 0.112, 0.15), Vector3.UP, [Vector2(0.03, 0.0), Vector2(0.032, 0.012), Vector2(0.05, 0.016), Vector2(0.05, 0.028), Vector2(0.044, 0.028), Vector2(0.04, 0.02), Vector2(0.0, 0.02)], teras, 28, 30.0)
	m.tanko(Vector3(0, 0.1, -0.2), Vector3(0, 0.72, -0.44), 0.014, pun, -1.0, 14)
	m.tanko(Vector3(0, 0.68, -0.425), Vector3(0, 0.86, -0.494), 0.018, _aine(Color(0.05, 0.05, 0.05), 0.0, 0.7), -1.0, 14)
	m.levy(Muoto.pyorista([Vector2(-0.23, 0.06), Vector2(-0.14, 0.06), Vector2(-0.14, 0.13), Vector2(-0.23, 0.13)], 0.012, 3), 0.055, 0.004, pun, 0.0, 1)
