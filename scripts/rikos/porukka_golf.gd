extends "res://scripts/rikos/osa.gd"
## Laavun porukka, vaihe 2: Jonin haave eli Neittävä Golf (docs/tarinarunko.md "Sivujuoni: Laavun porukka"). Tapahtuu mökin
## kävelyalueella (mokki.gd kehys), jossa osien tick ei pyöri: main.gd _outside_logic kutsuu tick_mokki().
##
## Liput järjestyksessä:
##   golf_haave    Joni lyö päivisin palloja Kotipellolle ja kertoo haaveestaan
##   golf_isanta   Kaisuan isännän niittokoneeseen meni pallo: pelaaja lupaa kerätä pallot
##   golf_pallot   PALLOJA palloa kerätty pellolta (Esa on merkannut jokaisen risulla)
##   golf_kesanto  isäntä antaa kesannon lammen takaa
##   golf_purkit   Santulta kolme kahvipurkkia reiiksi
##   golf_rata     talkoot: kolme väylää (golf_kohtaus.gd talkoot, golf_rata.gd NEITTAVA)
##   golf_kierros  ensimmäinen kierros pelattu; sen jälkeen kierros ja harjoituslyönnit aina, kun pojat ovat kentällä

const Looks := preload("res://scripts/looks.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Paikat := preload("res://scripts/golf_paikat.gd")
const Rata := preload("res://scripts/golf_rata.gd")
const Peli := preload("res://scripts/golf_game.gd")
const Puhe := preload("res://scripts/porukka_golf_puhe.gd")
const Kohtaus := preload("res://scripts/golf_kohtaus.gd")

const JONI := "golf_joni"
const ESA := "golf_esa"
const PAIVA := Vector2(9.5 * 60.0, 15.0 * 60.0)  # päivällä pellolla tai kentällä, illalla laavulla (rikos/porukka.gd ILTA)
const PALLOJA := 12
const LYO := Vector2(-162.2, 32.2)  # Kotipellon länsilaita, pihatien ja heinän välissä Kaisuan puolella (lähin puu yli 20 m), lyönti itään
const LYO_SUUNTA := Vector2(1.0, 0.14)
const ESA_P := Vector2(-34.5, 10.0)  # metsästyslavan luona (mokki.gd HUNT_LOCAL -30, 5)
const KLUBI := Vector2(-420.5, 400.5)  # ensimmäisen tiin takana
const KOTIPELTO := [Vector2(-167, 50), Vector2(-161, 32), Vector2(-150, 13), Vector2(-54, 16), Vector2(-53, 50), Vector2(-99, 72),
	Vector2(-110, 82), Vector2(-152, 104), Vector2(-174, 75)]
const PUHE_M := 3.6
const HARJOITUS := {"nimi": "Kotipelto", "vaylat": [{"nimi": "Harjoituspelto", "par": 1, "tii": LYO, "kuppi": Vector2(-66, 45.0),
	"linja": [], "leveys": 0.0, "griini": 0.02}]}

const TERVE := {
	JONI: {
		"alku": ["Saunamestari! Seiso siinä. Älä hengitä.", "No mutta. Tuu kattomaan, tää on hyvä kohta peltoa."],
		"haave": ["Isäntä kävi. Se ei ollu tyytyväinen. Siinä oli jotain munasta.", "Mää en lyö enää. Paitsi tän."],
		"kesanto": ["Kuulin jo! Oma kesanto! Esa on ollu siellä aamusta mittaamassa.", "Purkit puuttuu. Ilman purkkia se on vaan kävelyä."],
		"rata": ["Tervetuloa klubille. Jäsenmaksu on yks pallo, minkä löydät ite.", "Klubimestari Joni, päivää.", "Kenttä on auki. Lehmät on katsomossa."],
	},
	ESA: {
		"alku": ["Päivää.", "Istu. Kuuntele hetki.", "Täälä on hyvä. Ei golfia."],
		"rata": ["Niitin griinin. Viikatteella.", "Kakkosella oli aamulla hirvi. Seiso griinillä.", "Hyvä keli."],
	},
}
const HAAVE := "Joni: \"Kattele tuota. Neittävällä on järvi, laavu ja lava. Mitä puuttuu? Golf! Lähin kenttä on viidenkymmenen kilsan päässä, ja sinne pitää olla kaulus. Mää haluan kentän, jonne pääsee mopolla. Kolme reikää. Enempää ei tarvi, kolme on jo sarja.\""
const NEUVO := "Joni: \"Kolme juttua. Yks: vie maila taakse ja kato mittaria, lukitse voima lipun kohdalla. Kaks: osu, kun mittari on valkosella viivalla. Liian aikasin, menee vasempaan. Liian myöhään, menee mettään. Kolme: älä kysy Esalta.\""
const JONI_JUTUT := [
	"Joni: \"Tasoitus kakskytkuus. Se tarkottaa, että mää saan lyödä kakskytkuus kertaa enemmän ku joku toinen.\"",
	"Joni: \"Näin telkkarista, että Skotlannissa ne pelaa lampaitten seassa. Meillä on lehmät. Lehmä on isompi este.\"",
	"Joni: \"Valkoset housut on virhe. Tiedän sen. Mutta golfissa pitää kärsiä.\"",
	"Joni: \"Kerran löin puhtaan. Ykskytkolme vuotta sitten Oulussa. Mää muistan sen joka ilta.\"",
	"Joni: \"Rinkassa on Sandels, pallot ja sadetakki. Sadetakki on siellä, että se ei sataisi.\"",
]
const ESA_JUTUT := [
	"Esa: \"Joni lyö. Mää ettin. Se on työnjako.\"",
	"Esa: \"Karttaan pitää piirtää myös se, mitä ei oo. Muuten sinne menee joku.\"",
	"Esa: \"Hiljaa istuessa näkee enemmän ku kävellessä.\"",
	"Esa: \"Tuo lava on hyvä. Portaissa on yks löysä askel. Kolmas.\"",
]
## Esan jälkioppi: yksi kerrallaan, viimeinen toistuu satunnaisesti. Käytännön neuvot sudesta ja karhusta (yövahti, vaihe 3).
const JALJET := [
	"Esa: \"Hirvi. Sorkka on pitkä ku kämmen. Jos sorkat on levällään, se on juossu.\"",
	"Esa: \"Jänis. Isot jäljet edessä, pienet takana. Se hyppää omien käpälien yli. Kulkee siis tuonne päin, ei tuonne.\"",
	"Esa: \"Kettu menee suoraa viivaa ku helminauha. Koira haahuilee. Koiralla ei oo kiire mihinkään.\"",
	"Esa: \"Susi on ku iso koira, mutta astuu omiin jälkiinsä. Ja jos niitä on monta, ne astuu samoihin. Näyttää yheltä.\"",
	"Esa: \"Karhulla on viis varvasta ja kynnet eessä. Jos se tulee vastaan, älä juokse. Puhu sille rauhassa ja peräänny. Jutella voi vaikka säästä.\"",
	"Esa: \"Susi ei tuu tulelle eikä metelille. Sen takia mää en oo huolissani, ku Joni on mukana.\"",
]
const ISANTA_VIHAINEN := "Niittokoneeseen meni valkonen muna! Kovaks keitetty. Terä ei tykänny. Onko sun kaveriksia?"
const ISANTA_LUPAUS := "Isäntä: \"Golfpalloja. Vai golf. No niin. Pallot pois ennen ku lehmät löytää ne, ja sille pojalle terveisiä: kotipelto on kotipelto.\""
const ISANTA_KESANTO := "Isäntä: \"Kakstoista. Mää laskin yheksän.\" Isäntä katsoo palloja ja sitten lammelle päin. \"No kuule. Tuola lammen takana on kesanto. EU maksaa siitä, ettei siinä kasva mitään. Golf ei kasva. Lyökää siellä. Niitän sen teille kerran, jos saan ite joskus kokeilla.\""
const SANTTU_PURKIT := "Santtu: \"Kahvipurkkeja? Niitä on saunan alla kolmetoista. Yhessä on nauloja, kahessa matoja ja yhessä isän hampaat. Ota nuo kolme, niissä on ollu vaan kahvia. Mihin te niitä tarviitte? ...Golfiin. No niin. Mää tuun kattomaan.\""

var kierroksia := 0
var voittoja := 0
var paras := 0  # paras kierros (lyöntiä), 0 = ei pelattu
var pisin := 0  # pisin harjoituslyönti (m)
var holareita := 0
var keratty := {}  # pallon numero -> true
var _jalki := 0
var _pano_day := -1
var _kesken := false
var peli: Node3D = null  # käynnissä oleva peli (testi)
var kohtaus: RefCounted = null
var paikat: Node3D = null  # golf_paikat.gd: Joni ja Esa päivällä
var _paikat_tyyppi := ""  # "pelto" tai "kentta"
var pallot: Node3D = null
var rata: Node3D = null
var _harj: Node3D = null
var _rakentuu := false


func _init() -> void:
	talkers = [JONI, ESA]


func _t() -> Object:
	return game.quests.tarina


func _l(nimi_: String) -> bool:
	return _t().lippu("golf_" + nimi_)


func auki() -> bool:
	return game.rikos_osa("porukka").mukana()


## Ovatko pojat nyt pellolla tai kentällä kellon mukaan.
func paivalla() -> bool:
	return auki() and game._between(game.clock_min, PAIVA)


static func maa(x: float, z: float) -> float:
	return Mokki.mesh_h(x, z)


func _lp() -> Vector3:
	return game.mokki.to_local(game.player.global_position)


# --- Joka ruutu mökin alueella ----------------------------------------------------------------------------------------

## true = tämä osa otti vihjeen ja E:n.
func tick_mokki() -> bool:
	if _kesken:
		return true
	if game.mokki == null or not game.mokki.built or not auki():
		return false
	var p := _lp()
	_paikat_ajan_tasalle(p)
	_pallot_ajan_tasalle(p)
	_rata_ajan_tasalle(p)
	var jalan: bool = game.player == game.walker_out
	if not jalan and (game.mopo_trip == null or game.player != game.mopo_trip.mopo):
		return false  # traktorissa tai puimurissa
	if paikat != null:
		paikat.target = game.player
	if game._talk_box.is_open():
		return false
	if pallot != null and jalan and not _l("pallot"):
		var e: Array = pallot.lahin_pallo(p, 1.9)
		if not e.is_empty():
			game._hint.text = "[E] Poimi pallo (%d/%d)" % [keratty.size() + 1, PALLOJA]
			if Input.is_action_just_pressed("interact"):
				poimi(e)
			return true
	if paikat != null and paikat.visible:
		for a: Array in [[JONI, paikat.joni], [ESA, paikat.esa]]:
			if a[1] != null and Vector2(p.x - a[1].position.x, p.z - a[1].position.z).length() < PUHE_M:
				game._talk_hint(a[0], a[1], jalan)
				return true
	return false


## Näkeekö pelaaja paikan nyt: porukka ei ilmesty eikä katoa silmien edessä.
func _silmissa(q: Vector3, p: Vector3) -> bool:
	var d := p.distance_to(q)
	if d < 18.0:
		return true
	if d > 110.0:
		return false
	var cam: Camera3D = game.get_viewport().get_camera_3d()
	return cam != null and cam.is_position_in_frustum(game.mokki.to_global(q + Vector3.UP))


func _paikat_ajan_tasalle(p: Vector3) -> void:
	var tyyppi := "" if not paivalla() else ("kentta" if _l("rata") else "pelto")
	if tyyppi == _paikat_tyyppi:
		return
	for q: Vector3 in _paikan_pisteet(_paikat_tyyppi) + _paikan_pisteet(tyyppi):
		if _silmissa(q, p):
			return
	if tyyppi != "" and p.distance_to(_paikan_pisteet(tyyppi)[0]) > 420.0:
		return
	if paikat != null:
		paikat.queue_free()
		paikat = null
	_paikat_tyyppi = tyyppi
	if tyyppi != "":
		luo_paikat(tyyppi)


func _paikan_pisteet(tyyppi: String) -> Array:
	var o: Array = [] if tyyppi == "" else ([KLUBI] if tyyppi == "kentta" else [LYO, ESA_P])
	return o.map(func(q: Vector2) -> Vector3: return Vector3(q.x, maa(q.x, q.y), q.y))


## Vapaa paikka pisteen luota: ei puunrunkoa r:n sisällä eikä vettä.
func _vapaa(p: Vector2, r: float) -> Vector2:
	for k in 60:
		var q := p + Vector2.from_angle(k * 2.4) * 0.45 * sqrt(float(k))
		if Mokki.vesi_y(q.x, q.y) > -1000.0:
			continue
		var ok := true
		for f: Node3D in game.mokki._forests:
			if is_instance_valid(f) and not f.trunks_near(game.mokki.to_global(Vector3(q.x, 0, q.y)), r, 0.6).is_empty():
				ok = false
				break
		if ok:
			return q
	return p


func luo_paikat(tyyppi: String) -> void:
	_paikat_tyyppi = tyyppi
	var n := Paikat.new()
	n.name = "Golfpaikat"
	n.maa = maa
	n.hiljaa = func() -> bool: return game._talk_box.is_open()
	game.mokki.add_child(n)
	paikat = n
	if tyyppi == "pelto":
		n.jutut_joni = ["Suora. Melkein.", "Se jäi heinään. Esa merkkaa.", "Tuuli.", "Tuossa oli jo ajatusta.", "Noin! ...ei."]
		n.jutut_esa = ["Tikka.", "Joni löi taas metsään.", "Kolmastoista."]
		n.lyomapaikka(_vapaa(LYO, 2.6), LYO_SUUNTA)
		var q := _vapaa(ESA_P, 1.2)
		n.istuja(q, Vector2(-0.35, 1.0))
	else:
		n.jutut_joni = ["Lämmittelyä.", "Tää lähtee ykkösen griinille. Ei lähtenyt.", "Klubilla on säännöt. Esa ei kerro niitä."]
		n.jutut_esa = ["Griini on kunnossa.", "Kakkosella nousee sumu.", "Joni laski lyönnit väärin. Taas."]
		var k: Node3D = n.klubi(KLUBI, Vector2(-1.0, -0.1))
		n.esa_klubille(k)
		n.lyomapaikka(Vector2(-427.0, 392.5), Vector2(-1.0, -0.16))
		if game.rikos_osa("porukka_open").kisapaiva():
			juhlat()


## Neittävän Openin juhlapaikka klubitalolle: banderolli, koroke ja pokaali kannolla (rikos/porukka_open.gd).
func juhlat() -> void:
	var k: Node3D = paikat.get_node_or_null("Klubitalo") if paikat != null else null
	if k == null or k.has_node("Banderolli"):
		return
	var Open := preload("res://scripts/open_kohtaus.gd")
	var pinta := func(l: Vector3) -> Vector3:
		var w := k.transform * l
		return k.transform.affine_inverse() * Vector3(w.x, maa(w.x, w.z), w.z)
	Open.juhlapaikka(k, pinta)
	var p := preload("res://scripts/golf_mallit.gd").pokaali()
	k.add_child(p)
	p.position = (pinta.call(Open.KANTO) as Vector3) + Vector3(0, 0.62, 0)
	p.rotation.y = PI + 0.25


## Kerättävät pallot: samat paikat joka kerta, Kotipellon keski- ja itäosassa (25–100 m lyöntipaikasta).
static func pallopaikat() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1996
	var out: Array = []
	var poly := PackedVector2Array(KOTIPELTO)
	while out.size() < PALLOJA:
		var q := Vector2(rng.randf_range(-136, -58), rng.randf_range(14, 100))
		if not Geometry2D.is_point_in_polygon(q, poly):
			continue
		var ok := true
		for k in poly.size():
			if Geometry2D.get_closest_point_to_segment(q, poly[k], poly[(k + 1) % poly.size()]).distance_to(q) < 3.0:
				ok = false
		for e: Array in out:
			if q.distance_to(e[0]) < 11.0:
				ok = false
		if ok:
			out.append([q, out.size() + 1])
	return out


func _pallot_ajan_tasalle(p: Vector3) -> void:
	var pitaa := _l("isanta") and not _l("pallot") and keratty.size() < PALLOJA
	if pallot == null and pitaa and Vector2(p.x + 97.0, p.z - 50.0).length() < 260.0:
		pallot = Paikat.new()
		pallot.name = "Golfpallot"
		pallot.maa = maa
		game.mokki.add_child(pallot)
		pallot.merkit(pallopaikat().filter(func(e: Array) -> bool: return not keratty.has(e[1])))
	elif pallot != null and not pitaa:
		pallot.queue_free()
		pallot = null


const POIMINNAT := ["Ensimmäinen. Risussa lukee puukolla kaiverrettuna: 1.", "Tähän on purtu. Hampaanjäljet ovat pienet.", "Pallossa lukee JONI, ja sen alla: palauta.",
	"Tämä on syvällä. Kaivoit sormella.", "Kananmuna. Ei, pallo se on.", "Puolet kasassa. Esan nauha kestää tuulen.", "Risun vieressä on hirven sorkanjälki. Sekin on merkattu.",
	"Tämän päällä istui sammakko.", "Isäntä katselee pihan laidalta ja laskee.", "Kymmenes. Taskut kolisevat.", "Yksi puuttuu. Se on aina se viimeinen.", "Kaikki kaksitoista! Vie ne isännälle."]


func poimi(e: Array) -> void:
	keratty[int(e[1])] = true
	pallot.ota_pallo(e)
	Sfx.nappi("poiminta", -4.0)
	game._show_message("Palloja %d/%d. %s" % [keratty.size(), PALLOJA, POIMINNAT[mini(keratty.size(), PALLOJA) - 1]], 3.2)
	if keratty.size() >= PALLOJA:
		_t().aseta_lippu("golf_pallot")
		Sfx.palaute("onnistuminen")
		game._save_game()


## Rata rakennetaan, kun pelaaja tulee lähemmäs (väylä kerrallaan, ettei ruutu jää jumiin).
func _rata_ajan_tasalle(p: Vector3) -> void:
	if rata == null and not _rakentuu and _l("rata") and Vector2(p.x + 560.0, p.z - 360.0).length() < 430.0:
		tee_rata()


func tee_rata() -> void:
	if rata != null or _rakentuu:
		return
	_rakentuu = true
	var r := Rata.new()
	r.name = "NeittavaGolf"
	game.mokki.add_child(r)
	await r.setup_vaiheittain(Rata.NEITTAVA, Mokki.mesh_h, Mokki.vesi_y, Mokki.in_field, game.mokki._forests)
	await r.rakenna_vaiheittain()
	rata = r
	_rakentuu = false


# --- Pelit ------------------------------------------------------------------------------------------------------------

func _alkaa() -> void:
	_kesken = true
	game._act_begin("minigame")
	for n in [paikat, game.walker_out, game.mopo_trip.mopo if game.mopo_trip != null else null]:
		if n != null and is_instance_valid(n) and n.visible:
			n.visible = false
			_piilotetut.append(n)


var _piilotetut: Array = []


func _loppuu() -> void:
	for n in _piilotetut:
		if is_instance_valid(n):
			n.visible = true
	_piilotetut.clear()
	game._act_end()
	_kesken = false
	peli = null
	kohtaus = null


func _kaynnista(r: Node3D, ketka: Array, laji: String) -> Node3D:
	_alkaa()
	r.ohita = [(game.walker_out as CollisionObject3D).get_rid()]
	if game.mopo_trip != null and game.mopo_trip.mopo != null:
		r.ohita.append((game.mopo_trip.mopo as CollisionObject3D).get_rid())
	var g := Peli.new()
	g.rata = r
	g.laji = laji
	g.pelaajat = ketka.map(func(id: String) -> Dictionary: return Puhe.pelaaja(id))
	g.kerronta = Puhe.KERRONTA
	g.drunk = game.tilat.value("humala")
	peli = g
	return g


## Kierros Neittävä Golfissa. ketka = pelaajien järjestys ensimmäisellä tiillä.
func kierros(ketka := ["joni", "esa", "pelaaja"]) -> void:
	if rata == null:
		while _rakentuu:
			await game.get_tree().process_frame
		if rata == null:
			await tee_rata()
	var g := _kaynnista(rata, ketka, "kierros")
	g.finished.connect(_kierros_loppu)
	rata.add_child(g)


func _kierros_loppu(r: Dictionary) -> void:
	_loppuu()
	_tiille()
	if r.luovutti:
		game._advance_clock(20.0)
		game._show_message("Kierros jäi kesken. Esa veti korttiin viivan. Se oli suora viiva.", 3.5)
		return
	var eka := not _l("kierros")
	var oma := 0
	for x: int in r.tulokset.pelaaja:
		oma += x
	kierroksia += 1
	var voitto: bool = r.sijat[0] == "pelaaja"
	voittoja += 1 if voitto else 0
	paras = oma if paras == 0 else mini(paras, oma)
	holareita += (r.holarit as Array).count("pelaaja")
	game._advance_clock(75.0)
	game.tilat.add("moraali", 0.2 if voitto else 0.1)
	if game._once_today("golf"):
		game.tilat.add("stressi", -0.2)
	_t().aseta_lippu("golf_kierros")
	var t := "%s. Lyöntejä %d (par %d), paras %d." % ["Voitit kierroksen" if voitto else "Sija %d" % (r.sijat.find("pelaaja") + 1), oma, r.par, paras]
	if voitto and _pano_day != game.day:
		_pano_day = game.day
		game.beers += 1
		game.walker_out.set_carrying(game.beers > 0)
		t += " Joni maksaa Sandelsilla."
	if eka:
		t = "Neittävä Golf on avattu. " + t
	game._save_game()
	game._show_message(t, 4.5)


## Pelaaja klubitalon eteen kierroksen jälkeen.
func _tiille() -> void:
	var q := Vector3(KLUBI.x - 3.4, 0, KLUBI.y + 0.6)
	q.y = maa(q.x, q.z) + 0.25
	game.walker_out.global_position = game.mokki.to_global(q)
	game.walker_out.velocity = Vector3.ZERO


## Viisi palloa pellolle (Kotipelto) tai ykköstiiltä kesannolle: pisin lyönti muistiin.
func harjoittele() -> void:
	var r: Node3D = rata if _paikat_tyyppi == "kentta" and rata != null else _harjoitusrata()
	var tii := Vector2(paikat._lyo_p.x, paikat._lyo_p.z)
	var g := _kaynnista(r, ["pelaaja"], "harjoitus")
	g.harjoitus_paikka = Vector3(tii.x, maa(tii.x, tii.y), tii.y)
	g.harjoitus_suunta = paikat._lyo_s
	g.finished.connect(_harjoitus_loppu)
	r.add_child(g)


func _harjoitusrata() -> Node3D:
	if _harj == null:
		_harj = Rata.new()
		_harj.name = "Harjoituspelto"
		game.mokki.add_child(_harj)
		_harj.setup(HARJOITUS, Mokki.mesh_h, Mokki.vesi_y, Mokki.in_field, game.mokki._forests)
		_harj.pinta_ulko = func(x: float, z: float) -> String: return "raffi" if Mokki.in_field(Vector2(x, z)) else "metsa"
	_harj.valitse(0)
	return _harj


func _harjoitus_loppu(r: Dictionary) -> void:
	_loppuu()
	if r.luovutti:
		return
	game._advance_clock(15.0)
	var pituus := roundi(r.pisin)  # samoin pyöristettynä kuin pelin ruudussa (golf_game.gd)
	var uusi := pituus > pisin
	pisin = maxi(pisin, pituus)
	game._save_game()
	game._show_message("Pisin %d m%s. Joni: \"%s\"" % [pituus, ", uusi ennätys" if uusi and pisin > 0 else "",
		"Mistä sää tuon opit?" if r.pisin > 115.0 else "Hyvä alku. Mulla meni siihen viis vuotta." if r.pisin > 80.0 else "Pallo liikku. Se on tärkeintä."], 4.0)


## Talkoot kesannolla: välikohtaus, jonka aikana rata syntyy.
func talkoot() -> void:
	_alkaa()
	game.state = "cutscene"
	if rata == null:
		await tee_rata()
	var k := Kohtaus.new(game.cutscene, game.mokki, rata)
	kohtaus = k
	k.talkoot(func() -> void:
		_t().aseta_lippu("golf_rata")
		if paikat != null:
			_piilotetut.erase(paikat)
			paikat.queue_free()
			paikat = null
		_paikat_tyyppi = ""
		_loppuu()
		game._advance_clock(maxf(0.0, minf(14.0 * 60.0 - game.clock_min, 180.0)) if game.clock_min < 14.0 * 60.0 else 0.0)
		luo_paikat("kentta")
		k.siivoa()
		_tiille()
		game.tilat.add("moraali", 0.25)
		game._save_game()
		Sfx.palaute("legenda")
		game._show_message("Neittävä Golf on valmis: kolme väylää Kaisuan kesannolla. Pojat ovat klubitalolla päivisin.", 5.0))


# --- Puhe -------------------------------------------------------------------------------------------------------------

func hello(who: String) -> String:
	match who:
		JONI:
			var kisa: String = game.rikos_osa("porukka_open").terve()
			if kisa != "":
				return kisa
			var a: String = "rata" if _l("rata") else "kesanto" if _l("kesanto") else "haave" if _l("haave") else "alku"
			return (TERVE[JONI][a] as Array).pick_random()
		ESA:
			return (TERVE[ESA]["rata" if _l("rata") else "alku"] as Array).pick_random()
		"isanta_kaisua":
			if auki() and _l("haave") and not _l("isanta"):
				return ISANTA_VIHAINEN
	return ""


func options(who: String, o: Array) -> void:
	match who:
		JONI:
			if not _l("haave"):
				o.append(game._opt("golf_haave", "Mitä sää täällä lyöt?", true, "", true))
			if _l("purkit") and not _l("rata"):
				o.append(game._opt("golf_talkoot", "Purkit on tässä. Mennään kesannolle", true, "", true))
			if _l("rata"):
				o.append(game._opt("golf_kierros", "Pelataan kierros (3 väylää, par 11)", true, "", not _l("kierros")))
			o.append(game._opt("golf_harjoittele", "Lyö viisi palloa"))
			o.append(game._opt("golf_neuvo", "Miten tätä lyödään?"))
			o.append(game._opt("golf_juttu_joni", "Juttele"))
		ESA:
			if _l("rata"):
				o.append(game._opt("golf_kortti", "Näytä tuloskirja"))
			o.append(game._opt("golf_jaljet", "Mitä jälkiä täällä on?"))
			o.append(game._opt("golf_juttu_esa", "Juttele"))
		"isanta_kaisua":
			if auki() and _l("haave") and not _l("isanta"):
				o.append(game._opt("golf_lupaa", "Ne on golfpalloja. Mää kerään ne pois", true, "", true))
			elif _l("pallot") and not _l("kesanto"):
				o.append(game._opt("golf_tuo", "Tässä on kaikki kaksitoista palloa", true, "", true))
		"santtu":
			if _l("kesanto") and not _l("purkit"):
				o.append(game._opt("golf_purkit", "Onko sulla kolme tyhjää kahvipurkkia?", true, "", true))


## Puhujan nimi on jo ikkunan otsikossa: 'Joni: "..."' ilman nimeä, ja yhden sitaatin rivi myös ilman lainausmerkkejä.
static func riisu(teksti: String) -> String:
	for nimi: String in ["Joni", "Esa", "Isäntä", "Santtu"]:
		if teksti.begins_with(nimi + ": \""):
			var t := teksti.substr(nimi.length() + 2)
			return t.substr(1, t.length() - 2) if t.count("\"") == 2 and t.ends_with("\"") else t
	return teksti


func _vastaa(teksti: String, info := "") -> void:
	game._talk_box.reply(riisu(teksti), game._talk_options(), info)


func choose(id: String) -> bool:
	if not id.begins_with("golf_"):
		return false
	match id:
		"golf_haave":
			_t().aseta_lippu("golf_haave")
			_vastaa(HAAVE, "Päiväkirja: Laavun porukka")
			game._save_game()
		"golf_neuvo":
			_vastaa(NEUVO)
		"golf_harjoittele":
			game._talk_box.close()
			harjoittele()
		"golf_kierros":
			game._talk_box.close()
			kierros()
		"golf_talkoot":
			game._talk_box.close()
			talkoot()
		"golf_juttu_joni":
			_vastaa(JONI_JUTUT.pick_random())
		"golf_juttu_esa":
			_vastaa(ESA_JUTUT.pick_random())
		"golf_jaljet":
			_vastaa(JALJET[_jalki] if _jalki < JALJET.size() else JALJET.pick_random(), "Esan jälkioppi %d/%d" % [mini(_jalki + 1, JALJET.size()), JALJET.size()])
			_jalki = mini(_jalki + 1, JALJET.size())
		"golf_kortti":
			_vastaa("Esa: \"%s\"" % ("Tyhjä sivu. Pelaa eka." if kierroksia == 0 else "Kierroksia %d, voittoja %d. Paras %d lyöntiä, par on 11.%s" % [kierroksia, voittoja, paras,
				" Holareita %d. Mää näin ne." % holareita if holareita > 0 else ""]), "Pisin harjoituslyönti %d m" % pisin if pisin > 0 else "")
		"golf_lupaa":
			_t().aseta_lippu("golf_isanta")
			_vastaa(ISANTA_LUPAUS, "Kerää %d palloa Kotipellolta. Esa on merkannut ne risuilla." % PALLOJA)
			game._save_game()
		"golf_tuo":
			_t().aseta_lippu("golf_kesanto")
			Sfx.palaute("onnistuminen")
			_vastaa(ISANTA_KESANTO, "Kesanto lammen takana on golfporukan")
			game._save_game()
		"golf_purkit":
			_t().aseta_lippu("golf_purkit")
			Sfx.nappi("poiminta", -4.0)
			_vastaa(SANTTU_PURKIT, "Kahvipurkit +3")
			game._save_game()
		_:
			return false
	return true


func progress(key: String) -> String:
	return "%d/%d" % [keratty.size(), PALLOJA] if key == "golf_pallot" else ""


func tavarat() -> Array:
	var o: Array = []
	if not keratty.is_empty() and not _l("kesanto"):
		o.append(["⚪", "Jonin golfpalloja %d/%d" % [keratty.size(), PALLOJA]])
	if _l("purkit") and not _l("rata"):
		o.append(["🥫", "Kolme tyhjää kahvipurkkia (Santun saunan alta)"])
	return o


## Tutkan merkit mökin kehyksessä [paikka, väri, teksti] (minimap.gd).
func merkit() -> Array:
	var o: Array = []
	if game.mokki == null or not auki():
		return o
	var k := Color(0.95, 0.42, 0.12)
	if not _l("haave") or (_l("purkit") and not _l("rata")):
		o.append([Vector3(LYO.x, 0, LYO.y), k, "G"])
	if _l("isanta") and not _l("pallot"):
		for e: Array in pallopaikat():
			if not keratty.has(e[1]):
				o.append([Vector3(e[0].x, 0, e[0].y), Color(1, 1, 1), ""])
	if _l("rata"):
		o.append([Vector3(KLUBI.x, 0, KLUBI.y), k, "G"])
	return o


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("rikos_porukka_golf", "tila", {"kierroksia": kierroksia, "voittoja": voittoja, "paras": paras, "pisin": pisin,
		"holareita": holareita, "jalki": _jalki, "pano": _pano_day})
	cfg.set_value("rikos_porukka_golf", "keratty", keratty.keys())


func load_from(cfg: ConfigFile) -> void:
	var d := _ints(cfg.get_value("rikos_porukka_golf", "tila", {}))
	kierroksia = d.get("kierroksia", 0)
	voittoja = d.get("voittoja", 0)
	paras = d.get("paras", 0)
	pisin = d.get("pisin", 0)
	holareita = d.get("holareita", 0)
	_jalki = d.get("jalki", 0)
	_pano_day = d.get("pano", -1)
	keratty.clear()
	for k in cfg.get_value("rikos_porukka_golf", "keratty", []):
		keratty[int(k)] = true
