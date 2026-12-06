extends Node
## Lotto (scripts/lotto_kuponki.gd, lotto_arvonta.gd, shop_interior.gd Veikkaus-piste, siitari_interior.gd telkkari).
## Ajo: aja.sh scene lotto  (kuvat <polku>_lotto_*.png).
## Tarkistaa: Veikkaus-piste ja vihje Vaalan K-Marketissa, kupongin täyttö (rastit, kahdeksas ei mene, pikapoiminta),
## kuponki koriin ja maksu kassalla, arvontapäivä (maanantaina ostettu -> lauantai), telkkari ja vihje Siitarissa,
## arkena ei arvontaa, arvonta (rajaus: kuvaruutu isona keskellä, pelaajan pää näkyy), osumat ja voitto, kuponki pois,
## katsomatta jäänyt kuponki tarkistetaan Veikkaus-pisteellä, voittoluokat ja tallennus.

const Arvonta := preload("res://scripts/lotto_arvonta.gd")
const Shop := preload("res://scripts/shop_interior.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("LO OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_lotto_" + suffix + ".png")
	return "user://lotto_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_path(suffix))
	print("kuva ", suffix)


func _to_siitari() -> void:
	main._start_mopo()
	await _frames(10)
	var mp: CharacterBody3D = main.mopo_trip.mopo
	mp.position = main.mopo_trip.vaala.siitari_park + Vector3(0, 0.5, 0)
	for i in 10:
		await get_tree().physics_frame
	main.mopo_trip.stop()
	main._on_mopo_arrived()
	await _frames(20)


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	main.lotto_rivi = []
	main.lotto_day = -1
	main.money = 30.0
	while main._weekday() != 0:  # maanantai
		main.day += 1
	main.clock_min = 12.0 * 60.0
	# --- Vaalan K-Market: Veikkaus-piste.
	main._start_mopo()
	await _frames(20)
	main._enter_vaala_shop()
	await _frames(20)
	var shop = main.interior
	shop.walker.position = Shop.LOTTO_SPOT
	shop.walker.rotation.y = -PI / 2.0
	await _frames(10)
	print("LO vihje '%s'" % shop.hint)
	_ok(shop._veikkaus.visible and shop.hint.contains("Lotto"), "Veikkaus-piste ja vihje")
	await _snap("kauppa")
	main._on_lotto_requested()
	await _frames(6)
	var k = main._lotto_kup
	_ok(k != null and shop.busy, "kuponki aukesi")
	if k == null:
		get_tree().quit()
		return
	k.bot = true
	for n in [3, 7, 12, 19, 25, 31]:
		k.toggle(n)
	k.toggle(12)  # pois ja takaisin
	k.toggle(12)
	k.toggle(38)
	k.toggle(39)  # kahdeksas ei mene
	await _frames(6)
	await _snap("kuponki")
	_ok(k.selected() == [3, 7, 12, 19, 25, 31, 38], "rivi rastitettu, kahdeksas ei mene (%s)" % [k.selected()])
	k.confirm()
	await _frames(4)
	_ok(main._lotto_kup == null and not shop.busy and shop.cart.has("lotto") and shop.lotto_rivi == [3, 7, 12, 19, 25, 31, 38], "kuponki koriin")
	# Maksu ja ulos.
	var m0: float = main.money
	shop.pay()
	main._on_vaala_shop_exited(false)
	await _frames(6)
	print("LO ostettu: rivi %s, arvontapäivä %d (tänään %d), rahaa %.2f -> %.2f" % [main.lotto_rivi, main.lotto_day, main.day, m0, main.money])
	_ok(main.lotto_rivi == [3, 7, 12, 19, 25, 31, 38] and main.lotto_day == main.day + 5, "kuponki voimassa lauantain arvonnassa")
	_ok(absf(m0 - main.money - Shop.LOTTO_PRICE) < 0.01, "kuponki maksettu")
	main._save_game()
	var cfg := ConfigFile.new()
	cfg.load(main.SAVE_PATH)
	var lt: Dictionary = cfg.get_value("veikkaus", "lotto", {})
	_ok(Array(lt.get("rivi", [])) == main.lotto_rivi and int(lt.get("paiva", -1)) == main.lotto_day, "tallennus %s" % lt)
	# Pikapoiminta.
	var k2 = load("res://scripts/lotto_kuponki.gd").new()
	k2.bot = true
	main.add_child(k2)
	await _frames(2)
	k2.quick_pick()
	var qp: Array = k2.selected()
	_ok(qp.size() == 7 and qp.all(func(n): return n >= 1 and n <= 39), "pikapoiminta %s" % [qp])
	k2.queue_free()

	# --- Siitari arkena: telkkarissa muuta.
	main.state = "ulkona"
	await _to_siitari()
	var si = main.siitari_int
	_ok(si.tv_screen != null and si.spots.has("tv"), "telkkari Siitarissa")
	si.walker.position = si.spots.tv[0]
	await _frames(10)
	print("LO tv-vihje '%s'" % si.hint)
	_ok(si.hint.contains("lauantaisin"), "telkkarin vihje arkena")
	main._on_siitari_acted("tv")
	await _frames(4)
	_ok(main._lotto_draw == null, "arkena ei arvontaa ('%s')" % main._msg.text)

	# --- Lauantai klo 20.50: arvonta. Rivi, jossa 5 oikein (testi asettaa).
	main.day = main.lotto_day
	main.clock_min = 20.0 * 60.0 + 50.0
	var nums: Array = Arvonta.draw_numbers(main.day)
	var row: Array = nums.slice(0, 5)
	for n in range(1, 40):
		if row.size() < 7 and not n in nums:
			row.append(n)
	row.sort()
	main.lotto_rivi = row
	si.tv_hint = main._lotto_tv_hint()
	await _frames(4)
	print("LO lauantai: vihje '%s', arvotut %s, rivi %s" % [si.hint, nums, row])
	_ok(si.hint.contains("alkaa"), "lauantain vihje")
	var m1: float = main.money
	main._on_siitari_acted("tv")
	await _frames(8)
	var g = main._lotto_draw
	_ok(g != null and si.busy and not si.walker.visible, "arvonta alkoi")
	if g == null:
		get_tree().quit()
		return
	g.bot = true
	await _frames(10)
	await _snap("alku")
	# Rajaus: kuvaruudun leveys ja keskikohta, pelaajan pää.
	var cam: Camera3D = g._cam
	var vs := Vector2(main.get_viewport().get_visible_rect().size)
	var sc: Vector3 = si.tv_screen.global_position
	var a := cam.unproject_position(sc + Vector3(0, 0, -0.28))
	var b := cam.unproject_position(sc + Vector3(0, 0, 0.28))
	var hp := cam.unproject_position(g._me.global_position + Vector3(0, 1.65, 0))
	print("LO rajaus: ruutu %.0f px, keskellä %s, pää %s / %s" % [a.distance_to(b), ((a + b) / 2.0).round(), hp.round(), vs])
	_ok(a.distance_to(b) > vs.x * 0.18 and a.distance_to(b) < vs.x * 0.6, "kuvaruutu isona")
	_ok(Rect2(vs * 0.25, vs * 0.5).has_point((a + b) / 2.0), "kuvaruutu keskellä")
	_ok(Rect2(Vector2.ZERO, vs).has_point(hp), "pelaajan pää ruudulla")
	Engine.time_scale = 3.0
	var shot_mid := false
	var guard := 0
	while is_instance_valid(g) and guard < 4000:
		guard += 1
		if not shot_mid and g.state().shown >= 4:
			shot_mid = true
			Engine.time_scale = 1.0
			await _frames(30)
			await _snap("pallot")
			Engine.time_scale = 3.0
		if g.state().shown >= 10 and g._end_t >= 0.0 and g._t - g._end_t > 1.0:
			Engine.time_scale = 1.0
			await _snap("tulos")
			Engine.time_scale = 3.0
			while is_instance_valid(g):
				await get_tree().process_frame
			break
		await get_tree().process_frame
	Engine.time_scale = 1.0
	await _frames(2)
	await _snap("jalkeen")
	print("LO arvonnan jälkeen: rahaa %.2f -> %.2f, rivi %s, viesti '%s'" % [m1, main.money, main.lotto_rivi, main._msg.text])
	_ok(main._lotto_draw == null and not si.busy and si.walker.visible, "takaisin baariin")
	_ok(absf(main.money - m1 - Arvonta.PRIZES[5]) < 0.01 and main._msg.text.contains("5 oikein"), "5 oikein ja voitto")
	_ok(main.lotto_rivi.is_empty() and main.lotto_day == -1, "kuponki käytetty")

	# --- Katsomatta jäänyt kuponki: tarkistus Veikkaus-pisteellä.
	main.lotto_rivi = [1, 2, 3, 4, 5, 6, 7]
	main.lotto_day = main.day
	main.clock_min = 23.0 * 60.0
	_ok(main._lotto_due() and main._lotto_note().contains("Tarkista"), "vanha kuponki tarkistettavana")
	main._enter_vaala_shop()
	await _frames(10)
	main.interior.walker.position = Shop.LOTTO_SPOT
	await _frames(6)
	print("LO tarkistus: vihje '%s'" % main.interior.hint)
	_ok(main.interior.hint.contains("Tarkista"), "tarkistusvihje")
	main._on_lotto_requested()
	await _frames(4)
	_ok(main.lotto_rivi.is_empty() and main._msg.text.contains("oikein") and main._lotto_kup == null, "kuponki tarkistettu ('%s')" % main._msg.text)
	# Voittoluokat.
	var nn: Array = Arvonta.draw_numbers(5)
	_ok(Arvonta.evaluate(nn.slice(0, 7), nn)[2] == Arvonta.PRIZES[7], "7 oikein")
	_ok(Arvonta.evaluate(nn.slice(0, 6) + [nn[7]], nn)[2] == Arvonta.PRIZES[61], "6+1")
	_ok(Arvonta.evaluate(nn.slice(0, 3) + nn.slice(7, 10) + [0], nn)[2] == 0.0, "3 oikein ei voittoa")
	_ok(Arvonta.draw_numbers(5) == nn and Arvonta.draw_numbers(12) != nn, "arvonta sama samana päivänä, eri viikolla eri")
	print("LO valmis, vikoja %d" % vikoja)
