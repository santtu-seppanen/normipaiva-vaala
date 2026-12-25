extends SceneTree
## Ennakkovalikko (docs/kehitys.md): päävalikko aukeaa heti ja maailma rakentuu sen takana. Mittaa ajan valikon
## näkymiseen ja latauksen valmistumiseen sekä ruutujen välit latauksen aikana (valikon vaste). Ympäristö:
## KUVA=<polun alku> (kuvat _alku, _odotus, _valmis), JATKA=1 painaa "Jatka peliä" (ilman tallennusta "Aloita peli":
## kohtaus ladataan uudelleen alkuvideon kanssa) sekunnin kuluttua (odottaa latausta).
## LOPETA=1 ja UUSI=1: ne valinnat kesken latauksen (UUSI poistaa testikodin tallennuksen). Ilman tallennusta valikko
## odottaa valintaa eikä rakenna maailmaa (V-229): "Aloita peli" (JATKA) ja "Uusi peli" (UUSI) lataavat kohtauksen heti
## (yli 5 s = TESTI VIKA), ja ilman valintaa testi päättyy 3 s:n jälkeen (latauksen mittaus: LATAUSRUUTU=1).
## VALEIN=<ms>: kuva latauksen aikana tämän välein (_lataus_00, _01, ..., enintään 12), esim. tallennuksen jatkon
## vaiheittaisen rakennuksen aikana (main.gd _jatko_vaala_valmiiksi). LATAUSRUUTU=1: käynnistys kuten tallennuksen
## latauksen, "Päävalikkoon"-jatkon ja "Aloita päivä alusta" -valinnan jälkeen (skip_menu: latausruutu ilman valikkoa);
## ruutujen välit mitataan alusta latauksen valmistumiseen.
## KAMPPA=1 (JATKA=1:n kanssa): tallennus kämppäkodiksi (Kiertotie 3) ilman paikkaa kuten vanha tallennus kämpässä, ja
## "Jatka peliä" -valinnan jälkeen tilan pitää olla in_kamppa (V-262, main.gd _kamppa_jatka). Vaatii tallennuksen;
## alkuperäinen palautetaan lopuksi (aja silti kopiolla, ks. docs/kehitys.md).
## HOME=$TMPDIR/normipaiva_ajot/home KUVA=/tmp/e godot --path . --script tools/testit/ennakkovalikko.gd
const JUMI_RAJA_MS := 20000  # yksikään käynnistyksen ruutu ei saa kestää näin kauan edes tyhjällä välimuistilla (V-740)
var main: Node
var t0 := 0
var t_prev := 0
var t_valikko := -1
var t_valmis := -1
var gaps: Array[int] = []
var kuvat := {}
var painettu := false
var latausruutu := OS.get_environment("LATAUSRUUTU") != ""
var kamppa := OS.get_environment("KAMPPA") != ""
var kamppa_alkup := PackedByteArray()  # KAMPPA: alkuperäinen tallennus, palautetaan lopuksi (_finalize)
var t_kuva := 0
var n_kuva := 0
var tallennus := false  # tallennus käynnistyksessä (ilman sitä valikko odottaa valintaa, V-229)
var t_painettu := -1  # valinnan hetki (JATKA, UUSI)
var t_vaihtui := -1  # kohtaus vaihtui (Aloita peli, Uusi peli)
func _initialize() -> void:
	tallennus = FileAccess.file_exists("user://normipaiva.cfg")
	print("ENNAKKO tallennus on: %s" % tallennus)
	if kamppa:
		_kamppakoti()
	if latausruutu:
		load("res://scripts/main.gd").skip_menu = true
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	t0 = Time.get_ticks_msec()
	t_prev = t0
func _kuva(nimi: String) -> void:
	if kuvat.has(nimi) or OS.get_environment("KUVA") == "":
		return
	kuvat[nimi] = true
	root.get_viewport().get_texture().get_image().save_png(OS.get_environment("KUVA") + "_" + nimi + ".png")

## KAMPPA: tallennus kämppäkodiksi ilman paikkaa, tilannetta ja aamua (kuten tallennus_jatko.gd kamppa_koti).
func _kamppakoti() -> void:
	var polku := "user://normipaiva.cfg"
	if not FileAccess.file_exists(polku):
		print("TESTI VIKA KAMPPA=1 vaatii tallennuksen (kopioi testitallennus HOMEen)")
		return
	kamppa_alkup = FileAccess.get_file_as_bytes(polku)
	var cfg := ConfigFile.new()
	cfg.load(polku)
	cfg.set_value("rikos_kamppa", "kamppa", "kiertotie")
	cfg.set_value("rikos_kamppa", "muutto", true)
	for s in ["paikka", "tilanne", "aamu"]:
		if cfg.has_section(s):
			cfg.erase_section(s)
	cfg.save(polku)
	print("ENNAKKO kämppäkoti: tallennus kämppäkodiksi (Kiertotie 3), ei paikkaa")

## KAMPPA: alkuperäinen tallennus takaisin viimeisenä (peli tallentaa jatkon jälkeen itse ensimmäisellä vapaalla ruudulla).
func _finalize() -> void:
	if kamppa_alkup.is_empty():
		return
	var f := FileAccess.open("user://normipaiva.cfg", FileAccess.WRITE)
	if f != null:
		f.store_buffer(kamppa_alkup)
		f.close()

## Jumi ja sen ruudun skriptien (process) ja fysiikan aika: erottaa skriptityön piirrosta (pipeline-käännökset, GPU).
func _jumi(now: int) -> void:
	if now - t_prev > JUMI_RAJA_MS:
		print("TESTI VIKA käynnistys seisoi %d ms yhdessä ruudussa (raja %d)" % [now - t_prev, JUMI_RAJA_MS])
	print("ENNAKKO jumi %d ms (%.1f s), process %d ms, fysiikka %d ms, putkia (verkko, pinta, piirto, erikois) %s, vaihe %s" % [now - t_prev, (now - t0) / 1000.0,
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		_putket(), main.mokki.get_meta("vaihe", "") if main.get("mokki") != null else ""])

## Piirtoputkien käännökset edellisen kutsun jälkeen (Forward+). Jumi voi johtua muustakin: V-740:n 47 s oli skriptin laskentaa, vaikka
## samassa ruudussa kääntyi 72 putkea (selvisi vasta `sample <pid>`-näytteestä).
var _putkia := [0, 0, 0, 0]
func _putket() -> Array:
	var nyt := [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION)]
	var ero := []
	for i in 4:
		ero.append(nyt[i] - _putkia[i])
	_putkia = nyt
	return ero

## Valikon nappi järjestysnumerolla (-1 = viimeinen).
func _paina(menu: Node, i: int) -> void:
	var napit: Array = menu._box.get_children().filter(func(c: Node) -> bool: return c is Button and not c.is_queued_for_deletion())
	(napit[i] as Button).pressed.emit()

func _process(_d: float) -> bool:
	var now := Time.get_ticks_msec()
	if not is_instance_valid(main):  # UUSI: kohtaus ladattiin uudelleen
		if t_vaihtui < 0:
			t_vaihtui = now
			print("ENNAKKO uusi peli: kohtaus vaihtui %d ms valinnasta" % (now - t_painettu))
			if not tallennus and t_painettu >= 0 and now - t_painettu > 5000:
				print("TESTI VIKA uusi peli ilman tallennusta odotti taustalatausta %d ms (V-229)" % (now - t_painettu))
		if current_scene != null and current_scene.get("_alkuvideo") != null:
			print("ENNAKKO uusi peli: kohtaus ladattu uudelleen %d ms, alkuvideo %s" % [now - t0, is_instance_valid(current_scene._alkuvideo)])
			var musa: AudioStreamPlayer = root.get_node("Sfx")._music
			if musa != null and musa.playing and musa.volume_db > -30.0:
				print("TESTI VIKA valikon musiikki soi alkuvideon päällä (%.0f dB)" % musa.volume_db)
			var looks: Variant = load("res://scripts/looks.gd")
			if looks.outfit != "tuulipuku" or looks.hat != "":
				print("TESTI VIKA uusi peli jätti edellisen asun: %s, hattu '%s'" % [looks.outfit, looks.hat])
			current_scene.lopeta_peli()  # ei quit(): taustarakennus on kesken (sulkeutuu vaiheen jälkeen)
			main = current_scene
			t_valmis = 1 << 60
		return false
	var valein := int(OS.get_environment("VALEIN"))
	if valein > 0 and t_valmis < 0 and n_kuva < 12 and now - t_kuva > valein and OS.get_environment("KUVA") != "":
		t_kuva = now
		root.get_viewport().get_texture().get_image().save_png(OS.get_environment("KUVA") + "_lataus_%02d.png" % n_kuva)
		print("ENNAKKO kuva lataus_%02d %.1f s" % [n_kuva, (now - t0) / 1000.0])
		n_kuva += 1
	var menu: Node = main.get("menu")
	if latausruutu and t_valikko < 0:
		t_valikko = t0  # latausruutu: välit alusta asti (valikkoa ei avata)
		print("ENNAKKO latausruututila (skip_menu)")
	if menu == null:
		if latausruutu:
			gaps.append(now - t_prev)
			if now - t_prev > 250:
				_jumi(now)
		t_prev = now
		return false
	if kamppa and menu.visible and main.state == "in_kamppa" and not has_meta("kamppa_auki"):
		set_meta("kamppa_auki", true)
		print("TESTI VIKA kämppäkodin jatko jo päävalikon ollessa auki (V-262)")
	if t_valikko < 0 and menu.visible:
		t_valikko = now
		print("ENNAKKO valikko näkyvissä %d ms käynnistyksestä, lataa %s" % [now - t0, menu.lataa])
	elif t_valikko >= 0:
		gaps.append(now - t_prev)
		if now - t_prev > 250:
			_jumi(now)
	if t_valikko >= 0 and now - t_valikko > 600:
		_kuva("alku")
	# Ilman tallennusta ja valintaa valikko vain odottaa (V-229): maailmaa ei rakenneta, joten latausta ei tule.
	if not tallennus and menu.lataa and not painettu and t_valikko >= 0 and now - t_valikko > 3000 \
			and OS.get_environment("JATKA") == "" and OS.get_environment("UUSI") == "" and OS.get_environment("LOPETA") == "":
		painettu = true
		if menu.odottaa_valintaa:
			print("ENNAKKO ei tallennusta: valikko odottaa valintaa, maailmaa ei rakenneta (latauksen mittaus: LATAUSRUUTU=1)")
		else:
			print("TESTI VIKA ei tallennusta, mutta maailma rakentuu valikon takana ja Aloita peli odottaa sitä (V-229)")
		main.lopeta_peli()  # ei quit(): taustarakennus voi olla kesken (sulkeutuu vaiheen jälkeen)
		t_prev = now
		return false
	if OS.get_environment("JATKA") != "" and not painettu and t_valikko >= 0 and now - t_valikko > 1000:
		painettu = true
		t_painettu = now
		print("ENNAKKO painetaan Jatka, lataa %s, odottaa valintaa %s" % [menu.lataa, menu.odottaa_valintaa])
		_paina(menu, 0)
	# LOPETA=1: "Lopeta" kesken taustarakennuksen (peli sulkeutuu vaiheen jälkeen). UUSI=1: "Uusi peli" ja vahvistus
	# kesken latauksen (kohtaus ladataan uudelleen vasta, kun lataus on valmis, ja alkuvideo alkaa).
	if not painettu and t_valikko >= 0 and now - t_valikko > 2500 and t_valmis < 0:
		if OS.get_environment("LOPETA") != "":
			painettu = true
			print("ENNAKKO painetaan Lopeta %d ms, taustarakennuksia %d" % [now - t0, load("res://scripts/taustarakennus.gd").kaynnissa])
			_paina(menu, -1)
		elif OS.get_environment("UUSI") != "":
			painettu = true
			var looks: Variant = load("res://scripts/looks.gd")
			looks.outfit = "farkut"  # edellisen pelin asu: uuden pelin pitää nollata se
			looks.hat = "stetson"
			menu._confirm_new()
			t_painettu = now
			_paina(menu, 0)
			print("ENNAKKO painettu Uusi peli ja vahvistus %d ms, odottaa %s" % [now - t0, menu._odottava.is_valid()])
	if painettu and t_valmis < 0 and now - t_valikko > 1600:
		_kuva("odotus")
	if t_valmis < 0 and main.ladattu:
		t_valmis = now
		var g := gaps.duplicate()
		g.sort()
		var n100 := g.filter(func(x: int) -> bool: return x > 100).size()
		print("ENNAKKO lataus valmis %d ms käynnistyksestä, ruutuja %d, >100 ms %d, pisin %d ms, valikko auki %s, tauolla %s, tila %s" % [
			now - t0, g.size(), n100, g[-1] if not g.is_empty() else 0, menu.visible, paused, main.state])
	# Loppu vasta, kun Kaisuan tila (päävalikon takana vaiheittain) on valmis eikä taustatehtäviä ole kesken: muuten
	# quit() kesken taustatehtävän vuotaa piirtopalvelimen resursseja.
	var kaisua_valmis: bool = main._farm_deferred == false and load("res://scripts/taustarakennus.gd").kaynnissa == 0
	if t_valmis >= 0 and kaisua_valmis and not has_meta("kaisua"):
		set_meta("kaisua", true)
		print("ENNAKKO Kaisuan tila valmis %d ms käynnistyksestä" % (now - t0))
	if t_valmis >= 0 and kaisua_valmis and now - t_valmis > 1500:
		_kuva("valmis")
		print("ENNAKKO loppu: valikko auki %s, tauolla %s, HUD %s" % [menu.visible, paused, main._hud.visible])
		if kamppa:
			if main.state == "in_kamppa" and not menu.visible:
				print("ENNAKKO kämppäkoti: jatko kämpästä päävalikon kautta, tila %s, viesti '%s'" % [main.state, main._msg.text])
			else:
				print("TESTI VIKA kämppäkodin jatko päävalikon kautta: tila %s, valikko auki %s (V-262)" % [main.state, menu.visible])
		quit()
		return true
	t_prev = now
	return false
