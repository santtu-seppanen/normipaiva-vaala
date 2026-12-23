extends RefCounted
## Mopojen mallit (mopo.gd build_model kutsuu): "pappa" = 70-luvun Pappa-Tunturin tyylinen (levyrunko, harmaat suojukset,
## tavarateline), "sportti" = putkirunkoinen sporttimopo (kromiset lokasuojat, pitkä tankki ja penkki, jousi-iskarit) ja
## "krossi" = maastomopo (korkea muovilokari, nappularenkaat, maski). Esikuvat Wikimedia Commons, luokka Tunturi mopeds.
## Keula on -Z. Kaikilla samat mitat, joihin ajoasento, keulintatemppu ja tavarateline nojaavat: pyörien akselit
## (0; 0,3; -0,58) ja (0; 0,3; 0,6), säde 0,3, kahvat (±0,25…0,35; 1,08; -0,46), penkin pinta 0,89 ja tapit y 0,213.
## Verkot lasketaan kerran tyyliä kohden; maali vaihdetaan pinnan materiaalina.

const B := preload("res://scripts/build.gd")
const Lukko := preload("res://scripts/lukko.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Kaljakori := preload("res://scripts/kaljakori.gd")
const Vehicles := preload("res://scripts/vehicles.gd")

const PUNAINEN := Color(0.72, 0.08, 0.06)
const ETU := Vector3(0, 0.3, -0.58)
const TAKA := Vector3(0, 0.3, 0.6)
const KAHVA := Vector3(0.35, 1.08, -0.46)  # kahvan pää
const OTE := Vector3(0.297, 1.08, -0.46)  # kahvan keskikohta (akseli X), johon käsi tarttuu (mopo.gd tartu)
const OTE_R := 0.0178  # kahvan säde
const KORI := Vector3(0, 0.836, 0.672)  # kaljakorin pohja tarakan kannella, pitkä sivu poikittain
const TAPPI_Y := 0.213  # jalkatapin keskikohta
const TAPPI_Z := -0.13
const OHJAUS := Vector3(0, 0.96851, 0.24905)  # ohjausakselin suunta (haarukan kallistus 14,4°)
const KEULA := Vector3(0, 0.9, -0.4037)  # ohjausakselin piste emäputkessa: solmun Keula paikka
const PARKKI := 0.4  # rad: seisontatuella etupää on kääntynyt vasemmalle
const NAKYY := 400.0  # m: kauempaa mopoa ei piirretä

static var _verkot := {}  # tyyli -> {osa: ArrayMesh}


static func _m(nimi: String) -> StandardMaterial3D:
	match nimi:
		"kromi": return Vehicles._mat("mopo_kromi", Color(0.84, 0.85, 0.87), 0.5, 0.22)
		"alu": return Vehicles._mat("mopo_alu", Color(0.6, 0.61, 0.62), 0.35, 0.45)
		"harmaa": return Vehicles._mat("mopo_harmaa", Color(0.8, 0.8, 0.77), 0.0, 0.42)
		"musta": return Vehicles._mat("mopo_musta", Color(0.055, 0.055, 0.06), 0.1, 0.42)
		"penkki": return Vehicles._mat("mopo_penkki", Color(0.05, 0.05, 0.055), 0.0, 0.55)
		"kumi": return Vehicles._mat("mopo_kumi", Color(0.045, 0.045, 0.045), 0.0, 0.9)
		"raita": return Vehicles._mat("mopo_raita", Color(0.78, 0.08, 0.06), 0.0, 0.4)
		"valko": return Vehicles._mat("mopo_valko", Color(0.93, 0.93, 0.9), 0.0, 0.4)
		"lasi": return Vehicles._mat("mopo_lasi", Color(0.86, 0.88, 0.84), 0.12, 0.06)
		"puna": return Vehicles.lamp(Color(0.75, 0.04, 0.03))
		"oranssi": return Vehicles.lamp(Color(0.95, 0.42, 0.04))
		"peili": return Vehicles._mat("mopo_peili", Color(0.62, 0.7, 0.78), 0.3, 0.12)
	return Vehicles._mat("mopo_maali", PUNAINEN, 0.35, 0.3)  # vaihdetaan rakennettaessa


## Mopo solmun parent alle; palauttaa pyörien kääntöpisteet [etu, taka].
## o: tuki = seisontatuki alhaalla (parkissa), peilit (oletus true), kilpi = rekisteriteksti ("" = ei kilpeä), kori = kaljakori
## hihnoilla papan tarakalla (solmu Kaljakori).
static func rakenna(parent: Node3D, tyyli := "pappa", vari := PUNAINEN, o := {}) -> Array[Node3D]:
	var v: Dictionary = Lukko.hae(_verkot, tyyli) if Lukko.on(_verkot, tyyli) else {}
	if v.is_empty():
		v = _laske(tyyli)
		Lukko.aseta(_verkot, tyyli, v)
	var pyorat: Array[Node3D] = []
	# Kääntyvä etupää: haarukka, lokasuoja, lyhty, tanko, kahvat, peilit ja etupyörä. Verkot ovat mopon kehyksessä.
	var keula := Node3D.new()
	keula.name = "Keula"
	keula.position = KEULA
	parent.add_child(keula)
	for k in 2:
		var p := Node3D.new()
		p.name = "Etupyora" if k == 0 else "Takapyora"
		p.position = ETU - KEULA if k == 0 else TAKA
		(keula if k == 0 else parent).add_child(p)
		_osa(p, "Pyora", v.etupyora if k == 0 else v.takapyora, vari)
		pyorat.append(p)
	_osa(parent, "Runko", v.runko, vari)
	_osa(parent, "Tankki", v.tankki, vari)
	# Pehmeät osat (Asento.solids ohittaa): pehmuste painuu istujan alla, ja sormet kiertyvät kumikahvojen ympäri.
	_osa(parent, "Penkki", v.penkki, vari).set_meta("pehmea", true)
	var etupaa := [_osa(keula, "Haarukka", v.etupaa, vari), _osa(keula, "Kahvat", v.kahvat, vari)]
	etupaa[1].set_meta("pehmea", true)
	if o.get("peilit", true) and v.has("peili_l"):
		for lr: String in ["l", "r"]:
			etupaa.append(_osa(keula, "Peili" + lr.to_upper(), v["peili_" + lr], vari))
			_osa(etupaa[-1], "Varsi", v["varsi_" + lr], vari)
	for osa: Node3D in etupaa:
		osa.position = -KEULA
	if o.get("tuki", false):
		_osa(parent, "Tuki", v.tuki, vari)
		kaanna(parent, PARKKI)
	if o.get("kori", false):
		var kori := Kaljakori.rakenna(parent)
		kori.position = KORI
		Kaljakori.hihnat(kori, 0.142, 0.827 - KORI.y)
	var kilpi: String = o.get("kilpi", "V12")
	if kilpi != "":
		var pohja := _osa(parent, "Kilpi", v.kilpi, vari)
		pohja.transform = v.kilpi_tf
		var l := Label3D.new()
		l.text = kilpi
		l.font = B.sys_font(["DejaVu Sans Condensed", "Arial Narrow", "Liberation Sans Narrow", "Arial"], 700)
		l.font_size = 64
		l.pixel_size = 0.0009
		l.modulate = Color(0.05, 0.05, 0.05)
		l.outline_size = 0
		l.position = Vector3(0, 0, 0.0045)
		l.double_sided = false
		l.visibility_range_end = 40.0
		pohja.add_child(l)
	return pyorat


## Etupään kulma (rad, + = vasemmalle) mopolle, jonka rakenna teki solmun parent alle.
static func kaanna(parent: Node3D, kulma: float) -> void:
	var k := parent.get_node("Keula") as Node3D
	k.basis = Basis(OHJAUS, kulma)
	k.set_meta("kulma", kulma)


## Etupään asento mopon kehyksessä: kohta, joka tangon ollessa suorassa on p, on nyt etupaa(parent) * p.
static func etupaa(parent: Node3D) -> Transform3D:
	var k := parent.get_node_or_null("Keula") as Node3D
	return k.transform * Transform3D(Basis(), -KEULA) if k != null else Transform3D()


## kaanna-funktiolla viimeksi asetettu kulma (0, jos solmussa ei ole mopoa).
static func kulma(parent: Node3D) -> float:
	var k := parent.get_node_or_null("Keula") as Node3D
	return float(k.get_meta("kulma", 0.0)) if k != null else 0.0


static func _osa(parent: Node3D, nimi: String, m: ArrayMesh, vari: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nimi
	mi.mesh = m
	mi.visibility_range_end = NAKYY
	var maali := _m("maali")
	for i in m.get_surface_count():
		if m.surface_get_material(i) == maali:
			mi.set_surface_override_material(i, _maali(vari))
	parent.add_child(mi)
	return mi


static func _maali(vari: Color) -> StandardMaterial3D:
	return Vehicles._mat("mopomaali" + vari.to_html(), vari, 0.25, 0.28)


static func _laske(tyyli: String) -> Dictionary:
	match tyyli:
		"sportti": return _sportti()
		"krossi": return _krossi()
	return _pappa()


# --- Yhteiset osat --------------------------------------------------------------------------------------------------

static func _pyora(etu: bool, leveys: float, nappulat: int, vanne: String) -> ArrayMesh:
	var u := Muoto.new()
	u.pyora(0.3, leveys, {"kumi": _m("kumi"), "vanne": _m(vanne), "pinna": _m("kromi"), "napa": _m("alu")},
		{"pinnoja": 36, "napa_r": 0.052, "napa_l": 0.034, "nappulat": nappulat, "pinna_r": 0.0013})
	# Rumpujarru: jarrukilpi navan oikealla puolella; takapyörässä hammasratas vasemmalla.
	u.sorvi(Vector3(0.036, 0, 0), Vector3.RIGHT, [Vector2(0, 0), Vector2(0.056, 0), Vector2(0.058, 0.006), Vector2(0.05, 0.013), Vector2(0.02, 0.016), Vector2(0, 0.016)],
		_m("alu"), 24)
	if not etu:
		u.sorvi(Vector3(-0.056, 0, 0), Vector3.RIGHT, [Vector2(0.052, 0), Vector2(0.074, 0), Vector2(0.074, 0.004), Vector2(0.052, 0.004), Vector2(0.052, 0)], _m("musta"), 28)
		for i in 5:
			var a := TAU * i / 5.0
			u.tanko(Vector3(-0.054, cos(a) * 0.03, sin(a) * 0.03), Vector3(-0.054, cos(a) * 0.057, sin(a) * 0.057), 0.006, _m("musta"))
	return u.verkko()


## Ohjaustanko: kiinnikkeestä (stem) ylös ja kahvoille, kytkin- ja jarruvipu, vaijerit alas. Kahvat omana verkkonaan.
static func _tanko(u: Muoto, stem: Vector3, poikkitanko: bool) -> ArrayMesh:
	var kromi := _m("kromi")
	var s := stem
	var pts := [Vector3(-0.33, 1.08, -0.46), Vector3(-0.23, 1.08, -0.46), Vector3(-0.165, 1.082, -0.468)]
	pts += [Vector3(-0.1, lerpf(s.y, 1.082, 0.45), lerpf(s.z, -0.468, 0.6)), Vector3(-0.045, s.y + 0.004, s.z - 0.004), Vector3(0.045, s.y + 0.004, s.z - 0.004),
		Vector3(0.1, lerpf(s.y, 1.082, 0.45), lerpf(s.z, -0.468, 0.6))]
	pts += [Vector3(0.165, 1.082, -0.468), Vector3(0.23, 1.08, -0.46), Vector3(0.33, 1.08, -0.46)]
	u.putki(pts, 0.0112, kromi, 10, 5)
	if poikkitanko:
		u.tanko(Vector3(-0.135, 1.066, -0.462), Vector3(0.135, 1.066, -0.462), 0.007, kromi)
	for sx: float in [-1.0, 1.0]:
		# Vivun kiinnike ja vipu kahvan edessä, päässä nuppi.
		u.sorvi(Vector3(sx * 0.215, 1.08, -0.46), Vector3(sx, 0, 0), [Vector2(0, 0), Vector2(0.017, 0), Vector2(0.017, 0.022), Vector2(0, 0.022)], _m("alu"), 12)
		u.putki([Vector3(sx * 0.225, 1.078, -0.478), Vector3(sx * 0.25, 1.074, -0.507), Vector3(sx * 0.3, 1.068, -0.52), Vector3(sx * 0.345, 1.064, -0.514)], 0.0045, _m("alu"), 6, 3)
		u.sorvi(Vector3(sx * 0.341, 1.064, -0.514), Vector3(sx, 0, 0), [Vector2(0, 0), Vector2(0.007, 0.002), Vector2(0.008, 0.007), Vector2(0.005, 0.013), Vector2(0, 0.014)], _m("alu"), 8)
		u.putki([Vector3(sx * 0.222, 1.074, -0.482), Vector3(sx * 0.16, 1.07, -0.545), Vector3(sx * 0.08, 1.0, -0.545), Vector3(sx * 0.045, 0.9, -0.44)], 0.0035, _m("musta"), 5, 4)
	var k := Muoto.new()
	for sx: float in [-1.0, 1.0]:
		var prof := [Vector2(0, 0), Vector2(0.021, 0), Vector2(0.021, 0.005)]
		for i in 9:
			var x := 0.007 + i * 0.0098
			prof += [Vector2(0.0165, x), Vector2(0.0185, x + 0.0025), Vector2(0.0185, x + 0.0055), Vector2(0.0165, x + 0.008)]
		prof += [Vector2(0.0195, 0.097), Vector2(0.0195, 0.104), Vector2(0.012, 0.11), Vector2(0, 0.11)]
		k.sorvi(Vector3(sx * 0.24, 1.08, -0.46), Vector3(sx, 0, 0), prof, _m("kumi"), 12)
	return k.verkko()


## Peilin varsi ja lasi ovat omat verkkonsa (käsi on varren vieressä: läpimenotarkistus tarvitsee tiiviit osat).
static func _peilin_varsi(sx: float) -> ArrayMesh:
	var u := Muoto.new()
	u.putki([Vector3(sx * 0.205, 1.085, -0.462), Vector3(sx * 0.215, 1.135, -0.47), Vector3(sx * 0.25, 1.2, -0.482), Vector3(sx * 0.27, 1.238, -0.489)], 0.0045, _m("kromi"), 6, 4)
	return u.verkko()


static func _peili(sx: float) -> ArrayMesh:
	var u := Muoto.new()
	var c := Vector3(sx * 0.276, 1.272, -0.494)
	u.sorvi(c, Vector3(0, 0.05, -1), [Vector2(0.04, 0), Vector2(0.044, 0.003), Vector2(0.043, 0.009), Vector2(0.032, 0.018), Vector2(0.011, 0.023), Vector2(0, 0.024)], _m("kromi"), 24)
	u.sorvi(c, Vector3(0, -0.05, 1), [Vector2(0.04, 0), Vector2(0.026, 0.0008), Vector2(0, 0.001)], _m("peili"), 24)
	return u.verkko()


## Rekisterikilpi (keskipiste origossa, etupuoli +Z): valkoinen levy, musta reuna, kaksi ruuvia.
static func _kilpi() -> ArrayMesh:
	var u := Muoto.new()
	var q := func(w: float, h: float, z: float) -> PackedVector3Array:
		var out := PackedVector3Array()
		for p: Vector2 in Muoto.pyorista([Vector2(-w, -h), Vector2(w, -h), Vector2(w, h), Vector2(-w, h)], 0.012, 3):
			out.append(Vector3(p.x, p.y, z))
		return out
	u.loft([q.call(0.07, 0.048, -0.0015), q.call(0.07, 0.048, 0.0015)], _m("musta"))
	u.loft([q.call(0.066, 0.044, 0.001), q.call(0.066, 0.044, 0.003)], _m("valko"))
	for x: float in [-0.052, 0.052]:
		u.sorvi(Vector3(x, 0.034, 0.003), Vector3.BACK, [Vector2(0.004, 0), Vector2(0.003, 0.0015), Vector2(0, 0.002)], _m("alu"), 8)
	return u.verkko()


## Seisontatuki alhaalla: kaksi jalkaa ja poikkitappi, jalkaterät maassa.
static func _tuki() -> ArrayMesh:
	var u := Muoto.new()
	var mu := _m("musta")
	u.putket([Vector3(0.045, 0.24, 0.17), Vector3(0.075, 0.13, 0.2), Vector3(0.115, 0.012, 0.215), Vector3(0.15, 0.009, 0.235)], 0.0085, mu, 8, 4)
	u.tanko(Vector3(-0.075, 0.13, 0.2), Vector3(0.075, 0.13, 0.2), 0.006, mu)
	return u.verkko()


## Jalkatapit: poikkiputki rungon alla ja kumit, takajarrun ja vaihteen poljin.
static func _tapit(u: Muoto) -> void:
	var mu := _m("musta")
	u.putki([Vector3(-0.13, TAPPI_Y, TAPPI_Z), Vector3(-0.09, TAPPI_Y - 0.03, TAPPI_Z + 0.02), Vector3(0.0, TAPPI_Y - 0.045, TAPPI_Z + 0.03),
		Vector3(0.09, TAPPI_Y - 0.03, TAPPI_Z + 0.02), Vector3(0.13, TAPPI_Y, TAPPI_Z)], 0.009, mu, 8, 4)
	for sx: float in [-1.0, 1.0]:
		var prof := [Vector2(0, 0)]
		for i in 6:
			prof += [Vector2(0.0165, i * 0.017), Vector2(0.0165, i * 0.017 + 0.012), Vector2(0.0135, i * 0.017 + 0.0125), Vector2(0.0135, i * 0.017 + 0.0165)]
		prof.append(Vector2(0, 0.102))
		u.sorvi(Vector3(sx * 0.128, TAPPI_Y, TAPPI_Z), Vector3(sx, 0, 0), prof, _m("kumi"), 10)
	u.putki([Vector3(0.1, 0.27, 0.06), Vector3(0.118, 0.255, -0.02), Vector3(0.121, 0.236, -0.155), Vector3(0.14, 0.222, -0.2), Vector3(0.175, 0.222, -0.2)], 0.0055, _m("kromi"), 6, 3)


## Pystymoottori jäähdytysrivoin (sportti ja krossi): kampikammio, pyöreät kopat, sylinteri, kansi, tulppa ja kaasutin.
static func _moottori(u: Muoto, sylinteri: Material) -> void:
	var alu := _m("alu")
	var kampi := Muoto.pyorista([[Vector2(-0.14, 0.27), 0.04], [Vector2(-0.13, 0.41), 0.03], [Vector2(-0.02, 0.44), 0.02], [Vector2(0.12, 0.43), 0.04],
		[Vector2(0.2, 0.35), 0.05], [Vector2(0.17, 0.24), 0.04], [Vector2(-0.04, 0.21), 0.05]], 0.03)
	u.levy(kampi, 0.06, 0.012, alu)
	# Kopat: vauhtipyörä (vasen) ja kytkin (oikea), ruuvit kehällä.
	for sx: float in [-1.0, 1.0]:
		var kz := -0.035 if sx < 0.0 else 0.0
		var kr := 0.078 if sx < 0.0 else 0.07
		u.sorvi(Vector3(sx * 0.055, 0.325, kz), Vector3(sx, 0, 0), [Vector2(kr, 0), Vector2(kr, 0.018), Vector2(kr - 0.008, 0.027), Vector2(kr * 0.72, 0.03),
			Vector2(kr * 0.68, 0.026), Vector2(kr * 0.3, 0.027), Vector2(kr * 0.26, 0.031), Vector2(0, 0.032)], alu, 28)
		for i in 6:
			var a := TAU * i / 6.0 + 0.3
			u.sorvi(Vector3(sx * 0.08, 0.325 + sin(a) * (kr - 0.009), kz + cos(a) * (kr - 0.009)), Vector3(sx, 0, 0), [Vector2(0.005, 0), Vector2(0.005, 0.005), Vector2(0, 0.0055)], _m("musta"), 6)
		var kotelo := Muoto.pyorista([[Vector2(0.02, 0.36), 0.03], [Vector2(0.17, 0.4), 0.03], [Vector2(0.19, 0.27), 0.04], [Vector2(0.03, 0.25), 0.03]], 0.03)
		u.levy(kotelo, 0.012, 0.005, alu, sx * 0.064)
	# Sylinteri eteen kallellaan: levyrivat, kansi rivoitettuna ja tulppa.
	var ala := Vector3(0, 0.425, -0.075)
	var ak := Vector3(0, cos(0.42), -sin(0.42))
	var s := Vector3(0, -ak.z, ak.y)
	var rengas := func(c: Vector3, hx: float, hs: float) -> PackedVector3Array: return Muoto.soikio(c, Vector3(hx, 0, 0), s * hs, 16, 5.0)
	u.tanko(ala - ak * 0.02, ala + ak * 0.17, 0.04, sylinteri, -1.0, 16)
	for i in 10:
		var c := ala + ak * (0.014 + i * 0.0145)
		var iso := 1.0 if i < 7 else 1.06
		u.loft([rengas.call(c, 0.058 * iso, 0.054 * iso), rengas.call(c + ak * 0.0045, 0.058 * iso, 0.054 * iso)], sylinteri)
	u.sorvi(ala + ak * 0.17, ak, [Vector2(0.034, 0), Vector2(0.03, 0.006), Vector2(0.01, 0.008), Vector2(0.01, 0.02), Vector2(0.006, 0.024), Vector2(0, 0.025)], _m("valko"), 12)
	u.putki([ala + ak * 0.185, ala + ak * 0.215, ala + ak * 0.205 + Vector3(0.012, 0, 0.05), Vector3(0.012, 0.69, 0.03), Vector3(0.008, 0.765, 0.07)], 0.005, _m("musta"), 6, 4)
	# Kaasutin ja ilmanputsari sylinterin takana.
	u.tanko(Vector3(0, 0.5, -0.08), Vector3(0, 0.505, 0.02), 0.016, alu)
	u.sorvi(Vector3(0, 0.45, 0.02), Vector3.UP, [Vector2(0, 0), Vector2(0.02, 0.002), Vector2(0.022, 0.03), Vector2(0.018, 0.06), Vector2(0.018, 0.1), Vector2(0.012, 0.108), Vector2(0, 0.11)], alu, 14)
	u.sorvi(Vector3(0, 0.505, 0.04), Vector3.BACK, [Vector2(0, 0), Vector2(0.024, 0), Vector2(0.036, 0.015), Vector2(0.036, 0.075), Vector2(0, 0.078)], _m("musta"), 16)
	# Käynnistyspoljin ja vaihdepoljin.
	u.putki([Vector3(0.076, 0.345, 0.14), Vector3(0.105, 0.35, 0.145), Vector3(0.112, 0.42, 0.2), Vector3(0.115, 0.47, 0.235)], 0.0065, _m("kromi"), 7, 3)
	u.tanko(Vector3(0.108, 0.475, 0.238), Vector3(0.165, 0.475, 0.238), 0.011, _m("kumi"))
	u.putki([Vector3(-0.09, 0.255, 0.04), Vector3(-0.105, 0.25, -0.05), Vector3(-0.108, 0.262, -0.17), Vector3(-0.15, 0.264, -0.19)], 0.0055, _m("kromi"), 6, 3)


## Ketju ja takahaarukka vasemmalla ratas; haarukka putkena akselille.
static func _takahaarukka(u: Muoto, mat: Material) -> void:
	u.putket([Vector3(0.055, 0.32, 0.19), Vector3(0.066, 0.315, 0.3), Vector3(0.072, 0.3, 0.6), Vector3(0.072, 0.297, 0.635)], 0.0125, mat, 10, 3)
	u.tanko(Vector3(-0.085, 0.3, 0.6), Vector3(0.085, 0.3, 0.6), 0.007, _m("alu"))
	for dy: float in [0.034, -0.034]:  # ketjun ylä- ja alajuoksu
		u.putki([Vector3(-0.055, 0.325 + dy * 0.55, 0.13), Vector3(-0.055, 0.3 + dy * 2.15, 0.6)], 0.0052, _m("musta"), 5, 1)


## Teleskooppikeula verkkoon u: kromiset yläputket, kumipalkeet, alaputket ja T-kappaleet; emäputki runkoon. x = putken
## etäisyys keskeltä.
static func _teleskooppi(u: Muoto, runko: Muoto, x: float, yla_y: float, palje: Material, t_mat: Material) -> void:
	var a := ETU
	var ak := Vector3(0, 0.7, 0.18).normalized()  # emäputken suunta
	var p := func(y: float) -> Vector3: return a + ak * ((y - a.y) / ak.y)
	for sx: float in [-1.0, 1.0]:
		var o := Vector3(sx * x, 0, 0)
		u.tanko((p.call(0.5) as Vector3) + o, (p.call(yla_y) as Vector3) + o, 0.0145, _m("kromi"), -1.0, 12)
		u.sorvi((p.call(0.285) as Vector3) + o, ak, [Vector2(0, 0), Vector2(0.015, 0), Vector2(0.018, 0.02), Vector2(0.0195, 0.05), Vector2(0.0195, 0.29), Vector2(0, 0.29)], _m("alu"), 14)
		var prof := [Vector2(0, 0), Vector2(0.022, 0)]
		for i in 9:
			prof += [Vector2(0.025, 0.008 + i * 0.0215), Vector2(0.0195, 0.0185 + i * 0.0215)]
		prof += [Vector2(0.022, 0.2), Vector2(0, 0.2)]
		u.sorvi((p.call(0.575) as Vector3) + o, ak, prof, palje, 14, 20.0)
	for y: float in [0.8, yla_y - 0.012]:
		var c: Vector3 = p.call(y)
		var fz := Vector3(0, -ak.z, ak.y)
		var r := []
		for s: Array in [[-x - 0.024, 0.016, 0.014], [-x, 0.024, 0.016], [0.0, 0.034, 0.017], [x, 0.024, 0.016], [x + 0.024, 0.016, 0.014]]:
			r.append(Muoto.soikio(c + Vector3(s[0], 0, 0) + fz * (0.012 if s[0] == 0.0 else 0.0), fz * float(s[1]), ak * float(s[2]), 12, 3.5))
		u.loft(r, t_mat)
	u.tanko(Vector3(-x - 0.012, a.y, a.z), Vector3(x + 0.012, a.y, a.z), 0.0075, _m("alu"))
	# Emäputki T-kappaleiden välissä.
	runko.tanko((p.call(0.79) as Vector3) + Vector3(0, 0, 0.022), (p.call(yla_y - 0.02) as Vector3) + Vector3(0, 0, 0.022), 0.024, t_mat, -1.0, 14)


static func _jousi_iskari(u: Muoto, ylh: Vector3, alh: Vector3) -> void:
	var kr := _m("kromi")
	var ak := (alh - ylh).normalized()
	var l := ylh.distance_to(alh)
	for sx: float in [-1.0, 1.0]:
		var m := Vector3(sx, 1, 1)
		u.tanko(ylh * m, ylh * m + ak * l, 0.008, _m("musta"))
		u.tanko(ylh * m + ak * 0.02, ylh * m + ak * (l * 0.32), 0.017, kr, 0.019, 14)
		u.jousi(ylh * m + ak * (l * 0.3), ylh * m + ak * (l - 0.035), 0.0205, 0.0036, 8.0, kr)
		u.tanko(ylh * m + ak * (l - 0.04), ylh * m + ak * (l - 0.03), 0.024, kr, -1.0, 14)
		for e: Vector3 in [ylh, alh]:
			u.tanko(e * m - Vector3(sx * 0.012, 0, 0), e * m + Vector3(sx * 0.014, 0, 0), 0.0125, _m("musta"))


static func _takavalo(u: Muoto, c: Vector3) -> void:
	u.loft([Muoto.soikio(c - Vector3(0, 0, 0.03), Vector3(0.034, 0, 0), Vector3(0, 0.022, 0), 14, 4.0), Muoto.soikio(c, Vector3(0.04, 0, 0), Vector3(0, 0.027, 0), 14, 4.0)], _m("musta"))
	u.loft([Muoto.soikio(c, Vector3(0.037, 0, 0), Vector3(0, 0.024, 0), 14, 4.0), Muoto.soikio(c + Vector3(0, 0, 0.018), Vector3(0.034, 0, 0), Vector3(0, 0.021, 0), 14, 4.0),
		Muoto.soikio(c + Vector3(0, 0, 0.023), Vector3(0.026, 0, 0), Vector3(0, 0.014, 0), 14, 4.0)], _m("puna"))


## Penkki: osat = [[z, ylä, ala, puolileveys], ...]; tikkaukset poikittaisina uurteina välillä z0–z1.
static func _penkki(osat: Array, z0: float, z1: float, uurteita: int) -> ArrayMesh:
	var u := Muoto.new()
	var tihea := []
	var arvo := func(z: float) -> Array:
		for i in range(1, osat.size()):
			if z <= float(osat[i][0]) + 0.0001:
				var a: Array = osat[i - 1]
				var b: Array = osat[i]
				var t := clampf((z - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.0001), 0.0, 1.0)
				t = t * t * (3.0 - 2.0 * t) if i > 1 and i < osat.size() - 1 else t
				return [z, lerpf(a[1], b[1], t), lerpf(a[2], b[2], t), lerpf(a[3], b[3], t)]
		return osat[-1]
	for s: Array in osat:
		if float(s[0]) < z0 or float(s[0]) > z1:
			tihea.append(s)
	for i in uurteita + 1:
		var z := lerpf(z0, z1, float(i) / uurteita)
		for d: Array in [[-0.005, 0.0], [0.0, 0.0045], [0.005, 0.0]]:
			var s: Array = arvo.call(z + float(d[0]))
			tihea.append([s[0], float(s[1]) - float(d[1]), s[2], float(s[3]) - float(d[1]) * 0.6])
	tihea.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	u.runko(tihea, _m("penkki"), 24, 3.6)
	return u.verkko()


# --- Pappa ----------------------------------------------------------------------------------------------------------

static func _pappa() -> Dictionary:
	var v := {"etupyora": _pyora(true, 0.031, 0, "kromi"), "takapyora": _pyora(false, 0.031, 0, "kromi")}
	var u := Muoto.new()
	var maali := _m("maali")
	var harmaa := _m("harmaa")
	var kromi := _m("kromi")
	var alu := _m("alu")
	var kumi := _m("kumi")
	# Levyrunko: tankin alta notkon kautta satulan alle, takana syvä lokasuoja pyörän päällä ja perä alas.
	var pts: Array = [[Vector2(-0.225, 0.745), 0.03], [Vector2(-0.02, 0.615), 0.05], [Vector2(0.055, 0.555), 0.06], [Vector2(0.15, 0.575), 0.05], [Vector2(0.185, 0.745), 0.045],
		[Vector2(0.55, 0.757), 0.1], [Vector2(0.86, 0.74), 0.06], [Vector2(0.945, 0.62), 0.05], [Vector2(0.965, 0.43), 0.025]]
	for q in Muoto.kaarre(Vector2(0.6, 0.3), 0.292, 24.0, 156.0, 18):
		pts.append([q, 0.0])
	pts += [[Vector2(0.2, 0.36), 0.05], [Vector2(0.0, 0.4), 0.05], [Vector2(-0.1, 0.53), 0.06], [Vector2(-0.245, 0.655), 0.03]]
	var piiri := Muoto.pyorista(pts, 0.0)
	u.levy(piiri, func(p: Vector2) -> float: return lerpf(0.04, 0.078, smoothstep(0.0, 0.2, p.x)) - 0.014 * smoothstep(0.75, 0.96, p.x), 0.018, maali, 0.0, 4)
	u.levy(Muoto.pyorista([Vector2(0.06, 0.735), Vector2(0.06, 0.79), Vector2(0.44, 0.79), Vector2(0.44, 0.74)], 0.012), 0.07, 0.006, _m("musta"))  # satulan jalka
	# Keula: levyhaarukka lyhdyn alta lokasuojan päälle, iskarit ja veto-osa akselille.
	var k := Muoto.new()
	var r := []
	for s: Array in [[0.93, -0.402, 0.05, 0.04], [0.84, -0.428, 0.058, 0.045], [0.74, -0.452, 0.066, 0.046], [0.665, -0.468, 0.076, 0.05], [0.63, -0.478, 0.078, 0.046]]:
		r.append(Muoto.soikio(Vector3(0, s[0], s[1]), Vector3(s[2], 0, 0), Vector3(0, 0, s[3]), 18, 3.4))
	k.loft(r, maali)
	for sx: float in [-1.0, 1.0]:
		k.tanko(Vector3(sx * 0.074, 0.7, -0.475), Vector3(sx * 0.074, 0.48, -0.535), 0.0185, harmaa, 0.0175, 14)
		k.tanko(Vector3(sx * 0.074, 0.49, -0.532), Vector3(sx * 0.074, 0.315, -0.578), 0.0115, kromi, -1.0, 12)
		k.sorvi(Vector3(sx * 0.055, 0.3, -0.58), Vector3(sx, 0, 0), [Vector2(0, 0), Vector2(0.016, 0), Vector2(0.016, 0.026), Vector2(0.009, 0.03), Vector2(0, 0.036)], alu, 12)
	k.putki([Vector3(-0.072, 0.302, -0.575), Vector3(-0.07, 0.31, -0.4), Vector3(-0.064, 0.32, -0.27), Vector3(-0.035, 0.325, -0.222), Vector3(0.035, 0.325, -0.222),
		Vector3(0.064, 0.32, -0.27), Vector3(0.07, 0.31, -0.4), Vector3(0.072, 0.302, -0.575)], 0.0095, kromi, 9, 4)
	# Etulokasuoja: syvä harmaa kouru, nokka hieman ylöspäin, laita syvenee pyörän takana.
	var polku := PackedVector2Array()
	for i in 27:
		var a := deg_to_rad(lerpf(152.0, -22.0, i / 26.0))
		var rr := 0.338 + 0.028 * pow(clampf((rad_to_deg(a) - 118.0) / 34.0, 0.0, 1.0), 2.0)
		polku.append(Vector2(-0.58 + cos(a) * rr, 0.3 + sin(a) * rr))
	k.kouru(polku, func(t: float) -> float: return 0.05 + 0.008 * sin(t * PI) - 0.016 * pow(1.0 - minf(t / 0.08, 1.0), 2.0),
		func(t: float) -> float: return lerpf(0.03, 0.085, smoothstep(0.1, 0.8, t)) * (1.0 - 0.35 * smoothstep(0.92, 1.0, t)), harmaa)
	# Lyhtykotelo maalattuna: suorakaiteen lyhty, kromikehys, nopeusmittari päällä.
	k.runko([[-0.34, 0.955, 0.875, 0.034], [-0.37, 0.985, 0.85, 0.056], [-0.44, 1.0, 0.845, 0.075], [-0.54, 0.99, 0.855, 0.084], [-0.6, 0.98, 0.868, 0.083], [-0.612, 0.973, 0.875, 0.078]], maali, 24, 4.0)
	var lyhty := func(z: float, m: float) -> PackedVector3Array: return Muoto.soikio(Vector3(0, 0.924, z), Vector3(0.072 * m, 0, 0), Vector3(0, 0.044 * m, 0), 24, 5.0)
	k.loft([lyhty.call(-0.608, 1.0), lyhty.call(-0.62, 1.0), lyhty.call(-0.622, 0.93)], kromi)
	k.loft([lyhty.call(-0.612, 0.92), lyhty.call(-0.6235, 0.9), lyhty.call(-0.628, 0.6)], _m("lasi"))
	k.sorvi(Vector3(0, 0.985, -0.475), Vector3(0, 0.95, 0.3), [Vector2(0.038, 0), Vector2(0.038, 0.016), Vector2(0.034, 0.02), Vector2(0.031, 0.018), Vector2(0, 0.018)], _m("musta"), 24)
	k.sorvi(Vector3(0, 0.985, -0.475) + Vector3(0, 0.95, 0.3).normalized() * 0.0182, Vector3(0, 0.95, 0.3), [Vector2(0.026, 0), Vector2(0.026, 0.0006), Vector2(0, 0.0007)], _m("valko"), 20)
	k.tanko(Vector3(0.0, 1.003, -0.4685), Vector3(-0.014, 1.0065, -0.482), 0.0012, _m("puna"), -1.0, 5)
	v["kahvat"] = _tanko(k, Vector3(0, 1.015, -0.4), false)
	k.tanko(Vector3(0, 0.95, -0.398), Vector3(0, 1.028, -0.4), 0.02, kromi, 0.017, 14)
	v["etupaa"] = k.verkko()
	# Moottori: vaaka sylinteri eteen, pyöreä koppa, harmaat suojukset ja ketjukotelo vasemmalla.
	var kampi := Muoto.pyorista([[Vector2(-0.09, 0.27), 0.04], [Vector2(-0.09, 0.4), 0.03], [Vector2(0.16, 0.42), 0.03], [Vector2(0.21, 0.3), 0.05], [Vector2(0.12, 0.23), 0.04]], 0.03)
	u.levy(kampi, 0.066, 0.014, alu)
	r = []
	for s: Array in [[-0.05, 0.345, 0.052, 0.062], [-0.1, 0.35, 0.056, 0.066], [-0.16, 0.36, 0.055, 0.06], [-0.2, 0.366, 0.047, 0.048], [-0.218, 0.369, 0.03, 0.03]]:
		r.append(Muoto.soikio(Vector3(0, s[1], s[0]), Vector3(s[2], 0, 0), Vector3(0, s[3], 0), 18, 2.6))
	u.loft(r, alu)
	for i in 4:  # rivat kopan kyljissä
		var z := -0.085 - i * 0.027
		u.loft([Muoto.soikio(Vector3(0, 0.352 - z * 0.02, z), Vector3(0.063 - i * 0.002, 0, 0), Vector3(0, 0.06 - i * 0.003, 0), 18, 2.6),
			Muoto.soikio(Vector3(0, 0.352 - z * 0.02, z - 0.006), Vector3(0.063 - i * 0.002, 0, 0), Vector3(0, 0.06 - i * 0.003, 0), 18, 2.6)], alu)
	for sx: float in [-1.0, 1.0]:
		var pr := [Vector2(0.077, 0), Vector2(0.077, 0.022), Vector2(0.07, 0.03), Vector2(0.06, 0.03), Vector2(0.056, 0.026), Vector2(0.048, 0.026), Vector2(0.044, 0.031),
			Vector2(0.036, 0.031), Vector2(0.032, 0.027), Vector2(0.022, 0.027), Vector2(0.019, 0.033), Vector2(0, 0.034)]
		u.sorvi(Vector3(sx * 0.06, 0.325, 0.02), Vector3(sx, 0, 0), pr, alu, 30, 30.0)
		var suoja := Muoto.pyorista([[Vector2(0.0, 0.415), 0.02], [Vector2(-0.075, 0.47), 0.02], [Vector2(0.0, 0.49), 0.04], [Vector2(0.3, 0.475), 0.03], [Vector2(0.335, 0.37), 0.04],
			[Vector2(0.26, 0.255), 0.04], [Vector2(0.13, 0.235), 0.03], [Vector2(0.115, 0.36), 0.05]], 0.02)
		u.levy(suoja, 0.012, 0.008, harmaa, sx * 0.082)
	var ketju := Muoto.pyorista([[Vector2(0.2, 0.42), 0.03], [Vector2(0.56, 0.39), 0.05], [Vector2(0.71, 0.36), 0.06], [Vector2(0.71, 0.24), 0.06], [Vector2(0.56, 0.225), 0.04], [Vector2(0.2, 0.245), 0.03]], 0.03)
	u.levy(ketju, 0.013, 0.009, harmaa, -0.083)
	u.sorvi(Vector3(-0.094, 0.3, 0.6), Vector3.LEFT, [Vector2(0.024, 0), Vector2(0.024, 0.004), Vector2(0.012, 0.006), Vector2(0.012, 0.014), Vector2(0, 0.016)], alu, 14)
	u.putket([Vector3(0.055, 0.33, 0.18), Vector3(0.066, 0.318, 0.35), Vector3(0.07, 0.3, 0.6), Vector3(0.07, 0.297, 0.632)], 0.0125, harmaa, 10, 3)
	u.tanko(Vector3(-0.08, 0.3, 0.6), Vector3(0.095, 0.3, 0.6), 0.0075, alu)
	# Takaiskarit ulkopuolella.
	for sx: float in [-1.0, 1.0]:
		var x := 0.099 * sx
		u.tanko(Vector3(x, 0.68, 0.485), Vector3(x, 0.47, 0.55), 0.0185, kromi, -1.0, 14)
		u.tanko(Vector3(x, 0.48, 0.547), Vector3(x, 0.325, 0.594), 0.0115, alu, -1.0, 12)
		for e: Vector2 in [Vector2(0.485, 0.68), Vector2(0.597, 0.315)]:
			u.tanko(Vector3(x - sx * 0.024, e.y, e.x), Vector3(x + sx * 0.02, e.y, e.x), 0.0135, alu)
	# Pakoputki oikealla: käyrä moottorin alta ja sikarivaimennin.
	u.putki([Vector3(0.02, 0.31, -0.17), Vector3(0.05, 0.25, -0.15), Vector3(0.085, 0.2, -0.06), Vector3(0.112, 0.19, 0.08), Vector3(0.118, 0.2, 0.22)], 0.0135, kromi, 10, 5)
	u.sorvi(Vector3(0.118, 0.199, 0.2), Vector3(0.01, 0.045, 0.62), [Vector2(0.013, 0), Vector2(0.028, 0.05), Vector2(0.031, 0.09), Vector2(0.031, 0.5), Vector2(0.026, 0.56), Vector2(0.012, 0.6),
		Vector2(0.012, 0.63), Vector2(0.009, 0.63), Vector2(0.009, 0.6), Vector2(0, 0.6)], kromi, 18)
	_tapit(u)
	# Tavarateline: kaksi pitkittäistä putkea perän ympäri, poikkiputket ja jalat runkoon. Kannen pinta y 0,835.
	u.putki([Vector3(0.079, 0.75, 0.47), Vector3(0.12, 0.806, 0.485), Vector3(0.142, 0.827, 0.53), Vector3(0.142, 0.827, 0.68), Vector3(0.142, 0.827, 0.78), Vector3(0.115, 0.827, 0.84), Vector3(0.05, 0.827, 0.858),
		Vector3(-0.05, 0.827, 0.858), Vector3(-0.115, 0.827, 0.84), Vector3(-0.142, 0.827, 0.78), Vector3(-0.142, 0.827, 0.68), Vector3(-0.142, 0.827, 0.53), Vector3(-0.12, 0.806, 0.485), Vector3(-0.079, 0.75, 0.47)], 0.0078, kromi, 9, 4)
	for z: float in [0.55, 0.65, 0.75]:
		u.tanko(Vector3(-0.142, 0.827, z), Vector3(0.142, 0.827, z), 0.006, kromi)
	for x: float in [-0.05, 0.05]:
		u.tanko(Vector3(x, 0.828, 0.52), Vector3(x, 0.828, 0.856), 0.0055, kromi)
	u.putket([Vector3(0.142, 0.822, 0.74), Vector3(0.112, 0.77, 0.735), Vector3(0.074, 0.72, 0.73)], 0.0065, kromi, 8, 3)
	# Perä: takavalo, kilpi ja roiskeläppä.
	_takavalo(u, Vector3(0, 0.694, 0.925))
	u.kouru(PackedVector2Array([Vector2(0.948, 0.47), Vector2(0.965, 0.4), Vector2(0.972, 0.31)]), 0.055, 0.008, kumi)
	v["runko"] = u.verkko()
	# Tankki: laskee ohjauspäästä notkoon, korkki päällä, vaalea raita kyljissä. Osat kallistetussa kehyksessä (z pitkin tankkia).
	var t := Muoto.new()
	t.tf = Transform3D(Basis(Vector3.RIGHT, 0.656), Vector3(0, 0.8, -0.17))
	var osat := [[-0.225, 0.04, -0.06, 0.036], [-0.215, 0.06, -0.08, 0.058], [-0.175, 0.086, -0.104, 0.088], [-0.09, 0.102, -0.112, 0.106], [0.0, 0.108, -0.112, 0.112], [0.1, 0.102, -0.102, 0.106],
		[0.18, 0.086, -0.085, 0.09], [0.24, 0.064, -0.064, 0.066], [0.272, 0.042, -0.044, 0.043], [0.285, 0.02, -0.024, 0.02]]
	t.runko(osat, maali, 28, 2.7)
	t.sorvi(Vector3(0, 0.1, -0.05), Vector3.UP, [Vector2(0.028, -0.004), Vector2(0.028, 0.014), Vector2(0.024, 0.02), Vector2(0.01, 0.023), Vector2(0, 0.0235)], kromi, 20)
	var kylki := func(p: Vector2) -> float: return Muoto.kylki(osat, 2.7, p)
	var kt: Array = Muoto.kentta(Vector2(-0.14, 0.025), Vector2(0.12, 0.012), 0.024, 0.014, 6.0)
	t.tarra(kt[0], kt[1], kylki, _m("valko"))
	kt = Muoto.kentta(Vector2(-0.125, 0.018), Vector2(0.105, 0.007), 0.006, 0.004, 8.0)
	t.tarra(kt[0], kt[1], kylki, _m("musta"), 0.0018)
	v["tankki"] = t.verkko()
	v["penkki"] = _penkki([[0.0, 0.855, 0.81, 0.045], [0.012, 0.872, 0.79, 0.075], [0.05, 0.884, 0.78, 0.1], [0.14, 0.892, 0.775, 0.118], [0.3, 0.892, 0.772, 0.126], [0.42, 0.898, 0.774, 0.124],
		[0.475, 0.894, 0.782, 0.108], [0.497, 0.872, 0.8, 0.075]], 0.08, 0.42, 6)
	v["peili_l"] = _peili(-1.0)
	v["peili_r"] = _peili(1.0)
	v["varsi_l"] = _peilin_varsi(-1.0)
	v["varsi_r"] = _peilin_varsi(1.0)
	v["tuki"] = _tuki()
	v["kilpi"] = _kilpi()
	v["kilpi_tf"] = Transform3D(Basis(Vector3.RIGHT, -0.1), Vector3(0, 0.575, 0.962))
	return v


# --- Sportti --------------------------------------------------------------------------------------------------------

## Kaksoiskehtorunko: emäputkesta moottorin alle ja ylös, selkäputki ja penkin kiskot takalenkkinä.
static func _kehto(u: Muoto, mat: Material, pera: float) -> void:
	u.putket([Vector3(0.018, 0.83, -0.415), Vector3(0.034, 0.72, -0.37), Vector3(0.062, 0.36, -0.205), Vector3(0.066, 0.22, -0.13), Vector3(0.066, 0.195, 0.0), Vector3(0.066, 0.2, 0.15), Vector3(0.066, 0.27, 0.215),
		Vector3(0.068, 0.5, 0.245), Vector3(0.072, 0.75, 0.3)], 0.0125, mat, 10, 5)
	u.putki([Vector3(0, 0.88, -0.385), Vector3(0, 0.83, -0.2), Vector3(0, 0.765, 0.05), Vector3(0, 0.755, 0.25)], 0.019, mat, 10, 4)
	u.putki([Vector3(0.03, 0.755, 0.05), Vector3(0.078, 0.757, 0.16), Vector3(0.084, 0.76, 0.5), Vector3(0.08, 0.775, pera - 0.06), Vector3(0.045, 0.785, pera), Vector3(-0.045, 0.785, pera), Vector3(-0.08, 0.775, pera - 0.06),
		Vector3(-0.084, 0.76, 0.5), Vector3(-0.078, 0.757, 0.16), Vector3(-0.03, 0.755, 0.05)], 0.0115, mat, 10, 4)
	u.putket([Vector3(0.068, 0.42, 0.235), Vector3(0.078, 0.6, 0.38), Vector3(0.084, 0.752, 0.5)], 0.0095, mat, 8, 3)
	u.tanko(Vector3(-0.068, 0.5, 0.245), Vector3(0.068, 0.5, 0.245), 0.0095, mat)


static func _sportti() -> Dictionary:
	var v := {"etupyora": _pyora(true, 0.033, 0, "kromi"), "takapyora": _pyora(false, 0.035, 0, "kromi")}
	var u := Muoto.new()
	var k := Muoto.new()  # kääntyvä etupää
	var maali := _m("maali")
	var kromi := _m("kromi")
	var musta := _m("musta")
	_kehto(u, maali, 0.78)
	_teleskooppi(k, u, 0.07, 0.985, _m("kumi"), musta)
	_takahaarukka(u, maali)
	_jousi_iskari(u, Vector3(0.1, 0.735, 0.47), Vector3(0.1, 0.315, 0.585))
	_moottori(u, _m("alu"))
	_tapit(u)
	# Kromilokasuojat lähellä rengasta, kannakkeet akseleille.
	var etu := Muoto.kaarre(Vector2(-0.58, 0.3), 0.325, 138.0, 12.0, 22)
	k.kouru(etu, func(t: float) -> float: return 0.046 - 0.01 * pow(1.0 - minf(t / 0.06, 1.0), 2.0), 0.026, kromi)
	k.putket([Vector3(0.062, 0.3, -0.58), Vector3(0.056, 0.42, -0.72), Vector3(0.045, 0.505, -0.79)], 0.004, kromi, 6, 2)
	k.putket([Vector3(0.062, 0.3, -0.58), Vector3(0.056, 0.36, -0.4), Vector3(0.045, 0.415, -0.297)], 0.004, kromi, 6, 2)
	var taka := Muoto.kaarre(Vector2(0.6, 0.3), 0.332, 152.0, 8.0, 24)
	taka.append(Vector2(0.945, 0.3))
	u.kouru(taka, 0.048, 0.03, kromi)
	u.kouru(PackedVector2Array([Vector2(0.932, 0.37), Vector2(0.95, 0.3), Vector2(0.957, 0.22)]), 0.046, 0.006, _m("kumi"))
	# Pyöreä lyhty kromikehyksellä, kannakekorvat, mittari ja vilkut.
	var lz := Vector3(0, 0.92, -0.508)
	k.sorvi(lz, Vector3.FORWARD, [Vector2(0, 0), Vector2(0.03, 0.004), Vector2(0.06, 0.025), Vector2(0.075, 0.055), Vector2(0.079, 0.088), Vector2(0, 0.088)], maali, 28)
	k.sorvi(lz + Vector3(0, 0, -0.086), Vector3.FORWARD, [Vector2(0.079, -0.004), Vector2(0.084, 0.002), Vector2(0.083, 0.012), Vector2(0.076, 0.016), Vector2(0.074, 0.01)], kromi, 28)
	k.sorvi(lz + Vector3(0, 0, -0.092), Vector3.FORWARD, [Vector2(0.076, 0), Vector2(0.06, 0.01), Vector2(0.03, 0.016), Vector2(0, 0.018)], _m("lasi"), 24)
	for sx: float in [-1.0, 1.0]:
		k.levy(Muoto.pyorista([Vector2(-0.545, 0.935), Vector2(-0.44, 0.95), Vector2(-0.44, 0.885), Vector2(-0.545, 0.9)], 0.012), 0.003, 0.001, musta, sx * 0.082)
		k.tanko(Vector3(sx * 0.083, 0.918, -0.5), Vector3(sx * 0.15, 0.918, -0.5), 0.006, musta)
		k.sorvi(Vector3(sx * 0.172, 0.918, -0.478), Vector3.FORWARD, [Vector2(0, 0), Vector2(0.018, 0.003), Vector2(0.027, 0.02), Vector2(0.027, 0.028), Vector2(0, 0.028)], musta, 16)
		k.sorvi(Vector3(sx * 0.172, 0.918, -0.505), Vector3.FORWARD, [Vector2(0.026, 0), Vector2(0.026, 0.008), Vector2(0.016, 0.018), Vector2(0, 0.021)], _m("oranssi"), 16)
	var mk := Vector3(0.0, 0.998, -0.47)
	k.sorvi(mk, Vector3(0, 0.88, 0.47), [Vector2(0, -0.012), Vector2(0.034, -0.008), Vector2(0.04, 0.012), Vector2(0.04, 0.026), Vector2(0.035, 0.029), Vector2(0.033, 0.026), Vector2(0, 0.026)], musta, 24)
	k.sorvi(mk + Vector3(0, 0.88, 0.47).normalized() * 0.0262, Vector3(0, 0.88, 0.47), [Vector2(0.03, 0), Vector2(0.03, 0.0006), Vector2(0, 0.0007)], _m("valko"), 20)
	v["kahvat"] = _tanko(k, Vector3(0, 1.012, -0.405), false)
	k.levy(Muoto.pyorista([Vector2(-0.43, 0.985), Vector2(-0.43, 1.026), Vector2(-0.383, 1.026), Vector2(-0.383, 0.985)], 0.01), 0.05, 0.006, kromi)
	v["etupaa"] = k.verkko()
	# Kylkikotelot maalattuina, musta kenttä ja kromilista.
	for sx: float in [-1.0, 1.0]:
		var kylki := Muoto.pyorista([[Vector2(0.075, 0.728), 0.02], [Vector2(0.4, 0.735), 0.02], [Vector2(0.325, 0.565), 0.04], [Vector2(0.2, 0.505), 0.04], [Vector2(0.115, 0.56), 0.05]], 0.03)
		u.levy(kylki, 0.012, 0.008, maali, sx * 0.088)
		var kentta := Muoto.pyorista([[Vector2(0.13, 0.7), 0.012], [Vector2(0.335, 0.704), 0.015], [Vector2(0.29, 0.625), 0.03], [Vector2(0.17, 0.62), 0.03]], 0.02)
		u.levy(kentta, 0.002, 0.001, musta, sx * 0.1005)
	# Pakoputki: sylinterin edestä alas ja pitkänä oikealla puolella taakse.
	u.putki([Vector3(0.02, 0.515, -0.165), Vector3(0.05, 0.49, -0.215), Vector3(0.09, 0.38, -0.215), Vector3(0.104, 0.25, -0.13), Vector3(0.108, 0.2, 0.0), Vector3(0.112, 0.205, 0.16), Vector3(0.116, 0.22, 0.28)], 0.0145, kromi, 12, 5)
	u.sorvi(Vector3(0.115, 0.217, 0.26), Vector3(0.012, 0.075, 0.6), [Vector2(0.014, 0), Vector2(0.03, 0.06), Vector2(0.033, 0.1), Vector2(0.034, 0.5), Vector2(0.03, 0.55), Vector2(0.026, 0.62), Vector2(0.021, 0.62),
		Vector2(0.021, 0.59), Vector2(0, 0.59)], kromi, 20)
	u.levy(Muoto.pyorista([Vector2(0.55, 0.34), Vector2(0.58, 0.34), Vector2(0.6, 0.27), Vector2(0.56, 0.27)], 0.006), 0.003, 0.001, musta, 0.1)
	# Takalenkki, valo ja kilpi.
	u.putki([Vector3(0.082, 0.77, 0.64), Vector3(0.09, 0.85, 0.72), Vector3(0.07, 0.885, 0.79), Vector3(0, 0.89, 0.805), Vector3(-0.07, 0.885, 0.79), Vector3(-0.09, 0.85, 0.72), Vector3(-0.082, 0.77, 0.64)], 0.0075, kromi, 9, 4)
	u.levy(Muoto.pyorista([Vector2(0.77, 0.575), Vector2(0.8, 0.625), Vector2(0.905, 0.615), Vector2(0.945, 0.44), Vector2(0.905, 0.42), Vector2(0.84, 0.51)], 0.012), 0.032, 0.005, musta)
	_takavalo(u, Vector3(0, 0.585, 0.925))
	v["runko"] = u.verkko()
	# Tankki: pitkä ja kapea, polvisyvennykset kromikyljin ja musta kumi, korkki.
	var t := Muoto.new()
	var osat := [[-0.375, 0.885, 0.815, 0.04], [-0.355, 0.908, 0.775, 0.078], [-0.31, 0.924, 0.752, 0.1], [-0.22, 0.932, 0.742, 0.108], [-0.1, 0.924, 0.742, 0.088], [-0.02, 0.908, 0.748, 0.066], [0.03, 0.89, 0.757, 0.053],
		[0.052, 0.866, 0.77, 0.036]]
	t.runko(osat, maali, 32, 3.2)
	t.sorvi(Vector3(0, 0.925, -0.2), Vector3(0, 1, 0.02), [Vector2(0.03, 0), Vector2(0.03, 0.012), Vector2(0.026, 0.017), Vector2(0.01, 0.02), Vector2(0, 0.0205)], kromi, 20)
	var kylkiw := func(p: Vector2) -> float: return Muoto.kylki(osat, 3.2, p)
	var kt: Array = Muoto.kentta(Vector2(-0.335, 0.838), Vector2(0.015, 0.822), 0.05, 0.036, 4.0)
	t.tarra(kt[0], kt[1], kylkiw, kromi, 0.0015)
	kt = Muoto.kentta(Vector2(-0.225, 0.83), Vector2(-0.01, 0.821), 0.036, 0.028, 4.0)
	t.tarra(kt[0], kt[1], kylkiw, _m("kumi"), 0.0045)
	kt = Muoto.kentta(Vector2(-0.31, 0.838), Vector2(-0.24, 0.836), 0.016, 0.016, 2.0)
	t.tarra(kt[0], kt[1], kylkiw, maali, 0.003)
	v["tankki"] = t.verkko()
	v["penkki"] = _penkki([[0.03, 0.862, 0.8, 0.055], [0.045, 0.88, 0.785, 0.085], [0.1, 0.888, 0.775, 0.108], [0.25, 0.89, 0.772, 0.12], [0.42, 0.894, 0.772, 0.122], [0.56, 0.912, 0.776, 0.118], [0.66, 0.945, 0.79, 0.105],
		[0.705, 0.945, 0.815, 0.085], [0.722, 0.925, 0.835, 0.06]], 0.09, 0.6, 12)
	v["peili_l"] = _peili(-1.0)
	v["peili_r"] = _peili(1.0)
	v["varsi_l"] = _peilin_varsi(-1.0)
	v["varsi_r"] = _peilin_varsi(1.0)
	v["tuki"] = _tuki()
	v["kilpi"] = _kilpi()
	v["kilpi_tf"] = Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3(0, 0.488, 0.945))
	return v


# --- Krossi ---------------------------------------------------------------------------------------------------------

static func _krossi() -> Dictionary:
	var v := {"etupyora": _pyora(true, 0.034, 44, "alu"), "takapyora": _pyora(false, 0.038, 40, "alu")}
	var u := Muoto.new()
	var e := Muoto.new()  # kääntyvä etupää
	var maali := _m("maali")
	var kromi := _m("kromi")
	var musta := _m("musta")
	_kehto(u, musta, 0.7)
	_teleskooppi(e, u, 0.074, 0.985, _m("kumi"), musta)
	_takahaarukka(u, musta)
	_jousi_iskari(u, Vector3(0.1, 0.735, 0.44), Vector3(0.1, 0.32, 0.57))
	_moottori(u, musta)
	_tapit(u)
	# Korkea etulokari: pitkä nokka eteen, takaosa haarukan taakse alas.
	var polku := PackedVector2Array()
	for p in Muoto.kaari([Vector3(0, 0.6, -0.98), Vector3(0, 0.685, -0.86), Vector3(0, 0.725, -0.7), Vector3(0, 0.728, -0.55), Vector3(0, 0.68, -0.42), Vector3(0, 0.56, -0.315), Vector3(0, 0.42, -0.262)], 4):
		polku.append(Vector2(p.z, p.y))
	e.kouru(polku, func(t: float) -> float: return lerpf(0.05, 0.068, smoothstep(0.0, 0.4, t)) - 0.02 * pow(1.0 - minf(t / 0.07, 1.0), 2.0),
		func(t: float) -> float: return 0.026 + 0.016 * sin(PI * t), maali)
	e.kouru(PackedVector2Array([Vector2(-0.268, 0.45), Vector2(-0.25, 0.36), Vector2(-0.243, 0.27)]), 0.055, 0.008, _m("kumi"))
	# Takalokari penkin alta pitkälle taakse, roiskeläppä ja valo.
	var taka := PackedVector2Array()
	for p in Muoto.kaari([Vector3(0, 0.6, 0.3), Vector3(0, 0.71, 0.42), Vector3(0, 0.752, 0.6), Vector3(0, 0.74, 0.78), Vector3(0, 0.67, 0.93), Vector3(0, 0.575, 1.02)], 4):
		taka.append(Vector2(p.z, p.y))
	u.kouru(taka, func(t: float) -> float: return 0.07 - 0.012 * t, 0.036, maali)
	u.kouru(PackedVector2Array([Vector2(1.0, 0.595), Vector2(1.03, 0.53), Vector2(1.045, 0.45)]), 0.05, 0.008, _m("kumi"))
	u.levy(Muoto.pyorista([Vector2(0.86, 0.68), Vector2(0.88, 0.735), Vector2(0.955, 0.735), Vector2(0.975, 0.66)], 0.012), 0.034, 0.006, musta)
	_takavalo(u, Vector3(0, 0.715, 0.975))
	# Maski: kilpimäinen etulevy, pieni suorakaiteen lyhty, numerokenttä.
	var mt := Muoto.pyorista([[Vector2(-0.075, 0.105), 0.03], [Vector2(0.075, 0.105), 0.03], [Vector2(0.1, 0.02), 0.04], [Vector2(0.07, -0.12), 0.03], [Vector2(-0.07, -0.12), 0.03], [Vector2(-0.1, 0.02), 0.04]], 0.03, 4)
	e.tf = Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(0, 0.96, -0.545))
	var taso := func(k: float, z: float, kupu: float) -> PackedVector3Array:
		var q := PackedVector3Array()
		for p in mt:
			q.append(Vector3(p.x * k, p.y * k, z + kupu * pow(absf(p.x) / 0.1, 2.0)))
		return q
	e.loft([taso.call(0.97, 0.02, 0.028), taso.call(1.0, 0.006, 0.03), taso.call(0.97, -0.006, 0.03), taso.call(0.8, -0.012, 0.02), taso.call(0.45, -0.016, 0.01)], maali, true, 50.0)
	var ly := func(z: float, k: float) -> PackedVector3Array: return Muoto.soikio(Vector3(0, -0.055, z), Vector3(0.052 * k, 0, 0), Vector3(0, 0.036 * k, 0), 22, 5.0)
	e.loft([ly.call(0.0, 1.0), ly.call(-0.024, 1.0), ly.call(-0.026, 0.92)], musta)
	e.loft([ly.call(-0.02, 0.9), ly.call(-0.027, 0.88), ly.call(-0.031, 0.6)], _m("lasi"))
	e.loft([Muoto.soikio(Vector3(0, 0.045, -0.01), Vector3(0.056, 0, 0), Vector3(0, 0.032, 0), 20, 4.0), Muoto.soikio(Vector3(0, 0.045, -0.0175), Vector3(0.054, 0, 0), Vector3(0, 0.03, 0), 20, 4.0)], _m("valko"))
	e.tf = Transform3D.IDENTITY
	for sx: float in [-1.0, 1.0]:
		e.tanko(Vector3(sx * 0.074, 0.93, -0.42), Vector3(sx * 0.074, 0.94, -0.52), 0.006, musta)
	v["kahvat"] = _tanko(e, Vector3(0, 1.012, -0.405), true)
	e.levy(Muoto.pyorista([Vector2(-0.43, 0.985), Vector2(-0.43, 1.026), Vector2(-0.383, 1.026), Vector2(-0.383, 0.985)], 0.01), 0.05, 0.006, _m("alu"))
	v["etupaa"] = e.verkko()
	# Kylkinumerokilvet: maalattu levy ja musta kenttä.
	for sx: float in [-1.0, 1.0]:
		var kylki := Muoto.pyorista([[Vector2(0.05, 0.735), 0.02], [Vector2(0.405, 0.735), 0.02], [Vector2(0.4, 0.6), 0.03], [Vector2(0.345, 0.505), 0.03], [Vector2(0.15, 0.5), 0.04], [Vector2(0.105, 0.62), 0.05]], 0.03)
		u.levy(kylki, 0.008, 0.005, maali, sx * 0.108)
		var kentta := Muoto.pyorista([[Vector2(0.16, 0.695), 0.02], [Vector2(0.37, 0.695), 0.02], [Vector2(0.365, 0.605), 0.02], [Vector2(0.325, 0.535), 0.02], [Vector2(0.18, 0.535), 0.02]], 0.02)
		u.levy(kentta, 0.002, 0.001, musta, sx * 0.1165)
	# Pakoputki: paisuntakammio moottorin edestä alle ja ylös oikealle, mustana.
	u.putki([Vector3(0.02, 0.515, -0.165), Vector3(0.05, 0.49, -0.225), Vector3(0.088, 0.37, -0.225), Vector3(0.1, 0.24, -0.14), Vector3(0.106, 0.2, 0.0), Vector3(0.11, 0.215, 0.18), Vector3(0.116, 0.26, 0.34)],
		func(t: float) -> float: return 0.0145 + 0.013 * sin(PI * clampf((t - 0.45) / 0.55, 0.0, 1.0)), musta, 12, 5)
	u.sorvi(Vector3(0.115, 0.252, 0.32), Vector3(0.01, 0.16, 0.44), [Vector2(0.015, 0), Vector2(0.028, 0.02), Vector2(0.031, 0.04), Vector2(0.031, 0.36), Vector2(0.026, 0.39), Vector2(0.013, 0.395), Vector2(0.013, 0.44),
		Vector2(0.01, 0.44), Vector2(0.01, 0.4), Vector2(0, 0.4)], _m("alu"), 18)
	v["runko"] = u.verkko()
	# Tankki: kulmikas ja korkea, vaaleat raidat kyljessä.
	var t := Muoto.new()
	var osat := [[-0.37, 0.9, 0.82, 0.045], [-0.35, 0.93, 0.78, 0.08], [-0.29, 0.95, 0.752, 0.1], [-0.2, 0.948, 0.74, 0.108], [-0.11, 0.93, 0.74, 0.09], [-0.03, 0.906, 0.745, 0.066], [0.05, 0.876, 0.757, 0.05],
		[0.085, 0.845, 0.775, 0.05]]
	t.runko(osat, maali, 32, 3.8)
	t.sorvi(Vector3(0, 0.944, -0.22), Vector3(0, 1, 0), [Vector2(0.031, 0), Vector2(0.031, 0.014), Vector2(0.026, 0.018), Vector2(0, 0.019)], musta, 12)
	var kylkiw := func(p: Vector2) -> float: return Muoto.kylki(osat, 3.8, p)
	for k in 3:  # vinot raidat: valkoinen, punainen, musta
		var z0 := -0.255 + k * 0.042
		t.tarra(PackedVector2Array([Vector2(z0 + 0.03, 0.782), Vector2(z0 + 0.042, 0.782), Vector2(z0 + 0.054, 0.782), Vector2(z0 + 0.066, 0.782)]),
			PackedVector2Array([Vector2(z0, 0.905), Vector2(z0 + 0.012, 0.905), Vector2(z0 + 0.024, 0.905), Vector2(z0 + 0.036, 0.905)]), kylkiw, _m(["valko", "raita", "musta"][k]), 0.0015, 10)
	v["tankki"] = t.verkko()
	v["penkki"] = _penkki([[-0.02, 0.905, 0.86, 0.04], [0.0, 0.914, 0.84, 0.062], [0.06, 0.902, 0.79, 0.088], [0.16, 0.89, 0.772, 0.11], [0.3, 0.89, 0.77, 0.12], [0.5, 0.9, 0.77, 0.12], [0.62, 0.908, 0.776, 0.112], [0.67, 0.902, 0.79, 0.092],
		[0.686, 0.88, 0.81, 0.065]], 0.14, 0.58, 9)
	v["peili_l"] = _peili(-1.0)
	v["peili_r"] = _peili(1.0)
	v["varsi_l"] = _peilin_varsi(-1.0)
	v["varsi_r"] = _peilin_varsi(1.0)
	v["tuki"] = _tuki()
	v["kilpi"] = _kilpi()
	v["kilpi_tf"] = Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 0.625, 0.995))
	return v
