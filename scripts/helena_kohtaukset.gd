extends RefCounted
## Helenan ja pelaajan läheiset hetket cutscene.gd:n kameralla (cs): halaus lupauksen jälkeen Siitarissa, ensisuudelma linnan
## raunioilla (cutscene.gd helena_linna kutsuu suudelma()) ja kotiaamun kahvit Kajaanin kämpässä. Kylpyhuone ja suihkun vesi
## ovat yhteisiä suihkupelille (suihku_kaksin_game.gd): suihkuverhon alaosa on maitomaista muovia, yläosa kirkasta.
## Testikohdat (cs.test_pysayta): "halaus", "linna_lippis", "linna_suukko", "aamukahvi".

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const K := preload("res://scripts/kalusteet.gd")
const Ote := preload("res://scripts/ote.gd")
const Halaus := preload("res://scripts/halaus.gd")
const Pikkuesineet := preload("res://scripts/pikkuesineet.gd")

const LUPAUS := "Mää ootan. Mut en ikuisesti."
const LIPPIS := "Ota se lippis pois."
const SUUKON_JALKEEN := "No niin. Ny se on sovittu."
const SUUKKO := {"suu_torvi": 0.75, "silma_v": 1.0, "silma_o": 1.0, "kulmat_ylos": 0.12}
const KAHVI := [["helena", "Helena", "Sulla on vielä samppoota korvassa."], ["pelaaja", "Sankari", "Ihan normipäivää."]]
const VERHO_H := 1.72
const VERHO_RAJA := 1.41  # verhon maitomaisen osan yläreuna lattiasta: hartioiden alapuolella
const MARKA := 0.5  # märkien hiusten tummuus

var cs: Node
var hahmot := {}  # testi lukee


func _init(cutscene: Node) -> void:
	cs = cutscene


func _ruutuja(n: int) -> void:
	for i in n:
		await cs.get_tree().process_frame


static func ilme(c: Node3D, mika: Variant, voima := 1.0) -> void:
	var il: Node = c.get_node_or_null("Ilmeet")
	if il != null:
		il.aseta(mika, voima)


## Repliikki tekstityksenä ja äänenä (jos ääni on tehty), ja odotus.
func _sano(c: Node3D, ryhma: String, nimi: String, teksti: String, vahintaan := 2.4) -> void:
	cs._sub.text = "%s: \"%s\"" % [nimi, teksti]
	Sfx.speak(ryhma, teksti, c)
	await cs._wait(maxf(vahintaan, maxf(Sfx.voice_length(ryhma, teksti), teksti.length() * 0.055) + 0.4))


## Halaus valmiiksi: hahmot parent-solmun lapsia, keski ja suunta sen kehyksessä (Helenasta sankariin).
func _halaus(he: Node3D, me: Node3D, keski: Vector3, suunta: Vector3) -> Halaus.Ajo:
	var h := Halaus.new(he, me, keski, suunta)
	h.aseta(0.0, 0.0, 0.0)
	await _ruutuja(4)
	h.laske()
	var ajo := Halaus.Ajo.new()
	ajo.h = h
	he.get_parent().add_child(ajo)
	return ajo


func _valmis(ajo: Halaus.Ajo) -> void:
	while is_instance_valid(ajo) and not ajo.valmis():
		await cs.get_tree().process_frame


## Lähikuva parista sivulta: sivu = kameran suunta maailmassa, etaisyys metreinä, katse päiden korkeudella.
func _lahikuva(nimi: String, keski: Vector3, sivu: Vector3, etaisyys: float, korkeus := 1.5) -> Dictionary:
	var pts := [keski + Vector3(0, 1.84, 0), keski + Vector3(0, korkeus - 0.3, 0)]
	return cs._hl_kuva(nimi, keski + Vector3(0, korkeus, 0), cs._hl_suunnat(-sivu + Vector3(0, -0.06, 0), 1.0), pts,
		Rect2(0.1, 0.08, 0.8, 0.74), etaisyys, etaisyys + 2.5)


# --- Lupaus (luku 5) ----------------------------------------------------------------------------------------------------

## Siitarin tanssilattialla: Helena halaa pitkään ennen Kajaaniin lähtöä. at = lattian piste maailmassa, fwd = kameran puoli.
func lupaus(at: Vector3, fwd: Vector3, pelaaja: Dictionary, done: Callable) -> void:
	cs._begin()
	cs.helena_linna_cast = {"kuvat": {}}
	await cs._fade_to(1.0, 0.4)
	for n in cs.hide_nodes:
		if is_instance_valid(n):
			n.visible = false
	var st: Dictionary = cs._farm_stage(at, fwd, func(p: Vector3) -> Vector3: return Vector3(p.x, at.y, p.z))
	var he: Node3D = cs._farm_person(st, cs.HELENA, Vector3(-0.5, 0, 0), Vector3.ZERO)
	var me: Node3D = cs._farm_person(st, _paljain_pain(pelaaja), Vector3(0.5, 0, 0), Vector3.ZERO)
	hahmot = {"helena": he, "sankari": me}
	var ajo: Halaus.Ajo = await _halaus(he, me, Vector3.ZERO, Vector3.RIGHT)
	cs._cam.current = true
	cs._cam.fov = 38.0
	var f := Vector3(fwd.x, 0, fwd.z).normalized()
	var k := _lahikuva("halaus", at, f, 2.3, 1.35)
	ilme(he, "hymy")
	ilme(me, "hymy")
	cs._fade_to(0.0, 0.5)
	cs._hl_ajo(k, 0.12, 7.0)
	await _sano(he, "helena", "Helena", LUPAUS)
	cs._sub.text = ""
	ajo.lahella_t = 1.0
	ajo.halaus_t = 1.0
	await _valmis(ajo)
	ilme(he, {"silma_v": 1.0, "silma_o": 1.0, "hymy": 0.5})
	await cs._testikohta("halaus")
	await cs._wait(2.6)
	cs.helena_linna_cast = {}
	await cs._end(done)


## Lippis ei mahdu halaukseen: sisällä ja suudelmassa se on pois.
static func _paljain_pain(look: Dictionary) -> Dictionary:
	var l := look.duplicate(true)
	l.erase("cap")
	return l


# --- Linnan ilta (luku 7) -----------------------------------------------------------------------------------------------

## Linnan illan lopuksi: "Ota se lippis pois", halaus ja ensisuudelma ilta-auringossa. st = kohtauksen kehys (cutscene.gd
## _farm_stage), he ja hero sen hahmot. Palauttaa sankarin ilman lippistä; pari jää halaamaan otsikkokuvaan.
func suudelma(st: Dictionary, he: Node3D, hero: Node3D, pelaaja: Dictionary, fwd: Vector3, side: Vector3) -> Node3D:
	he.clear_ik()
	he.clear_grip("_r")
	he.play("Idle", 0.3)
	ilme(he, "hymy")
	await _sano(he, "helena", "Helena", LIPPIS, 1.8)
	await cs._testikohta("linna_lippis")
	await cs._fade_to(1.0, 0.3)
	cs._sub.text = ""
	var me: Node3D = cs._farm_person(st, _paljain_pain(pelaaja), hero.position, he.position)
	hero.visible = false
	hahmot = {"helena": he, "sankari": me}
	var keski: Vector3 = st.on_ground.call(Vector3.ZERO)
	var ajo: Halaus.Ajo = await _halaus(he, me, keski, Vector3.RIGHT)
	var mid: Vector3 = st.tg.call(keski)
	var fov0: float = cs._cam.fov
	cs._cam.fov = 32.0
	var k := _lahikuva("linna_suukko", mid, fwd.rotated(Vector3.UP, 0.25), 1.7, 1.5)
	cs._cam.global_position = k.pos
	cs._cam.look_at(k.look, Vector3.UP)
	ajo.lahella_t = 1.0
	ajo.halaus_t = 1.0
	cs._fade_to(0.0, 0.5)
	cs._hl_ajo(k, 0.14, 7.0)
	await _valmis(ajo)
	await cs._wait(0.7)
	ajo.suukko_t = 1.0
	ilme(he, SUUKKO)
	ilme(me, SUUKKO)
	await _valmis(ajo)
	await cs._wait(0.6)
	await cs._testikohta("linna_suukko")
	await cs._wait(1.8)
	ajo.suukko_t = 0.0
	ilme(he, "hymy")
	ilme(me, "hymy")
	await _valmis(ajo)
	await _sano(he, "helena", "Helena", SUUKON_JALKEEN, 2.0)
	cs._sub.text = ""
	cs._cam.fov = fov0
	return me


# --- Kotiaamu (loppu 6) -------------------------------------------------------------------------------------------------

## Aamukahvit suihkun (suihku_kaksin_game.gd) jälkeen: huone = kamppa_interior.gd (kerrostalo), jonka ikkunan luona kahvit juodaan.
func aamu(huone: Node3D, pelaaja: Dictionary, done: Callable) -> void:
	cs._begin()
	cs.helena_linna_cast = {"kuvat": {}}
	await cs._fade_to(1.0, 0.4)
	for n in cs.hide_nodes:
		if is_instance_valid(n):
			n.visible = false
	cs._cam.current = true
	await _kahvit(huone, pelaaja)
	cs.helena_linna_cast = {}
	await cs._end(done)


static func _pala(p: Node3D, koko: Vector3, paikka: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = B.boxm(koko)
	mi.position = paikka
	mi.material_override = mat
	p.add_child(mi)
	return mi


## 60-luvun kerrostalon kylpyhuone: kaakelit, amme ja suihkuverho. Origo verhon kohdalla, +Z = kamera.
static func kylpyhuone(p: Node3D) -> void:
	var kaakeli := K.tapetti(Color(0.86, 0.9, 0.88), Color(0.8, 0.86, 0.84), Color(0.6, 0.66, 0.65), 7, 0.15, 0.05)
	var raita := K.emali(Color(0.25, 0.45, 0.5))
	var vaalea := K.emali(Color(0.93, 0.92, 0.88))
	_pala(p, Vector3(2.5, 0.1, 3.4), Vector3(0, -0.05, 0.6), K.lattia(4, Color(0.55, 0.58, 0.56), Color(0.66, 0.68, 0.66), 0.1))
	_pala(p, Vector3(2.5, 0.1, 3.4), Vector3(0, 2.45, 0.6), vaalea)
	_pala(p, Vector3(2.5, 2.5, 0.1), Vector3(0, 1.2, -1.0), kaakeli)  # takaseinä
	_pala(p, Vector3(2.5, 2.5, 0.1), Vector3(0, 1.2, 2.3), kaakeli)
	for sx: float in [-1.0, 1.0]:
		_pala(p, Vector3(0.1, 2.5, 3.4), Vector3(sx * 1.2, 1.2, 0.6), kaakeli)
	_pala(p, Vector3(2.3, 0.06, 0.012), Vector3(0, 1.72, -0.945), raita)
	# Amme ja suihkuverho tangossa: verhon yläosa on kirkas, alaosa maitomainen (suihkuverho.gdshader).
	_pala(p, Vector3(2.3, 0.56, 0.05), Vector3(0, 0.28, 0.16), vaalea)
	_pala(p, Vector3(2.3, 0.05, 0.12), Vector3(0, 0.58, 0.14), vaalea)
	K.putki(p, Vector3(-1.15, 2.06, 0.06), Vector3(1.15, 2.06, 0.06), 0.012, K.kromi())
	var verho := MeshInstance3D.new()
	var taso := PlaneMesh.new()
	taso.size = Vector2(2.24, VERHO_H)
	taso.orientation = PlaneMesh.FACE_Z
	taso.subdivide_width = 240
	taso.center_offset = Vector3(0, VERHO_H / 2.0, 0)
	verho.mesh = taso
	verho.name = "Suihkuverho"
	verho.position = Vector3(0, 2.03 - VERHO_H, 0.06)
	var vm := B.shader_mat("res://shaders/suihkuverho.gdshader").duplicate() as ShaderMaterial
	vm.set_shader_parameter("raja", VERHO_RAJA - verho.position.y)
	verho.material_override = vm
	verho.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(verho)
	for i in 12:  # renkaat
		var rengas := TorusMesh.new()
		rengas.inner_radius = 0.016
		rengas.outer_radius = 0.021
		var mi := MeshInstance3D.new()
		mi.mesh = rengas
		mi.material_override = vaalea
		mi.rotation.z = PI / 2.0
		mi.position = Vector3(-1.05 + i * 0.191, 2.048, 0.06)
		p.add_child(mi)
	# Shampoopullo ja saippua hyllyllä takaseinällä, pyyhkeet koukuissa.
	_pala(p, Vector3(0.34, 0.02, 0.1), Vector3(0.9, 1.5, -0.89), vaalea)
	B.mesh(p, B.cyl(0.032, 0.036, 0.17, 18), Vector3(0.98, 1.6, -0.89), Color(0.2, 0.6, 0.35))
	B.mesh(p, B.cyl(0.016, 0.016, 0.03, 14), Vector3(0.98, 1.7, -0.89), Color(0.95, 0.95, 0.95))
	_pala(p, Vector3(0.08, 0.025, 0.05), Vector3(0.82, 1.525, -0.88), K.emali(Color(0.95, 0.85, 0.72)))
	for i in 2:
		_pala(p, Vector3(0.03, 0.62, 0.3), Vector3(-1.13, 1.55, 0.45 + i * 0.4), K.kangas([Color(0.75, 0.25, 0.2), Color(0.2, 0.35, 0.6)][i], 0, Color(0.9, 0.88, 0.82), Color(0.5, 0.3, 0.3), 0.05))
	# Suihku: seinäputki ja pää.
	K.putki(p, Vector3(0.05, 1.5, -0.92), Vector3(0.05, 2.14, -0.92), 0.011, K.kromi())
	K.putki(p, Vector3(0.05, 2.14, -0.92), Vector3(0.05, 2.18, -0.62), 0.011, K.kromi())
	var paa := B.mesh(p, B.cyl(0.03, 0.062, 0.06, 24), Vector3(0.05, 2.15, -0.6), Color.WHITE)
	paa.material_override = K.kromi()
	var valo := OmniLight3D.new()
	valo.light_color = Color(1.0, 0.94, 0.85)
	valo.light_energy = 1.0
	valo.omni_range = 4.5
	valo.position = Vector3(0.1, 2.2, 0.75)
	valo.shadow_enabled = true
	p.add_child(valo)
	var tayte := OmniLight3D.new()
	tayte.light_color = Color(0.85, 0.92, 1.0)
	tayte.light_energy = 0.35
	tayte.omni_range = 4.0
	tayte.position = Vector3(-0.7, 1.7, 1.6)
	p.add_child(tayte)


## Kämpän suihkunurkka yhden hengen suihkupelille (suihku_game.gd): hana mökin mallista. Palauttaa hanan solmun (+Z = hanasta poispäin).
static func suihkunurkka(p: Node3D) -> Node3D:
	var kaakeli := K.tapetti(Color(0.86, 0.9, 0.88), Color(0.8, 0.86, 0.84), Color(0.6, 0.66, 0.65), 7, 0.15, 0.05)
	_pala(p, Vector3(2.2, 0.1, 3.4), Vector3(0.45, -0.05, 1.4), K.lattia(4, Color(0.55, 0.58, 0.56), Color(0.66, 0.68, 0.66), 0.1))
	_pala(p, Vector3(2.2, 0.1, 3.4), Vector3(0.45, 2.45, 1.4), K.emali(Color(0.93, 0.92, 0.88)))
	_pala(p, Vector3(2.2, 2.5, 0.1), Vector3(0.45, 1.2, -0.05), kaakeli)
	_pala(p, Vector3(2.2, 2.5, 0.1), Vector3(0.45, 1.2, 3.1), kaakeli)
	_pala(p, Vector3(0.1, 2.5, 3.4), Vector3(-0.53, 1.2, 1.4), kaakeli)
	_pala(p, Vector3(0.1, 2.5, 3.4), Vector3(1.5, 1.2, 1.4), kaakeli)
	_pala(p, Vector3(2.1, 0.06, 0.012), Vector3(0.48, 1.72, 0.006), K.emali(Color(0.25, 0.45, 0.5)))
	_pala(p, Vector3(0.012, 0.06, 3.1), Vector3(-0.474, 1.72, 1.5), K.emali(Color(0.25, 0.45, 0.5)))
	var valo := OmniLight3D.new()
	valo.light_color = Color(1.0, 0.94, 0.85)
	valo.light_energy = 0.8
	valo.omni_range = 4.5
	valo.position = Vector3(0.6, 2.25, 1.5)
	valo.shadow_enabled = true
	p.add_child(valo)
	var mokki: Node3D = (load("res://scripts/mokki_interior.gd") as GDScript).new()
	var hana: Node3D = mokki._suihku()
	mokki.free()
	p.add_child(hana)
	return hana


## Suihkun vesi päästä alas ja höyry.
static func vesi(p: Node3D) -> Dictionary:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.85, 0.92, 1.0, 0.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.05
	m.emission_enabled = true
	m.emission = Color(0.35, 0.42, 0.5)
	m.emission_energy_multiplier = 0.4
	var pisara := CylinderMesh.new()
	pisara.top_radius = 0.0022
	pisara.bottom_radius = 0.0022
	pisara.height = 0.06
	pisara.radial_segments = 4
	pisara.rings = 1
	pisara.material = m
	var v := CPUParticles3D.new()
	v.mesh = pisara
	v.amount = 420
	v.lifetime = 0.5
	v.preprocess = 0.5
	v.position = Vector3(0.05, 2.12, -0.6)
	v.direction = Vector3.DOWN
	v.spread = 13.0
	v.initial_velocity_min = 2.0
	v.initial_velocity_max = 2.5
	v.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	v.emission_sphere_radius = 0.045
	v.particle_flag_align_y = true
	p.add_child(v)
	var hoyryt: Array = []
	# Kuva tehdään heti (GradientTexture2D valmistuu taustalla ja on ensimmäiset ruudut musta).
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			img.set_pixel(x, y, Color(1, 1, 1, 0.16 * clampf(1.0 - Vector2(x - 31.5, y - 31.5).length() / 31.5, 0.0, 1.0) ** 1.5))
	var hm := StandardMaterial3D.new()
	hm.albedo_texture = ImageTexture.create_from_image(img)
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	hm.vertex_color_use_as_albedo = true
	var pilvi := QuadMesh.new()
	pilvi.size = Vector2(0.5, 0.5)
	pilvi.material = hm
	var hiipuu := Gradient.new()
	hiipuu.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	hiipuu.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	for x: float in [-0.5, 0.5]:
		var h := CPUParticles3D.new()
		h.mesh = pilvi
		h.position = Vector3(x, 1.5, -0.5)
		h.amount = 14
		h.lifetime = 3.5
		h.preprocess = 3.5
		h.direction = Vector3.UP
		h.spread = 35.0
		h.gravity = Vector3.ZERO
		h.initial_velocity_min = 0.08
		h.initial_velocity_max = 0.2
		h.color_ramp = hiipuu
		p.add_child(h)
		hoyryt.append(h)
	return {"virta": v, "hoyryt": hoyryt}


static func markana(look: Dictionary) -> Dictionary:
	var l := look.duplicate(true)
	l["hair_color"] = (l.get("hair_color", Color(0.3, 0.2, 0.12)) as Color).darkened(MARKA)
	return l


func _kahvit(huone: Node3D, pelaaja: Dictionary) -> void:
	var p := Node3D.new()
	cs._props.add_child(p)
	p.global_transform = huone.global_transform
	var he := Looks.make(p, markana(cs.HELENA))
	var me := Looks.make(p, markana(_paljain_pain(pelaaja)))
	for c: Node3D in [he, me]:
		c.play("Idle", 0.0)
	he.position = Vector3(-0.78, 0, -1.1)
	me.position = Vector3(-0.06, 0, -1.05)
	he.rotation.y = PI + 1.15  # kasvokkain, päät hieman kameraan
	me.rotation.y = PI - 1.15
	for c: Node3D in [he, me]:
		var s1 := -1.0 if c == he else 1.0
		c.set_override("neck_01", Vector3.UP, s1 * 0.15)
		c.set_override("Head", Vector3.UP, s1 * 0.15)
	hahmot = {"helena": he, "sankari": me}
	await _ruutuja(3)
	for c: Node3D in [he, me]:
		var muki := Pikkuesineet.kahvimuki(Color(0.93, 0.92, 0.87), Color(0.7, 0.16, 0.14) if c == he else Color(0.16, 0.3, 0.55))
		var h: CPUParticles3D = cs._soft_particles(Color(1, 1, 1, 0.12), 0.05)
		h.local_coords = true
		h.position = Vector3(0, 0.1, 0)
		h.amount = 8
		h.lifetime = 1.6
		h.preprocess = 1.6
		h.gravity = Vector3.ZERO
		h.initial_velocity_min = 0.05
		h.initial_velocity_max = 0.1
		h.emitting = true
		muki.add_child(h)
		Ote.hold(c, "_r", muki, 0.0375, Vector3(0, 0.045, 0), {"pysty": 1.0})
		# Muki rinnan edessä: käsi koukussa.
		var s: Vector3 = c.bone_position("spine_03")
		c.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", Vector3(0.1, s.y + 0.02, s.z - 0.33), Vector3(0.5, s.y - 0.45, 0.0))
		ilme(c, "hymy")
	cs._cam.fov = 30.0
	var kam := huone.to_global(Vector3(-0.2, 1.52, 1.45))
	cs._cam.global_position = kam
	cs._cam.look_at(huone.to_global(Vector3(-0.42, 1.38, -1.1)), Vector3.UP)
	await _ruutuja(4)
	cs._fade_to(0.0, 0.6)
	await cs._wait(1.0)
	for r: Array in KAHVI:
		await _sano(he if r[0] == "helena" else me, r[0], r[1], r[2])
	await cs._testikohta("aamukahvi")
	cs._sub.text = ""
	await cs._wait(0.8)
