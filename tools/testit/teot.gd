extends Node
## Teot, jotka ennen vain kerrottiin tekstinä, näkyvät nyt (V-755). Osat (TEOT=palju,... , oletus kaikki):
## palju = vihreä vesi, tyhjennys, levät, harjaus varsiharjalla, puhdas ja lämmin palju sekä istuminen vedessä,
## tuvantv, talontv ja yksiontv = istuminen telkkarin eteen mökillä ja kodeissa, kantapoyta = Kympin paikan pöytä,
## laavu = istahdus nuotiolla, heitto = telkkari hotellin ikkunasta.
## Kuvat <osa>_<vaihe>.png, vartalon läpimenot Asento.solids. Ajo: TEOT=palju aja.sh scene teot

const Asento := preload("res://tools/testit/asento.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Palju := preload("res://scripts/palju.gd")

const KAIKKI := ["palju", "tuvantv", "talontv", "laavu", "heitto", "kantapoyta"]

var main
var shot_dir := ""
var vikoja := 0


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("TEOT OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


func _ruudut(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _fys(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _odota(ehto: Callable, s: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while not ehto.call():
		if Time.get_ticks_msec() - t0 > s * 1000.0:
			return false
		await get_tree().process_frame
	return true


func _kuva(nimi: String) -> void:
	await Ruutu.kuva(self, shot_dir.path_join(nimi + ".png"))


func run() -> void:
	await _odota(func() -> bool: return not main.cutscene.busy and main.state == "ulkona", 20.0)
	var osat: Array = Array(OS.get_environment("TEOT").split(",")) if OS.get_environment("TEOT") != "" else KAIKKI
	for o: String in osat:
		await Callable(self, "_o_" + o).call()
	print("TEOT valmis, %d vikaa" % vikoja)


## Oma kamera: katse kohteeseen, pelin kamera pois tieltä.
func _kamera(mista: Vector3, mihin: Vector3, fov := 50.0) -> Camera3D:
	var c := Camera3D.new()
	c.fov = fov
	add_child(c)
	c.look_at_from_position(mista, mihin)
	c.current = true
	return c


func _o_palju() -> void:
	main.mokki.ensure_built()
	main.clock_min = 15.0 * 60.0
	var m: Node3D = main.mokki
	var p: Node3D = m.palju
	var w: Node3D = main.walker_out
	var c := _kamera(p.global_position + Vector3(2.2, 2.6, 2.6), p.global_position + Vector3(0, 0.5, 0))
	w.global_position = p.to_global(Vector3(0.2, 0.3, -1.7))
	await _fys(20)
	m.palju_level = 1.0
	m.palju_dirt = 1.0
	await _ruudut(20)
	await _kuva("palju_1_vihrea")
	m.palju_level = 0.45
	await _ruudut(5)
	await _kuva("palju_2_laskee")
	m.palju_level = 0.0
	await _ruudut(5)
	await _kuva("palju_3_levat")
	# Harjaus: sama kutsu kuin pelissä E pohjassa.
	for vaihe: Array in [[0.85, "a"], [0.55, "b"], [0.25, "c"]]:
		m.palju_dirt = vaihe[0]
		var kesto := 0.0
		while kesto < 1.2:  # kävely paikalleen ja käsien asettuminen
			main._harjaa_paljua(get_process_delta_time())
			await get_tree().process_frame
			kesto += get_process_delta_time()
		for lr: String in ["_r", "_l"]:
			var kasi: Vector3 = p.to_local(w._body.to_global(w._body.bone_position("hand" + lr)))
			var varsi: Transform3D = (p._harja.get_node("Varsi") as Node3D).transform
			var suhde := varsi.affine_inverse() * kasi
			var ero := Vector2(suhde.x, suhde.z).length()
			_ok(ero > 0.06 and ero < 0.13 and suhde.y < Palju.VARSI, "harjaus %s: käsi%s varressa (%.3f m akselista)" % [vaihe[1], lr, ero])
		# Varsi reunan yli: korkeus reunan kohdalla.
		var v: Transform3D = (p._harja.get_node("Varsi") as Node3D).transform
		var alin := INF
		for k in 60:
			var q := v * Vector3(0, Palju.VARSI * k / 59.0, 0)
			var r := Vector2(q.x, q.z).length()
			if r > 0.86 and r < 1.03:
				alin = minf(alin, q.y)
		_ok(alin > Palju.REUNA_Y + 0.01, "harjaus %s: varsi %.2f m, reuna %.2f m" % [vaihe[1], alin, Palju.REUNA_Y])
		main._harjaa_paljua(get_process_delta_time())
		await _kuva("palju_4_harjaus_" + String(vaihe[1]))
	c.look_at_from_position(p.global_position + Vector3(-2.4, 1.7, 1.2), p.global_position + Vector3(0, 0.8, -0.5))
	for i in 20:
		main._harjaa_paljua(get_process_delta_time())
		await get_tree().process_frame
	await _kuva("palju_4_harjaus_sivu")
	await _ruudut(6)
	_ok(not p._harja.visible and not w._body.has_grip("_r"), "harja pois käsistä, kun harjaus loppuu")
	var aika := 0.0
	while aika < 1.0:
		main._harjaa_paljua(get_process_delta_time())
		await get_tree().process_frame
		aika += get_process_delta_time()
	var kasi_r: Vector3 = w._body.to_global(w._body.bone_position("hand_r"))
	c.fov = 28.0
	c.look_at_from_position(kasi_r + Vector3(0.9, 0.7, 1.1), kasi_r - Vector3(0, 0.12, 0))
	main._harjaa_paljua(get_process_delta_time())
	await _kuva("palju_4_kadet")
	await _ruudut(6)
	c.fov = 50.0
	c.look_at_from_position(p.global_position + Vector3(2.2, 2.6, 2.6), p.global_position + Vector3(0, 0.5, 0))
	m.palju_dirt = 0.0
	await _ruudut(4)
	await _kuva("palju_5_puhdas")
	m.palju_level = 1.0
	m.set_tub_fire(true)
	m.tub_fire_time = Mokki.TUB_BURN - Mokki.TUB_HEAT - 1.0
	w.global_position = p.to_global(Vector3(-1.9, 0.3, 1.2))
	await _ruudut(60)
	await _kuva("palju_6_lammin")
	c.queue_free()
	# Istuminen: pelin oma kutsu ja välikohtauksen testikohdat.
	var cs = main.cutscene
	cs.test_pysayta = {"yleis": true, "lahi": true, "jarvi": true}
	main._palju_lepo()
	for kohta: String in ["yleis", "lahi", "jarvi"]:
		if not await _odota(func() -> bool: return cs.test_odottaa == kohta, 30.0):
			_ok(false, "palju: kohtaus jäi ennen kohtaa " + kohta)
			break
		await _ruudut(30)
		if kohta == "yleis":
			var h: Node3D = cs.palju_cast.hero
			_ok(not w.is_visible_in_tree(), "vaatetettu pelaaja ei seiso paljun vieressä")
			var lapi: int = Asento.solids(h, p, 1.6)
			_ok(lapi == 0, "paljussa istuja: läpimenoja %d" % lapi)
		await _kuva("palju_7_" + kohta)
		cs.test_pysayta[kohta] = false
	cs.test_pysayta = {}
	_ok(await _odota(func() -> bool: return not cs.busy, 30.0), "kohtaus päättyi")
	await _ruudut(20)
	_ok(w.is_visible_in_tree() and main.state == "ulkona", "pelaaja takaisin pihalla (tila %s)" % main.state)


## Istujan tarkistus ja kuvat: läpimenot, kamera laskeutunut ja nouseminen palauttaa hahmon ja ohjauksen.
func _istuja(huone: Node3D, nimi: String) -> void:
	var w: Node3D = huone.walker
	_ok(w.istuu, nimi + ": pelaaja istuu")
	if not w.istuu:
		return
	await _ruudut(12)
	await get_tree().create_timer(1.4).timeout
	await _kuva(nimi + "_istuu")
	var lapi: int = Asento.solids(w._body, huone, 1.4)
	_ok(lapi == 0, "%s: läpimenoja %d" % [nimi, lapi])
	_ok(str(huone.hint).contains("Nouse") or huone == main.mokki_int, "%s: vihje '%s'" % [nimi, huone.hint])
	w.nouse()
	await _ruudut(30)
	_ok(w.controls_enabled and w._body.position.length() < 0.05, nimi + ": pelaaja nousi omalle paikalleen")
	await get_tree().create_timer(1.0).timeout


func _o_tuvantv() -> void:
	main.mokki.ensure_built()
	for klo: float in [18.0, 23.0]:
		main.clock_min = klo * 60.0
		main._enter_mokki("ovi")
		await _ruudut(20)
		main.mokki_int.walker.position = Vector3(-3.9, 0, -0.6)
		main.mokki_int.katso_tv()
		await _istuja(main.mokki_int, "tuvantv_%d" % int(klo))
		_ok(not main.mokki_int._tv_screen.visible, "tuvan telkkari sammui")
		main.mokki_int.leave()
		main._on_mokki_exited()
		await _ruudut(20)


func _o_talontv() -> void:
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	for v: Array in [["talo", 9.0], ["kerrostalo", 14.0], ["talo", 1.0]]:
		main.clock_min = float(v[1]) * 60.0
		main._enter_talo("ovi", v[0])
		await _ruudut(30)
		main.talo_int.set_kalusteet({"sanky": true, "poyta": true, "jaakaappi": true, "nojatuoli": true})
		await _ruudut(10)
		main._on_talo_acted("tv")
		await _istuja(main.talo_int, "talontv_%s_%d" % [v[0], int(v[1])])
		_ok(not main.talo_int._tv_ruutu.visible, "kodin telkkari sammui")
	main.talo_int.leave()


func _o_laavu() -> void:
	main.clock_min = 19.0 * 60.0
	main._start_mopo()
	var mt: Node3D = main.mopo_trip
	mt.set_world("neittava")
	var vl: Node3D = mt.neittava
	mt.mopo.position = vl.laavu_fire + Vector3(4.0, 0.6, 0)
	await _fys(20)
	main._mopo_dismount()
	await _fys(10)
	main.has_sausage = false
	main.cutscene.test_pysayta = {"istuu": true}
	main._laavu_rest()
	if not await _odota(func() -> bool: return main.cutscene.test_odottaa == "istuu", 30.0):
		_ok(false, "laavu: istahdus ei alkanut")
		return
	await _ruudut(40)
	var h: Node3D = main.cutscene.laavu_cast.hero
	var lapi: int = Asento.solids(h, vl, 1.6)
	_ok(lapi == 0, "laavulla istuja: läpimenoja %d" % lapi)
	await _kuva("laavu_istuu")
	main.cutscene.test_pysayta = {}
	_ok(await _odota(func() -> bool: return not main.cutscene.busy, 30.0), "laavun kohtaus päättyi")


func _o_heitto() -> void:
	if main.mopo_trip == null or not main._in_vaala:
		main._start_mopo()
	main.mopo_trip.set_world("vaala")
	await _fys(20)
	main._enter_hotel()
	await _ruudut(40)
	var si: Node3D = main.siitari_int
	si.walker.position = si._band[0].position + Vector3(0.6, 0, 1.4)
	await _ruudut(10)
	var alku: Vector3 = si.walker._body.global_position
	si.throw_tv()
	await _ruudut(2)
	si.heitto.test_pysayta = {"nosto": true, "heilahdus": true, "irti": true, "ikkuna": true}
	for k: String in ["nosto", "heilahdus", "irti", "ikkuna"]:
		if not await _odota(func() -> bool: return is_instance_valid(si.heitto) and si.heitto.test_odottaa == k, 20.0):
			_ok(false, "heitto: kohta %s jäi tulematta" % k)
			break
		await _ruudut(4)
		await _kuva("heitto_%d_%s" % [["nosto", "heilahdus", "irti", "ikkuna"].find(k) + 1, k])
		if k in ["nosto", "heilahdus"]:
			for i in 2:
				var hh: Node3D = si.heitto._heittajat[i]
				for lr: String in ["_l", "_r"]:
					var q: Vector3 = si._tv.to_local(hh.to_global(hh.bone_position("hand" + lr)))
					var rako := maxf(absf(q.x) - 0.35, 0.0) + maxf(absf(q.y) - 0.275, 0.0) + maxf(absf(q.z) - 0.25, 0.0)
					_ok(rako < 0.16, "heitto %s: heittäjän %d ranne%s %.2f m telkkarin pinnasta" % [k, i, lr, rako])
		si.heitto.test_pysayta[k] = false
	_ok(await _odota(func() -> bool: return not is_instance_valid(si.heitto), 20.0), "heitto päättyi")
	await _ruudut(10)
	_ok(not si._tv.visible and si.walker._body.global_position.distance_to(alku) < 0.3, "telkkari pihalla, pelaaja takaisin paikallaan")
	await _kuva("heitto_5_jalkeen")
	si.leave()


func _o_kantapoyta() -> void:
	main.clock_min = 20.0 * 60.0
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main._enter_kajaani()
	await _ruudut(30)
	main._enter_kbaari("kympin_paikka")
	await _ruudut(40)
	var kb: Node3D = main.kbaari_int
	_ok(kb.kind == "kympin_paikka", "Kympin paikka auki")
	kb.walker.position = kb.spots["porukka"][0]
	await _kuva("kantapoyta_ennen")
	kb._istu_poytaan()
	kb.say(kb._seated[0], "Istu alas, nuori mies.", 4.0)
	await _istuja(kb, "kantapoyta")
