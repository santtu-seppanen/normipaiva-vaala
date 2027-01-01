extends "res://tools/testit/vaala_katot.gd"
## Vaalan keskustan talot kadulta: yksi kuva talosta tien puolelta katsojan korkeudelta (yksinkertaisten talojen vertailu
## esikuviin) sekä Siitarin ovi läheltä, vinosta ja sivulta.
## Ajo: tools/testit/aja.sh tscn tools/testit/vaala_julkisivut.tscn [--talot=225699565,534430531] [--osa=1/2] [--ovi] [--katto] [--torikojut]
## [--kohdat=nimi:x:z:etäisyys;...] (x voi olla vaala.gd:n Vector3-muuttuja, esim. lava:lava_center:0:20)

const TALOT := [225699565, 534430531, 534430539, 508285475, 225699573, 225699583, 508285454, 1555230428, 827456090, 827456093, 225699570,
	225699575, 827456030, 827456029, 534430532, 827456028, 534430537, 827456081, 508285473, 827456008, 508285442, -101209, 827456101, -101648,
	225699571, 827456018, -900101, 225699572, -900102]


func _aja() -> void:
	while _main.get("mokki") == null:
		await get_tree().process_frame
	for i in 30:
		await get_tree().process_frame
	_main.clock_min = 13 * 60
	_main.set_process_unhandled_input(false)
	_main._start_mopo(false)
	for n in 5:
		await get_tree().process_frame
	_mt = _main.mopo_trip
	_vl = _mt.vaala
	RenderingServer.render_loop_enabled = false  # ruutu piirretään vain kuvia varten
	get_viewport().disable_3d = true
	await _mt.vaala_rakenna(func(_f: float) -> void: pass)
	_mt.set_world("vaala")
	_cam = Camera3D.new()
	_cam.far = 3000.0
	_cam.fov = 58.0
	_main.add_child(_cam)
	_maan_paalla()
	var ids: Array = TALOT
	var osa := Vector2i(1, 1)
	var ovi := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--talot="):
			ids = Array(a.trim_prefix("--talot=").split(",")).map(func(s: String) -> int: return int(s))
		elif a.begins_with("--osa="):
			osa = Vector2i(int(a.trim_prefix("--osa=").get_slice("/", 0)), int(a.get_slice("/", 1)))
		elif a == "--ovi":
			ovi = true
	if (ovi or osa.x == 1) and not (OS.get_cmdline_user_args().has("--torikojut") or OS.get_cmdline_user_args().has("--katto")):
		var d: Vector3 = _vl.siitari_door
		var o := Vector3(sin(_vl.siitari_yaw), 0, cos(_vl.siitari_yaw))
		var s := o.cross(Vector3.UP)
		await _kuva("siitari_ovi", d + o * 6.5 + Vector3(0, 1.6, 0), d + Vector3(0, 1.5, 0))
		await _kuva("siitari_ovi_vino", d + o * 8.0 + s * 6.0 + Vector3(0, 1.7, 0), d + Vector3(0, 1.6, 0))
		await _kuva("siitari_ovi_lahi", d + o * 2.8 - s * 1.2 + Vector3(0, 1.6, 0), d + Vector3(0, 1.2, 0))
		await _kuva("siitari_yleis", d + o * 17.0 - s * 14.0 + Vector3(0, 3.0, 0), d + Vector3(0, 1.8, 0))
	if not (load("res://tools/testit/kiertosuunta.gd").varjottomat(_vl, _vl.data.buildings) as Array).is_empty():
		print("TESTI VIKA talopintoja sisäänpäin (ei varjoa)")
	if load("res://tools/testit/kiertosuunta.gd").raportti(_vl) > 0:
		print("TESTI VIKA katto- tai seinäpintoja väärin päin (valo takapinnalta)")
	if OS.get_cmdline_user_args().has("--metsa"):  # aluskasvillisuus kolmessa metsässä silmän korkeudelta, ei muita kuvia
		var pohja := load("res://tools/testit/metsanpohja.gd")
		var paikat: Array[Vector3] = pohja.kohdat(_vl, Vector2(_vl.siitari_door.x, _vl.siitari_door.z))
		for i in paikat.size():
			_cam.global_position = _vl.to_global(paikat[i] + Vector3(0, 1.7, 0))
			for _f in 60:  # ruudut täyttyvät kameran ympärille
				await get_tree().process_frame
			print("METSÄNPOHJA %d: varpuja, saniaisia, oksia %s" % [i, pohja.kasveja(_vl)])
			await _kuva("metsa_%d" % i, paikat[i] + Vector3(0, 1.7, 0), paikat[i] + Vector3(6, 0.5, 5))
		get_tree().quit(0)
		return
	for a in OS.get_cmdline_user_args():  # --kohdat=nimi:x:z:etäisyys[;...]: paikka neljästä suunnasta, ei muita kuvia
		if a.begins_with("--kohdat="):
			for q: String in a.trim_prefix("--kohdat=").split(";"):
				var o := q.split(":")
				var c := Vector2(float(o[1]), float(o[2]))
				if _vl.get(o[1]) is Vector3:  # kartan muuttuja, esim. lava:lava_center:0:20
					c = Vector2(_vl.get(o[1]).x, _vl.get(o[1]).z)
				for i in 4:
					var p := c + Vector2.from_angle(PI / 4.0 + i * PI / 2.0) * float(o[3])
					await _kuva("kohta_%s_%d" % [o[0], i], Vector3(p.x, _vl.h(p.x, p.y) + 3.5, p.y), Vector3(c.x, _vl.h(c.x, c.y) + 3.0, c.y))
			get_tree().quit()
			return
	if OS.get_cmdline_user_args().has("--torikojut"):  # vain torin kojut asiakkaan silmin (V-942)
		for i in 4:
			var koju: Node3D = _vl.get_node_or_null("Torikoju%d" % i)
			if koju == null:
				print("TESTI VIKA torikoju %d puuttuu" % i)
				continue
			var t := koju.transform  # _kuva ottaa paikat Vaalan omassa kehyksessä
			await _kuva("torikoju%d" % i, t * Vector3(1.6, 1.85, 3.0), t * Vector3(-0.3, 1.1, 0.0))
			await _kuva("torikoju%d_lahi" % i, t * Vector3(0.5, 1.65, 1.5), t * Vector3(-0.2, 0.8, 0.1))
			await _kuva("torikoju%d_takaa" % i, t * Vector3(-2.4, 1.8, -2.6), t * Vector3(0.2, 1.0, 0.0))
		get_tree().quit()
		return
	var k := 0
	for id: int in ids:
		k += 1
		if ovi or k % osa.y != osa.x % osa.y:
			continue
		for b: Dictionary in _vl.data.buildings:
			if int(b.id) == id:
				await _talo(b)
	get_tree().quit()


func _talo(b: Dictionary) -> void:
	var pts := PackedVector2Array()
	for q: Array in b.pts:
		pts.append(Vector2(q[0], q[1]))
	var ob: Dictionary = _vl._obb(pts)
	var c: Vector2 = ob.center
	# Julkisivu: pitkä sivu lähimmän kadun puolella (kuten _face_road), kuvauspaikka vapaana muista taloista.
	var n: Vector2 = ob.ay if (ob.size as Vector2).x >= (ob.size as Vector2).y else ob.ax
	var l: float = maxf((ob.size as Vector2).x, (ob.size as Vector2).y)
	var dd: float = minf((ob.size as Vector2).x, (ob.size as Vector2).y)
	var ni: Array = _vl.nearest(Vector3(c.x, 0, c.y))
	if ni[0] >= 0:
		var rp: Vector3 = _vl.road_pos(ni[0])
		if n.dot(Vector2(rp.x, rp.z) - c) < 0.0:
			n = -n
	if OS.get_cmdline_user_args().has("--lahi"):  # talon ovi läheltä (house_doors tai lähin _doors-ovi)
		var paras := Transform3D()
		var de := 1e9
		for o: Transform3D in _vl._doors + _vl._shop_doors + _vl._doors_katos:
			if Vector2(o.origin.x, o.origin.z).distance_to(c) < de:
				de = Vector2(o.origin.x, o.origin.z).distance_to(c)
				paras = o
		for hd: Dictionary in _vl.house_doors:
			if int(hd.get("id", 0)) == int(b.id):
				paras = Transform3D(Basis(Vector3.UP, atan2(hd.out.x, hd.out.z)), hd.pos)
				de = 0.0
		if int(b.id) == 225699565:  # S-market läheltä: pääovi, kärrykatos ja lasinauha
			var sm: Node3D = _vl.find_child("S-market", true, false)
			await _kuva("smarket_vasen", sm.transform * Vector3(-3.0, 1.8, 13.0), sm.transform * Vector3(-12.0, 2.6, 0))
			await _kuva("smarket_oikea", sm.transform * Vector3(4.0, 1.8, 14.0), sm.transform * Vector3(10.0, 2.4, 0))
			await _kuva("smarket_edesta", sm.transform * Vector3(0.0, 2.2, 30.0), sm.transform * Vector3(0.0, 3.4, 0))
		if de < l:
			await _kuva("ovi_%d" % int(b.id), paras * Vector3(2.2, 1.7, 5.5), paras * Vector3(0.4, 1.4, 0))
	if OS.get_cmdline_user_args().has("--katto"):  # siipikatot yläviistosta kahdesta kulmasta (raystaat.gd siivet)
		for i in 2:
			var kp := c + (n + n.orthogonal() * 0.8).normalized() * (l * 0.7 + 14.0) * (1.0 if i == 0 else -1.0)
			await _kuva("talo_%d_katto%d" % [int(b.id), i], Vector3(kp.x, _vl.h(c.x, c.y) + l * 0.45 + 13.0, kp.y), Vector3(c.x, _vl.h(c.x, c.y) + 3.0, c.y))
		return
	for puoli: Array in [["", 1.0], ["_takaa", -1.0]]:
		var m: Vector2 = n * float(puoli[1])
		var et := dd / 2.0 + clampf(l * 0.75, 11.0, 34.0)
		var p := c + m * et + m.orthogonal() * l * 0.3
		await _kuva("talo_%d%s" % [int(b.id), puoli[0]], Vector3(p.x, _vl.h(p.x, p.y) + 2.6, p.y), Vector3(c.x, _vl.h(c.x, c.y) + 2.6, c.y))


## Ikkunat, näyteikkunat ja ovet koko leveydeltä maan päällä: alareuna vähintään maan tasossa 0,5 m seinästä.
func _maan_paalla() -> void:
	for laji: Array in [["ikkuna", _vl._win_frames, 0.55, -0.65, 0.05], ["näyteikkuna", _vl._shop_frames, 1.55, -1.3, 0.05],
			["ovi", _vl._doors + _vl._doors_katos + _vl._shop_doors, 0.5, 0.0, 0.3]]:
		var pahin := 0.0
		var pielessa := 0
		for o: Transform3D in laji[1]:
			var yli := -INF
			for u: float in [-1.0, 0.0, 1.0]:
				var q: Vector3 = o * Vector3(u * laji[2], laji[3], 0.0) + o.basis.z.normalized() * 0.5
				yli = maxf(yli, _vl.h(q.x, q.z) - q.y)
			if yli > laji[4]:
				pielessa += 1
				if yli > pahin or pielessa < 15:
					print("TESTI VIKA VAALA %s %.2f m maan sisällä: (%.1f, %.1f), ulos (%.2f, %.2f)" % [laji[0], yli, o.origin.x, o.origin.z, o.basis.z.normalized().x, o.basis.z.normalized().z])
				pahin = maxf(pahin, yli)
		print("VAALA %s: %d, maan sisällä %d, pahin %.2f m" % [laji[0], (laji[1] as Array).size(), pielessa, pahin])
	# Ovi, nosto-ovi ja parveke ovat seinässä: talon pohjan reuna enintään 0,4 m:n päässä (siipitalossa rajalaatikon sivu voi olla kaukana seinästä).
	var irti := 0
	var ovet: Array = _vl._doors + _vl._doors_katos + _vl._shop_doors + _vl._garage_doors + _vl._balconies
	for o: Transform3D in ovet:
		var p := Vector2(o.origin.x, o.origin.z)
		var d := INF
		for pts: PackedVector2Array in _vl._bld_polys:
			for i in pts.size():
				d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, pts[i], pts[(i + 1) % pts.size()])))
		if d > 0.4:
			irti += 1
			print("TESTI VIKA VAALA %s %.2f m irti seinästä: (%.1f, %.1f)" % ["parveke" if _vl._balconies.has(o) else ("nosto-ovi" if _vl._garage_doors.has(o) else "ovi"), d, p.x, p.y])
	# Hotellin polku pihalta ovelle ei saa kulkea talojen läpi (ennen ovi oli väärässä päädyssä ja polku meni seinään).
	var lapi := 0
	var pit := 0.0
	for i in _vl.hotel_polku.size() - 1:
		pit += _vl.hotel_polku[i].distance_to(_vl.hotel_polku[i + 1])
		for k in 20:  # ei viimeistä pistettä: se on oven kynnyksellä 5 cm seinästä
			for pts: PackedVector2Array in _vl._bld_polys:
				var q: Vector2 = _vl.hotel_polku[i].lerp(_vl.hotel_polku[i + 1], k / 20.0)
				if Geometry2D.is_point_in_polygon(q, pts):
					lapi += 1
					print("VAALA hotellin polun piste %s talon %s sisällä" % [q, pts])
	print("VAALA hotellin polku %.1f m, talon sisällä %d pistettä" % [pit, lapi])
	if lapi > 0 or pit < 1.0 or pit > 25.0:
		print("TESTI VIKA VAALA hotellin polku: %.1f m, talon sisällä %d pistettä" % [pit, lapi])
	print("VAALA ovet ja parvekkeet: %d, irti seinästä %d" % [ovet.size(), irti])
