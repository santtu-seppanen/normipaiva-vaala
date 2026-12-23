extends Node
## Mökin sisäsaunan välianimaatio (main.gd _sauna_cutscene(true) -> cutscene.sauna_relax, Santtu tuo kaljat).
## Ajo: tools/testit/aja.sh scene sisasauna (Helena vieraana: SISASAUNA_VIERAS=helena tools/testit/aja.sh scene sisasauna)
## Kuvat jokaisesta vaiheesta, jossa tölkki on kädessä: Santtu ovella (kaksi tölkkiä), ojennus, Santtu istuu, hörppy
## (tölkki suulla) ja hörpyn jälkeen. Jokaisesta kuvasta suurennos käsistä. Mittaa:
## - OTE: tölkin kylki kämmenessä (käden luun etäisyys tölkin akselista), tölkin kallistus (pysty, paitsi hörpyssä).
## - HORPPY: tölkin suu suun edessä (etäisyys suuhun).
## - LAPIMENO: kehon omat läpimenot (Lapimenot.mittaa) jokaisen kuvan hahmoilla (LAPIMENOT_POIS=1: ilman korjausta).
## Kuvat --shot-kansioon (shot_dir). Vikarivit "TESTI VIKA ...".

var main
var shot_dir := "user://sisasauna"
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
	var h: float = main.tilat.value("humala")
	print("kuva %s (humala %.2f)" % [nimi, h])
	if h > 0.0:
		_vika("%s: kuva humalassa (%.2f)" % [nimi, h])
	return img


## Suurennos: ruudun kohta px, puolikoko r px, kolminkertaisena.
func _zoom(img: Image, px: Vector2, r: int, nimi: String) -> void:
	var rect := Rect2i(Vector2i(px) - Vector2i(r, r), Vector2i(r * 2, r * 2)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if rect.size.x < 8 or rect.size.y < 8:
		print("SUURENNOS %s: kohta ruudun ulkopuolella (%s)" % [nimi, px])
		return
	var c := img.get_region(rect)
	c.resize(rect.size.x * 3, rect.size.y * 3, Image.INTERPOLATE_LANCZOS)
	c.save_png(shot_dir.path_join(nimi + ".png"))
	print("kuva ", nimi)


func _kunnes(ehto: Callable, sec: float, mita: String) -> bool:
	var t0 := Time.get_ticks_msec()
	while not ehto.call():
		if Time.get_ticks_msec() - t0 > sec * 1000.0:
			_vika("aikaraja: " + mita)
			return false
		await get_tree().process_frame
	return true


## Kaikki tölkit (sylinterit, säde 0,033) hahmon käden lähellä: tölkin akselin etäisyys kämmenestä ja kallistus.
func _ote(ch: Node3D, kuka: String, kuva: String, pysty := true) -> void:
	if not is_instance_valid(ch):
		return
	for lr in ["_l", "_r"]:
		var hand: Vector3 = ch.to_global(ch.bone_position("hand" + lr))
		var can := _lahin_tolkki(hand)
		if can == null:
			continue
		var ax: Vector3 = can.global_basis.y.normalized()
		var c: Vector3 = can.global_position  # tölkin verkko on keskitetty
		var d := (hand - c)
		var etais := (d - ax * d.dot(ax)).length()
		var kall := rad_to_deg(ax.angle_to(Vector3.UP))
		print("OTE %s %s%s: tölkin akseli %.1f cm käden luusta, kallistus %.0f°, ote %s" % [kuva, kuka, lr, etais * 100.0, kall,
			"kyllä" if ch.has_grip(lr) else "ei"])
		if not ch.is_ancestor_of(can):
			continue  # toisen hahmon kädessä (ojennus)
		if not ch.has_grip(lr):
			_vika("%s: %s%s pitää tölkkiä ilman sylinteriotetta" % [kuva, kuka, lr])
		if pysty and kall > 20.0:
			_vika("%s: %s%s tölkki %.0f° vinossa" % [kuva, kuka, lr, kall])


var _tolkit: Array = []


func _keraa(n: Node) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh is CylinderMesh:
		var m := (n as MeshInstance3D).mesh as CylinderMesh
		if absf(m.top_radius - 0.033) < 0.002 and absf(m.height - 0.12) < 0.01:
			_tolkit.append(n)
	for k in n.get_children():
		_keraa(k)


func _lahin_tolkki(p: Vector3) -> Node3D:
	_tolkit.clear()
	_keraa(main.cutscene)
	var best: Node3D = null
	var bd := 0.16
	for t: Node3D in _tolkit:
		if not t.is_visible_in_tree():
			continue
		var dd := t.global_position.distance_to(p)
		if dd < bd:
			bd = dd
			best = t
	return best


func _kadet(img: Image, ch: Node3D, nimi: String) -> void:
	if not is_instance_valid(ch):
		return
	var cam: Camera3D = main.cutscene._cam
	var lm: Array = load("res://scripts/lapimenot.gd").mittaa(ch)
	print("LAPIMENO %s %s: %s" % [nimi, ch.name, ", ".join(lm) if not lm.is_empty() else "ei"])
	for lr in ["_l", "_r"]:
		var p: Vector3 = ch.to_global(ch.bone_position("hand" + lr))
		if cam.is_position_behind(p):
			continue
		var r := int(clampf(0.12 / maxf(cam.global_position.distance_to(p), 0.3) * 600.0, 50.0, 160.0))
		_zoom(img, cam.unproject_position(p), r, "%s_kasi%s" % [nimi, lr])


func run() -> void:
	DirAccess.make_dir_recursive_absolute(shot_dir)
	main.mokki.ensure_built()
	main.state = "cutscene"
	main.player.controls_enabled = false
	main._hud.visible = false
	# Selvin päin: tallennuksen humala näkyy kuvissa kaksoiskuvana (humala_fx) ja heiluttaa kameraa.
	main.tilat.values["humala"] = 0.0
	await _odota(20)
	var cs = main.cutscene
	# SISASAUNA_VIERAS=helena: Santun sijaan Helena (kuten Uiton saunassa), alasti kuten kaikki saunassa.
	cs.sauna_guest = OS.get_environment("SISASAUNA_VIERAS")
	print("vieras %s" % (cs.sauna_guest if cs.sauna_guest != "" else "santtu"))
	var mi = main.mokki_int
	var valmis := [false]
	cs.test_hold = true
	cs.sauna_relax(mi.global_transform, false, func() -> void: valmis[0] = true, mi.sauna_layout(), true,
		mi.cutscene_nodes(), [])
	var sub: Label = cs._sub
	await _kunnes(func() -> bool: return cs._title.text == "SISÄSAUNA", 10.0, "otsikko")
	await get_tree().create_timer(1.0).timeout
	var img := await _kuva("1_aloitus")
	var hero: Node3D = cs.sauna_cast.get("hero")
	_kadet(img, hero, "1_aloitus")
	if not await _kunnes(func() -> bool: return sub.text.begins_with("Ovi narahtaa"), 40.0, "Santtu ovella"):
		cs.test_hold = false
		return
	# Santtu kävelee sisään kaksi tölkkiä käsissä.
	var santtu: Node3D = null
	await get_tree().create_timer(0.3).timeout
	for n in cs._props.get_children():
		if n != hero and n.has_method("set_grip") and n.is_visible_in_tree():
			santtu = n
	img = await _kuva("2_santtu_sisaan")
	_kadet(img, santtu, "2_santtu_sisaan")
	_ote(santtu, "santtu", "2_santtu_sisaan")
	await _kunnes(func() -> bool: return sub.text.begins_with("Santtu: ") or sub.text.begins_with("Helena: "), 30.0, "Santun ojennus")
	var st0: Dictionary = cs.sauna_cast.get("st", {})
	await _kunnes(func() -> bool: return float(st0.get("reach", 0.0)) > 0.97, 10.0, "käsi kaljalla")
	hero.refresh_pose()
	cs.process_mode = Node.PROCESS_MODE_DISABLED  # ohjelmistopiirto on hidas: välianimaatio (tweenit, hahmot) seis kuvan ajaksi
	img = await _kuva("3_ojennus")
	cs.process_mode = Node.PROCESS_MODE_INHERIT
	_ote(santtu, "santtu", "3_ojennus")
	_kadet(img, santtu, "3_ojennus")
	_kadet(img, hero, "3_ojennus_hero")
	await _kunnes(func() -> bool: return cs.sauna_cast.get("st", {}).has("santtu"), 20.0, "Santtu istuu")
	await get_tree().create_timer(1.0).timeout
	img = await _kuva("4_istuu")
	# Sukuelimet lauteen päällä, eivät sen läpi (Asento.sukuelimet: ei istuimen sietorajaa).
	var AsentoS = load("res://tools/testit/asento.gd")
	for su_ch in [hero, santtu]:
		if su_ch != null:
			var su: float = AsentoS.sukuelimet(su_ch, cs)
			if su > 0.005:
				_vika("sukuelimet lauteen sisällä %.3f m (%s)" % [su, su_ch.name])
	_kadet(img, santtu, "4_istuu_santtu")
	_kadet(img, hero, "4_istuu_hero")
	_ote(santtu, "santtu", "4_istuu")
	_ote(hero, "hero", "4_istuu")
	await _kunnes(func() -> bool: return sub.text.begins_with("Hörppy"), 90.0, "hörppy")
	var st: Dictionary = cs.sauna_cast.get("st", {})
	await _kunnes(func() -> bool: return float(st.get("sip", 0.0)) > 0.97, 5.0, "tölkki suulla")
	hero.refresh_pose()  # tämän ruudun IK asentoon heti (ohjelmistopiirron ruutu on hidas, hörppy kestää 0,6 s)
	cs.process_mode = Node.PROCESS_MODE_DISABLED
	img = await _kuva("5_horppy")
	_kadet(img, hero, "5_horppy")
	_ote(hero, "hero", "5_horppy", false)
	var can: Node3D = _lahin_tolkki(hero.to_global(hero.bone_position("hand_r")))
	if can != null:
		var head: Vector3 = hero.to_global(hero.bone_position("Head"))
		var mouth := head + hero.global_basis.z * -0.12 + Vector3(0, -0.06, 0)
		var lip: Vector3 = can.global_transform * Vector3(0, 0.06, 0)
		print("HORPPY: tölkin suu %.1f cm suusta (sip %.2f)" % [lip.distance_to(mouth) * 100.0, float(st.sip)])
		if lip.distance_to(mouth) > 0.04:
			_vika("hörppy: tölkin suu %.1f cm suusta" % (lip.distance_to(mouth) * 100.0))
	cs.process_mode = Node.PROCESS_MODE_INHERIT
	await _kunnes(func() -> bool: return float(st.get("sip", 1.0)) < 0.03, 5.0, "hörpyn jälkeen")
	await get_tree().create_timer(1.0).timeout
	img = await _kuva("6_jalkeen")
	_kadet(img, hero, "6_jalkeen")
	_ote(hero, "hero", "6_jalkeen")
	cs.test_hold = false
	await _kunnes(func() -> bool: return valmis[0], 15.0, "loppu")
	print("SISASAUNA valmis, vikoja %d" % viat)
