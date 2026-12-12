extends Node
## Oman kämpän sisätila (scripts/kamppa_interior.gd, kalusteet.gd; luku 6 Oma kämppä, #169).
## Ajo: GODOT_AIKARAJA=900 tools/testit/aja.sh scene kamppa_sisa  (kuvat ajokansioon kuva_*.png)
## Sisätila luodaan suoraan (preload) kauas muusta maailmasta (26000, 0, 0). Jokaiselle vaihtoehdolle (kiertotie,
## gasthaus, asema): tyhjä (patja, puhelin ja laatikot) ja kalustettu yleiskuva sekä iltakuva, pelikamera ovelta,
## kohtien olemassaolo ja vihjeet kalusteiden mukaan, kävelijä jokaisella kohdalla (kuva vihjeineen), toiminto oikealla
## näppäimellä (acted / exited), estoaika (enter, block_interact), kaikki kohdat saavutettavissa ovelta (leveyshaku
## kävelijän kapselilla törmäyksiä vasten) eivätkä kalusteiden sisällä, puhelin soi (kuuloke hytkyy, ääni toistuu,
## vihje) ja vieraat: Santtu nojatuolissa ja Helena sängyn tai patjan reunalla (läpimeno Asento.solids, lantion ja selän
## rako, kuvat edestä, päädyistä ja ylhäältä). Vaihdon ja kalusteiden vaihdon jälkeen ei jäänteitä. Rivit KS, viat TESTI VIKA.

const Kamppa := preload("res://scripts/kamppa_interior.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Seat := preload("res://scripts/seat.gd")
const PAIKKA := Vector3(26000, 0, 0)
const KAIKKI := {"sanky": true, "poyta": true, "jaakaappi": true, "nojatuoli": true}
const EI_MITAAN := {"sanky": false, "poyta": false, "jaakaappi": false, "nojatuoli": false}

var main
var vikoja := 0
var k: Node3D
var _acted: Array = []
var _exited := 0
var _cam: Camera3D
var _vihje: Label
var _otsikko: Label
var _nayta_vihje := true
var _out := ""


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("KS OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_" + suffix + ".png")
	return "user://kamppa_sisa_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(s * 1000.0):
		await get_tree().process_frame


func _snap(suffix: String, otsikko := "") -> void:
	_otsikko.text = otsikko if otsikko != "" else suffix
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_path(suffix))
	print("kuva ", suffix)


func _process(_d: float) -> void:
	if _vihje != null:
		_vihje.text = k.hint if k != null and _nayta_vihje else ""


func _overlay() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 60
	add_child(cl)
	_vihje = Label.new()
	_vihje.add_theme_font_size_override("font_size", 26)
	_vihje.add_theme_color_override("font_color", Color(1, 1, 0.92))
	_vihje.add_theme_constant_override("outline_size", 8)
	_vihje.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_vihje.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vihje.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_vihje.offset_left = -400
	_vihje.offset_right = 400
	_vihje.offset_top = -86
	_vihje.offset_bottom = -50
	cl.add_child(_vihje)
	_otsikko = Label.new()
	_otsikko.add_theme_font_size_override("font_size", 18)
	_otsikko.add_theme_color_override("font_color", Color(0.85, 0.95, 1.0))
	_otsikko.add_theme_constant_override("outline_size", 6)
	_otsikko.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_otsikko.position = Vector2(14, 10)
	cl.add_child(_otsikko)


# --- Kamerat -------------------------------------------------------------------------------------------------------

func _peli_kamera() -> void:
	k.walker.activate()
	_nayta_vihje = true
	await _frames(3)


## Yleiskuva huoneesta pelikameran suunnasta (edestä yläviistosta), lähempää kuin pelikamera.
func _yleis(suffix: String, otsikko := "") -> void:
	var r: Rect2 = k.walker.bounds[0]
	var c := Vector3(r.get_center().x, 0, r.get_center().y)
	_cam.fov = 50.0
	_cam.global_position = k.to_global(c + Vector3(0, 6.9, 4.6))
	_cam.look_at(k.to_global(c + Vector3(0, 0.25, -0.35)), Vector3.UP)
	_cam.current = true
	_nayta_vihje = false
	await _frames(3)
	await _snap(suffix, otsikko)


func _aabb(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree():
			continue
		var bb: AABB = mi.global_transform * mi.get_aabb()
		if first:
			out = bb
			first = false
		else:
			out = out.merge(bb)
	return out


## Lähikuva osasta: kamera etupuolelta (solmun +Z), sivulta ja ylhäältä, etäisyys osan koosta. Kamera pidetään
## huoneen sisällä (seinät eivät peitä).
func _lahi(suffix: String, n: Node3D, sivu := 0.5, ylos := 0.55, vali := 1.0, nayta_vihje := false) -> void:
	var bb := _aabb(n)
	var c := bb.get_center()
	var etu: Vector3 = n.global_transform.basis.z
	etu = Vector3(etu.x, 0, etu.z).normalized()
	var oik := etu.cross(Vector3.UP).normalized()
	var r := maxf(bb.size.length() * 0.5, 0.18)
	_cam.fov = 45.0
	var d := r / tan(deg_to_rad(_cam.fov * 0.5)) * 1.05 * vali
	var dir := (etu + oik * sivu + Vector3.UP * ylos).normalized()
	var p := k.to_local(c + dir * d)
	var g: Rect2 = (k.walker.bounds[0] as Rect2).grow(-0.08)
	p.x = clampf(p.x, g.position.x, g.end.x)
	p.z = clampf(p.z, g.position.y, g.end.y)
	_cam.global_position = k.to_global(p)
	_cam.look_at(c, Vector3.UP)
	_cam.current = true
	_nayta_vihje = nayta_vihje
	await _frames(3)
	await _snap(suffix)


# --- Tarkistukset ---------------------------------------------------------------------------------------------------

func _paina() -> void:
	await get_tree().process_frame
	Input.action_press("interact")
	await get_tree().process_frame
	Input.action_release("interact")
	await _frames(2)


func _eff(v: String, kal: Dictionary) -> Dictionary:
	var e := kal.duplicate()
	if v == "gasthaus":
		e["sanky"] = true
		e["poyta"] = true
	return e


func _kohdat(v: String, kal: Dictionary) -> void:
	var e := _eff(v, kal)
	var odotettu := ["ovi", "sanky", "puhelin"]
	if e["nojatuoli"]:
		odotettu.append("nojatuoli")
	if e["jaakaappi"]:
		odotettu.append("jaakaappi")
	if v == "asema":
		odotettu.append("laatikot")
	odotettu.sort()
	var on: Array = k.spots.keys()
	on.sort()
	var tila := "kalustettu" if kal["sanky"] else "tyhjä"
	_ok(on == odotettu, "%s %s: kohdat %s (odotettu %s)" % [v, tila, on, odotettu])
	for id: String in k.spots:
		_ok(str(k.spots[id][1]) == Kamppa.HINTS[id], "%s %s: kohdan %s vihje '%s'" % [v, tila, id, k.spots[id][1]])
	_ok(k.osat.has("sanky") == e["sanky"] and k.osat.has("patja") == not e["sanky"],
		"%s %s: %s" % [v, tila, "sänky" if k.osat.has("sanky") else "patja lattialla"])
	_ok(k.osat.has("poyta") == e["poyta"], "%s %s: pöytä %s" % [v, tila, k.osat.has("poyta")])
	_ok(k.osat.has("jaakaappi") == e["jaakaappi"], "%s %s: jääkaappi %s" % [v, tila, k.osat.has("jaakaappi")])
	_ok(k.osat.has("nojatuoli") == e["nojatuoli"], "%s %s: nojatuoli %s" % [v, tila, k.osat.has("nojatuoli")])
	_ok(k.osat.has("puhelin"), "%s %s: puhelin aina" % [v, tila])
	_ok(k.osat.has("muuttolaatikko0") and k.osat.has("juliste0"), "%s %s: muuttolaatikot ja juliste" % [v, tila])
	if k.osat.has("puhelin"):
		var ph: Node3D = k.osat["puhelin"]
		var alla: Node3D = k.osat.get("poyta", k.osat.get("puhelinteline"))
		var pinta: float = float(alla.get_meta("pinta_y")) if alla != null else -1.0
		_ok(alla != null and absf(ph.position.y - pinta) < 0.005, "%s %s: puhelin %s päällä (y %.3f, pinta %.3f)" % [v,
			tila, "pöydän" if e["poyta"] else "telineen", ph.position.y, pinta])
	# Piilotettuja jäänteitä ei ole: kalusteita on puussa täsmälleen niin monta kuin pitää
	var n_nt := k.find_children("Nojatuoli*", "Node3D", true, false).filter(func(x: Node) -> bool: return not x.is_queued_for_deletion()).size()
	var n_jk := k.find_children("Jaakaappi*", "Node3D", true, false).filter(func(x: Node) -> bool: return not x.is_queued_for_deletion()).size()
	_ok(n_nt == (1 if e["nojatuoli"] else 0) and n_jk == (1 if e["jaakaappi"] else 0),
		"%s %s: puussa nojatuoleja %d, jääkaappeja %d" % [v, tila, n_nt, n_jk])


## Kävelijä kohtaan, vihje ja toiminto oikealla näppäimellä. kuva = otetaanko pelikamerakuva.
func _kohta(v: String, id: String, kuva: bool) -> void:
	k.walker.position = k.spots[id][0]
	await get_tree().physics_frame
	await get_tree().physics_frame
	await _frames(3)
	var siirtyi: float = Vector2(k.walker.position.x - (k.spots[id][0] as Vector3).x, k.walker.position.z - (k.spots[id][0] as Vector3).z).length()
	_ok(siirtyi < 0.03, "%s: kävelijä pysyy kohdassa %s (siirtymä %.3f m)" % [v, id, siirtyi])
	_ok(k.spot == id and k.hint == str(k.spots[id][1]), "%s: kohdassa %s vihje '%s' (spot %s)" % [v, id, k.hint, k.spot])
	if kuva:
		await _snap("%s_kohta_%s" % [v, id], "%s: kävelijä kohdassa %s" % [v, id])
	var a0 := _acted.size()
	var e0 := _exited
	await _paina()
	if id == "ovi":
		_ok(_exited == e0 + 1 and _acted.size() == a0, "%s: E ovella -> exited" % v)
	else:
		_ok(_acted.size() == a0 + 1 and _exited == e0 and _acted.back() == id, "%s: E kohdassa %s -> acted(%s)" % [v, id,
			_acted.back() if _acted.size() > a0 else "-"])


## Leveyshaku ovelta kävelijän kapselilla (r 0,28) 0,1 m:n ruudukossa kävelyrajojen sisällä: jokaisen kohdan pitää olla
## saavutettavissa, eikä yksikään kohta saa olla kalusteen sisällä.
func _saavutettavat(v: String) -> void:
	var r: Rect2 = (k.walker.bounds[0] as Rect2).grow(-0.35)
	var step := 0.1
	var nx := int(floor(r.size.x / step)) + 1
	var nz := int(floor(r.size.y / step)) + 1
	var ss := k.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.7
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.collision_mask = 1
	q.exclude = [k.walker.get_rid()]
	var vapaa := PackedByteArray()
	vapaa.resize(nx * nz)
	var nvapaa := 0
	for iz in nz:
		for ix in nx:
			q.transform = Transform3D(Basis(), k.to_global(Vector3(r.position.x + ix * step, 0.9, r.position.y + iz * step)))
			var f := ss.intersect_shape(q, 1).is_empty()
			vapaa[iz * nx + ix] = 1 if f else 0
			nvapaa += 1 if f else 0
	var solu := func(p: Vector3) -> Vector2i:
		return Vector2i(clampi(int(round((p.x - r.position.x) / step)), 0, nx - 1), clampi(int(round((p.z - r.position.y) / step)), 0, nz - 1))
	var alku: Vector2i = solu.call(k.spots["ovi"][0])
	var kayty := PackedByteArray()
	kayty.resize(nx * nz)
	var jono: Array[Vector2i] = []
	if vapaa[alku.y * nx + alku.x] == 1:
		jono.append(alku)
		kayty[alku.y * nx + alku.x] = 1
	var n := 0
	while not jono.is_empty():
		var c: Vector2i = jono.pop_back()
		n += 1
		for dd: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var m := c + dd
			if m.x < 0 or m.y < 0 or m.x >= nx or m.y >= nz:
				continue
			var i := m.y * nx + m.x
			if vapaa[i] == 1 and kayty[i] == 0:
				kayty[i] = 1
				jono.append(m)
	print("KS %s: lattiaa vapaana %d / %d ruutua, ovelta saavutettavissa %d" % [v, nvapaa, nx * nz, n])
	for id: String in k.spots:
		var sp: Vector3 = k.spots[id][0]
		q.transform = Transform3D(Basis(), k.to_global(Vector3(sp.x, 0.9, sp.z)))
		var osumat := ss.intersect_shape(q, 4)
		var nimet := osumat.map(func(o: Dictionary) -> String: return str((o["collider"] as Node).get_parent().name))
		_ok(osumat.is_empty(), "%s: kohta %s ei kalusteen sisällä %s" % [v, id, nimet])
		var s: Vector2i = solu.call(sp)
		var lahin := false
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var m := s + Vector2i(dx, dz)
				if m.x >= 0 and m.y >= 0 and m.x < nx and m.y < nz and kayty[m.y * nx + m.x] == 1:
					lahin = true
		_ok(lahin, "%s: kohta %s saavutettavissa ovelta" % [v, id])
		_ok(r.has_point(Vector2(sp.x, sp.z)), "%s: kohta %s kävelyrajojen sisällä" % [v, id])


func _laske(n: Node) -> int:
	var c := 1
	for ch in n.get_children():
		c += _laske(ch)
	return c


# --- Vieraat --------------------------------------------------------------------------------------------------------

func _odota_istuu(ch: Node3D) -> bool:
	var t := 0
	while not bool(ch.get_meta("istuu_valmis", false)) and t < 180:
		await get_tree().process_frame
		t += 1
	await _frames(4)
	return bool(ch.get_meta("istuu_valmis", false))


## Vieras istumaan: odottaa tarkennetun asennon, mittaa lantion (ja nojatuolissa selän) raon ja läpimenot ja ottaa kuvat.
func _vieras(v: String, look: Dictionary, where: String, nimi: String, kuvaus: String) -> Node3D:
	var ch: Node3D = k.seat_guest(look, where)
	var valmis: bool = await _odota_istuu(ch)
	var paikka := str(ch.get_meta("kamppa_paikka", ""))
	_ok(valmis and is_instance_valid(ch), "%s: %s %s, asento valmis" % [v, nimi, kuvaus])
	k.walker.visible = false
	var keski: Vector3
	var etu: Vector3
	if paikka == "ikkuna":
		etu = -ch.global_transform.basis.z
		keski = ch.global_position + Vector3(0, 0.9, 0)
		var lapi := Asento.solids(ch, k)
		_ok(lapi == 0, "%s: %s ikkunan luona ei läpimenoja (%d)" % [v, nimi, lapi])
	else:
		var node: Node3D = k.osat["nojatuoli"] if paikka == "nojatuoli" else k.osat.get("sanky", k.osat.get("patja"))
		var d := Seat.of(node)
		var seat_l: Vector3 = k.to_local(node.to_global(d["seat"]))
		etu = node.global_transform.basis * (d["front"] as Vector3)
		etu = Vector3(etu.x, 0, etu.z).normalized()
		var bad := Asento.seat_report(ch, k, seat_l.y, 0.0, k.global_transform.basis.inverse() * etu)
		if paikka == "nojatuoli":
			var bp: Vector3 = k.to_local(node.to_global(d["back"]["p"]))
			var bn: Vector3 = k.global_transform.basis.inverse() * (node.global_transform.basis * (d["back"]["n"] as Vector3))
			bad += Asento.back_report(ch, k, bp, bn)
		_ok(bad == 0, "%s: %s %s, istuma-asento mitoissa (%d poikkeamaa)" % [v, nimi, kuvaus, bad])
		var luut := []
		var bd: Dictionary = d.get("back", {})
		for b: String in ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "thigh_l", "calf_l", "foot_l"]:
			var q: Vector3 = node.to_local(ch.to_global(ch.bone_position(b)))
			var nd := ""
			if not bd.is_empty():
				nd = ", nojaan %.2f" % (q - (bd["p"] as Vector3)).dot(bd["n"])
			luut.append("%s (z %.2f, y %.2f%s)" % [b, q.z, q.y, nd])
		print("KS %s: %s %s, luut kalusteen kehyksessä (etu +Z): %s" % [v, nimi, kuvaus, ", ".join(luut)])
		var lapi := Asento.solids(ch, k)
		_ok(lapi == 0, "%s: %s %s ei mene kalusteen sisään (%d läpimenoa)" % [v, nimi, kuvaus, lapi])
		keski = node.to_global(d["seat"]) + Vector3(0, 0.35, 0) + etu * 0.12
	var kaluste := "ikkuna" if paikka == "ikkuna" else str((k.osat["nojatuoli"] if paikka == "nojatuoli" else k.osat.get("sanky", k.osat.get("patja"))).name).to_lower()
	var prefix := "kuva_vieras_%s_%s" % [v, kaluste]
	var seinat := get_tree().get_nodes_in_group(Kamppa.SEINA_RYHMA)  # seinät piiloon, ettei taka- ja päätykuva näe seinää
	for sn: Node3D in seinat:
		sn.visible = false
	_cam.fov = 45.0
	_cam.current = true
	_nayta_vihje = false
	_otsikko.text = ""
	await Asento.views(_cam, _out, prefix, keski, 1.7, etu, false)
	for sn: Node3D in seinat:
		sn.visible = true
	k.walker.visible = true
	return ch


# --- Testi ----------------------------------------------------------------------------------------------------------

func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	main.state = "cutscene"
	main.player.controls_enabled = false
	main.clock_min = 12.0 * 60.0
	main._day_rhythm()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			_out = a.substr(7).get_base_dir()
	_overlay()
	_cam = Camera3D.new()
	_cam.name = "TestiKamera"
	main.add_child(_cam)

	k = Kamppa.new()
	k.name = "KamppaTesti"
	k.position = PAIKKA
	main.add_child(k)
	k.exited.connect(func() -> void: _exited += 1)
	k.acted.connect(func(kind: String) -> void: _acted.append(kind))
	k.ensure_built()
	_ok(k.variant == "kiertotie" and k.walker != null and k.spots.has("ovi"), "oletus: kiertotie, kävelijä ja kohdat")

	# Osat valittavissa kehitysajoon: aja.sh scene kamppa_sisa --osa=vieraat (oletus kaikki)
	var osat: Array = ["variantit", "jaanteet", "lahi", "soitto", "vieraat"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--osa="):
			osat = Array(a.substr(6).split(","))
	if "variantit" in osat:
		for v: String in ["kiertotie", "gasthaus", "asema"]:
			await _variantti(v)
	if "jaanteet" in osat:
		await _jaanteet()
	if "lahi" in osat:
		await _lahikuvat()
	if "soitto" in osat:
		await _soitto()
	if "vieraat" in osat:
		await _vieraat()
	_otsikko.text = ""
	print("KS valmis, vikoja %d" % vikoja)


func _variantti(v: String) -> void:
	main.clock_min = 12.0 * 60.0
	main._day_rhythm()
	k.set_variant(v)
	k.set_kalusteet(EI_MITAAN)
	await _frames(6)
	# Sisääntulo: sama painallus, jolla ovesta tultiin, ei vie heti takaisin ulos (enter estää hetken)
	var e0 := _exited
	Input.action_press("interact")
	k.enter("ovi")
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release("interact")
	await get_tree().process_frame
	Input.action_press("interact")  # toinen painallus heti perään (alle 0,3 s) ei myöskään vie ulos
	await get_tree().process_frame
	Input.action_release("interact")
	await get_tree().process_frame
	_ok(_exited == e0, "%s: sisääntulon painallus ei vie heti ulos" % v)
	_ok(k.variant == v and k.get_node("Huone").get_meta("variantti") == v, "%s: vaihtoehto rakennettu" % v)
	_kohdat(v, EI_MITAAN)
	await _yleis(v + "_tyhja", "%s: tyhjä (patja, puhelin, laatikot)" % v)
	await _peli_kamera()
	await _wait(0.35)
	await _snap(v + "_peli", "%s: pelikamera ovella" % v)
	for id: String in k.spots:
		await _kohta(v, id, false)

	k.set_kalusteet(KAIKKI)
	await _frames(4)
	_kohdat(v, KAIKKI)
	await _yleis(v + "_kalustettu", "%s: kalustettu" % v)
	_saavutettavat(v)
	await _peli_kamera()
	for id: String in k.spots:
		await _kohta(v, id, true)
	# Estoaika: block_interact estää painalluksen, sen jälkeen toimii
	k.walker.position = k.spots["sanky"][0]
	await _frames(3)
	k.block_interact(0.4)
	var a0 := _acted.size()
	await _paina()
	_ok(_acted.size() == a0, "%s: block_interact estää" % v)
	await _wait(0.45)
	await _paina()
	_ok(_acted.size() == a0 + 1, "%s: eston jälkeen toimii" % v)
	# Aamu: enter("sanky") sängyn viereen
	k.leave()
	_ok(not k.active and k.hint == "", "%s: leave" % v)
	k.enter("sanky")
	await _frames(3)
	var sp: Vector3 = k.spots["sanky"][0]
	_ok(Vector2(k.walker.position.x - sp.x, k.walker.position.z - sp.z).length() < 0.05 and k.spot == "sanky",
		"%s: enter(sanky) herättää sängyn viereen" % v)
	# Ilta: katto- ja lisävalo
	main.clock_min = 22.5 * 60.0
	main._day_rhythm()
	await _frames(4)
	await _yleis(v + "_ilta", "%s: ilta, lamput" % v)
	main.clock_min = 12.0 * 60.0
	main._day_rhythm()


func _jaanteet() -> void:
	k.clear_guests()
	k.set_variant("kiertotie")
	k.set_kalusteet(KAIKKI)
	await _frames(4)
	var n1 := _laske(k)
	var c1 := k.get_child_count()
	k.set_variant("asema")
	k.set_kalusteet(EI_MITAAN)
	await _frames(2)
	k.set_kalusteet({"nojatuoli": true})
	k.set_variant("gasthaus")
	k.set_kalusteet(KAIKKI)
	await _frames(2)
	k.set_variant("kiertotie")
	await _frames(4)
	var n2 := _laske(k)
	_ok(n1 == n2 and k.get_child_count() == c1 and c1 == 4, "vaihdot: ei jäänteitä (solmuja %d -> %d, lapsia %d)" % [n1, n2, k.get_child_count()])
	var vaarat := k.find_children("*", "Node3D", true, false).filter(func(x: Node) -> bool:
		return x.has_meta("variantti") and x.get_meta("variantti") != "kiertotie")
	_ok(vaarat.is_empty(), "vaihdot: vanhan vaihtoehdon solmuja ei puussa (%d)" % vaarat.size())
	# Kalusteet pois ja takaisin: sama määrä solmuja
	k.set_kalusteet(EI_MITAAN)
	await _frames(2)
	k.set_kalusteet(KAIKKI)
	await _frames(4)
	_ok(_laske(k) == n1, "kalusteet pois ja takaisin: ei jäänteitä (%d)" % _laske(k))


func _lahikuvat() -> void:
	k.clear_guests()
	k.set_variant("kiertotie")
	k.set_kalusteet(KAIKKI)
	k.enter("ovi")
	k.walker.visible = false
	await _frames(6)
	await _lahi("lahi_nojatuoli", k.osat["nojatuoli"], 0.6, 0.45, 1.1)
	await _lahi("lahi_sanky", k.osat["sanky"], 0.3, 0.6, 0.9)
	await _lahi("lahi_poyta", k.osat["poyta"], -0.4, 0.7, 1.15)
	await _lahi("lahi_tuoli", k.osat["tuoli0"], 0.6, 0.4, 1.2)
	await _lahi("lahi_jaakaappi", k.osat["jaakaappi"], -0.5, 0.25, 0.9)
	await _lahi("lahi_puhelin", k.osat["puhelin"], 0.3, 0.8, 1.6)
	await _lahi("lahi_keittio", k.osat["keittio"], 0.15, 0.3, 0.75)
	await _lahi("lahi_muuttolaatikot", k.osat["muuttolaatikko0"], 0.4, 0.5, 1.6)
	await _lahi("lahi_julisteet", k.osat["juliste0"], -0.6, 0.1, 1.8)
	k.set_kalusteet(EI_MITAAN)
	await _frames(4)
	await _lahi("lahi_patja", k.osat["patja"], 0.3, 0.7, 0.9)
	await _lahi("lahi_puhelinpoyta", k.osat["puhelinteline"], 0.4, 0.5, 1.6)
	k.set_variant("gasthaus")
	k.set_kalusteet(KAIKKI)
	await _frames(6)
	await _lahi("lahi_gasthaus_pesuallas", k.osat["pesuallas"], 0.4, 0.25, 0.95)
	await _lahi("lahi_gasthaus_sanky", k.osat["sanky"], 0.4, 0.6, 0.9)
	await _lahi("lahi_gasthaus_poyta", k.osat["poyta"], 0.3, 0.5, 1.4)
	await _lahi("lahi_gasthaus_naulakko", k.osat["naulakko"], 0.4, 0.15, 1.2)
	k.set_variant("asema")
	k.set_kalusteet(EI_MITAAN)
	await _frames(6)
	await _lahi("lahi_asema_katko", k.osat["laatikot"], 0.2, 0.45, 0.8)
	await _lahi("lahi_asema_patja", k.osat["patja"], 0.3, 0.6, 0.9)
	await _lahi("lahi_asema_jakkara", k.osat["puhelinteline"], 0.5, 0.5, 1.5)
	k.walker.visible = true


func _soitto() -> void:
	k.set_variant("kiertotie")
	k.set_kalusteet(KAIKKI)
	k.enter("ovi")
	await _frames(4)
	k.walker.position = k.spots["puhelin"][0]
	await _frames(4)
	var ph: Node3D = k.osat["puhelin"]
	var hs: Node3D = ph.get_meta("kuuloke")
	var lepo: Transform3D = hs.transform
	var pl: AudioStreamPlayer3D = ph.get_node("Soittoaani")
	_ok(k.hint == Kamppa.HINTS["puhelin"], "puhelin: vihje ennen soittoa '%s'" % k.hint)
	k.phone_ring(true)
	await _frames(2)
	_ok(k.is_ringing() and k.hint == Kamppa.HINT_SOI and str(k.spots["puhelin"][1]) == Kamppa.HINT_SOI,
		"puhelin soi: vihje '%s'" % k.hint)
	var maxd := 0.0
	var maxr := 0.0
	var soi := false
	for i in 30:
		await get_tree().process_frame
		maxd = maxf(maxd, hs.transform.origin.distance_to(lepo.origin))
		maxr = maxf(maxr, hs.transform.basis.get_euler().length())
		soi = soi or pl.playing
	_ok(maxd > 0.003 and maxr > 0.02, "puhelin soi: kuuloke hytkyy (%.4f m, %.3f rad)" % [maxd, maxr])
	_ok(soi, "puhelin soi: soittoääni soi")
	# Kuva hetkestä, jolloin kuuloke on koholla
	for i in 60:
		if hs.transform.origin.y - lepo.origin.y > 0.0055:
			break
		await get_tree().process_frame
	await _lahi("puhelin_soi", ph, 0.35, 0.55, 1.5, true)
	await _peli_kamera()
	await _snap("puhelin_soi_peli", "puhelin soi: pelikamera, vihje")
	# Soitto toistuu jaksoittain
	var kierros: int = k._ring_cycle
	await _wait(Kamppa.RING_CYCLE + 0.3)
	_ok(k._ring_cycle > kierros, "puhelin soi: soitto toistuu (jakso %d -> %d)" % [kierros, k._ring_cycle])
	var a0 := _acted.size()
	await _paina()
	_ok(_acted.size() == a0 + 1 and _acted.back() == "puhelin", "puhelin soi: E vastaa (acted puhelin)")
	k.phone_ring(false)
	await _frames(3)
	_ok(not k.is_ringing() and k.hint == Kamppa.HINTS["puhelin"], "puhelin hiljaa: vihje '%s'" % k.hint)
	_ok(hs.transform.origin.distance_to(lepo.origin) < 0.0005 and not pl.playing, "puhelin hiljaa: kuuloke haarukassa, ääni pois")
	# Soitto kalusteiden vaihdon yli: vihje säilyy, kun puhelin siirtyy pöydältä telineelle
	k.phone_ring(true)
	k.set_kalusteet({"poyta": false})
	await _frames(3)
	_ok(str(k.spots["puhelin"][1]) == Kamppa.HINT_SOI and k.osat.has("puhelinteline"), "puhelin soi telineellä kalusteiden vaihdon jälkeen")
	k.phone_ring(false)
	k.set_kalusteet({"poyta": true})
	await _frames(3)


func _vieraat() -> void:
	var santtu: Dictionary = load("res://scripts/mokki.gd").SANTTU_LOOK
	var helena: Dictionary = load("res://scripts/cutscene.gd").HELENA
	for v: String in ["kiertotie", "gasthaus", "asema"]:
		k.clear_guests()
		k.set_variant(v)
		k.set_kalusteet(KAIKKI)
		k.enter("ovi")
		await _frames(6)
		var s := await _vieras(v, santtu, "nojatuoli", "Santtu", "nojatuolissa")
		var h := await _vieras(v, helena, "sanky", "Helena", "sängyn reunalla")
		_ok(k.guest_at("nojatuoli") == s and k.guest_at("sanky") == h, "%s: vieraat paikoillaan" % v)
		k.walker.position = k.spots["ovi"][0]
		await _yleis("vieraat_%s" % v, "%s: Santtu nojatuolissa, Helena sängyllä" % v)
		await _lahi("vieras_nojatuoli_%s" % v, k.osat["nojatuoli"], 0.5, 0.35, 1.6)
		k.walker.visible = false
		await _lahi("vieras_nojatuoli_sivu_%s" % v, k.osat["nojatuoli"], 6.0, 0.6, 1.3)
		k.walker.visible = true
		await _lahi("vieras_sanky_%s" % v, k.osat["sanky"], 0.35, 0.35, 1.0)
	# Kiertotie: Helena patjan reunalla, Santtu ikkunan luona, nojatuolin vieras siirtyy, kun tuoli viedään
	k.clear_guests()
	k.set_variant("kiertotie")
	k.set_kalusteet(EI_MITAAN)
	await _frames(4)
	var h2 := await _vieras("kiertotie", helena, "sanky", "Helena", "patjan reunalla")
	await _lahi("vieras_patja_kiertotie", k.osat["patja"], 0.35, 0.4, 1.0)
	var s2 := await _vieras("kiertotie", santtu, "ikkuna", "Santtu", "ikkunan luona")
	_ok(s2.get_meta("kamppa_paikka") == "ikkuna" and s2.get_node("VierasRunko") != null, "ikkunavieras seisoo ikkunan luona")
	await _yleis("vieras_ikkuna_kiertotie", "kiertotie: Helena patjalla, Santtu ikkunan luona")
	k.clear_guests()
	await _frames(2)
	var s3: Node3D = k.seat_guest(santtu, "nojatuoli")
	_ok(s3.get_meta("kamppa_paikka") == "sanky", "nojatuolia ei ole: vieras istuu sängyn reunalle (%s)" % s3.get_meta("kamppa_paikka"))
	await _odota_istuu(s3)
	var s3b: Node3D = k.seat_guest(helena, "nojatuoli")
	_ok(s3b.get_meta("kamppa_paikka") == "ikkuna" and k.guest_at("sanky") == s3,
		"nojatuolia ei ole ja sängyllä istutaan: toinen vieras ikkunan luo (%s)" % s3b.get_meta("kamppa_paikka"))
	k.clear_guests()
	k.set_kalusteet(KAIKKI)
	await _frames(3)
	var s4: Node3D = k.seat_guest(santtu, "nojatuoli")
	await _odota_istuu(s4)
	k.set_kalusteet({"nojatuoli": false})
	await _frames(2)
	_ok(is_instance_valid(s4) and k.guest_at("sanky") == s4 and s4.get_meta("kamppa_paikka") == "sanky",
		"nojatuoli viedään: vieras siirtyy sängylle")
	var valmis: bool = await _odota_istuu(s4)
	_ok(valmis, "siirretty vieras istuu")
	k.walker.visible = false
	var lapi := Asento.solids(s4, k)
	_ok(lapi == 0, "siirretty vieras ei mene sängyn sisään (%d)" % lapi)
	k.walker.visible = true
	k.clear_guests()
	await _frames(2)
	var vr: Node = k.get_node("Vieraat")
	_ok(vr.get_children().filter(func(x: Node) -> bool: return not x.is_queued_for_deletion()).is_empty() and k.guest_at("sanky") == null,
		"clear_guests: vieraat pois")
	_ok(is_instance_valid(h2) == false or h2.is_queued_for_deletion() or h2.get_parent() == null, "clear_guests: vanha vieras vapautettu")
