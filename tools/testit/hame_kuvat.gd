extends Node3D
## Laskostettu hame (scripts/hame.gd) jokaisella hameen käyttäjällä: seisoo edestä, sivulta ja takaa, ja kävely neljässä
## vaiheessa. Mittaa, kuinka paljon lantio ja reidet tulevat kankaan läpi (HAME-rivit). Ajo:
## tools/testit/aja.sh tscn tools/testit/hame_kuvat.tscn

const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const B := preload("res://scripts/build.gd")
const LAPI := 0.012  # m: tätä syvempi läpitulo on vika

var out := "user://hame"
var cam: Camera3D
var vain := ""  # --hahmo=<nimi>: vain tämä hahmo


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--hahmo="):
			vain = a.trim_prefix("--hahmo=")
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.72, 0.78, 0.84)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.environment.ambient_light_energy = 0.6
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	B.mesh(self, B.boxm(Vector3(20, 0.1, 20)), Vector3(0, -0.05, 0), Color(0.5, 0.5, 0.52))
	cam = Camera3D.new()
	add_child(cam)
	_run.call_deferred()


func _run() -> void:
	var sotku := {"model": "female", "shirt": Color(0.24, 0.4, 0.26), "pants": Color(0.24, 0.4, 0.26), "shoes": Color(0.1, 0.09, 0.08),
		"shoe": "kavelykenka", "hair": "", "perm_col": Color(0.42, 0.28, 0.18), "hair_color": Color(0.42, 0.28, 0.18), "height": 1.64,
		"skin": Color(1.0, 0.88, 0.8), "bulk": 0.2, "belly": 0.15, "skirt": Color(0.24, 0.4, 0.26), "shorts_y": 0.62, "bare_skin": Color(0.9, 0.78, 0.7)}
	var hahmot := {
		"mummo": Looks.MUMMOT[2],
		"sotku": sotku,
		"valittaja": load("res://scripts/rikos/omakotitalo.gd").VALITTAJA_LOOK,
		"hilma": load("res://scripts/teatteri_game.gd").ACTORS.hilma.look,
		"kylalainen": {"model": "female", "shirt": Color(0.3, 0.33, 0.45), "pants": Color(0.22, 0.25, 0.34), "shoes": Color(0.2, 0.14, 0.1), "stripes": false,
			"hair": "Hair_Buns", "hair_color": Color(0.5, 0.38, 0.22), "mpfb_shirt": "long", "mpfb_pants": "long", "skirt": Color(0.26, 0.28, 0.38), "skirt_long": true},
	}
	for nimi: String in hahmot:
		if vain != "" and nimi != vain:
			continue
		if (hahmot[nimi] as Dictionary).is_empty():
			print("TESTI VIKA hame: %s puuttuu" % nimi)
			continue
		var c: Node3D = Looks.make(self, hahmot[nimi])
		c.rotation.y = PI  # kasvot +Z:aan, kameraan päin
		c.play("Idle", 0.0)
		for i in 12:
			await get_tree().process_frame
		_mittaa(nimi, "Idle", c)
		for k: Array in [["edesta", Vector3(0.2, 0.75, 1.9)], ["sivulta", Vector3(1.9, 0.75, 0.2)], ["takaa", Vector3(-0.6, 0.9, -1.8)]]:
			await _shot("%s_%s" % [nimi, k[0]], k[1], Vector3(0, 0.72, 0))
		c.play("Walk", 0.0)
		for v in 4:
			c.anim.seek(c.anim_length("Walk") * v / 4.0, true)
			c.anim.speed_scale = 0.0
			for i in 3:
				await get_tree().process_frame
			_mittaa(nimi, "Walk %d/4" % v, c)
			await _shot("%s_kavely%d" % [nimi, v], Vector3(1.4, 0.7, 1.2), Vector3(0, 0.68, 0))
		c.anim.speed_scale = 1.0
		c.play("Sitting_Idle", 0.0)
		for i in 12:
			await get_tree().process_frame
		_mittaa(nimi, "istuu", c)
		await _shot("%s_istuu" % nimi, Vector3(1.4, 0.9, 1.6), Vector3(0, 0.6, 0.1))
		c.queue_free()
		await get_tree().process_frame
	get_tree().quit()


## Vartalon pinta (lantio ja jalat, vaatteen pöyhennys mukana) hameen sisällä: pisteestä normaalin suuntaan lähtevän säteen
## pitää osua hameeseen. Läpitulon syvyys on matka takaisin hameen pintaan. Vyötärönauhan ja helman väli, helman reuna pois.
func _mittaa(nimi: String, missa: String, c: Node3D) -> void:
	var h: MeshInstance3D = c.find_child("Hame", true, false)
	if h == null:
		print("TESTI VIKA hame puuttuu: %s" % nimi)
		return
	var kangas := _nahka(c, h, Vector2.ZERO, [])
	var ix: PackedInt32Array = h.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	var faces := PackedVector3Array()
	for i in ix:
		faces.append(kangas[0][i])
	var tm := TriangleMesh.new()
	tm.create_from_faces(faces)
	var paita: Variant = c.body_mat.get_shader_parameter("shirt_puff")
	var housut: Variant = c.body_mat.get_shader_parameter("pants_puff")
	var iho := _nahka(c, c.body_mi, Vector2(paita if paita != null else 0.022, housut if housut != null else 0.014),
		["pelvis", "spine_01", "thigh_l", "thigh_r"])
	var y1 := INF
	var y0 := -INF
	for v: Vector3 in kangas[0]:
		y0 = maxf(y0, v.y)
	for i in range(kangas[0].size() * 3 / 4, kangas[0].size()):  # alimmat rivit
		y1 = minf(y1, kangas[0][i].y)
	var pahin := 0.0
	var kohta := Vector3.ZERO
	var ulkona := 0
	var n := 0
	for i in iho[0].size():
		var p: Vector3 = iho[0][i]
		var d: Vector3 = iho[1][i]
		if p.y > y0 - 0.03 or p.y < y1 + 0.1:
			continue
		if missa == "istuu":  # reiden yläpinta: kangas on yläpuolella
			if d.y < 0.5:
				continue
			d = Vector3.UP
		else:
			d.y = 0.0
			if d.length() < 0.3:
				continue
			d = d.normalized()
		n += 1
		if not tm.intersect_ray(p, d).is_empty():
			continue
		var takaisin: Dictionary = tm.intersect_ray(p, -d)
		var syva: float = p.distance_to(takaisin.position) if not takaisin.is_empty() else 0.0
		if syva > 0.08:
			continue  # säde meni helman aukosta (polvi hameen ulkopuolella) ja osui vastakkaiseen kankaaseen: ei läpituloa
		ulkona += 1
		if syva > pahin:
			pahin = syva
			kohta = p
	print("HAME %s %s: vartalosta hameen läpi %d / %d pistettä, syvin %.0f mm %s" % [nimi, missa, ulkona, n, pahin * 1000.0, kohta.snappedf(0.01)])
	if pahin > LAPI:
		print("TESTI VIKA hame: %s %s vartalo läpi %.0f mm" % [nimi, missa, pahin * 1000.0])


## Luustoon sidotun verkon pisteet ja normaalit nykyasennossa luuston avaruudessa: [pisteet, normaalit]. luut = vain näiden pisteet.
func _nahka(c: Node3D, mi: MeshInstance3D, puff: Vector2, luut: Array) -> Array:
	var src: Dictionary = Pose._src_arrays(mi)
	var sk: Skeleton3D = c.skeleton
	var m: Array[Transform3D] = []
	var nimet: Array[String] = []
	for b in mi.skin.get_bind_count():
		m.append(Pose._bind_mat(sk, mi.skin, b))
		var nm := str(mi.skin.get_bind_name(b))
		nimet.append(nm if nm != "" else sk.get_bone_name(mi.skin.get_bind_bone(b)))
	var per: int = src.per
	var pisteet := PackedVector3Array()
	var normaalit := PackedVector3Array()
	for v in src.vs.size():
		var best := 0
		var p := Vector3.ZERO
		var q := Vector3.ZERO
		for k in per:
			var w: float = src.bw[v * per + k]
			if w > src.bw[v * per + best]:
				best = k
			if w > 0.0:
				p += (m[src.bi[v * per + k]] * src.vs[v]) * w
				q += (m[src.bi[v * per + k]].basis * src.ns[v]) * w
		if not luut.is_empty() and not nimet[src.bi[v * per + best]] in luut:
			continue
		q = q.normalized()
		var luokka := roundi(src.cs[v].r * 4.0) if not luut.is_empty() and src.cs.size() == src.vs.size() else 0
		pisteet.append(p + q * (puff.x if luokka == 1 else puff.y if luokka == 2 else 0.0))
		normaalit.append(q)
	return [pisteet, normaalit]


func _shot(nimi: String, at: Vector3, to: Vector3) -> void:
	cam.fov = 45.0
	cam.look_at_from_position(at, to)
	cam.current = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(nimi + ".png"))
	print("HAME_KUVAT kuva ", nimi)
