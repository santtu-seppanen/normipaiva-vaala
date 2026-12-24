extends Node3D
## Mopojen mallit (scripts/mopo_malli.gd) läheltä: tyylit pappa, sportti ja krossi sivuilta, viistosti, takaa ja ylhäältä sekä
## lähikuvat (keula, moottori, perä). Tarkistaa mitat, joihin ajoasento ja temput nojaavat (akselit, kahvat, penkki,
## teline), ja verkon koon. Ajo: tools/testit/aja.sh tscn tools/testit/mopo_kuvat.tscn [kansio] [--tyyli=pappa]

const Malli := preload("res://scripts/mopo_malli.gd")
const TYYLIT := {"pappa": Color(0.72, 0.08, 0.06), "sportti": Color(0.1, 0.3, 0.72), "krossi": Color(0.35, 0.72, 0.12)}
const KUVAT := {
	"vasen": [Vector3(-2.15, 0.75, 0.0), Vector3(0, 0.62, 0.02), 42.0], "oikea": [Vector3(2.15, 0.75, 0.0), Vector3(0, 0.62, 0.02), 42.0],
	"etuviisto": [Vector3(-1.35, 1.25, -1.75), Vector3(0, 0.6, -0.05), 42.0], "takaviisto": [Vector3(1.3, 1.3, 1.8), Vector3(0, 0.6, 0.1), 42.0],
	"keula": [Vector3(-0.75, 1.15, -1.25), Vector3(0, 0.9, -0.4), 36.0], "moottori": [Vector3(-0.95, 0.5, -0.25), Vector3(0, 0.38, 0.05), 42.0],
	"pera": [Vector3(0.55, 0.95, 1.6), Vector3(0, 0.62, 0.75), 34.0], "kuljettajalta": [Vector3(0.0, 1.6, 0.45), Vector3(0, 0.95, -0.35), 55.0]}

var vikoja := 0


func _ready() -> void:
	var out := "user://mopo_kuvat"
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
		var m := Node3D.new()
		add_child(m)
		var t0 := Time.get_ticks_msec()
		var pyorat := Malli.rakenna(m, tyyli, TYYLIT[tyyli], {"tuki": true, "kori": tyyli == "pappa"})
		var ms := Time.get_ticks_msec() - t0
		_mitat(tyyli, m, pyorat, ms)
		var kuvat := KUVAT.duplicate()
		if tyyli == "pappa":
			kuvat["kori"] = [Vector3(0.75, 1.5, 1.45), Vector3(0, 0.96, 0.67), 34.0]
			kuvat["kori_alta"] = [Vector3(0.95, 0.8, 0.85), Vector3(0, 0.9, 0.67), 34.0]
		for k: String in kuvat:
			var o: Array = kuvat[k]
			cam.fov = o[2]
			cam.look_at_from_position(o[0], o[1])
			await _kuva("%s/%s_%s.png" % [out, tyyli, k])
		m.free()
	print("TESTI valmis, vikoja %d" % vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)


func _vika(s: String) -> void:
	vikoja += 1
	print("TESTI VIKA ", s)


## Mitat, joista muu peli riippuu: akselit, kahvojen päät, penkin pinta, telineen kansi (vain pappa), renkaiden säde ja maa.
func _mitat(tyyli: String, m: Node3D, pyorat: Array[Node3D], ms: int) -> void:
	var kolmioita := 0
	var pintoja := 0
	var raja := AABB()
	for n in m.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		pintoja += mi.mesh.get_surface_count()
		var tf := m.global_transform.affine_inverse() * mi.global_transform
		for i in mi.mesh.get_surface_count():
			kolmioita += (mi.mesh as ArrayMesh).surface_get_array_len(i) / 3
			for v: Vector3 in mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:  # pisteistä: käännetyn etupään AABB olisi liian iso
				raja = AABB(tf * v, Vector3.ZERO) if raja == AABB() else raja.expand(tf * v)
	print("MOPO %s: %d ms, %d kolmiota, %d pintaa, koko %s, ala %.3f" % [tyyli, ms, kolmioita, pintoja, raja.size.snapped(Vector3.ONE * 0.01), raja.position.y])
	if raja.position.y < -0.01 or raja.position.y > 0.02:
		_vika("%s: alin piste %.3f m, piti olla maassa" % [tyyli, raja.position.y])
	if not (Malli.etupaa(m) * Malli.ETU).is_equal_approx((m.get_node("Keula") as Node3D).transform * pyorat[0].position) or pyorat[1].position != Malli.TAKA:
		_vika("%s: pyörien akselit %s %s" % [tyyli, pyorat[0].position, pyorat[1].position])
	var kahvat: AABB = (m.get_node("Keula/Kahvat") as MeshInstance3D).get_aabb()
	if absf(kahvat.end.x - Malli.KAHVA.x) > 0.01 or absf(kahvat.get_center().y - Malli.KAHVA.y) > 0.01 or absf(kahvat.get_center().z - Malli.KAHVA.z) > 0.01:
		_vika("%s: kahvat %s" % [tyyli, kahvat])
	var penkki := _pinta_y(m.get_node("Penkki"), Vector2(0.0, 0.25))
	if absf(penkki - 0.89) > 0.012:
		_vika("%s: penkin pinta %.3f, piti olla 0,89" % [tyyli, penkki])
	if tyyli == "pappa":
		var teline := _pinta_y(m.get_node("Runko"), Vector2(0.05, 0.65))
		if absf(teline - 0.835) > 0.004:
			_vika("pappa: telineen kansi %.3f, piti olla 0,835" % teline)


func _pinta_y(mi: MeshInstance3D, xz: Vector2) -> float:
	var h := mi.mesh.generate_triangle_mesh().intersect_ray(Vector3(xz.x, 3.0, xz.y), Vector3.DOWN)
	return (h["position"] as Vector3).y if not h.is_empty() else -1.0


func _kuva(polku: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").kuva(self, polku)
