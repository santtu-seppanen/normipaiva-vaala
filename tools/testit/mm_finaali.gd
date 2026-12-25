extends Node
## Leijonien MM-kulta tuvan radiossa (scripts/mm_radio_game.gd, mokki_interior.gd _build_radio, main.gd _start_mm).
## Ajo: aja.sh scene mm_finaali  (kuvat <polku>_mm2_*.png).
## Tarkistaa: radio ja vihje tuvassa, päivällä ei finaalia, illalla peli alkaa, rajaus (radio keskellä ja isona,
## Santun pää ruudulla), Santun istuma-asento (seat_report, solids, kuvasarja), antenni kääntyy ja kuuluvuus seuraa
## suuntaa, maalit oikeissa kohdissa (ohjelmoitu kääntäjä pitää kuuluvuuden hyvänä, paitsi tahallaan 2–0:n hetkellä),
## ohi mennyt maali: Santun huuto ja tilanne selviää myöhemmin, erätauon kahvit, loppu 4–1, palkinnot, tallennus ja
## toinen kerta (finaali kuunneltu).

const Game := preload("res://scripts/mm_radio_game.gd")
const Asento := preload("res://tools/testit/asento.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("MM OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_mm2_" + suffix + ".png")
	return "user://mm2_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, _path(suffix))
	print("kuva ", suffix)


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	for k in ["mm_finaali", "mm_kulta", "mm_kaikki_maalit", "mm_kahvit"]:
		main.tilat.firsts.erase(k)
	main.mm_final_done = false
	main.mm_heard = 0
	main.clock_min = 12.0 * 60.0
	main._enter_mokki()
	await _frames(20)
	var mi: Node3D = main.mokki_int
	_ok(mi.radio != null and mi.radio_ant != null, "radio lipastolla")
	mi._santtu_hide()  # tuvassa kävelevä Santtu veisi vihjeen ("Jutskaa Santun kanssa")
	mi.walker.position = mi.SPOTS.radio[0]
	await _frames(10)
	print("MM vihje '%s'" % mi.hint)
	_ok(mi.hint.contains("MM-finaalissa"), "radion vihje")
	await _snap("tupa")
	main._on_mokki_acted("radio")
	await _frames(4)
	_ok(main._mm_game == null, "päivällä ei finaalia")

	# --- Illalla: finaali.
	main.clock_min = 19.0 * 60.0
	main._on_mokki_acted("radio")
	await _frames(12)
	var g = main._mm_game
	_ok(g != null and main.mokki_int.busy, "finaali alkoi")
	if g == null:
		get_tree().quit()
		return
	g.bot = true
	await _frames(6)
	await _snap("alku")
	# Rajaus.
	var cam: Camera3D = g._cam
	var vs := Vector2(main.get_viewport().get_visible_rect().size)
	var rc: Vector3 = g.to_global(g._radio_center())
	var rr: Vector3 = g.to_global(g._radio_center() + g._radio_right() * 0.18)
	var rl: Vector3 = g.to_global(g._radio_center() - g._radio_right() * 0.18)
	var w: float = cam.unproject_position(rl).distance_to(cam.unproject_position(rr))
	var cp: Vector2 = cam.unproject_position(rc)
	var sh: Vector2 = cam.unproject_position(g.to_global(Game.SEAT + Vector3(0, 0.75, 0)))
	print("MM rajaus: radio %.0f px, keskellä %s, Santun pää %s / %s" % [w, cp.round(), sh.round(), vs])
	_ok(w > 120.0 and w < 300.0, "radio isona (%.0f px)" % w)
	_ok(Rect2(vs * 0.2, vs * 0.6).has_point(cp), "radio keskellä")
	_ok(Rect2(Vector2.ZERO, vs).has_point(sh), "Santun pää ruudulla")
	# Santun istuma-asento sohvalla (mittaus maailman kehyksessä).
	var san: Node3D = g._santtu
	var seat_y: float = g.to_global(Game.SEAT).y
	var floor_y: float = g.to_global(Vector3.ZERO).y
	var bad: int = Asento.seat_report(san, main.get_tree().current_scene, seat_y, floor_y, g.global_basis * Game.SEAT_FRONT)
	_ok(bad == 0, "Santun istuma-asento (%d virhettä)" % bad)
	var lapi: int = Asento.solids(san, main.get_tree().current_scene)
	_ok(lapi == 0, "Santtu ei mene sohvan, pöydän tai lattian läpi (%d)" % lapi)
	var vc := Camera3D.new()
	main.add_child(vc)
	vc.current = true
	await Asento.views(vc, _path("x").get_base_dir(), _path("santtu").get_file().get_basename(), san.global_position + Vector3(0, 0.6, 0), 1.8, g.global_basis * Game.SEAT_FRONT, false)
	vc.queue_free()
	cam.current = true
	await _frames(2)

	# --- Ottelu ohjelmoidulla kääntäjällä (aika nelinkertaisena). Kuuluvuus seuraa suuntaa.
	Engine.time_scale = 4.0
	var miss_t: float = Game.time_of(Game.GOALS[1][0])
	var shots := {"kuuluu": false, "kohina": false, "maali": false, "ohi": false, "tauko": false}
	var q_lo := 1.0
	var q_hi := 0.0
	var turned := false
	var a0: float = mi.radio_ant.rotation.y
	while is_instance_valid(g) and g._t < Game.END_S + 10.0:
		var st: Dictionary = g.state()
		var t: float = st.t
		var err: float = wrapf(g.best_dir() - g._ant, -PI, PI)
		var away := t > miss_t - 2.5 and t < miss_t + 0.6
		g.steer = clampf((wrapf(g.best_dir() + PI * 0.5 - g._ant, -PI, PI) if away else err) * 4.0, -1.0, 1.0)
		if st.phase == "tauko" and t > Game.PERIOD_S + 3.0 and t < Game.PERIOD_S + 5.0:
			g.bot_press = true
		if t > 5.0 and t < 20.0:
			q_hi = maxf(q_hi, st.q)
		if away:
			q_lo = minf(q_lo, st.q)
		if not turned and absf(mi.radio_ant.rotation.y - a0) > 0.2:
			turned = true
		if not shots.kuuluu and t > 14.0 and st.q > 0.8:
			shots.kuuluu = true
			await _snap("kuuluu")
		if not shots.maali and st.heard >= 1:
			shots.maali = true
			await _frames(6)
			await _snap("maali")
		if not shots.kohina and away and st.q < 0.3:
			shots.kohina = true
			await _snap("kohina")
		if not shots.ohi and st.goal_i >= 2 and t > miss_t + 0.3:
			shots.ohi = true
			await _frames(4)
			await _snap("ohi")
		if not shots.tauko and st.coffee:
			shots.tauko = true
			await _frames(8)
			await _snap("tauko")
		if st.phase == "loppu" and not shots.has("loppu"):
			shots["loppu"] = true
			await _frames(30)
			await _snap("loppu")
			for h: Node3D in [g._santtu, g._me]:
				var osumat: int = Asento.solids(h, main.get_tree().current_scene)
				_ok(osumat == 0, "tuuletus ei mene kalusteiden läpi (%s, %d)" % ["Santtu" if h == g._santtu else "pelaaja", osumat])
		await get_tree().process_frame
	Engine.time_scale = 1.0
	await _frames(10)
	print("MM kuuluvuus hyvä %.2f, käännetty pois %.2f, antenni kääntyi %s" % [q_hi, q_lo, turned])
	_ok(turned, "antenni kääntyy radiossa")
	_ok(q_hi > 0.85 and q_lo < 0.3, "kuuluvuus seuraa antennin suuntaa")
	print("MM lopussa: tila %s, kuultu %d, valmis %s, viesti '%s'" % [main.state, main.mm_heard, main.mm_final_done, main._msg.text])
	_ok(main.mm_heard == 3, "kolme maalia kuultu, 2–0 meni kohinaan (%d)" % main.mm_heard)
	_ok(main.mm_final_done and "mm_kulta" in main.tilat.firsts, "finaali kuunneltu ja kirjattu")
	_ok("mm_kahvit" in main.tilat.firsts, "erätauon kahvit")
	_ok(not ("mm_kaikki_maalit" in main.tilat.firsts), "maine vain kaikista maaleista")
	_ok(main.state == "in_mokki" and not main.mokki_int.busy and main.mokki_int.walker.visible, "takaisin tupaan")
	await _snap("lopussa_tupa")
	main._save_game()
	var cfg := ConfigFile.new()
	cfg.load(main.SAVE_PATH)
	var mm: Dictionary = cfg.get_value("mokki", "mm_finaali", {})
	_ok(bool(mm.get("kuultu", false)) and int(mm.get("maalit", 0)) == 3, "tallennus %s" % mm)
	main._on_mokki_acted("radio")
	await _frames(4)
	_ok(main._mm_game == null and main._msg.text.contains("kuunneltu"), "toista kertaa ei ('%s')" % main._msg.text)

	# --- Aikataulu: maalit oikeissa kohdissa.
	_ok(absf(Game.time_of(8.0 + 7.0 / 60.0) - 20.29) < 0.05, "1–0 ensimmäisen erän 8.07 (%.2f s)" % Game.time_of(8.0 + 7.0 / 60.0))
	var ck: Array = Game.clock_at(Game.time_of(42.0 + 52.0 / 60.0))
	_ok(ck[1] == 3 and absf(ck[2] - 42.8667) < 0.01, "4–0 kolmannessa erässä 42.52")
	print("MM valmis, vikoja %d" % vikoja)
