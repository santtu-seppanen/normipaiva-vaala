extends Node
## Mopokierros Kajaanissa (esittelyvideo): Paapelin mopo ajaa autopilotilla katuverkkoa (kajaani.gd street_route)
## asemalta pohjoiseen ja pysähtyy niiden paikkojen kohdalle, joihin on panostettu (julkiset rakennukset, kirkot,
## legendaariset paikat, patsaat, linna, padot ja voimala). Pysähdyksessä kamera irtoaa pelikamerasta ja kiertää
## paikan (orbit) tai seuraa mopoa kadun varresta (pan); pitkillä väleillä mopo siirretään leikkauksen aikana lähemmäs,
## ettei video veny. Alakulmassa vain paikan nimi. Liikenne ja kävelijät ovat mukana; autot jarruttavat mopolle, mutta
## osuma ei kaada (video). Kuva jokaisen kuvan puolivälistä (kuva_NN.png).
## Ajo: GODOT_AIKARAJA=3600 tools/testit/aja.sh --video scene kajaani_mopovideo
## Paikkaluettelo ilman videota: aja.sh --headless scene kajaani_mopovideo --mv=paikat

var main: Node3D
var k: Node3D
var mp: CharacterBody3D
var cam: Camera3D
var cap: Label
var black: ColorRect
var shot_n := 0
var shot_path := ""
var frame_n := 0

const VMAX := 11.0  # m/s suoralla (40 km/h)
const LEG_MAX := 130.0  # näytetty ajomatka enintään (m), muu hypätään leikkauksessa


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _gp(x: float, z: float, up: float) -> Vector3:
	return k.to_global(Vector3(x, k.h(x, z) + up, z))


## Rakennuksen keskipiste, jonka nurkka on lähinnä pistettä (pienet kopit ohi).
func _bld_center(p: Vector2) -> Vector2:
	var best := INF
	var c := p
	for poly: PackedVector2Array in k._bld_polys:
		if absf(k._poly_area(poly)) < 80.0:
			continue
		for q in poly:
			var d := q.distance_to(p)
			if d < best:
				best = d
				var s := Vector2.ZERO
				for w in poly:
					s += w
				c = s / poly.size()
	return c if best < 40.0 else p


func _vshot() -> void:
	if shot_path == "":
		return
	await RenderingServer.frame_post_draw
	shot_n += 1
	get_viewport().get_texture().get_image().save_png(shot_path.replace(".png", "_%02d.png" % shot_n))


func _fog_for(gpos: Vector3) -> void:
	var gl: Vector3 = k.to_local(gpos)
	main._env.fog_enabled = gl.y - k.h(gl.x, gl.z) < 25.0


func _caption(t: String) -> void:
	cap.text = t
	cap.visible = t != ""


## Kiertävä kamera: keskipiste c (paikallinen 2D), säde r, korkeus hgt maasta, katse look_h, atsimuutti az0 (rad,
## suunta keskeltä kameraan), kierto sweep (rad) ajassa secs. Matala kamera ei saa olla talon sisällä: nostetaan.
func _orbit(c: Vector2, r: float, hgt: float, look_h: float, az0: float, sweep: float, secs: float, r1 := -1.0, hgt1 := -1.0) -> void:
	if r1 < 0.0:
		r1 = r
	if hgt1 < 0.0:
		hgt1 = hgt
	var n := maxi(1, int(secs * 30.0))
	# Esitarkistus: matalat kamerapaikat talojen ulkopuolelle (nosto katon yli).
	var lift := 0.0
	for i in 9:
		var t := float(i) / 8.0
		var a := az0 + sweep * (t - 0.5)
		var rr := lerpf(r, r1, t)
		var q := c + Vector2(cos(a), sin(a)) * rr
		if lerpf(hgt, hgt1, t) < 18.0 and not k._no_building(q, 1.2):
			lift = maxf(lift, 18.0 - lerpf(hgt, hgt1, t))
	cam.current = true
	var gy: float = k.h(c.x, c.y)
	for i in n + 1:
		var t := smoothstep(0.0, 1.0, float(i) / n)
		var a := az0 + sweep * (t - 0.5)
		var rr := lerpf(r, r1, t)
		var q := c + Vector2(cos(a), sin(a)) * rr
		var y := maxf(k.h(q.x, q.y) + 1.2, gy + lerpf(hgt, hgt1, t) + lift)
		cam.global_position = k.to_global(Vector3(q.x, y, q.y))
		cam.look_at(k.to_global(Vector3(c.x, gy + look_h, c.y)), Vector3.UP)
		_fog_for(cam.global_position)
		if i == n / 2:
			await _vshot()
		else:
			await get_tree().process_frame


## Lento pisteestä toiseen (paikallisin koordinaatein, y = korkeus maasta).
func _fly(a: Vector3, b: Vector3, la: Vector3, lb: Vector3, secs: float) -> void:
	cam.current = true
	var n := maxi(1, int(secs * 30.0))
	for i in n + 1:
		var t := smoothstep(0.0, 1.0, float(i) / n)
		var p := a.lerp(b, t)
		var l := la.lerp(lb, t)
		cam.global_position = _gp(p.x, p.z, p.y)
		cam.look_at(_gp(l.x, l.z, l.y), Vector3.UP)
		_fog_for(cam.global_position)
		if i == n / 2:
			await _vshot()
		else:
			await get_tree().process_frame


func _ride_cam() -> void:
	main._env.fog_enabled = true
	mp.activate_camera()
	_caption("")


## Mopo kohtaan p (paikallinen 2D) suuntaan dir.
func _place_mopo(p: Vector2, dir: Vector2) -> void:
	mp.position = Vector3(p.x, k.h(p.x, p.y) + 0.35, p.y)
	mp.rotation.y = atan2(-dir.x, -dir.y)
	mp.velocity = Vector3.ZERO
	mp.speed = 0.0


func _route_len(r: PackedVector2Array) -> float:
	var s := 0.0
	for i in r.size() - 1:
		s += r[i].distance_to(r[i + 1])
	return s


## Reitti seuraavalle pysähdykselle; jos se on pitkä, mopo hypätään (kamera on silloin muualla) niin, että ajoa jää LEG_MAX.
func _plan_leg(to: Vector2, jump: bool, leg_max := LEG_MAX) -> PackedVector2Array:
	var from := Vector2(mp.position.x, mp.position.z)
	var r: PackedVector2Array = k.street_route(from, to)
	r.append(to)
	if not jump:
		return r
	var total := _route_len(r)
	if total <= leg_max:
		return r
	var skip := total - leg_max
	var s := 0.0
	for i in r.size() - 1:
		var d: float = r[i].distance_to(r[i + 1])
		if s + d >= skip:
			var p: Vector2 = r[i].lerp(r[i + 1], (skip - s) / maxf(d, 0.01))
			_place_mopo(p, (r[i + 1] - r[i]).normalized())
			var rest := PackedVector2Array()
			for j in range(i + 1, r.size()):
				rest.append(r[j])
			return rest
		s += d
	return r


## Autopilotti reittiä pitkin. pan = [kohta (2D), kameran paikka (2D), korkeus, nimi]: kun mopo on 45 m päässä kohdasta,
## kamera hyppää kadun varteen ja seuraa mopoa ohi.
func _drive(pts: PackedVector2Array, pan: Array = []) -> void:
	var i := 0
	var still := 0.0
	var t := 0.0
	var panning := false
	var pan_t := 0.0
	while i < pts.size() and t < 120.0:
		var p := Vector2(mp.position.x, mp.position.z)
		var last := i == pts.size() - 1
		if p.distance_to(pts[i]) < (2.5 if last else 5.0):
			i += 1
			continue
		var d := (pts[i] - p).normalized()
		var err := wrapf(atan2(-d.x, -d.y) - mp.rotation.y, -PI, PI)
		var vmax := VMAX if absf(err) < 0.3 else 4.5
		if last:
			vmax = minf(vmax, maxf(2.0, p.distance_to(pts[i]) * 0.6))
		# Väistö: säteet eteen ja ±23° (pysäköidyt autot, pylväät); vasemmalla este -> oikealle ja päinvastoin.
		var av := _avoid()
		if av.z < 4.0:
			vmax = minf(vmax, 3.0)
		var thr := 1.0 if mp.speed < vmax else (-1.0 if mp.speed > vmax + 1.5 else 0.0)
		mp.autopilot = Vector2(thr, clampf(err * 2.5 + (av.y - av.x) * 0.9, -1.0, 1.0))
		if not pan.is_empty() and not panning and pan_t == 0.0 and p.distance_to(pan[0]) < 30.0:
			panning = true
			cam.current = true
			_caption(pan[3])
		if panning:
			pan_t += 1.0 / 30.0
			var cp: Vector2 = pan[1]
			cam.global_position = _gp(cp.x, cp.y, pan[2])
			cam.look_at(mp.global_position + Vector3(0, 1.0, 0), Vector3.UP)
			if absf(pan_t - 2.5) < 0.017:
				await _vshot()
			if pan_t > 5.5 or p.distance_to(pan[0]) > 60.0 and pan_t > 2.0:
				panning = false
				_ride_cam()
		await get_tree().process_frame
		var dt := 1.0 / 30.0
		t += dt
		still = still + dt if absf(mp.speed) < 0.4 else 0.0
		if still > 1.5:
			print("MV jumi kohdassa %s, piste %d/%d" % [mp.position.round(), i, pts.size()])
			if i == pts.size() - 1 and p.distance_to(pts[i]) < 14.0:
				break  # perillä riittävän lähellä
			# Jumi: seuraavaan reittipisteeseen.
			var nx: Vector2 = pts[mini(i + 1, pts.size() - 1)]
			_place_mopo(pts[i], (nx - pts[i]).normalized() if nx != pts[i] else d)
			if not panning:
				mp.activate_camera()
			still = 0.0
			i += 1
	while absf(mp.speed) > 0.3:
		mp.autopilot = Vector2(-1.0, 0.0)
		await get_tree().process_frame
	mp.autopilot = Vector2(0.0, 0.0)
	mp.speed = 0.0
	if panning:
		_ride_cam()


## Ohiajokamera: reitin varteen 35 m ennen pysähdystä, 5 m sivuun (puoli, jossa ei ole taloa), 1,8 m korkeudelle.
func _side_cam(r: PackedVector2Array) -> Array:
	var total := _route_len(r)
	if total < 60.0:
		return []
	var want := total - 35.0
	var s := 0.0
	for i in r.size() - 1:
		var d: float = r[i].distance_to(r[i + 1])
		if s + d >= want:
			var dir: Vector2 = (r[i + 1] - r[i]).normalized()
			var p: Vector2 = r[i].lerp(r[i + 1], (want - s) / maxf(d, 0.01))
			for sd: float in [5.5, -5.5, 8.0, -8.0]:
				var c := p + dir.orthogonal() * sd + dir * 6.0
				if k._no_building(c, 1.5):
					return [p, c, 1.8, ""]
			return []
		s += d
	return []


## Esteet edessä: x = vasen säde (0..1, 1 = lähellä), y = oikea, z = suoraan edessä etäisyys (m).
func _avoid() -> Vector3:
	var space := mp.get_world_3d().direct_space_state
	var o := mp.global_position + Vector3(0, 0.7, 0)
	var fwd := -mp.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var res := Vector3(0, 0, INF)
	for s in 3:
		var dir := fwd.rotated(Vector3.UP, [0.4, -0.4, 0.0][s])
		var q := PhysicsRayQueryParameters3D.create(o, o + dir * 7.0, 1, [mp.get_rid()])
		var hit := space.intersect_ray(q)
		if hit.is_empty() or absf((hit.normal as Vector3).y) > 0.6:
			continue
		var dd: float = o.distance_to(hit.position)
		if s == 0:
			res.x = 1.0 - dd / 7.0
		elif s == 1:
			res.y = 1.0 - dd / 7.0
		else:
			res.z = dd
	return res


## Pysähdyspaikka paikan c edessä: lähin ajokatu.
func _stop_for(c: Vector2) -> Vector2:
	return k.nearest_street(c, true)[0]


## Pysähdys: aja kadulle paikan c kohdalle ja kuvaa se kiertäen. o: {r, h, look, sweep(°), secs, r1, h1, az(°, valinnainen),
## stop (2D, valinnainen), pan (valinnainen), extra (lisäkuvat: Array of Callable)}.
func _visit(name: String, c: Vector2, o: Dictionary) -> void:
	var stop: Vector2 = o.get("stop", _stop_for(c))
	var leg := _plan_leg(stop, true, o.get("leg", LEG_MAX))
	var pan: Array = o.get("pan", [])
	if o.get("ohi", false) and pan.is_empty():
		pan = _side_cam(leg)
	await _drive(leg, pan)
	var az: float = deg_to_rad(o.az) if o.has("az") else (float(o.az_rad) if o.has("az_rad") else atan2(stop.y - c.y, stop.x - c.x))
	_caption(name)
	await _orbit(c, o.get("r", 30.0), o.get("h", 10.0), o.get("look", 4.0), az, deg_to_rad(o.get("sweep", 60.0)), o.get("secs", 6.0),
		o.get("r1", -1.0), o.get("h1", -1.0))
	for ex: Callable in o.get("extra", []):
		await ex.call()
	_ride_cam()
	print("MV käyty %s (kuva %d, aika %.0f s)" % [name, shot_n, frame_n / 30.0])


func _count() -> void:
	frame_n += 1


func run() -> void:
	main.clock_min = 11.0 * 60.0
	main._ensure_kajaani()
	k = main.kajaani
	k.ensure_built()
	main._enter_kajaani()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot_path = a.substr(7)
	if "--mv=paikat" in OS.get_cmdline_user_args():
		_print_places()
		return
	if "--mv=tarkista" in OS.get_cmdline_user_args():
		await _check()
		return
	get_tree().process_frame.connect(_count)
	main._msg.modulate.a = 0.0  # pelin omat viestit pois kuvasta
	main._hud.visible = false
	main.trailer_safe = true
	main._env.fog_depth_begin = 450.0
	main._env.fog_depth_end = 2600.0
	# Autot jarruttavat mopolle, mutta osuma ei kaada kuskia (video).
	for car: Node in k.cars:
		for cn: Dictionary in car.hit.get_connections():
			car.hit.disconnect(cn.callable)
	# Seinäosuma ei pudota kuskia selästä (autopilotti hipaisee välillä reunakiveä tai pylvästä).
	for cn: Dictionary in k.mopo.crashed.get_connections():
		k.mopo.crashed.disconnect(cn.callable)
	var lay := CanvasLayer.new()
	lay.layer = 120
	add_child(lay)
	black = ColorRect.new()
	black.color = Color(0.02, 0.02, 0.03)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	lay.add_child(black)
	cap = Label.new()
	cap.anchor_top = 1.0
	cap.anchor_bottom = 1.0
	cap.offset_left = 36
	cap.offset_top = -78
	cap.offset_bottom = -34
	cap.add_theme_font_size_override("font_size", 30)
	cap.add_theme_color_override("font_color", Color(1.0, 0.9, 0.62))
	cap.add_theme_constant_override("outline_size", 9)
	cap.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	lay.add_child(cap)
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.far = 5000.0
	add_child(cam)
	mp = k.mopo
	await _frames(60)
	main._hud.visible = false

	# 1. Asema: kamera laskeutuu aseman edustalle, mopo odottaa parkissa.
	var a: Vector3 = k.spots.asema[0]
	var st: Vector2 = _bld_center(Vector2(a.x, a.z))
	var park := Vector2(k.mopo_park.x, k.mopo_park.z)
	var outv := (park - st).normalized()
	var side := outv.orthogonal()
	_caption("Kajaanin rautatieasema")
	var fade := create_tween()
	fade.tween_property(black, "modulate:a", 0.0, 1.2)
	await _fly(Vector3(st.x + outv.x * 90 + side.x * 40, 45, st.y + outv.y * 90 + side.y * 40),
		Vector3(park.x + outv.x * 9 + side.x * 5, 2.2, park.y + outv.y * 9 + side.y * 5),
		Vector3(st.x, 6, st.y), Vector3(park.x, 1.0, park.y), 8.0)
	black.visible = false
	k._mopo_on()
	_ride_cam()
	await _frames(20)

	# 2. Linja-autoasema ja Mantan Grilli.
	await _visit("Linja-autoasema ja Mantan Grilli", Vector2(-435.5, -249.8), {"r": 48.0, "h": 15.0, "look": 2.0, "sweep": 80.0,
		"secs": 8.0, "r1": 30.0, "h1": 7.0})
	# 4. Ortodoksinen kirkko ja Kajaanin kirkko.
	await _visit("Kristuksen kirkastumisen kirkko", Vector2(-571.8, -468.5), {"r": 30.0, "h": 8.0, "look": 7.0, "sweep": 70.0, "secs": 7.0})
	await _visit("Kajaanin kirkko", Vector2(-462.0, -564.8), {"r": 48.0, "h": 12.0, "look": 12.0, "sweep": 90.0, "secs": 8.0, "ohi": true})
	# 5. Kauppakatu itään: Hotelli Valjus ja Anttila, teatteri, tori ja Brahe.
	await _visit("Kauppatori", Vector2(-163.0, -500.0), {"r": 55.0, "h": 24.0, "look": 0.0, "sweep": 90.0, "secs": 8.0,
		"r1": 38.0, "h1": 12.0, "ohi": true})
	await _visit("Kaupunginteatteri", Vector2(-212.8, -475.1), {"r": 34.0, "h": 8.0, "look": 7.0, "sweep": 60.0, "secs": 6.0})
	await _visit("Pietari Brahe", Vector2(-109.6, -532.7), {"r": 7.5, "h": 2.4, "look": 2.6, "sweep": 70.0, "secs": 5.0})
	# 6. Koivukoski ja Eino Leino.
	# Koivukoski kuvataan Rantapuistosta ilmasta (pysähdys padon kohdalle vei mopon rantanurmelle).
	await _visit("Eino Leino, Rantapuisto", Vector2(-216.6, -783.8), {"r": 7.5, "h": 2.4, "look": 2.4, "sweep": 70.0, "secs": 5.0,
		"extra": [func() -> void:
			_caption("Koivukosken pato")
			await _orbit(Vector2(-105.0, -705.0), 75.0, 38.0, 0.0, atan2(-783.8 + 705.0, -216.6 + 105.0), deg_to_rad(70.0), 7.0)]})
	# 7. Kauppakatu länteen: Pekka Heikkisen leipomo ja Seurahuone, Kapteenin Kulma.
	await _visit("Seurahuone ja Pekka Heikkisen leipomo", Vector2(-300.0, -690.0), {"r": 34.0, "h": 9.0, "look": 6.0, "sweep": 70.0, "secs": 7.0})
	var kd: Vector3 = k.spots.kapteeni[0]
	var kpc := Vector2(kd.x, kd.z)
	var kb := _bld_center(kpc)
	await _visit("Kapteenin Kulma", kpc, {"r": 17.0, "h": 3.5, "look": 3.5, "sweep": 60.0, "secs": 6.0, "az_rad": atan2(kpc.y - kb.y, kpc.x - kb.x), "ohi": true})
	await _visit("Kauppakatu 17", Vector2(-386.5, -793.3), {"r": 22.0, "h": 6.0, "look": 7.0, "sweep": 60.0, "secs": 5.0})
	# 8. Raatihuoneentori: Raatihuone ja Domino, Pitkä Taneli.
	await _visit("Raatihuone ja Domino", Vector2(-504.6, -778.5), {"r": 40.0, "h": 11.0, "look": 6.0, "sweep": 80.0, "secs": 8.0, "leg": 45.0})
	await _visit("Pitkä Taneli", Vector2(-441.0, -808.6), {"r": 18.0, "h": 4.0, "look": 3.0, "sweep": 60.0, "secs": 5.0, "ohi": true})
	# 9. Lönnrot, Linnansilta, rauniot ja Ämmäkoski.
	await _visit("Elias Lönnrot", Vector2(-379.3, -922.9), {"r": 7.5, "h": 2.4, "look": 2.6, "sweep": 70.0, "secs": 4.5})
	var lin: Vector3 = k.spots.linna[0]
	var lc := Vector2(lin.x, lin.z)
	await _visit("Kajaanin linnan rauniot", lc, {"r": 75.0, "h": 32.0, "look": 2.0, "sweep": 120.0, "secs": 10.0, "r1": 40.0, "h1": 12.0,
		"extra": [func() -> void:
			_caption("Ämmäkosken voimala ja Tervakanava")
			await _orbit(Vector2(-400.0, -1085.0), 120.0, 55.0, 0.0, atan2(lc.y + 1085.0, lc.x + 400.0), deg_to_rad(80.0), 8.0)]})
	# 10. Kirjasto ja Karolineburg.
	# Sisäänkäynti lounaisseinällä (kajaani.gd _build_kirjasto_ovi): kamera lounaasta.
	var kj := Vector2(-559.2, -1009.9) + Vector2(-0.686, -0.728) * 4.0
	await _visit("Kaupunginkirjasto", kj, {"r": 24.0, "h": 4.0, "look": 5.0, "sweep": 60.0, "secs": 6.0, "az": 136.7})
	await _visit("Karolineburgin kartano", Vector2(-368.6, -1253.2), {"r": 36.0, "h": 10.0, "look": 5.0, "sweep": 70.0, "secs": 7.0, "ohi": true})
	# 11. Loppu: kamera nousee ilmaan, kaupunki ja joki, länsilaidalla paperitehtaan piiput.
	var mpp := Vector2(mp.position.x, mp.position.z)
	_caption("")
	await _fly(Vector3(mpp.x + 8, 3, mpp.y + 8), Vector3(mpp.x + 120, 160, mpp.y + 260), Vector3(mpp.x, 1, mpp.y),
		Vector3(-900, 0, -1300), 12.0)
	black.visible = true
	black.modulate.a = 0.0
	var f2 := create_tween()
	f2.tween_property(black, "modulate:a", 1.0, 1.5)
	await _frames(60)
	print("MV valmis: %d kuvaa, %.0f s" % [shot_n, frame_n / 30.0])


func _print_places() -> void:
	for id in k.spots:
		print("PAIKKA spot %s %s" % [id, k.spots[id][0]])
	for lp in k.legend_places:
		print("PAIKKA legenda %s %s ulos %s" % [lp[0], lp[1], lp[2]])


## Tarkistus (--mv=tarkista): katuvalot ajoradalla (TESTI VIKA) ja piippukatot sivusta katon tasalta (kuvat).
func _check() -> void:
	main._hud.visible = false
	main._msg.modulate.a = 0.0
	await _frames(30)
	var bad := 0
	for t: Transform3D in k._lamps:
		var p := Vector2(t.origin.x, t.origin.z)
		if k._on_carriageway(p, 0.0):
			bad += 1
			print("MV valo ajoradalla %s" % p.round())
	print("MV katuvaloja %d, ajoradalla %d" % [k._lamps.size(), bad])
	if bad > 0:
		print("TESTI VIKA %d katuvaloa ajoradalla" % bad)
	cam = Camera3D.new()
	cam.fov = 50.0
	cam.far = 3000.0
	add_child(cam)
	cam.current = true
	for c: Array in [["teatteri", Vector2(-212.8, -475.1)], ["leipomo", Vector2(-274.0, -700.7)], ["lahetyskoti", Vector2(-319.8, -81.2)],
			["satamakatu2", Vector2(-966.1, -1071.5)], ["raatihuone", Vector2(-504.6, -778.5)]]:
		var ctr: Vector2 = c[1]
		var ry: float = k.roof_y(ctr, k.h(ctr.x, ctr.y) + 8.0)
		for az: float in [0.3, 1.9, 3.5]:
			var q := ctr + Vector2(cos(az), sin(az)) * 32.0
			cam.global_position = k.to_global(Vector3(q.x, ry + 1.0, q.y))
			cam.look_at(k.to_global(Vector3(ctr.x, ry - 1.0, ctr.y)), Vector3.UP)
			_fog_for(cam.global_position)
			await _frames(4)
			await _vshot_named("%s_%d" % [c[0], int(az * 10)])
	print("MV tarkistus valmis")


func _vshot_named(tag: String) -> void:
	if shot_path == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shot_path.replace(".png", "_" + tag + ".png"))
