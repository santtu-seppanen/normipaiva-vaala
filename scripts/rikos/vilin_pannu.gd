extends "res://scripts/rikos/osa.gd"
## Vili pontikkapannulla: Korpi-Kallen pannulla (korpikeittaja.gd) keittää iltapäivisin ja iltaisin Vili. Hän antaa pullon rahasta,
## ruoasta, kaljasta, marjoista tai palveluksesta. Vili pelkää Roivaista: haku päällä (kuumuus HAKU tai Roivainen löysi pannun
## tänään) hän ei ole paikalla eikä kauppa käy. Roivainen voi löytää polun pannulle: silloin pelaaja huutelee hänet peräänsä ja
## johdattaa muualle (roivainen_metsassa.gd). Onnistumisesta saa pullon.
##
## Erillään pelin tehtävistä: ei kirjaa ensimmäisiä kertoja (tilat.first), luottamusta eikä legendaarisia hetkiä, eikä koske Kallen
## kauppaan, hänen päivärajaansa tai kantokeikkaan. Kantokeikan aikana Roivainen ei tule.

const Looks := preload("res://scripts/looks.gd")
const B := preload("res://scripts/build.gd")
const Mopo := preload("res://scripts/mopo.gd")
const Mokki := preload("res://scripts/mokki.gd")
const ViliMopo := preload("res://scripts/vili.gd")
const Roivainen := preload("res://scripts/roivainen_metsassa.gd")
const Korpikeittaja := preload("res://scripts/korpikeittaja.gd")
const Vehkeet := preload("res://scripts/pontikkavehkeet.gd")
const SanttuTyo := preload("res://scripts/santtu_tyo.gd")

const AIKA := Vector2(15 * 60, 23 * 60)
const HAKU := 50.0  # kuumuus, josta alkaen Roivainen katsoo perään (kuumuus.gd sanoin)
const HINTA := 15.0
const PAIVARAJA := 2
const PUHE_R := 2.3
const HUUTO_R := 18.0
const TULO_M := 62.0  # Roivainen ilmestyy näin kauas pannusta
const YLLATYS := 0.2  # Roivainen löytää polun kaupan jälkeen
const PAIKKA := Vector3(0.75, 0, -1.15)  # mäskitynnyrin takana, vastapäätä Kallea
const HAMMENNYS := 2.6  # melan kierros (s)
const MOPO := Vector3(2.9, 0, -1.9)
## Ruoat, joista Vili antaa pullon (main.gd FOODS), parhaasta huonoimpaan.
const RUOKA := {"savuriista": "Savuriistaa! Isä ei oo laittanu sitä sitten vuoden yheksänkyt.", "savukala": "Savukala. Santun savustama? No, kelepaa.",
	"mustikkapiirakka": "Eilan piirakkaa! Tästä saisit kaks pulloa, jos mää oisin tyhymä.", "piirakka": "Lihapiirakka. Se on ruokaa ja lautanen samassa.",
	"pulla": "Pulla. Äiti leipoo parempia, mutta äiti ei tiiä, että mää oon täällä.", "suklaa": "Suklaata. Se sulaa tässä lämmössä. Syön heti."}
const HELLO := ["Shh. Kalle opetti. Mää hämmennän, se maistaa.", "Seiso tuulen alla. Tästä tulee hyvää, jos ei tuu poliisi.",
	"Isä luulee, että mää oon heinätöissä. Tavallaan oon. Täällä on heiniä."]
const JUTUT := ["Ensin tullee päätä, se heitetään pois. Sitten sydäntä, se on meijän. Hännät saa Kalle.", "Taikina pitää kannen kiinni. Sama resepti ku äitin leivässä.",
	"Jos Roivainen tullee, ni mää en oo täällä. Mää en oo muutenkaan täällä.", "Santtu ei saa tietää. Se ostas kaiken."]

var haku_paiva := -1  # päivä, jona Roivainen löysi pannun
var velka_pullo := false  # harhautuksen palkkio odottaa
var _paiva := -1
var _annettu := 0
var _roiva_paiva := -1
var _mies: Node3D
var _mopo: Node3D
var _roiva: Node3D
var _vuoro := {}
var _tyo: RefCounted  # santtu_tyo.gd "mela", kun Vili hämmentää
var _tyo_t := 0.0


func _init() -> void:
	talkers = ["vili_pannu"]


func haku_paalla() -> bool:
	return haku_paiva == game.day or float(game.quests.tarina.arvo("kuumuus")) >= HAKU


## Pitäisikö Vilin olla pannulla nyt.
func keittaa() -> bool:
	return game.kalle != null and not game.kalle.hiding and not game.arki.prologi() and not haku_paalla() \
		and game._between(game.clock_min, AIKA)


func paikalla() -> bool:
	return _mies != null and is_instance_valid(_mies) and _mies.visible


func roivainen() -> Node3D:
	return _roiva if is_instance_valid(_roiva) else null


func _rakenna() -> void:
	var k: Node3D = game.kalle
	var maa := func(p: Vector3) -> Vector3:  # pannun paikan kehyksessä, metsän pinta
		var l: Vector3 = game.mokki.to_local(k.to_global(p))
		return k.to_local(game.mokki.to_global(Vector3(l.x, game.mokki.ground_h(l.x, l.z), l.z)))
	_mies = Looks.make(k, ViliMopo.LOOK_VILI)
	_mies.position = maa.call(PAIKKA)
	_mies.rotation.y = B.yaw_to(Korpikeittaja.TYNNYRI - PAIKKA)
	_mies.play("Idle", 0.0)
	var liike := Liike.new()
	liike.name = "Liike"
	liike.osa = self
	_mies.add_child(liike)
	_mopo = Node3D.new()
	k.add_child(_mopo)
	_mopo.position = maa.call(MOPO)
	_mopo.rotation.y = 0.9
	Mopo.build_model(_mopo, "krossi", ViliMopo.MAALI, {"tuki": true, "peilit": false})


## Sama Vili ei voi olla kahdessa paikassa: tiellä ajava piiloon, kun hän keittää. Vaihto vain, kun kumpikaan ei ole silmien edessä.
func _paikat(d: float) -> void:
	var on := keittaa()
	if on == paikalla() and _mies != null:
		return
	var ajaja: Node3D = game.rikos_osa("vili").mies
	var ajaja_ok: bool = ajaja == null or not is_instance_valid(ajaja) or not ajaja.visible \
		or ajaja.global_position.distance_to(game.walker_out.global_position) > 90.0
	if d < 45.0 or not ajaja_ok:
		return
	if _mies == null:
		_rakenna()
	_mies.visible = on
	_mopo.visible = on
	if not on:
		_hammenna(false)
	if ajaja != null and is_instance_valid(ajaja):
		ajaja.visible = not on
		ajaja.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT


## Vilin liike joka ruutu omasta solmustaan: main.gd _outside_logic ei pyöri puhelaatikon ollessa auki.
class Liike extends Node:
	var osa: RefCounted

	func _process(_dt: float) -> void:
		osa._elama()


## Hämmentää mäskiä, kun pelaaja on lähistöllä; puhuessa mela jää tynnyriin ja Vili kääntyy pelaajaan päin.
func _elama() -> void:
	if not paikalla() or not is_instance_valid(game.kalle):
		return
	var p: Vector3 = game.walker_out.global_position
	var puhuu: bool = game._talk_box.is_open() and game._talk_who == "vili_pannu"
	var suunta: Vector3 = p - _mies.global_position if puhuu else game.kalle.to_global(Korpikeittaja.TYNNYRI) - _mies.global_position
	suunta.y = 0.0
	_mies.global_rotation.y = lerp_angle(_mies.global_rotation.y, B.yaw_to(suunta), 0.08)
	var kohdalla := absf(angle_difference(_mies.global_rotation.y, B.yaw_to(suunta))) < 0.04  # mela käteen vasta tynnyriin päin kääntyneenä
	_hammenna(not puhuu and kohdalla and p.distance_to(_mies.global_position) < 40.0)


## Vili hämmentää mäskiä melalla: sama mela nojaa muuten tynnyrin reunaan.
func _hammenna(on: bool) -> void:
	if on != (_tyo != null):
		if on:
			if _mies.current() != "Idle":
				_mies.play("Idle", 0.3)
			var kohde: Vector3 = _mies.to_local(game.kalle.to_global(Korpikeittaja.TYNNYRI))
			kohde = Vector3(0, 0, -Vector2(kohde.x, kohde.z).length())  # tynnyri on suoraan edessä, kun Vili on kääntynyt siihen
			var pinta: float = game.kalle.maski.to_global(Vector3(0, Vehkeet.MASKI_Y, 0)).y - _mies.global_position.y
			_tyo = SanttuTyo.tee(_mies, "mela", kohde + Vector3(0, pinta, 0))
			_tyo_t = 0.0
		else:
			_tyo.lopeta()
			_tyo = null
			_mies.play("Idle_Talking", 0.3)
		game.kalle.mela.visible = not on
	if _tyo != null:
		var dt: float = game.get_process_delta_time()
		_tyo_t += dt
		_tyo.paivita(fposmod(_tyo_t / HAMMENNYS, 1.0), _tyo_t)
		game.kalle.maski.rotate_y(-dt * 0.5)


## Mökin alueella joka ruutu (main.gd _outside_logic). true = vihje näkyy.
func tick_mokki() -> bool:
	if game.kalle == null or game.player != game.walker_out or game.state != "ulkona":
		return false
	var p: Vector3 = game.walker_out.global_position
	var d: float = p.distance_to(game.kalle.global_position)
	if is_instance_valid(_roiva):
		return _harhautus(p)
	_paikat(d)
	if game._talk_box.is_open() or game._hint.text != "" or game.walker_out.is_stunned():
		return false
	if not paikalla():
		if haku_paalla() and d < 9.0 and not game.kalle.hiding and game._once_today("vili_haku"):
			game._show_message("Kuusikosta kuiskataan: \"Haku päällä! Roivainen kattoo sun perään. Häivy, ennen ku se löytää pannun!\"", 4.0)
		return false
	if p.distance_to(_mies.global_position) < PUHE_R:
		game._talk_hint("vili_pannu", _mies)
		return true
	return false


# --- Kauppa ----------------------------------------------------------------------------------------------------------

func _jaljella() -> int:
	if _paiva != game.day:
		_paiva = game.day
		_annettu = 0
	return PAIVARAJA - _annettu


func _pullo() -> void:
	game.pontikka += 1
	Sfx.play("kilahdus", -5.0)


func _seuraava(laji: String, lista: Array) -> String:
	var i: int = _vuoro.get(laji, 0)
	_vuoro[laji] = i + 1
	return lista[i % lista.size()]


func hello(who: String) -> String:
	if who != "vili_pannu":
		return ""
	if velka_pullo:
		velka_pullo = false
		_pullo()
		game._save_game()
		return "Sää veit Roivaisen suolle! Mää nauroin täällä kuusen alla. Ota pullo, se on ansaittu."
	return _seuraava("hello", HELLO)


func options(who: String, o: Array) -> void:
	if who != "vili_pannu":
		return
	var loppu := "" if _jaljella() > 0 else "tänään ei enää, tynnyri käy"
	o.append(game._opt("vp_raha", "Pullo pontikkaa rahalla (%s mk)" % game._eur(HINTA), loppu == "" and game.money >= HINTA,
		loppu if loppu != "" else "rahat ei riitä"))
	var ruoka := ""
	for f: String in RUOKA:
		if int(game.food.get(f, 0)) > 0:
			ruoka = f
			break
	o.append(game._opt("vp_ruoka", "Pullo ruoasta: %s" % (game.FOODS[ruoka].name if ruoka != "" else "syötävää"), loppu == "" and ruoka != "",
		loppu if loppu != "" else "ei ole evästä"))
	var marja := _marjat()
	if marja != "":
		o.append(game._opt("vp_marja", "Pullo kahdesta litrasta: %s" % ("mustikat" if marja == "mustikka" else "puolukat"), loppu == "", loppu))
	if game.beers > 0:
		o.append(game._opt("vp_kalja", "Pullo kahdesta kaljasta", loppu == "" and game.beers >= 2, loppu if loppu != "" else "pitää olla kaks"))
	var este := _palvelus_este()
	o.append(game._opt("vp_palvelus", "Tarvitko palvelusta?", este == "", este))
	o.append(game._opt("vp_juttu", "Miten sitä keitetään?"))


func _marjat() -> String:
	for m: String in ["mustikka", "puolukka"]:
		if int(game.bucket.get(m, 0)) >= 2:
			return m
	return ""


func _palvelus_este() -> String:
	if _roiva_paiva == game.day:
		return "tänään jo vahdittu"
	if game.kalle_keikka.kesken:
		return "vie ensin Kallen kuormat"
	return ""


func choose(id: String) -> bool:
	if not id.begins_with("vp_"):
		return false
	var vastaus := ""
	match id:
		"vp_raha":
			if game.money < HINTA or _jaljella() <= 0:
				return true
			game.money -= HINTA
			vastaus = "Viistoista. Kalle ottaa kakstoista, mutta Kallella ei oo mopoa elätettävänä."
		"vp_ruoka":
			for f: String in RUOKA:
				if int(game.food.get(f, 0)) > 0 and _jaljella() > 0:
					game.food[f] = int(game.food[f]) - 1
					if game.food[f] <= 0:
						game.food.erase(f)
					vastaus = RUOKA[f]
					break
		"vp_marja":
			var m := _marjat()
			if m != "" and _jaljella() > 0:
				game.bucket[m] = int(game.bucket[m]) - 2
				if game.bucket[m] <= 0:
					game.bucket.erase(m)
				vastaus = "Marjat menee seuraavaan mäskiin. Älä kerro Kallelle, se on perinteinen mies."
		"vp_kalja":
			if game.beers >= 2 and _jaljella() > 0:
				game.beers -= 2
				vastaus = "Keittäjä juo kaljaa. Pontikkaa mää en juo, mää tiiän mitä siinä on."
		"vp_juttu":
			game._talk_box.reply(_seuraava("juttu", JUTUT), game._talk_options())
			return true
		"vp_palvelus":
			if _palvelus_este() == "":
				game._talk_box.close()
				_roivainen_tulee("Vili: \"Roivaisen auto on Kaisuantien varressa! Huutele se perääs ja vie muualle. Saat pullon!\"")
			return true
	if vastaus == "":
		game._talk_box.reply("Ei kelepaa.", game._talk_options())
		return true
	_annettu += 1
	_pullo()
	game._save_game()
	if randf() < YLLATYS and _palvelus_este() == "":
		game._talk_box.close()
		_roivainen_tulee("Vili: \"Hiljaa! Oksa katkes. Se on Roivainen! Vie se muualle!\"")
		return true
	game._talk_box.reply(vastaus, game._talk_options(), "Pullo pontikkaa reppuun (%d)." % game.pontikka)
	return true


# --- Roivainen ------------------------------------------------------------------------------------------------------

func _roivainen_tulee(viesti: String) -> void:
	if is_instance_valid(_roiva) or (game._nimismies != null and is_instance_valid(game._nimismies)):
		return
	_roiva_paiva = game.day
	var k: Vector3 = game.kalle.global_position
	var r := Roivainen.new()
	r.pannu = k
	r.pelaaja = game.walker_out
	game.add_child(r)
	# Mökin suunnasta sivuun, kuivalta maalta ja kävelyalueelta.
	var pohja: Vector3 = game.mokki.global_position - k
	pohja.y = 0.0
	var paikka := k + pohja.normalized() * TULO_M
	for kulma: float in [0.7, -0.7, 0.4, -0.4, 1.1, -1.1, 0.0]:
		var p: Vector3 = k + pohja.normalized().rotated(Vector3.UP, kulma) * TULO_M
		var l: Vector3 = game.mokki.to_local(p)
		if Mokki.in_area(l.x, l.z, 5.0) and not Mokki.in_water(l.x, l.z):
			paikka = p
			break
	var pl: Vector3 = game.mokki.to_local(paikka)
	r.global_position = game.mokki.to_global(Vector3(pl.x, Mokki.h(pl.x, pl.z), pl.z))
	r.loysi.connect(_loysi)
	r.luovutti.connect(_luovutti)
	r.kiinni.connect(_kiinni)
	_roiva = r
	game._minimap.nimismies = r
	Sfx.palaute("vaara")
	game._show_message(viesti, 5.0)


func _harhautus(p: Vector3) -> bool:
	var d: float = p.distance_to(_roiva.global_position)
	if _roiva.vaihe == "lahtee" and (d > 60.0 or _roiva._t > 45.0):
		_poista()
		return false
	if game._talk_box.is_open() or game._hint.text != "":
		return false
	if _roiva.vaihe in ["haku", "etsii"] and d < HUUTO_R:
		game._hint.text = "[E] Huutele Roivaiselle ja vie se muualle"
		if Input.is_action_just_pressed("interact"):
			game.walker_out._body.play("Interact", 0.15)
			_roiva.houkuta()
		return true
	if _roiva.vaihe == "seuraa":
		var m := roundi(Roivainen.EKSYNYT_R - Vector2(_roiva.global_position.x - _roiva.pannu.x, _roiva.global_position.z - _roiva.pannu.z).length())
		game._hint.text = "Johdata Roivainen kauemmas pannusta (%d m), sitten karkuun!" % m if m > 0 else "Tarpeeksi kaukana. Nyt juokse karkuun!"
		return true
	return false


func _kiinni() -> void:
	if game.pontikka > 0:
		_roiva.sano("Avataanpa se reppu.", 5.0)
		game._pontikka_busted("Roivainen tarkasti repun.")
	else:
		_roiva.sano("Marjassa vai? No. Onko täällä näkyny mopoa? Oranssia?", 5.0)
		game._show_message("Repussa ei ollut mitään. Roivainen jää hetkeksi juttelemaan, ja sitten se jatkaa pannulle.", 3.5)


func _loysi() -> void:
	haku_paiva = game.day
	_pois_pannulta()
	game.kalle.say("Poliisi! Metsään!", 2.0)
	game.kalle.set_hiding.call_deferred(true)  # loppupäiväksi, kuten nimismiehen ratsiassa
	Sfx.palaute("havio")
	game._show_message("Roivainen löysi pannun! Vili ja Kalle juoksivat metsään. Tänään ei keitetä.", 4.5)
	game._save_game()


func _luovutti() -> void:
	velka_pullo = true
	Sfx.palaute("onnistuminen")
	game._show_message("Roivainen eksyi. Pannu on turvassa! Vilillä on sulle pullo.", 4.0)
	game._save_game()


func _pois_pannulta() -> void:
	if _mies != null and is_instance_valid(_mies):
		_hammenna(false)
		_mies.visible = false
		_mopo.visible = false


func _poista() -> void:
	if is_instance_valid(_roiva):
		_roiva.queue_free()
	_roiva = null


func aamu(_at_m: bool) -> String:
	_poista()
	return ""


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("vilin_pannu", "haku_paiva", haku_paiva)
	cfg.set_value("vilin_pannu", "velka_pullo", velka_pullo)
	cfg.set_value("vilin_pannu", "paiva", _paiva)
	cfg.set_value("vilin_pannu", "annettu", _annettu)
	cfg.set_value("vilin_pannu", "roiva_paiva", _roiva_paiva)


func load_from(cfg: ConfigFile) -> void:
	haku_paiva = int(cfg.get_value("vilin_pannu", "haku_paiva", -1))
	velka_pullo = bool(cfg.get_value("vilin_pannu", "velka_pullo", false))
	_paiva = int(cfg.get_value("vilin_pannu", "paiva", -1))
	_annettu = int(cfg.get_value("vilin_pannu", "annettu", 0))
	_roiva_paiva = int(cfg.get_value("vilin_pannu", "roiva_paiva", -1))
