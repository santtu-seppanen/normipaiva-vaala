extends "res://scripts/kota_minigame.gd"
## Pajatso baarin omassa koneessa (pajatso_kone.gd: Siitari ja Kajaanin baarit). Peli on koneen lapsi, joten paikka, valo ja väki
## tulevat baarista. Pelataan markan kolikoilla: oikea käsi ottaa kolikon vasemmalta kämmeneltä, pudottaa sen kaapin päällä olevaan
## rakoon, ja kolikko putoaa läpän läpi lyöntipaikalle. Etusormi näppäyttää kyljen rengasta: E pohjassa jännittää sormea, irrotus
## lyö. Voima on ainoa, mitä pelaaja hallitsee; kolikko lähtee aina vasemmalle ja hieman ylös.
## Rata lasketaan laudan pikseleinä koneen omilla tapeilla, raoilla ja ohjaimilla (Kone.janat): kolikko jää rakoon, jos se menee
## jousitappien välistä, muuten se kimpoilee ohjaimia alas ja jää pylvääseen, johon se putoaa. Pylväiden kolikot ovat varanto (pot):
## maksuvipu (W) tyhjentää voiton raon omista pylväistä ja niiden loputtua viereisistä. Raot: R (panos takaisin), 2, 3, 3, 12, 3, 3, 2, R.
## Välilyönti = peukalotuki (ei tärinää), S = snaiffaus (saatto jarruttaa), K = tönäisy (tilt, kolmannesta ulos), D = vaihtokone
## (5 mk = viisi markkaa). Siimahuijaus (Q, kerran päivässä, jos repussa on virveli tai onki): rakoon mennyt kolikko nykäistään takaisin
## ylös ja uudestaan läpi, kunnes siimaleikkuri katkaisee siiman tai isäntä näkee. Isäntä vilkuilee vuorotellen: nykäise, kun hän ei katso.
## Lähellä olevat huutelevat (huutelu.gd). F tai Esc lopettaa; tulos kentissä money, pot, siima_used, caught ja caught_reason.

signal comment(text: String)
signal huuto(nimi: String, rivi: String)

const Kone := preload("res://scripts/pajatso_kone.gd")
const Kasa := preload("res://scripts/kolikkokasa_3d.gd")
const Huutelu := preload("res://scripts/huutelu.gd")
const MG := preload("res://scripts/mg_draw.gd")
const Ote := preload("res://scripts/ote.gd")

const PRICE := 1.0
const VITONEN := 5.0  # vaihtokoneen kolikko
const G := 900.0  # painovoima, px/s²
const BW := Kone.BW
const COIN_R := 10.0
const LAUNCH := Kone.LAUNCH
const LAUNCH_ANG := 0.4  # lähtökulma vaakatasosta ylöspäin (rad)
const V_MIN := 60.0  # lyönnin nopeus voimalla 0 %..100 %
const V_MAX := 780.0
const TENSION_RATE := 0.55  # sormen jännitys (lyönnin voima) nousee E pohjassa, /s
const TENSION_THUMB := 0.32
const TREMOR := 0.035  # jännittävän sormen tärinä (voimana)
const TREMOR_THUMB := 0.005
const FINGER := 0.04  # sormen iskun vaihtelu (nopeus ±)
const SNAIF_STEP := 0.03
const TILT_CHANCE := 0.35
const BAND_Y := Kone.BAND_Y
const SLOTS := Kone.SLOTS
const PRIZES := Kone.PRIZES
## Porttien jousien jäykkyys 0..1 (RAY säätää): keskellä jäykin, R-raoissa löysin.
const STIFF := [0.25, 0.25, 0.72, 0.7, 0.95, 0.75, 0.8, 0.8, 0.25]
const DIE_SOFT := 231.0  # jousi kuoleuttaa osuman, jonka normaalinopeus on alle DIE_SOFT·(1−jäykkyys)+DIE_MIN
const DIE_MIN := 56.0
const LEPOKOSKETUS := 30.0  # tätä hiljaisempi kosketus ei vie sivuttaisvauhtia: kolikko vierii pois eikä jää tapin päälle
const ASKEL := 1.0 / 240.0
const SIIMA_CUT := 0.3
const NAKEE := 0.85  # isäntä huomaa nykäisyn, kun hän katsoo
const FOV := 46.0

const OTTAA := 0.26  # kolikon syöttö: kämmeneltä, raolle, putoaminen (s)
const RAOLLE := 0.6
const INSERT_T := 0.96
const VAIHTO_T := [0.4, 0.55, 0.95, 1.5]  # vaihtokone: raolle, sisään, nuppi väännetty, kupista käteen
const VIPU_T := 0.62

## Kameran rajaukset koneen kehyksessä: silmä ja katseen kohde. Lyönnissä kolikko on n. 35 px ja käsi näkyy laukaisimella.
const RAJAUS := {
	"kone": [Vector3(0.03, 1.4, 1.22), Vector3(0.03, 1.15, 0.18)],
	"syota": [Vector3(0.13, 1.68, 0.76), Vector3(0.15, 1.6, 0.18)],
	"lyo": [Vector3(0.12, 1.48, 0.72), Vector3(0.125, 1.415, 0.18)],
	"siima": [Vector3(0.12, 1.65, 0.82), Vector3(0.14, 1.555, 0.18)],  # raot ja siimaa pitelevä käsi raolla
	"vaihda": [Vector3(0.2, 1.34, 0.76), Vector3(0.24, 1.13, 0.2)],
	"maksa": [Vector3(0.12, 1.14, 0.88), Vector3(0.12, 0.955, 0.18)],
}

const HUUDOT := {
	"alku": [["", "Älä lyö kovaa. Se tykkää hellästä."], ["", "Peukalo kaapin reunaan, niin käsi ei tärise!"], ["isäntä", "Pajatso antaa joskus. Harvoin, mutta joskus."], ["sinikka", "Minun isävainaja löi aina kakkoseen. Ei kannattanu."]],
	"kova": [["", "Raaka peli! Se meni katon kautta."], ["", "Vähemmän voimaa, hyvä ihminen!"], ["", "Tuolla voimalla hakataan halkoja."]],
	"hilja": [["", "Lyö nyt vähän! Sehän vaan valahti."], ["", "Enemmän sormea!"]],
	"ohi": [["", "Voi ei! Reunasta."], ["", "Melkein. Aina se on melkein."], ["", "Samalla voimalla uudestaan, ihan vähän alle."], ["isäntä", "Kiitos, kone kiittää."]],
	"voitto": [["", "No niin! Vivusta ulos!"], ["", "Hyvä! Nyt lopettaa, ku on voitolla. No ei tietenkään."], ["", "Kilahti!"]],
	"iso": [["", "KAKSTOISTA! Kattokaa, kakstoista!"], ["", "Keskelle! Kuka tarjoaa? No sinä!"], ["isäntä", "Ei perhana. Taas pitää täyttää kone."]],
	"vipu": [["", "Vivusta se maksaa! Oikealta, musta pallo."], ["", "Muista vetää vivusta, muuten kone pitää rahat."]],
	"tyhja": [["", "Tyhjää maksoi! Tyypillistä."], ["isäntä", "Putket on tyhjänä. Pelaa ne ensin täyteen."]],
	"tilt": [["isäntä", "Hei! Kädet irti koneesta!"], ["", "Oho. Nyt se kattoo tänne."]],
	"ulos_tilt": [["isäntä", "Kolmas tilt! Ei potkita pajatsoa. Ulos!"]],
	"ulos_siima": [["isäntä", "Siima pajatsossa? Ulos, ja heti!"]],
	"siima": [["", "Mitä sää sille kolikolle teet? No, minä en nähny mitään."], ["", "Odota, että isäntä kääntyy."]],
	"varo": [["", "Nyt se kattoo! Kädet alas!"], ["", "Shh, isäntä!"]],
	"nyt": [["", "Nyt se ei kato. Nyt!"], ["", "Se kääntyi. Vetäse!"]],
	"vaihto": [["", "Vitosella saa viis yritystä."], ["", "Siitä se lähtee. Kohta se on kymppi."]],
	"rahat": [["", "Se oli siinä. Kahvi ois maksanu markan."], ["", "Rahat loppu? Tuttu tunne."]],
}

var kone: Dictionary  # Kone.rakenna
var money := 10.0
var coins := -1  # markan kolikot (kämmen, voittokouru ja vaihtokuppi; osa rahoista); -1 = alussa rahoista
var maarat: Array = Kone.jaa(80)  # 18 kolikkopylvästä
var pot: int:
	get:
		return maarat.reduce(func(a: int, b: int) -> int: return a + b, 0)
	set(v):
		maarat = Kone.jaa(v)
var drunk := 0.0
var siima := false  # repussa on virveli tai onki, eikä siimaa ole tänään käytetty
var siima_used := false
var caught := false  # isäntä heittää ulos
var caught_reason := ""  # "siima" tai "tilt"
var isanta := {}  # {"nimi", "solmu": Node3D}: vahtii siimaa ja kääntyy konetta kohti
var huutelijat: Array = []  # lähellä olevat (main.gd _pajatson_huutelijat)
var testi_alas := -1  # testi: E pohjassa (1), ylhäällä (0), -1 = oikea näppäin

var _coin_state := ""  # "" (ei kolikkoa), "insert", "ready" (lyöntipaikalla), "free" (lentää tai putoaa), "yank" (siimassa ylös raosta)
var _cp := Vector2.ZERO
var _cv := Vector2.ZERO
var _coin_t := 0.0
var _spin := 0.0
var _ohi := false  # rakojen ohi: kolikko putoaa kohti pylväitä
var _sarake := -1  # pylväs, johon kolikko on putoamassa
var _hit_cup := -1
var _hit_t := 0.0
var _kupissa := {}  # raossa näkyvä kolikko: {"i", "t", "c"}
var _putoajat: Array = []  # raosta pylvääseen putoavat: [pylväs, y, vauhti]
var _kassaan: Array = []  # täydestä pylväästä kassaan: [x, y, vauhti]
var _nosto := []  # pylväiden pinojen siirtymä maksun jälkeen (px)
var _nosto_v := []
var _jousi := {}  # tappi -> [jäljellä s, siirtymä px]
var _pending: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 0]  # rakojen voitot, maksetaan maksuvivulla
var _tray := 0  # voittokourun kolikot
var _cup_coins := 0  # vaihtokupin kolikot
var _voitto_yht := 0
var _insert_t := 0.0
var _change_t := -1.0
var _change_paid := false
var _lever_t := -1.0
var _lever_paid := false
var _jono := false  # uusi kolikko heti, kun edellinen on perillä
var _power := 0.0
var _tension := 0.0
var _drawing := false
var _armed := false
var _thumb := false
var _peukalo := 0.0
var _snaifs := 0
var _ring_t := 0.0
var _last: Array = []  # edelliset lyönnit: [voima, tulos]
var _nudge_t := 0.0
var _tilts := 0
var _tied := false
var _yanks := 0
var _yank_cup := -1
var _yank_t := 0.0
var _katsoo := false
var _katse := 0.0  # isännän kääntymä 0..1
var _katse_t := 2.0
var _isanta_y0 := 0.0
var _isanta_p0 := Vector3.ZERO
var _end_t := -1.0
var _techs: Array = []
var _pop_teksti := ""
var _pop_t := 0.0
var _pop_p := Vector3.ZERO
var _pop_vari := Color.WHITE
var _viesti := ""
var _viesti_t := 0.0
var _kilinat := 0.0
var _jaannos := 0.0
var _sparks: Array = []
var _huutelu := Huutelu.new()
var _hud_c: Control
var _kolikko: MeshInstance3D  # pelissä oleva kolikko
var _kadessa_k: MeshInstance3D  # oikean käden kolikko
var _raossa_k: MeshInstance3D
var _lisat: Array = []  # putoavien kolikoiden verkot
var _kouru: Kasa
var _kuppi: Kasa
var _kammen: Kasa
var _siima_m: MeshInstance3D
var _rajaus := "kone"
var _silma := Vector3.ZERO
var _katsekohde := Vector3.ZERO
var _vapaa := Vector2.ZERO  # hiirellä katsominen
var _vapaa_t := 0.0
var _aanet := {}


func _init() -> void:
	tuuli = false
	huojunta = 0.3
	mouse_aims = false
	yaw_center = PI


func _start() -> void:
	huojunta += drunk * 0.6
	if coins < 0:
		coins = int(money) % int(VITONEN)  # taskun pikkuraha: loput ovat vitosia ja seteleitä
	if kone.has("maarat") and (kone.maarat as Array).reduce(func(a: int, b: int) -> int: return a + b, 0) == pot:
		maarat = (kone.maarat as Array).duplicate()  # sama kone, samat pinot
	_nosto.resize(Kone.SARAKKEITA)
	_nosto.fill(0.0)
	_nosto_v = _nosto.duplicate()
	_set_crosshair(false)
	_omat = OmaKadet.new(self)
	_omat.siirto = Vector3(0, 0.0, -0.13)  # hartiat silmän etupuolella: käsi yltää kylkeen ja kaapin päälle
	_silma = RAJAUS.kone[0]
	_katsekohde = RAJAUS.kone[1]
	eye = _silma
	_kolikko = _uusi_kolikko(true)
	_kadessa_k = _uusi_kolikko(true)
	_raossa_k = _uusi_kolikko(true)
	_kouru = _uusi_kasa(Kone.KOURU, Kone.KOURU_Y, 90)
	_kuppi = _uusi_kasa(Rect2(Kone.KUPPI.x - 0.0125, Kone.ZE + 0.0045, 0.025, 0.026), Kone.KUPPI.y - 0.006, 12)
	_kammen = _uusi_kasa(Rect2(-0.018, -0.03, 0.05, 0.05), 0.0125, 24)  # kämmenen pinta: --osa=hae --ote=kammen
	_siima_m = MeshInstance3D.new()
	_siima_m.mesh = ImmediateMesh.new()
	_siima_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_siima_m)
	for k: String in ["tappi", "lauta", "pino", "kouru", "isku", "vipu", "rako"]:
		_aanet[k] = _aani(k)
	_task.add_theme_font_size_override("font_size", 22)
	_task.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	_task.offset_top = 10
	_task.offset_bottom = 42
	_hud_c = Control.new()
	_hud_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_c.draw.connect(_piirra_hud)
	_layer.add_child(_hud_c)
	_layer.move_child(_hud_c, 0)
	comment.connect(func(t: String) -> void: _sano(t))
	_huutelu.huudettu.connect(func(nimi: String, rivi: String) -> void: huuto.emit(nimi, rivi))
	if isanta.has("solmu"):
		_isanta_y0 = (isanta.solmu as Node3D).rotation.y
		_isanta_p0 = (isanta.solmu as Node3D).position
	# Baarin valot ovat katossa pelaajan takana: himmeä lisävalo laudalle ja käsille ilman varjoa.
	var valo := OmniLight3D.new()
	valo.position = Vector3(0.15, 1.72, 0.95)
	valo.light_color = Color(1.0, 0.9, 0.76)
	valo.light_energy = 0.4
	valo.light_specular = 0.0
	valo.omni_range = 1.8
	add_child(valo)
	_nayta(0.0)
	_huuda("alku", 0.8)


func _uusi_kolikko(tarkka: bool) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Kone.kolikko(tarkka)
	m.visible = false
	add_child(m)
	return m


func _uusi_kasa(a: Rect2, y: float, enint: int) -> Kasa:
	var k := Kasa.new()
	add_child(k)
	k.aseta(a, y, Kone.kolikko(true), Kone.KOLIKKO_R, Kone.KOLIKKO_T, enint)
	return k


func _cleanup() -> void:
	kone.maarat = maarat.duplicate()
	Kone.pylvaat(kone.pylvaat, maarat)
	for i in SLOTS.size() * 2:
		Kone.jousi(kone.jouset, i, Vector2.ZERO)
	(kone.iskuri as Node3D).position = Kone.ISKURI
	(kone.vipu as Node3D).rotation = Vector3.ZERO
	(kone.nuppi as Node3D).rotation = Vector3.ZERO
	(kone.lappa as Node3D).rotation = Vector3.ZERO
	(kone.kieleke as Node3D).position.z = Kone.ZL
	if isanta.has("solmu") and is_instance_valid(isanta.solmu):
		(isanta.solmu as Node3D).rotation.y = _isanta_y0
		(isanta.solmu as Node3D).position = _isanta_p0


## Lopetus: kourussa ja matkalla olevat voitot ja lyömätön kolikko taskuun.
func _quit() -> void:
	if _done:
		return
	money += _kouru.matkalla()  # ei ansio: uhkapeli (pelin oma kassa); kouruun matkalla olevat voitot
	for i in SLOTS.size():  # maksamatta jääneet raot: pelaaja muistaa vetää vivusta lähtiessään
		for c: int in _ota_pylvaista(i, _pending[i]):
			money += 1.0  # ei ansio: uhkapeli (pelin oma kassa)
		_pending[i] = 0
	if _coin_state in ["ready", "insert"]:
		money += PRICE  # ei ansio: uhkapeli (pelin oma kassa); lyömätön kolikko takaisin
	elif _coin_state != "" and not caught:
		_lisaa(_sarake if _sarake >= 0 else _lahin_sarake(_cp.x))
	_coin_state = ""
	super()


func _finish() -> void:
	_quit()


func _can_quit() -> bool:
	return _end_t < 0.0


# --- Syöte --------------------------------------------------------------------------------------------------------------

func _mouse_moved(rel: Vector2) -> void:
	_vapaa = Vector2(clampf(_vapaa.x - rel.x, -0.5, 1.5), clampf(_vapaa.y - rel.y, -0.45, 0.35))
	_vapaa_t = 1.2


func _painettu() -> bool:
	if testi_alas >= 0:
		return testi_alas == 1
	return Input.is_action_pressed("interact") or (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)


func _varattu() -> bool:
	return _change_t >= 0.0 or _lever_t >= 0.0 or _end_t >= 0.0


func _action() -> void:
	if _end_t >= 0.0 or _coin_state in ["insert", "ready", "yank"]:
		return
	if _coin_state == "free" or _varattu():
		_jono = coins > 0 and (_ohi or _varattu())
		return
	if coins < 1 or money < PRICE:
		if money - coins >= VITONEN - 0.001:
			comment.emit("Ei markan kolikoita. Vitonen vaihtokoneeseen ja nupista väännetään.")
			_change()
		else:
			comment.emit("Rahat loppu. Pajatso ei anna velaksi.")
			_huuda("rahat")
		return
	_insert()


func _alt_action() -> void:
	if _end_t < 0.0 and (siima or _yank_cup >= 0):
		_siima_key()


func _tech(id: String, text: String) -> void:
	if not id in _techs:
		_techs.append(id)
		comment.emit(text)


## Markan kolikko kämmeneltä, kourusta tai vaihtokupista kaapin päällä olevaan rakoon.
func _insert() -> void:
	money -= PRICE
	if coins > 0:
		coins -= 1
		if coins < _tray + _cup_coins:  # kämmen on tyhjä: kahmaistaan kourusta tai kupista
			var n := mini(_tray, 12)
			_tray -= n
			_kouru.poista(n)
			_cup_coins = 0
			_kuppi.tayta(0)
	_yank_cup = -1  # edellinen siimakolikko jää koneeseen
	_coin_state = "insert"
	_insert_t = 0.0
	_jono = false
	_tension = 0.0
	_power = 0.0
	_drawing = false
	_armed = false
	_snaifs = 0
	_coin_t = 0.0
	_ohi = false
	_sarake = -1
	_cp = Vector2(LAUNCH.x, -177.0)


## Kyljen laukaisin: E pohjassa jännittää sormea, irrotus lyö. Peukalotuki poistaa tärinän, snaiffaus jarruttaa.
func _striker(delta: float) -> void:
	_ring_t = maxf(0.0, _ring_t - delta)
	_nudge_t = maxf(0.0, _nudge_t - delta)
	_thumb = _coin_state == "ready" and Input.is_action_pressed("jump")
	_peukalo = move_toward(_peukalo, 1.0 if _thumb else 0.0, delta * 6.0)
	if Input.is_action_just_pressed("right"):
		_change()
	if Input.is_action_just_pressed("forward"):
		_collect()
	if _coin_state == "free" and not _ohi and Input.is_action_just_pressed("kick"):
		_nudge()
	if _coin_state == "insert":
		_insert_t += delta
		if _insert_t >= INSERT_T:
			_coin_state = "ready"
			_cp = LAUNCH
			_soi("lauta", -14.0, 1.15)
		return
	if _coin_state != "ready":
		return
	var held := _painettu()
	if not held:
		_armed = true  # syöttävä E päästetty: seuraava painallus jännittää
	if held and _armed:
		_drawing = true
		_tension = minf(1.0, _tension + delta * (TENSION_THUMB if _thumb else TENSION_RATE) * (1.0 + drunk * 0.3))
		if Input.is_action_just_pressed("back"):
			_tension = maxf(0.0, _tension - SNAIF_STEP)
			_snaifs += 1
			Sfx.play("cloth", -18.0, 2.4)
	var amp := TREMOR_THUMB + drunk * 0.03 if _thumb else TREMOR + drunk * 0.1
	_power = clampf(_tension + (sin(_t * 13.0) + 0.6 * sin(_t * 7.1 + 1.3)) * amp / 1.6, 0.0, 1.0) if _drawing else 0.0
	if _drawing and not held:
		_flick()


func _flick() -> void:
	_ring_t = 0.3
	_drawing = false
	_soi("isku", -5.0, 0.9 + 0.2 * _power)
	if _tension > 0.9:
		_tech("voima", "Voimalyönti: kova isku vie kolikon laidan rakoihin.")
		_huuda("kova", 0.5)
	elif _thumb:
		_tech("peukalo", "Peukalo kaapin reunassa: käsi ei tärise, lyönti toistuu samanlaisena.")
	elif _snaifs > 0:
		_tech("snaiffi", "Snaiffaus: sormi saattoi rengasta ja jarrutti iskua.")
	elif _tension < 0.15:
		_huuda("hilja", 0.5)
	_last.append([_power, "ohi"])
	if _last.size() > 5:
		_last.pop_front()
	_launch(_power)


## Lyönti voimalla p (0..1): sormi ei lyö koskaan täsmälleen samoin.
func _launch(p: float, spread := FINGER) -> void:
	_coin_state = "free"
	_ohi = false
	_sarake = -1
	_cp = LAUNCH
	var v := lerpf(V_MIN, V_MAX, p) * randf_range(1.0 - spread, 1.0 + spread) * (1.0 + randf_range(-0.04, 0.04) * drunk)
	var ang := LAUNCH_ANG + randf_range(-0.03, 0.03)
	_cv = Vector2(-cos(ang), -sin(ang)) * v
	_coin_t = 0.0


## Vaihtokone: vitonen rakoon, nupista väännetään ja viisi markkaa kilahtaa kuppiin (rahat eivät muutu, vain kolikoiksi).
func _change() -> void:
	if _varattu() or not (_coin_state in ["", "ready"]):
		return
	if money - coins < VITONEN - 0.001:
		comment.emit("Kukkarossa ei ole vitosta vaihdettavaksi.")
		return
	_change_t = 0.0
	_change_paid = false


func _change_step(delta: float) -> void:
	if _change_t < 0.0:
		return
	var ed := _change_t
	_change_t += delta
	if ed < VAIHTO_T[1] and _change_t >= VAIHTO_T[1]:
		_soi("rako", -6.0, 0.8)
	if not _change_paid and _change_t >= VAIHTO_T[2]:
		_change_paid = true
		_soi("vipu", -9.0, 1.4)
		for k in int(VITONEN):
			_kuppi.pudota(Vector3(Kone.KUPPI.x, Kone.KUPPI.y + 0.03, Kone.ZE + 0.016), k * 0.07)
		coins += int(VITONEN)
		_cup_coins += int(VITONEN)
		_tech("vaihto", "Vitonen vaihtokoneeseen ja nupista: viisi markkaa kuppiin.")
		_huuda("vaihto", 0.4)
	if _change_t >= VAIHTO_T[3]:
		_change_t = -1.0
		_cup_coins = 0
		_kuppi.tayta(0)
		_soi("pino", -8.0, 0.9)
		if _jono:
			_action()


## Tönäisy kylkeen lennon aikana: tapin jousi vaimenee hetkeksi, mutta hälytin voi laueta. Kolmas tilt = ulos.
func _nudge() -> void:
	_shake = 1.0
	Sfx.play("punch", -10.0, 1.3)
	if randf() < TILT_CHANCE + 0.1 * _tilts:
		_tilts += 1
		_tied = false
		_ohi = true  # kone kuollut tältä lyönniltä: kolikko putoaa pylvääseen
		_cp.y = maxf(_cp.y, BAND_Y + 60.0)
		Sfx.palaute("virhe")
		_pop("TILT", Vector3(0, 1.3, Kone.ZG), Color(1.0, 0.35, 0.2))
		if _tilts >= 3:
			caught = true
			caught_reason = "tilt"
			_end_t = 3.0
			_ulos("ulos_tilt", "%s: \"Kolmas tilt! Ei potkita pajatsoa. Ulos!\"" % _isannan_nimi())
		else:
			comment.emit("TILT! Tärinähälytin laukesi, eikä tämä kolikko voita.")
			_huuda("tilt", 1.0, true)
		return
	_nudge_t = 0.4
	comment.emit("Tönäisy kylkeen: tapin jousi vaimeni hetkeksi.")


func _ulos(laji: String, kerronta: String) -> void:
	_viesti_t = 0.0
	_katsoo = true
	_isanta_viereen()
	_huuda(laji, 1.0, true, true)
	if not _huutelu.nakyy():
		comment.emit(kerronta)


# --- Siima --------------------------------------------------------------------------------------------------------------

func _siima_key() -> void:
	if _yank_cup >= 0 and _coin_state == "":
		_yank()
		return
	if not (_coin_state in ["", "ready"]) or _tied or _varattu():
		return
	if not siima or siima_used:
		comment.emit("Siima on jo käytetty tänään.")
		return
	_tied = true
	siima_used = true
	_katse_t = 2.5
	Sfx.play("cloth", -8.0, 1.6)
	comment.emit("Siima kolikossa. Kun se menee rakoon, nykäise se ylös, kun %s ei katso." % _isannan_nimi().to_lower())
	_huuda("siima", 0.7)


## Isäntä vilkuilee konetta vuorotellen, kun siima on kolikossa. Kääntyminen näkyy ennen kuin hän näkee mitään.
func _isanta(delta: float) -> void:
	if _end_t < 0.0:
		if not _tied and _yank_cup < 0:
			_katsoo = false
		else:
			_katse_t -= delta
			if _katse_t <= 0.0:
				_katsoo = not _katsoo
				_katse_t = randf_range(1.4, 2.6) if _katsoo else randf_range(1.8, 3.6)
				_huuda("varo" if _katsoo else "nyt", 0.6)
	_katse = move_toward(_katse, 1.0 if _katsoo else 0.0, delta * 2.6)
	if isanta.has("solmu") and is_instance_valid(isanta.solmu):
		var n: Node3D = isanta.solmu
		var d: Vector3 = (n.get_parent() as Node3D).global_transform.affine_inverse() * to_global(eye) - n.position
		n.rotation.y = lerp_angle(_isanta_y0, B.yaw_to(d), smoothstep(0.0, 1.0, _katse))


## Kiinni jäi: isäntä on tullut huomaamatta koneen viereen (kuvan ulkopuolella, ennen kuin katse kääntyy häneen). Ensimmäinen vapaa
## paikka, johon on koneelta esteetön näkymä; jos sellaista ei ole, hän huutaa paikaltaan.
const VIERESSA := [Vector3(-1.75, 0, 1.3), Vector3(1.75, 0, 1.3), Vector3(-1.7, 0, 1.9), Vector3(1.7, 0, 1.9), Vector3(0.7, 0, 3.0)]
func _isanta_viereen() -> void:
	if not isanta.has("solmu") or not is_instance_valid(isanta.solmu):
		return
	var tila := get_world_3d().direct_space_state
	var muoto := CapsuleShape3D.new()
	muoto.radius = 0.32
	muoto.height = 1.6
	for q: Vector3 in VIERESSA:
		var h := PhysicsShapeQueryParameters3D.new()
		h.shape = muoto
		h.transform = Transform3D(Basis(), to_global(q + Vector3(0, 1.0, 0)))
		var sade := PhysicsRayQueryParameters3D.create(to_global(RAJAUS.kone[0]), to_global(q + Vector3(0, 1.45, 0)))
		if tila.intersect_shape(h, 1).is_empty() and tila.intersect_ray(sade).is_empty():
			(isanta.solmu as Node3D).global_position = to_global(q)
			_katse = 1.0  # kasvot pelaajaan (_isanta)
			return


func _isannan_nimi() -> String:
	return str(isanta.get("nimi", "Isäntä"))


func nakee() -> bool:
	return _katse > 0.55


func _yank() -> void:
	_yanks += 1
	var seen := NAKEE if nakee() else 0.03 + 0.03 * (_yanks - 1) + drunk * 0.1
	var r := randf()
	if r < seen:
		caught = true
		caught_reason = "siima"
		_tied = false
		_yank_cup = -1
		_end_t = 3.0
		Sfx.palaute("havio")
		_ulos("ulos_siima", "%s: \"Siima pajatsossa? Ulos, ja heti!\"" % _isannan_nimi())
		return
	if r < seen + (1.0 - seen) * SIIMA_CUT:
		_tied = false
		_yank_cup = -1
		_soi("isku", -4.0, 1.7)
		comment.emit("Naps! Siimaleikkuri katkaisi siiman. Kolikko jäi koneeseen.")
		return
	var c := _yank_cup * 2 if maarat[_yank_cup * 2] >= maarat[_yank_cup * 2 + 1] else _yank_cup * 2 + 1
	maarat[c] = maxi(0, maarat[c] - 1)  # kolikko nousee raosta takaisin ylös
	_putoajat = _putoajat.filter(func(q: Array) -> bool: return q[0] != c)
	_kupissa = {}
	_cp = Vector2(SLOTS[_yank_cup], BAND_Y + 30.0)
	_cv = Vector2.ZERO
	_coin_state = "yank"
	_ohi = false
	_sarake = -1
	_coin_t = 0.0
	_yank_t = 0.0
	_yank_cup = -1
	Sfx.play("whoosh", -14.0, 2.2)


# --- Kolikon rata -------------------------------------------------------------------------------------------------------

func _coin_step(dt: float) -> void:
	if _coin_state in ["", "ready", "insert"]:
		return
	_coin_t += dt
	_spin += dt * _cv.x * 0.06
	if _coin_state == "yank":  # siimassa ylös raosta ja takaisin alas tappien väliin
		_yank_t += dt
		_cp.y -= 260.0 * dt
		if _yank_t >= 0.25:
			_coin_state = "free"
			_cv = Vector2(0, 30)
		return
	_cv.y += G * dt
	if _sarake >= 0:
		_pylvaassa(dt)
		return
	_cp += _cv * dt
	if _cp.y < COIN_R:
		_cp.y = COIN_R
		_cv.y = absf(_cv.y) * 0.4
		_kilahda("lauta", absf(_cv.y) * 2.0)
	if _cp.x < COIN_R:
		_cp.x = COIN_R
		_cv.x = absf(_cv.x) * 0.45
		_kilahda("lauta", absf(_cv.x) + 100.0)
	if _cp.x > BW - COIN_R:
		_cp.x = BW - COIN_R
		_cv.x = -absf(_cv.x) * 0.45
	if _cp.y < BAND_Y + 20.0:
		# Jousitapit: jousi ottaa hiljaisen ja vinon osuman vastaan, ja kolikko putoaa tapin viereen; kova osuma kimpoaa, ja jäykkä
		# jousi ponnauttaa kovemmin (keskellä jäykin).
		for i in SLOTS.size() * 2:
			var k: float = STIFF[i / 2]
			var vn := _tappi(Kone.tappi(i), COIN_R + Kone.PIN_R, k, true)
			if vn > 0.0:
				_jousi[i] = [0.25, -(_cp - Kone.tappi(i)).normalized() * minf(vn / 90.0, 4.0)]
		for g: Vector2 in Kone.GUIDES:
			_tappi(g, COIN_R + Kone.PIN_R + 1.0, 0.0, false)
	if not _ohi and _cp.y > BAND_Y + 12.0:
		for i in SLOTS.size():
			if absf(_cp.x - SLOTS[i]) < 14.0:
				_cup(i)
				return
		_lost()
		if _coin_state != "free":
			return
	for j: Array in Kone.janat():
		_jana(j)
	if (_ohi and _cp.y > Kone.PYLVAS_Y) or _coin_t > 12.0:
		_sarake = _lahin_sarake(_cp.x)
		_cv = Vector2(0, clampf(_cv.y, 60.0, 300.0))


## Pyöreä tappi: palauttaa osuman normaalinopeuden (0 = ei osumaa).
func _tappi(pin: Vector2, md: float, k: float, jousi: bool) -> float:
	var d := _cp - pin
	var dist := d.length()
	if dist >= md or dist < 0.001:
		return 0.0
	var nrm := d / dist
	_cp = pin + nrm * md
	var vn := _cv.dot(nrm)
	if vn >= 0.0:
		return 0.0
	var sivu := _cv - nrm * vn
	if vn > -LEPOKOSKETUS:
		_cv = sivu
		return 0.0
	if not jousi:
		_cv = sivu * 0.9 - nrm * vn * 0.5
	elif -vn < (DIE_SOFT * (1.0 - k) + DIE_MIN) * (1.8 if _nudge_t > 0.0 else 1.0):
		_cv = sivu * 0.15 - nrm * vn * 0.05  # jousi söi vauhdin
	else:
		_cv = sivu * 0.9 - nrm * vn * (0.55 + 0.4 * k)
	_kilahda("tappi", -vn)
	return -vn


func _jana(j: Array) -> void:
	var a: Vector2 = j[0]
	var b: Vector2 = j[1]
	var md: float = COIN_R + float(j[2])
	if _cp.y < minf(a.y, b.y) - md or _cp.y > maxf(a.y, b.y) + md or _cp.x < minf(a.x, b.x) - md or _cp.x > maxf(a.x, b.x) + md:
		return
	var c := Geometry2D.get_closest_point_to_segment(_cp, a, b)
	var d := _cp - c
	var dist := d.length()
	if dist >= md or dist < 0.001:
		return
	var nrm := d / dist
	_cp = c + nrm * md
	var vn := _cv.dot(nrm)
	if vn < 0.0:
		var e: float = 0.0 if vn > -25.0 else float(j[3])
		_cv = (_cv - nrm * vn) * float(j[4]) - nrm * vn * e
		_kilahda("lauta", -vn)


func _lahin_sarake(x: float) -> int:
	return clampi(roundi((x - Kone.SARAKE0) / Kone.SARAKE_DX), 0, Kone.SARAKKEITA - 1)


## Pylväässä: kolikko putoaa väliseinien välissä pinon päälle. Täydestä pylväästä se menee kassaan.
func _pylvaassa(dt: float) -> void:
	_cp.x = lerpf(_cp.x, Kone.pinossa(_sarake, 0).x, 1.0 - exp(-18.0 * dt))
	_cp.y += _cv.y * dt
	var tayna: bool = maarat[_sarake] >= Kone.SARAKE_MAX
	var y := Kone.pinossa(_sarake, _nakyva(_sarake)).y - float(_nosto[_sarake])
	if _cp.y >= y:
		_coin_state = ""
		if tayna:
			_kassaan.append([_cp.x, y, 0.0])
			_soi("vipu", -18.0, 1.9)
		else:
			maarat[_sarake] += 1
			_soi("pino", -9.0, randf_range(0.95, 1.1))
		_sarake = -1
		_perilla()


func _perilla() -> void:
	if _jono:
		_jono = false
		_action()


func _nakyva(c: int) -> int:
	return maxi(0, int(maarat[c]) - _putoajat.filter(func(q: Array) -> bool: return q[0] == c).size() - (1 if _kupissa.get("c", -1) == c else 0))


func _kilahda(laji: String, vauhti: float) -> void:
	if vauhti > 45.0 and _kilinat <= 0.0:
		_kilinat = 0.035
		_soi(laji, -24.0 + minf(vauhti / 22.0, 17.0), randf_range(0.94, 1.08))


func _lisaa(c: int) -> int:
	if maarat[c] < Kone.SARAKE_MAX:
		maarat[c] += 1
	return c


## Kolikko rakoon: se putoaa oman raon pylvääseen, ja voitto (R = panos takaisin) maksetaan maksuvivulla.
func _cup(i: int) -> void:
	_coin_state = ""
	_hit_cup = i
	_hit_t = 1.2
	var c := i * 2 if maarat[i * 2] <= maarat[i * 2 + 1] else i * 2 + 1
	if maarat[c] < Kone.SARAKE_MAX:
		maarat[c] += 1
		_kupissa = {"i": i, "t": 0.0, "c": c}
	else:
		_kupissa = {"i": i, "t": 0.0, "c": -1}
	_pending[i] += maxi(PRIZES[i], 1)
	if not _last.is_empty():
		_last[-1][1] = "R" if PRIZES[i] == 0 else str(PRIZES[i])
	var at := Kone.p(Vector2(SLOTS[i], BAND_Y + 125.0), Kone.ZG)
	_soi("rako", -4.0, 1.0)
	var w := _nappi("forward")
	if PRIZES[i] == 0:
		_pop("R", at, Color(1, 0.95, 0.85))
		comment.emit("R: panos takaisin maksuvivusta (%s)." % w)
	elif PRIZES[i] >= 12:
		_pop("12 mk!", at, Color(1.0, 0.82, 0.2))
		Sfx.palaute("voitto")
		comment.emit("KAKSITOISTA! Maksuvivusta (%s) kouruun." % w)
		_huuda("iso", 1.0, true)
		_kipinoi(at, 22)
	else:
		_pop("%d mk" % PRIZES[i], at, Color(1.0, 0.82, 0.2))
		Sfx.palaute("onnistuminen")
		comment.emit("Osui! Maksuvivusta (%s) voitto kouruun." % w)
		_huuda("voitto", 0.5)
		_kipinoi(at, 8)
	if _tied:
		_yank_cup = i
		comment.emit("Siimakolikko raossa! Nykäise (%s), kun %s ei katso." % [_nappi("bell"), _isannan_nimi().to_lower()])


func _pending_total() -> int:
	return _pending.reduce(func(a: int, b: int) -> int: return a + b, 0)


## n kolikkoa raon i omista pylväistä ja niiden loputtua viereisistä. Palauttaa pylväät, joista kolikot lähtivät.
func _ota_pylvaista(i: int, n: int) -> Array:
	var out := []
	for ryhma: Array in [[i], [i - 1, i + 1]]:
		var sarakkeet := []
		for g: int in ryhma:
			if g >= 0 and g < SLOTS.size():
				sarakkeet.append_array([g * 2, g * 2 + 1])
		while out.size() < n:
			var c := -1
			for s: int in sarakkeet:
				if maarat[s] > 0 and (c < 0 or maarat[s] > maarat[c]):
					c = s
			if c < 0:
				break
			maarat[c] -= 1
			out.append(c)
	return out


## Maksuvipu: luisti työntää voiton pylväiden alapäästä kouruun, ja pinot valahtavat alas.
func _collect() -> void:
	if _pending_total() == 0 or _varattu():
		return
	_lever_t = 0.0
	_lever_paid = false


func _lever_step(delta: float) -> void:
	if _lever_t < 0.0:
		return
	_lever_t += delta
	if not _lever_paid and _lever_t >= VIPU_T * 0.6:
		_lever_paid = true
		_maksa()
	if _lever_t >= VIPU_T + 0.25:
		_lever_t = -1.0
		if _jono:
			_action()


func _maksa() -> void:
	_soi("vipu", -3.0, 1.0)
	_viesti_t = 0.0  # kehotus vetää vivusta on täytetty
	_putoajat.clear()  # rakoon juuri mennyt kolikko ehti pinoon
	_kupissa = {}
	var paid := 0
	var want := _pending_total()
	for i in SLOTS.size():
		var otetut := _ota_pylvaista(i, _pending[i])
		for c: int in otetut:
			_nosto[c] += Kone.PINO
			_kouru.pudota(Vector3(clampf(Kone.p(Kone.pinossa(c, 0)).x, -0.15, 0.15), 0.782, 0.152), 0.12 + paid * 0.065)
			paid += 1
		_pending[i] = 0
	_voitto_yht += paid
	_yank_cup = _yank_cup if _tied else -1
	_pop("+%d mk" % paid if paid > 0 else "TYHJÄÄ!", Vector3(0, 0.9, Kone.ZE), Color(1.0, 0.82, 0.2))
	if paid == 0:
		comment.emit("Putket olivat tyhjät: kone maksoi tyhjää.")
		_huuda("tyhja", 1.0, true)
	elif paid < want:
		comment.emit("Putket loppuivat kesken: kone maksoi vain %d mk." % paid)
		_huuda("tyhja", 0.8)


## Ohi rakojen: kolikko jatkaa ohjaimia alas pylvääseen. Siimakolikko vedetään takaisin käteen.
func _lost() -> void:
	_ohi = true
	if _tied:
		_coin_state = ""
		money += PRICE  # ei ansio: uhkapeli (pelin oma kassa)
		coins += 1
		Sfx.play("cloth", -10.0, 1.8)
		comment.emit("Ohi, mutta siimalla kolikko nousi takaisin käteen.")
		return
	if randi() % 4 == 0:
		_huuda("ohi", 0.7)


# --- Ruudun askel -------------------------------------------------------------------------------------------------------

func _tick(delta: float) -> void:
	_viesti_t = maxf(0.0, _viesti_t - delta)
	_pop_t = maxf(0.0, _pop_t - delta)
	_hit_t = maxf(0.0, _hit_t - delta)
	_kilinat -= delta
	_huutelu.askel(delta)
	MG.sparks_step(_sparks, delta)
	if _end_t >= 0.0:
		_end_t -= delta
		if _end_t < 0.0:
			_quit()
			return
	else:
		_striker(delta)
	_change_step(delta)
	_lever_step(delta)
	_isanta(delta)
	_jaannos = minf(_jaannos + delta, 0.1)
	while _jaannos >= ASKEL:
		_jaannos -= ASKEL
		_coin_step(ASKEL)
		_pinot(ASKEL)
	var n := _kouru.askel(delta)
	if n > 0:
		_tray += n
		coins += n
		money += n  # ei ansio: uhkapeli (pelin oma kassa)
		_soi("kouru", -5.0, randf_range(0.9, 1.15))
	if _kuppi.askel(delta) > 0:
		_soi("kouru", -9.0, randf_range(1.2, 1.4))
	if _pending_total() > 0 and _coin_state == "" and not _varattu() and _hit_t <= 0.0 and _huutelu.ika > 9.0:
		_huuda("vipu", 0.02)
	_nayta(delta)
	_kadet(delta)
	_ohje()
	_hud_c.queue_redraw()


## Pinojen valahdus, raosta putoavat ja kassaan menevät kolikot.
func _pinot(dt: float) -> void:
	for c in Kone.SARAKKEITA:
		if _nosto[c] > 0.0:
			_nosto_v[c] += G * dt
			_nosto[c] -= float(_nosto_v[c]) * dt
			if _nosto[c] <= 0.0:
				if _nosto_v[c] > 80.0:
					_soi("pino", -13.0, randf_range(0.8, 1.0))
				_nosto[c] = 0.0
				_nosto_v[c] = 0.0
	if not _kupissa.is_empty():
		_kupissa.t += dt
		if _kupissa.t > 0.5:
			if int(_kupissa.c) >= 0:
				_putoajat.append([_kupissa.c, 345.0, 40.0])
			_kupissa = {}
	for q: Array in _putoajat:
		q[2] += G * dt
		q[1] += q[2] * dt
	for i in range(_putoajat.size() - 1, -1, -1):
		var q: Array = _putoajat[i]
		if q[1] >= Kone.pinossa(q[0], _nakyva(q[0])).y - float(_nosto[q[0]]):
			_putoajat.remove_at(i)
			_soi("pino", -9.0, randf_range(0.95, 1.1))
	for q: Array in _kassaan:
		q[2] += G * dt
		q[1] += q[2] * dt
	_kassaan = _kassaan.filter(func(q: Array) -> bool: return q[1] < Kone.POHJA_Y + 14.0)


## Koneen osat ja kolikot pelin tilan mukaan.
func _nayta(delta: float) -> void:
	var nakyvat := []
	for c in Kone.SARAKKEITA:
		nakyvat.append(_nakyva(c))
	Kone.pylvaat(kone.pylvaat, nakyvat, _nosto)
	for i: int in _jousi.keys():
		_jousi[i][0] -= delta
		var u: float = maxf(_jousi[i][0], 0.0) / 0.25
		Kone.jousi(kone.jouset, i, _jousi[i][1] * u * cos((1.0 - u) * 26.0))
		if _jousi[i][0] <= 0.0:
			_jousi.erase(i)
	(kone.iskuri as Node3D).position.x = Kone.ISKURI.x - 0.01 * _isku()
	(kone.kieleke as Node3D).position.z = move_toward((kone.kieleke as Node3D).position.z, Kone.ZL - (0.0145 if _coin_state in ["free", "yank"] else 0.0), delta * 0.4)
	var l := clampf(_lever_t / VIPU_T, 0.0, 1.0) if _lever_t >= 0.0 else 0.0
	(kone.vipu as Node3D).rotation.z = -0.62 * _vipukaari(l)
	var v := smoothstep(VAIHTO_T[1] + 0.08, VAIHTO_T[2], _change_t) - smoothstep(VAIHTO_T[2] + 0.1, VAIHTO_T[2] + 0.3, _change_t) if _change_t >= 0.0 else 0.0
	(kone.nuppi as Node3D).rotation.z = -1.1 * v
	var lappa := 0.0
	_kolikko.visible = _coin_state in ["ready", "free", "yank"]
	var q := _cp
	var z := Kone.ZK
	if _coin_state == "insert" and _insert_t > RAOLLE:
		var u := (_insert_t - RAOLLE) / (INSERT_T - RAOLLE)
		q = Vector2(LAUNCH.x, lerpf(-172.0, LAUNCH.y, u * u))
		_kolikko.visible = q.y < -140.0 or q.y > -12.0
		lappa = smoothstep(30.0, 62.0, q.y) * (1.0 - smoothstep(96.0, 118.0, q.y))
	(kone.lappa as Node3D).rotation.z = lerpf((kone.lappa as Node3D).rotation.z, -1.0 * lappa, 1.0 - exp(-40.0 * delta))
	_kolikko.transform = Transform3D(Kone.pystyssa(-_spin), Kone.p(q, z))
	_raossa_k.visible = not _kupissa.is_empty()
	if _raossa_k.visible:
		var u: float = _kupissa.t
		var pohja := Kone.RAKO_ALA - COIN_R - 2.0
		var y := minf(BAND_Y + 12.0 + 0.5 * G * u * u, pohja) + 26.0 * smoothstep(0.3, 0.5, u)
		_raossa_k.transform = Transform3D(Kone.pystyssa(0.3), Kone.p(Vector2(SLOTS[_kupissa.i], y), Kone.ZL + 0.0075 - 0.012 * smoothstep(0.28, 0.4, u)))
	var lisat := _putoajat.map(func(a: Array) -> Vector2: return Vector2(Kone.pinossa(a[0], 0).x, a[1])) + _kassaan.map(func(a: Array) -> Vector2: return Vector2(a[0], a[1]))
	while _lisat.size() < lisat.size():
		_lisat.append(_uusi_kolikko(false))
	for i in _lisat.size():
		_lisat[i].visible = i < lisat.size()
		if i < lisat.size():
			_lisat[i].transform = Transform3D(Kone.pystyssa(0.4 * i), Kone.p(lisat[i], Kone.ZK - (0.012 if lisat[i].y > Kone.POHJA_Y - 8.0 else 0.0)))
	_siimapiirto()


static func _vipukaari(u: float) -> float:
	return smoothstep(0.35, 0.62, u) * (1.0 - smoothstep(0.75, 1.0, u))


## Iskun vaihe 0..1: rengas sisään ja takaisin.
func _isku() -> float:
	var u := 1.0 - _ring_t / 0.3
	return smoothstep(0.0, 0.16, u) * (1.0 - smoothstep(0.35, 0.9, u)) if _ring_t > 0.0 else 0.0


func _siimapiirto() -> void:
	var im: ImmediateMesh = _siima_m.mesh
	im.clear_surfaces()
	if not _tied or (_coin_state in ["", "insert"] and _yank_cup < 0):
		return
	var loppu := _kolikko.position if _coin_state != "" else Kone.p(Vector2(SLOTS[_yank_cup], BAND_Y + 30.0), Kone.ZL + 0.004)
	var alku := Kone.RAKO_YLA + Vector3(0, 0.012, 0)
	var valissa := Kone.p(Vector2(LAUNCH.x, 20), Kone.ZK + 0.006)
	var m := Kone._tavallinen("siima", Color(0.8, 0.88, 0.92), 0.3)
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, m)
	var pts := []
	for k in 5:
		pts.append(_siiman_kasi().lerp(alku, k / 4.0) - Vector3(0, 0.02 * sin(k / 4.0 * PI), 0))
	for k in range(1, 15):
		var u := k / 14.0
		pts.append(valissa.lerp(loppu, u) - Vector3(0, 0.02 * sin(u * PI), -0.004 * sin(u * PI)))
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] as Vector3) - pts[maxi(i - 1, 0)]
		var s := Vector3(-d.y, d.x, 0).normalized() * 0.0004
		im.surface_set_normal(Vector3.BACK)
		im.surface_add_vertex(pts[i] + s)
		im.surface_set_normal(Vector3.BACK)
		im.surface_add_vertex(pts[i] - s)
	im.surface_end()


## Käsi, joka pitää siimasta raon edessä kaapin yläreunalla; nykäisyssä se nousee ja vetää itseään kohti.
func _siiman_kasi() -> Vector3:
	var u := sin(clampf(_yank_t / 0.25, 0.0, 1.0) * PI) if _coin_state == "yank" else 0.0
	return Kone.RAKO_YLA + Vector3(0.015, -0.036 + 0.045 * u, 0.125 + 0.03 * u)


# --- Kamera ---------------------------------------------------------------------------------------------------------------

func _update_camera(delta: float) -> void:
	var r := _kuvakulma()
	var u := 1.0 - exp(-5.0 * delta)
	_silma = _silma.lerp(r[0], u)
	_katsekohde = _katsekohde.lerp(r[1], u)
	eye = _silma
	var a := _aim_to(_katsekohde)
	_vapaa_t -= delta
	if _vapaa_t <= 0.0:
		_vapaa *= exp(-3.0 * delta)
	if _end_t >= 0.0:  # pää kääntyy isäntään päin: kulma liukuu, ei katseen kohde (kohde voi kulkea silmän läpi)
		a = _aim_to(r[1])
		_yaw = lerp_angle(_yaw, a.x, u)
		_pitch = lerpf(_pitch, a.y, u)
	else:
		_yaw = PI + wrapf(a.x - PI, -PI, PI) + _vapaa.x
		_pitch = a.y + _vapaa.y
	super(delta)
	_cam.fov = FOV


## Testille: kamera suoraan nykyiseen rajaukseen ilman liukua.
func super_kamera() -> void:
	var a := _aim_to(_katsekohde)
	_yaw = PI + wrapf(a.x - PI, -PI, PI)
	_pitch = a.y
	super._update_camera(0.0)
	_cam.fov = FOV


func _kuvakulma() -> Array:
	if _end_t >= 0.0 and isanta.has("solmu") and is_instance_valid(isanta.solmu):  # kiinni jäi: katse isäntään
		return [RAJAUS.kone[0], global_transform.affine_inverse() * ((isanta.solmu as Node3D).global_position + Vector3(0, 1.45, 0))]
	if _change_t >= 0.0:
		_rajaus = "vaihda"
	elif _lever_t >= 0.0 or _kouru.matkalla() > 0:
		_rajaus = "maksa"
	elif _coin_state == "insert":
		_rajaus = "kone" if _insert_t < OTTAA * 0.6 else ("syota" if _insert_t < RAOLLE + 0.12 else "lyo")
	elif _tied and (_coin_state in ["free", "yank"] or _yank_cup >= 0):
		_rajaus = "siima"
	elif _coin_state in ["ready", "yank"] or (_coin_state == "free" and not _ohi) or _hit_t > 0.55:
		_rajaus = "lyo"
	elif _coin_state == "free":  # kolikon perässä pylväisiin
		var y := clampf(Kone.p(_cp).y, 1.0, 1.4)
		_rajaus = "putoaa"
		return [Vector3(0.03, y + 0.1, 0.84), Vector3(0.03, y, 0.18)]
	else:
		_rajaus = "kone"
	return RAJAUS[_rajaus]


# --- Kädet ----------------------------------------------------------------------------------------------------------------
# Käden asento lasketaan esineen kehyksestä (ote) maailman käteen ja liu'utetaan otteesta toiseen käden kehyksessä. Esineen kehys: +X =
# sormien välisen paksuuden suunta (kolikon ja nupin siiven normaali), +Y ylös; kierto kiertää kättä X:n ympäri (haettu:
# pajatso_kuvat --osa=hae).

const LOYSA := {"middle": [0.75, 0.6, 0.3], "ring": [0.9, 0.75, 0.35], "pinky": [0.95, 0.8, 0.4]}
const NYRKKI := {"middle": [1.1, 0.9, 0.4], "ring": [1.25, 1.1, 0.5], "pinky": [1.25, 1.15, 0.5]}
const SUORAT := {"middle": [0.3, 0.35, 0.15], "ring": [0.4, 0.45, 0.2], "pinky": [0.5, 0.5, 0.25]}
## malli: [säde, kohta esineessä, etusormen koukistus, muut sormet, kierto (1/24 kierrosta), kääntö X:n suunnassa, kallistus, kyynärpää]
const OTTEET := {
	"kolikko": [0.001, Vector3(0, 0.0095, 0), [0.75, 0.5, 0.15], LOYSA, 22, true, 1.2, Vector3(1.0, 0.1, 0.1)],
	"vitonen": [0.0011, Vector3(0, 0, 0.0095), [0.75, 0.5, 0.15], LOYSA, 12, true, 0.0, Vector3(0.6, -0.8, 0.2)],
	"nuppi": [0.0038, Vector3(0, 0, 0.012), [0.75, 0.5, 0.15], LOYSA, 12, true, 0.0, Vector3(0.9, -0.4, 0.2)],
	"vipu": [0.0145, Vector3.ZERO, [0.8, 0.6, 0.2], LOYSA, 11, true, 0.0, Vector3(0.9, -0.4, 0.2)],
	"kahmi": [0.011, Vector3(0, 0.012, 0), [0.7, 0.6, 0.3], SUORAT, 14, true, 0.0, Vector3(0.6, -0.8, 0.2)],
	"sormi": [0.0024, Vector3.ZERO, [0.55, 0.5, 0.2], SUORAT, 13, true, 0.0, Vector3(0.9, -0.4, 0.2)],
}
var kammen_kierto := 0.8  # vasemman kämmenen sormien suunta (rad, katseesta oikealle)
var kammen_paikka := Vector3(-0.2, -0.2, -0.42)  # katseen kehyksessä
var kammen_kyynar := Vector3(0.1, -1.0, 0.1)

var _otteet := {}
var _ka_avain := ""
var _ka_t := 0.0
var _ka_kesto := 0.3
var _ka_alku := {}
var _kn := {}  # oikea käsi nyt: {"h": Transform3D, "rots", "kyynar", "esilla"}
var _vasen := 0.0  # vasen käsi esillä 0..1


func tee_ote(malli: String, kierto := NAN, kaanto := -1, kallistus := NAN, kyynar := Vector3.ZERO) -> Dictionary:
	var o: Array = OTTEET[malli]
	var g := Ote.pinch_fit(_omat.hahmo, "_r", o[0], {"etu": o[2], "muut": o[3], "kallistus": o[6] if is_nan(kallistus) else kallistus})
	var rots: Dictionary = g.rots
	if malli == "sormi":
		rots = _peukalo_auki(rots, 0.0)
	var k := (float(o[4]) if is_nan(kierto) else kierto) * TAU / 24.0
	var x := Basis(Vector3.BACK, PI) if (bool(o[5]) if kaanto < 0 else kaanto == 1) else Basis()
	return {"rots": rots, "kyynar": o[7] if kyynar == Vector3.ZERO else kyynar, "pinsetti": g.rots,
		"kasi": Transform3D(Basis(Vector3.RIGHT, k) * x, o[1]) * Transform3D(g.obj_basis, g.center).affine_inverse()}


## Peukalo lepoasennosta (0) otteeseen (1): laukaisimella peukalo on kaapin puolella ilmassa ja peukalotuessa kyljessä kiinni.
func _peukalo_auki(rots: Dictionary, w: float) -> Dictionary:
	var out := rots.duplicate()
	var sk: Skeleton3D = _omat.hahmo.skeleton
	for i: int in rots:
		if sk.get_bone_name(i).begins_with("thumb"):
			out[i] = sk.get_bone_rest(i).basis.get_rotation_quaternion().slerp(rots[i], w)
	return out


func _ote(malli: String) -> Dictionary:
	if not _otteet.has(malli):
		_otteet[malli] = tee_ote(malli)
	return _otteet[malli]


## Etusormen koukistus laukaisimella: k < 0 auki (jännitys), 0 renkaassa kiinni, > 0 näpäytys.
func _sormi_rots(k: float) -> Dictionary:
	var o := _ote("sormi")
	if not o.has("auki"):
		var e: Array = OTTEET.sormi[2]
		o.auki = Ote.pinch(_omat.hahmo, "_r", 0.0024, {"etu": [e[0] - 0.4, e[1] - 0.3, e[2] - 0.12], "muut": OTTEET.sormi[3]}).rots
		o.lyo = Ote.pinch(_omat.hahmo, "_r", 0.0024, {"etu": [e[0] + 0.13, e[1] + 0.1, e[2] + 0.04], "muut": OTTEET.sormi[3]}).rots
	if absf(k) < 0.001 and _peukalo < 0.001:
		return o.rots
	var out := _peukalo_auki(o.pinsetti, 0.45 * _peukalo)
	var sk: Skeleton3D = _omat.hahmo.skeleton
	for i: int in out:
		if sk.get_bone_name(i).begins_with("index"):
			out[i] = (o.rots[i] as Quaternion).slerp(o.auki[i] if k < 0.0 else o.lyo[i], absf(k))
	return out


const KANTA_YLA := Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))  # kolikko laudan tasossa: normaali +Z


## Oikean käden kohde: [avain, malli, esineen asento, kesto]; tyhjä = käsi pois.
func _kaden_kohde() -> Array:
	if _change_t >= 0.0:
		var t := _change_t
		if t < VAIHTO_T[0]:
			return ["v0", "vitonen", Transform3D(Basis(), Kone.VAIHTORAKO + Vector3(0, 0, 0.03)), VAIHTO_T[0]]
		if t < VAIHTO_T[1]:
			var u := smoothstep(VAIHTO_T[0], VAIHTO_T[1], t)
			return ["v0", "vitonen", Transform3D(Basis(), Kone.VAIHTORAKO + Vector3(0, 0, 0.03 - 0.032 * u)), VAIHTO_T[0]]
		if t < VAIHTO_T[2] + 0.12:
			return ["v2", "nuppi", (kone.nuppi as Node3D).transform, 0.1]
		return ["v3", "kahmi", Transform3D(Basis(), Kone.KUPPI + Vector3(0, 0.022, 0.006)), 0.24]
	if _lever_t >= 0.0:
		var n: Node3D = kone.vipu
		return ["vipu", "vipu", Transform3D(Basis(), n.position + n.basis * Vector3(Kone.VIPU_PIT + 0.006, 0, 0)), VIPU_T * 0.34]
	match _coin_state:
		"insert":
			if _insert_t < OTTAA:
				return ["ota", "kolikko", Transform3D(KANTA_YLA, _kammen_tf().origin + Vector3(0.0, 0.02, 0)), OTTAA]
			if _insert_t < RAOLLE + 0.1:
				var u := smoothstep(RAOLLE - 0.1, RAOLLE, _insert_t)
				return ["raolle", "kolikko", Transform3D(KANTA_YLA, Kone.RAKO_YLA + Vector3(0, 0.034 - 0.023 * u, 0)), RAOLLE - OTTAA - 0.1]
			return ["sormi", "sormi", _rengas(), 0.26]
		"ready":
			return ["sormi", "sormi", _rengas(), 0.26]
		"free", "yank":
			if _tied:
				return ["siima", "vitonen", Transform3D(Basis(), _siiman_kasi() - Vector3(0, 0, 0.0095)), 0.3]
			if not _ohi:
				return ["sormi", "sormi", _rengas(), 0.26]
	if _tied and _yank_cup >= 0:
		return ["siima", "vitonen", Transform3D(Basis(), _siiman_kasi() - Vector3(0, 0, 0.0095)), 0.3]
	return []


## Sormenpään kohta renkaan ulkoreunalla; tönäisyssä käsi läimäyttää kylkeen.
func _rengas() -> Transform3D:
	return Transform3D(Basis(), Kone.ISKURI + Vector3(Kone.RENGAS + Kone.RENGAS_R + 0.0024, 0, 0))


## Vasen kämmen ylöspäin kolikot kourassa: ruudun vasemmassa alakulmassa koneen vieressä.
func _kammen_tf() -> Transform3D:
	var u := smoothstep(0.0, 1.0, _vasen)
	var k := _omat.katse()
	return Transform3D(k * Basis(Vector3.UP, -kammen_kierto), eye + k * (kammen_paikka + Vector3(-0.05, -0.24, 0.1) * (1.0 - u)))


## Vasemman käden ote: kämmenen pinnan kehys (+Y kämmenestä ylös, -Z sormien suunta).
func _kammenote() -> Dictionary:
	if not _otteet.has("kammen"):
		var g := Ote.pinch(_omat.hahmo, "_l", 0.02, {"etu": [0.32, 0.3, 0.15], "muut": {"middle": [0.36, 0.34, 0.15], "ring": [0.42, 0.36, 0.18], "pinky": [0.48, 0.4, 0.2]}})
		var fr := Ote.hand_frame(_omat.hahmo.skeleton, "_l")
		var n: Vector3 = fr.n
		var f: Vector3 = fr.f
		var s: float = g.scale
		var tf := Transform3D(Basis(n.cross(-f) / s, n / s, -f / s), f * float(fr.len) * 0.72 + n * (0.0155 / s))
		_otteet["kammen"] = {"rots": Ote.osittain(_omat.hahmo, g.rots, 1.0, 0.25), "kyynar": kammen_kyynar, "kasi": tf.affine_inverse()}
	return _otteet["kammen"]


func _kadet(delta: float) -> void:
	var dict := {}
	var kohde := _kaden_kohde()
	if _kn.is_empty():
		_kn = {"h": _piilokasi(), "rots": _ote("kolikko").rots, "kyynar": _ote("kolikko").kyynar}
	var avain: String = kohde[0] if not kohde.is_empty() else "pois"
	if avain != _ka_avain:
		_ka_alku = _kn.duplicate()
		_ka_avain = avain
		_ka_t = 0.0
	_ka_t += delta
	if kohde.is_empty():
		var u := smoothstep(0.0, 1.0, _ka_t / 0.35)
		_kn.h = _vali(_ka_alku.h, _piilokasi(), u)
		if u < 1.0:
			dict["_r"] = [{"rots": _kn.rots, "kasi": Transform3D(), "kyynar": _kn.kyynar}, _kn.h]
	else:
		var o := _ote(kohde[1])
		var u := smoothstep(0.0, 1.0, _ka_t / maxf(kohde[3], 0.01))
		var rots: Dictionary = o.rots if kohde[1] != "sormi" else _sormi_rots(_isku() if _ring_t > 0.0 else (-_power if _drawing else 0.0))
		var h: Transform3D = (kohde[2] as Transform3D) * (o.kasi as Transform3D)
		if _nudge_nyt() > 0.0:
			h.origin += Vector3(0.02, 0, 0) * _nudge_nyt()
		if u >= 1.0:
			_kn = {"h": h, "rots": rots, "kyynar": o.kyynar}
		else:
			var r := {}
			for i: int in rots:
				r[i] = (_ka_alku.rots.get(i, rots[i]) as Quaternion).slerp(rots[i], u)
			_kn = {"h": _vali(_ka_alku.h, h, u), "rots": r, "kyynar": (_ka_alku.kyynar as Vector3).lerp(o.kyynar, u)}
		dict["_r"] = [{"rots": _kn.rots, "kasi": Transform3D(), "kyynar": _kn.kyynar}, _kn.h]
	# Vasen kämmen näkyy, kun kone on kokonaan kuvassa tai kolikkoa otetaan.
	var esilla := _end_t < 0.0 and (_rajaus == "kone" or (_coin_state == "insert" and _insert_t < OTTAA + 0.1))
	_vasen = move_toward(_vasen, 1.0 if esilla else 0.0, delta * 4.0)
	var kour := clampi(coins - _tray - _cup_coins, 0, 20)
	_kammen.visible = _vasen > 0.02
	if _vasen > 0.02:
		var tf := _kammen_tf()
		dict["_l"] = [_kammenote(), tf]
		_kammen.transform = tf
		if _kammen.lepo() != kour:
			_kammen.tayta(kour)
	_omat.paivita(0.08, dict)
	# Kolikko oikean käden sormissa: seuraa todellista kättä.
	var malli := ""
	if avain == "raolle" and _insert_t < RAOLLE or avain == "ota" and _ka_t > OTTAA * 0.8:
		malli = "kolikko"
	elif avain == "v0" and _change_t < VAIHTO_T[1]:
		malli = "vitonen"
	_kadessa_k.visible = malli != ""
	if malli != "":
		var e: Transform3D = _omat.kadessa("_r") * (_ote(malli).kasi as Transform3D).affine_inverse()
		_kadessa_k.transform = Transform3D(e.basis.orthonormalized() * Basis(Vector3.BACK, -PI / 2.0), e.origin).scaled_local(Vector3.ONE * (1.13 if malli == "vitonen" else 1.0))


func _nudge_nyt() -> float:
	return clampf((_shake - 0.6) / 0.4, 0.0, 1.0)


func _piilokasi() -> Transform3D:
	var k := _omat.katse()
	return Transform3D(k * Basis.from_euler(Vector3(-PI / 2.0, 0, 0)), eye + k * Vector3(0.3, -0.55, -0.1))


static func _vali(a: Transform3D, b: Transform3D, u: float) -> Transform3D:
	return Transform3D(a.basis.orthonormalized().slerp(b.basis.orthonormalized(), u), a.origin.lerp(b.origin, u))


# --- Huutelu ja käyttöliittymä --------------------------------------------------------------------------------------------

func _sano(t: String, s := 3.2) -> void:
	_viesti = t
	_viesti_t = s


func _huuda(laji: String, tod := 1.0, tarkea := false, vain_isanta := false) -> void:
	var h := huutelijat.duplicate()
	if isanta.has("solmu") and is_instance_valid(isanta.solmu):
		h.append({"nimi": isanta.nimi, "paikka": (isanta.solmu as Node3D).global_position + Vector3(0, 1.6, 0), "mista": ""})
	# Isäntä sanoo vain omat repliikkinsä, muut yhteisiä ja omiaan. Puhuja valitaan tässä, jotta tyhjiä vuoroja ei tule.
	var rivit := {}
	for x: Dictionary in h:
		var nimi := str(x.nimi).to_lower()
		var on_isanta: bool = isanta.has("nimi") and x.nimi == isanta.nimi
		if vain_isanta and not on_isanta:
			continue
		var omat: Array = (HUUDOT[laji] as Array).filter(func(l: Array) -> bool: return l[0] == nimi or (on_isanta and l[0] == "isäntä") or (l[0] == "" and not on_isanta))
		if not omat.is_empty():
			rivit[x] = omat.map(func(l: Array) -> Array: return ["", l[1]])
	if rivit.is_empty():
		return
	var puhuja: Dictionary = rivit.keys().pick_random()
	_huutelu.huutelijat = [puhuja]
	_huutelu.rivit = {laji: rivit[puhuja]}
	if tarkea:
		_huutelu.ika = maxf(_huutelu.ika, 5.0)
	_huutelu.huuda(laji, tod, tarkea)


func _pop(t: String, p: Vector3, c: Color) -> void:
	_pop_teksti = t
	_pop_t = 1.6
	_pop_p = p
	_pop_vari = c


func _kipinoi(p: Vector3, n: int) -> void:
	MG.sparks_burst(_sparks, _ruudulla(p), Color(1.0, 0.8, 0.3), n)


func _ruudulla(p: Vector3) -> Vector2:
	return _cam.unproject_position(to_global(p))


## Näppäin kerrontaan ilman ohjepalkin hakasulkeita.
static func _nappi(k: String) -> String:
	return Settings.cap(k).trim_prefix("[").trim_suffix("]")


static func _eur(v: float) -> String:
	return ("%.2f" % v).replace(".", ",").trim_suffix(",00")


var _ohje_nyt := ""


func _ohje() -> void:
	var e := Settings.cap("interact")
	var q := Settings.cap("bell")
	var pois := "   %s lopeta" % Settings.cap("mount")
	var tie := ("   %s siima kolikkoon" % q) if siima and not siima_used and not _tied else ""
	var t := ""
	if _end_t >= 0.0:
		t = ""
	elif _coin_state == "" and _yank_cup >= 0:
		t = "%s nykäise siimasta   %s maksuvipu   %s uusi kolikko" % [q, Settings.cap("forward"), e] + pois
	elif _coin_state == "":
		t = ("%s MAKSUVIPU (%d mk)   " % [Settings.cap("forward"), _pending_total()] if _pending_total() > 0 else "") + "%s syötä kolikko   %s vaihda vitonen%s" % [e, Settings.cap("right"), tie] + pois
	elif _coin_state in ["ready", "insert"]:
		t = "%s pidä = jännitä sormea, päästä = lyö   %s peukalotuki   %s saatto%s" % [e, Settings.cap("jump"), Settings.cap("back"), tie] + pois
	elif not _ohi:
		t = "%s tönäise konetta (TILT!)" % Settings.cap("kick") + pois
	else:
		t = "%s seuraava kolikko" % e + pois
	if t != _ohje_nyt:
		_ohje_nyt = t
		set_help(t)
	_task.text = "Rahaa %s mk   ·   markan kolikoita %d" % [_eur(money), coins] if _end_t < 0.0 else ""


func _piirra_hud() -> void:
	var ci := _hud_c
	var s := ci.size
	var f := ThemeDB.fallback_font
	var vaalea := Color(1, 0.97, 0.9)
	if _task.text != "":
		var w := _task.get_theme_font("font").get_string_size(_task.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 36.0
		MG.box(ci, Rect2(s.x / 2.0 - w / 2.0, 9, w, 34), Color(0.08, 0.07, 0.06, 0.78), 9)
	var esteet: Array = [Rect2(s.x * 0.22, 120, s.x * 0.56, s.y - 230)]
	if _rajaus in ["syota", "lyo", "siima"]:  # lähikuvassa vapaaksi jää rakojen alapuoli
		esteet = [Huutelu.este(_cam, [Vector2.ZERO, Vector2(BW, 0), Vector2(0, BAND_Y + 75.0), Vector2(BW, BAND_Y + 75.0)].map(func(q: Vector2) -> Vector3: return to_global(Kone.p(q, Kone.ZG))), 12.0, s)]
	if _vasen > 0.4:
		esteet.append(Huutelu.este(_cam, [to_global(_kammen_tf().origin)], 90.0, s))
	if _rajaus == "siima":
		esteet.append(Huutelu.este(_cam, [to_global(_siiman_kasi())], 80.0, s))
	if _coin_state == "ready" and _end_t < 0.0:
		esteet.append(_piirra_voima(ci, s, f, vaalea))
	if _pending_total() > 0 and _lever_t < 0.0 and _coin_state == "" and _hit_t < 0.6 and _end_t < 0.0:
		var q := _ruudulla(Kone.VIPU + Vector3(Kone.VIPU_PIT, 0, 0))
		var t := "%s  %d mk" % [_nappi("forward"), _pending_total()]
		ci.draw_arc(q, 20.0 + 2.0 * sin(_t * 5.0), 0.0, TAU, 32, Color(0, 0, 0, 0.55), 5.0, true)
		ci.draw_arc(q, 20.0 + 2.0 * sin(_t * 5.0), 0.0, TAU, 32, Color(1.0, 0.85, 0.35), 2.5, true)
		var r := Rect2(q + Vector2(30, -16), Vector2(f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 24, 32))
		MG.box(ci, r, Color(0.08, 0.07, 0.06, 0.85), 8)
		ci.draw_string(f, r.position + Vector2(12, 22), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, vaalea)
		esteet.append(r)
	if (_tied or _yank_cup >= 0) and _end_t < 0.0:
		esteet.append(_piirra_silma(ci, f))
	MG.sparks_draw(ci, _sparks)
	if _pop_t > 0.0:
		var q := _ruudulla(_pop_p) + Vector2(0, -18.0 * (1.6 - _pop_t))
		q.y = clampf(q.y, 150.0, s.y - 130.0)  # kerronnan ja ohjepalkin väliin
		var al := clampf(_pop_t / 0.4, 0.0, 1.0)
		var koko := 54 if _pop_teksti.begins_with("12") or _pop_teksti == "TILT" else 40
		ci.draw_string_outline(f, q - Vector2(200, 0), _pop_teksti, HORIZONTAL_ALIGNMENT_CENTER, 400, koko, 10, Color(0.12, 0.05, 0.0, al))
		ci.draw_string(f, q - Vector2(200, 0), _pop_teksti, HORIZONTAL_ALIGNMENT_CENTER, 400, koko, Color(_pop_vari, al))
	if _viesti_t > 0.0:
		var w := f.get_string_size(_viesti, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 40.0
		var r := Rect2(s.x / 2.0 - w / 2.0, 52, w, 40)
		MG.box(ci, r, Color(0.98, 0.94, 0.82, 0.95), 10, 4, Color(0.35, 0.25, 0.15), 2)
		ci.draw_string(f, r.position + Vector2(0, 27), _viesti, HORIZONTAL_ALIGNMENT_CENTER, w, 19, Color(0.2, 0.14, 0.08))
		esteet.append(r)
	if _huutelu.nakyy():
		_huutelu.piirra(ci, _cam, esteet, _rajaus)


## Sormen jännitys kaapin oikean kehyksen päällä kolikon ja sormen välissä; edelliset lyönnit merkkeinä.
func _piirra_voima(ci: Control, s: Vector2, f: Font, vaalea: Color) -> Rect2:
	var a := _ruudulla(Vector3(0.324, 1.575, Kone.ZE))
	var r := Rect2(a.x - 11.0, maxf(a.y, 70.0), 22.0, clampf(s.y * 0.5, 240.0, 420.0))
	MG.box(ci, r.grow(7.0), Color(0.08, 0.07, 0.06, 0.85), 8)
	ci.draw_rect(r, Color(0.16, 0.13, 0.11))
	for i in 40:
		var v := (i + 0.5) / 40.0
		if v <= _power:
			ci.draw_rect(Rect2(r.position.x + 2, r.end.y - r.size.y * (i + 1) / 40.0 + 1, r.size.x - 4, r.size.y / 40.0 - 2), Color(1.0, 0.86, 0.4).lerp(Color(0.95, 0.3, 0.12), v))
	for k in 11:
		ci.draw_line(Vector2(r.position.x - 5, r.end.y - r.size.y * k / 10.0), Vector2(r.position.x - (0 if k % 5 else -4), r.end.y - r.size.y * k / 10.0), Color(1, 1, 1, 0.5), 1.0)
	for i in _last.size():
		var y: float = r.end.y - r.size.y * float(_last[i][0])
		var al := 0.35 + 0.65 * (i + 1.0) / _last.size()
		var osui: bool = _last[i][1] != "ohi"
		var c := Color(0.55, 1.0, 0.5, al) if osui else Color(1, 1, 1, al * 0.7)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(r.end.x + 1, y), Vector2(r.end.x + 11, y - 6), Vector2(r.end.x + 11, y + 6)]), c)
		ci.draw_string_outline(f, Vector2(r.end.x + 14, y + 5), _last[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Color(0, 0, 0, al * 0.8))
		ci.draw_string(f, Vector2(r.end.x + 14, y + 5), _last[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c)
	return r.grow(30.0)


## Isännän katse: silmä auki tai kiinni.
func _piirra_silma(ci: Control, f: Font) -> Rect2:
	var auki := _katse
	var nakyy := nakee()
	var nimi := _isannan_nimi()
	var t := "%s katsoo!" % nimi if nakyy else "%s ei katso" % nimi
	var r := Rect2(22, 56, f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 76, 40)
	MG.box(ci, r, Color(0.45, 0.09, 0.06, 0.92) if nakyy else Color(0.08, 0.07, 0.06, 0.82), 10)
	var c := r.position + Vector2(30, 20)
	var pts := PackedVector2Array()
	for i in 25:
		var a := TAU * i / 24.0
		pts.append(c + Vector2(cos(a) * 16.0, sin(a) * (1.5 + 8.5 * auki)))
	ci.draw_colored_polygon(pts, Color(0.98, 0.96, 0.9))
	if auki > 0.25:
		ci.draw_circle(c, 6.5 * auki, Color(0.25, 0.4, 0.55))
		ci.draw_circle(c, 3.0 * auki, Color(0.05, 0.05, 0.05))
	ci.draw_polyline(pts, Color(0.1, 0.07, 0.05), 2.0, true)
	ci.draw_string(f, r.position + Vector2(56, 27), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.97, 0.9))
	return r


# --- Äänet -----------------------------------------------------------------------------------------------------------------
# Kolikon ja koneen äänet lasketaan: metallin ominaistaajuudet vaimenevina siniaaltoina ja lyhyt isku kohinana.

static var _aanivarasto := {}
const AANET := {  # [[taajuus, voimakkuus, vaimeneminen /s], ...], kohinaisku, sen vaimeneminen, pituus (s)
	"tappi": [[[3150.0, 0.5, 34.0], [5480.0, 0.4, 42.0], [8300.0, 0.2, 60.0]], 0.2, 500.0, 0.16],  # kolikko jousitappiin: kirkas kilahdus
	"lauta": [[[1240.0, 0.35, 70.0], [4100.0, 0.3, 65.0], [6900.0, 0.12, 90.0]], 0.5, 320.0, 0.1],  # muoviohjaimeen: kopsahdus
	"pino": [[[2650.0, 0.3, 60.0], [4720.0, 0.35, 48.0], [7600.0, 0.15, 70.0], [420.0, 0.25, 80.0]], 0.35, 420.0, 0.14],  # kolikko kolikon päälle
	"kouru": [[[1870.0, 0.3, 20.0], [3390.0, 0.35, 17.0], [5260.0, 0.3, 22.0], [610.0, 0.3, 28.0]], 0.4, 260.0, 0.32],  # peltikouru soi mukana
	"isku": [[[310.0, 0.7, 60.0], [1480.0, 0.35, 55.0], [2900.0, 0.2, 70.0]], 0.7, 220.0, 0.12],  # laukaisimen vasara
	"vipu": [[[128.0, 0.7, 30.0], [246.0, 0.5, 36.0], [905.0, 0.3, 45.0], [2130.0, 0.15, 50.0]], 0.6, 90.0, 0.26],  # luisti ja vivun lonksahdus
	"rako": [[[980.0, 0.4, 32.0], [2240.0, 0.4, 30.0], [4480.0, 0.25, 40.0]], 0.45, 200.0, 0.24],  # kolikko rakoon ja kytkin
}


func _aani(k: String) -> AudioStreamPlayer:
	if not _aanivarasto.has(k):
		_aanivarasto[k] = _laske_aani(AANET[k])
	var p := AudioStreamPlayer.new()
	p.bus = "SFX"
	p.stream = _aanivarasto[k]
	p.max_polyphony = 6
	add_child(p)
	return p


func _soi(k: String, db: float, korkeus := 1.0) -> void:
	var p: AudioStreamPlayer = _aanet[k]
	p.volume_db = db
	p.pitch_scale = korkeus
	p.play()


static func _laske_aani(a: Array) -> AudioStreamWAV:
	var rate := 32000
	var n := int(rate * float(a[3]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var data := PackedByteArray()
	data.resize(n * 2)
	var ed := 0.0
	for i in n:
		var t := float(i) / rate
		var v := 0.0
		for m: Array in a[0]:
			v += float(m[1]) * sin(TAU * float(m[0]) * t) * exp(-float(m[2]) * t)
		ed = lerpf(ed, rng.randf_range(-1.0, 1.0), 0.6)
		v += ed * float(a[1]) * exp(-float(a[2]) * t)
		v *= minf(1.0, t * 3000.0) * clampf((n - i) / 200.0, 0.0, 1.0)
		data.encode_s16(i * 2, int(clampf(v * 0.6, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w
