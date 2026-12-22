extends Node3D
## Äänten logiikkatesti ilman peliä (audio.gd, moottori.gd, taustaaanet.gd, alusta.gd). Ajo:
##   tools/testit/aja.sh --headless tscn tools/testit/aanet.tscn
## Tarkistaa: jokainen Sfx-kutsun ääni on olemassa ja tiedosto latautuu, moottorin kierrokset ja vaihteet nopeuden mukaan,
## kerrosten yhteisteho, taustat joka paikassa ja kellonaikana sekä askelten äänet. Vikarivit "TESTI VIKA".

const Moottori := preload("res://scripts/moottori.gd")
const Tausta := preload("res://scripts/taustaaanet.gd")
const Alusta := preload("res://scripts/alusta.gd")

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
	print("AANET VALMIS, vikoja %d" % vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)


## Kaikki lähdekoodin Sfx.play/loop_on/stream-kutsujen kiinteät nimet löytyvät FILES:stä (tai syntetisoiduista).
func _kutsut() -> void:
	var re := RegEx.new()
	re.compile("(?:Sfx|sfx)\\.(?:play|play_len|loop_on|play_on|play_at|stream)\\((?:[^\"\\n]*?, )?\"([a-z_0-9]+)\"")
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
