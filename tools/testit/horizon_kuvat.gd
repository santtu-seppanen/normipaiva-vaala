extends Node3D
## Talbot Horizon (vehicles.gd horizon, #104): yksivärinen auto, romu (konepelti auki, ruostepinta) ja maalattu
## (HorizonMaali-atlas: merkit tunnetuissa kohdissa) rinnakkain. Mittaa ulkomitat, akselivälin ja pyörät sekä
## tarkistaa, että atlaksen merkit osuvat oikeille pinnoille (kuvista). Ajo: tools/testit/aja.sh tscn tools/testit/horizon_kuvat.tscn

const Vehicles := preload("res://scripts/vehicles.gd")
const Maali := preload("res://scripts/horizon_maali.gd")
const B := preload("res://scripts/build.gd")

var out := "user://horizon"
var cam: Camera3D
var auto: Node3D
var romu: Node3D
var maalattu: Node3D
var wheels: Array[Node3D] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.74, 0.88)
	env.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.environment.ambient_light_energy = 0.7
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 150, 0)
	sun.shadow_enabled = true
	add_child(sun)
	B.mesh(self, B.boxm(Vector3(40, 0.1, 40)), Vector3(0, -0.05, 0), Color(0.4, 0.41, 0.43))
	auto = Node3D.new()
	add_child(auto)
	wheels = Vehicles.henkiloauto(auto, "horizon", Color(0.78, 0.62, 0.36), "RJS-675")
	Vehicles.kuski(auto, "horizon")
	romu = Node3D.new()
	add_child(romu)
	romu.position = Vector3(4.0, 0, 0)
	Vehicles.horizon(romu, Color.WHITE, "VAA-104", Maali.materiaali(ImageTexture.create_from_image(Maali.romu())), true)
	maalattu = Node3D.new()
	add_child(maalattu)
	maalattu.position = Vector3(-4.0, 0, 0)
	var img := Maali.pohja()
	# Merkit: vasen etuovi punainen, oikea etuovi sininen, katto vihreä, konepelti keltainen, keula valkoinen, perä magenta.
	for m: Array in [[Vector3(-0.83, 0.7, -0.4), Vector3(-1, 0, 0), Color(0.9, 0.05, 0.05, 1)], [Vector3(0.83, 0.7, -0.4), Vector3(1, 0, 0), Color(0.05, 0.2, 0.9, 1)],
			[Vector3(0, 1.41, 0.4), Vector3(0, 1, 0), Color(0.05, 0.7, 0.1, 1)], [Vector3(0.3, 0.86, -1.4), Vector3(0, 1, 0), Color(0.95, 0.85, 0.05, 1)],
			[Vector3(0.5, 0.55, -1.95), Vector3(0, 0, -1), Color(1, 1, 1, 1)], [Vector3(-0.4, 0.62, 1.87), Vector3(0, 0, 1), Color(0.9, 0.05, 0.8, 1)]]:
		Maali.tayta(img, Maali.alue(m[1]), Maali.uv_m(m[0], m[1]), 0.16, m[2], 1.0, 0.8)
	# Raita vasemman kyljen yli keulasta perään (jatkuu katkeamatta ovien ja lokasuojien yli).
	for i in 80:
		Maali.tayta(img, 0, Maali.uv_m(Vector3(-0.83, 0.45, lerpf(-1.9, 1.85, i / 79.0)), Vector3(-1, 0, 0)), 0.04, Color(0.05, 0.05, 0.05, 1), 1.0, 0.8)
	Vehicles.horizon(maalattu, Color.WHITE, "MSA-1", Maali.materiaali(ImageTexture.create_from_image(img)))
	if Maali.pura(Maali.pakkaa(img)) == null or Maali.pura(Maali.pakkaa(img)).get_pixel(300, 100) != img.get_pixel(300, 100):
		print("TESTI VIKA maalikuvan pakkaus ja purku ei palauta samaa kuvaa")
	print("HORIZON maalikuva %s, pakattuna %d merkkiä, värejä %d (pohja %d)" % [img.get_size(), Maali.pakkaa(img).length(), Maali.vareja(img), Maali.vareja(Maali.pohja())])
	img.save_png(out + "/atlas.png")
	Maali.romu().save_png(out + "/atlas_romu.png")
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	_run.call_deferred()


func _shot(name: String, from: Vector3, to: Vector3, fov := 40.0) -> void:
	cam.fov = fov
	cam.look_at_from_position(from, to, Vector3.UP if absf((to - from).normalized().y) < 0.95 else Vector3.FORWARD)
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
	print("HORIZON_KUVAT kuva " + out + "/" + name + ".png")


func _measure() -> void:
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	var half_w := 0.0
	for c in auto.get_children():
		if not (c is MeshInstance3D):
			continue
		var am: Mesh = (c as MeshInstance3D).mesh
		for s in am.get_surface_count():
			for v: Vector3 in am.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				lo = lo.min(v)
				hi = hi.max(v)
				if v.y < 0.85:
					half_w = maxf(half_w, absf(v.x))
	var size := Vector3(half_w * 2.0, hi.y - minf(lo.y, 0.0), hi.z - lo.z)
	print("HORIZON mitat L×K×P %.3f × %.3f × %.3f (esikuva 1,68 × 1,41 × 3,96), peileineen %.2f, korin pohja y %.3f" % [size.x, size.y, size.z, hi.x - lo.x, lo.y])
	if absf(size.x - 1.68) > 0.04 or absf(size.y - 1.41) > 0.03 or absf(size.z - 3.96) > 0.06:
		print("TESTI VIKA Horizonin mitat poikkeavat esikuvasta")
	if lo.y < -0.001:
		print("TESTI VIKA kori maan alla")
	var zs: Array[float] = []
	var low := INF
	for w in wheels:
		zs.append(w.position.z)
		low = minf(low, w.position.y - 0.29)
	var wb: float = zs.max() - zs.min()
	print("HORIZON pyöriä %d, akseliväli %.3f (2,52), pyörän alin piste %.3f" % [wheels.size(), wb, low])
	if wheels.size() != 4 or absf(wb - 2.52) > 0.01 or absf(low) > 0.01:
		print("TESTI VIKA pyörät väärin")


func _run() -> void:
	for i in 10:
		await get_tree().process_frame
	_measure()
	await _shot("edesta", Vector3(0, 1.0, -7.5), Vector3(0, 0.75, 0), 28.0)
	await _shot("takaa", Vector3(0, 1.0, 7.5), Vector3(0, 0.75, 0), 28.0)
	romu.visible = false
	maalattu.visible = false
	await _shot("sivusta", Vector3(-8.5, 0.9, 0), Vector3(0, 0.7, 0), 30.0)
	await _shot("kolmeneljannes_etu", Vector3(-4.2, 1.5, -5.2), Vector3(0, 0.65, 0), 32.0)
	await _shot("kolmeneljannes_taka", Vector3(4.2, 1.6, 5.4), Vector3(0, 0.65, 0), 32.0)
	await _shot("ylhaalta", Vector3(0, 7.5, 0.0), Vector3(0, 0.5, 0), 36.0)
	await _shot("keula_lahi", Vector3(-0.6, 0.8, -4.4), Vector3(0, 0.6, -1.9), 30.0)
	await _shot("pera_lahi", Vector3(0.8, 1.0, 4.6), Vector3(0, 0.7, 1.8), 30.0)
	await _shot("sisus", Vector3(-2.8, 1.45, -0.6), Vector3(0, 1.0, 0.0), 40.0)
	auto.visible = false
	romu.visible = true
	await _shot("romu_etu", Vector3(4.0 - 3.6, 1.9, -4.6), Vector3(4.0, 0.7, -0.6), 34.0)
	await _shot("romu_moottori", Vector3(4.0 - 0.5, 1.9, -3.0), Vector3(4.0, 0.7, -1.3), 40.0)
	await _shot("romu_sivu", Vector3(4.0 - 7.0, 1.0, 0), Vector3(4.0, 0.8, 0), 34.0)
	await _shot("romu_taka", Vector3(4.0 + 4.0, 1.6, 5.0), Vector3(4.0, 0.65, 0), 32.0)
	romu.visible = false
	maalattu.visible = true
	await _shot("maali_vasen", Vector3(-4.0 - 5.0, 1.8, -4.4), Vector3(-4.0, 0.65, 0), 34.0)
	await _shot("maali_oikea", Vector3(-4.0 + 5.0, 1.8, 4.4), Vector3(-4.0, 0.65, 0), 34.0)
	await _shot("maali_ylhaalta", Vector3(-4.0, 7.5, 0.0), Vector3(-4.0, 0.5, 0), 36.0)
	get_tree().quit()
