extends RefCounted
## Parta MPFB-hahmoille (look.beard, V-528): kasvojen ihosta leuan, poskien ja ylähuulen alueelta kopioituja kuoria (KERROKSIA
## kpl), joita siirretään normaalin suuntaan ja alas. Varjostin (mpfb_parta.gdshader) leikkaa kuorista karvat kohinalla, joten
## parta on pörröinen eikä kova kappale. Pisteillä on ihon luupainot, ja ilmeet.gd _parran_verkko lisää niille ihon muotoavaimet:
## parta seuraa leukaa, suuta ja poskia.
## Alue rajataan kasvojen mitoista: silmien korkeus silmäverkosta, leuan kärki ja suu niiden mukaan.

const KERROKSIA := 9
const PAKSUUS := 0.017  # karvan pituus leuassa (m, mallin mittakaava)

static var _verkot := {}  # tyyppi -> ArrayMesh


## Lisää parran luurankoon. Palauttaa solmun tai null, jos kasvoja ei tunnistettu.
static func lisaa(sk: Skeleton3D, body: MeshInstance3D, silmat: MeshInstance3D, kind: String, vari: Color) -> MeshInstance3D:
	if not _verkot.has(kind):
		_verkot[kind] = _tee(body, silmat)
	var me: ArrayMesh = _verkot[kind]
	if me == null:
		return null
	var mi := MeshInstance3D.new()
	mi.name = "Parta"
	mi.mesh = me
	mi.skin = body.skin
	mi.transform = body.transform
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/mpfb_parta.gdshader")
	sm.set_shader_parameter("color", vari)
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # kuoret varjostaisivat ihoa laikuiksi
	sk.add_child(mi)
	mi.skeleton = mi.get_path_to(sk)
	return mi


static func _tee(body: MeshInstance3D, silmat: MeshInstance3D) -> ArrayMesh:
	if body == null or body.mesh == null or silmat == null or silmat.mesh == null:
		return null
	var bb := silmat.mesh.get_aabb()
	var ye := bb.get_center().y
	var arr := body.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var per := bo.size() / v.size()
	# Leuan kärki: keskiviivan etummainen piste 9–14 cm silmien alla. Suu 4,2 cm sen yläpuolella.
	var karki := Vector3(0, 0, -INF)
	for p in v:
		if absf(p.x) < 0.012 and p.y < ye - 0.09 and p.y > ye - 0.14 and p.z > karki.z:
			karki = p
	if karki.z < -10.0:
		return null
	var suu := karki.y + 0.04
	var w := PackedFloat32Array()
	w.resize(v.size())
	for i in v.size():
		w[i] = _paino(v[i], n[i], ye, suu, karki)
	var st := {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "b": PackedInt32Array(), "w": PackedFloat32Array(),
		"u": PackedVector2Array(), "i": PackedInt32Array()}
	var kaytossa := {}
	var kolmiot: Array = []
	for t in range(0, ix.size(), 3):
		if w[ix[t]] + w[ix[t + 1]] + w[ix[t + 2]] > 0.02:
			kolmiot.append(t)
			for k in 3:
				kaytossa[ix[t + k]] = 0
	if kolmiot.is_empty():
		return null
	for l in KERROKSIA:
		var h := float(l) / (KERROKSIA - 1)
		var alku: int = st.v.size()
		var j := 0
		for q: int in kaytossa:
			kaytossa[q] = alku + j
			j += 1
			var p := v[q]
			var pit := PAKSUUS * w[q] * lerpf(0.34, 1.0, clampf((suu + 0.006 - p.y) / 0.04, 0.0, 1.0))  # leuassa pisin
			var ala := Vector3(0, -0.7, 0.25) * h  # karvat kaartuvat alas
			st.v.append(p + (n[q] + ala).normalized() * pit * h + n[q] * 0.0006)
			st.n.append((n[q] + ala * 0.5).normalized())
			st.c.append(Color(h, w[q], 0, 1))
			st.u.append(Vector2(p.x, p.y) if absf(n[q].x) < 0.7 else Vector2(p.z, p.y))
			for k in per:
				st.b.append(bo[q * per + k])
				st.w.append(we[q * per + k])
		for t: int in kolmiot:
			for k in 3:
				st.i.append(kaytossa[ix[t + k]])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = st.v
	a[Mesh.ARRAY_NORMAL] = st.n
	a[Mesh.ARRAY_COLOR] = st.c
	a[Mesh.ARRAY_TEX_UV] = st.u
	a[Mesh.ARRAY_BONES] = st.b
	a[Mesh.ARRAY_WEIGHTS] = st.w
	a[Mesh.ARRAY_INDEX] = st.i
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	# Kuoren pisteiden paikat ihossa: ilmeet.gd _parran_verkko hakee niillä suun ja poskien liikkeen.
	var iho := PackedVector3Array()
	for q: int in kaytossa:
		iho.append(v[q])
	me.set_meta("iho", iho)
	return me


## Parran tiheys pisteessä (0..1): posken yläraja korvasta suupieleen, viikset nenän alla, huulet ja kaula vapaina.
static func _paino(p: Vector3, nn: Vector3, ye: float, suu: float, karki: Vector3) -> float:
	var x := absf(p.x)
	if p.y > ye + 0.01 or p.y < karki.y - 0.055 or p.z < karki.z - 0.135:
		return 0.0
	# Suun sisäpinnat pois: edessä ihon pitää osoittaa eteen tai alas.
	if x < 0.03 and nn.z < 0.05 and nn.y > -0.4:
		return 0.0
	# Posken yläraja: suupielessä hieman suun yllä, korvan edessä silmien korkeudella.
	var u := clampf((x - 0.026) / 0.045, 0.0, 1.0)
	var raja := lerpf(suu + 0.012, ye - 0.028, pow(u, 1.7))
	var posket := 1.0 - smoothstep(raja - 0.012, raja + 0.004, p.y)
	# Viikset: suun ja nenän välissä.
	var va := suu + 0.004 - 0.5 * maxf(x - 0.012, 0.0)  # viikset kaartuvat suupielten yli partaan
	var viikset := (1.0 - smoothstep(0.036, 0.046, x)) * smoothstep(va, va + 0.006, p.y) * (1.0 - smoothstep(suu + 0.016, suu + 0.023, p.y))
	var tih := maxf(posket, viikset * 0.75)
	# Huulet vapaina.
	var hu := Vector2(p.x / 0.025, (p.y - suu) / 0.0088).length()
	tih *= smoothstep(0.85, 1.25, hu)
	# Kaula: parta loppuu leuan alle, takana leukakulmaan.
	tih *= smoothstep(karki.y - 0.05, karki.y - 0.022, p.y)
	tih *= smoothstep(karki.z - 0.135, karki.z - 0.105, p.z)
	return clampf(tih, 0.0, 1.0)
