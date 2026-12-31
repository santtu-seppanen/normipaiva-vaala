extends Node3D
## Yhteisten pintojen mallitaulu: seinät (facade), katot (roof, metal_roof), maat (ground), laudat ja tiilet vierekkäin läheltä ja kaukaa.
## Nopea katselmus, kun varjostimia muutetaan: yksi muutos näkyy koko pelissä.
## Ajo: aja.sh tscn tools/testit/pinnat_kuvat.tscn [-- --vain=seinat,katot,maat,puut]

const B := preload("res://scripts/build.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")

## [väri, laji (verteksivärin alfa)]: vaakapaneeli, pystylaudoitus, tiili, tumma sauma, rappaus, betoni.
const SEINAT := [[Color(0.85, 0.82, 0.70), 1.0], [Color(0.48, 0.16, 0.11), 0.75], [Color(0.55, 0.27, 0.19), 0.5], [Color(0.62, 0.36, 0.24), 0.42],
	[Color(0.82, 0.76, 0.62), 0.25], [Color(0.66, 0.66, 0.64), 0.0]]
const KATOT := [[Color(0.42, 0.14, 0.12), 1.0], [Color(0.30, 0.31, 0.33), 1.0], [Color(0.48, 0.24, 0.18), 0.5], [Color(0.26, 0.26, 0.27), 0.5], [Color(0.20, 0.20, 0.21), 0.0]]
const MAAT := [[Color(0.26, 0.36, 0.16), Color(0.35, 0.43, 0.21), 0.03, 1.5, 0.4], [Color(0.53, 0.47, 0.37), Color(0.64, 0.57, 0.45), 0.08, 1.1, 0.7],
	[Color(0.19, 0.19, 0.2), Color(0.29, 0.29, 0.3), 0.05, 2.5, 0.25], [Color(0.42, 0.41, 0.4), Color(0.55, 0.53, 0.5), 0.12, 2.2, 0.35], [Color(0.5, 0.24, 0.18), Color(0.6, 0.31, 0.23), 0.08, 2.5, 0.2]]
const KUVAT := {
	"seinat": [["seinat", Vector3(0, 1.7, 9.5), Vector3(0, 1.6, 0)], ["seinat_lahi", Vector3(-5.2, 1.6, 2.0), Vector3(-6.2, 1.4, 0)], ["seinat_lahi2", Vector3(-0.4, 1.6, 2.0), Vector3(-0.9, 1.4, 0)],
		["seinat_lahi3", Vector3(6.4, 1.6, 2.4), Vector3(5.6, 1.4, 0)], ["seinat_kaukaa", Vector3(18, 3.0, 55), Vector3(0, 1.6, 0)]],
	"katot": [["katot", Vector3(0, 4.6, -31), Vector3(0, 1.2, -40)], ["katot_lahi", Vector3(-4.5, 3.4, -36.5), Vector3(-5.2, 1.4, -39.5)], ["katot_lahi2", Vector3(3.0, 3.4, -36.5), Vector3(2.4, 1.4, -39.5)],
		["katot_kaukaa", Vector3(-10, 7.0, 5), Vector3(0, 1.2, -40)]],
	"maat": [["maat", Vector3(100, 2.6, 13), Vector3(100, 0, 0)], ["maat_lahi", Vector3(100, 1.7, 3.5), Vector3(100, 0, 0.8)], ["maat_matala", Vector3(107, 1.1, 16), Vector3(98, 0, 0)]],
	"puut": [["puut", Vector3(200, 1.7, 4.6), Vector3(200, 1.0, 0)], ["puut_lahi", Vector3(198.4, 1.3, 1.5), Vector3(198.2, 0.8, 0)]],
}


func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var vain := PackedStringArray(KUVAT.keys())
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.get_slice("=", 1).split(",")
	DirAccess.make_dir_recursive_absolute(out)
	_valo()
	for i in SEINAT.size():
		var x := (i - SEINAT.size() * 0.5) * 3.2
		_taso([Vector3(x, 0, 0), Vector3(x + 3.1, 0, 0), Vector3(x + 3.1, 3.2, 0), Vector3(x, 3.2, 0)], Vector3.BACK, SEINAT[i], "res://shaders/facade.gdshader")
	for i in KATOT.size():
		var x := (i - KATOT.size() * 0.5) * 3.8
		_taso([Vector3(x, 0, -37), Vector3(x + 3.7, 0, -37), Vector3(x + 3.7, 2.4, -41.5), Vector3(x, 2.4, -41.5)], Vector3(0, 4.5, 2.4).normalized(), KATOT[i], "res://shaders/roof.gdshader")
	for i in MAAT.size():
		var m: Array = MAAT[i]
		B.mesh(self, B.boxm(Vector3(4.9, 0.16, 24)), Vector3(100 + (i - 2) * 5.0, -0.08, -4), Color.WHITE).material_override = B.shader_mat("res://shaders/ground.gdshader",
			{"color_a": m[0], "color_b": m[1], "scale": m[2], "fine_scale": m[3], "bump": m[4]})
	var vari := [Color(0.5, 0.38, 0.24), Color(0.43, 0.37, 0.29), Color(0.6, 0.47, 0.31)]
	for i in 6:
		B.mesh(self, B.boxm(Vector3(0.14, 2.0, 0.03)), Vector3(197.8 + i * 0.16, 1.0, 0), Color.WHITE).material_override = B.shader_mat("res://shaders/lauta.gdshader",
			{"vari": vari[i % 3], "akseli": Vector3.UP, "siemen": float(i), "maali": 1.0 if i > 3 else 0.0})
	B.mesh(self, B.boxm(Vector3(1.4, 2.0, 0.1)), Vector3(199.7, 1.0, 0), Color.WHITE).material_override = B.shader_mat("res://shaders/lautaseina.gdshader", {})
	B.mesh(self, B.boxm(Vector3(1.4, 2.0, 0.1)), Vector3(201.2, 1.0, 0), Color.WHITE).material_override = B.shader_mat("res://shaders/bricks.gdshader", {})
	var pelti := B.mesh(self, B.boxm(Vector3(1.4, 0.05, 2.0)), Vector3(202.7, 1.0, 0), Color.WHITE)
	pelti.material_override = B.shader_mat("res://shaders/metal_roof.gdshader", {"color": Color(0.30, 0.08, 0.07)})
	pelti.rotation_degrees.x = 60.0
	B.mesh(self, B.boxm(Vector3(12, 0.1, 12)), Vector3(200, -0.05, 0), Color(0.3, 0.32, 0.26))
	var cam := Camera3D.new()
	cam.fov = 60
	add_child(cam)
	cam.make_current()
	for r: String in vain:
		for k: Array in KUVAT[r]:
			cam.look_at_from_position(k[1], k[2])
			for i in 8:
				await get_tree().process_frame
			await Ruutu.kuva(self, out.path_join("%s.png" % k[0]))
	print("TESTI pinnat_kuvat valmis")
	get_tree().quit()


func _taso(p: Array, n: Vector3, pinta: Array, varjostin: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in [0, 2, 1, 0, 3, 2]:
		st.set_normal(n)
		st.set_uv(Vector2.ZERO)
		st.set_color(Color(pinta[0], pinta[1]))
		st.add_vertex(p[i])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = B.shader_mat(varjostin)
	add_child(mi)


func _valo() -> void:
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
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 35, 0)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	add_child(sun)
