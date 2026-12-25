extends RefCounted
## Korpi-Kallen kantokeikka (#162, docs/tarinarunko.md "Harmaa siemen"): Kalle pyytää kantamaan serkun tienvarteen
## jättämät pannun tavarat (kaksi sokerisäkkiä ja tynnyri) kuusikkoon pannulle. Kanto kuten halot (main._set_carry):
## yksi kuorma kerrallaan olalla, kantaessa kävely hidastuu. Palkka kirjataan harmaaksi (main.ansio) ja nousee keikka
## keikalta (houkutus); keikan saa kerran päivässä. Santtu huomaa, jos hän näkee kantamisen (näkösäde) tai haistaa
## pannun savun vaatteista (haju kestää pelin minuutteja viimeisestä kuormasta; uinti ja löylyt pesevät): repliikki ja
## luottamus −2 (Luottamus.SYYT kalle_keikka, kerran päivässä), ei muuta seurausta. Santun epäluulo kasvaa tehdyistä
## keikoista: näkösäde ja hajun kesto pitenevät, ja repliikki kovenee huomautus huomautukselta.
## main.gd kutsuu santtu_tick():iä mökillä joka ruutu, tick():iä ulkona (_kalle_logic) ja Kallen puhevalikko aloita():a.

const Mokki := preload("res://scripts/mokki.gd")
const B := preload("res://scripts/build.gd")

## Tavarat tienvarressa: Uutelanperäntien eteläpuolella 5 m tiestä (x 100), 79 m pannulta ja 109 m Santun kannolta,
## eli pihan näköpiirin ulkopuolella. Mökin paikallinen kehys (pannu Mokki.still_position, n. 176 m itään).
const PINO_LOCAL := Vector3(99.8, 0, -33.8)
const KUORMAT := ["kalle_sakki", "kalle_sakki", "kalle_tynnyri"]  # kantojärjestys
const NIMET := {"kalle_sakki": "sokerisäkki", "kalle_tynnyri": "tynnyri"}
const OTA_R := 1.8  # pinon keskeltä
const LASKU_R := 3.4  # pannun keskeltä (Kallen pölkky on 1,3 m päässä)
const PALKKA_ALKU := 5.0
const PALKKA_NOUSU := 2.0
const PALKKA_MAX := 15.0
const NAKO_R := 22.0  # Santtu näkee kantamisen näin läheltä ...
const NAKO_NOUSU := 6.0  # ... ja joka tehdyn keikan jälkeen tämän verran kauempaa
const NAKO_MAX := 46.0
const HAJU_MIN := 45.0  # pannun savun haju vaatteissa, pelin minuutteja viimeisestä kuormasta ...
const HAJU_NOUSU := 15.0  # ... Santtu tunnistaa sen keikka keikalta pidempään
const HAJU_MAX := 120.0
const HAISTAA_R := 3.5  # Santun vieressä (puheetäisyys)
const HIDASTUS := 0.8  # kävely ja juoksu kuorman kanssa (main._stat_effects)

## Ensimmäinen huomautus on tarinarungon repliikki; sen jälkeen epäluulo kasvaa. [haju, näkö]
const SANTTU_HUOMAA := [
	["Kallen hommiin ei kannata sotkeutua.", "Kallen hommiin ei kannata sotkeutua."],
	["Sää haiset taas Kallen savulta. Mää en tykkää tästä.", "Taas Kallen kuormia. Mää en tykkää tästä."],
	["Mää tiiän, missä sää käyt. Kohta tietää nimismieskin.", "Mää tiiän, mitä sää kannat. Kohta tietää nimismieskin."],
]
const SANTTU_SYY := {"haju": "Santtu haistoi Korpi-Kallen pannun savun vaatteistasi.",
	"nako": "Santtu näki sinut kantamassa Korpi-Kallen tavaroita."}

var game: Node  # main.gd
var keikat := 0  # maksetut keikat (palkka ja Santun epäluulo)
var kesken := false  # keikka otettu, kuormia kantamatta
var toimitettu := 0  # tämän keikan kuormia pannulla
var tehty_paiva := -1  # päivä, jona viimeisin keikka maksettiin: uusi vasta seuraavana päivänä
var haju_asti := -1.0  # pelin minuutti (päivä × 1440 + kello), johon asti vaatteet haisevat savulta
var huomattu := 0  # Santun huomautukset (repliikki kovenee)
var pino: Node3D  # tavarat tienvarressa (mökin lapsi), näkyy vain keikan aikana


func nyt() -> float:
	return game.day * 1440.0 + game.clock_min


func palkka() -> float:
	return minf(PALKKA_ALKU + PALKKA_NOUSU * keikat, PALKKA_MAX)


func nako_r() -> float:
	return minf(NAKO_R + NAKO_NOUSU * keikat, NAKO_MAX)


func haju_kesto() -> float:
	return minf(HAJU_MIN + HAJU_NOUSU * keikat, HAJU_MAX)


func haisee() -> bool:
	return nyt() < haju_asti


func kannossa() -> bool:
	return String(game._carry).begins_with("kalle_")


## Kuormia vielä tienvarressa (kädessä oleva ei ole pinossa).
func pinossa() -> int:
	return KUORMAT.size() - toimitettu - (1 if kannossa() else 0)


## Seuraavaksi otettava kuorma (säkit ensin, tynnyri viimeisenä).
func seuraava() -> String:
	return KUORMAT[mini(toimitettu + (1 if kannossa() else 0), KUORMAT.size() - 1)]


## Miksi keikkaa ei voi nyt ottaa ("" = voi).
func ei_voi() -> String:
	if kesken:
		return "kesken"
	if tehty_paiva == game.day:
		return "tänään tehty"
	return ""


## Kalle antaa keikan: tavarat tienvarteen ja Kallen repliikki.
func aloita() -> String:
	kesken = true
	toimitettu = 0
	_paivita_pino()
	game._save_game()
	if keikat == 0:
		return "Serkku toi yöllä sokerit ja tynnyrin. Jätti ne Uutelanperäntien varteen kuusen alle, ku ei uskaltanu ajaa tänne asti. Kanna ne tänne, niin saat viitosen. Ja Santulle ei sanaa."
	return "Sokerit taas tienvarressa, kuusen alla. %s markkaa tällä kertaa, ku sää oot hyvä kantamaan." % game._eur(palkka())


func ohje() -> String:
	return "Tavarat tienvarressa kuusen alla (Ta kartalla), n. %d m pannulta länteen. Kanna %d kuormaa pannulle, yksi kerrallaan. Pysy Santun näkyvistä." % [
		roundi(Vector2(PINO_LOCAL.x, PINO_LOCAL.z).distance_to(Mokki.still_position())), KUORMAT.size()]


func _pl() -> Vector3:
	return game.mokki.to_local(game.walker_out.global_position)


func _xz(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _pannu() -> Vector3:
	var s := Mokki.still_position()
	return Vector3(s.x, 0, s.y)


## Joka ruutu mökin alueella jalan ulkona (main._kalle_logic): pinon ja pannun vihje. true = vihje otettu (Kallen
## puhevihje ei näy).
func tick(e: bool) -> bool:
	if game.state != "ulkona" or game.player != game.walker_out or game.walker_out.is_stunned():
		return false
	if game._hint.text != "":
		return false
	var lp := _pl()
	if kesken and _xz(lp, PINO_LOCAL) < OTA_R:
		return _pino_vihje(e)
	if kannossa() and _xz(lp, _pannu()) < LASKU_R:
		if game.kalle.hiding:
			game._hint.text = "Kalle piileskelee nimismiestä. Tuo kuorma myöhemmin."
			return true
		game._hint.text = "[E] Laske %s Kallen sokeripinon viereen (%d / %d)" % [NIMET[game._carry], toimitettu + 1, KUORMAT.size()]
		if e:
			toimita()
		return true
	return false


func _pino_vihje(e: bool) -> bool:
	if kannossa():
		game._hint.text = "[E] Laske %s takaisin pinoon" % NIMET[game._carry]
		if e:
			game._set_carry("")
			_paivita_pino()
		return true
	if pinossa() <= 0:
		return false
	if game._carry != "":
		game._hint.text = "Kädet täynnä. Vie ensin %s pois." % ("halot" if game._carry == "halot" else "tavarat")
		return true
	var k := seuraava()
	game._hint.text = "[E] Nosta %s olalle (Kallen kuorma %d / %d)" % [NIMET[k], toimitettu + 1, KUORMAT.size()]
	if e:
		ota()
	return true


func ota() -> void:
	game._set_carry(seuraava())
	Sfx.play("cloth", -2.0, 0.6)
	_paivita_pino()


## Kuorma pannulle: savu tarttuu vaatteisiin, ja viimeisestä kuormasta Kalle maksaa.
func toimita() -> void:
	var k: String = game._carry
	game._set_carry("")
	toimitettu += 1
	haju_asti = nyt() + haju_kesto()
	Sfx.play("cloth", -2.0, 0.5)
	if toimitettu >= KUORMAT.size():
		maksa()
		return
	game.kalle.say("Hyvä. Pane siihen pinon viereen." if k == "kalle_sakki" else "Varovasti sen tynnyrin kanssa!", 3.0)
	game._show_message("Kallen kuorma %d / %d pannulla. Savu tarttuu vaatteisiin." % [toimitettu, KUORMAT.size()], 2.5)
	game._save_game()


func maksa() -> void:
	var p := palkka()
	game.ansio(p, "harmaa")
	keikat += 1
	kesken = false
	toimitettu = 0
	tehty_paiva = game.day
	_paivita_pino()
	game.tilat.first("kalle_keikka", 0.3)
	game.quests.tarina.aseta_lippu("kalle_keikka")
	Sfx.play("coin", -4.0)
	game.kalle.say("Siinä %s markkaa. Ei kuittia, ei veroja, eikä Santulle sanaa." % game._eur(p), 4.0)
	game._show_message("Korpi-Kalle maksoi %s mk käteen (harmaa raha). Vaatteet haisee pannun savulta. Huomenna uusi keikka." % game._eur(p), 4.0)
	game._save_game()


## Santtu huomaa kantamisen tai savun hajun: repliikki ja luottamus kerran päivässä. main._process kutsuu joka ruutu
## mökillä (myös keskustelun aikana ja sisällä).
func santtu_tick() -> void:
	var m = game.mokki
	if m == null or not m.built or m.santtu == null or not m.santtu.visible or game.cutscene.busy:
		return
	if game.state == "in_mokki":
		# Sisällä vain jutellessa Santun kanssa (sisä-Santun paikka on eri tilassa).
		if haisee() and game._talk_box.is_open() and game._talk_who == "santtu":
			huomaa("haju")
		return
	if game.state != "ulkona" or game.player != game.walker_out:
		return
	var d := _xz(game.walker_out.global_position, m.santtu.global_position)
	if kannossa() and d < nako_r():
		huomaa("nako")
	elif haisee() and d < HAISTAA_R:
		huomaa("haju")


func huomaa(miten: String) -> void:
	if not game._once_today("kalle_keikka_huomasi"):
		return
	game._luottamus("kalle_keikka")
	var rivi: Array = SANTTU_HUOMAA[mini(huomattu, SANTTU_HUOMAA.size() - 1)]
	huomattu += 1
	var line: String = rivi[0 if miten == "haju" else 1]
	game._santtu_line(line)
	game._queue_message("%s Santtu: \"%s\"" % [SANTTU_SYY[miten], line], 4.0)
	game._save_game()


## Uinti tai löylyt pesevät savun hajun.
func pese(miten: String) -> void:
	if not haisee():
		return
	haju_asti = -1.0
	game._queue_message("Kallen savun haju lähti %s." % ("vedessä" if miten == "uinti" else "löylyissä"), 2.5)


## Tilarivit (main.gd tilalaatikko).
func rivit() -> Array[String]:
	var out: Array[String] = []
	if kesken:
		out.append("Kallen keikka: %d / %d kuormaa pannulla%s" % [toimitettu, KUORMAT.size(),
			" · olalla %s" % NIMET[game._carry] if kannossa() else ""])
	if haisee():
		out.append("Vaatteet haisee Kallen savulta (%d min)" % ceili(haju_asti - nyt()))
	return out


## Tutkan merkit mökin kehyksessä: [paikka, väri, teksti]. Pino keikan aikana, pannu kuorman kanssa.
func merkit() -> Array:
	if not kesken:
		return []
	if kannossa():
		return [[Vector2(_pannu().x, _pannu().z), Color(0.75, 0.55, 0.3), "Pa"]]
	if pinossa() > 0:
		return [[Vector2(PINO_LOCAL.x, PINO_LOCAL.z), Color(0.93, 0.92, 0.86), "Ta"]]
	return []


# --- Tavarat tienvarressa ja olalla ------------------------------------------------------------

## Pino mökin lapseksi (main.gd mökin rakennuksen jälkeen): kaksi säkkiä lappeellaan päällekkäin, tynnyri pystyssä
## vieressä ja kuusenhavut peitteeksi päällä.
func rakenna_pino() -> void:
	if pino != null:
		return
	var m = game.mokki
	pino = Node3D.new()
	pino.name = "KallenTavarat"
	pino.position = Vector3(PINO_LOCAL.x, Mokki.h(PINO_LOCAL.x, PINO_LOCAL.z), PINO_LOCAL.z)
	m.add_child(pino)
	for i in 2:
		var s := sakki_malli()
		s.position = Vector3(-0.3 + i * 0.04, 0.07 + i * 0.135, 0.02 * i)
		s.rotation = Vector3(PI / 2.0, 0.2 - i * 0.35, 0)  # lappeellaan, pituus z-suunnassa
		s.name = "sakki%d" % i
		pino.add_child(s)
	var t := tynnyri_malli()
	t.position = Vector3(0.4, 0.3, 0.05)
	t.name = "tynnyri"
	pino.add_child(t)
	var havut := Node3D.new()  # kuusenhavut peitteeksi: näkyvät, kun pinossa on jotain
	havut.name = "havut"
	pino.add_child(havut)
	for k in 3:  # säkkien päällä (y = ylemmän säkin pinta); _paivita_pino laskee ne kuormien mukaan
		var br := havu_malli(0.8 + 0.1 * (k % 2))
		br.position = Vector3(-0.4 + k * 0.1, 0.29 + 0.02 * k, -0.2 + 0.2 * k)
		br.rotation = Vector3(0.0, 0.5 + k * 0.7, 0.05 * (k - 1))
		havut.add_child(br)
	_paivita_pino()


## Kuusenhavu: varsi ja kahdella puolella litteät neulasoksat, kärkeä kohti lyhenevät. Pituus x-akselilla.
static func havu_malli(pituus: float) -> Node3D:
	var n := Node3D.new()
	var varsi := Color(0.4, 0.28, 0.16)
	var neula := Color(0.13, 0.27, 0.13)
	B.mesh(n, B.cyl(0.008, 0.015, pituus, 6), Vector3.ZERO, varsi, Vector3(0, 0, 90))
	var osat := 7
	for i in osat:
		var x := -pituus * 0.45 + pituus * 0.9 * i / (osat - 1)
		var l := 0.22 * (1.0 - 0.6 * float(i) / osat)
		for sz in [-1.0, 1.0]:
			var o := B.mesh(n, B.boxm(Vector3(0.05, 0.02, l)), Vector3(x + 0.03, 0, sz * l * 0.45),
				neula.lightened(0.04 * ((i + int(sz)) % 3)))
			o.rotation.y = sz * 0.5
	B.mesh(n, B.boxm(Vector3(pituus * 0.95, 0.025, 0.05)), Vector3.ZERO, neula.darkened(0.1))
	return n


func _paivita_pino() -> void:
	if pino == null:
		return
	pino.visible = kesken
	var left := pinossa() if kesken else 0
	# Säkit lähtevät ylimmästä alkaen, tynnyri viimeisenä.
	(pino.get_node("tynnyri") as Node3D).visible = left >= 1
	(pino.get_node("sakki1") as Node3D).visible = left >= 3  # ylempi säkki lähtee ensin
	(pino.get_node("sakki0") as Node3D).visible = left >= 2
	var hv := pino.get_node("havut") as Node3D
	hv.visible = left >= 1
	hv.position.y = 0.0 if left >= 3 else (-0.135 if left == 2 else -0.27)  # havut jäljellä olevan säkin tai maan päällä


## Paperinen 25 kilon sokerisäkki: vaalea runko, sininen raita, ommeltu suu ja tumma pohjasauma. Pituus y-akselilla.
static func sakki_malli() -> Node3D:
	var n := Node3D.new()
	var paper := Color(0.92, 0.9, 0.82)
	B.mesh(n, B.boxm(Vector3(0.4, 0.62, 0.14)), Vector3.ZERO, paper)
	for sy in [-1.0, 1.0]:  # pullistuneet kyljet
		B.mesh(n, B.boxm(Vector3(0.36, 0.56, 0.04)), Vector3(0, 0, sy * 0.08), paper.darkened(0.04))
	B.mesh(n, B.boxm(Vector3(0.41, 0.1, 0.15)), Vector3(0, 0.08, 0), Color(0.2, 0.32, 0.62))  # painettu raita
	B.mesh(n, B.boxm(Vector3(0.36, 0.03, 0.06)), Vector3(0, 0.32, 0), paper.darkened(0.12))  # ommeltu suu
	B.mesh(n, B.boxm(Vector3(0.38, 0.02, 0.12)), Vector3(0, -0.31, 0), paper.darkened(0.2))
	return n


## Sininen 60 litran muovitynnyri: runko, kaksi vahvikerengasta ja kierrekansi. Akseli y.
static func tynnyri_malli() -> Node3D:
	var n := Node3D.new()
	var blue := Color(0.12, 0.3, 0.62)
	B.mesh(n, B.cyl(0.2, 0.2, 0.6, 16), Vector3.ZERO, blue)
	for y in [-0.15, 0.15]:
		B.mesh(n, B.cyl(0.215, 0.215, 0.04, 16), Vector3(0, y, 0), blue.darkened(0.15))
	B.mesh(n, B.cyl(0.19, 0.2, 0.03, 16), Vector3(0, 0.31, 0), blue.lightened(0.1))
	B.mesh(n, B.cyl(0.05, 0.05, 0.025, 10), Vector3(0.09, 0.33, 0), Color(0.85, 0.85, 0.82))  # korkki
	return n


## Kannettava kuorma (on_foot.set_held luuhun kuorma_luu, paikka kuorma_offset): säkki taittuneena oikean olan yli
## (etu- ja takapuolisko roikkuvat), tynnyri pystyssä selässä köysillä kuin reppu. Kehys kuten Character.attach:
## +X hahmon oikea, +Y ylös, +Z taakse; origo säkin taitteen alapinta (olan päällä) tai tynnyrin etupinnan keskikohta
## (selkää vasten). Animaatioiden (Idle, Walk) rintaranka on 16–20° kumarassa lepoasentoon nähden (mitattu
## tools/testit/kalle_kuormat.tscn), joten juuri kallistetaan saman verran taakse: kuorma on pystyssä kävellessä.
const SAKKI_LEVEYS := 0.32
const SAKKI_PAKSUUS := 0.12
const SAKKI_PUOLI := 0.3  # taitteen puolikkaan pituus
const SAKKI_KULMA := 0.55  # puolikkaiden kaltevuus (rad)
const RANKA_KUMARA := 0.33  # spine_03:n kumara animaatiossa lepoasentoon nähden (rad, n. 19°)


static func kuorma_malli(kind: String) -> Node3D:
	var root := Node3D.new()
	var n := Node3D.new()
	n.rotation.x = RANKA_KUMARA
	root.add_child(n)
	if kind == "kalle_sakki":
		var paper := Color(0.92, 0.9, 0.82)
		var t := SAKKI_PAKSUUS
		for sgn in [-1.0, 1.0]:  # -1 etupuolisko, +1 takapuolisko
			var half := Node3D.new()
			half.rotation.x = SAKKI_KULMA * sgn
			half.position = Vector3(0, t * 0.5, 0)
			n.add_child(half)
			var mid := Vector3(0, 0, sgn * SAKKI_PUOLI * 0.5)
			B.mesh(half, B.boxm(Vector3(SAKKI_LEVEYS - t, t, SAKKI_PUOLI)), mid, paper)
			for sx in [-1.0, 1.0]:  # pyöreät reunat
				B.mesh(half, B.cyl(t * 0.5, t * 0.5, SAKKI_PUOLI, 10), mid + Vector3(sx * (SAKKI_LEVEYS - t) * 0.5, 0, 0),
					paper.darkened(0.05), Vector3(90, 0, 0))
			if sgn < 0.0:
				B.mesh(half, B.boxm(Vector3(SAKKI_LEVEYS - t + 0.01, t + 0.01, 0.07)), mid + Vector3(0, 0, 0.04),
					Color(0.2, 0.32, 0.62))  # painettu raita etupuolella
			B.mesh(half, B.boxm(Vector3(SAKKI_LEVEYS - 0.02, t * 0.5, 0.03)), Vector3(0, 0, sgn * (SAKKI_PUOLI - 0.01)),
				paper.darkened(0.15))  # ommeltu pää
		B.mesh(n, B.cyl(t * 0.5, t * 0.5, SAKKI_LEVEYS - t, 10), Vector3(0, t * 0.5, 0), paper, Vector3(0, 0, 90))  # taite
	else:
		var tyn := tynnyri_malli()
		tyn.position = Vector3(0, 0, 0.21)  # säde 0,2: etupinta selkää vasten
		n.add_child(tyn)
		var rope := Color(0.5, 0.38, 0.2)
		for sx in [-1.0, 1.0]:
			# Köysi tynnyrin yläkaulasta olan yli, rintaa alas kainaloon ja kainalon alta tynnyrin kylkeen.
			var reitti := [Vector3(sx * 0.09, 0.27, 0.03), Vector3(sx * 0.13, 0.32, -0.1), Vector3(sx * 0.15, 0.14, -0.27),
				Vector3(sx * 0.2, 0.04, -0.17), Vector3(sx * 0.19, -0.15, 0.12)]
			for i in reitti.size() - 1:
				B.tube(n, reitti[i], reitti[i + 1], 0.011, rope)
		B.mesh(n, B.cyl(0.206, 0.206, 0.025, 16), Vector3(0, -0.15, 0.21), rope)  # köysi tynnyrin ympäri
		B.mesh(n, B.cyl(0.212, 0.212, 0.025, 16), Vector3(0, 0.12, 0.21), rope)
	return root


static func kuorma_luu(_kind: String) -> String:
	return "spine_03"


## Kuorman origon paikka luun lepoasennosta hahmon kehyksessä. Laskettu mitatusta asennosta: säkin taite olan päälle
## (n. 0,28 m spine_03:n yläpuolelle, olkanivelen kohdalle x 0,2) ja tynnyrin keskikohta selän keskelle.
static func kuorma_offset(kind: String) -> Vector3:
	return Vector3(0.175, 0.187, 0.085) if kind == "kalle_sakki" else Vector3(0.0, -0.123, 0.116)


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("kalle_keikka", "keikat", keikat)
	cfg.set_value("kalle_keikka", "kesken", kesken)
	cfg.set_value("kalle_keikka", "toimitettu", toimitettu)
	cfg.set_value("kalle_keikka", "tehty_paiva", tehty_paiva)
	cfg.set_value("kalle_keikka", "haju_asti", haju_asti)
	cfg.set_value("kalle_keikka", "huomattu", huomattu)


func load_from(cfg: ConfigFile) -> void:
	keikat = int(cfg.get_value("kalle_keikka", "keikat", 0))
	kesken = bool(cfg.get_value("kalle_keikka", "kesken", false))
	toimitettu = clampi(int(cfg.get_value("kalle_keikka", "toimitettu", 0)), 0, KUORMAT.size() - 1)
	tehty_paiva = int(cfg.get_value("kalle_keikka", "tehty_paiva", -1))
	haju_asti = float(cfg.get_value("kalle_keikka", "haju_asti", -1.0))
	huomattu = int(cfg.get_value("kalle_keikka", "huomattu", 0))
	_paivita_pino()
