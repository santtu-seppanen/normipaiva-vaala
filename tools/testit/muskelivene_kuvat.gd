extends Node3D
## Muskelivene (scripts/muskelivene.gd build) läheltä: parkissa ja kuskin kanssa, joka suunnasta, sekä konsoli, istuimet, keula
## ja perämoottori suurennettuna. Tulostaa kolmioiden ja piirtokutsujen määrän ja rakennusajan.
## Ajo: tools/testit/aja.sh tscn tools/testit/muskelivene_kuvat.tscn [kansio] [--vain=sivu,moottori]

const Malli := preload("res://scripts/muskelivene_malli.gd")
const Muskelivene := preload("res://scripts/muskelivene.gd")
const Asento := preload("res://tools/testit/asento.gd")
## nimi: [kameran paikka, kohde, fov, kuski mukana, [ratti, kaasu, vauhti]]
const KUVAT := {
	"sivu": [Vector3(9.5, 1.5, 0.2), Vector3(0, 0.55, 0.2), 40.0, false],
	"etuviisto": [Vector3(5.6, 2.3, -6.4), Vector3(0, 0.5, -0.4), 42.0, false],
	"takaviisto": [Vector3(-4.8, 2.5, 7.4), Vector3(0, 0.5, 0.6), 42.0, false],
	"ylhaalta": [Vector3(0.0, 9.5, 0.3), Vector3(0, 0, 0.2), 45.0, false],
	"edesta": [Vector3(0.0, 1.3, -8.5), Vector3(0, 0.6, 0), 36.0, false],
	"konsoli": [Vector3(0.35, 1.95, 1.45), Vector3(0.1, 1.0, -0.3), 52.0, false],
	"istuimet": [Vector3(-1.7, 2.1, -0.6), Vector3(0.1, 0.55, 1.4), 55.0, false],
	"moottori": [Vector3(1.9, 1.75, 5.9), Vector3(0, 0.75, 3.7), 40.0, false],
	"keula": [Vector3(-1.9, 2.2, -4.9), Vector3(0, 0.95, -2.2), 45.0, false],
	"kylki": [Vector3(3.2, 0.9, 1.6), Vector3(0.9, 0.5, 1.2), 50.0, false],
	"mittarit": [Vector3(0.42, 1.3, 0.35), Vector3(0.45, 1.0, -0.15), 42.0, false],
	"potkuri": [Vector3(1.5, -0.1, 5.3), Vector3(0, -0.3, 3.8), 40.0, false],
	"pohja": [Vector3(3.6, -1.5, -5.2), Vector3(0, 0.2, -0.6), 42.0, false],
	"kuski_taka": [Vector3(0.0, 3.2, 7.6), Vector3(0, 0.9, -1.0), 50.0, true],
	"kuski_sivu": [Vector3(3.4, 1.7, 0.1), Vector3(0.2, 1.0, 0.3), 42.0, true],
	"kuski_etu": [Vector3(1.3, 1.9, -3.0), Vector3(0.3, 1.1, 0.4), 40.0, true],
	"kuski_kadet": [Vector3(-0.55, 1.75, 0.5), Vector3(0.6, 0.95, 0.2), 50.0, true],
	"kuski_kaasu": [Vector3(0.1, 1.85, 1.25), Vector3(0.65, 0.95, 0.1), 50.0, true, [0.9, 1.0, 0.7]],
	"kuski_oikealle": [Vector3(-0.55, 1.75, 0.5), Vector3(0.6, 0.95, 0.2), 50.0, true, [-1.4, -1.0, 0.1]],
	"kuski_jalat": [Vector3(-0.7, 0.75, 0.1), Vector3(0.45, 0.45, 0.25), 60.0, true]}

var _out := "user://muskelivene_kuvat"


func _ready() -> void:
	var vain: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.trim_prefix("--vain=").split(",")
		elif not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -140, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var vesi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	vesi.mesh = pm
	var vm := StandardMaterial3D.new()
	vm.albedo_color = Color(0.13, 0.2, 0.26)
	vm.roughness = 0.12
	vesi.material_override = vm
	vesi.position.y = -0.02
	add_child(vesi)
	var cam := Camera3D.new()
	add_child(cam)
	var veneet := {}
	var osia := {}
	for kuski: bool in [false, true]:
		var n := Node3D.new()
		add_child(n)
		var t0 := Time.get_ticks_usec()
		var osat := Muskelivene.build(n, kuski)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		var kolmioita := 0
		var pintoja := 0
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if osat.driver != null and osat.driver.is_ancestor_of(mi):
				continue
			kolmioita += mi.mesh.get_faces().size() / 3
			if not kuski:
				print("  %s: %d kolmiota, %d pintaa" % [mi.name, mi.mesh.get_faces().size() / 3, mi.mesh.get_surface_count()])
			pintoja += mi.mesh.get_surface_count()
		print("VENE kuski %s: %.1f ms, %d kolmiota, %d pintaa" % [kuski, ms, kolmioita, pintoja])
		veneet[kuski] = n
		osia[kuski] = osat
	for k: String in KUVAT:
		if not vain.is_empty() and not k in vain:
			continue
		var a: Array = KUVAT[k]
		for kuski: bool in veneet:
			veneet[kuski].visible = kuski == a[3]
		cam.fov = a[2]
		cam.position = a[0]
		cam.look_at(a[1], Vector3.UP if k != "ylhaalta" else Vector3.FORWARD)
		cam.current = true
		vesi.visible = not k in ["potkuri", "pohja"]
		for i in 14:
			var ajo: Array = a[4] if a.size() > 4 else [0.0, 0.0, 0.0]  # ratti (rad), kaasu ja vauhti
			Malli.ohjaa(osia[a[3]], ajo[0], ajo[1], ajo[2])
			await get_tree().process_frame
		await load("res://tools/testit/ruutu.gd").kuva(self, _out.path_join("mv_%02d_%s.png" % [KUVAT.keys().find(k), k]))
	var vikoja := 0
	if vain.is_empty() or "lapi" in vain:
		for ajo: Array in [[0.0, 0.0, 0.0], [0.9, 1.0, 0.7], [-1.4, -1.0, 0.1], [1.8, 0.4, 0.4]]:
			for i in 10:
				Malli.ohjaa(osia[true], ajo[0], ajo[1], ajo[2])
				await get_tree().process_frame
			veneet[true].visible = true
			veneet[false].visible = false
			var n: int = Asento.solids(osia[true].driver, veneet[true], 1.6)
			print("LAPI ratti %.1f kaasu %.1f: %d" % [ajo[0], ajo[1], n])
			vikoja += n
	print("TESTI valmis, vikoja %d" % vikoja)
	get_tree().quit()
