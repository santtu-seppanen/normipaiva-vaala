extends RefCounted
## Mökin tiskipöytä lähikuvaan (tiski_game.gd): rosterinen allas valutustasoineen, tulppa ketjuineen, yksiotehana, työtaso, laatoitettu
## välitila, kuivauskaappi, järvelle avautuva ikkuna, astiat ja tiskiharja. Pelkkä ulkoasu: mitat ja paikat tulevat pelistä.
## Koordinaatit kuten pelissä: origo altaan keskellä työtason pinnalla, +Z pelaajaan päin, seinä z = SEINA.
##
## Esikuvat: pelin oma mökin keittiö (mokki_interior.gd: samat kaapit, puuvetimet, valkoiset 10 cm laatat, valkoinen paneeli, puutaso,
## punainen ikkunan karmi ja puna-valkoruutuinen kappa) ja naisen kodin keittiö (naisen_koti.gd). Altaan rakenne on suomalaisen
## rosterisen upotettavan tiskipöydän: allas, oikealla uritettu valutustaso, kohoreuna ja hana takareunalla. Mökin keittiössä ikkuna on
## 1,7 m altaasta oikealle, tässä se on tuotu lähemmäs, jotta se näkyy pelin kameraan.

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Varusteet := preload("res://scripts/porukan_varusteet.gd")
const Juomalasit := preload("res://scripts/juomalasit.gd")

const SEINA := -0.372  # laattojen pinta
const VAS := -1.02  # vasen seinä (mökin keittiön nurkka)
const OIK := 2.3  # oikea seinä
const KATTO := 1.48  # huonekorkeus 2,40 m, työtaso 0,92 m
const LAATAT_Y := 0.5  # laatoituksen yläreuna = kaapiston alareuna
const TASO_T := 0.041
const KAAPPI := Color(0.94, 0.93, 0.89)  # samat kuin mokki_interior.gd
const RUNKO := Color(0.78, 0.77, 0.73)
const VETIN := Color(0.5, 0.33, 0.18)
const KARMI := Color(0.55, 0.12, 0.14)
# Rosterisen tiskipöydän ulkoreunat: allas vasemmassa päässä, valutustaso oikealla.
const TP := Rect2(-0.305, -0.300, 1.305, 0.540)
const IKKUNA := Rect2(0.70, 0.30, 0.80, 0.78)  # aukko seinässä (x, y, leveys, korkeus)

static var _astiat := {}
static var _aineet := {}


# --- Aineet ja apurit -----------------------------------------------------------------------------------------------

static func teras() -> StandardMaterial3D:
	if not _aineet.has("teras"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.74, 0.755, 0.77)
		m.metallic = 0.88
		m.roughness = 0.30
		# Harjattu pinta: karheus vaihtelee pitkinä juovina altaan suuntaan.
		var k := FastNoiseLite.new()
		k.frequency = 0.03
		k.seed = 4
		var im := k.get_seamless_image(64, 256)
		im.resize(256, 256, Image.INTERPOLATE_BILINEAR)
		im.adjust_bcs(1.25, 0.6, 1.0)
		im.generate_mipmaps()
		m.roughness_texture = ImageTexture.create_from_image(im)
		m.roughness = 0.44
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(1.5, 14.0, 14.0)
		_aineet["teras"] = m
	return _aineet["teras"]


static func kromi() -> StandardMaterial3D:
	return Varusteet.kiilto(Color(0.86, 0.87, 0.89), 0.95, 0.10)


static func _shader(nimi: String) -> ShaderMaterial:
	if not _aineet.has(nimi):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % nimi)
		_aineet[nimi] = m
	return _aineet[nimi]


## Kaikki solmun kappaleet pelin omalle näkyvyyskerrokselle.
static func kerros(n: Node, k: int) -> void:
	for v: VisualInstance3D in n.find_children("*", "VisualInstance3D", true, false):
		v.layers = k
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers = k


## Pyöristetty suorakaide vaakatasossa (x, z) korkeudella y.
static func _kehys(hx: float, hz: float, r: float, y: float, c := Vector2.ZERO, n := 7) -> PackedVector3Array:
	var q := PackedVector3Array()
	for k in 4:
		var sx := 1.0 if k == 0 or k == 3 else -1.0
		var sz := 1.0 if k < 2 else -1.0
		for i in n + 1:
			var a := PI / 2.0 * (k + float(i) / n)
			q.append(Vector3(c.x + sx * (hx - r) + cos(a) * r, y, c.y + sz * (hz - r) + sin(a) * r))
	return q


## Pyöristetty laatikko: levy z:n suunnassa (paksuus koko.z), kulmasäde r ja reunan pyöristys e.
static func _laatta(m: Muoto, koko: Vector3, kesk: Vector3, r: float, e: float, mat: Material) -> void:
	var renkaat := []
	for q: Array in [[-1.0, 0.0], [-1.0, 0.5], [-1.0, 1.0], [1.0, 1.0], [1.0, 0.5], [1.0, 0.0]]:
		var a: float = float(q[1]) * PI / 2.0
		var sis := e * (1.0 - sin(a))
		var z: float = float(q[0]) * (koko.z / 2.0 - e * (1.0 - cos(a)))
		var v := _kehys(koko.x / 2.0 - sis, koko.y / 2.0 - sis, maxf(r - sis, 0.0005), 0.0, Vector2.ZERO, 4)
		var o := PackedVector3Array()
		for p in v:
			o.append(kesk + Vector3(p.x, p.z, z))
		renkaat.append(o)
	m.loft(renkaat, mat, true, 50.0)


## Vaakapinta korkeusfunktiosta f(x, z).
static func _kentta(m: Muoto, mat: Material, a: Vector2, b: Vector2, nx: int, nz: int, f: Callable) -> void:
	var o := m._pinta(mat)
	var p := []
	var n := []
	for j in nz + 1:
		for i in nx + 1:
			var x := lerpf(a.x, b.x, float(i) / nx)
			var z := lerpf(a.y, b.y, float(j) / nz)
			var h := 0.0008
			p.append(Vector3(x, f.call(x, z), z))
			n.append(Vector3((f.call(x - h, z) as float) - (f.call(x + h, z) as float), 2.0 * h, (f.call(x, z - h) as float) - (f.call(x, z + h) as float)).normalized())
	for j in nz:
		for i in nx:
			var q := [j * (nx + 1) + i, j * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i]
			Muoto._kolmio(o, p[q[0]], p[q[1]], p[q[2]], n[q[0]], n[q[1]], n[q[2]])
			Muoto._kolmio(o, p[q[0]], p[q[2]], p[q[3]], n[q[0]], n[q[2]], n[q[3]])


## Seinä xy-tasossa (etu +Z) suorakaideaukolla.
static func _seina(alue: Rect2, aukko := Rect2()) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK)
	var palat := [alue]
	if aukko.size.x > 0.0:
		palat = [Rect2(alue.position, Vector2(aukko.position.x - alue.position.x, alue.size.y)), Rect2(aukko.end.x, alue.position.y, alue.end.x - aukko.end.x, alue.size.y),
			Rect2(aukko.position.x, alue.position.y, aukko.size.x, aukko.position.y - alue.position.y), Rect2(aukko.position.x, aukko.end.y, aukko.size.x, alue.end.y - aukko.end.y)]
	for r: Rect2 in palat:
		var a := r.position
		var b := r.end
		for v: Vector2 in [a, Vector2(a.x, b.y), b, a, b, Vector2(b.x, a.y)]:
			st.set_uv((v - a) / r.size)
			st.add_vertex(Vector3(v.x, v.y, 0))
	return st.commit()


static func _solmu(p: Node3D, m: Mesh, mat: Material, paikka := Vector3.ZERO, kierto := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = paikka
	mi.rotation_degrees = kierto
	p.add_child(mi)
	return mi


# --- Keittiö --------------------------------------------------------------------------------------------------------

## Koko näkymä solmuun p. allas = sisämitat, vesi_y = veden pinta, taso_c = puutason väri.
static func rakenna(p: Node3D, allas: Vector3, vesi_y: float, taso_c: Color) -> void:
	_taso(p, taso_c)
	_seinat(p)
	_allas(p, allas)
	_vesi(p, allas, vesi_y)
	_hana(p)
	_ikkuna(p)
	_ylakaappi(p)
	_tavarat(p)


## Huoneen heijastus: vaalea katto, ikkuna oikealla ja lämmin puu alhaalla. Tausta ja ympäristövalo säilyvät pelin omina.
static func heijastus(env: Environment) -> void:
	if not _aineet.has("taivas"):
		var im := Image.create(128, 64, false, Image.FORMAT_RGB8)
		for y in 64:
			var v := (y + 0.5) / 64.0
			var c := Color(0.92, 0.89, 0.82).lerp(Color(0.70, 0.67, 0.60), smoothstep(0.15, 0.48, v)).lerp(Color(0.47, 0.43, 0.39), smoothstep(0.50, 0.62, v))
			for x in 128:
				var u := (x + 0.5) / 128.0
				var cc := c.darkened(0.18 + 0.18 * sin(u * TAU * 3.0) * smoothstep(0.2, 0.5, v))
				if absf(u - 0.70) < 0.06 and absf(v - 0.40) < 0.11 and absf(u - 0.70) > 0.004:
					cc = Color(1.0, 1.0, 1.0)
				if Vector2((u - 0.30) * 2.0, v - 0.16).length() < 0.06:  # kattolamppu
					cc = Color(1.0, 0.98, 0.9)
				im.set_pixel(x, y, cc)
		var pm := PanoramaSkyMaterial.new()
		pm.panorama = ImageTexture.create_from_image(im)
		var sky := Sky.new()
		sky.sky_material = pm
		sky.radiance_size = Sky.RADIANCE_SIZE_128
		_aineet["taivas"] = sky
	env.sky = _aineet["taivas"]
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY


static func _taso(p: Node3D, c: Color) -> void:
	var m := Muoto.new()
	var puu := K.puu(c, 0, 0.42)
	var t := TASO_T
	var a := TP.position + Vector2(0.012, 0.012)
	var b := TP.end - Vector2(0.012, 0.012)
	var taka := [Vector2(SEINA, 0.0), Vector2(a.y, 0.0), Vector2(a.y, -t), Vector2(SEINA, -t)]
	var etu := [Vector2(b.y, -t), Vector2(b.y, 0.0), Vector2(0.380, 0.0), Vector2(0.392, -0.003), Vector2(0.399, -0.011), Vector2(0.401, -0.020), Vector2(0.399, -0.030), Vector2(0.392, -0.038), Vector2(0.380, -t)]
	var koko := [Vector2(SEINA, -t), Vector2(SEINA, 0.0)] + etu.slice(2)
	for q: Array in [[VAS, a.x, koko], [b.x, OIK, koko], [a.x, b.x, taka], [a.x, b.x, etu]]:
		var r := []
		for x: float in [q[0], q[1]]:
			var o := PackedVector3Array()
			for v: Vector2 in q[2]:
				o.append(Vector3(x, v.y, v.x))
			r.append(o)
		m.loft(r, puu, true, 30.0)
	# Tiivistelista seinän rajassa.
	m.putki([Vector3(VAS, 0.004, SEINA + 0.004), Vector3(OIK, 0.004, SEINA + 0.004)], 0.0055, K.emali(Color(0.90, 0.89, 0.85)), 8, 1)
	# Alakaapit: runko, sokkeli, neljä ovea ja puuvetimet.
	var em := K.emali(KAAPPI)
	for q: Vector3 in [Vector3(VAS, -0.29, -0.045), Vector3(-0.29, 0.29, -0.24), Vector3(0.29, OIK, -0.045)]:  # altaan kohdalla runko jää maljan alle
		S.laatikko(p, Vector3(q.y - q.x, q.z + 0.73, 0.70), Vector3((q.x + q.y) / 2.0, (q.z - 0.73) / 2.0, -0.02), K.emali(RUNKO))
	S.laatikko(p, Vector3(OIK - VAS, 0.10, 0.62), Vector3((VAS + OIK) / 2.0, -0.87, -0.05), K.emali(Color(0.25, 0.22, 0.20)))
	var w := (OIK - VAS) / 6.0
	for i in 6:
		var x := VAS + (i + 0.5) * w
		_laatta(m, Vector3(w - 0.006, 0.66, 0.018), Vector3(x, -0.042 - 0.35, 0.340), 0.004, 0.003, em)
		_vedin(m, Vector3(x + (w / 2.0 - 0.05) * (1.0 if i % 2 == 0 else -1.0), -0.16, 0.349), true)
	m.solmu(p, "Tyotaso")


## Mökin puinen vedin: pyöreäpäinen tanko kahden nastan varassa, etu +Z.
static func _vedin(m: Muoto, o: Vector3, pysty: bool, l := 0.13) -> void:
	var s := Vector3.UP if pysty else Vector3.RIGHT
	var puu := K.puu(VETIN, 1 if pysty else 0, 0.45)
	for e: float in [-1.0, 1.0]:
		m.tanko(o + s * e * l * 0.32, o + s * e * l * 0.32 + Vector3(0, 0, 0.020), 0.0055, puu, -1.0, 10)
	var r := []
	for q: Array in [[-0.5, 0.35], [-0.47, 0.8], [-0.40, 1.0], [0.40, 1.0], [0.47, 0.8], [0.5, 0.35]]:
		r.append(Muoto.soikio(o + s * float(q[0]) * l + Vector3(0, 0, 0.024), s.cross(Vector3.BACK) * 0.0095 * float(q[1]), Vector3(0, 0, 0.0075 * float(q[1])), 14, 2.4))
	m.loft(r, puu, true, 60.0)


static func _seinat(p: Node3D) -> void:
	var se := _shader("tiskiseina")
	_solmu(p, _seina(Rect2(VAS, -0.05, OIK - VAS, KATTO + 0.05), IKKUNA), se, Vector3(0, 0, SEINA))
	_solmu(p, _seina(Rect2(-1.5, -1.0, 1.5, KATTO + 1.0)), se, Vector3(VAS, 0, SEINA), Vector3(0, 90, 0))
	_solmu(p, _seina(Rect2(0.0, -1.0, 1.5, KATTO + 1.0)), se, Vector3(OIK, 0, SEINA), Vector3(0, -90, 0))
	var ylos := se.duplicate() as ShaderMaterial
	ylos.set_shader_parameter("raja", -9.0)
	_solmu(p, _seina(Rect2(VAS, -0.68, OIK - VAS, 1.8)), ylos, Vector3(0, KATTO, 0.3), Vector3(90, 0, 0))
	var m := Muoto.new()
	var li := K.emali(Color(0.92, 0.91, 0.86))
	# Kattolista, laattojen yläreunan lista (kaapiston oikealla puolella) ja nurkkalista.
	for q: Array in [[Vector3(VAS, KATTO - 0.018, SEINA + 0.008), Vector3(OIK, KATTO - 0.018, SEINA + 0.008), 0.016], [Vector3(VAS, LAATAT_Y + 0.006, SEINA + 0.003), Vector3(IKKUNA.position.x - 0.07, LAATAT_Y + 0.006, SEINA + 0.003), 0.008],
			[Vector3(IKKUNA.end.x + 0.07, LAATAT_Y + 0.006, SEINA + 0.003), Vector3(OIK, LAATAT_Y + 0.006, SEINA + 0.003), 0.008], [Vector3(VAS + 0.006, LAATAT_Y, SEINA + 0.006), Vector3(VAS + 0.006, KATTO, SEINA + 0.006), 0.012]]:
		m.tanko(q[0], q[1], q[2], li, -1.0, 8)
	m.solmu(p, "Listat")


## Rosterinen tiskipöytä yhtenä kappaleena: kohoreuna, uritettu valutustaso ja altaan malja pyöristetyin kulmin, pohja viettää tulppaan.
static func _allas(p: Node3D, a: Vector3) -> void:
	var m := Muoto.new()
	var te := teras()
	var hx := a.x / 2.0
	var hz := a.z / 2.0
	const R := 0.055
	var taso := func(x: float, z: float) -> float:
		var d := minf(minf(x - TP.position.x, TP.end.x - x), minf(z - TP.position.y, TP.end.y - z))
		var y := -0.0035 + 0.0075 * (1.0 - smoothstep(0.006, 0.020, d)) - 0.0035 * (1.0 - smoothstep(0.0, 0.005, d))
		# Valutusurat: harjat altaaseen päin, päistään häivytetty. Astiat lepäävät harjoilla (y = 0).
		var ura := pow(0.5 + 0.5 * cos((z - 0.02) * TAU / 0.042), 2.0)
		return y + 0.0035 * ura * smoothstep(0.33, 0.37, x) * (1.0 - smoothstep(0.90, 0.94, x)) * smoothstep(-0.215, -0.19, z) * (1.0 - smoothstep(0.17, 0.195, z))
	var ux := hx + 0.016
	var uz := hz + 0.016
	_kentta(m, te, TP.position, Vector2(-ux, TP.end.y), 8, 60, taso)
	_kentta(m, te, Vector2(ux, TP.position.y), TP.end, 74, 84, taso)
	_kentta(m, te, Vector2(-ux, TP.position.y), Vector2(ux, -uz), 40, 16, taso)
	_kentta(m, te, Vector2(-ux, uz), Vector2(ux, TP.end.y), 40, 8, taso)
	# Aluslevy: kenttien eri jaotuksesta jää pikselin rakoja, joista näkyy teräs eikä tausta.
	for q: Rect2 in [Rect2(TP.position, Vector2(-ux - 0.004 - TP.position.x, TP.size.y)), Rect2(ux + 0.004, TP.position.y, TP.end.x - ux - 0.004, TP.size.y),
			Rect2(-ux - 0.004, TP.position.y, 2.0 * ux + 0.008, -uz - 0.004 - TP.position.y), Rect2(-ux - 0.004, uz + 0.004, 2.0 * ux + 0.008, TP.end.y - uz - 0.004)]:
		S.laatikko(p, Vector3(q.size.x, 0.003, q.size.y), Vector3(q.get_center().x, -0.0125, q.get_center().y), te)
	# Suorakaiteesta pyöristettyyn suuhun, siitä malja alas. Ulkokuori ensin, jotta pinnan ulkopuoli osuu maljan sisään.
	var suora := _kehys(ux, uz, 0.0004, -0.0035)
	var r := [_kehys(ux + 0.002, uz + 0.002, 0.002, -a.y - 0.03), _kehys(ux + 0.002, uz + 0.002, 0.002, -0.010), suora, _kehys(hx + 0.007, hz + 0.007, R + 0.007, -0.0035), _kehys(hx + 0.003, hz + 0.003, R + 0.003, -0.0050),
		_kehys(hx, hz, R, -0.0100), _kehys(hx - 0.0035, hz - 0.0035, R, -a.y + 0.045), _kehys(hx - 0.007, hz - 0.007, R, -a.y + 0.022), _kehys(hx - 0.018, hz - 0.018, R - 0.008, -a.y + 0.008), _kehys(hx - 0.036, hz - 0.036, R - 0.015, -a.y + 0.002)]
	var tulppa := Vector2(0.15, -0.10)
	for f: float in [0.35, 0.7, 1.0]:
		var v := _kehys(hx - 0.036, hz - 0.036, R - 0.015, 0.0)
		var y := _kehys(0.036, 0.036, 0.0359, 0.0, tulppa)
		var q := PackedVector3Array()
		for i in v.size():
			var w := v[i].lerp(y[i], f)
			q.append(Vector3(w.x, -a.y + 0.002 - 0.006 * f, w.z))
		r.append(q)
	m.hila(r, te, false, 50.0)
	# Pohjaventtiili, kuminen tulppa ja helmiketju takareunan lenkkiin.
	var kr := kromi()
	var tp := Vector3(tulppa.x, -a.y - 0.005, tulppa.y)
	m.sorvi(tp, Vector3.UP, [Vector2(0.037, 0.0), Vector2(0.036, 0.0025), Vector2(0.026, 0.0015), Vector2(0.0, -0.002)], kr, 32)
	var kumi := K.pahvi(Color(0.07, 0.07, 0.075))
	m.sorvi(tp, Vector3.UP, [Vector2(0.024, 0.0), Vector2(0.026, 0.006), Vector2(0.026, 0.011), Vector2(0.022, 0.013), Vector2(0.006, 0.013), Vector2(0.0, 0.013)], kumi, 28)
	m.putki([tp + Vector3(-0.006, 0.012, 0), tp + Vector3(-0.005, 0.021, 0), tp + Vector3(0.005, 0.021, 0), tp + Vector3(0.006, 0.012, 0)], 0.0012, kr, 6, 4)
	var ketju := Muoto.kaari([Vector3(0.105, 0.0035, -hz - 0.022), Vector3(0.108, 0.0015, -hz - 0.004), Vector3(0.110, -0.014, -hz + 0.0035), Vector3(0.114, -0.09, -hz + 0.007), Vector3(0.124, -0.158, -hz + 0.026), Vector3(0.140, -0.164, -0.125), tp + Vector3(0, 0.021, 0)], 24)
	var matka := 0.0
	for i in range(1, ketju.size()):
		var va := ketju[i - 1].distance_to(ketju[i])
		matka += va
		if matka >= 0.0052:
			matka = 0.0
			m.sorvi(ketju[i] - Vector3(0, 0.0021, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.0016, 0.0006), Vector2(0.0021, 0.0021), Vector2(0.0016, 0.0036), Vector2(0, 0.0042)], kr, 7, 80.0)
	m.sorvi(Vector3(0.105, -0.0035, -hz - 0.022), Vector3.UP, [Vector2(0.008, 0.0), Vector2(0.007, 0.0025), Vector2(0.003, 0.0045), Vector2(0.0, 0.0050)], kr, 16)
	# Ylivuoto takaseinässä: laippa ja viisi rakoa.
	var yv := Vector3(-0.11, -0.040, -hz + 0.0012)
	m.sorvi(yv, Vector3.BACK, [Vector2(0.023, 0.0), Vector2(0.0225, 0.0022), Vector2(0.018, 0.0028), Vector2(0.0, 0.0024)], kr, 28)
	for k in 5:
		var w := 0.013 - 0.0022 * absf(k - 2.0)
		_laatta(m, Vector3(w * 2.0, 0.0022, 0.0008), yv + Vector3(0, (k - 2) * 0.0058, 0.0027), 0.001, 0.0002, kumi)
	m.solmu(p, "Tiskiallas")


static func _vesi(p: Node3D, a: Vector3, y: float) -> void:
	var hx := a.x / 2.0 - 0.0035
	var hz := a.z / 2.0 - 0.0035
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var r := _kehys(hx, hz, 0.052, 0.0)
	for i in r.size():
		for q: Vector3 in [Vector3.ZERO, r[i], r[(i + 1) % r.size()]]:
			st.set_uv(Vector2(q.x, q.z))
			st.add_vertex(q)
	var me := st.commit()
	var mi := _solmu(p, me, _shader("tiskivesi"), Vector3(0, y, 0))
	mi.name = "Vesi"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(mi.material_override as ShaderMaterial).set_shader_parameter("puoli", Vector2(hx, hz))
	# Vaahtokasat: erikokoisia kuplia kumpareina samoilla paikoilla kuin ennenkin.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 10
	sm.rings = 5
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = sm
	var tf: Array[Transform3D] = []
	var savyt: Array[Color] = []
	mm.use_colors = true
	for c in 9:
		var an := c * TAU / 9.0 + rng.randf_range(-0.2, 0.2)
		var cp := Vector3(cos(an) * 0.19, y, sin(an) * 0.14)
		var iso := rng.randf_range(0.7, 1.15)
		for k in 130:
			var b := rng.randf() * TAU
			var d := sqrt(rng.randf())
			var koko := rng.randf_range(0.0018, 0.0042) if k % 9 > 0 else rng.randf_range(0.005, 0.0085)
			var kork := rng.randf_range(0.15, 1.0)
			var q := cp + Vector3(cos(b) * d * 0.047 * iso, 0.016 * iso * (1.0 - d * d) * kork, sin(b) * d * 0.036 * iso)
			q.x = clampf(q.x, -hx + koko, hx - koko)
			q.z = clampf(q.z, -hz + koko, hz - koko)
			tf.append(Transform3D(Basis.from_scale(Vector3(koko, koko * 0.85, koko)), q))
			savyt.append(Color(0.60, 0.68, 0.70).lerp(Color(1.0, 1.0, 0.99), clampf(kork * (0.55 + 0.6 * (1.0 - d * d)) + rng.randf_range(-0.12, 0.12), 0.0, 1.0)))  # kasan sisällä varjo
	mm.instance_count = tf.size()
	for i in tf.size():
		mm.set_instance_transform(i, tf[i])
		mm.set_instance_color(i, savyt[i])
	var vm := StandardMaterial3D.new()
	vm.albedo_color = Color(0.95, 0.97, 0.98)
	vm.vertex_color_use_as_albedo = true
	vm.vertex_color_is_srgb = true
	vm.roughness = 0.25
	var vi := MultiMeshInstance3D.new()
	vi.name = "Vaahto"
	vi.multimesh = mm
	vi.material_override = vm
	vi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(vi)


## Yksiotehana: jalka samassa kohdassa (z -0,25), nokan suu altaan päällä (z -0,09, y 0,195).
static func _hana(p: Node3D) -> void:
	var m := Muoto.new()
	var kr := kromi()
	var o := Vector3(0, -0.0035, -0.25)
	m.sorvi(o, Vector3.UP, [Vector2(0.033, 0.0), Vector2(0.033, 0.004), Vector2(0.029, 0.009), Vector2(0.0245, 0.012), Vector2(0.0225, 0.020), Vector2(0.0215, 0.060), Vector2(0.0225, 0.066), Vector2(0.0225, 0.070),
		Vector2(0.019, 0.076), Vector2(0.0145, 0.080), Vector2(0.0135, 0.090)], kr, 32)
	m.putki([o + Vector3(0, 0.085, 0), o + Vector3(0, 0.140, 0), o + Vector3(0, 0.200, 0.002), o + Vector3(0, 0.232, 0.020), o + Vector3(0, 0.242, 0.055), o + Vector3(0, 0.240, 0.105), o + Vector3(0, 0.230, 0.142), o + Vector3(0, 0.214, 0.158), Vector3(0, 0.200, -0.0905)], 0.0115, kr, 18, 6)
	m.sorvi(Vector3(0, 0.212, -0.0915), Vector3(0, -1, 0.05), [Vector2(0.0115, 0.0), Vector2(0.0140, 0.002), Vector2(0.0140, 0.016), Vector2(0.0125, 0.0185), Vector2(0.0095, 0.0185), Vector2(0.009, 0.016), Vector2(0.0, 0.016)], kr, 22)
	# Vipu oikealla kyljellä: säätöpesä ja kaareva, päästään levenevä vipu.
	m.tanko(o + Vector3(0.018, 0.043, 0), o + Vector3(0.050, 0.043, 0), 0.0155, kr, 0.0145, 24)
	m.sorvi(o + Vector3(0.050, 0.043, 0), Vector3.RIGHT, [Vector2(0.0145, 0.0), Vector2(0.0165, 0.001), Vector2(0.0165, 0.010), Vector2(0.012, 0.014), Vector2(0.0, 0.015)], kr, 24)
	var v := []
	for q: Array in [[Vector3(0.057, 0.050, 0), 0.0070, 0.0060], [Vector3(0.062, 0.070, 0.004), 0.0066, 0.0048], [Vector3(0.069, 0.095, 0.012), 0.0076, 0.0040], [Vector3(0.076, 0.118, 0.022), 0.0088, 0.0034], [Vector3(0.079, 0.128, 0.027), 0.0060, 0.0024]]:
		v.append(Muoto.soikio(o + (q[0] as Vector3), Vector3(0, -0.34, 0.94) * float(q[1]), Vector3(0.95, -0.29, -0.10) * float(q[2]), 18, 2.3))
	m.loft(v, kr, true, 60.0)
	for q: Array in [[0.0035, Color(0.75, 0.10, 0.08)], [-0.0035, Color(0.10, 0.25, 0.70)]]:
		m.tanko(o + Vector3(q[0], 0.050, 0.0205), o + Vector3(q[0], 0.050, 0.0222), 0.0022, K.emali(q[1]), -1.0, 10)
	# Tippa nokan suussa.
	m.sorvi(Vector3(0.002, 0.1885, -0.0905), Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.0028, 0.0022), Vector2(0.0022, 0.0055), Vector2(0.0005, 0.0085)], Varusteet.kiilto(Color(0.80, 0.90, 0.95), 0.2, 0.05), 12)
	m.solmu(p, "Hana")


# --- Ikkuna ja yläkaapit --------------------------------------------------------------------------------------------

static func _ikkuna(p: Node3D) -> void:
	var w := IKKUNA.size.x
	var h := IKKUNA.size.y
	var n := S.ikkuna(w, h, 2, 1, KARMI, {"lasi": 0.10, "lauta_c": Color(0.90, 0.88, 0.82)})
	n.position = Vector3(IKKUNA.position.x + w / 2.0, IKKUNA.position.y, SEINA)
	p.add_child(n)
	# Järvimaisema ikkunan oman metsänreunan eteen.
	var mv := _shader("tiskimaisema")
	mv.set_shader_parameter("suhde", (w + 0.2) / (h + 0.1))
	var ma := _solmu(n, _seina(Rect2(-w / 2.0 - 0.1, -0.05, w + 0.2, h + 0.1)), mv, Vector3(0, 0, -S.T - 0.012))
	ma.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Kappa: puna-valkoruutuinen kangas laskoksilla verhotangossa.
	var m := Muoto.new()
	m.tanko(Vector3(-w / 2.0 - 0.09, h + 0.035, 0.045), Vector3(w / 2.0 + 0.09, h + 0.035, 0.045), 0.008, K.puu(VETIN, 0, 0.5), -1.0, 12)
	for s: float in [-1.0, 1.0]:
		m.sorvi(Vector3(s * (w / 2.0 + 0.09), h + 0.035, 0.045), Vector3(s, 0, 0), [Vector2(0.008, 0.0), Vector2(0.014, 0.004), Vector2(0.015, 0.014), Vector2(0.008, 0.024), Vector2(0.0, 0.026)], K.puu(VETIN, 0, 0.5), 14)
		m.tanko(Vector3(s * (w / 2.0 + 0.05), h + 0.035, 0.0), Vector3(s * (w / 2.0 + 0.05), h + 0.035, 0.045), 0.005, K.puu(VETIN, 2, 0.5), -1.0, 8)
	m.solmu(n, "Verhotanko")
	_solmu(n, _liina(w + 0.10, 0.20, 0.014, 15.0, 1), K.kangas(Color(0.95, 0.94, 0.9), 2, Color(0.8, 0.16, 0.14), Color.WHITE, 0.05), Vector3(0, h + 0.045, 0.047))
	# Ikkunalaudalla: pelargonia saviruukussa, emalimuki ja tulitikut, uistin kuivumassa.
	var l := Muoto.new()
	_pelargonia(l, Vector3(-0.22, 0.0, 0.055))
	_emalimuki(l, Vector3(0.05, 0.0, 0.075), Color(0.20, 0.33, 0.52))
	var e := S.Era.new()
	e.laatikko(Vector3(0.056, 0.016, 0.036), Vector3(0.18, 0.008, 0.09), Color(0.78, 0.20, 0.12), Vector3(0, 24, 0))
	e.laatikko(Vector3(0.038, 0.0008, 0.022), Vector3(0.18, 0.0166, 0.09), Color(0.95, 0.86, 0.50), Vector3(0, 24, 0))
	e.valmis(n, "Tikut")
	l.loft([Muoto.soikio(Vector3(0.262, 0.0045, 0.10), Vector3(0, 0, 0.002), Vector3(0, 0.001, 0), 12), Muoto.soikio(Vector3(0.280, 0.0055, 0.106), Vector3(0, 0, 0.010), Vector3(0, 0.0016, 0), 12), Muoto.soikio(Vector3(0.310, 0.005, 0.115), Vector3(0, 0, 0.011), Vector3(0, 0.0016, 0), 12),
		Muoto.soikio(Vector3(0.334, 0.0045, 0.122), Vector3(0, 0, 0.003), Vector3(0, 0.001, 0), 12)], Varusteet.kiilto(Color(0.80, 0.55, 0.22), 0.9, 0.2), true, 60.0)
	l.solmu(n, "Ikkunalauta")


## Laskostettu kangas roikkumassa (origo ylhäällä keskellä, etu +Z): kaksipuolinen ohut levy, helma aaltoilee eniten.
static func _liina(lev: float, kork: float, syv: float, poimuja: float, siemen: int, taite := 0.0) -> ArrayMesh:
	var m := Muoto.new()
	var r := []
	var nx := int(poimuja * 6.0)
	for i in nx + 1:
		var u := float(i) / nx
		var x := (u - 0.5) * lev
		var etu := PackedVector3Array()
		var taka := PackedVector3Array()
		for j in 9:
			var v := j / 8.0
			var a := syv * lerpf(0.55, 1.0, v) * (sin(u * poimuja * TAU + 0.7 * sin(u * 9.0 + siemen)) + 0.25 * sin(u * poimuja * 2.3 * TAU + siemen))
			var y := -v * kork * (1.0 + 0.02 * sin(u * poimuja * TAU + 1.0) + taite * sin(u * PI))
			etu.append(Vector3(x, y, a + 0.0012))
			taka.append(Vector3(x, y, a - 0.0012))
		taka.reverse()
		etu.append_array(taka)
		r.append(etu)
	m.loft(r, null, true, 60.0)
	return m.verkko()


static func _pelargonia(m: Muoto, o: Vector3) -> void:
	var savi := K.pahvi(Color(0.66, 0.36, 0.23))
	m.sorvi(o, Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.062, 0.0), Vector2(0.066, 0.004), Vector2(0.070, 0.014), Vector2(0.066, 0.014), Vector2(0.044, 0.006)], savi, 28)
	m.sorvi(o + Vector3(0, 0.006, 0), Vector3.UP, [Vector2(0.040, 0.0), Vector2(0.053, 0.070), Vector2(0.058, 0.071), Vector2(0.060, 0.094), Vector2(0.054, 0.096), Vector2(0.050, 0.084)], savi, 28)
	m.tanko(o + Vector3(0, 0.080, 0), o + Vector3(0, 0.090, 0), 0.051, K.pahvi(Color(0.16, 0.11, 0.08)), -1.0, 24)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var varsi := K.pahvi(Color(0.36, 0.45, 0.22))
	var lehdet := [K.pahvi(Color(0.20, 0.40, 0.16)), K.pahvi(Color(0.26, 0.47, 0.20)), K.pahvi(Color(0.33, 0.50, 0.22))]
	var kukka := K.pahvi(Color(0.80, 0.12, 0.13))
	var kukka2 := K.pahvi(Color(0.90, 0.22, 0.20))
	for k in 26:
		var a := k * 2.4
		var f := k / 26.0
		var d := Vector3(cos(a), 0, sin(a)) * lerpf(0.085, 0.025, f)
		var pp := o + d + Vector3(0, lerpf(0.100, 0.215, f) + rng.randf_range(-0.01, 0.01), 0)
		if pp.z < 0.012:  # ei ikkunalasin läpi
			pp.z = 0.012 + rng.randf_range(0.0, 0.01)
		m.putki([o + d * 0.15 + Vector3(0, 0.088, 0), o + d * 0.55 + Vector3(0, lerpf(0.09, 0.15, f), 0), pp], 0.0016, varsi, 5, 2)
		# Pyöreä poimureunainen lehti, hieman malja.
		var ylos := (Vector3.UP + d.normalized() * rng.randf_range(0.3, 0.8)).normalized()
		var x := ylos.cross(Vector3.FORWARD).normalized()
		var z := x.cross(ylos)
		var rr := rng.randf_range(0.020, 0.030)
		var kehat := []
		for kk: float in [0.02, 0.55, 1.0]:
			var q := PackedVector3Array()
			for i in 18:
				var b := TAU * i / 18.0
				var s := rr * kk * (1.0 + 0.07 * cos(b * 7.0) * kk) * (1.0 - 0.45 * pow(maxf(0.0, cos(b)), 12.0) * kk)
				q.append(pp + (x * cos(b) + z * sin(b)) * s + ylos * 0.006 * kk * kk)
			kehat.append(q)
		var ala := (kehat[2] as PackedVector3Array).duplicate()
		for i in ala.size():
			ala[i] -= ylos * 0.0012
		kehat.append(ala)
		var ala2 := (kehat[0] as PackedVector3Array).duplicate()
		for i in ala2.size():
			ala2[i] -= ylos * 0.0014
		kehat.append(ala2)
		m.loft(kehat, lehdet[k % 3], false, 80.0)
	for q: Array in [[Vector3(-0.035, 0.265, 0.02), 0.026], [Vector3(0.040, 0.250, 0.028), 0.023], [Vector3(0.006, 0.290, 0.006), 0.021]]:
		var c: Vector3 = o + (q[0] as Vector3)
		m.putki([o + Vector3(0, 0.10, 0), o + (q[0] as Vector3) * Vector3(0.6, 0.6, 0.6), c], 0.0018, varsi, 5, 3)
		for k in 26:
			var y := 1.0 - 1.7 * (k + 0.5) / 26.0
			var s := sqrt(maxf(0.0, 1.0 - y * y))
			var su := Vector3(cos(k * 2.4) * s, y, sin(k * 2.4) * s)
			var x := su.cross(Vector3.FORWARD if absf(su.z) < 0.9 else Vector3.RIGHT).normalized()
			var z := su.cross(x)
			var ke := []
			for kk: Array in [[0.05, -0.002], [1.0, 0.001], [0.95, 0.003], [0.15, 0.0015]]:
				var t := PackedVector3Array()
				for i in 10:
					var b := TAU * i / 10.0
					t.append(c + su * (float(q[1]) * 0.85 + float(kk[1])) + (x * cos(b) + z * sin(b)) * 0.0085 * float(kk[0]) * (0.78 + 0.22 * cos(b * 5.0)))
				ke.append(t)
			m.loft(ke, kukka if k % 3 else kukka2, true, 70.0)


static func _emalimuki(m: Muoto, o: Vector3, c: Color) -> void:
	var em := K.emali(c)
	m.sorvi(o, Vector3.UP, [Vector2(0.0, 0.002), Vector2(0.036, 0.0), Vector2(0.039, 0.003), Vector2(0.0405, 0.070), Vector2(0.0420, 0.074)], em, 32)
	m.sorvi(o, Vector3.UP, [Vector2(0.0420, 0.074), Vector2(0.0432, 0.0755), Vector2(0.0420, 0.0775), Vector2(0.0400, 0.0760)], K.emali(Color(0.08, 0.10, 0.16)), 32)
	var sis := []
	for q: Vector2 in [Vector2(0.0400, 0.0760), Vector2(0.0385, 0.060), Vector2(0.0370, 0.006), Vector2(0.0, 0.004)]:
		sis.append(q)
	_sisus(m, o, sis, K.emali(Color(0.94, 0.94, 0.91)), 32)
	m.putki([o + Vector3(0.039, 0.060, 0), o + Vector3(0.058, 0.062, 0), o + Vector3(0.066, 0.044, 0), o + Vector3(0.058, 0.022, 0), o + Vector3(0.039, 0.016, 0)], 0.0036, em, 10, 5)


## Astian sisäpinta: pyörähdyspinta, jonka etupuoli on akseliin päin (profiili suulta pohjaan).
static func _sisus(m: Muoto, o: Vector3, profiili: Array, mat: Material, seg: int) -> void:
	var os := m._pinta(mat)
	var n2 := []
	for i in profiili.size():
		var d: Vector2 = (profiili[mini(i + 1, profiili.size() - 1)] as Vector2) - (profiili[maxi(i - 1, 0)] as Vector2)
		n2.append(Vector2(d.y, -d.x).normalized())  # suulta alas kuljettaessa: sisään ja ylös
	for i in profiili.size() - 1:
		for k in seg:
			var v := []
			var n := []
			for q: Array in [[i, k], [i, k + 1], [i + 1, k + 1], [i + 1, k]]:
				var a := TAU * float(q[1]) / seg
				var r := Vector3(cos(a), 0, sin(a))
				var pr: Vector2 = profiili[q[0]]
				v.append(m.tf * (o + r * pr.x + Vector3(0, pr.y, 0)))
				n.append((m.tf.basis * (r * (n2[q[0]] as Vector2).x + Vector3(0, (n2[q[0]] as Vector2).y, 0))).normalized())
			Muoto._kolmio(os, v[0], v[1], v[2], n[0], n[1], n[2])
			Muoto._kolmio(os, v[0], v[2], v[3], n[0], n[2], n[3])


## Umpinainen yläkaappi kuivauskaapin vasemmalla puolella nurkkaan asti, päällä nokipannu ja pärekori.
static func _ylakaappi(p: Node3D) -> void:
	var m := Muoto.new()
	var x0 := VAS + 0.004
	var x1 := -0.408
	var w := x1 - x0
	var y := LAATAT_Y
	var h := 0.62
	var em := K.emali(KAAPPI)
	_laatta(m, Vector3(w, h, 0.286), Vector3((x0 + x1) / 2.0, y + h / 2.0, -0.228), 0.003, 0.002, K.emali(RUNKO))
	for i in 2:
		var x := x0 + w * (0.25 + 0.5 * i)
		_laatta(m, Vector3(w / 2.0 - 0.005, h - 0.004, 0.018), Vector3(x, y + h / 2.0, -0.075), 0.004, 0.003, em)
		_vedin(m, Vector3(x + (w / 4.0 - 0.032) * (1.0 if i == 0 else -1.0), y + 0.11, -0.066), true)
	m.solmu(p, "Ylakaappi")
	var pa := Varusteet.pannu()
	pa.position = Vector3(-0.60, y + h, -0.20)
	pa.rotation.y = 0.5
	p.add_child(pa)
	# Pärekori: ristiin punottu, kaksi sankaa.
	var k := Muoto.new()
	var pare := [K.puu(Color(0.78, 0.62, 0.38), 0, 0.8), K.puu(Color(0.66, 0.48, 0.27), 0, 0.8)]
	var c := Vector3(-0.845, y + h, -0.21)
	for j in 6:
		for i in 28:
			var a := TAU * (i + 0.5) / 28.0
			var ulos := 0.0025 if (i + j) % 2 == 0 else -0.0015
			var rx := 0.115 + 0.012 * j / 5.0
			var rz := 0.085 + 0.010 * j / 5.0
			k.tf = Transform3D(Basis(Vector3.UP, atan2(cos(a) * rz, sin(a) * rx)), c + Vector3(cos(a) * (rx + ulos), 0.014 + j * 0.022, sin(a) * (rz + ulos)))
			_laatta(k, Vector3(0.024, 0.0205, 0.0022), Vector3.ZERO, 0.002, 0.0005, pare[(i + j) % 2])
	k.tf = Transform3D.IDENTITY
	k.loft([Muoto.soikio(c + Vector3(0, 0.002, 0), Vector3(0.112, 0, 0), Vector3(0, 0, 0.082), 28), Muoto.soikio(c + Vector3(0, 0.010, 0), Vector3(0.112, 0, 0), Vector3(0, 0, 0.082), 28)], pare[1])
	var reuna := []
	for i in 28:
		var a := TAU * i / 28.0
		reuna.append(c + Vector3(cos(a) * 0.129, 0.138, sin(a) * 0.097))
	k.putki(reuna, 0.0055, pare[0], 8, 1, true)
	for s: float in [-1.0, 1.0]:
		k.putki([c + Vector3(s * 0.126, 0.13, -0.035), c + Vector3(s * 0.128, 0.175, -0.025), c + Vector3(s * 0.126, 0.188, 0.0), c + Vector3(s * 0.128, 0.175, 0.025), c + Vector3(s * 0.126, 0.13, 0.035)], 0.005, pare[1], 8, 4)
	k.solmu(p, "Parekori")


## Kuivauskaappi solmuun r (origo alareunan keskellä): pohjaton runko, ovet auki 105 astetta, alaritilä kahdessa kerroksessa (lautaset
## lankojen välissä) ja yläritilä kupeille. Ritilöiden korkeudet ja lankojen paikat ovat pelin asettamia.
static func kuivauskaappi(r: Node3D, koko: Vector3, yla_y: float) -> void:
	var m := Muoto.new()
	var em := K.emali(KAAPPI)
	var sisa := K.emali(Color(0.80, 0.785, 0.73))
	var cw := koko.x
	var ch := koko.y
	var cd := koko.z
	for s: float in [-1.0, 1.0]:
		m.tf = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(s * (cw / 2.0 - 0.009), ch / 2.0, 0))
		_laatta(m, Vector3(cd, ch, 0.018), Vector3.ZERO, 0.002, 0.0015, em)
	m.tf = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, ch - 0.009, 0))
	_laatta(m, Vector3(cw - 0.037, cd, 0.018), Vector3.ZERO, 0.002, 0.0015, em)
	m.tf = Transform3D.IDENTITY
	_laatta(m, Vector3(cw - 0.036, ch - 0.02, 0.006), Vector3(0, ch / 2.0, -cd / 2.0 + 0.006), 0.001, 0.0005, K.emali(Color(0.66, 0.655, 0.62)))  # takaseinä varjossa: valkoiset lautaset erottuvat
	# Kannatinlistat ja ritilät: muovitettu teräslanka.
	var la := Varusteet.kiilto(Color(0.86, 0.88, 0.90), 0.55, 0.28)
	for s: float in [-1.0, 1.0]:
		for y: float in [0.022, yla_y - 0.007]:
			_laatta(m, Vector3(0.012, 0.010, cd - 0.02), Vector3(s * (cw / 2.0 - 0.024), y, 0), 0.002, 0.001, sisa)
	for k in 21:
		var x := -cw / 2.0 + 0.04 + k * (cw - 0.08) / 20.0
		# Alaritilä: lanka kulkee edestä taakse ja nousee kaareksi lautasten väliin.
		m.tanko(Vector3(x, 0.03, -cd / 2.0 + 0.01), Vector3(x, 0.03, cd / 2.0 - 0.01), 0.0024, la, -1.0, 6)
		m.putki([Vector3(x, 0.03, -cd / 2.0 + 0.022), Vector3(x, 0.088, -cd / 2.0 + 0.024), Vector3(x, 0.100, -cd / 2.0 + 0.036), Vector3(x, 0.100, cd / 2.0 - 0.076), Vector3(x, 0.088, cd / 2.0 - 0.064), Vector3(x, 0.03, cd / 2.0 - 0.062)], 0.0024, la, 6, 2)
	for z: float in [-cd / 2.0 + 0.02, 0.0, cd / 2.0 - 0.02]:
		m.tanko(Vector3(-cw / 2.0 + 0.02, 0.0258, z), Vector3(cw / 2.0 - 0.02, 0.0258, z), 0.003, la, -1.0, 8)
	for z: float in [-cd / 2.0 + 0.05, cd / 2.0 - 0.09]:
		m.tanko(Vector3(-cw / 2.0 + 0.03, 0.0955, z), Vector3(cw / 2.0 - 0.03, 0.0955, z), 0.003, la, -1.0, 8)
	for k in 12:
		var x := -cw / 2.0 + 0.04 + k * (cw - 0.08) / 11.0
		m.tanko(Vector3(x, yla_y, -cd / 2.0 + 0.01), Vector3(x, yla_y, cd / 2.0 - 0.01), 0.0025, la, -1.0, 6)
	for k in 6:
		var z := -cd / 2.0 + 0.03 + k * (cd - 0.06) / 5.0
		m.tanko(Vector3(-cw / 2.0 + 0.02, yla_y + 0.003, z), Vector3(cw / 2.0 - 0.02, yla_y + 0.003, z), 0.0025, la, -1.0, 6)
	m.solmu(r, "Kaapinrunko")
	for s: float in [-1.0, 1.0]:
		var o := Node3D.new()
		o.name = "Ovi"
		o.position = Vector3(s * cw / 2.0, 0, cd / 2.0)
		o.rotation.y = s * deg_to_rad(105.0)
		r.add_child(o)
		var d := Muoto.new()
		var kx := -s * cw / 4.0
		_laatta(d, Vector3(cw / 2.0 - 0.003, ch - 0.004, 0.018), Vector3(kx, ch / 2.0, 0.009), 0.004, 0.003, em)
		_vedin(d, Vector3(-s * (cw / 2.0 - 0.036), 0.11, 0.018), true)
		# Sisäpuoli (-Z): pinnan reunalista, kaksi saranaa ja vasemmassa ovessa liinatanko, oikeassa koukut.
		_laatta(d, Vector3(cw / 2.0 - 0.045, ch - 0.05, 0.003), Vector3(kx, ch / 2.0, -0.0012), 0.006, 0.001, sisa)
		for y: float in [0.09, ch - 0.09]:
			d.tanko(Vector3(-s * 0.030, y, -0.001), Vector3(-s * 0.030, y, -0.005), 0.0165, kromi(), -1.0, 20)
			_laatta(d, Vector3(0.036, 0.014, 0.010), Vector3(-s * 0.016, y, -0.008), 0.003, 0.002, kromi())
		if s < 0.0:
			var ty := ch * 0.62
			for e: float in [-0.12, 0.12]:
				d.putki([Vector3(kx + e, ty, -0.001), Vector3(kx + e, ty, -0.024), Vector3(kx + e * 0.96, ty, -0.030)], 0.0035, kromi(), 8, 3)
			d.tanko(Vector3(kx - 0.125, ty, -0.030), Vector3(kx + 0.125, ty, -0.030), 0.0035, kromi(), -1.0, 10)
			var li := _solmu(o, _liina(0.17, 0.21, 0.004, 3.0, 4), K.kangas(Color(0.93, 0.92, 0.88), 1, Color(0.30, 0.46, 0.66), Color(0.86, 0.87, 0.88), 0.045), Vector3(kx, ty + 0.004, -0.036))
			li.name = "Tiskiratti"
		else:
			for e: float in [-0.10, 0.0, 0.10]:
				d.sorvi(Vector3(kx + e, ch * 0.70, -0.001), Vector3.FORWARD, [Vector2(0.010, 0.0), Vector2(0.009, 0.002), Vector2(0.0, 0.0025)], kromi(), 16)
				d.putki([Vector3(kx + e, ch * 0.70, -0.002), Vector3(kx + e, ch * 0.70 - 0.004, -0.014), Vector3(kx + e, ch * 0.70 - 0.018, -0.018), Vector3(kx + e, ch * 0.70 - 0.022, -0.026), Vector3(kx + e, ch * 0.70 - 0.012, -0.030)], 0.0024, kromi(), 8, 4)
			_vispila(d, Vector3(kx - 0.10, ch * 0.70 - 0.018, -0.022))
			_kauha(d, Vector3(kx + 0.10, ch * 0.70 - 0.018, -0.022))
		d.solmu(o, "Kaapinovi")


## Vispilä ja kauha riippuvat koukusta (o = koukun pohja), varsi alas.
static func _vispila(m: Muoto, o: Vector3) -> void:
	var kr := kromi()
	m.putki([o + Vector3(0, 0.006, 0), o + Vector3(0.006, 0.0, 0), o + Vector3(0, -0.010, 0), o + Vector3(-0.006, 0.0, 0)], 0.0013, kr, 6, 4, true)
	m.tanko(o + Vector3(0, -0.010, 0), o + Vector3(0, -0.105, 0), 0.0058, kr, 0.0068, 12)
	for k in 5:
		var a := PI * k / 5.0
		var d := Vector3(cos(a), 0, sin(a) * 0.75)
		m.putki([o + Vector3(0, -0.105, 0) + d * 0.004, o + Vector3(0, -0.150, 0) + d * 0.018, o + Vector3(0, -0.195, 0) + d * 0.021, o + Vector3(0, -0.222, 0), o + Vector3(0, -0.195, 0) - d * 0.021, o + Vector3(0, -0.150, 0) - d * 0.018, o + Vector3(0, -0.105, 0) - d * 0.004], 0.0009, kr, 5, 4)


static func _kauha(m: Muoto, o: Vector3) -> void:
	var puu := K.puu(Color(0.72, 0.52, 0.30), 1, 0.6)
	var r := []
	for q: Array in [[0.012, 0.004, 0.003], [0.004, 0.009, 0.004], [-0.020, 0.009, 0.0045], [-0.050, 0.006, 0.004], [-0.160, 0.0055, 0.004], [-0.185, 0.013, 0.004], [-0.210, 0.024, 0.0045], [-0.238, 0.027, 0.0045], [-0.258, 0.018, 0.0035], [-0.265, 0.007, 0.002]]:
		r.append(Muoto.soikio(o + Vector3(0, q[0], 0.0), Vector3(q[1], 0, 0), Vector3(0, 0, q[2]), 16, 2.3))
	m.loft(r, puu, true, 60.0)


# --- Pikkutavarat ---------------------------------------------------------------------------------------------------

static func _tavarat(p: Node3D) -> void:
	# Pesuaine ja sieni valutustasolla: altaan vasen puoli on likaisten pinolle, johon vasen käsi yltää (tiski_game.gd).
	_tiskiaine(p, Vector3(0.43, 0.0, -0.2))
	_sieni(p, Vector3(0.45, 0.0, 0.02))
	var m := Muoto.new()
	# Koukkulista laatoituksessa: pyyheliina, patalappu ja kauha.
	var ly := 0.405
	_laatta(m, Vector3(0.46, 0.036, 0.014), Vector3(-0.76, ly, SEINA + 0.007), 0.006, 0.003, K.puu(VETIN, 0, 0.5))
	for x: float in [-0.93, -0.76, -0.59]:
		m.putki([Vector3(x, ly + 0.004, SEINA + 0.012), Vector3(x, ly, SEINA + 0.030), Vector3(x, ly - 0.014, SEINA + 0.036), Vector3(x, ly - 0.018, SEINA + 0.046), Vector3(x, ly - 0.006, SEINA + 0.052)], 0.0028, Varusteet.kiilto(Color(0.70, 0.56, 0.28), 0.9, 0.3), 8, 4)
	_kauha(m, Vector3(-0.93, ly - 0.016, SEINA + 0.040))
	_solmu(p, _pyyhe(0.19, 0.29), K.kangas(Color(0.95, 0.94, 0.9), 2, Color(0.8, 0.16, 0.14), Color.WHITE, 0.028), Vector3(-0.76, ly - 0.010, SEINA + 0.036)).name = "Pyyhe"
	# Virkattu patalappu.
	var o := Vector3(-0.59, ly - 0.095, SEINA + 0.030)
	for q: Array in [[0.078, Color(0.80, 0.22, 0.18)], [0.058, Color(0.94, 0.90, 0.78)], [0.036, Color(0.80, 0.22, 0.18)], [0.016, Color(0.94, 0.90, 0.78)]]:
		var r: float = q[0]
		m.sorvi(o - Vector3(0, 0, 0.003), Vector3.BACK, [Vector2(0.0, 0.0), Vector2(r, 0.0), Vector2(r + 0.002, 0.003), Vector2(r, 0.0062 + (0.078 - r) * 0.02), Vector2(maxf(r - 0.018, 0.0), 0.0066 + (0.078 - r) * 0.02), Vector2(0.0, 0.0066 + (0.078 - r) * 0.02)], Varusteet._aine(2, q[1], (q[1] as Color).darkened(0.35), 0.95), 32)
	m.putki([o + Vector3(-0.006, 0.076, 0), o + Vector3(-0.007, 0.090, 0.008), o + Vector3(0.007, 0.090, 0.008), o + Vector3(0.006, 0.076, 0)], 0.0022, Varusteet._aine(2, Color(0.80, 0.22, 0.18), Color(0.5, 0.14, 0.12), 0.95), 6, 4)
	# Harjapurkki altaan takana: lasitettu savipurkki, pulloharja ja puuvartinen juuriharja.
	var j := Vector3(0.285, 0.0, -0.336)
	var sa := K.emali(Color(0.42, 0.52, 0.60))
	m.sorvi(j, Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.026, 0.0), Vector2(0.030, 0.006), Vector2(0.031, 0.060), Vector2(0.028, 0.078), Vector2(0.030, 0.086), Vector2(0.027, 0.088)], sa, 28)
	_sisus(m, j, [Vector2(0.027, 0.088), Vector2(0.025, 0.076), Vector2(0.025, 0.020), Vector2(0.0, 0.018)], K.pahvi(Color(0.20, 0.22, 0.24)), 24)
	m.sorvi(j + Vector3(0, 0.036, 0), Vector3.UP, [Vector2(0.0306, 0.0), Vector2(0.0314, 0.002), Vector2(0.0314, 0.010), Vector2(0.0306, 0.012)], K.emali(Color(0.92, 0.90, 0.84)), 28)
	var va := j + Vector3(-0.006, 0.024, 0.0)
	var yl := j + Vector3(-0.030, 0.205, 0.012)
	m.tanko(va, yl, 0.0042, K.puu(Color(0.74, 0.56, 0.34), 1, 0.6), 0.0052, 10)
	m.sorvi(yl, yl - va, [Vector2(0.0, -0.004), Vector2(0.010, 0.0), Vector2(0.013, 0.010), Vector2(0.012, 0.024), Vector2(0.0, 0.030)], K.puu(Color(0.74, 0.56, 0.34), 1, 0.6), 16)
	var vb := j + Vector3(0.008, 0.022, 0.004)
	var yb := j + Vector3(0.026, 0.215, 0.010)
	m.tanko(vb, yb, 0.0015, kromi(), -1.0, 6)
	var suunta := (yb - vb).normalized()
	var sx := suunta.cross(Vector3.BACK).normalized()
	var sz := suunta.cross(sx)
	var harjas := K.pahvi(Color(0.90, 0.88, 0.80))
	for k in 90:
		var f := k / 90.0
		var a := k * 2.4
		var c := vb.lerp(yb, 0.62 + 0.36 * f)
		m.tanko(c, c + (sx * cos(a) + sz * sin(a)) * 0.0155 * (1.0 - 0.5 * pow(f, 6.0)), 0.0007, harjas, 0.0005, 3)
	m.solmu(p, "Seinatavarat")
	# Pistorasia laatoissa.
	var sr := S.sahko(1)
	sr.position = Vector3(0.52, 0.205, SEINA)
	p.add_child(sr)


## Taitettu pyyhe koukussa: kapenee ripustuslenkkiin ja levenee alas pehmein laskoksin.
static func _pyyhe(lev: float, kork: float) -> ArrayMesh:
	var m := Muoto.new()
	var r := []
	for j in 15:
		var v := j / 14.0
		var l := lev * lerpf(0.10, 1.0, smoothstep(0.0, 0.55, v)) * 0.5
		var q := PackedVector3Array()
		var taka := PackedVector3Array()
		for i in 25:
			var u := i / 12.0 - 1.0
			var a := (0.010 * sin(u * 7.5 + 0.6) + 0.004 * sin(u * 17.0 + v * 2.0)) * smoothstep(0.0, 0.25, v)
			var y := -v * kork - 0.012 * cos(u * 2.2) * v
			q.append(Vector3(u * l, y, a + 0.0045))
			taka.append(Vector3(u * l, y, a - 0.0045))
		taka.reverse()
		q.append_array(taka)
		r.append(q)
	m.loft(r, null, true, 60.0)
	return m.verkko()


## Astianpesuaine (keksitty merkki): läpikuultava vihreä pullo, vetokorkki ja paperietiketti.
static func _tiskiaine(p: Node3D, o: Vector3) -> void:
	var m := Muoto.new()
	var vihrea := Varusteet.kiilto(Color(0.12, 0.56, 0.27), 0.05, 0.14)
	var prof := [[0.0, 0.90], [0.004, 0.99], [0.012, 1.0], [0.045, 1.0], [0.085, 0.95], [0.110, 0.86], [0.128, 0.90], [0.142, 0.80], [0.154, 0.54], [0.162, 0.36], [0.168, 0.34]]
	var r := []
	for q: Array in prof:
		var pyor := smoothstep(0.142, 0.165, float(q[0]))
		r.append(Muoto.soikio(o + Vector3(0, q[0], 0), Vector3(0.036 * float(q[1]), 0, 0), Vector3(0, 0, lerpf(0.024, 0.036, pyor) * float(q[1])), 32, lerpf(2.7, 2.0, pyor)))
	m.loft(r, vihrea, true, 60.0)
	var val := K.emali(Color(0.95, 0.94, 0.90))
	m.sorvi(o + Vector3(0, 0.166, 0), Vector3.UP, [Vector2(0.0145, 0.0), Vector2(0.0155, 0.001), Vector2(0.0155, 0.016), Vector2(0.0125, 0.020), Vector2(0.0075, 0.021), Vector2(0.0065, 0.030), Vector2(0.0085, 0.032), Vector2(0.0080, 0.040), Vector2(0.0, 0.041)], val, 24)
	for k in 20:
		var a := TAU * k / 20.0
		m.tanko(o + Vector3(cos(a) * 0.0155, 0.168, sin(a) * 0.0155), o + Vector3(cos(a) * 0.0155, 0.181, sin(a) * 0.0155), 0.0009, val, -1.0, 4)
	# Etiketti kiertää pullon: valkoinen, keltainen raita ja aurinko.
	var e := []
	for y: float in [0.034, 0.045, 0.055, 0.065, 0.075, 0.085, 0.092, 0.098]:  # samat säteet kuin pullossa, 0,4 mm irti pinnasta
		var s := (lerpf(1.0, 0.95, clampf((y - 0.045) / 0.040, 0.0, 1.0)) if y < 0.0851 else lerpf(0.95, 0.86, (y - 0.085) / 0.025)) + 0.012
		e.append(Muoto.soikio(o + Vector3(0, y, 0), Vector3(0.036 * s, 0, 0), Vector3(0, 0, 0.024 * s), 32, 2.7))
	m.loft(e, K.emali(Color(0.97, 0.95, 0.88)), false, 60.0)
	var raita := []
	for y: float in [0.037, 0.046]:
		raita.append(Muoto.soikio(o + Vector3(0, y, 0), Vector3(0.0367, 0, 0), Vector3(0, 0, 0.0246), 32, 2.7))
	m.loft(raita, K.emali(Color(0.95, 0.72, 0.12)), false, 60.0)
	var au := o + Vector3(0, 0.086, 0.0232)
	m.tanko(au, au + Vector3(0, 0, 0.0006), 0.0052, K.emali(Color(0.95, 0.72, 0.12)), -1.0, 18)
	for k in 10:
		var a := TAU * k / 10.0
		var d := Vector3(cos(a), sin(a), 0)
		m.tanko(au + d * 0.0066, au + d * 0.0088, 0.0005, K.emali(Color(0.95, 0.72, 0.12)), 0.0003, 4)
	m.solmu(p, "Tiskiaine")
	for t: Array in [["SÄIHKY", 0.0655, 36, Color(0.08, 0.32, 0.20)], ["astianpesuaine", 0.0535, 20, Color(0.15, 0.25, 0.2)]]:
		var l := Label3D.new()  # painettu etikettiin
		l.text = t[0]
		l.font_size = t[2]
		l.outline_size = 0
		l.pixel_size = 0.00033
		l.modulate = t[3]
		l.shaded = true
		l.double_sided = false
		l.position = o + Vector3(0, t[1], 0.0250)
		p.add_child(l)


static func _sieni(p: Node3D, o: Vector3) -> void:
	var m := Muoto.new()
	var kel := Varusteet._aine(2, Color(0.96, 0.80, 0.24), Color(0.62, 0.44, 0.10), 0.95)
	var vih := Varusteet._aine(2, Color(0.17, 0.45, 0.24), Color(0.07, 0.20, 0.11), 0.98)
	var kerros_ := func(y0: float, y1: float, mat: Material, e: float) -> void:
		var r := []
		for q: Array in [[0.0, e], [0.25, 0.0], [0.75, 0.0], [1.0, e]]:
			var v := _kehys(0.050 - float(q[1]), 0.0325 - float(q[1]), 0.007, lerpf(y0, y1, q[0]), Vector2.ZERO, 6)
			for i in v.size():  # vyötärö: pitkät sivut kaartuvat sisään, pinta hieman epätasainen
				v[i].z *= 1.0 - 0.10 * (1.0 - pow(v[i].x / 0.05, 2.0))
				v[i] += o + Vector3(0, 0.0008 * sin(i * 2.1), 0.0005 * sin(i * 3.7))
			r.append(v)
		m.loft(r, mat, true, 60.0)
	kerros_.call(0.0, 0.030, kel, 0.002)
	kerros_.call(0.030, 0.042, vih, 0.0008)
	# Huokoset keltaisen puolen etu- ja oikeassa kyljessä.
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var reika := K.pahvi(Color(0.66, 0.48, 0.10))
	for k in 60:
		var y := rng.randf_range(0.004, 0.027)
		var c := Vector3(0, y, 0)
		var n := Vector3.BACK
		if k % 3 > 0:
			c.x = rng.randf_range(-0.041, 0.041)
			c.z = 0.0325 * (1.0 - 0.10 * (1.0 - pow(c.x / 0.05, 2.0)))
		else:
			c.x = 0.050
			c.z = rng.randf_range(-0.022, 0.022)
			n = Vector3.RIGHT
		var sade := rng.randf_range(0.0006, 0.0019)
		m.tanko(o + c - n * 0.002, o + c + n * 0.0011, sade, reika, sade * 0.9, 7)
	m.solmu(p, "Sieni")


# --- Astiat ja harja ------------------------------------------------------------------------------------------------

## Pestävä astia (origo pohjassa) samoilla ulkomitoilla kuin ennen, mutta ontto: meta r = lian alue, top = pinta, jolla lika on.
## tyhja: kaapissa alassuin valuva astia, mukissa ei ole tiskivettä.
static func astia(laji: String, col: Color, tyhja := false) -> Node3D:
	var d := Node3D.new()
	if laji == "lasi":
		d.add_child(Juomalasit.tee("juomalasi"))
		d.set_meta("r", 0.014)  # lika mahtuu lasin sisäpohjalle
		d.set_meta("top", 0.009)
		return d
	var avain := laji + col.to_html() + str(tyhja)
	if not _astiat.has(avain):
		var m := Muoto.new()
		match laji:
			"muki":
				_muki(m, col, tyhja)
			"kattila":
				_kattila(m, col)
			_:
				_lautanen(m, col, laji.begins_with("mummon"))
		_astiat[avain] = m.verkko()
	var mi := MeshInstance3D.new()
	mi.mesh = _astiat[avain]
	d.add_child(mi)
	var rt: Array = {"muki": [0.036, 0.0912], "kattila": [0.09, 0.0125]}.get(laji, [0.08, 0.0115])
	d.set_meta("r", rt[0])
	d.set_meta("top", rt[1])
	return d


static func _lautanen(m: Muoto, col: Color, mummon: bool) -> void:
	var pos := K.emali(col)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0, 0.0035), Vector2(0.044, 0.0030), Vector2(0.0455, 0.0), Vector2(0.0500, 0.0), Vector2(0.0525, 0.0045), Vector2(0.080, 0.0075), Vector2(0.100, 0.0140), Vector2(0.121, 0.0215), Vector2(0.1262, 0.0240), Vector2(0.1270, 0.0255),
		Vector2(0.1262, 0.0268), Vector2(0.1240, 0.0270)], pos, 56)
	_sisus(m, Vector3.ZERO, [Vector2(0.1240, 0.0270), Vector2(0.1200, 0.0256), Vector2(0.1000, 0.0186), Vector2(0.0880, 0.0146), Vector2(0.0820, 0.0118), Vector2(0.0770, 0.0106), Vector2(0.040, 0.0100), Vector2(0.0, 0.0098)], pos, 56)
	var reuna := func(r0: float, r1: float, irti: float, mat: Material) -> void:
		var y := func(r: float) -> float: return lerpf(0.0146, 0.0256, (r - 0.088) / 0.032) + irti
		_sisus(m, Vector3.ZERO, [Vector2(r1, y.call(r1)), Vector2(r0, y.call(r0))], mat, 56)
	# Pohjan ja reunan taitteessa on kapea varjo, jotta syvennys erottuu suoraan ylhäältäkin.
	for q: Array in [[0.0765, 0.0790, 0.0109, 0.0113, 0.05], [0.0790, 0.0830, 0.0113, 0.0126, 0.11], [0.0830, 0.0875, 0.0126, 0.0147, 0.06]]:
		_sisus(m, Vector3.ZERO, [Vector2(q[1], float(q[3]) + 0.0003), Vector2(q[0], float(q[2]) + 0.0003)], K.emali(col.darkened(q[4])), 56)
	if not mummon:
		reuna.call(0.1165, 0.1185, 0.0004, K.emali(Color(0.24, 0.36, 0.58)))
		reuna.call(0.1125, 0.1132, 0.0004, K.emali(Color(0.24, 0.36, 0.58)))
		return
	reuna.call(0.1185, 0.1232, 0.0005, Varusteet.kiilto(Color(0.86, 0.68, 0.28), 0.8, 0.25))
	# Mummon kukkalautanen: kymmenen orvokkia lehtineen reunassa kuten ennenkin.
	var lila := K.emali(Color(0.60, 0.35, 0.75))
	var tumma := K.emali(Color(0.40, 0.18, 0.55))
	var kel := K.emali(Color(0.95, 0.80, 0.30))
	var vih := K.emali(Color(0.32, 0.50, 0.28))
	var kalt := atan2(0.0110, 0.032)
	var teralehti := func(kanta: Transform3D, a: float, l: float, w: float, mat: Material, y: float) -> void:
		m.tf = kanta * Transform3D(Basis(Vector3.UP, a), Vector3(0, y, 0))
		m.loft([Muoto.soikio(Vector3(0.0005, 0.0, 0), Vector3(0, 0, w * 0.25), Vector3(0, 0.0003, 0), 8), Muoto.soikio(Vector3(l * 0.45, 0.0002, 0), Vector3(0, 0, w), Vector3(0, 0.0005, 0), 8),
			Muoto.soikio(Vector3(l * 0.8, 0.0001, 0), Vector3(0, 0, w * 0.85), Vector3(0, 0.0004, 0), 8), Muoto.soikio(Vector3(l, 0.0, 0), Vector3(0, 0, w * 0.2), Vector3(0, 0.0002, 0), 8)], mat, true, 70.0)
	for k in 10:
		var a := k * TAU / 10.0
		var r := 0.1035
		var kanta := Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, kalt), Vector3(cos(a) * r, lerpf(0.0146, 0.0256, (r - 0.088) / 0.032) + 0.0002, sin(a) * r))
		for s: float in [-1.0, 1.0]:
			teralehti.call(kanta, s * (PI / 2.0 + 0.25), 0.0165, 0.0026, vih, 0.0)
		for pk in 5:
			teralehti.call(kanta, pk * TAU / 5.0 + 0.3, 0.0092, 0.0042, lila if pk % 2 == 0 else tumma, 0.0003 + 0.00012 * pk)
		m.tf = kanta
		m.tanko(Vector3(0, 0.0008, 0), Vector3(0, 0.0016, 0), 0.0021, kel, 0.0012, 10)
	m.tf = Transform3D.IDENTITY


static func _muki(m: Muoto, col: Color, tyhja: bool) -> void:
	var la := K.emali(col)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0, 0.003), Vector2(0.034, 0.003), Vector2(0.036, 0.0), Vector2(0.040, 0.0), Vector2(0.0425, 0.004), Vector2(0.0440, 0.030), Vector2(0.0450, 0.075), Vector2(0.0455, 0.088), Vector2(0.0445, 0.0915), Vector2(0.0425, 0.0915)], la, 40)
	_sisus(m, Vector3.ZERO, [Vector2(0.0425, 0.0915), Vector2(0.0410, 0.0880), Vector2(0.0400, 0.0600), Vector2(0.0385, 0.0120), Vector2(0.0330, 0.0065), Vector2(0.0, 0.0060)], K.emali(Color(0.94, 0.91, 0.84)), 40)
	if not tyhja:  # tiskivettä piripintaan: kahvinporot kelluvat siinä, kunnes ne on harjattu pois
		m.sorvi(Vector3(0, 0.0870, 0), Vector3.UP, [Vector2(0.0411, 0.0), Vector2(0.0414, 0.0032), Vector2(0.0, 0.0034)], Varusteet.kiilto(Color(0.46, 0.55, 0.55), 0.0, 0.06), 40)
	# Korva: litteähkö lenkki.
	var r := []
	for q: Vector3 in Muoto.kaari([Vector3(0.042, 0.072, 0), Vector3(0.060, 0.074, 0), Vector3(0.0735, 0.060, 0), Vector3(0.0735, 0.040, 0), Vector3(0.062, 0.024, 0), Vector3(0.042, 0.020, 0)], 5):
		r.append(q)
	var ren := []
	for i in r.size():
		var ta: Vector3 = ((r[mini(i + 1, r.size() - 1)] as Vector3) - (r[maxi(i - 1, 0)] as Vector3)).normalized()
		var k := 1.0 + 0.35 * pow(absf(2.0 * i / (r.size() - 1) - 1.0), 4.0)
		ren.append(Muoto.soikio(r[i], Vector3(0, 0, 0.0062 * k), ta.cross(Vector3.BACK) * 0.0036 * k, 14, 2.3))
	m.loft(ren, la, true, 60.0)


static func _kattila(m: Muoto, col: Color) -> void:
	var te := Varusteet.kiilto(col.lightened(0.12), 0.8, 0.30)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0, 0.0010), Vector2(0.088, 0.0), Vector2(0.100, 0.0015), Vector2(0.1060, 0.0080), Vector2(0.1085, 0.0200), Vector2(0.1100, 0.0920), Vector2(0.1135, 0.0965), Vector2(0.1145, 0.1000), Vector2(0.1130, 0.1025), Vector2(0.1085, 0.1015)], te, 56)
	_sisus(m, Vector3.ZERO, [Vector2(0.1085, 0.1015), Vector2(0.1070, 0.0960), Vector2(0.1055, 0.0300), Vector2(0.1015, 0.0160), Vector2(0.0920, 0.0110), Vector2(0.0, 0.0105)], Varusteet.kiilto(col, 0.7, 0.42), 56)
	# Kahva: niitattu teräskorvake ja musta bakeliittivarsi (kuten ennen, +X).
	_laatta(m, Vector3(0.020, 0.030, 0.034), Vector3(0.118, 0.088, 0), 0.006, 0.003, te)
	var r := []
	for q: Array in [[0.122, 0.0878, 0.0065, 0.0095], [0.135, 0.0890, 0.0080, 0.0120], [0.180, 0.0900, 0.0075, 0.0135], [0.225, 0.0920, 0.0080, 0.0155], [0.252, 0.0930, 0.0078, 0.0150], [0.261, 0.0932, 0.0040, 0.0090]]:
		r.append(Muoto.soikio(Vector3(q[0], q[1], 0), Vector3(0, 0, q[3]), Vector3(0, q[2], 0), 18, 2.8))
	m.loft(r, K.emali(Color(0.06, 0.06, 0.065)), true, 60.0)
	m.sorvi(Vector3(0.246, 0.0995, 0), Vector3.UP, [Vector2(0.0065, 0.0), Vector2(0.0060, 0.0018), Vector2(0.0040, 0.0016), Vector2(0.0, 0.0002)], te, 14)


## Lian läiskä: epäsäännöllinen matala kumpu, säde 1 (skaalataan pelissä), neljä muotoa.
static func tahra(k: int) -> ArrayMesh:
	var avain := "tahra%d" % k
	if not _astiat.has(avain):
		var m := Muoto.new()
		var r := []
		for q: Array in [[1.0, 0.0], [0.97, 0.05], [0.80, 0.12], [0.45, 0.16], [0.002, 0.165]]:
			var v := PackedVector3Array()
			for i in 26:
				var a := TAU * i / 26.0
				var s := 0.82 + 0.13 * sin(a * 2.0 + k * 1.7) + 0.07 * sin(a * 3.0 + k * 2.9) + 0.045 * sin(a * 7.0 + k)
				v.append(Vector3(cos(a) * s * float(q[0]), float(q[1]) * (1.0 + 0.3 * sin(a * 4.0 + k)), sin(a) * s * float(q[0])))
			r.append(v)
		m.loft(r, null, true, 70.0)
		for i in 5:  # roiskeet läiskän ympärillä
			var a := TAU * i / 5.0 + k * 0.8 + 0.5 * sin(i * 4.1 + k)
			var o := Vector3(cos(a), 0, sin(a)) * (1.02 + 0.13 * sin(i * 2.7 + k))
			var s := 0.07 + 0.045 * sin(i * 5.3 + k * 2.0)
			m.loft([Muoto.soikio(o, Vector3(s, 0, 0), Vector3(0, 0, s), 10), Muoto.soikio(o + Vector3(0, s * 0.5, 0), Vector3(s * 0.6, 0, 0), Vector3(0, 0, s * 0.6), 10)], null, true, 70.0)
		_astiat[avain] = m.verkko()
	return _astiat[avain]


## Tiskiharja rungon kehykseen (pituusakseli +X, kärki -X, harjakset alas): sama punainen harja kuin ennen, mutta valettuna muovina.
static func harja(p: Node3D) -> void:
	var m := Muoto.new()
	var pun := K.emali(Color(0.82, 0.16, 0.14))
	var r := []
	for q: Array in [[-0.0535, 0.012, 0.004, 0.0022], [-0.0520, 0.012, 0.0085, 0.0036], [-0.0460, 0.012, 0.0132, 0.0046], [-0.0360, 0.012, 0.0154, 0.0050], [0.0, 0.0122, 0.0160, 0.0052], [0.0280, 0.0125, 0.0152, 0.0050], [0.0420, 0.0135, 0.0115, 0.0050], [0.0560, 0.0170, 0.0075, 0.0050],
			[0.0750, 0.0235, 0.0062, 0.0050], [0.1100, 0.0360, 0.0066, 0.0048], [0.1500, 0.0500, 0.0082, 0.0046], [0.1900, 0.0620, 0.0092, 0.0046], [0.2150, 0.0668, 0.0086, 0.0042], [0.2280, 0.0680, 0.0060, 0.0036], [0.2320, 0.0682, 0.0025, 0.0020]]:
		r.append(q)
	var ren := []
	for i in r.size():
		var a: Array = r[maxi(i - 1, 0)]
		var b: Array = r[mini(i + 1, r.size() - 1)]
		var ta := Vector3(float(b[0]) - float(a[0]), float(b[1]) - float(a[1]), 0).normalized()
		ren.append(Muoto.soikio(Vector3(r[i][0], r[i][1], 0), Vector3(0, 0, r[i][2]), Vector3(-ta.y, ta.x, 0) * float(r[i][3]), 22, 2.7))
	m.loft(ren, pun, true, 60.0)
	# Yläpinnan ura ja peukalon tuki, ripustuslenkki varren päässä.
	m.tf = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(-0.006, 0.0172, 0))
	_laatta(m, Vector3(0.060, 0.013, 0.0012), Vector3.ZERO, 0.0064, 0.0005, K.emali(Color(0.62, 0.10, 0.09)))
	m.tf = Transform3D.IDENTITY
	for k in 5:
		var x := 0.166 + 0.007 * k
		m.tanko(Vector3(x, 0.0592 + 0.0021 * k, -0.0065), Vector3(x, 0.0592 + 0.0021 * k, 0.0065), 0.0012, pun, -1.0, 6)
	var l := []
	for k in 14:
		var a := TAU * k / 14.0
		l.append(Vector3(0.2375 + cos(a) * 0.0075, 0.0682, sin(a) * 0.0065))
	m.putki(l, 0.0022, pun, 8, 1, true)
	# Harjastupsut: kolme riviä ja kärjen kaari; reunarivit viistävät ulos, kärki eteen, hieman hajalla käytöstä.
	var val := K.pahvi(Color(0.95, 0.95, 0.92))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var tupsut := []
	for rivi in 3:
		for k in 9:
			tupsut.append([Vector3(-0.036 + k * 0.0098, 0.008, (rivi - 1) * 0.0098), Vector3(-0.35 if k == 0 else 0.0, -1.0, (rivi - 1) * 0.34)])
	for k in 5:
		var a := (k - 2) * 0.5
		tupsut.append([Vector3(-0.0425 - cos(a) * 0.004, 0.008, sin(a) * 0.0105), Vector3(-0.48 * cos(a), -1.0, 0.45 * sin(a))])
	for q: Array in tupsut:
		for k in 7:
			var h := Vector3(rng.randf_range(-0.09, 0.09), 0, rng.randf_range(-0.09, 0.09))
			var o: Vector3 = q[0] + h * 0.014
			var s: Vector3 = (q[1] as Vector3) + h * 1.6
			m.tanko(o, o + s.normalized() * rng.randf_range(0.0215, 0.0240), 0.00065, val, 0.0005, 3)
	m.solmu(p, "Tiskiharja")
