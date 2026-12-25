extends Node
## Jäänhoitaja Kajaanin jäähallissa (scripts/jaahalli_game.gd, kajaani.gd FACADE_SIGNS 828196483, main.gd _start_jaahalli).
## Ajo: aja.sh scene jaahalli  (kuvat <polku>_jh_*.png).
## Tarkistaa: jäähallin ovi ja E-vihje kartalla, kiinni ennen klo 18, pelin aloitus (kone tallissa, kamera rajaa koneen
## n. 230 px:n kokoiseksi), hoidettu jää muuttuu (kuva ja pienoiskartta), kehä laitoja pitkin ja sisäkierrokset
## (ohjelmoitu kuljettaja, pelin aika kirjataan), kiekon kolahdus (raita ja pysähdys), kiekon heitto katsomoon,
## laitaan ajo (kolahdus), paluu portista, tulos ja palkka, kerran päivässä ja tallennus.

const Game := preload("res://scripts/jaahalli_game.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("JH OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_jh_" + suffix + ".png")
	return "user://jh_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	var piirto := RenderingServer.render_loop_enabled  # --nopea: piirto päällä vain kuvan ajan
	RenderingServer.render_loop_enabled = true
	get_viewport().disable_3d = false
	if not piirto:
		await _frames(2)
	await load("res://tools/testit/ruutu.gd").piirra(self)
	get_viewport().get_texture().get_image().save_png(_path(suffix))
	RenderingServer.render_loop_enabled = piirto
	get_viewport().disable_3d = not piirto
	print("kuva ", suffix)


## Kierros pyöristettynä suorakaiteena (inset reunasta), alkaen +Z-sivulta x = x0 kohdasta -X-suuntaan.
## Kulmissa kaarre on laitojen kaarta pienempi (cinset), jotta koneen kulmat eivät osu pyöristettyyn laitaan.
## Reitti ja parametrit viritetty Python-mallilla samoilla säännöillä (0 kolahdusta, n. 90 %, 150 s).
func _loop(inset: float, x0: float, cinset: float) -> Array:
	var hx := Game.HX - inset
	var hz := Game.HZ - inset
	var r := minf(maxf(Game.CR - cinset, 4.0) if cinset < Game.CR - 4.0 else 4.0, hz)
	var pts: Array = []
	var cx := hx - r
	var cz := hz - r
	# Vastapäivään +Z-sivulta: +Z-sivu (-X), -X-pääty, -Z-sivu (+X), +X-pääty, takaisin +Z-sivulle.
	for x in range(int(x0), int(-cx), -2):
		pts.append(Vector2(x, hz))
	for s in 9:
		var a := PI / 2.0 + s * PI / 2.0 / 8.0
		pts.append(Vector2(-cx, cz) + Vector2(cos(a), sin(a)) * r)
	for s in 9:
		var a := PI + s * PI / 2.0 / 8.0
		pts.append(Vector2(-cx, -cz) + Vector2(cos(a), sin(a)) * r)
	for x in range(int(-cx), int(cx), 2):
		pts.append(Vector2(x, -hz))
	for s in 9:
		var a := PI * 1.5 + s * PI / 2.0 / 8.0
		pts.append(Vector2(cx, -cz) + Vector2(cos(a), sin(a)) * r)
	for s in 9:
		var a := s * PI / 2.0 / 8.0
		pts.append(Vector2(cx, cz) + Vector2(cos(a), sin(a)) * r)
	for x in range(int(cx), int(x0), -2):
		pts.append(Vector2(x, hz))
	return pts


## Ohjelmoitu kuljettaja (pure pursuit): seuraa reittiä, ohjaa kohti 4 m edellä olevaa pistettä. Pelin aika kulkee
## askelten mukana (g._t), joten aikaraja mitataan kuten pelaajalla.
## Kamera ei hypähdä, kun kone ajaa kentän poikki ja ympäri (tulostaulun väistö teki 0,25 m:n portaita): konetta siirretään
## 4 m/s 60 ruutua sekunnissa ja mitataan, kuinka paljon korkeuden muutos vaihtelee peräkkäisissä ruuduissa (nykäys).
func _kameran_tasaisuus(g: Node3D) -> void:
	var talteen := [g._pos, g._yaw, g._cam_yaw, g._cam_y, g._cam.transform]
	var nykays := 0.0
	var suurin := 0.0
	var edessa := 0
	var ruutuja := 0
	var valaisin := INF  # kameran pienin etäisyys kentän kattovalaisimeen (läpi tai aivan vierestä: vaalea pinta peittää kuvan)
	for y0: float in [-10.0, -4.0, 0.0, 4.0, 10.0]:
		for suunta: float in [1.0, -1.0]:
			g._yaw = -PI / 2.0 * suunta  # ajosuunta +X tai -X
			g._pos = Vector2(-24.0 * suunta, y0)
			g._cam_yaw = g._yaw
			g._aim_cam(1.0)
			var ed: float = g._cam.position.y
			var ed_askel := 0.0
			for i in 720:
				g._pos.x += suunta * 4.0 / 60.0
				g._aim_cam(2.5 / 60.0)
				var y: float = g._cam.position.y
				suurin = maxf(suurin, absf(y - ed))
				nykays = maxf(nykays, absf(y - ed - ed_askel))
				ed_askel = y - ed
				ed = y
				ruutuja += 1
				var lx := clampf(roundf(g._cam.position.x / 8.0), -3.0, 3.0) * 8.0
				var lz := clampf(roundf(g._cam.position.z / 9.0), -1.0, 1.0) * 9.0
				valaisin = minf(valaisin, g._cam.position.distance_to(Vector3(lx, Game.LAMPPU_Y, lz)))
				var katse: Vector3 = g._cam.position - g._cam.basis.z * 30.0
				if AABB(Vector3(-2.2, 7.2, -2.2), Vector3(4.4, 2.9, 4.4)).intersects_segment(g._cam.position, katse) != null:
					edessa += 1
	g._pos = talteen[0]
	g._yaw = talteen[1]
	g._cam_yaw = talteen[2]
	g._cam_y = talteen[3]
	g._cam_vy = 0.0
	g._cam.transform = talteen[4]
	print("JH kamera: korkeus muuttuu enintään %.0f mm ruudussa, nykäys %.0f mm, taulu edessä %d / %d ruutua" % [suurin * 1000.0, nykays * 1000.0, edessa, ruutuja])
	_ok(nykays < 0.03, "kamera liukuu tulostaulun ohi (nykäys %.0f mm, portaina 250 mm)" % (nykays * 1000.0))
	_ok(valaisin > 0.6, "kamera pysyy kattovalaisimien alla (lähimmillään %.2f m)" % valaisin)
	_ok(edessa < 30, "tulostaulu ei peitä kuvan keskustaa (%d / %d ruutua)" % [edessa, ruutuja])


func _drive(g: Node3D, route: Array, snap_at := {}) -> void:
	var idx := 0
	var steps := 0
	var back := 0.0  # laitaan jumiutuessa peruutus (kuten pelaaja)
	var still := 0
	var bumps0: int = g._bumps
	while idx < route.size() and steps < 20000:
		for k in 150:
			var pos: Vector2 = g._pos
			if g._bumps != bumps0 or still > 20:
				bumps0 = g._bumps
				still = 0
				back = 1.4
			if back > 0.0:
				back -= 0.05
				var e0 := wrapf(atan2(-(route[mini(idx, route.size() - 1)] as Vector2 - pos).x,
					-(route[mini(idx, route.size() - 1)] as Vector2 - pos).y) - g._yaw, -PI, PI)
				g._drive_step(0.05, -1.0, -signf(e0))
				g._t += 0.05
				steps += 1
				continue
			still = still + 1 if absf(g._v) < 0.3 else 0
			while idx < route.size() and pos.distance_to(route[idx]) < 5.5:
				idx += 1
			if idx >= route.size():
				break
			var tgt: Vector2 = route[idx]
			var d := tgt - pos
			var want := atan2(-d.x, -d.y)
			var err := wrapf(want - g._yaw, -PI, PI)
			var thr := 1.0 if absf(err) < 0.5 else 0.55
			g._drive_step(0.05, thr, clampf(err * 2.2, -1.0, 1.0))
			g._t += 0.05
			steps += 1
		if snap_at.has(idx / 50):
			var nm: String = snap_at[idx / 50]
			snap_at.erase(idx / 50)
			g._cam_yaw = g._yaw  # botti ajaa 7,5 s ruudussa: kamera koneen taakse ennen kuvaa
			await _frames(3)
			await _snap(nm)
		await get_tree().process_frame
	print("JH ajo: askelia %d, reittipiste %d/%d" % [steps, idx, route.size()])


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	for k in ["jaahalli", "jaahalli_valmis", "jaahalli_peilijaa"]:
		main.tilat.firsts.erase(k)
	main.clock_min = 17.0 * 60.0
	main.money = 20.0
	main._jaa_day = -1
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main._enter_kajaani()
	await _frames(30)
	_ok(main.kajaani.spots.has("jaahalli"), "jäähallin E-paikka kartalla")
	if not main.kajaani.spots.has("jaahalli"):
		get_tree().quit()
		return
	var door: Vector3 = main.kajaani.spots.jaahalli[0]
	main.kajaani.enter_at(door, 0.0)
	await _frames(20)
	print("JH ovi %s, vihje '%s'" % [door.round(), main.kajaani.hint])
	_ok(main.kajaani.hint.contains("Jäähalli"), "oven vihje")
	main._on_kajaani_acted("jaahalli")
	_ok(main.state == "in_kajaani", "kiinni klo 17 (tila %s, viesti '%s')" % [main.state, main._msg.text])
	# Ovi ulkoa vapaalla kameralla.
	var fc := Camera3D.new()
	fc.far = 2000.0
	main.add_child(fc)
	var dg: Vector3 = main.kajaani.to_global(door)
	var ko: Vector3 = main.kajaani.get_meta("spot_out_jaahalli", Vector3(0, 0, 1))
	fc.look_at_from_position(dg + ko * 16.0 + ko.cross(Vector3.UP) * 6.0 + Vector3(0, 3.0, 0), dg - ko * 2.0 + Vector3(0, 3.5, 0))
	fc.current = true
	await _frames(4)
	await _snap("ovi")
	fc.queue_free()
	main.kajaani.walker.activate_camera()
	main.kajaani.block_interact()
	await _frames(3)

	# --- Peli pääohjelman kautta: koko hoito ohjelmoidulla kuljettajalla.
	main.clock_min = 18.5 * 60.0
	main._on_kajaani_acted("jaahalli")
	await _frames(20)
	var g: Node3D = main._jaa_game
	_ok(main.state == "minigame" and g != null, "peli alkoi (tila %s)" % main.state)
	if g == null:
		get_tree().quit()
		return
	g.bot = true
	await _frames(10)
	await _snap("aloitus")
	# Rajaus: koneen pituus ja paikka ruudulla.
	var cam: Camera3D = g._cam
	var f3 := Vector3(g._fwd().x, 0, g._fwd().y)
	var mc: Vector3 = g.to_global(Vector3(g._pos.x, 0.6, g._pos.y))
	var a := cam.unproject_position(mc - f3 * 2.2)
	var b := cam.unproject_position(mc + f3 * 2.2)
	var vs := Vector2(main.get_viewport().get_visible_rect().size)
	print("JH rajaus: kone %.0f px, keskikohta %s / %s" % [a.distance_to(b), ((a + b) / 2.0).round(), vs])
	_kameran_tasaisuus(g)
	_ok(a.distance_to(b) > 140.0 and a.distance_to(b) < 340.0, "kone ruudulla sopivan kokoisena (%.0f px)" % a.distance_to(b))
	_ok(Rect2(Vector2.ZERO, vs).has_point((a + b) / 2.0), "kone ruudulla")
	var hx := Game.HX
	var route: Array = [Vector2(hx - 4.0, 0.0), Vector2(hx - 9.0, 1.5), Vector2(hx - 13.0, 5.0), Vector2(hx - 16.0, 9.0),
		Vector2(hx - 19.0, 12.5), Vector2(hx - 23.0, 13.75)]
	for k in 5:
		route.append_array(_loop(1.5 + k * 2.1, hx - 18.0, 2.0 + k * 2.1))
	# Keskikaistat: z +3 (-X), lenkki länsipäässä, z -3 (+X), lenkki itäpäässä, z 0 (-X), lenkki ja ulos portista.
	for x in range(int(hx - 18.0), -16, -2):
		route.append(Vector2(x, 3.0))
	route.append_array([Vector2(-20.0, 5.5), Vector2(-24.0, 0.0), Vector2(-20.0, -3.0)])
	for x in range(-16, int(hx - 12.0), 2):
		route.append(Vector2(x, -3.0))
	route.append_array([Vector2(hx - 8.0, -4.5), Vector2(hx - 5.0, 0.0), Vector2(hx - 9.0, 2.0)])
	for x in range(int(hx - 12.0), -16, -2):
		route.append(Vector2(x, 0.0))
	route.append_array([Vector2(-20.0, -6.0), Vector2(-14.0, -7.0), Vector2(-6.0, -1.5), Vector2(4.0, 0.0), Vector2(hx - 2.0, 0.0),
		Vector2(hx + 3.0, 0.0)])
	var c0: float = g.cover()
	await _drive(g, route, {1: "kehä", 4: "puolivali"})
	# Viimeinen reittipiste on katseen (5,5 m) sisällä jo ennen porttia: suoraan ulos portista talliin.
	for k in 80:
		if g._phase != "ajo":
			break
		g._drive_step(0.05, 0.6, clampf(g._pos.y * 0.3, -1.0, 1.0))  # +X-suunnassa positiivinen ohjaus vie -Z:aan
		g._t += 0.05
		await get_tree().process_frame
	await _frames(6)
	var c1: float = g.cover()
	print("JH tulos: hoidettu %.1f %%, pelin aika %.0f / %.0f s, kolahduksia %d, kiekkoja %d, myöhässä %s, vaihe %s" % [
		c1 * 100.0, g._t, Game.PAUSE_S, g._bumps, g._hits, g._late, g._phase])
	_ok(c0 < 0.01 and c1 > 0.85, "jää hoidettu (%.1f %% -> %.1f %%)" % [c0 * 100.0, c1 * 100.0])
	_ok(g._phase == "loppu", "kone palasi portista (vaihe %s)" % g._phase)
	_ok(not g._late, "ehti erätauon aikana (%.0f s)" % g._t)
	await _frames(4)
	await _snap("loppu")
	# Ylhäältä: koko kenttä (hoidettu jää ja raidat).
	var oc := Camera3D.new()
	g.add_child(oc)
	oc.fov = 80.0
	oc.look_at_from_position(g.to_global(Vector3(0, 9.8, 19)), g.to_global(Vector3(0, 0, -3)))
	oc.current = true
	await _frames(4)
	await _snap("ylhaalta")
	oc.queue_free()
	var money0: float = main.money
	g._end(false)
	await _frames(10)
	print("JH lopussa: tila %s, rahaa %.2f -> %.2f, viesti '%s'" % [main.state, money0, main.money, main._msg.text])
	_ok(main.state == "in_kajaani", "takaisin Kajaaniin")
	_ok(main.money > money0, "palkka maksettu")
	_ok(main._jaa_day == main.day, "kerran päivässä merkitty")
	_ok("jaahalli_valmis" in main.tilat.firsts, "sivutehtävä valmis (≥ 88 %)")
	main.kajaani.block_interact()
	await _frames(3)
	main._on_kajaani_acted("jaahalli")
	await _frames(4)
	_ok(main.state == "in_kajaani" and main._jaa_game == null, "toista kertaa ei samana päivänä ('%s')" % main._msg.text)
	main._save_game()
	var cfg := ConfigFile.new()
	cfg.load(main.SAVE_PATH)
	var jh: Dictionary = cfg.get_value("kajaani", "jaahalli", {})
	_ok(int(jh.get("paiva", -1)) == main.day and int(jh.get("ennatys", 0)) >= 85, "tallennus %s" % jh)

	# --- Mekaniikka erillisellä pelillä: kiekko, heitto ja laita.
	var t := Game.new()
	t.bot = true
	t.pucks_n = 2
	t.seed_i = 4
	t.position = Vector3(-32000, 0, -20000)
	main.add_child(t)
	await _frames(8)
	t._pos = Vector2(0, 0)
	t._yaw = PI / 2.0  # -X
	t._have_prev = false
	t._cam_yaw = t._yaw
	var p0: Dictionary = t._pucks[0]
	p0.p = Vector2(-6.0, 0.0)
	(p0.node as Node3D).position = Vector3(-6.0, 0.02, 0.0)
	var pk1: Dictionary = t._pucks[1]
	pk1.p = Vector2(10.0, 8.0)
	(pk1.node as Node3D).position = Vector3(10.0, 0.02, 8.0)
	for k in 40:
		t._drive_step(0.05, 1.0, 0.0)
	var cov_mid: float = t.cover()
	for k in 30:
		t._drive_step(0.05, 1.0, 0.0)
	print("JH kiekko: osumia %d, hoidettu %.2f %% -> %.2f %%" % [t._hits, cov_mid * 100.0, t.cover() * 100.0])
	_ok(t._hits == 1 and not bool(p0.alive) and not (p0.node as Node3D).visible, "kiekko hoitolaitteen alla kolahtaa ja jää ruuviin")
	await _frames(4)
	await _snap("kolahdus")
	# Heitto: kone hiljaa kiekon viereen.
	t._pos = Vector2(10.0, 9.8)
	t._yaw = PI / 2.0
	t._v = 0.0
	t._cam_yaw = t._yaw
	t._place_machine()
	var near: Dictionary = t._near_puck()
	_ok(not near.is_empty(), "kiekko heittoetäisyydellä")
	await _frames(4)
	await _snap("kiekko_vieressa")
	if not near.is_empty():
		t._toss(near)
		for k in 30:
			await get_tree().process_frame
			t._tick(0.05)
		_ok(t._tossed == 1 and not (pk1.node as Node3D).visible, "kiekko heitetty katsomoon")
	# Laita: suoraan päin pitkää sivua.
	t._pos = Vector2(-5.0, 8.0)
	t._yaw = PI  # +Z
	t._v = 0.0
	t._bump_cd = 0.0
	t._cam_yaw = t._yaw
	for k in 80:
		t._drive_step(0.05, 1.0, 0.0)
	print("JH laita: kolahduksia %d, paikka %s" % [t._bumps, t._pos])
	_ok(t._bumps >= 1 and Game.inside_rink(t._pos, 0.0), "laitaan ajo kolahtaa eikä kone mene läpi")
	t._tick(0.05)
	await _frames(4)
	await _snap("laita")
	t.queue_free()
	await _frames(4)
	print("JH valmis, vikoja %d" % vikoja)
