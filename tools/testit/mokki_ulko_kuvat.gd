extends Node3D
## Paapelin mökin ulkokuori (mokki_ulko.gd) yksinään joka suunnasta ja läheltä ilman pelimaailmaa: nopea katselmus ulkonäölle.
## Ajo: aja.sh tscn tools/testit/mokki_ulko_kuvat.tscn [-- --vain=etu,taka]. Oikea piha, lasit ja kalusteet: aja.sh scene maisema -- --vain=mokki

const B := preload("res://scripts/build.gd")
const MokkiUlko := preload("res://scripts/mokki_ulko.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")

## [nimi, kamera, kohde] mökin rungon kehyksessä (-Z = kuisti).
const KUVAT := [["etu", Vector3(6.5, 1.7, -11.5), Vector3(0, 1.5, -1)], ["lansi", Vector3(-10.5, 1.8, -6.5), Vector3(-1.5, 1.5, -1)],
	["taka", Vector3(7.5, 2.2, 9.5), Vector3(0, 1.8, 0)], ["katto", Vector3(8.0, 6.5, 6.5), Vector3(1.0, 3.2, 0)],
	["kuisti", Vector3(3.6, 2.1, -4.6), Vector3(-2.5, 1.7, -2.6)], ["ikkuna", Vector3(-1.8, 2.0, -4.6), Vector3(-0.9, 1.9, -2.5)],
	["raystas", Vector3(6.6, 1.7, 3.8), Vector3(4.6, 2.9, 1.5)], ["portaat", Vector3(-8.2, 1.4, -5.6), Vector3(-5.2, 0.4, -3.4)]]


func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var vain := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.get_slice("=", 1).split(",")
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	env.environment = e
	e.sky = Sky.new()
	e.sky.sky_material = B.shader_mat("res://shaders/sky.gdshader")
	e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution = 0.85
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.05
	e.ssao_enabled = true
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.12
	e.adjustment_contrast = 1.05
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 215, 0)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	add_child(sun)
	var maa := MeshInstance3D.new()
	maa.mesh = PlaneMesh.new()
	maa.mesh.size = Vector2(80, 80)
	maa.material_override = B.maa_mat("res://shaders/sora.gdshader", {"karike": 0.6})
	maa.position.y = -0.6
	add_child(maa)
	var runko := Node3D.new()
	add_child(runko)
	var u := MokkiUlko.new()
	u.mokki(runko, {"l": 9.4, "d": 5.0, "found_h": 0.62, "wall_h": 2.3, "rise": 1.0, "porch_d": 2.4, "notch": Vector2(1.1, 1.3), "low": -0.9, "nlow": -0.7,
		"wash_x": 1.3, "foot": -0.6, "steps": 6, "step_h": 1.22 / 6.0, "gutter_up": 2.78})
	var v := u.valmis(runko)
	print("ULKOKUORI kolmioita %d" % (v.mesh.surface_get_array_len(0) / 3))
	for g: Array in [[Vector3(0.85, 0.98, 0.02), Vector3(-3.0, 1.97, -2.515)], [Vector3(0.85, 0.98, 0.02), Vector3(-0.6, 1.97, -2.515)],
			[Vector3(0.85, 0.98, 0.02), Vector3(3.7, 1.97, -2.515)], [Vector3(0.46, 0.52, 0.02), Vector3(1.3, 2.12, -2.525)],
			[Vector3(0.45, 0.35, 0.02), Vector3(2.25, 2.22, -2.515)], [Vector3(0.74, 1.74, 0.02), Vector3(-4.15, 1.71, -1.22)], [Vector3(0.85, 0.98, 0.02), Vector3(2.7, 1.97, 2.515)]]:
		B.mesh(runko, B.boxm(g[0]), g[1], Color(0.1, 0.14, 0.2))
	var cam := Camera3D.new()
	cam.fov = 60.0
	add_child(cam)
	cam.current = true
	for q: Array in KUVAT:
		if not vain.is_empty() and q[0] not in vain:
			continue
		cam.look_at_from_position(q[1], q[2])
		for i in 8:
			await get_tree().process_frame
		await Ruutu.kuva(self, out.path_join("%s.png" % q[0]))
	print("TESTI mokki_ulko_kuvat valmis")
	get_tree().quit()
