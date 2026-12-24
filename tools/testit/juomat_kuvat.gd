extends Node3D
## Pullot ja tölkit läheltä (scripts/juomat.gd, docs/juomat.md): merkit, tilat, juoman pinta ja hyllyrivit; mitat tarkistetaan verkoista.
## Ajo: tools/testit/aja.sh tscn tools/testit/juomat_kuvat.tscn [kansio] [--vain=tolkit,oluet]

const Juomat := preload("res://scripts/juomat.gd")

var _cam: Camera3D
var _viat := 0


func _ready() -> void:
	var out := "user://juomat_kuvat"
	var vain: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.trim_prefix("--vain=").split(",")
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	_valot()
	_mitat()
	var sarjat := {
		"tolkit": [Juomat.OLUET.map(func(m: String) -> Array: return ["tolkki:" + m, {}]) + ["jaffis", "kolaa", "pantteri", "lonkero"].map(func(m: String) -> Array: return ["tolkki:" + m, {}]), 6, Vector3(0, 0.055, 0), 0.10, 0.20],
		"tolkkitilat": [[["tolkki:kontio", {}], ["tolkki:kontio", {"auki": true}], ["tolkki:olvo", {"tila": 1}], ["tolkki:koffi", {"tila": 2}], ["tolkki:karjula", {"tila": 2}], ["tolkki:lapin_kuuma", {"tila": 3}]], 6, Vector3(0, 0.05, 0), 0.115, 0.55],
		"oluet": [(Juomat.OLUET + ["sandeli"]).map(func(m: String) -> Array: return ["pullo:" + m, {}]), 9, Vector3(0, 0.095, 0), 0.085, 0.16],
		"limut": [[["limu:jaffis", {}], ["limu:kolaa", {}], ["limu:jaffis", {"auki": true, "taso": 0.45}], ["muovi:jaffis", {}], ["muovi:kolaa", {}], ["muovi:jaffis", {"auki": true, "taso": 0.4}]], 6, Vector3(0, 0.15, 0), 0.125, 0.18],
		"viinat": [[["viina:kossu", {}], ["viina:kossu", {"auki": true, "taso": 0.35}], ["viina:jallu", {}], ["viina:minttu", {}], ["viina:rommi", {}], ["viski:viski", {}], ["viina:pontikka", {}]], 7, Vector3(0, 0.13, 0), 0.105, 0.16],
		"viinit": [[["viini:viini", {}], ["viini:viini", {"auki": true, "taso": 0.0}], ["viini:kotiviini", {}], ["kuohu:skumppa", {}], ["kuohu:skumppa", {"auki": true}]], 5, Vector3(0, 0.15, 0), 0.125, 0.16],
		"korkit": [(Juomat.OLUET + ["sandeli"]).map(func(m: String) -> Array: return ["pullo:" + m, {}]), 9, Vector3(0, 0.19, 0), 0.05, 1.2],
	}
	for nimi: String in sarjat:
		if not vain.is_empty() and not vain.has(nimi):
			continue
		var q: Array = sarjat[nimi]
		await _sarja(out, nimi, q[0], q[1], q[2], q[3], q[4])
	if vain.is_empty() or vain.has("kallistus"):
		await _kallistus(out)
	if vain.is_empty() or vain.has("rivi"):
		await _rivit(out)
	print("JUOMAT %s: %d vikaa" % ["OK" if _viat == 0 else "VIKA", _viat])
	get_tree().quit(0 if _viat == 0 else 1)


## Verkon todelliset mitat vastaavat MUODOT-taulua: ote ja hyllyt luottavat siihen.
func _mitat() -> void:
	for laji: String in ["tolkki:kontio", "pullo:koffi", "limu:jaffis", "viina:kossu", "viski:viski", "viini:viini", "kuohu:skumppa", "muovi:kolaa"]:
		var n := Juomat.tee(laji)
		var a := AABB()
		var eka := true
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var b := mi.mesh.get_aabb()
			a = b if eka else a.merge(b)
			eka = false
		var r := maxf(a.size.x, a.size.z) / 2.0
		var ok := absf(r - Juomat.sade(laji)) < 0.001 and absf(a.end.y - Juomat.korkeus(laji)) < 0.0015 and absf(a.position.y) < 0.0005
		print("JUOMA %s %s: r %.4f (%.4f), h %.4f (%.4f), pohja %.4f" % ["OK" if ok else "VIKA", laji, r, Juomat.sade(laji), a.end.y, Juomat.korkeus(laji), a.position.y])
		_viat += 0 if ok else 1
		n.free()
	for q: Array in [["tolkki:kontio", {}], ["tolkki:kontio", {"auki": true}], ["tolkki:kontio", {"tila": 1}], ["tolkki:koffi", {"tila": 2}], ["tolkki:kontio", {"auki": true, "seg": 14}],
			["pullo:koffi", {}], ["pullo:koffi", {"auki": true}], ["pullo:koffi", {"seg": 14}], ["limu:jaffis", {}], ["viina:kossu", {}], ["viina:rommi", {"auki": true}], ["viini:viini", {}],
			["viini:viini", {"auki": true}], ["viski:viski", {}], ["kuohu:skumppa", {}], ["kuohu:skumppa", {"auki": true}], ["muovi:kolaa", {}]]:
		_umpi(q[0], q[1], true)
		_umpi(q[0], q[1], false)
	var sandels := preload("res://scripts/laavu_porukka.gd").sandels()
	_umpi("Sandels 0,5 l", {}, true, sandels)
	sandels.free()


## Kansi, korkki ja pohja peittävät: akselin vierestä katsottuna uloin kolmio näyttää etupuolensa. Nurin kääntynyt levy
## karsiutuu piirrossa, ja esineestä näkyy läpi (tölkin kansi oli näin auki).
func _umpi(laji: String, o: Dictionary, yla: bool, valmis: Node3D = null) -> void:
	var n := valmis if valmis != null else Juomat.tee(laji, o)
	var s := 1.0 if yla else -1.0
	for p: Vector2 in [Vector2(0.0008, 0.0011), Vector2(-0.006, 0.0007), Vector2(0.0141, 0.0012), Vector2(-0.0146, -0.0021)]:  # kaksi viimeistä tölkin korvan vieressä
		var paras := -INF
		var etu := false
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var v := mi.mesh.get_faces()
			for k in range(0, v.size(), 3):
				if not Geometry2D.point_is_inside_triangle(p, Vector2(v[k].x, v[k].z), Vector2(v[k + 1].x, v[k + 1].z), Vector2(v[k + 2].x, v[k + 2].z)):
					continue
				var nor := (v[k + 2] - v[k]).cross(v[k + 1] - v[k]).normalized()
				if absf(nor.y) < 0.05:
					continue
				var y := v[k].y - (nor.x * (p.x - v[k].x) + nor.z * (p.y - v[k].z)) / nor.y
				if y * s > paras + 0.00002:
					paras = y * s
					etu = nor.y * s > 0.0
				elif y * s > paras - 0.00002:
					etu = etu or nor.y * s > 0.0
		if not etu:
			_viat += 1
			print("JUOMA VIKA %s %s: %s on nurin kohdassa %s (y %.4f)" % [laji, o, "kansi" if yla else "pohja", p, paras * s])
			break
	if valmis == null:
		n.free()


func _valot() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.42, 0.44, 0.44)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.9, 1.0)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var taivas := Sky.new()
	taivas.sky_material = ProceduralSkyMaterial.new()
	env.sky = taivas
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var au := DirectionalLight3D.new()
	au.rotation_degrees = Vector3(-42, -34, 0)
	au.light_energy = 1.15
	au.shadow_enabled = true
	au.directional_shadow_max_distance = 6.0
	add_child(au)
	var lattia := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(6, 6)
	lattia.mesh = pl
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.50, 0.38, 0.27)
	m.roughness = 0.7
	lattia.material_override = m
	add_child(lattia)
	_cam = Camera3D.new()
	_cam.fov = 24.0
	_cam.near = 0.02
	add_child(_cam)
	_cam.current = true


func _sarja(out: String, nimi: String, lajit: Array, sar: int, kohta: Vector3, vali: float, korkeus: float) -> void:
	var juuri := Node3D.new()
	add_child(juuri)
	var riveja := ceili(lajit.size() / float(sar))
	for i in lajit.size():
		var n := Juomat.tee(lajit[i][0], lajit[i][1])
		var rv := i / sar
		var nr := mini(sar, lajit.size() - rv * sar)
		n.position = Vector3((i % sar - (nr - 1) / 2.0) * vali, 0, -rv * 0.16)
		n.rotation.y = -n.position.x * 0.5
		juuri.add_child(n)
		if riveja > 1 and rv > 0:
			n.position.y = 0.09
	var lev := sar * vali + 0.03
	var et := lev / 2.0 / tan(deg_to_rad(_cam.fov / 2.0)) / 1.72
	_cam.position = kohta + Vector3(0, korkeus, 1).normalized() * et + Vector3(0, 0.045 * (riveja - 1), 0)
	_cam.look_at(kohta + Vector3(0, 0.045 * (riveja - 1), 0))
	await _kuva(out, nimi)
	juuri.queue_free()


## Pinta pysyy vaakasuorassa: pullo pystyssä, kallellaan ja kyljellään.
func _kallistus(out: String) -> void:
	var juuri := Node3D.new()
	add_child(juuri)
	for i in 5:
		var n := Juomat.tee(["limu:jaffis", "viina:jallu", "pullo:kontio", "limu:kolaa", "viina:kossu"][i], {"auki": true, "taso": 0.5})
		n.position = Vector3((i - 2) * 0.24 - 0.05, 0.12, 0)
		n.rotation.z = -[0.0, 0.5, 0.9, 1.3, PI / 2.0][i]
		juuri.add_child(n)
	_cam.position = Vector3(0, 0.2, 1.7)
	_cam.look_at(Vector3(0, 0.16, 0))
	await _kuva(out, "kallistus")
	juuri.queue_free()


func _rivit(out: String) -> void:
	var juuri := Node3D.new()
	add_child(juuri)
	var lajit: Array = []
	var paikat: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for r in 2:
		for i in 22:
			lajit.append(["viina:kossu", "viina:jallu", "viina:minttu", "viina:rommi", "viski:viski", "viini:viini", "kuohu:skumppa"][rng.randi() % 7])
			paikat.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)), Vector3((i - 10.5) * 0.1, r * 0.36, 0)))
	Juomat.hylly(juuri, lajit, paikat)
	for t in 3:
		var o: Array = []
		for i in 14:
			for z in 2:
				o.append(Transform3D(Basis(Vector3.UP, 0.4 * sin(i * 5.0 + t)), Vector3((i - 6.5) * 0.068 + (t - 1) * 0.0, t * 0.1155, 0.35 - z * 0.068)))
		Juomat.rivi(juuri, "tolkki:" + ["kontio", "olvo", "koffi"][t], o)
	_cam.position = Vector3(0, 0.55, 3.2)
	_cam.look_at(Vector3(0, 0.32, 0))
	await _kuva(out, "rivi")
	juuri.queue_free()


func _kuva(out: String, nimi: String) -> void:
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, nimi])
