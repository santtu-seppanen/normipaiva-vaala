extends Node3D
## Sinisen matkustajavaunun avattava ovi: aukko korin kyljessä, oven levy, askelkuopan luukku ja eteinen. Tehdään yhteen
## oveen vasta, kun sitä tarvitaan (hyvästit, V-121): muut ovet ovat maalausta (juna_vaunu.gdshaderinc).
## Esikuvat: Commonsin Ein_tai_Eip_vaunun_ovi.jpg (ovi sisältä) ja Eit_23060_Helsinki.jpg (ovi ulkoa), docs/tekijanoikeudet.md.
## Kehys on vaunun (junamalli.gd): y = 0 kiskon yläpinta, puoli s = +1 tai -1 (x), pää d = +1 tai -1 (z). Saranat ovat vaunun
## keskustan puolella ja ovi aukeaa ulos 88 astetta: tartuntakaide alkaa 3 cm:n päästä karmista, joten pidemmälle se ei käänny.

const B := preload("res://scripts/build.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Junamalli := preload("res://scripts/junamalli.gd")
const Lukko := preload("res://scripts/lukko.gd")

const KYLKI := 1.55
const OVI_L := 0.42  # oven puolikkaat (juna_vaunu.gdshaderinc OVI)
const OVI_K := 1.16
const OVI_Y := 2.24
const PAKSUUS := 0.045
const LATTIA := 1.20  # eteisen lattia
const KUOPPA := 1.10  # askelkuopan pohja (kynnys)
const KUOPPA_X := 1.22  # lattian reuna askelkuopan kohdalla
## Astuinpinnat ulkoa sisään: [x, y] (junamalli.gd _vaunu: astimet).
const ASKELMAT := [[1.47, 0.4375], [1.40, 0.7575], [1.37, KUOPPA], [1.02, LATTIA]]
const AUKI := deg_to_rad(88.0)
const KESTO := 1.1

var s := 1.0
var d := 1.0
var pituus := 26.4
var oz := 0.0  # oven keskikohta z
var auki := 0.0  # 0 kiinni, 1 auki
var _tavoite := 0.0
var _lehti: Node3D
var _luukku: Node3D

static var _m := {}


## Oven tekeminen vaunuun n. Korin varjostin vaihtuu tässä vaunussa versioon, jossa oven kohta on auki.
static func tee(vaunu: Node3D, ln: float, puoli: float, paa: float) -> Node3D:
	var o: Node3D = (load("res://scripts/vaunun_ovi.gd") as GDScript).new()
	o.name = "Ovi"
	o.s = puoli
	o.d = paa
	o.pituus = ln
	o.oz = paa * (ln / 2.0 - 1.45)
	vaunu.add_child(o)
	return o


func _ready() -> void:
	var malli: MeshInstance3D = get_parent().get_node("Malli")
	for i in malli.mesh.get_surface_count():
		var m := malli.mesh.surface_get_material(i) as ShaderMaterial
		if m != null and m.shader.resource_path.ends_with("juna_vaunu.gdshader"):
			malli.set_surface_override_material(i, _kori(m, 0.0))
			_rakenna(_kori(m, 1.0))
	aseta(0.0)


func _kori(m: ShaderMaterial, lehti: float) -> ShaderMaterial:
	var o := {"aukko": Vector3(s, oz, lehti)}
	for k: String in ["pituus", "ravintola", "valo"]:
		o[k] = m.get_shader_parameter(k)
	return B.shader_mat("res://shaders/juna_vaunu_ovi.gdshader", o)


func avaa() -> void:
	if _tavoite < 1.0:
		_tavoite = 1.0
		Sfx.play_on(self, "door", -2.0)


func sulje() -> void:
	if _tavoite > 0.0:
		_tavoite = 0.0


func _process(delta: float) -> void:
	if is_equal_approx(auki, _tavoite):
		return
	aseta(move_toward(auki, _tavoite, delta / KESTO))
	if auki == 0.0:
		Sfx.play_on(self, "door_close", 0.0)


## Oven asento 0..1. Luukku kääntyy oven levyä vasten pystyyn ennen kuin se ehtisi karmin kohdalle.
func aseta(k: float) -> void:
	auki = k
	if _lehti == null:
		return
	var e := smoothstep(0.0, 1.0, k)
	_lehti.transform = _kierto(Vector3(s * KYLKI, 0, oz - d * OVI_L), Vector3.UP, s * d * AUKI * e)
	_luukku.transform = _kierto(Vector3(s * (KYLKI - PAKSUUS - 0.012), LATTIA - 0.006, 0), Vector3.BACK, -s * PI * 0.49 * smoothstep(0.0, 0.3, k))


static func _kierto(sarana: Vector3, akseli: Vector3, kulma: float) -> Transform3D:
	var b := Basis(akseli, kulma)
	return Transform3D(b, sarana - b * sarana)


# --- Rakennus --------------------------------------------------------------------------------------------------------

static func _aine(nimi: String, vari: Color, metalli := 0.0, karheus := 0.55, hehku := 0.0, lapi := 1.0) -> StandardMaterial3D:
	if not Lukko.on(_m, nimi):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(vari, lapi)
		m.metallic = metalli
		m.roughness = karheus
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if lapi < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if hehku > 0.0:  # eteisen lamppu valaisee: korin sisään ei tule omaa valoa
			m.emission_enabled = true
			m.emission = vari
			m.emission_energy_multiplier = hehku
		Lukko.aseta(_m, nimi, m)
	return Lukko.hae(_m, nimi)


static func _beige() -> StandardMaterial3D:
	return _aine("beige", Color(0.68, 0.59, 0.44), 0.0, 0.5, 0.10)


static func _alu() -> StandardMaterial3D:
	return _aine("alu", Color(0.66, 0.67, 0.67), 0.6, 0.38)


static func _musta() -> StandardMaterial3D:
	return _aine("musta", Color(0.03, 0.03, 0.032), 0.0, 0.75)


## Pyöristetty suorakaide pystytasossa x: pisteet (x, y, z). hz ja hy = puolikkaat.
func _rengas(x: float, y: float, hz: float, hy: float, r: float, kesk_z := 0.0) -> PackedVector3Array:
	var o := PackedVector3Array()
	for p: Vector2 in Muoto.pyorista([Vector2(-hz, -hy), Vector2(hz, -hy), Vector2(hz, hy), Vector2(-hz, hy)], r, 5):
		o.append(Vector3(x, y + p.y, oz + d * kesk_z + p.x))
	return o


func _ltk(u: Muoto, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, mat: Material, viiste := 0.0) -> void:
	Junamalli._laatikko(u, Vector3((x0 + x1) / 2.0, (y0 + y1) / 2.0, oz + d * (z0 + z1) / 2.0), Vector3(absf(x1 - x0), y1 - y0, absf(z1 - z0)), mat, viiste)


func _rakenna(kuori: ShaderMaterial) -> void:
	var u := Muoto.new()
	_eteinen(u)
	_lehden_sisapuoli(u, -s)  # vastapuolen ovi pysyy kiinni
	u.solmu(self, "Eteinen")
	_lehti = Node3D.new()
	_lehti.name = "Lehti"
	add_child(_lehti)
	var q := Muoto.new()
	_lehden_sisapuoli(q, s)
	# Ulkopinta: sama varjostin ja samat koordinaatit kuin korilla, joten raidat jatkuvat oven yli.
	var nurkat := PackedVector3Array()
	for c: Array in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
		nurkat.append(Vector3(s * KYLKI, OVI_Y + OVI_K * c[1], oz + OVI_L * c[0]))
	q.kansi(nurkat, Vector3(s, 0, 0), kuori)
	q.tanko(Vector3(s * 1.56, 2.02, oz + d * 0.30), Vector3(s * 1.60, 1.94, oz + d * 0.20), 0.014, _alu(), -1.0, 6)  # kahva
	q.solmu(_lehti, "Levy")
	# Askelkuopan luukku: musta kumipinta ja alumiinireuna, sisänurkat pyöristetyt.
	_luukku = Node3D.new()
	_luukku.name = "Luukku"
	_lehti.add_child(_luukku)
	var l := Muoto.new()
	for k: Array in [[0.0, 0.0, _alu()], [0.018, 0.003, _musta()]]:
		var piiri: Array = [[Vector2(-0.385 + k[0], KYLKI - PAKSUUS), 0.0], [Vector2(0.385 - k[0], KYLKI - PAKSUUS), 0.0],
			[Vector2(0.385 - k[0], KUOPPA_X + 0.01 + k[0]), 0.12], [Vector2(-0.385 + k[0], KUOPPA_X + 0.01 + k[0]), 0.12]]
		var renkaat := []
		for y: float in [LATTIA - 0.012 - float(k[1]), LATTIA + float(k[1])]:
			var r := PackedVector3Array()
			for p: Vector2 in Muoto.pyorista(piiri, 0.1, 5):
				r.append(Vector3(s * p.y, y, oz + p.x))
			renkaat.append(r)
		l.loft(renkaat, k[2], true, 30.0)
	l.solmu(_luukku, "Kansi")


## Oven levyn reunat ja sisäpinta: beige pelti, musta kumitiiviste, lasi, kaide, punainen avauskahva ja kyltit.
func _lehden_sisapuoli(u: Muoto, puoli: float) -> void:
	var ulko := puoli * (KYLKI - 0.004)
	var sisa := puoli * (KYLKI - PAKSUUS)
	u.loft([_rengas(ulko, OVI_Y, OVI_L - 0.004, OVI_K - 0.004, 0.10), _rengas(sisa, OVI_Y, OVI_L - 0.004, OVI_K - 0.004, 0.10), _rengas(sisa, 2.74, 0.27, 0.48, 0.11),
		_rengas(ulko, 2.74, 0.27, 0.48, 0.11)], _beige(), false, 30.0)
	var tiiviste := []
	for p in _rengas(sisa - puoli * 0.004, 2.74, 0.285, 0.495, 0.12):
		tiiviste.append(p)
	u.putki(tiiviste, 0.017, _musta(), 6, 1, true)
	u.kansi(_rengas(puoli * (KYLKI - 0.025), 2.74, 0.275, 0.485, 0.11), Vector3(-puoli, 0, 0), _aine("ovilasi", Color(0.62, 0.74, 0.72), 0.1, 0.05, 0.0, 0.18))
	var x := sisa - puoli * 0.008
	_ltk(u, x - puoli * 0.010, x + puoli * 0.008, 2.075, 2.125, -0.38, 0.30, _alu(), 0.006)  # poikkikaide
	_ltk(u, x - puoli * 0.016, x + puoli * 0.008, 2.06, 2.24, 0.30, 0.355, _aine("puna", Color(0.62, 0.05, 0.04), 0.0, 0.4, 0.05), 0.008)  # avauskahvan kotelo
	u.tanko(Vector3(x - puoli * 0.028, 2.17, oz + d * 0.327), Vector3(x - puoli * 0.045, 2.115, oz + d * 0.40), 0.011, _aine("puna", Color.RED), -1.0, 8)
	_ltk(u, x + puoli * 0.004, x + puoli * 0.008, 2.15, 2.205, 0.02, 0.26, _aine("sinikyltti", Color(0.05, 0.10, 0.36), 0.0, 0.5, 0.08))
	u.putki([Vector3(x, 2.68, oz + d * 0.345), Vector3(x - puoli * 0.03, 2.66, oz + d * 0.345), Vector3(x - puoli * 0.03, 2.48, oz + d * 0.345), Vector3(x, 2.46, oz + d * 0.345)], 0.008, _alu(), 6, 1)
	for y: float in [1.42, 2.24, 3.06]:  # saranat keskustan puolella
		u.tanko(Vector3(x, y - 0.05, oz - d * (OVI_L - 0.012)), Vector3(x, y + 0.05, oz - d * (OVI_L - 0.012)), 0.012, _alu(), -1.0, 8)


func _eteinen(u: Muoto) -> void:
	var beige := _beige()
	var alu := _alu()
	var vaalea := _aine("vaalea", Color(0.70, 0.67, 0.58), 0.0, 0.5, 0.12)
	var matto := _aine("matto", Color(0.27, 0.285, 0.30), 0.0, 0.85, 0.05)
	var a := -0.64  # väliseinä matkustamoon
	var b := 0.62  # pääty, jossa on kulkuovi seuraavaan vaunuun
	# Lattia, askelkuoppa ja sen reunalistat. Kori kaartuu alhaalla sisään (1,49 m korkeudella 1,05), joten lattia jää sen sisään.
	_ltk(u, -s * 1.49, s * KUOPPA_X, KUOPPA - 0.02, LATTIA, a, b, matto)
	for z: Array in [[a, -OVI_L], [OVI_L, b]]:
		_ltk(u, s * KUOPPA_X, s * 1.49, KUOPPA - 0.02, LATTIA, z[0], z[1], matto)
	_ltk(u, s * KUOPPA_X, s * 1.505, KUOPPA - 0.03, KUOPPA, -OVI_L, OVI_L, matto)
	_ltk(u, s * (KUOPPA_X - 0.05), s * (KUOPPA_X + 0.004), LATTIA - 0.03, LATTIA + 0.004, -OVI_L, OVI_L, alu)
	_ltk(u, s * 1.50, s * 1.555, KUOPPA - 0.03, KUOPPA + 0.004, -OVI_L + 0.05, OVI_L - 0.05, alu)
	_ltk(u, -1.5, 1.5, 3.42, 3.45, a, b, vaalea)
	_ltk(u, -0.34, 0.34, 3.395, 3.425, -0.14, 0.10, _aine("lamppu", Color(1.0, 0.93, 0.78), 0.0, 0.4, 1.5), 0.01)
	# Kyljet ovien ympärillä ja karmit.
	for p: float in [-1.0, 1.0]:
		u.loft([_rengas(p * 1.49, 2.267, 0.665, 1.188, 0.001), _rengas(p * 1.503, OVI_Y, OVI_L, OVI_K, 0.10)], beige, false, 30.0)
		u.hila([_rengas(p * 1.551, OVI_Y, OVI_L, OVI_K, 0.10), _rengas(p * 1.495, OVI_Y, OVI_L, OVI_K, 0.10)], alu, false, 30.0, null, true)
	# Väliseinä: lasinen liukuovi, josta näkyy matkustamon valo ja penkkirivien selkänojat.
	_ltk(u, -1.5, 1.5, LATTIA, 3.42, a - 0.04, a, vaalea)
	_ltk(u, -0.42, 0.42, LATTIA, 3.26, a, a + 0.012, alu)
	_ltk(u, -0.37, 0.37, LATTIA + 0.02, 3.21, a + 0.012, a + 0.020, _aine("liukuovi", Color(0.52, 0.42, 0.29), 0.0, 0.45, 0.08))
	_ltk(u, -0.27, 0.27, 1.95, 3.05, a + 0.020, a + 0.024, _aine("matkustamo", Color(0.60, 0.50, 0.34), 0.0, 0.08, 0.35))
	for x: float in [-0.17, 0.17]:
		_ltk(u, x - 0.09, x + 0.09, 1.95, 2.42, a + 0.024, a + 0.0255, _aine("penkit", Color(0.13, 0.18, 0.30), 0.0, 0.8, 0.10))
	_ltk(u, 0.31, 0.335, 1.95, 2.35, a + 0.020, a + 0.045, alu, 0.006)
	# Pääty: kulkuovi, käsijarrun pyörä ja vaahtosammutin.
	_ltk(u, -1.5, 1.5, LATTIA, 3.42, b, b + 0.04, beige)
	_ltk(u, -0.38, 0.38, LATTIA, 3.22, b - 0.014, b, vaalea)
	_ltk(u, -0.12, 0.12, 2.25, 3.0, b - 0.018, b - 0.014, _aine("yolasi", Color(0.05, 0.07, 0.08), 0.2, 0.08))
	_ltk(u, 0.29, 0.32, 1.98, 2.24, b - 0.045, b - 0.014, alu, 0.006)
	var jarru := Vector3(-s * 0.80, 2.10, oz + d * (b - 0.07))
	var keha := []
	for k in 20:
		keha.append(jarru + Vector3(cos(TAU * k / 20.0), sin(TAU * k / 20.0), 0) * 0.17)
	u.putki(keha, 0.013, alu, 6, 1, true)
	for k in 3:
		u.tanko(jarru, jarru + Vector3(cos(TAU * k / 3.0 + 0.5), sin(TAU * k / 3.0 + 0.5), 0) * 0.165, 0.010, alu, -1.0, 6)
	u.tanko(jarru, jarru + Vector3(0, 0, d * 0.07), 0.025, alu, -1.0, 10)
	var sam := Vector3(-s * 1.28, 1.62, oz + d * (b - 0.085))
	u.sorvi(sam, Vector3.UP, [Vector2(0, 0), Vector2(0.06, 0.0), Vector2(0.068, 0.02), Vector2(0.068, 0.36), Vector2(0.05, 0.41), Vector2(0.022, 0.43), Vector2(0.022, 0.48), Vector2(0, 0.48)],
		_aine("sammutin", Color(0.60, 0.04, 0.03), 0.0, 0.3, 0.05), 16)
	u.putki([sam + Vector3(0, 0.46, 0), sam + Vector3(0.07, 0.46, 0), sam + Vector3(0.085, 0.34, 0), sam + Vector3(0.08, 0.16, 0)], 0.009, _musta(), 6)


# --- Paikat vaunun kehyksessä ------------------------------------------------------------------------------------------

## Maan (laiturin) kohta oven edessä: x = etäisyys raiteen keskeltä.
func edessa(x: float, y: float, sivuun := 0.0) -> Vector3:
	return Vector3(s * x, y, oz + d * sivuun)


## Tartuntakaide aukon toisella puolella kuin saranat (ovi on kaiteen edessä saranapuolella).
func kaide(y: float) -> Vector3:
	return Vector3(s * 1.61, y, oz + d * 0.50)
