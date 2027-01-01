extends Node
## Kännissä sammuminen ja yön raja odottavat pelin loppuun, kun peli on huoneen lapsi eikä tila vaihdu "minigame":ksi (V-995):
## Siitarin pitsahaaste ja lottoarvonta, ATK-kurssi, filmin liimaus sekä huussi. Ennen pelaaja siirtyi ulos ja peli jäi päälle huoneeseen.
## Ajo: aja.sh scene sammuminen_peleissa --nopea (-- --sp=huussi | siitari | kajaani: vain yksi paikka). Rivit SP, viat TESTI VIKA.

const DayStats := preload("res://scripts/day_stats.gd")

var main
var vikoja := 0


func _ok(c: bool, t: String) -> void:
	print(("SP OK " if c else "TESTI VIKA ") + t)
	if not c:
		vikoja += 1


func _ruudut(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _peli(nimi: String, aloita: Callable, hae: Callable, lopeta: Callable) -> void:
	aloita.call()
	await _ruudut(6)
	var g: Node = hae.call()
	if g == null or not is_instance_valid(g):
		_ok(false, "%s: peli ei alkanut (tila %s, viesti '%s')" % [nimi, main.state, main._msg.text])
		return
	var tila: String = main.state
	main.tilat.yli = DayStats.YLI_PASS_OUT + 0.1
	await _ruudut(30)
	_ok(is_instance_valid(g) and main.state == tila and main._drunk_out_t < 0.0, "%s: ylihumalassa peli jatkuu (tila %s -> %s, sammuu %s)" % [nimi, tila, main.state, main._drunk_out_t >= 0.0])
	if is_instance_valid(g):
		lopeta.call(g)
		if is_instance_valid(g):
			g.queue_free()
	var n := 0
	while main._drunk_out_t < 0.0 and n < 120:
		await get_tree().process_frame
		n += 1
	_ok(main._drunk_out_t >= 0.0, "%s: sammutaan pelin jälkeen (%d ruutua)" % [nimi, n])
	main.tilat.yli = 0.0
	main._drunk_out_t = -1.0
	main._active_walker().controls_enabled = true
	main.walker_out.controls_enabled = true
	await _ruudut(3)


func run() -> void:
	main.money = 100.0
	var vain := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sp="):
			vain = a.trim_prefix("--sp=")
	if vain in ["", "huussi"]:
		await _huussi()
	if vain in ["", "siitari"]:
		await _siitari()
	if vain in ["", "kajaani"]:
		await _kajaani()
	print("SP valmis, vikoja %d" % vikoja)


func _huussi() -> void:
	# Huussi: tila pysyy "ulkona".
	main.mokki.ensure_built()  # testikohtaus ei rakenna pihaa itse
	main._wc_where = "huussi"
	await _peli("huussi", func() -> void: main._start_wc("ykkonen"), func() -> Node: return main._wc_game,
		func(g: Node) -> void: g.finished.emit("ykkonen", {"done": false, "accuracy": 0.0}))


func _siitari() -> void:
	# Siitari: lauantai, lottoarvonnan aika.
	main.day = 1
	while main._weekday() != 5:
		main.day += 1
	main.clock_min = 20.0 * 60.0 + 46.0
	main._start_mopo()
	main.mopo_trip.mopo.position = main.mopo_trip.vaala.siitari_park + Vector3(0, 0.5, 0)
	for i in 10:
		await get_tree().physics_frame
	main.mopo_trip.stop()
	main._on_mopo_arrived()
	await _ruudut(10)
	await _peli("pitsahaaste", main._pitsa_start, func() -> Node: return main._pitsa,
		func(g: Node) -> void: g.finished.emit({"siivut": 1.0}))
	main.clock_min = 20.0 * 60.0 + 46.0
	await _peli("lottoarvonta", main._siitari_tv, func() -> Node: return main._lotto_draw,
		func(g: Node) -> void: g.finished.emit({"watched": false}))


func _kajaani() -> void:
	# Kajaani: ATK-kurssi kirjastossa ja filmin liimaus.
	main.clock_min = 11.0 * 60.0
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main._enter_kajaani()
	await _ruudut(20)
	main._enter_kirjasto()
	await _ruudut(20)
	await _peli("ATK-kurssi", main._start_atk, func() -> Node: return main._atk_game,
		func(_g: Node) -> void: main._atk_result(0.0, {"quit": true}))
	main._on_kirjasto_exited("")
	await _ruudut(10)
	main.clock_min = 19.0 * 60.0
	main._enter_kino()
	await _ruudut(20)
	await _peli("filmin liimaus", main._start_kino_liimaus, func() -> Node: return main._kino_game,
		func(_g: Node) -> void: main._kino_liimaus_result(false, {"misses": 0}))
