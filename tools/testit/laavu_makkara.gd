extends Node
## Laavun makkaranpaisto (V-204): Keskimmäisen laavun nuotiolla makkaran kanssa (main.gd _laavu_rest -> cutscene.makkara).
## Ajo: tools/testit/aja.sh scene laavu_makkara
## 1. Välianimaatio alkaa ja päättyy pelin omasta reitistä: makkara kuluu (has_sausage false), viesti "Makkara paistettu".
## 2. Kuvat: aloitus (yleiskuva, pää ruudulla), lähikuva paistosta (makkara >= 40 px, suurennos), istuma ja läpimenot
##    tikku kädessä (Asento.seat_report, Asento.solids), asetelma edestä, päädystä ja ylhäältä (Asento.views), syönti
##    (tikku maassa, makkara kädessä), haukku (kärjen etäisyys suuhun, suurennos) ja loppu.
## 3. Tikun kärki hiilloksen yllä paiston aikana, maahan lasketun tikun päät maan pinnassa.
## Kuvat --shot-kansioon (shot_dir). Vikarivit "TESTI VIKA ...".

const Asento := preload("res://tools/testit/asento.gd")
const Cutscene := preload("res://scripts/cutscene.gd")

var main
var shot_dir := "user://laavu_makkara"
var viat := 0


func _vika(t: String) -> void:
	viat += 1
	print("TESTI VIKA ", t)


func _odota(n: int) -> void:
	for i in n:
		await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").piirra(self)


func _kuva(nimi: String) -> Image:
	await _odota(2)
	var img: Image = await load("res://tools/testit/ruutu.gd").otos(self)
	img.save_png(shot_dir.path_join(nimi + ".png"))
	print("kuva ", nimi)
	return img


## Suurennos: ruudun kohta px, puolikoko r px, kolminkertaisena.
func _zoom(img: Image, px: Vector2, r: int, nimi: String) -> void:
	var rect := Rect2i(Vector2i(px) - Vector2i(r, r), Vector2i(r * 2, r * 2)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if rect.size.x < 8 or rect.size.y < 8:
		_vika("%s: suurennoksen kohta ruudun ulkopuolella (%s)" % [nimi, px])
		return
	var c := img.get_region(rect)
	c.resize(rect.size.x * 3, rect.size.y * 3, Image.INTERPOLATE_LANCZOS)
	c.save_png(shot_dir.path_join(nimi + ".png"))
	print("kuva ", nimi)


## Odottaa, kunnes ehto täyttyy (enintään sec s reaaliajassa).
func _kunnes(ehto: Callable, sec: float, mita: String) -> bool:
	var t0 := Time.get_ticks_msec()
	while not ehto.call():
		if Time.get_ticks_msec() - t0 > sec * 1000.0:
			_vika("aikaraja: " + mita)
			return false
		await get_tree().process_frame
	return true


func _paa_ruudulla(cam: Camera3D, ch: Node3D, kuva: String) -> void:
	var p: Vector3 = ch.to_global(ch.bone_position("Head"))
	var s := cam.unproject_position(p)
	var size := get_viewport().get_visible_rect().size
	var ok := not cam.is_position_behind(p) and s.x > 20 and s.x < size.x - 20 and s.y > 20 and s.y < size.y * 0.72
	print("PAA %s: ruudulla (%.0f, %.0f) %s" % [kuva, s.x, s.y, "ok" if ok else "EI"])
	if not ok:
		_vika("%s: pää ei ole kuvassa (tekstityksen yllä)" % kuva)


## Makkaran pituus ruudulla (ehjä 0,15 m, kärjestä kädenpuoleiseen päähän).
func _makkara_px(cam: Camera3D, food: Node3D, kuva: String) -> void:
	var a := cam.unproject_position(food.global_transform * Vector3(0, 0, -0.15))
	var b := cam.unproject_position(food.global_position)
	var px := a.distance_to(b)
	print("MAKKARA %s: pituus ruudulla %.0f px" % [kuva, px])
	if px < 40.0:
		_vika("%s: makkara ruudulla vain %.0f px" % [kuva, px])


## Pysäyttää välianimaation kohtaan nimi (cutscene._testikohta) ja odottaa, että se on siinä.
func _kohta(cs, nimi: String, sec: float) -> bool:
	return await _kunnes(func() -> bool: return cs.test_odottaa == nimi, sec, "välianimaatio kohtaan " + nimi)


func run() -> void:
	DirAccess.make_dir_recursive_absolute(shot_dir)
	main.mokki.ensure_built()
	main.mopo_trip.ensure_built()
	var vl: Node3D = main.mopo_trip.neittava
	if vl.laavu_fire == Vector3.ZERO:
		_vika("laavun nuotiota ei ole Neittävän kartalla (vaala.gd laavu_fire)")
		return
	var pit: Vector3 = vl.to_global(vl.laavu_fire)
	var lake: Vector3 = vl.global_basis * Vector3(vl.laavu_lake.x, 0, vl.laavu_lake.y)
	print("LAAVU nuotio %s, järvelle %s" % [pit, lake])
	# Pelin reitti kuten mokkijarvi_e: mopolla laavun ovelle (vaala.gd ovi "laavu" nuotion kohdalla; jalan mökin
	# kävelyalue ei ulotu laavulle) ja E: main.gd _on_vaala_door -> _laavu_rest -> cutscene.makkara.
	main.tilat.add("humala", -1.0)
	main._start_mopo()
	var mp: CharacterBody3D = main.mopo_trip.mopo
	for car in main.mopo_trip._cars:
		car.process_mode = Node.PROCESS_MODE_DISABLED
		car.visible = false
	var dpos := Vector3.INF
	for dr in vl.doors:
		if dr.id == "laavu":
			dpos = dr.pos
	if dpos == Vector3.INF:
		_vika("laavun ovea ei ole (vaala.gd doors)")
		return
	mp.position = dpos + Vector3(4.0, 0.8, 0)
	mp.speed = 0.0
	mp.velocity = Vector3.ZERO
	for i in 20:
		await get_tree().process_frame
	print("LAAVU vihje mopolla '%s'" % main.mopo_trip.hint)
	main._mopo_dismount()  # F: jalan perille (laavu on "walk"-ovi)
	for i in 5:
		await get_tree().process_frame
	if main.mopo_trip.on_foot == null:
		_vika("mopolta ei noustu")
		return
	main.walker_out.global_position = main.mopo_trip.to_global(dpos + Vector3(1.5, 0.6, 0))
	main.walker_out.velocity = Vector3.ZERO
	for i in 20:
		await get_tree().process_frame
	var cs = main.cutscene
	cs.test_pysayta = {"aloitus": true, "paisto": true, "syonti": true, "haukku2": true, "loppu": true}
	main.has_sausage = true
	print("LAAVU vihje '%s'" % main.mopo_trip.hint)
	Input.action_press("interact")
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release("interact")
	await _odota(2)
	if not cs.busy:
		_vika("makkaranpaisto ei alkanut E:stä laavun ovella (cutscene.busy false, tila %s)" % main.state)
		return
	var cam: Camera3D = cs._cam
	var sub: Label = cs._sub
	# 1. Aloitus: yleiskuva kiertää nuotiota toisen penkin puolelta.
	if not await _kohta(cs, "aloitus", 30.0):
		return
	await get_tree().create_timer(1.4).timeout
	var cast: Dictionary = cs.makkara_cast
	var hero: Node3D = cast.hero
	var st: Dictionary = cast.st
	await _kuva("makkara_aloitus")
	_paa_ruudulla(cam, hero, "makkara_aloitus")
	if cs._title.text != "MAKKARANPAISTO":
		_vika("aloituskuvasta puuttuu otsikko")
	cs.test_pysayta.erase("aloitus")
	# 2. Paisto lähikuvana: makkara hiilloksen yllä.
	if not await _kohta(cs, "paisto", 30.0):
		return
	var food: Node3D = st.food
	var img := await _kuva("makkara_paisto")
	_makkara_px(cam, food, "makkara_paisto")
	_zoom(img, cam.unproject_position(food.global_transform * Vector3(0, 0, -0.075)), 160, "makkara_paisto_suurennos")
	var mid: Vector3 = food.global_transform * Vector3(0, 0, -0.075)
	var vaaka := Vector2(mid.x - pit.x, mid.z - pit.z).length()
	print("TIKKU makkaran keskikohta nuotiosta: vaaka %.2f m, korkeus %.2f m" % [vaaka, mid.y - pit.y])
	if vaaka > 0.3 or mid.y - pit.y < 0.12 or mid.y - pit.y > 0.55:
		_vika("makkara ei ole hiilloksen yllä (vaaka %.2f m, korkeus %.2f m)" % [vaaka, mid.y - pit.y])
	var front: Vector3 = cast.front
	print("ISTUMA penkillä:")
	var istuma: int = Asento.seat_report(hero, cs._props, cast.seat_y, cast.floor_y, front)
	if istuma > 0:
		_vika("istuma penkillä: %d virhettä (ASENTO-rivit)" % istuma)
	var lapi: int = Asento.solids(hero, cs._props)
	print("LAPIMENOT paistaessa: %d" % lapi)
	if lapi > 0:
		_vika("läpimenoja paistaessa: %d" % lapi)
	# Asetelma edestä, päädystä ja ylhäältä omalla kameralla (välianimaatio odottaa).
	var vcam := Camera3D.new()
	vcam.fov = 40.0
	cs._props.add_child(vcam)
	vcam.current = true
	var ctr: Vector3 = hero.to_global(hero.bone_position("pelvis")) + front * 0.5 + Vector3(0, 0.15, 0)
	await Asento.views(vcam, ProjectSettings.globalize_path(shot_dir), "makkara_asento", ctr, 1.3, front, false)
	vcam.queue_free()
	cam.current = true
	await _odota(2)
	cs.test_pysayta.erase("paisto")
	# 3. Syönti: tikku maassa, paistettu makkara kädessä.
	if not await _kohta(cs, "syonti", 40.0):
		return
	food = st.food
	img = await _kuva("makkara_syonti")
	_paa_ruudulla(cam, hero, "makkara_syonti")
	_makkara_px(cam, food, "makkara_syonti")
	_zoom(img, cam.unproject_position(food.global_transform * Vector3(0, 0, -0.075)), 140, "makkara_syonti_suurennos")
	_zoom(img, cam.unproject_position(hero.to_global(hero.bone_position("Head"))), 140, "makkara_kasvot")
	lapi = Asento.solids(hero, cs._props)
	print("LAPIMENOT syödessä levossa: %d" % lapi)
	if lapi > 0:
		_vika("läpimenoja syödessä: %d" % lapi)
	var stick: Node3D = cast.stick
	for e in [["tyvi", stick.global_transform * Vector3(0, 0, Cutscene.MAKKARA_TIKKU_TAKA)], ["kärki", stick.global_position + (stick.global_transform.basis * Vector3(0, 0, -1)).normalized() * 1.0]]:
		var p: Vector3 = e[1]
		var maa: float = cs._maa(p, p.y)
		print("TIKKU maassa %s: %.3f m maan yllä" % [e[0], p.y - maa])
		if p.y - maa < -0.005 or p.y - maa > 0.06:
			_vika("maassa olevan tikun %s %.3f m maasta" % [e[0], p.y - maa])
	cs.test_pysayta.erase("syonti")
	# 4. Toinen haukku suulla.
	if not await _kohta(cs, "haukku2", 30.0):
		return
	img = await _kuva("makkara_haukku")
	var palat: Array = food.get_meta("palat")
	var pala: Node3D = palat[1]
	var karki: Vector3 = food.global_transform * Vector3(0, 0, -0.1)  # 2. palan kärjenpuoleinen pää (1. haukattu pois)
	var suu: Vector3 = cast.mouth
	print("HAUKKU 2: kärki suusta %.3f m, pala näkyvissä %s" % [karki.distance_to(suu), pala.visible])
	if karki.distance_to(suu) > 0.06:
		_vika("haukku 2: makkaran kärki %.3f m suusta" % karki.distance_to(suu))
	_zoom(img, cam.unproject_position(suu), 150, "makkara_haukku_suurennos")
	lapi = Asento.solids(hero, cs._props)
	print("LAPIMENOT haukatessa: %d" % lapi)
	if lapi > 0:
		_vika("läpimenoja haukatessa: %d" % lapi)
	cs.test_pysayta.erase("haukku2")
	# 5. Loppu ja paluu peliin.
	if not await _kohta(cs, "loppu", 30.0):
		return
	await _kuva("makkara_loppu")
	cs.test_pysayta.erase("loppu")
	await _kunnes(func() -> bool: return not cs.busy, 20.0, "makkaranpaisto päättyy")
	await _odota(5)
	var viesti: String = main._msg.text
	print("LOPPU tila %s, makkara mukana %s, viesti '%s'" % [main.state, main.has_sausage, viesti.replace("\n", " | ")])
	if main.has_sausage:
		_vika("makkara ei kulunut")
	if not viesti.contains("Makkara paistettu"):
		_vika("loppuviesti puuttuu")
	var paikka: Vector3 = main.player.global_position
	print("LOPPU pelaaja nuotiosta %.1f m (%s)" % [Vector2(paikka.x - pit.x, paikka.z - pit.z).length(), main.player.name])
	if Vector2(paikka.x - pit.x, paikka.z - pit.z).length() > 6.0:
		_vika("pelaaja ei ole laavulla välianimaation jälkeen")
	print("LAAVU_MAKKARA valmis, vikoja %d" % viat)
