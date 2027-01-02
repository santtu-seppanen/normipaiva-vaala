extends Node3D
## Kuvaa päiväkirjan etusivun kuvat (tilanne_sivu.gd) pelin omista hahmoista: Santtu mökin seinää vasten, Helena järven
## rannalla ja Roivainen lehtikuvana (harmaa rasteri). Kuvat vierekkäin tiedostoon assets/paivakirja_kuvat.png.
## Ajo: godot --path . tools/paivakirja_kuvat.tscn (Vulkan: OpenGL-varatavalla hahmojen iho jää mustaksi).

const Looks := preload("res://scripts/looks.gd")
const B := preload("res://scripts/build.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Ratsia := preload("res://scripts/ratsia.gd")
const Cut := preload("res://scripts/cutscene.gd")
const KUVA := Vector2i(200, 220)
const LAUTA := Color(0.36, 0.2, 0.12)


func _ready() -> void:
	get_window().size = KUVA * 3
	RenderingServer.render_loop_enabled = false
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.82, 0.88)
	env.environment.ambient_light_energy = 0.55
	add_child(env)
	var aurinko := DirectionalLight3D.new()
	aurinko.rotation_degrees = Vector3(-32, 150, 0)
	aurinko.light_energy = 1.25
	aurinko.light_color = Color(1.0, 0.95, 0.86)
	aurinko.shadow_enabled = true
	add_child(aurinko)
	var cam := Camera3D.new()
	cam.fov = 17.0
	add_child(cam)
	cam.current = true
	var kaikki := Image.create(KUVA.x * 3, KUVA.y, false, Image.FORMAT_RGB8)
	for i in 3:
		var tausta := Node3D.new()
		add_child(tausta)
		var c: Node3D
		match i:
			0:
				c = Looks.make(self, Mokki.SANTTU_LOOK)
				env.environment.background_color = LAUTA
				for k in 14:
					B.mesh(tausta, B.boxm(Vector3(0.14, 3.0, 0.03)), Vector3(-1.0 + k * 0.15, 1.3, 0.6), LAUTA.darkened(0.12 * (k % 3)))
			1:
				# Raidallinen paita: kesäasun olkaimeton toppi jäisi rajauksen alle.
				var asu: Dictionary = Cut.HELENA.duplicate()
				for k: String in ["asu", "raita", "tube_y", "sleeve_x", "shorts_y", "bare_skin"]:
					asu.erase(k)
				asu.shirt = Color(0.16, 0.24, 0.45)
				c = Looks.make(self, asu)
				env.environment.background_color = Color(0.6, 0.76, 0.9)
				B.mesh(tausta, B.boxm(Vector3(30, 1.5, 0.1)), Vector3(0, 0.72, 9.0), Color(0.3, 0.5, 0.66))  # järvi
				B.mesh(tausta, B.boxm(Vector3(30, 0.22, 0.1)), Vector3(0, 1.56, 9.1), Color(0.16, 0.3, 0.2))  # vastaranta
			2:
				c = Ratsia.konstaapeli(self)
				env.environment.background_color = Color(0.62, 0.64, 0.66)
		c.play("Idle", 0.0)
		for f in 12:
			await get_tree().process_frame
		var paa: Vector3 = c.to_global(c.bone_position("Head"))
		var ilm: Node = c.get("ilmeet")
		if ilm != null and i < 2:
			ilm.aseta("hymy", 1.0, true)
		var silmat: float = paa.y + (0.1 if i == 2 else 0.07)
		cam.look_at_from_position(Vector3(paa.x + 0.1, silmat, -1.5), Vector3(paa.x, silmat, paa.z))
		for f in 20:
			await get_tree().process_frame
		RenderingServer.render_loop_enabled = true  # piirretään vain otos
		for f in 2:
			await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		RenderingServer.render_loop_enabled = false
		im.convert(Image.FORMAT_RGB8)
		im.resize(KUVA.x, KUVA.y, Image.INTERPOLATE_LANCZOS)
		for y in KUVA.y:
			for x in KUVA.x:
				im.set_pixel(x, y, _lehti(im.get_pixel(x, y), x, y) if i == 2 else _haalea(im.get_pixel(x, y)))
		kaikki.blit_rect(im, Rect2i(Vector2i.ZERO, KUVA), Vector2i(KUVA.x * i, 0))
		c.free()
		tausta.free()
	kaikki.save_png("res://assets/paivakirja_kuvat.png")
	print("PÄIVÄKIRJAN KUVAT %s" % kaikki.get_size())
	get_tree().quit()


## Valokuvan sävy: haalistuneet mustat ja lämmin valkoinen.
func _haalea(v: Color) -> Color:
	return Color(0.08 + v.r * 0.9, 0.07 + v.g * 0.87, 0.07 + v.b * 0.78)


## Lehtikuva: harmaasävy ja rasteripisteet 45 asteen kulmassa paperin sävyllä.
func _lehti(v: Color, x: int, y: int) -> Color:
	var l := clampf((v.get_luminance() - 0.12) * 1.25, 0.0, 1.0)
	var piste := 0.5 + 0.25 * (cos((x + y) * 1.5) + cos((x - y) * 1.5))
	l = clampf(l + (piste - 0.5) * 0.28, 0.0, 1.0)
	return Color(0.13, 0.125, 0.12).lerp(Color(0.87, 0.85, 0.79), l)
