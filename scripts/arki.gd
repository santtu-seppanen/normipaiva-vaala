extends RefCounted
## Luku 1 Arki (#161, docs/tarinarunko.md) ja ensimmäinen ilta prologina (docs/pelin-sisalto.md, Alku): Santtu tulee
## vastaan, illan askareet (halot nuotiolle, iltakahvit Santulle), vieraan kanto ja nukkumaan. Ohjaus on vain HUD:n
## tavoiterivi (tavoite_rivit) ja tutkan merkit (merkit): mikään ei lukitu, ajastu eikä epäonnistu. Aamulla heippalappu
## (heippa_rivit), ja Santtu on asioilla Vaalassa klo 12 asti (santtu_poissa). Lisäksi vieraan kanto (kalja kannolla),
## oman kalan laskuri ja kuistin iltaruoka. main.gd kutsuu tick():iä mökin pihalla joka ruutu ja kanto():a mökin
## toimintojen joukossa; välikohtaukset ovat cutscene.gd:ssä, repliikit arki_repliikit.gd:ssä. Liput (quests.tarina):
## santtu_vastassa, ilta_auki ja ilta_esitelty (ensimmäinen puhe), ilta_kahvi, yo_1 (main.gd), heippalappu, ilta_kuisti.

const Mokki := preload("res://scripts/mokki.gd")
const ArkiRepliikit := preload("res://scripts/arki_repliikit.gd")
const Hommat := preload("res://scripts/santun_hommat.gd")
const Quests := preload("res://scripts/quests.gd")
const B := preload("res://scripts/build.gd")
const Juomat := preload("res://scripts/juomat.gd")

## Santtu tulee vastaan mökin takapihalle pihatien varteen, noin 9 m alun paikasta (main.gd alku_suunta katsoo pihalle):
## mitattu tarina_mopo K12 (kuvassa, säde kamerasta päähän esteetön) ja kuva tarina_arki ta_vastaan.
const VASTAAN_LOCAL := Vector3(-5.5, 0, -18.5)
const VASTAAN_PUHU_S := 20.0  # kävelyä enintään näin kauan ennen huutoa (perillä tai pelaaja lähellä aiemmin)
const VASTAAN_ODOTA := 120.0  # näin kauan Santtu odottaa takapihalla, sitten takaisin kannolle (merkki seuraa häntä)
const ISTU_JUTTU_S := 6.0  # vieraan kannolla istuttua Santtu kertoo lapusta
const PALUU_KLO := 12.0 * 60.0  # heippapäivänä Santtu palaa Vaalasta
const POISSA_ALKAA := 3.0 * 60.0  # poissaolo heippapäivän kellosta 3–12 (keskiyön jälkeen kello alkaa alusta)
const PALUU_KAVELY := 30.0  # paluukävely pihatien päästä vain, jos pelaaja on pihalla puolen tunnin sisällä paluusta
const MERKKI := Color(1.0, 0.55, 0.12)  # prologin merkki tutkassa (oranssi: rajan V on keltainen)
const HOMMA_MERKKI := Color(0.74, 0.5, 0.26)  # hommien aloituspaikat (ruskea, musta teksti erottuu)
const KYNA := Color(0.5, 0.26, 0.08)  # lapun kynärivit (sama kuin main.gd _hommat_morning)
const KANTO_R := 1.3  # kannon keskeltä; Santun puhe näkyy 2,6 m:n päähän Santusta (kanto 2,2 m sivussa), joten kanto ensin
const KUISTI_R := 40.0  # kuistin ilta vain mökin lähellä syötynä
const SANTTU_KALJA_R := 8.0  # Santtu ojentaa ensimmäisen kaljan (V-231), kun hän on näin lähellä vieraan kantoa

var game: Node  # main.gd
var oma_kala := 0  # itse savustetut kalat (Santun antamat eivät ole omia), tallennetaan [arki]
var heippa_day := -1  # heippalapun päivä: Santtu asioilla Vaalassa klo 12 asti (tallennetaan)
## Vastaankävely pelissä aina, testikohtauksissa (--scene, --shot) vain lipulla --alku-ilta tai testin omalla asetuksella:
## muuten jokainen mökin testi alkaisi Santun kävelyllä pois kannolta.
var vastaan_ok := not testi_ilman_prologia()
var palannut := false  # Santtu palasi heippapäivänä (tallennetaan)
var paluu_sanottu := false  # Santtu huikkasi paluusta (tallennetaan)
var palkkio := false  # kaikki hommat tehty Santun ollessa Vaalassa: palkkio palatessa (tallennetaan)
var heippa_lappu: Array = []  # heippalapun rivit (sama lappu repusta uudelleen, tallennetaan)
var idea_jono: Array = []  # sivutehtävien ideat odottamassa heippalappua (quests.gd SIDE id:t, tallennetaan)
var ilta_rivit := 0  # sanotut prologin rivit (1 = istu-kehotus, 2 = lappujuttu), tallennetaan
var istuu := false  # pelaaja vieraan kannolla
var _vastaan_t := -1.0  # Santun vastaantulon aika (s); < 0 = ei käynnissä
var _vastaan_sanottu := false
var _istu_t := 0.0
var _kuisti_t := -1.0  # kuistin illan viive (s); < 0 = ei tulossa
var _kuisti_ruoka := ""


func _t():
	return game.quests.tarina


func _player_local() -> Vector3:
	return game.mokki.to_local(game.player.global_position)


func _xz(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- Ensimmäinen ilta (prologi) ------------------------------------------------------------------------------------

## Testikoukku (tools/testit/alku_kuvat.gd): testi pyysi oikean uuden pelin uudelleenlatauksella. Silloin peli alkaa kuin
## "Uusi peli" -valinnasta (main.gd _apply_saved_bike: klo 19, alkuteksti, katse pihalle), vaikka ajo on testikohtaus.
## Staattinen, joten se säilyy uudelleenlatauksen yli (main.gd pitää skriptin ladattuna).
static var alku_testi := false

## Testikohtaus (--scene, --shot) ilman lippua --alku-ilta: peli alkaa ilman prologia (main.gd asettaa yo_1 latauksen
## jälkeen), jotta muut testit toimivat kuten ennen. Prologia testaavat vaihtavat tuoreen tarinan (Quests.new()).
static func testi_ilman_prologia() -> bool:
	var a := OS.get_cmdline_user_args()
	if "--alku-ilta" in a or alku_testi:
		return false
	for x in a:
		if x.begins_with("--scene=") or x.begins_with("--shot="):
			return true
	return false


## Prologi käynnissä: ensimmäinen yö nukkumatta (yo_1) eikä vanha tallennus (arki_vanha). Näytöksen 1 ilta: mopon
## avaimet (näytös 2) tai tehdyt hommapäivät (hommat_3pv, vaatii öitä) tarkoittavat, että ilta on jo eletty.
func prologi() -> bool:
	var t = _t()
	return not t.lippu("yo_1") and not t.lippu("arki_vanha") and t.naytos == 1 and not game.quest_flag("hommat_3pv")


## Ensimmäinen yö nukuttu (main.gd _on_mokki_slept ja _pass_out näytöksessä 1): prologi päättyy (yo_1). Jos pelaaja
## ohitti ensimmäisen puheen, sen liput asetetaan nyt: muuten luvun 1 rivit (hint flag:ilta_auki) jäisivät piiloon ja
## kanto-kalja ja kuisti (ilta_esitelty) kiinni. Vain prologin yönä: testikohtauksissa yo_1 on jo asetettu.
func yo_nukuttu() -> void:
	var t = _t()
	if prologi():
		for l in ["ilta_auki", "ilta_esitelty", "santtu_vastassa"]:
			t.aseta_lippu(l)
	t.aseta_lippu("yo_1")


func halot_tehty() -> bool:
	return "arki_halko" in game.tilat.firsts


func kahvi_tehty() -> bool:
	return _t().lippu("ilta_kahvi")


func askareet_tehty() -> bool:
	return halot_tehty() and kahvi_tehty()


## Myöhä: klo 22 jälkeen tai yön puolella (kello kiertää keskiyöllä).
func myoha() -> bool:
	var c := fposmod(game.clock_min, 1440.0)
	return c >= 22.0 * 60.0 or c < game.DAY_START


## Prologin vaihe: "" (ei prologia), "puhu", "askareet" tai "nukkumaan" (askareet tehty tai klo 22 jälkeen).
func vaihe() -> String:
	if not prologi():
		return ""
	var auki: bool = _t().lippu("ilta_auki")
	if myoha() or (auki and askareet_tehty()):
		return "nukkumaan"
	return "askareet" if auki else "puhu"


## HUD:n tavoiterivit (main.gd _update_hud): vain prologin aikana.
func tavoite_rivit() -> Array:
	match vaihe():
		"puhu":
			return ["Tavoite: Puhu Santulle"]
		"askareet":
			return ["Illan askareet:", "• Kanna halot nuotiolle" + ("  ✔" if halot_tehty() else ""),
				"• Keitä iltakahvit ja vie Santulle" + ("  ✔" if kahvi_tehty() else "")]
		"nukkumaan":
			return ["Tavoite: Mene nukkumaan (kerrossänky tuvassa)"]
	return []


## Tutkan merkit mökin kehyksessä [paikka, väri, teksti] (minimap.gd, kuten kalle_keikka.merkit): prologissa tavoite,
## hommapäivinä tekemättömien hommien aloituspaikat (saunakorjauksessa ensin rannan kivikasa).
func merkit() -> Array:
	var out: Array = []
	var m = game.mokki
	if m == null or not m.built:
		return out
	match vaihe():
		"puhu":
			out.append([m.santtu.position, MERKKI, "!"])
		"askareet":
			if not halot_tehty():
				out.append([Mokki.NUOTIO_LOCAL if game._carry == "halot" else Mokki.HALKO_LOCAL, MERKKI, "!"])
			if not kahvi_tehty():
				out.append([m.santtu.position if game._carry == "kahvi" else Mokki.DOOR_LOCAL, MERKKI, "!"])
		"nukkumaan":
			out.append([Mokki.DOOR_LOCAL, MERKKI, "!"])
	if not out.is_empty():
		return out
	var h = game.hommat
	if h != null and h.active:
		for id in h.undone():
			if id == "kahvi" and santtu_poissa():
				continue  # kahvit vasta, kun Santtu on kotona (main.gd keitin kertoo)
			var spot: Vector3 = Hommat.TASKS[id].spot
			if id == "saunakorjaus" and not h.progress.get("kivet", false) and not h.progress.get("korjaus", {}).has("kiuas"):
				spot = Mokki.KIVI_LOCAL
			out.append([spot, HOMMA_MERKKI, "H"])
	return out


## Santun tervehdys prologissa (main.gd _talk_hello): ensimmäinen puhe kertoo illan ja avaa askareet (ilta_auki,
## ilta_esitelty), myöhemmät vaiheen mukaan. Epäluuloinen sävytervehdys ei tule ensimmäiseksi.
func hello() -> String:
	var t = _t()
	if not t.lippu("ilta_auki"):
		t.aseta_lippu("ilta_auki")
		t.aseta_lippu("ilta_esitelty")
		t.aseta_lippu("santtu_vastassa")
		if game.mokki != null:
			game.mokki.say("", 0.0)  # huikkauksen kupla pois puheikkunan ajaksi (ei päällekkäin viestin kanssa)
		game._queue_message("Päiväkirjaan (%s) tuli uutta." % Settings.action_key("journal"), 2.5)
		game._save_game()
		return ArkiRepliikit.ILTA_HELLO
	match vaihe():
		"askareet":  # tehtyä askaretta ei enää pyydetä (V-757)
			return ArkiRepliikit.MITAS_KAHVI if halot_tehty() else ArkiRepliikit.MITAS_HALOT if kahvi_tehty() \
				else ArkiRepliikit.ILTA_ASKAREET
		"nukkumaan":
			return ArkiRepliikit.ILTA_VALMIS if askareet_tehty() else ArkiRepliikit.ILTA_MYOHA
	return ArkiRepliikit.ILTA_ASKAREET


## "Mitäs nyt tehtäis?" (Santun valinta näytöksessä 1 mökillä): prologissa vaiheen mukaan, heippapäivänä lappu, muuten
## tarinavihje (main.gd antaa) tai vapaa.
func mitas_nyt(vihje := "") -> String:
	match vaihe():
		"puhu", "askareet":
			if halot_tehty() and not kahvi_tehty():
				return ArkiRepliikit.MITAS_KAHVI
			if kahvi_tehty() and not halot_tehty():
				return ArkiRepliikit.MITAS_HALOT
			return ArkiRepliikit.MITAS_ASKAREET
		"nukkumaan":
			return ArkiRepliikit.MITAS_NUKKUMAAN
	if game.day == heippa_day and game.hommat.pending("saunakorjaus"):
		return ArkiRepliikit.MITAS_HEIPPA
	if vihje != "":
		return vihje
	var kesken: Array = game.hommat.undone() if game.hommat.active else []
	var neuvo := tarina_neuvo()
	if neuvo != "":
		return neuvo + (ArkiRepliikit.MITAS_LISTA if not kesken.is_empty() else "")
	if not kesken.is_empty():
		return game.hommat.line(kesken[0], "anna")
	var ehdotus: String = game.hommat.ehdotus(game.day)  # lista tehty: lisähomma tai "piha on kunnossa" (vapaat pihahommat)
	return ehdotus if ehdotus != "" else ArkiRepliikit.MITAS_VAPAA


## Santun neuvo tarinan avoimeen pakolliseen vaiheeseen, jolla ei ole omaa vihjettä (V-625): ennen Santtu sanoi "Tee mitä
## huvittaa", vaikka luku odotti pelaajaa. "" = ei neuvottavaa.
func tarina_neuvo() -> String:
	for a in game.quests.open_steps(game.tilat.firsts, game.quest_flag):
		var id: String = a[1].id
		if a[1].get("optional", false):
			continue
		if id in ["t_terva", "t_laudat", "t_vanteet", "t_kuljetus", "t_korjaus"]:
			return game.tynnyri.santtu_rivi(_t().lippu("kaisua_vanteet"))
		if ArkiRepliikit.MITAS_VAIHE.has(id):
			return ArkiRepliikit.MITAS_VAIHE[id]
	return ""


## Kysyykö "Mitäs nyt tehtäis?" tarinavihjeen (main.gd: quests.hint_for merkitsee sen kuulluksi, joten vain kun
## mitas_nyt myös palauttaa sen): ei prologissa eikä heippapäivänä.
func mitas_vihje() -> bool:
	return vaihe() == "" and game.day != heippa_day


## Sivutehtävien ideaviestit pidossa heippalappuun asti (main.gd _quest_ideas jonottaa ne idea_jonoon).
func ideat_pidossa() -> bool:
	var t = _t()
	return not t.lippu("heippalappu") and not t.lippu("arki_vanha") and game.day < 3


# --- Aamu 2: heippalappu ja Santun poissaolo -----------------------------------------------------------------------

## Heippalappu näytetään ensimmäisenä hommapäivänä (main.gd _new_day), kerran.
func heippa_nyt() -> bool:
	return game.hommat.active and not _t().lippu("heippalappu")


## Heippalapun rivit (note.gd show_note, allekirjoitus "– Santtu"): ruskeat kynärivit päivän hommista, lisähommarivi
## (Hommat.LAPPU_LISAT) ja enintään kaksi tekemätöntä koukkua. Tilavinkit eivät kuulu ensimmäiseen lappuun.
func heippa_rivit() -> Array:
	var rows: Array = ArkiRepliikit.HEIPPA_ALKU.duplicate()
	for id in game.hommat.tasks:
		var txt: String = ArkiRepliikit.HEIPPA_SAUNA if id == "saunakorjaus" else Hommat.TASKS[id].lappu
		rows.append(["  • " + txt, KYNA])
	rows.append(Hommat.LAPPU_LISAT)  # vapaat pihahommat: tavallinen rivi (ei kynärivi), lista on "vähintään nämä"
	var koukut := jos_ehit()
	if not koukut.is_empty():
		rows.append("Jos ehit:")
		for k in koukut:
			rows.append("  – " + k)
	rows.append(ArkiRepliikit.HEIPPA_LOPPU)
	return rows


## Enintään kaksi tekemätöntä koukkua (ArkiRepliikit.KOUKUT) satunnaisessa järjestyksessä.
func jos_ehit() -> Array:
	var ei := func(_n: String) -> bool: return false
	var vapaat: Array = ArkiRepliikit.KOUKUT.filter(func(k: Array) -> bool:
		return not Quests.check(k[0], game.tilat.firsts, ei))
	vapaat.shuffle()
	return vapaat.slice(0, 2).map(func(k: Array) -> String: return k[1])


## Heippalappu näytetty: lippu, päivä (Santtu asioilla klo 12 asti) ja saunavihje kuulluksi.
func heippa_naytetty() -> void:
	_t().aseta_lippu("heippalappu")
	heippa_day = game.day
	palannut = false
	paluu_sanottu = false
	palkkio = false
	game.quests.heard["sauna"] = true


## Santtu asioilla Vaalassa: heippapäivänä klo 3–12, kunnes hän on palannut. Yksi lähde (mokki.gd, mokki_interior.gd
## ja main.gd: hermot, juttelu, katsominen, puuhat, pihapelit, minipelien katsoja).
func santtu_poissa() -> bool:
	if heippa_day != game.day or palannut or heippa_day < 0:
		return false
	var c := fposmod(game.clock_min, 1440.0)
	return c >= POISSA_ALKAA and c < PALUU_KLO


## Paluu klo 12 (main.gd _process joka ruutu, myös sisällä ja kaukana). Pihalla puolen tunnin sisällä paluusta Santtu
## kävelee pihatien päästä kannolle ja huikkaa. Muuten palannut asetetaan viimeistään ikkunan jälkeen, ettei poissaolo
## ala uudestaan yöllä klo 3 (heippa_day on yhä sama päivä), ja Santtu huikkaa kannolta, kun pelaaja tulee pihalle.
## Hermot alkavat klo 12 (santtu_poissa false).
func paluu_tick() -> void:
	if heippa_day != game.day or heippa_day < 0 or santtu_poissa():
		return
	var m = game.mokki
	var pihalla: bool = m != null and m.built and game.state == "ulkona" and not game.cutscene.busy \
		and _xz(_player_local(), Vector3.ZERO) <= 60.0
	if palannut:
		if not paluu_sanottu and pihalla and m.santtu.visible and not m.santtu_out() \
				and _xz(_player_local(), m.santtu.position) < 20.0:
			paluu_sanottu = true
			game.santtu_huikkaa(ArkiRepliikit.PALUU)  # pelaaja tuli pihalle vasta kävelyn jälkeen: huikkaus kannolta
		return
	var c := fposmod(game.clock_min, 1440.0)
	var kavely: bool = c >= PALUU_KLO and c <= PALUU_KLO + PALUU_KAVELY
	if kavely and not pihalla:
		return  # kävely, jos pelaaja tulee pihalle ikkunan aikana
	_palaa()
	if not kavely:
		return
	paluu_sanottu = true
	var tie := Mokki.RIDE_LOCAL + Vector3(0, 0, 2.2)  # pihatien pää (alun paikka)
	m.santtu_teleport(tie, Mokki.SANTTU_LOCAL)
	m.santtu_go_home()
	game.santtu_huikkaa(ArkiRepliikit.PALUU)  # kupla, ruutuviesti vain jos kupla ei näy


## Santtu on palannut: jos kaikki listan hommat tehtiin hänen poissa ollessaan (main.gd _hommat_finished, palkkio) tai
## lisähommia tehtiin (hommat.lisa_kertyma), hän maksaa nyt (main.gd _paluu_maksut, yksi viesti).
func _palaa() -> void:
	palannut = true
	game._paluu_maksut()


# --- Joka ruutu pihalla --------------------------------------------------------------------------------------------

## Joka ruutu mökin pihalla (main.gd _mokki_logic, ennen kuin minipelit tai vihjeet katkaisevat).
func tick(dt: float) -> void:
	oma_kala = mini(oma_kala, int(game.food.get("savukala", 0)))
	if istuu and (game.state != "ulkona" or game.cutscene.busy or game.player != game.walker_out):
		nouse()
	if game.state != "ulkona" or game.cutscene.busy:
		return  # jatkuu samasta, kun pelaaja palaa pihalle
	_kuisti_tick(dt)
	_vastaan_tick(dt)
	_ilta_tick(dt)


## Tahti 1: Santtu nousee kannolta ja kävelee vastaan takapihalle (kerran, lippu santtu_vastassa), huikkaa ja odottaa.
func _vastaan_tick(dt: float) -> void:
	var t = _t()
	var m = game.mokki
	if m == null or m.santtu == null or not m.built:
		return
	if _vastaan_t >= 0.0:
		if t.lippu("ilta_auki") or not prologi():
			if not game._talk_box.is_open():  # ensimmäisen puheen jälkeen takaisin kannolle
				_vastaan_t = -1.0
				m.santtu_go_home()
			return
		_vastaan_t += dt
		var lahella: bool = _xz(_player_local(), m.santtu.position) < 8.0
		if not _vastaan_sanottu and (m.santtu_arrived() or lahella or _vastaan_t > VASTAAN_PUHU_S):
			_vastaan_sanottu = true
			game.santtu_huikkaa(ArkiRepliikit.VASTAAN)  # kupla, ruutuviesti vain jos kupla ei näy (V-331)
		if _vastaan_t > VASTAAN_ODOTA and not lahella:
			_vastaan_t = -1.0
			m.santtu_go_home()
		return
	if not vastaan_ok or t.lippu("santtu_vastassa") or t.lippu("ilta_auki") or not prologi() or not m.santtu.visible \
			or m.santtu_out():
		return
	t.aseta_lippu("santtu_vastassa")
	_vastaan_t = 0.0
	_vastaan_sanottu = false
	m.santtu_walk([VASTAAN_LOCAL], _player_local())


## Tahti 2 ja 3: askareiden jälkeen kehotus vieraan kannolle, ja istuessa Santtu kertoo aamun lapusta.
func _ilta_tick(dt: float) -> void:
	if not prologi() or not _t().lippu("ilta_auki"):
		return
	if askareet_tehty() and (ilta_rivit & 1) == 0:
		if game._talk_box.is_open() or game.mokki.santtu == null or not game.mokki.santtu.visible:
			return  # kahvit annetaan puheikkunassa: kehotus vasta, kun se on suljettu
		ilta_rivit |= 1
		game.santtu_huikkaa(ArkiRepliikit.ISTU, 4.5)
		return
	if istuu and (ilta_rivit & 1) != 0 and (ilta_rivit & 2) == 0:
		_istu_t += dt
		if _istu_t >= ISTU_JUTTU_S:
			ilta_rivit |= 2
			game.santtu_huikkaa(ArkiRepliikit.LAPPU_JUTTU, 6.0)
	elif not istuu:
		_istu_t = 0.0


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
		game._hint.text = "[E] Istu kannolle. Kaljaa ei ole: %s" % ("kauppa-auto käy pihatien päässä huomenna."
			if prologi() else "kauppa-auto käy pihatien päässä joka päivä.")  # prologissa auto ei tule (main.gd)
	else:
		game._hint.text = "[E] Istu kannolle%s" % (" ja avaa kalja" if kalja else "")
	if e:
		if tarjous:
			game.beers += 1  # V-231: ensimmäinen kanto-kalja Santulta, ettei vaihe jää auki ilman kauppa-autoa
			game.santtu_sano(ArkiRepliikit.KANTO_KALJA, 4.0)  # ei korvaa huikkausta kesken (V-337)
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
		var can := Juomat.tee("tolkki:kontio", {"auki": true})
		w.set_held(can, {"r": 0.033, "at": Juomat.ote("tolkki")})  # sylinteriote (scripts/ote.gd), tölkki pystyssä
		game.tilat.first("arki_kalja", 0.1)  # päiväkirjan rivi pysyy piilossa lippuun ilta_auki asti joka tapauksessa
	# Kanto kuten Santun: juuri kannon edessä, kasvot pihan nuotiolle (Mokki.kanto_etu).
	var etu: Vector3 = m.to_global(Mokki.kanto_etu(Mokki.GUEST_LOCAL)) - m.to_global(Vector3.ZERO)
	# V-336: kamera viistosti edestä (selän takana on kuistin kaide, jonka läpi kameran säde menee): pelaaja ja
	# Santtu rinnakkain kuisti taustana, nuotio sivussa (laskettu: kamera n. 3,6 m nuotiosta, Santtu 13° sivussa).
	w.sit(true, m.to_global(m.guest_seat()), B.yaw_to(etu), PI + 0.9)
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
			# Santun antama kala ei ole oma. Kerrotaan se, kun ilta muuten lähtisi (V-763).
			if kuisti_ehto():
				game._show_message("Santun savukala on hyvää, mutta kuistin iltaan tarvitaan omaa: savusta itse saalis tai paista makkara.", 4.0)
			return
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
	cfg.set_value("arki", "heippa_day", heippa_day)
	cfg.set_value("arki", "palannut", palannut)
	cfg.set_value("arki", "paluu_sanottu", paluu_sanottu)
	cfg.set_value("arki", "palkkio", palkkio)
	cfg.set_value("arki", "heippa_lappu", heippa_lappu)
	cfg.set_value("arki", "idea_jono", idea_jono)
	cfg.set_value("arki", "ilta_rivit", ilta_rivit)


func load_from(cfg: ConfigFile) -> void:
	oma_kala = int(cfg.get_value("arki", "oma_kala", 0))
	heippa_day = int(cfg.get_value("arki", "heippa_day", -1))
	palannut = bool(cfg.get_value("arki", "palannut", false))
	paluu_sanottu = bool(cfg.get_value("arki", "paluu_sanottu", palannut))
	palkkio = bool(cfg.get_value("arki", "palkkio", false))
	heippa_lappu = Array(cfg.get_value("arki", "heippa_lappu", []))
	idea_jono = Array(cfg.get_value("arki", "idea_jono", []))
	ilta_rivit = int(cfg.get_value("arki", "ilta_rivit", 0))
	istuu = false
	_vastaan_t = -1.0
	_istu_t = 0.0
	_kuisti_t = -1.0
