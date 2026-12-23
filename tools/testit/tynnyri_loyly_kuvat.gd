extends Node3D
## Laavun löylykisan (tynnyri_loyly_game.gd) kuvat ja läpimenot ilman peliä: pelin kamera, istujat läheltä, kauha kiukaan yllä,
## pako ja tulos. Läpimenot (Asento.solids) kaikille neljälle levossa ja heiton huipulla.
## Ajo: tools/testit/aja.sh tscn tools/testit/tynnyri_loyly_kuvat.tscn

const Peli := preload("res://scripts/tynnyri_loyly_game.gd")
const Looks := preload("res://scripts/looks.gd")
const Porukka := preload("res://scripts/rikos/porukka.gd")
const Asento := preload("res://tools/testit/asento.gd")

var out := "user://tynnyri_loyly_kuvat"
var vika := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var anchor := Node3D.new()
	add_child(anchor)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	var g := Peli.new()
	g.anchor = anchor
	g.sun = sun
	g.people = Porukka.kisaajat()
	g.lines = Porukka.LOYLY
	add_child(g)
	for k in 12:
		await get_tree().process_frame
	await _kuva("tk_alku")
	g._phase = "kisa"
	g._story = ""
	g._bubbles = ["", "", "", ""]
	g._ui.queue_redraw()
	g.set_process(false)
	for i in 4:
		var c: Node3D = g._chars[i]
		print("ISTUJA %s" % g.people[i].name)
		vika += Asento.solids(c, g._room)
	var keep: Transform3D = g._cam_base
	var fov: float = g._cam.fov
	g.test_closeup()
	await _kuva("tk_lahi")
	g.test_closeup2()
	for k in 5:
		g._place_ladle(0.0)
		await get_tree().process_frame
	print("ISTUJA Kalle heittää, kuppi %s (kiukaan kivet %s)" % [g._room.to_local(g._ladle_cup.global_position).snapped(Vector3.ONE * 0.01), g.Cutscene.TYN_KIUAS])
	vika += Asento.solids(g._chars[3], g._room)
	await _kuva("tk_kauha")
	print("KAUHA rako piippuun %.3f m" % g._ladle_min_gap)
	# Ylhäältä ja päädystä ilman kuorta.
	(g._room.get_node("Tynnyrihuone/Kuori") as Node3D).visible = false
	var c0: Vector3 = g._room.global_position + Vector3(-0.1, 1.2, -0.65)
	g._cam.fov = 45.0
	for v: Array in [["yla", Vector3(0.05, 3.2, 0.01)], ["paaty", Vector3(0.05, 0.4, 3.4)], ["etu", Vector3(3.4, 0.5, 0.0)], ["kiuas", Vector3(1.6, 0.7, -2.6)]]:
		g._cam.look_at_from_position(c0 + v[1], c0, Vector3.UP if v[0] != "yla" else Vector3.FORWARD)
		await _kuva("tk_" + str(v[0]))
	(g._room.get_node("Tynnyrihuone/Kuori") as Node3D).visible = true
	g._cam.fov = fov
	g._cam_base = keep
	g._cam.transform = keep
	g._throw_anim = 9.0
	g.set_process(true)
	g._sitters[1].pain = 1.6
	for k in 12:
		await get_tree().process_frame
	await _kuva("tk_pako")
	g._sitters[0].pain = 1.6
	for k in 40:
		await get_tree().process_frame
	await _kuva("tk_tulos")
	if not g.paasi() or g._order[0] != 1:
		vika += 1
		print("TESTI VIKA toinen lähtijä pääsee porukkaan (järjestys %s)" % [g._order])
	print("TESTI valmis" if vika == 0 else "TESTI VIKA tynnyrin löylykisa: %d vikaa" % vika)
	get_tree().quit()


func _kuva(nimi: String) -> void:
	for k in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(nimi + ".png"))
	print("kuva ", nimi)
