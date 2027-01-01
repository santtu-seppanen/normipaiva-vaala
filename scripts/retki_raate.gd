extends Node3D
## Raatteen Portti (retket.gd "raate"): Suomussalmen Raatteentie, talvisodan muistopaikka, taskukohtaus kuten retki_pyhakoski.gd.
## Hiljainen kävely: portti, tienvarsi ja muistokivi; vanha vierailija kertoo. Ei minipeliä, ei vitsejä. Tiedot "sanotaan"-muodossa,
## tarkistettava; paikka on tyylitelty ja sävy kunnioittava.
## Paikallinen -Z = tie jatkuu metsään (takana), +Z = parkkipaikka ja kamera. Vierailija katsoo +Z:aan. Ei istuvia hahmoja.

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Walker := preload("res://scripts/player_walker.gd")
const RetkiMaasto := preload("res://scripts/retki_maasto.gd")
const E := preload("res://scripts/retki_esineet.gd")

const S := preload("res://scripts/sisustus.gd")
const K := preload("res://scripts/kalusteet.gd")
const Forest := preload("res://scripts/forest.gd")
const Tuli := preload("res://scripts/tuli.gd")
const Lavaste := preload("res://scripts/alkulavaste.gd")
const KENTTA := [Color(0.4, 0.38, 0.35), Color(0.54, 0.51, 0.46), 1.0]
const HALF := Vector2(11.0, 8.0)

signal exited
signal acted(kind: String)

var active := false
var busy := false
var walker: CharacterBody3D
var hint := ""
var spot := ""
var legenda: RefCounted
var spots := {
	"ovi": [Vector3(6.4, 0, 4.8), "[E] Ulos: taksille takaisin lähtöpaikkaan"],
	"vierailija": [Vector3(-3.6, 0, 1.0), "[E] Juttele vanhan vierailijan kanssa"],
	"portti": [Vector3(0.0, 0, -0.2), "[E] Raatteen Portti"],
	"kivi": [Vector3(4.4, 0, -0.5), "[E] Muistokivi"],
}
var _enter_frame := -1
var _guest: Node3D
var _bubble: Label3D
var _bubble_t := 0.0
const BUBBLE_AT := Vector3(-5.6, 0.4, 2.4)  # vierailijan vasemmalla lattialla, ei hahmon päällä
const BUBBLE_FAR := 4.5


func _ready() -> void:
	_build()
	walker = Walker.new()
	walker.alusta = "gravel"
	walker.position = spots.ovi[0]
	walker.bounds = [Rect2(-HALF.x + 0.6, -HALF.y + 3.4, HALF.x * 2.0 - 1.2, HALF.y * 2.0 - 3.8)]
	add_child(walker)
	RetkiMaasto.kamera(walker)


func enter() -> void:
	active = true
	_enter_frame = Engine.get_process_frames()
	walker.position = spots.ovi[0] + Vector3(-2.6, 0, -0.9)
	walker.rotation.y = B.yaw_to(Vector3(-1, 0, -1))
	walker.visible = true
	walker.activate()


func leave() -> void:
	active = false
	walker.controls_enabled = false


func block_interact() -> void:
	_enter_frame = Engine.get_process_frames()


func say(text: String, t := 4.5) -> void:
	_bubble.text = text
	_bubble_t = t
	_guest.play("Idle_Talking", 0.2)


func _process(delta: float) -> void:
	_bubble_t -= delta
	if _bubble.text != "" and (_bubble_t <= 0.0 or (active and walker.position.distance_to(_guest.position) > BUBBLE_FAR)):
		_bubble.text = ""
		_guest.play("Idle", 0.3)
	if not active or busy or not walker.controls_enabled:
		hint = ""
		return
	var p := walker.position
	var best := ""
	var bd := 1.8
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


# --- Rakennus -------------------------------------------------------------------------------

func _solid(size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	return B.solid(self, size, pos, col)


## Kivikenttä: tiheästi pystyyn asetettuja luonnonkiviä soralla. Oikealla monumentilla kiviä on noin 17 000, tässä 1 700 lähimpänä.
func _kivikentta() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1939
	for laji in 3:
		var kohdat: Array[Transform3D] = []
		for i in 700:
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf())
			var p := Vector3(20.0 + cos(a) * r * 14.4, 0, -17.0 + sin(a) * r * 11.0)
			if Vector2(p.x - 18.0, p.z + 17.0).length() < 4.4 or RetkiMaasto.polkuun([[Vector2(9.0, -2.4), Vector2(14.0, -8.0), Vector2(17.0, -14.0)], 1.7], Vector2(p.x, p.z)) < 0.3:
				continue
			var k := rng.randf_range(0.16, 0.34)
			kohdat.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.2)) * Basis.from_scale(Vector3(k, k * rng.randf_range(1.1, 1.9), k * 0.85)), p + Vector3(0, k * 0.55, 0)))
		Lavaste._monta(self, B.kivi_mesh(laji, 1.0), kohdat, RetkiMaasto.kivipinta(Color(0.5, 0.49, 0.48), 0.2)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _build() -> void:
	# Raatteentie kulkee portin läpi metsään (-Z); oikealla avautuu Talvisodan monumentin kivikenttä, jossa on kivi jokaista kaatunutta
	# kohti ja keskellä Avara syli (Erkki Pullinen, 105 kelloa).
	RetkiMaasto.luo(self, HALF, {"siemen": 13, "polut": [[[Vector2(0, 33), Vector2(0, 0), Vector2(0, -14), Vector2(-3, -30), Vector2(-10, -64)], 3.2, RetkiMaasto.SORA],
			[[Vector2(1.0, 0.8), Vector2(4.6, 0.2), Vector2(9.0, -2.4), Vector2(14.0, -8.0), Vector2(17.0, -14.0)], 1.5, RetkiMaasto.SORA]],
		"laikut": [[Vector2(20.0, -17.0), Vector2(15.0, 11.5), KENTTA]], "tasainen": [Rect2(4, -30, 34, 26)],
		"tyhjat": [Rect2(3.6, -2.6, 2.2, 1.6)],
		"metsa": {"n": 190, "osuudet": Vector3(0.6, 0.3, 0.1), "h": Vector2(8, 14), "pois": [Rect2(4.5, -30.0, 32.0, 27.0)]},
		"puut": [[-7.2, -4.2, 11.0, Forest.PINE], [-10.6, -1.6, 12.0, Forest.PINE], [-5.6, -7.4, 10.0, Forest.SPRUCE]],
		"nurmi": [Color(0.24, 0.31, 0.13), Color(0.38, 0.39, 0.19), 0.03], "ruoho": 8.0, "ruoho_h": 0.12, "kivet": 40})
	_kivikentta()
	E.avara_syli(self, Vector3(18.0, 0, -17.0))
	# Portti: kaksi harmaakivipylvästä ja niiden päällä kivipalkki.
	for sx: float in [-1.0, 1.0]:
		E.muuri(self, Vector3(sx * 1.95 - 0.5, 0, -1.2), Vector3(sx * 1.95 + 0.5, 0, -1.2), 1.0, [3.2, 3.2], {"row_h": 0.32, "stone_len": 0.5})
	S.laatikko(self, Vector3(5.2, 0.5, 1.1), Vector3(0, 3.45, -1.2), RetkiMaasto.kivipinta(Color(0.45, 0.45, 0.45), 0.25))
	# Muistokivi (oikealla): kookas luonnonkivi, soihtu ja kukkalaite sen edessä.
	RetkiMaasto.kivi(self, Vector3(4.6, -0.2, -1.85), Vector3(0.95, 1.2, 0.5), 1, 0.15, Color(0.52, 0.51, 0.5), 0.25)
	S.laatikko(self, Vector3(1.3, 0.85, 0.06), Vector3(4.6, 1.05, -1.4), RetkiMaasto.kivipinta(Color(0.33, 0.33, 0.34), 0.0))
	E.este(self, Vector3(1.7, 1.6, 0.9), Vector3(4.6, 0.8, -1.8))
	S.osa(self, B.cyl(0.035, 0.045, 0.75, 12), Vector3(3.35, 0.37, -1.55), K.rosteri(Color(0.2, 0.19, 0.18)))
	S.osa(self, B.cyl(0.17, 0.09, 0.14, 18), Vector3(3.35, 0.8, -1.55), K.rosteri(Color(0.2, 0.19, 0.18)))
	var soihtu := Node3D.new()
	soihtu.name = "Soihtu"
	soihtu.position = Vector3(3.35, 0.84, -1.55)
	add_child(soihtu)
	Tuli.liekit(soihtu, 0.5)
	(soihtu.get_node("Savu") as CPUParticles3D).emitting = false  # kaasuliekki ei savua
	(soihtu.get_node("Hehku") as OmniLight3D).omni_range = 2.0
	for i in 14:  # havuseppele valkoisin kukin
		var a := TAU * i / 14.0
		S.osa(self, B.sphere(0.06, 8), Vector3(5.1 + cos(a) * 0.2, 0.16 + sin(a) * 0.17, -1.22 - sin(a) * 0.05), B.mat(Color(0.92, 0.9, 0.86) if i % 4 == 0 else Color(0.1, 0.22, 0.1)))
	# Kyltit (kallistettu kameraa kohti, iso fontti).
	var bg := Color(0.16, 0.18, 0.2)
	var fg := Color(0.95, 0.93, 0.85)
	var edge := Color(0.55, 0.55, 0.52)
	var t1 := B.sign_plate(self, "RAATTEEN PORTTI", bg, fg, 0.34, 72, edge, "antiikva", {"laji": Kyltit.PUU, "yksi": true})
	t1.position = Vector3(0.0, 3.45, -0.63)  # kivipalkin (etupinta z -0,65) edessä kiinni
	var info := B.sign_plate(self, "RAATTEENTIE\nSuomussalmi\ntalvisota 1939–1940", bg, fg, 0.34, 60, edge, "antiikva", {"laji": Kyltit.PUU, "yksi": true, "otsikko": true})
	info.position = Vector3(7.4, 1.5, 2.0)  # polun oikealla puolella: ei pelaajan ja kameran välissä
	info.rotation_degrees.x = -35.0
	Kyltit.jaloille(info)
	E.kyltti_este(self, info)
	var t3 := B.sign_plate(self, "TALVISODAN\nUHREILLE", bg, fg, 0.34, 60, edge, "antiikva", {"laji": Kyltit.PUU, "yksi": true})
	Kyltit.skaalaa(t3, 0.5)  # laatta muistokiven etupinnassa (z -1,35, leveys 1,4)
	t3.position = Vector3(4.6, 1.05, -1.35)
	# Vanha vierailija (katsoo +Z:aan).
	_guest = Looks.make(self, {"shirt": Color(0.3, 0.33, 0.38), "tuck": true, "pants": Color(0.22, 0.22, 0.25),
		"shoes": Color(0.12, 0.1, 0.08), "shoe": "kavelykenka", "hair": "Hair_SimpleParted", "old": true, "hair_color": Color(0.75, 0.75, 0.77), "height": 1.72})
	_guest.position = Vector3(-3.6, 0, 0.2)
	_guest.rotation.y = B.yaw_to(Vector3(0, 0, 1))
	_guest.play("Idle", 0.0)
	_bubble = B.bubble(self, BUBBLE_AT, Color.WHITE, 0.9)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 4.0, 2.0)
	lamp.light_color = Color(0.95, 0.95, 1.0)
	lamp.light_energy = 0.9
	lamp.omni_range = 12.0
	add_child(lamp)
