extends SceneTree
## Ennakkovalikko (docs/kehitys.md): päävalikko aukeaa heti ja maailma rakentuu sen takana. Mittaa ajan valikon
## näkymiseen ja latauksen valmistumiseen sekä ruutujen välit latauksen aikana (valikon vaste). Ympäristö:
## KUVA=<polun alku> (kuvat _alku, _odotus, _valmis), JATKA=1 painaa "Jatka peliä" (ilman tallennusta "Aloita peli":
## kohtaus ladataan uudelleen alkuvideon kanssa) sekunnin kuluttua (odottaa latausta).
## LOPETA=1 ja UUSI=1: ne valinnat kesken latauksen (UUSI poistaa testikodin tallennuksen).
## VALEIN=<ms>: kuva latauksen aikana tämän välein (_lataus_00, _01, ..., enintään 12), esim. tallennuksen jatkon
## vaiheittaisen rakennuksen aikana (main.gd _jatko_vaala_valmiiksi). LATAUSRUUTU=1: käynnistys kuten tallennuksen
## latauksen, "Päävalikkoon"-jatkon ja "Aloita päivä alusta" -valinnan jälkeen (skip_menu: latausruutu ilman valikkoa);
## ruutujen välit mitataan alusta latauksen valmistumiseen.
## HOME=$TMPDIR/normipaiva_ajot/home KUVA=/tmp/e godot --path . --script tools/testit/ennakkovalikko.gd
var main: Node
var t0 := 0
var t_prev := 0
var t_valikko := -1
var t_valmis := -1
var gaps: Array[int] = []
var kuvat := {}
var painettu := false
var latausruutu := OS.get_environment("LATAUSRUUTU") != ""
var t_kuva := 0
var n_kuva := 0
func _initialize() -> void:
	print("ENNAKKO tallennus on: %s" % FileAccess.file_exists("user://normipaiva.cfg"))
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

## Jumi ja sen ruudun skriptien (process) ja fysiikan aika: erottaa skriptityön piirrosta (pipeline-käännökset, GPU).
func _jumi(now: int) -> void:
	print("ENNAKKO jumi %d ms (%.1f s), process %d ms, fysiikka %d ms" % [now - t_prev, (now - t0) / 1000.0,
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0])

func _process(_d: float) -> bool:
	var now := Time.get_ticks_msec()
	if not is_instance_valid(main):  # UUSI: kohtaus ladattiin uudelleen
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
	if t_valikko < 0 and menu.visible:
		t_valikko = now
		print("ENNAKKO valikko näkyvissä %d ms käynnistyksestä, lataa %s" % [now - t0, menu.lataa])
	elif t_valikko >= 0:
		gaps.append(now - t_prev)
		if now - t_prev > 250:
			_jumi(now)
	if t_valikko >= 0 and now - t_valikko > 600:
		_kuva("alku")
	if OS.get_environment("JATKA") != "" and not painettu and t_valikko >= 0 and now - t_valikko > 1000:
		painettu = true
		print("ENNAKKO painetaan Jatka, lataa %s" % menu.lataa)
		(menu._num_cbs[0] as Callable).call()
	# LOPETA=1: "Lopeta" kesken taustarakennuksen (peli sulkeutuu vaiheen jälkeen). UUSI=1: "Uusi peli" ja vahvistus
	# kesken latauksen (kohtaus ladataan uudelleen vasta, kun lataus on valmis, ja alkuvideo alkaa).
	if not painettu and t_valikko >= 0 and now - t_valikko > 2500 and t_valmis < 0:
		if OS.get_environment("LOPETA") != "":
			painettu = true
			print("ENNAKKO painetaan Lopeta %d ms, taustarakennuksia %d" % [now - t0, load("res://scripts/taustarakennus.gd").kaynnissa])
			(menu._num_cbs[menu._num_cbs.size() - 1] as Callable).call()
		elif OS.get_environment("UUSI") != "":
			painettu = true
			var looks: Variant = load("res://scripts/looks.gd")
			looks.outfit = "farkut"  # edellisen pelin asu: uuden pelin pitää nollata se
			looks.hat = "stetson"
			menu._confirm_new()
			(menu._num_cbs[0] as Callable).call()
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
		quit()
		return true
	t_prev = now
	return false
