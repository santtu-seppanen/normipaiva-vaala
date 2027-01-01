extends Node
## RC-helikopterin alustan paikka mökin pihalla (mokki.gd DRONE_LOCAL): alusta maan pinnassa, ei esteitä alustalla eikä nousureitillä, muiden
## paikkojen vihjeet eivät mene päällekkäin, ja kopterilla pääsee ilmaan. Kuvat pihasta ylhäältä ja alustalta.
## Ajo: aja.sh scene helikopteri_paikka [-- --kohta=x,z]   (--kohta kokeilee toista paikkaa siirtämättä alustaa: vain esteet)

const Mokki := preload("res://scripts/mokki.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const Pingis := preload("res://scripts/pingis_game.gd")

const VAPAA_R := 1.35  # alustan (1,7 m) ja kanisterin ympärillä ei saa olla törmäyskappaleita
const NOUSU := 14.0  # vapaa ilmatila alustan yllä (m)
## Muut paikat, joiden E-vihje (säde m) ei saa osua alustan vihjeeseen (1,8 m).
const MUUT := {"mopo": [Mokki.MOPO_LOCAL, 2.0], "Santtu": [Mokki.SANTTU_LOCAL, 2.0], "vieraan kanto": [Mokki.GUEST_LOCAL, 1.2], "pingis": [Mokki.PINGIS_LOCAL, 1.8],
	"tikka": [Mokki.DART_LOCAL, 1.6], "mökkitikka": [Mokki.MTIKKA_LOCAL, 1.6], "ovi": [Mokki.DOOR_LOCAL, 1.2], "kuistin ovi": [Mokki.DOOR2_LOCAL, 1.1],
	"huussi": [Mokki.HUUSSI_LOCAL, 1.8], "ruohonleikkuri": [Mokki.LAWN_MOWER_LOCAL, 1.8], "tikkaat": [Mokki.LADDER_LOCAL, 1.6], "nuotio": [Mokki.NUOTIO_LOCAL, 1.8]}

var main
var shot_dir := ""
var vikoja := 0
var _cam: Camera3D


func _ok(ehto: bool, t: String) -> void:
	print(("KOPTERI OK " if ehto else "TESTI VIKA kopteri: ") + t)
	if not ehto:
		vikoja += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _kuva(nimi: String, mista: Vector3, minne: Vector3, fov := 50.0, ylos := Vector3.UP) -> void:
	_cam.fov = fov
	_cam.look_at_from_position(mista, minne, ylos)
	await _frames(3)
	await Ruutu.kuva(self, shot_dir.path_join(nimi + ".png") if shot_dir != "" else "user://%s.png" % nimi)


## Törmäyskappaleet säteellä r pisteestä p (mökin kehys) korkeuksilla 0,15..NOUSU.
func _esteet(p: Vector3, r: float) -> PackedStringArray:
	var m: Node3D = main.mokki
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = NOUSU - 0.30
	q.shape = c
	q.transform = Transform3D(Basis.IDENTITY, m.gpos(p) + Vector3(0, 0.30 + c.height / 2.0, 0))
	q.exclude = [main.walker_out.get_rid()]
	var out: PackedStringArray = []
	for h in main.get_world_3d().direct_space_state.intersect_shape(q, 12):
		out.append(str((h.collider as Node).get_path()).get_slice("/", 3) + "/" + (h.collider as Node).name)
	return out


## Lava vaakasuorassa rinteessä: levy ei uppoa maahan mistään kohdasta, ja kanisteri ja ohjain ovat maassa.
func _lava(m: Node3D) -> void:
	var a: Node3D = m.get_node_or_null("Kopterialusta")
	_ok(a != null, "lava rakennettu")
	if a == null:
		return
	var rako := [INF, -INF]
	for i in 9:
		for j in 9:
			var p: Vector3 = a.transform * Vector3((i - 4) * 0.2125, 0, (j - 4) * 0.2125)
			var d: float = p.y - m.pinta_h(p.x, p.z)
			rako = [minf(rako[0], d), maxf(rako[1], d)]
	_ok(rako[0] > 0.02 and rako[1] < 0.30, "levyn alapinta %.3f..%.3f m maan yllä" % rako)
	for nimi: String in ["Ohjain", "Kanisteri"]:
		var n: Node3D = a.get_node(nimi)
		var p: Vector3 = a.transform * n.position
		var d: float = p.y - m.pinta_h(p.x, p.z)
		_ok(d < 0.005 and d > -0.05, "%s maassa (%.3f m)" % [nimi, d])


## Pihapingiksen kenttä (köydestä X_ULOS kumpaankin suuntaan, leveys 3 m): lava, kanisteri ja ohjainlaatikko (x -0,9..1,6), kanto, nuotio, istujat
## ja puut eivät saa olla kentällä. Tarkistus näkyvistä verkoista (kolmioiden kärjet kentän yllä) ja törmäyskappaleista.
func _kentta(m: Node3D, paikka: Vector3) -> void:
	var k: Vector3 = Mokki.PINGIS_KENTTA
	_ok(is_equal_approx(Mokki.Pingiskentta.PUOLIPITUUS, Pingis.X_ULOS), "pihan kenttä on yhtä pitkä kuin ottelussa (%.1f m)" % Pingis.X_ULOS)
	var r := Rect2(k.x - Pingis.X_ULOS, k.z - Mokki.Pingiskentta.PUOLILEVEYS, Pingis.X_ULOS * 2.0, Mokki.Pingiskentta.PUOLILEVEYS * 2.0)
	var lava := Rect2(paikka.x - 0.9, paikka.z - 0.9, 2.5, 1.8)
	_ok(not r.intersects(lava), "pingiskentän pääty (x %.1f) irti lavan esineistä (x %.1f..%.1f)" % [r.position.x, lava.position.x, lava.end.x])
	var y0: float = m.pinta_h(k.x, k.z)
	var tila := AABB(Vector3(r.position.x, y0 + 0.12, r.position.y), Vector3(r.size.x, 1.9, r.size.y))
	var paalla := {}
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree() or m.get_node("Pingiskentta").is_ancestor_of(mi):
			continue
		var tf: Transform3D = m.global_transform.affine_inverse() * mi.global_transform
		if not (tf * mi.get_aabb()).intersects(tila):
			continue
		if mi.skin != null:  # hahmo: jalkaterien paikat erikseen
			continue
		for v in mi.mesh.get_faces():
			var p := tf * v
			if tila.has_point(p) and p.y - m.pinta_h(p.x, p.z) > 0.10:
				paalla[str(m.get_path_to(mi))] = "%.1f, %.1f" % [p.x, p.z]
				break
	_ok(paalla.is_empty(), "pingiskentällä ei ole esineitä %s" % [paalla])
	var q := PhysicsShapeQueryParameters3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(r.size.x, 1.6, r.size.y)
	q.shape = b
	q.transform = m.global_transform * Transform3D(Basis.IDENTITY, Vector3(k.x, y0 + 1.2, k.z))
	q.exclude = [main.walker_out.get_rid()]
	var osumat: PackedStringArray = []
	for h in main.get_world_3d().direct_space_state.intersect_shape(q, 12):
		osumat.append((h.collider as Node).name)
	_ok(osumat.is_empty(), "pingiskentällä ei ole törmäyskappaleita %s" % [osumat])
	for lr: String in ["_l", "_r"]:
		var s: Node3D = m.santtu
		var f: Vector3 = m.to_local(s.to_global(s.bone_position("ball" + lr) if s.has_method("bone_position") else Vector3.ZERO))
		_ok(not r.has_point(Vector2(f.x, f.z)), "Santun jalka%s kentän ulkopuolella (%.2f, %.2f)" % [lr, f.x, f.z])
	_ok(not r.grow(0.3).has_point(Vector2(Mokki.PINGIS_LOCAL.x, Mokki.PINGIS_LOCAL.z)), "mailojen kanto kentän vieressä")
	var g: Vector3 = m.gpos(k)
	var bs: Basis = m.global_basis
	await _kuva("pingis_ylhaalta", g + Vector3(0, 15, 0), g, 50.0, -bs.z)
	await _kuva("pingis_sivulta", g + bs * Vector3(3.4, 1.7, 5.2), g + bs * Vector3(-0.5, 0.2, 0.4), 60.0)
	await _kuva("pingis_kanto", g + bs * Vector3(1.5, 1.1, 3.6), g + bs * Vector3(-0.1, 0.2, 1.7), 45.0)


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	var m: Node3D = main.mokki
	m.ensure_built()
	main._ensure_mopo_trip()
	main.clock_min = 13.0 * 60.0
	var paikka: Vector3 = Mokki.DRONE_LOCAL
	var kokeilu := false
	for a in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if a.begins_with("--kohta="):
			var v := a.trim_prefix("--kohta=").split(",")
			paikka = Vector3(float(v[0]), 0, float(v[1]))
			kokeilu = true
	main.walker_out.global_position = m.gpos(paikka + Vector3(0.0, 0.3, 1.4))
	await _frames(40)
	_cam = Camera3D.new()
	_cam.near = 0.05
	_cam.far = 900.0
	main.add_child(_cam)
	_cam.current = true
	var keski: Vector3 = m.gpos(Vector3(-2.0, 0, 5.0))
	var pohjoinen: Vector3 = -m.global_basis.z
	await _kuva("piha_ylhaalta", keski + Vector3(0, 46, 0), keski, 42.0, pohjoinen)
	var gp: Vector3 = m.gpos(paikka)
	await _kuva("alusta_ylhaalta", gp + Vector3(0, 13, 0), gp, 50.0, pohjoinen)
	for r: float in [VAPAA_R, 2.5]:
		var e := _esteet(paikka, r)
		if r == VAPAA_R:
			_ok(e.is_empty(), "ei esteitä %.1f m:n säteellä %s" % [r, e])
		else:
			print("KOPTERI säteellä %.1f m: %s" % [r, e])
	var maa: Array = []
	for d: Vector3 in [Vector3(-0.85, 0, -0.85), Vector3(0.85, 0, -0.85), Vector3(-0.85, 0, 0.85), Vector3(0.85, 0, 0.85), Vector3(1.3, 0, 0)]:
		maa.append(m.ground_h((paikka + d).x, (paikka + d).z) - m.ground_h(paikka.x, paikka.z))
	_ok(maa.max() - maa.min() < 0.20, "rinne on loiva lavan alla (%.2f..%.2f m)" % [maa.min(), maa.max()])
	for nimi: String in MUUT:
		var v: float = Vector2(paikka.x - MUUT[nimi][0].x, paikka.z - MUUT[nimi][0].z).length()
		if v < 1.8 + float(MUUT[nimi][1]):
			_ok(false, "%s on %.1f m päässä: vihjeet päällekkäin" % [nimi, v])
	await _kentta(m, paikka)
	print("KOPTERI Santtu %.1f m, ovi %.1f m, mopo %.1f m" % [paikka.distance_to(Mokki.SANTTU_LOCAL), paikka.distance_to(Mokki.DOOR2_LOCAL), paikka.distance_to(Mokki.MOPO_LOCAL)])
	await _kuva("kuistilta", m.gpos(Mokki.DOOR2_LOCAL + Vector3(0, 0, 1.0)) + Vector3(0, 2.3, 0), gp + Vector3(0, 0.3, 0), 60.0)
	await _kuva("santun_luota", m.gpos(Mokki.SANTTU_LOCAL + Vector3(0.6, 0, 1.6)) + Vector3(0, 1.7, 0), gp + Vector3(0, 0.3, 0), 60.0)
	if not kokeilu:
		await _kuva("lahelta", gp + m.global_basis * Vector3(2.6, 1.3, 2.2), gp + m.global_basis * Vector3(0.4, 0.1, 0), 46.0)
		await _kuva("alarinne", gp + m.global_basis * Vector3(-2.6, 0.5, 1.2), gp + Vector3(0, 0.05, 0), 40.0)
		await _kuva("kanisteri", gp + m.global_basis * Vector3(2.3, 0.75, 0.9), gp + m.global_basis * Vector3(1.3, 0.16, 0), 40.0)
		_ok(main._drone_parked.global_position.distance_to(m.to_global(m.drone_pinta()) + Vector3(0, 0.16, 0)) < 0.01, "kopteri lavalla")
		_ok(main._drone_parked.has_node("RcHelikopteri"), "kopterin malli tehty mökin mukana")
		_lava(m)
		main.drone_battery = 1.0
		main.drone_broken_day = -1
		main._hint.text = ""
		await _frames(4)
		_ok("Lennätä RC-helikopteria" in main._hint.text, "vihje alustalla: %s" % main._hint.text)
		_ok(main.day == 1, "pelin ensimmäinen päivä")
		Input.action_press("interact")
		for i in 30:
			await get_tree().process_frame
			if main._drone != null:
				break
		Input.action_release("interact")
		_ok(main._drone != null, "lennätys alkaa heti ensimmäisenä päivänä")
		await _frames(20)
		await Ruutu.kuva(self, shot_dir.path_join("lento.png") if shot_dir != "" else "user://lento.png")
	print("TESTI %s helikopteri_paikka: vikoja %d" % ["OK" if vikoja == 0 else "VIKA", vikoja])
