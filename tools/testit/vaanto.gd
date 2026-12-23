extends RefCounted
## Kädenväännön läpimenot (main.gd --scene=vaanto): kummankin hahmon kädet, hihat ja vartalo pöydän kantta vasten joka vaiheessa.
## Paistetun verkon pisteet (Pose.limb_points) pöydän kannen laatikossa: syvyys = matka lähimpään pintaan.

const Pose := preload("res://scripts/pose.gd")
const RAJA := 0.004  # m; tätä syvemmällä oleva piste on läpimeno
const VARSI_R := 0.03  # m; ohuin kohta ranteessa
const OSAT := {
	"oikea käsi": ["hand_r", "thumb_01_r", "thumb_02_r", "thumb_03_r", "index_01_r", "index_02_r", "index_03_r", "middle_01_r", "middle_02_r",
		"middle_03_r", "ring_01_r", "ring_02_r", "ring_03_r", "pinky_01_r", "pinky_02_r", "pinky_03_r"],
	"oikea varsi": ["lowerarm_r", "upperarm_r"],
	"vasen käsi": ["hand_l", "thumb_01_l", "thumb_02_l", "thumb_03_l", "index_01_l", "index_02_l", "index_03_l", "middle_01_l", "middle_02_l",
		"middle_03_l", "ring_01_l", "ring_02_l", "ring_03_l", "pinky_01_l", "pinky_02_l", "pinky_03_l"],
	"vasen varsi": ["lowerarm_l", "upperarm_l"],
	"vartalo": ["spine_01", "spine_02", "spine_03", "pelvis"],
	"reidet": ["thigh_l", "thigh_r"]}


## Läpimenojen määrä tässä hetkessä; tulostaa jokaisen osan, joka on kannen sisällä.
static func lapi(peli: Node3D, vaihe: String) -> int:
	var kansi: AABB = peli.kansi()
	var vikoja := 0
	for v: Array in [["pelaaja", peli._me], ["Tero", peli._tero]]:
		for osa: String in OSAT:
			var n := 0
			var syvin := 0.0
			var missa := Vector3.ZERO
			for p: Vector3 in Pose.limb_points(v[1], peli, OSAT[osa]):
				if not kansi.has_point(p):
					continue
				var a := p - kansi.position
				var b := kansi.end - p
				var d := minf(minf(minf(a.x, b.x), minf(a.y, b.y)), minf(a.z, b.z))
				n += 1
				if d > syvin:
					syvin = d
					missa = p
			if syvin > RAJA:
				vikoja += 1
				print("TESTI VIKA vääntö %s: %s %s pöydän läpi (%d pistettä, syvin %.0f mm kohdassa %s)" % [vaihe, v[0], osa, n, syvin * 1000.0, missa.snappedf(0.01)])
	# Vasen käsi ei mene kummankaan oikean varren sisään (luiden janat, säde VARSI_R) eikä mikään käsi tuoppeihin tai kulhoon.
	for v: Array in [["pelaaja", peli._me], ["Tero", peli._tero]]:
		for w: Array in [["pelaajan", peli._me], ["Teron", peli._tero]]:
			var piste := func(luu: String) -> Vector3: return peli.to_local(w[1].to_global(w[1].bone_position(luu)))
			var lahin := INF
			for p: Vector3 in Pose.limb_points(v[1], peli, OSAT["vasen käsi"]):
				for j: Array in [["upperarm_r", "lowerarm_r"], ["lowerarm_r", "hand_r"], ["hand_r", "middle_01_r"]]:
					lahin = minf(lahin, p.distance_to(Geometry3D.get_closest_point_to_segment(p, piste.call(j[0]), piste.call(j[1]))))
			if lahin < VARSI_R:
				vikoja += 1
				print("TESTI VIKA vääntö %s: %s vasen käsi %s oikeassa varressa (%.0f mm luusta)" % [vaihe, v[0], w[0], lahin * 1000.0])
		# Kädet eivät ole omassa vartalossa: vartalon etupinta 2 cm:n ruuduissa (x, y), käden pisteen pitää olla sen edessä.
		var s := signf(v[1].position.z)
		var etu := {}
		for p: Vector3 in Pose.limb_points(v[1], peli, OSAT.vartalo):
			var r := Vector2i(roundi(p.x * 50.0), roundi(p.y * 50.0))
			etu[r] = minf(etu.get(r, INF), p.z * s)
		for osa: String in ["oikea käsi", "vasen käsi"]:
			var syvin := 0.0
			for p: Vector3 in Pose.limb_points(v[1], peli, OSAT[osa]):
				syvin = maxf(syvin, p.z * s - float(etu.get(Vector2i(roundi(p.x * 50.0), roundi(p.y * 50.0)), INF)))
			if syvin > RAJA:
				vikoja += 1
				print("TESTI VIKA vääntö %s: %s %s omassa vartalossa (syvin %.0f mm)" % [vaihe, v[0], osa, syvin * 1000.0])
		var esineet := [[peli._kulho, 0.05, 0.05]]
		for tp: Node3D in peli._tuopit:
			esineet.append([tp.position, 0.036, 0.165])
		for osa: String in ["oikea käsi", "vasen käsi", "oikea varsi", "vasen varsi"]:
			var osumat := 0
			for p: Vector3 in Pose.limb_points(v[1], peli, OSAT[osa]):
				for e: Array in esineet:
					var o: Vector3 = p - (e[0] as Vector3)
					if Vector2(o.x, o.z).length() < e[1] and o.y > 0.0 and o.y < e[2]:
						osumat += 1
			if osumat > 0:
				vikoja += 1
				print("TESTI VIKA vääntö %s: %s %s tuopissa tai kulhossa (%d pistettä)" % [vaihe, v[0], osa, osumat])
	if vikoja == 0:
		print("VÄÄNTÖ %s: ei läpimenoja" % vaihe)
	return vikoja
