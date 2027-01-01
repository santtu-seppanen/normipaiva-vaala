extends Node
## Uuden pelin ensimmäiset ruudut (main.gd _ready, _peite_alkuun): oikea alku valikon "Aloita peli" -valinnasta eteenpäin,
## alkuvideo ohitetaan. Ensimmäisessä näkyvässä ruudussa kameran pitää olla pelaajan takana maan päällä, kellon 19.00 ja hahmon
## seistä, eikä kuva saa olla yksivärinen (ennen kamera oli 8,5 km maan alla ja ruutu harmaa, kunnes piha oli piirretty).
## Kuvat ensimmainen ja hetken_paasta. Rivit ALKU. Ajo: GODOT_AIKARAJA=900 aja.sh tscn tools/testit/alun_ruudut.tscn

const Ruutu := preload("res://tools/testit/ruutu.gd")
const RUUTUJA := 12

var ulos := "user://alun_ruudut"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var argit := OS.get_cmdline_user_args()
	if not argit.is_empty():
		ulos = argit[0]
	DirAccess.make_dir_recursive_absolute(ulos)
	_aja.call_deferred()


func _aja() -> void:
	var puu := get_tree()
	reparent(puu.root)
	var peli: GDScript = load("res://scripts/main.gd")
	peli.skip_menu = true
	peli.new_game_intro = true
	var m: Node = (load("res://main.tscn") as PackedScene).instantiate()
	puu.root.add_child(m)
	puu.current_scene = m
	while not is_instance_valid(m._alkuvideo):
		await puu.process_frame
	await puu.create_timer(1.0).timeout
	var e := InputEventAction.new()
	e.action = "interact"
	e.pressed = true
	Input.parse_input_event(e)
	while not m.ladattu:
		await puu.process_frame
	var n := 0
	while n < RUUTUJA:
		await RenderingServer.frame_post_draw
		if is_instance_valid(m._alkuvideo) or _peitto(m) > 0.95:
			continue
		n += 1
		var cam := get_viewport().get_camera_3d()
		var l: Vector3 = m.mokki.to_local(cam.global_position)
		var maasta: float = l.y - m.mokki.h(l.x, l.z)
		var matka: float = cam.global_position.distance_to(m.walker_out.global_position)
		var asento: String = m.walker_out._body._current
		if n <= 2 or n == RUUTUJA:
			print("ALKU ruutu %d: kamera %.1f m maasta, %.1f m pelaajasta, kello %d, asento %s, peitto %.2f" % [n, maasta, matka, m.clock_min, asento, _peitto(m)])
		if maasta < 0.3 or matka > 9.0:
			print("TESTI VIKA alun ruutu %d: kamera %.1f m maasta ja %.1f m pelaajasta" % [n, maasta, matka])
		if int(m.clock_min) < 19 * 60 or asento != "Idle":
			print("TESTI VIKA alun ruutu %d: kello %d, asento %s" % [n, m.clock_min, asento])
		if n == 1:
			var kuva := get_viewport().get_texture().get_image()
			kuva.save_png(ulos + "/ensimmainen.png")
			if _vaihtelu(kuva) < 0.01:
				print("TESTI VIKA alun ensimmäinen ruutu on yksivärinen")
	await Ruutu.kuva(self, ulos + "/hetken_paasta.png")
	puu.quit()


## Mustan peitteen peittävyys (0 = ei peitettä).
func _peitto(m: Node) -> float:
	for taso in m.get_children():
		if taso is CanvasLayer and taso.layer == 102 and taso.get_child_count() == 1 and taso.get_child(0) is ColorRect:
			return (taso.get_child(0) as ColorRect).color.a
	return 0.0


## Kirkkauden keskihajonta ruudun keskiosassa (ei HUDia eikä tekstiä: alaosan maa ja hahmo) suhteessa keskiarvoon.
func _vaihtelu(kuva: Image) -> float:
	var a := 0.0
	var b := 0.0
	var k := 0
	for y in range(int(kuva.get_height() * 0.45), int(kuva.get_height() * 0.85), 9):
		for x in range(int(kuva.get_width() * 0.1), int(kuva.get_width() * 0.75), 9):
			var v := kuva.get_pixel(x, y).get_luminance()
			a += v
			b += v * v
			k += 1
	a /= k
	return sqrt(maxf(b / k - a * a, 0.0)) / maxf(a, 0.001)
