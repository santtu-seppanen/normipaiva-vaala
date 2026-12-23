extends Node3D
## Kuvaa Siitarin pitsahaasteen sankaritaulun polaroidit (siitari_interior.gd _build_pitsa_taulu) pelin omista hahmoista:
## neljä keksittyä kylän syöjää ja viimeisenä pelaaja, jonka kuva tulee seinälle voitosta. Jokainen pitelee pitsaa rinnan
## edessä. Kuvat vierekkäin tiedostoon assets/pitsa_polaroidit.png. Ajo: godot --path . tools/pitsa_polaroidit.tscn
## (Vulkan: OpenGL-varatavalla hahmojen iho jää mustaksi).

const Looks := preload("res://scripts/looks.gd")
const B := preload("res://scripts/build.gd")
const PitsaGame := preload("res://scripts/pitsa_game.gd")
const KUVA := Vector2i(216, 204)  # sama suhde kuin polaroidin kuva-alassa (0,18 x 0,17 m)

const SANKARIT := [
	{"kuka": "pitsa_rane", "model": "male", "shirt": Color(0.5, 0.12, 0.1), "pants": Color(0.2, 0.2, 0.25), "hair": "Hair_SimpleParted",
		"hair_color": Color(0.4, 0.28, 0.16), "beard": true, "parta": "mursu", "height": 1.82, "belly": 0.8, "bulk": 0.4},
	{"kuka": "pitsa_2", "model": "male", "shirt": Color(0.2, 0.36, 0.24), "pants": Color(0.2, 0.2, 0.25), "hair": "Hair_Buzzed",
		"hair_color": Color(0.75, 0.74, 0.7), "height": 1.76, "belly": 0.6, "skin": Color(1.0, 0.86, 0.8)},
	{"kuka": "pitsa_3", "model": "female", "shirt": Color(0.3, 0.4, 0.7), "pants": Color(0.2, 0.2, 0.25), "hair": "Hair_Long",
		"hair_color": Color(0.5, 0.2, 0.1), "height": 1.68},
	{"kuka": "pitsa_4", "model": "male", "shirt": Color(0.85, 0.75, 0.3), "pants": Color(0.2, 0.2, 0.25), "hair": "Hair_Long",
		"hair_color": Color(0.16, 0.11, 0.08), "beard": true, "parta": "taysi", "height": 1.85, "bulk": 0.5},
]


func _ready() -> void:
	get_window().size = KUVA * 3
	RenderingServer.render_loop_enabled = false
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.2, 0.12, 0.07)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.6, 0.5)
	env.environment.ambient_light_energy = 0.5
	add_child(env)
	# Salamavalo kameran vierestä ja paneeliseinä takana, kuten baarin seinällä otetussa pikakuvassa.
	var salama := SpotLight3D.new()
	salama.position = Vector3(0.12, 1.75, -1.5)
	salama.rotation_degrees = Vector3(-4, 180, 0)
	salama.spot_angle = 50.0
	salama.light_energy = 1.6
	salama.shadow_enabled = true
	add_child(salama)
	for i in 14:
		B.mesh(self, B.boxm(Vector3(0.14, 2.6, 0.03)), Vector3(-1.0 + i * 0.15, 1.3, 0.42), Color(0.42, 0.26, 0.15).darkened(0.12 * (i % 3)))
	var cam := Camera3D.new()
	cam.fov = 34.0
	add_child(cam)
	cam.current = true
	var kaikki := Image.create(KUVA.x * 5, KUVA.y, false, Image.FORMAT_RGB8)
	var asut: Array = SANKARIT.duplicate()
	asut.append(Looks.player())
	for i in asut.size():
		var c: Node3D = Looks.make(self, asut[i])
		c.play("Idle", 0.0)
		for f in 10:
			await get_tree().process_frame
		var paa: Vector3 = c.to_global(c.bone_position("Head"))
		var pitsa := _pitsa(8 - i % 3)
		pitsa.position = Vector3(0.02, paa.y - 0.42, -0.36)
		pitsa.basis = Basis(Vector3.RIGHT, deg_to_rad(-62.0)) * Basis(Vector3.UP, 0.7 * i)  # kiekko pyörii omassa tasossaan
		# Kädet alustan reunoilla.
		for lr: String in ["_l", "_r"]:
			var sx := -1.0 if lr == "_l" else 1.0
			var p := pitsa.position + Vector3(0.24 * sx, -0.02, 0.05)
			c.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, p, p + Vector3(0.4 * sx, -0.4, 0.2))
		var ilm: Node = c.get("ilmeet")
		if ilm != null:
			ilm.aseta(["hymy", "nauru", "hymy", "nauru", "hymy"][i], 1.0, true)
		cam.look_at_from_position(Vector3(0.05, paa.y - 0.02, -1.45), Vector3(0, paa.y - 0.13, 0))
		for f in 20:
			await get_tree().process_frame
		RenderingServer.render_loop_enabled = true  # piirretään vain otos
		for f in 2:
			await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		RenderingServer.render_loop_enabled = false
		im.convert(Image.FORMAT_RGB8)
		im.resize(KUVA.x, KUVA.y, Image.INTERPOLATE_LANCZOS)
		# Polaroidin sävy: haalistuneet mustat ja lämmin valkoinen.
		for y in KUVA.y:
			for x in KUVA.x:
				var v := im.get_pixel(x, y)
				im.set_pixel(x, y, Color(0.09 + v.r * 0.9, 0.075 + v.g * 0.84, 0.07 + v.b * 0.72))
		kaikki.blit_rect(im, Rect2i(Vector2i.ZERO, KUVA), Vector2i(KUVA.x * i, 0))
		c.free()
		pitsa.free()
	kaikki.save_png("res://assets/pitsa_polaroidit.png")
	print("POLAROIDIT %s" % kaikki.get_size())
	get_tree().quit()


func _pitsa(siivuja: int) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	B.mesh(n, B.cyl(0.245, 0.237, 0.008, 40), Vector3(0, -0.006, 0), Color(0.8, 0.81, 0.84))
	var mat := B.vcol_srgb_mat().duplicate() as StandardMaterial3D
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for s in siivuja:
		for k in 3:
			var m := MeshInstance3D.new()
			m.mesh = PitsaGame._piece_mesh(TAU * s / 8.0, TAU * (s + 1) / 8.0, PitsaGame.RINGS[k], PitsaGame.RINGS[k + 1], k == 2)
			m.material_override = mat
			n.add_child(m)
		for r: float in [0.09, 0.16]:
			var a := TAU * (s + 0.35 + r) / 8.0
			B.mesh(n, B.cyl(0.02, 0.02, 0.004, 14), Vector3(cos(a) * r, 0.0145, sin(a) * r), Color(0.68, 0.12, 0.1))
	return n
