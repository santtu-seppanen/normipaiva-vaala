extends Node
## Valatilaisuus Lippukentällä (#111 idea 17): scripts/vala_game.gd, retki_varuskunta.gd vala_root ja spots.vala, main.gd
## _start_vala. Ajo: aja.sh scene vala  (kuvat <polku>_vala_*.png).
## Tarkistaa: E-paikka, kyltti ja vihje Lippukentällä, kiinni väärään aikaan, aloitus perjantaina klo 12:30, rivistö
## (14 sotilasta, pelaaja eturivissä), rajaus (pelaaja vähintään 60 px, rivistö, komentaja ja esilukija ruudulla),
## ASENTO oikein, huojunta ilman korjausta (horjahdus ja kallistus), korjaus pitää vyöhykkeellä, nauru myöhässä ja
## pidätetty, vala (oikein neljä säettä, huuto esilukijan päälle, hiljaa joukon vuorolla), käännöksen ennakointi, väärä
## näppäin marssikomentoon, komentajan tervehtiminen (katseen kulma, käsi lakissa) ja lakkiotteet, marssi, loppu ja pisteet, paluu (kello, ei rahaa, päiväraja), toinen kerta estetty,
## keskeytys ja botin läpipeluu (kiitettävä).

const Game := preload("res://scripts/vala_game.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("VA OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_vala_" + suffix + ".png")
	return "user://vala_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await load("res://tools/testit/ruutu.gd").piirra(self)
	get_viewport().get_texture().get_image().save_png(_path(suffix))
	print("kuva ", suffix)


func _wait(g, cond: Callable, max_frames := 12000) -> bool:
	var n := 0
	while is_instance_valid(g) and not cond.call() and n < max_frames:
		await get_tree().process_frame
		n += 1
	return is_instance_valid(g) and cond.call()


## Lähikuva kiinteällä kameralla (pelin kehys) ilman käyttöliittymää.
func _close(g, suffix: String, pos: Vector3, target: Vector3) -> void:
	g.set_hud(false)
	g.set_cam(pos, target)
	await _frames(3)
	await _snap(suffix)
	g.set_cam()
	g.set_hud(true)


## Testin oma säädin huojunnalle (sama kuin taitava pelaaja): näppäin vastaan, kun kallistus tai vauhti kasvaa.
func _steer(g) -> void:
	var st: Dictionary = g.state()
	g.set_axis(clampf(-(float(st.sway) * 4.0 + g.sway_v * 2.0 + float(st.wind) * 0.4), -1.0, 1.0))


## Odottaa komentoa, jonka näppäin on key, vastaa siihen oikein ja ottaa kuvat liikkeen jälkeen.
func _komento(g, key: String, kuva: String, viive := 1.0) -> void:
	await _wait(g, func() -> bool: return String(g.state().cmd) == "toimeenpano" and String(g.state().cmd_key) == key)
	await _frames(8)
	var ok0: int = g.state().ok
	g.press(key)
	await _frames(3)
	_ok(int(g.state().ok) == ok0 + 1, "%s oikein" % kuva)
	await get_tree().create_timer(viive).timeout
	await _snap(kuva)


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	for k in ["vala", "vala_kiitettava"]:
		main.tilat.firsts.erase(k)
	main._vala_day = -1
	while main._weekday() != 4:
		main.day += 1
	main._open_varuskunta()
	await _frames(30)
	var vk = main.retki_int
	_ok(vk.spots.has("vala") and vk.vala_root != null, "valapaikka ja E-paikka Lippukentällä")
	if not vk.spots.has("vala"):
		return
	var w: Node3D = vk.walker
	w.position = vk.spots.vala[0] + Vector3(0, 0.4, 0)
	await _frames(12)
	print("VA vihje '%s', kävelijä %s, maa %.2f" % [vk.hint, w.position.round(), vk.h(w.position.x, w.position.z)])
	_ok(vk.hint.contains("Valatilaisuus"), "E-paikan vihje")
	_ok(absf(w.position.y - vk.h(w.position.x, w.position.z)) < 0.6, "kävelijä seisoo kentällä")
	await _snap("paikka")
	var fc := Camera3D.new()
	fc.far = 2000.0
	main.add_child(fc)
	var root: Node3D = vk.vala_root
	fc.look_at_from_position(root.to_global(Vector3(-4.0, 9.0, -16.0)), root.to_global(Vector3(-4.0, 1.0, 6.0)))
	fc.current = true
	await _frames(4)
	await _snap("kentta")
	fc.look_at_from_position(root.to_global(Vector3(-6.5, 2.0, -1.0)), root.to_global(Vector3(-12.5, 2.2, -1.0)))
	await _frames(4)
	await _snap("kyltti")
	fc.queue_free()
	await _frames(3)
	main.clock_min = 16.0 * 60.0
	main._on_retki_acted("vala")
	await _frames(4)
	_ok(main._vala_game == null and main._msg.text.contains("12"), "kiinni klo 16 ('%s')" % main._msg.text)
	main.clock_min = 12.5 * 60.0
	main.day += 3  # maanantai
	main._on_retki_acted("vala")
	await _frames(4)
	_ok(main._vala_game == null, "kiinni maanantaina")
	main.day += 4  # perjantai

	# --- Tilaisuus käsin ohjattuna (auto: syöte testistä).
	var kello0: float = main.clock_min
	var raha0: float = main.money
	main._on_retki_acted("vala")
	await _frames(6)
	var g = main._vala_game
	_ok(main.state == "minigame" and g != null, "tilaisuus alkoi (tila %s)" % main.state)
	if g == null:
		return
	g.auto = true
	g.rng.seed = 7
	await _frames(40)
	var vs: Vector2 = get_viewport().get_visible_rect().size
	_ok(g.people().size() == 14 and g.me().position.z == 0.0, "rivistö: 14 sotilasta, pelaaja eturivissä")
	var sp: Dictionary = g.screen_points()
	print("VA rajaus: %s, pelaaja %.0f px" % [sp, g.px(g.me())])
	_ok(g.px(g.me()) >= 60.0, "pelaaja vähintään 60 px (%.0f)" % g.px(g.me()))
	for k: String in ["pelaaja", "komentaja", "esilukija", "lippu", "vasen", "oikea"]:
		var q: Vector2 = sp[k]
		_ok(q.x > 20.0 and q.x < vs.x - 20.0 and q.y > 60.0 and q.y < vs.y - 60.0, "%s ruudulla (%s)" % [k, q.round()])
	await _snap("alku")
	await _close(g, "lahi_rivi", Vector3(3.2, 1.7, 4.2), Vector3(0.6, 1.1, -0.3))
	await _close(g, "lahi_lepo_takaa", Vector3(0.95, 1.6, -3.4), Vector3(0.95, 1.0, 0.0))
	await _close(g, "lahi_puhuja", Vector3(-0.6, 1.6, 2.2), Vector3(-3.2, 1.1, 4.9))
	await _close(g, "lahi_lippu", Vector3(-2.4, 1.9, 2.6), Vector3(-5.6, 1.6, -0.8))
	# Lipunkantajan ote tangosta läheltä: edestä oikealta ja sivulta (sormet tangon ympärillä, ranne suorana).
	await _close(g, "lahi_tanko", Vector3(-4.79, 1.37, 0.21), Vector3(-5.14, 1.26, -0.5))
	await _close(g, "lahi_tanko_sivu", Vector3(-4.79, 1.37, -1.21), Vector3(-5.14, 1.26, -0.5))
	await _close(g, "lahi_katsomo", Vector3(0.0, 2.6, 0.8), Vector3(0.0, 1.2, -6.5))
	await _close(g, "ylta", Vector3(0.0, 17.0, -0.9), Vector3(0.0, 0.0, -1.0))
	# ASENTO.
	await _wait(g, func() -> bool: return String(g.state().cmd) == "toimeenpano")
	await _frames(12)
	g.press("interact")
	await _frames(4)
	_ok(int(g.state().ok) == 1 and int(g.state().tapahtumia) == 1, "ASENTO oikein")
	await _snap("asento")
	# Komentajan tervehtiminen: katse oikeaan ja takaisin.
	await _komento(g, "right", "katse_oikeaan")
	var kat: float = g._sul[g.ME]._katse
	var va: Vector3 = g.KOMENTAJA - g.me().position
	_ok(absf(kat + atan2(-va.x, va.z)) < 0.1, "katse komentajaan (%.0f°)" % rad_to_deg(kat))
	await get_tree().create_timer(1.0).timeout
	_ok(not (g._muut[0]._ele as Dictionary).is_empty(), "komentajan käsi lakissa")
	await _close(g, "lahi_komentaja", Vector3(-1.2, 1.7, 2.6), Vector3(-2.6, 1.35, 5.0))
	await _close(g, "lahi_katse", Vector3(0.2, 1.6, 3.4), Vector3(0.9, 1.2, 0.0))
	await _komento(g, "forward", "katse_eteen")
	# Puhe: ensin ilman korjausta, kunnes horjahtaa.
	await _wait(g, func() -> bool: return String(g.state().phase) == "puhe")
	_ok(String(g.state().phase) == "puhe", "puhe alkoi")
	await _wait(g, func() -> bool: return absf(float(g.state().sway)) > 0.6, 2400)
	await _snap("huojuu")
	var tilt: float = g.me().rotation.z
	_ok(absf(tilt) > 0.08 and signf(tilt) == signf(float(g.state().sway)), "hahmo kallistuu huojunnan suuntaan (%.2f rad)" % tilt)
	await _close(g, "lahi_huojuu", Vector3(1.0, 1.5, 4.4), Vector3(0.9, 1.0, 0.0))
	await _wait(g, func() -> bool: return int(g.state().horjahdukset) >= 1, 2400)
	_ok(int(g.state().horjahdukset) >= 1, "horjahdus ilman korjausta")
	# Korjaus: pysyy vyöhykkeellä; ensimmäinen nauru myöhästyy, toinen pidätetään.
	var naurut := 0
	var worst := 0.0
	var shot_n := false
	var n := 0
	var t0: float = g.state().t
	while is_instance_valid(g) and String(g.state().phase) == "puhe" and n < 6000:
		_steer(g)
		var st: Dictionary = g.state()
		if float(st.t) - t0 > 1.5:
			worst = maxf(worst, absf(float(st.sway)))
		if bool(st.giggle):
			if not shot_n:
				shot_n = true
				await _frames(10)
				await _snap("nauru")
			elif naurut == 1:
				g.press("back")
		elif shot_n and naurut == 0:
			naurut = 1
		await get_tree().process_frame
		n += 1
	g.set_axis(0.0)
	print("VA korjauksen aikana suurin huojunta %.2f, horjahduksia %d" % [worst, int(g.state().horjahdukset)])
	_ok(worst < 0.8, "korjaamalla pysyy pystyssä (suurin %.2f)" % worst)
	_ok(int(g.state().tapahtumia) == 5 and int(g.state().ok) == 4, "nauru: yksi myöhässä, yksi pidätetty (ok %d / %d)" % [int(g.state().ok), int(g.state().tapahtumia)])
	# Vala: säkeet 1–4 oikein, 5. huuto esilukijan päälle, 6. hiljaa joukon vuorolla, 7–8 oikein.
	await _komento(g, "back", "lakki_pois", 1.3)
	_ok(g._sul[g.ME].lakki_kadessa(), "lakki kädessä valan ajan")
	await _close(g, "lahi_lakki", Vector3(0.1, 1.5, 2.4), Vector3(0.9, 1.1, 0.0))
	await _wait(g, func() -> bool: return String(g.state().phase) == "vala")
	_ok(String(g.state().phase) == "vala", "vala alkoi")
	var shots := {}
	n = 0
	while is_instance_valid(g) and String(g.state().phase) == "vala" and n < 12000:
		var st2: Dictionary = g.state()
		var k: int = st2.seg
		var voice := false
		if k >= 0:
			var i := k / 2
			var joukko := String(st2.who) == "j"
			voice = joukko
			if i == 4 and not joukko:
				voice = true
			if i == 5 and joukko:
				voice = false
			if not shots.has("e") and i == 0 and not joukko and float(st2.vala_t) > 3.8:
				shots["e"] = true
				g.set_voice(voice)
				await _snap("vala_esilukija")
			if not shots.has("j") and i == 1 and joukko:
				shots["j"] = true
				g.set_voice(voice)
				await _frames(20)
				await _snap("vala_joukko")
			if not shots.has("v") and i == 4 and not joukko:
				shots["v"] = true
				g.set_voice(voice)
				await _frames(30)
				await _snap("vala_vaarin")
		g.set_voice(voice)
		await get_tree().process_frame
		n += 1
	g.set_voice(false)
	var vo: float = g.vala_osuus()
	print("VA vala oikein %.2f, huudot väärin %d" % [vo, g.huudot_vaarin])
	_ok(g.huudot_vaarin == 1, "huuto esilukijan päälle kirjattu kerran (%d)" % g.huudot_vaarin)
	_ok(vo > 0.8 and vo < 0.93, "vala: 14/16 vuoroa oikein (%.2f)" % vo)
	await _komento(g, "back", "lakki_paahan", 1.4)
	_ok(not g._sul[g.ME].lakki_kadessa(), "lakki päässä valan jälkeen")
	# Käännös: ennakointi valmistavan osan aikana.
	await _wait(g, func() -> bool: return String(g.state().cmd) == "valmistava" and String(g.state().cmd_key) == "left")
	await _frames(8)
	await _snap("valmistava")
	g.press("left")
	await _frames(4)
	_ok(bool(g.state().answered) and int(g.state().ok) == 6, "ennakointi: ei pistettä")
	# Mars: väärä näppäin.
	await _wait(g, func() -> bool: return String(g.state().cmd) == "toimeenpano" and String(g.state().cmd_key) == "forward")
	var yaw: float = g.me().rotation.y
	print("VA käännöksen jälkeen pelaajan suunta %.2f rad" % yaw)
	_ok(absf(wrapf(yaw + PI * 0.5, -PI, PI)) < 0.05, "käännös vasempaan tehty (suunta %.2f)" % yaw)
	await _frames(6)
	g.press("right")
	await _frames(4)
	_ok(int(g.state().ok) == 6 and int(g.state().tapahtumia) == 9, "väärä näppäin: ei pistettä (ok %d / %d)" % [int(g.state().ok), int(g.state().tapahtumia)])
	await _wait(g, func() -> bool: return String(g.state().phase) == "marssi")
	await _frames(50)
	await _snap("marssi")
	await _wait(g, func() -> bool: return String(g.state().phase) == "loppu")
	await _frames(30)
	await _snap("loppu")
	var r: Dictionary = g.result()
	print("VA tulos ", r)
	_ok(String(r.grade) != "Kiitettävä" and int(r.pisteet) > 30 and int(r.pisteet) < 88, "tulos virheillä: %d pistettä, %s" % [int(r.pisteet), String(r.grade)])
	await _wait(g, func() -> bool: return g._loppu_t > 1.1, 600)
	g.press("interact")
	await _frames(6)
	_ok(main._vala_game == null and main.state != "minigame", "paluu varuskuntaan (tila %s)" % main.state)
	_ok(is_equal_approx(main.money, raha0), "ei rahaa")
	_ok(main.clock_min >= kello0 + 75.0, "kello eteni vähintään 75 min (%.0f -> %.0f)" % [kello0, main.clock_min])
	_ok(main._vala_day == main.day and main.tilat.firsts.has("vala"), "päiväraja ja ensikerta tallessa")
	print("VA viesti: ", main._msg.text)
	await _frames(4)
	await _snap("paluu")
	main.clock_min = 12.5 * 60.0
	main._on_retki_acted("vala")
	await _frames(3)
	_ok(main._vala_game == null and main._msg.text.contains("kerran"), "toinen kerta samana päivänä estetty")

	# --- Keskeytys.
	main._vala_day = -1
	main._on_retki_acted("vala")
	await _frames(6)
	g = main._vala_game
	_ok(g != null, "uusi tilaisuus")
	if g != null:
		g.quit()
		await _frames(6)
		_ok(main._vala_game == null and main._msg.text.contains("kesken"), "keskeytys")

	# --- Botti.
	main._vala_day = -1
	var maine0: float = main.maine
	main._start_vala(true)
	await _frames(4)
	g = main._vala_game
	if g != null:
		g.bot = true
		g.rng.seed = 11
		var res := {}
		g.finished.connect(func(rr: Dictionary) -> void: res.merge(rr))
		Engine.time_scale = 3.0
		var shot := false
		n = 0
		while is_instance_valid(g) and res.is_empty() and n < 40000:
			await get_tree().process_frame
			n += 1
			if not shot and is_instance_valid(g) and String(g.state().phase) == "puhe" and float(g.state().t) > 14.0:
				shot = true
				await _snap("botti_puhe")
		Engine.time_scale = 1.0
		print("VA botti: ", res)
		_ok(not res.is_empty() and String(res.get("grade", "")) == "Kiitettävä" and int(res.get("horjahdukset", 9)) == 0 and int(res.get("ok", 0)) == 9,
			"botti: kiitettävä, ei horjahduksia, 9/9 (%s pistettä)" % str(res.get("pisteet", 0)))
		_ok(main.maine >= minf(100.0, maine0 + 3.0) - 0.01, "maine +3 kiitettävästä")
	await _frames(6)
	print("VA VALMIS vikoja=%d" % vikoja)
