extends Node3D
## Tynnyrisaunan korjauspelin isäntä laavulla (#165, tynnyri_korjaus_game.gd): kodan minipelien pohja
## (kota_minigame.gd) tarvitsee isännältä maan korkeuden (h), kulkuesteet (walk_free) ja katsojan (watcher_*).
## Solmu asetetaan tynnyrisaunan kehykseen (vaala.gd barrel_frame: perävaunun keskipiste maan tasossa, +Z ovelle ja
## järvelle, +X kasan puoli), joten pelin koordinaatit ovat saunan paikallisia. Santtu istuu kannolla kasan takana
## ja katsoo työtä; mökin oma Santtu piilotetaan pelin ajaksi (main.gd _tynnyri_korjaus).

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Pihatyokalut := preload("res://scripts/pihatyokalut.gd")

## Santun kanto saunan kehyksessä: kasan (2,6, 0,9) takana kohti järveä, katse saunan kylkeen.
const KANTO := Vector3(3.9, 0, 2.6)
const KATSE := Vector3(1.2, 0, 0.0)

var vl: Node3D  # vaala.gd (h maailman paikallisessa kehyksessä)
var santtu: Node3D
var _bubble: Label3D
var _bubble_t := 0.0


## Rakentaa kannon ja istuvan Santun (kutsutaan, kun solmu on puussa ja kehyksessä).
func setup(vaala: Node3D, santtu_look: Dictionary) -> void:
	vl = vaala
	var gy := h(KANTO.x, KANTO.z)
	var front := Vector3(KATSE.x - KANTO.x, 0, KATSE.z - KANTO.z).normalized()
	# Kuten mökin kanto (mokki.gd SANTTU_SEAT, SEAT_OVER_ROOT): juuri 0,33 m kannon etupuolella ja 5 cm maan päällä,
	# pinta SEAT_OVER_ROOT juuren yllä. Tyvi 5 cm maan sisään.
	var top := gy + 0.05 + Mokki.SEAT_OVER_ROOT
	var base := gy - 0.05
	var kanto := Pihatyokalut.polkky(top - base, 0.22, 0.26, 3)
	kanto.position = Vector3(KANTO.x, base, KANTO.z)
	add_child(kanto)
	kanto.name = "Kanto"
	santtu = Looks.make(self, santtu_look)
	santtu.position = Vector3(KANTO.x, gy + 0.05, KANTO.z) + front * 0.33
	santtu.rotation.y = B.yaw_to(front)
	santtu.play("Sitting_Idle", 0.0)
	_bubble = B.bubble(self, santtu.position + Vector3(0, 1.55, 0), Color(0.45, 0.75, 1.0), 1.0, false)


## Maan korkeus saunan kehyksessä (vaala.gd h on maailman paikallisessa kehyksessä).
func h(x: float, z: float) -> float:
	if vl == null:
		return 0.0
	var l: Vector3 = vl.to_local(to_global(Vector3(x, 0, z)))
	return to_local(vl.to_global(Vector3(l.x, vl.h(l.x, l.z), l.z))).y


func walk_free(_x: float, _z: float) -> bool:
	return true


func watcher_node(_who: String) -> Node3D:
	return santtu


func watcher_bubble(_who: String) -> Label3D:
	return _bubble


func watcher_say(_who: String, text: String, seconds: float) -> void:
	_bubble.text = "Santtu: " + text if text != "" else ""
	_bubble_t = seconds


func _process(delta: float) -> void:
	if _bubble_t > 0.0:
		_bubble_t -= delta
		if _bubble_t <= 0.0:
			_bubble.text = ""
