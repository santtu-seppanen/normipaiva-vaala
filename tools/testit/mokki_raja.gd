extends Node
## Mökin kävelyalueen raja (V-743): rajalla kerrotaan, että kauemmas mennään mopolla (ja missä avaimet ovat), ja ilman avaimia
## viinakätkön kompassi osoittaa vain kävelyalueen kätköihin. Ajo: aja.sh scene mokki_raja

const Mokki := preload("res://scripts/mokki.gd")

var main
var vikoja := 0


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("RAJA OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


func _fys(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Itäreunalle ja juoksua ulospäin, kunnes ollaan rajalla (puu voi olla tiellä: seuraava kulma): palauttaa viestin.
func _rajalle() -> String:
	for aste: float in [-20.0, -8.0, 4.0, 16.0, 28.0, -32.0, -44.0]:
		var v: Array = await _kohti(deg_to_rad(aste))
		if v[0]:
			return v[1]
	_ok(false, "rajalle ei päästy mistään kulmasta")
	return ""


func _kohti(kulma: float) -> Array:
	var z: Array = Mokki.WALK_ZONES[0]
	var m: Vector2 = z[0] + Vector2.from_angle(kulma) * (float(z[1]) - 3.5)
	var l := Mokki.to_local2(m)
	main._place_on_foot(main.mokki.gpos(Vector3(l.x, 0.4, l.y)))
	var ulos: Vector2 = Mokki.to_local2(m + Vector2.from_angle(kulma)) - l
	var g: Vector3 = main.mokki.global_basis * Vector3(ulos.x, 0, ulos.y)
	main.walker_out.global_rotation.y = atan2(-g.x, -g.z)  # hahmo rajalle päin
	CamCtl.yaw = 0.0
	CamCtl.pitch = -0.1
	await _fys(20)
	main._msg_queue.clear()
	main._show_message("", 0.0)
	main._raja_viesti_ms = -100000
	Input.action_press("forward")
	var viesti := ""
	var perilla := 0
	for i in 600:
		await get_tree().physics_frame
		if viesti == "" and main._msg.text != "":
			viesti = main._msg.text
		var q: Vector3 = main.mokki.to_local(main.walker_out.global_position)
		if Mokki.zone_sd(Mokki.to_map2(Vector2(q.x, q.z))) > -1.6:
			perilla += 1
			if perilla > 60:
				break
	Input.action_release("forward")
	var w: Vector3 = main.mokki.to_local(main.walker_out.global_position)
	var sd := Mokki.zone_sd(Mokki.to_map2(Vector2(w.x, w.z)))
	print("RAJA kulma %d: etäisyys rajaan %.1f m, viesti '%s'" % [roundi(rad_to_deg(kulma)), sd, viesti])
	return [sd > -1.6, viesti]


func run() -> void:
	var n := 0
	while (main.cutscene.busy or main.state != "ulkona") and n < 600:
		await get_tree().process_frame
		n += 1
	main._hud.visible = true
	main.clock_min = 12.0 * 60.0
	var naytos0: int = main.quests.tarina.naytos
	main.quests.tarina.naytos = 1
	main.viina_found = ["kossu"]
	var t := await _rajalle()
	_ok(t.contains("mopolla") and t.contains("avaimet"), "ilman avaimia: mopolla, avaimet Santulla")
	await load("res://tools/testit/ruutu.gd").kuva(self, _polku("ilman_avaimia"))
	# Kaikki paitsi Ranta-Rosvon kätkö löydetty: kompassi ei ohjaa kävelyalueen ulkopuolelle.
	var kaikki := []
	for v: Dictionary in Mokki.VIINA:
		if not v.has("at"):
			kaikki.append(v.id)
	var alueella := 0
	var pos: Array[Vector2] = Mokki.viina_positions()
	for i in pos.size():
		if Mokki.zone_sd(Mokki.to_map2(pos[i])) <= -1.0:
			alueella += 1
	main.viina_found = kaikki
	await _fys(6)
	print("RAJA kätköjä kävelyalueella %d / %d, kompassi %s, lähin %s" % [alueella, pos.size(), main._compass.has_cache, main._viina_nearest()])
	_ok(not main._compass.has_cache and int(main._viina_nearest()[0]) == -1, "ilman avaimia kompassi ei näytä kaukaista kätköä")
	main.quests.tarina.naytos = 2
	await _fys(6)
	_ok(main._compass.has_cache and int(main._viina_nearest()[0]) >= 0, "avainten jälkeen kompassi näyttää kaukaisen kätkön")
	t = await _rajalle()
	_ok(t.contains("mopolla") and not t.contains("avaimet"), "avainten kanssa: mopolla")
	main.quests.tarina.naytos = naytos0
	print("RAJA valmis, vikoja %d" % vikoja)


func _polku(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_" + suffix + ".png")
	return "user://raja_" + suffix + ".png"
