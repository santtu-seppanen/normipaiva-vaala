extends RefCounted
## Uintikilpailu lavan niemen rannassa (scripts/uinti_game.gd). Kutsuu main.gd:n kohtaus "uintikisa".
## Ajo: aja.sh scene uintikisa -- [--osa=vaiheet|ohjaus|video|paikka]. Ilman osaa: vaiheet.
##   vaiheet = jokainen pelin vaihe kuvina ja läpimenot, ohjaus = oikeat syötteet, video = tekoäly ui koko kisan,
##   paikka  = ponkkarilaituri maailmassa ilman peliä

var m: Node
var vl: Node3D
var g: Node3D
var _polku := ""


static func _osa() -> String:
	for a in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if a.begins_with("--osa="):
			return a.trim_prefix("--osa=")
	return "vaiheet"


func _kuva(nimi: String) -> void:
	await (load("res://tools/testit/ruutu.gd") as GDScript).kuva(m, _polku.replace(".png", "_%s.png" % nimi))


func _odota(s: float) -> void:
	var t := 0.0
	while t < s:
		await m.get_tree().process_frame
		t += m.get_process_delta_time()


func _ok(cond: bool, t: String) -> void:
	print(("UI OK " if cond else "TESTI VIKA uinti: ") + t)


func _kunnes(ehto: Callable, raja: float) -> bool:
	var t := 0.0
	while t < raja:
		if ehto.call():
			return true
		await m.get_tree().process_frame
		t += m.get_process_delta_time()
	return ehto.call()


func _valmistele() -> void:
	m._start_mopo()
	vl = m.mopo_trip.vaala
	for car in m.mopo_trip._cars:
		car.process_mode = Node.PROCESS_MODE_DISABLED
		car.visible = false
	m._note.visible = false
	m._mopo_dismount()
	var yd: Dictionary = vl.doors.filter(func(d: Dictionary) -> bool: return d.id == "pihanuoret")[0]
	m.walker_out.global_position = m.mopo_trip.to_global(yd.pos + yd.out * 2.0 + Vector3(0, 0.5, 0))
	m.day = 3
	m.clock_min = 14 * 60.0
	await _odota(0.6)


func _avaa() -> void:
	m._nuoret_yard = true
	m._talk_who = "nuoret"
	var valinta: Array = m._talk_options("nuoret").filter(func(o: Dictionary) -> bool: return o.id == "uinti")
	_ok(valinta.size() == 1 and valinta[0].enabled, "uintikisa valittavissa")
	m._talk_choose("uinti")
	await m.get_tree().process_frame
	g = m._uinti_game
	_ok(g != null and g.get_parent() == vl and m.state == "uinti" and m._minigame_open(), "peli on Vaalan lapsi, tila %s" % m.state)


func aja(main: Node, polku: String) -> void:
	m = main
	_polku = polku
	await _valmistele()
	match _osa():
		"paikka":
			await _paikka()
			return
		"mitat":
			await _avaa()
			g.testi = true
			g.malli.hep = 1.2
			await _kunnes(func() -> bool: return g.malli.t > 0.4, 3.0)
			g.malli.jannita(true)
			await _kunnes(func() -> bool: return g.malli.t > 1.35, 3.0)
			g.malli.jannita(false)
			await _kunnes(func() -> bool: return g.malli.u[0].vaihe == "liuku" and g.malli.u[0].v < 2.2, 6.0)
			for k in 9:
				await _ui_kunnes(func() -> bool: return g.malli.u[0].x > 9.0 + k * 0.37)
				var ch: Node3D = g._uimarit[0]
				var r: String = ""
				for b: String in ["pelvis", "spine_03", "neck_01", "Head", "upperarm_l", "upperarm_r"]:
					var q: Vector3 = ch.bone_position(b)
					r += "%s %s -> y %.2f  " % [b, q.snapped(Vector3.ONE * 0.01), (ch.transform * q).y]
				print("UM y %.3f kulma %.3f kallistus %.3f | %s" % [g._y[0], g._kulma[0], asin((ch.basis * Vector3.UP).y), r])
			g._lopeta()
		"video":
			await _video()
		"ohjaus":
			await _ohjaus()
		_:
			await _vaiheet()
	await _odota(0.4)
	_ok(m.state != "uinti" and m._uinti_game == null and not m._minigame_open(), "pelin jälkeen tila %s" % m.state)
	_ok(m.walker_out.visible and m.walker_out.controls_enabled, "kävelijä näkyvissä %s ja ohjaimissa %s" % [m.walker_out.visible, m.walker_out.controls_enabled])
	_ok(vl.vesi.material_override.shader.resource_path.ends_with("water.gdshader") and vl.yard_teens.all(func(c: Node3D) -> bool: return c.visible), "vesi ja pihan teinit palautuivat")
	print("UI viesti: ", m._msg.text.replace("\n", " "))
	if DisplayServer.get_name() != "headless" and _osa() == "vaiheet":
		await _kuva("9_jalkeen")


## Läpimenot ja nivelet kaikilta pelin hahmoilta.
func _lapi(nimi: String) -> void:
	var asento: GDScript = load("res://tools/testit/asento.gd")
	var n := 0
	for h: Node3D in g._uimarit + [g._lahettaja, g._kello, g._juoksija]:
		n += asento.solids(h, m, 1.2)
	_ok(n == 0, "%s: läpimenoja %d" % [nimi, n])


func _koko(nimi: String) -> void:
	var a: Vector2 = g._ruutu(g._uimarit[0].transform * Vector3(0, 0.05, 0))
	var b: Vector2 = g._ruutu(g._uimarit[0].transform * Vector3(0, g._mitat[0].paa + 0.25, 0))
	var paa: Array = range(3).map(func(i: int) -> String: return "%.2f" % (g._uimarit[i].transform * g._uimarit[i].bone_position("Head")).y)
	print("UI %s: pään luu vedestä %s, henki %.2f" % [nimi, paa, g._henki[0]])
	print("UI %s: pelaaja ruudulla %s - %s (%.0f px), x %.1f v %.2f happi %.2f" % [nimi, a.round(), b.round(), a.distance_to(b), g.malli.u[0].x, g.malli.u[0].v, g.malli.u[0].happi])


## Pelaaja ui tahdissa, kunnes ehto täyttyy.
func _ui_kunnes(ehto: Callable, vali := 0.6, raja := 40.0) -> void:
	var t := 0.0
	while t < raja and not ehto.call():
		var p: Dictionary = g.malli.u[0]
		if p.vaihe == "uinti" and p.vali >= vali and p.kako <= 0.0:
			if p.happi < 0.32 and vali > 0.45:
				g.malli.hengita(0)
			g.malli.veda(0, "_l" if p.puoli == "_r" else "_r")
		await m.get_tree().process_frame
		t += m.get_process_delta_time()


func _vaiheet() -> void:
	await _avaa()
	g.testi = true
	var ma: RefCounted = g.malli
	ma.hep = 3.6
	ma.u[1].voima = 0.98
	ma.u[2].voima = 0.93
	ma.u[1].hyppy = 0.8
	ma.u[2].hyppy = 0.6
	await _odota(1.0)
	await _kuva("0_paikoillanne")
	_koko("laudalla")
	_lapi("laudalla")
	await _kunnes(func() -> bool: return ma.t > 2.7, 4.0)
	ma.jannita(true)
	await _odota(0.75)
	await _kuva("1_valmiina")
	_lapi("kyykyssä")
	await _kunnes(func() -> bool: return ma.t >= ma.hep + 0.16, 3.0)
	ma.jannita(false)
	print("UI hypyn laatu %.2f" % ma.u[0].hyppy)
	await _odota(0.14)
	await _kuva("2a_ponnistus")
	await _odota(0.22)
	await _kuva("2b_ilmassa")
	await _odota(0.27)
	await _kuva("2c_veteen")
	await _kunnes(func() -> bool: return ma.u[0].vaihe == "liuku", 1.0)
	await _odota(0.12)
	await _kuva("3a_molskahdus")
	await _odota(0.6)
	await _kuva("3b_liuku")
	_koko("liuku")
	await _kunnes(func() -> bool: return ma.u[0].v < 2.15, 3.0)
	ma.veda(0, "_l")
	await _odota(0.3)
	await _kuva("4a_eka_veto")
	await _ui_kunnes(func() -> bool: return ma.u[0].x > 13.0)
	for k in 6:  # yhden kierroksen vaiheet
		await _ui_kunnes(func() -> bool: return ma.u[0].vali > 0.02 and ma.u[0].vali < 0.09)
		for j in k:
			await _odota(0.095)
		await _kuva("4b_krooli%d" % k)
		if k in [0, 3]:
			_koko("krooli")
			_lapi("krooli %d" % k)
	ma.u[0].happi = 0.3
	await _ui_kunnes(func() -> bool: return ma.u[0].henki > 0.0 and ma.u[0].henki < 0.36)
	await _kuva("5a_henki")
	_koko("henki")
	ma.u[0].happi = 0.04
	ma.u[0].pyynto = false
	ma.u[0].vali = 0.6
	ma.veda(0, "_l" if ma.u[0].puoli == "_r" else "_r")
	await _odota(0.7)
	await _kuva("5b_kakoo")
	_lapi("kakoo")
	await _ui_kunnes(func() -> bool: return ma.u[0].x > 36.0)
	await _kuva("6a_lahella")
	for i in [1, 2]:
		ma.u[i].x = minf(ma.u[i].x, ma.u[0].x - 1.0 - i)
	await _ui_kunnes(func() -> bool: return ma.u[0].x > 45.5)
	await _kuva("6b_loppu")
	_koko("loppu")
	await _ui_kunnes(func() -> bool: return ma.vaihe == "loppu")
	await _odota(0.35)
	await _kuva("7a_kosketus")
	await _odota(1.4)
	await _kuva("7b_voitto")
	_koko("voitto")
	_lapi("lautalla")
	await _odota(2.0)
	await _kuva("7c_voitto2")
	_lapi("voitto")
	print("UI tulos: %s aika %.1f vedot %d" % [ma.jarjestys, ma.u[0].aika, ma.u[0].vedot])
	var m0: float = m.maine
	g._lopeta()
	await _odota(0.3)
	_ok(m.maine > m0, "voitosta mainetta %.0f -> %.0f" % [m0, m.maine])
	var uusi: Array = m._talk_options("nuoret").filter(func(o: Dictionary) -> bool: return o.id == "uinti")
	_ok(not uusi[0].enabled, "vain kerran päivässä")


func _video() -> void:
	seed(5)
	await _avaa()
	g._rng.seed = 12
	g.bot = true
	g.taito = 0.9
	await _kunnes(func() -> bool: return g.malli.vaihe == "loppu", 60.0)
	await _odota(5.0)
	print("UI video: %s aika %.1f" % [g.malli.jarjestys, g.malli.u[0].aika])
	g._lopeta()


## Lyhyt painallus: vähintään neljä ruutua, jotta peli ehtii käsitellä syötteen hitaallakin koneella.
func _hetki() -> void:
	await _odota(0.05)
	for k in 4:
		await m.get_tree().process_frame


func _nappain(a: String, alas: bool) -> void:
	var e := InputEventAction.new()
	e.action = a
	e.pressed = alas
	Input.parse_input_event(e)


## Oikeat syötteet: varaslähtö, hyppy, vedot näppäimillä ja toimintonäppäimellä, hengitys ja keskeytys.
func _ohjaus() -> void:
	await _avaa()
	var ma: RefCounted = g.malli
	await _odota(0.6)
	_nappain("jump", true)
	await _odota(0.5)
	_nappain("jump", false)
	await _odota(0.1)
	_ok(ma.varas == 1 and ma.vaihe == "valmis" and ma.u[0].vaihe == "lauta", "varaslähtö palauttaa laudalle (%d)" % ma.varas)
	await _kunnes(func() -> bool: return ma.t > ma.hep - 0.8, 5.0)
	_nappain("jump", true)
	await _kunnes(func() -> bool: return ma.vaihe == "kisa" or ma.t > ma.hep + 0.15, 3.0)
	_nappain("jump", false)
	await _odota(0.1)
	_ok(ma.u[0].vaihe == "ilma" and ma.u[0].hyppy > 0.7, "hyppy irrottamalla (laatu %.2f)" % ma.u[0].hyppy)
	await _kunnes(func() -> bool: return ma.u[0].vaihe == "liuku" and ma.u[0].v < 2.2, 4.0)
	var painettu := []
	for a: String in ["left", "right", "interact", "interact", "left"]:
		_nappain(a, true)
		await _hetki()
		_nappain(a, false)
		painettu.append(ma.u[0].puoli)
		await _odota(0.5)
	_ok(ma.u[0].vedot == 5 and painettu == ["_l", "_r", "_l", "_r", "_l"], "vedot näppäimistä %d %s" % [ma.u[0].vedot, painettu])
	var h: float = ma.u[0].happi
	_nappain("jump", true)
	await _hetki()
	_nappain("jump", false)
	_ok(ma.u[0].pyynto, "hengitys odottaa seuraavaa vetoa")
	_nappain("right", true)
	await _hetki()
	_nappain("right", false)
	_ok(ma.u[0].happi > h + 0.2 or ma.u[0].happi > 0.9, "henkeä %.2f -> %.2f" % [h, ma.u[0].happi])
	var d0: int = m._uinti_day
	_nappain("mount", true)
	await _hetki()
	_nappain("mount", false)
	await _odota(0.2)
	_ok(m._uinti_game == null and d0 == m.day and m._uinti_day == -1, "keskeytys ei kuluta päivän yritystä")


func _paikka() -> void:
	var tf: Transform3D = vl.ponkkari_tf
	var cam := Camera3D.new()
	cam.fov = 50.0
	cam.far = 2000.0
	vl.add_child(cam)
	cam.make_current()
	m._hud.visible = false
	for k: Array in [["ilma", Vector3(-20, 14, 26), Vector3(4, 0, -6)], ["paaty", Vector3(6.5, 1.6, -2.0), Vector3(-2.5, 1.0, -2.2)], ["joelta", Vector3(-1.0, 1.4, 9.0), Vector3(-2.2, 1.3, 0.0)],
			["torma", Vector3(2.5, 4.0, -14.0), Vector3(-2.4, 1.2, -8.5)], ["alta", Vector3(3.0, 0.35, 4.5), Vector3(-2.4, 0.6, -2.0)]]:
		cam.position = tf * (k[1] as Vector3)
		cam.look_at(vl.to_global(tf * (k[2] as Vector3)))
		await _odota(0.35)
		await _kuva(k[0])
