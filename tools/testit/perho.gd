extends Node
## Perhonsidonta ja Linnanvirran perhokalastus (scripts/perhonsidonta_game.gd, shore_fish_game.gd gear "perho",
## kajaani.gd _build_perho, main.gd _start_perho). Ajo: aja.sh scene perho  (kuvat <polku>_ph_*.png).
## Tarkistaa: pöytä ja E-paikka kartalla (kuva rannalta: pöytä, Reijo, joki ja linna), kiinni yöllä, sidonnan vaiheet
## (valinta, pohjalanka, sulka, kierto, valmis perho) ohjelmoidulla sitojalla, perhon laatu, heitto virtaan, perho
## ajelehtii alavirtaan, nousu ja tartunta, väsytys (E painetaan ohjelmasta), saalis, paluu Kajaaniin ja sivutehtävä.
## Erikseen: sopimaton koukku ja huolimaton sidonta heikentävät perhoa, ja huono perho saa harvemmin nousuja.

const Tie := preload("res://scripts/perhonsidonta_game.gd")
const Asento := preload("res://tools/testit/asento.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("PH OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_ph_" + suffix + ".png")
	return "user://ph_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, _path(suffix))
	print("kuva ", suffix)


## Odottaa, kunnes ehto täyttyy tai aikaraja loppuu (vähintään max_frames ruutua ja 1/60 s ruutua kohden).
func _until(cond: Callable, max_frames := 600) -> bool:
	var t0 := Time.get_ticks_msec()
	var i := 0
	while i < max_frames or Time.get_ticks_msec() - t0 < max_frames * 1000 / 60:
		if cond.call():
			return true
		await get_tree().process_frame
		i += 1
	return cond.call()


## Ruudun piirtoaika (ms, suoritin + näytönohjain) 40 ruudun keskiarvona kaikista käytössä olevista näkymistä.
func _nopeus(nimi: String) -> void:
	var nakymat: Array = [main.get_viewport().get_viewport_rid()]
	for v: Node in main.find_children("*", "SubViewport", true, false):
		if (v as SubViewport).render_target_update_mode == SubViewport.UPDATE_ALWAYS:
			nakymat.append((v as SubViewport).get_viewport_rid())
	for r: RID in nakymat:
		RenderingServer.viewport_set_measure_render_time(r, true)
	await _frames(10)
	var cpu := 0.0
	var gpu := 0.0
	for i in 40:
		await get_tree().process_frame
		for r: RID in nakymat:
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(r) / 40.0
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(r) / 40.0
	print("PH nopeus %s: %d näkymää, suoritin %.1f ms, näytönohjain %.1f ms" % [nimi, nakymat.size(), cpu, gpu])


## Sitoo perhon alusta korttiin asti. valinta = [koukku, lanka, sulka]. huono: löysät kierrokset, sulka sivuun, kireys yli
## punaisen ja lakka silmään.
func _sido(tie, valinta: Array, huono: bool, etu: String) -> void:
	tie.bot = true
	await _frames(8)
	await _snap(etu + "istuu")
	_ok(await _until(func() -> bool: return tie.phase() == "valinta", 400), "tarvikkeiden valinta")
	for r in 3:
		tie.select(r, valinta[r])
	await _frames(12)
	await _snap(etu + "valinta")
	tie.press()
	await _until(func() -> bool: return tie.phase() == "kiinnitys" and tie._vt > 1.5, 400)
	await _snap(etu + "kiinnitys")
	if not huono:
		await _nopeus("sidonta")
	_ok(await _until(func() -> bool: return tie.phase() == "pohja" and tie._vt > 0.5, 600), "koukku leuoissa ja lanka pitimessä")
	for w in Tie.WRAPS:
		await _until(func() -> bool: return tie._nopea < 0.0 and (absf(tie._ang) > 1.0 if huono else absf(tie._ang) < 0.12), 600)
		if w == 2:
			await _snap(etu + "pohja")
		tie.press()
		await _frames(2)
	_ok(await _until(func() -> bool: return tie.phase() == "sulka" and tie._vt > 0.6, 900), "pyrstö kiinni ja sulka esille")
	await _until(func() -> bool: return absf(tie._feather_x - tie._merkki() + (0.2 if huono else 0.0)) < 0.02, 900)
	await _snap(etu + "sulka")
	tie.press()
	_ok(await _until(func() -> bool: return tie.phase() == "kierto", 900), "pihdit sulan kärjessä")
	var kuvattu := false
	for i in 3000:
		if tie.phase() != "kierto":
			break
		tie.set_hold(tie._tension < (1.2 if huono and tie._u < 0.4 else 0.66))
		if not kuvattu and tie._u > 0.55:
			kuvattu = true
			await _snap(etu + "kierto")
		await get_tree().process_frame
	tie.set_hold(false)
	_ok(await _until(func() -> bool: return tie._solmu_valmis(), 900), "pää solmittu")
	await _snap(etu + "solmu")
	tie.press()
	await _until(func() -> bool: return tie.phase() == "lakka" and tie._vt > 1.1, 600)
	await _until(func() -> bool: return absf(tie._neula_x - tie._paan_osuus() - (0.12 if huono else 0.0)) < 0.02, 600)
	await _snap(etu + "lakka")
	tie.press()
	_ok(await _until(func() -> bool: return tie.phase() == "valmis" and tie._vt > 1.6, 600), "perho valmis")
	await _snap(etu + "valmis")
	# Kuplan nokka suuhun: puhujan paikka näyttämön kautta sama kuin rannan kameralla suoraan.
	var suu: Vector3 = tie._suu(tie.isanta.solmu)
	var a2: Vector2 = tie._cam.unproject_position(tie.kaukaa * suu)
	var b2: Vector2 = main.get_viewport().get_camera_3d().unproject_position(suu)
	_ok(a2.distance_to(b2) < 4.0 and tie._cam.unproject_position(tie._huutelu.paikka).distance_to(a2) < 30.0,
		"kuplan nokka suussa (%s, rannalta %s, kupla %s)" % [a2.round(), b2.round(), tie._cam.unproject_position(tie._huutelu.paikka).round()])


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	for k in ["perho", "perho_sidottu", "perho_taimen", "perho_iso_taimen"]:
		main.tilat.firsts.erase(k)
	main.clock_min = 23.0 * 60.0
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main._enter_kajaani()
	await _frames(30)
	var kj: Node3D = main.kajaani
	_ok(kj.spots.has("perho"), "perhokalastajien E-paikka kartalla")
	if not kj.spots.has("perho"):
		get_tree().quit()
		return
	var ep: Vector3 = kj.spots.perho[0]
	var sp: Vector3 = kj.perho_spot()
	var dir: Vector3 = kj.perho_dir()
	var wy: float = kj.water_y(sp.x + dir.x * 8.0, sp.z + dir.z * 8.0)
	print("PH ranta %s (maa %.2f, vesi %.2f), E %s" % [sp.round(), sp.y, wy, ep.round()])
	_ok(not kj.is_water(sp.x, sp.z) and sp.y - wy > 0.1 and sp.y - wy < 1.5, "rantapiste maalla veden yllä (%.2f m)" % (sp.y - wy))
	var fan := true
	for t in range(3, 17):
		fan = fan and kj.is_water(sp.x + dir.x * t, sp.z + dir.z * t)
	_ok(fan, "edessä vettä 3–16 m")
	kj.enter_at(ep, atan2(-dir.x, -dir.z))
	await _frames(20)
	print("PH vihje '%s'" % kj.hint)
	_ok(kj.hint.contains("Perhokalastajat"), "pöydän vihje")
	main._on_kajaani_acted("perho")
	_ok(main.state == "in_kajaani" and main._perho_game == null, "kiinni klo 23 ('%s')" % main._msg.text)
	main.clock_min = 12.0 * 60.0
	await _frames(20)
	# Rannalta: pöytä, Reijo, joki ja linna ylävirrassa.
	var fc := Camera3D.new()
	fc.far = 2000.0
	main.add_child(fc)
	var side := dir.cross(Vector3.UP)
	var tg: Vector3 = kj.to_global(sp - dir * 3.4 + side * 1.6)
	fc.look_at_from_position(tg - dir * 4.5 - side * 3.0 + Vector3(0, 2.2, 0), tg + dir * 4.0 + Vector3(0, 0.4, 0))
	fc.current = true
	await _frames(4)
	await _snap("poyta")
	fc.look_at_from_position(tg - dir * 1.5 + side * 1.1 + Vector3(0, 1.75, 0), tg - side * 0.2 + Vector3(0, 0.75, 0))
	await _frames(4)
	await _snap("poyta_lahi")
	# Reijon istuma-asento: lantio istuimella, jalat maassa, kasvot sitojaan päin, ei läpimenoja (CLAUDE.md asennot).
	var pk: Node3D = kj.get_node("Perhokalastajat")
	var reijo: Node3D = null
	for ch in pk.get_children():
		if ch.has_meta("perho_reijo"):
			reijo = ch
	_ok(reijo != null, "Reijo pöydän ääressä")
	if reijo != null:
		# Mitat maailman kehyksessä (pk on kierretty): istuimen pinta ja maa jalkojen kohdalla pöydän tiedoista.
		var seat_y: float = pk.to_global(pk.get_meta("perho_seat")).y
		var floor_y: float = pk.to_global(Vector3(0, float(pk.get_meta("perho_floor")), 0)).y
		var bad: int = Asento.seat_report(reijo, main.get_tree().current_scene, seat_y, floor_y, pk.global_basis * (pk.get_meta("perho_etu") as Vector3))
		_ok(bad == 0, "Reijon istuma-asento (%d virhettä)" % bad)
		var lapi: int = Asento.solids(reijo, main.get_tree().current_scene)
		_ok(lapi == 0, "Reijo ei mene tuolin, pöydän tai maan läpi (%d)" % lapi)
		var front: Vector3 = pk.global_basis * (pk.get_meta("perho_etu") as Vector3)
		await Asento.views(fc, _path("x").get_base_dir(), _path("reijo").get_file().get_basename(), reijo.global_position + Vector3(0, 0.7, 0), 2.0, front, false)
	fc.queue_free()
	kj.walker.activate_camera()
	kj.block_interact()
	await _frames(3)

	await _nopeus("kävely pöydän vieressä")
	# --- Sidonta pääohjelman kautta: nymfi oikealla koukulla.
	main.clock_min = 10.0 * 60.0
	main._on_kajaani_acted("perho")
	await _frames(10)
	var tie = main._perho_game
	_ok(main.state == "minigame" and tie != null and tie.get_script() == Tie, "sidonta alkoi (tila %s)" % main.state)
	if tie == null:
		get_tree().quit()
		return
	var poyta: Node3D = tie.get_parent().get_node("Perhopoyta")
	_ok(tie.global_position.length() < 1000.0 and poyta.global_position.distance_to(tie.global_position) < 0.01, "peli ja pöytä tarkalla näyttämöllä (%s)" % tie.global_position.round())
	_ok(main.get_viewport().get_camera_3d().global_position.distance_to(kj.to_global(ep)) < 4.0, "pääikkunan kamera rannalla (äänet ja etäisyysrajat)")
	_ok(not kj.walker.visible and not main._hud.visible, "kävelijä ja HUD piilossa")
	_ok(tie.isanta.get("nimi", "") == "Reijo", "Reijo neuvoo vierestä")
	print("PH huutelijat %s" % [tie.huutelijat.map(func(h: Dictionary) -> String: return h.nimi)])
	await _sido(tie, [1, 1, 1], false, "")
	var q: float = tie._quality()
	_ok(tie._wraps_ok == Tie.WRAPS, "pohjalanka %d / %d kierrosta" % [tie._wraps_ok, Tie.WRAPS])
	_ok(tie._tie_err <= Tie.TIE_TOL, "sulka sidontakohtaan (virhe %.3f)" % tie._tie_err)
	_ok(tie._kierto_tila() == "ok", "kierto vihreällä (%.2f)" % tie._tasaisuus)
	_ok(q >= 0.95, "huolellinen perho, laatu %.2f" % q)
	tie.press()
	await _until(func() -> bool: return main._perho_game != null and main._perho_game.get_script() == main.ShoreFishGame, 200)
	var g = main._perho_game
	_ok(g != null and g.get_script() == main.ShoreFishGame and g.gear == "perho", "perho rannalle heittämään")
	if g == null or g.get_script() != main.ShoreFishGame:
		get_tree().quit()
		return
	_ok(main.perho_last.get("type", "") == "nymfi", "sidottu nymfi (%s)" % main.perho_last.get("name", ""))
	_ok("perho_sidottu" in main.tilat.firsts, "hyvä perho kirjattu")
	await _frames(30)
	await _snap("ranta")

	# --- Heitto, ajelehtiminen, nousu, väsytys.
	g._charge = 0.55
	g._cast()
	_ok(g._state == "drift", "perho virrassa (%s)" % g._state)
	var b0: Vector3 = g._bob
	g._will_rise = false
	await _frames(45)
	var moved: Vector3 = g._bob - b0
	print("PH ajelehti %.2f m, suunta %s, virta %s" % [moved.length(), moved.normalized(), g.current.normalized()])
	_ok(moved.length() > 0.3 and moved.normalized().dot(g.current.normalized()) > 0.9, "perho ajelehtii alavirtaan")
	var cam: Camera3D = g._cam
	var fa: Vector2 = cam.unproject_position(g._float.global_position)
	var fb: Vector2 = cam.unproject_position(g._float.global_position + cam.global_basis.x * 0.1)
	var vs := Vector2(main.get_viewport().get_visible_rect().size)
	print("PH perho ruudulla %s, 10 cm = %.1f px" % [fa.round(), fa.distance_to(fb)])
	_ok(Rect2(Vector2.ZERO, vs).has_point(fa), "perho ruudulla")
	var ra: Vector2 = cam.unproject_position(g._fly_ring.global_position - cam.global_basis.x * 0.35)
	var rb: Vector2 = cam.unproject_position(g._fly_ring.global_position + cam.global_basis.x * 0.35)
	print("PH perhon rengas %.0f px" % ra.distance_to(rb))
	_ok(g._fly_ring.visible and ra.distance_to(rb) >= 30.0, "perhon rengas näkyy (%.0f px)" % ra.distance_to(rb))
	await _snap("ajelehtii")
	# Taimen nousee: kala valitaan, kunnes nymfille tulee taimen (laji arvotaan perhon tyypin mukaan).
	var fish: Dictionary = {}
	for k in 20:
		fish = g._pick_river()
		if fish.nom == "taimen":
			break
	g._fish = fish
	g._will_rise = true
	g._bite_at = g._t + 0.3
	var rose: bool = await _until(func() -> bool: return g._state == "bite", 120)
	_ok(rose, "kala nousi perhoon (%s)" % g._state)
	await _snap("nousu")
	g._hook()
	var landed := false
	var shot_reel := false
	for i in 2400:
		if g._state != "reel":
			break
		if g._tension < 0.55:
			Input.action_press("interact")
		elif g._tension > 0.7:
			Input.action_release("interact")
		if i == 60 and not shot_reel:
			shot_reel = true
			await _snap("vasytys")
		await get_tree().process_frame
	Input.action_release("interact")
	landed = g.catch.size() == 1
	print("PH saalis %s, tila %s" % [g.catch, g._state])
	_ok(landed and g.catch[0].nom == "taimen", "taimen maihin")
	await _frames(25)
	await _snap("saalis")
	# Rise chance: huono perho saa harvemmin nousuja.
	g.fly = {"type": "nymfi", "quality": 0.3}
	var low: float = g.rise_chance()
	g.fly = {"type": "nymfi", "quality": 1.0}
	var high: float = g.rise_chance()
	_ok(low < high - 0.3, "laatu vaikuttaa nousuihin (%.2f < %.2f)" % [low, high])
	# Lopetus: F rannalla.
	await _until(func() -> bool: return g._state == "idle", 300)
	var saalis0: int = main.saalis.size()
	var clock0: float = main.clock_min
	for k in 3:  # F rannalla (yritetään muutaman kerran, jos painallus osuu ruutujen väliin)
		Input.action_press("mount")
		await _frames(2)
		Input.action_release("mount")
		await _frames(2)
		print("PH F painettu: tila %s" % (g._state if is_instance_valid(g) else "vapautettu"))
		if not is_instance_valid(g) or g._state == "end":
			break
	await _until(func() -> bool: return main._perho_game == null, 300)
	await _frames(10)
	print("PH lopussa: tila %s, kello %.0f -> %.0f, saalis %d -> %d, viesti '%s'" % [main.state, clock0, main.clock_min,
		saalis0, main.saalis.size(), main._msg.text])
	_ok(main.state == "in_kajaani", "takaisin Kajaaniin")
	_ok(main.saalis.size() == saalis0 + 1, "kala kassiin")
	_ok(main.clock_min > clock0, "aika kului")
	_ok("perho_taimen" in main.tilat.firsts, "sivutehtävä valmis (taimen omalla perholla)")
	await _snap("kajaani_lopussa")

	# --- Sidonnan virheet erillisellä pelillä: väärä koukku ja huolimattomuus.
	var t2 = Tie.new()
	_ok(poyta.get_parent() == pk and poyta.global_position.distance_to(tg) < 3.0, "pöytä takaisin rannalla")
	# --nopea pitää 3D:n poissa kuvien välillä, joten maailman näkyminen tarkistetaan vain piirtävässä ajossa.
	_ok(not main.get_tree().root.disable_3d or not RenderingServer.render_loop_enabled, "maailma näkyy taas")
	var lava: Node = main.TarkkaNayttamo.new()
	main.add_child(lava)
	lava.avaa(poyta)
	t2.osat = poyta.get_meta("osat")
	t2.kaukaa = lava.siirto
	t2.isanta = {"nimi": "Reijo", "solmu": reijo}
	lava.lava.add_child(t2)
	await _sido(t2, [0, 0, 2], true, "huono_")  # kuivaperhokoukku ja marabou
	var q2: float = t2._quality()
	print("PH huono perho: %s, laatu %.2f" % [t2.fly, q2])
	_ok(t2._wraps_bad == Tie.WRAPS and t2._tie_err > Tie.TIE_TOL and t2._kierto_tila() == "rikki" and t2._lakka == "silma", "virheet kirjattu")
	_ok(q2 <= 0.3, "huono perho, laatu %.2f" % q2)
	var loppui := [false]
	t2.finished.connect(func() -> void: loppui[0] = true)
	t2.press()
	await _until(func() -> bool: return loppui[0], 200)
	lava.sulje()
	await _frames(3)
	for n: String in ["pidin", "pihdit", "sakset", "neula"]:
		_ok(((poyta.get_meta("osat") as Dictionary)[n] as Node3D).transform.is_equal_approx(preload("res://scripts/perhotarvikkeet.gd").lepo(n)), "%s palasi huovalle" % n)
	kj.walker.activate_camera()
	await _frames(4)
	print("PH valmis, vikoja %d" % vikoja)
