extends Node3D
## Lähikuvat junamalleista (junamalli.gd): Dv12, sininen vaunu ja ravintolavaunu radalla. Ajo: aja.sh tscn
## tools/testit/junamalli_kuvat.tscn <kansio> [--vain=nimi,nimi]. Tulostaa verkkojen laskenta-ajan ja kolmioiden määrän.

const Train := preload("res://scripts/train.gd")
const Junamalli := preload("res://scripts/junamalli.gd")
const B := preload("res://scripts/build.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const VaununOvi := preload("res://scripts/vaunun_ovi.gd")

# nimi, kamera, kohde, kuvakulma. Veturi z 0..14, vaunu alkaa 14,1:stä ja ravintolavaunu 40,6:sta.
const KUVAT := [["veturi_vino", Vector3(6.2, 2.6, -6.5), Vector3(0, 2.1, 4.0), 46.0], ["veturi_sivu", Vector3(-14.5, 2.4, 7), Vector3(0, 2.2, 7), 54.0],
	["veturi_keula", Vector3(2.2, 2.2, -5.0), Vector3(0, 2.0, 1.0), 44.0], ["veturi_ohjaamo", Vector3(5.4, 3.6, 6.4), Vector3(0.4, 2.9, 10.4), 50.0],
	["veturi_pera", Vector3(7.0, 3.0, 19.0), Vector3(0, 2.2, 11.5), 46.0], ["veturi_teli", Vector3(4.4, 1.2, 1.4), Vector3(1.0, 0.8, 4.2), 46.0],
	["vaunu_vino", Vector3(6.6, 2.5, 13.0), Vector3(0, 2.4, 22.0), 50.0], ["vaunu_lahi", Vector3(5.0, 2.5, 18.5), Vector3(1.5, 2.3, 21.5), 52.0],
	["vaunu_sivu", Vector3(24, 2.6, 27.3), Vector3(0, 2.3, 27.3), 60.0], ["vaunujen_vali", Vector3(5.4, 3.4, 37.5), Vector3(0, 2.3, 41.0), 52.0],
	["ravintola", Vector3(9.0, 2.6, 46.0), Vector3(0, 2.6, 54.0), 50.0], ["pera", Vector3(4.6, 2.6, 73.5), Vector3(0, 2.3, 66.5), 46.0],
	["ylhaalta", Vector3(9.0, 9.0, -4.0), Vector3(0, 2.5, 14.0), 50.0]]
# Avattava ovi (vaunun_ovi.gd) vaunun etupäässä, z 15,5: viides arvo on oven asento 0..1.
const OVIKUVAT := [["ovi_kiinni", Vector3(5.2, 2.3, 15.0), Vector3(1.5, 2.1, 15.9), 46.0, 0.0], ["ovi_raollaan", Vector3(5.2, 2.3, 14.2), Vector3(1.5, 2.1, 15.7), 46.0, 0.45],
	["ovi_auki", Vector3(5.2, 2.2, 14.2), Vector3(1.4, 2.0, 15.7), 46.0, 1.0], ["ovi_edesta", Vector3(4.6, 2.3, 15.5), Vector3(0, 2.1, 15.5), 50.0, 1.0],
	["ovi_eteinen", Vector3(2.3, 2.7, 15.0), Vector3(0.2, 2.0, 15.9), 66.0, 1.0], ["ovi_sisalta", Vector3(-0.9, 2.8, 15.5), Vector3(1.5, 2.2, 15.53), 70.0, 0.0],
	["ovi_ylhaalta", Vector3(3.2, 5.2, 15.3), Vector3(1.6, 1.2, 15.5), 50.0, 1.0]]


func _ready() -> void:
	var out := "user://junamalli"
	var vain := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.get_slice("=", 1).split(",")
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	# Sama taivas, sävytys ja aurinko kuin pelissä (main.gd _setup_environment).
	var e := env.environment
	e.sky = Sky.new()
	e.sky.sky_material = B.shader_mat("res://shaders/sky.gdshader")
	e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution = 0.85
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.05
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.12
	e.adjustment_contrast = 1.05
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 40, 0)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	add_child(sun)
	B.mesh(self, B.boxm(Vector3(160, 0.1, 260)), Vector3(0, -0.27, 0), Color(0.27, 0.31, 0.16))
	B.mesh(self, B.boxm(Vector3(3.6, 0.1, 200)), Vector3(0, -0.2, 0), Color(0.4, 0.37, 0.34))
	for x: float in [-0.76, 0.76]:
		B.mesh(self, B.boxm(Vector3(0.07, 0.15, 200)), Vector3(x, -0.075, 0), Color(0.4, 0.3, 0.25))
	for i in 160:
		B.mesh(self, B.boxm(Vector3(2.6, 0.1, 0.24)), Vector3(0, -0.14, -20.0 + i * 0.6), Color(0.3, 0.25, 0.21))
	var t0 := Time.get_ticks_msec()
	Junamalli.lataa()
	print("TESTI junan verkot %d ms" % (Time.get_ticks_msec() - t0))
	var z := 0.0
	for q: Array in [["dv12", 14.0], ["vaunu", 26.4], ["ravintola", 26.4]]:
		var n := Node3D.new()
		add_child(n)
		n.position.z = z + float(q[1]) / 2.0
		z += float(q[1]) + Junamalli.VALI
		if q[0] == "dv12":
			Train.build_diesel(n)
		else:
			Train.build_coach(n, q[1], q[0] == "ravintola")
		var v: ArrayMesh = (n.get_node("Malli") as MeshInstance3D).mesh
		var kolmioita := 0
		for i in v.get_surface_count():
			kolmioita += v.surface_get_array_len(i) / 3
		print("TESTI %s: %d kolmiota, %d pintaa, laatikko %s" % [q[0], kolmioita, v.get_surface_count(), v.get_aabb()])
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	var vaunu: Node3D = get_child(get_child_count() - 3)
	var ovi: Node3D
	for k: Array in KUVAT + OVIKUVAT:
		if not vain.is_empty() and k[0] not in vain:
			continue
		if k.size() > 4:
			if ovi == null:
				var t1 := Time.get_ticks_msec()
				ovi = VaununOvi.tee(vaunu, 26.4, 1.0, -1.0)
				print("TESTI vaunun ovi %d ms" % (Time.get_ticks_msec() - t1))
				ovi.set_process(false)
			ovi.aseta(k[4])
		cam.look_at_from_position(k[1], k[2])
		cam.fov = k[3]
		for i in 3:
			await get_tree().process_frame
		await Ruutu.kuva(self, out.path_join(k[0] + ".png"))
	print("TESTI valmis")
	get_tree().quit()
