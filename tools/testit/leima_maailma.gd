extends RefCounted
## Räkäleima lavan pihalla (scripts/rakaleima_game.gd). Kutsuu main.gd:n kohtaus "mokkirakaleima" (docs/kehitys.md).
## --osa=vaiheet|ohjaus|tulokset|mitat|paikka|video

var m: Node
var vl: Node3D
var g: Node
var _polku := ""


func _osa() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--osa="):
			return a.trim_prefix("--osa=")
	return "vaiheet"


func _odota(s: float) -> void:
	var t := 0.0
	while t < s:
		await m.get_tree().process_frame
		t += m.get_process_delta_time()


func _kuva(nimi: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(m, _polku.replace(".png", "_" + nimi + ".png"))


func _valmistele() -> void:
	m.clock_min = 20.5 * 60.0  # portsari on töissä klo 18–02
	m._start_mopo()
	vl = m.mopo_trip.vaala
	for car in m.mopo_trip._cars:
		car.process_mode = Node.PROCESS_MODE_DISABLED
		car.visible = false
	m._note.visible = false
	m._mopo_dismount()
	var yd: Dictionary = vl.doors.filter(func(d: Dictionary) -> bool: return d.id == "pihanuoret")[0]
	m.walker_out.global_position = m.mopo_trip.to_global(yd.pos + yd.out * 5.0 + Vector3(0, 0.5, 0))
	m._lava_pass = "pummi"
	m._lava_pass_day = m.day
	await _odota(0.6)


func aja(main: Node, polku: String) -> void:
	m = main
	_polku = polku
	await _valmistele()
	match _osa():
		"paikka":
			await _paikka()
		"mitat":
			await _mitat()
		"ohjaus":
			await _ohjaus()
		"tulokset":
			await _tulokset()
		"video":
			await _video()
		_:
			await _vaiheet()


func _paikka() -> void:
	var juuri: Node3D = vl.yard_root
	var marko: Node3D = vl.yard_teens[2]
	var cam := Camera3D.new()
	cam.fov = 50.0
	cam.far = 2000.0
	juuri.add_child(cam)
	cam.make_current()
	m.walker_out.visible = false
	for k: Array in [["edesta", Vector3(3.3, 1.5, -4.0), Vector3(1.8, 0.8, -1.4)], ["vasen", Vector3(-0.2, 1.4, -2.6), Vector3(1.8, 0.8, -1.4)],
			["peli", Vector3(1.4, 1.5, -2.6), Vector3(1.75, 1.15, -1.5)], ["ylta", Vector3(1.8, 4.2, -1.39), Vector3(1.8, 0, -1.4)],
			["omat", Vector3(1.4, 1.5, -2.6), Vector3(0.4, 1.35, -1.6)], ["laaja", Vector3(1.6, 1.9, -6.0), Vector3(0.6, 0.8, 0)]]:
		cam.position = k[1]
		cam.look_at(juuri.to_global(k[2]))
		await _odota(0.3)
		await _kuva(k[0])
	print("LM kädet ", marko.nivel_korjaukset, " oikea ", juuri.to_local(marko.to_global(marko.bone_position("hand_r"))), " vasen ",
		juuri.to_local(marko.to_global(marko.bone_position("hand_l"))), " pää ", juuri.to_local(marko.to_global(marko.bone_position("Head"))))
	var Asento: GDScript = load("res://tools/testit/asento.gd")
	var osumat: Variant = Asento.solids(marko, juuri, 2.5)
	print("LM läpimenot ", osumat)


func _ok(cond: bool, t: String) -> void:
	print(("LM OK " if cond else "TESTI VIKA räkäleima: ") + t)


func _aloita(alku := false) -> void:
	m._leima_day = -1
	m._lava_pass = "pummi"
	m._lava_pass_day = m.day
	m._lava_copy = {}
	m._on_vaala_door("pihanuoret")
	m._talk_choose("leima")
	await m.get_tree().process_frame
	g = m._rakaleima
	if g != null and not alku:
		g._alkuun = 0.0


func _lukitse(katse := "away") -> void:
	g._gaze = katse
	g._gaze_t = 1000.0


func _mittaa(nimi: String) -> void:
	var juuri: Node3D = vl.yard_root
	g._mina.refresh_pose()
	var h: Array = g.IhoKuva.kehys(g._mina, g._kammen, juuri)
	var d: Vector3 = (h[0] as Vector3) - g._s
	var Asento: GDScript = load("res://tools/testit/asento.gd")
	print("LM %s: kämmen leimasta sivu %.1f mm, korkeus %.1f mm (pyyntö %.1f), kallistus %.0f°, läpimenot oma %s, Marko %s" % [nimi, Vector2(d.dot(g._su), d.dot(g._sv)).length() * 1000.0,
		d.dot(g._sn) * 1000.0, g._nosto(g._koht) * 1000.0, rad_to_deg((h[3] as Vector3).angle_to(-g._sn)), str(Asento.solids(g._mina, juuri, 1.6)), str(Asento.solids(g.marko, juuri, 1.6))])


func _vaiheet() -> void:
	await _aloita()
	_ok(g != null and m.state == "rakaleima", "peli käynnistyy, tila %s" % m.state)
	if g == null:
		return
	g.testi_alas = 0
	g.testi_kohta = Vector2(-0.1, 0.05)
	_lukitse()
	await _odota(1.2)
	await _kuva("01_alku")
	g.kostuta()
	await _odota(0.55)
	await _kuva("02_kostutus")
	await _odota(0.7)
	g._t = 3.0
	g.testi_kohta = Vector2.ZERO
	await _odota(0.7)
	await _kuva("03_kohdalla")
	_mittaa("kohdalla")
	g.testi_alas = 1
	await _odota(0.9)
	await _kuva("04_paino")
	_mittaa("painettuna")
	_lukitse("look")
	g._susp = 0.0
	await _odota(0.45)
	await _kuva("05_katsoo")
	_lukitse()
	await _odota(0.9)
	print("LM tarttui %.2f osuma %.2f terävyys %.2f laatu %.2f märkä %.2f" % [g._acc, g._osuma_i / maxf(g._acc, 0.001), g.terava(), g.laatu(), g.wet()])
	g.testi_alas = 0
	await _odota(1.1)
	_ok(g._phase == "peili", "vaihe peili (%s)" % g._phase)
	await _kuva("06_peilikuva")
	_mittaa("peili")
	g.testi_alas = 1
	await _odota(0.18)
	await _kuva("07_kaantyy")
	await _odota(0.75)
	await _kuva("08_toinen_painallus")
	_mittaa("toinen painallus")
	var t0 := 0.0
	while g._peili < g.PEILI_S * 0.68 and t0 < 5.0:
		await m.get_tree().process_frame
		t0 += m.get_process_delta_time()
	g.testi_alas = 0
	await _odota(0.35)
	await _kuva("09_irtoaa")
	await _odota(1.4)
	await _kuva("10_tulos")
	_mittaa("tulos")
	print("LM lopullinen laatu %.2f" % g._q)
	_ok(g._q >= 0.55, "hyvä kopio kelpaa (%.2f)" % g._q)


## Käsien todelliset paikat pyydettyihin verrattuna: Markon otteet, oma käsi leiman päällä eri kulmissa ja toinen painallus.
func _mitat() -> void:
	await _aloita()
	var juuri: Node3D = vl.yard_root
	g.testi_alas = 0
	g.testi_kohta = Vector2.ZERO
	_lukitse()
	await _odota(0.8)
	print("LM taso su ", g._su, " sv ", g._sv, " sn ", g._sn, " s ", g._s, " silmä-s ", g._silma - g._s)
	var MM: GDScript = load("res://scripts/mopo_malli.gd")
	var mopo: Node3D = g.marko.get_parent()
	for lr: String in ["_l", "_r"]:
		var kahva: Vector3 = (MM.etupaa(mopo) as Transform3D) * (MM.OTE * Vector3(-1.0 if lr == "_l" else 1.0, 1, 1))
		var kasi: Vector3 = g.marko.transform * g.marko.bone_position("middle_01" + lr)
		var olka: Vector3 = g.marko.transform * g.marko.bone_position("upperarm" + lr)
		print("LM Marko %s: rystynen kahvasta %.1f cm, olka %.2f m" % [lr, kasi.distance_to(kahva) * 100.0, olka.distance_to(kahva)])
	print("LM ohjaustangon kulma ", rad_to_deg(MM.kulma(mopo)))
	g.set_process(false)
	g._lift = 0.0
	for x in range(-2, 3):
		for y in range(-2, 3):
			g._koht = Vector2(x, y) * 0.03
			var e: Array = _virhe(func() -> Vector3: return g._s + g._sn * g._nosto(g._koht) + g._su * g._koht.x + g._sv * g._koht.y)
			print("LM kohta %s cm: nosto %.1f mm, virhe %s" % [str(g._koht * 100.0), g._nosto(g._koht) * 1000.0, str(e)])
	g._acc = 0.9
	g._osuma_i = 0.9
	g._koht = Vector2.ZERO
	g._peiliin()
	g._lift = 1.0
	g._pt = 5.0
	for i in 200:
		g._kamera(0.05)
		g._kadet(0.05)
	print("LM oma väli %.1f mm" % (g._rako2 * 1000.0))
	g._peili = -0.5
	g._k = 1.0
	var tul := []
	var kf0 := Basis(Vector3.UP, g._suunta)
	var alku := [g._pv, g._kulma_v, g._kulma_o]
	for x: float in [-0.04, 0.0, 0.04]:
		for y: float in [-0.17, -0.2, -0.23]:
			for kv: float in [0.2, 0.5, 0.8]:
				for ko: float in [0.3, 0.6, 0.9]:
					g._pv = Vector3(x, y, -0.37)
					g._kulma_v = kv
					g._kulma_o = ko
					var e: Array = _virhe(func() -> Vector3: return g._silma + kf0 * (g._pv + Vector3(0, 0.84, 0.54).normalized() * g._rako2))
					var v: Array = g.IhoKuva.kehys(g._mina, g._selka, juuri)
					tul.append([snappedf(e[0] + ((v[0] as Vector3) - (g._silma + kf0 * g._pv)).length() * 1000.0 + e[1] * 5.0, 0.1), e, g._pv, kv, ko])
	tul.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for t in tul.slice(0, 8):
		print("LM haku: ", t)
	g._pv = alku[0]
	g._kulma_v = alku[1]
	g._kulma_o = alku[2]
	for i in 6:
		g._k = i / 5.0
		var kf := Basis(Vector3.UP, g._suunta)
		var e: Array = _virhe(func() -> Vector3: return g._silma + kf * (g._pv + Vector3(0, 0.84, 0.54).normalized() * g._rako2))
		print("LM k=%.1f: (loppuun %.1f mm), nivelkorjauksia %d" % [g._k, e[0], e[1]])
		g._root.queue_redraw()
		await _kuva("k%d" % i)


## [paikkavirhe mm, nivelkorjauksia, asentovirhe astetta]
func _virhe(pyynto: Callable) -> Array:
	for i in 2:
		g._kadet(0.0)
		g._mina.refresh_pose()
	var h: Array = g.IhoKuva.kehys(g._mina, g._kammen, vl.yard_root)
	return [snappedf(((h[0] as Vector3) - (pyynto.call() as Vector3)).length() * 1000.0, 0.1), g._mina.nivel_korjaukset]


func _nappain(toiminto: String, alas: bool) -> void:
	for e0 in InputMap.action_get_events(toiminto):
		if e0 is InputEventKey:
			var e := e0.duplicate() as InputEventKey
			e.pressed = alas
			Input.parse_input_event(e)
			break
	for i in 5:
		await m.get_tree().process_frame


func _napauta(toiminto: String) -> void:
	await _nappain(toiminto, true)
	await _nappain(toiminto, false)


func _hiiri(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	var xf: Transform2D = m.get_viewport().get_screen_transform()
	e.position = xf * p
	e.global_position = e.position
	Input.parse_input_event(e)
	for i in 3:
		await m.get_tree().process_frame


## Leiman kohta ruudulla koko-rajauksessa (osoitin tähtää siihen).
func _leiman_kohta() -> Vector2:
	var s: Vector2 = m.get_viewport().get_visible_rect().size
	var r: Array = g._rajat.koko
	var c := Camera3D.new()
	g.add_child(c)
	c.fov = r[2]
	c.transform = Transform3D(Basis.looking_at((r[1] as Vector3) - (r[0] as Vector3), Vector3.UP), r[0])
	var l := c.transform.affine_inverse() * (g._s as Vector3)
	c.queue_free()
	var h := tan(deg_to_rad(float(r[2]) / 2.0))
	return Vector2((l.x / -l.z / h / (s.x / s.y) + 1.0) * 0.5 * s.x, (1.0 - l.y / -l.z / h) * 0.5 * s.y)


## Oikeat näppäimet ja hiiri alusta loppuun, kahdella tavalla: käännetty kopio ja keskeytys.
func _ohjaus() -> void:
	await _aloita(true)
	_ok(g != null, "peli käynnistyy")
	print("LM ohje: ", g._keys.get("_text"))
	await _odota(2.2)
	_lukitse()
	var k := _leiman_kohta()
	await _hiiri(k + Vector2(140, 60))
	await _odota(0.4)
	_ok(g._koht.length() > 0.03, "hiiri vie kämmentä (%.0f mm sivussa)" % (g._koht.length() * 1000.0))
	await _napauta("jump")
	await _odota(1.3)
	_ok(g._moist > 0.5, "välilyönti kostuttaa (%.2f)" % g._moist)
	await _hiiri(k)
	await _odota(0.6)
	_ok(g._koht.length() < 0.012, "kämmen leiman päällä (%.1f mm)" % (g._koht.length() * 1000.0))
	await _nappain("interact", true)
	await _odota(0.5)
	var liuku0: float = g._koht.length()
	await _odota(1.6)
	_ok(g._kosketus and g._acc > 0.6, "E painaa (tarttui %.2f)" % g._acc)
	_ok(absf(g._koht.length() - liuku0) < 0.006, "kameran zoomaus ei liu'uta kättä (%.1f mm)" % (absf(g._koht.length() - liuku0) * 1000.0))
	await _nappain("interact", false)
	await _odota(1.1)
	_ok(g._phase == "peili", "irrotus vie kääntöön")
	await _nappain("interact", true)
	var t := 0.0
	while g._peili < g.PEILI_S * 0.68 and t < 6.0:
		await m.get_tree().process_frame
		t += m.get_process_delta_time()
	await _nappain("interact", false)
	await _odota(0.3)
	_ok(g._phase == "loppu" and not g._mirror, "irrotus vihreällä kääntää leiman (%.2f)" % g._q)
	await _odota(1.4)
	await _napauta("interact")
	await _odota(0.3)
	_ok(m._rakaleima == null and m._lava_pass_now() == "lippu" and m.state != "rakaleima", "E päättää: tila %s, lippu %s" % [m.state, m._lava_pass_now()])
	_ok(not m.get_node("/root/CamCtl").free_mouse, "hiiri vapautettu")
	# Harhautus ja keskeytys.
	await _aloita()
	_lukitse("look")
	await _odota(0.3)
	await _napauta("bell")
	_ok(g._gaze == "away" and g._harha_n == 1, "Q harhauttaa Markon")
	await _odota(0.2)
	await _nappain("right", true)
	var x0: float = g._raw.x
	await _odota(0.3)
	await _nappain("right", false)
	_ok(g._raw.x > x0 + 40.0 or g._raw.x >= g._root.size.x - 1.0, "nuolet tai WASD vievät kämmentä (%.0f px)" % (g._raw.x - x0))
	await _kuva("harhautus")
	await _napauta("mount")
	await _odota(0.3)
	_ok(m._rakaleima == null and m._leima_day == -1, "F lopettaa eikä kuluta yritystä")
	_ok(is_instance_valid(vl.yard_teens[2]) and (vl.yard_teens[2]._overrides.get("neck_01", [Vector3.UP, 0.0])[1] as float) < -0.5, "Markon asento palaa ennalleen")
	_ok(m.mopo_trip.on_foot.visible, "oma hahmo näkyy taas")


## Kaikki lopputulokset: hyvä, haalea, liu'utus, liian märkä, kuiva kämmen, peilikuva, kiinni ja kuivunut muste. Taulukko ja kuvat.
func _tulokset() -> void:
	for a: Array in [["hyva", 1.0, 0.0, 1.0, true], ["liuku", 1.0, 0.014, 1.0, true], ["rapa", 1.7, 0.0, 1.0, true], ["kuiva_kammen", 0.0, 0.0, 1.0, true],
			["lyhyt", 1.0, 0.0, 0.45, true], ["ohi", 1.0, 0.0, 1.0, true], ["peilikuva", 1.0, 0.0, 1.0, false]]:
		await _aloita()
		_lukitse()
		g.testi_alas = 0
		g._t = 3.0
		g._moist = a[1]
		var ohi := Vector2(0.018, 0.012) if a[0] == "ohi" else Vector2.ZERO
		g.testi_kohta = ohi
		await _odota(0.6)
		g.testi_alas = 1
		var t := 0.0
		while t < 1.7 * float(a[3]) + 0.25:
			await m.get_tree().process_frame
			var d := m.get_process_delta_time()
			t += d
			g.testi_kohta = ohi + Vector2(1.0, 0.3) * float(a[2]) * clampf((t - 0.5) / 0.8, 0.0, 1.0)
		g.testi_alas = 0
		await _odota(1.2)
		var rivi := "%s: tarttui %.2f terävyys %.2f kopio %.2f vaihe %s" % [a[0], g._acc, g.terava(), g.laatu(), g._phase]
		if g._phase == "peili":
			await _kuva(a[0] + "_kammen")
			if a[4]:
				g.testi_alas = 1
				t = 0.0
				while g._peili < g.PEILI_S * 0.68 and t < 6.0:
					await m.get_tree().process_frame
					t += m.get_process_delta_time()
				g.testi_alas = 0
				await _odota(0.1)
			else:
				g.accept()
			await _odota(1.5)
			await _kuva(a[0] + "_tulos")
			rivi += ", tulos %.2f" % g._q
			g._finish(g._end_res)
			await _odota(0.2)
			m._lava_yard_logic()
			rivi += ", lippu %s, kopio %s, portsarin peilikuva %s" % [m._lava_pass_now(), str(m._lava_copy), m._portsari.mirrored if m._portsari != null else "-"]
		else:
			await _kuva(a[0] + "_ei")
			g._finish({"ok": false, "aborted": true})
			await _odota(0.2)
		print("LM tulos ", rivi)
		if a[0] == "hyva":
			_ok(m._lava_pass_now() == "lippu", "hyvä kopio kelpaa lipusta")
		elif a[0] == "peilikuva":
			_ok(m._lava_copy.get("mirrored", false), "peilikuva jää peilikuvaksi")
		elif a[0] in ["liuku", "rapa", "kuiva_kammen"]:
			_ok(m._lava_pass_now() != "lippu", "%s ei kelpaa aidosta" % a[0])
	# Kiinni: painetaan, vaikka Marko katsoo.
	await _aloita()
	_lukitse("look")
	g.testi_kohta = Vector2.ZERO
	g.testi_alas = 1
	g._moist = 1.0
	var t := 0.0
	while g._phase == "kopio" and t < 6.0:
		await m.get_tree().process_frame
		t += m.get_process_delta_time()
	_ok(g._end_res.get("caught", false), "katseen alla painaminen: kiinni %.1f s:ssa" % t)
	g.testi_alas = 0
	await _odota(0.8)
	await _kuva("kiinni")
	m.maine = 10.0
	g._finish(g._end_res)
	await _odota(0.2)
	m._on_vaala_door("pihanuoret")
	var leima: Array = m._talk_options().filter(func(o: Dictionary) -> bool: return str(o.get("text", "")).begins_with("Kopioi"))
	m._talk_choose("lopeta")
	_ok(m.maine < 10.0 and m._leima_day == m.day, "maine laskee, uusi yritys vasta huomenna (%s)" % str(leima.map(func(o: Dictionary) -> String: return str(o.get("reason", "")))))
	# Muste kuivuu.
	await _aloita()
	_lukitse()
	g.testi_alas = 0
	g._t = g.DRY_T - 0.3
	await _odota(1.6)
	_ok(g._end_res.get("dry", false), "muste kuivuu")
	await _kuva("kuivui")
	g._finish(g._end_res)
	await _odota(0.2)
	_ok(m._rakaleima == null and m.state != "rakaleima", "peli päättyy")


func _siirra(maali: Vector2, kesto: float) -> void:
	var alku: Vector2 = g.testi_kohta
	var t := 0.0
	while t < kesto:
		await m.get_tree().process_frame
		t += m.get_process_delta_time()
		g.testi_kohta = alku.lerp(maali, smoothstep(0.0, 1.0, t / kesto))


## Yksi kopio alusta loppuun: Marko vilkaisee, väistö, harhautus, painallus ja kääntö.
func _video() -> void:
	seed(4)
	await _aloita(true)
	g.testi_alas = 0
	g.testi_kohta = Vector2(-0.1, 0.05)
	_lukitse()
	await _odota(3.2)
	g.kostuta()
	await _odota(1.5)
	await _siirra(Vector2(-0.01, 0.01), 0.9)
	g._gaze = "warn"
	g._gaze_t = 0.75
	await _odota(0.35)
	await _siirra(Vector2(-0.11, 0.06), 0.4)
	await _odota(1.1)
	g.harhauta()
	await _odota(0.7)
	await _siirra(Vector2(0.001, 0.001), 0.6)
	g.testi_alas = 1
	await _odota(1.75)
	g.testi_alas = 0
	await _odota(2.6)
	g.testi_alas = 1
	var t := 0.0
	while g._peili < g.PEILI_S * 0.68 and t < 6.0:
		await m.get_tree().process_frame
		t += m.get_process_delta_time()
	g.testi_alas = 0
	await _odota(4.2)
	print("LM video: laatu %.2f" % g._q)
