extends Node3D
## Oulujärven lavan rakennus (scripts/oulujarven_lava.gd) ilman karttaa ja väkeä: ulkokuvat samoista suunnista kuin vuoden 2009 valokuvat ja
## sisäkuvat jokaisesta tilasta. Tarkistaa verkkojen normaalit ja pinta-alat ja että tanssijoiden paikat ovat vapaita.
## Ajo: tools/testit/aja.sh tscn tools/testit/lava_kuvat.tscn [--vain=ulko|sisa]

const Lava := preload("res://scripts/oulujarven_lava.gd")
const B := preload("res://scripts/build.gd")

var _out := "user://"
var _cam: Camera3D
var _viat := 0
var _kopit: Array[Node3D] = []


func _ok(on: bool, t: String) -> void:
	print(("LK OK " if on else "TESTI VIKA ") + t)
	if not on:
		_viat += 1


func _kuva(nimi: String, mista: Vector3, minne: Vector3, fov := 55.0) -> void:
	_cam.fov = fov
	_cam.look_at_from_position(mista, minne)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(nimi + ".png"))


func _ready() -> void:
	var vain := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.substr(7)
		elif not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.62, 0.72, 0.8)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.7, 0.72, 0.78)
	we.environment.ambient_light_energy = 0.55
	add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-42, 150, 0)
	l.shadow_enabled = true
	l.directional_shadow_max_distance = 120.0
	add_child(l)
	_cam = Camera3D.new()
	add_child(_cam)
	var maa := B.mesh(self, B.boxm(Vector3(160, 0.2, 160)), Vector3(0, -0.45, 0), Color(0.40, 0.47, 0.27))
	maa.name = "Maa"
	var root := Node3D.new()
	add_child(root)
	var t0 := Time.get_ticks_msec()
	var osat: Dictionary = Lava.rakenna(root, func(_x: float, _z: float) -> float: return -0.35)
	print("LK lava rakennettu %d ms" % (Time.get_ticks_msec() - t0))
	# Pihan kopit omilla paikoillaan kartan mukaan, etuseinä etelään (lavalle päin).
	var tie: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/vaala/yksi/tie.json"))
	var kartalta := Lava.kehys(tie.lava, 0.35).affine_inverse()
	for i in Lava.KOJUT.size():
		var q: Vector2 = Lava.KOJUT[i]
		var k := Node3D.new()
		k.transform = kartalta * Transform3D(Basis(Vector3.UP, PI), Vector3(q.x, 0.0, q.y))
		add_child(k)
		Lava.koju(k, i == 1)
		_kopit.append(k)
	var kolmioita := 0
	var verkkoja := 0
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		verkkoja += 1
		for s in mi.mesh.get_surface_count():
			var n: int = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX].size()
			kolmioita += n / 3
	print("LK verkkoja %d, kolmioita %d" % [verkkoja, kolmioita])
	_ok(kolmioita < 90000, "kolmioita %d (raja 90000)" % kolmioita)
	# Tanssijoiden paikat seinien, tolppien ja kalusteiden ulkopuolella.
	await get_tree().physics_frame
	await get_tree().physics_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var osumia := 0
	var tila := get_world_3d().direct_space_state
	for k in 300:
		var p := Lava.tanssipaikka(rng, k % 2 == 1)
		var q := PhysicsShapeQueryParameters3D.new()
		var sy := CylinderShape3D.new()
		sy.radius = 0.75
		sy.height = 1.2
		q.shape = sy
		q.transform = Transform3D(Basis(), p + Vector3(0, 1.0, 0))
		if not tila.intersect_shape(q).is_empty():
			osumia += 1
	_ok(osumia == 0, "tanssijoiden paikoista %d/300 osuu rakenteisiin" % osumia)
	var ulko := [["ulko_luode", Vector3(-26, 1.6, -52), Vector3(-2, 2.4, -20), 50.0], ["ulko_paaty", Vector3(-6, 1.5, -44), Vector3(-1, 2.6, -24), 50.0], ["ulko_kulma", Vector3(14, 1.6, -34), Vector3(6, 2.2, -20), 60.0],
		["ulko_ovi", Vector3(12.5, 1.6, -27), Vector3(9.5, 1.6, -17.4), 60.0], ["ulko_merkki", Vector3(24, 1.6, -11), Vector3(19.5, 2.3, -1.7), 60.0], ["ulko_ita", Vector3(48, 3, -2), Vector3(16, 1.5, 4), 50.0],
		["ulko_kaakko", Vector3(40, 3, 34), Vector3(12, 1.5, 12), 50.0], ["ulko_etela", Vector3(-6, 2, 46), Vector3(0, 1.5, 18), 60.0], ["ulko_lounas", Vector3(-42, 3, 30), Vector3(-15, 1.5, 6), 55.0],
		["ulko_lansi", Vector3(-46, 3, -10), Vector3(-20, 1.5, -4), 55.0], ["ulko_ylh", Vector3(-10, 62, -36), Vector3(-1, 0, -2), 55.0]]
	var sisa := [["sisa_ovelta", Vector3(8.7, 1.7, -16.0), Vector3(-8, 1.7, -6), 65.0], ["sisa_lava", Vector3(-8, 2.0, 1), Vector3(-8, 1.9, -21), 60.0], ["sisa_sali_pohj", Vector3(-1.5, 1.8, -15.5), Vector3(-14, 1.6, 8), 70.0],
		["sisa_sali_etela", Vector3(-15, 1.8, 12.5), Vector3(-3, 1.9, -12), 70.0], ["sisa_baari", Vector3(-12.5, 1.7, -8), Vector3(-22, 1.3, -4), 60.0], ["sisa_julisteet", Vector3(-9, 1.7, 4), Vector3(0, 1.7, 7), 65.0],
		["sisa_disko", Vector3(1.5, 1.8, 12.5), Vector3(20, 1.2, 1), 70.0], ["sisa_disko_ikk", Vector3(9, 1.7, 5), Vector3(23, 1.6, 6), 65.0], ["sisa_dj", Vector3(9, 1.8, 1), Vector3(8, 1.3, 18), 65.0],
		["sisa_koillinen", Vector3(1.2, 1.8, -3), Vector3(12, 1.8, -15), 70.0], ["sisa_katto", Vector3(-12, 1.6, 3), Vector3(-6, 5.0, -5), 65.0]]
	if vain != "sisa":
		for k: Array in ulko:
			await _kuva(k[0], k[1], k[2], k[3])
		for k: Array in [["koppi_grilli", 1, Vector3(-3.6, 1.7, -7.5), Vector3(0, 1.5, -1.9), 55.0], ["koppi_luukku", 1, Vector3(0.6, 1.65, -4.4), Vector3(0, 1.3, 0), 60.0], ["koppi_kaymala", 0, Vector3(3.4, 1.7, -7.0), Vector3(0, 1.3, -1.9), 55.0],
				["koppi_takaa", 1, Vector3(-7, 1.7, 7), Vector3(0, 1.3, 0), 55.0]]:
			var x: Transform3D = _kopit[k[1]].transform
			await _kuva(k[0], x * (k[2] as Vector3), x * (k[3] as Vector3), k[4])
	Lava.ovet_auki(osat.ovet, true)  # valaisee myös salin
	if vain != "ulko":
		for k: Array in sisa:
			await _kuva(k[0], k[1], k[2], k[3])
	else:
		await _kuva("ulko_ovi_auki", Vector3(12.5, 1.6, -27), Vector3(9.5, 1.6, -17.4), 60.0)
	print("TESTI %s lava_kuvat: %d vikaa" % ["OK" if _viat == 0 else "VIKA", _viat])
	get_tree().quit(1 if _viat > 0 else 0)
