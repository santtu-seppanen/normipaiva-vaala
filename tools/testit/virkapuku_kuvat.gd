extends Node3D
## Poliisien virkapuku (scripts/virkapuku.gd) läheltä: konstaapelit ja nimismies pelin omista asuista edestä, viistosti,
## sivulta ja takaa, rinta, olkalaatta ja hihamerkki läheltä sekä asennot (kävely, kyykky, istuminen, viittominen).
## Mittaa jokaisessa asennossa, tuleeko paidan tai housujen kangas osien läpi (raja RAJA).
## Ajo: tools/testit/aja.sh tscn tools/testit/virkapuku_kuvat.tscn [kansio] [--vain=roivainen]

const Asento := preload("res://tools/testit/asento.gd")
const Looks := preload("res://scripts/looks.gd")
const Lakit := preload("res://scripts/lakit.gd")
const Pose := preload("res://scripts/pose.gd")
const Ratsia := preload("res://scripts/ratsia.gd")
const ASENNOT := ["Idle", "Walk", "Jog_Fwd", "Interact", "Crouch_Idle", "Sitting_Idle", "Idle_Talking"]
const RAJA := 0.003
const RAJA_JUOKSU := 0.004  # juostessa nappilistan alapää painuu vyön yläpuolella paidan poimuun (V-606)
const RAJA_KYYKKY := 0.015  # syvässä kyykyssä paita taittuu vatsan alle, ja nappilista jää poimun sisään (reisien takana)

var vikoja := 0
var _out := "user://virkapuku_kuvat"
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
	env.background_color = Color(0.55, 0.6, 0.62)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.85, 0.95)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 155, 0)
	sun.shadow_enabled = true
	add_child(sun)
	_cam = Camera3D.new()
	add_child(_cam)
	_cam.current = true
	var hahmot := {
		"roivainen": func() -> Node3D: return Ratsia.konstaapeli(self),
		"toinen": func() -> Node3D: return Ratsia.konstaapeli(self, Ratsia.COP2, "metalli"),
		"partio": func() -> Node3D: return Ratsia.konstaapeli(self, Ratsia.PARTIO, "kangas"),
		"nimismies": func() -> Node3D:
			var n := Looks.make(self, preload("res://scripts/nimismies.gd").LOOK)
			Lakit.koppalakki(n, "nimismies")
			return n,
		"talvi": func() -> Node3D:  # kuten penkkarit_game.gd
			var look := Ratsia.talviasu()
			look.merge({"mpfb_shirt": "long", "mpfb_pants": "long", "shirt_puff": 0.022, "pants_puff": 0.012}, true)
			var t := Looks.make(self, look)
			Lakit.karvalakki(t, Color(0.1, 0.12, 0.2), Color(0.05, 0.06, 0.12), "poliisi")
			return t,
	}
	for nimi: String in hahmot:
		if vain != "" and nimi != vain:
			continue
		var t0 := Time.get_ticks_usec()
		var c: Node3D = (hahmot[nimi] as Callable).call()
		print("AIKA %s: hahmo ja puku %.0f ms" % [nimi, (Time.get_ticks_usec() - t0) / 1000.0])
		await _hahmo(nimi, c)
		c.free()
	print("TESTI valmis, vikoja %d" % vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)


func _hahmo(nimi: String, c: Node3D) -> void:
	var osat := c.find_children("Virkapuku_*", "MeshInstance3D", true, false)
	print("VIRKAPUKU %s: osat %s" % [nimi, osat.map(func(o: Node) -> String: return "%s %d kärkeä" % [o.name, ((o as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()])])
	var pitaa := 2 if nimi == "talvi" else 3  # talvitakissa ei vyötä
	if osat.size() != pitaa:
		_vika("%s: osia %d, piti olla %d" % [nimi, osat.size(), pitaa])
	c.play("Idle", 0.0)
	for i in 6:
		await get_tree().process_frame
	var rinta: Vector3 = c.to_global(c.bone_position("spine_03")) + Vector3(0, 0.02, 0)
	for k: Array in [["etu", Vector3(0, 0.05, -1.0)], ["viisto", Vector3(-0.8, 0.1, -0.9)], ["sivu", Vector3(-1.0, 0.05, 0.0)], ["taka", Vector3(0.4, 0.15, 1.0)]]:
		await _kuva("%s_%s" % [nimi, k[0]], rinta + Vector3(0, -0.02, 0), k[1], 1.75, 32.0)
	await _kuva(nimi + "_rinta", rinta + Vector3(0, 0.02, -0.1), Vector3(0.1, 0.12, -1.0), 0.8, 30.0)
	await _kuva(nimi + "_olka", c.to_global(c.bone_position("upperarm_r")) + Vector3(0, 0.02, 0), Vector3(0.5, 0.95, -0.6), 0.7, 30.0)
	await _kuva(nimi + "_hiha", c.to_global(c.bone_position("upperarm_l").lerp(c.bone_position("lowerarm_l"), 0.4)), Vector3(-1.0, 0.1, -0.35), 0.7, 30.0)
	await _kuva(nimi + "_vyo", c.to_global(c.bone_position("spine_01")), Vector3(-0.3, 0.15, -1.0), 0.8, 32.0)
	for a: String in ASENNOT:
		c.play(a, 0.0)
		for i in 25:
			await get_tree().process_frame
		_mittaa(nimi, a, c, osat)
		await _kuva("%s_a_%s" % [nimi, a.to_lower()], c.to_global(c.bone_position("spine_02")), Vector3(-0.7, 0.25, -1.0), 2.3, 34.0)


func _kuva(nimi: String, kohde: Vector3, suunta: Vector3, etaisyys: float, fov: float) -> void:
	_cam.fov = fov
	_cam.look_at_from_position(kohde + suunta.normalized() * etaisyys, kohde)
	for f in 2:
		await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").kuva(self, "%s/%s.png" % [_out, nimi])


## Tuleeko alusta (paita, vyöllä housut) osan ulkopinnan läpi nykyisessä asennossa. Alustan pinnalta otetaan näytteet
## (kärjet ja kolmioiden keskipisteet), jotka ovat lepoasennossa osan alla: säde pinnan normaalin suuntaan osuu osaan
## enintään 6 cm:n päässä. Asennossa osan ulkopinnan pitää yhä olla näytteen ulkopuolella; muuten läpitulon syvyys on matka
## näytteestä sisäänpäin osan pintaan. Suunta otetaan sekä kankaan että osan pinnasta: housujen yläreunassa kankaan normaali
## kallistuu juostessa ylös, ja säde menisi vyön yli ja osuisi vyön sisään taittuvaan reunaan, vaikka vyö peittää kankaan.
func _mittaa(nimi: String, asento: String, _c: Node3D, osat: Array) -> void:
	for o: MeshInstance3D in osat:
		var alusta: MeshInstance3D = o.get_parent()
		if not o.has_meta("naytteet"):
			o.set_meta("naytteet", _naytteet(alusta.mesh.get_faces(), o.mesh))
		var naytteet: Array = o.get_meta("naytteet")
		var nyt := alusta.bake_mesh_from_current_skeleton_pose().get_faces()
		var osa_verkko := o.bake_mesh_from_current_skeleton_pose()
		var osa_nyt := Asento.kolmiot(osa_verkko)
		var of := osa_verkko.get_faces()
		var syvin := 0.0
		var kohta := Vector3.ZERO
		var lapi := 0
		for e: Array in naytteet:
			var f: int = e[0]
			var w: Vector3 = e[1]
			var nn := (nyt[f + 2] - nyt[f]).cross(nyt[f + 1] - nyt[f]).normalized()
			var pn := nyt[f] * w.x + nyt[f + 1] * w.y + nyt[f + 2] * w.z
			var k: int = e[3] * 3
			var on := (of[k + 2] - of[k]).cross(of[k + 1] - of[k]).normalized() * float(e[4])
			if _matka(osa_nyt, pn, nn) < 0.08 or _matka(osa_nyt, pn, on) < 0.08:
				continue
			var m := _matka(osa_nyt, pn, -nn)
			if m < 0.03:  # muuten osa on vain siirtynyt sivuun näytteen päältä
				lapi += 1
				if m > syvin:
					syvin = m
					kohta = e[2]
		print("VIRKAPUKU %s %s %s: osan alla %d näytettä, läpi %d, syvin %.1f mm (lepopaikka %s)" % [nimi, asento, o.name, naytteet.size(), lapi, syvin * 1000.0, kohta.snapped(Vector3.ONE * 0.001)])
		if naytteet.is_empty() or syvin > {"Crouch_Idle": RAJA_KYYKKY, "Jog_Fwd": RAJA_JUOKSU}.get(asento, RAJA):
			_vika("%s %s: %s, kangas tulee %.1f mm läpi" % [nimi, asento, o.name, syvin * 1000.0])


## Alustan näytteet osan alla lepoasennossa: [kolmion ensimmäinen kärki, barysentriset painot, paikka, osan kolmio näytteen
## päällä, kolmion normaalin etumerkki ulospäin].
func _naytteet(lepo: PackedVector3Array, osa_verkko: Mesh) -> Array:
	var r := []
	var osa := Asento.kolmiot(osa_verkko)
	var of := osa_verkko.get_faces()
	for f in range(0, lepo.size(), 3):
		var n := (lepo[f + 2] - lepo[f]).cross(lepo[f + 1] - lepo[f]).normalized()
		for w: Vector3 in [Vector3(1, 1, 1) / 3.0, Vector3(0.96, 0.02, 0.02), Vector3(0.02, 0.96, 0.02), Vector3(0.02, 0.02, 0.96)]:
			var p := lepo[f] * w.x + lepo[f + 1] * w.y + lepo[f + 2] * w.z
			var h := Asento.osuma(osa, p, n)
			if not h.is_empty() and (h.position as Vector3).distance_to(p) <= 0.06:
				var k: int = h.face_index * 3
				var on := (of[k + 2] - of[k]).cross(of[k + 1] - of[k])
				r.append([f, w, p, h.face_index, 1.0 if on.dot(n) >= 0.0 else -1.0])
	return r


func _matka(t: TriangleMesh, p: Vector3, d: Vector3) -> float:
	var h := Asento.osuma(t, p, d)
	return INF if h.is_empty() else (h.position as Vector3).distance_to(p)


func _vika(s: String) -> void:
	vikoja += 1
	print("TESTI VIKA ", s)
