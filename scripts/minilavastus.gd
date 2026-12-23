extends SubViewportContainer
## 3D-lavastus CanvasLayer-minipelin taustaksi (CLAUDE.md malli 2): oma maailma SubViewportissa, taivas, aurinko, usva ja
## valmiit palat (kuusikko, koivut, ruoho, vesi, kalliopinta). Peli piirtää 2D:nä vain käyttöliittymän tämän päälle.
## Käyttö: `_lava = Lavastus.luo(self, {...})` ennen pelin omaa piirtopintaa; esineet `_lava.stage`:n lapsiksi, kamera
## `_lava.cam`. Ruudun ja maailman välit: `ruutu(p)` (maailma -> 1280x720-koordinaatti). Kuvaus: docs/minipelien-grafiikka.md.

const B := preload("res://scripts/build.gd")
const Roiskeet := preload("res://scripts/roiskeet.gd")

var stage: Node3D
var cam: Camera3D
var vp: SubViewport
var env: Environment
var aurinko: DirectionalLight3D
var _rng := RandomNumberGenerator.new()


## valinnat: yla/ala (taivaan värit), usva (väri), tiheys, aurinko (kierto asteina), valo (väri), teho, varjo (ympäristön
## valon väri), varjoteho, fov.
static func luo(peli: Node, v := {}) -> SubViewportContainer:
	var l := new()
	l._rakenna(v)
	peli.add_child(l)
	return l


func _rakenna(v: Dictionary) -> void:
	_rng.seed = 5
	set_anchors_preset(Control.PRESET_FULL_RECT)
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	vp.audio_listener_enable_3d = false
	add_child(vp)
	stage = Node3D.new()
	vp.add_child(stage)
	env = Environment.new()
	var taivas := ProceduralSkyMaterial.new()
	taivas.sky_top_color = v.get("yla", Color(0.24, 0.47, 0.8))
	taivas.sky_horizon_color = v.get("ala", Color(0.78, 0.87, 0.94))
	taivas.ground_horizon_color = taivas.sky_horizon_color
	taivas.ground_bottom_color = taivas.sky_horizon_color.darkened(0.4)
	taivas.sun_angle_max = 24.0
	taivas.sun_curve = 0.08
	env.sky = Sky.new()
	env.sky.sky_material = taivas
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = v.get("varjo", Color(0.66, 0.76, 0.92))
	env.ambient_light_energy = v.get("varjoteho", 0.55)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	if float(v.get("tiheys", 0.0)) > 0.0:
		env.fog_enabled = true
		env.fog_light_color = v.get("usva", taivas.sky_horizon_color)
		env.fog_density = v.tiheys
		env.fog_sky_affect = 0.25
	var we := WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)
	aurinko = DirectionalLight3D.new()
	aurinko.rotation_degrees = v.get("aurinko", Vector3(-42, 35, 0))
	aurinko.light_color = v.get("valo", Color(1.0, 0.95, 0.84))
	aurinko.light_energy = v.get("teho", 1.15)
	aurinko.shadow_enabled = true
	aurinko.directional_shadow_max_distance = 45.0
	stage.add_child(aurinko)
	cam = Camera3D.new()
	cam.fov = v.get("fov", 45.0)
	cam.far = 260.0
	stage.add_child(cam)
	cam.current = true


## Maailman piste 1280 x 720 -ruudulla (Vector2.INF kameran takana).
func ruutu(p: Vector3) -> Vector2:
	if cam.is_position_behind(p):
		return Vector2.INF
	return cam.unproject_position(p) * (get_viewport_rect().size / Vector2(vp.size))


## Pinta ruudukosta: f(u, v) -> Vector3 (u, v = 0..1), vari(u, v, paikka) -> Color. tahkot = kulmikas pinta omin normaalein.
func pinta(nu: int, nv: int, f: Callable, mat: Material, vari := Callable(), tahkot := false, isa: Node3D = null) -> MeshInstance3D:
	var p := PackedVector3Array()
	var c := PackedColorArray()
	for j in nv + 1:
		for i in nu + 1:
			var q: Vector3 = f.call(float(i) / nu, float(j) / nv)
			p.append(q)
			c.append(vari.call(float(i) / nu, float(j) / nv, q) if vari.is_valid() else Color.WHITE)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if tahkot:
		st.set_smooth_group(-1)
	for j in nv:
		for i in nu:
			var a := j * (nu + 1) + i
			for k: int in [a, a + nu + 1, a + 1, a + 1, a + nu + 1, a + nu + 2]:
				st.set_color(c[k])
				st.add_vertex(p[k])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	(isa if isa != null else stage).add_child(mi)
	return mi


## Pistevärillinen mattapinta (maasto).
static func maapinta() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.metallic_specular = 0.1
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Vesipinta (shaders/mini_vesi.gdshader). lisa: lapi (läpikuultavuus 0..1), aalto, korkeus, ranta_z (vaahtoava rantaviiva).
func vesi(koko: Vector2, paikka: Vector3, syva := Color(0.05, 0.17, 0.25), taivas := Color(0.42, 0.6, 0.7), lisa := {}) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = koko
	mi.mesh = pm
	mi.position = paikka
	mi.material_override = B.shader_mat("res://shaders/mini_vesi.gdshader", {"syva": syva, "taivas": taivas, "lapi": 0.0}.merged(lisa, true))
	stage.add_child(mi)
	return mi


## Metsä: puut = [Vector3 (tyvi), pituus m, laji "kuusi" | "manty" | "koivu"]. Yksi MultiMesh lajia kohti.
func metsa(puut: Array) -> void:
	for laji: String in ["kuusi", "manty", "koivu"]:
		var omat := puut.filter(func(p: Array) -> bool: return p[2] == laji)
		if omat.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _puu(laji)
		mm.instance_count = omat.size()
		for i in omat.size():
			var h: float = omat[i][1]
			var lev := h * _rng.randf_range(0.85, 1.15)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(lev, h, lev)), omat[i][0]))
			var k := _rng.randf_range(0.82, 1.12)
			mm.set_instance_color(i, Color(k * _rng.randf_range(0.94, 1.08), k, k * _rng.randf_range(0.9, 1.05)))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		var m := maapinta()
		mi.material_override = m
		stage.add_child(mi)


## Puu, jonka pituus on 1: kuusi (roikkuvat oksakerrokset), mänty (punertava runko, latvus ylhäällä), koivu (tuohi, lehvistö).
func _puu(laji: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var r := RandomNumberGenerator.new()
	r.seed = hash(laji)
	match laji:
		"kuusi":
			_runko(st, 0.0, 0.95, 0.016, 0.003, [Color(0.3, 0.21, 0.15)])
			for k in 11:
				var u := k / 10.0
				var y := lerpf(0.1, 0.9, u)
				var sade := lerpf(0.17, 0.03, pow(u, 0.85)) * r.randf_range(0.9, 1.08)
				_oksakerros(st, r, y, sade, lerpf(0.13, 0.1, u), 13, Color(0.1, 0.2, 0.11), Color(0.2, 0.36, 0.17))
		"manty":
			_runko(st, 0.0, 0.93, 0.017, 0.006, [Color(0.32, 0.23, 0.18), Color(0.66, 0.36, 0.2)])
			for k in 9:
				var a := r.randf() * TAU
				var u := k / 8.0
				var p := Vector3(cos(a), 0, sin(a)) * lerpf(0.12, 0.02, u) + Vector3.UP * lerpf(0.6, 0.95, u)
				_tupsu(st, r, p, Vector3(0.12, 0.05, 0.12) * lerpf(1.0, 0.7, u), Color(0.13, 0.25, 0.14), Color(0.27, 0.42, 0.22))
		"koivu":
			_runko(st, 0.0, 0.9, 0.012, 0.003, [Color(0.93, 0.92, 0.88)])
			for k in 16:  # mustat arvet ja tumma tyvi
				var a := r.randf() * TAU
				var y := pow(r.randf(), 1.6) * 0.75
				var s := lerpf(0.0128, 0.0045, y / 0.9)
				var w := r.randf_range(0.5, 1.1)
				var h := r.randf_range(0.004, 0.011)
				for i in 3:
					var u0 := a + w * i / 3.0
					var u1 := a + w * (i + 1) / 3.0
					_nelio(st, Vector3(cos(u0) * s, y, sin(u0) * s), Vector3(cos(u1) * s, y, sin(u1) * s), Vector3(cos(u1) * s, y + h, sin(u1) * s), Vector3(cos(u0) * s, y + h, sin(u0) * s), Color(0.13, 0.12, 0.11))
			for k in 34:
				var a := r.randf() * TAU
				var u := k / 33.0
				var p := Vector3(cos(a), 0, sin(a)) * lerpf(0.17, 0.03, u) * sqrt(r.randf_range(0.3, 1.0)) + Vector3.UP * (lerpf(0.36, 0.95, u) + r.randf_range(-0.03, 0.03))
				if k % 2 == 0:  # tiheä sisus, jonka päälle lehdet
					_tupsu(st, r, p * Vector3(0.75, 1, 0.75), Vector3(0.05, 0.06, 0.05) * lerpf(1.1, 0.7, u), Color(0.13, 0.26, 0.08), Color(0.27, 0.42, 0.14))
				for i in 16:  # riippuvat oksankärjet: pieniä lehtiryppäitä
					var s := Vector3(r.randfn(), r.randfn(), r.randfn()).limit_length(1.5) * Vector3(0.036, 0.038, 0.036) * lerpf(1.1, 0.7, u)
					var q := p + s - Vector3(0, 0.02 * r.randf(), 0)
					var suunta := Vector3(r.randf_range(-1, 1), r.randf_range(-1.6, 0.2), r.randf_range(-1, 1)).normalized() * r.randf_range(0.014, 0.024)
					var sivu := suunta.cross(Vector3(r.randf_range(-1, 1), 1.0, r.randf_range(-1, 1))).normalized() * 0.011
					var c := Color(0.24, 0.42, 0.13).lerp(Color(0.6, 0.74, 0.3), clampf(0.45 + s.y * 7.0 + r.randf_range(-0.25, 0.25), 0.0, 1.0))
					_nelio(st, q - suunta, q + sivu, q + suunta, q - sivu, c)
					_nelio(st, q - suunta, q - sivu, q + suunta, q + sivu, c)
	st.generate_normals()
	return st.commit()


func _runko(st: SurfaceTool, y0: float, y1: float, r0: float, r1: float, varit: Array) -> void:
	for k in 6:
		var a := y0 + (y1 - y0) * k / 6.0
		var b := y0 + (y1 - y0) * (k + 1) / 6.0
		var ra := lerpf(r0, r1, k / 6.0)
		var rb := lerpf(r0, r1, (k + 1) / 6.0)
		var c: Color = varit[mini(k * varit.size() / 6 if varit.size() < 3 else k, varit.size() - 1)]
		for i in 7:
			var u := Vector3(cos(TAU * i / 7.0), 0, sin(TAU * i / 7.0))
			var w := Vector3(cos(TAU * (i + 1) / 7.0), 0, sin(TAU * (i + 1) / 7.0))
			_nelio(st, u * ra + Vector3.UP * a, w * ra + Vector3.UP * a, w * rb + Vector3.UP * b, u * rb + Vector3.UP * b, c)


func _nelio(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	for q: Vector3 in [a, c, b, a, d, c]:
		st.set_color(col)
		st.add_vertex(q)


## Kuusen oksakerros: roikkuva tähti, jonka joka toinen kärki on lyhyempi; sisus tumma, kärjet vaaleat.
func _oksakerros(st: SurfaceTool, r: RandomNumberGenerator, y: float, sade: float, kork: float, n: int, tumma: Color, vaalea: Color) -> void:
	var karjet := PackedVector3Array()
	var kierto := r.randf() * TAU
	for i in n * 2:
		var a := kierto + TAU * i / (n * 2.0)
		var s := sade * (r.randf_range(0.9, 1.15) if i % 2 == 0 else r.randf_range(0.55, 0.68))
		karjet.append(Vector3(cos(a) * s, y - (0.03 if i % 2 == 0 else 0.008), sin(a) * s))
	var huippu := Vector3(0, y + kork, 0)
	for i in n * 2:
		var p := karjet[i]
		var q := karjet[(i + 1) % (n * 2)]
		for t: Array in [[huippu, tumma.lerp(vaalea, 0.35)], [q, vaalea if (i + 1) % 2 == 0 else tumma], [p, vaalea if i % 2 == 0 else tumma]]:
			st.set_color(t[1])
			st.add_vertex(t[0])
		for t: Array in [[Vector3(0, y + 0.01, 0), tumma.darkened(0.4)], [p, tumma], [q, tumma]]:
			st.set_color(t[1])
			st.add_vertex(t[0])


## Lehvästön tupsu: epäsäännöllinen monitahokas, yläpinta vaalea ja alapinta tumma.
func _tupsu(st: SurfaceTool, r: RandomNumberGenerator, p: Vector3, koko: Vector3, tumma: Color, vaalea: Color) -> void:
	var renkaat := []
	for j in 5:
		var fi := PI * j / 4.0
		var rivi := PackedVector3Array()
		for i in 7:
			var a := TAU * i / 7.0 + j * 0.45
			var k := r.randf_range(0.82, 1.18)
			rivi.append(p + Vector3(cos(a) * sin(fi), -cos(fi), sin(a) * sin(fi)) * koko * k)
		renkaat.append(rivi)
	for j in 4:
		var c := tumma.lerp(vaalea, clampf((j + r.randf_range(-0.3, 0.3)) / 3.0, 0.0, 1.0))
		for i in 7:
			_nelio(st, renkaat[j][i], renkaat[j][(i + 1) % 7], renkaat[j + 1][(i + 1) % 7], renkaat[j + 1][i], c)


## Ruohoa alueelle (xz): n tupasta, korkeus(x, z) antaa maanpinnan ja tiheys(x, z) 0..1 karsii (Callable tai tyhjä).
func ruoho(alue: Rect2, n: int, korkeus: Callable, h := 0.45, tyvi := Color(0.13, 0.24, 0.08), karki := Color(0.52, 0.64, 0.26),
		tiheys := Callable()) -> MultiMeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 9
	for k in 7:
		var a := TAU * k / 7.0 + r.randf() * 0.5
		var u := Vector3(cos(a), 0, sin(a))
		var s := Vector3(-u.z, 0, u.x) * 0.035
		var juuri := u * r.randf_range(0.02, 0.1)
		var yla := juuri + u * r.randf_range(0.08, 0.26) + Vector3.UP * r.randf_range(0.65, 1.05)
		var vali := juuri.lerp(yla, 0.55) - u * 0.03
		for t: Array in [[juuri - s, 0.0], [juuri + s, 0.0], [vali + s * 0.8, 0.55], [juuri - s, 0.0], [vali + s * 0.8, 0.55], [vali - s * 0.8, 0.55],
				[vali - s * 0.8, 0.55], [vali + s * 0.8, 0.55], [yla, 1.0]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0, t[1]))
			st.add_vertex(t[0])
	var paikat := []
	for i in n:
		var x := r.randf_range(alue.position.x, alue.end.x)
		var z := r.randf_range(alue.position.y, alue.end.y)
		if tiheys.is_valid() and r.randf() > float(tiheys.call(x, z)):
			continue
		paikat.append(Vector3(x, korkeus.call(x, z), z))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = paikat.size()
	for i in paikat.size():
		var k := h * r.randf_range(0.6, 1.3)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(h * 1.4, k, h * 1.4)), paikat[i]))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = B.shader_mat("res://shaders/mini_ruoho.gdshader", {"tyvi": tyvi, "karki": karki})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(mi)
	return mi


## Kumpupilviä taivaalle: pehmeistä läikistä koottuja, alareuna tasaisempi. suunta = keskikohdan suunta (yksikkövektori).
func pilvet(n: int, suunta := Vector3(0, 0.16, -1), leveys := 1.1) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var sivu := suunta.cross(Vector3.UP).normalized()
	for k in n:
		var keski := suunta * 220.0 + sivu * (float(k) / maxf(n - 1, 1) - 0.5) * 220.0 * leveys + Vector3.UP * r.randf_range(-14.0, 26.0)
		var koko := r.randf_range(9.0, 17.0)
		for i in 9:
			var x := (i - 4) / 4.0
			var u: MeshInstance3D = Roiskeet.tahra(Color(1, 1, 1, 0.62))
			var m: StandardMaterial3D = (u.mesh as QuadMesh).material
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.disable_fog = true
			var s := koko * (1.25 - 0.6 * absf(x)) * r.randf_range(0.8, 1.2)
			u.position = keski + sivu * x * koko * 1.5 + Vector3.UP * s * 0.22
			stage.add_child(u)
			u.look_at_from_position(u.position, u.position * 2.0, Vector3.UP)
			u.scale = Vector3(s * 2.0, s * 1.15, 1)


## Kallioseinä (shaders/kallio.gdshader): f(u, v) kuten pinta().
func kallio(nu: int, nv: int, f: Callable, savy := Color(0.52, 0.5, 0.49), sammal := 0.5, isa: Node3D = null) -> MeshInstance3D:
	return pinta(nu, nv, f, B.shader_mat("res://shaders/kallio.gdshader", {"savy": savy, "sammal": sammal}), Callable(), true, isa)
