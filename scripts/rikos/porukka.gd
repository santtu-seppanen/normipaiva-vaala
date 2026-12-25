extends "res://scripts/rikos/osa.gd"
## Laavun porukka (docs/tarinarunko.md "Sivujuoni: Laavun porukka"): Joni ja Esa ovat ottaneet Keskimmäisen laavun ja sankarin
## korjaaman tynnyrisaunan leirikseen. Vaihe 1: kohtaaminen laavulla, löylykisa (tynnyri_loyly_game.gd) tai helikopterikisa
## laiturilla (helikopteri_game.gd) ja porukkaan pääsy;
## sen jälkeen pojat ovat laavulla iltaisin: makkara, Sandels ja uusi kisa. Tila on tarinan lipuissa (porukka_tavattu,
## porukka_loyly) ja tämän osan omissa laskureissa. Päiväkirjan luku: quests.gd "luku_porukka".

const Looks := preload("res://scripts/looks.gd")
const Leiri := preload("res://scripts/laavu_porukka.gd")
const Kisa := preload("res://scripts/tynnyri_loyly_game.gd")
const Kohtaus := preload("res://scripts/porukka_kohtaus.gd")
const Korpikeittaja := preload("res://scripts/korpikeittaja.gd")
const Heli := preload("res://scripts/helikopteri_game.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Cutscene := preload("res://scripts/cutscene.gd")

const PUHUJA := "laavun_porukka"
const HEREILLA := Vector2(9.0 * 60.0, 2.0 * 60.0)  # ennen kisaa laavulla koko päivän
const ILTA := Vector2(15.0 * 60.0, 2.0 * 60.0)
const RAKENNA_M := 260.0  # leiri rakennetaan, kun pelaaja on näin lähellä
const VAIHTO_M := 70.0  # lähempänä porukka ei ilmesty eikä katoa kellon mukaan
const KOHTAA_M := 15.0
const PUHE_M := 3.4

const SAVU := "Keskimmäisen suunnalta nousee savua. Joku lämmittää tynnyrisaunaa laavulla."
const KOHTAAMINEN := [
	["Joni", "Hei, hei! Sauna on varattu.", "muu"],
	["Sinä", "Mää korjasin tuon saunan.", "pelaaja"],
	["Joni", "Niin varmaan. Ja mää voitin Mastersin.", "muu"],
	["Esa", "Vanteet on kiristetty oikein. Joku sen osas.", "muu"],
	["Sinä", "Mää sen osasin.", "pelaaja"],
	["Esa", "Lauteilla sen näkee.", "muu"],
	["Joni", "Löylykisa! Kestä kauemmin ku toinen meistä, niin mää uskon.", "muu"],
	["Esa", "Tai helikopteri laiturilla. Voita toinen meistä.", "muu"],
]
const JALKEEN := [
	["Joni", "No niin. Nyt sää saat käydä meidän saunassa.", "muu"],
	["Kalle", "Hänen saunassa. Hän sen korjas. Mää olin ensilöylyissä.", "muu"],
	["Joni", "Mikset sää sanonu mitään?", "muu"],
	["Kalle", "Ei kukaan kysyny.", "muu"],
	["Esa", "Makkara on valmis. Istu alas.", "muu"],
]
## Löylykisan repliikit (loyly_game.gd _line, puhuja 3 = Korpi-Kalle, pakenee = lähtijän oma).
const LOYLY := {
	"alku": ["Mää heitän. En kilpaile lasten kans."],
	"heitto": ["Tuosta.", "Lisää vettä.", "Kuustoista kesää pannun vieressä. Tää on viileä.", "Vielä yks. Ja sitten toinen."],
	"pakenee": {"joni": ["Mun hcp ei riitä tähän!", "Vesieste! Mää tarviin vesiesteen!"],
		"esa": ["Karhuki lähtis.", "Järvi kutsuu."]},
	"pakenee_sina": ["Järvi on tuolla.", "Ovi kiinni, lämpö karkaa."],
	"voitto": ["Hm. Sää kestit.", "Pojat lähti. Heitetään vielä yks."],
	"havio": ["%s kesti. Oisin arvannu."],
	"paasi": ["Toinen lähti ennen sua. Se riittää.", "Et ollu eka. Hyvä."],
}
## Helikopterikisa laiturilla (helikopteri_game.gd repliikit): puhuu tempun paras poika. Porukkaan pääsee, kun voittaa
## toisen pojista (loppu_paasi), kuten löylykisassa riittää kestää kauemmin kuin toinen.
const HELI := {
	"alku": "Helikopterikisa! Viisi temppua, kuikat tuomaroi. Voita toinen meistä, niin uskotaan.",
	"voittaa": ["Lantiosta lähtee. Niinku draivi.", "Kato ja opi.", "Tässä lajissa mulla on tasoitus nolla.",
		"Järvi näki kaiken."],
	"haviaa": ["Tuuli kääntyi.", "Mää lämmittelin vasta.", "Ookko sää harjotellu tätä?", "Okei. Tuo oli kova."],
	"tasan": ["Tasan. Kuikka ei osaa päättää.", "Tasapeli. Heiluttiin samaan tahtiin."],
	"loppu_voitto": "Myönnetään. Sää sen saunan korjasit, ja tämänki osaat.",
	"loppu_paasi": "Toinen meistä jäi taakse. Se riittää.",
	"loppu_havio": "Laiturin kuninkaat pysyy. Treenaa ja tuu uudestaan.",
	"loppu_tasan": "Tasan. Kukaan ei hae kaljoja.",
}
const TERVE := {
	"ennen": ["Joni: \"No, uskallatko lauteille?\"", "Esa: \"Kiuas on kuuma. Penkki on vapaa.\""],
	"mukana": ["Joni: \"Kas, saunan omistaja! Istu alas.\"", "Esa: \"Tuli palaa. Istu.\"", "Joni: \"Terve! Sandelsia on vielä.\""],
}
const JUTUT := [  # kahden rivin juttu keskustelussa
	"Joni: \"Tähän tulis hyvä golfkenttä. Yhdeksän reikää ja klubitalo.\" Esa: \"Tähän tulee hillaa.\"",
	"Esa: \"Susi kulki eilen ojan yli. Jäljet on savessa.\" Joni: \"Miks sää kerrot tuon aina, ku mun pitäis lähtee yksin veneelle?\"",
	"Joni: \"Mun lyönti kaartaa oikealle.\" Esa: \"Kaisuan heinäpelto on oikealla.\"",
	"Esa: \"Oon piirtäny kartan. Siinä on kaikki kannot.\" Joni: \"Kaikki kannot, mutta ei yhtään tietä.\"",
	"Joni: \"Rinkkaan menee kakskytneljä tölkkiä ja yks puseron hiha.\" Esa: \"Se oli mun pusero.\"",
]
const KUPLAT := [  # poikien keskinäiset jutut kuplina (laavu_porukka.gd)
	[["Joni", "Kuulitko? Se oli kuikka."], ["Esa", "Se oli sun vatsa."]],
	[["Esa", "Makkara kääntyy nyt."], ["Joni", "Mää käänsin sen jo."], ["Esa", "Väärinpäin."]],
	[["Joni", "Mitä jos laavulla ois klubimestaruus?"], ["Esa", "Missä lajissa?"], ["Joni", "Golfissa."], ["Esa", "Ei."]],
	[["Esa", "Tuuli kääntyy."], ["Joni", "Mistä sää tiiät?"], ["Esa", "Savu tulee sun silmiin."]],
	[["Joni", "Paljonko kello on?"], ["Esa", "Kesä."]],
]

var kisoja := 0
var voittoja := 0
var _makkara_day := -1
var _olut_day := -1
var _savu_day := -1
var _leiri: Node3D = null
var _kesken := false  # kohtaus tai kisa käynnissä
var kohtaus: RefCounted = null  # käynnissä oleva välikohtaus (testi)
var kisa_peli: Node = null  # käynnissä oleva löylykisa (testi)
var heli_peli: Node3D = null  # käynnissä oleva helikopterikisa laiturilla (testi, main.gd _minigame_open)
var _heli_day := -1


func _init() -> void:
	talkers = [PUHUJA]
	neittavalla = true


func _t() -> Object:
	return game.quests.tarina


func mukana() -> bool:
	return _t().lippu("porukka_loyly")


## Juoni on auki: sauna on korjattu, mopo on oma ja ensilöylyistä on nukuttu yö.
func avoinna() -> bool:
	return _t().lippu("tynnyrisauna_tehty") and _t().naytos >= 2 and game.day > int(game.quests.done_day.get("t_loylyt", 0))


## Onko porukka nyt laavulla kellon mukaan.
func laavulla() -> bool:
	if game.rikos_osa("porukka_tuparit").poissa():  # mopon kyydissä tai kämpässä
		return false
	return avoinna() and game._between(game.clock_min, ILTA if mukana() else HEREILLA)


## Leiri näkyvissä nyt (main.gd door_hidden: laavun oma E-kohde väistyy, istuminen ja makkara ovat puheessa).
func leirissa() -> bool:
	return _leiri != null and is_instance_valid(_leiri) and _leiri.visible


func aamu(at_m: bool) -> String:
	if at_m and avoinna() and not _t().lippu("porukka_tavattu") and (_savu_day < 0 or game.day - _savu_day >= 3):
		_savu_day = game.day
		_t().aseta_lippu("porukka_savu")
		return SAVU
	return ""


func tick(_e: bool) -> void:
	if _kesken:
		return
	var mt: Node = game.mopo_trip
	var vl: Node3D = mt.neittava
	if mt.alue != "neittava" or vl == null or not vl.built or vl.laavu_fire == Vector3.ZERO:
		return
	var walk: Node3D = mt.on_foot if mt.on_foot != null else mt.mopo
	var d: float = (vl.to_global(vl.laavu_fire) as Vector3).distance_to(walk.global_position)
	var pitaa := laavulla()
	if _leiri == null or not is_instance_valid(_leiri):
		_leiri = null
		if not pitaa or d > RAKENNA_M:
			return
		_leiri = Leiri.new()
		_leiri.name = "Porukka"
		vl.add_child(_leiri)
		_leiri.jutut = KUPLAT
		_leiri.setup(vl)
	elif _leiri.visible != pitaa and d > VAIHTO_M:
		_leiri.visible = pitaa
		_leiri.process_mode = Node.PROCESS_MODE_INHERIT if pitaa else Node.PROCESS_MODE_DISABLED
	if not _leiri.visible or game._talk_box.is_open():
		return
	_leiri.target = walk
	var jalan: bool = mt.on_foot != null
	if not _t().lippu("porukka_tavattu"):
		if d < KOHTAA_M and (jalan or absf(mt.mopo.speed) < 5.0):
			kohtaa()
		return
	if d < PUHE_M:
		game._talk_hint(PUHUJA, _leiri, jalan)


# --- Kohtaaminen ja kisa ----------------------------------------------------------------------------------------------

func _alkaa(tila := "cutscene") -> void:
	_kesken = true
	game._act_begin(tila)
	if _leiri != null:
		game.cutscene.hide_nodes.append(_leiri)


func _loppuu() -> void:
	if _leiri != null:
		game.cutscene.hide_nodes.erase(_leiri)
		_leiri.visible = true
	game._act_end()
	_kesken = false
	kohtaus = null


## Leirin kehyksen piste (nuotio origo, +Z järvelle, +X saunalle) maailmassa maan pinnalla, myös ennen leirin rakentamista.
func piste(q: Vector3) -> Vector3:
	var vl: Node3D = game.mopo_trip.neittava
	var d := Vector3(vl.laavu_lake.x, 0, vl.laavu_lake.y).normalized()
	var l: Vector3 = vl.laavu_fire + Basis(Vector3.UP.cross(d), Vector3.UP, d) * q
	return vl.to_global(Vector3(l.x, vl.h(l.x, l.z), l.z))


## Pelaaja nuotion järven puolelle, puhe-etäisyydelle (kohtaus alkoi jopa 15 m päästä mopon selästä).
func _nuotiolle() -> void:
	game.walker_out.global_position = piste(Vector3(0.9, 0, 2.2)) + Vector3(0, 0.3, 0)
	game.walker_out.velocity = Vector3.ZERO
	var vl: Node3D = game.mopo_trip.neittava
	game.walker_out.global_rotation.y = _leiri.global_rotation.y if _leiri != null else vl.global_rotation.y + atan2(vl.laavu_lake.x, vl.laavu_lake.y)


## Kohtauksen kamera väistää laavun ja mökin metsän rungot (sama rajaus kuin main.gd _tynnyri_kuljetus, V-236).
func _uusi_kohtaus() -> RefCounted:
	var vl: Node3D = game.mopo_trip.neittava
	return Kohtaus.new(game.cutscene, vl, game.mokki._forests + [vl.forest])


func kohtaa() -> void:
	_alkaa()
	kohtaus = _uusi_kohtaus()
	kohtaus.kohtaaminen(KOHTAAMINEN, func() -> void:
		_t().aseta_lippu("porukka_tavattu")
		_loppuu()
		_nuotiolle()
		game._save_game()
		game._talk_open(PUHUJA, _leiri, TERVE.ennen[0]))


## Kisaajat: pelaaja, Joni, Esa ja löylynheittäjä Korpi-Kalle.
static func kisaajat() -> Array:
	return [{"id": "pelaaja", "name": "Sinä", "look": Looks.player()}, {"id": "joni", "name": "Joni", "look": Looks.JONI},
		{"id": "esa", "name": "Esa", "look": Looks.ESA}, {"id": "kalle", "name": "Kalle", "look": Korpikeittaja.KALLE}]


func kisaa() -> void:
	_alkaa("minigame")
	var vl: Node3D = game.mopo_trip.neittava
	var ankkuri := Node3D.new()
	vl.add_child(ankkuri)
	ankkuri.global_position = (vl.barrel_frame() as Transform3D).origin
	var g := Kisa.new()
	g.anchor = ankkuri
	g.sun = game._sun
	g.people = kisaajat()
	g.lines = LOYLY
	g.paasi_jo = mukana()
	g.finished.connect(func(r: Dictionary) -> void:
		ankkuri.queue_free()
		_kisa_loppu(r))
	game.add_child(g)
	kisa_peli = g


func _kisa_loppu(r: Dictionary) -> void:
	kisa_peli = null
	_loppuu()
	_nuotiolle()
	if r.get("luovutti", false):
		game._show_message("Lähdit lauteilta kesken. Joni nauraa vielä nuotiollakin.", 3.0)
		return
	kisoja += 1
	voittoja += 1 if r.get("voitto", false) else 0
	game._advance_clock(45.0)
	game.walker_out.stamina = 100.0
	game.walker_out.exhausted = false
	game.kalle_keikka.pese("sauna")
	if game._once_today("tynnyrisauna"):
		game.tilat.add("stressi", 0.3)
		game.tilat.add("vasymys", 0.2)
		game.tilat.add("kipu", 0.2)
	game.tilat.add("moraali", 0.15 if r.get("voitto", false) else 0.05)
	if r.get("paasi", false) and not mukana():
		_porukkaan()
		return
	game._save_game()
	game._show_message("Löylykisa: %s. Kisoja %d, voittoja %d." % ["voitit" if r.get("voitto", false)
		else "kestit toisen yli" if r.get("paasi", false) else "lähdit ekana", kisoja, voittoja], 3.5)


## Helikopterikisa Keskimmäisen laiturilla: pelaaja, Joni ja Esa rivissä laiturin keskellä kasvot sivulle järvelle
## (veneen vastaiselle puolelle), kamera veden päällä. Leirin pojat ja kävelijä piiloon (pelissä omat alastomat hahmot).
func heli_kisaa() -> void:
	_alkaa("minigame")
	_heli_day = game.day
	var vl: Node3D = game.mopo_trip.neittava
	var fr := Node3D.new()  # Keskimmäisen mökkikehys (laiturin paikka mökin koordinaateissa, kuten kalastus)
	vl.add_child(fr)
	fr.transform = vl.north_frame
	var dk: Array = vl.north_dock_local()
	var d: Vector2 = (dk[1] as Vector2).normalized()
	var side: Vector2 = Mokki.keskimmainen_layout().side  # veneen puoli
	var z := -Vector3(side.x, 0, side.y).normalized()
	var x := Vector3.UP.cross(z).normalized()
	var keski: Vector3 = (dk[0] as Vector3) - Vector3(d.x, 0, d.y) * 4.0  # laiturin pää (kansi) 4 m rantaan päin
	var g := Heli.new()
	g.transform = Transform3D(Basis(x, Vector3.UP, z), keski + Vector3(0, 0.04, 0))
	g.player_look = Cutscene.sauna_look(Looks.player())
	g.vastustajat = [{"nimi": "Joni", "look": Cutscene.sauna_look(Looks.JONI)}, {"nimi": "Esa", "look": Cutscene.sauna_look(Looks.ESA)}]
	g.repliikit = HELI
	g.otsikko = "HELIKOPTERIKISA · KESKIMMÄINEN"
	g.drunk = game.tilat.value("humala")
	if _leiri != null:
		_leiri.visible = false
	CamCtl.free_mouse = true
	game.tilat.first("helikopterikisa", 0.3)
	g.finished.connect(func(me: int, muut: Array, quit: bool) -> void:
		fr.queue_free()
		_heli_loppu(me, muut, quit))
	fr.add_child(g)
	heli_peli = g


func _heli_loppu(me: int, muut: Array, quit: bool) -> void:
	heli_peli = null
	CamCtl.free_mouse = false
	_loppuu()
	_nuotiolle()
	game._advance_clock(15.0)
	if quit:
		game._show_message("Lopetit helikopterikisan kesken. Joni nauraa vielä nuotiollakin.", 3.0)
		return
	var paasi := me > (muut.min() as int)
	var voitto := me > (muut.max() as int)
	game.tilat.add("moraali", 0.15 if voitto else 0.05)
	if voitto:
		game.tilat.first("helikopterikisa_voitto", 0.3)
	if paasi and not mukana():
		_porukkaan()
		return
	game._save_game()
	game._show_message("Helikopterikisa: sää %d, Joni %d, Esa %d. %s" % [me, muut[0], muut[1], "Voitit molemmat!" if voitto
		else "Voitit toisen." if paasi else "Pojat pyöritti paremmin."], 3.5)


func _porukkaan() -> void:
	_alkaa()
	kohtaus = _uusi_kohtaus()
	kohtaus.jalkeen(JALKEEN, func() -> void:
		_t().aseta_lippu("porukka_loyly")
		_loppuu()
		_nuotiolle()
		game.tilat.add("moraali", 0.2)
		game._save_game()
		Sfx.palaute("onnistuminen")
		game._show_message("Olet laavun porukassa. Joni ja Esa ovat laavulla iltaisin.", 4.5))


# --- Puhe nuotiolla ---------------------------------------------------------------------------------------------------

func hello(who: String) -> String:
	if who != PUHUJA:
		return ""
	var yo: String = game.rikos_osa("porukka_yo").terve()
	return yo if yo != "" else (TERVE.mukana if mukana() else TERVE.ennen).pick_random()


func options(who: String, o: Array) -> void:
	if who != PUHUJA:
		return
	o.append(game._opt("porukka_kisa", "Löylykisa tynnyrisaunassa", true, "", not mukana()))
	o.append(game._opt("porukka_heli", "Helikopterikisa laiturilla", _heli_day != game.day, "kerran päivässä", not mukana()))
	if game.has_sausage:
		o.append(game._opt("porukka_istu", "Paista makkara nuotiolla"))
	elif mukana() and _makkara_day != game.day:
		o.append(game._opt("porukka_makkara", "Ota makkara Esalta ja paista se"))
	else:
		o.append(game._opt("porukka_istu", "Istahda nuotiolle"))
	if mukana():
		o.append(game._opt("porukka_olut", "Ota Sandels Jonin rinkasta", _olut_day != game.day, "yksi päivässä"))
	o.append(game._opt("porukka_juttu", "Juttele"))


func choose(id: String) -> bool:
	if not id.begins_with("porukka_"):
		return false
	match id:
		"porukka_kisa":
			game._talk_box.close()
			kisaa()
		"porukka_heli":
			game._talk_box.close()
			heli_kisaa()
		"porukka_istu":
			game._talk_box.close()
			_istu()
		"porukka_makkara":
			_makkara_day = game.day
			game.has_sausage = true
			game._talk_box.close()
			_istu()
		"porukka_olut":
			_olut_day = game.day
			game.beers += 1
			game.walker_out.set_carrying(game.beers > 0)
			game._talk_box.reply("Joni: \"Siinä. Vahva ja pehmeä, niinku mun lyönti.\"", game._talk_options(), "Sandels +1. Kaljoja mukana %d." % game.beers)
		"porukka_juttu":
			game._talk_box.reply(JUTUT.pick_random(), game._talk_options(), "")
	return true


## Nuotiolla istuminen ja makkaranpaisto kuten ilman porukkaa (main.gd _laavu_rest); pojat jäävät näkyviin vastapäiselle
## penkille, vain leirin oma tuli väistyy kohtauksen tulen tieltä.
func _istu() -> void:
	if game.has_sausage and _leiri != null:
		var tuli: Node3D = _leiri.tuli
		game.cutscene.hide_nodes.append(tuli)
		game._laavu_rest()
		while game.cutscene.busy:
			await game.get_tree().process_frame
		game.cutscene.hide_nodes.erase(tuli)
		tuli.visible = true
		return
	game._laavu_rest()


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("rikos_porukka", "tila", {"kisoja": kisoja, "voittoja": voittoja, "makkara": _makkara_day, "olut": _olut_day, "savu": _savu_day,
		"heli": _heli_day})


func load_from(cfg: ConfigFile) -> void:
	var d := _ints(cfg.get_value("rikos_porukka", "tila", {}))
	kisoja = d.get("kisoja", 0)
	voittoja = d.get("voittoja", 0)
	_makkara_day = d.get("makkara", -1)
	_olut_day = d.get("olut", -1)
	_savu_day = d.get("savu", -1)
	_heli_day = d.get("heli", -1)
	if _leiri != null and is_instance_valid(_leiri):
		_leiri.queue_free()
	_leiri = null
