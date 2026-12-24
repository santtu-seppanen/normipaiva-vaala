extends Node
## Vapaat pihahommat kuvina (docs/pelin-sisalto.md, Santun hommat). Ajo: aja.sh scene vapaat_kuvat --nopea
## [--osa=laput] (nopea = ruutu piirretään vain kuvia varten, laput = vain a, b ja g). Kuvat shot_dir-kansioon (vk_*.png), HUD näkyvissä koko ajon (main._testi_hud). Pelin omat polut: kerrossänky, _hommat_complete,
## Santun paluu klo 12, leikkurin vihje joka ruudun logiikasta, reppu (I), puheikkuna.
##   a  heippalappu uudella rivillä (Hommat.LAPPU_LISAT) ja HUD "Santtu tulee klo 12 · lisät 1" Vaalassa ollessa tehdyn
##      lisähomman jälkeen (a_hud, a_lappu suurennokset)
##   b  Santtu palaa klo 12 ja maksaa: viesti "lisähommista 3,00 mk"
##   c  leikkurin luona: HUD "· lisät 1" ja vihje "…  · lisähomma" (c_hud, c_vihje suurennokset)
##   d  lisähomma Santun ollessa kotona: viesti "Lisähomma tehty: Nurmikko! Santtu maksoi 3,00 mk."
##   e  repun lappu: oma otsikko "Lisähommat (Santtu maksaa 3,00 mk/kpl):" ja rivi (e_lappu suurennos)
##   f  Santun ehdotus puheikkunassa ("Lista on tehty. Jos vielä jaksat, …")
##   g  aamulappu uudella rivillä (g_lappu suurennos)
## Tarkistukset TESTI VIKA -riveinä: tekstit ruudun sisällä eivätkä päällekkäin (HUD-rivit, lappu, vihje, viesti,
## näppäinohje, tutka, puheikkuna).

const Mokki := preload("res://scripts/mokki.gd")
const Hommat := preload("res://scripts/santun_hommat.gd")
const MG := preload("res://scripts/mg_draw.gd")
const OTSIKKO := "Lisähommat (Santtu maksaa 3,00 mk/kpl)"

var main
var shot_dir := "user://vapaat_kuvat"
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("VK OK " + t)
	else:
		_vika(t)


func _odota(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _odota_ulkona(max_s: float) -> bool:
	var t := 0.0
	while (main.state != "ulkona" or main.cutscene.busy) and t < max_s:
		await _odota(0.1)
		t += 0.1
	return main.state == "ulkona" and not main.cutscene.busy


## Ruutu kuvaksi shot_dir/vk_<nimi>.png (HUD näkyvissä). Palauttaa kuvan (suurennoksiin), headless: null.
func _kuva(nimi: String) -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	main._testi_hud = true
	main._hud.visible = true
	var piirto := RenderingServer.render_loop_enabled  # --nopea (main.gd): piirto päällä vain kuvan ajan
	RenderingServer.render_loop_enabled = true
	get_viewport().disable_3d = false
	await get_tree().process_frame
	await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").piirra(self)
	var img := get_viewport().get_texture().get_image()
	RenderingServer.render_loop_enabled = piirto
	get_viewport().disable_3d = not piirto
	var polku := shot_dir.path_join("vk_%s.png" % nimi)
	img.save_png(polku)
	print("VK kuva ", polku)
	return img


## Suurennos: ruudun alue r kaksinkertaisena (shot_dir/vk_<nimi>.png).
func _zoom(img: Image, r: Rect2, nimi: String) -> void:
	if img == null:
		return
	var rect := Rect2i(r.grow(8.0)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if rect.size.x < 8 or rect.size.y < 8:
		_vika("%s: suurennoksen alue ruudun ulkopuolella (%s)" % [nimi, r])
		return
	var c := img.get_region(rect)
	c.resize(rect.size.x * 2, rect.size.y * 2, Image.INTERPOLATE_LANCZOS)
	var polku := shot_dir.path_join("vk_%s.png" % nimi)
	c.save_png(polku)
	print("VK kuva ", polku)


## Pelaaja mökin paikalliseen kohtaan katse kohti kohtaa (pelaajan kamera seuraa).
func _pos(local: Vector3, kohti := Vector3.INF) -> void:
	var m = main.mokki
	var w = main.walker_out
	w.global_position = m.to_global(Vector3(local.x, m.h(local.x, local.z) + 0.4, local.z))
	w.velocity = Vector3.ZERO
	if kohti != Vector3.INF:
		var d: Vector3 = m.to_global(kohti) - w.global_position
		w.rotation.y = atan2(-d.x, -d.z)
	w.activate_camera()


func _santtu_kannolle() -> void:
	var m = main.mokki
	m.santtu_go_home()
	var t := 0.0
	while m.santtu_out() and t < 30.0:
		await _odota(0.25)
		t += 0.25


func _lappu() -> Array:
	var out: Array = []
	for c in main._note._box.get_children():
		if c is Label and not c.is_queued_for_deletion():
			out.append(c.text)
	return out


func _lappu_piiloon() -> void:
	if main._note._tw != null:
		main._note._tw.kill()
	main._note._holder.modulate.a = 0.0


## Nukkuminen kerrossängyssä kuten E sängyllä; aamun lappu jää ruudulle.
func _nuku() -> void:
	main._enter_mokki("ovi")
	await _odota(0.4)
	main.mokki_int.slept.emit()
	await _odota(1.0)
	await _odota_ulkona(40.0)
	await _odota(1.6)


## HUD-rivien (kellon alla) alue tekstin koon mukaan.
func _hud_rect() -> Rect2:
	return Rect2(main._stats.position, main._stats.get_minimum_size())


## Yhteinen ruututarkistus: HUD-rivit ruudun sisällä, eivät lapun, tutkan eivätkä näkyvän viestin päällä.
func _ruutu(kuva: String) -> void:
	var vr: Rect2 = get_viewport().get_visible_rect()
	var hr := _hud_rect()
	_ok(vr.encloses(hr), "%s: HUD-rivit ruudun sisällä (%s)" % [kuva, hr])
	if main._note.is_showing():
		var pr: Rect2 = main._note._paper.get_global_rect()
		_ok(vr.encloses(pr.grow(-4.0)) and hr.position.x >= pr.end.x, "%s: lappu ruudun sisällä (%s), HUD-rivit sen oikealla (x %.0f)" % [
			kuva, pr, hr.position.x])
	if main._minimap != null and main._minimap.visible:
		_ok(not hr.intersects(main._minimap.get_global_rect()), "%s: HUD-rivit eivät tutkan päällä" % kuva)
	if main._msg.visible and main._msg.text != "" and main._msg_time > 0.0:
		var mr: Rect2 = main._msg_rect()
		_ok(vr.encloses(mr) and not mr.intersects(hr.grow(2.0)), "%s: viesti '%s' ruudun sisällä (%s), ei HUD-rivien päällä" % [
			kuva, main._msg.text.left(40).replace("\n", " / "), mr])
		if main._note.is_showing():
			_ok(not mr.intersects(main._note._paper.get_global_rect()), "%s: viesti ei lapun päällä" % kuva)
		# V-342: viesti ei tutkan eikä sen yläpuolisen Kunto-palkin päällä.
		var tu := Rect2()
		if main._minimap != null and main._minimap.visible:
			tu = main._minimap.get_global_rect()
			if main._stamina_box.visible:
				tu = tu.merge(main._stamina_box.get_global_rect())
		_ok(not mr.intersects(tu), "%s: viesti (%s, fontti %d) ei tutkan tai kunnon päällä (%s)" % [kuva, mr,
			main._msg.get_theme_font_size("font_size"), tu])
	_lappu_vapaa(kuva)


## V-335: lappu teippeineen ei peitä kelloa eikä näppäinohjetta, ja näppäinohje on ruudun sisällä, ei tutkan päällä.
func _lappu_vapaa(kuva: String) -> void:
	if not main._note.is_showing():
		return
	var pr: Rect2 = main._note._paper.get_global_rect().merge(main._note._tape.get_global_rect())
	var kello: Rect2 = main._clock_hud.get_global_rect()
	_ok(not pr.intersects(kello), "%s: lappu ei kellon päällä (lapun yläreuna %.0f, kello %.0f)" % [kuva, pr.position.y, kello.end.y])
	var hb = main._help_bar
	if hb.visible and hb._a >= 1.0:
		var lr: Rect2 = hb._pill.get_global_rect()
		_ok(not pr.intersects(lr) and get_viewport().get_visible_rect().encloses(lr)
			and not lr.intersects(main._minimap.get_global_rect()), "%s: näppäinohje %s lapun ja tutkan välissä" % [kuva, lr])


func run() -> void:
	DirAccess.make_dir_recursive_absolute(shot_dir)
	await _odota_ulkona(60.0)
	main.mokki.ensure_built()
	main.tilat.firsts = main.tilat.firsts.filter(func(x): return not x in ["siitari", "lava", "mopokisa_voitto", "kajaani"])
	main._testi_hud = true
	main._hud.visible = true
	await _heippapaiva()
	if not "--osa=laput" in OS.get_cmdline_user_args():
		await _leikkuri()
		await _reppu()
		await _ehdotus()
	await _aamulappu()
	main._testi_hud = false
	print("VK tulos: %d vikaa" % vikoja if vikoja > 0 else "VK tulos: kaikki kunnossa")


## a ja b: ensimmäinen hommapäivä (heippalappu), lisähomma Santun ollessa Vaalassa, maksu paluussa.
func _heippapaiva() -> void:
	var h = main.hommat
	var a = main.arki
	var q = main.quests.tarina
	var m = main.mokki
	h.stop()
	h.reviews = []
	h.kunnossa = {}
	h.lisa_kertyma = {}
	h.nights = 0  # kerrossänky nostaa yöt yhteen: ensimmäinen hommapäivä (2 hommaa) kuten pelin alussa
	h.hermo = 0.0
	h.banned_day = -1
	h.sauna_edistys = {}
	m.set_sauna_fixed(false)
	h.sauna_fixed = false
	q.aseta_lippu("heippalappu", false)
	a.heippa_day = -1
	a.palannut = false
	a.paluu_sanottu = false
	a.palkkio = false
	a.heippa_lappu = []
	a.idea_jono = []
	main._set_carry("")
	main.clock_min = 21.0 * 60.0
	await _nuku()
	print("VK a: päivä %d, hommat %s, heippa %s, poissa %s" % [main.day, h.tasks, a.heippa_day == main.day, a.santtu_poissa()])
	if "nurmi" in h.tasks:  # leikkuri (c) lisähommaksi: helppo homma toiseksi ja lappu uudestaan
		h.tasks[h.tasks.find("nurmi")] = "palju"
		main._hommat_prepare()
		a.heippa_lappu = a.heippa_rivit()
		main._note.show_note(a.heippa_lappu, "– Santtu", main.HEIPPA_S)
		await _odota(1.0)
	_ok(a.santtu_poissa() and main._note.is_showing() and h.lisa_auki("ranni", main.day) and h.lisa_auki("nurmi", main.day),
		"a: heippapäivä, Santtu Vaalassa, rännit ja nurmi lisähommina")
	var lappu := _lappu()
	print("VK a: lappu ", lappu)
	var i_lisa := lappu.find(Hommat.LAPPU_LISAT)
	var i_jos := lappu.find("Jos ehit:")
	_ok(i_lisa > 0 and (i_jos < 0 or i_lisa < i_jos), "a: heippalapussa rivi '%s' ennen 'Jos ehit' (%d / %d)" % [Hommat.LAPPU_LISAT, i_lisa, i_jos])
	main._hommat_complete("ranni")
	main._update_hud()
	await _odota(0.4)
	main._update_hud()
	_ok("Santtu tulee klo 12 · lisät 1" in main._stats.text, "a: HUD '%s'" % main._stats.text.replace("\n", " | "))
	_ok("Lisähomma tehty: Rännit! Santtu maksaa, kun tulee Vaalasta klo 12." in main._msg.text
		or main._msg_queue.any(func(v: Array) -> bool: return "Santtu maksaa, kun tulee Vaalasta" in String(v[0])),
		"a: viesti lisähommasta, maksu paluussa ('%s')" % main._msg.text.left(60).replace("\n", " / "))
	var img := await _kuva("a_heippalappu")
	_ruutu("a")
	_zoom(img, _hud_rect(), "a_hud")
	_zoom(img, main._note._paper.get_global_rect(), "a_lappu")
	# b: Santtu palaa klo 12 pihatieltä ja maksaa lisähomman.
	_lappu_piiloon()
	var t := 0.0
	while (not main._msg_queue.is_empty() or main._msg_time > 0.0 or not a.idea_jono.is_empty()) and t < 90.0:
		await _odota(0.5)
		t += 0.5
	var tie: Vector3 = Mokki.RIDE_LOCAL + Vector3(0, 0, 2.2)
	_pos(Vector3(-1.5, 0, -14.0), tie)
	await _odota(0.5)
	var raha0: float = main.money
	main.clock_min = 12.0 * 60.0 - 0.3
	t = 0.0
	while not "lisähommista" in main._msg.text and t < 10.0:
		await _odota(0.1)
		t += 0.1
	await _odota(1.2)
	print("VK b: palannut %s, raha %+.2f, viesti '%s' (%.1f s)" % [a.palannut, main.money - raha0, main._msg.text, t])
	_ok(a.palannut and is_equal_approx(main.money - raha0, Hommat.LISA_PALKKA)
		and main._msg.text == "Santtu tuli Vaalasta ja katsoi pihan: lisähommista 3,00 mk.", "b: paluu klo 12 ja maksu viestillä")
	main._update_hud()
	await _kuva("b_paluu")
	_ruutu("b")


## c ja d: leikkurin vihje lisähommana ja lisähomma Santun ollessa kotona.
func _leikkuri() -> void:
	var h = main.hommat
	var m = main.mokki
	h.hermo = 0.0
	var mower: Vector3 = m.to_local(main.mokki_lawn.mower.global_position)
	var taka: Vector3 = (mower - Mokki.SANTTU_LOCAL)
	taka.y = 0.0
	_pos(mower + taka.normalized() * 1.1, mower)
	var t := 0.0
	while not main._hint.text.begins_with("[E] Käynnistä") and t < 3.0:
		await _odota(0.1)
		t += 0.1
	await _odota(0.3)
	main._update_hud()
	var vihje: String = main._hint.text
	print("VK c: vihje '%s', HUD '%s'" % [vihje, main._stats.text.replace("\n", " | ")])
	_ok(vihje.begins_with("[E] Käynnistä Santun vanha leikkuri (leikattu ") and vihje.ends_with(")  · lisähomma"),
		"c: leikkurin vihje lisähommana '%s'" % vihje)
	_ok(("Santun hommat 0 / %d · hermot" % h.tasks.size()) in main._stats.text and "· lisät 1" in main._stats.text,
		"c: HUD '%s'" % main._stats.text.replace("\n", " | "))
	var img := await _kuva("c_leikkuri")
	_ruutu("c")
	var vr: Rect2 = get_viewport().get_visible_rect()
	var hb = main._hint_bar
	var laatta: Rect2 = hb._pill.get_global_rect()
	var rivit: int = hb._rows.get_child_count()
	print("VK c: vihjeen laatta %s, rivejä %d" % [laatta, rivit])
	_ok(vr.encloses(laatta) and rivit == 1, "c: vihje yhdellä rivillä ruudun sisällä (%s)" % laatta)
	if main._minimap != null and main._minimap.visible:
		_ok(not laatta.intersects(main._minimap.get_global_rect()), "c: vihje ei tutkan päällä")
	if main._help_bar != null and main._help_bar.visible:
		_ok(not laatta.intersects(main._help_bar._pill.get_global_rect()), "c: vihje ei näppäinohjeen päällä")
	_ok(not laatta.intersects(_hud_rect()), "c: vihje ei HUD-rivien päällä")
	var teksti_r := laatta
	_zoom(img, _hud_rect(), "c_hud")
	_zoom(img, teksti_r, "c_vihje")
	# d: leikkuu valmis lisähommana Santun ollessa kotona (_hommat_complete kuten leikkuupelin lopussa). Edellinen viesti
	# (paluun maksu) ensin loppuun, ettei uusi jää jonoon.
	var tv := 0.0
	while (not main._msg_queue.is_empty() or main._msg_time > 0.0) and tv < 20.0:
		await _odota(0.25)
		tv += 0.25
	main._hommat_complete("nurmi")
	await _odota(0.5)
	main._update_hud()
	print("VK d: viesti '%s', HUD '%s', kupla '%s'" % [main._msg.text, main._stats.text.replace("\n", " | "), m._bubble.text])
	_ok(main._msg.text == "Lisähomma tehty: Nurmikko! Santtu maksoi 3,00 mk." and "· lisät 2" in main._stats.text,
		"d: viesti ja HUD lisät 2")
	await _kuva("d_lisa_tehty")
	_ruutu("d")


## e: repun lappu lisähommineen (I).
func _reppu() -> void:
	var info: Dictionary = main.inventory_info()
	var lst: Array = info.get("lisa_list", [])
	var rivi: String = lst[0] if not lst.is_empty() else ""
	print("VK e: lista %s, lisähommat '%s' %s" % [info.get("list", []), info.get("lisa_title", ""), lst])
	_ok(info.get("lisa_title", "") == OTSIKKO and rivi.contains("Rännit ✔") and rivi.contains("Nurmikko ✔") and rivi.contains("Laituri"),
		"e: repun lappu: '%s' ja '%s'" % [OTSIKKO, rivi])
	main._inventory.toggle()
	for k in 12:
		await get_tree().process_frame
	var img := await _kuva("e_reppu")
	var inv = main._inventory
	var sivu: Rect2 = MG.notebook_page(inv._book, false)
	_zoom(img, sivu, "e_lappu")
	var lay: Dictionary = inv.left_layout()
	print("VK e: vasemman sivun rivejä %d / %d (rivikorkeus %.1f)" % [lay.rows, lay.max_rows, lay.rh])
	_ok(lay.rows <= lay.max_rows, "e: repun lappu mahtuu sivulle (%d / %d riviä, %.1f px)" % [lay.rows, lay.max_rows, lay.rh])
	main._inventory.toggle()
	for k in 6:
		await get_tree().process_frame
	# e2: pitkä tapaus (myöhempi hommapäivä): 4 listahommaa, arvostelut, kireät hermot ja monta lisähommaa. Sivu tiivistyy
	# (inventory.gd left_layout), eikä lisähommarivi saa katketa näkymättömiin.
	var h = main.hommat
	var tasks0: Array = h.tasks.duplicate()
	var rev0: Array = h.reviews.duplicate()
	var hermo0: float = h.hermo
	h.tasks = ["saunakorjaus", "savustus", "ampiaiset", "huussi"]
	h.reviews = [{"day": 1, "stars": 3, "text": ""}, {"day": 2, "stars": 4, "text": ""}]
	h.hermo = 55.0
	var info2: Dictionary = main.inventory_info()
	var lst2: Array = info2.get("list", []) + info2.get("lisa_list", [])
	main._inventory.toggle()
	for k in 12:
		await get_tree().process_frame
	var img2 := await _kuva("e2_reppu_pitka")
	_zoom(img2, sivu, "e2_lappu")
	var lay2: Dictionary = inv.left_layout()
	print("VK e2: lista %s, rivejä %d / %d (rivikorkeus %.1f)" % [lst2, lay2.rows, lay2.max_rows, lay2.rh])
	_ok(info2.get("lisa_title", "") == OTSIKKO and lay2.rows <= lay2.max_rows and lay2.rh < 30.0,
		"e2: pitkä repun lappu tiivistyy ja mahtuu (%d / %d riviä, %.1f px)" % [lay2.rows, lay2.max_rows, lay2.rh])
	main._inventory.toggle()
	for k in 6:
		await get_tree().process_frame
	# e3: V-344: sivua pidempi sisältö (kaikki hommat listalla): viimeinen rivi kertoo, että loppu ei mahdu.
	h.tasks = Hommat.TASKS.keys()
	main._inventory.toggle()
	for k in 12:
		await get_tree().process_frame
	var img3 := await _kuva("e3_reppu_yli")
	_zoom(img3, sivu, "e3_lappu")
	var lay3: Dictionary = inv.left_layout()
	print("VK e3: rivejä %d / %d (rivikorkeus %.1f)" % [lay3.rows, lay3.max_rows, lay3.rh])
	_ok(lay3.rows > lay3.max_rows, "e3: sivu täyttyy (%d / %d riviä), viimeisellä rivillä '%s'" % [lay3.rows, lay3.max_rows,
		inv.loppu_teksti(lay3.rows - lay3.max_rows + 1)])
	main._inventory.toggle()
	for k in 6:
		await get_tree().process_frame
	h.tasks = tasks0
	h.reviews = rev0
	h.hermo = hermo0


## f: Santun ehdotus puheikkunassa, kun lista on tehty.
func _ehdotus() -> void:
	var h = main.hommat
	var m = main.mokki
	h.done = h.tasks.duplicate()
	h.hermo = 0.0
	await _santtu_kannolle()
	var sp: Vector3 = m.santtu.position
	_pos(sp + Vector3(0.6, 0, 1.6), sp)
	await _odota(0.5)
	m.say("Pihan kupla ennen puhetta.", 4.5)  # kuten _santtu_chatter juuri ennen E:tä
	main._talk_open("santtu", m.santtu)
	_ok(m._bubble.text == "", "f: pihan kupla pois puheikkunan auetessa ('%s')" % m._bubble.text)
	await _odota(0.5)
	main._talk_choose("hommat")
	await _odota(0.6)
	var teksti: String = main._talk_box._text.text
	var auki: Array = h.lisa_avoimet(main.day)
	print("VK f: '%s' (auki %s)" % [teksti, auki])
	_ok(not auki.is_empty() and teksti.contains("Lista on tehty. Jos vielä jaksat, %s – maksan erikseen." % Hommat.LISA_EHDOTUS[auki[0]]),
		"f: Santun ehdotus puheikkunassa '%s'" % teksti.left(80))
	await _kuva("f_ehdotus")
	var vr: Rect2 = get_viewport().get_visible_rect()
	var pr: Rect2 = main._talk_box._panel.get_global_rect()
	var tr: Rect2 = main._talk_box._text.get_global_rect()
	_ok(vr.encloses(pr) and pr.encloses(tr.grow(-1.0)), "f: puheikkuna ja teksti ruudun sisällä (%s, %s)" % [pr, tr])
	main._talk_box.close()
	await _odota(0.4)


## g: seuraavan päivän aamulappu uudella rivillä.
func _aamulappu() -> void:
	var h = main.hommat
	main.clock_min = 21.0 * 60.0
	await _nuku()
	var lappu := _lappu()
	print("VK g: päivä %d, hommat %s, lappu %s" % [main.day, h.tasks, lappu])
	var i_lista := lappu.find("Tämän päivän hommat:")
	var i_lisa := lappu.find(Hommat.LAPPU_LISAT)
	_ok(main._note.is_showing() and i_lista >= 0 and i_lisa == i_lista + h.tasks.size() + 1,
		"g: aamulapussa rivi '%s' heti listan jälkeen (%d / %d)" % [Hommat.LAPPU_LISAT, i_lista, i_lisa])
	main._update_hud()
	var img := await _kuva("g_aamulappu")
	_ruutu("g")
	_zoom(img, main._note._paper.get_global_rect(), "g_lappu")
	_lappu_piiloon()
	# g2: V-344: pisin aamulappu: neljä pisintä hommaa, "Eilisistä jäi", lisähommat ja kolme pitkää tilavinkkiä.
	var pitkat: Array = Hommat.TASKS.keys()
	pitkat.sort_custom(func(a: String, b: String) -> bool:
		return String(Hommat.TASKS[a].lappu).length() > String(Hommat.TASKS[b].lappu).length())
	var rivit: Array = ["Huomenta! Kahvi on keittimessä, minä lähin kattomaan verkkoja.", "Tämän päivän hommat:"]
	for t: String in pitkat.slice(0, 4):
		rivit.append("• " + String(Hommat.TASKS[t].lappu))
	rivit += [Hommat.LAPPU_LISAT, "Eilisistä jäi vielä vähän hampaankoloon.",
		"Näytät väsyneeltä: nuku kunnolla, äläkä valvo aamuun asti.", "Syö jotain, tyhjällä vatsalla ei jaksa.",
		"Käy saunassa, niin stressi laskee."]
	main._note.show_note(rivit, "– Santtu", 18.0)
	await _odota(1.2)
	main._update_hud()
	var img2 := await _kuva("g2_aamulappu_pitka")
	_ruutu("g2")
	_zoom(img2, main._note._paper.get_global_rect(), "g2_lappu")
	var koko: float = main._note._holder.scale.x * 22.0
	_ok(koko >= 16.0, "g2: pisimmän aamulapun teksti %.1f px (mittakaava %.2f, leveys %.0f)" % [koko, main._note._holder.scale.x, main._note._width])
	_lappu_piiloon()
