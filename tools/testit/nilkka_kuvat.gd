extends Node3D
## Paljas sääri ja mallin sukka (scripts/nilkka.gd, V-654): säären ja sukan suun väliin ei jää rakoa. Tausta on magenta, ja säären
## keskiviivaa seurataan kuvasta polvesta nilkkaan: taustan väri viivalla on rako. NILKKA-rivit: raon korkeus pikseleinä.
## Ajo: tools/testit/aja.sh tscn tools/testit/nilkka_kuvat.tscn [--ilman]  (--ilman: kaista piilossa, testin pitää löytää rako)

const Looks := preload("res://scripts/looks.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const TAUSTA := Color(1, 0, 1)

var out := "user://nilkka"
var cam: Camera3D
var vikoja := 0


func _ready() -> void:
	var ilman := "--ilman" in OS.get_cmdline_user_args()
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = TAUSTA
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.8, 0.82)
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 150, 0)
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = 20.0
	add_child(cam)
	cam.current = true
	var shortsit := {"shorts_y": 0.72, "pants": Color(0.2, 0.3, 0.5), "shirt": Color(0.7, 0.7, 0.72), "bare_skin": Color(0.93, 0.74, 0.62)}
	var lista := {"mummo1": Looks.MUMMOT[0], "mummo3": Looks.MUMMOT[2]}
	for r: Array in [["mies_kavelykenka", "m_norm", "kavelykenka"], ["mies_lenkkari", "m_heavy", "lenkkari"], ["vanha_kavelykenka", "m_old", "kavelykenka"],
			["nainen_lenkkari", "f_norm", "lenkkari"], ["nainen_kavelykenka", "f_strippari", "kavelykenka"], ["hoikka_lenkkari", "f_slim", "lenkkari"]]:
		lista[r[0]] = shortsit.merged({"model": "male" if r[1].begins_with("m_") else "female", "mpfb_kind": r[1], "shoe": r[2], "shoes": Color(0.2, 0.14, 0.1)})
	for nimi: String in lista:
		var ch: Node3D = Looks.make(self, lista[nimi])
		if ilman:
			for mi in ch.find_children("Nilkka", "MeshInstance3D", true, false):
				(mi as Node3D).visible = false
		var suurin := 0
		for liike: Array in [["Idle", 0.5], ["Walk", 0.35], ["Walk", 0.85]]:
			ch.play(liike[0], 0.0)
			await get_tree().process_frame
			ch.anim.seek(float(liike[1]), true)
			ch.anim.speed_scale = 0.0
			for f in 3:
				await get_tree().process_frame
			for suunta: int in [0, 180, 35]:
				suurin = maxi(suurin, await _kuva(ch, "%s_%s%d_%d" % [nimi, String(liike[0]).to_lower(), int(float(liike[1]) * 100), suunta], suunta, suunta != 35))
			ch.anim.speed_scale = 1.0
		print("NILKKA %s: rako enintään %d px" % [nimi, suurin])
		if suurin > 0:
			vikoja += 1
			print("TESTI VIKA %s: säären ja sukan välissä on rako (%d px)" % [nimi, suurin])
		ch.queue_free()
		await get_tree().process_frame
	print("TESTI valmis" if vikoja == 0 else "TESTI VIKA rako %d hahmolla" % vikoja)
	get_tree().quit()


## Kuva molemmista nilkoista; palauttaa suurimman raon säären keskiviivalla (px).
func _kuva(ch: Node3D, nimi: String, suunta: int, mittaa: bool) -> int:
	var sk: Skeleton3D = ch.skeleton
	var nivel := func(b: String) -> Vector3: return (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(b))).origin
	var kohde: Vector3 = (nivel.call("foot_l") + nivel.call("foot_r")) * 0.5 + Vector3(0, 0.08, 0)
	cam.look_at_from_position(kohde + Vector3(0, 0.12, 0) + (-ch.global_basis.z).rotated(Vector3.UP, deg_to_rad(suunta)) * 1.5, kohde)
	await Ruutu.kuva(self, "%s/%s.png" % [out, nimi])
	if not mittaa:
		return 0
	var img := get_viewport().get_texture().get_image()
	var rako := 0
	for puoli: String in ["l", "r"]:
		var a: Vector2 = cam.unproject_position(nivel.call("calf_" + puoli))
		var b: Vector2 = cam.unproject_position(nivel.call("foot_" + puoli))
		var n := 0
		for k in int(a.distance_to(b)):
			var p := a.lerp(b, k / a.distance_to(b))
			if p.y < 0.0 or p.y >= img.get_height() or p.x < 0.0 or p.x >= img.get_width():
				continue
			var c := img.get_pixelv(Vector2i(p))
			n = n + 1 if c.r > 0.85 and c.b > 0.85 and c.g < 0.25 else 0
			rako = maxi(rako, n)
	return rako
