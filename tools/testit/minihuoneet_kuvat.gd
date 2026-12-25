extends Node3D
## Minipelien omat huoneet (scripts/*_game.gd) kuvina ilman muuta maailmaa: pelin oma kamera ja lisäkuvat huoneen osista
## (docs/sisatilat.md). Ajo: tools/testit/aja.sh tscn tools/testit/minihuoneet_kuvat.tscn [--vain=salibandy,kajaus]
## Kuvat <huone>_peli.png (pelin kamera) ja <huone>_<n>.png (HUONEET-taulun kamerat ilman pelin mittareita). Rivi HUONE: rakennuksen
## kesto, solmut, meshit ja valot. --lapi ajaa lisäksi jokaiselle huoneen hahmolle läpimenotarkistuksen (Asento.solids: hahmo vastaan
## kalusteet, lattia ja muut hahmot aloitusasennossa); rivi LAPIMENOT kertoo määrän ja jokainen läpimeno on rivillä "LÄPI ... -> ...".

const B := preload("res://scripts/build.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const Asento := preload("res://tools/testit/asento.gd")
## Huone -> [skripti, kamerat [mistä, mihin]].
const HUONEET := {
	"salibandy": ["salibandy_game", [[Vector3(0, 3.2, 12.0), Vector3(0, 1.8, -6.0)], [Vector3(-1.5, 1.8, -3.2), Vector3(-2.5, 1.2, -8.5)],
		[Vector3(-6.0, 2.2, -2.0), Vector3(-12.0, 1.4, -8.0)], [Vector3(7.0, 2.0, 0.5), Vector3(13.0, 1.4, 0.6)], [Vector3(8.0, 1.3, 2.4), Vector3(10.2, 0.4, 0.0)],
		[Vector3(4.6, 1.9, -3.8), Vector3(9.4, 1.1, -8.5)], [Vector3(-7.0, 2.1, 2.6), Vector3(-13.0, 0.9, 0.2)], [Vector3(-3.0, 1.1, 8.0), Vector3(0.6, 0.25, 5.5)],
		[Vector3(-12.2, 5.2, 7.8), Vector3(5.0, 0.8, -6.5)], [Vector3(2.5, 2.4, -1.0), Vector3(0.0, 3.6, -8.5)]]],
	"karolineburg": ["karolineburg_game", [[Vector3(0, 2.6, 4.3), Vector3(0, 1.3, -4.6)], [Vector3(-1.0, 1.9, -1.4), Vector3(-2.2, 2.0, -4.6)],
		[Vector3(-3.2, 1.8, -0.6), Vector3(-6.3, 1.4, -3.6)], [Vector3(-2.3, 1.7, 2.7), Vector3(-3.6, 0.75, 0.7)], [Vector3(3.9, 1.75, -1.2), Vector3(6.6, 0.95, 0.3)],
		[Vector3(3.2, 1.8, -0.4), Vector3(7.0, 1.4, -3.5)], [Vector3(-2.0, 1.9, 3.0), Vector3(-7.0, 1.4, 1.2)], [Vector3(-6.2, 1.25, 2.3), Vector3(-5.15, 0.55, 0.9)],
		[Vector3(1.2, 1.3, -1.0), Vector3(0.3, 0.8, -2.2)], [Vector3(3.6, 1.7, -2.4), Vector3(4.4, 2.0, -4.6)], [Vector3(-1.3, 0.6, 3.6), Vector3(-3.0, 0.3, 0.9)]]],
	# Radio Kajauksen studio 5,0 x 4,2 x 2,7 m (x -2,5..2,5, z -2,1..2,1; pöytä takaseinällä z < -1,36, hylly oikealla x > 2,1, juontaja
	# tuolissa (0,1, -0,85)). Kamerat vähintään 0,3 m seinistä ja kalusteista: yleiskuvat oven ja ikkunan puolelta, pöydän vasen ja
	# oikea pää, mikseri, ikkunaseinä ja torinäkymä, levyhylly kaukaa ja läheltä sekä oviseinä.
	"kajaus": ["kajaus_game", [[Vector3(2.0, 1.9, 1.7), Vector3(-0.8, 0.9, -1.5)], [Vector3(-1.9, 1.0, 1.2), Vector3(0.9, 1.5, -1.3)],
		[Vector3(-0.95, 1.7, -0.45), Vector3(-0.9, 0.82, -1.75)], [Vector3(1.25, 1.65, -0.5), Vector3(1.0, 0.85, -1.75)],
		[Vector3(-0.55, 1.35, -0.9), Vector3(-0.12, 0.82, -1.68)], [Vector3(1.6, 1.5, 0.5), Vector3(-2.5, 1.35, -0.1)],
		[Vector3(-1.0, 1.6, 0.9), Vector3(-2.5, 1.5, -0.5)], [Vector3(0.5, 1.35, 0.9), Vector3(2.5, 0.95, -0.15)],
		[Vector3(1.45, 1.2, 0.25), Vector3(2.4, 0.9, -0.2)], [Vector3(-1.2, 1.55, -0.9), Vector3(0.3, 1.1, 2.1)]]],
	"teatteri": ["teatteri_game", []],
	"jaahalli": ["jaahalli_game", []],
	# Baari (sisämitat x, z = ±3,4, katto 2,9; palkit y > 2,74): 0–3 nurkista (jokainen seinä), 4 hyllyt ja hanat, 5 tiskin takaa,
	# 6 vääntöpöytä läheltä, 7 pöydän jalka ja jakkarat, 8 pelikoneiden seinä, 9 katuikkuna ja tikkanurkka.
	"baari": ["bar_game", [[Vector3(2.9, 2.25, 2.9), Vector3(-1.2, 0.9, -1.6)], [Vector3(-2.8, 2.25, 3.0), Vector3(1.4, 0.9, -1.4)],
		[Vector3(-2.9, 2.3, -2.95), Vector3(1.8, 0.8, 2.6)], [Vector3(2.3, 2.3, -1.75), Vector3(-2.0, 0.9, 1.5)], [Vector3(-1.1, 1.6, -1.5), Vector3(-1.1, 1.5, -3.4)],
		[Vector3(1.25, 1.75, -3.0), Vector3(-2.6, 0.8, -3.02)], [Vector3(1.05, 1.3, 0.05), Vector3(0.0, 0.86, 0.0)], [Vector3(-1.15, 0.5, 0.9), Vector3(0.0, 0.42, 0.0)],
		[Vector3(0.75, 1.5, -0.6), Vector3(3.4, 1.05, -0.55)], [Vector3(-0.6, 1.5, 1.3), Vector3(-2.0, 1.25, 3.4)]]],
	"tiski": ["tiski_game", []],
	"vaalihuone": ["vaalihuone_game", []],
	# Sotilaskodin linjasto ja sali (x -6,15..2,65, z -7,4..1,55, katto 2,9; linjasto z -0,36..0,36, henkilökunta z 0,66, jono tiskin
	# edestä ovelle (-5,6, -2,6)). 0 koko huone salin nurkasta, 1 linjasto edestä, 2 linjasto takaa (henkilökunnan puoli), 3 takaseinä,
	# 4 vitriini, 5 kahvisäiliö, 6 ikkunaseinä (+X), 7 oviseinä (-X), 8 sali, 9 kioskinurkka takaseinän oikeassa päässä, 10 tiskin
	# etulevy ja tarjotinkisko matalalta, 11 katto ja valaisimet.
	"sotku": ["sotku_game", [[Vector3(-5.2, 2.3, -6.6), Vector3(-0.5, 1.0, 0.5)], [Vector3(-0.4, 1.6, -3.4), Vector3(-0.4, 1.1, 0.3)],
		[Vector3(2.2, 1.7, 0.75), Vector3(-2.0, 0.9, 0.2)], [Vector3(-0.5, 1.7, -1.6), Vector3(-0.5, 1.6, 1.55)],
		[Vector3(-0.2, 1.45, -1.25), Vector3(-0.15, 1.05, 0.0)], [Vector3(0.75, 1.5, -1.0), Vector3(0.98, 1.2, 0.05)],
		[Vector3(-1.0, 1.6, -2.4), Vector3(2.65, 1.4, -2.2)], [Vector3(-2.0, 1.7, -3.0), Vector3(-6.15, 1.2, -3.0)],
		[Vector3(-1.5, 1.8, -1.6), Vector3(-1.8, 0.8, -7.0)], [Vector3(-3.0, 1.6, -2.2), Vector3(-4.6, 1.2, 1.55)],
		[Vector3(-3.4, 1.0, -1.6), Vector3(-0.6, 0.75, -0.3)], [Vector3(1.8, 1.2, -4.5), Vector3(-2.5, 2.9, -0.5)]]],
	"suvivirsi": ["suvivirsi_game", []],
	"kirjastoauto": ["kirjastoauto_game", []],
	"kipina": ["kipina_game", []],
}

var _out := "user://minihuoneet"
var _lapi := false


func _ready() -> void:
	var vain: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.substr(7).split(",")
		elif a == "--lapi":
			_lapi = true
		elif not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	_env()
	_aja.call_deferred(vain)


## Pelin päivänvalo (main.gd: taivas, iltapäivän aurinko, SSAO), sama kuin sisatilat_kuvat.gd:ssä.
func _env() -> void:
	var sky := Sky.new()
	sky.sky_material = B.shader_mat("res://shaders/sky.gdshader")
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.85
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 1.8
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34, 145, 0)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)


func _aja(vain: PackedStringArray) -> void:
	for id: String in HUONEET:
		if not vain.is_empty() and not id in vain:
			continue
		var t0 := Time.get_ticks_msec()
		var g: Node = load("res://scripts/%s.gd" % HUONEET[id][0]).new()
		add_child(g)
		var ms := Time.get_ticks_msec() - t0
		var luvut := [0, 0, 0]
		_laske(g, luvut)
		print("HUONE %s: %d ms, solmuja %d, meshejä %d, valoja %d" % [id, ms, luvut[0], luvut[1], luvut[2]])
		for i in 12:
			await get_tree().process_frame
		await Ruutu.kuva(self, "%s/%s_peli.png" % [_out, id])
		print("kuva ", id, "_peli")
		if _lapi:
			var hahmot := []
			Asento._chars(g, hahmot)
			var lapi := 0
			var tarkistettu := 0
			for c: Node3D in hahmot:
				if c.is_visible_in_tree():
					lapi += Asento.solids(c, self, 2.0)
					tarkistettu += 1
			print("LAPIMENOT %s: %d läpimenoa, hahmoja %d" % [id, lapi, tarkistettu])
		var kamerat: Array = HUONEET[id][1]
		# Peli, joka on itse CanvasLayer ja piirtää huoneen omaan SubViewportiinsa (own_world_3d, esim. sotku_game.gd): lisäkamera
		# pelin omaan 3D-maailmaan (_stage); pelin oma taso jää näkyviin (siinä on SubViewport), mittarit piiloon.
		var lava: Node3D = g if g is Node3D else (g.get("_stage") as Node3D)
		if lava != null and not kamerat.is_empty():
			g.process_mode = Node.PROCESS_MODE_DISABLED
			for l: Node in g.find_children("*", "CanvasLayer", true, false):
				(l as CanvasLayer).visible = false
			var cam := Camera3D.new()
			cam.fov = 60.0
			if g is Node3D:
				add_child(cam)
			else:
				lava.add_child(cam)
			for k in kamerat.size():
				cam.look_at_from_position(kamerat[k][0], kamerat[k][1], Vector3.UP)
				cam.make_current()
				for i in 2:
					await get_tree().process_frame
				await Ruutu.kuva(self, "%s/%s_%d.png" % [_out, id, k])
				print("kuva ", id, "_", k)
			cam.queue_free()
		g.queue_free()
		for i in 3:
			await get_tree().process_frame
	print("VALMIS")
	get_tree().quit()


func _laske(n: Node, luvut: Array) -> void:
	luvut[0] += 1
	if n is MeshInstance3D:
		luvut[1] += 1
	elif n is Light3D:
		luvut[2] += 1
	for c in n.get_children():
		_laske(c, luvut)
