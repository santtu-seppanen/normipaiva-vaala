extends Node
## Yhteinen syötekerros (autoload Syote, docs/ohjaus.md). Muuttaa muut ohjaimet niiksi näppäimen ja hiiren tapahtumiksi, joita pelit
## jo lukevat, joten jokainen peli toimii ilman omaa koodia:
## - Rullan näppäimet (scroll_up, scroll_down) ja ohjauslevyn kahden sormen vieritys -> hiiren rulla (V-1011).
## - Peliohjain -> näppäimet, hiiren napit, hiiren liike ja liikkumisen toiminnot analogisina.
## - Ikkunan vaihtuessa peli menee tauolle (asetus pause_focus, V-1012).
## Omien tapahtumien laite on LAITE: niistä ei päätellä, kumpaa ohjainta pelaaja käyttää.
## Peli, joka tarvitsee ohjaimelta muuta kuin yleisen asettelun, kertoo sen vakiolla OHJAIN = {rooli: toiminto} ("" = ei mitään),
## ja "ristikko": "rulla", kun ristiohjaimen ylös ja alas ovat rulla, sekä "ajo": true, kun liipaisimet ovat kaasu ja jarru.

const LAITE := 42
const LT := 100  # liipaisimet nappeina (Godotissa akseleita)
const RT := 101

## Ohjaimen roolit: [tunnus, nimi asetuksissa, oletusnappi]. Jokaisella roolilla on aina nappi: vaihto vaihtaa kaksi keskenään.
const ROOLIT := [
	["paa", "Pääteko, valitse", JOY_BUTTON_A],
	["toinen", "Toinen teko, tööttää", JOY_BUTTON_X],
	["kyyti", "Kyytiin ja pois, minipelin kolmas teko", JOY_BUTTON_Y],
	["takaisin", "Takaisin, minipelin lopetus (pidä)", JOY_BUTTON_B],
	["hyppy", "Hyppy, käsijarru, lisätoiminto", JOY_BUTTON_RIGHT_SHOULDER],
	["pyora", "Valintapyörä (pidä), reppu (napauta)", JOY_BUTTON_LEFT_SHOULDER],
	["isku", "Lyö, ammu, tartu; ajossa kaasu", RT],
	["tarkenna", "Tarkenna, toinen ote; ajossa jarru", LT],
	["juoksu", "Juoksu (pysähdys lopettaa)", JOY_BUTTON_LEFT_STICK],
	["taakse", "Katso taakse", JOY_BUTTON_RIGHT_STICK],
	["kamera", "Kamera", JOY_BUTTON_BACK],
	["tauko", "Tauko", JOY_BUTTON_START],
	["kartta", "Kartta", JOY_BUTTON_DPAD_UP],
	["vinkki", "Vinkki", JOY_BUTTON_DPAD_RIGHT],
	["kello", "Kellon kiihdytys", JOY_BUTTON_DPAD_DOWN],
	["syo", "Syö ja juo", JOY_BUTTON_DPAD_LEFT],
]
## Roolin toiminto. Minipelissä takaisin = mount (pito lopettaa), toinen = jump (sama kuin hiiren oikea) ja kyyti = bell.
const TOIMINNOT := {"paa": "interact", "toinen": "bell", "kyyti": "mount", "hyppy": "jump", "pyora": "wheel", "juoksu": "sprint",
	"taakse": "look_behind", "kamera": "camera", "tauko": "pause", "kartta": "map", "vinkki": "advice", "kello": "time_fast", "syo": "eat"}
const MINIPELI := {"toinen": "jump", "kyyti": "bell"}
const SUUNNAT := {JOY_BUTTON_DPAD_UP: "forward", JOY_BUTTON_DPAD_DOWN: "back", JOY_BUTTON_DPAD_LEFT: "left", JOY_BUTTON_DPAD_RIGHT: "right"}
const NUOLET := {"forward": KEY_UP, "back": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT}

const KUOLLUT := 0.18  # tatin lepoalue
const KYNNYS := 0.4  # minipelissä tatti on suuntanäppäin: painuu tästä ja nousee 0,1 alempana
const LIIPAISIN := 0.35
const KATSE := 900.0  # px/s: oikea tatti reunassa (kamera noin 2,9 rad/s herkkyydellä 1)
const KURSORI := 900.0  # px/s ikkunassa: näkyvä kursori
const TAHTAYS := 560.0  # px/s: tähtäys näppäimillä, vauhti kasvaa 0,5 s:ssa
const TOISTO_ALKU := 0.38
const TOISTO := 0.1
const RULLAVETO := 0.1  # s

var ohjain := false  # pelaaja käyttää ohjainta: ohjeissa ohjaimen napit
var merkki := "xbox"  # "xbox", "ps" tai "nintendo": nappien kuvat
var nappipeli := false  # peli, jossa hiiri vain painaa nappeja (kursori_peliin, hiiri_peliin): ohjeissa A, X ja Y eikä liipaisimia
var testi_fokus := false  # testi: ikkunan vaihto pysäyttää pelin myös testiajossa

var odottaa := Callable()  # asetukset odottavat uutta nappia: seuraava painallus menee tälle (koodi) eikä peliin

var _fokus := true
var _pad := -1  # viimeksi käytetty ohjain
var _painetut := {}  # nappi -> [[laji, arvo], ...]: se, mitä painettiin, myös vapautetaan
var _vasen := Vector2.ZERO
var _oikea := Vector2.ZERO
var _suunnat := {}  # toiminto -> vahvuus (tatti ja ristiohjain)
var _nuoli := ""  # valikossa pohjassa oleva suunta
var _nuoli_t := 0.0
var _juoksu := false
var _askel := 0
var _rulla := 0
var _rulla_t := 0.0
var _veto := 0.0  # s: rullan pykälistä jäljellä oleva säätö (rullan_veto)
var _klikit := {}  # hiiren nappi -> paikka: tässä ruudussa painetut
var _uudet_klikit := {}
var _kohta := Vector2.ZERO
var _liikkui := false
var _liike_nyt := false
var _rulla_osa := 0.0
var _pan := 0.0
var _warp_ms := -9999
var _kursori := Vector2(-1, -1)
var _tahtays_t := 0.0
var _tila := "maailma"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100  # ennen pelejä: rulla() on saman ruudun luku
	# Ohjain kulkee kokonaan tämän läpi: Godotin omat valikkotoiminnot (ui_accept ym.) eivät saa lukea sitä toiseen kertaan.
	for a in InputMap.get_actions():
		if not String(a).begins_with("ui_"):
			continue
		for ev in InputMap.action_get_events(a):
			InputMap.action_erase_event(a, ev)
			if ev is InputEventKey:
				ev.device = -1  # myös LAITE
				InputMap.action_add_event(a, ev)
	Input.joy_connection_changed.connect(_kytkenta)


# --- Missä ollaan --------------------------------------------------------------------------------------------------------------

func _peli() -> Node:
	var g := get_tree().current_scene
	return g if g != null and g.get("menu") != null and g.get("_talk_box") != null else null


## Käynnissä olevan minipelin solmu, josta OHJAIN luetaan (viimeisin ryhmässä).
func minipeli() -> Node:
	var l := get_tree().get_nodes_in_group("minipeli")
	return l.back() if not l.is_empty() else null


func _asettelu() -> Dictionary:
	var m := minipeli()
	if m == null:  # peli, joka ei ole minipeliryhmässä; tappelun solmu on aina puussa
		for n in get_tree().get_nodes_in_group("ohjain"):
			if n.get("active") != false:
				m = n
	if m == null or m.get_script() == null:
		return {}
	if m.has_method("ohjaimen_asettelu"):
		return m.call("ohjaimen_asettelu")
	var s: Script = m.get_script()
	while s != null:
		var v: Dictionary = s.get_script_constant_map()
		if v.get("OHJAIN") is Dictionary:
			return v.OHJAIN
		s = s.get_base_script()
	return {}


## "lista" (valikko, keskustelu, esinevalikko), "kartta", "vihko", "pyora", "kirjoitus", "minipeli", "ajo" tai "maailma".
func tila() -> String:
	return _tila


func _paattele() -> String:
	var g := _peli()
	if g != null:
		if g.menu.visible:
			return "lista"
		if g._talk_box != null and g._talk_box.is_open() or g._item_menu != null and g._item_menu.is_open():
			return "lista"
		if g._paper != null and g._paper.visible:
			return "kartta"
		if g._journal != null and g._journal.visible or g._matkaopas != null and g._matkaopas.visible:
			return "vihko"
		if CamCtl.pyora:
			return "pyora"
	if get_tree().get_nodes_in_group("lista").any(func(n: Node) -> bool: return not n.has_method("lista_auki") or n.call("lista_auki")):
		return "lista"
	if CamCtl.typing:
		return "kirjoitus"
	if minipeli() != null or Lopetus.kaynnissa() or not get_tree().get_nodes_in_group("esc_oma").is_empty() \
			or (g.get("state") in ["minigame", "fight", "ko", "mopokisa"] if g != null else not _asettelu().is_empty()):  # ilman maailmaa: testi
		return "ajo" if CamCtl.ajaa() and _asettelu().get("ajo", true) or _asettelu().get("ajo", false) else "minipeli"
	return "ajo" if CamCtl.ajaa() else "maailma"


## Onko lopetus auki juuri nyt (B pidossa)? Ajopeleissä (ralli) tila on "ajo", mutta B lopettaa silti.
func _pelissa() -> bool:
	return _tila == "minipeli" or minipeli() != null or Lopetus.kaynnissa()


# --- Ruutu ---------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_rulla = _askel
	_askel = 0
	_klikit = _uudet_klikit
	_uudet_klikit = {}
	_liikkui = _liike_nyt
	_liike_nyt = false
	var dt := delta / maxf(Engine.time_scale, 0.001)
	_veto = clampf(move_toward(_veto, 0.0, dt) + _rulla * RULLAVETO, -0.4, 0.4)
	var uusi := _paattele()
	if uusi != _tila:
		_tila = uusi
		_suunnat_pois()
		_nuoli = ""
	_rullan_nappaimet(dt)
	if _tahtays_t > 0.0 and Input.get_vector("left", "right", "forward", "back") == Vector2.ZERO:
		_tahtays_t = 0.0
	if _pad >= 0 and _fokus:
		_tatit(dt)


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		if _fokus:
			_ohjaimelta(event)
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_askel += 1
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_askel -= 1
		else:
			_uudet_klikit[event.button_index] = event.position
	if event is InputEventMouse:
		_liike_nyt = _liike_nyt or event.position.distance_to(_kohta) > 1.0
		_kohta = event.position
	if event.device == LAITE or not ohjain:
		return
	# Näppäimistöön tai hiireen koskeminen vaihtaa ohjeet takaisin. Kursorin siirto ohjaimella tuo aidon liikkeen (warp).
	if event is InputEventKey and event.pressed or event is InputEventMouseButton and event.pressed \
			or event is InputEventMouseMotion and event.screen_relative.length() > 4.0 and Time.get_ticks_msec() - _warp_ms > 250:
		_vaihda_laite(false)


## Ohjauslevyn vieritys: vain se, jota ikkuna (kartta, vieritysalue) ei jo käyttänyt.
func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventPanGesture:
		return
	_pan += event.delta.y * 0.5  # Godot 4.7 lähettää jokaisen eleen kahdesti (Input::_parse_input_event_impl)
	while absf(_pan) >= 1.0:
		rullaa(-1 if _pan > 0.0 else 1)
		_pan -= signf(_pan)


func _vaihda_laite(pad: bool) -> void:
	if ohjain == pad:
		return
	ohjain = pad
	if not pad:
		_vapauta_kaikki()


# --- Rulla ---------------------------------------------------------------------------------------------------------------------

## Rullan pykälät tässä ruudussa, ylös = plus (hiiri, ohjauslevy, näppäimet ja ohjain). Peli, joka lukee syötteensä _process:ssa.
func rulla() -> int:
	return _rulla


## Rulla jatkuvana säätönä -1..1 (ylös = plus), kun sama säätö on näppäimillä pohjassa pidettävä: yksi pykälä vastaa
## RULLAVETO sekunnin painallusta.
func rullan_veto() -> float:
	return signf(_veto) if absf(_veto) > 0.001 else 0.0


# --- Klikkaukset ja kursori ------------------------------------------------------------------------------------------------------

## Peli osoittaa näkyvällä kursorilla (kohteita klikataan) tai lukee hiiren napit itse; palautuu, kun solmu poistuu.
## tahtaa = oikea tatti tähtää: ohjaimen ohjeissa näkyvät silloin liipaisimet, muuten A, X ja Y.
func kursori_peliin(n: Node, tahtaa := false) -> void:
	CamCtl.free_mouse = true
	nappipeli = not tahtaa
	n.tree_exiting.connect(func() -> void:
		CamCtl.free_mouse = false
		nappipeli = false)


func hiiri_peliin(n: Node, tahtaa := false) -> void:
	CamCtl.need_mouse = true
	nappipeli = not tahtaa
	n.tree_exiting.connect(func() -> void:
		CamCtl.need_mouse = false
		nappipeli = false)


## Liikkuiko kursori tässä ruudussa? Kohteen voi vaihtaa osoittamalla, mutta paikallaan oleva kursori ei vie näppäinvalintaa.
func kursori_liikkui() -> bool:
	return _liikkui


## Lähin kohde kursorista: indeksi, -1 = mikään ei ole säteen (px, kun näkymä on 720 korkea) sisällä. pisteet maailman koordinaatteina.
func osoitettu(cam: Camera3D, pisteet: Array, sade: float) -> int:
	var paras := -1
	var pd := sade * get_viewport().get_visible_rect().size.y / 720.0
	for i in pisteet.size():
		var p: Vector3 = pisteet[i]
		if cam.is_position_behind(p):
			continue
		var d := cam.unproject_position(p).distance_to(_kohta)
		if d < pd:
			pd = d
			paras = i
	return paras


# --- Klikkaukset pelille, joka lukee hiiren itse (CamCtl.need_mouse tai free_mouse) ja syötteensä _process:ssa -------------------

## Painettiinko toiminnon hiiren nappi (asetuksista, interact = vasen, jump = oikea) tässä ruudussa?
func klikattu(action := "interact") -> bool:
	return _klikit.has(int(Settings.hiiren(action)))


## Näppäin tai sen hiiren nappi pelissä, jossa hiiri on varattu pelille (need_mouse tai free_mouse): interact = vasen, jump = oikea.
func painettu(action: String) -> bool:
	return Input.is_action_just_pressed(action) or klikattu(action)


func pohjassa(action: String) -> bool:
	return Input.is_action_pressed(action) or Settings.hiiri_alhaalla(action)


## Klikkauksen tai kursorin paikka (px, näkymän koordinaatit).
func kohta(action := "") -> Vector2:
	return _klikit.get(int(Settings.hiiren(action)), _kohta) if action != "" else _kohta


## Yksi pykälä rullaa tapahtumana: 1 ylös, -1 alas.
func rullaa(suunta: int) -> void:
	for alas: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.device = LAITE
		ev.button_index = MOUSE_BUTTON_WHEEL_UP if suunta > 0 else MOUSE_BUTTON_WHEEL_DOWN
		ev.pressed = alas
		ev.factor = 1.0
		ev.position = _osoitin()
		ev.global_position = ev.position
		Input.parse_input_event(ev)


func _rullan_nappaimet(dt: float) -> void:
	if CamCtl.typing or _tila in ["maailma", "ajo", "kirjoitus"]:
		return  # X on ajossa hiiriohjaus, eikä rulla tee kävellessä mitään
	var s := int(Input.is_action_pressed("scroll_up")) - int(Input.is_action_pressed("scroll_down"))
	if s == 0:
		_rulla_t = 0.0
		return
	if Input.is_action_just_pressed("scroll_up") or Input.is_action_just_pressed("scroll_down"):
		_rulla_t = -TOISTO_ALKU
		rullaa(s)
		return
	_rulla_t += dt
	while _rulla_t >= TOISTO:
		_rulla_t -= TOISTO
		rullaa(s)


# --- Tähtäys näppäimillä -------------------------------------------------------------------------------------------------------

## Hiiren liikettä vastaava siirto (px) liikenäppäimistä, peleille joissa muuten tähdätään vain hiirellä (V-1006). Vauhti kasvaa
## puolessa sekunnissa, joten napautus siirtää vähän; juoksunäppäin pohjassa hidastaa tarkkaan tähtäykseen.
func tahtays(delta: float, tarkka := true) -> Vector2:
	var v := Input.get_vector("left", "right", "forward", "back")
	if v == Vector2.ZERO:
		return v
	_tahtays_t = minf(_tahtays_t + delta, 0.5)
	return v * TAHTAYS * lerpf(0.22, 1.0, _tahtays_t / 0.5) * (0.35 if tarkka and Input.is_action_pressed("sprint") else 1.0) * delta


## Sama peleille, joissa on näkyvä kursori: liikenäppäimet siirtävät sitä, ja painike tekee saman kuin hiiren vasen pohjassa.
## vain_juoksulla = liikenäppäimet ovat pelin omassa käytössä, joten kursori liikkuu vain juoksunäppäin pohjassa.
func nappaimet_hiirena(delta: float, painike := "interact", vain_juoksulla := false) -> void:
	if not vain_juoksulla or Input.is_action_pressed("sprint"):
		var v := tahtays(delta, not vain_juoksulla) * get_window().size.y / 1080.0
		if v != Vector2.ZERO:
			_siirra_kursori(v)
	if Input.is_action_just_pressed(painike):
		_hiiren_nappi(Settings.hiiren("interact"), true)
	elif Input.is_action_just_released(painike):
		_hiiren_nappi(Settings.hiiren("interact"), false)


# --- Tauko ikkunan vaihtuessa --------------------------------------------------------------------------------------------------

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_WM_WINDOW_FOCUS_IN]:
		_fokus = true
	elif what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT] and _fokus:
		_fokus = false
		_vapauta_kaikki()
		if Settings.get_v("pause_focus") and (testi_fokus or not _testiajo()):
			_tauolle()


func _tauolle() -> void:
	var g := _peli()
	if g != null and g.menu.tauko_ok():
		g.menu.open_pause()


static func _testiajo() -> bool:
	return Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--scene=") or a.begins_with("--shot="))


# --- Ohjain: napit -------------------------------------------------------------------------------------------------------------

func _kytkenta(laite: int, kiinni: bool) -> void:
	if kiinni:
		_tunnista(laite)
	elif laite == _pad:
		_vapauta_kaikki()
		_pad = -1
		if ohjain:
			ohjain = false
			_tauolle()  # paristot loppuivat tai johto irtosi kesken pelin


func _tunnista(laite: int) -> void:
	var n := Input.get_joy_name(laite).to_lower()
	merkki = "xbox"
	for s: String in ["ps3", "ps4", "ps5", "playstation", "dualshock", "dualsense", "sony"]:
		if s in n:
			merkki = "ps"
	for s: String in ["nintendo", "switch", "joy-con"]:
		if s in n:
			merkki = "nintendo"


## Roolin nappi asetuksista.
func nappi(rooli: String) -> int:
	var oma: Dictionary = Settings.get_v("pad")
	for r: Array in ROOLIT:
		if r[0] == rooli:
			return int(oma.get(rooli, r[2]))
	return -1


func _rooli(koodi: int) -> String:
	for r: Array in ROOLIT:
		if nappi(r[0]) == koodi:
			return r[0]
	return ""


## Vaihtaa roolin napin. Nappi, joka oli toisella roolilla, vaihtuu sen kanssa, joten mikään toiminto ei jää ilman. Palauttaa toisen
## roolin nimen ("" = ei vaihtunut muualta).
func aseta(rooli: String, koodi: int) -> String:
	var oma: Dictionary = (Settings.get_v("pad") as Dictionary).duplicate()
	var vanha := nappi(rooli)
	var toinen := _rooli(koodi)
	oma[rooli] = koodi
	if toinen != "" and toinen != rooli:
		oma[toinen] = vanha
	Settings.set_v("pad", oma)
	for r: Array in ROOLIT:
		if r[0] == toinen and toinen != rooli:
			return r[1]
	return ""


func _ohjaimelta(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		if event.pressed:
			_kaytossa(event.device)
		_nappi(event.button_index, event.pressed)
		return
	var v: float = event.axis_value
	if absf(v) > 0.5:
		_kaytossa(event.device)
	if event.device != _pad:
		return
	match event.axis:
		JOY_AXIS_LEFT_X:
			_vasen.x = v
		JOY_AXIS_LEFT_Y:
			_vasen.y = v
		JOY_AXIS_RIGHT_X:
			_oikea.x = v
		JOY_AXIS_RIGHT_Y:
			_oikea.y = v
		JOY_AXIS_TRIGGER_LEFT:
			_liipaisin(LT, v)
		JOY_AXIS_TRIGGER_RIGHT:
			_liipaisin(RT, v)


func _kaytossa(laite: int) -> void:
	if laite != _pad:
		_vapauta_kaikki()
		_pad = laite
		_tunnista(laite)
	_vaihda_laite(true)


func _liipaisin(koodi: int, v: float) -> void:
	var rooli := _rooli(koodi)
	if _tila == "ajo" and rooli in ["isku", "tarkenna"] and not (_painetut.has(koodi) and _painetut[koodi] != [["akseli", rooli]]):
		var a := "forward" if rooli == "isku" else "back"
		if v > 0.06:
			_painetut[koodi] = [["akseli", rooli]]
			Input.action_press(a, v)
		elif _painetut.has(koodi):
			_painetut.erase(koodi)
			Input.action_release(a)
		return
	if v >= LIIPAISIN and not _painetut.has(koodi):
		_nappi(koodi, true)
	elif v < LIIPAISIN - 0.1 and _painetut.has(koodi):
		_nappi(koodi, false)


## Mitä rooli tekee juuri nyt: [[laji, arvo], ...]; lajit: toiminto, nappain, hiiri, rulla.
func _teko(rooli: String, koodi: int) -> Array:
	var vasen := ["hiiri", Settings.hiiren("interact")]
	var oikea := ["hiiri", Settings.hiiren("jump")]
	if rooli == "tauko":
		return [["toiminto", "pause"]]
	match _tila:
		"lista":
			match rooli:
				"paa":
					return [["nappain", KEY_ENTER]]
				"takaisin":
					return [["toiminto", "pause" if _peli() != null and _peli().menu.visible else "bell"]]
				"toinen":
					return [["toiminto", "bell"]] if _peli() != null and not _peli().menu.visible else []
				"isku":
					return [vasen]
				"pyora", "hyppy":
					return [["valilehti", -1 if rooli == "pyora" else 1]]
			return []
		"kartta":
			match rooli:
				"paa":
					return [vasen]
				"toinen":
					return [oikea]
				"isku":
					return [["toiminto", "interact"]]
				"tarkenna", "pyora":
					return [["toiminto", "bell"]]
				"hyppy":
					return [["toiminto", "jump"]]
				"takaisin", "kartta":
					return [["toiminto", "pause"]]
			return []
		"vihko":
			match rooli:
				"paa", "isku":
					return [vasen]
				"takaisin":
					return [["toiminto", "pause"]]
				"pyora":
					return [["nappain", KEY_LEFT]]
				"hyppy":
					return [["nappain", KEY_RIGHT]]
			if koodi in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]:
				return [["rulla", 1 if koodi == JOY_BUTTON_DPAD_UP else -1]]
			return []
		"pyora":
			match rooli:
				"paa", "isku":
					return [["hiiri", MOUSE_BUTTON_LEFT]]
				"takaisin":
					return [["toiminto", "pause"]]
			if koodi in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]:
				return [["rulla", 1 if koodi == JOY_BUTTON_DPAD_UP else -1]]
			return []
		"kirjoitus":
			return [["toiminto", "interact"]] if rooli == "paa" else []
	var oma := _asettelu() if _pelissa() else {}
	if _pelissa() and koodi in SUUNNAT:
		if oma.get("ristikko", "") == "rulla" and koodi in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]:
			return [["rulla", 1 if koodi == JOY_BUTTON_DPAD_UP else -1]]
		return []  # suunta: _tatit
	if oma.has(rooli):
		return [["toiminto", oma[rooli]]] if oma[rooli] != "" else []
	if _tila == "minipeli" and MINIPELI.has(rooli):
		return [["toiminto", MINIPELI[rooli]]]
	match rooli:
		"isku":
			return [vasen]
		"tarkenna":
			return [oikea]
		"takaisin":
			if not get_tree().get_nodes_in_group("esc_oma").is_empty():
				return [["toiminto", "pause"]]  # kuva tai lista, jonka Esc sulkee
			return [["toiminto", "mount"]] if _pelissa() else []
		"kyyti":
			if _pelissa():
				return []
		"pyora":
			if _pelissa():
				return []
		"juoksu":
			_juoksu = not _juoksu
			return []
		"hyppy":
			return [["toiminto", "jump"]] if _pelissa() or _tila == "ajo" else [["toiminto", "hop"]]
	return [["toiminto", TOIMINNOT[rooli]]] if TOIMINNOT.has(rooli) else []


func _nappi(koodi: int, alas: bool) -> void:
	if alas:
		if _painetut.has(koodi):
			return
		if odottaa.is_valid():
			var c := odottaa
			odottaa = Callable()
			_painetut[koodi] = []
			c.call(koodi)
			return
		var tehdyt := _teko(_rooli(koodi), koodi)
		_painetut[koodi] = tehdyt
		for t: Array in tehdyt:
			_paina(t[0], t[1], true)
	elif _painetut.has(koodi):
		var tehdyt: Array = _painetut[koodi]
		_painetut.erase(koodi)
		for t: Array in tehdyt:
			_paina(t[0], t[1], false)


func _paina(laji: String, arvo: Variant, alas: bool) -> void:
	match laji:
		"akseli":
			if not alas:
				Input.action_release("forward" if arvo == "isku" else "back")
		"nappain":
			_nappain(arvo, alas)
		"hiiri":
			_hiiren_nappi(arvo, alas)
		"valilehti":
			if alas and _peli() != null and _peli().menu.visible:
				_peli().menu.valilehti(arvo)
		"rulla":
			if alas:
				rullaa(arvo)
				_rulla_osa = -TOISTO_ALKU
		"toiminto":
			for k: int in Settings.keys_of(Settings.rivi(arvo)):
				if k != 0 and k < Settings.MOUSE_BASE:
					_nappain(k, alas)
					return
			var ev := InputEventAction.new()  # toiminnolla ei ole näppäintä
			ev.device = LAITE
			ev.action = arvo
			ev.pressed = alas
			Input.parse_input_event(ev)


func _nappain(k: int, alas: bool, toisto := false) -> void:
	var ev := InputEventKey.new()
	ev.device = LAITE
	ev.physical_keycode = k as Key
	ev.keycode = k as Key
	ev.pressed = alas
	ev.echo = toisto
	Input.parse_input_event(ev)


func _hiiren_nappi(n: int, alas: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.device = LAITE
	ev.button_index = n as MouseButton
	ev.pressed = alas
	ev.position = _osoitin()
	ev.global_position = ev.position
	if alas:
		ev.button_mask = 1 << (n - 1)
	Input.parse_input_event(ev)


## Kursori ikkunan pikseleinä.
func _osoitin() -> Vector2:
	return _kursori if _kursori.x >= 0.0 and Time.get_ticks_msec() - _warp_ms < 60 else get_window().get_final_transform() * get_viewport().get_mouse_position()


func _vapauta_kaikki() -> void:
	for k: int in _painetut.keys():
		_nappi(k, false)
	_painetut.clear()
	_suunnat_pois()
	_vasen = Vector2.ZERO
	_oikea = Vector2.ZERO
	_juoksu = false
	if _nuoli != "":
		_nappain(NUOLET[_nuoli], false)
		_nuoli = ""


func _suunnat_pois() -> void:
	for a: String in _suunnat:
		Input.action_release(a)
	_suunnat.clear()


# --- Ohjain: tatit ja ristiohjain ----------------------------------------------------------------------------------------------

static func _lepo(v: Vector2) -> Vector2:
	var l := v.length()
	return Vector2.ZERO if l < KUOLLUT else v / l * clampf((l - KUOLLUT) / (0.95 - KUOLLUT), 0.0, 1.0)


func _ristikko() -> Vector2:
	var v := Vector2.ZERO
	for k: int in SUUNNAT:
		if Input.is_joy_button_pressed(_pad, k) or _painetut.has(k):
			v += {"forward": Vector2(0, -1), "back": Vector2(0, 1), "left": Vector2(-1, 0), "right": Vector2(1, 0)}[SUUNNAT[k]]
	return v


func _tatit(dt: float) -> void:
	var v := _lepo(_vasen)
	var o := _lepo(_oikea)
	var risti := _ristikko()
	match _tila:
		"lista":
			_nuolet(v if v != Vector2.ZERO else risti, dt)
			_suuntaa({})
		"vihko":
			_nuolet(Vector2(v.x, 0.0) if v.length() > 0.0 else Vector2(risti.x, 0.0), dt)
			_suuntaa({})
			_rullaa_tasaisesti(-risti.y, dt)
			_liikuta_kursoria(o if o != Vector2.ZERO else Vector2(0.0, v.y), dt)
		"kartta":
			_suuntaa(_osiksi(v if v != Vector2.ZERO else risti))
			_liikuta_kursoria(o, dt)
		"pyora":
			_suuntaa({})
			var p := _peli()
			var s := o if o.length() >= v.length() else v
			if p != null and s.length() > 0.5:
				p._pyora.osoita_suoraan(s)
			_rullaa_tasaisesti(-risti.y, dt)
		"kirjoitus":
			_suuntaa({})
		"ajo":
			_suuntaa({"left": maxf(0.0, -v.x), "right": maxf(0.0, v.x)})
			_katse(o, dt)
		"maailma":
			_suuntaa(_osiksi(v))
			_katse(o, dt)
			if _juoksu and v.length() < 0.3:
				_juoksu = false
			if _juoksu:
				_suunnat["sprint"] = 1.0
				Input.action_press("sprint")
			elif _suunnat.has("sprint"):
				_suunnat.erase("sprint")
				Input.action_release("sprint")
		"minipeli":
			var rulla_ristissa: bool = _asettelu().get("ristikko", "") == "rulla"
			var s := _osiksi(v) if _asettelu().get("analogi", false) else _digitaalinen(_vasen)
			for a: String in _osiksi(Vector2(risti.x, 0.0 if rulla_ristissa else risti.y)):
				s[a] = 1.0
			if rulla_ristissa:
				_rullaa_tasaisesti(-risti.y, dt)
			if _juoksu:
				s["sprint"] = 1.0
				if _vasen.length() < 0.3:
					_juoksu = false
			_suuntaa(s)
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				_katse(o, dt)
			else:
				_liikuta_kursoria(o, dt)


static func _osiksi(v: Vector2) -> Dictionary:
	var d := {}
	if v.x < 0.0:
		d["left"] = -v.x
	elif v.x > 0.0:
		d["right"] = v.x
	if v.y < 0.0:
		d["forward"] = -v.y
	elif v.y > 0.0:
		d["back"] = v.y
	return d


## Minipelissä tatti on suuntanäppäin: pienempi sivusuunta ei paina toista näppäintä vahingossa.
func _digitaalinen(v: Vector2) -> Dictionary:
	var d := {}
	for par: Array in [["left", -v.x, absf(v.y)], ["right", v.x, absf(v.y)], ["forward", -v.y, absf(v.x)], ["back", v.y, absf(v.x)]]:
		var raja := KYNNYS - (0.1 if _suunnat.has(par[0]) else 0.0)
		if par[1] >= raja and par[1] >= par[2] * 0.5:
			d[par[0]] = clampf((par[1] - 0.2) / 0.7, 0.2, 1.0)
	return d


## Liikkumisen toiminnot vahvuuksina; muuttuneet vapautetaan.
func _suuntaa(uudet: Dictionary) -> void:
	for a: String in _suunnat.keys():
		if a != "sprint" and not uudet.has(a) or a == "sprint" and _tila != "maailma" and not uudet.has(a):
			_suunnat.erase(a)
			Input.action_release(a)
	for a: String in uudet:
		if uudet[a] > 0.0:
			_suunnat[a] = uudet[a]
			Input.action_press(a, uudet[a])
		elif _suunnat.has(a):
			_suunnat.erase(a)
			Input.action_release(a)


func _nuolet(v: Vector2, dt: float) -> void:
	var a := ""
	if v.length() > 0.45:
		a = ("right" if v.x > 0.0 else "left") if absf(v.x) > absf(v.y) else ("back" if v.y > 0.0 else "forward")
	if a != _nuoli:
		if _nuoli != "":
			_nappain(NUOLET[_nuoli], false)
		_nuoli = a
		_nuoli_t = -TOISTO_ALKU
		if a != "":
			_nappain(NUOLET[a], true)
		return
	if a == "":
		return
	_nuoli_t += dt
	while _nuoli_t >= TOISTO:
		_nuoli_t -= TOISTO
		_nappain(NUOLET[a], true, true)


func _rullaa_tasaisesti(s: float, dt: float) -> void:
	if absf(s) < 0.5:
		return
	_rulla_osa += dt  # ensimmäinen pykälä tuli painalluksesta (_teko)
	while _rulla_osa >= TOISTO:
		_rulla_osa -= TOISTO
		rullaa(1 if s > 0.0 else -1)


## Oikea tatti hiiren liikkeenä: kamera ja minipelien tähtäys. Pieni liike on tarkka (neliö), ja pelin oma hiiren herkkyys jaetaan pois,
## jotta hiiren säätö ei muuta ohjainta.
func _katse(o: Vector2, dt: float) -> void:
	if o == Vector2.ZERO or get_tree().paused:
		return
	var herkkyys: float = Settings.get_v("mouse_sens_fps" if CamCtl.fps or CamCtl.need_mouse else "mouse_sens")
	var ev := InputEventMouseMotion.new()
	ev.device = LAITE
	ev.relative = o * o.length() * KATSE * float(Settings.get_v("pad_sens")) / maxf(herkkyys, 0.05) * minf(dt, 0.05)
	ev.position = _osoitin()
	ev.global_position = ev.position
	ev.button_mask = Input.get_mouse_button_mask()
	Input.parse_input_event(ev)


func _liikuta_kursoria(o: Vector2, dt: float) -> void:
	if o == Vector2.ZERO or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		return
	_siirra_kursori(o * o.length() * KURSORI * get_window().size.y / 1080.0 * float(Settings.get_v("pad_sens")) * minf(dt, 0.05))


func _siirra_kursori(d: Vector2) -> void:
	var ennen := _osoitin()
	_kursori = (ennen + d).clamp(Vector2.ONE, Vector2(get_window().size) - Vector2.ONE)
	_warp_ms = Time.get_ticks_msec()
	Input.warp_mouse(get_window().get_final_transform().affine_inverse() * _kursori)
	var ev := InputEventMouseMotion.new()
	ev.device = LAITE
	ev.position = _kursori
	ev.global_position = _kursori
	ev.relative = _kursori - ennen
	ev.screen_relative = ev.relative
	ev.button_mask = Input.get_mouse_button_mask()
	Input.parse_input_event(ev)


# --- Ohjeiden napit ------------------------------------------------------------------------------------------------------------

## Näppäimen tai hiiren nimi ohjaimen nappina "(A)", "(RT)", "(LS)" jne. nappain.gd:lle, "" = ohjaimella ei ole vastinetta.
func vastine(nimi: String) -> String:
	match nimi:
		"Hiiri", "Hiiri sivulle", "Hiiri pystyyn":
			return "(RS%s)" % {"Hiiri": "", "Hiiri sivulle": "↔", "Hiiri pystyyn": "↕"}[nimi]
		"Hiiri vasen":
			return _nimi("paa" if _tila in ["kartta", "vihko", "lista"] else "isku")
		"Hiiri oikea":
			return _nimi("toinen" if _tila == "kartta" else "tarkenna")
		"Rulla", "Rulla ylös", "Rulla alas":
			return "(+%s)" % {"Rulla": "↕", "Rulla ylös": "↑", "Rulla alas": "↓"}[nimi]
		"↑", "↓", "←", "→":
			return "(+%s)" % nimi
		"←/→":
			return "(+↔)"
		"↑/↓":
			return "(+↕)"
		"Enter":
			return _nimi("paa")
	if "/" in nimi and nimi.length() > 1 and not " / " in nimi:
		var pari := nimi.split("/")
		if pari == PackedStringArray([Settings.action_key("left"), Settings.action_key("right")]):
			return "(LS↔)"
		if pari == PackedStringArray([Settings.action_key("forward"), Settings.action_key("back")]):
			return "(LS↕)" if _tila != "ajo" else "%s %s" % [_nimi("isku"), _nimi("tarkenna")]
		if pari.size() == 4:
			return "(LS)"
	for r in Settings.KEY_ROWS.size():
		if Settings.keys_of(r).any(func(k: int) -> bool: return k != 0 and k < Settings.MOUSE_BASE and Settings.key_name(k) == nimi):
			for a: String in Settings.KEY_ROWS[r][0]:
				var t := toiminnon_nappi(a)
				if t != "":
					return t
	return ""


## Toiminnon nappi ohjaimessa juuri tässä tilassa, "" = ei ole.
func toiminnon_nappi(toiminto: String) -> String:
	var pelissa := _pelissa()
	var oma := _asettelu() if pelissa else {}
	for rooli: String in oma:
		if oma[rooli] is String and oma[rooli] == toiminto:
			return _nimi(rooli)
	if _tila == "minipeli":
		for rooli: String in MINIPELI:
			if MINIPELI[rooli] == toiminto and not oma.has(rooli):
				return _nimi(rooli)
	match toiminto:
		"left", "right", "forward", "back":
			if _tila == "ajo" and toiminto in ["forward", "back"]:
				return _nimi("isku" if toiminto == "forward" else "tarkenna")
			return "(LS%s)" % {"left": "←", "right": "→", "forward": "↑", "back": "↓"}[toiminto]
		"scroll_up", "scroll_down":
			return "(+%s)" % ("↑" if toiminto == "scroll_up" else "↓")
		"inventory":
			return _nimi("pyora")
		"hop":
			return "" if pelissa else _nimi("hyppy")  # minipelissä sama näppäin on jump
	if toiminto == "mount" and pelissa:
		return _nimi("takaisin")
	if toiminto in ["pause", "bell"] and _tila == "lista" or toiminto == "pause" and _tila in ["kartta", "vihko", "pyora"]:
		return _nimi("takaisin")
	for rooli: String in TOIMINNOT:
		if TOIMINNOT[rooli] == toiminto:
			if pelissa and (oma.has(rooli) or _tila == "minipeli" and MINIPELI.has(rooli) or rooli in ["kyyti", "pyora", "kartta", "vinkki", "kello", "syo"]):
				return ""
			return _nimi(rooli)
	return ""


func roolin_nimi(rooli: String) -> String:
	return _nimi(rooli)


func _nimi(rooli: String) -> String:
	return "(%s)" % napin_tunnus(nappi(rooli))


## Napin tunnus nappien kuville (nappain.gd) ja teksteihin: Xbox-asettelun nimi, merkki vaihtaa kirjaimet.
func napin_tunnus(koodi: int) -> String:
	var n: Dictionary = {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB",
		JOY_BUTTON_RIGHT_SHOULDER: "RB", LT: "LT", RT: "RT", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_BACK: "View",
		JOY_BUTTON_START: "Menu", JOY_BUTTON_GUIDE: "Guide", JOY_BUTTON_DPAD_UP: "+↑", JOY_BUTTON_DPAD_DOWN: "+↓", JOY_BUTTON_DPAD_LEFT: "+←",
		JOY_BUTTON_DPAD_RIGHT: "+→"}
	var t: String = n.get(koodi, "Nappi %d" % koodi)
	match merkki:
		"ps":
			return {"A": "Risti", "B": "Ympyrä", "X": "Neliö", "Y": "Kolmio", "LB": "L1", "RB": "R1", "LT": "L2", "RT": "R2", "View": "Create",
				"Menu": "Options"}.get(t, t)
		"nintendo":
			return {"A": "B", "B": "A", "X": "Y", "Y": "X", "LB": "L", "RB": "R", "LT": "ZL", "RT": "ZR", "View": "-", "Menu": "+"}.get(t, t)
	return t
