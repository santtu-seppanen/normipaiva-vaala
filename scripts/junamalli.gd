extends RefCounted
## Junakaluston mallit valokuvien mukaan (esikuvat docs/tekijanoikeudet.md): Dv12-dieselveturi ja VR:n sininen matkustajavaunu.
## Kori on pyöristetty kappale (muoto.gd), ja maalaus, saumat, säleiköt ja ikkunat tulevat varjostimista (juna_dv12.gdshader,
## juna_vaunu.gdshader), jotka laskevat ne kappaleen koordinaateista. Varjostimien ja tämän tiedoston mitat kuuluvat yhteen.
## Mitat: origo keskellä, y = 0 kiskon yläpinta, -Z = keula (Dv12:n pitkä konepelti). Yksi vaunu on yksi MeshInstance3D ja
## muutama teksti. Verkko lasketaan kerran (lataa) ja jaetaan vaunujen kesken.

const B := preload("res://scripts/build.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Vehicles := preload("res://scripts/vehicles.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Ketjumerkit := preload("res://scripts/ketjumerkit.gd")
const Lukko := preload("res://scripts/lukko.gd")

const VETURI := 14.0        # pituus puskimista
const VAUNU := 26.4
const VALI := 0.08          # puskinten väli: kytketyt puskimet melkein koskevat
const IKKUNAVALI := 1.9     # vaunun ikkunajako (juna_vaunu.gdshader JAKO), ikkuna keskellä vaunua
const PAKOPUTKI := Vector3(0.0, 4.45, 1.12)  # veturin savun paikka
const KERMA := Color(0.93, 0.87, 0.69)
const VAALEA := Color(0.93, 0.93, 0.90)

static var _verkot := {}


## Laskee verkot valmiiksi (latausruudun aikana, ettei ensimmäinen juna nykäise peliä).
static func lataa() -> void:
	_verkko("dv12")
	_verkko("vaunu")
	_verkko("ravintola")


static func _verkko(laji: String, pituus := VAUNU) -> ArrayMesh:
	var avain := laji if is_equal_approx(pituus, VAUNU) else "%s%.2f" % [laji, pituus]
	if not Lukko.on(_verkot, avain):
		var m: ArrayMesh = _dv12() if laji == "dv12" else _vaunu(pituus, laji == "ravintola")
		Lukko.aseta(_verkot, avain, m)
	return Lukko.hae(_verkot, avain)


static func _solmu(n: Node3D, laji: String, pituus := VAUNU) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Malli"
	mi.mesh = _verkko(laji, pituus)
	n.add_child(mi)


## Maalattu numero tai teksti pinnassa. suunta = pinnan normaali.
static func _teksti(n: Node3D, teksti: String, paikka: Vector3, suunta: Vector3, koko: int, vari := VAALEA) -> void:
	var l := B.label(n, teksti, paikka, koko, vari)
	l.rotation.y = atan2(suunta.x, suunta.z)
	l.font = Kyltit.fontti("virallinen")
	l.outline_modulate = vari  # samanvärinen ääriviiva lihavoi
	l.outline_size = maxi(l.font_size / 12, 1)
	l.shaded = true


static func veturi(n: Node3D) -> void:
	_solmu(n, "dv12")
	for s: float in [-1.0, 1.0]:
		var paa := -6.085 if s < 0.0 else 6.165
		_teksti(n, "2664", Vector3(0, 2.92, paa), Vector3(0, 0, s), 30)
		_teksti(n, "2664", Vector3(s * 1.512, 2.44, 3.10), Vector3(s, 0, 0), 27)
		_teksti(n, "Dv12", Vector3(s * 1.512, 2.10, 4.12), Vector3(s, 0, 0), 11)
		_teksti(n, "125 km/h", Vector3(s * 1.512, 1.98, 4.12), Vector3(s, 0, 0), 11)


static func vaunu(n: Node3D, pituus := VAUNU, ravintola := false, numero := 23060) -> void:
	_solmu(n, "ravintola" if ravintola else "vaunu", pituus)
	for s: float in [-1.0, 1.0]:
		_teksti(n, str(numero), Vector3(s * 1.553, 3.47, -s * (pituus / 2.0 - 0.95)), Vector3(s, 0, 0), 15)
		if ravintola:
			_teksti(n, "RAVINTOLA", Vector3(s * 1.553, 3.47, 0), Vector3(s, 0, 0), 24)
		var merkki := Ketjumerkit.merkki(n, "vr", 0.2, {"vari": VAALEA})
		merkki.position = Vector3(s * 1.556, 1.60, 1.4)
		merkki.rotation.y = s * PI / 2.0


# --- Materiaalit ----------------------------------------------------------------------------------------------------

static func _runko_mat() -> Material:
	return Vehicles._mat("juna_runko", Color(0.15, 0.16, 0.175), 0.1, 0.7)


static func _teli_mat() -> Material:
	return Vehicles._mat("juna_teli", Color(0.15, 0.13, 0.115), 0.1, 0.85)  # jarrupölyn ruskistama


static func _teras() -> Material:
	return Vehicles._mat("juna_teras", Color(0.52, 0.51, 0.50), 0.9, 0.32)  # kiskoa vasten kiiltävä kulutuspinta


static func _kaide_mat() -> Material:
	return Vehicles._mat("juna_kaide", Color(0.42, 0.44, 0.45), 0.2, 0.5)


static func _kansi_mat() -> Material:
	return Vehicles._mat("juna_kansi", Color(0.27, 0.28, 0.28), 0.2, 0.6)  # jouset ja laakerien kannet


static func _musta() -> Material:
	return Vehicles._mat("juna_musta", Color(0.035, 0.035, 0.036), 0.0, 0.7)


# --- Rungon osat ----------------------------------------------------------------------------------------------------

static func _laatikko(u: Muoto, kesk: Vector3, koko: Vector3, mat: Material, viiste := 0.0) -> void:
	var h := koko / 2.0
	if viiste <= 0.0:
		var r := []
		for z: float in [-h.z, h.z]:
			r.append(PackedVector3Array([kesk + Vector3(-h.x, -h.y, z), kesk + Vector3(h.x, -h.y, z), kesk + Vector3(h.x, h.y, z), kesk + Vector3(-h.x, h.y, z)]))
		u.loft(r, mat, true, 10.0)
		return
	var renkaat := []
	for k: Array in [[-h.z, viiste], [-h.z + viiste, 0.0], [h.z - viiste, 0.0], [h.z, viiste]]:
		renkaat.append(_nelio(kesk + Vector3(0, 0, k[0]), h.x - float(k[1]), h.y - float(k[1]), viiste))
	u.loft(renkaat, mat, true, 50.0)


## Pyöristetty suorakaide xy-tasossa.
static func _nelio(kesk: Vector3, hx: float, hy: float, r: float, askel := 2) -> PackedVector3Array:
	var q := PackedVector3Array()
	for p: Vector2 in Muoto.pyorista([Vector2(-hx, -hy), Vector2(hx, -hy), Vector2(hx, hy), Vector2(-hx, hy)], r, askel):
		q.append(kesk + Vector3(p.x, p.y, 0))
	return q


## Kaksiakselinen teli: pyörät laippoineen, sivupalkit, laakeripesät, jouset ja jarrut. z = telin keskikohta.
static func _teli(u: Muoto, z: float, akselivali: float, r: float, veturissa: bool) -> void:
	var rm := _teli_mat()
	var h := akselivali / 2.0
	for wz: float in [-h, h]:
		u.tanko(Vector3(-0.72, r, z + wz), Vector3(0.72, r, z + wz), 0.085, rm, -1.0, 8)
		for s: float in [-1.0, 1.0]:
			var a := Vector3(s * 0.70, r, z + wz)
			var ulos := Vector3(s, 0, 0)
			# Laippa sisäpuolella, kiiltävä kulkupinta ja levy, jossa on keskiö.
			u.sorvi(a, ulos, [Vector2(0, 0), Vector2(r + 0.028, 0), Vector2(r + 0.028, 0.022), Vector2(r - 0.001, 0.034), Vector2(r - 0.005, 0.128), Vector2(r - 0.07, 0.128),
				Vector2(r - 0.085, 0.085), Vector2(0.17, 0.075), Vector2(0.14, 0.13), Vector2(0, 0.13)], rm, 28)  # umpinainen: avoimen profiilin levy kääntyisi nurin
			u.sorvi(a, ulos, [Vector2(r, 0.034), Vector2(r - 0.004, 0.128)], _teras(), 28)
			# Laakeripesä ja kansi.
			var b := Vector3(s * 0.98, r, z + wz)
			_laatikko(u, b, Vector3(0.24, 0.30, 0.34), rm, 0.03)
			u.sorvi(b + Vector3(s * 0.11, 0, 0), ulos, [Vector2(0.12, 0), Vector2(0.12, 0.04), Vector2(0.09, 0.055), Vector2(0, 0.055)], _kansi_mat() if veturissa else rm, 14)
			# Jarrutönkkä pyörän vieressä.
			var d := -signf(wz)
			_laatikko(u, Vector3(s * 0.76, r + 0.02, z + wz + d * (r + 0.05)), Vector3(0.10, 0.34, 0.07), rm)
	for s: float in [-1.0, 1.0]:
		# Sivupalkki: keskeltä alempana, päistä kohoaa akselien yli.
		var y0 := r + 0.12
		var piiri := PackedVector2Array([Vector2(z - h - 0.42, y0 + 0.12), Vector2(z - h - 0.42, y0 + 0.32), Vector2(z - h + 0.35, y0 + 0.32), Vector2(z - 0.62, y0 + 0.16),
			Vector2(z + 0.62, y0 + 0.16), Vector2(z + h - 0.35, y0 + 0.32), Vector2(z + h + 0.42, y0 + 0.32), Vector2(z + h + 0.42, y0 + 0.12), Vector2(z + h - 0.28, y0 + 0.10),
			Vector2(z + 0.62, y0 - 0.20), Vector2(z - 0.62, y0 - 0.20), Vector2(z - h + 0.28, y0 + 0.10)])
		u.levy(piiri, 0.06, 0.012, rm, s * 1.0, 1)
		if veturissa:
			# Kierrejousiparit kehyksessä telin keskellä.
			for k: float in [-0.22, 0.22]:
				u.jousi(Vector3(s * 1.19, 0.38, z + k), Vector3(s * 1.19, 0.90, z + k), 0.095, 0.027, 6.5, _kansi_mat())
			for k: float in [-0.42, 0.42]:
				_laatikko(u, Vector3(s * 1.17, 0.63, z + k), Vector3(0.18, 0.62, 0.05), rm)
			_laatikko(u, Vector3(s * 1.17, 0.33, z), Vector3(0.26, 0.07, 0.90), rm)
			_laatikko(u, Vector3(s * 1.17, 0.95, z), Vector3(0.26, 0.07, 0.90), rm)
			# Hiekkalaatikot telin päissä.
			for k: float in [-1.0, 1.0]:
				var hz := z + k * (h + 0.72)
				u.levy(PackedVector2Array([Vector2(hz - 0.18, 0.62), Vector2(hz - 0.24, 0.98), Vector2(hz + 0.24, 0.98), Vector2(hz + 0.18, 0.62)]), 0.16, 0.02, rm, s * 1.12, 1)
		else:
			for k: float in [-0.26, 0.26]:
				u.jousi(Vector3(s * 1.10, 0.40, z + k), Vector3(s * 1.10, 0.86, z + k), 0.10, 0.027, 5.5, rm)
			_laatikko(u, Vector3(s * 1.10, 0.36, z), Vector3(0.30, 0.08, 0.86), rm)
			u.tanko(Vector3(s * 1.14, r + 0.10, z - h), Vector3(s * 1.14, 0.66, z - 0.34), 0.03, rm, -1.0, 6)  # iskunvaimentimet
			u.tanko(Vector3(s * 1.14, r + 0.10, z + h), Vector3(s * 1.14, 0.66, z + 0.34), 0.03, rm, -1.0, 6)
	_laatikko(u, Vector3(0, r + 0.22, z), Vector3(1.9, 0.26, 0.55), rm)  # poikkipalkki


## Puskimet, kytkin ja jarruletkut. z = puskinpalkin pinta, d = ulospäin (+1 tai -1), paa = puskinlautasen z.
static func _paa(u: Muoto, z: float, d: float, paa: float) -> void:
	var rm := _runko_mat()
	var l := absf(paa - z)
	for x: float in [-0.88, 0.88]:
		u.sorvi(Vector3(x, 1.05, z), Vector3(0, 0, d), [Vector2(0.15, 0), Vector2(0.15, 0.03), Vector2(0.115, 0.05), Vector2(0.115, l * 0.62), Vector2(0.08, l * 0.62),
			Vector2(0.08, l - 0.05), Vector2(0.235, l - 0.045), Vector2(0.235, l - 0.015), Vector2(0.12, l), Vector2(0, l)], rm, 20)
	# Koukku ja ruuvikytkin roikkuu.
	u.levy(PackedVector2Array([Vector2(z, 0.98), Vector2(z, 1.12), Vector2(z + d * 0.26, 1.14), Vector2(z + d * 0.33, 1.06), Vector2(z + d * 0.24, 0.99)]), 0.035, 0.01, _teli_mat(), 0.0, 1)
	u.putki([Vector3(-0.09, 1.02, z + d * 0.22), Vector3(-0.08, 0.72, z + d * 0.24), Vector3(0, 0.62, z + d * 0.24), Vector3(0.08, 0.72, z + d * 0.24), Vector3(0.09, 1.02, z + d * 0.22)],
		0.022, _teli_mat(), 6, 3)
	for x: float in [-0.52, -0.34, 0.34, 0.52]:
		u.putki([Vector3(x, 0.92, z + d * 0.03), Vector3(x, 0.84, z + d * 0.17), Vector3(x * 0.95, 0.60, z + d * 0.20), Vector3(x * 0.88, 0.48, z + d * 0.10)], 0.022, _musta(), 6, 3)


static func _lamppu(u: Muoto, paikka: Vector3, d: float, r: float, lasi: Material, kehys: Material) -> void:
	var ulos := Vector3(0, 0, d)
	u.sorvi(paikka, ulos, [Vector2(r * 1.18, -0.04), Vector2(r * 1.18, 0.05), Vector2(r * 1.05, 0.07), Vector2(r * 0.96, 0.05)], kehys, 22)
	u.sorvi(paikka, ulos, [Vector2(r * 0.97, 0.045), Vector2(r * 0.6, 0.066), Vector2(0, 0.075)], lasi, 22, 60.0)


# --- Dv12 -----------------------------------------------------------------------------------------------------------

## Konepellin poikkileikkaus: pystyt kyljet, pyöristetty räystäs ja loiva harja. s = pienennys (päädyn viiste).
static func _pelti(z: float, s: float, harja: float) -> PackedVector3Array:
	var o := PackedVector3Array()
	for p: Vector2 in Muoto.pyorista([[Vector2(-1.02, 1.40), 0.01], [Vector2(1.02, 1.40), 0.01], [Vector2(1.02, 3.12), 0.09], [Vector2(0.42, harja), 0.12], [Vector2(-0.42, harja), 0.12],
			[Vector2(-1.02, 3.12), 0.09]], 0.05, 3):
		o.append(Vector3(p.x - signf(p.x) * s, p.y - (s if p.y > 2.0 else 0.0), z))
	return o


## Ohjaamon vaakaleikkaus: pyöristetty suorakaide.
static func _ohjaamo(y: float, hx: float, hz: float, r: float) -> PackedVector3Array:
	var o := PackedVector3Array()
	for p: Vector2 in Muoto.pyorista([Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(hx, hz), Vector2(-hx, hz)], r, 4):
		o.append(Vector3(p.x, y, 3.10 + p.y))
	return o


static func _dv12() -> ArrayMesh:
	var u := Muoto.new()
	var pelti := B.shader_mat("res://shaders/juna_dv12.gdshader", {"osa": 0})
	var hytti := B.shader_mat("res://shaders/juna_dv12.gdshader", {"osa": 1})
	var puna := Vehicles._mat("juna_puna", Color(0.70, 0.075, 0.045), 0.0, 0.4)
	var kerma := Vehicles._mat("juna_kerma", Color(0.88, 0.82, 0.65), 0.0, 0.5)
	var rm := _runko_mat()
	var kaide := _kaide_mat()
	var musta := _musta()
	var kromi := Vehicles.chrome()
	var valo := Vehicles.lamp(Color(1.0, 0.96, 0.84))
	var punavalo := Vehicles._mat("juna_perävalo", Color(0.45, 0.02, 0.02), 0.0, 0.15)
	var kelta := Vehicles._mat("juna_kelta", Color(0.85, 0.62, 0.05), 0.0, 0.7)

	# Konepellit: pitkä keulassa, lyhyt takana.
	u.loft([_pelti(-6.07, 0.05, 3.46), _pelti(-6.02, 0.0, 3.46), _pelti(1.70, 0.0, 3.46)], pelti, true, 35.0)
	u.loft([_pelti(4.50, 0.0, 3.46), _pelti(6.10, 0.0, 3.46), _pelti(6.15, 0.05, 3.46)], pelti, true, 35.0)
	# Ohjaamo: kyljet kaartuvat ylhäällä sisään ja katto on kupera.
	var hy := []
	for k: Array in [[1.40, 1.50, 1.48, 0.10], [3.18, 1.50, 1.48, 0.10], [3.60, 1.46, 1.44, 0.12], [4.02, 1.37, 1.38, 0.16], [4.13, 1.27, 1.30, 0.20], [4.21, 1.05, 1.12, 0.25],
			[4.27, 0.60, 0.70, 0.25], [4.285, 0.20, 0.30, 0.10]]:
		hy.append(_ohjaamo(k[0], k[1], k[2], k[3]))
	u.loft(hy, hytti, true, 45.0)
	# Pakoputkien kotelo ohjaamon edessä: kapenee ylöspäin.
	var ko := []
	for k: Array in [[3.36, 0.44, 0.72, 1.70], [4.12, 0.30, 0.90, 1.70], [4.19, 0.25, 0.95, 1.66]]:
		var r := PackedVector3Array()
		for p: Vector2 in Muoto.pyorista([Vector2(-k[1], k[2]), Vector2(k[1], k[2]), Vector2(k[1], k[3]), Vector2(-k[1], k[3])], 0.09, 3):
			r.append(Vector3(p.x, k[0], p.y))
		ko.append(r)
	u.loft(ko, kerma, true, 45.0)
	for z: float in [1.12, 1.40]:
		u.sorvi(Vector3(0, 4.12, z), Vector3.UP, [Vector2(0.115, 0), Vector2(0.115, 0.27), Vector2(0.095, 0.27), Vector2(0.09, 0.10), Vector2(0, 0.10)], musta, 16)
	for x: float in [-0.14, 0.0, 0.14]:  # reiät kotelon päädyssä
		u.sorvi(Vector3(x, 4.02, 0.885), Vector3(0, 0, -1), [Vector2(0.04, -0.03), Vector2(0.04, 0.006), Vector2(0, 0.006)], musta, 10)
	# Äänitorvet ja kello.
	for x: float in [-0.12, 0.12]:
		u.tanko(Vector3(x, 3.80, 0.82), Vector3(x, 3.80, 0.62), 0.018, rm, -1.0, 6)
		u.sorvi(Vector3(x, 3.80, 0.62), Vector3(0, -0.25, -1), [Vector2(0, 0), Vector2(0.022, 0), Vector2(0.03, 0.12), Vector2(0.075, 0.22), Vector2(0.055, 0.21), Vector2(0, 0.12)], rm, 12)
	# Katolla tuuletusluukku ja konepellillä luukut sekä ilmanottokotelot.
	_laatikko(u, Vector3(0, 4.30, 3.2), Vector3(0.9, 0.07, 0.62), kerma, 0.02)
	for z: float in [-5.2, -3.4]:
		_laatikko(u, Vector3(0, 3.475, z), Vector3(0.78, 0.05, 1.25), puna, 0.015)
	u.sorvi(Vector3(0, 3.44, -5.2), Vector3.UP, [Vector2(0.36, 0.05), Vector2(0.36, 0.09), Vector2(0.33, 0.09), Vector2(0.33, 0.065), Vector2(0, 0.065)], musta, 24)  # jäähdyttimen tuuletin
	for s: float in [-1.0, 1.0]:
		for z: float in [-2.24, -1.60]:
			_laatikko(u, Vector3(s * 0.80, 3.22, z), Vector3(0.50, 0.42, 0.60), puna, 0.02)
			_laatikko(u, Vector3(s * 1.046, 3.22, z), Vector3(0.02, 0.32, 0.50), musta)
			for k in 7:
				_laatikko(u, Vector3(s * 1.058, 3.09 + k * 0.043, z), Vector3(0.014, 0.012, 0.50), puna)
		# Räystään vesilista kyljessä ja päädyissä.
		for z: Array in [[-6.09, 1.62], [4.60, 6.17]]:
			_laatikko(u, Vector3(s * 1.035, 3.08, (float(z[0]) + float(z[1])) / 2.0), Vector3(0.05, 0.025, float(z[1]) - float(z[0])), puna)
		for z: float in [-6.10, 6.18]:
			_laatikko(u, Vector3(s * 0.70, 3.08, z), Vector3(0.72, 0.03, 0.07), puna)
		# Peilit ja tuulilasin pyyhkijät.
		u.putki([Vector3(s * 1.44, 3.95, 1.72), Vector3(s * 1.62, 3.95, 1.62), Vector3(s * 1.64, 3.72, 1.60)], 0.012, musta, 5, 1)
		_laatikko(u, Vector3(s * 1.64, 3.58, 1.60), Vector3(0.15, 0.32, 0.04), musta, 0.015)
		u.tanko(Vector3(s * 0.70, 3.98, 1.63), Vector3(s * 0.98, 3.62, 1.59), 0.010, musta, -1.0, 5)
		# Valmistajan laatta ja kahvat ohjaamon kyljessä.
		_laatikko(u, Vector3(s * 1.505, 2.68, 3.10), Vector3(0.016, 0.12, 0.27), musta)
		u.putki([Vector3(s * 1.50, 3.10, 1.72), Vector3(s * 1.56, 3.10, 1.72), Vector3(s * 1.56, 1.75, 1.72), Vector3(s * 1.50, 1.75, 1.72)], 0.014, kaide, 6, 1)
		u.putki([Vector3(s * 1.50, 3.10, 4.48), Vector3(s * 1.56, 3.10, 4.48), Vector3(s * 1.56, 1.75, 4.48), Vector3(s * 1.50, 1.75, 4.48)], 0.014, kaide, 6, 1)

	# Runko: kävelytaso, reunapalkit ja alapuolen palkisto.
	_laatikko(u, Vector3(0, 1.375, 0.04), Vector3(3.02, 0.05, 13.0), rm)
	for s: float in [-1.0, 1.0]:
		_laatikko(u, Vector3(s * 1.44, 1.24, 0.04), Vector3(0.10, 0.24, 13.0), rm)
		# Poikittaiset kannattimet kävelytason alla ja johdot.
		for k in 12:
			_laatikko(u, Vector3(s * 1.12, 1.24, -5.9 + k * 1.08), Vector3(0.62, 0.20, 0.03), rm)
		u.tanko(Vector3(s * 1.30, 1.10, -4.6), Vector3(s * 1.30, 1.10, 4.8), 0.022, _teli_mat(), -1.0, 6)
		# Akkukotelo ja venttiilit ohjaamon alla.
		_laatikko(u, Vector3(s * 1.30, 1.02, 2.05), Vector3(0.28, 0.26, 0.70), kaide, 0.02)
	_laatikko(u, Vector3(0, 1.12, 0.04), Vector3(1.7, 0.46, 12.6), rm)
	# Polttoainesäiliö telien välissä.
	u.loft([_nelio(Vector3(0, 0.62, -0.92), 1.30, 0.40, 0.14, 3), _nelio(Vector3(0, 0.62, 0.98), 1.30, 0.40, 0.14, 3)], rm, true, 45.0)
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.32, 0.34]:
			u.sorvi(Vector3(s * 1.30, 0.66, z), Vector3(s, 0, 0), [Vector2(0.12, 0), Vector2(0.12, 0.02), Vector2(0.05, 0.035), Vector2(0, 0.035)], _teli_mat(), 14)
	for z: float in [-3.58, 3.62]:
		_teli(u, z, 2.8, 0.5, true)

	# Päät: puskinpalkki, aura, astimet, kaiteet, valot.
	for d: float in [-1.0, 1.0]:
		var pz := d * 6.46 + 0.04
		_laatikko(u, Vector3(0, 1.10, pz), Vector3(2.9, 0.52, 0.12), rm, 0.02)
		_paa(u, pz + d * 0.06, d, d * 6.98)
		# Aura: kaareva levy, alareuna taaempana.
		u.levy(PackedVector2Array([Vector2(pz + d * 0.04, 0.86), Vector2(pz + d * 0.02, 0.60), Vector2(pz + d * 0.10, 0.26), Vector2(pz + d * 0.06, 0.26), Vector2(pz - d * 0.04, 0.60),
			Vector2(pz - d * 0.02, 0.86)]), 1.22, 0.008, rm, 0.0, 1)
		# Valot: iso keskellä harjan alla, pienet valkoiset ja punaiset alakulmissa.
		var pp := -6.07 if d < 0.0 else 6.15
		u.sorvi(Vector3(0, 3.33, pp - d * 0.25), Vector3(0, 0, d), [Vector2(0, 0), Vector2(0.20, 0), Vector2(0.215, 0.32), Vector2(0.205, 0.33)], puna, 24)
		_lamppu(u, Vector3(0, 3.33, pp + d * 0.08), d, 0.165, valo, kromi)
		for x: float in [-0.82, 0.82]:
			u.loft([_nelio(Vector3(x, 1.80, pp - d * 0.02), 0.15, 0.27, 0.13, 4), _nelio(Vector3(x, 1.80, pp + d * 0.05), 0.145, 0.265, 0.13, 4)], puna, true, 45.0)
			_lamppu(u, Vector3(x, 1.90, pp + d * 0.05), d, 0.095, valo, kromi)
			_lamppu(u, Vector3(x, 1.655, pp + d * 0.05), d, 0.075, punavalo, musta)
		var kz := pz - d * 0.02
		# Päädyn kaide keskellä ja nurkkien kaaret astinten kohdalla.
		u.putki([Vector3(-0.62, 1.38, kz), Vector3(-0.62, 2.26, kz), Vector3(-0.56, 2.34, kz), Vector3(0.56, 2.34, kz), Vector3(0.62, 2.26, kz), Vector3(0.62, 1.38, kz)], 0.021, kaide, 6, 1)
		u.tanko(Vector3(-0.62, 1.86, kz), Vector3(0.62, 1.86, kz), 0.017, kaide, -1.0, 6)
		for s: float in [-1.0, 1.0]:
			for q: float in [0.0, 0.62]:
				var z := kz - d * q
				u.putki([Vector3(s * 1.47, 0.52 if q == 0.0 else 1.30, z), Vector3(s * 1.47, 2.22, z), Vector3(s * 1.42, 2.30, z), Vector3(s * 1.18, 2.30, z), Vector3(s * 1.13, 2.22, z), Vector3(s * 1.13, 1.38, z)],
					0.021, kaide, 6, 1)
			for y: float in [0.46, 0.92]:  # astimet, alimmassa keltainen reuna
				_laatikko(u, Vector3(s * 1.32, y, kz - d * 0.30), Vector3(0.34, 0.035, 0.56), rm)
				_laatikko(u, Vector3(s * 1.49, y, kz - d * 0.30), Vector3(0.02, 0.05, 0.56), kelta)
			_laatikko(u, Vector3(s * 1.20, 0.90, kz - d * 0.56), Vector3(0.5, 0.94, 0.04), rm)
	# Kylkikaiteet kävelytasolla: pitkän konepellin vieressä ja lyhyen päässä.
	for s: float in [-1.0, 1.0]:
		for a: Array in [[-5.42, 1.52, [-4.10, -2.75, -1.32, 0.10]], [4.86, 5.66, []]]:
			var z0: float = a[0]
			var z1: float = a[1]
			u.putki([Vector3(s * 1.46, 1.38, z0), Vector3(s * 1.46, 2.33, z0), Vector3(s * 1.46, 2.41, z0 + 0.08), Vector3(s * 1.46, 2.41, z1 - 0.08), Vector3(s * 1.46, 2.33, z1), Vector3(s * 1.46, 1.38, z1)],
				0.021, kaide, 6, 1)
			u.tanko(Vector3(s * 1.46, 1.90, z0), Vector3(s * 1.46, 1.90, z1), 0.017, kaide, -1.0, 6)
			for z: float in a[2]:
				u.tanko(Vector3(s * 1.46, 1.38, z), Vector3(s * 1.46, 2.41, z), 0.018, kaide, -1.0, 6)
	return u.verkko()


# --- Vaunu ----------------------------------------------------------------------------------------------------------

## Vaunun poikkileikkaus: pystyt kyljet, joiden alareuna kääntyy sisään, ja puoliellipsin muotoinen katto. sisaan = kapenema
## sivuilta (pään pyöristys), lasku = katon madallus päässä.
static func _vaunun_leikkaus(z: float, sisaan: float, lasku: float) -> PackedVector3Array:
	var w := 1.55 - sisaan
	var o := PackedVector3Array([Vector3(-w + 0.06, 1.05, z), Vector3(w - 0.06, 1.05, z), Vector3(w, 1.14, z), Vector3(w, 2.0, z), Vector3(w, 3.34, z)])
	var h := 0.80 - lasku
	for k in 17:
		var a := PI * k / 16.0
		var c := cos(a)
		var s := sin(a)
		o.append(Vector3(signf(c) * pow(absf(c), 0.78) * w, 3.50 + h * pow(s, 0.86), z))
	o.append_array([Vector3(-w, 3.34, z), Vector3(-w, 2.0, z), Vector3(-w, 1.14, z)])
	return o


static func _vaunu(ln: float, ravintola: bool) -> ArrayMesh:
	var u := Muoto.new()
	var kori := B.shader_mat("res://shaders/juna_vaunu.gdshader", {"pituus": ln, "ravintola": ravintola, "valo": 0.45 if ravintola else 0.10})
	var rm := _runko_mat()
	var musta := _musta()
	var kaide := Vehicles._mat("juna_vaunukaide", Color(0.72, 0.72, 0.70), 0.6, 0.35)
	var katto := Vehicles._mat("juna_vaunukatto", Color(0.62, 0.62, 0.60), 0.0, 0.7)
	var ovi := Vehicles._mat("juna_paatyovi", Color(0.72, 0.72, 0.68), 0.0, 0.5)
	var paa := ln / 2.0 - 0.42  # korin pääty; palkeet ja puskimet ulottuvat pituuden mittaan
	var puoli := []
	for d: float in [0.0, 0.03, 0.09, 0.18, 0.30, 0.55, 0.95]:
		var k := clampf(1.0 - d / 0.30, 0.0, 1.0)
		var j := clampf(1.0 - d / 0.95, 0.0, 1.0)
		puoli.append([paa - d, 0.30 * (1.0 - sqrt(1.0 - k * k)), 0.42 * (1.0 - sqrt(1.0 - j * j))])
	var renkaat := []
	for q: Array in puoli:
		renkaat.append(_vaunun_leikkaus(-float(q[0]), q[1], q[2]))
	for i in range(puoli.size() - 1, -1, -1):
		renkaat.append(_vaunun_leikkaus(puoli[i][0], puoli[i][1], puoli[i][2]))
	u.loft(renkaat, kori, true, 40.0)

	for d: float in [-1.0, 1.0]:
		var z := d * paa
		# Palkeet: kolme kumikaarta sisäkkäin peräkkäin, välissä ovi.
		for k in 4:
			var pz := z + d * (0.04 + k * 0.115)
			var r := 0.075 if k < 3 else 0.055
			u.putki([Vector3(-0.60, 1.18, pz), Vector3(-0.66, 1.30, pz), Vector3(-0.66, 3.42, pz), Vector3(-0.58, 3.52, pz), Vector3(0.58, 3.52, pz), Vector3(0.66, 3.42, pz), Vector3(0.66, 1.30, pz),
				Vector3(0.60, 1.18, pz)], r, musta, 8, 1)
		_laatikko(u, Vector3(0, 1.16, z + d * 0.20), Vector3(1.16, 0.05, 0.42), rm)  # siltalevy
		_laatikko(u, Vector3(0, 2.32, z + d * 0.02), Vector3(1.20, 2.26, 0.03), ovi)
		_laatikko(u, Vector3(0, 2.62, z + d * 0.038), Vector3(0.34, 0.95, 0.012), Vehicles.glass(), 0.0)
		for x: float in [-0.35, 0.35]:
			_laatikko(u, Vector3(x, 2.28, z + d * 0.036), Vector3(0.012, 2.1, 0.008), musta)
		# Perävalot ja nurkkakahvat.
		for x: float in [-1.12, 1.12]:
			_lamppu(u, Vector3(x, 1.52, z + d * 0.01), d, 0.07, Vehicles._mat("juna_perävalo", Color(0.45, 0.02, 0.02), 0.0, 0.15), musta)
			u.putki([Vector3(x, 1.16, z), Vector3(x, 1.16, z + d * 0.07), Vector3(x, 1.38, z + d * 0.07), Vector3(x, 1.38, z)], 0.012, kaide, 5, 1)
		_laatikko(u, Vector3(0, 1.00, z - d * 0.04), Vector3(2.7, 0.34, 0.16), rm)
		_paa(u, z + d * 0.04, d, d * (ln / 2.0 - 0.01))
		# Ovien astimet ja tartuntakaiteet.
		var oz := d * (ln / 2.0 - 1.45)
		for s: float in [-1.0, 1.0]:
			for q: Array in [[0.42, 0.10], [0.74, 0.02]]:
				_laatikko(u, Vector3(s * (1.36 + float(q[1])), q[0], oz), Vector3(0.28, 0.035, 0.80), _teli_mat())
			for k: float in [-0.42, 0.42]:
				_laatikko(u, Vector3(s * 1.34, 0.74, oz + k), Vector3(0.30, 0.66, 0.03), rm)
			for k: float in [-0.50, 0.50]:
				u.putki([Vector3(s * 1.545, 1.98, oz + k), Vector3(s * 1.61, 1.98, oz + k), Vector3(s * 1.61, 1.22, oz + k), Vector3(s * 1.545, 1.22, oz + k)], 0.014, kaide, 6, 1)
			u.tanko(Vector3(s * 1.56, 2.02, oz + d * 0.30), Vector3(s * 1.60, 1.94, oz + d * 0.20), 0.014, kori, -1.0, 6)  # oven kahva (korin varjostin maalaa; ks. vaunun_ovi.gd)

	# Alusta: pitkittäispalkit, akku- ja laitekotelot, ilmasäiliöt.
	_laatikko(u, Vector3(0, 0.98, 0), Vector3(2.5, 0.16, ln - 1.2), rm)
	for s: float in [-1.0, 1.0]:
		_laatikko(u, Vector3(s * 1.30, 0.99, 0), Vector3(0.08, 0.16, ln - 6.0), rm)
		for k: Array in [[-4.6, 1.9, 0.52], [-1.9, 1.3, 0.44], [2.3, 2.4, 0.50], [4.9, 0.9, 0.38]]:
			_laatikko(u, Vector3(s * 1.05, 0.92 - float(k[2]) / 2.0, k[0]), Vector3(0.62, k[2], k[1]), rm, 0.02)
			_laatikko(u, Vector3(s * 1.366, 0.92 - float(k[2]) / 2.0, k[0]), Vector3(0.012, float(k[2]) * 0.7, float(k[1]) * 0.86), _teli_mat())
		u.sorvi(Vector3(s * 0.75, 0.68, -0.6), Vector3(0, 0, 1), [Vector2(0, 0), Vector2(0.14, 0.03), Vector2(0.18, 0.10), Vector2(0.18, 1.2), Vector2(0.14, 1.27), Vector2(0, 1.3)], _teli_mat(), 14)
	for z: float in [-(ln / 2.0 - 3.7), ln / 2.0 - 3.7]:
		_teli(u, z, 2.5, 0.46, false)

	# Katon tuulettimet.
	for k in 7:
		var z := (k - 3) * IKKUNAVALI * 1.5
		_laatikko(u, Vector3(0.0 if ravintola and k % 2 == 0 else 0.42, 4.255, z), Vector3(0.34, 0.09, 0.44), katto, 0.03)
	if ravintola:  # keittiön hormi ja ilmanottoluukku
		u.sorvi(Vector3(-0.35, 4.18, 6.6), Vector3.UP, [Vector2(0.10, 0), Vector2(0.10, 0.22), Vector2(0.17, 0.23), Vector2(0.17, 0.28), Vector2(0, 0.33)], katto, 14)
		_laatikko(u, Vector3(-0.35, 4.24, 8.2), Vector3(0.7, 0.12, 1.1), katto, 0.03)
	return u.verkko()
