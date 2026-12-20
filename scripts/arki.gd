extends RefCounted
## Luku 1 Arki (#161, docs/tarinarunko.md): ensimmäisen illan esittelykävely, vieraan kanto (kalja kannolla), oman
## kalan laskuri ja kuistin iltaruoka. main.gd kutsuu tick():iä mökin pihalla joka ruutu ja kanto():a mökin
## toimintojen joukossa; välikohtaukset ovat cutscene.gd:ssä, repliikit arki_repliikit.gd:ssä. Liput (quests.tarina):
## ilta_esitelty (esittely tehty), ilta_kuisti (kuistin ilta käyty). Ensikerrat arki_kahvi, arki_halko, arki_kalja
## kirjataan vain esittelyn jälkeen (päiväkirjan vaiheet näkyvät vasta silloin).

const Mokki := preload("res://scripts/mokki.gd")
const ArkiRepliikit := preload("res://scripts/arki_repliikit.gd")
const B := preload("res://scripts/build.gd")

## Esittelyn kohteet mökin kehyksessä: [Santun paikka, mitä hän katsoo]. Patja kuistilla, sauna pihan puolelta
## (sama paikka kuin saunakorjauksen katsominen, main.gd _watch_context), huussi oven edestä.
const KOHTEET := [
	[Vector3(-2.5, 0, 4.6), Vector3(-2.5, 0.7, 2.9)],
	[Mokki.SAUNA_C + Vector3(-4.4, 0, -2.6), Mokki.SAUNA_C],
	[Mokki.HUUSSI_LOCAL + Vector3(0, 0, 1.3), Mokki.HUUSSI_LOCAL],
]
const KUPLA_S := 5.0  # kupla näkyy kohteella
const ODOTA_S := 10.0  # kuplan jälkeen odotetaan pelaajaa (alle ODOTA_R m) enintään näin kauan
const ODOTA_R := 10.0
const JUMI_S := 25.0  # ei perillä näin kauan: Santtu siirretään kohteelle
const KANTO_R := 1.3  # kannon keskeltä; Santun puhe näkyy 2,6 m:n päähän Santusta (kanto 2,2 m sivussa), joten kanto ensin
const KUISTI_R := 40.0  # kuistin ilta vain mökin lähellä syötynä
const SANTTU_KALJA_R := 8.0  # Santtu ojentaa ensimmäisen kaljan (V-231), kun hän on näin lähellä vieraan kantoa

var game: Node  # main.gd
var oma_kala := 0  # itse savustetut kalat (Santun antamat eivät ole omia), tallennetaan [arki]
var esittely := -1  # -1 = ei käynnissä, 0..2 = kohde
var _alku_t := 0.0  # odotus ennen kävelyä (sääntökupla ensin)
var _perilla_t := -1.0  # aika perillä kohteella (s); < 0 = matkalla
var _matka_t := 0.0
var istuu := false  # pelaaja vieraan kannolla
var _kuisti_t := -1.0  # kuistin illan viive (s); < 0 = ei tulossa
var _kuisti_ruoka := ""


func esittely_kay() -> bool:
	return esittely >= 0


## Esittely alkaa viiveen jälkeen (Santun sääntökupla ensin). Ei, jos jo tehty tai käynnissä.
func esittely_alku(viive: float) -> void:
	if esittely_kay() or game.quests.tarina.lippu("ilta_esitelty"):
		return
	esittely = 0
	_alku_t = viive
	_perilla_t = -1.0
	_matka_t = 0.0


func _player_local() -> Vector3:
	return game.mokki.to_local(game.player.global_position)


func _xz(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Joka ruutu mökin pihalla (main.gd _mokki_logic, ennen kuin minipelit tai vihjeet katkaisevat).
func tick(dt: float) -> void:
	oma_kala = mini(oma_kala, int(game.food.get("savukala", 0)))
	if istuu and (game.state != "ulkona" or game.cutscene.busy or game.player != game.walker_out):
		nouse()
	if game.state != "ulkona" or game.cutscene.busy:
		return  # jatkuu samasta, kun pelaaja palaa pihalle
	_kuisti_tick(dt)
	if esittely_kay():
		_esittely_tick(dt)


func _esittely_tick(dt: float) -> void:
	var m = game.mokki
	if m.santtu == null:
		return
	if _alku_t > 0.0:
		_alku_t -= dt
		if _alku_t <= 0.0:
			_kavele()
		return
	var k: Array = KOHTEET[esittely]
	if _perilla_t < 0.0:
		_matka_t += dt
		if m.santtu_arrived() and _xz(m.santtu.position, k[0]) < 0.4:
			_perilla()
		elif _matka_t > JUMI_S:
			m.santtu_teleport(k[0], k[1])  # reitti jumissa: perille suoraan (ei jäädä odottamaan)
			_perilla()
		elif not m.santtu_out():
			_kavele()  # joku muu (puuha, minipeli) palautti Santun kannolle: uudestaan
		return
	_perilla_t += dt
	var lahella: bool = _xz(_player_local(), m.santtu.position) < ODOTA_R
	if _perilla_t < KUPLA_S or (not lahella and _perilla_t < KUPLA_S + ODOTA_S):
		return
	esittely += 1
	if esittely < KOHTEET.size():
		_kavele()
		return
	esittely = -1
	game.quests.tarina.aseta_lippu("ilta_esitelty")
	game._save_game()
	m.santtu_go_home()


func _kavele() -> void:
	var k: Array = KOHTEET[esittely]
	game.mokki.santtu_walk([k[0]], k[1])
	_perilla_t = -1.0
	_matka_t = 0.0


func _perilla() -> void:
	_perilla_t = 0.0
	game.mokki.say(ArkiRepliikit.ESITTELY[esittely], KUPLA_S)


## Vieraan kanto: istu (kalja auki, jos on) ja nouse. true = kannon toiminto näkyy (main.gd _mokki_logic lopettaa).
func kanto(e: bool, near: Callable) -> bool:
	if istuu:
		game._hint.text = "[E] Nouse kannolta"
		if e:
			nouse()
		return true
	if not near.call(Mokki.GUEST_LOCAL, KANTO_R) or game.player != game.walker_out:
		return false
	if game._carry == "kahvi":
		return false  # kahvit Santulle (main.gd _hommat_logic): kanto ei saa peittää antoa
	if game._carry != "":  # muu kantamus käsissä: kerrotaan miksi ei, eikä Santun puhe peitä kantoa
		game._hint.text = "Kanto: kädet täynnä. Vie kantamus ensin perille, niin pääset istumaan."
		return true
	var kalja: bool = game.beers > 0
	var tarjous: bool = not kalja and santun_kalja()
	if tarjous:
		game._hint.text = "[E] Istu kannolle (Santtu tarjoaa kaljan)"
	elif not kalja and kalja_auki():
		game._hint.text = "[E] Istu kannolle. Kaljaa ei ole: kauppa-auto käy pihatien päässä joka päivä."
	else:
		game._hint.text = "[E] Istu kannolle%s" % (" ja avaa kalja" if kalja else "")
	if e:
		if tarjous:
			game.beers += 1  # V-231: ensimmäinen kanto-kalja Santulta, ettei vaihe jää auki ilman kauppa-autoa
			game.mokki.say(ArkiRepliikit.KANTO_KALJA, 4.0)
		istu(kalja or tarjous)
	return true


## Vaihe "kalja kannolla" auki: esittely tehty, ensikerta puuttuu, ei vanha tallennus (arki_vanha kuittaa vaiheen).
func kalja_auki() -> bool:
	var t = game.quests.tarina
	return t.lippu("ilta_esitelty") and not t.lippu("arki_vanha") and not "arki_kalja" in game.tilat.firsts


## Santtu antaa ensimmäisen kaljan (V-231): vaihe auki, omaa kaljaa ei ole ja Santtu on pihalla kannon lähellä.
func santun_kalja() -> bool:
	var m = game.mokki
	return kalja_auki() and game.beers <= 0 and m.santtu != null and m.santtu.visible \
		and _xz(m.santtu.position, Mokki.GUEST_LOCAL) < SANTTU_KALJA_R


func istu(kalja: bool) -> void:
	var m = game.mokki
	var w = game.walker_out
	if kalja:
		game._on_eat("kalja")
		var can := Node3D.new()
		B.mesh(can, B.cyl(0.033, 0.033, 0.12, 12), Vector3(0, 0.06, 0), Color(0.8, 0.75, 0.2))
		w.set_held(can, {"r": 0.033, "at": Vector3(0, 0.06, 0)})  # sylinteriote (scripts/ote.gd), tölkki pystyssä
		if game.quests.tarina.lippu("ilta_esitelty"):
			game.tilat.first("arki_kalja", 0.1)
	# Kanto kuten Santun: juuri kannon edessä, kasvot pihan nuotiolle (Mokki.kanto_etu).
	var etu: Vector3 = m.to_global(Mokki.kanto_etu(Mokki.GUEST_LOCAL)) - m.to_global(Vector3.ZERO)
	w.sit(true, m.to_global(m.guest_seat()), B.yaw_to(etu))
	istuu = true


func nouse() -> void:
	if not istuu:
		return
	istuu = false
	var m = game.mokki
	var w = game.walker_out
	w.sit(false)
	w.set_held(null)
	var p: Vector3 = Mokki.GUEST_LOCAL + Mokki.kanto_etu(Mokki.GUEST_LOCAL) * 0.75  # kannon eteen
	w.global_position = m.to_global(Vector3(p.x, m.seat_ground(p.x, p.z) + 0.3, p.z))


## Oma ruoka syöty (main.gd _on_eat savukala, savustimen makkara): kuistin ilta, jos ehdot täyttyvät nyt. Aamulla tai
## kaukana syöty ruoka ei kuluta lippua (seuraava oma ruoka illalla laukaisee).
func syoty(ruoka: String) -> void:
	if ruoka == "kala":
		if oma_kala <= 0:
			return  # Santun antama kala ei ole oma
		oma_kala -= 1
	if not kuisti_ehto():
		var syy := kuisti_este()
		if syy != "":
			game._show_message(syy, 3.5)
		return
	game.quests.tarina.aseta_lippu("ilta_kuisti")
	_kuisti_ruoka = ruoka
	_kuisti_t = 1.0


## Miksi kuistin ilta ei lähtenyt (oma ruoka syöty muttei ehdot täyty): viesti pelaajalle, "" jos ei kerrottavaa
## (ilta jo käyty, esittely tekemättä tai ollaan muualla kuin mökillä).
func kuisti_este() -> String:
	var t = game.quests.tarina
	if t.lippu("ilta_kuisti") or not t.lippu("ilta_esitelty") or _xz(_player_local(), Vector3.ZERO) >= KUISTI_R:
		return ""
	var c: float = game.clock_min
	if not (c >= ILTA_ALKAA * 60.0 or c < ILTA_LOPPUU * 60.0):
		return "Kuistin ilta on vasta illalla: syö oma ruoka mökillä klo %d jälkeen (nyt %02d.%02d)." % [ILTA_ALKAA,
			int(c / 60.0) % 24, int(c) % 60]
	var m = game.mokki
	if m.santtu == null or not m.santtu.visible:
		return "Santtu ei ole kotona: kuistin ilta syödään hänen kanssaan."
	return ""


const ILTA_ALKAA := 18  # kuistin ilta klo 18–04 (tehtävärivi quests.gd "kuisti" kertoo ajan)
const ILTA_LOPPUU := 4


func kuisti_ehto() -> bool:
	var t = game.quests.tarina
	var c: float = game.clock_min
	var m = game.mokki
	return not t.lippu("ilta_kuisti") and t.lippu("ilta_esitelty") and (c >= ILTA_ALKAA * 60.0 or c < ILTA_LOPPUU * 60.0) \
		and game.state == "ulkona" and not game.cutscene.busy and m.santtu != null and m.santtu.visible \
		and _xz(_player_local(), Vector3.ZERO) < KUISTI_R


func _kuisti_tick(dt: float) -> void:
	if _kuisti_t < 0.0:
		return
	_kuisti_t -= dt
	if _kuisti_t > 0.0:
		return
	_kuisti_t = -1.0
	game._kuisti_ilta(_kuisti_ruoka)


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("arki", "oma_kala", oma_kala)


func load_from(cfg: ConfigFile) -> void:
	oma_kala = int(cfg.get_value("arki", "oma_kala", 0))
	esittely = -1
	istuu = false
	_kuisti_t = -1.0
