extends Node3D
## Sidottava perho: koukku, pohjalanka, pyrstö, sulka ja sen kierrokset, päätysolmu ja lakka. Peli (perhonsidonta_game.gd) kasvattaa
## perhoa vaihe vaiheelta, ja valmis() tekee sidotun perhon tiedoista (rannan heittopeli, perhorasia).
## Koukun kehys: origo varren takapäässä mutkan alussa, +X silmään, +Y ylös, kita alaspäin; varren keskilinja y = 0.
## Mitat ovat n. 1,8-kertaiset oikeaan koukkuun, jotta kuidut ja lankakierrokset erottuvat. Kuidut ovat MultiMesh-kartioita
## (shaders/perho_kuitu.gdshader), joten kierto etenee vain näkyvää määrää kasvattamalla.
## Esikuvat: kuivaperho (kukon niskasulka kauluksena, sulkakuidut pyrstönä), riikinkukon kehrästä kierretty nymfi ja musta
## marabouperho, jossa on hopealanka rungon ympärillä.

const Kivi := preload("res://scripts/kiuaskivi.gd")
const Keikka := preload("res://scripts/keikkakamat.gd")
const Lukko := preload("res://scripts/lukko.gd")

## len = varsi, kita = varren ja kärjen väli, r = langan säde, silma = silmärenkaan säde, alas = silmän taivutus (rad)
const KOUKUT := {
	"kuiva": {"len": 0.0175, "kita": 0.0085, "r": 0.00042, "silma": 0.00125, "alas": 0.5},
	"nymfi": {"len": 0.0225, "kita": 0.0112, "r": 0.00058, "silma": 0.0015, "alas": 0.45},
	"streameri": {"len": 0.036, "kita": 0.0135, "r": 0.00068, "silma": 0.0017, "alas": 0.0},
}
const LANGAT := {"musta": Color(0.045, 0.043, 0.05), "oliivi": Color(0.33, 0.35, 0.12), "punainen": Color(0.62, 0.05, 0.05)}
const LANKA_R := 0.00023
const SIVUT := 14  # lankakierroksen osia

## Sulka sidotaan silmän taakse ja kierretään taaksepäin; lanka odottaa takana ja kulkee lopuksi sulan läpi eteen (kuten marabouperhossa,
## jossa hopealanka lukitsee sulan): silloin riippuva lanka ei ole kiertävän käden tiellä.
## Sulka: sidontakohta (osuus varresta), kierron alku ja loppu, kierroksia, kuituja kierroksella, kuidun pituus (m) ja säde (mm).
const SULAT := {
	"kuiva": {"sido": 0.79, "alku": 0.79, "loppu": 0.61, "kierrokset": 5, "tiheys": 34, "pituus": 0.0125, "paksu": 0.13,
		"tyvi": Color(0.3, 0.29, 0.28), "karki": Color(0.66, 0.64, 0.6), "raidat": 0.75, "sulan_pituus": 0.056},
	"nymfi": {"sido": 0.85, "alku": 0.85, "loppu": 0.08, "kierrokset": 8, "tiheys": 125, "pituus": 0.0031, "paksu": 0.15, "osia": 3,
		"tyvi": Color(0.035, 0.06, 0.03), "karki": Color(0.07, 0.24, 0.11), "hohto": Color(0.0, 0.3, 0.15), "hohto2": Color(0.45, 0.25, 0.03), "sulan_pituus": 0.060},
	"streameri": {"sido": 0.88, "alku": 0.87, "loppu": 0.10, "kierrokset": 6, "tiheys": 30, "pituus": 0.023, "paksu": 0.12,
		"tyvi": Color(0.012, 0.012, 0.016), "karki": Color(0.05, 0.05, 0.065), "hohto": Color(0.02, 0.022, 0.035), "hohto2": Color(0.05, 0.06, 0.1), "heilunta": 0.05, "sulan_pituus": 0.062},
}

var koukku := "kuiva"
var lanka := "musta"
var sulka := "kuiva"
var k: Dictionary  # KOUKUT[koukku]
var s: Dictionary  # SULAT[sulka]
var kierrokset: Array = []  # [x0, x1, säde, löysyys 0..1]
var karkea := false  # rasian perhot kaukaa: vähemmän kuituja ja kulmia
var sidottu := -1.0  # sulan tyven paikka varressa (m), -1 = ei vielä

var _lanka_mi: MeshInstance3D
var _paa_mi: MeshInstance3D
var _pyrsto: MultiMeshInstance3D
var _kaulus: MultiMeshInstance3D
var _runko: MeshInstance3D
var _hopea: MeshInstance3D
var _lakka: MeshInstance3D
var _eteen: Array = []  # pyrstöstä sidontakohtaan palaavat kierrokset, jotka eivät ole vielä varressa

static var _varasto := {}


func alusta(koukku_: String, lanka_: String, sulka_: String) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	koukku = koukku_
	lanka = lanka_
	sulka = sulka_
	k = KOUKUT[koukku]
	s = SULAT[sulka]
	kierrokset = []
	sidottu = -1.0
	_eteen_n = 0
	var m := MeshInstance3D.new()
	m.mesh = koukkuverkko(koukku)
	m.material_override = Keikka.aine(Color(0.2, 0.135, 0.075), 0.26, 0.9)
	add_child(m)
	_lanka_mi = _verkko(lanka_aine(lanka))
	_paa_mi = _verkko(lanka_aine(lanka))
	_runko = null
	_hopea = null
	_lakka = null
	_pyrsto = null
	_kaulus = null
	_eteen = []
	if karkea:
		m.mesh = koukkuverkko(koukku, true)


func _verkko(a: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = ArrayMesh.new()
	m.material_override = a
	add_child(m)
	return m


static func lanka_aine(l: String) -> StandardMaterial3D:
	return Keikka.aine(LANGAT[l], 0.42)


# --- Koukku ---------------------------------------------------------------------------------------------------------------

## Mutkan (jigin) paikka, josta puristimen leuat pitävät: mutkan ala- ja takaosa.
static func pito(id: String) -> Vector3:
	var g: float = KOUKUT[id].kita / 2.0
	return Vector3(-g * 0.72, -g - g * 0.70, 0)


static func silma(id: String) -> Vector3:
	return Vector3(float(KOUKUT[id].len), 0, 0)


static func koukkuverkko(id: String, karkea_ := false) -> ArrayMesh:
	var avain := "koukku_" + id + ("_k" if karkea_ else "")
	var valmis_m: ArrayMesh = Lukko.hae(_varasto, avain)
	if valmis_m != null:
		return valmis_m
	var q: Dictionary = KOUKUT[id]
	var l: float = q.len
	var g: float = q.kita / 2.0
	var r: float = q.r
	var e: float = q.silma
	var pts := PackedVector3Array()
	var sa := PackedFloat32Array()
	# Silmä: rengas varren päässä, reikä pystysuuntaan (kuiva ja nymfi: silmä taivutettu alas).
	var d := Vector3(cos(q.alas), -sin(q.alas), 0)
	var c := Vector3(l, 0, 0) + d * e
	for i in 21:
		var a := PI + TAU * (20 - i) / 20.0
		pts.append(c + d * cos(a) * e + Vector3(0, 0, sin(a) * e))
		sa.append(r * 0.85)
	for i in 9:
		pts.append(Vector3(l * (1.0 - (i + 0.6) / 9.0), 0, 0))
		sa.append(r)
	for i in 15:  # mutka
		var a := PI / 2.0 + PI * i / 14.0
		pts.append(Vector3(cos(a) * g * 1.12, sin(a) * g - g, 0))
		sa.append(r * 1.06)
	var kar := Vector3(l * 0.30, -2.0 * g + g * 0.22, 0)
	var ala := Vector3(0, -2.0 * g, 0)
	for i in range(1, 9):
		var u := i / 8.0
		var p := ala.lerp(kar, u)
		p.y -= sin(u * PI) * g * 0.04
		pts.append(p)
		sa.append(lerpf(r, r * 0.06, smoothstep(0.55, 1.0, u)))
	var am := ArrayMesh.new()
	if karkea_:  # rasian perho: joka kolmas piste, neljä kulmaa, ei väkästä
		var pk := PackedVector3Array()
		var sk := PackedFloat32Array()
		for i in range(0, pts.size(), 3):
			pk.append(pts[i])
			sk.append(sa[i])
		pk.append(pts[-1])
		sk.append(sa[-1])
		_putki(am, pk, sk, 4)
		Lukko.aseta(_varasto, avain, am)
		return am
	_putki(am, pts, sa, 10)
	# Väkänen: litteä lastu kärjen takana, osoittaa mutkaan.
	var sunta := (kar - ala).normalized()
	var vp := ala.lerp(kar, 0.70) + Vector3(0, r * 0.6, 0)
	var vk := vp - sunta * r * 5.0 + Vector3(0, r * 3.4, 0)
	_putki(am, PackedVector3Array([vp + sunta * r * 1.5, vp, vk]), PackedFloat32Array([r * 0.5, r * 0.6, r * 0.05]), 6)
	Lukko.aseta(_varasto, avain, am)
	return am


## Putki pisteiden läpi, jokaisella pisteellä oma säde.
static func _putki(am: ArrayMesh, pts: PackedVector3Array, sateet: PackedFloat32Array, sivut: int) -> void:
	var n := pts.size()
	if n < 2:
		return
	var v := PackedVector3Array()
	var no := PackedVector3Array()
	var ix := PackedInt32Array()
	v.resize(n * sivut)
	no.resize(n * sivut)
	var sivu := Vector3.ZERO
	for i in n:
		var t := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		if sivu == Vector3.ZERO:
			sivu = t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT).normalized()
		sivu = (sivu - t * sivu.dot(t)).normalized()
		var yla := sivu.cross(t)
		for j in sivut:
			var a := TAU * j / sivut
			var d := sivu * cos(a) + yla * sin(a)
			v[i * sivut + j] = pts[i] + d * sateet[i]
			no[i * sivut + j] = d
	for i in n - 1:
		for j in sivut:
			var a := i * sivut + j
			var b := i * sivut + (j + 1) % sivut
			ix.append_array([a, b, a + sivut, b, b + sivut, a + sivut])
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = v
	ar[Mesh.ARRAY_NORMAL] = no
	ar[Mesh.ARRAY_INDEX] = ix
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)


# --- Lanka ----------------------------------------------------------------------------------------------------------------

## Kohta langan kierroksella: th = 0 ylhäällä, kasvaa sitojasta poispäin (yli, taakse, alta ja takaisin).
static func kehalla(x: float, th: float, r: float) -> Vector3:
	return Vector3(x, cos(th) * r, -sin(th) * r)


## Varren säde kohdassa x langan kanssa: jokainen päälle kierretty kerros paksuntaa.
func sade(x: float) -> float:
	var n := 0
	for q: Array in kierrokset:
		if float(q[3]) < 0.5 and x >= minf(q[0], q[1]) - LANKA_R and x <= maxf(q[0], q[1]) + LANKA_R:
			n += 1
	return float(k.r) + mini(n, 3) * LANKA_R * 1.7


func lisaa_kierros(x0: float, x1: float, loysa := 0.0) -> void:
	kierrokset.append([x0, x1, sade((x0 + x1) / 2.0) + LANKA_R * 0.8, loysa])
	_paivita_lanka()


static func _kierrepisteet(q: Array, osuus := 1.0) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var lo: float = q[3]
	var n := maxi(int(SIVUT * osuus * (2.0 if lo > 0.0 else 1.0)), 1)
	for i in n + 1:
		var th := TAU * osuus * i / n
		# Löysä kierros: lenkki roikkuu varren alla ja kulkee vinosti.
		var r := float(q[2]) + lo * 0.0021 * pow(sin(th / 2.0), 2.0)
		var x := lerpf(q[0], q[1], th / TAU) + lo * 0.0011 * sin(th * 1.5 + float(q[0]) * 900.0)
		pts.append(kehalla(x, th, r))
	return pts


func _paivita_lanka() -> void:
	var pts := PackedVector3Array()
	if karkea:
		if not kierrokset.is_empty():
			_lanka_mi.mesh.clear_surfaces()
			_putki(_lanka_mi.mesh, PackedVector3Array([Vector3(float(k.len) * 0.05, 0, 0), Vector3(float(k.len) * 0.88, 0, 0)]), PackedFloat32Array([float(k.r) * 1.9, float(k.r) * 1.9]), 5)
		return
	for q: Array in kierrokset:
		pts.append_array(_kierrepisteet(q))
	_lankaverkko(_lanka_mi.mesh, pts)


static func _lankaverkko(am: ArrayMesh, pts: PackedVector3Array, r := LANKA_R) -> void:
	am.clear_surfaces()
	var sa := PackedFloat32Array()
	sa.resize(pts.size())
	sa.fill(r)
	_putki(am, pts, sa, 5)


# --- Kuidut ---------------------------------------------------------------------------------------------------------------

static func kuituverkko(osia := 6) -> ArrayMesh:
	var avain := "kuitu%d" % osia
	var am: ArrayMesh = Lukko.hae(_varasto, avain)
	if am == null:
		am = ArrayMesh.new()
		var pts := PackedVector3Array()
		var sa := PackedFloat32Array()
		for i in osia + 1:
			var u := float(i) / osia
			pts.append(Vector3(0, u, 0))
			sa.append(1.0 - 0.85 * u * u)
		_putki(am, pts, sa, 3)
		Lukko.aseta(_varasto, avain, am)
	return am


static func kuituaine(id: String) -> ShaderMaterial:
	var m: ShaderMaterial = Lukko.hae(_varasto, "aine_" + id)
	if m == null:
		var q: Dictionary = SULAT[id]
		m = ShaderMaterial.new()
		m.shader = preload("res://shaders/perho_kuitu.gdshader")
		for n: String in ["tyvi", "karki", "hohto", "hohto2", "raidat", "heilunta"]:
			if q.has(n):
				m.set_shader_parameter(n, q[n])
		Lukko.aseta(_varasto, "aine_" + id, m)
	return m


## Kuitukimppu: jokainen kuitu [tyvi, suunta, taivutuksen suunta, pituus (m), säde (mm), taivutus].
static func kimppu(kuidut: Array, aine: Material, siemen := 3, osia := 6) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = kuituverkko(osia)
	mm.instance_count = kuidut.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var raja := AABB()
	for i in kuidut.size():
		var q: Array = kuidut[i]
		var y: Vector3 = (q[1] as Vector3).normalized()
		var z: Vector3 = q[2]
		z = z - y * z.dot(y)
		z = z.normalized() if z.length() > 0.001 else y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized()
		mm.set_instance_transform(i, Transform3D(Basis(y.cross(z), y, z), q[0]))
		mm.set_instance_custom_data(i, Color(float(q[3]) * 10.0, q[4], q[5], rng.randf()))
		raja = AABB(q[0], Vector3.ZERO) if i == 0 else raja.expand(q[0])
		raja = raja.expand((q[0] as Vector3) + y * float(q[3]) * 1.2 + z * float(q[3]) * float(q[5]))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = aine
	mi.custom_aabb = raja.grow(0.004)
	return mi


# --- Pyrstö, sulka ja runko ----------------------------------------------------------------------------------------------

## Pyrstö varren takapäähän (kuiva: jäykkiä kukon kuituja, nymfi: viisi rihmaa, streameri: pitkä marabou).
## heti = false: pelkkä pyrstö; peli sitoo sen (pyrsto_kiinni) ja kuljettaa langan sidontakohtaan (eteen).
func pyrsto(heti := true) -> void:
	if _pyrsto != null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var l: Array = []
	var p := Vector3(float(k.len) * 0.08, float(k.r) + LANKA_R, 0)
	match sulka:
		"kuiva":
			for i in 14:
				var a := rng.randf_range(-0.16, 0.16)
				l.append([p + Vector3(0, 0, rng.randf_range(-1, 1) * 0.0003), Vector3(-1, 0.12 + rng.randf_range(-0.05, 0.07), a), Vector3(0, 1, 0), 0.0145 * rng.randf_range(0.88, 1.05), 0.13, 0.03])
		"nymfi":
			for i in 5:
				l.append([p + Vector3(0, 0, (i - 2) * 0.00025), Vector3(-1, 0.1 + 0.03 * absf(i - 2.0), (i - 2) * 0.17), Vector3(0, 1, 0), 0.0095 * (1.0 - 0.05 * absf(i - 2.0)), 0.2, 0.08])
		_:
			for i in 90:
				var a := rng.randf_range(-0.2, 0.2)
				var lev := rng.randf_range(-0.16, 0.2)
				l.append([p + Vector3(rng.randf_range(0, 0.002), rng.randf_range(-0.2, 0.5) * 0.001, rng.randf_range(-1, 1) * 0.0006), Vector3(-1, 0.1 + lev, a),
					Vector3(0, -1, rng.randf_range(-1, 1)), 0.036 * rng.randf_range(0.6, 1.0), 0.13, rng.randf_range(-0.1, 0.25)])
	if karkea and l.size() > 20:
		l = l.slice(0, 30)
	_pyrsto = kimppu(l, kuituaine(sulka), 5, 2 if karkea else 6)
	add_child(_pyrsto)
	if heti:
		pyrsto_kiinni()
		eteen(1.0)


## Kolme kierrosta pyrstön tyven päälle.
func pyrsto_kiinni() -> void:
	var p := Vector3(float(k.len) * 0.08, 0, 0)
	for i in 3:
		kierrokset.append([p.x + 0.0002 * i, p.x + 0.0002 * (i + 1), float(k.r) + LANKA_R * 3.0, 0.0])
	# Lanka takaisin eteen pohjakierrosten väleihin: kuivaperhossa tämä on näkyvä runko.
	var kohti := float(k.len) * float(s.sido)
	var m := int((kohti - p.x) / (LANKA_R * 2.6))
	_eteen = []
	for i in m:
		_eteen.append([lerpf(p.x, kohti, float(i) / m), lerpf(p.x, kohti, float(i + 1) / m), float(k.r) + LANKA_R * 1.9, 0.0])
	_paivita_lanka()


var _eteen_n := 0


## Lanka kulkee pyrstöstä sidontakohtaan: osuus u 0..1.
func eteen(u: float) -> void:
	var n := int(round(u * _eteen.size()))
	while _eteen_n < n:
		kierrokset.append(_eteen[_eteen_n])
		_eteen_n += 1
	_paivita_lanka()


## Sulan tyvi sidotaan kohtaan x (m). Kierrokset tulevat tästä alkaen.
func sido(x: float) -> void:
	sidottu = x
	for i in 4:
		kierrokset.append([x + 0.0003 * (i % 2), x + 0.0003 * ((i + 1) % 2), float(k.r) + LANKA_R * (3.0 + i * 0.4), 0.0])
	_paivita_lanka()


static func sidontakohta(koukku_: String, sulka_: String) -> float:
	return float(KOUKUT[koukku_].len) * float(SULAT[sulka_].sido)


## Kierretyn sulan paikka varressa osuudella u 0..1 (m).
func kiertokohta(u: float) -> float:
	var l: float = k.len
	var siirto := sidottu - l * float(s.sido) if sidottu >= 0.0 else 0.0
	return clampf(lerpf(float(s.alku), float(s.loppu), u) * l + siirto * (1.0 - u * 0.5), 0.0, l * 0.93)


## Rungon säde kohdassa v 0..1 (nymfi on pullea etuosastaan, muut ohuita).
func _rungon_sade(v: float) -> float:
	match sulka:
		"nymfi":
			return float(k.r) + 0.0005 + 0.0010 * sin(PI * clampf(v * 0.8 + 0.18, 0.0, 1.0))
		"streameri":
			return float(k.r) + 0.0007 + 0.0003 * sin(PI * v)
	return float(k.r) + 0.0006


## Kaikki kierretyn sulan kuidut kiertojärjestyksessä. tila: "ok", "loysa" (kuidut harottavat) tai "rikki" (katkenneita).
func kaulus(tila := "ok") -> void:
	var u := _kaulus.multimesh.visible_instance_count if _kaulus != null else 0
	if _kaulus != null:
		_kaulus.queue_free()
		remove_child(_kaulus)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var l: Array = []
	var n := int(s.kierrokset) * int(s.tiheys)
	if karkea:
		n = mini(n, 90)
	var harr := {"ok": 0.09, "loysa": 0.5, "rikki": 0.16}[tila] as float
	for i in n:
		var v := float(i) / n
		var th := v * int(s.kierrokset) * TAU + rng.randf_range(-0.05, 0.05)
		var x := kiertokohta(v) + rng.randf_range(-1, 1) * (0.0002 if sulka == "kuiva" else 0.0011)
		var ulos := kehalla(0.0, th, 1.0)
		var p := kehalla(x, th, _rungon_sade(v) * 0.75)
		var pit: float = float(s.pituus) * rng.randf_range(0.86, 1.06)
		var taa := 0.0
		var taiv := 0.0
		match sulka:
			"kuiva":
				taa = rng.randf_range(-0.1, 0.1) + 0.08 * sin(i * 2.4)  # joka toinen eteen ja taakse: täysi kaulus
				taiv = 0.06
			"nymfi":
				taa = 0.5 + rng.randf_range(-0.35, 0.35)
				taiv = 0.2
				pit *= 0.8 + 0.5 * sin(PI * clampf(v * 0.8 + 0.18, 0.0, 1.0))
			_:
				taa = 1.5 + rng.randf_range(-0.4, 0.5)  # marabou myötäilee vartta taakse
				taiv = 0.25
				pit *= rng.randf_range(0.7, 1.1)
		var suunta := (ulos - Vector3(1, 0, 0) * taa + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * harr).normalized()
		if tila == "rikki" and rng.randf() < 0.55:
			pit *= rng.randf_range(0.12, 0.35)
		if sulka == "streameri":  # lyhyttä nukkaa rungon päälle
			for j in 0 if karkea else 3:
				var a := rng.randf() * TAU
				l.append([kehalla(kiertokohta(v) + rng.randf_range(-1, 1) * 0.001, a, _rungon_sade(v) * 0.8), kehalla(-0.5, a, 1.0), Vector3(-1, 0, 0), 0.0024 * rng.randf_range(0.7, 1.2), 0.12, 0.3])
		l.append([p, suunta, Vector3(-1, 0, 0), pit, float(s.paksu) * (1.7 if karkea else 1.0), taiv + (rng.randf_range(-0.4, 0.4) if tila == "loysa" else 0.0)])
	_kaulus = kimppu(l, kuituaine(sulka), 9, 2 if karkea else int(s.get("osia", 6)))
	_kaulus.multimesh.visible_instance_count = u
	add_child(_kaulus)


## Kierto etenee: osuus u 0..1 kierroksista varressa.
func kierra(u: float) -> void:
	if _kaulus == null:
		kaulus()
	var n := _kaulus.multimesh.instance_count
	_kaulus.multimesh.visible_instance_count = clampi(int(u * n), 0, n)
	_rungonkasvu(u)


## Streamerin hopealanka kierretään sulan läpi takaa eteen: u 0..1.
func hopea(u: float) -> void:
	if sulka != "streameri" or karkea:
		return
	if _hopea == null:
		_hopea = _verkko(Keikka.aine(Color(0.86, 0.87, 0.9), 0.18, 1.0))
	var h := PackedVector3Array()
	for i in int(66 * u) + 1:
		var v := 1.0 - i / 66.0
		h.append(kehalla(kiertokohta(v), i / 66.0 * 6.0 * TAU + 2.0, _rungon_sade(v) + 0.0001))
	_lankaverkko(_hopea.mesh, h, 0.00032)


## Runko kierretyn sulan alla (ruoti ja kehrä paksuntavat vartta).
func _rungonkasvu(u: float) -> void:
	if _runko == null:
		var vari: Color = {"kuiva": Color(0.36, 0.33, 0.3), "nymfi": Color(0.05, 0.09, 0.05), "streameri": Color(0.015, 0.015, 0.02)}[sulka]
		_runko = _verkko(_himmea(vari))
	var am: ArrayMesh = _runko.mesh
	am.clear_surfaces()
	if u <= 0.02:
		return
	var pts := PackedVector3Array()
	var sa := PackedFloat32Array()
	for i in 15:
		var v := u * i / 14.0
		pts.append(Vector3(kiertokohta(v), 0, 0))
		sa.append(_rungon_sade(v) * (0.4 if i == 0 or i == 14 else 1.0))
	_putki(am, pts, sa, 5 if karkea else 10)


# --- Pää ja lakka --------------------------------------------------------------------------------------------------------

const PAAKIERROKSIA := 13
const PAAN_PITUUS := 0.0030


## Pään muoto: w = 0 sulan puolella, 1 silmän puolella; kartio, joka kapenee silmään.
func _paan_sade(w: float) -> float:
	return float(k.r) + 0.0011 * sqrt(clampf(1.0 - w * 0.92, 0.0, 1.0)) * clampf(w * 5.0 + 0.45, 0.0, 1.0)


## Himmeä pinta ilman taivaan kiiltoa (musta runko näyttäisi muuten muovilta).
static func _himmea(c: Color) -> StandardMaterial3D:
	var avain := "himmea_" + c.to_html()
	var m: StandardMaterial3D = Lukko.hae(_varasto, avain)
	if m == null:
		m = StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 1.0
		m.metallic_specular = 0.12
		Lukko.aseta(_varasto, avain, m)
	return m


## Pään paikka varressa (m): silmän ja sulan väli.
func paan_kohta() -> float:
	return float(k.len) - PAAN_PITUUS * 0.62


## Lankakeko silmän taakse: u 0..1.
func paa(u: float) -> void:
	# Puolet kierroksista täyttää ytimen (ei näy päällimmäisten alta), loput kulkevat tiiviisti silmästä sulkaan.
	var am: ArrayMesh = _paa_mi.mesh
	am.clear_surfaces()
	if u <= 0.0:
		return
	var x0 := paan_kohta() - PAAN_PITUUS / 2.0
	var ydin := PackedVector3Array()
	var ys := PackedFloat32Array()
	var paksuus := clampf(u * 1.6, 0.0, 1.0)
	for i in 13:
		var w := i / 12.0
		ydin.append(Vector3(x0 + w * PAAN_PITUUS, 0, 0))
		ys.append(maxf(float(k.r), lerpf(float(k.r), _paan_sade(w) - LANKA_R * 0.4, paksuus)))
	_putki(am, ydin, ys, 5 if karkea else 14)
	if karkea:
		return
	var pts := PackedVector3Array()
	var kr := PAAN_PITUUS / (LANKA_R * 1.9)
	var n := int(kr * SIVUT * u)
	for i in n + 1:
		var w := 1.0 - float(i) / (kr * SIVUT)
		pts.append(kehalla(x0 + w * PAAN_PITUUS, TAU * i / SIVUT, lerpf(float(k.r) + LANKA_R, _paan_sade(w), paksuus)))
	if pts.size() > 2:
		var sa := PackedFloat32Array()
		sa.resize(pts.size())
		sa.fill(LANKA_R)
		_putki(am, pts, sa, 5)


## Lakkatippa: kohta "paa", "silma" (tukkii silmän) tai "sulka" (liimaa kuidut); u 0..1 leviää.
func lakkaa(kohta: String, u: float) -> void:
	if _lakka == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color((LANGAT[lanka] as Color).lerp(Color(1.0, 0.85, 0.6), 0.25), 0.16)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.04
		m.metallic_specular = 0.9
		m.clearcoat_enabled = true
		m.clearcoat = 1.0
		m.clearcoat_roughness = 0.03
		_lakka = MeshInstance3D.new()
		var p := SphereMesh.new()
		p.radius = 1.0
		p.height = 2.0
		p.radial_segments = 24
		p.rings = 12
		_lakka.mesh = p
		_lakka.material_override = m
		add_child(_lakka)
	var e: float = k.silma
	match kohta:
		"paa":
			_lakka.position = Vector3(paan_kohta(), 0, 0)
			_lakka.scale = Vector3(PAAN_PITUUS * 0.62, float(k.r) + 0.00135, float(k.r) + 0.00135) * lerpf(0.5, 1.0, u)
		"silma":
			_lakka.position = Vector3(float(k.len) + e, -sin(float(k.alas)) * e, 0)
			_lakka.scale = Vector3(e * 1.15, e * 0.75, e * 1.15) * lerpf(0.5, 1.0, u)
		_:
			_lakka.position = Vector3(float(k.len) * 0.8, 0.0004, 0)
			_lakka.scale = Vector3(0.0032, 0.0036, 0.0036) * lerpf(0.5, 1.0, u)


# --- Valmis perho -------------------------------------------------------------------------------------------------------

## Valmis perho tiedoista {"type", "hook", "thread"} ja virheistä {"loysat", "siirto" (m), "kierto": ok/loysa/rikki, "lakka"}.
static func valmis(fly: Dictionary, karkea_ := false) -> Node3D:
	var p: Node3D = (load("res://scripts/perho_malli.gd") as GDScript).new()
	var tyyppi := str(fly.get("type", "kuiva"))
	p.karkea = karkea_
	p.alusta(str(fly.get("hook", tyyppi)), str(fly.get("thread", "musta")), tyyppi)
	p.pohjalanka(int(fly.get("loysat", 0)))
	p.pyrsto()
	p.sido(p.sidontakohta(p.koukku, tyyppi) + float(fly.get("siirto", 0.0)))
	p.kaulus(str(fly.get("kierto", "ok")))
	p.kierra(1.0)
	p.hopea(1.0)
	p.paa(1.0)
	if not karkea_:
		p.lakkaa(str(fly.get("lakka", "paa")), 1.0)
	return p


## Pohjalangan kierrosten rajat (m): silmän takaa mutkaan. n = kierroksia.
func pohjan_kohta(i: int, n: int) -> float:
	return float(k.len) * lerpf(0.9, 0.05, float(i) / n)


func pohjalanka(loysat := 0, n := 15) -> void:
	for i in n:
		kierrokset.append([pohjan_kohta(i, n), pohjan_kohta(i + 1, n), float(k.r) + LANKA_R * 0.8, 1.0 if i % 3 == 1 and i / 3 < loysat else 0.0])
	_paivita_lanka()


# --- Irtosulka ------------------------------------------------------------------------------------------------------------

## Irtonainen sulka: origo tyvessä, +X kärkeen päin (ruoti), sulan tasona XY. pit = pituus (m), oletus sulan oma. Metat "pituus",
## "ruodit" [[pisteet, säteet, MeshInstance3D], ...], "kuidut" (kimppu kärjestä tyveen) ja "osuudet" (kuitujen paikat ruodossa).
static func irtosulka(id: String, pit := 0.0) -> Node3D:
	var q: Dictionary = SULAT[id]
	var l: float = q.sulan_pituus if pit <= 0.0 else pit
	var n := Node3D.new()
	n.set_meta("pituus", l)
	var pts := PackedVector3Array()
	var sa := PackedFloat32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 40
	var kuidut: Array = []
	var ruodit: Array = []
	if id == "nymfi":  # kolme riikinkukon kehrän säiettä vierekkäin, nukka joka puolella
		for j in 3:
			var rp := PackedVector3Array()
			var rs := PackedFloat32Array()
			for i in 13:
				var u := i / 12.0
				rp.append(Vector3(u * l * (1.0 - 0.06 * j), sin(u * 2.2 + j) * l * 0.03 * u, (j - 1) * 0.0016 * sin(u * PI)))
				rs.append(0.00016)
			var am := ArrayMesh.new()
			_putki(am, rp, rs, 5)
			var m := MeshInstance3D.new()
			m.mesh = am
			m.material_override = Keikka.aine(Color(0.24, 0.16, 0.07), 0.6)
			n.add_child(m)
			ruodit.append([rp, rs, m])
			for i in 130:
				var u := (i + 0.5) / 130.0 * 12.0
				var p: Vector3 = rp[int(u)].lerp(rp[mini(int(u) + 1, 12)], u - int(u))
				kuidut.append([p, Vector3(0.45, cos(i * 2.4), sin(i * 2.4)), Vector3(1, 0, 0), 0.0024 * rng.randf_range(0.8, 1.1), 0.15, 0.3])
	else:
		var mara := id == "streameri"
		for i in 13:
			var u := i / 12.0
			pts.append(Vector3(u * l, sin(u * 1.6) * l * 0.06, 0))
			sa.append(lerpf(0.0005, 0.00012, u))
		var am := ArrayMesh.new()
		_putki(am, pts, sa, 6)
		var m := MeshInstance3D.new()
		m.mesh = am
		m.material_override = Keikka.aine(Color(0.8, 0.77, 0.68) if not mara else Color(0.1, 0.095, 0.1), 0.5)
		n.add_child(m)
		ruodit.append([pts, sa, m])
		var nk := 66 if not mara else 75
		for i in nk:
			var u := lerpf(0.06, 0.99, float(i) / (nk - 1))
			var w := u * 12.0
			var p: Vector3 = pts[int(w)].lerp(pts[mini(int(w) + 1, 12)], w - int(w))
			var pk: float = (0.013 * sin(PI * clampf(0.2 + u * 0.72, 0.0, 1.0)) + 0.002) if not mara else (0.03 * sin(PI * clampf(0.25 + u * 0.6, 0.0, 1.0)))
			for sv: float in [-1.0, 1.0]:
				var kulma := lerpf(0.75, 1.5, u) if not mara else rng.randf_range(0.7, 1.7)
				kuidut.append([p, Vector3(kulma, sv, rng.randf_range(-0.12, 0.12) if not mara else rng.randf_range(-0.6, 0.6)), Vector3(1, 0, 0),
					pk * rng.randf_range(0.92, 1.05), 0.12, 0.12 if not mara else rng.randf_range(0.0, 0.5)])
	kuidut.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector3).x > (b[0] as Vector3).x)
	var ki := kimppu(kuidut, kuituaine(id), 13, {"kuiva": 3, "nymfi": 2, "streameri": 4}[id])
	n.add_child(ki)
	n.set_meta("ruodit", ruodit)
	n.set_meta("kuidut", ki)
	n.set_meta("osuudet", PackedFloat32Array(kuidut.map(func(q: Array) -> float: return (q[0] as Vector3).x / l)))
	return n


## Kierretty osa pois tyvestä: näkyviin jää osuudesta u0 kärkeen. Palauttaa jäljellä olevan sulan alkupisteen (sulan kehys).
static func sulan_alku(n: Node3D, u0: float) -> Vector3:
	var alku := Vector3.ZERO
	for q: Array in n.get_meta("ruodit"):
		var pts: PackedVector3Array = q[0]
		var sa: PackedFloat32Array = q[1]
		var w := clampf(u0, 0.0, 0.98) * (pts.size() - 1)
		var i0 := int(w)
		var v := PackedVector3Array([pts[i0].lerp(pts[i0 + 1], w - i0)])
		var s2 := PackedFloat32Array([sa[i0]])
		for i in range(i0 + 1, pts.size()):
			v.append(pts[i])
			s2.append(sa[i])
		var am: ArrayMesh = (q[2] as MeshInstance3D).mesh
		am.clear_surfaces()
		_putki(am, v, s2, 6)
		alku = v[0]
	var os: PackedFloat32Array = n.get_meta("osuudet")
	var lkm := 0
	while lkm < os.size() and os[lkm] >= u0:
		lkm += 1
	(n.get_meta("kuidut") as MultiMeshInstance3D).multimesh.visible_instance_count = lkm
	return alku
