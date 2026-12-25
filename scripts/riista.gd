extends RefCounted
## Riistaeläimet metsästykseen (hunt_game.gd): metsäjänis kesäturkissa, riekkokukko, soidinpyrstöinen metso, sepelkyyhky ja
## hirvisonni.
## Vartalo, kaula ja pää ovat yksi kaareva pinta (muoto.gd), värit pistevärejä (elain.gdshader), sulat omia kappaleitaan.
## Eläin on oikean kokoinen (metreinä), katsoo +Z:aan, ja origo on jalkojen alla (kyyhkyllä vartalon keskellä).
## luo(laji) tekee eläimen, liiku(node, laji, tila, t, lento) asettaa jalat, siivet ja pyrstön. Solmut: "Body", jalat
## "Leg0"/"Leg1" (nelijalkaisilla takana "Taka0"/"Taka1", hirvellä alapää "Polvi"), levitetyt siivet "WingL"/"WingR", taittuneet "Supussa", pyrstö "Pyrsto".
## Esikuvat: docs/tekijanoikeudet.md. Kuvat: tools/testit/riista_kuvat.tscn.

const Muoto := preload("res://scripts/muoto.gd")
const VARJO := preload("res://shaders/elain.gdshader")
## Puolileveys maassa makaavalle (kaadettu eläin on kyljellään): vartalo nousee sen verran maasta.
const PUOLI := {"janis": 0.1, "riekko": 0.085, "metso": 0.155, "kyyhky": 0.062, "hirvi": 0.34}

## Kaadetun hirven kaula (V-573): pää kiertyy kaulan ympäri ja painuu maahan, joten alempi sarvi ja leuka lepäävät maan
## pinnalla eivätkä mene sen sisään. Kulmat on laskettu niin, että kumpikin osuu PUOLI-korkeudelle.
const KAULA_KIERTO := deg_to_rad(36.0)
const KAULA_TAIVE := deg_to_rad(8.0)
const KAULA_NAPA := Vector3(0, 1.6, 0.55)

static var _verkot := {}
static var _aineet := {}


static func luo(laji: String) -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	match laji:
		"janis":
			_janis(body)
		"riekko":
			_riekko(body)
			_laske(body, 0.024)
		"metso":
			_metso(body)
			_laske(body, 0.075)
		"kyyhky":
			_kyyhky(body)
		"hirvi":
			_hirvi(body)
	liiku(root, laji, "walk", 0.0, laji == "kyyhky")
	return root


## Linnun vartalo d alemmas (jalat ovat valmiiksi lyhyet).
static func _laske(body: Node3D, d: float) -> void:
	for n: Node3D in body.get_children():
		if not n.name.begins_with("Leg"):
			n.position.y -= d


## Asento: tila = walk | flee | pause | fly | dead, t = eläimen oma aika.
static func liiku(node: Node3D, laji: String, tila: String, t: float, lento: bool) -> void:
	var body: Node3D = node.get_node("Body")
	var menee := tila in ["walk", "flee"] and not lento
	body.position = Vector3.ZERO
	body.rotation = Vector3.ZERO
	if laji == "janis":
		_loikka(body, tila, t)
		return
	if laji == "hirvi":
		_hirven_askel(body, tila, t)
		return
	if tila == "pause":
		body.rotation.x = 0.35 + 0.06 * sin(t * 6.0)  # nokka maata kohti
	for i in 2:
		var leg: Node3D = body.get_node_or_null("Leg%d" % i)
		if leg == null:
			continue
		var r := sin(t * (10.0 if tila == "walk" else 18.0) + i * PI) * 0.5 if menee else 0.0
		leg.rotation.x = 1.15 if lento else r - body.rotation.x  # lennossa jalat vatsan alla taaksepäin
		if tila == "pause":  # lonkka pysyy jalkojen päällä
			var l := leg.position.y
			body.position = Vector3(0, l * (1.0 - cos(body.rotation.x)), -l * sin(body.rotation.x))
	var supussa: Node3D = body.get_node_or_null("Supussa")
	if supussa != null:
		supussa.visible = not lento
	for w: String in ["WingL", "WingR"]:
		var siipi: Node3D = body.get_node_or_null(w)
		if siipi == null:
			continue
		siipi.visible = lento
		var s := -1.0 if w == "WingL" else 1.0
		var tahti := 18.0
		siipi.rotation.z = s * (0.12 + sin(t * tahti) * 0.75)
		(siipi.get_node("Karki") as Node3D).rotation.z = s * (sin(t * tahti - 0.9) * 0.5)
	# Viuhka pystyssä vain maassa. Lennossa pyrstö on vaakana, kaadetulla supussa.
	var pyrsto: Node3D = body.get_node_or_null("Pyrsto")
	if pyrsto != null:
		var alhaalla := lento or tila == "dead"
		pyrsto.rotation.x = deg_to_rad(-78.0) if laji == "metso" and alhaalla else 0.0
		pyrsto.scale.x = 0.4 if tila == "dead" else 0.7 if laji == "metso" and lento else 1.0


## Jänis loikkii: takajalat ponnistavat, etujalat kurottavat eteen ja ottavat maan ensin vastaan.
static func _loikka(body: Node3D, tila: String, t: float) -> void:
	var etu := 0.0
	var taka := 0.0
	var ilma := 0.0
	if tila in ["walk", "flee"]:
		var v := fposmod(t * (7.0 if tila == "walk" else 12.0), PI)
		var k := 0.55 if tila == "walk" else 1.0
		ilma = sin(v) * (0.08 if tila == "walk" else 0.22)
		body.rotation.x = -0.2 * cos(v) * k
		etu = (0.35 - 1.35 * sin(v)) * k
		taka = (-0.3 + 1.35 * sin(v)) * k
	elif tila == "pause":
		body.rotation.x = 0.05 + 0.02 * sin(t * 6.0)
		etu = -body.rotation.x
		taka = -body.rotation.x
	for i in 2:
		(body.get_node("Leg%d" % i) as Node3D).rotation.x = etu
		(body.get_node("Taka%d" % i) as Node3D).rotation.x = taka
	# Alin käpälä maahan asti: vartalon kallistus ja jalan kulma siirtävät sitä.
	var alin := INF
	for q: Array in [["Leg0", Vector2(0.0, -0.187), Vector2(0.056, -0.187)], ["Taka0", Vector2(-0.05, -0.19), Vector2(0.09, -0.197)]]:
		var leg: Node3D = body.get_node(q[0])
		for p: Vector2 in [q[1], q[2]]:
			alin = minf(alin, (body.basis * (leg.position + leg.basis * Vector3(0, p.y, p.x))).y)
	body.position.y = ilma - alin


# --- Pinnat -------------------------------------------------------------------------

static func _turkki(karva := 1.0, ruutu := 0.022, mitta := 1.0) -> ShaderMaterial:
	var avain := "e/%.2f/%.3f/%.2f" % [karva, ruutu, mitta]
	if not _aineet.has(avain):
		var m := ShaderMaterial.new()
		m.shader = VARJO
		m.set_shader_parameter("karva", karva)
		m.set_shader_parameter("ruutu", ruutu)
		m.set_shader_parameter("mitta", mitta)
		_aineet[avain] = m
	return _aineet[avain]


static func _kiilto(vari: Color, karheus := 0.35) -> StandardMaterial3D:
	var avain := "k/%s/%.2f" % [vari.to_html(), karheus]
	if not _aineet.has(avain):
		var m := StandardMaterial3D.new()
		m.albedo_color = vari
		m.roughness = karheus
		_aineet[avain] = m
	return _aineet[avain]


## Osa omana verkkonaan (välimuistissa): tee(Muoto) lisää kappaleet, vari(piste, normaali) antaa turkin pistevärin.
## pysty = karvan suunta: luku tai Callable(piste) -> 0 (vaakaan) .. 1 (pystyyn).
static func _osa(parent: Node3D, avain: String, tee: Callable, vari := Callable(), pysty: Variant = 0.0) -> MeshInstance3D:
	if not _verkot.has(avain):
		var m := Muoto.new()
		tee.call(m)
		var raaka: ArrayMesh = m.verkko()
		var am := ArrayMesh.new()
		for i in raaka.get_surface_count():
			var mat := raaka.surface_get_material(i)
			var a := raaka.surface_get_arrays(i)
			if mat is ShaderMaterial and vari.is_valid():
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
				var c := PackedColorArray()
				var u := PackedVector2Array()
				c.resize(v.size())
				u.resize(v.size())
				for k in v.size():
					c[k] = vari.call(v[k], n[k])
					u[k] = Vector2(pysty.call(v[k]) if pysty is Callable else pysty, 0)
				a[Mesh.ARRAY_COLOR] = c
				a[Mesh.ARRAY_TEX_UV2] = u
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			am.surface_set_material(am.get_surface_count() - 1, mat)
		_verkot[avain] = am
	var mi := MeshInstance3D.new()
	mi.mesh = _verkot[avain]
	parent.add_child(mi)
	return mi


## Kaadetun eläimen asento: k 0..1 kellahtaa kyljelleen ja jää maan pinnalle, ei puoliksi maan sisään. Hirvellä kaula kääntyy.
static func kaada(node: Node3D, laji: String, k: float) -> void:
	node.rotation.z = k * PI / 2.0
	var body: Node3D = node.get_node("Body")
	body.position.x = PUOLI[laji] * k
	if laji == "hirvi":
		for mi in body.get_children():
			if mi is MeshInstance3D and (mi as MeshInstance3D).get_blend_shape_count() > 0:
				(mi as MeshInstance3D).set_blend_shape_value(0, k)


## Verkko, jossa on muotoavain "kaatunut": kaula kierrettynä ja taivutettuna. Pään osat (sarvet, korvat) liikkuvat jäykkinä.
static func _kaulan_taive(avain: String, mi: MeshInstance3D, jaykka: bool) -> void:
	var vanha: ArrayMesh = _verkot[avain]
	if vanha.get_blend_shape_count() == 0:
		var am := ArrayMesh.new()
		am.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
		am.add_blend_shape("kaatunut")
		for i in vanha.get_surface_count():
			var a := vanha.surface_get_arrays(i)
			var v: PackedVector3Array = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
			var n: PackedVector3Array = (a[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
			for k in v.size():
				var w := 1.0 if jaykka else smoothstep(0.5, 1.02, v[k].z)
				var b := Basis(Vector3.UP, -KAULA_TAIVE * w) * Basis(Vector3.BACK, -KAULA_KIERTO * w)
				v[k] = KAULA_NAPA + b * (v[k] - KAULA_NAPA)
				n[k] = b * n[k]
			var muoto := []
			muoto.resize(Mesh.ARRAY_MAX)
			muoto[Mesh.ARRAY_VERTEX] = v
			muoto[Mesh.ARRAY_NORMAL] = n
			if a[Mesh.ARRAY_TANGENT] != null:
				muoto[Mesh.ARRAY_TANGENT] = a[Mesh.ARRAY_TANGENT]
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [muoto])
			am.surface_set_material(i, vanha.surface_get_material(i))
		_verkot[avain] = am
	mi.mesh = _verkot[avain]


## Selkälinja tiheäksi: pisteet [z, y, puolileveys, ylös, alas], Catmull-Rom jokaiselle luvulle.
static func _tihea(pts: Array, sub := 4) -> Array:
	var out := []
	for i in pts.size() - 1:
		var a: Array = pts[maxi(i - 1, 0)]
		var b: Array = pts[i]
		var c: Array = pts[i + 1]
		var d: Array = pts[mini(i + 2, pts.size() - 1)]
		for k in sub:
			var t := float(k) / sub
			var q := []
			for j in 5:
				q.append(cubic_interpolate(b[j], c[j], a[j], d[j], t))
			out.append(q)
	out.append(pts[-1])
	return out


## Yhtenäinen kappale selkälinjan mukaan. Poikkileikkaus on kohtisuorassa linjaan: "ylös" on selän ja niskan puoli.
static func _ruumis(m: Muoto, pts: Array, mat: Material, n := 22, x := 0.0) -> void:
	var q := _tihea(pts)
	var r := []
	for i in q.size():
		var e: Array = q[maxi(i - 1, 0)]
		var j: Array = q[mini(i + 1, q.size() - 1)]
		var t := Vector2(float(j[0]) - float(e[0]), float(j[1]) - float(e[1])).normalized()
		var ylos := Vector3(0, t.x, -t.y)
		var o: Array = q[i]
		r.append(Muoto.soikio(Vector3(x, o[1], o[0]), Vector3(maxf(o[2], 0.001), 0, 0), ylos * maxf(o[3], 0.001), n, 2.0,
			-ylos * maxf(o[4], 0.001)))
	m.loft(r, mat)


## Kyljen x-pinta kohdassa (z, y) selkälinjan vaakasuoralla osalla (taittuneen siiven pohja).
static func _kylki(q: Array, z: float, y: float) -> float:
	for i in q.size() - 1:
		var a: Array = q[i]
		var b: Array = q[i + 1]
		if z >= a[0] and z <= b[0]:
			var t := (z - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.0001)
			var dy := y - lerpf(a[1], b[1], t)
			var h := lerpf(a[3], b[3], t) if dy >= 0.0 else lerpf(a[4], b[4], t)
			return lerpf(a[2], b[2], t) * sqrt(maxf(1.0 - dy * dy / (h * h), 0.0))
	return 0.0


## Sulka: ohut, kärjestä pyöreä lehti tyvestä a suuntaan d (pituus mukana). y = sulan pinnan normaali.
static func _sulka(m: Muoto, a: Vector3, d: Vector3, y: Vector3, lev: float, mat: Material, kaareva := 0.0) -> void:
	var x := d.normalized().cross(y).normalized()
	var yy := x.cross(d.normalized())
	var r := []
	for s: Array in [[0.0, 0.3], [0.2, 0.72], [0.45, 0.95], [0.7, 1.0], [0.86, 0.88], [0.95, 0.6], [1.0, 0.15]]:
		var t: float = s[0]
		var w: float = lev * float(s[1])
		r.append(Muoto.soikio(a + d * t - yy * kaareva * t * t, x * w, yy * 0.0016, 6, 2.0))
	m.loft(r, mat)


static func _silma(m: Muoto, p: Vector3, r: float, vari: Color, s: float) -> void:
	m.sorvi(p - Vector3(s * r * 0.9, 0, 0), Vector3(s, 0, 0), [Vector2(0, 0), Vector2(r * 0.8, r * 0.4), Vector2(r, r * 0.9),
		Vector2(r * 0.8, r * 1.5), Vector2(r * 0.45, r * 1.78)], _kiilto(vari, 0.15), 12)
	m.sorvi(p + Vector3(s * r * 0.84, 0, 0), Vector3(s, 0, 0), [Vector2(r * 0.52, 0), Vector2(r * 0.3, r * 0.14), Vector2(0, r * 0.18)],
		_kiilto(Color(0.02, 0.02, 0.02), 0.08), 10)


static func _sotku(p: Vector3) -> float:
	return fposmod(sin(p.x * 311.0 + p.y * 173.0 + p.z * 97.0) * 437.5, 1.0)


# --- Metsäjänis ---------------------------------------------------------------------

const JANIS := [[-0.28, 0.172, 0.004, 0.004, 0.004], [-0.269, 0.176, 0.056, 0.068, 0.066], [-0.222, 0.19, 0.088, 0.112, 0.112],
	[-0.135, 0.2, 0.1, 0.138, 0.124], [-0.045, 0.2, 0.096, 0.132, 0.12], [0.035, 0.21, 0.085, 0.112, 0.116], [0.092, 0.242, 0.072, 0.088, 0.108],
	[0.13, 0.292, 0.06, 0.066, 0.083], [0.157, 0.34, 0.053, 0.053, 0.062], [0.194, 0.372, 0.053, 0.053, 0.055], [0.235, 0.373, 0.0485, 0.047, 0.053],
	[0.27, 0.358, 0.04, 0.035, 0.044], [0.296, 0.345, 0.029, 0.024, 0.03], [0.311, 0.337, 0.007, 0.007, 0.007]]
const JANIS_SILMA := Vector3(0.0465, 0.385, 0.226)


static func _janis_vari(p: Vector3, n: Vector3) -> Color:
	var selka := Color(0.44, 0.36, 0.27)
	var kylki := Color(0.56, 0.49, 0.4)
	var vatsa := Color(0.9, 0.88, 0.83)
	var c := kylki.lerp(selka, smoothstep(0.1, 0.8, n.y))
	if p.z < 0.14 or p.y < 0.28:
		c = c.lerp(vatsa, smoothstep(-0.5, -0.88, n.y))
		c = c.lerp(Color(0.62, 0.6, 0.56), 0.5 * smoothstep(-0.12, -0.24, p.z))  # takapuoli harmaampi
	else:
		c = c.lerp(Color(0.5, 0.38, 0.25), 0.6 * smoothstep(0.14, 0.23, p.z))  # pää ruskeampi
		c = c.lerp(vatsa, smoothstep(-0.55, -0.9, n.y) * smoothstep(0.18, 0.22, p.z))  # leuka
		var silma := Vector3(signf(p.x) * JANIS_SILMA.x, JANIS_SILMA.y, JANIS_SILMA.z)
		c = c.lerp(Color(0.8, 0.74, 0.62), 0.8 * smoothstep(0.026, 0.013, p.distance_to(silma)))
		c = c.lerp(Color(0.72, 0.66, 0.56), 0.6 * smoothstep(0.26, 0.29, p.z))
	return c


static func _janis(body: Node3D) -> void:
	var t := _turkki()
	_osa(body, "janis/runko", func(m: Muoto) -> void:
		_ruumis(m, JANIS, t)
		# Nenä ja viikset.
		m.sorvi(Vector3(0, 0.3395, 0.3045), Vector3(0, 0.25, 1), [Vector2(0.0085, 0), Vector2(0.0085, 0.004), Vector2(0.006, 0.0085), Vector2(0, 0.0105)], _kiilto(Color(0.3, 0.19, 0.16), 0.6), 12)
		for k in 8:
			var s := -1.0 if k < 4 else 1.0
			var a := Vector3(s * 0.02, 0.342 - 0.004 * (k % 2), 0.29)
			m.putki([a, a + Vector3(s * 0.035, 0.006 - 0.007 * (k % 4), -0.004), a + Vector3(s * 0.065, 0.002 - 0.014 * (k % 4), -0.018)],
				0.0005, _kiilto(Color(0.9, 0.88, 0.84), 0.7), 4, 3)
		for s: float in [-1.0, 1.0]:
			_silma(m, Vector3(s * (JANIS_SILMA.x - 0.0015), JANIS_SILMA.y, JANIS_SILMA.z), 0.0098, Color(0.34, 0.18, 0.07), s), _janis_vari,
		func(p: Vector3) -> float: return smoothstep(0.06, 0.11, p.z) * smoothstep(0.2, 0.17, p.z))
	# Häntä: valkoinen tupsu.
	_osa(body, "janis/hanta", func(m: Muoto) -> void:
		_ruumis(m, [[-0.312, 0.232, 0.004, 0.004, 0.004], [-0.308, 0.228, 0.018, 0.017, 0.017], [-0.292, 0.213, 0.027, 0.024, 0.025],
			[-0.266, 0.192, 0.021, 0.019, 0.019], [-0.25, 0.182, 0.01, 0.01, 0.01]], t, 14),
		func(p: Vector3, _n: Vector3) -> Color: return Color(0.97, 0.96, 0.93).darkened(0.08 * _sotku(p)))
	for s: float in [-1.0, 1.0]:
		_osa(body, "janis/korva%d" % int(s), func(m: Muoto) -> void:
			_korva(m, Vector3(s * 0.024, 0.41, 0.182), Vector3(s * 0.034, 0.148, -0.045), Vector3(s * 0.45, 0, 1), 0.0225, t),
			func(p: Vector3, n: Vector3) -> Color:
				var k := smoothstep(0.516, 0.53, p.y)  # musta kärki
				var c := Color(0.5, 0.4, 0.29).lerp(Color(0.78, 0.68, 0.58), smoothstep(0.1, 0.6, n.z))
				return c.lerp(Color(0.06, 0.05, 0.045), k), 1.0)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var etu := Node3D.new()
		etu.name = "Leg%d" % i
		etu.position = Vector3(s * 0.047, 0.187, 0.07)
		body.add_child(etu)
		_osa(etu, "janis/etu", func(m: Muoto) -> void:
			_ruumis(m, [[-0.005, 0.04, 0.012, 0.02, 0.02], [-0.008, 0.01, 0.028, 0.042, 0.038], [-0.012, -0.045, 0.0235, 0.028, 0.027],
				[-0.004, -0.088, 0.0155, 0.0155, 0.0155], [0.004, -0.13, 0.0135, 0.013, 0.013], [0.006, -0.16, 0.0145, 0.014, 0.0135],
				[0.02, -0.175, 0.016, 0.014, 0.0135], [0.044, -0.179, 0.0145, 0.011, 0.0105], [0.057, -0.182, 0.005, 0.005, 0.005]], t, 14),
			func(p: Vector3, n: Vector3) -> Color:
				return Color(0.55, 0.45, 0.34).lerp(Color(0.84, 0.8, 0.73), clampf(smoothstep(-0.04, -0.17, p.y) * 0.75 + 0.25 * -n.z, 0.0, 1.0)), 1.0)
		var taka := Node3D.new()
		taka.name = "Taka%d" % i
		taka.position = Vector3(s * 0.066, 0.2, -0.16)
		body.add_child(taka)
		_osa(taka, "janis/taka%d" % i, func(m: Muoto) -> void:
			# Reisi lonkasta polveen, sääri taakse kintereeseen ja pitkä käpälä maassa.
			_ruumis(m, [[-0.055, 0.05, 0.006, 0.02, 0.02], [-0.04, 0.034, 0.032, 0.07, 0.06], [0.0, -0.005, 0.041, 0.092, 0.075],
				[0.045, -0.055, 0.037, 0.066, 0.06], [0.078, -0.092, 0.025, 0.032, 0.034], [0.09, -0.107, 0.008, 0.01, 0.01]], t, 18)
			_ruumis(m, [[0.076, -0.078, 0.012, 0.016, 0.016], [0.05, -0.098, 0.021, 0.026, 0.026], [0.005, -0.13, 0.0165, 0.018, 0.018],
				[-0.035, -0.157, 0.0125, 0.012, 0.012], [-0.05, -0.168, 0.006, 0.006, 0.006]], t, 14)
			_ruumis(m, [[-0.056, -0.166, 0.006, 0.006, 0.006], [-0.046, -0.174, 0.0135, 0.0135, 0.0125], [-0.01, -0.183, 0.0145, 0.013, 0.012],
				[0.04, -0.187, 0.016, 0.0125, 0.0115], [0.078, -0.189, 0.0155, 0.011, 0.0105], [0.094, -0.192, 0.005, 0.005, 0.005]], t, 14),
			func(p: Vector3, n: Vector3) -> Color:
				var c := Color(0.54, 0.47, 0.38).lerp(Color(0.44, 0.36, 0.27), smoothstep(0.2, 0.9, n.y) * smoothstep(-0.06, 0.0, p.y))
				return c.lerp(Color(0.85, 0.81, 0.74), smoothstep(-0.1, -0.18, p.y) * 0.85),
			func(p: Vector3) -> float: return smoothstep(-0.02, -0.08, p.y) * smoothstep(-0.18, -0.16, p.y))


## Korva: kouru tyvestä a suuntaan d, lev = puolileveys. Aukko on suuntaan eteen.
static func _korva(m: Muoto, a: Vector3, d: Vector3, eteen: Vector3, lev: float, mat: Material) -> void:
	var x := d.normalized().cross(eteen).normalized()
	var z := x.cross(d.normalized()).normalized()
	if z.dot(eteen) < 0.0:
		z = -z
	var r := []
	for e: Array in [[-0.03, 0.4], [0.0, 0.62], [0.2, 0.85], [0.45, 1.0], [0.7, 0.86], [0.88, 0.55], [0.97, 0.25], [1.0, 0.06]]:
		var w: float = lev * float(e[1])
		r.append(Muoto.soikio(a + d * float(e[0]), x * w, z * -w * 0.62, 16, 2.0, z * -w * 0.34 if float(e[0]) > 0.05 else z * w * 0.3))
	m.loft(r, mat)


# --- Karhunpää seinällä ----------------------------------------------------------------

## Täytetty karhunpää kilpeen (z = 0 kilven pinta, kuono +Z, n. 0,55 m): kaula, pyöreä otsa, vaalea kuono, korvat, silmät ja raollaan oleva kita.
static func karhunpaa(parent: Node3D) -> Node3D:
	var n := Node3D.new()
	n.name = "Karhunpaa"
	parent.add_child(n)
	var t := _turkki(1.3)
	var ruskea := func(p: Vector3, nn: Vector3) -> Color:
		var c := Color(0.25, 0.15, 0.085).lerp(Color(0.36, 0.23, 0.13), smoothstep(-0.2, 0.9, nn.y))
		c = c.lerp(Color(0.52, 0.38, 0.24), smoothstep(0.33, 0.42, p.z))  # vaalea kuono
		return c.lerp(Color(0.12, 0.08, 0.06), smoothstep(0.05, 0.02, Vector2(absf(p.x) - 0.088, p.y - 0.085).length()) * smoothstep(0.24, 0.28, p.z))
	_osa(n, "karhu/paa", func(m: Muoto) -> void:
		_ruumis(m, [[0.0, -0.03, 0.2, 0.2, 0.24], [0.08, -0.01, 0.2, 0.19, 0.22], [0.16, 0.03, 0.185, 0.155, 0.19], [0.23, 0.055, 0.165, 0.125, 0.165],
			[0.29, 0.055, 0.135, 0.095, 0.14], [0.345, 0.03, 0.095, 0.075, 0.09], [0.41, 0.01, 0.072, 0.062, 0.055], [0.48, 0.0, 0.064, 0.052, 0.045],
			[0.525, -0.004, 0.05, 0.042, 0.036], [0.545, -0.006, 0.02, 0.02, 0.018], [0.548, -0.006, 0.002, 0.002, 0.002]], t, 26)
		for s: float in [-1.0, 1.0]:
			_silma(m, Vector3(s * 0.092, 0.088, 0.288), 0.014, Color(0.16, 0.08, 0.03), s), ruskea)
	# Alaleuka raollaan ja punertava kita hampaineen.
	_osa(n, "karhu/leuka", func(m: Muoto) -> void:
		_ruumis(m, [[0.24, -0.105, 0.085, 0.03, 0.05], [0.33, -0.115, 0.066, 0.022, 0.04], [0.41, -0.112, 0.05, 0.016, 0.03], [0.465, -0.104, 0.036, 0.012, 0.022],
			[0.482, -0.1, 0.004, 0.003, 0.003]], t, 18), ruskea)
	_osa(n, "karhu/kita", func(m: Muoto) -> void:
		var suu := _kiilto(Color(0.32, 0.1, 0.09), 0.45)
		var luu := _kiilto(Color(0.88, 0.83, 0.68), 0.35)
		_ruumis(m, [[0.26, -0.07, 0.06, 0.03, 0.035], [0.36, -0.07, 0.05, 0.028, 0.03], [0.45, -0.07, 0.034, 0.02, 0.022], [0.46, -0.07, 0.003, 0.003, 0.003]], suu, 14)
		m.sorvi(Vector3(0, 0.012, 0.525), Vector3(0, 0.15, 1), [Vector2(0.036, 0), Vector2(0.034, 0.014), Vector2(0.022, 0.026), Vector2(0, 0.03)], _kiilto(Color(0.03, 0.025, 0.025), 0.2), 16)
		for s: float in [-1.0, 1.0]:
			m.tanko(Vector3(s * 0.036, -0.04, 0.485), Vector3(s * 0.037, -0.085, 0.492), 0.009, luu, 0.001, 8)
			m.tanko(Vector3(s * 0.028, -0.1, 0.455), Vector3(s * 0.029, -0.062, 0.466), 0.008, luu, 0.001, 8)
			for i in 3:
				m.tanko(Vector3(s * (0.05 + i * 0.006), -0.045, 0.44 - i * 0.035), Vector3(s * (0.05 + i * 0.006), -0.066, 0.44 - i * 0.035), 0.007, luu, 0.003, 6))
	for s: float in [-1.0, 1.0]:
		_osa(n, "karhu/korva%d" % int(s), func(m: Muoto) -> void:
			_korva(m, Vector3(s * 0.125, 0.155, 0.15), Vector3(s * 0.045, 0.085, -0.005), Vector3(s * 0.3, 0, 1), 0.052, t),
			func(_p: Vector3, nn: Vector3) -> Color: return Color(0.27, 0.165, 0.09).lerp(Color(0.13, 0.085, 0.06), smoothstep(0.2, 0.7, nn.z)), 1.0)
	return n


# --- Linnut -------------------------------------------------------------------------

## Jalka: höyhenpeitteinen reisi ja nilkka, kolme varvasta eteen ja yksi taakse. h = lonkan korkeus.
static func _linnun_jalat(body: Node3D, laji: String, x: float, z: float, h: float, r: float, hoyhen: Color, varvas: Color, pituus: float, vr: float) -> void:
	for i in 2:
		var leg := Node3D.new()
		leg.name = "Leg%d" % i
		leg.position = Vector3((i * 2 - 1) * x, h, z)
		body.add_child(leg)
		var t := _turkki()
		_osa(leg, laji + "/jalka", func(m: Muoto) -> void:
			_ruumis(m, [[-0.01, r * 0.9, r * 0.6, r, r], [-0.004, 0.0, r, r * 1.35, r * 1.2], [0.0, -h * 0.3, r * 0.75, r * 0.95, r * 0.85],
				[-r * 0.3, -h * 0.55, r * 0.4, r * 0.45, r * 0.45], [0.0, -h * 0.85, r * 0.34, r * 0.36, r * 0.36], [0.002, -h + vr, r * 0.3, r * 0.3, r * 0.3]], t, 12)
			var iho: Material = t if varvas == hoyhen else _kiilto(varvas, 0.7)
			for k: float in [-0.5, 0.0, 0.5, PI]:
				var l := pituus * (0.5 if k == PI else 1.0)
				var d := Vector3(sin(k), 0, cos(k))
				m.putki([Vector3(0, -h + vr * 1.5, 0), Vector3(0, -h + vr * 1.3, 0) + d * l * 0.4, Vector3(0, -h + vr, 0) + d * l * 0.85,
					Vector3(0, -h + vr * 0.35, 0) + d * l], func(u: float) -> float: return vr * (1.0 - 0.65 * u * u), iho, 8, 4),
			func(p: Vector3, _n: Vector3) -> Color: return hoyhen.darkened(0.1 * _sotku(p)))


## Taittunut siipi vartalon kylkeen: q = tiheä selkälinja, siipi = [[z, yläreuna, alareuna], ...] edestä taakse, paksuus.
## Kärjessä käsisulkia pinossa.
static func _supussa(body: Node3D, laji: String, linja: Array, siipi: Array, paksuus: float, vari: Callable, sulat: Array, mat: Material) -> void:
	var solmu := Node3D.new()
	solmu.name = "Supussa"
	body.add_child(solmu)
	for s: float in [-1.0, 1.0]:
		_osa(solmu, laji + "/supussa%d" % int(s), func(m: Muoto) -> void:
			var q := _tihea(linja, 6)
			var e := []
			for a: Array in siipi:
				e.append([a[0], a[1], a[2], 0.0, 0.0])
			var tih := _tihea(e, 5)
			var r := []
			for i in tih.size():
				var o: Array = tih[i]
				var u := float(i) / (tih.size() - 1)
				var ulko := PackedVector3Array()
				var sisa := PackedVector3Array()
				for k in 11:
					var v := float(k) / 10.0
					var y := lerpf(o[1], o[2], v)
					var x := _kylki(q, o[0], y)
					var w := paksuus * sqrt(maxf(sin(v * PI), 0.0)) * minf(1.0, 0.35 + 3.5 * u) + 0.001
					ulko.append(Vector3(s * (x + w), y, o[0]))
					if k > 0 and k < 10:
						sisa.append(Vector3(s * (x - 0.004), y, o[0]))
				sisa.reverse()
				ulko.append_array(sisa)
				r.append(ulko)
			m.loft(r, mat, true, 60.0)
			for f: Array in sulat:
				var a: Vector3 = f[0]
				var d: Vector3 = f[1]
				_sulka(m, Vector3(s * a.x, a.y, a.z), Vector3(s * d.x, d.y, d.z), Vector3(s, 0.35, 0), f[2], mat), vari)


## Levitetty siipi: käsivarsi (kaareva levy) ja kyynärsulat solmussa WingL/R, käsisulat kärkisolmussa "Karki".
static func _siivet(body: Node3D, laji: String, olka: Vector3, vali: float, janne: float, mat: Material, vari: Callable, karki: Callable) -> void:
	for s: float in [-1.0, 1.0]:
		var siipi := Node3D.new()
		siipi.name = "WingL" if s < 0.0 else "WingR"
		siipi.position = Vector3(s * olka.x, olka.y, olka.z)
		body.add_child(siipi)
		var puoli := vali * 0.5
		_osa(siipi, laji + "/kasivarsi%d" % int(s), func(m: Muoto) -> void:
			var r := []
			for u: float in [-0.12, 0.0, 0.25, 0.5, 0.75, 1.0, 1.06]:
				var c := janne * (0.62 if u < 1.05 else 0.4) * (0.75 if u < 0.0 else 1.0)
				var eteen := janne * (0.1 + 0.16 * sin(clampf(u, 0.0, 1.0) * PI * 0.8))
				r.append(_profiili(Vector3(s * puoli * u, 0.0, eteen), c, janne * 0.055))
			m.loft(r, mat, true, 60.0)
			for k in 9:
				var u := (k + 0.3) / 9.0
				_sulka(m, Vector3(s * puoli * u, -0.002 - 0.0007 * k, -janne * 0.1), Vector3(s * janne * 0.06, -0.006, -janne * (0.62 - 0.05 * u)),
					Vector3.UP, puoli * 0.105, mat), vari)
		var kasi := Node3D.new()
		kasi.name = "Karki"
		kasi.position = Vector3(s * puoli, 0, 0)
		siipi.add_child(kasi)
		_osa(kasi, laji + "/kasi%d" % int(s), func(m: Muoto) -> void:
			var r := []
			for e: Array in [[0.0, 0.62, 0.2], [0.18, 0.55, 0.19], [0.36, 0.4, 0.13], [0.5, 0.2, 0.05], [0.54, 0.06, 0.0]]:
				r.append(_profiili(Vector3(s * puoli * float(e[0]), 0.0, janne * float(e[2])), janne * float(e[1]), janne * 0.045))
			m.loft(r, mat, true, 60.0)
			for k in 10:  # käsisulat viuhkana: sisin taakse, uloin melkein sivulle
				var u := k / 9.0
				var kulma := deg_to_rad(lerpf(8.0, 74.0, pow(u, 0.9)))
				var l := lerpf(janne * 0.62, puoli * 0.78, sin(u * PI * 0.72))
				_sulka(m, Vector3(s * puoli * (0.04 + 0.36 * u), -0.002 - 0.0007 * k, janne * lerpf(-0.1, 0.06, u)),
					Vector3(s * sin(kulma), 0, -cos(kulma)) * l, Vector3.UP, puoli * 0.075, mat, -0.02 * l), karki)


## Siiven poikkileikkaus: etureuna z:ssä, janne c taaksepäin, yläpinta kupera.
static func _profiili(e: Vector3, c: float, h: float) -> PackedVector3Array:
	var o := PackedVector3Array()
	for k in 9:
		var t := k / 8.0
		o.append(e + Vector3(0, h * sqrt(t) * (1.0 - t) * 2.2, -c * t))
	for k in range(7, 0, -1):
		var t := k / 8.0
		o.append(e + Vector3(0, h * sqrt(t) * (1.0 - t) * 0.7 - 0.0015, -c * t))
	return o


## Kaareva nokka: tyvestä a kärkeen, säde tyvessä r. Kärki koukistuu alas.
static func _nokka(m: Muoto, a: Vector3, pituus: float, r: float, koukku: float, vari: Color) -> void:
	var mat := _kiilto(vari, 0.4)
	m.putki([a - Vector3(0, 0, r), a, a + Vector3(0, -koukku * 0.25, pituus * 0.55), a + Vector3(0, -koukku, pituus)],
		func(u: float) -> float: return maxf(r * (1.0 - 0.85 * u * u), 0.0008), mat, 12, 5)
	m.putki([a + Vector3(0, -r * 0.75, -r), a + Vector3(0, -r * 0.8, 0), a + Vector3(0, -r * 0.7 - koukku * 0.2, pituus * 0.7)],
		func(u: float) -> float: return maxf(r * 0.55 * (1.0 - 0.75 * u), 0.0007), mat, 10, 4)


## Heltta: punainen nystyinen kaari silmän yllä.
static func _heltta(m: Muoto, silma: Vector3, r: float, s: float) -> void:
	var pts := []
	for k in 7:
		var a := deg_to_rad(lerpf(165.0, 15.0, k / 6.0))
		pts.append(silma + Vector3(s * -r * 0.12, sin(a) * r, cos(a) * r * 1.35))
	m.putki(pts, func(u: float) -> float: return r * 0.42 * sin(clampf(u * 0.9 + 0.05, 0.0, 1.0) * PI) + 0.0008, _kiilto(Color(0.82, 0.07, 0.04), 0.6), 8, 3)


# --- Riekko -------------------------------------------------------------------------

const RIEKKO := [[-0.172, 0.192, 0.004, 0.004, 0.004], [-0.155, 0.192, 0.03, 0.02, 0.022], [-0.105, 0.193, 0.062, 0.05, 0.055],
	[-0.03, 0.192, 0.082, 0.074, 0.08], [0.04, 0.202, 0.08, 0.074, 0.08], [0.092, 0.234, 0.062, 0.06, 0.064], [0.118, 0.278, 0.042, 0.042, 0.047],
	[0.128, 0.318, 0.0335, 0.034, 0.034], [0.146, 0.349, 0.0315, 0.0325, 0.0305], [0.172, 0.359, 0.0265, 0.0245, 0.024], [0.192, 0.354, 0.014, 0.013, 0.014],
	[0.199, 0.352, 0.004, 0.004, 0.004]]


static func _riekko(body: Node3D) -> void:
	var t := _turkki(0.8, 0.017)
	var ruskea := Color(0.47, 0.2, 0.09)
	var valko := Color(0.95, 0.94, 0.9)
	_osa(body, "riekko/runko", func(m: Muoto) -> void:
		_ruumis(m, RIEKKO, t)
		_nokka(m, Vector3(0, 0.3535, 0.191), 0.02, 0.0085, 0.008, Color(0.08, 0.07, 0.07))
		for s: float in [-1.0, 1.0]:
			_silma(m, Vector3(s * 0.0268, 0.3605, 0.167), 0.0052, Color(0.12, 0.07, 0.04), s)
			_heltta(m, Vector3(s * 0.0262, 0.3625, 0.166), 0.0125, s),
		func(p: Vector3, n: Vector3) -> Color:
			# Kaula ja rinta punaruskeat rosoisella reunalla, selkä ruskeankirjava, vatsa valkoinen.
			var raja := 0.232 - 0.03 * smoothstep(0.02, -0.12, p.z) + 0.012 * (_sotku(Vector3(roundf(p.x * 90.0), roundf(p.z * 60.0), 0)) - 0.5)
			var c := valko
			var yla := smoothstep(raja - 0.008, raja + 0.008, p.y)
			var selka := Color(0.42, 0.25, 0.13)
			c = c.lerp(ruskea if p.z > 0.05 else selka, yla)
			c.a = lerpf(1.0, 0.15, yla * smoothstep(0.1, 0.02, p.z))
			if p.z > 0.13 and p.y > 0.33:
				c = c.darkened(0.1)
				var silma := Vector3(signf(p.x) * 0.028, 0.3605, 0.167)
				c = c.lerp(valko, 0.75 * smoothstep(0.011, 0.007, p.distance_to(silma)))  # vaalea silmärengas
			if n.y < -0.8 and p.z < 0.1:
				c = valko
			return c)
	_supussa(body, "riekko", RIEKKO, [[0.09, 0.243, 0.205], [0.06, 0.252, 0.168], [0.0, 0.252, 0.15], [-0.07, 0.235, 0.158], [-0.13, 0.212, 0.178],
		[-0.158, 0.198, 0.19]], 0.0075,
		func(p: Vector3, _n: Vector3) -> Color:
			var c := valko.lerp(Color(0.44, 0.27, 0.14), smoothstep(0.222, 0.234, p.y + 0.012 * _sotku(Vector3(roundf(p.z * 70.0), 0, 0))))
			c.a = lerpf(0.75, 0.15, smoothstep(0.222, 0.234, p.y))
			return c,
		[[Vector3(0.05, 0.2, -0.1), Vector3(-0.02, -0.008, -0.085), 0.013], [Vector3(0.054, 0.193, -0.095), Vector3(-0.022, -0.006, -0.075), 0.013],
			[Vector3(0.056, 0.186, -0.09), Vector3(-0.022, -0.002, -0.065), 0.012]], t)
	var pyrsto := _turkki(0.5, 0.03)
	_osa(body, "riekko/pyrsto", func(m: Muoto) -> void:
		for k in 11:
			var a := deg_to_rad((k - 5.0) * 5.0)
			_sulka(m, Vector3((k - 5.0) * 0.0055, 0.19 - 0.0011 * absf(k - 5.0), -0.13), Vector3(sin(a), -0.16, -cos(a)) * 0.115, Vector3.UP, 0.0155, pyrsto),
		func(p: Vector3, _n: Vector3) -> Color:
			var d := Vector2(p.x, p.z + 0.13).length()
			return Color(0.075, 0.06, 0.055).lerp(Color(0.85, 0.83, 0.78), smoothstep(0.107, 0.111, d))).name = "Pyrsto"
	_linnun_jalat(body, "riekko", 0.034, 0.012, 0.104, 0.028, valko, valko, 0.042, 0.0085)
	_siivet(body, "riekko", Vector3(0.05, 0.225, 0.03), 0.31, 0.15, _turkki(0.4, 0.017),
		func(p: Vector3, _n: Vector3) -> Color:
			var k := smoothstep(0.045, 0.02, absf(p.x)) * smoothstep(-0.05, 0.0, p.z)
			var c := valko.lerp(Color(0.44, 0.27, 0.14), k)
			c.a = 0.7
			return c,
		func(_p: Vector3, _n: Vector3) -> Color: return Color(0.95, 0.94, 0.9, 0.85))


# --- Metso --------------------------------------------------------------------------

const METSO := [[-0.31, 0.45, 0.006, 0.006, 0.006], [-0.285, 0.448, 0.05, 0.036, 0.04], [-0.19, 0.435, 0.112, 0.092, 0.105],
	[-0.05, 0.42, 0.15, 0.136, 0.15], [0.08, 0.436, 0.145, 0.136, 0.15], [0.175, 0.5, 0.108, 0.108, 0.118], [0.222, 0.585, 0.075, 0.078, 0.082],
	[0.243, 0.675, 0.058, 0.06, 0.064], [0.258, 0.75, 0.05, 0.052, 0.056], [0.29, 0.802, 0.046, 0.046, 0.047], [0.335, 0.813, 0.038, 0.034, 0.036],
	[0.366, 0.806, 0.021, 0.02, 0.022], [0.376, 0.803, 0.006, 0.006, 0.006]]


static func _metso(body: Node3D) -> void:
	var t := _turkki(1.0, 0.03)
	var musta := Color(0.12, 0.12, 0.135)
	var siipi := Color(0.33, 0.2, 0.11)
	_osa(body, "metso/runko", func(m: Muoto) -> void:
		_ruumis(m, METSO, t, 26)
		_nokka(m, Vector3(0, 0.807, 0.363), 0.044, 0.017, 0.02, Color(0.88, 0.83, 0.66))
		for s: float in [-1.0, 1.0]:
			_silma(m, Vector3(s * 0.0385, 0.817, 0.326), 0.0072, Color(0.28, 0.16, 0.08), s)
			_heltta(m, Vector3(s * 0.038, 0.819, 0.325), 0.018, s)
		for k in 9:  # parta: kurkun pitkät höyhenet
			var x := (k - 4.0) / 4.0
			_sulka(m, Vector3(x * 0.024, 0.782, 0.318 + 0.012 * (k % 2)), Vector3(x * 0.012, -0.066 + 0.014 * absf(x), 0.016), Vector3(x * 0.6, 0.2, 1), 0.0105, t),
		func(p: Vector3, n: Vector3) -> Color:
			var c := musta
			# Rinnassa vihreä metallinkiilto, kaula harmaa ja tiheään juovainen, alaselkä tummanharmaa, vatsassa valkoisia laikkuja.
			var rinta := smoothstep(0.13, 0.19, p.z) * smoothstep(0.66, 0.58, p.y) * smoothstep(0.38, 0.46, p.y) * smoothstep(-0.3, 0.3, n.z)
			c = c.lerp(Color(0.05, 0.27, 0.2), 0.9 * rinta)
			var kaula := smoothstep(0.6, 0.68, p.y)
			c = c.lerp(Color(0.2, 0.2, 0.225), 0.7 * kaula * (0.5 + 0.5 * sin(p.y * 900.0)))
			if p.y < 0.36 and p.z < 0.1 and _sotku(Vector3(roundf(p.x * 45.0), roundf(p.z * 45.0), 0)) > 0.72:
				c = c.lerp(Color(0.85, 0.84, 0.8), 0.7)
			c.a = lerpf(0.55, 1.0, maxf(kaula, rinta))
			return c)
	_supussa(body, "metso", METSO, [[0.135, 0.52, 0.45], [0.09, 0.535, 0.385], [0.0, 0.525, 0.33], [-0.1, 0.51, 0.335], [-0.19, 0.49, 0.37], [-0.25, 0.465, 0.41]],
		0.013,
		func(p: Vector3, _n: Vector3) -> Color:
			var c := siipi.darkened(0.25 * smoothstep(0.4, 0.34, p.y))
			c.a = 0.35
			var d := Vector2(p.z - 0.105, p.y - 0.47).length()  # valkoinen olkatäplä
			return c.lerp(Color(0.96, 0.95, 0.92), smoothstep(0.024, 0.014, d)),
		[[Vector3(0.1, 0.44, -0.18), Vector3(-0.03, -0.03, -0.14), 0.02], [Vector3(0.105, 0.425, -0.17), Vector3(-0.032, -0.03, -0.125), 0.02],
			[Vector3(0.108, 0.41, -0.16), Vector3(-0.032, -0.025, -0.11), 0.02]], t)
	var pyrsto := Node3D.new()
	pyrsto.name = "Pyrsto"
	pyrsto.position = Vector3(0, 0.468, -0.262)
	body.add_child(pyrsto)
	_osa(pyrsto, "metso/pyrsto", func(m: Muoto) -> void:
		var mat := _turkki(0.6, 0.04)
		for k in 18:
			var a := deg_to_rad(lerpf(-82.0, 82.0, k / 17.0))
			var l := 0.31 - 0.03 * absf(sin(a))
			var d := Vector3(sin(a), cos(a) * cos(0.42), -cos(a) * sin(0.42) - 0.12) * l
			_sulka(m, Vector3(sin(a) * 0.02, cos(a) * 0.012, -0.0025 * absf(k - 8.5)), d, Vector3(0, 0.4, 1), 0.033, mat, 0.03)
		# Pyrstön peitinhöyhenet tyvessä.
		for k in 11:
			var a := deg_to_rad(lerpf(-70.0, 70.0, k / 10.0))
			_sulka(m, Vector3(sin(a) * 0.022, cos(a) * 0.01, 0.012), Vector3(sin(a), cos(a) * 0.9, -cos(a) * 0.4) * 0.12, Vector3(0, 0.4, 1), 0.024, mat),
		func(p: Vector3, _n: Vector3) -> Color:
			var d := p.length()
			var c := Color(0.09, 0.09, 0.1)
			var laikku := smoothstep(0.5, 0.8, _sotku(Vector3(roundf(p.x * 60.0), roundf(p.y * 60.0), 0)))
			c = c.lerp(Color(0.85, 0.84, 0.8), 0.85 * laikku * smoothstep(0.045, 0.02, absf(d - 0.215)))
			return c.lerp(Color(0.75, 0.74, 0.7), 0.5 * smoothstep(0.306, 0.311, d)))
	_linnun_jalat(body, "metso", 0.066, 0.02, 0.225, 0.05, Color(0.36, 0.33, 0.29), Color(0.3, 0.27, 0.24), 0.082, 0.0095)
	_siivet(body, "metso", Vector3(0.095, 0.5, 0.06), 0.52, 0.27, _turkki(0.7, 0.03),
		func(p: Vector3, n: Vector3) -> Color:
			if n.y < -0.2 and p.z > -0.03:
				return Color(0.9, 0.89, 0.85)  # siiven alla valkoiset peitinhöyhenet
			var c := siipi.darkened(0.3 * smoothstep(-0.03, -0.1, p.z))
			c.a = 0.4
			return c,
		func(p: Vector3, n: Vector3) -> Color:
			if n.y < -0.2 and p.z > -0.02 and absf(p.x) < 0.12:
				return Color(0.88, 0.87, 0.83)
			return Color(0.26, 0.17, 0.11, 0.8).darkened(0.25 * smoothstep(0.1, 0.25, absf(p.x))))


# --- Sepelkyyhky --------------------------------------------------------------------

const KYYHKY := [[-0.14, 0.0, 0.004, 0.004, 0.004], [-0.125, 0.0, 0.026, 0.016, 0.018], [-0.085, -0.001, 0.046, 0.033, 0.038],
	[-0.015, -0.005, 0.061, 0.053, 0.06], [0.05, 0.0, 0.06, 0.053, 0.06], [0.1, 0.018, 0.043, 0.041, 0.045], [0.132, 0.04, 0.0305, 0.031, 0.032],
	[0.155, 0.054, 0.0265, 0.027, 0.026], [0.178, 0.056, 0.0205, 0.019, 0.019], [0.192, 0.052, 0.0105, 0.01, 0.0105], [0.197, 0.05, 0.003, 0.003, 0.003]]


static func _kyyhky(body: Node3D) -> void:
	var t := _turkki(0.35, 0.02)
	var harmaa := Color(0.5, 0.53, 0.59)
	var valko := Color(0.96, 0.96, 0.95)
	_osa(body, "kyyhky/runko", func(m: Muoto) -> void:
		_ruumis(m, KYYHKY, t)
		_nokka(m, Vector3(0, 0.0505, 0.191), 0.021, 0.0062, 0.0035, Color(0.9, 0.6, 0.22))
		m.putki([Vector3(0, 0.0545, 0.19), Vector3(0, 0.0545, 0.199)], func(u: float) -> float: return 0.0052 - 0.002 * u, _kiilto(Color(0.93, 0.9, 0.88)), 10, 3)
		for s: float in [-1.0, 1.0]:
			_silma(m, Vector3(s * 0.0206, 0.0605, 0.17), 0.0045, Color(0.88, 0.8, 0.42), s)
			# Punaiset varpaat koukussa vatsan alla.
			m.putki([Vector3(s * 0.02, -0.052, -0.03), Vector3(s * 0.021, -0.064, -0.05), Vector3(s * 0.021, -0.058, -0.075)], 0.004, _kiilto(Color(0.7, 0.32, 0.32), 0.6), 8, 4),
		func(p: Vector3, n: Vector3) -> Color:
			var c := harmaa.lerp(Color(0.44, 0.46, 0.5), 0.5 * smoothstep(0.3, 0.9, n.y))
			var rinta := smoothstep(0.02, 0.07, p.z) * smoothstep(0.35, -0.15, n.y) * smoothstep(0.045, 0.02, p.y)
			c = c.lerp(Color(0.68, 0.53, 0.56), 0.85 * rinta)
			c = c.lerp(Color(0.72, 0.73, 0.76), 0.7 * smoothstep(-0.5, -0.9, n.y) * smoothstep(0.03, -0.03, p.z))
			var kaula := smoothstep(0.034, 0.018, Vector2(p.z - 0.118, p.y - 0.034).length())
			c = c.lerp(Color(0.27, 0.45, 0.38), 0.8 * kaula * smoothstep(-0.3, 0.3, absf(n.x)))
			# Valkoinen kaulatäplä kummallakin puolella.
			var d := Vector2((p.z - 0.112) * 1.1, p.y - 0.022).length()
			return c.lerp(valko, smoothstep(0.02, 0.013, d) * smoothstep(0.35, 0.6, absf(n.x))))
	_supussa(body, "kyyhky", KYYHKY, [[0.085, 0.034, 0.0], [0.05, 0.046, -0.028], [-0.02, 0.043, -0.036], [-0.08, 0.026, -0.022], [-0.118, 0.012, -0.006]], 0.006,
		func(p: Vector3, _n: Vector3) -> Color:
			var c := Color(0.5, 0.52, 0.57)
			c.a = 0.75
			if p.z < -0.075:
				c = c.lerp(Color(0.2, 0.2, 0.22), smoothstep(-0.075, -0.1, p.z))
			return c.lerp(valko, smoothstep(-0.02, -0.03, p.y) * smoothstep(0.06, 0.04, p.z) * smoothstep(-0.05, -0.03, p.z)),
		[[Vector3(0.036, 0.01, -0.08), Vector3(-0.012, -0.008, -0.1), 0.011], [Vector3(0.04, 0.004, -0.075), Vector3(-0.014, -0.006, -0.09), 0.011]], t)
	_osa(body, "kyyhky/pyrsto", func(m: Muoto) -> void:
		for k in 12:
			var a := deg_to_rad((k - 5.5) * 4.6)
			_sulka(m, Vector3((k - 5.5) * 0.0042, 0.003 - 0.0009 * absf(k - 5.5), -0.095), Vector3(sin(a), -0.03, -cos(a)) * 0.165, Vector3.UP, 0.0155, t),
		func(p: Vector3, _n: Vector3) -> Color:
			var d := Vector2(p.x, p.z + 0.095).length()
			var c := harmaa.lerp(Color(0.68, 0.7, 0.74), smoothstep(0.075, 0.09, d))
			return c.lerp(Color(0.14, 0.14, 0.16), smoothstep(0.112, 0.122, d))).name = "Pyrsto"
	_siivet(body, "kyyhky", Vector3(0.04, 0.022, 0.05), 0.35, 0.135, t,
		func(p: Vector3, _n: Vector3) -> Color:
			var c := Color(0.54, 0.57, 0.63).darkened(0.12 * smoothstep(-0.02, -0.07, p.z))
			c.a = 0.85
			return c,
		func(p: Vector3, _n: Vector3) -> Color:
			var x := absf(p.x)
			var c := Color(0.5, 0.52, 0.58).lerp(Color(0.17, 0.17, 0.19), smoothstep(0.05, 0.075, x))
			# Valkoinen poikkijuova siiven taipeessa: sepelkyyhkyn paras tuntomerkki lennossa.
			return c.lerp(valko, smoothstep(0.03, 0.022, absf(x - 0.018)) * smoothstep(-0.055, -0.035, p.z)))


# --- Hirvi --------------------------------------------------------------------------

const HIRVI := [[-0.985, 1.3, 0.01, 0.01, 0.01], [-0.965, 1.3, 0.15, 0.17, 0.2], [-0.83, 1.29, 0.255, 0.25, 0.3], [-0.52, 1.275, 0.31, 0.265, 0.31],
	[-0.12, 1.265, 0.335, 0.285, 0.33], [0.2, 1.3, 0.3, 0.345, 0.38], [0.42, 1.36, 0.25, 0.345, 0.39], [0.62, 1.44, 0.195, 0.265, 0.31],
	[0.8, 1.545, 0.152, 0.195, 0.225], [0.95, 1.665, 0.132, 0.155, 0.18], [1.07, 1.75, 0.126, 0.128, 0.15], [1.2, 1.765, 0.118, 0.108, 0.135],
	[1.36, 1.69, 0.093, 0.088, 0.11], [1.52, 1.58, 0.083, 0.083, 0.095], [1.635, 1.49, 0.088, 0.088, 0.09], [1.7, 1.43, 0.068, 0.064, 0.066],
	[1.728, 1.405, 0.015, 0.015, 0.015]]
const HIRVI_SILMA := Vector3(0.112, 1.8, 1.21)


static func _hirvi_vari(p: Vector3, n: Vector3) -> Color:
	var tumma := Color(0.17, 0.125, 0.095)
	var c := tumma.lerp(Color(0.27, 0.2, 0.145), 0.6 * smoothstep(0.2, 0.9, n.y))
	c = c.lerp(Color(0.33, 0.27, 0.21), 0.5 * smoothstep(-0.55, -0.95, n.y) * smoothstep(0.3, 0.1, p.z))
	if p.z > 1.0:
		c = c.lerp(Color(0.29, 0.21, 0.15), 0.7 * smoothstep(1.05, 1.3, p.z))
		c = c.lerp(Color(0.42, 0.34, 0.27), 0.6 * smoothstep(1.52, 1.68, p.z))  # turpa vaaleampi
		var sierain := Vector3(signf(p.x) * 0.066, 1.455, 1.665)
		c = c.lerp(Color(0.04, 0.03, 0.03), smoothstep(0.034, 0.02, Vector3((p.x - sierain.x) * 0.5, (p.y - sierain.y) * 1.3, p.z - sierain.z).length()))
		c = c.lerp(Color(0.1, 0.07, 0.05), 0.6 * smoothstep(0.05, 0.03, p.distance_to(Vector3(signf(p.x) * HIRVI_SILMA.x, HIRVI_SILMA.y, HIRVI_SILMA.z))))
	return c


static func _hirvi(body: Node3D) -> void:
	var t := _turkki(1.0, 0.03, 0.4)
	var runko := _osa(body, "hirvi/runko", func(m: Muoto) -> void:
		_ruumis(m, HIRVI, t, 28)
		# Leukaparta ja häntä.
		_ruumis(m, [[1.1, 1.66, 0.02, 0.05, 0.05], [1.12, 1.58, 0.03, 0.06, 0.055], [1.125, 1.5, 0.024, 0.045, 0.045], [1.115, 1.42, 0.012, 0.02, 0.02], [1.11, 1.39, 0.003, 0.004, 0.004]], t, 14)
		_ruumis(m, [[-0.93, 1.43, 0.03, 0.03, 0.03], [-0.99, 1.38, 0.032, 0.026, 0.026], [-1.015, 1.31, 0.024, 0.02, 0.02], [-1.02, 1.27, 0.005, 0.005, 0.005]], t, 12)
		for s: float in [-1.0, 1.0]:
			_silma(m, Vector3(s * (HIRVI_SILMA.x - 0.004), HIRVI_SILMA.y, HIRVI_SILMA.z), 0.021, Color(0.12, 0.07, 0.04), s), _hirvi_vari,
		func(p: Vector3) -> float: return smoothstep(0.35, 0.6, p.z) * smoothstep(1.15, 1.0, p.z))
	_kaulan_taive("hirvi/runko", runko, false)
	for s: float in [-1.0, 1.0]:
		var korva := _osa(body, "hirvi/korva%d" % int(s), func(m: Muoto) -> void:
			_korva(m, Vector3(s * 0.085, 1.845, 1.04), Vector3(s * 0.15, 0.13, -0.07), Vector3(s * 0.55, -0.15, 1), 0.052, t),
			func(_p: Vector3, n: Vector3) -> Color: return Color(0.2, 0.15, 0.115).lerp(Color(0.45, 0.38, 0.31), smoothstep(0.2, 0.7, n.z)), 1.0)
		_kaulan_taive("hirvi/korva%d" % int(s), korva, true)
		var sarvi := _osa(body, "hirvi/sarvi%d" % int(s), func(m: Muoto) -> void: _lapiosarvi(m, s, _turkki(0.7, 0.03, 0.3)),
			func(p: Vector3, _n: Vector3) -> Color:
				return Color(0.36, 0.26, 0.17).lerp(Color(0.78, 0.68, 0.52), smoothstep(0.25, 0.85, absf(p.x) + 0.5 * absf(p.z - 1.12))))
		_kaulan_taive("hirvi/sarvi%d" % int(s), sarvi, true)
	var jalka_vari := func(p: Vector3, _n: Vector3) -> Color:
		return Color(0.19, 0.14, 0.105).lerp(Color(0.5, 0.45, 0.39), smoothstep(-0.2, -0.45, p.y))
	var sorkka_vari := func(p: Vector3, _n: Vector3) -> Color:
		return Color(0.5, 0.45, 0.39).lerp(Color(0.07, 0.06, 0.055), smoothstep(-0.445, -0.465, p.y))
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var etu := Node3D.new()
		etu.name = "Leg%d" % i
		etu.position = Vector3(s * 0.165, 1.12, 0.4)
		body.add_child(etu)
		_osa(etu, "hirvi/etu%d" % i, func(m: Muoto) -> void:
			# Lapa vartalon kyljessä, olkavarsi ja kyynärvarsi polveen.
			_ruumis(m, [[-0.02, 0.3, 0.03, 0.05, 0.05], [0.0, 0.21, 0.08, 0.14, 0.12], [0.0, 0.06, 0.105, 0.17, 0.15], [-0.03, -0.1, 0.086, 0.12, 0.115],
				[-0.03, -0.27, 0.062, 0.074, 0.07], [-0.005, -0.44, 0.046, 0.05, 0.048], [0.005, -0.55, 0.05, 0.052, 0.05], [0.004, -0.6, 0.044, 0.044, 0.044], [0.003, -0.63, 0.02, 0.02, 0.02]], t, 16),
			jalka_vari, 1.0)
		_saari(etu, Vector3(0, -0.58, 0.004), t, sorkka_vari)
		var taka := Node3D.new()
		taka.name = "Taka%d" % i
		taka.position = Vector3(s * 0.165, 1.15, -0.66)
		body.add_child(taka)
		_osa(taka, "hirvi/taka%d" % i, func(m: Muoto) -> void:
			# Reisi, polvi eteen, sääri taakse kintereeseen.
			_ruumis(m, [[-0.04, 0.34, 0.03, 0.06, 0.06], [-0.03, 0.22, 0.095, 0.2, 0.19], [0.0, 0.02, 0.125, 0.235, 0.22], [0.03, -0.17, 0.1, 0.165, 0.17],
				[0.0, -0.32, 0.07, 0.095, 0.1], [-0.08, -0.46, 0.048, 0.056, 0.056], [-0.15, -0.565, 0.044, 0.05, 0.05], [-0.172, -0.62, 0.04, 0.044, 0.044], [-0.175, -0.655, 0.018, 0.018, 0.018]], t, 18),
			jalka_vari, 1.0)
		_saari(taka, Vector3(0, -0.61, -0.165), t, sorkka_vari)


## Hirven jalan alapää polvesta tai kintereestä sorkkaan (0,54 m) omana solmunaan "Polvi".
static func _saari(leg: Node3D, p: Vector3, t: Material, vari: Callable) -> void:
	var polvi := Node3D.new()
	polvi.name = "Polvi"
	polvi.position = p
	leg.add_child(polvi)
	_osa(polvi, "hirvi/saari", func(m: Muoto) -> void:
		_ruumis(m, [[0.0, 0.04, 0.02, 0.02, 0.02], [0.0, 0.01, 0.043, 0.045, 0.045], [0.0, -0.1, 0.035, 0.037, 0.038], [0.004, -0.28, 0.032, 0.034, 0.034], [0.01, -0.39, 0.04, 0.043, 0.043],
			[0.022, -0.44, 0.038, 0.04, 0.04], [0.03, -0.462, 0.032, 0.034, 0.034]], t, 14)
		for s: float in [-1.0, 1.0]:  # sorkan kaksi puoliskoa: vaakasuorat renkaat [z, y, puolileveys, eteen, taakse]
			var r := []
			for e: Array in [[0.02, -0.44, 0.012, 0.026, 0.026], [0.034, -0.47, 0.022, 0.044, 0.04], [0.048, -0.51, 0.025, 0.06, 0.05], [0.054, -0.532, 0.026, 0.068, 0.055], [0.054, -0.54, 0.023, 0.063, 0.052]]:
				r.append(Muoto.soikio(Vector3(s * 0.024, e[1], e[0]), Vector3(e[2], 0, 0), Vector3(0, 0, e[3]), 14, 2.4, Vector3(0, 0, -float(e[4]))))
			m.loft(r, t),
		vari, 1.0)


## Lapiosarvi: lyhyt tyvi sivulle, ulospäin nouseva lapio ja piikit sen reunassa.
static func _lapiosarvi(m: Muoto, s: float, mat: Material) -> void:
	var tyvi := Vector3(s * 0.065, 1.86, 1.12)
	var ulos := Vector3(s * 0.86, 0.5, 0.05).normalized()
	var olka := tyvi + Vector3(s * 0.17, 0.03, 0.02)
	m.putki([tyvi - Vector3(s * 0.03, 0.05, 0), tyvi, tyvi + Vector3(s * 0.09, 0.005, 0.01), olka, olka + ulos * 0.08],
		func(u: float) -> float: return lerpf(0.034, 0.027, u), mat, 12, 4)
	# Lapio: leveys eteen ja taakse, paksuus kohti ylä- ja alapuolta. Paikalliset akselit: z = ulos, y = eteen, x = paksuus.
	var eteen := Vector3(-ulos.x * ulos.z, -ulos.y * ulos.z, 1.0 - ulos.z * ulos.z).normalized()
	var norm := eteen.cross(ulos).normalized()
	m.tf = Transform3D(Basis(norm, eteen, ulos), olka)
	var piiri := Muoto.pyorista([Vector2(0.0, -0.03), Vector2(0.12, -0.13), Vector2(0.3, -0.21), Vector2(0.44, -0.17), Vector2(0.5, -0.02), Vector2(0.46, 0.13),
		Vector2(0.32, 0.2), Vector2(0.14, 0.17), Vector2(0.0, 0.035)], 0.06, 5)
	m.levy(piiri, 0.013, 0.012, mat)
	for e: Array in [[Vector2(0.06, 0.06), Vector2(0.1, 0.29), 0.032], [Vector2(0.17, 0.12), Vector2(0.26, 0.31), 0.03], [Vector2(0.31, 0.13), Vector2(0.43, 0.27), 0.03],
			[Vector2(0.4, 0.05), Vector2(0.59, 0.13), 0.03], [Vector2(0.41, -0.04), Vector2(0.6, -0.05), 0.029], [Vector2(0.38, -0.12), Vector2(0.53, -0.21), 0.027],
			[Vector2(0.26, -0.14), Vector2(0.33, -0.29), 0.024]]:
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		var r: float = e[2]
		m.putki([Vector3(0, a.y, a.x), Vector3(-0.008, lerpf(a.y, b.y, 0.55), lerpf(a.x, b.x, 0.5)), Vector3(-0.045, b.y, b.x)],
			func(u: float) -> float: return maxf(r * (1.0 - 0.72 * u) * sqrt(maxf(1.0 - pow(u, 8.0), 0.0)), 0.003), mat, 10, 6)
	m.tf = Transform3D.IDENTITY


## Hirven käynti (neljä tahtia) ja ravi (ristikkäiset parit). Jalka taipuu polvesta eteen heilahtaessaan.
static func _hirven_askel(body: Node3D, tila: String, t: float) -> void:
	var menee := tila in ["walk", "flee"]
	var ravi := tila == "flee"
	var w := 7.6 if ravi else 3.5
	var laaja := 0.46 if ravi else 0.3
	var vaihe := {"Leg0": 0.0, "Leg1": PI, "Taka0": PI if ravi else -PI / 2.0, "Taka1": 0.0 if ravi else PI / 2.0}
	var alin := INF
	for n: String in vaihe:
		var leg: Node3D = body.get_node(n)
		var polvi: Node3D = leg.get_node("Polvi")
		var r := 0.0
		var taive := 0.0
		if menee:
			var v := fposmod(t * w + float(vaihe[n]), TAU)
			r = -laaja * cos(v)
			taive = (1.1 if ravi else 0.75) * maxf(-sin(v), 0.0)
		elif tila == "dead":
			r = -0.35 if n.begins_with("Leg") else 0.3
			taive = 0.6 if n in ["Leg0", "Taka1"] else 0.25
		leg.rotation.x = r
		polvi.rotation.x = taive
		for z: float in [0.0, 0.12]:  # sorkan kanta ja kärki
			alin = minf(alin, (leg.position + leg.basis * (polvi.position + polvi.basis * Vector3(0, -0.54, z))).y)
	if menee:
		body.position.y = -alin + (0.05 * absf(sin(t * w)) if ravi else 0.0)
