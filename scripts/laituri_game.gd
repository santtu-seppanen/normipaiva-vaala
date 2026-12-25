extends "res://scripts/kota_minigame.gd"
## Laiturin korjaus (Santun homma), FPS-minipeli polvillaan laiturin kannella. Lahot laudat irti sorkkaraudalla
## (klikkaa lautaa, kunnes se irtoaa), uusi lauta paikalleen (klikkaa tyhjää kohtaa) ja naula kumpaankin päähän.
## Naulaus: tähtäin tarttuu lähimpään kesken olevaan naulaan (MAGNEETTI) ja kamera kumartuu sen luo. Ensin kevyt
## napautus (peukalo ja etusormi pitävät naulaa), sitten nappi pohjassa vasara nousee ja irrottaessa lyö: mitä
## korkeammalta, sitä syvemmälle. Pelkkä naputtelu riittää myös, se on vain hitaampi. Kova isku, kun peukalo vielä pitää
## naulaa, osuu peukaloon; kova isku reilusti ohi tähdäten voi taivuttaa naulan (oikea nappi vetää sen pois).
## Santtu katsoo vieressä ja kommentoi.
## mokki.gd:n laiturin (dock_body) lapsi: origo = paikkalautojen alku kannen pinnalla, +Z järvelle päin.

const Mokki := preload("res://scripts/mokki.gd")
const Looks := preload("res://scripts/looks.gd")
const Ote := preload("res://scripts/ote.gd")

signal fixed_plank
signal thumb

const SLOTS := 3
const PITCH := 0.55  # lautojen jako laiturissa
const DECK_Y := 0.27  # kannen pinta laiturin kehyksessä
const NAIL_X := 0.58
const NAIL_HIT := 0.1  # tähtäin tätä lähempänä naulaa: isku osuu täysillä
const NAIL_GLANCE := 0.2  # tätä lähempänä isku lipsahtaa (puolet tehosta, kova isku voi taivuttaa naulan)
const MAGNEETTI := 0.26  # tätä lähempänä tähtäin hakeutuu naulaan, kun hiiri on paikallaan
const NOSTO_S := 0.55  # napin pito täyteen voimaan
const NOSTO_MAX := 1.4  # tätä pidempään koholla: käsi väsyy ja voima laskee
const KEVYT := 0.5  # tätä heikompi isku on napautus (peukalo turvassa)
const PIDOSSA := 0.2  # naula pysyy itse pystyssä, kun se on tätä syvemmällä
const SYVEMMAS := Vector2(0.17, 0.42)  # upotus iskua kohti: napautus ja täysi isku
const ISKU_S := 0.09  # vasara alas
const PALUU_S := 0.2  # ja takaisin koholle
const VASARA_KANTA := Vector3(0.063, 0.343, 0.0)  # lyöntipinnan keskikohta vasaran kehyksessä
const NAULA_H := 0.1  # pystyssä olevan naulan korkeus laudasta
const KUMARRUS := Vector3(-0.1, 0.5, -0.42)  # silmän paikka naulaan nähden (x peilataan laudan pään mukaan)
const PRY_CLICKS := 3
const EYE := Vector3(0.0, 1.0, -0.9)

const LAHO := Color(0.42, 0.41, 0.36)  # harmaantunut, laho
const FRESH := Color(0.78, 0.74, 0.5)  # painekyllästetty, vihertävä
const NAIL := Color(0.62, 0.62, 0.64)
const STEEL := Color(0.3, 0.31, 0.34)
const KAHVA_R := 0.017  # vasaran kahvan säde ja ottokohta
const KAHVA_AT := Vector3(0, 0.075, 0)
const RAUTA_R := 0.012  # sorkkaraudan varsi; oikean ja vasemman käden ottokohdat varrella
const RAUTA_OTE := Vector2(0.03, 0.17)
const RAUTA_KIERTO := Vector2(2.75, 0.65)
const NAULA_R := 0.0045
## Vasemman käden pinsettiote naulasta (Ote.pinch): naula peukalon ja etusormen päiden välissä, kämmen alaspäin. Sormenpäiden
## korkeus laudasta, käden suunta laudan tasossa ja kyynärpään suunta on haettu niin, että ote ja naulan kanta näkyvät
## pelaajalle, kannan ympärillä on vapaata vasaran päälle (yli 5 cm) ja ranne pysyy nivelrajoissa.
const NAULA_PINCH := {"etu": [0.4, 0.4, 0.2], "sivu": -0.4, "kallistus": PI / 4.0}
const NAULA_OTE_Y := 0.028
const NAULA_KULMA := -0.6
const NAULA_POLE := Vector3(0, 0.06, -0.2)

const LINES := {
	"start": [["santtu", "Lahot pois, uudet tilalle. Naulat on purkissa."], ["santtu", "Polvillaan ollaan, ei kumarrella. Selkä kiittää."],
		["santtu", "Naula päähän, ei peukaloon."]],
	"pry": [["santtu", "Väännä, väännä! Se on lahonnu kiinni."], ["santtu", "Sorkkarauta on tehty tähän."]],
	"pried": [["santtu", "Irti on! Tuo menee saunan pesään."], ["santtu", "Kato miten laho. Hyvä ettei kukaan tippunu."]],
	"placed": [["santtu", "Uus lauta paikalleen. Sydänpuoli alas."], ["santtu", "Hyvää painekyllästettyä. Kestää lapsenlapsille."]],
	"nail": [["santtu", "Hyvä isku!"], ["santtu", "Noin se uppoaa."]],
	"set": [["santtu", "Noin, pystyssä pysyy. Nyt peukalo pois ja kunnolla."], ["santtu", "Kevyesti alkuun, sitten täysillä."]],
	"nail_done": [["santtu", "Kanta pintaan. Kunnon naula."], ["santtu", "Siinä se on."]],
	"bent": [["santtu", "Naula meni vinoon! Pois ja uus."], ["santtu", "Ei sitä noin hakata!"], ["santtu", "Banaani. Vedä pois."]],
	"glance": [["santtu", "Lipsahti. Suoraan päälle."], ["santtu", "Kanta on keskellä, ei vieressä."]],
	"pull": [["santtu", "Uus naula purkista. Niitä on."], ["santtu", "Vasaran takaosalla saa irti."]],
	"thumb": [["santtu", "Peukalo ei oo naula!"], ["santtu", "No voi... laita kylmää järvivettä."],
		["santtu", "Ei sitä noin hakata! Kato mihin lyöt."], ["santtu", "Kiroilu on sallittua, mutta naapurit kuulee."]],
	"miss": [["santtu", "Ohi. Lauta ei oo vihollinen."], ["santtu", "Tähtää naulaan."]],
	"plank_done": [["santtu", "Lauta valmis! Seuraava."], ["santtu", "Hyvin kantaa."]],
	"done": [["santtu", "Laituri kantaa taas! Nyt voi vieraat kävellä huoletta."]],
	"gust": [["santtu", "Järveltä puhaltaa. Odota hetki."], ["santtu", "Puuska! Vasara pois naaman edestä."]],
	"idle": [["santtu", "Ei se laituri itestään korjaannu."], ["santtu", "Joko kahvitauko?"]],
}
const CURSES := ["AIIIII PERKELE!", "VOI SAA... PEUKALO!", "SAATANAN SAATANA!", "AU AU AU!", "HELVETIN HELVETTI!"]

## Paikkalautojen tila (jaettu mokki.gd:n kanssa, jää näkyviin pelin jälkeen): SLOTS kpl
## {s: "laho" / "tyhja" / "uusi" / "valmis", pry: int, nails: [syvyys, syvyys], bent: [bool, bool]}.
var state: Array = []
var patch: Node3D
var patch_z := 0.0  # paikkalautojen alku laiturin kehyksessä
var drunk := 0.0
var all_done := false
var thumbs := 0
## Laudoituksen mitat ja ulkoasu ovat muuttujia, jotta sama peli käy toisellekin laudoitukselle (savusaunan lauteet:
## lauteet_game.gd asettaa nämä _init:ssä). Oletukset = laituri.
var jako := PITCH  # lautojen jako
var lauta := Vector3(1.48, 0.05, 0.44)  # paikkalaudan koko
var naula_x := NAIL_X
var vari_laho := LAHO
var vari_uusi := FRESH
var polvi := Vector2(0.86, -0.8)  # silmä vääntäessä ja lautaa asettaessa: korkeus ja z laudan keskeltä
var kumarrus := KUMARRUS  # silmä naulaan nähden
var perus_y := EYE.y  # silmän korkeus selkä suorana: rungon kumarrus lasketaan tästä kumarrus.y:hyn
var rauta_kulma := 0.85  # sorkkaraudan varren kulma vaakatasosta levossa (rad); vääntö laskee sitä 0,4
var sanat := {"laudat": "Laudat", "lauta": "lauta", "valmis": "Laituri korjattu!", "tahtaa": "Tähtää laiturin lautaan"}

var _hammer: Node3D
var _bar: Node3D  # sorkkarauta: kädessä, kun tähtäin on lahossa laudassa
var _swing_t := -1.0
var _bar_t := -1.0  # sorkkaraudan vääntö
var _nosto := -1.0  # kuinka kauan vasaraa on nostettu (nappi pohjassa), -1 = ei nosteta
var _voima := 0.0  # lyönnin voima (0–1)
var _osuttu := false  # tämän heilautuksen isku on jo laskettu
var _rauta_at := Vector3.INF  # sorkkaraudan kynnen kohta
var _vasara_at := Vector3(0.3, 0.03, 0.2)  # mihin vasara on laskeutumassa (seuraa tähtäintä pehmeästi)
var _hiiri_t := 9.0  # aika viimeisestä hiiren liikkeestä
var _silma := EYE  # silmän paikka, kun ei naulata
var _katse := Vector3.INF  # piste, johon katse liukuu itsestään (seuraava naula tai lauta), INF = ei liu'u
var _hahmo: Node3D  # pelaajan oma hahmo: kädet
var _olka0 := Vector3.ZERO  # hartioiden keskikohta hahmon kehyksessä
var _kasivarsi := 0.5  # olkanivelestä ranteeseen (m)
var _ote_vasara := {}
var _ote_rauta_r := {}
var _ote_rauta_l := {}
var _ote_naula := {}
var _otteet := {}  # "_r"/"_l" -> käytössä oleva ote
var _turvotus: Node3D
var _kasi := Transform3D()  # vasemman käden ote naulasta: +Y ylös, +Z pelaajasta poispäin, origo sormenpäiden välissä
var _kasi_pois := 0.0  # 0 = pitää naulaa, 1 = vedetty pois
var _kasi_kohta := Vector3(0.58, 0.03, 0.0)
var _peukalo_t := 0.0  # osuman jälkeen peukalo punoittaa
var _rengas: MeshInstance3D  # tähdättävän naulan merkki
var _haamu: Node3D  # uusi lauta läpikuultavana tyhjän kohdan päällä
var _mittari: Control  # iskun voima kaarena naulan ympärillä
## Testi pitää nappia pohjassa ilman hiirtä.
var sim_press := false
var _idle_t := 0.0
var _flash: ColorRect


func _init() -> void:
	eye = EYE
	_pitch = -0.95
	pitch_min = -1.4
	pitch_max = 0.1
	yaw_limit = 0.9
	lines = LINES
	watcher_spots = {"santtu": Vector3(0.35, 0, 2.7)}  # laiturilla korjauskohdan takana, katse pelaajaan
	watch_at = Vector3(0, 0, 0.55)
	huojunta = 0.35
	help_text = "%s väännä, aseta lauta, napauta naulaa (pohjassa: kova isku)   %s vedä vino naula pois   %s lopeta" % [
		Settings.cap("interact", "Hiiri vasen"), Settings.cap("bell", "Hiiri oikea"), Settings.cap("mount")]


## Uusi korjauspäivä: SLOTS lahoa lautaa.
static func new_state() -> Array:
	var out := []
	for i in SLOTS:
		out.append({"s": "laho", "pry": 0, "nails": [0.0, 0.0], "bent": [false, false]})
	return out


static func is_done(st: Array) -> bool:
	return not st.is_empty() and st.all(func(sl): return sl.s == "valmis")


## Paikkalaudat (lahot, tyhjät kohdat ja uudet naulattuine lautoineen) laiturin kehykseen kohtaan z0. Tyhjä tila
## (ei laiturihommaa) = tavalliset laiturin lankut, sillä mokki.gd jättää korjauskohdan lankut tämän piirrettäviksi.
## Paikkalauta on paksumpi (5 cm), joten se nousee palkeista hieman muiden yläpuolelle.
static func build_patch(parent: Node3D, st: Array, z0: float) -> void:
	for c in parent.get_children():
		c.free()
	if st.is_empty():
		for i in SLOTS:
			var k := roundi(z0 / PITCH) + i
			Mokki.deck_plank(parent, Vector3(0, 0.26, z0 + i * PITCH), Mokki.DOCK_WOOD.lightened(0.06 * ((k * 7) % 3) - 0.03), k)
		return
	var size := Vector3(1.48, 0.05, 0.44)
	for i in st.size():
		var sl: Dictionary = st[i]
		var z := z0 + i * PITCH
		match sl.s:
			"laho":
				var p := Mokki.deck_plank(parent, Vector3(0, DECK_Y + 0.006, z), LAHO, 100 + i, size)
				p.rotation.x = -0.06 * sl.pry
				p.position.y += 0.025 * sl.pry
				B.mesh(p, B.boxm(Vector3(0.9, 0.004, 0.012)), Vector3(0.1, 0.025, 0.05), Color(0.12, 0.12, 0.1))  # halkeama
				B.mesh(p, B.boxm(Vector3(0.35, 0.004, 0.01)), Vector3(-0.45, 0.025, -0.08), Color(0.12, 0.12, 0.1))
				for k in 5:  # tummat lahokohdat
					var lp := B.mesh(p, B.cyl(0.07, 0.07, 0.002, 10), Vector3(-0.6 + k * 0.3, 0.026, -0.1 + (k % 3) * 0.1), LAHO.darkened(0.3))
					lp.scale = Vector3(1.4, 1.0, 0.6)
				for k in 4:  # sammalmättäät: epäsäännöllisiä kumpareita kahdessa vihreässä
					var mc := Vector3(-0.6 + k * 0.37, 0.026, -0.15 + (k % 2) * 0.28)
					for b in 6:
						var a := b * 1.7 + k
						var bm := B.mesh(p, B.sphere(0.022 + (b % 3) * 0.008, 6), mc + Vector3(cos(a) * 0.035 * (b % 3), 0.0, sin(a) * 0.03 * ((b + 1) % 3)),
							Color(0.26, 0.38, 0.14) if b % 2 == 0 else Color(0.36, 0.48, 0.18))
						bm.scale = Vector3(1.2, 0.45, 1.0)
			"tyhja":
				pass  # aukko: palkit ja järvi näkyvät
			_:
				Mokki.deck_plank(parent, Vector3(0, DECK_Y + 0.006, z), FRESH, 200 + i, size)
				for k in 2:
					var nail := Node3D.new()
					nail.position = Vector3((-1 if k == 0 else 1) * NAIL_X, DECK_Y + 0.031, z)
					parent.add_child(nail)
					var up: float = (1.0 - sl.nails[k]) * NAULA_H
					if sl.bent[k]:
						nail.rotation.z = 1.1 * (-1 if k == 0 else 1)
					B.mesh(nail, B.cyl(0.0045, 0.0045, up + 0.002, 8), Vector3(0, up / 2.0, 0), NAIL)
					B.mesh(nail, B.cyl(0.013, 0.012, 0.004, 14), Vector3(0, up + 0.002, 0), NAIL.lightened(0.15))


func _start() -> void:
	if state.is_empty():
		state = new_state()
	_build_hammer()
	_flash = ColorRect.new()
	_flash.color = Color(0.9, 0.05, 0.02, 0.0)
	_flash.anchor_right = 1.0
	_flash.anchor_bottom = 1.0
	_layer.add_child(_flash)
	_mittari = Control.new()
	_mittari.anchor_right = 1.0
	_mittari.anchor_bottom = 1.0
	_mittari.draw.connect(_draw_mittari)
	_layer.add_child(_mittari)
	_build_hahmo()
	_rengas = MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.034
	rm.outer_radius = 0.041
	rm.rings = 28
	rm.ring_segments = 6
	_rengas.mesh = rm
	_rengas.material_override = B.unshaded(Color(1.0, 0.85, 0.2, 0.85))
	_rengas.scale.y = 0.35
	_rengas.visible = false
	add_child(_rengas)
	_haamu = _uusi_lauta(self, Vector3(0, 0.031 - lauta.y / 2.0, 0), 200)
	for m in _haamu.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).transparency = 0.55
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_haamu.visible = false
	_refresh()
	_say_kind("start")


func _build_hammer() -> void:
	# Kynsivasara (kuten kuvassa): kromattu teräsvarsi, musta kumikahva levennetyllä päällä, pää kauloineen ja
	# pyöreine lyöntipintoineen sekä alas kaartuva, halki menevä naulanvetokynsi. Varsi = +Y, lyöntipinta = +X.
	_hammer = Node3D.new()
	add_child(_hammer)  # pelin kehyksessä: lyöntipinta osuu oikeasti naulan kantaan (_pose_hammer)
	var chrome := StandardMaterial3D.new()
	chrome.albedo_color = Color(0.82, 0.83, 0.85)
	chrome.metallic = 0.55  # tasaiset pinnat heijastaisivat muuten pelkkää sinistä taivasta
	chrome.roughness = 0.32
	var rubber := Color(0.09, 0.09, 0.1)
	var parts: Array = [B.mesh(_hammer, B.cyl(0.0105, 0.0105, 0.17, 12), Vector3(0, 0.245, 0), Color.WHITE)]  # varsi
	B.mesh(_hammer, B.cyl(0.0145, 0.0185, 0.17, 12), Vector3(0, 0.085, 0), rubber)  # kumikahva levenee alas
	B.mesh(_hammer, B.cyl(0.0205, 0.019, 0.016, 12), Vector3(0, 0.0, 0), rubber)  # levennetty pää
	B.mesh(_hammer, B.cyl(0.0175, 0.0175, 0.006, 12), Vector3(0, 0.168, 0), rubber.lightened(0.1))  # kahvan yläreuna
	for k in 6:  # kahvan pistekuvio
		for side in [-1.0, 1.0]:
			B.mesh(_hammer, B.sphere(0.0035, 6), Vector3(side * 0.012, 0.03 + k * 0.022, 0.013), Color(0.03, 0.03, 0.03))
	parts.append(B.mesh(_hammer, B.cyl(0.013, 0.013, 0.008, 12), Vector3(0, 0.322, 0), Color.WHITE))  # kaulus
	parts.append(B.mesh(_hammer, B.boxm(Vector3(0.036, 0.036, 0.028)), Vector3(0.0, 0.343, 0), Color.WHITE))  # pään runko
	parts.append(B.mesh(_hammer, B.cyl(0.013, 0.016, 0.032, 14), Vector3(0.032, 0.343, 0), Color.WHITE, Vector3(0, 0, 90)))  # kaula
	parts.append(B.mesh(_hammer, B.cyl(0.0185, 0.0185, 0.012, 16), Vector3(0.052, 0.343, 0), Color.WHITE, Vector3(0, 0, 90)))  # lyöntipinta
	parts.append(B.mesh(_hammer, B.cyl(0.0155, 0.0155, 0.006, 16), Vector3(0.06, 0.343, 0), Color.WHITE, Vector3(0, 0, 90)))  # viiste
	# Kynsi: tiheä kaari taaksepäin ja alas (palat limittäin), ohenee; loppupää halkeaa V:ksi kahdeksi piikiksi.
	var n := 14
	for k in n:
		var t := (k + 0.5) / n
		var x := -0.018 - 0.078 * t
		var y := 0.354 - 0.03 * t * t
		var slope := rad_to_deg(atan2(-0.06 * t, -0.078))  # käyrän suunta
		var h := 0.026 * (1.0 - 0.6 * t)
		var seg := Vector3(0.011, h, 0.026)
		if t < 0.4:
			parts.append(B.mesh(_hammer, B.boxm(seg), Vector3(x, y, 0), Color.WHITE, Vector3(0, 0, slope + 180.0)))
		else:
			var gap := 0.002 + 0.012 * (t - 0.4)
			for side in [-1.0, 1.0]:
				parts.append(B.mesh(_hammer, B.boxm(Vector3(seg.x, h, 0.013 - gap)), Vector3(x, y, side * (0.0065 + gap / 2.0)), Color.WHITE,
					Vector3(0, 0, slope + 180.0)))
	for m in parts:
		(m as MeshInstance3D).material_override = chrome
	# Sorkkarauta: punainen kuusikulmainen varsi, kaareva kynsipää ja taltta.
	_bar = Node3D.new()
	add_child(_bar)  # pelin kehyksessä: kynsi laudan reunan alla, varsi pelaajaan päin (_pose_bar)
	B.mesh(_bar, B.cyl(0.012, 0.012, 0.5, 6), Vector3(0, 0.22, 0), Color(0.75, 0.12, 0.1))
	B.mesh(_bar, B.cyl(0.011, 0.008, 0.07, 6), Vector3(0.0, 0.49, 0.02), STEEL, Vector3(35, 0, 0))
	B.mesh(_bar, B.cyl(0.010, 0.006, 0.06, 6), Vector3(0.0, 0.52, 0.06), STEEL, Vector3(80, 0, 0))
	for side in [-1.0, 1.0]:
		B.mesh(_bar, B.boxm(Vector3(0.007, 0.004, 0.03)), Vector3(side * 0.005, 0.522, 0.092), STEEL.lightened(0.3))
	B.mesh(_bar, B.boxm(Vector3(0.022, 0.03, 0.006)), Vector3(0, -0.04, 0), STEEL.lightened(0.2))  # taltta
	_bar.visible = false
	_pose_hammer(0.16)
	_pose_bar(0.0)


## Pelaajan oma hahmo (sama asu kuin pelissä): näkyvät kädet ovat hahmon omat. Oikea käsi pitää vasaraa tai sorkkarautaa
## sylinteriotteella, vasen naulaa pinsettiotteella (Ote.pinch) tai sorkkaraudan alapäätä. Hahmon etu on -Z ja pelin +Z,
## joten runko kääntyy puoli kierrosta ja kumartuu silmän alle (_aseta_hahmo). Pää ja jalat kutistetaan piiloon: kamera on pään
## kohdalla ja jalat jäävät katseen taakse.
func _build_hahmo() -> void:
	_hahmo = Looks.make(self, Looks.player())
	_hahmo.play("Idle", 0.0)
	_cam.near = 0.1  # oma kaulus aivan silmän alla jää pois
	_hahmo.refresh_pose()
	_olka0 = (_hahmo.bone_position("upperarm_l") + _hahmo.bone_position("upperarm_r")) / 2.0
	_kasivarsi = _hahmo.bone_position("upperarm_r").distance_to(_hahmo.bone_position("lowerarm_r")) \
		+ _hahmo.bone_position("lowerarm_r").distance_to(_hahmo.bone_position("hand_r"))
	var kahva := {"oblique": 0.4, "sivuava": true}
	_ote_vasara = _ote("_r", Ote.solve(_hahmo, "_r", KAHVA_R, kahva, Ote.fit(_hahmo, "_r", KAHVA_R, kahva)), KAHVA_AT)
	var vino := {"oblique": 0.5, "sivuava": true}
	_ote_rauta_r = _ote("_r", Ote.solve(_hahmo, "_r", RAUTA_R, vino, Ote.fit(_hahmo, "_r", RAUTA_R, vino)), Vector3(0, RAUTA_OTE.x, 0), RAUTA_KIERTO.x)
	_ote_rauta_l = _ote("_l", Ote.solve(_hahmo, "_l", RAUTA_R, vino, Ote.fit(_hahmo, "_l", RAUTA_R, vino)), Vector3(0, RAUTA_OTE.y, 0), RAUTA_KIERTO.y)
	_ote_naula = _ote("_l", Ote.pinch_fit(_hahmo, "_l", NAULA_R, NAULA_PINCH), Vector3.ZERO)
	# Osuman jälkeen peukalon pää turpoaa ja punoittaa hetken.
	_turvotus = Node3D.new()
	_turvotus.visible = false
	B.mesh(_turvotus, B.sphere(0.0125, 14), Vector3.ZERO, Color(0.86, 0.2, 0.15))
	var sk: Skeleton3D = _hahmo.skeleton
	var ba := BoneAttachment3D.new()
	ba.bone_name = "thumb_03_l"
	sk.add_child(ba)
	ba.add_child(_turvotus)
	var s: float = (_hahmo.model.transform * sk.transform).basis.get_scale().x
	var leaf := sk.find_bone("thumb_04_leaf_l")
	_turvotus.scale = Vector3.ONE / s
	_turvotus.position = (sk.get_bone_rest(leaf).origin if leaf >= 0 else sk.get_bone_rest(sk.find_bone("thumb_03_l")).origin * 0.85) * 0.55


## Otteen tiedot: sormien kierrot ja käden luun paikka esineestä katsoen (esineen origosta at-kohdan kautta). kierto (rad):
## käsi kiertyy pyöreän varren ympäri, jotta ranne pysyy nivelrajoissa.
func _ote(lr: String, g: Dictionary, at: Vector3, kierto := 0.0) -> Dictionary:
	if g.is_empty():
		return {}
	var b: Basis = g.obj_basis
	if lr == "_r" and (b.x * float(g.scale)).dot(g.f) < 0.0:
		b = b * Basis(Vector3.UP, PI)  # vasaran lyöntipinta (+X) rystysten suuntaan
	return {"rots": g.rots, "kasi": Transform3D(Basis(Vector3.UP, kierto), Vector3.ZERO) * Transform3D(b, (g.center as Vector3) - b * at).affine_inverse()}


## Käden luu esineen mukaan (esine pelin kehyksessä) ja kyynärpään suunta (pelin kehyksessä kädestä katsoen).
func _kasi_esineeseen(lr: String, ote: Dictionary, esine: Transform3D, kyynar: Vector3) -> void:
	if ote.is_empty():
		return
	var x: Transform3D = _hahmo.transform.affine_inverse() * esine * (ote.kasi as Transform3D)
	_hahmo.set_ik("kasi" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, x.origin, x.origin + _hahmo.transform.basis.inverse() * kyynar)
	_hahmo.set_ik_orient("kasi" + lr, x.basis.orthonormalized(), 1.0)
	if _otteet.get(lr) != ote:
		_otteet[lr] = ote
		_hahmo.set_grip(lr, ote.rots)


## Tyhjä käsi lepoon: IK ja ote pois, jolloin käsivarsi roikkuu kumartuneen rungon vieressä lepoanimaation mukaan (katseen
## ulkopuolella). Pakotettu lepopaikka silmän alla väänsi olkapään ja ranteen yli nivelrajojen.
func _kasi_lepoon(lr: String) -> void:
	if _otteet.has(lr):
		_otteet.erase(lr)
		_hahmo.clear_ik_chain("kasi" + lr)
		_hahmo.clear_grip(lr)


## Runko silmän alle: hartiat hieman silmän taakse, kumarrus kasvaa, kun kasvot ovat lähellä lautaa.
func _aseta_hahmo() -> void:
	var k := clampf(inverse_lerp(perus_y, kumarrus.y, eye.y), 0.0, 1.0)
	var b := Basis(Vector3.UP, _yaw * 0.4) * Basis(Vector3.RIGHT, lerpf(0.35, 1.05, k)) * Basis(Vector3.UP, PI)
	var hartiat := eye + Basis(Vector3.UP, _yaw * 0.4) * Vector3(0, lerpf(-0.2, -0.17, k), lerpf(-0.04, -0.1, k))
	_hahmo.transform = Transform3D(b, hartiat - b * _olka0)
	var sk: Skeleton3D = _hahmo.skeleton
	for luu: String in ["neck_01", "thigh_l", "thigh_r"]:
		var i := sk.find_bone(luu)
		sk.set_bone_pose_scale(i, Vector3.ONE * 0.001)
		if luu == "neck_01":  # kaula rintakehän sisään, ettei kauluksen aukko tule katseen eteen
			sk.set_bone_pose_position(i, sk.get_bone_rest(i).origin * -0.4)


## Runko painuu esinettä kohti, jos käsivarsi ei muuten yletä (sorkkaraudan väännössä paino menee vivun päälle): muuten käsi
## jää irti raudasta, kun kahva laskee. Kaksi kierrosta, koska toisen käden siirto muuttaa myös toisen matkaa.
func _kurkota(esine: Transform3D, otteet: Dictionary) -> void:
	for kierros in 2:
		for lr: String in otteet:
			if (otteet[lr] as Dictionary).is_empty():
				continue
			var olka: Vector3 = _hahmo.transform * _hahmo.bone_position("upperarm" + lr)
			var d: Vector3 = (esine * (otteet[lr].kasi as Transform3D)).origin - olka
			var yli := d.length() - _kasivarsi * 0.95  # ei aivan suoraksi: ojennuksen rajalla ratkaisu jäi millejä vajaaksi
			if yli > 0.0:
				_hahmo.position += d.normalized() * yli


## Kädet esineisiin joka ruutu: oikea vasaraan tai sorkkarautaan, vasen naulaan tai sorkkarautaan. Tyhjä käsi roikkuu
## rungon vieressä katseen ulkopuolella (_kasi_lepoon).
func _kadet() -> void:
	_aseta_hahmo()
	_hahmo.visible = _bar.visible or _hammer.visible or _kasi_pois < 0.99  # tyhjät kädet eivät jää ruudun reunaan
	var ulos := Vector3(-1, 0, 0)  # pelaajan oikea = -X
	if _bar.visible:
		_kurkota(_bar.transform, {"_r": _ote_rauta_r, "_l": _ote_rauta_l})
		_kasi_esineeseen("_r", _ote_rauta_r, _bar.transform, ulos * 0.4 + Vector3(0, 0.05, -0.25))
		_kasi_esineeseen("_l", _ote_rauta_l, _bar.transform, -ulos * 0.4 + Vector3(0, 0.3, -0.1))
		return
	if _hammer.visible:
		_kasi_esineeseen("_r", _ote_vasara, _hammer.transform, ulos * 0.3 + Vector3(0, 0.22, -0.2))
	else:
		_kasi_lepoon("_r")
	if _kasi_pois < 0.99:
		_kasi_esineeseen("_l", _ote_naula, _kasi, -ulos * 0.35 + NAULA_POLE)
		# Irrotessaan käsi häipyy lepoasentoon rungon viereen (ja tullessaan sieltä): kohde pysyy lähellä naulaa, jossa olkapää ja
		# ranne ovat rajoissaan. Suoraan taakse vedetty kohde ajautui olkapään viereen, minne käsi ei taivu.
		_hahmo.set_ik_weight("kasi_l", 1.0 - smoothstep(0.2, 0.99, _kasi_pois))
	else:
		_kasi_lepoon("_l")
	_turvotus.visible = _peukalo_t > 0.0
	_turvotus.get_child(0).scale = Vector3(1.0, 1.35, 1.0) * (0.75 + 0.35 * minf(1.0, _peukalo_t) + 0.06 * sin(_t * 16.0))


## Vasara kohdan _vasara_at yläpuolella. k = 0: lyöntipinta kohteessa, 1 = täysin koholla. Varsi osoittaa pelaajan oikeasta
## kädestä kohteeseen (iskussa vaakasuorassa, lyöntipinta alaspäin), ja nosto kiertää vasaran ranteen ympäri ylös.
func _pose_hammer(k: float) -> void:
	_hammer.transform = _vasara_asento(_vasara_at, k)


func _vasara_asento(at: Vector3, k: float) -> Transform3D:
	var h := Vector3(at.x - (eye.x - 0.3), 0.0, at.z - (eye.z - 0.12)).normalized()  # pelaajan oikea = -X
	var bs := Basis(Vector3.DOWN, h, Vector3.DOWN.cross(h))
	var hit := Transform3D(bs, at - bs * VASARA_KANTA)
	var pivot := hit * Vector3(-0.05, -0.06, 0.0)
	var up := Basis(h.cross(Vector3.UP).normalized(), k * 1.1)
	return Transform3D(up, pivot - up * pivot + Vector3(-0.12, 0.05, 0.02) * k) * hit  # nostettu vasara oikealle pois katseen edestä


## Sorkkarauta kaarevalla kynnellä lahon laudan etureunan alle tähtäimen kohdalta, varsi pelaajaan päin. s painaa vartta
## alas (vipu): kynsi nostaa laudan reunaa.
func _pose_bar(s: float) -> void:
	var a := _aim()
	var p: Vector3 = a[0]
	var i := clampi(a[1], 0, SLOTS - 1)
	var kynsi := Vector3(clampf(p.x, -_reuna(), _reuna()), 0.02 + 0.03 * s, i * jako - lauta.z / 2.0 - 0.005)
	_rauta_at = kynsi if _rauta_at == Vector3.INF or not _bar.visible else _rauta_at.lerp(kynsi, 0.35)
	var taakse := Vector3((eye.x - _rauta_at.x) * 0.5, 0.0, eye.z - 0.1 - _rauta_at.z).normalized()
	var varsi := (taakse * cos(rauta_kulma - 0.4 * s) + Vector3.UP * sin(rauta_kulma - 0.4 * s)).normalized()  # kynnestä kahvaan
	var y := -varsi  # varren +Y osoittaa kynteen
	var z := (-taakse - y * (-taakse).dot(y)).normalized()  # kynsi kaartuu +Z:aan: laudan alle, pelaajasta poispäin
	var b := Basis(y.cross(z), y, z)
	_bar.transform = Transform3D(b, _rauta_at - b * Vector3(0, 0.522, 0.1))


## Puunlastuja ja pölyä iskukohdasta (pelin kehyksessä).
func _chips(at: Vector3, col: Color, n: int) -> void:
	for k in n:
		var m := B.mesh(self, B.boxm(Vector3(randf_range(0.01, 0.03), 0.004, randf_range(0.006, 0.012))), at + Vector3(0, 0.02, 0),
			col.darkened(randf_range(0.0, 0.25)))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_add_debris(m, 0.9)
		var dir := Vector3(randf_range(-1, 1), 0, randf_range(-1, 0.4)).normalized()
		var peak := at + dir * randf_range(0.06, 0.18) + Vector3(0, randf_range(0.08, 0.2), 0)
		var tw := create_tween().set_parallel()
		tw.tween_property(m, "position", peak, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(m, "rotation", Vector3(randf() * 6, randf() * 6, randf() * 6), 0.6)
		tw.chain().tween_property(m, "position", peak + dir * 0.08 - Vector3(0, peak.y - at.y - 0.01, 0), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _tick(delta: float) -> void:
	if drunk > 0.0:
		_yaw += sin(_t * 1.3) * drunk * 0.003
		_pitch += sin(_t * 0.9 + 1.0) * drunk * 0.002
	_hiiri_t += delta
	_kohdista(delta)
	_update_tools(delta)
	if _bar.visible and _bar_t < 0.0:
		_pose_bar(0.0)
	if _bar_t >= 0.0:
		_bar_t += delta
		_pose_bar(sin(clampf(_bar_t / 0.18, 0.0, 1.0) * PI))
		if _bar_t >= 0.18:
			_bar_t = -1.0
	if _nosto >= 0.0:
		_nosto += delta
		if not _nappi():
			_voima = _nosto_voima()
			_nosto = -1.0
			_swing()
	_vasara_tick(delta)
	_kadet()
	_flash.color.a = maxf(0.0, _flash.color.a - delta * 1.2)
	_peukalo_t = maxf(0.0, _peukalo_t - delta)
	_mittari.queue_redraw()
	_idle_t += delta
	if _idle_t > 14.0 and not all_done:
		_idle_t = 0.0
		_say_kind("idle")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.relative.length() > 1.5:
		_hiiri_t = 0.0
		_katse = Vector3.INF  # pelaaja kääntää itse: katse ei enää liu'u
	super._unhandled_input(event)


func _nappi() -> bool:
	return sim_press or Input.is_action_pressed("interact") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


## Noston voima 0–1: täysi NOSTO_S sekunnissa, liian pitkään koholla käsi väsyy.
func _nosto_voima() -> float:
	if _nosto > NOSTO_MAX:
		return maxf(0.55, 1.0 - (_nosto - NOSTO_MAX) * 0.6)
	return clampf(_nosto / NOSTO_S, 0.0, 1.0)


## Katse ja silmä: liuku seuraavaan kohteeseen, magneetti naulaan ja kumartuminen tähdätyn naulan luo. Hiiren liike
## ohittaa aina avun.
func _kohdista(delta: float) -> void:
	var a := _aim()
	var n := _kohde_naula(a)
	var piste := _katsepiste()
	# Silmä: naulan luokse, kun lautaa naulataan, muuten polvillaan perusasentoon. Katse pysyy samassa pisteessä.
	if a[1] >= 0 and n.is_empty() and state[a[1]].s != "valmis":  # sorkkarauta ja uusi lauta: polvillaan laudan edessä
		_silma = Vector3(clampf((a[0] as Vector3).x, -_reuna(), _reuna()) * 0.85, polvi.x, int(a[1]) * jako + polvi.y)
	var goal := _silma
	if not n.is_empty():
		var np := _nail_pos(n[0], n[1])
		goal = np + Vector3(kumarrus.x * signf(np.x), kumarrus.y, kumarrus.z)
	eye = eye.lerp(goal, 1.0 - exp(-delta * 4.5))
	var tahti := 1.0 - exp(-delta * 7.0)
	if _katse != Vector3.INF:
		piste = piste.lerp(_katse, 1.0 - exp(-delta * 5.0))
		if piste.distance_to(_katse) < 0.01:
			_katse = Vector3.INF
	elif not n.is_empty() and _hiiri_t > 0.12:
		var np := _nail_pos(n[0], n[1])
		if piste.distance_to(np) < MAGNEETTI:
			piste = piste.lerp(np, tahti * (1.0 - 0.6 * drunk))
	var s := _aim_to(piste)
	_yaw = clampf(s.x, yaw_center - yaw_limit, yaw_center + yaw_limit)
	_pitch = clampf(s.y, pitch_min, pitch_max)


## Katseen piste laudan pinnalla ilman huojuntaa (yaw, pitch ja silmä).
func _katsepiste() -> Vector3:
	var pitch := minf(_pitch, -0.05)
	var d := Vector3(sin(_yaw) * cos(pitch), sin(pitch), cos(_yaw) * cos(pitch))
	return eye + d * ((0.03 - eye.y) / d.y)


## Tähdätyn uuden laudan lähin kesken oleva naula [lauta, naula] tai [].
func _kohde_naula(a: Array) -> Array:
	var i: int = a[1]
	if i < 0 or state[i].s != "uusi":
		return []
	var best := -1
	var bd := INF
	for k in 2:
		var d: float = (a[0] as Vector3).distance_to(_nail_pos(i, k))
		if state[i].nails[k] < 1.0 and d < bd:
			bd = d
			best = k
	return [i, best] if best >= 0 else []


## Naulan kannan yläpinta (pelin kehyksessä).
func _kanta(i: int, k: int) -> Vector3:
	return _nail_pos(i, k) + Vector3(0, 0.001 + (1.0 - float(state[i].nails[k])) * NAULA_H + 0.004, 0)


## Vasara: seuraa kohdetta kevyesti koholla, nousee napin mukana ja lyö.
func _vasara_tick(delta: float) -> void:
	var a := _aim()
	var n := _kohde_naula(a)
	var at: Vector3 = a[0]
	if not n.is_empty() and _nail_pos(n[0], n[1]).distance_to(a[0]) < NAIL_GLANCE and not state[n[0]].bent[n[1]]:
		at = _kanta(n[0], n[1])
	if _swing_t < 0.0:
		_vasara_at = _vasara_at.lerp(at, 1.0 - exp(-delta * 14.0))
		var k := 0.16
		if _nosto >= 0.0:
			k = 0.16 + 0.84 * clampf(_nosto / NOSTO_S, 0.0, 1.0)
			if _nosto > NOSTO_MAX:
				k += 0.03 * sin(_t * 40.0)
		_pose_hammer(k)
		return
	_swing_t += delta
	var alku := 0.16 + 0.84 * maxf(_voima, 0.25)
	if _swing_t < ISKU_S:
		_vasara_at = _vasara_at.lerp(at, 0.5)
		var t := _swing_t / ISKU_S
		_pose_hammer(alku * (1.0 - t * t))
		return
	if not _osuttu:
		_osuttu = true
		_vasara_at = at
		_isku()
		a = _aim()
		if not n.is_empty() and not state[n[0]].bent[n[1]] and at.distance_to(_nail_pos(n[0], n[1])) < NAULA_H + 0.02:
			_vasara_at = _kanta(n[0], n[1])  # vasara on kiinni upotetussa kannassa
	var u := clampf((_swing_t - ISKU_S - 0.04) / PALUU_S, 0.0, 1.0)
	_pose_hammer(0.16 * smoothstep(0.0, 1.0, u))
	if u >= 1.0:
		_swing_t = -1.0


## Onko silmä jo naulan luona (kumarruttu sen ääreen): vasara ja naulaa pitävä käsi näytetään vasta silloin.
func _naulan_luona(np: Vector3, sade := 0.3) -> bool:
	return Vector2(eye.x - np.x, eye.y).distance_to(Vector2(kumarrus.x * signf(np.x), kumarrus.y)) < sade


## Sorkkarauta lahon laudan kohdalla, muuten vasara. Käsi pitää naulaa, kunnes se pysyy itse; rengas näyttää naulan.
func _update_tools(delta: float) -> void:
	var a := _aim()
	var i: int = a[1]
	var on_laho: bool = i >= 0 and state[i].s == "laho"
	var on_tyhja: bool = i >= 0 and state[i].s == "tyhja"
	if _swing_t < 0.0 and _bar_t < 0.0:
		_bar.visible = on_laho
		# Vasara vain naulan luona: kauempaa käsivarren pää näkyisi irrallisena.
		var kn := _kohde_naula(a)
		_hammer.visible = not kn.is_empty() and _naulan_luona(_nail_pos(kn[0], kn[1]))
	_haamu.visible = on_tyhja
	if on_tyhja:
		_haamu.position.z = i * jako
	var n := _kohde_naula(a)
	var pitaa := false
	_rengas.visible = not n.is_empty()
	if not n.is_empty():
		var np := _nail_pos(n[0], n[1])
		_rengas.position = np + Vector3(0, 0.003, 0)
		var r := 1.0 + 0.1 * sin(_t * 5.0)
		_rengas.scale = Vector3(r, 0.35, r)
		# Käsi tulee naulalle vasta, kun on kumarruttu sen luo (kuten vasara): kauempaa käsivarsi venyisi suoraksi ja ranne vääntyisi.
		pitaa = state[n[0]].nails[n[1]] < PIDOSSA and not state[n[0]].bent[n[1]] and (_kasi_pois < 0.98 or _naulan_luona(np, 0.1))
		if pitaa and (_kasi_pois > 0.98 or _kasi_kohta.distance_to(np) < 0.01):
			_kasi_kohta = np
		elif pitaa:
			pitaa = false  # käsi käy ensin pois edellisen naulan luota
	_kasi_pois = move_toward(_kasi_pois, 0.0 if pitaa and _peukalo_t < 1.4 else 1.0, delta * 4.5)
	var e := smoothstep(0.0, 1.0, _kasi_pois)
	var suunta := Vector3.BACK.rotated(Vector3.UP, NAULA_KULMA)  # ranteesta sormiin
	_kasi = Transform3D(Basis(Vector3.UP.cross(suunta), Vector3.UP, suunta), _kasi_kohta + Vector3(0, NAULA_OTE_Y, 0) - suunta * 0.16 * e + Vector3(0, 0.08 * e, 0))


## Iskun voima kaarena tähdätyn naulan ympärillä: kiinni pideltävä naula haluaa napautuksen (punainen = peukalo vaarassa),
## pystyssä oleva kovan iskun (vihreä lopussa).
func _draw_mittari() -> void:
	if _nosto < 0.0:
		return
	var n := _kohde_naula(_aim())
	var c := _mittari.size / 2.0
	var pidossa := false
	if not n.is_empty():
		c = _cam.unproject_position(to_global(_nail_pos(n[0], n[1]) + Vector3(0, 0.03, 0)))
		pidossa = state[n[0]].nails[n[1]] < PIDOSSA
	var v := _nosto_voima()
	var r := 74.0
	var a0 := PI * 0.75
	var laaja := PI * 1.5
	_mittari.draw_arc(c, r, a0, a0 + laaja, 48, Color(0, 0, 0, 0.55), 13.0, true)
	if pidossa:
		_mittari.draw_arc(c, r, a0, a0 + laaja * KEVYT, 28, Color(0.3, 0.75, 0.3, 0.45), 9.0, true)
		_mittari.draw_arc(c, r, a0 + laaja * KEVYT, a0 + laaja, 28, Color(0.85, 0.2, 0.15, 0.5), 9.0, true)
	else:
		_mittari.draw_arc(c, r, a0 + laaja * 0.8, a0 + laaja, 20, Color(0.3, 0.75, 0.3, 0.5), 9.0, true)
	var col := Color(1.0, 0.85, 0.25)
	if pidossa and v >= KEVYT or _nosto > NOSTO_MAX:
		col = Color(1.0, 0.3, 0.2)
	elif not pidossa and v >= 0.8:
		col = Color(0.45, 0.95, 0.4)
	_mittari.draw_arc(c, r, a0, a0 + laaja * maxf(v, 0.02), 48, col, 6.0, true)


func _gust_comment_ok() -> bool:
	return not all_done


## Tähtäimen kohta kannella (pelin kehys) ja sen kohdalla oleva lauta (-1 = ei mikään).
func _aim() -> Array:
	var p := _ray_plane(0.03)
	var i := roundi(p.z / jako)
	if i < 0 or i >= SLOTS or absf(p.x) > lauta.x / 2.0 + 0.04 or absf(p.z - i * jako) > lauta.z / 2.0 + 0.02:
		return [p, -1]
	return [p, i]


func _nail_pos(i: int, k: int) -> Vector3:
	return Vector3((-1 if k == 0 else 1) * naula_x, 0.03, i * jako)


func _action() -> void:
	if _done or _swing_t >= 0.0 or _bar_t >= 0.0 or _nosto >= 0.0:
		return
	_idle_t = 0.0
	var a := _aim()
	var p: Vector3 = a[0]
	var i: int = a[1]
	var s: String = state[i].s if i >= 0 else ""
	match s:
		"laho":
			var sl: Dictionary = state[i]
			sl.pry += 1
			_shake = 0.35
			_bar_t = 0.0
			_chips(p, vari_laho, 6)
			Sfx.play("rattle_hard", -4.0, 0.8 + 0.1 * sl.pry)
			if sl.pry >= PRY_CLICKS:
				sl.s = "tyhja"
				_fly_plank(i)
				_say_kind("pried")
			elif randf() < 0.5:
				_say_kind("pry")
			_refresh()
		"tyhja":
			state[i].s = "uusi"
			state[i].nails = [0.0, 0.0]
			state[i].bent = [false, false]
			Sfx.play("step_wood", -2.0, 0.8)
			_say_kind("placed")
			_katse = _nail_pos(i, 0 if p.x < 0.0 else 1)  # katse lähemmän naulan luo
			_refresh()
		_:
			var n := _kohde_naula(a)
			if n.is_empty():
				return
			if state[n[0]].bent[n[1]]:
				_alt_action()  # vino naula: sama nappikin vetää sen pois
				return
			_nosto = 0.0  # vasara nousee, kunnes nappi irtoaa (_tick)


func _swing() -> void:
	_swing_t = 0.0
	_osuttu = false
	if _voima > KEVYT:
		Sfx.play("whoosh", -14.0, 0.9 + 0.3 * _voima)


## Vasara osui: naulaan, peukaloon tai lautaan.
func _isku() -> void:
	var a := _aim()
	var n := _kohde_naula(a)
	if n.is_empty() or (a[0] as Vector3).distance_to(_nail_pos(n[0], n[1])) > NAIL_GLANCE:
		Sfx.play("vasara", -6.0)
		if a[1] >= 0:
			_chips(a[0], vari_uusi, 3)
			if randf() < 0.4 and not n.is_empty():
				_say_kind("miss")
		return
	_hammer_hit(n[0], n[1], (a[0] as Vector3).distance_to(_nail_pos(n[0], n[1])))
	_refresh()


func _hammer_hit(i: int, k: int, d: float) -> void:
	var sl: Dictionary = state[i]
	var np := _nail_pos(i, k)
	if sl.nails[k] < PIDOSSA:  # peukalo ja etusormi pitävät naulaa: vain napautus
		if _voima >= KEVYT:
			_peukaloon()
			return
		sl.nails[k] = PIDOSSA
		Sfx.play("vasara_metalli", -10.0)
		_chips(np, vari_uusi, 2)
		_say_kind("set")
		return
	var teho := _voima * (1.0 - 0.45 * drunk)
	if d > NAIL_HIT:
		if _voima > 0.8 and randf() < 0.35:
			sl.bent[k] = true
			Sfx.play("rattle", -4.0, 1.6)
			_say_kind("bent")
			return
		teho *= 0.5
		_say_kind("glance")
	sl.nails[k] = minf(1.0, sl.nails[k] + lerpf(SYVEMMAS.x, SYVEMMAS.y, teho))
	if sl.nails[k] > 0.97:
		sl.nails[k] = 1.0
	Sfx.play("vasara_metalli", lerpf(-8.0, 0.0, _voima), 0.94 + 0.14 * float(sl.nails[k]))  # ääni nousee, kun naula uppoaa
	_shake = 0.06 + 0.16 * _voima
	_chips(np, vari_uusi, 2 + roundi(3.0 * _voima))
	if sl.nails[k] < 1.0:
		if randf() < 0.25 and d <= NAIL_HIT:
			_say_kind("nail")
		return
	if sl.nails[1 - k] < 1.0:
		_say_kind("nail_done")
		_katse = _nail_pos(i, 1 - k)  # katse laudan toisen pään naulaan
		return
	sl.s = "valmis"
	fixed_plank.emit()
	if is_done(state):
		all_done = true
		Sfx.palaute("onnistuminen")
		_say_kind("done")
		return
	_say_kind("plank_done")
	for j in SLOTS:
		if state[j].s != "valmis":
			_katse = Vector3(0, 0.03, j * jako)
			break


## Kova isku, kun peukalo vielä piti naulaa.
func _peukaloon() -> void:
	thumbs += 1
	thumb.emit()
	_shake = 1.2
	_flash.color.a = 0.45
	_peukalo_t = 2.0
	Sfx.play("punch", 0.0, 0.7)
	Sfx.play("grunt", -2.0)
	_show_sub("Sinä: \"%s\"" % CURSES.pick_random())
	get_tree().create_timer(1.6).timeout.connect(func() -> void:
		if not _done:
			_say_kind("thumb"))


func _alt_action() -> void:
	if _done:
		return
	var a := _aim()
	var i: int = a[1]
	if i < 0 or state[i].s != "uusi":
		return
	for k in 2:
		if state[i].bent[k] and (a[0] as Vector3).distance_to(_nail_pos(i, k)) < MAGNEETTI:
			state[i].bent[k] = false
			state[i].nails[k] = 0.0
			Sfx.play("rattle", -4.0, 1.2)
			_say_kind("pull")
			_refresh()
			return


## Lahon laudan kappale lentää sivuun.
func _fly_plank(i: int) -> void:
	var m := Mokki.deck_plank(self, Vector3(0, 0.05, i * jako), vari_laho, 100 + i, lauta)
	_add_debris(m, 1.4)
	var tw := create_tween().set_parallel()
	tw.tween_property(m, "position", Vector3(1.6, 0.9, i * jako + 0.3), 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "rotation", Vector3(0.8, 0.4, 1.6), 0.6)
	tw.chain().tween_property(m, "position", Vector3(2.2, -0.6, i * jako + 0.5), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _show_sub(t: String) -> void:
	_sub.text = t
	_sub_t = 2.5


## Paikkalaudat tilan mukaan (lauteet_game.gd piirtää omansa).
func _piirra_laudat() -> void:
	build_patch(patch, state, patch_z)


## Uusi lauta (haamu tyhjän kohdan päällä).
func _uusi_lauta(parent: Node3D, pos: Vector3, siemen: int) -> Node3D:
	return Mokki.deck_plank(parent, pos, vari_uusi, siemen, lauta)


## Kuinka kaukana laudan keskeltä sivusuunnassa sorkkarauta ja polvistuva pelaaja enintään ovat.
func _reuna() -> float:
	return lauta.x / 2.0 - 0.29


func _refresh() -> void:
	_piirra_laudat()
	var ready := state.filter(func(sl): return sl.s == "valmis").size()
	_count.text = "%s %d / %d%s" % [sanat.laudat, ready, SLOTS, "   · peukalo %d" % thumbs if thumbs > 0 else ""]
	_refresh_task()


func _process(delta: float) -> void:
	super._process(minf(delta, 0.1))  # hidas kone: lyhyt napautus ei saa muuttua kovaksi iskuksi
	if not _done and Engine.get_process_frames() % 6 == 0:
		_refresh_task()


func _refresh_task() -> void:
	if all_done:
		_task.text = "%s %s lopettaa." % [sanat.valmis, Settings.action_key("mount")]
		return
	var a := _aim()
	var i: int = a[1]
	if i < 0:
		_task.text = sanat.tahtaa
		return
	var sl: Dictionary = state[i]
	match sl.s:
		"laho":
			_task.text = "Laho %s: väännä irti (%d / %d)" % [sanat.lauta, sl.pry, PRY_CLICKS]
		"tyhja":
			_task.text = "Tyhjä kohta: aseta uusi %s" % sanat.lauta
		"uusi":
			var valmiit := int(sl.nails[0] >= 1.0) + int(sl.nails[1] >= 1.0)
			var n := _kohde_naula(a)
			var ohje := ""
			if not n.is_empty() and sl.bent[n[1]]:
				ohje = "naula on vinossa: vedä se pois"
			elif not n.is_empty() and sl.nails[n[1]] < PIDOSSA:
				ohje = "napauta naula kevyesti pystyyn"
			else:
				ohje = "pidä pohjassa, vasara ylös ja irti: kova isku"
			_task.text = "Naulat %d / 2 · %s" % [valmiit, ohje]
		_:
			_task.text = "Valmis %s" % sanat.lauta
