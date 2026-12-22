extends Node3D
## Polkupyörien mallit (scripts/polkupyora.gd) läheltä: miesten, naisten ja jopo sivuilta ja viistosti sekä lähikuvat (tanko,
## satula, keskiö). Tarkistaa, että renkaat ovat maassa ja verkko on kohtuullinen; viimeisenä kolme pyörää rivissä tuella.
## Ajo: tools/testit/aja.sh tscn tools/testit/pyora_kuvat.tscn [kansio] [--tyyli=miesten]

const Malli := preload("res://scripts/polkupyora.gd")
const TYYLIT := {"miesten": Color(0.1, 0.22, 0.14), "naisten": Color(0.55, 0.06, 0.08), "jopo": Color(0.9, 0.62, 0.08)}
const KUVAT := {
	"oikea": [Vector3(2.0, 0.7, -0.08), Vector3(0, 0.55, -0.08), 40.0], "vasen": [Vector3(-2.0, 0.7, -0.08), Vector3(0, 0.55, -0.08), 40.0],
	"etuviisto": [Vector3(1.2, 1.2, -1.75), Vector3(0, 0.55, -0.1), 40.0], "takaviisto": [Vector3(-1.2, 1.3, 1.5), Vector3(0, 0.55, 0.0), 40.0],
	"tanko": [Vector3(0.55, 1.4, 0.35), Vector3(0, 1.0, -0.4), 40.0], "keskio": [Vector3(0.75, 0.55, -0.1), Vector3(0, 0.33, 0.12), 44.0]}
const RAJA := 45000  # kolmiota

var vikoja := 0


func _ready() -> void:
	var out := "user://pyora_kuvat"
	var vain := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tyyli="):
			vain = a.trim_prefix("--tyyli=")
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -140, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var maa := MeshInstance3D.new()
	maa.mesh = PlaneMesh.new()
	(maa.mesh as PlaneMesh).size = Vector2(30, 30)
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.42, 0.41, 0.38)
	maa.material_override = mm
	add_child(maa)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	for tyyli: String in TYYLIT:
		if vain != "" and vain != tyyli:
			continue
		var t0 := Time.get_ticks_msec()
		var m := Malli.rakenna(self, tyyli, TYYLIT[tyyli], {"kori": tyyli == "naisten"})
		_mitat(tyyli, m, Time.get_ticks_msec() - t0)
		for k: String in KUVAT:
			var o: Array = KUVAT[k]
			cam.fov = o[2]
			cam.look_at_from_position(o[0], o[1])
			await _kuva("%s/%s_%s.png" % [out, tyyli, k])
		m.free()
	if vain == "":
		var i := 0
		for tyyli: String in TYYLIT:
			var m := Malli.rakenna(self, tyyli, TYYLIT[tyyli], {"tuki": true, "kori": tyyli == "naisten"})
			m.position = Vector3(i * 0.75 - 0.75, 0, 0)
			_mitat(tyyli + " tuella", m, 0)
			i += 1
		cam.fov = 45.0
		cam.look_at_from_position(Vector3(-1.6, 1.5, -2.6), Vector3(0, 0.5, -0.1))
		await _kuva("%s/rivi.png" % out)
	print("TESTI valmis, vikoja %d" % vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)


## Renkaat ja tuen kärki maan pinnassa (alin piste ±1 cm) ja kolmioiden määrä.
func _mitat(tyyli: String, m: Node3D, ms: int) -> void:
	var kolmioita := 0
	var pintoja := 0
	var ala := {}
	for n in m.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var xf := m.global_transform.affine_inverse() * mi.global_transform
		pintoja += mi.mesh.get_surface_count()
		var y := INF
		for p in mi.mesh.get_faces():
			y = minf(y, (xf * p).y)
		ala[String(mi.name)] = snappedf(y, 0.001)
		kolmioita += mi.mesh.get_faces().size() / 3
	print("PYORA %s: %d ms, %d kolmiota, %d pintaa, alimmat %s" % [tyyli, ms, kolmioita, pintoja, ala])
	for osa: String in ["Runko", "TukiAlas"]:
		if ala.has(osa) and absf(float(ala[osa])) > 0.01:
			_vika("%s: %s alin piste %.3f m, piti olla maassa" % [tyyli, osa, ala[osa]])
	if kolmioita > RAJA:
		_vika("%s: %d kolmiota, raja %d" % [tyyli, kolmioita, RAJA])


func _vika(s: String) -> void:
	vikoja += 1
	print("TESTI VIKA ", s)


func _kuva(polku: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(polku)
