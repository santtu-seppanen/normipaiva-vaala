extends Node3D
## Pitkän tukan heilunta (scripts/heilunta.gd, docs/heilunta.md): jokainen heiluva tyyli ja miehen pitkä tukka liikkeissä
## seisonta, kävely, hölkkä, juoksu, pyörähdys, äkkipysähdys ja selän taivutus taakse. Asento askelletaan käsin (1/60 s),
## joten luvut toistuvat. Tarkistukset (TESTI VIKA):
##   - lyhyt tukka ja nuttura eivät heilu, pitkät heiluvat, heilunnan painot säilyvät hatun alla
##   - latva liikkuu liikkeessä vähintään LIIKE_MM ja pysyy rajassa, seisoessa lähes paikallaan
##   - pysähdyksen jälkeen tukka asettuu LEPO_S sekunnissa
##   - liimattuna ihon ulkopuolella olevat hiukset eivät mene heiluessa ihon sisään (enintään LAPI_MM)
##   - tukka ei veny (heiluvan osan pituus muuttuu enintään VENYMA_OSUUS)
##   - sama tulos eri ruutunopeuksilla (30, 60 ja 144)
## Kuvat <tyyli>_<liike>_<suunta>: vasemmalla liimattu (vanha), oikealla heiluva, latvan ääriasennossa.
## TH_TYYLIT=hevari,ponnari (oletus kaikki). Ajo: aja.sh tscn tools/testit/tukan_heilunta.tscn; video: aja.sh --video tscn ...
const Looks := preload("res://scripts/looks.gd")
const Kampaus := preload("res://scripts/kampaus.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const B := preload("res://scripts/build.gd")

const DT := 1.0 / 60.0
const VALI := 0.45
# nimi, klippi, vauhti (m/s), lämmittely (s), mittaus (s), pienin latvan liike (mm, huipusta huippuun)
const LIIKKEET := [
	["seisonta", "Idle", 0.0, 2.0, 2.0, 0.0],
	["kavely", "Walk", 1.3, 3.0, 3.0, 10.0],
	["holkka", "Jog_Fwd", 3.0, 3.0, 3.0, 25.0],
	["juoksu", "Sprint", 5.0, 3.0, 3.0, 25.0],
	["pyorahdys", "Idle", 0.0, 1.0, 2.0, 25.0],
	["taakse", "Idle", 0.0, 1.0, 2.0, 25.0],
]
const SEISO_MM := 15.0
const LEPO_S := 3.0
const LEPO_MM := 4.0
const LAPI_MM := 10.0  # hiuspisteet, jotka ovat liimattuna ihon ulkopuolella (tukka on 15–30 mm paksu)
const VENYMA_OSUUS := 0.08

var out := "user://tukan_heilunta"
var cam: Camera3D
var viat := 0
var tulokset := []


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
	sun.rotation_degrees = Vector3(-42, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	B.mesh(self, B.boxm(Vector3(12, 0.1, 200)), Vector3(0, -0.05, -60), Color(0.42, 0.45, 0.42))
	for i in 190:
		B.mesh(self, B.boxm(Vector3(12, 0.004, 0.03)), Vector3(0, 0.001, 30.0 - i), Color(0.32, 0.35, 0.32))
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.fov = 30.0
	if OS.has_feature("movie"):
		_video.call_deferred()
	else:
		_run.call_deferred()


func _vika(s: String) -> void:
	viat += 1
	print("TESTI VIKA %s" % s)


func _look(tyyli: String) -> Dictionary:
	if tyyli == "mies":
		return {"shirt": Color(0.12, 0.12, 0.14), "pants": Color(0.15, 0.2, 0.35), "shoes": Color(0.1, 0.1, 0.1), "shoe": "lenkkari",
			"hair": "Hair_Long", "hair_color": Color(0.3, 0.2, 0.12), "height": 1.82}
	var varit := {"hevari": Color(0.05, 0.05, 0.06), "glamour": Color(0.55, 0.16, 0.08), "pommi": Color(0.95, 0.86, 0.6), "permis": Color(0.3, 0.18, 0.1),
		"ponnari": Color(0.5, 0.32, 0.18), "letti": Color(0.8, 0.62, 0.34)}
	return {"model": "female", "shirt": Color(0.3, 0.45, 0.6), "pants": Color(0.2, 0.22, 0.3), "shoes": Color(0.9, 0.9, 0.9), "shoe": "lenkkari",
		"hair": "Hair_Long", "hair_color": varit.get(tyyli, Color(0.42, 0.26, 0.15)), "height": 1.68, "kampaus": tyyli}


func _luo(tyyli: String, x: float, irti := true) -> Node3D:
	var c := Looks.make(self, _look(tyyli))
	c.position = Vector3(x, 0, 0)
	c.set_process(false)
	if not irti:
		c.heilunta = null
	return c


func _alusta(c: Node3D, l: Array) -> void:
	c.position = Vector3(c.position.x, 0, 0)
	c.rotation = Vector3.ZERO
	c.clear_ik()
	for b: String in ["spine_01", "spine_02", "spine_03"]:
		c.set_override(b, Vector3.RIGHT, 0.0)
	c.play(l[1], 0.0, 1.0)
	c.anim.seek(0.0, true)  # sama klippi jatkaisi kesken: molemmat hahmot samaan vaiheeseen
	if c.heilunta != null:
		c.heilunta.nollaa()


## Yksi askel: liike, animaatio ja jouset (kuten Character._process).
func _askel(c: Node3D, l: Array, t: float, dt: float) -> void:
	c.position.z -= float(l[2]) * dt
	if l[0] == "pyorahdys":  # kierros 0,8 sekunnissa, sitten seis
		c.rotation.y = TAU * smoothstep(1.0, 1.8, t)
	elif l[0] == "taakse":  # selkä taakse 40 astetta, ylös ja uudestaan
		var a := deg_to_rad(40.0) * smoothstep(0.0, 1.0, 0.5 - 0.5 * cos(TAU * maxf(t - 1.0, 0.0) / 2.0))
		for b: String in ["spine_01", "spine_02", "spine_03"]:
			c.set_override(b, Vector3.RIGHT, a / 3.0)
	c._process(dt)


func _latva(c: Node3D) -> Vector3:
	return c.heilunta.siirto(_latvan_lepo(c), 1.0)


func _latvan_lepo(c: Node3D) -> Vector3:
	var h: Dictionary = c.heilunta.tiedot
	return Vector3(0.0, float(h.alku) - float(h.pituus), float(h.akseli) - 0.12)


func _hiusverkko(c: Node3D) -> MeshInstance3D:
	for n in c.skeleton.get_children():
		if n is MeshInstance3D and n.visible and n.has_meta("kampaus_alku"):
			return n
	return null


## Tukan ja vartalon verkot luurangon avaruudessa: lepopaikat, sidonnat ja vartalon pisteet normaaleineen harvennettuna.
func _data(c: Node3D) -> Dictionary:
	var mi := _hiusverkko(c)
	var d := {"hius": [], "keho": []}
	for pari: Array in [[mi, "hius"], [c.body_mi, "keho"]]:
		var m: MeshInstance3D = pari[0]
		for s in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var bs: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var ws: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var per := bs.size() / vs.size()
			for k in vs.size():
				var r := {"v": vs[k], "n": ns[k], "b": bs.slice(k * per, k * per + per), "w": ws.slice(k * per, k * per + per)}
				if pari[1] == "hius":
					var c0: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
					var c1: PackedByteArray = a[Mesh.ARRAY_CUSTOM1]
					r.lepo = Vector3(c0[k * 4], c0[k * 4 + 1], c0[k * 4 + 2])
					r.irti = c1[k * 4] / 255.0
					var h: Dictionary = c.heilunta.tiedot
					if r.irti == 0.0 or r.lepo.y > float(h.alku) - 0.04 or r.lepo.y < float(h.alku) - float(h.pituus) or k % 3 != 0:
						continue
				elif vs[k].y < 0.85 or vs[k].y > 1.55 or absf(vs[k].x) > 0.24:
					continue
				(d[pari[1]] as Array).append(r)
	return d


func _nahka(c: Node3D, mi: MeshInstance3D, rivit: Array) -> Array:
	var sk: Skeleton3D = c.skeleton
	var xf := []
	for i in mi.skin.get_bind_count():
		var b := sk.find_bone(mi.skin.get_bind_name(i)) if mi.skin.get_bind_name(i) != &"" else mi.skin.get_bind_bone(i)
		xf.append(sk.get_bone_global_pose(b) * mi.skin.get_bind_pose(i))
	var r := []
	for k: Dictionary in rivit:
		var p := Vector3.ZERO
		var n := Vector3.ZERO
		for j in (k.b as PackedInt32Array).size():
			if k.w[j] > 0.0:
				p += (xf[k.b[j]] as Transform3D) * (k.v as Vector3) * float(k.w[j])
				n += (xf[k.b[j]] as Transform3D).basis * (k.n as Vector3) * float(k.w[j])
		r.append([p, n.normalized()])
	return r


## Suurin syvyys ihon sisällä (mm): liimattuna ja heiluvana. Lähin ihon piste ja sen normaali (pisteväli n. 1 cm).
func _lapi(c: Node3D, d: Dictionary) -> Array:
	var keho := _nahka(c, c.body_mi, d.keho)
	var hius := _nahka(c, _hiusverkko(c), d.hius)
	var ruudukko := {}
	for k: Array in keho:
		var a := Vector3i(((k[0] as Vector3) / 0.04).floor())
		if not ruudukko.has(a):
			ruudukko[a] = []
		ruudukko[a].append(k)
	var pahin := [0.0, 0.0, 0.0]  # liimattu, heiluva, levossa ulkona olevat heiluessa
	for i in hius.size():
		var syv := []
		for q: Vector3 in [hius[i][0], (hius[i][0] as Vector3) + c.heilunta.siirto(d.hius[i].lepo, d.hius[i].irti)]:
			var paras := INF
			var e := 0.0
			var a := Vector3i((q / 0.04).floor())
			for dx in [-1, 0, 1]:
				for dy in [-1, 0, 1]:
					for dz in [-1, 0, 1]:
						for k: Array in ruudukko.get(a + Vector3i(dx, dy, dz), []):
							var m := q.distance_squared_to(k[0])
							if m < paras:
								paras = m
								e = -(q - (k[0] as Vector3)).dot(k[1])
			syv.append(maxf(e, 0.0) * 1000.0 if paras < INF else 0.0)
		pahin[0] = maxf(pahin[0], syv[0])
		pahin[1] = maxf(pahin[1], syv[1])
		if syv[0] < 1.0:
			pahin[2] = maxf(pahin[2], syv[1])
	return pahin


## Heiluvan osan pituus keskilinjalla (tyvestä latvaan) suhteessa lepoasentoon.
func _venyma(c: Node3D) -> float:
	var h: Dictionary = c.heilunta.tiedot
	var ed := Vector3.ZERO
	var pit := 0.0
	for i in 21:
		var p := Vector3(0.0, float(h.alku) - float(h.pituus) * i / 20.0, float(h.akseli) - 0.12)
		var q: Vector3 = (c.heilunta.u.kanta as Basis) * p + c.heilunta.siirto(p, 1.0)
		if i > 0:
			pit += q.distance_to(ed)
		ed = q
	return pit / float(h.pituus) - 1.0


func _shot(tag: String, c: Node3D, suunta: String) -> void:
	var k := Vector3(0.0, 1.33, c.position.z)
	var s: Vector3 = {"takaa": Vector3(0, 0.1, 2.7), "sivulta": Vector3(-2.7, 0.1, 0.35), "viistosta": Vector3(1.7, 0.15, 2.1)}[suunta]
	cam.position = k + s
	cam.look_at(k)
	await get_tree().process_frame
	await Ruutu.kuva(self, "%s/%s_%s.png" % [out, tag, suunta])


func _mittaa(tyyli: String, b: Node3D, d: Dictionary, l: Array) -> void:
	_alusta(b, l)
	var t := 0.0
	var lo := Vector3.INF
	var hi := -Vector3.INF
	var suurin := 0.0
	var hetki := 0.0
	var lapi := [0.0, 0.0, 0.0]
	var veny := Vector2.ZERO
	var n := 0
	while t < float(l[3]) + float(l[4]):
		_askel(b, l, t, DT)
		t += DT
		if t < float(l[3]):
			continue
		var x := _latva(b)
		lo = lo.min(x)
		hi = hi.max(x)
		if x.length() > suurin:
			suurin = x.length()
			hetki = t
		var v := _venyma(b)
		veny = Vector2(minf(veny.x, v), maxf(veny.y, v))
		if n % 12 == 0:
			var s := _lapi(b, d)
			for i in 3:
				lapi[i] = maxf(lapi[i], s[i])
		n += 1
	var liike := (hi - lo) * 1000.0
	var iso := maxf(liike.x, maxf(liike.y, liike.z))
	print("HEILUNTA %s %s: latva x %.0f y %.0f z %.0f mm, suurin siirto %.0f mm, venymä %.1f..%.1f %%, ihon sisällä liimattu %.1f heiluva %.1f ulkoa sisään %.1f mm" % [
		tyyli, l[0], liike.x, liike.y, liike.z, suurin * 1000.0, veny.x * 100.0, veny.y * 100.0, lapi[0], lapi[1], lapi[2]])
	if iso < float(l[5]) * minf(pow(float(b.heilunta.tiedot.pituus) / (0.3 if b.heilunta.tiedot.hanta else 0.42), 2.0), 1.0):
		_vika("%s %s: latva liikkuu vain %.0f mm" % [tyyli, l[0], iso])
	if l[0] == "seisonta" and iso > SEISO_MM:
		_vika("%s seisoessa latva liikkuu %.0f mm" % [tyyli, iso])
	if lapi[2] > LAPI_MM:
		_vika("%s %s: tukka menee heiluessa %.1f mm ihon sisään" % [tyyli, l[0], lapi[2]])
	if maxf(-veny.x, veny.y) > VENYMA_OSUUS:
		_vika("%s %s: tukka venyy %.1f..%.1f %%" % [tyyli, l[0], veny.x * 100.0, veny.y * 100.0])
	# Äkkipysähdys: tukka asettuu.
	if l[0] == "juoksu":
		var seis := ["seis", "Idle", 0.0]
		b.play("Idle", 0.2, 1.0)
		var viim := 0.0
		var eka := _latva(b)
		var ref := []
		for i in int((LEPO_S + 1.5) / DT):
			_askel(b, seis, 0.0, DT)
			ref.append(_latva(b))
		var loppu: Vector3 = ref[-1]
		for i in ref.size():
			if (ref[i] as Vector3).distance_to(loppu) * 1000.0 > LEPO_MM:
				viim = i * DT
		print("HEILUNTA %s pysähdys: asettuu %.1f s, alku %.0f mm" % [tyyli, viim, eka.distance_to(loppu) * 1000.0])
		if viim > LEPO_S:
			_vika("%s: tukka heiluu vielä %.1f s pysähdyksen jälkeen" % [tyyli, viim])
	# Kuva ääriasennosta: molemmat hahmot samaan hetkeen.
	if l[0] == "seisonta":
		return
	var a := _luo(tyyli, -VALI, false)
	_alusta(a, l)
	_alusta(b, l)
	var tt := 0.0
	while tt < hetki - DT * 0.5:
		_askel(a, l, tt, DT)
		_askel(b, l, tt, DT)
		tt += DT
	for s: String in ["takaa", "viistosta"] if l[0] != "taakse" else ["sivulta", "takaa"]:
		await _shot("%s_%s" % [tyyli, l[0]], b, s)
	a.free()


## Sama liike eri ruutunopeuksilla: latvan liikealue saa erota enintään neljänneksen.
func _ruutunopeus(tyyli: String, b: Node3D) -> void:
	var l: Array = LIIKKEET[2]
	var alueet := []
	for fps: float in [30.0, 60.0, 144.0]:
		_alusta(b, l)
		var t := 0.0
		var lo := Vector3.INF
		var hi := -Vector3.INF
		while t < 6.0:
			_askel(b, l, t, 1.0 / fps)
			t += 1.0 / fps
			if t > 3.0:
				lo = lo.min(_latva(b))
				hi = hi.max(_latva(b))
		alueet.append((hi - lo).length() * 1000.0)
	print("HEILUNTA %s ruutunopeus 30/60/144: %.0f %.0f %.0f mm" % [tyyli, alueet[0], alueet[1], alueet[2]])
	var t0 := Time.get_ticks_usec()
	for i in 500:
		b.heilunta.paivita(b, 1.0 / 60.0)
	print("HEILUNTA %s kesto %.0f µs ruudussa (60 ruutua/s)" % [tyyli, (Time.get_ticks_usec() - t0) / 500.0])
	b.heilunta.nollaa()
	if (alueet.max() as float) > 1.25 * (alueet.min() as float) + 3.0:
		_vika("%s: heilunta riippuu ruutunopeudesta %s" % [tyyli, alueet])


func _run() -> void:
	await get_tree().process_frame
	var vain := OS.get_environment("TH_TYYLIT")
	for tyyli: String in ["mummo", "nuttura", "otsis"]:
		var c := _luo(tyyli, 0.0)
		if c.heilunta != null:
			_vika("%s: lyhyt tukka heiluu" % tyyli)
		c.free()
	# Hattu rakentaa verkon uudelleen: heilunnan painot säilyvät.
	for tyyli: String in ["hevari", "ponnari"]:
		var c := _luo(tyyli, 0.0)
		Looks.add_cap(c)
		var c1: Variant = _hiusverkko(c).mesh.surface_get_arrays(0)[Mesh.ARRAY_CUSTOM1]
		if c1 == null or (c1 as PackedByteArray).count(255) < 100:
			_vika("%s: heilunnan painot katosivat hatun alla" % tyyli)
		c.free()
	for tyyli: String in ["hevari", "glamour", "pommi", "permis", "suora", "laine", "olkapaa", "polkka", "ponnari", "letti", "mies"]:
		if vain != "" and not tyyli in vain.split(","):
			continue
		var b := _luo(tyyli, VALI)
		if b.heilunta == null:
			_vika("%s: pitkä tukka ei heilu" % tyyli)
			b.free()
			continue
		var d := _data(b)
		print("HEILUNTA %s: alku %.3f pituus %.3f solmut %s, pisteitä hius %d keho %d" % [tyyli, b.heilunta.tiedot.alku, b.heilunta.tiedot.pituus,
			b.heilunta.tiedot.solmut, d.hius.size(), d.keho.size()])
		for l: Array in LIIKKEET:
			await _mittaa(tyyli, b, d, l)
		_ruutunopeus(tyyli, b)
		b.free()
	print("TUKAN HEILUNTA valmis, vikoja %d" % viat)
	get_tree().quit(1 if viat > 0 else 0)


## Video: liimattu ja heiluva rinnakkain, liikkeet peräkkäin (Movie Maker 30 fps: Character._process ajaa itse).
func _video() -> void:
	var taso := CanvasLayer.new()
	add_child(taso)
	var teksti := Label.new()
	teksti.position = Vector2(40, 24)
	teksti.add_theme_font_size_override("font_size", 34)
	teksti.add_theme_color_override("font_outline_color", Color.BLACK)
	teksti.add_theme_constant_override("outline_size", 8)
	taso.add_child(teksti)
	var nimet := {"hevari": "Katja", "ponnari": "poninhäntä", "letti": "letti", "glamour": "Minttu", "permis": "tanssija"}
	var liikkeet := {"kavely": "kävely", "holkka": "hölkkä", "pyorahdys": "pyörähdys", "taakse": "selkä taakse"}
	for tyyli: String in ["hevari", "glamour", "ponnari", "letti"]:
		var a := _luo(tyyli, -VALI, false)
		var b := _luo(tyyli, VALI)
		for l: Array in LIIKKEET:
			if not liikkeet.has(l[0]) or (l[0] == "taakse" and tyyli in ["letti", "ponnari"]):
				continue
			_alusta(a, l)
			_alusta(b, l)
			if l[0] == "taakse":  # sivulta: hahmot peräkkäin, etteivät peitä toisiaan
				b.position.z = 1.2
				b.heilunta.nollaa()
			teksti.text = "%s, %s      vasemmalla ennen, oikealla nyt" % [nimet[tyyli], liikkeet[l[0]]]
			var t := 0.0
			var kesto := 4.0 if l[0] != "pyorahdys" else 3.4
			while t < kesto:
				_askel(a, l, t, 1.0 / 30.0)
				_askel(b, l, t, 1.0 / 30.0)
				t += 1.0 / 30.0
				var k := Vector3(0.0, 1.25, b.position.z) if l[0] != "taakse" else Vector3(0.0, 1.25, 0.6)
				cam.position = k + (Vector3(0.9, 0.15, 2.7) if l[0] != "taakse" else Vector3(-3.4, 0.1, 0.0))
				cam.look_at(k)
				await get_tree().process_frame
		a.free()
		b.free()
	get_tree().quit()
