extends Node3D
## Mökin pihan käsityökalut (scripts/pihatyokalut.gd, V-929) ja pontikkavehkeet (scripts/pontikkavehkeet.gd) yksitellen studiossa: koko esine ja lähikuva päästä sekä osat ja kolmiot.
## Ajo: tools/testit/aja.sh tscn tools/testit/pihatyokalut_kuvat.tscn [-- --vain=kaarisaha,tonkka | --vain=pontikka]

const Tk := preload("res://scripts/pihatyokalut.gd")
const Pv := preload("res://scripts/pontikkavehkeet.gd")

## [funktio, lähikuvan kohde, lähikuvan etäisyys]
const MALLIT := [["kirves", Vector3(0.03, 0.69, 0), 0.34], ["kaarisaha", Vector3(0.05, 0.05, 0), 0.34], ["talikko", Vector3(0, 0.88, 0), 0.75], ["jakoavain", Vector3(0, 0.09, 0), 0.17],
	["tikka", Vector3(0, -0.01, 0), 0.2], ["onki", Vector3(0, 0.1, 0), 0.7], ["koho", Vector3.ZERO, 0.14], ["vesikiulu", Vector3(0, -0.2, 0), 0.55],
	["kottikarryt", Vector3(0, 0.45, -0.1), 1.5], ["puolikas", Vector3(0, 0.15, 0), 0.55], ["naula", Vector3(0, -0.02, 0), 0.12], ["polkky", Vector3(0, 0.47, 0), 0.9, [0.52, 0.22, 0.26, 1]],
	["polkky", Vector3(0, 0.5, 0), 1.0, [0.57, 0.3, 0.33, 7, 0.05, 0.45]]]
## [funktio, lähikuvan kohde, lähikuvan etäisyys, argumentit]
const PONTIKKA := [["tonkka", Vector3(0, 0.52, 0), 0.8, []], ["keitin", Vector3(0, 0.95, 0), 1.0, []], ["saavi", Vector3(0, 0.40, 0), 1.0, []], ["suppilo", Vector3(0, 0.08, 0), 0.25, []],
	["tynnyri", Vector3(0, 0.27, 0.1), 0.7, []], ["maskitynnyri", Vector3(0, 0.5, 0), 1.0, []], ["mela", Vector3(0, 0.15, 0), 0.6, []], ["sakki", Vector3(0, 0.1, 0), 0.8, []],
	["sakki_olalla", Vector3(0, -0.05, 0), 0.8, []], ["sakki_auki", Vector3(0, 0.38, 0), 0.6, []], ["havu", Vector3(0, 0, 0), 0.5, [0.8, 1]], ["tulisija", Vector3(0, 0.1, 0), 1.3, [0.9]],
	["tarakkatonkka", Vector3(0, 0.16, 0), 0.55, []], ["seivas", Vector3(0, 1.8, 0), 0.9, [2.0, 1]], ["laakakivi", Vector3(0, 0, 0), 0.4, []]]


func _ready() -> void:
	var ulos := "user://pihatyokalut"
	var vain := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.trim_prefix("--vain=")
		elif not a.begins_with("--"):
			ulos = a
	DirAccess.make_dir_recursive_absolute(ulos)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.68, 0.74)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.86, 0.96)
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var aurinko := DirectionalLight3D.new()
	aurinko.rotation_degrees = Vector3(-42, 65, 0)
	aurinko.light_energy = 1.6
	add_child(aurinko)
	var cam := Camera3D.new()
	cam.fov = 32.0
	cam.near = 0.01
	add_child(cam)
	cam.current = true
	for q: Array in MALLIT + PONTIKKA:
		var pontikka := q in PONTIKKA
		if vain != "" and not (q[0] in vain.split(",") or (pontikka and vain == "pontikka")):
			continue
		var nimi: String = "%s_%d" % [q[0], q[3][3]] if q[0] == "polkky" else q[0]
		var t0 := Time.get_ticks_usec()
		var n: Node3D = Callable(Pv if pontikka else Tk, q[0]).callv(q[3] if q.size() > 3 else [])
		var us := Time.get_ticks_usec() - t0
		add_child(n)
		var kolmioita := 0
		var laatikko := AABB()
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			kolmioita += mi.mesh.get_faces().size() / 3
			var bb := mi.transform * mi.get_aabb()
			laatikko = bb if laatikko.size == Vector3.ZERO else laatikko.merge(bb)
		print("TYOKALU %s: %d kolmiota, koko %s, %.0f ms" % [q[0], kolmioita, laatikko.size, us / 1000.0])
		var k := laatikko.get_center()
		var d := maxf(laatikko.size.y, laatikko.size.x * 0.6) * 1.0 / tan(deg_to_rad(16.0)) * 0.56 + 0.05
		cam.look_at_from_position(k + Vector3(0.35, 0.18, 1).normalized() * d, k)
		await _kuva(ulos.path_join("%s_koko.png" % nimi))
		cam.look_at_from_position(q[1] + Vector3(0.55, 0.35, 1).normalized() * float(q[2]), q[1])
		await _kuva(ulos.path_join("%s_lahi.png" % nimi))
		n.free()
	get_tree().quit()


func _kuva(polku: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(polku)
