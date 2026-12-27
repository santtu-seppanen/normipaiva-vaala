extends Node
## Luku 6 Oma kämppä (#169): rikos/kamppa.gd, kamppa_interior.gd, cutscene.gd muuttopaiva ja main.gd _kamppa_*.
## Ajo: aja.sh scene tarina_kamppa [--nopea]  (kuvat <polku>_tarina_kamppa_*.png).
## Tarkistaa: Kajaanin lukko (juna, linja-auto, taksi), tarjoukset vasta luvun 4 jälkeen, Santun suositus (luottamus 60),
## Kiertotien vuokraus (takuu + viikko), kämpän ovi näkyy vain omalle kämpälle, muuttopäivä (kohtaus, legendaarinen hetki,
## nojatuoli), sisätila ja kalusteet, nukkuminen ja herätys kämpästä (mopo pihassa), maanantain vuokra ja häätö,
## Gasthausin ja aseman kämpät, aseman ratsia (PIDÄTETTY), lauantaisauna, Santun ja Helenan soitot, Helenan vierailu,
## Kajaani aukeaa (näytös III), WASTED ja sammuminen kämpästä, tallennus.

const Quests := preload("res://scripts/quests.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const Kamppa := preload("res://scripts/rikos/kamppa.gd")
const Cut := preload("res://scripts/cutscene.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("TK OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_tarina_kamppa_" + suffix + ".png")
	return "user://tarina_kamppa_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await Ruutu.kuva(self, _path(suffix))
	print("kuva ", suffix)


## Kuva omasta kamerasta (pos, look maailman koordinaateissa).
func _snap_at(suffix: String, pos: Vector3, look: Vector3) -> void:
	var tc := Camera3D.new()
	main.add_child(tc)
	tc.global_position = pos
	tc.look_at(look, Vector3.UP)
	var prev := get_viewport().get_camera_3d()
	tc.current = true
	await _frames(8)
	await _snap(suffix)
	tc.queue_free()
	if prev != null:
		prev.current = true


func _t():
	return main.quests.tarina


func _ko():
	return main.rikos_osa("kamppa")


func _ids(who: String) -> Array:
	return main._talk_options(who).map(func(o: Dictionary) -> String: return o.id)


func _opt(who: String, id: String) -> Dictionary:
	for o in main._talk_options(who):
		if o.id == id:
			return o
	return {}


## Välianimaatio loppuun (kuva halutulla ruudulla).
var _kavelija_kuvassa := false  # kämpän kävelijä näkyvissä kohtauksen kuvaushetkellä (kaksi pelaajaa kuvassa)


func _odota_kohtaus(kuva := "", kuva_ruutu := 0, max_ruudut := 6000) -> int:
	var n := 0
	while (main.state == "cutscene" or main.cutscene.busy) and n < max_ruudut:
		await _frames(1)
		n += 1
		if kuva != "" and n == kuva_ruutu:
			_kavelija_kuvassa = main.kamppa_int != null and main.kamppa_int.walker.visible
			await _snap(kuva)
	await _frames(10)
	return n


func _ovi(id: String) -> Dictionary:
	for d in main.mopo_trip.vaala.doors:
		if d.id == id:
			return d
	return {}


func _to_vaala() -> void:
	if main._in_vaala and main.mopo_trip.active:
		return
	main._start_mopo()
	await _frames(10)
	var mp: CharacterBody3D = main.mopo_trip.mopo
	mp.position = main.mopo_trip.vaala.siitari_park + Vector3(0, 0.5, 0)
	for i in 10:
		await get_tree().physics_frame
	main.mopo_trip.stop()
	main._on_mopo_arrived()
	await _frames(20)
	main._on_siitari("lahde")
	await _frames(30)


## Mopo kämpän oven eteen (Vaalassa ajossa).
func _mopo_ovelle(id: String) -> void:
	var d := _ovi(id)
	if d.is_empty():
		return
	var mp: CharacterBody3D = main.mopo_trip.mopo
	mp.position = (d.pos as Vector3) + (d.out as Vector3) * 2.0 + Vector3(0, 0.6, 0)
	mp.speed = 0.0
	for i in 10:
		await get_tree().physics_frame


func _luku(id: String) -> Dictionary:
	for ch in main.quests.CHAPTERS:
		if ch.id == id:
			return ch
	return {}


func run() -> void:
	var t0 := 0.0
	while (main.state != "ulkona" or main.cutscene.busy) and t0 < 60.0:
		await get_tree().create_timer(0.1).timeout
		t0 += 0.1
	var lahteet = main.quests.tarina.lahteet
	main.quests = Quests.new()
	main.quests.tarina.lahteet = lahteet
	main.tilat.firsts = []
	_t().aseta_lippu("mopo_avaimet")
	_t().nosta_naytos(2)
	var ko = _ko()
	_ok(ko != null and not main._kajaani_testi, "osa ladattu, testin Kajaani-ohitus pois")
	# Jaettu testitallennus voi sisältää kesken katkenneen ajon kämpän ja kalusteet: osa alusta (tyhjä tallennus).
	if ko != null:
		ko.load_from(ConfigFile.new())

	# --- Kajaanin lukko näytöksessä II ---
	_ok(not main._kajaani_auki(), "Kajaani kiinni näytöksessä II")
	main._msg.text = ""
	main._juna_laituri("kajaani")
	_ok(main._msg.text == main.KAJAANI_KIINNI and main._juna_lippu != "kajaani", "juna Kajaaniin estetty ('%s')" % main._msg.text.left(40))
	main._msg.text = ""
	main._bussi_pysakki("kajaani")
	_ok(main._msg.text == main.KAJAANI_KIINNI and main._menu_mode != "bussi", "linja-auto Kajaaniin estetty")
	main._msg.text = ""
	main._taxi_retki("kajaani")
	_ok(main._msg.text == main.KAJAANI_KIINNI and main.state == "ulkona", "taksiretki Kajaaniin estetty")
	_ok(not "lampi" in main.KAJAANIN_RETKET and "paltaniemi" in main.KAJAANIN_RETKET, "muut retket auki näytöksessä II")
	# V-262: lukko näkyy jo taksin valikossa (harmaana syyllä), ja Pitkän Tanelin taksi on Kajaanissa eli lukossa.
	var tos := {}
	for o in main._talk_options("taksi"):
		tos[o.id] = o
	var kr: Dictionary = tos.get("retki_kajaani", {})
	var tn: Dictionary = tos.get("taneli", {})
	_ok(not kr.is_empty() and not kr.enabled and String(kr.reason).begins_with("Kajaaniin") and (tn.is_empty() or not tn.enabled),
		"taksin valikko: Kajaanin retki ja Pitkä Taneli harmaana (%s, %s)" % [kr.get("reason", "-"), tn.get("reason", "ei tolpalla")])
	main._msg.text = ""
	main._on_taxi_choice("taneli")
	_ok(main._msg.text == main.KAJAANI_KIINNI and main.state == "ulkona", "Pitkän Tanelin taksi estetty")

	# --- Kuumuus (rikos/kuumuus.gd): myynti nostaa, hiljainen päivä laskee, Riskit-sivulla mittari ---
	var kuu = main.rikos_osa("kuumuus")
	var k0: float = _t().arvo("kuumuus")
	kuu.on_event("myynti", {})
	var osiot: Array = main._rikos_riskit().filter(func(d: Dictionary) -> bool: return d.otsikko == "Kuumuus")
	_ok(is_equal_approx(_t().arvo("kuumuus"), k0 + 4.0) and osiot.size() == 1 and osiot[0].has("mittari"),
		"kuumuus: myynti +4 ja Riskit-sivulla mittari (%.0f)" % _t().arvo("kuumuus"))
	kuu.kuuma_day = main.day - 2
	kuu.aamu(false)
	_ok(is_equal_approx(_t().arvo("kuumuus"), k0 + 1.0), "kuumuus: hiljainen päivä -3 (%.0f)" % _t().arvo("kuumuus"))
	_t().muuta("kuumuus", -float(_t().arvo("kuumuus")))

	# --- Tarjoukset vasta luvun 4 jälkeen ---
	main.money = 400.0
	_t().muuta("luottamus", 40.0)
	_ok(not ko.tarjolla() and not "kamppa_kysy" in _ids("santtu"), "ei tarjousta ennen lukua 4")
	for f in ["siitari", "lava", "mopokisa_voitto", "helena_tavattu", "talbot_maalattu", "turnajaiset"]:
		main.tilat.first(f, 0.0)
	_t().aseta_lippu("tyokkari_kortti")
	_ok(ko.tarjolla() and "kamppa_kysy" in _ids("santtu"), "luku 4 tehty: Santulta voi kysyä kämppää")
	var luku6 := _luku("luku_kamppa")
	_ok(not luku6.is_empty() and luku6.title == "6. Oma kämppä", "luku 6 päiväkirjassa")
	# Santun suositus vaatii luottamuksen 60; Kaisuan emäntä suosittelee, jos talkooruoasta puhuttiin totta.
	ko.choose("kamppa_kysy")
	_ok(ko.suositus == "", "luottamus 40: ei suositusta")
	_t().aseta_lippu("emanta_totuus")
	ko.choose("kamppa_kysy")
	_ok(ko.suositus == "emanta" and "kamppa_kiertotie" in _ids("santtu"), "emännän suositus (talkooruoasta totta)")
	ko.suositus = ""
	_t().muuta("luottamus", 25.0)
	ko.choose("kamppa_kysy")
	_ok(ko.suositus == "santtu" and "kamppa_kiertotie" in _ids("santtu"), "luottamus 65: Kiertotie tarjolla")
	main.money = 100.0
	_ok(not _opt("santtu", "kamppa_kiertotie").get("enabled", true), "100 mk: vuokraus estetty (takuu + viikko 210 mk)")
	main.money = 300.0
	ko.choose("kamppa_kiertotie")
	main._talk_box.close()
	_ok(ko.kamppa == "kiertotie" and is_equal_approx(main.money, 90.0) and _t().lippu("kamppa_avain") and not ko.koti(),
		"Kiertotie vuokrattu: rahaa %.0f, maksettu päivään %d (päivä %d)" % [main.money, ko.maksettu_asti, main.day])
	_ok((ko.maksettu_asti - 1) % 7 == 0 and ko.maksettu_asti - main.day >= 4, "ensimmäinen veloitus maanantaina vähintään 4 pv päästä")

	# --- Vaala: ovet ---
	await _to_vaala()
	_ok(main._in_vaala and main.state == "ulkona", "Vaalassa (%s)" % main.state)
	var dk := _ovi("kamppa_kiertotie")
	var da := _ovi("kamppa_asema")
	_ok(not dk.is_empty() and not da.is_empty(), "kämppien ovet Vaalan ovilistassa")
	_ok(not main.mopo_trip.door_hidden.call("kamppa_kiertotie") and main.mopo_trip.door_hidden.call("kamppa_asema"),
		"vain oman kämpän ovi näkyy")
	if not dk.is_empty():
		var g: Vector3 = main.mopo_trip.to_global(dk.pos)
		await _snap_at("ovi_kiertotie", g + (dk.out as Vector3) * 7.0 + Vector3(2.0, 2.6, 0.0), g + Vector3(0, 1.2, 0))
	if not da.is_empty():
		var ga: Vector3 = main.mopo_trip.to_global(da.pos)
		await _snap_at("ovi_asema", ga + (da.out as Vector3) * 7.0 + Vector3(0.0, 2.6, 2.0), ga + Vector3(0, 1.4, 0))

	# --- Muuttopäivä ---
	await _mopo_ovelle("kamppa_kiertotie")
	var kello0: float = main.clock_min
	main._on_vaala_door("kamppa_kiertotie")
	await _frames(2)
	_ok(main.state == "cutscene" and main.cutscene.busy, "muuttopäivän kohtaus alkoi (%s)" % main.state)
	var ruutuja := await _odota_kohtaus("muutto", 420)
	_ok(main.state == "in_kamppa" and ko.koti() and ko.kalusteet.nojatuoli and _t().lippu("kamppa_muutto"),
		"muutto tehty: tila %s, koti %s, nojatuoli %s (%d ruutua)" % [main.state, ko.koti(), ko.kalusteet.nojatuoli, ruutuja])
	_ok(main.endings.counts.has("oma_kamppa"), "legendaarinen hetki Oma kämppä")
	_ok(fmod(main.clock_min - kello0 + 1440.0, 1440.0) >= 119.0, "muutto vei kaksi tuntia")
	var ki = main.kamppa_int
	_ok(ki != null and ki.active and ki.variant == "kiertotie", "kämpän sisätila: Kiertotie")
	_ok(ki.spots.has("nojatuoli") and ki.spots.has("sanky") and ki.spots.has("puhelin") and not ki.spots.has("jaakaappi"),
		"toimintopisteet: nojatuoli, sänky (patja), puhelin; ei jääkaappia (%s)" % [ki.spots.keys()])
	await _frames(20)
	await _snap("kiertotie")

	# --- Kalusteet ---
	main._on_kamppa_exited()
	await _frames(10)
	_ok(main.state == "ulkona" and main._in_vaala, "ulos kämpästä (%s)" % main.state)
	_ok("kamppa_sanky" in _ids("santtu"), "Santulta voi kysyä sänkyä")
	ko.choose("kamppa_sanky")
	main._talk_box.close()
	_ok(ko.kalusteet.sanky, "sänky Santun vintiltä (Talbot valmis)")
	main._shop_vaala = true
	main._shop_vaala_id = "kmarket"
	_ok("kamppa_taulu" in _ids("kauppias"), "K-Marketin ilmoitustaulu")
	ko.choose("kamppa_taulu")
	main.money = 100.0
	_ok("kamppa_jaakaappi" in _ids("kauppias") and "kamppa_poyta" in _ids("kauppias"), "ilmoitustaululta jääkaappi ja pöytä")
	ko.choose("kamppa_jaakaappi")
	ko.choose("kamppa_poyta")
	main._talk_box.close()
	main._shop_vaala = false
	_ok(ko.kalusteet.jaakaappi and ko.kalusteet.poyta and is_equal_approx(main.money, 55.0) and _t().lippu("kamppa_kalusteet"),
		"kalusteet ostettu (rahaa %.0f)" % main.money)
	main._kamppa_ovi()
	await _frames(20)
	_ok(main.state == "in_kamppa" and ki.spots.has("jaakaappi"), "sisällä: jääkaappi toimintopisteenä")
	await _snap("kalustettu")
	main._on_kamppa_acted("jaakaappi")
	_ok("voileivät" in main._msg.text, "jääkaapista voileivät")
	main._on_kamppa_acted("nojatuoli")
	_ok("nojatuoli" in main._msg.text, "nojatuolissa istutaan")

	# --- Nukkuminen ja herätys kämpästä ---
	var paiva0: int = main.day
	main._on_kamppa_acted("sanky")
	await _frames(30)
	var mpd: float = (main.mopo_trip.mopo.position - ((dk.pos as Vector3) + (dk.out as Vector3) * 1.5)).length() if not dk.is_empty() else -1.0
	_ok(main.day == paiva0 + 1 and main.state == "in_kamppa" and ki.active, "herätys kämpästä: päivä %d, tila %s" % [main.day, main.state])
	_ok(mpd >= 0.0 and mpd < 3.0, "mopo kämpän pihassa (%.1f m)" % mpd)
	await _snap("aamu")
	main._on_kamppa_exited()
	await _frames(20)
	_ok(main.state == "ulkona" and main._in_vaala, "aamulla ulos Vaalaan")

	# --- Maanantain vuokra ja häätö ---
	main.money = 100.0
	main.day = ko.maksettu_asti - 1
	var asti0: int = ko.maksettu_asti
	main._kamppa_ovi()
	await _frames(10)
	main._on_kamppa_acted("sanky")
	await _frames(30)
	_ok(is_equal_approx(main.money, 40.0) and ko.rastit == 0 and ko.maksettu_asti == asti0 + 7 and ko.koti(),
		"maanantai: vuokra 60 mk maksettu (rahaa %.0f, rästit %d)" % [main.money, ko.rastit])
	main.money = 10.0
	main.day = ko.maksettu_asti - 1
	main._on_kamppa_acted("sanky")
	await _frames(30)
	_ok(ko.rastit == 1 and ko.koti() and main.state == "in_kamppa", "maksamatta kerran: varoitus, kämppä pysyy")
	main.money = 10.0
	main.day = ko.maksettu_asti - 1
	_ok(ko.haato_huomenna(), "häätö tulossa huomenna")
	main._on_kamppa_acted("sanky")
	await _frames(30)
	_ok(ko.kamppa == "" and not ko.koti() and main.state == "ulkona" and not main._in_vaala and _t().lippu("kamppa_haato"),
		"toinen maksamatta: häätö, herätys Paapelista (tila %s, Vaalassa %s)" % [main.state, main._in_vaala])

	# --- Gasthausin huone ---
	main.money = 100.0
	_ok("kamppa_gasthaus" in _ids("gasthaus"), "Gasthausin emäntä vuokraa huoneen")
	ko.choose("kamppa_gasthaus")
	main._talk_box.close()
	_ok(ko.kamppa == "gasthaus" and is_equal_approx(main.money, 60.0) and "kamppa_huone" in _ids("gasthaus"), "huone vuokrattu (40 mk)")
	await _to_vaala()
	await _mopo_ovelle("gasthaus")
	ko.choose("kamppa_huone")
	await _odota_kohtaus()
	_ok(main.state == "in_kamppa" and ki.variant == "gasthaus" and ki.spots.has("sanky"), "Gasthausin huone sisältä (%s)" % main.state)
	await _frames(20)
	await _snap("gasthaus")
	main._on_kamppa_exited()
	await _frames(10)
	ko.choose("kamppa_pois")
	_ok(ko.kamppa == "gasthaus", "poismuutto kysyy ensin vahvistuksen")
	var pois_o: Array = []
	ko._pois_rivit(pois_o, "")
	_ok(pois_o.size() == 2 and pois_o[0].id == "kamppa_jaan", "peruminen on ensimmäisenä")
	ko.choose("kamppa_jaan")
	_ok(ko.kamppa == "gasthaus", "peruttu: huone jää")
	ko.choose("kamppa_pois")
	ko.choose("kamppa_pois_varma")
	main._talk_box.close()
	_ok(ko.kamppa == "", "huone luovutettu")

	# --- Aseman yläkerta ja ratsia ---
	_ok(not "kamppa_asema" in _ids("mopopojat"), "mopopojat ei tarjoa ilman ehtoa")
	ko.myyty = 5
	_ok("kamppa_asema" in _ids("mopopojat") and main._talk_hello("mopopojat") == ko.MOPOPOJAT_HELLO, "myyty 5: mopopojat tarjoaa aseman yläkerran")
	ko.choose("kamppa_asema")
	main._talk_box.close()
	_ok(ko.kamppa == "asema" and not main.mopo_trip.door_hidden.call("kamppa_asema"), "aseman yläkerta, ovi näkyy")
	await _mopo_ovelle("kamppa_asema")
	main._on_vaala_door("kamppa_asema")
	await _odota_kohtaus()
	_ok(main.state == "in_kamppa" and ki.variant == "asema" and ki.spots.has("laatikot"), "aseman yläkerta sisältä")
	await _frames(20)
	await _snap("asema")
	_t().muuta("kuumuus", 80.0 - float(_t().arvo("kuumuus")))
	var paiva1: int = main.day
	main._on_kamppa_acted("sanky")
	await _odota_kohtaus()
	_ok(ko.kamppa == "" and ko.ratsattu and _t().lippu("kamppa_ratsattu") and main.day == paiva1 + 1,
		"kuumuus 80: ratsia, PIDÄTETTY, kämppä meni (päivä %d)" % main.day)
	_t().muuta("kuumuus", -float(_t().arvo("kuumuus")))

	# --- Kiertotie uudestaan: lauantaisauna, soitot, vierailu, Kajaani, WASTED ---
	main.money = 300.0
	ko.choose("kamppa_kiertotie")
	main._talk_box.close()
	await _to_vaala()
	await _mopo_ovelle("kamppa_kiertotie")
	main._kamppa_ovi()
	await _odota_kohtaus()
	_ok(ko.koti() and main.state == "in_kamppa", "takaisin Kiertotielle")
	main._on_kamppa_exited()
	await _frames(10)
	while (main.day - 1) % 7 != 5:
		main.day += 1
	var l0: float = _t().arvo("luottamus")
	var ls: String = ko.lauantaisauna()
	_ok(ls != "" and _t().arvo("luottamus") > l0 and ko.lauantaisauna() == "", "lauantaisauna: luottamus +%.0f kerran" % (_t().arvo("luottamus") - l0))
	main.day += 6  # perjantai
	main._kamppa_ovi()
	await _frames(10)
	_ok(ko.puhelu == "santtu", "perjantaina Santtu soittaa (%s)" % ko.puhelu)
	main._on_kamppa_acted("puhelin")
	await _frames(6)
	_ok(main._talk_who == "puhelin_santtu", "puhelu: Santtu (%s)" % main._talk_who)
	main._talk_box.close()
	main._on_kamppa_exited()
	await _frames(10)
	# Helenan vierailu (luku 5 kesken: Helena Siitarissa).
	var h = main.rikos_osa("helena")
	h.saunat = 1
	main.clock_min = 19.0 * 60.0
	main.day += 1
	h.kutsu = "kamppa"
	h.kutsu_day = main.day
	# Kämpältä tultiin jalan: Helena odottaa, että pelaaja nousee mopon selkään (helena.gd _tick_kutsu, V-903).
	h._tick_kutsu(main.mopo_trip)
	if main.mopo_trip.on_foot != null:
		_ok(not h.kyydissa and h.kutsu == "kamppa", "Helena odottaa, kunnes noustaan mopon selkään")
		main._mopo_remount()
		h._tick_kutsu(main.mopo_trip)
	_ok(h.kyydissa_kohde("kamppa"), "Helena mopon takana kämpille")
	var hm0: float = _t().arvo("helena")
	main._kamppa_ovi()
	await _frames(30)
	_ok(not h.kyydissa and is_equal_approx(_t().arvo("helena"), hm0 + 5.0) and _t().lippu("helena_kamppa"),
		"Helenan vierailu Kiertotiellä: +5 (%.0f)" % _t().arvo("helena"))
	await _snap("vierailu")
	main._on_kamppa_exited()
	await _frames(10)
	# Helena soittaa Kajaanista, kun luku 5 on tehty.
	main.rikos_osa("helena").lupaa()
	main._talk_box.close()
	_ok(not ko.helena_soittaa(), "lupausiltana Helena on vielä Vaalassa, puhelin ei soi")
	main.day += 1
	main._kamppa_ovi()
	await _frames(10)
	_ok(ko.puhelu == "helena", "Helena soittaa (%s)" % ko.puhelu)
	main._on_kamppa_acted("puhelin")
	await _frames(6)
	_ok(main._talk_who == "puhelin_helena" and "kamppa_helena_tuun" in _ids("puhelin_helena"), "puhelu: Helena")
	await _snap("puhelin")
	ko.choose("kamppa_helena_tuun")
	await _frames(4)
	_ok(_t().lippu("kajaani_auki") and _t().naytos == 3 and main._kajaani_auki(), "Kajaani auki: näytös %d" % _t().naytos)
	_ok(main.quests.luku_tehty(luku6, main.tilat.firsts, main.quest_flag), "luku 6 tehty")
	main._talk_box.close()
	main._on_kamppa_exited()
	await _frames(10)
	# Vaimo soittaa kerran, aikaisintaan seuraavana päivänä.
	main._kamppa_ovi()
	await _frames(10)
	_ok(ko.puhelu == "", "vaimo ei soita samana päivänä (%s)" % ko.puhelu)
	main._on_kamppa_exited()
	await _frames(10)
	main.day += 1
	main._kamppa_ovi()
	await _frames(10)
	_ok(ko.puhelu == "vaimo", "seuraavana päivänä vaimo soittaa (%s)" % ko.puhelu)
	main._on_kamppa_acted("puhelin")
	await _frames(6)
	_ok(main._talk_who == "puhelin_vaimo" and "kamppa_vaimo" in _ids("puhelin_vaimo") and main._talk_hello("puhelin_vaimo") == ko.VAIMO_HELLO,
		"puhelu: tuttu ääni (ei temppuja: Santun antama numero)")
	ko.choose("kamppa_vaimo")
	main._talk_box.close()
	await _frames(4)
	_ok(_t().lippu("vaimo_normipaiva") and ko.vaimo_soitti and ko.tarkista_puhelu() == "", "\"Ihan normipäivää\": lippu, ei toista soittoa")
	main._on_kamppa_exited()
	await _frames(10)
	# Sammuminen Vaalassa, kämpässä ja mopon alle jääminen: herätys kämpästä.
	var paiva2: int = main.day
	main._pass_out()
	await _frames(30)
	_ok(main.day == paiva2 + 1 and main.state == "in_kamppa", "sammuminen Vaalassa: herätys kämpästä (%s)" % main.state)
	main._pass_out()
	await _frames(30)
	_ok(main.day == paiva2 + 2 and main.state == "in_kamppa" and main._in_vaala, "sammuminen kämpän lattialle: herätys kämpästä (%s)" % main.state)
	# V-266: Vaalan apteekki ja urheilutalo kuuluvat yön tiloihin; sammuminen sulkee sisätilan ja herättää kämpästä.
	for paikka in ["apteekki", "urheilutalo"]:
		main._on_kamppa_exited()
		await _frames(10)
		var sisa: Node3D = main.apteekki_int if paikka == "apteekki" else main.urheilutalo_int
		main.clock_min = 20.5 * 60.0  # disko on auki 19–23 (OPEN_HOURS), muuten valvoja ajaa ulos heti
		if paikka == "apteekki":
			main._enter_apteekki()
		else:
			main._enter_urheilutalo()
		await _frames(10)
		_ok(main.state == "in_" + paikka and main.state in main.NIGHT_STATES and sisa.active,
			"%s: yön tila (tila %s, sisällä %s)" % [paikka, main.state, sisa.active])
		var pv: int = main.day
		main._pass_out()
		await _frames(30)
		_ok(main.day == pv + 1 and main.state == "in_kamppa" and not sisa.active and main.kamppa_int.active,
			"sammuminen: %s kiinni, herätys kämpästä (tila %s, päivä %d)" % [paikka, main.state, main.day])
	# V-263: häviö (yliannos) Vaalan sisätilassa: apteekki kiinni välianimaation jälkeen, herätys kämpästä.
	main._on_kamppa_exited()
	await _frames(10)
	main.clock_min = 12.0 * 60.0
	main._enter_apteekki()
	await _frames(10)
	var pv5: int = main.day
	main._lose("Testi: yliannos apteekissa.", "yliannos")
	await _odota_kohtaus()
	_ok(main.day == pv5 + 1 and main.state == "in_kamppa" and not main.apteekki_int.active,
		"häviö apteekissa: apteekki kiinni, herätys kämpästä (tila %s, apteekki auki %s)" % [main.state, main.apteekki_int.active])
	main._on_kamppa_exited()
	await _frames(10)
	var paiva4: int = main.day
	main._on_mopo_killed("car", "Testi: auto ajoi päälle.")
	await _odota_kohtaus()
	_ok(main.day == paiva4 + 1 and main.state == "in_kamppa", "mopon alle Vaalassa: herätys kämpästä (%s)" % main.state)
	main._on_kamppa_exited()
	await _frames(10)
	main.mopo_trip.stop()
	main._mopo_end_quiet()
	await _frames(10)
	var paiva3: int = main.day
	main._lose("Testi: kaaduit.")
	await _odota_kohtaus("wasted", 700)
	_ok(main.day == paiva3 + 1 and main.state == "in_kamppa", "WASTED: herätys kämpästä (tila %s, päivä %d)" % [main.state, main.day])
	_ok(not _kavelija_kuvassa, "WASTED: kämpän kävelijä piilossa herätyskohtauksessa (ei kahta pelaajaa)")
	_ok(main.kamppa_int.walker.visible, "WASTED: kävelijä näkyy taas kämpässä kohtauksen jälkeen")

	# Tallennuksen jatko: kämppä kotina = peli jatkuu kämpästä, ei mökin pihasta.
	main._on_kamppa_exited()
	await _frames(10)
	main.mopo_trip.stop()
	main._mopo_end_quiet()
	main.state = "ulkona"
	main._in_vaala = false
	await _frames(10)
	main._resume_at_mokki()
	await _frames(20)
	_ok(main.state == "in_kamppa" and main._in_vaala and main.kamppa_int.active, "tallennuksen jatko kämpästä (%s)" % main.state)

	# --- Tallennus ---
	var cfg := ConfigFile.new()
	ko.save_to(cfg)
	var k2 = Kamppa.new()
	k2.game = main
	k2.load_from(cfg)
	_ok(k2.kamppa == "kiertotie" and k2.muutto and k2.kalusteet.jaakaappi and k2.ratsattu and k2.maksettu_asti == ko.maksettu_asti
		and k2.vaimo_soitti and k2.kajaani_day == ko.kajaani_day, "tallennus ja lataus")
	print("TK luku 6: %s" % [main.quests.CHAPTERS.filter(func(c: Dictionary) -> bool: return c.id == "luku_kamppa")[0].steps.map(
		func(st: Dictionary) -> String: return "%s %s" % [st.id, main.quests.check(st.done, main.tilat.firsts, main.quest_flag)])])
	print("TK valmis, vikoja %d" % vikoja)
