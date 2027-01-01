extends "res://scripts/kasipeli.gd"
## ATK-alkeet Kajaanin pääkirjastossa (#50): pelaaja istuu luokan vapaalla 386-mikrolla omin käsin. Peli on koneen lapsena (mikro386.gd):
## origo pöydän pinnalla näytön jalan kohdalla, +X oikealle, +Z istujaan. Ruutu on oikea pieni työpöytä (atk_ruutu.gd). Vaiheet:
##   "alku"       – istutaan koneelle, kouluttaja Raija esittelee.
##   "virta"      – E painaa minitornin punaista kytkintä.
##   "kaynnistys" – muistitesti ja Ikkunat; sillä välin Eino osoittaa näyttöä hiirellä kuin kaukosäätimellä.
##   "tyo"        – osoitin hiirellä tai liikenäppäimillä, E tai hiiren nappi napsauttaa. Tehtävät: kaksoisnapsauta Kirjoitin, raahaa
##                  ikkuna katkoviivalle, Tiedosto -> Tallenna, Yritä uudelleen, DOS-kehote.
##   "kirjoitus"  – näppäimistö kirjoittaa: nimi ja Enter, DOSissa DIR ja Enter. Etusormet lyövät oikeita näppäimiä.
##   "levyke"     – levyke pöydältä 3,5 tuuman asemaan: A/D kääntää etiketin ylöspäin, E työntää.
##   "todistus"   – Raijan paperinen todistus, jossa on kirjoitettu nimi.
## Humalassa (drunk) osoitin heiluu ja levyke vapisee. F pohjassa keskeyttää, kirjoittaessa vain tauko (Esc). Tulos: ok, score 0..1 ja
## tulos() {"mistakes", "time", "quit"}.

const M := preload("res://scripts/mikro386.gd")
const Ruutu := preload("res://scripts/atk_ruutu.gd")
const Kyltit := preload("res://scripts/kyltit.gd")

enum { VIRTA, AVAA, RAAHAA, NIMI, TALLENNA, LEVYKE, DOS }
const TEHTAVAT := ["Paina tornin punainen virtakytkin päälle", "Kaksoisnapsauta kuvaketta Kirjoitin", "Raahaa ikkuna sinisestä palkista katkoviivalle",
	"Kirjoita nimesi ja paina Enter", "Tallenna: valikko Tiedosto ja sieltä Tallenna", "Levyke asemaan", "Avaa DOS-kehote, kirjoita DIR ja paina Enter"]
const HUUDOT := {
	"alku": [["isäntä", "Tervetuloa ATK-alkeisiin. Kone ei pure."], ["isäntä", "Istukaa vaan. Tästä se alkaa, punaisesta napista."]],
	"kaynnistys": [["isäntä", "Se laskee muistiaan. Annetaan sen laskea."], ["isäntä", "Odotetaan. Se on vasta 386."]],
	"eino": [["isäntä", "Eino, se ei ole kaukosäädin. Matolle."]],
	"hiiri": [["isäntä", "Tämä on hiiri. Kämmen päälle ja liu'uta, niin nuoli liikkuu."], ["isäntä", "Kaksi napsautusta nopeasti. Kuin koputtaisi naapurin oveen."]],
	"hidas": [["isäntä", "Kaksi kertaa, nopeasti!"], ["isäntä", "Nopeammin. Kop kop."]],
	"tiimalasi": [["isäntä", "Tiimalasi. Kone miettii."], ["", "Mulla tuo sama lasi on ollu kymmenen minuuttia."]],
	"siirto": [["isäntä", "Tartu sinisestä palkista, pidä nappi pohjassa ja vedä."]],
	"ohi": [["isäntä", "Melkein. Kulmat katkoviivan kulmiin."]],
	"siirretty": [["isäntä", "Ikkuna tuli perässä kuin koira. Hyvä!"]],
	"nimi": [["isäntä", "Sitten nimi. Kirjain kerrallaan, ei tarvitse hakata."], ["", "Mistä löytyy se ö?"]],
	"lyhyt": [["isäntä", "Ainakin etunimi."]],
	"nimi_ok": [["isäntä", "Kaunis nimi. Ja ilman korjauslakkaa!"]],
	"lopeta": [["isäntä", "Ei vielä lopeteta! Tallenna, ei Lopeta."]],
	"tulosta": [["isäntä", "Se tulostin on oikukas. Annetaan sen levätä."]],
	"levyke": [["isäntä", "Levyke on siinä vieressä. Etiketti ylöspäin, metalli edellä."]],
	"vaarin": [["isäntä", "Ei väkisin! Etiketti ylöspäin."], ["", "Mulla se meni toisinpäin ja jäi sinne."]],
	"sisassa": [["isäntä", "Klonk. Juuri tuo ääni."]],
	"uudelleen": [["isäntä", "Nyt Yritä uudelleen."]],
	"peruuta": [["isäntä", "Peruuta ei tallenna mitään. Se toinen nappi."]],
	"rouskutus": [["isäntä", "Kuuletteko? Se kirjoittaa."], ["", "Kuuluuko sen rouskuttaa noin?"]],
	"tallessa": [["isäntä", "Nyt se on tallessa, vaikka sähköt menisi."]],
	"dos": [["isäntä", "Viimeinen: DOS-kehote. Se ei sano mitään, jos te ette sano ensin."]],
	"vaara_komento": [["isäntä", "D, I, R. Kone on tarkka kuin verottaja."]],
	"dir": [["isäntä", "Siinä on koneen sisältö. Ja teidän nimi on nyt tiedosto."]],
	"pasianssi": [["isäntä", "Pasianssi on vasta ensi viikolla, edistyneille."], ["", "Shh. Täällä jo pelataan."]],
	"jarjestys": [["isäntä", "Mennään järjestyksessä."]],
	"todistus": [["isäntä", "Hienoa! Te olette nyt atk-ihminen."]],
}
const KIRJAIMET := 15  # mahtuu Kirjoittimen riville
const LEVY_TOL := 0.16  # rad: levyke mahtuu rakoon

# Otteet: hiirikäsi (ranteen paikka hiiren kehyksessä, nokka, kierto, kallistus), sormien koukistukset ja peukalon osuus.
var hiiriote := {"paikka": Vector3(0.010, 0.0441, 0.105), "nokka": 0.28, "kierto": 0.0, "kallistus": 0.0, "index": [0.45, 0.30, 0.177], "middle": [0.404, 0.368, 0.166],
	"ring": [0.702, 0.33, 0.28], "pinky": [0.90, 0.355, 0.0585], "peukalo": 0.636, "kyynar": Vector3(0.6, -0.8, 0.2)}
var kosketus := 0.0085  # sormenpään kehyksen origo näppäimen pinnasta, kun iho koskettaa
var kirjote := [1.2, 0.35, 0.0]  # kirjoittavan sormen lasku, kääntö ja kierre (oikea; vasen peilikuvana)
var SIIRTO := {"alku": Vector3(0, 0.12, 0.10), "virta": Vector3(0, 0.20, 0.10), "ruutu": Vector3(0, 0.12, 0.10), "nappis": Vector3(0, 0.10, 0.12), "asema": Vector3(0, 0.20, 0.10),
	"eino": Vector3(0, 0.12, 0.10), "todistus": Vector3(0, 0.12, 0.10)}
var OTTEET := {
	"hiiri": [0.02, Vector3.ZERO, [0.3, 0.4, 0.2], LOYSA, 0, false, 0.0, Vector3(0.6, -0.8, 0.2)],
	"osoitus": [0.012, Vector3.ZERO, [0.30, 0.32, 0.12], LOYSA, 0, false, 0.0, Vector3(0.9, -0.4, 0.2)],
	"kirjoitus": [0.012, Vector3.ZERO, [0.30, 0.32, 0.12], NYRKKI, 0, false, 0.0, Vector3(0.9, -0.4, 0.2)],
	"levy": [0.0017, Vector3.ZERO, [0.75, 0.5, 0.15], LOYSA, 13, true, 0.0, Vector3(1.0, 0.1, 0.1)],
	"paperi_o": [0.0003, Vector3.ZERO, [0.75, 0.5, 0.15], SUORAT, 21, false, 1.2, Vector3(0.6, -0.8, 0.2)],
	"paperi_v": [0.0003, Vector3.ZERO, [0.75, 0.5, 0.15], SUORAT, 14, true, 1.2, Vector3(0.6, -0.8, 0.2)],
}
const SORMENPAA := 0.0095
const LEVY_OTE := Transform3D(Vector3(0, 1, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, 0.037))  # +X = levykkeen paksuus
const PAPERI := Vector2(0.210, 0.297)
const PAPERI_KULMA := Vector3(0.088, -0.112, 0)  # peukalon paikka alakulmassa (oikea; vasen peilikuvana)

var osat := {}  # mikro386.gd kone()
var eino: Node3D
var einon_kone := {}
var ok := false
var score := 0.0
var bot := false  # testi: kiinteä askel, liike ja testi_alas ohjelmasta
var liike := Vector2.ZERO

var _vaihe := "alku"
var _vt := 0.0
var _tehtava := VIRTA
var _virheet := 0
var _aika := 0.0
var _nakyma := {}
var _r: Control  # atk_ruutu.gd
var _klik := 0.0
var _kiihtyvyys := 0.0
var _hiiri := Vector2.ZERO  # hiiren paikka matolla (m)
var _kytkin := 0.0
var _painettu_virta := -1.0
var _avaus := 0.0
var _kirj := {}  # "_l"/"_r": {"p", "alku", "nro", "t", "jono"}
var _enter_t := -1.0
var _lv := "poyta"  # levyke: poyta, ota, kaanna, sisaan, asemassa
var _lt := 0.0
const RULLA0 := 2.45  # nostettaessa väärin päin ja vinossa (rad)
var _rulla := RULLA0  # levykkeen kierto pitkittäisakselin ympäri, 0 = etiketti ylhäällä
var _tokkaus := 0.0
var _asema_t := 0.0  # aseman rouskutus jäljellä
var _asema_seur := 0.0
var _seuraava_t := -1.0
var _seuraava := ""
var _gag_t := -1.0
var _einon_hiiri: Node3D
var _gag_kanta := Basis()  # hiiren kanta käden luussa
var _gag_keski := Vector3.ZERO  # otteen kohta käden luusta (m)
var _paperi: Node3D
var _paperi_vp: SubViewport
var _raija_alku := Transform3D()
var _hartiat := Vector3.INF


func _init() -> void:
	super()
	_rajaus = "alku"
	kumarrus = 0.10


func _start() -> void:
	super()
	_omat.siirto = SIIRTO.alku
	_cam.near = 0.05
	_nakyma = Ruutu.nakyma(self)
	_r = _nakyma.ruutu
	_r.lupa = func(n: String) -> bool:
		if n == "valikko" and _tehtava != TALLENNA:
			_huuda("jarjestys", 1.0, true)
			return false
		return true
	_r.tapahtui.connect(_tapahtui)
	_lasi().set_shader_parameter("kuva", (_nakyma.vp as SubViewport).get_texture())
	M.virta(osat, false)
	(osat.levyke as Node3D).transform = _levy_poydalla()
	for lr: String in ["_l", "_r"]:
		var koti := M.nappaimen_paikka(M.nappaimen_nro("S" if lr == "_l" else "L")) + Vector3(0, 0.014, 0)
		_kirj[lr] = {"p": koti, "alku": koti, "koti": koti, "nro": -1, "t": 9.0, "jono": [], "syvyys": 0.0}
	if isanta.has("solmu") and is_instance_valid(isanta.solmu):
		var ra: Node3D = isanta.solmu
		_raija_alku = ra.global_transform
		ra.global_position = to_global(Vector3(-0.62, 0, -0.62)) * Vector3(1, 0, 1) + Vector3(0, _raija_alku.origin.y, 0)
		ra.rotation.y = B.yaw_to(Vector3(0.62, 0, 1.25))
		_raijan_ilme("hymy", 0.6)
	_huuda("alku", 1.0, true)


func _exit_tree() -> void:
	CamCtl.typing = false
	_gag_pois()
	if is_instance_valid(osat.get("juuri")):
		_lasi().set_shader_parameter("kuva", null)
		M.virta(osat, false)
		(osat.hiiri as Node3D).position = M.MATTO + Vector3(0, 0.0052, 0)
		M.hiirijohto(osat.juuri, osat.hiirijohto, (osat.hiiri as Node3D).position)
		(osat.levyke as Node3D).transform = Transform3D(Basis(Vector3.UP, 0.22), M.LEVYKKEEN_PAIKKA)
		(osat.levyke as Node3D).visible = true
		((osat.nappaimisto as Node3D).get_meta("hatut") as ShaderMaterial).set_shader_parameter("alhaalla", Vector4(-1, 0, -1, 0))
		((osat.torni as Node3D).get_meta("luukku") as Node3D).rotation.x = 0.0
		for k in ["vasen", "oikea"]:
			((osat.hiiri as Node3D).get_meta(k) as Node3D).rotation.x = 0.0
	if isanta.has("solmu") and is_instance_valid(isanta.solmu) and (isanta.solmu as Node3D).is_inside_tree():
		(isanta.solmu as Node3D).global_transform = _raija_alku
		_raijan_ilme("neutraali")
	super()


func _raijan_ilme(n: String, voima := 1.0) -> void:
	if isanta.has("solmu") and is_instance_valid(isanta.solmu) and "ilmeet" in isanta.solmu and isanta.solmu.ilmeet != null:
		isanta.solmu.ilmeet.aseta(n, voima)


func _lasi() -> ShaderMaterial:
	return (osat.naytto as Node3D).get_meta("lasi")


func tulos() -> Dictionary:
	return {"mistakes": _virheet, "time": _aika, "quit": not ok}


# --- Testin rajapinta ---------------------------------------------------------------------------------------------------------

func press() -> void:
	_action()


func phase() -> String:
	return _vaihe


func task() -> int:
	return _tehtava


# --- Kulku ------------------------------------------------------------------------------------------------------------------------

func _uusi(v: String) -> void:
	_vaihe = v
	_vt = 0.0
	CamCtl.typing = v == "kirjoitus"
	if _r != null:
		_r.kirjoitus = v == "kirjoitus"


func _process(delta: float) -> void:
	super(1.0 / 60.0 if bot else delta)


func _kirjoittaa() -> bool:
	return _vaihe == "kirjoitus"


## Kirjoittaessa F on kirjain: silloin lopetetaan vain tauolta (Esc).
func _lopetusnappain() -> bool:
	return not _kirjoittaa()


func _virhe(huuto: String, viesti := "") -> void:
	_virheet += 1
	_shake = maxf(_shake, 0.25)
	_huuda(huuto, 1.0, true)
	if viesti != "":
		_sano(viesti)


func _seuraava_tehtava() -> void:
	_tehtava += 1
	Sfx.palaute("onnistuminen", -9.0)


func _myohemmin(s: float, v: String) -> void:
	_seuraava_t = s
	_seuraava = v


func _peli(delta: float) -> void:
	_vt += delta
	if _vaihe in ["virta", "tyo", "kirjoitus", "levyke"]:
		_aika += delta
	_r.askel(delta)
	if _seuraava_t >= 0.0:
		_seuraava_t -= delta
		if _seuraava_t < 0.0:
			_uusi(_seuraava)
			if _seuraava == "levyke":
				_lv = "ota"
				_lt = 0.0
				_huuda("levyke", 1.0, true)
			elif _seuraava == "todistus":
				_todistus()
	match _vaihe:
		"alku":
			if _vt > 2.6:
				_uusi("virta")
		"virta":
			_virtaan(delta)
		"kaynnistys":
			_kaynnistyy(delta)
		"tyo":
			_osoita(delta)
		"kirjoitus":
			_kirjoita(delta)
		"levyke":
			_levyke(delta)
		"todistus":
			if _vt > 10.0:
				_quit()
	if _asema_t > 0.0:
		_asema_t -= delta
		_asema_seur -= delta
		if _asema_seur <= 0.0:
			_asema_seur = randf_range(0.07, 0.17)
			_soi("askel", -13.0, randf_range(0.85, 1.15))
		M.valo((osat.torni as Node3D).get_meta("asemavalo"), _asema_t > 0.0, 2.2)
	# Kiintolevyn valo välkkyy, kun kone lataa
	var lataa: bool = (_r.tila == "bios" and _r.tila_t > 3.4) or _r.tila == "lataus" or _r.kiire > 0.0 and _asema_t <= 0.0
	M.valo((osat.torni as Node3D).get_meta("levyvalo"), lataa and fmod(_t * 7.3, 1.0) > 0.4, 2.2)
	if lataa and fmod(_t * 9.0, 1.0) < 9.0 * delta:
		_soi("levy", -24.0, randf_range(0.8, 1.25))


func _action() -> void:
	if _end_t >= 0.0:
		return
	match _vaihe:
		"alku":
			_vt = 9.0
		"virta":
			if _painettu_virta < 0.0 and _vt > 0.3:
				_painettu_virta = 0.0
		"tyo":
			if _seuraava_t < 0.0:
				_soi("naks", -9.0, 1.0)
				_r.paina()
		"kirjoitus":
			if Touch.active or Syote.ohjain:  # ei näppäimistöä: toiminto kirjoittaa seuraavan kirjaimen
				_seuraava_kirjain()
		"levyke":
			if _lv == "kaanna" and _lt > 0.15:
				_tyonna()
		"todistus":
			if _vt > 1.6:
				_quit()


# --- Virta ja käynnistys ---------------------------------------------------------------------------------------------------------------

const KYTKIN_T := [0.28, 0.36, 0.62]  # sormi kytkimellä, pohjassa, irti


func _virtaan(delta: float) -> void:
	if _painettu_virta < 0.0:
		return
	var t0 := _painettu_virta
	_painettu_virta += delta
	if t0 < KYTKIN_T[1] and _painettu_virta >= KYTKIN_T[1]:
		_soi("kytkin", -3.0)
		M.virta(osat, true)
		M.valo((osat.torni as Node3D).get_meta("levyvalo"), true)
		_soi("puhallin", -20.0)
		_soi("putki", -10.0)
		_avaus = 0.0
		_r.virta()
	if _painettu_virta > KYTKIN_T[2] + 0.25:
		_seuraava_tehtava()
		_uusi("kaynnistys")
		_huuda("kaynnistys", 1.0, true)


func _kaynnistyy(delta: float) -> void:
	if _gag_t < 0.0 and _r.tila == "bios" and _r.tila_t > 1.7 and is_instance_valid(eino) and eino.visible:
		_gag_t = 0.0
		_gag_alkaa()
	if _gag_t >= 0.0:
		_gag(delta)


func _tapahtui(n: String) -> void:
	if n == "piippaus":
		_soi("piip", -14.0)
	elif n == "valmis":
		_soi("tervehdys", -12.0)
		_uusi("tyo")
		_huuda("hiiri", 1.0, true)
	elif n.begins_with("avaa:"):
		_avaa(n.get_slice(":", 1))
	elif n.begins_with("hidas:"):
		if _tehtava == AVAA and n == "hidas:kirjoitin" or _tehtava == DOS and n == "hidas:dos":
			_virhe("hidas", "Kaksi napsautusta nopeasti peräkkäin, hiiri paikallaan.")
	elif n == "kirjoitin":
		_seuraava_tehtava()
		_r.kohde = true
		_huuda("siirto", 1.0, true)
	elif n == "siirretty":
		_siirretty()
	elif n.begins_with("valikko:"):
		_valikosta(n.get_slice(":", 1))
	elif n.begins_with("nappi:"):
		_ilmoituksesta(n.get_slice(":", 1))
	elif n == "tallennus":
		_asema_t = 0.0
		M.valo((osat.torni as Node3D).get_meta("asemavalo"), false)
		_seuraava_tehtava()
		_huuda("tallessa", 1.0, true)
		_sano("NIMI.TXT tallennettu levykkeelle.", 2.0)


func _avaa(laji: String) -> void:
	match laji:
		"kirjoitin":
			if _tehtava == AVAA:
				_r.odota(1.9, "kirjoitin")
				_huuda("tiimalasi", 1.0, true)
			else:
				_sano("Kirjoitin on jo auki.", 1.8)
		"pasianssi":
			_huuda("pasianssi", 1.0, true)
		"laskin":
			_sano("Laskin on hyvä kaveri, mutta nyt sitä ei tarvita.", 2.4)
		"kello":
			_sano("Kello näyttää, että kahvitaukoon on vielä tovi.", 2.4)
		"dos":
			if _tehtava == DOS:
				_r.dos_auki()
				_uusi("kirjoitus")
			else:
				_huuda("jarjestys", 1.0, true)


func _siirretty() -> void:
	if _tehtava != RAAHAA:
		return
	if (_r.ikkuna as Rect2).position.distance_to(Ruutu.KOHDE.position) < 26.0:
		_r.ikkuna.position = Ruutu.KOHDE.position
		_r.kohde = false
		_seuraava_tehtava()
		_huuda("siirretty", 1.0, true)
		_myohemmin(0.6, "kirjoitus")
	else:
		_huuda("ohi", 1.0, true)


func _valikosta(k: String) -> void:
	match k:
		"Tallenna":
			_r.ilmoitus = {"otsikko": "Kirjoitin", "rivit": ["Asemassa A: ei ole levykettä.", "Aseta levyke asemaan."], "napit": ["Yritä uudelleen", "Peruuta"]}
			_soi("piip", -13.0, 0.8)
			_seuraava_tehtava()
			_myohemmin(1.5, "levyke")
		"Lopeta":
			_virhe("lopeta")
		"Tulosta":
			_huuda("tulosta", 1.0, true)
		_:
			_sano("Tallenna on kolmas kohta.", 2.0)


func _ilmoituksesta(k: String) -> void:
	if _lv != "asemassa" or _tehtava != LEVYKE:
		return
	if k == "Peruuta":
		_virhe("peruuta")
		return
	_r.ilmoitus = {}
	_r.odota(2.8, "tallennus")
	_asema_t = 2.8
	_asema_seur = 0.1
	_huuda("rouskutus", 1.0, true)


# --- Hiiri --------------------------------------------------------------------------------------------------------------------------------

func _mouse_moved(rel: Vector2) -> void:
	if _vaihe == "tyo":
		_r.osoitin = (_r.osoitin + rel / SENS * 1.05).clamp(Vector2.ZERO, Ruutu.KOKO - Vector2.ONE)
	elif _vaihe == "levyke" and _lv == "kaanna":
		_rulla -= rel.x * 1.6
	elif _vaihe != "kirjoitus":
		super(rel)


func _osoita(delta: float) -> void:
	var mv := liike if bot else Input.get_vector("left", "right", "forward", "back")
	_kiihtyvyys = minf(1.0, _kiihtyvyys + delta / 0.45) if mv.length() > 0.1 else 0.0
	_r.osoitin += mv * lerpf(70.0, 460.0, _kiihtyvyys * _kiihtyvyys) * delta
	if drunk > 0.0:
		_r.osoitin += Vector2(sin(_t * 2.3) + randf_range(-0.6, 0.6), cos(_t * 1.7) + randf_range(-0.6, 0.6)) * drunk * 90.0 * delta
	_r.osoitin = (_r.osoitin as Vector2).clamp(Vector2.ZERO, Ruutu.KOKO - Vector2.ONE)
	if _r.nappi and not _painettu():
		_r.paasta()
		_soi("naks", -14.0, 1.25)


# --- Kirjoittaminen ----------------------------------------------------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if _done or not _kirjoittaa() or get_tree().paused:
		return
	var k := event as InputEventKey
	if k == null or not k.pressed or k.keycode == KEY_ESCAPE or (k.is_action("pause") and k.unicode < 32):
		return
	get_viewport().set_input_as_handled()
	if k.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		if not k.echo:
			enter()
	elif k.keycode == KEY_BACKSPACE:
		pyyhi()
	elif k.unicode >= 32 and not k.echo:
		kirjain(char(k.unicode))


func kirjain(s: String) -> void:
	if not _kirjoittaa() or _enter_t >= 0.0 or _seuraava_t >= 0.0:
		return
	if _r.tila == "dos":
		if (_r.dos_rivi as String).length() < 24:
			_r.dos_rivi += s
	elif (_r.teksti as String).length() < KIRJAIMET:
		_r.teksti += s
	_lyo(s.to_upper())


func pyyhi() -> void:
	if not _kirjoittaa() or _enter_t >= 0.0 or _seuraava_t >= 0.0:
		return
	if _r.tila == "dos":
		_r.dos_rivi = (_r.dos_rivi as String).left(-1)
	else:
		_r.teksti = (_r.teksti as String).left(-1)
	_lyo("BACK")


func enter() -> void:
	if not _kirjoittaa() or _enter_t >= 0.0 or _seuraava_t >= 0.0:
		return
	_lyo("ENTER")
	_enter_t = 0.22


## Kosketusnäytön seuraava kirjain: valmis nimi tai DIR ja Enter.
func _seuraava_kirjain() -> void:
	var malli := "dir" if _r.tila == "dos" else "Kurssilainen"
	var nyt: String = _r.dos_rivi if _r.tila == "dos" else _r.teksti
	if nyt.length() < malli.length():
		kirjain(malli[nyt.length()])
	else:
		enter()


## Sormi näppäimelle: vasen etusormi lyö näppäimistön vasemman puolen, oikea muut.
func _lyo(nimi: String) -> void:
	var nro := M.nappaimen_nro(nimi)
	if nro < 0:
		nro = M.nappaimen_nro("N")
	var q: Array = M.nappaimet()[nro]
	if nimi == "ENTER":
		nro += 1  # leveämpi alaosa
	var lr := "_l" if float(q[1]) + float(q[3]) * 0.5 < 6.3 and nimi != " " else "_r"
	var j: Array = _kirj[lr].jono
	j.append(nro)
	while j.size() > 2:
		j.pop_front()


const LYONTI := [0.075, 0.105, 0.150, 0.200]  # sormi näppäimellä, pohjassa, ylös lähtö, irti (s)
const PAINUMA := 0.0032
const KASIVALI := 0.095  # etusormien pienin väli (m)


func _kirjoita(delta: float) -> void:
	if _enter_t >= 0.0:
		_enter_t -= delta
		if _enter_t < 0.0:
			_entteri()


func _entteri() -> void:
	if _r.tila == "dos":
		var k: String = _r.dos_enter()
		if k == "DIR":
			_huuda("dir", 1.0, true)
			_seuraava_tehtava()
			_myohemmin(2.6, "todistus")
		elif k != "":
			_virhe("vaara_komento")
		return
	if (_r.teksti as String).strip_edges().length() < 3:
		_huuda("lyhyt", 1.0, true)
		return
	_huuda("nimi_ok", 1.0, true)
	_seuraava_tehtava()
	_uusi("tyo")


func _sormet_askel(delta: float) -> void:
	var a := Vector4(-1, 0, -1, 0)
	for lr: String in _kirj:
		var k: Dictionary = _kirj[lr]
		k.t = float(k.t) + delta
		if not (k.jono as Array).is_empty() and k.t >= LYONTI[2]:
			k.nro = (k.jono as Array).pop_front()
			k.alku = k.p
			k.t = 0.0
			k.soi = false
		k.syvyys = 0.0
		if int(k.nro) >= 0:
			var kohta := M.nappaimen_paikka(k.nro)
			var t: float = k.t
			var s := smoothstep(LYONTI[0], LYONTI[1], t) * (1.0 - smoothstep(LYONTI[2], LYONTI[3], t))
			k.syvyys = s * PAINUMA
			var ala := kohta - Vector3(0, k.syvyys, 0)
			if t < LYONTI[0]:
				var u := t / LYONTI[0]
				k.p = (k.alku as Vector3).lerp(ala, u) + Vector3(0, sin(PI * u) * minf(0.012, (k.alku as Vector3).distance_to(kohta) * 0.25), 0)
			else:
				k.p = ala + Vector3(0, 0.006 * smoothstep(LYONTI[2], LYONTI[3] + 0.05, t), 0)
			if t >= LYONTI[0] and not k.soi:
				k.soi = true
				_soi("nappain", -9.0, randf_range(0.92, 1.1))
			if t > 0.9:
				k.nro = -1
		else:
			k.p = (k.p as Vector3).lerp(k.koti, 1.0 - exp(-4.0 * delta))
		if lr == "_l":
			a.x = k.nro
			a.y = k.syvyys
		else:
			a.z = k.nro
			a.w = k.syvyys
	# Kädet eivät mene ristiin: aiemmin lyönyt väistää sivulle.
	var v: Dictionary = _kirj["_l"]
	var o: Dictionary = _kirj["_r"]
	var ahdas := KASIVALI - ((o.p as Vector3).x - (v.p as Vector3).x)
	if ahdas > 0.0:
		if float(v.t) > float(o.t):
			v.p.x -= ahdas
		else:
			o.p.x += ahdas
	((osat.nappaimisto as Node3D).get_meta("hatut") as ShaderMaterial).set_shader_parameter("alhaalla", a)


# --- Levyke --------------------------------------------------------------------------------------------------------------------------------

const LEVY_EDESSA := 0.052  # rako aseman edessä odottaessa (m)
const OTA_T := [0.55, 0.75, 1.45]  # käsi levykkeellä, nosto alkaa, aseman edessä
const SISAAN_T := [0.32, 0.55, 0.78, 1.05]  # puoliksi sisässä, sormi työntää, klonk, valmis


static func _raolla() -> Vector3:
	return M.TORNI + M.ASEMA


static func _levy_poydalla() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, 0.22) * Basis(Vector3.BACK, PI), M.LEVYKKEEN_PAIKKA)


static func _levy_alhaalla() -> Transform3D:
	return Transform3D(Basis(Vector3.BACK, RULLA0), Vector3(-0.38, 0.12, 0.36))


func _levy_edessa(matka := 0.0) -> Transform3D:
	var v := Vector3(sin(_t * 1.9), sin(_t * 2.7 + 1.0), 0) * (0.0006 + 0.006 * drunk) * (1.0 if matka <= 0.0 else 0.0)
	return Transform3D(Basis(Vector3.BACK, _rulla), _raolla() + Vector3(0, 0, M.LEVYKE.z * 0.5 + LEVY_EDESSA - matka) + v)


func _levyke(delta: float) -> void:
	var t0 := _lt
	_lt += delta
	_tokkaus = maxf(0.0, _tokkaus - delta * 3.5)
	var l: Node3D = osat.levyke
	match _lv:
		"ota":
			if t0 < OTA_T[1] and _lt >= OTA_T[1]:
				_soi("muovi", -14.0)
			# Tarttuminen jää kuvan alapuolelle: levyke nousee kuvaan kädessä.
			if _lt >= OTA_T[0]:
				l.transform = _vali(_levy_alhaalla(), _levy_edessa(), smoothstep(OTA_T[1], OTA_T[2], _lt))
			if _lt >= OTA_T[2]:
				_lv = "kaanna"
				_lt = 0.0
		"kaanna":
			var a := liike.x if bot else Input.get_axis("left", "right")
			_rulla = clampf(_rulla - a * 2.6 * delta, -0.5, RULLA0 + 0.1)
			l.transform = _levy_edessa(0.040 * sin(PI * minf(1.0, _tokkaus)))
		"sisaan":
			var puolessa := LEVY_EDESSA + M.LEVYKE.z - 0.030
			var matka := puolessa * smoothstep(0.0, SISAAN_T[0], _lt) + 0.0285 * smoothstep(SISAAN_T[1], SISAAN_T[2], _lt)
			_rulla = lerpf(_rulla, 0.0, 1.0 - exp(-20.0 * delta))
			l.transform = _levy_edessa(maxf(matka, 0.0001))
			if t0 < SISAAN_T[2] and _lt >= SISAAN_T[2]:
				_soi("klonk", -3.0)
				_shake = maxf(_shake, 0.08)
				_huuda("sisassa", 1.0, true)
			if _lt >= SISAAN_T[3] + 0.35:
				_lv = "asemassa"
				l.visible = false
				_asema_t = 0.7
				_uusi("tyo")
				_huuda("uudelleen", 1.0, true)
	((osat.torni as Node3D).get_meta("luukku") as Node3D).rotation.x = 1.35 * (smoothstep(0.02, 0.16, _lt) if _lv == "sisaan" and _lt < SISAAN_T[3] else 0.0)


func _tyonna() -> void:
	if absf(_rulla) <= LEVY_TOL:
		_lv = "sisaan"
		_lt = 0.0
		_viesti_t = minf(_viesti_t, 0.2)  # "Ei mahdu näin päin" ei jää ruudulle, kun levyke menee sisään
		_soi("liuku", -10.0)
		return
	_tokkaus = 1.0
	_soi("tomps", -7.0)
	_virhe("vaarin", "Ei mahdu näin päin. Käännä etiketti ylöspäin ja vaakaan." if absf(_rulla) > 0.6 else "Vinossa. Vaakaan, niin se luiskahtaa sisään.")


# --- Eino -----------------------------------------------------------------------------------------------------------------------------------

var gag_kallistus := 0.4  # hiiren kallistus akselinsa ympäri (rad): peukalo päällä vasemmalla, kämmen ylös
const GAG := [0.5, 1.3, 3.0, 3.6]  # katse Einoon, hiiri ylhäällä, laskee, loppu


func _gag_alkaa() -> void:
	if einon_kone.is_empty():
		return
	# Hiiri kuin kaukosäädin: peukalo napeilla, sormet alla, keula näyttöä kohti.
	var g := Ote.pinch(eino, "_r", 0.0155, {"etu": [0.35, 0.45, 0.2], "muut": {"middle": [0.4, 0.5, 0.25], "ring": [0.55, 0.65, 0.3], "pinky": [0.7, 0.7, 0.35]}})
	if g.is_empty():
		return
	var z := -(g.suunta as Vector3)
	var y: Vector3 = g.pehmea
	_gag_kanta = Basis(y.cross(z).normalized(), y, z)
	_gag_keski = (g.center as Vector3) * float(g.scale)
	var b := _gag_kanta.scaled(Vector3.ONE / float(g.scale))
	var ba := BoneAttachment3D.new()
	ba.bone_name = "hand_r"
	ba.name = "Ote_r"
	(eino.skeleton as Skeleton3D).add_child(ba)
	_einon_hiiri = M.hiiri()
	_einon_hiiri.transform = Transform3D(b, (g.center as Vector3) - b * Vector3(0, 0.0165, 0.032))
	ba.add_child(_einon_hiiri)
	eino.set_grip("_r", g.rots)
	(einon_kone.hiiri as Node3D).visible = false


func _gag(delta: float) -> void:
	var t0 := _gag_t
	_gag_t += delta
	if _einon_hiiri == null:
		return
	var w := smoothstep(0.0, GAG[1], _gag_t) * (1.0 - smoothstep(GAG[2], GAG[3], _gag_t))
	# Käsi kohti näyttöä rinnan korkeudella, ranne näpäyttää kuin kanavaa vaihtaen.
	var olka: Vector3 = eino.bone_position("upperarm_r")
	var nayt: Vector3 = eino.to_local((einon_kone.naytto as Node3D).to_global(Vector3(0, 0.25, 0.1)))
	var ote := olka + (nayt - olka).normalized() * 0.46 + Vector3(0, 0.17, 0)
	var nap := maxf(0.0, sin(_gag_t * 9.0)) * 0.10
	var z := -(nayt - ote).normalized().rotated((nayt - ote).cross(Vector3.UP).normalized(), nap)
	var x := Vector3.UP.rotated(z, gag_kallistus).cross(z).normalized()
	var kanta := Basis(x, z.cross(x), z) * _gag_kanta.transposed()
	eino.set_ik("gag", "upperarm_r", "lowerarm_r", "hand_r", ote - kanta * _gag_keski, olka + Vector3(0, -0.4, 0) + (nayt - olka).normalized() * 0.1)
	eino.set_ik_orient("gag", kanta, 1.0)
	eino.set_ik_weight("gag", w)
	var h: Transform3D = (einon_kone.juuri as Node3D).global_transform.affine_inverse() * _einon_hiiri.global_transform.orthonormalized()
	var n := h * Vector3(0, 0.0098, -0.056)
	var e := n - h.basis.z * 0.03
	M.johto(einon_kone.juuri, einon_kone.hiirijohto, [n, e, e.lerp(Vector3(0.36, 0.0, -0.06), 0.45) * Vector3(1, 0.55, 1), Vector3(0.345, 0.0032, 0.02), Vector3(0.318, 0.0032, -0.105), Vector3(0.290, 0.0032, -0.180), Vector3(0.285, -0.010, -0.232), Vector3(0.280, -0.40, -0.245)])
	if t0 < 1.5 and _gag_t >= 1.5:
		_huuda("eino", 1.0, true)
	if _gag_t >= GAG[3]:
		_gag_pois()


func _gag_pois() -> void:
	if _einon_hiiri == null:
		return
	if is_instance_valid(eino):
		eino.clear_ik_chain("gag")
		Ote.release(eino, "_r")
		eino.clear_grip("_r")
	if is_instance_valid(einon_kone.get("hiiri")):
		(einon_kone.hiiri as Node3D).visible = true
		M.hiirijohto(einon_kone.juuri, einon_kone.hiirijohto, (einon_kone.hiiri as Node3D).position)
	_einon_hiiri = null


# --- Todistus --------------------------------------------------------------------------------------------------------------------------------

func _nimi() -> String:
	var n := (_r.teksti as String).strip_edges()
	return n if n != "" else "Kurssilainen"


func _todistus() -> void:
	ok = true
	score = clampf(1.0 - _virheet * 0.06 - maxf(0.0, _aika - 130.0) / 300.0, 0.2, 1.0)
	_paperi_vp = SubViewport.new()
	_paperi_vp.size = Vector2i(840, 1188)
	_paperi_vp.disable_3d = true
	_paperi_vp.msaa_2d = Viewport.MSAA_4X
	_paperi_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var c := Control.new()
	c.size = Vector2(840, 1188)
	c.draw.connect(_piirra_todistus.bind(c))
	_paperi_vp.add_child(c)
	add_child(_paperi_vp)
	_paperi = Node3D.new()
	add_child(_paperi)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _paperi_vp.get_texture()
	m.roughness = 0.9
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var taka := StandardMaterial3D.new()
	taka.albedo_color = Color(0.93, 0.92, 0.87)
	taka.roughness = 0.95
	for i in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = _arkki(i == 1)
		mi.material_override = m if i == 0 else taka
		_paperi.add_child(mi)
	_raijan_ilme("hymy")
	_soi("paperi", -10.0)
	Sfx.palaute("voitto", -6.0)
	_huuda("todistus", 1.0, true)


## A4-arkki, joka kaartuu hieman pituussuunnassa. taka = takapuoli.
static func _arkki(taka: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 14
	for j in n + 1:
		for i in 2:
			var u := Vector2(i, float(j) / n)
			st.set_uv(u)
			st.add_vertex(Vector3((u.x - 0.5) * PAPERI.x, (0.5 - u.y) * PAPERI.y, _kaari(u.y) - (0.0003 if taka else 0.0)))
	for j in n:
		var a := j * 2
		for k: int in ([a, a + 1, a + 2, a + 1, a + 3, a + 2] if not taka else [a, a + 2, a + 1, a + 1, a + 2, a + 3]):
			st.add_index(k)
	st.generate_normals()
	return st.commit()


static func _kaari(v: float) -> float:
	return -0.020 * pow(1.0 - v, 2.0)


func _paperi_tf() -> Transform3D:
	var u := smoothstep(0.4, 1.2, _vt)  # kädet ensin arkin kulmiin sylin puolella, sitten arkki nousee eteen
	var r: Array = _rajaukset().todistus
	var d := ((r[1] as Vector3) - (r[0] as Vector3)).normalized()
	var sivu := d.cross(Vector3.UP).normalized()
	var ylos := sivu.cross(d)
	var p: Vector3 = r[0] + d * arkki[0] + sivu * arkki[1] + ylos * (arkki[2] + 0.002 * sin(_t * 1.3))
	var valmis := Transform3D(Basis(sivu, ylos, -d) * Basis(Vector3.UP, arkki[3]) * Basis(Vector3.RIGHT, -0.05), p)
	var syli := Transform3D(Basis(sivu, ylos, -d) * Basis(Vector3.RIGHT, syliote[1]), (r[0] as Vector3) + (syliote[0] as Vector3))
	return _vali(syli, valmis, u)


func _piirra_todistus(c: Control) -> void:
	var f := Kyltit.fontti()
	var lih := Kyltit.fontti("antiikva")
	var kone := Kyltit.fontti("naytto")
	var kasi := Kyltit.fontti("kasin")
	var puna := Color(0.52, 0.09, 0.08)
	var muste := Color(0.13, 0.12, 0.13)
	var w := 840.0
	c.draw_rect(Rect2(0, 0, w, 1188), Color(0.975, 0.965, 0.92))
	c.draw_rect(Rect2(38, 38, w - 76, 1112), puna, false, 7.0)
	c.draw_rect(Rect2(54, 54, w - 108, 1080), Color(0.75, 0.60, 0.30), false, 2.5)
	for p: Vector2 in [Vector2(54, 54), Vector2(w - 54, 54), Vector2(54, 1134), Vector2(w - 54, 1134)]:
		c.draw_circle(p, 13, puna)
		c.draw_circle(p, 7, Color(0.75, 0.60, 0.30))
	# Merkki: avoin kirja ja kuvaruutu
	var m := Vector2(w / 2.0, 158)
	for s: float in [-1.0, 1.0]:
		c.draw_colored_polygon(PackedVector2Array([m + Vector2(0, 46), m + Vector2(s * 88, 30), m + Vector2(s * 88, 62), m + Vector2(0, 78)]), Color(0.20, 0.32, 0.56))
		c.draw_colored_polygon(PackedVector2Array([m + Vector2(0, 40), m + Vector2(s * 80, 25), m + Vector2(s * 80, 53), m + Vector2(0, 68)]), Color(0.99, 0.99, 0.97))
	c.draw_rect(Rect2(m + Vector2(-46, -62), Vector2(92, 74)), Color(0.72, 0.68, 0.56))
	c.draw_rect(Rect2(m + Vector2(-37, -54), Vector2(74, 54)), Color(0.05, 0.40, 0.42))
	c.draw_string(kone, m + Vector2(-31, -20), "C:\\>_", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color(0.95, 0.97, 0.9))
	c.draw_rect(Rect2(m + Vector2(-16, 12), Vector2(32, 12)), Color(0.60, 0.56, 0.45))
	var rivi := func(y: float, t: String, koko: int, vari: Color, fo: Font) -> void:
		c.draw_string(fo, Vector2(70, y), t, HORIZONTAL_ALIGNMENT_CENTER, w - 140, koko, vari)
	rivi.call(334.0, "TODISTUS", 88, puna, lih)
	var nk := 62
	while kone.get_string_size(_nimi(), HORIZONTAL_ALIGNMENT_LEFT, -1, nk).x > 560.0:
		nk -= 2
	rivi.call(472.0, _nimi(), nk, Color(0.08, 0.12, 0.42), kone)
	c.draw_line(Vector2(140, 494), Vector2(w - 140, 494), muste, 2.0)
	rivi.call(562.0, "on osallistunut kurssille", 32, muste, f)
	rivi.call(642.0, "ATK-ALKEET", 60, puna, lih)
	rivi.call(712.0, "hiiri ja ikkunat  ·  tekstinkäsittely", 30, muste, f)
	rivi.call(754.0, "levykkeen käyttö  ·  DOS", 30, muste, f)
	rivi.call(840.0, "Virheitä %d      Aika %d:%02d" % [_virheet, int(_aika) / 60, int(_aika) % 60], 30, muste, kone)
	rivi.call(884.0, "Arvosana: %s" % ("kiitettävä" if score > 0.85 else "hyvä" if score > 0.65 else "tyydyttävä" if score >= 0.5 else "sitkeä"), 30, muste, kone)
	c.draw_string(kasi, Vector2(480, 1010), "Raija K.", HORIZONTAL_ALIGNMENT_LEFT, -1, 62, Color(0.10, 0.14, 0.45))
	c.draw_line(Vector2(440, 1026), Vector2(740, 1026), muste, 2.0)
	c.draw_string(f, Vector2(440, 1062), "Kouluttaja, pääkirjasto", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, muste)
	# Leima vinossa
	c.draw_set_transform(Vector2(210, 1000), -0.22)
	var leima := Color(0.72, 0.12, 0.14, 0.82)
	c.draw_arc(Vector2.ZERO, 84, 0, TAU, 64, leima, 6.0)
	c.draw_arc(Vector2.ZERO, 58, 0, TAU, 64, leima, 2.5)
	c.draw_string(Kyltit.fontti("lihava"), Vector2(-60, 15), "ATK", HORIZONTAL_ALIGNMENT_CENTER, 120, 44, leima)
	var ymp := "KAJAANIN PÄÄKIRJASTO  ·  "
	for i in ymp.length():
		var a := TAU * i / ymp.length() - PI / 2.0
		c.draw_set_transform(Vector2(210, 1000) + Vector2.from_angle(a - 0.22) * 64.0, a - 0.22 + PI / 2.0)
		c.draw_string(f, Vector2(-6, 0), ymp[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, leima)
	c.draw_set_transform(Vector2.ZERO)


# --- Kohteet näkyviin -------------------------------------------------------------------------------------------------------------------------

func _nayta(delta: float) -> void:
	_sormet_askel(delta)
	# Hiiri matolla osoittimen mukaan
	var c: Vector2 = (_r.osoitin as Vector2) / Ruutu.KOKO - Vector2(0.5, 0.5)
	var h := Vector2(c.x * 0.105, c.y * 0.080)
	var ennen := _hiiri
	_hiiri = _hiiri.lerp(h, 1.0 - exp(-30.0 * delta))
	var hn: Node3D = osat.hiiri
	if _hiiri.distance_to(ennen) > 0.00001:
		hn.position = M.MATTO + Vector3(_hiiri.x, 0.0052, _hiiri.y)
		M.hiirijohto(osat.juuri, osat.hiirijohto, hn.position)
	hn.rotation.y = lerp_angle(hn.rotation.y, clampf(-(_hiiri.x - ennen.x) * 14.0, -0.12, 0.12), 1.0 - exp(-8.0 * delta))
	_klik = move_toward(_klik, 1.0 if _r.nappi else 0.0, delta / 0.045)
	(hn.get_meta("vasen") as Node3D).rotation.x = -0.030 * _klik
	# Kytkin, kuvaputken syttyminen
	var ky := 0.0
	if _painettu_virta >= 0.0:
		ky = smoothstep(KYTKIN_T[0], KYTKIN_T[1], _painettu_virta) * lerpf(1.0, 0.55, smoothstep(KYTKIN_T[2] - 0.1, KYTKIN_T[2], _painettu_virta))
	_kytkin = ky
	((osat.torni as Node3D).get_meta("kytkin") as Node3D).position.z = M.TORNI_K.z * 0.5 - 0.0050 * ky
	if _r.tila != "pois":
		_avaus = minf(1.0, _avaus + delta / 0.9)
	_lasi().set_shader_parameter("avaus", _avaus)
	if _paperi != null:
		_paperi.transform = _paperi_tf()
	var kohde: Vector3 = SIIRTO[_rajaus]
	_hartiat = kohde if _hartiat == Vector3.INF else _hartiat.lerp(kohde, 1.0 - exp(-5.0 * delta))
	_omat.siirto = _hartiat


func _rajaukset() -> Dictionary:
	return {
		"alku": [Vector3(0.02, 0.47, 0.68), Vector3(-0.20, 0.29, -0.55), 52.0],
		"virta": [Vector3(-0.10, 0.36, 0.56), Vector3(-0.275, 0.155, 0.13), 40.0],
		"ruutu": [Vector3(0.10, 0.40, 0.64), Vector3(0.100, 0.187, 0.12), 39.0],
		"nappis": [Vector3(0.02, 0.50, 0.70), Vector3(0.02, 0.088, 0.17), 42.5],
		"asema": [Vector3(-0.20, 0.49, 0.52), Vector3(-0.330, 0.195, 0.17), 37.0],
		"eino": [Vector3(0.02, 0.49, 0.62), Vector3(-0.92, 0.350, 0.36), 35.0],
		"todistus": [Vector3(0.02, 0.47, 0.68), Vector3(-0.22, 0.40, -0.40), 46.0],
	}


func _kuvakulma() -> Array:
	var n := _rajaus
	match _vaihe:
		"alku":
			n = "alku"
		"virta":
			n = "virta"
		"kaynnistys":
			n = "eino" if _gag_t >= 0.0 and _gag_t < GAG[3] and _einon_hiiri != null else "ruutu"
		"tyo":
			n = "ruutu"
		"kirjoitus":
			n = "nappis"
		"levyke":
			n = "asema"
		"todistus":
			n = "todistus"
	_rajaus = n
	return _rajaukset()[n]


# --- Kädet ------------------------------------------------------------------------------------------------------------------------------------------

func _huudot() -> Dictionary:
	return HUUDOT


func _otetaulu() -> Dictionary:
	return OTTEET


func _lepo_ote() -> String:
	return "osoitus"


func tee_ote(malli: String, kierto := NAN, kaanto := -1, kallistus := NAN, kyynar := Vector3.ZERO, lr := "_r") -> Dictionary:
	if malli == "hiiri":
		return _tee_hiiriote()
	if not malli in ["osoitus", "kirjoitus"]:
		return super(malli, kierto, kaanto, kallistus, kyynar, lr)
	var o: Array = OTTEET[malli]
	var g := Ote.pinch(_omat.hahmo, lr, o[0], {"etu": o[2], "muut": o[3]})
	var s: float = g.scale
	var z := -(g.suunta as Vector3)
	var y := -(g.pehmea as Vector3)
	var kanta := Basis(y.cross(z).normalized() / s, y / s, z / s)
	var paa: Vector3 = (g.karki as Vector3) - (g.suunta as Vector3) * SORMENPAA / s
	return {"rots": Ote.osittain(_omat.hahmo, g.rots, 1.0, 0.5), "kyynar": o[7] if kyynar == Vector3.ZERO else kyynar, "pinsetti": g.rots, "kasi": Transform3D(kanta, paa).affine_inverse()}


## Kaari näppäimistölle ja hiirelle tullessa: käsi ei kulje näppäimistön reunan eikä pöydän läpi.
func _kasi_lisa() -> Vector3:
	var t: float = _liuku["_r"].t
	return Vector3(0, 0.055 * sin(PI * clampf(t / 0.45, 0.0, 1.0)), 0) if _vaihe != "todistus" else Vector3.ZERO


## Käsi tulee pöydän reunan yli kameran vierestä, ei pöydän läpi.
func _piilokasi(lr := "_r") -> Transform3D:
	var s := 1.0 if lr == "_r" else -1.0
	return Transform3D(_omat.katse() * Basis.from_euler(Vector3(-PI / 2.0, 0, 0)), Vector3(eye.x + 0.30 * s, 0.10, 0.62))


## Kämmen hiiren selällä: etu- ja keskisormi napeilla, peukalo ja kaksi muuta sivuilla. Esineen kehys = hiiri.
func _tee_hiiriote() -> Dictionary:
	var q := hiiriote
	var g := Ote.pinch(_omat.hahmo, "_r", 0.02, {"etu": q.index, "muut": {"middle": q.middle, "ring": q.ring, "pinky": q.pinky}})
	var y := -(g.n as Vector3)
	var z := -(g.f as Vector3)
	var k := Basis(y.cross(z).normalized(), y, z)
	var b := Basis(Vector3.UP, q.kierto) * Basis(Vector3.RIGHT, q.nokka) * Basis(Vector3.BACK, q.kallistus)
	return {"rots": Ote.osittain(_omat.hahmo, g.rots, 1.0, q.peukalo), "kyynar": q.kyynar, "pinsetti": g.rots, "kasi": Transform3D(b * k.transposed(), q.paikka)}


## Etusormi painaa hiiren nappia: tyvinivel koukistuu hieman.
func _sormet(malli: String, o: Dictionary) -> Dictionary:
	if malli != "hiiri" or _klik <= 0.0:
		return o.rots
	if not o.has("alas"):
		var q := hiiriote.duplicate(true)
		q.index[0] = float(q.index[0]) + 0.045
		var vanha := hiiriote
		hiiriote = q
		o.alas = _tee_hiiriote().rots
		hiiriote = vanha
	var out := {}
	for i: int in o.rots:
		out[i] = (o.rots[i] as Quaternion).slerp(o.alas[i], _klik)
	return out


## Osoittavan sormen kehys: sormenpää koskettaa pistettä p, sormi laskee lasku (rad), kääntyy kaanto (+ = vasemmalle) ja ranne kiertyy
## sormen ympäri kierre (rad).
func sormi_tf(p: Vector3, lasku: float, kaanto: float, kierre := 0.0, irti := 0.0, normaali := Vector3.UP) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, kaanto) * Basis(Vector3.RIGHT, -lasku) * Basis(Vector3.BACK, kierre), p + normaali * (kosketus + irti))


func _kirj_tf(lr: String) -> Transform3D:
	var s := 1.0 if lr == "_r" else -1.0
	return sormi_tf(_kirj[lr].p, kirjote[0], kirjote[1] * s, kirjote[2] * s)


func _kaden_kohde() -> Array:
	match _vaihe:
		"todistus":
			return ["paperi", "paperi_o", paperiote("_r"), 0.38] if _paperi != null else []
		"kirjoitus":
			return ["kirj", "kirjoitus", _kirj_tf("_r"), 0.4]
	var hn: Node3D = osat.hiiri
	return ["hiiri", "hiiri", hn.transform, 0.45]


var arkki := [0.46, 0.125, 0.030, -0.09]  # valmis todistus: etäisyys silmästä, sivulle, ylös (m) ja kääntö (rad)
var syliote := [Vector3(0.04, -0.26, -0.22), -0.9]  # todistuksen lähtöpaikka silmästä ja kallistus


## Arkin alakulma sormien välissä: +X = arkin normaali (etupuoli).
func paperiote(lr: String) -> Transform3D:
	var s := 1.0 if lr == "_r" else -1.0
	var tf := _paperi_tf() * Transform3D(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0), PAPERI_KULMA * Vector3(s, 1, 1))
	tf.origin.y += 0.10 * (1.0 - smoothstep(0.18, 0.42, _vt))  # kädet nousevat näppäimistöltä kaaressa, eivät pöydän läpi
	return tf


var virtaote := [0.8, -0.25, -0.25]  # sormen lasku, kääntö ja kierre kytkimellä
var tyontoote := [0.4, -0.25, 0.0]


func _vasemman_kohde() -> Array:
	match _vaihe:
		"virta":
			var p := M.TORNI + M.VIRTA + Vector3(0, 0.002, 0.0080)
			var ulos := 0.045
			if _painettu_virta >= 0.0:
				ulos = lerpf(0.045, 0.0, smoothstep(0.0, KYTKIN_T[0], _painettu_virta)) - 0.0050 * smoothstep(KYTKIN_T[0], KYTKIN_T[1], _painettu_virta) + 0.05 * smoothstep(KYTKIN_T[2] - 0.12, KYTKIN_T[2] + 0.2, _painettu_virta)
			return ["virta", "osoitus", sormi_tf(p, virtaote[0], virtaote[1], virtaote[2], ulos, Vector3.BACK), 0.6]
		"kirjoitus":
			return ["kirj", "kirjoitus", _kirj_tf("_l"), 0.4]
		"levyke":
			var l: Transform3D = (osat.levyke as Node3D).transform
			if _lv == "sisaan" and _lt > SISAAN_T[0]:
				var reuna := l * Vector3(0, 0, M.LEVYKE.z * 0.5)
				var pois := 0.06 * smoothstep(SISAAN_T[2] + 0.12, SISAAN_T[3] + 0.2, _lt)
				return ["tyonto", "osoitus", sormi_tf(reuna, tyontoote[0], tyontoote[1], tyontoote[2], 0.004 + pois + 0.02 * (1.0 - smoothstep(SISAAN_T[0], SISAAN_T[1], _lt)), Vector3.BACK), 0.22]
			if _lv == "ota" and _lt < OTA_T[1]:
				return ["ota", "levy", _levy_alhaalla() * LEVY_OTE, OTA_T[0]]
			if _lv in ["ota", "kaanna", "sisaan"]:
				return ["levy", "levy", l * LEVY_OTE, 0.01]
		"todistus":
			if _paperi != null:
				return ["paperi", "paperi_v", paperiote("_l"), 0.38]
	return []


func _aanitaulu() -> Dictionary:
	return {
		"naks": [[[2900.0, 0.30, 160.0], [1700.0, 0.25, 130.0]], 0.5, 260.0, 0.05],
		"nappain": [[[880.0, 0.16, 85.0], [2100.0, 0.12, 120.0], [310.0, 0.22, 70.0]], 0.55, 110.0, 0.10],
		"kytkin": [[[160.0, 0.55, 30.0], [740.0, 0.35, 48.0], [2300.0, 0.18, 80.0]], 0.9, 70.0, 0.22],
		"puhallin": [[[118.0, 0.10, 0.35], [236.0, 0.05, 0.35]], 0.16, 0.35, 6.0],
		"putki": [[[50.0, 0.5, 5.0], [100.0, 0.35, 6.0], [15600.0, 0.02, 2.0]], 0.12, 9.0, 0.9],
		"piip": [[[880.0, 0.55, 2.5], [2640.0, 0.16, 3.0], [4400.0, 0.07, 3.5]], 0.0, 1.0, 0.20],
		"tervehdys": [[[523.0, 0.30, 4.0], [659.0, 0.26, 3.6], [784.0, 0.26, 3.2]], 0.0, 1.0, 0.9],
		"levy": [[[1350.0, 0.12, 150.0]], 0.6, 210.0, 0.035],
		"askel": [[[210.0, 0.4, 42.0], [420.0, 0.3, 50.0], [960.0, 0.12, 60.0]], 0.4, 60.0, 0.11],
		"muovi": [[[1250.0, 0.14, 70.0]], 0.5, 80.0, 0.08],
		"liuku": [[[620.0, 0.03, 18.0]], 0.55, 13.0, 0.26],
		"klonk": [[[185.0, 0.55, 26.0], [520.0, 0.32, 40.0], [1480.0, 0.2, 60.0]], 0.9, 60.0, 0.26],
		"tomps": [[[240.0, 0.4, 45.0], [900.0, 0.2, 70.0]], 0.7, 90.0, 0.13],
		"paperi": [[[900.0, 0.02, 12.0]], 0.75, 9.0, 0.35],
	}


# --- Käyttöliittymä --------------------------------------------------------------------------------------------------------------------------------------

func _peli_kesken() -> bool:
	return _vaihe != "todistus"


func _ohjeteksti() -> String:
	var e := Settings.cap("interact")
	var f := "   %s lopeta" % Lopetus.cap()
	match _vaihe:
		"virta":
			return "%s paina virtakytkin" % e + f
		"tyo":
			return "[Hiiri] tai %s %s liikuttaa   %s napsauttaa" % [Settings.pair("left", "right"), Settings.pair("forward", "back"), e] + f
		"kirjoitus":
			return "%s kirjoittaa seuraavan kirjaimen" % e + f if Touch.active or Syote.ohjain else "[A–Ö] kirjoittaa   [Enter] valmis   [%s] tauko ja lopetus" % Settings.action_key("pause")
		"levyke":
			return "%s käännä levykettä   %s työnnä asemaan" % [Settings.pair("left", "right"), e] + f if _lv == "kaanna" else ""
		"todistus":
			return "%s jatka" % e if _vt > 1.6 else ""
	return ""


func _tilanne() -> String:
	if _vaihe in ["alku", "todistus"]:
		return ""
	if _vaihe == "kaynnistys":
		return "Kone käynnistyy"
	var t: String = TEHTAVAT[mini(_tehtava, TEHTAVAT.size() - 1)]
	if _tehtava == LEVYKE:
		t = "Levyke asemaan: etiketti ylöspäin, metalli edellä" if _lv != "asemassa" else "Napsauta Yritä uudelleen"
	elif _tehtava == DOS and _r.tila == "dos":
		t = "Kirjoita DIR ja paina Enter"
	elif _tehtava >= TEHTAVAT.size():
		t = "Valmis"
	return "%d/%d  %s" % [mini(_tehtava + 1, TEHTAVAT.size()), TEHTAVAT.size(), t]


func _hud_esteet(s: Vector2) -> Array:
	var h: Vector3 = (osat.hiiri as Node3D).position
	match _rajaus:
		"ruutu":
			return [_alue(_ruudun_kulmat()), _alue([h + Vector3(-0.05, 0, -0.06), h + Vector3(0.06, 0.05, 0.16)])]
		"nappis":
			return [_alue(_ruudun_kulmat()), _alue([M.NAPPIS + Vector3(-0.22, 0.02, -0.08), M.NAPPIS + Vector3(0.22, 0.02, -0.08), M.NAPPIS + Vector3(-0.22, 0, 0.12), M.NAPPIS + Vector3(0.22, 0, 0.12)])]
		"virta":
			return [_alue([M.TORNI + Vector3(-0.09, 0.03, 0.18), M.TORNI + Vector3(0.09, 0.24, 0.18)]).grow(20.0)]
		"asema":
			var l: Vector3 = _raolla()
			return [_alue([l + Vector3(-0.10, -0.06, 0.18), l + Vector3(0.10, -0.06, 0.18), l + Vector3(-0.09, 0.07, 0), l + Vector3(0.09, 0.07, 0)])]
		"eino":
			return [Rect2(s.x * 0.12, 60, s.x * 0.62, s.y - 120)]
		"todistus":
			return [_alue([_paperi_tf() * Vector3(-0.105, -0.15, 0), _paperi_tf() * Vector3(0.105, 0.15, 0)]), _raijan_kasvot()]
		"alku":
			return [_raijan_kasvot()]
	return []


func _raijan_kasvot() -> Rect2:
	if not isanta.has("solmu") or not is_instance_valid(isanta.solmu):
		return Rect2()
	var c := _ruudulla(to_local(_suu(isanta.solmu)) + Vector3(0, 0.03, 0))
	var r := c.distance_to(_ruudulla(to_local(_suu(isanta.solmu)) + Vector3(0, 0.17, 0)))
	return Rect2(c - Vector2(r, r * 1.2), Vector2(r, r) * 2.0)


static func _ruudun_kulmat() -> Array:
	return [Vector2.ZERO, Vector2(1, 0), Vector2(0, 1), Vector2.ONE].map(func(uv: Vector2) -> Vector3: return M.kuvapiste(uv))


## Pisteiden rajaama alue ruudulla.
func _alue(p: Array) -> Rect2:
	var r := Rect2(_ruudulla(p[0]), Vector2.ZERO)
	for q: Vector3 in p:
		r = r.expand(_ruudulla(q))
	return r
