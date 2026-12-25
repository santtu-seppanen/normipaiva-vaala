extends RefCounted
## Käsityökalut minäkuvan minipeleihin (laituri_game.gd, lauteet_game.gd, ovi_game.gd, rappana_game.gd). Jokainen funktio palauttaa solmun,
## jonka +Y on varren suunta kädestä poispäin (docs/ote.md), jotta sama ote (oma_kadet.gd ote) käy.

const B := preload("res://scripts/build.gd")
const Saunaovi := preload("res://scripts/saunaovi.gd")
const Kivi := preload("res://scripts/kiuaskivi.gd")

const VASARA_PINTA := Vector3(0.063, 0.343, 0)  # lyöntipinnan keskikohta
const RAIKKA_R := 0.0135  # kahvan säde otteen kohdalla
const RAIKKA_VARSI_Z := 0.039  # varren etäisyys hylsyn suusta (m)
const RAIKKA_OTE := -0.17  # otteen keskikohta (y); pää on origossa
const KANNU_R := 0.034
const KANNU_OTE := 0.043
const KANNU_KARKI := Vector3(0, 0.24, -0.118)  # nokan pää
const PASSI := Vector3(0.4, 0.05, 0.022)
const PASSI_KUPLA := 0.0165  # kuplan liikevara lasissa keskeltä (m)
const KIILA := Vector3(0.058, 0.048, 0.24)  # leveys, paksu pää, pituus


static func kromi(vari := Color(0.82, 0.83, 0.85)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = vari
	m.metallic = 0.55  # tasaiset pinnat heijastaisivat muuten pelkkää sinistä taivasta
	m.roughness = 0.32
	return m


## Kynsivasara (kuten kuvassa): kromattu teräsvarsi, musta kumikahva levennetyllä päällä, pää kauloineen ja pyöreine lyöntipintoineen
## sekä alas kaartuva, halki menevä naulanvetokynsi. Varsi = +Y, lyöntipinta = +X.
static func vasara() -> Node3D:
	var v := Node3D.new()
	var chrome := kromi()
	var rubber := Color(0.09, 0.09, 0.1)
	var parts: Array = [B.mesh(v, B.cyl(0.0105, 0.0105, 0.17, 12), Vector3(0, 0.245, 0), Color.WHITE)]  # varsi
	B.mesh(v, B.cyl(0.0145, 0.0185, 0.17, 12), Vector3(0, 0.085, 0), rubber)  # kumikahva levenee alas
	B.mesh(v, B.cyl(0.0205, 0.019, 0.016, 12), Vector3(0, 0.0, 0), rubber)  # levennetty pää
	B.mesh(v, B.cyl(0.0175, 0.0175, 0.006, 12), Vector3(0, 0.168, 0), rubber.lightened(0.1))  # kahvan yläreuna
	for k in 6:  # kahvan pistekuvio
		for side in [-1.0, 1.0]:
			B.mesh(v, B.sphere(0.0035, 6), Vector3(side * 0.012, 0.03 + k * 0.022, 0.013), Color(0.03, 0.03, 0.03))
	parts.append(B.mesh(v, B.cyl(0.013, 0.013, 0.008, 12), Vector3(0, 0.322, 0), Color.WHITE))  # kaulus
	parts.append(B.mesh(v, B.boxm(Vector3(0.036, 0.036, 0.028)), Vector3(0.0, 0.343, 0), Color.WHITE))  # pään runko
	parts.append(B.mesh(v, B.cyl(0.013, 0.016, 0.032, 14), Vector3(0.032, 0.343, 0), Color.WHITE, Vector3(0, 0, 90)))  # kaula
	parts.append(B.mesh(v, B.cyl(0.0185, 0.0185, 0.012, 16), Vector3(0.052, 0.343, 0), Color.WHITE, Vector3(0, 0, 90)))  # lyöntipinta
	parts.append(B.mesh(v, B.cyl(0.0155, 0.0155, 0.006, 16), Vector3(0.06, 0.343, 0), Color.WHITE, Vector3(0, 0, 90)))  # viiste
	# Kynsi: tiheä kaari taaksepäin ja alas (palat limittäin), ohenee; loppupää halkeaa V:ksi kahdeksi piikiksi.
	var n := 14
	for k in n:
		var t := (k + 0.5) / n
		var x := -0.018 - 0.078 * t
		var y := 0.354 - 0.03 * t * t
		var slope := rad_to_deg(atan2(-0.06 * t, -0.078))  # käyrän suunta
		var h := 0.026 * (1.0 - 0.6 * t)
		var seg := Vector3(0.011, h, 0.026)
		if t < 0.4:
			parts.append(B.mesh(v, B.boxm(seg), Vector3(x, y, 0), Color.WHITE, Vector3(0, 0, slope + 180.0)))
		else:
			var gap := 0.002 + 0.012 * (t - 0.4)
			for side in [-1.0, 1.0]:
				parts.append(B.mesh(v, B.boxm(Vector3(seg.x, h, 0.013 - gap)), Vector3(x, y, side * (0.0065 + gap / 2.0)), Color.WHITE,
					Vector3(0, 0, slope + 180.0)))
	for m in parts:
		(m as MeshInstance3D).material_override = chrome
	return v


## Räikkäväännin ja 13 mm:n hylsy: origo hylsyn suulla ruuvin kannan päällä, hylsyn akseli Z (suu -Z:aan, seinään päin), varsi -Y-suuntaan,
## joten +Y osoittaa kädestä päähän päin.
static func raikka() -> Node3D:
	var v := Node3D.new()
	var chrome := kromi()
	var tumma := kromi(Color(0.3, 0.3, 0.32))
	var osa := func(m: Mesh, p: Vector3, aine: Material, kierto := Vector3.ZERO) -> MeshInstance3D:
		var mi := B.mesh(v, m, p, Color.WHITE, kierto)
		mi.material_override = aine
		return mi
	# Hylsy: ontto suu, pykälärengas ja kapeampi kanta.
	osa.call(Kivi.sorvi([Vector2(0.0078, 0.0), Vector2(0.0095, 0.0), Vector2(0.0102, 0.0012), Vector2(0.0102, 0.014), Vector2(0.0088, 0.017),
		Vector2(0.0088, 0.03), Vector2(0.0, 0.03), Vector2(0.0, 0.012), Vector2(0.0078, 0.012), Vector2(0.0078, 0.0)], 24), Vector3(0, 0, -0.002), chrome, Vector3(90, 0, 0))
	# Pää: pyöreä rumpu, kansi, suunnanvaihtovipu.
	var paa := RAIKKA_VARSI_Z
	osa.call(Kivi.sorvi([Vector2(0.0, -0.011), Vector2(0.0135, -0.011), Vector2(0.0165, -0.008), Vector2(0.0165, 0.008), Vector2(0.0145, 0.011), Vector2(0.0, 0.011)], 28),
		Vector3(0, 0, paa), chrome, Vector3(90, 0, 0))
	osa.call(B.cyl(0.0105, 0.0105, 0.0014, 22), Vector3(0, 0, paa + 0.0114), tumma, Vector3(90, 0, 0))
	osa.call(B.boxm(Vector3(0.006, 0.013, 0.004)), Vector3(0.002, 0.003, paa + 0.0135), chrome, Vector3(0, 0, -25))
	# Varsi: kapenee päästä, levenee kahvaksi; kahvassa musta kumi ja kolme uraa.
	osa.call(B.cyl(0.0095, 0.0068, 0.03, 14), Vector3(0, -0.026, paa), chrome)
	osa.call(B.cyl(0.0068, 0.0072, 0.075, 14), Vector3(0, -0.076, paa), chrome)
	var kumi := StandardMaterial3D.new()
	kumi.albedo_color = Color(0.07, 0.07, 0.075)
	kumi.roughness = 0.75
	var pun := StandardMaterial3D.new()
	pun.albedo_color = Color(0.62, 0.08, 0.06)
	pun.roughness = 0.6
	osa.call(Kivi.sorvi([Vector2(0.0, -0.236), Vector2(0.0115, -0.236), Vector2(0.0142, -0.231), Vector2(0.0142, -0.22), Vector2(RAIKKA_R, -0.212), Vector2(RAIKKA_R, -0.13),
		Vector2(0.0118, -0.118), Vector2(0.0118, -0.112), Vector2(0.0072, -0.11), Vector2(0.0, -0.11)], 20), Vector3(0, 0, paa), kumi)
	osa.call(B.cyl(0.0122, 0.0122, 0.006, 20), Vector3(0, -0.121, paa), pun)
	osa.call(B.cyl(0.0146, 0.0146, 0.005, 20), Vector3(0, -0.2255, paa), pun)
	return v


## Öljykannu (voitelukannu): punainen peltirunko, kartio, kaareva nokka ja pumppuvipu. Origo pohjan keskellä, +Y ylös, nokka -Z-suuntaan.
static func oljykannu() -> Node3D:
	var v := Node3D.new()
	var pun := StandardMaterial3D.new()
	pun.albedo_color = Color(0.5, 0.055, 0.045)
	pun.roughness = 0.38
	var messinki := kromi(Color(0.72, 0.56, 0.28))
	var pelti := kromi(Color(0.6, 0.6, 0.6))
	var osa := func(m: Mesh, p: Vector3, aine: Material, kierto := Vector3.ZERO) -> MeshInstance3D:
		var mi := B.mesh(v, m, p, Color.WHITE, kierto)
		mi.material_override = aine
		return mi
	var r := KANNU_R
	osa.call(Kivi.sorvi([Vector2(0, 0), Vector2(r + 0.0015, 0), Vector2(r + 0.0015, 0.004), Vector2(r, 0.005), Vector2(r, 0.083), Vector2(r + 0.0015, 0.0845),
		Vector2(r + 0.0015, 0.088), Vector2(r - 0.004, 0.093), Vector2(0.012, 0.117), Vector2(0.0, 0.117)], 30), Vector3.ZERO, pun)
	osa.call(B.cyl(0.0095, 0.0115, 0.014, 18), Vector3(0, 0.123, 0), messinki)
	osa.call(B.cyl(0.0075, 0.0075, 0.012, 6), Vector3(0, 0.135, 0), messinki)
	# Nokka: suora, sitten kaari eteen; kärki KANNU_KARKI.
	var a := Vector3(0, 0.14, 0)
	var ohjain := Vector3(0, 0.225, -0.012)
	var ed := a
	for k in range(1, 13):
		var t := k / 12.0
		var p := a.lerp(ohjain, t).lerp(ohjain.lerp(KANNU_KARKI, t), t)
		var pala := B.tube(v, ed, p + (p - ed).normalized() * 0.001, lerpf(0.0042, 0.0019, t), Color.WHITE)
		pala.material_override = pelti
		ed = p
	# Vipu kannen takana peukalolle.
	osa.call(B.boxm(Vector3(0.012, 0.003, 0.046)), Vector3(0, 0.129, 0.028), pelti, Vector3(-18, 0, 0))
	osa.call(B.cyl(0.0025, 0.0025, 0.018, 10), Vector3(0, 0.119, 0.012), pelti)
	# Kuluneet kohdat maalissa ja öljyvalumat kyljessä.
	for k in 5:
		var u := 0.7 + k * 1.31
		osa.call(B.sphere(0.0042, 8), Vector3(cos(u) * (r - 0.0033), 0.012 + 0.009 * k, sin(u) * (r - 0.0033)), pelti)
	return v


## Vatupassi 40 cm: keltainen alumiiniprofiili, päätytulpat ja kolme lasia; keskimmäisessä kupla (meta "kupla": solmu, x = poikkeama).
## Origo alapinnan keskellä, pituus X, etupinta +Z.
static func vatupassi() -> Node3D:
	var v := Node3D.new()
	var kelt := StandardMaterial3D.new()
	kelt.albedo_color = Color(0.86, 0.62, 0.06)
	kelt.roughness = 0.45
	var osa := func(m: Mesh, p: Vector3, aine: Material, kierto := Vector3.ZERO) -> MeshInstance3D:
		var mi := B.mesh(v, m, p, Color.WHITE, kierto)
		mi.material_override = aine
		return mi
	var musta := B.mat(Color(0.05, 0.05, 0.055))
	var h := PASSI.y
	var ikk := 0.062  # lasin ikkunan leveys
	for s: float in [-1.0, 1.0]:  # profiili ikkunan molemmin puolin
		var lev := (PASSI.x - 0.012 - ikk) / 2.0
		osa.call(Saunaovi.viiste(Vector3(lev, h, PASSI.z), 0.0015), Vector3(s * (ikk + lev) / 2.0, h / 2.0, 0), kelt)
		osa.call(Saunaovi.viiste(Vector3(0.006, h + 0.001, PASSI.z + 0.001), 0.0015), Vector3(s * (PASSI.x / 2.0 - 0.003), h / 2.0, 0), musta)
		osa.call(B.boxm(Vector3(lev - 0.01, 0.026, 0.0006)), Vector3(s * (ikk + lev) / 2.0, h / 2.0, PASSI.z / 2.0 + 0.0002), B.mat(Color(0.74, 0.5, 0.03)))
		# Reunalasit (pystymitta ja 45 astetta): pyöreä musta kehys.
		osa.call(B.cyl(0.0165, 0.0165, 0.003, 24), Vector3(s * 0.15, h / 2.0, PASSI.z / 2.0 + 0.001), musta, Vector3(90, 0, 0))
		var pieni: MeshInstance3D = osa.call(B.cyl(0.005, 0.005, 0.026, 14), Vector3(s * 0.15, h / 2.0, PASSI.z / 2.0 + 0.0015), B.mat(Color(0.62, 0.86, 0.16)))
		pieni.rotation_degrees = Vector3(0, 0, 0.0 if s < 0.0 else 45.0)
	for y: float in [0.0035, h - 0.0035]:  # laipat ikkunan ylä- ja alapuolella
		osa.call(Saunaovi.viiste(Vector3(ikk + 0.004, 0.007, PASSI.z), 0.0015), Vector3(0, y, 0), kelt)
	osa.call(B.boxm(Vector3(ikk, h - 0.014, 0.004)), Vector3(0, h / 2.0, -0.006), B.mat(Color(0.93, 0.93, 0.9)))  # valkoinen tausta
	var neste := StandardMaterial3D.new()
	neste.albedo_color = Color(0.6, 0.9, 0.12, 0.62)
	neste.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	neste.roughness = 0.08
	var lasi: MeshInstance3D = osa.call(B.cyl(0.0098, 0.0098, ikk - 0.004, 20), Vector3(0, h / 2.0, 0), neste, Vector3(0, 0, 90))
	lasi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for s: float in [-1.0, 1.0]:  # viivat lasissa
		osa.call(B.cyl(0.0101, 0.0101, 0.0012, 20), Vector3(s * 0.0095, h / 2.0, 0), musta, Vector3(0, 0, 90))
		osa.call(B.cyl(0.0112, 0.0112, 0.004, 20), Vector3(s * (ikk / 2.0 - 0.002), h / 2.0, 0), musta, Vector3(0, 0, 90))
	var kupla := B.mesh(v, B.capsule(0.0062, 0.0165), Vector3(0, h / 2.0 + 0.0024, 0.0034), Color.WHITE, Vector3(0, 0, 90))
	var kirkas := StandardMaterial3D.new()
	kirkas.albedo_color = Color(0.97, 1.0, 0.8, 0.85)
	kirkas.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	kirkas.render_priority = 1
	kirkas.roughness = 0.05
	kupla.material_override = kirkas
	v.set_meta("kupla", kupla)
	return v


## Koivukiila: ohut reuna -Z-päässä, paksu pää (isku) +Z-päässä. Origo ohuen reunan alla keskellä, pohja y = 0.
static func kiila() -> Node3D:
	var v := Node3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x := KIILA.x / 2.0
	var h := KIILA.y
	var d := KIILA.z
	var o := 0.0015
	B._face(st, [Vector3(-x, 0, 0), Vector3(x, 0, 0), Vector3(x, 0, d), Vector3(-x, 0, d)], Vector3.DOWN)
	B._face(st, [Vector3(-x, o, 0), Vector3(x, o, 0), Vector3(x, h, d), Vector3(-x, h, d)], Vector3(0, d, -h).normalized())
	B._face(st, [Vector3(-x, 0, d), Vector3(x, 0, d), Vector3(x, h, d), Vector3(-x, h, d)], Vector3.BACK)
	B._face(st, [Vector3(-x, 0, 0), Vector3(x, 0, 0), Vector3(x, o, 0), Vector3(-x, o, 0)], Vector3.FORWARD)
	for s: float in [-1.0, 1.0]:
		B._face(st, [Vector3(s * x, 0, 0), Vector3(s * x, 0, d), Vector3(s * x, h, d), Vector3(s * x, o, 0)], Vector3(s, 0, 0))
	var mi := B.mesh(v, st.commit(), Vector3.ZERO, Color.WHITE)
	mi.material_override = Saunaovi.puu(Color(0.74, 0.6, 0.4), 4.0, Vector3.BACK, 0.75)
	return v


## Kiilan paksuus etäisyydellä s ohuesta reunasta.
static func kiilan_paksuus(s: float) -> float:
	return lerpf(0.0015, KIILA.y, clampf(s / KIILA.z, 0.0, 1.0))
