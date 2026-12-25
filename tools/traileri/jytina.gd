extends "res://tools/traileri/traileri.gd"
## Jytinätraileri 2027: toimintaotokset ilman tekstejä (tekstit, leikkaus ja ääni: tools/traileri/jytina.py). Yksi osa
## kerrallaan: --tr-osa=<pako|saunapommi|pannu|mopopako|autopommi|hylky|lennokki|lennokki_peli|lennokki_vaala|sota_kentta|sota_tappelu|tarina_*>. Jokaisen otoksen ruudut tulostuvat riville
## "OTOS <nimi> <alku> <loppu>" (Movie Makerin ruutuina). Autot, mopo ja ajajat ovat pelin omia malleja, jotka kulkevat
## tien näytteitä pitkin; räjähdykset ovat scripts/rajahdys.gd:stä.

const Rajahdys := preload("res://scripts/rajahdys.gd")
const Vehicles := preload("res://scripts/vehicles.gd")
const Mopo := preload("res://scripts/mopo.gd")
const MopoMalli := preload("res://scripts/mopo_malli.gd")
const Ratsia := preload("res://scripts/ratsia.gd")
const Lennokki := preload("res://scripts/lennokki_malli.gd")
const Roiskeet := preload("res://scripts/roiskeet.gd")
const Lennonjohto := preload("res://tools/traileri/lennonjohto.gd")
const DT := 1.0 / FPS

var _tarina := false
var _tarina_nimi := ""
var _tarina_alku := 0


## Videon ruutunumero. Pelin ruudut, ei piirretyt: peitetty ikkuna (macOS) ei piirry itse, ja _piirra_peitossa piirtää sen.
var _siirto := 0


func _ruutu() -> int:
	return Engine.get_process_frames() - _siirto


func _piirra_peitossa() -> void:
	if not DisplayServer.window_can_draw():
		RenderingServer.force_draw(false)


func _cap(_t: String) -> void:
	pass


func _sub(_w: String, _t: String) -> void:
	pass


func _card(_t: String, _s: float, _s2 := "", _tag := "kortti") -> void:
	black.visible = true
	await _frames(4)


# --- Kulkijat: malli tien näytteillä ---------------------------------------------------------------------------------

class Kulkija:
	var n: Node3D
	var w: Node3D  # Vaala
	var t := 0.0
	var dir := 1.0
	var v := 18.0
	var kaista := 1.6
	var pyorat: Array = []
	var auto := true
	var huoju := 0.0
	var ika := 0.0
	var korkeus := 0.0

	## Näkyvän pinnan korkeus säteellä ylhäältä (näytteiden korkeus on asfaltin yllä: autot leijuivat).
	func _maa(p: Vector3) -> float:
		var g: Vector3 = w.to_global(Vector3(p.x, w.h(p.x, p.z), p.z))
		var q := PhysicsRayQueryParameters3D.create(g + Vector3.UP * 2.5, g + Vector3.DOWN * 3.0)
		var o: Dictionary = w.get_world_3d().direct_space_state.intersect_ray(q)
		if not o.is_empty():
			return w.to_local(o.position).y
		var ni: Array = w.nearest(p)
		if ni[0] >= 0 and ni[1] < 4.5:
			var u := clampi(ni[0], 1, w.road.size() - 2)
			return maxf(w.road_pos(u).y, w.h(p.x, p.z))
		return w.h(p.x, p.z)

	func paikka(tt: float, sivu: float) -> Vector3:
		var i := int(tt)
		var a: Vector3 = w.road_pos(i)
		var b: Vector3 = w.road_pos(i + 1)
		var d0: Vector3 = w.road_dir(i).lerp(w.road_dir(i + 1), tt - i).normalized() * dir
		var p := a.lerp(b, tt - i) + d0.cross(Vector3.UP) * sivu
		return p

	func askel(dt: float) -> void:
		ika += dt
		t += dir * v * dt / 2.0
		var s := kaista + sin(ika * 1.7) * huoju
		var p := paikka(t, s)
		var e := paikka(t + dir * 1.2, kaista + sin((ika + 2.4 / maxf(v, 1.0)) * 1.7) * huoju)
		var f := e - p
		f.y = 0.0
		p.y = _maa(p)
		korkeus = p.y if ika <= dt else lerpf(korkeus, p.y, 0.5)
		p.y = korkeus
		n.position = p
		n.rotation = Vector3(0, atan2(-f.x, -f.z), 0)
		if auto:
			n.rotation.z = -cos(ika * 1.7) * huoju * 0.035  # kori kallistuu ohjausliikkeessä
			n.position.y += absf(sin(ika * 23.0)) * 0.012
		else:
			n.rotation.z = cos(ika * 1.7) * huoju * 0.16
		for q in pyorat:
			q.rotation.x -= v * dt / 0.32


func _auto(vl: Node3D, malli: String, vari: Color, look := {}) -> Kulkija:
	var k := Kulkija.new()
	k.w = vl
	k.n = Node3D.new()
	vl.add_child(k.n)
	k.pyorat = Vehicles.henkiloauto(k.n, malli, vari)
	if look.is_empty():
		var ku := Vehicles.kuski(k.n, malli, Looks.player())
		if ku != null:
			Looks.add_cap(ku)
	elif look.has("height"):
		Vehicles.kuski(k.n, malli, look)
	k.n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_ajovalot(k.n)
	return k


var _vilkut: Array = []

func _poliisi(vl: Node3D) -> Kulkija:
	var k := Kulkija.new()
	k.w = vl
	k.n = Node3D.new()
	vl.add_child(k.n)
	k.pyorat = Vehicles.saab(k.n, Color.WHITE, "", true)
	Vehicles.kuski(k.n, "saab", Ratsia.COP)
	var sin := OmniLight3D.new()
	sin.light_color = Color(0.15, 0.35, 1.0)
	sin.omni_range = 16.0
	sin.position = Vector3(0, 2.0, 0)
	k.n.add_child(sin)
	_vilkut.append([Vehicles.police_lights(k.n), sin])
	k.n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_ajovalot(k.n)
	return k


func _ajovalot(n: Node3D) -> void:
	for sx in [-0.6, 0.6]:
		var s := SpotLight3D.new()
		s.light_color = Color(1.0, 0.92, 0.75)
		s.light_energy = 5.0
		s.spot_range = 32.0
		s.spot_angle = 26.0
		s.position = Vector3(sx, 0.65, -2.3)
		s.rotation.x = -0.06
		n.add_child(s)


func _mopoilija(vl: Node3D) -> Kulkija:
	var k := Kulkija.new()
	k.w = vl
	k.auto = false
	k.n = Node3D.new()
	vl.add_child(k.n)
	var vis := Node3D.new()
	k.n.add_child(vis)
	k.pyorat = Mopo.build_model(vis)
	var r := Mopo.make_rider(vis)
	k.n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	k.set_meta("rider", r)
	return k


func _vilkuta() -> void:
	var b := (frame_n / 5) % 2 == 0
	for v in _vilkut:
		for i in v[0].size():
			v[0][i].material_override = Vehicles.vilkku_mat((i == 0) == b)
		v[1].light_energy = 7.0 if b else 1.5
		v[1].position.x = -0.5 if b else 0.5


# --- Otos: joka ruudussa askel(t, i) ---------------------------------------------------------------------------------

var _tarina_t := 0.0

func _tarahda(t: float, voima: float) -> void:
	cam.global_position += Vector3(sin(t * 71.0), sin(t * 83.0 + 1.0), sin(t * 67.0 + 2.0)) * voima
	cam.rotate_object_local(Vector3.FORWARD, sin(t * 59.0) * voima * 0.25)


func _otos(nimi: String, kesto: float, askel: Callable, fov := 60.0) -> void:
	cam.current = true
	cam.fov = fov
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var n := int(kesto * FPS)
	black.visible = true
	for i in 3:  # asento valmiiksi mustan alla
		askel.call(0.0, 0)
		_vilkuta()
		await get_tree().process_frame
	black.visible = false
	var r0 := _ruutu() + 1
	for i in n:
		askel.call(i * DT, i)
		_vilkuta()
		if i == n / 2:
			await _shot(nimi)
		await get_tree().process_frame
	print("OTOS %s %d %d" % [nimi, r0, _ruutu()])
	black.visible = true


func _ilta(min: float) -> void:
	main.clock_min = min
	main._day_rhythm(true)


func _vaalaan() -> Node3D:
	main._start_mopo()
	await _frames(30)
	var mt: Node3D = main.mopo_trip
	var vl: Node3D = mt.vaala_solmu()
	mt.siirra("vaala", vl.road_pos(vl.road.size() - 120), 0.0)
	await _frames(50)
	mt.mopo.visible = false
	mt.mopo.process_mode = Node.PROCESS_MODE_DISABLED
	main.walker_out.visible = false
	for c in mt._cars:
		c.visible = false
		c.process_mode = Node.PROCESS_MODE_DISABLED
	print("TRAILERI tie %d näytettä" % vl.road.size())
	return vl


## Pisteeseen katsova kamera kulkijan kehyksessä.
func _kiinni(k: Kulkija, off: Vector3, look: Vector3) -> void:
	var b := Basis(Vector3.UP, k.n.global_rotation.y)
	cam.global_position = k.n.global_position + b * off
	cam.look_at(k.n.global_position + b * look, Vector3.UP)


# --- Osat ------------------------------------------------------------------------------------------------------------

## Tähtijahti: valkoinen Saab edellä, konstaapeli Roivainen perässä, kranaattien lailla paukkuu tien varressa.
func _pako() -> void:
	_ilta(21.0 * 60.0 + 20.0)
	var vl: Node3D = await _vaalaan()
	var a := _auto(vl, "lada", Color(0.78, 0.12, 0.08))
	var p := _poliisi(vl)
	var n: int = vl.road.size()
	var aseta := func(t0: float, vali: float, d := 1.0) -> void:
		for k: Kulkija in [a, p]:
			k.dir = d
			k.v = 21.0
			k.ika = 0.0
		a.t = t0
		a.huoju = 0.55
		p.t = t0 - d * vali / 2.0
		p.huoju = 0.4
		p.kaista = 1.0
		p.ika = 0.7
	var aja := func(i: int) -> void:
		var dt := DT if i > 0 else 0.0
		a.askel(dt)
		p.askel(dt)
	# 1: matalalla edessä, molemmat tulevat kohti
	aseta.call(n - 330.0, 11.0)
	await _otos("pako_edesta", 3.6, func(t: float, i: int) -> void:
		aja.call(i)
		_kiinni(a, Vector3(1.9 - t * 0.5, 0.75, -6.2), Vector3(-0.4, 0.8, 4.0))
		_tarahda(t, 0.018), 62.0)
	# 2: tien varressa, ohi vilahtaa
	aseta.call(n - 290.0, 13.0)
	var tp: Vector3 = vl.to_global(a.paikka(n - 290.0 + 24.0, 5.2)) + Vector3(0, 0.55, 0)
	await _otos("pako_ohi", 3.2, func(t: float, i: int) -> void:
		aja.call(i)
		cam.global_position = tp
		var m: Vector3 = a.n.global_position.lerp(p.n.global_position, smoothstep(1.7, 2.6, t))
		cam.look_at(m + Vector3(0, 0.7, 0), Vector3.UP)
		_tarahda(t, 0.05 * exp(-absf(t - 2.2) * 2.5)), 55.0)
	# 3: kylki kylkeä
	aseta.call(n - 250.0, 8.0)
	await _otos("pako_kylki", 3.4, func(t: float, i: int) -> void:
		aja.call(i)
		_kiinni(a, Vector3(-5.4, 1.1, 1.0 + t * 1.2), Vector3(0.2, 0.75, 1.5 + t * 0.8))
		_tarahda(t, 0.014), 58.0)
	# 4: ylhäältä
	aseta.call(n - 215.0, 12.0)
	await _otos("pako_ylhaalta", 3.2, func(t: float, i: int) -> void:
		aja.call(i)
		_kiinni(a, Vector3(9.0, 15.0 - t, 16.0), Vector3(0, 0, -3.0)), 55.0)
	# 5: räjähdykset tien molemmin puolin
	aseta.call(n - 300.0, 14.0)
	var tila := {"i": 0}
	await _otos("pako_rajahdys", 4.2, func(t: float, i: int) -> void:
		aja.call(i)
		for k: Array in [[0, 0.55, 6.5, 10.0], [1, 1.35, -7.0, 13.0], [2, 2.2, 6.0, 14.0]]:
			if tila.i == k[0] and t >= k[1]:
				tila.i += 1
				Rajahdys.rajayta(vl, vl.to_global(a.paikka(a.t - k[3] / 2.0, k[2])), 1.25)
				print("PAMAUS pako_rajahdys %.2f" % t)
		_kiinni(a, Vector3(-1.4 + t * 0.5, 1.1, -7.8), Vector3(0.2, 1.3, 5.0))
		var s := 0.0
		for k in [0.55, 1.35, 2.2]:
			if t > k:
				s += 0.13 * exp(-(t - k) * 4.0)
		_tarahda(t, 0.015 + s), 66.0)


## Mopo karkuun yöllä, Roivainen kannoilla.
func _mopopako() -> void:
	_ilta(23.0 * 60.0 + 10.0)
	var vl: Node3D = await _vaalaan()
	var a := _mopoilija(vl)
	var p := _poliisi(vl)
	var n: int = vl.road.size()
	await _frames(3)
	var r: Node3D = a.get_meta("rider")
	var aseta := func(t0: float, vali: float) -> void:
		a.t = t0
		a.v = 15.0
		a.ika = 0.0
		a.huoju = 0.7
		p.t = t0 - vali / 2.0
		p.v = 15.6
		p.ika = 0.5
		p.huoju = 0.45
		p.kaista = 1.2
	var aja := func(i: int) -> void:
		var dt := DT if i > 0 else 0.0
		a.askel(dt)
		p.askel(dt)
		Mopo.pose_rider(r)
	aseta.call(n - 325.0, 9.0)
	await _otos("mopo_edesta", 3.8, func(t: float, i: int) -> void:
		aja.call(i)
		_kiinni(a, Vector3(1.1 - t * 0.3, 0.95, -3.4), Vector3(-0.3, 0.95, 3.0))
		_tarahda(t, 0.016), 58.0)
	aseta.call(n - 280.0, 8.0)
	await _otos("mopo_kylki", 3.2, func(t: float, i: int) -> void:
		aja.call(i)
		_kiinni(a, Vector3(-4.2, 0.9, 1.6 + t * 0.9), Vector3(0.3, 0.8, 1.8 + t * 0.7))
		_tarahda(t, 0.012), 56.0)
	aseta.call(n - 245.0, 10.0)
	await _otos("mopo_takaa", 3.2, func(t: float, i: int) -> void:
		aja.call(i)
		_kiinni(p, Vector3(1.6, 2.1, 5.6), Vector3(0, 0.8, -7.0))
		_tarahda(t, 0.02), 60.0)


## Pysäköity auto lentää ilmaan mopon takana.
func _autopommi() -> void:
	_ilta(21.0 * 60.0 + 40.0)
	var vl: Node3D = await _vaalaan()
	var n: int = vl.road.size()
	var a := _mopoilija(vl)
	await _frames(3)
	var r: Node3D = a.get_meta("rider")
	var x := _auto(vl, "volvo", Color(0.2, 0.3, 0.5), {"tyhja": true})
	x.kaista = -2.4
	x.v = 0.0
	x.t = n - 280.0
	x.askel(0.0)
	a.t = n - 291.0
	a.v = 13.0
	a.huoju = 0.25
	var c0: Vector3 = vl.to_global(a.paikka(n - 280.0 + 8.0, -0.6)) + Vector3(0, 0.95, 0)
	var x0: Vector3 = x.n.global_position
	var xb: Basis = x.n.global_basis
	var tila := {"pam": -1.0}
	await _otos("autopommi", 4.6, func(t: float, i: int) -> void:
		# Vauhti hidastuu räjähdyksen hetkellä kolmannekseen.
		var hid := 0.38 if tila.pam >= 0.0 else 1.0
		Engine.time_scale = hid
		a.askel(DT * hid if i > 0 else 0.0)
		Mopo.pose_rider(r)
		if tila.pam < 0.0 and t >= 2.05:
			tila.pam = t
			Rajahdys.rajayta(vl, x0 + Vector3(0, 0.3, 0), 1.5)
			print("PAMAUS autopommi %.2f" % t)
		if tila.pam >= 0.0:
			var u: float = (t - tila.pam) * hid
			var y := maxf(0.0, 8.6 * u - 4.9 * u * u)
			x.n.global_position = x0 + Vector3(0, y, 0) + xb.x * -0.8 * u
			x.n.global_basis = Basis(xb.z, 3.4 * u) * Basis(xb.x, 1.1 * u) * xb
		cam.global_position = c0
		var m: Vector3 = a.n.global_position + Vector3(0, 1.0, 0)
		cam.look_at(m.lerp(x0 + Vector3(0, 2.2, 0), 0.55), Vector3.UP)
		_tarahda(t, 0.16 * exp(-(t - tila.pam) * 2.2) if tila.pam >= 0.0 else 0.004), 62.0)
	Engine.time_scale = 1.0


func _sankari(isa: Node, lasit := true) -> Node3D:
	var h := Looks.make(isa, Looks.player())
	Looks.add_cap(h)
	if lasit:
		Looks.add_pilotit(h)
	h.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return h


## Savusauna räjähtää, sankari kävelee katsomatta taakseen.
func _saunapommi() -> void:
	_ilta(21.0 * 60.0 + 30.0)
	var mk: Node3D = main.mokki
	main.walker_out.visible = false
	if mk.santtu != null:
		mk.santtu.visible = false
	var h := _sankari(main)
	h.play("Walk", 0.0, 1.0)
	var s: Vector3 = mk.gpos(Mokki.SAUNA_C)
	# Kävely saunalta pihalle; suunta valitaan niin, että kameran ja saunan väli on vapaa.
	var suunta := Vector3(-1, 0, -0.25)
	for ast: float in [180.0, 170.0, 190.0, 160.0, 200.0, 150.0, 210.0, 220.0, 140.0, 230.0, 240.0, 250.0, 260.0, 270.0, 280.0, 290.0, 90.0, 110.0, 130.0]:
		var d := Vector3(cos(deg_to_rad(ast)), 0, sin(deg_to_rad(ast)))
		d = (mk.global_basis * d).normalized()
		var c := s + d * 14.0
		c.y = mk.gpos(mk.to_local(c) * Vector3(1, 0, 1)).y + 1.0
		var ok := true
		var sd := d.cross(Vector3.UP)
		for m: float in [6.0, 7.5, 9.0, 10.5]:
			for sv: float in [-0.9, -0.25, 0.6]:
				for yk: float in [-0.55, 0.0, 0.9]:
					var q: Vector3 = s + d * m + sd * sv
					q.y = mk.gpos(mk.to_local(q) * Vector3(1, 0, 1)).y + 1.0 + yk
					ok = ok and _vapaa(c + sd * 0.75, q)
		print("TRAILERI saunapommi suunta %s vapaa %s" % [d, ok])
		if ok:
			suunta = d
			break
	var sivu := suunta.cross(Vector3.UP)
	var maa := func(p: Vector3) -> Vector3:
		var l: Vector3 = mk.to_local(p)
		return mk.gpos(Vector3(l.x, 0, l.z))
	h.rotation.y = atan2(-suunta.x, -suunta.z)
	var c0: Vector3 = maa.call(s + suunta * 13.6 + sivu * 0.75) + Vector3(0, 0.85, 0)
	var tila := {"pam": -1.0, "m": 0.0}
	await _otos("saunapommi", 8.4, func(t: float, i: int) -> void:
		var hid := 0.36
		Engine.time_scale = hid
		tila.m += (1.45 * DT * hid) if i > 0 else 0.0
		h.global_position = maa.call(s + suunta * (7.4 + tila.m) - sivu * 0.25)
		if tila.pam < 0.0 and t >= 3.6:
			tila.pam = t
			print("PAMAUS saunapommi %.2f" % t)
			var pp: Vector3 = mk._sauna_body.global_position
			var ra := Rajahdys.rajayta(main, pp + Vector3(0, 0.7, 0), 1.45)
			var osat: Array = []
			for q in mk._sauna_body.find_children("*", "MeshInstance3D", true, false):
				osat.append(q)
			print("TRAILERI saunan osia %d" % osat.size())
			ra.lennata(osat, 9.5, pp.y)
			Rajahdys.rajayta(main, pp + sivu * 1.6 + Vector3(0, 0.4, 0), 1.0)
		cam.global_position = c0 - suunta * maxf(0.0, t - 2.3) * 0.12
		cam.look_at(h.global_position.lerp(s, 0.35) + Vector3(0, 1.45, 0), Vector3.UP)
		_tarahda(t, 0.12 * exp(-(t - tila.pam) * 1.7) if tila.pam >= 0.0 else 0.0), 50.0)
	Engine.time_scale = 1.0


const PANNU_KULMA := 240.0  # juoksusuunta pannun -Z:sta (astetta), valittu kulmien kuvista (_kulmat)


## Tarkistuskuvat: pannu ja juoksijat 12 suunnasta, mistä puut eivät peitä.
func _kulmat() -> void:
	_ilta(22.0 * 60.0 + 30.0)
	var ka: Node3D = main.kalle
	main.walker_out.global_position = ka.global_position + Vector3(0, 1.0, 6.0)
	main.walker_out.visible = false
	await _frames(20)
	ka.kalle.visible = false
	var h := _sankari(main, false)
	black.visible = false
	cam.current = true
	cam.fov = 52.0
	for a in range(0, 360, 20):
		var d := Basis(Vector3.UP, ka.global_rotation.y + deg_to_rad(a)) * Vector3.FORWARD
		var maa := func(p: Vector3) -> Vector3:
			var q: Vector3 = main.mokki.to_local(p)
			return main.mokki.gpos(Vector3(q.x, 0, q.z))
		h.global_position = maa.call(ka.global_position + d * 3.0)
		h.global_rotation.y = atan2(-d.x, -d.z)
		cam.global_position = maa.call(ka.global_position + d * 9.5) + Vector3(0, 0.8, 0)
		cam.look_at(ka.global_position + d * 1.6 + Vector3(0, 1.35, 0), Vector3.UP)
		await _frames(6)
		await _shot("kulma%03d" % a)


## Korpi-Kallen pontikkapannu pamahtaa, Kalle ja sankari juoksevat kohti kameraa.
func _pannu() -> void:
	_ilta(22.0 * 60.0 + 30.0)
	var ka: Node3D = main.kalle
	var g := func(l: Vector3) -> Vector3:
		var p: Vector3 = ka.global_position + Basis(Vector3.UP, ka.global_rotation.y + deg_to_rad(PANNU_KULMA)) * l
		var q: Vector3 = main.mokki.to_local(p)
		return main.mokki.gpos(Vector3(q.x, 0, q.z))
	main.walker_out.global_position = g.call(Vector3(0, 0, -9)) + Vector3(0, 0.3, 0)
	main.walker_out.visible = false
	await _frames(20)
	ka.kalle.visible = false
	ka._bubble.visible = false
	var h := _sankari(main, false)
	var k := Looks.make(main, Korpikeittaja.KALLE)
	k.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	h.play("Sprint", 0.0, 1.0)
	k.play("Sprint", 0.0, 1.07)
	var yaw: float = ka.global_rotation.y + deg_to_rad(PANNU_KULMA)  # -Z = kohti mökkiä
	h.global_rotation.y = yaw
	k.global_rotation.y = yaw
	var tila := {"pam": -1.0, "m": 0.0}
	await _otos("pannu", 4.4, func(t: float, i: int) -> void:
		var hid := 0.42 if tila.pam >= 0.0 and t < 3.4 else 1.0
		Engine.time_scale = hid
		tila.m += 5.0 * DT * hid if i > 0 else 0.0
		h.global_position = g.call(Vector3(0.75, 0, -1.6 - tila.m))
		k.global_position = g.call(Vector3(-0.6, 0, -1.1 - tila.m))
		if tila.pam < 0.0 and t >= 0.75:
			tila.pam = t
			print("PAMAUS pannu %.2f" % t)
			var pp: Vector3 = ka.global_position
			var ra := Rajahdys.rajayta(main, pp + Vector3(0, 0.5, 0), 1.35)
			var osat: Array = []
			for q in ka.get_children():
				if q is MeshInstance3D:
					osat.append(q)
			ra.lennata(osat, 9.0, pp.y)
		var c: Vector3 = g.call(Vector3(0.2, 0, -9.4)) + Vector3(0, 0.8, 0)
		cam.global_position = c
		cam.look_at(g.call(Vector3(0.05, 0, -1.6 - tila.m * 0.45)) + Vector3(0, 1.35, 0), Vector3.UP)
		_tarahda(t, 0.11 * exp(-(t - tila.pam) * 2.0) if tila.pam >= 0.0 else 0.01), 52.0)
	Engine.time_scale = 1.0


## Loppuvitsi: savuava Lada tien poskessa, sankari ja Santtu katsovat, ja vielä yksi pamaus.
func _hylky() -> void:
	_ilta(21.0 * 60.0 + 30.0)
	var vl: Node3D = await _vaalaan()
	var n: int = vl.road.size()
	var x := _auto(vl, "lada", Color(0.78, 0.12, 0.08), {"tyhja": true})
	x.kaista = 0.6
	x.v = 0.0
	x.t = n - 262.0
	x.askel(0.0)
	for q in x.n.find_children("*", "SpotLight3D", true, false):
		q.visible = false
	x.n.rotate_object_local(Vector3.UP, 0.9)
	x.n.rotate_object_local(Vector3.FORWARD, 0.06)
	for q: MeshInstance3D in x.n.find_children("*", "MeshInstance3D", true, false):  # noki
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.03, 0.025, 0.02, 0.62)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 1.0
		q.material_overlay = m
	var c: Vector3 = x.n.global_position
	Rajahdys.savuta(vl, c + Vector3(0, 0.9, 0) - x.n.global_basis.z * 1.3)
	var e: Vector3 = vl.global_basis * vl.road_dir(int(x.t))
	var si := e.cross(Vector3.UP)
	var h := _sankari(main)
	var st := Looks.make(main, Mokki.SANTTU_LOOK)
	st.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	h.global_position = c + e * 3.2 - si * 0.95
	st.global_position = c + e * 3.2 + si * 0.25
	for k in [h, st]:  # selin kameraan, katse autoon
		k.global_position.y = c.y
		var d: Vector3 = c - k.global_position
		k.rotation.y = atan2(-d.x, -d.z)
		k.play("Idle", 0.0)
	await _frames(30)
	var tila := {"pam": false}
	await _otos("hylky", 6.6, func(t: float, i: int) -> void:
		if t >= 5.2 and not tila.pam:
			tila.pam = true
			print("PAMAUS hylky %.2f" % t)
			Rajahdys.rajayta(vl, c + Vector3(0, 0.5, 0), 0.75)
			h.play("Jump", 0.1)
		cam.global_position = c + e * (7.4 - t * 0.12) - si * 0.35 + Vector3(0, 1.35, 0)
		cam.look_at(c + Vector3(0, 1.0, 0), Vector3.UP)
		_tarahda(t, 0.1 * exp(-(t - 5.2) * 3.0) if tila.pam else 0.0), 48.0)


# --- Lennokin pudotus (tools/traileri/lennokki.py) ---------------------------------------------------------------

func _lennokki_pohja() -> Node3D:
	_ilta(20.0 * 60.0 + 10.0)
	var k: Node3D = main.mokki.kaisua
	while not k.built:
		await get_tree().process_frame
	k.rain_force = 0.0
	k.clock_min = main.clock_min
	k.tila.talked = true
	k.tila.lennokki = {"tila": "auki"}
	k.lennokit.paivita()
	main.walker_out.global_position = k.to_global(Vector3(-190, k._gy(-190, 66) + 0.3, 66))
	main.walker_out.visible = false
	await _frames(20)
	return k


## Peli tykin luona ilman omaa kameraa, kuplia ja mittareita: koneet ja laukaukset ohjataan otoksista.
func _lennokki_uusi(k: Node3D) -> Node3D:
	k.isanta.visible = false
	var g: Node3D = k.lennokit.aloita(Looks.player(), 0.0)
	g._pt = -9999.0
	g._hud.visible = false
	g._kupla.visible = false
	await _frames(14)
	return g


func _lennokki() -> void:
	var k: Node3D = await _lennokki_pohja()
	var L: Node3D = k.lennokit
	var talo: Vector3 = k.to_global(Vector3(-196.0, k._gy(-196.0, 139.0) + 1.5, 139.0))
	L._t = 12.6
	await _otos("l_taivas", 4.2, func(t: float, _i: int) -> void:
		cam.global_position = talo + Vector3(t * 0.25, 0, 0)
		var kone: Vector3 = L.to_global(L.rata(0, L._t))
		cam.look_at(kone + Vector3(0, -38.0, 0), Vector3.UP), 58.0)
	var g: Node3D = await _lennokki_uusi(k)
	var tr: Transform3D = (L.tykki.root as Node3D).global_transform
	g._yaw = 0.0
	g._pitch = 0.45
	await _otos("l_isanta", 3.4, func(t: float, _i: int) -> void:
		cam.global_position = tr * Vector3(4.6 - t * 0.15, 1.5, -4.0)
		cam.look_at(tr * Vector3(2.5, 1.55, -0.6), Vector3.UP), 42.0)
	await _otos("l_tykki", 4.2, func(t: float, _i: int) -> void:
		g._yaw = lerpf(0.55, 0.0, smoothstep(0.0, 3.4, t))
		g._pitch = lerpf(0.05, 0.62, smoothstep(0.4, 3.8, t))
		cam.global_position = tr * Vector3(-3.3 + t * 0.2, 0.75, -2.6)
		cam.look_at(tr * Vector3(0.1, 1.25 + t * 0.06, -0.5), Vector3.UP), 52.0)
	var tila := {"n": 0, "pam": -9.0}
	await _otos("l_tulitus", 3.2, func(t: float, _i: int) -> void:
		g._yaw = -0.12 + t * 0.05
		g._pitch = 0.5
		if t >= 0.1 + tila.n * 0.62 and tila.n < 5:
			tila.n += 1
			tila.pam = t
			g._lataus = 0.0
			g._ammu()
			print("LAUKAUS l_tulitus %.2f" % t)
		cam.global_position = tr * Vector3(-2.7, 1.25, -5.0)
		cam.look_at(tr * Vector3(0.0, 1.75, -1.4), Vector3.UP)
		_tarahda(t, 0.07 * exp(-(t - tila.pam) * 9.0)), 50.0)
	# Lennokin rinnalla kranaattien keskellä, osuma, syöksy ja isku samasta koneesta.
	g._uusi([118.0, 100.0, 26.0, 0.05, 0.0], 0)
	var q: Dictionary = g._koneet[0]
	q.t = 4.4
	var sivulla := func(off: Vector3) -> void:
		var d: Vector3 = (tr.basis * (q.nopeus as Vector3)).normalized()
		var b := Basis.looking_at(Vector3(d.x, d.y * 0.2, d.z), Vector3.UP)
		cam.global_position = g.to_global(q.paikka) + b * off
		cam.look_at(g.to_global(q.paikka), Vector3.UP)
	var pom := {"n": 0, "t": -9.0}
	await _otos("l_rinnalla", 3.6, func(t: float, _i: int) -> void:
		var ajat := [0.45, 1.0, 1.7, 2.25, 2.9]
		var paikat := [Vector3(12, 6, -9), Vector3(-9, -8, -12), Vector3(15, -3, 4), Vector3(-4, 11, -13), Vector3(9, -9, -9)]
		if pom.n < 5 and t >= ajat[pom.n]:
			g.pamaus((q.paikka as Vector3) + paikat[pom.n])
			q.vaurio = false
			print("PAMAUS l_rinnalla %.2f" % t)
			pom.t = t
			pom.n += 1
		sivulla.call(Vector3(-8.5 + t * 0.6, 1.6, -6.5 + t * 1.2))
		_tarahda(t, 0.22 * exp(-(t - pom.t) * 5.0)), 50.0)
	var os := {"n": false}
	await _otos("l_osuma", 3.4, func(t: float, _i: int) -> void:
		if not os.n and t >= 0.7:
			os.n = true
			g.pamaus((q.paikka as Vector3) + Vector3(1.0, -2.6, 0.6))
			print("PAMAUS l_osuma %.2f" % t)
		Engine.time_scale = 1.0 if t < 0.72 else 0.3
		sivulla.call(Vector3(7.5, 2.4, -8.5 - t * 0.5))
		_tarahda(t, 0.3 * exp(-(t - 0.7) * 3.0) if os.n else 0.0), 52.0)
	Engine.time_scale = 1.0
	await _otos("l_syoksy", 2.6, func(t: float, _i: int) -> void:
		var v: Vector3 = tr.basis * (q.nopeus as Vector3)
		cam.global_position = g.to_global(q.paikka) - v.normalized() * 13.0 + Vector3(2.5, 4.5, 0)
		cam.look_at(g.to_global(q.paikka) + v.normalized() * 6.0, Vector3.UP)
		_tarahda(t, 0.05), 58.0)
	var isku := {"t": -1.0, "suunta": Vector3.ZERO}
	var koh: Vector3 = g.to_global(Vector3(q.kohde.x, g._gy(q.kohde.x, q.kohde.z), q.kohde.z))
	var cp: Vector3 = koh + tr.basis * Vector3(-13.0, 0, 27.0)
	cp.y = koh.y + 2.6
	await _otos("l_isku", 6.6, func(t: float, _i: int) -> void:
		if isku.t < 0.0 and q.tila == "maassa":
			isku.t = t
			print("PAMAUS l_isku %.2f" % t)
		Engine.time_scale = 0.42 if isku.t >= 0.0 else 0.8
		cam.global_position = cp
		var kone: Vector3 = g.to_global(q.paikka) + (Vector3(0, 6.0, 0) if isku.t >= 0.0 else Vector3.ZERO)
		if isku.t < 0.0:
			isku.suunta = kone
		elif t - isku.t > 0.0:
			isku.suunta = (isku.suunta as Vector3).lerp(kone, 0.12)
		cam.look_at(isku.suunta, Vector3.UP)
		_tarahda(t, 0.45 * exp(-(t - isku.t) * 2.0) if isku.t >= 0.0 else 0.03), 58.0)
	Engine.time_scale = 1.0
	g._lopeta(true)


## Utajärven lentokenttä (lennonjohto.gd) korkealla kartan yläpuolella, jotta näkyy vain sen oma maisema: ohjaajat tornissa,
## lennokit lähtevät kiitotieltä yksi toisensa jälkeen ja juhlat, kun toinen kone pääsee läpi.
func _sota_kentta() -> void:
	_ilta(20.0 * 60.0 + 10.0)
	main.walker_out.visible = false
	var torni := Node3D.new()
	main.add_child(torni)
	torni.global_position = main.mokki.global_position + Vector3(0, 900, 0)
	var lj: Dictionary = Lennonjohto.lavasta(torni)
	await _frames(8)
	Lennonjohto.istuta(lj)
	await _frames(12)
	await _otos("l_torni", 4.2, func(t: float, _i: int) -> void:
		cam.global_position = torni.to_global(Vector3(-2.6 + t * 0.1, 1.68, 0.45 - t * 0.03))
		cam.look_at(torni.to_global(Vector3(0.6, 1.18, -0.75)), Vector3.UP), 46.0)
	# Liennytys: Tytti kättelee utajärvistä, ja kesken kättelyn takana laukaistaan lennokki.
	var kat: Array = Lennonjohto.kattelijat(torni)
	await _frames(8)
	var ty := {}
	await _otos("l_tytti", 7.2, func(t: float, i: int) -> void:
		Lennonjohto.kattele(kat, t)
		var u := maxf(0.0, t - 4.7)
		(lj.koneet[0] as Node3D).transform = Lennonjohto.kiskolla(0, 6.0 * u * u)
		if u > 0.0 and i > 0 and ty.is_empty():
			ty.n = true
			print("LAUKAUS l_tytti %.2f" % t)
			var takana: Vector3 = Lennonjohto.kiskolla(0, 0.0) * Vector3(0, -0.3, 2.0)
			Roiskeet.polly3d(torni, takana, Color(0.8, 0.8, 0.78, 0.6), 34, 5.0, 1.3, false, 0.4, 2.2)
			Roiskeet.polly3d(torni, takana, Color(1.0, 0.7, 0.3), 26, 7.0, 0.16, true, -4.0, 0.5)
		cam.global_position = torni.to_global(Lennonjohto.KATTELY + Vector3(0.35 - t * 0.05, 1.35, -3.3 + t * 0.03))
		cam.look_at(torni.to_global(Lennonjohto.KATTELY + Vector3(-0.1, 1.38, 0)), Vector3.UP)
		_tarahda(t, 0.03 * exp(-(t - 4.7) * 2.0) if u > 0.0 else 0.0), 48.0)
	for r: Node3D in kat:
		r.visible = false
	# Kamera kentän laidassa torniin päin: lennokit laukaistaan omilta kiskoiltaan yksi kerrallaan ja lentävät yli.
	var koneet: Array = lj.koneet
	var lahti := {}
	await _otos("l_lahto", 5.6, func(t: float, i: int) -> void:
		for n in 3:
			var u := t - 0.35 - n * 1.15
			var r: Node3D = koneet[n]
			r.transform = Lennonjohto.kiskolla(n, 5.5 * maxf(0.0, u) * maxf(0.0, u))
			if u >= 0.0 and i > 0 and not lahti.has(n):
				lahti[n] = true
				print("LAUKAUS l_lahto %.2f" % t)
				Roiskeet.polly3d(torni, r.transform * Vector3(0, -0.3, 2.0), Color(0.8, 0.8, 0.78, 0.6), 34, 5.0, 1.3, false, 0.4, 2.2)
				Roiskeet.polly3d(torni, r.transform * Vector3(0, -0.35, 1.8), Color(1.0, 0.7, 0.3), 26, 7.0, 0.16, true, -4.0, 0.5)
		cam.global_position = torni.to_global(Vector3(5.0, -4.2, -43.0))
		cam.look_at(torni.to_global(Vector3(-4.0, -1.6 + t * 0.3, -8.0)), Vector3.UP)
		_tarahda(t, 0.03), 48.0)
	for n in [1, 2]:  # aiemmin laukaistut eivät jää leijumaan ikkunan taakse
		(koneet[n] as Node3D).transform = Lennonjohto.kiskolla(n, 0.0)
	await _otos("l_karkaa", 4.6, func(t: float, i: int) -> void:
		if i == 6:
			load("res://scripts/riemu.gd").juhli(torni, lj.miehet.slice(2), 3, 5.0, false)
		var u := maxf(0.0, t - 0.2)
		(koneet[0] as Node3D).transform = Lennonjohto.kiskolla(0, 7.0 * u * u, 0.22)
		cam.global_position = torni.to_global(Vector3(-1.5 + t * 0.05, 1.7, 2.5 - t * 0.06))
		cam.look_at(torni.to_global(Vector3(0.1, 1.5, -1.2)), Vector3.UP), 50.0)


## Siitarin pihan tappelu (fight.gd) elokuvakameralla: pelaaja lyö ja potkii itse, vastustaja pelin omalla tekoälyllä.
func _sota_tappelu() -> void:
	var f: Node3D = main.fight
	f.set_stage("siitari")
	f.start(0, "raahelainen", 400.0, 0.6)
	f._layer.visible = false
	f._bubble_j.visible = false
	f._bubble_p.visible = false
	f._phase = "fight"
	f._p.position.x = -1.3
	f._j.position.x = 1.3
	await _frames(4)
	var ed := {"p": f._p.hp, "j": f._j.hp}
	await _otos("l_tappelu", 9.0, func(t: float, i: int) -> void:
		var vali: float = f._j.position.x - f._p.position.x
		for a in ["punch", "kick", "right", "left"]:
			Input.action_release(a)
		if absf(vali) > 1.35:
			Input.action_press("right" if vali > 0.0 else "left")
		elif i % 17 == 3:
			Input.action_press("punch" if (i / 17) % 3 != 2 else "kick")
		if f._p.hp < ed.p - 0.01 or f._j.hp < ed.j - 0.01:
			print("LYONTI l_tappelu %.2f" % t)
		ed.p = f._p.hp
		ed.j = f._j.hp
		for l in f.find_children("*", "Label3D", true, false):  # lyöntien tekstit on mitoitettu pelin kameralle
			if l.get_parent() == f or f._p.is_ancestor_of(l) or f._j.is_ancestor_of(l):
				l.transparency = 1.0
				l.visible = false
		var mid: float = (f._p.position.x + f._j.position.x) / 2.0
		cam.global_position = f.to_global(Vector3(mid - 1.4 + t * 0.3, 1.35, 4.3))
		cam.look_at(f.to_global(Vector3(mid, 1.15, 0)), Vector3.UP), 46.0)
	for a in ["punch", "kick", "right", "left"]:
		Input.action_release(a)


## Sama pelikuvana: pelin oma kamera ja mittarit, ohjelmallinen tähtäys.
func _lennokki_peli() -> void:
	var k: Node3D = await _lennokki_pohja()
	k.isanta.visible = false
	var g: Node3D = k.lennokit.aloita(Looks.player(), 0.0)
	g.autopilot = func() -> Vector2:
		var paras := {}
		for q: Dictionary in g._koneet:
			if q.nro == 1 and q.tila == "lento" and absf(q.paikka.x) < 95.0 and g._ammukset.is_empty() and paras.is_empty():
				paras = q
		if paras.is_empty() or not g._seuraa.is_empty():
			return Vector2(g._yaw, g._pitch)
		var s: Vector3 = g.suu()
		var tt := 1.0
		var kohta := Vector3.ZERO
		for i in 6:
			kohta = g.reitti(paras, paras.t + tt)
			tt = s.distance_to(kohta) / g.LAHTO
		kohta += Vector3.UP * 0.5 * g.PUTOAMA * tt * tt
		var d := (kohta - s).normalized()
		var tav := Vector2(atan2(-d.x, -d.z), asin(d.y))
		if tav.distance_to(Vector2(g._yaw, g._pitch)) < 0.012 and g._lataus <= 0.0:
			g.laukaise = true
		return tav
	black.visible = false
	g._cam.current = true
	var r0 := _ruutu() + 1
	var n := 0
	var l0 := 14
	while is_instance_valid(g) and g._phase != "loppu" and n < int(24 * FPS):
		await get_tree().process_frame
		n += 1
		if g._jaljella < l0:
			l0 = g._jaljella
			print("LAUKAUS l_peli %.2f" % (n * DT))
		for q: Dictionary in g._koneet:
			if q.tila != "lento" and not q.has("lk"):
				q.lk = true
				print("PAMAUS l_peli %.2f" % (n * DT))
			if q.tila == "maassa" and not q.has("lm"):
				q.lm = true
				print("MAAHAN l_peli %.2f" % (n * DT))
	print("OTOS l_peli %d %d" % [r0, _ruutu()])


## Läpi päässyt kone tipahtaa K-Marketin pihaan, keulasta lentää lehtisiä, ja lopuksi lehtinen luettavana asfaltilla.
func _lennokki_vaala() -> void:
	_ilta(20.0 * 60.0 + 10.0)
	main._start_mopo()
	await _frames(30)
	main._test_mopo()
	await _frames(30)
	var vl: Node3D = main.mopo_trip.vaala_solmu()
	for c in main.mopo_trip._cars:
		c.visible = false
		c.process_mode = Node.PROCESS_MODE_DISABLED
	var f: Vector3 = vl.kmarket_face.normalized()
	var a: Vector3 = vl.kmarket_along.normalized()
	main.mopo_trip.mopo.position = vl.mummot.position + f * 5.0 - a * 7.0 + Vector3(0, 0.6, 0)
	main.mopo_trip.mopo.rotation.y = atan2(-f.x, -f.z) + PI
	main.kaisua_tila.lennokki = {"tila": "auki", "paiva": main.day, "vaalassa": 1}
	await _frames(12)
	var lv: Node3D = main._lennokit_vaalassa
	if lv == null:
		print("TESTI VIKA lennokit eivät tulleet Vaalaan")
		return
	var q: Dictionary = lv._koneet[0]
	var cg: Vector3 = vl.to_global(lv._paikat().c)
	q.tila = "odottaa"
	q.viive = 0.0
	q.s = 150.0
	for b in vl.mummot._bubbles:
		b.modulate.a = 0.0
		b.outline_modulate.a = 0.0
	var vaihe := {"t": ""}
	var seuraa := {"p": cg + Vector3(0, 30, 0)}
	await _otos("l_vaala", 9.0, func(t: float, i: int) -> void:
		if q.tila != vaihe.t:
			vaihe.t = q.tila
			print("VAIHE_%s l_vaala %.2f" % [String(q.tila).to_upper(), t])
		if q.has("syoksy") and not seuraa.has("s"):
			seuraa.s = true
			print("PAMAUS l_vaala %.2f" % t)
		cam.global_position = cg + f * 14.0 + a * (0.5 - t * 0.1) + Vector3(0, 1.7, 0)
		var kohta: Vector3 = (q.root as Node3D).global_position if q.tila == "lento" else vl.to_global(q.loppu) + Vector3(0, 2.9, 0)
		seuraa.p = (seuraa.p as Vector3).lerp(kohta, 1.0 if i == 0 else 0.22)
		cam.look_at(seuraa.p, Vector3.UP)
		_tarahda(t, 0.05 if q.tila == "luisu" else 0.0), 50.0)
	# Uusi kone samaan paikkaan: keula aukeaa lähikuvassa, lehtiset kohti kameraa.
	for n: Node3D in lv._maassa + lv._paperit.map(func(x): return x[0]):
		n.queue_free()
	lv._maassa.clear()
	lv._paperit.clear()
	q.tila = "auki"
	q.aika = -0.7
	q.erase("syoksy")
	(q.keula as Node3D).rotation.x = 0.0
	var lk: Vector3 = vl.to_global(q.loppu)
	var dk: Vector3 = vl.global_basis * (q.d as Vector3)
	var ne := {"n": false}
	await _otos("l_keula", 4.0, func(t: float, _i: int) -> void:
		if q.has("syoksy") and not ne.n:
			ne.n = true
			print("PAMAUS l_keula %.2f" % t)
		Engine.time_scale = 1.0 if t < 0.85 else 0.5
		cam.global_position = lk + dk * 9.5 + (vl.global_basis * f) * 3.0 + Vector3(0, 1.25, 0)
		cam.look_at(lk + dk * 1.0 + Vector3(0, 1.7 + t * 0.35, 0), Vector3.UP), 52.0)
	Engine.time_scale = 1.0
	# Penkin mummot lukevat lehtisen, suuttuvat, rypistävät ja heittävät sen pois.
	var mu: Node3D = vl.mummot
	mu.target = null
	mu._luku_t = -1.0
	mu.lue_lappu(lv._mat)
	var mt2: Transform3D = mu.global_transform
	var ry := {"n": false}
	await _otos("l_mummot", 8.2, func(t: float, _i: int) -> void:
		mu._kasien_paino(DT)
		for gi in 2:
			mu._grans[gi].play("Sitting_Talking" if mu.raivoaa() else "Sitting_Idle", 0.25)
		if mu.raivoaa() and not ry.n:
			ry.n = true
			print("RYPISTYS l_mummot %.2f" % t)
		cam.global_position = mt2 * Vector3(0.95 - t * 0.03, 1.2, 3.1 - t * 0.09)
		cam.look_at(mt2 * Vector3(0.65, 0.93, 0), Vector3.UP), 40.0)
	# Lehtinen leijuu asfaltille kameran alle ja jää luettavaksi.
	var ml: Vector3 = q.loppu + f * 4.5
	ml.y = lv._maa(ml) + 0.06
	var maa: Vector3 = vl.to_global(ml)
	var pap: MeshInstance3D = lv._paperi()
	var sc: float = 1.0 / lv.PAPERI.x
	var km: StandardMaterial3D = lv._mat.duplicate()
	km.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	km.albedo_color = Color(0.82, 0.8, 0.77)
	pap.material_override = km
	pap.scale = Vector3.ONE * sc  # metrin levyinen, jotta kuva on terävä
	var oik: Vector3 = vl.global_basis * a
	var asento := Basis(oik, oik.cross(Vector3.UP) * -1.0, Vector3.UP)
	if asento.determinant() < 0.0:
		asento = Basis(-oik, oik.cross(Vector3.UP), Vector3.UP)
	var yl: Vector3 = asento.y
	await _otos("l_lehtinen", 7.5, func(t: float, _i: int) -> void:
		var u := smoothstep(0.0, 1.5, t)
		var h := (1.0 - u) * 1.5
		var b := asento.rotated(Vector3.UP, 0.06 + (1.0 - u) * 1.3).rotated(oik, sin(t * 5.0) * 0.5 * (1.0 - u))
		pap.global_transform = Transform3D(b.scaled(Vector3.ONE * sc), maa + Vector3(sin(t * 4.0) * 0.4 * (1.0 - u), h + 0.03, 0))
		var kh := lerpf(1.55, 1.3, smoothstep(1.2, 7.0, t))
		cam.global_position = maa + Vector3(0, kh, 0)
		cam.global_basis = Basis(asento.x, yl, Vector3.UP).orthonormalized(), 44.0)


func _kohtaus(aloita: Callable, alku: String, loppu: String, katso: float, enint: float, tag: String, piilota: Array = []) -> void:
	var r0 := _ruutu()
	await super(aloita, alku, loppu, katso, enint, tag, piilota)
	print("OTOS %s %d %d" % [tag, r0, _ruutu()])


func _fly(a: Vector3, b: Vector3, la: Vector3, lb: Vector3, secs: float, tag: String, fov := 60.0) -> void:
	var r0 := _ruutu() + 1
	await super(a, b, la, lb, secs, tag, fov)
	print("OTOS %s %d %d" % [tag, r0, _ruutu()])


func _orbit(c: Vector3, r: float, hgt: float, look_h: float, az0: float, sweep: float, secs: float, tag: String, fov := 55.0) -> void:
	var r0 := _ruutu() + 1
	await super(c, r, hgt, look_h, az0, sweep, secs, tag, fov)
	print("OTOS %s %d %d" % [tag, r0, _ruutu()])


func run() -> void:
	var osa := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tr-osa="):
			osa = a.substr(9)
	seed(2027)
	if osa.begins_with("tarina_"):  # vanhan trailerin tarinaotokset ilman tekstejä
		var args := osa.trim_prefix("tarina_")
		only = args
		await _pohja()
		if args in ["vaala", "tiet", "helena", "kamppa"]:
			await _mopolla()
		await call("_" + args)
	else:
		await _pohja()
		await call("_" + osa)
	print("TRAILERI valmis: %d ruutua" % frame_n)


func _input(ev: InputEvent) -> void:
	if ev is InputEventKey or ev is InputEventMouse:
		get_viewport().set_input_as_handled()


func _pohja() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot_path = a.substr(7)
	_siirto = Engine.get_process_frames() - Engine.get_frames_drawn()
	get_tree().process_frame.connect(_piirra_peitossa)
	get_tree().process_frame.connect(_count)
	main.trailer_safe = true
	# Koneen käyttäjä voi kirjoittaa kuvauksen aikana: oikeat näppäimet eivät saa avata reppua otokseen (Input.action_press toimii yhä).
	for a in InputMap.get_actions():
		InputMap.action_erase_events(a)
	set_process_input(true)
	main._msg.visible = false
	main._env.fog_depth_begin = 300.0
	main._env.fog_depth_end = 2000.0
	main.mokki.ensure_built()
	_build_ui()
	cam = Camera3D.new()
	cam.far = 5000.0
	cam.near = 0.05
	add_child(cam)
	await get_tree().process_frame
	get_tree().process_frame.connect(func() -> void:
		main._hud.visible = false
		main._msg.visible = false
		main._santtu_chat_t = 999.0)
	for i in 40:
		await get_tree().process_frame
