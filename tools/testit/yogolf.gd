extends Node3D
## Vaalan yögolf (yogolf_game.gd, yogolf_rata.gd) Vaalan kartalla ilman muuta peliä.
## logiikka: kolme kierrosta tekoälyllä nopeutettuna: väylä valmistuu, lyöntimäärät ovat järkeviä, melu ja partio toimivat.
## kuvat: tii, väylä, asfaltti, ikkuna, auto, partio ja vatupassi, pysäytys, griini ja tuloskortti, ja läpimenot.
## Ajo: tools/testit/aja.sh tscn tools/testit/yogolf.tscn [logiikka|kuvat|rata]

const Vaala := preload("res://scripts/vaala.gd")
const Rata := preload("res://scripts/yogolf_rata.gd")
const Peli := preload("res://scripts/yogolf_game.gd")
const Fys := preload("res://scripts/golf_fysiikka.gd")
const PG := preload("res://scripts/porukka_golf_puhe.gd")
const Asento := preload("res://tools/testit/asento.gd")

var out := "user://yogolf"
var _viat := 0
var _osa := "kuvat"
var _tulos := {}
var _valmis := false
var _v: Node3D
var _r: Node3D


func _ok(e: bool, m: String) -> void:
	print(("YOGOLF OK " if e else "TESTI VIKA ") + m)
	_viat += 0 if e else 1


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a in ["logiikka", "kuvat", "rata", "partio"]:
			_osa = a
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	get_viewport().disable_3d = true
	_valo()
	var t0 := Time.get_ticks_msec()
	_v = Vaala.new("vaala")
	add_child(_v)
	_v.ensure_built()
	print("YOGOLF Vaala rakennettu %.0f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	_r = Rata.new()
	_r.name = "Yogolf"
	_v.add_child(_r)
	_r.rakenna_yo(_v)
	for k in 5:
		await get_tree().physics_frame
	match _osa:
		"logiikka": await _logiikka()
		"rata": await _rata()
		"partio": await _partio()
		_: await _kuvat()
	print("TESTI %s" % ("valmis" if _viat == 0 else "VIKA %d" % _viat))
	print("YOGOLF %s: %d vikaa" % ["OK" if _viat == 0 else "VIKA", _viat])
	get_tree().quit()


func _valo() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.035, 0.05, 0.11)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.5, 0.78)
	env.ambient_light_energy = 0.34
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var kuu := DirectionalLight3D.new()
	kuu.rotation_degrees = Vector3(-38, 130, 0)
	kuu.light_color = Color(0.6, 0.7, 1.0)
	kuu.light_energy = 0.22
	kuu.shadow_enabled = true
	add_child(kuu)


func _luo(oma_ensin := false) -> Node3D:
	var g := Peli.new()
	g.rata = _r
	var ids := ["pelaaja", "joni", "esa"] if oma_ensin else ["joni", "esa", "pelaaja"]
	g.pelaajat = ids.map(func(i: String) -> Dictionary: return Peli.pelaaja(PG.pelaaja(i)))
	g.drunk = 0.5
	_valmis = false
	g.finished.connect(func(t: Dictionary) -> void:
		_tulos = t
		_valmis = true)
	return g


func _kuva(nimi: String) -> void:
	get_viewport().disable_3d = false
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(nimi + ".png"))
	get_viewport().disable_3d = true


func _odota(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().process_frame
		t += get_process_delta_time()


func _odota_vaihe(g: Node3D, v: String, raja := 60.0) -> bool:
	var t := 0.0
	while is_instance_valid(g) and g._vaihe != v and t < raja:
		await get_tree().process_frame
		t += get_process_delta_time()
	return is_instance_valid(g) and g._vaihe == v


func _logiikka() -> void:
	for k in 3:
		var g := _luo()
		g.automaatti = true
		g.siemen = 21 + k
		g.nopeus = 8.0
		_r.add_child(g)
		var t0 := Time.get_ticks_msec()
		var ed := ""
		while not _valmis and Time.get_ticks_msec() - t0 < 100000:
			await get_tree().process_frame
			if is_instance_valid(g) and g._teksti != ed:
				ed = g._teksti
				if k == 0:
					var l: Dictionary = g.viimeisin
					print("YOGOLF   %s  [%s]" % [ed, "" if l.is_empty() else "%s v %.2f %s melu %.2f %s" % [l.maila, l.voima, l.pinta, g.melu,
						(l.tapahtumat as Array).slice(0, 6).map(func(e: Array) -> String: return "%s@%.0f,%.0f%s" % [e[1], e[2].x, e[2].z, " " + str(e[4]) if e.size() > 4 else ""])]])
		_ok(_valmis, "kierros %d päättyi (%.0f s)" % [k + 1, (Time.get_ticks_msec() - t0) / 1000.0])
		if not _valmis:
			return
		print("YOGOLF kierros %d: %s ikkunoita %s peltiä %s partioita %s kiinni %s" % [k + 1, _tulos.tulokset, _tulos.get("ikkunat"), _tulos.get("pellit"),
			_tulos.get("partiot"), _tulos.get("kiinni")])
		_ok(int(_tulos.get("partiot", 0)) >= 1, "partio kävi (%d)" % int(_tulos.get("partiot", 0)))
		for id: String in _tulos.tulokset:
			var n: int = _tulos.tulokset[id][0]
			_ok(n >= 3 and n <= 13, "%s: %d lyöntiä" % [id, n])


## Rata ylhäältä ja lyöjän korkeudelta: autot, lyhdyt, tii ja griini.
func _rata() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.far = 1500.0
	cam.current = true
	var v: Dictionary = _r.vayla(0)
	for k in _r.autot.size():
		var a: Node3D = _r.autot[k]
		print("YOGOLF auto %d %s pinta %s" % [k, a.position, _r.pinta(a.position.x, a.position.z)])
	for q: Array in [["tii", v.tii, v.alku, 5.0, 1.7], ["griini", v.kuppi, v.linja[2], -9.0, 2.6]]:
		var c: Vector2 = q[1]
		var d: Vector2 = ((q[2] as Vector2) - c).normalized()
		var p := c - d * float(q[3])
		cam.look_at_from_position(Vector3(p.x, _r.maa(p.x, p.y) + float(q[4]), p.y), Vector3(c.x, _r.maa(c.x, c.y) + 0.3, c.y))
		await _kuva("yg_rata_" + str(q[0]))
	for k in 4:
		var t: Array = Rata.tiella(30.0 + 45.0 * k)
		var c: Vector2 = t[0]
		var d: Vector2 = t[1]
		var p := c - d * 6.0
		cam.look_at_from_position(Vector3(p.x, _r.maa(p.x, p.y) + 1.9, p.y), Vector3(c.x + d.x * 14.0, _r.maa(c.x, c.y) + 1.0, c.y + d.y * 14.0))
		await _kuva("yg_rata_tie%d" % k)
	var m := Vector3(8200, _v.h(8200, -5975) + 150.0, -5975)
	cam.look_at_from_position(m, m + Vector3(0.01, -150, 0), Vector3(0, 0, -1))
	await _kuva("yg_rata_ylhaalta")


func _aseta(g: Node3D, p: Dictionary, x: float, z: float) -> void:
	p.pallo = Vector3(x, _r.maa(x, z) + Fys.R, z)
	g._pallo.position = p.pallo


func _kuvat() -> void:
	var g := _luo(true)
	g.siemen = 5
	_r.add_child(g)
	await _odota(1.0)
	await _kuva("yg_01_esittely")
	g.paina()
	_ok(await _odota_vaihe(g, "tahtays"), "ihmisen vuoro alkaa")
	await _odota(0.8)
	await _kuva("yg_02_tahtays")
	Engine.time_scale = 0.3
	g.paina()
	while g._mittari < minf(g._tarve, 0.95) and g._vaihe == "voima":
		await get_tree().process_frame
	g.paina()
	while g._vaihe == "osuma" and g._mittari > 0.012:
		await get_tree().process_frame
	g.paina()
	while g._vaihe == "osuma":
		await get_tree().process_frame
	await _kuva("yg_03_osuma")
	Engine.time_scale = 1.0
	for k in 4:
		await _odota(0.8)
		await _kuva("yg_04_lento%d" % k)
	_ok(await _odota_vaihe(g, "vastustaja"), "Jonin vuoro")
	await _odota(0.9)
	await _kuva("yg_05_joni")
	# Kolaukset kutsutaan suoraan: ikkuna talon seinässä ja auton pelti.
	var ikk := _etsi_seina()
	g._vuorossa.pallo = ikk[1]
	g._tapahtuma([0, "seina", ikk[0], 18.0, "talo"], g.pelaajat[0])
	g._ck = g._kamera_kohta(ikk[1] + Vector3.UP * 1.2, ikk[0])
	g._leikkaa()
	await _odota(0.25)
	await _kuva("yg_06_ikkuna")
	_ok(g.ikkunoita == 1 and g.melu >= 0.4, "ikkunaan osuma lasketaan ja kylä herää (melu %.2f)" % g.melu)
	var a: Node3D = _r.autot[0]
	g._tapahtuma([0, "seina", a.position + Vector3(0, 0.9, 0), 14.0, String(a.name)], g.pelaajat[0])
	_ok(g.peltia == 1, "auton peltiin osuma lasketaan")
	g._ck = g._kamera_kohta(a.position + Vector3(3.5, 1.6, 4.0), a.position + Vector3.UP * 0.6)
	g._leikkaa()
	await _odota(0.3)
	await _kuva("yg_07_auto")
	g._lopeta(true)
	await _odota(0.3)


## Lähin talon seinä Vaalantien varressa: säde tieltä sivulle ikkunan korkeudella.
func _etsi_seina() -> Array:
	var sp := get_world_3d().direct_space_state
	for s in range(20, 200, 3):
		var t: Array = Rata.tiella(s)
		for e: float in [1.0, -1.0]:
			var d := Vector2(-t[1].y, t[1].x) * e
			var a := Vector3(t[0].x, _r.maa(t[0].x, t[0].y) + 1.6, t[0].y)
			var q := PhysicsRayQueryParameters3D.create(_r.to_global(a), _r.to_global(a + Vector3(d.x, 0, d.y) * 26.0))
			var o := sp.intersect_ray(q)
			if not o.is_empty() and absf((o.normal as Vector3).y) < 0.2 and _v._in_building(Vector2(_r.to_local(o.position).x, _r.to_local(o.position).z) + d * 0.4, 0.1):
				return [_r.to_local(o.position), a]
	return [Vector3.ZERO, Vector3.ONE]


func _partio() -> void:
	var g := _luo(true)
	g.siemen = 5
	_r.add_child(g)
	g.paina()
	_ok(await _odota_vaihe(g, "tahtays"), "ihmisen vuoro alkaa")
	g._ohi = true  # lyöntivuoro loppuun: pelissä partio tulee vasta lyönnin jälkeen
	for _k in 5:
		await get_tree().process_frame
	for v in 2:
		var p: Dictionary = g.pelaajat[0]
		_aseta(g, p, 8170, -5953)
		g._ohi = false
		if v == 0:
			g.automaatti = true
		else:
			g.automaatti = false
			g.drunk = 2.5
		g._partio(p)
		var n := 0
		while g.partio_auto == null:
			await get_tree().process_frame
		await _odota(0.4)
		await _kuva("yg_1%d_partio_alku" % v)
		if v == 0:
			for q: Dictionary in g.pelaajat:
				_ok(Asento.solids(q.hahmo, g) == 0, "partio: %s ilman läpimenoja" % q.nimi)
		var ed: Vector3 = g.partio_auto.position
		while g.partio_auto != null and n < 5:
			await _odota(1.5)
			if g.partio_auto == null:
				break
			await _kuva("yg_1%d_partio_%d" % [v, n])
			print("YOGOLF partio %d: auto %.1f m/ruutu, kupla %.2f epäily %.2f" % [v, g.partio_auto.position.distance_to(ed), g.partio_x, g._epaily])
			n += 1
		while g.partio_auto != null:
			await get_tree().process_frame
		if v == 0:
			_ok(g.kiinni == 0, "tasapainoileva pelaaja selviää partiosta")
		else:
			print("YOGOLF humalainen ilman ohjausta: kiinni %d sakko %d" % [g.kiinni, g.sakko])
			_ok(g.kiinni == 1 and g.sakko == Peli.SAKKO, "horjuja saa sakon")
	g._lopeta(true)
	await _odota(0.3)
