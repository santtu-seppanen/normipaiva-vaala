extends Node
## Käynnistää erillisen testikohtauksen nykimisvahdin kanssa (nykimisvahti.gd): polku ympäristömuuttujasta NYKI_KOHTAUS.
##   NYKI_KOHTAUS=res://tools/testit/salibandy.tscn tools/testit/aja.sh --kiintea tscn tools/testit/nykimisvahti.tscn [testin lisäargumentit]


func _ready() -> void:
	get_tree().root.add_child.call_deferred(load("res://tools/testit/nykimisvahti.gd").new())
	get_tree().change_scene_to_file.call_deferred(OS.get_environment("NYKI_KOHTAUS"))
