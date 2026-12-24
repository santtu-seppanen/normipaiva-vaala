extends Node
## Sade mökillä (V-634): kuvat kuistin alta, savusaunan sisältä ja pihalta; katon alla ei sada, ja sisätilassa sade on piilossa.
## Ajo: aja.sh scene sade

const Ruutu := preload("res://tools/testit/ruutu.gd")

var main


func _kuva(nimi: String, p: Vector3, q: Vector3) -> void:
	var c := Camera3D.new()
	main.add_child(c)
	c.fov = 65.0
	c.global_position = p
	c.look_at(q, Vector3.UP)
	c.current = true
	for i in 130:  # vanhat pisarat pois ja uusi pilvi kameran ylle
		await get_tree().process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			await Ruutu.kuva(self, a.substr(7).replace(".png", "_%s.png" % nimi))
	c.queue_free()


func run() -> void:
	main._note.visible = false
	main.clock_min = 13.0 * 60.0
	var m: Node3D = main.mokki
	m.ensure_built()
	m.finish_farm()
	m.kaisua.rain_force = 1.0
	m.kaisua.rain_amount = 1.0
	for i in 10:
		await get_tree().process_frame
	var k: Vector3 = m.porch_pos(-0.9)
	await _kuva("kuisti", k + Vector3(0, 1.5, 0), k + m.global_basis * Vector3(3.0, 0.9, 3.0))
	var s: Transform3D = m.sauna_frame()
	await _kuva("sauna", s * Vector3(0.6, 1.5, -1.0), s * Vector3(-0.4, 0.9, 1.6))
	await _kuva("piha", m.porch_pos(9.0) + Vector3(0, 2.0, 0), m.porch_pos(0.0) + Vector3(0, 1.0, 0))
	main._enter_mokki()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	print(("SADE OK " if not m.kaisua._rain.visible else "TESTI VIKA ") + "sade piilossa heti sisällä")
