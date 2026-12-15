extends CanvasLayer
## Kevyen kranaatinheittimen kertausharjoitus (Kainuun prikaati, Hoikankangas; main.gd _start_kranaatinheitin). Oma 3D-lavastus
## SubViewportissa (CLAUDE.md malli 2, kuten kolmio_kohtaus.gd): heitinasema ampuma-alueella, mäntykangas, avoin rinne 400–900 m
## päässä ja kolme maalia: vihollisryhmä (pahviset kokohahmomaalit, kaatuvat osumasta) maamerkin (romuauto, tynnyrit,
## pressutaulu) edessä. Heitin on 81 KRH 71 -tyyppinen "kevyt heitin" (putki, kaksijalkainen tuki korotus- ja suuntaruuveineen,
## pyöreä vastin, suuntain kollimaattorin ja kahden kuplan kera), takana suuntalaatta (ampumahiihtotaulun kaltainen, viisi
## palloa) ja apukeppi; kranaatit harjoituskranaatteja. Hahmot Looks.make-hahmoja M91-tyylisessä maastopuvussa.
## Kulku: varustus -> roolin valinta (heittimenjohtaja tai suuntaaja) -> pystytys -> kolme maalia (haarukointi, toinen suunta,
## kiireellinen) -> tulos. Tulikomento: TULIKOMENTOJA – ensimmäinen N (panos) – sivu sanoin (kaksikymmentäyksi-kaksi-kolme) – koro sanoin – N KERTAA
## LATAA – HUOMIO, TULTA. Suuntaaja toistaa suunnan ja koron, ammusmies panoksen ja polvillaan oleva lataaja latauksen
## ("Lataan kaksi kertaa nollannella"); NPC:t toistavat joskus väärin (korjaus: sama komento uudelleen). Suuntaaja suuntaa kollimaattorilla: risti ja
## apukeppi yhtä kaukana laatan keskustasta (sight_picture). Jokaisen sarjan (1–3 laukausta) jälkeen cutscene maaliin:
## osumat yksi kerrallaan, kaatuneet hahmot ja suuntauksen tarkkuus.
## Turvallisuusrikkeet (lataus ennen kuin heitin on suunnattu, laukaus ilman kuulosuojaimia, suunta turvakulman ulkopuolelle) keskeyttävät.
## Komentosanat ja piiruluvut ovat pelin omia (docs/pelin-sisalto.md), eivät ammuntataulukoita.
## Akselit: heitin origossa, -Z = maalin suunta ja kaikkien hahmojen etusuunta, +X oikealle. Suunta piiruina (6000 = täysi ympyrä):
## BASE_S = -Z, suurempi = oikealle. Korotus piiruina, kantama pelin omalla kaavalla range_of (panoksen mukaan).
## finished(r): {quit, rike, role, grade, pass, score}.

signal finished(r: Dictionary)

const MG := preload("res://scripts/mg_draw.gd")
const B := preload("res://scripts/build.gd")
const Pose := preload("res://scripts/pose.gd")
const Looks := preload("res://scripts/looks.gd")
const Vehicles := preload("res://scripts/vehicles.gd")
const HintBar := preload("res://scripts/hint_bar.gd")

const MIL := TAU / 6000.0
const BASE_S := 3000.0
const SECTOR := Vector2(2750.0, 3250.0)  # turvakulma (suuntaimen asteikossa punaisella sen ulkopuolella)
const E_MIN := 800.0
const E_MAX := 1400.0
const GROUND_LAYER := 16  # terrain.gd COLLISION_LAYER (Asento.solids tarkistaa maan tällä kerroksella)
const HIT_R := 30.0  # maalialue (m)
## Cutscenen rajaukseen otettavan osuman enimmäisetäisyys maalista (m). Normaali ohi (haarukointi) on 20-80 m, joten
## raja on väljä: osumien pitää näkyä, vaikka ryhmä jää silloin kuvassa pienemmäksi. Vain täysin hakoteille mennyt
## laukaus rajataan pois, ettei ryhmä katoa pisteeksi.
const MAALI_KAUKO := 150.0
const MAX_SHOTS := 8  # kranaatteja maalia kohden ennen kuin "loppu"
const FLIGHT := 3.4  # lentoaika (s, pelin lyhennetty)
## Heitin (paikallinen, ennen suuntaa): kuulanivel vastimen keskellä, putki sen yläpuolella, tuen jalat edessä.
const PIVOT := Vector3(0, 0.075, 0)
const TUBE_L := 1.2
const TUBE_R := 0.05
const COLLAR_AT := 0.76  # kaulus putkea pitkin nivelestä
const HUB := Vector3(0, 0.3, -0.5)  # tuen jalkojen nivel (korotuskoneiston alapää)
const FEET := [Vector3(-0.36, 0.0, -0.68), Vector3(0.36, 0.0, -0.68)]
const CRANK_R := 0.06  # ruuvien käsipyörien säde
## Maalit: suunta ja etäisyys (oikeat), arviot kartalta (havainto johtajalle), aikaraja (s) ja suuntauksen aikaraja.
## p = panos (0–4, NPC-johtajan käsky), teho = tehoammunnan sarjan koko (NPC-johtaja). Maalina vihollisryhmä: pahviset
## kokohahmomaalit (JOKOT, kaatuvat osumasta) ja maaston esine (puupino, tynnyrit, pressutaulu) maamerkkinä.
const TARGETS := [
	{"id": "puupino", "desc": "vihollisryhmä puupinon luona rinteen juurella", "s": 3150.0, "r": 620.0, "est_s": 3130.0, "est_r": 680.0, "par": 150.0, "lay": 30.0, "p": 1, "teho": 3},
	{"id": "tynnyrit", "desc": "vihollisryhmä tynnyrien takana vasemmalla", "s": 2880.0, "r": 480.0, "est_s": 2900.0, "est_r": 440.0, "par": 120.0, "lay": 25.0, "p": 0, "teho": 2},
	{"id": "taulu", "desc": "KIIREELLINEN: vihollisryhmä pressutaulun luona rinteen yläosassa", "s": 3040.0, "r": 760.0, "est_s": 3020.0, "est_r": 820.0, "par": 90.0, "lay": 16.0, "p": 1, "teho": 3},
]
## Panoksen kerroin kantamaan (pelin oma; panos 2 = range_of ennallaan). Lataajan toistossa panos järjestyssanana.
const PANOS_K := [0.7, 1.0, 1.3, 1.6]  # panos 0 ja 1 ovat käytössä; 2 ja 3 menevät varoalueen yli (ammunta keskeytetään)
const PANOS_ORD := ["nollannella", "ykkösellä", "kakkosella", "kolmosella"]
## Vihollisryhmän kokohahmomaalit maalin ympärillä (maalin avaruus: +Z kohti heitintä, +X sivulle) ja kaatosäde (m).
const JOKOT := [Vector3(-6.0, 0, 1.0), Vector3(-3.0, 0, -2.5), Vector3(0.5, 0, 2.0), Vector3(3.5, 0, -1.5), Vector3(6.5, 0, 1.5), Vector3(1.5, 0, -5.0)]
const JOKKO_R := 8.0
## Johtajan komento-osat: id, teksti, luokka. Järjestys alkukomennossa: ORDER. Lataus = sarjan koko (1–3 kranaattia).
const PARTS := [
	["varoitus", "TULIKOMENTOJA!", "varoitus"],
	["ammus", "PANOS", "ammus"],
	["suunta", "SIVUTTAISSUUNTA", "suunta"],
	["korotus", "KORO", "korotus"],
	["kerta", "KERTA LATAA!", "lataus"],
	["kaksi", "KAKSI KERTAA LATAA!", "lataus"],
	["kolme", "KOLME KERTAA LATAA!", "lataus"],
	["tuli", "HUOMIO, TULTA!", "laukaisu"],
]
const ORDER := ["varoitus", "ammus", "suunta", "korotus", "lataus", "laukaisu"]
const ROUNDS_OF := {"kerta": 1, "kaksi": 2, "kolme": 3}
## Suuntalaatta (ampumahiihtotaulun kaltainen levy, viisi mustaa palloa) ja apukeppi heittimen takana (+Z): kollimaattori
## katsoo niitä säkkirenkaan takaoviaukon läpi. Etäisyydet suuntaimesta (m).
const LAATTA_D := 20.0
const KEPPI_D := 10.0  # apukeppi 10 m silmästä
const LAATTA_Y := 1.0  # laatan keskikorkeus maasta (kepin nokassa), pallot ylöspäin
const LAATTA_YAW := PI - 0.03  # suuntaimesta laattaan (kameran rotation.y; PI = +Z)
const SCOPE_FOV := 6.0
## Hahmot: nimi, rooli. Pelaajan rooli korvaa NPC:n samassa paikassa.
const NPC_NAMES := {"johtaja": "Alikersantti Juntunen", "suuntaaja": "Huotari", "lataaja": "Pasanen", "ammusmies": "Korhonen",
	"valvoja": "Vääpeli Kyllönen"}
const M91 := [Color(0.5, 0.55, 0.34), Color(0.33, 0.41, 0.22), Color(0.17, 0.24, 0.13), Color(0.33, 0.25, 0.15), Color(0.07, 0.08, 0.06)]
const OLIVE := Color(0.27, 0.3, 0.19)
const STEEL := Color(0.2, 0.23, 0.18)
const RESERVISTS := {
	"johtaja": {"skin": Color(0.95, 0.78, 0.68), "hair": "Hair_Buzzed", "hair_color": Color(0.35, 0.25, 0.15), "height": 1.82, "belly": 0.35, "beard": false},
	"suuntaaja": {"skin": Color(1.0, 0.86, 0.76), "hair": "Hair_Buzzed", "hair_color": Color(0.8, 0.65, 0.4), "height": 1.76, "belly": 0.5, "beard": false},
	"lataaja": {"skin": Color(0.93, 0.76, 0.66), "hair": "Hair_Buzzed", "hair_color": Color(0.2, 0.15, 0.1), "height": 1.86, "belly": 0.7, "beard": true},
	"ammusmies": {"skin": Color(0.98, 0.82, 0.72), "hair": "Hair_Buzzed", "hair_color": Color(0.55, 0.4, 0.25), "height": 1.72, "belly": 0.2, "beard": false},
	"valvoja": {"skin": Color(0.9, 0.72, 0.62), "hair": "Hair_Buzzed", "hair_color": Color(0.6, 0.6, 0.58), "height": 1.8, "belly": 0.9, "beard": false},
}
## Paikat (heittimen avaruus; -Z = maali) ja asennot. Suuntaaja polvillaan suuntaimen vasemmalla puolella, lataaja putken oikealla
## puolella suun takana (ei koskaan suun edessä), ammusmies takana laatikoiden luona, johtaja takana oikealla kiikari silmillä.
const SPOTS := {
	"suuntaaja": [Vector3(-0.62, 0, -0.24), -PI / 2.0 + 0.15],
	"lataaja": [Vector3(0.6, 0, -0.6), PI / 2.0],  # polvillaan putken oikealla, pää ei putken päällä
	"ammusmies": [Vector3(1.05, 0, 0.75), 0.6],
	"johtaja": [Vector3(-1.5, 0, 1.4), 0.15],
	"valvoja": [Vector3(0.9, 0, 2.2), 0.39],  # takana oikealla säkkirenkaan sisällä, ei latauskameran edessä
	"pelaaja": [Vector3(-1.25, 0, 2.3), 0.98],  # varustuksessa vääpelin edessä (ennen roolia), kasvot vääpeliin
}
const KIIKARI_EYE := Vector3(-1.5, 1.72, 1.0)  # johtajan silmien edestä (kamera ei saa olla kypärän sisällä)
const SIGN_Y := 1.35  # ampuma-alueen kyltin levyn keskikorkeus
## Kamerat, joiden peruskuvassa ampuma-alueen kyltti näkyy kokonaan (_place_sign, testi tarkistaa kulmat).
const SIGN_CAMS := ["wide", "johtaja", "lataus"]
const SIGN_OPTIONAL := ["lataus"]  # lähikuva: kyltti joko kokonaan kuvassa tai kokonaan sen ulkopuolella (testi)

var role := ""  # "johtaja" tai "suuntaaja" (valinnan jälkeen)
var drunk := 0.0  # käden huojunta (main.gd _hand_shake)
var misread_p := 0.3  # NPC-suuntaajan väärän toiston todennäköisyys maalin alkukomennossa (Normaali)
var misload_p := 0.2  # NPC-lataaja toistaa panoksen väärin
var forget_p := 0.12  # NPC-suuntaaja unohtaa kuplan
var force_misread := -1  # testi: 1 = väärä toisto aina, 0 = ei koskaan
var force_misload := -1
var force_forget := -1
var force_q := 0.0  # testi: suuntalaatan ja apukepin näennäinen väli (piirua), 0 = arvotaan
var auto := false  # testi: ei Input-lukua
var alone := false  # /sota (main.gd _sota_start): pelkkä harjoitus ilman pelimaailmaa, lopetus ja loppu aloittavat alusta
var rng := RandomNumberGenerator.new()

var _vp: SubViewport
var _stage: Node3D
var _cam: Camera3D
var _view: Control
var _keys: Control
var _heitin: Node3D  # suunta (yaw) nivelen ympäri
var _parts := {}  # osien solmut (pystytys näyttää vuorotellen)
var _tube: Node3D
var _people := {}  # rooli -> hahmo
var _earmuffs := {}  # rooli -> kuulosuojaimet
var _held: Node3D  # kranaatti lataajan käsissä
var _flying: Array = []  # [solmu, alku, loppu, t, kesto, s, r]
var _props: Array = []  # per maali: {"barrels": [...], "sheet": [...]}
var _debris: Array = []  # [solmu, nopeus, pyöriminen, ikä, kesto, maassa]
var _puffs: Array = []  # [solmu, materiaali, ikä, kesto, kasvu, nopeus, alkukoko, alfa, väri alussa, väri lopussa, vastus, myöhäinen hiipuminen]
var _streaks: Array = []  # kipinäviirut [solmu, materiaali, nopeus, ikä, kesto]
var _flash: OmniLight3D
var _flash_t := 0.0
var _shake := 0.0
var _t := 0.0
var _seq: Array = []  # [aika, Callable]
var _bubbles: Array = []  # [rooli, teksti, aika]
var _note := ""  # kerrontalaatikko
var _note_t := 0.0
var phase := "varustus"
var _line := 0
var _sel := 0  # valikon rivi (rooli / komento)
var _done := false
var _cam_mode := "wide"
var _cam_eye := Vector3.ZERO
var _cam_look := Vector3.ZERO
var _cam_fov := 50.0
var _kiikari_hold := false  # kiikari silmillä (johtaja pitää hyppynäppäintä pohjassa)
var _wear_muffs := false  # pelaajan kuulosuojaimet päässä
var _rike := ""
var _uniform := false  # pelaajan hahmo maastopuvussa
var _sign_root: Node3D
var _sign_plate: Node3D

# Heittimen tila: putken suunta ja korotus, kallistus (sivukupla, piiruvastine) ja korotuskuplan vertailuarvo.
var tube_s := BASE_S
var tube_e := 1100.0
var tilt := 6.0
var sight_e := 1100.0  # suuntaimeen asetettu korotus (korotuskupla keskellä, kun putki on tässä)
var _crank_a := Vector2.ZERO  # käsipyörien kulmat (suunta, korotus)
## Suuntaaja hiirellä: ampuma-arvot pyöritetään suuntaimen nuppeihin (dial_s, dial_e), suuntain suunnataan laattaan ja
## apukeppiin sivukammella (suuntaruuvi) ja korotus tuodaan korokammella (korotusruuvi); kuplat viimeiseksi.
const CRANK_MIL := 60.0  # piirua käsipyörän kierroksella (Shift: kuudesosa)
var dial_s := BASE_S  # suuntaimeen asetettu sivuttaissuunta (piirua)
var dial_e := 1100.0  # suuntaimeen asetettu koro
var manual_dial := false  # testi: dial_s ja dial_e eivät seuraa käskyä automaattisesti (auto-tilassa)

# Maali ja komento.
var target_i := 0
var val_s := BASE_S  # johtajan valikon luvut
var val_e := 1100.0
var ordered_s := BASE_S
var ordered_e := 1100.0
var heard_s := BASE_S  # NPC-suuntaajan toistama (voi olla väärin)
var val_p := 1  # johtajan valikon panos
var ordered_p := 2
var heard_p := 2  # lataajan toistama panos (voi olla väärin); kranaattiin tulee tämä
var _misload := false
# Kollimaattorinäkymä: toinen SubViewport samaan maailmaan, kamera suuntaimen kollimaattorissa kohti laattaa ja keppiä.
var _laatta: Node3D
var _keppi: Node3D
var _scope_eye := Vector3.ZERO
var _q := 15.0  # laatan ja kepin näennäinen kulmaväli (piirua) tässä suuntauksessa
# Vihollisryhmät (maalin indeksi -> pahvihahmot) ja sarjan cutscene.
var _jokot: Array = []  # per maali: [solmu, kaatunut]
var _series: Array = []  # tämän sarjan osumat [paikka, käsketty piste]
var _series_log: Array = []  # kaikki sarjat (testi ja tulos): {target, rounds, fallen, total, cmd_miss, acc}
var _cut_t := 0.0
var _cut_stats := ""
var _acc_now := 100.0  # viimeisimmän suuntauksen tarkkuus (%)
var _cmd: Array = []  # annetut luokat tässä komennossa
var _cmd_new := true  # maalin ensimmäinen (alku)komento
var _vanhat := false  # on jo ammuttu: panos, sivu ja koro ovat voimassa, joten niistä sanotaan vain ne, jotka halutaan
var _misread := false
var _laying := false
var _lay_t := 0.0
var _lay_from := Vector3.ZERO  # s, e, tilt
var _lay_to := Vector3.ZERO
var _valmis := false  # suuntaaja ilmoitti VALMIS
var _fire_wanted := false
var _rounds := 1
var _spread := 1.0  # hajonnan kerroin (kupla tai liian aikainen VALMIS)
var _teho := false
var _hit := false  # maali haarukassa
var _shots := 0
var _tt := 0.0  # aika maalilla
var _order_err := 0
var _bad_shots := 0  # väärällä toistolla ammutut
var _impacts: Array = []  # tämän maalin osumat (paikka)
var _last_obs := ""
## Tähystyksen tulos sarjasta: osuman paikka maalista metreinä ja siitä johdettu korjaus ("oikealle 50 m, lyhennä 60 m").
## Jää ruudulle seuraavan komennon ajaksi, jotta johtaja voi laskea uudet ampuma-arvot.
var _obs_sarja := ""
var _obs_korjaus := ""
var _results: Array = []  # per maali: {shots, time, pts}
var _layings: Array = []  # suuntaajan suuntaukset: pisteet
# Suuntaaja-roolin kuuntelu: NPC-johtajan komento-osat jonossa, toisto E:llä.
var _queue: Array = []  # [luokka, teksti]
var _pending: Array = []  # odottaa toistoa
var _pending_t := 0.0
var _npc_bracket := Vector2.ZERO  # NPC-johtajan haarukka: viimeisin etäisyysvirhe
var _flight_cam_t := -1.0
var _esc_prev := false


func _ready() -> void:
	add_to_group("esc_lopettaa")
	layer = 7
	if rng.seed == 0:
		rng.randomize()
	var svc := SubViewportContainer.new()
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	_vp = SubViewport.new()
	_vp.world_3d = World3D.new()  # oma maailma: pelin aurinko, sumu ja maasto eivät näy lavastuksessa
	_vp.msaa_3d = Viewport.MSAA_2X
	svc.add_child(_vp)
	_stage = Node3D.new()
	_vp.add_child(_stage)
	_view = Control.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_draw_ui)
	add_child(_view)
	_keys = HintBar.new()
	_keys.compact = true
	_keys.centered = true
	add_child(_keys)
	_build_world()
	_build_heitin()
	_build_laatta()
	_build_people()
	_cam = Camera3D.new()
	_cam.far = 2600.0
	_stage.add_child(_cam)
	_cam.current = true
	_place_sign()
	_set_cam("wide")
	_line = 0
	_say("valvoja", INTRO[0])


# --- Rakennus --------------------------------------------------------------------------------------------------

## Ampuma-alue: taivas, sumu, aurinko, maasto (tasainen kangas heitinasemalla, rinne 330 m:stä alkaen), mäntykangas
## (ei ampumasektorissa, jotta johtaja näkee rinteeseen), heitinkuoppa hiekkasäkkeineen, ampuma-alueen kyltti, kuorma-auto
## ja maalit. Maan törmäyslaatta (Asento.solids) heitinaseman alla.
func _build_world() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.36, 0.55, 0.82)
	sm.sky_horizon_color = Color(0.74, 0.8, 0.86)
	sm.ground_horizon_color = Color(0.6, 0.64, 0.6)
	sm.ground_bottom_color = Color(0.25, 0.28, 0.22)
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.78, 0.84)
	env.fog_density = 0.00035
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	_stage.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -35, 0)
	sun.light_energy = 1.15
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	_stage.add_child(sun)
	_build_ground()
	var floor_body := StaticBody3D.new()  # heitinaseman maa (läpimenotarkistus: jalat ja polvet)
	floor_body.collision_layer = GROUND_LAYER
	floor_body.collision_mask = 0
	floor_body.add_child(B.box_shape(Vector3(30, 1, 30), Vector3(0, -0.5, 0)))
	_stage.add_child(floor_body)
	_build_pit()
	_build_forest()
	_build_targets()
	_build_truck(Vector3(-9.0, 0, 9.0), 0.9)
	# Ampuma-alueen kyltti kahden tolpan varassa; paikka ja suunta lasketaan kameroista projisoimalla (_place_sign).
	_sign_root = Node3D.new()
	_stage.add_child(_sign_root)
	_sign_plate = B.sign_plate(_sign_root, "AMPUMA-ALUE\nVAARA!\nPÄÄSY KIELLETTY", Color(0.78, 0.07, 0.06), Color(0.98, 0.97, 0.94),
		0.34, 64, Color(0.97, 0.96, 0.93))
	_sign_plate.position = Vector3(0, SIGN_Y, 0)
	var pw: float = _sign_plate.get_meta("width")
	for sx in [-0.5, 0.5]:
		B.mesh(_sign_root, B.cyl(0.05, 0.05, SIGN_Y + 0.35, 8), Vector3(sx * (pw - 0.15), (SIGN_Y + 0.35) * 0.5, -0.04), Color(0.42, 0.32, 0.2))


static func _h(x: float, z: float) -> float:
	var d := -z
	var rise := clampf((d - 330.0) / 640.0, 0.0, 1.0)
	var near := smoothstep(30.0, 90.0, Vector2(x, z).length())
	return rise * rise * 40.0 + (sin(x * 0.011 + 1.0) * 2.0 * rise + sin(x * 0.07 + z * 0.05) * 0.35) * near


## Kantama (m) korotuksesta (piirua), pelin oma kaava panokselle 2: suurempi korotus = lyhyempi.
static func range_of(e: float, p := 1) -> float:
	return (2200.0 - 1.5 * e) * PANOS_K[clampi(p, 0, 3)]


static func e_for(r: float, p := 1) -> float:
	return (2200.0 - r / PANOS_K[clampi(p, 0, 3)]) / 1.5


## Korotuksen muutos, joka siirtää osumaa dr metriä lähemmäs (panoksella p).
static func de_for(dr: float, p := 1) -> float:
	return dr / (1.5 * PANOS_K[clampi(p, 0, 3)])


# --- Luvut sanoiksi ja suunnan merkintä ------------------------------------------------------------------------
# Sivuttaissuunta kirjoitetaan kahtena lukuna väliviivalla "31-50" (= 3150 piirua: satojen osa 31 ja loppuosa 50) ja
# sanotaan "kolmekymmentäyksi-viisi-nolla" (satojen osa lukuna, loppuosa numero kerrallaan). Väliviiva on osa merkintää:
# "3150" ilman väliviivaa ei kelpaa (parse_suunta). Koro on yksi kokonaisluku ja sanotaan kokonaan ("tuhatviisikymmentä").

const _ONES := ["nolla", "yksi", "kaksi", "kolme", "neljä", "viisi", "kuusi", "seitsemän", "kahdeksan", "yhdeksän"]


## Kokonaisluku 0–9999 suomeksi yhdeksi sanaksi (1050 = "tuhatviisikymmentä", 450 = "neljäsataaviisikymmentä").
static func num_words(n: int) -> String:
	if n == 0:
		return "nolla"
	var out := ""
	var th := n / 1000
	if th > 0:
		out += "tuhat" if th == 1 else _ONES[th] + "tuhatta"
	var h := (n / 100) % 10
	if h > 0:
		out += "sata" if h == 1 else _ONES[h] + "sataa"
	var t := n % 100
	if t >= 20:
		out += _ONES[t / 10] + "kymmentä" + (_ONES[t % 10] if t % 10 > 0 else "")
	elif t >= 11:
		out += _ONES[t - 10] + "toista"
	elif t == 10:
		out += "kymmenen"
	elif t > 0:
		out += _ONES[t]
	return out


## Suunta piiruina -> "31-50" (satojen osa ja kaksinumeroinen loppuosa väliviivalla).
static func suunta_text(s: float) -> String:
	var v := int(roundf(s))
	return "%d-%02d" % [v / 100, v % 100]


## Suunta sanoina: "kolmekymmentäyksi-viisi-nolla" (31-50), "kaksitoista-kaksi-nolla" (12-20).
static func suunta_words(s: float) -> String:
	var v := int(roundf(s))
	var b := v % 100
	return "%s-%s-%s" % [num_words(v / 100), _ONES[b / 10], _ONES[b % 10]]


## "31-50" -> 3150; ilman väliviivaa, väärä loppuosa (ei kaksi numeroa) tai satojen osa yli 59 -> -1 (ei kelpaa).
static func parse_suunta(t: String) -> int:
	var parts := t.strip_edges().split("-")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int() or parts[1].length() != 2 or parts[0].length() > 2:
		return -1
	var a := parts[0].to_int()
	if a < 0 or a > 59:
		return -1
	return a * 100 + parts[1].to_int()


static func koro_words(e: float) -> String:
	return num_words(int(roundf(e)))


static func lataus_words(n: int, p: int) -> String:
	return "Lataan %s %s" % [["kerran", "kaksi kertaa", "kolme kertaa"][clampi(n, 1, 3) - 1], PANOS_ORD[clampi(p, 0, 3)]]


static func _dir(s: float) -> Vector3:
	var a := (s - BASE_S) * MIL
	return Vector3(sin(a), 0, -cos(a))


static func ground_at(s: float, r: float) -> Vector3:
	var p := _dir(s) * r
	p.y = _h(p.x, p.z)
	return p


static func _axis(v: float, n: int, near: float, far: float) -> float:
	var t := float(v) / n
	return signf(t) * (absf(t) * near + pow(absf(t), 3.0) * far)


func _build_ground() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 64
	var xs: Array[float] = []
	var zs: Array[float] = []
	for i in range(-n, n + 1):
		xs.append(_axis(i, n, 130.0, 1300.0))
		zs.append(_axis(i, n, 130.0, 1500.0) if i < 0 else _axis(i, n, 120.0, 400.0))
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	for zi in zs.size() - 1:
		for xi in xs.size() - 1:
			var q := [Vector2(xs[xi], zs[zi]), Vector2(xs[xi + 1], zs[zi]), Vector2(xs[xi + 1], zs[zi + 1]), Vector2(xs[xi], zs[zi + 1])]
			for k in [0, 1, 2, 0, 2, 3]:
				var p: Vector2 = q[k]
				var y := _h(p.x, p.y)
				var nx := _h(p.x + 1.0, p.y) - _h(p.x - 1.0, p.y)
				var nz := _h(p.x, p.y + 1.0) - _h(p.x, p.y - 1.0)
				st.set_normal(Vector3(-nx, 2.0, -nz).normalized())
				var g := noise.get_noise_2d(p.x, p.y) * 0.5 + 0.5
				var heath := clampf((-p.y - 300.0) / 300.0, 0.0, 1.0)
				var col := Color(0.36, 0.44, 0.2).lerp(Color(0.48, 0.47, 0.25), g)
				col = col.lerp(Color(0.42, 0.36, 0.24).lerp(Color(0.3, 0.38, 0.18), g), heath * 0.7)  # kanerva ja varvikko rinteessä
				var dpit := p.length()
				col = col.lerp(Color(0.58, 0.5, 0.36), clampf((6.0 - dpit) / 3.0, 0.0, 1.0))  # tallattu hiekka kuopassa
				st.set_color(col)
				st.add_vertex(Vector3(p.x, y, p.y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.95
	mi.material_override = m
	mi.set_meta("draped", true)  # maasto: Asento.solids tarkistaa maan törmäyslaatalla
	_stage.add_child(mi)


## Heitinkuoppa: matala hiekkapohja ja kaksi kerrosta hiekkasäkkejä renkaana (takana kulkuaukko), ammuslaatikot.
func _build_pit() -> void:
	var sack := B.capsule(0.16, 0.62)
	for layer_i in 2:
		var n := 30
		for i in n:
			var a := TAU * (i + 0.5 * layer_i) / n
			if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.34:
				continue  # aukko takana (+Z)
			var r := 3.1
			var p := Vector3(cos(a) * r, 0.15 + layer_i * 0.27, sin(a) * r)
			var mi := B.mesh(_stage, sack, p, Color(0.62, 0.55, 0.38).darkened(0.08 * (i % 3)))
			mi.rotation = Vector3(0, -a, PI / 2.0)
			mi.scale = Vector3(1.0, 1.0, 0.75)
	# Ammuslaatikot ammusmiehen vieressä (oliivinvihreät puulaatikot, kahvat ja valkoinen merkintä).
	for i in 3:
		var bx := Node3D.new()
		bx.position = Vector3(1.75 + (i % 2) * 0.05, 0.13 + (i / 2) * 0.26, 0.35 + (i % 2) * 0.5)
		bx.rotation.y = 0.1 * i
		_stage.add_child(bx)
		B.mesh(bx, B.boxm(Vector3(0.36, 0.26, 0.46)), Vector3.ZERO, OLIVE)
		B.mesh(bx, B.boxm(Vector3(0.37, 0.03, 0.47)), Vector3(0, 0.12, 0), OLIVE.darkened(0.25))
		B.mesh(bx, B.boxm(Vector3(0.2, 0.06, 0.005)), Vector3(0, 0.02, 0.233), Color(0.9, 0.88, 0.8))
		for sx in [-1.0, 1.0]:
			B.mesh(bx, B.boxm(Vector3(0.012, 0.03, 0.12)), Vector3(sx * 0.186, 0.05, 0), Color(0.15, 0.15, 0.14))


## Mäntykangas: rungot ja latvukset MultiMeshinä (halpa). Ampumasektori (±22°) ja heitinasema jäävät avoimiksi.
func _build_forest() -> void:
	var trunks: Array[Transform3D] = []
	var crowns: Array[Transform3D] = []
	var r := RandomNumberGenerator.new()
	r.seed = 9171
	var tries := 0
	while trunks.size() < 900 and tries < 8000:
		tries += 1
		var a := r.randf() * TAU
		var d := lerpf(14.0, 1100.0, pow(r.randf(), 1.6))
		var p := Vector3(sin(a) * d, 0, -cos(a) * d)
		var ang := absf(wrapf(a, -PI, PI))
		if ang < 0.42 and d > 10.0:
			continue  # ampumasektori ja avoin rinne
		if p.distance_to(Vector3(-9, 0, 9)) < 6.0:
			continue  # kuorma-auto
		if p.z > 0.0 and absf(p.x + p.z * 0.03) < 3.0 and p.z < LAATTA_D + 8.0:
			continue  # kollimaattorin näkölinja suuntalaattaan
		p.y = _h(p.x, p.z)
		var h := r.randf_range(13.0, 19.0)
		trunks.append(Transform3D(Basis().scaled(Vector3(1.0, h, 1.0) * r.randf_range(0.8, 1.1)), p + Vector3(0, h * 0.5, 0)))
		for k in 2:
			var cw := r.randf_range(2.6, 3.6) * (1.0 - 0.25 * k)
			var basis := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(cw, cw * 0.62, cw * r.randf_range(0.8, 1.0)))
			crowns.append(Transform3D(basis, p + Vector3(r.randf_range(-0.6, 0.6), h - 1.2 + k * 1.4, r.randf_range(-0.6, 0.6))))
	var trunk_mesh := B.cyl(0.11, 0.17, 1.0, 7)
	var crown_mesh := B.sphere(1.0, 10)
	for pair in [[trunk_mesh, trunks, Color(0.36, 0.25, 0.18)], [crown_mesh, crowns, Color(0.17, 0.27, 0.13)]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = pair[0]
		var list: Array[Transform3D] = pair[1]
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = B.mat(pair[2])
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_stage.add_child(mmi)


## Maalit rinteessä: vihollisryhmä (kuusi pahvista kokohahmomaalia JOKOT, kaatuvat osumasta kuten ampumaradalla) ja maamerkki
## ryhmän takana: puupino, tynnyriryhmä tai pressutaulu renkaineen kohti asemaa.
func _build_targets() -> void:
	for t: Dictionary in TARGETS:
		var root := Node3D.new()
		root.position = ground_at(t.s, t.r)
		root.rotation.y = atan2(-root.position.x, -root.position.z)  # +Z kohti heitintä (kierto a vie +Z:n suuntaan (sin a, cos a))
		_stage.add_child(root)
		var group: Array = []
		for i in JOKOT.size():
			var off: Vector3 = JOKOT[i]
			var j := _build_jokko(root, i)
			var w := root.to_global(off)
			j.position = off + Vector3(0, _h(w.x, w.z) - root.position.y, 0)
			j.rotation.y = (i % 3 - 1) * 0.12
			group.append([j, false])
		_jokot.append(group)
		var prop := Node3D.new()
		prop.position = Vector3(0, 0, -10.0)  # maamerkki ryhmän takana
		prop.position.y = _h(root.to_global(prop.position).x, root.to_global(prop.position).z) - root.position.y
		root.add_child(prop)
		var parent := root
		var barrels: Array = []
		var sheet: Array = []
		var palat: Array = []  # kaikki särkyvät osat: osuma pirstaloi niistä lähimmät (_hit_props)
		var pyorat: Array = []
		root = prop
		match String(t.id):
			"puupino":  # halkopino: kolme kerrosta pölkkyjä, päädyt vaaleina
				for row in 3:
					for k in (4 - row):
						var x := (k - (3 - row) * 0.5) * 0.46 - 0.0
						# Pölkyn akseli on Z (pituus 3 m), pino levenee X-suuntaan: vierekkäiset pölkyt 0,46 m välein.
						var lg := B.mesh(root, B.cyl(0.21, 0.21, 3.0, 12), Vector3(x, 0.2 + row * 0.38, 0), Color(0.5, 0.35, 0.2).darkened(0.05 * ((k + row) % 3)))
						lg.rotation = Vector3(PI / 2.0, 0, 0)
						palat.append(lg)
						for ez: float in [-1.505, 1.505]:  # vaaleat päädyt kummassakin päässä
							var pd := B.mesh(root, B.cyl(0.18, 0.18, 0.02, 12), Vector3(x, 0.2 + row * 0.38, ez), Color(0.82, 0.68, 0.45))
							pd.rotation = Vector3(PI / 2.0, 0, 0)
							pd.set_meta("isanta", lg)  # pölkyn pääty katoaa pölkyn mukana
				for bp: Vector3 in [Vector3(-1.5, 0, 0.9), Vector3(1.6, 0, 1.1)]:  # bensatynnyrit pinon päissä
					palat.append(_bensatynnyri(root, bp, bp.x > 0.0))
			"tynnyrit":
				var cols := [Color(0.12, 0.3, 0.6), Color(0.62, 0.12, 0.08), Color(0.45, 0.28, 0.14), Color(0.12, 0.3, 0.6), Color(0.8, 0.6, 0.1)]
				var at := [Vector3(-1.0, 0, 0), Vector3(-0.35, 0, 0.3), Vector3(0.3, 0, -0.2), Vector3(1.0, 0, 0.2), Vector3(0.2, 0, 1.0)]
				for i in 5:
					var mi := B.mesh(root, B.cyl(0.3, 0.3, 0.9, 14), at[i] + Vector3(0, 0.45, 0), cols[i])
					B.mesh(mi, B.cyl(0.31, 0.31, 0.04, 14), Vector3(0, 0.2, 0), cols[i].darkened(0.3))  # vannerenkaat
					B.mesh(mi, B.cyl(0.31, 0.31, 0.04, 14), Vector3(0, -0.2, 0), cols[i].darkened(0.3))
					if i == 4:
						mi.rotation = Vector3(PI / 2.0, 0.6, 0)
						mi.position.y = 0.3
					mi.set_meta("bensa", 0.6)  # jäänteitä polttoainetta: pienempi roihu kuin täydessä tynnyrissä
					barrels.append(mi)
					palat.append(mi)
				for bp2: Vector3 in [Vector3(-1.8, 0, 0.8), Vector3(1.7, 0, -0.7)]:  # kaksi täyttä bensatynnyriä
					var bt := _bensatynnyri(root, bp2)
					barrels.append(bt)
					palat.append(bt)
			"taulu":  # pressutaulu: 3 x 3 paloista, revinnät osumista
				for sx in [-1.7, 1.7]:
					B.mesh(root, B.boxm(Vector3(0.14, 2.6, 0.14)), Vector3(sx, 1.3, 0), Color(0.45, 0.33, 0.2))
				for cx in 3:
					for cy2 in 3:
						var pc := B.mesh(root, B.boxm(Vector3(1.2, 0.77, 0.05)), Vector3((cx - 1) * 1.2, 0.74 + cy2 * 0.77, 0), Color(0.92, 0.92, 0.88))
						sheet.append(pc)
						palat.append(pc)
						if cx == 1 and cy2 == 1:  # keskipalaan maalirenkaat
							for k in 3:
								var ring := B.mesh(pc, B.cyl(0.95 - k * 0.32, 0.95 - k * 0.32, 0.02, 24), Vector3(0, 0, 0.03 + k * 0.01),
									Color(0.08, 0.08, 0.08) if k % 2 == 0 else Color(0.92, 0.92, 0.88))
								ring.rotation.x = PI / 2.0
		if String(t.id) == "taulu":
			for bp3: Vector3 in [Vector3(-2.6, 0, 1.0), Vector3(2.4, 0, 1.2)]:  # bensatynnyrit taulun kummallakin puolella
				palat.append(_bensatynnyri(root, bp3))
			# Romutettu siviiliauto taulun viereen (Vehicles.car: sama malli kuin pelin liikenteessä, mutta osat
			# erillisinä, jotta kranaatti pirstaloi sen osumakohdasta). Nokka maalialueelta poispäin, hieman kallellaan.
			var car := Node3D.new()
			# Auto lähellä maalin keskustaa (n. 4,3 m, jottei se jää osumien ulkopuolelle), pituussuunta kohti heitintä jokkojen
			# (3,5 / −1,5) ja (6,5 / 1,5) sekä tynnyrin (2,4 / 1,2) väliin: kylkiin jää väh. 0,3 m.
			car.position = Vector3(3.95, 0, 1.75)
			car.position.y = _h(root.to_global(car.position).x, root.to_global(car.position).z) - root.position.y
			car.rotation = Vector3(0.0, 0.12, 0.05)
			root.add_child(car)
			for w in Vehicles.car(car, Color(0.62, 0.58, 0.46), "OIS-227", false):  # haalistunut beige romu
				pyorat.append(w)
			for c in car.get_children():
				if c is MeshInstance3D and (c as Node3D).get_child_count() == 0:
					palat.append(c)
			# Polttoainetankki takapyörien edessä: sen osuminen sytyttää auton (muualle osunut kranaatti vain
			# pirstaloi peltiä). Tankki on piilossa korin alla, joten se ei näy ehjässä autossa.
			var tankki := B.mesh(car, B.boxm(Vector3(0.9, 0.25, 0.7)), Vector3(0, 0.3, 1.1), Color(0.25, 0.24, 0.22))
			tankki.set_meta("bensa", 1.3)
			palat.append(tankki)
		_props.append({"barrels": barrels, "sheet": sheet, "palat": palat, "pyorat": pyorat})
		root = parent


## Vihollissotilas maalina (ei makaaberi: osuman jälkeen hahmo kaatuu taaksepäin ja "pelästyy"): umpinaisista paloista tehty
## kolmiulotteinen jalkamies, harmaanvihreä asu, nahkavyö, repun ja tuluksen kanssa, kiväärillä rinnan edessä, kypärä ja
## kasvot. Solmun origo maassa; kaatuu taaksepäin (rotation.x < 0). +Z = hahmon etupuoli (kohti heitintä), pituus n. 1,9 m.
func _build_jokko(parent: Node3D, i: int) -> Node3D:
	var j := Node3D.new()
	parent.add_child(j)
	var body := Node3D.new()
	body.scale = Vector3.ONE * 1.1  # hieman oikeaa isompi: näkyy kiikarissa
	j.add_child(body)
	var cloth := Color(0.36, 0.4, 0.3).darkened(0.05 * (i % 3))
	var dark := cloth.darkened(0.25)
	var leather := Color(0.3, 0.2, 0.1)
	var skin := Color(0.85, 0.66, 0.52)
	var steel := Color(0.14, 0.15, 0.13)
	for sx in [-1.0, 1.0]:
		B.mesh(body, B.boxm(Vector3(0.12, 0.12, 0.28)), Vector3(sx * 0.1, 0.06, 0.05), Color(0.06, 0.05, 0.04))  # saappaat
		B.mesh(body, B.cyl(0.062, 0.07, 0.8, 10), Vector3(sx * 0.1, 0.52, 0.0), dark)  # lahkeet
		B.mesh(body, B.sphere(0.07, 10), Vector3(sx * 0.1, 0.9, 0.0), dark)
		B.tube(body, Vector3(sx * 0.235, 1.42, 0.0), Vector3(sx * 0.27, 1.18, 0.1), 0.05, cloth)  # olkavarret
		B.tube(body, Vector3(sx * 0.27, 1.18, 0.1), Vector3(sx * 0.1 if sx < 0.0 else -0.04, 1.28 if sx < 0.0 else 1.42, 0.28), 0.042, cloth)  # kyynärvarret
		B.mesh(body, B.sphere(0.045, 8), Vector3(sx * 0.1 if sx < 0.0 else -0.04, 1.28 if sx < 0.0 else 1.42, 0.29), skin)  # kädet
		B.mesh(body, B.sphere(0.07, 10), Vector3(sx * 0.24, 1.44, 0.0), cloth)  # olkapäät
	B.mesh(body, B.boxm(Vector3(0.4, 0.5, 0.22)), Vector3(0, 1.2, 0), cloth)  # vartalo
	B.mesh(body, B.boxm(Vector3(0.42, 0.07, 0.24)), Vector3(0, 0.95, 0), leather)  # vyö
	B.mesh(body, B.boxm(Vector3(0.06, 0.07, 0.03)), Vector3(0, 0.95, 0.125), Color(0.75, 0.65, 0.3))  # solki
	for sx in [-1.0, 1.0]:  # rintataskut ja ristikkäiset hihnat
		B.mesh(body, B.boxm(Vector3(0.11, 0.1, 0.03)), Vector3(sx * 0.1, 1.28, 0.115), dark)
	B.tube(body, Vector3(-0.17, 1.42, 0.115), Vector3(0.17, 0.98, 0.115), 0.018, leather)
	B.tube(body, Vector3(0.17, 1.42, 0.115), Vector3(-0.17, 0.98, 0.115), 0.018, leather)
	B.mesh(body, B.boxm(Vector3(0.3, 0.4, 0.14)), Vector3(0, 1.22, -0.18), dark)  # reppu
	B.mesh(body, B.cyl(0.07, 0.07, 0.04, 12), Vector3(0.0, 1.0, -0.28), Color(0.28, 0.3, 0.22), Vector3(90, 0, 0))  # tuluskuppi
	B.mesh(body, B.cyl(0.05, 0.05, 0.1, 10), Vector3(0.2, 0.98, -0.1), Color(0.3, 0.32, 0.2))  # kenttäpullo
	B.mesh(body, B.cyl(0.045, 0.05, 0.08, 8), Vector3(0, 1.49, 0.0), skin)  # kaula
	B.mesh(body, B.sphere(0.105, 14), Vector3(0, 1.6, 0.01), skin)  # pää
	B.mesh(body, B.sphere(0.135, 14), Vector3(0, 1.66, 0.0), steel.lerp(cloth, 0.35)).scale = Vector3(1.0, 0.82, 1.08)  # kypärä
	B.mesh(body, B.cyl(0.165, 0.165, 0.016, 18), Vector3(0, 1.63, 0.015), steel.lerp(cloth, 0.35))  # lieri
	B.mesh(body, B.boxm(Vector3(0.05, 0.016, 0.01)), Vector3(-0.035, 1.605, 0.1), Color(0.1, 0.07, 0.05))  # kulmat
	B.mesh(body, B.boxm(Vector3(0.05, 0.016, 0.01)), Vector3(0.035, 1.605, 0.1), Color(0.1, 0.07, 0.05))
	B.tube(body, Vector3(0.12, 1.12, 0.2), Vector3(-0.12, 1.55, 0.34), 0.022, Color(0.4, 0.27, 0.13))  # kiväärin puuosa
	B.tube(body, Vector3(-0.04, 1.4, 0.3), Vector3(-0.16, 1.7, 0.4), 0.014, steel)  # piippu
	for sx in [-0.22, 0.22]:  # maalitelineen tukijalat taakse (hahmo seisoo kaatuvalla alustalla)
		B.tube(body, Vector3(sx, 0.5, -0.1), Vector3(sx, 0.0, -0.45), 0.02, Color(0.42, 0.32, 0.2))
	return j


## Sisu-tyyppinen maastokuorma-auto taustalla: ohjaamo, lavan pressukuomu ja pyörät.
func _build_truck(at: Vector3, yaw: float) -> void:
	var t := Node3D.new()
	t.position = at
	t.rotation.y = yaw
	_stage.add_child(t)
	var green := Color(0.24, 0.29, 0.18)
	B.mesh(t, B.boxm(Vector3(2.4, 0.35, 7.0)), Vector3(0, 0.95, 0), Color(0.12, 0.12, 0.1))
	B.mesh(t, B.boxm(Vector3(2.4, 1.6, 1.9)), Vector3(0, 1.95, -2.4), green)
	B.mesh(t, B.boxm(Vector3(2.2, 0.6, 0.05)), Vector3(0, 2.3, -3.36), Color(0.3, 0.38, 0.45))
	B.mesh(t, B.boxm(Vector3(2.45, 2.0, 4.6)), Vector3(0, 2.15, 1.05), Color(0.3, 0.33, 0.22))
	for z in [-2.4, 0.4, 2.0]:
		for sx in [-1.15, 1.15]:
			var w := B.mesh(t, B.cyl(0.55, 0.55, 0.4, 16), Vector3(sx, 0.55, z), Color(0.07, 0.07, 0.07))
			w.rotation.z = PI / 2.0


## 81 KRH 71 -tyyppinen heitin umpinaisista paloista. Suunta = _heitin.rotation.y (nivelen ympäri), korotus = putken kulma.
## Putken, kauluksen, tuen ja ruuvien paikat lasketaan yhdestä vektorista (_tube_dir) _apply_heitin:ssä.
func _build_heitin() -> void:
	_heitin = Node3D.new()
	_stage.add_child(_heitin)
	# Vastin: pyöreä teräslevy, keskellä kuulakuppi ja jäykisteripat, reuna maan tasossa.
	var base := Node3D.new()
	_heitin.add_child(base)
	B.mesh(base, B.cyl(0.3, 0.32, 0.04, 28), Vector3(0, 0.02, 0), STEEL)
	B.mesh(base, B.cyl(0.25, 0.27, 0.012, 28), Vector3(0, 0.046, 0), STEEL.lightened(0.12))
	for i in 6:
		var rib := B.mesh(base, B.boxm(Vector3(0.03, 0.03, 0.26)), Vector3(0, 0.05, 0), STEEL.darkened(0.15))
		rib.rotation.y = i * PI / 3.0
		rib.position = Vector3(sin(i * PI / 3.0), 0, cos(i * PI / 3.0)) * 0.14 + Vector3(0, 0.05, 0)
	B.mesh(base, B.cyl(0.07, 0.085, 0.05, 16), Vector3(0, 0.06, 0), STEEL.darkened(0.25))
	_parts["vastin"] = base
	# Putki: oma solmu nivelessä, paikallinen +Y putken suuntaan. Peräkappale, sileä putki ja suun vahvike.
	_tube = Node3D.new()
	_tube.position = PIVOT
	_heitin.add_child(_tube)
	B.mesh(_tube, B.sphere(0.06, 14), Vector3.ZERO, STEEL.darkened(0.2))
	B.mesh(_tube, B.cyl(TUBE_R + 0.006, 0.058, 0.13, 18), Vector3(0, 0.07, 0), STEEL.darkened(0.1))
	B.mesh(_tube, B.cyl(TUBE_R, TUBE_R, TUBE_L - 0.12, 20), Vector3(0, 0.12 + (TUBE_L - 0.12) * 0.5, 0), OLIVE.darkened(0.15))
	B.mesh(_tube, B.cyl(TUBE_R + 0.008, TUBE_R + 0.008, 0.06, 20), Vector3(0, TUBE_L - 0.03, 0), OLIVE.darkened(0.3))
	B.mesh(_tube, B.cyl(0.041, 0.041, 0.004, 16), Vector3(0, TUBE_L + 0.001, 0), Color(0.03, 0.03, 0.03))  # suun aukko
	B.mesh(_tube, B.boxm(Vector3(0.16, 0.03, 0.025)), Vector3(0, 0.55, TUBE_R + 0.01), Color(0.9, 0.88, 0.75))  # valkoinen suuntausviiva
	_parts["putki"] = _tube
	# Tuki: kaulus, poikittainen suuntakoneisto, korotuskoneiston putki ja kaksi jalkaa. Rakennetaan _apply_heitin:ssä.
	var tuki := Node3D.new()
	_heitin.add_child(tuki)
	_parts["tuki"] = tuki
	var suuntain := Node3D.new()
	_heitin.add_child(suuntain)
	_parts["suuntain"] = suuntain
	_apply_heitin()


## Suuntalaatta ja apukeppi heittimen takana (+Z, säkkirenkaan kulkuaukon kohdalla): laatta on ampumahiihtotaulun kaltainen
## valkoinen levy, jossa viisi mustaa palloa rivissä (keskimmäinen = laatan keskusta, punainen merkki yllä), apukeppi
## puna-valkoinen seiväs heittimen ja laatan välissä. Kollimaattorin silmä _scope_eye on suuntaimessa (hieman taaempana,
## jotta heittimen osat ja kädet eivät ole kuvassa). Laatan suunta silmästä on LAATTA_YAW (kameran rotation.y).
func _build_laatta() -> void:
	_scope_eye = _heitin.to_global(_heitin.get_meta("suuntain", Vector3.ZERO)) + Vector3(0, 0.03, 0.45)
	var root := Node3D.new()
	_stage.add_child(root)
	_parts["laatta"] = root
	_laatta = Node3D.new()
	root.add_child(_laatta)
	var at := _scope_eye + _yaw_dir(LAATTA_YAW) * LAATTA_D
	_laatta.position = Vector3(at.x, 0, at.z)
	_laatta.rotation.y = LAATTA_YAW  # levyn etupuoli (+Z) kohti heitintä
	var cy := LAATTA_Y
	B.mesh(_laatta, B.boxm(Vector3(1.42, 0.5, 0.04)), Vector3(0, cy, -0.03), Color(0.1, 0.11, 0.1))  # kehys
	B.mesh(_laatta, B.boxm(Vector3(1.32, 0.4, 0.03)), Vector3(0, cy, -0.01), Color(0.95, 0.95, 0.92))
	B.mesh(_laatta, B.boxm(Vector3(1.32, 0.05, 0.032)), Vector3(0, cy + 0.175, -0.008), Color(1.0, 1.0, 0.98))  # vaalea yläreuna
	B.mesh(_laatta, B.boxm(Vector3(1.32, 0.05, 0.032)), Vector3(0, cy - 0.175, -0.008), Color(0.78, 0.78, 0.74))  # tumma alareuna
	for i in 5:
		var x := (i - 2) * 0.25
		var ball := B.mesh(_laatta, B.cyl(0.09, 0.09, 0.012, 24), Vector3(x, cy, 0.01), Color(0.04, 0.04, 0.04))
		ball.rotation.x = PI / 2.0
		var glint := B.mesh(_laatta, B.cyl(0.02, 0.02, 0.004, 10), Vector3(x - 0.035, cy + 0.04, 0.018), Color(0.3, 0.3, 0.3))
		glint.rotation.x = PI / 2.0
	B.mesh(_laatta, B.boxm(Vector3(0.03, 0.1, 0.034)), Vector3(0, cy + 0.27, -0.008), Color(0.85, 0.1, 0.08))  # keskusta-merkki
	B.mesh(_laatta, B.boxm(Vector3(0.03, 0.06, 0.034)), Vector3(0, cy - 0.26, -0.008), Color(0.85, 0.1, 0.08))
	for sx in [-0.6, 0.6]:
		B.mesh(_laatta, B.boxm(Vector3(0.06, cy, 0.06)), Vector3(sx, cy * 0.5 - 0.1, -0.06), Color(0.42, 0.32, 0.2))
	_keppi = Node3D.new()
	root.add_child(_keppi)
	for k in 10:  # puna-valkoinen seiväs 2 m, kärki maassa
		B.mesh(_keppi, B.cyl(0.022, 0.022, 0.2, 10), Vector3(0, 0.1 + k * 0.2, 0), Color(0.86, 0.1, 0.08) if k % 2 == 0 else Color(0.96, 0.95, 0.92))
	B.mesh(_keppi, B.sphere(0.03, 8), Vector3(0, 2.0, 0), Color(0.86, 0.1, 0.08))
	_place_keppi(15.0)


static func _yaw_dir(yaw: float) -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


## Apukeppi niin, että se näkyy kollimaattorista q piirua laatan keskustan vieressä (vastin painuu laukauksissa: väli muuttuu).
func _place_keppi(q: float) -> void:
	_q = q
	var p := _scope_eye + _yaw_dir(LAATTA_YAW - q * MIL) * KEPPI_D
	_keppi.position = Vector3(p.x, 0, p.z)


## Kollimaattorikameran suunta: oikea kuva (risti ja apukeppi yhtä kaukana laatan keskustasta eri puolilla) kun putki on
## käskettyyn suuntaan; putken kääntö kääntää kuvaa saman verran. Kuvan vaakapaikat piiruina rististä (+ = oikealla):
## laatta L = q - e ja apukeppi A = 2q - e, kun e = putken suunta - käsky; ehto risti - L = L - A pätee vain, kun e = 0.
func scope_yaw() -> float:
	var psi_c := LAATTA_YAW + _q * MIL  # 2 * aL - aA
	var ref := dial_s if role == "suuntaaja" else ordered_s  # suuntaaja: suuntaimen oma asteikkoluku
	return psi_c - (tube_s - ref) * MIL


## Kollimaattorin kuva (piirua): risti–laatta, laatta–keppi (näkyvät etäisyydet) ja tarkkuus 0–100 % niiden erosta.
func sight_picture() -> Dictionary:
	var psi := scope_yaw()
	var l := wrapf(psi - LAATTA_YAW, -PI, PI) / MIL
	var kp := Vector2(_keppi.position.x - _scope_eye.x, _keppi.position.z - _scope_eye.z)
	var a := wrapf(psi - atan2(-kp.x, -kp.y), -PI, PI) / MIL
	var c_l := 0.0 - l  # rististä laattaan (merkki: + = laatta vasemmalla)
	var l_a := l - a
	var asym := c_l - l_a
	return {"c_l": c_l, "l_a": l_a, "asym": asym, "acc": clampf(100.0 - 4.0 * absf(asym), 0.0, 100.0), "L": l, "A": a}


func _tube_dir() -> Vector3:
	var th := tube_e * MIL
	return Vector3(0, sin(th), -cos(th))


## Heittimen osat yhdestä suuntavektorista: putki, kaulus, suuntakoneisto (vaaka), korotuskoneisto (kauluksesta jalkojen
## niveleen), jalat ja ruuvien käsipyörät. Suuntain kuplineen suuntakoneiston vasemmassa päässä.
var _built_key := ""


func _apply_heitin() -> void:
	var key := "%.2f/%.2f/%.2f/%.2f/%.2f/%.2f" % [tube_s, tube_e, tilt, sight_e, _crank_a.x, _crank_a.y]
	if key == _built_key:
		return
	_built_key = key
	_heitin.rotation.y = -(tube_s - BASE_S) * MIL
	var d := _tube_dir()
	_tube.basis = Basis(Vector3.RIGHT, atan2(d.z, d.y))  # paikallinen +Y putken suuntaan d
	var tuki: Node3D = _parts["tuki"]
	for c in tuki.get_children():
		c.free()
	var collar := PIVOT + d * COLLAR_AT
	var trav := collar + Vector3(0, -0.075, 0.0)
	# Kaulus ja iskunvaimentimet (kaksi lyhyttä sylinteriä kauluksen alla).
	var cm := B.mesh(tuki, B.cyl(TUBE_R + 0.022, TUBE_R + 0.022, 0.07, 18), collar, STEEL)
	cm.basis = _tube.basis
	for sx in [-0.06, 0.06]:
		B.tube(tuki, collar + Vector3(sx, -0.02, 0), trav + Vector3(sx, 0, 0), 0.016, STEEL.darkened(0.1))
	# Suuntakoneisto: vaakaputki X:n suuntaan, vasemmassa päässä suuntaruuvin käsipyörä (akseli X).
	var tm := B.mesh(tuki, B.cyl(0.024, 0.024, 0.42, 12), trav, STEEL.darkened(0.05))
	tm.rotation.z = PI / 2.0
	var wheel_c := trav + Vector3(-0.25, 0, 0)
	_crank(tuki, wheel_c, _crank_a.x, "suuntaruuvi")
	# Korotuskoneisto: putki suuntakoneistosta jalkojen niveleen, korotusruuvin käsipyörä sen vasemmalla kyljellä.
	B.tube(tuki, trav, HUB, 0.03, OLIVE.darkened(0.25))
	var e_c := HUB.lerp(trav, 0.55) + Vector3(-0.13, 0, 0)
	B.tube(tuki, HUB.lerp(trav, 0.55), e_c, 0.012, STEEL)
	_crank(tuki, e_c, _crank_a.y, "korotusruuvi")
	# Jalat: nivelestä maahan, jalkalevyt ja jalkojen välinen ketju.
	for f: Vector3 in FEET:
		B.tube(tuki, HUB, f + Vector3(0, 0.03, 0), 0.02, OLIVE.darkened(0.2))
		B.mesh(tuki, B.cyl(0.05, 0.05, 0.02, 10), f + Vector3(0, 0.01, 0), STEEL)
	var chain_y := lerpf(HUB.y, 0.03, 0.55)
	B.tube(tuki, FEET[0].lerp(HUB, 0.45) + Vector3(0, 0, 0), FEET[1].lerp(HUB, 0.45), 0.006, Color(0.3, 0.3, 0.3))
	tuki.set_meta("chain_y", chain_y)
	# Suuntain: runko, okulaari taaksepäin, asteikkorumpu ja kaksi kuplaa (korotus Z:n suuntaan, sivu X:n suuntaan).
	var sn: Node3D = _parts["suuntain"]
	for c in sn.get_children():
		c.free()
	var sc := trav + Vector3(-0.17, 0.12, 0.02)
	B.tube(sn, trav + Vector3(-0.17, 0, 0), sc + Vector3(0, -0.05, 0), 0.012, STEEL)
	B.mesh(sn, B.boxm(Vector3(0.08, 0.1, 0.12)), sc, OLIVE.darkened(0.35))
	var ok := B.mesh(sn, B.cyl(0.022, 0.026, 0.1, 12), sc + Vector3(-0.02, 0.025, 0.1), Color(0.08, 0.08, 0.08))
	ok.rotation.x = PI / 2.0
	var drum := B.mesh(sn, B.cyl(0.04, 0.04, 0.035, 18), sc + Vector3(-0.058, -0.01, 0), Color(0.75, 0.72, 0.62))
	drum.rotation.z = PI / 2.0
	_vial(sn, sc + Vector3(0, 0.063, -0.01), Vector3(0, 0, 1), clampf((tube_e - sight_e) / 12.0, -1.0, 1.0))
	_vial(sn, sc + Vector3(0.0, 0.02, -0.075), Vector3(1, 0, 0), clampf(tilt / 8.0, -1.0, 1.0))


## Käsipyörä: kiekko (akseli X), puolat ja kahva kehällä kulmassa a. Kahvan paikka talteen metaan (kädet).
func _crank(parent: Node3D, c: Vector3, a: float, id: String) -> void:
	var w := B.mesh(parent, B.cyl(CRANK_R, CRANK_R, 0.016, 20), c, Color(0.12, 0.12, 0.11))
	w.rotation.z = PI / 2.0
	var hub := B.mesh(parent, B.cyl(0.016, 0.016, 0.03, 10), c + Vector3(-0.012, 0, 0), STEEL.lightened(0.2))
	hub.rotation.z = PI / 2.0
	var k := c + Vector3(-0.03, cos(a) * CRANK_R * 0.75, sin(a) * CRANK_R * 0.75)
	var knob := B.mesh(parent, B.cyl(0.011, 0.011, 0.045, 10), k, Color(0.55, 0.12, 0.08))
	knob.rotation.z = PI / 2.0
	_heitin.set_meta(id, c)  # kiekon keskipiste (heittimen avaruus): kämmen kiekon ulkopintaa vasten


## Kupla: lasiputki, jossa kupla siirtyy arvon (-1..1) mukaan; keskellä vihreä merkki.
func _vial(parent: Node3D, c: Vector3, axis: Vector3, v: float) -> void:
	var g := B.mesh(parent, B.cyl(0.012, 0.012, 0.07, 10), c, Color(0.75, 0.85, 0.55))
	g.basis = Basis(Vector3.RIGHT, PI / 2.0) if axis.z != 0.0 else Basis(Vector3.BACK, PI / 2.0)
	B.mesh(parent, B.sphere(0.009, 8), c + axis * v * 0.028 + Vector3(0, 0.004, 0), Color(0.95, 0.98, 0.9) if absf(v) > 0.15 else Color(0.3, 1.0, 0.35))


## Harjoituskranaatti umpinaisista pyörähdyspaloista (akseli +Y, pyrstö alas): profiilin [säde, korkeus] jokainen väli on oma
## katkaistu kartio (CylinderMesh: umpinainen, läpimenotarkistus mittaa sen tarkasti). Sytytin kärjessä, pisaramainen sininen
## runko, pyrstöputki ja lisäpanosrenkaat; siivekkeet erillisinä levyinä.
const ROUND_PROF := [[0.012, 0.0], [0.014, 0.02], [0.016, 0.16], [0.03, 0.17], [0.03, 0.2], [0.016, 0.205], [0.032, 0.215],
	[0.041, 0.26], [0.0405, 0.31], [0.034, 0.35], [0.022, 0.38], [0.02, 0.385], [0.016, 0.41], [0.005, 0.43]]
const ROUND_COLS := {0: Color(0.3, 0.3, 0.28), 2: Color(0.78, 0.72, 0.5), 5: Color(0.18, 0.36, 0.68), 10: Color(0.75, 0.62, 0.3)}


func _round() -> Node3D:
	var n := Node3D.new()
	var col: Color = ROUND_COLS[0]
	for i in ROUND_PROF.size() - 1:
		if ROUND_COLS.has(i):
			col = ROUND_COLS[i]
		var a: Array = ROUND_PROF[i]
		var b2: Array = ROUND_PROF[i + 1]
		var h: float = b2[1] - a[1]
		B.mesh(n, B.cyl(b2[0], a[0], h, 18), Vector3(0, a[1] + h * 0.5, 0), col.lightened(0.08) if i % 2 == 0 else col)
	for i in 6:  # pyrstösiivekkeet
		var f := B.mesh(n, B.boxm(Vector3(0.004, 0.06, 0.03)), Vector3.ZERO, Color(0.35, 0.35, 0.32))
		f.rotation.y = i * TAU / 6.0
		f.position = Vector3(sin(i * TAU / 6.0), 0, cos(i * TAU / 6.0)) * 0.026 + Vector3(0, 0.04, 0)
	# Valkoinen merkintärengas runkoon (harjoitus).
	var band := B.mesh(n, B.cyl(0.0412, 0.0412, 0.012, 18), Vector3(0, 0.285, 0), Color(0.95, 0.95, 0.92))
	band.set_meta("round_band", true)
	return n


# --- Hahmot ----------------------------------------------------------------------------------------------------

func _look(r: String, uniform := true) -> Dictionary:
	var me := r == role or r == "pelaaja"
	if me and not uniform:
		return Looks.player()  # oma asu ennen varusvarastoa
	var base: Dictionary = RESERVISTS.get(r, RESERVISTS.suuntaaja).duplicate()
	if me:
		base = {"skin": Color(1.0, 0.92, 0.84), "hair": "Hair_Buzzed", "hair_color": Looks.PLAYER_HAIR, "height": 1.8, "belly": 0.75,
			"sag": 1.0, "beard": true}
	base.merge({"model": "male", "shirt": M91[1], "pants": M91[1], "shoes": Color(0.06, 0.05, 0.05), "shoe": "saapas",
		"mpfb_shirt": "long", "mpfb_pants": "long"}, true)
	return base


func _build_people() -> void:
	for r: String in ["suuntaaja", "lataaja", "ammusmies", "johtaja", "valvoja", "pelaaja"]:
		_spawn(r)


func _spawn(r: String) -> void:
	if _people.has(r):
		_people[r].queue_free()
	var mine := r == role or r == "pelaaja"
	var ch: Node3D = Looks.make(_stage, _look(r, _uniform or not mine))
	ch.name = r
	ch.set_meta("rooli", r)
	for lr in ["_l", "_r"]:
		hand_goal.erase(r + lr)
	var sp: Array = SPOTS[r]
	ch.position = sp[0]
	ch.rotation.y = sp[1]
	_people[r] = ch
	if not mine or _uniform:
		_dress(ch, r)
	if r == "lataaja":
		_kneel.call_deferred(ch)
	else:
		ch.play.call_deferred(_idle_anim(r), 0.0)


## Lataaja polvillaan: Fixing_Kneeling pysäytettynä kohtaan, jossa toinen polvi on maassa ja yläkroppa pystyimmillään (pää
## korkeimmalla, ei kumarassa putken päällä); kohta haetaan animaatiosta näytteistämällä (_kneel_t, kerran). Malli nostetaan
## KNEEL_LIFT verran, jotta polvi ja varpaat ovat maan pinnalla eivätkä sen sisällä. Kädet kranaatissa IK:lla.
static var _kneel_t := -1.0
const KNEEL_LIFT := 0.05
const HELD_IN := 0.14  # lataajan pitämän kranaatin pyrstö putken suun sisällä (m): polvillaan oleva lataaja ylettyy runkoon


func _kneel(ch: Node3D) -> void:
	ch.play("Fixing_Kneeling", 0.0, 0.0)
	if _kneel_t < 0.0:
		var best := -INF
		var n := int(ch.anim_length("Fixing_Kneeling") / 0.05)
		for i in n:
			ch.anim.seek(i * 0.05, true)
			var knee := minf(ch.bone_position("calf_l").y, ch.bone_position("calf_r").y)
			var head: float = ch.bone_position("Head").y
			var fwd: float = -ch.bone_position("Head").z  # pään eteneminen lantion edelle (kumara)
			var score := head - fwd * 0.8 - maxf(0.0, knee - 0.08) * 10.0
			if score > best:
				best = score
				_kneel_t = i * 0.05
		print("KRH lataajan polviasento: Fixing_Kneeling %.2f s" % _kneel_t)
	ch.anim.seek(_kneel_t, true)
	ch.position.y = KNEEL_LIFT


func _idle_anim(r: String) -> String:
	match r:
		"suuntaaja", "lataaja", "ammusmies":
			return "Crouch_Idle"
	return "Idle"


## Maastopuku M91-kuvioon (paita ja housut omalla varjostimella), kypärä ja kuulosuojaimet.
func _dress(ch: Node3D, r: String) -> void:
	var m := ShaderMaterial.new()
	m.shader = _camo_shader()
	for nm: String in ["Shirt_long", "Pants_long"]:
		var sk: Skeleton3D = ch.skeleton
		for mi in sk.get_children():
			if mi is MeshInstance3D and String(mi.name).trim_prefix("Human_") == nm:
				(mi as MeshInstance3D).material_override = m
	var helmet := Node3D.new()
	var shell := B.mesh(helmet, B.sphere(0.135, 18), Vector3.ZERO, OLIVE)
	shell.scale = Vector3(1.0, 0.78, 1.1)
	var rim := B.mesh(helmet, B.cyl(0.152, 0.152, 0.012, 22), Vector3(0, -0.035, 0.004), OLIVE.darkened(0.2))
	rim.scale = Vector3(1.0, 1.0, 1.1)
	Looks.attach_head(ch, helmet, Vector3(0, 0.155, 0.0))
	var muffs := Node3D.new()
	for sx in [-1.0, 1.0]:
		var cup := B.mesh(muffs, B.cyl(0.045, 0.045, 0.04, 14), Vector3(sx * 0.093, 0, 0), Color(0.86, 0.78, 0.12))
		cup.rotation.z = PI / 2.0
		var pad := B.mesh(muffs, B.cyl(0.04, 0.04, 0.012, 14), Vector3(sx * 0.071, 0, 0), Color(0.06, 0.06, 0.06))
		pad.rotation.z = PI / 2.0
	Looks.attach_head(ch, muffs, Vector3(0, 0.075, 0.01))
	_earmuffs[r] = muffs
	if r == role or r == "pelaaja":
		muffs.visible = _wear_muffs


static var _camo: Shader


## M91-tyylinen maastokuvio (kurkkusalaatti): vaalea- ja tummanvihreät ja ruskeat läiskät ja pienet mustat täplät,
## arvokohinasta UV-koordinaateissa (kuvio pysyy kankaassa, kun hahmo liikkuu).
static func _camo_shader() -> Shader:
	if _camo != null:
		return _camo
	_camo = Shader.new()
	_camo.code = """
shader_type spatial;
uniform vec3 c0 : source_color = vec3(%s);
uniform vec3 c1 : source_color = vec3(%s);
uniform vec3 c2 : source_color = vec3(%s);
uniform vec3 c3 : source_color = vec3(%s);
uniform vec3 c4 : source_color = vec3(%s);
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return vn(p) * 0.6 + vn(p * 2.3 + 7.1) * 0.3 + vn(p * 5.1 + 3.3) * 0.1; }
void fragment() {
	vec2 p = UV * vec2(26.0, 26.0);
	vec3 c = c0;
	if (fbm(p + 11.0) > 0.52) { c = c1; }
	if (fbm(p * 1.3 + 41.0) > 0.6) { c = c2; }
	if (fbm(p * 1.1 + 77.0) > 0.64) { c = c3; }
	if (vn(p * 4.0 + 5.0) > 0.86) { c = c4; }
	ALBEDO = c * (0.94 + 0.06 * vn(UV * 600.0));
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
}
""" % [_v3(M91[0]), _v3(M91[1]), _v3(M91[2]), _v3(M91[3]), _v3(M91[4])]
	return _camo


static func _v3(c: Color) -> String:
	return "%.3f, %.3f, %.3f" % [c.r, c.g, c.b]


## Kädet joka ruutu: suuntaajan kämmenet käsipyörien ulkopinnalla (kämmen kohti heitintä, sormet kyynärvarren jatkeena),
## lataajan kämmenet kranaatin kyljillä (kyljet hahmon oikealla ja vasemmalla) ja johtajan kämmenet kiikarin kyljillä silmien
## edessä. Tavoitteet talteen (hand_goal: ranteen paikka ja sormien suunta maailmassa) testin rakomittausta varten.
var hand_goal := {}


## Kämmen pintaa vasten: contact = kämmenen keskikohta pinnalla, into = kämmenestä pintaan. Sormet kyynärvarren jatkeena:
## suunta otetaan hahmon nykyisestä kyynärvarresta (kyynärpää -> ranne) pinnan tasoon projisoituna, joten ranne pysyy
## suorana (IK hakee asennon muutamassa ruudussa). fallback = alkuarvaus sormille.
func _hand(ch: Node3D, lr: String, contact: Vector3, into: Vector3, pole_side: float, fallback: Vector3, gap := PALM_GAP) -> void:
	var inv := ch.global_basis.inverse()
	var f := ch.to_global(ch.bone_position("hand" + lr)) - ch.to_global(ch.bone_position("lowerarm" + lr))
	var key := String(ch.get_meta("rooli", ch.name)) + lr
	if f.length() < 0.02 or not hand_goal.has(key):
		f = fallback - into * fallback.dot(into)
	f = f.normalized()
	# Kämmenen normaali kohtisuoraan kyynärvarteen nähden (ranne suora); kämmen kallistuu pinnalla sen verran.
	var n := into - f * into.dot(f)
	into = n.normalized() if n.length() > 0.3 else into
	var wrist := contact - f * PALM_FWD - into * gap
	ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, ch.to_local(wrist),
		ch.bone_position("upperarm" + lr) + Vector3(pole_side * 0.45, -0.45, 0.1))
	ch.set_ik_orient("arm" + lr, Pose.palm_on(inv * f, inv * into, lr == "_l"), 1.0)
	ch.set_open_hand(lr, 1.0)
	hand_goal[key] = [wrist, f]


func _pose_hands() -> void:
	var sj: Node3D = _people.get("suuntaaja")
	if sj != null and sj.skeleton != null:
		var face := _heitin.global_basis * Vector3(-1, 0, 0)  # kiekkojen ulkopinta (heittimestä vasemmalle, suuntaajaa kohti)
		for pair in [["_l", "suuntaruuvi"], ["_r", "korotusruuvi"]]:
			var lr: String = pair[0]
			var c: Vector3 = _heitin.get_meta(pair[1], Vector3.ZERO)
			var cw := _heitin.to_global(c) + face * 0.008  # kiekon pinta
			_hand(sj, lr, cw, -face, 1.0 if lr == "_r" else -1.0, Vector3.UP)
	var lt: Node3D = _people.get("lataaja")
	if lt != null and _held != null and is_instance_valid(_held):
		var axis := _held.global_basis.y.normalized()
		var mid := _held.global_position + axis * 0.27  # rungon paksuin kohta
		var fwd := -lt.global_basis.z  # lataajan eteenpäin
		fwd = (fwd - axis * fwd.dot(axis)).normalized()
		var right := axis.cross(fwd).normalized()
		if right.dot(lt.global_basis.x) < 0.0:
			right = -right
		for lr in ["_r", "_l"]:
			var out: Vector3 = right if lr == "_r" else -right  # kranaatin keskeltä tämän käden puolelle
			_hand(lt, lr, mid + out * 0.041, -out, 1.0 if lr == "_r" else -1.0, fwd, PALM_GAP + 0.027)  # kaareva kylki: sormet eivät uppoa
	var jo: Node3D = _people.get("johtaja")
	if jo != null and jo.has_meta("kiikari"):
		var bino: Node3D = jo.get_meta("kiikari")
		var at: Vector3 = jo.bone_position("Head") + BINO_AT
		bino.position = at
		for lr in ["_r", "_l"]:
			var sd := 1.0 if lr == "_r" else -1.0
			var out := jo.global_basis.x * sd
			_hand(jo, lr, jo.to_global(at) + out * 0.064, -out, sd, Vector3.UP)


## Kämmenen keskikohta ranteen edessä ja kämmenen pinta luun yläpuolella (avoin käsi kosketuksessa).
const PALM_FWD := 0.06
const PALM_GAP := 0.024
const BINO_AT := Vector3(0, 0.045, -0.15)  # kiikarin keskikohta pääluusta (silmien edessä)


func _give_binoculars() -> void:
	var jo: Node3D = _people.get("johtaja")
	if jo == null or jo.has_meta("kiikari"):
		return
	var bino := Node3D.new()
	for sx in [-0.035, 0.035]:
		var tube := B.mesh(bino, B.cyl(0.024, 0.028, 0.12, 12), Vector3(sx, 0, 0), Color(0.1, 0.1, 0.09))
		tube.rotation.x = PI / 2.0
		var lens := B.mesh(bino, B.cyl(0.02, 0.02, 0.004, 12), Vector3(sx, 0, -0.061), Color(0.35, 0.5, 0.55))
		lens.rotation.x = PI / 2.0
	B.mesh(bino, B.boxm(Vector3(0.05, 0.03, 0.05)), Vector3(0, 0.005, 0.01), Color(0.14, 0.14, 0.12))
	jo.add_child(bino)
	jo.set_meta("kiikari", bino)


# --- Kulku ---------------------------------------------------------------------------------------------------

const INTRO := [
	"Tervetuloa kertaukseen! Kertaus on kuin luokkakokous, mutta kypärä päässä.",
	"Varusvarastosta: M91-maastopuku, kypärä ja kuulosuojaimet. Takasin ne tuuaan, ei oo lahja.",
	"Suojaimet päähän ennen ku mikään paukkuu. Ilman niitä ei ammuta, ei edes Kainuussa.",
]


func _process(delta: float) -> void:
	_t += delta
	_shake = maxf(0.0, _shake - delta * 2.2)
	_note_t -= delta
	for i in range(_bubbles.size() - 1, -1, -1):
		_bubbles[i][2] -= delta
		if _bubbles[i][2] <= 0.0:
			_bubbles.remove_at(i)
	var qi := 0
	while qi < _seq.size():
		_seq[qi][0] -= delta
		if _seq[qi][0] <= 0.0:
			var f: Callable = _seq[qi][1]
			_seq.remove_at(qi)
			f.call()
			if _done:
				return
		else:
			qi += 1
	_step_world(delta)
	_step_palot(delta)
	if not auto and not _done:
		_read_input(delta)
	if _done:
		return
	_apply_heitin()
	if not phase in ["ruotu", "loppuruotu"]:  # rivissä kädet ovat sivuilla, ei heittimen ruuveilla
		_pose_hands()
	_update_cam(delta)
	_update_hint()
	_view.queue_redraw()


func _after(t: float, f: Callable) -> void:
	_seq.append([t, f])


## Puhesynteesi: johtajan komento kuuluu suuntaajalle (pelaaja) ääneen, jotta rummun lukemat voi asettaa kuulemansa mukaan.
## Käyttää suomenkielistä järjestelmäääntä, jos sellainen on; muuten komento näkyy vain puhekuplassa.
var _tts_voice := ""
var _tts_checked := false


func _speak(text: String) -> void:
	if auto or role != "suuntaaja" or not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return
	if not _tts_checked:
		_tts_checked = true
		var vs := DisplayServer.tts_get_voices_for_language("fi")
		if not vs.is_empty():
			_tts_voice = vs[0]
	if _tts_voice == "":
		return
	var spoken := text.replace("!", "")
	var rx := RegEx.create_from_string("\\d\\d-\\d\\d")
	for m in rx.search_all(spoken):  # sivu: 23-25 -> sanoina
		spoken = spoken.replace(m.get_string(), suunta_words(float(parse_suunta(m.get_string()))))
	var rn := RegEx.create_from_string("\\d+")
	for m in rn.search_all(spoken):  # muut luvut (koro) sanoina
		spoken = spoken.replace(m.get_string(), num_words(m.get_string().to_int()))
	DisplayServer.tts_speak(spoken.replace("-", " ").to_lower(), _tts_voice, 80, 0.9, 0.9, 0, true)


func _exit_tree() -> void:
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		DisplayServer.tts_stop()


func _say(r: String, text: String, t := 3.2) -> void:
	if r == "johtaja" and role == "suuntaaja" and phase in ["kasky", "suuntaus"]:
		_speak(text)
	for b in _bubbles:
		if b[0] == r:
			_bubbles.erase(b)
			break
	_bubbles.append([r, text, t])
	if _bubbles.size() > 3:
		_bubbles.remove_at(0)
	var ch: Node3D = _people.get(r)
	if ch != null and r in ["johtaja", "valvoja"] and not ch.has_meta("kiikari"):
		ch.play("Idle_Talking", 0.2)


func _narrate(text: String, t := 4.0) -> void:
	_note = text
	_note_t = t


func _read_input(delta: float) -> void:
	var esc := Input.is_key_pressed(KEY_ESCAPE)
	var esc_new := esc and not _esc_prev
	_esc_prev = esc
	if phase == "cutscene":
		if esc_new or Input.is_action_just_pressed("interact"):
			skip_cutscene()
		return
	if phase in ["ruotu", "loppuruotu"]:  # Esc ja E ohittavat ruodun, eivät lopeta harjoitusta
		if esc_new or Input.is_action_just_pressed("interact"):
			advance()
		return
	if esc_new or Input.is_action_just_pressed("mount"):
		_finish(true)
		return
	if Input.is_action_just_pressed("bell"):
		toggle_muffs()
	_kiikari_hold = Input.is_action_pressed("jump") and role == "johtaja" and phase in ["kasky", "havainto"]
	match phase:
		"varustus", "pystytys", "havainto_info", "tulos", "rike":
			if Input.is_action_just_pressed("interact"):
				advance()
		"rooli":
			if Input.is_action_just_pressed("forward") or Input.is_action_just_pressed("back"):
				_sel = 1 - _sel
			if Input.is_action_just_pressed("interact"):
				choose(["johtaja", "suuntaaja"][_sel])
		"kasky":
			if role == "johtaja":
				if Input.is_action_just_pressed("forward"):
					_sel = (_sel + PARTS.size() - 1) % PARTS.size()
				if Input.is_action_just_pressed("back"):
					_sel = (_sel + 1) % PARTS.size()
				var step := 1.0 if Input.is_action_pressed("sprint") else 10.0
				var ax := (1.0 if Input.is_action_just_pressed("right") else 0.0) - (1.0 if Input.is_action_just_pressed("left") else 0.0)
				var hund := (1.0 if Input.is_action_just_pressed("kick") else 0.0) - (1.0 if Input.is_action_just_pressed("punch") else 0.0)
				match PARTS[_sel][0]:
					"ammus":
						val_p = clampi(val_p + int(ax), 0, 3)
					"suunta":  # loppuosa A/D ±10 (Shift ±1), satojen osa J/K ±1; väliviivalla erotetut osat
						val_s = clampf(val_s + ax * step + hund * 100.0, 2500.0, 3500.0)
					"korotus":
						val_e = clampf(val_e + ax * step, E_MIN, E_MAX)
				if Input.is_action_just_pressed("interact"):
					give(PARTS[_sel][0])
			else:
				_turn_dials(delta)  # suuntaaja: rummut käyvät jo käskyn kuuluessa
				if Input.is_action_just_pressed("interact"):
					repeat()
		"suuntaus":
			if role == "suuntaaja":
				if _lay_step < 1:
					_turn_dials(delta)
				else:
					var fine := 0.18 if Input.is_action_pressed("sprint") else 1.0
					var tr := Input.get_axis("left", "right") * 34.0 * fine * delta if _lay_step == 1 else 0.0
					var el := Input.get_axis("back", "forward") * 30.0 * fine * delta if _lay_step == 2 else 0.0
					var cl := ((1.0 if Input.is_action_pressed("kick") else 0.0) - (1.0 if Input.is_action_pressed("punch") else 0.0)) * 7.0 * fine * delta
					if _lay_step == 2:
						cl += Input.get_axis("left", "right") * 6.0 * fine * delta  # kuplavaiheessa ←→ tasaa sivukuplan
					turn_screws(tr, el, cl)
				if Input.is_action_just_pressed("interact"):
					lay_confirm()


## Suuntaimen asteikko: satojen osa (esim. 31) ja loppuosa (00–99) ovat omat nuppinsa; loppuosan ylitys ei vaihda satoja.
func _set_dial_s(v: float) -> void:
	var hundreds := floorf(clampf(v, 2500.0, 3499.0) / 100.0)
	var tail := fposmod(v, 100.0)
	dial_s = clampf(hundreds * 100.0 + tail, 2500.0, 3499.0)


func _unhandled_key_input(ev: InputEvent) -> void:
	if auto or _done or not (ev is InputEventKey) or not ev.pressed:
		return
	var k: int = (ev as InputEventKey).keycode
	if (ev as InputEventKey).echo:
		return
	if k >= KEY_0 and k <= KEY_9:
		var n := 9 if k == KEY_0 else k - KEY_1
		if phase == "rooli" and n < 2:
			_sel = n
			choose(["johtaja", "suuntaaja"][n])
		elif phase == "kasky" and role == "johtaja" and n < PARTS.size():
			_sel = n
			give(PARTS[n][0])


## E varustuksessa, pystytyksessä, havainnossa ja lopussa.
func advance() -> void:
	match phase:
		"varustus":
			_line += 1
			if _line == 1:
				_uniform = true
				_spawn_player_uniform()
				Sfx.play("cloth", -2.0)
			if _line < INTRO.size():
				_say("valvoja", INTRO[_line], 6.0)
			else:
				phase = "rooli"
				_sel = 0
				_set_cam("wide")
				_narrate("Valitse rooli: heittimenjohtaja antaa tulikomennot ja katsoo osumat kiikarilla, suuntaaja vääntää heittimen ruuveilla oikeaan suuntaan ja kulmaan.", 99.0)
		"pystytys":
			if _parts_shown >= 5:
				tilt = 0.0
				Sfx.play("rattle", -8.0, 1.4)
				_start_target()
		"havainto_info":
			_begin_command()
		"ruotu":
			_end_ruotu()
		"loppuruotu":
			_ruotu_id += 1  # keskeytä jäljellä olevat repliikit
			_show_result()
		"tulos", "rike":
			_finish(false)


func toggle_muffs() -> void:
	_wear_muffs = not _wear_muffs
	for r in [role, "pelaaja"]:
		if _earmuffs.has(r) and is_instance_valid(_earmuffs[r]):
			_earmuffs[r].visible = _wear_muffs
	Sfx.play("cloth", -6.0, 1.2)


## Varusvarasto: pelaajan hahmo vaihtuu omasta asusta maastopukuun (kypärä, suojaimet kädessä kunnes Q).
func _spawn_player_uniform() -> void:
	_spawn("pelaaja" if role == "" else role)


var _parts_shown := 0


func choose(r: String) -> void:
	if phase != "rooli":
		return
	role = r
	_sel = 0
	if _people.has("pelaaja"):
		_people["pelaaja"].queue_free()  # pelaaja siirtyy roolinsa paikalle
		_people.erase("pelaaja")
		_earmuffs.erase("pelaaja")
	_note_t = 0.0
	_spawn(r)  # pelaajan hahmo maastopuvussa NPC:n paikalle
	_give_binoculars()
	phase = "pystytys"
	_parts_shown = 0
	for k in ["vastin", "putki", "tuki", "suuntain", "laatta"]:
		(_parts[k] as Node3D).visible = false
	for idx in 5:
		_after(0.5 + idx * 0.7, func() -> void:
			var key: String = ["vastin", "putki", "tuki", "suuntain", "laatta"][idx]
			(_parts[key] as Node3D).visible = true
			_parts_shown = idx + 1
			Sfx.play("rattle", -6.0, 0.9 + idx * 0.1)
			if idx == 4:
				_narrate("Heitin pystyssä: vastin maahan, putki ja tuki kiinni, suuntain kollimaattoreineen paikalleen, suuntalaatta ja apukeppi taakse. Tasaa kuplat.", 99.0))
	_say("valvoja", "Heitin pystyyn, pojat. %s: %s." % [_role_name(r), "sää johdat, muut tottelee" if r == "johtaja" else "sää suuntaat, älä nuku"], 4.0)
	_set_cam("wide")


func _role_name(r: String) -> String:
	return "Heittimenjohtaja" if r == "johtaja" else "Suuntaaja"


func _start_target() -> void:
	var t: Dictionary = TARGETS[target_i]
	phase = "havainto_info"
	_obs_sarja = ""
	_obs_korjaus = ""
	_impacts.clear()
	_shots = 0
	_tt = 0.0
	_order_err = 0
	_bad_shots = 0
	_hit = false
	_teho = false
	_cmd_new = true
	_npc_bracket = Vector2.ZERO
	val_s = t.est_s
	val_p = t.p
	val_e = roundf(e_for(t.est_r, val_p) / 10.0) * 10.0
	_misload = false
	_misread = false
	_narrate("Maali %d/3: %s. Kartalta suunta n. %s, etäisyys n. %d m (panos %d riittää)." % [target_i + 1, t.desc, suunta_text(t.est_s), int(t.est_r), int(t.p)], 99.0)
	_set_cam("wide")
	if role == "suuntaaja":
		_say("johtaja", "Maali näkyy. Kohta tulee komento, ole valmiina.", 3.0)


func _begin_command() -> void:
	phase = "kasky"
	_note_t = 0.0
	_cmd.clear()
	_valmis = false
	_fire_wanted = false
	# Vastin painuu laukauksissa: apukeppi ja laatta näkyvät kollimaattorista eri välein joka suuntauksessa.
	var q := force_q if force_q != 0.0 else rng.randf_range(12.0, 24.0) * (1.0 if rng.randf() < 0.5 else -1.0)
	_place_keppi(q)
	_set_cam("johtaja" if role == "johtaja" else "suuntaaja")
	if role == "suuntaaja":
		_npc_command()


# --- Johtaja: komennot ------------------------------------------------------------------------------------------

func _cat(id: String) -> String:
	for p in PARTS:
		if p[0] == id:
			return p[2]
	return ""


## Ensimmäinen komento (ei vielä ammuttu): kaikki osat ORDER-järjestyksessä. Kun on ammuttu, arvot ovat voimassa:
## TULIKOMENTOJA aina ensin, sitten panos, sivu ja koro kukin valinnaisena (järjestyksessä; saa sanoa, vaikka arvo ei muutu),
## lataus ja laukaisu. Pelkkä TULIKOMENTOJA – N KERTAA LATAA – HUOMIO, TULTA ampuu vanhoilla arvoilla.
func _expected() -> Array:
	if not _vanhat:
		return [ORDER[_cmd.size()]] if _cmd.size() < ORDER.size() else []
	if not _cmd.has("varoitus"):
		return ["varoitus"]
	if _cmd.has("lataus"):
		return ["laukaisu"] if not _cmd.has("laukaisu") else []
	var last := 0
	for c: String in _cmd:
		last = maxi(last, ORDER.find(c))
	var out: Array = []
	for i in range(last + 1, ORDER.find("lataus") + 1):
		out.append(ORDER[i])
	return out


## Suunta- ja korotusrepliikki: sanat ja suluissa merkintä (suunta aina väliviivalla).
static func suunta_line(s: float) -> String:
	return suunta_text(s)  # tekstinä pelkkä luku (23-25); ääneen (_speak) sanoina


## Johtajan toinen komento: vain panoksen järjestysluku ("nollas panos", "ensimmäinen panos"). 2 ja 3 ovat liian suuria.
static func panos_cmd(p: int) -> String:
	return ["Nollas panos", "Ensimmäinen panos", "Toinen panos", "Kolmas panos"][clampi(p, 0, 3)]


static func koro_line(e: float) -> String:
	return koro_words(e)


## Johtajan komennon osa (valikko tai testi). Väärä järjestys = "Häh?" eikä laukausta. Lataus ennen panosta: lataaja kysyy
## panosta; lataus panoksen jälkeen mutta ennen suuntaa ja koroa (heitin suuntaamatta) on turvallisuusrike.
func give(id: String) -> void:
	if role != "johtaja" or _done:
		return
	var cat := _cat(id)
	if phase != "kasky":
		_say("suuntaaja", "Ootappa, ollaan vielä kesken.", 2.0)
		return
	if cat == "lataus" and not _vanhat and not _cmd.has("ammus"):
		_say("johtaja", _part_text(id), 2.4)
		_order_err += 1
		_tt += 4.0
		_after(0.7, func() -> void: _say("lataaja", "Millä panoksella? Panosta ei oo käsketty.", 3.0))
		return
	if cat == "lataus" and not _vanhat and not (_cmd.has("suunta") and _cmd.has("korotus")):
		_say("johtaja", _part_text(id), 2.4)
		_after(0.6, func() -> void: _rikos("Lataus ennen kuin heitin on suunnattu"))
		return
	_say("johtaja", _part_text(id), 2.4)
	# Korjaus samalla rakenteella: väärin kuultu suunta tai lataus korjataan antamalla se komento uudelleen.
	if cat == "suunta" and _misread and _cmd.has("suunta") and absf(val_s - ordered_s) < 0.5:
		_misread = false
		heard_s = ordered_s
		_after(0.7, func() -> void: _say("suuntaaja", "Korjaan: " + suunta_line(heard_s) + ".", 3.2))
		if _laying or _valmis:
			_start_lay(0.4)
		return
	if cat == "lataus" and _misload and _cmd.has("lataus") and ROUNDS_OF[id] == _rounds:
		_misload = false
		heard_p = ordered_p
		_after(1.2, func() -> void: _say("lataaja", "Korjaan: %s!" % lataus_words(_rounds, heard_p).to_lower(), 3.0))
		return
	if not (cat in _expected()):
		_order_err += 1
		_tt += 4.0
		var want: Array = _expected()
		var who := "lataaja" if cat == "lataus" else "suuntaaja"
		_after(0.7, func() -> void: _say(who, "Häh? Ei se mee noin. %s" % (("Ensin " + _cat_name(want[0]) + ".") if not want.is_empty() else ""), 3.0))
		return
	_cmd.append(cat)
	match cat:
		"varoitus":
			_after(0.7, func() -> void: _say("suuntaaja", "Tulikomentoja!", 2.2))
		"ammus":
			if val_p > 1:  # toinen tai kolmas panos: kranaatti menee varoalueen yli
				_after(0.9, func() -> void: _rikos("Ammunta keskeytetty: %s menee varoalueen yli" % panos_cmd(val_p).to_lower()))
				return
			ordered_p = val_p
			heard_p = ordered_p
			_after(0.7, func() -> void: _say("ammusmies", panos_cmd(ordered_p) + "!", 2.2))
			_people.ammusmies.play("Interact", 0.2)
		"suunta":
			if val_s < SECTOR.x or val_s > SECTOR.y:
				_after(0.5, func() -> void: _rikos("Suunta turvakulman ulkopuolella (%s)" % suunta_text(val_s)))
				return
			ordered_s = val_s
			heard_s = ordered_s
			_misread = false
			if _cmd_new and _misread_roll():
				heard_s = _swap(ordered_s)
				_misread = heard_s != ordered_s
			_after(0.7, func() -> void: _say("suuntaaja", suunta_line(heard_s) + "!", 3.4))
			if not _cmd_new:
				_start_lay(1.0)
		"korotus":
			ordered_e = val_e
			sight_e = ordered_e
			_after(0.7, func() -> void: _say("suuntaaja", koro_line(ordered_e) + "!", 3.2))
			_start_lay(1.0)
		"lataus":
			_rounds = ROUNDS_OF[id]
			_teho = _hit
			heard_p = ordered_p
			_misload = false
			if _misload_roll():
				heard_p = 1 - ordered_p
				_misload = true
			_after(0.8, func() -> void: _say("lataaja", lataus_words(_rounds, heard_p) + "!", 3.4))
			if not _laying and not _valmis:  # ei uutta sivua eikä koroa: suuntaaja tarkistaa vanhat arvot ja kuplat
				_start_lay(1.0)
		"laukaisu":
			_fire_wanted = true
			_after(0.4, _try_fire)


func _cat_name(c: String) -> String:
	return {"varoitus": "varoitus", "ammus": "ammus ja panos", "suunta": "sivuttaissuunta", "korotus": "koro", "lataus": "lataus (kerta lataa)",
		"laukaisu": "TULTA"}.get(c, c)


func _part_text(id: String) -> String:
	match id:
		"ammus":
			return panos_cmd(val_p) + "!"
		"suunta":
			return suunta_line(val_s) + "!"
		"korotus":
			return koro_line(val_e) + "!"
	for p in PARTS:
		if p[0] == id:
			return p[1]
	return id


func _misread_roll() -> bool:
	if force_misread >= 0:
		return force_misread == 1
	return rng.randf() < misread_p


func _misload_roll() -> bool:
	if not _cmd_new:
		return false  # väärä panos vain maalin alkukomennossa (kuten suunnan väärä toisto)
	if force_misload >= 0:
		return force_misload == 1
	return _cmd_new and rng.randf() < misload_p


## Väärä toisto: loppuosan numerot väärin päin (31-50 -> 31-05); jos ne ovat samat, kymmenet heittävät.
func _swap(v: float) -> float:
	var s := "%04d" % int(v)
	var w := s[0] + s[1] + s[3] + s[2]
	if w == s:
		w = s[0] + s[1] + str((int(s[2]) + 3) % 10) + s[3]
	return float(w.to_int())


## NPC-suuntaaja suuntaa (johtaja-rooli): putki kohti toistettua suuntaa ja käskettyä korotusta, kuplat keskelle (joskus
## unohtuu). Valmiina "VALMIS!", ja laukaus lähtee, kun TULI on annettu.
func _start_lay(delay: float) -> void:
	_laying = false
	_valmis = false
	_after(delay, func() -> void:
		_laying = true
		_lay_t = 0.0
		_lay_from = Vector3(tube_s, tube_e, tilt)
		var forget := (force_forget == 1) or (force_forget < 0 and rng.randf() < forget_p)
		_lay_to = Vector3(heard_s, ordered_e, (5.0 if rng.randf() < 0.5 else -5.0) if forget else 0.0)
		_spread = 3.0 if forget else 1.0)


func _step_world(delta: float) -> void:
	if role == "suuntaaja":
		if auto and not manual_dial:
			dial_s = ordered_s
			dial_e = ordered_e
		sight_e = dial_e  # korotuskupla on keskellä, kun putki on suuntaimeen asetetulla korolla
		if phase == "suuntaus" and auto:
			tilt *= exp(-2.0 * delta)  # heitin asettuu itsekseen (puoliintuu alle 0,4 s): kuplista ei tehdä numeroa
	if phase in ["kasky", "suuntaus", "ammunta", "havainto"]:
		_tt += delta
	if _laying and role == "johtaja":
		_lay_t += delta
		var k := clampf(_lay_t / 3.0, 0.0, 1.0)
		var e := k * k * (3.0 - 2.0 * k)
		var prev := Vector2(tube_s, tube_e)
		tube_s = lerpf(_lay_from.x, _lay_to.x, e)
		tube_e = lerpf(_lay_from.y, _lay_to.y, e)
		tilt = lerpf(_lay_from.z, _lay_to.z, e)
		_crank_a += Vector2(tube_s - prev.x, tube_e - prev.y) * (TAU / CRANK_MIL)
		if k >= 1.0:
			_laying = false
			_valmis = true
			_say("suuntaaja", "VALMIS!", 2.0)
			if _fire_wanted:
				_after(0.5, _try_fire)
	if role == "suuntaaja" and not _pending.is_empty():
		_pending_t += delta
		if _pending_t > 4.5:
			_pending_t = 0.0
			_tt += 2.0
			_lay_pen += 5.0
			_say("johtaja", "Kuuluuko siellä? Toista: %s" % _pending[1], 3.0)
	if role == "suuntaaja" and phase == "suuntaus":
		_lay_clock += delta
		if drunk > 0.0:
			turn_screws(sin(_t * 1.7) * drunk * 2.0 * delta, cos(_t * 1.3) * drunk * 1.5 * delta, 0.0)
		var lim: float = TARGETS[target_i].lay
		if _lay_clock > lim and not _nagged:
			_nagged = true
			_say("johtaja", "Joko? Ei se kranaatti siitä parane, että sitä katellaan.", 3.0)
	# Lentävät kranaatit ja savut.
	for i in range(_flying.size() - 1, -1, -1):
		var fl: Array = _flying[i]
		fl[3] += delta
		var k := clampf(fl[3] / fl[4], 0.0, 1.0)
		var a: Vector3 = fl[1]
		var b: Vector3 = fl[2]
		var apex := a.distance_to(b) * 0.32
		var p := a.lerp(b, k) + Vector3.UP * apex * 4.0 * k * (1.0 - k)
		var n: Node3D = fl[0]
		var nxt := a.lerp(b, minf(1.0, k + 0.01)) + Vector3.UP * apex * 4.0 * minf(1.0, k + 0.01) * (1.0 - minf(1.0, k + 0.01))
		n.global_position = p
		if nxt.distance_to(p) > 0.001:
			var fd := (nxt - p).normalized()  # kärki (+Y) lentosuuntaan
			n.global_basis = Basis(_perp(fd), fd, _perp(fd).cross(fd)).orthonormalized()
		if k >= 1.0:
			n.queue_free()
			_flying.remove_at(i)
			_impact(b)
	_step_debris(delta)
	for i in range(_puffs.size() - 1, -1, -1):
		var pf: Array = _puffs[i]
		pf[2] += delta
		var k: float = pf[2] / pf[3]
		var n: Node3D = pf[0]
		if k >= 1.0:
			n.queue_free()
			_puffs.remove_at(i)
			continue
		n.scale = Vector3.ONE * (pf[6] + pf[4] * sqrt(k))
		if float(pf[10]) > 0.0:
			pf[5] = (pf[5] as Vector3) * exp(-float(pf[10]) * delta)
		n.position += pf[5] * delta
		var a: float = (1.0 - k * k * k) if pf[11] else (1.0 - k) * (1.0 - k)
		var c: Color = (pf[8] as Color).lerp(pf[9], clampf(k * 1.4, 0.0, 1.0))
		(pf[1] as StandardMaterial3D).albedo_color = Color(c.r, c.g, c.b, a * float(pf[7]))
	_step_streaks(delta)
	if _flash != null:
		_flash_t -= delta
		_flash.visible = _flash_t > 0.0


func _perp(v: Vector3) -> Vector3:
	var u := v.cross(Vector3.UP)
	return u.normalized() if u.length() > 0.001 else Vector3.RIGHT


# --- Suuntaaja: kuuntelu ja ruuvit ---------------------------------------------------------------------------------

var _lay_pen := 0.0
var _rejects := 0  # johtajan hylkäämät suuntaukset
var _tilt_k := 0.03  # kallistus per sivuruuvin piiru; arvotaan jokaiselle suuntaukselle
var _queue_tail: Array = []  # tulikomennon loppu (lataa, tulta): sanotaan vasta suuntaajan VALMIS-ilmoituksen jälkeen
var _lay_step := 0  # suuntaus: 0 = rummun sivu ja koro, 1 = suuntaus (←→ putki ristikon ja apukepin symmetriaan), 2 = kuplat (↑↓ koro, kupla keskelle); E siirtää seuraavaan, viimeinen E = VALMIS ja tuli
var _lay_clock := 0.0
var _nagged := false


## NPC-johtajan komento jonoon: alkukomennossa kaikki osat, jatkokomennossa muuttuneet, koro ja lataus aina. Laukaisu on aina
## KOMENNOSTANI: TULI tulee vasta suuntaajan VALMIS-ilmoituksen jälkeen. Jonon osa: [luokka, teksti, toistaja]; suuntaaja
## (pelaaja) toistaa varoituksen, suunnan, koron ja laukaisun, ammusmies panoksen ja lataaja latauksen itse.
func _npc_command() -> void:
	var t: Dictionary = TARGETS[target_i]
	_queue.clear()
	var new_s := ordered_s
	var new_e := ordered_e
	if _cmd_new:
		ordered_p = t.p
		new_s = t.est_s
		new_e = roundf(e_for(t.est_r, ordered_p) / 10.0) * 10.0
		_queue.append(["varoitus", "TULIKOMENTOJA!", "suuntaaja"])
		_queue.append(["ammus", panos_cmd(ordered_p) + "!", "ammusmies"])
	else:
		_queue.append(["varoitus", "TULIKOMENTOJA!", "suuntaaja"])  # aina ensin; panos on jo ammuttu, riittää uusi sivu ja/tai koro
		var last: Vector3 = _impacts[-1]
		var tp := ground_at(t.s, t.r)
		var lat := _lateral_mils(last, tp)
		var dr := Vector2(last.x, last.z).length() - Vector2(tp.x, tp.z).length()
		new_s = roundf(ordered_s - lat)
		new_e = clampf(roundf((ordered_e + de_for(dr, ordered_p)) / 5.0) * 5.0, E_MIN, E_MAX)
	var s_changed := _cmd_new or absf(new_s - ordered_s) >= 1.0
	var e_changed := _cmd_new or absf(new_e - ordered_e) >= 1.0 or not s_changed  # korjauksessa vähintään yksi muuttuu
	if _hit and not _cmd_new:  # tehoammunta vanhoilla arvoilla: TULIKOMENTOJA – N KERTAA LATAA – HUOMIO, TULTA
		new_s = ordered_s
		new_e = ordered_e
		s_changed = false
		e_changed = false
	_dial_s_on = not s_changed  # ei uutta sivua: rumpu on jo oikein ja vapaa
	_dial_e_on = not e_changed
	if s_changed:
		_queue.append(["suunta", suunta_line(new_s) + "!", "suuntaaja"])
	if e_changed:
		_queue.append(["korotus", koro_line(new_e) + "!", "suuntaaja"])
	_rounds = int(t.teho) if _hit else 1
	_teho = _hit
	heard_p = ordered_p
	# Johtaja sanoo ensin vain sivun ja koron, odottaa suuntauksen ja tasauksen (VALMIS) ja sanoo vasta sitten lopun.
	_queue_tail = [["lataus", PARTS[3 + _rounds][1], "lataaja"], ["laukaisu", "HUOMIO, TULTA!", "suuntaaja"]]
	ordered_s = new_s
	ordered_e = new_e
	_next_part(0.8)


func _next_part(delay: float) -> void:
	_after(delay, func() -> void:
		if _queue.is_empty() or _done:
			return
		var part: Array = _queue.pop_front()
		_say("johtaja", part[1], 3.5)
		if part[0] == "suunta":
			_dial_s_on = true  # rumpua saa kääntää jo, vaikka johtaja vielä sanoo käskyä
		elif part[0] == "korotus":
			_dial_e_on = true
		if part[2] == "suuntaaja":
			_pending = part
			_pending_t = 0.0
			if not auto:  # pelaajan ei tarvitse rämpyttää E:tä: suuntaaja toistaa komennon itse, kun se on kuultu
				_after(2.2, repeat)
			return
		# Ammusmies ja lataaja toistavat itse; sitten seuraava osa.
		_after(1.0, func() -> void:
			if part[0] == "ammus":
				_say("ammusmies", part[1], 2.4)
				_people.ammusmies.play("Interact", 0.2)
			else:
				_say("lataaja", lataus_words(_rounds, heard_p) + "!", 3.4))
		_next_part(2.4))


## Suuntaaja toistaa (E). Laukaisun (KOMENNOSTANI) toiston jälkeen suuntaus alkaa.
func repeat() -> void:
	if role != "suuntaaja" or _pending.is_empty() or phase != "kasky":
		return
	var p: Array = _pending
	_pending = []
	_say("suuntaaja", p[1].replace("!", "") + "!", 2.6)
	if p[0] == "laukaisu" and _valmis:  # toisto tulta-komennolle valmiin suuntauksen jälkeen: laukaus
		_fire_wanted = true
		_after(0.4, _try_fire)
	elif p[0] == "laukaisu" or _queue.is_empty():
		phase = "suuntaus"
		_lay_clock = 0.0
		_lay_step = 0
		_tilt_k = rng.randf_range(0.06, 0.14) * (1.0 if rng.randf() < 0.5 else -1.0)
		_nagged = false
		_lay_pen = maxf(0.0, _lay_pen)
		_narrate(_step_text(), 6.0)
	else:
		_next_part(0.5)


func _step_text() -> String:
	match _lay_step:
		0:
			return "1/3 Rummut: aseta suuntaimeen sivu %s (←→) ja koro %d (↑↓). Shift nopea. E = valmis." % [suunta_text(ordered_s), int(ordered_e)]
		1:
			return "2/3 Suuntaa: käännä putkea ←→, kunnes risti ja apukeppi ovat yhtä kaukana laatan keskustasta. Shift hidas. E = valmis."
	return "3/3 Kuplat: tuo kupla keskelle (↑↓ koro, ←→ sivu, Shift hidas). E = VALMIS."


## E suuntauksessa: seuraava vaihe, viimeinen on VALMIS.
func lay_confirm() -> void:
	if role != "suuntaaja" or phase != "suuntaus":
		return
	if _lay_step < 2:
		_lay_step += 1
		_narrate(_step_text(), 6.0)
		Sfx.play("pickup", -10.0, 1.4)
	else:
		report_ready()


## Rummun pyöritys nuolilla: ←→ sivu, ↑↓ koro. Pito toistaa askelia, ja vauhti kasvaa pitäessä (1 → 14 → 40/s); Shift ×5.
var _dial_s_on := true  # sivurumpu aktiivinen, kun suuntakomento on alkanut kuulua
var _dial_e_on := true
var _dial_hold := Vector2.ZERO  # sekuntia pidetty: x = sivu, y = koro
var _dacc := Vector2.ZERO


func _turn_dials(delta: float) -> void:
	var ax := Vector2(Input.get_axis("left", "right"), Input.get_axis("back", "forward"))
	var boost := 5.0 if Input.is_key_pressed(KEY_SHIFT) else 1.0
	for i in 2:
		if phase == "kasky" and not (_dial_s_on if i == 0 else _dial_e_on):
			ax[i] = 0.0
		if ax[i] == 0.0:
			_dial_hold[i] = 0.0
			_dacc[i] = 0.0
			continue
		var first := _dial_hold[i] == 0.0
		_dial_hold[i] += delta
		var rate := (1.0 if _dial_hold[i] < 0.35 else (14.0 if _dial_hold[i] < 1.5 else 40.0)) * boost
		_dacc[i] += ax[i] * rate * delta
		var n := float(int(_dacc[i]))
		if first:
			n = ax[i]  # yksittäinen painallus = tasan yksi askel
		_dacc[i] -= float(int(_dacc[i]))
		if i == 0:
			dial_s = clampf(dial_s + n, 2500.0, 3499.0)
		else:
			dial_e = clampf(dial_e + n, E_MIN, E_MAX)


## Ruuvit (suuntaaja-rooli tai testi): suunta ja korotus piiruina, kallistus. Suuntaruuvi kallistaa hieman (sivukupla).
func turn_screws(ds: float, de: float, dt: float) -> void:
	tube_s = clampf(tube_s + ds, 2500.0, 3500.0)
	tube_e = clampf(tube_e + de, E_MIN, E_MAX)
	tilt = clampf(tilt + dt + ds * _tilt_k, -12.0, 12.0)  # sivun kääntö heittää heitintä sivulle: kuplaan satunnainen kallistus
	_crank_a += Vector2(ds, de) * (TAU / CRANK_MIL)
	if (absf(ds) + absf(de) + absf(dt)) > 0.0 and fmod(_t, 0.18) < get_process_delta_time():
		Sfx.play("rattle", -16.0, 1.6)


## VALMIS (suuntaaja-rooli): virhe piiruina ja kuplat -> pisteet; liian aikainen = hajonta (ei rike). Suunta
## turvakulman ulkopuolella on rike.
func report_ready() -> void:
	if role != "suuntaaja" or phase != "suuntaus":
		return
	if tube_s < SECTOR.x or tube_s > SECTOR.y:
		_rikos("Suunta turvakulman ulkopuolella (%s)" % suunta_text(tube_s))
		return
	var pic := sight_picture()
	_acc_now = pic.acc
	var ds := tube_s - ordered_s  # = kollimaattorikuvan epäsymmetria (sight_picture asym)
	var de := tube_e - ordered_e  # todellinen virhe käskyyn: myös väärin asetettu nuppi tuo virhettä
	# Johtaja tarkistaa ampuma-arvot: jos jokin ei täsmää, suunnataan kokonaan uudestaan eikä ammuta missään tapauksessa.
	var bad: Array = []
	if absf(dial_s - ordered_s) > 0.5:
		bad.append("sivurumpu väärin, pitää olla %s" % suunta_text(ordered_s))
	if absf(dial_e - ordered_e) > 0.5:
		bad.append("kororumpu väärin, pitää olla %d" % int(ordered_e))
	if pic.acc <= 95.0:
		bad.append("ei suunnattu tasan: risti ja apukeppi eri etäisyydellä laatasta, putki liikaa %s" % ("oikealla" if ds > 0.0 else "vasemmalla"))
	if absf(de) > 2.0:
		bad.append("koro %s" % ("liian suuri" if de > 0.0 else "liian pieni"))
	if absf(tilt) > 2.5:
		bad.append("kupla ei ole keskellä")
	if not bad.is_empty():
		_lay_pen += 10.0
		_lay_step = 0
		_tilt_k = rng.randf_range(0.06, 0.14) * (1.0 if rng.randf() < 0.5 else -1.0)
		_say("johtaja", "Ei täsmää: %s. Suunnataan kokonaan uudestaan, ei ammuta!" % ", ".join(bad), 7.0)
		_narrate(_step_text(), 6.0)
		_rejects += 1
		return
	var pts := 100.0 - 6.0 * absf(ds) - 6.0 * absf(de) - 4.0 * absf(tilt) - maxf(0.0, _lay_clock - TARGETS[target_i].lay) * 2.0 - _lay_pen
	_spread = 1.0
	pts = clampf(pts, 0.0, 100.0)
	_layings.append({"pts": pts, "ds": ds, "de": de, "tilt": tilt, "t": _lay_clock, "acc": pic.acc, "lay_pts": pts})
	print("KRH suuntaus: suunta %.1f (käsky %s, virhe %.1f), kollimaattori risti-laatta %.1f, laatta-keppi %.1f, tarkkuus %.0f %%, korotus %.1f (virhe %.1f), kallistus %.1f, aika %.1f s, pisteet %.0f%s" % [
		tube_s, suunta_text(ordered_s), ds, pic.c_l, pic.l_a, pic.acc, tube_e, de, tilt, _lay_clock, pts, ""])
	_lay_pen = 0.0
	_say("suuntaaja", "VALMIS!", 2.0)
	phase = "kasky"
	_valmis = true
	if not _queue_tail.is_empty():  # nyt vasta johtaja sanoo lopun: lataa ja huomio, tulta
		_queue = _queue_tail.duplicate()
		_queue_tail = []
		_next_part(1.0)


# --- Laukaus ja osuma ----------------------------------------------------------------------------------------------

func _try_fire() -> void:
	if _done or not _valmis or not _fire_wanted or phase == "ammunta":
		return
	if not _wear_muffs:
		_rikos("Laukaus ilman kuulosuojaimia")
		return
	phase = "ammunta"
	_fire_wanted = false
	_valmis = false
	_vanhat = true
	_series.clear()
	if _misread or _misload:
		_bad_shots += 1
	for n in _rounds:
		_after(n * 2.2, _load_and_fire.bind(n == _rounds - 1))


func _load_and_fire(_last: bool) -> void:
	if _done:
		return
	var am: Node3D = _people.ammusmies
	am.play("Interact", 0.15)
	_say("ammusmies", "Kranaatti!", 1.2)
	Sfx.play("pickup", -6.0, 0.8)
	var lt: Node3D = _people.lataaja
	_after(0.5, func() -> void:
		_held = _round()
		_stage.add_child(_held)
		var muzzle := _muzzle()
		var d := _heitin.global_basis * _tube_dir()
		_held.global_basis = Basis(_perp(d), d, _perp(d).cross(d)).orthonormalized()
		_held.global_position = muzzle - d * HELD_IN  # pyrstö putken suun sisällä (valmiina pudotettavaksi)
		if _cam_mode != "lataus" and role == "johtaja" and _rounds == 1:
			_set_cam("lataus"))
	_after(1.4, func() -> void: _say("lataaja", "TULEE ULOS!", 1.4))
	_after(1.8, func() -> void:
		if _held != null:
			_held.queue_free()
			_held = null
		lt.clear_ik()
		_shoot())


func _muzzle() -> Vector3:
	return _heitin.to_global(PIVOT + _tube_dir() * (TUBE_L + 0.005))


## Laukaus: suuliekki ja valo, savu putken suulta, kameran tärähdys ja pamaus (kuulosuojaimet vaimentavat). Osuman paikka
## suunnasta ja korotuksesta: s_eff = suunta + kallistus (sivukuplan virhe) + hajonta, kantama range_of(korotus) + hajonta.
func _shoot() -> void:
	_shots += 1
	var d := _heitin.global_basis * _tube_dir()
	var m := _muzzle()
	Sfx.play("shotgun", -2.0 if not _wear_muffs else -9.0, 0.42)
	Sfx.play("punch_heavy", -4.0, 0.45)
	_shake = 1.0
	if _flash == null:
		_flash = OmniLight3D.new()
		_flash.light_color = Color(1.0, 0.75, 0.35)
		_flash.light_energy = 6.0
		_flash.omni_range = 6.0
		_stage.add_child(_flash)
	_flash.global_position = m + d * 0.2
	_flash_t = 0.16
	_puff(m + d * 0.15, Color(1.0, 0.78, 0.35), 0.15, 0.5, 0.12, Vector3.ZERO, true)
	for i in 6:
		_puff(m + d * (0.2 + i * 0.12), Color(0.78, 0.78, 0.75), 0.08, 1.1 + i * 0.15, 0.7, d * 1.0 + Vector3(rng.randf_range(-0.3, 0.3), 0.3, rng.randf_range(-0.3, 0.3)))
	for r: String in ["suuntaaja", "ammusmies"]:
		_people[r].play("Crouch_Idle", 0.12)
	var s_eff := tube_s + tilt * 0.9 + rng.randfn(0.0, 1.4 * _spread)
	var r_eff := range_of(tube_e, heard_p) + rng.randfn(0.0, 5.0 * _spread)
	var to := ground_at(s_eff, r_eff)
	_series.append([to, ground_at(ordered_s, range_of(ordered_e, ordered_p)), false])
	var rnd := _round()
	_stage.add_child(rnd)
	_flying.append([rnd, m, to, 0.0, FLIGHT, s_eff, r_eff])
	print("KRH laukaus %d maali %d: suunta %.1f korotus %.1f panos %d kallistus %.1f -> osuma suunta %.1f, kantama %.1f m, paikka %s" % [
		_shots, target_i + 1, tube_s, tube_e, heard_p, tilt, s_eff, r_eff, to.snapped(Vector3.ONE * 0.1)])
	_set_cam("lataus")  # pamaus putken suulta (suuliekki ja savu), sitten kranaatin perään
	_after(0.45, func() -> void:
		if phase == "ammunta" and not _flying.is_empty():
			_set_cam("lento"))
	_after(1.3, func() -> void:
		_people.suuntaaja.play(_idle_anim("suuntaaja"), 0.3)
		_people.ammusmies.play("Crouch_Idle", 0.3))


## Osuma: multa- ja savupilvi (harjoituskranaatti: pienempi), ääni viiveellä.
func _impact(at: Vector3) -> void:
	_impacts.append(at)
	var landed := 0
	for sr: Array in _series:
		if sr[0].distance_to(at) < 0.01:
			sr[2] = true
		if sr[2]:
			landed += 1
	if landed >= _rounds and phase == "ammunta":
		_after(0.2, _start_cutscene)
	var tp := ground_at(TARGETS[target_i].s, TARGETS[target_i].r)
	var lat := _lateral_mils(at, tp)
	var dr := Vector2(at.x, at.z).length() - Vector2(tp.x, tp.z).length()
	var dist := Vector2(at.x - tp.x, at.z - tp.z).length()
	_last_obs = "Osuma %s, %s" % [("%d piirua %s" % [int(roundf(absf(lat) / 5.0) * 5.0), "vasemmalla" if lat < 0.0 else "oikealla"])
		if absf(lat) >= 2.5 else "suunnassa", ("PITKÄ, n. %d m" % int(roundf(dr / 10.0) * 10.0)) if dr > 0.0 else ("LYHYT, n. %d m" % int(roundf(-dr / 10.0) * 10.0))]
	if dist <= HIT_R:
		_last_obs = "MAALISSA! (%d m maalista)" % int(dist)
	print("KRH osuma maali %d: sivu %.1f piirua, etäisyysvirhe %.1f m, maalista %.1f m" % [target_i + 1, lat, dr, dist])


## Sarjan keskiosuma maalista: sivu (+ = oikealla) ja etäisyys (+ = pitkä) metreinä heittimen ampumasuunnassa.
func _series_poikkeama() -> Vector2:
	var tp := ground_at(TARGETS[target_i].s, TARGETS[target_i].r)
	var u := Vector3(tp.x, 0, tp.z).normalized()  # heittimeltä maalille
	var oikea := u.cross(Vector3.UP)
	var keski := Vector3.ZERO
	var n := 0
	for sr: Array in _series:
		keski += sr[0]
		n += 1
	if n == 0:
		return Vector2.ZERO
	var d: Vector3 = keski / n - tp
	d.y = 0.0
	return Vector2(d.dot(oikea), d.dot(u))


## Tähystys: mihin sarja osui ja mikä korjaus siitä seuraa. Korjaus on vastakkainen poikkeamalle: osuma vasemmalla
## -> oikealle, lyhyt -> pidennä. Pyöristys 10 m:iin, alle 15 m:n poikkeamaa ei korjata.
func _tahysta() -> void:
	var p := _series_poikkeama()
	var tp := ground_at(TARGETS[target_i].s, TARGETS[target_i].r)
	var keski := Vector3.ZERO
	for sr: Array in _series:
		keski += sr[0]
	var etaisyys := Vector2(keski.x / maxf(1.0, _series.size()) - tp.x, keski.z / maxf(1.0, _series.size()) - tp.z).length()
	var pyorista := func(v: float) -> int: return int(roundf(absf(v) / 10.0) * 10.0)
	var osat: Array[String] = []
	osat.append("%d m %s" % [pyorista.call(p.x), "oikealla" if p.x > 0.0 else "vasemmalla"] if absf(p.x) >= 10.0 else "suunnassa")
	osat.append("%d m %s" % [pyorista.call(p.y), "pitkä" if p.y > 0.0 else "lyhyt"] if absf(p.y) >= 10.0 else "etäisyys oikein")
	_obs_sarja = "Sarja osui: " + ", ".join(osat)
	var korj: Array[String] = []
	if absf(p.x) >= 15.0:
		korj.append("%s %d m" % ["vasemmalle" if p.x > 0.0 else "oikealle", pyorista.call(p.x)])
	if absf(p.y) >= 15.0:
		korj.append("%s %d m" % ["lyhennä" if p.y > 0.0 else "pidennä", pyorista.call(p.y)])
	_obs_korjaus = ", ".join(korj) if not korj.is_empty() else ("MAALISSA, tehoammuntaan" if etaisyys <= HIT_R else "pieni poikkeama, sama komento uudelleen")
	print("KRH tähystys maali %d: sivu %.0f m, etäisyys %.0f m, korjaus '%s'" % [target_i + 1, p.x, p.y, _obs_korjaus])


## Osuman sivupoikkeama maalista piiruina (+ = oikealla).
func _lateral_mils(at: Vector3, tp: Vector3) -> float:
	var a := atan2(at.x, -at.z)
	var b := atan2(tp.x, -tp.z)
	return wrapf(a - b, -PI, PI) / MIL


## Lentävä kappale (multa, sirpale, lastu, kypärä, tynnyri, taulun palanen): painovoima, pyöriminen, pomppu maasta.
## shard = metallisirpale, joka tekee tuhoa maahan osuessaan. keep = jää makaamaan (tynnyri), muuten häipyy.
func _launch(n: Node3D, vel: Vector3, life := 3.0, off := 0.03, shard := false, keep := false) -> void:
	_debris.append({"n": n, "v": vel, "spin": Vector3(rng.randf_range(-12, 12), rng.randf_range(-12, 12), rng.randf_range(-12, 12)),
		"t": 0.0, "life": life, "rest": false, "off": off, "shard": shard, "keep": keep})


func _debris_piece(at: Vector3, size: Vector3, col: Color, vel: Vector3, life := 3.0, shard := false) -> void:
	var mi := B.mesh(_stage, B.boxm(size), at, col)
	mi.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
	_launch(mi, vel, life, size.y * 0.5, shard)


func _step_debris(delta: float) -> void:
	for i in range(_debris.size() - 1, -1, -1):
		var d: Dictionary = _debris[i]
		if not is_instance_valid(d.n):  # tarkistus ennen tyypitettyä muuttujaa: vapautetun solmun sijoitus on virhe
			_debris.remove_at(i)
			continue
		var n: Node3D = d.n
		d.t += delta
		if d.t >= d.life and not d.keep:
			n.queue_free()
			_debris.remove_at(i)
			continue
		if d.rest:
			continue
		var v: Vector3 = d.v
		v.y -= 9.8 * delta
		n.global_position += v * delta
		if d.has("trail") and d.t < 1.6:  # savuvana lentävän multakokkareen perässä
			d.trail = float(d.trail) - delta
			if float(d.trail) <= 0.0:
				d.trail = 0.05
				_fx(_stage.to_local(n.global_position), Color(0.3, 0.27, 0.23, 0.7), Color(0.55, 0.54, 0.52, 0.5), 0.25, 1.2, 0.9, Vector3(0, 0.4, 0), false, 0.0, false, 0.6)
		n.rotation += (d.spin as Vector3) * delta
		var gy := _h(n.global_position.x, n.global_position.z) + float(d.off)
		if n.global_position.y < gy:
			n.global_position.y = gy
			if d.shard:  # sirpale osuu maahan: tekee tuhoa lähellä oleviin
				d.shard = false
				_shard_landed(n.global_position)
			if absf(v.y) > 1.5:
				v = Vector3(v.x * 0.5, -v.y * 0.35, v.z * 0.5)
				d.spin = (d.spin as Vector3) * 0.5
			else:
				d.rest = true
				continue
		d.v = v
		if not d.keep and d.t > d.life - 0.6:  # viime hetket: kutistuu pois
			n.scale = Vector3.ONE * clampf((d.life - d.t) / 0.6, 0.05, 1.0)


## Sirpale osuu maahan kohdassa at: lähellä oleva hahmo kaatuu, tynnyri lentää ja taulu repeää.
func _shard_landed(at: Vector3) -> void:
	if target_i >= _jokot.size():
		return
	for jk: Array in _jokot[target_i]:
		var n: Node3D = jk[0]
		if not jk[1] and n.global_position.distance_to(at) < 2.2:
			_topple(jk, at)
	_hit_props(at, 2.5, 1)


## Hahmo kaatuu taaksepäin; kypärä, reppu ja kivääri lentävät irti.
func _topple(jk: Array, at: Vector3) -> void:
	var n: Node3D = jk[0]
	jk[1] = true
	var up := n.global_position + Vector3(0, 1.7, 0)
	var away := (n.global_position - at).normalized() * 6.0
	_debris_piece(up, Vector3(0.28, 0.14, 0.28), Color(0.25, 0.28, 0.22), away + Vector3(0, 9.0, 0), 3.5)
	_debris_piece(up - Vector3(0, 0.5, 0), Vector3(0.3, 0.38, 0.14), Color(0.3, 0.32, 0.24), away * 0.7 + Vector3(0, 7.0, 0), 3.0)
	_debris_piece(up - Vector3(0, 0.3, 0), Vector3(0.05, 0.05, 0.7), Color(0.4, 0.27, 0.13), away * 1.2 + Vector3(rng.randf_range(-2, 2), 8.0, rng.randf_range(-2, 2)), 3.0)
	var tw := n.create_tween()
	tw.tween_property(n, "rotation:x", -1.42, 0.45).set_delay(0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## Maamerkit: tynnyrit lentelevät säteellä rad (sirpaleesta pienemmällä), taulu repeää (palasia irtoaa ja jäljelle palaa jälkiä).
## Maamerkin särkyminen osumakohdasta: lähimmät osat pirstaloituvat (_pirstaloi), vähän kauempana olevat tynnyrit
## ja auton pyörät lentävät kokonaisina, ja reunalle jäävät osat saavat reikiä ja kärventymiä.
func _hit_props(at: Vector3, rad: float, tears: int) -> void:
	if target_i >= _props.size():
		return
	var pr: Dictionary = _props[target_i]
	var pirstaloitu := 0
	for pv in pr.get("palat", []):
		if not is_instance_valid(pv):
			continue
		var pala: MeshInstance3D = pv
		if pala.has_meta("lent") or pala.has_meta("rikki"):
			continue
		if pala.global_position.distance_to(at) > rad * 0.75:
			continue  # kauempana oleva osa jää pystyyn (tynnyri voi silti lentää, ks. alla)
		pala.set_meta("rikki", true)
		_pirstaloi(pala, at)
		pirstaloitu += 1
	if pirstaloitu > 0:
		Sfx.play("glass" if pr.get("pyorat", []).size() > 0 else "rattle_hard", -7.0, 0.8)
	for bv in pr.barrels:
		if not is_instance_valid(bv):
			continue
		var b: Node3D = bv
		if b.has_meta("lent") or b.has_meta("rikki"):
			continue
		var d := b.global_position - at
		d.y = 0.0
		if d.length() > rad:
			continue
		b.set_meta("lent", true)
		var dir := d.normalized() if d.length() > 0.05 else Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized()
		var power := clampf(1.6 - d.length() / rad, 0.5, 1.6)
		_launch(b, dir * rng.randf_range(4.0, 9.0) * power + Vector3(0, rng.randf_range(7.0, 13.0) * power, 0), 99.0, 0.3, false, true)
		_puff(b.global_position, Color(0.3, 0.27, 0.24, 0.8), 0.5, 1.2, 1.0, Vector3(0, 1, 0))
	var sheet: Array = pr.sheet
	var alive: Array = []
	for pv in sheet:
		if is_instance_valid(pv) and not (pv as Node3D).has_meta("lent") and not (pv as Node3D).has_meta("rikki"):
			alive.append(pv)
	alive.sort_custom(func(x: Node3D, y: Node3D) -> bool: return x.global_position.distance_to(at) < y.global_position.distance_to(at))
	for k in mini(tears, alive.size()):
		var pc2: Node3D = alive[k]
		if pc2.global_position.distance_to(at) > rad + 4.0:
			break
		pc2.set_meta("lent", true)
		var d2 := pc2.global_position - at
		d2.y = 0.0
		var dir2 := d2.normalized() if d2.length() > 0.05 else Vector3.BACK
		_launch(pc2, dir2 * rng.randf_range(2.0, 7.0) + Vector3(0, rng.randf_range(4.0, 9.0), 0), 6.0, 0.03)
	for wv in pr.get("pyorat", []):  # auton pyörät irti lähiosumasta
		if not is_instance_valid(wv):
			continue
		var w: Node3D = wv
		if w.has_meta("lent") or w.global_position.distance_to(at) > rad * 0.9:
			continue
		w.set_meta("lent", true)
		var wd := w.global_position - at
		wd.y = 0.0
		var wdir := wd.normalized() if wd.length() > 0.05 else Vector3.BACK
		_launch(w, wdir * rng.randf_range(4.0, 10.0) + Vector3(0, rng.randf_range(5.0, 11.0), 0), 99.0, 0.34, false, true)
	for pc3v in alive:  # jäljelle jääneisiin palaoloihin: reikä- ja kärventymäjälkiä
		var pc3: Node3D = pc3v
		if pc3.global_position.distance_to(at) < rad + 3.0 and not pc3.has_meta("lent"):
			var hole := B.mesh(pc3, B.boxm(Vector3(rng.randf_range(0.1, 0.35), rng.randf_range(0.08, 0.3), 0.01)), Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.25, 0.25), 0.03), Color(0.05, 0.05, 0.04))
			hole.rotation.z = rng.randf() * PI


## Bensatynnyri: punainen tynnyri, keltainen vyö ja musta palava-merkki kyljessä. Osuma sytyttää bensaroihun
## (_bensa_roihu), joka kaataa hahmoja ja sytyttää vieressä olevat tynnyrit ketjuna.
func _bensatynnyri(parent: Node3D, pos: Vector3, kallellaan := false) -> MeshInstance3D:
	var punainen := Color(0.66, 0.11, 0.08)
	var mi := B.mesh(parent, B.cyl(0.3, 0.3, 0.9, 14), pos + Vector3(0, 0.45, 0), punainen)
	for y in [-0.2, 0.2]:
		B.mesh(mi, B.cyl(0.31, 0.31, 0.04, 14), Vector3(0, y, 0), punainen.darkened(0.35))  # vannerenkaat
	B.mesh(mi, B.cyl(0.305, 0.305, 0.16, 14), Vector3(0, 0.02, 0), Color(0.88, 0.76, 0.12))  # keltainen vyö
	var merkki := B.mesh(mi, B.boxm(Vector3(0.2, 0.2, 0.01)), Vector3(0, 0.02, -0.305), Color(0.1, 0.1, 0.1))
	merkki.rotation.z = PI / 4.0  # musta vinoneliö: palavaa ainetta
	B.mesh(mi, B.cyl(0.1, 0.1, 0.04, 10), Vector3(0.15, 0.46, 0), Color(0.3, 0.3, 0.3))  # täyttökorkki
	if kallellaan:
		mi.rotation = Vector3(PI / 2.0, 0.4, 0)
		mi.position.y = pos.y + 0.3
	mi.set_meta("bensa", true)
	return mi


## Bensaroihu: tulipallo, musta savupatsas ja painevalo, joka kaataa hahmot ja pirstaloi lähellä olevat osat
## (ketjureaktio tynnyristä toiseen, enintään ROIHU_KETJU askelta).
const ROIHU_KETJU := 3
var _roihu_syvyys := 0
var _palavat: Array = []  # palavat kohteet: {"n", "t", "kesto", "seur"}


func _bensa_roihu(at: Vector3, teho := 1.0) -> void:
	Sfx.play("shotgun", -2.0, 0.65)
	_after(0.12, func() -> void: Sfx.play("punch_heavy", -3.0, 0.45))
	_shake = maxf(_shake, 1.0)
	var lamp := OmniLight3D.new()
	lamp.position = at + Vector3(0, 2.5 * teho, 0)
	lamp.light_color = Color(1.0, 0.58, 0.18)
	lamp.light_energy = 26.0 * teho
	lamp.omni_range = 70.0 * teho
	_stage.add_child(lamp)
	var lt := lamp.create_tween()
	lt.tween_property(lamp, "light_energy", 0.0, 1.1)
	lt.tween_callback(lamp.queue_free)
	_puff(at + Vector3(0, 1.2, 0), Color(1.0, 0.97, 0.8, 1.0), 2.2 * teho, 0.18, 10.0, Vector3.ZERO, true)  # välähdys
	for k in 18:  # tulipallo nousee ja kasvaa: keltainen ydin, oranssi reuna
		var heat := rng.randf()
		_puff(at + Vector3(rng.randf_range(-1.2, 1.2), 0.5 + k * 0.28, rng.randf_range(-1.2, 1.2)) * teho,
			Color(1.0, 0.78 - heat * 0.42, 0.18 - heat * 0.12, 0.95), 1.5 * teho, 0.7 + k * 0.08, 3.4,
			Vector3(rng.randf_range(-1.5, 1.5), 4.0 + heat * 4.5, rng.randf_range(-1.5, 1.5)), true)
	for k in 20:  # paksu musta savu: bensa savuaa mustana
		var tone := rng.randf_range(0.05, 0.2)
		_puff(at + Vector3(rng.randf_range(-1.6, 1.6), 1.5 + k * 0.45, rng.randf_range(-1.6, 1.6)) * teho,
			Color(tone, tone * 0.95, tone * 0.9, 0.92), 1.8 * teho, rng.randf_range(5.5, 9.0), rng.randf_range(3.0, 5.0),
			Vector3(1.2 + rng.randf_range(-0.8, 0.8), rng.randf_range(2.2, 4.0), 0.4 + rng.randf_range(-0.8, 0.8)))
	for k in 14:  # palava bensa roiskuu maahan
		var a := TAU * float(k) / 14.0 + rng.randf() * 0.4
		_puff(at + Vector3(cos(a), 0.3, sin(a)) * 1.2 * teho, Color(1.0, 0.5, 0.12, 0.8), 0.7 * teho, 1.6, 1.6,
			Vector3(cos(a), 0.4, sin(a)) * rng.randf_range(6.0, 12.0) * teho, true)
	# Palava bensa leviää ympärille: lähimmät maalit ja esineet kaatuvat ja jäävät palamaan, ja viereinen
	# bensatynnyri syttyy hetken kuluttua omaan roihuunsa (ketju etenee esineestä toiseen, ei kerralla).
	for jk: Array in _jokot[target_i]:
		var n: Node3D = jk[0]
		var d := n.global_position.distance_to(at)
		if d > 10.0 * teho:
			continue
		if not jk[1]:
			_topple(jk, at)
		var viive := 0.1 + d * 0.07
		_after(viive, func() -> void: _sytyta(n, rng.randf_range(9.0, 18.0)))
	if target_i < _props.size():
		for pv in _props[target_i].get("palat", []):
			if not is_instance_valid(pv):
				continue
			var osa: Node3D = pv
			var d2 := osa.global_position.distance_to(at)
			if d2 > 9.0 * teho or osa.has_meta("rikki"):
				continue
			_after(0.15 + d2 * 0.08, func() -> void: _sytyta(osa, rng.randf_range(8.0, 16.0)))
	if _roihu_syvyys < ROIHU_KETJU:  # painevaikutus pirstaloi lähimmät esineet heti
		_roihu_syvyys += 1
		_after(0.25, func() -> void:
			_hit_props(at, 3.5 * teho, 1)
			_roihu_syvyys -= 1)


## Kohde syttyy palamaan: liekkejä ja savua nousee sen kohdalta kesto sekunnin ajan (_step_world piirtää). Palava
## bensatynnyri tai auton tankki räjähtää hetken kuluttua omaan roihuunsa, jolloin palo leviää siitä eteenpäin.
func _sytyta(n: Node3D, kesto := 12.0) -> void:
	if n == null or not is_instance_valid(n) or n.has_meta("palaa"):
		return
	n.set_meta("palaa", true)
	_palavat.append({"n": n, "t": 0.0, "kesto": kesto, "seur": rng.randf() * 0.1})
	if n.has_meta("bensa") and not n.has_meta("rikki"):
		_after(rng.randf_range(0.5, 1.5), func() -> void:
			if is_instance_valid(n) and not n.has_meta("rikki"):
				n.set_meta("rikki", true)
				_pirstaloi(n, n.global_position - Vector3(0, 0.4, 0)))


## Palavien kohteiden liekit: pieni tulikieleke ja mustaa savua muutaman kerran sekunnissa, kunnes palo sammuu.
func _step_palot(delta: float) -> void:
	for i in range(_palavat.size() - 1, -1, -1):
		var e: Dictionary = _palavat[i]
		if not is_instance_valid(e.n):  # tarkistus ennen tyypitettyä muuttujaa: vapautetun solmun sijoitus on virhe
			_palavat.remove_at(i)
			continue
		var n: Node3D = e.n
		e.t += delta
		e.seur -= delta
		if e.seur <= 0.0:
			e.seur = rng.randf_range(0.1, 0.2)
			var loppu := clampf(1.0 - e.t / maxf(1.0, e.kesto), 0.15, 1.0)  # liekki hiipuu loppua kohti
			var p: Vector3 = n.global_position + Vector3(rng.randf_range(-0.3, 0.3), 0.35, rng.randf_range(-0.3, 0.3))
			_puff(p, Color(1.0, 0.62 - rng.randf() * 0.25, 0.12, 0.85 * loppu), 0.4 * loppu, 0.55, 2.2,
				Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(2.2, 3.6), rng.randf_range(-0.6, 0.6)), true)
			if rng.randf() < 0.5:
				var t2 := rng.randf_range(0.08, 0.2)
				_puff(p + Vector3(0, 0.5, 0), Color(t2, t2 * 0.95, t2 * 0.9, 0.5 * loppu), 0.55, 2.2, 2.4,
					Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(1.4, 2.4), rng.randf_range(-0.4, 0.4)))
		if e.t > e.kesto:
			if is_instance_valid(n):
				n.remove_meta("palaa")
			_palavat.remove_at(i)


## Osa pirstaleiksi: alkuperäinen kappale katoaa ja tilalle tulee joukko paloja sen oman muodon sisältä, väri ja
## koko kappaleesta (AABB), lentosuunta osumasta poispäin. Palat putoavat maahan ja jäävät makaamaan (_launch keep),
## jotta maalialueelle jää jälki siitä mihin osui. Kappaleen mukana katoavat sen merkityt lisäosat (pölkyn päädyt).
func _pirstaloi(mi: MeshInstance3D, at: Vector3) -> void:
	var ab := mi.get_aabb()
	if ab.size.length() < 0.001:
		mi.queue_free()
		return
	var vari := Color(0.45, 0.4, 0.35)
	var m := mi.material_override
	if m is StandardMaterial3D:
		vari = (m as StandardMaterial3D).albedo_color
	# Paloja koon mukaan: pieni lista palaa 3-4 kappaleeksi, iso pölkky tai konepelti 8:ksi.
	var maara := clampi(int(ab.size.length() * 2.5), 3, 8)
	var perus := ab.size / 2.2
	for i in maara:
		var lp := ab.position + Vector3(rng.randf() * ab.size.x, rng.randf() * ab.size.y, rng.randf() * ab.size.z)
		var gp := mi.to_global(lp)
		var koko := Vector3(maxf(0.03, perus.x * rng.randf_range(0.4, 1.0)), maxf(0.03, perus.y * rng.randf_range(0.4, 1.0)),
			maxf(0.03, perus.z * rng.randf_range(0.4, 1.0)))
		var pala := B.mesh(_stage, B.boxm(koko), _stage.to_local(gp), vari.darkened(rng.randf() * 0.3))
		pala.rotation = mi.global_rotation + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5))
		var d := gp - at
		d.y = maxf(d.y, 0.0)
		var dir := Vector3(d.x, 0, d.z)
		dir = dir.normalized() if dir.length() > 0.05 else Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized()
		_launch(pala, dir * rng.randf_range(2.5, 9.0) + Vector3(0, rng.randf_range(3.5, 9.0), 0), 99.0, koko.y * 0.5, false, true)
	if mi.has_meta("bensa"):
		_bensa_roihu(mi.global_position + Vector3(0, 0.4, 0), 1.0 if mi.get_meta("bensa") is bool else float(mi.get_meta("bensa")))  # meta on true tai määrä
	else:
		_puff(mi.global_position, Color(0.35, 0.31, 0.27, 0.7), maxf(0.3, ab.size.length() * 0.3), 1.1, 1.2, Vector3(0, 1.2, 0))
	for c in mi.get_parent().get_children():  # kappaleeseen merkityt lisäosat (pölkyn vaalea pääty) pois samalla
		if c is Node3D and (c as Node3D).has_meta("isanta") and (c as Node3D).get_meta("isanta") == mi:
			(c as Node3D).queue_free()
	mi.queue_free()


## Osuman räjähdys: välähdys ja valo, tulipallo, nouseva savupatsas, pölyrengas ja painevalo, multaa ja kiviä, lastuja ja
## kuumia metallisirpaleita (osuessaan maahan tekevät tuhoa, _shard_landed), kipinöitä.
## Kranaatin räjähdys pelien VFX-kerroksina (esikuvat: cxong.github.io "Anatomy of an explosion", particlefx.studio,
## Rim3D #390): jokaisella kerroksella oma ajoitus, sekoitus ja elinikä. (1) Välähdys 0,08 s ja valo, joka jää oranssiksi
## jälkihehkuksi; (2) tulipallo additiivisista kohinapilvistä, jotka laajenevat ja jäähtyvät keltaisesta tummanpunaiseen
## (0,3–0,6 s); (3) kranaatille tyypillinen multapatsas: tumma maa ja savu nousee kartiona ja hidastuu; (4) paineaalto maata
## pitkin: pölyrengas, joka lähtee nopeasti ja hidastuu (vastus), ja hetken näkyvä painerengas; (5) kipinät nopeusvektorin
## suuntaan venytettyinä viiruina; (6) roskat: multakokkareet (osa savuvanoineen), lastut ja sirpaleet; (7) savuverho, joka
## jää leijumaan ja ajautuu tuulen mukana (tavallinen sekoitus: tumma savu ei voi olla additiivinen); (8) palojälki maahan.
func _explosion(at: Vector3) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at + Vector3(0, 2.0, 0)
	lamp.light_color = Color(1.0, 0.85, 0.6)
	lamp.light_energy = 16.0
	lamp.omni_range = 45.0
	_stage.add_child(lamp)
	var lt := lamp.create_tween()
	lt.tween_property(lamp, "light_energy", 4.0, 0.08)
	lt.parallel().tween_property(lamp, "light_color", Color(1.0, 0.45, 0.12), 0.25)
	lt.tween_property(lamp, "light_energy", 0.0, 1.0).set_ease(Tween.EASE_OUT)
	lt.tween_callback(lamp.queue_free)
	var wind := Vector3(0.9, 0, 0.3)
	# (1) Välähdys
	_fx(at + Vector3(0, 0.8, 0), Color(1.0, 0.97, 0.85), Color(1.0, 0.8, 0.4), 2.6, 0.09, 4.0, Vector3.ZERO, true)
	# (2) Tulipallo: kuumat ytimet ensin, laajenevat ja jäähtyvät.
	for k in 11:
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.3, 1.2), rng.randf_range(-1, 1)).normalized()
		_fx(at + Vector3(0, 0.5, 0) + dir * 0.4, Color(1.0, 0.93, 0.6), Color(0.75, 0.16, 0.03), rng.randf_range(0.7, 1.1), rng.randf_range(0.3, 0.6),
			rng.randf_range(2.2, 3.4), dir * rng.randf_range(4.0, 8.0), true, 5.0, true)
	# (3) Multapatsas: tumma maa ja savu nousee kartiona, hidastuu ja vaalenee.
	for k in 16:
		var a := rng.randf() * TAU
		var lean := rng.randf_range(0.0, 0.45)
		var dir := Vector3(cos(a) * lean, 1.0, sin(a) * lean).normalized()
		var tone := rng.randf_range(0.16, 0.3)
		_fx(at + Vector3(0, 0.3, 0), Color(tone * 1.1, tone * 0.9, tone * 0.7, 0.95), Color(0.48, 0.46, 0.43, 0.9), rng.randf_range(0.5, 0.9),
			rng.randf_range(2.6, 4.2), rng.randf_range(2.4, 3.6), dir * rng.randf_range(7.0, 15.0) + wind * 0.3, false, 1.6, false)
	# (4) Paineaalto: pölyrengas maata pitkin (nopea alku, vastus hidastaa) ja painerengas.
	for k in 22:
		var a := TAU * float(k) / 22.0 + rng.randf_range(-0.1, 0.1)
		var d := Vector3(cos(a), 0.0, sin(a))
		_fx(at + d * 0.8 + Vector3(0, 0.35, 0), Color(0.5, 0.43, 0.33, 0.8), Color(0.62, 0.6, 0.56, 0.6), rng.randf_range(0.6, 0.9),
			rng.randf_range(1.8, 2.6), 2.4, d * rng.randf_range(13.0, 18.0) + Vector3(0, 0.4, 0), false, 3.2, false)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.92
	tm.outer_radius = 1.0
	tm.rings = 48
	tm.ring_segments = 4
	ring.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(1.0, 0.95, 0.85, 0.45)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = rm
	ring.position = at + Vector3(0, 0.25, 0)
	ring.scale = Vector3(0.5, 0.3, 0.5)
	_stage.add_child(ring)
	var rt := ring.create_tween().set_parallel(true)
	rt.tween_property(ring, "scale", Vector3(18, 0.3, 18), 0.4).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	rt.tween_property(rm, "albedo_color:a", 0.0, 0.4)
	rt.chain().tween_callback(ring.queue_free)
	# (5) Kipinäviirut
	for k in 26:
		var a := rng.randf() * TAU
		var sp := rng.randf_range(9.0, 22.0)
		_streak(at + Vector3(0, 0.5, 0), Vector3(cos(a) * sp, rng.randf_range(3.0, 13.0), sin(a) * sp), rng.randf_range(0.35, 0.8))
	# (6) Roskat: multakokkareet (joka neljännellä savuvana), puun ja pahvin lastut, metallisirpaleet.
	for k in 30:
		var a2 := rng.randf() * TAU
		var sp := rng.randf_range(3.0, 13.0)
		_debris_piece(at + Vector3(0, 0.3, 0), Vector3.ONE * rng.randf_range(0.08, 0.3), Color(0.28, 0.2, 0.12).lerp(Color(0.45, 0.43, 0.4), rng.randf() * 0.5),
			Vector3(cos(a2) * sp, rng.randf_range(7.0, 17.0), sin(a2) * sp), 3.5)
		if k % 4 == 0:
			_debris[-1]["trail"] = 0.0
	for k in 14:
		var a3 := rng.randf() * TAU
		var sp2 := rng.randf_range(4.0, 14.0)
		_debris_piece(at + Vector3(0, 0.6, 0), Vector3(rng.randf_range(0.04, 0.1), rng.randf_range(0.2, 0.55), 0.02), Color(0.7, 0.55, 0.33).lerp(Color(0.85, 0.82, 0.7), rng.randf()),
			Vector3(cos(a3) * sp2, rng.randf_range(5.0, 14.0), sin(a3) * sp2), 3.0)
	for k in 16:  # metallisirpaleet: nopeita, matalia, tekevät tuhoa maahan osuessaan
		var a4 := rng.randf() * TAU
		var sp3 := rng.randf_range(9.0, 24.0)
		_debris_piece(at + Vector3(0, 0.4, 0), Vector3(0.14, 0.03, 0.06), Color(0.24, 0.24, 0.26), Vector3(cos(a4) * sp3, rng.randf_range(2.0, 9.0), sin(a4) * sp3), 2.4, true)
	# (7) Savuverho: jää leijumaan ja ajautuu tuulen mukana.
	for k in 9:
		var tone := rng.randf_range(0.3, 0.45)
		_fx(at + Vector3(rng.randf_range(-2.0, 2.0), rng.randf_range(1.0, 3.5), rng.randf_range(-2.0, 2.0)), Color(tone, tone * 0.97, tone * 0.93, 0.0),
			Color(0.6, 0.6, 0.6, 0.0), 1.6, rng.randf_range(6.0, 8.0), rng.randf_range(4.0, 6.0), wind + Vector3(0, rng.randf_range(0.6, 1.2), 0), false, 0.0, false, 0.75)
	# (8) Palojälki maahan
	var dec := Decal.new()
	dec.texture_albedo = _soft_tex()
	dec.modulate = Color(0.06, 0.05, 0.04, 0.85)
	dec.size = Vector3(6.0, 3.0, 6.0)
	dec.position = at
	_stage.add_child(dec)
	_hit_props(at, 9.0, 2)


## Kipinäviiru: ohut hehkuva sauva nopeusvektorin suuntaan (pituus nopeuden mukaan), painovoima kaartaa.
func _streak(at: Vector3, vel: Vector3, life: float) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.035, 0.035, 1.0)
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.75, 0.3)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.6, 0.2)
	m.emission_energy_multiplier = 4.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	_stage.add_child(mi)
	_streaks.append([mi, m, vel, 0.0, life])


func _step_streaks(delta: float) -> void:
	for i in range(_streaks.size() - 1, -1, -1):
		var st: Array = _streaks[i]
		var n: MeshInstance3D = st[0]
		st[3] += delta
		var k: float = st[3] / st[4]
		if k >= 1.0 or not is_instance_valid(n):
			if is_instance_valid(n):
				n.queue_free()
			_streaks.remove_at(i)
			continue
		var v: Vector3 = st[2]
		v.y -= 9.8 * delta
		v *= exp(-1.2 * delta)
		st[2] = v
		n.position += v * delta
		var len := clampf(v.length() * 0.045, 0.15, 1.1)
		if v.length() > 0.1:
			var z := v.normalized()
			var x := z.cross(Vector3.UP if absf(z.y) < 0.95 else Vector3.RIGHT).normalized()
			n.basis = Basis(x, z.cross(x), z).scaled(Vector3(1.0, 1.0, len))
		(st[1] as StandardMaterial3D).albedo_color.a = 1.0 - k * k


static var _soft: GradientTexture2D = null


static var _clouds: Array[ImageTexture] = []


## Kohinareunainen pilvi (kolme muunnelmaa): säteittäinen vaimennus kerrottuna fraktaalikohinalla, jotta tuli ja savu eivät ole
## pyöreitä palloja (pelien savulehdyköiden tapaan).
static func _cloud_tex(v: int) -> ImageTexture:
	if _clouds.is_empty():
		for s in 3:
			var n := FastNoiseLite.new()
			n.seed = 17 + s * 31
			n.frequency = 0.045
			n.fractal_octaves = 4
			var img := Image.create(128, 128, true, Image.FORMAT_RGBA8)
			for y in 128:
				for x in 128:
					var d := Vector2(x - 63.5, y - 63.5).length() / 63.5
					var fall := clampf(1.0 - d, 0.0, 1.0)
					var nz := n.get_noise_2d(x, y) * 0.5 + 0.5
					var a := clampf(fall * 1.6 * (0.35 + nz * 1.1) - 0.08, 0.0, 1.0)
					var sh := 0.75 + 0.25 * nz  # sisäinen sävy: kohina näkyy myös värissä
					img.set_pixel(x, y, Color(sh, sh, sh, a))
			img.generate_mipmaps()
			_clouds.append(ImageTexture.create_from_image(img))
	return _clouds[v % _clouds.size()]


static func _soft_tex() -> GradientTexture2D:
	if _soft == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
		_soft = GradientTexture2D.new()
		_soft.gradient = g
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.width = 128
		_soft.height = 128
	return _soft


## Savu- ja tulipilvi: pehmeäreunainen billboard (säteittäinen häivytys), ei kova pallo. glow = tuli (itsevalaiseva).
func _puff(at: Vector3, col: Color, size: float, life: float, grow: float, vel: Vector3, glow := false) -> void:
	_fx(at, col, col, size, life, grow, vel, glow and col.a > 0.5 and col.r > 0.8, 0.0, false, col.a * (0.95 if glow else 0.85), false)


## Hiukkaspilvi (billboard): väri c0 -> c1 elinkaaren aikana, kasvu, nopeus ja vastus (drag 1/s). add = additiivinen (tuli),
## muuten tavallinen sekoitus (savu, multa). late = alfa pysyy pitkään ja hiipuu lopussa (tulipallo), muuten hiipuu alusta.
## alpha < 0: alfa c0:sta. cloud = kohinareunainen pilvitekstuuri (pehmeä pallo, jos false).
func _fx(at: Vector3, c0: Color, c1: Color, size: float, life: float, grow: float, vel: Vector3, add := false, drag := 0.0,
		late := false, alpha := -1.0, cloud := true) -> void:
	var col := c0
	var a0 := alpha if alpha >= 0.0 else (c0.a if c0.a > 0.0 else 0.85)
	var glow := add
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 2.0)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, a0)
	m.albedo_texture = _cloud_tex(rng.randi() % 3) if cloud else _soft_tex()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_receive_shadows = true
	if glow:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	mi.rotation.z = rng.randf() * TAU
	mi.scale = Vector3.ONE * size
	_stage.add_child(mi)
	_puffs.append([mi, m, 0.0, life, grow, vel, size, a0, c0, c1, drag, late])


# --- Sarjan cutscene: maali, osumat ja tilasto ------------------------------------------------------------------

var _cut_id := 0
var _cut_shown := 0  # näytettyjä osumia


## Sarja (1–3 laukausta) on maassa: kamera vihollisryhmään, osumat yksi kerrallaan (multa ja savu, kaatuvat pahvihahmot),
## lopuksi tilasto. E tai Esc ohittaa (kaikki osumat heti ja tilasto).
func _start_cutscene() -> void:
	if _done or phase != "ammunta":
		return
	_obs_sarja = ""
	_obs_korjaus = ""
	phase = "cutscene"
	_cut_id += 1
	_cut_shown = 0
	_cut_stats = ""
	_cut_t = 0.0
	_bubbles.clear()
	_note_t = 0.0
	_set_cam("maali")
	var id := _cut_id
	for i in _series.size():
		_after(0.9 + i * 1.7, func() -> void:
			if id == _cut_id:
				_reveal(i))
	_after(0.9 + _series.size() * 1.7 + 0.3, func() -> void:
		if id == _cut_id:
			_cut_summary())
	_after(0.9 + _series.size() * 1.7 + 4.3, func() -> void:
		if id == _cut_id:
			_end_cutscene())


func skip_cutscene() -> void:
	if phase != "cutscene":
		return
	for i in range(_cut_shown, _series.size()):
		_reveal(i)
	# Sirpaleet kaatavat kohteita vasta maahan osuessaan: lasketaan lento loppuun ennen yhteenvetoa, ettei ohitus
	# muuta tulosta (kaatuneet menisivät muuten seuraavan sarjan tiliin).
	for i in 90:
		_step_debris(1.0 / 30.0)
	_cut_summary()
	_end_cutscene()


## Osuma i näkyviin: multa- ja savupilvi, viivästynyt pamaus ja säteellä JOKKO_R olevat pahvihahmot kaatuvat.
func _reveal(i: int) -> void:
	if i < _cut_shown or i >= _series.size():
		return
	_cut_shown = i + 1
	var at: Vector3 = _series[i][0]
	_explosion(at)
	_shake = 0.5
	_after(0.3, func() -> void: Sfx.play("punch_heavy", -6.0, 0.35))
	for jk: Array in _jokot[target_i]:
		var n: Node3D = jk[0]
		if jk[1] or n.global_position.distance_to(at) > JOKKO_R:
			continue
		_topple(jk, at)


func fallen_count(ti: int) -> int:
	var n := 0
	for jk: Array in _jokot[ti]:
		if jk[1]:
			n += 1
	return n


## Sarjan tilasto: kaatuneet hahmot, osumien etäisyys ryhmän keskeltä ja suuntauksen osuus (osuma vs. käskyn mukainen piste).
## Suuntaajan suorituksen pisteisiin lisätään osumaosuus (0,7 × suuntaus + 30 × osumat käskyn pisteeseen).
func _cut_summary() -> void:
	if _cut_stats != "":
		return
	var tp := ground_at(TARGETS[target_i].s, TARGETS[target_i].r)
	var before := 0
	for e: Dictionary in _series_log:
		if e.target == target_i:
			before += int(e.fallen)
	var total := fallen_count(target_i)
	var nearest := INF
	var miss := 0.0
	for sr: Array in _series:
		nearest = minf(nearest, Vector2(sr[0].x - tp.x, sr[0].z - tp.z).length())
		miss += Vector2(sr[0].x - sr[1].x, sr[0].z - sr[1].z).length()
	miss /= maxf(1.0, _series.size())
	var acc := _acc_now if role == "suuntaaja" else (100.0 if not _misread else 0.0)
	var entry := {"target": target_i, "rounds": _series.size(), "fallen": total - before, "total": total, "of": JOKOT.size(),
		"nearest": nearest, "cmd_miss": miss, "acc": acc}
	_series_log.append(entry)
	_tahysta()
	if role == "suuntaaja" and not _layings.is_empty():
		var l: Dictionary = _layings[-1]
		var hitq := clampf(1.0 - miss / 15.0, 0.0, 1.0)
		l.pts = clampf(0.7 * float(l.lay_pts) + 30.0 * hitq, 0.0, 100.0)
		l["hitq"] = hitq
	_cut_stats = "Sarja: %d %s. Kaatui %d, maalissa kaatuneita yhteensä %d/%d. Lähin osuma %d m ryhmän keskeltä.\nSuuntaus: tarkkuus %d %%, osumat keskimäärin %.1f m käskyn mukaisesta pisteestä." % [
		_series.size(), "laukaus" if _series.size() == 1 else "laukausta", total - before, total, JOKOT.size(), int(nearest), int(acc), miss]
	print("KRH sarja maali %d: laukauksia %d, kaatui %d (yht. %d/%d), lähin %.1f m, käskystä %.1f m, tarkkuus %.0f %%" % [
		target_i + 1, _series.size(), total - before, total, JOKOT.size(), nearest, miss, acc])


func _end_cutscene() -> void:
	if phase != "cutscene":
		return
	_cut_id += 1
	_after_impacts()


## Osumien jälkeen: tehoammunta päättää maalin; maalialueella -> tehoammuntaan; muuten jatkokomento (haarukointi).
func _after_impacts() -> void:
	if _done:
		return
	phase = "havainto"
	var t: Dictionary = TARGETS[target_i]
	var tp := ground_at(t.s, t.r)
	var dist := INF
	for sr: Array in _series:
		dist = minf(dist, Vector2(sr[0].x - tp.x, sr[0].z - tp.z).length())
	_narrate("Havainto: " + _last_obs, 4.0)
	if _teho:
		_after(1.5, func() -> void:
			_say("johtaja" if role == "suuntaaja" else "valvoja", "TULI SEIS, TEHTÄVÄ PÄÄTTYI. Maali on pelästytetty, jos ei muuta.", 3.5)
			_end_target(false))
		return
	if dist <= HIT_R:
		_hit = true
		_after(1.2, func() -> void:
			_say("valvoja" if role == "johtaja" else "johtaja", "Maalissa! Nyt tehoammunta: kaks tai kolme kertaa lataa." if role == "johtaja" else "Maalissa! Tehoammunta tulee.", 3.0)
			_cmd_new = false
			_begin_command())
		return
	if _shots >= MAX_SHOTS:
		_after(1.2, func() -> void:
			_say("valvoja", "Kranaatit loppu tälle maalille. Ei se kranaatti siitä parane, että sitä katellaan.", 3.5)
			_end_target(true))
		return
	_after(1.4, func() -> void:
		_cmd_new = false
		_begin_command()
		if role == "johtaja":
			_narrate("Korjaus: TULIKOMENTOJA, uusi sivu ja/tai koro (panos vain, jos vaihtuu), lataa ja TULTA. " + _last_obs, 6.0))


func _end_target(out: bool) -> void:
	var t: Dictionary = TARGETS[target_i]
	if role == "johtaja":
		var adj := maxi(0, _shots - (_rounds if _teho else 0))
		var fallen := float(fallen_count(target_i)) / JOKOT.size()
		var pts := 100.0 - 15.0 * maxf(0.0, adj - 2.0) - 6.0 * _order_err - 0.4 * maxf(0.0, _tt - t.par) - 12.0 * _bad_shots - (25.0 if out else 0.0) \
			- 20.0 * maxf(0.0, 0.6 - fallen)
		_results.append({"shots": _shots, "time": _tt, "pts": clampf(pts, 0.0, 100.0), "out": out, "fallen": fallen_count(target_i)})
	else:
		_results.append({"shots": _shots, "time": _tt, "pts": 0.0, "out": out, "fallen": fallen_count(target_i)})
	print("KRH maali %d valmis: laukauksia %d, aika %.0f s, järjestysvirheitä %d%s" % [target_i + 1, _shots, _tt, _order_err, ", ammukset loppu" if out else ""])
	target_i += 1
	if target_i >= TARGETS.size():
		_after(2.0, _start_loppuruotu)
	else:
		_after(2.0, _start_ruotu)


func score() -> float:
	var list: Array = []
	if role == "suuntaaja":
		for l in _layings:
			list.append(l.pts)
	else:
		for r in _results:
			list.append(r.pts)
	if list.is_empty():
		return 0.0
	var s := 0.0
	for v in list:
		s += v
	return s / list.size()


func grade() -> String:
	if _rike != "":
		return "Hylätty"
	var s := score()
	return "Kiitettävä" if s >= 85.0 else "Hyvä" if s >= 65.0 else "Tyydyttävä" if s >= 45.0 else "Uusinta ensi kertauksessa"


const COMMENTS := {
	"Kiitettävä": "Ei moitittavaa. Kainuussa osataan muutakin kuin odottaa bussia.",
	"Hyvä": "Hyvä! Ensi kertauksessa vähän ripeämmin, niin kerkiää hernekeitolle ensimmäisenä.",
	"Tyydyttävä": "Tyydyttävä. Rinne on vielä pystyssä, ja niin oot säkin.",
	"Uusinta ensi kertauksessa": "Uusintaan. Ei se mitään, ensi kerralla on taas kypärä päässä ja sama rinne odottaa.",
	"Hylätty": "Ammunta hylätty. Turvallisuus ensin, sitten vasta paukut.",
}


func _show_result() -> void:
	phase = "tulos"
	_note_t = 0.0  # ruodun kerrontalaatikko pois tulosruudun alta
	_set_cam("wide")
	_people.valvoja.position = Vector3(-1.4, 0, 2.2)
	_people.valvoja.rotation.y = 0.5
	_bubbles.clear()  # vääpelin kommentti tulosruudussa
	print("KRH tulos: rooli %s, arvosana %s, pisteet %.0f" % [role, grade(), score()])
	Sfx.play("win_small" if grade() != "Uusinta ensi kertauksessa" else "lose", -4.0)


func _rikos(why: String) -> void:
	if _done or phase in ["rike", "tulos"]:
		return
	_rike = why
	phase = "rike"
	_note_t = 0.0
	_seq.clear()
	_flying.clear()
	_laying = false
	Sfx.play("alert", -2.0, 0.9)
	_shake = 0.4
	_people.valvoja.position = SPOTS[role][0] + Vector3(-0.9, 0, 1.3)
	_people.valvoja.rotation.y = 0.6
	_people.valvoja.play("Idle_Talking", 0.2)
	var line := "Kuka käski lataamaan? Täällä ei ladata omasta päästä!" if why.begins_with("Lataus") else \
		"Suojaimet päähän! Korvat on sulla vain kaks, eikä varusvarastossa oo uusia." if why.contains("kuulosuoj") else \
		"Turvakulma on punainen syystä! Rinteen takana on Kuhmon tie ja mustikkamättäät."
	_say("valvoja", line, 99.0)
	_set_cam("rike")
	print("KRH RIKE: " + why)


func _finish(quit: bool) -> void:
	if _done:
		return
	_done = true
	var g := grade()
	finished.emit({"quit": quit, "rike": _rike, "role": role, "grade": g, "score": score(), "mitali": _mitali,
		"pass": not quit and _rike == "" and phase == "tulos" and g in ["Kiitettävä", "Hyvä", "Tyydyttävä"],
		"completed": not quit and phase == "tulos"})
	queue_free()


# --- Ruotu: harjoituksen johto puhuttaa ryhmän -------------------------------------------------------------------
## Jokaisen tulitehtävän jälkeen ryhmä menee riviin ja vääpeli sanoo sanottavansa; kolmannen jälkeen loppuruotu, jossa
## hyvin mennyt harjoitus palkitaan mitalilla (johtamisesta tai suuntaamisesta) ja huono päättyy huutoon. Ennen tässä
## oli kiikarinäkymä seuraavaan maaliin, mutta ampuma-alueen kyltti osui näkölinjalle eikä maalia näkynyt.
## Rivi on hiekkasäkkirenkaan (r 3,1 m) takana avoimella kankaalla: maa on tasainen (_h = 0 alle 30 m:n päässä),
## lähin puu on 14 m:n päässä ja kuorma-auto on toisella puolella (-9, 9). Hahmojen etusuunta on -Z, joten rivi
## kääntyy PI (kasvot +Z, vääpeliin päin) ja vääpeli 0 (kasvot riviin päin).
const RUOTU_Z := 5.2
const RUOTU_DX := 0.95  # väli rivissä (m)
const RUOTU_VALVOJA := Vector3(0.0, 0.0, 7.6)  # vääpeli rivin edessä
const RUOTU_LAHELLA := 1.15  # loppuruodussa vääpeli astuu näin lähelle pelaajaa (z-ero)
const MITALI_RAJA := "Hyvä"  # tästä arvosanasta ylöspäin mitali, muuten huutia
## Mitalin paikka rintakehän pinnalla (Looks._align_chest -kehys, sama kuin maastopuvun rintataskuilla): hahmon vasen
## rinnus taskujen yläpuolella. Hahmon vasen on -X ja rinnan etupuoli -Z.
const MITALI_AT := Vector3(-0.085, 0.052, -0.016)
const MITALI_GAP := 0.85  # vääpeli ylettyy kiinnittämään mitalin tältä etäisyydeltä
var _ruotu_id := 0
var _mitali := ""  # "johtaminen" tai "suuntaus", kun mitali on annettu


## Rivin järjestys vasemmalta oikealle: pelaaja oikeaan reunaan, jotta vääpeli päätyy loppuruodussa hänen eteensä.
func _ruotu_order() -> Array:
	var other := "johtaja" if role == "suuntaaja" else "suuntaaja"
	return ["ammusmies", "lataaja", other, role]


func _ruotu_x(i: int, n: int) -> float:
	return (i - (n - 1) * 0.5) * RUOTU_DX


## Ryhmä riviin: IK ja kädet irti heittimestä, kaikki seisomaan, johtajan kiikari pois silmiltä.
func _line_up() -> void:
	var order := _ruotu_order()
	for i in order.size():
		var ch: Node3D = _people.get(order[i])
		if ch == null:
			continue
		_release_hands(ch)
		ch.position = Vector3(_ruotu_x(i, order.size()), 0.0, RUOTU_Z)
		ch.rotation.y = PI
		ch.play("Idle", 0.3)
	var v: Node3D = _people.get("valvoja")
	if v != null:
		_release_hands(v)
		v.position = RUOTU_VALVOJA
		v.rotation.y = 0.0
		v.play("Idle", 0.3)
	var jo: Node3D = _people.get("johtaja")
	if jo != null and jo.has_meta("kiikari"):
		(jo.get_meta("kiikari") as Node3D).visible = false


func _release_hands(ch: Node3D) -> void:
	ch.clear_ik()
	for lr in ["_l", "_r"]:
		hand_goal.erase(String(ch.get_meta("rooli", ch.name)) + lr)
		ch.set_open_hand(lr, 0.0)


## Takaisin heittimen ääreen seuraavaa tulitehtävää varten.
func _to_posts() -> void:
	for r: String in SPOTS:
		var ch: Node3D = _people.get(r)
		if ch == null:
			continue
		ch.position = SPOTS[r][0]
		ch.rotation.y = SPOTS[r][1]
		if r == "lataaja":
			_kneel(ch)
		else:
			ch.play(_idle_anim(r), 0.3)
	var jo: Node3D = _people.get("johtaja")
	if jo != null and jo.has_meta("kiikari"):
		(jo.get_meta("kiikari") as Node3D).visible = true


## Juuri päättyneen tulitehtävän pisteet: johtajalla maalin pisteet, suuntaajalla viimeisin suuntaus.
func _last_pts() -> float:
	if role == "suuntaaja":
		return _layings[-1].pts if not _layings.is_empty() else 0.0
	return _results[-1].pts if not _results.is_empty() else 0.0


## Rivin ja vääpelin pisteet kameran rajaukseen (jalat ja päälaki).
func _ruotu_points(only: Array = []) -> Array:
	var pts: Array = []
	for r: String in (only if not only.is_empty() else _ruotu_order() + ["valvoja"]):
		var ch: Node3D = _people.get(r)
		if ch == null:
			continue
		pts.append(ch.global_position)
		pts.append(ch.global_position + Vector3(0, 1.95, 0))
	return pts


## Ruotu tulitehtävien välissä: rivi, vääpelin kommentti ja jatko seuraavaan maaliin (E ohittaa).
func _start_ruotu() -> void:
	if _done:
		return
	phase = "ruotu"
	_ruotu_id += 1
	_bubbles.clear()
	_note_t = 0.0
	_line_up()
	_set_cam("ruotu")
	var pts := _last_pts()
	var res: Dictionary = _results[-1] if not _results.is_empty() else {}
	var kaatui := int(res.get("fallen", 0))
	var line := ""
	if pts >= 75.0:
		line = "Tulitehtävä %d suoritettu. Kaatui %d/%d. Noin se tehdään, pojat." % [target_i, kaatui, JOKOT.size()]
	elif pts >= 45.0:
		line = "Tulitehtävä %d suoritettu. Kaatui %d/%d. Menee, mutta ei kehuta vielä." % [target_i, kaatui, JOKOT.size()]
	else:
		line = "Tulitehtävä %d... kaatui %d/%d. Ryhdistäytykää, tämä ei ole kalastusretki!" % [target_i, kaatui, JOKOT.size()]
	_say("valvoja", line, 99.0)
	_narrate("Ruotu: vääpeli puhuttaa ryhmän tulitehtävien välissä.", 99.0)
	var id := _ruotu_id
	_after(5.0, func() -> void:
		if id == _ruotu_id and phase == "ruotu":
			_end_ruotu())


func _end_ruotu() -> void:
	if phase != "ruotu" or _done:
		return
	_ruotu_id += 1
	_bubbles.clear()
	_note_t = 0.0
	_to_posts()
	_start_target()


# --- Loppuruotu: mitali tai huuti --------------------------------------------------------------------------------

## Harjoituksen päätös: ryhmä riviin, vääpeli astuu pelaajan eteen ja joko kiinnittää mitalin rintaan (arvosana
## vähintään MITALI_RAJA) tai huutaa niin että tukka pölisee. Lopuksi tulosruutu (_show_result). E ohittaa.
func _start_loppuruotu() -> void:
	if _done:
		return
	phase = "loppuruotu"
	_ruotu_id += 1
	_bubbles.clear()
	_note_t = 0.0
	_line_up()
	_set_cam("ruotu")
	var id := _ruotu_id
	var hyva := grade() in ["Kiitettävä", MITALI_RAJA]
	_say("valvoja", "Harjoitus päättynyt! Jokko riviin, katse eteen.", 4.0)
	_narrate("Loppuruotu: harjoituksen johto puhuttaa heitinryhmän.", 99.0)
	_after(2.6, func() -> void:
		if id != _ruotu_id:
			return
		_valvoja_pelaajan_eteen()
		_set_cam("ruotu_lahi")
		if hyva:
			_mitali_seremonia(id)
		else:
			_huuti(id))


## Vääpeli astuu rivin eteen pelaajan kohdalle, kasvot pelaajaan.
func _valvoja_pelaajan_eteen(gap := 1.9) -> void:
	var v: Node3D = _people.get("valvoja")
	var me: Node3D = _people.get(role)
	if v == null or me == null:
		return
	v.position = me.position + Vector3(0, 0, gap)
	v.rotation.y = 0.0
	v.play("Idle_Talking", 0.3)


func _mitali_seremonia(id: int) -> void:
	_mitali = "johtaminen" if role == "johtaja" else "suuntaus"
	_say("valvoja", "Reserviläinen! Kertausharjoitus %s. Mitali %s." % [grade().to_lower(),
		"heittimen johtamisesta" if role == "johtaja" else "heittimen suuntaamisesta"], 6.0)
	_after(1.8, func() -> void:
		if id != _ruotu_id:
			return
		_valvoja_pelaajan_eteen(MITALI_GAP)  # kädenmitan päähän, muuten mitalia ei ylettyisi kiinnittämään
		var v: Node3D = _people.get("valvoja")
		if v != null:
			v.play("Interact", 0.2)
		_kiinnita_mitali()
		Sfx.play("win_small", -3.0))
	_after(2.2, func() -> void:  # mitali on suoristettu rinnan pinnalle: rajaus sen paikan mukaan
		if id == _ruotu_id:
			_set_cam("ruotu_mitali"))
	_after(4.4, func() -> void:
		if id != _ruotu_id:
			return
		_valvoja_pelaajan_eteen()
		_set_cam("ruotu_lahi")
		_say("valvoja", "Kainuun prikaati kiittää. Hernekeittoa on, ja sinä saat ottaa ensimmäisenä.", 5.0))
	_after(8.0, func() -> void:
		if id == _ruotu_id:
			_show_result())


## Huuti: vääpeli astuu kiinni pelaajaan, huutaa isoilla kirjaimilla, kamera tärisee ja sylki lentää.
func _huuti(id: int) -> void:
	var huudot := [
		"MITÄ TÄMÄ OLI, RESERVILÄINEN?!",
		"MINÄ EN KUULE! KOVEMPAA!",
		"RINNE ON YHÄ PYSTYSSÄ JA NIIN OOT SÄKIN!",
	]
	_valvoja_pelaajan_eteen(RUOTU_LAHELLA)
	_set_cam("huuti")  # rajaus vasta kun vääpeli on astunut kiinni
	for i in huudot.size():
		_after(0.2 + i * 2.1, func() -> void:
			if id != _ruotu_id:
				return
			_say("valvoja", huudot[i], 2.4)
			_shake = 0.9
			Sfx.play("alert", -6.0, 1.3 + 0.1 * i)
			_sylki()
			var me: Node3D = _people.get(role)
			if me != null and i > 0:
				me.restart("Hit_Head", 0.08)  # pää nytkähtää joka huudosta (ensimmäisellä vielä ryhdissä)
			_after(0.9, func() -> void:
				if id == _ruotu_id and me != null and phase == "loppuruotu":
					me.play("Idle", 0.25)))
	_after(0.2 + huudot.size() * 2.1 + 1.6, func() -> void:
		if id != _ruotu_id:
			return
		var me: Node3D = _people.get(role)
		if me != null:
			me.play("Idle", 0.3)
		_set_cam("ruotu_lahi")
		_say("valvoja", "Ei mitalia tällä kertaa. Putki puhtaaksi ja ensi kertauksessa uudestaan.", 4.0))
	_after(0.2 + huudot.size() * 2.1 + 5.0, func() -> void:
		if id == _ruotu_id:
			_show_result())


## Sylkipisarat vääpelin suusta pelaajaa kohti (pienet vaaleat pilvet, lyhyt elinikä).
func _sylki() -> void:
	var v: Node3D = _people.get("valvoja")
	var me: Node3D = _people.get(role)
	if v == null or me == null:
		return
	var mouth := v.to_global(v.bone_position("Head")) + Vector3(0, 0.02, 0)
	var dir := (me.global_position + Vector3(0, 1.6, 0) - mouth).normalized()
	for i in 7:
		var spread := Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.08, 0.08), rng.randf_range(-0.12, 0.12))
		_puff(mouth + dir * 0.12, Color(0.95, 0.97, 1.0, 0.5), 0.018, 0.45, 1.6, (dir + spread) * rng.randf_range(0.9, 1.8))


## Mitali pelaajan rintaan: nauha ja pyöreä messinkimitali vasempaan rinnukseen (hahmon vasen = -X). Kiinnitetään
## rintarangan luuhun ja suoristetaan samalla tavalla kuin maastopuvun rintataskut (Looks._align_chest), jotta se
## pysyy rinnan pinnalla eikä käänny luun lepoasennon mukana.
func _kiinnita_mitali() -> void:
	var me: Node3D = _people.get(role)
	if me == null or me.has_meta("mitali"):
		return
	var root := Node3D.new()
	var chest := Node3D.new()
	root.add_child(chest)
	var ribbon := Color(0.12, 0.25, 0.6)
	B.mesh(chest, B.boxm(Vector3(0.044, 0.03, 0.006)), MITALI_AT + Vector3(0, 0.035, 0.002), ribbon)
	for sx in [-1.0, 1.0]:
		B.mesh(chest, B.boxm(Vector3(0.008, 0.031, 0.007)), MITALI_AT + Vector3(sx * 0.013, 0.035, 0.001), Color(0.92, 0.92, 0.9))
	var disc := B.mesh(chest, B.cyl(0.019, 0.019, 0.005, 16), MITALI_AT, Color(0.83, 0.68, 0.22))
	disc.rotation.x = PI / 2.0
	var rim := B.mesh(chest, B.cyl(0.021, 0.021, 0.003, 16), MITALI_AT + Vector3(0, 0, 0.002), Color(0.62, 0.48, 0.14))
	rim.rotation.x = PI / 2.0
	me.attach("spine_03", root, Vector3.ZERO)
	me.set_meta("mitali", root)
	chest.visible = false
	# Suoristus (sama kuin maastopuvun rintataskuilla) vasta seuraavilla ruuduilla: BoneAttachment3D saa muunnoksensa
	# vasta luuston päivityksessä, ja heti asetettu global_transform siirtyisi sen mukana pois rinnan pinnalta.
	_after(0.2, func() -> void:
		if is_instance_valid(me) and is_instance_valid(chest):
			Looks._align_chest(me, chest)
			_mitali_pinnalle(me, chest))


## Mitali rinnan pinnalle laskemalla, ei kiinteällä syvyydellä: Looks._align_chest antaa rintataskujen kehyksen, mutta
## hahmon paksuus vaihtelee (vatsa, koko), joten mitali jäi vartalon sisään. Etsitään paistetusta verkosta mitalin
## kohdalta uloin piste ja siirretään mitalia sen eteen.
func _mitali_pinnalle(me: Node3D, chest: Node3D) -> void:
	var pts := Pose.limb_points(me, _stage, ["spine_02", "spine_03"])
	if pts.is_empty():
		print("KRH mitali: ei paistettua verkkoa (headless?), syvyys laskematta")
		return
	var at := chest.to_global(MITALI_AT)
	var fwd := -me.global_basis.z.normalized()  # hahmon etusuunta
	var ulos := -INF
	for p: Vector3 in pts:
		var d := p - at
		var side := d - fwd * d.dot(fwd)
		if side.length() > 0.07:  # vain mitalin kohdalta, ei hartioista tai kyljestä
			continue
		ulos = maxf(ulos, d.dot(fwd))
	if ulos == -INF:
		print("KRH mitali: pintaa ei löytynyt mitalin kohdalta, syvyys laskematta")
		return
	chest.global_position += fwd * (ulos + 0.006)  # mitali kiinni kankaassa, ei kellu sen edessä
	print("KRH mitali: rinnan pinta %.3f m kehyksestä eteen, mitali siirretty %.3f m" % [ulos, ulos + 0.006])


## Rivin keskikohta rintakorkeudella (kameran katsepiste).
func _ruotu_keskus() -> Vector3:
	var order := _ruotu_order()
	var n := 0
	var sum := Vector3.ZERO
	for r: String in order + ["valvoja"]:
		var ch: Node3D = _people.get(r)
		if ch == null:
			continue
		sum += ch.global_position
		n += 1
	return (sum / maxf(1.0, n)) + Vector3(0, 1.15, 0)


## Hahmon pään korkeus (silmien taso) maailmassa.
func _ruotu_paa(r: String) -> Vector3:
	var ch: Node3D = _people.get(r)
	if ch == null:
		return Vector3(0, 1.6, RUOTU_Z)
	return ch.to_global(ch.bone_position("Head")) + Vector3(0, 0.06, 0)


## Pelaajan ja vääpelin pään välinen kohta (lähikuvan katsepiste).
func _ruotu_parin_keskus() -> Vector3:
	var me: Node3D = _people.get(role)
	var v: Node3D = _people.get("valvoja")
	if me == null or v == null:
		return _ruotu_keskus()
	return (me.global_position + v.global_position) * 0.5 + Vector3(0, 1.62, 0)  # päiden korkeus


## Vain päät ja hartiat: kahden kuva rajautuu tiukaksi, jolloin rivin muut (pelaajan takana) jäävät kuvan ulkopuolelle.
func _ruotu_parin_pisteet() -> Array:
	var pts: Array = []
	for r: String in [role, "valvoja"]:
		var ch: Node3D = _people.get(r)
		if ch == null:
			continue
		pts.append(ch.global_position + Vector3(0, 1.42, 0))
		pts.append(ch.global_position + Vector3(0, 1.9, 0))
	return pts


## Mitalin keskipiste maailmassa (kameran rajaus ja testi).
func _mitali_pos() -> Vector3:
	var me: Node3D = _people.get(role)
	if me == null or not me.has_meta("mitali"):
		return Vector3.ZERO
	return ((me.get_meta("mitali") as Node3D).get_child(0) as Node3D).to_global(MITALI_AT)


# --- Kamera ---------------------------------------------------------------------------------------------------

## Kamerakulmat. Rajaus lasketaan projisoimalla: _fit hakee etäisyyden, jolla kohteen pisteet täyttävät halutun osan
## ruudusta (kohde keskellä). Kiikari: johtajan silmästä maaliin, kapea kuvakulma (piiruasteikko ruudun päällä).
func _set_cam(mode: String) -> void:
	_cam_mode = mode
	match mode:
		"wide":
			_fit(Vector3(0.45, 0.8, 1.0), Vector3(-0.6, 0.7, 0.0), _crew_points() + _sign_pts(), 0.86, 46.0, true)
		"johtaja":
			_fit(Vector3(0.5, 0.75, 1.0), Vector3(-0.5, 0.7, -0.6), _heitin_points() + [Vector3(-1.5, 1.9, 1.4), Vector3(1.05, 0.0, 0.75)] + _sign_pts(), 0.8, 50.0, true)
		"suuntaaja":
			_fit_suuntaaja()
		"ruotu":  # koko rivi ja vääpeli sivusta vinosti, heitinasema rivin takana
			_fit(Vector3(1.0, 0.42, 0.75), _ruotu_keskus(), _ruotu_points(), 0.78, 42.0, true)
		"ruotu_lahi":  # pelaaja ja vääpeli kahden kuvassa: kamera rivin jatkeelta, jolloin muu rivi jää pelaajan taakse
			_fit(Vector3(1.0, 0.16, 0.06), _ruotu_parin_keskus(), _ruotu_parin_pisteet(), 0.86, 38.0, true)
		"huuti":  # olan yli: vääpelin pää etualalla oikealla, pelaajan kasvot keskellä
			var mh := _ruotu_paa(role)
			var vh := _ruotu_paa("valvoja")
			var taakse := (vh - mh).normalized()
			var sivu := taakse.cross(Vector3.UP).normalized()
			_cam_eye = vh + taakse * 0.26 + sivu * 0.52 + Vector3(0, 0.07, 0)
			_cam_look = mh
			_cam_fov = 42.0
		"ruotu_mitali":  # mitali rinnassa lähikuvassa: rinta osoittaa vääpeliin (+Z), kamera viistosti sen puolelta
			var mp := _mitali_pos()
			_fit(Vector3(1.0, 0.12, 0.8), mp, [mp + Vector3(0, 0.16, 0), mp - Vector3(0, 0.16, 0),
				mp + Vector3(0.16, 0, 0), mp - Vector3(0.16, 0, 0)], 0.8, 35.0, true)
		"lataus":
			var m := _muzzle()
			_fit(Vector3(-1.0, 0.3, 0.6), m + Vector3(0.15, -0.1, 0), [m + Vector3(0, 0.5, 0), m + Vector3(0, -0.9, 0), m + Vector3(0.6, 0, 0)], 0.6, 45.0)
		"rike":
			var p: Vector3 = _people.valvoja.position
			_fit(Vector3(0.6, 0.3, 1.0), p.lerp(SPOTS[role][0], 0.5) + Vector3(0, 1.1, 0), [p + Vector3(0, 1.9, 0), p, SPOTS[role][0]], 0.8, 45.0)
		"lento":
			pass
		"maali":
			# Cutscene: vihollisryhmä heittimen puolelta vinosti yläviistosta; rajaus hahmoista ja lähellä olevista osumista.
			var tp := ground_at(TARGETS[target_i].s, TARGETS[target_i].r)
			var to_h := Vector3(-tp.x, 0, -tp.z).normalized()
			# Viisto yläkulma (n. 35° sivuun ampumalinjasta, n. 35° ylhäältä): lyhyt tai pitkä sarja on heittimen
			# katsesuunnassa, ja matalalta kuvattuna se 50 m:n syvyys pakotti kameran kymmenien metrien päähän,
			# jolloin vihollisryhmä jäi pieneksi. Ylhäältä syvyys kääntyy ruudun pystysuunnaksi ja kuva pysyy lähempänä.
			var dir := to_h.rotated(Vector3.UP, 0.55) + Vector3(0, 0.7, 0)
			var pts: Array = []
			for jk: Array in _jokot[target_i]:
				var n: Node3D = jk[0]
				pts.append(n.global_position)
				pts.append(n.global_position + Vector3(0, 2.2, 0))
			var look := tp + Vector3(0, 1.0, 0)
			# Kaikki sarjan osumat mukaan rajaukseen (ennen vain alle 45 m päässä olevat, jolloin kauas mennyt
			# sarja jäi kokonaan kuvan ulkopuolelle). Yli MAALI_KAUKO:n osumat jätetään pois, ettei ryhmä kutistu
			# pisteeksi yhden hurjan ohilaukauksen takia.
			for sr: Array in _series:
				if Vector2(sr[0].x - tp.x, sr[0].z - tp.z).length() < MAALI_KAUKO:
					pts.append(sr[0])
					pts.append(sr[0] + Vector3(0, 2.0, 0))  # räjähdyksen korkeus
			# Katse koko joukon laatikon keskelle (ei painopisteeseen: kolme osumaa samassa kasassa vetäisi keskipisteen
			# sivuun, jolloin contain-rajaus venyttää kuvan kauas).
			var lo3 := pts[0] as Vector3
			var hi3 := lo3
			for q: Vector3 in pts:
				lo3 = Vector3(minf(lo3.x, q.x), minf(lo3.y, q.y), minf(lo3.z, q.z))
				hi3 = Vector3(maxf(hi3.x, q.x), maxf(hi3.y, q.y), maxf(hi3.z, q.z))
			look = (lo3 + hi3) * 0.5
			# Etäisyyshaku 12-160 m: ryhmä on n. 13 m leveä ja osumat voivat olla kymmenien metrien päässä, joten
			# vanha 15 m:n yläraja jätti kuvan liian lähelle. contain = false: mitta on koko joukon laatikko, ei
			# kaksinkertainen etäisyys ruudun keskeltä (se vei kuvan niin kauas, että hahmot olivat pisteitä).
			# contain = true katsepisteen ollessa joukon keskellä: takaa, että jokainen hahmo ja osuma on kuvassa,
			# vaikka perspektiivi siirtäisi laatikon keskikohtaa. 0,85 jättää reunoille marginaalin.
			var d := _fit_tiukka(dir, (lo3 + hi3) * 0.5, pts, 0.8, 40.0, 14.0, 220.0)
			print("KRH maalikuva: maali %d, %d pistettä, etäisyys %.0f m, laatikko %.0f x %.0f x %.0f m" % [target_i + 1,
				pts.size(), d, hi3.x - lo3.x, hi3.y - lo3.y, hi3.z - lo3.z])


## Kameran paikka lasketaan suoraan: pienin etäisyys, jolla kaikki pts mahtuvat kuvaan, ja katsepiste keskitetään
## sivu- ja pystysuunnassa. Iteroiva _fit osaa siirtää kameraa vain katseakselilla, joten viistossa kuvassa joukko jäi
## ruudun kulmaan ja kamera peruutti kauas kattamaan tyhjää maata.
## Kameran kehyksessä piste p: s = etäisyys katseakselilla, x = sivu, y = korkeus. Kun kamera on etäisyydellä d ja
## sivussa (a, b), pisteen ruutukoordinaatit ovat (x - a) / (s + d) ja (y - b) / (s + d); nämä pitää mahtua
## kuvakulman tangentteihin. Kullekin d:lle sallittu a on väli [max(x - th(s+d)), min(x + th(s+d))]: jos väli on
## olemassa, d kelpaa, ja a otetaan sen keskeltä. Palauttaa valitun etäisyyden.
func _fit_tiukka(dir: Vector3, origo: Vector3, pts: Array, frac: float, fov: float, lahin: float, kauin: float) -> float:
	var koko := Vector2(_vp.size) if _vp.size.x > 10 else Vector2(1280, 720)
	var f := -dir.normalized()
	var oikea := f.cross(Vector3.UP).normalized()
	if oikea.length() < 0.5:
		oikea = Vector3.RIGHT
	var yla := oikea.cross(f).normalized()
	var tv := tan(deg_to_rad(fov) * 0.5) * frac
	var th := tv * koko.x / koko.y
	var sl := PackedFloat32Array()
	var xl := PackedFloat32Array()
	var yl := PackedFloat32Array()
	for p: Vector3 in pts:
		var v: Vector3 = p - origo
		sl.append(v.dot(f))
		xl.append(v.dot(oikea))
		yl.append(v.dot(yla))
	var paras := kauin
	var pa := 0.0
	var pb := 0.0
	for i in 80:
		var d: float = lahin + (kauin - lahin) * i / 79.0
		var a_lo := -INF
		var a_hi := INF
		var b_lo := -INF
		var b_hi := INF
		var kelpaa := true
		for j in sl.size():
			var z: float = sl[j] + d
			if z < 1.0:  # piste kameran takana tai kiinni linssissä
				kelpaa = false
				break
			a_lo = maxf(a_lo, xl[j] - th * z)
			a_hi = minf(a_hi, xl[j] + th * z)
			b_lo = maxf(b_lo, yl[j] - tv * z)
			b_hi = minf(b_hi, yl[j] + tv * z)
		if kelpaa and a_lo <= a_hi and b_lo <= b_hi:
			paras = d
			pa = (a_lo + a_hi) * 0.5
			pb = (b_lo + b_hi) * 0.5
			break
	_cam_fov = fov
	_cam_look = origo + oikea * pa + yla * pb
	_cam_eye = _cam_look - f * paras
	return paras


## Kamera suunnasta dir (katsepisteestä poispäin) etäisyydelle, jolla pts:n projisoitu korkeus tai leveys on frac ruudusta.
## contain: mitta keskipisteestä (kaikki pisteet kuvassa, vaikka ne eivät ole symmetrisesti katsepisteen ympärillä).
func _fit(dir: Vector3, look: Vector3, pts: Array, frac: float, fov: float, contain := false, lahin := 0.6, kauin := 15.35) -> void:
	var size := Vector2(_vp.size) if _vp.size.x > 10 else Vector2(1280, 720)
	_cam.fov = fov
	var best := lahin
	var best_err := INF
	var askel := (kauin - lahin) / 59.0
	for i in 60:
		var dist := lahin + i * askel
		var eye := look + dir.normalized() * dist
		_cam.look_at_from_position(eye, look)
		var lo := Vector2(INF, INF)
		var hi := -lo
		var behind := false
		for p: Vector3 in pts:
			if _cam.is_position_behind(p):
				behind = true
				break
			var q := _cam.unproject_position(p)
			lo = lo.min(q)
			hi = hi.max(q)
		if behind:
			continue
		var ext := maxf((hi.y - lo.y) / size.y, (hi.x - lo.x) / size.x)
		if contain:
			var c := size * 0.5
			ext = maxf(maxf(c.x - lo.x, hi.x - c.x) * 2.0 / size.x, maxf(c.y - lo.y, hi.y - c.y) * 2.0 / size.y)
		var err := absf(ext - frac)
		if err < best_err:
			best_err = err
			best = dist
	_cam_eye = look + dir.normalized() * best
	_cam_look = look
	_cam_fov = fov


## Suuntaajan kuva: ruuvit, suuntain ja suuntaajan kädet näkyvät. Kamerasuunta valitaan ehdokkaista (lähinnä perussuuntaa
## vasemmalta edestä), joissa suuntaajan kypärä ja hartiat (pallot pään ja rintakehän luiden ympärillä) eivät ole minkään
## kohdepisteen näkölinjalla; rajaus _fit:llä.
func suuntaaja_targets() -> Array:
	var ch: Node3D = _people.get("suuntaaja")
	var pts: Array = [_heitin.to_global(_heitin.get_meta("suuntaruuvi", Vector3.ZERO)),
		_heitin.to_global(_heitin.get_meta("korotusruuvi", Vector3.ZERO)), _heitin.to_global(_heitin.get_meta("suuntain", Vector3.ZERO))]
	if ch != null:
		for b in ["hand_l", "hand_r"]:
			pts.append(ch.to_global(ch.bone_position(b)))
	return pts


## Suuntaajan pään ja hartioiden peittopallot [keskipiste, säde] (kamera ei saa katsoa kohteita niiden läpi).
func suuntaaja_blockers() -> Array:
	var ch: Node3D = _people.get("suuntaaja")
	if ch == null:
		return []
	return [[ch.to_global(ch.bone_position("Head")) + Vector3(0, 0.08, 0), 0.2], [ch.to_global(ch.bone_position("spine_03")), 0.24]]


## Peittääkö jokin pallo näkölinjan silmästä pisteeseen (pallon pinta alle säteen janasta).
static func line_blocked(eye: Vector3, pts: Array, blockers: Array) -> bool:
	for p: Vector3 in pts:
		for b: Array in blockers:
			var q := Geometry3D.get_closest_point_to_segment(b[0], eye, p)
			if q.distance_to(b[0]) < b[1] and q.distance_to(p) > 0.05:
				return true
	return false


func _fit_suuntaaja() -> void:
	var c := _heitin.to_global(_heitin.get_meta("suuntaruuvi", Vector3.ZERO))
	var look := c + Vector3(0.06, -0.04, 0.0)
	var frame := [c + Vector3(0, -0.3, 0), c + Vector3(0, 0.25, 0), c + Vector3(0.3, 0, 0), c + Vector3(-0.3, 0, 0)]
	var targets := suuntaaja_targets()
	var blockers := suuntaaja_blockers()
	var base := Vector3(-0.7, 0.55, -0.85)
	var best_cost := INF
	var best := base
	for yi in range(-8, 9):
		for up in [0.55, 0.8, 1.1, 1.5, 2.0]:
			var d := Vector3(base.x, 0, base.z).rotated(Vector3.UP, yi * 0.15)
			d.y = up
			_fit(d, look, frame, 0.45, 42.0)
			if line_blocked(_cam_eye, targets, blockers):
				continue
			var cost := absf(yi) * 0.15 + absf(up - base.y)
			if cost < best_cost:
				best_cost = cost
				best = d
	_fit(best, look, frame, 0.45, 42.0)
	print("KRH suuntaajan kamera: suunta %s (peittämätön: %s)" % [best.snapped(Vector3.ONE * 0.01), best_cost < INF])


## Ampuma-alueen kyltti seisoo heitinaseman vasemmalla edessä ampumasektorin ulkopuolella (SIGN_AT), levy kohti yleis- ja
## johtajakameran keskisuuntaa. Kameroiden rajaus lasketaan niin, että levyn kulmat kuuluvat rajattaviin pisteisiin
## (_set_cam wide ja johtaja: sign_corners), joten levy on aina kokonaan kuvassa; testi tarkistaa kulmat projisoimalla.
## (Aiempi haku kiinteisiin kameroihin ei löytänyt yhtään paikkaa, jossa levy mahtuisi yleiskuvaan: V-40.)
const SIGN_AT := Vector3(-3.4, 0, -4.6)


func _place_sign() -> void:
	_sign_root.position = SIGN_AT
	var to := Vector3.ZERO
	for m: String in ["wide", "johtaja"]:
		_set_cam(m)
		to += (_cam_eye - SIGN_AT).normalized()
	_sign_root.rotation.y = atan2(to.x, to.z)
	print("KRH kyltti: paikka %s, kääntö %.0f°" % [SIGN_AT, rad_to_deg(_sign_root.rotation.y)])


## Ampuma-alueen kyltin levyn neljä kulmaa (maailma), kun kyltin jalka on p ja kääntö bs.
func sign_corners_at(p: Vector3, bs: Basis) -> Array:
	var w: float = _sign_plate.get_meta("width") * 0.5
	var h: float = _sign_plate.get_meta("height") * 0.5
	var out: Array = []
	for c: Vector2 in [Vector2(-w, -h), Vector2(w, -h), Vector2(w, h), Vector2(-w, h)]:
		out.append(p + bs * Vector3(c.x, SIGN_Y + c.y, 0.0))
	return out


## Kyltin levyn kulmat nykyisessä paikassa (testi: kulmat kuvassa).
func sign_corners() -> Array:
	return sign_corners_at(_sign_root.global_position, _sign_root.global_basis)


## Kyltin levyn kulmat kameran rajaukseen (ennen kuin kyltti on paikallaan: ei pisteitä).
func _sign_pts() -> Array:
	return sign_corners() if _sign_root != null and _sign_root.position != Vector3.ZERO else []


func _heitin_points() -> Array:
	var pts: Array = [_heitin.to_global(PIVOT), _muzzle()]
	for f: Vector3 in FEET:
		pts.append(_heitin.to_global(f))
	return pts


func _crew_points() -> Array:
	var pts: Array = _heitin_points()
	for r: String in ["suuntaaja", "lataaja", "ammusmies", "johtaja"]:
		var p: Vector3 = SPOTS[r][0]
		pts.append(p)
		pts.append(p + Vector3(0, 1.9, 0))
	pts.append(SPOTS.valvoja[0] + Vector3(0, 1.9, 0))
	pts.append(SPOTS.pelaaja[0] + Vector3(0, 1.9, 0))
	return pts


## Suuntaajan oma näkymä: pelaaja katsoo suuntaimen läpi (FPS), kuva = kollimaattorin kamera koko ruudulla.
func _sight_view() -> bool:
	return role == "suuntaaja" and phase in ["suuntaus", "kasky"] and not _done


func _update_cam(delta: float) -> void:
	if _sight_view():
		_cam.near = 0.3  # oma kypärä ja suuntain pois edestä
		_cam.fov = SCOPE_FOV
		# Kollimaattori on kallistettu niin, että laatan keskusta (pallot, 1 m maasta 20 m päässä) osuu vaakaristikkoon.
		var pitch := atan2(LAATTA_Y - _scope_eye.y, LAATTA_D)
		_cam.global_transform = Transform3D(Basis.from_euler(Vector3(pitch, scope_yaw(), 0.0)), _scope_eye + _stage.global_position)
		return
	_cam.near = 0.05
	if _kiikari_hold:
		_cam.fov = 4.5
		_cam.look_at_from_position(KIIKARI_EYE, ground_at(TARGETS[target_i].s, TARGETS[target_i].r) + Vector3(0, 1.5, 0))
		return
	if _cam_mode == "lento" and not _flying.is_empty():
		# Sivulta läheltä (kranaatti n. 150 px pitkä, savuvana takana); takaa 6 m:stä näkyi vain pieni pyrstö.
		var n: Node3D = _flying[-1][0]
		var p := n.global_position + n.global_basis.y * 0.2
		var fd := n.global_basis.y
		var hz := Vector3(fd.x, 0, fd.z)
		hz = hz.normalized() if hz.length() > 0.01 else Vector3.FORWARD
		var eye := p + hz.cross(Vector3.UP) * 2.4 - hz * 1.3 + Vector3(0, 0.45, 0)
		_cam.fov = 40.0
		_cam.look_at_from_position(eye, p + hz * 0.3)
		return
	var jolt := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _shake * 0.03
	_cam.fov = _cam_fov
	_cam.look_at_from_position(_cam_eye + jolt, _cam_look)


# --- Ruutu ----------------------------------------------------------------------------------------------------

func _update_hint() -> void:
	var muff := "%s kuulosuojaimet %s" % [Settings.cap("bell"), "pois" if _wear_muffs else "päähän"]
	var quit := "%s %s" % [Settings.cap("mount"), "alusta" if alone else "lopeta"]
	var t := ""
	match phase:
		"varustus":
			t = "%s jatka   %s   %s" % [Settings.cap("interact"), muff, quit]
		"rooli":
			t = "%s [1/2] valitse   %s valitse rooli   %s" % [Settings.pair("forward", "back"), Settings.cap("interact"), quit]
		"pystytys":
			t = ("%s tasaa kuplat   %s   %s" % [Settings.cap("interact"), muff, quit]) if _parts_shown >= 5 else "%s   %s" % [muff, quit]
		"havainto_info":
			t = "%s komentoon   %s   %s" % [Settings.cap("interact"), muff, quit]
		"kasky", "havainto", "ammunta":
			if role == "johtaja":
				t = "%s [1–0] komento   %s luku ±10 (panos ±1)   %s ±1   %s suunnan satoja ±1   %s anna   %s kiikari   %s   %s" % [
					Settings.pair("forward", "back"), Settings.pair("left", "right"), Settings.cap("sprint"), Settings.pair("punch", "kick"),
					Settings.cap("interact"), Settings.cap("jump"), muff, quit]
			else:
				t = "%s toista komento   %s   %s" % [Settings.cap("interact"), muff, quit]
		"suuntaus":
			t = ["←→ sivu  ↑↓ koro   %s nopea   %s seuraava   %s", "←→ käännä putkea   %s hidas   %s seuraava   %s", "kupla keskelle: ↑↓ koro  ←→ sivu   %s hidas   %s VALMIS   %s"][_lay_step] % [
				Settings.cap("sprint"), Settings.cap("interact"), quit]
		"cutscene", "ruotu", "loppuruotu":
			t = "%s / Esc ohita" % Settings.cap("interact")
		"tulos", "rike":
			t = "%s %s" % [Settings.cap("interact"), "uusi harjoitus" if alone else "takaisin heitinpaikalle"]
	_keys.set_text(t)


func _size() -> Vector2:
	return _view.size if _view.size.x > 10.0 else Vector2(1280, 720)


func _draw_ui() -> void:
	var s := _size()
	var k := s.y / 720.0
	if _kiikari_hold:
		_draw_binoculars(s, k)
	_bubble_rects.clear()
	if _note_t > 0.0 and _note != "":  # kerrontalaatikko samoin mitoin kuin _draw_box piirtää sen
		var nw := s.x - 280.0 * k - (410.0 * k if _panel_shown() else 280.0 * k)
		var nl := _wrap_lines(_note, nw - 32 * k, int(19 * k)).size()
		_bubble_rects.append(Rect2(280.0 * k, 0, nw, 14 * k + (nl * 19 * 1.3 + 22) * k))
	if role != "" and phase in ["havainto_info", "kasky", "ammunta", "havainto", "suuntaus"]:
		_bubble_rects.append(Rect2(0, 0, 270.0 * k, 130.0 * k))  # tilanneruutu
	if not _kiikari_hold and _cam_mode in ["wide", "johtaja", "lataus", "rike"]:
		var sr := Rect2()  # kupla ei ampuma-alueen kyltin päälle
		var n_on := 0
		for c: Vector3 in sign_corners():
			if _cam.is_position_behind(c):
				continue
			var q := _cam.unproject_position(c) * (s / Vector2(_vp.size))
			sr = Rect2(q, Vector2.ZERO) if n_on == 0 else sr.expand(q)
			n_on += 1
		if n_on == 4 and Rect2(Vector2.ZERO, s).intersects(sr):
			_bubble_rects.append(sr)
	for b in _bubbles:
		_draw_bubble(b[0], b[1], s, k)
	if phase == "rooli":
		_draw_roles(s, k)
	if role != "" and phase in ["havainto_info", "kasky", "ammunta", "havainto", "suuntaus"]:
		_draw_status(s, k)
		if role == "johtaja" and phase in ["kasky", "havainto", "ammunta"] and not _kiikari_hold:
			_draw_menu(s, k)
		if _sight_view():
			_draw_sight(s, k)
	if _note_t > 0.0 and _note != "":
		var nx := 280.0 * k
		_draw_box(Rect2(nx, 14 * k, s.x - nx - (410.0 * k if _panel_shown() else nx), 0), _note, k)
	if _obs_korjaus != "" and phase in ["havainto", "kasky", "ammunta"] and not _kiikari_hold:
		_draw_havainto(s, k)
	if phase == "cutscene":
		_draw_cutscene(s, k)
	if phase == "rike":
		_draw_rike(s, k)
	if phase == "tulos":
		_draw_result(s, k)


## Tähystyksen tulos ruudun vasempaan alalaitaan, näppäinohjeen yläpuolelle: mihin sarja osui ja mikä korjaus siitä
## seuraa metreinä ("oikealle 50 m, lyhennä 60 m"). Jää näkyviin koko komennon ajaksi, jotta johtaja voi laskea uudet
## ampuma-arvot ilman että havainto on jo ehtinyt kadota.
func _draw_havainto(s: Vector2, k: float) -> void:
	var font := ThemeDB.fallback_font
	var leveys := minf(400.0 * k, s.x * 0.34)
	var rivit := _wrap_lines(_obs_sarja, leveys - 32 * k, int(17 * k)) + _wrap_lines("Korjaus: " + _obs_korjaus, leveys - 32 * k, int(20 * k))
	var korkeus := (34 + rivit.size() * 24) * k
	var r := Rect2(14 * k, 146 * k, leveys, korkeus)  # tilanneruudun (270 x 130) alapuolella, ei näppäinohjeen alla
	MG.box(_view, r, Color(0.06, 0.08, 0.05, 0.9), int(12 * k), int(5 * k), Color(0.85, 0.75, 0.4), 2)
	_view.draw_string(font, r.position + Vector2(16 * k, 20 * k), "TÄHYSTYS", HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 * k), Color(0.8, 0.78, 0.6))
	var y := 42.0
	for i in rivit.size():
		var ekat: bool = i < _wrap_lines(_obs_sarja, leveys - 32 * k, int(17 * k)).size()
		_view.draw_string(font, r.position + Vector2(16 * k, y * k), rivit[i], HORIZONTAL_ALIGNMENT_LEFT, -1,
			int((17 if ekat else 20) * k), Color(0.95, 0.94, 0.88) if ekat else Color(1.0, 0.88, 0.45))
		y += 24.0


## Cutscenen otsikko ja laukauslaskuri ylhäällä, tilasto alhaalla (näppäinohjeen yläpuolella), ei hahmojen päällä keskellä.
func _draw_cutscene(s: Vector2, k: float) -> void:
	var font := ThemeDB.fallback_font
	var t: Dictionary = TARGETS[target_i]
	var head := "MAALI %d/3: %s" % [target_i + 1, String(t.desc).replace("KIIREELLINEN: ", "").to_upper()]
	var r := Rect2(s.x * 0.5 - 380 * k, 14 * k, 760 * k, 62 * k)
	MG.box(_view, r, Color(0.07, 0.08, 0.06, 0.88), int(12 * k), int(5 * k), Color(0.8, 0.75, 0.45), 2)
	_view.draw_string(font, r.position + Vector2(0, 28 * k), head, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(19 * k), Color(1.0, 0.88, 0.5))
	_view.draw_string(font, r.position + Vector2(0, 52 * k), "Laukaus %d / %d   ·   kaatuneita %d / %d" % [_cut_shown, _series.size(),
		fallen_count(target_i), JOKOT.size()], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(17 * k), Color(0.95, 0.94, 0.88))
	if _cut_stats != "":
		var lines := _wrap_lines(_cut_stats, 820 * k, int(18 * k))
		var br := Rect2(s.x * 0.5 - 430 * k, s.y - (70 + lines.size() * 24) * k, 860 * k, (lines.size() * 24 + 20) * k)
		MG.box(_view, br, Color(0.07, 0.08, 0.06, 0.9), int(12 * k), int(5 * k), Color(0.9, 0.8, 0.4), 2)
		for i in lines.size():
			_view.draw_string(font, br.position + Vector2(20 * k, (28 + i * 24) * k), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, int(18 * k), Color(0.97, 0.95, 0.88))


func _draw_box(r: Rect2, text: String, k: float, size := 19) -> void:
	var font := ThemeDB.fallback_font
	var lines := _wrap_lines(text, r.size.x - 32 * k, int(size * k))
	r.size.y = (lines.size() * size * 1.3 + 22) * k
	MG.box(_view, r, Color(0.07, 0.08, 0.06, 0.88), int(12 * k), int(5 * k), Color(0.8, 0.75, 0.45), 2)
	for i in lines.size():
		_view.draw_string(font, r.position + Vector2(16 * k, (14 + size + i * size * 1.3) * k), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1,
			int(size * k), Color(0.97, 0.95, 0.88))


func _wrap_lines(text: String, w: float, size: int) -> Array:
	var font := ThemeDB.fallback_font
	var out: Array = []
	for para in text.split("\n"):
		var line := ""
		for word in para.split(" "):
			var t := word if line == "" else line + " " + word
			if font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > w and line != "":
				out.append(line)
				line = word
			else:
				line = t
		out.append(line)
	return out


## Puhekupla puhujan pään yläpuolella, nokka kohti päätä. Ruudun ulkopuolinen puhuja: kupla reunaan, nokka sinne päin.
func _draw_bubble(r: String, text: String, s: Vector2, k: float) -> void:
	var ch: Node3D = _people.get(r)
	if ch == null or phase == "cutscene" or ((_kiikari_hold or _cam_mode == "lento") and not phase in ["rike", "tulos"]):
		return
	var head := ch.to_global(ch.bone_position("Head")) + Vector3(0, 0.3, 0)
	var tip := Vector2(s.x * 0.5, s.y * 0.3)
	var on := not _cam.is_position_behind(head)
	if on:
		tip = _cam.unproject_position(head) * (s / Vector2(_vp.size))
	tip = tip.clamp(Vector2(30, 30) * k, s - Vector2(30, 120) * k)
	var font := ThemeDB.fallback_font
	var fs := int(18 * k)
	var lines := _wrap_lines(text, 300 * k, fs)
	var w := 0.0
	for l in lines:
		w = maxf(w, font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var bw := w + 28 * k
	var bh := lines.size() * fs * 1.3 + 30 * k
	var who := _speaker(r)
	var rr := Rect2(tip.x - bw * 0.5, tip.y - bh - 26 * k, bw, bh)
	var right_edge := s.x - (400.0 * k if _panel_shown() else 0.0)  # oikean reunan komento- tai mittaripaneeli
	tip.x = minf(tip.x, right_edge - 20 * k)
	rr.position.x = clampf(rr.position.x, 8 * k, right_edge - bw - 8 * k)
	if rr.position.y < 8 * k:
		rr.position.y = tip.y + 26 * k
	# Ei toisen kuplan eikä ruutulaatikon päälle: ehdokkaat (oma paikka, kunkin varatun yläpuolelle, alle, vasemmalle ja
	# oikealle) ja niistä lähin, joka ei osu mihinkään varattuun ja mahtuu ruutuun (yksi siirto saattoi viedä kolmannen päälle).
	var area := Rect2(8 * k, 8 * k, right_edge - 16 * k, s.y - 60 * k)
	var cands: Array = [rr.position]
	for other: Rect2 in _bubble_rects:
		cands.append(Vector2(rr.position.x, other.position.y - rr.size.y - 10 * k))
		cands.append(Vector2(rr.position.x, other.end.y + 10 * k))
		cands.append(Vector2(other.position.x - rr.size.x - 10 * k, rr.position.y))
		cands.append(Vector2(other.end.x + 10 * k, rr.position.y))
	var best_d := INF
	var best_p: Vector2 = rr.position
	for cp: Vector2 in cands:
		var cr := Rect2(cp, rr.size)
		if not area.encloses(cr):
			continue
		var free := true
		for other: Rect2 in _bubble_rects:
			if cr.grow(4 * k).intersects(other):
				free = false
				break
		if free and cp.distance_to(rr.position) < best_d:
			best_d = cp.distance_to(rr.position)
			best_p = cp
	rr.position = best_p
	_bubble_rects.append(rr)
	var base := Vector2(clampf(tip.x, rr.position.x + 18 * k, rr.end.x - 18 * k), rr.end.y if rr.end.y < tip.y else rr.position.y)
	var ink := Color(0.12, 0.1, 0.08)
	_view.draw_colored_polygon(PackedVector2Array([base + Vector2(-10 * k, 0), base + Vector2(10 * k, 0), tip]), Color.WHITE)
	MG.box(_view, rr, Color.WHITE, int(12 * k), int(3 * k), ink, 2)
	_view.draw_line(base + Vector2(-10 * k, 0), tip, ink, 2.0)
	_view.draw_line(base + Vector2(10 * k, 0), tip, ink, 2.0)
	_view.draw_line(base + Vector2(-8 * k, 0), base + Vector2(8 * k, 0), Color.WHITE, 3.0)
	_view.draw_string(font, rr.position + Vector2(12 * k, 17 * k), who, HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 * k), Color(0.45, 0.32, 0.12))
	for i in lines.size():
		_view.draw_string(font, rr.position + Vector2(14 * k, 20 * k + (i + 1) * fs * 1.25), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)


func _panel_shown() -> bool:
	return role == "johtaja" and not _kiikari_hold and phase in ["kasky", "havainto", "ammunta"]


var _bubble_rects: Array = []


func _speaker(r: String) -> String:
	if r == role:
		return "Sinä"
	return NPC_NAMES.get(r, r)


func _draw_roles(s: Vector2, k: float) -> void:
	var font := ThemeDB.fallback_font
	for i in 2:
		var r: String = ["johtaja", "suuntaaja"][i]
		var rect := Rect2(s.x * 0.5 + (i - 1) * 380 * k + 20 * k, s.y - 260 * k, 340 * k, 120 * k)
		MG.box(_view, rect, Color(0.12, 0.16, 0.1, 0.92) if _sel == i else Color(0.06, 0.07, 0.06, 0.8), int(12 * k), int(5 * k),
			Color(1.0, 0.85, 0.35) if _sel == i else Color(0.5, 0.5, 0.4), 3 if _sel == i else 1)
		_view.draw_string(font, rect.position + Vector2(16, 34) * k, "%d  %s" % [i + 1, _role_name(r).to_upper()], HORIZONTAL_ALIGNMENT_LEFT, -1, int(24 * k),
			Color(1.0, 0.9, 0.55))
		var desc := "Tulikomennot järjestyksessä, havainnot kiikarilla ja haarukointi." if i == 0 else \
			"Suunta- ja korotusruuvi, kuplat keskelle ja VALMIS ajallaan."
		var ls := _wrap_lines(desc, rect.size.x - 32 * k, int(17 * k))
		for j in ls.size():
			_view.draw_string(font, rect.position + Vector2(16 * k, (62 + j * 22) * k), ls[j], HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * k), Color(0.93, 0.92, 0.86))
		# Nuoli hahmon pään yläpuolelle (rooli näkyy lavastuksessa).
		var ch: Node3D = _people[r]
		var hp := ch.to_global(ch.bone_position("Head")) + Vector3(0, 0.45, 0)
		if not _cam.is_position_behind(hp) and _sel == i:
			var q := _cam.unproject_position(hp) * (s / Vector2(_vp.size))
			_view.draw_colored_polygon(PackedVector2Array([q, q + Vector2(-16, -26) * k, q + Vector2(16, -26) * k]), Color(1.0, 0.85, 0.3))
			_view.draw_polyline(PackedVector2Array([q, q + Vector2(-16, -26) * k, q + Vector2(16, -26) * k, q]), Color(0.2, 0.12, 0.05), 2.0)


func _draw_status(s: Vector2, k: float) -> void:
	var font := ThemeDB.fallback_font
	var r := Rect2(14 * k, 14 * k, 250 * k, 112 * k)
	MG.box(_view, r, Color(0.07, 0.08, 0.06, 0.85), int(10 * k), int(4 * k), Color(0.6, 0.6, 0.45), 1)
	var t: Dictionary = TARGETS[mini(target_i, TARGETS.size() - 1)]
	var rows := ["MAALI %d/3: %s" % [mini(target_i + 1, 3), String(t.id).to_upper()], "Laukauksia: %d   Aika: %d s" % [_shots, int(_tt)],
		("Suojaimet: PÄÄSSÄ" if _wear_muffs else "Suojaimet: EI PÄÄSSÄ!"), "Pisteet nyt: %d" % int(score())]
	for i in rows.size():
		var col := Color(0.95, 0.93, 0.85)
		if i == 2:
			col = Color(0.5, 1.0, 0.5) if _wear_muffs else Color(1.0, 0.4, 0.3)
		_view.draw_string(font, r.position + Vector2(12 * k, (24 + i * 24) * k), rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 * k), col)


## Johtajan komentolista: numeroidut osat, valittu korostettuna, annetut tässä komennossa rastitettu, luvut ja kantama-arvio.
## Suunta näkyy aina väliviivalla (31-50) ja sen alla sanoina.
func _draw_menu(s: Vector2, k: float) -> void:
	var font := ThemeDB.fallback_font
	var r := Rect2(s.x - 384 * k, 14 * k, 370 * k, (100 + PARTS.size() * 30) * k)
	MG.box(_view, r, Color(0.07, 0.08, 0.06, 0.88), int(10 * k), int(4 * k), Color(0.8, 0.75, 0.45), 2)
	_view.draw_string(font, r.position + Vector2(14, 28) * k, "TULIKOMENTO" if not _vanhat else ("TULIKOMENTO (vanhat arvot voimassa)" if _cmd_new else "JATKOKOMENTO"), HORIZONTAL_ALIGNMENT_LEFT, -1,
		int(17 * k), Color(1.0, 0.85, 0.45))
	for i in PARTS.size():
		var p: Array = PARTS[i]
		var y := r.position.y + (52 + i * 30 + (24 if i > 2 else 0) + (24 if i > 3 else 0)) * k
		var given: bool = _cmd.has(p[2]) and (p[2] != "lataus" or ROUNDS_OF[p[0]] == _rounds)
		if i == _sel:
			MG.box(_view, Rect2(r.position.x + 6 * k, y - 21 * k, r.size.x - 12 * k, (28 + (24 if p[0] in ["suunta", "korotus"] else 0)) * k), Color(0.35, 0.4, 0.2, 0.9), int(6 * k))
		var label: String = p[1]
		match String(p[0]):
			"ammus":
				label = "%s  (≈ %d m)" % [panos_cmd(val_p), int(range_of(val_e, val_p))]
			"suunta":
				label = suunta_text(val_s)
				if val_s < SECTOR.x or val_s > SECTOR.y:
					label += "  (turvakulma!)"
			"korotus":
				label = "%d  (≈ %d m)" % [int(val_e), int(range_of(val_e, val_p))]
		var col := Color(0.6, 0.62, 0.55) if given else Color(0.96, 0.95, 0.9)
		_view.draw_string(font, Vector2(r.position.x + 14 * k, y), "%d" % ((i + 1) % 10), HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 * k), Color(1.0, 0.85, 0.4))
		_view.draw_string(font, Vector2(r.position.x + 40 * k, y), ("✓ " if given else "") + label, HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * k), col)
		if p[0] == "suunta" or p[0] == "korotus":  # luku ja sen alla sanoina, kuten suunta
			_view.draw_string(font, Vector2(r.position.x + 58 * k, y + 22 * k), suunta_words(val_s) if p[0] == "suunta" else koro_words(val_e), HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * k), Color(0.85, 0.9, 0.7))


## Suuntaajan mittarit: käsky sanoina ja numeroina, kollimaattorinäkymä (suuntalaatta palloineen, apukeppi ja hiusristikko;
## kahden etäisyyden palkit ja tarkkuus), suunnan asteikko turvakulman rajoineen, korotus- ja sivukupla ja aikapalkki.
## Suuntaimen läpi katsominen: pyöreä rajaus, hiusristikko piirukaluineen, käsky ja nuppien arvot, kuplat ja aika.
func _draw_sight(s: Vector2, k: float) -> void:
	var font := ThemeDB.fallback_font
	var c := s * 0.5
	var rad := s.y * 0.44
	var dark := Color(0.03, 0.035, 0.03)
	var big := s.length()
	_view.draw_arc(c, rad + big * 0.5, 0, TAU, 128, dark, big)
	_view.draw_arc(c, rad, 0, TAU, 128, Color(0.0, 0.0, 0.0), 6.0 * k)
	var hair := Color(0.1, 0.95, 0.3, 0.95)
	_view.draw_line(c - Vector2(0, rad), c + Vector2(0, rad), hair, 2.0)
	_view.draw_line(c - Vector2(rad, 0), c - Vector2(14 * k, 0), hair, 1.5)
	_view.draw_line(c + Vector2(14 * k, 0), c + Vector2(rad, 0), hair, 1.5)
	var ppm := (s.y * 0.5 / tan(deg_to_rad(SCOPE_FOV) * 0.5)) * MIL  # px / piiru
	for v in range(-100, 101, 10):
		if v == 0 or absf(v * ppm) > rad - 20 * k:
			continue
		var h := 9.0 if v % 50 == 0 else 5.0
		_view.draw_line(c + Vector2(v * ppm, -h * k), c + Vector2(v * ppm, h * k), hair, 1.5)
		if v % 50 == 0:
			_view.draw_string(font, c + Vector2(v * ppm - 20 * k, 24 * k), "%d" % absi(v), HORIZONTAL_ALIGNMENT_CENTER, 40 * k, int(12 * k), hair)
	var pic := sight_picture()
	for item in [["laatta", pic.L], ["apukeppi", pic.A]]:  # laatta tai keppi kuvan ulkopuolella: nuoli reunaan
		var px: float = item[1] * ppm
		if absf(px) > rad - 20 * k:
			var sx := signf(px)
			var tipp := c + Vector2(sx * (rad - 20 * k), (-40 if item[0] == "laatta" else 40) * k)
			_view.draw_colored_polygon(PackedVector2Array([tipp, tipp + Vector2(-sx * 18 * k, -10 * k), tipp + Vector2(-sx * 18 * k, 10 * k)]), Color(1.0, 0.85, 0.3))
			_view.draw_string(font, tipp + Vector2(-sx * 22 * k - (70 * k if sx > 0 else 0), 5 * k), item[0], HORIZONTAL_ALIGNMENT_LEFT, 70 * k, int(13 * k), Color(1.0, 0.9, 0.5))
	# Käsky ylhäällä, nuppien arvot ja tarkkuus alhaalla.
	var top := Rect2(c.x - 250 * k, s.y - 150 * k, 500 * k, 92 * k)
	MG.box(_view, top, Color(0.07, 0.08, 0.06, 0.9), int(10 * k), int(3 * k), Color(0.8, 0.75, 0.45), 2)
	var x0 := top.position.x + 14 * k
	_view.draw_string(font, Vector2(x0, top.position.y + 24 * k), "KÄSKY  suunta %s   koro %d" % [suunta_text(ordered_s), int(ordered_e)], HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * k), Color(1.0, 0.85, 0.45))
	# Rummut katsotaan sivusta: sivu juoksee vasemmalta oikealle, koro ylhäältä alas.
	var act_s := (phase == "suuntaus" and _lay_step == 0) or (phase == "kasky" and _dial_s_on)
	var act_e := (phase == "suuntaus" and _lay_step == 0) or (phase == "kasky" and _dial_e_on)
	_draw_drum(Rect2(16 * k, s.y * 0.5 - 30 * k, 300 * k, 60 * k), dial_s, ordered_s, false, act_s, "SIVURUMPU  ←→", k)
	_draw_drum(Rect2(s.x - 16 * k - 104 * k, s.y * 0.5 - 100 * k, 104 * k, 200 * k), dial_e, ordered_e, true, act_e, "KORORUMPU  ↑↓", k)
	var good := absf(pic.asym) <= 2.0
	var acc: float = pic.acc
	var acc_col := Color(0.4, 1.0, 0.5) if good else (Color(1.0, 0.85, 0.4) if acc > 50.0 else Color(1.0, 0.45, 0.35))
	var unsafe := tube_s < SECTOR.x or tube_s > SECTOR.y
	_view.draw_string(font, Vector2(x0, top.position.y + 50 * k), "SIVU %s   KORO %d   risti–laatta %.1f  laatta–keppi %.1f" % [suunta_text(tube_s), int(roundf(tube_e)), absf(pic.c_l), absf(pic.l_a)], HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * k), Color(1.0, 0.35, 0.3) if unsafe else Color(0.92, 0.92, 0.86))
	_view.draw_string(font, Vector2(x0, top.position.y + 76 * k), "TARKKUUS %d %%" % int(acc), HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * k), acc_col)
	if phase == "kasky":  # komento näkyy suoraan, suuntaaja toistaa sen itse
		var msg := "Johtaja: %s" % (_pending[1] if not _pending.is_empty() else "…")
		var mw := 620 * k
		var mr := Rect2(c.x - mw * 0.5, 70 * k, mw, 40 * k)
		MG.box(_view, mr, Color(0.07, 0.08, 0.06, 0.92), int(10 * k), int(3 * k), Color(1.0, 0.85, 0.3), 2)
		_view.draw_string(font, mr.position + Vector2(0, 27 * k), msg, HORIZONTAL_ALIGNMENT_CENTER, mr.size.x, int(18 * k), Color(1.0, 0.9, 0.5))
	# Kuplat vasemmalla alhaalla.
	_draw_round_level(Vector2(top.position.x - 110 * k, top.position.y + 40 * k), 62 * k, tilt / 8.0, -(tube_e - sight_e) / 12.0, k)
	var lim: float = TARGETS[target_i].lay if target_i < TARGETS.size() else 30.0
	var f := clampf(_lay_clock / lim, 0, 1)
	var tr := Rect2(top.position.x, top.position.y - 14 * k, top.size.x, 8 * k)
	_view.draw_rect(tr, Color(0.2, 0.2, 0.18))
	_view.draw_rect(Rect2(tr.position, Vector2(tr.size.x * f, tr.size.y)), Color(0.4, 0.85, 0.3).lerp(Color(0.95, 0.25, 0.15), f))


## Rumpu sivusta katsottuna: asteikko liukuu ikkunan läpi, lukema on keskiviivalla. Vaaka: luvut kasvavat oikealle, pysty: alas.
## Kultainen kolmio = käskyn lukema (jos näkyvissä). Aktiivinen rumpu on korostettu.
## Pyöreä kupla (dosenlibelli): kupla haetaan keskelle. Vaaka = sivukallistus (←→ ei vaikuta, asettuu itsestään), pysty = korotus (↑↓).
func _draw_round_level(c: Vector2, rad: float, vx: float, vy: float, k: float) -> void:
	var font := ThemeDB.fallback_font
	_view.draw_circle(c, rad + 5 * k, Color(0.12, 0.12, 0.1))
	_view.draw_circle(c, rad, Color(0.72, 0.9, 0.5, 0.95))
	_view.draw_arc(c, rad * 0.5, 0, TAU, 40, Color(0.25, 0.4, 0.2), 1.5)  # kohderengas
	_view.draw_arc(c, rad * 0.2, 0, TAU, 32, Color(0.25, 0.4, 0.2), 1.5)
	_view.draw_line(c - Vector2(rad, 0), c + Vector2(rad, 0), Color(0.25, 0.4, 0.2), 1.0)
	_view.draw_line(c - Vector2(0, rad), c + Vector2(0, rad), Color(0.25, 0.4, 0.2), 1.0)
	var off := Vector2(clampf(vx, -1.0, 1.0), clampf(vy, -1.0, 1.0))
	if off.length() > 1.0:
		off = off.normalized()
	var good := off.length() < 0.2
	var bp := c + off * (rad - 14 * k)
	_view.draw_circle(bp, 13 * k, Color(0.35, 1.0, 0.45, 0.95) if good else Color(0.95, 0.97, 0.85, 0.95))
	_view.draw_arc(bp, 13 * k, 0, TAU, 24, Color(0.2, 0.3, 0.15), 1.5)
	_view.draw_circle(bp + Vector2(-4, -4) * k, 3.5 * k, Color(1, 1, 1, 0.8))
	_view.draw_string(font, c + Vector2(-rad, -rad - 10 * k), "KUPLA keskelle", HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 * k), Color(0.92, 0.92, 0.86))


func _draw_drum(r: Rect2, v: float, want: float, vertical: bool, active: bool, title: String, k: float) -> void:
	var font := ThemeDB.fallback_font
	var px := 6.4 * k if not vertical else 2.6 * k  # px / piiru
	_view.draw_string(font, r.position + Vector2(0, -8 * k), title, HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 * k), Color(1.0, 0.9, 0.5) if active else Color(0.7, 0.72, 0.65))
	MG.box(_view, r, Color(0.86, 0.85, 0.78), int(6 * k), int(2 * k), Color(1.0, 0.85, 0.3) if active else Color(0.25, 0.25, 0.22), 3 if active else 2)
	var mid := r.get_center()
	var half := (r.size.y if vertical else r.size.x) * 0.5
	var lo := int(floorf(v - half / px)) - 1
	var hi := int(ceilf(v + half / px)) + 1
	var ink := Color(0.1, 0.1, 0.08)
	for q in range(lo, hi + 1):
		var d := (float(q) - v) * px
		if absf(d) > half - 3 * k:
			continue
		var big := q % 10 == 0
		var mid_t := q % 5 == 0
		var len := (14.0 if big else (9.0 if mid_t else 5.0)) * k
		if not vertical:
			var x := mid.x + d
			_view.draw_line(Vector2(x, r.position.y + 3 * k), Vector2(x, r.position.y + 3 * k + len), ink, 1.5 if big else 1.0)
			if big:
				_view.draw_string(font, Vector2(x - 30 * k, r.end.y - 12 * k), suunta_text(float(q)), HORIZONTAL_ALIGNMENT_CENTER, 60 * k, int(15 * k), ink)
		else:
			var y := mid.y + d
			_view.draw_line(Vector2(r.position.x + 3 * k, y), Vector2(r.position.x + 3 * k + len, y), ink, 1.5 if big else 1.0)
			if big:
				_view.draw_string(font, Vector2(r.position.x + 26 * k, y + 5 * k), "%d" % q, HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * k), ink)
	# Käskyn lukema.
	var wd := (want - v) * px
	if absf(wd) < half - 6 * k:
		var tp := mid + (Vector2(wd, 0) if not vertical else Vector2(0, wd))
		if not vertical:
			_view.draw_colored_polygon(PackedVector2Array([Vector2(tp.x, r.position.y - 1 * k), Vector2(tp.x - 7 * k, r.position.y - 11 * k), Vector2(tp.x + 7 * k, r.position.y - 11 * k)]), Color(1.0, 0.8, 0.2))
		else:
			_view.draw_colored_polygon(PackedVector2Array([Vector2(r.position.x - 1 * k, tp.y), Vector2(r.position.x - 11 * k, tp.y - 7 * k), Vector2(r.position.x - 11 * k, tp.y + 7 * k)]), Color(1.0, 0.8, 0.2))
	# Lukemaviiva ja lukema.
	var red := Color(0.85, 0.12, 0.1)
	if not vertical:
		_view.draw_line(Vector2(mid.x, r.position.y), Vector2(mid.x, r.end.y), red, 2.5)
		_view.draw_string(font, Vector2(r.position.x, r.end.y + 20 * k), suunta_text(v), HORIZONTAL_ALIGNMENT_LEFT, -1, int(18 * k), Color(0.4, 1.0, 0.5) if int(roundf(v)) == int(roundf(want)) else Color(1.0, 0.85, 0.4))
	else:
		_view.draw_line(Vector2(r.position.x, mid.y), Vector2(r.end.x, mid.y), red, 2.5)
		_view.draw_string(font, Vector2(r.position.x, r.end.y + 20 * k), "%d" % int(roundf(v)), HORIZONTAL_ALIGNMENT_LEFT, -1, int(18 * k), Color(0.4, 1.0, 0.5) if int(roundf(v)) == int(roundf(want)) else Color(1.0, 0.85, 0.4))


## Kiikarinäkymä: kaksi pyöreää näkökenttää mustan maskin sisällä ja piiruasteikko (10 piirun välein, numerot 20:n välein).
func _draw_binoculars(s: Vector2, k: float) -> void:
	var c := s * 0.5
	var rad := s.y * 0.47
	var ca := c + Vector2(-rad * 0.42, 0)
	var cb := c + Vector2(rad * 0.42, 0)
	# Maski: musta kaikkialla paitsi kahden ympyrän alueella (monikulmio reunasta).
	var n := 48
	var outline := PackedVector2Array()
	for i in n + 1:
		var a := PI * 0.5 + PI * i / n
		outline.append(ca + Vector2(cos(a), sin(a)) * rad)
	for i in n + 1:
		var a := -PI * 0.5 + PI * i / n
		outline.append(cb + Vector2(cos(a), sin(a)) * rad)
	_mask(outline, s)
	var fpx := (s.y * 0.5) / tan(deg_to_rad(4.5) * 0.5)
	var pm := fpx * MIL  # px / piiru
	var col := Color(0.05, 0.05, 0.05, 0.9)
	var font := ThemeDB.fallback_font
	var y := c.y + 40 * k
	_view.draw_line(Vector2(c.x - 60 * pm, y), Vector2(c.x + 60 * pm, y), col, 2.0)
	for v in range(-60, 61, 10):
		var x := c.x + v * pm
		var hh := (16.0 if v % 20 == 0 else 9.0) * k
		_view.draw_line(Vector2(x, y - hh), Vector2(x, y + hh * 0.4), col, 2.0)
		if v % 20 == 0 and v != 0:
			_view.draw_string(font, Vector2(x - 12 * k, y - hh - 4 * k), str(absi(v)), HORIZONTAL_ALIGNMENT_CENTER, 24 * k, int(14 * k), col)
	for v in range(-30, 31, 10):
		_view.draw_line(Vector2(c.x - 6 * k, c.y + v * pm), Vector2(c.x + 6 * k, c.y + v * pm), col, 2.0)
	_view.draw_line(Vector2(c.x, c.y - 30 * pm), Vector2(c.x, y), col, 1.5)
	_view.draw_string(font, Vector2(c.x - 200 * k, s.y - 70 * k), "KIIKARI  (piiruasteikko)", HORIZONTAL_ALIGNMENT_CENTER, 400 * k, int(15 * k), Color(0.95, 0.9, 0.7))
	if _last_obs != "" and phase in ["havainto", "kasky", "ammunta"] and not _impacts.is_empty():
		_view.draw_string_outline(font, Vector2(0, s.y - 96 * k), _last_obs, HORIZONTAL_ALIGNMENT_CENTER, s.x, int(22 * k), 6, Color.BLACK)
		_view.draw_string(font, Vector2(0, s.y - 96 * k), _last_obs, HORIZONTAL_ALIGNMENT_CENTER, s.x, int(22 * k), Color(1.0, 0.92, 0.6))


## Musta maski kiikarin näkökentän ympärille: reunan monikulmio (outline, myötäpäivään) yhdistetään ruudun kehykseen.
func _mask(outline: PackedVector2Array, s: Vector2) -> void:
	# Ylä- ja alapuolisko erikseen: kumpikin on yksinkertainen monikulmio ruudun reunasta näkökentän reunaan.
	var up := PackedVector2Array()
	var dn := PackedVector2Array()
	for p in outline:
		if p.y <= s.y * 0.5 + 0.01:
			up.append(p)
		if p.y >= s.y * 0.5 - 0.01:
			dn.append(p)
	up = _sorted_x(up)
	dn = _sorted_x(dn)
	var poly_up := PackedVector2Array([Vector2(0, s.y * 0.5), Vector2(0, 0), Vector2(s.x, 0), Vector2(s.x, s.y * 0.5)])
	for i in range(up.size() - 1, -1, -1):
		poly_up.append(up[i])
	var poly_dn := PackedVector2Array([Vector2(0, s.y * 0.5), Vector2(0, s.y), Vector2(s.x, s.y), Vector2(s.x, s.y * 0.5)])
	for i in range(dn.size() - 1, -1, -1):
		poly_dn.append(dn[i])
	_view.draw_colored_polygon(poly_up, Color(0.01, 0.01, 0.01))
	_view.draw_colored_polygon(poly_dn, Color(0.01, 0.01, 0.01))


## Näkökentän reunan pisteet vasemmalta oikealle: ylä- tai alapuoliskon kaari (uloin piste kullakin x:llä).
func _sorted_x(pts: PackedVector2Array) -> PackedVector2Array:
	var arr := Array(pts)
	arr.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	return PackedVector2Array(arr)


func _draw_rike(s: Vector2, k: float) -> void:
	var font := ThemeDB.fallback_font
	var r := Rect2(s.x * 0.18, s.y - 250 * k, s.x * 0.64, 120 * k)  # alhaalla: vääpelin kupla jää näkyviin
	MG.box(_view, r, Color(0.55, 0.04, 0.03, 0.92), int(14 * k), int(6 * k), Color(1.0, 0.85, 0.3), 3)
	_view.draw_string(font, r.position + Vector2(0, 52 * k), "SEIS! AMMUNTA KESKEYTETTY", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(38 * k), Color(1, 0.97, 0.9))
	var ls := _wrap_lines("%s. Tulitoiminnan valvoja tulee paikalle: harjoitus hylätään, maine −." % _rike, r.size.x - 40 * k, int(17 * k))
	for i in ls.size():
		_view.draw_string(font, r.position + Vector2(0, (84 + i * 22) * k), ls[i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(17 * k), Color(1, 0.9, 0.75))


func _draw_result(s: Vector2, k: float) -> void:
	var font := ThemeDB.fallback_font
	var r := Rect2(s.x * 0.2, s.y * 0.08, s.x * 0.6, (250 + 28 * mini(maxi(_results.size(), 1) + (1 if role == "suuntaaja" else 0), 5)) * k)
	MG.box(_view, r, Color(0.07, 0.08, 0.06, 0.92), int(14 * k), int(6 * k), Color(0.9, 0.8, 0.4), 3)
	_view.draw_string(font, r.position + Vector2(0, 46 * k), "KERTAUSHARJOITUS: %s" % _role_name(role).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(26 * k), Color(1.0, 0.88, 0.5))
	_view.draw_string(font, r.position + Vector2(0, 90 * k), "Arvosana: %s  (%d / 100)" % [grade(), int(score())], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(30 * k),
		Color(0.6, 1.0, 0.55) if grade() in ["Kiitettävä", "Hyvä", "Tyydyttävä"] else Color(1.0, 0.6, 0.5))
	var y := r.position.y + 132 * k
	for i in _results.size():
		var res: Dictionary = _results[i]
		var line := "Maali %d (%s): %d laukausta, kaatui %d/%d, %d s%s" % [i + 1, TARGETS[i].id, res.shots, int(res.get("fallen", 0)), JOKOT.size(),
			int(res.time), ", ammukset loppu" if res.out else ""]
		if role == "johtaja":
			line += ", %d p" % int(res.pts)
		_view.draw_string(font, Vector2(r.position.x + 30 * k, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, int(18 * k), Color(0.95, 0.94, 0.88))
		y += 28 * k
	if role == "suuntaaja":
		var parts: Array = []
		for l in _layings:
			parts.append("%d (%d %%)" % [int(l.pts), int(l.get("acc", 0.0))])
		_view.draw_string(font, Vector2(r.position.x + 30 * k, y), "Suuntaukset, pisteet (tarkkuus): " + ", ".join(parts), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 60 * k, int(16 * k), Color(0.95, 0.94, 0.88))
		y += 28 * k
	var rew := reward_text()
	_view.draw_string(font, Vector2(r.position.x + 30 * k, y + 8 * k), rew, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 60 * k, int(17 * k), Color(1.0, 0.9, 0.55))
	var cl := _wrap_lines("%s: \"%s Kuulosuojaimet pois ja putki puhtaaksi, sitte saa hernekeittoa.\"" % [NPC_NAMES.valvoja, COMMENTS[grade()]],
		r.size.x - 60 * k, int(17 * k))
	for j in cl.size():
		_view.draw_string(font, Vector2(r.position.x + 30 * k, y + (40 + j * 23) * k), cl[j], HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * k), Color(0.85, 0.95, 1.0))


## Palkintorivi (main.gd kirjaa saman: _on_kranaatinheitin_finished).
func reward_text() -> String:
	var g := grade()
	if g == "Hylätty":
		return "Ei palkkaa. Maine −2."
	var pay := 20 if g == "Kiitettävä" else 15
	var fame := 5 if g == "Kiitettävä" else 3 if g in ["Hyvä", "Tyydyttävä"] else 0
	var mit := " Mitali %s." % ("johtamisesta" if _mitali == "johtaminen" else "suuntaamisesta") if _mitali != "" else ""
	return "Reserviläispalkka %d mk, maine +%d.%s Varusteet palautetaan varusvarastoon." % [pay, fame, mit]
