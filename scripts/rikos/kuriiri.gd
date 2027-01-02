extends "res://scripts/rikos/osa.gd"
## Luku 7 Kajaani (#170), huumetie: mopopoikien pomo antaa kuriirikeikan. Mopopojat kertovat tarjouksesta näytöksessä 3
## (lippu kuriiri_kuultu). Pomo on Vaalan apteekin takaoven luukulla klo 7–20 (main.gd _apteekki_taka avaa keskustelun
## "pomo", kun luukulla() on tosi): paketti reppuun, yksi päivässä. Paketti viedään samana päivänä Kajaanin
## linja-autoaseman säilytyslokeroon 14 (sisätilan kohta "lokero", kajaani_acted "linja_lokero"): 150 mk (huumetie),
## kuumuus +6 ja tapahtuma "kuriiri" {keikka} (Helenan tie kuulee keikat). Ensimmäinen keikka menee läpi (lippu kuriiri_1).
## Toisella keikalla Roivaisen moporatsia on varmasti Vaalan päätiellä apteekin ja aseman välissä (main.gd
## _ratsia_kuriiri): Roivainen kysyy paketista, ja kuumuus vähintään 50 = pidätys, muuten kuumuus +5; ohi ajaminen
## kuumuus +10 (tapahtuma "ratsia_ohi"). Kolmannella keikalla lokeroilla odottaa siviilipoliisi ("lokeromies",
## korvanappi ja hohtavat lenkkarit): paketin antaminen = pidätys Kajaanissa, kieltäytyminen tai "Sää oot kyttä." (maine
## +2) päästää lokerolle, ja kirjekuoressa on tarjous kämpästä (lippu kuriiri_kamppa). Epäonnistuminen (pidätys paketin
## kanssa tai viemättä jäänyt paketti seuraavana aamuna): paketti menee ja pomo kirjaa 300 mk velaksi (velka.gd lisaa).
## Vaihe quests.gd luku_kajaani k7_kuriiri, edistyminen "kuriiri". Testi: tools/testit/kajaani_kuriiri.gd (KU).

const B := preload("res://scripts/build.gd")
const Valeostaja := preload("res://scripts/rikos/valeostaja.gd")

const KEIKAT := 3
const PALKKIO := 150  # mk keikalta
const VELKA := 300  # mk viemättä jääneestä paketista
const KUUMUUS_TOIMITUS := 6.0
const KUUMUUS_RAJA := 50.0  # ratsiassa paketin kanssa vähintään tämä = pidätys
const KUUMUUS_PAASTO := 5.0  # Roivainen päästi menemään, mutta naama jäi mieleen
const KUUMUUS_OHI := 10.0  # ratsian ohi paketti tarakalla
const MAINE_TUNNISTUS := 2.0
const LUUKKU := Vector2(7.0 * 60.0, 20.0 * 60.0)  # pomo luukulla (min)
const PAKOTA_VALI := 2000  # ms: ratsian paikan uusi yritys, jos edellinen ei onnistunut

const TARJOUS := "Pomo kysy susta. Sillä ois keikka Kajaaniin, ja maksaa paremmin ku teinit. Koputa apteekin takaoveen."
const POMO_HELLO := "Sää oot se mökkimies. Paketti Kajaanin linja-autoaseman lokeroon. Ei avata, ei kysellä."
const POMO_OTA := "Tänään. Lokeron avain on teipattu pohjaan. Kuori odottaa lokerossa."
const POMO_YKSI := "Yks päivässä. Huomenna uudestaan."
const RATSIA_HELLO := "Iltaa. Roivainen. Puhalletaan. Ja mikäs paketti se tuossa tarakalla on?"
const RATSIA_PAASTO := "\"Synttärilahja vai?\" Roivainen päästää menemään, mutta naama jäi mieleen."
const MIES_HELLO := "Sää oot se Vaalan kuski? Pomo lähetti mut vastaan. Anna se tänne, ei tarvi lokeroa."
const MIES_LAHTEE := "No, lokeroon sitten."
const TOIMITUS := "Lokero 14. Paketti sisään, kirjekuori ulos."
const LAPPU := "Kajaanissa on kämppä valmiina, jos jatkat. –P"
const VELKA_AAMU := "Paketti jäi viemättä. Pomo kirjasi sen velaksi: 300 mk."

## Lokeromies linja-autoaseman hallissa (linja_autoasema_interior.gd: +X-päädyn lokerot, kohta "lokero" niiden edessä):
## seisoo lokeroston kulmalla ja katsoo hallin ovia kohti. Lähtiessä kävelee ovelle ovi1 ja häviää.
const MIES_PAIKKA := Vector3(7.75, 0.0, -0.85)
const MIES_KATSE := Vector3(-0.55, 0.0, 1.0)
const MIES_ULOS := Vector3(4.5, 0.0, 4.4)

var keikat := 0  # toimitetut keikat
var paketti := false  # paketti repussa
var keikka_day := -1  # päivä, jona viimeisin paketti otettiin luukulta
var ratsia_tehty := false  # tämän paketin ratsia käyty (Roivainen kysyi tai ohi ajettiin)
var torjuttu := false  # kolmannen keikan lokeromies torjuttu (lähti)
var menetetty := false  # paketti meni pidätyksessä: velka kirjataan aamulla
var _mies: Node3D
var _mies_body: StaticBody3D
var _mies_lahtee := false
var _pakota_ms := -100000


func _init() -> void:
	talkers = ["pomo", "lokeromies"]


func _t():
	return game.quests.tarina


func _kuumuus() -> float:
	return float(_t().arvo("kuumuus"))


## Pomo luukulla: tarjous kuultu, ei pakettia repussa, keikkoja jäljellä, tänään ei vielä otettu ja kello 7–20.
func luukulla() -> bool:
	return _t().lippu("kuriiri_kuultu") and not paketti and keikat < KEIKAT and keikka_day != game.day \
		and game._between(game.clock_min, LUUKKU)


## Kolmas keikka: lokeromies odottaa, kunnes hänet torjutaan (tai paketti menee).
func _mies_tarvitaan() -> bool:
	return paketti and keikat == KEIKAT - 1 and not torjuttu and keikka_day == game.day


func mies_paikalla() -> bool:
	return _mies != null and is_instance_valid(_mies) and not _mies_lahtee


# --- Puhe ---------------------------------------------------------------------------------------------------------

func hello(who: String) -> String:
	match who:
		"mopopojat":
			if _t().naytos == 3 and not _t().lippu("kuriiri_kuultu"):
				_t().aseta_lippu("kuriiri_kuultu")
				return TARJOUS
		"pomo":
			return POMO_HELLO
		"poliisi":
			if paketti and not ratsia_tehty and game._ratsia_stage == "puhallus":
				return RATSIA_HELLO
		"lokeromies":
			return MIES_HELLO
	return ""


func options(who: String, o: Array) -> void:
	match who:
		"pomo":
			if luukulla():
				o.append(game._opt("kuriiri_ota", "Otan keikan.", true, "", true))
			elif paketti and keikka_day == game.day:
				o.append(game._opt("kuriiri_toinen", "Saisko heti toisenkin?"))
		"lokeromies":
			if paketti and mies_paikalla() and not torjuttu:
				o.append(game._opt("kuriiri_anna", "Anna paketti.", true, "", true))
				o.append(game._opt("kuriiri_ei", "Ei käy. Se menee lokeroon.", true, "", true))
				o.append(game._opt("kuriiri_kytta", "Sää oot kyttä.", true, "", true))
			elif paketti and torjuttu:
				o.append(game._opt("kuriiri_lokeroon", "Paketti lokeroon.", true, "", true))


func choose(id: String) -> bool:
	if id in ["puhalla", "selitys"] and game._talk_who == "poliisi" and paketti and not ratsia_tehty:
		_ratsia_vastaus(id == "selitys")
		return true
	match id:
		"kuriiri_ota":
			_ota()
			return true
		"kuriiri_toinen":
			game._talk_box.reply(POMO_YKSI, [game._opt("lopeta", "Lopeta")], "")
			return true
		"kuriiri_anna":
			_anna_miehelle()
			return true
		"kuriiri_ei", "kuriiri_kytta":
			_torju(id == "kuriiri_kytta")
			return true
		"kuriiri_lokeroon":
			game._talk_box.close()
			_toimita()
			return true
	return false


## Paketti luukulta reppuun. Toisella keikalla ratsia paikalleen heti (tick varmistaa sen myöhemmin uudelleen).
func _ota() -> void:
	paketti = true
	keikka_day = game.day
	ratsia_tehty = false
	torjuttu = false
	_pakota_ms = -100000
	Sfx.nappi("poiminta")
	game._save_game()
	game._talk_box.reply(POMO_OTA, game._talk_options(),
		"Paketti reppuun: Kajaanin linja-autoaseman lokero 14, tänään. Viemättä jäänyt paketti = %d mk velkaa." % VELKA)
	if keikat == 1:
		_pakota_ratsia()


func _pakota_ratsia() -> void:
	_pakota_ms = Time.get_ticks_msec()
	if game.has_method("_ratsia_kuriiri"):
		game._ratsia_kuriiri()


## Ratsia paketti tarakalla: kuumuus vähintään KUUMUUS_RAJA = pidätys (Roivainen ei edes puhalluta), muuten puhallus
## kuten tavallisesti, Roivainen päästää ja kuumuus nousee.
func _ratsia_vastaus(excuse: bool) -> void:
	ratsia_tehty = true
	if _kuumuus() >= KUUMUUS_RAJA:
		game._ratsia_stage = "done"  # _talk_end ei vapauta mopoa
		game._talk_box.close()
		_pidata_ratsiassa()
		return
	var r: Array = game._ratsia_blow(excuse)
	game._rikos_event("kuumuus", {"d": KUUMUUS_PAASTO, "syy": "ratsia paketin kans"})
	game._talk_box.reply("%s %s" % [r[0], RATSIA_PAASTO], game._talk_options(), "%s Kuumuus +%d." % [r[1], int(KUUMUUS_PAASTO)])


## Ratsian puhe suljettiin kesken (Esc, main.gd _talk_end): paketti nähtiin silti. true = hoidettu (main ei puhalluta).
func ratsia_kesken() -> bool:
	if not paketti or ratsia_tehty or game._ratsia_stage != "puhallus":
		return false
	ratsia_tehty = true
	if _kuumuus() >= KUUMUUS_RAJA:
		game._ratsia_stage = "done"
		_pidata_ratsiassa()
		return true
	var r: Array = game._ratsia_blow(false)
	game._rikos_event("kuumuus", {"d": KUUMUUS_PAASTO, "syy": "ratsia paketin kans"})
	game._show_message("Roivainen: \"%s\" %s Kuumuus +%d." % [r[0], RATSIA_PAASTO, int(KUUMUUS_PAASTO)], 5.0)
	game._ratsia_release.call_deferred()
	return true


## Ratsia, paketti tarakalla ja kuumuus vähintään KUUMUUS_RAJA: mopo seis, Roivainen avaa paketin ja pidättää.
func _pidata_ratsiassa() -> void:
	if game.mopo_trip != null and game.mopo_trip.mopo != null:
		game.mopo_trip.mopo.controls_enabled = false
		game.mopo_trip.mopo.speed = 0.0
	if game._ratsia != null and is_instance_valid(game._ratsia):
		game._ratsia.say_wave("Ja tähän ne sitten loppu.")
	game._show_message("Roivainen viiltää teipin auki ja viheltää: \"Nyt lähetään asemalle.\"", 3.0)
	Sfx.play("door_close", -2.0)
	game.get_tree().create_timer(1.8).timeout.connect(func() -> void:
		game._rikos_loppu("pidatys", "Roivaisen ratsia Vaalassa: paketti tarakalla, ja naama oli jo tuttu."))


## Lokeromies on siviilipoliisi: paketti hänelle = pidätys linja-autoasemalla (main.gd _lose: Kajaanin haara).
func _anna_miehelle() -> void:
	game._talk_box.close()
	var w: Node = game.linja_int.walker if game.linja_int != null else null
	if w != null:
		w.controls_enabled = false
		w.velocity = Vector3.ZERO
	if game.linja_int != null:
		game.linja_int.busy = true
	game._show_message("Mies kaivaa virkamerkin takin alta: \"Poliisi. Olet pidätetty.\"", 3.0)
	Sfx.play("door_close", -2.0)
	game.get_tree().create_timer(1.8).timeout.connect(func() -> void:
		game._rikos_loppu("pidatys", "Annoit paketin siviilipoliisille Kajaanin linja-autoasemalla."))


## Kieltäytyminen tai tunnistus: mies painaa korvanappia ja lähtee; paketti menee lokeroon.
func _torju(kytta: bool) -> void:
	torjuttu = true
	var info := "Mies lähti. Lokero 14 on vapaana."
	if kytta:
		game.maine = clampf(game.maine + MAINE_TUNNISTUS, 0.0, 100.0)
		info = "Tunnistit siviilipoliisin. Maine +%d." % int(MAINE_TUNNISTUS)
	game._talk_box.reply("%s (Hän painaa korvanappia ja lähtee kävelemään ovelle.)" % MIES_LAHTEE, game._talk_options(), info)
	_mies_lahde()


## Paketti lokeroon 14: palkkio, kuumuus, tapahtuma ja liput. Kolmannen keikan kuoressa lappu.
func _toimita() -> void:
	paketti = false
	keikat += 1
	game.ansio(PALKKIO, "huume")
	game._rikos_event("kuumuus", {"d": KUUMUUS_TOIMITUS, "syy": "vein paketin"})
	game._rikos_event("kuriiri", {"keikka": keikat})
	if keikat == 1:
		_t().aseta_lippu("kuriiri_1")
	var msg := TOIMITUS
	if keikat >= KEIKAT:
		_t().aseta_lippu("kuriiri_kamppa")
		msg += " Setelien välissä on lappu: \"%s\"" % LAPPU
	Sfx.play("coin", -4.0)
	if game.linja_int != null and game.linja_int.has_method("lokero_toimitus"):
		game.linja_int.lokero_toimitus()
	game._show_message("%s\n+%d mk. Rahaa %s mk. Kuumuus +%d. Keikkoja %d / %d." % [msg, PALKKIO, game._eur(game.money),
		int(KUUMUUS_TOIMITUS), keikat, KEIKAT], 6.0)
	game._save_game()


func kajaani_acted(kind: String) -> bool:
	if kind != "linja_lokero":
		return false
	if not paketti:
		game._show_message("Säilytyslokerot. Ei mitään säilöttävää." if keikat == 0 else
			"Säilytyslokerot. Lokero 14 on lukossa, ja avain on pomolla.", 3.0)
		return true
	if mies_paikalla() and not torjuttu:
		_mies.rotation.y = B.yaw_to(game.linja_int.walker.position - _mies.position)
		game._talk_open("lokeromies", null)
		return true
	_toimita()
	return true


# --- Logiikka ------------------------------------------------------------------------------------------------------

## Vaalassa: toisen keikan ratsia pysyy paikallaan (Siitarista lähtiessä main.gd arpoo ratsian uudelleen).
func tick(_e: bool) -> void:
	if not paketti or keikat != 1 or ratsia_tehty or keikka_day != game.day:
		return
	if game.mopo_trip == null or game.mopo_trip.alue != "vaala" or game.state == "cutscene":
		return
	var ok: bool = game._ratsia != null and is_instance_valid(game._ratsia) and game._ratsia.has_meta("kuriiri")
	if not ok and Time.get_ticks_msec() - _pakota_ms > PAKOTA_VALI:
		_pakota_ratsia()


## Kajaanissa: kolmannen keikan lokeromies halliin ennen kuin pelaaja tulee sisään (halli rakennetaan vasta ovella).
func tick_kajaani(_e: bool) -> void:
	if _mies_tarvitaan():
		_mies_paikalle()
	elif _mies != null and not _mies_lahtee:
		_mies_pois()


func _mies_paikalle() -> void:
	if _mies != null and is_instance_valid(_mies):
		return
	game._ensure_linja_int()
	var li: Node3D = game.linja_int
	_mies = Valeostaja.build_model(li, true)
	_mies.name = "Lokeromies"
	_mies.position = MIES_PAIKKA
	_mies.rotation.y = B.yaw_to(MIES_KATSE)
	_mies.play("Idle", 0.0)
	_mies_body = StaticBody3D.new()
	_mies_body.position = MIES_PAIKKA
	_mies_body.add_child(B.capsule_shape(0.3, 1.4))
	li.add_child(_mies_body)
	if li.has_method("lisaa_puhuja"):
		li.lisaa_puhuja(_mies)
	_mies_lahtee = false


## Lähtö: kupla, kävely ovelle ovi1 ja pois (törmäys pois heti, ettei hän tuki kulkua).
func _mies_lahde() -> void:
	if not mies_paikalla():
		return
	_mies_lahtee = true
	if _mies_body != null and is_instance_valid(_mies_body):
		_mies_body.queue_free()
	_mies_body = null
	var li: Node3D = game.linja_int
	li.say(_mies, MIES_LAHTEE, 2.5)
	var to := MIES_ULOS
	_mies.rotation.y = B.yaw_to(to - _mies.position)
	_mies.play("Walk", 0.2)
	var tw := _mies.create_tween()
	tw.tween_property(_mies, "position", to, _mies.position.distance_to(to) / 1.3)
	tw.tween_callback(_mies_pois)


func _mies_pois() -> void:
	if _mies != null and is_instance_valid(_mies):
		if game.linja_int != null and game.linja_int.has_method("poista_puhuja"):
			game.linja_int.poista_puhuja(_mies)
		_mies.queue_free()
	if _mies_body != null and is_instance_valid(_mies_body):
		_mies_body.queue_free()
	_mies = null
	_mies_body = null
	_mies_lahtee = false


func on_event(ev: String, _data: Dictionary) -> void:
	match ev:
		"pidatys":
			if paketti:
				paketti = false
				menetetty = true
			_mies_pois()
		"ratsia_ohi":
			if paketti and not ratsia_tehty:
				ratsia_tehty = true
				game._rikos_event("kuumuus", {"d": KUUMUUS_OHI, "syy": "ratsia meni läheltä"})
				game._queue_message("Roivainen ehti nähdä paketin tarakalla. Kuumuus +%d." % int(KUUMUUS_OHI), 3.5, 20.0)


## Aamu: pidätyksessä mennyt tai viemättä jäänyt paketti kirjataan velaksi (velka.gd on listassa ennen tätä: eilistä
## korkoa ei lasketa uuteen velkaan).
func aamu(_at_m: bool) -> String:
	_mies_pois()
	if paketti and keikka_day < game.day:
		paketti = false
		menetetty = true
	if not menetetty:
		return ""
	menetetty = false
	var v = game.rikos_osa("velka")
	if v != null:
		v.lisaa(VELKA)
	return VELKA_AAMU


func progress(key: String) -> String:
	if key != "kuriiri":
		return ""
	return "keikat %d / %d" % [keikat, KEIKAT]


func tavarat() -> Array:
	if not paketti:
		return []
	return [["paketti", "Paketti", "Ruskea paketti, jeesusteippiä ristiin ja tussilla 14. Kajaanin linja-autoaseman säilytyslokeroon tänään. Ei avata, ei kysellä."]]


func riskit() -> Dictionary:
	if keikat == 0 and not paketti:
		return {}
	var rivit: Array = []
	if paketti:
		rivit.append("Paketti repussa: lokero 14, Kajaanin linja-autoasema, tänään. Viemättä jäänyt paketti = %d mk velkaa pomolle." % VELKA)
		rivit.append("Ratsiassa paketin kanssa: kuumuus %d tai yli = pidätys." % int(KUUMUUS_RAJA))
	rivit.append("Keikkoja %d / %d, %d mk keikalta." % [keikat, KEIKAT, PALKKIO])
	return {"otsikko": "Kuriiri (pomo, Vaala–Kajaani)", "rivit": rivit}


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("rikos_kuriiri", "tila", {"keikat": keikat, "paketti": int(paketti), "keikka_day": keikka_day,
		"ratsia_tehty": int(ratsia_tehty), "torjuttu": int(torjuttu), "menetetty": int(menetetty)})


func load_from(cfg: ConfigFile) -> void:
	var d := _ints(cfg.get_value("rikos_kuriiri", "tila", {}))
	keikat = d.get("keikat", 0)
	paketti = d.get("paketti", 0) != 0
	keikka_day = d.get("keikka_day", -1)
	ratsia_tehty = d.get("ratsia_tehty", 0) != 0
	torjuttu = d.get("torjuttu", 0) != 0
	menetetty = d.get("menetetty", 0) != 0
	_pakota_ms = -100000
	_mies_pois()
