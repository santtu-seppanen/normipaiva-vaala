extends Node3D
## Soutuvene (scripts/soutuvene.gd) läheltä: vene sivulta, viistosti, ylhäältä ja sisältä, airot hankaimissa ja veneen
## sisällä, sekä kalastuspelin soutaja (fish_game.gd) vedon neljässä vaiheessa edestä, sivulta ja ylhäältä. Tarkistaa
## soutajan läpimenot veneeseen, ranteiden etäisyyden airoista ja lavan syvyyden vedossa ja palautuksessa.
## Ajo: tools/testit/aja.sh tscn tools/testit/vene_kuvat.tscn [kansio] [--osa=vene|soutu|mitta]
## mitta = vain luvut koko vedosta (soutajan omat läpimenot ja ranteiden paikat), toimii myös ilman ikkunaa.

const FishGame := preload("res://scripts/fish_game.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Lapimenot := preload("res://scripts/lapimenot.gd")
const Soutuvene := preload("res://scripts/soutuvene.gd")
const KUVAT := {
	"sivu": [Vector3(4.2, 1.1, -0.35), Vector3(0, 0.15, -0.35), 40.0], "keula": [Vector3(1.9, 1.3, -4.3), Vector3(0, 0.1, -0.6), 40.0],
	"pera": [Vector3(-1.8, 1.4, 3.7), Vector3(0, 0.1, 0.1), 40.0], "ylha": [Vector3(0, 4.6, -0.34), Vector3(0, 0, -0.35), 46.0],
	"sisus": [Vector3(0.25, 1.35, 1.75), Vector3(0, 0.0, -0.7), 55.0], "hankain": [Vector3(1.25, 0.95, 0.35), Vector3(0.55, 0.36, -0.28), 38.0]}

var vikoja := 0
var _out := "user://vene_kuvat"
var _cam: Camera3D


func _ready() -> void:
	var osa := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--osa="):
			osa = a.trim_prefix("--osa=")
		elif not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -140, 0)
	sun.shadow_enabled = true
	add_child(sun)
	_cam = Camera3D.new()
	add_child(_cam)
	if osa in ["", "vene"]:
		await _vene()
	if osa in ["", "soutu"]:
		await _soutu()
	if osa in ["", "mitta"]:
		await _mitta()
	print("TESTI valmis, vikoja %d" % vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)


func _pinta(y: float, vari: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = PlaneMesh.new()
	(m.mesh as PlaneMesh).size = Vector2(60, 60)
	var mm := StandardMaterial3D.new()
	mm.albedo_color = vari
	mm.roughness = 0.25 if y > -0.1 else 0.9
	m.material_override = mm
	m.position.y = y
	add_child(m)
	return m


func _vene() -> void:
	var maa := _pinta(-0.2, Color(0.42, 0.41, 0.36))
	for sisalla: bool in [false, true]:
		var n := Node3D.new()
		add_child(n)
		var t0 := Time.get_ticks_msec()
		Soutuvene.rakenna(n, {"airot_sisalla": sisalla})
		var kolmioita := 0
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			kolmioita += mi.mesh.get_faces().size() / 3
		print("VENE airot %s: %d ms, %d kolmiota" % ["sisällä" if sisalla else "hankaimissa", Time.get_ticks_msec() - t0, kolmioita])
		for k: String in KUVAT:
			if sisalla and not k in ["ylha", "keula"]:
				continue
			_kohde(KUVAT[k][0], KUVAT[k][1], KUVAT[k][2])
			await _kuva("vene_%s%s" % [k, "_airot_sisalla" if sisalla else ""])
		n.free()
	maa.free()


## Kalastuspeli irrallaan: soutaja ja airot pelin omalla koodilla, vaihe pakotettu.
func _soutu() -> void:
	var vesi := _pinta(0.0, Color(0.12, 0.2, 0.24))
	var g := FishGame.new()
	add_child(g)
	g.set_process(false)
	for c in g.get_children():
		if c is CanvasLayer:
			(c as CanvasLayer).visible = false
	await get_tree().process_frame
	var boat: Node3D = g._boat
	for k in 5:
		var vaihe: String = ["alku", "veto", "loppu", "palautus", "vapa"][k]
		g._row_t = k * 0.25 if k < 4 else 0.0
		g._rod.visible = k == 4
		g.pose(k < 4, k < 4)
		boat.position.y = Soutuvene.KELLUU
		for i in 4:
			await get_tree().process_frame
		for lr: String in ["_l", "_r"]:  # ranne tavoitteessaan (otteen paikka)
			var kohde: Vector3 = g._rower._ik["arm" + lr][3]
			var rako: float = (g._rower.bone_position("hand" + lr) as Vector3).distance_to(kohde)
			if rako > 0.006:
				_vika("soutu %s: ranne%s %.1f cm otteen paikasta" % [vaihe, lr, rako * 100.0])
		var lavat := []
		for pv: Node3D in g._oars:
			var s := signf(pv.position.x)
			lavat.append(snappedf((pv.get_child(0) as Node3D).to_global(Vector3(s * Soutuvene.LAVAN_KESKI, 0, 0)).y - boat.global_position.y + Soutuvene.KELLUU, 0.01))
		var lapi: int = Asento.solids(g._rower, boat, 1.5)
		print("VENE soutu %s: läpimenoja %d, lapojen korkeus vedestä %s" % [vaihe, lapi, lavat])
		if lapi > 0:
			_vika("soutaja (%s): %d läpimenoa" % [vaihe, lapi])
		var p := boat.global_position
		var b := boat.global_basis
		for kk: Array in [["edesta", Vector3(0.7, 1.35, -2.3), Vector3(0, 0.5, -0.35), 34.0], ["sivulta", Vector3(2.6, 1.15, -0.5), Vector3(0, 0.45, -0.45), 34.0],
				["ylhaalta", Vector3(0, 3.0, -0.45), Vector3(0, 0, -0.5), 42.0], ["takaa", Vector3(0.6, 2.6, 4.6), Vector3(0, 0.3, 0), 45.0]]:
			_kohde(p + b * (kk[1] as Vector3), p + b * (kk[2] as Vector3), kk[3])
			await _kuva("soutu_%d_%s_%s" % [k, vaihe, kk[0]])
	g.free()
	vesi.free()


## Koko veto ja virveli: soutajan kädet eivät saa olla reisissä tai vartalossa edes ilman korjainta (lapimenot.gd siirtäisi
## käden irti airosta), ja ranteiden on oltava otteen paikassa.
func _mitta() -> void:
	var g := FishGame.new()
	add_child(g)
	g.set_process(false)
	await get_tree().process_frame
	for k in 17:
		g._row_t = k / 16.0 if k < 16 else 0.0
		g._rod.visible = k == 16
		var nimi := "vaihe %.2f" % g._row_t if k < 16 else "vapa"
		g.pose(true, true)
		Lapimenot.pois = true
		g._rower.refresh_pose()
		var omat: Array = Lapimenot.mittaa(g._rower)
		Lapimenot.pois = false
		g._rower.refresh_pose()
		var raot := []
		for lr: String in ["_l", "_r"]:
			raot.append(snappedf((g._rower.bone_position("hand" + lr) as Vector3).distance_to(g._rower._ik["arm" + lr][3]) * 100.0, 0.1))
		print("MITTA %s: omat läpimenot %s, ranteet %s cm" % [nimi, omat, raot])
		if not omat.is_empty() or maxf(raot[0], raot[1]) > 0.6:
			_vika("soutaja %s: %s, ranteet %s cm otteesta" % [nimi, omat, raot])
	g.free()


func _kohde(a: Vector3, b: Vector3, fov: float) -> void:
	_cam.fov = fov
	_cam.current = true
	_cam.look_at_from_position(a, b, Vector3.UP if absf((b - a).normalized().y) < 0.97 else Vector3.FORWARD)


func _vika(s: String) -> void:
	vikoja += 1
	print("TESTI VIKA ", s)


func _kuva(nimi: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, nimi])
