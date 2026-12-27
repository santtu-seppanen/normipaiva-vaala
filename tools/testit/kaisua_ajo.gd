extends Node
## Luvun 2 Kaisua balanssimittaus: ajaa peltotyöt oikeilla ajotoiminnoilla (pure pursuit apumiehen reittiä,
## kaisua.gd helper_path) ja tulostaa peliajan, palkat ja paalit. Koneen kytkentä ja siirtymät pellolle oikaistaan
## (tulostetaan etäisyys, josta ajan voi arvioida). Ajo:
##   GODOT_AIKARAJA=3000 tools/testit/aja.sh --headless --kiintea scene kaisua_ajo
## Ajuri ei mieti eikä harhaile: ihmisen aika on pidempi. BAL_OSA: heina, vilja, kevat (ajurin tulos Isopellolla ei
## kelpaa, se jumittaa) tai apu (pelin oma apumiesajo; BAL_RATE = aikakerroin, oletus 8, arvolla 1 vain heinätyöt).

const Quests := preload("res://scripts/quests.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Koneet := preload("res://scripts/kaisua_koneet.gd")

var main
var shot_dir := ""
var frames := 0
var k: Node3D


func _process(_d: float) -> void:
	frames += 1


func _t() -> float:
	return frames / 60.0


func _f(n := 1) -> void:
	for i in n:
		await get_tree().process_frame


func _release() -> void:
	for a in ["forward", "back", "left", "right", "brake"]:
		Input.action_release(a)


func _tap(a: String) -> void:
	Input.action_press(a)
	await _f(2)
	Input.action_release(a)
	await _f(3)


func _mount(v: Node3D) -> void:
	main.walker_out.global_position = v.to_global(Vector3(-1.3, 0.3, 0.3 if v == k.traktori else -0.8))
	main.walker_out.velocity = Vector3.ZERO
	await _f(20)
	await _tap("mount")
	await _f(20)
	if main.player != v:
		print("TESTI VIKA koneeseen ei päässyt")


func _dismount() -> void:
	_release()
	await _f(120)
	await _tap("mount")
	await _f(20)


func _put(v: CharacterBody3D, p: Vector2, look: Vector2) -> void:
	var d := look - p
	v.global_position = k.to_global(Vector3(p.x, float(k.site.height.call(p.x, p.y)) + 0.05, p.y))
	v.global_rotation = Vector3(0, atan2(-d.x, -d.y), 0)
	v.velocity = Vector3.ZERO
	v.speed = 0.0


## Lähin pellon reunan piste pihasta, 4 m ulkopuolella (siirtymän päätepiste).
func _entry(pe) -> Vector2:
	var y := Vector2(k.site.yard.x, k.site.yard.z)
	var best: Vector2 = pe.poly[0]
	var bd := INF
	for i in pe.poly.size():
		var c := Geometry2D.get_closest_point_to_segment(y, pe.poly[i], pe.poly[(i + 1) % pe.poly.size()])
		if c.distance_to(y) < bd:
			bd = c.distance_to(y)
			best = c
	return best + (best - pe.center).normalized() * 4.0


## Ajaa reitin [[piste, työssä, peruutus], ...]. Palauttaa jumien määrän; lopettaa, kun done() on tosi.
func _follow(v, path: Array, done: Callable) -> int:
	var stuck := 0
	var i := 0
	var last_i := 0
	var last_move := frames
	var alku := frames
	var tauko := frames
	while i < path.size() - 1:
		if frames - tauko >= 7200:
			tauko = frames
			var lq: Vector3 = k.to_local(v.global_position)
			print("BAL   ajo %d/%d, %.0f s, paikka %.0f %.0f, nopeus %.1f, jumit %d, säiliö %.0f, työssä %s" % [i, path.size(), (frames - alku) / 60.0, lq.x, lq.z, v.speed, stuck, v.tank if v.kind == "puimuri" else 0.0, v.working])
		if frames - alku > 90000 or stuck > 40:
			print("BAL   reitti keskeytetty: aikaraja tai jumit (%d/%d)" % [i, path.size()])
			break
		var rev: bool = path[i][2]
		var end := i
		while end < path.size() - 1 and path[end + 1][2] == rev:
			end += 1
		var lp: Vector3 = k.to_local(v.global_position)
		var p := Vector2(lp.x, lp.z)
		var j := i
		while j < end and p.distance_to(path[j + 1][0]) <= p.distance_to(path[j][0]):
			j += 1
		# lähin piste pienessä ikkunassa (mutka voi etääntyä hetkeksi)
		var bd := p.distance_to(path[j][0])
		for q in range(j + 1, mini(end + 1, j + 8)):
			if p.distance_to(path[q][0]) < bd:
				bd = p.distance_to(path[q][0])
				j = q
		i = j
		if i >= end - 1:
			i = end + 1 if end < path.size() - 1 else path.size() - 1
			_release()
			Input.action_press("brake")
			var n := 0
			while absf(v.speed) > 0.3 and n < 200:
				await get_tree().process_frame
				n += 1
			Input.action_release("brake")
			continue
		var tgt: Vector2 = path[mini(end, i + 6)][0]
		var fw3: Vector3 = k.global_basis.inverse() * (-v.global_basis.z)
		var dirm := Vector2(fw3.x, fw3.z).normalized() * (-1.0 if rev else 1.0)
		var to := tgt - p
		var alpha := atan2(dirm.y * to.x - dirm.x * to.y, dirm.dot(to))
		var kappa := 2.0 * sin(alpha) / maxf(to.length(), 1.0)
		var wb: float = Koneet.C_WHEELBASE if v.kind == "puimuri" else Koneet.T_WHEELBASE
		var steer := clampf(atan(kappa * wb) * (-1.0 if rev else 1.0) / 0.6, -1.0, 1.0)
		Input.action_release("left")
		Input.action_release("right")
		if absf(steer) > 0.02:
			Input.action_press("left" if steer > 0.0 else "right", absf(steer))
		var work: bool = path[i][1] and not rev
		if work != v.working:
			v.set_working(work)
		var want: float = 1.5 if rev else (2.2 if not work or absf(steer) > 0.6 else v._max_speed())
		var throttle := clampf(want / (2.5 if rev else v._max_speed()), 0.0, 1.0)
		Input.action_release("forward")
		Input.action_release("back")
		if not rev and v.speed > want + 0.4:
			Input.action_press("brake")
		else:
			Input.action_release("brake")
			Input.action_press("back" if rev else "forward", throttle)
		if v.fuel < 0.15:
			v.fuel = 1.0
			print("BAL huom: diesel alle 15 %, tankattu (pelaajalta +1 käynti säiliöllä)")
		await get_tree().process_frame
		if i != last_i:
			last_i = i
			last_move = frames
		elif frames - last_move > 360:
			stuck += 1
			var s := mini(path.size() - 2, i + 8)
			_put(v, path[s][0], path[s + 1][0] if not path[s][2] else 2.0 * path[s][0] - path[s + 1][0])
			i = s
			last_move = frames
		if done.call():
			break
	_release()
	v.set_working(false)
	await _f(60)
	return stuck


func _info(job: String) -> Dictionary:
	if job == "puinti":
		return {"work": "puinti", "c": Vector3(0, 0, -2.55), "hw": 2.1, "hl": 0.35, "speed": 3.4, "mount": "nostin"}
	for id in Koneet.IMPLEMENTS:
		if Koneet.IMPLEMENTS[id].work == job:
			return Koneet.IMPLEMENTS[id].merged({"id": id})
	return {}


## Yksi peltotyö: kone kytkettynä pellon reunalle ja koko pelto läpi.
func _job(fi: int, job: String) -> void:
	var pe = k._pelto(fi)
	var info := _info(job)
	var v = k.puimuri if job == "puinti" else k.traktori
	k._check_jobs()
	var entry := _entry(pe)
	var home: Vector3 = k.to_local(v.global_position)
	var siirto := Vector2(home.x, home.z).distance_to(entry)
	if job != "puinti":
		if k.traktori.implement_id != "" and k.traktori.implement_id != info.id:
			k._unhitch()
		if k.traktori.implement_id == "":
			var r: Node3D = k.koneet[info.id].root
			siirto += Vector2(home.x, home.z).distance_to(Vector2(r.position.x, r.position.z))
			k.traktori.global_transform = k.traktori.global_transform  # sijainti ennallaan, kytkentä oikaistaan
			k._hitch_now(info.id)
	_put(v, entry, pe.center)
	await _f(10)
	if main.player != v:
		await _mount(v)
	var path: Array = k.helper_path(pe, info, k.to_local(v.global_position), v.rotation.y - k.global_rotation.y)
	var t0 := _t()
	var m0: float = main.money
	var done := func() -> bool: return k.tila.is_paid(fi, job)
	var stuck := await _follow(v, path, done)
	var passes := 1
	while not done.call() and passes < 3 and job != "puinti" or (not done.call() and passes < 3 and v.tank < 2199.0):
		var p2: Array = k.helper_path(pe, info, k.to_local(v.global_position), v.rotation.y - k.global_rotation.y)
		if p2.size() < 2:
			break
		stuck += await _follow(v, p2, done)
		passes += 1
	# Siivousajo: kuten pelaaja, ajetaan lähimmän tekemättömän kohdan yli kaistan suunnassa.
	var t_reitti := _t() - t0
	var paikat := 0
	k._check_jobs()
	var todo0: Array = []
	for j in k.JOBS[pe.kind()]:
		if j[0] == job:
			todo0 = j[1]
	print("BAL reitin jälkeen %s: eteneminen %.0f %%" % [job, k._progress(pe, job, todo0) * 100.0])
	var dir: Vector2 = k._windrows(pe)[0] if job == "paalaus" else k._field_axis(pe)
	var ohita := {}
	while not done.call() and paikat < 60 and not todo0.is_empty():
		var lp: Vector3 = k.to_local(v.global_position)
		var p := Vector2(lp.x, lp.z)
		var best := Vector2.INF
		for x in int(pe.nx):
			for z in int(pe.nz):
				var q: Vector2 = pe.origin + Vector2(x + 0.5, z + 0.5) * 0.5
				if pe.state_at(q) in todo0 and not ohita.has(Vector2i(q / 4.0)) and p.distance_to(q) < p.distance_to(best):
					best = q
		if best == Vector2.INF:
			break
		ohita[Vector2i(best / 4.0)] = true
		var d := dir if (best - p).dot(dir) >= 0.0 else -dir
		var cx: float = (info.c as Vector3).x
		var base := best - Vector2(-d.y, d.x) * cx
		var pts: Array = []
		var fw3: Vector3 = k.global_basis.inverse() * (-v.global_basis.z)
		k._bezier(pts, p, Vector2(fw3.x, fw3.z).normalized(), base - d * 5.0, d)
		k._line(pts, base - d * 5.0, base + d * 7.0, true)
		stuck += await _follow(v, k._resample(pts), done)
		paikat += 1
		k._check_jobs()
	if paikat > 0:
		print("BAL siivousajo %s: %d kohtaa, %.0f s" % [job, paikat, _t() - t0 - t_reitti])
	var todo: Array = []
	for j in k.JOBS[pe.kind()]:
		if j[0] == job:
			todo = j[1]
	print("BAL työ %s %s %.2f ha: aika %.0f s (%.0f pelimin), reitti %.0f m, ajokerrat %d, jumit %d, valmis %s, jäljellä %.0f %%, palkka %.1f mk, siirto+haku %.0f m" % [
		job, pe.field_name(), pe.area / 10000.0, _t() - t0, (_t() - t0) * 0.4, path.size() * 0.4, passes, stuck, done.call(),
		pe.share(todo) * 100.0 if not todo.is_empty() else 0.0, main.money - m0, siirto])
	await _dismount()


func _ulkona_paaleja(fi: int) -> Array:
	var out: Array = []
	for i in k.tila.bales.size():
		var b: Dictionary = k.tila.bales[i]
		if int(b.field) == fi and not b.lato and not b.get("sold", false):
			out.append(i)
	return out


## Paalit latoon: ajomatka lasketaan (edestakainen paali kerrallaan), piikki ja pudotus pelin omilla toiminnoilla.
func _latoon(fi: int) -> void:
	if k.traktori.implement_id != "":
		k._unhitch()
	await _mount(k.traktori)
	var door: Vector3 = k._lato.root.to_global(k._lato.door)
	var matka := 0.0
	var n := 0
	var m0: float = main.money
	for i in _ulkona_paaleja(fi):
		var node: Node3D = k.bale_nodes[i]
		var bp: Vector3 = node.global_position
		matka += 2.0 * Vector2(bp.x - door.x, bp.z - door.z).length()
		k.traktori.take_bale(node)
		await _f(30)
		k._bale_to_lato()
		await _f(30)
		n += 1
	k._check_jobs()
	await _f(30)
	print("BAL paalit latoon %s: %d paalia, ajomatka %.0f m (~%.0f s nopeudella 4 m/s + 10 s/paali), palkka %.1f mk, valmis %s" % [
		k._pelto(fi).field_name(), n, matka, matka / 4.0 + n * 10.0, main.money - m0, k.tila.is_paid(fi, "latoon")])
	await _dismount()


func _raija() -> void:
	var ids: Array = k.talk_options().filter(func(o: Array) -> bool: return o[0] == "paalit")
	var door: Vector3 = k._lato.root.to_global(k._lato.door)
	var d: Vector3 = k.site.naapuri.drop
	var drop: Vector3 = k.to_global(d)
	var matka := Vector2(drop.x - door.x, drop.z - door.z).length()
	print("BAL Raija: valinta %s" % [ids])
	k.talk_choose("paalit")
	var n: int = k.tila.order_total
	var m0: float = main.money
	await _mount(k.traktori)
	for i in n:
		k._bale_from_lato()
		await _f(30)
		k._deliver_bale()
		await _f(30)
	print("BAL Raija: %d paalia, lato-paalipaikka %.0f m, ajomatka %.0f m (~%.0f s), tulo %.1f mk, first %s" % [
		n, matka, 2.0 * matka * n, 2.0 * matka * n / 4.0 + n * 10.0, main.money - m0, "maatila_kaisua_paalikauppa" in main.tilat.firsts])
	await _dismount()


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	main.mokki.ensure_built()
	tw = 0
	while not main.mokki.kaisua.built and tw < 3000:
		await get_tree().process_frame
		tw += 1
	k = main.mokki.kaisua
	k.rain_force = 0.0
	# Luvun 1 jälkeinen tilanne: näytös I, Santun vinkki kuultu, päivä 5 klo 8.
	var q0 = main.quests
	main.quests = Quests.new()
	main.quests.tarina.lahteet = q0.tarina.lahteet
	for f in ["santtu", "arki_kahvi", "arki_halko", "arki_kalja", "savusauna_loylyt"]:
		main.tilat.first(f, 0.0)
	for l in ["ilta_esitelty", "ilta_auki", "yo_1", "heippalappu", "hommat_3pv", "hommat_ok"]:
		main.quests.tarina.aseta_lippu(l)
	main.quests.heard["m_kaisua"] = true
	main.quests.tarina.aseta("luottamus", 20.0)
	main.mokki.sauna_fixed = true
	main.day = 5
	main.clock_min = 8.0 * 60.0
	await _f(10)
	var door: Vector3 = main.mokki.to_global(Mokki.DOOR_LOCAL)
	var ip: Vector3 = k.to_global(k.isanta.position)
	print("BAL mökin ovi - isäntä %.0f m" % Vector2(door.x - ip.x, door.z - ip.z).length())
	main.walker_out.global_position = ip + Vector3(1.8, 0.5, 0)
	await _f(20)
	main._talk_open("isanta_kaisua", k.isanta)
	await _f(5)
	main._talk_box.close()
	main._talk_end()
	await _f(20)
	print("BAL isäntä tavattu %s" % ("maatila_kaisua_isanta" in main.tilat.firsts))
	var osa := OS.get_environment("BAL_OSA")
	var start := _t()
	var m0: float = main.money
	if osa == "heina" or osa == "":
		for job in ["niitto", "karhous", "paalaus"]:
			await _job(0, job)
		await _latoon(0)
		await _raija()
		print("BAL heinäketju + Raija: rahaa %.1f mk, ajoaika ilman latoa %.0f s" % [main.money - m0, _t() - start])
	if osa == "vilja" or osa == "":
		var mv: float = main.money
		var t1 := _t()
		await _job(1, "puinti")
		var tank: float = k.puimuri.tank
		var pit: Vector3 = k._pit_g()
		var pp: Vector3 = k.puimuri.global_position
		var d := Vector2(pit.x - pp.x, pit.z - pp.z).length()
		k._to_dryer(tank)
		k.puimuri.tank = 0.0
		k.tila.tank = 0.0
		k._check_jobs()
		await _f(30)
		print("BAL kuivuri: %.0f kg, matka %.0f m (~%.0f s ajo + %.0f s purku), viljaketju valmis %s, rahaa %.1f mk, puinti-ajo %.0f s" % [
			tank, d, d / 4.0, tank / 140.0, k.tila.is_paid(1, "kuivuri"), main.money - mv, _t() - t1])
	if osa == "apu":
		# Santun ajo (virheetön reitin seuraaja): pelin oma kesto, aikakerroin 8.
		main.money = 1000.0
		var nopeus := float(OS.get_environment("BAL_RATE")) if OS.get_environment("BAL_RATE") != "" else 8.0
		k.helper_rate_override = nopeus
		var tyot: Array = [[0, "niitto"], [0, "karhous"], [0, "paalaus"], [2, "kynto"], [2, "aestys"], [2, "kylvo"]]
		for a: Array in (tyot if nopeus > 1.0 else tyot.slice(0, 3)):
			var pe = k._pelto(a[0])
			var info := _info(a[1])
			k._check_jobs()
			if k.traktori.implement_id != "":
				k._unhitch()
			k._hitch_now(info.id)
			k.tila.seed = 1.0
			_put(k.traktori, _entry(pe), pe.center)
			var kesto := 0.0
			var ajot := 0
			while not k.tila.is_paid(a[0], a[1]) and ajot < 3:
				k.traktori.fuel = 1.0
				k.tila.seed = 1.0
				k._start_helper(a[0], info)
				if not k.traktori.helper_active():
					break
				var alku := frames
				while k.traktori.helper_active() and frames - alku < 200000:
					k.traktori.fuel = 1.0
					k.tila.seed = 1.0
					await get_tree().process_frame
				kesto += (frames - alku) / 60.0 * nopeus
				ajot += 1
				k._check_jobs()
				var todo: Array = []
				for j in k.JOBS[pe.kind()]:
					if j[0] == a[1]:
						todo = j[1]
				print("BAL apu %s %s ajo %d: kertymä %.0f s (%.0f min), eteneminen %.0f %%, valmis %s" % [a[1], pe.field_name(), ajot, kesto, kesto / 60.0, k._progress(pe, a[1], todo) * 100.0, k.tila.is_paid(a[0], a[1])])
	if osa == "kevat":
		var t2 := _t()
		var mk: float = main.money
		for job in ["kynto", "aestys", "kylvo"]:
			k.tila.seed = 1.0
			await _job(2, job)
		var kivet: Array = k.tila.stones.filter(func(s: Dictionary) -> bool: return int(s.field) == 2 and s.where == "pelto")
		var kasa: Vector3 = k._kasa_pos(2)
		var matka := 0.0
		for s in kivet:
			var sp: Vector3 = s.pos
			matka += 2.0 * Vector2(sp.x - kasa.x, sp.z - kasa.z).length()
		print("BAL kivet Isopelto: %d kiveä, kantomatka yksitellen %.0f m, palkka %.1f mk" % [kivet.size(), matka, kivet.size() * 0.6])
		print("BAL kevätketju (ilman kiviä): rahaa %.1f mk, ajoaika %.0f s" % [main.money - mk, _t() - t2])
	print("BAL valmis, peliaikaa %.0f s" % (_t() - start))
	print("BAL ansiot tie: %s, luottamus %.1f" % [main.quests.tarina.tie, main.quests.tarina.arvo("luottamus")])
	main.quests = q0
