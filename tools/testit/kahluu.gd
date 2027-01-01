extends Node
## Kahluuraja (kahluu.gd): vyötäröä syvemmälle ei pääse. Pelaaja kävelee ja juoksee näppäimillä rannasta suoraan järveen mökin ja
## Vaalan kartalla (Likanen, Keskimmäinen, Salminen, Oulujärvi), liukuu rajalla ja hyppää veteen laiturilta (palaa kuivalle).
## Kajaanissa joki pysäyttää rannassa. Kuvat kahluu_<paikka>.png. Ajo: aja.sh scene kahluu --nopea [--osa=mokki|laituri|vaala|kajaani]

const Mokki := preload("res://scripts/mokki.gd")
const Kahluu := preload("res://scripts/kahluu.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")

var main
var shot_dir := ""
var vikoja := 0


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("KAHLUU OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


func _fys(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func run() -> void:
	var osa := ""
	for a in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if a.begins_with("--osa="):
			osa = a.trim_prefix("--osa=")
	main.clock_min = 13.0 * 60.0
	main.mokki.ensure_built()
	var t := 0
	while (main.state != "ulkona" or main.cutscene.busy) and t < 600:
		await get_tree().process_frame
		t += 1
	if osa in ["", "mokki"]:
		await _kartta(main.mopo_trip.world, "mokki", 7)
	if osa in ["", "laituri"]:
		await _laituri()
	if osa in ["", "vaala"]:
		main._start_mopo()
		main.mopo_trip.set_world("vaala")
		await _fys(30)
		main._mopo_dismount()
		await _kartta(main.mopo_trip.vaala, "vaala", 8)
	if osa in ["", "kajaani"]:
		await _kajaani()
	print("KAHLUU valmis, vikoja %d" % vikoja)


## Rantapaikkoja: [kuiva kohta 5 m rannasta, suunta veteen] kartan kehyksessä, harvassa toisistaan.
func _rannat(vl: Node3D, nimi: String, n: int) -> Array:
	var out: Array = []
	var ehdokkaat: Array = []
	for j in range(8, vl._nz - 8, 3):
		for i in range(8, vl._nx - 8, 3):
			var q: int = j * vl._nx + i
			if vl._codes[q] != vl.WATER:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if vl._codes[(j + d.y) * vl._nx + i + d.x] == vl.WATER or vl._codes[(j - d.y * 4) * vl._nx + i - d.x * 4] != vl.WATER:
					continue
				var p := Vector2(vl._x0 + i * vl._cell, vl._z0 + j * vl._cell)
				var k := p + Vector2(d) * 9.0
				if nimi == "mokki":
					var l: Vector2 = Mokki.to_local2(k)
					if not Mokki.in_area(l.x, l.y, -8.0) or not Mokki.in_area(Mokki.to_local2(p).x, Mokki.to_local2(p).y, -8.0):
						continue
				if vl.code_at(k.x, k.y) == vl.WATER or vl.h(k.x, k.y) - vl.h(p.x, p.y) > 4.0:
					continue
				ehdokkaat.append([k, -Vector2(d)])
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	while out.size() < n and not ehdokkaat.is_empty():
		var e: Array = ehdokkaat.pop_at(rng.randi() % ehdokkaat.size())
		if out.all(func(o: Array) -> bool: return (o[0] as Vector2).distance_to(e[0]) > 60.0):
			out.append(e)
	return out


func _aseta(vl: Node3D, p: Vector2, suunta: Vector2) -> void:
	var w: CharacterBody3D = main.walker_out
	w.global_position = vl.to_global(Vector3(p.x, vl.h(p.x, p.y) + 0.4, p.y))
	w.velocity = Vector3.ZERO
	w.speed = 0.0
	var g: Vector3 = vl.global_basis * Vector3(suunta.x, 0, suunta.y)
	w.global_rotation.y = atan2(-g.x, -g.z)
	CamCtl.yaw = 0.0
	CamCtl.pitch = -0.15
	if vl == main.mopo_trip.world and main.mopo_trip.mopo != null and main._in_vaala:
		main.mopo_trip.mopo.position = Vector3(p.x, vl.h(p.x, p.y) + 0.6, p.y) - Vector3(suunta.x, 0, suunta.y) * 4.0
	await _fys(20)


func _kartta(vl: Node3D, nimi: String, n: int) -> void:
	var w: CharacterBody3D = main.walker_out
	var rannat := _rannat(vl, nimi, n)
	var vedessa := 0
	var syvin := 0.0
	var pisin := 0.0
	for i in rannat.size():
		var e: Array = rannat[i]
		await _aseta(vl, e[0], e[1])
		var juoksu := i % 2 == 1
		if juoksu:
			Input.action_press("sprint")
		Input.action_press("forward")
		var oma := 0.0
		var rajalla := Vector3.INF
		for f in 480:
			await get_tree().physics_frame
			var s: float = w.kahluu.syvyys
			oma = maxf(oma, s)
			if s > 0.85 and rajalla == Vector3.INF:
				rajalla = w.global_position
		Input.action_release("forward")
		Input.action_release("sprint")
		var kauas := w.global_position.distance_to(rajalla) if rajalla != Vector3.INF else 0.0
		vedessa += 1 if oma > 0.5 else 0
		syvin = maxf(syvin, oma)
		pisin = maxf(pisin, kauas)
		print("KAHLUU %s %d (%.0f, %.0f)%s: syvin %.2f m, rajalta eteenpäin %.1f m, lopuksi %.2f m" % [nimi, i, e[0].x, e[0].y,
			" juosten" if juoksu else "", oma, kauas, w.kahluu.syvyys])
		if shot_dir != "" and oma > 0.85:
			await _fys(10)
			await Ruutu.kuva(self, shot_dir.path_join("kahluu_%s_%d.png" % [nimi, i]))
	_ok(rannat.size() >= 5 and vedessa >= 4, "%s: veteen pääsi %d rannasta %d:stä" % [nimi, vedessa, rannat.size()])
	_ok(syvin < Kahluu.SYVIN + 0.06, "%s: syvin kohta %.2f m (raja %.2f)" % [nimi, syvin, Kahluu.SYVIN])


## Kajaaninjoki: rannassa kastuu korkeintaan polvet, ja virta palauttaa kuivalle (kajaani.gd _vedessa).
func _kajaani() -> void:
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main._enter_kajaani()
	await get_tree().create_timer(1.0).timeout
	var k: Node3D = main.kajaani
	var w: CharacterBody3D = k.walker
	var r: Rect2 = k.play_rect()
	var syvin := 0.0
	var rantoja := 0
	var kastui := 0
	var edell := Vector2.INF
	for j in range(6, k._nz - 6, 5):
		for i in range(6, k._nx - 6, 5):
			if rantoja >= 8 or k._codes[j * k._nx + i] != k.WATER:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var p := Vector2(k._x0 + i * k._cell, k._z0 + j * k._cell)
				var a := p + Vector2(d) * 12.0
				if not r.grow(-4.0).has_point(a) or not r.has_point(p) or k._codes[(j + d.y) * k._nx + i + d.x] == k.WATER \
						or k._vedessa(Vector3(a.x, k.h(a.x, a.y), a.y)) or not k._no_building(a, 1.0) or edell.distance_to(a) < 70.0:
					continue
				edell = a
				rantoja += 1
				w.position = Vector3(a.x, k.h(a.x, a.y) + 0.4, a.y)
				w.velocity = Vector3.ZERO
				w.speed = 0.0
				k._last_dry = w.position
				var g: Vector3 = k.global_basis * Vector3(-d.x, 0, -d.y)
				w.global_rotation.y = atan2(-g.x, -g.z)
				CamCtl.yaw = 0.0
				await _fys(15)
				Input.action_press("forward")
				var oma := 0.0
				for f in 300:
					await get_tree().physics_frame
					if k.water_y(w.position.x, w.position.z) > k.NO_WATER and not k._kannella(w.position):
						oma = maxf(oma, k.water_y(w.position.x, w.position.z) - w.position.y)
				Input.action_release("forward")
				print("KAHLUU kajaani %d (%.0f, %.0f): syvin %.2f m, '%s'" % [rantoja, a.x, a.y, oma, k.hint])
				syvin = maxf(syvin, oma)
				kastui += 1 if oma > 0.02 else 0
				break
	_ok(rantoja >= 4 and kastui >= 2, "kajaani: veteen asti pääsi %d rannasta %d:stä" % [kastui, rantoja])
	_ok(syvin < Kahluu.SYVIN + 0.06, "kajaani: syvin kohta %.2f m" % syvin)


## Mökin laituri: kävellen ei astuta reunalta (sivu ja pää), hypäten pudotaan: matalasta kahlataan itse, syvästä palataan kuivalle.
func _laituri() -> void:
	var w: CharacterBody3D = main.walker_out
	var m: Node3D = main.mokki
	var putosi := [0]
	w.kahluu.putosi.connect(func() -> void: putosi[0] += 1)
	for t: Array in [["sivulta", -3.0, PI / 2.0, false], ["päästä", -1.0, PI, false], ["sivulta", -3.0, PI / 2.0, true], ["päästä", -1.0, PI, true]]:
		var hyppy: bool = t[3]
		putosi[0] = 0
		w.global_position = m.to_global(Vector3(Mokki.DOCK_LOCAL.x, m.dock_body.position.y + 0.5, Mokki.DOCK_LOCAL.z + float(t[1])))
		w.velocity = Vector3.ZERO
		w.speed = 0.0
		w.global_rotation.y = m.global_rotation.y + float(t[2])
		CamCtl.yaw = 0.0
		await _fys(30)
		var alku := w.global_position
		if hyppy:
			Input.action_press("sprint")
		Input.action_press("forward")
		await _fys(8)
		if hyppy:
			Input.action_press("jump")
			await _fys(2)
			Input.action_release("jump")
		var syvin := 0.0
		var kuvattu := false
		for f in 150:
			await get_tree().physics_frame
			syvin = maxf(syvin, w.kahluu.syvyys)
			if f == 45:
				Input.action_release("forward")
				Input.action_release("sprint")
			if hyppy and shot_dir != "" and not kuvattu and syvin > 0.8:
				kuvattu = true
				await Ruutu.kuva(self, shot_dir.path_join("kahluu_laiturilta_%s.png" % ("paa" if t[0] == "päästä" else "sivu")))
		var lopuksi: float = w.kahluu.syvyys
		var nimi := "laiturin %s %s" % [t[0], "hypäten" if hyppy else "kävellen"]
		print("KAHLUU %s: kansi %.2f, loppu y %.2f, syvin %.2f m, lopuksi %.2f m, nostettu %d" % [nimi, alku.y, w.global_position.y, syvin,
			lopuksi, putosi[0]])
		if hyppy:
			_ok(syvin > 0.3 and lopuksi <= Kahluu.PUDONNUT, nimi + ": vedessä käytiin, syvään ei jääty")
			if syvin > Kahluu.PUDONNUT + 0.1:  # selvästi syvällä; rajan tuntumassa (loiskahdus pohjaan) kumpikin käy
				_ok(putosi[0] == 1 and lopuksi < 0.1, nimi + ": syvästä nostettiin kuivalle")
		else:
			_ok(absf(w.global_position.y - alku.y) < 0.15, nimi + ": ei astuttu järveen")
