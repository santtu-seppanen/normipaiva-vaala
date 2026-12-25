extends Node3D
## Savusaunan räppänän ja oven korjaus (scripts/rappana_game.gd, scripts/ovi_game.gd) oikeassa savusaunassa ilman koko pihaa.
## aja.sh tscn tools/testit/ovi_peli.tscn [-- --osa=malli]
##   malli: ovi ja räppänä korjaamattomina ja korjattuina ulkoa ja sisältä, työkalut läheltä.
##   rote --ote=vasara|kannu|vedin|keppi: räppänäpelin otteen haku (rivit "HAE").
##   rkadet: räppänäpelin asennot eri vaiheissa sivuilta, läpimenot ja nivelrajat.  rpelaa: koko räppänäpeli.
##   rvirheet, ovirheet: väärät toiminnot ja kesken jättäminen.
##   oote --ote=vasara|raikka|vedin, okadet, opelaa: samat ovipelille.  rvideo, ovideo: koko peli ilman kuvia (aja.sh --video).

const B := preload("res://scripts/build.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Looks := preload("res://scripts/looks.gd")
const Saunaovi := preload("res://scripts/saunaovi.gd")
const Tyokalut := preload("res://scripts/tyokalut.gd")
const Rappana := preload("res://scripts/rappana_game.gd")
const Ovipeli := preload("res://scripts/ovi_game.gd")
const Auto := preload("res://tools/testit/ovi_auto.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Nivelet := preload("res://scripts/nivelet.gd")
const Pose := preload("res://scripts/pose.gd")

var out := "user://ovi_peli"
var vikoja := 0
var isanta: Piha
var m: Node3D
var g: Node3D
var sun: DirectionalLight3D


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


func _snap(nimi: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join("kg_%s.png" % nimi))


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_piha()
	await _frames(8)
	var osa := ""
	var ote := ""
	for a in args:
		if a.begins_with("--osa="):
			osa = a.trim_prefix("--osa=")
		elif a.begins_with("--ote="):
			ote = a.trim_prefix("--ote=")
	match osa:
		"malli":
			await _malli()
		"rote":
			await _rappana_peli()
			await _hae(ote, _rasennot(ote))
		"rkadet":
			await _rappana_peli()
			await _rkadet()
		"rpelaa", "rvideo":
			await _rappana_peli()
			g.set_process(true)
			await _rpelaa(osa == "rpelaa")
		"oote":
			await _ovi_peli()
			await _hae(ote, _oasennot(ote))
		"okadet":
			await _ovi_peli()
			await _okadet()
		"rvirheet":
			await _rappana_peli()
			g.set_process(true)
			await _rvirheet()
		"ovirheet":
			await _ovi_peli()
			g.set_process(true)
			await _ovirheet()
		"opelaa", "ovideo":
			await _ovi_peli()
			g.set_process(true)
			await _opelaa(osa == "opelaa")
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
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.86, 0.87, 0.88)  # pihan varjon valo: katos ja räystäs varjostavat molemmat paikat
	env.environment.ambient_light_energy = 0.75
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 40, 0)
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
	isanta.kupla.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	isanta.hahmo.add_child(isanta.kupla)
	isanta.kupla.position = Vector3(0, 2.1, 0)


## Kamera solmun n kehyksessä.
func _kamera(cam: Camera3D, n: Node3D, a: Vector3, kohde: Vector3, fov := 50.0) -> void:
	cam.fov = fov
	cam.global_position = n.to_global(a)
	cam.look_at(n.to_global(kohde))


func _malli() -> void:
	var cam := Camera3D.new()
	cam.near = 0.02
	add_child(cam)
	cam.current = true
	var o: Node3D = m.ovi.kehys
	var r: Node3D = m.rappana.kehys
	for vaihe in 2:
		var tunnus := "rikki" if vaihe == 0 else "kunnossa"
		m.ovi_tehty = vaihe == 1
		m.rappana_auki = vaihe == 1
		m.ovet_piirra()
		await _frames(3)
		_kamera(cam, o, Vector3(0.2, 1.4, 2.4), Vector3(-0.35, 0.9, 0))
		await _snap("m%d1_ovi_%s" % [vaihe, tunnus])
		_kamera(cam, o, Vector3(0.05, 1.5, 0.62), Vector3(-0.1, 1.4, 0), 45.0)
		await _snap("m%d2_ylasarana_%s" % [vaihe, tunnus])
		_kamera(cam, o, Vector3(-0.75, 0.75, 1.0), Vector3(-0.5, 0.3, 0), 45.0)
		await _snap("m%d3_alanurkka_%s" % [vaihe, tunnus])
		sun.rotation_degrees.y = 205.0  # räppänä on takaseinässä
		_kamera(cam, r, Vector3(0.6, 0.15, 1.3), Vector3(0, 0.02, 0))
		await _snap("m%d4_rappana_%s" % [vaihe, tunnus])
		_kamera(cam, r, Vector3(-0.35, -0.1, 0.55), Vector3(0, 0.05, 0), 55.0)
		await _snap("m%d5_rappana_lahi_%s" % [vaihe, tunnus])
		_kamera(cam, r, Vector3(0.3, -0.2, -1.6), Vector3(0, 0, 0), 60.0)
		await _snap("m%d6_sisalta_%s" % [vaihe, tunnus])
		sun.rotation_degrees.y = 40.0
	Saunaovi.aseta_ovi(m.ovi, 1.75, 0.0, true)
	_kamera(cam, o, Vector3(0.9, 1.5, 2.2), Vector3(-0.2, 0.9, 0.2))
	await _snap("m21_ovi_auki")
	_kamera(cam, o, Vector3(-1.3, 1.5, 1.4), Vector3(-0.1, 0.9, 0.2))
	await _snap("m22_ovi_auki_takaa")
	# Työkalut pöydällä.
	var poyta := Node3D.new()
	isanta.add_child(poyta)
	poyta.position = Vector3(0, 6, 0)
	B.mesh(poyta, B.boxm(Vector3(1.6, 0.04, 1.0)), Vector3(0, -0.02, 0), Color(0.55, 0.52, 0.46))
	var osat: Array = [[Tyokalut.vasara(), Vector3(-0.55, 0.02, 0.15), Vector3(-90, 0, 0)], [Tyokalut.raikka(), Vector3(-0.25, 0.03, -0.12), Vector3(-90, 180, 0)],
		[Tyokalut.oljykannu(), Vector3(0.05, 0, 0.0), Vector3(0, 40, 0)], [Tyokalut.vatupassi(), Vector3(0.1, 0, 0.32), Vector3.ZERO],
		[Tyokalut.kiila(), Vector3(0.45, 0, -0.1), Vector3(0, -30, 0)]]
	for x: Array in osat:
		poyta.add_child(x[0])
		(x[0] as Node3D).position = x[1]
		(x[0] as Node3D).rotation_degrees = x[2]
	var ruuvi := Saunaovi.kansiruuvi(poyta, Vector3(0.3, 0.009, 0.15))
	ruuvi.rotation_degrees = Vector3(0, 60, 0)
	_kamera(cam, poyta, Vector3(0, 0.75, 1.0), Vector3(0, 0, 0.05), 50.0)
	await _snap("m31_tyokalut")
	_kamera(cam, poyta, Vector3(0.1, 0.22, 0.62), Vector3(0.1, 0.02, 0.32), 40.0)
	await _snap("m32_vatupassi")
	_kamera(cam, poyta, Vector3(-0.25, 0.3, 0.22), Vector3(-0.25, 0.02, -0.02), 50.0)
	await _snap("m33_raikka")
	_kamera(cam, poyta, Vector3(0.25, 0.3, 0.4), Vector3(0.1, 0.08, 0.0), 50.0)
	await _snap("m34_kannu")


# --- Räppänäpeli ------------------------------------------------------------------------------------------------------

func _rappana_peli() -> void:
	sun.rotation_degrees.y = 205.0
	g = Rappana.new()
	g.set_meta("testi", true)
	g.kota = isanta
	g.raot = m.rappana
	g.transform = isanta.transform * m.rappanan_kehys()
	isanta.add_child(g)
	await _frames(6)
	print("KG maa räppänän edessä: %.2f / %.2f / %.2f, pölkyn kansi %.2f" % [g.ground_y(Vector2(0.4, -0.7)), g.ground_y(Vector2(0, -0.7)), g.ground_y(Vector2(-0.4, -0.7)), g.POLKYN_KANSI])
	g.set_process(false)


## Räppänäpeli paikalleen vaiheeseen ilman liikettä.
func _rtila(vaihe: int, muutos: Callable) -> void:
	g.vaihe = vaihe
	g._esiin = 1.0
	g._lyo = -1.0
	g._salpa = 0
	g._vaihe_t = 0.0
	muutos.call()
	g._salpa_kulma = g.SALPA_KULMAT[g._salpa]
	g.raot.luukku.rotation = Vector3(-g.auki, 0, 0)
	g.raot.nappula.rotation = Vector3(0, 0, g._salpa_kulma if vaihe == g.SALPA else PI / 2.0)
	for i in 5:
		g._silma0 = g._silma_nyt()
		g.eye = g._silma0
		var a: Vector2 = g._aim_to(g._kohde())
		if vaihe == g.OLJY:
			a = g._aim_to(Vector3(g._karki.x, g.LUUKUN_Y + g._karki.y, -0.044))
		g._yaw = a.x
		g._pitch = a.y
	g._update_camera(0.0)


## Tilat, joissa ote on: [nimi, vaihe, muutos, työkalun asento].
func _rtilat(ote: String) -> Array:
	var t: Array = []
	match ote:
		"vasara":
			for k in 3:
				for i: float in [-0.35, 0.0, 1.0]:
					t.append(["salpa %d isku %.2f" % [k, i], g.SALPA, func() -> void: g._salpa = k, func() -> Transform3D: return g.vasaran_paikka(i)])
		"kannu":
			for x: float in [-0.2, 0.0, 0.2]:
				for y: float in [0.13, 0.19]:
					t.append(["kannu %.2f %.2f" % [x, y], g.OLJY, func() -> void: g._karki = Vector2(x, y), func() -> Transform3D: return g.kannun_paikka()])
		"vedin":
			for a: float in [0.0, 0.08, 0.15]:
				t.append(["vedin %.2f" % a, g.NYKI, func() -> void: g.auki = a, func() -> Transform3D: return g.vetimen_paikka()])
			for a: float in [0.62]:
				t.append(["vedin %.2f" % a, g.KEPPI, func() -> void: g.auki = a, func() -> Transform3D: return g.vetimen_paikka()])
		"keppi":
			var k := Transform3D(Basis(Vector3.UP, PI), Vector3(0, g.LUUKUN_Y, 0))
			t.append(["naula", g.KEPPI, func() -> void: g.auki = 0.62, func() -> Transform3D: return k * Saunaovi.kepin_paikka(false)])
			for u: float in [0.0, 0.25, 0.5, 0.75, 0.9, 1.0]:
				t.append(["keppi %.2f" % u, g.KEPPI, func() -> void: g._nosto = u; g.auki = g._noston_kulma(u), func() -> Transform3D: return k * g._kepin_asento(u)])
	return t


## Otteen haku: [säde, kohta, käsi] ja tilat; tulostaa parhaat kierrot ja kyynärpään suunnat.
func _rasennot(ote: String) -> Array:
	match ote:
		"vasara":
			return ["_r", g.VASARAN_KAHVA_R, Vector3(0, g.VASARAN_OTE_Y, 0), _rtilat(ote)]
		"kannu":
			return ["_r", Tyokalut.KANNU_R, Vector3(0, Tyokalut.KANNU_OTE, 0), _rtilat(ote)]
		"vedin":
			return ["_r", Saunaovi.VEDIN_R, Vector3.ZERO, _rtilat(ote)]
	return ["_l", 0.0095, Vector3(0, g.KEPIN_OTE_Y, 0), _rtilat(ote)]


func _hae(nimi: String, h: Array) -> void:
	var lr: String = h[0]
	var vino := 0.4
	var siirto := Vector3.ZERO  # silmän siirto pelin kehyksessä
	var an: AnimationPlayer = g._omat.hahmo.anim
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--silma="):
			var q := a.trim_prefix("--silma=").split_floats(",")
			siirto = Vector3(q[0], q[1], q[2])
		if a.begins_with("--vino="):
			vino = float(a.trim_prefix("--vino="))
	var tilat: Array = []
	for t: Array in h[3]:
		if g.get_script() == Rappana:
			_rtila(t[1], t[2])
		else:
			_otila(t[1], t[2])
		tilat.append([t[0], g.eye, g._yaw, (t[3] as Callable).call(), g._kumarrus if "_kumarrus" in g else 0.1])
	var tulokset: Array = []
	for kk in 32:  # kyynärpää käsivarren ympäri 16 suuntaan, kahdella syvyydellä
		var ky := Vector3(cos(kk * TAU / 16.0), sin(kk * TAU / 16.0), 0.1 if kk < 16 else 0.9)
		for i in 24:
			var o: Dictionary = g._omat.ote(lr, h[1], h[2], i * TAU / 24.0, ky, vino)
			var hinta := 0.0
			var mm := 0.0
			var raj := 0
			var kohdat := ""
			for t: Array in tilat:
				g._yaw = t[2]
				var v := 0.0
				var kulma := 0.0
				var silma: Vector3 = g._omat.nojaa(t[1] + siirto, t[4], {lr: [o, t[3]]})
				for j in 3:  # hengitys ja huojunta: ote ei saa olla nivelrajan partaalla
					an.seek(an.current_animation_length * j / 3.0)
					g.eye = silma + [Vector3.ZERO, Vector3(0.008, -0.01, -0.012), Vector3(-0.008, 0.008, 0.01)][j]
					g._omat.paivita(t[4], {lr: [o, t[3]]})
					var k: Transform3D = g._omat.kadessa(lr)
					v = maxf(v, g._omat.virhe(lr, [o, t[3]]))
					kulma = maxf(kulma, k.basis.get_rotation_quaternion().angle_to((t[3] as Transform3D).basis.get_rotation_quaternion()))
					raj += int(g._omat.hahmo.nivel_korjaukset)
				hinta += v * 10.0 + kulma
				mm = maxf(mm, v * 1000.0)
				if v > 0.01 or kulma > 0.05:
					kohdat += "  %s %.0f mm %.0f°" % [t[0], v * 1000.0, rad_to_deg(kulma)]
			hinta += 0.01 * raj
			tulokset.append([hinta, i, ky, mm, raj, kohdat])
	tulokset.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for t: Array in tulokset.slice(0, 6):
		print("HAE %s: hinta %.3f kierto %.3f kyynär %s, käsi %.1f mm ohi, rajauksia %d:%s" % [nimi, t[0], t[1] * TAU / 24.0, t[2], t[3], t[4], t[5]])


## Kuvat sivuilta kohdan p ympäriltä.
func _kulmat(nimi: String, p: Vector3) -> void:
	var cam := Camera3D.new()
	cam.fov = 48.0
	cam.near = 0.03
	g.add_child(cam)
	for q: Array in [["2oikealta", Vector3(-1.05, 0.2, -0.5)], ["3vasemmalta", Vector3(1.05, 0.2, -0.5)], ["4alhaalta", Vector3(0.15, -0.55, -0.85)]]:
		cam.look_at_from_position(g.global_transform * (p + q[1]), g.global_transform * p, Vector3.UP)
		cam.current = true
		await _frames(2)
		await _snap("k_%s_%s" % [nimi, q[0]])
	g._cam.current = true
	cam.queue_free()


func _asento(nimi: String) -> void:
	print("LG asento ", nimi)
	Nivelet._logged.clear()
	g._kadet_paikoilleen()
	g._omat.hahmo.refresh_pose()
	await _frames(2)
	print("LG asento loppu")
	for lr: String in g._omat._tyokalut:
		var v: float = g._omat.virhe(lr, g._omat._tyokalut[lr])
		var kulma: float = g._omat.kadessa(lr).basis.get_rotation_quaternion().angle_to((g._omat._tyokalut[lr][1] as Transform3D).basis.get_rotation_quaternion())
		_ok(v < 0.012 and kulma < 0.09, "käsi%s %s: %.1f mm ja %.1f° halutusta, rajattuja luita %d" % [lr, nimi, v * 1000.0, rad_to_deg(kulma), g._omat.hahmo.nivel_korjaukset])
	if g.get_script() == Ovipeli:  # ohuen kannen läpi mennyt käsi ei näy läpimenoina
		for lr: String in ["_l", "_r"]:
			var alin := INF
			for q: Vector3 in Pose.limb_points(g._omat.hahmo, g, ["hand" + lr, "index_03" + lr, "middle_03" + lr, "ring_03" + lr]):
				alin = minf(alin, q.y)
			_ok(alin > g.TERASSI, "käsi%s %s: alin kohta %.0f mm kannesta" % [lr, nimi, (alin - g.TERASSI) * 1000.0])
	var n := Asento.solids(g._omat.hahmo, isanta, 1.6)
	_ok(n == 0, "%s: %d läpimenoa" % [nimi, n])


func _rkadet() -> void:
	var tilat: Array = [["salpa0", g.SALPA, func() -> void: pass, 0.0], ["salpa1_isku", g.SALPA, func() -> void: g._salpa = 1; g._lyo = 0.61, 0.0],
		["oljy_oikea", g.OLJY, func() -> void: g._karki = Vector2(-0.2, 0.19), 0.0], ["oljy_vasen", g.OLJY, func() -> void: g._karki = Vector2(0.2, 0.19), 0.0],
		["nyki_kiinni", g.NYKI, func() -> void: g.auki = 0.004, 0.0], ["nyki_auki", g.NYKI, func() -> void: g.auki = 0.15, 0.0],
		["keppi_haku", g.KEPPI, func() -> void: g._vaihe_t = 0.75; g._nosto = 0.0; g.auki = 0.62, 0.0], ["keppi_00", g.KEPPI, func() -> void: g._vaihe_t = 1.4; g._nosto = 0.0; g.auki = 0.62, 0.0],
		["keppi_50", g.KEPPI, func() -> void: g._vaihe_t = 2.4; g._nosto = 0.5; g.auki = g._noston_kulma(0.5), 0.0],
		["keppi_95", g.KEPPI, func() -> void: g._vaihe_t = 3.4; g._nosto = 0.95; g.auki = g._noston_kulma(0.95), 0.0]]
	for t: Array in tilat:
		_rtila(t[1], t[2])
		await _asento(t[0])
		await _snap("k_%s_1peli" % t[0])
		await _kulmat(t[0], g._k(Vector3(0, -0.05, 0.2)))


func _rpelaa(kuvat: bool) -> void:
	var t0: float = g._t
	var n := [0]
	var ok: bool = await Auto.rappana(g, func(nimi: String) -> void:
		if kuvat:
			await _snap("%02d_%s" % [n[0], nimi])
			n[0] += 1)
	_ok(ok, "räppänä auki: %.0f s, hukkatippoja %d, huteja %d" % [g._t - t0, g.hukka, g.hutit])
	await Auto.odota(g, 1.6)
	if kuvat:
		await _snap("90_valmis")
	var loppui := [false]
	g.finished.connect(func() -> void: loppui[0] = true)
	if not kuvat:
		await Auto.odota(g, 2.5)
	g._action()
	await _frames(3)
	_ok(loppui[0], "peli sulkeutuu napista")


# --- Ovipeli ----------------------------------------------------------------------------------------------------------

func _ovi_peli() -> void:
	sun.rotation_degrees.y = 40.0
	g = Ovipeli.new()
	g.set_meta("testi", true)
	g.kota = isanta
	g.ovi = m.ovi
	g.transform = isanta.transform * m.oven_kehys()
	isanta.add_child(g)
	await _frames(6)
	g.set_process(false)


func _otila(vaihe: int, muutos: Callable) -> void:
	g.vaihe = vaihe
	g._esiin = 1.0
	g._katse_t = 1.0
	g._lyo = -1.0
	g._voima = -1.0
	g._sulje = -1.0
	g.auki = Saunaovi.RAOLLAAN
	muutos.call()
	g._roikkuu = g.kallistus(g.syvyys) if vaihe == g.KIILA else 0.0
	g._raikan_paikka = g._ruuvin_kanta(g.ruuvi)
	g._kumarrus = g._perus_kumarrus()
	g._yaw = 0.0
	for i in 5:  # silmä ja katse riippuvat toisistaan: pelissä ne asettuvat ruutujen aikana
		g._silma0 = g._silma_nyt()
		g.eye = g._silma0
		var a: Vector2 = g._aim_to(g._kohde())
		g._yaw = a.x
		g._pitch = a.y
	for r: Node3D in g.ovi.ruuvit:
		r.visible = vaihe >= g.RUUVIT
	g._piirra_ovi()
	g._update_camera(0.0)


func _oasennot(ote: String) -> Array:
	var t: Array = []
	match ote:
		"vasara":
			for s: float in [0.0095, 0.1]:
				for i: float in [0.0, 0.22, 0.6, 1.0]:
					t.append(["kiila %.2f nosto %.2f" % [s, i], g.KIILA, func() -> void: g.syvyys = s, func() -> Transform3D: return g.vasaran_paikka(i)])
			return ["_r", g.VASARAN_KAHVA_R, Vector3(0, g.VASARAN_OTE_Y, 0), t]
		"raikka":
			for r: int in [0, 2]:
				for phi: float in [1.5, 1.1, 0.7, 0.3, -0.12]:
					t.append(["ruuvi %d kulma %.2f" % [r, phi], g.RUUVIT, func() -> void: g.ruuvi = r, func() -> Transform3D: return g.raikan_paikka(g._ruuvin_kanta(r), phi)])
			return ["_r", Tyokalut.RAIKKA_R, Vector3(0, Tyokalut.RAIKKA_OTE, Tyokalut.RAIKKA_VARSI_Z), t]
	for a: float in [0.35, 0.18, 0.0]:
		t.append(["vedin %.2f" % a, g.KOKEILU, func() -> void: g.auki = a, func() -> Transform3D: return g.vetimen_paikka()])
	return ["_r", 0.0115, Vector3.ZERO, t]


func _okadet() -> void:
	var tilat: Array = [["kiila_lepo", g.KIILA, func() -> void: pass], ["kiila_nosto", g.KIILA, func() -> void: g._voima = 1.0],
		["kiila_isku", g.KIILA, func() -> void: g.syvyys = 0.095; g._lyo = 1.0], ["raikka_yla", g.RUUVIT, func() -> void: g.ruuvi = 0; g._phi = g.VETO_ALKU],
		["raikka_keski", g.RUUVIT, func() -> void: g.ruuvi = 1; g._phi = 0.8], ["raikka_ala", g.RUUVIT, func() -> void: g.ruuvi = 2; g._phi = g.VETO_LOPPU],
		["ovi_auki", g.KOKEILU, func() -> void: g._vaihe_t = 1.0], ["ovi_kiinni", g.KOKEILU, func() -> void: g._vaihe_t = 1.0; g.auki = 0.0]]
	for t: Array in tilat:
		_otila(t[1], t[2])
		await _asento(t[0])
		await _snap("k_%s_1peli" % t[0])
		await _kulmat(t[0], g._kohde())


func _opelaa(kuvat: bool) -> void:
	var t0: float = g._t
	var n := [0]
	var ok: bool = await Auto.ovi(g, func(nimi: String) -> void:
		if kuvat:
			await _snap("%02d_%s" % [n[0], nimi])
			n[0] += 1)
	_ok(ok, "ovi korjattu: %.0f s, iskuja %d, pyörähtäneitä kierteitä %d" % [g._t - t0, g.iskuja, g.pyorahti])
	await Auto.odota(g, 1.6)
	if kuvat:
		await _snap("90_valmis")
	var loppui := [false]
	g.finished.connect(func() -> void: loppui[0] = true)
	if not kuvat:
		await Auto.odota(g, 2.5)
	g._action()
	await _frames(3)
	_ok(loppui[0], "peli sulkeutuu napista")


# --- Virheet ja kesken jättäminen -------------------------------------------------------------------------------------

func _odota_ehto(ehto: Callable, s := 6.0) -> bool:
	var t0: float = g._t
	while is_instance_valid(g) and not g._done and g._t - t0 < s:
		if ehto.call():
			return true
		await get_tree().process_frame
	return ehto.call()


func _rvirheet() -> void:
	for i in 3:
		await _odota_ehto(func() -> bool: return g._lyo < 0.0 and g._esiin > 0.95)
		g._action()
		await _frames(2)
		g._action()  # tuplapainallus kesken iskun ei saa laskea toista osumaa
	_ok(await _odota_ehto(func() -> bool: return g.vaihe == g.OLJY), "salpa aukeaa kolmella iskulla, tuplapainallus ei haittaa")
	# Öljyä luukun keskelle: tapit eivät saa öljyä.
	var a: Vector2 = g._aim_to(Vector3(0.0, g.LUUKUN_Y + 0.05, -0.04))
	g._yaw = a.x
	g._pitch = a.y
	await _odota_ehto(func() -> bool: return g._esiin > 0.95 and g._katse_t >= 1.0, 4.0)
	await Auto.odota(g, 0.8)  # silmä asettuu
	a = g._aim_to(Vector3(0.0, g.LUUKUN_Y + 0.05, -0.04))
	g._yaw = a.x
	g._pitch = a.y
	await Auto.odota(g, 0.4)
	g.pohjassa = true
	await Auto.odota(g, 2.0)
	g.pohjassa = false
	await _snap("rvirhe_1_ohi")
	var b: Vector2 = g._aim_to(Vector3(0.0, g.LUUKUN_Y + 0.05, -0.04))
	_ok(absf(b.x - a.x) < 0.1 and absf(b.y - a.y) < 0.1, "tähtäys ei karkaa kannun mukana: %.2f / %.2f rad" % [b.x - a.x, b.y - a.y])
	_ok(g.hukka > 0 and g.oljy[0] == 0 and g.oljy[1] == 0 and g.vaihe == g.OLJY, "ohi tiputettu öljy: hukkaan %d, tapeissa %s" % [g.hukka, g.oljy])
	# Nykiminen vastatahtiin: luukku ei irtoa.
	g.oljy = [g.TIPPOJA, g.TIPPOJA]
	_ok(await _odota_ehto(func() -> bool: return g.vaihe == g.NYKI and g._esiin > 0.95), "öljyn jälkeen nyitään")
	g._action()
	for i in 8:
		await _odota_ehto(func() -> bool: return g._v < 0.0 and g._nykays < 0.1, 1.5)
		g._action()
	await _snap("rvirhe_2_vastatahti")
	_ok(g.vaihe == g.NYKI and g.irti < 0.3 and g.hutit >= 5, "vastatahtiin nykien ei aukea: irti %.2f, huteja %d" % [g.irti, g.hutit])
	# Kesken jättäminen palauttaa luukun.
	g._quit()
	await _frames(4)
	_ok(m.rappana.luukku.rotation.length() < 0.001 and m.rappana.nappula.rotation.length() < 0.001, "kesken jätetty: luukku ja salpa kiinni")
	var ennen: Transform3D = m.rappana.keppi.transform
	Saunaovi.aseta_keppi(m.rappana, false)
	_ok(ennen.is_equal_approx(m.rappana.keppi.transform), "kesken jätetty: keppi naulassa")
	await _rappana_peli()
	g.set_process(true)
	_ok(await Auto.rappana(g), "uusi yritys kesken jättämisen jälkeen menee loppuun")
	await _snap("rvirhe_3_uusi")


func _lyo_kiilaa(voima: float) -> void:
	await _odota_ehto(func() -> bool: return g._lyo < 0.0 and g._katse_t >= 1.0 and g._esiin > 0.95)
	g.pohjassa = true
	await _odota_ehto(func() -> bool: return g._voima >= voima, 2.0)
	g.pohjassa = false
	await _odota_ehto(func() -> bool: return g._lyo < 0.0 and g._voima < 0.0, 2.0)


func _ovirheet() -> void:
	# Napautus ilman nostoa liikuttaa kiilaa vain vähän.
	await _odota_ehto(func() -> bool: return g._katse_t >= 1.0 and g._esiin > 0.95)
	var s0: float = g.syvyys
	await _lyo_kiilaa(0.02)
	_ok(g.syvyys - s0 < 0.005 and g.syvyys > s0, "kevyt napautus: kiila %.1f mm" % ((g.syvyys - s0) * 1000.0))
	# Täysiä iskuja, kunnes yli.
	for i in 12:
		await _lyo_kiilaa(1.0)
		if g.kallistus(g.syvyys) < -g.SUORASSA or g.vaihe != g.KIILA:
			break
	await _snap("ovirhe_1_yli")
	_ok(g.vaihe == g.KIILA and g.kallistus(g.syvyys) < -g.SUORASSA, "yli lyöty: kallistus %.4f, vaihe %d" % [g.kallistus(g.syvyys), g.vaihe])
	await Auto.odota(g, 1.2)
	_ok(g.vaihe == g.KIILA, "yli lyöty ovi ei kelpaa suoraksi")
	for i in 6:
		if absf(g.kallistus(g.syvyys)) < g.SUORASSA:
			break
		g._alt_action()
		await Auto.odota(g, 0.2)
	_ok(await _odota_ehto(func() -> bool: return g.vaihe == g.RUUVIT), "kiilaa löysäämällä suoraan")
	# Ruuvia väkisin.
	await _odota_ehto(func() -> bool: return g._katse_t >= 1.0 and g._esiin > 0.95)
	for i in 12:
		g.pohjassa = true
		await _odota_ehto(func() -> bool: return g._phi <= g.VETO_LOPPU + 0.01 or g.pyorahti > 0, 4.0)
		if g.pyorahti > 0:
			break
		if g.kireys[0] < g.KIREYS.x:  # vihreän alle jäänyt veto ei kiinnitä: varsi palaa ja vedetään lisää
			g.pohjassa = false
			await _odota_ehto(func() -> bool: return g._phi >= g.VETO_ALKU - 0.01, 3.0)
			_ok(not g.kiinni[0], "kesken kiristetty ruuvi (kireys %.2f) ei ole kiinni" % g.kireys[0])
		else:
			break
	if g.pyorahti == 0:  # vihreälle asti mutta varsi alhaalla: ei voi kiristää yli ilman uutta vetoa
		g.kireys[0] = 0.97
		g._phi = 0.6
		await _odota_ehto(func() -> bool: return g.pyorahti > 0, 2.0)
	await _snap("ovirhe_2_pyorahti")
	_ok(g.pyorahti == 1 and not g.kiinni[0], "väkisin: kierre pyörähti %d kertaa, ruuvi irti" % g.pyorahti)
	g.pohjassa = false
	await _frames(3)
	# Kesken: ovi takaisin roikkumaan, ruuvit pois, vatupassi pois ovesta.
	var passi: Node3D = g._passi
	g._quit()
	await _frames(4)
	_ok(absf(m.ovi.vino.rotation.z - Saunaovi.VINO) < 0.0001 and not m.ovi.ruuvit[0].visible and not is_instance_valid(passi), "kesken jätetty: ovi roikkuu, ruuvit ja vatupassi pois")
	await _ovi_peli()
	g.set_process(true)
	_ok(await Auto.ovi(g), "uusi yritys kesken jättämisen jälkeen menee loppuun")
	_ok(absf(m.ovi.vino.rotation.z) < 0.0001 and absf(m.ovi.sarana.rotation.y) < 0.001 and m.ovi.ruuvit[2].visible, "ovi suorassa ja kiinni, ruuvit paikoillaan")
	await _snap("ovirhe_3_uusi")
