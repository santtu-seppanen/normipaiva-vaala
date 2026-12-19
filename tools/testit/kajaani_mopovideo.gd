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
		# Viimeinen piste (pysähdys): jos mopo jää reunakiveä, ajoalueen reunaa tai estettä vasten alle 30 m:n päähän, se on
		# perillä heti, ettei videossa näy 1,5 s:n seisontaa pelikamerassa eikä siirtoa ennen kiertokuvaa (V-92).
		if last and still > 0.2 and p.distance_to(pts[i]) < 30.0:
			print("MV perillä %.1f m ennen pistettä %s" % [p.distance_to(pts[i]), mp.position.round()])
			break
		if still > 1.5:
			print("MV jumi kohdassa %s, piste %d/%d, %.0f m" % [mp.position.round(), i, pts.size(), p.distance_to(pts[i])])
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
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--mv=laser="):
			_laser_vrt(arg.substr(11))
			return
	if "--mv=kyltit" in OS.get_cmdline_user_args():
		await _kyltit()
		return
	if "--mv=teatteri" in OS.get_cmdline_user_args():
		await _teatteri()
		return
	if "--mv=puut" in OS.get_cmdline_user_args():
		await _puut()
		return
	if "--mv=talot" in OS.get_cmdline_user_args():
		await _talot()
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
	# 7. Kauppakatu länteen: Pekka Heikkisen leipomo ja Seurahuone.
	await _visit("Seurahuone ja Pekka Heikkisen leipomo", Vector2(-300.0, -690.0), {"r": 34.0, "h": 9.0, "look": 6.0, "sweep": 70.0, "secs": 7.0})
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


## Talot maan sisällä (--mv=talot): seinän vierestä (0,6 m ulkona, 1 m välein) maaston korkein kohta verrattuna talon
## lattiaan (alin nurkka, kuten _build_buildings). Tulostaa pahimmat ja kuvaa kuusi pahinta.
func _talot() -> void:
	main._hud.visible = false
	main._msg.modulate.a = 0.0
	var rows: Array = []
	var gr: Rect2 = k.grid_rect().grow(-6.0)
	for bd: Dictionary in k.data.buildings:
		var id := int(bd.id)
		if id in k.CUSTOM:
			continue
		var pts: PackedVector2Array = k._pts(bd.pts)
		if pts.size() < 3 or not gr.has_point(pts[0]) or absf(k._poly_area(pts)) < 6.0:
			continue
		var lo := INF
		var hi := -INF
		for q in pts:
			lo = minf(lo, k.h(q.x, q.y))
			hi = maxf(hi, k.h(q.x, q.y))
		var cen := Vector2.ZERO
		for q in pts:
			cen += q
		cen /= pts.size()
		var mx := -INF
		var mxp := Vector2.ZERO
		var mn := INF
		var mnp := Vector2.ZERO
		for i in pts.size():
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[(i + 1) % pts.size()]
			var L := a.distance_to(b)
			var n := maxi(1, int(L))
			var out := (b - a).normalized().orthogonal()
			if Geometry2D.is_point_in_polygon((a + b) / 2.0 + out * 0.3, pts):
				out = -out
			for j in n + 1:
				var q := a.lerp(b, float(j) / n) + out * 0.6
				var hq: float = k.h(q.x, q.y)
				if hq > mx:
					mx = hq
					mxp = q
				if hq < mn:
					mn = hq
					mnp = q
		var ez := float(bd.get("ez", 0.0))
		rows.append([mx - lo, id, str(bd.addr), lo, hi, mx, mxp, ez - lo if ez > 0.0 else -1.0, cen, absf(k._poly_area(pts)), mnp])
	rows.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--mv-idt="):  # vain nämä talot kuviin (vertailu ennen ja jälkeen)
			var want := Array(arg.substr(9).split(",")).map(func(t: String) -> int: return int(t))
			var keep: Array = []
			for w: int in want:
				for r: Array in rows:
					if r[1] == w:
						keep.append(r)
			rows = keep
	var over := [0, 0, 0]
	for r: Array in rows:
		for t in 3:
			if r[0] > [1.0, 2.0, 3.0][t]:
				over[t] += 1
	print("MVT taloja %d, maa seinän vieressä yli lattian: >1 m %d, >2 m %d, >3 m %d" % [rows.size(), over[0], over[1], over[2]])
	for r: Array in rows.slice(0, 40):
		print("MVT %.1f m  id %d  %s  nurkat %.1f..%.1f  maa max %.1f kohdassa %s  laser räystäs-lattia %.1f  ala %.0f" % [r[0], r[1], r[2], r[3], r[4], r[5], r[6].round(), r[7], r[9]])
	cam = Camera3D.new()
	cam.fov = 55.0
	cam.far = 3000.0
	add_child(cam)
	cam.current = true
	await _frames(20)
	for r: Array in rows.slice(0, 8):
		var c: Vector2 = r[8]
		for side in 2:
			var mp2: Vector2 = r[6] if side == 0 else r[10]
			var dir := (mp2 - c).normalized()
			var q := mp2 + dir * 16.0 + dir.orthogonal() * 7.0
			cam.global_position = k.to_global(Vector3(q.x, k.h(q.x, q.y) + 2.0, q.y))
			cam.look_at(k.to_global(Vector3(mp2.x, k.h(mp2.x, mp2.y) + 2.0, mp2.y)), Vector3.UP)
			_fog_for(cam.global_position)
			await _frames(4)
			await _vshot_named("talo_%d_%s" % [r[1], ["yla", "ala"][side]])
	print("MVT valmis")


## Laservertailu (--mv=laser=<laser_maa.json>, scratchpadin laser_maa.py): laserin maanpinta (luokka 2) talon nurkissa ja
## seinän vierellä vs. pelin maasto h() samoissa pisteissä ja talon lattia (alin nurkka, _build_buildings).
func _laser_vrt(path: String) -> void:
	var js: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var rows: Array = []
	var dh_all: Array = []
	for bd: Dictionary in k.data.buildings:
		var id := int(bd.id)
		if id in k.CUSTOM or not js.has(str(id)):
			continue
		var pts: PackedVector2Array = k._pts(bd.pts)
		if pts.size() < 3 or not k.grid_rect().grow(-6.0).has_point(pts[0]):
			continue
		var L: Dictionary = js[str(id)]
		var floor_g := INF
		for q in pts:
			floor_g = minf(floor_g, k.h(q.x, q.y))
		var lc := INF
		var lc_hi := -INF
		for v in L.nurkat:
			if v != null:
				lc = minf(lc, float(v))
				lc_hi = maxf(lc_hi, float(v))
		var g_max := -INF
		var l_max := -INF
		var dsum := 0.0
		var dmax := 0.0
		var n := 0
		for r: Array in L.rengas:
			var q := Vector2(r[0], r[1])
			if Geometry2D.is_point_in_polygon(q, pts):
				continue
			var hg: float = k.h(q.x, q.y)
			var hl := float(r[2])
			g_max = maxf(g_max, hg)
			l_max = maxf(l_max, hl)
			dsum += hg - hl
			dmax = maxf(dmax, absf(hg - hl))
			n += 1
		if n == 0 or lc == INF:
			continue
		dh_all.append(dsum / n)
		# [pelin hautautuminen, laserin oma (maa seinän vieressä - alin nurkka), keskim. maasto - laser, max |ero|, id, osoite, nurkkien vaihtelu peli, laser]
		var ghi := -INF
		for q in pts:
			ghi = maxf(ghi, k.h(q.x, q.y))
		rows.append([g_max - floor_g, l_max - lc, dsum / n, dmax, id, str(bd.addr), ghi - floor_g, lc_hi - lc, absf(k._poly_area(pts))])
	print("MVL ruudukko %s solu %.1f" % [k.grid_rect(), k._cell])
	for pid in [825957232, 532271583, 825957183, 1512211632, 532271653]:
		var Lq: Dictionary = js[str(pid)]
		for r: Array in Lq.rengas.slice(0, Lq.rengas.size(), maxi(1, Lq.rengas.size() / 6)):
			var q := Vector2(r[0], r[1])
			print("MVL  %d %s peli %.1f laser %.1f koodi %d vesi %s" % [pid, q.round(), k.h(q.x, q.y), float(r[2]), k.code_at(q.x, q.y), k.is_water(q.x, q.y)])
	dh_all.sort()
	print("MVL taloja %d; maasto - laser seinien vierellä: mediaani %.2f m, 5 %% %.2f, 95 %% %.2f" % [rows.size(), dh_all[dh_all.size() / 2],
		dh_all[int(dh_all.size() * 0.05)], dh_all[int(dh_all.size() * 0.95)]])
	var cnt := {"maasto": 0, "asetus": 0, "molemmat": 0}
	for r: Array in rows:
		if r[0] < 1.0:
			continue
		var terrain_bad: bool = r[3] > 1.5
		var real_slope: bool = r[1] > 1.0
		var key := "maasto" if terrain_bad and not real_slope else ("asetus" if real_slope and not terrain_bad else "molemmat")
		cnt[key] += 1
	print("MVL hautautuneet (>1 m): maasto väärin %d, oikea rinne (asetus) %d, molemmat %d" % [cnt.maasto, cnt.asetus, cnt.molemmat])
	rows.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	for r: Array in rows.slice(0, 45):
		print("MVL peli %.1f  laser %.1f  maasto-laser ka %+.1f max %.1f  nurkat peli %.1f laser %.1f  id %d %s ala %.0f" % [r[0], r[1], r[2], r[3], r[6], r[7], r[4], r[5], r[8]])


func _plates(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Node3D and c.has_meta("width") and c.has_meta("height"):
			out.append(c)
		_plates(c, out)


func _plate_text(pl: Node3D) -> String:
	for c in pl.get_children():
		if c is Label3D:
			return (c as Label3D).text.replace("\n", "")
	return "?"


## Kyltit ja markiisit (--mv=kyltit): markiisin alareuna maasta (vika alle 2,1 m), kyltti irti seinästä (lähin seinä
## yli 0,6 m vaakasuunnissa), kyltti maassa, ja kyltti markiisin takana (kyltin alareuna markiisin yläreunan alla samalla
## seinällä). Tulostaa vikarivit ja kuvaa ne.
func _kyltit() -> void:
	main._hud.visible = false
	main._msg.modulate.a = 0.0
	await _frames(10)
	var space := k.get_world_3d().direct_space_state
	# Markiisit: [paikka (paikallinen), ulos (2D), yläreuna seinällä, alareuna]
	var awns: Array = []
	var low := 0
	for arr: Array in k._awnings:
		for xf: Transform3D in arr:
			var o3: Vector3 = xf.basis * Vector3(0, 0, 1)
			var o := Vector2(o3.x, o3.z).normalized()
			var lo_y: float = (xf * Vector3(0, -0.12 - 0.15, 0.68 + 0.06)).y
			var top_y: float = (xf * Vector3(0, 0.02, -0.675)).y
			var edge: Vector3 = xf * Vector3(0, 0, 0.675)
			var g: float = k.h(edge.x, edge.z)
			awns.append([xf.origin, o, top_y, lo_y])
			if lo_y - g < 2.1:
				low += 1
				if low <= 25:
					print("MVK markiisi matala %.2f m maasta kohdassa %s" % [lo_y - g, Vector2(xf.origin.x, xf.origin.z).round()])
	print("MVK markiiseja %d, alle 2,1 m maasta %d" % [awns.size(), low])
	var pls: Array = []
	_plates(k, pls)
	var bad: Array = []
	var road_names := {}
	for r: Dictionary in k.data.roads:
		road_names[str(r.name)] = true
	for pl: Node3D in pls:
		if not pl.is_visible_in_tree():
			continue
		var t0 := _plate_text(pl)
		if road_names.has(t0) or t0.length() <= 2:
			continue  # katunimikyltit tolpissa ja laiturinumerot
		# Tarkoituksella irti seinästä: kuistin friisi, katoksen otsa, kattokyltit, tolpat ja omat rakennukset ilman
		# törmäyskappaletta (asema, kirjasto, linja-autoasema, grillikoju).
		if t0 in ["KANSANLÄHETYS", "KAUPUNGINTALO", "hotelli VALJUS", "KAJAANI", "KAJAANIN LINNA1604–1716", "TERVAKANAVA",
				"TAKSI", "Hoikankangas · Kainuun prikaati", "KAUPUNGINKIRJASTO", "LINJA-AUTOASEMA", "MATKAHUOLTO"] \
				or t0.begins_with("GRILLI"):
			continue
		var gp: Vector3 = pl.global_position
		var lp: Vector3 = k.to_local(gp)
		var txt := _plate_text(pl)
		var hh := float(pl.get_meta("height"))
		var ww := float(pl.get_meta("width"))
		var fwd: Vector3 = pl.global_transform.basis.z.normalized()
		# Lähin seinä vaakasuunnissa (kyltin normaali ja sivut).
		var dmin := INF
		for dir: Vector3 in [fwd, -fwd, pl.global_transform.basis.x.normalized(), -pl.global_transform.basis.x.normalized()]:
			var q := PhysicsRayQueryParameters3D.create(gp, gp + dir * 3.0, 1)
			var hit := space.intersect_ray(q)
			if not hit.is_empty() and absf((hit.normal as Vector3).y) < 0.5:
				dmin = minf(dmin, gp.distance_to(hit.position))
		var g: float = k.h(lp.x, lp.z)
		var why: Array = []
		if dmin > 0.7 and lp.y - hh / 2.0 - g > 1.0:
			why.append("irti seinästä %.1f m" % dmin if dmin < INF else "ei seinää 3 m sisällä")
		if lp.y - hh / 2.0 < g - 0.05:
			why.append("maassa %.2f" % (lp.y - hh / 2.0 - g))
		var o2 := Vector2(fwd.x, fwd.z)
		for aw: Array in awns:
			var ap: Vector3 = aw[0]
			var ao: Vector2 = aw[1]
			if absf(ao.dot(o2)) < 0.9:
				continue
			var rel := Vector2(lp.x - ap.x, lp.z - ap.z)
			var along := absf(rel.dot(ao.orthogonal()))
			var depth := rel.dot(ao)  # kyltti seinällä: n. -0,5 (markiisin keskikohta 0,62 ulkona)
			if along < 1.5 + ww / 2.0 and depth < 0.0 and depth > -1.2 and lp.y - hh / 2.0 < float(aw[2]) - 0.02 and lp.y + hh / 2.0 > float(aw[3]):
				why.append("markiisin takana (alareuna %.2f, markiisin yläreuna %.2f)" % [lp.y - hh / 2.0, aw[2]])
				break
		if not why.is_empty():
			bad.append([txt, lp, why, pl])
	print("MVK kylttejä %d, vikoja %d" % [pls.size(), bad.size()])
	for b: Array in bad:
		print("MVK kyltti '%s' %s: %s" % [b[0], Vector2(b[1].x, b[1].z).round(), ", ".join(b[2])])
	if bad.size() > 0:
		print("TESTI VIKA %d kylttiä väärin" % bad.size())
	if low > 0:
		print("TESTI VIKA %d markiisia alle 2,1 m" % low)
	cam = Camera3D.new()
	cam.fov = 50.0
	cam.far = 2000.0
	add_child(cam)
	cam.current = true
	for c in main.get_children():  # päiväkirja ym. käyttöliittymä pois kuvista
		if c is CanvasLayer:
			c.visible = false
	# Korjatut (2026-12-01): markiisin takana ja lyhyen seinän ohi ilmassa.
	for pl: Node3D in pls:
		var tt := _plate_text(pl)
		if tt in ["SEURAHUONE", "ROSIS CLUB", "DOMINO", "PEKKA HEIKKINEN & KUMPP."]:
			var f2: Vector3 = pl.global_transform.basis.z.normalized()
			cam.global_position = pl.global_position + f2 * 10.0 + pl.global_transform.basis.x * 3.0 - Vector3(0, 2.0, 0)
			cam.look_at(pl.global_position - Vector3(0, 0.8, 0), Vector3.UP)
			_fog_for(cam.global_position)
			await _frames(3)
			await _vshot_named("korjattu_%s" % tt.left(8).replace(" ", "_"))
	for i in mini(bad.size(), 12):
		var pl: Node3D = bad[i][3]
		var f: Vector3 = pl.global_transform.basis.z.normalized()
		cam.global_position = pl.global_position + f * 9.0 + pl.global_transform.basis.x * 2.0 - Vector3(0, 1.2, 0)
		cam.look_at(pl.global_position, Vector3.UP)
		_fog_for(cam.global_position)
		await _frames(3)
		await _vshot_named("kyltti_%02d" % i)


## Teatteri Commons-kuvien suunnista (--mv=teatteri): KajaaniTheatre01 (Kauppakadun julkisivu kadun toiselta puolelta,
## torni oikealla), KajaaniTheatre02 (risteyksestä Pohjolankadun puoli, torni vasemmalla) ja lähikuvat tornin ympäriltä.
func _teatteri() -> void:
	main._hud.visible = false
	main._msg.modulate.a = 0.0
	for c in main.get_children():
		if c is CanvasLayer:
			c.visible = false
	var far0 := Vector2(-184.2, -467.4)
	var cor0 := Vector2(-213.0, -498.7)
	var fd := (cor0 - far0).normalized()
	var bi: int = k._bld_ids.find(-611)
	var pts: PackedVector2Array = k._bld_polys[bi]
	var fo := Vector2(fd.y, -fd.x)
	if Geometry2D.is_point_in_polygon((cor0 + far0) / 2.0 + fo * 0.3, pts):
		fo = -fo
	print("MVTE teatteri pohja %s" % [pts])
	print("MVTE ovet %s, kulma %s, ulos %s, pitkin %s" % [k._teatteri_ovet(pts), cor0, fo, fd])
	var ef: Array = k._edge_facing(pts, "Kauppakatu")
	var kp: Dictionary = k.BUILDING_LOOKS[-611].kuisti
	var em: Vector2 = ef[0]
	var eo: Vector2 = ef[1]
	var kc: Vector2 = em + eo.orthogonal() * float(kp.x)
	print("MVTE kauppakadun seinä keskellä %s (kaukaisesta päästä %.1f m), pituus %.1f, ulos %s; kuistin keskus %s = %.1f m kaukaisesta päästä, leveys %.1f" % [em, em.distance_to(far0), ef[2], eo, kc, (kc - far0).dot(fd), kp.w])
	for i in pts.size():
		var a2: Vector2 = pts[i]
		var b2: Vector2 = pts[(i + 1) % pts.size()]
		var o2 := (b2 - a2).normalized().orthogonal()
		if Geometry2D.is_point_in_polygon((a2 + b2) / 2.0 + o2 * 0.3, pts):
			o2 = -o2
		print("MVTE seinä %d %s-%s %.1f m: lähin %s / auto %s" % [i, a2.round(), b2.round(), a2.distance_to(b2), k.nearest_street((a2 + b2) / 2.0 + o2 * 2.0, false).slice(1), k.nearest_street((a2 + b2) / 2.0 + o2 * 2.0, true).slice(1)])
	var ef2: Array = k._edge_facing(pts, "Lönnrotinkatu")
	if not ef2.is_empty():
		var kp2: Dictionary = k.BUILDING_LOOKS[-611].kuisti2
		var kc2: Vector2 = (ef2[0] as Vector2) + (ef2[1] as Vector2).orthogonal() * float(kp2.x)
		print("MVTE pohjolankadun seinä %s pituus %.1f, pääty keskellä %.1f m kulmasta" % [ef2[0], ef2[2], kc2.distance_to(cor0)])
	for dq: Vector2 in k._teatteri_ovet(pts):
		print("MVTE ovi %.1f m kaukaisesta päästä" % (dq - far0).dot(fd))
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.far = 2000.0
	add_child(cam)
	cam.current = true
	clock_set()
	await _frames(20)
	var shots := [
		["kuva01", far0 + fd * 30.0 + fo * 26.0, 1.7, far0 + fd * 21.0, 4.0],
		["suoraan", far0 + fd * 22.0 + fo * 24.0, 1.7, far0 + fd * 20.0, 4.5],
		["kuva02", cor0 + fd * 16.0 + fo * 14.0 - fd.orthogonal() * 0.0, 1.7, cor0 - fo * 16.0, 4.0],
		["torni_kauppakatu", cor0 + fo * 9.0 - fd * 6.0, 1.7, cor0, 3.0],
		["torni_pohjolankatu", cor0 - fo * 7.0 + fd * 8.0, 1.7, cor0, 3.0],
		["torni_kulmasta", cor0 + (fo + fd).normalized() * 8.0, 1.7, cor0, 3.0],
		["ylhaalta", (cor0 + far0) / 2.0 + fo * 20.0 + fd * 10.0, 30.0, (cor0 + far0) / 2.0 - fo * 8.0, 0.0],
		["lahi_kulma", cor0 + (fo + fd).normalized() * 4.5, 1.6, cor0, 1.8],
		["lahi_kauppakatu", cor0 + fo * 4.0 - fd * 3.0, 1.6, cor0 - fd * 1.0, 1.8],
		["lahi_pohjolankatu", cor0 + fd * 4.0 - fo * 3.0, 1.6, cor0 - fo * 1.0, 1.8],
	]
	for sh: Array in shots:
		var p: Vector2 = sh[1]
		var t: Vector2 = sh[3]
		cam.global_position = k.to_global(Vector3(p.x, k.h(p.x, p.y) + float(sh[2]), p.y))
		cam.look_at(k.to_global(Vector3(t.x, k.h(t.x, t.y) + float(sh[4]), t.y)), Vector3.UP)
		_fog_for(cam.global_position)
		await _frames(4)
		await _vshot_named("teatteri_" + str(sh[0]))
	print("MVTE valmis")


func clock_set() -> void:
	main.clock_min = 12.0 * 60.0


## Puut rakenteiden läpi (--mv=puut): puu sillalla tai sen alla, ajoradalla, talon sisällä tai vedessä (laserpuut,
## kajaani_puut.py rajaa leivonnassa kadut mutta ei siltoja eikä pelin omia rakenteita). Tulostaa määrät ja kuvaa.
func _puut() -> void:
	main._hud.visible = false
	for c in main.get_children():
		if c is CanvasLayer:
			c.visible = false
	var lf: Node = k.get_node_or_null("KajaaninPuut")
	if lf == null:
		print("TESTI VIKA puita ei löydy")
		return
	var a: PackedFloat32Array = lf.data_a
	var cnt := {"silta": 0, "ajorata": 0, "talo": 0, "vesi": 0, "rakenne": 0}
	var hits: Array = []
	var space := k.get_world_3d().direct_space_state
	for i in a.size() / 4:
		var y := a[i * 4 + 1]
		var th := a[i * 4 + 3]
		if y < -500.0 or th <= 0.0:
			continue
		var p := Vector2(a[i * 4], a[i * 4 + 2])
		var why := ""
		if k.on_bridge(Vector3(p.x, 0, p.y)):
			why = "silta"
		elif k._on_carriageway(p, 0.0):
			why = "ajorata"
		elif not k._no_building(p, 0.0):
			why = "talo"
		elif k.is_water(p.x, p.y):
			why = "vesi"
		else:
			# Rungon kohdalla jokin kiinteä rakenne (muuri, kaide, kansi) maan ja 3 m välillä.
			var g := k.to_global(Vector3(p.x, y + 0.3, p.y))
			var q := PhysicsRayQueryParameters3D.create(g + Vector3(0, 3.0, 0), g, 1)
			var hit := space.intersect_ray(q)
			if not hit.is_empty() and (hit.position as Vector3).y > g.y + 0.2:
				why = "rakenne"
		if why != "":
			cnt[why] += 1
			hits.append([why, p, th, y])
	print("MVP puita %d, läpi: %s" % [a.size() / 4, cnt])
	var lin: Vector3 = k.spots.linna[0]
	hits.sort_custom(func(u: Array, v: Array) -> bool: return (u[1] as Vector2).distance_to(Vector2(lin.x, lin.z)) < (v[1] as Vector2).distance_to(Vector2(lin.x, lin.z)))
	for hh: Array in hits.slice(0, 30):
		print("MVP %s %s pituus %.1f, linnasta %.0f m" % [hh[0], (hh[1] as Vector2).round(), hh[2], (hh[1] as Vector2).distance_to(Vector2(lin.x, lin.z))])
	var total := 0
	for v in cnt.values():
		total += v
	if total > 0:
		print("TESTI VIKA %d puuta rakenteen läpi" % total)
	cam = Camera3D.new()
	cam.fov = 55.0
	cam.far = 2000.0
	add_child(cam)
	cam.current = true
	# Linnansilta aina (ennen korjausta sillan alla 6 puuta kannen läpi): samat kuvakulmat kuin vikakuvissa.
	for li in 2:
		var lp2: Vector2 = [Vector2(-278.0, -1046.0), Vector2(-293.0, -1020.0)][li]
		var ly: float = k.h(lp2.x, lp2.y)
		cam.global_position = k.to_global(Vector3(lp2.x + 12.0, ly + 5.0, lp2.y + 9.0))
		cam.look_at(k.to_global(Vector3(lp2.x, ly + 3.0, lp2.y)), Vector3.UP)
		_fog_for(cam.global_position)
		await _frames(4)
		await _vshot_named("linnansilta_%d" % li)
	for i in mini(hits.size(), 8):
		var p: Vector2 = hits[i][1]
		var gy := float(hits[i][3])
		cam.global_position = k.to_global(Vector3(p.x + 14.0, gy + 11.0, p.y + 10.0))
		cam.look_at(k.to_global(Vector3(p.x, gy + 3.0, p.y)), Vector3.UP)
		_fog_for(cam.global_position)
		await _frames(4)
		await _vshot_named("puu_%02d_%s" % [i, hits[i][0]])
