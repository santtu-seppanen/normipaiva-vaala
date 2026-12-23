extends Node3D
## Laavun porukan (Joni ja Esa) tarvikkeet ja vaatteet läheltä (scripts/porukan_varusteet.gd, porukan_asu.gd, porukan_hihnat.gd).
## Ajo: tools/testit/aja.sh tscn tools/testit/porukan_kuvat.tscn [kansio] [--vain=rinkka,kuksa] [--hahmot [--vain=joni,esa] [--rajaus=koko,kasvot] [--anim=Walk --hetki=0.3]]

const Varusteet := preload("res://scripts/porukan_varusteet.gd")
const Tavarat := preload("res://scripts/leirin_tavarat.gd")
const Salkku := preload("res://scripts/sandels_salkku.gd")

## nimi -> [tekijä, katsottava kohta, etäisyys, suunnat]
static func esineet() -> Dictionary:
	return {
		"rinkka": [func() -> Node3D: return Varusteet.rinkka(true), Vector3(0, 0.12, 0), 1.75, {"taka": Vector3(0.1, 0.15, 1), "vasen": Vector3(-1, 0.25, 0.55), "oikea": Vector3(1, 0.25, 0.55), "etu": Vector3(-0.5, 0.35, -1), "yla": Vector3(0.25, 1.0, 0.45)}],
		"rinkkalahi": [func() -> Node3D: return Varusteet.rinkka(false), Vector3(0, 0.0, 0), 0.95, {"taka": Vector3(0, 0.0, 1), "vasen": Vector3(-1, 0.05, 0.25), "oikea": Vector3(1, 0.05, 0.25), "yla": Vector3(0.1, 1.0, 0.35)}],
		"tolkki": [func() -> Node3D: return Varusteet.tolkki(), Vector3(0, 0.08, 0), 0.34, {"etu": Vector3(0.1, 0.15, 1), "yla": Vector3(0.3, 1.0, 0.7)}],
		"leiripannu": [func() -> Node3D: return _leiri(Tavarat.PANNU), Vector3(0, 0.12, 0), 0.9, {"sivu": Vector3(0.4, 0.45, 1), "yla": Vector3(-0.6, 0.9, 0.7)}],
		"leirireppu": [func() -> Node3D: return _leiri(Tavarat.REPPU), Vector3(0, 0.2, 0), 1.5, {"etu": Vector3(-0.6, 0.35, 1), "sivu": Vector3(1, 0.4, 0.3)}],
		"polkky": [func() -> Node3D: return _leiri(Tavarat.POLKKY), Vector3(0, 0.26, 0), 2.0, {"etu": Vector3(0.9, 0.6, 0.6), "taka": Vector3(-0.8, 0.45, 0.7), "yla": Vector3(0.2, 1.0, -0.35)}],
		"salkku": [func() -> Node3D: return Salkku.salkku(0), Vector3(0, 0.08, 0), 1.25, {"etu": Vector3(0.45, 0.5, 1), "paaty": Vector3(1, 0.25, 0.35), "taka": Vector3(-0.6, 0.35, -1), "yla": Vector3(0.02, 1.0, 0.1)}],
		"avosalkku": [func() -> Node3D: return Salkku.salkku(2, true), Vector3(0.05, 0.12, 0), 1.15, {"etu": Vector3(-0.15, 0.95, 1), "vasen": Vector3(-1, 0.75, 0.3), "paaty": Vector3(1, 0.45, 0.5), "yla": Vector3(0.0, 1.0, 0.15)}],
		"salkkupino": [func() -> Node3D: return Salkku.pino(), Vector3(0, 0.28, 0), 1.9, {"etu": Vector3(-0.25, 0.45, -1), "taka": Vector3(0.7, 0.4, 1)}],
		"jalusta": [func() -> Node3D: return Salkku.jalusta(), Vector3(0, 0.17, 0), 1.3, {"etu": Vector3(0.25, 0.4, 1)}],
		"koroke": [func() -> Node3D: return Salkku.koroke(), Vector3(0, 0.2, 0), 2.7, {"etu": Vector3(-0.4, 0.4, -1), "sivu": Vector3(1, 0.35, 0.35)}],
		"lamppu": [func() -> Node3D: return load("res://scripts/tupari_lahjat.gd").lamppu(), Vector3(0, 0.36, 0), 2.1, {"etu": Vector3(0.35, 0.3, 1), "taka": Vector3(-0.7, 0.4, -1), "yla": Vector3(0.4, 0.75, 0.6)}],
		"kuksa": [func() -> Node3D: return Varusteet.kuksa(), Vector3(0, 0.03, 0.02), 0.32, {"sivu": Vector3(1, 0.35, 0.2), "yla": Vector3(0.5, 1.0, 0.3), "taka": Vector3(0.2, 0.3, 1)}],
		"puukko": [func() -> Node3D: return Varusteet.puukko(), Vector3(0, 0, 0.005), 0.52, {"yla": Vector3(0.05, 1.0, 0.02), "viisto": Vector3(-0.8, 0.6, 0.3)}],
		"tuppi": [func() -> Node3D: return Varusteet.puukko_tupessa(), Vector3(0, -0.075, 0), 0.62, {"etu": Vector3(0.1, 0.1, 1), "viisto": Vector3(0.9, 0.3, 0.5), "taka": Vector3(-0.3, 0.1, -1)}],
		"pannu": [func() -> Node3D: return Varusteet.pannu(), Vector3(0, 0.12, 0), 0.72, {"sivu": Vector3(0.2, 0.3, 1), "viisto": Vector3(0.9, 0.6, 0.5)}],
		"kirves": [func() -> Node3D: return Varusteet.kirves(), Vector3(0.03, 0.33, 0), 1.6, {"sivu": Vector3(0.1, 0.1, 1), "viisto": Vector3(0.9, 0.5, 0.6)}],
		"reppu": [func() -> Node3D: return Varusteet.reppu(), Vector3(0, 0.20, 0), 1.05, {"etu": Vector3(0.1, 0.2, 1), "viisto": Vector3(0.9, 0.5, 0.7), "taka": Vector3(-0.4, 0.2, -1)}],
	}


func _ready() -> void:
	var out := "user://porukan_kuvat"
	var vain: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.trim_prefix("--vain=").split(",")
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.38, 0.43, 0.44)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.86, 0.95)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var taivas := Sky.new()
	taivas.sky_material = ProceduralSkyMaterial.new()
	env.sky = taivas
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var cam := Camera3D.new()
	cam.fov = 26.0
	cam.near = 0.02
	add_child(cam)
	cam.current = true
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 4.0
	cam.add_child(sun)
	sun.rotation_degrees = Vector3(-38, 32, 0)
	if "--ajat" in OS.get_cmdline_user_args():
		_ajat()
		print("TESTI valmis, vikoja 0")
		get_tree().quit(0)
		return
	if "--hahmot" in OS.get_cmdline_user_args():
		await _hahmot(out, cam)
		print("TESTI valmis, vikoja 0")
		get_tree().quit(0)
		return
	var kaikki := esineet()
	for nimi: String in kaikki:
		if not vain.is_empty() and not vain.has(nimi):
			continue
		var e: Array = kaikki[nimi]
		var t0 := Time.get_ticks_usec()
		var n: Node3D = (e[0] as Callable).call()
		add_child(n)
		var kolmioita := 0
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			for s in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(s)
				kolmioita += (arr[Mesh.ARRAY_INDEX].size() if arr[Mesh.ARRAY_INDEX] != null else arr[Mesh.ARRAY_VERTEX].size()) / 3
		print("AIKA %s: %.0f ms, %d kolmiota" % [nimi, (Time.get_ticks_usec() - t0) / 1000.0, kolmioita])
		for s: String in e[3]:
			var d: Vector3 = (e[3][s] as Vector3).normalized()
			cam.look_at_from_position(e[1] + d * float(e[2]), e[1], Vector3.UP if absf(d.y) < 0.98 else Vector3.FORWARD)
			for f in 3:
				await get_tree().process_frame
			await load("res://tools/testit/ruutu.gd").kuva(self, "%s/%s_%s.png" % [out, nimi, s])
		n.free()
	print("TESTI valmis, vikoja 0")
	get_tree().quit(0)


## Joni ja Esa läheltä: rajaus -> [korkeus, etäisyys, suunnat asteina (0 = edestä, 90 = hahmon vasen kylki)].
const RAJAUKSET := {
	"koko": [0.95, 4.9, [25, 155, 270]],
	"kasvot": [1.66, 1.15, [0, 40, 90, 320]],
	"yla": [1.33, 1.95, [0, 45, 180, 300]],
	"vyo": [0.98, 1.25, [0, 60, 250, 300]],
	"jalat": [0.28, 1.65, [20, 90, 200]],
	"tasku": [1.36, 0.80, [0, 40, 330]],
	"kasi": [-1.0, 0.75, [30, 120]],
}


## Hahmon luonnin kesto osittain: ensin tavallinen mies (yhteiset aineistot muistiin), sitten sama hahmo ilman asua, asun kanssa ja uudelleen.
func _ajat() -> void:
	var Looks: GDScript = load("res://scripts/looks.gd")
	var tee := func(nimi: String, look: Dictionary) -> void:
		var t0 := Time.get_ticks_usec()
		var c: Node3D = Looks.make(self, look)
		print("AIKA %s: %.0f ms" % [nimi, (Time.get_ticks_usec() - t0) / 1000.0])
		c.free()
	for nimi: String in ["_laatikko", "_jesarit", "_pikkuosat", "_termos", "_pyyhe", "_pallopussi", "_mailat", "tolkki", "rinkka", "puukko_tupessa"]:
		var t0 := Time.get_ticks_usec()
		var n: Variant = Callable(Varusteet, nimi).call()
		print("AIKA osa %s: %.0f ms" % [nimi, (Time.get_ticks_usec() - t0) / 1000.0])
		if n is Node:
			n.free()
	tee.call("tavallinen mies", {"shirt": Color(0.4, 0.4, 0.5), "height": 1.8})
	for e: Array in [["joni", Looks.JONI], ["esa", Looks.ESA]]:
		var pelkka: Dictionary = (e[1] as Dictionary).duplicate()
		pelkka.erase("porukka")
		pelkka.erase("sandels")
		tee.call(e[0] + " ilman asua", pelkka)
		var asu: Dictionary = pelkka.duplicate()
		asu["porukka"] = e[0]
		asu["hattu"] = false
		tee.call(e[0] + " asu", asu)
		asu["hattu"] = true
		tee.call(e[0] + " ja hattu", asu)
		tee.call(e[0] + " kokonaan", e[1])
		tee.call(e[0] + " uudelleen", e[1])


func _hahmot(out: String, cam: Camera3D) -> void:
	var Looks: GDScript = load("res://scripts/looks.gd")
	var ketka: PackedStringArray = ["joni", "esa"]
	var rajat: PackedStringArray = RAJAUKSET.keys()
	var anim := "Idle"
	var hetki := 0.6
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			ketka = a.trim_prefix("--vain=").split(",")
		elif a.begins_with("--rajaus="):
			rajat = a.trim_prefix("--rajaus=").split(",")
		elif a.begins_with("--anim="):
			anim = a.trim_prefix("--anim=")
		elif a.begins_with("--hetki="):
			hetki = float(a.trim_prefix("--hetki="))
	for nimi in ketka:
		var t0 := Time.get_ticks_usec()
		var c: Node3D = Looks.make(self, Looks.JONI if nimi == "joni" else Looks.ESA)
		print("AIKA %s: %.0f ms" % [nimi, (Time.get_ticks_usec() - t0) / 1000.0])
		c.play(anim)
		await get_tree().create_timer(hetki).timeout
		for r in rajat:
			var e: Array = RAJAUKSET[r]
			for a: int in e[2]:
				var kohta := Vector3(0, e[0], 0)
				if e[0] < 0.0:
					var sk: Skeleton3D = c.skeleton
					kohta = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand_l")).origin
				elif r == "tasku":
					var sk: Skeleton3D = c.skeleton
					kohta = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("spine_03")).origin + c.global_basis * Vector3(-0.09, 0.06, -0.1)
				elif r == "kasvot":
					var sk: Skeleton3D = c.skeleton
					kohta = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head")).origin + Vector3(0, 0.09, 0)
				var d := (c.global_basis * Vector3(-sin(deg_to_rad(a)), 0.10, -cos(deg_to_rad(a)))).normalized()  # hahmon etu on -Z
				cam.look_at_from_position(kohta + d * float(e[1]), kohta, Vector3.UP)
				for f in 2:
					await get_tree().process_frame
				await load("res://tools/testit/ruutu.gd").kuva(self, "%s/%s_%s_%03d.png" % [out, nimi, r, a])
		c.free()


## Leirin tavarat tasaisella maalla niin, että kysytty esine on origossa.
static func _leiri(kohta: Vector3) -> Node3D:
	var n := Node3D.new()
	var t := Tavarat.lisaa(n, func(_x: float, _z: float) -> float: return 0.0)
	t.position = -kohta
	return n
