extends Node3D
## Pelaajan rannekello ja rannekoru (scripts/rannekello.gd, docs/rannekello.md): pelaaja saunassa (MPFB, alasti) ja
## vaatteissa, lähikuvat kellosta ylhäältä, sivulta, kämmenen puolelta ja ranteen suunnasta seisten (Idle) ja istuen
## (Sitting_Idle). Tulostaa RANNEKELLO-rivit: nauhan väli ihoon kulmittain (pienin ja suurin, mm) ja kellon kohta
## ranteen nivelestä.
## Ajo: tools/testit/aja.sh tscn tools/testit/rannekello.tscn

const Looks := preload("res://scripts/looks.gd")
const Cutscene := preload("res://scripts/cutscene.gd")
const Rannekello := preload("res://scripts/rannekello.gd")

var out := "user://rannekello"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	# Paljas ranne saunan asusta, kello pakotettuna: oikeassa saunassa kelloa ei ole (sauna_look "kello", V-234 f).
	var alasti: Dictionary = Cutscene.sauna_look(Looks.player())
	alasti["kello"] = true
	var looks: Array = [alasti, Looks.player()]
	var chars: Array = []
	for i in looks.size():
		var ch: Node3D = Looks.make(self, looks[i])
		ch.position = Vector3(i * 1.5, 0, 0)
		chars.append(ch)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 25, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.55, 0.6, 0.66)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.6, 0.6, 0.62)
	we.environment.ambient_light_energy = 0.7
	add_child(we)
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.near = 0.01
	add_child(cam)
	cam.current = true
	for k in 8:
		await get_tree().process_frame
	for i in chars.size():
		var ch: Node3D = chars[i]
		var w: Node = ch.skeleton.get_node_or_null("Rannekello")
		var b: Node = ch.skeleton.get_node_or_null("Rannekoru")
		print("RANNEKELLO %d: kello %s, koru %s" % [i, w != null, b != null])
		if w == null:
			print("TESTI VIKA: hahmolla %d ei ole rannekelloa" % i)
		for lr in ["_l", "_r"]:
			var p: Dictionary = Rannekello.profiili(ch, lr)
			if p.is_empty():
				continue
			var r: PackedFloat32Array = p.r
			print("RANNEKELLO %d%s ranne: selkä %.1f mm, kämmen %.1f mm, sivut %.1f / %.1f mm" % [i, lr, r[0] * 1000.0,
				r[Rannekello.N / 2] * 1000.0, r[Rannekello.N / 4] * 1000.0, r[3 * Rannekello.N / 4] * 1000.0])
	for an in ["Idle", "Sitting_Idle"]:
		for ch in chars:
			ch.play(an, 0.0)
		for k in 20:
			await get_tree().process_frame
		for i in chars.size():
			var ch: Node3D = chars[i]
			var wn: Node3D = ch.skeleton.get_node_or_null("Rannekello")
			if wn == null:
				continue
			var watch: Node3D = wn.get_child(0)
			var gt := watch.global_transform
			var c := gt.origin
			var up := gt.basis.y.normalized()
			var side := gt.basis.x.normalized()
			var along := gt.basis.z.normalized()
			var views := [["ylhaalta", up * 0.17 + along * -0.02], ["sivulta", side * 0.17 + up * 0.04],
				["kammen", -up * 0.17 + along * -0.03], ["toinen_sivu", -side * 0.17 + up * 0.04],
				["etaalta", up * 0.5 + along * -0.4 + side * 0.2]]
			for v in views:
				var off: Vector3 = v[1]
				var upv := along if absf(off.normalized().dot(along)) < 0.9 else up
				cam.look_at_from_position(c + off, c, upv)
				await _kuva("rannekello_%d_%s_%s" % [i, an, v[0]])
			# Rannekoru oikeassa ranteessa.
			var bn: Node3D = ch.skeleton.get_node_or_null("Rannekoru")
			if bn != null:
				var bt: Transform3D = (bn.get_child(0) as Node3D).global_transform
				cam.look_at_from_position(bt.origin + bt.basis.y.normalized() * 0.17 + bt.basis.x.normalized() * 0.08, bt.origin, bt.basis.z)
				await _kuva("rannekoru_%d_%s" % [i, an])
	print("TESTI valmis")
	get_tree().quit()


func _kuva(nimi: String) -> void:
	for k in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(nimi + ".png"))
	print("kuva ", nimi)
