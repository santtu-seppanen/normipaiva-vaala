extends Node3D
## Walkman ja kasetit (headphones.gd, inventory.gd kasettikotelo) ilman pelimaailmaa: kaikki biisit löytyvät ja latautuvat, kasetin
## vaihto, seuraava, seis ja jatko, tauko, valmiiksi asetettu kasetti, klikkaukset ja mahtuminen sivulle; mix tape (äänitys, soitto
## peräkkäin, poisto, täysi nauha, tallennus); RC-helikopterin malli.
## Ajo: tools/testit/aja.sh tscn tools/testit/walkman.tscn (--headless: ei kuvia). Kuvat: kotelo, mix tape ja kopteri.

const Kasettibiisit := preload("res://scripts/kasettibiisit.gd")
const Headphones := preload("res://scripts/headphones.gd")
const Tuonti := preload("res://scripts/tuonti.gd")
const Inventory := preload("res://scripts/inventory.gd")
const Drone := preload("res://scripts/drone_game.gd")
const MG := preload("res://scripts/mg_draw.gd")

var headphones: Node  # inventory.gd lukee nämä pelistä
var vikoja := 0
var _out := ""


func inventory_items() -> Array:
	return [{"icon": "walkman", "name": "Walkman ja kasetit", "count": 1, "desc": "", "use": "kasetit", "use_label": "avaa kasettikotelo"}]


func inventory_info() -> Dictionary:
	return {"money": "12,50", "lines": [], "list": []}


func _ok(e: bool, t: String) -> void:
	if e:
		print("WM OK ", t)
	else:
		vikoja += 1
		print("TESTI VIKA ", t)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			_out = a
	headphones = Headphones.new()
	add_child(headphones)
	var l: Array = headphones.lista
	var polut := {}
	for k: Dictionary in l:
		polut[k.path] = true
		var st: AudioStream = Tuonti.aani(k.path)
		if st == null or st.get_length() < 20.0 or k.nimi == "":
			_ok(false, "kasetti %s latautuu" % [k])
	print("WM kasetit: ", l.map(func(k: Dictionary) -> String: return "%s / %s" % [k.nimi, k.esittaja]))
	_ok(l.size() >= 24 + Kasettibiisit.SONGS.size() and polut.size() == l.size(), "%d eri kasettia" % l.size())
	for sg: Dictionary in Kasettibiisit.SONGS:  # kasetit() ohittaa puuttuvan tiedoston hiljaa
		_ok(polut.has(sg.file), "oma biisi %s on kasettina" % sg.title)
	for dir: String in ["kuulokkeet", "iskelma", "tanssit", "kasetit"]:
		for f in DirAccess.get_files_at("res://assets/music/" + dir):
			if f.get_extension() in ["mp3", "ogg"]:
				_ok(polut.has("res://assets/music/%s/%s" % [dir, f]), "biisi %s on kasettina" % f)
	# Tuomaton biisi (tuonti.gd): sama tiedosto ilman tuotua versiota soi suoraan tiedostosta, ja haku löytää sen.
	var kansio := "user://tuonti_testi"
	DirAccess.make_dir_recursive_absolute(kansio)
	DirAccess.copy_absolute(ProjectSettings.globalize_path(Kasettibiisit.SONGS[0].file), ProjectSettings.globalize_path(kansio + "/biisi.mp3"))
	var tuo := ConfigFile.new()
	tuo.set_value("deps", "dest_files", ["res://.godot/imported/ei_ole.mp3str"])
	tuo.save(kansio + "/biisi.mp3.import")
	var raaka: AudioStream = Tuonti.aani(kansio + "/biisi.mp3")
	_ok(not Tuonti.tuotu(kansio + "/biisi.mp3") and raaka != null and raaka.get_length() > 20.0, "tuomaton biisi aukeaa suoraan tiedostosta")
	_ok(Array(Tuonti._etsi(kansio)) == [kansio + "/biisi.mp3"], "haku löytää tuomattoman")
	var t0 := Time.get_ticks_msec()
	var kaikki := Tuonti._etsi("res://assets")
	print("WM tuomatta %d tiedostoa, haku %d ms" % [kaikki.size(), Time.get_ticks_msec() - t0])
	headphones.aseta(l[5].path)
	_ok(not headphones.on and headphones.kasetti().path == l[5].path, "tallennettu kasetti soittimessa, ei soi")
	headphones.toggle()
	await get_tree().process_frame
	_ok(headphones.on and headphones._player.playing and headphones.title.begins_with(l[5].nimi), "H soittaa sen: %s" % headphones.title)
	headphones.next()
	_ok(headphones._idx == 6, "N vaihtaa seuraavan")
	headphones.toggle()
	_ok(not headphones.on and headphones._player.stream_paused, "seis")
	headphones.toggle()
	_ok(headphones.on and not headphones._player.stream_paused and headphones._idx == 6, "jatkuu samasta kasetista")
	headphones.vaihda(l.size() - 1)
	headphones.next()
	_ok(headphones._idx == 0, "viimeisen jälkeen ensimmäinen")
	# Jatko tallennuksesta: kasetti ja kohta yhdellä kutsulla.
	for i in 30:
		await get_tree().process_frame
	headphones.toggle()
	headphones.jatka(4, 30.0)
	var kohdat := []
	for i in 30:
		await get_tree().process_frame
		if i % 10 == 9:
			kohdat.append(headphones._player.get_playback_position())
	_ok(headphones._idx == 4 and headphones.on and kohdat[-1] > 29.0 and kohdat[-1] < 40.0, "jatkuu kohdasta 30 s: %s" % [kohdat])
	# Reppu ja kotelo.
	var kerros := CanvasLayer.new()
	add_child(kerros)
	var inv := Inventory.new()
	inv.game = self
	kerros.add_child(inv)
	inv.size = Vector2(1280, 720)
	inv._book = MG.notebook_rect(inv.size)
	inv.avaa_kotelo(true)
	get_tree().paused = true
	headphones._process(0.0)
	_ok(not headphones._player.stream_paused, "kotelo auki: soi, vaikka peli on tauolla")
	for koko: Vector2 in [Vector2(1280, 720), Vector2(1920, 1080), Vector2(1024, 600)]:
		inv.size = koko
		var sivu := MG.notebook_page(MG.notebook_rect(koko), true)
		var nahty := {}
		var ulkona := 0
		var rivi := 0.0
		for puoli in 9:
			inv._puoli = puoli
			var p: Dictionary = inv.kotelo_paikat()
			if puoli >= p.puolia:
				break
			for i in p.kasetit.size():
				var r: Rect2 = p.kasetit[i]
				nahty[p.alku + i] = true
				rivi = r.size.y
				# Pelissä sivu on aina vähintään 1280 x 720 (canvas_items, expand).
				if koko.x >= 1280.0 and inv._hand.get_string_size(l[p.alku + i].nimi, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x > inv.nimen_leveys(r, p.aanita[i]):
					_ok(false, "nimi %s mahtuu riville %s" % [l[p.alku + i].nimi, koko])
				if not sivu.encloses(r) or r.intersects(p.takaisin) or r.intersects(p.kaanna) or r.intersects(p.soitin) or r.size.y < 20.0:
					ulkona += 1
				for j in i:
					if r.intersects(p.kasetit[j]):
						ulkona += 1
		_ok(ulkona == 0 and nahty.size() == l.size(), "%d kasettia mahtuu koteloon %s (rivi %.0f px)" % [nahty.size(), koko, rivi])
	inv.size = Vector2(1280, 720)
	inv._puoli = 0
	var pk: Dictionary = inv.kotelo_paikat()
	inv._kotelo_klikkaus((pk.kasetit[9] as Rect2).get_center())
	_ok(headphones._idx == 9 and headphones.on, "klikkaus vaihtaa kasetin: %s" % headphones.title)
	inv._kotelo_klikkaus((pk.kaanna as Rect2).get_center())
	pk = inv.kotelo_paikat()
	inv._kotelo_klikkaus((pk.kasetit[1] as Rect2).get_center())
	_ok(pk.alku == 24 and headphones._idx == 25 and headphones.on, "kotelo kääntyy, ja toisen puolen kasetti soi: %s" % headphones.title)
	inv.avaa_kotelo(true)
	_ok(inv._puoli == 1, "kotelo aukeaa soivan kasetin puolelta")
	inv._kotelo_klikkaus((pk.soitin as Rect2).get_center())
	_ok(not headphones.on, "soittimen klikkaus pysäyttää")
	inv._kotelo_klikkaus((pk.takaisin as Rect2).get_center())
	_ok(not inv._kotelo and not headphones.kuuntelu, "takaisin reppuun")
	_mix(inv)
	get_tree().paused = false
	# RC-helikopterin malli.
	var m := Drone.make_model(self)
	var alin := INF
	var osat := m.find_children("*", "MeshInstance3D", true, false)
	for mi: MeshInstance3D in osat:
		alin = minf(alin, (mi.global_transform * mi.get_aabb()).position.y)
	_ok(osat.size() == 3 and absf(alin + 0.14) < 0.002, "RC-helikopteri: %d osaa, suksien pohja %.3f m" % [osat.size(), alin])
	if DisplayServer.get_name() != "headless" and _out != "":
		await _kuvat(inv, m)
	print("TESTI valmis, vikoja %d" % vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)


## Mix tape klikkauksin kotelossa, ja soittimen puolella biisin loppu, seuraava, poisto ja tallennus.
func _mix(inv: Control) -> void:
	var hp := headphones
	var l: Array = hp.lista
	inv.size = Vector2(1280, 720)
	inv.avaa_kotelo(true)
	inv._puoli = 0
	hp.vaihda(0)
	var klik := func(osa: String, i: int, mix := false) -> void:
		var p: Dictionary = inv.mix_paikat() if mix else inv.kotelo_paikat()
		var r: Rect2 = p[osa] if i < 0 else p[osa][i]
		inv._kotelo_klikkaus(r.get_center())
	for i: int in [3, 7, 1]:
		klik.call("aanita", i)
	_ok(Array(hp.mix) == [l[3].path, l[7].path, l[1].path] and hp._idx == 0 and hp.mix_i < 0, "äänitys: kolme biisiä klikkausjärjestyksessä, soiva kasetti ei vaihdu")
	klik.call("kasetti", -1, true)
	_ok(hp.mix_i == 0 and hp._idx == 3 and hp.on, "nauha soimaan: %s" % hp.hud_text("N"))
	hp._player.finished.emit()
	_ok(hp.mix_i == 1 and hp._idx == 7, "biisin loputtua seuraava")
	hp.next()
	hp.next()
	_ok(hp.mix_i == 0 and hp._idx == 3, "N käy vain nauhan biisit ja alkaa alusta")
	klik.call("rivit", 2, true)
	_ok(hp.mix_i == 2 and hp._idx == 1, "klikattu biisi soi nauhalta")
	klik.call("poista", 0, true)
	_ok(hp.mix.size() == 2 and hp.mix_i == 1 and hp._idx == 1, "aiemman poisto ei katkaise soivaa")
	klik.call("aanita", 1)
	_ok(Array(hp.mix) == [l[7].path] and hp.mix_i == 0 and hp._idx == 7, "soivan poisto kotelosta: seuraava tilalle")
	klik.call("kasetit", 5)
	hp._player.finished.emit()
	_ok(hp.mix_i < 0 and hp._idx == 5 and hp.mix.size() == 1, "tavallinen kasetti toistaa itseään, nauha säilyy")
	for i in l.size():
		hp.aanita(l[i].path)
	_ok(hp.mix.size() == hp.MIX_MAX and not hp.aanita(l[-1].path) and not hp.aanita(l[7].path), "nauhalle mahtuu %d, ei kahdesti samaa" % hp.mix.size())
	for koko: Vector2 in [Vector2(1280, 720), Vector2(1920, 1080), Vector2(1024, 600)]:
		inv.size = koko
		var sivu := MG.notebook_page(MG.notebook_rect(koko), false)
		var p: Dictionary = inv.mix_paikat()
		var huonot := 0
		for i in p.rivit.size():
			var r: Rect2 = p.rivit[i]
			if not (p.kansi as Rect2).encloses(r) or r.size.y < 18.0 or not r.encloses(p.poista[i]):
				huonot += 1
			for j in i:
				if r.intersects(p.rivit[j]):
					huonot += 1
		_ok(huonot == 0 and sivu.encloses(p.kansi) and sivu.encloses(p.tyhjenna) and not (p.kansi as Rect2).intersects(p.tyhjenna)
			and not (p.kansi as Rect2).intersects(p.kasetti), "kansilehti mahtuu sivulle %s (rivi %.0f px)" % [koko, p.rh])
	inv.size = Vector2(1280, 720)
	# Tallennus: main.gd tallettaa polut, kohdan ja soivan kasetin.
	hp.soita_mix(4)
	var talle := Array(hp.mix)
	var toinen: Node = Headphones.new()
	add_child(toinen)
	toinen.aseta(hp.kasetti().path)
	toinen.aseta_mix(talle + ["res://assets/music/ei_ole.mp3", 7], 4)
	_ok(toinen.mix == hp.mix and toinen.mix_i == 4 and not toinen.on, "tallennettu nauha on soittimessa, ei soi")
	toinen.toggle()
	_ok(toinen.on and toinen.mix_i == 4 and toinen._idx == hp._idx, "H jatkaa nauhan samasta biisistä")
	toinen.jatka(0, 12.0, 6)
	_ok(toinen.mix_i == 6 and toinen._idx == toinen.nro(talle[6]), "kesken jäänyt nauha jatkuu")
	toinen.aseta_mix(["res://assets/music/ei_ole.mp3", l[2].path], 1)
	toinen.siivoa_mix()
	_ok(Array(toinen.mix) == [l[2].path] and toinen.mix_i == 0, "puuttuva biisi putoaa nauhalta")
	toinen.free()
	klik.call("tyhjenna", -1, true)
	_ok(hp.mix.size() == hp.MIX_MAX, "tyhjennys kysyy ensin")
	klik.call("tyhjenna", -1, true)
	_ok(hp.mix.is_empty() and hp.mix_i < 0 and hp.on, "nauha tyhjä, biisi jatkuu omalta kasetiltaan")
	klik.call("kasetti", -1, true)
	_ok(hp.mix_i < 0, "tyhjä nauha ei soi")
	inv.avaa_kotelo(false)


func _kuva(nimi: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(nimi + ".png"))


func _kuvat(inv: Control, m: Node3D) -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	var tausta := Control.new()
	tausta.set_anchors_preset(Control.PRESET_FULL_RECT)
	tausta.draw.connect(func() -> void: MG.notebook(tausta, MG.notebook_rect(tausta.size)))
	inv.get_parent().add_child(tausta)
	inv.get_parent().move_child(tausta, 0)
	inv.show_page(true)
	await _kuva("reppu")
	headphones.vaihda(3)
	inv.avaa_kotelo(true)
	await _kuva("kotelo")
	headphones.vaihda(headphones.lista.size() - 3)
	inv.avaa_kotelo(true)
	await _kuva("kotelo_toinen_puoli")
	inv.set_process(false)  # hiiri ei muuta osaa
	inv._osa = ["aanita", 25]
	inv.queue_redraw()
	await _kuva("mix_tyhja")
	for i: int in [24, 33, 3, 30, 26, 12, 36]:
		headphones.aanita(headphones.lista[i].path)
	inv._puoli = 1
	inv._osa = ["poista", 4]
	inv.queue_redraw()
	await _kuva("mix_aanitys")
	headphones.soita_mix(2)
	inv._osa = ["biisi", 5]
	inv.queue_redraw()
	await _kuva("mix_soi")
	for k: Dictionary in headphones.lista:
		headphones.aanita(k.path)
	inv._puoli = 0
	inv._osa = ["tyhjenna", -1]
	inv._tyhjennys = true
	inv.queue_redraw()
	await _kuva("mix_taynna")
	inv.set_process(true)
	inv.get_parent().visible = false
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.7, 0.78)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.88, 0.95)
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 150, 0)
	sun.shadow_enabled = true
	add_child(sun)
	Drone.make_pad(self, Vector3(0, -0.16, 0), 0.0)
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.current = true
	for k: Array in [["sivu", Vector3(1.7, 0.25, 0.2)], ["etu", Vector3(-0.7, 0.3, -1.4)], ["ylhaalta", Vector3(0.1, 2.0, 0.2)], ["alusta", Vector3(3.0, 1.7, -2.6)]]:
		cam.look_at_from_position(k[1], Vector3(0.35 if k[0] == "alusta" else 0.0, 0, 0.15), Vector3.UP)
		await _kuva("kopteri_" + k[0])
