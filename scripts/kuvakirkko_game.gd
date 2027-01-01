extends "res://scripts/kasipeli.gd"
## Paltaniemen kuvakirkko: maalausten yksityiskohtien etsintä kirkossa ensimmäisestä persoonasta. Peli on kirkkosalin (retki_paltaniemi.gd)
## lapsi: sali vaihtuu leikatusta ehjäksi (sisalta(true)), ja kuusi etsittävää on kirkon omissa maalauksissa holvissa ja oven yllä
## (kuvakirkon_holvi.gd). Vasemmassa kädessä on esite, jossa on etsittävien mustavalkokuvat, oikeassa suntion kiikari.
## Kulku: kävely käytävällä ja penkkien päissä, hiirellä katse, hyppy-näppäin pohjassa kiikari silmille, E merkitsee keskellä näkyvän.
## Suntio (isanta) kertoo löydöistä, tuntee väärätkin eläimet, ja neuvoo kolmessa portaassa: maalaus, kohta maalauksessa ja lopuksi näyttää
## taskulampulla. Vihje tulee itsestään, kun mitään ei löydy hetkeen, tai heti kysymällä (soittokello-näppäin).
## Löydöt säilyvät käyntien välillä (found, item_found). Lopetus: finished; kaikki() kertoo, löytyivätkö kaikki.

signal item_found(id: String)

const Holvi := preload("res://scripts/kuvakirkon_holvi.gd")
const Esite := preload("res://scripts/kuvakirkko_esite.gd")
const Kiikari := preload("res://scripts/kiikari.gd")
const Muoto := preload("res://scripts/muoto.gd")

const SILMA := 1.62
const FOV_KAVELY := 60.0
const FOV_KIIKARI := 14.0
const MUSTA := 0.6  # noston vaihe, jossa kiikari on silmillä ja kuva hetken musta
const KIIKARI_AIKA := 0.45  # s silmille
## Kulkualueet (x, z): käytävä, alttarikaiteen edusta ja ovenpuoleinen poikkikäytävä.
const KULKU := [Rect2(-0.72, -3.75, 1.44, 9.1), Rect2(-6.7, -3.75, 12.6, 1.55), Rect2(-6.9, 2.95, 13.8, 2.4)]
const SUNTION_TILA := 0.75  # m suntion ympärillä
const VIHJE_AIKA := [26.0, 20.0, 18.0]  # s ilman löytöä tai edellisestä vihjeestä
const VALO_AIKA := 9.0

## Etsittävät: maalaus, paikka kuvassa (uv) ja puolikas koko, nimi esitteessä, suntion juttu löydöstä ja vihjeet (maalaus, kohta).
const KOHTEET := {
	"kala": {"kuva": "tuomio", "uv": Vector2(0.873, 0.554), "koko": Vector2(0.038, 0.036), "nimi": "kala",
		"juttu": "Kala taivaanrannassa! Merikin antaa siinä kuolleensa takaisin.",
		"vihje": ["Kala? Katso ovelle päin, Viimeistä tuomiota oven yllä.", "Kala ui oikeassa reunassa, liekkien ja pilvien välissä."]},
	"lohikaarme": {"kuva": "tuomio", "uv": Vector2(0.625, 0.615), "koko": Vector2(0.050, 0.040), "nimi": "lohikäärme",
		"juttu": "Lohikäärme! Sitä lapset etsivät aina pisimpään.",
		"vihje": ["Lohikäärme on siellä, missä on kuuma. Oven yllä, siis.", "Vähän keskeltä oikealle, punaisen savun alla. Siivet pystyssä."]},
	"riikinkukko": {"kuva": "paratiisi", "uv": Vector2(0.365, 0.825), "koko": Vector2(0.115, 0.070), "nimi": "riikinkukko",
		"juttu": "Riikinkukko. Kainuussa niitä ei ole nähty ennen eikä jälkeen.",
		"vihje": ["Riikinkukko on Paratiisissa: vasen puoli, alttarin päässä.", "Ihan alhaalla soikion reunassa, pyrstö pitkin nurmea."]},
	"kaarme": {"kuva": "karkotus", "uv": Vector2(0.712, 0.843), "koko": Vector2(0.080, 0.035), "nimi": "käärme",
		"juttu": "Siinä luikertelee! Käärmekin sai lähteä samalla oven avauksella.",
		"vihje": ["Käärme karkaa karkotuksessa: vasen puoli, oven päässä.", "Alhaalla oikealla, vedenrajassa. Ohut kuin kengännauha."]},
	"kukko": {"kuva": "kukko", "uv": Vector2(0.347, 0.286), "koko": Vector2(0.042, 0.046), "nimi": "kukko",
		"juttu": "Kukko kaapin päällä. Kohta se kiekuu, ja Pietaria hävettää.",
		"vihje": ["Kukko on Pietarin kuvassa: oikea puoli, oven päässä.", "Ylhäällä vasemmalla, tumman kaapin päällä."]},
	"kenka": {"kuva": "pensas", "uv": Vector2(0.626, 0.823), "koko": Vector2(0.046, 0.034), "nimi": "kenkä",
		"juttu": "Kengät pois, pyhä maa! Tuossa minäkin aina vilkaisen jalkoihini.",
		"vihje": ["Kenkä jäi palavan pensaan luo: oikean puolen keskimmäinen.", "Alhaalla, polvistuneen Mooseksen ja paimensauvan välissä."]},
}
## Muut tunnistettavat: suntio kertoo, mikä se on, kun pelaaja merkitsee sen.
const HARHAT := [
	["paratiisi", Vector2(0.255, 0.575), 0.055, "Se on norsu. Maalari ei liene norsua nähnyt, mutta kärsä on kohdallaan."],
	["paratiisi", Vector2(0.69, 0.63), 0.045, "Strutsi se on. Esitteen lintu on koreampi."],
	["paratiisi", Vector2(0.745, 0.545), 0.035, "Kameli, luulen ma. Väärä otus."],
	["paratiisi", Vector2(0.625, 0.745), 0.040, "Koira tai kettu. Siitä on kinattu kirkkokahveilla."],
	["paratiisi", Vector2(0.745, 0.735), 0.040, "Leijona makaa sulassa sovussa. Ei ole listalla."],
	["lankeemus", Vector2(0.505, 0.43), 0.050, "Se on se toinen käärme, puussa. Etsi sitä, joka jo karkaa."],
	["lankeemus", Vector2(0.28, 0.575), 0.050, "Peura. Tai hirvi, jos kysytään metsästysseuralta."],
	["lankeemus", Vector2(0.325, 0.74), 0.045, "Koira se on. Istuu nätisti."],
	["lankeemus", Vector2(0.72, 0.68), 0.045, "Leijona, ja melkein ihmisen naama. Ei ole listalla."],
	["lankeemus", Vector2(0.83, 0.58), 0.055, "Hevonen. Suomenhevosen näköinen, minusta."],
	["karkotus", Vector2(0.27, 0.55), 0.080, "Enkeli ja miekka. Siinä portsari paikallaan."],
	["vedenpaisumus", Vector2(0.645, 0.36), 0.060, "Se kiipesi puuhun vettä karkuun. Ei ole listalla."],
	["pensas", Vector2(0.72, 0.44), 0.090, "Siinä se palaa eikä sammu. Mutta mikä jäi maahan?"],
	["pensas", Vector2(0.76, 0.69), 0.060, "Lammas. Niitä Mooses oli paimentamassa."],
	["kukko", Vector2(0.47, 0.80), 0.070, "Nuotio. Pietari siinä lämmittelee ja kieltää."],
	["tuomio", Vector2(0.50, 0.70), 0.030, "Malja. Sen pitelijästä ei kirkossa puhuta."],
	["tuomio", Vector2(0.64, 0.80), 0.090, "Se on peto Ilmestyskirjasta. Seitsemän päätä, laske vaikka."],
	["tuomio", Vector2(0.13, 0.64), 0.050, "Sarvipää itse. Ei ole esitteessä, onneksi."],
	["tuomio", Vector2(0.33, 0.16), 0.050, "Pasuuna. Kun se soi, on kiikarit laskettava."],
	["luukas", Vector2(0.73, 0.62), 0.110, "Luukkaan härkä. Joka evankelistalla on oma eläimensä."],
	["markus", Vector2(0.27, 0.56), 0.130, "Markuksen leijona. Hyvin syönyt."],
	["johannes", Vector2(0.73, 0.60), 0.130, "Johanneksen kotka. Vähän hanhi, jos minulta kysytään."],
]

const PUHE := {
	"alku": [["isäntä", "Tässä kiikari ja esite. Kuusi yksityiskohtaa, omin silmin."], ["isäntä", "Ota kiikari. Esitteen kuvat löytyvät katosta ja oven yltä."]],
	"jatko": [["isäntä", "Taas etsimässä? Samat rastit, sama kiikari."]],
	"tyhja": [["isäntä", "Lautaa. Hyvää lautaa, mutta lautaa."], ["isäntä", "Siinä ei ole maalattu mitään."]],
	"jo": [["isäntä", "Se on jo ympyröity."]],
	"kaikki": [["isäntä", "Kaikki kuusi! Esite on sinun, kiikari ei."]],
}

var found: Array = []  # löydetyt id:t (main.gd antaa aiemmat)
var sali: Node3D  # retki_paltaniemi.gd
var vihjeita := 0
var huteja := 0
var testi_zoom := -1  # testi: kiikari silmillä (1), alhaalla (0), -1 = oikea näppäin
var testi_kavely := Vector2.ZERO  # testi: kävelysuunta (oikealle, eteen)

var _zoom := 0.0
var _esite: Control
var _arkki: Node3D
var _kiikari: Node3D
var _kiikari_ote := {}
var _hihna: MeshInstance3D
var _rivit := {}
var _hiljaa := 0.0
var _vihje_id := ""
var _vihje_taso := 0
var _lamppu: Node3D
var _keila: SpotLight3D
var _nosto := 0.0  # suntion käsivarsi 0..1
var _valo_t := 0.0
var _askel_n := 0
var _alussa := true
var _isannan_yaw := 0.0
var _isannan_suunta := 0.0  # suntion oma suunta salissa; valoa näyttäessä vartalo kääntyy kohti maalausta


func _start() -> void:
	sali.sisalta(true)
	isanta = {"nimi": "Suntio", "solmu": sali._verger}
	mouse_aims = false
	walk_ring = Vector2(0.0, 100.0)
	eye_height = SILMA
	eye = Vector3(0.0, SILMA, -2.75)
	_rajaus = "sali"
	super()
	_esite = Esite.luo(self, KOHTEET)
	_esite.loydetyt = found.duplicate()
	_arkki = Esite.arkki(_esite.vp.get_texture())
	add_child(_arkki)
	_kiikari = Kiikari.malli()
	add_child(_kiikari)
	_kiikari_ote = _omat.ote("_r", Kiikari.PUTKI_R, Vector3.ZERO, KIIKARI_OTE[0], KIIKARI_OTE[1], 0.0)
	_hihna = Kiikari.hihna()
	add_child(_hihna)
	_isannan_suunta = sali._verger.rotation.y
	var v: Vector3 = sali._verger.position
	_yaw = atan2(v.x - eye.x, v.z - eye.z) - 0.17  # suntio keskelle vasemmalle, esitteen viereen
	_pitch = 0.10
	if kaikki():
		_huuda("jatko", 1.0, true, true)
	_tee_lamppu()


func kaikki() -> bool:
	return found.size() >= KOHTEET.size()


# --- Kasipelin koukut -----------------------------------------------------------------------------------------------------------

const KIIKARI_OTE := [21.0 * TAU / 24.0, Vector3(0.72, -0.64, -0.26)]  # kierto ja kyynärpää (kuvakirkko_kuvat --osa=haevakaa --kasi=_r)
## malli -> [paksuuden puolikas, kohta arkissa, etusormen koukistus, muut sormet, kierto (1/24), kyynärpää] (--osa=haevakaa)
const OTTEET := {
	"esite": [0.0016, Vector3(0.0, -0.084, 0.056), [0.35, 0.40, 0.20], SUORAT, 17, Vector3(0.88, 0.34, 0.32)],
}


## Esite: peukalo etukannella (+X), etusormi takana. Arkin kehys sormenpään kosketuspinnasta: X = etusormesta peukaloon, kierto X:n ympäri.
func tee_ote(malli: String, kierto := NAN, _kaanto := -1, _kallistus := NAN, kyynar := Vector3.ZERO, lr := "_l") -> Dictionary:
	var o: Array = OTTEET[malli]
	var g := Ote.pinch_fit(_omat.hahmo, lr, o[0], {"etu": o[2], "muut": o[3]})
	var x: Vector3 = g.pehmea
	var y := ((g.suunta as Vector3) - x * (g.suunta as Vector3).dot(x)).normalized()
	var k := (float(o[4]) if is_nan(kierto) else kierto) * TAU / 24.0
	var s: float = g.scale
	return {"rots": g.rots, "kyynar": o[5] if kyynar == Vector3.ZERO else kyynar, "pinsetti": g.rots,
		"kasi": Transform3D(Basis(Vector3.RIGHT, k), o[1]) * Transform3D(Basis(x / s, y / s, x.cross(y) / s), g.center).affine_inverse()}


func _rajaukset() -> Dictionary:
	return {"sali": [eye, eye + Vector3(0, 0, 1)]}


func _huudot() -> Dictionary:
	return PUHE.merged(_rivit)


func _otetaulu() -> Dictionary:
	return OTTEET


func _aanitaulu() -> Dictionary:
	return {
		"askel": [[[78, 0.75, 26], [143, 0.35, 38], [231, 0.16, 60]], 0.30, 75, 0.16],
		"narina": [[[312, 0.20, 9], [327, 0.18, 8], [655, 0.08, 14]], 0.05, 20, 0.26],
		"kyna": [[], 0.55, 11, 0.32],
		"kangas": [[], 0.30, 16, 0.24],
		"loyto": [[[523.3, 0.36, 2.6], [784.0, 0.26, 3.0], [1046.5, 0.18, 3.8], [1318.5, 0.10, 4.6]], 0.02, 60, 1.3],
		"huti": [[[196, 0.5, 26], [131, 0.4, 22]], 0.08, 90, 0.18],
		"napsu": [[[2350, 0.30, 260], [3900, 0.18, 380]], 0.5, 420, 0.04],
	}


func _ohjeteksti() -> String:
	if _zoom > 0.5:
		return "%s merkitse löytö   %s kävele   %s kysy suntiolta" % [Settings.cap("interact"), Settings.pair("forward", "back"), Settings.cap("bell")]
	return "%s %s kävele   %s pidä pohjassa: kiikari   %s kysy suntiolta   %s lopeta" % [Settings.pair("forward", "back"), Settings.pair("left", "right"),
		Settings.cap("jump"), Settings.cap("bell"), Lopetus.cap()]


func _tilanne() -> String:
	return "Löydetty %d / %d" % [found.size(), KOHTEET.size()]


func _hud_esteet(s: Vector2) -> Array:
	if _zoom > 0.5:
		var r := Kiikari.aukon_sade(s) * 0.62
		return [Rect2(s.x / 2.0 - r, s.y / 2.0 - r, 2.0 * r, 2.0 * r)]
	return [Rect2(s.x * 0.36, 150, s.x * 0.28, s.y - 330), Rect2(0, s.y * 0.42, s.x * 0.30, s.y * 0.58)]


# --- Liike ja katse ---------------------------------------------------------------------------------------------------------------

func _free_at(p: Vector2) -> bool:
	var v: Vector3 = sali._verger.position
	if p.distance_to(Vector2(v.x, v.z)) < SUNTION_TILA:
		return false
	for r: Rect2 in KULKU:
		if r.has_point(p):
			return true
	return false


func ground_y(_p: Vector2) -> float:
	return 0.0


func _walk(delta: float) -> void:
	walk_speed = lerpf(1.7, 0.7, _zoom)
	var ennen := eye
	if testi_kavely != Vector2.ZERO:
		var eteen := Vector2(sin(_yaw), cos(_yaw))
		var askel := (eteen * testi_kavely.y + Vector2(-eteen.y, eteen.x) * testi_kavely.x) * walk_speed * delta
		if _free_at(Vector2(eye.x, eye.z) + askel):
			eye += Vector3(askel.x, 0, askel.y)
			_bob += delta * 9.0
	super(delta)
	if Vector2(eye.x - ennen.x, eye.z - ennen.z).length() > 0.0005 and int(_bob / PI) != _askel_n:
		_askel_n = int(_bob / PI)
		_soi("askel", -11.0, randf_range(0.92, 1.08))
		if randf() < 0.16:
			_soi("narina", -24.0, randf_range(0.8, 1.15))


func _mouse_moved(rel: Vector2) -> void:
	var k := lerpf(1.0, _cam.fov / FOV_KAVELY, 0.9)
	_yaw = wrapf(_yaw - rel.x * k, -PI, PI)
	_pitch = clampf(_pitch - rel.y * k, -0.62, 1.42)


func _update_camera(delta: float) -> void:
	var ylos := _end_t < 0.0 and (testi_zoom == 1 if testi_zoom >= 0 else (Input.is_action_pressed("jump") or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	var ennen := _zoom
	_zoom = move_toward(_zoom, 1.0 if ylos else 0.0, delta / KIIKARI_AIKA)
	if ennen == 0.0 and _zoom > 0.0:
		_viesti_t = 0.0
	if (ennen == 0.0 and _zoom > 0.0) or (ennen == 1.0 and _zoom < 1.0):
		_soi("kangas", -20.0, 1.0 if _zoom > ennen else 0.85)
	if _end_t >= 0.0:  # lopussa katse kääntyy suntioon
		var a := _aim_to(_suu_pelissa())
		var u := 1.0 - exp(-3.0 * delta)
		_yaw = lerp_angle(_yaw, a.x, u)
		_pitch = lerpf(_pitch, a.y, u)
	var hy := (0.0085 * sin(_t * 1.1) + 0.005 * sin(_t * 2.7 + 1.3) + 0.0025 * sin(_t * 6.1)) * huojunta
	var hp := (0.0065 * sin(_t * 1.6 + 0.4) + 0.004 * sin(_t * 0.7) + 0.002 * sin(_t * 5.3 + 2.0)) * huojunta
	var kanta := Basis(Vector3.UP, PI + _yaw + hy) * Basis(Vector3.RIGHT, _pitch + hp) * Basis(Vector3.BACK, 0.012 * sin(_t * 0.9) * huojunta)
	_cam.transform = Transform3D(kanta, eye + Vector3(0.006 * sin(_t * 0.8), 0.005 * sin(_t * 1.6), 0))
	var z := smoothstep(MUSTA, 1.0, _zoom)
	_cam.fov = lerpf(FOV_KAVELY, FOV_KIIKARI, z)


## Testille: katse suoraan pisteeseen (pelin kehys = sali).
func katso(p: Vector3) -> void:
	var a := _aim_to(p)
	_yaw = a.x
	_pitch = a.y


func _suu_pelissa() -> Vector3:
	return to_local(_suu(sali._verger))


# --- Kädet, esite ja kiikari --------------------------------------------------------------------------------------------------------

## Kädet seuraavat katsetta vain osittain: osuus = kuinka paljon katseen kallistuksesta.
func _runko(osuus: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI + _yaw) * Basis(Vector3.RIGHT, _pitch * osuus), eye)


## Esitteen asento: vasemmassa alakulmassa katseen mukana, ja alas katsottaessa keskellä lähempänä luettavana.
func _esitteen_tf() -> Transform3D:
	var alas := smoothstep(-0.18, -0.50, _pitch)
	var p := Vector3(-0.235, -0.085, -0.40).lerp(Vector3(-0.03, 0.03, -0.33), alas)
	p += Vector3(-0.05, -0.30, 0.10) * smoothstep(0.0, MUSTA, _zoom)
	var kohti := Basis.from_euler(Vector3(-0.30 * (1.0 - alas), 0.38 * (1.0 - alas), 0.05))
	# Esitteen +X (etukansi) katsojaan päin (+Z), esitteen oikea reuna (-Z) katsojan oikealle (+X)
	return _runko(0.82 if _pitch > 0.0 else 1.0) * Transform3D(kohti * Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), p)


var alhaalla_kulma := Vector3(-0.9, 1.0, -0.8)  # kiikarin asento kädessä alhaalla (kuvakirkko_kuvat --osa=haealhaalla)


func _kiikarin_tf(z: float) -> Transform3D:
	var alhaalla := _runko(0.35) * Transform3D(Basis.from_euler(alhaalla_kulma), Vector3(0.16, -0.175, -0.37))
	var silmilla := Transform3D(_cam.transform.basis, _cam.transform.origin) * Transform3D(Basis(), Vector3(0, -0.035, -0.19))
	return _vali(alhaalla, silmilla, smoothstep(0.0, 1.0, z / MUSTA))


func _vasemman_kohde() -> Array:
	return ["esite", "esite", _esitteen_tf(), 0.01]


func _kadet_lisa(dict: Dictionary, _delta: float) -> void:
	kumarrus = lerpf(0.08, -0.35, clampf(_pitch / 1.0, 0.0, 1.0))  # kattoon katsoessa selkä taipuu taakse
	_omat.siirto = Vector3(0, 0, 0.08 * smoothstep(-0.15, -0.55, _pitch))  # alas katsoessa oma rinta pois katseen edestä
	_arkki.transform = _esitteen_tf()
	_arkki.visible = _zoom < MUSTA
	_kiikari.visible = _zoom < MUSTA
	_hihna.visible = _kiikari.visible
	if _kiikari.visible:
		dict["_r"] = [_kiikari_ote, _kiikarin_tf(_zoom) * Kiikari.PUTKI]


func _kadet_valmis() -> void:
	_omat.hahmo.visible = _zoom < MUSTA
	if _kiikari.visible:  # kiikari todelliseen käteen, ja hihna siitä niskaan
		_kiikari.transform = _omat.kadessa("_r") * Kiikari.PUTKI.affine_inverse()
		var k := _omat.katse()
		Kiikari.paivita_hihna(_hihna, _kiikari.transform, [eye + k * Vector3(-0.075, -0.17, 0.05), eye + k * Vector3(0.075, -0.17, 0.05)])


# --- Peli ----------------------------------------------------------------------------------------------------------------------------

func _peli(delta: float) -> void:
	_esite.askel(delta)
	if _alussa and _t > 0.8:
		_alussa = false
		if not kaikki():
			_huuda("alku", 1.0, true, true)
	if _end_t < 0.0 and not kaikki():
		_hiljaa += delta
		if _hiljaa > float(VIHJE_AIKA[mini(_vihje_taso, 2)]):
			_vihje()
	_suntio(delta)


func _hiiren_napit() -> Dictionary:
	return {"interact": "Hiiri vasen", "jump": "Hiiri oikea"}  # oikea nappi nostaa kiikarin, ei tee Q:n asiaa


func _alt_action() -> void:
	if Input.is_action_just_pressed("bell") and _end_t < 0.0 and not kaikki() and _huutelu.ika > 1.2:
		_vihje()


## Suntio sanoo rivin t heti.
func _suntio_sanoo(t: String) -> void:
	_rivit = {"rivi": [["isäntä", t]]}
	_huuda("rivi", 1.0, true, true)


## Suunnassa d näkyvä kohde: [kulma, paikka]; tyhjä, jos keskellä ei ole kohdetta.
func _keskella(kuva: String, uv: Vector2, koko: float) -> Array:
	var p: Vector3 = Holvi.kohta(kuva, uv)[0]
	var d := p - _cam.position
	var m: Array = Holvi.MAALAUKSET[kuva].mitat
	var leveys: float = m[3] if m.size() > 3 else m[-1]
	var kulma := (-_cam.transform.basis.z).angle_to(d)
	return [kulma, p] if kulma < maxf(atan(koko * leveys / d.length()), 0.022) else []


func _action() -> void:
	if _end_t >= 0.0:
		return
	if _zoom < 0.8:
		_sano("Katto on korkealla. Kiikarilla näkee: pidä %s pohjassa." % _nappi("jump"), 2.4)
		return
	var paras := INF
	var id := ""
	for k: String in KOHTEET:
		var q: Dictionary = KOHTEET[k]
		var o := _keskella(q.kuva, q.uv, q.koko.x)
		if not o.is_empty() and o[0] < paras:
			paras = o[0]
			id = k
	if id != "":
		if id in found:
			_huuda("jo", 1.0, true, true)
		else:
			_loyto(id)
		return
	huteja += 1
	_soi("huti", -13.0)
	var teksti := ""
	for h: Array in HARHAT:
		var o := _keskella(h[0], h[1], h[2])
		if not o.is_empty() and o[0] < paras:
			paras = o[0]
			teksti = h[3]
	if teksti != "":
		_suntio_sanoo(teksti)
		return
	var m := Holvi.osuma(_cam.position, -_cam.transform.basis.z)
	if m.is_empty():
		_huuda("tyhja", 1.0, true, true)
	else:
		_suntio_sanoo("%s se kuva on, mutta tuossa kohdassa ei ole mitään listalta." % Holvi.MAALAUKSET[m[0]].nimi)


func _loyto(id: String) -> void:
	found.append(id)
	item_found.emit(id)
	_hiljaa = 0.0
	_vihje_id = ""
	_vihje_taso = 0
	_valo_t = 0.0
	_esite.ympyroi(id)
	_soi("kyna", -14.0)
	_soi("loyto", -8.0)
	_pop(str(KOHTEET[id].nimi).to_upper() + "!", Holvi.kohta(KOHTEET[id].kuva, KOHTEET[id].uv - Vector2(0, KOHTEET[id].koko.y * 2.4))[0], Color(1.0, 0.85, 0.35), 40)
	if kaikki():
		_huuda("kaikki", 1.0, true, true)
		_sano("Kaikki kuusi löytyi%s" % (" ilman yhtään vihjettä. Haukansilmä!" if vihjeita == 0 else ". Suntio neuvoi %s." % ("kerran" if vihjeita == 1 else "%d kertaa" % vihjeita)), 5.0)
		_end_t = 5.2
	else:
		_suntio_sanoo(KOHTEET[id].juttu)


## Seuraava vihje: ensin maalaus, sitten kohta ja lopuksi taskulampun valo. Kohde on katsetta lähin löytämätön.
func _vihje() -> void:
	_hiljaa = 0.0
	if _vihje_id == "" or _vihje_id in found:
		_vihje_taso = 0
		var paras := INF
		for k: String in KOHTEET:
			if k in found:
				continue
			var a := (-_cam.transform.basis.z).angle_to((Holvi.kohta(KOHTEET[k].kuva, KOHTEET[k].uv)[0] as Vector3) - _cam.position)
			if a < paras:
				paras = a
				_vihje_id = k
	vihjeita += 1
	if _vihje_taso < 2:
		_suntio_sanoo(KOHTEET[_vihje_id].vihje[_vihje_taso])
	else:
		_suntio_sanoo("Minäpä näytän. Tuossa, valon kohdalla on %s." % KOHTEET[_vihje_id].nimi)
		_valo_t = VALO_AIKA
	_vihje_taso += 1


# --- Suntio --------------------------------------------------------------------------------------------------------------------------

const LAMPUN_R := 0.0165
const NOSTO_P := Vector3(0.05, -0.30, 0.30)  # taskulamppukäden paikka olkapäästä: oikealle, ylös, eteen (m)


## Metallinen kahden pariston taskulamppu: akseli +Y valon suuntaan, origo otteen kohdalla.
func _tee_lamppu() -> void:
	_lamppu = Node3D.new()
	_lamppu.name = "Taskulamppu"
	var m := Muoto.new()
	var teras := Kiikari._aine(Color(0.70, 0.71, 0.72), 0.32, 0.6)
	var tumma := Kiikari._aine(Color(0.08, 0.08, 0.09), 0.6)
	m.sorvi(Vector3(0, -0.075, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.013, 0.0), Vector2(0.0165, 0.004), Vector2(0.0165, 0.018), Vector2(0.0158, 0.02), Vector2(0.0158, 0.125),
		Vector2(0.0165, 0.128), Vector2(0.021, 0.142), Vector2(0.0275, 0.156), Vector2(0.0285, 0.160), Vector2(0.0285, 0.172), Vector2(0.026, 0.174), Vector2(0.022, 0.166)], teras, 24)
	for i in 16:  # uritettu runko
		var a := i * TAU / 16.0
		var d := Vector3(cos(a), 0, sin(a)) * 0.0158
		m.tanko(d + Vector3(0, -0.053, 0), d + Vector3(0, 0.046, 0), 0.0008, teras, -1.0, 5)
	m.sorvi(Vector3(0.0155, 0.058, 0), Vector3.RIGHT, [Vector2(0, 0), Vector2(0.005, 0), Vector2(0.005, 0.004), Vector2(0, 0.005)], tumma, 12)
	m.solmu(_lamppu, "Runko")
	var lasi := B.mesh(_lamppu, B.cyl(0.023, 0.023, 0.002, 22), Vector3(0, 0.0925, 0), Color.WHITE)
	lasi.material_override = B.unshaded(Color(1.0, 0.95, 0.78))
	add_child(_lamppu)
	_lamppu.visible = false
	_keila = SpotLight3D.new()
	_keila.light_color = Color(1.0, 0.93, 0.74)
	_keila.light_energy = 0.0
	_keila.spot_range = 22.0
	_keila.spot_attenuation = 0.4
	_keila.spot_angle_attenuation = 0.7
	_keila.light_specular = 0.1
	_keila.shadow_enabled = false
	add_child(_keila)


## Pää seuraa pelaajaa; vihjeen aikana oikea käsi nousee ja taskulamppu osoittaa kohteeseen.
func _suntio(delta: float) -> void:
	var o: Node3D = sali._verger
	var d := eye - o.position
	var valo := _valo_t > 0.0 and _vihje_id != ""
	var kohde := Vector3.ZERO
	if valo:
		kohde = Holvi.kohta(KOHTEET[_vihje_id].kuva, KOHTEET[_vihje_id].uv)[0]
		d = kohde - o.position
	_valo_t = maxf(0.0, _valo_t - delta)
	var suuntaan := atan2(-d.x, -d.z) if valo else _isannan_suunta
	o.rotation.y = rotate_toward(o.rotation.y, suuntaan, 2.2 * delta)
	var y := clampf(wrapf(atan2(-d.x, -d.z) - o.rotation.y, -PI, PI), -1.1, 1.1)
	_isannan_yaw = lerpf(_isannan_yaw, y, 1.0 - exp(-3.0 * delta))
	o.set_override("neck_01", Vector3.UP, _isannan_yaw * 0.45)
	o.set_override("Head", Vector3.UP, _isannan_yaw * 0.55)
	var nostossa := _nosto > 0.0
	_nosto = move_toward(_nosto, 1.0 if valo else 0.0, delta / 0.7)
	if _nosto <= 0.0:
		if nostossa:
			o.clear_ik_chain("arm_r")
			o.clear_grip("_r")
			_lamppu.visible = false
			_keila.light_energy = 0.0
		return
	if valo:
		_valon_kohde = kohde
	var u := smoothstep(0.0, 1.0, _nosto)
	var inv := o.transform.affine_inverse()
	var olka: Vector3 = o.transform * (o.bone_position("upperarm_r") as Vector3)
	var suunta := (_valon_kohde - olka).normalized()
	var sivu := o.transform.basis * Vector3(1, 0, 0)  # suntion oikea
	var eteen := o.transform.basis * Vector3(0, 0, -1)
	var lepo := olka + sivu * 0.10 + eteen * 0.05 + Vector3(0, -0.50, 0)
	var ylos := olka + eteen * NOSTO_P.z + sivu * NOSTO_P.x + Vector3(0, NOSTO_P.y, 0)  # kyynärpää kyljessä, valo rinnan edestä
	var p := lepo.lerp(ylos, u)
	var akseli := (eteen + Vector3(0, -0.1, 0)).normalized().slerp(suunta, u)
	var gb := inv.basis
	Ote.tartu(o, "_r", LAMPUN_R, inv * p, gb * akseli, gb * -sivu, gb * (eteen * 0.5 + Vector3.DOWN), inv * (olka - eteen * 0.15 + sivu * 0.12 + Vector3(0, -0.35, 0)), {"oblique": 0.35})
	var g: Dictionary = Ote.tartuttu(o, "_r", LAMPUN_R)
	var sk: Skeleton3D = o.skeleton
	var h := o.transform * (o.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand_r"))).orthonormalized()
	# Lamppu todellisessa kädessä: esineen paikka otteen kehyksestä
	var lamppu := h * Transform3D(g.obj_basis, g.center)
	if (lamppu.basis.y).dot(akseli) < 0.0:
		lamppu.basis = lamppu.basis * Basis(Vector3.RIGHT, PI)
	_lamppu.transform = lamppu
	_lamppu.visible = u > 0.15
	var paa := lamppu * Vector3(0, 0.1, 0)
	if _valon_kohde.distance_to(paa) > 0.1:
		_keila.look_at_from_position(to_global(paa), to_global(_valon_kohde), Vector3.UP if absf(suunta.y) < 0.95 else Vector3.RIGHT)
	_keila.spot_angle = rad_to_deg(atan(0.42 / _valon_kohde.distance_to(paa)))
	var paalla := 1.0 if u > 0.92 and valo else 0.0
	if paalla > 0.0 and _keila.light_energy <= 0.0:
		_soi("napsu", -16.0)
	_keila.light_energy = 9.0 * paalla


var _valon_kohde := Vector3.ZERO


func _cleanup() -> void:
	var o: Node3D = sali._verger
	o.clear_ik_chain("arm_r")
	o.clear_grip("_r")
	o.clear_overrides()
	o.rotation.y = _isannan_suunta
	sali.sisalta(false)


# --- Ruutu ----------------------------------------------------------------------------------------------------------------------------

func _piirra_peli(ci: Control, s: Vector2, _f: Font, _vaalea: Color, _esteet: Array) -> void:
	if _zoom <= 0.0:
		return
	var musta := smoothstep(MUSTA - 0.18, MUSTA, _zoom) * (1.0 - smoothstep(MUSTA, 0.95, _zoom))
	if _zoom < 0.9:
		Kiikari.piirra(ci, s, musta if _zoom < MUSTA else 1.0, musta)
		return
	# Himmeä rengas: tämän sisällä oleva merkitään. Löydetyillä punainen ympyrä kuten esitteessä.
	ci.draw_arc(s / 2.0, tan(0.022) / tan(deg_to_rad(_cam.fov / 2.0)) * s.y / 2.0, 0, TAU, 48, Color(1, 1, 1, 0.22), 1.5, true)
	for id: String in found:
		var q: Dictionary = KOHTEET[id]
		var p: Vector3 = Holvi.kohta(q.kuva, q.uv)[0]
		if _cam.is_position_behind(to_global(p)):
			continue
		var a := _ruudulla(p)
		if Rect2(Vector2.ZERO, s).has_point(a):
			var reuna := _ruudulla(Holvi.kohta(q.kuva, q.uv + Vector2(q.koko.x * 1.25, 0))[0])
			ci.draw_arc(a, a.distance_to(reuna), 0, TAU, 48, Color(0.85, 0.1, 0.1, 0.75), 3.0, true)
	Kiikari.piirra(ci, s, 1.0)
