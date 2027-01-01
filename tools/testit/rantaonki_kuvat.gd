extends Node3D
## Rantakalastus (scripts/shore_fish_game.gd) studiossa ilman maailmaa: onki, virveli ja perhovapa kädessä, koho ja uistin vedessä.
## Tarkistaa, että kädet yltävät vavalle. Ajo: tools/testit/aja.sh tscn tools/testit/rantaonki_kuvat.tscn

const Peli := preload("res://scripts/shore_fish_game.gd")
const B := preload("res://scripts/build.gd")

var _out := "user://rantaonki"
var _virheet := 0
var _vain := ""  # --vain=onki,perho


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			_vain = a.trim_prefix("--vain=")
		elif not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.62, 0.74, 0.86)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.8, 0.88, 1.0)
	we.environment.ambient_light_energy = 0.6
	we.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -150, 0)
	sun.shadow_enabled = true
	add_child(sun)
	B.mesh(self, B.boxm(Vector3(40, 1.0, 8)), Vector3(0, -0.2, 4.2), Color(0.42, 0.46, 0.24))  # ranta: pinta y 0,3
	var vesi := B.mesh(self, B.boxm(Vector3(80, 0.02, 80)), Vector3(0, -0.01, -36), Color(0.12, 0.25, 0.34))
	(vesi.material_override as StandardMaterial3D).roughness = 0.15
	for v: Array in [["onki", ""], ["virveli", ""], ["virveli", "ukko"], ["perho", ""]].filter(func(x: Array) -> bool: return _vain == "" or x[0] in _vain.split(",")):
		var g := Peli.new()
		g.gear = v[0]
		g.lure = v[1]
		g.worms = 5
		g.spot = Vector3(0, 0.3, 0.6)
		g.dir = Vector3(0, 0, -1)
		g.surface_y = 0.0
		g.water = func(p: Vector3) -> bool: return p.z < 0.1
		if v[0] == "perho":
			g.fly = {"type": "kuiva", "name": "Europa 12", "quality": 0.9}
		add_child(g)
		var nimi: String = v[0] + ("_" + v[1] if v[1] != "" else "")
		await _odota(30)
		g._msg.visible = false
		await _kuva(nimi + "_1_alku")
		var cam := Camera3D.new()
		cam.fov = 26.0
		add_child(cam)
		cam.current = true
		for k: Array in [["2_kadet_oikea", Vector3(1.3, 1.5, -0.8)], ["3_kadet_vasen", Vector3(-0.9, 1.65, -1.2)]]:
			cam.look_at_from_position(k[1], Vector3(0.08, 1.36, 0.25))
			await _odota(2)
			await _kuva("%s_%s" % [nimi, k[0]])
		if "--hae" in OS.get_cmdline_user_args():
			await _hae(g, nimi)
		await _kadet(g, nimi)
		g._bob = Vector3(0.4, 0.0, -4.0)
		g._float.position = g._bob
		g._float.visible = true
		g._state = "wait" if v[0] != "perho" else "drift"
		g._bite_at = 99.0
		await _odota(8)
		cam.fov = 14.0
		cam.look_at_from_position(g._float.position + Vector3(0.7, 0.5, 1.3), g._float.position + Vector3(0, 0.04, 0))
		await _kuva(nimi + "_4_vedessa")
		g._cam.current = true
		await _odota(20)
		await _kuva(nimi + "_5_odotus")
		cam.queue_free()
		g.queue_free()
		await _odota(2)
	print("RANTAONKI %s" % ("OK" if _virheet == 0 else "VIKOJA %d" % _virheet))
	get_tree().quit(0 if _virheet == 0 else 1)


## Kämmenen suurin väli vavasta (miinus = vavan sisällä) 1,5 s:n aikana: hengitysanimaatio heiluttaa olkapäitä, joten yksi hetki ei riitä. 6 mm saa jäädä.
func _kadet(g: Node3D, nimi: String) -> void:
	var suurin := {"_r": 0.0, "_l": 0.0}
	var alku := Time.get_ticks_msec()
	while Time.get_ticks_msec() - alku < 1500:
		await get_tree().process_frame
		var v := _valit(g, nimi)
		for lr: String in suurin:
			suurin[lr] = v[lr] if absf(v[lr]) > absf(suurin[lr]) else suurin[lr]
	for lr: String in suurin:
		print("RANTAONKI %s: käsi%s väli %.0f mm vavasta" % [nimi, lr, suurin[lr] * 1000.0])
		if absf(suurin[lr]) > 0.006:
			_virheet += 1
			push_warning("TESTI VIKA rantaonki: %s käsi%s ei yllä vavalle (väli %.0f mm)" % [nimi, lr, suurin[lr] * 1000.0])


## Otteen haku (--hae): oikean käden sormisuunnat, jokaisesta pienin ja suurin väli (mm) sekunnin ajalta.
func _hae(g: Node3D, nimi: String) -> void:
	var alkup: Vector3 = g._sormet["_r"]
	for so: Vector3 in [Vector3(0.87, 0.5, 0.25), Vector3(0.5, 0.87, 0.1), Vector3(0.2, 1.0, 0.0), Vector3(0.6, 0.6, -0.5), Vector3(0.7, 0.4, 0.7), Vector3(1.0, 0.1, 0.2), Vector3(0.3, 0.8, 0.5), Vector3(0.9, 0.3, -0.3)]:
		g._sormet["_r"] = so
		await _odota(6)
		var pie := INF
		var suu := -INF
		var alku := Time.get_ticks_msec()
		while Time.get_ticks_msec() - alku < 900:
			await get_tree().process_frame
			var v: float = _valit(g, nimi)["_r"]
			pie = minf(pie, v)
			suu = maxf(suu, v)
		print("HAKU %s oikea: %.0f … %.0f mm, sormet %s" % [nimi, pie * 1000.0, suu * 1000.0, so])
	g._sormet["_r"] = alkup


## Kämmenen väli vavasta (m): keskisormen tyven etäisyys akselista, josta vähennetään vavan säde ja täyden otteen 30 mm.
func _valit(g: Node3D, nimi: String) -> Dictionary:
	var sk: Skeleton3D = g._body.skeleton
	var out := {}
	for lr: String in ["_r", "_l"]:
		var rystys := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("middle_01" + lr)).origin
		var kohta: Vector2 = g._vapa.oikea if lr == "_r" else g._vapa.vasen
		var vapa: Vector3 = g._rod.global_transform * Vector3(0, kohta.x, 0) if nimi != "perho" or lr == "_r" else g._siimakasi()
		var ak: Vector3 = g._rod.global_transform.basis.y.normalized()
		var d := rystys - vapa
		if nimi != "perho" or lr == "_r":
			d -= ak * clampf(d.dot(ak), -0.04, 0.04)  # käsi saa liukua vavalla 4 cm
		out[lr] = d.length() - kohta.y - 0.030
	return out


func _odota(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _kuva(nimi: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, nimi])
