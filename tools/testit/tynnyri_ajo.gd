extends Node
## Luku 3 Tynnyrisauna pelattuna näppäintapahtumilla (tähtäys asetetaan pelin _yaw/_pitch-arvoilla, huojunta ja puuskat
## ovat päällä). Siirtymät paikasta toiseen ovat teleportteja. Kuvat shot_dir-kansioon, havainnot riveinä "TA ...".
## Ajo: GODOT_AIKARAJA=2400 tools/testit/aja.sh --kiintea scene tynnyri_ajo

const Quests := preload("res://scripts/quests.gd")
const Mokki := preload("res://scripts/mokki.gd")
const TynnyriSauna := preload("res://scripts/tynnyrisauna.gd")

var main
var shot_dir := ""
var frames := 0
var _msg_prev := ""
var _n := 0


func _process(_d: float) -> void:
	frames += 1
	var t: String = main._msg.text if is_instance_valid(main._msg) and main._msg.visible else ""
	if t != _msg_prev and t.strip_edges() != "":
		print("TA viesti: %s" % t.replace("\n", " | "))
	_msg_prev = t


func _f(n := 1) -> void:
	for i in n:
		await get_tree().process_frame


func _ev(a: String, down: bool) -> void:
	var e := InputEventAction.new()
	e.action = a
	e.pressed = down
	Input.parse_input_event(e)


func _tap(a: String) -> void:
	_ev(a, true)
	await _f(2)
	_ev(a, false)
	await _f(3)


func _key(k: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = true
	Input.parse_input_event(e)
	await _f(2)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await _f(3)


func _shot(nimi: String) -> void:
	if shot_dir == "" or DisplayServer.get_name() == "headless":
		return
	_n += 1
	await _f(3)
	await load("res://tools/testit/ruutu.gd").kuva(self, shot_dir.path_join("%02d_%s.png" % [_n, nimi]))


func _go(local: Vector3) -> void:
	var m = main.mokki
	main.walker_out.global_position = m.to_global(Vector3(local.x, m.h(local.x, local.z) + 0.4, local.z))
	main.walker_out.velocity = Vector3.ZERO
	await _f(30)


func _state(mista: String) -> void:
	var a: Array = main.quests.active_step(main.tilat.firsts, main.quest_flag)
	print("TA tila %s: vaihe %s, luottamus %.0f, kello %d:%02d, päivä %d, vihje '%s'" % [mista, a[1].id if not a.is_empty() else "-",
		main.quests.tarina.arvo("luottamus"), int(main.clock_min) / 60 % 24, int(main.clock_min) % 60, main.day, main._hint.text.replace("\n", " | ")])


## Keskustelu auki E:llä ja rivin id valinta nuolilla + Enter; false jos riviä ei ole.
func _talk(who: String, id: String, kuva := "") -> bool:
	await _tap("interact")
	await _f(40)
	if not main._talk_box.is_open():
		print("TA HUOM: keskustelu ei auennut E:llä (%s), vihje '%s'" % [who, main._hint.text])
		return false
	var opts: Array = main._talk_options(main._talk_who)
	print("TA %s valikko: %s" % [main._talk_who, opts.map(func(o: Dictionary) -> String: return "%s%s" % [o.id, "" if o.get("enabled", true) else " (pois)"])])
	if kuva != "":
		await _shot(kuva)
	for i in opts.size():
		if opts[i].id == id:
			for k in 40:
				if main._talk_box._sel == i:
					break
				await _key(KEY_DOWN)
			await _key(KEY_ENTER)
			await _f(60)
			if kuva != "":
				await _shot(kuva + "_vastaus")
			return true
	print("TA HUOM: valintaa %s ei ole" % id)
	return false


func _close() -> void:
	if main._talk_box.is_open():
		await _key(KEY_ESCAPE)
		await _f(30)


func _santtu() -> void:
	var s: Node3D = main.mokki.santtu
	main.walker_out.global_position = s.global_position + Vector3(0, 0.4, 1.3)
	main.walker_out.velocity = Vector3.ZERO
	await _f(30)


func _aim(g: Node, p: Vector3) -> void:
	var a: Vector2 = g._aim_to(p)
	g._yaw = a.x
	g._pitch = clampf(a.y, g.pitch_min, g.pitch_max)


func _minigame() -> Node:
	for c in main.mokki.get_children():
		if c.has_method("_say_kind"):
			return c
	return null


# --- Tervahauta --------------------------------------------------------------------------------------------------------

func _terva(passiivinen: bool) -> void:
	await _go(Mokki.TERVA_LOCAL + Vector3(0, 0, 2.6))
	_state("tervahaudalla")
	await _shot("terva_paikka")
	await _tap("interact")
	await _f(60)
	var g := _minigame()
	if g == null:
		print("TA VIKA? tervahauta ei auennut, viesti '%s'" % main._msg.text)
		return
	var t0 := frames
	await _shot("terva_alku")
	var yrit := 0
	while g.phase == "stack" and yrit < 80:
		yrit += 1
		var cr: int = g._cur_ring()
		for s: Dictionary in g._stumps:
			if not s.done and s.ring == cr:
				_aim(g, s.base + Vector3(0, 0.35, 0))
				await _f(8)
				await _tap("interact")
				await _f(12)
				break
		if yrit == 8:
			await _shot("terva_pino_kesken")
	print("TA terva: pino %d painallusta, vaihe %s, mouse_mode %d" % [yrit, g.phase, Input.mouse_mode])
	if g.phase == "stack":
		print("TA VIKA? pinoaminen jumissa")
		g._quit()
		return
	await _f(60)
	await _shot("terva_turve_alku")
	yrit = 0
	while g.phase == "turf" and yrit < 80:
		yrit += 1
		for s: Dictionary in g._turfs:
			if not s.done:
				_aim(g, s.pos)
				await _f(8)
				await _tap("interact")
				await _f(12)
				break
	print("TA terva: turpeet %d painallusta, vaihe %s" % [yrit, g.phase])
	await _shot("terva_sytytys")
	_aim(g, Vector3(0, g.DOME_H, 0))
	await _f(10)
	_ev("interact", true)
	var w := 0
	while g.phase == "light" and w < 600:
		_aim(g, Vector3(0, g.DOME_H, 0))
		await _f()
		w += 1
	_ev("interact", false)
	print("TA terva: sytytys %.1f s, vaihe %s" % [w / 60.0, g.phase])
	var kuvat := 0
	var toimet := 0
	while g.phase == "watch":
		if not passiivinen and g._act_cd <= 0.0:
			if g.heat > 0.58:
				_aim(g, g._turfs[g._flares[0].slot].pos if not g._flares.is_empty() else Vector3(0, 0.7, 0))
				await _f(6)
				await _tap("interact")
				toimet += 1
			elif g.heat < 0.47:
				_aim(g, g._holes[g._hole_i].pos if g._hole_i >= 0 else Vector3(0, 0.5, 0))
				await _f(6)
				await _tap("bell")
				toimet += 1
		if kuvat < 3 and g.watch_t > [8.0, 30.0, 55.0][kuvat]:
			kuvat += 1
			await _shot("terva_vahti_%d" % kuvat)
		await _f()
	await _f(60)
	await _shot("terva_tulos")
	print("TA terva %s: tulos %s, lämpö %.2f, %.0f l (mittari), toimia %d, kesto %.0f s" % ["passiivinen" if passiivinen else "hoidettu",
		g.result, g.heat, g.tar / g.WATCH_S * g.BARREL_L, toimet, (frames - t0) / 60.0])
	w = 0
	while is_instance_valid(g) and w < 900:
		if w % 120 == 119:
			await _tap("interact")
		await _f()
		w += 1
	if is_instance_valid(g):
		await _tap("mount")
	await _f(60)
	print("TA terva jälkeen: saunalle %d l, rahaa %.0f, lippu %s" % [main.tynnyri.terva, main.money, main.quest_flag("tynnyri_terva")])


# --- Sahaus -----------------------------------------------------------------------------------------------------------

func _sahaus() -> void:
	await _go(Mokki.PUU_SAW_LOCAL + Vector3(-1.0, 0, 0.4))
	_state("sahapukilla")
	await _shot("saha_vihje")
	await _tap("bell")
	await _f(60)
	var g := _minigame()
	if g == null or not g.lauta:
		print("TA VIKA? lautasahaus ei auennut Q:lla, vihje '%s'" % main._hint.text)
		return
	var t0 := frames
	var yrit := 0
	while not main.tynnyri.laudat_ok() and yrit < 30:
		yrit += 1
		var w := 0
		while g._phase != "mark" and w < 300:
			await _f()
			w += 1
		var target := Vector3(0, g._top(), maxf(g.MIN_CUT_Z + 0.01, g._end_z - 0.5))
		for k in 30:
			_aim(g, target)
			await _f()
		if yrit == 1:
			await _shot("saha_merkkaus")
		var pituus: float = g._end_z - g._ray_plane(g._top()).z
		await _tap("interact")
		if g._phase != "saw":
			print("TA saha: merkkaus ei alkanut (pituus %.2f, end_z %.2f, viesti '%s')" % [pituus, g._end_z, g._task.text])
			continue
		var suunta := "forward"
		var alku := frames
		while g._phase == "saw" and frames - alku < 1800:
			if g._s >= 0.2:
				suunta = "back"
			elif g._s <= -0.2:
				suunta = "forward"
			_ev("forward", suunta == "forward")
			_ev("back", suunta == "back")
			_ev("right", g._tilt < -0.03)
			_ev("left", g._tilt > 0.03)
			await _f()
			if yrit == 2 and frames - alku == 90:
				await _shot("saha_sahaus")
		for a in ["forward", "back", "left", "right"]:
			_ev(a, false)
		print("TA saha lauta %d: %.1f s, pituus %.2f m, kelpasi %s, vinous %.3f, saunalle %d" % [yrit, (frames - alku) / 60.0,
			g.last_len, g.last_ok, g._crook / maxf(g._travel, 0.001), main.tynnyri.laudat])
		await _f(60)
	await _shot("saha_valmis")
	print("TA saha: %d yritystä, %.0f s, lippu %s" % [yrit, (frames - t0) / 60.0, main.quest_flag("tynnyri_laudat")])
	await _tap("mount")
	await _f(60)


# --- Isäntä ja kuljetus -----------------------------------------------------------------------------------------------

func _isanta() -> void:
	var k: Node3D = main.mokki.kaisua
	main.walker_out.global_position = k.to_global(k.isanta.position + Vector3(1.6, 0.4, 0.0))
	main.walker_out.velocity = Vector3.ZERO
	await _f(30)


func _kuljetus() -> void:
	await _isanta()
	_state("isännällä")
	await _talk("isanta_kaisua", "isanta_vanteet", "isanta_vanteet")
	await _close()
	await _f(60)
	await _isanta()
	await _talk("isanta_kaisua", "isanta_tynnyri_vie", "isanta_vie")
	await _close()
	var w := 0
	while not main.cutscene.busy and w < 600:
		await _f()
		w += 1
	if not main.cutscene.busy:
		print("TA VIKA? kuljetus ei alkanut")
		return
	var t0 := frames
	while main.cutscene.busy and frames - t0 < 9000:
		if (frames - t0) % 240 == 180:
			await _shot("kuljetus")
		await _f()
	print("TA kuljetus: %.0f s, perillä %s" % [(frames - t0) / 60.0, main.tynnyri.kuljetettu])
	await _f(90)


# --- Korjaus ----------------------------------------------------------------------------------------------------------

func _klik(g: Node, p: Vector3) -> void:
	_aim(g, p)
	g._update_camera(0.0)
	await _f(3)
	await _tap("interact")


func _pinta(g: Node, k: int, z: float, lift := 0.03) -> Vector3:
	var a: float = k * g.STEP
	return Vector3(cos(a) * (g.R + lift), g.CY + sin(a) * (g.R + lift), z)


func _korjaus() -> void:
	await _santtu()
	_state("ennen korjausta")
	if not await _talk("santtu", "tynnyri_korjaa", "santtu_korjaa"):
		return
	await _close()
	var w := 0
	while main._tynnyri_peli == null and w < 900:
		await _f()
		w += 1
	var g: Node = main._tynnyri_peli
	if g == null:
		print("TA VIKA? korjauspeli ei alkanut")
		return
	await _f(150)
	var t0 := frames
	await _shot("korjaus_alku")
	for i in g._laho.size():
		var l: Dictionary = g._laho[i]
		var n := 0
		while l.vaannot < 3 and n < 12:
			await _klik(g, _pinta(g, l.k, l.z))
			await _f(30)
			n += 1
		print("TA korjaus laho %d: %d painallusta, väännöt %d, virheet %d" % [i, n, l.vaannot, g.virheet])
	await _f(60)
	await _shot("korjaus_irti")
	for pi in g._paikat.size():
		var p: Dictionary = g._paikat[pi]
		var v0: int = g.virheet
		var n := 0
		for j in 2:
			await _klik(g, _pinta(g, p.k, p.z + (0.0 if j == 0 else 0.05)))
			await _f(30)
			for nl: Dictionary in p.naulat:
				if nl.lauta != j:
					continue
				var tries := 0
				while nl.lyonnit < 2 and tries < 10:
					await _klik(g, g.to_local((nl.node as Node3D).global_position))
					await _f(20)
					tries += 1
				n += tries
			if pi == 0 and j == 0:
				await _shot("korjaus_naula")
		print("TA korjaus paikka %d: naulaniskuja %d, virheitä +%d, lyönnit %s, vaihe %s" % [pi, n, g.virheet - v0, p.naulat.map(func(x: Dictionary) -> int: return x.lyonnit), g.vaihe])
	await _f(60)
	await _shot("korjaus_laudat")
	if g.vaihe != "vanteet":
		print("TA VIKA? laudat jäivät kesken")
		g._quit()
		return
	var c: Vector3 = g.KASA + g.KASA_VANTEET
	var gy: float = g.ground_y(Vector2(c.x + 1.0, c.z))
	for vi in 2:
		var n := 0
		while not g._vanne_paalla and n < 6:
			await _klik(g, Vector3(c.x + 1.0, gy + 0.04, c.z))
			await _f(60)
			n += 1
		if vi == 0:
			await _shot("korjaus_vanne")
		var tries := 0
		while g._vanteet[vi].kireys < g.KIREYS_OK.x + 0.03 and tries < 25:
			await _klik(g, g.pultti_nyt())
			await _f(12)
			tries += 1
		await _tap("bell")
		await _f(60)
		print("TA korjaus vanne %d: nosto %d, kiristys %d, kireys %.2f, lukossa %s, virheet %d" % [vi, n, tries, g._vanteet[vi].kireys, g._vanteet[vi].lukossa, g.virheet])
	if g.vaihe != "terva":
		print("TA VIKA? vanteet jäivät kesken, vaihe %s" % g.vaihe)
		g._quit()
		return
	await _f(150)
	await _shot("korjaus_terva_alku")
	var keys: Array = g._solut.keys()
	keys.sort()
	var kierros := 0
	while g.vaihe == "terva" and kierros < 3:
		kierros += 1
		for key: Vector2i in keys:
			if g.vaihe != "terva":
				break
			if g._solut[key].peitto >= 0.9:
				continue
			_aim(g, _pinta(g, TynnyriSauna.KYLKI[key.x], -1.6 + (key.y + 0.5) * g.TERVA_SOLU))
			_ev("interact", true)
			await _f(42)
			_ev("interact", false)
			await _f(3)
			if key == keys[keys.size() / 2]:
				await _shot("korjaus_terva_kesken")
		print("TA korjaus terva kierros %d: peitto %.2f, virheet %d" % [kierros, g._terva_peitto(), g.virheet])
	if g.vaihe != "kiuas":
		print("TA VIKA? terva jäi kesken")
		g._quit()
		return
	await _f(120)
	await _shot("korjaus_kiuas")
	await _klik(g, g._piippu_paikka())
	await _f(60)
	await _klik(g, Vector3(0.05, g.CY - 0.15, g.OVI_Z))
	await _f(60)
	await _shot("korjaus_ovi")
	for i in 4:
		if g.vaihe != "kiuas":
			break
		await _klik(g, Vector3(0.1, g.CY - 0.5, g.KIUAS_Z))
		await _f(30)
	await _f(60)
	await _shot("korjaus_tuli")
	print("TA korjaus valmis %s: tähdet %d, virheet %d, kesto %.0f s (täydellisellä tähtäyksellä)" % [g.valmis, g.tahdet, g.virheet, (frames - t0) / 60.0])
	w = 0
	while (main._tynnyri_peli != null or main.state == "minigame" or main.cutscene.busy) and w < 2400:
		await _f()
		w += 1
	await _f(90)


# --- Löylyt ja avaimet ------------------------------------------------------------------------------------------------

func _loylyt() -> void:
	await _santtu()
	_state("ennen löylyjä")
	if not await _talk("santtu", "tynnyri_loylyt", "santtu_loylyt"):
		return
	await _close()
	var w := 0
	while not main.cutscene.busy and w < 900:
		await _f()
		w += 1
	var t0 := frames
	var viime := ""
	while (main.cutscene.busy or main._talk_box.is_open() or main._tynnyri_vaihe != "") and frames - t0 < 36000:
		if main._tynnyri_vaihe != viime:
			viime = main._tynnyri_vaihe
			print("TA löylyt vaihe '%s' @ %.0f s" % [viime, (frames - t0) / 60.0])
		if (frames - t0) % 600 == 300:
			await _shot("loylyt")
			print("TA löylyt ohje: '%s' | '%s'" % [main._hint.text, main._msg.text])
		if main._talk_box.is_open():
			var ids: Array = main._talk_options(main._talk_who).map(func(o: Dictionary) -> String: return o.id)
			await _talk_open_choose(ids)
		elif (frames - t0) % 180 == 90:
			await _tap("interact")
		await _f()
	print("TA löylyt: %.0f s, lippu %s, vaihe '%s'" % [(frames - t0) / 60.0, main.quests.tarina.lippu("tynnyrisauna_tehty"), main._tynnyri_vaihe])
	await _f(90)


func _talk_open_choose(ids: Array) -> void:
	print("TA %s kysyy: %s" % [main._talk_who, ids])
	await _shot("kysymys")
	for i in ids.size():
		if String(ids[i]).ends_with("_ei"):
			for k in 40:
				if main._talk_box._sel == i:
					break
				await _key(KEY_DOWN)
			break
	await _key(KEY_ENTER)
	await _f(60)


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	var m = main.mokki
	m.ensure_built()
	tw = 0
	while not m.kaisua.built and tw < 3000:
		await get_tree().process_frame
		tw += 1
	m.kaisua.rain_force = 0.0
	main._ensure_mopo_trip()
	var q0 = main.quests
	main.quests = Quests.new()
	main.quests.tarina.lahteet = q0.tarina.lahteet
	for f in ["santtu", "arki_kahvi", "arki_halko", "arki_kalja", "savusauna_loylyt", "maatila_kaisua_isanta", "maatila_kaisua_niitto",
			"maatila_kaisua_karhous", "maatila_kaisua_paalaus", "maatila_kaisua_latoon", "maatila_kaisua_puinti", "maatila_kaisua_kuivuri",
			"maatila_kaisua_paalikauppa"]:
		main.tilat.first(f, 0.0)
	for l in ["ilta_esitelty", "ilta_auki", "yo_1", "heippalappu", "hommat_3pv", "hommat_ok"]:
		main.quests.tarina.aseta_lippu(l)
	main.quests.heard["m_kaisua"] = true
	main.quests.tarina.aseta("luottamus", 35.0)
	main.mokki.sauna_fixed = true
	main.tynnyri = TynnyriSauna.new()
	main.day = 8
	main.clock_min = 9.0 * 60.0
	await _f(30)
	var start := frames
	var osa := OS.get_environment("TA_ALKU")  # "korjaus": tarvikkeet valmiina suoraan korjaukseen
	if osa == "korjaus":
		main.quests.heard["t_alku"] = true
		main.quests.tarina.aseta_lippu("tynnyri_kuultu")
		main.quests.tarina.aseta_lippu("kaisua_vanteet")
		main.tynnyri.terva = TynnyriSauna.TERVA_L
		main.tynnyri.laudat = TynnyriSauna.LAUDAT
		main.tynnyri.kuljetettu = true
		main._tynnyri_nakyma()
		await _f(60)
	else:
		await _santtu()
		_state("alku")
		await _talk("santtu", "mitas_nyt", "santtu_vihje")
		await _close()
		await _f(60)
		await _santtu()
		await _talk("santtu", "mitas_nyt", "santtu_vihje2")
		await _close()
		await _tap("journal")
		await _f(60)
		await _shot("paivakirja_alku")
		await _tap("journal")
		await _f(30)
		print("TA terva merkitty %s" % main.terva_merkitty)
		await _terva(false)
		if main.tynnyri.terva < TynnyriSauna.TERVA_L:
			print("TA HUOM: terva ei riittänyt, uusi poltto")
			main.day += 1
			await _terva(false)
		await _sahaus()
		await _kuljetus()
	await _korjaus()
	_state("korjauksen jälkeen")
	await _loylyt()
	_state("lopussa")
	await _santtu()
	await _tap("interact")
	await _f(60)
	print("TA lopussa: keskustelu '%s', avaimet %s, näytös %d" % [main._talk_box.is_open(), main.quests.tarina.lippu("mopo_avaimet"), main.quests.tarina.naytos])
	await _shot("loppu_santtu")
	await _close()
	await _tap("journal")
	await _f(60)
	await _shot("paivakirja_loppu")
	await _tap("journal")
	if osa == "":
		main.day += 1
		await _terva(true)
	print("TA valmis, peliaikaa %.0f s" % ((frames - start) / 60.0))
	main.quests = q0
