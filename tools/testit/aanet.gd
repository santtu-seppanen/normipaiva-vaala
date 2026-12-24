extends Node3D
## Äänten logiikkatesti ilman peliä (audio.gd, moottori.gd, taustaaanet.gd, alusta.gd). Ajo:
##   tools/testit/aja.sh --headless tscn tools/testit/aanet.tscn
## Tarkistaa: jokainen Sfx-kutsun ääni on olemassa ja tiedosto latautuu, moottorin kierrokset ja vaihteet nopeuden mukaan,
## kerrosten yhteisteho, taustat joka paikassa ja kellonaikana, askelten äänet sekä palauteäänet (vuorot, jono, musiikin
## väistö, viimeiset sekunnit, tehtävien valmistuminen). Vikarivit "TESTI VIKA".

const Moottori := preload("res://scripts/moottori.gd")
const Tausta := preload("res://scripts/taustaaanet.gd")
const Alusta := preload("res://scripts/alusta.gd")
const Quests := preload("res://scripts/quests.gd")

var vikoja := 0


func _ok(ehto: bool, t: String) -> void:
	if ehto:
		print("AANET OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


func _ready() -> void:
	_kutsut()
	_moottorit()
	_taustat()
	_askeleet()
	_pedot()
	_palautekutsut()
	_tehtavat()
	await _palautteet()
	await _napit()
	await _vaisto()
	print("AANET VALMIS, vikoja %d" % vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)


## Kaikki lähdekoodin Sfx.play/loop_on/stream-kutsujen kiinteät nimet löytyvät FILES:stä (tai syntetisoiduista).
func _kutsut() -> void:
	var re := RegEx.new()
	# Myös minipelien omat kääreet _sfx("nimi") ja _sound("nimi").
	re.compile("(?:(?:Sfx|sfx)\\.(?:play|play_len|loop_on|play_on|play_at|stream)|\\b_sfx|\\b_sound)\\((?:[^\"\\n]*?, )?\"([a-z_0-9]+)\"")
	var puuttuu := {}
	var kaytossa := {}
	var kansiot := ["res://scripts/", "res://scripts/rikos/"]
	var teksti := ""
	for k: String in kansiot:
		for f in DirAccess.get_files_at(k):
			if f.ends_with(".gd"):
				var s := FileAccess.get_file_as_string(k + f)
				if f != "audio.gd":
					teksti += s
				for m in re.search_all(s):
					var nimi := m.get_string(1)
					var perassa := s.substr(m.get_end(), 4)
					if perassa.begins_with(" +"):  # nimi kootaan ajossa, esim. "lintu_" + laji
						continue
					kaytossa[nimi] = true
					if not Sfx.FILES.has(m.get_string(1)) and Sfx.stream(m.get_string(1)) == null:
						puuttuu[m.get_string(1)] = f
	_ok(puuttuu.is_empty(), "kutsuttujen äänten nimet löytyvät (%d nimeä) %s" % [kaytossa.size(), puuttuu if not puuttuu.is_empty() else ""])
	var rikki := []
	var turhat := []
	for a: String in Sfx.FILES:
		for n: String in Sfx.FILES[a][0]:
			if not ResourceLoader.exists("res://assets/sounds/" + n):
				rikki.append(n)
		var st: AudioStream = Sfx.stream(a)
		if st == null or st.get_length() <= 0.0:
			rikki.append(a)
		elif Sfx.FILES[a][1] and st is AudioStreamOggVorbis and not (st as AudioStreamOggVorbis).loop:
			rikki.append(a + " ei silmukoi")
		if not ("\"%s\"" % a) in teksti:
			turhat.append(a)
	_ok(rikki.is_empty(), "äänitiedostot latautuvat (%d avainta) %s" % [Sfx.FILES.size(), rikki if not rikki.is_empty() else ""])
	print("AANET käyttämättä: ", turhat)


## Pedot (beast.gd): murina ja hyökkäys kuuluvat kummallakin lajilla. Nimi tulee lajista, joten _kutsut ei näe sitä.
func _pedot() -> void:
	var viat := []
	for laji: String in preload("res://scripts/beast.gd").CHARGE_SPEED:
		for tapa: String in ["_roar", "_charge"]:
			var b: Node = preload("res://scripts/beast.gd").new()
			b.kind = laji
			b.set_physics_process(false)
			add_child(b)
			b.call(tapa)
			var soi := []
			for c in b.get_children():
				if c is AudioStreamPlayer3D and c.stream != null:
					soi.append(String(c.stream.resource_path).get_file())
			if soi.size() != 1 or String(soi[0]).begins_with("hirvi"):
				viat.append("%s %s: %s" % [laji, tapa, soi])
			b.queue_free()
	_ok(viat.is_empty(), "karhu ja susi murisevat ja hyökkäävät äänen kanssa %s" % [viat if not viat.is_empty() else ""])


## Palauteäänet: nimet ovat olemassa, eikä niitä soiteta play:llä (vuorot ja tasot ohittuisivat).
func _palautekutsut() -> void:
	var re := RegEx.new()
	re.compile("\\b(?:Sfx\\.|_)palaute\\((.*)")
	var nimi := RegEx.new()
	nimi.compile("\"([a-z_]+)\"(?! *(?:,|and|or)? *(?:in|==|\\]))")
	var maara := {}
	var viat := []
	for k: String in ["res://scripts/", "res://scripts/rikos/"]:
		for f in DirAccess.get_files_at(k):
			if not f.ends_with(".gd") or f == "audio.gd":
				continue
			var s := FileAccess.get_file_as_string(k + f)
			for a: String in Sfx.PALAUTE_TASO:
				if "Sfx.play(\"%s\"" % a in s:
					viat.append("%s: Sfx.play %s" % [f, a])
			for m in re.search_all(s):
				for n in nimi.search_all(m.get_string(1)):
					if Sfx.PALAUTE_TASO.has(n.get_string(1)):
						maara[n.get_string(1)] = int(maara.get(n.get_string(1), 0)) + 1
					elif not n.get_string(1) in ["mitali", "clog", "voitto", "accuracy", "kakkonen"]:
						viat.append("%s: %s" % [f, n.get_string(1)])
	var nappi_re := RegEx.new()
	nappi_re.compile("\\bSfx\\.nappi(?:\\.bind)?\\(\"([a-z_]+)\"")
	var napit := {}
	for k: String in ["res://scripts/", "res://scripts/rikos/"]:
		for f in DirAccess.get_files_at(k):
			if not f.ends_with(".gd") or f == "audio.gd":
				continue
			var s := FileAccess.get_file_as_string(k + f)
			for a: String in Sfx.NAPPI_TASO:
				if "Sfx.play(\"%s\"" % a in s:
					viat.append("%s: Sfx.play %s" % [f, a])
			for m in nappi_re.search_all(s):
				napit[m.get_string(1)] = int(napit.get(m.get_string(1), 0)) + 1
				if not Sfx.NAPPI_TASO.has(m.get_string(1)) or m.get_string(1) == "viesti":
					viat.append("%s: nappi %s" % [f, m.get_string(1)])
			if s.count("Sfx.nappi") != nappi_re.search_all(s).size():
				viat.append("%s: nappi-kutsu ilman suoraa nimeä" % f)
	for a: String in Sfx.NAPPI_TASO:
		if not Sfx.FILES.has(a) or (Sfx.FILES[a][0] as Array).size() < 3:
			viat.append("%s: ei kolmea ääntä" % a)
	for a: String in Sfx.PALAUTE_TASO:
		if not Sfx.FILES.has(a) or (Sfx.FILES[a][0] as Array).size() < 3:
			viat.append("%s: ei kolmea ääntä" % a)
	_ok(viat.is_empty(), "palauteäänten kutsut %s, napit %s %s" % [maara, napit, viat if not viat.is_empty() else ""])


## Tehtävä- ja lukuääni (quests.gd update_done): alkutilanne hiljaa, uusi vaihe kerran, luvun viimeinen vaihe = luku.
func _tehtavat() -> void:
	var q := Quests.new()
	var tehty := {}
	var lippu := func(n: String) -> bool: return tehty.has("flag:" + n)
	var luku: Dictionary = Quests.CHAPTERS[0]
	var ekat: Array = []
	var saadut := []
	saadut.append(q.update_done(ekat, lippu, 1))
	q.newly_known(ekat, lippu, 1)  # primed
	saadut.append(q.update_done(ekat, lippu, 1))
	for st: Dictionary in luku.steps:
		for ehto: String in String(st.done).replace("&", "|").split("|"):
			tehty[ehto] = true
			if ehto.begins_with("first:"):
				ekat.append(ehto.trim_prefix("first:"))
		saadut.append(q.update_done(ekat, lippu, 1))
		saadut.append(q.update_done(ekat, lippu, 1))
	var n_luku := saadut.count("luku")
	var n_teht := saadut.count("tehtava")
	_ok(saadut[0] == "" and saadut[1] == "" and n_luku == 1 and n_teht >= 1 and n_teht < (luku.steps as Array).size(),
		"tehtävien äänet: alku hiljaa, %d tehtävää ja %d luku (%d vaihetta)" % [n_teht, n_luku, (luku.steps as Array).size()])


func _s(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _soi() -> String:
	return Sfx._palaute_nimi if Sfx._palaute != null else ""


func _hiljaa() -> void:
	Sfx._palaute_odottaa = []
	if Sfx._palaute != null:
		Sfx._palaute_pois(0.0)


## Palauteäänten vuorot (audio.gd palaute).
func _palautteet() -> void:
	Sfx.palaute("onnistuminen")
	Sfx.palaute("legenda")
	_ok(_soi() == "legenda", "sama hetki: tärkein soi (%s)" % _soi())
	Sfx.palaute("virhe")
	_ok(_soi() == "legenda", "sama hetki: vähempiarvoinen jää pois (%s)" % _soi())
	_hiljaa()
	Sfx.palaute("voitto")
	await _s(0.15)
	Sfx.palaute("mittari_ylos")
	Sfx.palaute("onnistuminen")
	_ok(_soi() == "voitto", "voiton päälle ei soi pienempää (%s)" % _soi())
	Sfx.palaute("vaara")
	_ok(_soi() == "vaara", "vaara katkaisee voiton (%s)" % _soi())
	await _s(0.2)
	var soittimia := 0
	for c in Sfx.get_children():
		if c is AudioStreamPlayer and c.bus == "Palaute" and c.playing:
			soittimia += 1
	_ok(soittimia == 1, "yksi palauteääni kerrallaan (%d)" % soittimia)
	_hiljaa()
	Sfx.palaute("virhe")
	await _s(0.15)
	Sfx.palaute("tehtava")
	_ok(_soi() == "virhe", "tehtävä odottaa vuoroaan (%s)" % _soi())
	await _s(1.2)
	_ok(_soi() == "tehtava", "tehtävä soi virheen jälkeen (%s)" % _soi())
	_hiljaa()
	var soi_kohdassa := -1.0
	for i in 200:  # 10 s:n peli 0,05 s:n askelin
		Sfx.aika(10.0 - i * 0.05)
		if soi_kohdassa < 0.0 and _soi() == "aika":
			soi_kohdassa = 10.0 - i * 0.05
	var pituus: float = Sfx._aika_nayte.get_length()
	_ok(absf(soi_kohdassa - pituus) < 0.06, "aika alkaa niin, että loppuu ajan loppuessa (%.2f s ennen, ääni %.2f s)" % [soi_kohdassa, pituus])
	_hiljaa()
	Sfx.aika(20.0)
	Sfx.aika(1.5)
	_ok(_soi() == "aika", "aika soi uudessa pelissä uudelleen (%s)" % _soi())
	_hiljaa()


func _nappi_soi() -> Array:
	var r := []
	for c in Sfx.get_children():
		if c is AudioStreamPlayer and c.bus == "SFX" and c.playing and not c.is_queued_for_deletion():
			for k: String in Sfx.NAPPI_TASO:
				if (c as AudioStreamPlayer).stream in Sfx._streams[k]:
					r.append(k)
	return r


## Käyttöliittymän äänet (audio.gd nappi, viesti): yksi ääni tapahtumaa kohti, soi tauolla, viestit eivät naputa jatkuvasti.
func _napit() -> void:
	Sfx.nappi("puhe")
	Sfx.nappi("poiminta")
	Sfx.nappi("valinta")
	_ok(_nappi_soi() == ["poiminta"], "sama hetki: vain poiminta (%s)" % [_nappi_soi()])
	await _s(0.7)
	Sfx.nappi("valinta")
	await _s(0.05)
	Sfx.nappi("liike")
	_ok(_nappi_soi() == ["valinta"], "uuden valikon rivi ei naksu valinnan päälle (%s)" % [_nappi_soi()])
	await _s(0.6)
	get_tree().paused = true
	Sfx.nappi("liike")
	var p: AudioStreamPlayer = Sfx._nappi
	await get_tree().create_timer(0.4, true).timeout
	_ok(not is_instance_valid(p), "tauolla (Esc-valikko) ääni soi loppuun")
	get_tree().paused = false

	var laske := func() -> int: return Sfx._viesti_ms
	await _s(0.2)
	Sfx.viesti()
	await _s(0.05)
	_ok(_nappi_soi() == ["viesti"], "ruutuviesti naputtaa (%s)" % [_nappi_soi()])
	var ms: int = laske.call()
	for i in 20:  # laskuri päivittyy 2 s
		await _s(0.1)
		Sfx.viesti()
	await _s(0.05)
	_ok(laske.call() == ms, "koko ajan päivittyvä viesti ei naputa uudelleen")
	await _s(0.8)
	Sfx.viesti()
	Sfx.palaute("onnistuminen")
	await _s(0.05)
	_ok(laske.call() == ms and _soi() == "onnistuminen", "viesti on hiljaa, kun palauteääni soi")
	_hiljaa()
	await _s(0.8)
	Sfx.nappi("poiminta")
	Sfx.viesti()
	await _s(0.05)
	_ok(laske.call() == ms, "viesti on hiljaa, kun tavara poimitaan")
	await _s(0.8)
	Sfx.viesti()
	await _s(0.05)
	_ok(laske.call() != ms, "seuraava viesti naputtaa taas")
	await _s(0.8)

	# Moottorin silmukka solmuun, joka ei ole vielä puussa (Kajaanin rakennus taustalla, V-639): soi, kun solmu liitetään.
	var irti := Node3D.new()
	var mo: AudioStreamPlayer3D = preload("res://scripts/moottori.gd").silmukka(irti, "bussi", -40.0)
	add_child(irti)
	await _s(0.1)
	_ok(mo.playing, "puun ulkopuolella luotu moottori soi liitoksen jälkeen")
	irti.queue_free()

	# Keskusteluikkuna: rivin vaihto, ja valinta.
	var box: CanvasLayer = preload("res://scripts/dialogue_box.gd").new()
	add_child(box)
	box.open("Testi", Color.WHITE, "", [{"id": "a", "text": "Yksi"}, {"id": "b", "text": "Kaksi"}, {"id": "c", "text": "Ei", "enabled": false}])
	var valittu := []
	box.chosen.connect(func(id: String) -> void: valittu.append(id))
	await _s(0.2)
	box._move(1)
	_ok(_nappi_soi() == ["liike"], "keskustelu: rivi vaihtuu (%s)" % [_nappi_soi()])
	await _s(0.3)
	box._choose()
	_ok(_nappi_soi() == ["puhe"] and valittu == ["b"], "keskustelu: vastaus (%s, %s)" % [_nappi_soi(), valittu])
	await _s(0.3)
	box._sel = 2
	box._choose()
	_ok(_nappi_soi() == ["liike"] and valittu == ["b"], "keskustelu: estetty vastaus vain naksahtaa (%s)" % [_nappi_soi()])
	box.queue_free()
	await _s(0.3)

	# Valikko: hiiri rivin päälle, painallus ja E.
	var menu = preload("res://scripts/menu.gd").new()
	add_child(menu)
	menu._clear()
	var painettu := []
	for i in 2:
		menu._button("Rivi %d" % i, func() -> void: painettu.append(i))
	menu._slider(menu._box, "Tehosteet", "vol_sfx", 0.0, 1.0, 0.05, "%d %%", 100.0)
	await _s(0.4)
	var rivi: Button = menu._box.get_child(1)
	rivi.mouse_entered.emit()
	_ok(_nappi_soi() == ["liike"], "valikko: hiiri rivin päälle (%s)" % [_nappi_soi()])
	await _s(0.3)
	rivi.pressed.emit()
	_ok(_nappi_soi() == ["valinta"] and painettu == [1], "valikko: painallus (%s, %s)" % [_nappi_soi(), painettu])
	await _s(0.4)
	menu.visible = true
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_E
	(menu._box.get_child(0) as Button).grab_focus()
	await _s(0.4)
	ev.pressed = true
	menu._unhandled_input(ev)
	_ok(_nappi_soi() == ["valinta"] and painettu == [1, 0], "valikko: E (%s, %s)" % [_nappi_soi(), painettu])
	menu.queue_free()
	await _s(0.4)


## Musiikki väistyy palauteäänen ajaksi ja palaa (settings.gd _vaisto): Music-väylän huippu ennen, aikana ja jälkeen.
func _vaisto() -> void:
	var bi := AudioServer.get_bus_index("Music")
	var gen := AudioStreamWAV.new()  # tasainen 220 Hz, jotta huippu on vakio
	gen.format = AudioStreamWAV.FORMAT_16_BITS
	gen.mix_rate = 44100
	gen.loop_mode = AudioStreamWAV.LOOP_FORWARD
	gen.loop_end = 44100
	var d := PackedByteArray()
	d.resize(88200)
	for i in 44100:
		d.encode_s16(i * 2, int(sin(TAU * 220.0 * i / 44100.0) * 9000.0))
	gen.data = d
	var p := AudioStreamPlayer.new()
	p.stream = gen
	p.bus = "Music"
	add_child(p)
	p.play()
	await _s(2.0)
	var ennen := AudioServer.get_bus_peak_volume_left_db(bi, 0)
	Sfx.palaute("voitto")
	var alin := 0.0
	for i in 20:
		await _s(0.05)
		alin = minf(alin, AudioServer.get_bus_peak_volume_left_db(bi, 0))
	_hiljaa()
	await _s(2.5)
	var lopuksi := AudioServer.get_bus_peak_volume_left_db(bi, 0)
	p.stop()
	p.queue_free()
	if ennen < -100.0:
		print("AANET ei tarkistettu: äänipalvelin ei miksaa (headless), musiikin väistö jäi mittaamatta")
		return
	_ok(ennen - alin > 5.0 and ennen - alin < 12.0 and absf(lopuksi - ennen) < 1.5,
		"musiikki väistyy palauteäänen ajaksi: %.1f -> %.1f -> %.1f dB" % [ennen, alin, lopuksi])


func _teho(p: Node) -> float:
	var s := 0.0
	var st: AudioStreamSynchronized = p.stream
	for i in st.stream_count:
		s += pow(db_to_linear(st.get_sync_stream_volume(i)), 2.0)
	return s


func _moottorit() -> void:
	for laji: String in Moottori.VAIHTEET:
		var p := Moottori.soitin(self, laji)
		var rajat: Array = Moottori.VAIHTEET[laji][0]
		var huippu: float = rajat[-1] * 0.85
		var suurin := 0.0
		var pienin := 99.0
		var vaihtoja := 0
		var edel := 0
		var teho := Vector2(9, 0)
		for i in 600:  # 10 s: kiihdytys 7 s, jarrutus 3 s
			var t := i / 60.0
			var v := huippu * minf(t / 7.0, 1.0) if t < 7.0 else huippu * maxf(0.0, 1.0 - (t - 7.0) / 2.5)
			var r: float = Moottori.aja(p, v, 1.0 if t < 7.0 else 0.0, 1.0 / 60.0)
			suurin = maxf(suurin, r)
			pienin = minf(pienin, r)
			var g: int = p.get_meta("vaihde")
			vaihtoja += int(g != edel)
			edel = g
			var h := _teho(p)
			teho = Vector2(minf(teho.x, h), maxf(teho.y, h))
		_ok(suurin <= float(Moottori.VAIHTEET[laji][1]) + 0.4 and pienin >= 0.9, "%s kierrokset %.2f–%.2f" % [laji, pienin, suurin])
		_ok(vaihtoja == (rajat.size() - 1) * 2 and edel == 0, "%s vaihtaa ylös ja alas (%d vaihtoa)" % [laji, vaihtoja])
		_ok(teho.x > 0.98 and teho.y < 1.02, "%s kerrosten teho tasainen (%.3f–%.3f)" % [laji, teho.x, teho.y])
		p.queue_free()
	var q := Moottori.soitin(self, "mopo")
	q.play()
	Moottori.vaihda(q, "auto")
	_ok(q.playing and (q.stream as AudioStreamSynchronized).stream_count == 3, "mopo vaihtuu autoksi soiden")
	q.queue_free()
	var l := Moottori.soitin(self, "leikkuri")
	for k in [0.0, 0.5, 1.0]:
		Moottori.kuorma(l, k)
		_ok(absf(_teho(l) - 1.0) < 0.02, "leikkurin kuorma %.1f teho %.3f" % [k, _teho(l)])
	l.queue_free()


func _taustat() -> void:
	var paikat := {}
	for d: Dictionary in [Tausta.SISATILAT, Tausta.RETKET]:
		for k in d:
			paikat[d[k]] = true
	for p in ["maaseutu", "kyla", "kaupunki"]:
		paikat[p] = true
	var huonot := []
	for p: String in paikat:
		for kello in [0.5, 6.0, 12.0, 21.0, 23.2]:
			var t := {"paikka": p, "vesi": 12.0, "metsa": 0.4, "rakennettu": 0.4, "sade": 0.0, "kello": kello}
			var a: Dictionary = Tausta.tasot(t)
			if a.is_empty():
				huonot.append("%s %.1f tyhjä" % [p, kello])
			for n: String in a:
				if not Sfx.FILES.has(n) or not Sfx.FILES[n][1] or a[n] > -6.0:
					huonot.append("%s %s %.1f" % [p, n, a[n]])
	_ok(huonot.is_empty(), "taustat %d paikassa %s" % [paikat.size(), huonot if not huonot.is_empty() else ""])
	_ok(Tausta.tasot({"paikka": "", "vesi": INF, "metsa": 0.0, "rakennettu": 0.0, "sade": 0.0, "kello": 12.0}).is_empty(), "tuntemattomassa paikassa hiljaista")
	var aamu: Dictionary = Tausta.tasot({"paikka": "maaseutu", "vesi": INF, "metsa": 0.0, "rakennettu": 0.0, "sade": 0.0, "kello": 7.0})
	var yo: Dictionary = Tausta.tasot({"paikka": "maaseutu", "vesi": INF, "metsa": 0.0, "rakennettu": 0.0, "sade": 0.0, "kello": 1.0})
	_ok(aamu.has("tausta_kesailta_1") and not aamu.has("tausta_yo_1"), "aamulla mökillä kesäillan äänet")
	_ok(yo.has("tausta_yo_1") and not yo.has("tausta_kesailta_1"), "yöllä yön äänet")
	var nimet := {}
	for kello in [2.0, 8.0, 15.0, 21.0]:
		for i in 40:
			var e: Array = Tausta.arvo({"paikka": "maaseutu", "vesi": 20.0, "sade": 0.0, "kello": kello}, (i + 0.5) / 40.0)
			if not e.is_empty():
				nimet[e[0]] = nimet.get(e[0], []) + [kello]
				_vaara_aika(e, kello)
	_ok(nimet.has("kaki") and nimet.has("lintu_kuikka") and not 15.0 in nimet["kaki"] and not 15.0 in nimet["lintu_kuikka"], "linnut omiin aikoihinsa: %s" % str(nimet.keys()))
	_ok(Tausta.arvo({"paikka": "maaseutu", "vesi": 20.0, "sade": 1.0, "kello": 8.0}, 0.5).is_empty(), "sateella ei lintuja")


func _vaara_aika(e: Array, kello: float) -> void:
	if not Sfx.FILES.has(e[0]):
		_ok(false, "lintua %s ei ole (klo %.0f)" % [e[0], kello])


func _askeleet() -> void:
	var huonot := []
	for a: String in Alusta.AANET:
		for e: Array in Alusta.AANET[a]:
			if not Sfx.FILES.has(e[0]):
				huonot.append(a)
	_ok(huonot.is_empty(), "askeläänet %d alustalle %s" % [Alusta.AANET.size(), huonot if not huonot.is_empty() else ""])
	var sama := 0
	var edel: AudioStream = null
	for i in 50:
		var s: AudioStream = Sfx.stream("askel_sora")
		sama += int(s == edel)
		edel = s
	_ok(sama == 0, "sama askelnäyte ei toistu peräkkäin")
