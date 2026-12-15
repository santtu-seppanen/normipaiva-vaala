extends "res://scripts/rikos/osa.gd"
## Luku 7 Kajaani (#170), harmaa tie: Korpi-Kallen serkku (Video-Kainuun Kimmo) pitää kojua Kauppatorilla. Kallen vinkki,
## kojupäivät ("löytynyttä" tavaraa, ei kysymyksiä), oma pöytä ja osat pilluralli-pojille. Liput: serkku_vinkki,
## serkku_tavattu, koju_paikka, pilluralli_osat. Vaihe quests.gd luku_kajaani k7_koju, edistyminen "koju_paivat".
## Puhujat ovat muiden osien (kalle, videokimmo, pilluralli): tämä osa lisää vain tervehdyksiä ja valintoja. Koju, Kimmo ja
## aukiolo (9–18) ovat rikos/getaway.gd:ssä (kimmo(), koju_solmu(), myyjat(), kimmo_poissa).
##
## Kojupäivä (Kimmon valinta, aloitus 9–16, kerran päivässä): häivytys, pelaaja kojun takana, kello +2 h, harmaa ansio
## (30 mk, oman pöydän jälkeen 45 mk) ja kuumuus +2. Joka kolmas päivä asiakas tunnistaa radionsa (anna takaisin −10 mk tai
## kiellä, kuumuus +5). Kolmannen päivän jälkeen Kimmo tarjoaa oman pöydän (koju_paikka). Vahvistin: Kimmo antaa
## (kerran päivässä), Jarno ottaa illalla parkissa (harmaa 40 mk, kuumuus +5, pilluralli_osat).

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")

const ALKU := Vector2(9 * 60, 16 * 60)  # kojupäivän aloitus (kello +2 h, Kimmo sulkee 18)
const KESTO_MIN := 120.0
const PALKKA := 30.0
const PALKKA_OMA := 45.0
const KUUMUUS_PAIVA := 2.0
const KUUMUUS_KIELTO := 5.0
const KUUMUUS_OSAT := 5.0
const RADIO_HINTA := 10.0
const OSAT_PALKKA := 40.0
const PAIVAT_POYTA := 3

const VINKKI := "Kajaaniin menossa? Serkku pittää torilla kojua, Video-Kainuu. Sano, että Kalle lähetti."
const PALJASTUS := "Kalle soitti. Sää oot se kantaja. Ne sokerit kulki mun pakulla."
const PYYNTO := "Pidä kojua pari tuntia, ku mää haen tavaraa. Ei kuitteja, ei kysymyksiä."
const PYYNTO_OMA := "Mää käyn hakemassa lisää. Myy sää omalta pöydältä sillä aikaa."
const ASIAKAS := "Asiakas: \"Hei, toi radio on mun! Se vietiin autosta viime viikolla.\""
const KIMMO_RADIO := "No voi. Se oli hyvä radio."
const KIELTO := "Asiakas lähtee mutisten. Joku muistaa sun naaman."
const MUTINA := "Joo joo, serkulla. Kyllä mää sun naaman muistan."
const OMA_POYTA := "Ota oma pöytä tosta viereen. Mää tuon tavaran, sää myyt. Puoliks."
const VAHVISTIN := "Pilluralli-pojille ois vahvistin. Kakssataa wattia, löytyny. Vie illalla parkkiin."
const JARNO_EKA := "Oma vahvistin! Nyt Mikon isoveli saa omansa takasin. Mistä tää on? ...Älä kerro."
const JARNO_TAAS := ["Taas löytyny? Kimmolla on kyllä onnea löytämisessä.", "Kakssataa wattia lisää! Volvon takahylly kiittää.",
	"Älä sano mitään. Mää en kysy, sää et kerro."]
const KIMMO_PAIVA := ["Ei kysellä, ei kerrota. Hyvin meni.", "Pakulla käyty. Tässä sun osuus.", "Myit jotain? Hyvä. Huomenna uusiks."]
const ASIAKAS_LOOK := {"shirt": Color(0.5, 0.32, 0.18), "pants": Color(0.24, 0.24, 0.28), "shoes": Color(0.15, 0.12, 0.1),
	"hair": "Hair_Buzzed", "hair_color": Color(0.35, 0.3, 0.25), "beard": true, "height": 1.76, "belly": 0.45}

var paivat := 0  # pidetyt kojupäivät
var koju_day := -1
var osat := 0  # vahvistimia viety Jarnolle
var osat_day := -1  # päivä, jona Kimmo antoi vahvistimen
var vahvistin := false  # repussa, viemättä
var asiakkaat := 0  # asiakastapaukset
var palautettu := 0  # radio annettu takaisin

var _vaihe := ""  # kojupäivän kulku: "" | "pimea" | "kojulla" | "asiakas" | "ratkaistu" | "paluu"
var _seq_id := 0  # käynnissä olevan jakson tunniste (vanhentuneet ajastimet ohitetaan)
var _fade: CanvasLayer
var _fade_rect: ColorRect
var _asiakas: Node3D
var _radio: Node3D
var _poyta: Node3D  # oma pöytä Kimmon kojun vieressä (koju_paikka)
var _poyta_tavarat: Node3D
var _amp: Node3D  # vahvistin pelaajan vasemmassa kädessä
var _paluu_rivi := ""  # Kimmon repliikki paluussa
var _paluu_info := ""


func _init() -> void:
	talkers = []


func _t() -> RefCounted:
	return game.quests.tarina


func _ga() -> Object:
	return game.rikos_osa("getaway")


func _kimmo() -> Node3D:
	var ga := _ga()
	return ga.kimmo() if ga != null else null


func kojulla() -> bool:
	return _vaihe != ""


func oma_poyta() -> bool:
	return _t().lippu("koju_paikka")


## Voiko kojupäivän aloittaa nyt: "" = voi, muuten syy.
func _pida_syy() -> String:
	if koju_day == game.day:
		return "huomenna uudestaan"
	if not game._between(game.clock_min, ALKU):
		return "kojulle 9–16"
	return ""


# --- Puhe ----------------------------------------------------------------------------------------------------

func hello(who: String) -> String:
	match who:
		"kalle":
			if _t().naytos >= 3 and not _t().lippu("serkku_vinkki"):
				_t().aseta_lippu("serkku_vinkki")
				return VINKKI
		"videokimmo":
			var rivi := ""
			if not _t().lippu("serkku_tavattu") and (_t().lippu("serkku_vinkki") or _t().lippu("kalle_keikka")
					or "korpikalle" in game.tilat.firsts):
				_t().aseta_lippu("serkku_tavattu")
				rivi = PALJASTUS
			elif paivat >= PAIVAT_POYTA and not oma_poyta():
				_t().aseta_lippu("koju_paikka")  # varalle, jos kolmannen päivän paluu jäi kesken
				rivi = OMA_POYTA
			if rivi != "":
				var km := _kimmo()
				if km != null:
					km.play("Idle_Talking", 0.3)
			return rivi
	return ""


func options(who: String, o: Array) -> void:
	match who:
		"videokimmo":
			if not _t().lippu("serkku_tavattu"):
				return
			var syy := _pida_syy()
			var teksti := "Myy omalta pöydältä pari tuntia" if oma_poyta() else "Pidä kojua pari tuntia"
			o.append(game._opt("koju_pida", teksti, syy == "", syy, syy == ""))
			if not vahvistin and osat_day != game.day:
				o.append(game._opt("koju_osat", "Onko jotain vietävää?"))
		"pilluralli":
			if vahvistin:
				o.append(game._opt("koju_vahvistin", "Anna vahvistin", true, "", true))


func choose(id: String) -> bool:
	if not id.begins_with("koju_"):
		return false
	match id:
		"koju_pida":
			if _pida_syy() != "":
				game._talk_box.reply("Ei nyt, %s." % _pida_syy(), game._talk_options(), "")
				return true
			var rivi := PYYNTO_OMA if oma_poyta() else PYYNTO
			game._talk_box.reply(rivi, [game._opt("koju_aloita", "Selvä")], "Kello +2 h")
		"koju_aloita":
			game._talk_box.close()
			aloita()
		"koju_osat":
			vahvistin = true
			osat_day = game.day
			Sfx.play("pickup", -4.0)
			game._talk_box.reply(VAHVISTIN, game._talk_options(), "Vahvistin reppuun. Jarno ja porukka ovat parkissa 18–24.")
		"koju_vahvistin":
			vahvistin = false
			osat += 1
			game.ansio(OSAT_PALKKA, "harmaa")
			game._rikos_event("kuumuus", {"d": KUUMUUS_OSAT})
			var eka: bool = not _t().lippu("pilluralli_osat")
			_t().aseta_lippu("pilluralli_osat")
			game.tilat.first("koju_osat", 0.2)
			Sfx.play("coin", -4.0)
			game._talk_box.reply(JARNO_EKA if eka else JARNO_TAAS[(osat - 2) % JARNO_TAAS.size()], game._talk_options(),
				"+%s mk (harmaa). Rahaa %s mk." % [game._eur(OSAT_PALKKA), game._eur(game.money)])
		"koju_radio_anna":
			game.money -= RADIO_HINTA
			palautettu += 1
			_asiakas_lahtee(true)
			_paluu_rivi = KIMMO_RADIO
			_paluu_info = "Radio takaisin omistajalle (−%s mk). Rahaa %s mk." % [game._eur(RADIO_HINTA), game._eur(game.money)]
			game._talk_box.close()
			_paluu()
		"koju_radio_kiella":
			game._rikos_event("kuumuus", {"d": KUUMUUS_KIELTO})
			_vaihe = "ratkaistu"
			game._talk_box.reply(MUTINA, [game._opt("koju_jatka", "Jatka")], KIELTO + " Kuumuus nousi.")
			_asiakas_lahtee(false)
		"koju_jatka":
			game._talk_box.close()
			_paluu()
	return true


# --- Kojupäivä ----------------------------------------------------------------------------------------------

## Häivytys mustaan, pelaaja kojun (tai oman pöydän) taakse, kello +2 h ja palkka; sitten asiakas tai paluu.
func aloita() -> void:
	var k: Node3D = game.kajaani
	var ga := _ga()
	if k == null or ga == null or ga.koju_solmu() == null or kojulla():
		return
	_seq_id += 1
	var id := _seq_id
	_vaihe = "pimea"
	_lukitse(true)
	_feidi(1.0, 0.6)
	await game.get_tree().create_timer(0.7).timeout
	if id != _seq_id:
		return
	koju_day = game.day
	paivat += 1
	var palkka := PALKKA_OMA if oma_poyta() else PALKKA
	game._advance_clock(KESTO_MIN)
	game.ansio(palkka, "harmaa")
	game._rikos_event("kuumuus", {"d": KUUMUUS_PAIVA})
	game.tilat.first("koju_paiva", 0.2)
	ga.kimmo_poissa = true
	_sijoita_taakse()
	var tapaus := paivat % 3 == 0
	if tapaus:
		_asiakas_tulee()
	_vaihe = "kojulla"
	_feidi(0.0, 0.6)
	var info := "Pidit kojua kaksi tuntia. Ei kuitteja, ei kysymyksiä. +%s mk (harmaa), rahaa %s mk." % [
		game._eur(palkka), game._eur(game.money)]
	if paivat < PAIVAT_POYTA:
		info += " Kojupäiviä %d / %d." % [paivat, PAIVAT_POYTA]
	game._show_message(info, 3.5)
	await game.get_tree().create_timer(3.2 if not tapaus else 1.6).timeout
	if id != _seq_id:
		return
	if tapaus:
		asiakkaat += 1
		_vaihe = "asiakas"
		_avaa_asiakas()
		return
	_paluu_rivi = KIMMO_PAIVA[(paivat - 1) % KIMMO_PAIVA.size()]
	_paluu_info = ""
	_paluu()


func _avaa_asiakas() -> void:
	game._talk_open("videokimmo", null, ASIAKAS)
	game._talk_box.open("Asiakas", Color(0.95, 0.75, 0.5), ASIAKAS.trim_prefix("Asiakas: "), [
		game._opt("koju_radio_anna", "Anna radio takaisin (−%s mk)" % game._eur(RADIO_HINTA)),
		game._opt("koju_radio_kiella", "Torilta ostettu, kuitti on serkulla")], "")
	if _asiakas != null:
		_asiakas.play("Idle_Talking", 0.3)


## Kimmo palaa: häivytys, pelaaja kojun eteen, Kimmo paikalleen, ohjaus takaisin ja Kimmon repliikki (kolmannen
## päivän jälkeen oman pöydän tarjous).
func _paluu() -> void:
	if _vaihe == "paluu" or _vaihe == "":
		return
	_seq_id += 1
	var id := _seq_id
	_vaihe = "paluu"
	_feidi(1.0, 0.5)
	await game.get_tree().create_timer(0.6).timeout
	if id != _seq_id:
		return
	_poista_asiakas()
	var ga := _ga()
	if ga != null:
		ga.kimmo_poissa = false
	_sijoita_eteen()
	_feidi(0.0, 0.5)
	await game.get_tree().create_timer(0.5).timeout
	if id != _seq_id:
		return
	_vaihe = ""
	_lukitse(false)
	var rivit: Array = [_paluu_rivi] if _paluu_rivi != "" else []
	if paivat >= PAIVAT_POYTA and not oma_poyta():
		_t().aseta_lippu("koju_paikka")
		rivit.append(OMA_POYTA)
		_paluu_info = (_paluu_info + " " if _paluu_info != "" else "") + "Oma pöytä Kimmon kojun viereen: kojupäivä 45 mk."
	var km := _kimmo()
	if rivit.is_empty() or km == null:
		return
	game._talk_open("videokimmo", km, rivit[0])
	km.play("Idle_Talking", 0.3)
	game._talk_box.say_lines(rivit, game._talk_options(), _paluu_info)


func _lukitse(on: bool) -> void:
	var k: Node3D = game.kajaani
	if k == null:
		return
	k.busy = on
	k.walker.controls_enabled = not on
	if "speed" in k.walker:
		k.walker.speed = 0.0
	if not on:
		k.block_interact()


func _feidi(a: float, sec: float) -> void:
	if _fade == null or not is_instance_valid(_fade):
		_fade = CanvasLayer.new()
		_fade.layer = 90
		game.add_child(_fade)
		_fade_rect = ColorRect.new()
		_fade_rect.color = Color(0, 0, 0, 1)
		_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fade_rect.modulate.a = 0.0
		_fade.add_child(_fade_rect)
	var tw := game.create_tween()
	tw.tween_property(_fade_rect, "modulate:a", a, sec)


## Kojun paikallinen kehys (getaway.gd _koju: +Z = asiakkaan puoli torille, pöytä z −0,1…0,7).
func _koju_tf() -> Transform3D:
	var ga := _ga()
	var n: Node3D = ga.koju_solmu() if ga != null else null
	return n.transform if n != null else Transform3D.IDENTITY


## Pelaajan paikka myyjänä: Kimmon paikka kojun takana tai oman pöydän takana.
func myyjan_paikka() -> Vector3:
	var tf := _koju_tf()
	var x := _poyta_x() if oma_poyta() else 0.0
	return tf * Vector3(x, 0.0, -0.45)


func _sijoita_taakse() -> void:
	var k: Node3D = game.kajaani
	var tf := _koju_tf()
	var p := myyjan_paikka()
	k.walker.position = Vector3(p.x, p.y + _ga().PINTA + 0.05, p.z)
	k.walker.velocity = Vector3.ZERO
	k.walker.rotation.y = B.yaw_to(tf.basis.z)  # kasvot torille


func _sijoita_eteen() -> void:
	var k: Node3D = game.kajaani
	var tf := _koju_tf()
	var p := tf * Vector3(0.9, 0.0, 1.9)
	k.walker.position = Vector3(p.x, p.y + _ga().PINTA + 0.05, p.z)
	k.walker.velocity = Vector3.ZERO
	k.walker.rotation.y = B.yaw_to(-tf.basis.z)  # kasvot kojulle


## Asiakas kojun eteen (3D-hahmo, oikea pöytä) ja radio tiskille.
func _asiakas_tulee() -> void:
	var ga := _ga()
	var n: Node3D = ga.koju_solmu()
	var x := _poyta_x() if oma_poyta() else 0.0
	_asiakas = Looks.make(n.get_parent(), ASIAKAS_LOOK)
	var tf := n.transform
	var p := tf * Vector3(x, 0.0, 1.25)
	var k: Node3D = game.kajaani
	_asiakas.position = Vector3(p.x, k.h(p.x, p.z) + ga.PINTA, p.z)  # jalat asfaltin päälle (getaway.gd _myyja)
	_asiakas.rotation.y = B.yaw_to(-tf.basis.z)
	_asiakas.play("Idle", 0.0)
	_radio = _tee_radio()
	if oma_poyta() and _poyta != null:
		_poyta.add_child(_radio)
		_radio.position = Vector3(0.1, 0.78, 0.15)
	else:
		n.add_child(_radio)
		_radio.position = Vector3(-0.05, 0.93, 0.35)


func _asiakas_lahtee(radio_mukaan: bool) -> void:
	if _asiakas != null and is_instance_valid(_asiakas):
		_asiakas.play("Idle", 0.3)
	if radio_mukaan and _radio != null and is_instance_valid(_radio):
		_radio.visible = false  # radio lähti omistajan mukaan


func _poista_asiakas() -> void:
	if _asiakas != null and is_instance_valid(_asiakas):
		_asiakas.queue_free()
	_asiakas = null
	if _radio != null and is_instance_valid(_radio):
		_radio.queue_free()
	_radio = null


## Kasettiradio: harmaa runko, kaksi kaiutinta edessä (+Z), kasettipesä, viritinasteikko ja kantokahva.
func _tee_radio() -> Node3D:
	var r := Node3D.new()
	var body := Color(0.18, 0.18, 0.2)
	B.mesh(r, B.boxm(Vector3(0.36, 0.17, 0.1)), Vector3(0, 0.085, 0), body)
	B.mesh(r, B.boxm(Vector3(0.36, 0.012, 0.1)), Vector3(0, 0.168, 0), body.lightened(0.25))  # vaalea yläreuna
	for s: float in [-1.0, 1.0]:
		B.mesh(r, B.cyl(0.055, 0.055, 0.012, 16), Vector3(s * 0.12, 0.08, 0.052), Color(0.06, 0.06, 0.07), Vector3(90, 0, 0))
		B.mesh(r, B.cyl(0.018, 0.018, 0.016, 10), Vector3(s * 0.12, 0.08, 0.055), Color(0.55, 0.55, 0.58), Vector3(90, 0, 0))
	B.mesh(r, B.boxm(Vector3(0.1, 0.06, 0.012)), Vector3(0, 0.07, 0.052), Color(0.3, 0.3, 0.33))  # kasettipesä
	B.mesh(r, B.boxm(Vector3(0.14, 0.022, 0.01)), Vector3(0, 0.135, 0.052), Color(0.85, 0.75, 0.35))  # asteikko
	for s: float in [-1.0, 1.0]:
		B.mesh(r, B.boxm(Vector3(0.015, 0.06, 0.015)), Vector3(s * 0.13, 0.2, 0), Color(0.5, 0.5, 0.52))
	B.mesh(r, B.boxm(Vector3(0.275, 0.015, 0.02)), Vector3(0, 0.23, 0), Color(0.5, 0.5, 0.52))  # kahva
	return r


# --- Oma pöytä ja vahvistin ----------------------------------------------------------------------------------

## Oman pöydän sivu kojun paikallisessa X:ssä: se puoli, joka on kauempana Ailin pöydästä.
func _poyta_x() -> float:
	var ga := _ga()
	var n: Node3D = ga.koju_solmu() if ga != null else null
	var aili: Variant = ga._k.get("aili") if ga != null else null
	if n == null or aili == null:
		return 2.4
	var a: Vector3 = n.transform.affine_inverse() * (aili as Node3D).position
	return -2.4 if a.x > 0.0 else 2.4


func _rakenna_poyta() -> void:
	var ga := _ga()
	var n: Node3D = ga.koju_solmu()
	_poyta = Node3D.new()
	_poyta.name = "KojuOmaPoyta"
	n.add_child(_poyta)
	_poyta.position = Vector3(_poyta_x(), 0.0, 0.3)
	var wood := Color(0.6, 0.45, 0.3)
	B.mesh(_poyta, B.boxm(Vector3(1.4, 0.05, 0.7)), Vector3(0, 0.75, 0), wood)
	B.mesh(_poyta, B.boxm(Vector3(1.4, 0.012, 0.7)), Vector3(0, 0.776, 0), wood.lightened(0.15))
	for sx: float in [-0.65, 0.65]:
		for sz: float in [-0.3, 0.3]:
			B.mesh(_poyta, B.boxm(Vector3(0.04, 0.73, 0.04)), Vector3(sx, 0.365, sz), Color(0.3, 0.3, 0.3))
	B.mesh(_poyta, B.boxm(Vector3(1.4, 0.5, 0.02)), Vector3(0, 0.5, 0.36), Color(0.55, 0.2, 0.15))  # etuhelma
	var plate := B.sign_plate(_poyta, "TORIKAMAA", Color(0.95, 0.85, 0.3), Color(0.15, 0.1, 0.05), 0.14, 36, Color(0.3, 0.15, 0.1))
	plate.position = Vector3(0, 0.5, 0.375)
	_poyta_tavarat = Node3D.new()
	_poyta.add_child(_poyta_tavarat)
	# Tavarat: autostereot, kasettipino, kaukosäädin ja pöytälamppu.
	B.mesh(_poyta_tavarat, B.boxm(Vector3(0.18, 0.05, 0.16)), Vector3(-0.45, 0.805, 0.05), Color(0.08, 0.08, 0.09))
	B.mesh(_poyta_tavarat, B.boxm(Vector3(0.16, 0.015, 0.005)), Vector3(-0.45, 0.81, 0.132), Color(0.3, 0.8, 0.4))
	for i in 4:
		B.mesh(_poyta_tavarat, B.boxm(Vector3(0.11, 0.018, 0.07)), Vector3(-0.15, 0.789 + i * 0.019, 0.1),
			[Color(0.9, 0.9, 0.85), Color(0.1, 0.1, 0.1), Color(0.75, 0.15, 0.1), Color(0.1, 0.2, 0.5)][i])
	B.mesh(_poyta_tavarat, B.boxm(Vector3(0.05, 0.02, 0.16)), Vector3(0.45, 0.79, 0.12), Color(0.15, 0.15, 0.16))
	B.mesh(_poyta_tavarat, B.cyl(0.07, 0.07, 0.02, 14), Vector3(0.5, 0.79, -0.15), Color(0.2, 0.2, 0.22))
	B.mesh(_poyta_tavarat, B.cyl(0.012, 0.012, 0.3, 8), Vector3(0.5, 0.94, -0.15), Color(0.6, 0.6, 0.62))
	B.mesh(_poyta_tavarat, B.cyl(0.06, 0.12, 0.12, 14), Vector3(0.5, 1.1, -0.15), Color(0.85, 0.3, 0.2))
	var body := StaticBody3D.new()
	_poyta.add_child(body)
	body.add_child(B.box_shape(Vector3(1.4, 0.8, 0.7), Vector3(0, 0.4, 0)))


## Vahvistin (kantokahvallinen laatikko) roikkuu vasemmasta kädestä kuten kassi oikeasta (Looks.hang_bag peilattuna).
func _tee_amp() -> Node3D:
	var a := Node3D.new()
	var c := Color(0.1, 0.1, 0.11)
	# Origo kahvassa: laatikko roikkuu sen alla.
	B.mesh(a, B.boxm(Vector3(0.1, 0.02, 0.022)), Vector3(0, -0.01, 0), Color(0.3, 0.3, 0.32))
	B.mesh(a, B.boxm(Vector3(0.12, 0.2, 0.3)), Vector3(0, -0.12, 0), c)
	B.mesh(a, B.boxm(Vector3(0.122, 0.012, 0.3)), Vector3(0, -0.026, 0), c.lightened(0.3))
	for sx: float in [-1.0, 1.0]:  # molemmat kyljet: alumiinilaatta, punainen merkki ja kolme nuppia
		B.mesh(a, B.boxm(Vector3(0.004, 0.07, 0.26)), Vector3(sx * 0.061, -0.09, 0), Color(0.72, 0.72, 0.75))
		B.mesh(a, B.boxm(Vector3(0.004, 0.018, 0.07)), Vector3(sx * 0.0635, -0.075, -0.08), Color(0.9, 0.2, 0.15))
		for i in 3:
			B.mesh(a, B.cyl(0.012, 0.012, 0.012, 10), Vector3(sx * 0.066, -0.105, 0.0 + i * 0.045), Color(0.08, 0.08, 0.08), Vector3(0, 0, 90))
		B.mesh(a, B.boxm(Vector3(0.004, 0.035, 0.24)), Vector3(sx * 0.0615, -0.175, 0), Color(0.04, 0.04, 0.045))  # ritilä
	for s: float in [-1.0, 1.0]:
		B.mesh(a, B.boxm(Vector3(0.124, 0.03, 0.02)), Vector3(0, -0.205, s * 0.13), Color(0.05, 0.05, 0.05))  # jalat
	return a


func _amp_tick() -> void:
	var k: Node3D = game.kajaani
	var w: Node3D = k.walker if k != null else null
	var body: Node3D = w.get("_body") if w != null else null
	var nayta: bool = vahvistin and body != null and w.visible and not k.riding
	if not nayta:
		if _amp != null and is_instance_valid(_amp):
			_amp.visible = false
		return
	if _amp == null or not is_instance_valid(_amp) or _amp.get_parent() != body:
		if _amp != null and is_instance_valid(_amp):
			_amp.queue_free()
		_amp = _tee_amp()
		_amp.top_level = true
		body.add_child(_amp)
	_amp.visible = true
	var hand: Vector3 = body.bone_position("hand_l")
	var grip := hand + Vector3(signf(hand.x) * 0.03, -0.05, 0)
	var gb := body.global_basis.orthonormalized()
	_amp.global_transform = Transform3D(gb, body.global_transform * grip)


func tick_kajaani(_e: bool) -> void:
	var k: Node3D = game.kajaani
	if k == null or not k.built:
		return
	var ga := _ga()
	if ga == null or ga.koju_solmu() == null:
		return
	if oma_poyta() and (_poyta == null or not is_instance_valid(_poyta)):
		_rakenna_poyta()
	if _poyta_tavarat != null and is_instance_valid(_poyta_tavarat):
		_poyta_tavarat.visible = ga.myyjat()
	_amp_tick()
	match _vaihe:
		"pimea", "kojulla", "paluu":
			k.walker.controls_enabled = false
			k.busy = true
		"asiakas":
			k.walker.controls_enabled = false
			k.busy = true
			if not game._talk_box.is_open():
				_avaa_asiakas()  # valinta on tehtävä (Esc ei jätä tapausta kesken)
		"ratkaistu":
			k.walker.controls_enabled = false
			k.busy = true
			if not game._talk_box.is_open():
				_paluu()


func tavarat() -> Array:
	if vahvistin:
		return [["vahvistin", "Vahvistin (löytynyt)", "Kakssataa wattia. Jarnon porukalle Raatihuoneentorin parkkiin illalla (18–24)."]]
	return []


func progress(key: String) -> String:
	if key != "koju_paivat":
		return ""
	if oma_poyta():
		return "oma pöytä torilla"
	return "kojupäiviä %d / %d" % [mini(paivat, PAIVAT_POYTA), PAIVAT_POYTA]


func riskit() -> Dictionary:
	if paivat == 0 and osat == 0:
		return {}
	var rivit: Array = ["Kojupäiviä %d, oma pöytä %s." % [paivat, "on" if oma_poyta() else "ei vielä"]]
	if asiakkaat > 0:
		rivit.append("Asiakas tunnisti tavaransa %d kertaa." % asiakkaat)
	if osat > 0:
		rivit.append("Vahvistimia pilluralli-pojille %d." % osat)
	return {"otsikko": "Serkun koju", "rivit": rivit}


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("rikos_koju", "tila", {"paivat": paivat, "koju_day": koju_day, "osat": osat, "osat_day": osat_day,
		"vahvistin": 1 if vahvistin else 0, "asiakkaat": asiakkaat, "palautettu": palautettu})


func load_from(cfg: ConfigFile) -> void:
	var d: Dictionary = cfg.get_value("rikos_koju", "tila", {})
	paivat = int(d.get("paivat", 0))
	koju_day = int(d.get("koju_day", -1))
	osat = int(d.get("osat", 0))
	osat_day = int(d.get("osat_day", -1))
	vahvistin = int(d.get("vahvistin", 0)) == 1
	asiakkaat = int(d.get("asiakkaat", 0))
	palautettu = int(d.get("palautettu", 0))
	_vaihe = ""


func vapauta() -> void:
	if _fade != null and is_instance_valid(_fade):
		_fade.queue_free()
	_fade = null
