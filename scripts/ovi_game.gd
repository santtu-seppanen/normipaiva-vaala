extends "res://scripts/kota_minigame.gd"
## Savusaunan oven korjaus (Santun homma saunakorjaus, vaihe ovi): yläsarana on irronnut pielestä ja ovi roikkuu vinossa kannessa.
## 1) Koivukiila lyödään vasaralla oven vapaan alanurkan alle: nappia pidetään pohjassa sitä pidempään, mitä kovempi isku tehdään.
##    Vatupassi alapienan päällä näyttää, milloin ovi on suorassa; liian pitkälle lyötyä kiilaa löysätään toisella napilla.
## 2) Yläsaranan kolme kansiruuvia kiristetään räikällä: nappi pohjassa vedetään, ylhäällä räikkä palaa naksuen. Kireys nousee
##    lopussa, ja veto päästetään irti vihreällä; väkisin kiristetty kierre pyörähtää.
## 3) Kiila pois ja ovi kiinni.
## Kehys (mokki.gd oven_kehys): +Z seinään päin, +X = pelaajan vasen, y = 0 saunan lattia, origo saranatapin akselilla.
## Oven kehys (saunaovi.gd ovi): +Z ulos, +X pelaajan oikea; muunnos _k.

signal valmis

const Saunaovi := preload("res://scripts/saunaovi.gd")
const Tyokalut := preload("res://scripts/tyokalut.gd")

const RIVIT := {
	"start": [["santtu", "Yläsarana on irti ja ovi roikkuu. Kiilaa se eka suoraan."], ["santtu", "Kiila alle ja vasaralla. Vatupassi kertoo."]],
	"tulee": [["santtu", "Kupla lähti liikkeelle. Nyt varovasti."], ["santtu", "Jo nousee. Pikkusen vielä."]],
	"yli": [["santtu", "Nyt män yli. Löysää kiilaa."], ["santtu", "Liikaa! Ota vähän takasin."]],
	"suora": [["santtu", "Noin, kupla keskellä. Ruuvit kiinni."], ["santtu", "Suorassa ku Kajaanin tie. Nyt räikkä."]],
	"pyorahti": [["santtu", "Elä väkisin! Kierre pyörähti."], ["santtu", "Se on puuta, ei terästä. Hellemmin."]],
	"ruuvi": [["santtu", "Pitää."], ["santtu", "Siinä on, seuraava."], ["santtu", "Hyvin puree."]],
	"kiinni": [["santtu", "Kiila pois ja kokeile."]],
	"done": [["santtu", "No nyt! Mänee kiinni yhellä sormella."], ["santtu", "Ei vejä ennää varpaille."]],
	"idle": [["santtu", "Se ovi on roikkunu siitä juhannuksesta."], ["santtu", "Kato vatupassia."]],
}

enum { KIILA, RUUVIT, KOKEILU, VALMIS }

const TERASSI := Saunaovi.KANSI
const KIILAN_X := -0.64  # kiila oven vapaan alanurkan alla
const KIILA_ALKU := 0.0095
const KIILA_MAX := 0.15
const SUORASSA := 0.0019  # rad, vatupassin kupla viivojen välissä
const LATAUS := 0.75  # vasaran nosto täyteen voimaan (s)
const ISKU := 0.16  # alasisku (s)
const ISKUN_MATKA := Vector2(0.003, 0.021)  # kiilan siirtymä heikolla ja kovalla iskulla (m)
const VETO_ALKU := 1.5  # räikän varsi (rad): melkein vaakasuorassa oikealla
const VETO_LOPPU := -0.12  # suoraan alas
const RUUVIN_KIERTO := 3.4  # rad, ennen kuin kanta ottaa levyyn
const KIREYS := Vector2(0.55, 0.88)  # vihreä alue
const ULKONA := 0.012  # ruuvi aluksi näin paljon ulkona
## Otteet [kierto, kyynärpään suunta], haettu testillä (ovi_peli.tscn --osa=oote).
const VASARA_OTE := [5.236, Vector3(0.7, 0.7, 0.1)]
const RAIKKA_OTE := [4.712, Vector3(0.92, -0.38, 0.1)]
const VEDIN_OTE := [4.974, Vector3(0.92, -0.38, 0.9)]
const VASARAN_OTE_Y := 0.06
const VASARAN_KAHVA_R := 0.0165

var ovi := {}  # saunaovi.gd ovi(): kehys, sarana, vino, koukku, ruuvit
var drunk := 0.0
var pohjassa := false  # testille: nappi pohjassa
var vaihe := KIILA
var syvyys := KIILA_ALKU  # kiila oven alla (m)
var auki := Saunaovi.RAOLLAAN
var kierto := [0.0, 0.0, 0.0]
var kireys := [0.0, 0.0, 0.0]
var kiinni := [false, false, false]
var ruuvi := 0
var pyorahti := 0
var iskuja := 0

var _roikkuu := Saunaovi.VINO  # näkyvä: ovi nousee iskusta hieman joustaen
var _voima := -1.0  # < 0 = ei ladata
var _lyo := -1.0
var _lyonti_voima := 0.0
var _suora_t := 0.0
var _phi := VETO_ALKU
var _naks := 0.0
var _vetaa := false
var _odota_irti := false  # ruuvi juuri kiinni: nappi pitää päästää ylös ennen seuraavaa
var _raikan_paikka := Vector3.ZERO
var _sulje := -1.0
var _vaihe_t := 0.0
var _esiin := 0.0
var _loppu := -1.0
var _joutilas := 0.0
var _sanottu := {}
var _katse_t := 1.0
var _alku_katse := Vector2.ZERO
var _silma0 := Vector3.ZERO
var _kumarrus := 0.6
var _vasara: Node3D
var _raikka: Node3D
var _kiila: Node3D
var _passi: Node3D
var _otteet := {}
var _tikut: CPUParticles3D
var _mittari: Control


func _init() -> void:
	lines = RIVIT
	huojunta = 0.3
	tuuli = false
	yaw_limit = 0.8
	pitch_min = -1.3
	pitch_max = 0.5
	eye = Vector3(0.4, TERASSI + 0.86, -0.75)
	watcher_spots = {"santtu": Vector3(-1.35, 0, -1.55)}
	watch_at = Vector3(0.3, 0, -0.2)
	help_text = _ohje("pohjassa: nosta vasara, päästä: lyö", "löysää kiilaa")


func _ohje(t: String, toinen := "") -> String:
	var r := "%s %s   " % [Settings.cap("interact", "Hiiri vasen"), t]
	if toinen != "":
		r += "%s %s   " % [Settings.cap("bell", "Hiiri oikea"), toinen]
	return r + "%s lopeta" % Lopetus.cap()


func _setup_watchers() -> void:
	for who: String in watcher_spots:
		var p: Vector3 = watcher_spots[who]
		watcher_spots[who] = Vector3(p.x, TERASSI, p.z)
	super()


func _peli_kesken() -> bool:
	return _loppu < 0.0


func _start() -> void:
	huojunta += drunk * 0.6
	# Terassin katto varjostaa ovea: heikko täytevalo, jotta kiila, vatupassi ja saranat erottuvat.
	var valo := OmniLight3D.new()
	valo.position = Vector3(0.1, TERASSI + 1.45, -1.05)
	valo.light_color = Color(1.0, 0.95, 0.86)
	valo.light_energy = 0.9
	valo.omni_range = 3.2
	valo.omni_attenuation = 0.8
	valo.light_specular = 0.2
	add_child(valo)
	_set_crosshair(false)
	_omat = OmaKadet.new(self)
	_omat.kaanto = 0.8
	_omat.kallistus_max = 1.15
	_vasara = Tyokalut.vasara()
	add_child(_vasara)
	_raikka = Tyokalut.raikka()
	add_child(_raikka)
	_kiila = Tyokalut.kiila()
	add_child(_kiila)
	_passi = Tyokalut.vatupassi()
	_passi.position = Saunaovi.PASSI - Vector3(0, Saunaovi.SARANA_Y[0], 0)
	(ovi.vino as Node3D).add_child(_passi)
	_otteet = {
		"vasara": _omat.ote("_r", VASARAN_KAHVA_R, Vector3(0, VASARAN_OTE_Y, 0), VASARA_OTE[0], VASARA_OTE[1], 0.7),
		"raikka": _omat.ote("_r", Tyokalut.RAIKKA_R, Vector3(0, Tyokalut.RAIKKA_OTE, Tyokalut.RAIKKA_VARSI_Z), RAIKKA_OTE[0], RAIKKA_OTE[1], 0.0),
		"vedin": _omat.ote("_r", 0.0115, Vector3.ZERO, VEDIN_OTE[0], VEDIN_OTE[1]),
	}
	for r: Node3D in ovi.ruuvit:
		r.visible = false
	_tikut = CPUParticles3D.new()
	_tikut.amount = 10
	_tikut.lifetime = 0.6
	_tikut.one_shot = true
	_tikut.emitting = false
	_tikut.explosiveness = 0.95
	_tikut.spread = 45.0
	_tikut.initial_velocity_min = 0.3
	_tikut.initial_velocity_max = 1.2
	_tikut.gravity = Vector3(0, -6.0, 0)
	var tikku := BoxMesh.new()
	tikku.size = Vector3(0.0018, 0.0018, 0.011)
	tikku.material = B.mat(Color(0.8, 0.66, 0.45))
	_tikut.mesh = tikku
	_tikut.angular_velocity_max = 500.0
	add_child(_tikut)
	_tee_mittari()
	_piirra_ovi()
	_silma0 = _perussilma()
	eye = _silma0
	_kumarrus = _perus_kumarrus()
	var a := _aim_to(_kohde())
	_yaw = a.x
	_pitch = a.y
	_say_kind("start")


# --- Paikat -----------------------------------------------------------------------------------------------------------

## Oven kehyksen (ulos +Z, oikea +X) piste pelin kehyksessä.
static func _k(p: Vector3) -> Vector3:
	return Vector3(-p.x, p.y, -p.z)


## Ovilevyn piste (annettu suoran, suljetun oven mukaan) pelin kehyksessä nykyisessä asennossa.
func _levylla(p: Vector3) -> Vector3:
	var s := Vector3(0, Saunaovi.SARANA_Y[0], 0)
	return _k(Basis(Vector3.UP, auki) * (s + Basis(Vector3.BACK, _roikkuu) * (p - s)))


## Oven kallistus, kun kiila on syvyydellä s: levyn alareuna lepää kiilan yläpinnalla.
static func kallistus(s: float) -> float:
	return minf((Saunaovi.ALAREUNA - TERASSI - Tyokalut.kiilan_paksuus(s)) / absf(KIILAN_X), Saunaovi.VINO)


## Kiila kannella levyn normaalin suunnassa: paksu pää ulos pelaajaa kohti.
func kiilan_paikka(s: float) -> Transform3D:
	var b := Basis(Vector3.UP, PI + auki)
	var etu := Saunaovi.PIELI_Z - Saunaovi.PIENA_T  # levyn ulkopinta
	var p := _k(Basis(Vector3.UP, auki) * Vector3(KIILAN_X, TERASSI, etu - s))
	return Transform3D(b, p)


func _kohde() -> Vector3:
	match vaihe:
		KIILA:
			return _k(Vector3(-0.5, 0.26, 0.16))
		RUUVIT:
			return _k(Vector3(0.05, Saunaovi.SARANA_Y[1] - 0.06, 0.0))
		KOKEILU:
			return _k(Vector3(-0.56, 1.22, 0.1))
	return _k(Vector3(-0.36, 1.05, 0.0))


func _perussilma() -> Vector3:
	match vaihe:
		KIILA:
			return _k(Vector3(-0.36, TERASSI + 0.8, 0.6))
		RUUVIT:
			return _k(Vector3(0.05, TERASSI + 1.5, 0.45))
		KOKEILU:
			return _k(Vector3(-0.72, TERASSI + 1.54, 0.85 + 0.12 * (auki / Saunaovi.RAOLLAAN)))
	return _k(Vector3(-0.5, TERASSI + 1.6, 1.45))  # valmis: askel taakse, koko ovi näkyviin


func _silma_nyt() -> Vector3:
	# Kiilaa lyödessä vartalo pysyy iskun ääriasennossa, ettei se nytkähdä nopean vasaran mukana kameran eteen.
	var kadet := {"_r": [_otteet.vasara, vasaran_paikka(0.0)]} if vaihe == KIILA else _kasissa()
	var s := _omat.nojaa(_perussilma(), _kumarrus, kadet)
	s.z = minf(s.z, -0.32)
	return s


func _perus_kumarrus() -> float:
	match vaihe:
		KIILA:
			return 0.45
		RUUVIT:
			return 0.08
	return 0.2


func _uusi_vaihe(v: int) -> void:
	vaihe = v
	_vaihe_t = 0.0
	_esiin = 0.0
	_katse_t = 0.0
	_alku_katse = Vector2(_yaw, _pitch)
	match v:
		RUUVIT:
			set_help(_ohje("pohjassa: vedä räikkää, päästä vihreällä"))
			for i in 3:
				(ovi.ruuvit[i] as Node3D).visible = true
			_raikan_paikka = _ruuvin_kanta(0)
			Sfx.play("kilahdus", -16.0, 1.2)
		KOKEILU:
			set_help(_ohje("kokeile ovea"))
			_say_kind("kiinni")
			Sfx.play("koputus", -10.0, 1.2)


# --- Toiminnot --------------------------------------------------------------------------------------------------------

func _painettu() -> bool:
	return pohjassa or (not has_meta("testi") and (Input.is_action_pressed("interact") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)))


func _action() -> void:
	if _loppu > 1.5:
		_quit()
	elif vaihe == KOKEILU and _sulje < 0.0 and _esiin > 0.95:
		_sulje = 0.0
		_joutilas = 0.0


## Kiilaa löysätään: sivulta napauttaen sentti takaisin.
func _alt_action() -> void:
	if vaihe != KIILA or _lyo >= 0.0 or _voima >= 0.0:
		return
	_joutilas = 0.0
	syvyys = maxf(KIILA_ALKU, syvyys - 0.009)
	Sfx.play("koputus", -14.0, 1.35)


func _kerran(laji: String, vali: float) -> void:
	_joutilas = 0.0
	if _t < float(_sanottu.get(laji, -1.0)):
		return
	_sanottu[laji] = _t + vali
	_say_kind(laji)


# --- Kulku ------------------------------------------------------------------------------------------------------------

func _tick(delta: float) -> void:
	_vaihe_t += delta
	_esiin = move_toward(_esiin, 1.0, delta * 1.9)
	if _katse_t < 1.0:
		_katse_t = minf(1.0, _katse_t + delta * 1.3)
		var a := _aim_to(_kohde())
		var e := smoothstep(0.0, 1.0, _katse_t)
		_yaw = clampf(lerpf(_alku_katse.x, a.x, e), -yaw_limit, yaw_limit)
		_pitch = clampf(lerpf(_alku_katse.y, a.y, e), pitch_min, pitch_max)
	elif vaihe == VALMIS and _loppu < 2.5:  # askel taakse on vielä kesken
		var a := _aim_to(_kohde())
		_yaw = lerpf(_yaw, a.x, 1.0 - exp(-delta * 6.0))
		_pitch = lerpf(_pitch, a.y, 1.0 - exp(-delta * 6.0))
	match vaihe:
		KIILA:
			_kiilaa(delta)
		RUUVIT:
			_ruuvaa(delta)
		KOKEILU:
			_kokeile(delta)
	_piirra_ovi()
	_kumarrus = lerpf(_kumarrus, _perus_kumarrus(), 1.0 - exp(-delta * 4.0))
	_silma0 = _silma0.lerp(_silma_nyt(), 1.0 - exp(-delta * 5.0))
	eye = _silma0
	_kadet_paikoilleen()
	_tilanne(delta)


func _kiilaa(delta: float) -> void:
	var tavoite := kallistus(syvyys)
	_roikkuu = lerpf(_roikkuu, tavoite, 1.0 - exp(-delta * 24.0))
	if _lyo >= 0.0:
		var ennen := _lyo
		_lyo += delta / ISKU
		if ennen < 1.0 and _lyo >= 1.0:
			_osuma()
		if _lyo >= 2.6:
			_lyo = -1.0
	elif _esiin > 0.95 and _katse_t >= 1.0:
		if _painettu():
			_voima = minf(1.0, maxf(_voima, 0.0) + delta / LATAUS)
			_joutilas = 0.0
		elif _voima >= 0.0:
			_lyonti_voima = _voima
			_voima = -1.0
			_lyo = 0.0
	if absf(tavoite) < SUORASSA and _lyo < 0.0 and _voima < 0.0:
		_suora_t += delta
		if _suora_t > 0.8:
			_roikkuu = 0.0
			Sfx.palaute("mittari_ylos", -4.0)
			_say_kind("suora")
			_uusi_vaihe(RUUVIT)
	else:
		_suora_t = 0.0
		if tavoite < -SUORASSA and _lyo < 0.0:
			_kerran("yli", 8.0)


func _osuma() -> void:
	iskuja += 1
	syvyys = minf(KIILA_MAX, syvyys + lerpf(ISKUN_MATKA.x, ISKUN_MATKA.y, _lyonti_voima * _lyonti_voima))
	_shake = 0.12 + 0.3 * _lyonti_voima
	Sfx.play("vasara", lerpf(-12.0, -2.0, _lyonti_voima), lerpf(1.15, 0.95, _lyonti_voima))
	if _lyonti_voima > 0.5:
		Sfx.play("narina", -20.0, 0.8)
	_tikut.position = kiilan_paikka(syvyys) * Vector3(0, Tyokalut.KIILA.y * 0.8, Tyokalut.KIILA.z)
	_tikut.direction = Vector3(0, 0.8, -1)
	_tikut.restart()
	_tikut.emitting = true
	var k := kallistus(syvyys)
	if k < KUPLA_NAKYY and k > SUORASSA:
		_kerran("tulee", 9999.0)


const KUPLA_NAKYY := 0.012  # tästä kallistuksesta kupla on lasin päässä


func _ruuvaa(delta: float) -> void:
	if _katse_t < 1.0 or _esiin < 0.95:
		return
	var kohti := _ruuvin_kanta(ruuvi)
	_raikan_paikka = _raikan_paikka.lerp(kohti, 1.0 - exp(-delta * 9.0))
	if _odota_irti:  # seuraavan ruuvin päälle: varsi ylös ja nappi irti
		_phi = move_toward(_phi, VETO_ALKU, delta * 3.6)
		if not _painettu() and _raikan_paikka.distance_to(kohti) < 0.002:
			_odota_irti = false
		return
	if _painettu():
		_joutilas = 0.0
		_vetaa = true
		var kireana: bool = kierto[ruuvi] >= RUUVIN_KIERTO
		var askel := minf(delta * (1.0 if kireana else 2.5), _phi - VETO_LOPPU)
		_phi -= askel
		if kireana:
			kireys[ruuvi] += askel * 0.9
		else:
			kierto[ruuvi] = minf(kierto[ruuvi] + askel, RUUVIN_KIERTO)
		_naks += askel
		if _naks > (0.35 if kireana else 0.6):
			_naks = 0.0
			Sfx.play("narina", -24.0 + 8.0 * float(kireys[ruuvi]), 1.5 + 0.5 * float(kireys[ruuvi]))
		if kireys[ruuvi] > 1.0:  # väkisin: kierre pyörähtää puussa
			pyorahti += 1
			kireys[ruuvi] = 0.0
			kierto[ruuvi] = RUUVIN_KIERTO - 0.7
			_shake = 0.4
			Sfx.play("oksa", -8.0, 1.2)
			_kerran("pyorahti", 5.0)
	else:
		if _vetaa:
			_vetaa = false
			if kireys[ruuvi] >= KIREYS.x:
				_ruuvi_kiinni()
				return
		var ennen := _phi
		_phi = move_toward(_phi, VETO_ALKU, delta * 3.6)
		_naks += _phi - ennen
		if _naks > 0.24:
			_naks = 0.0
			Sfx.play("kela", -22.0, 1.3)


func _ruuvi_kiinni() -> void:
	kiinni[ruuvi] = true
	Sfx.play("kilahdus", -12.0, 1.1)
	if ruuvi < 2:
		ruuvi += 1
		_odota_irti = true
		if ruuvi == 1:
			_kerran("ruuvi", 3.0)
	else:
		Sfx.palaute("mittari_ylos", -4.0)
		_uusi_vaihe(KOKEILU)


func _kokeile(delta: float) -> void:
	if _sulje < 0.0:
		return
	_sulje += delta / 1.15
	var u := clampf(_sulje, 0.0, 1.0)
	auki = Saunaovi.RAOLLAAN * (1.0 - u * u * (3.0 - 2.0 * u))
	if _sulje >= 1.0:
		auki = 0.0
		_valmistui()


## Ovi, kiila, vatupassin kupla ja ruuvit näkyviin tilan mukaan.
func _piirra_ovi() -> void:
	Saunaovi.aseta_ovi(ovi, auki, _roikkuu, vaihe != KIILA)
	var pois := smoothstep(0.0, 0.35, _vaihe_t) if vaihe >= KOKEILU else 0.0
	_kiila.visible = vaihe < KOKEILU or _vaihe_t < 0.6
	if vaihe < KOKEILU:
		_kiila.transform = kiilan_paikka(syvyys)
	else:
		_kiila.position += _kiila.basis.z * 0.9 * get_process_delta_time() * (1.0 if pois < 1.0 else 0.0)
	(_passi.get_meta("kupla") as Node3D).position.x = Tyokalut.PASSI_KUPLA * clampf(_roikkuu / KUPLA_NAKYY, -1.0, 1.0)
	_passi.visible = vaihe < KOKEILU
	for i in 3:
		var r: Node3D = ovi.ruuvit[i]
		r.position = Vector3(Saunaovi.RUUVI_X, Saunaovi.RUUVI_Y[i], Saunaovi.PIELI_Z + 0.005 + ULKONA * (1.0 - float(kierto[i]) / RUUVIN_KIERTO))
		r.rotation.z = -float(kierto[i]) - 0.6 * float(kireys[i])


# --- Kädet ------------------------------------------------------------------------------------------------------------

## Vasara kiilan paksuun päähän. nosto 0 = lyöntipinta kiilassa, 1 = täysi nosto.
func vasaran_paikka(nosto: float) -> Transform3D:
	var kp := kiilan_paikka(syvyys)
	var osuma := kp * Vector3(0, Tyokalut.KIILA.y * 0.56, Tyokalut.KIILA.z + 0.001)
	var n := kp.basis.z  # kiilasta pelaajaan päin
	var oikea := (Vector3.UP.cross(n)).normalized()  # pelaajan oikea levyn suunnassa
	var f := -n  # lyöntipinnan suunta
	var y := (-oikea * cos(VASARAN_VINO) - Vector3.UP * sin(VASARAN_VINO)).normalized()
	var b := Basis(f, y, f.cross(y))
	var kasi := osuma - b * (Tyokalut.VASARA_PINTA - Vector3(0, VASARAN_OTE_Y, 0))
	# Nosto: vartta käännetään käden ympäri taakse ja ylös, ja käsi vetäytyy.
	var akseli := (Vector3.UP * 0.8 + oikea * -0.35).normalized()
	var k := Basis(akseli, NOSTON_SUUNTA * 1.0 * nosto) * b
	var p := kasi + n * 0.12 * nosto + Vector3.UP * 0.07 * nosto
	return Transform3D(k, p - k * Vector3(0, VASARAN_OTE_Y, 0))


const VASARAN_VINO := 0.42  # varsi laskee kädestä päähän päin (rad)
const NOSTON_SUUNTA := -1.0


func _ruuvin_kanta(i: int) -> Vector3:
	return Vector3(Saunaovi.RUUVI_X, Saunaovi.SARANA_Y[1] + Saunaovi.RUUVI_Y[i], Saunaovi.PIELI_Z + 0.005 + 0.0038 + ULKONA * (1.0 - float(kierto[i]) / RUUVIN_KIERTO))


## Räikkä ruuvin kannassa (paikka oven kehyksessä), varsi kulmassa phi: 0 = alas, PI / 2 = oikealle.
func raikan_paikka(paikka: Vector3, phi: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, phi), _k(paikka))


func vetimen_paikka() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI + auki), _levylla(Saunaovi.VEDIN))


## Mitä kädet pitävät nyt: {"_l"/"_r": [ote, työkalun asento]}.
func _kasissa() -> Dictionary:
	var kadet := {}
	var e := smoothstep(0.0, 1.0, _esiin)
	var alhaalla := Vector3(-0.15, -0.5, -0.25) * (1.0 - e)
	_vasara.visible = vaihe == KIILA
	_raikka.visible = vaihe == RUUVIT and _katse_t > 0.4
	match vaihe:
		KIILA:
			var nosto := 0.22  # lepoasento kiilan takana
			if _voima >= 0.0:
				nosto = lerpf(0.22, 1.0, _voima)
			elif _lyo >= 0.0:
				var alku := lerpf(0.22, 1.0, _lyonti_voima)
				nosto = alku * (1.0 - _lyo * _lyo) if _lyo < 1.0 else 0.22 * smoothstep(1.4, 2.6, _lyo)
			var t := vasaran_paikka(nosto)
			t.origin += alhaalla
			kadet["_r"] = [_otteet.vasara, t]
		RUUVIT:
			var t := raikan_paikka(_raikan_paikka, _phi)
			# Seuraavaan ruuviin siirryttäessä hylsy nostetaan irti kannasta.
			var ero := _raikan_paikka.distance_to(_ruuvin_kanta(ruuvi))
			t.origin += Vector3(0, 0, -0.022) * smoothstep(0.002, 0.02, ero) + alhaalla
			if _katse_t > 0.4:
				kadet["_r"] = [_otteet.raikka, t]
		KOKEILU:
			var t := vetimen_paikka()
			t.origin += alhaalla
			kadet["_r"] = [_otteet.vedin, t]
		VALMIS:
			var pois := smoothstep(0.2, 0.9, _loppu)
			if pois < 1.0:
				var t := vetimen_paikka()
				t.origin += Vector3(-0.15, -0.5, -0.25) * pois
				kadet["_r"] = [_otteet.vedin, t]
	return kadet


func _kadet_paikoilleen() -> void:
	var kadet := _kasissa()
	# Kyykyssä vapaa käsi lepää reidellä (kansi on lähellä), seistessä se roikkuu.
	_omat.lepo = OmaKadet.LEPO.lerp(Vector3(0.2, -0.42, 0.1), smoothstep(0.2, 0.42, _kumarrus))
	_omat.paivita(_kumarrus, kadet)
	if kadet.has("_r"):
		if vaihe == KIILA:
			_vasara.transform = _omat.kadessa("_r")
		elif vaihe == RUUVIT:
			_raikka.transform = _omat.kadessa("_r")


# --- Tilanne ja mittari -----------------------------------------------------------------------------------------------

func _tilanne(delta: float) -> void:
	if _loppu >= 0.0:
		_loppu += delta
		if _loppu > 6.0:
			_quit()
		return
	_joutilas += delta
	if _joutilas > 14.0:
		_joutilas = 0.0
		_say_kind("idle")
	match vaihe:
		KIILA:
			var k := kallistus(syvyys)
			_task.text = "Kiilaa ovi suoraan" if k > SUORASSA else ("Ovi on suorassa" if k > -SUORASSA else "Yli meni: löysää kiilaa")
		RUUVIT:
			_task.text = "Kiristä saranan ruuvit %d / 3" % ruuvi
		KOKEILU:
			_task.text = "Kokeile, meneekö ovi kiinni"
	_mittari.visible = (vaihe == KIILA or vaihe == RUUVIT) and _katse_t > 0.6
	_mittari.queue_redraw()


func _valmistui() -> void:
	vaihe = VALMIS
	_loppu = 0.0
	_katse_t = 0.0
	_alku_katse = Vector2(_yaw, _pitch)
	_task.text = "Ovi menee kiinni!"
	_mittari.visible = false
	_set_crosshair(false)
	set_help("%s jatka" % Settings.cap("interact", "Hiiri vasen"))
	Sfx.play("door_close", -6.0, 1.0)
	Sfx.palaute("onnistuminen")
	_say_kind("done")
	valmis.emit()


func _tee_mittari() -> void:
	_mittari = Control.new()
	_mittari.anchor_left = 0.5
	_mittari.anchor_right = 0.5
	_mittari.offset_left = -170
	_mittari.offset_right = 170
	_mittari.offset_top = 96
	_mittari.offset_bottom = 172
	_layer.add_child(_mittari)
	_mittari.draw.connect(func() -> void:
		if vaihe == KIILA:
			_piirra_passi()
		else:
			_piirra_kireys())


func _tausta(koko: Vector2, reuna := Color(0.75, 0.62, 0.42, 0.55)) -> void:
	var t := StyleBoxFlat.new()
	t.bg_color = Color(0.1, 0.08, 0.07, 0.78)
	t.set_corner_radius_all(8)
	t.set_border_width_all(2)
	t.border_color = reuna
	_mittari.draw_style_box(t, Rect2(Vector2.ZERO, koko))


## Vatupassin lasi suurena ja iskun voima sen alla.
func _piirra_passi() -> void:
	var suora := absf(_roikkuu) < SUORASSA
	_tausta(Vector2(340, 76), Color(0.45, 0.9, 0.35) if suora else Color(0.75, 0.62, 0.42, 0.55))
	var r := Rect2(24, 12, 292, 34)
	_mittari.draw_rect(Rect2(10, 8, 320, 42), Color(0.84, 0.6, 0.06))
	_mittari.draw_rect(Rect2(10, 8, 320, 6), Color(0.96, 0.76, 0.2))
	_mittari.draw_rect(Rect2(10, 44, 320, 6), Color(0.62, 0.43, 0.03))
	var lasi := StyleBoxFlat.new()
	lasi.bg_color = Color(0.62, 0.84, 0.16)
	lasi.set_corner_radius_all(15)
	lasi.set_border_width_all(2)
	lasi.border_color = Color(0.2, 0.26, 0.05)
	_mittari.draw_style_box(lasi, r)
	_mittari.draw_rect(Rect2(38, 16, 264, 6), Color(0.84, 0.96, 0.5, 0.8))
	var c := r.get_center()
	# Kupla karkaa ylempään päähän: ovi roikkuu vasemmalta, joten kupla on oikealla.
	var x := c.x + 104.0 * clampf(_roikkuu / KUPLA_NAKYY, -1.0, 1.0)
	var kupla := StyleBoxFlat.new()
	kupla.bg_color = Color(0.95, 1.0, 0.78, 0.95)
	kupla.set_corner_radius_all(11)
	kupla.set_border_width_all(2)
	kupla.border_color = Color(0.4, 0.52, 0.12)
	_mittari.draw_style_box(kupla, Rect2(x - 27, 17, 54, 23))
	_mittari.draw_rect(Rect2(x - 17, 20, 26, 4), Color(1, 1, 1, 0.9))
	for s: float in [-1.0, 1.0]:
		_mittari.draw_rect(Rect2(c.x + s * 45.0 - 1.5, 12, 3, 34), Color(0.08, 0.09, 0.03))
	_mittari.draw_rect(Rect2(24, 60, 292, 7), Color(0.24, 0.2, 0.16))
	if _voima > 0.0:
		_mittari.draw_rect(Rect2(24, 60, 292 * _voima, 7), Color(0.95, 0.66, 0.15).lerp(Color(0.92, 0.28, 0.14), _voima * _voima))


## Ruuvin kireys: vihreällä päästetään irti, punaisella kierre pyörähtää. Alla kolme ruuvia.
func _piirra_kireys() -> void:
	var k: float = kireys[ruuvi]
	var vihrea := k >= KIREYS.x and k <= KIREYS.y
	_tausta(Vector2(340, 76), Color(0.45, 0.9, 0.35) if vihrea else (Color(0.95, 0.3, 0.2) if k > KIREYS.y else Color(0.75, 0.62, 0.42, 0.55)))
	var x0 := 24.0
	var l := 292.0
	_mittari.draw_rect(Rect2(x0, 14, l, 16), Color(0.24, 0.2, 0.16))
	_mittari.draw_rect(Rect2(x0 + l * KIREYS.x, 14, l * (KIREYS.y - KIREYS.x), 16), Color(0.42, 0.82, 0.32) if vihrea else Color(0.26, 0.48, 0.21))
	_mittari.draw_rect(Rect2(x0 + l * KIREYS.y, 14, l * (1.0 - KIREYS.y), 16), Color(0.62, 0.17, 0.11))
	var px := x0 + l * clampf(k, 0.0, 1.0)
	_mittari.draw_rect(Rect2(px - 4, 9, 8, 26), Color(0.98, 0.94, 0.84))
	_mittari.draw_rect(Rect2(px - 4, 9, 8, 26), Color(0.15, 0.1, 0.06), false, 1.5)
	for i in 3:
		var c := Vector2(110.0 + i * 60.0, 54.0)
		var vari := Color(0.45, 0.85, 0.35) if kiinni[i] else (Color(0.95, 0.72, 0.25) if i == ruuvi else Color(0.42, 0.38, 0.32))
		var pts := PackedVector2Array()
		for j in 6:
			pts.append(c + Vector2.from_angle(j * PI / 3.0 + float(kierto[i])) * 13.0)
		_mittari.draw_colored_polygon(pts, vari)
		_mittari.draw_circle(c, 6.5, vari.darkened(0.25))
		var osuus := float(kierto[i]) / RUUVIN_KIERTO
		if i == ruuvi and osuus < 1.0:
			_mittari.draw_arc(c, 17.0, -PI / 2.0, -PI / 2.0 + TAU * osuus, 24, Color(0.95, 0.72, 0.25), 3.0)


func _cleanup() -> void:
	_passi.queue_free()
	if vaihe != VALMIS:  # kesken jäänyt: ovi takaisin kannen varaan, työ alkaa seuraavalla kerralla alusta
		Saunaovi.aseta_ovi(ovi, Saunaovi.RAOLLAAN, Saunaovi.VINO, false)
		for r: Node3D in ovi.ruuvit:
			r.visible = false
