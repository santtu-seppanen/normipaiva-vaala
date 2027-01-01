extends Node3D
## Halauksen liike (scripts/halaus.gd Ajo) ruutu ruudulta: jalkojen liukuma maassa, käsivarsien läpimeno toisen vartaloon ja kasvojen
## läpimeno lähestymisessä, halauksessa, suudelmassa ja irrotessa. Filminauha kuvina. Ajo: aja.sh --kiintea tscn tools/testit/halaus_liike.tscn
## Rivit HL.

const Looks := preload("res://scripts/looks.gd")
const Cut := preload("res://scripts/cutscene.gd")
const Halaus := preload("res://scripts/halaus.gd")
const Mitta := preload("res://tools/testit/halaus_mitta.gd")

var out := "user://halaus_liike"
var vikoja := 0
var _edel := {}


func _ok(ehto: bool, t: String) -> void:
	print("%s %s" % ["HL OK" if ehto else "TESTI VIKA halaus_liike:", t])
	vikoja += int(not ehto)


func _ready() -> void:
	for x in OS.get_cmdline_user_args():
		if not x.begins_with("--"):
			out = x
	DirAccess.make_dir_recursive_absolute(out)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.45, 0.5, 0.58)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.9, 0.88, 0.85)
	we.environment.ambient_light_energy = 0.6
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 35, 0)
	add_child(sun)
	_aja.call_deferred()


func _aja() -> void:
	var he := Looks.make(self, Cut.HELENA)
	var me := Looks.make(self, Looks.player())
	he.name = "Helena"
	me.name = "Sankari"
	for c: Node3D in [he, me]:
		c.play("Idle", 0.0)
	var h := Halaus.new(he, me, Vector3.ZERO, Vector3.RIGHT)
	h.aseta(0.0, 0.0, 0.0)
	for i in 6:
		await get_tree().process_frame
	h.laske()
	var ajo := Halaus.Ajo.new()
	ajo.h = h
	add_child(ajo)
	var cam := Camera3D.new()
	cam.fov = 34.0
	add_child(cam)
	cam.current = true
	cam.look_at_from_position(Vector3(0.5, 1.2, 3.7), Vector3(0, 0.95, 0), Vector3.UP)
	for v: Array in [["lahestyy", 1.0, 1.0, 0.0], ["suukko", 1.0, 1.0, 1.0], ["takaisin", 1.0, 1.0, 0.0], ["irti", 0.0, 0.0, 0.0]]:
		ajo.lahella_t = v[1]
		ajo.halaus_t = v[2]
		ajo.suukko_t = v[3]
		var liuku := 0.0
		var kasi := 0.0
		var kasi_r := ""
		var paa := 0.0
		var paa_r := 0
		var n := 0
		_edel.clear()
		while (not ajo.valmis() or n < 4) and n < 400:
			await get_tree().process_frame
			for c: Node3D in [he, me]:
				c.refresh_pose()
				liuku += _liuku(c)
			if n % 4 == 0:
				for p: Array in [[he, me], [me, he]]:
					var k: Array = Mitta.kadet(p[0], p[1])
					if k[0] > kasi:
						kasi = k[0]
						kasi_r = "%s %s ruutu %d" % [p[0].name, k[1], n]
				var pl: float = Mitta.paat(he, me, self, Vector3.RIGHT)
				if pl > paa:
					paa = pl
					paa_r = n
			if n % 12 == 0:
				await load("res://tools/testit/ruutu.gd").kuva(self, "%s/%s_%03d.png" % [out, v[0], n])
			n += 1
		print("HL %s: %d ruutua, jalat liukuvat %.0f mm, käsivarsi vartalossa %.0f mm (%s), päät sisäkkäin %.0f mm (ruutu %d)" % [v[0], n, liuku * 1000.0, kasi * 1000.0, kasi_r, paa * 1000.0, paa_r])
		if v[3] > 0.5:  # pidetään 1,5 s: hengitys ei saa viedä huulia erilleen eikä sisäkkäin
			var pahin := Vector3.ZERO
			for i in 90:
				await get_tree().process_frame
				var e: Vector3 = h.ero() * 1000.0
				pahin = Vector3(maxf(pahin.x, absf(e.x)), maxf(pahin.y, absf(e.y)), maxf(pahin.z, absf(e.z - Halaus.HUULET * 1000.0)))
				if i % 10 == 0:
					print("HL huulet %d: %s" % [i, e.round()])
			_ok(pahin.x < 8.0 and pahin.y < 8.0 and pahin.z < 8.0, "huulet kohdakkain koko suudelman (%s mm)" % pahin.round())
		_ok(liuku < 0.05, "%s: jalat pysyvät maassa (%.0f mm)" % [v[0], liuku * 1000.0])
		# Otteet haetaan senhetkisestä hengityksen vaiheesta: jäännös vaihtelee ajosta toiseen 12-27 mm (V-rivi docs/avoimet-viat.md).
		_ok(kasi < 0.03, "%s: käsivarret eivät mene vartalon läpi (%.0f mm)" % [v[0], kasi * 1000.0])
		_ok(paa < 0.012, "%s: päät eivät mene sisäkkäin (%.0f mm)" % [v[0], paa * 1000.0])
	print("HL valmis, vikoja %d" % vikoja)
	get_tree().quit()


## Maassa olevien jalkaterien vaakaliike edellisestä ruudusta: se jalka, joka on alempana, kantaa.
func _liuku(c: Node3D) -> float:
	var l := [c.to_global(c.bone_position("foot_l")), c.to_global(c.bone_position("foot_r"))]
	var out_s := 0.0
	if _edel.has(c):
		var pohja := minf(l[0].y, l[1].y)
		var pienin := INF
		for i in 2:
			if l[i].y < pohja + 0.012:
				pienin = minf(pienin, Vector2(l[i].x - _edel[c][i].x, l[i].z - _edel[c][i].z).length())
		out_s = pienin
	_edel[c] = l
	return out_s
