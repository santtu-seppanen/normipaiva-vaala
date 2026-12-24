extends SceneTree
## Matkojen välianimaatiot ja taustarakennus (docs/kehitys.md): käynnistää pelin, ajaa mopomatkan rajan yli Vaalaan
## (Vaala rakentuu animaation aikana) tai junamatkan Kajaaniin (Kajaani rakentuu), mittaa ruutujen välit animaation
## aikana ja ottaa kuvan perillä. Ympäristö: MATKA=vaala|kajaani, KUVA=<png>. Oma HOME (ei koske pelaajan tallennukseen):
## HOME=$TMPDIR/normipaiva_ajot/home MATKA=kajaani KUVA=/tmp/k.png godot --path . --script tools/testit/matka_tokkiminen.gd
var main: Node
var n := 0
var vaihe := "alku"
var t_prev := 0
var t_alku := 0
var gaps: Array[int] = []
var musta_ennen := false  # edellinen ruutu oli mustaa (välianimaation häivytys): sen aikana jumi ei näy
var mustat := 0
var matka := OS.get_environment("MATKA")
func _initialize() -> void:
	load("res://scripts/main.gd").skip_menu = true  # ilman tallennusta päävalikko vain odottaisi valintaa (V-229)
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	RenderingServer.frame_pre_draw.connect(func() -> void: pre = Time.get_ticks_msec())
	RenderingServer.frame_post_draw.connect(func() -> void: post = Time.get_ticks_msec())
var pre := 0  # edellisen ruudun piirron alku ja loppu: kertoo, meneekö jumi skripteihin vai piirtoon
var post := 0
var putket := 0
## Käännetyt piirtoputket (varjostimet) tähän mennessä.
func _putkia() -> int:
	var o := 0
	for mo in [Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW,
			Performance.PIPELINE_COMPILATIONS_SPECIALIZATION, Performance.PIPELINE_COMPILATIONS_CANVAS]:
		o += int(Performance.get_monitor(mo))
	return o
func _valmis() -> bool:
	if matka == "kajaani":
		return main.kajaani != null and main.kajaani.valmis
	return main.mopo_trip != null and main.mopo_trip.vaala_valmis()
func _process(_d: float) -> bool:
	n += 1
	var now := Time.get_ticks_msec()
	match vaihe:
		"alku":
			if main.get("ladattu") and n > 300:
				if main.menu.has_method("close"):
					main.menu.close()
				paused = false
				if n > 600:
					vaihe = "lahto"
		"lahto":
			print("MATKA lähtö %s, valmis ennen: %s" % [matka, _valmis()])
			t_alku = now
			if matka == "kajaani":
				main._juna_kajaaniin()
			else:
				main._on_mopo_raja("vaala")
			vaihe = "matka"
		"matka":
			if _valmis() and not get_meta("valmis_tulostettu", false):
				set_meta("valmis_tulostettu", true)
				print("MATKA kartta valmis %d ms lähdöstä" % (now - t_alku))
			if musta_ennen:
				if now - t_prev > 50:
					mustat += now - t_prev
			else:
				gaps.append(now - t_prev)
				if now - t_prev > 100:
					print("MATKA jumi %d ms (%.1f s), valmis %s" % [now - t_prev, (now - t_alku) / 1000.0, _valmis()])
			var fade: ColorRect = main.cutscene.get("_fade")
			musta_ennen = fade != null and main.cutscene.get("_layer").visible and fade.color.a > 0.95
			if main.state != "cutscene" and main.cutscene.get("_active") != true and now - t_alku > 3000:
				var g := gaps.duplicate()
				g.sort()
				var n50 := g.filter(func(x: int) -> bool: return x > 50).size()
				var s50 := 0
				for x in g:
					if x > 50:
						s50 += x
				print("MATKA perillä %d ms, näkyviä ruutuja %d, >50 ms %d (yht. %d ms), pisin %d ms, mustassa ruudussa %d ms, valmis %s" % [now - t_alku, g.size(), n50, s50, g[-1], mustat, _valmis()])
				vaihe = "kuva"
				t_alku = now
		"kuva":
			if now - t_prev > 100:  # perillä: ensimmäiset ruudut, varjostimet ja maailman ensimmäinen piirto (V-630)
				print("MATKA jumi perillä %d ms (%.1f s perilletulosta): skriptit %d, piirto %d, piirron jälkeen %d ms, uusia putkia %d" % [
					now - t_prev, (now - t_alku) / 1000.0, pre - t_prev, post - pre, now - post, _putkia() - putket])
			putket = _putkia()
			if now - t_alku > 8000:
				var w: Node = main.kajaani if matka == "kajaani" else main.mopo_trip.vaala
				var kaikki := w.find_children("*", "", true, false)
				var by := {}
				for c in kaikki:
					by[c.get_class()] = by.get(c.get_class(), 0) + 1
				var keys := by.keys()
				keys.sort()
				print("MATKA solmuja %d, puussa %s" % [kaikki.size(), w.is_inside_tree()])
				print("MATKA tyypit ", ", ".join(keys.map(func(k: String) -> String: return "%s=%d" % [k, by[k]])))
				root.get_viewport().get_texture().get_image().save_png(OS.get_environment("KUVA"))
				quit()
	t_prev = now
	if n > 20000:
		print("MATKA aikaraja, vaihe ", vaihe)
		quit()
	return false
