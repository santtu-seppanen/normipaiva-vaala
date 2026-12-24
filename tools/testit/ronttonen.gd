extends Node3D
## Rönttöspeli (scripts/ronttonen_game.gd) mökin oikeassa keittiössä (scripts/mokki_interior.gd) ilman muuta maailmaa:
## keittiö ja liesi ennen peliä, sitten koko peli botin pelaamana pelin omalla kameralla, jokainen vaihe kuvattuna,
## ja kädet sivukameralla (läpimenot ja nivelrajat). Tarkistaa kulun (kolme rönttöstä, repeämä, laatu, uunin luukun
## palautus, kamera) ja hiiren oikean syötepolun (painallus Controlin kautta).
## Ajo: tools/testit/aja.sh tscn tools/testit/ronttonen.tscn [-- --osa=keittio,peli,hiiri,huono]
## Peli koko pelissä (main.gd, käyttöliittymän polku): tools/testit/aja.sh scene ronttonen.

const Interior := preload("res://scripts/mokki_interior.gd")
const Game := preload("res://scripts/ronttonen_game.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const B := preload("res://scripts/build.gd")
const Nivelet := preload("res://scripts/nivelet.gd")

var out := "user://ronttonen"
var vikoja := 0
var cam: Camera3D
var _int: Node3D
var _g: Node3D
var _huudot: Array = []
var _tulos := {}


func _ready() -> void:
	var osat := ["keittio", "peli", "hiiri", "huono"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--osa="):
			osat = Array(a.trim_prefix("--osa=").split(","))
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	seed(7)
	_env()
	_int = Interior.new()
	add_child(_int)
	cam = Camera3D.new()
	cam.fov = 60.0
	add_child(cam)
	cam.current = true
	_aja.call_deferred(osat)


func _aja(osat: Array) -> void:
	await _odota(0.3)
	for o: String in osat:
		await call("_" + o)
		await _odota(0.2)
	print("RONTTONEN %d vikaa" % vikoja)
	get_tree().quit()


## Valaistus kuten mokki_sisa_kuvat.gd (päivä, taivas, aurinko, SSAO): sisätila ilman kattoa kuten sisällä ollessa.
func _env() -> void:
	var sky := Sky.new()
	sky.sky_material = B.shader_mat("res://shaders/sky.gdshader")
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.85
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 1.8
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34, 145, 0)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)


# --- Keittiö ja liesi ----------------------------------------------------------------------------------------------

func _keittio() -> void:
	var l: Vector3 = Interior.LEIVONTA
	await _snap("keittio_taso", l + Vector3(0.9, 0.75, 1.5), l + Vector3(-0.5, 0.0, 0.0))
	await _snap("keittio_ylta", l + Vector3(0.0, 1.3, 0.5), l + Vector3(0.0, 0.0, -0.05))
	var u: Dictionary = _int.uuni
	_ok(not u.is_empty(), "sisätilalla ei ole uunia (uuni-sanakirja tyhjä)")
	if u.is_empty():
		return
	var s: Vector3 = u.sisus
	await _snap("liesi_kiinni", s + Vector3(0.7, 0.9, 1.5), s + Vector3(0, 0.2, 0))
	(u.luukku as Node3D).rotation.x = 1.3
	await _snap("liesi_auki", s + Vector3(0.5, 0.75, 1.3), s + Vector3(0, 0.1, 0.1))
	await _snap("liesi_sisus", s + Vector3(0.05, 0.45, 1.0), s + Vector3(0, 0.0, 0))
	await _snap("liesi_sivu", s + Vector3(1.6, 0.3, 0.6), s + Vector3(0, 0.1, 0.3))
	(u.luukku as Node3D).rotation.x = 0.0


# --- Uuni (pikakelaus uunivaiheeseen) --------------------------------------------------------------------------------

## Uunivaihe erikseen: botti pelaa alun nopeutettuna, sitten luukun sulkeminen ja avaaminen kuvataan vaiheittain ja
## käden etäisyys kahvasta mitataan (käsi kulkee luukun mukana).
func _uuni() -> void:
	var g := _peli_alku(true)
	Engine.time_scale = 6.0
	await _kunnes(func() -> bool: return g._phase == "uuniin", 400.0)
	Engine.time_scale = 1.0
	_ok(g._phase == "uuniin", "botti ei päässyt uunivaiheeseen")
	for raja: float in [1.24, 0.9, 0.62, 0.25]:
		await _kunnes(func() -> bool: return g._phase != "uuniin" or (g._t > 1.45 and g._luukku <= raja), 8.0)
		if raja > g.LUUKKU_IRTI:
			_kasi_kahvalla(g, "sulku %.2f" % raja)
		await _kuva("u_sulku_%d" % int(raja * 100.0))
		if is_equal_approx(raja, 0.9):
			await _sivu("su_sulku", Vector3(1.3, 0.2, 1.0), Vector3(-1.2, -0.3, 0.35))
			_lapi(g, "luukun sulku")
	await _kunnes(func() -> bool: return g._phase == "uuniin" and g._luukku <= 0.0, 8.0)
	await _odota(0.3)
	await _kuva("u_kiinni")
	for raja: float in [0.42, 0.8, 1.2]:
		await _kunnes(func() -> bool: return g._phase == "uunista" and g._luukku >= raja and g._himmennys < 0.3, 12.0)
		_kasi_kahvalla(g, "avaus %.2f" % raja)
		await _kuva("u_avaus_%d" % int(raja * 100.0))
	await _odota(0.5)
	await _kuva("u_auki")
	g.queue_free()
	await _odota(0.2)
	(_int.uuni.luukku as Node3D).rotation.x = 0.0
	CamCtl.free_mouse = false
	cam.current = true


## Ranteen etäisyys pelin sille asettamasta paikasta (IK ja nivelrajat): yli 25 mm = käsi ei ole siellä, missä pelin
## mukaan on (työkalun kärki, ote tai kämmen sivussa kohteesta).
func _kasivirhe(g: Node3D, nimi: String) -> void:
	if not is_instance_valid(g._ch):
		return
	for lr: String in ["_l", "_r"]:
		if not g._kasi.has(lr):
			continue
		var ranne: Vector3 = g._ch.to_global(g._ch.bone_position("hand" + lr))
		var e := ranne.distance_to(g.to_global(g._ik_kohde.get(lr, (g._kasi[lr] as Transform3D).origin) as Vector3))
		if e > 0.012:
			print("RONTTONEN käsivirhe %s %s: %.0f mm" % [nimi, lr, e * 1000.0])
		_ok(e < 0.025, "%s: käsi%s %.0f mm sivussa paikastaan" % [nimi, lr, e * 1000.0])


## Oikean kämmenen etäisyys luukun kahvasta (luun paikasta arvioitu kämmenen keskikohta).
func _kasi_kahvalla(g: Node3D, nimi: String) -> void:
	var u: Dictionary = _int.uuni
	var kahva: Vector3 = (u.luukku as Node3D).to_global((u.kahva as Vector3) + Vector3(g.KAHVA_X, 0, 0))  # otekohta: oikean olkapään edessä
	var kasi: Vector3 = g._ch.to_global(g._ch.bone_position("hand_r"))
	var tav: Vector3 = g.to_global((g._tav["_r"].xf as Transform3D).origin)
	var pehm: Vector3 = g.to_global((g._kasi["_r"] as Transform3D).origin)
	print("RONTTONEN uuni %s: ranne-kahva %.3f m, ranne-tavoite %.3f, pehmennetty-tavoite %.3f, nojaus %s" % [nimi, kasi.distance_to(kahva),
		kasi.distance_to(tav), pehm.distance_to(tav), g._nojaus])
	_ok(kasi.distance_to(kahva) < 0.125, "uuni %s: käsi %.2f m kahvasta" % [nimi, kasi.distance_to(kahva)])


# --- Peli ----------------------------------------------------------------------------------------------------------

func _peli_alku(botti: bool, virhe := 0.0) -> Node3D:
	var g: Node3D = Game.new()
	g.position = Interior.LEIVONTA
	g.uuni = _int.uuni
	g.autopilot = botti
	g.autopilot_virhe = virhe
	g.huutelijat = [{"nimi": "Santtu", "paikka": _int.to_global(Vector3(-2.6, 1.6, 0.6)), "mista": "tuvasta"}]
	_huudot.clear()
	_tulos = {}
	g.huuto.connect(func(nimi: String, t: String) -> void: _huudot.append(nimi + ": " + t))
	g.finished.connect(func(ok: bool) -> void: _tulos = {"ok": ok, "laatu": g.laatu})
	_int.add_child(g)
	_g = g
	return g


func _peli() -> void:
	var g := _peli_alku(true)
	await _odota(0.9)
	await _kuva("p1_alku")
	await _kunnes(func() -> bool: return g._phase == "kaulinta" and g._t > 1.1, 8.0)
	await _kuva("p2_kaulinta_alku")
	await _sivu("s1_kaulinta")
	await _kunnes(func() -> bool: return g._keskisade(g._nyt) > 0.06, 20.0)
	await _kuva("p3_kaulinta_puoli")
	_raja_ruudulla(g, "kuori kaulittaessa")
	await _kunnes(func() -> bool: return g._phase == "tayte", 30.0)
	_ok(g._keskisade(g._nyt) >= g.R_OK.x and g._keskisade(g._nyt) <= g.R_OK.y + 0.003, "kuoren säde %.3f ei ole sopivalla välillä" % g._keskisade(g._nyt))
	await _odota(0.5)
	await _kuva("p4_kuori_valmis")
	await _kunnes(func() -> bool: return g._lus_tila == "kauha" and g._lus_t > 0.5, 12.0)
	await _kuva("p5_tayte_kauha")
	await _sivu("s2_tayte_kauha")
	await _kunnes(func() -> bool: return g._nokareita >= 1, 8.0)
	await _odota(0.15)
	await _kuva("p6_tayte_nokare1")
	await _kunnes(func() -> bool: return g._nokareita >= 3 and g._lus_tila == "", 14.0)
	await _odota(0.25)
	await _kuva("p7_tayte_nokareet")
	await _kunnes(func() -> bool: return g._peitto > 0.6, 30.0)
	await _kuva("p8_tayte_levitys")
	await _sivu("s3_tayte_levitys")
	await _kunnes(func() -> bool: return g._phase == "nypyt", 40.0)
	await _odota(0.55)
	await _kuva("p9_nypyt_alku")
	await _kunnes(func() -> bool: return g._rypytetty() >= 5 and g._nyppy_t < 0.08, 20.0)
	await _kuva("p10_nypyt_nipistys")
	await _sivu("s4_nypyt")
	_lapi(g, "rypytys")
	await _kunnes(func() -> bool: return g._rypytetty() >= 9, 20.0)
	await _odota(0.2)
	await _kuva("p11_nypyt_puoli")
	await _kunnes(func() -> bool: return g._phase == "siirto", 30.0)
	await _kuva("p12_nypyt_valmis")
	await _kunnes(func() -> bool: return g._t > 0.75, 5.0)
	await _kuva("p13_siirto")
	await _sivu("s5_siirto", Vector3(0.5, 0.45, 0.8), Vector3(-0.3, 0.08, 0.1))
	await _kunnes(func() -> bool: return g._nro == 1 and g._phase == "kaulinta" and g._t > 0.6, 10.0)
	await _kuva("p14_toinen_alku")
	_ok(g._valmiit.size() == 1, "ensimmäinen rönttönen ei ole pellillä")
	await _kunnes(func() -> bool: return g._nro == 2 and g._phase == "nypyt" and g._rypytetty() >= 7, 120.0)
	await _kuva("p15_kolmas_nypyt")
	await _kunnes(func() -> bool: return g._phase == "uuniin" and g._t > 1.2, 60.0)
	_ok(g._valmiit.size() == 3, "pellillä on %d rönttöstä, ei 3" % g._valmiit.size())
	await _kuva("p16_uuniin")
	await _sivu("s6_uuni", Vector3(1.5, 0.3, 1.3), Vector3(-1.2, -0.45, 0.4))
	await _kunnes(func() -> bool: return g._phase == "uuniin" and g._luukku < 0.5, 8.0)
	await _kuva("p17_luukku_kiinni")
	await _kunnes(func() -> bool: return g._phase == "uunista" and g._luukku > 1.2, 12.0)
	await _odota(0.3)
	await _kuva("p18_uunista")
	await _kunnes(func() -> bool: return g._phase == "voitelu" and g._t > 0.6 and g._himmennys < 0.05, 10.0)
	await _kuva("p19_voitelu_alku")
	_ok(absf((_int.uuni.luukku as Node3D).rotation.x) < 0.01, "uunin luukku jäi auki voiteluun")
	await _kunnes(func() -> bool: return g._voi_osuus() > 0.45, 20.0)
	await _kuva("p20_voitelu_puoli")
	await _sivu("s7_voitelu", Vector3(0.35, 0.45, 0.8), Vector3(-0.5, 0.05, 0.1))
	_lapi(g, "voitelu")
	await _kunnes(func() -> bool: return g._phase == "valmis" and g._t > 1.2, 20.0)
	await _kuva("p21_valmis")
	# Lähikuva valmiista rönttösistä (testin kamera): rypyt, täyte ja voin kiilto.
	var pelti: Vector3 = g.to_global(g.PELTI)
	await _snap("lahi_valmiit", pelti + Vector3(0.12, 0.3, 0.3), pelti + Vector3(0, 0.02, 0), 40.0)
	g._cam.current = true
	await _kunnes(func() -> bool: return not _tulos.is_empty(), 10.0)
	_ok(_tulos.get("ok", false), "peli ei päättynyt onnistuneesti")
	_ok(float(_tulos.get("laatu", 0.0)) > 0.7, "huolellisen botin laatu vain %.2f" % float(_tulos.get("laatu", 0.0)))
	print("RONTTONEN laatu %.2f, huudot %d: %s" % [float(_tulos.get("laatu", 0.0)), _huudot.size(), " | ".join(_huudot)])
	_ok(_huudot.size() >= 3, "kuulolla oleva huusi vain %d kertaa" % _huudot.size())
	await _odota(0.3)
	_palautunut("peli")


## Hiiren oikea syötepolku (ei bottia): painallus ja veto Controlin kautta kaulii kuorta, liian pitkä kaulinta repii.
func _hiiri() -> void:
	var g := _peli_alku(false)
	await _kunnes(func() -> bool: return g._phase == "kaulinta" and g._t > 0.3, 8.0)
	var r0: float = g._keskisade(g._nyt)
	var t := 0.0
	var revennyt := false
	while t < 30.0 and not revennyt:
		var p: Vector2 = g._ruudulla(g.TYO + Vector3(0, 0, sin(t * 7.0) * 0.1))
		var ev := InputEventMouseMotion.new()
		ev.position = p
		ev.global_position = p
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT
		get_viewport().push_input(ev)
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > 1.0 and absf(t - 1.0) < 0.03:
			_ok(g._keskisade(g._nyt) > r0 + 0.004, "hiiren veto ei kauli kuorta (säde %.3f -> %.3f)" % [r0, g._keskisade(g._nyt)])
		revennyt = int(g._osat.repeamat) > 0
	_ok(revennyt, "liian ohut kuori ei revennyt")
	await _odota(0.4)
	await _kuva("h1_repesi")
	# Keskeytys (F): peli loppuu, tulos ei ok, luukku ja kamera ennallaan.
	Input.action_press("mount")
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release("mount")
	await _kunnes(func() -> bool: return not _tulos.is_empty(), 5.0)
	_ok(not _tulos.get("ok", true), "keskeytys päättyi onnistumisena")
	await _odota(0.3)
	_palautunut("keskeytys")


## Huolimaton botti: laatu jää selvästi huolellista heikommaksi.
func _huono() -> void:
	var g := _peli_alku(true, 1.0)
	await _kunnes(func() -> bool: return g._phase == "siirto", 120.0)
	await _kuva("v1_huono_rypyt")
	await _kunnes(func() -> bool: return not _tulos.is_empty(), 240.0)
	print("RONTTONEN huolimaton laatu %.2f" % float(_tulos.get("laatu", 0.0)))
	_ok(float(_tulos.get("laatu", 1.0)) < 0.7, "huolimattoman botin laatu %.2f ei erotu" % float(_tulos.get("laatu", 1.0)))
	await _odota(0.3)


# --- Tarkistukset --------------------------------------------------------------------------------------------------

func _lapi(g: Node3D, nimi: String) -> void:
	var n := Asento.solids(g._ch, g, 1.2)
	_ok(n == 0, "%s: %d läpimenoa" % [nimi, n])


## Toiminnan kohde on ruudulla ja riittävän isona (CLAUDE.md: vähintään noin 40 px; tässä kuori yli 150 px).
func _raja_ruudulla(g: Node3D, nimi: String) -> void:
	var c: Vector3 = (g._nyt.n as Node3D).position
	var r: float = g._keskisade(g._nyt)
	var a: Vector2 = g._ruudulla(c - Vector3(r, 0, 0))
	var b: Vector2 = g._ruudulla(c + Vector3(r, 0, 0))
	var s := get_viewport().get_visible_rect().size
	print("RONTTONEN rajaus %s: leveys %.0f px, keskikohta %s / %s" % [nimi, absf(b.x - a.x), ((a + b) / 2.0).round(), s])
	_ok(absf(b.x - a.x) > 150.0, "%s: vain %.0f px leveä ruudulla" % [nimi, absf(b.x - a.x)])
	_ok(Rect2(Vector2.ZERO, s).grow(-40.0).has_point((a + b) / 2.0), "%s: ei ruudulla" % nimi)


func _palautunut(nimi: String) -> void:
	_ok(get_viewport().get_camera_3d() == cam, "%s: kamera ei palautunut" % nimi)
	_ok(absf((_int.uuni.luukku as Node3D).rotation.x) < 0.01, "%s: uunin luukku jäi auki" % nimi)
	_ok(not CamCtl.free_mouse, "%s: hiiri jäi vapaaksi (CamCtl.free_mouse)" % nimi)
	_ok(not is_instance_valid(_g) or _g.is_queued_for_deletion(), "%s: peli jäi puuhun" % nimi)


func _ok(ehto: bool, viesti: String) -> void:
	if not ehto:
		vikoja += 1
		print("TESTI VIKA ", viesti)


# --- Apurit --------------------------------------------------------------------------------------------------------

func _odota(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().process_frame
		t += get_process_delta_time()


func _kunnes(ehto: Callable, raja: float) -> void:
	var t := 0.0
	while not ehto.call():
		if t > raja:
			vikoja += 1
			print("TESTI VIKA aikaraja: ehto ei täyttynyt %.0f sekunnissa (vaihe %s)" % [raja, _g._phase if is_instance_valid(_g) else "-"])
			return
		await get_tree().process_frame
		t += get_process_delta_time()


## Kuva pelin omalla kameralla; peli seisoo kuvan ajan (kuvan ottoon menee ruutuja). NIVEL_LOKI: rajattujen luiden määrä.
func _kuva(nimi: String) -> void:
	var g := _g
	if OS.has_environment("NIVEL_LOKI") and is_instance_valid(g) and is_instance_valid(g._ch):
		# Rajausloki nollataan joka kuvalla: kuvan jälkeiset NIVELRAJA-rivit kuuluvat sitä seuraavaan vaiheeseen.
		print("RONTTONEN nivelvaihe %s: rajattu %d" % [nimi, g._ch.nivel_korjaukset])
		Nivelet._logged.clear()
		if g._ch.nivel_korjaukset > 0:  # mikä nivel ja kuinka paljon: sama asento ilman rajausta
			g._ch.vapaat_nivelet = true
			g._ch.refresh_pose()
			var m: Dictionary = Nivelet.mittaa(g._ch)
			for luu: String in m:
				print("RONTTONEN   %s: %s kulmat %s ylitys %s" % [nimi, luu, (m[luu].kulmat as Vector3).round(), m[luu].ylitys])
			g._ch.vapaat_nivelet = false
			g._ch.refresh_pose()
	if is_instance_valid(g):
		_kasivirhe(g, nimi)
		g.process_mode = Node.PROCESS_MODE_DISABLED
	await Ruutu.kuva(self, out.path_join(nimi + ".png"))
	if is_instance_valid(g):
		g.process_mode = Node.PROCESS_MODE_INHERIT


## Kuva testin kameralla pelin sivusta (kädet ja vartalo): pelin kamera takaisin kuvan jälkeen. Peli seisoo kuvan ajan.
func _sivu(nimi: String, mista := Vector3(0.85, 0.45, 0.7), mihin := Vector3(0.0, 0.1, 0.12)) -> void:
	var g := _g
	g.process_mode = Node.PROCESS_MODE_DISABLED
	g._hud.visible = false
	cam.fov = 50.0
	cam.look_at_from_position(g.to_global(mista), g.to_global(mihin))
	cam.current = true
	await Ruutu.kuva(self, out.path_join(nimi + ".png"))
	cam.look_at_from_position(g.to_global(Vector3(-mista.x, mista.y, mista.z)), g.to_global(mihin))
	await Ruutu.kuva(self, out.path_join(nimi + "_vas.png"))
	cam.look_at_from_position(g.to_global(Vector3(0.0, 1.5, 0.35)), g.to_global(Vector3(0.0, 0.0, 0.1)), Vector3(0, 0, -1))
	await Ruutu.kuva(self, out.path_join(nimi + "_ylta.png"))
	g._hud.visible = true
	g._cam.current = true
	g.process_mode = Node.PROCESS_MODE_INHERIT


func _snap(nimi: String, pos: Vector3, at: Vector3, fov := 60.0) -> void:
	cam.fov = fov
	cam.look_at_from_position(_int.to_global(pos), _int.to_global(at))
	cam.current = true
	await Ruutu.kuva(self, out.path_join(nimi + ".png"))
