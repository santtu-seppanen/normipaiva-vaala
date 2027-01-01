extends Node
## Pelin traileri tarinan mukaan (docs/tarinarunko.md): Paapeli, Kaisua, tynnyrisauna ja mopo, Vaala (Siitari, lava, mopopojat,
## amikset ja Talbot, työkkäri, apteekin takaovi, Roivainen), Helena, oma kämppä, Kajaani ja loput. Kamera-ajot pelin
## omissa paikoissa ja pelin omat välianimaatiot (_kohtaus: halot, tynnyrisaunan ensilöylyt, mopon avaimet, Helena mopon
## kyydissä, muuttopäivä, linnan ilta ja loppu 6); tekstikortit ja tekstitykset CanvasLayerillä. Ääni lisätään
## jälkikäteen päävalikon biisistä (tools/traileri/tee.sh: Movie Maker -> ffmpeg).
## Ajo: tools/traileri/tee.sh  (tai still-kuvat: godot --path . -- --shot=/tmp/t.png --scene=traileri --tr=kuvat)

var main: Node3D
var cam: Camera3D
var black: ColorRect
var big: Label
var small: Label
var cap: Label
var sub_who: Label
var sub_txt: Label
var shot_path := ""
var kuvat := false  # vain kuvat kunkin ajon puolivälistä, ajot lyhyinä (nopea tarkistus)
var only := ""  # --tr-osa=<osa>: vain yksi osa
var shot_n := 0
var frame_n := 0

const FPS := 30.0
const KELAUS := 16.0  # välianimaation näyttämättömät osat mustan alla tällä kertoimella (_kohtaus)
const KOHTA_MAX := 90.0  # s: testikohtaa odotetaan enintään (kohtaus jumissa -> jatketaan)
const Koneet := preload("res://scripts/kaisua_koneet.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Looks := preload("res://scripts/looks.gd")
const Cutscene := preload("res://scripts/cutscene.gd")
const TynnyriSauna := preload("res://scripts/tynnyrisauna.gd")
const Korpikeittaja := preload("res://scripts/korpikeittaja.gd")


func _frames(n: int) -> void:
	if kuvat:
		n = mini(n, 3)
	for i in n:
		await get_tree().process_frame


func _secs(s: float) -> void:
	await _frames(int(s * FPS))


func _count() -> void:
	frame_n += 1


func _shot(tag: String) -> void:
	if shot_path == "":
		return
	await RenderingServer.frame_post_draw
	shot_n += 1
	get_viewport().get_texture().get_image().save_png(shot_path.replace(".png", "_%02d_%s.png" % [shot_n, tag]))


# --- Tekstit ---------------------------------------------------------------------------------------------------------

func _label(size: int, col: Color, outline := 0) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	return l


func _build_ui() -> void:
	var lay := CanvasLayer.new()
	lay.layer = 120
	add_child(lay)
	black = ColorRect.new()
	black.color = Color(0.02, 0.02, 0.03)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	lay.add_child(black)
	big = _label(54, Color(0.98, 0.95, 0.86))
	big.set_anchors_preset(Control.PRESET_FULL_RECT)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	big.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lay.add_child(big)
	small = _label(26, Color(1.0, 0.8, 0.35))
	small.set_anchors_preset(Control.PRESET_FULL_RECT)
	small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	small.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	small.offset_top = 150
	lay.add_child(small)
	# Paikan nimi vasemmassa yläkulmassa.
	cap = _label(34, Color(1.0, 0.86, 0.45), 10)
	cap.offset_left = 40
	cap.offset_top = 30
	lay.add_child(cap)
	# Repliikki alhaalla keskellä: puhuja keltaisella, teksti valkoisella.
	sub_who = _label(24, Color(1.0, 0.8, 0.35), 8)
	sub_who.anchor_left = 0.0
	sub_who.anchor_right = 1.0
	sub_who.anchor_top = 1.0
	sub_who.anchor_bottom = 1.0
	sub_who.offset_top = -128
	sub_who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lay.add_child(sub_who)
	sub_txt = _label(32, Color(0.98, 0.97, 0.94), 10)
	sub_txt.anchor_left = 0.0
	sub_txt.anchor_right = 1.0
	sub_txt.anchor_top = 1.0
	sub_txt.anchor_bottom = 1.0
	sub_txt.offset_top = -96
	sub_txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lay.add_child(sub_txt)


func _cap(t: String) -> void:
	cap.text = t


func _sub(who: String, t: String) -> void:
	sub_who.text = who
	sub_txt.text = ("\"%s\"" % t) if t != "" and who != "" else t


## Musta kortti: iso teksti ja pieni alateksti, häivytys sisään ja ulos.
func _card(t: String, secs: float, s2 := "", tag := "kortti") -> void:
	_cap("")
	_sub("", "")
	black.visible = true
	black.modulate.a = 1.0
	big.text = t
	small.text = s2
	big.modulate.a = 0.0
	small.modulate.a = 0.0
	var n := int(secs * FPS)
	for i in n:
		var a := clampf(minf(i / 8.0, (n - i) / 8.0), 0.0, 1.0)
		big.modulate.a = 1.0 if kuvat else a
		small.modulate.a = big.modulate.a
		if i == n / 2:
			await _shot(tag)
		elif not kuvat:
			await get_tree().process_frame
	big.text = ""
	small.text = ""


func _show() -> void:
	black.visible = false


# --- Kamera ----------------------------------------------------------------------------------------------------------

## Lento: paikat ja katsepisteet globaaleina.
func _fly(a: Vector3, b: Vector3, la: Vector3, lb: Vector3, secs: float, tag: String, fov := 60.0) -> void:
	cam.current = true
	cam.fov = fov
	main._hud.visible = false
	var n := maxi(1, int(secs * FPS))
	for i in n + 1:
		var t := smoothstep(0.0, 1.0, float(i) / n)
		cam.global_position = a.lerp(b, t)
		var l := la.lerp(lb, t)
		if cam.global_position.distance_to(l) > 0.01:
			cam.look_at(l, Vector3.UP)
		if i == n / 2:
			await _shot(tag)
			if kuvat:
				return
		else:
			await get_tree().process_frame


## Kierto pisteen c ympäri (globaali): säde r, korkeus hgt, atsimuutti az0, kierto sweep.
func _orbit(c: Vector3, r: float, hgt: float, look_h: float, az0: float, sweep: float, secs: float, tag: String, fov := 55.0) -> void:
	cam.current = true
	cam.fov = fov
	main._hud.visible = false
	var n := maxi(1, int(secs * FPS))
	for i in n + 1:
		var t := smoothstep(0.0, 1.0, float(i) / n)
		var a := az0 + sweep * (t - 0.5)
		cam.global_position = c + Vector3(cos(a) * r, hgt, sin(a) * r)
		cam.look_at(c + Vector3(0, look_h, 0), Vector3.UP)
		if i == n / 2:
			await _shot(tag)
			if kuvat:
				return
		else:
			await get_tree().process_frame


## Kamera seuraa solmua (mopo, traktori): paikka solmun kehyksessä off, katse solmun kohtaan look.
func _follow(n3: Node3D, off: Vector3, look: Vector3, secs: float, tag: String, step: Callable = Callable(), fov := 60.0) -> void:
	cam.current = true
	cam.fov = fov
	main._hud.visible = false
	var n := maxi(1, int(secs * FPS))
	var sm := n3.global_transform * off
	for i in n + 1:
		if step.is_valid():
			step.call()
		var yaw := n3.global_rotation.y
		var want := n3.global_position + Basis(Vector3.UP, yaw) * off
		sm = sm.lerp(want, 0.12) if i > 0 else want
		cam.global_position = sm
		cam.look_at(n3.global_position + Basis(Vector3.UP, yaw) * look, Vector3.UP)
		if i == n / 2:
			await _shot(tag)
			if kuvat:
				return
		else:
			await get_tree().process_frame


# --- Pelin välianimaatiot ------------------------------------------------------------------------------------------

## Pelin oma välianimaatio (cutscene.gd) trailerissa ilman pelin tilaa: aloita käynnistää sen. Näytetään testikohdasta
## alku ("" = alusta) testikohtaan loppu ("" = enint sekuntia) ja pidetään loppukohtaa katso sekuntia; näyttö katkeaa
## viimeistään enint sekunnin jälkeen. Muu osa kelataan mustan alla (cutscene.pikakelaus ja Engine.time_scale), ja
## lopuksi trailerin kamera takaisin. piilota: pelaajan hahmot ja muut kohtauksen ajaksi piiloon (cutscene.hide_nodes).
## kuvat-tilassa kaikki kelataan ja kuva otetaan loppukohdasta.
func _kohtaus(aloita: Callable, alku: String, loppu: String, katso: float, enint: float, tag: String, piilota: Array = []) -> void:
	var cs: Node = main.cutscene
	_sub("", "")
	black.visible = true
	for nd in piilota:
		if nd != null and not nd in cs.hide_nodes:
			cs.hide_nodes.append(nd)
	cs.test_pysayta.clear()
	for k in [alku, loppu]:
		if k != "":
			cs.test_pysayta[k] = true
	_kelaa(alku != "" or kuvat)
	aloita.call()
	await get_tree().process_frame
	if alku != "":
		await _odota_kohta(alku)
		cs.test_pysayta.erase(alku)
	_kelaa(kuvat)
	black.visible = false
	var n0 := frame_n
	if loppu != "":
		while cs.test_odottaa != loppu and cs.busy and (frame_n - n0) < int(enint * FPS) and not (kuvat and (frame_n - n0) > KOHTA_MAX * FPS):
			await get_tree().process_frame
	else:
		await _secs(enint)
	if cs.test_odottaa == loppu or loppu == "":
		await _secs(minf(katso, maxf(0.0, enint - (frame_n - n0) / FPS)))
	print("TRAILERI kohtaus %s: %.1f s näkyvissä (loppukohta %s)" % [tag, (frame_n - n0) / FPS, cs.test_odottaa == loppu])
	await _shot(tag)
	black.visible = true
	_kelaa(true)
	cs.test_pysayta.clear()
	var n1 := frame_n
	while cs.busy and (frame_n - n1) < int(KOHTA_MAX * FPS):
		await get_tree().process_frame
	_kelaa(false)
	for nd in piilota:
		cs.hide_nodes.erase(nd)
	cam.current = true
	main._hud.visible = false


## Näkyykö kohta kamerasta (törmäyskappaleet; pois-kappaleen omat törmäykset ohitetaan).
func _vapaa(from: Vector3, to: Vector3, pois: CollisionObject3D = null) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, to)
	if pois != null:
		q.exclude = [pois.get_rid()]
	return main.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _kelaa(on: bool) -> void:
	main.cutscene.pikakelaus = KELAUS if on else 1.0
	Engine.time_scale = KELAUS if on else 1.0


func _odota_kohta(nimi: String) -> void:
	var n0 := frame_n
	while main.cutscene.test_odottaa != nimi and (frame_n - n0) < int(KOHTA_MAX * FPS):
		await get_tree().process_frame
	if main.cutscene.test_odottaa != nimi:
		print("TRAILERI testikohta %s ei tullut" % nimi)


# --- Maailmat --------------------------------------------------------------------------------------------------------

func _m(x: float, z: float, up := 0.0) -> Vector3:
	return main.mokki.gpos(Vector3(x, up, z))


func _w(w: Node3D, x: float, z: float, up := 0.0) -> Vector3:
	return w.to_global(Vector3(x, w.h(x, z) + up, z))


func _wv(w: Node3D, p: Vector3, up := 0.0) -> Vector3:
	return _w(w, p.x, p.z, up)


## Mopo ajaa autopilotilla kartan pääteitä (vaala.gd road) indeksistä i0 eteenpäin; kamera seuraa.
func _ride(w: Node3D, i0: int, dir: int, secs: float, off: Vector3, look: Vector3, tag: String) -> void:
	var mt: Node3D = main.mopo_trip
	var mp: CharacterBody3D = mt.mopo
	var side: float = 1.6 * dir
	var p0: Vector3 = w.road_pos(i0) + w.road_dir(i0).cross(Vector3.UP) * side
	var d0: Vector3 = w.road_dir(i0) * dir
	mt.siirra(mt.alue, p0, atan2(-d0.x, -d0.z))
	mp.speed = 9.0
	var idx := [i0 + dir * 3]
	var step := func() -> void:
		var p := mp.position
		while idx[0] > 0 and idx[0] < w.road.size() - 1:
			var q: Vector3 = w.road_pos(idx[0]) + w.road_dir(idx[0]).cross(Vector3.UP) * side
			if Vector2(q.x - p.x, q.z - p.z).length() > 7.0:
				break
			idx[0] += dir
		var tq: Vector3 = w.road_pos(idx[0]) + w.road_dir(idx[0]).cross(Vector3.UP) * side
		var d := Vector2(tq.x - p.x, tq.z - p.z).normalized()
		var err := wrapf(atan2(-d.x, -d.y) - mp.rotation.y, -PI, PI)
		mp.autopilot = Vector2(1.0 if mp.speed < 13.0 else 0.0, clampf(err * 2.5, -1.0, 1.0))
	await _follow(mp, off, look, secs, tag, step)
	mp.autopilot = Vector2(0.0, 0.0)


## Lähin piste Vaalan sivuteistä (paikallinen).
func _road_near(vl: Node3D, p: Vector3) -> Vector3:
	var best := Vector3.INF
	var bd := INF
	for r: Dictionary in vl.data.side_roads:
		var pts: Array = r.pts
		for i in pts.size() - 1:
			var a := Vector2(pts[i][0], pts[i][1])
			var b := Vector2(pts[i + 1][0], pts[i + 1][1])
			var q := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), a, b)
			var d := q.distance_to(Vector2(p.x, p.z))
			if d < bd:
				bd = d
				best = Vector3(q.x, 0, q.y)
	return best


## Kohde kadun toiselta puolelta: kamera kadulla kohteesta poispäin beyond m tien yli, liukuu sivuttain.
func _street_shot(vl: Node3D, target: Vector3, hgt: float, secs: float, tag: String, beyond := 5.0) -> void:
	var rp := _road_near(vl, target)
	if rp == Vector3.INF:
		rp = target + Vector3(15, 0, 0)
	var out := Vector3(rp.x - target.x, 0, rp.z - target.z).normalized()
	var side := out.cross(Vector3.UP)
	var c0 := rp + out * beyond
	await _fly(_wv(vl, c0 + side * 5.0, hgt), _wv(vl, c0 - side * 5.0, hgt), _wv(vl, target, 2.5), _wv(vl, target, 2.5), secs, tag, 55.0)


# --- Osat ------------------------------------------------------------------------------------------------------------

func _osa(n: String) -> bool:
	return only == "" or only == n


func _alku() -> void:
	await _card("Hän teki pelin.", 2.6)
	await _card("Vaimo ei tykännyt.", 2.6)


func _paapeli() -> void:
	main.clock_min = 8.0 * 60.0 + 30.0
	var mk: Node3D = main.mokki
	var wo: CharacterBody3D = main.walker_out
	# Pelaaja pihalla kassin kanssa, Santtu tuolilla kuistin edessä.
	wo.global_position = _m(-3.5, 0.0, 0.3)
	wo.global_rotation.y = atan2(-2.0, -6.5)  # kohti Santtua
	await _frames(10)
	_show()
	_cap("PAAPELI, NEITTÄVÄ")
	# Ilmasta alas pihaan: järvi takana.
	await _fly(_m(40, -40, 60), _m(6, -6, 4.0), _m(0, 20, 0), _m(-1.5, 6.5, 1.0), 5.0, "paapeli_ilma")
	_cap("")
	_sub("Santtu", "Kuistilla on patja. Huomenna tehhään töitä.")
	var st: Vector3 = mk.santtu.global_position if mk.santtu != null else _m(-1.5, 6.5)
	var sf: Vector3 = -mk.santtu.global_basis.z if mk.santtu != null else Vector3(0, 0, 1)
	await _orbit(st, 3.2, 1.3, 1.0, atan2(sf.z, sf.x), 0.6, 3.8, "santtu", 45.0)
	_sub("", "")
	# Santun hommat: halkopino ja sahapukki, savusauna, laituri.
	await _halot()
	await _orbit(_m(5.9, 19.1), 8.0, 2.6, 1.6, -PI * 0.3, 0.6, 3.0, "savusauna")
	_sub("Santtu", "Se savusauna on ihan retuperällä.")
	await _fly(_m(6, 36, 1.7), _m(8, 46, 1.4), _m(9, 56, 0.6), _m(9, 70, 0.5), 3.0, "laituri")
	_sub("", "")


## Syli halkoja pinosta savusaunan pesään (pelin oma kantaminen, main.gd _set_carry "halot"): pelaaja kävelee
## eteenpäin-näppäimellä kohti saunaa, kamera edessä viistosti.
func _halot() -> void:
	var mk: Node3D = main.mokki
	var wo: CharacterBody3D = main.walker_out
	# Mökin kehyksessä: pino (HALKO_LOCAL) -> savusauna (SAUNA_C, länsiseinä x 4,2). Alku kesäkeittiön katoksen ohi
	# (katos, tiski ja savustin olivat etualalla), loppu ennen saunaa (seuraavaksi kuva kävelijän seurannasta jäi seinään).
	var alku: Vector3 = mk.gpos(Vector3(-9.0, 0.3, 18.7))
	var sauna: Vector3 = mk.gpos(Mokki.SAUNA_C)
	wo.global_position = alku
	var d0: Vector3 = sauna - alku
	wo.rotation.y = atan2(-d0.x, -d0.z)  # kävelijän eteen on -Z
	wo.controls_enabled = true
	main._set_carry("halot")
	await _frames(4)
	# Kiinteä kamera polun vierellä (järven puoli tai pihan puoli), josta näkyy polun keskikohtaan: ensimmäinen vapaa.
	var keski: Vector3 = mk.gpos(Vector3(-3.5, 1.1, 18.9))
	var kp: Vector3 = mk.gpos(Vector3(-1.2, 1.5, 22.4))
	for c: Vector3 in [mk.gpos(Vector3(-1.2, 1.5, 22.4)), mk.gpos(Vector3(-1.5, 1.5, 15.6)), mk.gpos(Vector3(-6.0, 1.5, 22.6)),
			mk.gpos(Vector3(1.0, 1.6, 20.5))]:
		if _vapaa(c, keski) and _vapaa(c, keski + Vector3(0, -0.6, 0)):
			kp = c
			break
	print("TRAILERI halot kamera %s" % mk.to_local(kp))
	cam.current = true
	cam.fov = 50.0
	main._hud.visible = false
	var n := int(3.2 * FPS)
	for i in n + 1:
		var d: Vector3 = sauna - wo.global_position
		wo.rotation.y = atan2(-d.x, -d.z)
		Input.action_press("forward")
		cam.global_position = kp
		cam.look_at(wo.global_position + Vector3(0, 1.0, 0), Vector3.UP)
		var lx: float = mk.to_local(wo.global_position).x
		if (kuvat and (lx >= -3.5 or i == n)) or (not kuvat and i == n / 2):
			await _shot("halot")
			if kuvat:
				break
		else:
			await get_tree().process_frame
	Input.action_release("forward")
	main._set_carry("")


func _kaisua() -> void:
	main.clock_min = 13.0 * 60.0
	var kz: Node3D = main.mokki.kaisua
	if kz == null or not kz.built:
		print("TRAILERI Kaisua ei rakennettu")
		return
	var tr: Node3D = kz.traktori
	# Traktori niittää nurmipeltoa: Santun apumiesajo (kaisua.gd helper_path) ajaa koneen.
	var started := false
	for pe in kz.pellot:
		var job: Dictionary = kz._next_job(pe)
		if String(job.get("id", "")) != "niitto":
			continue
		var c: Vector2 = pe.center
		tr.global_position = kz.to_global(Vector3(c.x, kz._gy(c.x, c.y) + 0.2, c.y))
		kz._hitch_now("niittokone")
		var info: Dictionary = Koneet.IMPLEMENTS["niittokone"]
		var path: Array = kz.helper_path(pe, info, kz.to_local(tr.global_position), tr.rotation.y)
		print("TRAILERI Kaisua: %s, reitti %d" % [pe.field_name(), path.size()])
		if path.size() > 30:
			kz.helper_field = pe.index
			var i0 := int(path.size() * 0.3)
			while i0 < path.size() - 400 and not (path[i0][1] and path[i0 + 60][1]):
				i0 += 1
			tr.start_helper(path.slice(i0), kz.site.helper.look)
			kz.helper_rate_override = 2.5
			started = true
		break
	if not started:
		print("TRAILERI Kaisua: ei niitettävää peltoa, traktori paikallaan")
	await _frames(20)
	_cap("KAISUAN TILA")
	await _follow(tr, Vector3(-10.0, 4.5, -7.0), Vector3(0, 1.0, -2.0), 3.6, "traktori")
	_cap("")
	_sub("Isäntä", "Kyllä sää pärjäät. Traktori ja puimuri.")
	await _follow(tr, Vector3(7.0, 3.4, 9.0), Vector3(0, 1.2, -3.0), 3.0, "traktori_taka")
	_sub("", "")
	if started:
		tr.stop_helper()


func _tynnyri() -> void:
	main.clock_min = 21.0 * 60.0 + 15.0
	var mk: Node3D = main.mokki
	# Tervahauta savuaa.
	await _orbit(_m(72, -13), 7.0, 2.2, 0.8, PI * 0.9, 0.5, 2.6, "tervahauta")
	var nv: Node3D = main.mopo_trip.neittava
	var hide: Array = [main.walker_out, mk.santtu]
	if nv != null and nv.has_method("barrel_frame"):
		# Ensilöylyt (main.gd _tynnyri_loylyt): Santtu ja Korpi-Kalle tulevat korjatulle saunalle, sitten löylyt.
		var frame: Transform3D = nv.barrel_frame()
		var ground_l := func(p: Vector3) -> Vector3:
			var l: Vector3 = nv.to_local(p)
			return nv.to_global(Vector3(l.x, nv.h(l.x, l.z), l.z))
		var cast := {"santtu_look": Mokki.SANTTU_LOOK, "kalle_look": Korpikeittaja.KALLE}
		_cap("KESKIMMÄISEN TYNNYRISAUNA")
		await _kohtaus(func() -> void: main.cutscene.tynnyri_saapuminen(frame, ground_l, cast, TynnyriSauna.SAAPUU_REPLIIKIT,
			func() -> void: pass), "", "saapuu", 0.5, 6.0, "tynnyri_saapuu", hide)
		_cap("")
		await _kohtaus(func() -> void: main.cutscene.sauna_relax(frame, false, func() -> void: pass, Cutscene.SAUNA_TYNNYRI, true,
			[], TynnyriSauna.LOYLY_JUTTU), "sauna_alku", "sauna_kauha", 0.5, 4.5, "tynnyri_loylyt", hide)
	else:
		print("TRAILERI tynnyrisaunaa ei löydy")
	# Mopon avaimet pihassa (main.gd _tynnyri_avaimet): "Nyt sää oot valmis."
	var ground_m := func(p: Vector3) -> Vector3:
		var l: Vector3 = mk.to_local(p)
		return mk.to_global(Vector3(l.x, Mokki.h(l.x, l.z), l.z))
	var sp: Vector3 = ground_m.call(mk.to_global(Mokki.MOPO_LOCAL + Vector3(1.6, 0, 0.9)))
	var hp: Vector3 = ground_m.call(mk.to_global(Mokki.MOPO_LOCAL + Vector3(1.6, 0, 2.3)))
	await _kohtaus(func() -> void: main.cutscene.mopon_avaimet(sp, hp, ground_m, Mokki.SANTTU_LOOK, TynnyriSauna.SANTTU_VALMIS,
		"NÄYTÖS II: VAALA", "Mopon avaimet. Vaala, retket ja juna aukeavat.", func() -> void: pass), "", "avaimet", 1.2, 6.0,
		"avaimet", hide)


func _mopolla() -> void:
	main.clock_min = 10.0 * 60.0
	main._start_mopo()
	await _frames(30)
	var mt: Node3D = main.mopo_trip
	var vl: Node3D = mt.vaala_solmu()
	mt.siirra("vaala", vl.road_pos(10), 0.0)
	await _frames(40)
	_cap("")
	# Vaalantie: mopo ajaa kohti kylää.
	var n: int = vl.road.size()
	await _ride(vl, maxi(5, n - 160), 1, 4.2, Vector3(-2.2, 1.4, 4.2), Vector3(0, 0.9, -6.0), "mopo_tie")
	await _card("VAALA", 1.8, "Siitari · lava · tori · asema · työkkäri")


func _vaala() -> void:
	main.clock_min = 14.0 * 60.0
	var mt: Node3D = main.mopo_trip
	var vl: Node3D = mt.vaala_solmu()
	await _frames(10)
	_show()
	# Siitari.
	var sd: Vector3 = vl.siitari_door
	_cap("HOTELLI-RAVINTOLA SIITARI")
	var spk: Vector3 = vl.siitari_park
	var so := Vector3(spk.x - sd.x, 0, spk.z - sd.z).normalized()
	var ss := so.cross(Vector3.UP)
	await _fly(_wv(vl, spk + so * 3.0 + ss * 6.0, 5.0), _wv(vl, spk - ss * 3.0, 2.6), _wv(vl, sd, 3.0), _wv(vl, sd, 2.5), 3.2, "siitari")
	# Tori: Zabuki ja mopopojat.
	if vl._zabuki != Vector3.INF:
		_cap("ZABUKI JA TORI")
		var z: Vector3 = vl._zabuki
		await _orbit(_wv(vl, z), 16.0, 4.0, 1.0, PI * 0.2, 0.6, 3.0, "zabuki")
	# Amikset ja Talbot.
	if not (vl.amis as Dictionary).is_empty():
		var root: Node3D = vl.amis.root
		var car := root.to_global(Vector3(0, 0, 7.6))
		_cap("AMIKSET JA TALBOT HORIZON")
		_sub("Masa", "Tulppa ykköseen, sitte kolmoseen.")
		await _orbit(car, 7.5, 1.8, 0.8, PI * 0.3, 0.8, 3.4, "talbot", 50.0)
		_sub("", "")
	# Lava.
	_cap("OULUJÄRVEN LAVA")
	var lc: Vector3 = vl.lava_center
	var lo: Vector3 = vl.lava_out
	await _fly(_wv(vl, lc + lo * 46.0 + lo.cross(Vector3.UP) * 15.0, 12.0), _wv(vl, lc + lo * 36.0 - lo.cross(Vector3.UP) * 8.0, 3.0),
		_wv(vl, lc + lo * 18.0, 2.0), _wv(vl, lc + lo * 18.0, 2.5), 3.4, "lava")
	_cap("")


func _tiet() -> void:
	main.clock_min = 9.0 * 60.0
	var vl: Node3D = main.mopo_trip.vaala_solmu()
	await _card("Rehellinen tie...", 1.6)
	_show()
	var td: Vector3 = vl.tyokkari_door
	_cap("TYÖVOIMATOIMISTO")
	_sub("Virkailija", "Kajaanissa on paperitehtaalla sijaisuuksia, jos sulla on suosituksia.")
	await _street_shot(vl, td, 2.2, 3.4, "tyokkari", 4.0)
	_sub("", "")
	main.clock_min = 22.0 * 60.0
	await _card("...vai nopea raha?", 1.6)
	_show()
	if vl.apteekki_back != null:
		var ab: Vector3 = vl.apteekki_back.global_position
		var ob: Vector3 = vl.apteekki_back.global_basis.z
		_cap("APTEEKIN TAKAOVI")
		await _fly(ab + ob * 7.0 + Vector3(2.0, 1.5, 0), ab + ob * 3.5 + Vector3(-0.5, 1.4, 0), ab + Vector3(0, 1.4, 0), ab + Vector3(0, 1.2, 0), 2.8, "apteekki", 50.0)
	_cap("")
	if vl.poliisi_front != Vector3.INF:
		_sub("Roivainen", "Sää oot liikkunu paljon apteekin takana.")
		var pf: Vector3 = vl.poliisi_front
		await _orbit(_wv(vl, pf), 12.0, 3.0, 1.5, PI * 0.5, 0.5, 2.8, "poliisi")
		_sub("", "")


func _helena() -> void:
	main.clock_min = 19.0 * 60.0
	Settings.values["k18_pois"] = false
	var mt: Node3D = main.mopo_trip
	var vl: Node3D = mt.vaala_solmu()
	var sd: Vector3 = vl.station_door
	mt.siirra("vaala", sd + (sd - vl.station_plat).normalized() * 4.0, 0.0)
	await _frames(40)
	var he: Object = main.rikos_osa("helena")
	var hl: Node3D = null
	if not (he._v as Dictionary).is_empty():
		hl = he._v.helena
	var hp: Vector3 = hl.global_position if hl != null else _wv(vl, vl.station_plat)
	_cap("ASEMALAITURI, ILTA")
	_sub("Helena", "Kyyti jätti. Johonki, missä on lämmintä ja kylmää juotavaa?")
	var pl: Vector3 = _wv(vl, vl.station_plat)
	var along := (hp - pl)
	along.y = 0.0
	var az := atan2(along.z, along.x) if along.length() > 0.5 else 0.0
	await _orbit(hp, 4.5, 1.2, 1.3, az + PI * 0.5, 0.5, 3.6, "helena", 45.0)
	_cap("UITON SAUNA")
	_sub("Helena", "Tuu sitte Kajaaniin, ku sulla on jotaki.")
	var ud: Vector3 = vl.uitto_door
	await _orbit(_wv(vl, ud), 9.0, 2.5, 1.5, PI * 1.2, 0.5, 3.4, "uitto")
	_sub("", "")
	_cap("")
	# Helena mopon kyydissä (main.gd _on_mopo_raja: kyytilainen Cutscene.HELENA).
	await _kohtaus(func() -> void: main.cutscene.mopo_ride("neittava", Cutscene.HELENA, func() -> void: pass), "", "", 0.0, 3.6,
		"helena_mopo", [main.mopo_trip.mopo, main.walker_out])


func _kamppa() -> void:
	main.clock_min = 17.0 * 60.0
	var vl: Node3D = main.mopo_trip.vaala_solmu()
	var c := Vector3.INF
	for bd in vl.data.buildings:
		if int(bd.id) == -101578:  # Kiertotie 3 (vaala_kiertotie.gd IDS)
			var sm := Vector2.ZERO
			for q in bd.pts:
				sm += Vector2(q[0], q[1]) / bd.pts.size()
			c = Vector3(sm.x, 0, sm.y)
	if c == Vector3.INF:
		print("TRAILERI Kiertotie 3 puuttuu")
		c = vl.siitari_door
	_cap("OMA KÄMPPÄ, KIERTOTIE")
	# Muuttopäivä (main.gd _kamppa_muutto): mopo, Talbot ja Santun nojatuoli.
	var ko = main.rikos_osa("kamppa")
	var k0: String = ko.kamppa
	ko.kamppa = "kiertotie"
	var od: Array = main._kamppa_ovi_paikka()
	ko.kamppa = k0
	if od.is_empty():
		_sub("", "Muutto pois mökiltä.")
		await _street_shot(vl, c, 1.8, 3.4, "kamppa", 2.5)
		_sub("", "")
	else:
		var cast := {"pelaaja": Looks.player(), "santtu": Mokki.SANTTU_LOOK, "talbot": true, "kamppa": "kiertotie",
			"masa": preload("res://scripts/rikos/amikset.gd").LOOKS.masa}
		await _kohtaus(func() -> void: main.cutscene.muuttopaiva(main.mopo_trip.to_global(od[0]), od[1], cast, func() -> void: pass),
			"muutto_alku", "muutto_laatikot", 0.5, 6.0, "kamppa")
	_cap("")


func _kajaani() -> void:
	await _card("KAJAANI", 1.8, "Ensin käydään. Lopuksi muutetaan.")
	main.clock_min = 12.0 * 60.0
	main._ensure_kajaani()
	var k: Node3D = main.kajaani
	k.ensure_built()
	main._enter_kajaani()
	main._env.fog_depth_begin = 450.0
	main._env.fog_depth_end = 2600.0
	await _frames(40)
	main._hud.visible = false
	_show()
	main._env.fog_enabled = false
	_cap("KAJAANI")
	await _fly(_w(k, 120, 60, 110), _w(k, -60, -250, 140), _w(k, -150, -350, 0), _w(k, -280, -700, 0), 4.4, "kajaani_ilma")
	var lin: Vector3 = k.spots.linna[0]
	_cap("KAJAANIN LINNA")
	await _fly(_wv(k, lin + Vector3(90, 0, 60), 40.0), _wv(k, lin + Vector3(25, 0, 20), 9.0), _wv(k, lin), _wv(k, lin, 1.0), 3.4, "linna")
	main._env.fog_enabled = true
	_cap("KAUPPATORI")
	var tc := Vector3(-161, 0, -528)
	await _fly(_wv(k, tc + Vector3(14, 0, 16), 5.0), _wv(k, tc + Vector3(-12, 0, 12), 3.0), _wv(k, tc, 1.0), _wv(k, tc + Vector3(-5, 0, 0), 1.0), 3.2, "tori")
	_cap("")
	# Ilta linnalla Helenan kanssa (rikos/helena.gd _linna_ilta): vuokrailmoitus, "Tämä vois olla meiän."
	var he = main.rikos_osa("helena")
	if he != null and he.has_method("linna_paikat"):
		await _kohtaus(func() -> void: main.cutscene.helena_linna(he.linna_paikat(), Looks.player(), func() -> void: pass),
			"linna_messenius", "linna_ilmoitus", 0.8, 6.0, "linna", [k.walker])


func _loput() -> void:
	await _card("Työ. Velka. Helena. Santtu.", 2.2)
	await _card("Seitsemän loppua.", 2.0, "Mihin sää päädyt?")
	# Loppu 6 Normipäivä kämpän ovella Kajaanissa (rikos/muutto_kajaani.gd esita): Helenan repliikki ja otsikko.
	var mk = main.rikos_osa("muutto_kajaani")
	if mk != null and main.kajaani != null and main.kajaani.visible:
		await _kohtaus(func() -> void: mk.esita(6, "keskusta", func() -> void: pass, {"talbot": true, "vaimo": false}),
			"loppu_repliikki_1", "loppu_otsikko", 0.6, 7.0, "loppu6", [main.kajaani.walker, main.kajaani.mopo])
	big.add_theme_font_size_override("font_size", 120)
	big.add_theme_color_override("font_color", Color(1.0, 0.82, 0.3))
	await _card("NORMIPÄIVÄ", 4.5, "Paapeli · Vaala · Kajaani", "nimi")


func run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot_path = a.substr(7)
		elif a == "--tr=kuvat":
			kuvat = true
		elif a.begins_with("--tr-osa="):
			only = a.substr(9)
	get_tree().process_frame.connect(_count)
	main.trailer_safe = true
	main._msg.modulate.a = 0.0
	main._env.fog_depth_begin = 300.0
	main._env.fog_depth_end = 2000.0
	main.mokki.ensure_built()
	_build_ui()
	cam = Camera3D.new()
	cam.far = 5000.0
	add_child(cam)
	await get_tree().process_frame
	main._hud.visible = false
	get_tree().process_frame.connect(func() -> void:
		main._hud.visible = false
		main._santtu_chat_t = 999.0)  # Santun omat puhekuplat eivät mene tekstityksen päälle
	print("TRAILERI ikkuna %s, kuva %s" % [get_window().size, get_viewport().get_texture().get_size()])
	for i in 40:  # rakennus ja valot asettuvat mustan alla
		await get_tree().process_frame
	if _osa("alku"):
		await _alku()
	if _osa("paapeli"):
		await _paapeli()
	if _osa("kaisua"):
		await _kaisua()
	if _osa("tynnyri"):
		await _tynnyri()
	if _osa("mopolla") or only in ["vaala", "tiet", "helena", "kamppa"]:
		await _mopolla()
	if _osa("vaala"):
		await _vaala()
	if _osa("tiet"):
		await _tiet()
	if _osa("helena"):
		await _helena()
	if _osa("kamppa"):
		await _kamppa()
	if _osa("kajaani"):
		await _kajaani()
	if _osa("loput"):
		await _loput()
	black.visible = true
	print("TRAILERI valmis: %d ruutua (%.1f s), %d kuvaa" % [frame_n, frame_n / FPS, shot_n])
