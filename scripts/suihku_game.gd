extends Node3D
## Suihku 3D:nä Paapelin mökin pesuhuoneessa: peli lisätään suihkun hanan solmun (mokki_interior.gd suihku_node, paikallinen +Z =
## hanasta suihkuun päin) lapseksi, joten vesi tulee oikeasta käsisuihkusta ja pelaaja seisoo oikealla paikalla. Pelaaja on
## oikea 3D-hahmo alasti (Cutscene.sauna_look).
##
## Pesu: viisi kohtaa (hiukset, kainalot, selkä, pallien alta, jalat). Valitse kohta [W/S] ja saippuoi pitämällä [E] pohjassa
## suihkun sivussa: suihkun alla saippua huuhtoutuu heti pois. [Välilyönti] astuu suihkun alle ja sivuun. Kohta on pesty,
## kun se on ollut kunnolla vaahdossa ja vaahto on huuhdeltu pois.
## Vesi: termostaatti [A/D]. Vanha termostaatti reagoi viiveellä, ja mökin pieni varaaja tyhjenee sitä nopeammin, mitä
## kuumempaa laskee: lopussa vesi kylmenee. Keittiön hana heittää lämpöä hetkeksi (Santtu varoittaa, jos on kuulolla).
## Keho: suihkun ulkopuolella pesuhuoneen viileys palelee, liian kuuma vesi polttaa ja kylmä hytisyttää.
## Kuulolla olevat huutelevat ohjeita (huutelu.gd, main.gd _huutelijat): Santtu muistuttaa tietenkin pallien alustoista.
## F pohjassa lopettaa (hana kiinni).

const Looks := preload("res://scripts/looks.gd")
const Cutscene := preload("res://scripts/cutscene.gd")
const MG := preload("res://scripts/mg_draw.gd")
const B := preload("res://scripts/build.gd")
const Huutelu := preload("res://scripts/huutelu.gd")
const Pose := preload("res://scripts/pose.gd")
const Ote := preload("res://scripts/ote.gd")
const Kalusteet := preload("res://scripts/kalusteet.gd")
## Peliohjaimen poikkeukset (syote.gd): X ja RB ovat jarrun näppäin.
const OHJAIN := {"toinen": "brake", "hyppy": "brake"}

signal finished(result: Dictionary)
signal comment(text: String)
signal huuto(nimi: String, teksti: String)

## Paikat suihkun solmun avaruudessa (+Z hanasta poispäin, +X lasiseinän puolelle, y lattiasta).
const SUUTIN := Vector3(0, 1.84, 0.135)  # käsisuihkun pää pidikkeessä (mokki_interior.gd _suihku)
const SUUNTA := Vector3(0, -0.410781, 0.911734)  # suuttimien suunta (yksikkövektori: rotated vaatii)
const VIRTA_V := 1.5  # veden lähtönopeus (m/s)
const ALLA := Vector3(0.0, 0, 0.36)  # seisoma suihkun alla: vesi osuu päähän
const SIVUSSA := Vector3(-0.05, 0, 1.0)  # seisoma sivussa takaseinän puolella: vesi menee ohi
## Jalkoja ja pallien alustaa pestessä kumarrutaan pesuhuoneeseen päin: takaseinä on liian lähellä kumarrukselle, ja edestä
## näkyy, mitä käsi tekee (vaahtopilvi peittää haaran).
const ETU_KUMARA := Vector3(0.6, 0, 1.0)
const ETU := Vector3(-1.0, 0, 0.3)  # hahmon katse: takaseinää kohti hieman kameraan päin (kamera näkee kasvot ja oikean käden)
const SEINA_TAKA := -0.48  # takaseinän laatoitus (x), kameran ja hahmon raja
## Kohdat: nimi, luu, siirtymä luusta hahmon avaruudessa (lepoasento), vaahdon säteet, peilattu toiselle puolelle (x peilataan
## ja luun _l vaihtuu _r:ksi). Hahmon avaruus: etu -Z, oikea +X (kuten wc_game.gd).
const OSAT := [
	{"id": "hiukset", "nimi": "hiukset", "luu": "Head", "o": Vector3(0, 0.13, 0.01), "r": Vector3(0.085, 0.05, 0.1), "pari": false},
	{"id": "kainalot", "nimi": "kainalot", "luu": "spine_03", "o": Vector3(-0.175, 0.12, -0.01), "r": Vector3(0.03, 0.05, 0.045), "pari": true},
	{"id": "selka", "nimi": "selkä", "luu": "spine_03", "o": Vector3(0, 0.07, 0.046), "r": Vector3(0.11, 0.12, 0.025), "pari": false},
	{"id": "pallit", "nimi": "pallien alta", "luu": "pelvis", "o": Vector3(0, -0.1, -0.2), "r": Vector3(0.085, 0.1, 0.05), "pari": false},
	{"id": "jalat", "nimi": "jalat ja varpaat", "luu": "calf_l", "o": Vector3(0, -0.04, -0.04), "r": Vector3(0.05, 0.15, 0.05), "pari": true},
]
const NUPPI := Vector3(0.13, 0.95, 0.065)  # termostaatin nuppi hanan +X-päässä (mokki_interior.gd _suihku), akseli +X
const NUPPI_R := 0.0345  # nupin säde (ote)
const NUPPI_KULMA := 2.0  # nupin kierto ääriasennoissa (rad, kylmä -, kuuma +)
const KAINALO_SYVYYS := 0.07  # kainalokuoppa olkanivelen alapuolella (m)
## Selkäharja (esikuva: perinteinen 43 cm:n koivuinen pesuharja luonnonharjaksin, esim. Saunia ja Prisman puuharjat): pitkä
## litteä varsi, soikea harjaspää ja ripustusnaru varren päässä. Harjan oma avaruus: origo otteen kohdalla varren akselilla,
## +Y varresta harjaspäähän, harjakset osoittavat +Z. Riippuu koukussa sekoittajan vasemmalla puolella harjakset huoneeseen.
const HARJA_KOUKKU := Vector3(-0.25, 1.22, 0.0)  # koukun juuri seinässä (pelin avaruus): pullohyllyn (x -0,545...-0,32,
## mokki_interior.gd) ja sekoittajan pään (x -0,16) välissä, koukulla käsi 2,5 cm irti hyllystä
const HARJA_PAA := 0.325  # harjaspään keskikohta otteesta (m); varren pää 4 cm otteen takana
const HARJA_KARKI := 0.039  # harjasten kärjet harjaspään keskitasosta (+Z)
const HARJA_R := 0.0125  # varren säde otteessa (litteä soikio 33 x 18 mm)
const HARJA_HAKU := 0.45  # käsi koukulle (s), sitten harja vaihtaa paikkaa
## Ote harjan avaruudessa, kaikissa asennoissa sama (harja ei hypi kädessä; haettu: tools/testit/suihku.gd --osa=harjahaku):
## kämmen varren kyljessä, sormet kiertävät varren harjan selän puolelle. Koukussa kämmen on hahmon puolella ja sormet
## menevät varren ja seinän väliin; selän takana kämmen osoittaa taaksepäin.
const HARJA_KAMMEN := Vector3(1, 0, 0)
const HARJA_SORMET := Vector3(0, 0, -1)
## Harjalla pestävät kohdat (hahmon avaruus: etu -Z, oikea +X): harjasten kosketuskohta pestävästä kohdasta (kohta_nyt),
## harjasten suunta ihoa kohti, varren suunta harjaspäästä otteeseen (suoristetaan harjasten suuntaa vastaan kohtisuoraksi),
## kyynärpää otteesta ja vedon pituus varren suuntaan. Selkä alhaalta: käsi alaselän oikealla puolella (olan yli olkavarsi
## menisi 40° yli rajansa), varsi harjaspäästä alas ja 35° oikealle, harjakset lapaluiden väliin eteen (haettu: --osa=harjahaku,
## ei nivelrajauksia neljänä Idle-hetkenä vedon ääripäissä, eikä naapuriarvoilla ±5° ja ±0,05 rad).
const HARJAT := {
	"selka": {"kohta": Vector3(0, 0.0, 0.0), "harjas": Vector3(0, -0.05, -0.999), "varsi": Vector3(0.574, -0.818, 0.041),
		"vihje": Vector3(0.4, 0.2, -0.05), "veto": 0.045},
}
var harjat: Dictionary = HARJAT.duplicate(true)  # testin haku muuttaa tätä
var harja_ote := {"kammen": HARJA_KAMMEN, "sormet": HARJA_SORMET}  # testin haku muuttaa tätä
var harja_koukku_vihje := Vector3(0.0, -0.4, 0.2)  # kyynärpää alas ja taakse koukulla (hahmon avaruus, otteesta; haettu
## --osa=harjahaku: ei nivelrajauksia); testin haku muuttaa tätä
var harja_koukku_kierto := 0.0  # harjan kierto koukussa pystyakselin ympäri (astetta; 180 = harjakset seinään); haku muuttaa
var harja_matka_paino := false  # matkalla koukulle: true = kämmenen asento painolla (alussa animaation), false = slerp
## (haettu pelin omilla ruuduilla, --osa=harjahaku HHAKU_VAIN=koukku: kumpikin puhdas vihjeellä harja_koukku_vihje); haku muuttaa
## Askel ja kierto koukulle (kuten nupille): sivusta hahmo astuu seinää kohti, suihkun alla koukku on käden ulottuvilla.
const HARJA_ASKEL_SIVUSSA := Vector3(0.05, 0, -0.45)
const SAIPPUA := 0.55  # vaahtoa sekunnissa [E] pohjassa
const HUUHTELU := 0.5  # vaahto lähtee suihkun alla sekunnissa
const PESTY_VAAHTO := 0.8  # vaahtoa vähintään ennen huuhtelua
const KYLMA_T := 9.0  # kylmän veden lämpö (°C)
const KUUMA_T := 62.0  # varaajan vesi täynnä
const HYVA := Vector2(35.5, 41.0)  # mukava lämpö
const VARAAJA_AIKA := 75.0  # täysi varaaja tyhjenee näin monessa sekunnissa täysin kuumalla
const VIIVE := 1.3  # termostaatin aikavakio (s)
const PIIKKI_VALI := Vector2(14.0, 22.0)  # keittiön hanan heitot
const PIIKKI_KESTO := 3.5

## Huudot: tilanne -> [[puhuja ("" = kuka tahansa kuulolla oleva), repliikki]]. Santtu tietää, mitä mökin suihkussa unohtuu.
const HUUDOT := {
	"alku": [["helena", "Muista pestä kunnolla! Ja pallien alta kans."], ["helena", "Ootko siellä kauan? Muista sitte kaikki paikat!"], ["santtu", "Muista pestä pallien alta!"], ["santtu", "Ja pallien alta sitte! Muista pestä pallien alta!"],
		["", "Muista pestä pallien alta! Siellä se haju asuu."]],
	"lotraus": [["", "Varaaja on pieni, älä lotraa lämpimällä!"], ["santtu", "Lämmin vesi loppuu, jos sää lotraat!"]],
	"pallit": [["helena", "Pallien alta! Santtu käski muistuttaa."], ["helena", "No pesitkö sieltä pallien alta?"], ["santtu", "Pallien alta! Mää kuulen kyllä, jos et pese."], ["santtu", "Nostat vähän ja saippuaa alle. Pallien alta!"],
		["santtu", "Muistiko pestä pallien alta? Ei se ite lähe."], ["", "Muista ne pallien alustat!"]],
	"kainalot": [["helena", "Kainalot kans, mää nukun siinä vieressä!"], ["santtu", "Kainalot kans! Pelkkä vesi ei auta."], ["", "Kainaloihin saippuaa, ei vaan vettä!"]],
	"jalat": [["helena", "Varpaanvälit! Ja kuivaa lattia sen jäläkeen."], ["santtu", "Varpaanvälit! Äiti aina sano, että varpaanvälit."], ["", "Jalat kans, ne on koko päivän kengissä!"]],
	"selka": [["helena", "Selkä! Harjalla yletät."], ["santtu", "Selkä! Ota se harja koukusta, kyllä sillä yletät."], ["", "Selkä jää aina pesemättä. Harjalla yltää!"]],
	"hiukset": [["helena", "Ota mun samppoota, se vihree pullo. Vähän!"], ["santtu", "Tukka kans. Se haisee vielä eilisiltä."], ["", "Tukka pestään ensimmäisenä!"]],
	"saippua_vedessa": [["helena", "Sivuun saippuoimaan! Kampaajana mää tiiän nää."], ["", "Ei se saippua tartu suihkun alla. Astu sivuun!"], ["santtu", "Sivuun saippuoimaan, huuhtelet vasta sitten!"]],
	"kuuma": [["helena", "Mitä sää huuat? Käännä kylmempää!"], ["", "Älä keitä ittees! Kylmää sekaan!"], ["santtu", "Kuuluu tänne asti, että polttaa. Käännä viileemmälle!"]],
	"kylma": [["helena", "Lämpimämmälle! Mää en lämmitä sua sen jäläkeen."], ["", "Ähkii ku uimarannalla toukokuussa. Lämpöä!"], ["santtu", "Kylmä suihku karaisee! Mut käännä vähän lämpimämmälle."]],
	"loppumassa": [["santtu", "Varaaja loppuu! Pidä kiirettä!"], ["", "Lämmin vesi loppuu kohta!"]],
	"loppui": [["santtu", "No nyt se loppu. Karaisevaa!"], ["", "Kylmää tulee. Nopeesti loppuun!"]],
	"piikki": [["helena", "Mää lasken kahvivettä, kohta se kuumenee!"], ["santtu", "Mää lasken keittiössä kahvivettä, kohta suihku kuumenee!"], ["santtu", "Varo, avaan keittiön hanan!"]],
	"piikki_ohi": [["helena", "Anteeks! Se olin mää, tiskasin."], ["", "Joku laski vettä! Varo kuumaa!"]],
	"odotus": [["helena", "Nukahitko sää sinne?"], ["santtu", "Ootko nukahtanu sinne? Vesi maksaa!"], ["", "Pese, älä vaan seiso!"]],
	"hyva": [["helena", "Tuoksuu hyvältä tänne asti! Kahvi on valmista."], ["santtu", "No nyt tuoksuu ihmiseltä!"], ["", "Puhdasta tuli. Kuulu hyvältä."]],
	"pallit_jai": [["helena", "Pallien alta jäi. Takasin!"], ["santtu", "Pallien alta jäi! Mää haistan sen tänne asti."], ["", "Pallien alta jäi pesemättä, tiiän kyllä."]],
}
const LINES := {
	"alku": ["No niin, vettä niskaan.", "Suihkuun. Kunhan lämmin riittää."],
	"kuuma": ["AU! Kuumaa!", "Polttaa!", "Ai saakeli, kuumaa!"],
	"kylma": ["Brrr!", "Hyi, kylmää!", "Huh huh huh!"],
	"pesty": ["%s puhtaat.", "%s pesty."],
	"valmis": ["Kaikki pesty. Hana kiinni.", "Puhdas kuin pulmunen."],
}

var huutelijat: Array = []
var player_look: Dictionary = {}
var nayta: Array = []  # solmut, jotka pelin kamera tarvitsee näkyviin (mökin portal_extras: täyskorkeat seinät)
var drunk := 0.0
var kerrostalo := false  # Kajaanin kämpässä ei ole pientä varaajaa: lämmin vesi ei lopu
var autopilot := false  # testit: peli pelaa itsensä
var autopilot_unohda := ""  # testit: tämä kohta jää pesemättä
var testi_ohjaus := false  # testit: tila asetetaan suoraan (_valittu, _hankaa, _alla_kohde), syötettä ei lueta

var _cam: Camera3D
var _prev_cam: Camera3D
var _hud: CanvasLayer
var _hud_c: Control
var _keys: Control
var _fade: ColorRect
var _piv: Node3D
var _ch: Node3D
var _naytetyt: Array = []
var _huutelu := Huutelu.new()
var _phase := "alku"
var _t := 0.0
var _peli_t := 0.0
var _ended := false
var _done := false
var _say := ""
var _say_t := 0.0
# Vesi ja lämpö
var _saato := 0.55  # termostaatin asento 0 (kylmä) .. 1 (kuuma)
var _saato_oli := 0.55
var _nuppi: Node3D  # kääntyvä termostaatin nuppi
var _nuppi_t := 0.0  # oikea käsi nupilla vielä näin kauan (s) säädön jälkeen
var _nuppi_w := 0.0  # kierto nuppia kohti (0..1, pehmeä)
var _nuppi_valmis := false  # hahmo on kääntynyt nupin eteen (_asento), käsi saa tarttua
var _nuppi_ote := false  # oikean käden sormet nupin ympärillä (Ote.tartu)
var _harja: Node3D  # selkäharja: koukussa pelin lapsi, kädessä _harja_kiinni-luukiinnityksen lapsi
var _harja_kiinni: BoneAttachment3D  # oikean käden luu (hand_r)
var _harja_kadessa := false
var _harja_siirto := -1.0  # >= 0: käsi matkalla koukulle (s); HARJA_HAKU:n kohdalla harja vaihtaa paikkaa
var _harja_alku := Transform3D()  # käden luu siirron alussa (hahmon avaruus)
var _harja_mista := Transform3D()  # käsi koukulla harjan vaihtuessa: siitä liu'utaan seuraavaan asentoon
var _harja_jalkeen := 9.0  # aika harjan vaihdosta (s)
var _harja_w := 0.0  # askel koukulle (0..1, pehmeä)
var _harja_veto_t := 0.0  # vedon vaihe (s)
var _nuppi_vp: SubViewport  # termostaatin lähikuva: oma kamera samaan maailmaan hanan takaa-sivulta
var _nuppi_kuva: TextureRect
var _nuppi_kuva_w := 0.0  # lähikuvan näkyvyys (0..1)
var _vesi_t := 20.0  # suihkusta tulevan veden lämpö nyt
var _varaaja := 1.0
var _piikki := 0.0  # keittiön hanan heitto (°C), vaimenee
var _piikki_t := 0.0  # seuraavaan heittoon
var _piikki_varoitus := -1.0  # varoitettu heitto tulee tämän ajan päästä
var _keho := 0.5  # tuntuma 0 (jäässä) .. 0.5 hyvä .. 1 (palaa)
var _poltto := 0.0  # sekunteja liian kuumassa
var _vilu := 0.0  # sekunteja liian kylmässä
var _loppumassa_sanottu := false
var _loppui_sanottu := false
# Pesu
var _valittu := 0
var _vaahto: Array[float] = []
var _max_vaahto: Array[float] = []
var _pesty: Array[bool] = []
var _alla := 0.0  # 0 sivussa .. 1 suihkun alla (pehmeä siirtymä)
var _alla_kohde := 1.0
var _hankaa := false
var _hankaa_t := 0.0
var _jouten := 0.0
var _muistutus_t := 12.0
var _saippua_vedessa_t := 0.0
var _saippua_huomautettu := false
var _sanottu_kuuma := 0.0
var _sanottu_kylma := 0.0
# Grafiikka
var _vaahdot: Array = []  # kohta -> [Node3D, ...] (parikohdilla kaksi)
# Suihkun pisarat: oma simulaatio (_sada) MultiMeshinä, jotta jokainen pisara päättyy hahmon pintaan.
const PISARAT := 360
const PISARA_ELINAIKA := 0.55  # suuttimesta lattiaan
var _pisarat: MultiMeshInstance3D
var _pisarat_paalla := true
var _pis_p := PackedVector3Array()
var _pis_v := PackedVector3Array()
var _pis_ika := PackedFloat32Array()  # < 0 = vapaa
var _pis_suku := PackedByteArray()  # 0 = suuttimesta, 1–2 = kehosta kimmonnut roiske, 3 = vartaloa pitkin valuva
var _osuma_p := Vector3.ZERO  # _osuu: viimeinen paikka esteen ulkopuolella
var _osuma_n := Vector3.UP  # _osuu: esteen pinnan normaali siinä
var _pis_kertyma := 0.0
var testi_esteet: Array = []  # testit: viimeisimmät kehon esteet [a, b, säde] pelin avaruudessa
var _roiske: CPUParticles3D
const HOYRY_N := 18  # höyryhattaroita enintään
const HOYRY_PAIKKA := Vector3(0, 1.45, 0.5)  # höyry syntyy tämän ympärille (laatikko ±0,25 m)
const HOYRY_PIILO := 0.999  # käyttämätön hattara: piirretään (materiaali pysyy valmiina), ei näy
var _hoyryt: Array[MeshInstance3D] = []
var _hoyry_tila: Array[Dictionary] = []
var _hoyry_kertyma := 0.0  # syntyviä hattaroita kertynyt
var _kuplat: CPUParticles3D
var _virta_mat: StandardMaterial3D
var _aani: AudioStreamPlayer3D
var _hankaus_aani: AudioStreamPlayer3D  # saippuoivien käsien hankaus (silmukka), voimakkuus seuraa hankausta
var _hankaus_w := 0.0
var _ap_t := 0.0  # autopilotin vaiheen aika
var _ap_vaihe := 0
var _yaw := atan2(-ETU.x, -ETU.z)
var _lotraus_t := 0.0


func _ready() -> void:
	add_to_group("minipeli")
	for i in OSAT.size():
		_vaahto.append(0.0)
		_max_vaahto.append(0.0)
		_pesty.append(false)
	_prev_cam = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_cam.fov = 52.0
	_cam.near = 0.05
	add_child(_cam)
	_cam.current = true
	for n: Node3D in nayta:
		if is_instance_valid(n) and not n.visible:
			n.visible = true
			_naytetyt.append(n)
	var valo := OmniLight3D.new()  # lämmin täytevalo kasvoille: pesuhuoneen valo on sinertävä
	valo.position = Vector3(-0.2, 2.05, 1.3)
	valo.omni_range = 3.0
	valo.light_energy = 0.75
	valo.light_color = Color(1.0, 0.9, 0.76)
	add_child(valo)
	_piv = Node3D.new()
	add_child(_piv)
	var look: Dictionary = (player_look if not player_look.is_empty() else Looks.player()).duplicate(true)
	_ch = Looks.make(_piv, Cutscene.sauna_look(look))
	_piv.position = ALLA
	_piv.rotation.y = atan2(-ETU.x, -ETU.z)
	_ch.play("Idle", 0.0)
	_ch.refresh_pose()
	_seisonta()
	_rakenna_vaahdot()
	_rakenna_vesi()
	_rakenna_nuppi()
	_rakenna_harja()
	_build_hud()
	_huutelu.rivit = HUUDOT
	_huutelu.huudettu.connect(func(nimi: String, rivi: String) -> void: huuto.emit(nimi, rivi))
	_piikki_t = randf_range(PIIKKI_VALI.x, PIIKKI_VALI.y)
	_vesi_t = _sekoitus()
	_rajaa()
	Sfx.play("hana_auki", -4.0)
	_aani = Sfx.loop_on(self, "hana_vesi", -5.0)
	_aani.position = SUUTIN
	_hankaus_aani = Sfx.loop_on(_piv, "suihku_hankaus", -80.0)
	_hankaus_aani.position = Vector3(0, 1.1, 0)
	_sano(LINES.alku.pick_random(), 2.4)


# --- Rakentaminen -------------------------------------------------------------------------------------------------------

## Vaahtopilvet: jokaisella kohdalla kuplarypäs luussa (parikohdilla myös peilattu toinen puoli). Kuplat eri kokoisia ja
## hieman eri sävyisiä, rypäs kasvaa vaahdon mukana. Pallien alustan vaahto peittää samalla haaran.
func _rakenna_vaahdot() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.97, 0.97, 0.95)
	mat.roughness = 0.35
	mat.rim_enabled = true
	mat.rim = 0.4
	var mat2 := mat.duplicate() as StandardMaterial3D
	mat2.albedo_color = Color(0.9, 0.93, 0.96)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for o: Dictionary in OSAT:
		var lista: Array = []
		for puoli: float in ([1.0, -1.0] if o.pari else [1.0]):
			var n := Node3D.new()
			n.name = "Vaahto_%s" % o.id
			var r: Vector3 = o.r
			for k in 26:
				var s := MeshInstance3D.new()
				var sm := SphereMesh.new()
				var sade := rng.randf_range(0.011, 0.026)
				sm.radius = sade
				sm.height = sade * 2.0
				sm.radial_segments = 10
				sm.rings = 5
				s.mesh = sm
				s.material_override = mat if k % 3 else mat2
				var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
				if d.length() > 1.0:
					d = d.normalized()
				s.position = Vector3(d.x * r.x, d.y * r.y, d.z * r.z)
				s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				n.add_child(s)
			if o.id == "pallit":  # etuosaan isoja kuplia: pilvi on umpinainen eikä rengas
				for k in 9:
					var s := MeshInstance3D.new()
					var sm := SphereMesh.new()
					sm.radius = rng.randf_range(0.028, 0.04)
					sm.height = sm.radius * 2.0
					sm.radial_segments = 12
					sm.rings = 6
					s.mesh = sm
					s.material_override = mat if k % 3 else mat2
					s.position = Vector3(rng.randf_range(-0.045, 0.045), rng.randf_range(-0.045, 0.045), -r.z - rng.randf_range(0.0, 0.03))
					s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					n.add_child(s)
			var luu: String = o.luu
			var off: Vector3 = o.o
			if puoli < 0.0:
				luu = luu.replace("_l", "_r")
				off.x = -off.x
			n.set_meta("pehmea", true)  # vaahto saa olla iholla ja sen sisässä
			if o.id == "kainalot":  # kainalokuopassa: paikka lasketaan joka ruutu olkanivelestä (_kainalo)
				n.set_meta("puoli", puoli)
				_ch.add_child(n)
				n.position = _kainalo(puoli)
			else:
				_ch.attach(luu, n, off)
			n.scale = Vector3.ONE * 0.001
			n.visible = false
			lista.append(n)
		_vaahdot.append(lista)


## Vesi: käsisuihkun suihku hiukkasina (pitkät pisarat lentoradan suuntaan), roiske lattialle, hahmon pinnalta valuva vesi,
## höyry kuumalla ja saippuakuplat hangatessa.
func _rakenna_vesi() -> void:
	# Vesi: ohuet vaaleat viirut läpinäkymättöminä ja varjostamattomina. Läpikuultavana vesi piirtyi ensimmäiset sekunnit
	# kaulan kohdalle mustana pehmeänä läiskänä (uuden läpikuultavan hiukkasmateriaalin käännös; läpinäkymätön ei).
	_virta_mat = StandardMaterial3D.new()
	_virta_mat.albedo_color = Color(0.84, 0.9, 0.96)
	_virta_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var pisara := CylinderMesh.new()
	pisara.top_radius = 0.0025
	pisara.bottom_radius = 0.0025
	pisara.height = 0.07
	pisara.radial_segments = 4
	pisara.rings = 1
	pisara.material = _virta_mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = pisara
	mm.instance_count = PISARAT
	_pisarat = MultiMeshInstance3D.new()
	_pisarat.multimesh = mm
	_pisarat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pisarat.custom_aabb = AABB(Vector3(-1.0, -0.1, -0.2), Vector3(2.0, 2.2, 1.8))  # piilotetut pisarat eivät kutista rajoja
	add_child(_pisarat)
	_pis_p.resize(PISARAT)
	_pis_v.resize(PISARAT)
	_pis_ika.resize(PISARAT)
	_pis_ika.fill(-1.0)
	_pis_suku.resize(PISARAT)
	for i in PISARAT:
		mm.set_instance_transform(i, PISARA_PIILO)
	var tippa := SphereMesh.new()
	tippa.radius = 0.006
	tippa.height = 0.012
	tippa.radial_segments = 6
	tippa.rings = 3
	tippa.material = _virta_mat
	_roiske = _hiukkaset(tippa, 90, 0.35)
	_roiske.direction = Vector3.UP
	_roiske.spread = 55.0
	_roiske.initial_velocity_min = 0.6
	_roiske.initial_velocity_max = 1.3
	_roiske.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_roiske.emission_sphere_radius = 0.08
	# Höyry: pehmeäreunaiset hattarat (säteittäinen liukuväri) aina kameraan päin.
	var pilvi := QuadMesh.new()
	pilvi.size = Vector2(0.22, 0.22)
	# Kuva tehdään heti (GradientTexture2D valmistuu taustalla ja on ensimmäiset ruudut musta).
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length() / 31.5
			img.set_pixel(x, y, Color(1, 1, 1, 0.22 * clampf(1.0 - d, 0.0, 1.0) ** 1.5))
	var tex := ImageTexture.create_from_image(img)
	var hm := StandardMaterial3D.new()
	hm.albedo_texture = tex
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hm.billboard_keep_scale = true
	pilvi.material = hm
	# Hattarat ovat omia verkkojaan, joiden läpinäkyvyyttä ohjataan itse (ei CPUParticles3D:tä eikä pistevärejä):
	# hiukkasjärjestelmän höyry piirtyi ensimmäisen sekunnin mustana läiskänä kaulan kohdalle (V-991). Hattarat ovat
	# näkyvissä alusta asti lähes läpinäkyvinä, joten materiaali on valmis jo alun mustan häivytyksen aikana.
	for i in HOYRY_N:
		var mi := MeshInstance3D.new()
		mi.mesh = pilvi
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.transparency = HOYRY_PIILO
		mi.position = HOYRY_PAIKKA
		add_child(mi)
		_hoyryt.append(mi)
		_hoyry_tila.append({"ika": -1.0, "elinaika": 1.0, "v": Vector3.ZERO, "koko": 1.0})
	var kupla := SphereMesh.new()
	kupla.radius = 0.008
	kupla.height = 0.016
	kupla.radial_segments = 8
	kupla.rings = 4
	var km := StandardMaterial3D.new()
	km.albedo_color = Color(0.95, 0.97, 1.0, 0.7)
	km.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	km.rim_enabled = true
	km.rim = 1.0
	km.roughness = 0.1
	kupla.material = km
	_kuplat = _hiukkaset(kupla, 30, 0.8)
	_kuplat.direction = Vector3.UP
	_kuplat.spread = 70.0
	_kuplat.initial_velocity_min = 0.15
	_kuplat.initial_velocity_max = 0.45
	_kuplat.gravity = Vector3(0, -0.4, 0)
	_kuplat.emitting = false


## Termostaatin nuppi hanan yhdistetyn verkon nupin päälle (hieman isompi, peittää sen): kromattu, pitkittäiset urat
## otteeksi, päädyssä punainen 38 °C:n turvanappi, ja osoitinviiva, joka kiertää hanan rungon sini-punaisen asteikon ohi.
func _rakenna_nuppi() -> void:
	var kromi := StandardMaterial3D.new()
	kromi.albedo_color = Color(0.8, 0.81, 0.83)
	kromi.metallic = 1.0
	kromi.roughness = 0.14
	var tumma := kromi.duplicate() as StandardMaterial3D
	tumma.albedo_color = Color(0.45, 0.46, 0.48)
	tumma.roughness = 0.3
	_nuppi = Node3D.new()
	_nuppi.name = "Termostaatti"
	_nuppi.position = NUPPI
	add_child(_nuppi)
	var runko := CylinderMesh.new()
	runko.top_radius = NUPPI_R
	runko.bottom_radius = NUPPI_R
	runko.height = 0.041
	runko.radial_segments = 32
	_nuppi.add_child(_osa(runko, kromi, Vector3(0.0265, 0, 0), Basis(Vector3.BACK, PI / 2.0)))
	var ura := BoxMesh.new()  # urat: pitkittäiset rivat, joiden välit tummempia
	ura.size = Vector3(0.033, 0.0035, 0.004)
	for k in 20:
		var a := TAU * k / 20.0
		_nuppi.add_child(_osa(ura, tumma, Vector3(0.0265, cos(a) * 0.0348, sin(a) * 0.0348), Basis(Vector3.RIGHT, a)))
	var nappi := CylinderMesh.new()  # punainen turvanappi päädyssä
	nappi.top_radius = 0.009
	nappi.bottom_radius = 0.009
	nappi.height = 0.006
	var punainen := StandardMaterial3D.new()
	punainen.albedo_color = Color(0.85, 0.08, 0.06)
	punainen.roughness = 0.35
	_nuppi.add_child(_osa(nappi, punainen, Vector3(0.048, 0.016, 0), Basis(Vector3.BACK, PI / 2.0)))
	var viiva := BoxMesh.new()  # osoitin: musta viiva nupin kyljessä ja päädyssä
	viiva.size = Vector3(0.036, 0.004, 0.003)
	var musta := StandardMaterial3D.new()
	musta.albedo_color = Color(0.05, 0.05, 0.05)
	_nuppi.add_child(_osa(viiva, musta, Vector3(0.0265, 0.0352, 0), Basis()))
	# Asteikko hanan rungossa nupin vieressä (ei käänny): sininen kylmän ja punainen kuuman puolella.
	var merkki := BoxMesh.new()
	merkki.size = Vector3(0.006, 0.0025, 0.01)
	for puoli: float in [-1.0, 1.0]:
		var vm := StandardMaterial3D.new()
		vm.albedo_color = Color(0.1, 0.3, 0.85) if puoli < 0.0 else Color(0.85, 0.1, 0.08)
		var a := puoli * NUPPI_KULMA * 0.75
		add_child(_osa(merkki, vm, NUPPI + Vector3(-0.006, cos(a) * 0.0285, sin(a) * 0.0285), Basis(Vector3.RIGHT, a)))
	_nuppi.rotation.x = lerpf(-NUPPI_KULMA, NUPPI_KULMA, _saato)


## Selkäharja ja koukku (ks. HARJA_KOUKKU). Harjan osat harjan omassa avaruudessa: lakattu koivu (syyt varren suuntaan),
## litteä soikea varsi, soikea harjaspää, harjakset tupsuina (luonnonharjaksen vaalea ja tumma sekaisin) ja puuvillanaru
## varren päässä. Koukku on kromattu tappi ylöspäin käännetyllä kärjellä.
func _rakenna_harja() -> void:
	var koivu := Color(0.84, 0.68, 0.46)
	var puu := Kalusteet.puu(koivu, 1, 0.45)
	var puu_paa := Kalusteet.puu(koivu, 2, 0.45)  # pään verkon Z on harjan Y
	_harja = Node3D.new()
	_harja.name = "Selkaharja"
	var varsi := CylinderMesh.new()
	varsi.top_radius = 0.0145
	varsi.bottom_radius = 0.0132
	varsi.height = 0.30
	varsi.radial_segments = 20
	var litistys := Basis.from_scale(Vector3(1.15, 1.0, 0.62))
	_harja.add_child(_osa(varsi, puu, Vector3(0, 0.11, 0), litistys))
	var paaty := SphereMesh.new()
	paaty.radius = 0.0132
	paaty.height = 0.0264
	paaty.radial_segments = 16
	paaty.rings = 8
	_harja.add_child(_osa(paaty, puu, Vector3(0, -0.04, 0), litistys))
	var reika := CylinderMesh.new()  # ripustusreikä varren läpi
	reika.top_radius = 0.0042
	reika.bottom_radius = 0.0042
	reika.height = 0.0175
	var musta := StandardMaterial3D.new()
	musta.albedo_color = Color(0.06, 0.05, 0.04)
	_harja.add_child(_osa(reika, musta, Vector3(0, -0.022, 0), Basis(Vector3.RIGHT, PI / 2.0)))
	var naru := TorusMesh.new()  # lenkki varren päästä, koukussa tapin ympäri (lenkin taso harjan XY)
	naru.inner_radius = 0.0085
	naru.outer_radius = 0.011
	naru.rings = 24
	naru.ring_segments = 6
	var naru_mat := StandardMaterial3D.new()
	naru_mat.albedo_color = Color(0.86, 0.84, 0.78)
	naru_mat.roughness = 0.95
	_harja.add_child(_osa(naru, naru_mat, Vector3(0, -0.0475, 0), Basis.from_scale(Vector3(1.0, 2.82, 1.0)) * Basis(Vector3.RIGHT, PI / 2.0)))
	var laatta := CylinderMesh.new()  # harjaspää: soikea laatta, 13 x 6,8 x 2,2 cm
	laatta.top_radius = 0.034
	laatta.bottom_radius = 0.034
	laatta.height = 0.022
	laatta.radial_segments = 28
	_harja.add_child(_osa(laatta, puu_paa, Vector3(0, HARJA_PAA, 0), Basis.from_scale(Vector3(1.0, 1.92, 1.0)) * Basis(Vector3.RIGHT, PI / 2.0)))
	var tupsu := CylinderMesh.new()
	tupsu.top_radius = 0.0034
	tupsu.bottom_radius = 0.0027
	tupsu.height = HARJA_KARKI - 0.011
	tupsu.radial_segments = 6
	tupsu.rings = 1
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = tupsu
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var paikat: Array[Vector2] = []
	var vali := 0.0102
	for iy in range(-7, 8):
		for ix in range(-4, 5):
			var q := Vector2((ix + (0.5 if iy % 2 != 0 else 0.0)) * vali, iy * vali * 0.87)
			if pow(q.x / 0.0275, 2) + pow(q.y / 0.059, 2) <= 1.0:
				paikat.append(q)
	mm.instance_count = paikat.size()
	for i in paikat.size():
		var kallistus := Basis(Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), 0).normalized(), rng.randf_range(0.0, 0.07))
		var pituus := rng.randf_range(0.92, 1.04)
		var b := kallistus * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1, pituus, 1))
		mm.set_instance_transform(i, Transform3D(b, Vector3(paikat[i].x, HARJA_PAA + paikat[i].y, 0.011 + tupsu.height * pituus * 0.5)))
		var tumma := rng.randf() < 0.3
		mm.set_instance_color(i, Color(0.42, 0.31, 0.2) if tumma else Color(0.8, 0.7, 0.52).darkened(rng.randf_range(0.0, 0.12)))
	var harjakset := MultiMeshInstance3D.new()
	harjakset.multimesh = mm
	var harjas_mat := StandardMaterial3D.new()
	harjas_mat.vertex_color_use_as_albedo = true
	harjas_mat.roughness = 0.85
	harjakset.material_override = harjas_mat
	_harja.add_child(harjakset)
	add_child(_harja)
	_harja.transform = _harja_koukussa()
	var kromi := StandardMaterial3D.new()
	kromi.albedo_color = Color(0.8, 0.81, 0.83)
	kromi.metallic = 1.0
	kromi.roughness = 0.14
	var koukku := Node3D.new()
	koukku.name = "Harjakoukku"
	koukku.position = HARJA_KOUKKU
	add_child(koukku)
	var ruusuke := CylinderMesh.new()
	ruusuke.top_radius = 0.011
	ruusuke.bottom_radius = 0.013
	ruusuke.height = 0.006
	koukku.add_child(_osa(ruusuke, kromi, Vector3(0, 0, 0.003), Basis(Vector3.RIGHT, PI / 2.0)))
	var tappi := CylinderMesh.new()
	tappi.top_radius = 0.0045
	tappi.bottom_radius = 0.0045
	tappi.height = 0.055
	tappi.radial_segments = 12
	koukku.add_child(_osa(tappi, kromi, Vector3(0, 0, 0.0305), Basis(Vector3.RIGHT, PI / 2.0)))
	var karki := CylinderMesh.new()
	karki.top_radius = 0.0045
	karki.bottom_radius = 0.0045
	karki.height = 0.014
	karki.radial_segments = 12
	koukku.add_child(_osa(karki, kromi, Vector3(0, 0.0065, 0.056), Basis()))
	var nuppi := SphereMesh.new()
	nuppi.radius = 0.0058
	nuppi.height = 0.0116
	koukku.add_child(_osa(nuppi, kromi, Vector3(0, 0.0135, 0.056), Basis()))


## Harja koukussa (pelin avaruus): varren pää ylhäällä, harjakset huoneeseen päin ja selkä 2 cm seinästä (sormet mahtuvat
## varren taakse), narulenkin sisäreuna (7,15 cm otteesta) tapin päällä.
func _harja_koukussa() -> Transform3D:
	var b := Basis(Vector3.UP, deg_to_rad(harja_koukku_kierto)) * Basis(Vector3.LEFT, Vector3.DOWN, Vector3.BACK)
	var seinasta := 0.032 if b.z.z > 0.5 else HARJA_KARKI + 0.016 if b.z.z < -0.5 else 0.045  # selkä, harjakset tai kylki seinään
	return Transform3D(b, HARJA_KOUKKU + Vector3(0, 0.0045 - 0.0715, seinasta))


## Harjan varren sylinteriote (sovitetaan kerran, välimuistiin kuten Ote.tartu).
func _harja_ote() -> Dictionary:
	var opts := {"oblique": 0.12}
	var avain := Ote.tartu_avain("_r", HARJA_R, opts)
	if not _ch.has_meta(avain):
		opts = opts.merged({"sivuava": true})
		_ch.set_meta(avain, Ote.solve(_ch, "_r", HARJA_R, opts, Ote.fit(_ch, "_r", HARJA_R, opts)))
	return _ch.get_meta(avain)


## Oikean käden luun tavoiteasento (hahmon avaruus), kun harja on asennossa b (hahmon avaruus, harjan oma kanta).
func _harja_kahva(b: Transform3D) -> Transform3D:
	var g := _harja_ote()
	if g.is_empty():
		return Transform3D(Basis(), b.origin)
	return Ote.kasi(g, b.origin, b.basis.y, b.basis * (harja_ote.kammen as Vector3), b.basis * (harja_ote.sormet as Vector3))


## Harja tarvitaan kädessä, kun valittu kohta pestään harjalla (HARJAT) eikä termostaattia säädetä; muuten se viedään
## koukkuun (käsi tarvitaan muualle, nuppi tai pelin loppu).
func _harja_haluttu() -> bool:
	return _phase == "pesu" and _nuppi_t <= 0.0 and HARJAT.has(OSAT[_valittu].id)


## Hankaako käsi nyt: harjakohdissa vasta, kun harja on kädessä, ja siirron ajan ei missään.
func _hankaa_nyt() -> bool:
	if not _hankaa:
		return false
	if _harja_siirto >= 0.0 or _harja_haluttu() != _harja_kadessa:
		return false
	return not HARJAT.has(OSAT[_valittu].id) or _harja_kadessa


## Oikea käsi ja harja joka ruutu: siirto koukulle (askel ensin, _asento) ja harjan vaihto käteen tai koukkuun, tai harjaus.
## Palauttaa true, kun oikea käsi on käytetty.
func _harja_vuoro() -> bool:
	var dt := get_process_delta_time()
	_harja_jalkeen += dt
	if _harja_siirto < 0.0 and _harja_haluttu() != _harja_kadessa and _harja_w > 0.85 and not _nuppi_ote:
		_harja_siirto = 0.0
		_harja_alku = _kaden_luu()
	if _harja_siirto >= 0.0:
		_harja_siirto += dt
		var k := _harja_kahva(_ch.global_transform.affine_inverse() * global_transform * _harja_koukussa())
		var s := smoothstep(0.0, HARJA_HAKU * 0.8, _harja_siirto)
		_ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", _harja_alku.origin.lerp(k.origin, s), k.origin + harja_koukku_vihje)
		if harja_matka_paino:
			_ch.set_ik_orient("arm_r", k.basis, s)
		else:
			_ch.set_ik_orient("arm_r", _harja_alku.basis.slerp(k.basis, s), 1.0)
		ik_kohteet["r"] = k.origin
		if _harja_siirto >= HARJA_HAKU:
			_harja_siirto = -1.0
			_harja_mista = k
			_harja_jalkeen = 0.0
			if _harja_kadessa:
				_harja_koukkuun()
			else:
				_harja_kateen()
		return true
	if _harja_kadessa and _hankaa_nyt() and HARJAT.has(OSAT[_valittu].id):
		_kasi_harjaan(OSAT[_valittu].id)
		return true
	if _harja_jalkeen < 0.35 and not _hankaa_nyt():  # koukulta lepoon: IK:n paino häivytetään animaatioon
		_ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", _harja_mista.origin, _harja_mista.origin + harja_koukku_vihje)
		_ch.set_ik_orient("arm_r", _harja_mista.basis, 1.0)
		_ch.set_ik_weight("arm_r", 1.0 - smoothstep(0.0, 0.35, _harja_jalkeen))
		return true
	return false


## Oikean käden luu hahmon avaruudessa (skaalaus pois).
func _kaden_luu() -> Transform3D:
	var sk: Skeleton3D = _ch.skeleton
	var a: Transform3D = _ch.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("hand_r"))
	return Transform3D(a.basis.orthonormalized(), a.origin)


## Harja käteen: luukiinnityksen lapseksi niin, että se on otteen mukaisessa paikassa kämmenessä (käden todellisesta
## asennosta, skaalaus pois). Sormet varren ympäri.
func _harja_kateen() -> void:
	var g := _harja_ote()
	var sk: Skeleton3D = _ch.skeleton
	if _harja_kiinni == null:
		_harja_kiinni = BoneAttachment3D.new()
		_harja_kiinni.name = "Harja_r"
		_harja_kiinni.bone_name = "hand_r"
		sk.add_child(_harja_kiinni)
	var r := _harja_kahva(Transform3D()).affine_inverse()  # harja käden kannassa
	var a: Transform3D = _ch.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("hand_r"))  # skaalauksineen
	_harja.get_parent().remove_child(_harja)
	_harja_kiinni.add_child(_harja)
	_harja.transform = a.affine_inverse() * Transform3D(a.basis.orthonormalized(), a.origin) * r
	if not g.is_empty():
		_ch.set_grip("_r", g.rots)
	_harja_kadessa = true


func _harja_koukkuun() -> void:
	_harja.get_parent().remove_child(_harja)
	add_child(_harja)
	_harja.transform = _harja_koukussa()
	_ch.clear_grip("_r")
	_harja_kadessa = false


## Harjaus (HARJAT-rivi): harjasten kärjet kohtaan, varsi kohtisuoraan harjaksiin nähden ja veto varren suuntaan.
var harja_kohde := Transform3D()  # testit: harjan tavoiteasento hahmon avaruudessa
func _kasi_harjaan(avain: String) -> void:
	var h: Dictionary = harjat[avain]
	var n: Vector3 = (h.harjas as Vector3).normalized()
	var u: Vector3 = h.varsi
	u = (u - n * u.dot(n)).normalized()  # harjaspäästä otteeseen
	_harja_veto_t += get_process_delta_time()
	var veto := sin(_harja_veto_t * 7.0) * float(h.veto) * testi_pyor
	var c := kohta_nyt(avain) + (h.kohta as Vector3)
	var y := -u
	var b := Transform3D(Basis(y.cross(n), y, n), c - n * HARJA_KARKI + u * (HARJA_PAA + veto))
	harja_kohde = b
	var k := _harja_kahva(b)
	if _harja_jalkeen < 0.35:  # koukulta harjaukseen liukuen
		k = _harja_mista.interpolate_with(k, smoothstep(0.0, 0.35, _harja_jalkeen))
	_ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", k.origin, b.origin + (h.vihje as Vector3))
	_ch.set_ik_orient("arm_r", k.basis, 1.0)
	ik_kohteet["r"] = k.origin


func _osa(mesh: Mesh, mat: Material, paikka: Vector3, asento: Basis) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = Transform3D(asento, paikka)
	return mi


## Höyryhattarat: syntyvät suihkun ympärille noin 7 sekunnissa, nousevat hitaasti, syttyvät neljänneksessä elinajastaan ja
## hälvenevät loppuajan (kuten entinen hiukkasjärjestelmän liukuväri).
func _hoyryta(delta: float, tulee: bool) -> void:
	if tulee:
		_hoyry_kertyma += delta * HOYRY_N / 2.6
	else:
		_hoyry_kertyma = 0.0
	for i in HOYRY_N:
		var h: Dictionary = _hoyry_tila[i]
		var mi := _hoyryt[i]
		if h.ika < 0.0:
			if _hoyry_kertyma < 1.0:
				continue
			_hoyry_kertyma -= 1.0
			h.ika = 0.0
			h.elinaika = 2.6 * randf_range(0.7, 1.0)
			h.v = Vector3.UP.rotated(Vector3.RIGHT, deg_to_rad(randf_range(-30, 30))).rotated(Vector3.UP, randf() * TAU) * randf_range(0.12, 0.3)
			h.koko = randf_range(0.8, 2.2)
			mi.position = HOYRY_PAIKKA + Vector3(randf_range(-0.25, 0.25), randf_range(-0.25, 0.25), randf_range(-0.25, 0.25))
		h.ika += delta
		var t: float = h.ika / h.elinaika
		if t >= 1.0:
			h.ika = -1.0
			mi.transparency = HOYRY_PIILO
			continue
		h.v += Vector3(0, 0.05, 0) * delta
		mi.position += h.v * delta
		mi.scale = Vector3.ONE * h.koko
		mi.transparency = 1.0 - (t / 0.25 if t < 0.25 else (1.0 - t) / 0.75)


const PISARA_PIILO := Transform3D(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)  # kutistettu pois näkyvistä


## Suihkun pisarat: suuttimesta hajonnan sisällä painovoiman varassa lattiaan, ja pisara päättyy, kun se osuu hahmoon (pää,
## kaula, vartalo, olkapäät, kädet ja reidet kapseleina luiden paikoista, _kehon_esteet). Hiukkasjärjestelmän yhteinen
## elinaika katkaisi ennen kaikki pisarat pään keskitasolle, jolloin osa jatkoi kaulan ja rinnan läpi kameran puolelle.
func _sada(delta: float) -> void:
	delta = minf(delta, 0.1)  # latauksen pitkä ruutu ei pursota kaikkia pisaroita kerralla
	var esteet := _kehon_esteet()
	testi_esteet = esteet
	var laatikko := AABB()  # esteiden yhteinen laatikko: sen ulkopuolella ei tarvitse testata
	for i in esteet.size():
		var e: Array = esteet[i]
		var r := Vector3.ONE * float(e[2])
		var l := AABB(e[0] - r, Vector3.ZERO).expand(e[0] + r).expand(e[1] - r).expand(e[1] + r)
		laatikko = l if i == 0 else laatikko.merge(l)
	if _pisarat_paalla:
		_pis_kertyma += delta * PISARAT / PISARA_ELINAIKA
	var mm := _pisarat.multimesh
	var g := Vector3(0, -9.8, 0)
	var hajonta := deg_to_rad(9.0)
	var sivu := SUUNTA.cross(Vector3.RIGHT).normalized()
	for i in PISARAT:
		var ika := _pis_ika[i]
		var p0: Vector3
		var v: Vector3
		var dt := delta
		if ika < 0.0:
			if _pis_kertyma < 1.0:
				continue
			_pis_kertyma -= 1.0
			# Uusi pisara: suunta tasaisesti hajontakartiosta, nopeus ±10 %, syntyhetki satunnaisesti ruudun sisällä.
			var kulma := hajonta * sqrt(randf())
			var d := SUUNTA.rotated(sivu, kulma).rotated(SUUNTA, randf() * TAU)
			p0 = SUUTIN + SUUNTA * 0.02 + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).limit_length(1.0) * 0.03
			v = d * VIRTA_V * randf_range(0.9, 1.1)
			dt = randf() * delta
			ika = 0.0
			_pis_suku[i] = 0
		else:
			p0 = _pis_p[i]
			v = _pis_v[i]
		var p1 := p0 + v * dt + g * (0.5 * dt * dt)
		v += g * dt
		ika += dt
		var osui := laatikko.has_point(p1) and _osuu(esteet, p0, p1)
		if osui and _pis_suku[i] < 3:
			var arpa := randf()
			if _pis_suku[i] < 2 and arpa < 0.4:
				# Kimmoke: pisara lähtee osumakohdasta pinnan normaalin suuntaan ja alas pienempänä roiskeena; se osuu
				# taas kehoon tai putoaa lattialle.
				p1 = _osuma_p + _osuma_n * 0.012
				v = _osuma_n * randf_range(0.25, 0.6) + Vector3(randf_range(-0.15, 0.15), -0.15, randf_range(-0.15, 0.15))
				_pis_suku[i] += 1
			elif _pis_suku[i] == 0 and arpa < 0.75:
				# Valuma: päähän ja hartioille osunut vesi valuu vartaloa pitkin (satunnainen kohta rintakehän kapselin
				# pinnalla, suoraan alas) ja päättyy alempaan osaan tai lattiaan.
				var e: Array = esteet[2 + randi() % 2]
				var ea: Vector3 = e[0]
				var eb: Vector3 = e[1]
				var suunta := (eb - ea).normalized()
				var akseli := ea.lerp(eb, randf())
				var ulos := suunta.cross(Vector3.RIGHT).normalized().rotated(suunta, randf() * TAU)
				p1 = akseli + ulos * (float(e[2]) + 0.015)
				v = Vector3(0, -randf_range(0.2, 0.6), 0)
				_pis_suku[i] = 3
			osui = _pis_suku[i] == 0 or _sisalla(esteet, p1)
		if p1.y < 0.01 or ika > PISARA_ELINAIKA * 2.0 or osui:
			_pis_ika[i] = -1.0
			mm.set_instance_transform(i, PISARA_PIILO)
			continue
		_pis_p[i] = p1
		_pis_v[i] = v
		_pis_ika[i] = ika
		var y := v.normalized()
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		var k := 0.5 if _pis_suku[i] in [1, 2] else 1.0  # roiske lyhyempi viiru
		mm.set_instance_transform(i, Transform3D(Basis(x, y * k, x.cross(y)), p1))


## Osuuko pisaran matka p0 -> p1 johonkin esteeseen (kapseli [a, b, säde]): näytteet enintään 2,5 cm:n välein. Osuessa
## _osuma_p = edellinen näyte (esteen ulkopuolella) ja _osuma_n = pinnan normaali.
func _osuu(esteet: Array, p0: Vector3, p1: Vector3) -> bool:
	var n := maxi(1, ceili(p0.distance_to(p1) / 0.025))
	var edellinen := p0
	for k in n:
		var p := p0.lerp(p1, float(k + 1) / n)
		for e: Array in esteet:
			var q := Geometry3D.get_closest_point_to_segment(p, e[0], e[1])
			if p.distance_squared_to(q) < float(e[2]) * float(e[2]):
				var q0 := Geometry3D.get_closest_point_to_segment(edellinen, e[0], e[1])
				_osuma_n = (edellinen - q0).normalized() if edellinen.distance_to(q0) > 1e-4 else Vector3.UP
				_osuma_p = q0 + _osuma_n * float(e[2])
				return true
		edellinen = p
	return false


func _sisalla(esteet: Array, p: Vector3) -> bool:
	for e: Array in esteet:
		if p.distance_squared_to(Geometry3D.get_closest_point_to_segment(p, e[0], e[1])) < float(e[2]) * float(e[2]):
			return true
	return false


## Hahmon karkea muoto pisaroille pelin avaruudessa: kapselit [a, b, säde] luiden paikoista. Säteet hieman alakanttiin,
## jotta pisara katoaa ihon sisään eikä pysähdy ilmaan sen eteen.
func _kehon_esteet() -> Array:
	var luu := func(n: String) -> Vector3: return to_local(_ch.to_global(_ch.bone_position(n)))
	var paa: Vector3 = luu.call("Head")
	var kaula: Vector3 = luu.call("neck_01")
	var ylos := (paa - kaula).normalized()
	var e: Array = [[paa + ylos * 0.05, paa + ylos * 0.13, 0.095], [kaula, paa, 0.055],
		[luu.call("spine_01"), luu.call("spine_03"), 0.14], [luu.call("spine_03"), kaula - ylos * 0.03, 0.12],
		[luu.call("pelvis"), luu.call("spine_01"), 0.14], [luu.call("upperarm_l"), luu.call("upperarm_r"), 0.065]]
	for lr: String in ["_l", "_r"]:
		e.append([luu.call("upperarm" + lr), luu.call("lowerarm" + lr), 0.045])
		e.append([luu.call("lowerarm" + lr), luu.call("hand" + lr), 0.035])
		e.append([luu.call("thigh" + lr), luu.call("calf" + lr), 0.07])
	return e


func _hiukkaset(mesh: Mesh, maara: int, elinaika: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = mesh
	p.fixed_fps = 60  # latauksen pitkä ensimmäinen ruutu ei pursota kaikkia pisaroita samaan kohtaan
	p.amount = maara
	p.lifetime = elinaika
	p.randomness = 0.3
	p.gravity = Vector3(0, -9.8, 0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


# --- Kamera -------------------------------------------------------------------------------------------------------------

## Rajaus laskemalla: pesuhuoneen puolelta suihkun avoimesta sivusta (+Z) hieman ylhäältä. Kokeillaan paikkoja ja valitaan
## se, jossa hahmon päälaki on ruudun yläosassa, jalkaterät alaosassa ja hahmo hieman oikealla (vasemmalla on kohtalista).
## Paikka ei mene takaseinän taakse (SEINA_TAKA) eikä suihkun lasin linjan yli (x 0,65).
func _rajaa() -> void:
	var size := Vector2(get_viewport().get_visible_rect().size)
	var kohde := Vector3((ALLA.x + SIVUSSA.x) / 2.0, 0.95, (ALLA.z + SIVUSSA.z) / 2.0)
	var paras := INF
	var paras_p := Vector3(0.3, 1.6, 2.2)
	for xi in 9:
		for yi in 5:
			for zi in 7:
				var p := Vector3(lerpf(SEINA_TAKA + 0.1, 0.6, xi / 8.0), lerpf(1.35, 1.85, yi / 4.0), lerpf(1.5, 2.6, zi / 6.0))
				_cam.position = p
				_cam.look_at(to_global(kohde), Vector3.UP)
				var virhe := 0.0
				var paa := _cam.unproject_position(to_global(ALLA + Vector3(0, 1.86, 0))) / size
				var jalka := _cam.unproject_position(to_global(SIVUSSA + Vector3(0, 0.0, 0))) / size
				var jalka2 := _cam.unproject_position(to_global(ALLA)) / size
				virhe += (paa.y - 0.1) ** 2 * 4.0 + (maxf(jalka.y, jalka2.y) - 0.93) ** 2 * 4.0
				virhe += ((paa.x + jalka.x) / 2.0 - 0.58) ** 2 * 2.0
				virhe += absf(p.x - 0.45) * 0.05  # vinosti lasin puolelta: sivuaskel näkyy
				if virhe < paras:
					paras = virhe
					paras_p = p
	_cam.position = paras_p
	_cam.look_at(to_global(kohde), Vector3.UP)


# --- Käyttöliittymä -----------------------------------------------------------------------------------------------------

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 6
	add_child(_hud)
	_hud_c = Control.new()
	_hud_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_c.draw.connect(_draw_hud)
	_hud.add_child(_hud_c)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	_hud.add_child(_keys)
	# Termostaatin lähikuva: nuppi ja sitä kääntävä käsi jäävät hahmon taakse, joten säädön ajaksi tilalaatikon alle tulee
	# pieni ikkuna, jossa on oma kamera hanan takaa-sivulta.
	_nuppi_vp = SubViewport.new()
	_nuppi_vp.size = Vector2i(376, 376)
	_nuppi_vp.world_3d = get_viewport().world_3d
	_nuppi_vp.msaa_3d = Viewport.MSAA_2X
	_nuppi_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_nuppi_vp)
	var nk := Camera3D.new()
	nk.fov = 42.0
	nk.near = 0.02
	_nuppi_vp.add_child(nk)  # SubViewport ei ole Node3D: kameran paikka on maailman avaruudessa
	var kohde := to_global(NUPPI + Vector3(0.0, 0.04, 0.02))
	var paikka := to_global(NUPPI + Vector3(0.36, 0.2, 0.2))
	nk.global_transform = Transform3D(Basis.looking_at(kohde - paikka, Vector3.UP), paikka)
	_nuppi_kuva = TextureRect.new()
	_nuppi_kuva.texture = _nuppi_vp.get_texture()
	_nuppi_kuva.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_nuppi_kuva.position = NUPPIKUVA.position + Vector2(6, 6)
	_nuppi_kuva.size = NUPPIKUVA.size - Vector2(12, 12)
	_nuppi_kuva.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nuppi_kuva.visible = false
	_hud_c.add_child(_nuppi_kuva)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_fade)


func _sano(s: String, t := 2.4) -> void:
	_say = s
	_say_t = t
	comment.emit(s)


func _huuda(laji: String, tod := 1.0, tarkea := false) -> bool:
	_huutelu.huutelijat = huutelijat
	return _huutelu.huuda(laji, tod, tarkea)


const PANEELI := Rect2(16, 14, 280, 330)  # vasemman reunan tilalaatikko (px, 720p)
const NUPPIKUVA := Rect2(16, 352, 200, 200)  # termostaatin lähikuva tilalaatikon alla (px, 720p)
func _huuto_esteet(s: Vector2) -> Array:
	var esteet: Array = [PANEELI.grow(6)]
	if is_instance_valid(_ch):
		var luut: Array = []
		for b: String in ["Head", "upperarm_l", "upperarm_r", "hand_l", "hand_r", "pelvis", "calf_l", "calf_r", "foot_l", "foot_r"]:
			luut.append(_ch.to_global(_ch.bone_position(b)))
		esteet.append(Huutelu.este(_cam, luut, 40.0, s))
	return esteet


func _draw_hud() -> void:
	var ci := _hud_c
	var s := ci.size
	var f := ThemeDB.fallback_font
	var vaalea := Color(1, 0.97, 0.9)
	if _phase == "pesu":
		if _nuppi_kuva_w > 0.01:
			MG.box(ci, NUPPIKUVA, Color(0.08, 0.07, 0.06, 0.82 * _nuppi_kuva_w), 8)
		var r := PANEELI
		if kerrostalo:
			r.size.y -= 42
		MG.box(ci, r, Color(0.08, 0.07, 0.06, 0.82), 8)
		ci.draw_string(f, r.position + Vector2(14, 28), "SUIHKU", HORIZONTAL_ALIGNMENT_LEFT, 200, 18, vaalea)
		# Veden lämpö: asteikko 10..60 °C, mukava alue vihreänä, nykyinen lämpö ja termostaatin asento.
		var y := r.position.y + 44
		var bar := Rect2(r.position.x + 14, y, r.size.x - 28, 16)
		ci.draw_rect(bar, Color(0.2, 0.35, 0.75))
		var kuuma_x := bar.size.x * 0.55
		ci.draw_rect(Rect2(bar.position.x + kuuma_x, bar.position.y, bar.size.x - kuuma_x, bar.size.y), Color(0.85, 0.25, 0.15))
		var a := _ast_x(bar, HYVA.x)
		var b := _ast_x(bar, HYVA.y)
		ci.draw_rect(Rect2(a, bar.position.y, b - a, bar.size.y), Color(0.3, 0.78, 0.35))
		var vx := _ast_x(bar, _vesi_t)
		ci.draw_rect(Rect2(vx - 3, bar.position.y - 4, 6, bar.size.y + 8), Color(1, 1, 1))
		ci.draw_string(f, Vector2(bar.position.x, y + 36), "vesi %d °C" % roundi(_vesi_t), HORIZONTAL_ALIGNMENT_LEFT, 140, 16,
			Color(1.0, 0.55, 0.45) if _vesi_t > HYVA.y else Color(0.55, 0.75, 1.0) if _vesi_t < HYVA.x else Color(0.6, 0.92, 0.6))
		var sx := bar.position.x + bar.size.x * _saato  # termostaatin nuppi
		ci.draw_colored_polygon(PackedVector2Array([Vector2(sx, y + 20), Vector2(sx - 6, y + 28), Vector2(sx + 6, y + 28)]), Color(0.85, 0.85, 0.85))
		ci.draw_string(f, Vector2(bar.position.x + 140, y + 36), "säätö", HORIZONTAL_ALIGNMENT_LEFT, 120, 14, Color(0.75, 0.75, 0.72))
		# Varaaja
		y += 50
		var vr := Rect2(r.position.x + 14, y, r.size.x - 28, 12)
		if kerrostalo:
			y -= 42
		else:
			ci.draw_rect(vr, Color(0.18, 0.18, 0.2))
			ci.draw_rect(Rect2(vr.position, Vector2(vr.size.x * _varaaja, vr.size.y)), Color(0.95, 0.55, 0.2).lerp(Color(0.35, 0.5, 0.85), 1.0 - _varaaja))
			ci.draw_string(f, Vector2(vr.position.x, y + 28), "lämmintä vettä %d %%" % roundi(_varaaja * 100.0), HORIZONTAL_ALIGNMENT_LEFT, 240, 15, vaalea)
		# Kohdat: valittu korostettuna, vaahto palkkina, pesty merkattuna.
		y += 42
		for i in OSAT.size():
			var rivi := Rect2(r.position.x + 10, y + i * 30, r.size.x - 20, 26)
			if i == _valittu:
				MG.box(ci, rivi, Color(0.95, 0.85, 0.45, 0.25), 5, 0, Color(0.95, 0.85, 0.45), 2)
			var nimi: String = OSAT[i].nimi
			var c := Color(0.55, 0.92, 0.55) if _pesty[i] else vaalea
			ci.draw_string(f, rivi.position + Vector2(8, 19), ("✓ " if _pesty[i] else "   ") + nimi, HORIZONTAL_ALIGNMENT_LEFT, 170, 16, c)
			var pr := Rect2(rivi.position.x + 178, rivi.position.y + 8, 76, 10)
			ci.draw_rect(pr, Color(0.2, 0.2, 0.2))
			ci.draw_rect(Rect2(pr.position, Vector2(pr.size.x * _vaahto[i], pr.size.y)), Color(0.95, 0.95, 0.98))
			ci.draw_rect(Rect2(pr.position.x + pr.size.x * PESTY_VAAHTO - 1, pr.position.y - 2, 2, pr.size.y + 4), Color(0.9, 0.75, 0.3))
		# Keho: palelu .. polte
		y += OSAT.size() * 30 + 8
		var kr := Rect2(r.position.x + 14, y, r.size.x - 28, 10)
		ci.draw_rect(kr, Color(0.25, 0.45, 0.85))
		ci.draw_rect(Rect2(kr.position.x + kr.size.x * 0.3, kr.position.y, kr.size.x * 0.4, kr.size.y), Color(0.3, 0.75, 0.35))
		ci.draw_rect(Rect2(kr.position.x + kr.size.x * 0.7, kr.position.y, kr.size.x * 0.3, kr.size.y), Color(0.85, 0.3, 0.2))
		var kx := kr.position.x + kr.size.x * _keho
		ci.draw_rect(Rect2(kx - 2, kr.position.y - 3, 4, kr.size.y + 6), Color.WHITE)
		ci.draw_string(f, Vector2(kr.position.x, y + 26), "olo", HORIZONTAL_ALIGNMENT_LEFT, 100, 14, Color(0.75, 0.75, 0.72))
	if _say_t > 0.0:
		var w := 520.0
		var x := (s.x - w) / 2.0 + 120.0
		MG.box(ci, Rect2(x, 14, w, 50), Color(0.98, 0.94, 0.82, 0.95), 10, 4, Color(0.35, 0.25, 0.15), 2)
		ci.draw_string(f, Vector2(x, 46), _say, HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color(0.2, 0.14, 0.08))
	if _huutelu.nakyy():
		_huutelu.piirra(ci, _cam, _huuto_esteet(s), _phase)


func _ast_x(bar: Rect2, t: float) -> float:
	return bar.position.x + bar.size.x * clampf((t - 10.0) / 50.0, 0.0, 1.0)


# --- Peli ---------------------------------------------------------------------------------------------------------------

func _vaihe(p: String) -> void:
	_phase = p
	_t = 0.0


func _process(delta: float) -> void:
	if _ended:
		return
	_t += delta
	_say_t = maxf(0.0, _say_t - delta)
	_huutelu.askel(delta)
	_hud_c.queue_redraw()
	if _phase != "loppu" and Lopetus.pyydetty():
		_lopetus()
		return
	match _phase:
		"alku":
			# Musta ruutu ensimmäisen sekunnin yli: hahmo asettuu seisontaansa ja vesi alkaa virrata ennen kuin kuva näkyy.
			_fade.color.a = clampf(1.0 - (_t - 0.9) / 0.35, 0.0, 1.0)
			_vesi(delta)
			_asento(delta)
			if _t > 1.3:
				_fade.color.a = 0.0
				_vaihe("pesu")
				_huuda("alku")
		"pesu":
			_peli_t += delta
			_ohjaus(delta)
			_vesi(delta)
			_pesu(delta)
			_asento(delta)
			_huudot(delta)
			if _pesty.count(true) == OSAT.size() and _alla > 0.9 and _t > 0.5 and not testi_ohjaus:
				_done = true
				_sano(LINES.valmis.pick_random(), 2.0)
				_lopetus()
		"loppu":
			_loppu(delta)


func _ohjaus(delta: float) -> void:
	_keys.set_text("%s kohta   %s pidä: saippuoi   %s suihkun alle / sivuun   %s lämpö   %s lopeta" % [Settings.pair("forward", "back"),
		Settings.cap("interact"), Settings.cap("brake"), Settings.pair("left", "right"), Lopetus.cap()])
	if autopilot:
		_autopilot(delta)
		return
	if testi_ohjaus:
		return
	if Input.is_action_just_pressed("forward"):
		_valittu = (_valittu + OSAT.size() - 1) % OSAT.size()
	if Input.is_action_just_pressed("back"):
		_valittu = (_valittu + 1) % OSAT.size()
	if Input.is_action_just_pressed("brake"):
		_alla_kohde = 0.0 if _alla_kohde > 0.5 else 1.0
	_saato = clampf(_saato + Input.get_axis("left", "right") * 0.35 * delta, 0.0, 1.0)
	_hankaa = Input.is_action_pressed("interact")


## Testien botti: pesee kohdat järjestyksessä (sivuun, saippuoi, suihkun alle, huuhtele) ja pitää lämmön mukavana.
func _autopilot(delta: float) -> void:
	_ap_t += delta
	var tavoite := 38.5
	_saato = clampf(_saato + clampf((tavoite - _vesi_t) * 0.02, -0.3, 0.3) * delta * 3.0, 0.0, 1.0)
	var kesken: Array = []
	for i in OSAT.size():
		if not _pesty[i] and OSAT[i].id != autopilot_unohda:
			kesken.append(i)
	if kesken.is_empty():
		_hankaa = false
		_alla_kohde = 1.0
		if _ap_t > 2.0:
			_lopetus()
		return
	match _ap_vaihe:
		0:  # sivuun ja saippuoi kaksi kohtaa
			_alla_kohde = 0.0
			_valittu = kesken[0] if _max_vaahto[kesken[0]] < PESTY_VAAHTO + 0.05 else kesken[mini(1, kesken.size() - 1)]
			_hankaa = _alla < 0.1
			var valmiit := true
			for i: int in kesken.slice(0, 2):
				if _max_vaahto[i] < PESTY_VAAHTO + 0.05:
					valmiit = false
			if valmiit:
				_ap_vaihe = 1
				_ap_t = 0.0
		1:  # huuhtelu
			_hankaa = false
			_alla_kohde = 1.0
			if _ap_t > 2.6:
				_ap_vaihe = 0
				_ap_t = 0.0


## Veden lämpö: termostaatin sekoitus seuraa asentoa viiveellä, varaaja tyhjenee kuuman osuuden mukaan ja kylmenee lopussa,
## ja keittiön hanan heitto lisää hetkeksi lämpöä (kylmän veden paine laskee).
func _sekoitus() -> float:
	var kuuma := lerpf(KYLMA_T + 4.0, KUUMA_T, clampf(_varaaja / 0.18, 0.0, 1.0))
	return lerpf(KYLMA_T, kuuma, _saato)


func _vesi(delta: float) -> void:
	if not kerrostalo:
		_varaaja = maxf(_varaaja - _saato * delta / VARAAJA_AIKA, 0.0)
	if _phase == "pesu":
		_piikki_t -= delta
		if _piikki_varoitus < 0.0 and _piikki_t <= 2.5:
			_piikki_varoitus = 2.5
			if not _huuda("piikki", 1.0, true):
				_piikki_varoitus = 0.4  # kukaan ei varoita: heitto tulee yllättäen
		if _piikki_varoitus >= 0.0:
			_piikki_varoitus -= delta
			if _piikki_varoitus < 0.0:
				_piikki = randf_range(9.0, 14.0)
				_piikki_t = randf_range(PIIKKI_VALI.x, PIIKKI_VALI.y)
				_piikki_varoitus = -1.0
	_piikki = maxf(_piikki - _piikki * delta / PIIKKI_KESTO * 2.0, 0.0)
	var tavoite := _sekoitus() + _piikki * clampf(_varaaja * 3.0, 0.0, 1.0)
	_vesi_t += (tavoite - _vesi_t) * (1.0 - exp(-delta / VIIVE))
	# Hiukkaset: suihkun alla seisovan päähän osuvat pisarat loppuvat päähän, valuva vesi kehon pinnalta.
	var paa: Vector3 = to_local(_ch.to_global(_ch.bone_position("Head")))
	_sada(delta)
	_roiske.position = Vector3(0, 0.02, lerpf(1.05, paa.z + 0.05, smoothstep(0.4, 0.9, _alla)))
	_roiske.emitting = true
	var kuuma := clampf((_vesi_t - 38.0) / 12.0, 0.0, 1.0)
	_hoyryta(delta, kuuma > 0.15)
	# Termostaatti: nuppi kääntyy säädön mukaan, ja oikea käsi käy nupilla, kun sitä käännetään (pelaaja tai autopilotti;
	# autopilotin pienet korjaukset eivät nosta kättä).
	if absf(_saato - _saato_oli) > 0.03 * delta:
		_nuppi_t = 1.0
	_saato_oli = _saato
	_nuppi_t = maxf(_nuppi_t - delta, 0.0)
	_nuppi.rotation.x = lerpf(-NUPPI_KULMA, NUPPI_KULMA, _saato)
	var nakyy := 1.0 if _nuppi_t > 0.0 and _phase == "pesu" else 0.0
	_nuppi_kuva_w = move_toward(_nuppi_kuva_w, nakyy, delta / 0.15)
	_nuppi_kuva.visible = _nuppi_kuva_w > 0.01
	_nuppi_kuva.modulate.a = _nuppi_kuva_w
	_nuppi_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _nuppi_kuva.visible else SubViewport.UPDATE_DISABLED
	_virta_mat.albedo_color = Color(0.84, 0.9, 0.96).lerp(Color(0.96, 0.92, 0.9), kuuma)
	if _aani != null:
		_aani.pitch_scale = lerpf(1.0, 0.85, _alla)


## Pesu: valittua kohtaa hangataan [E]:llä. Sivussa vaahto kasvaa, suihkun alla saippua huuhtoutuu heti. Suihkun alla
## kaikki vaahto lähtee, ja kunnolla vaahdossa ollut kohta merkitään pestyksi, kun vaahto on poissa.
func _pesu(delta: float) -> void:
	_alla += (_alla_kohde - _alla) * (1.0 - exp(-delta * 5.0))
	var vedessa := _alla > 0.5
	# Hankausääni: saippuoidessa selvästi, suihkun alla veden kohinan alle jäävänä.
	var hankaa := _hankaa_nyt()  # harjakohdissa vasta, kun harja on kädessä
	var hw := (1.0 if not vedessa else 0.45) if hankaa else 0.0
	_hankaus_w = move_toward(_hankaus_w, hw, delta / 0.12)
	_hankaus_aani.volume_db = linear_to_db(maxf(_hankaus_w, 0.0001)) - 6.0
	if hankaa:
		_jouten = 0.0
		_hankaa_t += delta
		if not vedessa:
			_vaahto[_valittu] = minf(_vaahto[_valittu] + SAIPPUA * delta, 1.0)
			_max_vaahto[_valittu] = maxf(_max_vaahto[_valittu], _vaahto[_valittu])
		else:
			_saippua_vedessa_t += delta
			if _saippua_vedessa_t > 1.0 and not _saippua_huomautettu:
				_saippua_huomautettu = _huuda("saippua_vedessa", 1.0, true)
				if not _saippua_huomautettu:
					_sano("Saippua huuhtoutuu heti. Sivuun saippuoimaan!", 2.2)
					_saippua_huomautettu = true
	elif not _hankaa:
		_hankaa_t = 0.0
		_jouten += delta if not vedessa else delta * 0.5
	_kuplat.emitting = hankaa and not vedessa
	if hankaa:
		_kuplat.position = to_local(_harja.to_global(Vector3(0, HARJA_PAA, HARJA_KARKI)) if _harja_kadessa else _ch.to_global(_ch.bone_position("hand_r")))
	for i in OSAT.size():
		if vedessa:
			_vaahto[i] = maxf(_vaahto[i] - HUUHTELU * delta * _alla, 0.0)
			if _max_vaahto[i] >= PESTY_VAAHTO and _vaahto[i] <= 0.02 and not _pesty[i]:
				_pesty[i] = true
				Sfx.palaute("onnistuminen", -10.0)
				var nimi: String = OSAT[i].nimi
				_sano(LINES.pesty.pick_random() % nimi.capitalize(), 1.8)
		for n: Node3D in _vaahdot[i]:
			var v := _vaahto[i]
			n.visible = v > 0.02
			n.scale = Vector3.ONE * lerpf(0.75 if OSAT[i].id == "pallit" else 0.35, 1.15, v)  # pallien vaahto peittää heti
			if n.visible and n.has_meta("puoli"):
				n.position = _kainalo(n.get_meta("puoli"))
	# Keho: sivussa viilenee pesuhuoneessa, suihkun alla seuraa veden lämpöä.
	var tunto := clampf(0.5 + (_vesi_t - 38.25) / 14.0, 0.0, 1.0)
	var kohde := lerpf(0.34, tunto, _alla)
	_keho += (kohde - _keho) * (1.0 - exp(-delta / (0.5 if _alla > 0.5 else 4.0)))
	if _keho > 0.72:
		_poltto += delta
	elif _keho < 0.26:
		_vilu += delta


## Huudot ja omat repliikit tilanteen mukaan: polte ja vilu, varaajan loppuminen, unohtuneet kohdat ja pallit.
func _huudot(delta: float) -> void:
	_sanottu_kuuma -= delta
	_sanottu_kylma -= delta
	if _keho > 0.75 and _sanottu_kuuma <= 0.0:
		_sanottu_kuuma = 4.0
		_sano(LINES.kuuma.pick_random(), 1.6)
		_huuda("kuuma", 0.8, true)
		Sfx.play("roiske", -10.0, 1.3)
	elif _keho < 0.24 and _sanottu_kylma <= 0.0 and _alla > 0.5:
		_sanottu_kylma = 5.0
		_sano(LINES.kylma.pick_random(), 1.6)
		_huuda("kylma", 0.8)
	_lotraus_t = _lotraus_t + delta if _saato > 0.75 else 0.0
	if _lotraus_t > 4.0:
		_lotraus_t = -20.0
		_huuda("lotraus")
	if _varaaja < 0.25 and not _loppumassa_sanottu:
		_loppumassa_sanottu = _huuda("loppumassa", 1.0, true) or true
	if _varaaja <= 0.0 and not _loppui_sanottu:
		_loppui_sanottu = true
		_huuda("loppui", 1.0, true)
	_muistutus_t -= delta
	if _muistutus_t <= 0.0:
		_muistutus_t = randf_range(7.0, 11.0)
		var pallit := _indeksi("pallit")
		if not _pesty[pallit] and _max_vaahto[pallit] < PESTY_VAAHTO:
			_huuda("pallit")
		else:
			for i in OSAT.size():
				if not _pesty[i] and _max_vaahto[i] < PESTY_VAAHTO:
					_huuda(OSAT[i].id, 0.8)
					break
	if _jouten > 8.0:
		_jouten = 0.0
		_huuda("odotus", 0.8)


func _indeksi(id: String) -> int:
	for i in OSAT.size():
		if OSAT[i].id == id:
			return i
	return -1


# --- Hahmo --------------------------------------------------------------------------------------------------------------

## Asento: seisoma suihkun alla tai sivussa (askel pehmeästi), käsi hankaa valittua kohtaa (IK), kuumassa nytkähdys ja
## kylmässä hytinä, ilme tuntuman mukaan.
func _asento(delta: float) -> void:
	var p := SIVUSSA.lerp(ALLA, _alla)
	var askel := sin(_alla * PI) * 0.03  # askeleen keinahdus
	var hytina := 0.0
	if _keho < 0.26:
		hytina = sin(_t * 55.0) * 0.006 * (0.26 - _keho) / 0.26 * 4.0
	var nytky := 0.0
	if _keho > 0.75:
		nytky = absf(sin(_t * 9.0)) * 0.03
	# Askel: nupille tai koukulle (harjan haku ja palautus), pidempi voittaa.
	var koukulle := 1.0 if _harja_siirto >= 0.0 or _harja_haluttu() != _harja_kadessa else 0.0
	_harja_w += (koukulle - _harja_w) * (1.0 - exp(-delta * 6.0))
	var siirto := _nuppi_askel() * _nuppi_w
	var harjalle := HARJA_ASKEL_SIVUSSA * (1.0 - smoothstep(0.3, 0.8, _alla)) * _harja_w
	if harjalle.length() > siirto.length():
		siirto = harjalle
	_piv.position = p + Vector3(hytina, askel + nytky, 0) + siirto
	var kumara: bool = _hankaa_nyt() and _phase == "pesu" and OSAT[_valittu].id in ["jalat", "pallit"]
	var e := ETU_KUMARA if kumara else ETU
	# Harja viedään ensin koukkuun (_harja_haluttu), vasta sitten käännytään nupille.
	var nupille := 1.0 if _nuppi_t > 0.0 and _phase == "pesu" and not kumara and not _harja_kadessa else 0.0
	_nuppi_w += (nupille - _nuppi_w) * (1.0 - exp(-delta * 6.0))
	var kaanto := lerpf(float(nuppi_saato.kaanto_sivussa), float(nuppi_saato.kaanto), smoothstep(0.3, 0.8, _alla))
	_yaw = lerp_angle(_yaw, atan2(-e.x, -e.z) + kaanto * _nuppi_w, 1.0 - exp(-delta * 4.0))
	# Käsi nupille vasta, kun hahmo on kääntynyt ja astunut: kesken käännöksen ote veisi olkapään yli rajojensa.
	_nuppi_valmis = nupille > 0.0 and _nuppi_w > 0.85 and absf(angle_difference(_yaw, atan2(-e.x, -e.z) + kaanto)) < 0.15
	_piv.rotation.y = _yaw + sin(_t * 1.3) * 0.04
	if _ch.get("ilmeet") != null:
		var ilme := "neutraali"
		if _keho > 0.72:
			ilme = "tuska"
		elif _keho < 0.26:
			ilme = "kauhu" if _alla > 0.5 else "surullinen"
		elif _hankaa_nyt() and OSAT[_valittu].id == "pallit":
			ilme = "epaluulo"
		elif _alla > 0.6 and absf(_keho - 0.5) < 0.12:
			ilme = "helpotus"
		_ch.ilmeet.aseta(ilme)
	_kadet()


## Kätten asennot kohdittain: [käsi, mihin suhteutettu ("kohta" = pestävä kohta, "paa" = pää), ranteen paikka, kyynärpään
## suunta (pole), hankausliikkeen osuus, (valinnainen) sormien suunta, kämmenen suunta]. Hahmon avaruudessa (etu -Z,
## oikea +X). Ilman kämmenen suuntaa käsi perii asentonsa animaatiosta: hankaavalla kädellä ranteen nivelrajat kiertäisivät
## silloin kyynärpään milloin minnekin (oikean käden Idle-asento), joten sille annetaan suunta (Pose.palm_basis). Parikohdilla oikea (_o) ja vasen (_v) puoli
## erikseen. Kyynärpään suunnat ja ranteen paikat on haettu mittaamalla (tools/testit/suihku.gd --osa=haku): ranne osuu
## kohteeseen nivelrajoissa. Käsi, jota ei ole listassa, jää animaatiolle.
## Kyynärpääsuunnat (--osa=haku) ja kainaloiden kämmenen asento (--osa=otehaku) on haettu tools/testit/suihku.gd:llä: ranne
## kohteeseen ilman nivelrajauksia (docs/nivelet.md). Kainalossa kämmen painaa ylös kainalokuoppaan, sormet vastakkaiseen kylkeen;
## rinnan yli kurottava käsi on olkapään rajalla, joten hankausliike on pienempi (5. arvo = liikkeen koko). Kainalot haettiin
## ja jalat kahden sekunnin mittauksella (OTEHAKU_TAPA=siirto): Idle-animaatio ja hankausliike eivät vie niveliä rajoille
## (vasemman säären hankausliike on siksi neljännes, oikean puolet).
const KADET := {
	"hiukset": [["r", "kohta", Vector3(0.1, -0.02, 0), Vector3(0.695, -0.091, -0.019), 1.0],
		["l", "kohta", Vector3(-0.1, -0.02, 0), Vector3(-0.441, -0.079, -0.049), -1.0]],
	# Selkä pestään harjalla (HARJAT, _kasi_harjaan): ei käsiriviä.
	"selka": [],
	# Vastakkainen käsi rinnan yli kainaloon, sormet kainaloon päin; kainalon puolen käsi ylös pään päälle.
	"kainalot_o": [["l", "kohta", Vector3(-0.02, 0.07, -0.13), Vector3(-0.144, -0.268, -0.577), 0.25, Vector3(0.0, 0.955, 0.467), Vector3(1.0, 0.3, 0.0)],
		["r", "paa", Vector3(0.04, 0.2, 0.02), Vector3(0.191, 0.262, -0.214), 0.0]],
	"kainalot_v": [["r", "kohta", Vector3(0.05, 0.01, -0.13), Vector3(-0.023, -0.481, -0.773), 0.25, Vector3(-0.085, 0.684, 0.809), Vector3(-1.0, 0.3, 0.0)],
		["l", "paa", Vector3(-0.04, 0.2, 0.02), Vector3(-0.342, 0.136, -0.369), 0.0]],
	# Ranne haaran edessä, sormet alas pallien alle.
	"pallit": [["l", "kohta", Vector3(-0.06, 0.06, -0.02), Vector3(-0.448, -0.394, 0.041), 0.6]],
	# Kumarassa saman puolen käsi sääreen, sormet alas.
	"jalat_o": [["r", "kohta", Vector3(0.03, 0.1, -0.09), Vector3(0.374, 0.115, -0.026), 0.5, Vector3(0.0, -1.0, 0.15), Vector3(0.0, 0.0, 1.0)]],
	"jalat_v": [["l", "kohta", Vector3(-0.03, 0.06, -0.09), Vector3(-0.069, 0.588, -0.09), 0.25, Vector3(0.0, -1.0, 0.15), Vector3(0.0, 0.0, 1.0)]],
}
## Kumarrus kohdittain (santtu_tyo.gd _vartalo): lantio ja selkä eteen (rad), lantion siirto hahmon avaruudessa (taakse +Z
## ja alas: polvet joustavat, paino pysyy jalkaterien päällä). Jalkaterät lukitaan lattiaan jalkojen IK:lla.
const KUMARA := {
	"jalat": {"lantio": 0.55, "selka": 0.55, "siirto": Vector3(0, -0.07, 0.1)},
	"pallit": {"lantio": 0.1, "selka": 0.28, "siirto": Vector3(0, -0.03, 0.02)},
}
var kadet: Dictionary = KADET.duplicate(true)  # testin haku muuttaa tätä
## Nupin säätö (pelin avaruudessa, haettu: tools/testit/suihku.gd --osa=nuppihaku): hahmon kierto (rad, + = vasemmalle) ja
## askel suihkun alla ja sivussa, kämmenen painosuunta, sormien suunta ja kyynärpään paikka nupin kahvasta.
var nuppi_saato := {"kaanto": -0.6, "askel": Vector3.ZERO, "kaanto_sivussa": -0.4, "askel_sivussa": Vector3(0.1, 0, -0.35),
	"paino": Vector3(0, -1, 0), "sormet": Vector3(0, 0, -1), "vihje": Vector3(0.15, 0.3, 0.14)}
var testi_puoli := 0.0  # testit: parikohdan puoli kiinni (1 = vasen, -1 = oikea), 0 = vuorotellen
var testi_pyor := 1.0  # testit: hankausliikkeen suuruus (haussa 0)
var _kadet_oli := ""


## Kädet: hangatessa kädet valittuun kohtaan (KADET) pienellä pyörivällä liikkeellä; parikohdissa puolet vuorotellen.
## Muuten kädet sivuilla (animaatio).
func _kadet() -> void:
	ik_kohteet.clear()
	var nupilla := _nuppi_valmis and _nuppi_t > 0.0 and _phase == "pesu" and not _harja_kadessa
	if not nupilla:
		_irrota_nuppi()
	var harjalla := false if nupilla else _harja_vuoro()  # oikea käsi harjan kanssa (haku, palautus, harjaus)
	if not _hankaa_nyt() or _phase != "pesu":
		_kadet_oli = ""
		_ch.clear_ik_chain("arm_l")
		_kumarru({})
		if nupilla:
			_kasi_nupille()
		elif not harjalla:
			_ch.clear_ik_chain("arm_r")
		return
	var o: Dictionary = OSAT[_valittu]
	var pyor := Vector3(cos(_hankaa_t * 13.0), sin(_hankaa_t * 13.0), 0) * 0.025 * testi_pyor
	var puoli := 1.0
	if o.pari:
		puoli = testi_puoli if testi_puoli != 0.0 else (1.0 if fmod(_hankaa_t, 2.4) < 1.2 else -1.0)
	_kumarru(KUMARA.get(o.id, {}))
	var avain: String = o.id + (("_v" if puoli > 0.0 else "_o") if o.pari else "")
	var kohta := kohta_nyt(avain)
	var paa: Vector3 = _ch.bone_position("Head")
	if avain != _kadet_oli:
		# Uusi asento: läpimenokorjauksen muisti (lapimenot.gd) on edellisen asennon korjaus, ja se jäisi muuten
		# kääntämään kättä pois kohteesta niin kauan kuin se pitää käden irti vartalosta.
		_kadet_oli = avain
		_ch.set_meta("lapimeno_muisti", {})
	var kaytetyt: Array = []
	if nupilla:  # termostaatin kääntö vie oikean käden hankauksesta
		_kasi_nupille()
		kaytetyt.append("r")
	elif harjalla:
		kaytetyt.append("r")
	for k: Array in kadet[avain]:
		var perus: Vector3 = kohta if k[1] == "kohta" else paa
		var lr: String = k[0]
		if lr in kaytetyt:
			continue
		_kasi(lr, perus + k[2] + pyor * float(k[4]), perus + k[3])
		if k.size() > 6:
			_ch.set_ik_orient("arm_" + lr, Pose.palm_basis(_ch, "_" + lr, k[5], k[6]), 1.0)
		kaytetyt.append(lr)
	for lr: String in ["r", "l"]:
		if lr not in kaytetyt:
			_ch.clear_ik_chain("arm_" + lr)


## Seisonta ja kumarrus (k = KUMARA-rivi, tyhjä = suoraksi, pehmeä siirtymä). Idle-animaatiossa hahmo seisoo porrastetusti
## (oikea jalka 45 cm takana, lantio ja hartiat kierteellä 13-18°), jolloin oikea käsi ei ylety peilikuvakohtiin eikä
## kumartuessa omaan sääreensä. Suihkussa seistään suoraan: lantion kierre suoristetaan (SUORISTUS) ja jalkaterät
## lukitaan symmetrisesti lantion alle (_jalkaterat, jalkojen IK). Kumarrus lisätään tämän päälle.
var _kumara_w := 0.0
var _kumara_k: Dictionary = {}
var _jalkaterat := {}  # "_l"/"_r" -> [paikka, asento] hahmon avaruudessa
var _suoristus := 0.0  # lantion kierto pystyakselin ympäri (rad), laskettu Idle-asennon lonkista
func _kumarru(k: Dictionary) -> void:
	if not k.is_empty():
		_kumara_k = k
	var dt := get_process_delta_time()
	_kumara_w = move_toward(_kumara_w, 1.0 if not k.is_empty() else 0.0, dt / 0.35)
	var w := smoothstep(0.0, 1.0, _kumara_w) if not _kumara_k.is_empty() else 0.0
	_ch.clear_overrides()
	var lantio := 0.0
	var selka := 0.0
	var siirto := Vector3.ZERO
	if w > 0.0:
		lantio = float(_kumara_k.lantio) * w
		selka = float(_kumara_k.selka) * w
		siirto = (_kumara_k.siirto as Vector3) * w
	var q := Quaternion(Vector3.UP, _suoristus) * Quaternion(Vector3.RIGHT, -lantio)
	_ch.set_override("pelvis", q.get_axis().normalized() if q.get_angle() > 0.0001 else Vector3.UP, q.get_angle())
	if selka > 0.0:
		_ch.set_override("spine_01", Vector3.RIGHT, -selka * 0.55)
		_ch.set_override("spine_02", Vector3.RIGHT, -selka * 0.45)
	_ch.lantio_siirto = siirto
	for lr: String in _jalkaterat:
		var s := -1.0 if lr == "_l" else 1.0
		var p: Vector3 = _jalkaterat[lr][0]
		_ch.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, p, p + Vector3(0.1 * s, 0.45, -0.9))
		_ch.set_ik_orient("leg" + lr, _jalkaterat[lr][1], 1.0)


## Symmetrinen seisonta Idle-asennosta (kutsutaan kerran, kun asento on laskettu): lantion kierre lonkkien linjasta ja
## jalkaterät lantion alle, asento kierrettynä suoristuksen verran.
func _seisonta() -> void:
	var sk: Skeleton3D = _ch.skeleton
	var tl: Vector3 = _ch.bone_position("thigh_l")
	var tr: Vector3 = _ch.bone_position("thigh_r")
	_suoristus = atan2(tr.z - tl.z, tr.x - tl.x)  # oikea lonkka takana -> kierretään eteen
	var kierto := Basis(Vector3.UP, _suoristus)
	var keski := (tl + tr) / 2.0
	for lr: String in ["_l", "_r"]:
		var s := -1.0 if lr == "_l" else 1.0
		var b: Basis = (_ch.model.transform.basis * sk.transform.basis * sk.get_bone_global_pose(sk.find_bone("foot" + lr)).basis).orthonormalized()
		var p: Vector3 = _ch.bone_position("foot" + lr)
		_jalkaterat[lr] = [Vector3(keski.x + s * 0.13, p.y, keski.z - 0.02), kierto * b]


## Pestävän kohdan keskipiste hahmon avaruudessa (testit: ranteen etäisyys kohdasta).
func kohta_nyt(avain: String) -> Vector3:
	var o: Dictionary = OSAT[_indeksi(avain.trim_suffix("_o").trim_suffix("_v"))]
	if o.id == "kainalot":
		return _kainalo(-1.0 if avain.ends_with("_o") else 1.0)
	var luu: String = o.luu
	var off: Vector3 = o.o
	if avain.ends_with("_o"):
		luu = luu.replace("_l", "_r")
		off.x = -off.x
	return _ch.bone_position(luu) + off


## Askel nupin eteen: sivusta hahmo astuu hanaa kohti, suihkun alla se vain kääntyy.
func _nuppi_askel() -> Vector3:
	return (nuppi_saato.askel_sivussa as Vector3).lerp(nuppi_saato.askel as Vector3, smoothstep(0.3, 0.8, _alla))


## Oikea käsi termostaatin nupille: sylinteriote (Ote.tartu) nupin ympäri, kämmen nupin päällä ja sormet päältä seinää kohti
## kiertyen, kyynärpää ylös ja taakse. Hahmo on ensin kääntynyt oikealle hanaa kohti ja sivusta astunut sen eteen (_asento,
## nuppi_saato): selin hanaan ote veisi olkapään ja ranteen yli rajojensa ja käden seinään. Jos nuppi on silti kauempana
## kuin käsi ylettyy, avoin käsi ojentuu sitä kohti.
func _kasi_nupille() -> void:
	var g2c := _ch.global_transform.affine_inverse() * global_transform  # pelin avaruus -> hahmon avaruus
	var kahva := g2c * (NUPPI + Vector3(0.0265, 0, 0))
	var akseli := (g2c.basis * Vector3.RIGHT).normalized()
	var olka: Vector3 = _ch.bone_position("upperarm_r")
	var ulottuu: float = (olka.distance_to(_ch.bone_position("lowerarm_r")) + _ch.bone_position("lowerarm_r").distance_to(
		_ch.bone_position("hand_r"))) * 0.97  # olkanivelestä ranteeseen lähes suoralla kädellä
	var avain := Ote.tartu_avain("_r", NUPPI_R, {"oblique": 0.12})
	var vihje := kahva + g2c.basis * (nuppi_saato.vihje as Vector3)
	var paino := (g2c.basis * (nuppi_saato.paino as Vector3)).normalized()
	var sormet := (g2c.basis * (nuppi_saato.sormet as Vector3)).normalized()
	if not _ch.has_meta(avain):  # sormien sovitus kerran (välimuistiin)
		Ote.tartu(_ch, "_r", NUPPI_R, kahva, akseli, paino, sormet, vihje)
	var g: Dictionary = _ch.get_meta(avain, {})
	var ranne := kahva
	if not g.is_empty():
		ranne = Ote.kasi(g, kahva, akseli, paino, sormet).origin
	if not g.is_empty() and ranne.distance_to(olka) <= ulottuu:
		Ote.tartu(_ch, "_r", NUPPI_R, kahva, akseli, paino, sormet, vihje)
		_nuppi_ote = true
		ik_kohteet["r"] = ranne
		return
	_irrota_nuppi()
	ranne = olka + (kahva - olka).normalized() * ulottuu
	_kasi("r", ranne, kahva + Vector3(0.3, 0.25, 0.0))


func _irrota_nuppi() -> void:
	if _nuppi_ote:
		_ch.clear_grip("_r")
		_nuppi_ote = false


## Kainalokuoppa hahmon avaruudessa (puoli +1 = vasen, -1 = oikea): olkanivelestä vartalon suuntaan alas. Kun käsi on
## ylhäällä, kohta on kuopan pohjalla kyljen puolella eikä rinnassa; käsi alhaalla se jää käsivarren ja kyljen väliin.
func _kainalo(puoli: float) -> Vector3:
	var s: Vector3 = _ch.bone_position("upperarm_" + ("l" if puoli > 0.0 else "r"))
	var alas: Vector3 = (_ch.bone_position("pelvis") - _ch.bone_position("neck_01")).normalized()
	return s + alas * KAINALO_SYVYYS


## Käsi kohteeseen IK:lla (hahmon avaruus) ja kohde talteen testin mittausta varten.
var ik_kohteet := {}
func _kasi(lr: String, kohde: Vector3, pole: Vector3) -> void:
	_ch.set_ik("arm_" + lr, "upperarm_" + lr, "lowerarm_" + lr, "hand_" + lr, kohde, pole)
	ik_kohteet[lr] = kohde


# --- Loppu --------------------------------------------------------------------------------------------------------------

func _lopetus() -> void:
	if _phase == "loppu":
		return
	_vaihe("loppu")
	_keys.set_text("")
	_nuppi_kuva.visible = false
	_nuppi_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_hankaa = false
	_kadet()
	_pisarat_paalla = false
	_roiske.emitting = false
	_kuplat.emitting = false
	if _aani != null:
		_aani.stop()
	_hankaus_aani.stop()
	Sfx.play("hana_kiinni", -4.0)
	var pallit := _indeksi("pallit")
	if _pesty.count(true) == OSAT.size():
		_huuda("hyva", 1.0, true)
	elif not _pesty[pallit] and _peli_t > 3.0:
		_huuda("pallit_jai", 1.0, true)


func _loppu(delta: float) -> void:
	_asento(delta)
	_hoyryta(delta, false)  # jäljellä olevat hattarat hälvenevät
	_sada(delta)  # ilmassa olevat pisarat putoavat loppuun
	_alla += (1.0 - _alla) * (1.0 - exp(-delta * 3.0))
	for i in OSAT.size():  # viimeiset vaahdot valuvat pois
		_vaahto[i] = maxf(_vaahto[i] - delta * 0.8, 0.0)
		for n: Node3D in _vaahdot[i]:
			n.visible = _vaahto[i] > 0.02
			n.scale = Vector3.ONE * lerpf(0.35, 1.15, _vaahto[i])
			if n.visible and n.has_meta("puoli"):
				n.position = _kainalo(n.get_meta("puoli"))
	if _t > 1.6:
		_fade.color.a = clampf((_t - 1.6) / 0.4, 0.0, 1.0)
	if _t > 2.1:
		_valmis()


func tulos() -> Dictionary:
	var osat := {}
	for i in OSAT.size():
		osat[OSAT[i].id] = _pesty[i]
	return {"done": _done or _pesty.count(true) > 0, "pesty": _pesty.count(true), "kaikki": _pesty.count(true) == OSAT.size(),
		"osat": osat, "pallit": _pesty[_indeksi("pallit")], "poltto": _poltto, "vilu": _vilu, "lammin_loppui": _varaaja <= 0.0,
		"puhtaus": float(_pesty.count(true)) / OSAT.size(), "aika": _peli_t}


func _valmis() -> void:
	if _ended:
		return
	_ended = true
	for n: Node3D in _naytetyt:
		if is_instance_valid(n):
			n.visible = false
	_naytetyt.clear()
	if is_instance_valid(_prev_cam):
		_prev_cam.current = true
	var r := tulos()
	if r.done:
		Sfx.palaute("onnistuminen" if r.kaikki else "virhe", -4.0)
	finished.emit(r)
	queue_free()
