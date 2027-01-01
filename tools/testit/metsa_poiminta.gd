extends Node
## Marjojen ja sienten poiminta metsässä ja suolla (main.gd _forage_logic, _sieni_haku, _tatti_tutki, metsan_antimet.gd).
## Ajo: aja.sh scene metsa_poiminta --nopea --osa=<osa>  (kuvat <polku>_mp_*.png). Osat rinnakkain omilla kansioillaan:
## paikat  = paikat kartalla (vanhat 12 ennallaan, tatit, hillat soilla), sappitattien arvonta, kasvu, tallennus, kartat, reppu
## poiminta = kello, hyttyset ja myrkky, poimuri ja käsin poiminta, hilla suolla (kuvat vaiheista)
## sienet  = tuoksu, haku katsomalla ja seisomalla, lähikuva, otto ja jättö (kuvat piilosta, löydöstä ja lähikuvista)
## kamera  = poimijan oma kamera jokaisella paikalla: ei puita paikan aukossa (V-647)
## ostajat = sappitatti pannulla, Eilalla ja Toivolla, Eilan tavarat, valikkojen kuvat

const Mokki := preload("res://scripts/mokki.gd")

## Alkuperäiset paikat: tallennus viittaa niihin järjestysnumerolla. Kuudes oli Kaisuan konevajan lattialla (-190,73) ja siirtyi metsään.
const VANHAT := [[Vector2(-37.73, -43.15), "kantarelli"], [Vector2(-67.81, -16.15), "kantarelli"],
	[Vector2(117.92, 16.32), "puolukka"], [Vector2(110.34, -18.11), "kantarelli"], [Vector2(35.46, 11.01), "puolukka"],
	[Vector2(-167.55, 127.80), "mustikka"], [Vector2(-31.65, -75.99), "mustikka"], [Vector2(-37.88, 43.32), "puolukka"],
	[Vector2(83.16, -62.79), "kantarelli"], [Vector2(50.88, -17.5), "mustikka"], [Vector2(191.8, 97.7), "mustikka"],
	[Vector2(52.32, -68.44), "puolukka"]]

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("MP OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_mp_" + suffix + ".png")
	return "user://mp_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


## Valinnalla --nopea ruutu piirretään vain kuvia varten.
func _snap(suffix: String) -> void:
	main._testi_hud = true  # testikohtauksissa käyttöliittymä on piilossa, mutta vihjeet ja viestit kuuluvat kuvaan
	main._hud.visible = true
	await _frames(2)
	var piirto := RenderingServer.render_loop_enabled
	RenderingServer.render_loop_enabled = true
	get_viewport().disable_3d = false
	await _frames(2)
	await load("res://tools/testit/ruutu.gd").piirra(self)
	get_viewport().get_texture().get_image().save_png(_path(suffix))
	RenderingServer.render_loop_enabled = piirto
	get_viewport().disable_3d = not piirto
	print("kuva ", suffix, " ", Time.get_ticks_msec() / 1000, " s")


func _paina(action: String) -> void:
	await get_tree().process_frame
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await get_tree().process_frame


## Odottaa pelin aikaa (s).
func _odota(s: float) -> void:
	var el := 0.0
	while el < s:
		await get_tree().process_frame
		el += get_process_delta_time()


func _until(cond: Callable, s: float) -> bool:
	var el := 0.0
	while not cond.call() and el < s:
		await get_tree().process_frame
		el += get_process_delta_time()
	return cond.call()


func _paikka(kind: String, n := 0) -> Dictionary:
	return main.mokki_forage.filter(func(f: Dictionary) -> bool: return f.kind == kind)[n]


## Kävelijä paikan viereen, kasvot paikkaan päin (kävelijän etu on -Z).
func _viereen(f: Dictionary, d := 1.6, kulma := 0.0) -> void:
	var w = main.walker_out
	var s := Vector3(sin(kulma), 0.0, cos(kulma)) * d
	var l: Vector3 = main.mokki.to_local(f.pos + s)
	l.y = Mokki.h(l.x, l.z) + 0.15
	w.global_position = main.mokki.to_global(l)
	w.velocity = Vector3.ZERO
	w.speed = 0.0
	w.stamina = 100.0
	w.rotation.y = kulma - 0.55  # vähän sivuun, ettei selkä peitä paikkaa
	CamCtl.yaw = 0.0
	w.activate_camera()
	for i in 12:
		await get_tree().physics_frame


## Marjojen poiminta loppuun kyykkimällä. Palauttaa painallukset.
func _poimi_marjat(f: Dictionary, nappi := "interact", kuva := "") -> int:
	await _paina(nappi)
	var n := 0
	while not f.taken and main._pick_t >= 0.0 and n < 90:
		await _odota(0.16)
		await _paina("right" if main._pick_down else "left")
		n += 1
		if kuva != "" and n == 3:
			await _odota(0.5)
			await _snap(kuva)
	return n


func run() -> void:
	Engine.max_fps = 60
	await _until(func() -> bool: return not main.cutscene.busy and main.state == "ulkona", 90.0)
	main.mokki.ensure_built()
	await _until(func() -> bool: return main.mopo_trip == null or main.mopo_trip.neittava == null or main.mopo_trip.neittava.built, 200.0)
	main.clock_min = 12.0 * 60.0
	main.bucket.clear()
	main.kori_sappi = 0
	main.hyttysmyrkky = 0
	main.hyttys_day = -1
	main.marjapoimuri = false
	main.tilat.add("stressi", 0.5 - main.tilat.value("stressi"))  # keskelle: muutokset näkyvät molempiin suuntiin
	main.tilat.add("moraali", 0.5 - main.tilat.value("moraali"))
	await _frames(6)
	var osa := "paikat"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--osa="):
			osa = a.substr(6)
	await call("_osa_" + osa)
	print("MP valmis (%s), vikoja %d" % [osa, vikoja])


# --- paikat, kasvu, tallennus, kartat ja reppu --------------------------------------------------------------------

func _osa_paikat() -> void:
	var ff: Array = main.mokki_forage
	var sama := true
	for i in VANHAT.size():
		if ff[i].kind != VANHAT[i][1] or (ff[i].local as Vector2).distance_to(VANHAT[i][0]) > 0.05:
			sama = false
			print("MP paikka %d muuttui: %s" % [i, ff[i].local])
	_ok(sama, "vanhat 12 paikkaa ennallaan (tallennuksen järjestysnumerot)")
	for f in ff:
		var l: Vector2 = f.local
		if not Mokki.in_area(l.x, l.y, 2.0) or Mokki.in_water(l.x, l.y):
			_vika("paikka %s %s kävelyalueen ulkopuolella tai vedessä" % [f.kind, l])
		if (f.kind == "hilla") != Mokki.in_bog(l):
			_vika("paikka %s %s: hillat suolla, muut kankaalla" % [f.kind, l])
	for i in ff.size():
		for j in i:
			if (ff[i].local as Vector2).distance_to(ff[j].local) < 15.0:
				_vika("paikat %d ja %d liian lähekkäin" % [i, j])
	var tatit: Array = ff.filter(func(f): return f.kind == "herkkutatti")
	var hillat: Array = ff.filter(func(f): return f.kind == "hilla")
	print("MP lajit: tatteja %d, hilloja %d, sappitatteja alussa %d" % [tatit.size(), hillat.size(), tatit.filter(main._on_sappi).size()])
	_ok(tatit.size() == 3 and hillat.size() == 4, "3 tattipaikkaa ja 4 hillapaikkaa")
	_ok(tatit.filter(main._on_sappi).size() == 1, "uudessa pelissä yhdellä tattipaikalla kolmesta kasvaa sappitatteja")
	var osumat := 0
	for d in 600:
		osumat += int(main._on_sappi({"kind": "herkkutatti", "local": tatit[d % 3].local, "regrow": d + 1}))
	print("MP sappitattien osuus 600 kasvusta %.2f" % (osumat / 600.0))
	_ok(absf(osumat / 600.0 - main.SAPPI_OSUUS) < 0.07, "sappitattien osuus arvonnassa")
	# Näkyvyys: sammal aina, sienet vasta löydettyinä, marjat heti.
	var nak := true
	for f in ff:
		if f.kind in main.MUSHROOMS:
			nak = nak and f.node.visible and f.node.get_node("sammal").visible and not f.node.get_node("sato").visible \
				and not (f.node.has_node("sappi") and f.node.get_node("sappi").visible)
		elif f.kind == "hilla":
			nak = nak and f.node.get_node("sato").visible
		else:
			nak = nak and f.node.visible
	_ok(nak, "sienet piilossa sammaleessa, marjat näkyvissä")
	# Kasvu: poimittu sieni pitää etsiä uudestaan, hillasuo pysyy tiedossa, jätetty sappitatti vaihtuu.
	var s: Dictionary = _paikka("kantarelli")
	var hi: Dictionary = hillat[0]
	var sa: Dictionary = tatit.filter(main._on_sappi)[0]
	for f in [s, hi]:
		f.loytyi = true
		f.taken = true
		f.regrow = main.day + 2
		main._nayta_paikka(f)
	_ok(not s.node.get_node("sato").visible and s.node.visible and not hi.node.get_node("sato").visible, "poimittu paikka: sammal jää, sato pois")
	sa.loytyi = true
	sa.vaihtuu = main.day + 3
	main._nayta_paikka(sa)
	_ok(sa.node.get_node("sappi").visible and not sa.node.get_node("sato").visible, "sappitatit näkyvät tattipaikalla")
	# Tallennus ennen kasvua: tila säilyy ladattaessa.
	main.kori_sappi = 1
	main.bucket = {"herkkutatti": 2, "hilla": 1}
	main.marjapoimuri = true
	main.hyttysmyrkky = 3
	main.hyttys_day = main.day
	main._save_game()
	var sappi0: Array = tatit.map(main._on_sappi)
	for f in ff:
		f.taken = false
		f.loytyi = false
		f.regrow = 99
		f.erase("vaihtuu")
	main.kori_sappi = 0
	main.marjapoimuri = false
	main.hyttysmyrkky = 0
	main.hyttys_day = -1
	main._load_game()
	await _frames(4)
	print("MP ladattu: kori_sappi %d, poimuri %s, myrkkyä %d (päivä %d), sieni %s, hilla %s, sappi vaihtuu %s" % [main.kori_sappi, main.marjapoimuri,
		main.hyttysmyrkky, main.hyttys_day, [s.taken, s.regrow], [hi.taken, hi.loytyi, hi.regrow], sa.get("vaihtuu", "-")])
	_ok(main.kori_sappi == 1 and main.marjapoimuri and main.hyttysmyrkky == 3 and main.hyttys_day == main.day, "tavarat ja kori tallessa")
	_ok(s.taken and hi.taken and hi.loytyi and s.regrow == main.day + 2 and int(sa.get("vaihtuu", -1)) == main.day + 3 and sa.loytyi,
		"paikkojen tila tallessa")
	_ok(tatit.map(main._on_sappi) == sappi0, "sappitatit samoissa paikoissa latauksen jälkeen")
	main.day += 2
	main._regrow_forage()
	_ok(not s.taken and not s.loytyi and not s.node.get_node("sato").visible, "uudet sienet pitää etsiä uudestaan")
	_ok(not hi.taken and hi.loytyi and hi.node.get_node("sato").visible, "hillat kasvoivat ja suo on yhä tiedossa")
	main.day += 1
	main._regrow_forage()
	_ok(not sa.has("vaihtuu") and not sa.loytyi and int(sa.regrow) == main.day, "jätettyjen sappitattien tilalle uusi kasvu")
	# Kartat: Santun kertomat ja itse löydetty hillasuo.
	main.mokki_forage_revealed = false
	_ok(main._kartan_marjat().size() == 1, "ennen Santtua kartalla vain löydetty hillasuo")
	main.mokki_forage_revealed = true
	_ok(main._kartan_marjat().size() == ff.size() - 3, "Santun jälkeen kaikki paitsi löytämättömät hillasuot")
	await _viereen(_paikka("puolukka", 1), 3.0)
	await _odota(0.5)
	await _snap("pienkartta")
	main._paper.toggle()
	await _frames(3)
	main._paper._vcenter = Mokki.to_map2(Vector2(-20, 60))
	main._paper._vzoom = 3.0
	main._paper._view.queue_redraw()
	main._paper.queue_redraw()
	await _frames(4)
	await _snap("kartta")
	main._paper.toggle()
	await _frames(3)
	main.bucket = {"puolukka": 2, "mustikka": 2, "hilla": 2, "kantarelli": 1, "herkkutatti": 2}
	main.kori_sappi = 1
	main._inventory.toggle()
	await _frames(6)
	await _snap("reppu")
	main._inventory.toggle()


# --- poiminta: kello, hyttyset, poimuri, hilla ---------------------------------------------------------------------

func _osa_poiminta() -> void:
	var w = main.walker_out
	var mus: Dictionary = _paikka("mustikka", 1)
	await _viereen(mus)
	await _frames(4)
	print("MP vihje '%s'" % main._hint.text)
	_ok(main._hint.text.contains("Poimi mustikoita") and not main._hint.text.contains("poimurilla"), "mustikan vihje")
	var c0: float = main.clock_min
	var s0: float = main.tilat.value("stressi")
	var n0 := await _poimi_marjat(mus, "interact", "hyttyset")
	var dc: float = main.clock_min - c0
	var ds: float = float(main.tilat.value("stressi")) - s0
	print("MP mustikat: %d painallusta, kello +%.1f min, stressi %+.3f, viesti '%s'" % [n0, dc, ds, main._msg.text])
	_ok(mus.taken and int(main.bucket.get("mustikka", 0)) == 2, "2 l mustikoita")
	_ok(dc > 19.9 and dc < 23.0, "2 l marjoja vie noin 20 min")
	_ok(ds < -0.045 and ds > -0.085 and main._msg.text.contains("hyttyset"), "hyttyset syövät mieltä ilman myrkkyä")
	_ok(main._hyttyset == null, "hyttysparvi hävisi")
	# Myrkky: ensimmäinen poiminta suihkaisee, toinen samana päivänä ei.
	main.hyttysmyrkky = 2
	main.marjapoimuri = true
	var puo: Dictionary = _paikka("puolukka", 1)
	await _viereen(puo)
	await _frames(4)
	print("MP vihje '%s'" % main._hint.text)
	_ok(main._hint.text.contains("poimurilla") and main._hint.text.contains("käsin"), "puolukan vihje: poimuri tai käsin")
	c0 = main.clock_min
	s0 = main.tilat.value("stressi")
	var r0: float = main.marja_roska
	await _paina("interact")
	_ok(main.hyttysmyrkky == 1 and main.hyttys_day == main.day and main._hyttyset == null, "suihkaus: pullossa 1, ei hyttysiä")
	_ok(w._held != null if "_held" in w else true, "poimuri kädessä")
	var np := 0
	while not puo.taken and main._pick_t >= 0.0 and np < 60:
		await _odota(0.16)
		await _paina("right" if main._pick_down else "left")
		np += 1
		if np == 2:
			await _odota(0.6)
			await _snap("poimuri_ylos")
		elif np == 3:
			await _odota(0.6)
			await _snap("poimuri_kyykky")
			await _lahelta("poimuri_lahelta")
	dc = main.clock_min - c0
	ds = float(main.tilat.value("stressi")) - s0
	var roska_p: float = main.marja_roska
	print("MP puolukat poimurilla: %d painallusta (käsin mustikat %d), kello +%.1f min, stressi %+.3f, roskat %.3f -> %.3f" % [np, n0, dc, ds, r0, roska_p])
	_ok(puo.taken and np <= int(ceilf(n0 / 2.0)), "poimuri vie selvästi vähemmän painalluksia")
	_ok(dc > 6.9 and dc < 9.0, "poimurilla noin 7 min")
	_ok(ds > -0.02, "myrkyn kanssa hyttyset eivät vaivaa")
	_ok(roska_p > r0 + 0.04, "poimuri tuo roskia")
	await _frames(3)
	_ok(w._pose_free() if w.has_method("_pose_free") else w.pose == "", "asento vapautui")
	# Käsin samana päivänä: ei toista suihkausta, ei poimurin roskia.
	main.bucket.clear()
	main.marja_roska = 0.0
	var pu2: Dictionary = _paikka("puolukka", 2)
	await _viereen(pu2)
	await _frames(4)
	c0 = main.clock_min
	var nk := await _poimi_marjat(pu2, "bell")
	print("MP puolukat käsin: %d painallusta, kello +%.1f min, roskat %.3f, myrkkyä %d" % [nk, main.clock_min - c0, main.marja_roska, main.hyttysmyrkky])
	_ok(pu2.taken and nk > np * 2 and main.marja_roska < main.POIMURI_ROSKA and main.hyttysmyrkky == 1, "käsin poiminta ilman poimurin roskia")
	# Hilla suolla ilman myrkkyä: löytö, kello ja kaksinkertaiset hyttyset.
	main.hyttysmyrkky = 0
	main.hyttys_day = -1
	main.mokki_forage_revealed = false
	var hi: Dictionary = _paikka("hilla", 3)
	await _viereen(hi, 8.0, 0.6)
	await _until(func() -> bool: return hi.loytyi, 2.0)
	print("MP hillalöytö: %s, viesti '%s', kartalla %d" % [hi.loytyi, main._msg.text, main._kartan_marjat().size()])
	_ok(hi.loytyi and main._msg.text.contains("Hillapaikka") and main._kartan_marjat().size() == 1, "hillasuo löytyi kartalle")
	await _snap("hillasuo")
	await _viereen(hi, 1.7, 0.6)
	await _frames(4)
	_ok(main._hint.text.contains("Poimi hilloja"), "hillan vihje '%s'" % main._hint.text)
	c0 = main.clock_min
	s0 = main.tilat.value("stressi")
	await _poimi_marjat(hi, "interact", "hilla_poiminta")
	ds = float(main.tilat.value("stressi")) - s0
	print("MP hilla: ämpäri %s, kello +%.1f, stressi %+.3f, kasvaa päivänä %d (tänään %d)" % [main.bucket, main.clock_min - c0, ds, hi.regrow, main.day])
	_ok(hi.taken and int(main.bucket.get("hilla", 0)) == 1 and main.clock_min - c0 > 19.9 and ds < -0.1, "1 l hilloja, 20 min ja suon hyttyset")
	_ok(int(hi.regrow) >= main.day + 4, "hilla kasvaa hitaasti")
	await _frames(4)
	await _snap("hilla_poimittu")
	# Keskeytys: poistuminen kesken poiminnan siivoaa poimurin ja hyttyset.
	var pu3: Dictionary = _paikka("puolukka", 0)
	await _viereen(pu3)
	await _paina("interact")
	_ok(main._hyttyset != null, "hyttyset poiminnan ajan")
	main._stop_picking()
	await _frames(3)
	_ok(main._hyttyset == null and main._pick_t < 0.0 and w.controls_enabled and not main._pick_poimuri, "keskeytys siivoaa")


## Lähikuva poimijasta sivulta omalla kameralla.
func _lahelta(nimi: String) -> void:
	var w = main.walker_out
	var cam := Camera3D.new()
	cam.fov = 45.0
	main.add_child(cam)
	var et: Vector3 = -w.global_basis.z
	var oik: Vector3 = w.global_basis.x
	cam.look_at_from_position(w.global_position + et * 1.5 + oik * 1.6 + Vector3(0, 0.95, 0), w.global_position + et * 0.3 + Vector3(0, 0.45, 0))
	cam.current = true
	await _frames(3)
	await _snap(nimi)
	cam.queue_free()
	w.activate_camera()


# --- kamera: poimijan oma kamera jokaisella paikalla (V-647) ---------------------------------------------------------

func _osa_kamera() -> void:
	var metsat: Array = main.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return "data_a" in n and n.data_a.size() > 0)
	_ok(not metsat.is_empty(), "metsät löytyivät (%d)" % metsat.size())
	for i in main.mokki_forage.size():
		var f: Dictionary = main.mokki_forage[i]
		await _viereen(f)
		await _odota(0.6)
		var lahella := 0
		for m: Node3D in metsat:
			var l: Vector3 = m.to_local(f.pos)
			for k in m.data_a.size() / 4:
				if m.data_a[k * 4 + 3] > 0.0 and Vector2(m.data_a[k * 4] - l.x, m.data_a[k * 4 + 2] - l.z).length() < Mokki.FORAGE_AUKIO:
					lahella += 1
		var cam := get_viewport().get_camera_3d()
		_ok(lahella == 0, "%d %s: puita %.1f m:n sisällä %d, kamera %.1f m kävelijästä" % [i, f.kind, Mokki.FORAGE_AUKIO, lahella,
			cam.global_position.distance_to(main.walker_out.global_position)])
		await _snap("kamera_%02d_%s" % [i, f.kind])


# --- sienet: haku ja lähikuva --------------------------------------------------------------------------------------

func _osa_sienet() -> void:
	var w = main.walker_out
	var ka: Dictionary = _paikka("kantarelli", 0)
	CamCtl.pitch = -0.12
	await _viereen(ka, 5.5)
	await _odota(0.4)
	print("MP 5,5 m: vihje '%s'" % main._hint.text)
	_ok(main._hint.text.contains("Tuoksuu sieneltä") and not ka.loytyi, "tuoksu kertoo läheltä")
	await _snap("tuoksu")
	await _viereen(ka, 2.2)
	w.speed = 3.0
	CamCtl.pitch = -0.12
	await _odota(0.6)
	_ok(not ka.loytyi and not main._hint.text.contains("Poimi"), "katse vaakasuorassa: sieni jää huomaamatta")
	await _snap("piilossa")
	CamCtl.pitch = -0.5
	var ok := await _until(func() -> bool: return ka.loytyi, 1.5)
	_ok(ok and ka.node.get_node("sato").visible and main._msg.text.contains("Kantarelleja"), "alas katsomalla löytyi ('%s')" % main._msg.text)
	await _odota(0.8)
	CamCtl.pitch = -0.5
	await _frames(3)
	print("MP löydetty: vihje '%s'" % main._hint.text)
	_ok(main._hint.text.contains("Poimi kantarelleja"), "poiminnan vihje löydön jälkeen")
	await _snap("loytyi")
	var c0: float = main.clock_min
	await _paina("interact")
	await _until(func() -> bool: return ka.taken, 8.0)
	_ok(ka.taken and int(main.bucket.get("kantarelli", 0)) == 1 and main.clock_min - c0 > 9.9 and ka.node.visible, "kantarellit korissa, 10 min, sammal jäi")
	# Seisominen riittää, jos kameraa ei voi kääntää.
	var k2: Dictionary = _paikka("kantarelli", 1)
	CamCtl.pitch = -0.12
	await _viereen(k2, 2.0)
	var t0 := 0.0
	while not k2.loytyi and t0 < 6.0:
		CamCtl.pitch = -0.12
		await get_tree().process_frame
		t0 += get_process_delta_time()
	print("MP seisomalla löytyi %.1f s" % t0)
	_ok(k2.loytyi and t0 > 2.0, "paikallaan seisomalla löytyy hitaammin")
	# Tatit: sappi- ja herkkutattipaikka, lähikuva, jättö ja otto.
	for sappi in [true, false]:
		var ta: Dictionary = main.mokki_forage.filter(func(f): return f.kind == "herkkutatti" and main._on_sappi(f) == sappi)[0]
		var nimi := "sappi" if sappi else "herkku"
		await _viereen(ta, 1.9, 0.3)
		CamCtl.pitch = -0.5
		await _until(func() -> bool: return ta.loytyi, 2.0)
		await _odota(0.8)
		CamCtl.pitch = -0.5
		await _frames(3)
		_ok(ta.loytyi and ta.node.get_node("sappi" if sappi else "sato").visible and not ta.node.get_node("sato" if sappi else "sappi").visible,
			"%s: oikeat sienet näkyvissä" % nimi)
		print("MP %s: vihje '%s'" % [nimi, main._hint.text])
		_ok(main._hint.text.contains("Poimi tatit") and main._hint.text.contains("Tutki läheltä"), "%s: vihje ei paljasta lajia" % nimi)
		await _snap(nimi + "_maassa")
		c0 = main.clock_min
		await _paina("bell")
		await _odota(0.4)
		_ok(not main._tatti_kuva.is_empty() and not w.visible and absf(main.clock_min - c0 - main.TUTKI_MIN) < 1.0, "%s: lähikuva auki, 5 min" % nimi)
		print("MP %s: lähikuvan vihje '%s'" % [nimi, main._hint.text])
		await _snap(nimi + "_lahikuva")
		if sappi:
			await _paina("bell")
			await _frames(3)
			print("MP jätetty: viesti '%s', vaihtuu %s (tänään %d)" % [main._msg.text, ta.get("vaihtuu", "-"), main.day])
			_ok(main._tatti_kuva.is_empty() and w.visible and w.controls_enabled and not ta.taken and int(ta.get("vaihtuu", -1)) >= main.day + 2
				and main.kori_sappi == 0, "sappitatit jätetty, uusi kasvu myöhemmin")
			_ok(not main._msg.text.to_lower().contains("sappi"), "viesti ei paljasta lajia")
			await _paina("interact")  # mutta ne voi silti ottaa
		else:
			await _paina("interact")
		await _frames(3)
		_ok(main._pick_t >= 0.0 and main._tatti_kuva.is_empty() and w.visible, "%s: poiminta alkoi" % nimi)
		await _until(func() -> bool: return ta.taken, 8.0)
		print("MP %s: kori %s, joukossa sappitatteja %d, viesti '%s'" % [nimi, main.bucket, main.kori_sappi, main._msg.text])
		_ok(ta.taken and w.controls_enabled and main.kori_sappi == 1 and not ta.node.get_node("sappi").visible and not ta.node.get_node("sato").visible,
			"%s: korissa, paikka tyhjä" % nimi)
	_ok(int(main.bucket.get("herkkutatti", 0)) == 2, "korissa 2 l tatteja, joista 1 l sappitatteja")
	# Lähikuva auki, kun pelaaja viedään muualle: kamera ja kävelijä palautuvat.
	var tk: Dictionary = main.mokki_forage.filter(func(f): return f.kind == "herkkutatti" and not f.taken)[0]
	tk.loytyi = true
	main._nayta_paikka(tk)
	await _viereen(tk, 1.9)
	main._tatti_tutki(tk)
	await _frames(3)
	main._stop_picking()
	await _frames(3)
	_ok(main._tatti_kuva.is_empty() and w.visible and w.controls_enabled and tk.node.visible, "keskeytetty lähikuva siivoutuu")


## Kauppa-auto pysäkille ja pelaaja myyjän eteen (puhe katkeaa, jos myyjä on piilossa tai yli 7 m päässä).
func _eilan_luo() -> void:
	var ka = main.kauppa_auto
	ka.process_mode = Node.PROCESS_MODE_DISABLED
	ka.visible = true
	ka.seller.visible = true
	var w = main.walker_out
	w.global_position = ka.seller.global_position - ka.seller.global_basis.z * 2.2 + Vector3(0, 0.3, 0)
	w.velocity = Vector3.ZERO
	var kohti: Vector3 = ka.seller.global_position - w.global_position
	w.rotation.y = atan2(-kohti.x, -kohti.z)
	CamCtl.yaw = 0.0
	w.activate_camera()
	await _frames(10)


# --- ostajat ja pannu -----------------------------------------------------------------------------------------------

func _osa_ostajat() -> void:
	# Pannu: sappitatti tekee koko pannullisen karvaaksi, nimi ei paljasta.
	main.food.clear()
	main.smoker_load.clear()
	main.has_sausage = false
	main.bucket = {"herkkutatti": 3}
	main.kori_sappi = 1
	main.smoker_temp = 85.0
	main.smoker_fuel = 1.0
	main._smoker_logic(true)
	print("MP pannu: eväät %s, kori %s, sappi %d" % [main.food, main.bucket, main.kori_sappi])
	_ok(int(main.food.get("sappipannu", 0)) == 3 and not main.food.has("tattipannu") and main.kori_sappi == 0 and main.bucket.is_empty(), "sappitatti pannulla")
	_ok(main.FOODS.sappipannu.name == main.FOODS.tattipannu.name, "pannullisen nimi ei paljasta")
	_ok(main._eat_items().any(func(it): return it[0] == "sappipannu"), "pannullinen syöntivalikossa")
	var m0: float = main.tilat.value("moraali")
	main._on_eat("sappipannu")
	var m1: float = main.tilat.value("moraali")
	print("MP maistettu: '%s', moraali %+.3f, eväät %s" % [main._msg.text, m1 - m0, main.food])
	_ok(main._msg.text.contains("Karvasta") and m1 < m0 and not main.food.has("sappipannu"), "karvas pannullinen meni roskiin")
	main.bucket = {"herkkutatti": 2}
	main.smoker_temp = 85.0
	main._smoker_logic(true)
	_ok(int(main.food.get("tattipannu", 0)) == 2, "puhtaat tatit paistuvat kuten ennen")
	main.bucket = {"hilla": 1}
	main._on_eat("hilla")
	_ok(int(main.bucket.get("hilla", 0)) == 0, "hillat voi syödä ämpäristä")
	# Eila: hinnat, sappitatit ojaan ja puoli hintaa lopuista, hyttysmyrkky ja poimuri.
	main.money = 100.0
	main._eila_day = -1
	main.bucket = {"puolukka": 2, "mustikka": 2, "hilla": 2, "kantarelli": 1, "herkkutatti": 3}
	main.kori_sappi = 2
	await _eilan_luo()
	main._talk_open("kauppa_auto", main.kauppa_auto.seller)
	await _frames(6)
	print("MP Eilan valikko %s" % str(main._talk_options().map(func(o): return o.text)))
	await _snap("eila_puhe")
	var r0: float = main.money
	main._talk_choose("eila_herkkutatti")
	await _frames(3)
	print("MP Eila tatit: +%.2f mk, kori %s, sappi %d, info '%s'" % [main.money - r0, main.bucket, main.kori_sappi, main._eila_info()])
	_ok(absf(main.money - r0 - 0.75) < 0.01 and not main.bucket.has("herkkutatti") and main.kori_sappi == 0 and main._eila_tila() == main.EILA_MAX_L - 1,
		"Eila heitti sappitatit ja maksoi lopusta puolet")
	await _snap("eila_sappi")
	r0 = main.money
	main._talk_choose("eila_hilla")
	_ok(absf(main.money - r0 - 2 * main.EILA_HINTA.hilla) < 0.01, "Eila osti 2 l hilloja (+%.2f mk)" % (main.money - r0))
	main._talk_box.close()
	await _frames(3)
	r0 = main.money
	main._kauppa_auto_buy("hyttysmyrkky")
	main._kauppa_auto_buy("marjapoimuri")
	await _frames(2)
	print("MP Eilan tavarat: myrkkyä %d, poimuri %s, rahaa %+.2f, viesti '%s'" % [main.hyttysmyrkky, main.marjapoimuri, main.money - r0, main._msg.text])
	_ok(main.hyttysmyrkky == main.HYTTYS_SUIHKEET and main.marjapoimuri and main.money - r0 < -29.0, "myrkky ja poimuri ostettu")
	main._talk_open("kauppa_auto", main.kauppa_auto.seller)
	await _frames(3)
	var po: Array = main._talk_options().filter(func(o): return String(o.text).contains("Marjapoimuri"))
	print("MP poimuri valikossa ostettuna: %s" % str(po))
	main._talk_box.close()
	await _frames(3)
	# Toivo: tatit eivät kelpaa, lajittelu ja uusi päivä.
	main._test_mopo("vaala")
	await _frames(30)
	var vl: Node3D = main.mopo_trip.vaala
	main.clock_min = 15.0 * 60.0
	if main.mopo_trip.on_foot == null:
		main.mopo_trip.mopo.position = vl.marja_ostaja_door + Vector3(0, 0.8, 4.0)
		await _frames(4)
		main._mopo_dismount()
	await _frames(10)
	main.walker_out.global_position = vl.to_global(vl.marja_ostaja_door + Vector3(0, 0.6, 0))
	await _frames(20)
	main.bucket = {"puolukka": 2, "mustikka": 3, "hilla": 3, "kantarelli": 1, "herkkutatti": 3}
	main.marja_roska = 0.15
	main.kori_sappi = 1
	main._on_vaala_door("marjaostaja")
	await _frames(6)
	await _snap("toivo_valikko")
	r0 = main.money
	main._talk_choose("ostaja_herkkutatti")
	await _frames(4)
	var op: Array = main._talk_options()
	print("MP Toivo: rahaa %+.2f, valikko %s" % [main.money - r0, str(op.map(func(o): return o.text + ("" if o.enabled else " [" + o.reason + "]")))])
	_ok(is_equal_approx(main.money, r0) and int(main.bucket.herkkutatti) == 3, "Toivo ei osta sappitatteja")
	_ok(op.any(func(o): return o.id == "ostaja_lajittele") and op.any(func(o): return o.id == "ostaja_herkkutatti" and not o.enabled), "lajittelu valikossa, tatit kiellossa")
	await _snap("toivo_sappi")
	var c0: float = main.clock_min
	main._talk_choose("ostaja_lajittele")
	await _frames(3)
	_ok(int(main.bucket.herkkutatti) == 2 and main.kori_sappi == 0 and main.clock_min - c0 > 9.5, "lajittelu: 1 l roskiin, 10 min")
	main._talk_choose("ostaja_herkkutatti")
	_ok(int(main.bucket.herkkutatti) == 2, "tänään ei tatteja lajittelunkaan jälkeen")
	r0 = main.money
	main._talk_choose("ostaja_hilla")
	print("MP hilla Toivolle: +%.2f mk (3 l), hinta %.2f mk/kg" % [main.money - r0, main._ostaja_hinta("hilla")])
	_ok(main.money - r0 > 3 * 0.6 * 14.0 * 0.85 * 0.8, "hilla on arvokkain")
	main.day += 1
	r0 = main.money
	main._talk_choose("ostaja_herkkutatti")
	_ok(main.money > r0 and not main.bucket.has("herkkutatti"), "seuraavana päivänä puhtaat tatit kelpaavat")
	main.day -= 1
	main._talk_box.close()
