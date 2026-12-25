extends Node
## Pelin kaikki kyltit paikoillaan kuvina: etsii kartan jokaisen kyltin (B.sign_plate, kyltit.gd ja irralliset Label3D-tekstit),
## kuvaa sen siltä puolelta, jolta se näkyy, ja kokoaa kuvat numeroiduiksi arkeiksi (arkki_00.png …, 5 x 5 kuvaa). Loki kertoo
## numeron, tekstin, koon, solmun ja sen, onko teksti irrallinen (ei kylttilevyä) tai seinän sisällä.
## Ajo: tools/testit/aja.sh tscn tools/testit/kyltit_kuvat.tscn [--kartta=vaala|kajaani|neittava|mokki] [--vain=<tekstin osa>[,…]] [--isot]
## --isot: jokaisesta kyltistä myös oma kuva täydessä koossa (kyltti_<nro>.png).

const Ruutu := preload("res://tools/testit/ruutu.gd")
const KUVA := Vector2i(480, 270)
const RIVISSA := 5

var _out := "user://kyltit"
var _kartta := "vaala"
var _vain := PackedStringArray()
var _isot := false
var _main: Node3D
var _w: Node3D
var _mt: Node3D
var _cam: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kartta="):
			_kartta = a.trim_prefix("--kartta=")
		elif a.begins_with("--vain="):
			_vain = a.trim_prefix("--vain=").to_lower().split(",", false)
		elif a == "--isot":
			_isot = true
		elif not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	load("res://scripts/main.gd").skip_menu = true
	_main = load("res://main.tscn").instantiate()
	add_child(_main)
	_aja.call_deferred()


func _aja() -> void:
	while _main.get("mokki") == null:
		await get_tree().process_frame
	for i in 30:
		await get_tree().process_frame
	_main.clock_min = 12 * 60
	_main.set_process_unhandled_input(false)
	_main._start_mopo(false)
	for n in 5:
		await get_tree().process_frame
	_mt = _main.mopo_trip
	RenderingServer.render_loop_enabled = false
	get_viewport().disable_3d = true
	if _kartta == "kajaani":
		_w = load("res://scripts/kajaani.gd").new()
		_w.position = Vector3(0, -4000, 0)
		_main.add_child(_w)
		_w.ensure_built()
	elif _kartta == "mokki":
		_main.mokki.ensure_built()
		_w = _main.mokki
	else:
		if _kartta == "vaala":
			await _mt.vaala_rakenna(func(_teksti: String, _osa: float) -> void: pass)
		_mt.set_world(_kartta)
		_w = _mt.vaala if _kartta == "vaala" else _mt.neittava
	_cam = Camera3D.new()
	_cam.far = 1500.0
	_cam.fov = 45.0
	_main.add_child(_cam)
	for n in _main.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	var kaikki := _kyltit()
	print("KYLTIT %s: %d kylttiä tai tekstiä" % [_kartta, kaikki.size()])
	var arkki: Image = null
	var a_nro := 0
	var i := 0
	for q: Dictionary in kaikki:
		if not is_instance_valid(q.n):
			continue
		var im := await _kuvaa(q)
		if im == null:
			continue
		if _isot:
			im.save_png("%s/kyltti_%03d.png" % [_out, i])
		im.resize(KUVA.x, KUVA.y, Image.INTERPOLATE_LANCZOS)
		im.convert(Image.FORMAT_RGB8)
		if arkki == null:
			arkki = Image.create(KUVA.x * RIVISSA, KUVA.y * RIVISSA, false, Image.FORMAT_RGB8)
		var k := i % (RIVISSA * RIVISSA)
		arkki.blit_rect(im, Rect2i(Vector2i.ZERO, KUVA), Vector2i((k % RIVISSA) * KUVA.x, (k / RIVISSA) * KUVA.y))
		print("KYLTTI %03d arkki %02d ruutu %d,%d %s | %.2f x %.2f m | %s | %s" % [i, a_nro, k / RIVISSA + 1, k % RIVISSA + 1,
			"IRRALLINEN" if q.irti else "levy", q.koko.x, q.koko.y, str(q.teksti).replace("\n", " / "), q.polku])
		i += 1
		if i % (RIVISSA * RIVISSA) == 0:
			arkki.save_png("%s/arkki_%02d.png" % [_out, a_nro])
			arkki = null
			a_nro += 1
	if arkki != null:
		arkki.save_png("%s/arkki_%02d.png" % [_out, a_nro])
	print("KYLTIT OK: %d kuvattu" % i)
	get_tree().quit()


## Kartan kyltit: jokainen kylttilevy kerran (Label3D:n vanhempi, jolla on leveys) ja irralliset tekstit.
func _kyltit() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var nahdyt := {}
	for l: Node in _w.find_children("*", "Label3D", true, false) + _w.find_children("*", "Node3D", true, false).filter(
			func(m: Node) -> bool: return m.has_meta("kyltti")):
		var n := l as Node3D
		var irti := true
		var p := n
		while p != null and p != _w:
			if p.has_meta("width") or p.has_meta("kyltti"):
				n = p
				irti = false
				break
			p = p.get_parent() as Node3D
		if nahdyt.has(n):
			continue
		nahdyt[n] = true
		var teksti: String = str(n.get_meta("kyltti")) if n.has_meta("kyltti") else ((l as Label3D).text if l is Label3D else "")
		if teksti.strip_edges() == "" or (_vain.size() > 0 and not Array(_vain).any(func(v: String) -> bool: return v in teksti.to_lower())):
			continue
		var koko := Vector2(1, 0.4)
		if n.has_meta("width"):
			koko = Vector2(n.get_meta("width"), n.get_meta("height"))
		elif l is Label3D:
			var bb := (l as Label3D).get_aabb()
			koko = Vector2(bb.size.x, bb.size.y)
		var sk := n.global_basis.get_scale()
		out.append({"n": n, "teksti": teksti, "koko": koko * Vector2(sk.x, sk.y), "irti": irti, "polku": str(_w.get_path_to(n)).right(60)})
	return out


func _kuvaa(q: Dictionary) -> Image:
	var n: Node3D = q.n
	var o := n.global_position
	if _kartta in ["vaala", "neittava"]:  # maaston ja talojen lataus seuraa mopoa
		_mt.mopo.global_position = o + n.global_basis.z.normalized() * 3.0
		_mt.mopo.speed = 0.0
		for i in 3:
			await get_tree().physics_frame
		_mt._raja_kesken = true
		_mt.set_world(_kartta)
	_main._env.fog_enabled = false
	var z := n.global_basis.z.normalized()
	var d := clampf(maxf(q.koko.x * 1.15, q.koko.y * 1.9) + 0.6, 1.0, 40.0)
	var avaruus := _main.get_world_3d().direct_space_state
	var paras := z
	var pisin := -1.0
	for s: Vector3 in [z, -z]:  # se puoli, jolla on tilaa
		var ray := PhysicsRayQueryParameters3D.create(o + s * 0.12 + Vector3(0, 0.02, 0), o + s * d)
		var hit := avaruus.intersect_ray(ray)
		var m: float = d if hit.is_empty() else o.distance_to(hit.position)
		if m > pisin + 0.05:
			pisin = m
			paras = s
	var sivu := paras.cross(Vector3.UP).normalized()
	_cam.look_at_from_position(o + paras * maxf(minf(d, pisin - 0.1), 0.5) + sivu * d * 0.25 + Vector3(0, -d * 0.06, 0), o, Vector3.UP)
	_cam.current = true
	return await Ruutu.otos(self)
