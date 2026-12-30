extends Node
## Tarinan ja päivän pienet viat (docs/avoimet-viat.md V-644, V-652), tarkistukset pelin omassa maailmassa:
## `--osa=vaala`: vain T1 ja T3, `--osa=mokki`: vain T2 ja T4–T9.
## T1 lavan näppäinohjeet ovat hint_bar.gd:llä eivätkä infotekstissä (alku, tanssi, tulos), T2 kauppa-auto lähtee, vaikka
## pelaaja seisoo luukulla, T3 ratsian opaste kertoo matkan ja neuvoo ohi ajaneen takaisin, T4 vilja kelpaa vain suppilon
## aukon päältä ja kytkentäopaste ohjaa seuraavan työn koneeseen, T5 Santtu tulee tuvasta ulos pelaajan mukana eikä hyppää kannolle,
## T6 työkoneet irti konevajan tolpista, T7 pedot vaihtelevat, T8 Santtu pysähtyy kahville, T9 mopo ei peitä puhevihjettä.
## Ajo: aja.sh scene tarinaviat. Kuvat: _lava_alku, _lava_tanssi, _lava_tulos, _ratsia_ohi.

const Ruutu := preload("res://tools/testit/ruutu.gd")

var main
var vikoja := 0


func _ok(c: bool, t: String) -> void:
	print(("TV OK " if c else "TESTI VIKA ") + t)
	if not c:
		vikoja += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _kuva(nimi: String) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			await Ruutu.kuva(self, a.substr(7).replace(".png", "_%s.png" % nimi))


func run() -> void:
	main._note.visible = false
	main.quests.tarina.aseta_lippu("yo_1")  # prologi ohi: kauppa-auto ei tule ensimmäisenä iltana
	main.mokki.ensure_built()
	while not main.mokki.kaisua.built:
		await get_tree().process_frame
	var piha: Vector3 = main.Mokki.RIDE_LOCAL + Vector3(6.0, 0, 3.0)
	main.walker_out.global_position = main.mokki.to_global(Vector3(piha.x, main.Mokki.h(piha.x, piha.z) + 0.5, piha.z))
	await _frames(20)
	if not "--osa=vaala" in OS.get_cmdline_user_args():
		await _kauppa_auto()
		_kaisua()
		_tolpat()
		_pedot()
		await _santtu_ulos()
		await _kahvi_ja_mopo()
		await _mopon_vihje()
	if "--osa=mokki" in OS.get_cmdline_user_args():
		print("TV valmis, vikoja %d" % vikoja)
		get_tree().quit()
		return
	main.day = 5
	main.clock_min = 21.5 * 60.0
	main._test_mopo("vaala")  # mopo Siitarin ovelle ja Vaalan kartta näkyviin
	for i in 10:
		await get_tree().physics_frame
	_ok(main.mopo_trip.vaala != null and main._vaala_valmis(), "T3 Vaalan kartta rakennettu")  # kysely rakentaa kartan heti (mopo_trip.gd)
	await _frames(10)
	await _ratsia()
	await _lava()
	print("TV valmis, vikoja %d" % vikoja)
	get_tree().quit()


func _kauppa_auto() -> void:
	var ka: Node3D = main.kauppa_auto
	main.clock_min = 12.0 * 60.0
	main._kauppa_auto_t = main.KAUPPA_AUTO_DELAY
	Engine.time_scale = 6.0
	var t0 := Time.get_ticks_msec()
	while ka.state != "parked" and Time.get_ticks_msec() - t0 < 40000:
		await get_tree().process_frame
	_ok(ka.state == "parked", "T2 kauppa-auto tuli: %s" % ka.state)
	var paikka: Vector3 = main.mokki.to_global(ka.hatch_pos())
	main.walker_out.global_position = paikka + Vector3(0, 0.3, 0)
	await _frames(5)
	_ok(main.walker_out.global_position.distance_to(paikka) < 2.4, "T2 pelaaja luukulla")
	var ennen: float = ka.wait_t
	t0 = Time.get_ticks_msec()
	while ka.state == "parked" and ka.wait_t > ennen - 3.0 and Time.get_ticks_msec() - t0 < 10000:
		await get_tree().process_frame
	_ok(ka.wait_t < ennen, "T2 odotus kuluu luukullakin: %.1f -> %.1f s" % [ennen, ka.wait_t])
	ka.wait_t = 0.2
	t0 = Time.get_ticks_msec()
	while ka.state == "parked" and Time.get_ticks_msec() - t0 < 10000:
		await get_tree().process_frame
	_ok(ka.state != "parked", "T2 auto lähti: %s" % ka.state)
	Engine.time_scale = 1.0


## Santtu on tuvassa, kun pelaaja lähtee: hän tulee pihalle kuistin eteen ja kävelee kannolleen (V-645).
func _santtu_ulos() -> void:
	var mk: Node3D = main.mokki
	main.clock_min = 13.0 * 60.0
	for ovi: String in ["ovi", "ovi2"]:
		main._enter_mokki(ovi)
		await _frames(10)
		main.mokki_int.santtu_come()
		await _frames(30)
		_ok(main.mokki_int.santtu_in, "T5 Santtu tuvassa")
		main.mokki_int.exit_door = ovi
		main._on_mokki_exited()
		await _frames(4)
		var s: Vector3 = mk.santtu.position
		var o: Vector3 = mk.DOOR2_LOCAL if ovi == "ovi2" else mk.DOOR_LOCAL
		var d := Vector2(s.x - o.x, s.z - o.z).length()
		_ok(d < 6.5 and mk.santtu.visible and absf(s.y - mk.walk_y(s.x, s.z)) < 0.1, "T5 %s: Santtu kuistin edessä pihalla (%.1f m ovesta, %.2f m maasta, näkyvissä %s)" % [ovi, d, s.y - mk.walk_y(s.x, s.z), mk.santtu.visible])
		if ovi == "ovi":
			await _kuva("santtu_ulos")
		var t0 := Time.get_ticks_msec()
		Engine.time_scale = 4.0
		while mk.santtu_out() and Time.get_ticks_msec() - t0 < 20000:
			await get_tree().process_frame
		Engine.time_scale = 1.0
		_ok(mk.santtu.position.distance_to(mk.santtu_seat()) < 0.1, "T5 %s: Santtu istuu kannollaan" % ovi)


## T7 (V-652): päivän toinen peto on eri laji ja tulee vasta selvästi myöhemmin, eikä peto tule kauppa-auton luo.
func _pedot() -> void:
	main._beast_viime = "karhu"
	_ok(main._pedon_laji() == "susi", "T7 karhun jälkeen susi")
	main._beast_viime = "susi"
	_ok(main._pedon_laji() == "karhu", "T7 suden jälkeen karhu")
	main.player = main.walker_out
	var auto: Node3D = main.kauppa_auto
	var tila0: String = auto.state
	auto.state = "parked"
	main.walker_out.global_position = auto.global_position + Vector3(8, 0.5, 0)
	_ok(main._auto_lahella(), "T7 auton lähellä ei petoa")
	main.walker_out.global_position = auto.global_position + Vector3(90, 0.5, 0)
	_ok(not main._auto_lahella(), "T7 kaukana autosta peto voi tulla")
	auto.state = tila0


## T8 (V-652): Santtu pysähtyy kesken kävelyn, kun pelaaja tuo kahvin, ja jatkaa, kun kuppia ei ole.
func _kahvi_ja_mopo() -> void:
	var mk: Node3D = main.mokki
	main.player = main.walker_out
	mk.santtu_teleport(mk.SANTTU_LOCAL + Vector3(14, 0, 6), mk.SANTTU_LOCAL)
	mk.santtu_go_home()
	await _frames(5)
	main._carry = "kahvi"
	main.walker_out.global_position = mk.santtu.global_position + Vector3(2.5, 0.3, 0)
	await _frames(20)
	var p0: Vector3 = mk.santtu.position
	await _frames(40)
	_ok(mk.santtu.position.distance_to(p0) < 0.01 and mk.santtu.current() == "Idle", "T8 Santtu pysähtyi ottamaan kahvin")
	main._carry = ""
	await _frames(40)
	_ok(mk.santtu.position.distance_to(p0) > 0.1 and mk.santtu.current() == "Walk", "T8 Santtu jatkaa matkaa ilman kuppia")


## T9 (V-652): mopo Santun vieressä ei peitä puhevihjettä; pelkän mopon vieressä vihje on mopon.
func _mopon_vihje() -> void:
	var mk: Node3D = main.mokki
	var mp: Node3D = main.mopo_trip.mopo if main.mopo_trip != null else null
	if mp == null:
		main._mopo_board()
		await _frames(20)
		main._mopo_dismount()
		await _frames(5)
		mp = main.mopo_trip.mopo
	mp.visible = true
	mk.santtu_teleport(mk.SANTTU_LOCAL, mk.SANTTU_LOCAL + Vector3(0, 0, 1))
	await _frames(5)
	var santtu: Vector3 = mk.santtu.global_position
	var suunta: Vector3 = Vector3(1, 0, 0)
	for koe: Array in [["Santun ja mopon vieressä", 1.6, false], ["vain mopon vieressä", 14.0, true]]:
		var p: Vector3 = mk.to_local(santtu + suunta * float(koe[1]))
		main.walker_out.global_position = mk.to_global(Vector3(p.x, main.Mokki.h(p.x, p.z) + 0.1, p.z))
		mp.global_position = main.walker_out.global_position + Vector3(0, 0.3, 1.6)
		await _frames(12)
		var v: String = main._hint.text
		_ok(("mopon selkään" in v) == bool(koe[2]) and v != "", "T9 %s: '%s'" % [koe[0], v])


## T6 (V-650): pihaan pysäköidyn työkoneen mikään osa ei ole konevajan etusivun tolpassa.
func _tolpat() -> void:
	var k: Node3D = main.mokki.kaisua
	var inv: Transform3D = k._konevaja.root.global_transform.affine_inverse()
	var tolpat: Array[AABB] = []
	for i in 6:  # kaisua_koneet.gd konevaja: 14 x 7 m, tolpat 0,16 m
		tolpat.append(AABB(Vector3(-6.9 + i * 2.76 - 0.08, 0.0, -3.48), Vector3(0.16, 3.6, 0.16)))
	for id: String in k.koneet:
		k._place(k.koneet[id].root, k.site.home[id][0], k.site.home[id][1])
		var osuu := 0
		for mi: MeshInstance3D in (k.koneet[id].root as Node3D).find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null:
				continue
			var xf := inv * mi.global_transform
			var kolmiot := mi.mesh.get_faces()
			for j in range(0, kolmiot.size() - 2, 3):
				for e in 3:
					var p0 := xf * kolmiot[j + e]
					var p1 := xf * kolmiot[j + (e + 1) % 3]
					for t in tolpat:
						if t.intersects_segment(p0, p1) != null:
							osuu += 1
		_ok(osuu == 0, "T6 %s ei ole konevajan tolpissa (%d särmää)" % [id, osuu])


func _kaisua() -> void:
	var ks: Node3D = main.mokki.kaisua
	var ku: Node3D = ks._kuivuri.root
	for koe: Array in [[Vector3(0, 0, 0), true], [Vector3(1.05, 0, -0.95), true], [Vector3(1.6, 0, 0), false], [Vector3(0, 0, 1.4), false]]:
		var p: Vector3 = ku.to_global((ks._kuivuri.pit as Vector3) + (koe[0] as Vector3) + Vector3(0, 2.0, 0))
		_ok(ks._pit_paalla(p, ks.PIT_VARA) == koe[1], "T4 putki %s suppilosta: %s" % [koe[0], "kelpaa" if koe[1] else "ei kelpaa"])
	# Opaste: tarvittava kone 8 m päässä voittaa turhan koneen 5 m päässä, mutta ei konetta, joka on jo kytkettävissä.
	ks._tarve_ms = 0
	var tarve: Array = ks._tarvittavat_koneet()
	_ok(not tarve.is_empty(), "T4 seuraavan työn koneet: %s" % [tarve])
	if tarve.is_empty():
		return
	var tarpeen: String = tarve[0]
	var turha := ""
	var paikat := {}
	for id: String in ks.koneet:
		paikat[id] = ks.koneet[id].root.global_position
		if not id in tarve and turha == "":
			turha = id
		ks.koneet[id].root.global_position += Vector3(500, 0, 0)
	for koe: Array in [[8.0, 5.0, tarpeen], [8.0, 1.0, turha]]:
		for par: Array in [[tarpeen, koe[0]], [turha, koe[1]]]:
			var info: Dictionary = ks.Koneet.IMPLEMENTS[par[0]]
			var t0: Vector3 = ks.traktori.link_point() if info.mount == "nostin" else ks.traktori.hitch_point()
			ks.koneet[par[0]].root.global_position = t0 + Vector3(par[1], 0, 0)
		var nb: Array = ks._nearest_implement()
		_ok(not nb.is_empty() and nb[0] == koe[2], "T4 opaste: %s %.0f m, %s %.0f m -> %s" % [tarpeen, koe[0], turha, koe[1], nb])
	for id: String in paikat:
		ks.koneet[id].root.global_position = paikat[id]


func _ratsia() -> void:
	main.ratsia_force = true
	main._ratsia_roll()
	main.ratsia_force = false
	var r: Node3D = main._ratsia
	_ok(r != null and is_instance_valid(r), "T3 ratsia tien varressa")
	if r == null:
		return
	var mp: CharacterBody3D = main.mopo_trip.mopo
	var vl: Node3D = main.mopo_trip.vaala
	var i: int = r.get_meta("tie")[0]
	var dir: Vector3 = vl.road_dir(i)
	var sp: Vector3 = r.stop_pos
	for koe: Array in [[-20.0, "jarruta"], [-5.0, "jarruta"], [16.0, "ohi"]]:
		var p: Vector3 = sp + dir * float(koe[0])
		mp.position = Vector3(p.x, vl.h(p.x, p.z) + 0.4, p.z)
		mp.speed = 6.0  # ei pysähdy testin aikana
		main._hint.text = ""
		main._ratsia_logic()
		var v: String = main._hint.text
		_ok(String(koe[1]) in v and main._ratsia_stage == "warned", "T3 %+.0f m: '%s' (%s)" % [koe[0], v, main._ratsia_stage])
	mp.speed = 0.0
	mp.velocity = Vector3.ZERO
	mp.rotation.y = atan2(dir.x, dir.z)  # keula takaisin kohti poliisia, joka näkyy kuvassa
	await _frames(40)  # kamera seuraa perille
	await _kuva("ratsia_ohi")
	main._ratsia_stage = "done"


func _lava() -> void:
	main.mopo_trip.mopo.speed = 0.0
	main.mopo_trip.mopo.position = main.mopo_trip.vaala.lava_door + Vector3(0, 0.6, 0)
	await _frames(30)
	main._enter_lava(true)
	await _frames(60)
	var lg = main._lava_game
	_ok(lg != null, "T1 lavalla")
	if lg == null:
		return
	var tarkista := func(vaihe: String) -> void:
		_ok(lg._keys._text != "" and not "[" in lg._info.text, "T1 %s: ohje '%s', info '%s'" % [vaihe, lg._keys._text, lg._info.text.replace("\n", " / ")])
	tarkista.call("alku")
	await _kuva("lava_alku")
	lg._start_dance("humppa")
	await _frames(40)
	tarkista.call("tanssi")
	await _kuva("lava_tanssi")
	lg._t = lg.SONG - 0.05
	await _frames(20)
	tarkista.call("tulos")
	await _kuva("lava_tulos")
