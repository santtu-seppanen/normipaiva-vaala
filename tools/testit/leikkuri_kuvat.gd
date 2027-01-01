extends Node3D
## Santun ruohonleikkurin malli (scripts/leikkuri_malli.gd) joka suunnasta, lähikuvat ja aisa rinteessä.
## Ajo: tools/testit/aja.sh tscn tools/testit/leikkuri_kuvat.tscn

const Lawn := preload("res://scripts/lawn.gd")
const Malli := preload("res://scripts/leikkuri_malli.gd")
const B := preload("res://scripts/build.gd")

# nimi -> [kameran paikka, kohde, kuvakulma]
const KUVAT := {
	"1_etuvasen": [Vector3(-1.05, 0.95, -1.15), Vector3(0, 0.20, 0.02), 30.0],
	"2_vasen": [Vector3(-2.3, 0.75, -0.25), Vector3(0, 0.46, 0.18), 32.0],
	"3_etuoikea": [Vector3(1.15, 0.95, -1.1), Vector3(0, 0.20, 0.02), 30.0],
	"4_takaa": [Vector3(0.75, 1.5, 1.75), Vector3(0, 0.42, 0.18), 36.0],
	"5_edesta": [Vector3(0, 0.55, -1.7), Vector3(0, 0.3, 0), 32.0],
	"6_ylhaalta": [Vector3(0, 2.4, 0.2), Vector3(0, 0, 0.19), 30.0],
	"7_kansi": [Vector3(-0.38, 0.72, -0.28), Vector3(-0.02, 0.35, -0.02), 36.0],
	"8_saadin": [Vector3(-0.75, 0.33, -0.05), Vector3(-0.2, 0.17, 0.0), 40.0],
	"9_nivel": [Vector3(0.42, 0.68, 0.72), Vector3(0, 0.42, 0.29), 36.0],
	"10_vaimennin": [Vector3(0.62, 0.42, -0.25), Vector3(0.1, 0.24, 0.02), 36.0],
	"11_pyora": [Vector3(-0.62, 0.22, -0.5), Vector3(-0.26, 0.1, -0.25), 32.0],
}


func _ready() -> void:
	var out := "user://leikkuri_kuvat"
	var vain := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.trim_prefix("--vain=")
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.66, 0.70)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.88, 1.0)
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -150, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 6.0
	add_child(sun)
	B.mesh(self, B.boxm(Vector3(6, 0.1, 6)), Vector3(0, -0.05, 0), Color(0.42, 0.42, 0.40))
	var t0 := Time.get_ticks_usec()
	var l := Lawn.new()
	l._build_mower()
	print("MALLI rakennus %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	var kolmioita := 0
	for mi: MeshInstance3D in l.mower.find_children("*", "MeshInstance3D", true, false):
		var n := mi.mesh.get_faces().size() / 3
		kolmioita += n
		print("MALLI %s: %d kolmiota, %d pintaa" % [mi.name, n, mi.mesh.get_surface_count()])
	print("MALLI yhteensä %d kolmiota" % kolmioita)
	var mower: Node3D = l.mower
	l.remove_child(mower)
	add_child(mower)
	var cam := Camera3D.new()
	cam.near = 0.02
	add_child(cam)
	cam.current = true
	for nimi: String in KUVAT:
		if vain == "" or nimi.begins_with(vain):
			await _kuva(cam, out, nimi, KUVAT[nimi])
	# Rinne: kuori kallellaan, kahva pysyy vaakasuorassa samalla korkeudella (lawn.gd push_mower).
	for s: Array in [["12_ylamaki", Vector3(0.2, 0, 0)], ["13_sivurinne", Vector3(0, 0, 0.2)]]:
		if vain == "" or (s[0] as String).begins_with(vain):
			mower.basis = Basis.from_euler(s[1])
			var inv := mower.transform.affine_inverse()
			Malli.aisa(l._osat, inv * Lawn.AISA, inv.basis * Vector3.RIGHT)
			await _kuva(cam, out, s[0], [Vector3(1.5, 1.2, 1.7), Vector3(0, 0.5, 0.2), 38.0])
	l.free()
	print("TESTI valmis, vikoja 0")
	get_tree().quit(0)


func _kuva(cam: Camera3D, out: String, nimi: String, k: Array) -> void:
	cam.fov = k[2]
	cam.look_at_from_position(k[0], k[1], Vector3.UP if nimi != "6_ylhaalta" else Vector3.FORWARD)
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(nimi + ".png"))
