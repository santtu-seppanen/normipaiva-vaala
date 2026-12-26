extends RefCounted
## Veivattava matkagramofoni 1930-luvulta, 78 kierroksen levyt ja levylaatikko (vaala_esitys.gd). Esikuvina Finnan kuvat matkagramofoneista
## (docs/tekijanoikeudet.md): musta keinonahkainen laukku metallikulmin, kansi auki takana, huopalautanen kromireunalla, kaareva kromattu
## äänivarsi ja äänirasia, veivi oikeassa kyljessä. Tuotemerkki on keksitty.
## Kehys: pohja y = 0, +Z laukun etureuna (kahva), -Z sarana ja kansi, +X veivin kylki. rakenna() -> {"juuri", "lautanen", "varsi", "kampi", "kahva"}.

const B := preload("res://scripts/build.gd")
const S := preload("res://scripts/sisustus.gd")
const K := preload("res://scripts/kalusteet.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const LEVYAINE := preload("res://shaders/levy78.gdshader")

const KOKO := Vector3(0.290, 0.135, 0.405)
const LAUTANEN := Vector3(0, 0.1415, 0.052)  # levyn alapinnan keskikohta
const LEVY_R := 0.125
const LEVY_T := 0.0022
const LEVYN_PINTA := 0.1437
const URA := Vector2(0.1205, 0.052)  # soivan alueen ulko- ja sisäsäde
const NIVEL := Vector3(0.098, 0.1625, -0.138)  # äänivarren kääntöakseli
const VARSI := 0.217  # akselilta neulaan
const NEULA_ALA := 0.0188  # neulan kärki akselin tason alla
const RASIA := Vector3(0.0, 0.0215, 0.195)  # äänirasian keskikohta varren kehyksessä
const RASIA_R := 0.0265
const RASIA_T := 0.0155
const LEPO := deg_to_rad(10.5)  # varsi pidikkeessä levyn ulkopuolella
const NOSTO := deg_to_rad(8.0)  # neula ylhäällä
const KAMPI := Vector3(0.145, 0.078, -0.03)  # veivin akselin reikä
const KAMPI_R := 0.078
const KAHVA_X := 0.074  # kahvan keskikohta veivin kehyksessä kyljestä ulos
const KAHVA_R := 0.0105
const HOLKKI := Vector2(0.262, 0.262)  # levypussi


## Varren kulma (rad), kun neula on säteellä r levyn keskeltä.
static func kulma(r: float) -> float:
	var v := Vector2(LAUTANEN.x - NIVEL.x, LAUTANEN.z - NIVEL.z)
	var d := v.length()
	return atan2(v.x, v.y) + acos(clampf((d * d + VARSI * VARSI - r * r) / (2.0 * d * VARSI), -1.0, 1.0))


## Neulan säde, kun varsi on kulmassa a.
static func sade(a: float) -> float:
	return Vector2(NIVEL.x + sin(a) * VARSI - LAUTANEN.x, NIVEL.z + cos(a) * VARSI - LAUTANEN.z).length()


## Varren asento laukun kehyksessä: kulma a pystyakselin ympäri ja nosto n (rad).
static func varren_tf(a: float, n: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -n), NIVEL)


static func _keinonahka(c := Color(0.028, 0.028, 0.031)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.52
	m.metallic_specular = 0.42
	m.normal_enabled = true
	m.normal_scale = 0.55
	m.normal_texture = _rakeet()
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 9.0
	return m


static var _raetex: NoiseTexture2D


static func _rakeet() -> NoiseTexture2D:
	if _raetex == null:
		var f := FastNoiseLite.new()
		f.noise_type = FastNoiseLite.TYPE_CELLULAR
		f.frequency = 0.055
		f.seed = 5
		_raetex = NoiseTexture2D.new()
		_raetex.width = 256
		_raetex.height = 256
		_raetex.seamless = true
		_raetex.as_normal_map = true
		_raetex.bump_strength = 3.0
		_raetex.noise = f
	return _raetex


static func _huopa(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	m.metallic_specular = 0.08
	m.rim_enabled = true
	m.rim = 0.35
	m.rim_tint = 0.8
	return m


static func rakenna(isa: Node3D) -> Dictionary:
	var n := Node3D.new()
	n.name = "Matkagramofoni"
	isa.add_child(n)
	var nahka := _keinonahka()
	var kromi := K.kromi()
	var kangas := _huopa(Color(0.030, 0.030, 0.036))
	var t := 0.009
	var w := KOKO.x
	var h := KOKO.y
	var d := KOKO.z
	# Laukku: pohja, neljä kylkeä ja upotettu kansilevy
	S.osa(n, S.pehmuste(Vector3(w, 0.108, d), 0.007), Vector3(0, 0.056, 0), nahka)
	for sx: float in [-1.0, 1.0]:
		S.osa(n, S.pehmuste(Vector3(t, 0.030, d), 0.003), Vector3(sx * (w - t) / 2.0, 0.120, 0), nahka)
		S.osa(n, S.pehmuste(Vector3(w, 0.030, t), 0.003), Vector3(0, 0.120, sx * (d - t) / 2.0), nahka)
	S.laatikko(n, Vector3(w - 2.0 * t, 0.004, d - 2.0 * t), Vector3(0, 0.1115, 0), kangas)
	# Kromattu reunanauha kylkien päällä
	var e := Muoto.new()
	var ym := 0.1358
	var kehys := []
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		kehys.append(Vector3(q.x * (w / 2.0 - 0.0045), ym, q.y * (d / 2.0 - 0.0045)))
	for i in 4:
		e.tanko(kehys[i], kehys[(i + 1) % 4], 0.0013, kromi)
	# Kulmaraudat, kahva, lukko ja kumitassut
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var k := Vector3(sx * (w / 2.0 - 0.009), 0.012, sz * (d / 2.0 - 0.009))
			S.osa(n, S.pehmuste(Vector3(0.0215, 0.022, 0.0215), 0.006), k + Vector3(0, 0.0, 0), K.rosteri(Color(0.60, 0.59, 0.55)))
			S.osa(n, B.sphere(0.0022, 8), k + Vector3(sx * 0.0108, 0.004, 0), kromi)
			S.osa(n, B.sphere(0.0022, 8), k + Vector3(0, 0.004, sz * 0.0108), kromi)
			e.tanko(Vector3(sx * (w / 2.0 - 0.03), -0.001, sz * (d / 2.0 - 0.03)), Vector3(sx * (w / 2.0 - 0.03), 0.004, sz * (d / 2.0 - 0.03)), 0.008, B.mat(Color(0.05, 0.05, 0.05)))
	var kz := d / 2.0
	e.putki([Vector3(-0.055, 0.070, kz + 0.004), Vector3(-0.050, 0.072, kz + 0.020), Vector3(0, 0.074, kz + 0.027), Vector3(0.050, 0.072, kz + 0.020), Vector3(0.055, 0.070, kz + 0.004)],
		_sat([0.0055, 0.0065, 0.0078, 0.0065, 0.0055]), _keinonahka(Color(0.05, 0.032, 0.022)), 12)
	for sx: float in [-1.0, 1.0]:
		S.osa(n, S.pehmuste(Vector3(0.024, 0.020, 0.005), 0.002), Vector3(sx * 0.055, 0.070, kz + 0.0025), K.rosteri())
		S.osa(n, S.pehmuste(Vector3(0.020, 0.026, 0.006), 0.002), Vector3(sx * 0.100, 0.118, kz + 0.003), K.rosteri())
		S.osa(n, B.boxm(Vector3(0.011, 0.012, 0.004)), Vector3(sx * 0.100, 0.122, kz + 0.007), kromi)
	# Kansi auki: sarana takareunassa, kallistuu hieman taakse; sisällä levytasku, hihna ja kultainen merkki
	var kansi := Node3D.new()
	kansi.name = "Kansi"
	kansi.position = Vector3(0, 0.137, -d / 2.0 + 0.004)
	kansi.rotation.x = deg_to_rad(-15.0)
	n.add_child(kansi)
	var kt := 0.046
	S.osa(kansi, S.pehmuste(Vector3(w, d, 0.012), 0.005), Vector3(0, d / 2.0, -kt + 0.006), nahka)
	for sx: float in [-1.0, 1.0]:
		S.osa(kansi, S.pehmuste(Vector3(t, d, kt), 0.004), Vector3(sx * (w - t) / 2.0, d / 2.0, -kt / 2.0), nahka)
		for y: float in [0.011, d - 0.011]:
			S.osa(kansi, S.pehmuste(Vector3(0.022, 0.022, 0.024), 0.006), Vector3(sx * (w / 2.0 - 0.0095), y, -kt + 0.011), K.rosteri(Color(0.60, 0.59, 0.55)))
	for y: float in [t / 2.0, d - t / 2.0]:
		S.osa(kansi, S.pehmuste(Vector3(w, t, kt), 0.004), Vector3(0, y, -kt / 2.0), nahka)
	S.laatikko(kansi, Vector3(w - 2.0 * t, d - 2.0 * t, 0.002), Vector3(0, d / 2.0, -kt + 0.013), kangas)
	S.osa(kansi, S.pehmuste(Vector3(w - 0.034, d * 0.62, 0.006), 0.003), Vector3(0, d * 0.34, -kt + 0.022), kangas)  # levytasku
	S.osa(kansi, S.pehmuste(Vector3(0.030, d * 0.60, 0.003), 0.001), Vector3(0, d * 0.35, -kt + 0.027), _keinonahka(Color(0.05, 0.032, 0.022)))
	S.osa(kansi, S.pehmuste(Vector3(0.036, 0.022, 0.003), 0.001), Vector3(0, d * 0.60, -kt + 0.0285), K.rosteri(Color(0.75, 0.62, 0.32)))
	var merkki := Kyltit.laatta(kansi, "MATKA-SÄVEL", {"font": 9})
	var mk: Vector2 = Vector2(merkki.get_meta("width", 0.5), 0.12)
	merkki.scale = Vector3.ONE * (0.088 / maxf(mk.x, 0.05))
	merkki.position = Vector3(0, d * 0.84, -kt + 0.0145)
	for sx: float in [-1.0, 1.0]:  # kannen tuet
		e.tanko(Vector3(sx * (w / 2.0 - 0.012), 0.132, -d / 2.0 + 0.085), kansi.transform * Vector3(sx * (w / 2.0 - 0.012), 0.100, -0.010), 0.0022, kromi)
		e.tanko(Vector3(sx * (w / 2.0 - 0.0135), 0.132, -d / 2.0 + 0.085), Vector3(sx * (w / 2.0 - 0.0095), 0.132, -d / 2.0 + 0.085), 0.0045, kromi)
	# Säätimet: nopeusvipu asteikkoineen, jarru ja neularasiat
	S.osa(n, _kiekko(0.017), Vector3(-0.108, 0.1145, 0.172), K.rosteri(Color(0.72, 0.60, 0.33)))
	e.tanko(Vector3(-0.108, 0.115, 0.172), Vector3(-0.108, 0.1185, 0.172), 0.0035, kromi)
	e.tanko(Vector3(-0.108, 0.1175, 0.172), Vector3(-0.0945, 0.1185, 0.181), 0.0014, kromi)
	e.tanko(Vector3(0.108, 0.114, 0.150), Vector3(0.108, 0.124, 0.150), 0.0045, kromi)
	e.tanko(Vector3(0.108, 0.123, 0.150), Vector3(0.121, 0.127, 0.171), 0.0024, kromi)
	S.osa(n, B.sphere(0.0042, 12), Vector3(0.121, 0.127, 0.171), kromi)
	for q: Vector3 in [Vector3(0.112, 0.1165, 0.0), Vector3(-0.112, 0.1165, -0.150)]:
		S.osa(n, B.cyl(0.019, 0.016, 0.007, 28), q, kromi)
		S.osa(n, B.cyl(0.0165, 0.0165, 0.0004, 28), q + Vector3(0, 0.0036, 0), B.mat(Color(0.05, 0.05, 0.055)))
		for i in 12:
			var a := i * 2.4
			var v := Vector3(cos(a), 0, sin(a)) * 0.0011 * (i % 7)
			e.tanko(q + v + Vector3(cos(a * 1.7), 0, sin(a * 1.7)) * 0.007 + Vector3(0, 0.0045, 0), q + v - Vector3(cos(a * 1.7), 0, sin(a * 1.7)) * 0.007 + Vector3(0, 0.0048, 0), 0.0005, kromi, 0.0002, 5)
	# Varren jalka ja pidike levyn vieressä
	e.sorvi(Vector3(NIVEL.x, 0.1135, NIVEL.z), Vector3.UP, _pr([Vector2(0, 0.024), Vector2(0.004, 0.024), Vector2(0.006, 0.020), Vector2(0.020, 0.0175), Vector2(0.034, 0.0165), Vector2(0.038, 0.015)]), kromi, 28)
	var pk := Vector3(NIVEL.x + sin(LEPO) * 0.118, 0.1135, NIVEL.z + cos(LEPO) * 0.118)
	e.tanko(pk, pk + Vector3(0, 0.054, 0), 0.0028, kromi)
	e.putki([pk + Vector3(-0.012, 0.068, 0), pk + Vector3(-0.010, 0.058, 0), pk + Vector3(0, 0.054, 0), pk + Vector3(0.010, 0.058, 0), pk + Vector3(0.012, 0.068, 0)], 0.0021, kromi, 8)
	# Veivin holkki
	e.tanko(KAMPI + Vector3(-0.002, 0, 0), KAMPI + Vector3(0.004, 0, 0), 0.0125, kromi, -1.0, 24)
	e.solmu(n, "Kromiosat")
	# Lautanen: huopa ja kromireuna; levy lasketaan huovalle
	var lautanen := Node3D.new()
	lautanen.name = "Lautanen"
	lautanen.position = LAUTANEN
	n.add_child(lautanen)
	var l := Muoto.new()
	l.sorvi(Vector3(0, -0.024, 0), Vector3.UP, _pr([Vector2(0, 0.03), Vector2(0.008, 0.10), Vector2(0.012, 0.1195), Vector2(0.018, 0.1215), Vector2(0.0205, 0.1205), Vector2(0.0212, 0.1185)]), kromi, 64)
	l.tanko(Vector3(0, -0.004, 0), Vector3(0, 0.0065, 0), 0.0034, kromi, 0.0022, 14)
	l.solmu(lautanen, "Reuna")
	S.osa(lautanen, B.cyl(0.1185, 0.1185, 0.0026, 64), Vector3(0, -0.0015, 0), _huopa(Color(0.23, 0.13, 0.065)))
	S.osa(lautanen, B.cyl(0.013, 0.013, 0.0004, 24), Vector3(0, -0.0001, 0), kromi)
	# Nukan epätasaisuus: vaalea merkki, josta pyöriminen näkyy ilman levyäkin
	S.laatikko(lautanen, Vector3(0.004, 0.0002, 0.03), Vector3(0.095, -0.0001, 0.02), _huopa(Color(0.33, 0.21, 0.11)), Vector3(0, 30, 0))
	# Äänivarsi
	var varsi := Node3D.new()
	varsi.name = "Aanivarsi"
	varsi.transform = varren_tf(LEPO, NOSTO)
	n.add_child(varsi)
	_varsi(varsi, kromi)
	# Veivi: +X ulos kyljestä, kahva pyörii vapaasti sormissa
	var kampi := Node3D.new()
	kampi.name = "Veivi"
	kampi.position = KAMPI
	n.add_child(kampi)
	var kk := Muoto.new()
	kk.putki([Vector3(-0.01, 0, 0), Vector3(0.018, 0, 0), Vector3(0.028, 0.004, 0), Vector3(0.036, 0.020, 0), Vector3(0.040, KAMPI_R - 0.014, 0), Vector3(0.046, KAMPI_R - 0.002, 0), Vector3(0.056, KAMPI_R, 0), Vector3(0.100, KAMPI_R, 0)],
		_sat([0.0052, 0.0052, 0.0052, 0.0050, 0.0048, 0.0045, 0.0036, 0.0036]), kromi, 12)
	kk.solmu(kampi, "Kampi")
	var kahva := Node3D.new()
	kahva.name = "Kahva"
	kahva.position = Vector3(KAHVA_X, KAMPI_R, 0)
	kampi.add_child(kahva)
	var ka := Muoto.new()
	var puu := K.emali(Color(0.045, 0.035, 0.03))
	ka.sorvi(Vector3(-0.0245, 0, 0), Vector3.RIGHT, _pr([Vector2(0, 0.0062), Vector2(0.002, 0.0078), Vector2(0.010, 0.0092), Vector2(0.024, KAHVA_R), Vector2(0.038, 0.0104), Vector2(0.047, 0.0085), Vector2(0.0515, 0.0040), Vector2(0.052, 0.0)]), puu, 22)
	ka.solmu(kahva, "Puukahva")
	return {"juuri": n, "lautanen": lautanen, "varsi": varsi, "kampi": kampi, "kahva": kahva}


## Sorvin profiili [matka akselilla, säde] -> [säde, matka].
static func _pr(a: Array) -> Array:
	return a.map(func(v: Vector2) -> Vector2: return Vector2(v.y, v.x))


## Putken säde listasta tasavälein polun pituudella.
static func _sat(a: Array) -> Callable:
	return func(u: float) -> float:
		var x := clampf(u, 0.0, 1.0) * (a.size() - 1)
		var i := mini(int(x), a.size() - 2)
		return lerpf(a[i], a[i + 1], x - i)


static func _kiekko(r: float) -> Mesh:
	return B.cyl(r, r, 0.0012, 28)


## Kaareva äänivarsi ja äänirasia; neulan kärki on pisteessä (0, -NEULA_ALA, VARSI).
static func _varsi(v: Node3D, kromi: Material) -> void:
	var m := Muoto.new()
	m.sorvi(Vector3(0, -0.011, 0), Vector3.UP, _pr([Vector2(0, 0.0145), Vector2(0.003, 0.0150), Vector2(0.012, 0.0145), Vector2(0.021, 0.0105), Vector2(0.024, 0.0)]), kromi, 26)
	m.putki([Vector3(0, 0.002, 0.004), Vector3(-0.001, 0.009, 0.026), Vector3(-0.004, 0.0165, 0.062), Vector3(-0.010, 0.0225, 0.108), Vector3(-0.0215, 0.0265, 0.150), Vector3(-0.0295, 0.0275, 0.178),
		Vector3(-0.0275, 0.0250, 0.1975), Vector3(-0.0165, 0.0220, 0.2005), Vector3(-0.006, 0.0215, 0.195)], _sat([0.0118, 0.0112, 0.0104, 0.0096, 0.0088, 0.0084, 0.0082, 0.0082, 0.0085]), kromi, 18, 6)
	# Äänirasia: kehä, kumirengas, alumiinikalvo, neulavipu ja ruuvi; kasvot +X:ään (levyn ulkoreunaan)
	var c := RASIA
	m.sorvi(c - Vector3(RASIA_T / 2.0, 0, 0), Vector3.RIGHT, _pr([Vector2(0, 0.0), Vector2(0.0, 0.012), Vector2(0.002, 0.0215), Vector2(0.004, RASIA_R - 0.0015), Vector2(0.006, RASIA_R), Vector2(0.0125, RASIA_R),
		Vector2(0.0150, RASIA_R - 0.0015), Vector2(0.0155, RASIA_R - 0.0040), Vector2(0.0135, RASIA_R - 0.0052)]), kromi, 44)
	var x := RASIA_T / 2.0 - 0.0028
	m.sorvi(c + Vector3(x - 0.0006, 0, 0), Vector3.RIGHT, _pr([Vector2(0.0008, 0.0212), Vector2(0.0014, 0.0200), Vector2(0.0008, 0.0188)]), B.mat(Color(0.07, 0.06, 0.055)), 40)
	var kalvo := K.rosteri(Color(0.74, 0.72, 0.68))
	m.sorvi(c + Vector3(x - 0.0008, 0, 0), Vector3.RIGHT, _pr([Vector2(0.0004, 0.0192), Vector2(0.0010, 0.0165), Vector2(0.0002, 0.0140), Vector2(0.0010, 0.0112), Vector2(0.0002, 0.0082), Vector2(0.0012, 0.0050), Vector2(0.0016, 0.0)]), kalvo, 40)
	var karki := Vector3(0, -NEULA_ALA, VARSI)
	var s := (karki - c).normalized()
	var ulko := c + s * (RASIA_R + 0.0015)
	m.tanko(c + Vector3(x + 0.0012, 0, 0), ulko + Vector3(x - 0.0005, 0, 0), 0.0011, kromi, 0.0016, 10)  # neulavipu kalvon edessä
	m.tanko(c + Vector3(x, 0, 0), c + Vector3(x + 0.0026, 0, 0), 0.0020, kromi)
	S.osa(v, B.boxm(Vector3(RASIA_T * 0.95, 0.007, 0.009)), ulko - s * 0.0012, kromi, Vector3(rad_to_deg(atan2(-s.y, s.z)) - 90.0, 0, 0))
	m.tanko(ulko - s * 0.002, ulko + s * 0.0075, 0.0030, kromi, 0.0026, 14)  # neulanpidin
	m.tanko(ulko + Vector3(0.0025, 0, 0) + s * 0.0035, ulko + Vector3(0.0125, 0, 0) + s * 0.0035, 0.0016, kromi, 0.0030, 12)  # siipiruuvi
	m.tanko(ulko + s * 0.007, karki - s * 0.004, 0.00085, K.rosteri(Color(0.85, 0.85, 0.87)), 0.00085, 8)
	m.tanko(karki - s * 0.004, karki, 0.00085, K.rosteri(Color(0.85, 0.85, 0.87)), 0.0001, 8)
	m.solmu(v, "Varsi")


# --- Levyt ----------------------------------------------------------------------------------------------------------------------------------

## Sellakkalevy, akseli +Y, origo levyn alapinnan keskellä. b = {"title", "artist", "vari"}.
static func levy(b: Dictionary, siemen := 0) -> Node3D:
	var n := Node3D.new()
	n.name = "Levy78"
	var c := CylinderMesh.new()
	c.top_radius = LEVY_R
	c.bottom_radius = LEVY_R
	c.height = LEVY_T
	c.radial_segments = 72
	c.rings = 1
	var m := ShaderMaterial.new()
	m.shader = LEVYAINE
	m.set_shader_parameter("etiketti", b.vari)
	m.set_shader_parameter("siemen", float(siemen))
	var mi := S.osa(n, c, Vector3(0, LEVY_T / 2.0, 0), m)
	mi.name = "Sellakka"
	S.osa(n, B.cyl(0.0036, 0.0036, 0.0003, 12), Vector3(0, LEVY_T, 0), B.mat(Color(0.02, 0.02, 0.02)))
	var kulta := Color(0.93, 0.80, 0.48)
	for r: Array in [[b.title, 0.0150, 30, 0.066], [b.artist, 0.0225, 22, 0.058], ["78", -0.0290, 20, 0.02], ["SÄHKÖÄÄNITYS", -0.0215, 15, 0.05], ["VAALAN LEVYKERHO", -0.0130, 20, 0.066]]:
		var t := Label3D.new()
		t.text = r[0]
		t.font_size = r[2]
		t.pixel_size = 0.00022
		t.outline_size = 0
		t.modulate = kulta
		t.shaded = true
		t.double_sided = false
		t.rotation_degrees = Vector3(-90, 0, 0)
		t.position = Vector3(0, LEVY_T + 0.0003, r[1])
		S.sovita(t, r[3])
		n.add_child(t)
	return n


## Ruskea levypussi, josta etiketti näkyy keskireiästä: seisoo pystyssä, alareuna y = 0, etu +Z, takapinta z = 0. Yläreunassa käsin kirjoitettu lappu.
static func pussi(otsikko: String, savy: Color, siemen := 0) -> Node3D:
	var n := Node3D.new()
	n.name = "Levypussi"
	var pahvi := K.pahvi(savy)
	var m := Muoto.new()
	for z: float in [0.0005, 0.0045]:
		# Reiällinen neliö: kehä sektoreina
		var seg := 48
		for i in seg:
			var a0 := TAU * i / seg
			var a1 := TAU * (i + 1) / seg
			var o0 := _nelioon(a0)
			var o1 := _nelioon(a1)
			var s0 := Vector2(cos(a0), sin(a0)) * 0.047
			var s1 := Vector2(cos(a1), sin(a1)) * 0.047
			var k := Vector3(0, HOLKKI.y / 2.0, z)
			var g := [PackedVector3Array([k + Vector3(s0.x, s0.y, 0), k + Vector3(s1.x, s1.y, 0)]), PackedVector3Array([k + Vector3(o0.x, o0.y, 0), k + Vector3(o1.x, o1.y, 0)])]
			m.hila(g, pahvi)
			m.hila([g[1], g[0]], pahvi)
	m.solmu(n, "Pahvi")
	for sx: float in [-1.0, 1.0]:  # liimasaumat
		S.laatikko(n, Vector3(0.003, HOLKKI.y, 0.005), Vector3(sx * (HOLKKI.x / 2.0 - 0.0015), HOLKKI.y / 2.0, 0.0025), K.pahvi(savy.darkened(0.15)))
	S.laatikko(n, Vector3(HOLKKI.x, 0.003, 0.005), Vector3(0, 0.0015, 0.0025), K.pahvi(savy.darkened(0.15)))
	var l := Kyltit.lappu(n, otsikko, {"font": 17, "lev": 0.5})
	var lev: float = l.get_meta("width", 0.8)
	var s := minf(0.205 / maxf(lev, 0.1), 0.24)
	l.scale = Vector3.ONE * s
	l.position = Vector3(-0.012 + 0.008 * (siemen % 3), HOLKKI.y - 0.0145, 0.0052)
	l.rotation.z = deg_to_rad([-1.2, 0.8, -0.4, 1.4, 0.3][siemen % 5])
	return n


static func _nelioon(a: float) -> Vector2:
	var v := Vector2(cos(a), sin(a))
	return v * (HOLKKI.x / 2.0) / maxf(absf(v.x), absf(v.y))
