extends Node3D
## Klonkun (klonkku_game.gd) kuvat ja mittaukset: pussit roikkuvat ylälauteen raosta lauteen alle (ei laudan sisällä),
## penis jää lauteen päälle, napautus heilauttaa pussia ja jokainen vaihe kuvataan: klonkku_alku (pelin kamera),
## klonkku_<1|2>_<etu|sivu>[_magenta] (pussi lähellä, sukuelimet magentana läpi kaiken), klonkku_soitto (kesken
## kierroksen, kapula kulkusessa), klonkku_vaara (väärä pallo: säpsähdys ja puhekupla), klonkku_loppu. TESTI VIKA, jos
## nivel on laudan sisällä, pussi ei roiku raosta, penis putoaa raosta, isku ei liikuta pussia tai automaatti ei osu
## nuotteihin. VIDEO=1: koko peli automaatilla (aja.sh --video).
## Ajo: tools/testit/aja.sh tscn tools/testit/klonkku_kuvat.tscn

const KlonkkuGame := preload("res://scripts/klonkku_game.gd")
const Rasva := preload("res://scripts/rasvanappi_game.gd")
const Pose := preload("res://scripts/pose.gd")

var out := "user://klonkku_kuvat"
var vika := 0
var g: Node


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var anchor := Node3D.new()
	add_child(anchor)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	g = KlonkkuGame.new()
	g.anchor = anchor
	g.sun = sun
	g.people = [{"id": "pelaaja", "name": "Sinä", "look": preload("res://scripts/looks.gd").player()},
		{"id": "tero", "name": "Tero", "look": Rasva.real_look("tero")},
		{"id": "timo", "name": "Timo", "look": Rasva.real_look("timo")},
		{"id": "katja", "name": "Katja", "look": Rasva.real_look("katja")}]
	g.finished.connect(func(r: Dictionary) -> void: print("TULOS ", r))
	if OS.get_environment("VIDEO") != "":
		g.auto = true
		add_child(g)
		var tulos: Array = []
		g.finished.connect(func(r: Dictionary) -> void: tulos.append(r))
		var mitattu := false
		while tulos.is_empty():
			await get_tree().process_frame
			# peli vapauttaa itsensä lopussa: tarkista ennen kenttiä
			if not mitattu and tulos.is_empty() and is_instance_valid(g) and g._phase == "loppu" and g._t > 1.0:
				_mittaa("video_loppu")  # pussit roikkuvat yhä raosta koko pelin jälkeen
				mitattu = true
		if not mitattu:
			print("TESTI VIKA video: loppuvaihetta ei mitattu")
			vika += 1
		print("TESTI valmis" if vika == 0 else "TESTI VIKA klonkussa %d vikaa" % vika)
		get_tree().quit()
		return
	add_child(g)
	for k in 20:
		await get_tree().process_frame
	_mittaa("alku")
	for s in [1, 2]:
		var ch: Node3D = g._chars[s]
		for f in ["foot_l", "foot_r"]:
			var fp: Vector3 = g._room.to_local(ch.to_global(ch.bone_position(f)))
			print("JALKA %s %s (%.3f %.3f %.3f)" % [ch.name, f, fp.x, fp.y, fp.z])
	await _kuva("klonkku_yleis")
	var rm: Node3D = g._room
	for v in [["pojat", Vector3(1.45, 1.55, 2.25), Vector3(1.45, 1.05, 0.4)], ["pojat_sivu", Vector3(2.7, 1.3, 1.3), Vector3(1.6, 1.0, 0.45)]]:
		g._cam.look_at_from_position(rm.to_global(v[1]), rm.to_global(v[2]), Vector3.UP)
		await _kuva("klonkku_" + v[0])
	g._cam.transform = g._cam_play
	g._cam.fov = g._cam_fov
	await _kuva("klonkku_alku")
	var cam: Camera3D = g._cam
	var keep: Transform3D = g._cam_play
	var keep_b: Transform3D = g._cam_play
	var room: Node3D = g._room
	# Lähikuvat: kummankin pussi edestä ja sivulta (sukuelimet magentana läpi kaiken: reunan yli roikkuminen näkyy).
	for s in [1, 2]:
		var ch: Node3D = g._chars[s]
		var gm := (ch.skeleton as Skeleton3D).get_node_or_null("Genitals") as MeshInstance3D
		var tip: Vector3 = room.to_global(g._tips[s - 1])
		cam.fov = 40.0
		for v in [["etu", Vector3(0.1, -0.25, 0.4)], ["sivu", Vector3(0.42, -0.2, 0.0)]]:
			cam.look_at_from_position(tip + (v[1] as Vector3), tip + Vector3(0, 0.02, -0.02), Vector3.UP)
			await _kuva("klonkku_%s_%s" % [s, v[0]])
			if gm != null:
				var mm := StandardMaterial3D.new()
				mm.albedo_color = Color(1, 0, 1)
				mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mm.no_depth_test = true
				var vanha := gm.material_override
				gm.material_override = mm
				await _kuva("klonkku_%s_%s_magenta" % [s, v[0]])
				gm.material_override = vanha
	cam.fov = g._cam_fov
	cam.transform = keep
	g._cam_base = keep_b
	# Isku: pussin kärjen siirtymä 0,15 s:ssa.
	var t0: Vector3 = g._tips[1]
	g._flick(1, 2)
	var liike := 0.0
	for k in 12:
		await get_tree().process_frame
		liike = maxf(liike, (g._tips[1] as Vector3).distance_to(t0))
	print("ISKU kärki liikkui %.3f m" % liike)
	if liike < 0.02:
		vika += 1
		print("TESTI VIKA isku ei liikuta pussia (%.3f m)" % liike)
	for k in 60:
		await get_tree().process_frame
	# Kierros automaatilla: kuva kesken soiton, kun käsi on kulkusessa.
	g._round = 0
	g._start_round()
	g.auto = true
	var shot := false
	while g._phase == "soitto" and g._clock < 6.0:
		await get_tree().process_frame
		if not shot and g._clock > 2.5 and (g._hand_t[0] > 0.07 and g._hand_t[0] < 0.12 or g._hand_t[1] > 0.07 and g._hand_t[1] < 0.12):
			shot = true
			g.set_process(false)
			_mittaa("soitto", false)
			await _kuva("klonkku_soitto")
			g.set_process(true)
	print("OSUMAT %d/%d summa %.2f vaarat %d" % [g._total, g._notes.size(), g._sum, g._wrong])
	if g._sum < g._total * 0.9 - 0.01:
		vika += 1
		print("TESTI VIKA automaatti ei osu nuotteihin")
	# Väärä pallo: seuraava nuotti väärällä kaistalla.
	g.auto = false
	for nt: Dictionary in g._notes:
		if nt.st == 0:
			while g._clock < float(nt.t):
				await get_tree().process_frame
			g.press((int(nt.lane) + 2) % 4)
			break
	for k in 8:
		await get_tree().process_frame
	g.set_process(false)
	await _kuva("klonkku_vaara")
	g.set_process(true)
	# Loppu: voitto.
	g._sum = 70.0
	g._wrong = 2
	g._round = 2
	g._end_game()
	for k in 10:
		await get_tree().process_frame
	await _kuva("klonkku_loppu")
	print("TULOS? ", g._result())
	print("TESTI valmis" if vika == 0 else "TESTI VIKA klonkussa %d vikaa" % vika)
	get_tree().quit()


## Pussien ja penisten nivelet huoneen koordinaateissa: pussin kärki raon kohdalla laudan alapinnan alla, penis lauteen
## päällä, eikä yksikään nivel laudan sisällä (laudan kohdalla z:ssa ja laudan paksuuden korkeudella).
func _mittaa(nimi: String, levossa := true) -> void:
	var room: Node3D = g._room
	var gap: Vector2 = KlonkkuGame.GAP
	var top: float = KlonkkuGame.BENCH_TOP
	# Laudat rakennetuista rimoista (g._slats), ei GAP-vakiosta: rako ja fysiikan reunat (GAP) täsmäävät tarkistetusti.
	var slats: Array = g._slats
	var etu := -INF
	var taka := INF
	for zs: float in slats:
		if zs + 0.03 <= gap.x + 0.002:
			etu = maxf(etu, zs + 0.03)
		elif zs - 0.03 >= gap.y - 0.002:
			taka = minf(taka, zs - 0.03)
		else:
			vika += 1
			print("TESTI VIKA %s lauta z %.3f raon (%.3f–%.3f) kohdalla" % [nimi, zs, gap.x, gap.y])
	if absf(etu - gap.x) > 0.003 or absf(taka - gap.y) > 0.003:
		vika += 1
		print("TESTI VIKA %s näkyvä rako %.3f–%.3f, fysiikan rako %.3f–%.3f" % [nimi, etu, taka, gap.x, gap.y])
	for s in [1, 2]:
		var ch: Node3D = g._chars[s]
		var chains = ch.get("_gen_chains")
		if chains == null or (chains as Array).is_empty():
			vika += 1
			print("TESTI VIKA %s: ei sukuelimiä" % ch.name)
			continue
		for ci in (chains as Array).size():
			var c: Dictionary = chains[ci]
			var rad: PackedFloat32Array = c.rad
			var sc: float = c.sc
			var txt := []
			for k in (c.p as PackedVector3Array).size():
				var q: Vector3 = room.to_local((c.p as PackedVector3Array)[k])
				txt.append("(%.3f %.3f %.3f)" % [q.x, q.y, q.z])
				var r := rad[k] * sc * 0.5
				var laudalla := false  # nivel jonkin rakennetun laudan kohdalla (z)
				for zs: float in slats:
					if absf(q.z - zs) < 0.03 + r:
						laudalla = true
				if k > 0 and laudalla and q.y < top + r and q.y > top - 0.035 - r:
					vika += 1
					print("TESTI VIKA %s %s nivel %d laudan sisällä %s" % [nimi, ch.name, k, txt[-1]])
				var tyhja := true  # laudan tukema nivel: jonkin laudan päällä, sivusuunnassa säteen tarkkuudella
				for zs: float in slats:
					if absf(q.z - zs) < 0.03 + 0.01:
						tyhja = false
				# Etureunan yli saa ulottua enintään 4 cm: kärki nojaa reisiin (fysiikassa ei etureunaa), ja noin 3 cm:n
				# ylitys on hyväksytty, ei vika (käyttäjä 2026-12-20). Yli 4 cm = penis leijuu laudan ohi.
				var yli: float = q.z - (slats[-1] + 0.03)
				var lepaa := ci == 0 and levossa and q.y > top and q.y < top + 0.05 and tyhja
				if lepaa and yli > 0.0:
					print("SUKU %s %s penis ulottuu etureunan yli %.0f mm (nivel %d)" % [nimi, ch.name, yli * 1000.0, k])
				if lepaa and (yli < 0.0 or yli > 0.04):
					vika += 1
					print("TESTI VIKA %s %s penis leijuu laudan ohi, nivel %d %s" % [nimi, ch.name, k, txt[-1]])
			var tip: Vector3 = room.to_local((c.p as PackedVector3Array)[-1])
			print("SUKU %s %s %s: %s" % [nimi, ch.name, "penis" if ci == 0 else "pussi", " ".join(txt)])
			if ci == 1 and levossa and (tip.y > top - 0.035 or tip.z < gap.x or tip.z > gap.y):
				vika += 1
				print("TESTI VIKA %s %s pussi ei roiku raosta (kärki z %.3f y %.3f)" % [nimi, ch.name, tip.z, tip.y])
			if ci == 0 and tip.y < top:
				vika += 1
				print("TESTI VIKA %s %s penis putosi raosta (kärki y %.3f)" % [nimi, ch.name, tip.y])
	# Raajat ylälauteen lautojen läpi (paistettu verkko, Pose.limb_points): istujien sääret ja jalkaterät, pelaajan kädet
	# ja sääret. Reisiä ja pakaroita ei mitata (ne lepäävät laudan päällä). Sisällä = yli 5 mm laudan sisällä.
	for s in 4:
		var ch: Node3D = g._chars[s]
		var bones := ["calf_l", "calf_r", "foot_l", "foot_r", "ball_l", "ball_r"]
		if s == 0:
			bones += ["upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r"]
		var n_in := 0
		var syvin := Vector3.ZERO
		for q: Vector3 in Pose.limb_points(ch, room, bones, 1):
			if q.y > top - 0.005 or q.y < top - 0.035 + 0.005 or q.x < 0.045 or q.x > KlonkkuGame.ROOM.x - 0.045:
				continue
			for zs: float in slats:
				if absf(q.z - zs) < 0.03 - 0.005:
					n_in += 1
					syvin = q
		print("RAAJAT %s %s laudan sisällä %d pistettä%s" % [nimi, ch.name, n_in, "" if n_in == 0 else " esim. (%.3f %.3f %.3f)" % [syvin.x, syvin.y, syvin.z]])
		if n_in > 0:
			vika += 1
			print("TESTI VIKA %s %s raaja laudan sisällä" % [nimi, ch.name])
	var pl: Node3D = g._chars[0]
	for lr in ["_l", "_r"]:
		var hnd: Vector3 = room.to_local(pl.to_global(pl.bone_position("hand" + lr)))
		print("KASI %s %s (%.3f %.3f %.3f)" % [nimi, lr, hnd.x, hnd.y, hnd.z])
	for i in 2:
		var st: Node3D = g._sticks[i]
		var kn: Vector3 = room.to_local(st.to_global(Vector3(0, 0, -KlonkkuGame.STICK_LEN)))
		print("NUPPI %s %d (%.3f %.3f %.3f) kulkunen (%.3f %.3f %.3f)" % [nimi, i, kn.x, kn.y, kn.z, g._tips[i].x, g._tips[i].y, g._tips[i].z])
	var cam: Camera3D = g._cam
	var ce: Vector3 = room.to_local(cam.global_position)
	print("KAMERA %s silmä (%.3f %.3f %.3f) fov %.0f laudat %s" % [nimi, ce.x, ce.y, ce.z, cam.fov, str(g._slats)])
	for i in 2:
		var p: Vector2 = cam.unproject_position(room.to_global(g._tips[i]))
		var p2: Vector2 = cam.unproject_position(room.to_global(g._tips[i] + Vector3(0.07, 0, 0)))
		print("RUUTU %s pussi %d (%.0f, %.0f) koko %.0f px" % [nimi, i, p.x, p.y, p.distance_to(p2)])


func _kuva(nimi: String) -> void:
	for k in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(nimi + ".png"))
	print("kuva ", nimi)
