extends Node
## Kolmiomittauksen (#255) ovi- ja aamukohtausten läpimenotarkistus pelin sisällä (kolmio_kohtaus.gd, Vaalan kohde:
## Katja ovella, Tero ja Timo lahjat käsissä portaiden juurella, lahjat kuistin pöydällä, väärä ovi mummon kepin kanssa
## ja Katjan keittiöaamu). Luvun 6 "koti"-kohde (Päivi ovella) poistui 3d30b56:ssa, joten testi kattaa nyt Vaalan
## kohteen; nimi "koti" säilyy (naisen koti). Kohtauksen lavastus siirretään 300 m ylös, jotta pelimaailman kappaleet
## eivät osu tarkistukseen (lavastus on omassa 3D-maailmassaan samoissa koordinaateissa kuin pelimaailma).
## tools/testit/aja.sh --kiintea scene asennot --asento=koti

const K := preload("res://scripts/kolmio_kohtaus.gd")
const Kolmio := preload("res://scripts/kolmiomittaus.gd")
const Asento := preload("res://tools/testit/asento.gd")

var main: Node3D


func run() -> void:
	var out := "user://asennot_koti"
	DirAccess.make_dir_recursive_absolute(out)
	var bad := 0
	var info: Dictionary = Kolmio.SITES["vaala"]
	# [tila, rivi, ojennettuja lahjoja]: lahjat käsissä, lahjat pöydällä, väärä ovi (mummo ja keppi ylhäällä), aamu.
	for v in [["ovi", 1, 0], ["ovi", 5, 3], ["vaara", 2, 0], ["aamu", 3, 0]]:
		var ui = K.new()
		ui.mode = v[0]
		ui.site = "vaala"
		ui.woman = info.woman
		ui.friends = info.friends
		ui.gifts = info.gifts
		ui.resident = Kolmio.WRONG_DOORS["vaala"][0]
		ui.auto = false
		main.add_child(ui)
		ui._line = v[1]; ui._given = v[2]; ui._door = 1.0; ui._door_to = 1.0; ui._line_t = 9.0
		ui._stage.position.y = 300.0
		for i in 30:
			await main.get_tree().process_frame
		await load("res://tools/testit/ruutu.gd").otos(self)  # piirtää myös --nopea-ajossa (piirra jätti pelin kuvan harmaaksi)
		ui._vp.get_texture().get_image().save_png(out.path_join("koti_%s_%d.png" % [v[0], v[1]]))
		var list := []
		Asento._chars(ui._stage, list)
		var n := 0
		for c: Node3D in list:
			n += Asento.solids(c, ui._stage)
		print("ASENTO koti %s rivi %d: %d hahmoa, %d läpimenoa" % [v[0], v[1], list.size(), n])
		# Lahjaa, keppiä, kahvipannua tai lettupannua pitelevät kädet edestä, päädyistä ja ylhäältä (ranteet, ote).
		var cam := Camera3D.new()
		cam.fov = 40.0
		ui._stage.add_child(cam)
		cam.current = true
		for nimi: String in ui._people:
			var ch: Node3D = ui._people[nimi]
			if v[2] > 0 or (v[0] != "aamu" and nimi == info.woman):
				continue  # pöydälle annetut lahjat ja tyhjin käsin ovella seisova nainen: ei otetta
			var tag := "koti_%s_%d_%s" % [v[0], v[1], nimi.replace(" ", "_")]
			await Asento.views(cam, out, tag, ch.to_global(ch.bone_position("hand_r")), 0.7, -ch.global_basis.z, false)
		cam.queue_free()
		bad += n
		ui.queue_free()
		await main.get_tree().process_frame
	print("ASENTO yhteensä virheitä: ", bad, " kuvat: ", ProjectSettings.globalize_path(out))
