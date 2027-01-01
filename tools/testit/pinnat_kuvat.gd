extends Node3D
## Yhteisten pintojen mallitaulu: seinät (facade), katot (roof, metal_roof), maat (ground), laudat ja tiilet vierekkäin läheltä ja kaukaa.
## Nopea katselmus, kun varjostimia muutetaan: yksi muutos näkyy koko pelissä.
## Ajo: aja.sh tscn tools/testit/pinnat_kuvat.tscn [-- --vain=seinat,katot,maat,puut,talot,ikkunat]

const B := preload("res://scripts/build.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const Ikkunat := preload("res://scripts/ikkunat.gd")
const Rakennukset := preload("res://scripts/rakennukset.gd")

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
	"ikkunat": [["ikkunat", Vector3(300, 1.7, 6.5), Vector3(300, 1.5, 0)], ["ikkunat_lahi", Vector3(296.4, 1.7, 2.6), Vector3(295.6, 1.5, 0)], ["ikkunat_viisto", Vector3(301.8, 1.7, 1.3), Vector3(299.4, 1.5, 0)]],
	"talot": [["talo_k1", Vector3(391, 2.2, -13), Vector3(400, 2.4, 0)], ["talo_k2", Vector3(417, 2.0, -12), Vector3(426, 1.8, 0)], ["talo_k3_k4", Vector3(445, 2.0, -11), Vector3(453, 1.6, 0)],
		["talo_k5", Vector3(471, 2.0, -12), Vector3(480, 2.0, 0)], ["talo_k6", Vector3(494, 2.2, -14), Vector3(508, 1.8, 0)], ["talo_k7", Vector3(526, 2.0, -20), Vector3(540, 4.4, 0)],
		["talo_k8", Vector3(562, 2.2, -18), Vector3(574, 2.6, 0)],
		["talo_k8_teollisuus", Vector3(634, 2.2, -19), Vector3(612, 2.8, 0)], ["talo_k8_liike", Vector3(640, 2.2, -19), Vector3(654, 2.6, 0)], ["talo_k8_suoja", Vector3(678, 2.2, -17), Vector3(690, 2.2, 0)],
		["talo_k8_kaukaa", Vector3(560, 4.0, -72), Vector3(612, 2.0, 0)], ["talo_k8_lahi", Vector3(570.5, 1.7, -9.5), Vector3(572.5, 1.9, -6)], ["talo_lahi", Vector3(421.5, 1.7, -7.2), Vector3(424.5, 1.7, -4)], ["talo_kaukaa", Vector3(380, 9, -60), Vector3(440, 2, 0)]],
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
	_ikkunat()
	_talot()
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


## Perusikkunat MultiMeshinä seinillä: lähiverkko kahdessa rivissä, oikeassa reunassa kaukaverkko.
func _ikkunat() -> void:
	for i in 3:
		var x := 293.0 + i * 5.0
		_taso([Vector3(x, 0, 0), Vector3(x + 5.0, 0, 0), Vector3(x + 5.0, 3.6, 0), Vector3(x, 3.6, 0)], Vector3.BACK, SEINAT[[0, 2, 4][i]], "res://shaders/facade.gdshader")
	for kaukana: bool in [false, true]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Ikkunat.perus(Color(0.93, 0.93, 0.9), kaukana)
		mm.instance_count = 2 if kaukana else 6
		for i in mm.instance_count:
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1.3 if i % 2 else 1.0, 1.1, 1.0)), Vector3((304.4 if kaukana else 294.4) + i * 1.75, 1.6, 0.04)))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = B.talo_mat()
		add_child(mi)
	B.mesh(self, B.boxm(Vector3(24, 0.1, 24)), Vector3(300, -0.05, 4), Color.WHITE).material_override = B.shader_mat("res://shaders/ground.gdshader", {})


## Täytetalot K1-K8 (rakennukset.gd) rivissä: samat erät ja sama materiaali kuin Vaalassa.
func _talot() -> void:
	var runko := B.Batch.new()
	var pienet := B.Batch.new()
	var v := Color(0.93, 0.93, 0.9)
	for t: Array in [["K1", 400.0, {"l": 9.0, "d": 7.5, "wall": Color(0.72, 0.55, 0.28), "roof": Color(0.40, 0.14, 0.12), "trim": v}],
			["K2", 426.0, {"l": 13.0, "d": 8.5, "wall": Color(0.62, 0.36, 0.26), "roof": Color(0.26, 0.24, 0.23), "trim": Color(0.36, 0.24, 0.15)}],
			["K3", 450.0, {"l": 3.6, "d": 5.0, "wall": Color(0.48, 0.17, 0.12), "roof": Color(0.22, 0.22, 0.23), "trim": v}],
			["K4", 460.0, {"l": 6.0, "d": 8.0, "wall": Color(0.46, 0.44, 0.41), "roof": Color(0.52, 0.53, 0.54), "trim": Color(0.4, 0.38, 0.35)}],
			["K5", 480.0, {"l": 12.0, "d": 7.0, "wall": Color(0.78, 0.60, 0.30), "roof": Color(0.24, 0.24, 0.25), "trim": v, "gate_gap": 4.0}],
			["K6", 508.0, {"l": 24.0, "d": 8.5, "n": 3, "taka": 5.0, "wall": Color(0.60, 0.33, 0.24), "roof": Color(0.28, 0.20, 0.17), "trim": v}],
			["K7", 540.0, {"l": 24.0, "d": 12.0, "n": 1, "krs": 3, "seed": 4, "wall": Color(0.80, 0.74, 0.60), "roof": Color(0.2, 0.2, 0.21), "trim": Color(0.36, 0.34, 0.31)}],
			["K8", 574.0, {"l": 20.0, "d": 12.0, "v": "kone", "wall": Color(0.45, 0.16, 0.12), "roof": Color(0.33, 0.34, 0.35), "trim": v}],
			["K8", 610.0, {"l": 34.0, "d": 16.0, "v": "teollisuus", "wall": Color(0.62, 0.66, 0.68), "roof": Color(0.5, 0.52, 0.54), "trim": Color(0.24, 0.3, 0.38)}],
			["K8", 654.0, {"l": 26.0, "d": 14.0, "v": "liike", "wall": Color(0.6, 0.36, 0.26), "roof": Color(0.25, 0.25, 0.26), "trim": Color(0.2, 0.3, 0.5)}],
			["K8", 690.0, {"l": 24.0, "d": 9.0, "v": "suoja", "wall": Color(0.5, 0.53, 0.5), "roof": Color(0.4, 0.42, 0.43), "trim": Color(0.35, 0.33, 0.3)}]]:
		var p: Dictionary = {"seed": 3, "drop": 0.3}
		p.merge(t[2], true)
		Rakennukset.build(t[0], p, runko, pienet, Transform3D(Basis(), Vector3(t[1], 0, 0)))
	for bt: B.Batch in [runko, pienet]:
		var mi := MeshInstance3D.new()
		mi.mesh = bt.commit()
		mi.material_override = B.talo_mat()
		add_child(mi)
		print("TALOT kolmioita %d" % (mi.mesh.get_faces().size() / 3))
	B.mesh(self, B.boxm(Vector3(340, 0.1, 80)), Vector3(545, -0.05, 0), Color.WHITE).material_override = B.shader_mat("res://shaders/ground.gdshader", {})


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
