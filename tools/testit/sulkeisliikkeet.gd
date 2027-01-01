extends Node3D
## Sulkeisten eleet, lyhennetyt askeleet, tahtijuoksu ja aseotteet (scripts/sulkeis.gd ja sulkeis_ase.gd) numeroina ja kuvina
## kolmella vartalolla. Perusasennot ja tahtimarssi: sulkeisasennot.gd; koko osasto: sulkeisosasto.gd. Ajo:
##   AJO_KANSIO=<kansio> NIVEL_LOKI=1 tools/testit/aja.sh --kiintea tscn tools/testit/sulkeisliikkeet.tscn [--vain=hoikka] [--osat=tlspmja]
## Osat: t tervehdys ja rukousasento, l lakkiotteet, s sivuaskel ja siirtymä, p puolin askelin, m matkaan sovitettu marssi ja
## polku, j tahtijuoksu, a aseotteet. Jokaisessa liikkeessä tarkistetaan joka ruudulla, ettei polvi taivu taaksepäin.
## Kuvat: <vartalo>_<liike>_<kulma>.png.

const Looks := preload("res://scripts/looks.gd")
const Sotilas := preload("res://scripts/sotilas.gd")
const Pose := preload("res://scripts/pose.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Sulkeis := preload("res://scripts/sulkeis.gd")

const VARTALOT := {
	"hoikka": {"skin": Color(1.0, 0.86, 0.76), "hair": "Hair_Buzzed", "hair_color": Color(0.45, 0.35, 0.22), "height": 1.76, "belly": 0.2},
	"pelaaja": {"skin": Color(1.0, 0.92, 0.84), "hair": "Hair_Buzzed", "hair_color": Looks.PLAYER_HAIR, "height": 1.8, "belly": 0.75, "sag": 1.0,
		"beard": true},
	"vartija": {"skin": Color(0.93, 0.78, 0.68), "hair": "Hair_Buzzed", "hair_color": Color(0.45, 0.35, 0.22), "height": 1.8},
}
const POLVI_TAAKSE := 0.02  # polvi saa olla lonkan ja nilkan linjasta taaksepäin enintään tämän (m)

var out := "user://sulkeisliikkeet"
var cam: Camera3D
var c: Node3D
var m: RefCounted
var nimi := ""
var osat := "tlspmja"
var vain := ""
var aika := 1.0
var kello := 0.0
var vikoja := 0
var _nopeus := 1.0
var _polvi := {"arvo": INF, "tieto": ""}  # pahin polven asento liikkeen aikana
var _runko0 := {}  # aseotteissa: lantion ja pään paikka alussa
var _runko := 0.0  # ja suurin poikkeama siitä (m)
var _tuki := []  # luiston mittaus: [vaiheen alku, vaiheen loppu, pienin vasen_n]
var _tuki_w := {}
var _luisto := 0.0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	for a in args:
		if a.begins_with("--vain="):
			vain = a.substr(7)
		if a.begins_with("--osat="):
			osat = a.substr(7)
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.82, 0.84, 0.86)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.9, 0.9, 0.92)
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	for rot in [Vector3(-35, 160, 0), Vector3(-25, -30, 0)]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = rot
		sun.light_energy = 0.9
		add_child(sun)
	var maa := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	maa.mesh = pm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.62, 0.6, 0.56)
	maa.material_override = mm
	add_child(maa)
	for i in range(-20, 21):  # ruudukko maahan (0,5 m): askelten luisto näkyy kuvista
		for ax in 2:
			var v := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.01, 0.002, 30) if ax == 0 else Vector3(30, 0.002, 0.01)
			v.mesh = bm
			v.position = Vector3(i * 0.5, 0.001, 0) if ax == 0 else Vector3(0, 0.001, i * 0.5)
			var vm := StandardMaterial3D.new()
			vm.albedo_color = Color(0.45, 0.43, 0.4)
			v.material_override = vm
			add_child(v)
	cam = Camera3D.new()
	cam.near = 0.02
	add_child(cam)
	cam.current = true
	_run.call_deferred()


func _process(delta: float) -> void:
	if aika > 0.0 and m != null:
		kello += delta
		m.paivita(delta)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("OK %s %s" % [nimi, t])
	else:
		vikoja += 1
		print("TESTI VIKA %s %s" % [nimi, t])


# --- Ruudut ja mittaukset --------------------------------------------------------------------------------------------

## Yksi ruutu: polvien suunta, tukijalan luisto ja vartalon paikka mitataan joka ruudulla.
func _ruutu() -> void:
	await get_tree().process_frame
	if aika <= 0.0:
		return
	for lr: String in ["_l", "_r"]:
		var t: Vector3 = c.bone_position("thigh" + lr)
		var k: Vector3 = c.bone_position("calf" + lr)
		var a: Vector3 = c.bone_position("foot" + lr)
		var d := (a - t).normalized()
		var ero := (k - t) - d * (k - t).dot(d)
		if -ero.z < float(_polvi.arvo):
			_polvi = {"arvo": -ero.z, "tieto": "%s, tila %s" % [lr, m.tila]}
		if not _tuki.is_empty():
			var f := fposmod(float(m.vaihe) - (0.0 if lr == "_l" else 0.5), 1.0)
			var w: Vector3 = c.transform * a
			if f > float(_tuki[0]) and f < float(_tuki[1]) and m.vasen_n >= int(_tuki[2]) and m.tila in ["mars", "juoksu"]:
				if _tuki_w.has(lr):
					_luisto = maxf(_luisto, Vector2(w.x - _tuki_w[lr].x, w.z - _tuki_w[lr].z).length())
				else:
					_tuki_w[lr] = w
			else:
				_tuki_w.erase(lr)
	for b: String in _runko0:
		_runko = maxf(_runko, (c.bone_position(b) as Vector3).distance_to(_runko0[b]))


func _odota(sek: float) -> void:
	var t := kello + sek
	while kello < t:
		await _ruutu()


func _seis_asti() -> void:
	while m.liikkeessa():
		await _ruutu()


func _alkuun() -> void:
	c.position = Vector3.ZERO
	c.rotation.y = 0.0
	m.asento(true)
	await _odota(0.3)
	_polvi = {"arvo": INF, "tieto": ""}
	_luisto = 0.0
	_tuki_w = {}


func _polvet(liike: String) -> void:
	_ok(float(_polvi.arvo) > -POLVI_TAAKSE, "%s: polvet eteenpäin (pahimmillaan %.0f mm linjasta, %s)" % [liike, float(_polvi.arvo) * 1000.0, _polvi.tieto])


func _tauko(on: bool) -> void:
	if on:
		_nopeus = c.anim.speed_scale
		c.anim.speed_scale = 0.0
	else:
		c.anim.speed_scale = _nopeus
	aika = 0.0 if on else 1.0
	await get_tree().process_frame


func _shot(tiedosto: String, kohde: Vector3, suunta: Vector3, matka: float, fov := 36.0) -> void:
	cam.fov = fov
	cam.look_at_from_position(kohde + suunta.normalized() * matka, kohde, Vector3.UP if absf(suunta.normalized().y) < 0.95 else Vector3(0, 0, -1))
	await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").piirra(self)
	get_viewport().get_texture().get_image().save_png(out.path_join("%s_%s.png" % [nimi, tiedosto]))


## Kuvat edestä, molemmilta sivuilta ja ylhäältä; lahi = [[tunnus, luu, suunta, matka], ...].
func _kuvat(tunnus: String, lahi: Array = [], matka := 3.3) -> void:
	await _tauko(true)
	var b := c.global_basis.orthonormalized()
	var keski := c.global_position + Vector3(0, 0.93, 0)
	await _shot(tunnus + "_1etu", keski, b * Vector3(0, 0.05, -1), matka)
	await _shot(tunnus + "_2sivu", keski, b * Vector3(-1, 0.05, 0), matka)
	await _shot(tunnus + "_3oik", keski, b * Vector3(1, 0.05, 0), matka)
	await _shot(tunnus + "_4yla", c.global_position + Vector3(0, 0.9, 0), Vector3(0, 1, 0), matka + 0.1, 30.0)
	for l: Array in lahi:
		var p: Vector3 = c.global_transform * (c.bone_position(l[1]) as Vector3)
		await _shot(tunnus + "_lahi_" + String(l[0]), p, b * (l[2] as Vector3), float(l[3]), 30.0)
	await _tauko(false)


## Sormen kärjen paikka hahmon avaruudessa.
func _karki(sormi: String, lr: String) -> Vector3:
	var sk: Skeleton3D = c.skeleton
	var t := sk.get_bone_global_pose(sk.find_bone("%s_03%s" % [sormi, lr]))
	var leaf := sk.find_bone("%s_04_leaf%s" % [sormi, lr])
	return (c.model.transform * sk.transform) * (t * (sk.get_bone_rest(leaf).origin if leaf >= 0 else Vector3(0, 0.025, 0)))


## Pienin etäisyys pisteestä luiden pintaan (m).
func _pintaan(p: Vector3, luut: Array) -> float:
	var d := INF
	for q in Pose.limb_points(c, c, luut, 1, null, null, true):
		d = minf(d, p.distance_to(q))
	return d


# --- Ajo --------------------------------------------------------------------------------------------------------------

func _run() -> void:
	for v: String in VARTALOT:
		if vain != "" and vain != v:
			continue
		nimi = v
		c = Looks.make(self, Sotilas.look(VARTALOT[v]))
		Sotilas.dress(c, false, false)
		var s: RefCounted = Sulkeis.new(c)
		s.lakki = Sotilas.cap(c)
		m = s
		await get_tree().process_frame
		if "t" in osat:
			await _tervehdys()
		if "l" in osat:
			await _lakki()
		if "s" in osat:
			await _sivuaskel()
		if "p" in osat:
			await _puolin_askelin()
		if "m" in osat:
			await _matka()
		if "j" in osat:
			await _juoksu()
		if "a" in osat:
			await _aseotteet()
		m = null
		c.queue_free()
		await get_tree().process_frame
	print("SULKEISLIIKKEET vikoja %d" % vikoja)
	get_tree().quit()


func _tervehdys() -> void:
	await _alkuun()
	var paa0: Vector3 = c.bone_position("Head")
	m.tervehdi()
	await _odota(0.7)
	var olka: Vector3 = c.bone_position("upperarm_r")
	var kyynar: Vector3 = c.bone_position("lowerarm_r")
	var ranne: Vector3 = c.bone_position("hand_r")
	var karki := _karki("middle", "_r")
	var rako := _pintaan(karki, ["Head"])
	var nousu := rad_to_deg(asin((kyynar - olka).normalized().y))
	_ok(nousu > -25.0 and nousu < 15.0, "tervehdys: kyynärpää lähes olkapään tasalla (%.0f°)" % nousu)
	_ok(rad_to_deg((ranne - kyynar).angle_to(karki - ranne)) < 20.0, "tervehdys: käsi kyynärvarren jatkeena (%.0f°)" % rad_to_deg((ranne - kyynar).angle_to(karki - ranne)))
	_ok(rako < 0.035, "tervehdys: sormenpää ohimolla (%.0f mm pään pinnasta)" % (rako * 1000.0))
	_ok(paa0.distance_to(c.bone_position("Head")) < 0.004, "tervehdys: pää ei liiku")
	await _kuvat("tervehdys", [["etu", "Head", Vector3(0.2, 0, -1), 1.1], ["oik", "Head", Vector3(1, 0, -0.4), 1.1]])
	m.kasi_alas()
	await _odota(0.6)
	var nyrkki0: Vector3 = c.bone_position("hand_r")
	_ok(nyrkki0.y < olka.y - 0.4 and not m.ele_kesken(), "tervehdys: käsi alas asentoon")
	m.rukous()
	await _odota(1.0)
	var pb: Basis = c.bone_delta("Head")
	var silma: Vector3 = (c.bone_position("Head") as Vector3) + pb * Vector3(0, 0.1, -0.08)
	var kv: Vector3 = pb * Vector3(0, 0, -1)
	var osuu := silma.y / maxf(-kv.y, 0.01) * Vector2(kv.x, kv.z).length()
	_ok(osuu > 2.6 and osuu < 3.6, "rukous: katse maahan %.2f m silmistä (noin 3 m kengänkärjistä)" % osuu)
	await _kuvat("rukous")
	m.aamen()
	await _odota(0.8)
	_ok(absf(rad_to_deg((c.bone_delta("Head") as Basis).get_euler().x)) < 6.0, "rukous: AAMEN nostaa pään")


func _lakki() -> void:
	await _alkuun()
	var paassa: Transform3D = c.global_transform.affine_inverse() * (m.lakki as Node3D).global_transform
	# Lakin reuna on silmien yläpuolella (parrakkaalla lakki sovitettiin partaan ja peitti kasvot: reuna jäi pään luun alle).
	var reuna: float = paassa.origin.y - (c.bone_position("Head") as Vector3).y
	_ok(reuna > 0.05 and reuna < 0.12, "lakki päässä: reuna %.0f mm pään luusta" % (reuna * 1000.0))
	m.lakki_paasta()
	var vaihe := 0
	while m.lakki_kadessa() and int(m._lk.suunta) != 0:
		if int(m._lk.vaihe) != vaihe:
			await _kuvat("lakki_pois%d" % vaihe)
			vaihe = int(m._lk.vaihe)
		await _ruutu()
	await _odota(0.4)
	var lx: Transform3D = c.global_transform.affine_inverse() * (m.lakki as Node3D).global_transform
	var mk := lx.basis.get_scale().y
	var r: float = float(m._lakin_mitat().r) * mk
	var inv := lx.affine_inverse()
	_ok(rad_to_deg(lx.basis.y.normalized().angle_to(Vector3(0, 0, -1))) < 5.0, "lakki kädessä: kupu eteenpäin, aukko vartaloon päin")
	# Sormet lakin sisällä (säde pienempi kuin reunan) ja peukalo ulkopinnalla.
	var ulos := -INF
	var mitat: Dictionary = m._lakin_mitat()
	for f: String in ["index", "middle", "ring", "pinky"]:
		var q := (inv * _karki(f, "_l")) * mk
		ulos = maxf(ulos, Vector2(q.x, q.z).length() + 0.006 - m._lakin_sade(mitat.profiili, float(mitat.kork) * mk, mk, q.y))
	var pk := (inv * _karki("thumb", "_l")) * mk
	var p_rako := Vector2(pk.x, pk.z).length() - r
	_ok(ulos < 0.0, "lakki kädessä: sormet kuvun sisällä (%.0f mm)" % (ulos * 1000.0))
	_ok(p_rako > 0.0 and p_rako < 0.025, "lakki kädessä: peukalo reunan päällä (%.0f mm seinästä)" % (p_rako * 1000.0))
	# Lakki ei painu vartaloon: takareuna (aukko) vatsan pinnan edessä.
	var vatsa := INF
	for q in Pose.limb_points(c, c, ["pelvis", "spine_01", "spine_02", "spine_03"], 1, null, null, true):
		if Vector2(q.x - lx.origin.x, q.y - lx.origin.y).length() < r:
			vatsa = minf(vatsa, q.z)
	_ok(lx.origin.z < vatsa, "lakki kädessä: irti vartalosta (%.0f mm)" % ((vatsa - lx.origin.z) * 1000.0))
	await _kuvat("lakki_kadessa", [["etu", "hand_l", Vector3(0.1, 0.2, -1), 0.9], ["vas", "hand_l", Vector3(-1, 0.3, -0.3), 0.9],
		["yla", "hand_l", Vector3(0, 1, -0.05), 0.9], ["ala", "hand_l", Vector3(-0.2, -1, -0.5), 0.9]])
	m.rukous()
	await _odota(0.9)
	await _kuvat("lakki_rukous")
	m.aamen()
	await _odota(0.6)
	m.lakki_paahan()
	vaihe = 0
	while m.lakki_kadessa():
		if int(m._lk.vaihe) != vaihe:
			await _kuvat("lakki_paahan%d" % vaihe)
			vaihe = int(m._lk.vaihe)
		await _ruutu()
	await _odota(0.4)
	var lx2: Transform3D = c.global_transform.affine_inverse() * (m.lakki as Node3D).global_transform
	_ok(lx2.origin.distance_to(paassa.origin) < 0.003, "lakki takaisin päässä (%.1f mm)" % (lx2.origin.distance_to(paassa.origin) * 1000.0))
	await _kuvat("lakki_paassa")


func _sivuaskel() -> void:
	await _alkuun()
	m.sivuaskel(1)
	await _odota(0.25)
	await _kuvat("sivuaskel_kesken")
	await _seis_asti()
	_ok(c.position.x > 0.35 and c.position.x < 0.55 and absf(c.position.z) < 0.005, "sivuaskel oikealle %.0f mm" % (c.position.x * 1000.0))
	m.sivuaskel(-1)
	await _seis_asti()
	_ok(c.position.length() < 0.005, "sivuaskel takaisin (%.1f mm)" % (c.position.length() * 1000.0))
	m.siirry(Vector3(-0.3, 0, 0.12))
	await _odota(0.12)
	await _kuvat("siirtyma")
	await _seis_asti()
	_ok(c.position.distance_to(Vector3(-0.3, 0, 0.12)) < 0.005, "ojentautumisen siirtymä (%.1f mm)" % (c.position.distance_to(Vector3(-0.3, 0, 0.12)) * 1000.0))
	_polvet("sivuaskel")


func _puolin_askelin() -> void:
	await _alkuun()
	m.mars()
	m.askelkerroin = 0.5
	_tuki = [0.08, 0.5, 3]
	var kuvia := 0
	var z0 := 0.0
	var n0 := 0
	while m.vasen_n + m.oikea_n < 14:
		await _ruutu()
		if n0 == 0 and m.vasen_n == 3:
			n0 = m.vasen_n + m.oikea_n
			z0 = c.position.z
		if m.vasen_n >= 4 and kuvia < 4 and float(m.vaihe) >= kuvia * 0.25 and float(m.vaihe) < kuvia * 0.25 + 0.1:
			await _kuvat("puoliaskel%d" % kuvia)
			kuvia += 1
	var askel := (z0 - c.position.z) / float(m.vasen_n + m.oikea_n - n0)
	_ok(askel > 0.27 and askel < 0.4, "puolin askelin: askel %.0f mm" % (askel * 1000.0))
	_ok(_luisto < 0.02, "puolin askelin: tukijalan luisto %.0f mm" % (_luisto * 1000.0))
	m.askelkerroin = 1.0
	m.seis()
	await _seis_asti()
	_ok(m.tila == "asento", "puolin askelin: pysähdys asentoon")
	_polvet("puolin askelin")
	_tuki = []


func _matka() -> void:
	for matka: float in [1.2, 2.0, 3.3, 4.75]:
		await _alkuun()
		m.mars_matka(matka)
		await _seis_asti()
		_ok(absf(-c.position.z - matka) < 0.01, "marssi %.2f m: virhe %.0f mm" % [matka, (-c.position.z - matka) * 1000.0])
	await _alkuun()
	_tuki = [0.08, 0.5, 2]
	var loppu := Vector3(2.0, 0, -5.0)
	m.mars_polku(PackedVector3Array([Vector3(0, 0, -1.5), Vector3(2.0, 0, -3.0), loppu]))
	var n := 0
	while m.liikkeessa():
		await _ruutu()
		n += 1
		if n % 60 == 0 and n <= 180:
			await _kuvat("polku%d" % (n / 60), [], 4.5)
	_ok(c.position.distance_to(loppu) < 0.1, "polku: loppupiste (%.0f mm)" % (c.position.distance_to(loppu) * 1000.0))
	_ok(absf(rad_to_deg(c.rotation.y)) < 2.0, "polku: loppusuunta (%.1f°)" % rad_to_deg(c.rotation.y))
	_ok(_luisto < 0.03, "polku: tukijalan luisto %.0f mm" % (_luisto * 1000.0))
	_polvet("marssi polulla")
	_tuki = []


func _juoksu() -> void:
	await _alkuun()
	_tuki = [0.03, 0.16, 2]
	m.juoksuun()
	var t0 := kello
	var kj := 0
	var n0 := 0
	var t1 := 0.0
	var z1 := 0.0
	var iskuja := 0  # tahti mitataan iskusta iskuun, ei mittausajan loppuun (vajaa askel laskisi luvun)
	var t2 := 0.0
	var z2 := 0.0
	while kello - t0 < 4.0:
		await _ruutu()
		if kj < 3 and kello - t0 > [0.08, 0.2, 0.32][kj]:
			await _kuvat("juoksu_lahto%d" % kj)
			kj += 1
		if n0 == 0 and m.vasen_n == 2:
			n0 = m.vasen_n + m.oikea_n
			t1 = kello
			z1 = c.position.z
		if n0 > 0 and m.vasen_n + m.oikea_n - n0 > iskuja:
			iskuja = m.vasen_n + m.oikea_n - n0
			t2 = kello
			z2 = c.position.z
	var tahti := iskuja / maxf(t2 - t1, 0.001)
	_ok(tahti > 2.65 and tahti < 2.85, "tahtijuoksu: %.2f askelta/s, vauhti %.2f m/s" % [tahti, (z1 - z2) / maxf(t2 - t1, 0.001)])
	_ok(_luisto < 0.04, "tahtijuoksu: tukijalan luisto %.0f mm" % (_luisto * 1000.0))
	for i in 4:
		while not (float(m.vaihe) >= i * 0.25 and float(m.vaihe) < i * 0.25 + 0.12):
			await _ruutu()
		await _kuvat("juoksu%d" % i)
	_polvet("tahtijuoksu")
	m.kayntiin()
	while m.tila == "juoksu":
		await _ruutu()
	_ok(m.tila == "mars", "KÄYNTIIN – MARS: tahtimarssiin")
	await _odota(0.12)
	await _kuvat("kayntiin")
	await _odota(1.2)
	await _kuvat("kaynti")
	_polvet("juoksusta käyntiin")
	m.juoksuun()
	await _odota(1.6)
	_ok(m.tila == "juoksu", "marssista juoksuun")
	await _kuvat("juoksu_marssista")
	m.seis()
	while m.tila == "juoksu":
		await _ruutu()
	await _kuvat("juoksu_seis0")
	await _seis_asti()
	await _odota(0.4)
	_ok(m.tila == "asento", "OSASTO – SEIS juoksusta: asentoon")
	_polvet("juoksusta seis")
	await _kuvat("juoksu_seis1")
	_tuki = []


# --- Aseotteet --------------------------------------------------------------------------------------------------------

func _aseotteet() -> void:
	await _alkuun()
	m.ota_ase()
	await _odota(0.3)
	_lapi("olalla", 0.004)
	await _kuvat("ase_olalla", [["etu", "hand_r", Vector3(0.3, 0.1, -1), 0.9], ["taka", "spine_02", Vector3(0.35, 0.2, 1), 1.5]])
	_runko = 0.0
	for b: String in ["pelvis", "Head"]:
		_runko0[b] = c.bone_position(b)
	m.ase.eteen(true)
	await _odota(0.75)
	_ok(m.ase.tauolla(), "vaiheittain eteen: YKS pysähtyy odottamaan")
	_lapi("eteen YKS", 0.004)
	await _kuvat("ase_eteen_yks")
	m.ase.jatka()
	await _odota(0.6)
	_ok(m.ase.tila == "edessa", "eteen vienti: ase edessä")
	_lapi("edessä", 0.004)
	await _kuvat("ase_edessa", [["etu", "spine_03", Vector3(0.1, 0.1, -1), 1.4], ["vas", "hand_l", Vector3(-1, 0.4, -0.7), 0.8],
		["oik", "hand_r", Vector3(1, 0.3, -0.8), 0.8]])
	m.ase.olalle()
	await _ase_loppuun("olalle")
	_ok(m.ase.tila == "olalla", "olalle vienti: ase olalla")
	m.ase.selkaan()
	await _ase_loppuun("selkaan")
	await _odota(0.2)
	_ok(m.ase.tila == "selassa", "selkään vienti: ase selässä")
	_lapi("selässä", 0.004)
	await _kuvat("ase_selassa", [["taka", "spine_02", Vector3(0.1, 0.15, 1), 1.6], ["etu", "spine_02", Vector3(-0.1, 0.15, -1), 1.6]])
	m.ase.olalle()
	await _ase_loppuun("selasta")
	_ok(_runko < 0.012, "aseotteet: vartalo ja pää paikallaan (%.0f mm)" % (_runko * 1000.0))
	_runko0 = {}
	m.lepo()
	await _odota(0.4)
	_lapi("lepo", 0.004)
	await _kuvat("ase_lepo")
	m.asento()
	await _odota(0.4)
	m.mars()
	await _odota(1.6)
	for k in 3:
		await _odota(0.17)
		_lapi("marssi %d" % k, 0.006)
		await _kuvat("ase_marssi%d" % k)
	m.seis()
	await _seis_asti()


## Aseote loppuun: läpimenot jokaisessa avainasennossa. Väliasennoissa sallitaan 25 mm (docs/avoimet-viat.md).
func _ase_loppuun(tunnus: String) -> void:
	var ed := ""
	var i := 0
	while m.ase.kesken():
		await _ruutu()
		var nyt: String = m.ase._nyt_avain
		if nyt != ed:
			ed = nyt
			if nyt != "":
				_lapi("%s %s" % [tunnus, nyt], 0.025)
				await _kuvat("ase_%s%d" % [tunnus, i])
				i += 1


## Vartalon pisteet kiväärin osien sisällä (suurin syvyys).
func _lapi(asento: String, raja: float) -> void:
	c.refresh_pose()
	var pts := Pose.limb_points(c, c, ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "clavicle_l", "clavicle_r", "thigh_l", "thigh_r",
		"upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "Head"], 1, null, null, true)
	var kiv: Node3D = m.ase.kivaari
	var syvin := 0.0
	var kohta := Vector3.ZERO
	for mi in kiv.get_children():
		if not mi is MeshInstance3D:
			continue
		var inv: Transform3D = (kiv.transform * (mi as MeshInstance3D).transform).affine_inverse()
		var palat := Asento.palat((mi as MeshInstance3D).mesh)  # osat omina umpikappaleinaan: koko aseen laatikko olisi liian iso
		var ylos := (inv.basis * Vector3.UP).normalized()
		var bb: AABB = (mi as MeshInstance3D).mesh.get_aabb()
		for p in pts:
			var q := inv * p
			if bb.has_point(q):
				var sy := Asento.syvyys_verkossa(palat, q, ylos, 0.0)
				if sy > syvin:
					syvin = sy
					kohta = p
	_ok(syvin <= raja, "ase %s: kivääri vartalon sisällä %.0f mm%s" % [asento, syvin * 1000.0, "" if syvin == 0.0 else " kohdassa " + str(kohta.snapped(Vector3.ONE * 0.01))])
