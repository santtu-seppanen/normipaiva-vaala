extends Node3D
## Parran ja viiksien (mpfb_parta.gd) lähikuvat. Ajo: tools/testit/aja.sh tscn tools/testit/parta_kuvat.tscn [-- --vain=esa,chaplin]
## Hahmot: Esa, Kalle, Hevari-Tero, Kaisuan isäntä, Joni (kaulus, ei partaa),
## jokainen tyyli, pelaaja, Pentti, valeasu (tekoviikset pukinparran päällä) ja naamiaisten Chaplin.
## Kuvat: etu, viisto, sivu, alhaalta, puhe ja nauru (parran on seurattava suuta) ja paita.
## Tarkistus: parta löytyy ja sillä on ilmeiden muotoavaimet.

const Looks := preload("res://scripts/looks.gd")
const Korpikeittaja := preload("res://scripts/korpikeittaja.gd")
const Paikka := preload("res://scripts/maatila_paikka.gd")
const MpfbParta := preload("res://scripts/mpfb_parta.gd")

var out := "user://parta_kuvat"


func _ready() -> void:
	var vain := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.trim_prefix("--vain=").split(",")
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.74, 0.82)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.88, 0.95)
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, PI + 0.6, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 26.0
	add_child(cam)
	cam.current = true
	var x := 0.0
	var hahmot := [["esa", Looks.ESA], ["kalle", Korpikeittaja.KALLE], ["tero", Looks.HEVARI_TERO], ["isanta", Paikka.kaisua().isanta_look], ["joni", Looks.JONI]]
	var k := 0
	for tyyli: String in MpfbParta.TYYLIT:
		hahmot.append([tyyli, {"kuka": "parta_" + tyyli, "beard": true, "parta": tyyli, "shirt": Color(0.3, 0.33, 0.4), "pants": Color(0.2, 0.2, 0.25), "hair": "Hair_Buzzed", "height": 1.8,
			"hair_color": [Color(0.3, 0.2, 0.12), Color(0.55, 0.36, 0.2), Color(0.62, 0.6, 0.58), Color(0.75, 0.58, 0.32), Color(0.2, 0.13, 0.08), Color(0.35, 0.22, 0.13), Color(0.05, 0.04, 0.04)][k % 7],
			"old": tyyli == "pitka", "bulk": [0.0, 0.5, 0.0, -0.4][k % 4]}])
		k += 1
	hahmot.append_array([["pelaaja", Looks.player()], ["pentti", Looks.PENTTI], ["valeasu", Looks.player()], ["naamiaiset", {"shirt": Color(0.08, 0.08, 0.1), "pants": Color(0.08, 0.08, 0.1), "hair": "Hair_SimpleParted", "height": 1.7}]])
	for e: Array in hahmot:
		if not vain.is_empty() and not e[0] in vain:
			continue
		var ch := Looks.make(self, e[1])
		ch.position.x = x
		var osat := []
		if e[0] == "valeasu":
			osat = Looks.add_valeasu(ch)
		elif e[0] == "naamiaiset":
			Looks.add_chaplin(ch)
			Looks.add_felt_hat(ch, Color(0.06, 0.06, 0.07), 1.0)
		x += 3.0
		for f in 5:
			await get_tree().process_frame
		var paa: Vector3 = ch.to_global(ch.bone_position("Head")) + Vector3(0, 0.05, 0)
		var pn: MeshInstance3D = null
		for n in ch.skeleton.get_children():
			if n is MeshInstance3D and String(n.name).begins_with("Parta") and n.visible and (e[0] != "valeasu" or n.get_meta("tyyli") == "viikset"):
				pn = n
		print("PARTA %s: tyyppi %s, parta %s, pisteitä %d" % [e[0], ch._mpfb_kind, pn != null, pn.mesh.surface_get_array_len(0) if pn != null else 0])
		if bool((e[1] as Dictionary).get("beard", false)) and ch._mpfb_kind != "" and pn == null:
			print("TESTI VIKA %s ilman partaa" % e[0])
		for v: Array in [["etu", Vector3(0, 0.02, -0.8)], ["viisto", Vector3(0.56, 0.0, -0.6)], ["sivu", Vector3(0.8, 0.0, 0.0)], ["alhaalta", Vector3(0.3, -0.4, -0.6)]]:
			cam.look_at_from_position(paa + v[1], paa + Vector3(0, -0.04, 0), Vector3.UP)
			await _kuva("p_%s_%s" % [e[0], v[0]])
		# Puhe (pelin suurin avaus on noin 0,63) ja nauru: parran on seurattava suuta (ihon muotoavaimet, ilmeet.gd _parran_verkko).
		if ch.ilmeet != null and pn != null:
			print("PARTA %s: muotoavaimia %d" % [e[0], pn.mesh.get_blend_shape_count()])
			if pn.mesh.get_blend_shape_count() < 3:
				print("TESTI VIKA %s: parta ei seuraa suuta" % e[0])
			cam.look_at_from_position(paa + Vector3(0.3, 0.0, -0.66), paa + Vector3(0, -0.05, 0), Vector3.UP)
			ch.ilmeet.rapsytys = false
			for il: String in ["puhe", "nauru"]:
				ch.ilmeet.aseta({"suu_auki": 0.65} if il == "puhe" else "nauru", 1.0, true)
				await _kuva("p_%s_%s" % [e[0], il])
			ch.ilmeet.aseta({}, 0.0, true)
		cam.look_at_from_position(ch.position + Vector3(0.9, 1.35, -2.6), ch.position + Vector3(0, 1.2, 0), Vector3.UP)
		await _kuva("p_%s_paita" % e[0])
		if e[0] == "valeasu":  # riisuminen (getaway.gd loppu): oma pukinparta takaisin ja seuraa taas suuta
			Looks.poista_valeasu(ch, osat)
			await get_tree().process_frame
			var oma: MeshInstance3D = ch.skeleton.get_node_or_null("Parta")
			ch.ilmeet.aseta({"suu_auki": 0.65}, 1.0, true)
			await get_tree().process_frame
			var paino := 0.0
			if oma != null:
				for b in oma.get_blend_shape_count():
					paino = maxf(paino, oma.get_blend_shape_value(b))
			print("PARTA valeasu pois: oma parta %s, suurin muotoavain %.2f, Parta2 %s" % [oma != null and oma.visible, paino, ch.skeleton.get_node_or_null("Parta2")])
			if oma == null or not oma.visible or paino < 0.5 or ch.skeleton.get_node_or_null("Parta2") != null:
				print("TESTI VIKA valeasu: oma parta ei palannut")
			cam.look_at_from_position(paa + Vector3(0.3, 0.0, -0.66), paa + Vector3(0, -0.05, 0), Vector3.UP)
			await _kuva("p_valeasu_pois")
	print("TESTI valmis")
	get_tree().quit()


func _kuva(nimi: String) -> void:
	for f in 2:
		await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join(nimi + ".png"))
