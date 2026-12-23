extends Node3D
## Jonin ja Esan leiri Keskimmäisen laavun nuotiolla (rikos/porukka.gd): tuli palaa, pojat istuvat saunan puoleisella
## hirsipenkillä kasvot nuotiolle, Jonilla Sandels ja Esalla kuksa, tikussa makkara tulen reunalla. Vastapäinen penkki jää
## vapaaksi pelaajalle (cutscene.gd makkara istuu siinä). Tynnyrisaunan piippu savuaa.
## Solmun kehys: origo nuotion kohdalla maassa, +Z järvelle, +X saunalle (sama suunta kuin mokki.gd barrel_frame).

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Ote := preload("res://scripts/ote.gd")
const Cutscene := preload("res://scripts/cutscene.gd")
const Ruoka := preload("res://scripts/ruoka_mallit.gd")

const PENKKI := 1.8  # hirsipenkin keskilinja nuotiosta (mokki.gd _build_keskimmainen)
const ISTUIN := 0.38  # penkin yläpinta maasta
const VALI := 0.45  # istujat penkin keskeltä kumpaankin suuntaan (penkki 1,8 m)
const LAHELLA := 9.0  # pojat juttelevat keskenään, kun pelaaja on näin lähellä

var vl: Node3D  # vaala.gd (Neittävä): maan korkeus h
var joni: Node3D
var esa: Node3D
var tuli: Node3D
var target: Node3D  # pelaaja (repliikit)
var quiet := false  # keskustelu auki: ei omia repliikkejä
var yo := false  # yövahti (yovahti_game.gd): Esa valvoo penkillä ja Joni nukkuu makuupussissa laavussa
var jutut: Array = []  # [[[kuka, teksti], ...], ...]: poikien keskinäiset jutut
var _kuplat := {}
var _kupla_t := 0.0
var _tauko := 2.0
var _jono: Array = []
var _hehku: OmniLight3D
var _t := 0.0
var _born := 0
var _vaihe := 0  # istutuksen vaihe (_sovita, _kadet)


## Kehys maailman suunnista: nuotio (paikallinen piste vl:ssä) ja järven suunta.
func setup(vaala: Node3D) -> void:
	vl = vaala
	var d := Vector3(vl.laavu_lake.x, 0, vl.laavu_lake.y).normalized()
	transform = Transform3D(Basis(Vector3.UP.cross(d), Vector3.UP, d), vl.laavu_fire)
	tuli = Cutscene.nuotio(self)
	_hehku = tuli.get_node("Hehku")
	Sfx.loop_on(tuli, "nuotio", -6.0)
	var savu: Node3D = Cutscene._piippu_savu(self, Vector3.ZERO)
	savu.global_position = (vl.barrel_frame() as Transform3D) * Vector3(0.45, 3.85, -1.2)
	if yo:  # yöllä savu on tummaa ja ohutta: lampun valossa valaistu savu peittäisi puolet näkymästä valkoisella
		for s: CPUParticles3D in find_children("*", "CPUParticles3D", true, false):
			var q := s.mesh as QuadMesh
			var m := (q.material if q != null else null) as StandardMaterial3D
			if m != null and m.blend_mode == BaseMaterial3D.BLEND_MODE_MIX:
				q = q.duplicate()
				m = m.duplicate()
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m.albedo_color = Color(0.16, 0.13, 0.12, 0.45)
				q.material = m
				s.mesh = q
	joni = _nukkuja() if yo else _istuja(Looks.JONI, -VALI)
	esa = _istuja(Looks.ESA, 0.0 if yo else VALI)
	_kuplat = {"Joni": B.bubble(self, Vector3(-0.8, NUKKUJA.y + 1.35, NUKKUJA.z) if yo else joni.position + Vector3(0, 1.75, 0)), "Esa": B.bubble(self, esa.position + Vector3(0, 1.8, 0))}
	if not yo:
		_makkaratikku()
	_born = Engine.get_process_frames()


## Maan korkeus tämän solmun kehyksessä.
func maa(x: float, z: float) -> float:
	var l: Vector3 = vl.to_local(to_global(Vector3(x, 0, z)))
	return to_local(vl.to_global(Vector3(l.x, vl.h(l.x, l.z), l.z))).y


func _istuja(look: Dictionary, z: float) -> Node3D:
	var c := Looks.make(self, look)
	c.play("Sitting_Idle", 0.0)
	Pose.nojaa_eteen(c)
	Pose.seat(c, Vector3(-1, 0, 0), Vector3(PENKKI, maa(PENKKI, 0.0) + ISTUIN, z))
	var body := StaticBody3D.new()
	add_child(body)
	body.add_child(B.capsule_shape(0.28, 1.3))
	body.position = Vector3(PENKKI, maa(PENKKI, z), z)
	return c


## Joni makuupussissa laavun lattialla: pää -X-päässä (vahtijan puolella), kasvot kattoon, silmät kiinni. Pussi peittää
## vartalon kaulasta varpaisiin, joten asento on suora selinmakuu. Rinkka on tyynynä pään alla (pussi ja pää painuvat siihen).
const LAAVU_Z := -3.4  # laavun keskikohta kehyksessä (mokki.gd keskimmainen_layout: nuotio 3,4 m laavusta järvelle)
const LAAVU_LATTIA := 0.36  # lattian yläpinta laavun maasta (mokki.gd _build_keskimmainen)
const NUKKUJA := Vector3(0.78, 0, -2.75)  # jalkapohjat


func _nukkuja() -> Node3D:
	var look := Looks.JONI.duplicate()
	look.erase("sandels")
	var y := maa(0.0, LAAVU_Z) + LAAVU_LATTIA
	return makuupussissa(self, look, Vector3(NUKKUJA.x, y, NUKKUJA.z), Vector3(-1, 0, 0), true)


## Hahmo makuupussissa selällään: jalat = jalkapohjien paikka alustalla, paa = suunta jaloista päähän (vaakasuora). Nukkuja
## makaa silmät kiinni suu auki, valveilla oleva katsoo taivaalle. Palauttaa hahmon (vanhempi "Nukkuja" kantaa pussin).
## Myös tuparien aamu (tupari_kohtaus.gd).
static func makuupussissa(parent: Node3D, look: Dictionary, jalat: Vector3, paa: Vector3, nukkuu: bool, kangas := Color(0.16, 0.27, 0.2)) -> Node3D:
	var n := Node3D.new()
	n.name = "Nukkuja"
	parent.add_child(n)
	n.position = jalat
	var ylos := paa.normalized()
	# Pituus päätä kohti, kasvot (-Z) ylös. Ei peilausta (determinantti +1): peilattu kaksipuolinen kangas kääntää
	# normaalinsa sisään, ja pussi näyttää lampun valossa mustalta.
	n.basis = Basis(Vector3.UP.cross(ylos), ylos, Vector3(0, -1, 0))
	var c := Looks.make(n, look)
	c.play("Idle", 0.0)
	c.position = Vector3(0, 0, -0.17)
	if c.ilmeet != null and nukkuu:
		c.ilmeet.rapsytys = false
		c.ilmeet.aseta({"silma_v": 1.0, "silma_o": 1.0, "suu_auki": 0.3}, 1.0, true)
	# Seisoma-asento suoraksi selälleen: ylävartalon etukeno pois ja jalat vierekkäin suorina, kantapäät selän tasossa.
	c.rotation.x = SELALLEEN
	c.refresh_pose()
	var inv := c.transform.affine_inverse()
	for lr: String in ["_l", "_r"]:
		var lonkka: Vector3 = c.transform * c.bone_position("thigh" + lr)
		var polvi: Vector3 = c.transform * c.bone_position("calf" + lr)
		var nilkka: Vector3 = c.transform * c.bone_position("foot" + lr)
		var mitta := (lonkka.distance_to(polvi) + polvi.distance_to(nilkka)) * 0.992
		var kohde := Vector3(signf(lonkka.x) * 0.1, 0, lonkka.z + 0.055)
		kohde.y = lonkka.y - sqrt(maxf(0.01, mitta * mitta - pow(kohde.x - lonkka.x, 2) - pow(kohde.z - lonkka.z, 2)))
		c.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, inv * kohde, inv * Vector3(lonkka.x, lonkka.y * 0.5, lonkka.z - 1.0))
	for lr: String in ["_l", "_r"]:  # kädet vatsan päällä pussin sisällä, kyynärpäät kyljissä
		var s := -1.0 if lr == "_r" else 1.0
		var olka: Vector3 = c.bone_position("upperarm" + lr)
		s = signf(olka.x) if absf(olka.x) > 0.01 else s
		c.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, Vector3(s * 0.09, 1.08, -0.055), Vector3(s * 0.30, 1.05, 0.12))
	c.refresh_pose()
	var pisteet := Pose.limb_points(c, n, Array(c.skeleton.get_concatenated_bone_names().split(",")), 1, null, null, true)
	var pohja := 0.0  # vartalon alin kohta (+Z on alas): selkä ja kantapäät patjan verran alustan yläpuolelle
	for q in pisteet:
		pohja = maxf(pohja, q.z)
	var nosto := Vector3(0, 0, -(pohja + PATJA)) if not pisteet.is_empty() else Vector3.ZERO
	c.position += nosto
	for i in pisteet.size():
		pisteet[i] += nosto
	var pussi := MeshInstance3D.new()
	pussi.name = "Pussi"
	pussi.mesh = _pussi(pisteet, kangas)
	pussi.set_meta("pehmea", true)  # nukkuja on tarkoituksella pussin sisällä: kangas lasketaan vartalon pinnasta
	n.add_child(pussi)
	var niska := -0.1  # takaraivon alin kohta: tyyny (villapaita) ulottuu siihen ja painuu tukan alla
	var kallo: float = (c.transform * c.bone_position("Head")).y
	for q in pisteet:
		if q.y > kallo + 0.05 and q.y < kallo + 0.13:
			niska = maxf(niska, q.z) if niska != -0.1 else q.z
	var paksuus := clampf(-niska + 0.065, 0.1, 0.26)
	var tyyny := B.mesh(n, B.sphere(0.5, 16), Vector3(0, kallo + 0.08, -paksuus * 0.5), Color(0.62, 0.55, 0.42))
	tyyny.scale = Vector3(0.5, 0.36, paksuus)
	tyyny.set_meta("pehmea", true)
	return c


## Tikattu makuupussi yhtenä pintana vartalon ympärille. pisteet = vartalon pinta (pituus Y jaloista päähän, +Z alas): jokaiseen
## poikkileikkaukseen lasketaan leveys ja korkeus ja niihin väljyys, ja lopuksi leikkaus skaalataan niin, että jokainen piste jää
## kankaan alle. Tikkaukset painavat kangasta PUSSI_TIKKI metrin välein, pohja lepää alustalla ja kaulus kääntyy kaulan ympärille.
const SELALLEEN := 0.2  # rad: Idle-asennon etukeno (pakarat – yläselkä) suoristuu
const PATJA := 0.035  # täytettä selän ja lattian välissä
const PUSSI_TIKKI := 0.15
const PUSSI_ALA := -0.05
const PUSSI_YLA := 1.5  # kaulus leuan alla
const PUSSI_N := 72
const PUSSI_M := 40


static func _pussi(pisteet: PackedVector3Array, kangas: Color) -> ArrayMesh:
	var dy := (PUSSI_YLA - PUSSI_ALA) / (PUSSI_N - 1)
	var lev: Array[float] = []
	var yla: Array[float] = []
	var ala: Array[float] = []
	for i in PUSSI_N:  # ilman verkkoa (headless) tavallinen vartalo
		var y := PUSSI_ALA + i * dy
		lev.append(lerpf(0.14, 0.27, smoothstep(0.2, 1.2, y)) if pisteet.is_empty() else 0.05)
		yla.append(-0.30 if pisteet.is_empty() else 0.0)
		ala.append(-0.03 if pisteet.is_empty() else -1.0)
	var viipaleet: Array[PackedVector3Array] = []
	viipaleet.resize(PUSSI_N)
	for q in pisteet:
		if q.y > PUSSI_YLA + 0.02:
			continue
		var i := clampi(roundi((q.y - PUSSI_ALA) / dy), 0, PUSSI_N - 1)
		viipaleet[i].append(q)
		for k in range(maxi(0, i - 3), mini(PUSSI_N, i + 4)):  # pussi ei myötäile jokaista kuoppaa
			lev[k] = maxf(lev[k], absf(q.x))
			yla[k] = minf(yla[k], q.z)
			ala[k] = maxf(ala[k], q.z)
	for kerta in 4:  # tasoitus
		for t: Array[float] in [lev, yla, ala]:
			var vanha := t.duplicate()
			for i in PUSSI_N:
				t[i] = ((vanha[maxi(0, i - 2)] as float) + vanha[maxi(0, i - 1)] + vanha[i] + vanha[mini(PUSSI_N - 1, i + 1)] + vanha[mini(PUSSI_N - 1, i + 2)]) / 5.0
	var keski: Array[float] = []
	var kork: Array[float] = []
	for i in PUSSI_N:
		var kaula := smoothstep(1.36, 1.5, PUSSI_ALA + i * dy)  # kaulus kiristetty nyörillä
		var yl := minf(yla[i] - lerpf(0.035, 0.015, kaula), -0.17)
		keski.append((yl - 0.004) * 0.5)
		kork.append((-0.004 - yl) * 0.5)
		lev[i] += lerpf(0.05, 0.02, kaula)
	var kerroin: Array[float] = []
	for i in PUSSI_N:
		var k := 1.0
		for q: Vector3 in viipaleet[i]:
			k = maxf(k, pow(pow(absf(q.x) / lev[i], 2.5) + pow(absf(q.z - keski[i]) / kork[i], 2.5), 1.0 / 2.5) + 0.03)
		kerroin.append(k)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var vuori := Color(0.7, 0.36, 0.16)
	var rengas := func(y: float, i: int, koko: float, tumma: float, sisus := false) -> void:
		var k := maxf(kerroin[i], maxf(kerroin[maxi(0, i - 1)], kerroin[mini(PUSSI_N - 1, i + 1)]))
		var pullea := pow(absf(sin(PI * (y - PUSSI_ALA) / PUSSI_TIKKI)), 0.55)
		for j in PUSSI_M:
			var a := TAU * j / PUSSI_M
			var ca := cos(a)
			var sa := sin(a)
			var r := koko * k * (1.0 + 0.10 * pullea)
			var x := signf(ca) * pow(absf(ca), 0.8) * lev[i] * r
			var z := minf(keski[i] + signf(sa) * pow(absf(sa), 0.8) * kork[i] * r, -0.003)
			st.set_color(vuori * tumma if sisus else kangas * lerpf(0.7, 1.3, pullea) * tumma)
			st.add_vertex(Vector3(x, y, z))
	rengas.call(PUSSI_ALA - 0.055, 0, 0.35, 0.8)
	rengas.call(PUSSI_ALA - 0.035, 0, 0.8, 0.9)
	for i in PUSSI_N:
		rengas.call(PUSSI_ALA + i * dy, i, 1.0, 1.0)
	rengas.call(PUSSI_YLA + 0.022, PUSSI_N - 1, 1.02, 0.95)  # kaulus kääntyy sisään, vuori näkyy leuan alla
	rengas.call(PUSSI_YLA + 0.022, PUSSI_N - 1, 0.98, 1.0, true)
	rengas.call(PUSSI_YLA - 0.04, PUSSI_N - 1, 0.84, 0.6, true)
	var n := PUSSI_N + 5
	for i in n - 1:
		for j in PUSSI_M:
			var a := i * PUSSI_M + j
			var b := i * PUSSI_M + (j + 1) % PUSSI_M
			for q: int in [a, b, a + PUSSI_M, b, b + PUSSI_M, a + PUSSI_M]:  # normaalit ulospäin: muuten pussi varjostaa itsensä mustaksi
				st.add_index(q)
	st.generate_normals()
	var mesh := st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.62
	m.metallic_specular = 0.35
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, m)
	_vetoketju(mesh, 2)
	return mesh


## Vetoketju pussin kyljessä: nauha kulkee kankaan pinnassa tikkausten yli (rengas i, piste j).
static func _vetoketju(mesh: ArrayMesh, alku: int) -> void:
	var v: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var nn: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var j := roundi(PUSSI_M * 0.89)  # yläkylki
	for i in range(alku + 6, alku + PUSSI_N - 5):
		var a := v[i * PUSSI_M + j]
		var nrm := nn[i * PUSSI_M + j] * signf(nn[i * PUSSI_M + j].dot(a - Vector3(0, a.y, -0.15)))
		var s := nrm.cross(Vector3.UP).normalized() * 0.009
		var p := a + nrm * 0.004
		var c := Color(0.78, 0.63, 0.28) if i % 2 == 0 else Color(0.62, 0.48, 0.2)
		for q: Vector3 in [p - s, p + s]:
			st.set_color(c)
			st.set_normal(nrm)
			st.add_vertex(q)
	for i in PUSSI_N - 12:
		for q: int in [0, 1, 2, 2, 1, 3]:
			st.add_index(i * 2 + q)
	st.commit(mesh)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.metallic = 0.5
	m.roughness = 0.4
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(1, m)


## Istutus verkosta: kolme ruutua luonnista pakarat penkkiin ja jalat maahan, ja kun jalat ovat ehtineet verkkoon, kädet
## reisille ja juomat käteen.
func _sovita() -> void:
	for c: Node3D in ([esa] if yo else [joni, esa]):
		Pose.pakarat_pintaan(c, self, maa(PENKKI, 0.0) + ISTUIN - 0.004)
		var lattia := -INF  # maan ylin kohta jalkojen alla (kalteva piha)
		for dx: float in [0.25, 0.5, 0.75]:
			for dz: float in [-0.2, 0.2]:
				lattia = maxf(lattia, maa(PENKKI - dx, c.position.z + dz))
		Pose.feet_to_floor(c, lattia + 0.006, Vector3(-1, 0, 0))
		c.refresh_pose()


func _kadet() -> void:
	for c: Node3D in ([esa] if yo else [joni, esa]):
		Pose.hands_on_thighs(c, self)
	if not yo:
		Ote.hold(joni, "_r", sandels(), 0.033, Vector3(0, 0.06, 0), {"pysty": 1.0})
	Ote.hold(esa, "_l", kuksa(), 0.036, Vector3(0, 0.035, 0), {"pysty": 1.0})


## Sandels-tölkki (origo pohjassa): kermanvärinen kylki, oliivinkultainen vyö ja muotokuvan paikka mustana.
static func sandels() -> Node3D:
	var n := Node3D.new()
	B.mesh(n, B.cyl(0.033, 0.033, 0.145, 16), Vector3(0, 0.078, 0), Looks.SANDELS_BOX)
	B.mesh(n, B.cyl(0.0333, 0.0333, 0.03, 16), Vector3(0, 0.05, 0), Looks.SANDELS_GOLD)
	B.mesh(n, B.cyl(0.0333, 0.0333, 0.004, 16), Vector3(0, 0.067, 0), Looks.SANDELS_INK)
	B.mesh(n, B.boxm(Vector3(0.022, 0.034, 0.004)), Vector3(0, 0.1, 0.0325), Looks.SANDELS_INK)
	B.mesh(n, B.cyl(0.028, 0.033, 0.008, 16), Vector3(0, 0.154, 0), Color(0.78, 0.78, 0.8))
	B.mesh(n, B.cyl(0.033, 0.029, 0.006, 16), Vector3(0, 0.003, 0), Color(0.78, 0.78, 0.8))
	return n


## Koivun visakuksa: pyöreä kuppi, tummempi sisus kahvin pinnalla ja korva.
static func kuksa() -> Node3D:
	var n := Node3D.new()
	var puu := Color(0.5, 0.31, 0.16)
	B.mesh(n, B.cyl(0.04, 0.03, 0.062, 16), Vector3(0, 0.032, 0), puu)
	B.mesh(n, B.cyl(0.042, 0.042, 0.007, 16), Vector3(0, 0.064, 0), puu.lightened(0.15))
	B.mesh(n, B.cyl(0.034, 0.034, 0.004, 16), Vector3(0, 0.0665, 0), Color(0.12, 0.07, 0.04))
	B.mesh(n, B.boxm(Vector3(0.012, 0.012, 0.05)), Vector3(0, 0.055, 0.06), puu)
	return n


## Makkara tikussa nuotion reunalla: tikku maassa järven puolella, kärki hiilloksen yllä.
func _makkaratikku() -> void:
	var tikku := Node3D.new()
	add_child(tikku)
	var tyvi := Vector3(0.35, maa(0.35, 0.95) - 0.05, 0.95)
	var karki := Vector3(0.05, maa(0, 0) + 0.52, 0.1)
	tikku.position = tyvi
	tikku.basis = Basis.looking_at(karki - tyvi, Vector3.UP)
	var pit := tyvi.distance_to(karki)
	B.tube(tikku, Vector3.ZERO, Vector3(0, 0, -pit), 0.009, Color(0.52, 0.38, 0.24))
	var m: Node3D = Ruoka.makkara("grilli")
	tikku.add_child(m)
	m.position = Vector3(0, 0, -pit + 0.12)


## Tyhjä teksti sulkee kuplat (main.gd _talk_open: leiri on keskustelun solmu).
func say(teksti: String, kuka := "") -> void:
	for k in _kuplat:
		(_kuplat[k] as Label3D).text = teksti if k == kuka else ""
	_kupla_t = maxf(3.0, 1.2 + teksti.length() * 0.06)


func _process(delta: float) -> void:
	_t += delta
	_hehku.light_energy = 1.8 + 0.35 * sin(_t * 9.0) + 0.2 * sin(_t * 23.0)
	var ika := Engine.get_process_frames() - _born
	if _vaihe == 0 and ika >= 3:
		_vaihe = 1
		_sovita()
	elif _vaihe == 1 and ika >= 6:
		_vaihe = 2
		_kadet()
	if _kupla_t > 0.0:
		_kupla_t -= delta
		if _kupla_t <= 0.0 or quiet:
			for k in _kuplat:
				(_kuplat[k] as Label3D).text = ""
			_tauko = 0.5 if not _jono.is_empty() else randf_range(7.0, 12.0)
		return
	_tauko -= delta
	if quiet or jutut.is_empty() or _tauko > 0.0 or target == null or target.global_position.distance_to(global_position) > LAHELLA:
		return
	if _jono.is_empty():
		_jono = (jutut.pick_random() as Array).duplicate()
	var r: Array = _jono.pop_front()
	say(r[1], r[0])
