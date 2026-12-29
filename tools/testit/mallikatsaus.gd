extends Node3D
## Liian yksinkertaisten mallien katselmus: rakentaa jokaisen listan funktion mallin yksinään, laskee osat ja kolmiot ja kuvaa sen
## samassa valossa ja rajauksessa. Lista tulee koodihausta (palikat.py). Puuttuvat parametrit arvataan tyypin mukaan, joten osa funktioista
## ei rakennu ilman omaa kohtaustaan: ne tulostuvat rivinä OHI, ja skriptivirheet niistä kuuluvat asiaan. Listan rivin viides sana on
## ensimmäisen tekstiparametrin arvo (esim. "santtu_puuhat prop_model 1 1 kirves").
## Ajo: python3 tools/testit/palikat.py > lista.txt; tools/testit/aja.sh tscn tools/testit/mallikatsaus.tscn -- --lista=/polku/lista.txt [--osa=0/3]

const KOKO := Vector2i(400, 320)

var _out := "user://mallikatsaus"
var _vp: SubViewport
var _cam: Camera3D


func _ready() -> void:
	var lista := ""
	var osa := [0, 1]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lista="):
			lista = a.trim_prefix("--lista=")
		elif a.begins_with("--osa="):
			osa = Array(a.trim_prefix("--osa=").split("/")).map(func(x: String) -> int: return int(x))
		elif not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	_studio()
	var rivit := FileAccess.get_file_as_string(lista).split("\n", false)
	for i in rivit.size():
		if i % int(osa[1]) == int(osa[0]):
			await _kuvaa(rivit[i].split(" "))
	print("TESTI valmis, vikoja 0")
	get_tree().quit(0)


func _studio() -> void:
	_vp = SubViewport.new()
	_vp.size = KOKO
	_vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.msaa_3d = Viewport.MSAA_2X
	add_child(_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.67, 0.72)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.9, 1.0)
	env.ambient_light_energy = 0.65
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -35, 0)
	_vp.add_child(sun)
	_cam = Camera3D.new()
	_cam.fov = 35.0
	_vp.add_child(_cam)
	_cam.current = true


## Arvaus puuttuvalle parametrille. Solmuparametri on aina mallin juuri.
func _arvo(a: Dictionary, juuri: Node3D) -> Variant:
	match int(a.type):
		TYPE_OBJECT:
			var luokka := StringName(a["class_name"])
			if luokka != &"Node3D" and ClassDB.is_parent_class(luokka, &"Node3D") and ClassDB.can_instantiate(luokka):  # esim. StaticBody3D
				var n := ClassDB.instantiate(luokka) as Node3D
				juuri.add_child(n)
				return n
			return juuri if luokka == &"Node3D" or ClassDB.is_parent_class(&"Node3D", luokka) else null
		TYPE_VECTOR3: return Vector3.ZERO
		TYPE_VECTOR2: return Vector2.ONE
		TYPE_COLOR: return Color(0.55, 0.4, 0.28)
		TYPE_FLOAT: return 1.0
		TYPE_INT: return 1
		TYPE_BOOL: return true
		TYPE_STRING: return ""
		TYPE_STRING_NAME: return &""
		TYPE_CALLABLE: return _tasainen  # maan korkeus (x, z)
		TYPE_DICTIONARY: return {}
		TYPE_ARRAY: return []
		TYPE_TRANSFORM3D: return Transform3D.IDENTITY
		TYPE_BASIS: return Basis.IDENTITY
	return null


func _tasainen(_x: float, _z: float) -> float:
	return 0.0


func _kuvaa(r: PackedStringArray) -> void:
	var teksti := r[4] if r.size() > 4 else ""
	var nimi := "%s.%s%s" % [r[0], r[1], "" if teksti == "" else "-" + teksti]
	var skripti := load("res://scripts/%s.gd" % r[0]) as GDScript
	var tieto := {}
	for m in skripti.get_script_method_list():
		if m.name == r[1]:
			tieto = m
			break
	if tieto.is_empty():
		print("OHI %s: funktiota ei löydy" % nimi)
		return
	print("MALLI %s" % nimi)  # viimeinen rivi ennen jumia tai kaatumista kertoo syyllisen
	var juuri := Node3D.new()
	_vp.add_child(juuri)
	var arvot := []
	for i in (tieto.args as Array).size() - (tieto.default_args as Array).size():
		arvot.append(teksti if int(tieto.args[i].type) == TYPE_STRING else _arvo(tieto.args[i], juuri))
	var kohde: Variant = skripti
	var olio: Object = null
	if not (int(tieto.flags) & METHOD_FLAG_STATIC):
		olio = skripti.new()
		kohde = olio
		for m in skripti.get_script_property_list():  # puuttuvat juurisolmut (kamera, vene, huone): malli rakentuu niiden alle
			var luokka := StringName(m["class_name"])
			if int(m.type) == TYPE_OBJECT and luokka in [&"Node3D", &"Camera3D"] and olio.get(m.name) == null:
				var n: Node3D = Camera3D.new() if luokka == &"Camera3D" else Node3D.new()
				juuri.add_child(n)
				olio.set(m.name, n)
		_cam.current = true
	var tulos: Variant = kohde.callv(r[1], arvot)
	if tulos is Mesh:  # funktio palauttaa pelkän verkon
		var verkko := MeshInstance3D.new()
		verkko.mesh = tulos
		juuri.add_child(verkko)
	for osa: Variant in ((tulos as Dictionary).values() if tulos is Dictionary else [tulos]):
		if osa is Node3D and (osa as Node3D).get_parent() == null and osa != olio:
			juuri.add_child(osa)
	if olio is Node:
		for c in (olio as Node).get_children():
			(olio as Node).remove_child(c)
			juuri.add_child(c)
	var t := {"osia": 0, "kolmioita": 0, "raja": AABB(), "on": false}
	_mittaa(juuri, t)
	if t.on:
		var b: AABB = t.raja
		var sade := maxf(b.size.length() / 2.0, 0.01)
		var kesk := b.get_center()
		_cam.near = sade * 0.05
		_cam.far = sade * 20.0
		_cam.look_at_from_position(kesk + Vector3(0.62, 0.48, 0.95).normalized() * sade / sin(deg_to_rad(17.0)) * 0.92, kesk, Vector3.UP)
		for i in 2:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_vp.get_texture().get_image().save_png(_out.path_join(nimi.replace("/", "-") + ".png"))
		print("KATSAUS %s osia=%d kolmioita=%d koko=%.2fx%.2fx%.2f" % [nimi, t.osia, t.kolmioita, b.size.x, b.size.y, b.size.z])
	else:
		print("OHI %s: ei verkkoja" % nimi)
	juuri.free()
	if olio is Node and is_instance_valid(olio):
		olio.free()


func _mittaa(n: Node, t: Dictionary) -> void:
	for c in n.get_children():
		var mi := c as MeshInstance3D
		if mi != null and mi.mesh != null and mi.is_visible_in_tree():
			t.osia += 1
			for i in mi.mesh.get_surface_count():
				var ar := mi.mesh.surface_get_arrays(i)
				var ix: Variant = ar[Mesh.ARRAY_INDEX]
				t.kolmioita += (ix.size() if ix != null else ar[Mesh.ARRAY_VERTEX].size()) / 3
			var b := mi.global_transform * mi.get_aabb()
			t.raja = (t.raja as AABB).merge(b) if t.on else b
			t.on = true
		_mittaa(c, t)
