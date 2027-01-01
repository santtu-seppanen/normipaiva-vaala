extends RefCounted
## Staattiset apurit primitiivimuotojen rakentamiseen (talot, ihmiset, autot, kyltit)
## sekä jaetut materiaalit ja kohinatekstuuri.
const Lukko := preload("res://scripts/lukko.gd")
const Verkot := preload("res://scripts/verkot.gd")
const Taustarakennus := preload("res://scripts/taustarakennus.gd")

static var _mats := {}
static var _diag := -1


## Diagnostiikkatulosteet vain testiajoissa: tools/testit/aja.sh välittää aina omat argumenttinsa (--scene=...,
## tulostekansio), tavallinen pelikäynnistys (godot ./) ei. Varoitukset ja oikeat viat tulostetaan aina.
static func diag() -> bool:
	if _diag < 0:
		_diag = 0 if OS.get_cmdline_user_args().is_empty() else 1
	return _diag == 1

static var _fonts := {}


## Järjestelmäfontti välimuistista: jokainen SystemFont lataa fonttitiedoston ja rasteroi kirjaimet omaan atlakseensa,
## joten kyltti kohden uusi fontti vei satoja megatavuja.
## Koneen oma fontti. Jos mitään nimetyistä ei ole (selaimessa ei koskaan, Linuxissa harvoin), pelin mukana tuleva vastine
## (assets/fontit) ensimmäisen tunnetun nimen mukaan: muuten käsiala ja otsikot näkyisivät tavallisena perusfonttina.
const OMAT_FONTIT := {"Bradley Hand": "kasin", "Brush Script MT": "sivellin", "Impact": "kapea", "Arial Black": "lihava", "Helvetica Neue": "virallinen"}


static func sys_font(names: PackedStringArray, weight := 400, italic := false) -> Font:
	var key := "%s/%d/%s" % [",".join(names), weight, italic]
	if not Lukko.on(_fonts, key):
		var oma := ""
		var loytyi := false
		for n in names:
			if OMAT_FONTIT.has(n) and oma == "":
				oma = n
			loytyi = loytyi or (n != "sans-serif" and OS.get_system_font_path(n) != "")
		var f: Font
		if loytyi or oma == "":
			var sf := SystemFont.new()
			sf.font_names = names
			sf.font_weight = weight
			sf.font_italic = italic
			f = sf
		else:
			var fv := FontVariation.new()
			fv.base_font = load("res://assets/fontit/%s.woff2" % OMAT_FONTIT[oma])
			fv.fallbacks = [ThemeDB.fallback_font]  # merkit, joita fontissa ei ole
			if oma == "Impact":  # kapea ja hyvin paksu
				fv.variation_embolden = 0.7
			f = fv
		Lukko.aseta(_fonts, key, f)
	return Lukko.hae(_fonts, key)
static var _noise: NoiseTexture2D
static var _shaders := {}


## Värin mukaan jaettu materiaali (ei saa muokata: kopioi ensin). Heikko viittaus kuten primitiiveissä: satunnaiset
## värit eivät jää muistiin, kun niitä käyttävät solmut vapautuvat.
static var _color_mats := {}  # väri -> WeakRef(StandardMaterial3D)
static var _color_added := 0


static func mat(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	var m: StandardMaterial3D = Lukko.hae_heikko(_color_mats, key)
	if m == null:
		m = StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.85
		Taustarakennus.pida(m)
		_color_added += 1
		Lukko.aseta_heikko(_color_mats, key, m, _color_added % 2048 == 0)
	return m


## Verteksiväri sRGB:nä (kuten mat(color):n väri): yhdistetyt koristeet näyttävät samalta kuin erillisinä.
static func vcol_srgb_mat() -> StandardMaterial3D:
	if not Lukko.on(_mats, "vcol_srgb"):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.85
		Lukko.aseta(_mats, "vcol_srgb", m)
	return Lukko.hae(_mats, "vcol_srgb")


static func unshaded(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	Taustarakennus.pida(m)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func noise_tex() -> NoiseTexture2D:
	if _noise == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.012
		n.fractal_octaves = 4
		_noise = NoiseTexture2D.new()
		_noise.width = 512
		_noise.height = 512
		_noise.seamless = true
		_noise.generate_mipmaps = true
		_noise.noise = n
	return _noise


## Rakennettujen pintojen yksityiskohdat (shaders/pinnat.gdshaderinc): puu, rappaus, asfaltti ja maalattu puu kanavina.
const PINNAT := "res://assets/luonto/pinnat.png"
const MAA := "res://shaders/ground.gdshader"
static var _pinnat: Texture2D
## Pinnan laji värin alfassa: B.pinta(väri, B.PINTA_TIILI). Yli yhden oleva alfa ei sekoitu läpinäkyvyyteen, joten saman värin voi
## antaa mille tahansa apufunktiolle (B.mesh, B.box, B.Batch, osat_verkko), ja pinta tehdään talo.gdshaderilla valokuvien
## yksityiskohdin. Tavallinen väri (alfa 1) on tasainen maalipinta. darkened ja lightened säilyttävät lajin, lerp ei.
const PINTA_VAAKA := 1.08
const PINTA_PYSTY := 1.16
const PINTA_TIILI := 1.24
const PINTA_RAPPAUS := 1.32
const PINTA_BETONI := 1.40
const PINTA_PELTIKATTO := 1.48
const PINTA_TIILIKATTO := 1.56
const PINTA_HUOPA := 1.64
const PINTA_LASI := 1.72
const PINTA_PAANU := 1.88  # suomupaanu: 20 cm rivit, pyöristetyt alareunat (Kajaanin asema)
const PINTA_PUU := 1.80  # paljas harmaantunut lauta: syyt pystyyn, laudat omina kappaleinaan
const PINTA_LANKKU := 1.96  # sama puu, syysuunta UV:stä metreinä (x = leveyteen, y = pituuteen): terassin kansi, kaiteen juoksut


static func pinta(c: Color, laji: float) -> Color:
	return Color(c.r, c.g, c.b, laji)


## Väri verteksiin: laji mahtuu välille 0-1 (talo.gdshader lukee sen 0,08:n välein ykkösestä alaspäin).
static func verteksivari(c: Color) -> Color:
	return Verkot.vari(c)


## Materiaali väristä: laji (alfa yli 1) tekee talo.gdshader-pinnan, muu väri tavallisen (mat).
static func aine(c: Color, kaksipuolinen := false) -> Material:
	if c.a <= 1.001:
		return mat(c)
	var key := "aine%s%s" % [c, kaksipuolinen]
	if not Lukko.on(_mats, key):
		var m: ShaderMaterial = shader_mat("res://shaders/talo_kaksi.gdshader" if kaksipuolinen else "res://shaders/talo.gdshader", {"oma": Vector4(c.r, c.g, c.b, 2.0 - c.a)})
		m.set_meta("pinta", c)  # merge_static yhdistää nämä samaan erään muiden osien kanssa
		Lukko.aseta(_mats, key, m)
	return Lukko.hae(_mats, key)


## Osat [[verkko, paikka, väri, kierto], ...] yhdeksi pinnaksi talo.gdshaderille: MultiMesh piirtyy yhdellä kutsulla, ei kutsu osaa kohti.
static func osat_verkko(osat: Array) -> ArrayMesh:
	var bt := Batch.new()
	for o: Array in osat:
		bt.add(o[0], Transform3D(Basis.from_euler(o[3] if o.size() > 3 else Vector3.ZERO), o[1]), o[2])
	var am := bt.commit()
	am.surface_set_material(0, talo_mat())
	return am


## Yhdistettyjen talojen, ikkunoiden ja räystäiden yhteinen materiaali (B.Batch, ikkunat.gd).
static func talo_mat() -> ShaderMaterial:
	if not Lukko.on(_mats, "talo"):
		Lukko.aseta(_mats, "talo", shader_mat("res://shaders/talo.gdshader"))
	return Lukko.hae(_mats, "talo")


static func pinnat() -> Texture2D:
	if _pinnat == null:
		_pinnat = load(PINNAT)
	return _pinnat


## Maanpinnan laji väreistä (ground.gdshader): 0 nurmi, 1 sora ja hiekka, 2 asfaltti, 3 betoni, -1 ei kuvaa (esim. sininen kangas).
static func maan_laji(a: Color, b: Color) -> int:
	var c := (a + b) * 0.5
	var iso := maxf(c.r, maxf(c.g, c.b))
	var kyllaisyys := (iso - minf(c.r, minf(c.g, c.b))) / maxf(iso, 0.001)
	if kyllaisyys < 0.11:
		return 2 if iso < 0.36 else 3
	if c.b >= iso - 0.001:
		return -1
	if c.g >= c.r * 0.98:
		return 0
	return 1 if kyllaisyys < 0.5 else 3


static func shader_mat(path: String, params := {}) -> ShaderMaterial:
	if not Lukko.on(_shaders, path):
		Lukko.aseta(_shaders, path, load(path))
	var m := ShaderMaterial.new()
	Taustarakennus.pida(m)
	m.shader = Lukko.hae(_shaders, path)
	m.set_shader_parameter("noise_tex", noise_tex())
	m.set_shader_parameter("pinta_tex", pinnat())
	for k in params:
		m.set_shader_parameter(k, params[k])
	if path == MAA:
		var laji: int = params.get("laji", maan_laji(params["color_a"], params["color_b"]) if params.has_all(["color_a", "color_b"]) else -1)
		m.set_shader_parameter("laji", float(laji))
		if laji >= 0:
			m.set_shader_parameter("kuva", pinnat() if laji >= 2 else load("res://assets/luonto/maa_nurmi.jpg" if laji == 0 else "res://assets/luonto/maa_sora.jpg"))
			m.set_shader_parameter("maa_normaali", load("res://assets/luonto/maa_normaali.png"))
	return m


## Maaston ja maanpinnan materiaali valokuvapinnoin (shaders/maa.gdshaderinc: ground_blend, sora).
static func maa_mat(path: String, params := {}) -> ShaderMaterial:
	var p := {"maa_nurmi": load("res://assets/luonto/maa_nurmi.jpg"), "maa_sora": load("res://assets/luonto/maa_sora.jpg"),
		"maa_normaali": load("res://assets/luonto/maa_normaali.png")}
	p.merge(params)
	return shader_mat(path, p)


## Primitiivimeshit jaetaan: samankokoinen laatikko, sylinteri tai pallo on yksi resurssi (ennen jokainen kutsu
## teki oman meshinsä: kymmeniätuhansia resursseja ja omat verteksipuskurit). Palautettua meshiä ei saa muokata.
## Välimuisti pitää vain heikon viittauksen: mesh jaetaan niin kauan kuin jokin solmu käyttää sitä ja vapautuu
## sen jälkeen. Ennen satunnaisen kokoiset (junamatkan maisemapuut, lätäköt) jäivät tänne pysyvästi (muistivuoto).
static var _prims := {}  # avain -> WeakRef(PrimitiveMesh)
static var _prims_added := 0


static func _prim(key: String, make: Callable) -> PrimitiveMesh:
	var m: PrimitiveMesh = Lukko.hae_heikko(_prims, key)
	if m == null:
		m = make.call()
		_prims_added += 1
		Lukko.aseta_heikko(_prims, key, m, _prims_added % 4096 == 0)
	return m


static func boxm(size: Vector3) -> BoxMesh:
	return _prim("b%.3f,%.3f,%.3f" % [size.x, size.y, size.z], func() -> PrimitiveMesh:
		var b := BoxMesh.new()
		b.size = size
		return b)


static func cyl(top: float, bottom: float, height: float, segments := 12) -> CylinderMesh:
	return _prim("c%.4f,%.4f,%.3f,%d" % [top, bottom, height, segments], func() -> PrimitiveMesh:
		var c := CylinderMesh.new()
		c.top_radius = top
		c.bottom_radius = bottom
		c.height = height
		c.radial_segments = segments
		c.rings = 0
		return c)


static func sphere(radius: float, segments := 16) -> SphereMesh:
	return _prim("s%.4f,%d" % [radius, segments], func() -> PrimitiveMesh:
		var s := SphereMesh.new()
		s.radius = radius
		s.height = radius * 2.0
		s.radial_segments = segments
		s.rings = segments / 2
		return s)


static func capsule(radius: float, height: float) -> CapsuleMesh:
	return _prim("k%.4f,%.3f" % [radius, height], func() -> PrimitiveMesh:
		var c := CapsuleMesh.new()
		c.radius = radius
		c.height = height
		c.radial_segments = 12
		c.rings = 4
		return c)


static func mesh(parent: Node3D, m: Mesh, pos: Vector3, color: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = aine(color)
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


## Pystylauta, jonka ala- ja yläpää ovat vinot: nelikulmio xy-tasossa (x0, b0) (x1, b1) (x1, t1) (x0, t0) paksuutena
## depth z:n ympärillä. Pyöreän päädyn tai väliseinän laudat (mokki.gd _build_barrel, cutscene.gd _barrel_room):
## päät ovat kaaren jänteitä, joten reunaan ei jää porrasta kuten suorapäisistä laatikoista.
static func plank_quad(parent: Node3D, x0: float, x1: float, b0: float, b1: float, t0: float, t1: float, z: float,
		depth: float, color: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p: Array[Vector2] = [Vector2(x0, b0), Vector2(x1, b1), Vector2(x1, t1), Vector2(x0, t0)]
	var c: Vector2 = (p[0] + p[1] + p[2] + p[3]) / 4.0
	var zf := z - depth / 2.0
	var zb := z + depth / 2.0
	_face(st, [Vector3(p[0].x, p[0].y, zf), Vector3(p[1].x, p[1].y, zf), Vector3(p[2].x, p[2].y, zf), Vector3(p[3].x, p[3].y, zf)],
		Vector3(0, 0, -1))
	_face(st, [Vector3(p[0].x, p[0].y, zb), Vector3(p[1].x, p[1].y, zb), Vector3(p[2].x, p[2].y, zb), Vector3(p[3].x, p[3].y, zb)],
		Vector3(0, 0, 1))
	for i in 4:
		var a: Vector2 = p[i]
		var b: Vector2 = p[(i + 1) % 4]
		if a.distance_to(b) < 1e-5:
			continue
		var e := b - a
		var nrm := Vector2(e.y, -e.x).normalized()
		if nrm.dot((a + b) / 2.0 - c) < 0.0:
			nrm = -nrm
		_face(st, [Vector3(a.x, a.y, zf), Vector3(b.x, b.y, zf), Vector3(b.x, b.y, zb), Vector3(a.x, a.y, zb)], Vector3(nrm.x, nrm.y, 0))
	return mesh(parent, st.commit(), Vector3.ZERO, color)


## Tasainen nelikulmio q[0..3] normaalilla out; kiertosuunta valitaan normaalin mukaan (Godotissa etupinta myötäpäivään).
static func _face(st: SurfaceTool, q: Array, out: Vector3) -> void:
	var a: Vector3 = q[0]
	var b: Vector3 = q[1]
	var cc: Vector3 = q[2]
	var d: Vector3 = q[3]
	var n := (b - a).cross(d - a)
	if n.length_squared() < 1e-14:
		n = (cc - b).cross(a - b)
	var order := [q[0], q[2], q[1], q[0], q[3], q[2]] if n.dot(out) >= 0.0 else [q[0], q[1], q[2], q[0], q[2], q[3]]
	for v: Vector3 in order:
		st.set_normal(out)
		st.add_vertex(v)


## Sylinteri kahden pisteen välille (putket, pinnat).
static func tube(parent: Node3D, a: Vector3, b: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var mi := mesh(parent, cyl(radius, radius, a.distance_to(b), 6), (a + b) / 2.0, color)
	var dir := (b - a).normalized()
	var up := Vector3.UP
	if absf(dir.dot(up)) < 0.999:
		var axis := up.cross(dir).normalized()
		mi.basis = Basis(axis, up.angle_to(dir))
	return mi


## Laatikko, oletuksena törmäyksellä (StaticBody3D).
static func box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, collide := true) -> Node3D:
	if not collide:
		return mesh(parent, boxm(size), pos, color)
	var body := StaticBody3D.new()
	body.position = pos
	parent.add_child(body)
	body.add_child(box_shape(size))
	mesh(body, boxm(size), Vector3.ZERO, color)
	return body


## Kiinteä laatikko (verkko ja törmäys samassa paikassa): palauttaa verkon. Sisätilojen huonekalut.
static func solid(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := mesh(parent, boxm(size), pos, color)
	var body := StaticBody3D.new()
	body.position = pos
	body.add_child(box_shape(size))
	parent.add_child(body)
	return mi


## Seinä pisteestä a pisteeseen b (x, z), korkeus h; törmäys vain korkeuteen collide_h asti, ohuin paksuus min_t.
static func wall(parent: Node3D, a: Vector2, b: Vector2, h: float, color: Color, collide_h: float, min_t := 0.2) -> MeshInstance3D:
	var c := (a + b) / 2.0
	var size := Vector3(maxf(absf(b.x - a.x), min_t), h, maxf(absf(b.y - a.y), min_t))
	var mi := mesh(parent, boxm(size), Vector3(c.x, h / 2.0, c.y), color)
	var body := StaticBody3D.new()
	body.position = Vector3(c.x, 0, c.y)
	body.add_child(box_shape(Vector3(size.x, collide_h, size.z), Vector3(0, collide_h / 2.0, 0)))
	parent.add_child(body)
	return mi


## Minipelin ruututeksti: keskitetty, mustat reunat, ylä- (y < 0 ei käytössä) tai alareunan mukaan (bottom). Ei hiiren kaappausta.
static func hud_label(parent: Node, font_size: int, y: float, bottom: bool) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 7)
	l.anchor_right = 1.0
	if bottom:
		l.anchor_top = 1.0
		l.anchor_bottom = 1.0
	l.offset_top = y
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


## Kalastuspelien tekstikenttä (ruutukoordinaatit, 1280 tai 800 px leveä, rivitys, mustat reunat).
static func ui_label(parent: Node, pos: Vector2, font_size: int, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = Vector2(1280 if align == HORIZONTAL_ALIGNMENT_CENTER else 800, 60)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	parent.add_child(l)
	return l


static func box_shape(size: Vector3, pos := Vector3.ZERO) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.position = pos
	return cs


## Katos, lippa tai räystäs, josta mennään alta läpi: ei törmäyspintaa, mutta seurantakamera ei nouse sen päälle
## (cam_ctl.gd paikka, V-741). Alue omalla kerroksellaan: maan haku ja hahmot eivät näe sitä. Kierto radiaaneina.
const KAMERAKATTO := 1 << 24

static func kamerakatto(parent: Node, koko: Vector3, paikka: Vector3, kierto := Vector3.ZERO) -> Area3D:
	var a := Area3D.new()
	a.name = "Kamerakatto"
	a.collision_layer = KAMERAKATTO
	a.collision_mask = 0
	a.monitoring = false
	a.input_ray_pickable = false
	a.position = paikka
	a.rotation = kierto
	a.add_child(box_shape(koko))
	parent.add_child(a, true)
	return a


## Sama valmiin kattoverkon koosta ja asennosta (katos, markiisi, harjakatto).
static func kamerakatto_verkosta(mi: MeshInstance3D) -> Area3D:
	var ab := mi.mesh.get_aabb()
	var sk := mi.transform.basis.get_scale()
	var a := kamerakatto(mi.get_parent(), (ab.size * sk).max(Vector3.ONE * 0.05), mi.transform * ab.get_center())
	a.basis = mi.transform.basis.orthonormalized()
	return a


static func capsule_shape(radius: float, height: float) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = radius
	cap.height = height
	cs.shape = cap
	cs.position.y = height / 2.0
	return cs


## Opaste: maailmassa leijuva paikan tai hahmon nimi. Näkyy vain, kun asetus "Näytä opasteet" on päällä
## (main.gd päivittää ryhmän näkyvyyden asetuksen muuttuessa). Puhekuplat eivät ole opasteita.
const GUIDES := "opasteet"


static func guide(parent: Node3D, text: String, pos: Vector3, size: int, color: Color, billboard := true) -> Label3D:
	var l := label(parent, text, pos, size, color, billboard)
	l.add_to_group(GUIDES)
	l.visible = Settings.get_v("show_guides")
	return l


const LABEL_MAX_FONT := 96


## Epäsäännöllinen, sileä luonnonkivi (säde r, muoto luvusta k): pinta kallio.gdshader.
static func kivi_mesh(k: int, r: float, tiheys := 22) -> ArrayMesh:
	var pallo := SphereMesh.new()
	pallo.radius = 1.0
	pallo.height = 2.0
	pallo.radial_segments = tiheys  # satojen kivien parvessa harvempi
	pallo.rings = maxi(5, tiheys * 12 / 22)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var arr := pallo.get_mesh_arrays()
	var pts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uvt: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	for i: int in arr[Mesh.ARRAY_INDEX]:
		var p := pts[i]
		var muoto := 1.0 + 0.1 * sin(p.x * 2.6 + k * 1.3) * cos(p.z * 2.2 + k) + 0.07 * sin(p.y * 3.4 + p.x * 1.7 + k * 2.1)
		st.set_uv(uvt[i])
		st.add_vertex(Vector3(p.x, clampf(p.y, -0.8, 0.82), p.z * (0.8 + 0.12 * sin(k * 2.7))) * muoto * r)
	st.index()
	st.generate_normals()
	return st.commit()


## Yksittäinen luonnonkivi (kivi_mesh, graniittipinta): k = muoto, r = säde, mitat = venytys, harmaa = sävy.
static func kivi(parent: Node3D, k: int, r: float, paikka: Vector3, mitat := Vector3.ONE, harmaa := 0.46, sammal := 0.15) -> MeshInstance3D:
	var m := mesh(parent, kivi_mesh(k, r), paikka, Color.WHITE)
	m.material_override = shader_mat("res://shaders/kallio.gdshader", {"savy": Color(harmaa, harmaa * 0.98, harmaa * 0.94), "sammal": sammal})
	m.basis = Basis(Vector3.UP, k * 1.7).scaled(mitat)
	return m


## Nuotion kivikehä: epäsäännölliset luonnonkivet (pallo, jota painellaan aalloilla) hieman eri kokoisina, tummemmat noesta, ja
## tuhka keskellä. Lähikuvaan (makkaranpaisto) riittävän sileät.
static func nuotiokivet(parent: Node3D, keskus: Vector3, sade: float, maara := 10) -> void:
	for k in maara:
		var a := TAU * k / maara + 0.12 * sin(k * 2.3)
		var r := 0.145 + 0.03 * sin(k * 1.9 + 0.6)
		var harmaa := 0.5 - 0.055 * (k % 4)
		var kivi := mesh(parent, kivi_mesh(k, r), keskus + Vector3(cos(a) * sade, r * 0.55, sin(a) * sade), Color.WHITE)
		kivi.material_override = shader_mat("res://shaders/kallio.gdshader", {"savy": Color(harmaa, harmaa * 0.97, harmaa * 0.93), "sammal": -3.0})  # tulen vieressä ei kasva sammal
		kivi.rotation = Vector3(0.12 * sin(k * 3.1), -a + PI / 2.0 + 0.4 * sin(k * 1.4), 0.1 * cos(k * 2.0))
	mesh(parent, cyl(sade * 0.8, sade * 0.86, 0.03, 24), keskus + Vector3(0, 0.012, 0), Color(0.17, 0.16, 0.155))


static func label(parent: Node3D, text: String, pos: Vector3, size: int, color: Color, billboard := false) -> Label3D:
	var l := Label3D.new()
	l.text = text
	# Isot tekstit (paikannimet, 600 px) pienemmällä fonttikoolla ja isommalla pikselikoolla: maailmassa sama koko,
	# mutta jokaista kirjainta ei rasteroida fonttiatlakseen satojen pikselien kokoisena (paikannimet veivät 900 Mt).
	var fs := mini(size, LABEL_MAX_FONT)
	l.font_size = fs
	l.pixel_size = 0.01 * size / fs
	l.modulate = color
	l.outline_size = maxi(maxi(8, size / 8) * fs / size, 4)
	l.outline_modulate = Color(0.1, 0.05, 0.0)
	l.position = pos
	if billboard:
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
	parent.add_child(l)
	return l


## Puhekupla hahmon yläpuolelle: teksti on aina saman kokoista ruudulla (fixed_size: läheltä ei paisu jättimäiseksi
## eikä kaukaa kutistu), rivittyy (BUBBLE_WIDTH px) ja siinä on paksu musta ääriviiva, jotta se erottuu mistä
## taustasta tahansa. Teksti asetetaan label.text:llä.
const BUBBLE_WIDTH := 520.0
const BUBBLE_FONT := 40
const BUBBLE_PIXEL := 0.0012
## Guard-kuplan oletusnäkyvyysetäisyys kamerasta (m): kiinteän kokoinen kupla ilman syvyystestiä näkyisi muuten puiden ja
## seinien läpi satojen metrien päähän (V-226 d). Kaukaa avoimen kentän yli huutava (Cooperin vääpeli radan toisella
## puolella) antaa bubble(..., range = 0.0) = ei rajaa. Välianimaatioiden kuplat (guard = false) rajaa ohjaaja itse.
const BUBBLE_RANGE := 60.0
static func bubble(parent: Node3D, pos: Vector3, color := Color.WHITE, scale := 1.0, guard := true, range := BUBBLE_RANGE) -> Label3D:
	var l: Label3D = preload("res://scripts/bubble.gd").new()
	l.rest = pos
	l.guard = guard
	l.text = ""
	l.font_size = BUBBLE_FONT
	l.pixel_size = BUBBLE_PIXEL * scale  # sisätilojen yläkamera: scale < 1, ettei kupla karkaa ruudun yläreunan yli
	l.fixed_size = true
	l.width = BUBBLE_WIDTH
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.modulate = color
	l.outline_size = 18
	l.outline_modulate = Color(0, 0, 0, 1)
	l.position = pos
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 10
	l.outline_render_priority = 9
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM  # kasvaa ylöspäin, alareuna pysyy hahmon yläpuolella
	l.offset = Vector2(0, 0)
	if guard and range > 0.0:
		l.visibility_range_end = range
	parent.add_child(l)
	return l


## Ihminen, jalat y=0:ssa ja kasvot -Z-suuntaan. Solmut LegL/LegR/Upper/ArmL/ArmR animointia varten.
static func person(parent: Node3D, shirt: Color, pants: Color, skin: Color, hair: Color, hunch := 0.0) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	var shoe := Color(0.12, 0.1, 0.1)
	for side in [["LegL", -0.11], ["LegR", 0.11]]:
		var leg := Node3D.new()
		leg.name = side[0]
		leg.position = Vector3(side[1], 0.86, 0)
		root.add_child(leg)
		mesh(leg, capsule(0.095, 0.86), Vector3(0, -0.42, 0), pants)
		mesh(leg, boxm(Vector3(0.14, 0.09, 0.27)), Vector3(0, -0.82, -0.05), shoe)
	var upper := Node3D.new()
	upper.name = "Upper"
	upper.position.y = 0.84
	upper.rotation.x = -hunch
	root.add_child(upper)
	var torso := mesh(upper, capsule(0.23, 0.72), Vector3(0, 0.3, 0), shirt)
	torso.scale = Vector3(1.0, 1.0, 0.65)
	for side in [["ArmL", -0.3], ["ArmR", 0.3]]:
		var arm := Node3D.new()
		arm.name = side[0]
		arm.position = Vector3(side[1], 0.56, 0)
		upper.add_child(arm)
		mesh(arm, capsule(0.065, 0.58), Vector3(0, -0.26, 0), shirt)
		mesh(arm, sphere(0.065, 8), Vector3(0, -0.57, 0), skin)
	mesh(upper, cyl(0.06, 0.07, 0.12, 8), Vector3(0, 0.7, 0), skin)
	mesh(upper, sphere(0.155), Vector3(0, 0.86, 0), skin)
	for x in [-0.055, 0.055]:
		mesh(upper, sphere(0.022, 6), Vector3(x, 0.89, -0.14), Color(0.05, 0.05, 0.08))
	mesh(upper, sphere(0.03, 6), Vector3(0, 0.85, -0.155), skin.darkened(0.08))
	var h := mesh(upper, sphere(0.163), Vector3(0, 0.92, 0.025), hair)
	h.scale = Vector3(1.0, 0.75, 1.0)
	return root



## Liikenteen ja pysäköity henkilöauto -Z-suuntaan: malli arvotaan (vehicles.gd MALLIT: Saab 900, Lada 2105, Volvo, Hyundai Pony;
## ladataan ajon aikana, ettei preload kierrä), ellei sitä anneta.
static func car(parent: Node3D, color: Color, malli := "") -> void:
	var V = load("res://scripts/vehicles.gd")
	V.henkiloauto(parent, malli if malli != "" else V.MALLIT.pick_random(), color)


## Pysäköity auto törmäyksellä.
static func parked_car(parent: Node3D, pos: Vector3, rot_y: float, color: Color, malli := "") -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees.y = rot_y
	parent.add_child(body)
	body.add_child(box_shape(Vector3(1.8, 1.4, 4.2), Vector3(0, 0.8, 0)))
	car(body, color, malli)


## Kyltin levy: maalattu pelti, reunaviiva, ruuvit ja teksti molemmin puolin (kyltit.gd, docs/kyltit.md). Paikallinen X = levyn leveys,
## levy katsoo ±Z. height = rivin korkeus, font = fonttikoko (1 px = 5 mm), typeface = kyltit.gd:n fontti tai vanha järjestelmäfontin nimi,
## opts = muut valinnat (kyltit.gd levy: laji, kuluma, otsikko ...).
static func sign_plate(parent: Node3D, text: String, bg: Color, fg: Color, height := 0.3, font := 44,
		border := Color.WHITE, typeface := "", opts := {}) -> Node3D:
	var o := {"rivi": height, "font": font, "reuna": border, "fontti": typeface}
	o.merge(opts, true)
	return load("res://scripts/kyltit.gd").levy(parent, text, bg, fg, o)


## Kadunnimikilpi suomalaiseen tapaan: valkoinen alumiinilevy, musta Helvetica-teksti, kiinnitetty
## viittakiinnikkeillä tolpan sivuun niin, että kilpi sojottaa kadun suuntaan.
static func street_sign(parent: Node3D, pos: Vector3, text: String, yaw: float) -> Node3D:
	var pole := sign_pole(parent, pos, 2.7)
	var arm := Node3D.new()
	arm.position.y = 2.4
	arm.rotation.y = yaw
	pole.add_child(arm)
	var plate := sign_plate(arm, text, Color(0.97, 0.97, 0.95), Color(0.04, 0.04, 0.04), 0.2, 40,
		Color(0.8, 0.8, 0.8), "Helvetica Neue")
	var w: float = plate.get_meta("width")
	plate.position.x = w / 2.0 + 0.05
	for y in [-0.06, 0.06]:
		mesh(arm, boxm(Vector3(0.1, 0.03, 0.05)), Vector3(0.05, y, 0), Color(0.55, 0.56, 0.58))
	return pole


## Laavun opastesymboli: kalteva katto, takatolppa ja pohjaviiva (valkoinen ruskealla).
static func laavu_icon(parent: Node3D, pos: Vector3, size: float, col: Color) -> void:
	var icon := Node3D.new()
	icon.position = pos
	parent.add_child(icon)
	var roof := mesh(icon, boxm(Vector3(size, size * 0.12, 0.012)), Vector3(0, size * 0.1, 0), col)
	roof.rotation.z = -0.5
	mesh(icon, boxm(Vector3(size * 0.1, size * 0.62, 0.012)), Vector3(-size * 0.4, -size * 0.06, 0), col)
	mesh(icon, boxm(Vector3(size * 1.05, size * 0.09, 0.012)), Vector3(0, -size * 0.36, 0), col)
	mesh(icon, sphere(size * 0.09, 8), Vector3(size * 0.28, -size * 0.25, 0.005), Color(1.0, 0.55, 0.15))


## Ruskea puinen reittiviitta: nuolenkärkinen lauta tolpassa, symboli, teksti molemmin puolin.
static func trail_sign(parent: Node3D, pos: Vector3, text: String, yaw: float) -> Node3D:
	var brown := Color(0.36, 0.2, 0.1)
	var cream := Color(0.98, 0.95, 0.86)
	var post := Node3D.new()
	post.position = pos
	parent.add_child(post)
	mesh(post, boxm(Vector3(0.1, 1.9, 0.1)), Vector3(0, 0.95, 0), Color(0.42, 0.27, 0.15))
	mesh(post, PrismMesh.new(), Vector3(0, 1.93, 0), Color(0.3, 0.18, 0.1)).scale = Vector3(0.12, 0.08, 0.12)
	var arm := Node3D.new()
	arm.position.y = 1.55
	arm.rotation.y = yaw
	post.add_child(arm)
	var lauta: Node3D = load("res://scripts/kyltit.gd").viitta(arm, text, brown, cream, 0.26)
	lauta.position.x = 0.04
	for z: float in [0.02, -0.02]:
		laavu_icon(arm, Vector3(0.2, 0, z * 1.1), 0.19, cream)
	return post


## Harmaa kylttitolppa, palauttaa tolpan (kiinnitä levyt tähän).
static func sign_pole(parent: Node3D, pos: Vector3, height := 2.6) -> Node3D:
	var pole := Node3D.new()
	pole.position = pos
	parent.add_child(pole)
	mesh(pole, cyl(0.03, 0.03, height, 10), Vector3(0, height / 2.0, 0), Color(0.62, 0.63, 0.65))
	mesh(pole, cyl(0.04, 0.04, 0.05, 8), Vector3(0, height, 0), Color(0.5, 0.5, 0.52))
	return pole


## Valkoinen nuoli levyn viereen (osoittaa +X).
static func sign_arrow(plate: Node3D, x: float, fg: Color) -> void:
	for z in [0.02, -0.02]:
		mesh(plate, boxm(Vector3(0.12, 0.05, 0.01)), Vector3(x - 0.04, 0, z), fg)
		var head := PrismMesh.new()
		head.size = Vector3(0.12, 0.08, 0.01)
		mesh(plate, head, Vector3(x + 0.06, 0, z), fg, Vector3(0, 0, -90))


## Litteä näkökenttäviuhka lattiatasossa, kärki origossa ja aukeaa -Z-suuntaan.
static func vision_fan(radius: float, half_angle: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 16
	for i in steps:
		var a0 := -half_angle + 2.0 * half_angle * i / steps
		var a1 := -half_angle + 2.0 * half_angle * (i + 1) / steps
		st.add_vertex(Vector3.ZERO)
		st.add_vertex(Vector3(sin(a0), 0, -cos(a0)) * radius)
		st.add_vertex(Vector3(sin(a1), 0, -cos(a1)) * radius)
	return st.commit()


## Kotiviinin puusaavi (autotalli ja Paapeli): puinen jalusta, saavi vanteineen ja laudoituksineen, törmäys,
## viini ja käymisen ajan liina vesilukkoineen saavin sisällä (puureuna näkyy ylhäältä). Palauttaa [viini, liina].
static func wine_vat(parent: Node3D, c: Vector3) -> Array:
	var wood := Color(0.52, 0.34, 0.18)
	box(parent, Vector3(0.8, 0.12, 0.8), c + Vector3(0, 0.06, 0), Color(0.35, 0.25, 0.15))  # jalusta
	mesh(parent, cyl(0.36, 0.31, 0.65, 18), c + Vector3(0, 0.45, 0), wood)
	for y in [0.22, 0.68]:
		mesh(parent, cyl(0.355 if y > 0.5 else 0.325, 0.355 if y > 0.5 else 0.325, 0.04, 18), c + Vector3(0, y, 0), Color(0.3, 0.3, 0.32))
	for k in 10:  # laudoitus
		var a := k * TAU / 10.0
		mesh(parent, boxm(Vector3(0.012, 0.64, 0.02)), c + Vector3(cos(a) * 0.335, 0.45, sin(a) * 0.335), wood.darkened(0.25),
			Vector3(0, -rad_to_deg(a), 0))
	var body := StaticBody3D.new()
	body.position = c + Vector3(0, 0.4, 0)
	body.add_child(box_shape(Vector3(0.75, 0.8, 0.75)))
	parent.add_child(body)
	var liquid := mesh(parent, cyl(0.33, 0.33, 0.02, 18), c + Vector3(0, 0.74, 0), Color(0.35, 0.12, 0.25))
	var cover := Node3D.new()
	cover.position = c + Vector3(0, 0.76, 0)
	parent.add_child(cover)
	mesh(cover, cyl(0.3, 0.3, 0.015, 18), Vector3.ZERO, Color(0.9, 0.88, 0.82))  # liina saavin sisällä
	mesh(cover, cyl(0.03, 0.03, 0.18, 8), Vector3(0, 0.1, 0), Color(0.85, 0.9, 0.92, 0.8))  # vesilukko
	mesh(cover, sphere(0.045, 8), Vector3(0, 0.2, 0), Color(0.8, 0.9, 0.95))
	guide(parent, "Viinisaavi", c + Vector3(0, 1.3, 0), 22, Color(1, 1, 1), true)
	return [liquid, cover]


## Yaw, jolla -Z osoittaa suuntaan dir (XZ-tasossa).
static func yaw_to(dir: Vector3) -> float:
	return atan2(-dir.x, -dir.z)


## Onko näköyhteys kahden pisteen välillä (poissulkien annetut kappaleet).
static func line_of_sight(from_node: Node3D, from: Vector3, to: Vector3, exclude: Array[RID]) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = exclude
	return from_node.get_world_3d().direct_space_state.intersect_ray(q).is_empty()



## Solmun alla olevat staattiset koristeosat (B.mesh-laatikot, -sylinterit ja -pallot tavallisella värimateriaalilla)
## yhdistetään lohkoittain (cell m) erämesheiksi verteksivärein (talo_mat: B.pinta-värit saavat pintansa). Ulkopuolelle jäävät osat, joihin jokin skripti
## viittaa (esim. avattavat ovet, piilotettavat porukat), skriptilliset solmut lapsineen (hahmot, minipelit),
## liikkuvat kappaleet, piilotetut, näkyvyysetäisyyksin rajatut ja muut kuin perusmateriaalit (läpinäkyvyys, hehku,
## metallinen, tekstuuri). Palauttaa [yhdistettyjä, eriä].
static func merge_static(root: Node3D, cell: float) -> Array:
	var refs := {}
	for n in root.get_tree().root.find_children("*", "Node", true, false) + [root]:
		if n.get_script() == null:
			continue
		for prop in n.get_property_list():
			if not (prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE):
				continue
			_collect_refs(n.get(prop.name), refs, 2)
	var plain := {}  # materiaali -> kelpaako
	var batches := {}
	var merged: Array[MeshInstance3D] = []
	var inv := root.global_transform.affine_inverse()
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if refs.has(mi) or mi.get_child_count() > 0 or not mi.visible or mi.mesh == null:
			continue
		var ikkuna: bool = mi.mesh is ArrayMesh and mi.mesh.has_meta("ikkuna")  # ikkunat.gd laita: omat verteksivärit
		if not (mi.mesh is PrimitiveMesh or ikkuna):
			continue
		if mi.visibility_range_begin > 0.0 or mi.visibility_range_end > 0.0 or mi.mesh.surface_get_material(0) != null:
			continue
		var pm := mi.material_override
		var m := pm as StandardMaterial3D
		if m == null and not ikkuna and (pm == null or not pm.has_meta("pinta")):
			continue
		if m != null and not plain.has(m):
			plain[m] = m.get_class() == "StandardMaterial3D" and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED \
				and not m.emission_enabled and m.metallic == 0.0 and is_equal_approx(m.roughness, 0.85) and m.albedo_texture == null \
				and m.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL and not m.vertex_color_use_as_albedo \
				and m.albedo_color.a >= 1.0 and m.cull_mode == BaseMaterial3D.CULL_BACK
		if m != null and not plain[m]:
			continue
		var ok := true
		var a: Node = mi.get_parent()
		while a != root:
			if a == null or refs.has(a) or a.get_script() != null or (a is PhysicsBody3D and not (a is StaticBody3D)) \
					or (a is Node3D and not (a as Node3D).visible):
				ok = false
				break
			a = a.get_parent()
		if not ok:
			continue
		var xf := inv * mi.global_transform
		var key := Vector3i(floori(xf.origin.x / cell), floori(xf.origin.z / cell), mi.cast_shadow)
		if not batches.has(key):
			batches[key] = Batch.new()
		if ikkuna:
			(batches[key] as Batch).add_verkko(mi.mesh, xf)
			merged.append(mi)
			continue
		(batches[key] as Batch).add(mi.mesh, xf, m.albedo_color if m != null else pm.get_meta("pinta") as Color)
		merged.append(mi)
	for key in batches:
		var out := MeshInstance3D.new()
		out.mesh = (batches[key] as Batch).commit()
		out.material_override = talo_mat()
		out.cast_shadow = key.z
		out.set_meta("draped", true)
		out.set_meta("yhdistetty", true)  # huonekaluja ja seiniä, ei maaston laatta: läpimenotarkistus lukee tämän (asento.gd)
		root.add_child(out)
	for mi in merged:
		mi.queue_free()
	return [merged.size(), batches.size()]


static func _collect_refs(v: Variant, refs: Dictionary, depth: int) -> void:
	if typeof(v) == TYPE_OBJECT and not is_instance_valid(v):
		return  # muuttujassa vanha viittaus jo vapautettuun olioon
	if v is Node:
		refs[v] = true
	elif depth > 0 and v is Array:
		for e in v:
			if typeof(e) == TYPE_OBJECT or e is Array or e is Dictionary:
				_collect_refs(e, refs, depth - 1)
	elif depth > 0 and v is Dictionary:
		for k in v:
			var e: Variant = v[k]
			if typeof(e) == TYPE_OBJECT or e is Array or e is Dictionary:
				_collect_refs(e, refs, depth - 1)

## Kerää monta primitiiviä yhdeksi verteksivärilliseksi meshiksi (vähemmän piirtokutsuja).
## Lisäykset kirjataan ja kootaan vasta commitissa; jokainen erä kootaan (kylän world.gd:n levyvälimuisti on poistettu).
class Batch:
	## Testi (tools/testit/maan_alla.gd): koottuun meshiin meta "osat" = osien rajat meshin kehyksessä, jotta yhdistetyt
	## pienet esineet (pyörät, penkit) voi tarkistaa erikseen. Pelissä pois (muisti).
	static var osat := false
	const Terrain := preload("res://scripts/terrain.gd")

	var lift := false  # true: jokainen piste nostetaan maaston korkeudelle (maailman rakennukset, aidat)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var _ops: Array = []

	func add(m: PrimitiveMesh, xf: Transform3D, color: Color) -> void:
		_ops.append([m, xf, color])

	## Valmis verkko omine verteksiväreineen (ikkunat.gd).
	func add_verkko(m: ArrayMesh, xf: Transform3D) -> void:
		_ops.append([m, xf, Color.TRANSPARENT])

	func _add_now(m: Mesh, xf: Transform3D, color: Color) -> void:
		var arr: Array = Verkot.taulukot(m)
		color = Verkot.vari(color)
		var omat: PackedColorArray = arr[Mesh.ARRAY_COLOR] if m is ArrayMesh else PackedColorArray()
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var ind: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var base := verts.size()
		var nb := xf.basis.inverse().transposed()
		for i in v.size():
			var p: Vector3 = xf * v[i]
			if lift:
				p.y += Terrain.h(p.x, p.z)
			verts.append(p)
			norms.append((nb * n[i]).normalized())
			cols.append(omat[i] if not omat.is_empty() else color)
			uvs.append(uv[i] if i < uv.size() else Vector2.ZERO)
		for i in ind:
			idx.append(base + i)

	func is_empty() -> bool:
		return _ops.is_empty()

	func _osat(am: ArrayMesh) -> ArrayMesh:
		if osat and am != null:
			var out: Array[AABB] = []
			for op in _ops:
				var b: AABB = (op[1] as Transform3D) * (op[0] as Mesh).get_aabb()
				if lift:
					b.position.y += Terrain.h(b.get_center().x, b.get_center().z)
				out.append(b)
			am.set_meta("osat", out)
		return am

	func commit() -> ArrayMesh:
		for op in _ops:
			_add_now(op[0], op[1], op[2])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = norms
		arr[Mesh.ARRAY_COLOR] = cols
		arr[Mesh.ARRAY_TEX_UV] = uvs
		arr[Mesh.ARRAY_INDEX] = idx
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		verts = PackedVector3Array()  # koottu: välitiedot pois muistista
		norms = PackedVector3Array()
		cols = PackedColorArray()
		uvs = PackedVector2Array()
		idx = PackedInt32Array()
		return _osat(am)
