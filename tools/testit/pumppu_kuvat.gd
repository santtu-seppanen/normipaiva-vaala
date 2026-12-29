extends Node3D
## Mökin rannan pumpun malli (scripts/pumppu_malli.gd) joka suunnasta ja lähikuvat; mitat ja rakennusaika.
## Ajo: tools/testit/aja.sh tscn tools/testit/pumppu_kuvat.tscn [--vain=<nimen alku>]

const Malli := preload("res://scripts/pumppu_malli.gd")
const B := preload("res://scripts/build.gd")

# nimi -> [kameran paikka, kohde, kuvakulma]
const KUVAT := {
	"1_esikuva": [Vector3(-0.92, 0.62, -1.15), Vector3(-0.01, 0.20, 0), 24.0],
	"2_takaoikea": [Vector3(1.0, 0.62, 1.05), Vector3(0, 0.20, 0), 24.0],
	"3_kylki": [Vector3(-1.5, 0.36, 0), Vector3(0, 0.21, 0), 22.0],
	"4_paa": [Vector3(0, 0.36, -1.5), Vector3(0, 0.21, 0), 22.0],
	"5_imupaa": [Vector3(-0.35, 0.40, 1.4), Vector3(0, 0.21, 0), 22.0],
	"6_ylhaalta": [Vector3(0, 1.7, 0.02), Vector3(0, 0, 0), 24.0],
	"7_kaynnistin": [Vector3(-0.12, 0.27, -0.75), Vector3(-0.02, 0.19, -0.1), 26.0],
	"8_merkki": [Vector3(-0.62, 0.34, -0.10), Vector3(-0.10, 0.25, 0.0), 32.0],
	"9_yhde": [Vector3(-0.50, 0.52, 0.42), Vector3(-0.05, 0.28, 0.12), 30.0],
	"10_pako": [Vector3(0.62, 0.45, 0.02), Vector3(0.08, 0.27, -0.01), 32.0],
}

var vikoja := 0


func _ok(ehto: bool, t: String) -> void:
	print(("PUMPPU OK " if ehto else "TESTI VIKA pumppu: ") + t)
	vikoja += 0 if ehto else 1


func _ready() -> void:
	var out := "user://pumppu_kuvat"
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
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, -135, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 6.0
	add_child(sun)
	B.mesh(self, B.boxm(Vector3(6, 0.1, 6)), Vector3(0, -0.05, 0), Color(0.46, 0.44, 0.40))
	var t0 := Time.get_ticks_usec()
	var p := Node3D.new()
	var d := Malli.rakenna(p)
	var t1 := Time.get_ticks_usec()
	var letku := Malli.imuletku([Malli.IMU, Malli.IMU + Vector3(0, -0.01, 0.12), Vector3(-0.02, 0.05, 0.52), Vector3(0.05, 0.035, 0.9), Vector3(0.1, 0.035, 1.5)])
	print("PUMPPU rakennus %.0f ms, imuletku %.0f ms" % [(t1 - t0) / 1000.0, (Time.get_ticks_usec() - t1) / 1000.0])
	add_child(p)
	var li := MeshInstance3D.new()
	li.mesh = letku
	p.add_child(li)
	var painejohto := MeshInstance3D.new()
	painejohto.mesh = Malli.painejohto([Malli.LAHTO, Malli.LAHTO + Vector3(-0.13, -0.01, 0), Vector3(-0.45, 0.13, 0.08), Vector3(-0.62, 0.02, -0.10), Vector3(-0.66, 0.016, -0.6), Vector3(-0.6, 0.016, -1.4)],
		func(q: Vector3) -> float: return 1.0 - smoothstep(0.02, 0.18, q.y))
	p.add_child(painejohto)
	var raja := AABB()
	var kolmioita := 0
	for mi: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
		var n := mi.mesh.get_faces().size() / 3
		kolmioita += n
		print("PUMPPU %s: %d kolmiota, %d pintaa, y %.4f..%.4f" % [mi.name, n, mi.mesh.get_surface_count(), mi.get_aabb().position.y, mi.get_aabb().end.y])
		if mi != li and mi != painejohto:
			raja = raja.merge(mi.get_aabb())
	print("PUMPPU yhteensä %d kolmiota, koko %s" % [kolmioita, raja.size])
	_ok(absf(raja.position.y) < 0.001, "kehikon pohja maassa (%.4f)" % raja.position.y)
	var k: Vector3 = Malli.KEHIKKO + Vector3.ONE * Malli.PUTKI_R
	var ulkona := 0
	for mi: MeshInstance3D in (d.runko as Node3D).find_children("*", "MeshInstance3D", true, false):
		for v in mi.mesh.get_faces():
			ulkona += 1 if absf(v.x) > k.x - 0.002 or absf(v.z) > k.z or v.y > k.y - 2.0 * Malli.PUTKI_R else 0
	_ok(ulkona == 0, "moottori ja pesä mahtuvat kehikkoon (%d kärkeä ulkona)" % ulkona)
	if DisplayServer.get_name() != "headless":
		var cam := Camera3D.new()
		cam.near = 0.02
		add_child(cam)
		cam.current = true
		for nimi: String in KUVAT:
			if vain == "" or nimi.begins_with(vain):
				var q: Array = KUVAT[nimi]
				cam.fov = q[2]
				cam.look_at_from_position(q[0], q[1], Vector3.UP if nimi != "6_ylhaalta" else Vector3.RIGHT)
				for i in 3:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(out.path_join(nimi + ".png"))
	print("TESTI valmis, vikoja %d" % vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)
