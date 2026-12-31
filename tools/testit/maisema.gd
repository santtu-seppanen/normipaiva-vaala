extends Node
## Luonnon ilme (V-987): mökin piha, ranta, metsä, tie, nurmi ja puut kävelijän korkeudelta sekä mökki ulkoa joka suunnasta. Samat kuvat
## ennen ja jälkeen muutoksen. MAISEMA-rivit: piirtokutsut ja kolmiot kuvassa (kuorma ei saa kasvaa).
## Ajo: aja.sh scene maisema [-- --vain=piha,metsa | --vain=mokki]. Kellonaika: --klo=21

const Ruutu := preload("res://tools/testit/ruutu.gd")

## [nimi, kameran paikka, katseen kohde] mökin kehyksessä; korkeus maanpinnasta.
const KUVAT := [["piha", Vector3(-9, 1.7, 9), Vector3(6, 1.2, -6)], ["ranta", Vector3(3, 1.7, 14), Vector3(-6, 0.0, 40)],
	["metsa", Vector3(40, 1.7, -28), Vector3(60, 1.5, -34)], ["tie", Vector3(-2, 1.7, -40), Vector3(-10, 1.0, -90)],
	["nurmi", Vector3(12.5, 1.2, -5), Vector3(8, 0.2, 2)], ["puu", Vector3(-6, 1.7, -14), Vector3(-9, 3.0, -30)],
	["mokki_jarvi", Vector3(1.5, 1.7, 11.5), Vector3(0, 1.6, 0)], ["mokki_lansi", Vector3(-11.5, 1.8, 4.5), Vector3(0, 1.6, 0)],
	["mokki_ita", Vector3(10.5, 1.8, 5.5), Vector3(0, 1.6, 0)], ["mokki_taka", Vector3(-6.5, 1.8, -11), Vector3(0.5, 1.7, -1)],
	["mokki_kuisti", Vector3(-3.4, 1.9, 6.4), Vector3(0.4, 1.7, 1.2)], ["mokki_paaty", Vector3(8.2, 1.7, -4.5), Vector3(4, 1.8, -1)]]

var main: Node3D


func run() -> void:
	var vain := PackedStringArray()
	var klo := 13.0
	var kansio := "user://"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.get_slice("=", 1).split(",")
		elif a.begins_with("--klo="):
			klo = float(a.get_slice("=", 1))
		elif a.begins_with("--shot="):
			kansio = a.get_slice("=", 1).get_base_dir()
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	var m: Node3D = main.mokki
	m.ensure_built()
	main.clock_min = klo * 60.0
	var cam := Camera3D.new()
	cam.fov = 65.0
	cam.far = Settings.view_far()
	main.add_child(cam)
	cam.current = true
	for q: Array in KUVAT:
		var nimi: String = q[0]
		if not vain.is_empty() and nimi not in vain and nimi.get_slice("_", 0) not in vain:
			continue
		var p: Vector3 = m.gpos(q[1])
		main.walker_out.global_position = p + Vector3(0, 0.2, 0)
		main.walker_out.visible = false
		for i in 25:
			cam.look_at_from_position(p, m.gpos(q[2]))
			cam.current = true
			await get_tree().process_frame
		await Ruutu.kuva(self, kansio.path_join(nimi + ".png"))
		var rs := RenderingServer
		print("MAISEMA %s piirtokutsuja %d, kolmioita %.2f M" % [nimi, rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
	print("TESTI maisema valmis")
