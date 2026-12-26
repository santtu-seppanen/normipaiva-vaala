extends RefCounted
## Klaffipöydän tavarat 3D:nä (klaffipoyta.gd): lääkepakkaus, läpipainoliuska, minigrip-pussi, sokeripussi ja hiivapussi. Avaimet kuten
## reseptit.gd ("perv~2" = kahdesti jatkettu): jatkettu erä on aina minigrip-pussissa, jonka tarrassa on teho.
## Kehys: esine makaa pöydällä, pohja y = 0, teksti luettavissa +Z-puolelta. koko(avain) = mitat (x, korkeus, z). Kaikki ovat SYV-syviä (z), joten sama
## pinsettiote käy jokaiseen: peukalo etureunassa, etusormi takareunassa, käsi oikean pään yllä.

const B := preload("res://scripts/build.gd")
const S := preload("res://scripts/sisustus.gd")
const K := preload("res://scripts/kalusteet.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Reseptit := preload("res://scripts/reseptit.gd")

const RASIAT := {  # pohja, raita, raidan kohta z:ssa (0..1), raidan korkeus, tekstin väri
	"burana": [Color(0.92, 0.93, 0.96), Color(0.10, 0.27, 0.62), 0.22, 0.44, Color(0.96, 0.97, 1.0)],
	"panadol": [Color(0.95, 0.94, 0.93), Color(0.72, 0.09, 0.09), 0.72, 0.26, Color(0.12, 0.13, 0.17)],
	"panacod": [Color(0.93, 0.94, 0.92), Color(0.12, 0.42, 0.30), 0.18, 0.30, Color(0.95, 0.97, 0.95)],
	"tramal": [Color(0.94, 0.93, 0.89), Color(0.80, 0.52, 0.10), 0.78, 0.30, Color(0.14, 0.12, 0.10)],
}
const SYV := 0.044
const RASIA := Vector3(0.072, 0.020, SYV)
const LIUSKA := Vector3(0.068, 0.0065, SYV)
const PUSSI := Vector3(0.064, 0.0112, SYV)


static func koko(avain: String) -> Vector3:
	var b := Reseptit.base(avain)
	if Reseptit.tier(avain) > 0 or b == "perv":
		return PUSSI
	match b:
		"opiaatti":
			return LIUSKA
		"sokeri":
			return Vector3(0.064, 0.0275, SYV)
		"turbohiiva":
			return Vector3(0.070, 0.0128, SYV)
	return RASIA


## Tornin korkeus, kun samaa tavaraa on kpl päällekkäin.
static func kerros(avain: String) -> float:
	return koko(avain).y + 0.0004


static func tavara(avain: String) -> Node3D:
	var n := Node3D.new()
	n.name = avain.replace("~", "_")
	var b := Reseptit.base(avain)
	if Reseptit.tier(avain) > 0:
		_minigrip(n, b, "%d %%" % roundi(100.0 * pow(0.5, Reseptit.tier(avain))))
	elif b == "perv":
		_minigrip(n, b, "")
	elif b == "opiaatti":
		_liuska(n)
	elif b == "sokeri":
		_paperipussi(n)
	elif b == "turbohiiva":
		_hiivapussi(n)
	else:
		_rasia(n, b)
	return n


static func _painettu(c: Color, kiilto := 0.45) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = kiilto
	m.metallic_specular = 0.35
	return m


## Teksti pinnassa: korkeus m, leveys enintään lev.
static func _teksti(n: Node3D, t: String, pos: Vector3, h: float, lev: float, c: Color, rot := Vector3(-90, 0, 0), fontti := "virallinen") -> Label3D:
	var l := S.teksti(n, t, pos, 48, c, fontti)
	l.outline_size = 0
	l.pixel_size = h / 48.0
	l.rotation_degrees = rot
	var w := l.font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x * l.pixel_size
	if w > lev:
		l.pixel_size *= lev / w
	return l


static func _rasia(n: Node3D, b: String) -> void:
	var t: Array = RASIAT.get(b, RASIAT.panacod)
	var k := RASIA
	S.osa(n, S.pehmuste(k, 0.0011), Vector3(0, k.y / 2.0, 0), _painettu(t[0]))
	var z := (float(t[2]) - 0.5) * k.z
	var h: float = float(t[3]) * k.z
	var raita := _painettu(t[1], 0.4)
	S.laatikko(n, Vector3(k.x - 0.0016, 0.0002, h), Vector3(0, k.y + 0.00005, clampf(z, -k.z / 2.0 + h / 2.0 + 0.0008, k.z / 2.0 - h / 2.0 - 0.0008)), raita)
	S.laatikko(n, Vector3(k.x - 0.0016, k.y * 0.34, 0.0002), Vector3(0, k.y * 0.32, k.z / 2.0 + 0.00005), raita)
	var raidassa := b in ["burana", "panacod"]
	var tz := clampf(z, -k.z / 2.0 + h / 2.0, k.z / 2.0 - h / 2.0) if raidassa else -k.z * 0.16
	_teksti(n, str(Reseptit.NAMES.get(b, b)).to_upper(), Vector3(0, k.y + 0.0004, tz), 0.0125, k.x * 0.84, t[4], Vector3(-90, 0, 0), "lihava")
	_teksti(n, "20 tablettia", Vector3(-k.x * 0.16, k.y + 0.0004, k.z * 0.17 if raidassa else k.z * 0.03), 0.0062, k.x * 0.5, Color(0.25, 0.26, 0.30))
	_teksti(n, str(Reseptit.NAMES.get(b, b)).to_upper(), Vector3(0, k.y * 0.72, k.z / 2.0 + 0.0004), 0.0070, k.x * 0.7, Color(0.16, 0.17, 0.2), Vector3.ZERO, "lihava")
	# Päätyläpän sauma ja viivakoodi kyljessä
	var viiva := _painettu(Color(0.10, 0.10, 0.12), 0.6)
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.0002, 0.0004, k.z * 0.9), Vector3(sx * (k.x / 2.0 + 0.00004), k.y * 0.82, 0), _painettu((t[0] as Color).darkened(0.35), 0.7))
	for i in 11:
		S.laatikko(n, Vector3(0.0003 + 0.0003 * ((i * 7) % 3), 0.0002, 0.0072), Vector3(k.x * 0.24 + i * 0.0013, k.y + 0.0001, k.z * 0.22 if raidassa else k.z * 0.03), viiva)


## Läpipainoliuska: alumiinifolio, kaksi riviä kuplia ja valkoiset tabletit, reunassa rei'itys.
static func _liuska(n: Node3D) -> void:
	var k := LIUSKA
	var folio: StandardMaterial3D = K.rosteri(Color(0.74, 0.76, 0.79)).duplicate()  # K:n materiaalit ovat yhteisiä
	folio.roughness = 0.50
	S.osa(n, S.pehmuste(Vector3(k.x, 0.0010, k.z), 0.0005), Vector3(0, 0.0007, 0), folio)
	var tabletti := _painettu(Color(0.93, 0.93, 0.90), 0.6)
	var kupla := K.lasi(Color(0.92, 0.95, 0.98), 0.22)
	for i in 8:
		var p := Vector3((i / 2 - 1.5) * k.x * 0.235, 0.0013, (-0.5 + i % 2) * k.z * 0.47)
		S.osa(n, B.cyl(0.0040, 0.0040, 0.0022, 20), p + Vector3(0, 0.0013, 0), tabletti)
		S.osa(n, _kupu(0.0062, 0.0040), p, kupla)
		S.osa(n, _rengas(0.0061, 0.0070, 0.0005), p + Vector3(0, 0.0001, 0), folio)
	for i in 13:
		S.laatikko(n, Vector3(0.0004, 0.0002, 0.0016), Vector3(0, 0.0013, (i - 6) * 0.0034), _painettu(Color(0.42, 0.44, 0.48)))


static func _rengas(r0: float, r1: float, t: float) -> Mesh:
	var m := TorusMesh.new()
	m.inner_radius = r0
	m.outer_radius = r1
	m.rings = 20
	m.ring_segments = 6
	return m


## Minigrip-pussi: ohut muovi, punainen vetosulku, sisällä muutama särmikäs kide; jatketussa vaalea jauhe ja tarra.
static func _minigrip(n: Node3D, b: String, teho: String) -> void:
	var k := PUSSI
	var muovi: StandardMaterial3D = K.lasi(Color(0.90, 0.95, 0.97), 0.26).duplicate()
	muovi.roughness = 0.24
	muovi.metallic = 0.0
	muovi.metallic_specular = 0.05  # päällekkäisten muovipintojen auringonheijastukset summautuvat: enempi palaa puhki
	var ohut: StandardMaterial3D = muovi.duplicate()
	ohut.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	S.osa(n, S.pehmuste(Vector3(k.x, 0.0095, k.z * 0.80), 0.0045), Vector3(0, 0.0050, k.z * 0.10), muovi)
	S.osa(n, S.pehmuste(Vector3(k.x, 0.0014, k.z * 0.98), 0.0006), Vector3(0, 0.0012, 0), ohut)
	for i in 2:
		S.laatikko(n, Vector3(k.x * 0.985, 0.0012, 0.0010), Vector3(0, 0.0026, -k.z * (0.355 + 0.05 * i)), _painettu(Color(0.74, 0.12, 0.14), 0.3))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + b.hash() % 97
	if teho == "":
		var kide := StandardMaterial3D.new()
		kide.albedo_color = Color(0.62, 0.84, 0.94)
		kide.roughness = 0.12
		kide.metallic_specular = 0.8
		for i in 9:
			var q := S.osa(n, _kide(rng.randf_range(0.0030, 0.0052)), Vector3(rng.randf_range(-0.38, 0.38) * k.x, 0.0052, rng.randf_range(-0.12, 0.36) * k.z), kide)
			q.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
	else:
		var jauhe := _painettu(Color(0.90, 0.89, 0.86) if b == "opiaatti" else Color(0.84, 0.90, 0.93), 0.95)
		for i in 7:
			var m := S.osa(n, B.sphere(rng.randf_range(0.0075, 0.0105), 14), Vector3(rng.randf_range(-0.30, 0.30) * k.x, 0.0044, rng.randf_range(-0.02, 0.28) * k.z), jauhe)
			m.scale.y = 0.34
		# Tarra kynällä kirjoitettuna
		S.osa(n, S.pehmuste(Vector3(0.036, 0.0006, 0.020), 0.0002), Vector3(0, 0.0101, k.z * 0.12), _painettu(Color(0.95, 0.90, 0.66), 0.85))
		_teksti(n, teho, Vector3(0, 0.0107, k.z * 0.12), 0.0145, 0.032, Color(0.10, 0.13, 0.42), Vector3(-90, 3, 0), "kasin")


## Matala kupu ylöspäin (läpipainon kupla).
static func _kupu(r: float, h: float) -> Mesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = h
	m.is_hemisphere = true
	m.radial_segments = 18
	m.rings = 6
	return m


static func _kide(r: float) -> Mesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.6
	m.radial_segments = 5
	m.rings = 1
	return m


## Pieni sokeripussi: kohokas paperipussi, taitettu suu vasemmalla ja punainen vyöte koko pussin ympäri.
static func _paperipussi(n: Node3D) -> void:
	var k := koko("sokeri")
	var paperi := _painettu(Color(0.93, 0.90, 0.81), 0.9)
	S.osa(n, S.pehmuste(Vector3(k.x * 0.90, k.y - 0.001, k.z), 0.0075), Vector3(k.x * 0.05, k.y / 2.0 - 0.0005, 0), paperi)
	S.osa(n, S.pehmuste(Vector3(0.012, 0.007, k.z * 0.95), 0.002), Vector3(-k.x * 0.42, k.y * 0.55, 0), paperi, Vector3(0, 0, 14))
	S.osa(n, S.pehmuste(Vector3(k.x * 0.62, k.y, k.z * 1.012), 0.0075), Vector3(k.x * 0.07, k.y / 2.0, 0), _painettu(Color(0.76, 0.20, 0.15), 0.6))
	_teksti(n, "SOKERI", Vector3(k.x * 0.07, k.y + 0.0006, -k.z * 0.07), 0.0135, k.x * 0.50, Color(0.98, 0.95, 0.86), Vector3(-90, 0, 0), "lihava")
	_teksti(n, "hieno", Vector3(k.x * 0.07, k.y + 0.0006, k.z * 0.16), 0.0085, k.x * 0.4, Color(0.98, 0.95, 0.86))


## Hiivapussi: foliolaminaatti, poimutetut päätysaumat ja tumma etiketti.
static func _hiivapussi(n: Node3D) -> void:
	var k := koko("turbohiiva")
	var folio := _painettu(Color(0.76, 0.56, 0.17), 0.30)
	folio.metallic = 0.45
	S.osa(n, S.pehmuste(Vector3(k.x * 0.84, k.y, k.z * 0.98), 0.0056), Vector3(0, k.y / 2.0, 0), folio)
	for sx: float in [-1.0, 1.0]:
		S.osa(n, S.pehmuste(Vector3(0.011, 0.0016, k.z), 0.0006), Vector3(sx * k.x * 0.42, k.y * 0.42, 0), folio)
		for i in 3:
			S.laatikko(n, Vector3(0.0007, 0.0004, k.z * 0.98), Vector3(sx * (k.x * 0.435 + i * 0.0017), k.y * 0.42 + 0.0010, 0), _painettu(Color(0.52, 0.37, 0.10), 0.4))
	S.osa(n, S.pehmuste(Vector3(k.x * 0.70, 0.0008, k.z * 0.66), 0.0003), Vector3(0, k.y + 0.0002, 0), _painettu(Color(0.09, 0.17, 0.11), 0.5))
	_teksti(n, "TURBO", Vector3(0, k.y + 0.0009, -k.z * 0.12), 0.0150, k.x * 0.62, Color(0.97, 0.84, 0.30), Vector3(-90, 0, 0), "lihava")
	_teksti(n, "HIIVA", Vector3(0, k.y + 0.0009, k.z * 0.14), 0.0125, k.x * 0.56, Color(0.96, 0.95, 0.88), Vector3(-90, 0, 0), "lihava")
