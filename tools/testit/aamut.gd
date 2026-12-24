extends Node
## Aamut Kajaanissa ja juhannuskokko. Ajo: aja.sh scene aamut
## Tarkistaa: hotellin aamulappu näytetään vain Valjuksen yön jälkeen (V-640), yöllä menneistä eväistä tulee aamuviesti
## eikä tyhjistä käsistä tule (V-633), ja kuvaa juhannuskokon palavana ja sytyttämättä (V-638).

const Ruutu := preload("res://tools/testit/ruutu.gd")

var main
var vikoja := 0


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("AAMUT OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_aamut_" + suffix + ".png")
	return "user://aamut_" + suffix + ".png"


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _lapussa(t: String) -> bool:
	for c in main._note._box.get_children():
		if not c.is_queued_for_deletion() and c is Label and t in (c as Label).text:
			return true
	return false


## Näkyykö viesti t ruudulla tai jonossa.
func _viesti(t: String) -> bool:
	if t in String(main._msg.text):
		return true
	return main._msg_queue.any(func(v: Array) -> bool: return t in String(v[0]))


## Yksi aamu: lappu tyhjäksi, kutsu, ja lapun ja aamuviestien tarkistus.
func _aamu(nimi: String, hotelli: bool, evaat: bool, kutsu: Callable) -> void:
	main._note.show_note(["(tyhjä)"], "", 0.1)
	main._msg_queue.clear()
	main._show_message("", 0.0)
	main.beers = 2 if evaat else 0
	main.food.clear()
	main.saalis.clear()
	kutsu.call()
	_ok(_lapussa("Hotelli Valjus") == hotelli, "%s: hotellin lappu %s" % [nimi, "näkyy" if hotelli else "ei näy"])
	_ok(_viesti("eivät säilyneet yön yli") == evaat, "%s: eväsviesti %s" % [nimi, "näkyy" if evaat else "ei näy"])
	_ok(main.beers == 0, nimi + ": eväät nollattu")
	await _frames(20)


func _kuva(nimi: String, pos: Vector3, look: Vector3) -> void:
	var tc := Camera3D.new()
	main.add_child(tc)
	tc.global_position = pos
	tc.look_at(look, Vector3.UP)
	tc.fov = 50.0
	tc.current = true
	await _frames(60)
	await Ruutu.kuva(self, _path(nimi))
	tc.queue_free()


func run() -> void:
	await _frames(10)
	# Juhannuskokko: palavana hämärässä läheltä ja kauempaa, ja sytyttämätön pino.
	main._start_mopo()
	await _frames(10)
	main.mopo_trip.mopo.position = main.mopo_trip.vaala.siitari_park + Vector3(0, 0.5, 0)
	for i in 10:
		await get_tree().physics_frame
	main.mopo_trip.stop()
	main._on_mopo_arrived()  # Vaalan kartta käyttöön (kuten laulupaikat.gd)
	await _frames(20)
	main._on_siitari("lahde")
	await _frames(30)
	# Etäisyys sivuteillä (V-631): vähintään linnuntie Siitariin (80 %), ei pelkkä matka lähimmästä päätien pisteestä.
	var mt: Node3D = main.mopo_trip
	var sii := Vector2(mt.vaala.siitari_park.x, mt.vaala.siitari_park.z)
	for id in ["asema", "gasthaus"]:
		for d in mt.vaala.doors:
			if d.id != id:
				continue
			mt.mopo.position = (d.pos as Vector3) + (d.out as Vector3) * 2.0 + Vector3(0, 0.6, 0)
			mt.mopo.speed = 0.0
			await _frames(20)
			mt.target = "siitari"
			var suora: float = Vector2(mt.mopo.position.x, mt.mopo.position.z).distance_to(sii)
			_ok(mt.real_left() >= suora * 0.8, "%s: Siitari %.0f m (linnuntie %.0f m)" % [id, mt.real_left(), suora])
	main.mopo_trip.mopo.position = main.mopo_trip.vaala.kokko_pos + Vector3(0, 0.6, 14)
	await _frames(30)
	main._hud.visible = false
	main.clock_min = 22.5 * 60.0
	var paiva0: int = main.day
	main.day = 5  # juhannusaatto (perjantai): muuten main.gd piilottaa kokon joka ruudussa
	var va: Node3D = main.mopo_trip.vaala
	var k: Vector3 = va.to_global(va.kokko_pos)
	va.set_process(false)
	va.set_kokko(true, true)
	await _kuva("kokko", k + Vector3(7.5, 2.6, 5.0), k + Vector3(0, 1.8, 0))
	await _kuva("kokko_kauempaa", k + Vector3(-9, 3.5, 16), k + Vector3(0, 1.8, 0))
	main.clock_min = 18.0 * 60.0  # ennen sytytystä
	await _frames(5)
	await _kuva("kokko_pino", k + Vector3(5.0, 2.2, 4.0), k + Vector3(0, 1.6, 0))
	va.set_process(true)
	main.day = paiva0
	main._hud.visible = true
	main.mopo_trip.stop()
	await _frames(5)
	main._ensure_kajaani()
	main._ensure_valjus_int()
	await _frames(5)
	main._enter_kajaani()
	await _frames(20)
	await _aamu("hotelli", true, true, func() -> void: main._valjus_sleep())
	await Ruutu.kuva(self, _path("hotelli"))
	await _aamu("lehdenjako", false, false, func() -> void:
		main._minigame_prev = "in_kajaani"
		main._on_lehdenjako_finished({"tulos": "valmis", "jaettu": 8, "tilaajia": 8}))
	await Ruutu.kuva(self, _path("lehdenjako"))
	await _aamu("hotelli ilman eväitä", true, false, func() -> void: main._valjus_sleep())
	# Tervehdykset kellon mukaan (V-641).
	for v: Array in [[8, "Huomenta, huomenta!"], [13, "Päivää, päivää!"], [20, "Iltaa, iltaa!"]]:
		main.clock_min = float(v[0]) * 60.0
		var tv: String = main.kellon_mukaan("Iltaa, iltaa!")
		_ok(tv == v[1], "klo %d: %s" % [v[0], tv])
	print("AAMUT %d vikaa" % vikoja if vikoja > 0 else "AAMUT kaikki kunnossa")
