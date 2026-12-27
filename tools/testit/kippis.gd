extends Node3D
## Tikkakisan kippis (scripts/kippis.gd) yksinään: tarjous, pullon vaihto kädestä käteen, kilahdus, juonti ja lasku pelin
## kameralla, edestä, takaa ja ylhäältä. Mittaa kosketukset (pullo ei hyppää vaihdossa, pullot osuvat yhteen, pullon suu on
## suulla), huojunnan täydessä humalassa ja läpimenot (Asento.solids). Vika = TESTI VIKA.
## Ajo: tools/testit/aja.sh tscn tools/testit/kippis.tscn [kansio] [--vain=1.45,2.9] [--humala=0.7]

const Kippis := preload("res://scripts/kippis.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Juomat := preload("res://scripts/juomat.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Pose := preload("res://scripts/pose.gd")
const Lapimenot := preload("res://scripts/lapimenot.gd")
const HETKET := [0.0, 0.45, 0.7, 0.84, 1.1, 1.45, 1.85, 2.2, 2.6, 3.0, 3.3, 3.4, 3.75]
const KULMAT := {"peli": [Vector3(0, 1.5, -2.35), Vector3(0, 1.4, 0), 30.0], "taka": [Vector3(0.5, 1.7, 2.3), Vector3(0, 1.3, 0), 36.0],
	"kylki": [Vector3(-2.2, 1.5, -1.1), Vector3(0.1, 1.3, 0), 36.0], "yla": [Vector3(0, 3.6, -0.25), Vector3(0, 1.2, 0), 36.0]}
## Kädet läheltä: ennen kilahdusta pullon vaihto, kilahduksessa pullojen kaulat.
const LAHI := {"kasi_etu": [Vector3(0, 0.12, -0.75), 26.0], "kasi_taka": [Vector3(0.1, 0.12, 0.75), 26.0], "kasi_yla": [Vector3(0, 0.75, -0.1), 26.0]}

var _out := "user://kippis"


func _ready() -> void:
	var vain: PackedStringArray = []
	var humala := 0.2
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.trim_prefix("--vain=").split(",")
		elif a.begins_with("--humala="):
			humala = a.trim_prefix("--humala=").to_float()
		elif not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.68, 0.72)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.85, 0.9)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 150, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var k: Node3D = Kippis.new()
	add_child(k)
	var t0 := Time.get_ticks_msec()
	k.rakenna(Mokki.SANTTU_LOOK, func(_x: float, _z: float) -> float: return 0.0)
	print("KIPPIS rakennettu %d ms" % (Time.get_ticks_msec() - t0))
	var aanet: Array = []
	k.aani.connect(func(n: String) -> void: aanet.append(n))
	k.alusta()
	aanet.clear()
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	var vikoja := 0
	for i in 5:
		await get_tree().process_frame
	# Koko liike 60 ruutua sekunnissa: käden hyppäys ja kosketukset.
	var ed := {}
	var pahin := {}
	for f in int(Kippis.KESTO * 60.0) + 1:
		var t := f / 60.0
		k.aseta(t, humala, t)
		for a: Array in [["pelaaja_r", k.pelaaja, "hand_r"], ["isanta_r", k.isanta, "hand_r"], ["isanta_l", k.isanta, "hand_l"]]:
			var q: Vector3 = a[1].to_global(a[1].bone_position(a[2]))
			if ed.has(a[0]):
				var d := q.distance_to(ed[a[0]])
				if d > float((pahin.get(a[0], [0.0, 0.0]) as Array)[0]):
					pahin[a[0]] = [d, t]
			ed[a[0]] = q
		if f % 6 == 0:
			var huuli_p: float = k.pullon_kohta(k.pelaaja, "_r", k.oma, Juomat.korkeus(Kippis.LAJI)).distance_to(k._paa(k.pelaaja) * k._suu[k.pelaaja])
			var huuli_i: float = k.pullon_kohta(k.isanta, "_r", k.isannan, Juomat.korkeus(Kippis.LAJI)).distance_to(k._paa(k.isanta) * k._suu[k.isanta])
			if t > Kippis.NOSTO[1] + 0.1 and t < Kippis.LASKU[0]:
				print("KIPPIS t %.2f pullon suu suusta: pelaaja %.1f mm, isäntä %.1f mm" % [t, huuli_p * 1000.0, huuli_i * 1000.0])
				if maxf(huuli_p, huuli_i) > 0.03:
					print("TESTI VIKA pullo ei ole suulla (t %.2f)" % t)
					vikoja += 1
	if aanet != ["kilahdus", "kulaus"]:
		print("TESTI VIKA äänet ", aanet)
		vikoja += 1
	# Käsivarret eivät mene oman vartalon läpi: kappalearvio (Lapimenot.mittaa) näyttää epäillyt hetket, ja ne mitataan
	# paistetusta verkosta (arvio on rinnan kohdalla senttejä ihon ulkopuolella).
	var arvio := 0.0
	var syvin := [0.0, "-"]
	for f in range(0, int(Kippis.KESTO * 10.0) + 1):
		for i in 2:
			k.aseta(f / 10.0, humala, f / 10.0)
		for ch: Node3D in [k.pelaaja, k.isanta]:
			for r: String in Lapimenot.mittaa(ch):
				var mm := r.get_slice(" ", r.get_slice_count(" ") - 2).to_float()
				arvio = maxf(arvio, mm)
				if mm > 12.0:
					var d := _omassa_vartalossa(ch, r.get_slice(" ", 0).right(2))
					if d > float(syvin[0]):
						syvin = [d, "t %.1f %s %s" % [f / 10.0, "pelaaja" if ch == k.pelaaja else "isäntä", r]]
	print("KIPPIS oma läpimeno: arvio %.0f mm, verkosta mitattu %.0f mm (%s)" % [arvio, float(syvin[0]) * 1000.0, syvin[1]])
	if float(syvin[0]) > 0.012:
		print("TESTI VIKA käsivarsi menee vartalon läpi")
		vikoja += 1
	print("KIPPIS suurin askel ruudussa: ", pahin)
	for n: String in pahin:
		if float(pahin[n][0]) > 0.06:
			print("TESTI VIKA käsi hyppää: %s %.0f mm hetkellä %.2f" % [n, float(pahin[n][0]) * 1000.0, float(pahin[n][1])])
			vikoja += 1
	for i in 6:
		k.aseta(Kippis.VAIHTO, humala, Kippis.VAIHTO, humala * 0.5)  # Santulla parempi viinapää (darts_game.gd SANTTU_SIETO)
	for y: float in [0.0, Juomat.korkeus(Kippis.LAJI)]:
		var ero: float = k.pullon_kohta(k.pelaaja, "_r", k.oma, y).distance_to(k.pullon_kohta(k.isanta, "_l", k.tarjottu, y))
		print("KIPPIS vaihto: pullon kohta %.2f siirtyy %.1f mm" % [y, ero * 1000.0])
		if ero > 0.012:
			print("TESTI VIKA pullo hyppää vaihdossa")
			vikoja += 1
	for i in 6:
		k.aseta(Kippis.KILAUS, humala, Kippis.KILAUS, humala * 0.5)
	var vali: float = k.pullon_kohta(k.pelaaja, "_r", k.oma, Kippis.KOSKETUS).distance_to(k.pullon_kohta(k.isanta, "_r", k.isannan, Kippis.KOSKETUS))
	print("KIPPIS kilahdus: akselien väli %.1f mm (halkaisija %.1f)" % [vali * 1000.0, Kippis.KOSKETUS_R * 2000.0])
	if absf(vali - Kippis.KOSKETUS_R * 2.0) > 0.008:
		print("TESTI VIKA pullot eivät osu yhteen")
		vikoja += 1
	for t: float in HETKET:
		if not vain.is_empty() and not vain.has(str(t)):
			continue
		for kulma: String in KULMAT:
			var a: Array = KULMAT[kulma]
			cam.fov = a[2]
			cam.look_at_from_position(a[0], a[1], Vector3.UP if kulma != "yla" else Vector3(0, 0, 1))
			for i in 4:
				k.aseta(t, humala, t)
				await get_tree().process_frame
			await load("res://tools/testit/ruutu.gd").kuva(self, _out.path_join("kp_%s_%03d.png" % [kulma, roundi(t * 100.0)]))
		if t > 0.3 and t < 1.6:
			var kohde: Vector3 = Kippis.TARJOUS + Vector3(0, 0.05, 0) if t < 1.2 else Kippis.KILAHDUS - Vector3(0, 0.08, 0)
			for kulma: String in LAHI:
				cam.fov = LAHI[kulma][1]
				cam.look_at_from_position(kohde + LAHI[kulma][0], kohde)
				for i in 3:
					k.aseta(t, humala, t)
					await get_tree().process_frame
				await load("res://tools/testit/ruutu.gd").kuva(self, _out.path_join("kp_%s_%03d.png" % [kulma, roundi(t * 100.0)]))
		for ch: Node3D in [k.pelaaja, k.isanta]:
			var n := Asento.solids(ch, self, 1.6)
			if n > 0:
				print("TESTI VIKA läpimeno hetkellä %.2f (%s)" % [t, "pelaaja" if ch == k.pelaaja else "isäntä"])
				vikoja += n
	print("TESTI valmis, vikoja %d" % vikoja)
	get_tree().quit()


## Kyynärvarren ja käden syvin piste oman vartalon verkossa (m), 0 = ei sisällä.
func _omassa_vartalossa(ch: Node3D, lr: String) -> float:
	var kolmiot: Array = []
	var vartalo := Pose.limb_points(ch, self, ["pelvis", "spine_01", "spine_02", "spine_03"], 1, null, kolmiot)
	var f := PackedVector3Array()
	for i: int in kolmiot:
		f.append(vartalo[i])
	if f.is_empty():
		return 0.0
	var verkko: Array = [[Asento.kolmioverkko(f), AABB(Vector3.ONE * -10.0, Vector3.ONE * 20.0)]]
	var syvin := 0.0
	var pisteet := Pose.limb_points(ch, self, ["lowerarm" + lr, "hand" + lr], 1)
	for i in range(0, pisteet.size(), 3):
		syvin = maxf(syvin, Asento.syvyys_verkossa(verkko, pisteet[i], Vector3.UP, 0.0))
	return syvin
