extends Node
## Minipelien yhteinen lopetus (autoload Lopetus, docs/ohjaus.md, V-1002):
## - Kesken pelin lopetusnäppäintä (mount, oletuksena F) pidetään pohjassa PITO sekuntia, ja ohjerivin mittari täyttyy
##   (hint_bar.gd). Lyhyt painallus ei lopeta: F on ohjauksen D:n vieressä.
## - Ennen alkua ja tulosruudussa, jossa mitään ei menetä, riittää painallus.
## - Esc avaa tauon (menu.gd). Tauolla on "Lopeta minipeli", joka lopettaa pelin samoin kuin F.
## Minipeli kysyy joka ruutu `if Lopetus.pyydetty(kesken)` ja lopettaa itse niin kuin ennen. Ohjeriville näppäin tulee
## Lopetus.cap():lla: ohjerivi näyttää "pidä" ja mittarin, kun peli on kesken, ja pelkän näppäimen muulloin.

const PITO := 0.5  # s
const MERKKI := "¤"  # näppäimen perässä ohjetekstissä: pidettävä näppäin (hint_bar.gd piirtää mittarin)
const ASKEL := 0.1  # s: pisin yhdessä ruudussa laskettu pito, jotta napautus kesken nykäyksen ei lopeta
const TAUKO := 0.25  # s: peli ei ole kysynyt tämän ajan sisällä = se ei ole käynnissä

var _pito := -1.0  # s, < 0 = ei pohjassa (tai painettu ennen pelin alkua)
var _ika := INF  # s edellisestä kysymyksestä
var _ruudut := 99  # ruutua edellisestä kysymyksestä (hidas kone: yksi ruutu voi kestää yli TAUKO:n)
var _pyynto := false  # tauolta valittu "Lopeta minipeli"
var _kesken := true  # pelin viimeisin vastaus: pito (true) vai painallus
var _mittari := 0.0  # 0–1, näkyvä: tyhjenee pehmeästi, kun näppäin päästetään


## Autoloadina ennen peliä: laskee pidon, pelin kysymys vastaa samalla ruudulla.
func _process(delta: float) -> void:
	var dt := delta / maxf(Engine.time_scale, 0.01)
	_ika += dt
	_ruudut += 1
	if not kaynnissa():
		_pyynto = false
		_pito = -1.0
		_kesken = true
	elif Input.is_action_just_pressed("mount"):
		_pito = 0.0
	elif not Input.is_action_pressed("mount"):
		_pito = -1.0
	elif _pito >= 0.0:
		_pito += minf(dt, ASKEL)
	_mittari = clampf(_pito / PITO, 0.0, 1.0) if _pito >= 0.0 else move_toward(_mittari, 0.0, dt * 5.0)


## Kysyykö minipeli lopetusta juuri nyt (tauon rivi "Lopeta minipeli", menu.gd)?
func kaynnissa() -> bool:
	return _ika < TAUKO or _ruudut <= 2


## Haluaako pelaaja lopettaa. kesken = pelistä menettäisi jotain: näppäintä pidetään pohjassa. nappain = false: näppäin on
## muussa käytössä (kirjoittaminen), vain tauko lopettaa.
func pyydetty(kesken := true, nappain := true) -> bool:
	_ika = 0.0
	_ruudut = 0
	_kesken = kesken
	if _pyynto:
		_pyynto = false
		_pito = -1.0
		return true
	if not nappain:
		_pito = -1.0
		_mittari = 0.0
		return false
	if not kesken:
		_pito = -1.0
		_mittari = 0.0
		return Input.is_action_just_pressed("mount")
	if _pito < PITO:
		return false
	_pito = -1.0
	return true


## Tauolta (menu.gd): peli lopettaa seuraavalla ruudullaan.
func lopeta() -> void:
	_pyynto = true


## Mittarin täyttö 0–1 ohjeriville.
func osuus() -> float:
	return _mittari


## Pitääkö näppäintä pitää pohjassa juuri nyt (ohjerivin "pidä" ja mittari)?
func kesken() -> bool:
	return _kesken


## Lopetusnäppäin ohjeriville: "[F¤]" (hint_bar.gd).
func cap() -> String:
	return "[%s%s]" % [Settings.action_key("mount"), MERKKI]
