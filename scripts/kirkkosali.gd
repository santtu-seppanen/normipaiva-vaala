extends RefCounted
## Kahden kirkkosalin osat: Vaalan kirkon sali (suvivirsi_game.gd) ja Paltaniemen kuvakirkko (retki_paltaniemi.gd). Yhteiset pinnat (lauta,
## hirsi, laatta, matto), kynttilät ja kynttilänjalat, ikkunat ja penkit; kummankin kirkon omat kalusteet omissa osioissaan.
## Esikuvat (vain malliksi, kuvia ei ole käytetty pelissä):
## - Vaalan kirkko (Dag Englund 1961): sisäkuva Muhoksen seurakunnan sivulla (muhoksenseurakunta.fi, kirkot ja kappelit, Vaalan kirkko):
##   valkoiset maalatut tiiliseinät, vino oksainen mäntypaneelikatto ja näkyvät liimapuuristikot, pystysälein peitetty kattoikkunanauha
##   vasemmalla ja sen alla sivukäytävä pyöreine pylväineen, tumma vahattu laatta, punainen matto, teräsrunkoiset mäntypenkit, iso
##   liimapuuristi, vihreät alttaritekstiilit, teräksinen pallokynttelikkö ja urut, joiden pillit seisovat rimataustaisessa kehyksessä.
## - Paltaniemen kuvakirkko (1726, maalaukset Emanuel Granberg 1778-1781): sisäkuvat Visit Kajaanin sivulla.
## Sopimus kuten kirjastoissa: juuri lattialla, +Z = etupuoli, seinäesineen takapinta z = 0. Kirkon penkki on poikkeus: se kootaan suoraan
## huoneen mitoissa, ja istujat katsovat alttarille (-Z).

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Kartano := preload("res://scripts/kartanosali.gd")
const PUU := preload("res://shaders/kirkkopuu.gdshader")
const LAATTA := preload("res://shaders/kirkkolaatta.gdshader")
const MATTO := preload("res://shaders/kirkkomatto.gdshader")
const TIILI := preload("res://shaders/sali_seina.gdshader")

const MANTY := Color(0.83, 0.62, 0.38)  # vaalea mäntylankku (penkit)
const HONKA := Color(0.72, 0.46, 0.2)  # kellastunut lakattu paneeli ja ristikot
const TAMMI := Color(0.58, 0.39, 0.2)
const MUSTA := Color(0.09, 0.09, 0.1)  # teräsrungot
const VALKO := Color(0.93, 0.92, 0.88)

static var _mat := {}


# --- Materiaalit ----------------------------------------------------------------------------------------------------

## Puupinta kirkkopuu-varjostimella. akseli = syiden suunta (0 x, 1 y, 2 z), o = varjostimen muut uniformit.
static func puu(c: Color, akseli := 0, o := {}) -> ShaderMaterial:
	var avain := "puu|%s|%d|%s" % [c.to_html(), akseli, str(o)]
	if not _mat.has(avain):
		var m := ShaderMaterial.new()
		m.shader = PUU
		m.set_shader_parameter("vari", c)
		m.set_shader_parameter("akseli", akseli)
		for k: String in o:
			m.set_shader_parameter(k, o[k])
		_mat[avain] = m
	return _mat[avain]


static func varjostin(sh: Shader, o: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = sh
	for k: String in o:
		m.set_shader_parameter(k, o[k])
	return m


static func metalli(c: Color, karheus := 0.3, metallisuus := 0.35) -> StandardMaterial3D:
	var avain := "metalli|%s|%.2f|%.2f" % [c.to_html(), karheus, metallisuus]
	if not _mat.has(avain):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.metallic = metallisuus
		m.roughness = karheus
		_mat[avain] = m
	return _mat[avain]


## Sileä kudottu vaate (alttariliinat, sametti, tyynyt): himmeä pinta, reunoilla vaalea nukka.
static func kudos(c: Color) -> StandardMaterial3D:
	var avain := "kudos|" + c.to_html()
	if not _mat.has(avain):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.95
		m.metallic_specular = 0.2
		m.rim_enabled = true
		m.rim = 0.35
		m.rim_tint = 0.7
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mat[avain] = m
	return _mat[avain]


static func messinki() -> StandardMaterial3D:
	return metalli(Color(0.8, 0.61, 0.27), 0.28, 0.4)


static func teras() -> StandardMaterial3D:
	return metalli(MUSTA, 0.45, 0.2)


static func matta(c: Color, karheus := 0.85) -> StandardMaterial3D:
	return metalli(c, karheus, 0.0)


## Osat yhteen verkkoon materiaaleittain huoneen mitoissa: sama puupinta jatkuu osasta toiseen, ja koko ristikko on yksi piirtokutsu.
## Harmaasävy savy tekee osiin sävyeroa (kirkkopuu lukee sen pistevärinä).
class Kooste:
	var _erat := {}

	func osa(m: PrimitiveMesh, t: Transform3D, mat: Material, savy := 1.0) -> void:
		if not _erat.has(mat):
			_erat[mat] = B.Batch.new()
		_erat[mat].add(m, t, Color(savy, savy, savy))

	func laatikko(koko: Vector3, pos: Vector3, mat: Material, savy := 1.0, rot := Vector3.ZERO) -> void:
		osa(B.boxm(koko), Transform3D(Basis.from_euler(rot * PI / 180.0), pos), mat, savy)

	func lierio(r: float, h: float, pos: Vector3, mat: Material, savy := 1.0, rot := Vector3.ZERO, sivut := 12) -> void:
		osa(B.cyl(r, r, h, sivut), Transform3D(Basis.from_euler(rot * PI / 180.0), pos), mat, savy)

	## Neliötanko pisteestä toiseen (teräsrungot, vinosauvat).
	func tanko(a: Vector3, b: Vector3, t: float, mat: Material, savy := 1.0) -> void:
		var d := b - a
		var x := d.normalized().cross(Vector3.FORWARD if absf(d.normalized().z) < 0.9 else Vector3.RIGHT).normalized()
		osa(B.boxm(Vector3(t, d.length(), t)), Transform3D(Basis(x, d.normalized(), x.cross(d.normalized())), (a + b) / 2.0), mat, savy)

	func valmis(p: Node3D, nimi := "Kooste") -> Array[MeshInstance3D]:
		var out: Array[MeshInstance3D] = []
		for mat: Material in _erat:
			var mi := MeshInstance3D.new()
			mi.name = nimi
			mi.mesh = _erat[mat].commit()
			mi.material_override = mat
			p.add_child(mi)
			out.append(mi)
		return out


# --- Yhteiset pienet osat -------------------------------------------------------------------------------------------

## Kynttilä liekkeineen (juuri kynttilän alapäässä).
static func kynttila(p: Node3D, pos: Vector3, h := 0.24, r := 0.016, palaa := true) -> void:
	var m := Muoto.new()
	var steariini := matta(Color(0.97, 0.94, 0.85), 0.5)
	m.sorvi(pos, Vector3.UP, [Vector2(0, 0), Vector2(r, 0), Vector2(r, h - 0.006), Vector2(r * 0.8, h), Vector2(r * 0.35, h - 0.004), Vector2(0, h - 0.004)], steariini, 12, 50.0)
	m.tanko(pos + Vector3(0, h - 0.004, 0), pos + Vector3(0.001, h + 0.012, 0), 0.0014, matta(Color(0.08, 0.07, 0.06)), -1.0, 5)
	var mi := m.solmu(p, "Kynttila")
	if palaa:
		var l := Muoto.new()
		var y := pos + Vector3(0, h + 0.004, 0)
		l.sorvi(y, Vector3.UP, [Vector2(0, 0), Vector2(0.006, 0.006), Vector2(0.0095, 0.018), Vector2(0.0075, 0.034), Vector2(0.003, 0.05), Vector2(0, 0.058)], B.unshaded(Color(1.0, 0.72, 0.26)), 8, 80.0)
		l.sorvi(y + Vector3(0, 0.004, 0.003), Vector3.UP, [Vector2(0, 0), Vector2(0.005, 0.01), Vector2(0.004, 0.024), Vector2(0, 0.036)], B.unshaded(Color(1.0, 0.95, 0.7)), 8, 80.0)
		l.solmu(p, "Liekki").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Avoin kirja (juuri selän alla, etu +Z lukijaan): kannet, kaksi kaartuvaa sivunippua, rivit ja nauha.
static func avoin_kirja(lev := 0.34, kork := 0.24, kansi := Color(0.35, 0.08, 0.08), nuotit := false) -> Node3D:
	var n := Node3D.new()
	n.name = "Kirja"
	var m := Muoto.new()
	var paperi := matta(Color(0.95, 0.92, 0.83), 0.9)
	S.laatikko(n, Vector3(lev + 0.016, 0.006, kork + 0.016), Vector3(0, 0.003, 0), matta(kansi, 0.6))
	for sx: float in [-1.0, 1.0]:
		var renkaat := []
		for z: float in [-kork / 2.0, kork / 2.0]:
			var r := PackedVector3Array()
			for i in 9:
				var u := i / 8.0
				r.append(Vector3(sx * u * lev / 2.0, 0.008 + 0.02 * sin(PI * pow(u, 0.55)) + 0.004 * (1.0 - u), z))
			r.append(Vector3(sx * lev / 2.0, 0.006, z))
			r.append(Vector3(0, 0.006, z))
			renkaat.append(r)
		m.loft(renkaat, paperi, true, 50.0)
	m.solmu(n, "Sivut")
	var e := S.Era.new()
	for sx: float in [-1.0, 1.0]:
		for i in (6 if nuotit else 13):
			var z := -kork * 0.4 + kork * 0.8 * i / (5.0 if nuotit else 12.0)
			for k in (5 if nuotit else 1):
				e.laatikko(Vector3(lev * 0.34, 0.0004, 0.0009 if nuotit else 0.0035), Vector3(sx * lev * 0.27, 0.0275, z + k * 0.0042), Color(0.25, 0.23, 0.22), Vector3(0, 0, -sx * 5.0))
	e.valmis(n, "Rivit").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	S.laatikko(n, Vector3(0.008, 0.0012, kork * 0.62), Vector3(0.012, 0.0262, kork * 0.24), matta(Color(0.7, 0.12, 0.1)))
	return n


## Rivi virsikirjoja selät etupuolelle (+Z), leveys x0..x1 hyllyn päällä y.
static func virsikirjat(e: S.Era, x0: float, x1: float, y: float, z: float, siemen: int, kork := 0.17) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var varit := [Color(0.13, 0.12, 0.13), Color(0.36, 0.08, 0.08), Color(0.12, 0.16, 0.3), Color(0.13, 0.12, 0.13), Color(0.12, 0.25, 0.17)]
	var x := x0
	while x < x1 - 0.02:
		var t := rng.randf_range(0.02, 0.034)
		var h := kork * rng.randf_range(0.88, 1.0)
		var c: Color = varit[rng.randi() % varit.size()]
		e.laatikko(Vector3(t - 0.002, h, 0.115), Vector3(x + t / 2.0, y + h / 2.0, z), c)
		e.laatikko(Vector3(t - 0.007, h - 0.008, 0.112), Vector3(x + t / 2.0, y + h / 2.0 + 0.001, z - 0.0025), Color(0.9, 0.86, 0.76))
		e.laatikko(Vector3(t - 0.008, 0.004, 0.001), Vector3(x + t / 2.0, y + h * 0.78, z + 0.0578), Color(0.8, 0.64, 0.3))
		e.laatikko(Vector3(t - 0.008, 0.004, 0.001), Vector3(x + t / 2.0, y + h * 0.72, z + 0.0578), Color(0.8, 0.64, 0.3))
		x += t


# ====================================================================================================================
# Vaalan kirkko 1961
# ====================================================================================================================

const AUKKO_Z := [[-7.62, 0.16], [-7.28, 0.1], [-5.62, 0.14], [-5.3, 0.22], [-4.96, 0.09]]


## Salin kuori: x -6..6, z -9 (alttari)..9, pulpettikatto 7,4 m (vasen, ikkunanauha) -> 5,0 m (oikea, urut). Vasemman seinän alaosa on auki
## matalaan sivukäytävään (x -8,6..-6). Aurinko tulee vasemmalta kattoikkunanauhan sälevälien läpi: AUKKO_Z = [z, leveys].
static func vaala_kuori(p: Node3D) -> void:
	var tiili := varjostin(TIILI, {"tiili": Color(0.9, 0.89, 0.85), "tiili2": Color(0.93, 0.92, 0.885), "laasti": Color(0.83, 0.82, 0.78), "paneeli_y": -1.0, "likaa": 0.12})
	var laatta := varjostin(LAATTA, {})
	S.pinta(p, Vector3(14.9, 0.1, 18.4), Vector3(-1.3, -0.05, 0), laatta)
	S.pinta(p, Vector3(1.8, 0.012, 14.9), Vector3(0, 0.006, 1.2), varjostin(MATTO, {"puoli": Vector2(0.9, 9.0)}))
	S.pinta(p, Vector3(14.9, 7.5, 0.2), Vector3(-1.3, 3.75, -9.1), tiili)
	S.pinta(p, Vector3(14.9, 7.5, 0.2), Vector3(-1.3, 3.75, 9.1), tiili)
	S.pinta(p, Vector3(0.2, 5.3, 18.4), Vector3(6.1, 2.65, 0), tiili)
	var valko := matta(VALKO, 0.9)
	# Vasen seinä: palkkiseinä ilmanvaihtorakoineen, ikkunanauha ja sivukäytävä pylväineen.
	var k := Kooste.new()
	k.laatikko(Vector3(0.24, 2.1, 18.2), Vector3(-6.12, 3.95, 0), valko)
	k.laatikko(Vector3(0.3, 0.09, 18.2), Vector3(-6.1, 5.045, 0), valko)
	k.laatikko(Vector3(0.24, 0.2, 18.2), Vector3(-6.12, 7.34, 0), valko)
	k.laatikko(Vector3(0.02, 0.07, 17.6), Vector3(-5.995, 3.12, 0), matta(Color(0.24, 0.24, 0.24)))
	for i in 176:
		k.laatikko(Vector3(0.012, 0.07, 0.03), Vector3(-5.984, 3.12, -8.75 + i * 0.1), valko)
	for z: float in [-6.75, -3.3, 0.15, 3.6, 7.05]:
		k.lierio(0.17, 2.92, Vector3(-6.12, 1.46, z), valko, 1.0, Vector3.ZERO, 28)
	k.laatikko(Vector3(2.7, 0.12, 18.2), Vector3(-7.3, 2.98, 0), valko)
	k.valmis(p, "Vasen")
	# Sivukäytävän ulkoseinä ja ikkunat
	var ux := -8.6
	var ikk := [-6.6, -3.2, 0.2, 3.6, 7.0]
	var w := 2.2
	S.pinta(p, Vector3(0.14, 0.85, 18.2), Vector3(ux - 0.07, 0.425, 0), tiili)
	S.pinta(p, Vector3(0.14, 0.7, 18.2), Vector3(ux - 0.07, 2.6, 0), tiili)
	var z0 := -9.1
	for z: float in ikk + [9.1 + w / 2.0]:
		var z1: float = z - w / 2.0
		S.pinta(p, Vector3(0.14, 1.4, z1 - z0), Vector3(ux - 0.07, 1.55, (z0 + z1) / 2.0), tiili)
		z0 = z1 + w
	for z: float in ikk:
		var n := S.ikkuna(w, 1.4, 3, 1, Color(0.93, 0.93, 0.9), {"lauta_c": Color(0.88, 0.87, 0.83)})
		S.aseta(p, n, Vector3(ux, 0.85, z), Vector3(1, 0, 0))
	for z: float in [-4.95, -1.5, 1.95, 5.4]:
		_pallovalo_katto(p, Vector3(-7.3, 2.92, z))
	_ikkunanauha(p)
	_paneelikatto(p)
	_ristikot(p)
	_auringon_rajaus(p)


static func _pallovalo_katto(p: Node3D, pos: Vector3) -> void:
	S.osa(p, B.cyl(0.07, 0.07, 0.03, 16), pos - Vector3(0, 0.015, 0), matta(Color(0.9, 0.9, 0.88)))
	S.osa(p, B.sphere(0.13, 16), pos - Vector3(0, 0.14, 0), K.hehku(Color(1.0, 0.95, 0.86), 0.75)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Kattoikkunanauha palkkiseinän päällä: pystytolpat, kirkas taivas ja valkoiset pystysäleet, joiden väleistä aurinko pääsee sisään.
static func _ikkunanauha(p: Node3D) -> void:
	var taivas := S.laatikko(p, Vector3(0.02, 2.2, 18.2), Vector3(-6.3, 6.17, 0), B.unshaded(Color(0.95, 0.97, 1.0)))
	taivas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var k := Kooste.new()
	var tolppa := puu(HONKA, 1, {"oksia": 0.25})
	for i in 15:
		k.laatikko(Vector3(0.14, 2.2, 0.12), Vector3(-6.08, 6.17, -9.0 + i * 1.2857), tolppa, 0.94 + 0.08 * (i % 3) / 2.0)
	k.laatikko(Vector3(0.16, 0.12, 18.2), Vector3(-6.07, 5.15, 0), puu(HONKA, 2))
	k.valmis(p, "Tolpat")
	var e := S.Era.new()
	for i in 150:
		var z := -8.93 + i * 0.1192
		var auki := false
		for a: Array in AUKKO_Z:
			auki = auki or absf(z - float(a[0])) < float(a[1]) / 2.0 + 0.04
		if not auki:
			e.laatikko(Vector3(0.008, 1.96, 0.1), Vector3(-6.2, 6.2, z), Color(0.9, 0.92, 0.95), Vector3(0, 24.0, 0))
	e.valmis(p, "Saleet").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Vino paneelikatto: kapea oksainen ponttilauta salin pituussuuntaan.
static func _paneelikatto(p: Node3D) -> void:
	var mi := S.laatikko(p, Vector3(12.7, 0.12, 18.4), Vector3(0, 6.27, 0), puu(Color(0.78, 0.54, 0.27), 2, {"lauta": 0.095, "rako": 0.007, "jatko": 3.6, "oksia": 0.75, "vaihtelu": 0.16, "karheus": 0.45}))
	mi.rotation.z = -atan2(2.4, 12.0)


## Liimapuuristikot 2,6 m välein: vaakaparre ja pystyt kaksoislankkuina, yläpaarre katon alla, vinot sauvat, teräslevyt pultteineen ja ohuet
## vetotangot. Parteissa riippuvat loisteputkivalaisimet ja kaksi kaiutinta.
static func _ristikot(p: Node3D) -> void:
	var k := Kooste.new()
	var vaaka := puu(HONKA, 0, {"oksia": 0.3})
	var pysty := puu(HONKA, 1, {"oksia": 0.3})
	var rauta := metalli(Color(0.42, 0.4, 0.36), 0.5, 0.3)
	var py := 4.56
	var katto := func(x: float) -> float: return 6.14 - x * 0.2
	for i in 7:
		var z := -7.8 + i * 2.6
		var s := 0.92 + 0.12 * fmod(i * 0.37, 1.0)
		for dz: float in [-0.075, 0.075]:
			k.laatikko(Vector3(12.0, 0.2, 0.05), Vector3(0, py, z + dz), vaaka, s)
			k.laatikko(Vector3(12.2, 0.18, 0.05), Vector3(0, 6.14 - 0.1, z + dz), vaaka, s * 0.97, Vector3(0, 0, -rad_to_deg(atan2(2.4, 12.0))))
		for x: float in [-4.4, -1.8, 0.8, 3.4]:
			var ylos: float = katto.call(x) - 0.12
			k.laatikko(Vector3(0.17, ylos - py + 0.24, 0.09), Vector3(x, (ylos + py - 0.24) / 2.0, z), pysty, s * 1.03)
			for dz: float in [-1.0, 1.0]:
				k.laatikko(Vector3(0.1, 0.11, 0.008), Vector3(x, py, z + dz * 0.104), rauta)
				for q in 4:
					k.lierio(0.011, 0.012, Vector3(x + (q % 2 - 0.5) * 0.055, py + (q / 2 - 0.5) * 0.06, z + dz * 0.112), rauta, 0.6, Vector3(90, 0, 0), 6)
		for v: Array in [[-4.4, -1.8], [-1.8, 0.8], [0.8, 3.4], [3.4, 5.8]]:
			var ya: float = katto.call(v[0]) - 0.26
			k.tanko(Vector3(v[0], ya, z), Vector3(v[1], py + 0.08, z), 0.016, rauta, 0.8)
		k.tanko(Vector3(-5.9, py + 0.1, z), Vector3(-4.4, float(katto.call(-4.4)) - 0.24, z), 0.09, pysty, s)
		for x: float in [-0.62, 0.62]:
			for dz: float in [-1.0, 1.0]:
				k.laatikko(Vector3(0.52, 0.1, 0.008), Vector3(x - 0.5, py, z + dz * 0.104), rauta)
	k.valmis(p, "Ristikko")
	var valaisin := K.emali(Color(0.92, 0.92, 0.9))
	for i: int in [1, 3, 5]:
		var z := -7.8 + i * 2.6
		for x: float in [-3.1, 0.0, 3.1]:
			var y := py - 0.22
			S.laatikko(p, Vector3(1.32, 0.05, 0.2), Vector3(x, y, z), valaisin)
			for dz: float in [-0.045, 0.045]:
				S.osa(p, B.cyl(0.013, 0.013, 1.22, 8), Vector3(x, y - 0.036, z + dz), K.hehku(Color(1.0, 0.97, 0.9), 1.1), Vector3(0, 0, 90)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for sx: float in [-0.5, 0.5]:
				S.laatikko(p, Vector3(0.02, 0.1, 0.02), Vector3(x + sx, y + 0.07, z), rauta)
	for x: float in [-0.42, 0.42]:
		S.laatikko(p, Vector3(0.3, 0.44, 0.24), Vector3(x, py - 0.36, -7.66), K.emali(Color(0.88, 0.88, 0.86)))
		S.laatikko(p, Vector3(0.26, 0.4, 0.006), Vector3(x, py - 0.36, -7.538), matta(Color(0.62, 0.63, 0.63)))


## Aurinko sisään vain ikkunanauhan sälevälien kohdalta: varjon heittävä levy, jossa on kapeita rakoja. Raot etupäässä osuvat alttariseinään
## virsitaulun ja ristin väliin ja takapään raot käytävän matolle; kuoro, yleisö ja kaiutettu alttari jäävät varjoon.
static func _auringon_rajaus(p: Node3D) -> void:
	var m := B.mat(Color.BLACK)
	var varjo := func(koko: Vector3, pos: Vector3) -> void:
		S.laatikko(p, koko, pos, m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var z := -9.6
	for a: Array in AUKKO_Z + [[22.0, 0.0]]:
		var z0: float = float(a[0]) - float(a[1]) / 2.0
		varjo.call(Vector3(0.06, 16.0, z0 - z), Vector3(-6.32, 10.9, (z + z0) / 2.0))
		if a[1] > 0.0:
			var y0 := 6.05
			var y1 := 7.12
			varjo.call(Vector3(0.06, y0 - 2.9, a[1] + 0.02), Vector3(-6.32, (y0 + 2.9) / 2.0, a[0]))
			varjo.call(Vector3(0.06, 18.9 - y1, a[1] + 0.02), Vector3(-6.32, (18.9 + y1) / 2.0, a[0]))
		z = z0 + float(a[1])


## Teräsrunkoinen kirkonpenkki (x0..x1, istuimen keskilinja z, istujat katsovat -Z): mäntylankkuistuin (yläpinta 0,475), yksi lankku
## selkänojana ja mustat teräsjalat, joiden kiinnikkeet näkyvät selkänojan takana. Istuin ja selkänoja ovat omia laatikoitaan
## (läpimenotarkistus), rungot kerätään koosteeseen. Istujan selkä ulottuu enintään kohtaan z + 0,16, joten selkänojan etupinta on sen takana.
static func teraspenkki(p: Node3D, k: Kooste, x0: float, x1: float, z: float) -> void:
	var w := x1 - x0
	var cx := (x0 + x1) / 2.0
	var puu_m := puu(MANTY, 0, {"oksia": 0.42, "karheus": 0.5, "vaihtelu": 0.05})
	var kulma := 6.0
	S.pinta(p, Vector3(w, 0.045, 0.37), Vector3(cx, 0.4525, z - 0.035), puu_m)
	var selka := S.pinta(p, Vector3(w, 0.3, 0.036), Vector3(cx, 0.8, z + 0.226), puu_m)
	selka.rotation_degrees.x = kulma
	var m := teras()
	var kpl := 4
	for i in kpl:
		var x := lerpf(x0 + 0.32, x1 - 0.32, i / (kpl - 1.0))
		var ta := Vector3(x, 0.0, z + 0.215)  # takatolppa lattiasta selkänojan puoliväliin
		k.tanko(ta, Vector3(x, 0.42, z + 0.215), 0.026, m)
		k.tanko(Vector3(x, 0.42, z + 0.215), Vector3(x, 0.93, z + 0.271), 0.026, m)
		k.tanko(Vector3(x, 0.0, z - 0.15), Vector3(x, 0.42, z - 0.15), 0.026, m)
		k.laatikko(Vector3(0.026, 0.026, 0.4), Vector3(x, 0.417, z + 0.03), m)
		k.laatikko(Vector3(0.022, 0.022, 0.34), Vector3(x, 0.14, z + 0.03), m)
		for y: float in [0.72, 0.88]:
			var zz := z + 0.226 + 0.02 + (y - 0.8) * tan(deg_to_rad(kulma))
			k.laatikko(Vector3(0.11, 0.032, 0.005), Vector3(x, y, zz), m, 1.0, Vector3(kulma, 0, 0))
			for sx: float in [-0.04, 0.04]:
				k.lierio(0.007, 0.008, Vector3(x + sx, y, zz + 0.005), metalli(Color(0.5, 0.5, 0.5), 0.35, 0.4), 1.0, Vector3(90, 0, 0), 8)
		for zz: float in [z - 0.15, z + 0.215]:
			k.lierio(0.02, 0.008, Vector3(x, 0.004, zz), m, 1.0, Vector3.ZERO, 10)


## Alttariseinän iso risti: kolme liimapuulamellia, keskimmäinen vähän takana (tumma ura keskellä). Juuri seinässä ristin alapäässä.
static func liimapuuristi(h := 2.2, lev := 1.36, poikki := 1.62) -> Node3D:
	var n := Node3D.new()
	n.name = "Risti"
	for a: float in [-1.0, 0.0, 1.0]:
		var c := Color(0.8, 0.57, 0.3) if a != 0.0 else Color(0.47, 0.29, 0.14)
		var syv := 0.09 if a != 0.0 else 0.066
		S.osa(n, B.boxm(Vector3(0.05, h, syv)), Vector3(a * 0.05, h / 2.0, 0.02 + syv / 2.0), puu(c, 1, {"oksia": 0.0, "karheus": 0.4}))
		S.osa(n, B.boxm(Vector3(lev, 0.05, syv)), Vector3(0, poikki + a * 0.05, 0.022 + syv / 2.0), puu(c, 0, {"oksia": 0.0, "karheus": 0.4}))
	S.laatikko(n, Vector3(0.12, 0.12, 0.03), Vector3(0, poikki, 0.01), teras())
	S.laatikko(n, Vector3(0.1, 0.1, 0.03), Vector3(0, 0.4, 0.01), teras())
	return n


## Alttaripöytä: musta teräsrunko, puukansi, valkoinen liina ja vihreä kudottu antependium. Kannen yläpinta 1,25 - y (y = korokkeen pinta).
static func alttaripoyta(kork := 0.93, lev := 2.3, syv := 0.9) -> Node3D:
	var n := Node3D.new()
	n.name = "Alttaripoyta"
	var k := Kooste.new()
	var m := teras()
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.laatikko(Vector3(0.05, kork - 0.04, 0.05), Vector3(sx * (lev / 2.0 - 0.06), (kork - 0.04) / 2.0, sz * (syv / 2.0 - 0.06)), m)
		k.laatikko(Vector3(0.04, 0.04, syv - 0.16), Vector3(sx * (lev / 2.0 - 0.06), 0.12, 0), m)
	for sz: float in [-1.0, 1.0]:
		k.laatikko(Vector3(lev - 0.16, 0.05, 0.04), Vector3(0, kork - 0.07, sz * (syv / 2.0 - 0.06)), m)
	k.laatikko(Vector3(lev - 0.16, 0.04, 0.04), Vector3(0, 0.12, -(syv / 2.0 - 0.06)), m)
	k.valmis(n, "Runko")
	S.osa(n, B.boxm(Vector3(lev, 0.045, syv)), Vector3(0, kork - 0.0225, 0), puu(Color(0.7, 0.48, 0.26), 0, {"oksia": 0.0, "karheus": 0.4}))
	# Liina: kannen päällä, etureunan yli kapeana kaistana
	var liina := kudos(Color(0.95, 0.94, 0.9))
	S.laatikko(n, Vector3(lev - 0.3, 0.005, syv + 0.012), Vector3(0, kork + 0.003, 0), liina)
	S.laatikko(n, Vector3(lev - 0.3, 0.1, 0.005), Vector3(0, kork - 0.045, syv / 2.0 + 0.006), liina)
	var e := S.Era.new()
	for i in 66:
		e.laatikko(Vector3(0.008, 0.028, 0.002), Vector3(-(lev - 0.32) / 2.0 + i * (lev - 0.32) / 65.0, kork - 0.108, syv / 2.0 + 0.0065), Color(0.93, 0.92, 0.87))
	e.valmis(n, "Hapsut")
	_antependium(n, lev - 0.24, kork - 0.3, Vector3(0, (kork - 0.3) / 2.0 + 0.18, syv / 2.0 - 0.055))
	return n


## Vihreä kudottu alttarivaate: loimiraidat, vaaleammat vyöt ja kullanväriset tähkät ristin ympärillä.
static func _antependium(p: Node3D, lev: float, kork: float, pos: Vector3) -> void:
	var n := Node3D.new()
	n.position = pos
	p.add_child(n)
	S.laatikko(n, Vector3(lev, kork, 0.008), Vector3.ZERO, kudos(Color(0.27, 0.45, 0.17)))
	var e := S.Era.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 61
	var x := -lev / 2.0 + 0.02
	while x < lev / 2.0 - 0.02:  # loimiraidat epätasaisin välein
		var w := rng.randf_range(0.006, 0.03)
		var c := Color(0.2, 0.36, 0.13).lerp(Color(0.52, 0.63, 0.24), rng.randf())
		e.laatikko(Vector3(w, kork - 0.004, 0.001), Vector3(x, 0, 0.0045), c)
		x += w + rng.randf_range(0.012, 0.05)
	var kulta := Color(0.83, 0.68, 0.3)
	e.laatikko(Vector3(0.034, 0.34, 0.003), Vector3(0, 0.0, 0.006), kulta)
	e.laatikko(Vector3(0.21, 0.034, 0.003), Vector3(0, 0.065, 0.006), kulta)
	for sx: float in [-1.0, 1.0]:  # tähkät
		for t in 3:
			var x0 := sx * (0.2 + t * 0.09)
			var y0 := -0.17
			var kal := sx * (0.1 + t * 0.12)
			var pit := 0.3 - t * 0.045
			e.laatikko(Vector3(0.006, pit, 0.002), Vector3(x0 + sin(kal) * pit / 2.0, y0 + pit / 2.0, 0.006), kulta.darkened(0.1), Vector3(0, 0, -rad_to_deg(kal)))
			for i in 7:
				for s2: float in [-1.0, 1.0]:
					var u := pit * 0.55 + i * 0.024
					e.laatikko(Vector3(0.011, 0.026, 0.003), Vector3(x0 + sin(kal) * u + s2 * 0.011, y0 + cos(kal) * u, 0.0065), kulta.lightened(0.08 * (i % 2)), Vector3(0, 0, -rad_to_deg(kal) - s2 * 26.0))
	e.valmis(n, "Kudos").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Matala messinkinen kynttilänjalka: laakea lautanen, pallo ja holkki.
static func kynttilanjalka(p: Node3D, pos: Vector3, h := 0.12, r := 0.075, mat: Material = null) -> void:
	var m := Muoto.new()
	m.sorvi(pos, Vector3.UP, [Vector2(0, 0), Vector2(r, 0), Vector2(r, h * 0.05), Vector2(r * 0.82, h * 0.1), Vector2(r * 0.3, h * 0.16), Vector2(r * 0.2, h * 0.3), Vector2(r * 0.42, h * 0.42),
		Vector2(r * 0.5, h * 0.52), Vector2(r * 0.42, h * 0.62), Vector2(r * 0.18, h * 0.72), Vector2(r * 0.22, h * 0.82), Vector2(r * 0.58, h * 0.88), Vector2(r * 0.6, h * 0.92), Vector2(r * 0.3, h * 0.94),
		Vector2(r * 0.3, h), Vector2(0, h)], mat if mat != null else messinki(), 20)
	m.solmu(p, "Kynttilanjalka")


## Pieni pöytäkrusifiksi: jalusta ja risti.
static func poytaristi(p: Node3D, pos: Vector3, h := 0.3) -> void:
	var m := messinki()
	S.osa(p, B.cyl(0.03, 0.06, 0.03, 18), pos + Vector3(0, 0.015, 0), m)
	S.laatikko(p, Vector3(0.016, h, 0.01), pos + Vector3(0, 0.03 + h / 2.0, 0), m)
	S.laatikko(p, Vector3(h * 0.55, 0.016, 0.01), pos + Vector3(0, 0.03 + h * 0.68, 0), m)


## Alttarikaide: puinen käsijohde, mustat terästolpat ja vaakaputki (x0..x1, juuri kaiteen linjalla korokkeen tai lattian tasossa y0).
static func alttarikaide(p: Node3D, k: Kooste, x0: float, x1: float, z: float, y0: float, yla := 0.95) -> void:
	S.pinta(p, Vector3(x1 - x0, 0.05, 0.13), Vector3((x0 + x1) / 2.0, yla - 0.025, z), puu(Color(0.76, 0.53, 0.28), 0, {"oksia": 0.0, "karheus": 0.4}))
	var kpl := maxi(2, roundi((x1 - x0) / 0.62))
	for i in kpl + 1:
		var x := lerpf(x0 + 0.05, x1 - 0.05, float(i) / kpl)
		k.laatikko(Vector3(0.03, yla - 0.05 - y0, 0.03), Vector3(x, (yla - 0.05 + y0) / 2.0, z), teras())
		k.lierio(0.032, 0.008, Vector3(x, y0 + 0.004, z), teras())
	k.laatikko(Vector3(x1 - x0 - 0.1, 0.02, 0.02), Vector3((x0 + x1) / 2.0, yla - 0.2, z), teras())


## Lukupulpetti: vino puukansi reunalistoineen, musta teräsrunko, vihreä tekstiili edessä (+Z), avoin kirja, mikrofoni ja lukulamppu.
static func lukupulpetti() -> Node3D:
	var n := Node3D.new()
	n.name = "Lukupulpetti"
	var k := Kooste.new()
	var m := teras()
	for sx: float in [-1.0, 1.0]:
		k.laatikko(Vector3(0.04, 1.06, 0.04), Vector3(sx * 0.33, 0.53, 0.17), m)
		k.laatikko(Vector3(0.04, 1.14, 0.04), Vector3(sx * 0.33, 0.57, -0.17), m)
		k.laatikko(Vector3(0.04, 0.04, 0.5), Vector3(sx * 0.33, 0.02, 0), m)
	k.laatikko(Vector3(0.66, 0.03, 0.03), Vector3(0, 0.3, -0.17), m)
	k.valmis(n, "Runko")
	var honka := puu(Color(0.7, 0.46, 0.23), 0, {"oksia": 0.0, "karheus": 0.4})
	S.osa(n, B.boxm(Vector3(0.78, 0.14, 0.42)), Vector3(0, 1.09, 0), honka)
	var kansi := Node3D.new()  # lukija seisoo -Z-puolella: kansi laskee häneen päin
	kansi.position = Vector3(0, 1.2, 0)
	kansi.rotation_degrees.x = -14.0
	n.add_child(kansi)
	S.osa(kansi, B.boxm(Vector3(0.8, 0.028, 0.48)), Vector3.ZERO, honka)
	S.osa(kansi, B.boxm(Vector3(0.8, 0.03, 0.02)), Vector3(0, 0.028, -0.23), honka)
	var kirja := avoin_kirja(0.4, 0.28)
	kirja.position = Vector3(0, 0.014, 0.0)
	kirja.rotation.y = PI
	kansi.add_child(kirja)
	K.putkiketju(n, [Vector3(0.3, 1.22, 0.1), Vector3(0.3, 1.36, 0.1), Vector3(0.26, 1.45, 0.05), Vector3(0.17, 1.48, -0.02)], 0.006, m, 8)
	S.osa(n, B.cyl(0.014, 0.018, 0.07, 10), Vector3(0.14, 1.475, -0.045), m, Vector3(0, 40, 70))
	K.putkiketju(n, [Vector3(-0.3, 1.22, 0.14), Vector3(-0.3, 1.42, 0.14), Vector3(-0.22, 1.46, 0.1)], 0.007, m, 8)
	S.laatikko(n, Vector3(0.3, 0.025, 0.05), Vector3(-0.08, 1.46, 0.09), m)
	var v := Node3D.new()
	n.add_child(v)
	S.laatikko(v, Vector3(0.6, 0.72, 0.007), Vector3(0, 0.66, 0.196), kudos(Color(0.27, 0.45, 0.17)))
	var e := S.Era.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var x := -0.28
	while x < 0.27:
		var w := rng.randf_range(0.006, 0.026)
		e.laatikko(Vector3(w, 0.716, 0.001), Vector3(x, 0.66, 0.2005), Color(0.2, 0.36, 0.13).lerp(Color(0.52, 0.63, 0.24), rng.randf()))
		x += w + rng.randf_range(0.01, 0.04)
	var kulta := Color(0.83, 0.68, 0.3)
	e.laatikko(Vector3(0.026, 0.3, 0.002), Vector3(0, 0.7, 0.202), kulta)
	e.laatikko(Vector3(0.18, 0.026, 0.002), Vector3(0, 0.76, 0.202), kulta)
	for i in 31:
		e.laatikko(Vector3(0.006, 0.03, 0.002), Vector3(-0.29 + i * 0.0193, 0.287, 0.196), Color(0.72, 0.62, 0.3))
	e.valmis(v, "Kudos").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Pallokynttelikkö: teräsrenkaista koottu pallo kolmijalalla, renkailla kynttilöitä (esirukouskynttelikkö).
static func pallokynttelikko(r := 0.34) -> Node3D:
	var n := Node3D.new()
	n.name = "Pallokynttelikko"
	var m := Muoto.new()
	var t := teras()
	var kesk := Vector3(0, 1.02, 0)
	var rengas := func(c: Vector3, u: Vector3, v: Vector3) -> void:
		var pts: Array = []
		for i in 28:
			var a := i * TAU / 28.0
			pts.append(c + u * cos(a) + v * sin(a))
		m.putki(pts, 0.006, t, 6, 1, true)
	for i in 3:
		var a := i * PI / 3.0
		rengas.call(kesk, Vector3(cos(a), 0, sin(a)) * r, Vector3(0, r, 0))
	var paikat: Array[Vector3] = []
	for y: float in [-0.5, 0.0, 0.55]:
		var rr := r * sqrt(1.0 - y * y)
		rengas.call(kesk + Vector3(0, y * r, 0), Vector3(rr, 0, 0), Vector3(0, 0, rr))
		for i in (8 if y == 0.0 else 6):
			var a := i * TAU / (8.0 if y == 0.0 else 6.0) + 0.3
			paikat.append(kesk + Vector3(cos(a) * rr, y * r, sin(a) * rr))
	for i in 3:
		var a := i * TAU / 3.0 + 0.5
		m.tanko(Vector3(cos(a) * 0.3, 0.0, sin(a) * 0.3), kesk + Vector3(cos(a) * 0.05, -r + 0.01, sin(a) * 0.05), 0.011, t, -1.0, 8)
	m.tanko(kesk - Vector3(0, r, 0), kesk + Vector3(0, r, 0), 0.007, t, -1.0, 8)
	for q in paikat:
		m.sorvi(q, Vector3.UP, [Vector2(0, 0), Vector2(0.028, 0.004), Vector2(0.03, 0.012), Vector2(0, 0.01)], t, 10)
	m.solmu(n, "Runko")
	for i in paikat.size():
		kynttila(n, paikat[i] + Vector3(0, 0.01, 0), 0.03 if i % 3 != 1 else 0.022, 0.016, i % 4 != 2)
	kynttila(n, kesk + Vector3(0, r, 0), 0.16, 0.022)
	return n


## Korkea lattiamaljakko savesta (juuri lattialla): koivunoksat lisätään päälle koivunoksat():lla.
static func lattiamaljakko(h := 0.42, c := Color(0.8, 0.78, 0.72)) -> Node3D:
	var n := Node3D.new()
	n.name = "Maljakko"
	var m := Muoto.new()
	var savi := K.emali(c)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(0.085, 0), Vector2(0.1, 0.012), Vector2(0.135, h * 0.35), Vector2(0.14, h * 0.55), Vector2(0.115, h * 0.82), Vector2(0.092, h * 0.93), Vector2(0.105, h),
		Vector2(0.092, h - 0.004), Vector2(0.08, h * 0.9), Vector2(0, h * 0.88)], savi, 26)
	m.sorvi(Vector3(0, h * 0.6, 0), Vector3.UP, [Vector2(0.139, 0), Vector2(0.142, 0.003), Vector2(0.139, 0.03), Vector2(0.135, 0.033)], K.emali(Color(0.28, 0.4, 0.46)), 26)
	m.solmu(n, "Savi")
	return n


## Koivunoksien tuohi ja sivuoksat. Lehdet asettaa kutsuja (lehtipisteet samasta satunnaissarjasta kuin ennen).
static func koivunoksa(m: Muoto, tyvi: Vector3, karki: Vector3, siemen: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var tuohi := matta(Color(0.82, 0.8, 0.75), 0.8)
	var ruskea := matta(Color(0.33, 0.24, 0.18), 0.9)
	var d := karki - tyvi
	var mutka := tyvi + d * 0.5 + Vector3(rng.randf_range(-0.03, 0.03), 0, rng.randf_range(-0.03, 0.03))
	m.putki([tyvi, mutka, karki], func(t: float) -> float: return lerpf(0.011, 0.004, t), tuohi, 7, 6)
	for i in 7:
		var u := 0.42 + i * 0.09
		var a := i * 2.4 + rng.randf()
		var q := tyvi.lerp(karki, u)
		m.putki([q, q + Vector3(cos(a) * 0.06, 0.07, sin(a) * 0.05), q + Vector3(cos(a) * 0.13, 0.1, sin(a) * 0.1)], func(t: float) -> float: return lerpf(0.004, 0.0015, t), ruskea, 5, 3)


## Virsitaulun kehys (kyltit asettaa kutsuja sen päälle): tammilevy, profiloitu kehys, vaakaurat numerolaatoille ja otsalista.
## Juuri taulun keskellä seinässä, koko w x h.
static func virsitaulun_kehys(w := 0.9, h := 1.3) -> Node3D:
	var n := Node3D.new()
	n.name = "Virsitaulu"
	S.osa(n, B.boxm(Vector3(w, h, 0.03)), Vector3(0, 0, 0.015), puu(Color(0.4, 0.26, 0.14), 1, {"lauta": 0.15, "rako": 0.003, "oksia": 0.0}))
	var kv := Color(0.6, 0.4, 0.21)
	for sx: float in [-1.0, 1.0]:
		S.osa(n, B.boxm(Vector3(0.05, h + 0.06, 0.05)), Vector3(sx * (w / 2.0 + 0.005), 0, 0.025), puu(kv, 1, {"oksia": 0.0}))
		S.osa(n, B.boxm(Vector3(0.018, h, 0.012)), Vector3(sx * (w / 2.0 - 0.03), 0, 0.034), puu(kv.darkened(0.25), 1, {"oksia": 0.0}))
	for sy: float in [-1.0, 1.0]:
		S.osa(n, B.boxm(Vector3(w + 0.06, 0.05, 0.05)), Vector3(0, sy * (h / 2.0 + 0.005), 0.026), puu(kv, 0, {"oksia": 0.0}))
	S.osa(n, B.boxm(Vector3(w + 0.14, 0.03, 0.08)), Vector3(0, h / 2.0 + 0.043, 0.04), puu(kv, 0, {"oksia": 0.0}))
	for y: float in [-0.27, -0.31, -0.55]:  # urat, joihin numerolaatat työnnetään
		S.osa(n, B.boxm(Vector3(w - 0.1, 0.016, 0.016)), Vector3(0, y, 0.036), puu(kv, 0, {"oksia": 0.0}))
	return n


## Lakattu laakaovi alttariseinällä (juuri aukon keskellä lattialla, seinän sisäpinta z = 0).
static func laakaovi(w := 0.86, h := 2.08) -> Node3D:
	var n := Node3D.new()
	n.name = "Ovi"
	S.osa(n, B.boxm(Vector3(w, h, 0.03)), Vector3(0, h / 2.0, 0.005), puu(Color(0.8, 0.55, 0.27), 1, {"oksia": 0.12, "karheus": 0.4, "lauta": 0.29, "rako": 0.001, "vaihtelu": 0.06}))
	var kv := puu(Color(0.74, 0.5, 0.25), 1, {"oksia": 0.0})
	for sx: float in [-1.0, 1.0]:
		S.osa(n, B.boxm(Vector3(0.055, h + 0.055, 0.035)), Vector3(sx * (w / 2.0 + 0.0275), (h + 0.055) / 2.0, 0.0175), kv)
	S.osa(n, B.boxm(Vector3(w, 0.055, 0.035)), Vector3(0, h + 0.0275, 0.0175), puu(Color(0.74, 0.5, 0.25), 0, {"oksia": 0.0}))
	S.osa(n, B.cyl(0.024, 0.024, 0.008, 14), Vector3(w / 2.0 - 0.07, 1.02, 0.024), K.rosteri(), Vector3(90, 0, 0))
	K.putkiketju(n, [Vector3(w / 2.0 - 0.07, 1.02, 0.02), Vector3(w / 2.0 - 0.07, 1.02, 0.065), Vector3(w / 2.0 - 0.19, 1.02, 0.065)], 0.009, K.rosteri(), 8)
	S.laatikko(n, Vector3(w, 0.02, 0.04), Vector3(0, 0.01, 0.01), K.rosteri())
	return n


## Valkoinen pallolampetti seinällä (juuri seinässä).
static func pallolampetti() -> Node3D:
	var n := Node3D.new()
	n.name = "Pallolampetti"
	var m := messinki()
	S.osa(n, B.cyl(0.045, 0.045, 0.016, 18), Vector3(0, 0, 0.008), m, Vector3(90, 0, 0))
	K.putkiketju(n, [Vector3(0, 0, 0.01), Vector3(0, 0, 0.13), Vector3(0, 0.04, 0.16)], 0.007, m, 8)
	S.osa(n, B.cyl(0.03, 0.022, 0.03, 14), Vector3(0, 0.055, 0.16), m)
	S.osa(n, B.sphere(0.115, 18), Vector3(0, 0.17, 0.16), K.hehku(Color(1.0, 0.94, 0.84), 0.85)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Kudottu seinätekstiili (ryijy) tangossa: villan sävyt ruutuina ja keskellä nousevien liekkien rivi. Juuri yläreunan keskellä seinässä.
static func seinaryijy(lev := 0.72, pit := 1.7) -> Node3D:
	var n := Node3D.new()
	n.name = "Ryijy"
	var e := S.Era.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1961
	var sx := 18
	var sy := 42
	var r := Vector2(lev / sx, pit / sy)
	for j in sy:
		for i in sx:
			var u := absf(i - (sx - 1) / 2.0) / (sx / 2.0)
			var v := fmod(float(j), 7.0) / 7.0
			var c := Color(0.84, 0.77, 0.62)
			var liekki := 0.62 * sin(PI * clampf(v * 1.1, 0.0, 1.0))
			if j > 2 and j < sy - 3:
				if u < liekki * 0.45:
					c = Color(0.45, 0.13, 0.09)
				elif u < liekki:
					c = Color(0.66, 0.34, 0.15)
				elif u > 0.88:
					c = Color(0.5, 0.38, 0.26)
			c = c.lightened(rng.randf() * 0.1).darkened(rng.randf() * 0.12)
			e.laatikko(Vector3(r.x * 0.96, r.y * 0.97, 0.014 + rng.randf() * 0.005), Vector3((i - (sx - 1) / 2.0) * r.x, -0.03 - (j + 0.5) * r.y, 0.014), c)
	for i in 36:
		e.laatikko(Vector3(0.007, 0.09, 0.006), Vector3((i - 17.5) * lev / 36.0, -0.03 - pit - 0.045, 0.012), Color(0.8, 0.73, 0.58), Vector3(0, 0, rng.randf_range(-5.0, 5.0)))
	e.valmis(n, "Nukka")
	S.osa(n, B.cyl(0.013, 0.013, lev + 0.12, 12), Vector3(0, -0.015, 0.022), K.puu(Color(0.4, 0.26, 0.14)), Vector3(0, 0, 90))
	return n


# --- Urut -----------------------------------------------------------------------------------------------------------

## Tinapilli (juuri jalan kärjessä): kartiojalka, suu litistettyine huulineen ja lieriörunko. kaikki yhteen Muotoon.
static func _pilli(m: Muoto, pos: Vector3, h: float, r: float, tina: Material, tumma: Material, huuli: Material) -> void:
	var jalka := 0.2 + r * 1.6
	m.sorvi(pos, Vector3.UP, [Vector2(0, 0), Vector2(0.012, 0), Vector2(r, jalka), Vector2(r, h), Vector2(r * 0.9, h), Vector2(r * 0.9, h - 0.05), Vector2(0, h - 0.05)], tina, 18, 30.0)
	m.sorvi(pos + Vector3(0, jalka - 0.004, 0), Vector3.UP, [Vector2(r, 0), Vector2(r * 1.035, 0.002), Vector2(r * 1.035, 0.006), Vector2(r, 0.008)], huuli, 18, 30.0)
	var w := r * 0.68
	var suu := r * 0.42
	var z0 := r * 0.6
	var z1 := r * 1.02
	var levy := func(q: Array, mat: Material, zz: float) -> void:
		var a := PackedVector3Array()
		var b := PackedVector3Array()
		for v: Vector2 in q:
			a.append(pos + Vector3(v.x, v.y, z0))
			b.append(pos + Vector3(v.x, v.y, zz))
		m.loft([a, b], mat, true, 20.0)
	levy.call([Vector2(-w, jalka + 0.008), Vector2(w, jalka + 0.008), Vector2(w, jalka + 0.008 + suu), Vector2(-w, jalka + 0.008 + suu)], tumma, r * 0.99)
	var y := jalka + 0.008 + suu
	levy.call([Vector2(-w, y), Vector2(w, y), Vector2(w * 0.86, y + r * 1.4), Vector2(0, y + r * 2.5), Vector2(-w * 0.86, y + r * 1.4)], huuli, z1)
	levy.call([Vector2(-w * 0.9, jalka - r * 1.3), Vector2(0, jalka - r * 2.0), Vector2(w * 0.9, jalka - r * 1.3), Vector2(w, jalka - 0.002), Vector2(-w, jalka - 0.002)], huuli, r * 0.985)


## Urkujen julkisivu (juuri lattialla seinässä, etupinta z = syv): paneloitu tammikaappi, sen päällä avoin pillikenttä rimataustaa vasten
## (tinapillit ryhmittäin, välissä valkoisia puupillejä kuten esikuvassa) ja kehys kattolistoineen. Kaapin yläpinta y = kaappi.
static func urkujulkisivu(lev := 2.6, kaappi := 2.0, kork := 3.8, syv := 1.05) -> Node3D:
	var n := Node3D.new()
	n.name = "Urut"
	var k := Kooste.new()
	var pysty := puu(TAMMI, 1, {"oksia": 0.0, "karheus": 0.42, "vaihtelu": 0.05})
	var vaaka := puu(TAMMI, 0, {"oksia": 0.0, "karheus": 0.42, "vaihtelu": 0.05})
	var peili := puu(TAMMI.lightened(0.06), 1, {"oksia": 0.0, "lauta": 0.075, "rako": 0.005, "karheus": 0.45})
	# Kaappi: runko, peilit kehyksissä, jalusta ja välilista
	k.laatikko(Vector3(lev - 0.05, kaappi - 0.06, syv - 0.05), Vector3(0, kaappi / 2.0, (syv - 0.05) / 2.0), peili, 0.96)
	k.laatikko(Vector3(lev + 0.02, 0.14, syv + 0.012), Vector3(0, 0.07, syv / 2.0), vaaka, 0.8)
	k.laatikko(Vector3(lev, 0.12, 0.05), Vector3(0, kaappi - 0.06, syv - 0.025), vaaka)
	for i in 5:
		k.laatikko(Vector3(0.1, kaappi - 0.24, 0.05), Vector3(lerpf(-lev / 2.0 + 0.05, lev / 2.0 - 0.05, i / 4.0), 0.14 + (kaappi - 0.24) / 2.0, syv - 0.025), pysty, 1.0 + 0.03 * (i % 2))
	k.laatikko(Vector3(lev, 0.08, 0.046), Vector3(0, 1.16, syv - 0.026), vaaka, 1.02)
	for z: float in [0.05, syv - 0.075]:
		for sx: float in [-1.0, 1.0]:
			k.laatikko(Vector3(0.05, kaappi - 0.14, 0.1), Vector3(sx * (lev / 2.0 - 0.024), 0.14 + (kaappi - 0.14) / 2.0, z), pysty)
	k.laatikko(Vector3(lev + 0.08, 0.035, syv + 0.05), Vector3(0, kaappi + 0.0175, syv / 2.0 + 0.012), vaaka, 1.05)
	k.laatikko(Vector3(lev + 0.04, 0.03, syv + 0.03), Vector3(0, kaappi - 0.015, syv / 2.0 + 0.008), vaaka, 0.85)
	# Pillikentän kehys
	var y0 := kaappi + 0.035
	for sx: float in [-1.0, 1.0]:
		k.laatikko(Vector3(0.09, kork - y0 - 0.12, syv - 0.02), Vector3(sx * (lev / 2.0 - 0.045), (y0 + kork - 0.12) / 2.0, (syv - 0.02) / 2.0), pysty)
	k.laatikko(Vector3(lev + 0.02, 0.1, syv), Vector3(0, kork - 0.07, syv / 2.0), vaaka)
	k.laatikko(Vector3(lev + 0.1, 0.03, syv + 0.06), Vector3(0, kork - 0.005, syv / 2.0 + 0.015), vaaka, 1.06)
	k.laatikko(Vector3(lev - 0.18, 0.09, 0.4), Vector3(0, y0 + 0.045, syv - 0.3), vaaka, 0.9)  # pillitukki
	k.laatikko(Vector3(lev - 0.18, 0.05, 0.03), Vector3(0, y0 + 0.7, syv - 0.42), vaaka, 0.75)  # pillien tukirima
	k.valmis(n, "Kaappi")
	# Rimatausta: tumma aukko ja kapeat pystyrimat
	S.laatikko(n, Vector3(lev - 0.18, kork - y0 - 0.1, 0.02), Vector3(0, (y0 + kork - 0.1) / 2.0, 0.4), matta(Color(0.1, 0.075, 0.05)))
	var rimat := Kooste.new()
	var rima := puu(Color(0.5, 0.36, 0.2), 1, {"oksia": 0.0, "karheus": 0.7})
	var kpl := int((lev - 0.2) / 0.036)
	for i in kpl:
		rimat.laatikko(Vector3(0.02, kork - y0 - 0.12, 0.03), Vector3((i - (kpl - 1) / 2.0) * 0.036, (y0 + kork - 0.12) / 2.0, 0.425), rima, 0.85 + 0.3 * fmod(i * 0.618, 1.0))
	rimat.valmis(n, "Rimat")
	# Pillit: [laji (0 tina, 1 puu), korkeus, säde]
	var tina := metalli(Color(0.7, 0.71, 0.73), 0.32, 0.55)
	var huuli := metalli(Color(0.82, 0.83, 0.84), 0.26, 0.5)
	var tumma := matta(Color(0.05, 0.05, 0.055))
	var valkopuu := matta(Color(0.9, 0.89, 0.84), 0.6)
	var rivi := [[0, 0.78, 0.042], [0, 0.88, 0.046], [0, 1.0, 0.05], [1, 1.18, 0.044], [0, 1.22, 0.058], [0, 1.36, 0.064], [0, 1.5, 0.07], [0, 1.44, 0.066], [0, 1.3, 0.06],
		[1, 1.26, 0.046], [0, 1.18, 0.056], [0, 1.3, 0.06], [0, 1.1, 0.052], [1, 1.0, 0.042], [0, 0.94, 0.048], [0, 0.84, 0.043]]
	var summa := 0.0
	for q: Array in rivi:
		summa += float(q[2]) * 2.0
	var vali := (lev - 0.24 - summa) / rivi.size()
	var x := -(lev - 0.24) / 2.0 + vali / 2.0
	var m := Muoto.new()
	for q: Array in rivi:
		var r: float = q[2]
		var pos := Vector3(x + r, y0 + 0.088, syv - 0.22)
		if q[0] == 0:
			_pilli(m, pos, q[1], r, tina, tumma, huuli)
		else:
			S.laatikko(n, Vector3(r * 2.0, float(q[1]) - 0.1, r * 2.3), pos + Vector3(0, 0.1 + (float(q[1]) - 0.1) / 2.0, 0), valkopuu)
			S.osa(n, B.cyl(r * 0.5, 0.012, 0.1, 10), pos + Vector3(0, 0.05, 0), valkopuu)
			S.laatikko(n, Vector3(r * 1.5, 0.022, 0.004), pos + Vector3(0, 0.26, r * 1.16), tumma)
			S.laatikko(n, Vector3(r * 2.06, 0.06, 0.012), pos + Vector3(0, 0.205, r * 1.16), matta(Color(0.8, 0.78, 0.7), 0.6))
		x += r * 2.0 + vali
	m.solmu(n, "Pillit")
	return n


## Soittopöytä urkukaapin edessä huoneen mitoissa: ox = keskilinja, ky ja kz = alemman sormion koskettimien yläpinta ja keskilinja (kanttorin
## ranteista), takana = kaapin etupinta (z). Kaksi sormiota, rekisterinupit, jalkio (keskellä kanttorin kengät, siksi pitkät koskettimet vain
## sivuilla), nuottiteline ja hyllyllä virsikirjoja. Käsien lähellä kaikki on perusmuotoina.
static func soittopoyta(p: Node3D, ox: float, ky: float, kz: float, takana: float) -> void:
	var mah := Color(0.4, 0.21, 0.11)
	var pv := puu(mah, 0, {"oksia": 0.0, "karheus": 0.35, "vaihtelu": 0.04})
	var pp := puu(mah, 1, {"oksia": 0.0, "karheus": 0.35, "vaihtelu": 0.04})
	var etu := kz + 0.115
	var runko_z := kz - 0.3  # polvitilan takaseinä ja yläosan etupinta
	var osa := func(koko: Vector3, pos: Vector3, m: Material) -> void:
		S.pinta(p, koko, pos, m)
	osa.call(Vector3(1.42, ky - 0.08, runko_z - takana), Vector3(ox, (ky - 0.08) / 2.0, (runko_z + takana) / 2.0), pp)
	for sx: float in [-1.0, 1.0]:  # posket
		osa.call(Vector3(0.045, ky + 0.03, etu - takana), Vector3(ox + sx * 0.7325, (ky + 0.03) / 2.0, (etu + takana) / 2.0), pp)
		osa.call(Vector3(0.045, 0.5, runko_z + 0.04 - takana), Vector3(ox + sx * 0.7325, ky + 0.27, (runko_z + 0.04 + takana) / 2.0), pp)
	osa.call(Vector3(1.42, 0.035, etu - takana), Vector3(ox, ky - 0.055, (etu + takana) / 2.0), pv)
	osa.call(Vector3(1.42, 0.49, runko_z - takana), Vector3(ox, ky + 0.265, (runko_z + takana) / 2.0), pv)
	osa.call(Vector3(1.54, 0.032, runko_z + 0.08 - takana), Vector3(ox, ky + 0.536, (runko_z + 0.08 + takana) / 2.0), pv)
	osa.call(Vector3(0.84, 0.028, 0.018), Vector3(ox, ky - 0.024, etu - 0.012), pv)
	# Sormiot: 33 valkoista kosketinta (56 ääntä), mustat kahden ja kolmen ryhmissä
	var e := S.Era.new()
	var kl := 0.0236
	var norsu := Color(0.94, 0.91, 0.82)
	for s in 2:
		var y := ky + s * 0.066
		var zk := kz + 0.005 - s * 0.128
		var syv := 0.19 if s == 0 else 0.135
		for i in 33:
			var x := ox + (i - 16.0) * kl
			e.laatikko(Vector3(kl - 0.0014, 0.018, syv), Vector3(x, y - 0.009, zk), norsu.darkened(0.03 * (i % 3)))
			if i < 32 and not (i % 7 in [2, 6]):
				e.laatikko(Vector3(0.0125, 0.012, syv * 0.6), Vector3(x + kl / 2.0, y + 0.006, zk - syv * 0.2), Color(0.06, 0.05, 0.05))
		if s == 1:
			S.pinta(p, Vector3(0.84, 0.028, 0.135), Vector3(ox, y - 0.032, zk), pv)
	e.valmis(p, "Sormiot")
	# Rekisterinupit sormioiden sivuilla
	var m := Muoto.new()
	var musta := matta(Color(0.07, 0.06, 0.06), 0.3)
	var norsuluu := matta(Color(0.93, 0.9, 0.8), 0.4)
	for sx: float in [-1.0, 1.0]:
		osa.call(Vector3(0.27, 0.42, 0.05), Vector3(ox + sx * 0.565, ky + 0.235, runko_z + 0.022), pp)
		for i in 7:
			var q := Vector3(ox + sx * (0.5 + 0.12 * (i % 2)), ky + 0.06 + (i / 2) * 0.1 + 0.03 * (i % 2), runko_z + 0.047)
			m.sorvi(q, Vector3(0, 0, 1), [Vector2(0, 0), Vector2(0.007, 0), Vector2(0.007, 0.026), Vector2(0.017, 0.032), Vector2(0.019, 0.044), Vector2(0.015, 0.05)], musta, 14)
			m.sorvi(q + Vector3(0, 0, 0.0495), Vector3(0, 0, 1), [Vector2(0.015, 0), Vector2(0.0145, 0.002), Vector2(0, 0.0025)], norsuluu, 14)
	m.solmu(p, "Rekisterit")
	# Jalkio: luonnolliset koskettimet z:n suuntaan, keskellä lyhyet kenkien takana
	var j := S.Era.new()
	for i in 19:
		var x := (i - 9.0) * 0.069
		var pitka := absf(x) > 0.3
		var z1 := kz + 0.22 if pitka else runko_z + 0.075
		var z0 := runko_z - 0.01
		j.laatikko(Vector3(0.026, 0.035, z1 - z0), Vector3(ox + x, 0.06, (z0 + z1) / 2.0), Color(0.72, 0.52, 0.3))
		if pitka and i % 7 not in [2, 6] and i != 18 and absf(x + 0.0345) > 0.3:
			j.laatikko(Vector3(0.022, 0.05, 0.17), Vector3(ox + x + 0.0345, 0.095, runko_z + 0.09), Color(0.1, 0.08, 0.07))
	for sx: float in [-1.0, 1.0]:
		j.laatikko(Vector3(0.4, 0.04, 0.05), Vector3(ox + sx * 0.5, 0.02, kz + 0.19), Color(0.36, 0.2, 0.11))
	j.valmis(p, "Jalkio")
	# Nuottiteline kannakkeineen
	for sx: float in [-0.25, 0.25]:
		S.laatikko(p, Vector3(0.02, 0.02, 0.1), Vector3(ox + sx, ky + 0.36, runko_z + 0.05), messinki())
	S.osa(p, B.boxm(Vector3(0.74, 0.36, 0.014)), Vector3(ox, ky + 0.325, kz - 0.158), pv, Vector3(-11.46, 0, 0))
	S.osa(p, B.boxm(Vector3(0.74, 0.018, 0.045)), Vector3(ox, ky + 0.141, kz - 0.104), pv, Vector3(-11.46, 0, 0))
	# Soittopöydän päällä virsikirjapino, nuottivihkoja ja messinkinen lukulamppu
	var t := S.Era.new()
	var yk := ky + 0.552
	for i in 4:
		t.laatikko(Vector3(0.19 - 0.01 * (i % 2), 0.028, 0.13), Vector3(ox + 0.5, yk + 0.014 + i * 0.028, takana + 0.2), [Color(0.13, 0.12, 0.13), Color(0.36, 0.08, 0.08), Color(0.12, 0.16, 0.3), Color(0.13, 0.12, 0.13)][i], Vector3(0, 6.0 * (i % 3) - 5.0, 0))
	for i in 3:
		t.laatikko(Vector3(0.23, 0.008, 0.31), Vector3(ox - 0.48, yk + 0.004 + i * 0.008, takana + 0.26), [Color(0.86, 0.83, 0.74), Color(0.3, 0.42, 0.55), Color(0.9, 0.88, 0.8)][i], Vector3(0, 8.0 * i - 7.0, 0))
	t.valmis(p, "Kirjat")
	S.osa(p, B.cyl(0.045, 0.055, 0.016, 18), Vector3(ox, yk + 0.008, runko_z - 0.05), messinki())
	K.putkiketju(p, [Vector3(ox, yk + 0.01, runko_z - 0.05), Vector3(ox, yk + 0.13, runko_z - 0.03), Vector3(ox, yk + 0.16, runko_z + 0.05)], 0.006, messinki(), 8)
	S.osa(p, B.cyl(0.024, 0.024, 0.3, 14), Vector3(ox, yk + 0.15, runko_z + 0.07), messinki(), Vector3(0, 0, 90))


## Urkupenkki (juuri lattialla): istuinlauta (yläpinta h), sivulaudat ja jalkatuki.
static func urkupenkki(h := 0.54, lev := 1.1) -> Node3D:
	var n := Node3D.new()
	n.name = "Urkupenkki"
	var c := Color(0.45, 0.25, 0.13)
	S.osa(n, B.boxm(Vector3(lev, 0.036, 0.34)), Vector3(0, h - 0.018, 0), puu(c, 0, {"oksia": 0.0, "karheus": 0.35}))
	for sx: float in [-1.0, 1.0]:
		S.osa(n, B.boxm(Vector3(0.036, h - 0.036, 0.28)), Vector3(sx * (lev / 2.0 - 0.07), (h - 0.036) / 2.0, 0), puu(c, 1, {"oksia": 0.0, "karheus": 0.35}))
		S.osa(n, B.boxm(Vector3(0.05, 0.04, 0.34)), Vector3(sx * (lev / 2.0 - 0.07), 0.02, 0), puu(c, 2, {"oksia": 0.0, "karheus": 0.35}))
	S.osa(n, B.boxm(Vector3(lev - 0.14, 0.07, 0.022)), Vector3(0, h - 0.071, 0.12), puu(c, 0, {"oksia": 0.0, "karheus": 0.35}))
	S.osa(n, B.boxm(Vector3(lev - 0.14, 0.05, 0.022)), Vector3(0, 0.2, 0.1), puu(c, 0, {"oksia": 0.0, "karheus": 0.35}))
	return n


## Nuottikaappi oikealla seinällä: avohylly, jossa koraalikirjat ja kuoronuotit kansioissa.
static func nuottikaappi(lev := 1.0, h := 1.5) -> Node3D:
	var n := Node3D.new()
	n.name = "Nuottikaappi"
	var c := Color(0.72, 0.5, 0.28)
	var pp := puu(c, 1, {"oksia": 0.1})
	var pv := puu(c, 0, {"oksia": 0.1})
	for sx: float in [-1.0, 1.0]:
		S.osa(n, B.boxm(Vector3(0.025, h, 0.32)), Vector3(sx * (lev / 2.0 - 0.0125), h / 2.0, 0.16), pp)
	S.osa(n, B.boxm(Vector3(lev - 0.05, h - 0.06, 0.012)), Vector3(0, h / 2.0, 0.006), pp)
	var e := S.Era.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 517
	for j in 5:
		var y := 0.06 + j * (h - 0.0725) / 4.0
		S.osa(n, B.boxm(Vector3(lev - 0.05, 0.022, 0.3)), Vector3(0, y, 0.16), pv)
		if j < 4:
			var x := -lev / 2.0 + 0.04
			while x < lev / 2.0 - 0.09:
				var t := rng.randf_range(0.018, 0.055)
				var kh := rng.randf_range(0.24, 0.31)
				var kc: Color = [Color(0.17, 0.25, 0.5), Color(0.5, 0.13, 0.15), Color(0.13, 0.36, 0.22), Color(0.15, 0.14, 0.15), Color(0.8, 0.77, 0.68)][rng.randi() % 5]
				e.laatikko(Vector3(t - 0.002, kh, 0.23), Vector3(x + t / 2.0, y + 0.011 + kh / 2.0, 0.18), kc)
				e.laatikko(Vector3(t - 0.008, 0.05, 0.001), Vector3(x + t / 2.0, y + 0.011 + kh * 0.7, 0.2955), Color(0.93, 0.91, 0.83))
				x += t
	e.valmis(n, "Kansiot")
	return n
