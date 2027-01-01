extends "res://scripts/kasipeli.gd"
## EU-tukihakemuksen täyttö Kaisuan pirtin pöydän ääressä (#111 idea 2, main.gd _eu_lomake): pelaaja istuu lomakkeen ääressä omin käsin,
## lyijykynä oikeassa kädessä, vasemmalla oma ruutuvihko, jossa ovat mittaukset (eu_mittaus.gd: neliömetrit, piiri ja paalujen piirros).
## Isäntä istuu vastapäätä ja emäntä on hellan edessä (eu_vaki.gd). Peli on pirtin (pirtti.gd) juuren lapsi: origo pöydän pinnassa
## lomakkeen ja vihkon välissä, +X oikealle, +Z istujaan.
##   "alku"      – isäntä antaa lomakkeen; E aloittaa.
##   "taytto"    – joka mitatulle lohkolle rasti kasvin ruutuun (mitä pellolla kasvaa) ja ala hehtaareina kahdella desimaalilla. Kynä
##                 liikkuu hiirellä vapaasti tai liikenäppäimillä ruudusta toiseen, E rastittaa tai kirjoittaa, numeronäppäimet kirjoittavat
##                 suoraan ja Q vaihtaa ehdolla olevaa numeroa. Väärän merkin tilalle kirjoittaminen kumittaa sen ensin.
##   "summa", "anna", "lukee", "varmistus" (E allekirjoitus, vasen = lomake takaisin), "palaa", "kuittaa", "kuori", "loppu".
## Muunnos (1 ha = 10 000 m²) on pelaajan. Isäntä huomaa vain ison pilkkuvirheen, ei väärää kasvia; mittaamatta jäänyttä lohkoa ei
## lomakkeella ole, ja siitä isännällä on vain aavistus. Humalassa (drunk) käsi vapisee. Keksittyä: lomakkeen numero ja sisältö.
## tulos(): {"quit", "ilmoitus": {pelto: {"kasvi", "ha"}}}.

const Paperit := preload("res://scripts/eu_paperit.gd")
const Poyta := preload("res://scripts/eu_poyta.gd")
const Vaki := preload("res://scripts/eu_vaki.gd")

const HUUDOT := {
	"alku": [["isäntä", "Istu siihen. Sinä mittasit, sinä kirjoitat."], ["isäntä", "Lomake tuli Helsingistä ja ohjeet Brysselistä."]],
	"ohje": [["isäntä", "Ruksi siihen, mitä pellolla kasvaa. Sitten hehtaarit."], ["emäntä", "Neliöt on sinun vihkossa. Hehtaareina ne pitää olla."]],
	"vihje": [["emäntä", "Kymmenentuhatta neliötä on hehtaari."], ["emäntä", "Hehtaari on sata metriä kertaa sata metriä."], ["isäntä", "Pilkku siirtyy neljä pykälää. Niin minä sen teen."]],
	"rivi": [["isäntä", "Siistiä käsialaa."], ["isäntä", "No niin. Seuraava."], ["emäntä", "Hyvinhän se menee."]],
	"kumi": [["isäntä", "Kumita kunnolla. Sihteeri katsoo lampun kanssa."], ["emäntä", "Varovasti, ettei mene reikää."], ["isäntä", "Lyijykynä on EU:n paras keksintö."]],
	"juttu": [["isäntä", "Yksi väärä sana, ja tuki jää Brysseliin."], ["isäntä", "Tuo opas on paksumpi kuin raamattu."], ["emäntä", "Ota pullaa välillä."],
		["isäntä", "Ennen riitti, kun sanoi maitoautolle."], ["emäntä", "Kahvi jäähtyy."], ["isäntä", "Naapurissa täytettiin samaa kolme iltaa."]],
	"nayta": [["isäntä", "Näytäs sitä."], ["isäntä", "Anna tänne, minä katson."]],
	"lasit": [["emäntä", "Lasit on otsalla."], ["emäntä", "Isäntä hyvä. Lasit. Otsalla."]],
	"onko": [["isäntä", "Onko tässä kaikki? Minusta niitä peltoja on enemmän."]],
	"hyva": [["isäntä", "Kyllä tästä selvää saa."], ["isäntä", "Hyvältä näyttää. Brysselissä itketään."]],
	"varmistus": [["isäntä", "Nimi alle, niin sitä ei enää korjata."]],
	"takaisin": [["isäntä", "Katso rauhassa. Kahvia on."]],
	"nimi": [["isäntä", "No niin. Nimi alle."]],
	"kuori": [["emäntä", "Minä vien sen kirkonkylälle."], ["emäntä", "Panen postiin, kun haen maitoa."]],
	"loppu": [["isäntä", "Nyt odotetaan. Postia ja sadetta."], ["isäntä", "Päätös tulee kirjeessä, jos tulee."]],
}
const LOMAKE := Vector3(0.075, 0.0012, 0.0)
const VIHKO := Vector3(-0.2235, 0, 0.0)
const SIIRTO := Vector3(0, 0, 0.23)  # pelin origo pirtin kehyksessä pöydän pinnasta
const SILMA := Vector3(0.006, 0.44, 0.20)
const HARTIAT := Vector3(0.01, 0.14, 0.09)  # oma vartalo tästä silmästä; se pysyy paikallaan, kun pää nousee
var OTTEET := {
	"kyna": [0.0040, Vector3(0, 0.032, 0), [0.7, 0.75, 0.25], LOYSA, 2.5, false, 0.0, Vector3(0.9, 0.5, 0.1)],
	"lepo": [0.02, Vector3.ZERO, [0.42, 0.50, 0.30], SUORAT, 0, false, 0.0, Vector3(0.9, 0.5, 0.1)],
	"tyonto": [0.02, Vector3.ZERO, [0.42, 0.50, 0.30], SUORAT, 0, false, 0.0, Vector3(0.9, -0.7, 0.2)],
}
const SIVU := 0.9  # kynä etusormen kyljellä: runko nousee etusormen tyven vierestä eikä lävistä kättä (eu_kuvat --osa=haeote)
var kyna_akseli := Vector3(0.5, 1.0, 0.25)  # kynän kallistus: pää pelaajaan ja oikealle
var kyna_seuraa := 1.6  # käden kääntö kohteen x:n mukaan (rad/m)
var kyna_kierto := 16.0 * TAU / 24.0
## Lepäävä vasen käsi pitää lomakkeen alareunasta: mitat kuten bingo_game.gd lepokasi
var lepokasi := {"korkeus": 0.0354, "nokka": 0.30, "kallistus": 0.0145, "sormet": 0.97, "peukalo": 0.0, "x": -0.100, "z": 0.238, "kaanto": -0.41}

var rivit: Array = []  # [{"fi", "nimi", "m2", "piiri", "pts", "arvot" (kesken jääneestä lomakkeesta, valinnainen)}] (eu_mittaus.gd measured)
var puuttuu: Array = []  # mittaamatta jääneiden lohkojen nimet
var pirtti: Dictionary  # pirtti.gd rakenna()
var isannan_look := {}
var emannan_look := {}
var bot := false  # testi: kiinteä askel ja syöte ohjelmasta
var liike := Vector2.ZERO  # testi: kynän liike (px/s lomakkeella)

var _vaihe := "alku"
var _vt := 0.0
var _arvot: Array = []  # rivi -> [kasvi 0..4, ykköset, kymmenykset, sadasosat]; -1 = tyhjä
var _solu := Vector2i(0, 0)
var _kohta := Vector2.ZERO  # kynän kohta lomakkeella (px)
var _haamut := {}  # solu -> ehdolla oleva numero
var _antaa := false  # kaikki täytetty: E antaa lomakkeen isännälle
var _toisto := {}
var _likaiset: Array = []  # solut, joiden merkki paperilla ei vastaa arvoa
var _paperilla := {}  # solu -> {"arvo", "merkki"}
var _tyo := {}
var _summa: Array = []  # kirjoitettava summa: [[solu, numero], ...]
var _lomake: Control
var _vihko: Control
var _arkki: MeshInstance3D
var _kyna: Node3D
var _kuori: Node3D
var _kumi_u := 0.0  # 0 = kynän kärki paperiin, 1 = kynä käännetty kumipää paperiin
var _kehys := Transform3D()  # kynäkäden kehys: paperiin osuva pää origossa, runko +Y
var _vaki: Node3D
var _nimi := {}
var _kommentit: Array = []
var _kesken := ""  # isännän repliikki, kun rivi on kesken
var _luettu := false
var _palautettu := false
var _loppunut := false
var _juttu_t := 9.0
var _vihje_t := 14.0
var _siemen := 1
var _alku_tf := Transform3D()
var _raapaisu := 0.0


func _init() -> void:
	super()
	_rajaus = "isanta"
	kumarrus = 0.10


func _start() -> void:
	super()
	_omat.siirto = HARTIAT
	_omat.kaanto = 0.0  # vartalo istuu paikallaan, vain pää kääntyy
	_cam.near = 0.05
	for r in rivit:
		_arvot.append((r.get("arvot", [0, -1, -1, -1]) as Array).duplicate())
	_lomake = Paperit.luo(self, "lomake", rivit)
	_valmiit_merkit()
	_vihko = Paperit.luo(self, "vihko", rivit)
	_arkki = MeshInstance3D.new()
	_arkki.name = "Lomake"
	_arkki.mesh = Poyta.arkki(Paperit.MITAT)
	_arkki.material_override = Poyta.paperiaine(_lomake.vp.get_texture(), Paperit.MITAT)
	add_child(_arkki)
	var v := Poyta.vihko(self, _vihko.vp.get_texture())
	v.position = VIHKO
	v.rotation.y = 0.03
	_kyna = Poyta.lyijykyna(self)
	_kuori = Poyta.kuori(self)
	_kuori.position = KUORI_ALKU
	_kuori.rotation.y = 0.06
	Poyta.opas(self, Vector3(-0.56, 0.0, -0.18), 0.16)
	Poyta.kahvit(self, [[Vector3(0.415, 0, -0.135), 40.0], [Vector3(0.52, 0, -0.50), 200.0]], Vector3(0.415, 0, -0.32), Vector3(-0.29, 0, -0.262))
	_vaki = Vaki.new()
	_vaki.pinta_y = pirtti.pinta_y
	_vaki.taka = pirtti.taka
	(pirtti.root as Node3D).add_child(_vaki)
	_vaki.kuori = _kuori
	_vaki.siirto = position
	_vaki.aseta(isannan_look, emannan_look)
	isanta = {"nimi": "Isäntä", "solmu": _vaki.isanta}
	_valitse(Vector2i(0, 0))
	_asettele(0.0)
	_huuda("alku", 1.0, true, true)


## Kesken jäänyt lomake: edellisellä kerralla kirjoitetut merkit ovat paperilla.
func _valmiit_merkit() -> void:
	for i in rivit.size():
		for y in 7:
			var s := Vector2i(i, y)
			var v := _haluttu(s)
			if v < 0:
				continue
			_siemen += 1
			var m := Paperit.merkki("x" if y < 4 else v, Paperit.ruutu(i, y), _siemen, 0.0)
			m.osuus = 1.0
			_lomake.lisaa(m)
			_paperilla[s] = {"arvo": v, "merkki": m}


func _exit_tree() -> void:
	if is_instance_valid(_vaki):
		_vaki.queue_free()
	super()


func tulos() -> Dictionary:
	return {"quit": not _loppunut, "ilmoitus": ilmoitus() if _loppunut else {}, "arvot": _arvot}


func ha(i: int) -> float:
	var v: Array = _arvot[i]
	return maxi(0, v[1]) + maxi(0, v[2]) * 0.1 + maxi(0, v[3]) * 0.01


func ilmoitus() -> Dictionary:
	var o := {}
	for i in rivit.size():
		o[int(rivit[i].fi)] = {"kasvi": "" if int(_arvot[i][0]) == 0 else Paperit.KASVIT[int(_arvot[i][0]) - 1], "ha": snappedf(ha(i), 0.01)}
	return o


# --- Testin rajapinta ---------------------------------------------------------------------------------------------------------

func phase() -> String:
	return _vaihe


func story() -> String:
	return _huutelu.teksti if _huutelu.nakyy() else ""


func press() -> void:
	_action()


func kiireinen() -> bool:
	return not _tyo.is_empty() or not _likaiset.is_empty()


## Rivi valmiiksi: kasvin nimi ja hehtaarit (kynä kirjoittaa ne jonosta).
func set_row(i: int, kasvi: String, hehtaarit: float) -> void:
	var s := roundi(hehtaarit * 100.0)
	aseta(Vector2i(i, Paperit.KASVIT.find(kasvi)), 1)
	aseta(Vector2i(i, 4), s / 100 % 10)
	aseta(Vector2i(i, 5), s / 10 % 10)
	aseta(Vector2i(i, 6), s % 10)


# --- Kulku ------------------------------------------------------------------------------------------------------------------------

func _uusi(v: String) -> void:
	_vaihe = v
	_vt = 0.0
	_alku_tf = _arkki.transform


func _process(delta: float) -> void:
	if not _done and not bot and Input.is_action_just_pressed("jump"):
		_anna()
	super(1.0 / 60.0 if bot else delta)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and _vaihe == "taytto" and not get_tree().paused:
		var k: int = event.keycode if event.keycode != KEY_NONE else event.physical_keycode
		var d := -1
		if k >= KEY_0 and k <= KEY_9:
			d = k - KEY_0
		elif k >= KEY_KP_0 and k <= KEY_KP_9:
			d = k - KEY_KP_0
		if d >= 0:
			numero(d)
			get_viewport().set_input_as_handled()
			return
		if k in [KEY_BACKSPACE, KEY_DELETE]:
			aseta(_solu, -1)
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_vaihda_haamu(-1)
		return
	super(event)


func _action() -> void:
	match _vaihe:
		"alku":
			if _vt > 0.4:
				_uusi("taytto")
				_huuda("ohje", 1.0, true)
		"taytto":
			if _antaa:
				_anna()
			elif _solu.y < 4:
				aseta(_solu, 1)
				_eteenpain()
			else:
				numero(_haamu(_solu))
		"lukee":
			if _vt > 1.0 and _luettu:
				_vt = maxf(_vt, _lukuaika())
		"varmistus":
			if _vt > 0.4:
				_uusi("kuittaa")
				_huuda("nimi", 1.0, true, true)
		"loppu":
			if _vt > 0.6:
				_quit()


func _alt_action() -> void:
	_vaihda_haamu(1)


func _vaihda_haamu(d: int) -> void:
	if _vaihe == "taytto" and not _antaa and _solu.y >= 4:
		_haamut[_solu] = posmod(_haamu(_solu) + d, 10)
		_soi("napsu", -13.0, 1.0 + 0.03 * _haamut[_solu])


func _haamu(s: Vector2i) -> int:
	return _haamut.get(s, maxi(0, _arvot[s.x][s.y - 3]))


func _peli(delta: float) -> void:
	_vt += delta
	_tyoskentele(delta)
	match _vaihe:
		"taytto":
			_tayta(delta)
		"summa":
			if _summa.is_empty() and _tyo.is_empty() and _vt > 0.3:
				_uusi("anna")
				_huuda("nayta", 1.0, true, true)
		"anna":
			if _vt - delta <= ANTO[0] and _vt > ANTO[0]:
				_soi("paperi", -5.0)
			if _vt > ANTO[1] - 0.36 and _vaki.tila == "odottaa":
				_vaki.tila = "lukee"
			if _vt >= ANTO[1]:
				_uusi("lukee")
				_lue()
		"lukee":
			_lukee(delta)
		"palaa":
			if _vt > 0.45:
				_vaki.tila = "odottaa"
			if _vt - delta <= 0.45 and _vt > 0.45:
				_soi("paperi", -5.0)
			if _vt > 1.3:
				_antaa = false
				_uusi("taytto")
		"kuittaa":
			_kuittaa(delta)
		"kuori":
			_pane_kuoreen(delta)
		"loppu":
			if _vt > 9.0:
				_quit()


# --- Täyttö ------------------------------------------------------------------------------------------------------------------------

func _tayta(delta: float) -> void:
	_siirra(delta)
	_juttu_t -= delta
	if _juttu_t <= 0.0:
		_juttu_t = randf_range(14.0, 21.0)
		_huuda("juttu", 0.8)
	if not _antaa and _solu.y >= 4 and _arvot[_solu.x][_solu.y - 3] < 0:
		_vihje_t -= delta
		if _vihje_t <= 0.0:
			_vihje_t = 24.0
			_huuda("vihje", 1.0, true)


func _tyhja(s: Vector2i) -> bool:
	return int(_arvot[s.x][0]) == 0 if s.y < 4 else int(_arvot[s.x][s.y - 3]) < 0


func rivi_valmis(i: int) -> bool:
	var v: Array = _arvot[i]
	return int(v[0]) > 0 and int(v[1]) >= 0 and int(v[2]) >= 0 and int(v[3]) >= 0 and ha(i) > 0.0


func valmis() -> bool:
	return range(rivit.size()).all(rivi_valmis)


## Merkki ruutuun: kasvilla v = 1 rasti (toisen kasvin rasti kumitetaan) tai -1 pois, alalla numero 0..9 tai -1.
func aseta(s: Vector2i, v: int) -> void:
	if _vaihe != "taytto" or s.x >= rivit.size():
		return
	var a: Array = _arvot[s.x]
	if s.y < 4:
		var ennen: int = a[0]
		a[0] = s.y + 1 if v > 0 else 0
		if ennen > 0 and ennen != a[0]:
			_merkitse(Vector2i(s.x, ennen - 1))
	else:
		a[s.y - 3] = v
		_haamut.erase(s)
	_merkitse(s)
	_vihje_t = 14.0


func _merkitse(s: Vector2i) -> void:
	if not s in _likaiset:
		_likaiset.append(s)


## Numero näppäimistöltä: kasviruudusta siirrytään rivin ensimmäiseen numeroruutuun.
func numero(d: int) -> void:
	if _vaihe != "taytto" or _antaa:
		return
	if _solu.y < 4:
		_solu.y = 4
	aseta(_solu, d)
	_eteenpain()


## Seuraava ruutu: rastista alaan, numerosta seuraavaan ja rivin lopusta seuraavalle keskeneräiselle riville.
func _eteenpain() -> void:
	var s := _solu
	if s.y < 4:
		_valitse(Vector2i(s.x, 4))
		return
	if s.y < 6:
		_valitse(Vector2i(s.x, s.y + 1))
		return
	if rivi_valmis(s.x):
		_huuda("rivi", 0.55)
	elif int(_arvot[s.x][0]) == 0:  # rasti puuttuu vielä
		_valitse(Vector2i(s.x, 0))
		return
	for i in rivit.size():
		var r := (s.x + 1 + i) % rivit.size()
		if not rivi_valmis(r):
			_valitse(Vector2i(r, 0 if int(_arvot[r][0]) == 0 else 4))
			return
	_antaa = true
	_vapaa_kyna()


func _valitse(s: Vector2i) -> void:
	_solu = s
	_antaa = false
	_kohta = Paperit.ruutu(s.x, s.y).get_center() + Vector2(8, 12)


func _vapaa_kyna() -> void:
	_kohta = Vector2(1560, 960)


func _mouse_moved(rel: Vector2) -> void:
	if _vaihe == "taytto":
		_ohjaa(rel * 0.16 * Paperit.PXM)
	else:
		super(rel)


func _ohjaa(d: Vector2) -> void:
	_kohta = (_kohta + d).clamp(Vector2(520, 330), Vector2(1640, 1060))
	var pohja := Paperit.RIVI_Y + rivit.size() * Paperit.RIVI_H
	if _kohta.y < pohja + 14.0:
		_solu = Paperit.lahin(_kohta, rivit.size())
		_antaa = false
	elif valmis():
		_antaa = true


## Näppäintoisto liikkeelle: ensimmäinen askel heti, sitten viive ja tasainen toisto.
func _askel(toiminto: String, delta: float) -> bool:
	if bot or not Input.is_action_pressed(toiminto):
		_toisto.erase(toiminto)
		return false
	if not _toisto.has(toiminto):
		_toisto[toiminto] = 0.26
		return true
	_toisto[toiminto] -= delta
	if _toisto[toiminto] <= 0.0:
		_toisto[toiminto] = 0.10
		return true
	return false


## Yksi ruutu suuntaan d; viimeisen rivin alta pääsee antamaan valmiin lomakkeen.
func askella(d: Vector2i) -> void:
	if _antaa:
		_valitse(Vector2i(rivit.size() - 1, 6))
		return
	var s := _solu + d
	if s.y < 0:
		s = Vector2i(s.x - 1, 6)
	elif s.y > 6:
		s = Vector2i(s.x + 1, 0)
	if s.x >= rivit.size() and valmis():
		_antaa = true
		_vapaa_kyna()
		return
	_valitse(Vector2i(clampi(s.x, 0, rivit.size() - 1), s.y))


func _siirra(delta: float) -> void:
	if bot and liike != Vector2.ZERO:
		_ohjaa(liike * delta)
	var d := Vector2i(int(_askel("back", delta)) - int(_askel("forward", delta)), int(_askel("right", delta)) - int(_askel("left", delta)))
	if d != Vector2i.ZERO:
		askella(d)


func _anna() -> void:
	if _vaihe == "varmistus":
		_action()
		return
	if _vaihe != "taytto" or kiireinen():
		return
	for i in rivit.size():
		if not rivi_valmis(i):
			_kesken = "%s on kesken: %s puuttuu." % [rivit[i].nimi, "kasvi" if int(_arvot[i][0]) == 0 else "pinta-ala"]
			_huuda("kesken", 1.0, true, true)
			Sfx.palaute("virhe", -8.0)
			_valitse(Vector2i(i, 0 if int(_arvot[i][0]) == 0 else 4))
			return
	# Summa: kynä kirjoittaa sen ennen kuin lomake annetaan
	var s := 0
	for i in rivit.size():
		s += roundi(ha(i) * 100.0)
	_summa = []
	for q: Array in [[3, s / 1000 % 10], [4, s / 100 % 10], [5, s / 10 % 10], [6, s % 10]]:
		if q[0] == 3 and s < 1000:
			q[1] = -1
		var solu := Vector2i(Paperit.RIVEJA, q[0])
		if q[1] != _paperi_arvo(solu):
			_summa.append([solu, q[1]])
	_uusi("summa")


# --- Kynän työ: viivat ja kynän päässä oleva kumi ----------------------------------------------------------------------------------------------------------------

const VAUHTI := 560.0  # kirjoitus (px/s)
const HANKAUS := 0.42


func _paperi_arvo(s: Vector2i) -> int:
	return int(_paperilla[s].arvo) if _paperilla.has(s) else -1


func _haluttu(s: Vector2i) -> int:
	if s.x >= Paperit.RIVEJA:
		for q: Array in _summa:
			if q[0] == s:
				return q[1]
		return _paperi_arvo(s)
	if s.y < 4:
		return 1 if int(_arvot[s.x][0]) == s.y + 1 else -1
	return _arvot[s.x][s.y - 3]


func _seuraava_tyo() -> Dictionary:
	if _vaihe == "summa":
		while not _summa.is_empty() and _paperi_arvo(_summa[0][0]) == int(_summa[0][1]):
			_summa.pop_front()
		if _summa.is_empty():
			return {}
		return {"solu": _summa[0][0], "vaihe": "kumi" if _paperilla.has(_summa[0][0]) else "kyna", "t": 0.0}
	while not _likaiset.is_empty() and _paperi_arvo(_likaiset[0]) == _haluttu(_likaiset[0]):
		_likaiset.pop_front()
	if _likaiset.is_empty():
		return {}
	return {"solu": _likaiset[0], "vaihe": "kumi" if _paperilla.has(_likaiset[0]) else "kyna", "t": 0.0}


func _tyoskentele(delta: float) -> void:
	var kumittaa: bool = not _tyo.is_empty() and _tyo.vaihe == "kumi"
	_kumi_u = move_toward(_kumi_u, 1.0 if kumittaa else 0.0, delta / 0.26)
	if _tyo.is_empty():
		_tyo = _seuraava_tyo()
		if _tyo.is_empty():
			return
		if _tyo.vaihe == "kumi":
			_huuda("kumi", 0.35)
	_tyo.t += delta
	var s: Vector2i = _tyo.solu
	var r := Paperit.ruutu(s.x, s.y)
	if _tyo.vaihe == "kumi":
		if _kumi_u < 1.0:
			_tyo.t = 0.0
			return
		var u := clampf((float(_tyo.t) - 0.20) / HANKAUS, 0.0, 1.0)
		if u > 0.0:
			_paperilla[s].merkki.haive = 1.0 - u
			_lomake.paivita()
			_raapaisu -= delta
			if _raapaisu <= 0.0:
				_raapaisu = 0.075
				_soi("kumi", -6.0, randf_range(0.9, 1.12))
		if u >= 1.0:
			_siemen += 1
			_lomake.kumita_loppuun([_paperilla[s].merkki], r, _siemen)
			_paperilla.erase(s)
			_tyo = _seuraava_tyo()
			if not _tyo.is_empty() and _tyo.vaihe == "kumi":
				_tyo.t = 0.06  # kynä on jo kumipää alaspäin
		return
	# Kynä: kärki takaisin alaspäin, siirto alkuun, viivat ja nosto niiden välissä
	if _kumi_u > 0.0:
		_tyo.t = 0.0
		return
	if not _tyo.has("m"):
		var v := _haluttu(s)
		if v < 0:
			_tyo = {}
			return
		_siemen += 1
		_tyo.arvo = v
		_tyo.mista = _kynan_kohta()  # ennen merkkiä: merkin kanssa kohta lasketaan viivalta
		_tyo.m = Paperit.merkki("x" if s.y < 4 and s.x < Paperit.RIVEJA else v, r, _siemen, drunk * 1.8)
		_tyo.matka = (_tyo.mista as Vector2).distance_to(Paperit.kohta(_tyo.m, 0.0))
		_tyo.kesto = clampf(float(_tyo.matka) / 2600.0, 0.05, 0.22)
		_lomake.lisaa(_tyo.m)
	if _tyo.t < _tyo.kesto:
		return
	var ennen: float = _tyo.m.osuus
	_tyo.m.osuus = minf(1.0, ennen + delta * VAUHTI / float(_tyo.m.pituus))
	_lomake.paivita()
	if ennen <= 0.0:
		_soi("kyna", -4.0, randf_range(0.92, 1.1))
	if _tyo.m.osuus >= 1.0:
		_paperilla[s] = {"arvo": _tyo.arvo, "merkki": _tyo.m}
		_tyo = {}


## Kynän kärki lomakkeella (px): työssä viivalla, muuten osoittimen kohdalla.
func _kynan_kohta() -> Vector2:
	if not _tyo.is_empty() and _tyo.has("m"):
		if _tyo.t < _tyo.kesto:
			return (_tyo.mista as Vector2).lerp(Paperit.kohta(_tyo.m, 0.0), smoothstep(0.0, 1.0, float(_tyo.t) / float(_tyo.kesto)))
		return Paperit.kohta(_tyo.m, _tyo.m.osuus)
	var p := _kohta
	if _vaihe == "summa":
		p = Paperit.ruutu(Paperit.RIVEJA, 6).get_center()
	return p + Vector2(sin(_t * 2.3) + 0.5 * sin(_t * 5.1 + 1.0), 0.8 * sin(_t * 1.9 + 2.0) + 0.4 * sin(_t * 4.3)) * 34.0 * drunk


# --- Isäntä lukee, kuittaa ja panee kuoreen ----------------------------------------------------------------------------------------------

const ANTO := [0.42, 1.25]  # käsi lomakkeella, lomake isännällä
const KUORI_ALKU := Vector3(-0.37, 0.0, -0.52)
const KATTEELLA := Vector3(0.16, 0.0014, -0.65)  # lomake pöydän reunan yli isännän puolella
const POYDALLA := Vector3(0.16, 0.0014, -0.47)
const LUKU := [Vector3(0.13, 0.275, -0.575), 0.90]  # paikka ja kallistus kasvoihin
const NIMIAIKA := [1.25, 2.95]


func _lukuaika() -> float:
	return (1.6 if _palautettu else 4.4) + 2.7 * _kommentit.size()


func _lue() -> void:
	_kommentit = []
	for i in rivit.size():
		var suhde: float = ha(i) / maxf(0.01, float(rivit[i].m2) / 10000.0)
		if suhde > 2.5 or suhde < 0.4:
			_kommentit.append(["epaily", i, suhde > 1.0])
			break
	if not puuttuu.is_empty() and not _palautettu:
		_kommentit.append(["onko"])
	_luettu = _palautettu


func _lukee(delta: float) -> void:
	var hetki := func(t: float) -> bool: return _vt >= t and _vt - delta < t
	if not _palautettu:
		if hetki.call(1.9):
			_huuda("lasit", 1.0, true)
		_vaki.lasit_u = clampf((_vt - 3.3) / 0.22, 0.0, 1.0)
		if hetki.call(3.52):
			_soi("napsu", -9.0, 0.8)
			_luettu = true
	var alku := 1.2 if _palautettu else 4.0
	for i in _kommentit.size():
		if hetki.call(alku + i * 2.7):
			_huuda(_kommentit[i][0], 1.0, true, true)
	if _kommentit.is_empty() and hetki.call(alku - 0.1):
		_huuda("hyva", 1.0, true, true)
	if _vt > _lukuaika() + (0.6 if _kommentit.is_empty() else 0.0):
		_palautettu = true
		_uusi("varmistus")
		_huuda("varmistus", 1.0, true, true)


## Lomake takaisin pelaajalle.
func peru() -> void:
	if _vaihe == "varmistus" and _vt > 0.3:
		_huuda("takaisin", 1.0, true, true)
		_uusi("palaa")


func _kuittaa(delta: float) -> void:
	if _vt > 0.5 and _vaki.tila == "lukee":
		_vaki.tila = "kirjoittaa"
		_soi("paperi", -11.0, 1.2)
	if _nimi.is_empty() and _vt > NIMIAIKA[0]:
		_nimi = Paperit.merkki("nimi", Paperit.NIMI, 3)
		_nimi.muste = true
		_nimi.vari = Paperit.SININEN
		_nimi.lev = 4.4
		_lomake.lisaa(_nimi)
		_soi("napsu", -5.0, 1.5)
	if not _nimi.is_empty() and _nimi.osuus < 1.0:
		_nimi.osuus = clampf((_vt - NIMIAIKA[0]) / (NIMIAIKA[1] - NIMIAIKA[0]), 0.0, 1.0)
		_lomake.paivita()
		_raapaisu -= delta
		if _raapaisu <= 0.0:
			_raapaisu = 0.16
			_soi("kyna", -8.0, randf_range(1.15, 1.4))
	if _vt > NIMIAIKA[1] + 0.35:
		_uusi("kuori")


const KUORIAIKA := [0.45, 1.25, 1.60]  # käsi kuorella, lomake sisällä, läppä kiinni


func _pane_kuoreen(delta: float) -> void:
	if _vaki.tila == "kirjoittaa":
		_vaki.tila = "kuoreen"
	if _vt - delta <= KUORIAIKA[0] and _vt > KUORIAIKA[0]:
		_soi("paperi", -4.0, 0.85)
	if _vt > KUORIAIKA[2]:
		_vaki.tila = "valmis"
		_loppunut = true
		Sfx.palaute("onnistuminen", -8.0)
		_sano("Hakemus on kuoressa: %d %s." % [rivit.size(), "lohko" if rivit.size() == 1 else "lohkoa"], 9.0)
		_huuda("kuori", 1.0, true)
		_uusi("loppu")


# --- Näkymä ----------------------------------------------------------------------------------------------------------------------------------

const TAKAPERIN := Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1))


## Lomake isännän kädessä: alareuna häneen päin, kallellaan kasvoihin. Ilman laseja hän hakee etäisyyttä.
func _lukuasento() -> Transform3D:
	var haku := 0.0
	if not _palautettu and _vaihe == "lukee":
		haku = (0.026 + 0.028 * sin((_vt - 0.6) * 2.6)) * smoothstep(0.6, 0.9, _vt) * (1.0 - smoothstep(3.1, 3.5, _vt))
	var alas := 0.0
	if _vaihe != "lukee":
		alas = smoothstep(0.0, 0.5, _vt)
	return Transform3D(TAKAPERIN * Basis(Vector3.RIGHT, float(LUKU[1]) - 0.30 * alas), (LUKU[0] as Vector3) + Vector3(0, -0.055 * alas - 0.2 * haku, haku + 0.02 * alas))


func _lomakkeen_tf() -> Transform3D:
	var tassa := Transform3D(Basis(), LOMAKE)
	var hanella := Transform3D(TAKAPERIN, KATTEELLA)
	var allek := Transform3D(TAKAPERIN * Basis(Vector3.UP, 0.10), POYDALLA)
	match _vaihe:
		"anna":
			var u := 1.0 - pow(1.0 - clampf((_vt - ANTO[0]) / (ANTO[1] - ANTO[0]), 0.0, 1.0), 2.2)
			var v := smoothstep(0.12, 1.0, u)
			return Transform3D(Basis(Vector3.UP, PI * v), tassa.origin.lerp(hanella.origin, u))
		"lukee", "varmistus":
			return _vali(_alku_tf, _lukuasento(), smoothstep(0.0, 0.6, _vt)) if _vaihe == "lukee" else _lukuasento()
		"palaa":
			if _vt < 0.45:
				return _vali(_alku_tf, hanella, smoothstep(0.0, 0.45, _vt))
			var u := 1.0 - pow(1.0 - clampf((_vt - 0.45) / 0.8, 0.0, 1.0), 2.2)
			return Transform3D(Basis(Vector3.UP, PI * (1.0 - smoothstep(0.12, 1.0, u))), hanella.origin.lerp(tassa.origin, u))
		"kuittaa":
			if _vt < 0.5:
				return _vali(_alku_tf, hanella, smoothstep(0.0, 0.5, _vt))
			return _vali(hanella, allek, smoothstep(0.85, 1.12, _vt))
		"kuori", "loppu":
			return allek
	return tassa


func _asettele(_delta: float) -> void:
	_arkki.transform = _lomakkeen_tf()
	var ilmassa := clampf(_arkki.position.y / 0.12, 0.0, 1.0)
	(_arkki.material_override as ShaderMaterial).set_shader_parameter("notko", 0.012 * ilmassa)
	_arkki.visible = not (_vaihe == "loppu")
	var k := KUORI_ALKU
	var kr := 0.06
	if _vaihe in ["kuori", "loppu"]:
		var u := smoothstep(KUORIAIKA[0], KUORIAIKA[1], _vt) if _vaihe == "kuori" else 1.0
		k = KUORI_ALKU.lerp(POYDALLA + Vector3(0.004, -0.0010, 0), u)
		kr = lerpf(0.06, 0.10, u)
		(_kuori.get_meta("lappa") as Node3D).rotation.z = PI * 0.985 * (smoothstep(KUORIAIKA[1], KUORIAIKA[2], _vt) if _vaihe == "kuori" else 1.0)
	_kuori.position = k
	_kuori.rotation.y = kr
	# Väki: lomake ja allekirjoituksen kärki pirtin kehyksessä
	_vaki.arkki = transform * _arkki.transform
	_vaki.odotus = transform * Transform3D(TAKAPERIN, KATTEELLA)
	if not _nimi.is_empty() and _vaihe == "kuittaa":
		var p := Paperit.metreina(Paperit.kohta(_nimi, _nimi.osuus))
		p.y = 0.0006 + 0.018 * smoothstep(NIMIAIKA[1], NIMIAIKA[1] + 0.25, _vt)
		_vaki.karki = _vaki.arkki * p
	else:
		_vaki.karki = _vaki.arkki * (Paperit.metreina(Paperit.NIMI.position + Vector2(20, 20)) + Vector3(0, 0.014, 0))
	_vaki.pelaaja = transform * eye
	_vaki.katse_i = transform * (LOMAKE + Paperit.metreina(_kynan_kohta())) if _vaihe in ["taytto", "summa"] and fposmod(_t, 7.0) > 2.2 else Vector3.INF
	if _vaihe == "varmistus":
		_vaki.katse_i = _vaki.pelaaja
	_vaki.nojaus = {"taytto": 0.20, "summa": 0.20, "anna": 0.24, "palaa": 0.20, "kuittaa": 0.30 if _vt > 0.5 else 0.12, "kuori": 0.26}.get(_vaihe, 0.10)
	_vaki.katse_e = _vaki.pelaaja if _vaihe in ["alku", "loppu"] else (transform * _arkki.position + Vector3(0, 0.12, 0))
	_vaki.puhuu = ("isanta" if _isanta_puhuu else "emanta") if _huutelu.nakyy() else ""


func _nayta(delta: float) -> void:
	if _vaihe == "varmistus" and not bot and Input.is_action_just_pressed("left"):
		peru()
	_asettele(delta)
	var akt := Rect2()
	var h := -1
	if _vaihe == "taytto" and not _antaa:
		akt = Paperit.ruutu(_solu.x, _solu.y)
		if _solu.y >= 4 and not _solu in _likaiset and _paperi_arvo(_solu) != _haamu(_solu):
			h = _haamu(_solu)
	_lomake.korosta(akt, h)
	_kehys = _kynan_kehys()
	_kyna.transform = _kehys * _kaannos(_kumi_u)
	_omat.siirto = _omat.katse().inverse() * (SILMA + HARTIAT - eye)


func _rajaukset() -> Dictionary:
	return {
		"lomake": [SILMA, Vector3(0.006, 0, -0.004), 33.5],
		"isanta": [Vector3(0.0, 0.50, 0.40), Vector3(0.22, 0.31, -0.88), 45.0],
		"lukee": [Vector3(0.02, 0.52, 0.34), Vector3(0.20, 0.33, -0.88), 40.0],
		"nimi": [Vector3(0.06, 0.52, 0.14), Vector3(0.12, 0.075, -0.62), 43.0],
	}


func _kuvakulma() -> Array:
	var n: String = {"taytto": "lomake", "summa": "lomake", "anna": "isanta", "lukee": "lukee", "varmistus": "lukee", "kuittaa": "nimi", "kuori": "nimi"}.get(_vaihe, "isanta")
	if _vaihe == "anna" and _vt < ANTO[0] + 0.15:
		n = "lomake"
	elif _vaihe == "palaa" and _vt > 0.75:
		n = "lomake"
	_rajaus = n
	var r: Array = _rajaukset()[n]
	if n == "lomake" and _vaihe == "taytto" and not _antaa:  # pää kumartuu hieman ruudun ylle
		var c := LOMAKE + Paperit.metreina(Paperit.ruutu(_solu.x, _solu.y).get_center())
		r = [(r[0] as Vector3) + Vector3(c.x * 0.05, -0.006, c.z * 0.10), (r[1] as Vector3) + Vector3(c.x * 0.05, 0, c.z * 0.10), r[2]]
	return r


# --- Kädet ------------------------------------------------------------------------------------------------------------------------------------------

func _huudot() -> Dictionary:
	var h := HUUDOT.duplicate()
	h["kesken"] = [["isäntä", _kesken]]
	for q: Array in _kommentit:
		if q[0] == "epaily":
			var luku := ("%.2f" % ha(q[1])).replace(".", ",")
			h["epaily"] = [["isäntä", "%s %s hehtaaria? Ei se noin %s ole." % [rivit[q[1]].nimi, luku, "iso" if q[2] else "pieni"]]]
	return h


func _huuda(laji: String, tod := 1.0, tarkea := false, vain_isanta := false) -> void:
	if not _huudot().has(laji):
		return
	huutelijat = [{"nimi": "Emäntä", "paikka": _suu(_vaki.emanta), "mista": ""}]
	super(laji, tod, tarkea, vain_isanta)


func _otetaulu() -> Dictionary:
	return OTTEET


func _lepo_ote() -> String:
	return "lepo"


## "lepo": kämmen alaspäin, käden luu kehyksen origossa. Kynä pinsettiotteella.
func tee_ote(malli: String, kierto := NAN, kaanto := -1, kallistus := NAN, kyynar := Vector3.ZERO, lr := "_r") -> Dictionary:
	if not malli in ["lepo", "tyonto"]:
		var e: Array = OTTEET[malli]
		var p := Ote.pinch_fit(_omat.hahmo, lr, e[0], {"etu": e[2], "muut": e[3], "kallistus": e[6] if is_nan(kallistus) else kallistus, "sivu": SIVU})
		var k := (float(e[4]) if is_nan(kierto) else kierto) * TAU / 24.0
		var f := Basis(Vector3.BACK, PI) if (bool(e[5]) if kaanto < 0 else kaanto == 1) else Basis()
		return {"rots": Ote.osittain(_omat.hahmo, p.rots, 1.0, 0.85), "kyynar": e[7] if kyynar == Vector3.ZERO else kyynar, "pinsetti": p.rots,  # peukalo nivelrajoihin
			"kasi": Transform3D(Basis(Vector3.RIGHT, k) * f, e[1]) * Transform3D(p.obj_basis, p.center).affine_inverse()}
	var o: Array = OTTEET[malli]
	var g := Ote.pinch(_omat.hahmo, lr, o[0], {"etu": o[2], "muut": o[3]})
	var y := -(g.n as Vector3)
	var z := -(g.f as Vector3)
	return {"rots": Ote.osittain(_omat.hahmo, g.rots, lepokasi.sormet, lepokasi.peukalo), "kyynar": o[7] if kyynar == Vector3.ZERO else kyynar, "pinsetti": g.rots,
		"kasi": Transform3D(Basis(y.cross(z).normalized(), y, z).transposed(), Vector3.ZERO)}


var _kyna_p := Vector3.INF


## Kynäkäden kehys: kärki tai kumi paperissa kirjoittaessa ja hangatessa, muuten hieman koholla. Origo paperiin osuvassa päässä, +Y runkoa pitkin.
func _kynan_kehys() -> Transform3D:
	var p := LOMAKE + Paperit.metreina(_kynan_kohta())
	var ylos := 0.009
	var paperissa := false
	if not _vaihe in ["taytto", "summa"]:
		p = Vector3(0.272, 0, 0.085)
		ylos = 0.012
	elif not _tyo.is_empty() and _tyo.vaihe == "kumi":
		var s: Vector2i = _tyo.solu
		p = LOMAKE + Paperit.metreina(Paperit.ruutu(s.x, s.y).get_center() + _hankaus())
		paperissa = _tyo.t >= 0.20
		ylos = 0.012 * (1.0 - smoothstep(0.06, 0.20, float(_tyo.t)))
	elif not _tyo.is_empty() and _tyo.has("m"):
		paperissa = _tyo.t >= _tyo.kesto
		ylos = 0.0 if paperissa else 0.009 * (1.0 - smoothstep(0.55, 1.0, float(_tyo.t) / float(_tyo.kesto)))
	ylos += 0.045 * sin(PI * _kumi_u)  # kynä mahtuu kääntymään sormissa
	p.y = LOMAKE.y + ylos
	if _kyna_p == Vector3.INF:
		_kyna_p = p
	_kyna_p = p if paperissa else _kyna_p.lerp(p, 0.40 if bot else 1.0 - exp(-30.0 * get_process_delta_time()))
	return kynakehys(_kyna_p)


func kynakehys(p: Vector3) -> Transform3D:
	var y := kyna_akseli.normalized()
	var x := y.cross(Vector3(0, 0, 1)).normalized()
	return Transform3D(Basis(Vector3.UP, -(p.x - 0.03) * kyna_seuraa) * Basis(y, kyna_kierto) * Basis(x, y, x.cross(y)), p)


## Kynä kynäkäden kehyksessä: u = 0 kärki alas, 1 kumipää alas. Välillä kynä pyörähtää sormenpäiden välissä otekohdan ympäri.
func _kaannos(u: float) -> Transform3D:
	var ote: float = (OTTEET.kyna[1] as Vector3).y
	var s := smoothstep(0.0, 1.0, u)
	return Transform3D(Basis(Vector3.BACK, PI * s), Vector3(0, ote, 0)) * Transform3D(Basis(), Vector3(0, -lerpf(ote, Poyta.KYNA_L - ote, s), 0))


## Kumin liike ruudun keskeltä (px).
func _hankaus() -> Vector2:
	var u := float(_tyo.t) - 0.20
	return Vector2(sin(maxf(u, 0.0) * TAU * 6.0) * 34.0, lerpf(-20.0, 20.0, clampf(u / HANKAUS, 0.0, 1.0)))


func _kaden_kohde() -> Array:
	return ["kyna", "kyna", _kehys, 0.3]


func lepokehys(p: Vector3, kaanto: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, kaanto) * Basis(Vector3.RIGHT, lepokasi.nokka) * Basis(Vector3.BACK, lepokasi.kallistus), p + Vector3(0, lepokasi.korkeus, 0))


## Käsi työntää lomakkeen matkaan (u 0..1): kyynärvarsi nousee pöydän reunan yli.
var tyonto := {"nokka": 0.15, "korkeus": 0.055, "kaanto": -0.30, "x": 0.0}


func tyontokehys(u: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, tyonto.kaanto) * Basis(Vector3.RIGHT, tyonto.nokka) * Basis(Vector3.BACK, lepokasi.kallistus), Vector3(tyonto.x, tyonto.korkeus, 0.110 - 0.13 * u))


func _vasemman_kohde() -> Array:
	if _vaihe == "anna" and _vt < ANTO[0] + 0.30:  # työntää lomakkeen matkaan
		var u := smoothstep(0.0, 0.30, _vt - ANTO[0])
		return ["tyonto", "tyonto", tyontokehys(u), ANTO[0] - 0.06]
	return ["lepo", "lepo", lepokehys(Vector3(lepokasi.x, 0.0, lepokasi.z), lepokasi.kaanto), 0.4]


## Käsi tulee pöydän reunan yli kameran vierestä, ei pöydän läpi.
func _piilokasi(lr := "_r") -> Transform3D:
	if lr == "_l":
		return lepokehys(Vector3(-0.30, 0.09, 0.32), -0.3)
	return Transform3D(_omat.katse() * Basis.from_euler(Vector3(-PI / 2.0, 0, 0)), Vector3(eye.x + 0.32, 0.10, 0.50))


# --- Käyttöliittymä ja äänet -----------------------------------------------------------------------------------------------------------------------------

func _tilanne() -> String:
	if _vaihe != "taytto":
		return ""
	var n := range(rivit.size()).filter(rivi_valmis).size()
	return "EU-tukihakemus: %d/%d lohkoa valmiina" % [n, rivit.size()]


func _peli_kesken() -> bool:
	return _vaihe != "loppu"


func _ohjeteksti() -> String:
	var pois := "%s keskeytä" % Lopetus.cap()
	match _vaihe:
		"alku":
			return "%s aloita   %s" % [Settings.cap("interact"), pois]
		"taytto":
			if _antaa:
				return "%s anna isännälle   %s takaisin riveille   %s" % [Settings.cap("interact"), Settings.pair("forward", "back"), pois]
			var liiku := "[Hiiri] tai %s %s ruutu" % [Settings.pair("left", "right"), Settings.pair("forward", "back")]
			if _solu.y < 4:
				return "%s   %s rasti   %s anna isännälle   %s" % [liiku, Settings.cap("interact"), Settings.cap("jump"), pois]
			return "%s   [0]–[9] kirjoita   tai %s vaihda ja %s kirjoita   %s anna isännälle   %s" % [liiku, Settings.cap("bell"), Settings.cap("interact"), Settings.cap("jump"), pois]
		"varmistus":
			return "%s allekirjoitus ja kuoreen   %s ota lomake takaisin   %s" % [Settings.cap("interact"), Settings.cap("left"), pois]
		"loppu":
			return "%s takaisin pihalle" % Settings.cap("interact")
	return ""


## Lomake pöydällä: puhekupla ei peitä taulukkoa.
func _hud_esteet(s: Vector2) -> Array:
	if _rajaus == "lomake":
		var p := _ruudulla(LOMAKE + Paperit.metreina(Vector2(0, 190)))
		return [Rect2(p, Vector2.ZERO).expand(_ruudulla(LOMAKE + Paperit.metreina(Vector2(1680, 970)))), Rect2(0, s.y * 0.12, p.x, s.y * 0.70)]
	return [Rect2(s.x * 0.36, s.y * 0.20, s.x * 0.28, s.y * 0.5)]


func _aanitaulu() -> Dictionary:
	return {
		"kyna": [[[2100.0, 0.05, 30.0]], 0.34, 14.0, 0.19],
		"kumi": [[[320.0, 0.20, 45.0], [610.0, 0.12, 60.0]], 0.30, 30.0, 0.09],
		"paperi": [[[180.0, 0.05, 12.0]], 0.42, 6.5, 0.55],
		"napsu": [[[1900.0, 0.35, 160.0], [3100.0, 0.20, 220.0], [760.0, 0.20, 120.0]], 0.15, 300.0, 0.05],
	}
