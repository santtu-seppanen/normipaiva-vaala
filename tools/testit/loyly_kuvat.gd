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
	# Sukuelimet lauteen päällä, eivät sen läpi (Asento.sukuelimet: ei istuimen sietorajaa).
	var AsentoS = load("res://tools/testit/asento.gd")
	for ch: Node3D in g._chars:
		var su: float = AsentoS.sukuelimet(ch, self)
		if su > 0.005:
			vika += 1
			print("TESTI VIKA sukuelimet lauteen sisällä %.3f m (%s)" % [su, ch.name])
	var cam: Camera3D = g._cam
	var keep := cam.global_transform
	# Haaran lähikuvat (SUKU_LAHI=1): edestä ja sivulta, tavallinen ja sukuelimet magentana läpi kaiken (no_depth_test).
	if OS.get_environment("SUKU_LAHI") != "":
		for ch: Node3D in g._chars:
			var gm := (ch.skeleton as Skeleton3D).get_node_or_null("Genitals") as MeshInstance3D
			if gm == null or not gm.is_visible_in_tree():
				continue
			var pel: Vector3 = ch.to_global(ch.bone_position("pelvis"))
			var fw: Vector3 = -ch.global_basis.z  # hahmon kasvojen suunta (-Z, kuten Asento.seat_report)
			var side: Vector3 = fw.cross(Vector3.UP).normalized()
			for v in [["etu", fw * 0.75 + Vector3(0, 0.12, 0)], ["sivu", side * 0.7 + fw * 0.15 + Vector3(0, 0.05, 0)], ["yla", fw * 0.35 + Vector3(0, 0.6, 0)]]:
				cam.look_at_from_position(pel + (v[1] as Vector3), pel + fw * 0.08 + Vector3(0, -0.08, 0), Vector3.UP)
				cam.fov = 40.0
				await _kuva("haara_%s_%s" % [ch.name.validate_node_name(), v[0]])
				var mm := StandardMaterial3D.new()
				mm.albedo_color = Color(1, 0, 1)
				mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mm.no_depth_test = true
				var vanha := gm.material_override
				gm.material_override = mm
				await _kuva("haara_%s_%s_magenta" % [ch.name.validate_node_name(), v[0]])
				gm.material_override = vanha
			break
		cam.fov = 58.0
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
