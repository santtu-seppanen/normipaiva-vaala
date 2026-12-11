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
## Laudan mitta (saw_game.gd lauta-tila): tynnyrin päädyn laudat, sopiva pituus metreinä.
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

var terva := 0  # saunalle kerätty terva (litraa)
var laudat := 0  # sahatut laudat
var kuljetettu := false  # isäntä vei tavarat laavulle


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


## Korjattu: #165 asettaa lipun. Väliaikainen (#160, V-201): avainten jälkeen (näytös 2) sauna on kunnossa, koska luku 3
## lasketaan silloin tehdyksi; muuten pelaaja menettäisi tynnyrisaunan löylyt.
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


func load_from(cfg: ConfigFile) -> void:
	terva = clampi(int(cfg.get_value("tynnyrisauna", "terva", 0)), 0, TERVA_L)
	laudat = clampi(int(cfg.get_value("tynnyrisauna", "laudat", 0)), 0, LAUDAT)
	kuljetettu = bool(cfg.get_value("tynnyrisauna", "kuljetettu", false))


## Tarvikkeet (#164): tervatynnyri (kannessa valunutta tervaa), kahdentoista laudan pino rimoilla ja kaksi vannetta
## (Ø 2,2 m) maassa päällekkäin. Origo maan tasolla. karry = peräkärryn lavalle (2,1 m leveä): vanteet tynnyrin ympärillä,
## laudat niiden takana pituussuunnassa (+Z = kärryn perä).
static func tarvikkeet(karry := false) -> Node3D:
	var root := Node3D.new()
	var barrel := Vector3(0, 0, -1.2) if karry else Vector3.ZERO
	var hoops := Vector3(0, 0, -1.2) if karry else Vector3(-0.6, 0, 0.3)
	var tar := Color(0.12, 0.08, 0.05)
	B.mesh(root, B.cyl(0.29, 0.29, 0.88, 16), barrel + Vector3(0, 0.44, 0), Color(0.2, 0.13, 0.08))
	for y in [0.12, 0.44, 0.76]:
		B.mesh(root, B.cyl(0.3, 0.3, 0.03, 16), barrel + Vector3(0, y, 0), Color(0.28, 0.2, 0.14))
	B.mesh(root, B.cyl(0.27, 0.27, 0.01, 16), barrel + Vector3(0, 0.885, 0), tar)
	B.mesh(root, B.boxm(Vector3(0.05, 0.3, 0.01)), barrel + Vector3(0.18, 0.72, 0.285), tar).rotation.z = 0.1  # valuma
	var board := Color(0.9, 0.79, 0.6)
	for k in 12:  # neljä kerrosta, kolme rinnakkain
		var layer := k / 3
		var at := Vector3(-0.15 + (k % 3) * 0.15, 0.065 + layer * 0.047, 0.6) if karry else \
			Vector3(0.75 + (k % 3) * 0.15, 0.065 + layer * 0.047, 0)
		var b := B.mesh(root, B.boxm(Vector3(0.14, 0.045, 0.5)), at, board.darkened(0.04 * ((k * 7) % 3)))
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
		root.add_child(hoop)
	return root
