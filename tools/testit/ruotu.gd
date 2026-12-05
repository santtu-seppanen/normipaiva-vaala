extends Node
## Heitinharjoituksen ruotu (scripts/kranaatinheitin_game.gd _start_ruotu, _start_loppuruotu): ryhmä riviin
## tulitehtävien välissä, loppuruodussa mitali rintaan hyvästä tuloksesta ja huuti huonosta.
## Ajo: tools/testit/aja.sh scene ruotu
## Tarkistaa: rivin paikat ja suunnat, ettei hahmo mene toisen tai maan läpi (Asento.solids), jalkapohjat maassa,
## mitalin paikka rinnassa, kameran rajaus (kaikki rivissä kuvassa, pelaajan pää lähikuvassa) ja vaiheiden kulku.
## Kuvat: <shot>_ruotu_*.png (rivi, lähikuva, mitali, huuti, tulos) ja koottu vertailukuva.

const G := preload("res://scripts/kranaatinheitin_game.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Pose := preload("res://scripts/pose.gd")

var main: Node3D
var vikoja := 0
var _shot := ""


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	print(("OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await _frames(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shot.replace(".png", "_ruotu_" + suffix + ".png"))
	print("kuva ", suffix)


## Odottaa, kunnes cond on tosi (enintään sec); palauttaa onnistuiko.
func _until(cond: Callable, sec: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while not cond.call():
		if Time.get_ticks_msec() - t0 > sec * 1000.0:
			return false
		await get_tree().process_frame
	return true


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < sec * 1000.0:
		await get_tree().process_frame


## Peli ilman pelimaailmaa: rooli valittuna ja heitin pystyssä, jotta ruotu voidaan ajaa suoraan.
func _peli(role: String) -> CanvasLayer:
	var g: CanvasLayer = G.new()
	g.auto = true  # testi ei lue näppäimiä
	main.add_child(g)
	await _frames(10)
	g.advance()  # varustus
	g.advance()
	g.advance()
	await _frames(4)
	g.choose(role)
	await _wait(4.5)  # heittimen osat paikoilleen
	return g


## Tekaistut tulokset: pts = maalin pisteet (johtaja), lay = suuntauksen pisteet (suuntaaja).
func _tulokset(g: CanvasLayer, pts: float, n := 3) -> void:
	g._results.clear()
	g._layings.clear()
	for i in n:
		g._results.append({"shots": 4, "time": 95.0, "pts": pts, "out": false, "fallen": 5 if pts >= 70.0 else 1})
		g._layings.append({"pts": pts, "acc": pts})
	g.target_i = n


func run(shot: String) -> void:
	_shot = shot if shot != "" else "user://ruotu.png"
	main.state = "minigame"
	main._hud.visible = false
	# --- 1 Ruotu tulitehtävien välissä (johtaja, keskinkertainen tulos) ---
	var g := await _peli("johtaja")
	_tulokset(g, 60.0, 1)
	g.target_i = 1
	g._start_ruotu()
	await _wait(1.2)  # animaation vaihto seisomaan (Crouch_Idle -> Idle) muuttaa jalkapohjan korkeutta
	_ok(g.phase == "ruotu", "ruotu alkoi tulitehtävän jälkeen (vaihe %s)" % g.phase)
	await _rivi_tarkistus(g, "ruotu")
	await _snap("01_rivi")
	# E ohittaa ruodun: takaisin paikoille ja seuraava maali.
	g.advance()
	await _frames(20)
	_ok(g.phase == "havainto_info", "E vie ruodusta seuraavaan tulitehtävään (vaihe %s)" % g.phase)
	var lat: Node3D = g._people.get("lataaja")
	_ok(lat != null and lat.position.distance_to(G.SPOTS.lataaja[0]) < 0.3, "lataaja palasi heittimen viereen")
	_ok(not _kiikarissa(g), "seuraavaa maalia ei esitellä kiikarinäkymästä")
	await _snap("02_takaisin_paikoille")
	# --- 2 Loppuruotu, hyvä tulos: mitali rintaan ---
	_tulokset(g, 92.0)
	g._start_loppuruotu()
	await _wait(1.0)
	_ok(g.phase == "loppuruotu", "loppuruotu alkoi (vaihe %s)" % g.phase)
	await _rivi_tarkistus(g, "loppuruotu")
	await _snap("03_loppuruotu_rivi")
	await _wait(3.2)  # vääpeli astuu pelaajan eteen
	await _snap("04_valvoja_pelaajan_edessa")
	var me: Node3D = g._people.get("johtaja")
	var v: Node3D = g._people.get("valvoja")
	_ok(v != null and me != null and absf(v.position.x - me.position.x) < 0.3, "vääpeli astui pelaajan kohdalle")
	_ok(await _until(func() -> bool: return g._cam_mode == "ruotu_mitali", 6.0), "mitalin lähikuva tulee (kamera %s)" % g._cam_mode)
	await _frames(6)
	_ok(me != null and me.has_meta("mitali"), "mitali kiinnitettiin pelaajan rintaan")
	await _mitali_tarkistus(g)
	await _snap("05_mitali")
	_ok(await _until(func() -> bool: return g.phase == "tulos", 12.0), "loppuruodusta tulosruutuun (vaihe %s)" % g.phase)
	_ok(g.reward_text().contains("Mitali"), "mitali näkyy palkintorivillä: %s" % g.reward_text())
	await _snap("06_tulos_mitali")
	g._finish(false)
	await _frames(6)
	# --- 3 Loppuruotu, huono tulos: huuti ---
	var g2 := await _peli("suuntaaja")
	_tulokset(g2, 20.0)
	g2._start_loppuruotu()
	await _frames(20)
	await _wait(3.4)
	await _snap("07_huuti_alku")
	var me2: Node3D = g2._people.get("suuntaaja")
	var v2: Node3D = g2._people.get("valvoja")
	var etaisyys := v2.position.distance_to(me2.position) if v2 != null and me2 != null else 99.0
	_ok(etaisyys < 1.4, "vääpeli huutaa kasvokkain (etäisyys %.2f m)" % etaisyys)
	_ok(g2._cam_mode == "huuti", "huudossa olan yli -kuva (kamera %s)" % g2._cam_mode)
	var paa: Vector2 = g2._cam.unproject_position(g2._ruotu_paa(g2.role))
	var korkeus: float = g2._cam.unproject_position(g2._ruotu_paa(g2.role) + Vector3(0, 0.12, 0)).distance_to(paa) * 2.0
	_ok(korkeus > 90.0, "pelaajan pää iso huudossa (%.0f px)" % korkeus)
	_ok(not me2.has_meta("mitali"), "huonosta tuloksesta ei mitalia")
	await _wait(2.4)
	await _snap("08_huuti")
	_ok(await _until(func() -> bool: return g2.phase == "tulos", 15.0), "huudosta tulosruutuun (vaihe %s)" % g2.phase)
	await _snap("09_tulos_huuti")
	g2._finish(false)
	await _frames(6)
	print("RUOTU yhteensä vikoja: ", vikoja)


func _kiikarissa(g: CanvasLayer) -> bool:
	return g._cam_mode.begins_with("kiikari") or g._kiikari_hold


## Rivi: paikat, suunnat, jalat maassa, ei läpimenoja, ja kaikki kuvassa.
func _rivi_tarkistus(g: CanvasLayer, vaihe: String) -> void:
	await _frames(8)
	var order: Array = g._ruotu_order()
	var edellinen := -99.0
	for i in order.size():
		var ch: Node3D = g._people.get(order[i])
		if ch == null:
			_vika("%s: hahmo %s puuttuu rivistä" % [vaihe, order[i]])
			continue
		_ok(absf(ch.position.z - G.RUOTU_Z) < 0.01, "%s: %s rivissä (z %.2f)" % [vaihe, order[i], ch.position.z])
		_ok(ch.position.x > edellinen + 0.5, "%s: %s oikealla edellisestä (x %.2f)" % [vaihe, order[i], ch.position.x])
		edellinen = ch.position.x
		# Kasvot vääpeliin päin: hahmon etusuunta on -Z, rivi käännetty PI, joten eteenpäin on +Z.
		var fwd := -ch.global_basis.z
		_ok(fwd.z > 0.9, "%s: %s kasvot vääpeliin (eteen z %.2f)" % [vaihe, order[i], fwd.z])
	var v: Node3D = g._people.get("valvoja")
	_ok(v != null and (-v.global_basis.z).z < -0.9, "%s: vääpeli kasvot riviin" % vaihe)
	_ok(v != null and v.position.z > G.RUOTU_Z + 1.5, "%s: vääpeli rivin edessä" % vaihe)
	# Jalkapohjat maassa (paistetusta verkosta, ei luista) ja ei läpimenoja.
	var lapi := 0
	for r: String in order + ["valvoja"]:
		var ch: Node3D = g._people.get(r)
		if ch == null:
			continue
		lapi += Asento.solids(ch, g._stage, 2.2)
		var pts := Pose.limb_points(ch, g._stage, ["foot_l", "foot_r", "ball_l", "ball_r"])
		if pts.is_empty():
			print("%s: %s jalkapohjia ei saatu (headless?), ei tarkistettu" % [vaihe, r])
			continue
		var low := INF
		for p: Vector3 in pts:
			low = minf(low, p.y)
		_ok(absf(low) < 0.045, "%s: %s jalkapohja maassa (%.3f m)" % [vaihe, r, low])
	_ok(lapi == 0, "%s: ei läpimenoja rivissä (%d)" % [vaihe, lapi])
	# Kaikki rivissä kameran kuvassa.
	await _frames(4)
	var ulkona := 0
	for r: String in order + ["valvoja"]:
		var ch: Node3D = g._people.get(r)
		if ch == null:
			continue
		for p: Vector3 in [ch.global_position + Vector3(0, 0.05, 0), ch.global_position + Vector3(0, 1.8, 0)]:
			if g._cam.is_position_behind(p):
				ulkona += 1
				continue
			var q: Vector2 = g._cam.unproject_position(p)
			var sz := Vector2(g._vp.size)
			if q.x < 0.0 or q.y < 0.0 or q.x > sz.x or q.y > sz.y:
				ulkona += 1
	_ok(ulkona == 0, "%s: koko rivi mahtuu kuvaan (%d pistettä ulkona)" % [vaihe, ulkona])


## Mitali: vasemmassa rinnuksessa, rinnan pinnan edessä ja kuvassa riittävän isona (yli 40 px, CLAUDE.md).
func _mitali_tarkistus(g: CanvasLayer) -> void:
	await _frames(6)
	var me: Node3D = g._people.get(g.role)
	if me == null or not me.has_meta("mitali"):
		return
	var mp: Vector3 = g._mitali_pos()
	var rinta: Vector3 = me.to_global(me.bone_position("spine_03"))
	var local: Vector3 = me.to_local(mp)
	_ok(local.x < 0.0, "mitali vasemmassa rinnuksessa (x %.3f hahmon kehyksessä)" % local.x)
	_ok(local.z < 0.0, "mitali rinnan etupuolella (z %.3f)" % local.z)
	_ok(mp.distance_to(rinta) < 0.35, "mitali rinnan kohdalla (%.2f m rintarangasta)" % mp.distance_to(rinta))
	if g._cam.is_position_behind(mp):
		_vika("mitali kameran takana lähikuvassa")
		return
	var a: Vector2 = g._cam.unproject_position(mp + Vector3(0.019, 0, 0))
	var b: Vector2 = g._cam.unproject_position(mp - Vector3(0.019, 0, 0))
	var px := a.distance_to(b) * (Vector2(g._view.size).y / maxf(1.0, float(g._vp.size.y)))
	_ok(px > 40.0, "mitali näkyy lähikuvassa (%.0f px leveä)" % px)
