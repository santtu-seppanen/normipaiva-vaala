extends Node
## Vaalan tuparit (rikos/porukka_tuparit.gd, docs/tarinarunko.md "Laavun porukka", osa B) koko pelissä.
## haku: kutsu puhelimella ja laavulla, Joni mopon kyytiin, Esan vastaus, leiri tyhjenee, tallennus, yö purkaa kyydin.
## ilta: ovi, tuparit kämpässä, seuraukset, Siitari, karaoke, yögolf, vieraspeli, aamu, lahjat, päiväkirja, soitto ja uudet tuparit.
## aamu: vain ilta-osan loppu suoraan yön jälkeen (nopea): uusi päivä, aamukohtaus, lahjat, soitto ja uudet tuparit.
## Ajo: tools/testit/aja.sh scene tuparit [--osa=haku|ilta|aamu] [--kamppa=kiertotie|gasthaus|asema]. Kuvat --shot-kansioon.

const Looks := preload("res://scripts/looks.gd")
const Lahjat := preload("res://scripts/tupari_lahjat.gd")
const LAAVU := "laavun_porukka"

var main: Node
var shot_dir := ""
var _viat := 0
var _o: Object
var _ko: Object
var _t: Object


func _ok(ehto: bool, mika: String) -> void:
	print(("TU OK " if ehto else "TESTI VIKA ") + mika)
	if not ehto:
		_viat += 1


func _ruudut(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _kuva(nimi: String) -> void:
	var piirto := RenderingServer.render_loop_enabled  # --nopea: ruutu piirretään vain kuvaan
	RenderingServer.render_loop_enabled = true
	get_viewport().disable_3d = false
	await _ruudut(3)
	await load("res://tools/testit/ruutu.gd").piirra(self)
	get_viewport().get_texture().get_image().save_png(shot_dir.path_join(nimi + ".png"))
	get_viewport().disable_3d = true
	RenderingServer.render_loop_enabled = piirto


func _odota(ehto: Callable, s: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000.0:
		if ehto.call():
			return true
		await get_tree().process_frame
	return false


func _ids(who: String) -> Dictionary:
	var d := {}
	for q: Dictionary in main._talk_options(who):
		d[q.id] = q
	return d


func run() -> void:
	var osa := ""
	var kamppa := "kiertotie"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--osa="):
			osa = a.trim_prefix("--osa=")
		elif a.begins_with("--kamppa="):
			kamppa = a.trim_prefix("--kamppa=")
	get_viewport().disable_3d = true
	await _odota(func() -> bool: return main.state == "ulkona" and not main.cutscene.busy, 60.0)
	_o = main.rikos_osa("porukka_tuparit")
	_ko = main.rikos_osa("kamppa")
	_t = main.quests.tarina
	main.day = 16
	main.money = 500.0
	_t.nosta_naytos(2)
	for l: String in ["mopo_avaimet", "tynnyrisauna_tehty", "porukka_savu", "porukka_tavattu"]:
		_t.aseta_lippu(l)
	main.quests.done_day["t_loylyt"] = 6
	main.tilat.add("humala", -1.0)
	if osa in ["", "haku"]:
		await _haku(kamppa)
	if osa in ["", "ilta"]:
		await _ilta(kamppa)
	if osa == "aamu":
		await _aamu_osa(kamppa)
	print("TUPARIT %s: %d vikaa" % ["OK" if _viat == 0 else "TESTI VIKA", _viat])


func _koti(k: String) -> void:
	_ko.kamppa = k
	_ko.muutto = true
	_ko.takuu = 150.0 if k == "kiertotie" else 0.0
	_ko.maksettu_asti = 60
	for q: String in _ko.kalusteet:
		_ko.kalusteet[q] = true


func _piste(q: Vector3) -> Vector3:
	return main.rikos_osa("porukka").piste(q)


# --- Haku laavulta ----------------------------------------------------------------------------------------------------

func _haku(k: String) -> void:
	main.clock_min = 16.0 * 60.0
	main.mokki.ensure_built()
	main.mopo_trip.ensure_built()
	main._start_mopo()
	var mp: CharacterBody3D = main.mopo_trip.mopo
	for car in main.mopo_trip._cars:
		car.process_mode = Node.PROCESS_MODE_DISABLED
		car.visible = false
	mp.position = main.mopo_trip.to_local(_piste(Vector3(24.0, 0, 6.0))) + Vector3(0, 0.8, 0)
	mp.speed = 0.0
	mp.velocity = Vector3.ZERO
	await _ruudut(12)
	main._mopo_dismount()
	await _ruudut(6)
	var p: Object = main.rikos_osa("porukka")
	_ok(p.leirissa(), "leiri on laavulla")
	_koti(k)
	_ok(not _ids(LAAVU).has("tuparit_kutsu_laavu") and _o.soita() == "", "ennen löylykisaa ei tupareita")
	_t.aseta_lippu("porukka_loyly")
	_ko.kamppa = ""
	_ok(not _ids(LAAVU).has("tuparit_kutsu_laavu"), "ilman kämppää ei tupareita")
	_koti(k)
	_ok(_ids(LAAVU).has("tuparit_kutsu_laavu") and _o.soita() == "puhelin_kaisua", "kutsun voi antaa laavulla ja puhelimella")
	main._talk_open("puhelin_kaisua", null)
	_ok(_ids("puhelin_kaisua").has("tuparit_kutsu"), "puhelussa on kutsu")
	_o.choose("tuparit_kutsu")
	_ok(_t.lippu("tuparit_kutsu"), "kutsu on annettu")
	main._talk_box.close()
	var o := _ids(LAAVU)
	_ok(o.has("tuparit_joni") and o.tuparit_joni.get("enabled", false), "Joni lähtee kyytiin (%s)" % [o.get("tuparit_joni", {})])
	main.clock_min = 21.5 * 60.0
	_ok(not _ids(LAAVU).tuparit_joni.get("enabled", true), "klo 21.30 ei lähdetä")
	main.clock_min = 17.0 * 60.0
	main._talk_open(LAAVU, p._leiri)
	_o.choose("tuparit_esa")
	_ok(main._talk_box.is_open() and not _o.kyydissa, "Esa ei istu moottorin päälle")
	_o.choose("tuparit_joni")
	await _ruudut(4)
	_ok(_o.kyydissa and mp._passenger_look == Looks.JONI, "Joni istuu mopon takana")
	_ok(not p.leirissa() and not p.laavulla(), "leiri on tyhjä")
	_ok(_o.kyytilainen() == Looks.JONI, "Joni näkyy rajan välikohtauksessa")
	var cam := Camera3D.new()
	main.add_child(cam)
	var b := mp.global_basis
	cam.look_at_from_position(mp.global_position + b.x * 2.6 + b.z * 1.2 + Vector3.UP * 1.5, mp.global_position + Vector3.UP * 0.9)
	cam.current = true
	main._hud.visible = false
	await _kuva("tu_kyyti")
	main._hud.visible = true
	cam.queue_free()
	# Tallennus kyydissä: hahmo palaa mopon taakse.
	var cfg := ConfigFile.new()
	_o.save_to(cfg)
	mp.set_passenger({})
	_o.load_from(cfg)
	_ok(_o.kyydissa, "kyyti tallentuu")
	await _ruudut(5)
	_ok(mp._passenger_look == Looks.JONI and _o.kyydissa, "ladattu kyyti istuu mopossa")
	mp.set_passenger({})
	await _ruudut(5)
	_ok(not _o.kyydissa and p.laavulla(), "pudonnut Joni palaa laavulle")
	_o.kyydissa = true
	mp.set_passenger(Looks.JONI)
	var rivi: String = _o.aamu(true)
	_ok(rivi != "" and not _o.kyydissa and (mp._passenger_look as Dictionary).is_empty(), "yö purkaa kyydin")


# --- Ilta -------------------------------------------------------------------------------------------------------------

func _vaalaan() -> void:
	if main._in_vaala and main.mopo_trip.alue == "vaala":
		return
	if not main._in_vaala:
		main._start_mopo()
	elif main.mopo_trip.on_foot != null:
		main._mopo_remount()  # haku jättää pelaajan jalan leiriin, ja kartta seuraa jalkaisin kulkevaa: vaihto Vaalaan peruuntuisi heti
	await _ruudut(10)
	var mp: CharacterBody3D = main.mopo_trip.mopo
	main.mopo_trip.set_world("vaala")
	mp.position = main.mopo_trip.vaala.siitari_park + Vector3(0, 0.5, 0)
	await _ruudut(10)


func _pikaa(on: bool) -> void:
	Engine.time_scale = 5.0 if on else 1.0
	main.cutscene.pikakelaus = 6.0 if on else 1.0


## Yksi ilta alusta aamuun. kohdat: välikohtausten testikohdat, joista otetaan kuva.
func _yksi_ilta(kuvat: bool, tapa: String) -> void:
	var cs: Node = main.cutscene
	main._talk_box.close()
	_ok(_o.choose("tuparit_alkaa"), "tuparit alkavat")
	_ok(await _odota(func() -> bool: return _o.peli != null, 20.0), "tuparipeli on käynnissä")
	_o.peli.automaatti = tapa
	_o.peli.nopeus = 4.0
	_ok(main.clock_min >= 19.5 * 60.0 and main.state == "minigame", "kello on vähintään 19.30")
	_ok(await _odota(func() -> bool: return _o.ilta.has("tuparit"), 90.0), "tuparipeli päättyi (%s)" % [_o.ilta.get("tuparit", {})])
	print("TU seuraus: ", _o.ilta.get("seuraus"))
	_ok(await _odota(func() -> bool: return _o.peli != null, 90.0), "Siitarin pöydästä lavalle")
	await _ruudut(20)
	_ok(main.siitari_int.lavalla.size() == 2 and _o.peli._title == "Suo on hiljaa", "kolme miestä lavalla ja oma laulu")
	if kuvat:
		await _odota(func() -> bool: return _o.peli.laulu._t > 8.0, 20.0)
		await _kuva("tu_karaoke")
	_o.peli.laulu._lopeta()
	_ok(await _odota(func() -> bool: return _o.rata != null and _o.peli != null, 90.0), "yögolf alkaa")
	await _ruudut(10)
	var g: Node3D = _o.peli
	g.automaatti = true
	g.nopeus = 8.0
	_ok(g.pelaajat.size() == 3 and main.walker_out.visible == false, "kolme pelaajaa, oma kävelijä piilossa")
	_ok(await _odota(func() -> bool: return _o.ilta.has("yogolf"), 110.0), "yögolf päättyi (%s)" % [_o.ilta.get("yogolf", {}).get("tulokset")])
	if kuvat:
		cs.test_pysayta["tupa_roivainen"] = true
		_ok(await _odota(func() -> bool: return cs.test_odottaa == "tupa_roivainen", 40.0), "vieraspeli")
		await _kuva("tu_vieraspeli")
		cs.test_pysayta.clear()
		cs.test_odottaa = ""


func _ilta(k: String) -> void:
	_t.aseta_lippu("porukka_loyly")
	_t.aseta_lippu("tuparit_kutsu")
	_koti(k)
	main.clock_min = 18.0 * 60.0
	await _vaalaan()
	_ok(main.mopo_trip.alue == "vaala", "Vaalan kartta")
	var od: Array = main._kamppa_ovi_paikka()
	var mp: CharacterBody3D = main.mopo_trip.mopo
	mp.position = (od[0] as Vector3) + (od[1] as Vector3) * 2.0 + Vector3(0, 0.6, 0)
	mp.speed = 0.0
	mp.set_passenger(Looks.JONI)
	_o.kyydissa = true
	await _ruudut(10)
	_pikaa(true)
	var cs: Node = main.cutscene
	main._kamppa_ovi()
	_ok(cs.busy, "ovikohtaus alkaa")
	_ok(await _odota(func() -> bool: return main.state == "in_kamppa" and main._talk_box.is_open(), 60.0), "kämpässä vieraiden kanssa, keskustelu auki")
	_ok(main.kamppa_int.guest_at("sanky") != null and _o.odottaa and not _o.kyydissa, "Esa ja Joni istuvat")
	await _odota(func() -> bool: return not cs._layer.visible, 10.0)
	await _kuva("tu_kampassa")
	_o.choose("tuparit_odota")
	await _ruudut(5)
	_ok(main.state != "in_kamppa" and _o.odottaa, "asioille: vieraat jäävät kämpälle")
	main._kamppa_ovi()
	await _ruudut(5)
	_ok(main.state == "in_kamppa" and main._talk_box.is_open(), "takaisin: keskustelu aukeaa uudelleen")
	var raha0: float = main.money
	var takuu0: float = _ko.takuu
	var kuumuus0: float = _t.arvo("kuumuus")
	var paiva: int = main.day
	await _yksi_ilta(true, "kova")
	var n: int = _o.ilta.tuparit.varoitukset
	match k:
		"kiertotie": _ok(is_equal_approx(_ko.takuu, takuu0 - 25.0 * n), "takuu %s -> %s (%d valitusta)" % [takuu0, _ko.takuu, n])
		"asema": _ok(_t.arvo("kuumuus") >= kuumuus0 + 8.0 * n - 0.1 or n == 0, "kuumuus %s -> %s (%d)" % [kuumuus0, _t.arvo("kuumuus"), n])
	await _aamu(paiva, raha0)


## Yön loppu suoraan: ilta on pelattu ja Vaalan kartta auki.
func _aamu_osa(k: String) -> void:
	_t.aseta_lippu("porukka_loyly")
	_t.aseta_lippu("tuparit_kutsu")
	_t.aseta_lippu("yogolf_tehty")
	_koti(k)
	await _vaalaan()
	_pikaa(true)
	_o._kesken = true
	_o.ilta = {"seuraus": "testi", "maksu": 0.0}
	var paiva: int = main.day
	var t0 := Time.get_ticks_msec()
	_o._yo_ohi()
	print("TU aamun vaihto %d ms" % (Time.get_ticks_msec() - t0))
	await _aamu(paiva, main.money)


func _aamu(paiva: int, raha0: float) -> void:
	main._testi_hud = true  # --nohud ei piilota HUDia: paluun tarkistus näkee sen
	var cs: Node = main.cutscene
	cs.test_pysayta["tupa_aamu"] = true
	_ok(await _odota(func() -> bool: return cs.test_odottaa == "tupa_aamu", 200.0), "aamukohtaus (tila %s, kohtaus %s, kiire %s, peitto %s, %d ruutua/s)" % [main.state, _o.kohtaus != null, cs.busy, cs._layer.visible,
		Engine.get_frames_per_second()])
	_ok(main.day == paiva + 1, "uusi päivä (%d -> %d)" % [paiva, main.day])
	await _kuva("tu_aamu")
	cs.test_pysayta.clear()
	cs.test_odottaa = ""
	_ok(await _odota(func() -> bool: return main.state == "in_kamppa" and not cs.busy, 60.0), "aamu kämpässä")
	await _odota(func() -> bool: return not cs._layer.visible, 10.0)
	_ok(main.kamppa_int.active and main.kamppa_int.walker.controls_enabled and main.kamppa_int.walker.visible, "pelaaja ohjaa kämpässä")
	_ok(_t.lippu("tuparit_pidetty") and _t.lippu("yogolf_tehty") and not _o.poissa(), "liput ja tila")
	_ok(main.kamppa_int.osat.has("sarvet") and main.kamppa_int.osat.has("lamppu"), "lahjat ovat kämpässä")
	_ok(int(main.endings.counts.get("tuparit", 0)) == 1, "legendaarinen hetki kirjattiin")
	_ok(main._hud.visible, "HUD näkyy")
	print("TU rahat %.0f -> %.0f, viesti: %s" % [raha0, main.money, main._msg.text])
	await _kuva("tu_aamu_peli")
	# Soitto muutaman päivän päästä, uudet tuparit viikon päästä.
	_ok(not _o.soittaa(), "pojat eivät soita heti")
	main.day += 5
	_ko.puhelu = ""
	_ko.santtu_soitti_vko = _ko._viikko(main.day)
	_t.aseta_lippu("kajaani_auki")
	_ko.vaimo_soitti = true
	_ok(_ko.tarkista_puhelu() == "porukka" and _ko.vastaa() == "puhelin_porukka", "pojat soittavat viidentenä päivänä")
	_ok(main._talk_hello("puhelin_porukka") != "", "puhelussa on puhetta")
	_ok(_ids("puhelin_kaisua").tuparit_uudet.get("enabled", true) == false, "uudet tuparit vasta viikon päästä")
	main.day += 3
	main.clock_min = 17.0 * 60.0
	_ok(_ids("puhelin_kaisua").tuparit_uudet.get("enabled", false), "viikon päästä uudet tuparit")
	main._talk_open("puhelin_kaisua", null)
	_o.choose("tuparit_uudet")
	await _ruudut(5)
	_ok(_o.odottaa and main._talk_box.is_open() and main.clock_min >= 19.5 * 60.0, "pojat tulivat omin neuvoin")
	_pikaa(false)
	var cfg := ConfigFile.new()
	_o.save_to(cfg)
	_o.kertoja = 0
	_o.load_from(cfg)
	_ok(_o.kertoja == 1 and _o.odottaa, "tallennus ja lataus")
