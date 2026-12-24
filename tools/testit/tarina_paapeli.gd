extends Node
## Näytös I Paapeli alusta mopon avaimiin (#167, docs/tarinarunko.md). Ajo: aja.sh scene tarina_paapeli
## Uudesta pelistä luvut 1. Arki, 2. Kaisua ja 3. Tynnyrisauna vaihe kerrallaan: ensikerrat ja liput asetetaan suoraan
## (pelin omat kohtaukset testaavat tarina_arki, kaisua_luku2, tynnyri_*), ja joka vaiheen jälkeen tarkistetaan
## pääpolun avoin vaihe, päiväkirjan näkyvät luvut ja avainten ehto (aina "luvut", vaikka luottamus olisi täynnä).
## Lopuksi luottamus 49 -> Santun "Melekein", 50 -> avaimet, näytös 2, mopo auki, Vaala päiväkirjaan ja tallennus.
## Tasapaino: tyypillinen peli oikeilla main._luottamus-syillä päivä päivältä; avainten päivä tulostetaan ja tarkistetaan (tavoite 5–7).
## Rahat (V-251): sama tyypillinen peli ja ahkera peli markkoina pelin omista hinnoista ja Kaisuan peltojen pinta-aloista;
## tyypillisen loppusaldo tarkistetaan näytöksen II ensimmäisiä menoja (akku, viikko majapaikassa) vasten, ahkeran tulostetaan.
## Rivit TP, viat TESTI VIKA.

const Quests := preload("res://scripts/quests.gd")
const Mokki := preload("res://scripts/mokki.gd")
const TynnyriSauna := preload("res://scripts/tynnyrisauna.gd")
const Luottamus := preload("res://scripts/luottamus.gd")
const Kaisua := preload("res://scripts/kaisua.gd")
const Tila := preload("res://scripts/kaisua_tila.gd")
const Terva := preload("res://scripts/tervahauta_game.gd")
const KalleKeikka := preload("res://scripts/kalle_keikka.gd")
const KauppaAuto := preload("res://scripts/kauppa_auto.gd")
const Kamppa := preload("res://scripts/rikos/kamppa.gd")
const Amikset := preload("res://scripts/rikos/amikset.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("TP OK " + t)
	else:
		_vika(t)


func _t():
	return main.quests.tarina


func _f() -> Array:
	return main.tilat.firsts


func _first(n: String) -> void:
	if not n in main.tilat.firsts:
		main.tilat.firsts.append(n)


## Pääpolun avoin vaihe "luku/vaihe" tai "-".
func _avoin() -> String:
	var a: Array = main.quests.active_step(_f(), main.quest_flag)
	return "-" if a.is_empty() else "%s/%s" % [a[0].id, a[1].id]


## Päiväkirjan luvut (otsikot).
func _luvut() -> Array:
	var d: Dictionary = main.quests.build(_f(), main.quest_flag, [], func(_k: String) -> String: return "", main.day)
	return d.chapters.map(func(c): return c.title)


## Ehto "luvut" niin kauan kuin jokin luku puuttuu, vaikka luottamus olisi täynnä.
func _ehto_luvut(vaihe: String) -> void:
	var l0: float = _t().arvo("luottamus")
	_t().aseta("luottamus", 100.0)
	var e: String = main.quests.mopo_avaimet_ehto(_f(), main.quest_flag)
	_t().aseta("luottamus", l0)
	_ok(e == "luvut" and not main._mopo_auki(), "%s: avainten ehto '%s' (luottamus 100), mopo auki %s" % [vaihe, e, main._mopo_auki()])


func _vaihe(odotus: String, vaihe: String) -> void:
	var a := _avoin()
	print("TP %s: avoin %s, luvut %s" % [vaihe, a, _luvut()])
	_ok(a == odotus, "%s: avoin vaihe %s (odotus %s)" % [vaihe, a, odotus])


func _odota(s: float) -> void:
	await get_tree().create_timer(s).timeout


func run() -> void:
	var t0 := 0.0
	while (main.state != "ulkona" or main.cutscene.busy) and t0 < 60.0:
		await _odota(0.1)
		t0 += 0.1
	main.mokki.ensure_built()
	var firsts0: Array = main.tilat.firsts.duplicate()
	var sauna0: bool = main.mokki.sauna_fixed
	var rev0: Array = main.hommat.reviews.duplicate()
	var tyn = main.tynnyri
	var tyn0 := [tyn.terva, tyn.laudat, tyn.kuljetettu]
	# Uusi peli: ei ensikertoja, tuore tarina, korjaamaton sauna, ei hommapäiviä eikä tynnyrin tarvikkeita.
	var lahteet = main.quests.tarina.lahteet
	main.quests = Quests.new()
	main.quests.tarina.lahteet = lahteet
	main.tilat.firsts = []
	main.mokki.sauna_fixed = false
	main.hommat.reviews = []
	tyn.terva = 0
	tyn.laudat = 0
	tyn.kuljetettu = false
	_ok(_t().naytos == 1 and _t().arvo("luottamus") == 0.0, "uusi peli: näytös %d, luottamus %.0f" % [_t().naytos, _t().arvo("luottamus")])
	_ok(_luvut() == ["1. Arki"], "uusi peli: päiväkirjassa vain 1. Arki %s" % [_luvut()])

	# --- Luku 1 Arki ---
	_vaihe("luku2/santtu", "A1 alku")
	_ehto_luvut("A1")
	_first("santtu")
	_vaihe("luku2/esittely", "A2 Santtu tavattu")
	# Santun ensimmäinen puhe (prologi, arki.gd hello) asettaa molemmat: illan askareet tiedossa ja ohjeet kuultu.
	_t().aseta_lippu("ilta_auki")
	_t().aseta_lippu("ilta_esitelty")
	_vaihe("luku2/sauna", "A3 esittely tehty")
	var avoimet: Array = main.quests.open_steps(_f(), main.quest_flag).map(func(a): return a[1].id)
	_ok(avoimet == ["halko", "kahvi", "kalja", "yo", "hommat", "sauna"], "A3 avoimet ennen saunaa %s" % [avoimet])
	# V-231: hommavihjeen (lappu) jälkeen Santtu kertoo saunavihjeen, ei toista hommavihjettä.
	main.quests.heard["hommat"] = true
	var sv: String = main.quests.hint_for("santtu", _f(), main.quest_flag)
	_ok(sv.contains("savusauna") and main.quests.heard.has("sauna"), "A3 hommavihjeen jälkeen saunavihje: %s" % sv.left(40))
	# V-230: rikkinäisestä saunasta ei puhuta lämpiävänä.
	var rivit: Array = main._sauna_rivit(Mokki.SANTTU_AMBIENT) + main._sauna_rivit(main.MORNING_HEAD.mokki)
	_ok(not main.mokki.sauna_fixed and rivit.all(func(l: String) -> bool: return not "öyly" in l and not "auna" in l),
		"A3 saunarivit piilossa ennen korjausta")
	for n in ["arki_kahvi", "arki_halko", "arki_kalja"]:
		_first(n)
	_t().aseta_lippu("yo_1")  # ensimmäinen yö nukuttu (prologi päättyy)
	main.mokki.sauna_fixed = true
	_vaihe("luku2/loylyt", "A4 sauna korjattu")
	_first("savusauna_loylyt")
	# Löylyt tehty, mutta hommapäivät puuttuvat: luku jatkuu pakollisesta ei_esta-vaiheesta, Kaisua ei aukea.
	_vaihe("luku2/hommat", "A5 löylyt ilman hommapäiviä")
	_ok(not "2. Kaisua" in _luvut(), "A5 Kaisua ei vielä päiväkirjassa %s" % [_luvut()])
	main.hommat.reviews = [{"day": 2, "stars": 4, "text": ""}, {"day": 3, "stars": 2, "text": ""}]
	_vaihe("luku2/hommat", "A6 kaksi hommapäivää")
	main.hommat.reviews.append({"day": 4, "stars": 3, "text": ""})
	_vaihe("luku7/m_kaisua", "A7 Arki tehty")
	# Santun tervehdys antaa Kaisuan vihjeen oikeaa puhepolkua (main._talk_hello) ja merkitsee sen kuulluksi.
	var kv: String = main._talk_hello("santtu")
	_ok(kv.begins_with("Kaisuan isäntä") and main.quests.heard.has("m_kaisua"),
		"A7 Santun tervehdys antaa Kaisuan vihjeen (kuultu %s): %s" % [main.quests.heard.has("m_kaisua"), kv.left(50)])
	_ok(main.quests.luku_tehty(Quests.CHAPTERS[0], _f(), main.quest_flag), "A7 luku 1 tehty (kuisti valinnainen)")
	_ok("2. Kaisua" in _luvut(), "A7 Kaisua päiväkirjassa %s" % [_luvut()])
	_ehto_luvut("A7")

	# --- Luku 2 Kaisua ---
	var heina := ["isanta", "niitto", "karhous", "paalaus", "latoon"]
	var odotus := ["luku7/m_niitto", "luku7/m_karhous", "luku7/m_paalaus", "luku7/m_latoon", "luku7/m_ketju"]
	for i in heina.size():
		_first("maatila_kaisua_" + heina[i])
		_vaihe(odotus[i], "K%d %s" % [i + 1, heina[i]])
	# Raijan paalikauppa on pakollinen, vaikka ei estä: ilman sitä luku ei valmistu.
	_first("maatila_kaisua_puinti")
	_first("maatila_kaisua_kuivuri")
	_vaihe("luku7/m_paalikauppa", "K6 vilja tehty, paalikauppa puuttuu")
	_ok(not main.quests.luku_tehty(Quests.CHAPTERS[1], _f(), main.quest_flag), "K6 luku 2 ei tehty ilman paalikauppaa")
	_ehto_luvut("K6")
	_first("maatila_kaisua_paalikauppa")
	_vaihe("luku_tynnyri/t_alku", "K7 Kaisua tehty")
	_ok("3. Tynnyrisauna" in _luvut(), "K7 Tynnyrisauna päiväkirjassa %s" % [_luvut()])
	# Toinen ketju: pelkkä puinti ei riitä, kevättyöt kokonaan riittävät.
	var ilman_kuivuria: Array = _f().filter(func(x): return x != "maatila_kaisua_kuivuri")
	_ok(not Quests.check(Quests.KETJU_TOINEN, ilman_kuivuria, main.quest_flag), "K8 pelkkä puinti ei ole ketju")
	var kevat: Array = ilman_kuivuria.filter(func(x): return x != "maatila_kaisua_puinti")
	kevat.append_array(["maatila_kaisua_kynto", "maatila_kaisua_kivet", "maatila_kaisua_aestys", "maatila_kaisua_kylvo"])
	_ok(Quests.check(Quests.KETJU_TOINEN, kevat, main.quest_flag), "K8 kevättyöt kokonaan on ketju")
	_ehto_luvut("K7")

	# --- Luku 3 Tynnyrisauna ---
	# Santun vihje oikeaa puhepolkua: tervehdys (main._talk_hello) näyttää vihjeen ja merkitsee t_alku kuulluksi.
	var tv: String = main._talk_hello("santtu")
	_ok(tv == TynnyriSauna.SANTTU_VIHJE and main.quests.heard.has("t_alku"),
		"T1 Santun tervehdys antaa tynnyrivihjeen (kuultu %s): %s" % [main.quests.heard.has("t_alku"), tv.left(50)])
	main.quests.heard["t_alku"] = true  # jatko ei riipu yllä olevasta
	_vaihe("luku_tynnyri/t_kuljetus", "T1 vihje kuultu")
	avoimet = main.quests.open_steps(_f(), main.quest_flag).map(func(a): return a[1].id)
	_ok(avoimet == ["t_terva", "t_laudat", "t_vanteet", "t_kuljetus"], "T1 tarvikkeet missä järjestyksessä tahansa %s" % [avoimet])
	tyn.terva = tyn.TERVA_L
	tyn.laudat = tyn.LAUDAT
	_t().aseta_lippu("kaisua_vanteet")
	_vaihe("luku_tynnyri/t_kuljetus", "T2 tarvikkeet koossa")
	tyn.kuljetettu = true
	_vaihe("luku_tynnyri/t_korjaus", "T3 kuljetettu")
	_t().aseta_lippu("tynnyrisauna_korjattu")
	_vaihe("luku_tynnyri/t_loylyt", "T4 korjattu")
	_ehto_luvut("T4")
	_t().aseta_lippu("tynnyrisauna_tehty")
	_vaihe("-", "T5 ensilöylyt")

	# --- Avaimet ---
	_t().aseta("luottamus", 49.0)
	var e49: String = main.quests.mopo_avaimet_ehto(_f(), main.quest_flag)
	var r49: String = main._santtu_trust_hello()
	_ok(e49 == "luottamus" and r49 == main.SANTTU_MELEKEIN and not main._mopo_auki(), "M1 luottamus 49: ehto '%s', Santtu '%s'" % [e49, r49])
	var d1: Dictionary = main.quests.build(_f(), main.quest_flag, [], func(_k: String) -> String: return "", main.day)
	var vaala1: Array = d1.chapters.filter(func(c): return c.title == "4. Vaala")
	_ok(vaala1.size() == 1 and vaala1[0].rows.size() == 1 and vaala1[0].rows[0][0] == Quests.MOPO_LUKKO_RIVI,
		"M1 Vaala vain lukkorivinä %s" % [vaala1[0].rows if vaala1.size() == 1 else "puuttuu"])
	_t().aseta("luottamus", 50.0)
	var r50: String = main._santtu_trust_hello()
	_ok(r50 == main.SANTTU_AVAIMET and _t().lippu("mopo_avaimet") and _t().naytos == 2 and main._mopo_auki(),
		"M2 luottamus 50: Santtu '%s', näytös %d, mopo auki %s" % [r50, _t().naytos, main._mopo_auki()])
	_ok("4. Vaala" in _luvut(), "M2 Vaala päiväkirjassa %s" % [_luvut()])
	_vaihe("luku3/siitari", "M2 Vaalan ensimmäinen vaihe")
	var r2: String = main._santtu_trust_hello()
	_ok(r2 != main.SANTTU_AVAIMET, "M3 avaimet vain kerran ('%s')" % r2)
	var cfg := ConfigFile.new()
	cfg.load(main.SAVE_PATH)
	var q1 := Quests.new()
	q1.load_from(cfg)
	_ok(q1.tarina.naytos == 2 and q1.tarina.lippu("mopo_avaimet") and q1.tarina.lippu("tynnyrisauna_tehty"),
		"M4 tallennus: näytös %d, avaimet %s" % [q1.tarina.naytos, q1.tarina.lippu("mopo_avaimet")])

	# --- Tasapaino: tyypillinen peli ---
	_tasapaino()
	await _rahat()

	main.tilat.firsts = firsts0
	main.mokki.sauna_fixed = sauna0
	main.hommat.reviews = rev0
	tyn.terva = tyn0[0]
	tyn.laudat = tyn0[1]
	tyn.kuljetettu = tyn0[2]
	print("TP valmis, vikoja %d" % vikoja)
	if vikoja == 0:
		print("TP OK kaikki tarkistukset")


## Tyypillinen näytös I (docs/tarinarunko.md: 5–7 pelipäivää): Santun hommat joka päivä (tähdet alla), savusaunan
## korjaus, Kaisuan heinä- ja viljaketju, totuus emännälle, tervahauta palaa kolme päivää ja rehellistä rahaa (pullot,
## kaupan kassa) joka toinen päivä. Kutsuu main._luottamus, joten määrät ja kertarajat ovat pelin omat.
func _tasapaino() -> void:
	var lahteet = main.quests.tarina.lahteet
	main.quests = Quests.new()
	main.quests.tarina.lahteet = lahteet
	var day0: int = main.day
	var paivat := [
		[],  # 1: saapuminen illalla, esittely
		["tahti_3", "rehellinen_raha"],
		["tahti_4", "saunakorjaus", "tervahauta"],
		["tahti_4", "kaisua:heina", "tervahauta", "rehellinen_raha"],
		["tahti_3", "kaisua:sato", "emanta_totuus", "tervahauta", "tervahauta_mestari"],
		["tahti_4", "rehellinen_raha", "tynnyri_korjaus"],  # tynnyrin kuljetus ja korjaus
		["tahti_4", "tynnyri_loylyt"],  # ensilöylyt
		["tahti_4", "rehellinen_raha"],
		["tahti_4"],
	]
	var avain_pv := 0
	var rivi := ""
	for i in paivat.size():
		main.day = day0 + i
		for s: String in paivat[i]:
			main._luottamus(s.get_slice(":", 0), s.get_slice(":", 1) if ":" in s else "")
		var l: float = _t().arvo("luottamus")
		rivi += "%d:%.0f " % [i + 1, l]
		if avain_pv == 0 and i >= 6 and l >= Luottamus.RAJA_MOPO:
			avain_pv = i + 1
	main.day = day0
	_ok(avain_pv >= 5 and avain_pv <= 7, "tasapaino: avaimet päivänä %d (tavoite 5–7)" % avain_pv)
	print("TP tasapaino: luottamus päivittäin %s; avaimet päivänä %s (tavoite 5–7, luvut valmiit aikaisintaan päivänä 7)" % [
		rivi, avain_pv if avain_pv > 0 else "yli %d" % paivat.size()])


## Kaisuan pellon tulot ketjusta (Kaisua.PAY, oikea pinta-ala): heinä niitosta latoon (paalit niittokypsästä nurmesta),
## vilja puinnista kuivuriin tai kevättyöt kynnöstä kylvöön kivineen.
func _pelto_eur(ala: float, ketju: String) -> float:
	var ha := ala / 10000.0
	match ketju:
		"heina":
			var paalit := floorf(ala * Tila.HAY_PER_M2[Tila.H_VALMIS] / Tila.BALE_HAY)
			return ha * (Kaisua.PAY.niitto + Kaisua.PAY.karhous) + paalit * (Kaisua.PAY.paalaus + Kaisua.PAY.latoon)
		"vilja":
			return ha * Kaisua.PAY.puinti + ala * Tila.GRAIN_PER_M2 * Kaisua.PAY.kuivuri
		"kevat":
			return ha * (Kaisua.PAY.kynto + Kaisua.PAY.aestys + Kaisua.PAY.kylvo) + floorf(ala * Tila.STONE_PER_M2) * Kaisua.PAY.kivi
	return 0.0


## Näytöksen I rahat (V-251, docs/tarinarunko.md "Rahat"). Pakollisia menoja ei ole (Santtu majoittaa, nälkä on vain
## yksi päivän arvotuista tiloista, tynnyrisaunan tarvikkeet tehdään itse), joten saldo on tulot miinus vapaaehtoiset ostot.
## Tyypillinen peli seuraa _tasapainon päiviä: Santun palkkio (vain 5 tähteä = kaikki hommat) joka toinen päivä, terva
## kolmena päivänä 3/4 tynnyristä (viimeisenä päivänä 20 l tynnyrisaunalle), Kotipellon heinät, Tienvarsipellon vilja ja
## Raijan tilaus, sekä kaksi kuutosta ja makkarat kauppa-autosta. Ahkera tekee kaiken: palkkio joka päivä, täysi tynnyri
## kuutena päivänä, Kallen keikat, emännälle valhe, Ojanvarren pimeä keikka tuplana ja Isopellon kevättyöt.
func _rahat() -> void:
	var k = main.mokki.kaisua
	var tw := 0
	while k != null and not k.built and tw < 3000:
		await get_tree().process_frame
		tw += 1
	var ala := {}
	if k != null and k.built:
		for pe in k.pellot:
			ala[pe.field_name()] = pe.area
	_ok(ala.size() == Tila.FIELDS.size(), "rahat: Kaisuan pellot %s" % [ala.keys()])
	if ala.size() != Tila.FIELDS.size():
		return
	var pellot := []
	for n in ala:
		pellot.append("%s %.2f ha" % [n, ala[n] / 10000.0])
	print("TP rahat: pellot %s" % ", ".join(pellot))
	var palkkio: float = main.PEKKA_RIDE_PRICE
	var litra: float = main.TERVA_PRICE
	var tynnyri: float = Terva.BARREL_L
	var koti := _pelto_eur(ala["Kotipelto"], "heina")
	var tienvarsi := _pelto_eur(ala["Tienvarsipelto"], "vilja")
	var raija: float = Kaisua.BALE_PRICE * 4.0
	# Päivät 1–8 kuten _tasapaino: [tulot, harmaat, menot].
	var tyyp := [
		[main.START_MONEY, 0.0, 0.0],
		[palkkio, 0.0, 0.0],
		[0.75 * tynnyri * litra, 0.0, KauppaAuto.MENU.kalja[1]],
		[palkkio + 0.75 * tynnyri * litra + koti, 0.0, KauppaAuto.MENU.makkara[1]],
		[tienvarsi + raija + maxf(0.0, 0.75 * tynnyri - 20.0) * litra, 0.0, 0.0],
		[palkkio, 0.0, KauppaAuto.MENU.kalja[1] + KauppaAuto.MENU.makkara[1]],
		[0.0, 0.0, 0.0],
		[palkkio, 0.0, 0.0],
	]
	var t := _rahat_rivi("tyypillinen", tyyp)
	var kalle := 0.0
	for i in 6:
		kalle += minf(KalleKeikka.PALKKA_ALKU + KalleKeikka.PALKKA_NOUSU * i, KalleKeikka.PALKKA_MAX)
	var pimea := 2.0 * _pelto_eur(ala["Ojanvarsi"], "heina")
	var kevat := _pelto_eur(ala["Isopelto"], "kevat")
	var tynnyri_eur := tynnyri * litra
	var ahk := [
		[main.START_MONEY, 0.0, 0.0],
		[palkkio + tynnyri_eur, kalle / 6.0, 0.0],
		[palkkio + tynnyri_eur, kalle / 6.0, 0.0],
		[palkkio + tynnyri_eur + koti, kalle / 6.0, 0.0],
		[palkkio + (tynnyri - 20.0) * litra + tienvarsi + raija, kalle / 6.0 + 10.0, 0.0],
		[palkkio + tynnyri_eur + kevat, kalle / 6.0 + pimea, 0.0],
		[palkkio + tynnyri_eur, kalle / 6.0, 0.0],
		[palkkio + koti, 0.0, 0.0],  # Kotipelto kasvaa kolmessa päivässä uudelleen niittokypsäksi
	]
	var a := _rahat_rivi("ahkera", ahk)
	print("TP rahat: ketjut: Kotipellon heinät %.0f mk, Tienvarsipellon vilja %.0f mk, Isopellon kevättyöt %.0f mk, Ojanvarren pimeä %.0f mk, Raija %.0f mk, täysi tervahauta %.0f mk, Kallen 6 keikkaa %.0f mk" % [
		koti, tienvarsi, kevat, pimea, raija, tynnyri_eur, kalle])
	var akku: float = Amikset.AKKU_UUSI
	var viikko: float = Kamppa.KAMPAT.gasthaus.vuokra
	var kiertotie: float = Kamppa.KAMPAT.kiertotie.takuu + Kamppa.KAMPAT.kiertotie.vuokra + Kamppa.JAAKAAPPI_HINTA \
		+ Kamppa.POYTA_HINTA
	var auto := 1.0e9
	for m in preload("res://scripts/rikos/oma_auto.gd").AUTOT:
		auto = minf(auto, float(m.hinta))
	print("TP rahat: näytöksen II menot: akku %.0f mk, Gasthaus %.0f mk/vk, Kiertotie kalustettuna %.0f mk, halvin auto %.0f mk" % [
		akku, viikko, kiertotie, auto])
	_ok(t[0] >= akku + viikko, "rahat: tyypillinen rehellinen saldo %.0f mk riittää akkuun ja viikkoon Gasthausissa (%.0f mk)" % [
		t[0], akku + viikko])
	# Yläraja vain tiedoksi (V-251): ahkeran päivien peliaikaa ei ole mitattu, joten kaiken mahtumista päiviin ei tiedetä.
	print("TP rahat: ahkeran saldo %.0f mk (harmaata %.0f mk) = %.1f x halvin auto, %.1f x Kiertotie kalustettuna" % [
		a[0] + a[1], a[1], (a[0] + a[1]) / auto, (a[0] + a[1]) / kiertotie])


## Päivittäinen saldo [tulot, harmaat, menot]-riveistä: tulostaa ja palauttaa [rehellinen saldo, harmaat yhteensä].
func _rahat_rivi(nimi: String, paivat: Array) -> Array:
	var saldo := 0.0
	var harmaa := 0.0
	var ansaittu := -float(main.START_MONEY)  # aloitusraha ei ole ansio
	var menot := 0.0
	var rivi := ""
	for i in paivat.size():
		saldo += paivat[i][0] - paivat[i][2]
		harmaa += paivat[i][1]
		ansaittu += paivat[i][0]
		menot += paivat[i][2]
		rivi += "%d:%.0f " % [i + 1, saldo + harmaa]
	print("TP rahat %s: saldo päivittäin %s; ansaittu rehellisesti %.0f mk, harmaata %.0f mk (tien osuus %.2f), ostot %.0f mk" % [
		nimi, rivi, ansaittu, harmaa, harmaa / maxf(1.0, ansaittu + harmaa), menot])
	return [saldo, harmaa]
