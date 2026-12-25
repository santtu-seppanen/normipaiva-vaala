extends Node3D
## Teeriniemen leirintäalue ja istutettu kalalampi (retket.gd "lampi"): taskukohtaus kuten taneli_interior.gd.
## Tiskiltä ostetaan kalalupa (main.gd), lammella onkiminen (shore_fish_game.gd, tila `stocked`). Kävely player_walker.gd:llä.
## Paikallinen -Z = tiski ja mökki (takaseinä), +Z = parkkipaikka ja tie (kamera), lampi oikealla (+X).
## Kalastajan paikka on lammen eteläpenkka (fish_spot), vedelle päin -Z.

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Walker := preload("res://scripts/player_walker.gd")
const RetkiMaasto := preload("res://scripts/retki_maasto.gd")
const E := preload("res://scripts/retki_esineet.gd")
const Vehicles := preload("res://scripts/vehicles.gd")

const S := preload("res://scripts/sisustus.gd")
const K := preload("res://scripts/kalusteet.gd")
const Forest := preload("res://scripts/forest.gd")
const HALF := Vector2(15.0, 10.0)
const POND := Rect2(0.0, -8.0, 14.0, 10.0)  # lampi (paikallinen xz): x 0..14, z -8..2
const WATER_Y := -0.1  # veden pinta (penkat y = 0)

signal exited
signal acted(kind: String)

var active := false
var busy := false
var walker: CharacterBody3D
var hint := ""
var spot := ""
var spots := {
	"ovi": [Vector3(-12.0, 0, 6.4), "[E] Taksille: takaisin Vaalaan"],
	"tiski": [Vector3(-7.0, 0, -3.4), "[E] Leirintäalueen tiski: kalalupa"],
	"lampi": [Vector3(5.5, 0, 2.6), "[E] Onkimaan kalalammelle"],
}
var _enter_frame := -1
var _clerk: Node3D
var _bubble: Label3D
var _bubble_t := 0.0
var _fish: Array = []  # [Node3D, kulma, säde, nopeus, keskipiste]
var _t := 0.0


func _ready() -> void:
	_build()
	walker = Walker.new()
	walker.alusta = "grass"
	walker.position = spots.ovi[0]
	# Lampi on aukko lattiassa: länsipuoli ja eteläpenkka (rectit limittyvät, ettei väliin jää juuttumiskohtaa).
	walker.bounds = [Rect2(-HALF.x, -HALF.y, HALF.x + POND.position.x + 0.3, HALF.y * 2.0),
		Rect2(-1.0, POND.end.y + 0.3, HALF.x + 1.0, HALF.y - POND.end.y - 0.3)]
	add_child(walker)
	RetkiMaasto.kamera(walker)


func enter() -> void:
	active = true
	_enter_frame = Engine.get_process_frames()
	walker.position = spots.ovi[0] + Vector3(2.7, 0, -1.6)  # puomin tolppien (x -10,5 ja -8,2) välistä sisään
	walker.rotation.y = B.yaw_to(Vector3(1, 0, -1))
	walker.visible = true
	walker.activate()
	say("Tervetuloa Teeriniemeen! Kalaonkeen tarvii luvan, tiskille vaan.")


func leave() -> void:
	active = false
	walker.controls_enabled = false


func block_interact() -> void:
	_enter_frame = Engine.get_process_frames()


func say(text: String, t := 3.6) -> void:
	_bubble.text = text
	_bubble_t = t
	_clerk.play("Idle_Talking", 0.2)


## Kalastajan paikka maailmankoordinaateissa (lammen eteläpenkka) ja suunta vedelle.
func fish_spot() -> Vector3:
	return to_global(Vector3(5.5, 0, 2.4))


func fish_dir() -> Vector3:
	return Vector3(0, 0, -1)


func water_y() -> float:
	return global_position.y + WATER_Y


## Onko maailmankoordinaattipiste lammen vettä (pieni reunavara rantaruovikolle).
func is_water(p: Vector3) -> bool:
	var q := to_local(p)
	return POND.grow(-0.3).has_point(Vector2(q.x, q.z))


func _process(delta: float) -> void:
	_t += delta
	_bubble_t -= delta
	if _bubble.text != "" and _bubble_t <= 0.0:
		_bubble.text = ""
		_clerk.play("Idle", 0.3)
	for f in _fish:
		f[1] += delta * f[3]
		var c: Vector3 = f[4]
		var a: float = f[1]
		f[0].position = c + Vector3(cos(a), 0, sin(a)) * f[2]
		f[0].rotation.y = -a  # kulkee ympyrää vastapäivään: pää menosuuntaan
	if not active or busy or not walker.controls_enabled:
		hint = ""
		return
	var p := walker.position
	var best := ""
	var bd := 1.6
	for id in spots:
		var d := Vector2(p.x - spots[id][0].x, p.z - spots[id][0].z).length()
		if d < bd:
			bd = d
			best = id
	hint = ""
	spot = best
	if best == "":
		return
	hint = spots[best][1]
	if not Input.is_action_just_pressed("interact") or Engine.get_process_frames() == _enter_frame:
		return
	if best == "ovi":
		exited.emit()
	else:
		acted.emit(best)


func _on_test_exit() -> void:
	exited.emit()


# --- Rakennus -------------------------------------------------------------------------------

func _solid(size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	return B.solid(self, size, pos, col)


func _build() -> void:
	# Leirintäalue: nurmi, hiekkapolut tiskiltä lammelle ja tielle, asfalttitie, kalalampi ja ympärillä mäntykangas.
	RetkiMaasto.luo(self, HALF, {"siemen": 3, "polut": [[[Vector2(-7, 9), Vector2(-7, 4), Vector2(-7, -3.4)], 1.5, RetkiMaasto.HIEKKA],
			[[Vector2(-9.4, 9), Vector2(-9.4, 5.2), Vector2(-8.6, 3.2), Vector2(-7, 2.0)], 1.7, RetkiMaasto.HIEKKA],
			[[Vector2(-7, -3.0), Vector2(-3.5, -2.9), Vector2(-1.2, -1.2), Vector2(1.6, 3.2), Vector2(6.0, 3.4)], 1.3, RetkiMaasto.HIEKKA],
			[[Vector2(-70, 8.9), Vector2(-15, 8.8), Vector2(15, 8.8), Vector2(70, 9.6)], 3.2, RetkiMaasto.ASFALTTI]],
		"laikut": [[Vector2(-7.0, -4.6), Vector2(3.4, 1.3), RetkiMaasto.HIEKKA], [Vector2(-3.0, 5.0), Vector2(1.7, 1.4), RetkiMaasto.HIEKKA],
			[Vector2(-12.0, -2.6), Vector2(2.2, 3.1), RetkiMaasto.SORA]],
		"vedet": [{"alue": POND.grow(-0.15), "y": WATER_Y, "syv": 0.75, "ranta": 1.1, "mutka": 0.3, "syva": Color(0.07, 0.17, 0.16), "lapi": 0.55, "aalto": 0.4, "aallokko": 0.45}],
		"tyhjat": [Rect2(-10.8, -9.6, 7.6, 5.0), Rect2(-13.4, -5.2, 2.8, 6.4), Rect2(-13.2, -0.3, 2.8, 3.4), Rect2(-3.2, -1.2, 2.4, 2.4), Rect2(-19.4, 7.2, 5.2, 2.4)],
		"metsa": {"n": 150, "osuudet": Vector3(0.55, 0.3, 0.15), "h": Vector2(8, 14)},
		"puut": [[-14.3, 4.4, 9.0, Forest.PINE], [-13.6, -7.4, 11.0, Forest.PINE], [-1.6, -8.8, 10.0, Forest.SPRUCE], [1.0, -9.5, 9.0, Forest.BIRCH], [14.7, -9.2, 10.0, Forest.PINE],
			[14.8, 3.8, 8.0, Forest.BIRCH], [-2.2, -6.2, 8.5, Forest.PINE]],
		"ruoho": 16.0, "ruoho_h": 0.085, "kukat": [["kakkara", Rect2(-14, -9, 28, 16), 60], ["kakkara", Rect2(-14, -9, 28, 16), 60]], "kivet": 36, "varvut": 1300})
	RetkiMaasto.tieviivat(self, -36.0, 36.0, 8.8, 3.2)
	# Ruovikko lammen länsi- ja pohjoisreunalla sekä eteläreunan päissä (kalastuspaikka jää auki), lumpeita selällä.
	var reeds: Array[Vector2] = []
	for i in 16:
		reeds.append(Vector2(POND.position.x + 0.45 + 0.12 * sin(i * 2.1), POND.position.y + 0.7 + i * 0.55))
	for i in 26:
		reeds.append(Vector2(POND.position.x + 0.8 + i * 0.5, POND.position.y + 0.5 + 0.15 * sin(i * 1.7)))
	for i in 5:
		reeds.append(Vector2(POND.position.x + 0.6 + i * 0.5, POND.end.y - 0.45))
		reeds.append(Vector2(POND.end.x - 0.6 - i * 0.5, POND.end.y - 0.45))
	E.ruovikko(self, reeds, WATER_Y - 0.25)
	E.lumpeet(self, [Vector2(9.5, -5.5), Vector2(11.5, -2.0), Vector2(3.5, -6.2), Vector2(12.8, -6.4), Vector2(2.2, -3.0)], WATER_Y)
	# Istutetut kalat: vaaleanpunertava kirjolohi ja ruskea taimen kiertävät lammessa (varjot veden alla).
	for i in 7:
		var f := Node3D.new()
		add_child(f)
		var rainbow := i % 3 != 0
		var col := Color(0.5, 0.42, 0.42) if rainbow else Color(0.32, 0.25, 0.15)
		var body := B.mesh(f, B.sphere(0.5, 8), Vector3.ZERO, col)
		body.scale = Vector3(0.18, 0.08, 0.5 if rainbow else 0.62)
		B.mesh(f, B.boxm(Vector3(0.14, 0.01, 0.12)), Vector3(0, 0, -0.3), col.darkened(0.15))
		f.position.y = WATER_Y - 0.12
		var cen := Vector3(POND.get_center().x + sin(i * 2.1) * 2.5, WATER_Y - 0.12, POND.get_center().y + cos(i * 1.7) * 1.6)
		_fish.append([f, i * 0.9, 1.0 + (i % 3) * 0.55, 0.45 + (i % 4) * 0.12, cen])
	# Konttori: hirsimökki, palveluluukku tiskeineen ja kyltti räystään alla.
	E.hirsimokki(self, Vector3(-7.0, 0, -7.6), Vector3(7.0, 2.6, 3.2), {"etu": [[2.0, 5.0, 0.95, 1.95]]}, Color(0.17, 0.15, 0.14), 0.42)
	E.este(self, Vector3(7.0, 2.7, 3.2), Vector3(-7.0, 1.35, -7.6))
	S.laatikko(self, Vector3(3.4, 1.4, 0.02), Vector3(-7.0, 1.45, -8.4), B.mat(Color(0.16, 0.12, 0.09)))  # hämärä sisätila luukun takana
	for sx: float in [-1.0, 1.0]:
		S.puu(self, Vector3(0.1, 1.2, 0.26), Vector3(-7.0 + sx * 1.52, 1.45, -5.98), Color(0.86, 0.84, 0.76))
	S.puu(self, Vector3(3.24, 0.1, 0.26), Vector3(-7.0, 2.0, -5.98), Color(0.86, 0.84, 0.76))
	S.puu(self, Vector3(3.24, 0.05, 0.34), Vector3(-7.0, 0.92, -5.95), Color(0.7, 0.55, 0.36))
	for i in 24:
		S.puu(self, Vector3(0.135, 0.95, 0.03), Vector3(-8.63 + i * 0.1417, 0.5, -4.87), Color(0.55, 0.38, 0.22).darkened(0.05 * (i % 3)))
	S.puu(self, Vector3(3.55, 0.05, 0.78), Vector3(-7.0, 1.03, -5.2), Color(0.68, 0.5, 0.31))
	for sx: float in [-1.0, 1.0]:
		S.puu(self, Vector3(0.05, 0.98, 0.66), Vector3(-7.0 + sx * 1.68, 0.5, -5.2), Color(0.5, 0.35, 0.2))
	E.este(self, Vector3(3.4, 1.0, 0.7), Vector3(-7.0, 0.5, -5.2))
	S.laatikko(self, Vector3(0.21, 0.012, 0.3), Vector3(-6.0, 1.062, -5.15), B.mat(Color(0.95, 0.95, 0.9)), Vector3(0, 12, 0))  # lupavihko
	S.osa(self, B.cyl(0.05, 0.045, 0.1, 14), Vector3(-7.9, 1.1, -5.25), K.emali(Color(0.75, 0.12, 0.1)))  # matopurkki
	var plate := B.sign_plate(self, "TEERINIEMEN LEIRINTÄALUE\nKALALUPA 8 mk", Color(0.1, 0.3, 0.2), Color(1, 0.95, 0.8), 0.34, 40, Color(1, 0.95, 0.8), "funkis", {"laji": Kyltit.PUU, "yksi": true, "otsikko": true})
	plate.position = Vector3(-7.0, 2.66 + float(plate.get_meta("height")) / 2.0, -5.36)  # räystäslaudan (etupinta z -5,42) edessä
	_clerk = Looks.make(self, {"model": "female", "shirt": Color(0.2, 0.45, 0.35), "pants": Color(0.25, 0.25, 0.3),
		"shoes": Color(0.2, 0.15, 0.12), "shoe": "kavelykenka", "hair": "Hair_Buns", "hair_color": Color(0.6, 0.45, 0.25), "height": 1.66})
	_clerk.position = Vector3(-7.0, 0, -5.75)
	_clerk.rotation.y = B.yaw_to(Vector3(0, 0, 1))
	_clerk.play("Idle", 0.0)
	_bubble = B.bubble(_clerk, Vector3(0, 1.85, 0), Color.WHITE, 0.7)
	# Lampun ohjetaulu penkalla.
	var info := B.sign_plate(self, "ISTUTETTU KALALAMPI\nTaimen · Kirjolohi\nLupa tiskiltä · Onki 8 matoa", Color(0.95, 0.93, 0.82), Color(0.1, 0.2, 0.3), 0.26, 32, Color(0.1, 0.3, 0.2), "funkis", {"laji": Kyltit.EMALI, "yksi": true, "otsikko": true})
	info.position = Vector3(1.4, 1.55, 3.64)
	Kyltit.jaloille(info, 0.0, false)
	E.kyltti_este(self, info)
	# Portti (puomi ylhäällä, joten tulija kävelee läpi), odottava taksi, asuntovaunu, teltta, nuotiopaikka ja piknikpöytä.
	E.puomi(self, Vector3(-10.5, 0, 5.8), 2.3, true)
	E.taksi(self, Vector3(-16.8, 0, 8.3))  # tulopaikan vasemmalla puolella, ei pelaajan ja kameran välissä
	E.asuntovaunu(self, Vector3(-12.0, 0, -2.9))
	E.teltta(self, Vector3(-11.8, 0, 1.4))
	E.nuotiopaikka(self, Vector3(-3.0, 0, 5.0))
	E.piknikpoyta(self, Vector3(-2.0, 0, 0.0))
	# Aurinkoinen kesäpäivä: lämmin valo mökin kohdalle.
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(-7.0, 3.5, -3.0)
	lamp.light_color = Color(1.0, 0.9, 0.7)
	lamp.light_energy = 0.7
	lamp.omni_range = 9.0
	add_child(lamp)
