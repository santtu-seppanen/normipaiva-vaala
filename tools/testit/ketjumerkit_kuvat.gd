extends Node3D
## Oikeiden ketjujen merkit (scripts/ketjumerkit.gd) suurina vierekkäin: tools/testit/ketjumerkit_kuvat.tscn. Kuva merkit.png annettuun kansioon.

const Ketjumerkit := preload("res://scripts/ketjumerkit.gd")
const Kyltit := preload("res://scripts/kyltit.gd")

const RIVIT := [["s-market"], ["anttila"], ["k-rauta"], ["enso", "tapiola_vaaka"], ["alko", "veikkaus_vaaka"], ["op", "tapiola", "ray", "apila"], ["anttila_a", "veikkaus", "k"], ["vr"]]


func _ready() -> void:
	get_window().size = Vector2i(1500, 1750)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.55, 0.57, 0.6)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	we.environment.ambient_light_energy = 0.75
	add_child(we)
	var au := DirectionalLight3D.new()
	au.rotation_degrees = Vector3(-35, 25, 0)
	au.light_energy = 0.5
	add_child(au)
	var y := 0.0
	for rivi: Array in RIVIT:
		var h := 1.3 if rivi.size() > 2 else 0.95
		var x := 0.0
		var osat: Array[Node3D] = []
		for nimi: String in rivi:
			var k := Ketjumerkit.kotelo(self, nimi, h, {"merkki": 0.8 if rivi.size() > 2 else 0.62})
			var w: float = k.get_meta("width")
			k.position = Vector3(x + w / 2.0, y - h / 2.0, 0)
			x += w + 0.25
			osat.append(k)
		for k in osat:
			k.position.x -= (x - 0.25) / 2.0
		y -= h + 0.25
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = -y + 0.3
	cam.position = Vector3(0, y / 2.0, 6)
	add_child(cam)
	cam.current = true
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var kansio := "user://"
	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("--"):
			kansio = arg
	var polku := kansio.path_join("merkit.png")
	get_viewport().get_texture().get_image().save_png(polku)
	print("KUVA ", polku)
	print("MERKIT OK")
	get_tree().quit()
