extends SceneTree
## Sulkemisen siisteys: käynnistää pelin ja sulkee sen. Lopussa Godot ei saa tulostaa vuotovaroituksia (RID
## allocations, ObjectDB instances leaked, resources still in use). Tavat (ympäristömuuttujat):
##   oletus: latauksen jälkeen SEKUNNIT (oletus 20) ja sulkeminen kuten ikkunasta; RAKENNA=1 rakentaa myös Vaalan ja Kajaanin
##   SULJE_MS=<ms ensimmäisestä ruudusta>: sulkeminen kesken latauksen (valikko auki, taustarakennus käynnissä)
##   VAIHE="mökin metsä": sulkeminen kuten ikkunasta, kun tämä taustavaihe (taustarakennus.gd nyt_vaihe) on käynnissä; PAKKO=1: pakotettu quit
##   TAUSTA=vaala|kajaani: latauksen jälkeen alkaa kartan taustarakennus kuten matkalla; suljetaan, kun VIIVE (oletus 2) sekuntia on kulunut, tai
##   kun rakennus odottaa liitosta (VIIVE=valmis); PAKKO=1: pakotettu quit
##   PAKKO_LAPSIA=1575: pakotettu quit (Ctrl+C, Cmd+Q), kun Neittävä on irti puusta kesken taustavaiheen
##   godot --path . --script tools/testit/sulkeminen.gd 2>&1 | grep -E "leaked|still in use"
var main: Node
var t := -1.0
var _suljettu := false


func _initialize() -> void:
	if not FileAccess.file_exists("user://normipaiva.cfg"):
		# Ilman tallennusta päävalikko odottaa valintaa eikä rakenna maailmaa (V-229): latausruutu rakentaa sen.
		load("res://scripts/main.gd").skip_menu = true
		print("SULKEMINEN ei tallennusta: latausruutu; sulkeminen valikon takaisen taustarakennuksen aikana ei tarkistettu")
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main


func _process(d: float) -> bool:
	if OS.get_environment("PAKKO_LAPSIA") != "":  # pakotettu quit (Ctrl+C, Cmd+Q), kun Neittävä on irti puusta
		var mt: Node = main.get("mopo_trip")
		var nv: Node = mt.get("neittava") if mt != null else null
		if nv != null and nv.get_child_count() >= int(OS.get_environment("PAKKO_LAPSIA")):
			print("SULKEMINEN pakotettu, lapsia %d, puussa %s" % [nv.get_child_count(), nv.is_inside_tree()])
			quit()
			return true
		return false
	var tr := load("res://scripts/taustarakennus.gd")
	if OS.get_environment("TAUSTA") != "":
		if _suljettu or not main.get("ladattu"):
			return false
		var vaala: bool = OS.get_environment("TAUSTA") == "vaala"
		if t < 0.0:
			t = 0.0
			if vaala:
				main._ensure_mopo_trip()
				main._vaala_rakenna_taustalla()
			else:
				main._ensure_kajaani()
				main.kajaani.rakenna_taustalla()
			return false
		t += d
		var valmis: bool = main.mopo_trip.vaala_tausta_valmis() if vaala else main.kajaani.tausta_valmis
		if valmis if OS.get_environment("VIIVE") == "valmis" else (t > maxf(float(OS.get_environment("VIIVE")), 2.0) and tr.tehtavia > 0):
			_suljettu = true
			print("SULKEMINEN kesken taustarakennuksen %s: vaihe %s, valmis %s, pakotettu %s" % [OS.get_environment("TAUSTA"), tr.nyt_vaihe, valmis,
				OS.get_environment("PAKKO") != ""])
			if OS.get_environment("PAKKO") != "":
				quit()
				return true
			root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
			main.lopeta_peli()
		return false
	if OS.get_environment("VAIHE") != "":
		if not _suljettu and tr.tehtavia > 0 and tr.nyt_vaihe == OS.get_environment("VAIHE"):
			_suljettu = true
			print("SULKEMINEN kesken vaiheen %s, pakotettu %s" % [tr.nyt_vaihe, OS.get_environment("PAKKO") != ""])
			if OS.get_environment("PAKKO") != "":
				quit()
				return true
			root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
			main.lopeta_peli()
		return false
	if OS.get_environment("SULJE_MS") != "" and t < 0.0:  # suljetaan kesken latauksen (valikko auki)
		t = float(OS.get_environment("SULJE_MS")) / 1000.0
	if t < 0.0:
		if main.get("ladattu"):
			if OS.get_environment("RAKENNA") != "":  # myös Vaala ja Kajaani (pidemmän pelin tila)
				main._ensure_mopo_trip()
				if not main.mopo_trip._vaala_valmis:
					main.mopo_trip._rakenna_vaala_nyt()
				main._ensure_kajaani()
				main.kajaani.ensure_built()
			t = float(OS.get_environment("SEKUNNIT")) if OS.get_environment("SEKUNNIT") != "" else 20.0
		return false
	t -= d
	if t <= 0.0:
		print("SULKEMINEN suljetaan")
		root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		main.lopeta_peli()
		t = 1e9
	return false
