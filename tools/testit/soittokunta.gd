extends Node
## Kainuun Sotilassoittokunnan rumpalina (#111 idea 14): scripts/soittokunta_game.gd, kajaani.gd spot "soittokunta",
## main.gd _start_soittokunta. Ajo: aja.sh scene soittokunta  (kuvat <polku>_soittokunta_*.png).
## Tarkistaa: kyltti ja E-paikka Kauppakadulla, kiinni arkena ja lauantai-iltana, aloitus lauantaina klo 12, reitti
## (pituus, kulmat, viiva, nuotit, yleisö), rajaus (rumpali vähintään 90 px, tamburimajuri ja eturivi ruudulla), tarkat
## lyönnit (tahti nousee, yleisö taputtaa), lyömättä jättäminen (tahti laskee, taputus loppuu), harhalyönnit,
## tamburimajurin sauva ennen kulmaa, merkkilyönti kulmassa, toinen merkki lyömättä, pysäytys ennen viivaa, osasto
## kääntyy patsaaseen, loppu ja pisteet, paluu (kävelijä torin laidassa, ei rahaa, kello, päiväraja), toinen kerta
## estetty, keskeytys ja botin läpipeluu (kiitettävä, pysäytys metrin sisään).

const Game := preload("res://scripts/soittokunta_game.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("SK OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_soittokunta_" + suffix + ".png")
	return "user://soittokunta_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_path(suffix))
	print("kuva ", suffix)


## Lähikuva kiinteällä kameralla (Kajaanin kehys) ilman käyttöliittymää; peli jatkuu, joten aika pysäytetään hetkeksi.
func _close(g, suffix: String, pos: Vector3, target: Vector3) -> void:
	var ts := Engine.time_scale
	Engine.time_scale = 0.0001
	g.set_hud(false)
	g.set_cam(pos, target)
	await _frames(3)
	await _snap(suffix)
	g.set_cam()
	g.set_hud(true)
	Engine.time_scale = ts


## Soittaa nuotit tarkasti iskuun b_end asti (painaa, kun nuotti on puolen ruudun päässä).
func _play_to(g, b_end: float, hit := true) -> void:
	var n := 0
	while is_instance_valid(g) and float(g.state().beat) < b_end and String(g.state().phase) in ["alku", "marssi"] and n < 40000:
		await get_tree().process_frame
		n += 1
		if not is_instance_valid(g) or not hit:
			continue
		var b: float = g.state().beat
		var lead: float = minf(get_process_delta_time() * 0.5, Game.W_OK) / Game.BEAT  # enintään osumaikkuna, ks. _tick_bot (V-300)
		var nt: Dictionary = g.next_note()
		while not nt.is_empty() and float(nt.b) - b <= lead and String(nt.k) != "x":
			g.press("left" if nt.k == "l" else "right")
			var nx: Dictionary = g.next_note()
			if nx == nt:
				break
			nt = nx


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	for k in ["soittokunta", "soittokunta_kiitettava"]:
		main.tilat.firsts.erase(k)
	main.tilat.add("humala", -1.0)
	main._soitto_day = -1
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main._enter_kajaani()
	await _frames(30)
	var K = main.kajaani
	_ok(K.spots.has("soittokunta"), "E-paikka Kauppakadulla")
	if not K.spots.has("soittokunta"):
		return
	var at: Vector3 = K.spots.soittokunta[0]
	K.enter_at(at, 0.0)
	await _frames(20)
	print("SK paikka %s, vihje '%s', katu '%s'" % [at.round(), K.hint, K.street_name(K.to_global(at))])
	_ok(K.hint.contains("Sotilassoittokunta"), "kyltin vihje")
	_ok(absf(K.walker.position.y - at.y) < 0.6, "kävelijä seisoo kadulla kyltin edessä")
	var fc := Camera3D.new()
	fc.far = 2000.0
	main.add_child(fc)
	var a2: Vector2 = Game.ROUTE[0]
	var d2: Vector2 = (Game.ROUTE[1] - a2).normalized()
	var mid := Vector3(a2.x + d2.x * 3.0, at.y, a2.y + d2.y * 3.0)
	var away := (at - mid).normalized()
	fc.fov = 45.0
	fc.look_at_from_position(K.to_global(mid - away * 2.5 + Vector3(0, 1.7, 0)), K.to_global(at + away * 1.4 + Vector3(0, 1.5, 0)))
	fc.current = true
	await _frames(4)
	await _snap("kyltti")
	fc.queue_free()
	K.walker.activate_camera()
	K.block_interact()
	await _frames(3)

	# --- Kiinni arkena ja lauantai-iltana.
	while main._weekday() != 2:
		main.day += 1
	main.clock_min = 12.0 * 60.0
	main._on_kajaani_acted("soittokunta")
	await _frames(3)
	_ok(main._soitto_game == null and main._msg.text.contains("lauantaisin"), "ei marssia keskiviikkona ('%s')" % main._msg.text)
	while main._weekday() != 5:
		main.day += 1
	main.clock_min = 16.0 * 60.0
	main._on_kajaani_acted("soittokunta")
	await _frames(3)
	_ok(main._soitto_game == null, "ei marssia lauantaina klo 16")

	# --- Marssi käsin ohjattuna.
	main.clock_min = 12.0 * 60.0
	var kello0: float = main.clock_min
	var raha0: float = main.money
	main._on_kajaani_acted("soittokunta")
	await _frames(6)
	var g = main._soitto_game
	_ok(main.state == "minigame" and g != null, "marssi alkoi (tila %s)" % main.state)
	if g == null:
		return
	g.auto = true
	var ro: Dictionary = g.route()
	print("SK reitti ", ro)
	_ok(float(ro.len) > 200.0 and float(ro.k1) < float(ro.k2) and float(ro.k2) < float(ro.stop) and float(ro.stop) < float(ro.len) - 8.0,
		"reitti: pituus %.0f m, kulmat %.0f ja %.0f m, viiva %.0f m" % [float(ro.len), float(ro.k1), float(ro.k2), float(ro.stop)])
	_ok(int(ro.notes) > 200 and int(ro.crowd) >= 15, "nuotteja %d, katsojia %d" % [int(ro.notes), int(ro.crowd)])
	_ok(g.members().size() == 13, "soittokunta: tamburimajuri ja 12 soittajaa")
	await _frames(20)
	var vs: Vector2 = get_viewport().get_visible_rect().size
	var sp: Dictionary = g.screen_points()
	print("SK rajaus: %s, rumpali %.0f px" % [sp, g.px(g.me())])
	_ok(g.px(g.me()) >= 90.0, "rumpali vähintään 90 px (%.0f)" % g.px(g.me()))
	for k: String in sp:
		var q: Vector2 = sp[k]
		_ok(q.x > 20.0 and q.x < vs.x - 20.0 and q.y > 100.0 and q.y < vs.y - 120.0, "%s ruudulla (%s)" % [k, q.round()])
	await _snap("alku")
	# V-292 (3): asun napit rinnan pinnassa (puoliksi kankaassa) seisovilla soittajilla, ja napit lähikuvassa.
	var pahin := 0.0
	var mitattu := 0
	for mm: Dictionary in g.members():
		var mch: Node3D = mm.node
		if not mch.has_meta("napit"):
			continue
		var rp: PackedVector3Array = Game.Pose.limb_points(mch, mch, ["spine_01", "spine_02", "spine_03"], 1, null, null, true)
		if rp.is_empty():
			continue
		var nappilista: Array = []
		for host: Node3D in mch.get_meta("napit"):
			nappilista.append_array(host.get_children())
		for bn: Node in nappilista:
			if bn.has_meta("nappi"):
				var bz: Vector3 = Game.Pose.rel_xf(bn as Node3D, mch).origin
				var zs := INF  # rinnan etumaisin pinta napin kohdalla (-Z = etu)
				for q in rp:
					if absf(q.x - bz.x) < 0.025 and absf(q.y - bz.y) < 0.02 and q.z < zs:
						zs = q.z
				var poikk := absf(bz.z - (zs + Game.BUTTON_SINK))
				if poikk > 0.004:
					print("SK nappi %s %d (%s): nappi %s pinta z %.4f" % [mm.instr, int(bn.get_meta("nappi")), bn.get_parent().get_parent().bone_name, bz, zs])
				pahin = maxf(pahin, poikk)
				mitattu += 1
	print("SK napit: mitattu %d, suurin poikkeama pinnasta %.1f mm" % [mitattu, pahin * 1000.0])
	_ok(mitattu >= 20 and pahin < 0.005, "napit rinnan pinnassa: %d nappia, poikkeama %.1f mm (V-292 3)" % [mitattu, pahin * 1000.0])
	var nch: Node3D = g.major()
	var nf: Vector3 = g.to_local(nch.global_position)
	var netu: Vector3 = g.to_local(nch.global_transform * Vector3(0, 0, -1)) - nf
	var nsivu: Vector3 = netu.cross(Vector3.UP).normalized()
	await _close(g, "lahi_napit", nf + Vector3(0, 1.35, 0) + netu * 0.9 + nsivu * 0.35, nf + Vector3(0, 1.3, 0))
	await _close(g, "lahi_napit_sivu", nf + Vector3(0, 1.35, 0) + nsivu * 0.8 + netu * 0.15, nf + Vector3(0, 1.3, 0) + netu * 0.1)
	# Reitti ylhäältä: lähtö, kulmat ja patsas (esteet näkyviin).
	for it: Array in [["ylta_lahto", 14.0], ["ylta_katu", 60.0], ["ylta_k1", float(ro.k1)], ["ylta_k2", float(ro.k2)], ["ylta_patsas", float(ro.stop)]]:
		await _close(g, String(it[0]), g.frame_point(float(it[1]) - 3.0, 0.0, 46.0), g.frame_point(float(it[1]), 0.0, 0.0))
	var ps: float = float(g.state().s) - 7.8
	await _close(g, "lahi_sivu", g.frame_point(ps + 4.0, 6.5, 1.9), g.frame_point(ps + 4.0, 0.0, 1.1))
	await _close(g, "lahi_edesta", g.frame_point(ps + 12.5, 0.0, 1.9), g.frame_point(ps + 7.0, 0.0, 1.3))
	Engine.time_scale = 2.0
	# Tarkat lyönnit iskuun 30: tahti nousee ja yleisö taputtaa.
	await _play_to(g, 20.0)
	await _snap("marssi")
	ps = float(g.state().s) - 7.8
	await _close(g, "lahi_marssi_sivu", g.frame_point(ps + 4.0, 6.5, 1.9), g.frame_point(ps + 4.0, 0.0, 1.1))
	# Rivit viistosti edestä kummaltakin puolelta: soittimet, kädet ja asut.
	await _close(g, "lahi_takarivi_v", g.frame_point(ps + 1.9, -2.7, 1.6), g.frame_point(ps, 0.0, 1.2))
	await _close(g, "lahi_takarivi_o", g.frame_point(ps + 1.9, 2.7, 1.6), g.frame_point(ps, 0.0, 1.2))
	await _close(g, "lahi_rivi3", g.frame_point(ps + 3.5, -2.7, 1.6), g.frame_point(ps + 1.6, 0.0, 1.3))
	await _close(g, "lahi_rivi2", g.frame_point(ps + 5.1, 2.7, 1.6), g.frame_point(ps + 3.2, 0.0, 1.35))
	await _close(g, "lahi_eturivi", g.frame_point(ps + 6.7, -2.7, 1.6), g.frame_point(ps + 4.8, 0.0, 1.4))
	await _close(g, "lahi_majuri", g.frame_point(ps + 10.2, -1.3, 1.5), g.frame_point(ps + 7.8, 0.0, 1.25))
	# Rumpali edestä: kolmas rivi piiloon kuvan ajaksi.
	for m: Dictionary in g.members():
		if is_equal_approx(float(m.row), Game.ROWS[2]):
			(m.node as Node3D).visible = false
	await _close(g, "lahi_rumpali", g.frame_point(ps + 2.1, 0.7, 1.5), g.frame_point(ps, 0.0, 1.1))
	await _close(g, "lahi_rumpali_sivu", g.frame_point(ps + 0.5, -0.75, 1.45), g.frame_point(ps + 0.25, 0.0, 1.1))
	for m: Dictionary in g.members():
		(m.node as Node3D).visible = true
	await _play_to(g, 30.0)
	var st: Dictionary = g.state()
	print("SK tarkat lyönnit: ", st)
	_ok(int(st.osumat) >= 20 and int(st.tarkat) >= int(st.osumat) - 3 and int(st.ohi) == 0, "tarkat lyönnit osuvat (%d/%d tarkkoja, ohi %d)" % [int(st.tarkat),
		int(st.osumat), int(st.ohi)])
	_ok(float(st.tahti) > 0.85 and int(st.clap) >= 1, "tahti pitää (%.2f) ja yleisö taputtaa (%d)" % [float(st.tahti), int(st.clap)])
	ps = float(st.s) - 7.8
	await _close(g, "lahi_yleiso", g.frame_point(ps + 6.0, 0.0, 2.2), g.frame_point(ps + 12.0, 5.0, 1.2))
	# Lyömättä iskuun 44: tahti laskee, taputus loppuu ja rivit hajoavat.
	await _play_to(g, 44.0, false)
	st = g.state()
	_ok(int(st.ohi) >= 10 and float(st.tahti) < 0.3 and int(st.clap) == 0, "lyömättä tahti laskee (%.2f), ohi %d, ei taputusta" % [float(st.tahti), int(st.ohi)])
	await _snap("sekaisin")
	ps = float(st.s) - 7.8
	await _close(g, "ylta_sekaisin", g.frame_point(ps + 1.0, 0.0, 16.0), g.frame_point(ps + 4.0, 0.0, 0.0))
	# Harhalyönnit: kolme lyöntiä kohtaan, jossa ei ole nuottia.
	var harha := 0
	var n := 0
	while harha < 3 and n < 4000:
		await get_tree().process_frame
		n += 1
		var nt: Dictionary = g.next_note()
		var b: float = g.state().beat
		if not nt.is_empty() and float(nt.b) - b > 0.4 and float(nt.b) - b < 0.6 and String(nt.k) != "x":
			g.press("left" if nt.k == "r" else "right")  # väärä kapula ja väärä hetki
			harha += 1
			await _frames(8)
	_ok(int(g.state().harha) == 3, "harhalyönnit kirjataan (%d)" % int(g.state().harha))
	# Kulma 1: sauva nousee, merkkilyönti osuu.
	var bk1: int = ro.b_k1
	g.skip_to_beat(float(bk1) - 12.0)
	await _play_to(g, float(bk1) - 5.0)
	_ok(float(g.state().mace) > 0.5, "tamburimajurin sauva ylhäällä ennen kulmaa")
	await _snap("sauva")
	ps = float(g.state().s) - 7.8
	await _close(g, "lahi_sauva", g.frame_point(ps + 11.0, 1.4, 1.9), g.frame_point(ps + 7.8, 0.0, 1.6))
	await _play_to(g, float(bk1) - 0.02)
	g.press("interact")
	await _frames(3)
	_ok(int(g.state().merkit) == 1, "merkkilyönti kulmassa osuu")
	await _play_to(g, float(bk1) + 5.0)
	await _snap("kulma")
	ps = float(g.state().s) - 7.8
	await _close(g, "ylta_kulma", g.frame_point(ps + 1.0, 0.0, 17.0), g.frame_point(ps + 4.0, 0.0, 0.0))
	_ok(String(g.state().section) == "Lönnrotinkatu", "kulman jälkeen Lönnrotinkadulla (%s)" % String(g.state().section))
	# Kulma 2: merkki jää lyömättä.
	var bk2: int = ro.b_k2
	g.skip_to_beat(float(bk2) - 6.0)
	await _play_to(g, float(bk2) + 6.0)
	_ok(int(g.state().merkit) == 1, "toinen merkki lyömättä: 1/2")
	await _snap("kulma2")
	ps = float(g.state().s) - 7.8
	await _close(g, "ylta_tori", g.frame_point(ps + 1.0, 0.0, 22.0), g.frame_point(ps + 6.0, 0.0, 0.0))
	# Pysäytys: liian aikaisin (noin 3,5 m ennen viivaa), osasto ottaa vielä 1–2 askelta.
	var b_stop: float = (float(ro.stop) - Game.S0) / Game.STEP
	g.skip_to_beat(b_stop - 22.0)
	n = 0
	while is_instance_valid(g) and float(ro.stop) - float(g.state().s) > 3.5 and n < 40000:
		await _play_to(g, float(g.state().beat) + 0.5)
		n += 1
		if bool(g.state().armed) and not has_meta("pys"):
			set_meta("pys", true)
			await _frames(6)
			await _snap("pysaytys")
	_ok(bool(g.state().armed), "pysäytys auki ennen viivaa")
	g.press("interact")
	await _frames(2)
	_ok(int(g.state().halt) >= 0, "pysäytysmerkki annettu")
	n = 0
	while is_instance_valid(g) and String(g.state().phase) == "marssi" and n < 4000:
		await get_tree().process_frame
		n += 1
	Engine.time_scale = 1.0
	var sm: float = g.state().seis_m
	_ok(String(g.state().phase) == "seis" and sm < -1.0 and sm > -3.2, "osasto pysähtyi 1–2 askelta merkin jälkeen (%.2f m viivasta)" % sm)
	await _frames(100)
	await _snap("seis")
	ps = float(g.state().s) - 7.8
	await _close(g, "lahi_patsas", g.frame_point(ps + 4.0, -9.0, 2.4), g.frame_point(ps + 4.0, 0.0, 1.1))
	await _close(g, "ylta_seis", g.frame_point(ps + 1.0, 0.0, 26.0), g.frame_point(ps + 4.0, 0.0, 0.0))
	n = 0
	while is_instance_valid(g) and String(g.state().phase) != "loppu" and n < 2000:
		await get_tree().process_frame
		n += 1
	await _frames(20)
	await _snap("loppu")
	var r: Dictionary = g.result()
	print("SK tulos ", r)
	_ok(int(r.merkit) == 1 and String(r.arvosana) != "Kiitettävä" and int(r.pisteet) > 20 and int(r.pisteet) < 85, "tulos virheillä: %d pistettä, %s" % [int(r.pisteet),
		String(r.arvosana)])
	var ep: Vector3 = r.end_pos
	g.press_end()
	await _frames(20)
	_ok(main._soitto_game == null and main.state == "in_kajaani", "paluu Kajaaniin (tila %s)" % main.state)
	var wp: Vector3 = K.walker.position
	print("SK kävelijä %s, marssin loppu %s, viesti: %s" % [wp.round(), ep.round(), main._msg.text])
	_ok(Vector2(wp.x, wp.z).distance_to(Game.STATUE) < 30.0 and absf(wp.y - K.h(wp.x, wp.z)) < 1.0, "kävelijä jäi torin laitaan patsaan lähelle")
	_ok(is_equal_approx(main.money, raha0), "ei rahaa")
	_ok(main.clock_min >= kello0 + 40.0, "kello eteni vähintään 40 min (%.0f -> %.0f)" % [kello0, main.clock_min])
	_ok(main._soitto_day == main.day and main.tilat.firsts.has("soittokunta"), "päiväraja ja ensikerta tallessa")
	_ok(K.cars.is_empty() or K.cars.any(func(c) -> bool: return is_instance_valid(c) and c.visible), "liikenne palasi kaduille")
	await _snap("paluu")
	main.clock_min = 12.0 * 60.0
	main._on_kajaani_acted("soittokunta")
	await _frames(3)
	_ok(main._soitto_game == null and main._msg.text.contains("jo marssinut"), "toinen kerta samana päivänä estetty")

	# --- Keskeytys.
	main._soitto_day = -1
	main._on_kajaani_acted("soittokunta")
	await _frames(8)
	g = main._soitto_game
	_ok(g != null, "uusi marssi")
	if g != null:
		g.quit()
		await _frames(8)
		_ok(main._soitto_game == null and main._msg.text.contains("kesken") and main.state == "in_kajaani", "keskeytys")

	# --- Botti.
	main._soitto_day = -1
	var maine0: float = main.maine
	main._start_soittokunta(true)
	await _frames(6)
	g = main._soitto_game
	if g != null:
		g.bot = true
		var res := {}
		g.finished.connect(func(rr: Dictionary) -> void: res.merge(rr))
		Engine.time_scale = 2.0
		n = 0
		var dmax := 0.0
		while is_instance_valid(g) and res.is_empty() and n < 60000:
			await get_tree().process_frame
			dmax = maxf(dmax, get_process_delta_time())
			n += 1
		Engine.time_scale = 1.0
		print("SK botti (pisin ruutu %.0f ms pelin aikaa): %s" % [dmax * 1000.0, res])
		_ok(not res.is_empty() and String(res.get("arvosana", "")) == "Kiitettävä" and int(res.get("merkit", 0)) == 2 and int(res.get("ohi", 9)) <= 2
			and int(res.get("harha", 9)) == 0 and absf(float(res.get("seis_m", 9.0))) <= 1.0, "botti: kiitettävä, merkit 2/2, pysäytys %.2f m" % float(res.get("seis_m", 9.0)))
		_ok(main.maine >= minf(100.0, maine0 + 3.0) - 0.01, "maine +3 kiitettävästä")
	await _frames(6)
	print("SK VALMIS vikoja=%d" % vikoja)
