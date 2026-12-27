extends Node
## Tallennuksen jatko (V-258): jatko on kuin tauolta. Ajo: aja.sh scene tallennus_jatko (kuvat <polku>_tallennus_jatko_*.png).
## Jokainen tapaus: tilanne valmiiksi, tallennus, kohtauksen uudelleenlataus (kuten "Jatka peliä") ja tarkistus: maailma, tila,
## paikka ja suunta, kamera, kello, tilanne, ei alkutekstiä ja hahmo liikkuu. Kirjattu paikka verrataan ennen tallennusta
## ohjattavan hahmon todelliseen paikkaan, ja kamera sotketaan ennen uudelleenlatausta (CamCtl säilyy sen yli), joten jatkon
## tarkistus ei ole pelkkä kirjauksen kierros. Lisäksi: Vaalan ratsia ja tutka säilyvät, Siitarin kävelijän kassi, välianimaation
## done-kutsun tallennus osoittaa perille (retken paluukyyti), ei-vapaana tehty tallennus uusitaan ensimmäisellä vapaalla
## ruudulla, Kajaanin jatkon jälkeen paluujuna Vaalaan, herätyksen paikka levyllä heti seuraavalla ruudulla (herays) ja
## kämpän soiva puhelin soi jatkossa uudelleen. Vaiheet kulkevat uudelleenlatauksen yli main.gd:n
## staattisessa testi_jatko-sanakirjassa; main.gd:n testihaara ajaa run():n jokaisen käynnistyksen lopussa. Lopuksi alkuperäinen
## testitallennus ja tallennuspaikka 5 palautetaan. Kämpän tapaukset tarvitsevat scripts/kamppa_interior.gd:n (muuten
## "ei tarkistettu"). Retken tallennus muutetaan vanhan kartan paikkoihin (_vanha_kartta; TJ_VANHA_KARTTA=1: kaikki). Ajo kestää uudelleenlatausten takia: GODOT_AIKARAJA=2400. TJ_KOPIO=<kansio>: jokaisen tapauksen
## tallennus kopioidaan kansioon (<tapaus>.cfg), esim. ennakkovalikon mittaukseen (tools/testit/ennakkovalikko.gd).

const Mokki := preload("res://scripts/mokki.gd")
const PAIKKA := 5  # tallennuspaikka, jolla lataus testataan (menu.gd slot_path)
const VARMUUS := "user://tallennus_jatko_varmuus.bin"  # alkuperäiset tiedostot ajon ajan
const TAPAUKSET := ["piha_jalan", "piha_mopo", "mokki_sisa", "valianimaatio", "retki", "vaala_jalan", "vaala_mopo", "siitari",
	"kajaani_ulko", "kajaani_sisa", "taneli", "herays", "vanha", "paikka5", "kamppa_sisa", "kamppa_koti", "aamu", "aamu_kajaani", "kaisua_kone",
	"taneli_taksi"]

var main
var S  # main.gd-skripti: staattiset muuttujat (testi_jatko, skip_menu) säilyvät uudelleenlatauksen yli
var tj: Dictionary


func _vika(t: String) -> void:
	tj["vikoja"] = int(tj.get("vikoja", 0)) + 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("TJ OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_tallennus_jatko_" + suffix + ".png")
	return "user://tallennus_jatko_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _fysiikka(n := 10) -> void:
	for i in n:
		await get_tree().physics_frame


func _snap(suffix: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, _path(suffix))
	print("kuva ", suffix)


func _paikka5() -> String:
	return "user://tallennus_%d.cfg" % PAIKKA


func _lue(polku: String) -> Array:
	if not FileAccess.file_exists(polku):
		return [false, PackedByteArray()]
	return [true, FileAccess.get_file_as_bytes(polku)]


func _kirjoita(polku: String, tila: Array) -> void:
	if tila[0]:
		var f := FileAccess.open(polku, FileAccess.WRITE)
		f.store_buffer(tila[1])
		f.close()
	elif FileAccess.file_exists(polku):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(polku))


## Painaa toimintoa hetken (kävely tai kaasu) ja päästää irti.
func _kavele(action: String, s: float) -> void:
	Input.action_press(action)
	await _fysiikka(maxi(1, roundi(s * 60.0)))
	Input.action_release(action)
	await _fysiikka(4)


func _yaw_ero(a: float, b: float) -> float:
	return absf(wrapf(a - b, -PI, PI))


## Levyllä olevan tallennuksen paikka ([paikka] tiedot, main.gd _jatko_tallenna).
func _tallennettu_paikka() -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(main.SAVE_PATH) != OK:
		return {}
	var p = cfg.get_value("paikka", "tiedot", {})
	return p if p is Dictionary else {}


## Ajettavat tapaukset: kaikki, tai ympäristömuuttujan TJ_TAPAUKSET pilkuin erotetut (vianetsintään, esim.
## "vaala_jalan,vaala_mopo,siitari,kajaani_ulko,kajaani_sisa": Vaalan tapaukset alkavat _test_mopo-kutsulla).
func _tapaukset() -> Array:
	var v := OS.get_environment("TJ_TAPAUKSET").strip_edges()
	if v == "":
		return TAPAUKSET.duplicate()
	var out := []
	for n in v.split(",", false):
		if n.strip_edges() in TAPAUKSET:
			out.append(n.strip_edges())
	return out


func run() -> bool:
	S = main.get_script()
	tj = S.testi_jatko
	CamCtl.hiiri_ohi = true
	if not tj.has("vaihe"):
		tj.lista = _tapaukset()
		await _alusta()
		tj.vaihe = 0
	else:
		print("TJ --- tarkistus: %s" % tj.lista[tj.vaihe])
		await _tarkista(tj.lista[tj.vaihe])
		tj.vaihe += 1
	while tj.vaihe < tj.lista.size():
		print("TJ --- valmistelu: %s" % tj.lista[tj.vaihe])
		if await _valmistele(tj.lista[tj.vaihe]):
			return true  # uudelleenlataus pyydetty: seuraava vaihe uudessa kohtauksessa
		tj.vaihe += 1  # tapaus ohitettiin
	_lopeta()
	return false


## Tapauksen valmistelu: true = tallennettu ja uudelleenlataus pyydetty, false = ohitettu.
func _valmistele(nimi: String) -> bool:
	match nimi:
		"piha_jalan":
			return await _valmistele_piha_jalan()
		"piha_mopo":
			return await _valmistele_piha_mopo()
		"mokki_sisa":
			return await _valmistele_mokki_sisa()
		"valianimaatio":
			return await _valmistele_valianimaatio()
		"retki":
			return await _valmistele_retki()
		"vaala_jalan":
			return await _valmistele_vaala_jalan()
		"vaala_mopo":
			return await _valmistele_vaala_mopo()
		"siitari":
			return await _valmistele_siitari()
		"kajaani_ulko":
			return await _valmistele_kajaani_ulko()
		"kajaani_sisa":
			return await _valmistele_kajaani_sisa()
		"taneli":
			return await _valmistele_taneli()
		"herays":
			return await _valmistele_herays()
		"vanha":
			return await _valmistele_vanha()
		"paikka5":
			return await _valmistele_paikka5()
		"kamppa_sisa":
			return await _valmistele_kamppa_sisa()
		"kamppa_koti":
			return await _valmistele_kamppa_koti()
		"aamu":
			return await _valmistele_aamu()
		"aamu_kajaani":
			return await _valmistele_aamu(true)
		"kaisua_kone":
			return await _valmistele_kaisua_kone()
		"taneli_taksi":
			return await _valmistele_taneli_taksi()
	return false


func _tarkista(nimi: String) -> void:
	match nimi:
		"piha_jalan":
			await _tarkista_piha_jalan()
		"piha_mopo":
			await _tarkista_piha_mopo()
		"mokki_sisa":
			await _tarkista_mokki_sisa()
		"valianimaatio":
			await _tarkista_valianimaatio()
		"retki":
			await _tarkista_retki()
		"vaala_jalan":
			await _tarkista_vaala_jalan()
		"vaala_mopo":
			await _tarkista_vaala_mopo()
		"siitari":
			await _tarkista_siitari()
		"kajaani_ulko":
			await _tarkista_kajaani_ulko()
		"kajaani_sisa":
			await _tarkista_kajaani_sisa()
		"taneli":
			await _tarkista_taneli()
		"herays":
			await _tarkista_herays()
		"vanha":
			await _tarkista_vanha()
		"paikka5":
			await _tarkista_paikka5()
		"kamppa_sisa":
			await _tarkista_kamppa_sisa()
		"kamppa_koti":
			await _tarkista_kamppa_koti()
		"aamu", "aamu_kajaani":
			await _tarkista_aamu(nimi)
		"kaisua_kone":
			await _tarkista_kaisua_kone()
		"taneli_taksi":
			await _tarkista_taneli_taksi()


## Ensimmäinen käynnistys: alkuperäiset tiedostot talteen ja peli mökin pihaan kuten jatkossa.
func _alusta() -> void:
	# Varmuuskopio levylle: jos edellinen ajo katkesi kesken (aikaraja, kaatuminen), alkuperäiset palautetaan siitä ensin.
	if FileAccess.file_exists(VARMUUS):
		var vf := FileAccess.open(VARMUUS, FileAccess.READ)
		var vanha: Dictionary = vf.get_var()
		vf.close()
		_kirjoita(main.SAVE_PATH, vanha.tallennus)
		_kirjoita(_paikka5(), vanha.paikka5)
		print("TJ edellinen ajo katkesi: alkuperäinen tallennus palautettu varmuuskopiosta")
	tj.tallennus = _lue(main.SAVE_PATH)
	tj.paikka5 = _lue(_paikka5())
	var f := FileAccess.open(VARMUUS, FileAccess.WRITE)
	f.store_var({"tallennus": tj.tallennus, "paikka5": tj.paikka5})
	f.close()
	tj.vikoja = 0
	main.rikos_osa("kamppa").load_from(ConfigFile.new())  # ei kämppäkotia jaetusta testitallennuksesta
	main._santtu_lava_day = -1
	main._resume_at_mokki()
	await _frames(10)
	main.clock_min = 11.0 * 60.0  # päivä: ei yön tapahtumia eikä aukioloaikoja
	main.money = maxf(main.money, 200.0)
	main.hommat.hermo = 0.0  # Santun hermot eivät pala kesken testin


## Tallennus ja uudelleenlataus kuten "Jatka peliä": paikka kirjataan ensin (vapaa hetki), tilanne ja kello tallennushetkeltä.
## vaiheittain: käynnistyksen lataustapa kuten pelin oma käynnistys (_process pois palautuksen ajan; Vaala ja Kajaani
## rakennetaan pääsäikeessä, V-267).
func _tallenna_ja_lataa(kirjaa := true, vaiheittain := false) -> bool:
	if kirjaa:
		await _frames(2)
		main._jatko_kirjaa()
		_ok(not main._jatko.is_empty(), "%s: paikka kirjattu (tila %s)" % [tj.lista[tj.vaihe], main.state])
		_tarkista_kirjattu(tj.lista[tj.vaihe])
	tj.odotus["paikka"] = main._jatko.duplicate(true)
	tj.odotus["kello"] = main.clock_min
	tj.odotus["rahat"] = main.money
	main._save_game()
	if tj.lista[tj.vaihe] == "retki" or OS.get_environment("TJ_VANHA_KARTTA") == "1":
		_vanha_kartta()
	_kopio(tj.lista[tj.vaihe])
	_lataa_uudelleen(vaiheittain)
	return true


## Tallennus sellaiseksi kuin ennen karttojen siirtoa (#432): Vaalan ja mökin paikat kehyksessä VAALA_POS_VANHA, ei kartta_pos-tietoa.
## Jatkon tarkistukset ovat samat, joten latauksen muunnoksen (main.gd _jatko_piste) pitää viedä hahmo oikeaan kohtaan.
func _vanha_kartta() -> void:
	var cfg := ConfigFile.new()
	cfg.load(main.SAVE_PATH)
	var p: Dictionary = cfg.get_value("paikka", "tiedot", {})
	var kehys: Vector3 = p.kartta_pos
	p.erase("kartta_pos")
	for k in ["pos", "retki_from"]:
		if p.get(k) is Vector3:
			p[k] += main.VAALA_POS_VANHA - kehys
	cfg.set_value("paikka", "tiedot", p)
	cfg.save(main.SAVE_PATH)
	print("TJ %s: tallennus muutettu vanhan kartan paikkoihin, pos %s" % [tj.lista[tj.vaihe], p.get("pos")])


## TJ_KOPIO=<kansio>: tapauksen tallennus talteen (<tapaus>.cfg), esim. ennakkovalikon mittaukseen.
func _kopio(nimi: String) -> void:
	var kansio := OS.get_environment("TJ_KOPIO").strip_edges()
	if kansio != "":
		DirAccess.make_dir_recursive_absolute(kansio)
		DirAccess.copy_absolute(ProjectSettings.globalize_path(main.SAVE_PATH), kansio.path_join(nimi + ".cfg"))


## sotke: kamera (CamCtl, autoload, säilyy uudelleenlatauksen yli) toiseen asentoon, jotta jatkon kamera tulee tallennuksesta
## (_tarkista_kamera). Ei kotiin jatkaville (ei paikkaa eikä kameraa tallennuksessa). Odottava uusintatallennus pois
## (main.gd _tallenna_vapaana): testi on jo kirjoittanut tiedoston, jolla jatketaan.
func _lataa_uudelleen(vaiheittain := false, sotke := true) -> void:
	main._tallenna_vapaana = false
	if sotke:
		_sotke_kamera()
	tj.jatka = true
	tj.vaiheittain = vaiheittain
	S.skip_menu = true
	get_tree().paused = false
	get_tree().reload_current_scene()


func _sotke_kamera() -> void:
	CamCtl.fps = not CamCtl.fps
	CamCtl.yaw = wrapf(CamCtl.yaw + 1.7, -PI, PI)
	CamCtl.pitch = 0.35


## Kirjattu paikka (main._jatko) vastaa ohjattavan hahmon todellista tilaa, paikkaa, suuntaa ja kameraa ennen tallennusta:
## jatkon tarkistus vertaa tähän kirjaukseen, joten tämä sitoo sen pelin todelliseen tilaan.
func _tarkista_kirjattu(nimi: String) -> void:
	var p: Dictionary = main._jatko
	_ok(str(p.get("tila", "")) == main.state, "%s (kirjattu): tila %s (%s)" % [nimi, p.get("tila", ""), main.state])
	var w: Node3D = main._kamera_hahmo()
	if main.state == "ulkona" and not p.has("sisa_pos") and w != null:
		_ok(bool(p.get("jalan", true)) == (w == main.walker_out), "%s (kirjattu): jalan %s" % [nimi, p.get("jalan", true)])
	var kam = p.get("kamera", [])
	_ok(kam is Array and kam.size() == 3 and bool(kam[0]) == CamCtl.fps and is_equal_approx(float(kam[1]), CamCtl.yaw)
		and is_equal_approx(float(kam[2]), CamCtl.pitch), "%s (kirjattu): kamera %s" % [nimi, kam])
	_tarkista_paikka(nimi + " (kirjattu)", p)


## Kamera kuten tallennettaessa (CamCtl: FPS, kierto ja kallistus). Sisätiloissa kamera palaa itsestään taakse
## (cam_ctl.gd update_camera, hiiri ei kierrä sisällä), joten niissä vain FPS.
func _tarkista_kamera(nimi: String, p: Dictionary) -> void:
	var kam = p.get("kamera", [])
	if not (kam is Array and kam.size() == 3):
		_vika("%s: kamera puuttuu tallennuksesta" % nimi)
		return
	_ok(CamCtl.fps == bool(kam[0]), "%s: kamera FPS %s (%s)" % [nimi, kam[0], CamCtl.fps])
	var sisalla: bool = main.state in main.VAPAAT_SISATILAT and main.state != "in_kajaani"  # kuten main.gd _process
	_ok(CamCtl.indoors == sisalla, "%s: kameran sisätila %s (tila %s)" % [nimi, CamCtl.indoors, main.state])
	if sisalla:
		return
	if not CamCtl._looking():
		print("TJ ei tarkistettu: %s kameran kierto (hiiri ei kierrä kameraa: asetus mouse_look pois)" % nimi)
		return
	_ok(_yaw_ero(CamCtl.yaw, float(kam[1])) < 0.02 and absf(CamCtl.pitch - float(kam[2])) < 0.02,
		"%s: kameran kierto %.2f ja kallistus %.2f (tallennettu %.2f, %.2f)" % [nimi, CamCtl.yaw, CamCtl.pitch, kam[1], kam[2]])


## Yhteiset tarkistukset jatkon jälkeen: paikka tallennuksen mukaan, kello, ei alkutekstiä, kuva ja liike.
func _tarkista_yhteiset(nimi: String, tulos := "paikka", liike := true) -> void:
	var p: Dictionary = tj.odotus.get("paikka", {})
	_ok(main._jatko_tulos == tulos, "%s: jatko %s (%s)" % [nimi, tulos, main._jatko_tulos])
	_ok(not main._alku_mokki and main._msg.text != main.ALKU_TEKSTI, "%s: ei alkutekstiä" % nimi)
	var ero := absf(main.clock_min - float(tj.odotus.kello))
	_ok(ero < 3.0, "%s: kello tallennuksen mukaan (ero %.1f min)" % [nimi, ero])
	if tulos == "paikka":
		_ok(main.state == str(p.get("tila", "")), "%s: tila %s (%s)" % [nimi, p.get("tila", ""), main.state])
		_tarkista_paikka(nimi, p)
		_tarkista_kamera(nimi, p)
	await _frames(20)
	await _snap(nimi)
	if liike:
		await _liikkuu(nimi)


## Ohjattava hahmo on tallennetussa kohdassa ja suunnassa (sisätilan, Kajaanin tai mopomatkan kehyksessä).
func _tarkista_paikka(nimi: String, p: Dictionary) -> void:
	var w: Node3D = main._kamera_hahmo()
	if w == null:
		_vika("%s: ei ohjattavaa hahmoa" % nimi)
		return
	var at := Vector3.INF
	var yaw := 0.0
	var nyt: Vector3
	var nyt_yaw: float
	if p.has("sisa_pos"):
		at = p.sisa_pos
		yaw = float(p.get("sisa_yaw", 0.0))
		nyt = w.position
		nyt_yaw = w.rotation.y
	elif str(p.get("maailma", "")) == "kajaani":
		if bool(p.get("kaj_ajaa", false)):
			at = p.kaj_mopo[0]
			yaw = float(p.kaj_mopo[1])
		else:
			at = p.kaj_pos
			yaw = float(p.get("kaj_yaw", 0.0))
		nyt = w.position
		nyt_yaw = w.rotation.y
	elif not bool(p.get("jalan", true)):
		at = main.mopo_trip.to_global(p.mopo.pos)
		yaw = float(p.mopo.yaw)
		nyt = w.global_position
		nyt_yaw = w.rotation.y
	else:
		at = p.pos
		yaw = float(p.get("yaw", 0.0))
		nyt = w.global_position
		nyt_yaw = w.rotation.y
	var d := Vector2(nyt.x - at.x, nyt.z - at.z).length()
	_ok(d < 0.3 and absf(nyt.y - at.y) < 1.0, "%s: paikka (ero %.2f m, korkeus %.2f m)" % [nimi, d, nyt.y - at.y])
	_ok(_yaw_ero(nyt_yaw, yaw) < 0.05, "%s: suunta (ero %.3f rad)" % [nimi, _yaw_ero(nyt_yaw, yaw)])


## Hahmo liikkuu jatkon jälkeen (ohjaus ja kamera kunnossa): eteen, taakse tai sivulle vähintään 0,3 m.
func _liikkuu(nimi: String) -> void:
	var w: Node3D = main._kamera_hahmo()
	if w == null:
		_vika("%s: ei ohjattavaa hahmoa liikkeeseen" % nimi)
		return
	var mopo: bool = w == main.mopo_trip.mopo or (main.kajaani != null and w == main.kajaani.mopo)
	var paras := 0.0
	for a in ["forward", "back", "left"]:
		var alku := w.global_position
		await _kavele(a, 1.2 if mopo else 0.6)
		if mopo:
			Input.action_press("brake")
			await _fysiikka(40)
			Input.action_release("brake")
		var nyt: Node3D = main._kamera_hahmo()
		paras = maxf(paras, Vector2(nyt.global_position.x - alku.x, nyt.global_position.z - alku.z).length())
		if paras > 0.3:
			break
	_ok(paras > 0.3, "%s: hahmo liikkuu (%.2f m)" % [nimi, paras])


# --- Tapaukset ---------------------------------------------------------------------------------------------------

## Mökin piha jalan ja tilanne: kannettava, nuotio, makkara, humala, saalis, savustin, sauna, palju, tiskit, takka, PA ja
## rikososien päivän tila. Kävelijä nuotion lähellä kasvot sitä kohti, jotta palava nuotio näkyy kuvassa.
func _valmistele_piha_jalan() -> bool:
	var nuotio: Vector3 = main.mokki.gpos(Mokki.NUOTIO_LOCAL)
	main._place_on_foot(main.mokki.gpos(Mokki.NUOTIO_LOCAL + Vector3(3.3, 0.3, -3.6)))
	var suunta: Vector3 = nuotio - main.walker_out.global_position
	main.walker_out.rotation.y = atan2(-suunta.x, -suunta.z) - 0.5  # käännös oikealle: nuotio kuvan vasemmalle, ei hahmon taakse
	CamCtl.yaw = 0.0
	CamCtl.pitch = 0.0
	main.walker_out.activate_camera()
	await _fysiikka(20)
	main._set_carry("halot")
	main.mokki.nuotio_aika = 420.0
	main.mokki._nuotio_paivita()
	main.sausage_done = true
	# Humala tasan 0,35 (jaetun testitallennuksen humala vaihtelee): huippu 0,5 jää voimaan, koska humala on sen alla
	# (main.gd nostaa huipun humalan tasolle, jos humala on yli).
	main.tilat.yli = 0.0
	main.tilat.values["humala"] = 0.35
	main._humala_peak = 0.5
	main._night_coffee = 2
	main.saalis = [{"type": "kala", "nom": "Ahven"}, {"type": "kala", "nom": "Hauki"}]
	main.smoker_load = [{"type": "kala", "nom": "Muikku"}]
	main.smoker_temp = 85.0
	main.smoker_fuel = 0.35  # tavoitelämpö 18 + 200 * 0,35 = 88 °C (main.gd _smoker_tick)
	main.smoker_progress = 0.3
	main.mokki.sauna_fire_on = true
	main.mokki.sauna_fuel = 30.0
	main.mokki.sauna_heat = 0.4  # 0..1 (mokki.gd _sauna_tick)
	main.mokki.palju_level = 0.6
	main.mokki.set_hose(true)
	main.mokki_int.set_dishes(3)
	main.mokki_int.takka_on = true
	main.mokki_int._takka_fire.visible = true
	main.mokki_int.set_pa(true, 0.5)
	main.rikos_osa("kamppa").nojatuoli_day = main.day
	main.rikos_osa("helena").vierailu_day = main.day
	await _frames(5)
	tj.odotus = {"humala": main.tilat.value("humala"), "sauna_heat": main.mokki.sauna_heat, "smoker_temp": main.smoker_temp}
	return await _tallenna_ja_lataa()


func _tarkista_piha_jalan() -> void:
	var nimi := "piha_jalan"
	_ok(main._carry == "halot", "%s: halot kannossa (%s)" % [nimi, main._carry])
	_ok(main.mokki.nuotio_aika > 380.0 and main.mokki.nuotio_aika <= 420.0, "%s: nuotio palaa (%.0f s)" % [nimi, main.mokki.nuotio_aika])
	_ok(main.sausage_done, "%s: makkara valmis" % nimi)
	_ok(absf(main.tilat.value("humala") - float(tj.odotus.humala)) < 0.05 and is_equal_approx(main._humala_peak, 0.5),
		"%s: humala %.2f ja huippu %.2f" % [nimi, main.tilat.value("humala"), main._humala_peak])
	_ok(main._night_coffee == 2, "%s: yön kahvit (%d)" % [nimi, main._night_coffee])
	_ok(main.saalis.size() == 2 and str(main.saalis[1].get("nom", "")) == "Hauki", "%s: saalis (%d)" % [nimi, main.saalis.size()])
	_ok(main.smoker_load.size() == 1 and absf(main.smoker_temp - float(tj.odotus.smoker_temp)) < 25.0 and main.smoker_fuel > 0.2
		and absf(main.smoker_progress - 0.3) < 0.1,
		"%s: savustin (lämpö %.0f, puut %.2f, valmis %.2f)" % [nimi, main.smoker_temp, main.smoker_fuel, main.smoker_progress])
	_ok(main.mokki.sauna_fire_on and absf(main.mokki.sauna_heat - float(tj.odotus.sauna_heat)) < 0.15,
		"%s: saunan tuli ja lämpö (%.2f)" % [nimi, main.mokki.sauna_heat])
	_ok(absf(main.mokki.palju_level - 0.6) < 0.1 and main.mokki._hose.visible, "%s: palju %.2f ja letku" % [nimi, main.mokki.palju_level])
	_ok(main.mokki_int.dishes == 3, "%s: tiskit (%d)" % [nimi, main.mokki_int.dishes])
	_ok(main.mokki_int.takka_on and main.mokki_int._takka_fire.visible and main.mokki_int.pa_on,
		"%s: takka palaa ja PA päällä (taso %.2f)" % [nimi, main._pa_taso()])
	_ok(main.rikos_osa("kamppa").nojatuoli_day == main.day and main.rikos_osa("helena").vierailu_day == main.day,
		"%s: rikososien päivän tila (nojatuoli, Helenan vierailu)" % nimi)
	_ok(main.mokki._nuotio_fire.visible, "%s: nuotion liekit näkyvät" % nimi)
	await _tarkista_yhteiset(nimi)
	# Seuraaviin tapauksiin ilman tupa-ääniä: PA ja takka pois.
	main.mokki_int.set_pa(false)
	main.mokki.set_pa_level(0.0)


## Mopon selässä pihalla, Santtu kyydissä (mökin kävelyalue, ei Vaalan tilaa).
func _valmistele_piha_mopo() -> bool:
	main._set_carry("")
	main._santtu_lava_day = main.day
	main._mopo_board()
	await _fysiikka(15)
	main.mopo_trip.mopo.rotation.y += 0.6
	await _fysiikka(15)
	tj.odotus = {}
	_ok(main.player == main.mopo_trip.mopo and main._santtu_riding, "piha_mopo: selässä, Santtu kyydissä")
	return await _tallenna_ja_lataa()


func _tarkista_piha_mopo() -> void:
	var nimi := "piha_mopo"
	_ok(main.player == main.mopo_trip.mopo and main.mopo_trip.mopo.visible and not main._in_vaala,
		"%s: mopon selässä pihalla (Vaalan tila %s)" % [nimi, main._in_vaala])
	var piilossa := true
	for nd in main.mokki.santtu_nodes():
		if nd != null and nd.visible:
			piilossa = false
	_ok(main._santtu_riding and piilossa, "%s: Santtu kyydissä (pihan Santtu piilossa %s)" % [nimi, piilossa])
	await _tarkista_yhteiset(nimi)


## Mökin tupa: sisään kuistilta, kävelijä tuvassa.
func _valmistele_mokki_sisa() -> bool:
	main._santtu_lava_day = -1
	main._santtu_home()
	if main.player == main.mopo_trip.mopo:
		main._mopo_dismount()
	await _fysiikka(10)
	main._place_on_foot(main.mokki.porch_pos(0.9))
	await _fysiikka(5)
	main._enter_mokki("ovi")
	await _frames(10)
	await _kavele("forward", 0.5)
	main.mokki_int.walker.rotation.y = 2.0
	await _fysiikka(5)
	tj.odotus = {}
	return await _tallenna_ja_lataa()


func _tarkista_mokki_sisa() -> void:
	_ok(main.mokki_int.active, "mokki_sisa: tupa auki")
	await _tarkista_yhteiset("mokki_sisa")
	main._on_mokki_exited()
	await _frames(10)
	_ok(main.state == "ulkona" and main.walker_out.controls_enabled, "mokki_sisa: ulos kuistille (%s)" % main.state)


## Välianimaatio kesken (taksi retkelle): jatko viimeisestä vapaasta hetkestä ennen kyytiä, maksu hyvitetään
## (main.gd _matka_kesken).
func _valmistele_valianimaatio() -> bool:
	main.money = maxf(main.money, 200.0)
	await _fysiikka(10)
	await _frames(2)
	main._jatko_kirjaa()
	var vapaa: Dictionary = main._jatko.duplicate(true)
	# V-258 (2): minipelin aikana tehty tallennus kirjoittaa minipelin alussa asetetut päivän rajat ja maksetun hinnan
	# viimeisimmän vapaan hetken arvoina (main.gd _minipeli_kesken); muistissa ne pysyvät. Synkroninen: tila käsin.
	var r_amm: int = main._ammunta_day
	var r_manta: int = main._megamanta_day
	var m_vapaa: float = main.money
	var h_manta: float = float(main.MANTA_MENU.mega[1])
	var st0: String = main.state
	main._ammunta_day = main.day
	main._megamanta_day = main.day
	main.money -= h_manta
	main.state = "minigame"
	main._save_game()
	var mc := ConfigFile.new()
	mc.load(main.SAVE_PATH)
	var t_amm := int(mc.get_value("paivarajat", "ammunta", -99))
	var t_manta := int((mc.get_value("kajaani", "megamanta", {}) as Dictionary).get("paiva", -99))
	var t_raha := float(mc.get_value("peli", "rahat", 0.0))
	var muisti_ok: bool = main._ammunta_day == main.day and main._megamanta_day == main.day and is_equal_approx(main.money, m_vapaa - h_manta)
	main.state = st0
	main._ammunta_day = r_amm
	main._megamanta_day = r_manta
	main.money = m_vapaa
	_ok(t_amm == r_amm and t_manta == r_manta and is_equal_approx(t_raha, m_vapaa) and muisti_ok,
		"valianimaatio: minipeli kesken -> tallennuksessa vapaan hetken rajat (ammunta %d/%d, manta %d/%d) ja rahat %.2f/%.2f, muisti %s (V-258 2)" % [
		t_amm, r_amm, t_manta, r_manta, t_raha, m_vapaa, muisti_ok])
	# V-258 (8): aiemman Tanelin taksin hinta ei hyvity, jos välianimaatiossa maksetaan muuta saman verran. Synkroninen
	# tarkistus ilman ruutuja (välianimaation lippu ja tila käsin, palautetaan heti).
	var tf0: float = main._taneli_fare
	var hinta := 37.13
	main._taneli_fare = hinta
	main.money -= hinta
	main.state = "cutscene"
	main.cutscene.busy = true
	var mk_muu: Dictionary = main._matka_kesken()
	main._taneli_menossa = true
	var mk_taksi: Dictionary = main._matka_kesken()
	main._taneli_menossa = false
	main.cutscene.busy = false
	main.state = "ulkona"
	main.money += hinta
	main._taneli_fare = tf0
	_ok(not mk_muu.has("hyvitys") and is_equal_approx(float(mk_taksi.get("hyvitys", 0.0)), hinta),
		"valianimaatio: Tanelin taksimaksu hyvitetään vain kyydin aikana (muu %s, kyyti %s) (V-258 8)" % [mk_muu, mk_taksi])
	var ennen: float = main.money
	main._taxi_retki("lampi")
	_ok(main.state == "cutscene" and main.cutscene.busy and main.money < ennen,
		"valianimaatio: taksi lähti ja maksettiin (%s, %.2f -> %.2f)" % [main.state, ennen, main.money])
	await get_tree().create_timer(1.0).timeout
	tj.odotus = {"paikka": main._jatko.duplicate(true), "kello": main.clock_min, "rahat": ennen}
	main._save_game()
	var kesken := FileAccess.get_file_as_bytes(main.SAVE_PATH)
	_ok(tj.odotus.paikka == vapaa, "valianimaatio: tallennettu paikka on kyytiä edeltävä vapaa hetki")
	# Kuten peli suljettaisiin kesken kyydin: välianimaatio ajetaan loppuun ennen uudelleenlatausta (sen korutiini ei saa
	# jäädä vanhaan kohtaukseen), sitten tiedosto takaisin kyydin aikaiseksi.
	var n := 0
	while (main.state == "cutscene" or main.cutscene.busy) and n < 3000:
		await _frames(1)
		n += 1
	await _frames(10)
	var f := FileAccess.open(main.SAVE_PATH, FileAccess.WRITE)
	f.store_buffer(kesken)
	f.close()
	_lataa_uudelleen()
	return true


func _tarkista_valianimaatio() -> void:
	_ok(main.state == "ulkona" and not main.cutscene.busy, "valianimaatio: ei välianimaatiota jatkossa (%s)" % main.state)
	_ok(is_equal_approx(main.money, float(tj.odotus.rahat)), "valianimaatio: kesken jääneen kyydin maksu hyvitetty (%.2f)" % main.money)
	await _tarkista_yhteiset("valianimaatio")


## Retki (taksilla Lammelle): jatko retken kohteesta, paluu lähtöpaikkaan toimii.
func _valmistele_retki() -> bool:
	main.money = maxf(main.money, 200.0)
	await _frames(2)
	main._jatko_kirjaa()
	tj.lahto = main.walker_out.global_position
	main._taxi_retki("lampi")
	var n := 0
	while main.state != "in_retki" and n < 3000:
		await _frames(1)
		n += 1
	await _frames(20)
	_ok(main.state == "in_retki", "retki: perillä (%s)" % main.state)
	await _kavele("forward", 0.5)
	main.retki_int.walker.rotation.y = -1.0
	await _fysiikka(5)
	tj.odotus = {"fare": main._retki_fare}
	return await _tallenna_ja_lataa()


func _tarkista_retki() -> void:
	var nimi := "retki"
	_ok(main._retki_id == "lampi" and main.retki_int != null, "%s: retken kohde (%s)" % [nimi, main._retki_id])
	_ok(main._retki_from.distance_to(tj.lahto) < 0.5 and is_equal_approx(main._retki_fare, float(tj.odotus.fare)),
		"%s: lähtöpaikka ja kyydin hinta" % nimi)
	await _tarkista_yhteiset(nimi)
	main._on_retki_exited()
	var n := 0
	while (main.state == "cutscene" or main.cutscene.busy) and n < 3000:
		await _frames(1)
		n += 1
	await _frames(10)
	_ok(main.state == "ulkona" and main.player == main.walker_out and main.walker_out.global_position.distance_to(tj.lahto) < 1.5,
		"%s: paluu lähtöpaikkaan (%s, %.1f m)" % [nimi, main.state, main.walker_out.global_position.distance_to(tj.lahto)])
	# Paluukyydin done-kutsu tallentaa (main.gd _retki_return): tallennuksen paikka on lähtöpaikka perillä, ei viimeisin vapaa
	# hetki retkellä (paikka, kello ja rahat samalta hetkeltä).
	var pk := _tallennettu_paikka()
	var pd: float = (pk.pos as Vector3).distance_to(main.walker_out.global_position) if pk.get("pos") is Vector3 else INF
	_ok(str(pk.get("tila", "")) == "ulkona" and str(pk.get("maailma", "")) == "mokki" and pd < 1.5,
		"%s: paluukyydin tallennus osoittaa lähtöpaikkaan (%s/%s, %.1f m)" % [nimi, pk.get("maailma", ""), pk.get("tila", ""), pd])


## Vaala jalan: mopo Siitarin ovella, kävelijä vieressä (Vaalan kartta).
func _valmistele_vaala_jalan() -> bool:
	main._test_mopo("vaala")
	await _fysiikka(20)
	main._mopo_dismount()
	await _fysiikka(10)
	main.walker_out.rotation.y = 0.9
	CamCtl.yaw = 0.6  # kamera sivulle ja alas: jatkon kamera tulee tallennuksesta (_tarkista_kamera)
	CamCtl.pitch = -0.25
	await _fysiikka(10)
	# Juoksukaljat kesken: kauppias odottaa 25 m päässä (pitkä etumatka, ettei tappelu ala testin aikana).
	main._chase_loot = {"kalja": true, "cart": [], "bag": {}}
	main._chase_viina = 1
	main._start_shop_chase(main.walker_out.global_position + Vector3(25.0, 0.0, 0.0))
	main._shop_chaser.delay = 300.0
	await _fysiikka(5)
	tj.odotus = {"mopo": main.mopo_trip.mopo.global_position, "kauppias": main._shop_chaser.global_position}
	return await _tallenna_ja_lataa()


func _tarkista_vaala_jalan() -> void:
	var nimi := "vaala_jalan"
	_ok(main._in_vaala and main.mopo_trip.alue == "vaala" and main._vaala_valmis() and main.mopo_trip.active,
		"%s: Vaalan tila ja kartta (%s)" % [nimi, main.mopo_trip.alue])
	_ok(main.mopo_trip.on_foot == main.walker_out and main.player == main.walker_out, "%s: jalan, mopo parkissa" % nimi)
	_ok(main.mopo_trip.mopo.global_position.distance_to(tj.odotus.mopo) < 0.3, "%s: mopo paikallaan" % nimi)
	var kp: Vector3 = tj.odotus.kauppias
	_ok(main._chasing() and Vector2(main._shop_chaser.global_position.x - kp.x, main._shop_chaser.global_position.z - kp.z).length() < 0.5
		and main._chase_viina == 1 and bool(main._chase_loot.get("kalja", false)) and main._shop_chaser.delay > 200.0,
		"%s: kauppias jatkaa perässä (juoksukaljat)" % nimi)
	await _tarkista_yhteiset(nimi)
	if is_instance_valid(main._shop_chaser):
		main._shop_chaser.queue_free()
	main._shop_chaser = null
	main._chase_loot = {}
	main._chase_viina = 0


## Vaala mopon selässä. Matkan ratsia ja tutka arvottu (pakotettu): jatko ei arvo niitä uudelleen (main.gd _jatko_poliisi).
## Ratsia vähintään 150 m mopon edessä tai takana, ettei se pysäytä liiketestiä.
func _valmistele_vaala_mopo() -> bool:
	main._mopo_remount()
	await _fysiikka(10)
	await _kavele("forward", 0.6)
	Input.action_press("brake")
	await _fysiikka(60)
	Input.action_release("brake")
	await _fysiikka(10)
	var mp: Vector3 = main.mopo_trip.mopo.position
	main.ratsia_force = true
	for i in 30:
		main._ratsia_roll()
		if main._ratsia != null and main._ratsia.stop_pos.distance_to(mp) > 150.0:
			break
	main.ratsia_force = false
	main.tutka_force = true
	main._tutka_roll()
	main.tutka_force = false
	var tie = main._ratsia.get_meta("tie", []) if main._ratsia != null else []
	_ok(tie is Array and tie.size() == 2 and main._tutka, "vaala_mopo: ratsia (%s) ja tutka arvottu" % [tie])
	tj.odotus = {"ratsia": tie, "ratsia_pysahdys": main._ratsia.stop_pos if main._ratsia != null else Vector3.INF}
	return await _tallenna_ja_lataa(true, true)  # käynnistyksen lataustapa (Vaala vaiheittain pääsäikeessä, V-267)


func _tarkista_vaala_mopo() -> void:
	var nimi := "vaala_mopo"
	# Käynnistyksen lataustapa: turnajaiskenttä haettiin latauksen aikana vaiheittain, ei ensimmäisessä tickissä (12 s jumi).
	var kt: Dictionary = main.rikos_osa("turnajaiset")._kentat.get("vaala", {})
	_ok(not kt.is_empty() and is_instance_valid(kt.root) and bool(kt.get("vaiheittain", false)) and bool(kt.loytyi),
		"%s: turnajaiskenttä rakennettu latauksen aikana (%s)" % [nimi, kt.get("c", "-")])
	_ok(main._in_vaala and main.player == main.mopo_trip.mopo and main.mopo_trip.on_foot == null and main.mopo_trip.active,
		"%s: mopon selässä Vaalassa" % nimi)
	_ok(main.mopo_trip.alue == "vaala", "%s: Vaalan kartta (%s)" % [nimi, main.mopo_trip.alue])
	var tie: Array = tj.odotus.ratsia
	var nyt = main._ratsia.get_meta("tie", []) if main._ratsia != null and is_instance_valid(main._ratsia) else []
	var pd: float = main._ratsia.stop_pos.distance_to(tj.odotus.ratsia_pysahdys) if not nyt.is_empty() else INF
	_ok(nyt is Array and nyt.size() == 2 and tie.size() == 2 and int(nyt[0]) == int(tie[0]) and pd < 0.1
		and main._ratsia_stage == "", "%s: ratsia samassa kohdassa (tie %s, %s; ero %.2f m)" % [nimi, nyt, tie, pd])
	var vl: Node3D = main.mopo_trip.vaala
	_ok(main._tutka and main._roivainen != null and main._roivainen.position.distance_to(vl.poliisi_roadside) < 0.1,
		"%s: tutka tien reunassa kuten tallennettaessa" % nimi)
	await _tarkista_yhteiset(nimi)
	# Seuraaviin tapauksiin ilman ratsiaa ja tutkaa (Siitariin ja Kajaaniin).
	if main._ratsia != null and is_instance_valid(main._ratsia):
		main._ratsia.queue_free()
	main._ratsia = null
	main._ratsia_stage = "done"
	main._tutka = false
	main._tutka_stage = "done"


## Vaalan sisätila: Siitari.
func _valmistele_siitari() -> bool:
	var mp: CharacterBody3D = main.mopo_trip.mopo
	mp.position = main.mopo_trip.vaala.siitari_park + Vector3(0, 0.5, 0)
	await _fysiikka(10)
	main.mopo_trip.stop()
	main._on_mopo_arrived()
	await _frames(20)
	await _kavele("forward", 0.5)
	main.siitari_int.walker.rotation.y = 1.0
	# Kaljat kassissa sisätilan kävelijällä (main.gd _set_beer_carry): kassi näkyy myös jatkossa (paikan "laukku").
	main.beers = maxi(main.beers, 2)
	main._set_beer_carry()
	await _fysiikka(5)
	tj.odotus = {"kaljat": main.beers}
	return await _tallenna_ja_lataa()


func _tarkista_siitari() -> void:
	var nimi := "siitari"
	_ok(main.beers == int(tj.odotus.kaljat) and main.siitari_int.walker._bag.visible,
		"%s: kaljat (%d) ja kassi Siitarin kävelijällä (%s)" % [nimi, main.beers, main.siitari_int.walker._bag.visible])
	await _tarkista_yhteiset(nimi)


## Kajaani kadulla (junalla perille, kävelijä Kajaanin kehyksessä). Junan saapumisen tallennus (_enter_kajaani) osoittaa
## Kajaaniin, ei Vaalan viimeisimpään vapaaseen hetkeen.
func _valmistele_kajaani_ulko() -> bool:
	main._on_siitari("lahde")
	await _frames(30)
	main._act_begin("cutscene")
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main._enter_kajaani()
	await _frames(20)
	var pk := _tallennettu_paikka()
	_ok(str(pk.get("maailma", "")) == "kajaani" and str(pk.get("tila", "")) == "in_kajaani",
		"kajaani_ulko: saapumisen tallennus osoittaa Kajaaniin (%s/%s)" % [pk.get("maailma", ""), pk.get("tila", "")])
	await _kavele("forward", 0.8)
	CamCtl.yaw = -0.5  # kamera sivulle ja alas: jatkon kamera tulee tallennuksesta (_tarkista_kamera)
	CamCtl.pitch = -0.3
	# Vaalan ratsia ja tutka (pakotettu): jatko palauttaa ne paluumatkalla, kun Vaala rakentuu (main.gd _jatko_poliisi).
	main.ratsia_force = true
	for i in 10:
		main._ratsia_roll()
		if main._ratsia != null:
			break
	main.ratsia_force = false
	main.tutka_force = true
	main._tutka_roll()
	main.tutka_force = false
	await _fysiikka(10)
	tj.odotus = {"mopo": main.mopo_trip.mopo.position,  # kartan kehyksessä: jatko alkaa Neittävän kehyksestä (mopo_trip.gd KEHYS)
		"ratsia": main._ratsia.get_meta("tie", []) if main._ratsia != null else [], "tutka": main._tutka}
	return await _tallenna_ja_lataa()


## Kajaanin jatkon jälkeen paluu junalla Vaalaan (main.gd _juna_vaalaan): Vaalan puoli oli tauolla (_jatko_vaala_tauolle) ja
## Vaalan kartta rakentuu vasta matkalla. Perillä jalan laiturilla, mopo aseman edessä, ohjaus toimii.
func _tarkista_kajaani_ulko() -> void:
	var nimi := "kajaani_ulko"
	_ok(main.kajaani != null and main.kajaani.active and main.kajaani.visible and not main.walker_out.controls_enabled,
		"%s: Kajaani auki, Vaalan kävelijä odottaa" % nimi)
	_ok(main._in_vaala and main.mopo_trip.mopo.position.distance_to(tj.odotus.mopo) < 0.5,
		"%s: Vaalan mopo jäi paikalleen (%.1f m)" % [nimi, main.mopo_trip.mopo.position.distance_to(tj.odotus.mopo)])
	await _tarkista_yhteiset(nimi)
	main._juna_vaalaan()
	var n := 0
	while (main.cutscene.busy or main.state != "ulkona") and n < 6000:
		await _frames(1)
		n += 1
	await _frames(30)
	var vl: Node3D = main.mopo_trip.vaala if main._vaala_valmis() else null
	_ok(main.state == "ulkona" and main._in_vaala and vl != null and main.mopo_trip.alue == "vaala",
		"%s: paluujuna Vaalaan (%s, kartta %s, %d ruutua)" % [nimi, main.state, main.mopo_trip.alue, n])
	if vl != null:
		var md: float = main.mopo_trip.mopo.position.distance_to(vl.station_door)
		_ok(main.player == main.walker_out and main.walker_out.controls_enabled and main.mopo_trip.mopo.visible and md < 3.0,
			"%s: Vaalan laiturilla jalan, mopo aseman edessä (%.1f m)" % [nimi, md])
		var tie: Array = tj.odotus.get("ratsia", [])
		var nyt = main._ratsia.get_meta("tie", []) if main._ratsia != null and is_instance_valid(main._ratsia) else []
		_ok(tie.size() == 2 and nyt is Array and nyt.size() == 2 and int(nyt[0]) == int(tie[0]) and main._tutka == bool(tj.odotus.tutka)
			and main._poliisi_odottaa.is_empty(), "%s: ratsia (%s) ja tutka (%s) kuten tallennettaessa, Vaala rakentui paluumatkalla"
			% [nimi, nyt, main._tutka])
	await _snap(nimi + "_vaalaan")
	await _liikkuu(nimi + " (Vaalassa)")
	if main._ratsia != null and is_instance_valid(main._ratsia):  # seuraaviin tapauksiin ilman ratsiaa ja tutkaa
		main._ratsia.queue_free()
	main._ratsia = null
	main._ratsia_stage = "done"
	main._tutka = false
	main._tutka_stage = "done"


## Kajaanin sisätila: kirjasto. Kajaaniin uudelleen junalla perille, jos edellinen tapaus palasi Vaalaan.
func _valmistele_kajaani_sisa() -> bool:
	if main.state != "in_kajaani":
		main._act_begin("cutscene")
		main._ensure_kajaani()
		main.kajaani.ensure_built()
		main._enter_kajaani()
		await _frames(20)
	main._enter_kirjasto()
	await _frames(20)
	await _kavele("forward", 0.5)
	await _fysiikka(5)
	tj.odotus = {}
	return await _tallenna_ja_lataa(true, true)  # käynnistyksen lataustapa (Kajaani pääsäikeessä, V-267)


func _tarkista_kajaani_sisa() -> void:
	await _tarkista_yhteiset("kajaani_sisa")
	main._on_kirjasto_exited("")
	await _frames(10)
	_ok(main.state == "in_kajaani" and main.kajaani.walker.visible, "kajaani_sisa: ulos kadulle (%s)" % main.state)


## Kajaanin kadulle kuten junalla perille, jos edellinen tapaus jäi muualle (taneli tai herays yksinään ajettuna).
func _kajaaniin() -> void:
	if main.state == "in_kajaani":
		return
	main._act_begin("cutscene")
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main._enter_kajaani()
	await _frames(20)


## Pitkä Taneli kadulta (V-258 5): jatko Tanelin sisältä, illan tilanne (_taneli) säilyy ja ovesta pääsee Linnankadulle.
func _valmistele_taneli() -> bool:
	await _kajaaniin()
	main._kajaani_baari()
	await _frames(20)
	await _kavele("forward", 0.5)
	main.taneli_int.walker.rotation.y = 0.8
	main._taneli["quiz"] = 2  # illan tilanne: visassa kaksi oikein
	await _fysiikka(5)
	tj.odotus = {}
	return await _tallenna_ja_lataa()


func _tarkista_taneli() -> void:
	var nimi := "taneli"
	_ok(main._taneli_kadulta and int(main._taneli.get("quiz", -1)) == 2,
		"%s: kadulta, illan tilanne säilyi (visa %s)" % [nimi, main._taneli.get("quiz", -1)])
	await _tarkista_yhteiset(nimi)
	main._on_taneli_exited()
	await _frames(10)
	_ok(main.state == "in_kajaani" and main.kajaani.walker.visible, "%s: ulos Linnankadulle (%s)" % [nimi, main.state])


## Herätys Valjuksesta (V-258 6): päivän vaihdon tallennus (_new_day) on ilman paikkaa, ja aamun paikka kirjataan
## ensimmäisellä vapaalla ruudulla (_jatko_kirjaa, _aamu_odottaa). Herätyksessä ei ole välianimaatiota (pelaaja hotellin
## ovelle samassa kutsussa), joten levyllä on Kajaanin paikka jo seuraavalla ruudulla, vaikka ikkunan sulkemisen tallennus
## (_notification) osuisi herätyksen ruudulle. Jatko pelin omasta aamun tallennuksesta: hotellin ovelta, ei kotoa.
func _valmistele_herays() -> bool:
	await _kajaaniin()
	main._enter_valjus()
	await _frames(10)
	main._valjus_key = true
	var d0: int = main.day
	main._on_valjus_acted("sanky")
	main._save_game()  # ikkunan sulkeminen herätyksen ruudulla (main.gd _notification)
	print("TJ herays: herätyksen ruudun tallennus, paikka '%s'" % _tallennettu_paikka().get("maailma", ""))
	var n := 0
	while str(_tallennettu_paikka().get("maailma", "")) != "kajaani" and n < 30:
		await _frames(1)
		n += 1
	var pk := _tallennettu_paikka()
	_ok(main.day == d0 + 1 and main.state == "in_kajaani", "herays: uusi päivä Kajaanissa (päivä %d, %s)" % [main.day, main.state])
	_ok(str(pk.get("tila", "")) == "in_kajaani" and n <= 3,
		"herays: aamun paikka levyllä %d ruudun päästä herätyksestä (%s/%s)" % [n, pk.get("maailma", ""), pk.get("tila", "")])
	tj.odotus = {"paikka": pk.duplicate(true), "kello": main.clock_min, "paiva": main.day}
	_kopio("herays")
	_lataa_uudelleen()
	return true


func _tarkista_herays() -> void:
	var nimi := "herays"
	var sp: Array = main.kajaani.spots.get("valjus", [main.kajaani.platform_board, "", 0.0])
	var ovi: Vector3 = sp[0]
	var w: Node3D = main.kajaani.walker
	var d := Vector2(w.position.x - ovi.x, w.position.z - ovi.z).length()
	_ok(main.day == int(tj.odotus.paiva) and main.state == "in_kajaani" and d < 1.0,
		"%s: jatko hotellin ovelta, ei kotoa (päivä %d, %s, %.2f m)" % [nimi, main.day, main.state, d])
	await _tarkista_yhteiset(nimi)


## Vanha tallennus ilman paikkaa ja tilannetta: jatko kotoa (mökin piha), päivän hommat ja yöputki säilyvät.
func _valmistele_vanha() -> bool:
	main.hommat.nights = 3
	tj.odotus = {"tehtavat": main.hommat.tasks.duplicate(), "aktiivinen": main.hommat.active}
	await _frames(2)
	main._jatko_kirjaa()
	tj.odotus["kello"] = main.clock_min
	tj.odotus["paikka"] = {}
	main._save_game()
	var cfg := ConfigFile.new()
	cfg.load(main.SAVE_PATH)
	for s in ["paikka", "tilanne", "aamu"]:
		if cfg.has_section(s):
			cfg.erase_section(s)
	cfg.save(main.SAVE_PATH)
	_lataa_uudelleen(false, false)
	return true


func _tarkista_vanha() -> void:
	var nimi := "vanha"
	var koti: Vector3 = main.mokki.gpos(Mokki.RIDE_LOCAL + Vector3(0, 0.3, 2.2))
	var d: float = Vector2(main.walker_out.global_position.x - koti.x, main.walker_out.global_position.z - koti.z).length()
	_ok(main.state == "ulkona" and not main._in_vaala and main.player == main.walker_out and d < 0.6,
		"%s: mökin pihasta (%s, %.2f m)" % [nimi, main.state, d])
	_ok(main.hommat.nights == 3 and main.hommat.tasks == tj.odotus.tehtavat and main.hommat.active == tj.odotus.aktiivinen,
		"%s: hommat ja yöputki säilyivät (yöt %d)" % [nimi, main.hommat.nights])
	await _tarkista_yhteiset(nimi, "koti")


## Tallennus, kun pelaaja ei ole vapaa (kuten välianimaation aikana): levylle jää viimeisin vapaa paikka, ja peli tallentaa
## uudelleen ensimmäisellä vapaalla ruudulla (main.gd _tallenna_vapaana), jolloin paikka, kello ja rahat ovat samalta hetkeltä.
func _tarkista_viivastetty() -> void:
	main._place_on_foot(main.mokki.gpos(Mokki.RIDE_LOCAL + Vector3(-3.0, 0.3, 2.0)))
	await _fysiikka(10)
	await _frames(3)
	var p1: Vector3 = main.walker_out.global_position
	main.cutscene.busy = true  # ei vapaa (_jatko_nyt)
	main.walker_out.global_position = p1 + Vector3(3.0, 0.0, 0.0)
	main._save_game()
	var pk := _tallennettu_paikka()
	var d1: float = (pk.pos as Vector3).distance_to(p1) if pk.get("pos") is Vector3 else INF
	_ok(d1 < 0.3 and main._tallenna_vapaana,
		"viivästetty: ei-vapaana tallennettu paikka on viimeisin vapaa hetki (%.2f m) ja uusinta odottaa" % d1)
	await _frames(3)
	main.cutscene.busy = false
	await _frames(3)
	pk = _tallennettu_paikka()
	var d2: float = (pk.pos as Vector3).distance_to(main.walker_out.global_position) if pk.get("pos") is Vector3 else INF
	_ok(d2 < 0.3 and not main._tallenna_vapaana,
		"viivästetty: ensimmäinen vapaa ruutu tallensi nykyisen paikan (%.2f m)" % d2)


## Tallennuspaikka: tallennus paikkaan 5, siirto muualle ja automaattitallennus, lataus paikasta 5.
func _valmistele_paikka5() -> bool:
	await _tarkista_viivastetty()
	main._place_on_foot(main.mokki.gpos(Mokki.RIDE_LOCAL + Vector3(-3.0, 0.3, 5.0)))
	main.walker_out.rotation.y = 2.4
	main.walker_out.activate_camera()
	await _fysiikka(15)
	await _frames(2)
	main._jatko_kirjaa()
	main.menu._save_slot(PAIKKA)
	main.menu.close()
	tj.odotus = {"paikka": main._jatko.duplicate(true), "kello": main.clock_min}
	main._place_on_foot(main.mokki.gpos(Mokki.RIDE_LOCAL + Vector3(4.0, 0.3, 1.0)))
	await _fysiikka(15)
	await _frames(2)
	main._jatko_kirjaa()
	main._save_game()
	main._tallenna_vapaana = false  # lataus kirjoittaa tiedoston (kuten valikosta, jolloin pelaaja ei ole vapaa)
	_sotke_kamera()
	tj.jatka = true
	tj.vaiheittain = false
	main.menu._load_slot(PAIKKA)
	return true


func _tarkista_paikka5() -> void:
	await _tarkista_yhteiset("paikka5")


func _kamppa_ok() -> bool:
	if ResourceLoader.exists("res://scripts/kamppa_interior.gd"):
		return true
	print("TJ ei tarkistettu: kämpän sisätila (scripts/kamppa_interior.gd) puuttuu, kämpän tapaukset ohitettu")
	return false


## Oma kämppä (luku 6) sisätilana: jatko kämpän sisältä.
func _valmistele_kamppa_sisa() -> bool:
	if not _kamppa_ok():
		return false
	var ko = main.rikos_osa("kamppa")
	ko.kamppa = "kiertotie"
	ko.muutto = true
	# V-258 (5): puhelin soi tallennushetkellä (vaimon soitto, rikos/kamppa.gd tarkista_puhelu): jatkossa soi uudelleen.
	tj.kamppa_soitto = [main.quests.tarina.lippu("kajaani_auki"), ko.kajaani_day, ko.vaimo_soitti]
	main.quests.tarina.aseta_lippu("kajaani_auki")
	ko.vaimo_soitti = false
	ko.kajaani_day = main.day - 1
	main._kamppa_vaalaan()
	await _fysiikka(10)
	main._enter_kamppa("ovi")
	await _frames(5)
	if main.kamppa_int.has_method("is_ringing"):
		_ok(main.kamppa_int.is_ringing(), "kamppa_sisa: puhelin soi tallennettaessa (%s)" % ko.puhelu)
	main.kamppa_int.walker.position += Vector3(0.5, 0, -0.5)
	main.kamppa_int.walker.rotation.y = 0.7
	await _frames(2)
	tj.odotus = {}
	return await _tallenna_ja_lataa()


func _tarkista_kamppa_sisa() -> void:
	# Oikea kämppä (player_walker.gd) liikkuu; testitynkä (ei haarassa) ei.
	var oikea: bool = main.kamppa_int != null and main.kamppa_int.walker != null and main.kamppa_int.walker.has_method("activate")
	if not oikea:
		print("TJ ei tarkistettu: kämpän tynkäkävelijä ei liiku (liiketesti ohitettu)")
	var ko = main.rikos_osa("kamppa")
	if main.kamppa_int != null and main.kamppa_int.has_method("is_ringing"):
		_ok(main.kamppa_int.is_ringing() and ko.puhelu == "vaimo", "kamppa_sisa: puhelin soi jatkossa uudelleen (%s)" % ko.puhelu)
	await _tarkista_yhteiset("kamppa_sisa", "paikka", oikea)
	# Seuraaviin tapauksiin ilman soittoa: Kajaanin lippu ja vaimon soiton tila kuten ennen.
	if main.kamppa_int != null:
		main.kamppa_int.phone_ring(false)
	var ennen: Array = tj.get("kamppa_soitto", [false, -1, false])
	main.quests.tarina.aseta_lippu("kajaani_auki", bool(ennen[0]))
	ko.kajaani_day = int(ennen[1])
	ko.vaimo_soitti = bool(ennen[2])


## Vanha tallennus kämppäkodissa: jatko kämpästä (_kamppa_jatka).
func _valmistele_kamppa_koti() -> bool:
	if not _kamppa_ok():
		return false
	await _frames(2)
	tj.odotus = {"kello": main.clock_min, "paikka": {}}
	main._save_game()
	var cfg := ConfigFile.new()
	cfg.load(main.SAVE_PATH)
	for s in ["paikka", "tilanne", "aamu"]:
		if cfg.has_section(s):
			cfg.erase_section(s)
	cfg.save(main.SAVE_PATH)
	_lataa_uudelleen(false, false)
	return true


func _tarkista_kamppa_koti() -> void:
	var n := 0
	while main.state != "in_kamppa" and n < 120:
		await _frames(1)
		n += 1
	_ok(main.state == "in_kamppa", "kamppa_koti: jatko kämpästä (%s)" % main.state)
	await _tarkista_yhteiset("kamppa_koti", "koti", false)


## "Aloita päivä alusta": uusi päivä, aamun tallennus ensimmäisellä vapaalla hetkellä, muutoksia, ja päivä alkaa alusta.
## kajaaniin: päivä jatkuu Kajaaniin mopon selkään, ja päivä aloitetaan alusta sieltä taukovalikon napista (V-243).
func _valmistele_aamu(kajaaniin := false) -> bool:
	var ko = main.rikos_osa("kamppa")
	if main.state == "in_kamppa":
		main._on_kamppa_exited()
		await _frames(10)
	ko.load_from(ConfigFile.new())
	if main._in_vaala:
		main.mopo_trip.stop()
		main._mopo_end_quiet()
		main.state = "ulkona"
		main._in_vaala = false
		await _frames(10)
	main._new_day(main.mokki.porch_pos(0.9) - Vector3(0, 0.3, 0), false, "")
	var n := 0
	while main._aamu_kuva.is_empty() and n < 600:
		await _frames(1)
		n += 1
	_ok(not main._aamu_kuva.is_empty(), "aamu: aamun tallennus otettu (%d ruutua)" % n)
	var cfg := ConfigFile.new()
	var txt: String = main._aamu_teksti()
	_ok(txt != "" and cfg.parse(txt) == OK, "aamu: aamun tallennus purkautuu")
	var kello := float(cfg.get_value("peli", "kello", -1.0))
	_ok(kello >= main.DAY_START and kello < main.DAY_START + 15.0, "aamu: aamun kello %.0f" % kello)
	tj.odotus = {"kello": kello, "kaljat": int(cfg.get_value("tanaan", "kaljat", -1)), "paiva": main.day,
		"paikka": cfg.get_value("paikka", "tiedot", {})}
	main.beers = 5
	main.clock_min += 120.0
	main._place_on_foot(main.walker_out.global_position + Vector3(4.0, 0.3, 0.0))
	await _fysiikka(10)
	await _frames(2)
	if kajaaniin:
		main._ensure_kajaani()
		main.kajaani.ensure_built()
		main._enter_kajaani()
		await _frames(20)
		main.kajaani._mopo_on()
		await _frames(10)
		_ok(main.state == "in_kajaani" and main.kajaani.riding and main.esc_valikko_ok(), "aamu_kajaani: Kajaanissa mopon selässä, Esc sallittu")
	main._jatko_kirjaa()
	main._save_game()
	main._tallenna_vapaana = false  # "Aloita päivä alusta" kirjoittaa tiedoston (valikosta, jolloin pelaaja ei ole vapaa)
	_sotke_kamera()
	tj.jatka = true
	tj.vaiheittain = false
	if kajaaniin:
		main.menu.open_pause()
		await _frames(3)
		var nappi: Button = null
		for b: Node in main.menu.find_children("*", "Button", true, false):
			if (b as Button).text == "Aloita päivä alusta" and (b as Button).is_visible_in_tree():
				nappi = b
		_ok(nappi != null, "aamu_kajaani: taukovalikossa on nappi Aloita päivä alusta")
		if nappi == null:
			main.menu.close()
			return false
		nappi.pressed.emit()
		return true
	main.aloita_paiva_alusta()
	return true


func _tarkista_aamu(nimi := "aamu") -> void:
	_ok(main.state != "in_kajaani" and main._at_mokki(), "%s: aamu alkaa mökiltä (tila %s)" % [nimi, main.state])
	_ok(main.day == int(tj.odotus.paiva) and main.beers == int(tj.odotus.kaljat), "%s: sama päivä, aamun kaljat (%d)" % [nimi, main.beers])
	_ok(not main._aamu_kuva.is_empty(), "%s: aamun tallennus säilyy" % nimi)
	await _tarkista_yhteiset(nimi)


## Kaisuan traktorin ratissa (V-258 3): jatko jalan koneen vierestä (main.gd _jatko_nyt), ja traktori on Kaisuan tilan
## tallentamassa paikassa (kaisua.gd sync_state). Mökin pihalta: kämppä ja Vaalan matka ensin pois kuten aamu-tapauksessa.
func _valmistele_kaisua_kone() -> bool:
	if main.state == "in_kamppa":
		main._on_kamppa_exited()
		await _frames(10)
	if main.state == "in_mokki":
		main._on_mokki_exited()
		await _frames(10)
	if main._in_vaala:
		main.mopo_trip.stop()
		main._mopo_end_quiet()
		main.state = "ulkona"
		main._in_vaala = false
		await _frames(10)
	var kk: Node3D = main.mokki.kaisua
	if kk == null or not kk.built or main.state != "ulkona":
		print("TJ ei tarkistettu: kaisua_kone (Kaisuan tila rakennettu %s, tila %s)" % [kk != null and kk.built, main.state])
		return false
	if main.player == main.mopo_trip.mopo:
		main._mopo_dismount()
		await _fysiikka(10)
	var tr: Node3D = kk.traktori
	main._place_on_foot(tr.to_global(Vector3(-1.3, 0.3, 0.3)))  # istuimen vierestä (kaisua.gd _logic_body)
	await _fysiikka(10)
	kk._mount(tr)
	await _frames(5)
	_ok(main.player == tr and tr.driven, "kaisua_kone: traktorin ratissa (pelaaja on traktori %s)" % [main.player == tr])
	tr.fuel = 1.0
	var p0: Vector3 = tr.global_position
	await _kavele("forward", 2.0)
	Input.action_press("brake")
	await _fysiikka(60)
	Input.action_release("brake")
	var n := 0
	while absf(tr.speed) > 0.3 and n < 600:
		n += 1
		await _fysiikka(1)
	print("TJ kaisua_kone: ajettu %.1f m, vauhti %.2f m/s" % [tr.global_position.distance_to(p0), tr.speed])
	await _frames(2)
	main._jatko_kirjaa()
	var p: Dictionary = main._jatko
	var odotus: Vector3 = tr.global_position + tr.global_transform.basis.x * 2.5 + Vector3(0, 0.3, 0)
	var pp: Vector3 = p.get("pos", Vector3.INF)
	_ok(str(p.get("maailma", "")) == "mokki" and str(p.get("tila", "")) == "ulkona" and bool(p.get("jalan", false))
		and pp.distance_to(odotus) < 0.3, "kaisua_kone (kirjattu): jalan koneen vierestä (%s/%s, ero %.2f m)" % [
		p.get("maailma", ""), p.get("tila", ""), pp.distance_to(odotus)])
	tj.odotus = {"kone": tr.global_position, "kone_yaw": tr.rotation.y}
	return await _tallenna_ja_lataa(false)


func _tarkista_kaisua_kone() -> void:
	var nimi := "kaisua_kone"
	var kk: Node3D = main.mokki.kaisua
	if kk == null or not kk.built:
		_vika("%s: Kaisuan tila puuttuu jatkossa" % nimi)
		return
	var tr: Node3D = kk.traktori
	var kp: Vector3 = tj.odotus.kone
	var kd := Vector2(tr.global_position.x - kp.x, tr.global_position.z - kp.z).length()
	var ky := _yaw_ero(tr.rotation.y, float(tj.odotus.kone_yaw))
	_ok(kd < 0.5 and ky < 0.1, "%s: traktori tallennetussa paikassa (ero %.2f m, %.3f rad)" % [nimi, kd, ky])
	var wp: Vector3 = main.walker_out.global_position
	var wd := Vector2(wp.x - tr.global_position.x, wp.z - tr.global_position.z).length()
	_ok(main.player == main.walker_out and main.walker_out.visible and not tr.driven and wd > 1.8 and wd < 3.5,
		"%s: jalan koneen vierellä (%.2f m), ei ratissa" % [nimi, wd])
	await _tarkista_yhteiset(nimi)


## Pitkä Taneli taksilla (V-258 5): jatko Tanelin sisältä (main.gd _jatka_taneli), illan tilanne ja taksin hinta säilyvät
## ja kotipihan kävelijä odottaa. Ovesta taksi kotiin ja uusi päivä kuten ilman tallennusta.
func _valmistele_taneli_taksi() -> bool:
	if main.state != "ulkona" or main._in_vaala:
		print("TJ ei tarkistettu: taneli_taksi vaatii mökin pihan (tila %s, Vaala %s)" % [main.state, main._in_vaala])
		return false
	if main.player == main.mopo_trip.mopo:
		main._mopo_dismount()
		await _fysiikka(10)
	main.money = maxf(main.money, 200.0)
	main._taxi_trip()
	var t0 := Time.get_ticks_msec()
	while (main.cutscene.busy or main.state != "in_taneli") and Time.get_ticks_msec() - t0 < 60000:
		await _frames(1)
	await _frames(20)
	_ok(main.state == "in_taneli" and not main._taneli_kadulta, "taneli_taksi: taksilla perillä (%s)" % main.state)
	await _kavele("forward", 0.5)
	main.taneli_int.walker.rotation.y = -0.6
	main._taneli["won"] = 1  # illan tilanne: kädenvääntö voitettu
	await _fysiikka(5)
	tj.odotus = {"paiva": main.day, "taksi": main._taneli_fare}
	return await _tallenna_ja_lataa()


func _tarkista_taneli_taksi() -> void:
	var nimi := "taneli_taksi"
	_ok(not main._taneli_kadulta and int(main._taneli.get("won", -1)) == 1
		and is_equal_approx(main._taneli_fare, float(tj.odotus.taksi)) and not main.walker_out.controls_enabled,
		"%s: illan tilanne, taksin hinta %.2f ja kotipiha odottaa (kävelijän ohjaus %s)" % [nimi, main._taneli_fare,
		main.walker_out.controls_enabled])
	await _tarkista_yhteiset(nimi)
	main._on_taneli_exited()
	var t0 := Time.get_ticks_msec()
	while (main.state == "cutscene" or main.cutscene.busy) and Time.get_ticks_msec() - t0 < 60000:
		await _frames(1)
	await _frames(10)
	_ok(main.state == "ulkona" and main.day == int(tj.odotus.paiva) + 1 and main.player == main.walker_out
		and main.walker_out.controls_enabled, "%s: ovesta taksi kotiin ja uusi päivä (%s, päivä %d)" % [nimi, main.state, main.day])


## Alkuperäinen testitallennus ja tallennuspaikka takaisin; tulos.
func _lopeta() -> void:
	main._tallenna_vapaana = false  # ei uusintatallennusta palautetun tiedoston päälle
	main._aamu_odottaa = false  # eikä aamun tallennusta (taneli_taksi päättyy uuteen päivään, main.gd _jatko_kirjaa)
	_kirjoita(main.SAVE_PATH, tj.tallennus)
	_kirjoita(_paikka5(), tj.paikka5)
	_kirjoita(VARMUUS, [false, PackedByteArray()])
	print("TJ valmis, vikoja %d" % int(tj.get("vikoja", 0)))
	S.testi_jatko = {}
