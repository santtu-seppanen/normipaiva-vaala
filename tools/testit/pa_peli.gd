extends Node3D
## Santun keikkakamat ja PA-peli (scripts/keikkakamat.gd, scripts/pa_game.gd) ilman koko pihaa.
## aja.sh tscn tools/testit/pa_peli.tscn -- --osa=malli
##   malli: laitteet, liittimet ja pistokkeet läheltä studiovalossa.
##   peli: botti pelaa pelin tähtäämällä ja klikkaamalla; kuvat jokaisesta liittimestä. --kuvat=0: ei kuvia (video).
##   viat: väärä liitin, johto pois, irrotus, paukahdus, kierto ja häviö.   kesken: lopetus kesken ja jatko samoista johdoista.
##   yksin: kukaan ei ole kuulolla (kerronta laatikossa).   kytkimet: kytkimen painallus ruutu kerrallaan.
##   mahtuu: otteen haku niin, ettei käden pinta mene laitteen paneelin tai räkin kehyksen läpi.
##   lepo: ehdokkaita käden lepoasennoksi (pistoke kädessä, ruudun alareunassa).
##   hae: käden otteiden haku (kierto, kallistus, kyynärpää) liittimille.
##   tupa: valmis kytkentä tuvassa pelin asemilta ja ylhäältä; johdot eivät saa mennä kalusteiden läpi (kolmiotarkka).

const B := preload("res://scripts/build.gd")
const Kamat := preload("res://scripts/keikkakamat.gd")
const Johto := preload("res://scripts/pa_johto.gd")
const Interior := preload("res://scripts/mokki_interior.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Pose := preload("res://scripts/pose.gd")

var out := "user://pa_peli"
var vikoja := 0


func _ok(cond: bool, t: String) -> void:
	print(("KG OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(nimi: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join("pa_%s.png" % nimi))


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var osa := "malli"
	for a in args:
		if a.begins_with("--osa="):
			osa = a.trim_prefix("--osa=")
	match osa:
		"malli":
			await _malli()
		"tupa":
			await _tupa()
		"hae":
			await _hae()
		"peli":
			await _peli()
		"lepo":
			await _lepo()
		"mahtuu":
			await _mahtuu()
		"kytkimet":
			await _kytkimet()
		"viat":
			await _viat()
		"kesken":
			await _kesken()
		"yksin":
			await _yksin()
		"matka":
			await _matka()
		"vaiheet":
			await _vaiheet()
		"lepohaku":
			await _lepohaku()
	print("KG valmis, vikoja %d, kuvat %s" % [vikoja, out])
	get_tree().quit()


func _valot() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.32, 0.3, 0.27)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.9, 0.87, 0.82)
	env.environment.ambient_light_energy = 0.55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	for q: Array in [[Vector3(1.2, 2.2, 1.6), 1.6, Color(1.0, 0.92, 0.8)], [Vector3(-1.6, 1.8, 0.6), 0.8, Color(0.8, 0.88, 1.0)], [Vector3(0.4, 1.8, -1.8), 0.8, Color(1, 1, 1)]]:
		var l := OmniLight3D.new()
		l.position = q[0]
		l.light_energy = q[1]
		l.light_color = q[2]
		l.omni_range = 6.0
		l.shadow_enabled = q[1] > 1.0
		add_child(l)


func _malli() -> void:
	var t0 := Time.get_ticks_usec()
	for i in 2:
		for f: Callable in [Kamat.mikseri, Kamat.paate, Kamat.kaiutin, Kamat.mikki, Kamat.walkman, Kamat.jatkojohto, Kamat.lappu]:
			var a := Time.get_ticks_usec()
			var n: Node3D = f.call()
			var b := Time.get_ticks_usec()
			var kpl := n.find_children("*", "MeshInstance3D", true, false).size()
			Kamat.tiivista(n)
			print("KG %s: rakennus %d ms, kaikki %d ms, %d -> %d verkkoa, %d tekstiä" % [n.name, (b - a) / 1000, (Time.get_ticks_usec() - a) / 1000, kpl, n.find_children("*", "MeshInstance3D", true, false).size(),
				n.find_children("*", "Label3D", true, false).size()])
			n.free()
	print("KG yhteensä %d ms" % [(Time.get_ticks_usec() - t0) / 1000])
	_valot()
	var cam := Camera3D.new()
	cam.near = 0.01
	add_child(cam)
	cam.current = true
	var kuva := func(nimi: String, a: Vector3, kohde: Vector3, fov := 40.0) -> void:
		cam.fov = fov
		cam.position = a
		cam.look_at(kohde)
		await _frames(4)
		await _snap(nimi)
	var esilla: Array[Node3D] = []
	var esiin := func(n: Node3D, p := Vector3.ZERO) -> Node3D:
		add_child(n)
		n.position = p
		esilla.append(n)
		return n
	var pois := func() -> void:
		for n in esilla:
			n.queue_free()
		esilla.clear()
	B.mesh(self, B.boxm(Vector3(6, 0.02, 6)), Vector3(0, -0.011, 0), Color(0.5, 0.36, 0.22))
	# Mikseri virrassa ja johdot kiinni.
	var mx: Node3D = esiin.call(Kamat.tiivista(Kamat.mikseri()))
	for m: ShaderMaterial in mx.get_meta("mittarit"):
		m.set_shader_parameter("virta", 1.0)
		m.set_shader_parameter("taso", 0.72)
	Kamat.aseta_kytkin(mx.get_meta("kytkin"), 1.0, true)
	for q: Array in [[0, 0.7], [1, 0.62], [6, 0.8]]:
		Kamat.aseta_liuku(mx.get_meta("liuut")[q[0]], q[1])
	await kuva.call("mikseri", Vector3(0.12, 0.62, 0.62), Vector3(0, 0.06, 0.0))
	var portit: Dictionary = mx.get_meta("portit")
	for q: Array in [["ch1", "xlr"], ["li2", "jakki"], ["main_l", "xlr_n"], ["main_r", "xlr_n"], ["virta", "virta"]]:
		var pi := Kamat.pistoke(q[1])
		pi.transform = portit[q[0]]
		mx.add_child(pi)
	await kuva.call("mikseri_liittimet", Vector3(0.16, 0.36, 0.2), Vector3(0.06, 0.11, -0.15))
	await kuva.call("mikseri_liuut", Vector3(-0.02, 0.36, 0.42), Vector3(0.02, 0.06, 0.1))
	await kuva.call("mikseri_takaa", Vector3(-0.5, 0.45, -0.7), Vector3(0, 0.07, 0.0))
	pois.call()
	var pt: Node3D = esiin.call(Kamat.tiivista(Kamat.paate()))
	Kamat.aseta_kytkin(pt.get_meta("kytkin"), 1.0, true)
	for l: String in ["virta", "sig"]:
		(pt.get_meta("ledit")[l] as StandardMaterial3D).emission_energy_multiplier = 2.0
	await kuva.call("paate_takaa", Vector3(0.25, 0.62, 1.05), Vector3(0, 0.22, 0.1))
	portit = pt.get_meta("portit")
	for q: Array in [["in_a", "xlr"], ["out_a", "speakon"], ["virta", "virta"]]:
		var pi := Kamat.pistoke(q[1])
		pi.transform = portit[q[0]]
		pt.add_child(pi)
	await kuva.call("paate_liittimet", Vector3(0.12, 0.44, 0.72), Vector3(0.0, 0.315, 0.17))
	await kuva.call("paate_edesta", Vector3(-0.3, 0.6, -1.05), Vector3(0, 0.22, -0.1))
	pois.call()
	var ka: Node3D = esiin.call(Kamat.tiivista(Kamat.kaiutin()))
	await kuva.call("kaiutin_edesta", Vector3(0.9, 1.7, 2.2), Vector3(0, 1.05, 0), 50.0)
	await kuva.call("kaiutin_elementit", Vector3(0.35, 1.55, 1.25), Vector3(0, 1.52, 0.2), 42.0)
	var ko := Kamat.pistoke("speakon")
	ko.transform = ka.get_meta("portit")["in"]
	ka.get_meta("kotelo").add_child(ko)
	await kuva.call("kaiutin_takaa", Vector3(0.35, 1.6, -0.95), Vector3(0, 1.48, -0.2), 42.0)
	pois.call()
	esiin.call(Kamat.tiivista(Kamat.mikki()))
	await kuva.call("mikki", Vector3(0.7, 1.5, 0.9), Vector3(0, 0.95, 0), 60.0)
	await kuva.call("mikki_lahelta", Vector3(0.2, 1.47, 0.26), Vector3(0, 1.38, 0.02), 40.0)
	pois.call()
	esiin.call(Kamat.tiivista(Kamat.walkman()))
	esiin.call(Kamat.kuulokkeet(), Vector3(0.18, 0, -0.02))
	esiin.call(Kamat.tiivista(Kamat.jatkojohto()), Vector3(0, 0, -0.2))
	await kuva.call("walkman", Vector3(0.03, 0.26, 0.24), Vector3(0.02, 0.02, 0.0), 40.0)
	await kuva.call("jatkojohto", Vector3(0.1, 0.3, 0.08), Vector3(0, 0.02, -0.2), 40.0)
	pois.call()
	esiin.call(Kamat.lappu())
	await kuva.call("lappu", Vector3(0.0, 0.34, 0.1), Vector3(0, 0, 0.0), 40.0)
	pois.call()
	var lajit := ["xlr", "xlr_n", "jakki", "mini", "speakon", "virta", "schuko"]
	for i in lajit.size():
		var pi: Node3D = esiin.call(Kamat.pistoke(lajit[i]), Vector3(-0.15 + i * 0.05, 0.03, 0))
		pi.rotation = Vector3(deg_to_rad(-68.0), 0.4, 0)
	await kuva.call("pistokkeet", Vector3(0.0, 0.17, 0.33), Vector3(0, 0.045, 0), 40.0)
	pois.call()


# --- Tupa --------------------------------------------------------------------------------------------------------------

var _int: Node3D
var _cam: Camera3D


## Valaistus kuten ronttonen.gd (pelin päivä, taivas, aurinko ja SSAO).
func _tee_tupa() -> void:
	var sky := Sky.new()
	sky.sky_material = B.shader_mat("res://shaders/sky.gdshader")
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.85
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 1.8
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34, 145, 0)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	add_child(sun)
	var t0 := Time.get_ticks_msec()
	_int = Interior.new()
	add_child(_int)
	print("KG tupa rakennettu %d ms" % (Time.get_ticks_msec() - t0))
	_int.active = true
	_cam = Camera3D.new()
	_cam.near = 0.03
	add_child(_cam)
	_cam.current = true


func _tupa() -> void:
	_tee_tupa()
	var kuva := func(nimi: String, a: Vector3, kohde: Vector3, fov := 46.0) -> void:
		_cam.fov = fov
		_cam.position = a
		_cam.look_at(kohde)
		await _frames(5)
		await _snap(nimi)
	await _frames(10)
	await kuva.call("tupa_irti_mikseri", Vector3(-1.74, 1.4, 0.98), Vector3(-1.8, 0.82, 1.6))
	await kuva.call("tupa_irti_paate", Vector3(-1.0, 0.82, 1.42), Vector3(-1.0, 0.3, 2.2), 55.0)
	var v0 := vikoja
	_johtotarkistus("mikki vapaana", _int.pa_mikkijohto)
	var t0 := Time.get_ticks_msec()
	_int.set_pa(true, 0.62)
	print("KG johdot rakennettu %d ms" % (Time.get_ticks_msec() - t0))
	for tulo: String in _int.pa_johdot:
		_johtotarkistus(tulo, _int.pa_johdot[tulo])
	print("KG johtotarkistus: %d vikaa" % (vikoja - v0))
	await kuva.call("tupa_mikseri", Vector3(-1.74, 1.4, 0.98), Vector3(-1.8, 0.82, 1.6))
	await kuva.call("tupa_paate", Vector3(-1.0, 0.82, 1.42), Vector3(-1.0, 0.3, 2.2), 55.0)
	await kuva.call("tupa_vasen_takaa", Vector3(0.75, 1.3, 2.75), Vector3(0.2, 0.75, 3.3), 60.0)
	await kuva.call("tupa_oikea", Vector3(-4.0, 1.4, 1.95), Vector3(-4.95, 0.6, 3.1), 60.0)
	await kuva.call("tupa_kulma", Vector3(-0.2, 1.6, 0.6), Vector3(-1.3, 0.4, 2.2), 60.0)
	await kuva.call("tupa_yleis", Vector3(-1.6, 2.0, -1.2), Vector3(-1.8, 0.7, 2.6), 62.0)
	# Pelikamera (player_walker.gd CAM_OFFSET).
	_int.portal_extras.visible = false
	await kuva.call("tupa_pelikamera", _int.SPOTS.pa[0] + Vector3(0, 10, 5.5), _int.SPOTS.pa[0], 50.0)
	await kuva.call("tupa_ylh", Vector3(-1.9, 7.5, 2.4), Vector3(-1.9, 0, 2.3), 42.0)
	_int.set_pa(false)
	_ok(_int.pa_johdot.is_empty(), "johdot pois sammutuksen jälkeen")
	await _frames(3)


## Johdon jokainen väli huoneen kolmioita vasten: osuma = johto menee pinnan läpi. Päistä jätetään pois pistoke ja liitin.
func _johtotarkistus(nimi: String, j: Node3D) -> void:
	var pts: PackedVector3Array = j.pisteet()
	var osumat := {}
	var bb := AABB(pts[0], Vector3.ZERO)
	for p in pts:
		bb = bb.expand(p)
		if p.y < 0.0045:
			osumat["lattian alla"] = p
	bb = bb.grow(0.02)
	var verkot := []
	for mi: MeshInstance3D in _int.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.get_parent().get_script() == Johto or mi.get_parent().get_parent().get_script() == Johto:
			continue
		var maailma: AABB = mi.global_transform * mi.get_aabb()
		if maailma.intersects(bb):
			verkot.append([mi, maailma, mi.global_transform.affine_inverse()])
	for i in range(4, pts.size() - 5):
		var a := pts[i]
		var b := pts[i + 1]
		var vali := AABB(a, Vector3.ZERO).expand(b).grow(0.004)
		for v: Array in verkot:
			if not (v[1] as AABB).intersects(vali):
				continue
			var t: TriangleMesh = Asento.kolmiot((v[0] as MeshInstance3D).mesh)
			if t == null:
				continue
			var h := t.intersect_segment((v[2] as Transform3D) * a * Asento.SUURENNOS, (v[2] as Transform3D) * b * Asento.SUURENNOS)
			if not h.is_empty():
				var n := (v[0] as Node).get_path()
				osumat[str(_int.get_path_to(v[0]))] = [i, a.snapped(Vector3.ONE * 0.001), (v[1] as AABB).size.snapped(Vector3.ONE * 0.01)]
	_ok(osumat.is_empty(), "johto %s (%.2f m) ei kulje kappaleen läpi: %s" % [nimi, j.pituus(), osumat])


# --- Kädet --------------------------------------------------------------------------------------------------------------

var _g: Node3D


func _tee_peli() -> Node3D:
	_g = (load("res://scripts/pa_game.gd") as GDScript).new()
	_g.tupa = _int
	_g.level.connect(func(v: float) -> void: _int.set_pa_level(v))
	_int.add_child(_g)
	return _g


## Käden asennot: [asema, esine, esineen Transform3D] kaikille porteille, liu'uille ja kytkimille sekä lepoasento.
func _asennot() -> Array:
	var out := []
	for a in 4:
		_g._asema = a
		_g._silma = _g.ASEMAT[a].silma
		for id: String in ["spk_l", "spk_r"]:
			_g._kaanna(id, PI if id in _g.ASEMAT[a].laitteet else 0.0)
		for id: String in Johto.PORTS:
			if Johto.PORTS[id][0] in _g.ASEMAT[a].laitteet:
				for d: float in [0.0, 0.075]:
					out.append([a, Johto.PORTS[id][5], _g._portilla(id, d), id])
		for id: String in ["mix", "amp"]:
			if id in _g.ASEMAT[a].laitteet:
				var tf: Transform3D = _g._paikka(_int.pa[id].get_meta("kytkin"))
				out.append([a, "kytkin", Transform3D(tf.basis.orthonormalized(), tf * Vector3(0, 0.007, 0.004)), "kytkin " + id])
		if a == 2:
			for id: String in ["ch1", "ch2", "master"]:
				for v: float in [0.0, 1.0]:
					_g._aseta_liuku(id, v)
					var nup: Transform3D = _g._paikka(_g._liuku_solmu(id))
					out.append([a, "liuku", Transform3D(nup.basis.orthonormalized() * Basis(Vector3.RIGHT, -PI / 2.0), nup * Vector3(0, 0.0085, 0)), "%s %.0f" % [id, v]])
	return out


func _katso(asema: int, p: Vector3) -> void:
	_g._asema = asema
	_g._silma = _g.ASEMAT[asema].silma
	_g._nojaus = (p - _g._silma) * 0.13
	_g.eye = _g._silma + _g._nojaus
	var a: Vector2 = _g._aim_to(_g.ASEMAT[asema].katse)
	_g.yaw_center = a.x
	a = _g._aim_to(p)
	_g._yaw = a.x
	_g._pitch = a.y


## Paras ote (kierto, kallistus, kyynärpään suunta) kaikille asennoille yhdessä: käden virhe ja nivelrajaukset.
func _hae() -> void:
	_tee_tupa()
	_tee_peli()
	await _frames(3)
	_g.set_process(false)
	var kaikki := _asennot()
	print("KG asentoja %d" % kaikki.size())
	var h: Node3D = _g._omat.hahmo
	var tulokset := []
	var otokset := {}
	for x: Array in kaikki:  # kustakin laitteesta ja mallista muutama
		var k := "%d %s" % [x[0], x[1]]
		if not otokset.has(k):
			otokset[k] = []
		otokset[k].append(x)
	var valitut := []
	for k: String in otokset:
		var l: Array = otokset[k]
		valitut.append(l[0])
		if l.size() > 2:
			valitut.append(l[l.size() - 1])
	var t0 := Time.get_ticks_msec()
	var kyt := [Vector3(0.6, -0.8, 0.2), Vector3(1, 0.1, 0.1), Vector3(0.9, -0.4, 0.2), Vector3(0.3, -1, 0.1), Vector3(1.0, 0.6, 0.2)]
	var vaaka: bool = _arg("--suunta", "") == "vaaka"
	if vaaka:
		valitut = valitut.filter(func(x: Array) -> bool: return x[3] in ["spk_l_in", "amp_in_a", "amp_out_b", "amp_pow", "kytkin amp", "puh_out"])
	for v: Array in ([[0.0, 1], [0.0, 2], [0.0, 3], [0.4, 1], [0.4, 2], [0.4, 3], [0.8, 1], [0.8, 2]] if vaaka else [[0.0, 0], [0.4, 0], [0.8, 0]]):
		var kall: float = v[0]
		var summa := 0.0
		var rivit := []
		for x: Array in valitut:
			var avain := "%s %.1f %d" % [x[1], kall, v[1]]
			if not _raaka.has(avain):
				_raaka[avain] = _g.tee_ote(x[1], 0.0, kall, Vector3.UP, SORMET[v[1]])
				h.set_grip("_r", _raaka[avain].rots)
				h.refresh_pose()
			var pohja: Dictionary = _raaka[avain]
			_katso(x[0], (x[2] as Transform3D).origin)
			var l := []
			for ky: Vector3 in kyt:
				for i in 24:
					var kierto := i * TAU / 24.0 - (PI / 4.0 if x[1] == "schuko" else 0.0)
					var o := {"rots": pohja.rots, "kyynar": ky, "kasi": Transform3D(Basis(Vector3.BACK, kierto), Vector3.ZERO) * (pohja.kasi as Transform3D)}
					l.append([_virhe(h, o, x[2]), ky, i])
			l.sort_custom(func(m: Array, n: Array) -> bool: return m[0] < n[0])
			summa += l[0][0]
			rivit.append("KG   %d %-8s %-12s %s" % [x[0], x[1], x[3], "  ".join(range(4).map(func(q: int) -> String: return "%.2f %d/24 %s" % [l[q][0], l[q][2], l[q][1]]))])
		print("KG kallistus %.1f sormet %d: ka %.3f" % [kall, v[1], summa / valitut.size()])
		for r: String in rivit:
			print(r)
	print("KG haku %d ms, asentoja %d" % [Time.get_ticks_msec() - t0, valitut.size()])


## Etusormen ja muiden sormien koukistukset: 0 = oletus, sitten suorenevat (vaakaan työnnettävä pistoke).
const SORMET := [{},
	{"etu": [0.95, 0.5, 0.12], "muut": {"middle": [1.0, 0.7, 0.3], "ring": [1.05, 0.85, 0.4], "pinky": [1.05, 0.9, 0.4]}},
	{"etu": [0.7, 0.45, 0.12], "muut": {"middle": [0.8, 0.6, 0.3], "ring": [0.9, 0.75, 0.35], "pinky": [0.95, 0.85, 0.4]}},
	{"etu": [0.45, 0.4, 0.12], "muut": {"middle": [0.6, 0.55, 0.3], "ring": [0.75, 0.7, 0.35], "pinky": [0.85, 0.8, 0.4]}}]
var _raaka := {}


## Käden kiertymä (rad) ja siirtymä (10 x m) halutusta nivelrajauksen jälkeen, ja 0,05 jokaisesta rajauksesta.
func _virhe(h: Node3D, o: Dictionary, tf: Transform3D) -> float:
	_g._omat.paivita(_g._kumarrus(), {"_r": [o, tf]})
	h.refresh_pose()
	var halu: Transform3D = h.transform.affine_inverse() * tf * (o.kasi as Transform3D)
	var sk: Skeleton3D = h.skeleton
	var nyt: Basis = (h.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("hand_r"))).basis.orthonormalized()
	return _g._omat.virhe("_r", [o, tf]) * 10.0 + nyt.get_rotation_quaternion().angle_to(halu.basis.orthonormalized().get_rotation_quaternion()) + 0.05 * float(h.nivel_korjaukset)


func _arg(nimi: String, oletus: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(nimi + "="):
			return a.substr(nimi.length() + 1)
	return oletus


# --- Botti -------------------------------------------------------------------------------------------------------------

var _huudot: Array = []
var _n := 0
var _ote_virhe := 0.0  # käden etäisyys otteesta kytkentähetkellä (m)


## Kuva pelin omasta kamerasta.
func _otos(nimi: String) -> void:
	if _arg("--kuvat", "1") == "0":
		return
	_n += 1
	await _snap("%02d_%s" % [_n, nimi])


## Kääntää katseen pisteeseen tasaisesti kuten hiirellä.
func _tahtaa(p: Vector3, s := 0.35) -> void:
	var a0 := Vector2(_g._yaw, _g._pitch)
	var t := 0.0
	while t < s:
		await get_tree().process_frame
		t += get_process_delta_time()
		var u := smoothstep(0.0, 1.0, minf(t / s, 1.0))
		var b: Vector2 = _g._aim_to(p)
		b.x = _g._yaw + wrapf(b.x - _g._yaw, -PI, PI)
		_g._yaw = lerpf(a0.x, b.x, u)
		_g._pitch = lerpf(a0.y, b.y, u)
	await _frames(3)


func _asemalle(i: int) -> void:
	if _g._asema == i:
		return
	_g._mene(i)
	while not _g._matka.is_empty():
		await get_tree().process_frame
	await get_tree().create_timer(0.7).timeout  # kaiutin kääntyy


## Ajaa käden liikkeen loppuun tasaisin askelin (ASKEL), vaikka ruutu kestäisi kauan: muuten mittaus osuisi hitaalla koneella liikkeen
## väärään kohtaan (V-867). Hetkellä kuva_t mitataan otteen virhe ja otetaan kuva; läpimenot mitataan koko siltä ajalta, kun käsi on
## alle LAHELLA metrin päässä liittimestä (myös vetäytyessä, kun ote aukeaa).
const ASKEL := 1.0 / 60.0
const LAHELLA := 0.085


func _teko_loppuun(kuva_t := -1.0, nimi := "") -> void:
	var otettu := false
	var jaa := 0.0
	var pahin := [0, 0.0, 0.0]  # pisteitä, syvin, hetki
	_g.set_process(false)
	while not _g._teko.is_empty():
		await get_tree().process_frame
		jaa = minf(jaa + get_process_delta_time(), 1.0)
		while jaa > 0.0 and not _g._teko.is_empty():
			jaa -= ASKEL
			_g._process(ASKEL)
			if kuva_t < 0.0 or _g._teko.is_empty():
				continue
			var id: String = _g._teko.id
			var tf: Transform3D = _g._portilla(id, 0.0) if Johto.PORTS.has(id) else _g._paikka(_int.pa[id].get_meta("kytkin")).orthonormalized()
			if _g._teko.laji == "mikki":
				tf = _int.PA_MIKKI_VAPAA
			if (_g._kt as Transform3D).origin.distance_to(tf.origin) > LAHELLA:
				continue
			var laite: String = "mikki" if _g._teko.laji == "mikki" else (Johto.PORTS[id][0] if Johto.PORTS.has(id) else id)
			_g._omat.hahmo.refresh_pose()
			_syvin = 0.0
			var lapi := _sisalla(laite, tf)
			if _arg("--jalki", "") == nimi:  # liikkeen vaiheet: hetki, käden etäisyys liittimestä, otteen virhe ja läpimeno
				print("KG jälki %s t %.2f etäisyys %.0f mm, virhe %.0f mm, läpi %d, syvin %.1f mm, puristus %.2f, käsi %s, silmä %s, katse %.3f %.3f, kum %.3f, hengitys %.2f, rajattu %d" % [nimi, _g._teko.t, (_g._kt as Transform3D).origin.distance_to(tf.origin) * 1000.0,
					(_g._omat.virhe("_r", _g._omat._tyokalut["_r"]) if _g._omat._tyokalut.has("_r") else 9.0) * 1000.0, lapi, _syvin * 1000.0, _g._puristus, (_g._kt as Transform3D).origin.snapped(Vector3.ONE * 0.001), (_g._cam as Camera3D).position.snapped(Vector3.ONE * 0.001), _g._yaw, _g._pitch, _g._kum, _g._omat.hahmo.anim.current_animation_position, _g._omat.hahmo.nivel_korjaukset])
				if _g._puristus < 1.0:
					await _otos("%s_irti_%02d" % [nimi, roundi(float(_g._teko.t) * 100.0)])
			if lapi > 0 and (_syvin < pahin[1] or pahin[0] == 0):
				pahin = [lapi, _syvin, float(_g._teko.t)]
			if not otettu and float(_g._teko.t) >= kuva_t:
				otettu = true
				_ote_virhe = _g._omat.virhe("_r", _g._omat._tyokalut["_r"]) if _g._omat._tyokalut.has("_r") else 9.0
				_ok(lapi == 0 and _ote_virhe < 0.02, "käsi yltää eikä mene läpi: %s (%.0f mm, läpi %d, syvin %.1f mm)" % [nimi, _ote_virhe * 1000.0, lapi, _syvin * 1000.0])
				if _ote_virhe > 0.006:
					_erittele()
				await _otos(nimi)
	_g.set_process(true)
	if kuva_t > 0.0:
		_ok(otettu, "liike kulki mittaushetken yli: %s" % nimi)
		_ok(pahin[0] == 0, "käsi ei mene läpi koko liikkeen aikana: %s (läpi %d, syvin %.1f mm hetkellä %.2f s)" % [nimi, pahin[0], pahin[1] * 1000.0, pahin[2]])


func _asema_portille(id: String) -> int:
	for i in 4:
		if Johto.PORTS[id][0] in _g.ASEMAT[i].laitteet:
			return i
	return -1


## Tähtää porttiin ja klikkaa; kohteen pitää olla juuri se portti.
func _klikkaa(id: String, kuva_t := -1.0, nimi := "") -> void:
	await _asemalle(_asema_portille(id))
	await _tahtaa(_g._portti(id).origin)
	_ok(_g._kohde.get("id", "") == id and _g._kohde.get("laji", "") == "portti", "tähtäin osuu liittimeen %s (%s)" % [id, _g._kohde.get("id", "-")])
	if kuva_t > 0.0 and _g._held != "":
		await get_tree().create_timer(0.25).timeout
		await _otos(nimi + "_edessa")
	_g._action()
	await _teko_loppuun(kuva_t, nimi)


func _liuku(id: String, v: float) -> void:
	await _tahtaa(_g._paikka(_g._liuku_solmu(id)).origin)
	_ok(_g._kohde.get("id", "") == id, "tähtäin osuu liukuun " + id)
	_g.testi_alas = 1
	_g._action()
	for k in 200:
		await get_tree().process_frame
		var d: float = v - _g.faders[id]
		if absf(d) < 0.004:
			break
		_g._mouse_moved(Vector2(0, -clampf(d, -0.02, 0.02) / 1.9))
		if k == 8:
			await _otos("liuku_" + id)
	_g.testi_alas = 0
	await get_tree().create_timer(0.5).timeout
	_ok(absf(_g.faders[id] - v) < 0.02, "liuku %s = %.2f" % [id, _g.faders[id]])


func _kytkin(id: String) -> void:
	await _asemalle(2 if id == "mix" else 1)
	await _tahtaa(_g._paikka(_int.pa[id].get_meta("kytkin")).origin)
	_ok(_g._kohde.get("laji", "") == "kytkin", "tähtäin osuu kytkimeen " + id)
	_g._action()
	await _teko_loppuun(0.32, "kytkin_" + id)


func _peli() -> void:
	_tee_tupa()
	_tee_peli()
	_g.huuto.connect(func(nimi: String, rivi: String) -> void:
		_huudot.append([nimi, rivi])
		print("KG huuto %s: %s" % [nimi, rivi]))
	var loppu := [false]
	_g.finished.connect(func() -> void: loppu[0] = true)
	await get_tree().create_timer(1.2).timeout
	await _otos("alku")
	for q: Array in [["puh_out", "mix_li2"], ["mix_main_l", "amp_in_a"], ["mix_main_r", "amp_in_b"], ["mix_pow", "jj_1"], ["amp_pow", "jj_2"], ["amp_out_a", "spk_l_in"], ["amp_out_b", "spk_r_in"]]:
		await _klikkaa(q[0], 0.46, q[0])
		_ok(_g._held == q[0], "johto kädessä: %s" % _g._held)
		await get_tree().create_timer(0.3).timeout
		await _otos(q[0] + "_kadessa")
		await _klikkaa(q[1], 0.36, q[1])
		_ok(_g.conns.get(q[1] if Johto.PORTS[q[1]][3] == "in" else q[0], "") != "", "kytketty %s - %s" % [q[0], q[1]])
		print("KG tehtävä: " + _g._task.text)
	_ok(_g.path_ok(), "signaalitie valmis")
	await _kytkin("mix")
	await _kytkin("amp")
	_ok(_g._mix_live and _g._amp_live and _g.strikes == 0, "virrat päällä ilman paukahdusta")
	await _asemalle(2)
	await _liuku("ch2", 0.85)
	await _liuku("master", 0.62)
	await _otos("taso")
	print("KG taso %.2f, tehtävä: %s" % [_g.out_level, _g._task.text])
	var t := 0.0
	while not _g.won and t < 6.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	_ok(_g.won, "voitto")
	await get_tree().create_timer(0.8).timeout
	await _otos("loppu_a")
	await get_tree().create_timer(1.6).timeout
	await _otos("loppu_b")
	_g._action()
	await _frames(5)
	_ok(loppu[0], "peli päättyi")


func _lepo() -> void:
	_tee_tupa()
	_tee_peli()
	await _frames(3)
	_g.set_process(false)
	var h: Node3D = _g._omat.hahmo
	_katso(1, _g.ASEMAT[1].katse)
	_g._nojaus = Vector3.ZERO
	_g.eye = _g._silma
	_g._update_camera(0.0)
	var pi := Kamat.tiivista(Kamat.pistoke("speakon"))
	_int.add_child(pi)
	var n := 0
	for so: int in [0, 1]:
		for eu: Vector3 in [Vector3(0.42, 0.42, 0), Vector3(0.9, 0.5, 0), Vector3(0.3, 1.0, 0), Vector3(0.7, 1.1, 0)]:
			var tf: Transform3D = _g._cam.transform * Transform3D(Basis.from_euler(eu), Vector3(0.12, -0.12, -0.42))
			var pohja: Dictionary = _g.tee_ote("speakon", 0.0, 0.4, Vector3.UP, SORMET[so])
			h.set_grip("_r", pohja.rots)
			h.refresh_pose()
			var l := []
			for ky: Vector3 in [Vector3(0.6, -0.8, 0.2), Vector3(0.9, -0.4, 0.2)]:
				for i in 24:
					var o := {"rots": pohja.rots, "kyynar": ky, "kasi": Transform3D(Basis(Vector3.BACK, i * TAU / 24.0), Vector3.ZERO) * (pohja.kasi as Transform3D)}
					l.append([_virhe(h, o, tf), ky, i, o])
			l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
			var nahty := []
			for q: Array in l:
				if nahty.any(func(i: int) -> bool: return absi(wrapi(i - int(q[2]), -12, 12)) < 5):
					continue
				nahty.append(q[2])
				pi.transform = tf
				_g._omat.paivita(_g._kumarrus(), {"_r": [q[3], tf]})
				await _frames(3)
				n += 1
				print("KG %02d sormet %d euler %s kierto %d kyynar %s virhe %.2f" % [n, so, eu, q[2], q[1], q[0]])
				await _snap("lepo_%02d" % n)
				if nahty.size() == 2:
					break


var _syvin := 0.0


## Käden pinnan pisteet laitteen sisällä: liittimen tason takana, tai räkin kannen ja kehyksen kohdalla.
func _sisalla(laite: String, tf: Transform3D, v := 0.0) -> int:
	var n := 0
	var am: Transform3D = (_int.pa.amp as Node3D).transform.affine_inverse()
	var inv := tf.affine_inverse()
	for q: Vector3 in Pose.limb_points(_g._omat.hahmo, _int, ["hand_r", "index_01_r", "index_02_r", "index_03_r", "middle_01_r", "middle_02_r", "middle_03_r", "ring_01_r", "ring_02_r", "ring_03_r",
			"pinky_01_r", "pinky_02_r", "pinky_03_r", "thumb_01_r", "thumb_02_r", "thumb_03_r"]):
		if laite == "amp":
			var a := am * q
			if (a.z < 0.232 + v and a.y > 0.397 - v and a.y < 0.423 + v) or (a.z < 0.171 and a.y < 0.42) or (a.z < 0.232 + v and absf(a.x) > 0.257 - v and absf(a.x) < 0.281 and a.y < 0.42):
				n += 1
				_syvin = minf(_syvin, -maxf(0.0, minf(0.232 - a.z, minf(a.y - 0.397, 0.423 - a.y) if a.y > 0.397 else 0.281 - absf(a.x))))
		elif laite in ["puh", "mikki"]:
			if q.y < 0.749:
				n += 1
				_syvin = minf(_syvin, q.y - 0.749)
		elif (inv * q).z < (-0.008 if laite == "liuku" else -0.003):
			n += 1
			_syvin = minf(_syvin, (inv * q).z)
	return n


func _mahtuu() -> void:
	_tee_tupa()
	_tee_peli()
	await _frames(3)
	_g.set_process(false)
	var h: Node3D = _g._omat.hahmo
	# Ryhmä: kaikki asennot, joihin sama ote joutuu. Ehdokkaan arvo on sen huonoin asento.
	var ryhmat := {}
	for x: Array in _asennot():
		var portti: bool = Johto.PORTS.has(x[3])
		var laite: String = Johto.PORTS[x[3]][0] if portti else str(x[3]).trim_prefix("kytkin ")
		if x[1] == "liuku":
			laite = "liuku"
		elif portti and not (x[2] as Transform3D).origin.is_equal_approx(_g._portilla(x[3], 0.0).origin) and not laite.begins_with("spk"):
			continue  # käden tulo- ja lähtöreitti lisätään alla
		elif portti and laite.begins_with("spk") and _loytyy(ryhmat, x[3]):
			continue
		var k: String = _g._luokka(laite) + " " + x[1]
		if not ryhmat.has(k):
			ryhmat[k] = []
		ryhmat[k].append([x[0], laite, x[2], x[3], x[2]])
		if portti:  # reitti liittimen eteen: pää nojaa kuten kiinni pistettäessä, mutta käsi on vielä matkalla (V-867)
			for d: float in [0.025, 0.05, 0.075]:
				ryhmat[k].append([x[0], laite, _g._portilla(x[3], d), x[3], _g._portilla(x[3], 0.0)])
	var mk: PackedFloat64Array = _arg("--mikki", "").split_floats(",")  # suunta, kallistus (astetta), x, z
	var mtf: Transform3D = _int.PA_MIKKI_VAPAA
	if mk.size() == 4:
		mtf = Transform3D(Basis(Vector3.UP, PI / 2.0 + deg_to_rad(mk[0])) * Basis(Vector3.RIGHT, -deg_to_rad(mk[1])), Vector3(mk[2], 0.767 + 0.012 * sin(deg_to_rad(mk[1])), mk[3]))
	ryhmat["poyta xlr"] = [[2, "mikki", mtf, "mikki", mtf]]
	var haluttu := _arg("--ryhma", "")
	var kallistukset := Array(_arg("--kall", "0.2,0.4,0.7").split(",")).map(func(q: String) -> float: return float(q))
	for k: String in ryhmat:
		if haluttu != "" and not (k in haluttu.split(",")):
			continue
		var malli: String = k.get_slice(" ", 1)
		var l := []
		for kall: float in kallistukset:
			for ylos: float in [0.0, 0.008]:
				var pohja: Dictionary = _g.tee_ote(malli, 0.0, kall, Vector3.UP, _g.SORMI if malli == "kytkin" else _g.NYRKKI)
				h.set_grip("_r", pohja.rots)
				_g._omat._otteet.erase("_r")
				for ky: Vector3 in ([_g.ALAS, _g.SIVU] if not k in ["vaaka mini", "poyta xlr"] else [_g.ALAS, _g.SIVU, Vector3(1.0, 0.6, 0.1), Vector3(0.6, -0.3, 0.8), Vector3(0.9, -0.4, 0.2), Vector3(0.2, -1.0, 0.3)]):
					for i in 24:
						var o := {"rots": pohja.rots, "kyynar": ky, "kasi": Transform3D(Basis(Vector3.BACK, i * TAU / 24.0), Vector3(0, 0, ylos)) * (pohja.kasi as Transform3D)}
						var pahin := 0.0
						for x: Array in ryhmat[k]:
							_nojaan(x[0], x[4], o, _g._luokka(x[1]))
							pahin = maxf(pahin, _virhe(h, o, x[2]))
							if pahin > 0.4:
								break
						if pahin > 0.4:
							continue
						var lapi := 0
						for x: Array in ryhmat[k]:
							_nojaan(x[0], x[4], o, _g._luokka(x[1]))
							_virhe(h, o, x[2])
							lapi += _sisalla(x[1], x[2], 0.006)
						l.append([pahin + 0.03 * lapi, lapi, pahin, i, ky, kall, ylos, o])
		l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		# Parhaat uudelleen hengitysanimaation eri vaiheissa: ote ei saa olla nivelrajan tuntumassa.
		l = l.slice(0, 16)
		for q: Array in l:
			h.set_grip("_r", q[7].rots)
			_g._omat._otteet.erase("_r")
			for vaihe in 6:
				h.anim.seek(h.anim.current_animation_length * vaihe / 6.0, true)
				for x: Array in ryhmat[k]:
					_nojaan(x[0], x[4], q[7], _g._luokka(x[1]))
					q[2] = maxf(q[2], _virhe(h, q[7], x[2]))
					q[1] += _sisalla(x[1], x[2], 0.003)
			q[0] = q[2] + 0.03 * q[1]
		l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		print("KG ryhmä %-16s asentoja %d, ehdokkaita %d" % [k, ryhmat[k].size(), l.size()])
		for q: Array in l.slice(0, 7):
			print("KG    %d/24 %s kall %.1f ylös %.0f mm: läpi %d virhe %.2f" % [q[3], str(q[4]), q[5], q[6] * 1000.0, q[1], q[2]])


## Pelin oma ote joka liittimessä, koko matkalla liittimen eteen ja hengitysanimaation joka vaiheessa (V-867: hartian asento vaihtelee
## hengityksen mukana, joten sama liike onnistui välillä ja välillä ei). --portit=puh_out,amp_pow rajaa, --otteet=1/0.4/0.6,-0.8,0.2;... vertaa
## ehdokkaita (kierto 1/24, kallistus, kyynärpään suunta).
func _vaiheet() -> void:
	const VAIHEITA := 16
	_tee_tupa()
	_tee_peli()
	await _frames(3)
	_g.set_process(false)
	var h: Node3D = _g._omat.hahmo
	_g._omat.kaanto = 0.6
	var portit := _arg("--portit", "")
	var ehdokkaat := _arg("--otteet", "")
	for a in 4:
		_g._asema = a
		_g._silma = _g.ASEMAT[a].silma
		for id: String in ["spk_l", "spk_r"]:
			_g._kaanna(id, PI if id in _g.ASEMAT[a].laitteet else 0.0)
		for id: String in Johto.PORTS:
			var laite: String = Johto.PORTS[id][0]
			if not laite in _g.ASEMAT[a].laitteet or (portit != "" and not id in portit.split(",")):
				continue
			var malli: String = Johto.PORTS[id][5]
			var luokka: String = _g._luokka(laite)
			var otteet := {"pelin ote": _g._ote(malli, luokka)}
			for e: String in ehdokkaat.split(";", false):
				var osat := e.split("/")
				var ky := osat[2].split_floats(",")
				otteet[e] = _g.tee_ote(malli, float(osat[0]) * TAU / 24.0, float(osat[1]), Vector3(ky[0], ky[1], ky[2]), _g.NYRKKI, float(osat[3]) if osat.size() > 3 else 0.0)
			for nimi: String in otteet:
				var o: Dictionary = otteet[nimi]
				h.set_grip("_r", o.rots)
				_g._omat._otteet.erase("_r")
				_nojaan(a, _g._portilla(id, 0.0), o, luokka)
				var virhe := 0.0
				var lapi := 0
				var rajat := 0
				var huonoin := ""
				_syvin = 0.0
				for v in VAIHEITA:
					h.anim.seek(h.anim.current_animation_length * v / VAIHEITA, true)
					for d: float in [0.0, 0.025, 0.05, 0.075]:
						var tf: Transform3D = _g._portilla(id, d)
						_virhe(h, o, tf)
						var e: float = _g._omat.virhe("_r", [o, tf])
						var n := _sisalla(laite, tf)
						rajat = maxi(rajat, h.nivel_korjaukset)
						if e > virhe or n > lapi:
							huonoin = "%d mm, vaihe %d/%d" % [roundi(d * 1000.0), v, VAIHEITA]
						virhe = maxf(virhe, e)
						lapi = maxi(lapi, n)
				var teksti := "ote kestää hengityksen: %s, %s (virhe %.0f mm, läpi %d, syvin %.1f mm, rajattu %d, huonoin %s)" % [id, nimi, virhe * 1000.0, lapi, _syvin * 1000.0, rajat, huonoin]
				if nimi == "pelin ote":
					_ok(virhe < 0.003 and lapi == 0, teksti)
				else:
					print("KG    %s %s" % ["ok" if virhe < 0.003 and lapi == 0 else "--", teksti])


func _loytyy(ryhmat: Dictionary, id: String) -> bool:
	for k: String in ryhmat:
		for x: Array in ryhmat[k]:
			if x[3] == id:
				return true
	return false


## Silmä ja katse kuten pelissä: pää nojaa käden mukana, tähtäin pysyy kohteessa ja vartalo kääntyy sen mukana.
func _nojaan(asema: int, tf: Transform3D, o: Dictionary, luokka: String) -> void:
	for id: String in ["spk_l", "spk_r"]:
		if id in _g.ASEMAT[asema].laitteet:
			_g._kaanna(id, PI)
	_g._asema = asema
	_g._kum = float(_arg("--kum", str(_g.KUMARRUS[luokka])))
	_g._silma = _g.ASEMAT[asema].silma
	_g.eye = _g._silma
	_g.yaw_center = _g._aim_to(_g.ASEMAT[asema].katse).x
	for q in 4:
		var a: Vector2 = _g._aim_to(tf.origin)
		_g._yaw = a.x
		_g._pitch = a.y
		_g.eye = _g._omat.nojaa(_g._silma, _g._kum, {"_r": [o, tf]}, float(_arg("--osuus", str(_g.NOJA.get(luokka, 0.93)))))


func _kytkimet() -> void:
	_tee_tupa()
	_tee_peli()
	await _frames(30)
	await _asemalle(2)
	await _tahtaa(_g._paikka(_int.pa.mix.get_meta("kytkin")).origin)
	_g._action()
	while not _g._teko.is_empty():
		await get_tree().process_frame
		if _g._teko.is_empty() or not _g._omat._tyokalut.has("_r"):
			break
		var h: Node3D = _g._omat.hahmo
		h.refresh_pose()
		var tk: Array = _g._omat._tyokalut["_r"]
		print("KG t %.3f virhe %.0f mm kum %.2f nojaus %s yaw %.2f kt %s korj %d puristus %.2f" % [_g._teko.t, _g._omat.virhe("_r", tk) * 1000.0, _g._kum, _g._nojaus, _g._yaw, _g._kt.origin, h.nivel_korjaukset, _g._puristus])
		var o: Dictionary = tk[0]
		if _g._teko.t > 0.32 and _g._teko.t < 0.42:
			_nojaan(2, tk[1], o, "ylos")
			print("KG   haku: nojaus %s yaw %.2f virhe %.2f" % [_g.eye - _g._silma, _g._yaw, _virhe(h, o, tk[1])])


## Vajaaksi jääneen käden syy: pelin asento, sama asento uudelleen laskettuna ja haun ehdoin.
func _erittele() -> void:
	var h: Node3D = _g._omat.hahmo
	var tk: Array = _g._omat._tyokalut["_r"]
	var tila := func(mika: String) -> void:
		h.refresh_pose()
		print("KG   %s: t %.3f virhe %.0f mm kum %.2f nojaus %s yaw %.3f korj %d puristus %.2f hahmo %s" % [mika, _g._teko.t, _g._omat.virhe("_r", tk) * 1000.0, _g._kum, _g.eye - _g._silma, _g._yaw, h.nivel_korjaukset, _g._puristus, h.position])
	tila.call("peli")
	_g._omat.paivita(_g._kumarrus(), {"_r": tk})
	tila.call("uudelleen")
	var talteen := [_g.eye, _g._yaw, _g._pitch, _g._kum]
	_nojaan(_g._asema, tk[1], tk[0], _g._suunta if not _g._asema in [0, 3] else "kaiutin")
	_g._omat.paivita(_g._kumarrus(), {"_r": tk})
	tila.call("haku")
	_g.eye = talteen[0]
	_g._yaw = talteen[1]
	_g._pitch = talteen[2]
	_g._kum = talteen[3]
	_g._omat.paivita(_g._kumarrus(), {"_r": tk})
	tila.call("palautettu")

func _odota(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _tapit() -> void:  # loput johdot suoraan paikoilleen
	for tulo: String in Johto.VALMIS:
		if Johto.VALMIS[tulo] != "mic_out" and not _g.conns.has(tulo) and _g._connected_to(Johto.VALMIS[tulo]) == "":
			_g.connect_ports(Johto.VALMIS[tulo], tulo)


func _kunnes(ehto: Callable, enint: float) -> void:
	var t := 0.0
	while is_instance_valid(_g) and not ehto.call() and t < enint:
		await get_tree().process_frame
		t += get_process_delta_time()


func _viat() -> void:
	_tee_tupa()
	_tee_peli()
	var loppu := [false, true]
	var g := _g
	g.finished.connect(func() -> void:
		loppu[0] = true
		loppu[1] = g.kesken)
	await _odota(0.6)
	# Väärä liitin: viesti, ei kytkentää eikä virhettä.
	await _klikkaa("puh_out")
	await _tahtaa(_g._portti("mix_mic1").origin)
	_g._action()
	await _odota(0.5)
	await _otos("vaara_liitin")
	_ok(_g._viesti == "Jakki ei sovi XLR-liittimeen." and _g._viesti_t > 0.0, "väärän liittimen viesti: " + _g._viesti)
	await _odota(0.5)
	_ok(_g.conns.is_empty() and _g._held == "puh_out" and _g.strikes == 0, "väärä liitin ei kytke, johto jää käteen")
	# Johto pois.
	_g._alt_action()
	await _teko_loppuun()
	_ok(_g._held == "" and _g._kj == null, "johto pois kädestä")
	await _odota(0.2)
	await _otos("johto_pois")
	# Kytkentä ja irrotus: johto jää käteen ja kytkeytyy uudelleen.
	await _klikkaa("puh_out")
	await _klikkaa("mix_li2")
	_ok(_g.conns.get("mix_li2", "") == "puh_out", "kytketty kanavaan 2")
	await _klikkaa("mix_li2", 0.34, "irrotus")
	_ok(not _g.conns.has("mix_li2") and _g._held == "puh_out", "irrotettu, johto kädessä (%s)" % _g._held)
	await _klikkaa("mix_li2")
	_ok(_g.conns.get("mix_li2", "") == "puh_out", "kytketty uudelleen")
	_tapit()
	_ok(_g.path_ok(), "signaalitie valmis")
	await _odota(0.4)
	# Pääte ensin: paukahdus.
	await _kytkin("amp")
	_ok(_g.strikes == 1, "pääte ensin: paukahdus (%d)" % _g.strikes)
	await _otos("paukahdus")
	await _kytkin("amp")
	await _kytkin("mix")
	await _kytkin("amp")
	_ok(_g.strikes == 1 and _g._mix_live and _g._amp_live, "oikea järjestys ei paukahda (%d)" % _g.strikes)
	# Mikki kanavaan 1 ja liuku ylös: kierto, joka loppuu, kun kanava vedetään alas.
	await _asemalle(2)
	await _tahtaa((_int.PA_MIKKI_VAPAA as Transform3D).origin)
	_ok(_g._kohde.get("laji", "") == "mikki", "tähtäin osuu mikin johtoon (%s)" % _g._kohde.get("laji", "-"))
	_g._action()
	await _teko_loppuun(0.36, "mikki")
	_ok(_g._held == "mic_out", "mikin johto kädessä")
	await _klikkaa("mix_mic1", 0.36, "mix_mic1")
	_ok(_g.conns.get("mix_mic1", "") == "mic_out", "mikki kytketty")
	await _liuku("master", 0.6)
	await _liuku("ch1", 0.8)
	await _odota(0.3)
	await _otos("kierto")
	_ok(_g._fb > 0.0, "mikki kiertää (%.2f)" % _g._fb)
	await _kunnes(func() -> bool: return _g.strikes >= 2, 3.0)
	_ok(_g.strikes == 2, "kierto vie hermon (%d)" % _g.strikes)
	await _liuku("ch1", 0.0)
	await _odota(0.6)
	_ok(_g._fb <= 0.0 and _g.strikes == 2, "kierto loppui")
	# Irrotus tason ollessa ylhäällä: kolmas virhe, peli loppuu.
	await _klikkaa("mix_main_l")
	_ok(_g.strikes == 3 and not _g.won, "kolmas virhe: häviö (%d)" % _g.strikes)
	await _odota(0.9)
	await _otos("havio")
	await _kunnes(func() -> bool: return loppu[0], 4.0)
	_ok(loppu[0] and not loppu[1], "peli päättyi häviöön")


func _kesken() -> void:
	_tee_tupa()
	var g := _tee_peli()
	var loppu := [false]
	g.finished.connect(func() -> void: loppu[0] = g.kesken and not g.won)
	await _odota(0.5)
	await _klikkaa("puh_out")
	await _klikkaa("mix_li2")
	await _klikkaa("mix_main_l")
	await _klikkaa("amp_in_a")
	await _klikkaa("mix_main_r")  # johto jää käteen
	_ok(g._held == "mix_main_r", "johto kädessä lähtiessä")
	g._quit()
	await _frames(6)
	_ok(loppu[0], "lopetus kesken")
	_ok(_int.pa_johdot.size() == 2 and _int.pa_kytkennat.size() == 2, "kaksi johtoa jäi tupaan (%d, %d)" % [_int.pa_johdot.size(), _int.pa_kytkennat.size()])
	var johtoja := _int.get_children().filter(func(n: Node) -> bool: return n.get_script() == Johto and not n.is_queued_for_deletion()).size()
	_ok(johtoja == 3, "ei irrallisia johtoja: kaksi ja mikin johto (%d)" % johtoja)
	_tee_peli()
	await _odota(0.6)
	await _otos("jatko")
	_ok(_g.conns.size() == 2 and _g._puuttuu().size() == 3, "jatko samoista johdoista (%d)" % _g.conns.size())
	_tapit()
	await _kytkin("mix")
	await _kytkin("amp")
	await _asemalle(2)
	await _liuku("ch2", 1.0)
	await _liuku("master", 0.95)  # liian kovaa: rätinä vie hermon
	await _kunnes(func() -> bool: return _g.strikes >= 1, 4.0)
	await _otos("saro")
	_ok(_g.strikes == 1, "särö vie hermon (%d)" % _g.strikes)
	await _liuku("master", 0.5)
	await _kunnes(func() -> bool: return _g.won, 5.0)
	_ok(_g.won, "voitto jatketusta pelistä")


func _yksin() -> void:
	_tee_tupa()
	_g = (load("res://scripts/pa_game.gd") as GDScript).new()
	_g.tupa = _int
	_g.santtu_paikalla = false
	_int.add_child(_g)
	await _odota(0.8)
	await _otos("yksin_alku")
	_ok(_g._santtu == null and _g._viesti != "", "kerronta laatikossa: " + _g._viesti)
	_tapit()
	await _kytkin("amp")
	await _odota(0.2)
	await _otos("yksin_paukahdus")
	_ok(_g._viesti.begins_with("PAM!"), "paukahdus kerrotaan laatikossa: " + _g._viesti)
	_g._strike("pop")
	_g._strike("pop")
	await _odota(0.8)
	await _otos("yksin_havio")


## Käsi pitää pistokkeesta kiinni myös siirtyessä laitteelta toiselle (kämmenen ja pistokkeen väli joka ruudussa).
func _matka() -> void:
	_tee_tupa()
	_tee_peli()
	await _odota(0.6)
	var n := 0
	for reitti: Array in [["puh_out", 0], ["amp_out_a", 3], ["spk_r_in", 1], ["mix_main_l", 1], ["spk_l_in", 2]]:
		if _g._held != "":
			_g._alt_action()
			await _teko_loppuun()
		if not _g._connected_to(reitti[0]) == "":
			continue
		await _klikkaa(reitti[0])
		await _odota(0.4)
		_g._mene(int(reitti[1]))
		var suurin := 0.0
		var piilossa := 0
		var poydassa := 0
		var ruutuja := 0
		while not _g._matka.is_empty():
			await get_tree().process_frame
			ruutuja += 1
			var h: Node3D = _g._omat.hahmo
			h.refresh_pose()
			var v: float = _g._omat.virhe("_r", _g._omat._tyokalut["_r"]) if _g._omat._tyokalut.has("_r") else 9.0
			suurin = maxf(suurin, v)
			var kp: Vector3 = _g.to_global(h.transform * h.bone_position("middle_01_r"))
			var ruudulla: bool = not _g._cam.is_position_behind(kp) and Rect2(0, 0, 1280, 790).has_point(_g._cam.unproject_position(kp))  # rystyset saavat jäädä hieman reunan alle
			if not h.visible or not ruudulla:
				piilossa += 1
			var silma: Vector3 = _g._cam.transform.origin
			var pk: Vector3 = _g._kt.origin
			if silma.y > 0.757 and pk.y < 0.757:  # katse pistokkeeseen ei saa kulkea pöydän kannen läpi
				var l := silma.lerp(pk, (silma.y - 0.757) / (silma.y - pk.y))
				if Johto.POYTA.has_point(Vector2(l.x, l.z)):
					poydassa += 1
			if v > 0.02:
				print("KG   yli %s t %.3f virhe %.0f mm kum %.2f pitch %.2f yaw %.2f keski %.2f kt %s suunta %s siirto %s" % [reitti[0], float(_g._matka.get("t", 1.0)), v * 1000.0, _g._kum, _g._pitch, _g._yaw, _g.yaw_center, _g._cam.transform.affine_inverse() * _g._kt.origin, _g._suunta, _g._nojaus])
			if ruutuja % 12 == 6:
				print("KG   %s t %.2f virhe %.0f mm käsi %s pistoke %s näkyy %s" % [reitti[0], float(_g._matka.get("t", 1.0)), v * 1000.0, _g._cam.unproject_position(kp), _g._cam.unproject_position(_g.to_global(_g._kt.origin)), h.visible])
				n += 1
				if n % 2 == 0:
					_g.set_process(false)
					await _otos("matka_%s" % reitti[0])
					_g.set_process(true)
		_ok(suurin < 0.03 and piilossa == 0 and poydassa == 0, "käsi pitää kiinni matkalla: %s (%.0f mm, piilossa %d, pöydän läpi %d / %d ruutua)" % [reitti[0], suurin * 1000.0, piilossa, poydassa, ruutuja])
		await _odota(1.0)
		await _otos("perilla_%s" % reitti[0])


## Kannetun pistokkeen paikka ja kumarrus vaakasuoralla katseella: käden virhe usealla liittimellä ja animaation vaiheella.
func _lepohaku() -> void:
	_tee_tupa()
	_tee_peli()
	await _odota(0.6)
	await _klikkaa("amp_out_a")
	await _asemalle(3)
	_g.set_process(false)
	var h: Node3D = _g._omat.hahmo
	var tulos := []
	for kum: float in [0.0, 0.15, 0.3]:
		for dy: float in [0.0, -0.03, -0.06]:
			for dz: float in [0.06, 0.0, -0.06]:
				for rx: float in [0.3, 0.0, -0.3, 0.6]:
					for ry: float in [1.0, 0.6, 1.4]:
						var pahin := 0.0
						for malli: String in ["speakon", "xlr", "schuko"]:
							var tf: Transform3D = _g._cam.transform * Transform3D(Basis.from_euler(Vector3(rx, ry, 0.0)), Vector3(0.12, -0.108 + dy, -0.42 + dz))
							var o: Dictionary = _g._ote(malli, "lepo")
							_g._omat.paivita(kum, {"_r": [o, tf]})
							h.refresh_pose()
							pahin = maxf(pahin, _g._omat.virhe("_r", [o, tf]))
						tulos.append([pahin, kum, dy, dz, rx, ry])
		await get_tree().process_frame
	tulos.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in 14:
		print("KG   lepo virhe %.0f mm kum %.2f dy %.2f dz %.2f rx %.1f ry %.1f" % [tulos[i][0] * 1000.0, tulos[i][1], tulos[i][2], tulos[i][3], tulos[i][4], tulos[i][5]])
	print("KG   pitch %.2f" % _g._pitch)
