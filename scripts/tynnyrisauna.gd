extends RefCounted
## Luku 3 Tynnyrisauna, tarvikkeet ja kuljetus (#164, docs/tarinarunko.md): Keskimmäisen laavun tynnyrisauna on lahonnut,
## ja sankari kerää korjaukseen tervan omasta tervahaudasta (TERVA_L litraa, ei myydä Santulle), laudat mökin sahapukilla
## (LAUDAT kpl, saw_game.gd lauta-tila) ja vanteet Kaisuan konevajasta (lippu kaisua_vanteet, #163). Kun tavarat ovat
## koossa, Kaisuan isäntä vie ne traktorin peräkärryllä laavulle (välianimaatio cutscene.tynnyri_kuljetus): mökin
## Likanen ja laavun Keskimmäinen eivät ole yhteydessä, joten veneellä ei pääse (käyttäjän valinta 11.12.).
## Korjaus on #165 (lippu tynnyrisauna_korjattu); siihen asti sauna on rikki eikä lämpiä.
## Keräys alkaa, kun Santtu on kertonut saunasta (luvun ensimmäinen vaihe kuultu, main.gd _tynnyri_auki).

const B := preload("res://scripts/build.gd")

const TERVA_L := 20
const LAUDAT := 12
## Laudan mitta (saw_game.gd lauta-tila), sopiva pituus metreinä: kyljen kuuteen lahoon kohtaan (PAIKAT, #165) kaksi
## 14 cm:n lautaa rinnakkain kuhunkin.
const LAUTA_MIN := 0.42
const LAUTA_MAX := 0.58

const SANTTU_VIHJE := "Laavun tynnyrisauna on ihan laho. Mää lupasin sen kylälle kesäksi, mutta selkä ei kestä. Tee sää se. Tervaa oma hauta, kakskymmentä litraa, lautoja sahapukilla kakstoista ja vanteet Kaisuan isännältä. Isäntä vie tavarat traktorilla laavulle, sinne on mopon matka."
const SANTTU_KESKEN := [
	"Terva haudasta tynnyriin, ei mulle myyntiin. Kakskymmentä litraa riittää.",
	"Laudat pukilla, puolen metrin pätkiä. Suoraan, niin ne asettuu.",
	"Vanteet saat Kaisuan konevajasta. Isäntä tietää.",
	"Ku kaikki on koossa, isäntä vie ne traktorilla. Mää en jaksa kantaa.",
]
const SANTTU_KOOSSA := "Nyt on kaikki. Mene Kaisuan isännän puheille, se vie tavarat laavulle."
const SANTTU_PERILLA := "Tavarat on laavulla. Korjaus on sun käsissä, mää vaan kattelen."

## Isäntä (kaisua.gd talk_*): kysymys, kun tarvikkeet ovat koossa; repliikit välianimaatioon.
const ISANTA_VALINTA := "Veisitkö tynnyrisaunan tavarat traktorilla Keskimmäisen laavulle?"
const ISANTA_KESKEN := "Tynnyrisaunan kamat? Kerää ensin kaikki, terva, laudat ja vanteet, niin mää vien ne kerralla."
const KULJETUS_REPLIIKIT := [
	["isanta", "Terva, laudat ja vanteet. Nostetaan kärryyn, niin ei tarvi kahta kertaa ajaa."],
	["isanta", "Keskimmäisentietä pohjoiseen. Kyllä se tuolla laavun luona on."],
	["isanta", "No onhan se lahonnut. Vanteet löysällä ja kiuas kylmä. Mutta tynnyri on vielä hyvä runko."],
	["isanta", "Tässä ne on. Kyllä sää sen kuntoon saat. Mää lähen takasin pellolle."],
]

## Ensilöylyt (#166): saapuminen laavulle ([nimi, teksti, äänen ryhmä]; cutscene.tynnyri_saapuminen), löylyjen juttu
## ([ryhmä, teksti]; cutscene.sauna_relax: "santtu" tai "pelaaja"), Kallen kiusaus mökillä ja Santun avaimet.
const SAAPUU_REPLIIKIT := [
	["Korpi-Kalle", "Kato perkele! Se seisoo ja savuaa. Mää haistoin sen metsään asti.", "muu"],
	["Santtu", "Mää sanoin. Ku tälle annetaan homma, se tekee sen loppuun.", "santtu"],
	["Korpi-Kalle", "Mulla on Rosvon takana pullo. Ilta on vielä nuori, mietitään löylyjen jälkeen.", "muu"],
]
const LOYLY_JUTTU := [
	["santtu", "Hyvät löylyt. Kylän sauna taas pystyssä, ja ite sen teit."],
	["pelaaja", "Mää mietin sitä peliä. Ja vaimoa."],
	["santtu", "Sää et tarvi vaimolta anteeks peliä vaan sitä, ettet nähny sitä ihmistä."],
	["pelaaja", "...Niin."],
	["santtu", "Tämän saunan sää näit loppuun asti. Siitä se alkaa."],
]
const KALLE_ROSVO := "No niin. Rosvon takana on se pullo. Lähetäänkö? Santtu ei huomaa mitään, ja huomenna on uus päivä."
const ROSVO_LAHDE := "Lähetään Rosvolle (Santun luottamus laskee)"
const ROSVO_EI := "Ei tänään. Mää jään Santun kanssa."
const ROSVO_VIESTI := "Reissu venyi Kallen kanssa Ranta-Rosvon takana pullon äärellä. Santtu katsoi perään eikä sanonut mitään: mopon avaimet jäivät hänen taskuunsa."
const SANTTU_VALMIS := "Tässä. Mopon avaimet. Nyt sää oot valmis. Pijä se ehjänä, ja bensat maksat ite."
const SANTTU_LUVUT_KESKEN := "Hyvät löylyt. Mutta kaikki hommat ei oo vielä tehty. Katotaan sitte avaimia."
## Varastus (#166): avaimet kuistin naulasta yöllä. Santtu muistaa näytöksessä 2 (tervehdys kerran päivässä, kolme kertaa).
const VARKAUS_VIESTI := "Otit mopon avaimet naulasta. Santtu kuorsaa sisällä. Vaala aukeaa, mutta Santtu huomaa aamulla."
const SANTTU_VARKAUS := [
	"Avaimet hävis naulasta yöllä. Kyllä mää tiiän, kuka ne otti.",
	"Naula on vieläki tyhjä. Mää en sano mitään, mutta muistan.",
	"Olisit pyytäny. Mää oisin antanu, ku aika ois ollu.",
]

## Korjauskohdat (#165): saunan +X-kylki (kasan ja laavun puoli). Lauta k (kulma k * 360° / 28, 0 = +X-kylki keskeltä,
## 90° = katto, kuten mokki.gd _build_barrel), paikan keskikohta z ja tila: "puuttuu" = laho pala on jo pudonnut,
## "laho" = irrotetaan sorkkaraudalla. Paikka on laudan mittainen (PAIKKA_L), ja kaksi uutta lautaa naulataan reiän päälle.
const PAIKAT := [[0, 0.0, "puuttuu"], [1, 0.05, "laho"], [25, -0.75, "laho"], [26, -0.75, "puuttuu"], [26, 0.7, "laho"],
	[24, 0.7, "laho"]]
const PAIKKA_L := 0.5
const KYLKI := [23, 24, 25, 26, 27, 0, 1]  # tervattava kylki (laudat paanujen alapuolella, +X)

## Korjauspelin Santtu (tynnyri_korjaus_game.gd): ei neuvo ilman kysymystä; kysymys (välilyönti) maksaa tähden osan.
const KORJAUS_ALKU := "Mää istun tässä. Sää korjaat. Kysy jos on pakko, mutta ite oppii paremmin."
const KORJAUS_KYSY := {
	"irti": "Lahot palat on tummia ja sammaleisia, ne joustaa. Sorkkarauta rakoon ja vääntöä, ehjiä ei revitä.",
	"laudat": "Kaks lautaa rinnakkain joka reiän päälle ja kumpaankin kaks naulaa, päihin. Osu naulan kantaan.",
	"vanteet": "Vanne kasasta paikalleen ja kiristä. Vihreällä lukkoon, liika kiristys katkasee pultin.",
	"terva": "Siveltimellä koko kylki, rauhassa. Jos pitää yhdessä kohtaa, terva valuu.",
	"kiuas": "Piippu suoraan ensin, sitten ovi auki, puut pesään ja tuli.",
}
const KORJAUS_REAKTIO := {
	"ehja": ["Hei, se oli ehjä lauta!", "No nyt revit hyvää puuta."],
	"ohi": ["Auts. Peukalo ei oo naula.", "Ohi meni."],
	"naps": ["Naps! Liikaa kiristystä.", "Pultti meni. Uus pultti ja alusta."],
	"loysa": ["Löysä vielä.", "Ei se vielä pidä."],
	"valuu": ["Valuu.", "Terva valuu, ku jää paikalleen."],
	"irti": ["Laho lähti.", "Siinä oli sammalta enemmän ku puuta."],
	"lauta": ["Suora lauta. Hyvä.", "Istuu ku valettu."],
	"vanne": ["Kireellä.", "Nyt se pysyy kasassa."],
	"terva": ["Tuoksuu ku isoisän aikaan.", "Tervattu kylki. Kestää taas."],
	"tuli": ["Tuli palaa! Kohta on löylyt.", "Savu nousee suoraan. Hyvä veto."],
}

var terva := 0  # saunalle kerätty terva (litraa)
var laudat := 0  # sahatut laudat
var kuljetettu := false  # isäntä vei tavarat laavulle
var tahdet := 0  # korjauspelin tähdet (#165), 0 = ei korjattu
var kysymykset := 0  # korjauspelissä Santulta kysytyt


## Tähdet kysymysten mukaan (#165): ilman kysymyksiä kolme, yksi tai kaksi kysymystä kaksi, enemmän yksi.
static func tahdet_kysymyksista(n: int) -> int:
	return 3 if n <= 0 else (2 if n <= 2 else 1)


## Laudan k palat kyljen suunnassa (z -1,6 .. 1,6) korjauskohtien (PAIKAT) mukaan: [[z0, z1, tila]], tila "" (ehjä),
## "laho" tai "puuttuu".
static func lauta_palat(k: int) -> Array:
	var cuts: Array = []
	for pk: Array in PAIKAT:
		if int(pk[0]) == k:
			cuts.append([float(pk[1]) - PAIKKA_L / 2.0, float(pk[1]) + PAIKKA_L / 2.0, String(pk[2])])
	cuts.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var out: Array = []
	var z := -1.6
	for c: Array in cuts:
		if c[0] > z + 0.001:
			out.append([z, c[0], ""])
		out.append(c)
		z = c[1]
	if z < 1.6 - 0.001:
		out.append([z, 1.6, ""])
	return out


func terva_ok() -> bool:
	return terva >= TERVA_L


func laudat_ok() -> bool:
	return laudat >= LAUDAT


## Tavarat koossa (vanteet: lippu kaisua_vanteet).
func koossa(vanteet: bool) -> bool:
	return terva_ok() and laudat_ok() and vanteet


## Tervahaudan litroista saunalle (loput myydään Santulle): palauttaa saunalle menneet litrat.
func lisaa_terva(litrat: int) -> int:
	var n := clampi(TERVA_L - terva, 0, maxi(litrat, 0))
	terva += n
	return n


## Korjattu: #165 asettaa lipun. Väliaikainen (vain ennen #166:ta, quests.TYNNYRI_VALIAIKAINEN nyt false): avainten jälkeen
## (näytös 2) sauna oli kunnossa, koska luku 3 laskettiin silloin tehdyksi.
## valiaikainen = quests.TYNNYRI_VALIAIKAINEN (ei preloadia: quests.gd lataa tämän tiedoston).
static func korjattu(tarina, valiaikainen: bool) -> bool:
	return tarina.lippu("tynnyrisauna_korjattu") or (valiaikainen and tarina.naytos >= 2)


## Santun juttu luvun aikana (vihjeen jälkeen): seuraava puuttuva tarvike.
func santtu_rivi(vanteet: bool) -> String:
	if kuljetettu:
		return SANTTU_PERILLA
	if koossa(vanteet):
		return SANTTU_KOOSSA
	if not terva_ok():
		return SANTTU_KESKEN[0]
	if not laudat_ok():
		return SANTTU_KESKEN[1]
	return SANTTU_KESKEN[2]


## Päiväkirjan edistyminen (main.gd quest_progress).
func edistyminen(key: String) -> String:
	match key:
		"tynnyri_terva":
			return "%d / %d l" % [mini(terva, TERVA_L), TERVA_L]
		"tynnyri_laudat":
			return "%d / %d" % [mini(laudat, LAUDAT), LAUDAT]
	return ""


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("tynnyrisauna", "terva", terva)
	cfg.set_value("tynnyrisauna", "laudat", laudat)
	cfg.set_value("tynnyrisauna", "kuljetettu", kuljetettu)
	cfg.set_value("tynnyrisauna", "tahdet", tahdet)
	cfg.set_value("tynnyrisauna", "kysymykset", kysymykset)


func load_from(cfg: ConfigFile) -> void:
	terva = clampi(int(cfg.get_value("tynnyrisauna", "terva", 0)), 0, TERVA_L)
	laudat = clampi(int(cfg.get_value("tynnyrisauna", "laudat", 0)), 0, LAUDAT)
	kuljetettu = bool(cfg.get_value("tynnyrisauna", "kuljetettu", false))
	tahdet = clampi(int(cfg.get_value("tynnyrisauna", "tahdet", 0)), 0, 3)
	kysymykset = maxi(int(cfg.get_value("tynnyrisauna", "kysymykset", 0)), 0)


## Tarvikkeet (#164): tervatynnyri (kannessa valunutta tervaa), kahdentoista laudan pino rimoilla ja kaksi vannetta
## (Ø 2,2 m) maassa päällekkäin. Origo maan tasolla. karry = peräkärryn lavalle (2,1 m leveä): vanteet tynnyrin ympärillä,
## laudat niiden takana pituussuunnassa (+Z = kärryn perä).
static func tarvikkeet(karry := false) -> Node3D:
	var root := Node3D.new()
	var tg := Node3D.new()  # osat nimettyinä: korjauspeli (#165) piilottaa käytetyt
	tg.name = "Terva"
	root.add_child(tg)
	var lg := Node3D.new()
	lg.name = "Laudat"
	root.add_child(lg)
	var vg := Node3D.new()
	vg.name = "Vanteet"
	root.add_child(vg)
	var barrel := Vector3(0, 0, -1.2) if karry else Vector3.ZERO
	var hoops := Vector3(0, 0, -1.2) if karry else Vector3(-0.6, 0, 0.3)
	var tar := Color(0.12, 0.08, 0.05)
	B.mesh(tg, B.cyl(0.29, 0.29, 0.88, 16), barrel + Vector3(0, 0.44, 0), Color(0.2, 0.13, 0.08))
	for y in [0.12, 0.44, 0.76]:
		B.mesh(tg, B.cyl(0.3, 0.3, 0.03, 16), barrel + Vector3(0, y, 0), Color(0.28, 0.2, 0.14))
	B.mesh(tg, B.cyl(0.27, 0.27, 0.01, 16), barrel + Vector3(0, 0.885, 0), tar)
	B.mesh(tg, B.boxm(Vector3(0.05, 0.3, 0.01)), barrel + Vector3(0.18, 0.72, 0.285), tar).rotation.z = 0.1  # valuma
	var board := Color(0.9, 0.79, 0.6)
	for k in 12:  # neljä kerrosta, kolme rinnakkain
		var layer := k / 3
		var at := Vector3(-0.15 + (k % 3) * 0.15, 0.065 + layer * 0.047, 0.6) if karry else \
			Vector3(0.75 + (k % 3) * 0.15, 0.065 + layer * 0.047, 0)
		var b := B.mesh(lg, B.boxm(Vector3(0.14, 0.045, 0.5)), at, board.darkened(0.04 * ((k * 7) % 3)))
		b.rotation.y = 0.02 * ((k * 5) % 3 - 1)
	for x in [-0.25, 0.25]:  # rimat laudan alla (kärryssä poikittain)
		var rima := B.mesh(root, B.boxm(Vector3(0.04, 0.04, 0.62)), (Vector3(0, 0.02, 0.6 + x) if karry else Vector3(0.9 + x, 0.02, 0)),
			Color(0.5, 0.4, 0.28))
		if karry:
			rima.rotation.y = PI / 2.0
	for i in 2:
		var hoop := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.98
		tm.outer_radius = 1.01
		tm.rings = 28
		tm.ring_segments = 5
		hoop.mesh = tm
		hoop.material_override = B.mat(Color(0.3, 0.3, 0.32))
		hoop.position = hoops + Vector3(i * 0.05, 0.02 + i * 0.032, 0)
		vg.add_child(hoop)
	return root
