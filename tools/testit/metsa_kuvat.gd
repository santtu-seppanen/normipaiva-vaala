extends Node3D
## Metsä, järvi ja taivas pienessä koemaastossa ilman pelimaailmaa: aluskasvillisuus (aluskasvit.gd), veden ja taivaan varjostimet
## eri valoissa. Nopea katselmus (alle minuutti).
## Ajo: aja.sh tscn tools/testit/metsa_kuvat.tscn [-- --vain=kuusikko,jarvi] [--ilman=1 (ei aluskasveja)]

const B := preload("res://scripts/build.gd")
const Forest := preload("res://scripts/forest.gd")
const Aluskasvit := preload("res://scripts/aluskasvit.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")

const KOKO := 150.0
const VESI := -1.2
## [nimi, kamera (y = maasta), kohde (y = maasta), valo]
const KUVAT := [["kuusikko", Vector3(-30, 1.7, -30), Vector3(-42, 0.6, -36), "paiva"], ["mannikko", Vector3(20, 1.7, -40), Vector3(34, 0.6, -46), "paiva"],
	["koivikko", Vector3(-6, 1.7, -61), Vector3(-14, 0.6, -70), "paiva"], ["lahelta", Vector3(-30, 1.1, -34), Vector3(-32.5, 0.1, -36), "paiva"],
	["polku", Vector3(0, 1.7, -20), Vector3(1, 1.0, -60), "paiva"], ["ylhaalta", Vector3(-30, 9.0, -25), Vector3(-38, 0.0, -36), "paiva"],
	["jarvi", Vector3(0, 1.7, 14), Vector3(10, 1.0, 60), "paiva"], ["ranta", Vector3(6, 1.7, 21), Vector3(10, 0.0, 26), "paiva"],
	["jarvi_ilta", Vector3(0, 1.7, 14), Vector3(-30, 3.0, 60), "ilta"], ["taivas", Vector3(0, 1.7, 10), Vector3(20, 14.0, 40), "paiva"],
	["iltarusko", Vector3(45, 3.0, 70), Vector3(-44, 6.0, 24), "ilta"], ["yorusko", Vector3(45, 3.0, 70), Vector3(4, 8.0, -20), "yo"],
	["taivas_ilta", Vector3(0, 1.7, 10), Vector3(-26, 12.0, 40), "ilta"], ["taivas_sade", Vector3(0, 1.7, 10), Vector3(20, 9.0, 40), "sade"],
	["taivas_yo", Vector3(0, 1.7, 10), Vector3(20, 9.0, 40), "yo"], ["vastavalo", Vector3(4, 1.7, 12), Vector3(-34, 6.0, 66), "paiva"]]

var _kohina := FastNoiseLite.new()
var _env: Environment
var _taivas: ShaderMaterial
var _sun: DirectionalLight3D


func h(x: float, z: float) -> float:
	var y := _kohina.get_noise_2d(x, z) * 3.0 + 1.0
	return lerpf(y, -3.0, smoothstep(12.0, 40.0, z + _kohina.get_noise_2d(x * 2.0, 50.0) * 8.0))


func _polulla(x: float, z: float) -> bool:
	return absf(x - 3.0 * sin(z * 0.06)) < 1.8


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var vain := PackedStringArray()
	var ilman := false
	for a in args:
		if a.begins_with("--vain="):
			vain = a.get_slice("=", 1).split(",")
		ilman = ilman or a.begins_with("--ilman")
	DirAccess.make_dir_recursive_absolute(out)
	_kohina.seed = 4
	_kohina.frequency = 0.018
	_valo()
	_maasto()
	_puut(ilman)
	var cam := Camera3D.new()
	cam.fov = 65.0
	add_child(cam)
	cam.current = true
	for q: Array in KUVAT:
		if not vain.is_empty() and q[0] not in vain:
			continue
		_aika(q[3])
		var p: Vector3 = q[1]
		var t: Vector3 = q[2]
		cam.look_at_from_position(p + Vector3.UP * maxf(h(p.x, p.z), VESI), t + Vector3.UP * maxf(h(t.x, t.z), VESI))
		for i in 24:
			await get_tree().process_frame
		await Ruutu.kuva(self, out.path_join("%s.png" % q[0]))
		print("KUORMA %s piirtokutsuja %d, kolmioita %d tuhatta" % [q[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	print("TESTI metsa_kuvat valmis")
	get_tree().quit()


## Sama ympäristö kuin main.gd _setup_environment.
func _valo() -> void:
	_env = Environment.new()
	_taivas = B.shader_mat("res://shaders/sky.gdshader")
	_env.sky = Sky.new()
	_env.sky.sky_material = _taivas
	_env.sky.radiance_size = Sky.RADIANCE_SIZE_256
	_env.background_mode = Environment.BG_SKY
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_env.ambient_light_sky_contribution = 0.85
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_env.tonemap_mode = Environment.TONE_MAPPER_AGX
	_env.fog_enabled = true
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_sun_scatter = 0.25
	_env.fog_depth_begin = 90.0
	_env.fog_depth_end = 700.0
	_env.fog_depth_curve = 1.4
	_env.fog_sky_affect = 0.12
	_env.adjustment_enabled = true
	_env.adjustment_saturation = 1.05
	_env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 180.0
	add_child(_sun)


## main.gd _day_rhythm: klo 14, 21.30, sade klo 14 ja yö klo 1.
func _aika(valo: String) -> void:
	var t: float = {"paiva": 14.0, "ilta": 21.5, "sade": 14.0, "yo": 1.0}[valo] * 60.0
	var e := 26.0 + 30.0 * cos((t - 13.5 * 60.0) / 1440.0 * TAU)
	var day := clampf(e / 20.0, 0.0, 1.0)
	var low := 1.0 - clampf(absf(e - 4.0) / 14.0, 0.0, 1.0)
	_sun.rotation_degrees = Vector3(-maxf(e, 2.0), 145.0 + (t - 15.0 * 60.0) / 4.0, 0)
	_sun.light_color = Color(1.0, 0.93, 0.82).lerp(Color(1.0, 0.62, 0.35), low * 0.8).lerp(Color(0.55, 0.62, 0.9), 1.0 - clampf(e / 4.0 + 0.5, 0.0, 1.0))
	_sun.light_energy = lerpf(0.18, 1.35, smoothstep(-4.0, 16.0, e))
	var top := Color(0.08, 0.12, 0.3).lerp(Color(0.22, 0.42, 0.78), day)
	var hor0 := Color(0.27, 0.36, 0.5).lerp(Color(0.8, 0.85, 0.9), day)
	var hor := hor0.lerp(Color(0.98, 0.62, 0.42), low * 0.6)
	var pilvi := Color(0.38, 0.4, 0.55).lerp(Color.WHITE, day).lerp(Color(1.0, 0.75, 0.6), low * 0.5)
	var rain := 1.0 if valo == "sade" else 0.0
	_env.ambient_light_energy = lerpf(0.45, 1.0, day)
	_env.fog_light_color = Color(0.74, 0.8, 0.88).lerp(hor, 0.6)
	_env.tonemap_exposure = lerpf(1.2, 1.05, day)
	if rain > 0.0:
		var grey := Color(0.5, 0.53, 0.57)
		_sun.light_energy *= 0.3
		top = top.lerp(grey * 0.85, 0.9)
		hor0 = hor0.lerp(grey, 0.9)
		low = 0.0
		pilvi = Color(0.62, 0.64, 0.68)
	_sun.shadow_opacity = 1.0 - 0.8 * rain
	_taivas.set_shader_parameter("top_color", top)
	_taivas.set_shader_parameter("horizon_color", hor0)
	_taivas.set_shader_parameter("rusko", low * 0.9)
	_taivas.set_shader_parameter("cloud_light", pilvi)
	_taivas.set_shader_parameter("cloud_coverage", lerpf(0.5, 0.97, rain))


func _maasto() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var n := int(KOKO / 2.0)
	for j in n:
		for i in n:
			for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var x := -KOKO / 2.0 + (i + d.x) * 2.0
				var z := -KOKO / 2.0 + (j + d.y) * 2.0
				var a := Color(0.28, 0.32, 0.17)
				var b := Color(0.5, 0.48, 0.32)
				var sora := 0.0
				if _polulla(x, z) or h(x, z) < VESI + 0.5:
					a = Color(0.5, 0.46, 0.38)
					b = Color(0.58, 0.53, 0.45)
					sora = 1.0
				a = a.srgb_to_linear()
				b = b.srgb_to_linear()
				st.set_color(a)
				st.set_custom(0, Color(b.r, b.g, b.b, sora))
				st.add_vertex(Vector3(x, h(x, z), z))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = B.maa_mat("res://shaders/ground_blend.gdshader")
	add_child(mi)
	var vesi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1200, 1200)
	vesi.mesh = pm
	vesi.position = Vector3(0, VESI, 600)
	vesi.material_override = B.shader_mat("res://shaders/water.gdshader")
	add_child(vesi)


func _puut(ilman: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var puut: Array = []
	for k in 2000:
		var x := rng.randf_range(-KOKO / 2.0, KOKO / 2.0)
		var z := rng.randf_range(-KOKO / 2.0, 22.0)
		if _polulla(x, z) or absf(x - 3.0 * sin(z * 0.06)) < 3.2 or h(x, z) < VESI + 0.9 or (absf(x) < 14.0 and z > 2.0) or (absf(x) < 3.0 and z > -22.0):
			continue
		var laji: int = Forest.SPRUCE if x < -12.0 and z > -60.0 else (Forest.PINE if x > 8.0 else Forest.BIRCH)
		if rng.randf() < 0.15:
			laji = [Forest.PINE, Forest.SPRUCE, Forest.BIRCH, Forest.BUSH][rng.randi() % 4]
		puut.append({"pos": Vector3(x, h(x, z), z), "h": rng.randf_range(1.2, 2.6) if laji == Forest.BUSH else rng.randf_range(9.0, 18.0), "sp": laji})
	for k in 500:  # vastaranta
		puut.append({"pos": Vector3(rng.randf_range(-400, 400), VESI + 0.3, rng.randf_range(330, 380)), "h": rng.randf_range(12.0, 20.0), "sp": rng.randi() % 3})
	var f := Forest.new()
	add_child(f)
	f.load_list(puut, 5, 64.0)
	if not ilman:
		Aluskasvit.lisaa(f, h, func(x: float, z: float) -> bool: return not _polulla(x, z) and h(x, z) > VESI + 0.6)
