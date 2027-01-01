extends Node
## Vaalan kylän ja Oulujärven rantaviivat (tools/kartta/vaala_rannat.py, vaala.gd _lue_rannat) ilmasta ja rannalta. Mittaa rantaviivan
## taittumat. Ajo: aja.sh scene rannat_kuvat [--vain=satama].

const Ruutu := preload("res://tools/testit/ruutu.gd")

const RAJA := 20.0

var main
var shot_dir := ""
var vikoja := 0


func run() -> void:
	main.clock_min = 13.0 * 60.0
	main.mokki.ensure_built()
	main._start_mopo()
	var trip: Node3D = main.mopo_trip
	var vl: Node3D = trip.vaala
	trip.set_world("vaala")
	for i in 30:
		await get_tree().process_frame
	_mittaa(vl)
	if shot_dir == "":
		return
	await _minikartta(vl)
	var cam := Camera3D.new()
	cam.fov = 55.0
	cam.far = 4000.0
	main.add_child(cam)
	var sat := Vector2(vl.data.satama.x, vl.data.satama.z)
	var uit: Vector3 = vl.uitto_beach_tf.origin
	var lav := Vector2(vl.data.lava.center[0], vl.data.lava.center[1]) if vl.data.lava.has("center") else sat
	print("RANNAT satama %s, uitto %s, lava %s" % [sat, uit, vl.data.lava.keys()])
	var paikat := {
		"satama_ilma": [sat, Vector3(60, 90, 120), 0.0], "satama_murtaja": [sat + Vector2(-50, 60), Vector3(30, 45, 50), 0.0],
		"satama_murtaja_karki": [sat + Vector2(-12, 138), Vector3(-9, 3.2, 11), 0.0], "satama_murtaja_juuri": [sat + Vector2(37, 62), Vector3(-3, 2.2, -11), 0.0],
		"uitto_ilma": [Vector2(uit.x, uit.z), Vector3(70, 80, 100), 0.0], "uitto_ranta": [Vector2(uit.x, uit.z), Vector3(14, 4, 14), 0.0],
	}
	var rannat := _rantoja(vl)
	for i in rannat.size():
		paikat["ranta%d_ilma" % i] = [rannat[i], Vector3(50, 70, 80), 0.0]
		paikat["ranta%d_lahi" % i] = [rannat[i], Vector3(12, 5, 14), 0.0]
	var vain := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--vain="):
			vain = arg.trim_prefix("--vain=")
	var viime := Vector2.INF
	for nimi: String in paikat:
		if not nimi.begins_with(vain):
			continue
		var c: Vector2 = paikat[nimi][0]
		var maa := Vector3(c.x, maxf(vl.h(c.x, c.y), vl.water_level), c.y)
		if c != viime:  # kartta rakentuu mopon ympäriltä
			trip.mopo.position = maa + Vector3(0, 0.6, 0)
			viime = c
			for i in 40:
				await get_tree().process_frame
		cam.look_at_from_position(vl.to_global(maa + paikat[nimi][1]), vl.to_global(maa))
		cam.make_current()
		for i in 15:
			await get_tree().process_frame
		await Ruutu.kuva(self, shot_dir.path_join("rannat_%s.png" % nimi))


## Satama minikartan leivotusta kuvasta: aallonmurtajien pitää näkyä siinä.
func _minikartta(vl: Node3D) -> void:
	var mk: Control = main._minimap
	var entinen: Variant = mk.vaala  # mökillä tutkan alue on Neittävä
	mk.vaala = vl
	if not mk._vaala_texs.has(vl.alue):  # tutka on testissä piilossa, joten se ei leivo kuvaansa itse
		var piirto := RenderingServer.render_loop_enabled  # --nopea pitää piirron pois, ja leivonta odottaa piirrettyä ruutua
		RenderingServer.render_loop_enabled = true
		await mk._bake_vaala()
		RenderingServer.render_loop_enabled = piirto
	mk.vaala = entinen
	var img: Image = mk._vaala_texs[vl.alue][0].get_image()
	var p: Vector2 = (Vector2(vl.data.satama.x, vl.data.satama.z) - mk._vaala_texs[vl.alue][1]) * mk.VAALA_TEX_SCALE
	var r := Rect2i(Vector2i(p) - Vector2i(110, 70), Vector2i(220, 200)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	img = img.get_region(r)
	img.resize(r.size.x * 4, r.size.y * 4, Image.INTERPOLATE_NEAREST)
	img.save_png(shot_dir.path_join("rannat_minikartta.png"))


## Tasaisesti kartalta poimittuja rantapisteitä (Oulujärven rantaa kylän ulkopuolella).
func _rantoja(vl: Node3D) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for j in range(40, vl._nz - 40, 7):
		for i in range(40, vl._nx - 40, 7):
			var q: int = j * vl._nx + i
			if vl._codes[q] != vl.WATER or vl._codes[q + 1] == vl.WATER:
				continue
			var p := Vector2(vl._x0 + i * vl._cell, vl._z0 + j * vl._cell)
			if out.all(func(o: Vector2) -> bool: return o.distance_to(p) > 700.0):
				out.append(p)
	return out.slice(0, 4)


## Rantaviivan pituus maaston kolmioista (maan ja vedenpinnan leikkaus) ja taittumat: kulma peräkkäisten ruutujen viivanpalojen
## välillä. Sahalaidassa jokainen ruutu kääntyy, luiskalla ei.
func _mittaa(vl: Node3D) -> void:
	var nx: int = vl._nx
	var suunta := {}
	var pituus := 0.0
	for j in range(1, vl._nz - 2):
		for i in range(1, nx - 2):
			var q := j * nx + i
			var k := [q, q + 1, q + nx, q + nx + 1]
			var vesia: int = k.filter(func(x: int) -> bool: return vl._codes[x] == vl.WATER).size()
			if vesia == 0 or vesia == 4:
				continue
			var pinta := 0.0
			for x: int in k:
				if vl._codes[x] == vl.WATER:
					pinta = vl._vesipinta(x)
			var summa := Vector2.ZERO
			for t: Array in [[0, 1, 2], [1, 3, 2]]:
				var leikkaus: Array[Vector2] = []
				for e in 3:
					var a: int = t[e]
					var b: int = t[(e + 1) % 3]
					var ha: float = vl._h[k[a]] - pinta
					var hb: float = vl._h[k[b]] - pinta
					if (ha > 0.0) != (hb > 0.0):
						leikkaus.append(Vector2(a % 2, a / 2).lerp(Vector2(b % 2, b / 2), ha / (ha - hb)))
				if leikkaus.size() == 2:
					var d := leikkaus[1] - leikkaus[0]
					pituus += d.length() * vl._cell
					summa += d if summa.dot(d) >= 0.0 else -d
			if summa.length() > 0.2:
				suunta[Vector2i(i, j)] = summa.normalized()
	var n := 0
	var kulmat := 0.0
	for c: Vector2i in suunta:
		for o: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
			if suunta.has(c + o):
				var cs := absf((suunta[c] as Vector2).dot(suunta[c + o]))
				kulmat += rad_to_deg(acos(minf(cs, 1.0)))
				n += 1
	var ka := kulmat / maxf(n, 1)
	print("RANNAT rantaviivaa %.0f m, naapuriruutujen suuntaero keskimäärin %.1f astetta (%d paria)" % [pituus, ka, n])
	if ka > RAJA:
		vikoja += 1
		print("TESTI VIKA ranta taittuu ruudukon kulmissa: suuntaero %.1f astetta (raja %.0f)" % [ka, RAJA])
