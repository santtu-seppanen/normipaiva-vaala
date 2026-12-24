extends Node3D
## Tanssistudio (docs/tanssi.md, docs/kehitys.md): Titty Twisterin lavaesitys ilman baaria. Tiffany (STRIPPARI_LOOK)
## käärmeen kanssa lavalla tangon edessä, koreografia (kaarmetanssi.gd, tanssikeho.gd, tanssiliikkeet.gd) omalla
## kellollaan. Kuvat tasavälein (koontikuvaksi Pythonilla) ja mittaukset joka ruudusta:
##   STUDIO nykiminen: ranteen kiihtyvyyden huiput (m/s²; tanssissa yli NYKAYS = nykäys, TESTI VIKA),
##   STUDIO nivelrajat: nivelrajan rajaukset ruuduissa (Nivelet, character.nivel_korjaukset; NIVEL_LOKI=1 luut),
##   STUDIO läpimenot: kehon omien läpimenojen korjaukset (Lapimenot), STUDIO jalat: jalkapohjan liukuma lattiassa.
## Ajo: tools/testit/aja.sh --kiintea tscn tools/testit/tanssi_studio.tscn [--alku=0] [--loppu=50] [--vali=0.5]
##   [--kulma=edesta|sivulta|34|takaa] [--riisu=<s>] [--video] (videona: aja.sh --video tscn ..., kamera kiertää)
##   [--ohjelma=kabinetti] (kabinetin tanssivaihe kabinetti_show.gd ohjelma_kabinetti ilman käärmettä, oma tahti 76/min)
## Ilman --riisu riisuminen ei ala (koreografia koko ajan); --riisu=s aloittaa sen s sekunnin kohdalla.

const Looks := preload("res://scripts/looks.gd")
const Kaarmetanssi := preload("res://scripts/kaarmetanssi.gd")
const Baari := preload("res://scripts/kajaani_baari_interior.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const Nivelet := preload("res://scripts/nivelet.gd")
const Lapimenot := preload("res://scripts/lapimenot.gd")
const KabinettiShow := preload("res://scripts/kabinetti_show.gd")
const NYKAYS := 45.0  # m/s²: ranteen kiihtyvyys, jonka ylittävä hetki on nykäys (tanssi on pehmeää)

var out := "user://tanssi_studio"
var alku := 0.0
var loppu := 50.0
var vali := 0.5
var kulma := "edesta"
var riisu := -1.0
var video := false
var ohjelma := ""  # "kabinetti": kabinetti_show.gd ohjelma_kabinetti ilman käärmettä (kädet vapaina)
var cam: Camera3D
var ch: Node3D
var kt: Node
var viat := 0
# Mittaukset joka ruudusta (_process; kuvan otto odottaa ruutuja, joten mittaus ei saa olla kuvasilmukassa).
var _mittaa := false
var _edell := {}  # lr -> [p_ennen, p_nyt]
var _nykays := []  # [t, lr, a]
var _kiihtyvyys := 0.0
var _tuki_ennen := {}
var _tuki_liuku := 0.0  # m/s: tankokävelyn tukijalan suurin liike
var _nivel := 0
var _lapi := 0
var _ruudut := 0
var _liu := 0.0
var _liu_t := 0.0
var _jalka_ennen := {}
var _kohdat := {}
var _t_ennen := -1.0
var _ylitykset := 0  # NIVEL_LOKI: nivelrajojen todelliset ylitykset (ei saranan kohdistusta)
var _liikkeittain := {}  # liike -> [ruutuja, nivelrajauksia, läpimenokorjauksia, nykäyksiä, suurin kiihtyvyys]


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
		elif a.begins_with("--alku="):
			alku = float(a.substr(7))
		elif a.begins_with("--loppu="):
			loppu = float(a.substr(8))
		elif a.begins_with("--vali="):
			vali = float(a.substr(7))
		elif a.begins_with("--kulma="):
			kulma = a.substr(8)
		elif a.begins_with("--riisu="):
			riisu = float(a.substr(8))
		elif a == "--video":
			video = true
		elif a.begins_with("--ohjelma="):
			ohjelma = a.substr(10)
	video = video or OS.has_feature("movie") or OS.get_cmdline_args().has("--write-movie")
	DirAccess.make_dir_recursive_absolute(out)
	_lavastus()
	ch = Looks.make(self, Baari.STRIPPARI_LOOK)
	ch.position = Vector3.ZERO
	if OS.has_environment("STUDIO_LAPIMITTA"):
		ch.lapimenot = false
	kt = Kaarmetanssi.new()
	kt.setup(ch)
	kt.land_target = Vector3(0.25, 0.0, -1.1)
	kt.strip_at = riisu if riisu >= 0.0 else 1.0e9
	kt.tanko = Vector3(-0.03, 0.0, 0.58)  # tangon juuri (kuten lavalla: tanssijan takana)
	if ohjelma == "kabinetti":
		kt.koreo = KabinettiShow.ohjelma_kabinetti()
		kt.snake.visible = false
	cam = Camera3D.new()
	cam.fov = 38.0
	cam.near = 0.02
	add_child(cam)
	cam.current = true
	_aja.call_deferred()


func _lavastus() -> void:
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.06, 0.03, 0.06)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.75, 0.6, 0.7)
	we.environment.ambient_light_energy = 0.55
	we.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(we)
	var lava := MeshInstance3D.new()
	lava.mesh = BoxMesh.new()
	(lava.mesh as BoxMesh).size = Vector3(4.0, 0.4, 3.0)
	lava.position = Vector3(0, -0.2, 0.3)
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(0.18, 0.1, 0.08)
	lm.roughness = 0.35
	lava.material_override = lm
	add_child(lava)
	var verho := MeshInstance3D.new()
	verho.mesh = BoxMesh.new()
	(verho.mesh as BoxMesh).size = Vector3(4.0, 3.2, 0.05)
	verho.position = Vector3(0, 1.4, 1.6)
	var vm := StandardMaterial3D.new()
	vm.albedo_color = Color(0.45, 0.04, 0.08)
	verho.material_override = vm
	add_child(verho)
	var tanko := MeshInstance3D.new()
	tanko.mesh = CylinderMesh.new()
	(tanko.mesh as CylinderMesh).top_radius = 0.025
	(tanko.mesh as CylinderMesh).bottom_radius = 0.025
	(tanko.mesh as CylinderMesh).height = 2.8
	tanko.position = Vector3(-0.03, 1.4, 0.58)
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(0.85, 0.85, 0.88)
	tm.metallic = 1.0
	tm.roughness = 0.2
	tanko.material_override = tm
	add_child(tanko)
	for l: Array in [[Vector3(-1.2, 3.0, -2.2), Color(1.0, 0.75, 0.85), 2.2, true], [Vector3(1.6, 2.6, -1.4), Color(0.7, 0.6, 1.0), 1.4, false],
		[Vector3(0.0, 3.0, 1.4), Color(1.0, 0.4, 0.7), 1.6, false]]:
		var sp := SpotLight3D.new()
		sp.light_color = l[1]
		sp.light_energy = l[2]
		sp.shadow_enabled = l[3]
		sp.spot_range = 8.0
		sp.spot_angle = 35.0
		add_child(sp)
		sp.look_at_from_position(l[0], Vector3(0, 1.0, 0), Vector3.UP)


func _kamera(t: float) -> void:
	var kohde := Vector3(0, 0.95, 0)
	var suunta := Vector3(0.15, 0.0, -1.0)
	match kulma:
		"sivulta":
			suunta = Vector3(1.0, 0.0, -0.1)
		"34":
			suunta = Vector3(0.8, 0.0, -0.8)
		"takaa":
			suunta = Vector3(0.2, 0.0, 1.0)
	if video:
		var u := t * 0.05
		suunta = Vector3(sin(0.6 * sin(u * TAU)), 0.0, -cos(0.6 * sin(u * TAU)))
	cam.look_at_from_position(kohde + suunta.normalized() * 3.6 + Vector3.UP * 0.25, kohde, Vector3.UP)


func _aja() -> void:
	for i in 10:
		await get_tree().process_frame
	if not video:
		RenderingServer.render_loop_enabled = false
		get_viewport().disable_3d = true
	var seur := alku
	_mittaa = true
	while kt._t < loppu:
		await get_tree().process_frame
		var t: float = kt._t
		_kamera(t)
		if t >= seur:  # videossakin (aja.sh tarkistaa kuvat)
			var kk: Array = kt.koreo_kohta()
			var nimi := "%s/kuva_%06.2f.png" % [out, seur]
			_mittaa = false  # kuvan ruudut eivät ole tavallisia (piirto päälle): mittaus tauolle
			await Ruutu.kuva(self, nimi)
			_mittaa = true
			_edell.clear()
			_jalka_ennen.clear()
			var rps := "-"
			if ch.get("tupsut") != null and ch.tupsut != null and kt.tassel_mode() >= 0:
				var st: Dictionary = ch.tupsut.stats(1.5)
				rps = "%.2f / %.2f" % [st.rps[0], st.rps[1]]
			print("STUDIO kuva %.2f s: %s isku %.1f, strip %.2f, tupsut %d (%s kierr/s)" % [seur, kk[0], kk[1], kt.stripping(),
				kt.tassel_mode(), rps])
			seur += vali
	_mittaa = false
	var ruudut := _ruudut
	var nykays := _nykays
	var kiihtyvyys := _kiihtyvyys
	var nivel := _nivel
	var lapi := _lapi
	var liu := _liu
	var kohdat := _kohdat
	print("STUDIO ruutuja %d, liikkeet %s" % [ruudut, kohdat.keys()])
	print("STUDIO nykiminen: suurin ranteen kiihtyvyys %.1f m/s², nykäyksiä %d (yli %.0f)" % [kiihtyvyys, nykays.size(), NYKAYS])
	print("STUDIO tankokävely: tukijalan suurin liike %.3f m/s" % _tuki_liuku)
	var suurimmat: Array = nykays.duplicate()
	suurimmat.sort_custom(func(x: Array, y: Array) -> bool: return float(x[2]) > float(y[2]))
	for n: Array in suurimmat.slice(0, 12):  # 12 suurinta
		print("STUDIO nykäys %.2f s %s %.1f m/s²" % n)
	if Nivelet.loki:
		print("STUDIO nivelrajat: ylityksiä %d ruudussa %d (NIVELRAJA-rivit)" % [_ylitykset, ruudut])
	else:
		print("STUDIO nivelrajat: korjauksia %d ruudussa %d (sisältää saranan kohdistuksen; ylitykset: NIVEL_LOKI=1)" % [nivel, ruudut])
	print("STUDIO läpimenot: korjauksia %d" % lapi)
	for n: String in _liikkeittain:
		var lt: Array = _liikkeittain[n]
		print("STUDIO liike %-14s ruutuja %4d, nivelrajauksia %4d, läpimenoja %4d, nykäyksiä %3d, suurin %.0f m/s²" % [n, lt[0], lt[1], lt[2], lt[3], lt[4]])
	print("STUDIO jalat: suurin liukuma lattiassa %.2f m/s (%.2f s)" % [liu, _liu_t])
	if nykays.size() > 0:
		print("TESTI VIKA tanssi_studio: ranteet nykivät (%d ruutua yli %.0f m/s²)" % [nykays.size(), NYKAYS])
	get_tree().quit()


func _process(_delta: float) -> void:
	if not _mittaa or kt == null:
		return
	var t: float = kt._t
	if t == _t_ennen:
		return
	var dt := t - _t_ennen if _t_ennen >= 0.0 else 1.0 / 60.0
	_t_ennen = t
	_ruudut += 1
	_nivel += int(ch.get("nivel_korjaukset"))
	_lapi += int(ch.get("lapimeno_korjaukset"))
	var kk: Array = kt.koreo_kohta()
	_kohdat[kk[0]] = true
	if Nivelet.loki:
		_ylitykset += Nivelet._logged.size()  # edellisen ruudun todelliset ylitykset (NIVELRAJA-rivit)
		Nivelet._logged.clear()  # joka ruudun rajaukset (STUDIOT-rivi kertoo ajan)
		print("STUDIOT %.3f %s %.2f lapi %d" % [t, kk[0], kk[1], int(ch.get("lapimeno_korjaukset"))])
	if OS.has_environment("STUDIO_JALJITA"):  # "t0,t1": vasemman käden kohde ja asento ruuduittain
		var vv := OS.get_environment("STUDIO_JALJITA").split(",")
		if t >= float(vv[0]) and t <= float(vv[1]):
			var jk := OS.get_environment("STUDIO_KASI") if OS.has_environment("STUDIO_KASI") else "_l"
			var ko: Array = kt.keho.kohde(jk)
			var a: Dictionary = kt._koreo_viim
			print("JALJ %.3f %s %.2f kl %s abs %.2f p %s napa %s hand %s elbow %s niv %d lapi %d" % [t, kk[0], kk[1],
				a.get("kl", Vector3.ZERO), float(a.get("kl_abs", 0.0)), ko[0], ko[1], ch.bone_position("hand" + jk),
				ch.bone_position("lowerarm" + jk), int(ch.get("nivel_korjaukset")), int(ch.get("lapimeno_korjaukset"))])
			print("JALJ maailma %.3f hand %s rot %.3f" % [t, ch.global_transform * ch.bone_position("hand" + jk), ch.rotation.y])
			var rv: Dictionary = kt._r_viim
			if not rv.is_empty():
				print("JALJ riisu %.3f s %.3f rt %s rpole %s lt %s" % [t, kt.stripping(), rv.get("rt"), rv.get("rpole"), rv.get("lt")])
			var xx: Dictionary = kt.keho._x
			print("JALJ jouset %.3f olka %s rinta %s kl %s abs %s kl_p %s" % [t, ch.bone_position("upperarm_l"),
				kt.keho.rinta().get_euler(), xx.get("kl", [0])[0], xx.get("kl_abs", [0])[0], xx.get("kl_p", [0])[0]])
			if OS.has_environment("STUDIO_LAPIMITTA"):  # läpimenot ilman korjausta (ch.lapimenot = false)
				print("JALJ lapi %s" % [Lapimenot.mittaa(ch)])
	if not _liikkeittain.has(kk[0]):
		_liikkeittain[kk[0]] = [0, 0, 0, 0, 0.0]
	var lt: Array = _liikkeittain[kk[0]]
	lt[0] += 1
	lt[1] += int(ch.get("nivel_korjaukset"))
	lt[2] += int(ch.get("lapimeno_korjaukset"))
	for lr: String in ["_l", "_r"]:
		var p: Vector3 = ch.global_transform * ch.bone_position("hand" + lr)
		if _edell.has(lr) and (_edell[lr] as Array).size() == 1:
			_edell[lr] = [_edell[lr][0], p]  # toinen näyte kuvan jälkeen: kiihtyvyys vasta kolmannesta
		elif _edell.has(lr) and t > 1.0:
			var e: Array = _edell[lr]
			var acc := ((p - 2.0 * (e[1] as Vector3) + (e[0] as Vector3)) / (dt * dt)).length()
			_kiihtyvyys = maxf(_kiihtyvyys, acc)
			lt[4] = maxf(lt[4], acc)
			if acc > NYKAYS:
				lt[3] += 1
				_nykays.append([t, lr + " " + str(kk[0]), acc])
			_edell[lr] = [e[1], p]
		else:
			_edell[lr] = [p]
		# Tankokävelyn tukijalka (kaarmetanssi.gd kav_tuki) pysyy maailmassa paikallaan.
		var fw: Vector3 = ch.global_transform * ch.bone_position("ball" + lr) if ch.skeleton.find_bone("ball" + lr) >= 0 else ch.global_transform * ch.bone_position("foot" + lr)
		if bool(kt.kav_tuki.get(lr, false)) and _tuki_ennen.has(lr):
			_tuki_liuku = maxf(_tuki_liuku, fw.distance_to(_tuki_ennen[lr]) / dt)
		if bool(kt.kav_tuki.get(lr, false)):
			_tuki_ennen[lr] = fw
		else:
			_tuki_ennen.erase(lr)
		# Jalkapohja lattiassa (nilkka alle 10 cm): ei saa liukua.
		var f: Vector3 = ch.global_transform * ch.bone_position("foot" + lr)
		if _jalka_ennen.has(lr) and f.y < 0.1 and (_jalka_ennen[lr] as Vector3).y < 0.1 and t > 1.0:
			var v := Vector2(f.x - _jalka_ennen[lr].x, f.z - _jalka_ennen[lr].z).length() / dt
			if v > _liu:
				_liu = v
				_liu_t = t
		_jalka_ennen[lr] = f
