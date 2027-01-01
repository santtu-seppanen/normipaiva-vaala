extends Node3D
## Kaisuan nostolaitekoneet ja viljakärry traktorin perässä ilman tilaa (scripts/tyokoneet.gd, kaisua_ajoneuvo.gd): parkissa,
## nostettuna, työssä ja ajossa. Mittaa renkaiden ja koneen korkeuden maasta, että kone ei osu traktoriin, niittopalkin sylinterin
## ja kärryn kipin. Kuski on ratissa kuvissa. Ajo: tools/testit/aja.sh tscn tools/testit/tyokone_ajo.tscn [--kone=aura,aes]

const Ajoneuvo := preload("res://scripts/kaisua_ajoneuvo.gd")
const Koneet := preload("res://scripts/kaisua_koneet.gd")
const Tyokoneet := preload("res://scripts/tyokoneet.gd")
const Looks := preload("res://scripts/looks.gd")
const B := preload("res://scripts/build.gd")
## Työssä koneen alin kohta maasta (m): [alin sallittu, ylin sallittu]. Aura ja äes käyvät mullassa.
const TYOSSA := {"niittokone": [-0.03, 0.06], "aura": [-0.30, -0.08], "aes": [-0.10, -0.015], "kylvokone": [-0.08, -0.005], "karhotin": [0.0, 0.07]}

var _out := "user://"
var _cam: Camera3D
var _viat := 0
var _id := ""


func _ok(on: bool, t: String) -> void:
	print(("TK OK " if on else "TESTI VIKA ") + _id + ": " + t)
	if not on:
		_viat += 1


func _kuva(nimi: String, kone: Node3D, mista: Vector3, minne: Vector3) -> void:
	var tf := Transform3D(Basis(Vector3.UP, kone.global_rotation.y), kone.global_position)
	_cam.look_at_from_position(tf * mista, tf * minne)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(_id + "_" + nimi + ".png"))


func _fysiikka(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Koneen verkkojen kärkipisteet maailmassa (joka askel:s), ilman renkaita ja piilotettuja osia.
func _pisteet(root: Node3D, parts: Dictionary, askel := 5) -> PackedVector3Array:
	var ulos := PackedVector3Array()
	for n: Node in root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree():
			continue
		var pyora := false
		for w: Node in parts.get("wheels", []):
			pyora = pyora or w == g or w.is_ancestor_of(g)
		if pyora:
			continue
		var tf: Array[Transform3D] = []
		var mesh: Mesh
		if g is MultiMeshInstance3D:
			mesh = (g as MultiMeshInstance3D).multimesh.mesh
			for k in (g as MultiMeshInstance3D).multimesh.instance_count:
				tf.append(g.global_transform * (g as MultiMeshInstance3D).multimesh.get_instance_transform(k))
		elif g is MeshInstance3D:
			mesh = (g as MeshInstance3D).mesh
			tf.append(g.global_transform)
		if mesh == null:
			continue
		for s in mesh.get_surface_count():
			var v: PackedVector3Array = mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			for t in tf:
				for i in range(0, v.size(), askel):
					ulos.append(t * v[i])
	return ulos


func _alin(root: Node3D, parts: Dictionary) -> float:
	var y := INF
	for p in _pisteet(root, parts, 3):
		y = minf(y, p.y)
	return y


## Koneen pisteet, jotka ovat traktorin takarenkaiden sisällä (rengas: säde ja leveys traktorin kehyksessä).
func _renkaissa(tr: Node3D, root: Node3D, parts: Dictionary) -> int:
	var inv := tr.global_transform.affine_inverse()
	var n := 0
	var renkaat := []
	for w: Node3D in tr._model.rear:
		renkaat.append([inv * w.global_position, Koneet.T_REAR_R])
	assert(renkaat.size() == 2)
	for p in _pisteet(root, parts):
		var q := inv * p
		for r: Array in renkaat:
			var k: Vector3 = r[0]
			if absf(q.x - k.x) < 0.18 and Vector2(q.y - k.y, q.z - k.z).length() < float(r[1]) - 0.03:
				n += 1
	return n


func _ready() -> void:
	var koneet := ["niittokone", "aura", "aes", "kylvokone", "perakarry"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kone="):
			koneet = Array(a.trim_prefix("--kone=").split(","))
		elif not a.begins_with("--"):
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
	l.rotation_degrees = Vector3(-48, 35, 0)
	l.shadow_enabled = true
	add_child(l)
	_cam = Camera3D.new()
	_cam.fov = 42
	add_child(_cam)
	_cam.current = true
	var maa := StaticBody3D.new()
	add_child(maa)
	maa.add_child(B.box_shape(Vector3(400, 1, 400), Vector3(0, -0.5, 0)))
	B.mesh(maa, B.boxm(Vector3(400, 0.02, 400)), Vector3(0, -0.01, 0), Color(0.40, 0.50, 0.25))
	for i in koneet.size():
		_id = koneet[i]
		await _kone(Vector3(i * 40.0 - 80.0, 0, 0))
	print("TESTI valmis, vikoja %d" % _viat)
	get_tree().quit()


func _kone(paikka: Vector3) -> void:
	var k := Koneet.implement(self, _id)
	var root: Node3D = k.root
	var parts: Dictionary = k.parts
	var karry := _id == "perakarry"
	root.position = paikka
	await _fysiikka(3)
	await _kuva("1_parkissa", root, Vector3(-4.6, 2.1, -3.6) if not karry else Vector3(-7.0, 2.6, -3.0), Vector3(0.3, 0.5, 1.4) if not karry else Vector3(0, 0.8, 3.0))
	var alin := _alin(root, parts)
	_ok(absf(alin) < 0.02, "parkissa alin kohta %.0f mm maasta" % (alin * 1000.0))
	for w: Node3D in parts.get("wheels", []):
		var y: float = w.global_position.y - float(w.get_meta("sade"))
		_ok(absf(y) < 0.02, "rengas parkissa %.0f mm maasta" % (y * 1000.0))
	var tr := Ajoneuvo.new()
	tr.kind = "traktori"
	tr.to_local_fn = func(p: Vector3) -> Vector3: return p
	tr.height_fn = func(_x: float, _z: float) -> float: return 0.0
	tr.work_fn = func(_op: String, _c: Vector2, _s: Vector2, _hw: float, _hl: float) -> Dictionary: return {}
	add_child(tr)
	tr.position = paikka + Vector3(0, 0.05, -1.02)
	var kuski: Node3D = Ajoneuvo.kuski(tr._visual, "traktori", Looks.player())
	tr.hitch(_id, root, parts)
	await _fysiikka(150)
	alin = _alin(root, parts)
	_ok(alin > (0.18 if not karry else 0.05), "nostettuna alin kohta %.0f mm maasta" % (alin * 1000.0))
	_ok(_renkaissa(tr, root, parts) == 0, "nostettuna irti traktorin renkaista (%d pistettä)" % _renkaissa(tr, root, parts))
	await _kuva("2_nostettu", tr, Vector3(-6.0, 2.6, 6.2) if not karry else Vector3(-8.0, 3.2, 8.0), Vector3(0.2, 0.9, 1.2) if not karry else Vector3(0, 0.9, 2.6))
	await _kuva("2b_kytkenta", tr, Vector3(-1.9, 2.0, 1.4), Vector3(0, 0.9, 0.8))
	if parts.has("sylinteri"):
		_sylinteri(parts)
	if karry:
		await _karry(tr, parts)
	else:
		tr.set_working(true)
		await _fysiikka(150)
		alin = _alin(root, parts)
		var raja: Array = TYOSSA[_id]
		_ok(alin > raja[0] and alin < raja[1], "työssä alin kohta %.0f mm maasta" % (alin * 1000.0))
		_ok(_renkaissa(tr, root, parts) == 0, "työssä irti traktorin renkaista (%d pistettä)" % _renkaissa(tr, root, parts))
		if parts.has("sylinteri"):
			_sylinteri(parts)
		await _kuva("3_tyossa_taka", tr, Vector3(-4.8, 2.4, 7.4), Vector3(0.3, 0.6, 1.9))
		await _kuva("4_tyossa_etu", tr, Vector3(6.4, 2.0, -3.0), Vector3(0.7, 0.7, 1.6))
		await _kuva("5_paaty", tr, Vector3(-7.5, 1.0, 2.4), Vector3(0, 0.8, 1.6))
	await _kuva("6_kytkenta", tr, Vector3(-1.7, 1.75, 2.0) if not karry else Vector3(-2.2, 1.5, 2.0), Vector3(0, 0.75, 0.9))
	await _kuva("7_ylha", tr, Vector3(0.01, 11.5, 2.0), Vector3(0, 0, 2.0))
	var r0: Array = (parts.get("wheels", []) as Array).map(func(w: Node3D) -> float: return w.rotation.x)
	tr.driven = true
	tr.controls_enabled = true
	tr.autopilot = Vector2(1.0, 0.0)
	var alku := tr.global_position
	await _fysiikka(150)
	_ok(tr.global_position.distance_to(alku) > 1.0, "ajoi %.1f m" % tr.global_position.distance_to(alku))
	for i in r0.size():
		_ok(absf((parts.wheels[i] as Node3D).rotation.x - r0[i]) > 0.8, "pyörä %d pyörii" % i)
	_ok(is_instance_valid(kuski), "kuski ratissa")
	tr.queue_free()
	await get_tree().process_frame


## Sylinterin putki ja varsi samalla linjalla: varsi putken sisällä eikä kumpikaan pistä vastakkaisen tapin yli.
func _sylinteri(parts: Dictionary) -> void:
	var a: Transform3D = (parts.sylinteri[0] as Node3D).transform
	var b: Transform3D = (parts.sylinteri[1] as Node3D).transform
	var d := a.origin.distance_to(b.origin)
	_ok(d > 0.66 and d < 1.20, "sylinterin tapinväli %.0f mm (putki 605, varsi 640)" % (d * 1000.0))
	_ok(a.basis.z.dot(b.basis.z) < -0.999, "sylinterin putki ja varsi samalla linjalla")


## Kuorma, kippi ja takaluukku samoilla arvoilla kuin kaisua.gd.
func _karry(tr: Node3D, parts: Dictionary) -> void:
	for t: float in [0.35, 1.0]:
		(parts.heap as Node3D).visible = true
		(parts.mound as Node3D).visible = true
		(parts.heap as Node3D).scale.y = t * 0.6
		(parts.heap as Node3D).position.y = 0.03 + t * 0.3
		(parts.mound as Node3D).scale = Vector3(0.9, t * 0.35, 2.0)
		(parts.mound as Node3D).position.y = 0.03 + t * 0.6
		await _kuva("3_kuorma_%d" % roundi(t * 100.0), tr, Vector3(-5.2, 4.2, 7.6), Vector3(0, 1.1, 4.2))
	(parts.bed as Node3D).rotation.x = 0.75
	(parts.gate as Node3D).rotation.x = -0.75 * 1.2
	Tyokoneet.kippi(parts)
	await _kuva("4_kippi", tr, Vector3(-8.0, 2.6, 9.6), Vector3(0, 1.6, 4.4))
	await _kuva("5_kippi_kylki", tr, Vector3(-9.0, 1.4, 4.4), Vector3(0, 1.6, 4.4))
	(parts.bed as Node3D).rotation.x = 0.0
	Tyokoneet.kippi(parts)
	(parts.gate as Node3D).rotation.x = 0.0
