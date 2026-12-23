extends "res://scripts/rikos/osa.gd"
## Esan yövahti (docs/tarinarunko.md "Laavun porukka", vaihe 3): golfkierroksen jälkeen susi kulkee laavun ja Kaisuan väliä,
## ja sankari valvoo yön nuotiolla Esan kanssa (yovahti_game.gd). Valinta on porukan puheessa laavulla illalla. Onnistunut
## vahti: lippu yovahti_tehty, Esan petokartta (pedot tutkassa ja varoitus ajoissa, main.gd _beast_tick) ja karhulle puhuminen
## metsässä. Yö päättyy aamuun laavulla. Vahdin saa pitää uudestaan kerran yössä.

const Kohtaus := preload("res://scripts/porukka_kohtaus.gd")
const Peli := preload("res://scripts/yovahti_game.gd")

const PUHUJA := "laavun_porukka"
const ILTA := Vector2(20.0 * 60.0, 1.0 * 60.0)
const HERATYS := 9.0 * 60.0
const ALKU := [
	["Esa", "Susi on kulkenu laavun ja Kaisuan väliä kolme yötä.", "muu"],
	["Joni", "Miks sää kerrot tämän aina nukkumaanmenoaikaan?", "muu"],
	["Esa", "Tänään vahtii se, joka pysyy hereillä. Joni vahti eilen.", "muu"],
	["Joni", "Mää nukahin.", "muu"],
	["Esa", "Niin.", "muu"],
	["Sinä", "Mitä mää teen, jos se tulee?", "pelaaja"],
	["Esa", "Eka kuuntelet. Sitten katot silmiin. Vasta sitten avaat suus.", "muu"],
]
const UUSI := [["Esa", "Sama metsä, uus yö. Sää katot, mää istun.", "muu"], ["Joni", "Hyvää yötä. Herättäkää, jos tulee birdie.", "muu"]]
const AAMU := [
	["Joni", "Huomenta! Nukuin ku tukki. Tapahtuko mitään?", "muu"],
	["Esa", "Ei.", "muu"],
	["Joni", "Miks nokipannu on lommolla?", "muu"],
	["Sinä", "Se kolahti.", "pelaaja"],
	["Esa", "Tässä. Mää piirsin polut. Pedotki kulkee polkuja.", "muu"],
	["Joni", "Mää en oo saanu karttaa ikinä.", "muu"],
	["Esa", "Sää nukuit.", "muu"],
]
const HAVISI := [["Joni", "Kuka huusi? Kaikki huusi. Mää en nukkunu yhtään.", "muu"], ["Esa", "Mää katoin loput. Huomenna uudestaan.", "muu"]]

var vahteja := 0
var onnistui := 0
var paras := 0  # tunnistettuja lajeja ilman virheitä
var _yo_day := -1
var _kesken := false
var kohtaus: RefCounted = null
var peli: Node = null


func _init() -> void:
	neittavalla = true


func _t() -> Object:
	return game.quests.tarina


func avoinna() -> bool:
	return _t().lippu("golf_kierros")


func tehty() -> bool:
	return _t().lippu("yovahti_tehty")


func options(who: String, o: Array) -> void:
	if who != PUHUJA or not avoinna():
		return
	var syy := "alkaa klo 20" if not game._between(game.clock_min, ILTA) else "yksi vahti yössä" if _yo_day == game.day else ""
	o.append(game._opt("yovahti", "Jää yövahtiin Esan kanssa", syy == "", syy, not tehty()))


func choose(id: String) -> bool:
	if id != "yovahti":
		return false
	game._talk_box.close()
	aloita()
	return true


## Tervehdys ennen vahtia: porukka.gd hello kysyy tämän ensin (puhujalla on yksi osa).
func terve() -> String:
	if avoinna() and not tehty() and game._between(game.clock_min, Vector2(15.0 * 60.0, 2.0 * 60.0)):
		return ["Esa: \"Jäljet meni taas ojan yli. Tänä yönä joku valvoo.\"", "Joni: \"Mää kuulin jotain. Se oli iso. Tai pieni.\""].pick_random()
	return ""


func _laavu() -> Object:
	return game.rikos_osa("porukka")


func aloita() -> void:
	_yo_day = game.day
	_kesken = true
	vahteja += 1
	_laavu()._alkaa()
	_laavu()._kesken = true
	game.clock_min = 22.5 * 60.0
	game._day_rhythm()
	kohtaus = _laavu()._uusi_kohtaus()
	kohtaus.yo_alku(UUSI if tehty() else ALKU, _peli)


func _peli() -> void:
	kohtaus = null
	game.state = "minigame"
	var l: Node3D = _laavu()._leiri
	if l != null:
		l.visible = false
		l.process_mode = Node.PROCESS_MODE_DISABLED
	var vl: Node3D = game.mopo_trip.neittava
	var g := Peli.new()
	g.vl = vl
	g.metsat = game.mokki._forests + [vl.forest]
	g.ymparisto = (game.get_node("WorldEnvironment") as WorldEnvironment).environment
	g.aurinko = game._sun
	g.uusinta = tehty()
	g.finished.connect(_loppu)
	game.add_child(g)
	peli = g


func _loppu(r: Dictionary) -> void:
	peli = null
	var l: Node3D = _laavu()._leiri
	if l != null:
		l.process_mode = Node.PROCESS_MODE_INHERIT
	if r.get("luovutti", false):
		vahteja -= 1
		_yo_day = -1
		_laavu()._loppuu()
		_laavu()._nuotiolle()
		_kesken = false
		game._day_rhythm()
		game._show_message("Jätit vahdin kesken. Esa lisäsi halon ja katsoi metsään.", 3.0)
		return
	var voitto: bool = r.get("voitto", false)
	game.clock_min = 4.0 * 60.0 + 50.0
	game._day_rhythm()
	game.state = "cutscene"
	kohtaus = _laavu()._uusi_kohtaus()
	var eka := voitto and not tehty()
	if voitto:
		onnistui += 1
		if int(r.virheet) == 0:
			paras = maxi(paras, int(r.lajeja))
	var ala := "Susi kääntyi pohjoiseen. Esan petokartta on repussa." if eka else "Yö meni. Metsä pysyi metsässä." if voitto else "Vahti vaihtui kesken yön."
	kohtaus.yo_aamu(AAMU if eka else [AAMU[0], AAMU[1]] if voitto else HAVISI, "YÖVAHTI" if voitto else "LYHYT YÖ", ala, func() -> void:
		if eka:
			_t().aseta_lippu("yovahti_tehty")
			game.tilat.first("yovahti", 0.5)
		kohtaus = null
		_laavu()._loppuu()
		_kesken = false
		_aamu_laavulla(r))


## Uusi päivä laavulla: mopo metsätien päässä ja sankari jalan nuotiolla. Jos kämpällä odottaa häätö tai ratsia, aamu on siellä.
func _aamu_laavulla(r: Dictionary) -> void:
	var intro := "Nukuit laavulla aamuyön. Oikeita ratkaisuja %d, virheitä %d.\n" % [int(r.oikein), int(r.virheet)]
	var ko: Object = game.rikos_osa("kamppa")
	if ko.koti() and (ko.haato_huomenna() or ko.ratsia_ehto()):
		game._kamppa_morning(intro)
		return
	game.laavu_aamu(intro)
	game.clock_min = HERATYS
	game.tilat.add("vasymys", -0.15)
	game.tilat.add("moraali", 0.2 if r.get("voitto", false) else 0.0)
	_nuotiolle.call_deferred()
	game._save_game()


func _nuotiolle() -> void:
	if _laavu()._leiri == null:
		return
	_laavu()._nuotiolle()


func tavarat() -> Array:
	return [["🐾", "Esan petokartta (pedot näkyvät tutkassa)"]] if tehty() else []


func progress(key: String) -> String:
	if key == "yovahti" and vahteja > 0 and not tehty():
		return "yritetty %d kertaa" % vahteja
	return ""


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("rikos_porukka_yo", "tila", {"vahteja": vahteja, "onnistui": onnistui, "paras": paras, "yo": _yo_day})


func load_from(cfg: ConfigFile) -> void:
	var d := _ints(cfg.get_value("rikos_porukka_yo", "tila", {}))
	vahteja = d.get("vahteja", 0)
	onnistui = d.get("onnistui", 0)
	paras = d.get("paras", 0)
	_yo_day = d.get("yo", -1)
