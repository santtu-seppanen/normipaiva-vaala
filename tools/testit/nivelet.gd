extends Node3D
## Nivelrajat (scripts/nivelet.gd, docs/nivelet.md): käy läpi kaikki animaatiot Quaterniuksen ja MPFB-hahmoilla 0,1 s
## välein ja mittaa jokaisen rajatun luun kulmat (koukistus, sivu, kierto) lepoasennosta.
## - NIVEL-rivit: luun pienin ja suurin kulma kaikista animaatioista (ja animaatio, josta ääripää tuli).
## - NIVELYLI-rivit: animaatio, luu ja suurin ylitys rajoista.
## - Rajauskoe: jokaisen ruudun rajauksen jälkeen ylityksiä ei saa jäädä (TESTI VIKA).
## - Mahdottomat asennot (TAPAUS-rivit): IK ja ohitukset, jotka vievät polven taaksepäin, kyynärpään väärin päin, pään
##   ympäri, ranteen kieroon ja sormen taaksepäin. Ennen (vapaat_nivelet) ja jälkeen rajauksen: ylitykset, käden tai
##   jalan siirtymä kohteesta ja kuvat nivelet_<tapaus>.png (vasen pari ennen, oikea jälkeen; edestä ja sivulta).
## Ajo: tools/testit/aja.sh tscn tools/testit/nivelet.tscn [kansio]

const Looks := preload("res://scripts/looks.gd")
const Nivelet := preload("res://scripts/nivelet.gd")
const Pose := preload("res://scripts/pose.gd")

const STEP := 0.1
var vika := 0
var out := "user://nivelet"
var cam: Camera3D


## Asusteiden kiinnityksen luvut (mpfb_rig.gd MODEL_ORIGINS) vastaavat vanhoja malleja, jotka eivät ole vientipaketissa.
func _origot() -> void:
	const Mpfb := preload("res://scripts/mpfb_rig.gd")
	for sex: String in Mpfb.MODEL_ORIGINS:
		var s: Node = load("res://assets/characters/Superhero_%s_FullBody.gltf" % sex.capitalize()).instantiate()
		var sk: Skeleton3D = s.find_children("*", "Skeleton3D")[0]
		for b: String in Mpfb.CORE_BONES:
			var ero: float = sk.get_bone_global_rest(sk.find_bone(b)).origin.distance_to(Mpfb.MODEL_ORIGINS[sex][b])
			if ero > 0.0005:
				print("TESTI VIKA MODEL_ORIGINS %s %s poikkeaa mallista %.1f mm" % [sex, b, ero * 1000.0])
				vika += 1
		s.free()


func _ready() -> void:
	var hahmot := [["quaternius", {"mpfb": false}], ["mpfb_mies", Looks.player()], ["mpfb_nainen", {"model": "female"}]]
	var chars := []
	for i in hahmot.size():
		var ch: Node3D = Looks.make(self, hahmot[i][1])
		ch.position = Vector3(i * 2.0, 0, 0)
		ch.play("Idle", 0.0)
		chars.append(ch)
	for i in 4:
		await get_tree().process_frame
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	_origot()
	for i in hahmot.size():
		_mittaa(chars[i], hahmot[i][0])
		await get_tree().process_frame
	_aika(chars[1])
	_valot()
	for i in hahmot.size():
		for ch: Node3D in chars:
			ch.visible = ch == chars[i]
		await _tapaukset(chars[i], hahmot[i][0], i < 2)
		await _syonti(chars[i], hahmot[i][0], i < 2)
	print("TESTI valmis" if vika == 0 else "TESTI VIKA nivelissä %d vikaa" % vika)
	get_tree().quit()


func _mittaa(ch: Node3D, rig: String) -> void:
	ch.set_process(false)
	var sk: Skeleton3D = ch.skeleton
	var frs := Nivelet.frames(ch)
	var ap: AnimationPlayer = ch.anim
	var lo := {}  # luu -> [Vector3 min, Vector3 max, [anim min x,y,z], [anim max x,y,z]]
	var yli := {}  # anim -> {luu: [laji, ylitys]}
	for an: String in ap.get_animation_list():
		if an == "RESET" or "/" in an and an.ends_with("RESET"):
			continue
		var length := ap.get_animation(an).length
		ap.play(an, 0.0)
		var t := 0.0
		while t <= length + 0.001:
			ap.seek(t, true)
			for i: int in frs:
				var fr: Dictionary = frs[i]
				var q := sk.get_bone_pose_rotation(i)
				var a := Nivelet.angles(fr, q)
				var nm: String = fr.name
				if not lo.has(nm):
					lo[nm] = [a, a, [an, an, an], [an, an, an]]
				var e: Array = lo[nm]
				for k in 3:
					if a[k] < (e[0] as Vector3)[k]:
						e[0][k] = a[k]
						e[2][k] = an
					if a[k] > (e[1] as Vector3)[k]:
						e[1][k] = a[k]
						e[3][k] = an
				var ex := Nivelet.excess(fr, q)
				if not ex.is_empty():
					if not yli.has(an):
						yli[an] = {}
					for laji: String in ex:
						var v: float = ex[laji]
						var key: String = nm + " " + laji
						if not yli[an].has(key) or absf(v) > absf(yli[an][key]):
							yli[an][key] = v
				# Rajauskoe: rajauksen jälkeen ei ylityksiä.
				var q2 := Nivelet.clamp_rot(fr, q)
				var ex2 := Nivelet.excess(fr, q2)
				for laji: String in ex2:
					if absf(float(ex2[laji])) > 1.0:
						print("TESTI VIKA rajaus %s %s %s %.1f t=%.1f %s jää yli %.1f°" % [rig, an, nm, 0.0, t, laji, ex2[laji]])
						vika += 1
			t += STEP
	var names := lo.keys()
	names.sort()
	for nm: String in names:
		var e: Array = lo[nm]
		var mn: Vector3 = e[0]
		var mx: Vector3 = e[1]
		print("NIVEL %s %-14s koukistus %6.0f..%-5.0f sivu %5.0f..%-5.0f kierto %5.0f..%-5.0f (%s/%s, %s/%s, %s/%s)" % [rig, nm,
			mn.x, mx.x, mn.y, mx.y, mn.z, mx.z, e[2][0], e[3][0], e[2][1], e[3][1], e[2][2], e[3][2]])
	for an: String in yli:
		var parts := []
		for key: String in yli[an]:
			parts.append("%s %+.0f" % [key, yli[an][key]])
		print("NIVELYLI %s %s: %s" % [rig, an, ", ".join(parts)])


func _valot() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.6, 0.65)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.72)
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 150, 0)
	sun.shadow_enabled = true
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = 40.0
	cam.near = 0.02
	add_child(cam)
	cam.current = true


## Mahdottomat asennot hahmon avaruudessa (malli katsoo -Z:aan, oikea = +X). [nimi, valmistelu, tarkistettavat luut,
## kärkiluu ja kohde (IK) tai null, kuvan keskiluu ja koko].
func _tapaukset(ch: Node3D, rig: String, kuvat: bool) -> void:
	var h: float = ch.skeleton.get_bone_global_pose(ch.skeleton.find_bone("Head")).origin.y / 1.6
	var cases := [
		["kyynarpaa_vaarin", func() -> void:
			ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", Vector3(0.22, 1.02, 0.22) * h, Vector3(0.3, 1.2, -0.8) * h),
			["upperarm_r", "lowerarm_r", "hand_r"], ["hand_r", Vector3(0.22, 1.02, 0.22) * h], "lowerarm_r", 0.9],
		["kyynarpaa_90_taakse", func() -> void:
			ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", Vector3(0.24, 1.05, 0.06) * h, Vector3(0.24, 1.25, -1.0) * h),
			["upperarm_r", "lowerarm_r", "hand_r"], ["hand_r", Vector3(0.24, 1.05, 0.06) * h], "lowerarm_r", 0.7],
		["polvi_taakse", func() -> void:
			ch.set_ik("leg_r", "thigh_r", "calf_r", "foot_r", Vector3(0.12, 0.45, -0.45) * h, Vector3(0.12, 0.5, 1.0) * h),
			["thigh_r", "calf_r", "foot_r"], ["foot_r", Vector3(0.12, 0.45, -0.45) * h], "calf_r", 1.2],
		["polvi_sivulle", func() -> void:
			ch.set_ik("leg_r", "thigh_r", "calf_r", "foot_r", Vector3(-0.05, 0.55, -0.15) * h, Vector3(1.5, 0.6, 0.3) * h),
			["thigh_r", "calf_r", "foot_r"], ["foot_r", Vector3(-0.05, 0.55, -0.15) * h], "calf_r", 1.2],
		["pää_ympäri", func() -> void:
			ch.set_override("neck_01", Vector3.UP, deg_to_rad(120.0))
			ch.set_override("Head", Vector3.UP, deg_to_rad(60.0)),
			["neck_01", "Head"], null, "Head", 0.6],
		["ranne_kieroon", func() -> void:
			ch.set_override("hand_r", Vector3.RIGHT, deg_to_rad(170.0))
			ch.set_override("hand_l", Vector3.FORWARD, deg_to_rad(100.0)),
			["hand_r", "hand_l"], null, "hand_r", 0.35],
		["sormi_taakse", func() -> void:
			ch.set_override("index_02_r", Vector3.FORWARD, deg_to_rad(-90.0))
			ch.set_override("middle_01_r", Vector3.FORWARD, deg_to_rad(-80.0)),
			["index_02_r", "middle_01_r"], null, "hand_r", 0.3],
	]
	for c: Array in cases:
		ch.clear_ik()
		ch.clear_overrides()
		ch.anim.play("Idle", 0.0)
		ch.anim.seek(0.0, true)
		(c[1] as Callable).call()
		var nimi: String = c[0]
		var imgs := []
		var rivi := []
		for vapaa in [true, false]:
			ch.vapaat_nivelet = vapaa
			ch.anim.seek(0.0, true)
			ch.refresh_pose()
			var m := Nivelet.mittaa(ch)
			var yl := []
			for b: String in c[2]:
				if m.has(b):
					for laji: String in m[b].ylitys:
						yl.append("%s %s %+.0f" % [b, laji, m[b].ylitys[laji]])
			var siirto := ""
			if c[3] != null:
				var tgt: Vector3 = ch.global_transform * (c[3][1] as Vector3)
				var p: Vector3 = ch.global_transform * (ch.model.transform * ch.skeleton.transform * ch.skeleton.get_bone_global_pose(ch.skeleton.find_bone(c[3][0])).origin)
				siirto = " kärki %.0f cm kohteesta" % (p.distance_to(tgt) * 100.0)
			rivi.append("%s: %s%s (korjattu %d luuta)" % ["ennen" if vapaa else "jälkeen", ", ".join(yl) if not yl.is_empty() else "ei ylityksiä", siirto, ch.nivel_korjaukset])
			if not vapaa and not yl.is_empty():
				for y: String in yl:
					var v := absf(float(y.split(" ")[-1]))
					if v > 1.0:
						print("TESTI VIKA tapaus %s %s jää yli: %s" % [rig, nimi, y])
						vika += 1
			if kuvat:
				var cc: Vector3 = ch.global_transform * (ch.model.transform * ch.skeleton.transform * ch.skeleton.get_bone_global_pose(ch.skeleton.find_bone(c[4])).origin)
				var size: float = c[5]
				# Edestä ja oikealta hieman takaa: kyynärpään ja polven taivutussuunta näkyy sivukuvasta.
				for v in [Vector3(0, 0, -1), Vector3(1, 0, 0.45)]:
					var dir: Vector3 = (ch.global_basis * v).normalized()
					cam.look_at_from_position(cc + dir * size * 1.6, cc, Vector3.UP)
					for k in 2:
						await get_tree().process_frame
					await load("res://tools/testit/ruutu.gd").piirra(self)
					imgs.append(get_viewport().get_texture().get_image())
		print("TAPAUS %s %s: %s" % [rig, nimi, " | ".join(rivi)])
		if kuvat:
			# 2 x 2: ylärivi ilman rajoja (edestä, sivulta), alarivi rajoilla.
			var w: int = imgs[0].get_width()
			var hh: int = imgs[0].get_height()
			var sheet := Image.create(w * 2, hh * 2, false, imgs[0].get_format())
			for i in imgs.size():
				var im: Image = imgs[i]
				sheet.blit_rect(im, Rect2i(0, 0, w, hh), Vector2i((i % 2) * w, (i / 2) * hh))
			DirAccess.make_dir_recursive_absolute(out)
			sheet.save_png(out.path_join("nivelet_%s_%s.png" % [rig, nimi]))
	ch.clear_ik()
	ch.clear_overrides()
	ch.vapaat_nivelet = false


## Rajauksen hinta: polven IK-ketju (sarana korjataan) ja yksittäinen luu.
func _aika(ch: Node3D) -> void:
	ch.anim.play("Idle", 0.0)
	ch.anim.seek(0.0, true)
	ch.set_ik("leg_r", "thigh_r", "calf_r", "foot_r", Vector3(0.12, 0.45, -0.45), Vector3(0.12, 0.5, 1.0))
	ch.vapaat_nivelet = true
	ch.refresh_pose()
	var sk: Skeleton3D = ch.skeleton
	var saved := []
	for b in ["thigh_r", "calf_r", "foot_r"]:
		saved.append(sk.get_bone_pose_rotation(sk.find_bone(b)))
	var n := 300
	var t0 := Time.get_ticks_usec()
	for k in n:
		for j in 3:
			sk.set_bone_pose_rotation(sk.find_bone(["thigh_r", "calf_r", "foot_r"][j]), saved[j])
		Nivelet.rajaa_ketju(ch, "thigh_r", "calf_r", "foot_r")
	var t1 := Time.get_ticks_usec()
	var fr: Dictionary = Nivelet.frames(ch)[sk.find_bone("neck_01")]
	var q := Quaternion(Vector3.UP, 2.0) * sk.get_bone_pose_rotation(sk.find_bone("neck_01"))
	for k in n:
		Nivelet.clamp_rot(fr, q)
	var t2 := Time.get_ticks_usec()
	print("NIVELAIKA ketju (rajattava) %.0f µs, luu (rajattava) %.0f µs" % [float(t1 - t0) / n, float(t2 - t1) / n])
	ch.clear_ik()
	ch.vapaat_nivelet = false


## Kuistin iltaruoan haukku (cutscene.gd kuisti_ilta, samat kaavat): istuva hahmo vie oikean käden suun eteen niin, että
## kämmen osoittaa ruokaan (set_ik_orient). Mittaa ranteen etäisyyden tavoitteesta ja käden suunnan virheen ennen ja jälkeen
## rajauksen (SYÖNTI-rivit); kuvat nivelet_<hahmo>_syonti_<ruoka>_<vaihe>.png.
func _syonti(ch: Node3D, rig: String, kuvat: bool) -> void:
	ch.clear_ik()
	ch.clear_overrides()
	ch.anim.play("Sitting_Idle", 0.0)
	ch.anim.seek(0.0, true)
	ch.refresh_pose()
	var fwd := -ch.global_basis.z
	var right := ch.global_basis.x
	var sh_r: Vector3 = ch.to_global(ch.bone_position("upperarm_r"))
	var head: Vector3 = ch.to_global(ch.bone_position("Head"))
	var mouth: Vector3 = head + fwd * 0.12 + Vector3(0, -0.06, 0)
	var rest: Vector3 = sh_r + fwd * 0.3 + Vector3(0, -0.16, 0) - right * 0.04
	for ruoka in ["kala", "makkara"]:
		var kala: bool = ruoka == "kala"
		for e: float in [0.0, 1.0]:
			var d: Vector3
			var f_ref: Vector3
			if kala:
				d = (-right + Vector3(0, 0.22, 0) - fwd * 0.08).normalized().slerp((-right + Vector3(0, 0.04, 0)).normalized(), e)
				f_ref = (fwd - Vector3(0, 0.2, 0)).lerp(fwd, e)
			else:
				var dir_rest := (fwd * 0.25 + Vector3(0, 0.8, 0) - right * 0.45).normalized()
				var bite_from: Vector3 = sh_r + fwd * 0.22 + Vector3(0, -0.12, 0)
				d = dir_rest.slerp((mouth - bite_from).normalized(), e)
				f_ref = (fwd - Vector3(0, 0.25, 0)).lerp(-right + Vector3(0, -0.15, 0), e)
			var f: Vector3 = (f_ref - d * f_ref.dot(d)).normalized()
			var n := d.cross(f).normalized()
			var palm_off := f * 0.07 + n * 0.03 - d * 0.03
			var r := 0.1
			var bite_at: Vector3 = mouth + fwd * 0.014 + Vector3(0, -0.012, 0) if kala else mouth
			var goal := rest.lerp(bite_at - d * r - palm_off, e)
			var pole: Vector3 = goal - f * 0.3 + right * 0.12 + Vector3(0, -0.12, 0)
			if kala:
				pole = goal - f * 0.2 + right * 0.2 + Vector3(0, -0.25, 0)
			ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", ch.to_local(goal), ch.to_local(pole))
			var gi := ch.global_basis.orthonormalized().inverse()
			var want: Basis = Pose.palm_on(gi * f, gi * n, false)
			ch.set_ik_orient("arm_r", want, 1.0)
			var rivi := []
			var imgs := []
			for vapaa in [true, false]:
				ch.vapaat_nivelet = vapaa
				ch.anim.seek(0.0, true)
				ch.refresh_pose()
				var hand: Vector3 = ch.to_global(ch.bone_position("hand_r"))
				var m := Nivelet.mittaa(ch)
				var yl := []
				for b in ["upperarm_r", "lowerarm_r", "hand_r"]:
					if m.has(b):
						for laji: String in m[b].ylitys:
							yl.append("%s %s %+.0f" % [b, laji, m[b].ylitys[laji]])
				rivi.append("%s: ranne %.1f cm tavoitteesta, %s (korjattu %d)" % ["ennen" if vapaa else "jälkeen",
					hand.distance_to(goal) * 100.0, ", ".join(yl) if not yl.is_empty() else "ei ylityksiä", ch.nivel_korjaukset])
				if not vapaa:
					if hand.distance_to(goal) > 0.02:
						print("TESTI VIKA syönti %s %s %.0f: ranne %.1f cm tavoitteesta" % [rig, ruoka, e, hand.distance_to(goal) * 100.0])
						vika += 1
					for y: String in yl:
						if absf(float(y.split(" ")[-1])) > 1.0:
							print("TESTI VIKA syönti %s %s %.0f jää yli: %s" % [rig, ruoka, e, y])
							vika += 1
				if kuvat:
					for v in [Vector3(0, 0, -1), Vector3(1, 0, 0)]:
						var dir: Vector3 = (ch.global_basis * v).normalized()
						var cc: Vector3 = (hand + head) * 0.5
						cam.look_at_from_position(cc + dir * 1.1 + Vector3(0, 0.1, 0), cc, Vector3.UP)
						for k in 2:
							await get_tree().process_frame
						await load("res://tools/testit/ruutu.gd").piirra(self)
						imgs.append(get_viewport().get_texture().get_image())
			print("SYÖNTI %s %s %s: %s" % [rig, ruoka, "haukku" if e > 0.5 else "lepo", " | ".join(rivi)])
			if kuvat:
				var w: int = imgs[0].get_width() / 2
				var hh: int = imgs[0].get_height() / 2
				var sheet := Image.create(w * 4, hh, false, imgs[0].get_format())
				for i in imgs.size():
					var im: Image = imgs[i]
					im.resize(w, hh, Image.INTERPOLATE_BILINEAR)
					sheet.blit_rect(im, Rect2i(0, 0, w, hh), Vector2i(i * w, 0))
				sheet.save_png(out.path_join("nivelet_%s_syonti_%s_%s.png" % [rig, ruoka, "haukku" if e > 0.5 else "lepo"]))
	ch.clear_ik()
	ch.vapaat_nivelet = false
