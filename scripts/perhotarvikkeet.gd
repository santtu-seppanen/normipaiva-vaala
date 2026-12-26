extends RefCounted
## Linnanvirran perhopöydän tavarat: sidontapuristin, rullapidin, sulkapihdit, sakset, lakkaneula ja -pullo, tarvikelaatikko koukkuineen,
## lankoineen ja sulkineen, perhorasia, termospullo ja kuksa. Käyttäjät: kajaani.gd _build_perho (poyta) ja perhonsidonta_game.gd.
## Esikuvat: Suomen Metsästysmuseon sidontapuristin 1960 (vihreä ruuvipuristin, pyöreä terästolppa, pyälletty musta nuppi, pitkä hylsy,
## jonka päässä pienet leuat ja takana kiristysmutteri tappeineen) ja kuvat perhonsitojista 1990 (lokerolaatikko lankarullineen, lankapidin
## valkoisella rullalla, ruskeat lakkapullot, sakset ja sulkapihdit). Ks. docs/tekijanoikeudet.md.
## Pöydän kehys: origo pöytälevyn yläpinnan keskellä, +Z sitojaan, -Z joelle. Käsityökalujen origo on kärjessä ja +Y kädestä kärkeen.

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const Keikka := preload("res://scripts/keikkakamat.gd")
const Moottori := preload("res://scripts/horizon_moottori.gd")
const Malli := preload("res://scripts/perho_malli.gd")
const Kyltit := preload("res://scripts/kyltit.gd")

const TERAS := Color(0.66, 0.67, 0.69)
const VIHREA := Color(0.13, 0.27, 0.19)
const MUSTA := Color(0.04, 0.04, 0.045)
const MESSINKI := Color(0.72, 0.55, 0.24)

const REUNA := 0.31  # pöydän etureuna (z): alempi levy tulee sentin ulommas
const PAKSUUS := 0.06  # pöytälevyt yhteensä
const TOLPPA := Vector3(0.0, 0.0, 0.283)  # puristimen tolpan juuri pöydällä
const NIVEL := Vector3(0.0, 0.168, 0.283)  # hylsyn ja tolpan risteys
const KULMA := 0.49  # varren suunta: silmä oikealle ja poispäin sitojasta (rad), jolloin käden kierros näkyy ellipsinä
const NOUSU := 0.5  # hylsyn nousukulma
const HYLSY := 0.072  # nivelestä leukojen kärkeen

const LAATIKKO := Vector3(0.0, 0.0, -0.062)  # tarvikelaatikon keskikohta
const SARAKE := 0.104
const RIVIT := {2: -0.052, 1: 0.012, 0: 0.063}  # sulat takana, langat keskellä, koukut edessä (z laatikossa)


static func varsi_kanta() -> Basis:
	var x := Vector3(cos(KULMA), 0, -sin(KULMA))
	return Basis(x, Vector3.UP, x.cross(Vector3.UP))


static func hylsyn_suunta() -> Vector3:
	return varsi_kanta() * Vector3(cos(NOUSU), sin(NOUSU), 0)


## Leukojen kärki, jossa koukun mutka on.
static func leuka() -> Vector3:
	return NIVEL + hylsyn_suunta() * HYLSY


## Koukun kehys (perho_malli.gd) puristimessa.
static func koukun_paikka(id: String) -> Transform3D:
	var b := varsi_kanta()
	return Transform3D(b, leuka() - hylsyn_suunta() * 0.0016 - b * Malli.pito(id))


static func _aine(c: Color, karheus := 0.5, metalli := 0.0) -> StandardMaterial3D:
	return Keikka.aine(c, karheus, metalli)


static func _osa(p: Node3D, m: Mesh, pos: Vector3, a: Material, kanta := Basis()) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = a
	mi.transform = Transform3D(kanta, pos)
	p.add_child(mi)
	return mi


## Sileä lanka pisteiden läpi (Catmull-Rom), säteet päästä päähän.
static func _lanka(p: Node3D, pts: Array, r0: float, r1: float, a: Material, sivut := 8, jako := 6) -> MeshInstance3D:
	var v := PackedVector3Array()
	for i in pts.size() - 1:
		for j in jako:
			v.append((pts[i] as Vector3).cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, pts.size() - 1)], float(j) / jako))
	v.append(pts[-1])
	var sa := PackedFloat32Array()
	for i in v.size():
		sa.append(lerpf(r0, r1, float(i) / (v.size() - 1)))
	var am := ArrayMesh.new()
	Malli._putki(am, v, sa, sivut)
	return _osa(p, am, Vector3.ZERO, a)


## Pyälletty nuppi pisteessä c akselin d suuntaan (c = alapinnan keskikohta).
static func _nuppi(p: Node3D, c: Vector3, d: Vector3, r: float, h: float, a: Material, hampaita := 22) -> MeshInstance3D:
	var ulko := PackedVector2Array()
	for i in hampaita * 2:
		var w := TAU * i / (hampaita * 2)
		ulko.append(Vector2(cos(w), sin(w)) * (r if i % 2 == 0 else r * 0.93))
	return _osa(p, Moottori.levy(ulko, 0.0, h, minf(h, r) * 0.12), c, a, Moottori._akselille(d))


# --- Puristin -------------------------------------------------------------------------------------------------------------

## Sidontapuristin pöydän kehyksessä. Palauttaa {"solmu", "nuppi": takamutteri (pyörii oman +Y:nsä ympäri), "nuppi_tf"}.
static func puristin() -> Dictionary:
	var n := Node3D.new()
	n.name = "Puristin"
	var maali := _aine(VIHREA, 0.38, 0.1)
	var teras := _aine(TERAS, 0.24, 0.95)
	var tumma := _aine(Color(0.44, 0.45, 0.47), 0.36, 0.75)
	var musta := _aine(MUSTA, 0.4)
	# Ruuvipuristin pöydän reunassa: yläleuka levyn päällä, selkä reunan ulkopuolella ja alaleuka ruuveineen.
	var z0 := REUNA + 0.003
	var profiili := PackedVector2Array([Vector2(0.262, 0.0), Vector2(0.262, 0.012), Vector2(z0 + 0.008, 0.014), Vector2(z0 + 0.017, 0.006), Vector2(z0 + 0.018, -PAKSUUS - 0.02),
		Vector2(z0 + 0.012, -PAKSUUS - 0.034), Vector2(0.272, -PAKSUUS - 0.036), Vector2(0.268, -PAKSUUS - 0.024), Vector2(z0, -PAKSUUS - 0.018), Vector2(z0, 0.0)])
	var runko := PackedVector2Array()
	for q in profiili:
		runko.append(q)  # levy() piirtää xz-tasoon: x = pöydän z, z = pöydän y
	_osa(n, Moottori.levy(runko, -0.013, 0.013, 0.0022), Vector3.ZERO, maali, Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)))
	var rz := 0.283
	Moottori.sorvi(n, [Vector2(0, 0), Vector2(0.0098, 0), Vector2(0.0098, 0.0035), Vector2(0.004, 0.006), Vector2(0, 0.006)], Vector3(0, -PAKSUUS - 0.0005, rz), Vector3.DOWN, tumma)
	var kierre: Array = [Vector2(0, 0)]
	for i in 26:
		kierre.append(Vector2(0.0036 if i % 2 == 0 else 0.0043, i * 0.0021))
	kierre.append(Vector2(0, 0.0525))
	Moottori.sorvi(n, kierre, Vector3(0, -PAKSUUS - 0.006, rz), Vector3.DOWN, teras, 16)
	_nuppi(n, Vector3(0, -PAKSUUS - 0.056, rz), Vector3.DOWN, 0.0085, 0.014, tumma, 16)
	_osa(n, B.cyl(0.0019, 0.0019, 0.036, 10), Vector3(0, -PAKSUUS - 0.063, rz), teras, Basis(Vector3.BACK, PI / 2.0))
	for sx: float in [-1.0, 1.0]:
		_osa(n, B.sphere(0.0031, 12), Vector3(sx * 0.018, -PAKSUUS - 0.063, rz), teras)
	# Holkki, lukitusruuvi ja tolppa, joka kaartuu ylhäällä hylsyn kiinnikkeeseen.
	Moottori.sorvi(n, [Vector2(0, 0), Vector2(0.0125, 0), Vector2(0.0125, 0.004), Vector2(0.0102, 0.007), Vector2(0.0098, 0.026), Vector2(0.0084, 0.0285), Vector2(0, 0.0285)],
		TOLPPA + Vector3(0, 0.012, 0), Vector3.UP, maali)
	_osa(n, B.cyl(0.0022, 0.0022, 0.012, 10), TOLPPA + Vector3(0, 0.03, 0.013), teras, Basis(Vector3.RIGHT, PI / 2.0))
	_nuppi(n, TOLPPA + Vector3(0, 0.03, 0.016), Vector3.BACK, 0.0065, 0.007, musta, 16)
	_osa(n, B.cyl(0.0048, 0.0048, NIVEL.y - 0.03, 18), TOLPPA + Vector3(0, (NIVEL.y + 0.03) / 2.0, 0), teras)
	# Hylsyn kiinnike: pyöristetty kappale, jonka läpi hylsy kulkee; musta nuppi sitojan puolella.
	var d := hylsyn_suunta()
	var sivu := varsi_kanta().z
	var kk := PackedVector2Array()
	for i in 24:
		var w := TAU * i / 24.0
		kk.append(Vector2(cos(w) * 0.0125, sin(w) * 0.0125))
	_osa(n, Moottori.levy(kk, -0.0095, 0.0095, 0.0016), NIVEL, maali, Moottori._akselille(sivu))
	_osa(n, B.cyl(0.003, 0.003, 0.014, 12), NIVEL + sivu * 0.0125, teras, Moottori._akselille(sivu))
	_nuppi(n, NIVEL + sivu * 0.0165, sivu, 0.0092, 0.0085, musta, 20)
	# Hylsy: sorvattu putki renkaineen, kartiopää ja kaksi leukaa.
	Moottori.sorvi(n, [Vector2(0, -0.041), Vector2(0.0058, -0.041), Vector2(0.0066, -0.0395), Vector2(0.0066, 0.030), Vector2(0.0074, 0.0308), Vector2(0.0074, 0.0338), Vector2(0.0066, 0.0346),
		Vector2(0.0062, 0.041), Vector2(0.0044, 0.0475), Vector2(0, 0.0475)], NIVEL, d, teras, 28)
	for sv: float in [-1.0, 1.0]:
		var le := Moottori.sorvi(n, [Vector2(0, 0), Vector2(0.0040, 0), Vector2(0.0036, 0.008), Vector2(0.0022, 0.0185), Vector2(0.0013, HYLSY - 0.0462), Vector2(0, HYLSY - 0.0458)],
			NIVEL + d * 0.0462 + sivu * sv * 0.00125, d, tumma, 18)
		# Litteä sisäpinta: leuka on puolikas kartio.
		le.basis = Basis(sivu.cross(d), d, sivu) * Basis.from_scale(Vector3(1, 1, 0.33))
	# Takamutteri tappeineen: tästä leuat kiristetään.
	var nup := Node3D.new()
	nup.name = "Nuppi"
	nup.transform = nuppi_tf()
	n.add_child(nup)
	_nuppi(nup, Vector3(0, -0.010, 0), Vector3.UP, 0.0092, 0.017, tumma, 24)
	Moottori.sorvi(nup, [Vector2(0, -0.016), Vector2(0.0046, -0.016), Vector2(0.0056, -0.0145), Vector2(0.0056, -0.0098), Vector2(0, -0.0098)], Vector3.ZERO, Vector3.UP, teras)
	_osa(nup, B.cyl(0.0014, 0.0014, 0.032, 10), Vector3(0, -0.0125, 0), teras, Basis(Vector3.BACK, PI / 2.0))
	for sx: float in [-1.0, 1.0]:
		_osa(nup, B.sphere(0.0023, 10), Vector3(sx * 0.016, -0.0125, 0), teras)
	nup.set_meta("liikkuu", true)
	Keikka.tiivista(n)
	return {"solmu": n, "nuppi": nup}


## Takamutterin kehys: +Y hylsyn suuntaan.
static func nuppi_tf() -> Transform3D:
	var d := hylsyn_suunta()
	var z := varsi_kanta().z
	return Transform3D(Basis(d.cross(z), d, z), NIVEL - d * 0.049)


# --- Käsityökalut (origo kärjessä, +Y kädestä kärkeen) ---------------------------------------------------------------------

const PIDIN_PIT := 0.102

## Rullapidin: putki, jonka päästä lanka tulee, teräslankakehikko ja rulla. Metat: rulla (Node3D, pyörii X:n ympäri), lanka (MeshInstance3D).
static func rullapidin(vari: String) -> Node3D:
	var n := Node3D.new()
	var teras := _aine(TERAS, 0.2, 0.95)
	Moottori.sorvi(n, [Vector2(0.0011, -0.0004), Vector2(0.0019, 0.0), Vector2(0.0023, -0.0012), Vector2(0.0017, -0.0028), Vector2(0.0017, -0.044), Vector2(0.0011, -0.044)].map(
		func(q: Vector2) -> Vector2: return q), Vector3.ZERO, Vector3.UP, teras, 18)
	_osa(n, B.cyl(0.0017, 0.0017, 0.0415, 16), Vector3(0, -0.0233, 0), teras)
	Moottori.sorvi(n, [Vector2(0, -0.058), Vector2(0.0036, -0.058), Vector2(0.0043, -0.0565), Vector2(0.0043, -0.0455), Vector2(0.0032, -0.043), Vector2(0, -0.043)], Vector3.ZERO, Vector3.UP,
		_aine(MESSINKI.darkened(0.12), 0.58, 0.8), 20)  # harjattu: auringossa ei häikäise lähikuvassa
	for sx: float in [-1.0, 1.0]:
		_lanka(n, [Vector3(sx * 0.0018, -0.052, 0), Vector3(sx * 0.0032, -0.060, 0), Vector3(sx * 0.0125, -0.069, 0), Vector3(sx * 0.0186, -0.079, 0), Vector3(sx * 0.0182, -0.0885, 0)], 0.0011, 0.0011, teras)
		Moottori.sorvi(n, [Vector2(0, 0), Vector2(0.0052, 0), Vector2(0.0058, 0.0012), Vector2(0.0036, 0.0042), Vector2(0, 0.0042)], Vector3(sx * 0.0195, -0.089, 0), Vector3(-sx, 0, 0), _aine(MUSTA, 0.5), 16)
	var r := lankarulla(vari)
	r.name = "Rulla"
	r.position = Vector3(0, -0.089, 0)
	r.set_meta("liikkuu", true)
	n.add_child(r)
	Keikka.tiivista(n)
	n.set_meta("rulla", r)
	return n


## Lankarulla: valkoinen muovirulla (akseli X, pituus 28 mm), lanka kerroksittain.
static func lankarulla(vari: String) -> Node3D:
	var n := Node3D.new()
	var valko := _aine(Color(0.9, 0.89, 0.84), 0.45)
	for sx: float in [-1.0, 1.0]:
		Moottori.sorvi(n, [Vector2(0.0034, 0), Vector2(0.0102, 0), Vector2(0.0112, 0.0008), Vector2(0.0112, 0.0024), Vector2(0.0104, 0.0032), Vector2(0.0034, 0.0032)], Vector3(sx * 0.0142, 0, 0), Vector3(-sx, 0, 0), valko, 26)
	var prof: Array = [Vector2(0, -0.0112)]
	for i in 41:
		prof.append(Vector2(0.0089 + 0.00022 * (i % 2) - 0.0006 * pow(absf(i - 20.0) / 20.0, 4.0), -0.0112 + 0.0224 * i / 40.0))
	prof.append(Vector2(0, 0.0112))
	Moottori.sorvi(n, prof, Vector3.ZERO, Vector3.RIGHT, Malli.lanka_aine(vari), 26)
	return n


## Sulkapihdit: pisaran muotoinen jousilanka, jonka päät ristissä muodostavat leuat; toisessa leuassa punainen kumi.
static func pihdit() -> Node3D:
	var n := Node3D.new()
	var teras := _aine(TERAS, 0.2, 0.95)
	for sx: float in [-1.0, 1.0]:
		_lanka(n, [Vector3(0, -0.0625, 0), Vector3(sx * 0.0065, -0.0600, 0), Vector3(sx * 0.0098, -0.0510, 0), Vector3(sx * 0.0072, -0.0400, 0), Vector3(sx * 0.0012, -0.0270, sx * 0.0008), Vector3(-sx * 0.0022, -0.0190, sx * 0.0008),
			Vector3(-sx * 0.0014, -0.0110, 0)], 0.00095, 0.00095, teras)
		_osa(n, B.boxm(Vector3(0.0011, 0.0125, 0.0034)), Vector3(-sx * 0.0008, -0.0060, 0), teras if sx > 0.0 else _aine(Color(0.62, 0.08, 0.06), 0.7), Basis(Vector3.BACK, sx * 0.04))
	return Keikka.tiivista(n)


## Pienet kullatut sakset. Metat: terat = [Node3D, Node3D] (rotation.z avaa), nivel = kohta.
static func sakset() -> Node3D:
	var n := Node3D.new()
	var teras := _aine(TERAS, 0.16, 0.95)
	var kulta := _aine(Color(0.83, 0.62, 0.22), 0.25, 0.95)
	var terat: Array = []
	for sx: float in [-1.0, 1.0]:
		var t := Node3D.new()
		t.position = Vector3(0, -0.032, sx * 0.0009)
		n.add_child(t)
		var ter := PackedVector2Array([Vector2(-0.0028 * sx, 0.004), Vector2(-0.0003 * sx, -0.0325), Vector2(0.0009 * sx, -0.030), Vector2(0.0036 * sx, -0.002), Vector2(0.0030 * sx, 0.005)])
		_osa(t, Moottori.levy(ter, -0.0008, 0.0008, 0.0003), Vector3.ZERO, teras, Basis(Vector3.RIGHT, PI / 2.0))
		_lanka(t, [Vector3(sx * 0.0008, 0.0, 0), Vector3(-sx * 0.0030, -0.010, 0), Vector3(-sx * 0.0042, -0.022, 0), Vector3(-sx * 0.0052, -0.030, 0)], 0.0022, 0.0017, kulta)
		var rengas: Array = []
		for i in 17:
			var w := TAU * i / 16.0 + PI / 2.0
			rengas.append(Vector3(-sx * 0.0118 + cos(w) * 0.0088, -0.0405 + sin(w) * 0.0118, 0))
		_lanka(t, rengas, 0.0016, 0.0016, kulta, 8, 2)
		t.set_meta("liikkuu", true)
		terat.append(t)
	Moottori.sorvi(n, [Vector2(0, -0.0024), Vector2(0.0024, -0.0022), Vector2(0.0026, 0.0018), Vector2(0.0016, 0.0027), Vector2(0, 0.0028)], Vector3(0, -0.032, 0), Vector3.BACK, _aine(MESSINKI, 0.3, 0.9), 14)
	Keikka.tiivista(n)
	n.set_meta("terat", terat)
	return n


## Lakkaneula: teräsneula sorvatussa puuvarressa. Meta tippa = lakkatippa neulan kärjessä.
static func neula() -> Node3D:
	var n := Node3D.new()
	_lanka(n, [Vector3.ZERO, Vector3(0, -0.012, 0), Vector3(0, -0.036, 0)], 0.00012, 0.00062, _aine(TERAS, 0.16, 0.95), 8)
	Moottori.sorvi(n, [Vector2(0, -0.041), Vector2(0.0029, -0.041), Vector2(0.0029, -0.0355), Vector2(0.0018, -0.0335), Vector2(0, -0.0335)], Vector3.ZERO, Vector3.UP, _aine(MESSINKI, 0.28, 0.9), 18)
	Moottori.sorvi(n, [Vector2(0, -0.122), Vector2(0.0034, -0.121), Vector2(0.0052, -0.117), Vector2(0.0058, -0.105), Vector2(0.0050, -0.088), Vector2(0.0042, -0.070), Vector2(0.0052, -0.056), Vector2(0.0050, -0.047),
		Vector2(0.0034, -0.041), Vector2(0, -0.041)], Vector3.ZERO, Vector3.UP, K.puu(Color(0.5, 0.27, 0.13), 1), 20)
	Keikka.tiivista(n)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.86, 0.6, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.03
	m.clearcoat_enabled = true
	var t := _osa(n, B.sphere(0.0013, 16), Vector3(0, -0.0004, 0), m)
	t.name = "Tippa"
	n.set_meta("tippa", t)
	return n


# --- Pöydän tavarat ---------------------------------------------------------------------------------------------------------

## Ruskea lakkapullo, musta korkki ja etiketti; auki = korkki vieressä.
static func lakkapullo(auki := false) -> Node3D:
	var n := Node3D.new()
	var lasi := StandardMaterial3D.new()
	lasi.albedo_color = Color(0.33, 0.13, 0.03, 0.88)
	lasi.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lasi.roughness = 0.06
	lasi.metallic_specular = 0.8
	Moottori.sorvi(n, [Vector2(0, 0), Vector2(0.0142, 0), Vector2(0.0158, 0.0016), Vector2(0.0158, 0.030), Vector2(0.0135, 0.0355), Vector2(0.0072, 0.0385), Vector2(0.0068, 0.0455), Vector2(0, 0.0455)], Vector3.ZERO, Vector3.UP, lasi, 28)
	Moottori.sorvi(n, [Vector2(0.01595, 0.006), Vector2(0.0161, 0.006), Vector2(0.0161, 0.0265), Vector2(0.01595, 0.0265)], Vector3.ZERO, Vector3.UP, _aine(Color(0.93, 0.89, 0.76), 0.8), 28)
	var k := Node3D.new()
	n.add_child(k)
	_nuppi(k, Vector3.ZERO, Vector3.UP, 0.0088, 0.0125, _aine(MUSTA, 0.35), 22)
	k.position = Vector3(0.026, 0.0, 0.012) if auki else Vector3(0, 0.0405, 0)
	Keikka.tiivista(n)
	var t := Label3D.new()
	t.text = "SITOJAN\nLAKKA"
	t.font = Kyltit.fontti("virallinen")
	t.font_size = 48
	t.pixel_size = 0.0065 / 48.0
	t.modulate = Color(0.25, 0.1, 0.05)
	t.outline_size = 0
	t.shaded = true
	t.position = Vector3(0, 0.0165, 0.0163)
	n.add_child(t)
	return n


## Puinen lokerolaatikko, jossa vaihtoehdot: takarivissä sulat, keskellä lankarullat, edessä koukut korkkipaloissa.
## Palauttaa {"solmu", "valinnat": {rivi: [Node3D x 3]}}: valittu nousee lokerostaan (perhonsidonta_game.gd).
static func laatikko() -> Dictionary:
	var n := Node3D.new()
	n.name = "Tarvikelaatikko"
	var puu := K.puu(Color(0.52, 0.33, 0.17), 0)
	var puu_z := K.puu(Color(0.5, 0.31, 0.16), 2)
	var pohja := K.puu(Color(0.66, 0.48, 0.28), 0)
	var lev := SARAKE * 3.0 + 0.012
	var z0 := -0.100
	var z1 := 0.094
	_osa(n, B.boxm(Vector3(lev, 0.006, z1 - z0)), Vector3(0, 0.003, (z0 + z1) / 2.0), pohja)
	for z: float in [z0, z1]:
		_osa(n, B.boxm(Vector3(lev + 0.012, 0.034, 0.007)), Vector3(0, 0.017, z), puu)
	for z: float in [-0.013, 0.037]:
		_osa(n, B.boxm(Vector3(lev, 0.024, 0.004)), Vector3(0, 0.015, z), puu)
	for i in 4:
		var x := (i - 1.5) * SARAKE
		_osa(n, B.boxm(Vector3(0.007 if i in [0, 3] else 0.004, 0.034 if i in [0, 3] else 0.024, z1 - z0)), Vector3(x + (-0.004 if i == 0 else 0.004 if i == 3 else 0.0), 0.017 if i in [0, 3] else 0.015, (z0 + z1) / 2.0), puu_z)
	for sx: float in [-1.0, 1.0]:  # messinkikulmat
		for z: float in [z0, z1]:
			_osa(n, B.boxm(Vector3(0.016, 0.02, 0.0084)), Vector3(sx * (lev / 2.0 - 0.003), 0.02, z), _aine(MESSINKI, 0.35, 0.85))
	var valinnat := {0: [], 1: [], 2: []}
	var korkki := _aine(Color(0.72, 0.53, 0.33), 0.95)
	for i in 3:
		var x := (i - 1.0) * SARAKE
		# Koukku korkkipalassa: varsi pystyssä näkyisi pistona, joten koukku lepää korkin urassa kyljellään.
		var kn := Node3D.new()
		kn.position = Vector3(x, 0.0065, RIVIT[0])
		n.add_child(kn)
		_osa(kn, Moottori.levy(_soikio(0.040, 0.0205), 0.0, 0.011, 0.0022), Vector3.ZERO, korkki)
		var id: String = Malli.KOUKUT.keys()[i]
		var hk := MeshInstance3D.new()
		hk.mesh = Malli.koukkuverkko(id)
		hk.material_override = _aine(Color(0.2, 0.135, 0.075), 0.26, 0.9)
		var q: Dictionary = Malli.KOUKUT[id]
		hk.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(-float(q.len) * 0.45, 0.0128, -float(q.kita) * 0.45))
		kn.add_child(hk)
		valinnat[0].append(kn)
		var ln := lankarulla(Malli.LANGAT.keys()[i])
		ln.position = Vector3(x, 0.0175, RIVIT[1])
		n.add_child(ln)
		valinnat[1].append(ln)
		var sid: String = Malli.SULAT.keys()[i]
		var sn := Node3D.new()
		sn.position = Vector3(x, 0.013, RIVIT[2])
		n.add_child(sn)
		_osa(sn, B.boxm(Vector3(0.094, 0.0012, 0.068)), Vector3(0, -0.006, 0), _aine(Color(0.93, 0.92, 0.88), 0.9))  # valkoinen kortti
		for j in 3:  # kolme sulkaa limittäin
			var su := Malli.irtosulka(sid, 0.078)
			su.transform = Transform3D(Basis(Vector3.UP, 0.14 * (j - 1)) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(-0.040, 0.0035 * j, 0.012 * (j - 1) + 0.002))
			sn.add_child(su)
		valinnat[2].append(sn)
		for v: Node3D in [kn, ln, sn]:
			v.set_meta("liikkuu", true)
	Keikka.tiivista(n)
	return {"solmu": n, "valinnat": valinnat}


static func _soikio(a: float, b: float, m := 28) -> PackedVector2Array:
	var v := PackedVector2Array()
	for i in m:
		var w := TAU * i / m
		v.append(Vector2(signf(cos(w)) * pow(absf(cos(w)), 0.6) * a, signf(sin(w)) * pow(absf(sin(w)), 0.6) * b))
	return v


## Perhorasia auki: harmaa metallirasia, vaahtomuovirivit ja oikeat pienet perhot.
static func perhorasia() -> Node3D:
	var n := Node3D.new()
	var pelti := _aine(Color(0.45, 0.47, 0.5), 0.35, 0.7)
	var sisus := _aine(Color(0.86, 0.85, 0.78), 0.9)
	var kansi := Node3D.new()
	kansi.position = Vector3(0, 0.017, -0.052)
	kansi.rotation.x = 1.15
	n.add_child(kansi)
	for p: Node3D in [n, kansi]:
		var s := 1.0 if p == n else -1.0
		var o := Vector3(0, 0, 0) if p == n else Vector3(0, 0, -0.052)
		_osa(p, Moottori.levy(_soikio(0.085, 0.052), 0.0, 0.0022, 0.0008), o, pelti)
		var reuna := PackedVector3Array()
		for q in _soikio(0.084, 0.051, 40):
			reuna.append(Vector3(q.x, 0, q.y))
		reuna.append(reuna[0])
		for i in 40:
			var a := reuna[i]
			var b := reuna[i + 1]
			var m := (a + b) / 2.0
			_osa(p, B.boxm(Vector3(a.distance_to(b) + 0.0004, 0.0155, 0.0014)), o + m + Vector3(0, 0.0078, 0), pelti, Basis(Vector3.UP, atan2(-(b - a).z, (b - a).x)))
		_osa(p, Moottori.levy(_soikio(0.080, 0.047), 0.002, 0.006, 0.0008), o, sisus)
		for r in 3:
			var z := (r - 1) * 0.027
			_osa(p, B.boxm(Vector3(0.128 - 0.02 * absf(r - 1.0), 0.0045, 0.006)), o + Vector3(0, 0.0078, z), sisus)
			for i in 4 if r != 1 else 5:
				var lkm := 4 if r != 1 else 5
				var tyyppi: String = ["kuiva", "nymfi", "kuiva"][r] if s > 0.0 else ["streameri", "nymfi", "kuiva"][r]
				var f := Malli.valmis({"type": tyyppi, "hook": tyyppi, "thread": ["musta", "punainen", "oliivi"][(i + r) % 3]}, true)
				var q: Dictionary = Malli.KOUKUT[tyyppi]
				f.transform = Transform3D(Basis(Vector3.UP, 0.12 * ((i * 7 + r) % 3 - 1)) * Basis.from_scale(Vector3.ONE * 0.62),
					o + Vector3((i - (lkm - 1) / 2.0) * 0.029 - float(q.len) * 0.3, 0.0102 + float(q.kita) * 0.62, z))
				f.set_meta("perho", true)
				p.add_child(f)
	# Rasian osat yhteen, perhot erikseen (MultiMesh); perhot näkyvät vain läheltä.
	for f in n.find_children("*", "MultiMeshInstance3D", true, false):
		(f as GeometryInstance3D).visibility_range_end = 4.0
	for f in n.find_children("*", "MeshInstance3D", true, false):
		if f.get_parent().has_meta("perho"):
			(f as GeometryInstance3D).visibility_range_end = 4.0
	return n


## Termospullo (vihreä kuori, muki korkkina) ja kuksa.
static func termos() -> Node3D:
	var n := Node3D.new()
	Moottori.sorvi(n, [Vector2(0, 0), Vector2(0.037, 0), Vector2(0.040, 0.003), Vector2(0.040, 0.012), Vector2(0.0385, 0.014), Vector2(0.0385, 0.205), Vector2(0.036, 0.215), Vector2(0.034, 0.218), Vector2(0, 0.218)], Vector3.ZERO, Vector3.UP,
		_aine(Color(0.1, 0.3, 0.2), 0.3, 0.35), 32)
	for y: float in [0.03, 0.19]:
		Moottori.sorvi(n, [Vector2(0.0384, y), Vector2(0.0392, y + 0.001), Vector2(0.0392, y + 0.005), Vector2(0.0384, y + 0.006)], Vector3.ZERO, Vector3.UP, _aine(TERAS, 0.25, 0.9), 32)
	Moottori.sorvi(n, [Vector2(0, 0.218), Vector2(0.035, 0.218), Vector2(0.0365, 0.222), Vector2(0.034, 0.268), Vector2(0.032, 0.273), Vector2(0, 0.273)], Vector3.ZERO, Vector3.UP, _aine(Color(0.86, 0.84, 0.76), 0.4), 32)
	return Keikka.tiivista(n)


static func kuksa() -> Node3D:
	var n := Node3D.new()
	var puu := K.puu(Color(0.56, 0.34, 0.16), 0)
	Moottori.sorvi(n, [Vector2(0, 0), Vector2(0.022, 0), Vector2(0.034, 0.010), Vector2(0.040, 0.028), Vector2(0.040, 0.046), Vector2(0.0385, 0.048), Vector2(0.0365, 0.046), Vector2(0.0365, 0.030), Vector2(0.031, 0.014), Vector2(0, 0.010)],
		Vector3.ZERO, Vector3.UP, puu, 32)
	_osa(n, B.cyl(0.0355, 0.0355, 0.0006, 32), Vector3(0, 0.034, 0), _aine(Color(0.09, 0.045, 0.02), 0.08))
	_lanka(n, [Vector3(0.036, 0.040, 0), Vector3(0.050, 0.043, 0.001), Vector3(0.064, 0.041, 0), Vector3(0.076, 0.036, 0)], 0.0085, 0.0062, puu, 12)
	return Keikka.tiivista(n)


## Riikinkukon silmäsulka (pituus n. 0,34 m, silmä päässä +X).
static func silmasulka() -> Node3D:
	var n := Node3D.new()
	_lanka(n, [Vector3.ZERO, Vector3(0.12, 0.001, 0.006), Vector3(0.24, 0.001, 0.004), Vector3(0.33, 0.001, -0.004)], 0.0014, 0.0004, _aine(Color(0.85, 0.8, 0.66), 0.5), 6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var l: Array = []
	for i in 150:
		var u := 0.12 + 0.86 * i / 149.0
		for sv: float in [-1.0, 1.0]:
			l.append([Vector3(0.33 * u, 0.0012, 0.006 * sin(u * 2.6)), Vector3(lerpf(0.5, 1.5, u), rng.randf_range(0.0, 0.08), sv), Vector3(1, 0, 0), 0.045 * rng.randf_range(0.8, 1.0) * (1.0 - 0.35 * u), 0.36, 0.2])
	n.add_child(Malli.kimppu(l, Malli.kuituaine("nymfi"), 4, 3))
	var c := Vector3(0.315, 0.0045, -0.003)
	for q: Array in [[0.026, 0.021, Color(0.42, 0.3, 0.06)], [0.019, 0.0155, Color(0.02, 0.42, 0.36)], [0.0115, 0.0095, Color(0.03, 0.05, 0.33)]]:
		c.y += 0.0004
		_osa(n, Moottori.levy(_soikio(q[0], q[1]), 0.0, 0.0004, 0.0001), c, _aine(q[2], 0.32, 0.55))
		c.x += 0.003
	return n


# --- Koko pöytä ---------------------------------------------------------------------------------------------------------

const TYOKALUT := {  # paikka huovalla ja kierto (rad): työkalu makaa kyljellään, kärki poispäin sitojasta
	"sakset": [Vector3(0.232, 0.0052, 0.092), 0.12], "pihdit": [Vector3(0.275, 0.0052, 0.105), -0.06],
	"neula": [Vector3(0.312, 0.0092, 0.062), 0.05], "pidin": [Vector3(0.352, 0.0145, 0.085), -0.1]}
const LAKKA := Vector3(0.247, 0.0, -0.045)


static func lepo(nimi: String) -> Transform3D:
	var q: Array = TYOKALUT[nimi]
	return Transform3D(Basis(Vector3.UP, q[1]) * Basis(Vector3.RIGHT, -PI / 2.0), q[0])


## Kaikki pöydän tavarat solmun p lapsiksi (pöydän kehys). Palauttaa osat pelille.
static func poyta(p: Node3D) -> Dictionary:
	var o := puristin()
	p.add_child(o.solmu)
	var la := laatikko()
	(la.solmu as Node3D).position = LAATIKKO
	p.add_child(la.solmu)
	o["laatikko"] = la.solmu
	o["valinnat"] = la.valinnat
	# Vihreä huopa työkalujen alla.
	_osa(p, Moottori.levy(PackedVector2Array([Vector2(0.205, 0.04), Vector2(0.385, 0.04), Vector2(0.385, 0.215), Vector2(0.205, 0.215)]), 0.0, 0.003, 0.0008), Vector3.ZERO, K.kangas(Color(0.16, 0.24, 0.17), 0, Color(0.13, 0.2, 0.14), Color(0.1, 0.16, 0.11)))
	for q: Array in [["sakset", sakset()], ["pihdit", pihdit()], ["neula", neula()], ["pidin", rullapidin("musta")]]:
		var t: Node3D = q[1]
		t.transform = lepo(q[0])
		t.name = str(q[0]).capitalize()
		p.add_child(t)
		o[q[0]] = t
	((o.neula as Node3D).get_meta("tippa") as Node3D).visible = false
	var pullo := lakkapullo(true)
	pullo.position = LAKKA
	pullo.rotation.y = -0.25
	p.add_child(pullo)
	var pullo2 := lakkapullo()
	pullo2.position = Vector3(0.292, 0, -0.085)
	pullo2.rotation.y = 0.5
	p.add_child(pullo2)
	var ra := perhorasia()
	ra.position = Vector3(-0.315, 0, 0.105)
	ra.rotation.y = 0.35
	p.add_child(ra)
	o["rasia"] = ra
	var ku := kuksa()
	ku.position = Vector3(-0.265, 0, -0.205)
	ku.rotation.y = 2.4
	p.add_child(ku)
	var si := silmasulka()
	si.position = Vector3(0.06, 0.003, -0.235)
	si.rotation.y = -0.12
	p.add_child(si)
	return o
