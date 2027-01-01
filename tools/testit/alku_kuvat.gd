extends Node
## Pelin alku kuvina (docs/pelin-sisalto.md, Alku): oikea uusi peli ja ensimmäinen ilta HUDin kanssa. Ajo: aja.sh scene
## alku_kuvat. Ensimmäinen käynnistys ottaa testitallennuksen talteen ja aloittaa uuden pelin päävalikon tavalla
## (menu.gd _aloita_alusta: tallennus pois, kenttä uudelleen). Arki.alku_testi ja main.gd:n testi_jatko säilyvät
## uudelleenlatauksen yli, joten toinen käynnistys alkaa kuin "Uusi peli": klo 19, alkuteksti ja katse pihalle.
## Kuvat shot_dir-kansioon (alku_*.png), HUD näkyvissä koko ajon (main.gd _testi_hud):
##   a  Santtu kävelee vastaan alun paikasta (tavoiterivi, tutkan merkki), a2 huikkaus
##   b  ensimmäinen puhe puheikkunassa
##   c  illan askareet HUDissa ja tutkan merkit
##   d  halot sylissä nuotiolle, d2 nuotio palaa (oma kamera nuotion sivulta)
##   e0 keitin tuvassa, e1 kuppi kädessä Santun luona (oma kamera), e1z kuppi lähikuvassa, e2 kahvit annettu
##   f  vieraan kannolla Santun kanssa nuotion äärellä (oma kamera; pelikamera kaiteen takana, V-336)
##   g  tavoite nukkumaan tuvan ovella, g2 kerrossänky sisällä
##   h  aamun heippalappu
##   i  klo 12 Santtu palaa Vaalasta pihatien päästä
## Tarkistukset TESTI VIKA -riveinä. Lopuksi alkuperäinen testitallennus palautetaan.

const Mokki := preload("res://scripts/mokki.gd")
const Arki := preload("res://scripts/arki.gd")
const ArkiRepliikit := preload("res://scripts/arki_repliikit.gd")
const MokkiInterior := preload("res://scripts/mokki_interior.gd")
const VARMUUS := "user://alku_kuvat_varmuus.bin"  # alkuperäinen tallennus ajon ajan (katkennut ajo palauttaa sen ensin)

var main
var shot_dir := "user://alku_kuvat"
var S  # main.gd-skripti: staattiset muuttujat säilyvät uudelleenlatauksen yli
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("AK OK " + t)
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


func _xz(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Ruutu kuvaksi shot_dir/alku_<nimi>.png (HUD näkyvissä).
func _kuva(nimi: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	main._testi_hud = true
	main._hud.visible = true
	await get_tree().process_frame
	await get_tree().process_frame
	var polku := shot_dir.path_join("alku_%s.png" % nimi)
	await load("res://tools/testit/ruutu.gd").kuva(self, polku)
	print("AK kuva ", polku)


## Pelaaja mökin paikalliseen kohtaan katse kohti kohtaa kohti (pelaajan kamera seuraa).
func _pos(local: Vector3, kohti := Vector3.INF) -> void:
	var m = main.mokki
	var w = main.walker_out
	w.global_position = m.to_global(Vector3(local.x, m.h(local.x, local.z) + 0.4, local.z))
	w.velocity = Vector3.ZERO
	if kohti != Vector3.INF:
		var d: Vector3 = m.to_global(kohti) - w.global_position
		w.rotation.y = atan2(-d.x, -d.z)
	w.activate_camera()


## Santun pää kuvassa ja säde kamerasta päähän esteetön (ei mökin takana).
func _santtu_nakyy() -> Array:
	var m = main.mokki
	var cam: Camera3D = get_viewport().get_camera_3d()
	var paa: Vector3 = m.santtu.global_position + Vector3(0, 1.6, 0)
	if cam == null or not m.santtu.visible:
		return [false, false]
	var vr: Rect2 = get_viewport().get_visible_rect()
	var kuvassa: bool = not cam.is_position_behind(paa) and vr.has_point(cam.unproject_position(paa))
	var sade := PhysicsRayQueryParameters3D.create(cam.global_position, paa)
	sade.exclude = [main.walker_out.get_rid()]
	var osuma: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(sade)
	return [kuvassa, osuma.is_empty() or osuma.position.distance_to(paa) < 1.0]


## Oma kamera kuvaan: paikat mökin kehyksessä, y = korkeus maasta. Palauttaa kameran (pois _kamera_pois).
func _kamera(mista: Vector3, mihin: Vector3, fov := 55.0) -> Camera3D:
	var m = main.mokki
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.fov = fov
	var a: Vector3 = m.to_global(Vector3(mista.x, m.h(mista.x, mista.z) + mista.y, mista.z))
	var b: Vector3 = m.to_global(Vector3(mihin.x, m.h(mihin.x, mihin.z) + mihin.y, mihin.z))
	cam.look_at_from_position(a, b, Vector3.UP)
	cam.current = true
	return cam


func _kamera_pois(cam: Camera3D) -> void:
	cam.current = false
	cam.queue_free()
	main.walker_out.activate_camera()


func _near(kohta: Vector3) -> Callable:
	return func(l: Vector3, _r: float) -> bool: return l == kohta


func run() -> bool:
	S = main.get_script()
	if not S.testi_jatko.has("alku"):
		_aloita()
		return true  # uudelleenlataus: ilta jatkuu uudessa kohtauksessa
	main._testi_hud = true
	main._hud.visible = true
	DirAccess.make_dir_recursive_absolute(shot_dir)
	await _ilta()
	_lopeta()
	return false


## Ensimmäinen käynnistys: tallennus talteen ja uusi peli kuten päävalikosta.
func _aloita() -> void:
	if FileAccess.file_exists(VARMUUS):  # edellinen ajo katkesi: alkuperäinen ensin takaisin
		var vf := FileAccess.open(VARMUUS, FileAccess.READ)
		var vanha: PackedByteArray = vf.get_var()
		vf.close()
		if not vanha.is_empty():
			FileAccess.open(main.SAVE_PATH, FileAccess.WRITE).store_buffer(vanha)
		print("AK edellinen ajo katkesi: tallennus palautettu varmuuskopiosta")
	var tallennus := FileAccess.get_file_as_bytes(main.SAVE_PATH)
	var f := FileAccess.open(VARMUUS, FileAccess.WRITE)
	f.store_var(tallennus)
	f.close()
	S.testi_jatko = {"alku": true, "jatka": true, "tallennus": tallennus}
	Arki.alku_testi = true
	print("AK uusi peli: tallennus talteen (%d tavua), kenttä uudelleen" % tallennus.size())
	main.menu._aloita_alusta()


## Loppu: alkuperäinen tallennus takaisin, testikoukut pois.
func _lopeta() -> void:
	main._tallenna_vapaana = false
	main._aamu_odottaa = false
	var tallennus: PackedByteArray = S.testi_jatko.get("tallennus", PackedByteArray())
	if not tallennus.is_empty():
		FileAccess.open(main.SAVE_PATH, FileAccess.WRITE).store_buffer(tallennus)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(main.SAVE_PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(VARMUUS))
	S.testi_jatko = {}
	Arki.alku_testi = false
	main._testi_hud = false
	print("AK tulos: %d vikaa" % vikoja if vikoja > 0 else "AK tulos: kaikki kunnossa")


func _ilta() -> void:
	var m = main.mokki
	var a = main.arki
	var q = main.quests.tarina
	await _odota_ulkona(30.0)
	# --- Uusi peli: klo 19, päivä 1, prologi, alkuteksti, katse pihalle ----------------------------------------------
	var klo: float = main.clock_min
	print("AK alku: päivä %d, kello %.1f, prologi %s, alkuteksti '%s', vastaan_ok %s" % [main.day, klo, a.prologi(),
		main._msg.text.left(40), a.vastaan_ok])
	_ok(main.day == 1 and klo >= main.ALKU_KELLO and klo < main.ALKU_KELLO + 5.0,
		"uusi peli alkaa klo 19 (päivä %d, kello %02d.%02d)" % [main.day, int(klo) / 60, int(klo) % 60])
	_ok(a.prologi() and a.vaihe() == "puhu" and not q.lippu("yo_1") and q.lippu("prologi_iv"),
		"uusi peli prologissa (vaihe '%s')" % a.vaihe())
	_ok(main._msg.text == main.ALKU_TEKSTI, "alkuteksti ruudulla ('%s')" % main._msg.text.left(50))
	var yaw_ero := absf(wrapf(main.walker_out.rotation.y - main.alku_suunta(), -PI, PI))
	_ok(yaw_ero < 0.05 and _xz(m.to_local(main.walker_out.global_position), Mokki.RIDE_LOCAL + Vector3(0, 0, 2.2)) < 1.5,
		"alun paikka pihatien päässä, katse pihalle (ero %.2f rad)" % yaw_ero)
	main._update_hud()
	_ok(main._stats.text.begins_with("Tavoite: Puhu Santulle"), "HUD: '%s'" % main._stats.text.left(40))
	# --- a: Santtu kävelee vastaan ja näkyy alun kamerasta ------------------------------------------------------------
	var t := 0.0
	var kavelee_nakyvissa := false
	while t < 25.0:
		await _odota(0.2)
		t += 0.2
		var n := _santtu_nakyy()
		if n[0] and n[1] and m.santtu_out() and not m.santtu_arrived() and _xz(m.santtu.position, Arki.VASTAAN_LOCAL) > 3.0:
			kavelee_nakyvissa = true
			break
	print("AK a: Santtu kävelee näkyvissä %s (%.1f s, %s)" % [kavelee_nakyvissa, t, m.santtu.position])
	_ok(kavelee_nakyvissa and q.lippu("santtu_vastassa"), "a: Santtu kävelee vastaan ja näkyy alun paikasta (%.1f s)" % t)
	await _odota(0.6)
	await _kuva("a_vastaan")
	var mk: Array = a.merkit()
	_ok(mk.size() == 1 and mk[0][2] == "!" and _xz(mk[0][0], m.santtu.position) < 0.2, "a: tutkan merkki Santun kohdalla")
	t = 0.0
	while m._bubble.text != ArkiRepliikit.VASTAAN and t < 25.0:
		await _odota(0.1)
		t += 0.1
	_ok(m._bubble.text == ArkiRepliikit.VASTAAN, "a2: huikkaus kuplana (%.1f s)" % t)
	await _odota(0.4)
	var n2 := _santtu_nakyy()
	_ok(n2[0] and n2[1], "a2: huikkaava Santtu näkyy (kuvassa %s, esteetön %s)" % n2)
	_ok(not ArkiRepliikit.VASTAAN in main._msg.text, "a2: kupla näkyy, joten ei samaa ruutuviestiä päälle ('%s')" % main._msg.text.left(40))
	await _kuva("a2_huikkaus")
	# --- b: ensimmäinen puhe ----------------------------------------------------------------------------------------
	var sp: Vector3 = m.santtu.position
	var pelaaja_l: Vector3 = m.to_local(main.walker_out.global_position)
	var suunta: Vector3 = (pelaaja_l - sp)
	suunta.y = 0.0
	_pos(sp + suunta.normalized() * 1.7, sp)
	await _odota(0.5)
	main._talk_open("santtu", m.santtu)
	await _odota(0.6)
	var opts: Array = main._talk_options("santtu")
	var ids: Array = opts.map(func(o: Dictionary) -> String: return o.id)
	_ok(main._talk_box.is_open() and main._talk_box._text.text.contains("Kanna halot nuotiolle"),
		"b: ensimmäinen puhe puheikkunassa ('%s')" % main._talk_box._text.text.left(50))
	_ok(q.lippu("ilta_auki") and q.lippu("ilta_esitelty") and not "juttu" in ids and "mitas_nyt" in ids
		and opts.all(func(o: Dictionary) -> bool: return o.enabled), "b: liput ja valinnat %s" % [ids])
	_ok(m._bubble.text == "", "b: huikkauksen kupla pois puheikkunan ajaksi ('%s')" % m._bubble.text.left(30))
	await _kuva("b_puhe")
	main._talk_box.close()
	await _odota(0.8)
	# --- c: illan askareet ------------------------------------------------------------------------------------------
	t = 0.0
	while (m.santtu_out() or not m.santtu.current().begins_with("Sitting")) and t < 40.0:
		await _odota(0.25)
		t += 0.25
	_pos(Vector3(-7.5, 0, 12.5), Mokki.HALKO_LOCAL)  # nuotion vierestä halkopinolle päin
	await _odota(1.0)
	main._update_hud()
	_ok(main._stats.text.begins_with("Tavoite: Kanna halot nuotiolle"),
		"c: HUD '%s'" % main._stats.text.left(80).replace("\n", " | "))
	mk = a.merkit()
	_ok(mk.size() == 2 and mk.any(func(x: Array) -> bool: return _xz(x[0], Mokki.HALKO_LOCAL) < 0.5)
		and mk.any(func(x: Array) -> bool: return _xz(x[0], Mokki.DOOR_LOCAL) < 0.5), "c: merkit halkopinolla ja tuvan ovella")
	await _kuva("c_askareet")
	# --- d: halot nuotiolle -----------------------------------------------------------------------------------------
	_pos(Mokki.HALKO_LOCAL + Vector3(0, 0, -1.0), Mokki.HALKO_LOCAL)
	await _odota(0.4)
	main._hommat_logic(true, _near(Mokki.HALKO_LOCAL))
	_ok(main._carry == "halot" and not "arki_halko" in main.tilat.firsts, "d: halot syliin, ei vielä kirjattu")
	var nuo: Vector3 = Mokki.NUOTIO_LOCAL
	_pos(nuo + Vector3(-1.2, 0, -1.6), nuo)
	await _odota(1.0)
	mk = a.merkit()
	_ok(mk.any(func(x: Array) -> bool: return _xz(x[0], nuo) < 0.5), "d: halot sylissä: merkki nuotiolla")
	# Kamera nuotion sivulta: pelaaja edestä halot sylissä, nuotio välissä (sama kamera sytytyksen jälkeen).
	var dcam := _kamera(nuo + Vector3(2.6, 2.3, 1.0), nuo + Vector3(-0.6, 0.5, -0.8))
	await _odota(0.3)
	await _kuva("d_halot")
	main._nuotio_logic(true)
	_ok("arki_halko" in main.tilat.firsts and m.nuotio_palaa(), "d2: halot nuotioon kirjaa arki_halko, nuotio palaa")
	await _odota(1.2)
	main._update_hud()
	_ok(main._stats.text.begins_with("Tavoite: Keitä iltakahvit ja vie Santulle"), "d2: halojen jälkeen HUD kahvit")
	await _kuva("d2_nuotio")
	_kamera_pois(dcam)
	# --- e: iltakahvit Santulle --------------------------------------------------------------------------------------
	main._enter_mokki("ovi")
	await _odota(0.6)
	var wi = main.mokki_int.walker
	wi.position = MokkiInterior.SPOTS.kahvi[0] + Vector3(0, 0, 0.7)
	await _odota(0.5)
	main._on_mokki_acted("kahvi")
	_ok("arki_kahvi" in main.tilat.firsts and main.hommat.progress.get("kahvi_keitetty", false), "e: iltakahvit keitetty")
	await _odota(0.4)
	await _kuva("e0_keitin")
	main._on_mokki_exited()
	await _odota(0.6)
	_ok(main._carry == "kahvi", "e: kuppi kädessä ulos tullessa (%s)" % main._carry)
	var sl: Vector3 = Mokki.SANTTU_LOCAL
	_pos(sl + Vector3(1.0, 0, 2.2), sl)
	await _odota(1.0)
	mk = a.merkit()
	_ok(mk.any(func(x: Array) -> bool: return _xz(x[0], m.santtu.position) < 0.2), "e: kuppi kädessä: merkki Santun kohdalla")
	# Kamera sivulta (mökin puolelta): pelaajan oikea käsi kuppeineen ja kannolla istuva Santtu.
	var ecam := _kamera(sl + Vector3(3.8, 1.6, -0.4), sl + Vector3(0.5, 0.9, 1.1), 50.0)
	await _odota(0.3)
	await _kuva("e1_kuppi")
	# Kuppi lähikuvaan (pieni esine: 8 cm).
	var kuppi: Node3D = main.walker_out._held
	_ok(kuppi != null and kuppi.is_visible_in_tree(), "e: kuppi pelaajan kädessä näkyvissä")
	if kuppi != null:
		var kp: Vector3 = kuppi.global_position
		var lcam := Camera3D.new()
		main.add_child(lcam)
		lcam.fov = 40.0
		var kam_suunta: Vector3 = (ecam.global_position - kp)
		kam_suunta.y = 0.0
		lcam.look_at_from_position(kp + kam_suunta.normalized() * 0.9 + Vector3(0, 0.25, 0), kp, Vector3.UP)
		lcam.current = true
		print("AK e: kuppi %s, käsi %s" % [kp, main.walker_out.global_position])
		await _odota(0.2)
		await _kuva("e1z_kuppi_lahelta")
		lcam.queue_free()
		ecam.current = true
	main._talk_open("santtu", m.santtu)
	await _odota(0.4)
	ids = main._talk_options("santtu").map(func(o: Dictionary) -> String: return o.id)
	_ok("kahvi" in ids, "e: valinta Anna kahvit %s" % [ids])
	main._talk_choose("kahvi")
	await _odota(0.6)
	_ok(q.lippu("ilta_kahvi") and main._carry == "" and main._talk_box._text.text.contains(ArkiRepliikit.KAHVI_KIITOS),
		"e2: kahvit annettu ('%s')" % main._talk_box._text.text.left(40))
	await _kuva("e2_kahvit")
	_kamera_pois(ecam)
	main._talk_box.close()
	# --- f: vieraan kannolla Santun kanssa ----------------------------------------------------------------------------
	t = 0.0
	while (a.ilta_rivit & 1) == 0 and t < 6.0:
		await _odota(0.1)
		t += 0.1
	_ok((a.ilta_rivit & 1) != 0 and m._bubble.text == ArkiRepliikit.ISTU, "f: Santtu kehottaa kannolle ('%s')" % m._bubble.text.left(30))
	_ok(not ArkiRepliikit.ISTU in main._msg.text, "f: kehotus kuplana, ei päällekkäistä ruutuviestiä")
	await _odota(2.5)
	var g := Mokki.GUEST_LOCAL
	_pos(g + Vector3(0, 0, -0.6), g)
	await _odota(0.4)
	main.beers = 0
	var near_k := func(l: Vector3, r: float) -> bool:
		var lp: Vector3 = m.to_local(main.player.global_position)
		return Vector2(lp.x - l.x, lp.z - l.z).length() < r
	a.kanto(true, near_k)
	await _odota(0.5)
	_ok(a.istuu and main.walker_out.seated, "f: istuu vieraan kannolla (Santun kalja)")
	t = 0.0
	while (a.ilta_rivit & 2) == 0 and t < 10.0:
		await _odota(0.2)
		t += 0.2
	_ok((a.ilta_rivit & 2) != 0 and m._bubble.text == ArkiRepliikit.LAPPU_JUTTU, "f: lappujuttu istuessa (%.1f s)" % t)
	t = 0.0
	while m._bubble.text != "" and t < 8.0:  # kuva ilman 4-rivistä kuplaa: kaukokuvassa se peittäisi istujat
		await _odota(0.25)
		t += 0.25
	# Kamera nuotion takaa viistosti kannoille: molemmat istujat ja tuli kuvassa, savu istujien sivussa.
	var mid: Vector3 = (Mokki.SANTTU_LOCAL + Mokki.GUEST_LOCAL) * 0.5
	var cam := _kamera(Vector3(mid.x + 2.4, 1.8, nuo.z + 1.2), Vector3(mid.x, 1.3, mid.z + 1.6), 62.0)
	await _odota(0.3)
	await _kuva("f_kanto")
	_kamera_pois(cam)
	a.nouse()
	await _odota(0.5)
	# --- g: nukkumaan ----------------------------------------------------------------------------------------------
	main._update_hud()
	_ok(main._stats.text.begins_with("Tavoite: Mene nukkumaan (kerrossänky tuvassa)"), "g: HUD '%s'" % main._stats.text.left(50))
	var ovi: Vector3 = Mokki.DOOR_LOCAL
	_pos(ovi + Vector3(-1.5, 0, 6.0), ovi)
	await _odota(1.0)
	mk = a.merkit()
	_ok(mk.size() == 1 and _xz(mk[0][0], ovi) < 0.5, "g: merkki tuvan ovella")
	await _kuva("g_ovi")
	main._enter_mokki("ovi")
	await _odota(0.6)
	wi.position = MokkiInterior.SPOTS.sanky[0] + Vector3(-0.6, 0, 0)
	await _odota(1.0)
	_ok(main._hint.text.contains("Mene nukkumaan kerrossänkyyn"), "g2: sängyn vihje '%s'" % main._hint.text)
	await _kuva("g2_sanky")
	# --- h: yö ja heippalappu ----------------------------------------------------------------------------------------
	var day0: int = main.day
	main.mokki_int.slept.emit()  # kuten E sängyllä (mokki_interior.gd "sanky")
	await _odota(1.0)
	await _odota_ulkona(30.0)
	await _odota(1.6)
	var note_txt: Array = []
	for c in main._note._box.get_children():
		if c is Label:
			note_txt.append(c.text)
	print("AK h: lappu ", note_txt)
	_ok(q.lippu("yo_1") and not a.prologi() and main.day == day0 + 1, "h: ensimmäinen yö (yo_1, päivä %d)" % main.day)
	_ok(main._note.is_showing() and note_txt.size() > 3 and note_txt[0] == "Heippa!" and "Tänään aletaan rakentaan:" in note_txt,
		"h: heippalappu ruudulla")
	var koukut: Array = note_txt.filter(func(x: String) -> bool: return x.begins_with("– ") or x.begins_with("  – "))
	var jos := note_txt.find("Jos ehit:")
	_ok(jos >= 0 and note_txt.size() - jos - 3 <= 2, "h: 'Jos ehit' -rivejä enintään 2 (%s)" % [note_txt.slice(maxi(jos, 0))])
	_ok(main.hommat.active and main.hommat.tasks.size() == 2 and main.hommat.tasks[0] == "saunakorjaus",
		"h: ensimmäinen hommapäivä %s" % [main.hommat.tasks])
	_ok(a.santtu_poissa() and not m.santtu.visible, "h: Santtu Vaalassa")
	main._update_hud()
	var lappu_r: Rect2 = main._note._paper.get_global_rect()
	_ok(main._stats.position.x >= lappu_r.end.x and "Tavoite: Santun pihahommat 0 / 2" in main._stats.text,
		"h: HUD-rivit lapun oikealla (x %.0f, lappu päättyy %.0f): '%s'" % [main._stats.position.x, lappu_r.end.x,
		main._stats.text.replace("\n", " | ")])
	await _kuva("h_heippalappu")
	# --- i: klo 12 Santtu palaa -------------------------------------------------------------------------------------
	if main._note._tw != null:
		main._note._tw.kill()
	main._note._holder.modulate.a = 0.0
	var tie: Vector3 = Mokki.RIDE_LOCAL + Vector3(0, 0, 2.2)
	_pos(Vector3(-1.5, 0, -14.0), tie)
	await _odota(0.8)
	var hermo0: float = main.hommat.hermo
	await _odota(1.5)
	_ok(main.hommat.hermo == hermo0 and not m.santtu.visible, "i: poissa: hermot eivät nouse, Santtu piilossa")
	# Aamun viestit (heippalapun jälkeiset ideat, esim. "Viisi tähteä Santulta") näkyvät pelissä aamulla, kauan ennen
	# klo 12:ta: odotetaan ne loppuun ennen kellon siirtoa.
	t = 0.0
	while (not main._msg_queue.is_empty() or main._msg_time > 0.0 or not a.idea_jono.is_empty()) and t < 90.0:
		await _odota(0.5)
		t += 0.5
	print("AK i: aamun viestit ohi %.1f s" % t)
	main.clock_min = 12.0 * 60.0 - 0.3
	t = 0.0
	while not a.palannut and t < 5.0:
		await _odota(0.1)
		t += 0.1
	await _odota(2.2)
	var n3 := _santtu_nakyy()
	print("AK i: palannut %s, Santtu %s, näkyy %s, kupla '%s'" % [a.palannut, m.santtu.position, n3, m._bubble.text.left(30)])
	_ok(a.palannut and m.santtu.visible and m.santtu_out() and m._bubble.text == ArkiRepliikit.PALUU,
		"i: paluu klo 12, Santtu kävelee pihatieltä")
	_ok(n3[0] and n3[1], "i: palaava Santtu näkyy (kuvassa %s, esteetön %s)" % n3)
	_ok(not ArkiRepliikit.PALUU in main._msg.text and main._msg_time <= 0.0, "i: kupla näkyy, ei ruutuviestiä päälle ('%s')" %
		(main._msg.text.left(30) if main._msg_time > 0.0 else ""))
	await _kuva("i_paluu")
	main._update_hud()
	_ok("Santun pihahommat" in main._stats.text and not "hermot" in main._stats.text, "i: paluun jälkeen tavoite ilman hermoja ('%s')" % main._stats.text.replace("\n", " | "))
