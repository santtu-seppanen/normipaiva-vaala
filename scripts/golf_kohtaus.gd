extends RefCounted
## Neittävä Golfin välikohtaukset (rikos/porukka_golf.gd), cutscene.gd:n kameralla (cs). Kohtauksen kehys: origo annettu piste,
## -Z = suunta. Talkoot neljänä kuvana: Esan kartta lavapöydällä, isäntä niittää ykkösväylän, Joni upottaa kahvipurkin
## griiniin ja porukka klubitalon edessä.
## Testikohdat (cs.test_pysayta): "golf_kartta", "golf_kartta2", "golf_niitto", "golf_purkki0" (puolivälissä), "golf_purkki", "golf_purkki2" ja
## "golf_klubi".

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Liiketyyli := preload("res://scripts/liiketyyli.gd")
const Pose := preload("res://scripts/pose.gd")
const Ote := preload("res://scripts/ote.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Rata := preload("res://scripts/golf_rata.gd")
const Mallit := preload("res://scripts/golf_mallit.gd")
const Paikat := preload("res://scripts/golf_paikat.gd")
const Puhe := preload("res://scripts/porukka_golf_puhe.gd")
const Kartta := preload("res://scripts/golf_kartta.gd")
const Koneet := preload("res://scripts/kaisua_koneet.gd")
const Ajoneuvo := preload("res://scripts/kaisua_ajoneuvo.gd")
const Pelto := preload("res://scripts/kaisua_pelto.gd")

const KLUBI := Vector2(-420.5, 400.5)
const RAJA := 3.7  # viimeisen niittokaistan vasen reuna väylän keskilinjasta (m)

var cs: Node  # cutscene.gd
var mokki: Node3D
var rata: Node3D
var hahmot := {}  # testi lukee
var _ground: Callable
var _nosto := 0.0  # griinin nurmen pinta maaston mallin yllä (golf_rata.gd _kiekko)


func _init(cutscene: Node, m: Node3D, r: Node3D) -> void:
	cs = cutscene
	mokki = m
	rata = r


func _maa(p: Vector2) -> Vector3:
	return Vector3(p.x, rata.maa(p.x, p.y), p.y)


func _lava(p: Vector2, suunta: Vector2) -> Dictionary:
	hahmot = {}
	return cs._farm_stage(mokki.to_global(Vector3(p.x, 0, p.y)), mokki.global_basis * Vector3(suunta.x, 0, suunta.y), _ground)


func _hahmo(st: Dictionary, id: String, at: Vector3, katse: Vector3) -> Node3D:
	var c: Node3D = cs._farm_person(st, Puhe.looks(id), at, katse, id == "pelaaja")
	Liiketyyli.rento(c)
	hahmot[id] = c
	return c


func _puhu(st: Dictionary, id: String, teksti: String, up := 2.0) -> void:
	var c: Node3D = hahmot[id]
	cs._farm_say(st, c, Puhe.NIMET[id], teksti, up)
	var seisoo: bool = c.current() == "Idle"
	if seisoo:
		c.play("Idle_Talking", 0.2)
	await cs._wait(cs._puhekesto(maxf(2.2, 1.0 + teksti.length() * 0.055), Puhe.NIMET[id], teksti))
	if seisoo:
		c.play("Idle", 0.2)
	cs._farm_say(st, c, "", "")


func _siirto(st: Dictionary) -> void:
	await cs._fade_to(1.0, 0.35)
	st.bubble.queue_free()
	(st.g as Node3D).queue_free()


func talkoot(done: Callable) -> void:
	cs._begin()
	await cs._fade_to(1.0, 0.5)
	for n in cs.hide_nodes:
		if is_instance_valid(n):
			n.visible = false
	_ground = func(p: Vector3) -> Vector3:
		var l: Vector3 = mokki.to_local(p)
		return mokki.to_global(Vector3(l.x, rata.maa(l.x, l.z) + _nosto, l.z))
	cs._cam.current = true
	rata.niitto(0.0, -100.0, false)
	await _kartta()
	await _niitto()
	await _purkki()
	await _klubikuva()
	rata.niitto(INF, INF, true)
	await cs._end(done)
	_pura()


## Maan pinnan lambda viittaa tähän olioon: viittauskehä auki kohtauksen lopussa, muuten olio jää muistiin. Kutsu vasta
## kohtauksen korutiinin viimeisenä (olio voi vapautua heti sen jälkeen).
func _pura() -> void:
	_ground = Callable()


# --- 1. Kartta --------------------------------------------------------------------------------------------------------

## Lavapöytä (kaksi kuormalavaa päällekkäin tynnyreillä), kartta ja sen pidikkeet: pallo, puukko, tölkki ja purkki.
func _poyta(g: Node3D, vp: SubViewport) -> void:
	const LAUTA := Color(0.60, 0.50, 0.37)
	for x: float in [-0.42, 0.42]:
		var ty := preload("res://scripts/pikkuesineet.gd").peltitynnyri(Color(0.18, 0.32, 0.25) if x < 0.0 else Color(0.40, 0.19, 0.13))
		ty.position.x = x
		ty.rotation.y = x * 3.0
		g.add_child(ty)
	var lauta := preload("res://scripts/pikkuesineet.gd")
	for x: float in [-0.56, 0.0, 0.56]:  # kuormalavan juoksut
		B.mesh(g, B.boxm(Vector3(0.1, 0.09, 0.8)), Vector3(x, 0.705, 0), Color.WHITE).material_override = lauta._puu(LAUTA.darkened(0.3), Vector3.BACK, x * 9.0 + 6.0, 0.9)
	for k in 6:  # kansilaudat, naulat juoksujen kohdalla
		B.mesh(g, B.boxm(Vector3(1.24, 0.022, 0.128)), Vector3(0.004 * sin(k * 2.7), 0.761, -0.335 + k * 0.134), Color.WHITE).material_override = lauta._puu(LAUTA.lightened(0.05 * (k % 3)), Vector3.RIGHT, k * 3.0, 0.9)
		for x: float in [-0.56, 0.0, 0.56]:
			for s: float in [-0.03, 0.03]:
				B.mesh(g, B.cyl(0.0042, 0.0042, 0.0012, 10), Vector3(x + s * 0.4, 0.7723, -0.335 + k * 0.134 + s), Color(0.30, 0.29, 0.28))
	var paperi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(0.93, 0.62)
	q.subdivide_width = 24
	q.subdivide_depth = 16
	paperi.mesh = _aaltoile(q)
	var m := StandardMaterial3D.new()
	m.albedo_texture = vp.get_texture()
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	paperi.material_override = m
	paperi.position = Vector3(0, 0.777, 0.0)
	g.add_child(paperi)
	var pallo := Mallit.pallo(1.0)
	pallo.position = Vector3(-0.43, 0.798, -0.27)
	g.add_child(pallo)
	var t := preload("res://scripts/laavu_porukka.gd").sandels()
	g.add_child(t)
	t.position = Vector3(0.44, 0.774, -0.27)
	var pu := Mallit.purkki()
	g.add_child(pu)
	pu.position = Vector3(-0.52, 0.774, 0.1)
	var puukko := preload("res://scripts/porukan_varusteet.gd").puukko()  # Esan puukko pitää kartan paikallaan
	g.add_child(puukko)
	puukko.position = Vector3(0.42, 0.786, 0.24)
	puukko.rotation.y = 0.5


## Paperi ei ole levy: taitokset kohoavat vähän ja kulmat irtoavat pöydästä.
func _aaltoile(q: PlaneMesh) -> ArrayMesh:
	var a := q.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in v.size():
		var x := v[i].x / q.size.x + 0.5
		var z := v[i].z / q.size.y + 0.5
		var taitos := 0.0
		for k: float in [1.0 / 3.0, 2.0 / 3.0]:
			taitos += 0.007 * maxf(0.0, 1.0 - absf(x - k) * 9.0)
		var kulma := pow(maxf(absf(x - 0.5), absf(z - 0.5)) * 2.0, 8.0) * absf(x - 0.5) * absf(z - 0.5) * 4.0
		v[i].y = 0.002 + taitos + 0.018 * kulma + 0.001 * sin(x * 21.0) * sin(z * 13.0)
	a[Mesh.ARRAY_VERTEX] = v
	var st := SurfaceTool.new()
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	st.create_from(m, 0)
	st.generate_normals()
	return st.commit()


func _kartta() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(Kartta.KOKO)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	cs._props.add_child(vp)
	var k := Kartta.new()
	k.u = 0.0
	vp.add_child(k)
	var st := _lava(Vector2(-426.5, 400.5), Vector2(-1.0, -0.12))
	var g: Node3D = st.g
	var taso := Node3D.new()  # pöytä vaakasuorassa maan korkeimmassa kohdassa
	g.add_child(taso)
	_poyta(taso, vp)
	_hahmo(st, "esa", Vector3(0.12, 0, -0.98), Vector3(0, 0, 0))
	_hahmo(st, "joni", Vector3(-1.22, 0, -0.12), Vector3(0, 0, 0))
	_hahmo(st, "isanta", Vector3(1.24, 0, -0.1), Vector3(0, 0, 0))
	for id: String in hahmot:
		(hahmot[id] as Node3D).set_override("Head", Vector3.RIGHT, 0.35)
	cs._cam.fov = 42.0
	cs._fade_to(0.0, 0.7)
	Sfx.play("paperi", -8.0)
	# Kartta piirtyy lähikuvassa ylhäältä, sitten kamera nousee ja porukka näkyy pöydän takana.
	var kohta := Vector3(0, 0.78, 0.0)
	await cs._farm_move(st, Vector3(0.10, 1.75, 0.52), Vector3(-0.04, 1.62, 0.55), kohta, kohta, 5.5, func(s: float) -> void: k.u = clampf((s - 0.5) / 4.4, 0.0, 1.0))
	k.u = 1.0
	await cs._testikohta("golf_kartta")
	var ryhma := cs._farm_fit(Vector3(0.0, 1.72, 3.1), Vector3(0, 1.0, -0.3), [[Vector3(0, 1.9, -0.98), 0.24]]) as Vector3
	await cs._farm_move(st, Vector3(-0.04, 1.62, 0.55), Vector3(0.0, 1.72, 3.1), kohta, ryhma, 1.6)
	await _puhu(st, "esa", "Kolme väylää. Lampi on este.")
	await _puhu(st, "joni", "Lampi on luonteenpiirre! Kaikilla isoilla kentillä on vettä.")
	(hahmot.isanta as Node3D).set_override("Head", Vector3.RIGHT, 0.0)
	await _puhu(st, "isanta", "Tuo viiva menee navetan nurkasta.")
	await _puhu(st, "esa", "Ohi menee. Kymmenen metriä. Mittasin.")
	await cs._testikohta("golf_kartta2")
	await _siirto(st)
	vp.queue_free()


# --- 2. Niitto --------------------------------------------------------------------------------------------------------

## Pitkä heinä viimeisellä niittokaistalla: järjestyksessä kaukaisin ensin, joten näkyvien määrä = terän edessä oleva heinä.
func _heina(linja: PackedVector2Array, lahto: float, pit: float) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var lista: Array = []
	for i in int(pit * 26.0):
		var s := lahto + rng.randf() * pit
		var a: Array = Rata.pisteessa(linja, s)
		var p: Vector2 = a[0] + (a[1] as Vector2).orthogonal() * -1.0 * rng.randf_range(RAJA + 0.1, 7.3)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(0.7, rng.randf_range(0.34, 0.62), 0.7))
		lista.append([s, Transform3D(b, _maa(p) + Vector3(0, -0.05, 0))])
	lista.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Pelto.tuft_mesh()
	mm.instance_count = lista.size()
	var matkat := PackedFloat32Array()
	for i in lista.size():
		mm.set_instance_transform(i, lista[i][1])
		matkat.append(lista[i][0])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/golf_raffi.gdshader")
	m.set_shader_parameter("korsi", Pelto.atlas())
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rata.add_child(mi)
	return [mi, mm, matkat]


func _niitto() -> void:
	var linja: PackedVector2Array = rata._linjat[0]
	var st := _lava(linja[0], (linja[-1] - linja[0]).normalized())
	var kone := Node3D.new()
	rata.add_child(kone)
	Koneet.traktori(kone)
	var terat: Dictionary = Koneet.implement(kone, "niittokone")
	(terat.root as Node3D).position = Vector3(0, 0, Koneet.T_HITCH.z)
	var kuski := Ajoneuvo.kuski(kone, "traktori", Puhe.looks("isanta"), false)
	hahmot["isanta"] = kuski
	var he := _heina(linja, 14.0, 46.0)
	const LAHTO := 22.0
	const V := 3.3
	const T := 7.6
	var aja := func(s: float) -> void:
		var d := LAHTO + V * s
		var x := RAJA - 0.3  # niittopalkki 0,3–3,8 m traktorin keskilinjan oikealla
		var etu: Array = Rata.pisteessa(linja, d + 1.3)
		var taka: Array = Rata.pisteessa(linja, d)
		var a := _maa(taka[0] - (taka[1] as Vector2).orthogonal() * x)
		var b := _maa(etu[0] - (etu[1] as Vector2).orthogonal() * x)
		kone.transform = Transform3D(Basis.looking_at((b - a).normalized(), Vector3.UP), a)
		var tera := d - Koneet.T_HITCH.z - 0.9
		rata.niitto(tera, RAJA, false)
		var n := 0
		var mt: PackedFloat32Array = he[2]
		while n < mt.size() and mt[n] > tera:
			n += 1
		(he[1] as MultiMesh).visible_instance_count = n
		if terat.parts.has("spin"):
			for q: Node3D in terat.parts.spin:
				q.rotate_y(0.7)
		cs._cam.global_position = mokki.to_global(_kuvapaikka(linja, d, s / T))
		cs._cam.look_at(mokki.to_global(a + Vector3(0, 1.0, 0) + (b - a).normalized() * 0.6), Vector3.UP)
	aja.call(0.0)
	cs._cam.fov = 46.0
	cs._cam.current = true
	Sfx.loop_on(kone, "traktori", -4.0)
	cs._fade_to(0.0, 0.4)
	var t0: int = cs._now_ms()
	while true:
		var s: float = (cs._now_ms() - t0) / 1000.0
		aja.call(minf(s, T))
		if s > 1.6 and s < 5.2:
			cs._farm_say(st, kuski, "Isäntä", "Kapee vai leveä?", 1.6)
		elif s >= 5.2:
			cs._farm_say(st, kuski, "Joni (jostain takaa)", "LEVEÄ!", 1.6)
		if s >= T:
			break
		if s > 4.0:
			await cs._testikohta("golf_niitto")
		await cs.get_tree().process_frame
	await _siirto(st)
	kone.queue_free()
	(he[0] as Node3D).queue_free()
	rata.niitto(INF, INF, true)


## Kamera ajaa niitetyn väylän puolella hieman traktorin edellä ja jää siitä jälkeen: ensin keula, lopuksi valmis kaista.
func _kuvapaikka(linja: PackedVector2Array, d: float, u: float) -> Vector3:
	var a: Array = Rata.pisteessa(linja, d + lerpf(9.5, -6.5, smoothstep(0.0, 1.0, u)))
	var p: Vector2 = a[0] - (a[1] as Vector2).orthogonal() * lerpf(-1.5, -4.5, u)
	return _maa(p) + Vector3(0, lerpf(1.3, 2.7, u), 0)


# --- 3. Purkki --------------------------------------------------------------------------------------------------------

func _purkki() -> void:
	var v: Dictionary = Rata.NEITTAVA.vaylat[0]
	var kuppi: Vector2 = v.kuppi
	var tii: Vector2 = v.tii
	_nosto = 0.022
	var st := _lava(kuppi, (kuppi - tii).normalized())
	var g: Node3D = st.g
	var lippu: Node3D = rata.lippu(0)
	lippu.visible = false
	var purkki := Mallit.purkki()
	g.add_child(purkki)
	var maassa: float = (st.on_ground.call(Vector3.ZERO) as Vector3).y - _nosto + 0.008
	var joni := _hahmo(st, "joni", Vector3(-0.40, 0, -0.20), Vector3(0.6, 0, -0.20))  # reikä oikean olan edessä
	var esa := _hahmo(st, "esa", Vector3(0.62, 0, -0.95), Vector3(0, 0, 0))
	_hahmo(st, "santtu", Vector3(-1.55, 0, -1.35), Vector3(0, 0, 0))
	var sina := _hahmo(st, "pelaaja", Vector3(1.55, 0, -0.55), Vector3(0, 0, 0))
	joni.play("Crouch_Idle", 0.0)
	var viikate := Node3D.new()
	Paikat.viikate(viikate)
	# Viikate Esan vieressä pystyssä: varsi oikeassa kädessä.
	g.add_child(viikate)
	viikate.position = (st.on_ground.call(Vector3(0.98, 0, -0.98)) as Vector3)
	viikate.rotation.y = -0.6
	esa.set_override("Head", Vector3.RIGHT, 0.3)
	sina.set_override("Head", Vector3.RIGHT, 0.3)
	const KORKO := 0.14  # purkin korkeus
	var syva := func(u: float) -> void:
		purkki.position = Vector3(0, maassa + lerpf(0.0, -KORKO - 0.004, u), 0)
		purkki.rotation.y = 0.6 * sin(u * 9.0)
		var kammen := joni.to_local(g.to_global(Vector3(-0.015, maassa + maxf(lerpf(KORKO, 0.0, u), 0.0) + 0.052, -0.01)))
		joni.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", kammen, kammen + Vector3(0.35, 0.35, 0.25))
		joni.set_ik_orient("arm_r", Pose.palm_down(Vector3(0, 0, -1), false), 1.0)
	syva.call(0.0)
	cs._cam.fov = 38.0
	cs._cam.current = true
	cs._fade_to(0.0, 0.4)
	Sfx.play("golf_nurmi", -4.0)
	await cs._farm_move(st, Vector3(1.25, 0.85, 1.95), Vector3(1.1, 0.72, 1.75), Vector3(-0.22, 0.52, -0.1), Vector3(-0.2, 0.46, -0.1), 2.0, func(s: float) -> void: syva.call(0.55 * smoothstep(0.4, 2.0, s)))
	await cs._testikohta("golf_purkki0")
	await cs._farm_move(st, Vector3(1.1, 0.72, 1.75), Vector3(0.95, 0.60, 1.5), Vector3(-0.2, 0.46, -0.1), Vector3(-0.12, 0.34, 0), 1.8, func(s: float) -> void: syva.call(0.55 + 0.45 * smoothstep(0.0, 1.5, s)))
	Sfx.play("golf_reika", -2.0)
	await cs._testikohta("golf_purkki")
	joni.clear_ik_chain("arm_r")
	purkki.visible = false
	var kauas := Vector3(1.5, 1.45, 4.3)
	var katse := cs._farm_fit(kauas, Vector3(0.1, 0.95, -0.6), [[Vector3(0, 1.95, -0.9), 0.24]]) as Vector3
	joni.play("Idle", 0.5)
	cs._face(joni, Vector3(0.4, 0, 1.5))
	await cs._farm_move(st, Vector3(0.95, 0.60, 1.5), kauas, Vector3(-0.12, 0.34, 0), katse, 1.4)
	await _puhu(st, "joni", "Kahvipurkki on kymmenen senttiä. Virallinen reikä on kymmenen ja kahdeksan millii. Meillä on vaikeempi kenttä.")
	await _puhu(st, "santtu", "Mun saunan alta. Muistakaa se sitten, ku tulee mestaruuksia.")
	await _puhu(st, "esa", "Griini on niitetty.")
	await cs._testikohta("golf_purkki2")
	lippu.visible = true
	_nosto = 0.0
	await _siirto(st)


# --- 4. Klubitalo -----------------------------------------------------------------------------------------------------

func _klubikuva() -> void:
	var p := Paikat.new()
	p.maa = Mokki.mesh_h
	rata.add_child(p)
	var k: Node3D = p.klubi(KLUBI, Vector2(-1.0, -0.1))
	var st := _lava(KLUBI, Vector2(-1.0, -0.1))
	var eteen := Vector3(0, 0, -6.0)
	_hahmo(st, "joni", Vector3(-0.35, 0, -1.75), eteen)
	_hahmo(st, "esa", Vector3(-1.35, 0, -1.55), eteen)
	_hahmo(st, "pelaaja", Vector3(0.62, 0, -1.8), eteen)
	_hahmo(st, "santtu", Vector3(1.6, 0, -1.5), eteen)
	_hahmo(st, "isanta", Vector3(-2.35, 0, -1.25), eteen)
	Ote.hold(hahmot.joni, "_r", preload("res://scripts/laavu_porukka.gd").sandels(), 0.033, Vector3(0, 0.06, 0), {"pysty": 1.0})
	var alku := Vector3(1.6, 1.5, -6.2)
	var loppu := Vector3(0.7, 1.75, -8.0)
	cs._cam.fov = 44.0
	cs._cam.current = true
	cs._fade_to(0.0, 0.5)
	var ka := cs._farm_fit(alku, Vector3(-0.3, 1.2, -1.0), [[Vector3(0, 2.6, -0.9), 0.05]]) as Vector3
	var kl := cs._farm_fit(loppu, Vector3(-0.3, 1.25, -1.0), [[Vector3(0, 2.6, -0.9), 0.05]]) as Vector3
	await cs._farm_move(st, alku, loppu, ka, kl, 3.0)
	await _puhu(st, "joni", "Klubitalo! Meillä on klubitalo!")
	await _puhu(st, "isanta", "Tuo on mun kuormalavoja.")
	# Otsikon nauha on ruudun keskellä: kuva laskeutuu niin, että kasvot ja kyltti jäävät sen yläpuolelle.
	await cs._farm_move(st, loppu, Vector3(0.2, 1.5, -8.6), kl, Vector3(-0.3, 0.1, -1.0), 1.2)
	cs._farm_title("NEITTÄVÄ GOLF", "Kolme väylää, par 11. Pukukoodi: housut.", true)
	cs._band.visible = true
	Sfx.palaute("voitto")
	await cs._testikohta("golf_klubi")
	await cs._wait(3.0)
	st.bubble.queue_free()
	k.get_parent().visible = true
	_poista_lopuksi = p


var _poista_lopuksi: Node3D = null


## Kutsuja poistaa kohtauksen klubitalon mustassa, kun päiväpaikat on luotu.
func siivoa() -> void:
	if _poista_lopuksi != null and is_instance_valid(_poista_lopuksi):
		_poista_lopuksi.queue_free()
