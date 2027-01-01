extends Node
## Vili pontikkapannulla ja Roivaisen harhautus (rikos/vilin_pannu.gd). Ajo: aja.sh scene vilin_pannu
## Tarkistaa: Vili paikalla iltapäivällä mutta ei aamulla eikä haku päällä, kauppa rahalla, ruoalla, marjoilla ja kaljalla, päiväraja,
## harhautus (Roivainen seuraa ja eksyy, pullo palkkioksi), Roivainen löytää pannun, ja pelin omat merkinnät pysyvät ennallaan.

const Ruutu := preload("res://tools/testit/ruutu.gd")

var main
var vikoja := 0
var o


func _ok(cond: bool, t: String) -> void:
	print(("PANNU OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _kuva(suffix: String, pos = null, look := Vector3.ZERO) -> void:
	var tc: Camera3D = null
	if pos != null:
		tc = Camera3D.new()
		main.add_child(tc)
		tc.fov = 55.0
		tc.look_at_from_position(pos, look)
		tc.current = true
	await _frames(20)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			await Ruutu.kuva(self, a.substr(7).replace(".png", "_pannu_%s.png" % suffix))
	if tc != null:
		tc.queue_free()
		main.walker_out.activate_camera()


func _kohta(p: Vector3) -> void:
	var M: GDScript = main.mokki.get_script()
	var l: Vector3 = main.mokki.to_local(p)
	main.walker_out.global_position = main.mokki.to_global(Vector3(l.x, M.h(l.x, l.z) + 0.1, l.z))
	main.walker_out.velocity = Vector3.ZERO


func run() -> void:
	main._note.visible = false
	main.mokki.ensure_built()
	main._ensure_mopo_trip()
	await _frames(20)
	o = main.rikos_osa("vilin_pannu")
	var k: Vector3 = main.kalle.global_position
	main.quests.tarina.aseta("kuumuus", 0.0)
	# Kaukana klo 10: ei Viliä; klo 16: paikalla.
	main.clock_min = 10.0 * 60.0
	_kohta(main.mokki.porch_pos(3.0))
	await _frames(10)
	_ok(not o.paikalla(), "aamulla Vili ei ole pannulla")
	main.clock_min = 16.0 * 60.0
	await _frames(30)
	_ok(o.paikalla(), "klo 16 Vili keittää")
	if not o.paikalla():
		return
	var firsts: int = main.tilat.firsts.size()
	var luott: float = main.quests.tarina.arvo("luottamus")
	var kallen: int = main._kalle_sold
	_kohta(o._mies.global_position + (o._mies.global_basis.z) * 1.4)  # Vilin selän taakse: sivulla ovat tuli ja Kallen pölkky
	await _frames(30)
	_ok("Vili" in main._talk_prompt_nimi() if main.has_method("_talk_prompt_nimi") else main._hint.text == " ", "puhevihje")
	var kc: Vector3 = k + (main.mokki.global_position - k).normalized() * -4.2 + Vector3(0, 2.0, 0)
	await _kuva("paikka", o._mies.global_position + Vector3(3.2, 1.9, -3.4), k + Vector3(0.3, 0.7, -0.5))
	# Kauppa.
	seed(5)
	main.money = 40.0
	main.pontikka = 0
	main.food = {"savukala": 1}
	main.bucket = {"mustikka": 2}
	main.beers = 2
	main._talk_open("vili_pannu", o._mies)
	await _frames(60)
	var kohti: Vector3 = (main.walker_out.global_position - o._mies.global_position) * Vector3(1, 0, 1)
	_ok(o._tyo == null and main.kalle.mela.visible and (-o._mies.global_basis.z).dot(kohti.normalized()) > 0.95, "puhuessa Vili kääntyy pelaajaan ja mela jää tynnyriin")
	await _kuva("puhe")
	var ids: Array = main._talk_options().map(func(q: Dictionary) -> String: return q.id)
	_ok("vp_raha" in ids and "vp_ruoka" in ids and "vp_marja" in ids and "vp_kalja" in ids and "vp_palvelus" in ids, "maksutavat %s" % [ids])
	o._roiva_paiva = main.day  # ei yllätystä kaupan aikana
	o.choose("vp_ruoka")
	_ok(main.pontikka == 1 and not main.food.has("savukala"), "savukala vaihtui pulloon")
	o.choose("vp_raha")
	_ok(main.pontikka == 2 and is_equal_approx(main.money, 25.0), "raha vaihtui pulloon (%.2f)" % main.money)
	o.choose("vp_marja")
	o.choose("vp_kalja")
	_ok(main.pontikka == 2 and main.beers == 2 and main.bucket.get("mustikka", 0) == 2, "päiväraja: marjat ja kaljat jäivät")
	o._annettu = 0
	o.choose("vp_marja")
	o.choose("vp_kalja")
	_ok(main.pontikka == 4 and main.beers == 0 and main.bucket.is_empty(), "marjat ja kaljat käyvät maksuksi")
	# Harhautus: palvelus, Roivainen kävelee kohti pannua, pelaaja vie kauas ja juoksee karkuun.
	o._roiva_paiva = -1
	main.pontikka = 0
	o.choose("vp_palvelus")
	await _frames(20)
	var r: Node3D = o.roivainen()
	_ok(r != null and r.vaihe == "haku", "Roivainen metsässä")
	if r == null:
		return
	var d0 := r.global_position.distance_to(k)
	Engine.time_scale = 4.0
	for i in 120:
		await get_tree().physics_frame
	var d1 := r.global_position.distance_to(k)
	print("PANNU Roivainen %.0f m -> %.0f m" % [d0, d1])
	_ok(d1 < d0 - 3.0, "Roivainen lähestyy pannua")
	Engine.time_scale = 1.0
	var pois := (r.global_position - k)
	pois.y = 0.0
	pois = pois.normalized()
	_kohta(r.global_position + pois * 9.0)
	main.walker_out.look_at(Vector3(r.global_position.x, main.walker_out.global_position.y, r.global_position.z), Vector3.UP)
	await _frames(20)
	_ok("Huutele" in main._hint.text, "vihje: %s" % main._hint.text)
	var rv: Vector3 = r.global_position
	await _kuva("roivainen", rv - r.global_basis.z * 3.6 + r.global_basis.x * 1.4 + Vector3(0, 1.7, 0), rv + Vector3(0, 1.0, 0))
	r.houkuta()
	Engine.time_scale = 4.0
	var t0 := Time.get_ticks_msec()
	while is_instance_valid(r) and Vector2(r.global_position.x - k.x, r.global_position.z - k.z).length() < 78.0 and Time.get_ticks_msec() - t0 < 40000:
		var suunta: Vector3 = main.walker_out.global_position - r.global_position
		suunta.y = 0.0
		if suunta.length() < 9.0:  # pelaaja pysyy edellä
			_kohta(main.walker_out.global_position + pois * 1.0)
		await get_tree().physics_frame
	print("PANNU Roivainen johdatettu %.0f m päähän, vaihe %s, matkaa pelaajaan %.0f m, vihje '%s'" % [r.global_position.distance_to(k), r.vaihe,
		main.walker_out.global_position.distance_to(r.global_position), main._hint.text])
	_kohta(r.global_position + pois * 30.0)
	for i in 700:
		await get_tree().physics_frame
		if o.velka_pullo:
			break
	Engine.time_scale = 1.0
	_ok(o.velka_pullo, "Roivainen eksyi (vaihe %s)" % (r.vaihe if is_instance_valid(r) else "poissa"))
	o._poista()
	var tervehdys: String = o.hello("vili_pannu")
	_ok(main.pontikka == 1 and "Ota pullo" in tervehdys, "palkkiopullo")
	# Roivainen pääsee pannulle: Vili pois loppupäivän, Kalle piilossa.
	o._roivainen_tulee("testi")
	await _frames(5)
	r = o.roivainen()
	_kohta(main.mokki.porch_pos(3.0))
	r.global_position = k + pois * 9.0
	Engine.time_scale = 4.0
	for i in 300:
		await get_tree().physics_frame
		if o.haku_paiva == main.day:
			break
	Engine.time_scale = 1.0
	await _frames(5)
	_ok(o.haku_paiva == main.day and not o.paikalla() and main.kalle.hiding, "pannu löytyi: Vili ja Kalle poissa")
	o._poista()
	# Haku päällä kuumuudesta.
	main.kalle.set_hiding(false)
	o.haku_paiva = -1
	main.quests.tarina.aseta("kuumuus", 60.0)
	_ok(not o.keittaa(), "kuumuus 60: ei keitetä")
	main.quests.tarina.aseta("kuumuus", 0.0)
	_ok(o.keittaa(), "kuumuus 0: keitetään taas")
	# Pelin omat merkinnät ennallaan.
	_ok(main.tilat.firsts.size() == firsts and is_equal_approx(main.quests.tarina.arvo("luottamus"), luott) and main._kalle_sold == kallen,
		"tehtävien merkinnät, luottamus ja Kallen myynti ennallaan")
	print("PANNU %s" % ("%d vikaa" % vikoja if vikoja > 0 else "kaikki kunnossa"))
