extends Node3D
## Pullot ja tölkit pelin paikoissa (docs/juomat.md): huoneet ja välikohtausten lavasteet rakennetaan yksinään ja kuvataan
## pullojen kohdalta. Tarkistaa, että paikassa on juomia (meta "juoma") ja että pystyssä olevat seisovat alustalla.
## Ajo: tools/testit/aja.sh tscn tools/testit/juomat_paikat.tscn [kansio] [--vain=alko,oluet]

const Juomat := preload("res://scripts/juomat.gd")
const B := preload("res://scripts/build.gd")

const Pose := preload("res://scripts/pose.gd")
const Lasit := preload("res://scripts/juomalasit.gd")
const Asento := preload("res://tools/testit/asento.gd")
var _cam: Camera3D
var _viat := 0
var _out := "user://juomat_paikat"


func _ready() -> void:
	var vain: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.trim_prefix("--vain=").split(",")
		elif not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.3, 0.33, 0.36)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9, 0.92, 1.0)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var paikat := _paikat()
	for nimi: String in paikat:
		if vain.is_empty() or vain.has(nimi):
			var juuri := Node3D.new()
			add_child(juuri)
			await (paikat[nimi] as Callable).call(juuri)
			juuri.queue_free()
			await get_tree().process_frame
	print("JUOMAPAIKAT %s: %d vikaa" % ["OK" if _viat == 0 else "VIKA", _viat])
	get_tree().quit(0 if _viat == 0 else 1)


func _paikat() -> Dictionary:
	return {
		"alko": _alko, "oluet": _oluet, "domino": _baari.bind("domino"), "marilyn": _baari.bind("marilyn"), "kympin_paikka": _baari.bind("kympin_paikka"), "asemanbaari": _baari.bind("asemanbaari"),
		"siitari": _siitari, "hotelli": _hotelli, "taneli": _taneli, "asema": _asema, "kahvio": _kahvio, "bandikamppa": _bandikamppa,
		"korpi": _korpi, "makasiini": _makasiini, "autotalli": _autotalli, "arto": _arto, "viinibileet": _viinibileet, "alku": _alku, "kassi": _kassi,
		"kuohari": _kuohari, "kotilasit": _kotilasit, "viinikadet": _viinikadet, "kauppa_auto": _kauppa_auto, "kamppa": _kamppa, "otteet": _otteet}


func _huone(juuri: Node3D, polku: String, arvot := {}) -> Node3D:
	var n: Node3D = load(polku).new()
	for k: String in arvot:
		n.set(k, arvot[k])
	juuri.add_child(n)
	if n.has_method("ensure_built"):  # huone rakennetaan vasta sisään tultaessa
		n.call("ensure_built")
	return n


func _aurinko(juuri: Node3D) -> void:
	var au := DirectionalLight3D.new()
	au.rotation_degrees = Vector3(-45, -30, 0)
	au.shadow_enabled = true
	juuri.add_child(au)
	B.mesh(juuri, B.boxm(Vector3(60, 0.1, 60)), Vector3(0, -0.05, 0), Color(0.42, 0.42, 0.3))


## Kuva paikasta: kamera p katsoo pisteeseen k (maailmassa). n = kohde, jonka juomat lasketaan.
func _kuva(nimi: String, n: Node, p: Vector3, k: Vector3, fov := 45.0, vahintaan := 1) -> void:
	if _cam == null:
		_cam = Camera3D.new()
		_cam.near = 0.03
		add_child(_cam)
	_cam.fov = fov
	_cam.position = p
	_cam.look_at(k)
	for i in 6:
		_cam.current = true
		await get_tree().process_frame
	_cam.current = true
	await _talleta(nimi)
	_laske(nimi, n, vahintaan)


func _talleta(nimi: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, nimi])


func _laske(nimi: String, n: Node, vahintaan: int) -> void:
	var yht := 0
	for q: Node in n.find_children("*", "Node3D", true, false):
		if not q.has_meta("juoma"):
			continue
		var mm := q.get_child(0) as MultiMeshInstance3D
		yht += mm.multimesh.instance_count if mm != null else 1
	print("PAIKKA %s: %d juomaa" % [nimi, yht])
	if yht < vahintaan:
		_viat += 1
		print("TESTI VIKA %s: juomia %d, pitäisi olla vähintään %d" % [nimi, yht, vahintaan])


func _alko(j: Node3D) -> void:
	var s := _huone(j, "res://scripts/shop_interior.gd", {"vaala": true})
	await _kuva("alko", s, Vector3(-8.6, 1.6, -1.6), Vector3(-11.4, 1.1, -2.0), 55.0, 100)
	await _kuva("alko_lahi", s, Vector3(-10.0, 1.55, -1.6), Vector3(-11.2, 1.35, -2.3), 45.0)


func _oluet(j: Node3D) -> void:
	var s := _huone(j, "res://scripts/shop_interior.gd")
	await _kuva("oluet", s, Vector3(-5.6, 1.6, -4.6), Vector3(-6.0, 1.2, -8.4), 65.0, 300)
	await _kuva("oluet_lahi", s, Vector3(-6.6, 1.55, -6.5), Vector3(-7.2, 1.15, -8.0), 45.0)


func _baari(j: Node3D, kind: String) -> void:
	var s := _huone(j, "res://scripts/kajaani_baari_interior.gd", {"kind": kind})
	await _kuva(kind, s, Vector3(0.6, 1.75, -1.6), Vector3(0.0, 1.6, -4.4), 55.0, 60)
	await _kuva(kind + "_lahi", s, Vector3(-1.2, 1.75, -3.1), Vector3(-1.6, 1.68, -4.4), 45.0)
	await _tuoppi(kind, s)


func _siitari(j: Node3D) -> void:
	var s := _huone(j, "res://scripts/siitari_interior.gd")
	await _kuva("siitari", s, Vector3(-2.6, 1.75, -2.4), Vector3(-3.4, 1.75, -5.3), 60.0, 80)
	await _tuoppi("siitari", s)


func _hotelli(j: Node3D) -> void:
	var s := _huone(j, "res://scripts/siitari_interior.gd")
	await _kuva("hotelli", s, Vector3(-4.8, 2.2, -27.0), Vector3(-4.8, 0.0, -31.0), 75.0, 9)
	for q: Node in s.find_children("*", "MultiMeshInstance3D", true, false):  # lattian tyhjät läheltä
		var c := (q as MultiMeshInstance3D).multimesh.get_instance_transform(0).origin
		if q.get_parent().has_meta("juoma") and c.z < -20.0:
			await _kuva("hotelli_lahi", s, c + Vector3(0.5, 0.9, 0.9), c, 45.0, 9)
			break


func _taneli(j: Node3D) -> void:
	var s := _huone(j, "res://scripts/taneli_interior.gd")
	await _kuva("taneli", s, Vector3(0.9, 1.75, -1.4), Vector3(0.0, 1.8, -5.3), 75.0, 80)
	await _tuoppi("taneli", s)


func _asema(j: Node3D) -> void:
	var s := _huone(j, "res://scripts/station_interior.gd")
	await _kuva("asema", s, Vector3(-0.9, 0.9, 2.3), Vector3(-1.05, 0.1, 1.1), 45.0, 3)
	await _kuva("asema_kaatunut", s, Vector3(4.2, 0.9, -0.9), Vector3(4.6, 0.0, -1.8), 45.0)


func _kahvio(j: Node3D) -> void:
	var s := _huone(j, "res://scripts/urheilutalo_interior.gd")
	await _kuva("kahvio", s, Vector3(9.7, 1.6, -3.6), Vector3(11.8, 1.25, -4.0), 55.0, 20)


func _bandikamppa(j: Node3D) -> void:
	var s := _huone(j, "res://scripts/bandikamppa_interior.gd")
	await _kuva("bandikamppa", s, Vector3(-2.0, 0.9, 2.5), Vector3(-2.3, 0.45, 1.5), 40.0, 3)


func _korpi(j: Node3D) -> void:
	_aurinko(j)
	var s := _huone(j, "res://scripts/korpikeittaja.gd")
	await _kuva("korpi", s, Vector3(2.3, 0.9, 1.9), Vector3(1.8, 0.15, 0.6), 45.0, 5)


func _makasiini(j: Node3D) -> void:
	_aurinko(j)
	load("res://scripts/makasiini.gd").build(j)
	await _kuva("makasiini", j, Vector3(-9.6, 1.4, 4.4), Vector3(-7.3, 0.3, 2.6), 45.0, 0)
	if j.find_children("*", "Label3D", true, false).filter(func(l: Label3D) -> bool: return l.text == "KONTIO").size() < 8:
		_viat += 1
		print("TESTI VIKA makasiini: koreja alle neljä")


func _valikohtaus(j: Node3D) -> Node3D:
	var cs: Node3D = load("res://scripts/cutscene.gd").new()
	j.add_child(cs)
	if cs.get("_props") == null:
		var p := Node3D.new()
		cs.add_child(p)
		cs.set("_props", p)
	return cs


func _autotalli(j: Node3D) -> void:
	_aurinko(j)
	var cs := _valikohtaus(j)
	cs.call("_build_garage", false)
	var g: Node3D = (cs.get("_props") as Node3D).get_child(0)
	await _kuva("autotalli", cs, g.to_global(Vector3(-1.9, 1.5, -1.9)), g.to_global(Vector3(-2.65, 0.95, -3.3)), 45.0, 6)
	var hero: Node3D = null
	for n: Node in g.get_children():
		if n.has_method("has_grip"):
			hero = n
	if hero != null:
		for i in 30:
			await get_tree().process_frame
		var hp := hero.global_position
		await _polvillaan("autotalli_sankari", cs, g, hero)
		hero.anim.speed_scale = 0.0  # käsi pysyy paikallaan lähikuvien ajan
		hero.anim.seek(2.2, true)
		for i in 3:
			await get_tree().process_frame
		var kasi: Vector3 = (hero.skeleton.get_node("Ote_l").get_child(0) as Node3D).global_position + Vector3(0, 0.05, 0)
		for k in 6:  # joka puolelta läheltä: jokin suunta on vapaa
			await _kuva("autotalli_kasi%d" % k, cs, kasi + Vector3(0.26, 0.1, 0).rotated(Vector3.UP, k * PI / 3.0), kasi, 55.0)


## Polvistuva hahmo auton edessä (Fixing_Kneeling): kuva polvillaan ja läpimenot (auton keula, lattia) koko liikkeen ajalta.
func _polvillaan(nimi: String, cs: Node, g: Node3D, ch: Node3D) -> void:
	var nopeus: float = ch.anim.speed_scale
	ch.anim.speed_scale = 0.0
	for t: float in [0.0, 0.8, 1.6, 2.2, 3.0, 4.0]:
		ch.anim.seek(t, true)
		for i in 3:
			await get_tree().process_frame
		var n: int = Asento.solids(ch, g, 2.5)
		print("POLVILLA %s t=%.1f läpimenoja %d" % [nimi, t, n])
		_viat += n
		if is_equal_approx(t, 2.2):
			var p := ch.global_position
			await _kuva(nimi, cs, p + Vector3(2.0, 0.9, 1.6), p + Vector3(0, 0.6, -0.4), 48.0)
			await _kuva(nimi + "_sivu", cs, p + Vector3(-2.4, 0.7, -0.5), p + Vector3(0, 0.6, -0.5), 48.0)
	ch.anim.speed_scale = nopeus


## Takauma "Arto halasi karburaattoria": sama polvistuminen viinibileiden tallissa.
func _arto(j: Node3D) -> void:
	_aurinko(j)
	var cs := _valikohtaus(j)
	cs.call("_build_garage", true)
	cs.call("_wine_pose", 2)
	await _polvillaan("autotalli_arto", cs, (cs.get("_props") as Node3D).get_child(0), cs.get("_party").arto)


func _viinibileet(j: Node3D) -> void:
	_aurinko(j)
	var cs := _valikohtaus(j)
	var g := Node3D.new()
	j.add_child(g)
	cs.call("_build_wine_party", g)
	await _kuva("viinibileet", g, Vector3(-1.2, 1.3, 0.2), Vector3(-1.5, 0.0, -1.55), 45.0, 6)


## Viinilasit käsissä: jokainen juhlija edestä ja lasin käsi läheltä.
func _viinikadet(j: Node3D) -> void:
	_aurinko(j)
	var cs := _valikohtaus(j)
	var g := Node3D.new()
	j.add_child(g)
	cs.call("_build_wine_party", g)
	var juhlijat: Dictionary = cs.get("_party")
	for nimi: String in juhlijat:
		var ch: Node3D = juhlijat[nimi]
		for i in 20:
			await get_tree().process_frame
		var lasi: Node3D = null
		for q: Node in ch.find_children("*", "Node3D", true, false):
			if q.has_meta("lasi"):
				lasi = q
		if lasi == null:
			print("PAIKKA viini_%s: ei lasia VIKA" % nimi)
			_viat += 1
			continue
		var c := lasi.to_global(Vector3(0, 0.10, 0))
		var eteen := -ch.global_basis.z.normalized()
		await _kuva("viini_%s" % nimi, g, c + eteen * 0.60 + Vector3(0, 0.12, 0), c, 38.0, 0)
		var pahin := 9.0
		for i in 12:
			for k in 6:
				await get_tree().process_frame
			for q: Vector3 in Pose.limb_points(ch, lasi, ["pelvis", "spine_01", "spine_02", "spine_03", "thigh_r", "thigh_l"], 1, null, null, true):
				if q.y > 0.0 and q.y < 0.19:
					pahin = minf(pahin, Vector2(q.x, q.z).length() - Lasit._ulko_r(Lasit.U_VIINI, q.y))
		print("PAIKKA viini_%s: lasista vartaloon %.0f mm%s" % [nimi, pahin * 1000.0, " VIKA" if pahin < 0.0 else ""])
		_viat += 1 if pahin < 0.0 else 0
		print("PAIKKA viini_%s: kallistus %.0f astetta" % [nimi, rad_to_deg(lasi.global_basis.y.normalized().angle_to(Vector3.UP))])


func _alku(j: Node3D) -> void:
	var cs := _valikohtaus(j)
	var a: RefCounted = load("res://scripts/alkukohtaus.gd").new()
	a.set("cs", cs)
	a.call("_build_room")
	var r: Node3D = a.get("_room")
	await _kuva("alku", r, r.to_global(Vector3(0.75, 1.15, -0.75)), r.to_global(Vector3(0.52, 0.78, -1.4)), 45.0, 3)


func _kassi(j: Node3D) -> void:
	_aurinko(j)
	var k: Node3D = load("res://scripts/looks.gd").beer_bag()
	k.position = Vector3(0, 0.6, 0)
	j.add_child(k)
	await _kuva("kassi", j, Vector3(0.55, 1.05, 0.55), Vector3(0, 0.4, 0), 40.0, 6)


func _kuohari(j: Node3D) -> void:
	_aurinko(j)
	var k: Node3D = load("res://scripts/kabinetti.gd").new()
	j.add_child(k)
	k.call("_kuohari", Vector3.ZERO)
	await _kuva("kuohari", k, Vector3(0.25, 0.35, 0.75), Vector3(0.02, 0.17, 0), 35.0, 1)
	await _kuva("kuohari_lasit", k, Vector3(0.05, 0.28, 0.62), Vector3(0.0, 0.09, 0.08), 30.0, 1)


## Kotien ja linnan lasit: kylpyhuoneen hammasmuki ja maljatarjotin.
func _kotilasit(j: Node3D) -> void:
	_aurinko(j)
	const Kalusteet := preload("res://scripts/kalusteet.gd")
	var a: Node3D = Kalusteet.pesuallas()
	j.add_child(a)
	await _kuva("hammasmuki", a, Vector3(0.05, 1.42, 0.75), Vector3(-0.05, 1.2, 0.05), 30.0, 0)
	a.visible = false
	var n: Node3D = load("res://scripts/karolineburg_game.gd").new().call("_item", "maljat")
	n.position = Vector3(0, 0.02, 0)
	j.add_child(n)
	await _kuva("maljat", n, Vector3(0.1, 0.36, 0.72), Vector3(0, 0.09, 0), 30.0, 0)


## Lähin pöytätuoppi: seisoo pöydällä (pohjan alla pinta).
func _tuoppi(nimi: String, s: Node3D) -> void:
	var t: Node3D = null
	for q: Node in s.find_children("*", "Node3D", true, false):
		if q.has_meta("lasi"):
			t = q
			break
	if t == null:
		_viat += 1
		print("TESTI VIKA %s: ei tuoppia" % nimi)
		return
	var c := t.global_position
	await _kuva(nimi + "_tuoppi", s, c + Vector3(0.35, 0.3, 0.55), c + Vector3(0, 0.06, 0), 35.0, 0)


func _kauppa_auto(j: Node3D) -> void:
	_aurinko(j)
	var k: Node3D = load("res://scripts/kauppa_auto.gd").new()
	j.add_child(k)
	await get_tree().process_frame
	var a: Node3D = k.get("_aukko")
	if a == null:
		_viat += 1
		print("TESTI VIKA kauppa_auto: ei luukkua")
		return
	k.set_process(false)
	k.visible = true
	a.visible = true
	(k.get("_hatch") as Node3D).visible = false
	var x := a.global_basis.x
	await _kuva("kauppa_auto", k, a.global_position + x * 1.5 + Vector3(0, 0.1, 0.1), a.global_position, 55.0, 6)
	await _kuva("kauppa_auto_lahi", k, a.global_position + x * 0.6 + Vector3(0, 0.05, 0.2), a.global_position + Vector3(0, -0.1, 0), 45.0, 6)


func _kamppa(j: Node3D) -> void:
	var s := _huone(j, "res://scripts/kamppa_interior.gd")
	var t: Array = s.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.has_meta("juoma"))
	print("KAMPPA %d juomaa" % t.size())
	if t.is_empty():
		return
	for i in t.size():
		var c: Vector3 = (t[i] as Node3D).global_position + Vector3(0, 0.05, 0)
		print("KAMPPA %s %s näkyvissä %s" % [(t[i] as Node3D).get_meta("juoma"), c, (t[i] as Node3D).is_visible_in_tree()])
		var sisaan := (Vector3(s.global_position.x, c.y, s.global_position.z) - c).normalized()  # huoneen keskeltä päin
		await _kuva("kamppa%d" % i, s, c + sisaan * 0.55 + Vector3(0, 0.35, 0), c, 40.0, 1)


## Jokainen kädessä pidettävä muoto sylinteriotteella (Ote.hold, Juomat.sade ja Juomat.ote): lähikuva kädestä kahdelta puolelta.
func _otteet(j: Node3D) -> void:
	_aurinko(j)
	const Looks := preload("res://scripts/looks.gd")
	const Ote := preload("res://scripts/ote.gd")
	var lajit := ["tolkki:olvo", "pullo:lapin_kuuma", "limu:jaffis", "viina:kossu", "viini:viini"]
	var vaki: Array[Node3D] = []
	for i in lajit.size():
		var h: Node3D = Looks.make(j, Looks.SINIKKA if i % 2 == 1 else Looks.player())
		h.position = Vector3(i * 1.6, 0, 0)
		h.play("Idle", 0.0)
		Ote.hold(h, "_r", Juomat.tee(lajit[i], {"auki": true}), Juomat.sade(lajit[i]), Juomat.ote(lajit[i]), {"pysty": 1.0})
		vaki.append(h)
	for i in 40:
		await get_tree().process_frame
	for i in lajit.size():
		var h := vaki[i]
		var q: Vector3 = (h.skeleton.get_node("Ote_r").get_child(0) as Node3D).global_position + Vector3(0, 0.07, 0)
		var ulos := (q - h.global_position) * Vector3(1, 0, 1)
		ulos = ulos.normalized()
		await _kuva("ote_%s_ulkoa" % Juomat.muoto(lajit[i]), j, q + ulos * 0.55 + Vector3(0, 0.12, 0), q, 32.0, lajit.size())
		await _kuva("ote_%s_edesta" % Juomat.muoto(lajit[i]), j, q + ulos.rotated(Vector3.UP, 1.3) * 0.55 + Vector3(0, 0.12, 0), q, 32.0, lajit.size())
