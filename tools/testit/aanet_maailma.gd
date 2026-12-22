extends Node
## Askelten alustat, askeläänet ja taustaäänet oikeassa pelimaailmassa (alusta.gd, taustaaanet.gd). Kaksi osaa:
##   aja.sh --headless scene mokkiaanet      mökin piha, laituri, kuisti, järvi, metsä ja Vaalan kartta
##   aja.sh --headless scene kajaani_aanet   Kajaanin kadut ja kosket, kaupan sisätila
## Kuunneltava näyte pelin omasta miksauksesta (piha, laituri, mopo, yö; ajat lokissa "NAYTE"):
##   AJO_RESOLUUTIO=320x180 aja.sh --video scene mokkiaanet_nayte
## Kävelijä siirretään jokaiseen paikkaan ja kävelytetään; luetaan alusta, soineet askeläänet (SFX-soittimet) ja taustan tila.

const Mokki := preload("res://scripts/mokki.gd")
const Vaala := preload("res://scripts/vaala.gd")
const Alusta := preload("res://scripts/alusta.gd")

var main
var vikoja := 0
var _soineet := {}  # tiedosto -> kertaa


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("AM OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


func _kirjaa(n: Node) -> void:
	if (n is AudioStreamPlayer or n is AudioStreamPlayer3D) and n.stream != null:
		var f: String = n.stream.resource_path.get_file()
		_soineet[f] = int(_soineet.get(f, 0)) + 1


func _fysiikka(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Kävelyttää jalan kulkijaa w maailman pisteestä gp hetken eteenpäin; palauttaa viimeisen alustan.
func _kavele(w: CharacterBody3D, gp: Vector3, kohti: Vector3) -> String:
	w.global_position = gp
	w.look_at(Vector3(kohti.x, gp.y, kohti.z))
	w.velocity = Vector3.ZERO
	await _fysiikka(12)
	_soineet.clear()
	Input.action_press("forward")
	await _fysiikka(45)
	Input.action_release("forward")
	await _fysiikka(6)
	return w.surface


func _odota_tausta(paikka: String, nimi: String) -> void:
	main.taustat._tutki_t = 0.0
	await _fysiikka(4)
	var t: Dictionary = main.taustat.tila
	var kerrokset: Dictionary = main.taustat._kohde
	_ok(t.paikka == paikka, "%s: tausta '%s' (vesi %.0f m, metsä %.2f, rakennettu %.2f), kerrokset %s" % [nimi, t.paikka,
		minf(float(t.vesi), 999.0), t.metsa, t.rakennettu, kerrokset.keys()])
	var soi := 0
	for a: String in kerrokset:
		if main.taustat._soi.has(a) and main.taustat._soi[a].playing:
			soi += 1
	_ok(soi == kerrokset.size() and soi > 0, "%s: kaikki %d kerrosta soi" % [nimi, soi])


func _paikka(w: CharacterBody3D, nimi: String, gp: Vector3, kohti: Vector3, alustat: Array) -> void:
	var a: String = await _kavele(w, gp, kohti)
	var odotetut := []
	for x: String in alustat:
		for e: Array in Alusta.AANET[x]:
			odotetut.append_array(Sfx.FILES[e[0]][0])
	var askelia := 0
	for f: String in _soineet:
		if f in odotetut:
			askelia += _soineet[f]
	_ok(a in alustat, "%s: alusta '%s' (odotettu %s)" % [nimi, a, alustat])
	_ok(askelia >= 1, "%s: askelia %d, soineet %s" % [nimi, askelia, _soineet.keys()])


func run(osa: String) -> void:
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is AudioStreamPlayer or n is AudioStreamPlayer3D:
			_kirjaa.call_deferred(n))
	main.clock_min = 12.0 * 60.0
	if osa == "nayte":
		await _nayte()
	elif osa == "mokki":
		await _mokki_ja_vaala()
	else:
		await _kajaani_ja_sisat()
	print("AM VALMIS, vikoja %d" % vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)


func _mokki_ja_vaala() -> void:
	var m: Node3D = main.mokki
	var w: CharacterBody3D = main.walker_out
	w.controls_enabled = true
	var dl: Vector3 = Mokki.DOCK_LOCAL
	await _paikka(w, "mökin piha", m.gpos(Mokki.MOPO_LOCAL + Vector3(1.2, 0.4, 0.3)), m.gpos(Vector3.ZERO), ["grass", "gravel", "meadow", "asphalt"])
	print("AM tieto: pihan alusta ", w.surface)
	await _odota_tausta("maaseutu", "mökin piha")
	var kuisti: Vector3 = m.porch_pos(0.9)
	w.global_position = kuisti + Vector3(0, 0.1, 0)
	w.velocity = Vector3.ZERO
	await _fysiikka(20)
	var kl: Vector3 = m.to_local(w.global_position)
	_ok(w.alusta_fn.call(w) == "wood", "kuistin kansi on puuta: alusta '%s', kohta %s, lattialla %s, törmäyksiä %d" % [
		w.alusta_fn.call(w), kl.snappedf(0.01), w.is_on_floor(), w.get_slide_collision_count()])
	await _paikka(w, "laituri", m.gpos(Vector3(dl.x, 0.6, dl.z - 6.0)), m.gpos(Vector3(dl.x, 0.6, dl.z)), ["dock"])
	await _odota_tausta("maaseutu", "laituri")
	_ok(float(main.taustat.tila.vesi) < 20.0 and main.taustat._kohde.has("tausta_ranta_1"), "laituri: rannan liplatus soi")
	# Sama paikka yöllä ja sateella.
	main.clock_min = 24.0 * 60.0 + 60.0
	await _odota_tausta("maaseutu", "laituri klo 1")
	_ok(main.taustat._kohde.has("tausta_yo_1") and not main.taustat._kohde.has("tausta_kesailta_1"), "laituri klo 1: yön äänet")
	main.clock_min = 12.0 * 60.0
	# Vaalan kartta: mopolla liikkeelle, pois selästä ja jokaisesta maankäytöstä yksi piste läheltä.
	main._start_mopo()
	for car: Node3D in main.mopo_trip._cars:
		car.process_mode = Node.PROCESS_MODE_DISABLED
	await _fysiikka(20)
	main._mopo_dismount()
	await _fysiikka(10)
	var k: Node3D = main.mopo_trip.world
	var p0: Vector3 = k.to_local(w.global_position)
	var etsi := {"metsä": [Vaala.FOREST, ["forest"]], "piha": [Vaala.YARD, ["grass"]], "pelto": [Vaala.FIELD, ["grass"]],
		"tie": [Vaala.ROAD, ["asphalt", "gravel"]], "piennar": [Vaala.SHOULDER, ["gravel"]]}
	for nimi: String in etsi:
		var p := _lahin(k, p0, etsi[nimi][0])
		if p == Vector3.INF:
			print("AM ei tarkistettu: %s puuttuu läheltä" % nimi)
			continue
		await _paikka(w, "Vaala, " + nimi, k.to_global(Vector3(p.x, k.h(p.x, p.z) + 0.3, p.z)), k.to_global(p + Vector3(1, 0, 0)), etsi[nimi][1])
	main.taustat._tutki_t = 0.0
	await _fysiikka(4)
	print("AM tieto: Vaala tila ", main.taustat.tila, " kerrokset ", main.taustat._kohde.keys())
	_ok(String(main.taustat.tila.paikka) in ["kyla", "maaseutu"], "Vaala: tausta %s" % main.taustat.tila.paikka)


## Lähin maastopiste, jonka ympärillä 2 m on samaa maankäyttöä.
func _lahin(k: Node3D, p0: Vector3, koodi: int) -> Vector3:
	for r in range(4, 700, 6):
		for i in 24:
			var a := TAU * i / 24.0 + r
			var p := Vector3(p0.x + cos(a) * r, 0, p0.z + sin(a) * r)
			p.y = k.h(p.x, p.z)
			var sama := true
			var s := 0.6 if koodi in [Vaala.SHOULDER, Vaala.ROAD] else 3.0
			for o: Vector3 in [Vector3.ZERO, Vector3(s, 0, 0), Vector3(-s, 0, 0), Vector3(0, 0, s), Vector3(0, 0, -s)]:
				if k.drive_code(p + o) != koodi:
					sama = false
					break
			if sama and not _este(k, p):
				return p
	return Vector3.INF


## Onko pisteessä talo tai muu kappale maaston yllä (kapseli ei mahtuisi).
func _este(k: Node3D, p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(k.to_global(p + Vector3(0, 30, 0)), k.to_global(p + Vector3(0, 0.6, 0)))
	return not k.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _kajaani_ja_sisat() -> void:
	main._ensure_kajaani()
	var k: Node3D = main.kajaani
	k.ensure_built()
	main._enter_kajaani()
	for car: Node3D in k.cars:
		car.process_mode = Node.PROCESS_MODE_DISABLED
	await _fysiikka(30)
	var w: CharacterBody3D = k.walker
	w.controls_enabled = true
	var a: Vector3 = k.to_global(k.spots.asema[0])
	await _paikka(w, "Kajaanin asema", w.global_position + Vector3(0, 0.1, 0), a, ["asphalt", "gravel", "grass"])
	await _odota_tausta("kaupunki", "Kajaanin asema")
	var koskia := 0
	for n: Node in k.find_children("*", "AudioStreamPlayer3D", true, false):
		if n.stream != null and n.stream.resource_path.get_file() == "tausta_koski.ogg":
			koskia += 1
	_ok(koskia >= 1, "Kajaanin koskien kohina: %d lähdettä" % koskia)
	# Kauppa: laattalattia ja kylmäkoneiden humina.
	main._enter_shop()
	await _fysiikka(20)
	var sw: CharacterBody3D = main.interior.walker
	_soineet.clear()
	for suunta: String in ["back", "forward", "left"]:
		Input.action_press(suunta)
		await _fysiikka(40)
		Input.action_release(suunta)
	_ok(sw.alusta == "tile" and _soineet.keys().any(func(f: String) -> bool: return f.begins_with("askel_laatta")),
		"kauppa: alusta '%s', soineet %s" % [sw.alusta, _soineet.keys()])
	await _odota_tausta("kauppa", "kauppa")


func _merkki(t: String) -> void:
	print("NAYTE %.1f s: %s" % [Engine.get_process_frames() / 30.0, t])


func _sekunnit(s: float) -> void:
	await _fysiikka(int(s * Engine.physics_ticks_per_second))


func _kulje(w: CharacterBody3D, gp: Vector3, kohti: Vector3, s: float, juoksu := false) -> void:
	w.global_position = gp
	w.look_at(Vector3(kohti.x, gp.y, kohti.z))
	Input.action_press("forward")
	if juoksu:
		Input.action_press("sprint")
	await _sekunnit(s)
	Input.action_release("forward")
	Input.action_release("sprint")


func _nayte() -> void:
	var m: Node3D = main.mokki
	var w: CharacterBody3D = main.walker_out
	w.controls_enabled = true
	w.stamina = 100.0
	var dl: Vector3 = Mokki.DOCK_LOCAL
	_merkki("mökin piha, kävely soralla")
	await _kulje(w, m.gpos(Mokki.MOPO_LOCAL + Vector3(1.2, 0.4, 0.3)), m.gpos(Vector3.ZERO), 8.0)
	_merkki("laituri")
	await _kulje(w, m.gpos(Vector3(dl.x, 0.6, dl.z - 12.0)), m.gpos(Vector3(dl.x, 0.6, dl.z)), 6.0)
	Sfx.play("molskahdus")
	await _sekunnit(6.0)
	_merkki("mopo lähtee ja kiihtyy")
	main._start_mopo()
	await _sekunnit(3.0)
	main.mopo_trip.mopo.autopilot = Vector2(1, 0)
	await _sekunnit(9.0)
	main.mopo_trip.mopo.autopilot = Vector2(-0.4, 0)
	await _sekunnit(3.0)
	main.mopo_trip.mopo.autopilot = Vector2.INF
	main._mopo_dismount()
	_merkki("metsässä jalan")
	await _sekunnit(1.0)
	var k: Node3D = main.mopo_trip.world
	var p := _lahin(k, k.to_local(w.global_position), Vaala.FOREST)
	await _kulje(w, k.to_global(p + Vector3(0, 0.3, 0)), k.to_global(p + Vector3(1, 0, 0)), 7.0, true)
	_merkki("yö samassa paikassa")
	main.clock_min = 25.0 * 60.0
	await _sekunnit(9.0)
	_merkki("loppu")
