extends Node3D
## Golfporukan päiväpaikat mökin kehyksessä (rikos/porukka_golf.gd luo, mokki.gd:n lapsi origossa):
##   lyomapaikka  Joni lyö palloja maton päältä pellolle (golf_lyonti.gd liike, golf_fysiikka.gd lento)
##   istuja       Esa pöllin päällä (metsästyslavan luona tai klubitalon penkillä)
##   klubi        klubitalo: kuormalavoista ja aaltopellistä tehty katos ensimmäisen tiin takana
##   merkit       Jonin kadonneet pallot pellolla, jokaisen vieressä Esan risu ja punainen kuitunauha
## maa(x, z) -> y ja target (pelaaja) annetaan ennen kutsuja. quiet = keskustelu auki: ei omia kuplia eikä uutta lyöntiä.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Mallit := preload("res://scripts/golf_mallit.gd")
const Lyonti := preload("res://scripts/golf_lyonti.gd")
const Fys := preload("res://scripts/golf_fysiikka.gd")
const Leiri := preload("res://scripts/laavu_porukka.gd")
const Rata := preload("res://scripts/golf_rata.gd")

const HARMAA := Color(0.52, 0.49, 0.44)  # harmaantunut lauta
const NAUHA := Color(0.92, 0.12, 0.08)
const NAKYY := 90.0  # lyöntiliike ja lento lasketaan, kun pelaaja on näin lähellä
const KUPLA_M := 11.0
const KIERTO := 9.0  # yksi lyönti (s)

var maa: Callable
var target: Node3D
var quiet := false
var hiljaa := Callable()  # () -> onko keskusteluikkuna auki
var joni: Node3D
var esa: Node3D
var jutut_joni: Array = []
var jutut_esa: Array = []
var pallot: Array = []  # [[solmu, numero], ...]
var _lyo: RefCounted
var _lyo_p := Vector3.ZERO
var _lyo_s := Vector3(-1, 0, 0)
var _pallo: Node3D
var _t := 0.0
var _polku := PackedVector3Array()
var _lento := -1.0
var _lyoty := false
var _k_joni: Label3D
var _k_esa: Label3D
var _kupla_t := 0.0
var _tauko := 3.0
var _rng := RandomNumberGenerator.new()
var _istuin := {}
var _born := 0


func _p3(p: Vector2) -> Vector3:
	return Vector3(p.x, maa.call(p.x, p.y), p.y)


# --- Joni lyömässä ----------------------------------------------------------------------------------------------------

func lyomapaikka(p: Vector2, suunta: Vector2) -> void:
	_lyo_p = _p3(p) + Vector3.UP * (0.014 + Fys.R)
	_lyo_s = Vector3(suunta.x, 0, suunta.y).normalized()
	var kehys := Node3D.new()
	kehys.name = "Lyomapaikka"
	add_child(kehys)
	kehys.transform = Transform3D(Basis.looking_at(_lyo_s, Vector3.UP), _p3(p))
	var matto := MeshInstance3D.new()
	matto.mesh = B.boxm(Vector3(0.62, 0.012, 1.3))
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/golf_nurmi.gdshader")
	m.set_shader_parameter("laji", 3.0)
	matto.material_override = m
	matto.position = Vector3(0, 0.008, 0.1)
	kehys.add_child(matto)
	var amp := ampari(kehys, true)
	amp.position = Vector3(1.0, 0, 0.35)
	amp.position.y = to_local(kehys.to_global(Vector3.ZERO)).y - _p3(p).y
	# Rinkka on lyönnin ajan maassa ämpärin vieressä, etiketti katsojaan päin.
	var look := Looks.JONI.duplicate()
	look.erase("sandels")
	joni = Looks.make(self, look)
	var rinkka: Node3D = preload("res://scripts/porukan_varusteet.gd").rinkka(true)
	kehys.add_child(rinkka)
	rinkka.position = Vector3(1.05, amp.position.y + 0.206, -0.12)
	rinkka.rotation.y = 0.5
	_k_joni = B.bubble(joni, Vector3(0, 2.08, 0))
	_lyo = Lyonti.new(joni, "rauta")
	_lyo.aseta(_lyo_p, _lyo_s, func(q: Vector3) -> float: return maa.call(q.x, q.z))
	_lyo.asento(0.0, 1.0)
	_pallo = Mallit.pallo(1.0)
	add_child(_pallo)
	_pallo.position = _lyo_p
	_t = 2.0
	_kappale(_p3(p) + Vector3(-_lyo_s.z, 0, _lyo_s.x) * 0.0, 0.3)


## Ämpäri, jossa on palloja.
static func ampari(parent: Node3D, palloja: bool) -> Node3D:
	var n := Node3D.new()
	n.name = "Ampari"
	parent.add_child(n)
	B.mesh(n, B.cyl(0.15, 0.115, 0.26, 20), Vector3(0, 0.13, 0), Color(0.9, 0.9, 0.86))
	B.mesh(n, B.cyl(0.156, 0.156, 0.016, 20), Vector3(0, 0.255, 0), Color(0.82, 0.82, 0.78))
	B.mesh(n, B.cyl(0.143, 0.143, 0.004, 20), Vector3(0, 0.262, 0), Color(0.25, 0.25, 0.24))
	if palloja:
		for k in 11:
			var p := Mallit.pallo(1.0)
			var a := k * 2.4
			var r := 0.105 * sqrt(k / 10.0)
			p.position = Vector3(cos(a) * r, 0.27 + 0.02 * (1.0 - r / 0.105), sin(a) * r)
			n.add_child(p)
	return n


## Viikate pystyssä: varsi +Y, kädensijat ja kaareva terä -Z:aan maan tasossa.
static func viikate(vi: Node3D) -> void:
	vi.name = "Viikate"
	B.tube(vi, Vector3(0, 0, 0), Vector3(0, 1.62, 0), 0.017, Color(0.66, 0.5, 0.33))
	B.tube(vi, Vector3(0, 0.78, 0), Vector3(0.0, 0.8, -0.14), 0.013, Color(0.5, 0.36, 0.24))
	B.tube(vi, Vector3(0, 1.3, 0), Vector3(0.0, 1.32, 0.13), 0.013, Color(0.5, 0.36, 0.24))
	var ed := Vector3(0, 0.05, 0)
	for k in 6:  # terä kaartuu ja kapenee kärkeen
		var seur := ed + Vector3(sin(0.12 + k * 0.13), 0, -cos(0.12 + k * 0.13)) * 0.13
		var pala := B.mesh(vi, B.boxm(Vector3(0.004, 0.055 - 0.008 * k, 0.135)), (ed + seur) / 2.0, Color(0.72, 0.74, 0.76))
		pala.rotation.y = -(0.12 + k * 0.13)
		ed = seur


func _kappale(p: Vector3, r: float) -> void:
	var body := StaticBody3D.new()
	add_child(body)
	body.add_child(B.capsule_shape(r, 1.7))
	body.position = p
	body.set_meta("golfhahmo", true)


func _lyonti(delta: float) -> void:
	_t += delta
	if quiet and _t < 2.0:
		_t = minf(_t, 1.0)  # keskustelun aikana tähtäysasennossa
	if _t < 2.0:
		_lyo.asento(0.0, 1.0)
	elif _t < 2.95:
		_lyo.asento(smoothstep(0.0, 1.0, (_t - 2.0) / 0.95), 0.95)
	elif _t < 5.6:
		var s := _t - 2.95
		_lyo.asento(Lyonti.alas_vaihe(s), 0.95)
		if s >= 0.3 and not _lyoty:
			_lyoty = true
			_ammu()
	elif _t < 7.0:  # maila laskeutuu samaa rataa takaisin
		var u: float = Lyonti.alas_vaihe(2.65)
		_lyo.asento(lerpf(u, 0.0, smoothstep(0.0, 1.0, (_t - 5.6) / 1.4)), 0.95)
	else:
		_lyo.asento(0.0, 1.0)
		if _t > KIERTO:
			_t = _rng.randf_range(0.0, 1.2)
			_lyoty = false
			_lento = -1.0
			_pallo.position = _lyo_p
			_pallo.scale = Vector3.ONE
	if _lento >= 0.0:
		_lento += delta
		var x := minf(_lento * 60.0, _polku.size() - 1.0)
		var i := int(x)
		var q := _polku[i].lerp(_polku[mini(i + 1, _polku.size() - 1)], x - i)
		var osuus := clampf(Vector2(q.x - _lyo_p.x, q.z - _lyo_p.z).length() / 70.0, 0.0, 1.0)
		q.y += (float(maa.call(q.x, q.z)) - _lyo_p.y) * osuus
		_pallo.position = q
	var cam := get_viewport().get_camera_3d()
	if _lento < 0.0:
		_pallo.scale = Vector3.ONE
	elif cam != null:  # näkyy lennossa: vähintään noin 5 pikseliä
		var d := cam.global_position.distance_to(_pallo.global_position)
		_pallo.scale = Vector3.ONE * maxf(1.0, d * tan(deg_to_rad(cam.fov * 0.5)) * 2.0 / 720.0 * 5.0 / (2.0 * Mallit.PALLO_R))


func _ammu() -> void:
	var v := clampf(_rng.randfn(0.78, 0.09), 0.5, 1.0)
	var e := clampf(_rng.randfn(0.1, 0.42), -1.0, 1.0)
	var l: Array = Fys.lahto("rauta", v, _lyo_s, e, "tii")
	var t := Fys.Tasainen.new()
	var r: Dictionary = Fys.laske(t, Vector3(0, Fys.R, 0), l[0], l[1])
	_polku = PackedVector3Array()
	for q: Vector3 in r.polku:
		_polku.append(q - Vector3(0, Fys.R, 0) + _lyo_p)
	_lento = 0.0
	Sfx.play_at(to_global(_lyo_p), "golf_ohut" if absf(e) > 0.75 else "golf_lyonti", 0.0)


# --- Esa istumassa ----------------------------------------------------------------------------------------------------

## Esa istuimelle: p = istuimen keskikohta, etu = kasvojen suunta, istuin = korkeus maasta. polli = tee istuimeksi pölli.
func istuja(p: Vector2, etu: Vector2, istuin := 0.42, polli := true) -> void:
	var q := _p3(p)
	var e := Vector3(etu.x, 0, etu.y).normalized()
	if polli:
		var n := Node3D.new()
		add_child(n)
		n.position = q
		B.mesh(n, B.cyl(0.19, 0.2, istuin + 0.06, 18), Vector3(0, istuin / 2.0 - 0.03, 0), Color(0.36, 0.27, 0.18))
		B.mesh(n, B.cyl(0.182, 0.182, 0.006, 18), Vector3(0, istuin - 0.001, 0), Color(0.74, 0.58, 0.38))
		B.mesh(n, B.cyl(0.12, 0.12, 0.007, 18), Vector3(0.01, istuin, 0), Color(0.68, 0.5, 0.31))
	esa = Looks.make(self, Looks.ESA)
	esa.play("Sitting_Idle", 0.0)
	Pose.nojaa_eteen(esa)
	Pose.seat(esa, e, q + Vector3.UP * istuin)
	_istuin = {"p": q, "etu": e, "y": q.y + istuin, "vaihe": 0}
	_k_esa = B.bubble(self, q + Vector3(0, istuin + 1.42, 0))
	_kappale(q, 0.3)
	_born = Engine.get_process_frames()


func _sovita_istuja() -> void:
	var ika := Engine.get_process_frames() - _born
	if _istuin.vaihe == 0 and ika >= 3:
		_istuin.vaihe = 1
		Pose.pakarat_pintaan(esa, self, _istuin.y - 0.004)
		var lattia := -INF
		var sivu: Vector3 = (_istuin.etu as Vector3).cross(Vector3.UP)
		for dx: float in [0.25, 0.5, 0.75]:
			for dz: float in [-0.2, 0.2]:
				var a: Vector3 = _istuin.p + _istuin.etu * dx + sivu * dz
				lattia = maxf(lattia, maa.call(a.x, a.z))
		if _istuin.has("lattia"):
			lattia = _istuin.lattia
		Pose.feet_to_floor(esa, lattia + 0.006, _istuin.etu)
		esa.refresh_pose()
	elif _istuin.vaihe == 1 and ika >= 6:
		_istuin.vaihe = 2
		Pose.hands_on_thighs(esa, self)


# --- Klubitalo --------------------------------------------------------------------------------------------------------

## Katos p:ssä, avoin sivu suuntaan etu (kentälle). Palauttaa kehyksen (-Z = etu).
func klubi(p: Vector2, etu: Vector2) -> Node3D:
	var n := Node3D.new()
	n.name = "Klubitalo"
	add_child(n)
	var e := Vector3(etu.x, 0, etu.y).normalized()
	var b := Basis.looking_at(e, Vector3.UP)
	var ylin := -INF  # lattia maaston ylimmän kulman mukaan, jalat ulottuvat alempaan maahan
	for x: float in [-1.5, 0.0, 1.5]:
		for z: float in [-0.9, 0.0, 0.9]:
			var a := Vector3(p.x, 0, p.y) + b * Vector3(x, 0, z)
			ylin = maxf(ylin, maa.call(a.x, a.z))
	n.transform = Transform3D(b, Vector3(p.x, ylin + 0.02, p.y))
	const L := 2.44  # leveys: kaksi eurolavaa vierekkäin
	const S := 1.64  # syvyys
	# Lattia: neljä kuormalavaa (kansilaudat raoilla, klossit alla).
	for lx: float in [-0.61, 0.61]:
		for lz: float in [-0.41, 0.41]:
			for k in 5:
				B.mesh(n, B.boxm(Vector3(1.19, 0.022, 0.125)), Vector3(lx, 0.133, lz - 0.33 + k * 0.165), HARMAA.lightened(0.05 * (k % 3)))
			for kx: float in [-0.52, 0.0, 0.52]:
				B.mesh(n, B.boxm(Vector3(0.1, 0.12, 0.78)), Vector3(lx + kx, 0.06, lz), HARMAA.darkened(0.25))
	# Kulmapylväät (pyöreää riukua, maahan asti) ja takaseinä laudoista.
	for x: float in [-1.18, 1.18]:
		for z: float in [-0.78, 0.78]:
			var h := 2.32 if z < 0.0 else 1.92
			B.mesh(n, B.cyl(0.045, 0.055, h + 0.5, 10), Vector3(x, h / 2.0 - 0.25, z), Color(0.5, 0.38, 0.26))
	for k in 14:
		var x := -L / 2.0 + 0.09 + k * (L - 0.18) / 13.0
		var h := 1.72 + 0.05 * sin(k * 2.3)
		B.mesh(n, B.boxm(Vector3(0.155, h, 0.022)), Vector3(x, 0.14 + h / 2.0, 0.74), HARMAA.darkened(0.06 * (k % 4)))
	for y: float in [0.5, 1.5]:
		B.mesh(n, B.boxm(Vector3(L, 0.09, 0.035)), Vector3(0, y, 0.71), HARMAA.darkened(0.3))
	# Aaltopeltikatto: etureuna ylempänä, sade valuu taakse.
	var katto := Node3D.new()
	n.add_child(katto)
	katto.position = Vector3(0, 2.16, 0)
	katto.rotation.x = atan2(0.40, 1.56)
	for k in 17:
		var x := -1.44 + k * 0.18
		B.mesh(katto, B.cyl(0.062, 0.062, 2.1, 10), Vector3(x, 0.0, 0), Color(0.60, 0.62, 0.62) if k % 5 != 3 else Color(0.52, 0.42, 0.34), Vector3(90, 0, 0))
	B.mesh(katto, B.boxm(Vector3(2.98, 0.03, 2.08)), Vector3(0, -0.02, 0), Color(0.45, 0.47, 0.47))
	# Kyltti etureunassa ja tasoitustaulu takaseinällä.
	var ky := B.sign_plate(n, "NEITTÄVÄ GOLF\nKLUBITALO", Color(0.5, 0.36, 0.22), Color(0.97, 0.93, 0.82), 0.22, 40, Color(0.33, 0.22, 0.12), "Helvetica Neue")
	ky.position = Vector3(0, 2.12, -1.11)  # katon etureunan edessä: pelti ei peitä ylintä riviä
	ky.rotation.y = PI
	var tau := B.sign_plate(n, "TASOITUKSET\nJONI 26\nESA ei kerro\nKALLE lasketaan\nSINÄ katsotaan", Color(0.13, 0.17, 0.14), Color(0.93, 0.93, 0.88), 0.14, 24, Color(0.4, 0.28, 0.17), "Helvetica Neue")
	tau.position = Vector3(-0.62, 1.25, 0.69)
	tau.rotation.y = PI
	# Penkki takaseinällä oikealla.
	B.mesh(n, B.boxm(Vector3(1.15, 0.05, 0.32)), Vector3(0.55, 0.545, 0.48), Color(0.62, 0.48, 0.32))
	for x: float in [0.12, 0.98]:
		B.mesh(n, B.cyl(0.12, 0.125, 0.375, 14), Vector3(x, 0.332, 0.48), Color(0.42, 0.32, 0.22))
	# Sandels-laatikot, ämpäri, mailat ja viikate.
	for k in 3:
		var l := Node3D.new()
		n.add_child(l)
		l.position = Vector3(-0.86 + 0.02 * k, 0.144 + 0.17 * k, 0.42)
		l.rotation.y = 0.12 * (k - 1)
		B.mesh(l, B.boxm(Vector3(0.4, 0.165, 0.27)), Vector3(0, 0.083, 0), Looks.SANDELS_BOX)
		B.mesh(l, B.boxm(Vector3(0.403, 0.035, 0.273)), Vector3(0, 0.06, 0), Looks.SANDELS_GOLD)
		B.mesh(l, B.boxm(Vector3(0.1, 0.07, 0.274)), Vector3(0, 0.115, 0), Looks.SANDELS_INK)
	var am := ampari(n, true)
	am.position = Vector3(-0.42, 0.144, -0.45)
	var i := 0
	for t: String in ["rauta", "wedge", "putti"]:
		var ma := Mallit.maila(t)
		n.add_child(ma)
		var h: float = Mallit.MAILAT[t].ala
		ma.position = Vector3(1.05 - 0.09 * i, 0.15 + h * cos(0.2), 0.22 + h * 0.0)
		ma.rotation = Vector3(0.2, PI * 0.5, 0)
		ma.position.z = 0.66 - 0.05
		ma.position.x = 1.08 - 0.1 * i
		ma.rotation = Vector3(-0.22, 0, 0)
		ma.position.z = 0.40 + h * sin(0.22)
		i += 1
	var vi := Node3D.new()
	n.add_child(vi)
	viikate(vi)
	vi.position = Vector3(1.36, -0.02, 0.2)
	vi.rotation.z = 0.14
	# Törmäys: lattia, takaseinä ja pylväät.
	var body := StaticBody3D.new()
	n.add_child(body)
	for r: Array in [[Vector3(L, 0.16, S), Vector3(0, 0.064, 0)], [Vector3(L, 1.9, 0.08), Vector3(0, 0.95, 0.74)], [Vector3(1.15, 0.42, 0.34), Vector3(0.55, 0.36, 0.48)],
			[Vector3(0.45, 0.55, 0.3), Vector3(-0.86, 0.4, 0.42)], [Vector3(0.1, 2.3, 0.1), Vector3(-1.18, 1.1, -0.78)], [Vector3(0.1, 2.3, 0.1), Vector3(1.18, 1.1, -0.78)]]:
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = r[0]
		c.shape = s
		c.position = r[1]
		body.add_child(c)
	return n


## Esa klubitalon penkille.
func esa_klubille(n: Node3D) -> void:
	var p := n.transform * Vector3(0.55, 0, 0.42)
	var e := -n.basis.z
	istuja(Vector2(p.x, p.z), Vector2(e.x, e.z), n.position.y + 0.57 - float(maa.call(p.x, p.z)), false)
	_istuin["lattia"] = n.position.y + 0.145


# --- Pallot pellolla --------------------------------------------------------------------------------------------------

## Merkit paikkoihin [[Vector2, numero], ...]: risu, kuitunauha ja pallo.
func merkit(lista: Array) -> void:
	for l: Array in lista:
		var n := Node3D.new()
		n.name = "Merkki%d" % l[1]
		add_child(n)
		n.position = _p3(l[0])
		_rng.seed = 40 + int(l[1])
		n.rotation.y = _rng.randf() * TAU
		var kallo := Vector3(_rng.randf_range(-0.07, 0.07), 1.42, _rng.randf_range(-0.07, 0.07))
		B.tube(n, Vector3(0, -0.1, 0), kallo, 0.011, Color(0.42, 0.31, 0.21))
		B.tube(n, kallo * 0.62, kallo * 0.62 + Vector3(0.12, 0.16, 0.03), 0.006, Color(0.42, 0.31, 0.21))
		var na := Node3D.new()
		na.name = "Nauha"
		n.add_child(na)
		na.position = kallo * 0.93
		B.mesh(na, B.cyl(0.02, 0.02, 0.05, 8), Vector3.ZERO, NAUHA)
		for k in 2:
			var h := B.mesh(na, B.boxm(Vector3(0.34 - 0.07 * k, 0.045, 0.003)), Vector3(0.17 - 0.03 * k, -0.03 - 0.03 * k, 0.012 * k), NAUHA.lightened(0.08 * k), Vector3(0, 14.0 * k, -13.0 - 11.0 * k))
			h.name = "Hanta%d" % k
		var p := Mallit.pallo(1.0)
		p.name = "Pallo"
		p.scale = Vector3.ONE * 1.7
		p.position = Vector3(0.16, 0.05, 0.05)
		n.add_child(p)
		pallot.append([n, l[1]])


## Lähin merkki etäisyyden r sisällä: [solmu, numero] tai [].
func lahin_pallo(p: Vector3, r: float) -> Array:
	var paras: Array = []
	for e: Array in pallot:
		var d := Vector2(e[0].position.x - p.x, e[0].position.z - p.z).length()
		if d < r:
			r = d
			paras = e
	return paras


func ota_pallo(e: Array) -> void:
	pallot.erase(e)
	(e[0] as Node3D).queue_free()


# --- Joka ruutu -------------------------------------------------------------------------------------------------------

func sano(kuka: String, teksti: String) -> void:
	for a: Array in [["Joni", _k_joni], ["Esa", _k_esa]]:
		if a[1] != null and is_instance_valid(a[1]):
			(a[1] as Label3D).text = teksti if a[0] == kuka else ""
	_kupla_t = maxf(3.0, 1.2 + teksti.length() * 0.06)


## Keskusteluikkuna sulkee kuplat tyhjällä tekstillä (main.gd _talk_open).
func say(teksti: String, _s := 0.0) -> void:
	sano("Joni", teksti)


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for e: Array in pallot:
		var na: Node3D = e[0].get_node("Nauha")
		na.rotation.y = sin(t * 1.3 + float(e[1])) * 0.35
		na.rotation.z = sin(t * 3.7 + float(e[1]) * 1.7) * 0.12
	if esa != null and not _istuin.is_empty() and _istuin.vaihe < 2:
		_sovita_istuja()
	if hiljaa.is_valid():
		quiet = hiljaa.call()
	if target == null or not is_instance_valid(target):
		return
	var p := to_local(target.global_position)
	if _lyo != null and p.distance_to(_lyo_p) < NAKYY:
		_lyonti(delta)
	if _kupla_t > 0.0:
		_kupla_t -= delta
		if _kupla_t <= 0.0 or quiet:
			sano("", "")
			_kupla_t = 0.0
			_tauko = _rng.randf_range(6.0, 11.0)
		return
	if quiet:
		return
	_tauko -= delta
	if _tauko > 0.0:
		return
	if joni != null and not jutut_joni.is_empty() and p.distance_to(joni.position) < KUPLA_M and _t > 4.0 and _t < 6.5:
		sano("Joni", jutut_joni[_rng.randi() % jutut_joni.size()])
	elif esa != null and not jutut_esa.is_empty() and p.distance_to(_istuin.p) < KUPLA_M:
		sano("Esa", jutut_esa[_rng.randi() % jutut_esa.size()])
