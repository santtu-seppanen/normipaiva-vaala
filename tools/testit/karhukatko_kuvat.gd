extends Node3D
## Kuhmon karhukätkö (scripts/retki_kuhmo.gd) ja karhun kuvaus järjestelmäkameralla (scripts/karhu_game.gd) ilman koko maailmaa.
## aja.sh tscn tools/testit/karhukatko_kuvat.tscn -- --osa=malli
##   malli: kätkö kävelynäkymässä, sisus, kamera, korppi ja niitty illan eri vaiheissa.
##   mitat: syövän karhun kuonon etäisyys rungon keskeltä (karhukatkon_karhut.gd SYO_ULOTTUMA).
##   haku: käsien otteiden haku (karhu_game.gd OIKEA_OTE, VASEN_OTE).
##   haerunko: oikean käden ote rungon päästä: säde, paikka ja kierto niin, etteivät sormet mene rungon sisään.
##   kiinteat: oppaan läpimenot (Asento.solids) penkillä.
##   vaiheet: peli aloituksesta paperikuviin, pisteytys ja käsien mittaus joka ruudulla.
##   ilta: koko illan kulku nopeutettuna: kuka tulee, pysyvätkö karhut irti toisistaan, puista ja kivistä.
##   nopeus: ruudun GPU-aika penkillä, etsimessä ja karhut lähellä.
##   video: peli kuin pelaajan käsissä (--video).

const B := preload("res://scripts/build.gd")
const Retki := preload("res://scripts/retki_kuhmo.gd")
const Peli := preload("res://scripts/karhu_game.gd")
const Karhut := preload("res://scripts/karhukatkon_karhut.gd")
const Karhu := preload("res://scripts/karhu.gd")
const Jarkkari := preload("res://scripts/jarkkari.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Mitat := preload("res://tools/testit/kasi_mitat.gd")
const Pose := preload("res://scripts/pose.gd")

var out := "user://karhukatko"
var vikoja := 0
var cam: Camera3D
var retki: Node3D
var g: Node3D
var env: Environment
var sm: ShaderMaterial
var sun: DirectionalLight3D
var clock_min := 19.0 * 60.0


func _ok(cond: bool, t: String) -> void:
	print(("KG OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(nimi: String) -> void:
	if _arg("--kuvat", "1") == "1":
		await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join("kh_%s.png" % nimi))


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
	_paikka()
	await _frames(10)
	match _arg("--osa", "malli"):
		"malli":
			await _malli()
		"mitat":
			await _mitat_karhusta()
		"haku":
			await _haku()
		"haerunko":
			await _hae_runko()
		"kiinteat":
			await _kiinteat()
		"vaiheet":
			await _vaiheet()
		"ilta":
			await _ilta()
		"video":
			await _video()
		"oikea":  # hiiren oikea nappi nostaa etsimen, ja ohjerivi näyttää sen
			_peli()
			g.testi_zoom = -1
			await _frames(30)
			await _snap("ohjerivi")
			if not await load("res://tools/testit/ohjerivi.gd").oikea_nostaa(self, g):
				vikoja += 1
				print("TESTI VIKA hiiren oikea nappi ei nosta etsimen")
		"nopeus":
			await _nopeus()
	print("KG valmis, vikoja %d, kuvat %s" % [vikoja, out])
	get_tree().quit()


## Taivas, usva ja aurinko kuten pelissä (main.gd _setup_environment, _day_rhythm).
func _paikka() -> void:
	env = Environment.new()
	var sky := Sky.new()
	sm = B.shader_mat("res://shaders/sky.gdshader").duplicate() as ShaderMaterial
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
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.74, 0.8, 0.88)
	env.fog_sun_scatter = 0.25
	env.fog_depth_begin = 90.0
	env.fog_depth_end = 700.0
	env.fog_depth_curve = 1.4
	env.fog_sky_affect = 0.12
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-54, 100, 0)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)
	retki = Retki.new()
	retki.position = Vector3(0, 0, -8000)
	add_child(retki)
	retki.enter()
	cam = Camera3D.new()
	cam.near = 0.05
	add_child(cam)


## Kuva kätkön kehyksessä.
func _kuva(nimi: String, silma: Vector3, kohde: Vector3, fov := 60.0) -> void:
	cam.fov = fov
	cam.current = true
	cam.look_at_from_position(retki.to_global(silma), retki.to_global(kohde))
	await _frames(3)
	await _snap(nimi)


func _malli() -> void:
	await _frames(20)
	await _snap("kavely")
	retki.walker.position = Vector3(1.3, 0, -1.1)
	retki.walker.rotation.y = B.yaw_to(Vector3(-0.3, 0, -1))
	await _frames(30)
	await _snap("kavely_ikkuna")
	await _kuva("kamera_a", Vector3(0.72, 1.18, -2.86), Vector3(0.30, 0.95, -3.26), 38.0)
	await _kuva("kamera_b", Vector3(-0.10, 1.10, -2.88), Vector3(0.28, 0.95, -3.24), 38.0)
	await _kuva("kamera_edesta", Vector3(0.62, 1.10, -3.95), Vector3(0.30, 0.96, -3.28), 30.0)
	await _kuva("lauta", Vector3(-0.35, 1.45, -2.65), Vector3(-0.20, 0.92, -3.30), 45.0)
	for i in 2:
		var k: Node3D = retki.korpit[i]
		await _kuva("korppi_%d" % i, k.position + Vector3(0.9, 0.45, 1.0), k.position + Vector3(0, 0.17, 0), 28.0)
	retki.korpit[0].tila = "lento"
	for i in 20:
		retki.korpit[0].animoi(0.03)
	retki.korpit[0].position.y += 1.4
	retki.set_process(false)
	await _kuva("korppi_lento", retki.korpit[0].position + Vector3(1.5, 0.6, 1.8), retki.korpit[0].position + Vector3(0, 0.1, 0), 40.0)
	retki.korpit[0].position.y -= 1.4
	retki.korpit[0].tila = "maassa"
	for i in 40:
		retki.korpit[0].animoi(0.03)
	retki.set_process(true)
	_peli()
	await _frames(6)
	g.set_process(false)
	g._layer.visible = false
	g._omat.hahmo.visible = false
	# Karhut syöteille ja illan valot pelaajan paikalta
	var vieraat := []
	for i in 3:
		var n := Karhu.new()
		n.koko = [0.88, 1.2, 1.0][i]
		n.savy = Karhut.VIERAAT[i].savy
		n.kerroksia = 24
		n.maa = g.karhut.maa
		n.tila = ["syo", "seiso", "syo"][i]
		retki.add_child(n)
		var sp: Array = g.karhut.syontipaikka([0, 1, 2][i], n.koko, Vector3([-20, 20, -20][i], 0, -20))
		n.position = sp[0]
		n.position.y = retki.maasto.korkeus(n.position.x, n.position.z)
		n.rotation.y = atan2(-(sp[1] as Vector3).x, -(sp[1] as Vector3).z)
		for j in 60:
			n.animoi(0.05)
		vieraat.append(n)
	for u: float in [0.0, 0.35, 0.65, 0.95]:
		g.karhut.kello = u * Karhut.KESTO
		g.iltavalo()
		await _frames(20)
		await _kuva("ilta_%02d" % int(u * 100), Peli.SILMA, Vector3(-0.6, 0.75, -10.0), 62.0)
		await _kuva("ilta_%02d_a" % int(u * 100), Peli.SILMA + Vector3(0, -0.25, -0.75), (vieraat[0] as Node3D).position + Vector3(0, 0.45, 0), 14.0)
		await _kuva("ilta_%02d_b" % int(u * 100), Peli.SILMA + Vector3(0, -0.25, -0.75), (vieraat[1] as Node3D).position + Vector3(0, 0.6, 0), 16.0)
		await _kuva("ilta_%02d_c" % int(u * 100), Peli.SILMA + Vector3(0, -0.25, -0.75), (vieraat[2] as Node3D).position + Vector3(0, 0.5, 0), 14.0)
	g.karhut.kello = 0.0
	g.iltavalo()
	await _kuva("opas_a", Vector3(0.55, 1.35, -2.1), Vector3(-0.5, 0.95, -2.65), 55.0)
	await _kuva("opas_b", Vector3(-1.9, 1.1, -2.2), Vector3(-0.5, 0.8, -2.65), 50.0)
	await _kuva("opas_c", Vector3(0.6, 1.3, -3.05), Vector3(-0.5, 0.9, -2.65), 55.0)


func _mitat_karhusta() -> void:
	var n := Karhu.new()
	n.koko = 1.0
	n.tila = "syo"
	add_child(n)
	var mi := INF
	var ma := -INF
	var ymin := INF
	for i in 200:
		n.animoi(0.05)
		if i > 60:
			var p: Vector3 = n.to_local(n.kuono())
			mi = minf(mi, -p.z)
			ma = maxf(ma, -p.z)
			ymin = minf(ymin, p.y)
	print("KG syövän karhun kuono %.2f–%.2f m edessä, alin korkeus %.2f m" % [mi, ma, ymin])
	for t: String in ["seiso", "haistele", "kavele"]:
		n.tila = t
		n.vauhti = 0.9 if t == "kavele" else 0.0
		for i in 60:
			n.animoi(0.05)
		print("KG %s: kuono %s pää %s juuri %s" % [t, n.to_local(n.kuono()).snapped(Vector3.ONE * 0.01), n.to_local(n.paikka("paa")).snapped(Vector3.ONE * 0.01), n.to_local(n.paikka("juuri")).snapped(Vector3.ONE * 0.01)])


func _peli() -> void:
	cam.current = false
	g = Peli.new()
	g.retki = retki
	g.testi_zoom = 0
	g.illan_siemen = 5
	g.valo = {"env": env, "sky": sm, "sun": sun}
	var t0 := Time.get_ticks_usec()
	retki.add_child(g)
	print("KG pelin avaus %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))


# --- Otteiden haku ----------------------------------------------------------------------------------------------------------

## Asennot: katse levossa eri suuntiin ja nojaus etsimeen; kamera kääntyy katseen mukana vasta etsimellä.
const ASENNOT := [[PI, 0.0, 0.0], [PI + 0.6, -0.1, 0.0], [PI - 0.5, 0.1, 0.0], [PI, -0.5, 0.0], [PI, 0.0, 0.3], [PI + 0.4, 0.0, 0.3], [PI, 0.0, 0.55], [PI + 0.35, 0.0, 0.55], [PI - 0.35, -0.05, 0.55]]


func _asetu(a: Array) -> void:
	g._yaw = a[0]
	g._pitch = a[1]
	g._zoom = a[2]
	g._kam_kulma = Vector2(a[0], a[1]) if a[2] > 0.4 else Vector2(PI, 0.0)
	g._t = 0.0
	g.testi_zoom = 0
	g._update_camera(0.0)
	g._zoom = a[2]
	g._omat.kaanto = lerpf(0.12, 0.7, smoothstep(0.0, g.MUSTA, g._zoom))


func _virhe(lr: String, o: Dictionary, toinen: Dictionary, runko := Jarkkari.RUNKO) -> float:
	var h: Node3D = g._omat.hahmo
	var tf: Transform3D = g._kameran_tf()
	var omat := {"_r": tf * runko, "_l": tf * Jarkkari.PUTKI}
	g.kumarrus = lerpf(0.20, 0.75, smoothstep(0.0, g.MUSTA, g._zoom))
	var dict := {lr: [o, omat[lr]]}
	var tl := "_l" if lr == "_r" else "_r"
	if not toinen.is_empty():
		dict[tl] = [toinen, omat[tl]]
	g._omat.paivita(g.kumarrus, dict)
	h.refresh_pose()
	var x: Transform3D = h.transform.affine_inverse() * (omat[lr] as Transform3D) * (o.kasi as Transform3D)
	var sk: Skeleton3D = h.skeleton
	var nyt: Basis = (h.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("hand" + lr))).basis.orthonormalized()
	return g._omat.virhe(lr, [o, omat[lr]]) * 25.0 + nyt.get_rotation_quaternion().angle_to(x.basis.orthonormalized().get_rotation_quaternion()) + 0.01 * float(h.nivel_korjaukset)


func _haku() -> void:
	_peli()
	await _frames(4)
	g.set_process(false)
	var parhaat := {"_l": {}, "_r": {}}
	for kierros in 2:
		for lr: String in ["_r", "_l"]:
			var tl := "_l" if lr == "_r" else "_r"
			var l := []
			for ky: Vector3 in [Vector3(0.6, -0.8, 0.2), Vector3(0.9, -0.4, 0.2), Vector3(0.95, 0.1, 0.1), Vector3(0.8, -0.2, 0.6), Vector3(0.3, -0.95, 0.0), Vector3(0.3, -0.9, 0.5)]:
				for i in 24:
					for vi: float in [-0.3, 0.0, 0.3]:
						var o: Dictionary = g._omat.ote(lr, Jarkkari.RUNKO_R if lr == "_r" else Jarkkari.PUTKI_R, Vector3.ZERO, i * TAU / 24.0, ky, vi)
						var hinta := 0.0
						var pahin := 0.0
						for a: Array in ASENNOT:
							_asetu(a)
							var v := _virhe(lr, o, parhaat[tl])
							hinta += v
							pahin = maxf(pahin, v)
							if hinta > 14.0:
								break
						l.append([hinta, pahin, i, ky, vi, o])
			l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
			for q: Array in l.slice(0, 8):
				print("KG kierros %d %s hinta %.2f pahin %.2f kierto %d kyynär %s vinous %.1f" % ([kierros, lr] + q.slice(0, 5)))
			parhaat[lr] = l[0][5]
			if kierros == 1:
				for j in [0, 2, 5]:
					for a: Array in [[PI, -0.55, 0.0], [PI + 0.2, -0.1, 0.4]]:
						_asetu(a)
						g._kadet_valmis()
						_virhe(lr, l[j][5], parhaat[tl])
						g._omat.hahmo.visible = true
						retki.kamera.visible = true
						g._cam.current = true
						g._cam.near = 0.05
						await _frames(2)
						await _snap("ote%s_%d_%.1f" % [lr, j, a[2]])


## Käden pisteiden suurin syvyys kameran rungossa (m) ja sormenpäiden etäisyys etupinnasta.
func _rungon_lapi() -> Array:
	var inv: Transform3D = g._kameran_tf().affine_inverse()
	var pahin := {"thumb": 0.0, "hand": 0.0, "sormet": 0.0}
	var kosketus := INF
	var peukalo := INF
	for luu: String in Mitat._luut("_r"):
		var osa := "thumb" if luu.begins_with("thumb") else ("hand" if luu.begins_with("hand") else "sormet")
		for p: Vector3 in Pose.limb_points(g._omat.hahmo, retki, [luu]):
			var q := inv * p
			var x := absf(q.x) - 0.0700
			var y := absf(q.y + 0.004) - 0.0420
			var z := absf(q.z) - 0.0192
			pahin[osa] = maxf(pahin[osa], -maxf(x, maxf(y, z)))
			if luu.begins_with("middle_03") or luu.begins_with("ring_03"):
				kosketus = minf(kosketus, maxf(z, 0.0))
			if luu.begins_with("thumb_03") and q.z > 0.0:
				peukalo = minf(peukalo, maxf(q.z - 0.0192, 0.0))
	return [pahin.sormet, pahin.hand, pahin.thumb, kosketus, minf(peukalo, 0.05)]


func _hae_runko() -> void:
	_peli()
	await _frames(4)
	g.set_process(false)
	var vasen: Dictionary = g._putki_ote
	var l := []
	for r: float in [0.032, 0.036, 0.040, 0.044]:
		for sx: float in [-0.002, 0.002, 0.006]:
			for i: float in [20.5, 21.0, 21.5]:
				for vi: float in [0.2, 0.4]:
					for pr: float in [0.016, 0.022, 0.028]:
						var o: Dictionary = g.runko_ote(i * TAU / 24.0, Vector3(0.6, -0.8, 0.2), vi, r, pr)
						var tf := Transform3D(Basis(), Vector3(0.0705 - r + sx, -0.010, 0.002))
						_asetu(ASENNOT[0])
						var v := _virhe("_r", o, vasen, tf)
						var la := _rungon_lapi()
						l.append([v + float(la[0]) * 400.0 + maxf(0.0, float(la[1]) - 0.004) * 400.0 + float(la[2]) * 400.0 + float(la[3]) * 80.0 + float(la[4]) * 80.0, r, sx, i, vi, pr, la.map(func(t: float) -> float: return snappedf(t * 1000.0, 0.1)), v])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for q: Array in l.slice(0, 14):
		print("KG runko hinta %.2f säde %.3f siirto %.3f kierto %.1f vinous %.1f peukalo %.3f [sormet, kämmen, peukalo läpi; sormet, peukalo irti mm] %s asento %.2f" % q)
	# Parhaille kyynärpään vihje, joka toimii kaikissa asennoissa
	var m := []
	for q: Array in l.slice(0, 5):
		for ky: Vector3 in [Vector3(0.6, -0.8, 0.2), Vector3(0.9, -0.4, 0.2), Vector3(0.95, 0.1, 0.1), Vector3(0.8, -0.2, 0.6), Vector3(0.3, -0.95, 0.0), Vector3(0.3, -0.9, 0.5), Vector3(0.7, -0.5, -0.5), Vector3(0.95, 0.3, -0.2)]:
			var o: Dictionary = g.runko_ote(float(q[3]) * TAU / 24.0, ky, q[4], q[1], q[5])
			var tf := Transform3D(Basis(), Vector3(0.0705 - float(q[1]) + float(q[2]), -0.010, 0.002))
			var summa := 0.0
			var osat := []
			for a: Array in ASENNOT:
				_asetu(a)
				var v := _virhe("_r", o, vasen, tf)
				summa += v
				osat.append(snappedf(v, 0.01))
			m.append([summa + float(q[0]) * 2.0, q, ky, osat, o, tf])
	m.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for q: Array in m.slice(0, 10):
		print("KG kaikki %.2f %s kyynär %s: %s" % [q[0], (q[1] as Array).slice(1, 6), q[2], q[3]])
	for j in [0]:
		for a: Array in [[PI, -0.55, 0.0], [PI + 0.2, -0.1, 0.4]]:
			_asetu(a)
			g._kadet_valmis()
			_virhe("_r", m[j][4], vasen, m[j][5])
			g._omat.hahmo.visible = true
			retki.kamera.visible = true
			g._cam.current = true
			g._cam.near = 0.05
			await _frames(2)
			await _snap("runko_%d_%.1f" % [j, a[2]])
		_asetu([PI, -0.3, 0.0])
		_virhe("_r", m[j][4], vasen, m[j][5])
		await _kuva("runko_%d_edesta" % j, Vector3(0.62, 1.12, -3.55), Vector3(0.33, 0.97, -3.17), 34.0)
		await _kuva("runko_%d_takaa" % j, Vector3(0.52, 1.10, -2.88), Vector3(0.33, 0.97, -3.18), 34.0)
		await _kuva("runko_%d_ylta" % j, Vector3(0.40, 1.42, -3.10), Vector3(0.33, 0.97, -3.18), 34.0)


func _kiinteat() -> void:
	_peli()
	await _odota(0.5)
	var o: Node3D = retki._guide
	_ok(Asento.solids(o, retki, 1.6) == 0, "opas penkillä ei mene kappaleiden läpi")
	for y: float in [-1.0, 1.0]:
		o.set_override("neck_01", Vector3.UP, y * 0.45)
		o.set_override("Head", Vector3.UP, y * 0.55)
		_ok(Asento.solids(o, retki, 1.6) == 0, "opas pää käännettynä %.1f" % y)
	await _kuva("opas_edesta", Vector3(-0.35, 1.05, -3.75), Vector3(-0.5, 0.85, -2.65), 45.0)
	await _kuva("opas_sivulta", Vector3(-2.2, 0.95, -2.75), Vector3(-0.5, 0.7, -2.75), 45.0)
	await _kuva("opas_ylhaalta", Vector3(-0.5, 2.05, -2.3), Vector3(-0.5, 0.5, -2.72), 70.0)
	await _kuva("opas_oikealta", Vector3(0.9, 1.1, -2.65), Vector3(-0.5, 0.75, -2.75), 45.0)


# --- Vaiheet ------------------------------------------------------------------------------------------------------------------

var _mitat := {}  # tilanne -> [siirtymä mm, nivelkorjauksia]
var _tilanne := ""


func _process(_delta: float) -> void:
	if g == null or not is_instance_valid(g) or g._done or _tilanne == "" or g._omat == null or not g._omat.hahmo.visible:
		return
	var m: Array = _mitat.get_or_add(_tilanne, [0.0, 0])
	for lr: String in g._omat._tyokalut:
		var v: float = g._omat.virhe(lr, g._omat._tyokalut[lr]) * 1000.0
		if v > 5.0 and _arg("--loki", "") != "":
			var h: Node3D = g._omat.hahmo
			var kasi: Vector3 = ((g._omat._tyokalut[lr][1] as Transform3D) * (g._omat._tyokalut[lr][0].kasi as Transform3D)).origin
			var olka: Vector3 = h.transform * h.bone_position("upperarm" + lr)
			print("KG  siirtymä %.1f mm %s: %s t %.2f zoom %.2f, ulottuma %.2f, nivelkorjauksia %d, animaatio %s" % [v, lr, _tilanne, g._t, g._zoom, kasi.distance_to(olka) / g._omat._kasivarsi,
				h.nivel_korjaukset, h.anim.current_animation])
		m[0] = maxf(m[0], v)
	m[1] = maxi(m[1], int(g._omat.hahmo.nivel_korjaukset))


func _odota(s: float) -> void:
	var t0: float = g._t
	while is_instance_valid(g) and g._t - t0 < s:
		await get_tree().process_frame


func _etsi(nimi: String) -> Dictionary:
	for k: Dictionary in g.karhut.karhut:
		if k.nimi == nimi:
			return k
	return {}


## Odottaa, kunnes karhu on tilassa (tai aika loppuu).
func _kunnes(ehto: Callable, raja := 60.0) -> bool:
	var t0: float = g._t
	while is_instance_valid(g) and not g._done and g._t - t0 < raja:
		if ehto.call():
			return true
		await get_tree().process_frame
	return false


## Kohdistaa karhuun: keskikohta, polttoväli (karhun osuus kuvan korkeudesta) ja tarkennus päähän.
func _kohdista(k: Dictionary, osuus := 0.62, tarkennus := true) -> void:
	if is_instance_valid(k.get("solmu")):
		kohdista(g, retki, k, osuus, tarkennus)


## Myös main.gd --scene=karhut.
static func kohdista(g: Node3D, retki: Node3D, k: Dictionary, osuus := 0.62, tarkennus := true) -> void:
	var n: Node3D = k.solmu
	var a: Vector3 = retki.to_local(n.paikka("paa"))
	var b: Vector3 = retki.to_local(n.paikka("juuri"))
	var y0: float = n.position.y
	var y1: float = maxf(a.y, retki.to_local(n.paikka("selka")).y) + 0.12
	var c := Vector3((a.x + b.x) / 2.0, (y0 + y1) / 2.0, (a.z + b.z) / 2.0)
	var linssi: Vector3 = g._cam.transform.origin
	var d := c - linssi
	g._yaw = atan2(d.x, d.z)
	if g._yaw < 0.0:
		g._yaw += TAU
	g._pitch = atan2(d.y, Vector2(d.x, d.z).length())
	var kork := maxf((y1 - y0), Vector2(a.x - b.x, a.z - b.z).length() * 0.8) / osuus
	g._poltto = clampf(12.0 / (kork / 2.0 / d.length()), 70.0, 210.0)
	if tarkennus:
		g._dioptri = 1.0 / (a - linssi).length()


func _vaiheet() -> void:
	var loppui := []
	_peli()
	g.finished.connect(func() -> void: loppui.append([g.paras, g.kuvia]))
	_tilanne = "alku"
	await _odota(1.6)
	await _snap("01_alku")
	_ok(g._huutelu.teksti != "", "opas aloittaa kuiskaamalla: %s" % g._huutelu.teksti)
	g._yaw = PI
	g._pitch = -0.05
	await _odota(1.0)
	await _snap("02_niitty")
	g._pitch = -0.55
	_tilanne = "alas"
	await _odota(0.7)
	await _snap("03_kadet")
	g._action()
	_ok(g.kuvia == 0 and g._viesti != "", "ilman etsintä ei kuvata: %s" % g._viesti)
	# Kamera silmälle
	_tilanne = "nosto"
	g._pitch = -0.04
	await _odota(0.4)
	g.testi_zoom = 1
	while g._zoom < 0.3:
		await get_tree().process_frame
	await _snap("04_nosto_a")
	while g._zoom < 0.5:
		await get_tree().process_frame
	await _snap("05_nosto_b")
	await _odota(0.6)
	await _snap("06_etsin")
	# Nuori karhu
	_ok(await _kunnes(func() -> bool: return not _etsi("nuori").is_empty(), 30.0), "nuori karhu tuli")
	await _odota(3.0)
	await _snap("07_reunassa")
	_ok(await _kunnes(func() -> bool: return _etsi("nuori").get("tila", "") == "syo", 60.0), "nuori karhu syö")
	await _odota(2.0)
	var k := _etsi("nuori")
	_kohdista(k)
	g._dioptri = 1.0 / 5.0
	await _odota(0.4)
	await _snap("08_epatarkka")
	g._action()
	await _odota(0.5)
	_ok(int(g.kuvat[-1].pisteet) < 45, "epätarkka kuva saa vähän (%s)" % _pisteet())
	g._action()
	_ok(g._kela > 0.0, "kelaus alkaa")
	await _odota(0.8)
	_ok(g._viritetty, "kelaus viritti sulkimen")
	k = _etsi("nuori")
	_kohdista(k)
	await _odota(0.3)
	await _snap("09_tarkka")
	g._action()
	await _odota(0.05)
	await _snap("10_peili")
	await _odota(0.5)
	print("KG tarkka: %s, valppaus %.2f" % [_pisteet(), k.valppaus])
	_ok(int(g.kuvat[-1].pisteet) >= 50, "tarkka kuva syövästä karhusta saa yli 50")
	g._action()
	await _odota(0.8)
	# Kieli: ensin katse, sitten pystyyn
	k.valppaus = 0.0
	g.karhut._palaa(k)
	g.karhut.tuuli = 0.0
	g.naksauta()
	await _odota(0.5)
	_ok(k.tila == "katsoo", "naksautus: karhu katsoo (valppaus %.2f, tila %s)" % [k.valppaus, k.tila])
	await _odota(0.4)
	_kohdista(k)
	await _odota(0.2)
	await _snap("11_katsoo")
	var naksuja := 1
	while k.tila != "pystyssa" and k.tila != "pakenee" and naksuja < 6:
		g.naksauta()
		naksuja += 1
		await _odota(0.4)
	_ok(k.tila == "pystyssa", "naksautus nostaa karhun pystyyn (%d kertaa, valppaus %.2f)" % [naksuja, k.valppaus])
	await _odota(1.7)
	_kohdista(k)
	await _odota(0.4)
	await _snap("12_pystyssa")
	g._action()
	await _odota(0.6)
	print("KG pystyssä: %s" % _pisteet())
	_ok(int(g.kuvat[-1].pisteet) >= 75, "pystykuva tarkkana yli 75")
	# Ohi menevä: tyhjä niitty
	g._action()
	await _odota(0.8)
	g._yaw = PI + 0.7
	await _odota(0.3)
	g._action()
	await _odota(0.5)
	_ok(int(g.kuvat[-1].pisteet) == 0, "tyhjä niitty on nolla")
	# Pako
	k.valppaus = 0.95
	g.naksauta()
	g.naksauta()
	await _odota(0.9)
	_ok(k.tila == "pakenee", "liika ääni ajaa karhun metsään")
	_kohdista(k)
	await _odota(0.25)
	await _snap("12b_pako")
	g._action()
	await _odota(0.8)
	# Uros
	_ok(await _kunnes(func() -> bool: return not _etsi("uros").is_empty(), 60.0), "uros tuli (kello %.0f)" % g.karhut.kello)
	_ok(await _kunnes(func() -> bool: return _etsi("uros").get("tila", "") == "syo", 60.0), "uros syö")
	await _odota(2.5)
	k = _etsi("uros")
	_kohdista(k)
	await _odota(0.4)
	await _snap("13_uros")
	g._action()
	await _odota(0.6)
	print("KG uros: %s, suljin 1/%d" % [_pisteet(), roundi(1.0 / g.suljinaika())])
	_tilanne = "lasku"
	g.testi_zoom = 0
	await _odota(0.9)
	g._yaw = PI + 0.45
	g._pitch = -0.06
	_tilanne = "lepo"
	await _odota(0.6)
	await _snap("14_lepo")
	g.testi_zoom = 1
	# Emo pentuineen
	_ok(await _kunnes(func() -> bool: return not _etsi("emo").is_empty(), 80.0), "emo tuli (kello %.0f)" % g.karhut.kello)
	_ok(await _kunnes(func() -> bool: return _etsi("emo").get("tila", "") == "syo", 60.0), "emo syö")
	await _odota(3.0)
	k = _etsi("emo")
	_kohdista(k, 0.5)
	g._action()
	await _odota(0.8)
	k.valppaus = 0.5
	await _odota(1.6)
	_kohdista(k, 0.45)
	await _odota(0.3)
	await _snap("15_emo")
	g._action()
	await _odota(0.6)
	print("KG emo: %s, suljin 1/%d, kello %.0f" % [_pisteet(), roundi(1.0 / g.suljinaika()), g.karhut.kello])
	g.testi_zoom = 0
	await _odota(0.8)
	g._yaw = PI
	await _odota(0.6)
	await _snap("16_hamara")
	_ok(not g._can_quit() and g._vaihe == "kehitys", "lopetus kehittää kuvat")
	_tilanne = ""
	await _odota(3.6)
	await _snap("17_kuvat_a")
	await _odota(2.0)
	await _snap("18_kuvat")
	_ok(g._vaihe == "kuvat", "kuvat laudalla")
	_ok(g.kuvat.all(func(q: Dictionary) -> bool: return q.has("tex")), "jokainen kuva on tallessa (%d)" % g.kuvat.size())
	for i in mini(3, g.kuvat.size()):
		if g.kuvat[i].has("tex"):
			(g.kuvat[i].tex as ImageTexture).get_image().save_png(out.path_join("kh_raaka_%d.png" % i))
	g._action()
	await _frames(5)
	_ok(loppui.size() == 1, "peli päättyi kerran: %s" % [loppui])
	_ok(retki.walker.visible and not retki.busy and retki.kamera.visible, "kätkö palasi kävelynäkymään")
	await _frames(20)
	await _snap("19_paluu")
	for t: String in _mitat:
		print("KG mitat %-8s siirtymä %.1f mm, nivelkorjauksia %d" % ([t] + _mitat[t]))


func _pisteet() -> String:
	var q: Dictionary = g.kuvat[-1]
	return "%d p: rajaus %.2f koko %.2f terävä %.2f asento %.2f, %s %s, sumu %.3f mm, liike %.4f" % [q.pisteet, q.rajaus, q.koko, q.terava, q.asento, q.karhu, q.tila, q.sumu_mm, q.liike]


# --- Koko ilta ----------------------------------------------------------------------------------------------------------------

func _ilta() -> void:
	_peli()
	await _frames(3)
	g.set_process(false)
	for siemen in 4:
		g.karhut.tyhjenna()
		var h := Karhut.new(retki, siemen + 1)
		h.katsepiste = retki.KAMERA
		g.karhut = h
		var nahty := []
		h.tapahtui.connect(func(l: String, _k: Dictionary) -> void: nahty.append("%s %.0f s" % [l, h.kello]))
		var lahin := INF
		var puuhun := INF
		var kohta := ""
		var t := 0.0
		while t < Karhut.KESTO:
			t += 0.05
			h.askel(0.05)
			if siemen == 3 and fposmod(t, 9.0) < 0.05:
				h.aani(0.42)
			for i in h.karhut.size():
				var a: Node3D = h.karhut[i].solmu
				for j in range(i + 1, h.karhut.size()):
					var b: Node3D = h.karhut[j].solmu
					var vali := a.position.distance_to(b.position) - (float(h.karhut[i].koko) + float(h.karhut[j].koko)) * 0.32
					lahin = minf(lahin, vali)
				for o: float in Karhut.KOHDAT:
					var p := a.position - a.transform.basis.z.normalized() * o * float(h.karhut[i].koko)
					for r: Vector3 in h.esteet():
						var d := Vector2(r.x - p.x, r.y - p.z).length() - r.z - (Karhut.RUHO - 0.05) * float(h.karhut[i].koko)
						if d < puuhun:
							puuhun = d
							kohta = "%s (%.1f, %.1f) %s, kohta %.2f" % [h.karhut[i].nimi, a.position.x, a.position.z, h.karhut[i].tila, o]
		print("KG ilta %d: %s" % [siemen, ", ".join(nahty)])
		_ok(lahin > 0.0, "karhut eivät mene toistensa läpi (väli %.2f m)" % lahin)
		_ok(puuhun > 0.0, "karhut kiertävät puut, kannon, kelon ja kivet (väli %.2f m, %s)" % [puuhun, kohta])


# --- Video --------------------------------------------------------------------------------------------------------------------

func _liuku(yaw: float, pitch: float, s: float) -> void:
	var a: float = g._yaw
	var b: float = g._pitch
	var t0: float = g._t
	while is_instance_valid(g) and g._t - t0 < s:
		var u := smoothstep(0.0, 1.0, (g._t - t0) / s)
		g._yaw = lerpf(a, yaw, u)
		g._pitch = lerpf(b, pitch, u)
		await get_tree().process_frame


## Seuraa karhua kuin pelaaja: rajaus, zoomi ja tarkennus liukuvat kohti oikeaa.
func _seuraa(k: Dictionary, osuus: float, s: float) -> void:
	var t0: float = g._t
	while is_instance_valid(g) and not g._done and g._t - t0 < s and k.tila != "poissa" and is_instance_valid(k.solmu):
		var ed := [g._yaw, g._pitch, g._poltto, g._dioptri]
		_kohdista(k, osuus)
		var u := 1.0 - exp(-3.2 * get_process_delta_time())
		g._yaw = lerpf(ed[0], g._yaw, u)
		g._pitch = lerpf(ed[1], g._pitch, u)
		g._poltto = lerpf(ed[2], g._poltto, u * 0.7)
		g._dioptri = lerpf(ed[3], g._dioptri, u * 0.55)
		await get_tree().process_frame


func _video() -> void:
	_peli()
	await _odota(3.4)
	await _liuku(PI, -0.42, 1.0)
	await _odota(0.7)
	await _liuku(PI + 0.12, -0.03, 1.0)
	await _kunnes(func() -> bool: return not _etsi("nuori").is_empty(), 30.0)
	var k := _etsi("nuori")
	await _odota(4.0)
	g.testi_zoom = 1
	await _seuraa(k, 0.45, 7.0)
	g._action()
	await _seuraa(k, 0.5, 1.6)
	g._action()
	await _kunnes(func() -> bool: return k.tila in ["syo", "poissa"], 0.1)
	await _seuraa(k, 0.6, 5.0)
	g._action()
	await _seuraa(k, 0.6, 1.5)
	g._action()
	await _seuraa(k, 0.6, 1.2)
	while k.tila != "pystyssa" and k.tila != "pakenee":
		g.naksauta()
		await _seuraa(k, 0.6, 0.8)
	await _seuraa(k, 0.62, 1.9)
	g._action()
	await _seuraa(k, 0.62, 1.4)
	g.testi_zoom = 0
	await _liuku(PI + 0.55, -0.08, 1.2)
	await _odota(1.0)
	g._action()
	# Kello eteenpäin emon tuloon
	k.valppaus = 1.0
	await _odota(2.5)
	g.karhut.kello = 92.0
	g.karhut._seuraava = 2
	g.karhut._siirto = 0.0
	await _liuku(PI, -0.03, 1.0)
	await _kunnes(func() -> bool: return not _etsi("emo").is_empty(), 30.0)
	var e := _etsi("emo")
	await _odota(5.0)
	g.testi_zoom = 1
	await _seuraa(e, 0.4, 9.0)
	g._action()
	await _seuraa(e, 0.4, 1.4)
	g._action()
	await _seuraa(e, 0.4, 2.0)
	e.valppaus = 0.5
	await _seuraa(e, 0.42, 2.2)
	g._action()
	await _seuraa(e, 0.42, 1.5)
	g.testi_zoom = 0
	await _odota(1.0)
	g._can_quit()
	await _odota(8.0)
	g._action()
	await _frames(30)


# --- Nopeus -------------------------------------------------------------------------------------------------------------------

func _gpu(nimi: String) -> void:
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	await _frames(20)
	var gpu := 0.0
	var cpu := 0.0
	var pahin := 0.0
	var t0 := Time.get_ticks_usec()
	for i in 90:
		await get_tree().process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		cpu += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		pahin = maxf(pahin, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	print("KG nopeus %-22s GPU %.1f ms, prosessi %.1f ms (pahin %.1f), ruutu %.1f ms" % [nimi, gpu / 90.0, cpu / 90.0, pahin, (Time.get_ticks_usec() - t0) / 90000.0])


func _nopeus() -> void:
	await _gpu("kävely")
	_peli()
	await _odota(1.0)
	g._yaw = PI
	await _gpu("penkki, tyhjä niitty")
	g.testi_zoom = 1
	await _odota(1.0)
	await _gpu("etsin, tyhjä")
	g.karhut.kello = 94.0
	g.karhut._seuraava = 2
	for i in 700:
		g.karhut.askel(0.05)
		if not _etsi("emo").is_empty() and _etsi("emo").tila == "syo":
			break
	_kohdista(_etsi("emo"), 0.8)
	await _odota(0.5)
	await _gpu("etsin, emo ja pennut")
	g.testi_zoom = 0
	await _odota(1.0)
	await _gpu("penkki, emo ja pennut")
