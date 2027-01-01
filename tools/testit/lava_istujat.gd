extends "res://scripts/vaala.gd"
## Oulujärven lavan pihan ja metsäbileiden istujat (vaala.gd _build_yard_teens, _build_party) ilman koko karttaa: maa on loiva rinne.
## Mittaa jokaisen istujan pakaroiden raon istuimen verkkoon ja kenkien raon maahan ja kuvaa istujat läheltä.
## Ajo: tools/testit/aja.sh tscn tools/testit/lava_istujat.tscn

var _out := "user://"
var _cam: Camera3D
var _viat := 0


func h(x: float, z: float) -> float:
	return 0.05 * x - 0.03 * z


func _process(_d: float) -> void:
	pass


func _kuva(nimi: String, mista: Vector3, minne: Vector3) -> void:
	_cam.look_at_from_position(mista, minne)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(nimi + ".png"))


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.62, 0.72, 0.8)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.7, 0.72, 0.78)
	we.environment.ambient_light_energy = 0.6
	add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-46, 35, 0)
	l.shadow_enabled = true
	add_child(l)
	_cam = Camera3D.new()
	_cam.fov = 40
	add_child(_cam)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Vector2 in [Vector2(-30, -30), Vector2(30, -30), Vector2(30, 30), Vector2(-30, -30), Vector2(30, 30), Vector2(-30, 30)]:
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(q.x, h(q.x, q.y), q.y))
	var maa := MeshInstance3D.new()
	maa.mesh = st.commit()
	maa.material_override = B.mat(Color(0.42, 0.52, 0.28))
	add_child(maa)
	_build_yard_teens(Vector2(-8, 0), Vector2(0.4, 1).normalized())
	_build_party(Vector2(8, 2), Vector2(0, 1))
	for k in 12:
		await get_tree().process_frame
	var n := 0
	for ch in party_people:
		if not ch.has_meta("istuin"):
			continue
		n += 1
		var tieto: Array = ch.get_meta("istuin")
		var isa := ch.get_parent() as Node3D
		var kolmiot := PackedVector3Array()
		for m in ([tieto[0]] + (tieto[0] as Node).find_children("*", "MeshInstance3D", true, false)):
			if m is MeshInstance3D and m.mesh != null:
				kolmiot.append_array(isa.global_transform.affine_inverse() * (m as Node3D).global_transform * (m.mesh as Mesh).get_faces())
		for vaihe in 6:
			ch.anim.advance(0.7)
			ch.refresh_pose()
			var pakara := INF
			for q in Pose.limb_points(ch, isa, ["pelvis", "thigh_l", "thigh_r"]):
				var y := Pose.pinta_y(kolmiot, q.x, q.z)
				if y > -INF and q.y > y - 0.3:
					pakara = minf(pakara, q.y - y)
			var kenka := {}
			for lr: String in ["_l", "_r"]:
				var ala := INF
				for q in Pose.limb_points(ch, self, ["foot" + lr, "ball" + lr]):
					ala = minf(ala, q.y - h(q.x, q.z))
				kenka[lr] = ala
			var hyva: bool = pakara > -0.025 and pakara < 0.01 and absf(kenka._l) < 0.04 and absf(kenka._r) < 0.04
			if vaihe == 0 or not hyva:
				print("%s %s vaihe %d: pakara %.1f mm istuimesta, kengät %.1f ja %.1f mm maasta" % ["LI OK" if hyva else "TESTI VIKA", ch.get_meta("nimi", "bileet"),
					vaihe, pakara * 1000.0, kenka._l * 1000.0, kenka._r * 1000.0])
			if not hyva:
				_viat += 1
				break
		var o := ch.global_position
		o.y = h(o.x, o.z)
		var e: Vector3 = -ch.global_transform.basis.z
		var s: Vector3 = ch.global_transform.basis.x
		await _kuva("istuja%d_etu" % n, o + e * 2.6 + s * 1.0 + Vector3(0, 1.1, 0), o + Vector3(0, 0.6, 0))
		await _kuva("istuja%d_sivu" % n, o + s * 2.7 + Vector3(0, 0.8, 0), o + Vector3(0, 0.55, 0))
	if n == 0:
		_viat += 1
		print("TESTI VIKA yhtään istujaa ei mitattu")
	await _kuva("piha", Vector3(-7, 2.0, 7.5), Vector3(-7.6, 0.4, 0))
	await _kuva("bileet", Vector3(8, 2.4, 10), Vector3(8, 0.6, 2))
	print("TESTI valmis, vikoja %d" % _viat)
	get_tree().quit()
