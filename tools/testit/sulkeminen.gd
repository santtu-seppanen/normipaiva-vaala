extends SceneTree
## Sulkemisen siisteys: käynnistää pelin, odottaa latauksen ja SEKUNNIT (oletus 20) ja sulkee kuten ikkunan
## sulkeminen. Lopussa Godot ei saa tulostaa vuotovaroituksia (RID allocations, ObjectDB, resources still in use).
##   godot --path . --script tools/testit/sulkeminen.gd 2>&1 | grep -E "leaked|still in use"
var main: Node
var t := -1.0


func _initialize() -> void:
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main


func _process(d: float) -> bool:
	if t < 0.0:
		if main.get("ladattu"):
			t = float(OS.get_environment("SEKUNNIT")) if OS.get_environment("SEKUNNIT") != "" else 20.0
		return false
	t -= d
	if t <= 0.0:
		print("SULKEMINEN suljetaan")
		root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		main.lopeta_peli()
		t = 1e9
	return false
