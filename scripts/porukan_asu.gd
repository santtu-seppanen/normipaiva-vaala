extends RefCounted
## Laavun porukan vaatteet (look "porukka": "joni" | "esa"), docs/porukan-varusteet.md. Kutsuu Looks.make, kun hahmo on koottu.
##
## Joni on golfari: neuleliivi pikeen päällä, nahkavyö, satulakengät, hansikas vasemmassa kädessä, tweed-lätsä ja kynä korvan
## takana. Esa on erämies: aluspaita flanellin kauluksessa, leveä vyö ja puukko, käsin piirretty kartta rintataskussa ja
## kulunut huopahattu. Paidat, housut ja lapikkaat piirtävät perusvaate.gd ja varjostimet.
##
## Osat mitataan hahmon omista verkoista lepoasennossa (rungon verkon avaruus: +Y ylös, +Z eteen, hahmon vasen +X).
const Lakit := preload("res://scripts/lakit.gd")
const Looks := preload("res://scripts/looks.gd")
const Lukko := preload("res://scripts/lukko.gd")
const Muoto := preload("res://scripts/muoto.gd")
const PentinAsu := preload("res://scripts/pentin_asu.gd")
const KangasLepo := preload("res://scripts/kangas_lepo.gd")
const Varusteet := preload("res://scripts/porukan_varusteet.gd")

const VIHREA := Color(0.035, 0.115, 0.060)
const KERMA := Color(0.70, 0.64, 0.50)
const VIINI := Color(0.33, 0.035, 0.045)
const LIIVI_IRTI := 0.0045  # liivi paidan pinnasta

static var _cache := {}


static func pue(c: Node3D, look: Dictionary) -> void:
	if String(c.get("_mpfb_kind")) == "" or c.body_mi == null:
		return
	var paita: MeshInstance3D = c.get("_top_mi")
	var housut := _nakyva(c, "Pants_long")
	if String(look.porukka) == "joni":
		if paita != null:
			_liivi(c, paita, housut)
		_vyo(c, housut, look, Color(0.30, 0.13, 0.055), Color(0.72, 0.62, 0.42), Color(0.95, 0.76, 0.42), Vector2(0.0215, 0.0235))
		_satulakengat(c)
		_hansikas(c)
	else:
		if paita != null:
			_aluspaita(c, paita, look)
			_kartta(c, paita)
		_vyo(c, housut, look, Color(0.17, 0.078, 0.032), Color(0.45, 0.30, 0.15), Color(0.78, 0.56, 0.26), Vector2(0.0255, 0.0265))
		_puukko(c, housut)
	if look.get("hattu", true):
		lakki(c, look)


## Päähine päähän: Jonille lätsä ja kynä, Esalle erähattu. Erillään, jotta kohtaus voi jättää sen pois (look.hattu = false).
static func lakki(c: Node3D, look: Dictionary) -> void:
	if String(look.porukka) == "joni":
		Lakit.latsa(c)
		_kyna(c)
	else:
		Lakit.erahattu(c)


static func _nakyva(c: Node3D, loppu: String) -> MeshInstance3D:
	for n in (c.skeleton as Node).get_children():
		if n is MeshInstance3D and n.visible and String(n.name).ends_with(loppu):
			return n
	return null


static func _aine(laji: int, vari: Color, vari2: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/porukka_asu.gdshader")
	m.set_shader_parameter("laji", laji)
	m.set_shader_parameter("vari", vari)
	m.set_shader_parameter("vari2", vari2)
	return m


## Vaatteen verkko toisena kerroksena: sama verkko ja luusto, oma materiaali.
static func _kerros(c: Node3D, mi: MeshInstance3D, nimi: String, mat: Material) -> MeshInstance3D:
	var u := MeshInstance3D.new()
	u.name = nimi
	u.mesh = mi.mesh
	u.skin = mi.skin
	u.transform = mi.transform
	u.material_override = mat
	c.skeleton.add_child(u)
	u.skeleton = u.get_path_to(c.skeleton)
	return u


# --- Joni ---------------------------------------------------------------------------------------------------------------

static func _liivi(c: Node3D, paita: MeshInstance3D, housut: MeshInstance3D) -> void:
	var sm := paita.material_override as ShaderMaterial
	if sm == null:
		return
	var kaulam: Variant = sm.get_shader_parameter("kaulam")
	var ab := paita.mesh.get_aabb()
	var hem := ab.position.y + 0.004
	if housut != null:
		var siirto := paita.transform.affine_inverse() * housut.transform
		hem = (siirto * housut.mesh.get_aabb()).end.y - 0.004
	var tiedot := Vector3((kaulam as Vector4).x - 0.198 if kaulam != null else ab.end.y - 0.25, hem, 1.0)
	sm.set_shader_parameter("liivi", tiedot)
	sm.set_shader_parameter("kuosi2", VIHREA)
	var m: ShaderMaterial = sm.duplicate()
	m.set_shader_parameter("paita", 10)
	m.set_shader_parameter("color", VIHREA)
	m.set_shader_parameter("kuosi2", KERMA)
	m.set_shader_parameter("kuosi3", VIINI)
	m.set_shader_parameter("kuosi4", KERMA)
	m.set_shader_parameter("pt", Vector4.ZERO)
	m.set_shader_parameter("reuna_alas", 0.0)
	m.set_shader_parameter("kutistus", -LIIVI_IRTI)
	_kerros(c, paita, "Liivi", m)


static func _satulakengat(c: Node3D) -> void:
	var k: MeshInstance3D = c.shoe_mi
	if k == null or not String(k.name).ends_with("shoes01"):
		return
	var kartta: Variant = (k.material_override as StandardMaterial3D).albedo_texture if k.material_override is StandardMaterial3D else null
	load("res://scripts/asu.gd")._lepo_kopio(k, (c.body_mi as MeshInstance3D).transform.affine_inverse() * k.transform)
	var m := _aine(0, Color(0.68, 0.66, 0.59), Color(0.17, 0.075, 0.032))
	m.set_shader_parameter("kartta", kartta)
	k.material_override = m


## Hansikas: rungon verkon vasen käsi ranteesta sormenpäihin, 1,2 mm ihon päällä.
static func _hansikas(c: Node3D) -> void:
	var body: MeshInstance3D = c.body_mi
	var sk: Skeleton3D = c.skeleton
	var ranne := body.transform.affine_inverse() * sk.get_bone_global_rest(sk.find_bone("hand_l")).origin
	var avain := "hansikas/%s" % body.mesh.get_rid()
	if not Lukko.on(_cache, avain):
		var pinnat: Array = []
		for s in body.mesh.get_surface_count():  # kynnet ovat verkossa oma pintansa
			pinnat.append(body.mesh.surface_get_arrays(s))
		# Normaalit paikan mukaan: ihon kartan saumoissa samassa kohdassa on monta pistettä, ja hansikas aukeaisi niistä.
		var summa := {}
		for arr: Array in pinnat:
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			for i in v.size():
				if v[i].x > ranne.x - 0.05:
					var a := v[i].snapped(Vector3.ONE * 0.0001)
					summa[a] = (summa.get(a, Vector3.ZERO) as Vector3) + n[i]
		var ulos := ArrayMesh.new()
		for arr: Array in pinnat:
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var uudet := PackedInt32Array()
			for t in range(0, ix.size(), 3):
				if minf(v[ix[t]].x, minf(v[ix[t + 1]].x, v[ix[t + 2]].x)) > ranne.x - 0.020:
					uudet.append_array([ix[t], ix[t + 1], ix[t + 2]])
			if not uudet.is_empty():
				_ote(arr, uudet, func(i: int) -> Vector3:
					var no: Vector3 = (summa[v[i].snapped(Vector3.ONE * 0.0001)] as Vector3).normalized()
					return v[i] + no * (0.0017 + 0.0008 * smoothstep(0.01, -0.02, v[i].x - ranne.x)), ulos)
		Lukko.aseta(_cache, avain, ulos)
	var m := _aine(1, Color(0.66, 0.65, 0.60), VIHREA)
	m.set_shader_parameter("nivel", ranne)
	PentinAsu._liita(c, "Hansikas", Lukko.hae(_cache, avain)).material_override = m


## Verkon osa omaksi verkokseen: vain käytetyt pisteet, paikka kuvauksesta, CUSTOM0 = lepopaikka. Luut ja painot säilyvät.
static func _ote(arr: Array, ix: PackedInt32Array, paikka: Callable, kohde: ArrayMesh = null) -> ArrayMesh:
	var kartta := {}
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var b := PackedInt32Array()
	var w := PackedFloat32Array()
	var lepo := PackedFloat32Array()
	var idx := PackedInt32Array()
	var per: int = arr[Mesh.ARRAY_BONES].size() / arr[Mesh.ARRAY_VERTEX].size()
	for i in ix:
		if not kartta.has(i):
			kartta[i] = v.size()
			var p: Vector3 = paikka.call(i)
			v.append(p)
			n.append(arr[Mesh.ARRAY_NORMAL][i])
			uv.append(arr[Mesh.ARRAY_TEX_UV][i])
			for e in per:
				b.append(arr[Mesh.ARRAY_BONES][i * per + e])
				w.append(arr[Mesh.ARRAY_WEIGHTS][i * per + e])
			lepo.append_array([p.x, p.y, p.z, 0.0])
		idx.append(kartta[i])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_BONES] = b
	a[Mesh.ARRAY_WEIGHTS] = w
	a[Mesh.ARRAY_CUSTOM0] = lepo
	a[Mesh.ARRAY_INDEX] = idx
	var out := kohde if kohde != null else ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		| (Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0))
	return out


## Golfkynä oikean korvan takana, kärki eteenpäin.
static func _kyna(c: Node3D) -> void:
	var k := Looks.skull_fit(c)
	var u := Muoto.new()
	var puu := Varusteet._aine(4, Color(0.70, 0.52, 0.32), Color(0.60, 0.42, 0.24), 0.8)
	var maali := Varusteet.kiilto(Color(0.05, 0.22, 0.11), 0.0, 0.35)
	u.sorvi(Vector3(0, 0, 0.048), Vector3(0, 0, -1), [Vector2(0.0, 0.0), Vector2(0.0034, 0.0004), Vector2(0.0036, 0.002), Vector2(0.0036, 0.078)], maali, 6, 20.0)
	u.sorvi(Vector3(0, 0, -0.030), Vector3(0, 0, -1), [Vector2(0.0036, 0.0), Vector2(0.0012, 0.0115)], puu, 6, 20.0)
	u.sorvi(Vector3(0, 0, -0.0415), Vector3(0, 0, -1), [Vector2(0.0012, 0.0), Vector2(0.0002, 0.0035)], Varusteet.kiilto(Color(0.06, 0.06, 0.07), 0.2, 0.4), 6, 20.0)
	var mi := MeshInstance3D.new()
	mi.name = "Kyna"
	mi.mesh = u.verkko()
	c.attach("Head", mi, (k.center as Vector3) + Vector3(float(k.r.x) + 0.0060, -0.016, 0.004))
	mi.basis = mi.basis * Basis.from_euler(Vector3(deg_to_rad(-9.0), deg_to_rad(8.0), 0.0))


# --- Esa ----------------------------------------------------------------------------------------------------------------

## Harmaa aluspaita näkyy flanellin avonaisessa kauluksessa: rungon pinta kaulan juuresta alas pyöreällä resoripääntiellä.
static func _aluspaita(c: Node3D, paita: MeshInstance3D, _look: Dictionary) -> void:
	var body: MeshInstance3D = c.body_mi
	var sm := paita.material_override as ShaderMaterial
	var kaulam: Variant = sm.get_shader_parameter("kaulam") if sm != null else null
	if kaulam == null:
		return
	var km: Vector4 = kaulam
	var avain := "aluspaita/%s" % body.mesh.get_rid()
	if not Lukko.on(_cache, avain):
		var arr := body.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var uudet := PackedInt32Array()
		for t in range(0, ix.size(), 3):
			var p := (v[ix[t]] + v[ix[t + 1]] + v[ix[t + 2]]) / 3.0
			if p.y > km.x - 0.17 and p.y < km.x + 0.05 and absf(p.x) < 0.085 and p.z > km.y - 0.02:
				uudet.append_array([ix[t], ix[t + 1], ix[t + 2]])
		var m0 := _ote(arr, uudet, func(i: int) -> Vector3: return v[i])
		var a := m0.surface_get_arrays(0)
		a[Mesh.ARRAY_CUSTOM0] = null
		KangasLepo.kanavat(a)
		var m1 := ArrayMesh.new()
		m1.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, KangasLepo.MUOTO
			| (Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if a[Mesh.ARRAY_BONES].size() == a[Mesh.ARRAY_VERTEX].size() * 8 else 0))
		Lukko.aseta(_cache, avain, m1)
	var m := ShaderMaterial.new()
	m.shader = sm.shader
	m.set_shader_parameter("color", Color(0.22, 0.22, 0.215))
	m.set_shader_parameter("rough", 0.95)
	m.set_shader_parameter("paita", 1)
	m.set_shader_parameter("pmitat", sm.get_shader_parameter("pmitat"))
	m.set_shader_parameter("etu_z", sm.get_shader_parameter("etu_z"))
	m.set_shader_parameter("kaulam", km)
	m.set_shader_parameter("pt", Vector4(0.012, 0.006, 2.0, 0.0))
	m.set_shader_parameter("kutistus", -0.0016)
	sm.set_shader_parameter("avaus", Vector2(km.x - 0.112, 0.36))  # kaarrokkeen V jatkuu paidan etureunaan
	PentinAsu._liita(c, "Aluspaita", Lukko.hae(_cache, avain)).material_override = m


## Taiteltu ruutupaperikartta vasemmassa rintataskussa. Tasku on auki (mpfb_cloth tasku_auki): läppä on kääntynyt ylös kartan taakse,
## ja lehdet nousevat taskun suusta. Suun alapuolella ne ovat kankaan takana, yläpuolella ne myötäilevät rintaa ja saavat sen luupainot.
static func _kartta(c: Node3D, paita: MeshInstance3D) -> void:
	var sm := paita.material_override as ShaderMaterial
	var pm: Variant = sm.get_shader_parameter("pmitat") if sm != null else null
	if pm == null:
		return
	sm.set_shader_parameter("tasku_auki", 1.0)
	var avain := "kartta/%s/%s" % [c.get("_mpfb_kind"), paita.mesh.get_meta("fit_id", paita.mesh.get_rid())]
	if not Lukko.on(_cache, avain):
		var suu := (pm as Vector4).y - 0.118 + 0.0600  # taskun suu (varjostimen mitat)
		var tm := paita.mesh.generate_triangle_mesh()
		var lahde := PentinAsu.Lahde.new(paita, c.body_mi)
		lahde.rajaa(AABB(Vector3(0.03, suu - 0.05, -0.1), Vector3(0.14, 0.14, 0.5)))
		var k := PentinAsu.Verkko.new()
		var lev := 6
		var rivit := [-0.012, 0.0, 0.0025, 0.012, 0.024, 0.036, 1.0]
		for kerros in 3:  # neljäksi taiteltu: takimmainen lehti ylimpänä
			var alku := k.v.size()
			for r: float in rivit:
				for i in lev + 1:
					var x := lerpf(-0.026, 0.027 - 0.0015 * kerros, float(i) / lev)
					var h := minf(r, 0.050 - 0.0035 * kerros + x * 0.16)  # yläreuna vinossa: kartta on työnnetty taskuun vähän kenoon
					var q := Vector3(0.097 + x - 0.16 * h, suu + h, 0.6)
					var pinta := -1.0  # ulommaisin osuma ympäriltä: säde voi osua kolmioiden saumaan ohi
					for e: Vector3 in [Vector3.ZERO, Vector3(0.003, 0.0011, 0), Vector3(-0.003, -0.0011, 0), Vector3(0.0009, 0.003, 0), Vector3(-0.0009, -0.003, 0)]:
						var o := tm.intersect_ray(q + e, Vector3(0, 0, -1))
						if not o.is_empty():
							pinta = maxf(pinta, (o.position as Vector3).z)
					q.z = pinta + lerpf(-0.0050, 0.0012, smoothstep(-0.004, 0.0015, h)) + 0.0050 * smoothstep(0.0, 0.05, h) - 0.0008 * kerros
					q.z += 0.0011 * sin(x * 120.0 + kerros) * smoothstep(0.0, 0.04, h)
					k.piste(q, lahde.paino(q, 5), 0.0, Vector2(x + 0.03, h + 0.016), kerros)
			for j in rivit.size() - 1:
				for i in lev:
					var a := alku + j * (lev + 1) + i
					k.nelio(a, a + 1, a + lev + 2, a + lev + 1)
		var m := ArrayMesh.new()
		var paperi: ShaderMaterial = Varusteet._aine(9, Color(0.60, 0.57, 0.47), Color.WHITE, 0.9)
		k.lisaa(m, paperi)
		Lukko.aseta(_cache, avain, m)
	PentinAsu._liita(c, "Kartta", Lukko.hae(_cache, avain))


## Puukko tuppineen vyössä oikealla lantiolla hieman takana. Tuppi riippuu lenkistään (puukko_nivel.gd): istuessa se kääntyy taakse.
static func _puukko(c: Node3D, housut: MeshInstance3D) -> void:
	if housut == null:
		return
	var body: MeshInstance3D = c.body_mi
	var tm := housut.mesh.generate_triangle_mesh()
	var siirto := body.transform.affine_inverse() * housut.transform
	var yla := (siirto * housut.mesh.get_aabb()).end.y
	var suunta := Vector3(sin(deg_to_rad(-112.0)), 0, cos(deg_to_rad(-112.0)))
	var kes := Vector3(0, yla - PentinAsu.VYO_ALLA, 0.02)
	var ulkona := 0.0
	for dy: float in [0.0, -0.03, -0.06, -0.09, -0.12]:
		var o := tm.intersect_ray(siirto.affine_inverse() * (kes + Vector3(0, dy, 0) + suunta * 0.5), -suunta)
		if not o.is_empty():
			ulkona = maxf(ulkona, (siirto * (o.position as Vector3) - kes).dot(suunta))
	var nivel := Node3D.new()
	nivel.name = "PuukkoNivel"
	nivel.set_script(load("res://scripts/puukko_nivel.gd"))
	var p := Varusteet.puukko_tupessa()
	nivel.add_child(p)
	_kiinnita(c, "pelvis", nivel, Transform3D(Basis(Vector3.UP.cross(suunta), Vector3.UP, suunta), kes + suunta * (ulkona + 0.0165)))
	nivel.alusta(c)


## Solmu luuhun paikassa, joka on annettu rungon verkon lepoavaruudessa.
static func _kiinnita(c: Node3D, luu: String, n: Node3D, paikka: Transform3D) -> void:
	var sk: Skeleton3D = c.skeleton
	var ba := BoneAttachment3D.new()
	ba.bone_name = luu
	sk.add_child(ba)
	n.transform = sk.get_bone_global_rest(sk.find_bone(luu)).affine_inverse() * (c.body_mi as MeshInstance3D).transform * paikka
	ba.add_child(n)


# --- Yhteinen vyö ----------------------------------------------------------------------------------------------------------

## Nahkavyö lenkkeineen (pentin_asu.gd _vyo) ja neulasolki: kehys, neula, vyön pää ja nahkalenkki. koko = kehyksen puolimitat.
static func _vyo(c: Node3D, housut: MeshInstance3D, look: Dictionary, nahka: Color, tikki: Color, metalli: Color, koko: Vector2) -> void:
	if housut == null:
		return
	var body: MeshInstance3D = c.body_mi
	var avain := "vyo/%s/%s/%s" % [c.get("_mpfb_kind"), housut.mesh.get_meta("fit_id", housut.mesh.get_rid()), nahka.to_html()]
	if not Lukko.on(_cache, avain):
		var nm := _aine(2, nahka, tikki)
		nm.set_shader_parameter("vyo_lev", PentinAsu.VYO_LEV)
		var ks := PentinAsu.Verkko.new()
		var paa := PentinAsu.Verkko.new()
		var m := PentinAsu._vyo(PentinAsu.Lahde.new(housut, body), PentinAsu.Lahde.new(body, body), nm, look.get("pants", Color(0.3, 0.3, 0.3)),
			func(pinta: Callable, paino: Callable, _y0: float, paks: float) -> void: _neulasolki(ks, paa, pinta, paino, paks, koko))
		paa.lisaa(m, nm)
		ks.lisaa(m, Varusteet.kiilto(metalli, 0.95, 0.24))
		Lukko.aseta(_cache, avain, m)
	PentinAsu._liita(c, "PorukanVyo", Lukko.hae(_cache, avain))
	if housut.material_override is ShaderMaterial:  # varjostimen piirretty vyö pois
		(housut.material_override as ShaderMaterial).set_shader_parameter("vyo", Color(0, 0, 0, 0))


static func _neulasolki(ks: PentinAsu.Verkko, paa: PentinAsu.Verkko, pinta: Callable, paino: Callable, paks: float, koko: Vector2) -> void:
	const SADE := 0.165
	var kohta := func(q: Vector2, ulos: float) -> Vector3:  # q = (matka vyötä pitkin hahmon vasemmalle, korkeus)
		var h := clampf(q.y, -PentinAsu.VYO_LEV * 0.5, PentinAsu.VYO_LEV * 0.5)
		var p: Vector3 = pinta.call(q.x / SADE, h, ulos)
		return p + Vector3(0, q.y - h, 0)
	# Kehys: pyöristetty suorakaide, pyöreä lanka.
	var n := 40
	var pr := 0.0026
	var ed: Array = []
	for i in n + 1:
		var a := TAU * i / n
		var d := Vector2(cos(a), sin(a))
		var q := Vector2(signf(d.x) * pow(absf(d.x), 0.42) * koko.x, signf(d.y) * pow(absf(d.y), 0.42) * koko.y)
		var ulko := Vector2(d.x * absf(d.x), d.y * absf(d.y)).normalized()
		var rv: Array = []
		for j in 9:
			var b := TAU * j / 8.0
			rv.append(ks.piste(kohta.call(q + ulko * pr * cos(b), paks + 0.0042 + pr * 0.85 * sin(b)), paino.call(q.x / SADE, q.y), 0.0, Vector2.ZERO, 1))
		if not ed.is_empty():
			for j in 8:
				ks.nelio(ed[j], rv[j], rv[j + 1], ed[j + 1])
		ed = rv
	# Neula kehyksen oikeasta (hahmon) laidasta vasempaan.
	ed = []
	for i in 9:
		var x := lerpf(-koko.x - 0.002, koko.x + 0.0022, i / 8.0)
		var rv: Array = []
		for j in 7:
			var b := TAU * j / 6.0
			var s := 0.0019 * lerpf(1.15, 0.8, i / 8.0)
			rv.append(ks.piste(kohta.call(Vector2(x, s * cos(b)), paks + 0.0062 + 0.0016 * sin(PI * i / 8.0) + s * sin(b)), paino.call(x / SADE, 0.0), 0.0, Vector2.ZERO, 2))
		if not ed.is_empty():
			for j in 6:
				ks.nelio(ed[j], ed[j + 1], rv[j + 1], rv[j])
		ed = rv
	# Vyön pää toisena kerroksena hahmon vasemmalle: pyöristetty kärki, ja nahkalenkki sen yli.
	var pituus := 0.118
	var alku := koko.x * 0.2
	var rivi := func(x: float, puoli: float, ulos: float) -> Array:
		var out: Array = []
		for e: Array in [[-1.0, -0.0004, 2], [-1.0, 0.0016, 1], [-0.93, 0.0026, 1], [0.0, 0.0027, 1], [0.93, 0.0026, 1], [1.0, 0.0016, 1], [1.0, -0.0004, 2]]:
			var h := float(e[0]) * puoli
			var u := Vector2(646.0, 20.0 + (0.5 * PentinAsu.VYO_LEV - h) * 3000.0) / Vector2(1280, 1024)
			out.append(paa.piste(kohta.call(Vector2(x, h), ulos + float(e[1])), paino.call(x / SADE, h), 0.0, u, e[2]))
		return out
	ed = []
	for i in 19:
		var f := i / 18.0
		var x := alku + pituus * f
		var kapea := sqrt(maxf(1.0 - pow(clampf((f - 0.86) / 0.14, 0.0, 1.0), 2.0), 0.0004))
		var rv: Array = rivi.call(x, PentinAsu.VYO_LEV * 0.49 * kapea, paks)
		if not ed.is_empty():
			for j in 6:
				paa.nelio(ed[j], rv[j], rv[j + 1], ed[j + 1])
		ed = rv
	ed = []
	for e: Array in [[0.0, 0.0008], [0.0006, 0.0018], [0.0098, 0.0018], [0.0104, 0.0008]]:
		var rv: Array = rivi.call(koko.x + 0.020 + float(e[0]), PentinAsu.VYO_LEV * 0.5 + 0.0016, paks + 0.0022 + float(e[1]))
		if not ed.is_empty():
			for j in 6:
				paa.nelio(ed[j], rv[j], rv[j + 1], ed[j + 1])
		ed = rv
