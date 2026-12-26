extends Node3D
## Valomainos (kyltit.gd valolaatikko): kotelon akryyli ja kirjaimet hehkuvat, kun katuvalot palavat (katuvalot.gd, ryhmä "katuvalot").

const RYHMA := "katuvalot"
const PAIVA := 0.06  # putket palavat päivälläkin himmeinä
const YO := 1.15

var pinnat: Array[ShaderMaterial] = []
var kirjaimet: Array[Label3D] = []
var aina := 0.0  # > 0: sisätilan kotelo palaa aina tällä voimalla


func _ready() -> void:
	add_to_group(RYHMA)
	aseta(false)


func aseta(paalla: bool) -> void:
	for m in pinnat:
		m.set_shader_parameter("hehku", aina if aina > 0.0 else (YO if paalla else PAIVA))
	for l in kirjaimet:
		l.shaded = not paalla and aina <= 0.0
