extends Node
## Kajaanin kohteille pääsee kävellen (pelitesti 24.12.2026: Pitkän Tanelin terassin 18 cm:n reuna pysäytti kävelijän, eikä
## ovelle päässyt kadulta mistään suunnasta). Ajo: aja.sh scene kajaani_ovet. Jokaiseen kohteeseen (kajaani.gd spots, "[E]")
## kävellään suoraan 24 suunnasta maan pinnalta samalla kapselilla kuin pelaaja (on_foot.gd); yhden suunnan pitää osua
## vihjesäteelle. Joen ranta, sulun silta ja laiturin pinta: _ranta (V-742). Lähtö korokkeelta ei kelpaa (maan pinta kajaani.gd h ± 6 cm). Lisäksi kaksi päätarinan reittiä: Linnansillan
## ajoradalta portaille (jalkakäytävän reuna 15 cm) ja aseman pihalta laiturille (0,9 m, luiskat). Rivit KO, viat TESTI
## VIKA. Kuvat kajaani_ovet_taneli.png, _kajaus.png, _laituri.png ja _silta.png.

const Askelma := preload("res://scripts/askelma.gd")

const SUUNTIA := 24
const LAHDOT := [6.0, 9.0, 4.0]  # m kohteesta
const VAUHTI := 2.0

var main
var shot_dir := ""
var vikoja := 0


func _maa(space: PhysicsDirectSpaceState3D, p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.5, p + Vector3.DOWN * 2.5, main.kajaani.walker.collision_mask)
	q.exclude = [main.kajaani.walker.get_rid()]
	var r := space.intersect_ray(q)
	return NAN if r.is_empty() else float(r.position.y)


## Kävely suoraan kohti kohdetta: palauttaa jäljelle jääneen etäisyyden (m).
func _kavely(b: CharacterBody3D, alku: Vector3, kohde: Vector3, sade: float) -> float:
	b.global_position = alku
	b.velocity = Vector3.ZERO
	var paras := INF
	for i in maxi(420, int(Vector2(kohde.x - alku.x, kohde.z - alku.z).length() / VAUHTI * 60.0 * 1.5)):
		var d := Vector3(kohde.x - b.global_position.x, 0, kohde.z - b.global_position.z)
		var l := d.length()
		if l < sade - 0.05:
			return l
		paras = minf(paras, l)
		if i > 90 and l > paras + 1.0:
			break
		var v := d / l * VAUHTI
		b.velocity = Vector3(v.x, 0.0 if b.is_on_floor() else b.velocity.y - 9.8 / 60.0, v.z)
		b.move_and_slide()
		if b.is_on_wall() and b.is_on_floor():
			Askelma.astu(b, v)  # sama reunan yli astuminen kuin pelaajalla (on_foot.gd)
	return paras


## Reitti pisteestä toiseen (Kajaanin kehyksessä): perillä 0,4 m:n päässä ja korkeudella y ± 0,15 m.
func _reitti(b: CharacterBody3D, nimi: String, mista: Vector3, minne: Vector3, ero := 0.15) -> void:
	var k: Node3D = main.kajaani
	var d := _kavely(b, k.to_global(mista + Vector3.UP * 0.1), k.to_global(minne), 0.4)
	var y: float = k.to_local(b.global_position).y
	var t := "%s: jäi %.2f m, korkeus %.2f, tavoite %.2f" % [nimi, d, y, minne.y]
	if d < 0.4 and absf(y - minne.y) < ero:
		print("KO OK reitti " + t)
	else:
		vikoja += 1
		print("TESTI VIKA reitti poikki: " + t)


## Piste maan pinnalla (Kajaanin kehys).
func _p(x: float, z: float) -> Vector3:
	return Vector3(x, main.kajaani.h(x, z), z)


## Kuvat V-742:n kohdista: [nimi, kameran paikka katseen kohteesta, kohde].
func _ranta_kuvat() -> Array:
	var k: Node3D = main.kajaani
	var d: Vector2 = (k.CANAL_B - k.CANAL_A).normalized()
	var s: Vector2 = k.CANAL_A + d * (k.CANAL_LOCK * (k.CANAL_B - k.CANAL_A).length())
	var alta: Vector3 = k._ls_pt(k.RANTAPOLKU_TS[2].x, 0.0)
	var paa: Vector3 = k._ls_pt(k._ls_len, 5.0)
	var itaan: Vector3 = Vector3(k._ls_n.x, 0, k._ls_n.y)
	var etelaan: Vector3 = Vector3(k._ls_d.x, 0, k._ls_d.y)
	return [
		["ranta_katu", Vector3(16.0, 3.5, -3.0), _p(-347.0, -1121.0)],
		["ranta_kuoppa", Vector3(9.0, 4.0, -7.0), _p(-366.0, -1117.0)],
		["ranta_alta", itaan * 15.0 + Vector3.UP * 2.2, _p(alta.x, alta.z)],
		["ranta_sulku", Vector3(6.0, 5.0, -11.0), _p(s.x, s.y) + Vector3.UP * 1.0],
		["ranta_siipi", etelaan * 9.0 + itaan * 5.0 + Vector3.UP * 3.0, paa],
		["laituri_taite", -(k.platform_dir as Vector3) * 5.0 + Vector3(-3.0, 4.5, 0), Vector3(27.4, k.platform_board.y, 14.4)],
	]


## Kajaaninjoen ranta (V-742): katujen reunat kuivalla, reitit poikki kohdista, joihin pelitestissä jäi jumiin.
func _ranta(b: CharacterBody3D) -> void:
	var k: Node3D = main.kajaani
	# Kadun ja polun reuna ei taitu jokeen: reunan maa enintään 0,9 m keskiviivaa alempana ja 0,2 m veden yllä.
	var huonot := {}
	var n := 0
	for r: Dictionary in k.data.roads:
		if int(r.get("bridge", 0)) != 0:
			continue
		for i in r.pts.size() - 1:
			var a := Vector2(r.pts[i][0], r.pts[i][1])
			var e := Vector2(r.pts[i + 1][0], r.pts[i + 1][1])
			var poikki := (e - a).normalized().orthogonal() * float(r.w) / 2.0
			for t in range(0, int(a.distance_to(e)) + 1, 3):
				var p := a + (e - a).normalized() * t
				if not k.play_rect().has_point(p):
					continue
				var w: float = k._vesi_lahella(p, k.RANTA_M)
				if w <= k.NO_WATER:
					continue
				n += 1
				var y: float = k.h(p.x, p.y)
				for sd: float in [-1.0, 1.0]:
					var q := p + poikki * sd
					var yq: float = k.h(q.x, q.y)
					if yq < y - 0.9 or yq < w + 0.2:
						huonot["%s %s" % [r.id, r.name]] = int(huonot.get("%s %s" % [r.id, r.name], 0)) + 1
	var osuus := 0
	for x: String in huonot:
		osuus += int(huonot[x])
	if osuus <= n / 50:  # siltojen päissä penger laskee jyrkästi
		print("KO OK rantakatujen reunat: %d kohtaa, jokeen taittuu %d %s" % [n, osuus, huonot])
	else:
		vikoja += 1
		print("TESTI VIKA rantakatujen reunat taittuvat jokeen: %d / %d %s" % [osuus, n, huonot])
	_reitti(b, "Kalkkisillantien jokireuna", _p(-335.0, -1122.0), _p(-352.0, -1121.5))
	_reitti(b, "tervakanavan pää (-366, -1118) ylös kadulle", _p(-366.0, -1118.0), _p(-364.0, -1126.0))
	# Rantapolku Linnansillan eteläpään alta kumpaankin suuntaan.
	var ts: Array = k.RANTAPOLKU_TS
	for i in ts.size() - 1:
		var a: Vector3 = k._ls_pt(ts[i].x, ts[i].y)
		var e: Vector3 = k._ls_pt(ts[i + 1].x, ts[i + 1].y)
		_reitti(b, "rantapolku sillan alta %d" % (i + 1), _p(a.x, a.z), _p(e.x, e.z))
	# Sulun kävelysilta: Kalkkisillantien puolelta saarekkeelle ja takaisin.
	var d: Vector2 = (k.CANAL_B - k.CANAL_A).normalized()
	var c: Vector2 = k.CANAL_A + d * (k.CANAL_LOCK * (k.CANAL_B - k.CANAL_A).length() - k.SULKUSILTA_X)
	var s: float = k.CANAL_HALF + 1.4 + k.SULKUSILTA_LUISKA + 0.8
	var v0: Vector2 = c - d.orthogonal() * s
	var v1: Vector2 = c + d.orthogonal() * s
	_reitti(b, "sulun silta saarekkeelle", _p(v0.x, v0.y), _p(v1.x, v1.y), 0.25)  # saarekkeen reunalaatta on maata ylempänä
	_reitti(b, "sulun silta takaisin", _p(v1.x, v1.y), _p(v0.x, v0.y))
	# Linnansillan eteläpää: jalkakäytävän ulkoreunaa pohjoiseen kävellen ei pääse kaiteen väärälle puolelle.
	for sd: float in [-1.0, 1.0]:
		var a: Vector3 = k._ls_pt(k._ls_len + 7.0, sd * 5.9)
		var e: Vector3 = k._ls_pt(k._ls_len - 4.0, sd * 5.9)
		_kavely(b, k.to_global(_p(a.x, a.z) + Vector3.UP * 0.1), k.to_global(e), 0.4)
		var g: Vector3 = k.to_local(b.global_position)
		var tsg: Vector2 = k._ls_ts(Vector2(g.x, g.z))
		if tsg.x < k._ls_len - 0.5 and absf(tsg.y) > k.LS_HALF:
			vikoja += 1
			print("TESTI VIKA Linnansillan kaiteen väärälle puolelle pääsee: t %.1f s %.1f" % [tsg.x, tsg.y])
		else:
			print("KO OK Linnansillan eteläpään kaide pysäyttää: t %.1f s %.1f" % [tsg.x, tsg.y])
	# Laituri 1 päästä päähän asemalta kumpaankin suuntaan: ei rakoa eikä porrasta.
	var pd: Vector3 = k.platform_dir
	for du: float in [-24.0, 24.0]:
		var e: Vector3 = k.platform_board + pd.cross(Vector3.UP).normalized() * du
		var lahin := INF
		var y := 0.0
		for x: Array in k.laituri_pinta:
			var q: Vector3 = x[0]
			if Vector2(q.x - e.x, q.z - e.z).length() < lahin:
				lahin = Vector2(q.x - e.x, q.z - e.z).length()
				y = q.y
		_reitti(b, "laituri 1 %+.0f m" % du, k.platform_board, Vector3(e.x, y, e.z))


## Linnansillan jalkakäytäviltä ei saa vihjettä sillan alla olevista kohteista (V-761).
func _sillan_vihjeet() -> void:
	var k: Node3D = main.kajaani
	var vanha: Vector3 = k.walker.position
	var alla := 0
	var vaarat := {}
	for t in range(2, int(k._ls_len) - 2):
		for s: float in [-5.5, -4.0, 4.0, 5.5]:
			var q: Vector3 = k._ls_pt(t, s, 0.15)
			var osuu := false
			for id: String in k.spots:
				var sp: Array = k.spots[id]
				osuu = osuu or (Vector2(q.x - sp[0].x, q.z - sp[0].z).length() < float(sp[2]) and q.y - sp[0].y > k.VIHJE_DY)
			if not osuu:
				continue
			alla += 1
			k.walker.position = q
			k._walker_logic()
			if k.spot != "":
				vaarat[k.spot] = int(vaarat.get(k.spot, 0)) + 1
	k.walker.position = vanha
	if alla > 0 and vaarat.is_empty():
		print("KO OK sillalta ei vihjeitä alempaa: %d kohtaa" % alla)
	else:
		vikoja += 1
		print("TESTI VIKA sillan vihjeet: %d kohtaa, vihje alempaa %s" % [alla, vaarat])


func run() -> void:
	main.clock_min = 12.0 * 60.0
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main._enter_kajaani()
	for i in 30:
		await get_tree().physics_frame
	var k: Node3D = main.kajaani
	var w: CharacterBody3D = k.walker
	var b := CharacterBody3D.new()  # pelaajan kapseli ilman hahmoa
	b.collision_layer = 0
	b.collision_mask = w.collision_mask
	b.floor_max_angle = w.floor_max_angle
	b.floor_snap_length = w.floor_snap_length
	for c in w.find_children("*", "CollisionShape3D", true, false):
		var c2 := CollisionShape3D.new()
		c2.shape = c.shape
		c2.position = c.position
		b.add_child(c2)
	k.add_child(b)
	b.add_collision_exception_with(w)
	await get_tree().physics_frame
	var space := b.get_world_3d().direct_space_state
	var vain_ranta := OS.get_cmdline_user_args().has("--osa=ranta")
	for id: String in k.spots:
		if vain_ranta:
			break
		var sp: Array = k.spots[id]
		if not String(sp[1]).begins_with("[E]"):
			continue
		var kohde: Vector3 = k.to_global(sp[0])
		var ok := false
		var lahin := INF
		var lahtoja := 0
		for r: float in LAHDOT:
			for s in SUUNTIA:
				var a := TAU * s / SUUNTIA
				var l: Vector3 = (sp[0] as Vector3) + Vector3(cos(a), 0, sin(a)) * r
				if not k._no_building(Vector2(l.x, l.z), 0.5) or k.is_water(l.x, l.z):
					continue
				var hy: float = k.h(l.x, l.z)
				var g := _maa(space, k.to_global(Vector3(l.x, hy, l.z)))
				if is_nan(g) or absf(g - k.to_global(Vector3(0, hy, 0)).y) > 0.06:
					continue  # koroke, katos tai puuttuva maa
				var p := Vector3(k.to_global(l).x, g + 0.05, k.to_global(l).z)
				if b.test_move(Transform3D(Basis.IDENTITY, p), Vector3(0, 0.02, 0)):
					continue  # aita, auto tai puu lähtöpaikassa
				lahtoja += 1
				var d := _kavely(b, p, kohde, float(sp[2]))
				lahin = minf(lahin, d)
				if d < float(sp[2]):
					ok = true
					break
			if ok:
				break
		await get_tree().process_frame
		var t := "%s (%s): lähin %.2f m, vihjesäde %.1f m, lähtöjä %d" % [id, String(sp[1]).trim_prefix("[E] ").left(40), lahin, float(sp[2]), lahtoja]
		if ok:
			print("KO OK " + t)
		else:
			vikoja += 1
			print("TESTI VIKA ovelle ei pääse kävellen: " + t)
	# Linnansillan ajoradalta jalkakäytävälle portaiden aukossa (Helenan linnailta) ja takaisin.
	var gm: float = (k._ls_gap.x + k._ls_gap.y) / 2.0
	_reitti(b, "Linnansilta: ajorata -> portaat", k._ls_pt(gm, -1.0), k._ls_pt(gm, -5.6, 0.15))
	_reitti(b, "Linnansilta: ajorata -> itäinen jalkakäytävä", k._ls_pt(30.0, 1.0), k._ls_pt(30.0, 4.0, 0.15))
	# Aseman pihalta kumpaakin luiskaa laiturille (paluujuna Vaalaan).
	var pois := Vector2(-k.platform_dir.x, -k.platform_dir.z)
	for du: float in k.LUISKAT:
		var q := Vector2(k.platform_board.x, k.platform_board.z) + pois.orthogonal() * du
		var piha := q + pois * 8.0
		_reitti(b, "asemalaituri, luiska %+.0f m" % du, Vector3(piha.x, k.h(piha.x, piha.y), piha.y), Vector3(q.x, k.platform_board.y, q.y))
	_ranta(b)
	_sillan_vihjeet()
	b.queue_free()
	if shot_dir != "":
		var cam := Camera3D.new()
		k.add_child(cam)
		var pb: Vector3 = k.platform_board - k.platform_dir * 4.0
		var pt: Vector3 = k._ls_pt(gm, -3.5)
		for kuva: Array in [["taneli", Vector3(-6.5, 2.6, -3.5)], ["kajaus", Vector3.INF], ["laituri", -k.platform_dir * 9.0 + Vector3.UP * 3.6, pb],
				["silta", k._ls_pt(gm + 5.0, 1.5) - pt + Vector3.UP * 2.0, pt]] + _ranta_kuvat():
			var o: Vector3 = kuva[2] if kuva.size() > 2 else k.spots[kuva[0]][0]
			var mista: Vector3 = kuva[1]
			if mista == Vector3.INF:  # seinästä ulos ja hieman sivulta
				var ul: Vector3 = k.get_meta("spot_out_" + str(kuva[0]))
				mista = ul * 7.0 + ul.cross(Vector3.UP) * 3.0 + Vector3.UP * 2.4
			cam.look_at_from_position(k.to_global(o + mista), k.to_global(o + Vector3(0, 0.9, 0)))
			cam.make_current()
			for i in 20:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(shot_dir.path_join("kajaani_ovet_%s.png" % kuva[0]))
		cam.queue_free()
	print("KO valmis, vikoja %d" % vikoja)
