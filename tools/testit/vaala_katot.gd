extends Node
## Vaalan talojen katot laserista (V-99; tools/vaala_katot.py: lroof, ez, rz, lrd ja väri rc). Keskusta neljästä suunnasta
## ylhäältä ja kaksi esimerkkiä jokaisesta kattotyypistä läheltä (isoimmat pohjat): aumakatto, harjakatto ja tasakatto.
## Laskee myös puut, joiden runko on talon pohjan sisällä (tools/kartta/puut_teilta.py poistaa ne): yksikin on vika.
## Ajo: tools/testit/aja.sh tscn tools/testit/vaala_katot.tscn [--kartta=neittava] [--talot=<id,id>]

const Ruutu := preload("res://tools/testit/ruutu.gd")

var _out := "user://vaala_katot"
var _main: Node3D
var _vl: Node3D
var _mt: Node3D
var _cam: Camera3D
var _vikoja := 0
var _kartta := "vaala"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--kartta="):
			_kartta = a.trim_prefix("--kartta=")
		elif not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	load("res://scripts/main.gd").skip_menu = true
	_main = load("res://main.tscn").instantiate()
	add_child(_main)
	_aja.call_deferred()


func _kuva(tag: String, mista: Vector3, minne: Vector3) -> void:
	for n in _main.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	_mt.mopo.global_position = _vl.to_global(Vector3(minne.x, _vl.h(minne.x, minne.z) + 0.6, minne.z))  # maaston ja talojen lataus seuraa mopoa
	_mt.mopo.speed = 0.0
	for i in 20:
		await get_tree().physics_frame
	_mt._raja_kesken = true  # sync_world ei vaihda karttaa kesken kuvauksen (muuten Vaala jää piiloon)
	_mt.set_world(_kartta)
	_main._env.fog_enabled = false
	_cam.look_at_from_position(_vl.to_global(mista), _vl.to_global(minne), Vector3.UP)
	# Joskus ruutuun jää yksi väri (siitari_yleis 2026-12-29, 2 ajoa kolmesta): kuva otetaan uudelleen, ja lokiin tulee syyn selvitys.
	for yritys in 3:
		_cam.current = true
		await Ruutu.kuva(self, "%s/%s.png" % [_out, tag])
		if not _yksivarinen("%s/%s.png" % [_out, tag]):
			break
		var kam := get_viewport().get_camera_3d()
		print("KATOT kuva %s yksivärinen, kamera %s %s, kartta näkyy %s, yritys %d" % [tag, kam.get_path() if kam != null else "-",
			kam.global_position if kam != null else Vector3.ZERO, _vl.is_visible_in_tree(), yritys + 1])
		if yritys == 2:
			_vikoja += 1
			print("TESTI VIKA %s: kuva on yksivärinen" % tag)
	print("KATOT kuva %s, alue %s, näkyy %s" % [tag, _mt.alue, _vl.is_visible_in_tree()])
	if not _vl.is_visible_in_tree():
		_vikoja += 1
		print("TESTI VIKA %s: kartta on piilossa" % tag)
	print("KUORMA %s piirtokutsuja %d, kolmioita %d tuhatta" % [tag, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])


func _yksivarinen(polku: String) -> bool:
	var im := Image.load_from_file(polku)
	if im == null:
		return false
	im.resize(8, 8)
	for i in 64:
		if not im.get_pixel(i % 8, i / 8).is_equal_approx(im.get_pixel(0, 0)):
			return false
	return true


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
	_vl = _mt.vaala if _kartta == "vaala" else _mt.neittava
	RenderingServer.render_loop_enabled = false  # ruutu piirretään vain kuvia varten
	get_viewport().disable_3d = true
	if _kartta == "vaala":
		await _mt.vaala_rakenna(func(_teksti: String, _osa: float) -> void: pass)
	_mt.set_world(_kartta)
	_puut_taloissa()
	_cam = Camera3D.new()
	_cam.far = 3000.0
	_cam.fov = 45.0
	_main.add_child(_cam)
	for arg in OS.get_cmdline_user_args():  # --talot=<id,id>: vain nämä talot yläviistosta kahdelta puolelta
		if arg.begins_with("--talot="):
			for id in arg.trim_prefix("--talot=").split(","):
				for b: Dictionary in _vl.data.buildings:
					if int(b.id) == int(id):
						await _talo(b)
			get_tree().quit(0)
			return
	# Keskusta: Vaalassa K-Marketin ja Siitarin väliltä, Neittävällä kylä Neittäväntien risteyksessä.
	var k: Vector3 = _vl.siitari_park if _kartta == "vaala" else Vector3(-400, 0, -170)
	k.y = _vl.h(k.x, k.z)
	for i in 4:
		var d := Vector3(sin(TAU * i / 4.0 + 0.5), 0, cos(TAU * i / 4.0 + 0.5))
		await _kuva("keskusta_%d" % i, k + d * 130.0 + Vector3(0, 90, 0), k)
	for laji: String in ["hip", "gable", "flat"]:
		var talot: Array = _vl.data.buildings.filter(func(b: Dictionary) -> bool: return b.get("lroof", "") == laji)
		talot.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _ala(a) > _ala(b))
		for i in 2:
			if talot.size() <= i * 3:
				continue
			var b: Dictionary = talot[i * 3]
			var c := Vector2.ZERO
			for q: Array in b.pts:
				c += Vector2(q[0], q[1]) / b.pts.size()
			var o := Vector3(c.x, _vl.h(c.x, c.y) + 3.0, c.y)
			var r := sqrt(_ala(b)) * 1.6 + 10.0
			print("KATOT %s %d: talo %s, %.0f m2, räystäs %.1f, harja %.1f" % [laji, i, b.id, _ala(b), float(b.ez) - o.y + 3.0, float(b.rz) - o.y + 3.0])
			await _kuva("%s_%d" % [laji, i], o + Vector3(r * 0.7, r * 0.6, r * 0.7), o)
	print("TESTI valmis, vikoja %d" % _vikoja)
	get_tree().quit(1 if _vikoja > 0 else 0)


func _talo(b: Dictionary) -> void:
	var c := Vector2.ZERO
	for q: Array in b.pts:
		c += Vector2(q[0], q[1]) / b.pts.size()
	var o := Vector3(c.x, _vl.h(c.x, c.y) + 3.0, c.y)
	var r := sqrt(_ala(b)) * 1.5 + 14.0
	for i in 2:
		var s := 1.0 - 2.0 * i
		await _kuva("talo_%d_%d" % [int(b.id), i], o + Vector3(r * 0.7 * s, r * 0.75, r * 0.7 * s), o)


func _puut_taloissa() -> void:
	var n := 0
	var taloja := 0
	for b: Dictionary in _vl.data.buildings:
		var poly := PackedVector2Array()
		var c := Vector2.ZERO
		for q: Array in b.pts:
			poly.append(Vector2(q[0], q[1]))
			c += Vector2(q[0], q[1]) / b.pts.size()
		var r := 0.0
		for q in poly:
			r = maxf(r, q.distance_to(c))
		var omat := 0
		for t: Vector4 in _vl.forest.trunks_near(_vl.to_global(Vector3(c.x, 0, c.y)), r, 0.1):  # raivatun puun pituus on 0
			var p: Vector3 = _vl.to_local(Vector3(t.x, t.y, t.z))
			if Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), poly):
				omat += 1
		n += omat
		taloja += int(omat > 0)
	print("KATOT puita talojen sisällä %d (%d taloa)" % [n, taloja])
	if n > 0:
		_vikoja += 1
		print("TESTI VIKA puita talojen sisällä: %d" % n)


func _ala(b: Dictionary) -> float:
	var s := 0.0
	for i in b.pts.size():
		var p: Array = b.pts[i]
		var q: Array = b.pts[(i + 1) % b.pts.size()]
		s += float(p[0]) * float(q[1]) - float(q[0]) * float(p[1])
	return absf(s) / 2.0
