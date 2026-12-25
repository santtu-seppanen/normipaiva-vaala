extends Node
## Radio Kajaus: aamun toivekonsertti (scripts/kajaus_game.gd, kajaani.gd FACADE_SIGNS 232773152, main.gd _start_kajaus).
## Ajo: aja.sh scene kajaus  (kuvat <polku>_kj_*.png).
## Tarkistaa: studion ovi ja E-vihje kartalla, kiinni klo 12, pelin aloitus pääohjelman kautta, rajaus (pöytä ruudulla,
## levy yli 40 px), DJ:n istuma-asento ja läpimenot, koko lähetys ohjelmoidulla DJ:llä (puhelut, kortisto, mikki
## kappaleen lopussa, terveiset, seuraava levy, tekno EI LÖYDY -kortilla), musiikki soi ja hiljenee juonnon alle,
## loppu, palkka, sivutehtävä, kerran päivässä ja tallennus. Erillisellä pelillä virheet: vastaamaton puhelu, tekno
## soitettuna (pomo soittaa), väärä levy ja hiljaisuus.

const Game := preload("res://scripts/kajaus_game.gd")
const Asento := preload("res://tools/testit/asento.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("KJ OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_kj_" + suffix + ".png")
	return "user://kj_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, _path(suffix))
	print("kuva ", suffix)


## Ohjelmoitu DJ: tekee jokaisessa tilassa oikean asian (tai virheen, jos mistakes-kohta pyytää).
## mistakes: {"ignore_call": kierros, "techno": true, "wrong": kierros, "late": sekunnit}. Kuvat kerran tilaa kohden.
func _dj(g: Node3D, mistakes := {}, shots := {}) -> void:
	var iters := 0
	var late_left: float = float(mistakes.get("late", 0.0))
	var ducked := true
	var music_seen := false
	while g.state() != "loppu" and iters < 40000:
		iters += 1
		var st: String = g.state()
		if g._music.playing:
			music_seen = true
		if g._say_t > 0.0 and str(g._say).contains("Jos teknoa"):
			if not g.has_meta("pomo"):
				g.set_meta("pomo", true)
				await _frames(3)
				await _snap("pomo" if mistakes.get("techno", false) else "pomo_turha")
		if shots.has(st) and (st != "soi" or g.song_left() <= Game.CUE_WIN - 1.0) and (st != "juonto" or g._read_t > Game.READ_S * 0.6):
			var nm: String = shots[st]
			shots.erase(st)
			await _frames(3)
			await _snap(nm)
		match st:
			"soi_puhelin":
				if g._round != int(mistakes.get("ignore_call", -1)):
					g.press()
			"puhelu":
				if not g.has_meta("phone_solids"):
					g.advance(0.05)
					await _frames(2)
					g.set_meta("phone_solids", Asento.solids(g._dj, g))
				g.press()
			"kortisto":
				var r: Dictionary = g._requests[g._round]
				var target: int = g.right_card(r)
				if r.kind == "techno" and mistakes.get("techno", false):
					for i in g._cards.size():
						if g._cards[i].foreign and g._cards[i].title == r.want.title:
							target = i
				if g._round == int(mistakes.get("wrong", -1)):
					# Väärä levy, joka ei ole EI LÖYDY eikä ulkomainen tekno (V-265: kiinteä +3/+2-siirto osui joskus
					# teknokorttiin, jolloin tekno kirjautui kahdesti).
					var vanha: int = (target + 3) % g._cards.size()
					if g._cards[vanha].title == Game.EI_LOYDY or g._cards[vanha].foreign:
						vanha = (vanha + 2) % g._cards.size()
					print("KJ väärä levy: vanha sääntö olisi valinnut teknon: %s" % g._cards[vanha].foreign)
					for k in range(3, 3 + g._cards.size()):
						var j: int = (target + k) % g._cards.size()
						if j != target and g._cards[j].title != Game.EI_LOYDY and not g._cards[j].foreign:
							target = j
							break
				if g._card_i != target:
					g.browse(1)
				else:
					g.press()
			"soi":
				if not g.cued().is_empty() or g._round >= Game.ROUNDS:
					if g._playing.is_empty():
						if late_left > 0.0:
							late_left -= 0.1
						else:
							g.press()
					elif g.song_left() <= Game.CUE_WIN - 1.0 and late_left <= 0.0:
						g.press()
			"juonto":
				if not g.has_meta("talk_seat") and g._read_t > 1.0:
					g.set_meta("talk_seat", Asento.seat_report(g._dj, g, g.get_meta("kajaus_seat").y, 0.0, Vector3(0, 0, -1)))
				if g._music.playing and g._music.volume_db > -17.0:
					ducked = false
				if g._read_t >= Game.READ_S:
					g.press()
		g.advance(0.1)
		if iters % 40 == 0:
			await get_tree().process_frame
	print("KJ DJ: %d askelta, tila %s, %s" % [iters, g.state(), g.info()])
	g.set_meta("ducked", ducked)
	g.set_meta("music_seen", music_seen)


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	for k in ["kajaus", "kajaus_valmis", "kajaus_hyva"]:
		main.tilat.firsts.erase(k)
	main.clock_min = 12.0 * 60.0
	main.money = 20.0
	main._kajaus_day = -1
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main._enter_kajaani()
	await _frames(30)
	_ok(main.kajaani.spots.has("kajaus"), "Radio Kajauksen E-paikka kartalla")
	if not main.kajaani.spots.has("kajaus"):
		get_tree().quit()
		return
	var door: Vector3 = main.kajaani.spots.kajaus[0]
	main.kajaani.enter_at(door, 0.0)
	await _frames(20)
	print("KJ ovi %s, vihje '%s'" % [door.round(), main.kajaani.hint])
	_ok(main.kajaani.hint.contains("Radio Kajaus"), "oven vihje")
	main._on_kajaani_acted("kajaus")
	_ok(main.state == "in_kajaani", "kiinni klo 12 (tila %s, viesti '%s')" % [main.state, main._msg.text])
	# Talo ja ovi ulkoa vapaalla kameralla (kirjaimet räystään alla, oven kyltti).
	var fc := Camera3D.new()
	fc.far = 2000.0
	main.add_child(fc)
	var dg: Vector3 = main.kajaani.to_global(door)
	var ko: Vector3 = main.kajaani.get_meta("spot_out_kajaus", Vector3(0, 0, 1))
	fc.look_at_from_position(dg + ko * 16.0 + Vector3(0, 7.0, 0), dg + Vector3(0, 9.0, 0))
	fc.current = true
	await _frames(4)
	await _snap("talo")
	fc.look_at_from_position(dg + ko * 7.0 + ko.cross(Vector3.UP) * 2.5 + Vector3(0, 1.8, 0), dg - ko * 2.0 + Vector3(0, 2.2, 0))
	await _frames(4)
	await _snap("ovi")
	fc.queue_free()
	main.kajaani.walker.activate_camera()
	main.kajaani.block_interact()
	await _frames(3)

	# --- Lähetys pääohjelman kautta: kaikki oikein.
	main.clock_min = 8.0 * 60.0
	var money0: float = main.money
	main._on_kajaani_acted("kajaus")
	await _frames(20)
	var g: Node3D = main._kajaus_game
	_ok(main.state == "minigame" and g != null, "peli alkoi (tila %s)" % main.state)
	if g == null:
		get_tree().quit()
		return
	g.bot = true
	await _frames(10)
	await _snap("aloitus")
	# Rajaus: pöydän päät ja levysoittimen levy ruudulla.
	var cam: Camera3D = g._cam
	var vs := Vector2(main.get_viewport().get_visible_rect().size)
	var la := cam.unproject_position(g.to_global(Vector3(Game.DECK_X[0] - 0.25, Game.DESK_H + 0.1, Game.DESK_Z)))
	var lb := cam.unproject_position(g.to_global(Vector3(1.65, Game.DESK_H + 0.1, Game.DESK_Z)))
	var disc: Node3D = g._discs[0]
	var da := cam.unproject_position(disc.global_position - cam.global_basis.x * 0.15)
	var db := cam.unproject_position(disc.global_position + cam.global_basis.x * 0.15)
	print("KJ rajaus: pöytä %s -> %s, levy %.0f px, ruutu %s" % [la.round(), lb.round(), da.distance_to(db), vs])
	_ok(Rect2(Vector2.ZERO, vs).has_point(la) and Rect2(Vector2.ZERO, vs).has_point(lb), "pöytä levysoittimesta puhelimeen ruudulla")
	_ok(da.distance_to(db) >= 40.0, "levy näkyy (%.0f px)" % da.distance_to(db))
	# DJ:n istuma-asento (CLAUDE.md asennot): lantio istuimella, jalat lattialla, kasvot pöytään, ei läpimenoja.
	var dj: Node3D = g._dj
	var seat_y: float = g.to_global(g.get_meta("kajaus_seat")).y
	var bad: int = Asento.seat_report(dj, g, g.get_meta("kajaus_seat").y, 0.0, Vector3(0, 0, -1))
	_ok(bad == 0, "DJ:n istuma-asento (%d virhettä)" % bad)
	var lapi: int = Asento.solids(dj, g)
	_ok(lapi == 0, "DJ ei mene tuolin, pöydän tai lattian läpi (%d)" % lapi)
	var vc := Camera3D.new()
	g.add_child(vc)
	await Asento.views(vc, _path("x").get_base_dir(), _path("dj").get_file().get_basename(), dj.global_position + Vector3(0, 0.7, 0), 2.0,
		Vector3(0, 0, -1), false)
	vc.queue_free()
	cam.current = true
	print("KJ istuin y %.2f" % seat_y)
	await _frames(3)
	await _dj(g, {}, {"soi_puhelin": "puhelin", "puhelu": "puhelu", "kortisto": "kortisto", "soi": "keltainen", "juonto": "juonto"})
	var inf: Dictionary = g.info()
	_ok(int(inf.right) == Game.ROUNDS, "kaikki toiveet oikein (%d / %d)" % [inf.right, Game.ROUNDS])
	_ok(int(inf.techno) == 0 and int(inf.missed) == 0, "ei teknoa eikä vastaamattomia")
	_ok(float(inf.dead) < 1.0, "ei hiljaisuutta (%.1f s)" % inf.dead)
	_ok(g.score() >= 0.95, "hyvä lähetys (%.2f)" % g.score())
	_ok(not g.has_meta("pomo"), "pomo ei soita, kun teknoa ei soitettu")
	_ok(g.get_meta("music_seen", false), "musiikki soi")
	_ok(int(g.get_meta("talk_seat", 9)) == 0, "istuma-asento juonnon aikana (Sitting_Talking, %d virhettä)" % g.get_meta("talk_seat", 9))
	_ok(int(g.get_meta("phone_solids", 9)) == 0, "luuri korvalla: ei läpimenoja (%d)" % g.get_meta("phone_solids", 9))
	_ok(g.get_meta("ducked", false), "musiikki hiljenee juonnon alle")
	await _frames(4)
	await _snap("loppu")
	g._end(false)
	await _frames(10)
	print("KJ lopussa: tila %s, raha %.0f -> %.0f, viesti '%s'" % [main.state, money0, main.money, main._msg.text])
	_ok(main.state == "in_kajaani", "takaisin Kajaaniin")
	_ok(main.money > money0, "palkka maksettu")
	_ok("kajaus_valmis" in main.tilat.firsts, "sivutehtävä valmis")
	_ok(main._kajaus_day == main.day, "päivä kirjattu")
	var cfg := ConfigFile.new()
	main._save_game()
	cfg.load(main.SAVE_PATH)
	_ok(int((cfg.get_value("kajaani", "kajaus", {}) as Dictionary).get("paiva", -9)) == main.day, "tallennettu")
	main._on_kajaani_acted("kajaus")
	_ok(main.state == "in_kajaani" and main._kajaus_game == null, "kerran päivässä ('%s')" % main._msg.text)
	await _frames(4)
	await _snap("kajaani_lopussa")
	# V-243: Esc avaa taukovalikon Kajaanin kadulla ja toinen Esc sulkee sen (ennen vain ulkona ja kaupassa).
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	_ok(main.esc_valikko_ok(), "Esc sallittu Kajaanissa (tila %s)" % main.state)
	# V-186: tauolle pannut kuulokkeet (stream_paused) eivät ala soida, kun taukovalikko suljetaan.
	var hp: Node = main.headphones
	var hp_p: AudioStreamPlayer = hp._player
	print("KJ kuulokkeet: biisejä löytyi %s" % hp.found)
	if hp.found:
		if not hp.on:
			hp.toggle()
		await _frames(4)
		hp.toggle()
		await _frames(2)
	else:  # testiympäristössä ei biisejä: sama soitin silmukkaäänellä tauolle kuten toggle() (stream_paused = true).
		# Silmukka, koska stream_paused lukee false, kun toistoa ei enää ole (lyhyt ääni ehtisi loppua).
		var st: AudioStreamOggVorbis = (load("res://assets/sounds/coins_1.ogg") as AudioStreamOggVorbis).duplicate()
		st.loop = true
		hp_p.stream = st
		hp_p.play()
		await _frames(2)
		hp_p.stream_paused = true
		await _frames(2)
	print("KJ kuulokkeet ennen valikkoa: tauolla %s" % hp_p.stream_paused)
	get_viewport().push_input(esc)
	await _frames(4)
	_ok(main.menu.visible and main.menu._mode == "pause" and get_tree().paused, "Esc avasi taukovalikon Kajaanissa")
	await _snap("kajaani_esc")
	get_viewport().push_input(esc)
	await _frames(4)
	_ok(not main.menu.visible and not get_tree().paused and main.state == "in_kajaani", "toinen Esc sulki valikon")
	await _frames(4)
	_ok(not hp.on and hp_p.stream_paused, "kuulokkeet pysyvät tauolla valikon jälkeen (on %s, tauolla %s)" % [hp.on, hp_p.stream_paused])
	if not hp.found:
		hp_p.stop()
		hp_p.stream = null
	# Mopon selässä (N144): ehto katsoi ennen vain kävelijää.
	main.kajaani._mopo_on()
	await _frames(6)
	_ok(main.kajaani.riding and main.esc_valikko_ok(), "Esc sallittu Kajaanissa mopon selässä")
	get_viewport().push_input(esc)
	await _frames(4)
	_ok(main.menu.visible and main.menu._mode == "pause" and get_tree().paused, "Esc avasi taukovalikon mopon selässä")
	await _snap("mopo_esc")
	get_viewport().push_input(esc)
	await _frames(4)
	_ok(not main.menu.visible and not get_tree().paused and main.kajaani.riding and main.kajaani.mopo.controls_enabled,
		"toinen Esc sulki valikon, ajo jatkuu")
	main.kajaani._mopo_off()
	await _frames(6)
	# Sama Kajaanin sisätilassa (pääkirjasto, auki 10–20).
	main.clock_min = 12.0 * 60.0
	main._enter_kirjasto()
	await _frames(20)
	_ok(main.state == "in_kirjasto" and main.esc_valikko_ok(), "Esc sallittu Kajaanin kirjastossa (tila %s)" % main.state)
	get_viewport().push_input(esc)
	await _frames(4)
	_ok(main.menu.visible and main.menu._mode == "pause" and get_tree().paused, "Esc avasi taukovalikon kirjastossa")
	await _snap("kirjasto_esc")
	get_viewport().push_input(esc)
	await _frames(4)
	_ok(not main.menu.visible and not get_tree().paused and main.state == "in_kirjasto", "toinen Esc sulki valikon kirjastossa")
	main._on_kirjasto_exited("")
	await _frames(10)
	_ok(main.state == "in_kajaani", "kirjastosta takaisin kadulle (%s)" % main.state)

	# --- Virheet erillisellä pelillä: vastaamaton puhelu, tekno, väärä levy ja hiljaisuus.
	var t := Game.new()
	t.bot = true
	t.position = main.KAJAUS_POS + Vector3(0, 0, 50)
	main.add_child(t)
	await _frames(4)
	await _dj(t, {"ignore_call": 0, "techno": true, "wrong": 3, "late": 5.0}, {"juonto": "huono_juonto"})
	var ti: Dictionary = t.info()
	_ok(int(ti.missed) == 1, "vastaamaton puhelu kirjattu (%d)" % ti.missed)
	_ok(int(ti.techno) == 1, "tekno soitettu (%d)" % ti.techno)
	_ok(int(ti.wrong) >= 2, "väärät levyt kirjattu (%d)" % ti.wrong)
	_ok(float(ti.dead) >= 4.0, "hiljaisuus kirjattu (%.1f s)" % ti.dead)
	_ok(t.score() < 0.5, "huono lähetys (%.2f)" % t.score())
	_ok(t.has_meta("pomo"), "pomo soittaa teknon jälkeen")
	await _frames(4)
	await _snap("huono_loppu")
	t._end(false)
	await _frames(4)
	# Viimeisenä, koska häviö vie pois Kajaanista.
	# V-263: häviö (yliannos) Kajaanin sisätilassa (_lose_kajaani): kohtaus kirjastossa, sisätila ja Kajaani kiinni, herätys
	# kotona (oma kämppä tai Paapelin kuisti).
	main.clock_min = 12.0 * 60.0
	main._enter_kirjasto()
	await _frames(20)
	var pv0: int = main.day
	main._rikos_loppu("yliannos", "Testi: yliannos kirjastossa.")  # sama tie kuin rikos/yliannos.gd _lyyhistyy
	_ok(main.state == "cutscene" and main._day_end == "ulko", "yliannos kirjastossa: ELVYTETTY-kohtaus (tila %s, päivän loppu %s)"
		% [main.state, main._day_end])
	var nk := 0
	var t_lose := Time.get_ticks_msec()
	var kuvattu := false
	while (main.state == "cutscene" or main.cutscene.busy) and nk < 6000:
		await _frames(1)
		nk += 1
		if not kuvattu and Time.get_ticks_msec() - t_lose > 2000:  # kohtauksen ajastimet kulkevat oikeassa ajassa
			kuvattu = true
			await _snap("kirjasto_wasted")
	await _frames(20)
	var koti: bool = main.rikos_osa("kamppa").koti()
	print("KJ häviö: tila %s, päivä %d -> %d, kirjasto auki %s, Kajaani näkyy %s, kämppä %s" % [main.state, pv0, main.day,
		main.kirjasto_int.active, main.kajaani.visible, koti])
	_ok(main.state == ("in_kamppa" if koti else "ulkona") and main.day == pv0 + 1 and not main.kirjasto_int.active
		and not main.kajaani.visible, "häviö kirjastossa: herätys kotona, Kajaani kiinni (tila %s)" % main.state)
	await _snap("kirjasto_wasted_aamu")
	print("KJ valmis, vikoja %d" % vikoja)
