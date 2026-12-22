extends Node3D
## Kehon omat läpimenot (scripts/lapimenot.gd) kaikissa animaatioissa: viisi hahmotyyppiä (Santtu m_norm, Helena f_bust,
## m_heavy, f_heavy ja Titty Twisterin tanssija f_strippari), jokaisesta animaatiosta 6 hetkeä. Kullekin animaatiolle suurin läpimeno ilman korjausta (ENNEN) ja
## korjauksen jälkeen (JALKEEN). Kuvat pahimmista (lapimeno_<n>_ennen/_jalkeen.png).
## Ajo: tools/testit/aja.sh tscn tools/testit/lapimenot.tscn
## LM_VAIN=<hahmon nro 0-4>:<animaatio> ajaa vain yhden ja tulostaa jokaisen hetken (LAPIMENOT_LOKI=1: haun oma tulos).

const Looks := preload("res://scripts/looks.gd")
const Cutscene := preload("res://scripts/cutscene.gd")
const Lapimenot := preload("res://scripts/lapimenot.gd")

var out := "user://lapimenot"


func _mm(lst: Array) -> float:
	var m := 0.0
	for s: String in lst:
		var parts := s.split(" ")
		m = maxf(m, float(parts[parts.size() - 2]))
	return m


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var santtu: Dictionary = load("res://scripts/mokki.gd").SANTTU_LOOK
	var looks := [Cutscene.sauna_look(santtu), Cutscene.sauna_look(Cutscene.HELENA),
		Cutscene.sauna_look(santtu.merged({"mpfb_kind": "m_heavy"}, true)),
		Cutscene.sauna_look(Cutscene.HELENA.merged({"mpfb_kind": "f_heavy"}, true)),
		Cutscene.sauna_look(Cutscene.HELENA.merged({"mpfb_kind": "f_strippari", "height": 1.7}, true))]
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 25, 0)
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
	cam.fov = 40.0
	add_child(cam)
	cam.current = true
	var worst := []  # [mm ennen, hahmo, animaatio, aika]
	var bad_after := 0
	for li in looks.size():
		var ch: Node3D = Looks.make(self, looks[li])
		# Ilman liiketyyliä (Helenan lookissa "tyyli"): testi mittaa animaatiot vartaloittain, ja asento lasketaan ajan
		# kulumatta (refresh_pose), jolloin tyylin häivytys ei etene ja se jäisi päälle muihinkin animaatioihin.
		ch.set_tyyli("")
		for k in 4:
			await get_tree().process_frame
		var names: PackedStringArray = ch.anim.get_animation_list()
		var vain := OS.get_environment("LM_VAIN").split(":")  # LM_VAIN=<hahmon nro>:<animaatio>: vain se, hetket eriteltyinä
		for an in names:
			if an == "RESET":
				continue
			if vain.size() == 2 and (int(vain[0]) != li or vain[1] != an):
				continue
			var ln: float = ch.anim.get_animation(an).length
			var mb := 0.0
			var ma := 0.0
			var tb := 0.0
			var wb := ""
			var wa := ""
			for k in 6:
				var t := ln * (k + 0.5) / 6.0
				ch.play(an, 0.0)
				ch.anim.seek(t, true)
				ch.lapimenot = false
				ch.refresh_pose()
				var b: Array = Lapimenot.mittaa(ch)
				ch.lapimenot = true
				ch.refresh_pose()
				var a: Array = Lapimenot.mittaa(ch)
				if vain.size() == 2:
					print("LAPIMENO hetki %d t %.2f s: ennen %s | jälkeen %s" % [k, t, b, a])
				if _mm(b) > mb:
					mb = _mm(b)
					tb = t
					wb = ", ".join(b)
				if _mm(a) > ma:
					ma = _mm(a)
					wa = ", ".join(a) + " (t %.2f s)" % t
			if mb > 0.0 or ma > 0.0:
				print("LAPIMENO %s %s: ennen %.0f mm (%s), jälkeen %.0f mm %s" % [looks[li].get("mpfb_kind", "santtu"), an, mb, wb, ma, wa])
			if ma > 10.0:
				bad_after += 1
			worst.append([mb, li, an, tb])
		ch.queue_free()
		await get_tree().process_frame
	worst.sort_custom(func(x, y): return x[0] > y[0])
	# Hinta: asennon laskenta Sitting_Idlessä (kädet reisillä, korjaus joka ruudulla) ja Idlessä (ei läpimenoja).
	var bch: Node3D = Looks.make(self, looks[0])
	for k in 4:
		await get_tree().process_frame
	for an in ["Sitting_Idle", "Idle"]:
		bch.play(an, 0.0)
		var us := [0, 0]
		for v in 2:
			bch.lapimenot = v == 1
			var t0 := Time.get_ticks_usec()
			for k in 100:
				bch.refresh_pose()
			us[v] = Time.get_ticks_usec() - t0
		print("LAPIMENO hinta %s: asento %.0f us ilman, %.0f us korjauksen kanssa (lisä %.0f us)" % [an, us[0] / 100.0, us[1] / 100.0, (us[1] - us[0]) / 100.0])
	bch.queue_free()
	print("LAPIMENO yhteenveto: animaatioita, joissa korjauksen jälkeen yli 10 mm: %d" % bad_after)
	# Kuvat pahimmista 6:sta ennen ja jälkeen.
	for n in mini(6, worst.size()):
		var w: Array = worst[n]
		var ch: Node3D = Looks.make(self, looks[w[1]])
		ch.set_tyyli("")  # kuten mittauksessa: ei liiketyyliä
		for k in 4:
			await get_tree().process_frame
		ch.play(w[2], 0.0)
		ch.anim.seek(w[3], true)
		ch.anim.pause()
		var c: Vector3 = ch.to_global(ch.bone_position("pelvis"))
		cam.look_at_from_position(c + Vector3(0.9, 0.35, -1.6), c + Vector3(0, -0.05, 0), Vector3.UP)
		for v in [false, true]:
			ch.anim.seek(w[3], true)
			ch.lapimenot = v
			ch.refresh_pose()
			ch.set_process(false)  # sama hetki molempiin kuviin
			await _kuva("lapimeno_%d_%s" % [n, "jalkeen" if v else "ennen"])
		print("KUVA %d: %s %.0f mm" % [n, w[2], w[0]])
		ch.queue_free()
		await get_tree().process_frame
	print("TESTI valmis")
	get_tree().quit()


func _kuva(nimi: String) -> void:
	for k in 2:
		await get_tree().process_frame
	if DisplayServer.get_name() == "headless":
		return  # ilman ikkunaa frame_post_draw ei laukea eikä kuvaa ole (V-373); mittaukset tulostuvat silti
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(nimi + ".png"))
