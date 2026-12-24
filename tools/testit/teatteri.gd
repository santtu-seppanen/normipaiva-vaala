extends Node
## Kaupunginteatterin lavamies (scripts/teatteri_game.gd, kajaani.gd _build_teatteri_torni, main.gd _start_teatteri).
## Ajo: aja.sh scene teatteri  (kuvat <polku>_tt_*.png).
## Tarkistaa: teatterin ovi ja E-vihje kartalla, kiinni klo 12, pelin aloitus pääohjelman kautta, rajaus (näyttämöaukko
## ja pelaajan kulissi ruudulla, pöydän esineet yli 40 px), lavamiehen asento köydellä ja ukkospellillä (läpimenot),
## koko näytös ohjelmoidulla lavamiehellä (köydet, rekvisiitta oikeaan kulissiin, ukkonen, vaihto pimeässä, kuu,
## esirippu), loppu, palkka, sivutehtävä, kerran päivässä ja tallennus. Erillisellä pelillä virheet: väärä köysi,
## ukkonen liian aikaisin, väärä esine ja toimittamatta jäänyt esine.

const Game := preload("res://scripts/teatteri_game.gd")
const Asento := preload("res://tools/testit/asento.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("TT OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_tt_" + suffix + ".png")
	return "user://tt_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, _path(suffix))
	print("kuva ", suffix)


## Mihin lavamies on menossa: [aseman id, painetaanko perillä, esine pöydältä]. Ikkunan auki olevat (NYT) ensin,
## sitten esineet, sitten valmistautuminen seuraavaan köyteen tai peltiin.
func _goal(g: Node3D, mistakes: Dictionary) -> Array:
	var open: Dictionary = g.open_cues()
	var prep: Array = []
	for id: String in open.keys():
		var c: Dictionary = Game.CUES[id]
		var go: bool = open[id].go
		match str(c.kind):
			"rope":
				var r := int(c.rope)
				if id == mistakes.get("wrong_rope", ""):
					r = 0 if g._fly_down[0] else 1
				if go:
					return ["koysi%d" % r, true, ""]
				prep = ["koysi%d" % r, false, ""]
			"ukkonen":
				if go or id == mistakes.get("early", ""):
					return ["ukkonen", true, ""]
				prep = ["ukkonen", false, ""]
			"vaihto":
				for r: int in (c.ropes as Dictionary).keys():
					if bool(g._fly_down[r]) != bool(c.ropes[r]):
						return ["koysi%d" % r, true, ""]
	for id: String in open.keys():
		var c: Dictionary = Game.CUES[id]
		if c.kind != "prop" or id == mistakes.get("skip", "") or g._given.get(c.actor, "") != "":
			continue
		var want: String = c.prop
		if id == mistakes.get("wrong_prop", ""):
			want = "sateenvarjo"
		if g.holding() == want:
			return ["anna_" + str(c.side), true, ""]
		return ["poyta", true, want]
	if not prep.is_empty():
		return prep
	return []


## Ohjelmoitu lavamies. mistakes: {"wrong_rope": vihje, "early": vihje, "wrong_prop": vihje, "skip": vihje}.
## shots: tila tai vihje -> kuvan nimi (kerran).
func _crew(g: Node3D, mistakes := {}, shots := {}) -> void:
	var iters := 0
	var pressed_at := -99.0
	while g.state() != "loppu" and iters < 30000:
		iters += 1
		var st: String = g.state()
		for id: String in g.open_cues().keys():
			if shots.has(id) and g.open_cues()[id].go:
				var nm: String = shots[id]
				shots.erase(id)
				await _frames(3)
				await _snap(nm)
		if shots.has(st):
			var nm2: String = shots[st]
			if st == "koysi" or st == "ukkonen":
				if g._busy < Game.PULL_S * 0.6:
					shots.erase(st)
					if not g.has_meta("solids_" + st):
						g.set_meta("solids_" + st, Asento.solids(g._pl, g))
					await _frames(3)
					await _snap(nm2)
			else:
				shots.erase(st)
				await _frames(3)
				await _snap(nm2)
		if g._dark and shots.has("pimea"):
			shots.erase("pimea")
			await _frames(3)
			await _snap("pimea")
		match st:
			"poyta":
				var gl: Array = _goal(g, mistakes)
				var want: String = gl[2] if gl.size() > 2 and gl[2] != "" else "pannu"
				if shots.has("poyta_valinta"):
					shots.erase("poyta_valinta")
					for k in 30:  # kamera ehtii lähelle pöytää
						g.advance(0.05)
					await _frames(3)
					var pn: Node3D = g._props["pannu"]
					var a: Vector2 = g._cam.unproject_position(pn.global_position - g._cam.global_basis.x * 0.13)
					var b: Vector2 = g._cam.unproject_position(pn.global_position + g._cam.global_basis.x * 0.13)
					g.set_meta("prop_px", a.distance_to(b))
					await _snap("poyta_valinta")
				if g.choice() != want:
					g.hold_dir(1)
				else:
					g.press()
			"esitys":
				var gl: Array = _goal(g, mistakes)
				if gl.is_empty():
					g.hold_dir(0)
				else:
					var ts: float = g.station_s(gl[0])
					var d: float = ts - g.player_s()
					g.walk_to(ts)
					if absf(d) < 0.02:
						if gl[1] and g._t - pressed_at > 0.5:
							if not (gl[0] == "poyta" and g.holding() == gl[2]):
								g.press()
								pressed_at = g._t
			_:
				g.hold_dir(0)
		g.advance(0.05)
		if iters % 30 == 0:
			await get_tree().process_frame
	print("TT lavamies: %d askelta, tila %s, %s, tulokset %s" % [iters, g.state(), g.info(), g._done])


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	for k in ["teatteri", "teatteri_valmis", "teatteri_hyva"]:
		main.tilat.firsts.erase(k)
	main.clock_min = 12.0 * 60.0
	main.money = 20.0
	main._teatteri_day = -1
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main._enter_kajaani()
	await _frames(30)
	_ok(main.kajaani.spots.has("teatteri"), "teatterin E-paikka kartalla")
	if not main.kajaani.spots.has("teatteri"):
		get_tree().quit()
		return
	var door: Vector3 = main.kajaani.spots.teatteri[0]
	main.kajaani.enter_at(door, 0.0)
	await _frames(20)
	print("TT ovi %s, vihje '%s'" % [door.round(), main.kajaani.hint])
	_ok(main.kajaani.hint.contains("Kaupunginteatteri"), "oven vihje")
	main._on_kajaani_acted("teatteri")
	_ok(main.state == "in_kajaani", "kiinni klo 12 (tila %s, viesti '%s')" % [main.state, main._msg.text])
	# Talo ja ovi ulkoa vapaalla kameralla (juliste vitriinin yllä, ovi).
	var fc := Camera3D.new()
	fc.far = 2000.0
	main.add_child(fc)
	var dg: Vector3 = main.kajaani.to_global(door)
	var ko: Vector3 = main.kajaani.get_meta("spot_out_teatteri", Vector3(0, 0, 1))
	fc.look_at_from_position(dg + ko * 14.0 + ko.cross(Vector3.UP) * 4.0 + Vector3(0, 2.5, 0), dg - ko * 2.0 + Vector3(0, 3.0, 0))
	fc.current = true
	await _frames(4)
	await _snap("talo")
	fc.look_at_from_position(dg + ko * 5.0 + ko.cross(Vector3.UP) * 2.0 + Vector3(0, 1.7, 0), dg - ko * 1.6 + Vector3(0, 1.4, 0))
	await _frames(4)
	await _snap("ovi")
	fc.queue_free()
	main.kajaani.walker.activate_camera()
	main.kajaani.block_interact()
	await _frames(3)

	# --- Näytös pääohjelman kautta: kaikki oikein.
	main.clock_min = 19.0 * 60.0
	var money0: float = main.money
	main._on_kajaani_acted("teatteri")
	await _frames(20)
	var g: Node3D = main._teatteri_game
	_ok(main.state == "minigame" and g != null, "peli alkoi (tila %s)" % main.state)
	if g == null:
		get_tree().quit()
		return
	g.bot = true
	await _frames(10)
	await _snap("aloitus")
	# Rajaus: näyttämöaukon reunat ja pelaaja ruudulla, pelaaja vähintään 60 px korkea.
	var cam: Camera3D = g._cam
	var vs := Vector2(main.get_viewport().get_visible_rect().size)
	var scr := Rect2(Vector2.ZERO, vs)
	var ea := cam.unproject_position(g.to_global(Vector3(-5.2, 0.5, -2.0)))
	var eb := cam.unproject_position(g.to_global(Vector3(5.2, 0.5, -2.0)))
	var pf := cam.unproject_position(g._pl.global_position)
	var ph := cam.unproject_position(g._pl.global_position + Vector3(0, 1.75, 0))
	print("TT rajaus: aukko %s -> %s, pelaaja %s (%.0f px), ruutu %s" % [ea.round(), eb.round(), pf.round(), pf.y - ph.y, vs])
	_ok(scr.has_point(ea) and scr.has_point(eb), "näyttämöaukko ruudulla")
	_ok(scr.has_point(pf) and pf.y - ph.y >= 60.0, "lavamies ruudulla (%.0f px)" % (pf.y - ph.y))
	var lapi: int = Asento.solids(g._pl, g)
	_ok(lapi == 0, "lavamies ei mene lattian tai kalusteiden läpi (%d)" % lapi)
	await _crew(g, {}, {"ylos": "esirippu", "poyta": "poyta", "koysi": "koysi", "ukkonen": "ukkonen", "ukko1": "ukko_vihje",
		"pimea": "pimea", "kuu": "kuu", "alas": "alas", "poyta_valinta": "poyta_valinta"})
	var inf: Dictionary = g.info()
	_ok(int(inf.ok) == Game.CUES.size(), "kaikki vihjeet ajallaan (%d / %d)" % [inf.ok, Game.CUES.size()])
	_ok(int(inf.wrong) == 0 and int(inf.late) == 0, "ei virheitä eikä myöhästymisiä (%d, %d)" % [inf.wrong, inf.late])
	_ok(g.score() >= 0.95, "hyvä ilta (%.2f)" % g.score())
	_ok(not g._fly_down[0] and g._fly_down[1] and g._fly_down[2] and g._fly_down[3], "lopussa metsä ja kuu alhaalla, tupa ylhäällä, esirippu kiinni")
	_ok(int(g.get_meta("solids_koysi", 9)) == 0, "köyden vedossa ei läpimenoja (%d)" % g.get_meta("solids_koysi", 9))
	_ok(int(g.get_meta("solids_ukkonen", 9)) == 0, "ukkospellillä ei läpimenoja (%d)" % g.get_meta("solids_ukkonen", 9))
	_ok(float(g.get_meta("prop_px", 0.0)) >= 40.0, "pöydällä pannu näkyy (%.0f px)" % g.get_meta("prop_px", 0.0))
	for k in 10:
		g.advance(0.05)
	await _frames(4)
	await _snap("loppu")
	# Loppukumarrus: esirippu auki, näyttelijät rivissä ruudulla, kumarrus ja ruusut lavalla.
	for vaihe: Array in [[3.2, "kumarrus"], [5.75, "ruusut"]]:
		while g._t - g._end_t < float(vaihe[0]):
			g.advance(1.0 / 30.0)
			await get_tree().process_frame
		for id: String in g._actors:
			var p := cam.unproject_position((g._actors[id] as Node3D).global_position + Vector3(0, 1.0, 0))
			_ok(scr.grow(-40.0).has_point(p), "%s: %s ruudulla %s" % [vaihe[1], id, p.round()])
		_ok(g._fly[3].position.y > 3.0, "%s: esirippu ylhäällä (%.1f m)" % [vaihe[1], g._fly[3].position.y])
		await _snap(vaihe[1])
	g._end(false)
	await _frames(10)
	print("TT lopussa: tila %s, raha %.0f -> %.0f, viesti '%s'" % [main.state, money0, main.money, main._msg.text])
	_ok(main.state == "in_kajaani", "takaisin Kajaaniin")
	_ok(main.money > money0, "palkka maksettu")
	_ok("teatteri_valmis" in main.tilat.firsts, "sivutehtävä valmis")
	_ok(main._teatteri_day == main.day, "päivä kirjattu")
	var cfg := ConfigFile.new()
	main._save_game()
	cfg.load(main.SAVE_PATH)
	_ok(int((cfg.get_value("kajaani", "teatteri", {}) as Dictionary).get("paiva", -9)) == main.day, "tallennettu")
	main._on_kajaani_acted("teatteri")
	_ok(main.state == "in_kajaani" and main._teatteri_game == null, "kerran päivässä ('%s')" % main._msg.text)

	# --- Virheet erillisellä pelillä.
	var t := Game.new()
	t.bot = true
	t.position = main.TEATTERI_POS + Vector3(0, 0, 60)
	main.add_child(t)
	await _frames(4)
	await _crew(t, {"wrong_rope": "kuu", "early": "ukko1", "wrong_prop": "pannu", "skip": "kirje"}, {"kuu": "huono_kuu"})
	var ti: Dictionary = t.info()
	_ok(int(ti.wrong) >= 3, "virheet kirjattu (%d)" % ti.wrong)
	_ok(int(ti.late) >= 1, "toimittamatta jäänyt esine kirjattu (%d)" % ti.late)
	_ok(str(t._done.get("pannu", "")) == "vaara", "väärä esine (%s)" % t._done.get("pannu", ""))
	_ok(str(t._done.get("kirje", "")) == "tyhja", "kirje jäi tuomatta (%s)" % t._done.get("kirje", ""))
	_ok(t.score() < 0.6, "huono ilta (%.2f)" % t.score())
	await _frames(4)
	await _snap("huono_loppu")
	t._end(false)
	await _frames(4)
	print("TT valmis, vikoja %d" % vikoja)
