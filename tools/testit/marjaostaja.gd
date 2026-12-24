extends Node
## Vaalan marjanostaja K-Market Tervaportin pihalla (vaala.gd _build_marjaostaja, main.gd _ostaja_*).
## Ajo: aja.sh scene marjaostaja  (kuvat <polku>_mo_*.png).
## Tarkistaa: koju pihan ruuduissa kaupan ovesta kaukana, vihje ja aukiolo (aamulla kiinni, iltapäivällä auki), päivän
## hinnat (vaihteluväli, sama koko päivän), roskat poiminnasta (_pick_done, räpellykset painotettuna), punnitus kiloina
## roskat vähennettynä (marjat) ja ilman (sienet), perkaus (aika ja roskat), raha ansiona ja tallennus.
## Kuvat: koju ajokaistalta, vaaka ja ostaja lähempää, puhe auki.

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("MO OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_mo_" + suffix + ".png")
	return "user://mo_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, _path(suffix))
	print("kuva ", suffix)


func _cam(from: Vector3, at: Vector3, fov := 60.0) -> Camera3D:
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.fov = fov
	cam.look_at_from_position(from, at)
	cam.current = true
	return cam


## Punnitus näkyy (marjavaaka.gd): ämpäri nousee lavetille ja osoitin asettuu kiloihin. Kuva nostosta ja lukemasta läheltä.
func _punnitus(vaaka: Node3D, laji: String, kg: float) -> void:
	while vaaka._t >= 0.0 and vaaka._t < 0.3:
		await get_tree().process_frame
	await _snap("punnitus_%s_nosto" % laji)
	while vaaka.is_processing():
		await get_tree().process_frame
	print("MO punnitus %s: osoitin %.2f kg (odotus %.2f), ämpäri vaa'alla %s" % [laji, vaaka.naytto, kg, vaaka.ampari_vaalla()])
	_ok(vaaka.ampari_vaalla() and absf(vaaka.naytto - kg) < 0.01 and absf(vaaka._osoitin.rotation.z + TAU * kg / vaaka.TAYSI) < 0.01, "punnitus näkyy: " + laji)
	await _snap("punnitus_" + laji)
	var g := vaaka.global_transform
	var cam := _cam(g * Vector3(0.45, 1.35, 1.0), g * Vector3(0, 0.62, -0.05), 55.0)
	await _frames(3)
	await _snap("punnitus_%s_lahi" % laji)
	cam.queue_free()
	if is_instance_valid(main._ostaja_cam):
		main._ostaja_cam.current = true


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	main.tilat.add("humala", -1.0)
	main._test_mopo("vaala")
	await _frames(30)
	var vl: Node3D = main.mopo_trip.vaala
	for car in main.mopo_trip._cars:
		car.process_mode = Node.PROCESS_MODE_DISABLED
		car.visible = false
	_ok(is_instance_valid(vl.marja_ostaja) and vl.marja_ostaja_door != Vector3.ZERO, "koju rakennettu")
	if not is_instance_valid(vl.marja_ostaja):
		return
	var dp: Vector3 = vl.marja_ostaja_door
	var kauppa: float = Vector2(dp.x - vl.kmarket_door.x, dp.z - vl.kmarket_door.z).length()
	print("MO ovi %s, kaupan ovesta %.1f m, vaaka %s" % [dp.round(), kauppa, vl.marja_vaaka.round()])
	_ok(kauppa > 8.0, "koju pihan toisessa päässä (%.1f m kaupan ovesta)" % kauppa)
	# Vihje ja aukiolo kävellen kojulle.
	main.clock_min = 15.0 * 60.0
	if main.mopo_trip.on_foot == null:
		main.mopo_trip.mopo.position = dp + Vector3(0, 0.8, 4.0)
		await _frames(4)
		main._mopo_dismount()
	await _frames(10)
	main.walker_out.global_position = vl.to_global(dp + Vector3(0, 0.6, 0))
	main.walker_out.velocity = Vector3.ZERO
	await _frames(20)
	print("MO vihje klo 15 '%s'" % main.mopo_trip.hint)
	_ok(main.mopo_trip.hint.contains("Marjanostaja: punnitus"), "vihje auki ollessa")
	main.clock_min = 9.0 * 60.0
	await _frames(10)
	print("MO vihje klo 9 '%s'" % main.mopo_trip.hint)
	_ok(main.mopo_trip.hint.contains("punnitus klo 14–20"), "vihje kiinni ollessa")
	main._on_vaala_door("marjaostaja")
	await _frames(2)
	_ok(not main._talk_box.is_open(), "aamulla ei puhetta")
	# V-320: aamulla auto, pöytä ja Toivo ovat poissa, kyltti jää (vaala.gd set_marjaostaja, main.gd _vaala_logic).
	_ok(vl._marja_koju != null and not vl._marja_koju.visible, "klo 9 koju poissa")
	# Kuvat: koju ajokaistalta ja vaaka lähempää. Ostajan katse = ajokaistalle (hahmon etu -Z).
	var bp: Vector3 = vl.marja_ostaja.global_position
	var fwd: Vector3 = -vl.marja_ostaja.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	var mw: Vector3 = main.walker_out.global_position
	main.walker_out.global_position = mw + fwd * 6.0 + right * 6.0  # pelaaja pois kuvasta
	await _frames(4)
	var cam := _cam(bp + fwd * 7.0 + right * 2.2 + Vector3(0, 2.0, 0), bp + fwd * 0.8 + right * 1.0 + Vector3(0, 1.1, 0), 62.0)
	await _frames(8)
	await _snap("koju_kiinni")
	main.clock_min = 15.0 * 60.0
	await _frames(6)
	_ok(vl._marja_koju.visible, "klo 15 koju paikalla")
	await _snap("koju")
	var vg: Vector3 = vl.to_global(vl.marja_vaaka)
	cam.queue_free()
	cam = _cam(vg + fwd * 2.1 + right * 0.6 + Vector3(0, 0.45, 0), (vg + bp) / 2.0 + Vector3(0, 0.15, 0), 50.0)
	await _frames(8)
	await _snap("vaaka")
	cam.queue_free()
	main.walker_out.global_position = mw
	await _frames(4)
	# Päivän hinnat: vaihteluväli perushinnasta ja sama koko päivän.
	var hinnat_ok := true
	for k in main.OSTAJA_KG:
		var hh: float = main._ostaja_hinta(k)
		var base: float = main.OSTAJA_KG[k]
		if hh < base * 0.85 - 0.03 or hh > base * 1.15 + 0.03 or hh != main._ostaja_hinta(k):
			hinnat_ok = false
		print("MO hinta %s %.2f mk/kg (perus %.2f)" % [k, hh, base])
	_ok(hinnat_ok, "päivän hinnat perushinnan ±15 % sisällä ja pysyvät")
	var d0: int = main.day
	main.day = d0 + 1
	var huomenna: float = main._ostaja_hinta("puolukka")
	main.day = d0
	print("MO puolukka tänään %.2f, huomenna %.2f" % [main._ostaja_hinta("puolukka"), huomenna])
	# Roskat poiminnasta: räpellykset lisäävät, ämpärin osuus painotetaan litroilla.
	var bucket0: Dictionary = main.bucket.duplicate()
	var roska0: float = main.marja_roska
	main.bucket.clear()
	main.marja_roska = 0.0
	var l: int = main.FORAGE_GOODS["mustikka"].liters
	main._pick_spot = {"kind": "mustikka", "taken": false, "regrow": 0, "node": null}
	main._pick_fumbles = 3
	main._pick_done()
	var r1: float = main.marja_roska
	main._pick_spot = {"kind": "mustikka", "taken": false, "regrow": 0, "node": null}
	main._pick_fumbles = 0
	main._pick_done()
	var r2: float = main.marja_roska
	var odot1: float = main.ROSKA_POHJA + 3 * main.ROSKA_RAPELLYS
	var odot2: float = (odot1 * l + main.ROSKA_POHJA * l) / (2.0 * l)
	print("MO roskat: 3 räpellystä %.3f (odotus %.3f), puhdas poiminta perään %.3f (odotus %.3f), ämpäri %s" % [r1, odot1, r2, odot2,
		str(main.bucket)])
	_ok(absf(r1 - odot1) < 0.001 and absf(r2 - odot2) < 0.001 and int(main.bucket.get("mustikka", 0)) == 2 * l,
		"roskat poiminnasta painotettuna")
	# Myynti: puhe auki, valikko, punnitus kiloina, perkaus ja sienet ilman roskavähennystä.
	main.bucket = {"puolukka": 4, "mustikka": 2, "kantarelli": 3, "herkkutatti": 1}
	main.marja_roska = 0.15
	var money0: float = main.money
	main._on_vaala_door("marjaostaja")
	await _frames(6)
	_ok(main._talk_box.is_open() and main._talk_who == "marjaostaja", "iltapäivällä puhe auki")
	var opts: Array = main._talk_options()
	var tekstit: Array = opts.map(func(o): return o.text)
	print("MO valikko %s" % str(tekstit))
	print("MO info '%s'" % main._ostaja_info())
	_ok(opts.any(func(o): return o.id == "ostaja_perkaa") and ["puolukka", "mustikka", "kantarelli", "herkkutatti"].all(
		func(k): return opts.any(func(o): return o.id == "ostaja_" + k)), "valikossa perkaus ja jokainen laji")
	await _frames(4)
	_ok(is_instance_valid(main._ostaja_cam) and main._ostaja_cam.current, "puhekamera kojulla")
	var vaaka: Node3D = vl.marja_punnitus
	_ok(vaaka._ampari.visible and not vaaka.ampari_vaalla(), "ämpäri odottaa vaa'an vieressä")
	await _snap("puhe")
	var odota_mk := func(k: String, roska: float) -> float:
		return snappedf(int(main.bucket[k]) * float(main.TIHEYS[k]) * main._ostaja_hinta(k) * (1.0 - roska), 0.05)
	var m_must: float = odota_mk.call("mustikka", 0.15)
	main._talk_choose("ostaja_mustikka")
	var saatu: float = main.money - money0
	print("MO mustikat 2 l roskaisena: +%.2f mk (odotus %.2f)" % [saatu, m_must])
	_ok(absf(saatu - m_must) < 0.001 and not main.bucket.has("mustikka"), "mustikat punnittu, roskat hinnasta pois")
	await _punnitus(vaaka, "mustikka", 2.0 * float(main.TIHEYS.mustikka))
	var clock0: float = main.clock_min
	main._talk_choose("ostaja_perkaa")
	print("MO perkaus: roskat %.3f, aikaa %.0f min" % [main.marja_roska, main.clock_min - clock0])
	_ok(absf(main.marja_roska - main.ROSKA_POHJA) < 0.001 and absf(main.clock_min - clock0 - main.OSTAJA_PERKAUS_MIN) < 0.5,
		"perkaus vie ajan ja roskat")
	_ok(not main._talk_options().any(func(o): return o.id == "ostaja_perkaa"), "perattuja ei perata uudestaan")
	var m_puol: float = odota_mk.call("puolukka", main.ROSKA_POHJA)
	var m_kant: float = odota_mk.call("kantarelli", 0.0)
	var m_tatti: float = odota_mk.call("herkkutatti", 0.0)
	var m1: float = main.money
	main._talk_choose("ostaja_puolukka")
	await _punnitus(vaaka, "puolukka", 4.0 * float(main.TIHEYS.puolukka))
	var m2: float = main.money
	main._talk_choose("ostaja_kantarelli")
	await _punnitus(vaaka, "kantarelli", 3.0 * float(main.TIHEYS.kantarelli))
	var m3: float = main.money
	main._talk_choose("ostaja_herkkutatti")
	var m4: float = main.money
	print("MO puolukat +%.2f (%.2f), kantarellit +%.2f (%.2f), tatit +%.2f (%.2f), ämpäri %s" % [m2 - m1, m_puol, m3 - m2, m_kant,
		m4 - m3, m_tatti, str(main.bucket)])
	_ok(absf(m2 - m1 - m_puol) < 0.001 and absf(m3 - m2 - m_kant) < 0.001 and absf(m4 - m3 - m_tatti) < 0.001 and main.bucket.is_empty(),
		"puolukat ja sienet punnittu (sienistä ei roskavähennystä)")
	# Litralta noin kaksi kertaa Eilan hinta (Eila ostaa kylässä halvemmalla).
	for k in main.EILA_HINTA:
		var vaala_l: float = float(main.TIHEYS[k]) * float(main.OSTAJA_KG[k])
		print("MO litrahinta %s: Vaala %.2f, Eila %.2f (%.1f×)" % [k, vaala_l, main.EILA_HINTA[k], vaala_l / main.EILA_HINTA[k]])
		if vaala_l < main.EILA_HINTA[k] * 1.5:
			_vika("Vaalan litrahinta %s ei ole selvästi Eilaa korkeampi" % k)
	_ok(not main._talk_options().any(func(o): return String(o.id).begins_with("ostaja_")), "tyhjällä ämpärillä ei punnittavaa")
	var cfg := ConfigFile.new()
	cfg.load(main.SAVE_PATH)
	_ok(absf(float(cfg.get_value("peli", "roska", -1.0)) - main.marja_roska) < 0.001, "roskat tallessa")
	main._talk_box.close()
	await _frames(4)
	_ok(not is_instance_valid(main._ostaja_cam), "puhekamera pois puheen jälkeen")
	_ok(not vaaka._ampari.visible and vaaka._osoitin.rotation.z == 0.0, "vaaka tyhjä puheen jälkeen")
	main.bucket = bucket0
	main.marja_roska = roska0
	print("MO valmis, vikoja %d" % vikoja)
