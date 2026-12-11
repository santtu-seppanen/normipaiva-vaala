extends Node3D
## Löylykisan (loyly_game.gd) kuvat: kaikki alasti kuten saunassa kuuluu (pelaaja, Tero, Timo ja Katja), istuinpyyhkeet
## lauteilla. Kuvat loyly_alku.png (pelin kamera), loyly_lahi.png (istujat ja pyyhkeet lähempää) ja loyly_pako.png
## (Tero paennut: pyyhe jäi lauteelle). Tulostaa näkyvät verkot (ASU-rivit): vika, jos housut, paita tai kengät näkyvät.
## Ajo: tools/testit/aja.sh tscn tools/testit/loyly_kuvat.tscn

const LoylyGame := preload("res://scripts/loyly_game.gd")
const Rasva := preload("res://scripts/rasvanappi_game.gd")

var out := "user://loyly_kuvat"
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
	var g := LoylyGame.new()
	g.anchor = anchor
	g.sun = sun
	g.people = [{"id": "pelaaja", "name": "Sinä", "look": preload("res://scripts/looks.gd").player()},
		{"id": "tero", "name": "Tero", "look": Rasva.real_look("tero")},
		{"id": "timo", "name": "Timo", "look": Rasva.real_look("timo")},
		{"id": "katja", "name": "Katja", "look": Rasva.real_look("katja")}]
	add_child(g)
	for k in 8:
		await get_tree().process_frame
	g.set_process(false)  # kisa ei etene kuvien aikana
	for ch: Node3D in g._chars:
		var naky := []
		for mi in ch.skeleton.find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).is_visible_in_tree():
				naky.append(String(mi.name))
		print("ASU %s: %s" % [ch.name, naky])
		for nm: String in naky:
			if nm.begins_with("Pants_") or nm.begins_with("Shirt_") or nm.begins_with("shoes"):
				vika += 1
				print("TESTI VIKA saunassa %s" % nm)
	await _kuva("loyly_alku")
	var cam: Camera3D = g._cam
	var keep := cam.global_transform
	var c: Vector3 = g._room.global_position + Vector3(1.4, 0.95, 0.3)
	cam.look_at_from_position(c + Vector3(0.0, 0.35, 1.9), c, Vector3.UP)
	await _kuva("loyly_lahi")
	cam.global_transform = keep
	g._flee(1)
	for k in 30:
		await get_tree().process_frame
	await _kuva("loyly_pako")
	print("TESTI valmis" if vika == 0 else "TESTI VIKA löylykisan asussa %d vikaa" % vika)
	get_tree().quit()


func _kuva(nimi: String) -> void:
	for k in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(nimi + ".png"))
	print("kuva ", nimi)
