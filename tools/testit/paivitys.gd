extends Node
## Päivitystarkistus (#527, scripts/paivitys.gd ja menu.gd). Ajo: aja.sh tscn tools/testit/paivitys.tscn (kuvat) tai
## aja.sh --headless tscn … (sama ilman kuvia). Päävalikko ilman pelimaailmaa ja oma pieni HTTP-palvelin samassa prosessissa:
## testi ei ota yhteyttä verkkoon eikä avaa selainta. Tarkistaa: lupa kysytään kerran eikä ennen sitä haeta mitään (Kyllä, Ei,
## Esc), uudempi, sama ja vanhempi versio, ei verkkoa, aikaraja, HTTP-virhe, viallinen tiedosto, vieras latausosoite, ohitettu
## versio, kerran vuorokaudessa, kanavan vaihto, haku kesken pelin, käsin tarkistus kaikilla tuloksilla, otsakkeet,
## näppäimistö ja lähdekoodista ajettu peli. Rivit PV.

const Menu := preload("res://scripts/menu.gd")
const Paivitys := preload("res://scripts/paivitys.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const VRK := 86400.0


## Pelin tilalla valikolle: päävalikko tarvitsee vain nämä.
class Peli extends Node3D:
	var mokki = null
	var ladattu := false
	var esirakennus := false
	var day := 1
	var money := 0
	var _hud := CanvasLayer.new()

	func _init() -> void:
		add_child(_hud)

	func valikon_kierto() -> Array:
		return []

	func aktivoi_kamera() -> void:
		pass

	var lopetettu := 0

	func lopeta_peli() -> void:
		lopetettu += 1

	func aloita_paiva_alusta() -> void:
		pass

	func _eur(m: int) -> String:
		return str(m)


## Palvelin: vastaa jokaiseen pyyntöön samalla tavalla. koodi 0 = ei vastaa lainkaan (aikaraja).
class Palvelin extends Node:
	var srv := TCPServer.new()
	var yhteydet: Array = []  # [StreamPeerTCP, luettu teksti, onko pyyntö kirjattu]
	var pyynnot: Array = []
	var koodi := 200
	var runko := ""

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _process(_d: float) -> void:
		while srv.is_connection_available():
			yhteydet.append([srv.take_connection(), "", false])
		for y: Array in yhteydet.duplicate():
			var p: StreamPeerTCP = y[0]
			p.poll()
			if p.get_status() != StreamPeerTCP.STATUS_CONNECTED:
				yhteydet.erase(y)
				continue
			if p.get_available_bytes() > 0:
				y[1] += p.get_utf8_string(p.get_available_bytes())
			if y[1].ends_with("\r\n\r\n") and not y[2]:
				y[2] = true
				pyynnot.append(y[1])
				if koodi == 0:
					continue
				var b := runko.to_utf8_buffer()
				p.put_data(("HTTP/1.1 %d X\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % [koodi, b.size()]).to_utf8_buffer())
				p.put_data(b)
				p.disconnect_from_host()
				yhteydet.erase(y)


var portti := 0  # vapaa portti: rinnakkaiset ajot eivät osu toisiinsa
var menu: Menu
var peli: Peli
var srv := Palvelin.new()
var avatut: Array = []
var vikoja := 0
var kansio := ""


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("PV OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


func _ruutuja(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _kuva(nimi: String) -> void:
	if kansio != "":
		await _ruutuja(4)
		await Ruutu.kuva(self, kansio + "/" + nimi + ".png")


## versio.json kuten tools/asennus/versio.py sen tekee.
func _versio(kanava: String, numero: String, aika: int, lisa := {}) -> Dictionary:
	var tagi := "v" + numero if kanava == "stable" else "latest"
	var v := {"kanava": kanava, "numero": numero, "aika": aika, "paivays": "2026-12-27", "commit": "abc1234",
		"muutokset": "Tikan treenitilat molempiin tikkapeleihin, uusi veneretki ja nopeampi lataus.",
		"paketit": {"windows": Paivitys.JULKAISUT + "download/%s/Normipaiva-Windows-asennus.exe" % tagi,
			"macos": Paivitys.JULKAISUT + "download/%s/Normipaiva-Mac.dmg" % tagi,
			"linuxbsd": Paivitys.JULKAISUT + "download/%s/Normipaiva-Linux.AppImage" % tagi}}
	v.merge(lisa, true)
	return v


func _vastaa(v: Variant, koodi := 200) -> void:
	srv.koodi = koodi
	srv.runko = v if v is String else JSON.stringify(v)


func _nollaa(arvot := {}) -> void:
	Paivitys.ilmoitus = {}
	Paivitys.muista({"update_asked": true, "update_auto": true, "update_channel": 0, "update_last": 0.0, "update_skip": 0, "update_found": {}})
	Paivitys.muista(arvot)
	srv.pyynnot.clear()
	avatut.clear()


## Odottaa, että haku on valmis (tai varmistaa, ettei sellaista tullut).
func _haku(s := 3.0) -> void:
	var t := Time.get_ticks_msec()
	await _ruutuja(3)
	while menu._paivitys._cb.is_valid() and Time.get_ticks_msec() - t < s * 1000.0:
		await get_tree().process_frame
	await _ruutuja(3)


## Edellinen sivu poistuu vasta ruudun lopussa: sen osia ei lasketa.
func _elossa(n: Node) -> bool:
	while n != null:
		if n.is_queued_for_deletion():
			return false
		n = n.get_parent()
	return true


func _napit(n: Node) -> Array:
	return n.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return _elossa(b) and b.is_visible_in_tree())


func _paina(teksti: String, n: Node = null) -> void:
	for b: Button in _napit(menu._root if n == null else n):
		if b.text == teksti:
			b.pressed.emit()
			await _ruutuja(2)
			return
	_ok(false, "nappia '%s' ei ole: %s" % [teksti, _napit(menu._root).map(func(b: Button) -> String: return b.text)])


func _tekstit() -> String:
	return "\n".join(PackedStringArray(menu._root.find_children("*", "Label", true, false).filter(func(l: Label) -> bool:
		return _elossa(l)).map(func(l: Label) -> String: return l.text)))


func _taulu() -> bool:
	return is_instance_valid(menu._uusi_taulu) and not menu._uusi_taulu.is_queued_for_deletion() and menu._uusi_taulu.is_inside_tree()


func _nappain(k: Key) -> void:
	for alas in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		ev.keycode = k
		ev.pressed = alas
		Input.parse_input_event(ev)
		await _ruutuja(2)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var argit := OS.get_cmdline_user_args()
	if not argit.is_empty() and DisplayServer.get_name() != "headless":
		kansio = argit[0]
	_ok(not Paivitys.kaytossa(), "lähdekoodista ajettu peli: ei versiota")
	_ok(srv.srv.listen(0, "127.0.0.1") == OK, "testipalvelin")
	portti = srv.srv.get_local_port()
	add_child(srv)
	for k: String in Paivitys.osoitteet:
		Paivitys.osoitteet[k] = "http://127.0.0.1:%d/%s/versio.json" % [portti, k]
	Paivitys.testi_avatut = avatut
	peli = Peli.new()
	add_child(peli)
	menu = Menu.new()
	menu.game = peli
	add_child(menu)
	_tiedosto()
	await _lahdekoodi()
	await _lupa()
	await _itsestaan()
	await _virheet()
	await _pelin_aikana()
	await _kanavat()
	await _kasin()
	await _kaksoisklikkaus()
	print("PV valmis, vikoja %d" % vikoja)
	get_tree().quit()


## Versiotiedoston tarkistus ilman verkkoa.
func _tiedosto() -> void:
	var hyva := _versio("stable", "1.1", 2000)
	_ok(Paivitys.kelpaa(hyva).get("aika") == 2000, "ehjä versiotieto kelpaa")
	for r: Array in [["aika puuttuu", {"aika": null}], ["aika tekstinä", {"aika": "2000"}], ["aika negatiivinen", {"aika": -5}],
			["numero väärin", {"numero": "1.1<b>"}], ["kanava vieras", {"kanava": "beta"}], ["päiväys väärin", {"paivays": "eilen"}],
			["paketit puuttuu", {"paketit": null}], ["vieras latausosoite", {"paketit": _paketit("https://example.com/Normipaiva.AppImage")}],
			["http-osoite", {"paketit": _paketit("http://github.com/santtu-seppanen/normipaiva-vaala/releases/x")}],
			["osoite pois julkaisuista", {"paketit": _paketit(Paivitys.JULKAISUT + "../../../muu/repo/x.exe")}],
			["osoite @-merkillä", {"paketit": _paketit("https://github.com/santtu-seppanen/normipaiva-vaala/releases/@example.com")}],
			["file-osoite", {"paketit": _paketit("file:///etc/passwd")}]]:
		_ok(Paivitys.kelpaa(_versio("stable", "1.1", 2000, r[1])).is_empty(), "hylätään: " + r[0])
	# Oman alustan paketti jäi vanhaksi (ilman_macia.sh): peli kertoo sen version, jonka voi ladata.
	var a: String = Paivitys.ALUSTAT.filter(func(x: String) -> bool: return OS.has_feature(x))[0]
	var url: String = hyva.paketit[a]
	var muut: Dictionary = hyva.paketit.duplicate()
	muut.erase(a)
	var vanha := {"numero": "1.0", "aika": 1500, "paivays": "2026-12-01", "commit": "01dc0de", "muutokset": "vanha", "paketit": {a: url}}
	var o: Dictionary = Paivitys.kelpaa(_versio("stable", "1.1", 2000, {"paketit": muut, "alustat": {a: vanha}}))
	_ok(o.get("aika") == 1500 and o.numero == "1.0" and o.commit == "01dc0de" and Paivitys.osoite(o) == url, "oman alustan vanhempi versio %s" % [o])
	var toinen: String = Paivitys.ALUSTAT.filter(func(x: String) -> bool: return x != a)[0]
	o = Paivitys.kelpaa(_versio("stable", "1.1", 2000, {"alustat": {toinen: vanha}}))
	_ok(o.get("aika") == 2000 and o.numero == "1.1", "toisen alustan vanhempi versio ei vaikuta")
	for r: Variant in ["roskaa", [], {a: 5}]:
		_ok(Paivitys.kelpaa(_versio("stable", "1.1", 2000, {"alustat": r})).get("aika") == 2000, "viallinen alustat ohitetaan: %s" % [r])
	_ok(Paivitys.kelpaa(_versio("stable", "1.1", 2000, {"alustat": {a: {"aika": "x"}}})).is_empty(), "hylätään: oman alustan aika tekstinä")
	for t: String in ["", "<html>404</html>", "[1, 2]", "{\"aika\": 5", "null", "\"teksti\""]:
		_ok(Paivitys.lue(t.to_utf8_buffer()).is_empty(), "hylätään tiedosto '%s'" % t)
	var pitka: Dictionary = Paivitys.kelpaa(_versio("stable", "1.1", 2000, {"muutokset": "rivi\nvaihto " + "x".repeat(5000)}))
	_ok(pitka.muutokset.length() <= Paivitys.MUUTOKSET_MAX and not "\n" in pitka.muutokset, "pitkä muutosteksti lyhenee")


func _paketit(url: String) -> Dictionary:
	return {"windows": url, "macos": url, "linuxbsd": url}


func _lahdekoodi() -> void:
	menu.open_main()
	await _haku()
	_ok(menu._mode == "main" and srv.pyynnot.is_empty() and not "Versio" in _tekstit(), "lähdekoodista: ei kysymystä, hakua eikä versiota")
	menu._settings("sub_main")
	_ok(not "Oma versio" in _tekstit(), "lähdekoodista: ei Päivitykset-välilehteä")
	Paivitys.oma = {"kanava": "stable", "numero": "1.0", "aika": 1000, "paivays": "2026-11-01", "commit": "1234abc"}


## Ensimmäinen käynnistys ja vanha pelaaja (asetuksissa ei ole vielä vastausta).
func _lupa() -> void:
	_vastaa(_versio("stable", "1.1", 2000))
	for r: Array in [["Kyllä", true], ["Ei", false], ["Esc", false]]:
		_nollaa({"update_asked": false, "update_auto": false})
		menu.open_main()
		await _haku()
		_ok(menu._mode == "lupa" and srv.pyynnot.is_empty(), "%s: lupa kysytään, eikä sitä ennen haeta mitään" % r[0])
		if r[0] == "Esc":
			await _nappain(KEY_ESCAPE)
		else:
			if r[1]:
				await _kuva("1_lupa")
			await _paina(r[0])
		await _haku()
		_ok(menu._mode == "main" and Settings.get_v("update_asked") and Settings.get_v("update_auto") == r[1], "%s: vastaus muistetaan" % r[0])
		_ok(srv.pyynnot.size() == (1 if r[1] else 0) and _taulu() == r[1], "%s: hakuja %d, ilmoitus %s" % [r[0], srv.pyynnot.size(), _taulu()])
		var cfg := ConfigFile.new()
		cfg.load(Settings.PATH)
		_ok(cfg.get_value("settings", "update_asked") and cfg.get_value("settings", "update_auto") == r[1], "%s: vastaus tiedostossa" % r[0])
		menu.open_main()
		_ok(menu._mode == "main", "%s: ei kysytä uudelleen" % r[0])


func _itsestaan() -> void:
	_nollaa()
	menu.open_main()
	await _haku()
	var t := _tekstit()
	_ok(_taulu() and "Uusi versio saatavilla" in t and "1.0 · 1.11.2026 · 1234abc" in t and "1.1 · 27.12.2026 · abc1234" in t and "Tikan treenitilat" in t,
		"uudempi: ilmoituksessa oma ja uusi versio sekä muutokset")
	var o: String = srv.pyynnot[0].to_lower() if not srv.pyynnot.is_empty() else ""
	_ok("get /stable/versio.json" in o and "user-agent: normipaiva\r\n" in o and not "godot" in o and not "linux" in o and not "cookie" in o, "otsakkeissa vain pelin nimi: %s" % o.replace("\r\n", " | "))
	var a: Rect2 = menu._uusi_taulu.get_global_rect()
	var p: Rect2 = menu._panel.get_global_rect()
	_ok(not a.intersects(p) and get_viewport().get_visible_rect().encloses(a), "ilmoitus ei peitä valikkoa %s %s" % [a, p])
	_ok(get_viewport().gui_get_focus_owner() in _napit(menu._box), "kohdistus pysyy valikossa")
	await _kuva("2_ilmoitus")
	# Näppäimistöllä: alas valikon ohi ilmoitukseen ja Enter lataa.
	for i in 12:
		if get_viewport().gui_get_focus_owner() in _napit(menu._uusi_taulu):
			break
		await _nappain(KEY_DOWN)
	_ok(get_viewport().gui_get_focus_owner() != null and get_viewport().gui_get_focus_owner().text == "Lataa", "nuolilla ilmoituksen Lataa-nappiin")
	await _nappain(KEY_ENTER)
	_ok(avatut == [Paivitys.JULKAISUT + "download/v1.1/Normipaiva-Linux.AppImage"] or OS.get_name() != "Linux" and avatut.size() == 1, "Lataa avaa oman käyttöjärjestelmän paketin %s" % [avatut])
	menu.open_main()
	await _haku()
	_ok(srv.pyynnot.size() == 1 and _taulu(), "uudelleen avattu päävalikko: ei uutta hakua, ilmoitus näkyy yhä")
	await _paina("Myöhemmin")
	_ok(not _taulu() and get_viewport().gui_get_focus_owner() in _napit(menu._box), "Myöhemmin: ilmoitus pois")
	menu.open_main()
	await _haku()
	_ok(srv.pyynnot.size() == 1 and not _taulu(), "Myöhemmin: samana päivänä ei uutta hakua eikä ilmoitusta")
	Paivitys.muista({"update_last": Time.get_unix_time_from_system() - VRK - 1.0})
	menu.open_main()
	await _haku()
	_ok(srv.pyynnot.size() == 2 and _taulu(), "Myöhemmin: vuorokauden päästä uudelleen")
	await _paina("Ohita tämä versio")
	Paivitys.muista({"update_last": 0.0})
	menu.open_main()
	await _haku()
	_ok(srv.pyynnot.size() == 3 and not _taulu(), "ohitetusta versiosta ei ilmoiteta")
	_vastaa(_versio("stable", "1.2", 3000))
	Paivitys.muista({"update_last": 0.0})
	menu.open_main()
	await _haku()
	_ok(_taulu() and "Uusi: 1.2" in _tekstit(), "ohitettua uudempi ilmoitetaan")
	Paivitys.oma.aika = 3000
	menu.open_main()
	_ok(not _taulu(), "päivitetty peli: vanha ilmoitus katoaa")
	Paivitys.oma.aika = 1000
	for r: Array in [["sama", 1000], ["vanhempi", 900]]:
		_nollaa()
		_vastaa(_versio("stable", "1.0", r[1]))
		menu.open_main()
		await _haku()
		_ok(srv.pyynnot.size() == 1 and not _taulu(), "%s versio: ei ilmoitusta" % r[0])
	_nollaa({"update_last": Time.get_unix_time_from_system() + 40.0 * VRK})
	menu.open_main()
	await _haku()
	_ok(srv.pyynnot.size() == 1, "taaksepäin siirretty kello ei estä hakua")
	_nollaa()
	menu.lataa = true
	menu.open_main()
	await _haku()
	_ok(srv.pyynnot.is_empty(), "maailma latautuu valikon takana: haku odottaa")
	menu.maailma_valmis()
	await _haku()
	_ok(srv.pyynnot.size() == 1 and not menu.lataa, "maailma valmis: haku lähtee")


## Virheistä ei näy automaattisessa haussa mitään, eikä valikko odota.
func _virheet() -> void:
	for r: Array in [["HTTP 404", "", 404], ["viallinen tiedosto", "{\"aika\": 5", 200], ["liian iso tiedosto", "x".repeat(Paivitys.KOKO_MAX * 4), 200]]:
		_nollaa()
		_vastaa(r[1], r[2])
		menu.open_main()
		var ennen := _tekstit()
		await _haku()
		_ok(not _taulu() and _tekstit() == ennen and menu._mode == "main", "%s: päävalikossa ei näy mitään" % r[0])
	_nollaa()
	_vastaa("", 0)
	menu._paivitys._http.timeout = 1.0
	menu.open_main()
	_ok(menu._paivitys._cb.is_valid() and menu._mode == "main", "haku kesken: valikko on heti käytössä")
	var t := Time.get_ticks_msec()
	await _haku()
	_ok(not menu._paivitys._cb.is_valid() and Time.get_ticks_msec() - t < 2500 and not _taulu(), "aikaraja: haku loppuu (%d ms)" % (Time.get_ticks_msec() - t))
	menu._paivitys._http.timeout = Paivitys.AIKARAJA
	_nollaa()
	srv.srv.stop()
	menu.open_main()
	await _haku()
	_ok(not menu._paivitys._cb.is_valid() and not _taulu() and menu._mode == "main", "ei verkkoa: päävalikossa ei näy mitään")
	menu._settings("sub_main")
	menu._tarkista_nyt("sub_main")
	await _haku()
	_ok("Tarkistus ei onnistunut" in _tekstit(), "käsin ilman verkkoa: Tarkistus ei onnistunut")
	await _kuva("5_kasin_virhe")
	srv.srv.listen(portti, "127.0.0.1")


## Peli alkaa, ennen kuin vastaus tulee: ilmoitus odottaa päävalikkoa, myös seuraavaan käynnistykseen.
func _pelin_aikana() -> void:
	_nollaa()
	_vastaa(_versio("stable", "1.1", 2000))
	menu.open_main()
	menu.close()
	await _haku()
	_ok(not menu.visible and not _taulu() and not Settings.get_v("update_found").is_empty(), "kesken pelin: ei ilmoitusta, versio talteen")
	menu.open_pause()
	await _ruutuja(2)
	_ok(not _taulu() and not "Uusi versio" in _tekstit(), "taukovalikossa ei ilmoitusta")
	menu.close()
	menu.open_main()
	await _haku()
	_ok(_taulu() and srv.pyynnot.size() == 1 and Settings.get_v("update_found").is_empty(), "päävalikossa ilmoitus ilman uutta hakua")
	Paivitys.ilmoitus = {}
	Paivitys.muista({"update_found": {"aika": "roskaa"}})
	menu.open_main()
	_ok(not _taulu(), "rikkinäinen talletettu versio ohitetaan")


func _kanavat() -> void:
	# Latestin pelaaja: uusin mainista on uudempi, mutta vaihto Stableen ei tarjoa vanhempaa.
	var ennen: Dictionary = Paivitys.oma
	Paivitys.oma = {"kanava": "latest", "numero": "2026.12.20", "aika": 5000, "paivays": "2026-12-20", "commit": "beef123"}
	_nollaa({"update_channel": 1})
	_vastaa(_versio("latest", "2026.12.27", 6000))
	menu.open_main()
	await _haku()
	_ok(_taulu() and "/latest/versio.json" in srv.pyynnot[0] and "Latest · 27.12.2026 · abc1234" in _tekstit(), "Latest: uudempi ilmoitetaan")
	await _paina("Myöhemmin")
	_vastaa(_versio("latest", "2026.12.27", 6500))
	menu.open_main()
	await _haku()
	_ok(srv.pyynnot.size() == 1 and not _taulu(), "Latest: toinen julkaisu samana päivänä ei tuo ilmoitusta")
	menu._settings("sub_main")
	await _ruutuja(2)
	var valinta: OptionButton = menu._box.find_children("*", "OptionButton", true, false).filter(func(o: OptionButton) -> bool: return o.get_item_text(0) == Paivitys.KANAVA_NIMET[0])[0]
	valinta.select(0)
	valinta.item_selected.emit(0)
	_vastaa(_versio("stable", "1.1", 4000))
	menu.open_main()
	await _haku()
	_ok(srv.pyynnot.size() == 2 and "/stable/" in srv.pyynnot[-1] and not _taulu(), "Latest -> Stable: haku heti, vanhempaa ei tarjota")
	_vastaa(_versio("stable", "1.2", 7000))
	Paivitys.muista({"update_last": 0.0})
	menu.open_main()
	await _haku()
	_ok(_taulu() and "Uusi: 1.2" in _tekstit(), "Latest -> Stable: uudempi numeroitu versio tarjotaan")
	_nollaa()
	_vastaa(_versio("latest", "2026.12.27", 9000))
	menu.open_main()
	await _haku()
	_ok(not _taulu(), "Stable ennen ensimmäistä numeroitua versiota: Latestia ei tarjota")
	Paivitys.oma = ennen


## Asetusten välilehti ja käsin tehty tarkistus: tulos kerrotaan aina, myös kun automaattinen on pois.
func _kasin() -> void:
	_nollaa({"update_auto": false, "update_skip": 2000})
	menu._settings("sub_main")
	await _ruutuja(2)
	var tabs: TabContainer = menu._box.find_children("*", "TabContainer", true, false)[0]
	tabs.current_tab = tabs.get_tab_count() - 1
	_ok(tabs.get_tab_title(tabs.current_tab) == "Päivitykset" and srv.pyynnot.is_empty(), "asetuksissa Päivitykset-välilehti, ei hakua")
	await _kuva("3_asetukset")
	for r: Array in [["uusi", _versio("stable", "1.1", 2000), 200, "Uusi versio saatavilla"], ["sama", _versio("stable", "1.0", 1000), 200, "Sinulla on uusin versio"],
			["tyhjä kanava", _versio("latest", "2026.12.27", 9000), 200, "ei ole vielä julkaistua"], ["virhe", "", 500, "Tarkistus ei onnistunut"]]:
		_vastaa(r[1], r[2])
		menu._settings("sub_main")
		await _ruutuja(2)
		(menu._box.find_children("*", "TabContainer", true, false)[0] as TabContainer).current_tab = 4
		await _paina("Tarkista päivitykset nyt")
		await _haku()
		_ok(r[3] in _tekstit(), "käsin, %s: %s" % [r[0], r[3]])
		await _kuva("4_kasin_%s" % str(r[0]).replace("ä", "a").replace(" ", "_"))
		if r[0] == "uusi":
			await _paina("Lataa")
			_ok(avatut.size() == 1, "käsin: Lataa toimii myös ohitetulle versiolle")
		await _paina("Takaisin")
		_ok("ASETUKSET" in _tekstit(), "käsin, %s: Takaisin asetuksiin" % r[0])
	# Sivulta poistuminen ennen tulosta: tulos ei ilmesty muualle.
	_vastaa(_versio("stable", "1.1", 2000))
	menu._tarkista_nyt("sub_main")
	await _nappain(KEY_ESCAPE)
	await _haku()
	_ok(menu._mode == "main" and not "Uusi versio" in _tekstit(), "käsin: Esc ennen tulosta palaa päävalikkoon")


func _klikkaa(p: Vector2) -> void:
	for alas in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = p
		ev.global_position = p
		ev.pressed = alas
		get_viewport().push_input(ev, true)
	await _ruutuja(2)


func _nappi(teksti: String) -> Button:
	for b: Button in _napit(menu._root):
		if b.text == teksti:
			return b
	return null


## Alavalikon "Takaisin" kahdesti samaan kohtaan: jälkimmäinen klikkaus voi osua päävalikon "Lopeta"-nappiin eikä saa sulkea
## peliä. Hetken päästä "Lopeta" toimii.
func _kaksoisklikkaus() -> void:
	_nollaa({"update_auto": false})
	var osui := 0
	for sivu: Array in [["Asetukset", menu._settings], ["Tekijät", menu._credits], ["Lataa peli", func(k: String) -> void: menu._slots("load", k)]]:
		(sivu[1] as Callable).call("sub_main")
		await _ruutuja(3)
		var takaisin := _nappi("Takaisin")
		if takaisin == null:
			_ok(false, "%s: ei Takaisin-nappia" % sivu[0])
			continue
		var p := takaisin.get_global_rect().get_center()
		await _klikkaa(p)
		_ok(menu._mode == "main", "%s: Takaisin palaa päävalikkoon" % sivu[0])
		var lopeta := _nappi("Lopeta")
		osui += int(lopeta != null and lopeta.get_global_rect().has_point(p))
		await _klikkaa(p)
		_ok(peli.lopetettu == 0, "%s: kaksoisklikkaus ei sulje peliä" % sivu[0])
	print("PV Lopeta samassa kohdassa kuin Takaisin: %d / 3 sivua" % osui)
	menu.open_main()
	await get_tree().create_timer(0.6).timeout
	await _ruutuja(2)
	await _klikkaa(_nappi("Lopeta").get_global_rect().get_center())
	_ok(peli.lopetettu == 1, "Lopeta sulkee pelin")
