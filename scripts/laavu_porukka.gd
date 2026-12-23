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
	var n := Node3D.new()
	n.name = "Nukkuja"
	add_child(n)
	n.position = Vector3(NUKKUJA.x, y, NUKKUJA.z)
	n.basis = Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0))  # pituus -X, kasvot (-Z) ylös
	var c := Looks.make(n, look)
	c.play("Idle", 0.0)
	c.position = Vector3(0, 0, -0.17)
	if c.ilmeet != null:
		c.ilmeet.rapsytys = false
		c.ilmeet.aseta({"silma_v": 1.0, "silma_o": 1.0, "suu_auki": 0.3}, 1.0, true)
	for lr: String in ["_l", "_r"]:  # kädet vatsan päällä pussin sisällä, kyynärpäät kyljissä
		var s := -1.0 if lr == "_r" else 1.0
		var olka: Vector3 = c.bone_position("upperarm" + lr)
		s = signf(olka.x) if absf(olka.x) > 0.01 else s
		c.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, Vector3(s * 0.09, 1.08, -0.13), Vector3(s * 0.30, 1.05, 0.12))
	var pussi := Node3D.new()
	pussi.name = "Pussi"
	n.add_child(pussi)
	var kangas := Color(0.16, 0.27, 0.2)
	for k in 9:  # tikatut kammiot: litteitä ellipsoideja peräkkäin, olkapäiltä jalkoihin kapeneva
		var u := k / 8.0
		var r := lerpf(0.23, 0.36, smoothstep(0.0, 0.75, u))
		B.mesh(pussi, B.sphere(0.5, 20), Vector3(0, 0.08 + u * 1.38, -0.17), kangas.lightened(0.05 * (k % 2))).scale = Vector3(r * 2.0, 0.3, 0.42)
	B.mesh(pussi, B.sphere(0.5, 20), Vector3(0, 0.01, -0.21), kangas).scale = Vector3(0.44, 0.3, 0.56)  # jalkopää: varpaat ylöspäin
	B.mesh(pussi, B.boxm(Vector3(0.022, 1.3, 0.012)), Vector3(0.2, 0.78, -0.345), Color(0.75, 0.6, 0.25))  # vetoketju
	var tyyny := B.mesh(n, B.sphere(0.5, 16), Vector3(0, 1.66, -0.05), Color(0.62, 0.55, 0.42))  # villapaita tyynynä
	tyyny.scale = Vector3(0.5, 0.36, 0.17)
	tyyny.set_meta("pehmea", true)
	return c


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
