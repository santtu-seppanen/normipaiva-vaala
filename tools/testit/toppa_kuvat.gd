extends Node3D
## Toppatakki, pystykaulus ja kintaat (scripts/toppatakki.gd): aikuiset, lapset ja poliisin talvitakki edestä, sivulta, takaa ja
## läheltä sekä asennot (kävely, kyykky, vilkutus). Tarkistaa, että takin pinta on ihon ulkopuolella ja pisteet ovat ehjiä.
## Ajo: tools/testit/aja.sh tscn tools/testit/toppa_kuvat.tscn [-- --vain=mies]

const Looks := preload("res://scripts/looks.gd")
const Hame := preload("res://scripts/hame.gd")
const IRTI_SAUMA := 0.002  # helman sisään jäävä paita
const IRTI := 0.006  # takin pinta vähintään näin kaukana ihosta (m) lepoasennossa, pääntien aluetta lukuun ottamatta

var vikoja := 0
var _out := "user://toppa_kuvat"
var _cam: Camera3D


func _ready() -> void:
	var vain := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.trim_prefix("--vain=")
		elif not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.6, 0.66, 0.72)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.86, 0.96)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 150, 0)
	sun.shadow_enabled = true
	add_child(sun)
	_cam = Camera3D.new()
	add_child(_cam)
	_cam.current = true
	var asut := {
		"mies": {"model": "male", "height": 1.78, "belly": 0.2, "shirt": Color(0.07, 0.1, 0.24), "pants": Color(0.12, 0.12, 0.15), "hair": "Hair_SimpleParted",
			"toppa": {"kaarroke": Color(0.42, 0.1, 0.4), "raita": Color(0.05, 0.5, 0.52)}, "kintaat": Color(0.1, 0.1, 0.12)},
		"nainen": {"model": "female", "height": 1.67, "shirt": Color(0.5, 0.08, 0.1), "pants": Color(0.12, 0.12, 0.15), "hair": "Hair_Long",
			"toppa": {}, "kintaat": Color(0.8, 0.78, 0.72)},
		"poika": {"model": "male", "height": 1.32, "bulk": -0.85, "shoulders": -0.8, "shirt": Color(0.1, 0.35, 0.85), "pants": Color(0.15, 0.16, 0.22), "hair": "Hair_Buzzed", "shoe": "kuukenka",
			"toppa": {"paksuus": 0.030, "kaarroke": Color(0.95, 0.78, 0.1), "raita": Color(0.85, 0.12, 0.12)}, "kintaat": Color(0.85, 0.12, 0.12)},
		"tytto": {"model": "female", "height": 1.28, "bulk": -0.85, "shoulders": -0.8, "shirt": Color(0.9, 0.3, 0.55), "pants": Color(0.15, 0.16, 0.22), "hair": "Hair_Long", "shoe": "kuukenka",
			"toppa": {"paksuus": 0.030, "kaarroke": Color(0.1, 0.6, 0.62), "raita": Color(0.95, 0.9, 0.85)}, "kintaat": Color(0.1, 0.6, 0.62)},
		"mummo": {"model": "female", "shirt": Color(0.45, 0.3, 0.42), "pants": Color(0.3, 0.25, 0.22), "shoes": Color(0.2, 0.14, 0.1), "shoe": "kavelykenka", "hair": "",
			"perm": Color(0.93, 0.92, 0.9), "hair_color": Color(0.85, 0.85, 0.83), "height": 1.56, "skin": Color(1.0, 0.9, 0.86), "bulk": 0.35, "belly": 0.3,
			"shoulders": -0.4, "muscle": -1.0, "paita": "tyotakki", "kintaat": Color(0.13, 0.08, 0.07), "huivi": Color(0.5, 0.1, 0.14), "mpfb_shirt": "long", "mpfb_pants": "long"},
		"poliisi": preload("res://scripts/ratsia.gd").talviasu(),
	}
	for nimi: String in asut:
		if vain != "" and nimi != vain:
			continue
		var t0 := Time.get_ticks_usec()
		var c := Looks.make(self, asut[nimi])
		print("AIKA %s %.0f ms" % [nimi, (Time.get_ticks_usec() - t0) / 1000.0])
		if nimi == "mummo":  # kuten penkkarit_game.gd
			Looks.add_perm(c, Color(0.93, 0.92, 0.9), 1.56 / 1.8, true)
			Looks.add_felt_hat(c, Color(0.35, 0.2, 0.25), 1.56 / 1.8)
			Hame.takki(c, Color(0.45, 0.3, 0.42), true)
		await _hahmo(nimi, c, float((asut[nimi] as Dictionary).get("height", 1.8)))
		c.free()
	print("TESTI valmis, vikoja %d" % vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)


func _hahmo(nimi: String, c: Node3D, h: float) -> void:
	_pinta(nimi, c)
	for asento: String in ["Idle", "Walk", "Crouch_Idle"]:
		c.play(asento, 0.0)
		for i in 20:
			await get_tree().process_frame
		var lista := {"etu": Vector3(0, 0, -1), "sivu": Vector3(1, 0, -0.15), "taka": Vector3(-0.3, 0, 1)} if asento == "Idle" else {"etu": Vector3(-0.6, 0, -1)}
		for s: String in lista:
			await _kuva("%s_%s_%s" % [nimi, asento, s], Vector3(0, h * 0.55, 0), (lista[s] as Vector3).normalized(), h * 1.75, 36.0)
	c.play("Idle", 0.0)
	var sh: Vector3 = c.bone_position("upperarm_r")
	c.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", sh + Vector3(0.22 * signf(sh.x), 0.45 * h / 1.8, -0.12), sh + Vector3(0.5 * signf(sh.x), -0.3, 0.2))
	c.set_open_hand("r", 1.0)
	for i in 20:
		await get_tree().process_frame
	await _kuva("%s_vilkutus" % nimi, Vector3(0, h * 0.68, 0), Vector3(-0.3, 0.1, -1).normalized(), h * 1.1, 40.0)
	await _kuva("%s_kaulus" % nimi, Vector3(0, h * 0.82, 0), Vector3(-0.5, 0.25, -1).normalized(), h * 0.5, 40.0)
	await _kuva("%s_kasi" % nimi, c.bone_position("hand_l"), Vector3(-0.5, 0.25, -1).normalized(), h * 0.4, 40.0)


## Takin pisteiden etäisyys ihosta lepoasennossa ja rikkinäiset pisteet.
func _pinta(nimi: String, c: Node3D) -> void:
	var takki: MeshInstance3D = c.get("_top_mi")
	var iho: MeshInstance3D = c.get("body_mi")
	var sk: Skeleton3D = c.skeleton
	var tm := iho.mesh.generate_triangle_mesh()
	var kaula := sk.get_bone_global_rest(sk.find_bone("neck_01")).origin
	var arr := takki.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var pienin := INF
	var paikka := Vector3.ZERO
	var rikki := 0
	# Mummon takissa paita kapenee vyötärösaumassa helman sisään (cloth_fit.gd shirt_in_skirt): siellä se ei näy, joten riittää,
	# ettei se mene ihoon.
	var helma := sk.find_child("Talvitakinhelma", true, false) as MeshInstance3D
	var sauma: float = helma.mesh.get_meta("vyo")[0] + 0.04 if helma != null else -INF
	for i in v.size():
		if not v[i].is_finite() or not n[i].is_finite():
			rikki += 1
			continue
		if v[i].distance_to(kaula) < 0.17:
			continue
		var r := tm.intersect_ray(v[i], -n[i])
		if r.is_empty():
			continue
		var d := v[i].distance_to(r.position)
		if v[i].y < sauma:
			d += IRTI - IRTI_SAUMA
		if (r.position as Vector3 - v[i]).dot(r.normal) < 0.0 and d < pienin:
			pienin = d
			paikka = v[i]
	print("TOPPA %s: takki ihosta vähintään %.1f mm (%s), rikkinäisiä pisteitä %d, pisteitä %d" % [nimi, pienin * 1000.0, paikka.snapped(Vector3.ONE * 0.01), rikki, v.size()])
	if rikki > 0 or pienin < IRTI:
		vikoja += 1
		print("TESTI VIKA %s: takin pinta" % nimi)


func _kuva(nimi: String, kohde: Vector3, suunta: Vector3, matka: float, fov: float) -> void:
	_cam.position = kohde + suunta * matka
	_cam.look_at(kohde)
	_cam.fov = fov
	await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").kuva(self, _out.path_join("toppa_%s.png" % nimi))
