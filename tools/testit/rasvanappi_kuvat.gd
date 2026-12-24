extends Node
## Rasvanappi-minipelin vaiheet kuvina: koputus, luukku auki, vastaukset (pelko, hyväksyntä, ovi aukeaa), esittely,
## pimeä halli (myös valot päällä tarkistusta varten), tökkäys, nimivalikko, nuolu ja loppu; lopuksi väärä salasana
## (viha ja luukun paukahdus). Ovikohtaus on 3D:nä: makasiini rakennetaan tähän yöhön (makasiini.gd).
## godot --path . --resolution 1280x720 tools/testit/rasvanappi_kuvat.tscn -- <kansio> [--ovi]
## --ovi: vain ovikohtaus (kuvat 01–04b) ja portsarin kasvot (ilmeet.gd: suu liikkuu luukun kuplasta, ilme seuraa
## katsetta); lopettaa ennen kuin ovi aukeaa. PORTSARI-rivit, TESTI VIKA -rivi = testi epäonnistuu.

const Game := preload("res://scripts/rasvanappi_game.gd")
const Makasiini := preload("res://scripts/makasiini.gd")
const B := preload("res://scripts/build.gd")

var out := "user://rasvanappi"
var g: CanvasLayer
var door: Node3D
var moon: DirectionalLight3D
var vain_ovi := false
var _dbg: Camera3D  # --ovi: sivukamera oven takana (portsarin asento luukkuun nähden)
var _dbg_valo: OmniLight3D


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	vain_ovi = "--ovi" in args
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false  # piirretään vain kuvat (ruutu.gd): ajo kestää muuten yli vartin
	get_viewport().disable_3d = true
	_build_night()
	g = Game.new()
	g.door = door
	g.sun = moon
	add_child(g)
	_run.call_deferred()


## Kesäyö: hämärä taivas, kuunvalo, sorapiha ja makasiini (takaovi -X-päädyssä).
func _build_night() -> void:
	var w := Node3D.new()
	add_child(w)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.08, 0.1, 0.16)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.36, 0.5)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	w.add_child(we)
	moon = DirectionalLight3D.new()
	moon.light_color = Color(0.6, 0.68, 0.9)
	moon.light_energy = 0.35
	moon.shadow_enabled = true
	moon.rotation = Vector3(deg_to_rad(-35), deg_to_rad(-120), 0)
	w.add_child(moon)
	B.box(w, Vector3(60, 0.2, 60), Vector3(0, -0.1, 0), Color(0.3, 0.28, 0.25), false)
	var root := Node3D.new()
	w.add_child(root)
	Makasiini.build(root)
	door = root.get_node("Takaovi")


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join(name + ".png"))
	print("KUVA ", name, " tila ", g._mode if is_instance_valid(g) else "valmis", " a ", g._t - g._answer_t if is_instance_valid(g) else -1.0)


## Portsarin kasvot vaiheessa: onko kasvot, puhuuko (tai puhui juuri) ja ilmeen kanavat.
func _portsari(vaihe: String, kanava: String, raja: float) -> void:
	var bil: Node = g._bouncer.get("ilmeet") if is_instance_valid(g._bouncer) else null
	if bil == null:
		print("TESTI VIKA rasvanappi: portsarilla ei ole kasvoja (", vaihe, ")")
		return
	print("PORTSARI %s: kupla '%s', sanoi '%s', puhe_t %.2f, suu %.2f, %s %.2f" % [vaihe, g._bubble, bil._sanottu, bil.puhe_t,
		bil.arvo("suu_auki"), kanava, bil.arvo(kanava)])
	if String(bil._kupla) != g._bubble:
		print("TESTI VIKA rasvanappi: luukun kupla ei mene portsarin kasvoille (", vaihe, ")")
	if vaihe.begins_with("poliisi") and bil.puhe_t <= 0.0:
		print("TESTI VIKA rasvanappi: portsarin suu ei liiku vastauksen aikana")
	if bil.arvo(kanava) < raja:
		print("TESTI VIKA rasvanappi: portsarin ilme ei seuraa katsetta (%s: %s %.2f < %.2f)" % [vaihe, kanava, bil.arvo(kanava), raja])


## Esittelyrivi (V-558): jokaisen suu liikkuu oman kuplan aikana (3,5 s:n kierros, kuplat vuorotellen).
func _esittelyn_suut() -> void:
	var auki: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
	g._t = maxf(g._t, 10.6)  # Raimolla vuorossa "Ennen vanhaan…"; muut repliikit ovat äänitehosteita (*niisk*), joissa suu ei liiku
	var t0: float = g._t
	var kuvattu := false
	while g._t - t0 < 4.5:
		await get_tree().process_frame
		for i in 5:
			var ilm: Node = g._hall.crawlers[i].ch.get("ilmeet")
			if ilm != null:
				auki[i] = maxf(auki[i], ilm.arvo("suu_auki"))
		if not kuvattu and auki.max() > 0.25:
			kuvattu = true
			await _shot("05b_esittely_puhe")
	print("ESITTELY suut auki enintään %s" % [auki])
	for i in 5:
		if auki[i] < 0.15:
			print("TESTI VIKA esittelyrivin hahmon %d suu ei liiku (%.2f)" % [i, auki[i]])


## --ovi: sivukuva oven takaa (oven tason z = 0, portsari -Z:n puolella) ja pään paikka luukkuun nähden. near leikkaa
## komeron sivuseinän pois kameran edestä.
func _sivu(nimi: String) -> void:
	if not vain_ovi or not is_instance_valid(g._bouncer):
		return
	var hy: float = g.Makasiini.HATCH_Y
	if _dbg == null:
		_dbg = Camera3D.new()
		_dbg.fov = 38.0
		_dbg.near = 0.8
		g._rig.add_child(_dbg)
		_dbg.position = Vector3(1.3, hy - 0.12, -0.12)
		_dbg.look_at(g._rig.to_global(Vector3(0, hy - 0.12, -0.12)), Vector3.UP)
		_dbg_valo = OmniLight3D.new()
		_dbg_valo.omni_range = 4.0
		_dbg_valo.light_energy = 1.6
		_dbg.add_child(_dbg_valo)
	var b: Node3D = g._bouncer
	var paa: Vector3 = g._rig.to_local(b.to_global(b.bone_position("Head")))
	var ylos: Vector3 = b.bone_delta("Head") * Vector3.UP
	var kasvo: Vector3 = g._rig.to_local(b.to_global(b.bone_position("Head") + b.bone_delta("Head") * g._face_off))
	var kallistus := rad_to_deg(atan2(-ylos.z, ylos.y))
	print("PORTSARI asento %s: katse %s, Head-luu ovessa %s, kasvojen kohta %s (luukun keskikohta y %.2f, aukko ±%.3f), pään kallistus eteen %.0f°, jalat lattiasta %.3f m" % [
		nimi, g._eyes, paa, kasvo, hy, g.Makasiini.HATCH.y / 2.0, kallistus, b.position.y - g._bouncer_y])
	if absf(kasvo.y - hy) > 0.02:
		print("TESTI VIKA rasvanappi: portsarin kasvot eivät ole luukun kohdalla (%s: %.3f m keskikohdasta)" % [nimi, kasvo.y - hy])
	if kallistus > 14.0 or kallistus < -10.0:
		print("TESTI VIKA rasvanappi: portsarin pää on kallellaan (%s: %.0f° eteen), kasvot eivät näy luukusta" % [nimi, kallistus])
	if kasvo.z > -0.005:
		print("TESTI VIKA rasvanappi: portsarin kasvot tulevat oven tason läpi (%s: z %.3f)" % [nimi, kasvo.z])
	var peli: Camera3D = g._cam
	_dbg_valo.visible = true
	_dbg.current = true
	await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join(nimi + "_sivu.png"))
	_dbg_valo.visible = false
	peli.current = true
	await get_tree().process_frame


func _run() -> void:
	await _wait(0.5)
	await _shot("01_koputus")
	await _wait(2.4)
	_portsari("luukku", "kulmat_alas", 0.0)
	await _shot("02_luukku")
	await _sivu("02_luukku")
	g._sel = g._opts.find(2)
	g._answer()
	await _wait(0.6)
	_portsari("poliisi (pelko)", "kulmat_ylos", 0.3)
	await _shot("03_poliisi")
	await _sivu("03_poliisi")
	if vain_ovi:  # väärä salasana: vihainen tuijotus
		g._answered = -1
		g._sel = g._opts.find(1)
		g._answer()
		await _wait(0.9)
		_portsari("seesam (viha)", "kulmat_alas", 0.3)
		await _shot("03b_viha")
		await _sivu("03b_viha")
	# Uusi yritys oikealla salasanalla.
	g._answered = -1
	g._eyes = "epaily"
	g._sel = g._opts.find(0)
	g._answer()
	await _wait(1.0)
	_portsari("oikein (ok)", "hymy", 0.3)
	await _shot("04_oikein")
	await _sivu("04_oikein")
	await _wait(1.3)
	await _shot("04b_luukku_kiinni")
	if vain_ovi:
		print("OVI valmis")
		get_tree().quit()
		return
	await _wait(1.0)
	await _shot("04c_ovi_aukeaa")
	await _wait(0.9)
	await _shot("04d_ovi_auki")
	await _wait(1.8)
	await _shot("05_esittely")
	await _esittelyn_suut()
	g._lights_out()
	await _wait(0.15)
	await _shot("06_naks")
	await _wait(1.6)
	await _shot("07_pimea")
	# Valot päälle tarkistusta varten.
	g.set_process(false)
	g._hall.set_lit(1.0)
	await get_tree().process_frame
	await _shot("08_valot")
	g.set_process(true)
	# Pelaaja jonkun taakse.
	var n: Dictionary = g.npcs[1]
	n.pos = Vector2(5.5, 3.5)
	n.ang = 0.0
	n.goal = 0.0
	g.me.pos = Vector2(4.75, 3.5)
	g.me.ang = 0.0
	n.pause_t = 5.0
	n.turn_t = 5.0
	await _wait(0.2)
	await _shot("09_takana")
	# V: oma näkymä (FPS) jonkun takana pimeässä ja valoissa; W kontaa katsesuuntaan, V takaisin ylhäältä.
	var ev := InputEventAction.new()
	ev.action = "camera"
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().process_frame
	await get_tree().process_frame
	var up := InputEventAction.new()
	up.action = "camera"
	Input.parse_input_event(up)
	await _wait(0.2)
	print("RASVA fps %s, kamera nykyinen %s" % [g._hall.fps, g._hall.fps_cam.current])
	if not g._hall.fps or not g._hall.fps_cam.current:
		print("TESTI VIKA V ei vaihtanut omaan näkymään")
	await _shot("09b_fps_pimea")
	g.set_process(false)
	g._hall.set_lit(1.0)
	await get_tree().process_frame
	await _shot("09c_fps_valot")
	g.set_process(true)
	var p0: Vector2 = g.me.pos
	Input.action_press("forward")
	await _wait(0.4)
	Input.action_release("forward")
	var liike: Vector2 = g.me.pos - p0
	print("RASVA fps W: liike %s, katse %s" % [liike, g._fwd(g.me.ang)])
	if liike.length() < 0.05 or liike.normalized().dot(g._fwd(g.me.ang)) < 0.9:
		print("TESTI VIKA FPS-näkymässä W ei konttaa katsesuuntaan")
	# Hiiriohjaus (asetus "hiiri ohjaa kulkusuuntaa"): hiiri lukitaan, sivuliike kääntää, pystyliike kallistaa
	# katsetta, D konttaa sivuttain oikealle.
	var old_steer: bool = Settings.values.get("mouse_steer", false)
	Settings.values["mouse_steer"] = true
	await get_tree().process_frame
	await get_tree().process_frame
	print("RASVA hiiri lukittu %s, need_mouse %s" % [g._mouse_on, CamCtl.need_mouse])
	if not g._mouse_on or not CamCtl.need_mouse:
		print("TESTI VIKA hiiriohjaus ei käynnistynyt FPS-näkymässä")
	var ang0: float = g.me.ang
	g.mouse_look(Vector2(1.2, -0.35))  # oikealle ja ylös (oikea sivu osoittaa poispäin edellä olevasta, -X)
	print("RASVA hiiri: kulma %.2f -> %.2f, kallistus %.2f" % [ang0, g.me.ang, g._hall.fps_pitch])
	if absf(angle_difference(ang0 + 1.2, g.me.ang)) > 0.01 or g._hall.fps_pitch < 0.1:
		print("TESTI VIKA hiiri ei kääntänyt tai kallistanut katsetta")
	await _wait(0.1)
	await _shot("09d_fps_hiiri")
	p0 = g.me.pos
	Input.action_press("right")
	await _wait(0.4)
	Input.action_release("right")
	liike = g.me.pos - p0
	var oikea: Vector2 = g._fwd(g.me.ang + PI / 2.0)
	print("RASVA hiiri D: liike %s, oikea %s" % [liike, oikea])
	if liike.length() < 0.03 or liike.normalized().dot(oikea) < 0.9:
		print("TESTI VIKA hiiriohjauksessa D ei konttaa sivuttain oikealle")
	Settings.values["mouse_steer"] = old_steer
	g._hall.fps_pitch = -0.16
	g._hall.set_fps(false)
	g.fps_valinta = false
	await get_tree().process_frame
	await get_tree().process_frame
	if g._mouse_on or CamCtl.need_mouse:
		print("TESTI VIKA hiiri jäi lukituksi FPS-näkymän jälkeen")
	g.me.pos = Vector2(4.75, 3.5)
	g.me.ang = 0.0
	await _wait(0.1)
	g._begin_poke(-1, 1)
	await _wait(0.3)
	await _shot("10_nimi")
	g._name_pick(3)
	await _wait(1.0)
	await _shot("11_vastaus")
	await _wait(2.3)
	await _shot("12_nuolu")
	await _wait(3.5)
	print("NAPPI ", g.nappi, " tila ", g._mode, " tökkäykset ", g.pokes)
	await _wait(1.0)
	await _shot("13_jahti")
	# Nappi tökkää pelaajaa.
	g._new_nappi(2, -1)
	await _wait(0.5)
	if g.nappi >= 0:
		g._begin_poke(g.nappi, -1)
		await _wait(1.0)
		await _shot("14_tokattiin")
		await _wait(2.0)
		await _shot("15_nuolu2")
	await _wait(4.0)
	g._end()
	await _wait(1.5)
	await _shot("16_loppu")
	g._done(true)
	await _wait(0.3)
	# Väärä salasana: portsari suuttuu ja luukku paukahtaa kiinni.
	g = Game.new()
	g.door = door
	g.sun = moon
	add_child(g)
	await _wait(2.6)
	g._sel = g._opts.find(1)
	g._answer()
	await _wait(0.8)
	await _shot("17_viha")
	while is_instance_valid(g) and g._hatch_to > 0.0:
		await get_tree().process_frame
	await _wait(0.12)
	await _shot("18_paukahdus")
	await _wait(2.0)
	get_tree().quit()
