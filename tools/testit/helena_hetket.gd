extends Node
## Helenan läheiset hetket (scripts/helena_kohtaukset.gd): lupauksen halaus Siitarissa ja kotiaamu (suihku ja kahvit) Kajaanin
## kämpässä pelin omista lähdöistä. Linnan suudelma: scene kajaani_helena. Ajo: aja.sh scene helena_hetket [-- --osa=lupaus|kiulu|aamu|ilta]
## Kuvat _hh_*. Rivit HH.

const Pose := preload("res://scripts/pose.gd")
const Helena := preload("res://scripts/rikos/helena.gd")

var main
var vikoja := 0


func _ok(ehto: bool, t: String) -> void:
	print("%s %s" % ["HH OK" if ehto else "TESTI VIKA helena_hetket:", t])
	vikoja += int(not ehto)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _kuva(nimi: String) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			await load("res://tools/testit/ruutu.gd").kuva(self, a.substr(7).replace(".png", "_hh_" + nimi + ".png"))


func _kohta(nimi: String) -> void:
	var cs = main.cutscene
	var t0 := Time.get_ticks_msec()
	while cs.test_odottaa != nimi and Time.get_ticks_msec() - t0 < 40000:
		await get_tree().process_frame
	_ok(cs.test_odottaa == nimi, "kohta %s" % nimi)
	await _frames(10)
	await _kuva(nimi)
	cs.test_pysayta.erase(nimi)


func _loppuun() -> void:
	var t0 := Time.get_ticks_msec()
	while (main.cutscene.busy or main.state == "cutscene") and Time.get_ticks_msec() - t0 < 40000:
		await get_tree().process_frame
	await _frames(20)


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 900:
		await get_tree().process_frame
		tw += 1
	main._testi_hud = true
	main._hud.visible = true
	var osa := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--osa="):
			osa = a.trim_prefix("--osa=")
	if osa in ["", "lupaus"]:
		await _lupaus()
	if osa in ["", "kiulu"]:
		await _kiulu()
	if osa in ["", "aamu"]:
		await _aamu()
	if osa in ["", "ilta"]:
		await _ilta()
	print("HH valmis, vikoja %d" % vikoja)


func _lupaus() -> void:
	var h = main.rikos_osa("helena")
	var cs = main.cutscene
	main.clock_min = 20.0 * 60.0
	main._start_mopo()
	main.mopo_trip.stop()
	main._on_mopo_arrived(true)
	await _frames(30)
	_ok(main.state == "in_siitari", "Siitarissa (%s)" % main.state)
	cs.test_pysayta = {"halaus": true}
	h.lupaa()
	h._lupaus_halaus()
	_ok(main.state == "cutscene", "halaus alkaa")
	await _kohta("halaus")
	await _loppuun()
	_ok(main.state == "in_siitari" and main.siitari_int.walker.visible and main.siitari_int.walker.controls_enabled and main._hud.visible, "takaisin Siitariin (%s, kävelijä %s, ohjaus %s, HUD %s)" % [main.state, main.siitari_int.walker.visible, main.siitari_int.walker.controls_enabled, main._hud.visible])


func _lahi(nimi: String, c: Node3D, mista: Vector3) -> void:
	var cam := Camera3D.new()
	cam.fov = 35.0
	main.add_child(cam)
	var p: Vector3 = c.to_global(c.bone_position("spine_03"))
	cam.look_at_from_position(p + mista, p, Vector3.UP)
	cam.current = true
	await _kuva(nimi)
	main.cutscene._cam.current = true
	cam.queue_free()


## Kiulupesu saunan jälkeen (main.gd _kiulupesu).
func _kiulu() -> void:
	var cs = main.cutscene
	main._hud.visible = false  # kuten pelissä (_act_begin)
	cs.test_pysayta = {"saippua_sankari": true, "saippua_helena": true, "kiulu_helena": true, "kiulu_sankari": true}
	var ohi := [false]
	main._kiulupesu(func() -> void: ohi[0] = true).call()
	for k in ["saippua_sankari", "saippua_helena", "kiulu_helena", "kiulu_sankari"]:
		await _kohta(k)
	await _loppuun()
	_ok(ohi[0] and not cs.busy, "kiulupesu loppui ja jatko kutsuttiin")
	main._hud.visible = true


## Toisella kerralla samana päivänä suihku yksin: mökin suihkupeli kämpän suihkunurkassa.
func _yksin() -> void:
	var nurkka: Node3D = main.talo_int.get_node_or_null("Suihkunurkka")
	var g: Node3D = null
	if nurkka != null:
		for c in nurkka.get_child(nurkka.get_child_count() - 1).get_children():
			if c.get_script() == main.SuihkuGame:
				g = c
	_ok(g != null and main._minigame_open(), "suihku yksin auki")
	if g == null:
		return
	_ok(g.huutelijat.size() == 1 and g.huutelijat[0].nimi == "Helena", "Helena huutaa ohjeita oven takaa")
	g.autopilot = true
	var h0 := Time.get_ticks_msec()
	while not g._huutelu.nakyy() and Time.get_ticks_msec() - h0 < 15000:
		await get_tree().process_frame
	_ok(g._huutelu.nakyy() and g._huutelu.kuka.begins_with("Helena"), "huuto: %s '%s'" % [g._huutelu.kuka, g._huutelu.teksti])
	await get_tree().create_timer(0.3).timeout
	await _kuva("yksin")
	g._lopetus()
	await get_tree().create_timer(3.0).timeout
	_ok(not is_instance_valid(g) and main.talo_int.get_node_or_null("Suihkunurkka") == null and main.talo_int.walker.visible and not main.talo_int.busy,
		"suihkun jälkeen kotona")


## Jokainen vartalon piste rinnan korkeudelta (1,3 m) alas jää kamerasta katsoen verhon umpinaisen alaosan taakse.
func _verhon_takana(g: Node3D) -> bool:
	var kam: Vector3 = g.to_local(g._cam.global_position)
	var v: Node3D = g._verho
	var ylin := -INF
	var reuna := -INF
	for c: Node3D in [g._h.me, g._h.he]:
		c.refresh_pose()
		for q: Vector3 in Pose.limb_points(c, c, ["pelvis", "spine", "breast", "thigh"]):
			var p: Vector3 = g.to_local(c.to_global(q))
			if p.y > 1.3:
				continue
			var x: Vector3 = kam.lerp(p, (kam.z - v.position.z) / (kam.z - p.z))
			ylin = maxf(ylin, x.y)
			reuna = maxf(reuna, absf(x.x))
	print("HH verho: ylin piste %.3f m (raja %.2f), sivulla %.3f m" % [ylin, g.Kylpyhuone.VERHO_RAJA, reuna])
	return ylin > -INF and ylin < g.Kylpyhuone.VERHO_RAJA and reuna < 1.1


## Suihkupeli: jokainen kohta ja vuoro kuvana, lämmön rajat ja naapuri, sitten botti pelaa loppuun.
func _suihku() -> void:
	var g: Node3D = null
	for c in main.talo_int.get_children():
		if c.get_script() == main.SuihkuKaksin:
			g = c
	_ok(g != null and main._minigame_open() or main.state == "cutscene", "suihkupeli auki")
	g.testi_ohjaus = true
	for kk: Array in [["tulo_1_astuu", 1.7], ["tulo_2_verho", 2.5], ["tulo_3_valmis", 4.2]]:
		while g._phase == "alku" and g._t - 1.2 < kk[1]:
			await get_tree().process_frame
		await _kuva("suihku_" + kk[0])
	while g._phase == "alku":
		await get_tree().process_frame
	_ok(g._h.he.visible and not g._tulija.visible and is_equal_approx(g._verho.scale.x, 1.0) and g._pyyhe.visible, "Helena tuli suihkuun ja veti verhon")
	for i in g.KOHDAT.size():
		var he_pestaan: bool = g.KOHDAT[i].kuka == "he"
		g._valittu = i
		g._vuoro_kohde = 0.0 if he_pestaan else 1.0
		g._hankaa = false
		g._jono.clear()
		g._kupla_t = 0.0
		await get_tree().create_timer(1.2).timeout
		if g._malli_t > 0.0:
			await _kuva("suihku_malli_%s" % g._malli)
		g._hankaa = true
		await get_tree().create_timer(1.8).timeout
		_ok(float(g._vaahto[i]) > 0.5, "%s vaahtoutuu sivussa (%.2f)" % [g.KOHDAT[i].id, g._vaahto[i]])
		_ok(_verhon_takana(g), "%s: vartalot verhon maitomaisen osan takana" % g.KOHDAT[i].id)
		await _kuva("suihku_%d_%s" % [i, g.KOHDAT[i].id])
	g._vuoro_kohde = 0.0
	g._hankaa = false
	g._naapuri_t = 0.0
	await get_tree().create_timer(0.8).timeout
	_ok(g._vesi_t < 30.0, "naapurin hana kylmentää veden (%.0f)" % g._vesi_t)
	await _kuva("suihku_naapuri")
	g.testi_ohjaus = false
	g.autopilot = true
	var t0 := Time.get_ticks_msec()
	while is_instance_valid(g) and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
	_ok(not is_instance_valid(g), "botti pelaa suihkun loppuun (%.0f s)" % ((Time.get_ticks_msec() - t0) / 1000.0))


## Kajaanin kämppä lopun 6 jälkeen: Helena kotona.
func _kotiin() -> void:
	var mk = main.rikos_osa("muutto_kajaani")
	mk.muutettu = true
	mk.loppu = 6
	mk.talo = "keskusta"
	main.rikos_osa("kamppa").kalusteet = {"sanky": true, "poyta": true, "jaakaappi": true, "nojatuoli": true}
	main.quests.tarina.nosta_naytos(3)
	if main.kajaani == null or not main.kajaani.valmis:
		main._cheat_kajaaniin() if main.has_method("_cheat_kajaaniin") else main._ensure_kajaani()
	var t0 := Time.get_ticks_msec()
	while (main.kajaani == null or main.cutscene.busy) and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
	main._enter_talo("ovi", "kerrostalo")
	await _frames(20)


func _aamu() -> void:
	var cs = main.cutscene
	await _kotiin()
	_ok(main.state == "in_talo" and main.talo_int.spots.has("suihku") and main.talo_int.guest_at("ikkuna") != null, "kotona, Helena ikkunan luona, suihkun ovi")
	main.talo_int.walker.position = main.talo_int.spots.suihku[0]
	await _frames(20)
	_ok(main.talo_int.spot == "suihku", "ovelle pääsee (%s, '%s')" % [main.talo_int.spot, main.talo_int.hint])
	await _kuva("ovi")
	cs.test_pysayta = {"aamukahvi": true}
	var c0: float = main.clock_min
	main._on_talo_acted("suihku")
	await _suihku()
	await _kohta("aamukahvi")
	await _loppuun()
	_ok(main.state == "in_talo" and main.talo_int.walker.visible and main.talo_int.guest_at("ikkuna").visible and main.clock_min - c0 >= 35.0 and main.clock_min - c0 < 60.0, "takaisin kotona (kello %+.0f min)" % (main.clock_min - c0))
	main._on_talo_acted("suihku")
	await _yksin()


## Yö Helenan vieressä: sängyn valinta, peruutus, suudelma, valo pois ja aamu. Sitten tavallinen yö.
func _ilta() -> void:
	var cs = main.cutscene
	await _kotiin()
	var ti = main.talo_int
	main._on_talo_acted("sanky")
	await _frames(5)
	_ok(main._item_menu.is_open() and main._menu_mode == "helena_yo", "sänky kysyy")
	await _kuva("ilta_valinta")
	main._item_menu.visible = false
	main._item_menu.cancelled.emit()
	_ok(main.state == "in_talo" and ti.walker.controls_enabled and not ti.busy, "peruutus jättää hereille")
	main._on_talo_acted("sanky")
	main._item_menu.visible = false
	cs.test_pysayta = {"ilta_halaus": true, "ilta_suukko": true, "ilta_valo": true}
	var d0: int = main.day
	main._item_menu.chosen.emit("viereen")
	for k in ["ilta_halaus", "ilta_suukko", "ilta_valo"]:
		await _kohta(k)
	await _loppuun()
	_ok(cs._cam.environment == null and cs.sun.visible, "valaistus palautui")
	_ok(main.day == d0 + 1 and main.state == "in_talo" and ti.walker.visible and ti.walker.controls_enabled and not ti.busy
		and main._hud.visible and ti.guest_at("ikkuna") != null and ti.guest_at("ikkuna").visible, "aamu kotona (päivä %+d, %s)" % [main.day - d0, main.state])
	await get_tree().create_timer(1.5).timeout
	await _kuva("ilta_aamu")
	main._on_talo_acted("sanky")
	main._item_menu.visible = false
	main._item_menu.chosen.emit("nuku")
	await _frames(20)
	_ok(main.day == d0 + 2 and main.state == "in_talo" and ti.walker.controls_enabled and not cs.busy, "tavallinen yö ilman kohtausta")
