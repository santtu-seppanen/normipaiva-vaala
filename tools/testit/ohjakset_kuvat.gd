extends Node3D
## Keisarin kyydin ajajan kädet ohjaksilla (keisarin_kyyti_game.gd) ilman pelimaailmaa: ohjas kulkee nyrkin läpi, ranne pääsee
## tavoiteasentoon, sormet ovat ohjaksen pinnassa ja kädet irti housuista. Lähikuvat edestä, sivulta, päältä ja ajajan silmistä.
## Ajo: tools/testit/aja.sh tscn tools/testit/ohjakset_kuvat.tscn

const Game := preload("res://scripts/keisarin_kyyti_game.gd")
const Ote := preload("res://scripts/ote.gd")

var vikoja := 0


func _ready() -> void:
	var out := "user://ohjakset"
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var g := Game.new()
	g.auto = true
	add_child(g)
	for i in 40:
		await get_tree().process_frame
	_mittaa(g, "seis")
	var o: Vector3 = g.rig().position
	g.set_hud(false)
	for s: Array in [["edesta", Vector3(-0.28, 1.95, -1.15)], ["vasen", Vector3(-1.25, 1.85, -0.35)], ["oikea", Vector3(0.45, 1.95, -0.75)],
			["paalta", Vector3(-0.28, 2.75, -0.25)], ["silmista", Vector3(-0.28, 2.1, 0.12)], ["kiesit", Vector3(-1.5, 2.1, -2.2)]]:
		var nyrkit: Vector3 = o + _nyrkit(g)
		g.set_cam(o + (s[1] as Vector3), nyrkit)
		(g._cam as Camera3D).fov = 34.0 if s[0] != "kiesit" else 45.0
		(g._cam as Camera3D).near = 0.03
		for i in 3:
			await get_tree().process_frame
		await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join("ohjakset_%s.png" % s[0]))
	# Ajo: ohjaus vetää toista ohjasta.
	g.start_drive()
	g.auto = false
	for s: float in [-1.0, 1.0]:
		g.set_drive(12.0, 0.0, 4.4)
		g._xv = s * 2.0
		g.tick(0.0)
		for i in 2:
			await get_tree().process_frame
		_mittaa(g, "veto %+.0f" % s)
	print("TESTI valmis" if vikoja == 0 else "TESTI VIKA ohjaksissa %d vikaa" % vikoja)
	get_tree().quit()


## Nyrkkien keskikohta kärryn kehyksessä.
func _nyrkit(g: Node) -> Vector3:
	var t: Transform3D = g._cart.transform * g._dh.transform * g._driver.transform
	return t * ((g._ohjaspaa[0].position + g._ohjaspaa[1].position) * 0.5)


func _mittaa(g: Node, nimi: String) -> void:
	var c: Node3D = g._driver
	var sk: Skeleton3D = c.skeleton
	for i in 2:
		var lr: String = ["_l", "_r"][i]
		var ote: Dictionary = g._ohjasote[i]
		var h: Transform3D = c.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("hand" + lr))
		var paa: Node3D = g._ohjaspaa[i]
		var kulma := rad_to_deg((h.basis.orthonormalized() * (ote.up_axis as Vector3).normalized()).angle_to(paa.basis.y))
		kulma = minf(kulma, 180.0 - kulma)
		var ero: float = (h * (ote.center as Vector3)).distance_to(paa.position) * 1000.0
		var raot := Ote.gaps(c, lr, ote, 0.09, true)
		var o := []
		for k: String in raot:
			o.append("%s %.1f" % [k, float(raot[k]) * 1000.0])
		print("OHJAS %s %s: akseli %.1f°, paikka %.1f mm; %s" % [nimi, lr, kulma, ero, ", ".join(o)])
		if kulma > 8.0 or ero > 8.0:
			vikoja += 1
			print("TESTI VIKA %s %s: ohjas ei kulje nyrkin läpi (%.1f°, %.1f mm)" % [nimi, lr, kulma, ero])
