extends Node
## Vanhat viestit eivät palaa ruudulle (V-752), tekstit ja paikat seuraavat pelin kelloa (V-754), väärät tekstit (V-757) ja
## hotellin ovesta tullaan ulos samasta ovesta (V-693). Ajo: aja.sh --headless scene viestit_kello

const Golf := preload("res://scripts/rikos/porukka_golf.gd")

var main
var vikoja := 0


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("KELLO OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


func _fys(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _klo(h: float, wd := -1) -> void:
	main.clock_min = h * 60.0
	if wd >= 0:
		main.day = 14 + wd + 1  # kolmas viikko, wd = main.WEEKDAYS


func _teksti() -> String:
	return str(main._msg.text)


func _tyhjaa() -> void:
	main._msg.text = ""  # suoraan: _show_message siirtäisi keskeytyneen viestin jonoon
	main._msg_time = 0.0
	main._msg_queue.clear()


## Tuleeko teksti ruudulle s sekunnissa (aika eikä ruutumäärä: ilman kuvaa ruudut menevät ohi hetkessä).
func _tulee(alku: String, s: float) -> bool:
	var t := 0.0
	while t < s:
		await get_tree().process_frame
		t += get_process_delta_time()
		if _teksti().begins_with(alku):
			return true
	return false


func run() -> void:
	var n := 0
	while (main.cutscene.busy or main.state != "ulkona") and n < 600:
		await get_tree().process_frame
		n += 1
	main.mokki.ensure_built()
	main._note.visible = false
	main._testi_hud = true  # viestijono etenee vain mittarien kanssa, ja aja.sh piilottaa ne (--nohud)
	main._hud.visible = true
	_klo(12.0, 0)
	await _fys(30)
	await _viestit()
	_tekstit()
	await _kauppa_auto()
	await _vaala()
	_kajaani()
	print("KELLO valmis, vikoja %d" % vikoja)


## V-752: keskeytynyt viesti palaa lyhyen puheen jälkeen, muttei kun aikaa on kulunut; idea ei tule tehdystä tehtävästä.
func _viestit() -> void:
	for v: Array in [[2.0, true], [30.0, false]]:
		_tyhjaa()
		main._show_message("Testiviesti, joka jää kesken puheen alkaessa.", 4.0)
		await _fys(5)
		main._talk_open("santtu", main.mokki.santtu, "Terve.")
		main._advance_clock(v[0])
		await _fys(3)
		main._talk_box.close()
		var nakyi: bool = await _tulee("Testiviesti", 2.5)
		if nakyi != v[1]:
			print("KELLO tila: viesti '%s' (%.1f s), jono %s, hud %s, puhe %s" % [_teksti(), main._msg_time, main._msg_queue, main._hud.visible,
				main._talk_box.is_open()])
		_ok(nakyi == v[1], "%d min puheen jälkeen keskeytynyt viesti %s" % [int(v[0]), "palaa" if v[1] else "ei palaa"])
	var q := {"id": "testi", "title": "Testi", "text": "x", "idea": "Testi-idea tulee.", "done": "first:testi_tehty"}
	for tehty in [false, true]:
		_tyhjaa()
		main.tilat.firsts.erase("testi_tehty")
		main._show_message("Edellinen viesti.", 0.4)
		main._idea_viesti(q)
		if tehty:
			main.tilat.firsts.append("testi_tehty")
		var tuli: bool = await _tulee("Testi-idea", 3.0)
		_ok(tuli != tehty, "idea %s, kun tehtävä on %s" % ["ei tule" if tehty else "tulee", "tehty" if tehty else "tekemättä"])
	main.tilat.firsts.erase("testi_tehty")
	_tyhjaa()


## V-757 ja V-754: tekstit, jotka eivät tarvitse paikkaa.
func _tekstit() -> void:
	_ok(Golf.riisu("Joni: \"Moi.\"") == "Moi.", "golf: puhujan nimi ja lainausmerkit pois")
	_ok(Golf.riisu("Isäntä: \"A.\" Isäntä katsoo. \"B.\"") == "\"A.\" Isäntä katsoo. \"B.\"", "golf: kerronta säilyttää lainausmerkit")
	_ok(Golf.riisu("Päivää.") == "Päivää.", "golf: tavallinen rivi ennallaan")
	var golf: Object = main.rikos_osa("porukka_golf")
	golf._t().aseta_lippu("golf_haave")
	golf._t().aseta_lippu("porukka_loyly")
	_ok(main._talk_hello("isanta_kaisua") == Golf.ISANTA_VIHAINEN, "Kaisuan isäntä kertoo löytämästään pallosta")
	golf._t().aseta_lippu("golf_isanta")
	_ok(main.rikos_osa("vili") != null and main._talk_hello("isanta_kaisua") != "", "isännän tervehdys ei ole tyhjä")
	# Lotto: vihje ennen, aikana ja katsomisen jälkeen.
	_klo(20.75, 5)
	main._lotto_katsottu_day = -1
	_ok(main._lotto_tv_hint().contains("alkaa"), "lauantaina 20.45: arvonta alkaa")
	main._lotto_katsottu_day = main.day
	_ok(main._lotto_tv_hint().contains("oli jo"), "katsottu arvonta ei ala uudestaan")
	main._lotto_katsottu_day = -1
	# Minipelin oma kello: 90 minuuttia alusta, ei sen päälle.
	_klo(11.1, 0)
	var alku: float = main.clock_min
	main.clock_min += 60.0
	main._kello_alusta(alku, 90.0)
	_ok(absf(main.clock_min - alku - 90.0) < 0.1, "vuoro kestää 90 min, kun kello kävi 60 min pelin aikana")


## V-754: kauppa-auto ei lähde reitille yöllä.
func _kauppa_auto() -> void:
	var ka: Node3D = main.kauppa_auto
	if ka == null or main.arki.prologi():
		print("KELLO ei tarkistettu: kauppa-auto (prologi %s)" % main.arki.prologi())
		return
	for v: Array in [[1.0, false], [10.0, true]]:
		_klo(v[0], 0)
		main._kauppa_auto_day = -1
		main._kauppa_auto_t = main.KAUPPA_AUTO_DELAY + 1.0
		main._kauppa_auto_logic()
		_ok((ka.state != "away") == v[1], "klo %d kauppa-auto %s" % [int(v[0]), "lähtee" if v[1] else "ei lähde"])
		await _fys(2)


## V-754: lavan portsari töissä klo 18–02. V-693: hotellista ulos samasta ovesta jalan.
func _vaala() -> void:
	main._start_mopo()
	await _fys(10)
	var mt: Node3D = main.mopo_trip
	mt.mopo.position = mt.vaala.siitari_park + Vector3(0, 0.5, 0)
	await _fys(10)
	mt.stop()
	main._on_mopo_arrived()  # Vaalan kartta käyttöön (kuten aamut.gd)
	await _fys(10)
	main._on_siitari("lahde")
	await _fys(20)
	for car in mt._cars:
		car.process_mode = Node.PROCESS_MODE_DISABLED
	var vl: Node3D = mt.vaala
	main._mopo_dismount()
	await _fys(5)
	var mopo0: Vector3 = mt.mopo.position
	var ovi: Dictionary = vl.doors.filter(func(d): return d.id == "hotelli")[0]
	main.walker_out.global_position = mt.to_global(ovi.pos + ovi.out * 1.5 + Vector3(0, 0.3, 0))
	await _fys(20)
	var ulkona: Vector3 = main.walker_out.global_position
	main._on_vaala_door("hotelli")
	await _fys(10)
	_ok(main.state == "in_siitari", "hotelliin sisään (%s)" % main.state)
	main._on_siitari("lahde")
	await _fys(20)
	_ok(mt.on_foot != null, "hotellista ulos jalan")
	_ok(main.walker_out.global_position.distance_to(ulkona) < 3.0, "ulos hotellin ovesta (%.1f m)" % main.walker_out.global_position.distance_to(ulkona))
	_ok(mt.mopo.position.distance_to(mopo0) < 1.0, "mopo pysyi paikallaan (%.1f m)" % mt.mopo.position.distance_to(mopo0))
	# Lavan piha.
	main._lava_pass = ""
	main.walker_out.global_position = mt.to_global(vl.gate_out + Vector3(0, 0.4, 0))
	_klo(10.0, 0)
	await _fys(10)
	_ok(not main._portsari.visible and not main._portsari.watch, "klo 10 portsari ei ole töissä")
	_ok(vl._gate_block.disabled, "klo 10 portti on auki")
	_ok(mt.door_hidden.call("portti"), "klo 10 portilla ei myydä lippua")
	main.walker_out.global_position = mt.to_global(vl.yard_teens_pos + Vector3(2.5, 0.4, 2.5))
	await _fys(10)
	_ok(main._lava_pass_now() == "", "päivällä pihalla ei olla pummilla")
	main._on_vaala_door("pihanuoret")
	await _fys(3)
	_ok(main._talk_box.speaker == "Porukka lavan pihalla", "otsikko '%s'" % main._talk_box.speaker)
	_ok(not main._talk_box._info.contains("kuuluu"), "klo 10 '%s'" % main._talk_box._info)
	var leima: Array = main._talk_options().filter(func(o): return o.id == "leima")
	_ok(leima.size() == 1 and not leima[0].enabled, "klo 10 leimaa ei voi kopioida")
	main._talk_box.close()
	await _fys(3)
	_klo(18.05, 0)
	_tyhjaa()
	await _fys(5)
	_ok(main._portsari.visible and main._lava_pass_now() == "pummi", "klo 18 portsari tulee töihin, pihalla ollaan pummilla")
	_ok(not vl._gate_block.disabled or main._lava_pass_now() != "", "klo 18 portti vaatii leiman")
	main._on_vaala_door("pihanuoret")
	await _fys(3)
	main._on_portsari_busted()
	await _fys(3)
	_ok(not main._talk_box.is_open(), "taluttaminen sulkee puheikkunan")
	main._mopo_mount_logic()
	mt.stop()


## V-754: suljetun paikan vihje, radion viikonloppu ja Kino Kalevalan lippu.
func _kajaani() -> void:
	_klo(23.6, 0)
	_ok(main._aukiolovihje("jaahalli", "[E] Jäähalli: Hokki (18–22)") == "[E] Jäähalli: Hokki (kiinni, auki 18–22)", "suljettu jäähalli")
	_ok(main._aukiolovihje("eiole", "[E] Jokin (1–2)") == "[E] Jokin (1–2)", "tuntematon paikka ennallaan")
	_klo(19.0, 0)
	_ok(main._aukiolovihje("jaahalli", "[E] Jäähalli: Hokki (18–22)") == "[E] Jäähalli: Hokki (18–22)", "auki oleva jäähalli")
	_klo(8.0, 6)
	_ok(main._aukiolovihje("kajaus", "[E] Radio Kajaus (7–11)").contains("kiinni"), "radio on sunnuntaina kiinni")
	main._ensure_kajaani()
	main.state = "in_kajaani"
	_tyhjaa()
	main._on_kajaani_acted("kajaus")
	_ok(main.state == "in_kajaani" and _teksti().contains("viikonlopun kiinni"), "sunnuntaina studioon ei pääse: '%s'" % _teksti())
	for v: Array in [[19.0, true], [23.1, false]]:
		_klo(v[0], 0)
		main.money = 50.0
		main._kino_lippu_day = -1
		var o: Array = main._talk_options("kerholainen").filter(func(x): return x.id == "lippu")
		_ok(o.size() == 1 and o[0].enabled == v[1], "klo %.1f kinolippu %s" % [v[0], "myydään" if v[1] else "ei myydä"])
	main.state = "in_siitari"  # Kajaanissa ei oikeasti oltu: tila takaisin, ettei pelin kello etsi sen kulkijaa
