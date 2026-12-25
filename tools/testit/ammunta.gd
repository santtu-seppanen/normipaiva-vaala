extends Node
## Kertausharjoituksen rynnäkkökivääriammunta (scripts/rk_ammunta_game.gd, main.gd _start_ammunta). Ajo:
## tools/testit/aja.sh scene ammunta. Tarkistaa: A1 aikaikkuna (viikonloppu, ilta, humala, kerran päivässä), A2 varustus
## (INTRO, maastopuku), A3 kolme tulitehtävää (300 m ja 150 m makuulta, 50 m pystystä): PAIKOILLENNE, LATAA, TULTA, viisi
## laukausta, taulu, ruotu; tähtäys tuulen mukaan osuu kymppiin ja ysiin, A4 loppuruodun mitali hyvällä tuloksella, A5 huuti
## huonolla (ohi ammuttu), A6 rike: laukaus ilman kuulosuojaimia ja ennen TULTA-käskyä, A7 asennot: makuu ja pysty ilman
## läpimenoja (Asento.solids), kivääri silmän edessä, A8 palkinto main.gd:ssä (palkka, maine, lippu ammunta_lapi).
## Kuvat: <shot>_am_*.png.

const G := preload("res://scripts/rk_ammunta_game.gd")
const Asento := preload("res://tools/testit/asento.gd")

var main: Node3D
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("OK " + t)
	else:
		_vika(t)


func _shot_path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_am_" + suffix + ".png")
	return "user://am_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		_kiinni()
		await get_tree().process_frame


## Päiväkirja (tarinan luku) voi aueta testin alussa ja pysäyttää pelin: kiinni.
func _kiinni() -> void:
	if main._journal.visible:
		main._journal.toggle()


func _snap(suffix: String) -> void:
	await _frames(3)
	await load("res://tools/testit/ruutu.gd").kuva(self, _shot_path(suffix))
	print("kuva ", suffix)


## Odotukset pelin ajassa: hitaalla koneella (alle 8 ruutua/s) peli kulkee kelloa hitaammin, koska Godot rajaa yhden ruudun
## pituuden, ja kellon mukaan odottava testi ampui ennen TULTA-käskyä (V-283).
func _wait(sec: float) -> void:
	var t := 0.0
	while t < sec:
		_kiinni()
		await get_tree().process_frame
		t += get_process_delta_time()


func _until(cond: Callable, sec: float) -> bool:
	var t := 0.0
	while not cond.call():
		if t > sec:
			return false
		_kiinni()
		await get_tree().process_frame
		t += get_process_delta_time()
	return true


func _game() -> CanvasLayer:
	return main._ammunta_game


func run() -> void:
	main.tilat.values["humala"] = 0.0
	main.state = "ulkona"
	main._ammunta_day = -1
	# A1 aikaikkuna.
	main.day = 6
	main.clock_min = 9.0 * 60.0
	_ok(not main._start_ammunta(), "A1 lauantaina ei ammuta")
	main.day = 1
	main.clock_min = 17.0 * 60.0
	_ok(not main._start_ammunta(), "A1 maanantaina klo 17 ei ammuta")
	main.clock_min = 9.0 * 60.0
	main.tilat.values["humala"] = 0.6
	_ok(not main._start_ammunta(), "A1 humalassa ei ammuta")
	main.tilat.values["humala"] = 0.0
	# Hyvä ammunta loppuun: mitali.
	var money0: float = main.money
	var maine0: float = main.maine
	_ok(main._start_ammunta(), "A1 maanantaina klo 9 ammunta alkaa")
	await _ajo(true, "hyva")
	_ok(main.money > money0 + 1.0 and main.maine > maine0 and "ammunta_lapi" in main.tilat.firsts,
		"A8 palkka %.2f -> %.2f, maine %.0f -> %.0f, lippu %s" % [money0, main.money, maine0, main.maine, "ammunta_lapi" in main.tilat.firsts])
	_ok(not main._start_ammunta(), "A1 toista kertaa samana päivänä ei ammuta")
	# Huono ammunta: huuti.
	main._ammunta_day = -1
	main.clock_min = 9.0 * 60.0
	main._start_ammunta()
	await _ajo(false, "huono")
	# Rikkeet.
	main._ammunta_day = -1
	main.clock_min = 9.0 * 60.0
	main._start_ammunta()
	await _rike()
	print("AMMUNTA yhteensä vikoja: ", vikoja)


## Koko harjoitus: hyva = tähtää tuulen mukaan keskelle, pidättää hengityksen; muuten ammutaan taulun ohi.
func _ajo(hyva: bool, nimi: String) -> void:
	var g: CanvasLayer = _game()
	g.auto = true
	g.force_wind = 2.0
	await _frames(20)
	if nimi == "hyva":
		await _snap("varustus_0")
	for i in 3:
		g.advance()
		await _frames(10)
	_ok(g._uniform, "A2 varustuksen jälkeen maastopuvussa")
	if not g._wear_muffs:
		g.toggle_muffs()
	for ti in 3:
		_ok(await _until(func() -> bool: return g.phase == "lataa", 8.0), "A3 tehtävä %d: LATAA (vaihe %s)" % [ti + 1, g.phase])
		await _frames(10)
		if nimi == "hyva":
			await _snap("t%d_paikoillaan" % (ti + 1))
			await _asento(g, ti)
		g.load_gun()
		_ok(await _until(func() -> bool: return g.phase == "ammunta", 6.0), "A3 tehtävä %d: TULTA (vaihe %s)" % [ti + 1, g.phase])
		var t: Dictionary = G.TEHTAVAT[ti]
		var m: float = t.m
		var comp: float = -g.wind * float(G.TUULI_K[m]) * 1000.0 / m  # tuulen korjaus (mrad)
		for s in int(t.n):
			g.aim = Vector2(comp, 0.0) if hyva else Vector2(5.0, 4.0) * (300.0 / m)
			g.set_hold(true)
			await _wait(0.8)
			if s == 0 and nimi == "hyva":
				await _snap("t%d_tahtain" % (ti + 1))
			if hyva:
				g.aim = Vector2(comp, 0.0) - g.sway  # hyvä ampuja laukaisee, kun tähtäin on keskellä (ei arpaa huojunnasta)
			g.shoot()
			g.set_hold(false)
			await _wait(0.5)
		var rings: Array = []
		for sh: Dictionary in g.shots:
			rings.append(sh.ring)
		print("AMMUNTA %s tehtävä %d: %s" % [nimi, ti + 1, rings])
		var taululla := await _until(func() -> bool: return g.phase == "taulu", 8.0)
		_ok(taululla, "A3 tehtävä %d: taululle (vaihe %s)" % [ti + 1, g.phase])
		if not taululla:
			return  # harjoitus keskeytyi (rike): loput tarkistukset eivät kerro mitään
		await _wait(5.0)
		if nimi == "hyva":
			await _snap("t%d_taulu" % (ti + 1))
		var sum: int = int(g.results[-1].sum)
		if hyva:
			_ok(sum >= int(t.n) * 7, "A3 tehtävä %d: hyvä ammunta %d pistettä" % [ti + 1, sum])
		else:
			_ok(sum <= int(t.n) * 3, "A5 tehtävä %d: ohi ammuttu %d pistettä" % [ti + 1, sum])
		g.advance()
		if ti < 2:
			_ok(await _until(func() -> bool: return g.phase == "ruotu", 4.0), "A3 ruotu tehtävän %d jälkeen (vaihe %s)" % [ti + 1, g.phase])
			await _frames(20)
			if nimi == "hyva" and ti == 0:
				await _snap("ruotu")
			g.advance()
	_ok(await _until(func() -> bool: return g.phase == "loppuruotu", 5.0), "A4 loppuruotu (vaihe %s)" % g.phase)
	var shots := 0
	# Huuti kestää 2,6 + 0,2 + 3 × 2,1 + 5,0 = 14,1 s ennen tulosruutua (mitali 10,6 s): raja 25 s.
	for i in 25:
		if g.phase != "loppuruotu":
			break
		await _wait(1.0)
		if shots < 8:
			await _snap("%s_loppu_%d" % [nimi, shots])
			shots += 1
	if hyva:
		_ok(g._mitali != "", "A4 hyvästä ammunnasta mitali (%d p, %s)" % [g.score(), g.grade()])
	else:
		_ok(g._mitali == "" and g.grade() == "Uusinta ensi kertauksessa", "A5 ohi ammuttu: ei mitalia, huuti (%d p, %s)" % [g.score(), g.grade()])
	_ok(g.phase == "tulos", "A4 tulosruutu (vaihe %s)" % g.phase)
	await _snap("%s_tulos" % nimi)
	g.advance()
	await _frames(20)
	_ok(main._ammunta_game == null, "A8 harjoitus päättyi")


## A6: laukaus ennen TULTA-käskyä ja ilman kuulosuojaimia keskeyttävät.
func _rike() -> void:
	var g: CanvasLayer = _game()
	g.auto = true
	for i in 3:
		g.advance()
		await _frames(5)
	await _until(func() -> bool: return g.phase == "lataa", 8.0)
	g.load_gun()
	g.shoot()  # vaihe "valmis": ennen TULTA
	_ok(g.phase == "rike" and g._rike.contains("tulikomentoa"), "A6 laukaus ennen TULTA-käskyä = rike (%s)" % g._rike)
	await _frames(20)
	await _snap("rike")
	g.advance()
	await _frames(20)
	main._ammunta_day = -1
	main.clock_min = 9.0 * 60.0
	main._start_ammunta()
	g = _game()
	g.auto = true
	for i in 3:
		g.advance()
		await _frames(5)
	await _until(func() -> bool: return g.phase == "lataa", 8.0)
	g.load_gun()
	await _until(func() -> bool: return g.phase == "ammunta", 6.0)
	g.shoot()  # ei suojaimia
	_ok(g.phase == "rike" and g._rike.contains("kuulosuoj"), "A6 laukaus ilman kuulosuojaimia = rike (%s)" % g._rike)
	g.advance()
	await _frames(20)


## A7: makuu ja pysty: läpimenot (maa, kivääri, muut hahmot), kivääri silmän edessä, kuvat sivulta ja ylhäältä.
func _asento(g: CanvasLayer, ti: int) -> void:
	await _frames(10)
	var me: Node3D = g._people[g.role]
	var gun: Node3D = g._guns[g.role]
	var eye: Vector3 = g.head_eye(g.role)
	var d := (gun.get_meta("silma") as Vector3).distance_to(eye)
	_ok(d < 0.03, "A7 tehtävä %d: tähtäyslinjan silmä %.3f m pään silmästä (poskituki)" % [ti + 1, d])
	var n := Asento.solids(me, g._stage, 2.0)
	_ok(n == 0, "A7 tehtävä %d: pelaajan asennossa läpimenoja %d" % [ti + 1, n])
	for r: String in ["a1", "a2", "a3"]:
		var nn := Asento.solids(g._people[r], g._stage, 2.0)
		_ok(nn == 0, "A7 tehtävä %d: %s läpimenoja %d" % [ti + 1, r, nn])
	# Kuvat sivulta, edestä ja ylhäältä.
	var c: Vector3 = me.global_position
	var mode: String = g._cam_mode
	var views := [["sivu", c + Vector3(2.4, 0.6, -0.8), c + Vector3(0, 0.3, -0.8)], ["edesta", c + Vector3(0.5, 0.7, -3.4), c + Vector3(0, 0.4, -0.8)],
		["ylha", c + Vector3(0.01, 3.2, -0.8), c + Vector3(0, 0, -0.8)], ["taka", c + Vector3(-1.2, 1.0, 1.8), c + Vector3(0, 0.4, -0.6)]]
	if ti == 2:
		views = [["sivu", c + Vector3(2.6, 1.5, 0.2), c + Vector3(0, 1.3, 0)], ["edesta", c + Vector3(-0.6, 1.6, -2.6), c + Vector3(0, 1.4, 0)],
			["ylha", c + Vector3(0.01, 4.0, 0), c + Vector3(0, 0, 0)], ["taka", c + Vector3(-1.5, 1.7, 2.2), c + Vector3(0, 1.3, 0)]]
	for v: Array in views:
		g._cam_eye = v[1]
		g._cam_look = v[2]
		g._cam_fov = 40.0
		g._cam_mode = "testi"
		await _frames(3)
		await _snap("t%d_asento_%s" % [ti + 1, v[0]])
	g._set_cam(mode)
