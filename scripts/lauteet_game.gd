extends "res://scripts/laituri_game.gd"
## Savusaunan lauteiden korjaus (Santun homma saunakorjaus, vaihe lauteet): sama peli kuin laiturin korjaus (laituri_game.gd:
## sorkkarauta, uusi lankku, naulaus peukaloineen), mutta savusaunan sisällä ylälauteen keskijänteellä. Pelaaja seisoo
## lattialla alalauteen edessä ja kumartuu ylälauteen yli; työvalona myrskylyhty lauteilla, uudet lankut pinossa viereisellä
## jänteellä ja naulat kahvipurkissa. Irti väännetyt lahot lankut lentävät lattialle kasaan. Santtu katsoo ovelta ja kommentoi.
## mokki.gd:n savusaunan lapsi kehyksessä sauna_patch: origo etummaisen korjattavan lankun keskellä 31 mm pinnan alla,
## +Z takaseinään päin (pelaajasta poispäin), +X = pelaajan vasen (ikkunaseinä).

const Tyo := preload("res://scripts/savusauna_tyo.gd")

const RIVIT := {
	"start": [["santtu", "Lahot lankut pois, uudet tilalle. Naulat on purkissa."], ["santtu", "Naula päähän, ei peukaloon."],
		["santtu", "Lyhty on lauteilla, niin näkee mihin lyö."]],
	"pry": [["santtu", "Väännä vaan, ne on nokeentunu kiinni."], ["santtu", "Sorkkarauta rakoon ja painoa päälle."]],
	"pried": [["santtu", "Irti on! Tuo menee pesään."], ["santtu", "Kato miten pehmee. Siitä ois joku tullu läpi."]],
	"placed": [["santtu", "Kuusilankkua. Kestää kosteutta."], ["santtu", "Uus lankku paikalleen. Sydänpuoli alas."]],
	"nail": [["santtu", "Hyvä isku!"], ["santtu", "Noin se uppoaa."]],
	"set": [["santtu", "Noin, pystyssä pysyy. Nyt peukalo pois ja kunnolla."], ["santtu", "Kevyesti alkuun, sitten täysillä."]],
	"nail_done": [["santtu", "Kanta upoksiin, ettei polta takapuolta."], ["santtu", "Siinä se on."]],
	"bent": [["santtu", "Naula meni vinoon. Pois ja uus."], ["santtu", "Ei sitä noin hakata!"], ["santtu", "Banaani. Vedä pois."]],
	"glance": [["santtu", "Lipsahti. Suoraan päälle."], ["santtu", "Kanta on keskellä, ei vieressä."]],
	"pull": [["santtu", "Uus naula purkista. Niitä on."], ["santtu", "Vasaran takaosalla saa irti."]],
	"thumb": [["santtu", "Peukalo ei oo naula!"], ["santtu", "Ei sitä noin hakata! Kato mihin lyöt."],
		["santtu", "No voi... kiulussa on kylmää vettä."], ["santtu", "Kiroile vaan, savusaunassa saa."]],
	"miss": [["santtu", "Ohi. Lankku ei oo vihollinen."], ["santtu", "Tähtää naulaan."]],
	"plank_done": [["santtu", "Lankku valmis! Seuraava."], ["santtu", "Hyvin kantaa."]],
	"done": [["santtu", "Lauteet kunnossa! Istumaan kelpaa."]],
	"idle": [["santtu", "Ei ne lauteet itestään korjaannu."], ["santtu", "Joko kahvitauko?"]],
}

## Lattia pelin kehyksessä (mokki.gd: lattian pinta 0,09 rungon kehyksessä).
const LATTIA := 0.09 - (Mokki.LAUDE_PINTA - 0.031)
const PINO := Vector3(-1.14, 0.031, 0.16)  # uusien lankkujen pino viereisellä, pidemmällä jänteellä (pelaajan oikealla)
const PURKKI := Vector3(0.78, 0.031, 0.16)  # naulapurkki vasemmalla jänteellä
const LYHTY := Vector3(-0.3, 0.031, 0.8)  # myrskylyhty takimmaisella lankulla
const OVI := Vector3(0.625, -0.1, -1.85)  # oviaukon keskikohta ja ikkuna (päivänvalo)
const IKKUNA := Vector3(1.3, 0.25, -0.15)

var _lyhty: Node3D
var _pino: Array[Node3D] = []
var _kasa := 0  # lattialle lentäneitä lahoja lankkuja


func _init() -> void:
	super()
	jako = Mokki.LAUDE_JAKO
	lauta = Mokki.LAUDE_LANKKU
	naula_x = Mokki.LAUDE_NAULA_X
	vari_laho = Mokki.LAUDE_LAHO
	vari_uusi = Mokki.LAUDE_UUSI
	# Vääntäessä seistään lattialla alalauteen edessä (silmä 1,7 m lattiasta, katto on matalalla): rauta loivemmassa kulmassa kuin
	# laiturilla, jotta kahva jää yhtä paljon hartioiden alle ja ranteet pysyvät rajoissa.
	polvi = Vector2(0.72, -0.74)
	rauta_kulma = 0.62
	kumarrus = Vector3(-0.1, 0.46, -0.4)
	perus_y = 0.82  # sama rungon kumarrus vääntäessä kuin laiturilla (k = 0,28)
	eye = Vector3(0.0, 0.72, -0.72)
	_pitch = -0.8
	tuuli = false  # sisällä ei tuule
	lines = RIVIT
	sanat = {"laudat": "Lankut", "lauta": "lankku", "valmis": "Lauteet kunnossa!", "tahtaa": "Tähtää lauteiden lankkuun"}
	help_text = "%s väännä, aseta lankku, napauta naulaa (pohjassa: kova isku)   %s vedä vino naula pois   %s lopeta" % [
		Settings.cap("interact", "Hiiri vasen"), Settings.cap("bell", "Hiiri oikea"), Settings.cap("mount")]
	watcher_spots = {"santtu": Vector3(0.625, -0.88, -2.4)}  # terassilla oviaukossa, katse sisään pelaajaan
	watch_at = Vector3(0, 0.2, -0.6)


func _start() -> void:
	super._start()
	if kota != null and kota.has_method("sauna_katto_esiin"):
		kota.sauna_katto_esiin()  # kamera on sisällä: katto ja nokinen sisäkatto näkyviin
	_lyhty = Tyo.lyhty(self, LYHTY)
	Tyo.paivanvalo(self, OVI, IKKUNA)
	for k in SLOTS:
		var p := Mokki.deck_plank(self, PINO + Vector3(0.02 * k - 0.02, lauta.y / 2.0 + k * (lauta.y + 0.001), 0.012 * (k % 2)), vari_uusi.darkened(0.03 * k),
			300 + k, lauta)
		p.rotation.y = 0.03 * (k - 1)
		_pino.append(p)
	_build_purkki()
	_paivita_pino()


## Naulapurkki: vanha peltinen kahvipurkki, josta naulojen kannat pilkottavat, ja pari naulaa vieressä lankulla.
func _build_purkki() -> void:
	var p := Node3D.new()
	p.position = PURKKI
	add_child(p)
	var pelti := StandardMaterial3D.new()
	pelti.albedo_color = Color(0.5, 0.2, 0.14)
	pelti.metallic = 0.3
	pelti.roughness = 0.6
	B.mesh(p, B.cyl(0.046, 0.046, 0.105, 20), Vector3(0, 0.0525, 0), Color.WHITE).material_override = pelti
	B.mesh(p, B.cyl(0.0475, 0.0475, 0.006, 20), Vector3(0, 0.102, 0), Color(0.6, 0.6, 0.62))  # yläreunan sauma
	B.mesh(p, B.cyl(0.0475, 0.0475, 0.006, 20), Vector3(0, 0.003, 0), Color(0.6, 0.6, 0.62))
	B.mesh(p, B.cyl(0.0465, 0.0465, 0.045, 20), Vector3(0, 0.055, 0), Color(0.86, 0.8, 0.62))  # haalistunut etiketti
	B.mesh(p, B.cyl(0.042, 0.042, 0.002, 16), Vector3(0, 0.07, 0), Color(0.12, 0.11, 0.1))  # purkin sisus
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for k in 9:  # naulat purkissa pystyssä ja vinossa
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.0, 0.03)
		var n := B.mesh(p, B.cyl(0.0022, 0.0022, 0.09, 6), Vector3(cos(a) * r, 0.072 + rng.randf_range(0.0, 0.025), sin(a) * r), NAIL)
		n.rotation = Vector3(rng.randf_range(-0.25, 0.25), 0, rng.randf_range(-0.25, 0.25))
		var kanta := B.mesh(n, B.cyl(0.006, 0.006, 0.002, 8), Vector3(0, 0.046, 0), NAIL.lightened(0.15))
		kanta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 3:  # irtonaulat lankulla
		var n := B.mesh(p, B.cyl(0.0022, 0.0022, 0.09, 6), Vector3(0.09 + k * 0.022, 0.0025, 0.02 - k * 0.03), NAIL, Vector3(90, 20.0 + k * 35.0, 0))
		B.mesh(n, B.cyl(0.006, 0.006, 0.002, 8), Vector3(0, 0.046, 0), NAIL.lightened(0.15))


## Pinossa on yhtä monta uutta lankkua kuin lauteilta vielä puuttuu.
func _paivita_pino() -> void:
	var jaljella := state.filter(func(sl): return sl.s == "laho" or sl.s == "tyhja").size()
	for k in _pino.size():
		_pino[k].visible = k < jaljella


func _piirra_laudat() -> void:
	Mokki.lauteet_laudat(patch, state, false)
	_paivita_pino()


func _tick(delta: float) -> void:
	super._tick(delta)
	Tyo.lepatus(_lyhty, _t)


## Irti väännetty laho lankku nousee lauteilta ja lentää olan yli lattialle kasaan (pysyy siinä pelin loppuun).
func _fly_plank(i: int) -> void:
	var m := Mokki.laho_lankku(self, Vector3(0, 0.07, i * jako), i, 0)
	_add_debris(m, -1.0)
	var paikka := Vector3(1.0 + 0.07 * _kasa, LATTIA + lauta.y / 2.0 + 0.012 * _kasa, -1.02 + 0.05 * _kasa)
	var kulma := PI / 2.0 + 0.22 * (_kasa - 1)
	_kasa += 1
	var laki := Vector3(0.55, 0.42, i * jako - 0.45)
	var tw := create_tween()
	tw.tween_property(m, "position", laki, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(m, "rotation", Vector3(0.5, kulma * 0.5, 0.3), 0.3)
	tw.tween_property(m, "position", paikka, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(m, "rotation", Vector3(0.0, kulma, 0.0), 0.45)
	tw.tween_callback(func() -> void:
		Sfx.play("step_wood", -6.0, 0.7)
		_shake = maxf(_shake, 0.12))
