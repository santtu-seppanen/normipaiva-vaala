extends Node3D
## Kaisuan koneet: (1) diesel loppuu vauhdissa: traktori rullaa seis (myös kaasu pohjassa) ja moottori sammuu; (2) jokaisen työkoneen eteen
## mahtuu suoraan: traktorin mittainen laatikko koneen etusuuntaan TILA_M metriä ilman osumaa rakennukseen tai toiseen koneeseen.
## Ajo: tools/testit/aja.sh tscn tools/testit/kaisua_koneet.tscn

const OnFoot := preload("res://scripts/on_foot.gd")
const Kanto := preload("res://scripts/kanto.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Kaisua := preload("res://scripts/kaisua.gd")
const Paikka := preload("res://scripts/maatila_paikka.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const TILA_M := 9.0  # traktori 4,5 m, saman verran varaa oikaista ennen peruutusta

var _vikoja := 0
var _out := "user://kaisua_koneet"
var k: Node3D


func _vika(t: String) -> void:
	_vikoja += 1
	print("TESTI VIKA " + t)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.62, 0.74, 0.88)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.85, 0.88, 0.95)
	we.environment.ambient_light_energy = 0.7
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 40, 0)
	sun.shadow_enabled = true
	add_child(sun)
	_maa(Vector2(-213, 126), 46.0)
	k = Kaisua.new()
	add_child(k)
	if not k.built:
		k.build()
	_aja.call_deferred()


## Maa törmäyspintana ja verkkona pihan ympärillä (mokki.gd korkeusmalli).
func _maa(c: Vector2, r: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int(r)
	for ix in range(-n, n, 2):
		for iz in range(-n, n, 2):
			for q: Array in [[0, 0], [2, 0], [2, 2], [0, 0], [2, 2], [0, 2]]:
				var x: float = c.x + ix + q[0]
				var z: float = c.y + iz + q[1]
				st.add_vertex(Vector3(x, Mokki.mesh_h(x, z), z))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.33, 0.42, 0.22)
	mi.material_override = m
	add_child(mi)
	mi.create_trimesh_collision()


func _aja() -> void:
	for i in 10:
		await get_tree().physics_frame
	if not "--vain=kanisteri" in OS.get_cmdline_user_args():
		await _tila()
		await _diesel()
	await _kanisteri()
	print("TESTI valmis, vikoja %d" % _vikoja)
	get_tree().quit(1 if _vikoja > 0 else 0)


## Tasaisella ja 6 asteen alamäessä (iso laatta kaukana pihasta): kaasu pohjassa, sitten tankki tyhjäksi.
func _diesel() -> void:
	var t: CharacterBody3D = k.traktori
	for kulma: float in [0.0, 6.0]:
		var laatta := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(40, 1, 400)
		cs.shape = bs
		laatta.add_child(cs)
		add_child(laatta)
		laatta.global_position = Vector3(3000, 130, 0)
		laatta.rotation.x = deg_to_rad(-kulma)  # -Z (ajosuunta) alaspäin
		t.global_position = laatta.global_transform * Vector3(0, 0.8, 150)
		t.global_rotation = Vector3.ZERO
		t.velocity = Vector3.ZERO
		t.fuel = 1.0
		t.set_driven(true)
		Input.action_press("forward")
		for i in 60 * 6:
			await get_tree().physics_frame
		var vauhti: float = t.speed
		t.fuel = 0.0
		var alku := t.global_position
		var pysahtyi := -1.0
		for i in 60 * 12:
			await get_tree().physics_frame
			if absf(t.speed) < 0.05:
				pysahtyi = i / 60.0
				break
			if i % 120 == 0:
				print("DIESEL %d astetta, tyhjä %d s: %.1f km/h" % [kulma, i / 60, t.speed * 3.6])
		Input.action_release("forward")
		print("DIESEL %d astetta: %.1f km/h, tyhjänä pysähtyi %.1f s ja %.1f m" % [kulma, vauhti * 3.6, pysahtyi, t.global_position.distance_to(alku)])
		if vauhti < 4.0:
			_vika("traktori ei päässyt vauhtiin (%.1f m/s)" % vauhti)
		if pysahtyi < 0.0:
			_vika("traktori ei pysähtynyt tyhjällä tankilla (%.1f km/h)" % (t.speed * 3.6))
		t.set_driven(false)
		laatta.queue_free()


## Dieselin haku jalan: kanisteri säiliön vieressä maassa, säiliöltä käteen, kädestä traktorin tankkiin ja takaisin säiliön viereen.
func _kanisteri() -> void:
	var w := OnFoot.new()
	add_child(w)
	w.set_physics_process(false)
	var s: Node3D = k._diesel
	var maassa: Node3D = k._kanisteri_maassa
	var rako := [INF, -INF]  # pohjan reunat soran pinnasta (sora 3 cm maan yllä)
	for q: Vector2 in [Vector2(-0.07, -0.15), Vector2(0.07, -0.15), Vector2(-0.07, 0.15), Vector2(0.07, 0.15)]:
		var p: Vector3 = k.to_local(maassa.to_global(Vector3(q.x, -Kanto.KANISTERI_POHJA, q.y)))
		var d: float = p.y - k._gy(p.x, p.z) - 0.03
		rako = [minf(rako[0], d), maxf(rako[1], d)]
	print("KANISTERI säiliön vieressä: pohja %.3f..%.3f m soran pinnasta" % rako)
	if not maassa.is_visible_in_tree() or rako[0] < -0.02 or rako[1] > 0.005:
		_vika("kanisteri ei ole säiliön vieressä maassa (%.3f..%.3f m)" % rako)
	w.global_position = s.to_global(Vector3(0.5, 0, -1.7))
	w.global_position.y = k.to_global(Vector3(0, k._gy(k.to_local(w.global_position).x, k.to_local(w.global_position).z), 0)).y + 0.03
	w.rotation.y = s.global_rotation.y + PI * 0.8
	var cam := Camera3D.new()
	cam.fov = 45.0
	add_child(cam)
	cam.current = true
	w.visible = false
	await _kan_kuva(cam, "kanisteri_maassa", maassa.global_position + s.global_basis * Vector3(0.5, 0.5, -1.4), maassa.global_position - Vector3(0, 0.12, 0))
	w.visible = true
	k._diesel_walk_logic(w, k.to_local(w.global_position), true)
	if w._kanister == null or maassa.visible:
		_vika("kanisteri ei tullut käteen säiliöltä")
	await _kan_kuva(cam, "kanisteri_kadessa", w.global_position + s.global_basis * Vector3(1.9, 1.3, -1.6), w.global_position + Vector3(0, 0.75, 0))
	var t: CharacterBody3D = k.traktori
	t.set_physics_process(false)
	t.global_position = w.global_position + Vector3(2.0, 0, 0)
	t.fuel = 0.0
	k._diesel_walk_logic(w, k.to_local(w.global_position), true)
	print("KANISTERI kaadettu: diesel %.2f, kädessä %s, säiliön vieressä %s" % [t.fuel, w._kanister != null, maassa.visible])
	if absf(t.fuel - 0.35) > 0.001 or w._kanister != null or not maassa.visible:
		_vika("kanisterin kaato tankkiin ei onnistunut")
	w.queue_free()


func _kan_kuva(cam: Camera3D, nimi: String, mista: Vector3, minne: Vector3) -> void:
	cam.look_at_from_position(mista, minne, Vector3.UP)
	for i in 4:
		await get_tree().process_frame
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(nimi + ".png"))


func _tila() -> void:
	var space := get_world_3d().direct_space_state
	for id: String in k.koneet:
		var r: Node3D = k.koneet[id].root
		var eteen := -r.global_basis.z.normalized()
		var box := BoxShape3D.new()
		box.size = Vector3(1.9, 1.2, 0.4)
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = box
		q.transform = Transform3D(r.global_basis.orthonormalized(), r.global_position + Vector3(0, 1.4, 0) + eteen * 0.6)
		q.motion = eteen * 16.0
		q.collision_mask = 1
		var ohi: Array[RID] = [(k.traktori as CollisionObject3D).get_rid()]
		for c in r.find_children("*", "CollisionObject3D", true, false):
			ohi.append((c as CollisionObject3D).get_rid())
		q.exclude = ohi
		var f := space.cast_motion(q)
		var m := 0.6 + 16.0 * float(f[0])
		var este := ""
		if f[0] < 1.0:
			q.transform.origin += q.motion * float(f[1])
			q.motion = Vector3.ZERO
			for h in space.intersect_shape(q, 4):
				este += " " + str(k.get_path_to(h.collider)) if k.is_ancestor_of(h.collider) else " " + str(h.collider.name)
		# Muut koneet edessä (ei törmäyskappaletta): keskipiste alle 2 m keskiviivasta.
		for id2: String in k.koneet:
			if id2 == id:
				continue
			var d: Vector3 = k.koneet[id2].root.global_position - r.global_position
			var s := d.dot(eteen)
			var sivu := absf(d.cross(eteen).y)
			if s > 0.6 and s < m and sivu < 2.0:
				m = s
				este = " " + id2
		print("TILA %s: edessä %.1f m%s" % [id, m, este])
		if m < TILA_M:
			_vika("%s: edessä vain %.1f m (%s)" % [id, m, este.strip_edges()])
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	var y0: float = Mokki.mesh_h(-206.0, 130.0)
	cam.look_at_from_position(Vector3(-206, y0 + 34.0, 131.0), Vector3(-206, y0, 130), Vector3.FORWARD)
	await Ruutu.kuva(self, _out + "/piha_ylhaalta.png")
	cam.look_at_from_position(Vector3(-207, y0 + 5.0, 129), Vector3(-200, y0 + 0.5, 140), Vector3.UP)
	await Ruutu.kuva(self, _out + "/piha_koneet.png")
	cam.queue_free()
