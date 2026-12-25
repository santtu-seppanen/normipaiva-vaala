extends "res://scripts/rikos/osa.gd"
## Neittävän Open (docs/tarinarunko.md "Laavun porukka", vaihe 3): yövahdin jälkeen Joni jättää kutsun pahvinpalalla, ja
## kisa pelataan Neittävä Golfissa. Ensimmäinen ryhmä (Esa, Korpi-Kalle, Santtu) on jo kierroksella: heidän tuloksensa näkyvät
## tulostaulussa, ja sankari pelaa vikassa ryhmässä Jonin ja Kaisuan isännän kanssa. Palkintojenjaon jälkeen saunotaan
## tynnyrisaunassa ja istutaan nuotiolla: legendaarinen hetki "neittavan_open". Kisa on uudestaan viikon välein.
## Liput: open_kutsu, open_pelattu (vaaditaan loppuun 7, rikos/muutto_kajaani.gd).

const Kohtaus := preload("res://scripts/open_kohtaus.gd")
const Sauna := preload("res://scripts/open_sauna.gd")
const Puhe := preload("res://scripts/porukka_golf_puhe.gd")

const JONI := "golf_joni"
const KELLO := Vector2(9.0 * 60.0, 16.0 * 60.0)
const VALI := 7  # päivää kisojen välissä
const KUTSU := "Ovessa on pahvinpala golftiillä kiinni: \"NEITTÄVÄN OPEN. Kaisuan kesanto, klo 9–16. Pokaali on oikea purkki. T. Joni\""
## Ensimmäisen ryhmän tulos väylän pariin nähden: [ero, paino]. Esa on tasainen, Kalle arpoo, Santtu siltä väliltä.
const RYHMA := {
	"esa": [[-1, 0.06], [0, 0.44], [1, 0.38], [2, 0.12]],
	"kalle": [[-1, 0.08], [0, 0.2], [1, 0.32], [2, 0.25], [3, 0.15]],
	"santtu": [[-1, 0.03], [0, 0.27], [1, 0.4], [2, 0.22], [3, 0.08]],
}
const SAUNA := [
	[3, "Tämä on hyvä kuuppa."], [1, "Se on pokaali!"], ["loyly"], [2, "Hyvä pokaali."], [0, "Mikä sun tasotus nyt on?"],
	[1, "Kakskytkuus. Mutta henkisesti kakskytneljä."], ["loyly"], [2, "Hiljaa nyt."], [1, "Miks?"], [2, "Kuikka."],
]
const ILTA := [
	["Joni", "Ens vuonna yheksän reikää. Ja klubitalo, jossa on ovi.", "muu"],
	["Esa", "Kolme riittää.", "muu"],
	["Kalle", "Kahvi on valmista. Kaadan tästä purkista.", "muu"],
	["Joni", "Se on POKAALI!", "muu"],
	["Sinä", "Anna mulleki.", "pelaaja"],
	["Esa", "Tää on hyvä porukka.", "muu"],
	["Joni", "Esa puhu tunteista. Kirjottakaa ylös. Kirjottakaa NYT.", "muu"],
]

var pelattu := 0
var voittoja := 0
var voittajat: Array = []  # pokaaliin kaiverretut nimet (pelaaja = "Sinä")
var _viimeksi := -100
var _kesken := false
var kohtaus: RefCounted = null
var sauna_peli: Node = null


func _init() -> void:
	neittavalla = true


func _t() -> Object:
	return game.quests.tarina


func auki() -> bool:
	return _t().lippu("yovahti_tehty") and _t().lippu("golf_kierros")


func kutsuttu() -> bool:
	return _t().lippu("open_kutsu")


## Kisapäivä: kutsu on tullut eikä tämän viikon kisaa ole pelattu (juhlapaikka näkyy klubitalolla).
func kisapaiva() -> bool:
	return auki() and kutsuttu() and game.day - _viimeksi >= VALI


func aamu(_at_m: bool) -> String:
	if auki() and not kutsuttu() and game.day >= int(game.rikos_osa("porukka_yo")._yo_day) + 2:
		_t().aseta_lippu("open_kutsu")
		return KUTSU
	if pelattu > 0 and game.day - _viimeksi == VALI:
		return "Pahvinpala ovessa: \"Neittävän Open taas. Pokaali on pesty. T. Joni\""
	return ""


## Tervehdys kisapäivänä: porukka_golf.gd hello kysyy tämän ensin (puhujalla on yksi osa).
func terve() -> String:
	if kisapaiva() and game._between(game.clock_min, KELLO):
		return "Joni: \"Kisapäivä! Näitkö banderollin? Se on äitin lakana.\""
	return ""


func options(who: String, o: Array) -> void:
	if who != JONI or not auki():
		return
	if not kutsuttu():
		o.append(game._opt("open_kysy", "Pitäiskö täällä pitää kisat?", true, "", true))
	elif kisapaiva():
		var ok: bool = game._between(game.clock_min, KELLO)
		o.append(game._opt("open_pelaa", "Neittävän Open: ilmoittaudun", ok, "lähtö klo 9–16", pelattu == 0))


func choose(id: String) -> bool:
	match id:
		"open_kysy":
			_t().aseta_lippu("open_kutsu")
			game._talk_box.reply("Joni: \"KISAT! Neittävän Open! Pokaali! Banderolli! Odota.\" Joni juoksee klubitalon taakse ja tulee takaisin lakanan kanssa. \"No niin. Valmista tuli.\"",
				game._talk_options(), "Päiväkirja: Neittävän Open")
			_golf().juhlat()
			game._save_game()
		"open_pelaa":
			game._talk_box.close()
			aloita()
		_:
			return false
	return true


func _golf() -> Object:
	return game.rikos_osa("porukka_golf")


func _laavu() -> Object:
	return game.rikos_osa("porukka")


# --- Kisa -------------------------------------------------------------------------------------------------------------

func aloita() -> void:
	_kesken = true
	var g := _golf()
	while g._rakentuu:
		await game.get_tree().process_frame
	if g.rata == null:
		await g.tee_rata()
	g._alkaa()
	game.state = "cutscene"
	var k := Kohtaus.new(game.cutscene, game.mokki, g.rata)
	kohtaus = k
	k.avaus(pelattu > 0, func() -> void:
		g._loppuu()
		_pelaa())


## Ensimmäisen ryhmän kortit: arvotaan kisan alussa, taulu näyttää ne väylä kerrallaan.
func esan_ryhma(rng: RandomNumberGenerator, parit: Array) -> Array:
	var o: Array = []
	for id: String in ["esa", "kalle", "santtu"]:
		var p: Dictionary = Puhe.pelaaja(id)
		var t: Array = []
		for par: int in parit:
			var x := rng.randf()
			var ero := 1
			for r: Array in RYHMA[id]:
				x -= r[1]
				if x <= 0.0:
					ero = r[0]
					break
			t.append(maxi(1, par + ero))
		p["valmiit"] = t
		o.append(p)
	return o


func _pelaa() -> void:
	kohtaus = null
	var golf := _golf()
	var g: Node3D = golf._kaynnista(golf.rata, ["joni", "isanta", "pelaaja"], "kierros")
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var parit: Array = range(golf.rata.vaylia()).map(func(i: int) -> int: return int(golf.rata.vayla(i).par))
	g.kilpailijat = esan_ryhma(rng, parit)
	g.kisan_nimi = "NEITTÄVÄN OPEN"
	g.finished.connect(_pelattu)
	golf.rata.add_child(g)


func _pelattu(r: Dictionary) -> void:
	var golf := _golf()
	golf._loppuu()
	if r.luovutti:
		_kesken = false
		golf._tiille()
		game._advance_clock(20.0)
		game._show_message("Kisa jäi kesken. Joni päätti, että se oli harjoituskierros. Ilmoittaudu uudestaan.", 3.5)
		return
	var voittaja: String = r.kisa[0].id
	var oma := 0
	var sija := 0
	for k in r.kisa.size():
		if r.kisa[k].id == "pelaaja":
			sija = k + 1
			oma = int(r.kisa[k].summa)
	var eka := pelattu == 0
	pelattu += 1
	voittoja += 1 if voittaja == "pelaaja" else 0
	voittajat.append(Puhe.NIMET[voittaja])
	_viimeksi = game.day
	golf.kierroksia += 1
	golf.paras = oma if golf.paras == 0 else mini(golf.paras, oma)
	golf.holareita += (r.holarit as Array).count("pelaaja")
	game.clock_min = maxf(game.clock_min + 110.0, 16.5 * 60.0)
	game._day_rhythm()
	golf._alkaa()
	game.state = "cutscene"
	var k := Kohtaus.new(game.cutscene, game.mokki, golf.rata)
	kohtaus = k
	k.palkinto(voittaja, func() -> void:
		kohtaus = null
		golf._loppuu()
		_saunaan(voittaja, sija, oma, eka))


# --- Ilta: sauna ja nuotio --------------------------------------------------------------------------------------------

func _saunaan(voittaja: String, sija: int, oma: int, eka: bool) -> void:
	game.clock_min = maxf(game.clock_min, 19.5 * 60.0)
	game._day_rhythm()
	_laavulle()
	game._act_begin("minigame")
	var vl: Node3D = game.mopo_trip.neittava
	var ankkuri := Node3D.new()
	vl.add_child(ankkuri)
	ankkuri.global_position = (vl.barrel_frame() as Transform3D).origin
	var g := Sauna.new()
	g.anchor = ankkuri
	g.sun = game._sun
	g.people = _laavu().kisaajat()
	g.vuorot = SAUNA if eka else SAUNA.slice(0, 5)
	g.finished.connect(func(_r: Dictionary) -> void:
		ankkuri.queue_free()
		sauna_peli = null
		_nuotiolle(voittaja, sija, oma, eka))
	game.add_child(g)
	sauna_peli = g


## Mopo laavun metsätien päähän ja sankari sen viereen: porukka ajoi peräkanaa kentältä laavulle.
func _laavulle() -> void:
	var mt: Node = game.mopo_trip
	var mp: CharacterBody3D = mt.mopo
	mp.global_position = _laavu().piste(Vector3(24.0, 0, 6.0)) + Vector3(0, 0.6, 0)
	mp.velocity = Vector3.ZERO
	mp.speed = 0.0
	if not game._in_vaala:
		# Kentälle käveltiin mökin pihasta: laavu on kävelyalueen ulkopuolella, joten matka alkaa mopon kohdalta. Muuten
		# pelaaja palautettiin mökille ja mopo jäi laavulle (V-688).
		game.state = "ulkona"
		game._start_mopo(false, true)
		game._mopo_dismount()
	game.walker_out.global_position = _laavu().piste(Vector3(0.9, 0, 2.2)) + Vector3(0, 0.3, 0)
	game.walker_out.velocity = Vector3.ZERO


func _nuotiolle(voittaja: String, sija: int, oma: int, eka: bool) -> void:
	game.clock_min = maxf(game.clock_min, 21.0 * 60.0)
	game._day_rhythm()
	game.kalle_keikka.pese("sauna")
	kohtaus = _laavu()._uusi_kohtaus()
	game.state = "cutscene"
	var ala := "Voittaja: %s. Kahvi maistuu messingille." % Puhe.NIMET[voittaja]
	kohtaus.open_ilta(ILTA if eka else ILTA.slice(2, 5), "NEITTÄVÄN OPEN", ala, func() -> void:
		kohtaus = null
		game._act_end()
		_kesken = false
		game.walker_out.stamina = 100.0
		game.tilat.add("moraali", 0.35 if voittaja == "pelaaja" else 0.25)
		game.tilat.add("stressi", 0.3)
		game.tilat.add("vasymys", 0.2)
		if voittaja == "pelaaja":
			_t().aseta_lippu("open_voitettu")
		_t().aseta_lippu("open_pelattu")
		_laavu()._nuotiolle()
		game._show_message("Neittävän Open: sija %d, %d lyöntiä. %s" % [sija, oma, "Pokaalissa lukee sun nimi." if voittaja == "pelaaja"
			else "Pokaaliin kaiverrettiin %s." % Puhe.NIMET[voittaja]], 4.0)
		game._ending("neittavan_open"))


func tavarat() -> Array:
	return [["🏆", "Neittävän Openin pokaali (kahvipurkki, lusikkakorvat)"]] if not voittajat.is_empty() and voittajat[-1] == "Sinä" else []


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("rikos_porukka_open", "tila", {"pelattu": pelattu, "voittoja": voittoja, "viimeksi": _viimeksi})
	cfg.set_value("rikos_porukka_open", "voittajat", voittajat)


func load_from(cfg: ConfigFile) -> void:
	var d := _ints(cfg.get_value("rikos_porukka_open", "tila", {}))
	pelattu = d.get("pelattu", 0)
	voittoja = d.get("voittoja", 0)
	_viimeksi = d.get("viimeksi", -100)
	voittajat = cfg.get_value("rikos_porukka_open", "voittajat", [])
