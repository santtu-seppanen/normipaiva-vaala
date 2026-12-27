extends Node
## Illalliset Karolineburgin kartanossa (#111 idea 15): scripts/karolineburg_game.gd, kajaani.gd _build_karolineburg_spot,
## main.gd _start_karolineburg, endings.gd "karolineburg". Ajo: aja.sh scene karolineburg (kuvat <polku>_karolineburg_*.png).
## Tarkistaa: infotaulu ja E-paikka kartanolla, humalassa ei, peli alkaa, kutsut, tarjottimen otto, väärä pöytä, oikea
## pöytä, tyhjät kädet, läikkyminen juostessa ja vaihto tarjoilupöydällä, kolina runon aikana (kävely ei kolise),
## myöhästynyt kutsu, törmäykset (pöytä, seinä, uuni), tekoäly tarjoilee koko illallisen (vähintään hyvä), loppuruno ja
## tulos, vaikutukset (legendaarinen hetki, mielihyvä kerran, kello) ja kesken lopettaminen.

const Pose := preload("res://scripts/pose.gd")

var main
var vikoja := 0
var g: Node3D
var fc: Camera3D


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("KB OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_karolineburg_" + suffix + ".png")
	return "user://karolineburg_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, _path(suffix))
	print("kuva ", suffix)


func _until(f: Callable, max_frames := 240) -> bool:
	for i in max_frames:
		if f.call():
			return true
		await get_tree().process_frame
	return bool(f.call())


func _shot(suffix: String, pos: Vector3, target: Vector3, hud := false, up := Vector3.UP) -> void:
	g.set_hud(hud)
	g.set_cam(pos, target, up)
	await _frames(4)
	await _snap(suffix)
	g.free_cam()
	g.set_hud(true)


## Seuraava kutsu esiin ja sen tiedot.
func _order() -> Dictionary:
	g.spawn_now()
	await _until(func() -> bool: return not (g.state().active as Array).is_empty(), 120)
	var act: Array = g.state().active
	return act[act.size() - 1] if not act.is_empty() else {}


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	for k in ["karolineburg", "karolineburg_kiitettava", "karolineburg_taulu"]:
		main.tilat.firsts.erase(k)
	main.tilat.add("humala", -1.0)
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main._enter_kajaani()
	await _frames(30)
	var K = main.kajaani
	fc = Camera3D.new()
	fc.far = 2000.0
	fc.fov = 55.0
	main.add_child(fc)
	_ok(K.spots.has("karolineburg"), "E-paikka Karolineburgin infotaululla")
	if not K.spots.has("karolineburg"):
		return
	var at: Vector3 = K.spots.karolineburg[0]
	K.enter_at(at, K.karolineburg_yaw)
	await _frames(25)
	print("KB paikka %s, vihje '%s', katu '%s'" % [at.round(), K.hint, K.street_name(K.to_global(at))])
	_ok(String(K.hint).contains("Karolineburg"), "infotaulun vihje")
	_ok(absf(K.walker.position.y - at.y) < 0.6, "kävelijä seisoo maassa taulun edessä")
	var fw := Vector3(-sin(K.karolineburg_yaw), 0, -cos(K.karolineburg_yaw))  # kävelijän katsesuunta = tauluun ja kartanoon päin
	main._hud.visible = false
	fc.look_at_from_position(K.to_global(at - fw * 1.6 + Vector3(0, 1.6, 0) + fw.cross(Vector3.UP) * 0.9), K.to_global(at + fw * 1.8 + Vector3(0, 1.7, 0)), Vector3.UP)
	fc.current = true
	await _frames(10)
	await _snap("taulu")
	fc.current = false
	K.walker.activate_camera()
	await _frames(10)
	await _snap("taulu_kavelija")
	fc.current = true
	# Kauimpaan paikkaan, josta näkee taulun esteettä (piharakennus oli kiinteän paikan ympärillä, V-792).
	var kohta := at - fw * 3.0 + Vector3(0, 3.0, 0)
	for d: float in [16.0, 13.0, 10.0, 8.0, 6.0]:
		var ehdokas := at - fw * d + Vector3(0, 4.0, 0) + fw.cross(Vector3.UP) * d * 0.3
		var sade := PhysicsRayQueryParameters3D.create(K.to_global(at + Vector3(0, 2.5, 0)), K.to_global(ehdokas))
		sade.hit_back_faces = true
		if fc.get_world_3d().direct_space_state.intersect_ray(sade).is_empty():
			kohta = ehdokas
			break
	fc.look_at_from_position(K.to_global(kohta), K.to_global(at + fw * 5.0 + Vector3(0, 3.0, 0)), Vector3.UP)
	await _frames(10)
	await _snap("kartano")
	fc.look_at_from_position(K.to_global(at + Vector3(0, 30.0, 0.01)), K.to_global(at), Vector3(fw.x, 0, fw.z))
	await _frames(10)
	await _snap("taulu_ylta")
	fc.current = false
	K.walker.activate_camera()
	main._hud.visible = true
	K.block_interact()
	# Humalassa ei.
	main.tilat.add("humala", 0.6)
	main._on_kajaani_acted("karolineburg")
	_ok(main._karo_game == null and String(main._msg.text).contains("selvin päin"), "humalassa illallisia ei kuvitella")
	main.tilat.add("humala", -1.0)
	var kello0: float = main.clock_min
	var mieli0: float = main.mielihyva
	var tila0: String = main.state
	main._on_kajaani_acted("karolineburg")
	g = main._karo_game
	_ok(g != null and main.state == "minigame", "infotaululta alkaa illallinen")
	if g == null:
		return
	g.auto = true
	await _frames(2)  # ennen kuin alku (2 s) ehtii kulua hitaalla koneella
	var st: Dictionary = g.state()
	_ok(st.phase == "alku" and int(st.queue) == 12 and st.carry == "", "alussa 12 kutsua jonossa ja kädet tyhjät")
	await _snap("alku")
	await _shot("ylta", Vector3(0, 24.0, 0.01), Vector3(0, 0, 0), false, Vector3(0, 0, -1))
	await _shot("sali", Vector3(0.0, 2.2, 6.3), Vector3(0, 1.3, -4.0))
	await _shot("lahi_poyta0", Vector3(0.3, 1.7, 0.6), Vector3(-0.3, 0.9, -2.5))
	await _shot("lahi_poyta1", Vector3(-3.0, 1.7, 3.4), Vector3(-3.9, 0.9, 0.5))
	await _shot("lahi_poyta2", Vector3(2.6, 1.7, 3.4), Vector3(1.9, 0.9, 0.5))
	_laulaja_istuu()
	await _shot("lahi_laulaja", Vector3(-3.6, 1.5, -0.2), Vector3(-6.3, 0.9, -1.6))
	await _shot("lahi_senkki", Vector3(4.2, 1.9, 0.2), Vector3(6.5, 0.9, 0.2))
	await _shot("lahi_neiti", Vector3(0.9, 1.3, 3.2), Vector3(0.75, 0.6, 0.9))
	await _shot("lahi_rouvat_takaa", Vector3(2.3, 1.6, -2.4), Vector3(2.3, 0.5, 0.2))
	await _shot("lahi_uuni", Vector3(-3.2, 1.8, -1.0), Vector3(-6.1, 1.5, -3.8))
	g.start_play()
	await _frames(3)
	_ok(g.state().phase == "peli", "peli käy")
	# Ensimmäinen kutsu: otto, väärä pöytä, oikea pöytä.
	var o: Dictionary = await _order()
	_ok(not o.is_empty() and String(g.state().narr).contains("Isäntä"), "isäntä kutsuu ruokalajin pöytään (%s)" % g.state().narr)
	g._gap = 1000.0  # hitaalla koneella toinen kutsu ehtisi tulla "väärään" pöytään kuvien aikana
	var kind := String(o.kind)
	var ki: int = g.KINDS.find(kind)
	var t := int(o.table)
	g.set_pos(g.serve_pos(t), Vector2(0, -1))
	await _frames(2)
	g.press("interact")
	_ok(String(g.state().narr).contains("tyhjät"), "tyhjin käsin pöydässä muistutetaan tarjottimesta")
	g.set_pos(g.station_pos(ki), Vector2(1, 0))
	await _frames(2)
	g.press("interact")
	_ok(g.state().carry == kind, "tarjoilupöydältä lähtee oikea tarjotin (%s)" % kind)
	await _frames(20)
	var pp: Vector2 = g.state().p
	await _shot("lahi_tarjoilija", Vector3(pp.x - 1.7, 1.45, pp.y + 1.4), Vector3(pp.x + 0.1, 1.0, pp.y))
	await _shot("lahi_tarjoilija_ylta", Vector3(pp.x, 3.6, pp.y + 0.01), Vector3(pp.x, 0.0, pp.y), false, Vector3(1, 0, 0))
	if not g._active.is_empty():
		(g._active.back() as Dictionary).t = float(g.PATIENCE)  # kuvien ottoon kulunut aika takaisin
	var vaara := (t + 1) % 3
	g.set_pos(g.serve_pos(vaara), Vector2(0, -1))
	await _frames(2)
	g.press("interact")
	_ok(int(g.state().stats.vaarin) == 1 and g.state().carry == kind, "väärä pöytä ei ota tarjotinta (−1)")
	g.set_pos(g.serve_pos(t), Vector2(0, -1))
	await _frames(2)
	var s0: int = g.state().score
	g.press("interact")
	st = g.state()
	_ok(int(st.stats.tarjoiltu) == 1 and int(st.score) == s0 + 3 and st.carry == "" and int(st.done) == 1, "oikea pöytä: nopea tarjoilu +3")
	g._gap = 0.0
	await _frames(20)
	await _snap("tarjoiltu")
	var tp: Vector2 = g.TABLES[t].pos
	await _shot("lahi_tarjoiltu", Vector3(tp.x + 0.3, 1.6, tp.y + 2.2), Vector3(tp.x - 0.3, 0.8, tp.y))
	# Läikkyminen: juoksu tarjottimen kanssa.
	o = await _order()
	kind = String(o.kind)
	ki = g.KINDS.find(kind)
	t = int(o.table)
	g.set_pos(g.station_pos(ki), Vector2(-1, 0))
	await _frames(2)
	g.press("interact")
	g.set_pos(Vector2(4.5, 3.4), Vector2(-1, 0))
	g.test_move = Vector2(-1, 0)
	g.test_run = true
	_ok(await _until(func() -> bool: return bool(g.state().spilled), 200), "juoksu tarjottimen kanssa läikyttää")
	await _frames(3)
	pp = g.state().p
	await _shot("lahi_laikkyi", Vector3(pp.x - 2.0, 1.4, pp.y + 1.2), Vector3(pp.x, 1.0, pp.y))
	g.test_move = Vector2.ZERO
	g.test_run = false
	_ok(int(g.state().stats.laikkyi) == 1, "läikkyminen kirjataan")
	# Vaihto tarjoilupöydällä: läikkynyt jää ja puhdas lähtee.
	g.set_pos(g.station_pos(ki), Vector2(1, 0))
	await _frames(2)
	g.press("interact")
	_ok(g.state().carry == kind and not bool(g.state().spilled), "läikkyneen saa vaihtaa tarjoilupöydällä")
	g.set_pos(g.serve_pos(t), Vector2(0, -1))
	await _frames(2)
	g.press("interact")
	_ok(int(g.state().stats.tarjoiltu) == 2, "toinen tarjoilu perillä")
	# Kävely tarjottimen kanssa ei läikytä.
	o = await _order()
	kind = String(o.kind)
	ki = g.KINDS.find(kind)
	t = int(o.table)
	g.set_pos(g.station_pos(ki), Vector2(1, 0))
	await _frames(2)
	g.press("interact")
	g.set_pos(Vector2(4.5, 3.4), Vector2(-1, 0))
	g.test_move = Vector2(-1, 0)
	await _frames(120)
	g.test_move = Vector2.ZERO
	_ok(not bool(g.state().spilled) and g.state().p.x < 3.0, "kävellen tarjotin pysyy ehjänä")
	# Runonlaulu: juoksu kolisee, kävely ei.
	st = g.state()
	g.start_song()
	var k0: int = g.state().stats.kolina
	g.set_pos(Vector2(4.5, 3.4), Vector2(-1, 0))
	g.test_move = Vector2(-1, 0)
	await _frames(90)
	_ok(int(g.state().stats.kolina) == k0, "kävely runon aikana ei kolise")
	g.set_hud(true)
	await _snap("laulu")
	await _shot("lahi_laulu", Vector3(-3.8, 1.4, -0.1), Vector3(-6.3, 0.9, -1.4))
	g.set_pos(Vector2(4.5, 3.4), Vector2(-1, 0))
	g.test_run = true
	s0 = g.state().score
	_ok(await _until(func() -> bool: return int(g.state().stats.kolina) > k0, 200) and int(g.state().score) == s0 - 1, "juoksu runon aikana kolisee (−1)")
	g.test_move = Vector2.ZERO
	g.test_run = false
	g.start_song(0.05)
	await _frames(10)
	# Myöhästynyt kutsu.
	var m0: int = g.state().stats.myohassa
	var d0: int = g.state().done
	g._active[0].t = 0.05
	_ok(await _until(func() -> bool: return int(g.state().stats.myohassa) == m0 + 1, 60) and int(g.state().done) == d0 + 1, "odottamaan jäänyt pöytä kirjataan myöhästyneeksi")
	# Törmäykset.
	var sisalla := true
	for q: Vector2 in [Vector2(0, -2.1), Vector2(-3.6, 0.9), Vector2(2.3, 0.9), Vector2(-6.15, -3.75), Vector2(6.8, 0.2), Vector2(-6.5, -1.2), Vector2(9.0, 9.0)]:
		g.set_pos(q)
		await _frames(2)
		var p2: Vector2 = g.state().p
		for r: Rect2 in g._obst:
			if r.grow(g.PR - 0.01).has_point(p2):
				sisalla = false
		if absf(p2.x) > g.HALF.x or absf(p2.y) > g.HALF.y or p2.distance_to(g._stove) < 0.9:
			sisalla = false
	_ok(sisalla, "pöydät, tarjoilupöytä, uuni, penkki ja seinät pysäyttävät")
	# Tekoäly tarjoilee loput (nopeutettuna), välillä kuvia oikealla nopeudella.
	if g.state().carry != "":
		g._drop_carry()
	g.set_pos(Vector2(4.7, 2.2))
	g.bot = true
	var kuvattu := false
	var guard := 0
	while g.state().phase == "peli" and guard < 4000:
		guard += 1
		for i in 5:
			if g.state().phase == "peli":
				g.tick(1.0 / 60.0)
		await get_tree().process_frame
		if not kuvattu and g.state().carry != "" and g.state().p.x < 3.0 and guard > 60:
			kuvattu = true
			await _frames(3)
			await _snap("peli")
	st = g.state()
	print("KB tekoäly: ", st.stats, " pisteet ", st.score, " arvosana ", st.grade)
	_ok(st.phase == "runo" and int(st.done) == 12, "kaikki 12 kutsua hoidettu, loppuruno alkaa")
	g.bot = false  # tekoäly sulkisi tulosruudun 0,8 s:ssa kesken kuvan
	_ok(int(st.stats.tarjoiltu) >= 10 and int(st.stats.laikkyi) == 1, "tekoäly ehtii tarjoilla loput kävellen (%d / 12 tarjoiltu)" % int(st.stats.tarjoiltu))
	await _frames(40)
	await _snap("runo")
	await _shot("lahi_runo", Vector3(-2.3, 1.6, 2.9), Vector3(-4.6, 0.9, 0.2))
	if g.state().phase == "runo":  # hitaalla koneella runo on jo voinut päättyä itse: toinen painallus sulkisi pelin
		g.press_end()
	await _frames(20)
	_ok(g.state().phase == "loppu", "runon jälkeen tulos")
	await _snap("loppu")
	var arvosana: String = g.state().grade
	var pisteet: int = g.state().score
	var hetket0: int = int(main.endings.counts.get("karolineburg", 0))
	g.press_end()
	await _frames(5)
	_ok(main._karo_game == null and main.state == tila0, "pelin jälkeen takaisin kartanolle (tila %s)" % main.state)
	_ok(main.clock_min >= kello0 + 29.9 and main.clock_min < kello0 + 32.0, "kello +30 min (%.1f)" % (main.clock_min - kello0))
	_ok(String(main._msg.text).contains(arvosana.to_lower()) and String(main._msg.text).contains(str(pisteet)), "viesti kertoo arvosanan (%s)" % main._msg.text)
	if arvosana != "Heikko":
		_ok(int(main.endings.counts.get("karolineburg", 0)) == hetket0 + 1 and main.mielihyva == minf(100.0, mieli0 + 5.0), "legendaarinen hetki kirjattu ja mielihyvä +5")
	else:
		_vika("tekoälyn illallinen jäi heikoksi (%d pistettä)" % pisteet)
	await _frames(40)
	await _snap("jalkeen")
	# Toinen kerta ei tuo mielihyvää uudelleen.
	var mieli1: float = main.mielihyva
	main._start_karolineburg(true)
	g = main._karo_game
	g.auto = true
	await _frames(5)
	g._score = 25
	g._phase = "loppu"
	g.press_end()
	await _frames(5)
	_ok(main.mielihyva == mieli1 and int(main.endings.counts.get("karolineburg", 0)) == hetket0 + 2, "uusinta kirjaa hetken, mutta mielihyvä vain kerran")
	# Kesken lopettaminen.
	main._start_karolineburg(true)
	g = main._karo_game
	g.auto = true
	await _frames(10)
	g.quit()
	await _frames(5)
	_ok(main._karo_game == null and main.state == tila0 and String(main._msg.text).contains("katkesi"), "lopetus kesken palauttaa kartanolle")
	print("KB valmis, vikoja ", vikoja)


## Runonlaulaja istuu penkillä: sääret eivät mene penkin läpi, kantele on reisien päällä eikä niiden sisällä.
func _laulaja_istuu() -> void:
	var c: Node3D = g._singer
	var pts := Pose.limb_points(c, c, ["thigh_l", "thigh_r", "calf_l", "calf_r", "pelvis", "spine_01", "spine_02"])
	if pts.is_empty():
		print("KB laulaja: ei tarkistettu (headless)")
		return
	var penkki := Vector3(-g.HALF.x + 0.62, 0.43, -1.2)  # laudan keskikohta (karolineburg_game.gd _build_singer)
	var inv: Transform3D = g._kantele.transform.affine_inverse()
	var maailma: Transform3D = g.global_transform.affine_inverse() * c.global_transform
	var laudassa := 0
	var soittimessa := 0
	var rako := INF
	for q in pts:
		var w: Vector3 = maailma * q - penkki
		if absf(w.x) < 0.205 and absf(w.y) < 0.022 and absf(w.z) < 0.75:
			laudassa += 1
		var k: Vector3 = inv * q
		if absf(k.x) < 0.35 and absf(k.z) < lerpf(0.05, 0.1, (k.x + 0.36) / 0.72):
			if k.y > 0.004 and k.y < 0.033:
				soittimessa += 1
			elif k.y <= 0.004:
				rako = minf(rako, -k.y)
	_ok(laudassa == 0 and soittimessa == 0 and rako < 0.015, "laulaja istuu penkillä ja kantele on sylissä (laudassa %d, soittimessa %d pistettä, rako %.0f mm)" % [
		laudassa, soittimessa, rako * 1000])
