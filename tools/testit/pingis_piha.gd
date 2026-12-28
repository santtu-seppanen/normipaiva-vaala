extends Node
## Pihapingisottelu oikeassa pelissä mökin pihakentällä (main.gd _start_pingis): E kannolta, jalat ja pallo näkyvän maan pinnalla rinteessä,
## lapa pallossa, pihan Santtu, kävelijä ja kannon mailat piilossa ottelun ajan ja takaisin sen jälkeen. Kuvat ottelun vaiheista.
## Ajo: aja.sh --kiintea scene pingis_piha [-- --ruutuja=2400 --kello=13 --loppu] (--loppu = voitto kuuden lyönnin jälkeen; kaksi tietokonetta pelaa; ilman näyttöä vain mittaukset)

const Mokki := preload("res://scripts/mokki.gd")
const Pingis := preload("res://scripts/pingis_game.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const Asento := preload("res://tools/testit/asento.gd")

var main
var shot_dir := ""
var vikoja := 0
var g: Node3D
var _kuvat := {}
var _naytto := DisplayServer.get_name() != "headless"


func _ok(ehto: bool, t: String) -> void:
	print(("PINGISPIHA OK " if ehto else "TESTI VIKA pingispiha: ") + t)
	vikoja += 0 if ehto else 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Kuva kerran jokaisesta vaiheesta. Välissä ei piirretä: kiinteä ruutuaika kulkee, ja ajo on nopea.
func _kuva(nimi: String, cam: Camera3D = null) -> void:
	if not _naytto or _kuvat.has(nimi):
		return
	_kuvat[nimi] = true
	RenderingServer.render_loop_enabled = true
	var pelin: Camera3D = g._cam if is_instance_valid(g) else get_viewport().get_camera_3d()
	var tila := get_tree().paused
	get_tree().paused = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	if cam != null:
		cam.current = true
	await _frames(3)
	await Ruutu.kuva(self, shot_dir.path_join(nimi + ".png") if shot_dir != "" else "user://%s.png" % nimi)
	if cam != null:
		cam.current = false
		pelin.current = true
	elif is_instance_valid(g):
		for p: Dictionary in g._pl:
			if Asento.solids(p.body, main, 3.0) > 0:
				_ok(false, "%s: läpimeno" % nimi)
	get_tree().paused = tila
	RenderingServer.render_loop_enabled = false


## Kamera pelaajien äärisijoissa: mikään pihan esine (nuotio, penkit, palju) ei saa olla kameran ja pelaajan välissä.
func _rajat() -> void:
	var verkot := []
	Asento._meshes(main, verkot)
	var t0 := Time.get_ticks_msec()
	for x: Array in [[-Pingis.X_MAX, Pingis.X_MAX], [-Pingis.X_MIN, Pingis.X_MAX], [-Pingis.X_MAX, Pingis.X_MIN], [-Pingis.X_MIN, Pingis.X_MIN]]:
		for i in 2:
			g._pl[i].pel.aseta(x[i])
		g._update_camera(100.0)
		var c: Vector3 = g._cam.global_position
		var edessa := {}
		for p: Dictionary in g._pl:
			for luu: String in ["Head", "spine_03", "hand_l", "hand_r", "calf_l", "calf_r", "foot_l", "foot_r"]:
				var kohta: Vector3 = p.body.global_transform * (p.body.bone_position(luu) as Vector3)
				for mi: MeshInstance3D in verkot:
					if g.is_ancestor_of(mi) or not (mi.global_transform * mi.get_aabb()).intersects_segment(c, kohta):
						continue
					var tri := Asento.kolmiot(mi.mesh)
					var inv := mi.global_transform.affine_inverse()
					if tri != null and not tri.intersect_segment(inv * c * Asento.SUURENNOS, inv * c.lerp(kohta, 0.97) * Asento.SUURENNOS).is_empty():
						edessa["%s (%s)" % [luu, mi.get_path()]] = true
		_ok(edessa.is_empty(), "pelaajat %.1f ja %.1f: kamera %s, edessä %s" % [x[0], x[1], g._cam.position, edessa.keys()])
		await _kuva("raja_%.0f_%.0f" % [x[0] * 10.0, x[1] * 10.0])
	print("PINGISPIHA rajat %d ms, %d verkkoa" % [Time.get_ticks_msec() - t0, verkot.size()])
	for i in 2:
		g._pl[i].pel.aseta(-Pingis.X_ALKU if i == 0 else Pingis.X_ALKU)
	g._update_camera(100.0)


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	var ruutuja := 2400
	var kello := 13.0
	var loppu := false
	for a in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if a.begins_with("--ruutuja="):
			ruutuja = int(a.trim_prefix("--ruutuja="))
		elif a == "--loppu":
			loppu = true
		elif a.begins_with("--kello="):
			kello = float(a.trim_prefix("--kello="))
	seed(43)
	var m: Node3D = main.mokki
	m.ensure_built()
	main._ensure_mopo_trip()
	main.clock_min = kello * 60.0
	var k: Vector3 = Mokki.PINGIS_KENTTA
	var y0: float = m.pingis_maa(0.0, 0.0)
	print("PINGISPIHA kenttä viettää: päissä %.2f ja %.2f m, sivuilla %.2f ja %.2f m, kameran kohdalla %.2f m" % [m.pingis_maa(-Pingis.X_ULOS, 0.0) - y0,
		m.pingis_maa(Pingis.X_ULOS, 0.0) - y0, m.pingis_maa(0.0, -1.5) - y0, m.pingis_maa(0.0, 1.5) - y0, m.pingis_maa(0.0, 7.4) - y0])
	var kanto: Vector3 = Mokki.PINGIS_LOCAL + Vector3(0, 0, -1.1)
	main.walker_out.global_position = m.gpos(kanto) + Vector3(0, 0.3, 0)
	await _frames(20)
	_ok("pihapingikseen" in main._hint.text, "vihje kannolla: %s" % main._hint.text)
	Input.action_press("interact")
	for i in 30:
		await get_tree().process_frame
		var l: Array = main.get_children().filter(func(c: Node) -> bool: return c is Pingis)
		if not l.is_empty():
			g = l[0]
			break
	Input.action_release("interact")
	_ok(is_instance_valid(g), "ottelu alkaa")
	var t0 := Time.get_ticks_usec()
	if is_instance_valid(g):
		g._mittaa_maa()
	print("PINGISPIHA maan mittaus %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	if not is_instance_valid(g):
		return
	g.botti = true
	_ok(g.global_position.distance_to(m.gpos(Vector3(k.x, 0, k.z)) * Vector3(1, 0, 1) + Vector3(0, g.global_position.y, 0)) < 0.01, "ottelu on kentän keskellä")
	_ok(not m.santtu.is_visible_in_tree() and not main.walker_out.is_visible_in_tree(), "pihan Santtu ja kävelijä piilossa")
	_ok(m._pingis_mailat.size() == 3 and m._pingis_mailat.all(func(n: Node3D) -> bool: return not n.is_visible_in_tree()), "mailat ja pallo pois kannolta")
	if loppu:
		m.nuotio_lisaa()  # tuli nuotioon: liekkikään ei saa peittää pelaajaa
	var lahi := Camera3D.new()
	lahi.fov = 34.0
	g.add_child(lahi)
	var jalka := [INF, -INF]
	var pallo := INF
	var lavat: Array[float] = []
	var osumia := 0
	var i := 0
	while i < ruutuja and is_instance_valid(g) and g._phase != "done":
		await get_tree().process_frame
		if not is_instance_valid(g):
			break
		i += 1
		if g._phase == "serve" and g._server == 0 and g._t > 0.7:
			g._serve(0)
		var mt: Transform3D = m.global_transform.affine_inverse() * g.global_transform
		var b: Vector3 = mt * (g._ball as Vector3)
		pallo = minf(pallo, b.y - m.pinta_h(b.x, b.z) - Pingis.R)
		for p: Dictionary in g._pl:
			var pel: RefCounted = p.pel
			for lr: String in ["_l", "_r"]:
				var j: Dictionary = pel._jalka[lr]
				if j.askel or pel.y > 0.0 or pel._hop >= 0.0 or float(j.kanta) > 0.12 or i < 5:
					continue
				var nilkka: Vector3 = mt * (pel.ch.transform * (pel.ch.bone_position("foot" + lr) as Vector3))
				var d: float = nilkka.y - m.pinta_h(nilkka.x, nilkka.z) - pel._pohja()
				jalka = [minf(jalka[0], d), maxf(jalka[1], d)]
		if g._rally > osumia:
			osumia = g._rally
			var pel: RefCounted = g._pl[g._last].pel
			var plan: Dictionary = pel._l
			var lapa: Transform3D = pel.lapa_nyt()
			var n: Vector3 = plan.n
			var ero: Vector3 = lapa.origin - ((plan.piste as Vector3) - n * (Pingis.R + 0.007))
			lavat.append((ero - n * ero.dot(n)).length())
			await _kuva("osuma_%s_%s" % ["pelaaja" if g._last == 0 else "santtu", "smash" if plan.isku else plan.laji])
		elif g._rally == 0:
			osumia = 0
		if loppu and g._phase == "rally" and g._rally >= 6:  # kuva lopputuloksesta ilman pitkää rallia
			loppu = false
			g._rounds[0] = 1
			g._round_over(0, "PUDOTUS!")
		if g._phase == "intro" and g._t > 1.4 and not _kuvat.has("rajat"):
			_kuvat["rajat"] = true
			await _rajat()
		elif g._phase == "intro" and g._t > 1.4:
			await _kuva("alku")
			for q: Array in [["jalat_pelaaja", 0], ["jalat_santtu", 1]]:
				var jp: Vector3 = g._pl[q[1]].pel.juuri
				lahi.look_at_from_position(g.to_global(jp + Vector3(0.5, 0.55, 1.9)), g.to_global(jp + Vector3(0, 0.25, 0)))
				await _kuva(q[0], lahi)
		elif g._phase == "serve" and g._t > 0.4:
			await _kuva("syotto")
		elif g._phase == "point" and g._t > 0.7:
			await _kuva("piste")
		elif g._phase == "over" and g._t > 1.2:
			await _kuva("loppu")
	RenderingServer.render_loop_enabled = true
	lavat.sort()
	_ok(jalka[0] > -0.02 and jalka[1] < 0.03, "maassa olevat jalat %.3f..%.3f m maan pinnasta" % jalka)
	_ok(pallo > -0.02, "pallo ei mene maan sisään (alin %.3f m)" % pallo)
	var vahintaan := 7 if ruutuja >= 1500 else 3  # lyhyt kuva-ajo ehtii vain ensimmäisen rallin alkuun
	_ok(lavat.size() >= vahintaan and lavat[lavat.size() / 2] < 0.05 and lavat[-1] < 0.12, "lapa pallosta: %d osumaa, mediaani %.3f, suurin %.3f m" % [
		lavat.size(), lavat[lavat.size() / 2] if not lavat.is_empty() else -1.0, lavat[-1] if not lavat.is_empty() else -1.0])
	if is_instance_valid(g) and g._phase != "done":
		var esc := InputEventKey.new()
		esc.keycode = KEY_ESCAPE
		esc.physical_keycode = KEY_ESCAPE
		esc.pressed = true
		Input.parse_input_event(esc)
	await _frames(5)
	_ok(not is_instance_valid(g) and main.state == "ulkona" and main.player.controls_enabled, "ottelu loppui (%d ruutua), viesti: %s" % [i, main._msg.text])
	_ok(m.santtu.is_visible_in_tree() and main.walker_out.is_visible_in_tree(), "Santtu ja kävelijä takaisin pihalla")
	_ok(m._pingis_mailat.all(func(n: Node3D) -> bool: return n.is_visible_in_tree()), "mailat takaisin kannolla")
	_ok(get_viewport().get_camera_3d() != null and main.walker_out.is_ancestor_of(get_viewport().get_camera_3d()) or not _naytto, "pelaajan kamera takaisin")
	await _kuva("jalkeen")
	RenderingServer.render_loop_enabled = true
	print("TESTI %s pingis_piha: vikoja %d" % ["OK" if vikoja == 0 else "VIKA", vikoja])
