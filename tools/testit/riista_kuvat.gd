extends Node3D
## Riistaeläimet läheltä (scripts/riista.gd, hirvi hunt_game.gd): jokainen laji ja tila (seisoo, kävelee, pakenee, syö, lentää,
## kaadettu) sivulta, viistosti edestä, edestä ja ylhäältä. Tarkistaa jalkojen korkeuden maasta seistessä ja kaadetun eläimen
## paikan maan pinnalla. Ajo: tools/testit/aja.sh tscn tools/testit/riista_kuvat.tscn [kansio] [--laji=metso]

const Ruutu := preload("res://tools/testit/ruutu.gd")
const HuntGame := preload("res://scripts/hunt_game.gd")
const TILAT := {
	"janis": [["walk", 0.0], ["walk", 0.22], ["flee", 0.06], ["flee", 0.13], ["flee", 0.23], ["pause", 0.3], ["dead", 0.0]],
	"riekko": [["walk", 0.0], ["walk", 0.16], ["pause", 0.3], ["fly", 0.087], ["fly", 0.262], ["dead", 0.0]],
	"metso": [["walk", 0.0], ["walk", 0.16], ["pause", 0.3], ["fly", 0.087], ["fly", 0.262], ["dead", 0.0]],
	"kyyhky": [["walk", 0.0], ["walk", 0.087], ["walk", 0.262], ["dead", 0.0]],
	"hirvi": [["walk", 0.0], ["walk", 0.45], ["walk", 0.9], ["walk", 1.35], ["flee", 0.0], ["flee", 0.2], ["flee", 0.31], ["dead", 0.0]],
}
const KOKO := {"janis": 0.62, "riekko": 0.5, "metso": 1.0, "kyyhky": 0.5, "hirvi": 2.6}

var vikoja := 0


func _ready() -> void:
	var out := "user://riista_kuvat"
	var vain := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--laji="):
			vain = a.trim_prefix("--laji=")
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.6, 0.66, 0.68)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.85, 0.95)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 60, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var maa := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	maa.mesh = pm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.36, 0.42, 0.24)
	mm.roughness = 1.0
	maa.material_override = mm
	add_child(maa)
	var cam := Camera3D.new()
	cam.fov = 24.0
	cam.near = 0.02
	add_child(cam)
	cam.current = true
	var peli := HuntGame.new()  # vain mallien ja asennon laskentaan, ei puuhun
	for laji: String in TILAT:
		if vain != "" and laji != vain:
			continue
		var alku := Time.get_ticks_msec()
		var node: Node3D = peli._model(laji)
		print("RIISTA %s: malli %d ms" % [laji, Time.get_ticks_msec() - alku])
		add_child(node)
		var k: float = KOKO[laji]
		for i in (TILAT[laji] as Array).size():
			var tila: Array = TILAT[laji][i]
			node.position = Vector3.ZERO
			node.rotation = Vector3.ZERO
			var ilmassa: bool = laji == "kyyhky" and tila[0] != "dead"
			node.position.y = 0.6 if ilmassa or tila[0] == "fly" else 0.0
			peli._asento({"kind": laji, "node": node, "state": tila[0], "t": tila[1], "dir": Vector3(0, 0, 1)})
			if tila[0] == "dead":
				peli._kaatunut(laji, node, 1.0)
			for f in 2:
				await get_tree().process_frame
			_mittaa(laji, tila, node, ilmassa or tila[0] == "fly")
			var kesk := node.position + Vector3(0, k * (0.42 if not ilmassa else 0.0), 0)
			if tila[0] == "dead":
				kesk = node.position + Vector3(-k * 0.3, k * 0.1, 0)
			for v: Array in [["sivu", Vector3(1, 0.12, 0.05)], ["viisto", Vector3(0.75, 0.3, 0.8)], ["etu", Vector3(0.02, 0.15, 1)], ["yla", Vector3(0.35, 1.1, -0.35)]]:
				cam.position = kesk + (v[1] as Vector3).normalized() * k * 3.4
				cam.look_at(kesk, Vector3.UP)
				await Ruutu.kuva(self, "%s/%s_%d_%s_%s.png" % [out, laji, i, tila[0], v[0]])
		node.queue_free()
	peli.free()
	print("TESTI valmis, vikoja %d" % vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)


## Alin piste maasta: seistessä jalat maassa (alle 6 mm), kaadettuna kylki maassa (ei yli 25 mm sisällä eikä ilmassa).
func _mittaa(laji: String, tila: Array, node: Node3D, ilmassa: bool) -> void:
	var alin := INF
	var mika := ""
	var pisteita := 0
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or laji == "hirvi" and tila[0] == "dead" and mi.name.begins_with("Sarvi"):
			continue  # kaadetun hirven alempi sarvi painuu maahan (V-538)
		var v := mi.mesh.get_faces()
		pisteita += v.size()
		for p in v:
			var y := (mi.global_transform * p).y
			if y < alin:
				alin = y
				mika = str(node.get_path_to(mi))
	print("RIISTA %s %s %.2f: alin piste %.3f m (%s), %d kolmiota" % [laji, tila[0], tila[1], alin, mika, pisteita / 3.0])
	var raja := 0.025 if tila[0] == "dead" else 0.006
	var tarkka: bool = tila[0] == "dead" or (tila[0] == "walk" and tila[1] == 0.0)
	if not ilmassa and (alin < -0.03 or tarkka and absf(alin) > raja):
		vikoja += 1
		print("TESTI VIKA riista: %s %s alin piste %.3f m maasta" % [laji, tila[0], alin])
