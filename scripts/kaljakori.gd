extends RefCounted
## 24 pullon muovinen kaljakori (0,40 × 0,27 × 0,30 m, pitkä sivu X, origo pohjan keskellä): kaksoisseinä pyöristetyin kulmin,
## kahva-aukot joka sivulla, painettu teksti ja 24 ruskeaa pulloa korkkeineen. Käyttö: mopon tarakka (mopo_malli.gd, o.kori) ja
## temppujen korit (rikos/temput.gd _t5_kori). Verkko välimuistissa, väri pinnan materiaalina. Kuvatesti: mopo_kuvat.

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Lukko := preload("res://scripts/lukko.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Vehicles := preload("res://scripts/vehicles.gd")

const KOKO := Vector3(0.40, 0.27, 0.30)
const PUNAINEN := Color(0.62, 0.05, 0.05)
const SEINA := 0.009
const AUKKO_Y := Vector2(0.158, 0.222)  # kahva-aukon ala- ja yläreuna

static var _verkot := {}


static func rakenna(parent: Node3D, vari := PUNAINEN, teksti := "KARHU") -> MeshInstance3D:
	var m: ArrayMesh = Lukko.hae(_verkot, "kori")
	if m == null:
		m = _laske()
		Lukko.aseta(_verkot, "kori", m)
	var mi := MeshInstance3D.new()
	mi.name = "Kaljakori"
	mi.mesh = m
	mi.visibility_range_end = 250.0
	var muovi := _muovi(PUNAINEN)
	for i in m.get_surface_count():
		if m.surface_get_material(i) == muovi:
			mi.set_surface_override_material(i, _muovi(vari))
	parent.add_child(mi)
	for s: float in [-1.0, 1.0]:  # painettu teksti pitkillä sivuilla
		var l := Label3D.new()
		l.text = teksti
		l.font = Kyltit.fontti("lihava")
		l.font_size = 72
		l.pixel_size = minf(0.00095, 0.285 / l.font.get_string_size(teksti, HORIZONTAL_ALIGNMENT_LEFT, -1, 72).x)  # kehyksen (0,31 m) sisään
		l.modulate = Color(0.95, 0.88, 0.62)
		l.outline_size = 0
		l.position = Vector3(0, 0.092, s * (KOKO.z * 0.5 + 0.0012))
		l.rotation.y = 0.0 if s > 0.0 else PI
		l.double_sided = false
		l.visibility_range_end = 40.0
		mi.add_child(l)
	return mi


static func _muovi(c: Color) -> StandardMaterial3D:
	return Vehicles._mat("kori_muovi" + c.to_html(), c, 0.0, 0.42)


## Pyöristetty suorakaide korkeudella y, sisennys d ulkomitoista.
static func _rengas(d: float, y: float, r := 0.022) -> PackedVector3Array:
	var a := KOKO.x * 0.5 - d
	var b := KOKO.z * 0.5 - d
	var q := PackedVector3Array()
	for p: Vector2 in Muoto.pyorista([Vector2(-a, -b), Vector2(a, -b), Vector2(a, b), Vector2(-a, b)], maxf(r - d, 0.006), 5):
		q.append(Vector3(p.x, y, p.y))
	return q


static func _laske() -> ArrayMesh:
	var u := Muoto.new()
	var muovi := _muovi(PUNAINEN)
	var h := KOKO.y
	# Alaosa: pinoamisjalka, reunalista, kylki aukon alareunaan ja sisäpinta takaisin pohjalle.
	u.loft([_rengas(0.03, 0.0), _rengas(0.01, 0.0), _rengas(0.008, 0.002), _rengas(0.007, 0.018), _rengas(0.0, 0.022), _rengas(0.0, 0.034), _rengas(0.0035, 0.038), _rengas(0.0035, 0.144),
		_rengas(0.0, 0.148), _rengas(0.0, AUKKO_Y.x - 0.002), _rengas(0.002, AUKKO_Y.x), _rengas(SEINA, AUKKO_Y.x), _rengas(SEINA + 0.001, AUKKO_Y.x - 0.003), _rengas(SEINA + 0.001, 0.012)], muovi, false, 40.0)
	u.kansi(_rengas(SEINA, 0.012), Vector3.UP, Vehicles._mat("kori_pohja", Color(0.05, 0.03, 0.03), 0.0, 0.9))
	u.kansi(_rengas(0.03, 0.0), Vector3.DOWN, muovi)
	# Yläkehys: tartuntareuna, ulkoneva huuli ja pyöreä yläreuna.
	u.loft([_rengas(SEINA, AUKKO_Y.y), _rengas(0.002, AUKKO_Y.y), _rengas(0.0, AUKKO_Y.y + 0.002), _rengas(0.0, h - 0.016), _rengas(-0.0025, h - 0.013), _rengas(-0.0025, h - 0.003), _rengas(0.0, h), _rengas(SEINA - 0.002, h),
		_rengas(SEINA, h - 0.002), _rengas(SEINA, AUKKO_Y.y)], muovi, false, 40.0)
	# Kulmat aukkojen välissä: L:n muotoiset pylväät pyöristetyn kulman ympäri.
	var ulko := _rengas(0.0, 0.0)
	var sisa := _rengas(SEINA, 0.0)
	for k in 4:
		var sx := -1.0 if k in [0, 3] else 1.0
		var sz := -1.0 if k < 2 else 1.0
		var ul := [Vector3(sx * 0.075, 0, sz * KOKO.z * 0.5)]
		var si := [Vector3(sx * 0.075, 0, sz * (KOKO.z * 0.5 - SEINA))]
		var ku := []
		var ks := []
		for i in ulko.size():
			if ulko[i].x * sx > 0.0 and ulko[i].z * sz > 0.0:
				ku.append(ulko[i])
				ks.append(sisa[i])
		if absf((ku[0] as Vector3).z) < absf((ku[-1] as Vector3).z):  # lyhyeltä sivulta pitkälle: käännetään alkamaan pitkältä sivulta
			ku.reverse()
			ks.reverse()
		ul.append_array(ku)
		si.append_array(ks)
		ul.append(Vector3(sx * KOKO.x * 0.5, 0, sz * 0.058))
		si.append(Vector3(sx * (KOKO.x * 0.5 - SEINA), 0, sz * 0.058))
		si.reverse()
		var piiri := PackedVector3Array(ul + si)
		var ylos := PackedVector3Array()
		var alas := PackedVector3Array()
		for p in piiri:
			alas.append(p + Vector3(0, AUKKO_Y.x - 0.003, 0))
			ylos.append(p + Vector3(0, AUKKO_Y.y + 0.003, 0))
		u.loft([alas, ylos], muovi, false, 40.0)
	# Painettu kehys tekstin ympärille ja lokerikon väliseinien yläreunat.
	var painatus := Vehicles._mat("kori_painatus", Color(0.95, 0.88, 0.62), 0.0, 0.6)
	for s: float in [-1.0, 1.0]:
		var kehys := []
		for p: Vector2 in Muoto.pyorista([Vector2(-0.155, 0.05), Vector2(0.155, 0.05), Vector2(0.155, 0.134), Vector2(-0.155, 0.134)], 0.014, 4):
			kehys.append(Vector3(p.x, p.y, s * (KOKO.z * 0.5 - 0.0034)))
		u.putki(kehys, 0.0013, painatus, 4, 1, true)
	var lx := (KOKO.x - 2.0 * SEINA) / 6.0
	var lz := (KOKO.z - 2.0 * SEINA) / 4.0
	var tumma := Vehicles._mat("kori_lokero", Color(0.3, 0.03, 0.03), 0.0, 0.6)
	for i in range(1, 6):
		u.tanko(Vector3((i - 3) * lx, 0.128, -KOKO.z * 0.5 + SEINA), Vector3((i - 3) * lx, 0.128, KOKO.z * 0.5 - SEINA), 0.0022, tumma, -1.0, 6)
	for i in range(1, 4):
		u.tanko(Vector3(-KOKO.x * 0.5 + SEINA, 0.128, (i - 2) * lz), Vector3(KOKO.x * 0.5 - SEINA, 0.128, (i - 2) * lz), 0.0022, tumma, -1.0, 6)
	# Pullot: 0,33 l ruskeaa lasia, kaulaetiketti ja kruununkorkki.
	var lasi := Vehicles._mat("kori_pullo", Color(0.17, 0.07, 0.015), 0.1, 0.1)
	var etiketti := Vehicles._mat("kori_etiketti", Color(0.86, 0.79, 0.56), 0.0, 0.6)
	var korkki := Vehicles._mat("kori_korkki", Color(0.8, 0.64, 0.2), 0.55, 0.35)
	for i in 6:
		for j in 4:
			var p := Vector3((i - 2.5) * lx, 0.013, (j - 1.5) * lz)
			u.sorvi(p, Vector3.UP, [Vector2(0.029, 0.0), Vector2(0.0302, 0.004), Vector2(0.0302, 0.128), Vector2(0.027, 0.145), Vector2(0.0185, 0.163), Vector2(0.0145, 0.178), Vector2(0.0133, 0.214)], lasi, 10)
			u.sorvi(p, Vector3.UP, [Vector2(0.0163, 0.1715), Vector2(0.0148, 0.18), Vector2(0.0142, 0.195)], etiketti, 10)
			u.sorvi(p, Vector3.UP, [Vector2(0.0133, 0.211), Vector2(0.0158, 0.211), Vector2(0.0156, 0.214), Vector2(0.0138, 0.2175), Vector2(0.0, 0.2182)], korkki, 12)
	return u.verkko()


## Kiinnityshihnat mopon tarakalle: kaksi kuminauhaa korin yli, koukut tarakan sivuputkissa (x ±tuki, y alas).
static func hihnat(kori: Node3D, tuki: float, alas: float) -> void:
	var avain := "hihnat/%.3f/%.3f" % [tuki, alas]
	var m: ArrayMesh = Lukko.hae(_verkot, avain)
	if m == null:
		var u := Muoto.new()
		var kumi := Vehicles._mat("kori_kumi", Color(0.05, 0.05, 0.055), 0.0, 0.7)
		var kromi := Vehicles._mat("mopo_kromi", Color(0.84, 0.85, 0.87), 0.5, 0.22)
		var a := KOKO.x * 0.5 + 0.004
		for z: float in [-0.095, 0.095]:
			var pts := []
			for sx: float in [-1.0, 1.0]:
				var puoli := [Vector3(sx * (tuki + 0.013), alas - 0.003, z), Vector3(sx * (a - 0.012), alas - 0.002, z), Vector3(sx * (a + 0.001), 0.012, z), Vector3(sx * (a + 0.001), 0.06, z), Vector3(sx * (a + 0.001), KOKO.y * 0.6, z), Vector3(sx * (a + 0.001), KOKO.y - 0.01, z),
					Vector3(sx * (a - 0.006), KOKO.y + 0.004, z), Vector3(sx * (a - 0.05), KOKO.y + 0.001, z)]
				if sx > 0.0:
					puoli.reverse()
				pts += puoli
				u.putki([Vector3(sx * (tuki + 0.024), alas - 0.003, z), Vector3(sx * (tuki + 0.012), alas - 0.005, z), Vector3(sx * tuki, alas - 0.0105, z), Vector3(sx * (tuki - 0.011), alas - 0.003, z), Vector3(sx * (tuki - 0.011), alas + 0.004, z)], 0.0024, kromi, 6, 3)
			u.putki(pts, 0.0042, kumi, 7, 3)
		m = u.verkko()
		Lukko.aseta(_verkot, avain, m)
	var mi := MeshInstance3D.new()
	mi.name = "Hihnat"
	mi.mesh = m
	mi.visibility_range_end = 120.0
	kori.add_child(mi)
