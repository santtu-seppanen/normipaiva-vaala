extends Node3D
## Sylinteriote (scripts/ote.gd): kolme hahmoa (Quaterniuksen mies, MPFB-mies ja -nainen) pitävät tölkkiä oikeassa ja
## pulloa vasemmassa kädessä. Mittaa paistetusta verkosta sormien, peukalon ja kämmenen raon esineen pintaan
## (OTE-rivit; läpi yli 4 mm tai etusormi/keskisormi/kämmen yli 12 mm irti = TESTI VIKA) ja ottaa lähikuvat
## jokaisesta kädestä neljästä suunnasta. Lopuksi sama pysty-optiolla ja juomisasennossa.
## Ajo: tools/testit/aja.sh tscn tools/testit/ote.tscn [kansio]

const Looks := preload("res://scripts/looks.gd")
const Ote := preload("res://scripts/ote.gd")
const Pose := preload("res://scripts/pose.gd")
const B := preload("res://scripts/build.gd")

const LAPI := -0.004
## Peukalon tyven lihas (tenari) on pehmeä ja painuu esinettä vasten (CLAUDE.md: tarkoituksellinen sisäkkäisyys).
const TENARI_LAPI := -0.008
const IRTI := 0.012
var out := "user://ote"
var cam: Camera3D
var vika := 0


## Tölkki (r 33 mm, k 115 mm) tai pullo (rungon r 30 mm, k 230 mm, kaula ja korkki); origo pohjassa, +Y ylös.
func _esine(pullo: bool) -> Node3D:
	var n := Node3D.new()
	if pullo:
		B.mesh(n, B.cyl(0.030, 0.030, 0.15, 24), Vector3(0, 0.075, 0), Color(0.35, 0.22, 0.08))
		B.mesh(n, B.cyl(0.013, 0.030, 0.04, 24), Vector3(0, 0.17, 0), Color(0.35, 0.22, 0.08))
		B.mesh(n, B.cyl(0.013, 0.013, 0.05, 16), Vector3(0, 0.215, 0), Color(0.35, 0.22, 0.08))
		B.mesh(n, B.cyl(0.014, 0.014, 0.012, 16), Vector3(0, 0.245, 0), Color(0.8, 0.75, 0.2))
		B.mesh(n, B.cyl(0.0305, 0.0305, 0.07, 24), Vector3(0, 0.08, 0), Color(0.9, 0.85, 0.7))  # etiketti
	else:
		B.mesh(n, B.cyl(0.033, 0.033, 0.105, 24), Vector3(0, 0.0575, 0), Color(0.15, 0.3, 0.75))
		B.mesh(n, B.cyl(0.027, 0.03, 0.01, 24), Vector3(0, 0.115, 0), Color(0.8, 0.8, 0.82))
		B.mesh(n, B.cyl(0.03, 0.027, 0.005, 24), Vector3(0, 0.0025, 0), Color(0.8, 0.8, 0.82))
	n.set_meta("r", 0.030 if pullo else 0.033)
	n.set_meta("h", 0.15 if pullo else 0.115)
	return n


## Raot esineen kyljen pintaan (m) osittain: negatiivinen = sisällä.
func _mittaa(ch: Node3D, lr: String, obj: Node3D, nimi: String) -> void:
	var r: float = obj.get_meta("r")
	var h: float = obj.get_meta("h")
	var o := obj.global_position
	var ax := obj.global_basis.y.normalized()
	var osat := {"etusormi": "index", "keskisormi": "middle", "nimetön": "ring", "pikkurilli": "pinky", "peukalo": "thumb"}
	var rivit := []
	for osa in osat.keys() + ["kämmen", "tenari"]:
		var bones: Array = ["hand" + lr] if osa == "kämmen" else (["thumb_01" + lr] if osa == "tenari" else [])
		if bones.is_empty():
			for k in (["02", "03"] if osa == "peukalo" else ["01", "02", "03"]):
				bones.append("%s_%s%s" % [osat[osa], k, lr])
		var pts := Pose.limb_points(ch, self, bones, 1)
		var lo := INF
		var near := 0
		for p in pts:
			var d := p - o
			var t := d.dot(ax)
			if t < 0.0 or t > h:
				continue
			var g := (d - ax * t).length() - r
			lo = minf(lo, g)
			if g < 0.006:
				near += 1
		rivit.append("%s %s" % [osa, ("%.1f mm (%d lähellä)" % [lo * 1000.0, near]) if lo < INF else "-"])
		if lo < (TENARI_LAPI if osa == "tenari" else LAPI):
			print("TESTI VIKA ote %s %s menee esineen sisään %.1f mm" % [nimi, osa, -lo * 1000.0])
			vika += 1
		if osa in ["etusormi", "keskisormi", "kämmen"] and lo > IRTI:
			print("TESTI VIKA ote %s %s ei koske esineeseen (%.1f mm)" % [nimi, osa, lo * 1000.0])
			vika += 1
	print("OTE %s: %s" % [nimi, ", ".join(rivit)])
	# Kierto: kuinka pitkälle sormi kulkee esineen ympäri rystysestä kärkeen, ja kärjen luun etäisyys akselista.
	var sk: Skeleton3D = ch.skeleton
	var kulmat := []
	var harot := []
	for osa in osat:
		var ka: Array = []
		for k in ["01", "02", "03", "04_leaf"]:
			var bi := sk.find_bone("%s_%s%s" % [osat[osa], k, lr])
			if bi >= 0:
				var d: Vector3 = sk.global_transform * sk.get_bone_global_pose(bi).origin - o
				ka.append([(d - ax * d.dot(ax)), d.dot(ax)])
		var summa := 0.0
		for k in range(1, ka.size()):
			summa += rad_to_deg((ka[k - 1][0] as Vector3).angle_to(ka[k][0]))
		kulmat.append("%s %.0f° (kärki %.0f mm akselista)" % [osa, summa, (ka[-1][0] as Vector3).length() * 1000.0])
		harot.append("%.0f" % ((ka[-1][1] as float) * 1000.0))
	# Jokainen jaos erikseen: sormenpää ei saa leijua irti pinnasta, kun tyvi koskee siihen.
	var jaokset := []
	for osa in osat:
		var rivi := []
		for k in ["01", "02", "03"]:
			var lo2 := INF
			for p in Pose.limb_points(ch, self, ["%s_%s%s" % [osat[osa], k, lr]], 1):
				var d: Vector3 = p - o
				var t := d.dot(ax)
				if t > -0.02 and t < h + 0.02:
					lo2 = minf(lo2, (d - ax * t).length() - r)
			rivi.append("%.0f" % (lo2 * 1000.0))
		jaokset.append("%s %s" % [osa, "/".join(rivi)])
	print("JAOKSET %s (rako mm tyvi/keski/kärki): %s" % [nimi, ", ".join(jaokset)])
	print("KIERTO %s: %s; kärkien korkeudet %s mm" % [nimi, ", ".join(kulmat), " ".join(harot)])


## Lähikuvat hahmon suhteen (vartalo ei peitä): edestä, takaa, ulkosivulta, ylhäältä ja alaviistosta edestä.
func _kuvat(ch: Node3D, obj: Node3D, nimi: String) -> void:
	var c: Vector3 = obj.global_transform * Vector3(0, float(obj.get_meta("h")) * 0.5, 0)
	var fw := -ch.global_basis.z.normalized()  # hahmot katsovat -Z:aan (kuva ote_hahmot)
	var lat := c - ch.global_position
	lat = Vector3(lat.x, 0, lat.z)
	lat = (lat - fw * lat.dot(fw)).normalized()
	var imgs := []
	for v in [fw, -fw, lat, Vector3(0, 1, 0) + fw * 0.05, (fw - Vector3.UP * 0.8 + lat * 0.3).normalized()]:
		var up := Vector3.UP if absf(v.normalized().y) < 0.9 else fw
		cam.look_at_from_position(c + v * 0.32, c, up)
		for i in 2:
			await get_tree().process_frame
		await load("res://tools/testit/ruutu.gd").piirra(self)
		imgs.append(get_viewport().get_texture().get_image())
	var w: int = imgs[0].get_width() / 2
	var hh: int = imgs[0].get_height() / 2
	var sheet := Image.create(w * 3, hh * 2, false, imgs[0].get_format())
	for i in imgs.size():
		var im: Image = imgs[i]
		im.resize(w, hh, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(im, Rect2i(0, 0, w, hh), Vector2i((i % 3) * w, (i / 3) * hh))
	sheet.save_png(out.path_join("ote_%s.png" % nimi))
	print("kuva ote_%s (edestä, takaa, ulkosivulta, ylhäältä, alaviistosta)" % nimi)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.6, 0.65)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.72)
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 150, 0)
	sun.shadow_enabled = true
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = 40.0
	cam.near = 0.02
	add_child(cam)
	cam.current = true
	var hahmot := [["quaternius", {"mpfb": false}], ["mpfb_mies", Looks.player()], ["mpfb_nainen", {"model": "female"}]]
	var chars := []
	for i in hahmot.size():
		var ch: Node3D = Looks.make(self, hahmot[i][1])
		ch.position = Vector3(i * 2.0, 0, 0)
		ch.play("Idle", 0.0)
		chars.append(ch)
	for i in 10:
		await get_tree().process_frame
	for i in hahmot.size():
		var ch: Node3D = chars[i]
		var tolkki := _esine(false)
		var pullo := _esine(true)
		Ote.hold(ch, "_r", tolkki, 0.033, Vector3(0, 0.06, 0))
		Ote.hold(ch, "_l", pullo, 0.030, Vector3(0, 0.08, 0))
		ch.set_meta("t", tolkki)
		ch.set_meta("p", pullo)
	for i in 6:
		await get_tree().process_frame
	for i in hahmot.size():
		var ch: Node3D = chars[i]
		_mittaa(ch, "_r", ch.get_meta("t"), hahmot[i][0] + "_tolkki")
		_mittaa(ch, "_l", ch.get_meta("p"), hahmot[i][0] + "_pullo")
		await _kuvat(ch, ch.get_meta("t"), hahmot[i][0] + "_tolkki")
		await _kuvat(ch, ch.get_meta("p"), hahmot[i][0] + "_pullo")
	# Koko hahmo edestä: esineet käsissä ja ranteen asento.
	cam.fov = 50.0
	cam.look_at_from_position(Vector3(5.2, 1.2, -3.2), Vector3(2.0, 0.95, 0))  # edestä viistosti (hahmot katsovat -Z:aan)
	await _odota()
	get_viewport().get_texture().get_image().save_png(out.path_join("ote_hahmot.png"))
	# Pysty: ranne kääntää tölkin pystyyn (Idle: käsi roikkuu, ote ilman pystyä kallistaa tölkkiä).
	for ch in chars:
		Ote.hold(ch, "_r", ch.get_meta("t"), 0.033, Vector3(0, 0.06, 0), {"pysty": 1.0})
	for i in 6:
		await get_tree().process_frame
	await _odota()
	get_viewport().get_texture().get_image().save_png(out.path_join("ote_hahmot_pysty.png"))
	for i in hahmot.size():
		var ch: Node3D = chars[i]
		_mittaa(ch, "_r", ch.get_meta("t"), hahmot[i][0] + "_tolkki_pysty")
		var kal: float = rad_to_deg((ch.get_meta("t") as Node3D).global_basis.y.normalized().angle_to(Vector3.UP))
		print("OTE %s tölkin kallistus pystyssä %.0f°" % [hahmot[i][0], kal])
	await _kuvat(chars[1], chars[1].get_meta("t"), "mpfb_mies_tolkki_pysty")
	# Paksummat astiat: kuksa (36 mm) ja pokaali (52,5 mm).
	for sade: float in [0.036, 0.0525]:
		var nimi := "mpfb_mies_r%d" % roundi(sade * 1000.0)
		var astia := Node3D.new()
		B.mesh(astia, B.cyl(sade, sade, 0.12, 32), Vector3(0, 0.06, 0), Color(0.55, 0.35, 0.2))
		astia.set_meta("r", sade)
		astia.set_meta("h", 0.12)
		Ote.hold(chars[1], "_l", astia, sade, Vector3(0, 0.055, 0), {"pysty": 1.0})
		for i in 6:
			await get_tree().process_frame
		_mittaa(chars[1], "_l", astia, nimi)
		await _kuvat(chars[1], astia, nimi)
	# Ilman kyynärpäätä: vain kyynärvarren kierto ja ranne rajoissaan (roikkuvalla kädellä tölkki jää vinoon).
	for ch in chars:
		Ote.hold(ch, "_r", ch.get_meta("t"), 0.033, Vector3(0, 0.06, 0), {"pysty": 1.0, "kyynarpaa": false})
	for i in 6:
		await get_tree().process_frame
	cam.fov = 50.0
	cam.look_at_from_position(Vector3(5.2, 1.2, -3.2), Vector3(2.0, 0.95, 0))
	await _odota()
	get_viewport().get_texture().get_image().save_png(out.path_join("ote_hahmot_ranne.png"))
	for i in hahmot.size():
		var kal: float = rad_to_deg((chars[i].get_meta("t") as Node3D).global_basis.y.normalized().angle_to(Vector3.UP))
		print("OTE %s tölkin kallistus vain ranteella %.0f°" % [hahmot[i][0], kal])
	print("TESTI valmis" if vika == 0 else "TESTI VIKA otteessa %d vikaa" % vika)
	get_tree().quit()


func _odota() -> void:
	for i in 3:
		await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").piirra(self)
