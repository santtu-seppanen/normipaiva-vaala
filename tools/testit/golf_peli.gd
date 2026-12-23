extends Node3D
## Golfkierros (golf_game.gd) Neittävän radalla oikeassa maastossa ilman koko peliä.
## 1) Logiikka: Joni, Esa ja pelaaja pelaavat tekoälyllä KIERROKSIA kierrosta nopeutettuna; tulosten on oltava järkeviä
##    (väylä valmistuu, kukaan ei jää jumiin, Esa keskimäärin tasaisempi kuin Joni).
## 2) Ihmisen lyönti painalluksilla (tähtäys, voima, osuma) ja kuva jokaisesta vaiheesta.
## Ajo: tools/testit/aja.sh tscn tools/testit/golf_peli.tscn   (osa_a, osa_b: kuvien osat; golf_logiikka: vain logiikka)

const Mokki := preload("res://scripts/mokki.gd")
const Rata := preload("res://scripts/golf_rata.gd")
const Peli := preload("res://scripts/golf_game.gd")
const Fys := preload("res://scripts/golf_fysiikka.gd")
const PG := preload("res://scripts/porukka_golf_puhe.gd")

const KIERROKSIA := 3
var out := "user://golf_peli"
var _viat := 0
var _tulos: Dictionary = {}
var _valmis := false
var _logiikka := false
var _osa := "a"


func _ok(e: bool, m: String) -> void:
	print(("GOLF OK " if e else "TESTI VIKA ") + m)
	_viat += 0 if e else 1


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "golf_logiikka":
			_logiikka = true
		elif a in ["osa_a", "osa_b"]:
			_osa = a.right(1)
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 130, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	add_child(sun)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	var m := Mokki.new()
	add_child(m)
	m.ensure_built(true)
	var r := Rata.new()
	r.name = "Golf"
	m.add_child(r)
	r.setup(Rata.NEITTAVA, Mokki.mesh_h, Mokki.vesi_y, Mokki.in_field, m._forests)
	r.rakenna()
	for k in 5:
		await get_tree().physics_frame
	if _logiikka:
		await _kierrokset(r)
	else:
		await _kuvat(r)
	print("TESTI %s" % ("valmis" if _viat == 0 else "VIKA %d" % _viat))
	get_tree().quit()


func _pelaajat() -> Array:
	return [PG.pelaaja("joni"), PG.pelaaja("esa"), PG.pelaaja("pelaaja")]


func _luo(r: Node3D) -> Node3D:
	var g := Peli.new()
	g.rata = r
	g.pelaajat = _pelaajat()
	g.kerronta = PG.KERRONTA
	_valmis = false
	g.finished.connect(func(t: Dictionary) -> void:
		_tulos = t
		_valmis = true)
	return g


func _kierrokset(r: Node3D) -> void:
	var summat := {"joni": [], "esa": [], "pelaaja": []}
	for k in KIERROKSIA:
		var g := _luo(r)
		g.automaatti = true
		g.siemen = 11 + k
		g.nopeus = 8.0
		r.add_child(g)
		var t0 := Time.get_ticks_msec()
		var ed := ""
		while not _valmis and Time.get_ticks_msec() - t0 < 150000:
			await get_tree().process_frame
			if is_instance_valid(g) and g._teksti != ed:
				ed = g._teksti
				if k == 0 or ed.contains(": 9 m") or ed.contains("sääntö"):
					var l: Dictionary = g.viimeisin
					print("GOLF   %s  [%s]" % [ed, "" if l.is_empty() else "%s v %.2f e %.2f %s %s" % [l.maila, l.voima, l.virhe, l.pinta,
						(l.tapahtumat as Array).slice(0, 5).map(func(e: Array) -> String: return "%s@%.1f,%.1f%s" % [e[1], e[2].x, e[2].z, " " + str(e[4]) if e.size() > 4 else ""])]])
		_ok(_valmis, "kierros %d päättyi (%.0f s)" % [k + 1, (Time.get_ticks_msec() - t0) / 1000.0])
		if not _valmis:
			return
		print("GOLF kierros %d: %s sijat %s" % [k + 1, _tulos.tulokset, _tulos.sijat])
		for id: String in summat:
			var s := 0
			for x: int in _tulos.tulokset[id]:
				s += x
			summat[id].append(s)
			_ok((_tulos.tulokset[id] as Array).size() == 3 and s >= 6 and s <= 31, "%s: %d lyöntiä" % [id, s])
	print("GOLF summat (par 11): ", summat)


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


func _kuva(nimi: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(nimi + ".png"))


## Ihmisen lyönti: tähtäys, voima v ja osuma oikealla hetkellä. Kuvat vaiheista, jos etuliite annetaan.
func _lyo(g: Node3D, v: float, e := "") -> void:
	if e != "":
		await _odota(0.7)
		await _kuva(e + "_1tahtays")
	Engine.time_scale = 0.25
	g.paina()
	while g._vaihe != "voima":
		await get_tree().process_frame
	while g._mittari < v and g._vaihe == "voima":
		await get_tree().process_frame
		if e != "" and g._mittari > v * 0.55 and not has_meta(e):
			set_meta(e, true)
			await _kuva(e + "_2voima")
	g.paina()
	while g._vaihe != "osuma":
		await get_tree().process_frame
	while g._vaihe == "osuma" and g._mittari > 0.012 * g._voima + 0.01:
		await get_tree().process_frame
	g.paina()
	while g._vaihe == "osuma":
		await get_tree().process_frame
	Engine.time_scale = 1.0
	if e != "":
		await _kuva(e + "_3osuma")


## Testikone piirtää hitaasti: lyönnin ajaksi pelin aika hidastetaan, jotta painallus osuu oikeaan ruutuun.
func _kuvat(r: Node3D) -> void:
	var g := _luo(r)
	g.siemen = 5
	# Pelaaja avaa, jotta ihmisen vuoro tulee heti.
	g.pelaajat = [PG.pelaaja("pelaaja"), PG.pelaaja("joni"), PG.pelaaja("esa")]
	if _osa == "b":
		await _kuvat_b(r, g)
		return
	r.add_child(g)
	await _odota(1.2)
	await _kuva("gp_01_esittely")
	await _odota(1.6)
	await _kuva("gp_02_esittely")
	g.paina()
	_ok(await _odota_vaihe(g, "tahtays"), "ihmisen vuoro alkaa")
	await _lyo(g, minf(g._tarve, 1.0), "gp_03")
	print("GOLF voima %.2f tarve %.2f virhe %.2f" % [g._voima, g._tarve, g._virhe])
	_ok(absf(g._virhe) < 0.5, "osuma painalluksella lähellä viivaa (virhe %.2f)" % g._virhe)
	for k in 7:
		await _odota(0.6)
		await _kuva("gp_04_lento%d" % k)
	_ok(await _odota_vaihe(g, "vastustaja"), "Jonin vuoro")
	await _odota(0.8)
	await _kuva("gp_05_joni_tahtays")
	await _odota(0.75)
	await _kuva("gp_05_joni_taka")
	for k in 5:
		await _odota(0.7)
		await _kuva("gp_06_joni_lento%d" % k)
	g._lopeta(true)


## Puttaus lyhyeltä matkalta, reikä, sitten tekoäly lammelle ja tuloskorttiin.
func _kuvat_b(r: Node3D, g: Node3D) -> void:
	r.add_child(g)
	g.paina()
	_ok(await _odota_vaihe(g, "tahtays"), "ihmisen vuoro alkaa")
	var p: Dictionary = g.pelaajat[0]
	for q: Dictionary in g.pelaajat:
		q.avattu = true
		q.valmis = q != p
	p.pallo = r.kuppi + Vector3(3.1, 0, 1.4)
	p.pallo.y = r.maa(p.pallo.x, p.pallo.z) + Fys.R
	p.lyonnit = 1
	g._ohi = true  # nykyinen vuoro keskeytyy, ja väylä jatkuu griiniltä
	await get_tree().process_frame
	await get_tree().process_frame
	g._ohi = false
	g._vuoro(p)
	_ok(await _odota_vaihe(g, "tahtays"), "putti")
	_ok(g._maila == "putti", "griinillä putteri")
	await _lyo(g, minf(g._tarve, 1.0), "gp_07_putti")
	await _odota(0.7)
	await _kuva("gp_07_putti_4vierii")
	await _odota_vaihe(g, "tulos", 8.0)
	await _odota(1.6)
	await _kuva("gp_08_reika")
	g.queue_free()
	await get_tree().process_frame
	# Lammen yli tekoälyllä ja tuloskortti.
	g = _luo(r)
	g.siemen = 12
	g.automaatti = true
	g.vaylat = [1, 2]
	g.nopeus = 1.0
	r.add_child(g)
	g.paina()
	await _odota_vaihe(g, "vastustaja")
	await _odota(0.6)
	await _kuva("gp_09_lampi_tii")
	await _odota_vaihe(g, "lento")
	for k in 4:
		await _odota(0.75)
		await _kuva("gp_09_lampi%d" % k)
	g.nopeus = 9.0
	var t0 := Time.get_ticks_msec()
	while is_instance_valid(g) and not g._kortti and Time.get_ticks_msec() - t0 < 200000:
		await get_tree().process_frame
	_ok(is_instance_valid(g) and g._kortti, "tuloskortti tuli")
	await _odota(0.3)
	await _kuva("gp_10_kortti")
	while is_instance_valid(g) and not _valmis:
		await get_tree().process_frame
	print("GOLF tulos ", _tulos)
