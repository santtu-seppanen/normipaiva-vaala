extends Node
## Oma marjapöytä Kajaanin Kauppatorilla (Marjat ja sienet, osa C): scripts/torimyynti_game.gd, kajaani.gd
## _build_marjapoyta (pöytä, spot "torimyynti"), main.gd _start_torimyynti. Ajo: aja.sh scene torimyynti
## [--nopea] [--osa=tori] (kuvat <polku>_tori_*.png; nopea = piirto vain kuvia varten, tori = vain toripaikka ja aukiolo).
## Tarkistaa: pöytä torilla (muiden kojujen ja Kimmon kojun ulkopuolella, maassa), vihje, kiinni illalla, tyhjä ämpäri,
## rahat eivät riitä, aloitus ja torimaksu, rajaus (pöytä, astiat ja litranmitta vähintään 40 px, asiakas ruudulla),
## roskahuomautus, tinkiminen (liian kova pyyntö: asiakas korottaa, sopiva: kauppa), tarjouksen hyväksyntä, ei kauppaa,
## kärsivällisyys loppuu, pakkaus kesken, tulot (ansio), ämpäri ja kori, kello, päiväraja ja tallennus, sekä toisena
## päivänä tavaran loppuminen ja loppuruutu.

const Game := preload("res://scripts/torimyynti_game.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("TO OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_tori_" + suffix + ".png")
	return "user://tori_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


## Pussi asiakkaan kädessä (V-321 6): rullattu suu nyrkissä myös kävellessä, ja pussi roikkuu pystyssä.
func _pussi(g: Node3D) -> void:
	await _wait(g, func() -> bool: return g._c.get("pussi") != null)
	if g._c.get("pussi") == null:
		_vika("asiakas ei saanut pussia")
		return
	var ch: Node3D = g._c.node
	var pussi: Node3D = g._c.pussi
	var pahin := 0.0
	var kallistus := 0.0
	for i in 70:
		await get_tree().process_frame
		if not is_instance_valid(pussi) or not is_instance_valid(ch):
			break
		var kasi: Vector3 = ch.skeleton.global_transform * ch.skeleton.get_bone_global_pose(ch.skeleton.find_bone("hand_r")).origin
		pahin = maxf(pahin, kasi.distance_to(pussi.global_position))
		kallistus = maxf(kallistus, rad_to_deg((pussi._riippu as Node3D).global_basis.y.angle_to(Vector3.UP)))
		if i in [12, 40, 66]:
			var c := Camera3D.new()
			main.add_child(c)
			c.fov = 45.0
			var vanha := get_viewport().get_camera_3d()
			var p := pussi.global_position
			var sivu := (p - (ch.global_position + Vector3(0, p.y - ch.global_position.y, 0))).normalized()
			c.look_at_from_position(p + sivu * 1.1 + Vector3(0, 0.25, 0) - ch.global_basis.z * 0.5, p + Vector3(0, 0.0, 0))
			c.current = true
			await get_tree().process_frame
			await _snap("pussi_%d" % i)
			c.queue_free()
			if is_instance_valid(vanha):
				vanha.current = true
	print("TO pussi: ranteesta otteeseen enintään %.1f cm, kallistus enintään %.0f°" % [pahin * 100.0, kallistus])
	_ok(pahin < 0.16 and kallistus < 35.0, "pussi pysyy kädessä ja roikkuu")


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


func _wait(g, cond: Callable, max_frames := 3000) -> bool:
	var n := 0
	while is_instance_valid(g) and not cond.call() and n < max_frames:
		await get_tree().process_frame
		n += 1
	return is_instance_valid(g) and cond.call()


func _poydalla(g) -> bool:
	return await _wait(g, func() -> bool: return String(g.state().asiakas.get("tila", "")) == "poydalla" and not g.busy())


## Odottaa pelin aikaa (s), ei ruutuja: xvfb:ssä ruudut ovat hitaita.
func _odota(s: float) -> void:
	var el := 0.0
	while el < s:
		await get_tree().process_frame
		el += get_process_delta_time()


func _on_screen(p: Vector2, vs: Vector2) -> bool:
	return p.x > 10.0 and p.x < vs.x - 10.0 and p.y > 50.0 and p.y < vs.y - 60.0


## Näkyvillä olevat torikaupan osat (kajaani.gd tori_kauppa).
func _torilla(kj: Node3D) -> int:
	return kj.tori_kauppa.filter(func(o: Array) -> bool: return (o[0] as Node3D).visible).size()


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	var bucket0: Dictionary = main.bucket.duplicate()
	var roska0: float = main.marja_roska
	for k in ["torimyynti", "torimyynti_hyva"]:
		main.tilat.firsts.erase(k)
	main.clock_min = 18.0 * 60.0
	main._tori_day = -1
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main._enter_kajaani()
	await _frames(30)
	var kj: Node3D = main.kajaani
	_ok(kj.spots.has("torimyynti") and kj.marjapoyta != null, "oma toripaikka ja E-paikka torilla")
	if not kj.spots.has("torimyynti"):
		return
	if "--osa=sappi" in OS.get_cmdline_user_args():  # vain viiden lajin pöytä ja sappitatit
		await _sappipaiva()
		print("TO valmis, vikoja %d" % vikoja)
		return
	var poyta: Node3D = kj.marjapoyta
	var at: Vector3 = kj.spots.torimyynti[0]
	var pg: Transform3D = poyta.global_transform
	# Paikka: muut myyntipöydät ja teltat vähintään 2,4 m päässä (keskipisteet), Kimmon koju ja Ailin pöytä 4 m.
	var tr: Node3D = kj.find_child("Kauppatori", false, false)
	var lahin := 1e9
	for c: Node in tr.get_children():
		if c is Node3D and not c.is_queued_for_deletion() and c.get_child_count() > 3:
			lahin = minf(lahin, Vector2((c as Node3D).global_position.x - pg.origin.x, (c as Node3D).global_position.z - pg.origin.z).length())
	var kimmo := 1e9
	var ga: Node = kj.find_child("Getaway", false, false)
	if ga != null:
		for gc: Node in ga.get_children():
			if gc is Node3D and gc.get_child_count() > 3:  # koju, Ailin pöytä ja myyjät
				kimmo = minf(kimmo, Vector2((gc as Node3D).global_position.x - pg.origin.x, (gc as Node3D).global_position.z - pg.origin.z).length())
	print("TO pöytä %s, E-paikka %s, lähin myyntipaikka %.1f m, Kimmon kojun osat %.1f m, maan korkeus %.2f / pöytä %.2f" % [
		poyta.position.round(), at.round(), lahin, kimmo, kj.h(poyta.position.x, poyta.position.z), poyta.position.y])
	_ok(absf(kj.h(poyta.position.x, poyta.position.z) + kj.TORI_ASFALTTI - poyta.position.y) < 0.02 and not kj.is_water(poyta.position.x, poyta.position.z),
		"pöytä maassa torilla")
	_ok(lahin >= 2.4, "pöytä ei osu toisen myyjän paikkaan (%.1f m)" % lahin)
	_ok(kimmo >= 4.0, "pöytä erillään Kimmon kojusta ja Ailin pöydästä (%.1f m)" % kimmo)
	kj.enter_at(at, 0.0)
	await _frames(20)
	print("TO vihje '%s'" % kj.hint)
	_ok(kj.hint.contains("Toripaikka 17: torikauppa klo 8–14"), "pöydän vihje klo 18 (pöytä viety pois)")
	# Paikka ulkoa vapaalla kameralla: käytävältä ja ylhäältä.
	var fc := Camera3D.new()
	fc.far = 2000.0
	main.add_child(fc)
	fc.look_at_from_position(pg * Vector3(2.6, 2.0, 6.5), pg * Vector3(0, 0.9, 0))
	fc.current = true
	kj.walker.visible = false
	await _frames(4)
	await _snap("paikka")
	fc.look_at_from_position(pg * Vector3(0.5, 14.0, 4.0), pg * Vector3(0, 0, 1.0))
	await _frames(4)
	await _snap("paikka_ylta")
	# V-321: klo 18 pöytä ja kyltti ovat poissa, klo 9 paikallaan (kajaani.gd set_marjapoyta, main.gd _process in_kajaani).
	var pn: Node3D = poyta.get_node_or_null("Poyta")
	var vis18: bool = pn != null and pn.visible
	var kiinni_ok: bool = pn != null and not vis18 and kj.spots.torimyynti[1].contains("torikauppa klo 8–14")
	# V-521: muukin torikauppa on poissa klo 18 ja paikalla klo 9. Katseen alla mikään ei ilmesty eikä katoa, mutta torille
	# muualta tultaessa kaikki on heti oikein.
	var kauppa18: int = _torilla(kj)
	var katseessa: Array = kj.tori_kauppa.filter(func(o: Array) -> bool: return kj._tori_osa_kuvassa(fc, o[1], o[2]))
	main.clock_min = 9.0 * 60.0
	await _frames(4)
	var ilmestyi: int = katseessa.filter(func(o: Array) -> bool: return (o[0] as Node3D).visible).size()
	var auki_ok: bool = pn != null and pn.visible and kj.spots.torimyynti[1].contains("Oma marjapöytä")
	print("TO pöytä klo 18 näkyy %s, klo 9 näkyy %s, vihje '%s'" % [vis18, pn != null and pn.visible, kj.spots.torimyynti[1]])
	_ok(kiinni_ok and auki_ok, "pöytä vain torikaupan aikaan")
	fc.look_at_from_position(pg * Vector3(2.6, 2.0, 6.5), pg * Vector3(0, 0.9, 0))
	await _frames(4)
	kj._torikauppa_heti = true
	await _frames(4)
	var paiva := _torilla(kj)
	print("TO torikaupan osia %d: klo 18 näkyy %d, klo 9 näkyy %d; ylhäältä kuvassa %d, niistä ilmestyi %d" % [kj.tori_kauppa.size(),
		kauppa18, paiva, katseessa.size(), ilmestyi])
	_ok(kj.tori_kauppa.size() >= 20 and kauppa18 == 0 and paiva == kj.tori_kauppa.size(), "torikauppa vain klo 8–14")
	_ok(katseessa.size() > 0 and ilmestyi == 0, "torin osat eivät ilmesty kuvassa")
	await _snap("paikka_auki")
	fc.look_at_from_position(pg * Vector3(0.5, 26.0, 26.0), pg * Vector3(0, 0, 2.0))
	await _frames(4)
	await _snap("tori_paiva")
	# Klo 14:n jälkeen kuvassa olevat myyjät jäävät, kunnes katse kääntyy pois.
	main.clock_min = 14.0 * 60.0 + 1.0
	await _frames(4)
	var kuvassa: int = kj.tori_kauppa.filter(func(o: Array) -> bool: return kj._tori_osa_kuvassa(fc, o[1], o[2])).size()
	var jai := _torilla(kj)
	fc.look_at_from_position(pg * Vector3(0.5, 26.0, 26.0), pg * Vector3(0, 40.0, 90.0))
	await _frames(4)
	var lopuksi := _torilla(kj)
	print("TO klo 14.01: kuvassa %d, näkyviin jäi %d, katseen käännyttyä %d" % [kuvassa, jai, lopuksi])
	_ok(kuvassa > 0 and jai == kuvassa and lopuksi == 0, "myyjät lähtevät vasta, kun pelaaja ei katso")
	fc.look_at_from_position(pg * Vector3(0.5, 26.0, 26.0), pg * Vector3(0, 0, 2.0))
	await _frames(4)
	await _snap("tori_ilta")
	if "--osa=tori" in OS.get_cmdline_user_args():  # vain toripaikka ja torikaupan aukiolo
		print("TO valmis, vikoja %d" % vikoja)
		return
	main.clock_min = 18.0 * 60.0
	await _frames(3)
	fc.queue_free()
	kj.walker.visible = true
	kj.walker.activate_camera()
	kj.block_interact()
	await _frames(3)

	# --- Kiinni illalla, tyhjä ämpäri, rahat eivät riitä.
	main.bucket = {"mustikka": 4, "puolukka": 3, "kantarelli": 2}
	main._on_kajaani_acted("torimyynti")
	await _frames(3)
	_ok(main._tori_game == null and main._msg.text.contains("kiinni"), "kiinni klo 18 ('%s')" % main._msg.text)
	main.clock_min = 9.0 * 60.0
	main.bucket = {}
	main._on_kajaani_acted("torimyynti")
	await _frames(3)
	_ok(main._tori_game == null and main._msg.text.contains("tyhjiä"), "tyhjällä ämpärillä ei myydä ('%s')" % main._msg.text)
	main.bucket = {"mustikka": 4, "puolukka": 3, "kantarelli": 2}
	main.money = 10.0
	main._on_kajaani_acted("torimyynti")
	await _frames(3)
	_ok(main._tori_game == null and main._msg.text.contains("etukäteen"), "torimaksu ei riitä ('%s')" % main._msg.text)

	# --- Toripäivä: roskaiset mustikat, tinkiminen, hyväksytty tarjous, ei kauppaa ja kärsimätön asiakas.
	main.money = 50.0
	main.marja_roska = 0.12
	var kello0: float = main.clock_min
	main.kajaani.block_interact()
	main._on_kajaani_acted("torimyynti")
	await _frames(6)
	var g = main._tori_game
	_ok(main.state == "minigame" and g != null and is_equal_approx(main.money, 35.0), "peli alkoi ja torimaksu maksettiin (raha %.2f)" % main.money)
	if g == null:
		return
	_ok(not kj.walker.visible, "kävelijä piilossa pelin ajan")
	g.rig([["mummo", "mustikka", 2], ["kokki", "kantarelli", 2], ["turisti", "puolukka", 1], ["emanta", "puolukka", 2]])
	var vs: Vector2 = get_viewport().get_visible_rect().size
	var cam: Camera3D = g.cam()
	var tpx: float = g.table_px()
	print("TO rajaus: pöytä %.0f px" % tpx)
	_ok(tpx >= 700.0 and tpx <= 1150.0, "pöytä täyttää ruudun leveydestä suuren osan (%.0f px)" % tpx)
	for k in ["mustikka", "puolukka", "kantarelli"]:
		var an: Node3D = g.goods_node(k)
		var px: float = g.size_px(an.position + Vector3(0, 0.12, 0), 0.16)
		var sp: Vector2 = cam.unproject_position(an.global_position)
		print("TO %s: %.0f px, ruudulla %s" % [k, px, sp.round()])
		_ok(px >= 40.0 and _on_screen(sp, vs), "%s-astia näkyy (%.0f px)" % [k, px])
	var mpx: float = g.size_px(g.measure().position + Vector3(0, 0.085, 0), 0.075)
	_ok(mpx >= 40.0, "litranmitta vähintään 40 px (%.0f)" % mpx)
	await _frames(20)
	await _snap("alku")
	_ok(await _poydalla(g), "mummo pöydän luona")
	var a: Dictionary = g.state().asiakas
	var c_node: Node3D = g.customer()
	var head: Vector2 = cam.unproject_position(c_node.global_position + Vector3(0, 1.6, 0))
	var feet: Vector2 = cam.unproject_position(c_node.global_position + Vector3(0, 0.2, 0))
	print("TO mummo: %s, pää %s, jalat %s, kupla '%s'" % [a, head.round(), feet.round(), g._bubble])
	_ok(_on_screen(head, vs), "asiakkaan pää ruudulla")
	_ok(String(g._bubble).contains("lehtiä"), "roskaiset marjat huomataan")
	_ok(float(a.raja) <= float(Game.REILU.mustikka) * 1.15 * (1.0 - 0.12 * 1.5) + 0.051, "roskat laskevat rajaa (%.2f)" % float(a.raja))
	g.set_raja(3.0, 2.0)
	_ok(is_equal_approx(float(g.state().pyynto), 2.6), "pyyntö alkaa hintalapusta (%.2f)" % float(g.state().pyynto))
	for i in 5:
		g.press("forward")
	g.press("interact")
	await _frames(4)
	var b: Dictionary = g.state().asiakas
	print("TO liian kova pyyntö 3,10: tarjous %.2f, mieli %.2f, kupla '%s'" % [float(b.tarjous), float(b.mieli), g._bubble])
	_ok(is_equal_approx(float(b.tarjous), 2.5) and float(b.mieli) < 0.8 and int(g.state().kaupat) == 0, "liian kova pyyntö: asiakas korottaa puoliväliin")
	await _snap("tinki")
	g.press("back")
	g.press("back")
	g.press("interact")
	await _odota(0.62)
	await _snap("kaato")
	await _wait(g, func() -> bool: return int(g.state().kaupat) == 1)
	var s1: Dictionary = g.state().duplicate(true)  # ennen kuvaa: hitaalla koneella kuva kestää niin kauan, että asiakas ehtii lähteä
	await _snap("kauppa")
	print("TO kauppa 2,90: %s" % s1)
	_ok(int(s1.kaupat) == 1 and is_equal_approx(float(s1.tulot), 5.8) and int(s1.varasto.mustikka) == 2, "kauppa pyynnöllä 2 × 2,90 = 5,80 mk")
	_ok(String(s1.asiakas.get("tila", "")) == "kauppa", "maksava asiakas ei ole enää tinkimässä")
	await _pussi(g)
	# Puolityhjä ämpäri: pinnan säde alareunan korkeudella pienempi kuin sisäseinän (kapeneva CylinderMesh) säde siinä.
	var amp: Node3D = g.goods_node("mustikka")
	var pinta: MeshInstance3D = null
	var seina: MeshInstance3D = null
	for ch: Node in amp.get_children():
		if ch is MeshInstance3D and (ch as MeshInstance3D).mesh is CylinderMesh:
			var mat := (ch as MeshInstance3D).material_override as BaseMaterial3D
			if mat != null and mat.cull_mode == BaseMaterial3D.CULL_FRONT:
				seina = ch as MeshInstance3D
	for ch: Node in amp.get_children():
		if ch is Node3D and not (ch is MeshInstance3D) and ch.get_child_count() > 0 and (ch.get_child(0) as MeshInstance3D) != null:
			pinta = ch.get_child(0) as MeshInstance3D
	if seina != null and pinta != null:
		var cs := seina.mesh as CylinderMesh
		var pa := pinta.get_parent() as Node3D
		var y_ala: float = pa.position.y - (pinta.mesh as CylinderMesh).height / 2.0
		var y0: float = seina.position.y - cs.height / 2.0
		var r_seina: float = lerpf(cs.bottom_radius, cs.top_radius, clampf((y_ala - y0) / cs.height, 0.0, 1.0))
		var r_pinta: float = (pinta.mesh as CylinderMesh).top_radius * pa.scale.x
		print("TO ämpärin pinta: y %.3f, säde %.4f, sisäseinä %.4f" % [y_ala, r_pinta, r_seina])
		_ok(r_pinta < r_seina, "puolityhjän ämpärin pinta ei pistä seinän läpi (%.4f < %.4f m)" % [r_pinta, r_seina])
	else:
		_ok(false, "ämpärin pinta ja sisäseinä löytyvät")
	g.press("jump")
	g.press("interact")
	_ok(int(g.state().kaupat) == 1 and int(g.state().varasto.mustikka) == 2, "maksavalle asiakkaalle ei myydä uudestaan")
	_ok(await _poydalla(g), "kokki pöydän luona")
	g.set_raja(7.0, 4.5)
	g.press("jump")
	await _wait(g, func() -> bool: return int(g.state().kaupat) == 2)
	_ok(is_equal_approx(float(g.state().tulot), 14.8) and int(g.state().varasto.kantarelli) == 0 and int(g.state().varasto.mustikka) == 2,
		"tarjous hyväksytty: 2 × 4,50 (%s)" % g.state())
	_ok(await _poydalla(g), "turisti pöydän luona")
	g.press("bell")
	await _frames(3)
	_ok(int(g.state().tyhjin) == 1 and g.state().asiakas.is_empty(), "ei kauppaa: turisti lähtee")
	_ok(await _poydalla(g), "emäntä pöydän luona")
	g.set_raja(2.0, 1.4)
	for i in 10:
		g.press("forward")
	var yritykset := 0
	while not g.state().asiakas.is_empty() and yritykset < 8:
		g.press("interact")
		yritykset += 1
		await _frames(2)
	print("TO emäntä lähti %d yrityksen jälkeen, kupla '%s'" % [yritykset, g._bubble])
	_ok(int(g.state().tyhjin) == 2 and yritykset == 4, "kärsivällisyys loppuu neljännellä liian kovalla pyynnöllä (%d)" % yritykset)
	var asiakkaat: int = g.state().asiakkaat
	# Kello kulkee pelin aikana kuten muissa minipeleissä, ja pakatessa se täytetään pystytyksen ja asiakkaiden
	# mallinnettuun kestoon (kulunut aika vähennetään, V-321).
	var kello1: float = main.clock_min
	g.quit()
	await _frames(6)
	_ok(main._tori_game == null and main.state != "minigame", "pöytä pakattu kesken (tila %s)" % main.state)
	print("TO jälkeen: ämpäri %s, raha %.2f, kello %.0f (pakatessa %.0f) -> %.0f, viesti '%s'" % [main.bucket, main.money, kello0, kello1, main.clock_min, main._msg.text])
	_ok(int(main.bucket.get("mustikka", 0)) == 2 and int(main.bucket.get("puolukka", 0)) == 3 and not main.bucket.has("kantarelli"),
		"myydyt pois ämpäristä ja korista, loput tallella")
	_ok(is_equal_approx(main.money, 35.0 + 14.8), "tulot rahoihin (%.2f)" % main.money)
	var malli: float = main.TORI_PYSTYTYS_MIN + main.TORI_ASIAKAS_MIN * asiakkaat
	var kulunut: float = fposmod(main.clock_min - kello0, 1440.0)
	print("TO kello: pelin aikana %.1f min, malli %.0f min, yhteensä %.1f min" % [fposmod(kello1 - kello0, 1440.0), malli, kulunut])
	_ok(absf(kulunut - maxf(malli, fposmod(kello1 - kello0, 1440.0))) < 1.0, "kello eteni pystytyksen ja asiakkaiden verran (ei kahdesti)")
	_ok("torimyynti" in main.tilat.firsts, "ensikerta kirjattu")
	var cfg := ConfigFile.new()
	cfg.load(main.SAVE_PATH)
	_ok(int(cfg.get_value("paivarajat", "torimyynti", -1)) == main.day, "päiväraja tallessa")
	main.kajaani.block_interact()
	main._on_kajaani_acted("torimyynti")
	await _frames(3)
	_ok(main._tori_game == null and main._msg.text.contains("Yks paikka"), "toinen toripäivä samana päivänä estetty")

	# --- Toinen päivä: viimeinen litra myydään, tavara loppuu ja peli näyttää loppuruudun.
	main.day += 1
	main.bucket = {"mustikka": 1}
	main.marja_roska = 0.03
	main.money = 30.0
	main.kajaani.block_interact()
	main._on_kajaani_acted("torimyynti")
	await _frames(6)
	g = main._tori_game
	_ok(g != null, "seuraavana päivänä uusi toripäivä")
	if g == null:
		return
	g.rig([["mummo", "mustikka", 1]])
	_ok(await _poydalla(g), "asiakas pöydän luona")
	_ok(not String(g._bubble).contains("lehtiä"), "puhtaista marjoista ei huomauteta")
	g.press("jump")
	await _wait(g, func() -> bool: return bool(g.state().loppu), 2000)
	await _frames(30)
	_ok(bool(g.state().loppu), "tavara loppui: toripäivä ohi")
	await _snap("loppu")
	g._end(false)
	await _frames(6)
	_ok(main._tori_game == null and main.bucket.is_empty(), "loppuruudusta pois, ämpäri tyhjä")
	await _sappipaiva()
	main.bucket = bucket0
	main.marja_roska = roska0
	print("TO valmis, vikoja %d" % vikoja)


## Kaikki viisi lajia pöydällä, hillan isompi hinta-askel ja sappitatit: asiakas tunnistaa ne, tatit lähtevät myynnistä.
func _sappipaiva() -> void:
	main.day += 1
	main.clock_min = 9.0 * 60.0
	main.bucket = {"puolukka": 2, "mustikka": 3, "hilla": 3, "kantarelli": 1, "herkkutatti": 3}
	main.marja_roska = 0.03
	main.kori_sappi = 1
	main.money = 50.0
	main.kajaani.block_interact()
	main._on_kajaani_acted("torimyynti")
	await _frames(6)
	var g = main._tori_game
	_ok(g != null, "viiden lajin toripäivä alkoi")
	if g == null:
		return
	g.rig([["turisti", "hilla", 2], ["kokki", "herkkutatti", 1], ["mummo", "hilla", 1]])
	var xs: Array = Game.LAJIT.map(func(k: String) -> float: return g.goods_node(k).position.x)
	print("TO viisi astiaa: %s" % str(xs))
	for i in range(1, xs.size()):
		if float(xs[i]) - float(xs[i - 1]) < 0.34:
			_vika("astiat %d ja %d liian lähekkäin (%.2f m)" % [i - 1, i, float(xs[i]) - float(xs[i - 1])])
	await _frames(20)
	_ok(await _poydalla(g), "turisti hillaostoksilla")
	_ok(is_equal_approx(float(g.state().pyynto), 14.0), "hillan hintalappu 14,00 mk/l")
	g.set_raja(16.0, 11.0)
	g.press("forward")
	_ok(is_equal_approx(float(g.state().pyynto), 14.5), "hillan pyyntö liikkuu 50 pennin askelin (%.2f)" % float(g.state().pyynto))
	await _snap("viisi_lajia")
	g.press("interact")
	_ok(await _wait(g, func() -> bool: return int(g.state().kaupat) == 1), "hillat myyty")
	_ok(is_equal_approx(float(g.state().tulot), 29.0), "2 l × 14,50 mk (%.2f)" % float(g.state().tulot))
	_ok(await _wait(g, func() -> bool: return g.sappi_huomattu), "kokki tunnisti sappitatin")
	await _frames(3)
	print("TO sappi: kupla '%s', varasto %s" % [g._bubble, g.state().varasto])
	_ok(String(g._bubble).contains("sappitatti") and int(g.state().varasto.herkkutatti) == 0 and int(g.state().kaupat) == 1, "tatit pois myynnistä")
	await _snap("sappitatti")
	g.quit()
	await _frames(6)
	print("TO sappipäivän jälkeen: %s, sappi %d, viesti '%s'" % [main.bucket, main.kori_sappi, main._msg.text])
	_ok(int(main.bucket.get("herkkutatti", 0)) == 2 and main.kori_sappi == 0 and int(main.bucket.get("hilla", 0)) == 1,
		"sappitatit roskiin, loput takaisin koriin")
