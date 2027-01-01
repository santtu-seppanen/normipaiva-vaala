extends Node3D
## Savusaunan tervaus (scripts/terva_game.gd) oikean savusaunan itäseinällä ilman koko pihaa.
## aja.sh tscn tools/testit/terva_peli.tscn [-- --osa=malli | --osa=ote | --osa=kadet | --osa=video]
##   malli: seinä paljaana, muut seinät tervattuina ja valmiina, sanko ja harja läheltä.  ote: otteiden haku (rivit "HAE").
##   kadet: käsien asennot seinän joka kohdassa ja kastossa (NIVEL_LOKI=1), kuvat sivuilta, läpimenot.
##   virheet: kuorma, rauhallinen veto peittää, hidas valuu, valuma pyyhitään auki, hutaisu roiskuu.  seina: koko seinä loppuun.
##   oletus: virheet ja seina peräkkäin (rinnakkain ajettuina nopeampi).

const B := preload("res://scripts/build.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Looks := preload("res://scripts/looks.gd")
const Peli := preload("res://scripts/terva_game.gd")
const Kalvo := preload("res://scripts/tervakalvo.gd")
const Valineet := preload("res://scripts/tervavalineet.gd")
const Auto := preload("res://tools/testit/terva_auto.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Nivelet := preload("res://scripts/nivelet.gd")

var out := "user://terva_peli"
var vikoja := 0
var isanta: Piha
var m: Node3D
var g: Node3D
var _liike := {}
var _loki := {}  # vaihe -> [rivejä jäljellä, seuraavan rivin aika]


class Piha extends Node3D:
	var hahmo: Node3D
	var kupla: Label3D

	func h(x: float, z: float) -> float:
		return Mokki.h(x, z)

	func watcher_node(_who: String) -> Node3D:
		return hahmo

	func watcher_bubble(_who: String) -> Label3D:
		return kupla

	func watcher_say(_who: String, text: String, _s: float) -> void:
		kupla.text = text


func _ok(cond: bool, t: String) -> void:
	print(("KG OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(s: float) -> void:
	if not is_instance_valid(g):
		await _frames(int(s * 60.0))
		return
	await Auto.odota(g, s)


func _snap(nimi: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join("kg_%s.png" % nimi))


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_piha()
	await _frames(8)
	if args.has("--osa=malli"):
		await _malli()
	else:
		_aloita()
		g.process_mode = Node.PROCESS_MODE_DISABLED  # ensimmäiset ruudut (varjostimet) kestävät yli kaston 1,2 s
		await _frames(10)
		g.process_mode = Node.PROCESS_MODE_INHERIT
		if args.has("--osa=maa"):
			_maa()
		elif args.has("--osa=kastohaku"):
			await _hae_kasto()
		elif args.has("--osa=kastopolku"):
			await _kastopolku()
		elif args.has("--osa=sankohaku"):
			await _hae_sanko()
		elif args.has("--osa=vedot"):
			await _vedot()
		elif args.has("--osa=alue"):
			await _alue()
		elif args.has("--osa=ote"):
			await _hae()
		elif args.has("--osa=kadet"):
			await _kadet()
		elif args.has("--osa=video"):
			await _video()
		else:
			get_tree().process_frame.connect(_seuraa)
			if not args.has("--osa=seina"):
				await _virheet()
			if not args.has("--osa=virheet"):
				await _seina()
			_liike_tulos()
	print("KG valmis, vikoja %d, kuvat %s" % [vikoja, out])
	get_tree().quit()


## Savusauna oikealla paikallaan rinteessä (mokki.gd korkeusmalli), nurmi, aurinko ja Santtu.
func _piha() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	var taivas := Sky.new()
	var tm := ProceduralSkyMaterial.new()
	tm.sky_top_color = Color(0.32, 0.5, 0.78)
	tm.sky_horizon_color = Color(0.72, 0.8, 0.88)
	tm.ground_horizon_color = Color(0.45, 0.5, 0.42)
	tm.ground_bottom_color = Color(0.25, 0.3, 0.2)
	taivas.sky_material = tm
	env.environment.sky = taivas
	env.environment.background_mode = Environment.BG_SKY
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.environment.ambient_light_energy = 0.8
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 128, 0)  # aamupäivä: aurinko idästä kaakosta seinään
	sun.shadow_enabled = true
	sun.light_energy = 1.25
	add_child(sun)
	isanta = Piha.new()
	add_child(isanta)
	m = Mokki.new()
	m._build_savusauna()
	var runko: Node3D = m._sauna_body
	m.remove_child(runko)
	runko.position.y += Mokki.h(Mokki.SAUNA_C.x, Mokki.SAUNA_C.z)
	isanta.add_child(runko)
	m.set_terva_valineet(true, true)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ix in 40:
		for iz in 40:
			for q: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var x: float = Mokki.SAUNA_C.x - 7.0 + (ix + q[0]) * 0.4
				var z: float = Mokki.SAUNA_C.z - 8.0 + (iz + q[1]) * 0.4
				st.add_vertex(Vector3(x, Mokki.h(x, z), z))
	st.generate_normals()
	var maa := MeshInstance3D.new()
	maa.mesh = st.commit()
	maa.material_override = B.mat(Color(0.3, 0.39, 0.19))
	isanta.add_child(maa)
	isanta.hahmo = Looks.make(isanta, Mokki.SANTTU_LOOK)
	isanta.hahmo.position = Vector3(9.4, Mokki.h(9.4, 21.4), 21.4)
	isanta.kupla = Label3D.new()
	isanta.add_child(isanta.kupla)


func _aloita(kalvo: Kalvo = null) -> void:
	m.terva_muut = true
	m.set_terva_valineet(false, true)
	g = Peli.new()
	g.set_meta("testi", true)
	g.kota = isanta
	g.kalvo = kalvo if kalvo != null else m.tervakalvo
	g.pinta = m.itahirret
	g.aine = m.tervaseinan_aine()
	g.transform = m.tervaseinan_kehys()
	isanta.add_child(g)


func _malli() -> void:
	var cam := Camera3D.new()
	cam.near = 0.03
	add_child(cam)
	cam.current = true
	var k: Transform3D = m.tervaseinan_kehys()
	var kuva := func(nimi: String, silma: Vector3, kohde: Vector3, fov: float) -> void:
		cam.fov = fov
		cam.look_at_from_position(k * silma, k * kohde)
		await _frames(3)
		await _snap(nimi)
	await kuva.call("m1_paljas_koko", Vector3(1.6, 1.5, -4.2), Vector3(0, 0.9, 0), 55.0)
	await kuva.call("m2_paljas_lahi", Vector3(0.2, 1.3, -0.8), Vector3(0, 1.1, 0), 62.0)
	await kuva.call("m3_nurkka", Vector3(-1.9, 1.2, -1.2), Vector3(-1.4, 0.95, 0), 45.0)
	await kuva.call("m9_teline", Vector3(1.0, 0.6, -3.4), Vector3(0.1, -0.2, -0.6), 58.0)
	await kuva.call("m9_teline_lahi", Vector3(-0.5, 0.6, -1.9), Vector3(-0.85, 0.02, -0.9), 45.0)
	m.terva_muut = true
	await kuva.call("m4_muut_tervattu", Vector3(-2.6, 1.6, -3.6), Vector3(-0.4, 0.9, 0), 55.0)
	m.tervakalvo.laiska(Vector2(0, 1.2), 0.3, 1.0)
	m.tervakalvo.laiska(Vector2(0.5, 1.2), 0.1, 0.5)
	for i in 40:
		m.tervakalvo.sivele(Vector2(-0.9 + i * 0.03, 0.75), 0.9, 1.0 - i * 0.024, 0.033)
	m.tervakalvo.valuma(Vector2(0.1, 1.05), 0.3)
	for i in 600:
		m.tervakalvo.valuta(0.033)
	m.tervakalvo.paivita()
	m._itahirsi_mat.set_shader_parameter("tuore", 1.0)
	await kuva.call("m5_kalvot", Vector3(0.0, 1.2, -1.1), Vector3(-0.1, 1.0, 0), 62.0)
	await kuva.call("m6_kalvot_lahi", Vector3(0.1, 1.0, -0.5), Vector3(0.05, 0.92, 0), 50.0)
	# Tallennus ja lataus: sama peitto.
	var t: String = m.tervakalvo.tallenne()
	var k2 := Kalvo.new()
	k2.lataa(t)
	_ok(absf(k2.peitto() - m.tervakalvo.peitto()) < 0.02, "tallennus: peitto %.3f, ladattu %.3f (%d merkkiä)" % [m.tervakalvo.peitto(), k2.peitto(), t.length()])
	m.terva_tehty = true
	m.terva_piirra()
	await kuva.call("m7_tehty", Vector3(1.6, 1.5, -4.2), Vector3(0, 0.9, 0), 55.0)
	m.set_sauna_fixed(true)
	await kuva.call("m8_korjattu", Vector3(-2.6, 1.6, -3.6), Vector3(-0.4, 0.9, 0), 55.0)
	# Välineet.
	var poyta := Node3D.new()
	poyta.position = k * Vector3(0, 0, -6.0) + Vector3(0, 3.0, 0)
	add_child(poyta)
	B.mesh(poyta, B.boxm(Vector3(2.4, 0.03, 1.6)), Vector3(0, -0.015, 0), Color(0.46, 0.5, 0.42))
	var s := Valineet.sanko(true)
	s.position = Vector3(-0.35, 0, 0)
	poyta.add_child(s)
	var s2 := Valineet.sanko()
	s2.position = Vector3(0.05, 0, -0.15)
	s2.rotation.y = 0.5
	poyta.add_child(s2)
	var hh := Valineet.harja()
	hh.transform = Transform3D(Basis(Vector3.RIGHT, 0.0), Vector3(0.38, 0.02, 0))
	poyta.add_child(hh)
	var h2 := Valineet.harja()
	h2.transform = Transform3D(Basis(Vector3(0, 0, 1), PI / 2.0) * Basis(Vector3.UP, 0.0), Vector3(0.75, 0.085, 0.28))
	(h2.get_meta("karvat") as ShaderMaterial).set_shader_parameter("terva", 1.0)
	poyta.add_child(h2)
	var ka := Valineet.kansi()
	ka.position = Vector3(-0.05, 0, 0.32)
	poyta.add_child(ka)
	for q: Array in [["v1_valineet", Vector3(0.1, 0.6, 1.15), Vector3(0.05, 0.12, 0), 45.0], ["v2_sanko", Vector3(-0.3, 0.42, 0.55), Vector3(-0.35, 0.17, 0), 42.0],
			["v3_harja", Vector3(0.45, 0.42, 0.5), Vector3(0.42, 0.22, 0.05), 40.0]]:
		cam.fov = q[3]
		cam.look_at_from_position(poyta.position + q[1], poyta.position + q[2])
		await _frames(3)
		await _snap(q[0])


## Maan korkeus seinän edessä pelin kehyksessä (0 = saunan lattia).
func _maa() -> void:
	for z: float in [-0.4, -0.7, -1.0, -1.6, -2.4]:
		var r := "MAA z %.1f:" % z
		for x: float in [-2.2, -1.4, -0.7, 0.0, 0.7, 1.4, 2.2]:
			r += "  %.1f: %.2f" % [x, g.ground_y(Vector2(x, z))]
		print(r)


## Harjan ja sangon asennot, joista otteet haetaan: seinä joka puolelta ja kasto.
func _asennot() -> Dictionary:
	var h: Array = []
	var s: Array = []
	g.set_process(false)
	g._kosketus = 1.0
	for y: float in [0.1, 0.75, 1.2, 1.9]:
		for x: float in [-g.ULOTTUU, 0.0, g.ULOTTUU]:
			_katso_asento(Vector2(x, y))
			h.append([g._kumarrus(), g._harjan_paikka(Vector2(x, y), 0.0), g.eye, g._yaw, "seinä (%.1f, %.1f)" % [x, y]])
			s.append([g._kumarrus(), g._sanko.transform * Transform3D(Basis(Vector3.BACK, -PI / 2.0), Vector3(0, Valineet.SANKA_Y, 0)), g.eye, g._yaw, "sanko (%.1f, %.1f)" % [x, y]])
	return {"harja": h, "sanko": s}


## Peli paikalleen katsomaan kohtaa p ilman liikettä (kävely ei mukana: käsi kurkottaa sivulle).
func _katso_asento(p: Vector2) -> void:
	g._kasto_t = -1.0
	g._p = g._rajaa(p)
	g._p_ed = g._p
	g._veto = Vector2.ZERO
	var a: Vector2 = g.suunta(p)
	g._yaw = a.x
	g._pitch = a.y
	g._silma(0.0)
	g._silma(0.0)
	g._update_camera(0.0)
	g._valineet_kasiin(1.0)


## Pelkät vedot ilman tervaa loppuun: käsi ruutu ruudulta (nopein tapa löytää kohta, jossa käsi jää harjasta).
func _vedot() -> void:
	while g._kasto_t >= 0.0:
		await _frames(1)
	var tila: Array = []
	var seuraa := func() -> void:
		if g._kosketus < 0.5 or g._kasto_t >= 0.0:
			return
		var v: float = g._omat.virhe("_r", g._omat._tyokalut["_r"]) * 1000.0
		if v < 8.0:
			return
		g._omat.hahmo.refresh_pose()
		var v2: float = g._omat.virhe("_r", g._omat._tyokalut["_r"]) * 1000.0
		var f: Vector3 = (g._omat._tyokalut["_r"][1] as Transform3D).basis.y
		if v > 15.0 and tila.is_empty():
			tila.append_array([g._p, g._yaw, g._pitch, g._nojaus, g._kulku, g._harja.transform, g.eye, g._omat._tyokalut["_r"][1], g._perus])
		print("VEDOT y %.2f sivu %.2f: %.1f mm, uudelleen %.1f mm, katse %.2f %.2f, nojaus %.2f, silmä %s, varsi (%.2f, %.2f, %.2f), kosketus %.2f, hahmo %s" % [g._p.y, g._p.x - g._kulku, v, v2, g._yaw, g._pitch,
			g._nojaus, g.eye.snapped(Vector3.ONE * 0.01), f.x, f.y, f.z, g._kosketus, g._omat.hahmo.position.snapped(Vector3.ONE * 0.01)])
	get_tree().process_frame.connect(seuraa)
	for y: float in [1.9, 1.75, 1.6, 1.45, 1.2, 0.9]:
		for suunta: float in [1.0, -1.0]:
			await Auto.veda(g, Vector2(-0.9 * suunta, y), Vector2(0.9 * suunta, y), Auto.VETO, false)
			g._kuorma = 1.0
		print("VEDOT rivi %.2f valmis" % y)
	get_tree().process_frame.disconnect(seuraa)
	if tila.is_empty():
		return
	# Pahin kohta uudelleen paikallaan: kuuluuko virhe asentoon vai liikkeeseen.
	g.set_process(false)
	g._kosketus = 1.0
	g._p = tila[0]
	g._yaw = tila[1]
	g._pitch = tila[2]
	g._kulku = tila[4]
	g._perus = tila[8]
	var d: Vector3 = Vector3(sin(g._yaw) * cos(g._pitch), sin(g._pitch), cos(g._yaw) * cos(g._pitch))
	for noj: float in [tila[3], 0.3, 0.2]:
		for kk: Array in [[0.3, Vector3(1, 0, 0.1)], [0.0, Vector3(1, 0.2, 0.1)], [0.6, Vector3(1, 0, 0.1)], [0.6, Vector3(1, -0.3, 0.1)], [0.9, Vector3(1, -0.3, 0.1)], [0.3, Vector3(1, -0.3, 0.1)], [0.3, Vector3(1, 0.4, 0.1)], [-0.3, Vector3(1, 0, 0.1)], [-0.6, Vector3(1, 0, 0.1)]]:
			g._nojaus = noj
			g.eye = g._perus + d * noj
			var o: Dictionary = g._omat.ote("_r", Valineet.VARSI_R, Vector3(0, Valineet.OTE_Y, 0), kk[0], kk[1])
			Nivelet._logged.clear()
			var m := _mittaa(g._kumarrus(), {"_r": [o, tila[7]]})
			var olka: Vector3 = g._omat.hahmo.transform * g._omat._olat["_r"]
			var r: Vector3 = ((tila[7] as Transform3D) * (o.kasi as Transform3D)).origin
			print("VEDOT paikallaan nojaus %.2f kierto %.1f kyynär %s: %.1f mm, rajauksia %d, olkapäästä ranteeseen %.2f, ranne olkapäästä %s" % [noj, kk[0], kk[1], m[1], m[2], olka.distance_to(r) / g._omat._kasivarsi,
				(g._omat.katse().inverse() * (r - olka)).snapped(Vector3.ONE * 0.01)])


## Mistä nojaus saa vaihdella: käden virhe (mm) seinän kohdissa, kun silmä on 0–0,6 m nojattuna (vedossa nojaus elää ruudusta toiseen).
func _alue() -> void:
	while g._kasto_t >= 0.0:
		await _frames(1)
	g.set_process(false)
	g._kosketus = 1.0
	var pahin := 0.0
	for y: float in [0.5, 0.9, 1.2, 1.4, 1.6, 1.75, 1.9]:
		for x: float in [-0.4, -0.2, 0.0, 0.2, 0.4]:
			_katso_asento(Vector2(x, y))
			var n0: float = g._nojaus
			var d: Vector3 = Vector3(sin(g._yaw) * cos(g._pitch), sin(g._pitch), cos(g._yaw) * cos(g._pitch))
			var rivi := ""
			for k in 13:
				g._nojaus = k * 0.05
				g.eye = g._perus + d * g._nojaus
				g._valineet_kasiin(0.0)
				g._omat.hahmo.refresh_pose()
				var v: float = g._omat.virhe("_r", g._omat._tyokalut["_r"]) * 1000.0
				var olka: float = ((g._omat._tyokalut["_r"][1] as Transform3D) * (g._omat._tyokalut["_r"][0].kasi as Transform3D)).origin.distance_to(g._omat.olka("_r", g.eye, g._kumarrus())) / g._omat._kasivarsi
				rivi += " %.0f(%.2f)" % [v, olka]
				if absf(g._nojaus - n0) < 0.026:
					pahin = maxf(pahin, v)
			print("ALUE y %.2f x %.1f nojaus %.2f: %s" % [y, x, n0, rivi])
	print("ALUE pahin pelin nojauksella %.1f mm" % pahin)
	# Kyynärpään suunta, kun nojaus on jäänyt jälkeen (0,25 m vähemmän kuin pelin nojaus): suurin virhe (mm) kohdittain.
	for kk: Array in [[0.0, Vector3(1, 0.2, 0.1)], [0.15, Vector3(1, 0.2, 0.1)], [0.3, Vector3(1, 0.2, 0.1)], [0.5, Vector3(1, 0.2, 0.1)], [0.8, Vector3(1, 0.2, 0.1)], [-0.15, Vector3(1, 0.2, 0.1)], [-0.3, Vector3(1, 0.2, 0.1)], [-0.5, Vector3(1, 0.2, 0.1)], [-0.8, Vector3(1, 0.2, 0.1)], [-0.3, Vector3(1, -0.1, 0.1)], [-0.5, Vector3(1, -0.2, 0.1)], [0.3, Vector3(1, 0, 0.1)], [0.3, Vector3(1, -0.3, 0.1)]]:
		var rivi := ""
		for y: float in [0.5, 0.9, 1.2, 1.4, 1.6, 1.75, 1.9]:
			for x: float in [-0.4, 0.0, 0.2, 0.4]:
				_katso_asento(Vector2(x, y))
				var n1: float = g._nojaus
				var d: Vector3 = Vector3(sin(g._yaw) * cos(g._pitch), sin(g._pitch), cos(g._yaw) * cos(g._pitch))
				var o: Dictionary = g._omat.ote("_r", Valineet.VARSI_R, Vector3(0, Valineet.OTE_Y, 0), kk[0], kk[1])
				var v := 0.0
				for vah: float in [0.0, 0.12, 0.25]:
					g.eye = g._perus + d * maxf(n1 - vah, 0.0)
					v = maxf(v, _mittaa(g._kumarrus(), {"_r": [o, g._harjan_paikka(Vector2(x, y), 0.0)]})[1])
				rivi += " %2.0f" % v
			rivi += " |"
		print("ALUE kierto %.2f kyynär %s: %s" % [kk[0], kk[1], rivi])


## Harjan ote: seinän 12 kohtaa, otteen kierto ja kyynärpää (varren suunta on harjan mallissa, tervavalineet.gd VINO).
func _hae() -> void:
	while g._kasto_t >= 0.0:
		await _frames(1)
	g.set_process(false)
	g._kosketus = 1.0
	var a: Array = _asennot()["harja"]
	var tulokset: Array = []
	for ky: Vector3 in [Vector3(1, -0.35, 0.1), Vector3(1, -0.1, 0.1), Vector3(1, 0.2, 0.1), Vector3(1, 0.5, 0.1), Vector3(0.8, 0.3, 0.8)]:
		for i in 24:
			var o: Dictionary = g._omat.ote("_r", Valineet.VARSI_R, Vector3(0, Valineet.OTE_Y, 0), i * TAU / 24.0, ky)
			var t: Array = [0.0, i, ky, 0.0, 0, ""]
			for q: Array in a:
				g.eye = q[2]
				g._yaw = q[3]
				var r := _mittaa(q[0], {"_r": [o, q[1]]})
				t[0] += r[0]
				t[3] = maxf(t[3], r[1])
				t[4] += r[2]
				if r[2] > 0:
					t[5] += "  %s %.0f mm" % [q[4], r[1]]
			tulokset.append(t)
	tulokset.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for t: Array in tulokset.slice(0, 8):
		print("HAE harja: hinta %.3f kierto %.3f kyynär %s, käsi enintään %.1f mm ohi, rajauksia %d:%s" % [t[0], t[1] * TAU / 24.0, t[2], t[3], t[4], t[5]])


## Käsien virhe ja nivelrajaukset yhdelle asennolle: [hinta, käsi mm, rajauksia].
func _mittaa(kumarrus: float, kadet: Dictionary) -> Array:
	g._omat.paivita(kumarrus, kadet)
	g._omat.hahmo.refresh_pose()
	var v := 0.0
	for lr: String in kadet:
		v = maxf(v, g._omat.virhe(lr, kadet[lr]))
	var raj := int(g._omat.hahmo.nivel_korjaukset)
	return [v * 10.0 + 0.05 * raj, v * 1000.0, raj]


## Läpimeno (m) harjan, oikean käden ja kyynärvarren sekä sangon, sangan ja vasemman nyrkin välillä (sangon kehys).
func _kaston_lapimeno(sanko: Transform3D, harja: Transform3D, kasivarret: bool) -> float:
	var inv := sanko.affine_inverse()
	var pisteet: Array = []  # [paikka, säde]
	var paa: Transform3D = inv * harja * Valineet.paa()
	for x: float in [-1.0, 0.0, 1.0]:
		for y: float in [0.0, 0.024, 0.055, 0.08]:
			for z: float in [-1.0, 1.0]:
				pisteet.append([paa * Vector3(x * 0.08, y, z * 0.031), 0.002])
	for k in 9:
		pisteet.append([inv * harja * Vector3(0, k * 0.04, 0), 0.016])
	pisteet.append([inv * harja * Vector3(0, Valineet.OTE_Y, 0), 0.05])
	var h: Node3D = g._omat.hahmo
	var vasen: Array = []
	if kasivarret:
		for lr: String in ["_r", "_l"]:
			var a: Vector3 = inv * (h.transform * h.bone_position("lowerarm" + lr))
			var b: Vector3 = inv * (h.transform * h.bone_position("hand" + lr))
			for k in 6:
				(pisteet if lr == "_r" else vasen).append([a.lerp(b, k / 5.0), 0.045])
	var summa := 0.0
	for q: Array in pisteet:
		var c: Vector3 = q[0]
		var r: float = q[1]
		var ro := Vector2(c.x, c.z).length()
		if c.y < Valineet.SANKO_H + 0.004 + r and c.y > -r:  # kylki: joko sisällä tai ulkona
			summa += maxf(0.0, minf(minf(ro + r - 0.121, 0.138 - ro + r), Valineet.SANKO_H + 0.004 + r - c.y))
		for k in 13:  # sanka
			var a := PI * k / 12.0
			var s := Vector3(-0.134 * cos(a), 0.2 + 0.152 * pow(sin(a), 0.8), 0)
			summa += maxf(0.0, r + 0.006 - c.distance_to(s))
		var nyrkki := Vector3(clampf(c.x, -0.045, 0.045), Valineet.SANKA_Y, 0)
		summa += maxf(0.0, r + 0.05 - c.distance_to(nyrkki))
		for v: Array in vasen:
			summa += maxf(0.0, r + float(v[1]) - c.distance_to(v[0]))
	return summa


const KASTON_ALA := [-0.28, -0.72, -0.62, -PI, -0.6, -0.6, -0.05, 0.02, -0.6, -0.8]
const KASTON_YLA := [0.02, -0.42, -0.28, PI, 0.6, 0.6, 0.05, 0.07, 2.0, 1.6]


## Kaston asennon hinta: harjan kärjen ja suunnan virhe todellisessa kädessä, vasemman käden virhe, läpimenot ja kallistus.
func _kaston_hinta(x: Array) -> Array:
	g._kasto_sanko = Vector3(x[0], x[1], x[2])
	g._kasto_runko = Vector3(x[3], x[4], x[5])
	g._kasto_kohta = Vector2(x[6], x[7])
	g._kasto_kyynar = Vector3(1.0, x[8], x[9])
	var sanko: Transform3D = g._sangon_paikka(1.0)
	var lapi := 0.0
	for sy: float in [0.0, 0.5, 1.0]:
		lapi += _kaston_lapimeno(sanko, g._kaston_paikka(sanko, sy, 0.0), false)
	if lapi > 0.12:
		return [100.0 + lapi, 0.0, 0.0, 0.0, 0]
	var rulla := sanko * Transform3D(Basis(Vector3.BACK, -PI / 2.0), Vector3(0, Valineet.SANKA_Y, 0))
	g._ote_harja.kyynar = g._kasto_kyynar
	var karki := 0.0
	var vasen := 0.0
	var raj := 0
	var osumat := 0  # käsi omassa vartalossa: läpimenokorjaus työntäisi sen sivuun
	lapi = 0.0
	var silma: Vector3 = g.eye
	var an: AnimationPlayer = g._omat.hahmo.anim
	for kk in 6:
		var sy: float = [0.0, 0.25, 0.4, 0.55, 0.75, 1.0][kk]
		an.seek(an.current_animation_length * [0.0, 0.5, 0.25, 0.75, 0.0, 0.5][kk])  # hengitys ja huojunta liikuttavat vartaloa
		g.eye = silma + g._omat.katse() * Vector3(0, -0.012, -0.018) * (1.0 if kk % 2 == 0 else -1.0)
		var t: Transform3D = g._kaston_paikka(sanko, sy, 0.0)
		g._omat.paivita(0.25, {"_r": [g._ote_harja, t], "_l": [g._ote_sanko, rulla]})
		var o: Transform3D = g._omat.kadessa("_r")
		raj += int(g._omat.hahmo.nivel_korjaukset)
		osumat += int(g._omat.hahmo.lapimeno_korjaukset)
		karki += (o * Valineet.karki()).distance_to(t * Valineet.karki()) + 0.1 * o.basis.get_rotation_quaternion().angle_to(t.basis.get_rotation_quaternion())
		var v: Transform3D = g._omat.kadessa("_l")
		vasen += v.origin.distance_to(rulla.origin) + 0.04 * v.basis.get_rotation_quaternion().angle_to(rulla.basis.get_rotation_quaternion())
		lapi += _kaston_lapimeno(sanko, o, true)
		if karki + lapi > 0.4:
			break
	g.eye = silma
	return [karki + vasen + lapi + 0.004 * raj + 0.03 * osumat + 0.01 * (absf(x[4]) + absf(x[5])) + 0.05 * maxf(0.0, -0.56 - x[1]), karki, vasen, lapi, raj]


## Kaston asento: satunnaishaku ja parhaiden tarkennus. Aja eri siemenillä rinnakkain (--siemen=N).
func _hae_kasto() -> void:
	while g._kasto_t >= 0.0:
		await _frames(1)
	g.set_process(false)
	_katso_asento(Vector2(0, 1.15))
	g._maassa = 0.0
	g._kasto_t = 0.5 * g.KASTO
	g._silma(0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--siemen="):
			rng.seed = int(a.trim_prefix("--siemen="))
	var nyt := [g._kasto_sanko.x, g._kasto_sanko.y, g._kasto_sanko.z, g._kasto_runko.x, g._kasto_runko.y, g._kasto_runko.z, g._kasto_kohta.x, g._kasto_kohta.y, g._kasto_kyynar.y, g._kasto_kyynar.z]
	var parhaat: Array = [[_kaston_hinta(nyt), nyt]]
	for x: Array in [[-0.014, -0.6, -0.296, -0.458, -0.441, 0.14, 0.015, 0.06, 1.97, 0.83], [-0.056, -0.669, -0.285, -0.164, -0.426, 0.367, 0.041, 0.041, 0.41, 0.23],
			[-0.068, -0.555, -0.317, -0.471, -0.499, -0.407, 0.05, 0.07, 0.3, 0.98]]:
		parhaat.append([_kaston_hinta(x), x])
	print("HAE kasto: nykyinen hinta %.4f harja %.4f vasen %.4f läpi %.4f rajauksia %d" % parhaat[0][0])
	var loppu := Time.get_ticks_msec() + 16000
	var n := 0
	while Time.get_ticks_msec() < loppu:
		var x: Array = []
		for k in 10:
			x.append(rng.randf_range(KASTON_ALA[k], KASTON_YLA[k]))
		var h := _kaston_hinta(x)
		n += 1
		if h[0] < 50.0:
			parhaat.append([h, x])
	print("HAE kasto: %d arvontaa, %d kelvollista" % [n, parhaat.size()])
	parhaat.sort_custom(func(a: Array, b: Array) -> bool: return a[0][0] < b[0][0])
	parhaat = parhaat.slice(0, 10)
	loppu = Time.get_ticks_msec() + 30000
	var kierros := 0
	while Time.get_ticks_msec() < loppu:
		var i := kierros % parhaat.size()
		var askel := 0.16 * pow(0.985, float(kierros) / parhaat.size())
		kierros += 1
		var x: Array = (parhaat[i][1] as Array).duplicate()
		for k in 10:
			if rng.randf() < 0.45:
				x[k] = clampf(x[k] + rng.randfn() * askel * (KASTON_YLA[k] - KASTON_ALA[k]) * 0.5, KASTON_ALA[k], KASTON_YLA[k])
		var h := _kaston_hinta(x)
		if h[0] < parhaat[i][0][0]:
			parhaat[i] = [h, x]
	parhaat.sort_custom(func(a: Array, b: Array) -> bool: return a[0][0] < b[0][0])
	for q: Array in parhaat.slice(0, 5):
		var x: Array = q[1]
		print("HAE kasto: hinta %.4f harja %.4f vasen %.4f läpi %.4f rajauksia %d | sanko (%.3f, %.3f, %.3f) runko (%.3f, %.3f, %.3f) kohta (%.3f, %.3f) kyynär (1, %.2f, %.2f), kierroksia %d" % ([q[0][0], q[0][1],
			q[0][2], q[0][3], q[0][4]] + x + [kierros]))


## Kasto paikallaan pienin askelin eri katseista: missä kohdassa käsi jää halutusta (mm), nivelrajaukset ja läpimenokorjaukset.
func _kastopolku() -> void:
	while g._kasto_t >= 0.0:
		await _frames(1)
	g.set_process(false)
	g._kosketus = 0.0
	for q: Vector2 in [Vector2(0, 1.15), Vector2(0, 1.7), Vector2(-0.5, 1.6), Vector2(0.5, 1.2), Vector2(0.4, 0.5), Vector2(0, 0.2)]:
		_katso_asento(q)
		var rivi := ""
		for k in range(0, 26):
			g._kasto_t = k * 0.04 * g.KASTO
			if k == 5:
				g._maassa = 0.0
			g._silma(0.0)
			g._valineet_kasiin(0.0)
			var h: Node3D = g._omat.hahmo
			var v: float = g._omat.virhe("_r", g._omat._tyokalut["_r"]) * 1000.0
			var w: float = g._omat.virhe("_l", g._omat._tyokalut["_l"]) * 1000.0 if g._omat._tyokalut.has("_l") else 0.0
			rivi += " %.2f:%.0f/%.0f n%d l%d" % [k * 0.04, v, w, h.nivel_korjaukset, h.lapimeno_korjaukset]
		print("HAE polku %s pitch %.2f:%s" % [q, g._pitch, rivi])


## Sangon ote: seinän 12 kohtaa (kyykyssä sanko on telineellä) ja kasto.
func _hae_sanko() -> void:
	while g._kasto_t >= 0.0:
		await _frames(1)
	var a: Array = _asennot()["sanko"]
	var tulokset: Array = []
	for ky: Vector3 in [Vector3(0.9, -0.4, 0.2), Vector3(1, 0.1, 0.1), Vector3(1, 0.6, 0.1), Vector3(0.6, -0.3, 0.8), Vector3(0.5, 0.2, 1)]:
		for i in 24:
			var o: Dictionary = g._omat.ote("_l", Valineet.RULLA_R, Vector3.ZERO, i * TAU / 24.0, ky)
			var h := 0.0
			var mm := 0.0
			var raj := 0
			var kohdat := ""
			for q: Array in a:
				g.eye = q[2]
				g._yaw = q[3]
				var r := _mittaa(q[0], {"_l": [o, q[1]]})
				h += r[0]
				mm = maxf(mm, r[1])
				raj += r[2]
				if r[2] > 0:
					kohdat += "  " + str(q[4])
			tulokset.append([h, i, ky, mm, raj, kohdat])
	tulokset.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for t: Array in tulokset.slice(0, 6):
		print("HAE sanko: hinta %.3f kierto %.3f kyynär %s, käsi %.1f mm ohi, rajauksia %d:%s" % [t[0], t[1] * TAU / 24.0, t[2], t[3], t[4], t[5]])


func _kulmat(nimi: String, p: Vector3) -> void:
	var cam := Camera3D.new()
	cam.fov = 48.0
	cam.near = 0.03
	g.add_child(cam)
	for q: Array in [["2oikealta", Vector3(-1.15, 0.25, -0.75)], ["3vasemmalta", Vector3(1.15, 0.25, -0.75)], ["4ylhaalta", Vector3(0.05, 1.35, -0.75)]]:
		var ylos: Vector3 = Vector3.UP if absf((q[1] as Vector3).normalized().y) < 0.8 else Vector3(0, 0, 1)
		cam.look_at_from_position(g.global_transform * (p + q[1]), g.global_transform * p, g.global_basis * ylos)
		cam.current = true
		await _frames(2)
		await _snap("k_%s_%s" % [nimi, q[0]])
	g._cam.current = true
	cam.queue_free()


func _lapimenot(nimi: String) -> void:
	var n := Asento.solids(g._omat.hahmo, isanta, 1.6)
	_ok(n == 0, "%s: %d läpimenoa" % [nimi, n])


func _kadet() -> void:
	while g._kasto_t >= 0.0:
		await _frames(1)
	g.set_process(false)
	g._kosketus = 1.0
	for q: Array in [["keski", Vector2(0, 1.15)], ["yla_oikea", Vector2(-0.5, 1.9)], ["yla_vasen", Vector2(0.5, 1.9)], ["ala_oikea", Vector2(-0.5, 0.1)], ["ala_vasen", Vector2(0.5, 0.1)],
			["vyo_vasen", Vector2(0.5, 0.8)]]:
		_katso_asento(q[1])
		g._silma(0.0)
		await _asento(q[0])
		await _snap("k_%s_1peli" % q[0])
		_lapimenot(q[0])
		await _kulmat(q[0], Vector3(q[1].x, q[1].y * 0.7 + g.eye.y * 0.3, -0.35))
	_katso_asento(Vector2(0, 1.15))
	g._kosketus = 0.0
	for u: float in [0.28, 0.5, 0.72]:
		g._kasto_t = u * g.KASTO
		g._silma(0.0)
		g._vilkaisu = minf(0.0, -1.0 - g._pitch) * g._kastossa()
		g._update_camera(0.0)
		g._valineet_kasiin(0.0)
		await _asento("kasto_%.2f" % u)
		await _snap("k_kasto_%.2f_1peli" % u)
		_lapimenot("kasto %.2f" % u)
		await _kulmat("kasto_%.2f" % u, g._sanko.position + Vector3(0, 0.3, 0))


func _asento(nimi: String) -> void:
	print("LG asento ", nimi)
	Nivelet._logged.clear()
	g._valineet_kasiin(0.0)
	g._omat.hahmo.refresh_pose()
	await _frames(2)
	print("LG asento loppu")
	var ero: float = (g._harja.transform * Valineet.karki()).distance_to(g._omat.kadessa("_r") * Valineet.karki())
	_ok(ero < 0.004, "harja kädessä %s: kärki %.1f mm kädestä" % [nimi, ero * 1000.0])
	for lr: String in g._omat._tyokalut:
		var v: float = g._omat.virhe(lr, g._omat._tyokalut[lr])
		_ok(v < 0.012, "käsi%s %s: %.1f mm halutusta, rajattuja luita %d" % [lr, nimi, v * 1000.0, g._omat.hahmo.nivel_korjaukset])


## Kädet pelin aikana joka ruudussa: kämmen halutussa paikassa ja nivelrajaukset vaiheittain.
func _seuraa() -> void:
	if g == null or not is_instance_valid(g) or g._omat == null or not g.is_processing():
		return
	var vaihe := "kasto" if g._kasto_t >= 0.0 else ("veto" if g._kosketus > 0.5 else "ilmassa")
	var r: Array = _liike.get(vaihe, [0, 0, 0.0, 0.0, 0])
	var k := int(g._omat.hahmo.nivel_korjaukset)
	r[0] += 1
	r[1] += 1 if k > 0 else 0
	for lr: String in ["_r", "_l"]:
		if g._omat._tyokalut.has(lr):
			var v: float = g._omat.virhe(lr, g._omat._tyokalut[lr])
			var i := 2 if lr == "_r" else 3
			r[i] = maxf(r[i], v)
			if v > 0.03:
				r[4] += 1
			var lk: Array = _loki.get(vaihe, [6, 0.0])
			if v > 0.012 and lk[0] > 0 and g._t > lk[1]:
				_loki[vaihe] = [lk[0] - 1, g._t + 0.4]
				print("KG liike OHI %s käsi%s %.1f mm: harja %s, katse (%.2f, %.2f), nojaus %.2f, rajattuja %d, kasto %.2f, nopeus %.1f, kulku %.2f" % [vaihe, lr, v * 1000.0, (g._p as Vector2).snapped(Vector2.ONE * 0.01),
					g._yaw, g._pitch, g._nojaus, k, g._kasto_t, g._nopeus, g._kulku])
	_liike[vaihe] = r


func _liike_tulos() -> void:
	for v: String in _liike:
		var r: Array = _liike[v]
		var osuus := float(r[4]) / maxf(float(r[0]), 1.0)
		var teksti := "liike %s: %d ruutua, nivelrajaus %d ruudussa, oikea käsi enintään %.1f mm ja vasen %.1f mm halutusta, yli 30 mm %.1f %% ruuduista" % [v, r[0], r[1],
			float(r[2]) * 1000.0, float(r[3]) * 1000.0, osuus * 100.0]
		# Vedossa karvojen pitää osua kalvon kohtaan. Ilmassa ja kastossa harja seuraa kättä (OmaKadet.kadessa): nopeasta liikkeestä saa jäädä hetkeksi.
		_ok(float(r[2]) < 0.015 if v == "veto" else osuus < 0.03 and float(r[2]) < 0.15, teksti)


## Yksittäiset vaiheet: kasto, rauhallinen veto, valuma ja sen pyyhintä, hutaisu, kuiva harja.
func _virheet() -> void:
	_ok(g._kasto_t >= 0.0, "peli alkaa kastolla")
	await _wait(0.6)
	await _snap("01_kasto")
	while g._kasto_t >= 0.0:
		await _frames(1)
	_ok(g._kuorma > 0.99, "harja täynnä kaston jälkeen (%.2f)" % g._kuorma)
	# Yksi rauhallinen veto peittää.
	await Auto.siirry(g, Vector2(1.0, 1.42))
	await _snap("02_tahtaa")
	var t0: float = g._t
	await Auto.veda(g, Vector2(1.0, 1.42), Vector2(-0.9, 1.42), 0.95, false)
	var peitossa := 0
	for i in 36:
		peitossa += 1 if g.kalvo.lue(Vector2(-0.8 + i * 0.05, 1.42)) >= Kalvo.PEITTAA else 0
	_ok(peitossa >= 35, "yksi veto peittää: %d / 36 kohtaa, kuorma jäljellä %.2f, %.1f s" % [peitossa, g._kuorma, g._t - t0])
	_ok(g.kalvo.valumat.is_empty(), "rauhallinen veto ei valu")
	await _snap("03_veto")
	# Paikallaan seisova harja valuu.
	await Auto.kasta(g)
	await Auto.siirry(g, Vector2(-0.3, 1.18))
	g.pohjassa = true
	await _wait(1.2)
	_ok(not g.kalvo.valumat.is_empty(), "paikallaan seisova harja valuu (%d)" % g.kalvo.valumat.size())
	g.pohjassa = false
	await _wait(2.6)
	await _snap("04_valuu")
	_ok(g.virheita >= 1, "valuma lasketaan virheeksi: '%s'" % g._sub.text)
	# Valuma pyyhitään auki.
	for i in 4:
		if g.kalvo.valumat.is_empty():
			break
		var v: Dictionary = g.kalvo.valumat[0]
		await Auto.veda(g, Vector2(v.x, v.y0 + 0.05), Vector2(v.x, v.y - 0.06), 0.6, false)
	_ok(g.kalvo.valumat.is_empty(), "valuma vedetty auki harjalla (jäljellä %d)" % g.kalvo.valumat.size())
	await _snap("05_auki")
	# Hutaisu roiskuu.
	await Auto.kasta(g)
	var virheita: int = g.virheita
	var kuvattu := [false]
	var kuvaa := func() -> void:
		if g.virheita > virheita and not kuvattu[0]:
			kuvattu[0] = true
			_snap("06_hutaisu")
	get_tree().process_frame.connect(kuvaa)
	await Auto.veda(g, Vector2(0.8, 0.95), Vector2(-0.6, 0.95), 3.4, false)
	await _wait(0.5)
	get_tree().process_frame.disconnect(kuvaa)
	await Auto.siirry(g, Vector2(0.0, 0.95))
	await _snap("06_roiskeet")
	_ok(g.virheita > virheita, "hutaisu roiskuu (virheitä %d -> %d)" % [virheita, g.virheita])
	# Kuiva harja ei jätä mitään.
	g._kuorma = 0.0
	var ennen: float = g.kalvo.peitto()
	await Auto.veda(g, Vector2(0.9, 0.3), Vector2(-0.9, 0.3), 0.9, false)
	_ok(absf(g.kalvo.peitto() - ennen) < 0.004, "kuiva harja ei peitä")
	await _snap("07_kuiva")


## Koko seinä loppuun asti ja pelin sulkeutuminen.
func _seina() -> void:
	while g._kasto_t >= 0.0:
		await _frames(1)
	var t0: float = g._t
	var kuvia := [0]
	var ok: bool = await Auto.pelaa(g, func(nimi: String) -> void:
		if nimi in ["rivi_0", "rivi_4", "rivi_8", "rivi_12"]:
			await _snap("1%d_%s" % [kuvia[0], nimi])
			kuvia[0] += 1)
	_ok(ok, "peli valmistui: %.0f s, peitto %.2f, valumia %d, virheitä %d" % [g._t - t0, g.kalvo.peitto(), g.kalvo.valumat.size(), g.virheita])
	await _wait(1.8)
	await _snap("20_valmis")
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 55.0
	cam.look_at_from_position(g.transform * Vector3(-2.2, 1.6, -3.4), g.transform * Vector3(0, 0.9, 0))
	cam.current = true
	await _frames(3)
	await _snap("21_valmis_kaukaa")
	g._cam.current = true
	cam.queue_free()
	var loppui := [false]
	g.finished.connect(func() -> void: loppui[0] = true)
	g._action()
	await _frames(3)
	_ok(loppui[0], "peli sulkeutuu napista")


func _video() -> void:
	await Auto.pelaa(g)
	await _wait(5.0)
