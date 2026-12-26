extends Node
## Kartan horisontti (laaja taso maaston alla, kaukana näkyvä tehdas) näkyy vain, kun kamera on kartan korkeudella. Kartat ovat
## lähellä huoneita ja lavasteita (docs/kehitys.md "Karttojen paikat"), ja 9 km leveä taso ulottuu niiden päälle: huoneen
## ikkunasta taso olisi vihreä katto taivaalla. Toimii myös tauolla (minipelit ja välianimaatiot pysäyttävät pelin).

var kohteet: Array[Node3D] = []
var raja := 0.0  # kameran pienin korkeus (maailman y), jolla kohteet näkyvät


func _init(k: Array[Node3D], y: float) -> void:
	kohteet = k
	raja = y
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var nakyy := cam.global_position.y > raja
	for k in kohteet:
		k.visible = nakyy
