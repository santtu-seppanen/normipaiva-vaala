extends Node
## Paapelin pihan pinnat pelissä (V-651): soratie ja piha matalassa auringossa klo 19, nurmikko leikattuna ja leikkaamatta sekä
## savusauna ulkoa tuli pesässä yöllä ja päivällä. Ajo: aja.sh scene pihapinta_kuvat --nopea.

const Ruutu := preload("res://tools/testit/ruutu.gd")

var main
var shot_dir := ""
var _cam: Camera3D


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	main.mokki.ensure_built()
	main._ensure_mokki_lawn()
	main.walker_out.controls_enabled = false
	main.walker_out.visible = false
	_cam = Camera3D.new()
	_cam.fov = 60.0
	main.add_child(_cam)
	_cam.current = true
	var l: Node3D = main.mokki_lawn
	var r: Rect2 = l.rect
	# Nurmikosta toinen puolisko ajetaan.
	var y: float = r.position.y
	while y < r.end.y:
		var x: float = r.position.x + r.size.x * 0.5
		while x < r.end.x:
			l.cut(l.to_world(Vector2(x, y)), 0.35)
			x += 0.3
		y += 0.3
	l._refresh()
	var c2: Vector2 = l.to_world(r.get_center())
	var c := Vector3(c2.x, 0, c2.y)
	c.y = l.mower.global_position.y
	var sauna: Vector3 = main.mokki.to_global(main.mokki.SAUNA_C)
	sauna.y = main.mokki.to_global(Vector3(main.mokki.SAUNA_C.x, main.mokki.sauna_y if "sauna_y" in main.mokki else 0.0, main.mokki.SAUNA_C.z)).y
	for h: float in [13.0, 19.0, 21.5]:
		main.clock_min = h * 60.0
		for i in 20:
			await get_tree().process_frame
			main.clock_min = h * 60.0
		var t := "%d" % int(h)
		await _kuva("nurmi_" + t, c + Vector3(-7.0, 3.2, 5.0), c)
		await _kuva("nurmi_lahi_" + t, c + Vector3(-1.5, 1.6, 2.2), c)
	# Savusauna ja savustin: tuli pesässä, savu kehittynyt (hiukkasten elinikä 4 s).
	main.mokki.rappana_auki = true
	main.mokki.set_sauna_fire(true)
	main.mokki.set_smoker(85.0)
	var savustin: Vector3 = main.mokki.savustin.global_position
	await get_tree().create_timer(5.0).timeout
	for h: float in [13.0, 23.5]:
		main.clock_min = h * 60.0
		for i in 20:
			await get_tree().process_frame
			main.clock_min = h * 60.0
		for s: Array in [["a", Vector3(6, 2.2, 6)], ["b", Vector3(-6, 2.2, 6)], ["c", Vector3(-6, 2.2, -6)], ["d", Vector3(6, 2.2, -6)]]:
			main.mokki.set_smoker(85.0)
			await _kuva("sauna_%d_%s" % [int(h), s[0]], sauna + s[1], sauna + Vector3(0, 1.0, 0))
		await _kuva("savustin_%d" % int(h), savustin + Vector3(0.5, 1.6, -3.4), savustin + Vector3(0, 1.5, 0))
	print("TESTI OK pihapinta: kuvat otettu")


func _kuva(nimi: String, mista: Vector3, mihin: Vector3) -> void:
	_cam.look_at_from_position(mista, mihin)
	for i in 4:
		await get_tree().process_frame
	if shot_dir != "":
		await Ruutu.kuva(self, shot_dir.path_join(nimi + ".png"))
