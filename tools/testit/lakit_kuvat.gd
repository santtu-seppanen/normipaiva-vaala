extends Node3D
## Päähineet läheltä (scripts/lakit.gd): jokainen laji eri päissä (lyhyt tukka, jakaus, pitkä tukka naisella, kalju) edestä
## viistosti, sivulta, takaa ja ylhäältä. Tarkistaa, että lakki on kiinni päässä (reunus ohimoiden kohdalla) eikä pää tai tukka
## tule kuvun läpi. Hupihatut (--laji=hupi: Karhu-koppa, Rambo-peruukki, 12-päkin kypärä) vain kuvataan.
## Ajo: tools/testit/aja.sh tscn tools/testit/lakit_kuvat.tscn [kansio] [--laji=poliisi]

const Asento := preload("res://tools/testit/asento.gd")
const Looks := preload("res://scripts/looks.gd")
const Lakit := preload("res://scripts/lakit.gd")
const Hatut := preload("res://scripts/hatut.gd")
const Pose := preload("res://scripts/pose.gd")
const PAAT := [
	{"shirt": Color(0.12, 0.16, 0.3), "pants": Color(0.1, 0.12, 0.22), "hair": "Hair_Buzzed", "hair_color": Color(0.35, 0.25, 0.15), "height": 1.84},
	{"shirt": Color(0.12, 0.16, 0.3), "pants": Color(0.1, 0.12, 0.22), "hair": "Hair_SimpleParted", "hair_color": Color(0.7, 0.55, 0.3), "beard": true, "height": 1.78, "belly": 0.5},
	{"model": "female", "shirt": Color(0.12, 0.16, 0.3), "pants": Color(0.1, 0.12, 0.22), "hair": "Hair_Long", "hair_color": Color(0.3, 0.16, 0.08), "height": 1.68},
	{"shirt": Color(0.12, 0.16, 0.3), "pants": Color(0.1, 0.12, 0.22), "hair": "", "height": 1.8},
]
## laji -> pukeminen
static func lajit() -> Dictionary:
	return {
		"poliisi": func(c: Node3D) -> Node3D: return Lakit.koppalakki(c, "poliisi"),
		"nimismies": func(c: Node3D) -> Node3D: return Lakit.koppalakki(c, "nimismies"),
		"suikka": func(c: Node3D) -> Node3D: return Lakit.suikka(c),
		"suikka_kangas": func(c: Node3D) -> Node3D: return Lakit.suikka(c, "kangas"),
		"soittokunta": func(c: Node3D) -> Node3D: return Lakit.koppalakki(c, "soittokunta"),
		"kapteeni": func(c: Node3D) -> Node3D: return Lakit.koppalakki(c, "kapteeni"),
		"pipo": func(c: Node3D) -> Node3D: return Lakit.pipo(c, Color(0.62, 0.12, 0.1), {"raita": Color(0.9, 0.88, 0.8)}),
		"karvalakki": func(c: Node3D) -> Node3D: return Lakit.karvalakki(c, Color(0.42, 0.3, 0.2)),
		"karvapoliisi": func(c: Node3D) -> Node3D: return Lakit.karvalakki(c, Color(0.1, 0.12, 0.2), Color(0.05, 0.06, 0.12), "poliisi"),
		"kokki": func(c: Node3D) -> Node3D: return Lakit.kokinhattu(c),
		"olki": func(c: Node3D) -> Node3D: return Lakit.olkihattu(c),
		"huopa": func(c: Node3D) -> Node3D: return Lakit.huopahattu(c, Color(0.35, 0.2, 0.25)),
		"kypara": func(c: Node3D) -> Node3D: return Lakit.kypara(c, Color(0.24, 0.27, 0.17)),
		"kentta": func(c: Node3D) -> Node3D: return Lakit.kenttalakki(c, Color(0.27, 0.31, 0.2)),
		"kaksikolkka": func(c: Node3D) -> Node3D: return Lakit.kaksikolkka(c),
		"latsa": func(c: Node3D) -> Node3D: return Lakit.latsa(c),
		"erahattu": func(c: Node3D) -> Node3D: return Lakit.erahattu(c),
		"hupi_koppa": func(c: Node3D) -> Node3D: return hupi(c, "koppa"),
		"hupi_rambo": func(c: Node3D) -> Node3D: return hupi(c, "rambo"),
		"hupi_ritari12": func(c: Node3D) -> Node3D: return hupi(c, "ritari12"),
		"hupi_sankko": func(c: Node3D) -> Node3D: return hupi(c, "sankko_puuilo"),
	}


## Hupihatut (hatut.gd) ja Karhu-koppa: vain kuvat, koska ne eivät ole kupuja (peruukki, laatikko).
static func hupi(c: Node3D, id: String) -> Node3D:
	if id == "koppa":
		Looks.add_koppa(c)
	else:
		Hatut.add(c, id)
	return null


var vikoja := 0


func _ready() -> void:
	var out := "user://lakit_kuvat"
	var vain := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--laji="):
			vain = a.trim_prefix("--laji=")
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.6, 0.62)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.85, 0.95)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 155, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 26.0
	add_child(cam)
	cam.current = true
	var kaikki := lajit()
	for laji: String in kaikki:
		if vain != "" and not laji.begins_with(vain):
			continue
		var hahmot := []
		for i in PAAT.size():
			var c := Looks.make(self, PAAT[i])
			c.position = Vector3(i * 0.62, 0, 0)
			c.play("Idle", 0.0)
			var t0 := Time.get_ticks_usec()
			hahmot.append([c, (kaikki[laji] as Callable).call(c)])
			print("AIKA %s pää %d: puku %.1f ms" % [laji, i, (Time.get_ticks_usec() - t0) / 1000.0])
		for i in 6:
			await get_tree().process_frame
		for i in (0 if laji.begins_with("hupi") else hahmot.size()):
			_tarkista(laji, i, hahmot[i][0], hahmot[i][1])
		for k: Array in [["etu", Vector3(-0.35, 0.12, -1.0)], ["sivu", Vector3(-1.0, 0.02, 0.05)], ["taka", Vector3(0.5, 0.25, 1.0)], ["yla", Vector3(-0.2, 1.0, -0.75)]]:
			for i in hahmot.size():  # kukin pää omana kuvanaan: sivukuvassa muut eivät ole edessä
				for j in hahmot.size():
					(hahmot[j][0] as Node3D).visible = i == j
				var c: Node3D = hahmot[i][0]
				var paa: Vector3 = c.to_global(c.bone_position("Head")) + Vector3(0, 0.13, 0)
				cam.look_at_from_position(paa + (k[1] as Vector3).normalized() * 1.05, paa)
				for f in 2:
					await get_tree().process_frame
				await load("res://tools/testit/ruutu.gd").kuva(self, "%s/%s_%s_%d.png" % [out, laji, k[0], i])
		for h: Array in hahmot:
			(h[0] as Node3D).free()
	print("TESTI valmis, vikoja %d" % vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)


## Pään ja tukan pisteet lakin yläpuolella: säde ylös pään pisteestä lakin reunuksen yläpuolelta osuu lakkiin. Osuma
## puuttuu = piste on kuvun ulkopuolella (läpi). Lisäksi reunuksen on oltava pään ympärillä eikä ilmassa.
func _tarkista(laji: String, nro: int, c: Node3D, lakki: Node3D) -> void:
	if lakki == null:
		vikoja += 1
		print("TESTI VIKA %s: lakkia ei ole (pää %d)" % [laji, nro])
		return
	var mi: MeshInstance3D = lakki if lakki is MeshInstance3D else lakki.find_children("*", "MeshInstance3D", true, false)[0]
	var tri := Asento.kolmiot(mi.mesh)
	var inv := mi.global_transform.affine_inverse()
	var pts := Pose.limb_points(c, self, ["Head"])
	var lapi := 0
	var syvin := 0.0
	var laki := -INF
	var kaikkiaan := 0
	for p in pts:
		var q := inv * to_global(p)
		laki = maxf(laki, q.y)
		if q.y < 0.004:
			continue  # reunan alta näkyvä tukka
		if q.y < 0.045:  # reunuksen kohta: säde akselilta ulos osuu reunukseen ennen pistettä = piste on ulkona
			var o := Vector3(0, q.y, 0)
			var u := Asento.osuma(tri, o, (q - o).normalized())
			if not u.is_empty() and (u["position"] as Vector3).distance_to(o) < q.distance_to(o) - 0.001:  # 1 mm on kankaan sisällä (kangas ja nauha 1,5–3 mm)
				lapi += 1
				syvin = maxf(syvin, q.distance_to(u["position"]))
				if lapi <= 3:
					print("  reunuksen läpi kohdassa ", q, " (lakin avaruus)")
			continue
		kaikkiaan += 1
		q += Vector3(0.0013, 0, 0.0009)  # keskiviivan piste osuisi tasan kolmioiden saumaan
		var h := Asento.osuma(tri, q, Vector3.UP)
		if h.is_empty():
			lapi += 1
			if lapi <= 3:
				print("  läpi kohdassa ", q, " (lakin avaruus)")
			var alas := Asento.osuma(tri, q, Vector3.DOWN)
			syvin = maxf(syvin, (q - (alas["position"] as Vector3)).length() if not alas.is_empty() else 0.0)
	print("LAKKI %s pää %d: laki %.3f m reunuksen alareunasta, läpi %d / %d pistettä, ulkona enintään %.1f mm" % [laji, nro, laki, lapi, kaikkiaan, syvin * 1000.0])
	if lapi > 0:
		vikoja += 1
		print("TESTI VIKA %s: pää tai tukka tulee kuvun läpi (pää %d, %d pistettä)" % [laji, nro, lapi])
	if laki < 0.03 or laki > 0.12:
		vikoja += 1
		print("TESTI VIKA %s: lakki irti päästä tai liian syvällä (pää %d, laki %.3f)" % [laji, nro, laki])
