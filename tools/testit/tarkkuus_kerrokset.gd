extends Node3D
## Sijainnin pyöristys kaukana origosta: kuinka iso rako kahden päällekkäisen levyn väliin tarvitaan, ettei takimmainen (punainen)
## näy etummaisen (vihreän) läpi. Levyparit ovat eri solmuissa kuten kyltti ja sen teksti tai seinä ja ikkuna. Jokaisella raolla on
## PAREJA paria satunnaisissa paikoissa ja suunnissa, ja kamera siirtyy KUVIA kertaa muutaman millin (kävelijän pienin liike).
## Kolme asetelmaa: "levy" = samankokoiset levyt (tasapeli ratkeaa piirtojärjestyksellä), "teksti" = pieni kuva ison levyn edessä omana
## solmunaan (kyltin kirjaimet), "verkko" = kerrokset samassa verkossa (liikennemerkin kuviot).
## Rivit: "RAKO <paikka> <mm>: peittoon jäi x % kuvista, välkkyi y % pareista". Kuvat rako_<paikka>.png.
## Ajo: tools/testit/aja.sh tscn tools/testit/tarkkuus_kerrokset.tscn   (selaimen piirto: lisää Godotille gl_compatibility)

const B := preload("res://scripts/build.gd")
const PAIKAT := {"4km": Vector3(4100, 0, 3000), "8km": Vector3(8300, 0, 4200), "vaala": Vector3(20650, 0, 730), "kajaani": Vector3(-26000, 0, 26000)}
const RAOT := [0.5, 1.0, 1.5, 2.0, 3.0, 4.0, 5.0, 6.0, 8.0]
const PAREJA := 16
const KUVIA := 8
const RUUTU := 0.21  # parien väli (m)

var _out := "user://tarkkuus"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	_aja.call_deferred()


func _aine(c: Color) -> StandardMaterial3D:
	return B.unshaded(c)


func _aja() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	add_child(env)
	print("TARKKUUS piirto %s" % RenderingServer.get_current_rendering_method())
	for tapa: String in ["levy", "teksti", "verkko"]:
		for nimi: String in PAIKAT:
			await _paikka(nimi, PAIKAT[nimi], tapa)
	get_tree().quit()


func _paikka(nimi: String, p0: Vector3, tapa: String) -> void:
	var juuri := Node3D.new()
	add_child(juuri)
	juuri.position = p0
	juuri.rotation.y = 0.65  # kadut ja seinät eivät ole akselien suuntaisia
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var keskip := {}
	for r in RAOT.size():
		for k in PAREJA:
			var n := Node3D.new()  # kyltin juuri: satunnainen paikka ja pieni kierto
			juuri.add_child(n)
			n.position = Vector3((k - (PAREJA - 1) / 2.0) * RUUTU + rng.randf_range(-0.01, 0.01), 1.6 + ((RAOT.size() - 1) / 2.0 - r) * RUUTU, rng.randf_range(-0.02, 0.02))
			n.rotation.y = rng.randf_range(-0.6, 0.6)
			# Joka toisessa parissa etummainen on puussa ensin: täsmälleen samalla syvyydellä myöhemmin piirretty voittaisi aina.
			var rako := float(RAOT[r]) / 1000.0
			if tapa == "verkko":
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				for q: Array in [[Color(1, 0, 0), 0.0, 0.08], [Color(0, 1, 0), rako, 0.05]]:
					for v: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]:
						st.set_color(q[0])
						st.add_vertex(Vector3(v.x * q[2], v.y * q[2], q[1]))
				var mi := MeshInstance3D.new()
				mi.mesh = st.commit()
				var va := _aine(Color.WHITE)
				va.vertex_color_use_as_albedo = true
				mi.material_override = va
				n.add_child(mi)
			else:
				for kerros: int in ([0, 1] if k % 2 == 0 else [1, 0]):
					var q := MeshInstance3D.new()
					q.mesh = QuadMesh.new()
					(q.mesh as QuadMesh).size = Vector2(0.16, 0.16) if kerros == 0 or tapa == "levy" else Vector2(0.10, 0.10)
					q.material_override = _aine(Color(1, 0, 0) if kerros == 0 else Color(0, 1, 0))
					q.position.z = 0.0 if kerros == 0 else rako
					n.add_child(q)
			keskip["%d/%d" % [r, k]] = n
	var cam := Camera3D.new()
	cam.fov = 45.0
	cam.near = 0.05  # pelin oletuskamera
	cam.far = 900.0  # on_foot.gd
	juuri.add_child(cam)
	cam.current = true
	var peitossa := {}
	var tilat := {}
	for f in KUVIA:
		cam.position = Vector3(0.013 * f, 1.6 + 0.004 * f, 3.0 + 0.0037 * f)
		cam.rotation = Vector3(0.0, 0.0021 * f, 0.0)
		for i in 2:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		if f == 0:
			im.save_png("%s/rako_%s_%s.png" % [_out, tapa, nimi])
		for key: String in keskip:
			var c := cam.unproject_position((keskip[key] as Node3D).global_position)
			var pun := 0
			for dx in range(-6, 7, 2):
				for dy in range(-6, 7, 2):
					var v := im.get_pixel(clampi(int(c.x) + dx, 0, im.get_width() - 1), clampi(int(c.y) + dy, 0, im.get_height() - 1))
					if v.r > v.g:
						pun += 1
			peitossa[key] = float(peitossa.get(key, 0.0)) + pun / 49.0
			if not tilat.has(key):
				tilat[key] = []
			(tilat[key] as Array).append(pun / 49.0)
	for r in RAOT.size():
		var summa := 0.0
		var valkkyi := 0
		for k in PAREJA:
			var key := "%d/%d" % [r, k]
			summa += float(peitossa[key]) / KUVIA
			var t: Array = tilat[key]
			if float(t.max()) - float(t.min()) > 0.2:
				valkkyi += 1
		print("RAKO %s/%-8s %.1f mm: takimmainen näkyy läpi %5.1f %%, välkkyviä pareja %d / %d" % [tapa, nimi, RAOT[r], summa / PAREJA * 100.0, valkkyi, PAREJA])
	juuri.queue_free()
	await get_tree().process_frame
