extends "res://scripts/rikos/osa.gd"
## Vili (scripts/vili.gd), Kaisuan isännän poika ja Santun pikkuveli, Neittävän teillä: luonti, kun kartta on valmis, pysähtyminen pelaajan kohdalle ja puhe.

const ViliMopo := preload("res://scripts/vili.gd")

const PYSAHTYY := 34.0  # tältä matkalta Vili alkaa jarruttaa pelaajan luo
const PUHE_R := 6.5  # main.gd sulkee puheen yli 7 m päästä
const HELLO := ["Vili. Kaisuan isännän poika ja Santun pikkuveli. Neittävän nopein.", "No mitä. Mää käytin tätä vaan tyhjäkäynnillä. Niinku melekein.",
	"Moro! Kuulitko mut jo Nuojualta asti?", "Älä nojaa tuohon putkeen. Se on kuuma. Kaikki siinä on kuumaa."]
const MOPO := ["Seittemänkymppinen pytty, isompi kaasari ja avoin putki. Paperit on viidenkympin. Roivainen on nähny paperit.",
	"Ratas vaihettu, mäntä hiottu keittiön pöydällä. Äiti ei tykänny. Kaisuan emännän pöytä.", "Ketunhäntä antaa kolome kilometriä tunnissa lissää. Se on tutkittu."]
const KYLA := ["Kauppa meni kiinni, koulu meni kiinni. Tie on auki. Sitä mää käytän.",
	"Isä huutaa Kaisuan pihalta, että heinät pitäs hakia. Mää en kuule. Avoin putki.", "Isoveli lainas multa jakoavaimen yheksänkytkaks. Vieläki se on Santun naulassa.",
	"Öisin tuolla liikkuu yks karhu. Se väistää. Se on ainut, joka väistää."]
const SANTTU := ["Santtu on mun isoveli. Se lähti kotoa, ku ei jaksanu navettaa. Mää jäin, mutta mulla on mopo.",
	"Älä kerro Santulle, että mää kävin sen bensakanisterilla. Se luulee, että se haihtuu.",
	"Santtu opetti mut ajamaan. Nyt se sanoo, ettei tunne koko poikaa."]
## Vili kuskaa Korpi-Kallen sokeria ja tonkkia. Vain puhetta: ei vaikuta tehtäviin, mittareihin eikä pontikkakauppaan.
const TONKKA := ["Maitoa. Kirkasta maitoa. Kaisuan lehmät on semmosia.", "Kalle keittää, mää kuskaan. Sokeri mennessä, tonkka tullessa. En oo sanonu mitään.",
	"Kerran tonkka vuoti ja mopo kulki seittemänkymppiä ilman bensaa. Siitä mää sain idean.",
	"Isä luulee, että mää vien maitoa meijeriin. Meijeri suljettiin yheksänkytyks."]
const KISA := ["Sun pappatunturilla? Mää ehin käyä kotona syömässä sillä aikaa.", "Joo, heti ku saat ton kaljakorin irti."]

const MUUT := {  # muiden hahmojen jutut Vilistä: puhuja (main.gd TALKERS) -> repliikit
	"santtu": ["Pikkuveli. Hyvä poika, mutta se mopo... Mää opetin sen ajamaan, joten vika on kai mun.", "Vili kävi taas mun bensakanisterilla. Se luulee, etten mää huomaa.", "Isä ootti, että jompikumpi meistä jatkaa Kaisuaa. Mää vuokraan mökkiä ja Vili keulii."],
	"isanta_kaisua": ["Vili on meijän nuorimmainen. Santtu lähti mökkeilemään ja tämä lähti keulimaan. Kumpikaan ei lähe navettaan.", "Jos näät Vilin, niin sano, että heinät on hakematta. Kolomatta viikkoa."],
	"emanta_kaisua": ["Vili hioi männän mun leivinpöydällä. Leipä maistu öljylle juhannukseen asti.", "Santtu oli rauhallinen lapsi. Vili käveli kaheksan kuukauden ikäsenä ja putos heti rappusista."],
	"kalle": ["Vili kuskaa mulle sokerit ja vie tonkat. Paras lähetti, mitä mulla on ollu. Ainut kans.", "Mopon ääni kuuluu kilometrin päähän. Tiiän aina, että se on Vili eikä nimismies."],
	"helena": ["Santun pikkuveli? Se tarjos mulle kyytiä. Sanoin, että otan junan."],
	"kauppa_auto": ["Vili ohitti mut kerran takapyörällä. Osti silti pullan perillä."],
	"kirjastoauto": ["Vili lainas mopon korjausoppaan yheksänkytäkolme. Palautuspäivä meni jo."],
	"marjaostaja": ["Se poika toi kerran hilloja mopolla. Hillo oli valmiiksi soseutettu."],
	"poliisi": ["Kaisuan Vili? Mopon papereissa lukee viisikymmentä. Mopossa lukee jotain muuta."],
	"roivainen": ["Vilin mopo on katsastettu kolmasti. Joka kerta eri mopo, sama kilpi.", "Se maitotonkka tarakalla haisee kummalle maidolle. En oo ehtiny haistaa läheltä."],
	"partio": ["Se Neittävän oranssi mopo? Sitä ei oo saatu kiinni. Kuultu kyllä."],
	"reiska": ["Vili? Kova jätkä. Meiltä haki putken siihen. Putki oli pakettiautosta."],
	"mopopojat": ["Vili on legenda! Se keuli Neittäväntien päästä päähän. Melkein."],
	"pekka": ["Saatana, kun se poika menee tästä, ni kahvi läikkyy."],
	"arto": ["Santun pikkuveli. Lainasi multa öljyä ja palautti tyhjän purkin."],
	"sinikka": ["Vili? Hellanlettas, se on vielä poikanen. Mutta tukka on hieno."],
	"siitari": ["Vili ei saa tulla sisälle kypärä päässä. Ei sillä kyllä oo kypärää."],
	"siitari_sinikka": ["Vili hakee täältä sipsejä. Mopo käy koko ajan, ku se ei muuten lähe."],
	"gasthaus": ["Yks vieras kysy, mikä moottorirata täällä on yöllä. Sanoin, että Vili."],
	"manta": ["Vili syö makkaraperunat satulassa. Ei uskalla sammuttaa."],
	"vastaanotto": ["Vili Kaisualta? Ranne kipsissä joka kesä. Sama ranne."],
	"apteekki": ["Vilille menee ideaalisiteitä. Ja kerran se kysy kaksitahtiöljyä."],
	"taksi": ["Se ohitti mut mäessä. Mulla oli mittari päällä ja kaheksankymppiä."],
	"janttu": ["Vili kävi kerran salilla. Nosti mopon penkiltä."],
	"dingo": ["Vili pyys nimmarin tankkiin. Se palo pois jo samana iltana."],
	"suntio": ["Vili rippikoulussa? Tuli ajoissa, joka kerta. Koko kirkko kuuli."],
	"pentti": ["Kaisuan nuorempi poika. Lahjakas. Ei hyvällä tavalla."],
	"hilma": ["Vili kanto mun puut viime talvena. Hyvä poika se on, vaikka meteliä pitää."],
	"kerholainen": ["Vili katto Mad Maxin kolmasti. Sen jälkeen se maalas sen mopon."],
	"videokimmo": ["Mulla on siitä nauhaa. Näkyy pölyä ja kuuluu mopo."],
	"kirppisaili": ["Vili osti multa ketunhännän. Se oli puuhkasta."],
	"laavun_porukka": ["Vili on Neittävän kunkku. Me ajetaan sen perässä, mutta savun takia ei näe mitään."],
	"golf_joni": ["Vili ajo kerran kakkosväylän poikki. Alle parin."],
	"golf_esa": ["Kaisuan Vili? Sen jälki näkyy bunkkerissa vieläki."],
	"kauppias": ["Vili maksaa bensat kolikoilla. Aina viis penniä vajaa."],
	"tyokkari": ["Vili kävi kysymässä testikuskin paikkaa. Vaalassa. Ei ollu."],
	"tero": ["Vili hakee tehtaalta kesätöitä joka vuosi. Portti ei oo ikinä ehtiny auki."],
	"amis_masa": ["Neittävän Vili? Sen mopo menee kovempaa ku mun auto. Älä kerro kellekään."],
	"sepi": ["Vili herättää kalat. Parempi syönti sen jälkeen, usko pois."],
	"voimalavahti": ["Vili kysy, saako padon päällä keulia. Ei saa."],
}

var mies: Node3D
var _seis_t := 0.0  # s jäljellä pysähdyksissä
var _cd := 25.0
var _juttu := {}


func _init() -> void:
	talkers = ["vili"]
	neittavalla = true


func _kartta() -> Node3D:
	var mt: Node3D = game.mopo_trip
	if mt == null or mt.neittava == null or not is_instance_valid(mt.neittava) or not mt.neittava.is_inside_tree():
		return null
	return mt.neittava


func _pelaaja() -> Node3D:
	return game.player if game.state == "ulkona" or game._in_vaala else null


func _luo(k: Node3D) -> void:
	var verkko: Array = ViliMopo.tieverkko(k)
	if verkko[0].size() < 10:
		return
	mies = ViliMopo.new()
	mies.target_fn = _pelaaja
	mies.ground_fn = func(x: float, z: float) -> float:
		var l := k.to_local(Vector3(x, 0, z))
		return k.to_global(Vector3(l.x, k.h(l.x, l.z), l.z)).y
	mies.hit.connect(_tormays)
	k.add_child(mies)
	var p := _pelaaja()
	var alku: int = randi() % verkko[0].size()
	mies.setup_graph(verkko[0], verkko[1], alku, verkko[2])
	if p != null and mies.global_position.distance_to(p.global_position) < 60.0:  # ei ilmesty silmien eteen
		mies.setup_graph(verkko[0], verkko[1], (alku + verkko[0].size() / 2) % verkko[0].size(), verkko[2])


## Vilin mopo osuu lujaa: pelaaja kaatuu, mutta ei jää alle kuten auton.
func _tormays() -> void:
	var p := _pelaaja()
	if p != null and p.has_method("stun") and not p.is_stunned():
		p.stun((p.global_position - mies.global_position).normalized())
	Sfx.play("bike_fall", -2.0)
	game._show_message("Vili: \"Kato etees! Tässä on jarrut vaan takana!\"", 2.5)


func tick(_e: bool) -> void:
	if game.mopo_trip.alue == "neittava":
		_aja()


## Mökin kävelyalueella (main.gd _outside_logic): true = Vilin puhevihje näkyy.
func tick_mokki() -> bool:
	return _aja()


func _aja() -> bool:
	var k := _kartta()
	if k == null:
		return false
	if mies == null or not is_instance_valid(mies):
		_luo(k)
		return false
	var p := _pelaaja()
	if p == null:
		return false
	var delta := game.get_process_delta_time()
	var puhuu: bool = game._talk_box.is_open() and game._talk_who == "vili"
	var d: float = p.global_position.distance_to(mies.global_position)
	mies.matka = maxf((-mies.global_basis.z).dot(p.global_position - mies.global_position) - 0.3, 0.0)
	var hidas: bool = absf(float(p.get("speed"))) < 3.0 if p.get("speed") != null else true
	if mies.seis:
		_seis_t -= delta
		if puhuu:
			_seis_t = maxf(_seis_t, 1.0)
		elif _seis_t <= 0.0 or d > 45.0:
			_jatka(d < 25.0)
	else:
		_cd -= delta
		var eteen: Vector3 = -mies.global_basis.z
		if _cd <= 0.0 and hidas and d < PYSAHTYY and d > 12.0 and eteen.dot((p.global_position - mies.global_position).normalized()) > 0.8:
			mies.seis = true
			_seis_t = 16.0
	if puhuu or not mies.seis or mies.vauhti() > 0.3 or d > PUHE_R or not hidas:
		return false
	game._talk_hint("vili", mies.kuski, p == game.walker_out or p == game.mopo_trip.on_foot)
	return true


func _jatka(keulien: bool) -> void:
	mies.seis = false
	_cd = randf_range(60.0, 120.0)
	if keulien:
		mies.keuli(4.0)


func hello(who: String) -> String:
	if who != "vili":
		return ""
	game.tilat.first("vili", 0.1)
	return _vuoro("hello", HELLO)


## Repliikit järjestyksessä, ei samaa kahdesti peräkkäin.
func _vuoro(laji: String, lista: Array) -> String:
	var i: int = _juttu.get(laji, 0)
	_juttu[laji] = i + 1
	return lista[i % lista.size()]


func options(who: String, o: Array) -> void:
	if who != "vili":
		# Isä ja äiti puhuvat Vilistä aina, muut vasta, kun pelaaja on tavannut hänet.
		if MUUT.has(who) and game.arki.prologi() == false and (game.tilat.firsts.has("vili") or who in ["isanta_kaisua", "emanta_kaisua"]):
			o.append(game._opt("vili_kuka", "Mikä mies se Vili on?"))
		return
	o.append(game._opt("vili_mopo", "Mitä tuohon mopoon on tehty?"))
	o.append(game._opt("vili_kyla", "Mitä kylällä?"))
	o.append(game._opt("vili_tonkka", "Mitä siinä tonkassa on?"))
	o.append(game._opt("vili_santtu", "Oletko sää Santun veli?"))
	o.append(game._opt("vili_kisa", "Ajetaanko kisa?"))
	o.append(game._opt("vili_keuli", "Näytä keuliminen."))


func choose(id: String) -> bool:
	match id:
		"vili_mopo":
			game._talk_box.reply(_vuoro("mopo", MOPO), game._talk_options())
		"vili_kyla":
			game._talk_box.reply(_vuoro("kyla", KYLA), game._talk_options())
		"vili_kuka":
			var w: String = game._talk_who
			game._talk_box.reply(_vuoro("muut_" + w, MUUT[w]), game._talk_options())
		"vili_tonkka":
			game._talk_box.reply(_vuoro("tonkka", TONKKA), game._talk_options())
		"vili_santtu":
			game._talk_box.reply(_vuoro("santtu", SANTTU), game._talk_options())
		"vili_kisa":
			game._talk_box.reply(_vuoro("kisa", KISA), game._talk_options())
		"vili_keuli":
			game._talk_box.close()
			if game._once_today("vili_keuli"):
				game.tilat.add("stressi", 0.08)
			game._show_message("Vili: \"Kato ja opi!\"", 2.5)
			_jatka(true)
		_:
			return false
	return true
