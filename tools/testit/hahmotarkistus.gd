extends Node3D
## Hahmotarkistus: yhden pelihahmon look kuvina ja mittoina, jotta lookin kuvaus (looks.gd) ja se, mitä ruudulla
## näkyy, voidaan verrata kohta kohdalta: vartalo, asu, hiukset, kasvot, kengät ja asennot.
##   HT_HAHMO=minttu (oletus) | katja | sinikka | sinikka_hattu | sinikka_bikini | helena | helena_bikini | tanssija |
##   glam_mies (miesrunko korvakoruissa) | minttu_pyyhe (rasvanapin hallin look pyyhkeessä)
##   HT_RUNGOT=f_norm,f_bust,f_sinikka: vartalovertailu (sama look eri rungoilla bikineissä ja omassa asussa), ei muuta
##   HT_OSAT=ymp,lahi,asennot,mitat (oletus kaikki): vain osa kuvista
##   HT_KIHARAT=0: ilman tukkaa (korvat ja korvakorut näkyvät), HT_HIUS=<look.hair>: toinen hiusmalli,
##   HT_KAMPAUS=<tyyli>: toinen kampaus (scripts/kampaus.gd TYYLIT)
## Kuvat: ht_ymp_<k> (koko hahmo 8 suunnasta), ht_paa_*, ht_rinta_*, ht_lantio_*, ht_jalat_* (lähikuvat),
## ht_asento_* (kävely, istuminen, kyykky, tanssi). HT-rivit: mitat ja asun tarkistukset; "HT VIKA" = löydös.
## Ajo: tools/testit/aja.sh tscn tools/testit/hahmotarkistus.tscn
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Mpfb := preload("res://scripts/mpfb_rig.gd")

var out := "user://hahmotarkistus"
var cam: Camera3D
var viat := 0
var vuotokuvia := 0  # kuvia, joista vuoto tarkistettiin ja joissa sitä ei ollut
const VUOTO_RAJA := 6  # pikseliä: reunan pehmennys voi värjätä yksittäisen pikselin


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.56, 0.62, 0.7)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.8, 0.82)
	env.environment.ambient_light_energy = 0.75
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 152, 0)  # edestä yläviistosta (hahmon etu on -Z)
	sun.shadow_enabled = true
	add_child(sun)
	var lattia := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	lattia.mesh = pm
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(0.5, 0.5, 0.5)
	lattia.material_override = lm
	add_child(lattia)
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.fov = 30.0
	_run.call_deferred()


func _look(nimi: String) -> Dictionary:
	match nimi:
		"katja":
			return Looks.KATJA
		"sinikka":
			return Looks.sinikka_seura()
		"sinikka_hattu":  # pihan Sinikka: olkihattu tukan päällä
			return Looks.SINIKKA
		"helena":
			return load("res://scripts/cutscene.gd").HELENA
		"helena_bikini":  # laukun bikinit (rikos/helena.gd uitto_look)
			return load("res://scripts/rikos/helena.gd").uitto_look()
		"sinikka_bikini":
			return Looks.sinikka_bikini()
		"tanssija":
			return load("res://scripts/kajaani_baari_interior.gd").STRIPPARI_LOOK
		"glam_mies":  # miesrunko olkihatussa ja korvakoruissa (penkkarien sulhanen morsiuspuvussa, penkkarit_game.gd)
			return {"model": "male", "shirt": Color(0.96, 0.95, 0.93), "pants": Color(0.96, 0.95, 0.93), "hair": "Hair_SimpleParted",
					"height": 1.82, "glam": true}
		"minttu_pyyhe":
			# Rasvanapin hallin Minttu (rasvanappi_game.gd towel_look + crawler3d.gd setup): pyyhe mekon tilalla.
			var lk: Dictionary = load("res://scripts/rasvanappi_game.gd").towel_look(Looks.MINTTU)
			lk.erase("gown")
			lk["shoe"] = "paljas"
			lk["mpfb_shirt"] = "none"
			lk["mpfb_pants"] = "none"
			lk["barefoot"] = true
			lk["_pyyhe"] = true
			return lk
	return Looks.MINTTU


## Hahmo paikalleen ilman liiketyyliä (neutraali asento mittauksiin ja kuviin), asento askelletaan käsin.
func _luo(look: Dictionary, paikka: Vector3, tyyli := false) -> Node3D:
	var ch: Node3D = Looks.make(self, look)
	if look.get("_pyyhe", false):
		Looks.add_towel_wrap(ch, Color(0.95, 0.95, 0.92), false)
	if not tyyli:
		ch.set_tyyli("")
	ch.position = paikka
	ch.set_process(false)
	ch.play("Idle", 0.0)
	ch.anim.seek(0.0, true)
	ch._update_pose(0.0)
	return ch


func _asento(ch: Node3D, animaatio: String, t: float) -> void:
	ch.play(animaatio, 0.0)
	ch.anim.seek(t, true)
	ch._update_pose(0.0)


func _kuva(nimi: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(nimi + ".png"))


## Vuoto kuvasta: vaatteen alle kuuluva iho (mpfb_skin.gdshader peitto_debug: magenta hohto) ei saa näkyä nykyisestä
## kamerasta. Palauttaa magentan pikselien määrän; ilman mekkoa (peitto 0) ei tarkisteta (-1).
func _vuoto(ch: Node3D) -> int:
	var mat: ShaderMaterial = ch.body_mat
	if mat == null or mat.get_shader_parameter("peitto") == null or float(mat.get_shader_parameter("peitto")) <= 0.0:
		return -1
	mat.set_shader_parameter("peitto_debug", true)
	for i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	mat.set_shader_parameter("peitto_debug", false)
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.r > 0.7 and c.b > 0.7 and c.g < 0.35:
				n += 1
	return n


## Kuva nykyisestä kamerasta ja vuototarkistus samasta suunnasta.
func _kuva_ja_vuoto(ch: Node3D, nimi: String) -> void:
	await _kuva(nimi)
	var v: int = await _vuoto(ch)
	if v > VUOTO_RAJA:
		_vika("vuoto %s: mekon alle kuuluvaa ihoa näkyy %d pikseliä" % [nimi, v])
	elif v >= 0:
		vuotokuvia += 1


func _vika(s: String) -> void:
	viat += 1
	print("HT VIKA ", s)


func _run() -> void:
	var nimi := OS.get_environment("HT_HAHMO")
	if nimi == "":
		nimi = "minttu"
	var look := _look(nimi)
	# Kokeilut: HT_KAMPAUS=<tyyli> vaihtaa kampauksen (kampaus.gd), HT_HIUS=<look.hair> vaihtaa hiusmallin ilman
	# kampausta ja HT_KIHARAT=0 jättää tukan kokonaan pois (vertailukuviin).
	if OS.get_environment("HT_HIUS") != "" or OS.get_environment("HT_KIHARAT") == "0" or OS.get_environment("HT_KAMPAUS") != "":
		look = look.duplicate()
		for avain: String in ["curls", "kampaus"]:
			look.erase(avain)
		if OS.get_environment("HT_KAMPAUS") != "":
			look.erase("mpfb_hair")
			look["kampaus"] = OS.get_environment("HT_KAMPAUS")
		elif OS.get_environment("HT_HIUS") != "":
			look["hair"] = OS.get_environment("HT_HIUS")
			look.erase("mpfb_hair")  # lookin oma MPFB-hiusmalli (esim. "none") ei ohita kokeiltavaa
		else:
			look["mpfb_hair"] = "none"  # kalju: korvat ja korvakorut näkyviin
	var rungot := OS.get_environment("HT_RUNGOT").split(",", false)
	if not rungot.is_empty():
		await _rungot(nimi, look, rungot)
		print("HT valmis: vartalovertailu")
		get_tree().quit()
		return
	var osat := OS.get_environment("HT_OSAT").split(",", false)
	var ch := _luo(look, Vector3.ZERO)
	for i in 4:
		await get_tree().process_frame
	ch._update_pose(0.0)
	print("HT %s: runko %s, pituus look %.2f m" % [nimi, Mpfb.kind_for(look), float(look.get("height", 0.0))])
	_osat(ch)
	if osat.is_empty() or osat.has("mitat"):
		_mitat(ch, nimi)
		_korut(ch, nimi)
		_asu(ch, nimi, "Idle")
		# Lepoasento (T-asento, jossa mekko on laskettu): läpimeno täällä on vika mekon muodossa, muualla luupainoissa.
		ch.anim.stop()
		ch.skeleton.reset_bone_poses()
		for i in 2:
			await get_tree().process_frame
		_asu(ch, nimi, "lepo")
		_asento(ch, "Idle", 0.0)
		for i in 2:
			await get_tree().process_frame
	if osat.is_empty() or osat.has("ymp"):
		await _ymparys(ch)
	if osat.is_empty() or osat.has("lahi"):
		await _lahikuvat(ch)
	if osat.is_empty() or osat.has("asennot"):
		await _asennot(ch, nimi)
	print("HT vuoto: %d kuvaa tarkistettu ilman vuotoa" % vuotokuvia)
	print("HT valmis: %s" % ["ei vikoja" if viat == 0 else "%d vikaa" % viat])
	get_tree().quit()


## Näkyvät verkot (mitä hahmolla on päällään): nimi ja pisteiden määrä.
func _osat(ch: Node3D) -> void:
	var s := ""
	for mi: MeshInstance3D in ch.find_children("*", "MeshInstance3D", true, false):
		if mi.is_visible_in_tree() and mi.mesh != null and mi.mesh.get_surface_count() > 0:
			# Valmisverkolla (CylinderMesh: saappaan varsi) ei ole surface_get_array_len-funktiota.
			s += " %s(%s)" % [mi.name, str((mi.mesh as ArrayMesh).surface_get_array_len(0)) if mi.mesh is ArrayMesh else mi.mesh.get_class()]
	print("HT näkyvät verkot:", s)
	var mekko := ch.find_child("Mekko", true, false) as MeshInstance3D
	if mekko != null and mekko.mesh.has_meta("mekko"):
		print("HT mekko: ", mekko.mesh.get_meta("mekko"))


## Koko hahmo kahdeksasta suunnasta (0 = edestä, myötäpäivään ylhäältä katsoen).
func _ymparys(ch: Node3D) -> void:
	_asento(ch, "Idle", 0.0)
	var h: float = _pituus(ch)
	for k in 8:
		var a := TAU * k / 8.0
		cam.look_at_from_position(Vector3(sin(a) * 4.4, h * 0.6, -cos(a) * 4.4), Vector3(0, h * 0.52, 0))
		await _kuva_ja_vuoto(ch, "ht_ymp_%d" % k)


func _lahikuvat(ch: Node3D) -> void:
	_asento(ch, "Idle", 0.0)
	# Kohteet paistetusta verkosta (asennossa): pää = ylimmät 20 cm, jalkaterät = alimmat 10 cm puolittain.
	var pts: PackedVector3Array = _vartalo(ch).vs
	var huippu := 0.0
	for p in pts:
		huippu = maxf(huippu, p.y)
	var paa := Vector3.ZERO
	var pn := 0
	var jalka := [Vector3.ZERO, Vector3.ZERO]
	var jn := [0, 0]
	for p in pts:
		if p.y > huippu - 0.2:
			paa += p
			pn += 1
		elif p.y < 0.1:
			var k := 0 if p.x > 0.0 else 1
			jalka[k] += p
			jn[k] += 1
	paa = ch.to_global(paa / maxf(pn, 1.0))
	var rinta: Vector3 = ch.to_global(ch.bone_position("spine_03"))
	var lantio: Vector3 = ch.to_global(ch.bone_position("pelvis")) + Vector3(0, -0.08, 0)
	var jv: Vector3 = ch.to_global((jalka[0] as Vector3) / maxf(jn[0], 1.0))
	var jo: Vector3 = ch.to_global((jalka[1] as Vector3) / maxf(jn[1], 1.0))
	var jalat := (jv + jo) * 0.5
	# [nimi, kohde, etäisyys, suunnat (aste: 0 = edestä), kameran nosto]
	var sarjat := [["paa", paa, 0.85, [0, 45, 90, 180, 270], 0.03], ["rinta", rinta, 1.25, [0, 45, 90, 180], 0.1],
		["lantio", lantio, 1.6, [0, 45, 90, 135, 180, 270], 0.1], ["jalat", jalat, 1.3, [0, 60, 180], 0.3],
		["jalka_v", jv, 0.6, [0, 90, 270], 0.2], ["jalka_o", jo, 0.6, [0, 90, 270], 0.2]]
	for s: Array in sarjat:
		for kulma: int in s[3]:
			var a := deg_to_rad(float(kulma))
			var kohde: Vector3 = s[1]
			cam.look_at_from_position(kohde + Vector3(sin(a) * float(s[2]), float(s[4]), -cos(a) * float(s[2])), kohde)
			await _kuva("ht_%s_%d" % [s[0], kulma])
	# Mekon halkio läheltä: kohde halkion reunan puolivälistä (mekon ruudukon sarake 0).
	var mekko := ch.find_child("Mekko", true, false) as MeshInstance3D
	if mekko != null and mekko.mesh.has_meta("mekko"):
		var mt: Dictionary = mekko.mesh.get_meta("mekko")
		var mv: PackedVector3Array = _paistettu(ch, mekko).vs
		var cols := int(mt.segs) + 1
		var hr := 0
		while hr < int(mt.rivit) - 1 and float(mt.ys[hr]) > float(mt.y_halkio):
			hr += 1
		var hk: Vector3 = ch.to_global((mv[hr * cols] + mv[(int(mt.rivit) - 1) * cols] + mv[(int(mt.rivit) - 1) * cols + cols - 1]) / 3.0)
		for kulma: int in [330, 0, 35, 70]:
			var a := deg_to_rad(float(kulma))
			cam.look_at_from_position(hk + Vector3(sin(a) * 0.75, 0.08, -cos(a) * 0.75), hk)
			await _kuva("ht_halkio_%d" % kulma)
	# Jalkaterät suoraan ylhäältä (kengän muoto, varpaat): kamera kummankin jalan päällä erikseen.
	for k in 2:
		var j: Vector3 = jv if k == 0 else jo
		cam.look_at_from_position(j + Vector3(0, 0.75, 0.0), j, Vector3(0, 0, -1))
		await _kuva("ht_jalka_%s_ylta" % ("v" if k == 0 else "o"))


func _asennot(ch: Node3D, nimi: String) -> void:
	var h: float = _pituus(ch)
	# [nimi, animaatio, aika, istuinkorkeus]
	var lista := [["kavely_a", "Walk", 0.1], ["kavely_b", "Walk", 0.35], ["kavely_c", "Walk", 0.6], ["kavely_d", "Walk", 0.85],
		["istuu", "Sitting_Idle", 0.0], ["kyykky", "Crouch_Idle", 0.0], ["tanssi_a", "Dance", 0.4], ["tanssi_b", "Dance", 1.3],
		["juoksu", "Jog_Fwd", 0.2]]
	for l: Array in lista:
		if not ch.anim.has_animation(l[1]):
			print("HT asento %s: animaatiota %s ei ole, ei tarkistettu" % [l[0], l[1]])
			continue
		_asento(ch, l[1], l[2])
		for i in 2:
			await get_tree().process_frame  # luuston asento on paistettavissa vasta seuraavassa ruudussa
		_asu(ch, nimi, l[0])
		for kulma: int in [0, 90, 180]:
			var a := deg_to_rad(float(kulma) + 25.0)
			cam.look_at_from_position(Vector3(sin(a) * 3.6, h * 0.62, -cos(a) * 3.6), Vector3(0, h * 0.45, 0))
			await _kuva_ja_vuoto(ch, "ht_asento_%s_%d" % [l[0], kulma])
	# Pelin seisonta ja kävely liiketyylillä (jos lookissa on tyyli): asento asettuu ajan kanssa.
	var look := _look(nimi)
	if look.has("tyyli"):
		ch.set_tyyli(look.tyyli, look.get("tyyli_paino", 1.0))
		for l: Array in [["tyyli_seisoo", "Idle", 3.0], ["tyyli_kavely", "Walk_Formal", 1.6]]:
			ch.play(l[1], 0.0, 0.8 if l[1] != "Idle" else 1.0)
			var t := 0.0
			while t < float(l[2]):
				ch._update_pose(1.0 / 60.0)
				t += 1.0 / 60.0
			for i in 2:
				await get_tree().process_frame
			_asu(ch, nimi, l[0])
			for kulma: int in [0, 90, 180]:
				var a := deg_to_rad(float(kulma) + 25.0)
				cam.look_at_from_position(Vector3(sin(a) * 3.6, h * 0.62, -cos(a) * 3.6), Vector3(0, h * 0.45, 0))
				await _kuva_ja_vuoto(ch, "ht_asento_%s_%d" % [l[0], kulma])
		ch.set_tyyli("")


func _pituus(ch: Node3D) -> float:
	var pts := _vartalo(ch)
	var h := 0.0
	for p: Vector3 in pts.vs:
		h = maxf(h, p.y)
	return h


## Paistettu vartaloverkko hahmon avaruudessa (etu -Z, metrit): vs = pisteet, ix = kolmiot, ok = 1 ellei käden piste.
func _vartalo(ch: Node3D) -> Dictionary:
	return _paistettu(ch, ch.body_mi, true)


func _paistettu(ch: Node3D, mi: MeshInstance3D, kadet_pois := false) -> Dictionary:
	var baked := mi.bake_mesh_from_current_skeleton_pose()
	var a: Array = baked.surface_get_arrays(0)
	var bv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bn: PackedVector3Array = a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var xf := ch.global_transform.affine_inverse() * mi.global_transform
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var ok := PackedByteArray()
	vs.resize(bv.size())
	ns.resize(bn.size())
	ok.resize(bv.size())
	ok.fill(1)
	for v in bv.size():
		vs[v] = xf * bv[v]
		if v < bn.size():
			ns[v] = (xf.basis * bn[v]).normalized()
	if kadet_pois:
		var src: Dictionary = Pose._src_arrays(mi)
		var skin: Skin = mi.skin
		var arm := {}
		for b in skin.get_bind_count():
			var nm := str(skin.get_bind_name(b))
			if nm == "":
				nm = ch.skeleton.get_bone_name(skin.get_bind_bone(b))
			for w in ["arm", "hand", "thumb", "index", "middle", "ring", "pinky"]:
				if nm.contains(w):
					arm[b] = true
		var per: int = src.per
		for v in bv.size():
			var best := 0
			for k in per:
				if src.bw[v * per + k] > src.bw[v * per + best]:
					best = k
			if arm.has(src.bi[v * per + best]):
				ok[v] = 0
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	return {"vs": vs, "ns": ns, "ix": ix, "ok": ok}


## Vaakaleike korkeudelta y: [kuperan verhon piiri, leveys, syvyys, etupinta (-z max keskellä)].
func _leike(m: Dictionary, y: float) -> Array:
	var sl := PackedVector2Array()
	var front := -INF
	var vs: PackedVector3Array = m.vs
	var ix: PackedInt32Array = m.ix
	var ok: PackedByteArray = m.ok
	for t in range(0, ix.size(), 3):
		if ok[ix[t]] == 0 or ok[ix[t + 1]] == 0 or ok[ix[t + 2]] == 0:
			continue
		for e in 3:
			var p0: Vector3 = vs[ix[t + e]]
			var p1: Vector3 = vs[ix[t + (e + 1) % 3]]
			if (p0.y - y) * (p1.y - y) < 0.0:
				var q := p0.lerp(p1, (y - p0.y) / (p1.y - p0.y))
				sl.append(Vector2(q.x, q.z))
				if absf(q.x) < 0.2:
					front = maxf(front, -q.z)
	if sl.size() < 3:
		return [0.0, 0.0, 0.0, 0.0]
	var h := Geometry2D.convex_hull(sl)
	var l := 0.0
	var mn := Vector2(INF, INF)
	var mx := Vector2(-INF, -INF)
	for i in h.size() - 1:
		l += h[i].distance_to(h[i + 1])
		mn = mn.min(h[i])
		mx = mx.max(h[i])
	return [l, mx.x - mn.x, mx.y - mn.y, front]


## Vartalon mitat senttimetreinä (mittanauha = vaakaleikkeen kupera verho, kädet pois): rinnanympärys, alaympärys,
## vyötärö (kapein kohta rinnan alla) ja lantio (levein kohta vyötärön alla). Palauttaa sanakirjan.
func _mitat(ch: Node3D, nimi: String) -> Dictionary:
	var m := _vartalo(ch)
	var tall := 0.0
	for p: Vector3 in m.vs:
		tall = maxf(tall, p.y)
	var prof := []
	var y := 0.4 * tall
	while y < 0.9 * tall:
		var l := _leike(m, y)
		prof.append([y, l[0], l[1], l[2], l[3]])
		y += 0.005
	var neck := 0
	for i in prof.size():
		if prof[i][0] > 0.78 * tall and (neck == 0 or prof[i][1] < prof[neck][1]):
			neck = i
	var top := -1
	for i in prof.size():
		var yy: float = prof[i][0]
		if yy > prof[neck][0] - 0.35 and yy < prof[neck][0] - 0.12 and (top < 0 or prof[i][4] > prof[top][4]):
			top = i
	var steep := top
	for i in range(top, maxi(top - 30, 1), -1):
		if prof[i][4] - prof[i - 1][4] > prof[steep][4] - prof[steep - 1][4]:
			steep = i
	var under := steep - 1
	while under > 1 and prof[under - 1][4] < prof[under][4] - 0.001:
		under -= 1
	var haara: float = ch.bone_position("thigh_l").y - 0.07
	var waist := under
	for i in range(under, 0, -1):
		if prof[i][0] < haara + 0.12:
			break
		if prof[i][1] < prof[waist][1]:
			waist = i
	var hip := waist
	for i in range(waist, 0, -1):
		if prof[i][0] < haara:
			break
		if prof[i][1] > prof[hip][1]:
			hip = i
	var d := {"pituus": tall, "rinta": prof[top][1] * 100.0, "ala": prof[under][1] * 100.0, "vyotaro": prof[waist][1] * 100.0,
		"lantio": prof[hip][1] * 100.0, "ulkonema": (prof[top][4] - prof[under][4]) * 100.0,
		"y_rinta": prof[top][0], "y_ala": prof[under][0], "y_vyotaro": prof[waist][0], "y_lantio": prof[hip][0]}
	print("HT mitat %s: pituus %.3f m, rinta %.1f cm (y %.2f), alaympärys %.1f (y %.2f), vyötärö %.1f (y %.2f), lantio %.1f (y %.2f); rinta-ala %.1f, ulkonema %.1f, vyötärö/lantio %.2f" % [
		nimi, tall, d.rinta, d.y_rinta, d.ala, d.y_ala, d.vyotaro, d.y_vyotaro, d.lantio, d.y_lantio, d.rinta - d.ala, d.ulkonema,
		d.vyotaro / maxf(d.lantio, 1.0)])
	return d


## Asun tarkistus nykyasennossa: mekon (verkko "Mekko", scripts/mekko.gd) alle jäävä vartalo ei saa tulla kankaan läpi.
## Mekko on ruudukko (rivit korkeuden, sarakkeet kulman mukaan), joten vartalon piste löytää kohtansa lepoasennon
## paikasta. Pisteestä ammutaan säde kohdan ruudun normaalin suuntaan (ulos) ja takaisin lähiruutujen kolmioihin:
## osuma ulkona = kangas peittää (rako), osuma vain sisällä = piste on kankaan ulkopuolella (läpimeno), ei osumaa =
## avoin kohta (halkio, reunat). Hyllyntä ei ole mukana (varjostimessa), tarkistus koskee asentoa.
## Korvakorut (Looks.add_glam): rengas roikkuu korvanlehdestä eikä mene ihon sisään. Lehden paikka tulostetaan pään
## avaruudessa (kasvot -Z); vara alle 1 mm on vika (Looks.koru_vara on likiarvo, tarkkuus verkon pistevälin luokkaa).
func _korut(ch: Node3D, nimi: String) -> void:
	var koruja := ch.find_children("Korvakoru", "Node3D", true, false).size()
	if koruja == 0:
		return
	if koruja != 2:
		_vika("%s: korvakoruja %d, pitää olla 2" % [nimi, koruja])
	var lehdet: Dictionary = Looks.korvanlehdet(ch)
	var varat: Dictionary = Looks.koru_vara(ch)
	for s: float in [-1.0, 1.0]:
		var l: Vector3 = lehdet[s]
		if not varat.has(s):
			print("HT koru %s %s: lehti (%.3f, %.3f, %.3f), varaa ei mitattu (ei MPFB-runko)" % [nimi, "oikea" if s > 0.0 else "vasen", l.x, l.y, l.z])
			continue
		var v: Dictionary = varat[s]
		print("HT koru %s %s: lehti (%.3f, %.3f, %.3f), vara ihoon %.1f mm kohdassa (%.3f, %.3f, %.3f)" % [nimi, "oikea" if s > 0.0 else "vasen",
				l.x, l.y, l.z, v.vara * 1000.0, v.kohta.x, v.kohta.y, v.kohta.z])
		if v.vara < 0.001:
			_vika("%s: %s korvakoru ihon sisällä tai kiinni (vara %.1f mm)" % [nimi, "oikea" if s > 0.0 else "vasen", v.vara * 1000.0])
	if OS.get_environment("KORVA_LOKI") != "":  # renkaan kulman valintaan: vara eri kulmilla (0 = pään sivun suuntainen)
		for aste in range(0, 91, 10):
			var v: Dictionary = Looks.koru_vara(ch, deg_to_rad(float(aste)))[1.0]
			print("HT koru %s kulma %2d: vara %.1f mm kohdassa (%.3f, %.3f, %.3f)" % [nimi, aste, v.vara * 1000.0, v.kohta.x, v.kohta.y, v.kohta.z])
	if absf((lehdet[-1.0] as Vector3).y - (lehdet[1.0] as Vector3).y) > 0.004:
		_vika("%s: korvanlehdet eri korkeudella (%.1f mm)" % [nimi, absf((lehdet[-1.0] as Vector3).y - (lehdet[1.0] as Vector3).y) * 1000.0])


func _asu(ch: Node3D, nimi: String, tila: String) -> void:
	var mekko := ch.find_child("Mekko", true, false) as MeshInstance3D
	if mekko == null or not mekko.is_visible_in_tree():
		return
	if not mekko.mesh.has_meta("mekko"):
		print("HT asu %s %s: mekolla ei ruudukon tietoja, ei tarkistettu" % [nimi, tila])
		return
	var mt: Dictionary = mekko.mesh.get_meta("mekko")
	var ys: PackedFloat32Array = mt.ys
	var cz: PackedFloat32Array = mt.cz
	var segs: int = mt.segs
	var cols := segs + 1
	var n := ys.size()
	var lepo_m: PackedVector3Array = mekko.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var q: PackedVector3Array = _paistettu(ch, mekko).vs
	var body: MeshInstance3D = ch.body_mi
	# Vartalon kaikki pinnat (runko, nännit, ...): lepopaikat ja paikat asennossa samassa järjestyksessä.
	var lepo_b := PackedVector3Array()
	var bv := PackedVector3Array()
	var paist := body.bake_mesh_from_current_skeleton_pose()
	var xf := ch.global_transform.affine_inverse() * body.global_transform
	# Mekon alla iho on vedetty sisään (mpfb_skin.gdshader peitto, CUSTOM2.r): sama siirto tässä, normaalin suuntaan.
	var peitto := 0.0
	if ch.body_mat != null and ch.body_mat.get_shader_parameter("peitto") != null:
		peitto = float(ch.body_mat.get_shader_parameter("peitto"))
	var siirretty := 0
	var vedetty := PackedByteArray()  # 1 = sisään vedetty piste (paino yli 0,5): vuoto tarkistetaan kuvasta (_vuoto)
	for si in body.mesh.get_surface_count():
		var la: Array = body.mesh.surface_get_arrays(si)
		var pa: Array = paist.surface_get_arrays(si)
		var c2: PackedByteArray = la[Mesh.ARRAY_CUSTOM2] if la[Mesh.ARRAY_CUSTOM2] is PackedByteArray else PackedByteArray()
		var pvs: PackedVector3Array = pa[Mesh.ARRAY_VERTEX]
		var pns: PackedVector3Array = pa[Mesh.ARRAY_NORMAL]
		lepo_b.append_array(la[Mesh.ARRAY_VERTEX])
		for i in pvs.size():
			var pv := pvs[i]
			var on := peitto > 0.0 and c2.size() == pvs.size() * 4 and c2[i * 4] > 127
			if peitto > 0.0 and c2.size() == pvs.size() * 4 and c2[i * 4] > 0:
				pv -= pns[i] * (peitto * c2[i * 4] / 255.0)
			if on:
				siirretty += 1
			vedetty.append(1 if on else 0)
			bv.append(xf * pv)
	if bv.size() != lepo_b.size() or q.size() != lepo_m.size():
		print("HT asu %s %s: paistetun verkon pistemäärä ei täsmää, ei tarkistettu" % [nimi, tila])
		return
	# Ruutujen normaalit asennossa; etumerkki lepoasennosta (ulospäin rivin keskeltä).
	var norm := PackedVector3Array()
	norm.resize((n - 1) * segs)
	for r in n - 1:
		for j in segs:
			var i00 := r * cols + j
			var lr := (lepo_m[i00 + 1] - lepo_m[i00]).cross(lepo_m[i00 + cols] - lepo_m[i00])
			var keski := lepo_m[i00] - Vector3(0.0, lepo_m[i00].y, cz[r])
			var pn := (q[i00 + 1] - q[i00]).cross(q[i00 + cols] - q[i00]).normalized()
			norm[r * segs + j] = pn if lr.dot(keski) > 0.0 else -pn
	var alla := 0
	var avoin := 0
	var lapi := 0
	var syvin := 0.0
	var paikka := Vector3.ZERO
	var rako_max := 0.0
	var rako_sum := 0.0
	var osat := {"ylä": 0, "lantio": 0, "hame": 0}
	var lista: Array = []  # [syvyys, lepopaikka]
	for v in bv.size():
		var y := lepo_b[v].y
		if vedetty[v] == 1 or absf(lepo_b[v].x) > 0.3 or y < float(mt.y_hem) + 0.012 or y > float(mt.y_top) - 0.008:
			continue  # sisään vedetty iho tarkistetaan kuvasta; T-asennon kädet ovat mekon yläreunan yläpuolella
		var r := 0
		while r < n - 2 and ys[r + 1] > y:
			r += 1
		var kulma := fposmod(atan2(lepo_b[v].z - cz[r], lepo_b[v].x) - float(mt.halkio_kulma), TAU)
		var c := clampi(int(kulma / TAU * segs), 0, segs - 1)
		if y < float(mt.y_halkio) and (c < 7 or c >= segs - 7):
			avoin += 1  # halkion aukko: reisi saa näkyä
			continue
		var d := norm[r * segs + c]
		var ulos := INF
		var sisaan := INF
		for rr in range(maxi(r - 2, 0), mini(r + 3, n - 1)):
			for dc in range(-3, 4):
				var j := (c + dc + segs) % segs
				var i00 := rr * cols + j
				for kolmio: Array in [[i00, i00 + 1, i00 + cols], [i00 + 1, i00 + cols + 1, i00 + cols]]:
					var h1: Variant = Geometry3D.ray_intersects_triangle(bv[v] - d * 0.0001, d, q[kolmio[0]], q[kolmio[1]], q[kolmio[2]])
					if h1 != null:
						ulos = minf(ulos, (h1 as Vector3).distance_to(bv[v]))
					var h2: Variant = Geometry3D.ray_intersects_triangle(bv[v], -d, q[kolmio[0]], q[kolmio[1]], q[kolmio[2]])
					if h2 != null:
						sisaan = minf(sisaan, (h2 as Vector3).distance_to(bv[v]))
		if ulos < INF:
			alla += 1
			rako_max = maxf(rako_max, ulos)
			rako_sum += ulos
		elif sisaan < 0.05:
			alla += 1
			if sisaan > 0.001:
				lapi += 1
				osat["ylä" if y > float(mt.y_vyotaro) else ("lantio" if y > float(mt.y_halkio) else "hame")] += 1
				lista.append([sisaan, lepo_b[v]])
				if OS.get_environment("HT_ASU_LOKI") != "" and lista.size() <= 4:
					var rb := Vector2(lepo_b[v].x, lepo_b[v].z - cz[r]).length()
					var txt := ""
					for rr in range(maxi(r - 1, 0), mini(r + 3, n)):
						var pm := lepo_m[rr * cols + c]
						var pm2 := lepo_m[rr * cols + c + 1]
						txt += " [rivi %d y %.3f: %.1f / %.1f cm]" % [rr, pm.y, Vector2(pm.x, pm.z - cz[rr]).length() * 100.0,
							Vector2(pm2.x, pm2.z - cz[rr]).length() * 100.0]
					print("HT asu piste (%.3f, %.3f, %.3f) rivi %d sarake %d: vartalon säde %.1f cm, mekon säteet%s, normaali %s, asennossa %s" % [
						lepo_b[v].x, lepo_b[v].y, lepo_b[v].z, r, c, rb * 100.0, txt, d, bv[v]])
				if sisaan > syvin:
					syvin = sisaan
					paikka = lepo_b[v]
		else:
			avoin += 1
	var s := "HT asu %s %s: näkyvän ihon pisteitä mekon alla %d (avoimia %d; sisään vedettyjä %d tarkistetaan kuvasta), läpi %d (ylä %d, lantio %d, hame %d), syvin %.1f mm (lepo %.2f, %.2f, %.2f); rako keskim. %.1f mm, suurin %.1f mm" % [
		nimi, tila, alla, avoin, siirretty, lapi, osat["ylä"], osat["lantio"], osat["hame"], syvin * 1000.0, paikka.x, paikka.y, paikka.z,
		rako_sum / maxf(alla - lapi, 1.0) * 1000.0, rako_max * 1000.0]
	if lapi > 0:
		_vika(s.trim_prefix("HT "))
		lista.sort_custom(func(x: Array, z: Array) -> bool: return x[0] > z[0])
		var rivi := ""
		for k in mini(lista.size(), 12):
			var lp: Vector3 = lista[k][1]
			rivi += " %.1f mm (%.3f, %.3f, %.3f)" % [float(lista[k][0]) * 1000.0, lp.x, lp.y, lp.z]
		print("HT asu läpimenot (syvyys, lepopaikka):", rivi)
	else:
		print(s)


## Vartalovertailu: sama look jokaisella rungolla, ylärivi (takana) omassa asussa ja eturivi bikineissä.
func _rungot(nimi: String, look: Dictionary, rungot: PackedStringArray) -> void:
	var hahmot: Array = []
	var vali := 0.95
	for i in rungot.size():
		var x := -(i - (rungot.size() - 1) * 0.5) * vali  # kamera katsoo +Z:aan: -X on kuvassa oikealla
		var bl := look.duplicate()
		bl["mpfb_kind"] = rungot[i]
		bl.merge({"string_bikini": true, "shoe": "paljas", "barefoot": true}, true)
		for k in ["crop_y", "tube_y", "sleeve_x", "shorts_y", "gown", "skirt", "denim", "belt_y", "tyyli"]:
			bl.erase(k)
		var ch := _luo(bl, Vector3(x, 0, 0))
		hahmot.append(ch)
	for i in 4:
		await get_tree().process_frame
	for i in rungot.size():
		hahmot[i]._update_pose(0.0)
		_mitat(hahmot[i], "%s %s" % [nimi, rungot[i]])
	var lev := vali * rungot.size()
	for kulma: int in [0, 90, 180, 45]:
		for ch: Node3D in hahmot:
			ch.rotation.y = deg_to_rad(float(kulma))
			ch._update_pose(0.0)
		cam.look_at_from_position(Vector3(0, 1.0, -(2.2 + lev * 1.15)), Vector3(0, 0.84, 0))
		await _kuva("ht_rungot_%d" % kulma)
