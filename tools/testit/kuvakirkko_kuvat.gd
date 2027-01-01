extends Node3D
## Paltaniemen kuvakirkko sisältä (scripts/kuvakirkon_holvi.gd) ja maalausten etsintä kiikarilla (scripts/kuvakirkko_game.gd) ilman koko maailmaa.
## aja.sh tscn tools/testit/kuvakirkko_kuvat.tscn -- --osa=malli
##   malli: sali kävelynäkymässä ja sisältä joka suunnasta, maalaukset lähikuvina.
##   haekiikari, haeesite: käsien otteiden haku (kuvakirkko_game.gd KIIKARI_OTE, OTTEET).
##   kiinteat: suntion läpimenot (Asento.solids) levossa ja taskulamppu kädessä joka vihjeen suuntaan.
##   haevakaa: kyynärpään vihje, jota nivelkorjaus ei joudu kiertämään: --kasi=_l (esite) tai _r (kiikari).
##   video: peli kuin pelaajan käsissä (--video): katse liukuu, kaikki kuusi etsitään, yksi harha ja taskulamppu.
##   vaiheet: peli aloituksesta loppuun ja käsien, suntion ja esineiden mittaus joka ruudulla.

const B := preload("res://scripts/build.gd")
const Retki := preload("res://scripts/retki_paltaniemi.gd")
const Peli := preload("res://scripts/kuvakirkko_game.gd")
const Kiikari := preload("res://scripts/kiikari.gd")
const Pose := preload("res://scripts/pose.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Mitat := preload("res://tools/testit/kasi_mitat.gd")
const Holvi := preload("res://scripts/kuvakirkon_holvi.gd")

var out := "user://kuvakirkko"
var vikoja := 0
var cam: Camera3D
var sali: Node3D
var g: Node3D
var clock_min := 12.0 * 60.0  # retki_paltaniemi.gd lukee kellon isännältään


func _ok(cond: bool, t: String) -> void:
	print(("KG OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(nimi: String) -> void:
	if _arg("--kuvat", "1") == "1":
		await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join("kk_%s.png" % nimi))


func _arg(nimi: String, oletus: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(nimi + "="):
			return a.trim_prefix(nimi + "=")
	return oletus


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_sali()
	await _frames(10)
	match _arg("--osa", "malli"):
		"malli":
			await _mallit()
		"haekiikari":
			await _hae_kiikari()
		"haealhaalla":
			await _hae_alhaalla()
		"haeesite":
			await _hae_esite()
		"kiinteat":
			await _kiinteat()
		"haevakaa":
			await _hae_vakaa()
		"video":
			await _video()
		"oikea":  # hiiren oikea nappi nostaa kiikarin, ja ohjerivi näyttää sen
			_peli()
			g.testi_zoom = -1
			await _frames(30)
			await _snap("ohjerivi")
			if not await load("res://tools/testit/ohjerivi.gd").oikea_nostaa(self, g):
				vikoja += 1
				print("TESTI VIKA hiiren oikea nappi ei nosta kiikarin")
		"vaiheet":
			await _vaiheet()
	print("KG valmis, vikoja %d, kuvat %s" % [vikoja, out])
	get_tree().quit()


## Taivas, hajavalo ja aurinko kuten pelissä klo 12 (main.gd _setup_environment, _day_rhythm).
func _sali() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sm := B.shader_mat("res://shaders/sky.gdshader").duplicate() as ShaderMaterial
	sm.set_shader_parameter("top_color", Color(0.22, 0.42, 0.78))
	sm.set_shader_parameter("horizon_color", Color(0.8, 0.85, 0.9))
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.85
	env.ambient_light_energy = 1.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 1.8
	env.ssil_enabled = true
	env.ssil_intensity = 0.6
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.1
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-54, 100, 0)
	l.light_color = Color(1.0, 0.93, 0.82)
	l.light_energy = 1.35
	l.shadow_enabled = true
	l.directional_shadow_max_distance = 60.0
	add_child(l)
	sali = Retki.new()
	sali.position = Vector3(0, 0, -8000)
	add_child(sali)
	sali.enter()
	cam = Camera3D.new()
	cam.near = 0.05
	add_child(cam)


## Kuva salin kehyksessä.
func _kuva(nimi: String, silma: Vector3, kohde: Vector3, fov := 70.0) -> void:
	cam.fov = fov
	cam.current = true
	cam.look_at_from_position(sali.to_global(silma), sali.to_global(kohde))
	await _frames(3)
	await _snap(nimi)


func _mallit() -> void:
	sali.walker.position = Vector3(0, 0, 0.6)
	await _frames(20)
	await _snap("kavely")
	sali.walker.position = Vector3(0, 0, -3.0)
	await _frames(20)
	await _snap("kavely_alttari")
	sali.walker.visible = false
	var t0 := Time.get_ticks_usec()
	sali.sisalta(true)
	print("KG holvi rakennettu %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	await _kuva("sisalta_alttari", Vector3(0, 1.65, 4.8), Vector3(0, 3.1, -5.8), 75.0)
	await _kuva("sisalta_ovi", Vector3(0, 1.65, -2.6), Vector3(0, 3.9, 6.0), 70.0)
	await _kuva("vasen", Vector3(0.5, 1.65, 0.0), Vector3(-7.0, 4.6, 0.0), 80.0)
	await _kuva("oikea", Vector3(-0.5, 1.65, 0.0), Vector3(7.0, 4.6, 0.0), 80.0)
	await _kuva("katto", Vector3(0, 1.65, 0.6), Vector3(0, 7.4, 0.0), 80.0)
	await _kuva("kruunu", Vector3(0, 1.65, -0.8), Vector3(0, 3.4, -3.1), 35.0)
	for id: String in Holvi.MAALAUKSET:
		var p: Vector3 = Holvi.kohta(id, Vector2(0.5, 0.5))[0]
		await _kuva("maalaus_" + id, Vector3(clampf(p.x, -0.6, 0.6), 1.65, clampf(p.z, -3.6, 1.2 if id == "tuomio" else 4.6)), p, 32.0)
	sali.sisalta(false)
	await _frames(3)


# --- Otteiden haku ----------------------------------------------------------------------------------------------------------

func _peli(loydetyt := []) -> void:
	sali.walker.visible = false
	cam.current = false
	g = Peli.new()
	g.sali = sali
	g.found = loydetyt
	g.testi_zoom = 0
	var t1 := Time.get_ticks_usec()
	sali.sisalta(true)  # pelissä tehty jo saapuessa (retki_paltaniemi.gd enter)
	sali.sisalta(false)
	print("KG holvin rakennus %.0f ms" % ((Time.get_ticks_usec() - t1) / 1000.0))
	var t0 := Time.get_ticks_usec()
	sali.add_child(g)
	print("KG pelin avaus %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))


func _asetu(kallistus: float, zoom: float) -> void:
	if _esiteote.is_empty():
		_esiteote = g._ote("esite", "_l")
	g._pitch = kallistus
	g._zoom = zoom
	g._t = 0.0
	g._update_camera(0.0)
	g._kadet_lisa({}, 0.0)


## Kiikarin asennot: alhaalla eri katseilla, matkalla ja silmillä.
const KIIKARIN_ASENNOT := [[-0.62, 0.0], [0.0, 0.0], [0.9, 0.0], [0.2, 0.25], [0.8, 0.25], [0.2, 0.45], [0.8, 0.45], [0.2, 0.7], [0.9, 0.7]]


func _hae_kiikari() -> void:
	_peli()
	await _frames(4)
	g.set_process(false)
	var tulokset := []
	for ky: Vector3 in [Vector3(0.6, -0.8, 0.2), Vector3(0.9, -0.4, 0.2), Vector3(1, 0.1, 0.1), Vector3(0.9, -0.2, 0.6), Vector3(0.5, -0.9, -0.2)]:
		for i in 24:
			for vi: float in [0.0, 0.3]:
				var o: Dictionary = g._omat.ote("_r", Kiikari.PUTKI_R, Vector3.ZERO, i * TAU / 24.0, ky, vi)
				var hinta := 0.0
				var pahin := 0.0
				for a: Array in KIIKARIN_ASENNOT:
					_asetu(a[0], a[1])
					var v := _virhe("_r", o, g._kiikarin_tf(a[1]) * Kiikari.PUTKI)
					if i == int(_arg("--kierto", "-1")) and vi == 0.0:
						print("KG  kyynär %s asento %s: %.2f, siirtymä %.1f mm, korjauksia %d" % [ky, a, v, g._omat.virhe("_r", [o, g._kiikarin_tf(a[1]) * Kiikari.PUTKI]) * 1000.0, g._omat.hahmo.nivel_korjaukset])
					hinta += v
					pahin = maxf(pahin, v)
				# Kämmenen puoli: sormien tyvi ulkosivulla (+X), ei putkien välissä
				var kasi: Vector3 = (Kiikari.PUTKI * (o.kasi as Transform3D)).origin
				tulokset.append([hinta, pahin, i, ky, vi, kasi])
	tulokset.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for q: Array in tulokset.slice(0, 14):
		print("KG kiikari hinta %.2f pahin %.2f kierto %d kyynär %s vinous %.1f käsi %s" % [q[0], q[1], q[2], q[3], q[4], (q[5] as Vector3).snapped(Vector3.ONE * 0.001)])
	var j := 0
	for q: Array in tulokset.filter(func(a: Array) -> bool: return a[5].x > 0.075).slice(0, 2):
		print("KG kuvattu %d: kierto %d kyynär %s vinous %.1f hinta %.2f" % [j, q[2], q[3], q[4], q[0]])
		var o: Dictionary = g._omat.ote("_r", Kiikari.PUTKI_R, Vector3.ZERO, q[2] * TAU / 24.0, q[3], q[4])
		for a: Array in [[-0.62, 0.0], [0.1, 0.0], [0.2, 0.45]]:
			_asetu(a[0], a[1])
			g._kiikari.transform = g._kiikarin_tf(a[1])
			_virhe("_r", o, g._kiikari.transform * Kiikari.PUTKI)
			g._cam.current = true
			await _frames(2)
			await _snap("kiikari_%d_%.1f_%.2f" % [j, a[0], a[1]])
		j += 1


## Kiikarin asento alhaalla valitulle otteelle: nivelten pitää riittää kaikilla katseen kallistuksilla ja nostossa.
func _hae_alhaalla() -> void:
	_peli()
	await _frames(4)
	g.set_process(false)
	var l := []
	for q: Array in [[19, Vector3(0.6, -0.8, 0.2)], [20, Vector3(0.6, -0.8, 0.2)], [20, Vector3(0.9, -0.4, 0.2)], [21, Vector3(0.6, -0.8, 0.2)], [21, Vector3(0.9, -0.4, 0.2)], [22, Vector3(0.9, -0.4, 0.2)]]:
		var o: Dictionary = g._omat.ote("_r", Kiikari.PUTKI_R, Vector3.ZERO, q[0] * TAU / 24.0, q[1], 0.0)
		for kx: float in [-0.9, -0.6, -0.3, 0.0, 0.3]:
			for ky: float in [0.1, 0.4, 0.7, 1.0, 1.3]:
				for kz: float in [-0.8, -0.4, 0.0, 0.4, 0.8]:
					g.alhaalla_kulma = Vector3(kx, ky, kz)
					var hinta := 0.0
					for a: Array in [[-0.62, 0.0], [0.0, 0.0], [0.9, 0.0], [0.2, 0.25], [0.8, 0.25], [0.8, 0.45], [0.9, 0.7]]:
						_asetu(a[0], a[1])
						hinta += _virhe("_r", o, g._kiikarin_tf(a[1]) * Kiikari.PUTKI)
						if hinta > 4.0:
							break
					l.append([hinta, q[0], q[1], g.alhaalla_kulma])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for q: Array in l.slice(0, 14):
		print("KG alhaalla %.2f kierto %d kyynär %s kulma %s" % q)
	for j in 3:
		var q: Array = l[j * 3]
		g.alhaalla_kulma = q[3]
		var o: Dictionary = g._omat.ote("_r", Kiikari.PUTKI_R, Vector3.ZERO, q[1] * TAU / 24.0, q[2], 0.0)
		for a: Array in [[-0.62, 0.0], [0.1, 0.0], [0.6, 0.35]]:
			_asetu(a[0], a[1])
			g._kiikari.transform = g._kiikarin_tf(a[1])
			_virhe("_r", o, g._kiikari.transform * Kiikari.PUTKI)
			g._cam.current = true
			await _frames(2)
			await _snap("alhaalla_%d_%.1f_%.2f" % [j, a[0], a[1]])


var _esiteote := {}


func _virhe(lr: String, o: Dictionary, tf: Transform3D) -> float:
	var h: Node3D = g._omat.hahmo
	# Toinen käsi mukana: vartalo kurottaa kummankin mukaan
	var dict := {lr: [o, tf]}
	if lr == "_l":
		dict["_r"] = [g._kiikari_ote, g._kiikarin_tf(g._zoom) * Kiikari.PUTKI]
	else:
		dict["_l"] = [_esiteote, g._esitteen_tf()]
	g._omat.paivita(g.kumarrus, dict)
	h.refresh_pose()
	var x: Transform3D = h.transform.affine_inverse() * tf * (o.kasi as Transform3D)
	var sk: Skeleton3D = h.skeleton
	var nyt: Basis = (h.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("hand" + lr))).basis.orthonormalized()
	return g._omat.virhe(lr, [o, tf]) * 25.0 + nyt.get_rotation_quaternion().angle_to(x.basis.orthonormalized().get_rotation_quaternion()) + 0.01 * float(h.nivel_korjaukset)


const KYYNARIT := [Vector3(0.9, 0.2, 0.2), Vector3(0.9, -0.3, 0.2), Vector3(0.6, -0.8, 0.2), Vector3(0.4, -0.9, 0.5), Vector3(0.9, -0.1, 0.6)]
const ESITTEEN_ASENNOT := [[-0.62, 0.0], [-0.45, 0.0], [-0.1, 0.0], [0.4, 0.0], [0.9, 0.0], [1.3, 0.0], [0.3, 0.35]]


## Käden osien läpimeno esitteestä: luun pisteet arkin kohdalla arkin molemmin puolin (pienempi puoli = läpimeno, m).
func _esitteen_lapi(lr: String) -> Array:
	var pahin := [0.0, ""]
	var inv: Transform3D = g._arkki.transform.affine_inverse()
	for luu: String in Mitat._luut(lr) + ["lowerarm" + lr]:
		var a := 0.0
		var b := 0.0
		for p: Vector3 in Pose.limb_points(g._omat.hahmo, g, [luu]):
			var q := inv * p
			if absf(q.y) < 0.105 and absf(q.z) < 0.074:
				var x: float = q.x - Peli.Esite.kaari(q.z)
				a = maxf(a, x - 0.0011)
				b = maxf(b, -x - 0.0011)
		if minf(a, b) > pahin[0]:
			pahin = [minf(a, b), luu]
	return pahin


func _hae_esite() -> void:
	_peli()
	await _frames(4)
	g.set_process(false)
	var l := []
	for ka: float in [0.0]:
		for kaanto in 1:
			for i in 24:
				for ky: Vector3 in KYYNARIT:
					var o: Dictionary = g.tee_ote("esite", float(i), kaanto, ka, ky, "_l")
					var hinta := 0.0
					for a: Array in ESITTEEN_ASENNOT:
						_asetu(a[0], a[1])
						hinta += _virhe("_l", o, g._esitteen_tf())
						if hinta > 5.0:
							break
					if hinta < 5.0:
						l.append([hinta, i, kaanto, ka, ky, 0.0, ""])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	l = l.slice(0, 40)
	for q: Array in l:
		var o: Dictionary = g.tee_ote("esite", float(q[1]), q[2], q[3], q[4], "_l")
		for a: Array in [[-0.62, 0.0], [0.4, 0.0]]:
			_asetu(a[0], a[1])
			g._arkki.transform = g._esitteen_tf()
			_virhe("_l", o, g._esitteen_tf())
			var m := _esitteen_lapi("_l")
			if m[0] > q[5]:
				q[5] = m[0]
				q[6] = m[1]
		q[0] += float(q[5]) * 60.0
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for q: Array in l.slice(0, 10):
		print("KG esite hinta %.2f kierto %d kääntö %d kallistus %.1f kyynär %s läpi %.1f mm %s" % [q[0], q[1], q[2], q[3], q[4], q[5] * 1000.0, q[6]])
	for j in mini(2, l.size()):
		var q: Array = l[j]
		var o: Dictionary = g.tee_ote("esite", float(q[1]), q[2], q[3], q[4], "_l")
		for a: Array in [[-0.62, 0.0], [0.1, 0.0], [0.9, 0.0]]:
			_asetu(a[0], a[1])
			g._arkki.transform = g._esitteen_tf()
			_virhe("_l", o, g._esitteen_tf())
			g._cam.current = true
			await _frames(2)
			await _snap("esite_%d_%.1f" % [j, a[0]])


# --- Vaiheet ------------------------------------------------------------------------------------------------------------------

var _mitat := {}  # tilanne -> [siirtymä mm, nivelkorjauksia, läpimeno mm]
var _tilanne := ""
var _ajat := []


func _process(_delta: float) -> void:
	if g == null or not is_instance_valid(g) or g._done or _tilanne == "" or g._omat == null or not g._omat.hahmo.visible:
		return
	var m: Array = _mitat.get_or_add(_tilanne, [0.0, 0, 0.0, ""])
	for lr: String in g._omat._tyokalut:
		m[0] = maxf(m[0], g._omat.virhe(lr, g._omat._tyokalut[lr]) * 1000.0)
	m[1] = maxi(m[1], int(g._omat.hahmo.nivel_korjaukset))
	if g._arkki.visible and g._omat._tyokalut.has("_l"):
		var l := _esitteen_lapi("_l")
		if l[0] > 0.002 and _arg("--loki", "") != "":
			print("KG  läpi %.1f %s: %s t %.2f kallistus %.2f zoom %.2f kumarrus %.2f siirto %s korjauksia %d vasen %.0f° oikea %.0f°" % [l[0] * 1000.0, l[1], _tilanne, g._t, g._pitch, g._zoom, g.kumarrus, g._omat.siirto.snapped(Vector3.ONE * 0.01),
				g._omat.hahmo.nivel_korjaukset, _korjauskierto("_l", g.OTTEET.esite[5]), _korjauskierto("_r", g.KIIKARI_OTE[1])])
		if l[0] * 1000.0 > m[2]:
			m[2] = l[0] * 1000.0
			m[3] = l[1]


func _odota(s: float) -> void:
	var t0: float = g._t
	while is_instance_valid(g) and g._t - t0 < s:
		await get_tree().process_frame


## Pelaaja seisomaan pisteeseen (x, z) ja katse kohteeseen uv maalauksessa id.
func _katso(id: String, uv: Vector2, x: float, z: float) -> void:
	g.eye = Vector3(x, g.SILMA, z)
	g._update_camera(0.0)
	g.katso(Holvi.kohta(id, uv)[0])


## Suntio läheltä sivulta ja edestä pelin kuluessa.
func _suntio_kuva(nimi: String, suunta: Vector3) -> void:
	var p: Vector3 = sali._verger.position + Vector3(0, 1.35, 0)
	cam.fov = 42.0
	cam.look_at_from_position(sali.to_global(p + suunta), sali.to_global(p))
	cam.current = true
	g._layer.visible = false
	g._omat.hahmo.visible = false
	await _frames(1)
	await _snap(nimi)
	g._layer.visible = true
	g._cam.current = true


const PAIKAT := {"kala": Vector2(0, 0.6), "lohikaarme": Vector2(0, 0.6), "riikinkukko": Vector2(0.5, -3.2), "kaarme": Vector2(0.4, 3.6), "kukko": Vector2(-0.4, 3.6), "kenka": Vector2(-0.6, 0.0)}


func _vaiheet() -> void:
	var loppui := [0]
	var loydot := []
	_peli()
	g.finished.connect(func() -> void: loppui[0] += 1)
	g.item_found.connect(func(id: String) -> void: loydot.append(id))
	_ok(sali._aito.visible and not sali._leikattu.visible, "pelissä kirkko on ehjä")
	_tilanne = "alku"
	await _odota(1.8)
	await _snap("01_alku")
	_ok(g._huutelu.teksti != "", "suntio aloittaa puheella: %s" % g._huutelu.teksti)
	# Kävely ovelle päin ja takaisin; kulku pysyy käytävällä
	_tilanne = "kavely"
	g._yaw = 0.35
	g._pitch = 0.1
	g.testi_kavely = Vector2(0, 1)
	await _odota(1.0)
	await _snap("02_kavely")
	await _odota(4.0)
	g.testi_kavely = Vector2.ZERO
	_ok(absf(g.eye.x) <= 6.9 and g.eye.z < 5.4, "kävely pysyy käytävillä (%.2f, %.2f)" % [g.eye.x, g.eye.z])
	# Esite luettavana ja katse kattoon
	g.eye = Vector3(0, g.SILMA, 0.6)
	_tilanne = "esite"
	g._pitch = -0.62
	await _odota(0.6)
	await _snap("03_esite")
	_tilanne = "katto"
	g._pitch = 1.25
	await _odota(0.6)
	await _snap("04_katto")
	# Ilman kiikaria ei voi merkitä
	g._action()
	_ok(g.huteja == 0 and g._viesti != "", "ilman kiikaria merkintä neuvoo: %s" % g._viesti)
	# Kiikari silmille
	_katso("tuomio", Vector2(0.5, 0.7), 0, 0.6)
	_tilanne = "nosto"
	await _odota(0.4)
	g.testi_zoom = 1
	while g._zoom < 0.24:
		await get_tree().process_frame
	await _snap("05_nosto_a")
	while g._zoom < 0.42:
		await get_tree().process_frame
	await _snap("06_nosto_b")
	await _odota(0.5)
	await _snap("07_malja")
	g._action()
	await _odota(0.4)
	_ok(g._huutelu.teksti.begins_with("Malja"), "väärä kohde: suntio tunnistaa: %s" % g._huutelu.teksti)
	await _snap("08_harha")
	_katso("tuomio", Vector2(0.5, 1.6), 0, 0.6)
	await _odota(0.3)
	g._action()
	_ok(g.found.is_empty() and g.huteja == 2, "tyhjä seinä ei ole löytö (huteja %d): %s" % [g.huteja, g._huutelu.teksti])
	# Ensimmäinen löytö
	_katso("tuomio", g.KOHTEET.kala.uv, 0, 0.6)
	await _odota(0.4)
	await _snap("09_kala")
	g._action()
	await _odota(0.35)
	await _snap("10_loyto")
	_ok(g.found == ["kala"] and loydot == ["kala"], "kala löytyi")
	g._action()
	_ok(g.found.size() == 1, "samaa ei lasketa kahdesti")
	_tilanne = "lasku"
	g.testi_zoom = 0
	await _odota(0.8)
	_tilanne = "esite"
	g._pitch = -0.62
	await _odota(0.5)
	await _snap("11_ympyra")
	# Vihjeet: maalaus, kohta ja taskulamppu
	_tilanne = "vihje"
	g._pitch = 0.6
	g._yaw = PI - 0.6
	for i in 3:
		g._vihje()
		print("KG vihje %d (%s): %s" % [i + 1, g._vihje_id, g._huutelu.teksti])
		await _odota(1.5)
	g.eye = Vector3(-0.3, g.SILMA, -0.4)
	var kohde: Vector3 = Holvi.kohta(g.KOHTEET[g._vihje_id].kuva, g.KOHTEET[g._vihje_id].uv)[0]
	g.katso(kohde)
	await _odota(0.5)
	await _snap("12_valo")
	_ok(g._keila.light_energy > 0.0 and g._lamppu.visible, "taskulamppu palaa kohteessa %s" % g._vihje_id)
	_suntion_mitat()
	await _suntio_kuva("13_suntio_edesta", Vector3(0.9, 0.1, 1.5))
	await _suntio_kuva("14_suntio_sivulta", Vector3(1.7, 0.2, -0.2))
	await _suntio_kuva("15_suntio_kasi", Vector3(0.75, 0.55, 0.35))
	# Loput
	_tilanne = "etsinta"
	g.testi_zoom = 1
	var n := 16
	for id: String in g.KOHTEET:
		if id in g.found:
			continue
		var q: Dictionary = g.KOHTEET[id]
		_katso(q.kuva, q.uv, PAIKAT[id].x, PAIKAT[id].y)
		await _odota(0.6)
		await _snap("%d_%s" % [n, id])
		n += 1
		g._action()
		await _odota(0.2)
		_ok(id in g.found, "%s löytyi" % id)
	_ok(g.kaikki() and g._end_t > 0.0, "kaikki löytyi, loppu alkaa")
	g.testi_zoom = 0
	await _odota(2.2)
	await _snap("%d_loppu" % n)
	for i in 600:
		if loppui[0] > 0:
			break
		await get_tree().process_frame
	_tilanne = ""
	_ok(loppui[0] == 1, "peli päättyi kerran")
	await _frames(3)
	_ok(sali._leikattu.visible and not sali._aito.visible, "sali palasi kävelynäkymään")
	for k: String in _mitat:
		print("KG mitat %-8s siirtymä %.1f mm, nivelkorjauksia %d, esite läpi %.1f mm %s" % ([k] + _mitat[k]))


## Suntion käsi ja lamppu: ote osuu, eikä lamppu mene pään tai vartalon sisään.
func _suntion_mitat() -> void:
	var o: Node3D = sali._verger
	var kasi: Vector3 = o.transform * o.bone_position("hand_r")
	print("KG suntion käsi %s, lamppu %s, etäisyys %.0f mm, nivelkorjauksia %d" % [kasi.snapped(Vector3.ONE * 0.01), g._lamppu.position.snapped(Vector3.ONE * 0.01), kasi.distance_to(g._lamppu.position) * 1000.0, o.nivel_korjaukset])
	var suunta: Vector3 = g._lamppu.transform.basis.y
	var kohti: Vector3 = (g._valon_kohde - g._lamppu.position).normalized()
	_ok(suunta.angle_to(kohti) < 0.25, "lamppu osoittaa kohteeseen (poikkeama %.0f°)" % rad_to_deg(suunta.angle_to(kohti)))


func _kiinteat() -> void:
	_peli()
	await _odota(0.5)
	var o: Node3D = sali._verger
	_ok(Asento.solids(o, sali, 1.6) == 0, "suntio levossa ei mene kappaleiden läpi")
	for id: String in g.KOHTEET:
		g._vihje_id = id
		g._valo_t = 9.0
		g._hiljaa = 0.0
		await _odota(2.6)
		var suunta: Vector3 = g._lamppu.transform.basis.y
		var kohti: Vector3 = (g._valon_kohde - g._lamppu.position).normalized()
		_ok(Asento.solids(o, sali, 1.6) == 0, "%s: suntio ja lamppu eivät mene kappaleiden läpi" % id)
		_ok(suunta.angle_to(kohti) < 0.3, "%s: lamppu osoittaa kohteeseen (%.0f°), nivelkorjauksia %d" % [id, rad_to_deg(suunta.angle_to(kohti)), o.nivel_korjaukset])
		var e: Vector3 = o.transform.basis * Vector3(0, 0, -1)
		var s: Vector3 = o.transform.basis * Vector3(1, 0, 0)
		await _suntio_kuva("kiinteat_" + id, e * 1.35 + s * 0.8 + Vector3(0, 0.15, 0))


## Kyynärpään kierto vihjeestä nivelkorjauksen jälkeen (astetta).
func _korjauskierto(lr: String, ky: Vector3) -> float:
	var h: Node3D = g._omat.hahmo
	var sk: Skeleton3D = h.skeleton
	var m: Transform3D = h.transform * h.model.transform * sk.transform
	var olka: Vector3 = m * sk.get_bone_global_pose(sk.find_bone("upperarm" + lr)).origin
	var kp: Vector3 = m * sk.get_bone_global_pose(sk.find_bone("lowerarm" + lr)).origin
	var kasi: Vector3 = m * sk.get_bone_global_pose(sk.find_bone("hand" + lr)).origin
	var ak := (kasi - olka).normalized()
	return rad_to_deg((kp - olka).slide(ak).angle_to((g._omat._kyynarpaa(lr, kasi, ky) - olka).slide(ak)))


func _hae_vakaa() -> void:
	_peli()
	await _frames(4)
	g.set_process(false)
	var lr := _arg("--kasi", "_l")
	var l := []
	var kierrot: Array = [16.5, 17.0, 17.5, 18.0, 18.5, 19.0] if lr == "_l" else [19.0, 20.0, 21.0, 22.0]
	for ki: float in kierrot:
		for i in range(-4, 5):
			for j in 9:
				var ky := Vector3(cos(i * PI / 9.0) * cos((j - 3) * PI / 9.0), sin(i * PI / 9.0), cos(i * PI / 9.0) * sin((j - 3) * PI / 9.0))
				var o: Dictionary = g.tee_ote("esite", ki, -1, NAN, ky, "_l") if lr == "_l" else g._omat.ote("_r", Kiikari.PUTKI_R, Vector3.ZERO, ki * TAU / 24.0, ky, 0.0)
				var summa := 0.0
				var pahin := 0.0
				var virhe := 0.0
				var lapi := 0.0
				for a: Array in ([[-0.62, 0.0], [-0.3, 0.0], [0.0, 0.0], [0.4, 0.0], [0.8, 0.0], [1.3, 0.0]] if lr == "_l" else [[-0.62, 0.0], [-0.3, 0.0], [0.0, 0.0], [0.5, 0.0], [1.2, 0.0], [0.2, 0.2], [0.8, 0.2], [0.8, 0.4]]):
					_asetu(a[0], a[1])
					virhe += _virhe(lr, o, g._esitteen_tf() if lr == "_l" else g._kiikarin_tf(a[1]) * Kiikari.PUTKI)
					var k := _korjauskierto(lr, ky)
					summa += k
					pahin = maxf(pahin, k)
					if lr == "_l" and a[0] in [-0.62, 0.0] and summa <= 200.0:
						g._arkki.transform = g._esitteen_tf()
						lapi = maxf(lapi, _esitteen_lapi("_l")[0] * 1000.0)
					if summa > 200.0:
						break
				if summa <= 200.0:
					l.append([summa + virhe * 20.0 + lapi * 10.0, ki, ky.snapped(Vector3.ONE * 0.01), summa, pahin, virhe, lapi])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for q: Array in l.slice(0, 12):
		print("KG vakaa %s hinta %.1f kierto %d kyynär %s korjaus yht. %.0f°, pahin %.0f°, virhe %.2f, läpi %.1f mm" % ([lr] + q))


# --- Video --------------------------------------------------------------------------------------------------------------------

## Katse liukuu kohteeseen (yaw, pitch) ajassa s; kohde pisteenä tai kulmana.
func _liuku(kohde: Vector3, s: float) -> void:
	var a: float = g._yaw
	var b: float = g._pitch
	var t0: float = g._t
	while is_instance_valid(g) and g._t - t0 < s:
		var u := smoothstep(0.0, 1.0, (g._t - t0) / s)
		var k: Vector2 = g._aim_to(kohde)
		g._yaw = lerp_angle(a, k.x, u)
		g._pitch = lerpf(b, k.y, u)
		await get_tree().process_frame


func _kulma(yaw: float, pitch: float, s: float) -> void:
	var e: Vector3 = g.eye
	await _liuku(e + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * 5.0, s)


func _kavele(x: float, z: float) -> void:
	while is_instance_valid(g):
		var d := Vector2(x - g.eye.x, z - g.eye.z)
		if d.length() < 0.12:
			break
		d = d.normalized()
		var eteen := Vector2(sin(g._yaw), cos(g._yaw))
		g.testi_kavely = Vector2(d.dot(Vector2(-eteen.y, eteen.x)), d.dot(eteen))
		await get_tree().process_frame
	g.testi_kavely = Vector2.ZERO


## Kiikari silmille, haku kohteen vierestä kohteeseen ja merkintä.
func _poimi(kuva: String, uv: Vector2, vierus: Vector2) -> void:
	await _liuku(Holvi.kohta(kuva, uv + vierus)[0], 0.7)
	g.testi_zoom = 1
	await _odota(0.7)
	await _liuku(Holvi.kohta(kuva, uv)[0], 0.9)
	await _odota(0.35)
	g._action()
	await _odota(1.9)


func _video() -> void:
	_peli()
	await _odota(3.0)
	await _kulma(g._yaw + 0.15, -0.60, 0.9)
	await _odota(1.4)
	await _poimi("paratiisi", Vector2(0.255, 0.575), Vector2(0.3, 0.1))
	await _poimi("paratiisi", g.KOHTEET.riikinkukko.uv, Vector2(-0.02, -0.15))
	g.testi_zoom = 0
	await _odota(0.7)
	await _kulma(0.0, 0.15, 1.3)
	await _kavele(0.0, 0.4)
	await _poimi("tuomio", g.KOHTEET.kala.uv, Vector2(-0.12, 0.04))
	g.testi_zoom = 0
	await _odota(0.5)
	g._vihje_id = "lohikaarme"
	g._vihje_taso = 2
	g._vihje()
	await _liuku(sali._verger.position + Vector3(0, 1.2, 0), 1.0)
	await _odota(1.6)
	await _poimi("tuomio", g.KOHTEET.lohikaarme.uv, Vector2(-0.15, -0.1))
	g.testi_zoom = 0
	await _odota(0.4)
	await _kulma(0.3, -0.60, 0.8)
	await _odota(1.2)
	await _kavele(-0.4, 3.4)
	for id: String in ["kukko", "kaarme"]:
		await _poimi(g.KOHTEET[id].kuva, g.KOHTEET[id].uv, Vector2(0.12, 0.12) if id == "kukko" else Vector2(-0.15, -0.1))
		g.testi_zoom = 0
		await _odota(0.5)
	await _kulma(PI, 0.35, 1.0)
	await _kavele(-0.5, 0.2)
	await _poimi("pensas", g.KOHTEET.kenka.uv, Vector2(-0.1, -0.2))
	g.testi_zoom = 0
	while is_instance_valid(g) and not g._done:
		await get_tree().process_frame
	await _frames(20)
