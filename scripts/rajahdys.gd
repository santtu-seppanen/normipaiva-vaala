extends Node3D
## Räjähdys: tulipallo, savupatsas, kipinät, palat, maan pölyrengas ja välähdys. Kaisuan lennokintorjunta (lennokki_game.gd)
## ja jytinätraileri (tools/traileri/jytina.gd). Aika kulkee pelin kellossa (Engine.time_scale hidastaa). Solmu poistuu itse.

const B := preload("res://scripts/build.gd")

static var _puffit: Array = []
var _valo: OmniLight3D
var _t := 0.0
var _koko := 1.0
var _ikuinen := false  # jatkuva savu tai vana: ei poistu itsestään
var _palat: Array = []  # [solmu, nopeus, pyörimisakseli, kulmanopeus, maan korkeus]


static func rajayta(isa: Node, paikka: Vector3, koko := 1.0) -> Node3D:
	var r: Node3D = load("res://scripts/rajahdys.gd").new()
	r._koko = koko
	isa.add_child(r)
	r.global_position = paikka
	r._rakenna()
	return r


## Ammuksen pamaus ilmassa: lyhyt tulipallo, musta savupilvi ja kipinät, ei maapölyä eikä isoja paloja.
static func ilmassa(isa: Node, paikka: Vector3, koko := 1.0) -> Node3D:
	var r: Node3D = load("res://scripts/rajahdys.gd").new()
	r._koko = koko
	isa.add_child(r)
	r.global_position = paikka
	var tuli: CPUParticles3D = r._hiukkaset(18, 0.5, 1.9, 2.0, 7.0, Color(2.2, 1.8, 1.4), _g([[0.0, Color(1, 0.95, 0.7, 1)],
		[0.35, Color(1, 0.55, 0.12, 1)], [1.0, Color(0.15, 0.05, 0.02, 0)]]), 0)
	tuli.damping_min = 8.0
	tuli.damping_max = 14.0
	tuli.scale_amount_curve = _kasvu(0.4, 1.2, 1.5)
	var savu: CPUParticles3D = r._hiukkaset(22, 3.2, 2.1, 1.5, 5.5, Color(0.9, 0.88, 0.86), _g([[0.0, Color(0.3, 0.14, 0.06, 0.0)],
		[0.1, Color(0.1, 0.09, 0.09, 0.92)], [0.45, Color(0.16, 0.155, 0.16, 0.7)], [1.0, Color(0.3, 0.3, 0.32, 0.0)]]), 1, 0.25)
	savu.damping_min = 4.0
	savu.damping_max = 7.0
	savu.scale_amount_curve = _kasvu(0.5, 1.2, 2.0)
	var kip: CPUParticles3D = r._hiukkaset(34, 0.8, 0.12, 8.0, 20.0, Color(6.0, 3.6, 1.4), _g([[0.0, Color(1, 0.95, 0.7, 1)],
		[1.0, Color(0.9, 0.3, 0.05, 0)]]), 0, -8.0, 180.0, true)
	_paalle(tuli, 1)
	_paalle(kip, 2)
	for p in [savu, tuli, kip]:
		p.emitting = true
	r._valo = OmniLight3D.new()
	r._valo.light_color = Color(1.0, 0.7, 0.35)
	r._valo.omni_range = 26.0 * koko
	r.add_child(r._valo)
	return r


## Palavan koneen vana: liekki ja musta savu, jotka jäävät ilmaan lentäjän taakse (hiukkaset maailman kehyksessä).
static func vana(isa: Node3D, paikka: Vector3, koko := 1.0) -> Node3D:
	var r: Node3D = load("res://scripts/rajahdys.gd").new()
	r._koko = koko
	r._ikuinen = true
	r.position = paikka
	isa.add_child(r)
	var savu: CPUParticles3D = r._hiukkaset(210, 3.6, 1.7, 0.4, 1.7, Color(0.9, 0.86, 0.82), _g([[0.0, Color(0.5, 0.2, 0.05, 0.0)],
		[0.05, Color(0.16, 0.1, 0.07, 0.9)], [0.3, Color(0.07, 0.065, 0.065, 0.85)], [1.0, Color(0.22, 0.22, 0.23, 0.0)]]), 1, 0.8)
	savu.scale_amount_curve = _kasvu(0.45, 1.3, 2.7)
	var tuli: CPUParticles3D = r._hiukkaset(34, 0.42, 0.95, 0.5, 2.2, Color(2.4, 1.9, 1.5), _g([[0.0, Color(1, 0.9, 0.55, 1)],
		[0.4, Color(1, 0.5, 0.1, 1)], [1.0, Color(0.3, 0.06, 0.02, 0)]]), 0, 1.5)
	tuli.scale_amount_curve = _kasvu(0.7, 1.1, 0.5)
	var kip: CPUParticles3D = r._hiukkaset(26, 0.9, 0.07, 1.0, 5.0, Color(5.0, 2.8, 1.0), _g([[0.0, Color(1, 0.9, 0.6, 1)],
		[1.0, Color(0.9, 0.25, 0.05, 0)]]), 0, -5.0, 180.0, true)
	_paalle(tuli, 1)
	_paalle(kip, 2)
	for p: CPUParticles3D in [savu, tuli, kip]:
		p.one_shot = false
		p.explosiveness = 0.0
		p.emission_sphere_radius = 0.12 * koko
		p.emitting = true
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.2)
	l.light_energy = 3.0
	l.omni_range = 9.0 * koko
	r.add_child(l)
	return r


## Vana loppuu: uusia hiukkasia ei synny, vanhat haihtuvat (kone on maassa).
func sammuta() -> void:
	for c in get_children():
		if c is CPUParticles3D:
			(c as CPUParticles3D).emitting = false
		elif c is Light3D:
			(c as Light3D).visible = false


## Tuli ja kipinät piirretään savun päälle: samassa kohdassa olevat hiukkassolmut lajittuvat muuten sattumanvaraisesti.
static func _paalle(p: CPUParticles3D, taso: int) -> void:
	((p.mesh as QuadMesh).material as StandardMaterial3D).render_priority = taso


## Hiukkaskuvat valmiiksi ennen ensimmäistä pamausta (muuten peli nykäisee).
static func lammita() -> void:
	_puffi(2)


## Jatkuva musta savu (hylky).
static func savuta(isa: Node, paikka: Vector3, koko := 0.5) -> void:
	var r: Node3D = load("res://scripts/rajahdys.gd").new()
	r._koko = koko
	r._ikuinen = true
	isa.add_child(r)
	r.global_position = paikka
	var p: CPUParticles3D = r._hiukkaset(40, 3.5, 1.5, 2.0, 3.6, Color(0.9, 0.85, 0.8), _g([[0.0, Color(0.7, 0.28, 0.06, 0.0)],
		[0.08, Color(0.35, 0.14, 0.05, 0.8)], [0.3, Color(0.08, 0.075, 0.07, 0.75)], [1.0, Color(0.2, 0.2, 0.2, 0.0)]]), 1, 0.7, 14.0)
	p.one_shot = false
	p.explosiveness = 0.0
	p.preprocess = 3.0
	p.scale_amount_curve = _kasvu(0.5, 1.2, 2.6)
	p.emitting = true


## Pilvimäinen hiutale: pyöreä reuna, jota kohina syö (ei tasainen pallo).
static func _puffi(i: int) -> Texture2D:
	while _puffit.size() <= i:
		var n := FastNoiseLite.new()
		n.seed = 11 + _puffit.size() * 7
		n.frequency = 0.022
		n.fractal_octaves = 5
		var im := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in 128:
			for x in 128:
				var d := Vector2(x - 63.5, y - 63.5).length() / 63.5
				var k := n.get_noise_2d(x, y) * 0.5 + 0.5
				var a := smoothstep(1.0, 0.35, d + (0.5 - k) * 0.9)
				if d > 0.98:
					a = 0.0
				var v := clampf(0.45 + k * 0.75 - (y / 128.0) * 0.25, 0.0, 1.0)
				im.set_pixel(x, y, Color(v, v, v, a))
		im.generate_mipmaps()
		_puffit.append(ImageTexture.create_from_image(im))
	return _puffit[i]


func _hiukkaset(maara: int, kesto: float, leveys: float, v0: float, v1: float, vari: Color, ramppi: Gradient, puffi := 0,
		painovoima := 0.0, levitys := 180.0, additio := false) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * leveys * _koko
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _puffi(puffi)
	m.albedo_color = vari
	m.disable_fog = true
	m.proximity_fade_enabled = true
	m.proximity_fade_distance = 0.6
	if additio:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.material = m
	p.mesh = q
	p.amount = maara
	p.lifetime = kesto
	p.one_shot = true
	p.explosiveness = 0.95
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.5 * _koko
	p.direction = Vector3.UP
	p.spread = levitys
	p.initial_velocity_min = v0 * _koko
	p.initial_velocity_max = v1 * _koko
	p.gravity = Vector3(0, painovoima, 0)
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -50.0
	p.angular_velocity_max = 50.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.4
	p.color_ramp = ramppi
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(p)
	return p


static func _g(kohdat: Array) -> Gradient:
	var g := Gradient.new()
	var o := PackedFloat32Array()
	var c := PackedColorArray()
	for k in kohdat:
		o.append(k[0])
		c.append(k[1])
	g.offsets = o
	g.colors = c
	return g


static func _kasvu(a: float, b: float, c: float) -> Curve:
	var k := Curve.new()
	k.max_value = 3.0
	k.add_point(Vector2(0, a))
	k.add_point(Vector2(0.25, b))
	k.add_point(Vector2(1, c))
	return k


func _rakenna() -> void:
	# Savu ensin (taakse), sitten tuli.
	var savu := _hiukkaset(46, 4.5, 3.4, 1.5, 6.5, Color(0.9, 0.85, 0.8), _g([[0.0, Color(0.5, 0.2, 0.06, 0.0)],
		[0.08, Color(0.32, 0.17, 0.1, 0.9)], [0.3, Color(0.11, 0.1, 0.1, 0.9)], [1.0, Color(0.2, 0.2, 0.21, 0.0)]]), 1, 1.6)
	savu.damping_min = 2.0
	savu.damping_max = 4.0
	savu.scale_amount_curve = _kasvu(0.5, 1.2, 2.3)
	savu.position.y = 1.0 * _koko
	var pilari := _hiukkaset(24, 5.0, 3.0, 5.0, 11.0, Color(0.9, 0.85, 0.8), _g([[0.0, Color(0.9, 0.35, 0.08, 0.0)],
		[0.06, Color(0.75, 0.28, 0.08, 1.0)], [0.25, Color(0.13, 0.11, 0.1, 0.95)], [1.0, Color(0.2, 0.2, 0.2, 0.0)]]), 2, 0.4, 16.0)
	pilari.damping_min = 2.0
	pilari.damping_max = 3.2
	pilari.scale_amount_curve = _kasvu(0.5, 1.2, 2.4)
	var tuli := _hiukkaset(54, 1.35, 2.6, 3.0, 11.0, Color(2.1, 1.75, 1.5), _g([[0.0, Color(1.0, 0.92, 0.6, 1.0)],
		[0.16, Color(1.0, 0.62, 0.16, 1.0)], [0.45, Color(0.85, 0.24, 0.03, 0.95)], [0.75, Color(0.2, 0.05, 0.02, 0.6)],
		[1.0, Color(0.03, 0.02, 0.02, 0.0)]]), 0, 3.0)
	tuli.damping_min = 6.0
	tuli.damping_max = 11.0
	tuli.scale_amount_curve = _kasvu(0.35, 1.25, 1.7)
	tuli.position.y = 0.9 * _koko
	# Kipinät: nopeita, painovoima.
	var kip := _hiukkaset(130, 1.9, 0.09, 6.0, 21.0, Color(6.0, 3.4, 1.2), _g([[0.0, Color(1, 0.95, 0.7, 1)],
		[0.6, Color(1, 0.55, 0.15, 1)], [1.0, Color(0.8, 0.2, 0.05, 0)]]), 0, -12.0, 85.0, true)
	kip.damping_min = 0.5
	kip.damping_max = 2.0
	# Maan pölyrengas.
	var poly := _hiukkaset(44, 2.4, 2.2, 9.0, 13.0, Color(0.75, 0.66, 0.52), _g([[0.0, Color(0.8, 0.72, 0.6, 0.65)],
		[0.3, Color(0.6, 0.54, 0.46, 0.45)], [1.0, Color(0.5, 0.46, 0.4, 0.0)]]), 1, 0.0)
	poly.direction = Vector3(1, 0.05, 0)
	poly.flatness = 1.0
	poly.damping_min = 5.0
	poly.damping_max = 7.0
	poly.scale_amount_curve = _kasvu(0.4, 1.0, 1.8)
	poly.position.y = 0.3
	_paalle(tuli, 1)
	_paalle(kip, 2)
	for p in [savu, pilari, tuli, kip, poly]:
		p.emitting = true
	_valo = OmniLight3D.new()
	_valo.light_color = Color(1.0, 0.6, 0.25)
	_valo.omni_range = 42.0 * _koko
	_valo.omni_attenuation = 0.9
	_valo.position.y = 2.2 * _koko
	_valo.shadow_enabled = true
	add_child(_valo)
	# Tummia siruja.
	for i in 26:
		var mi := MeshInstance3D.new()
		mi.mesh = B.boxm(Vector3(randf_range(0.06, 0.3), randf_range(0.03, 0.08), randf_range(0.05, 0.16)) * _koko)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.16, 0.12, 0.09).lightened(randf() * 0.2)
		mi.material_override = m
		add_child(mi)
		mi.position = Vector3(randf_range(-0.6, 0.6), randf_range(0.4, 1.4), randf_range(-0.6, 0.6)) * _koko
		var a := randf() * TAU
		_lisaa_pala(mi, Vector3(cos(a), 0, sin(a)) * randf_range(3, 11) + Vector3.UP * randf_range(6, 15), global_position.y)


func _lisaa_pala(n: Node3D, v: Vector3, maa: float) -> void:
	n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_palat.append([n, v, Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized(), randf_range(3, 11), maa])


## Olemassa olevat kappaleet lentoon räjähdyksen keskeltä poispäin (savusaunan hirret, tonkka).
func lennata(solmut: Array, voima: float, maa: float) -> void:
	for n: Node3D in solmut:
		var t := n.global_transform
		n.top_level = true
		n.global_transform = t
		var d := (t.origin - global_position + Vector3(randf() - 0.5, 0.0, randf() - 0.5) * 1.5)
		d.y = 0.0
		d = d.normalized() if d.length() > 0.05 else Vector3.RIGHT
		_lisaa_pala(n, d * voima * randf_range(0.35, 1.0) + Vector3.UP * voima * randf_range(0.6, 1.45), maa)


func _process(delta: float) -> void:
	_t += delta
	if not _ikuinen and _t > 9.0:
		queue_free()
		return
	if _valo == null:
		return
	var k := exp(-_t * 3.2)
	_valo.light_energy = (20.0 * k + 2.2 * exp(-_t * 0.7) * (0.8 + 0.2 * sin(_t * 31.0))) * _koko
	for p in _palat:
		var n: Node3D = p[0]
		if not is_instance_valid(n) or p[3] == 0.0:
			continue
		p[1] += Vector3(0, -14.0, 0) * delta
		n.global_position += p[1] * delta
		n.global_rotate(p[2], p[3] * delta)
		if n.global_position.y < p[4] and p[1].y < 0.0:
			n.global_position.y = p[4]
			p[1] = Vector3(p[1].x * 0.35, -p[1].y * 0.25, p[1].z * 0.35)
			p[3] *= 0.4
			if p[1].length() < 1.0:
				p[3] = 0.0
