extends RefCounted
## Laskostettu polvihame (look.skirt) ja kävelytakin helma: verkko lasketaan hahmon omasta vartalosta ja sidotaan luustoon,
## joten se seuraa lantiota ja reisiä kävellessä ja istuessa. Vaakasiivuittain vartalon ympäri kupera kehä paidan ja housujen
## pöyhennyksen ulkopuolella, siitä alas levenevä A-linja, ja laskokset avautuvat vyötäröltä helmaan. Luupainot tulevat
## lähimmistä vartalon pisteistä ja tasoitetaan kehän suunnassa, joten kangas venyy reisien välissä. Valmis verkko on
## vartaloverkon metassa: samanlaiset hahmot jakavat sen, ja väri annetaan materiaalissa.
## Käyttö: Hame.lisaa(hahmo, vari); Hame.takki(hahmo, vari). Käyttäjät: looks.gd add_skirt, mummot.gd _dress. docs/muoto.md.

const Pose := preload("res://scripts/pose.gd")
const ClothFit := preload("res://scripts/cloth_fit.gd")

const YLA := 0.125  # vyötärönauhan yläreuna lantioluusta (m)
const RIVIT := 15
const KULMIA := 32  # vartalosta mitattavat suunnat
const LASKOKSIA := 22
const SYVA := 0.014  # laskoksen syvyys helmassa (m)
const VARA := 0.007  # rako vaatteen pintaan
const LEVENEE := 0.17  # säteen kasvu alaspäin (m/m)
## Yksi laskos: [osuus laskoksesta, korkeus 0..1, sävy]. Loiva nousu, terävä taite (kaksi saraketta samassa kohdassa) ja jyrkkä lasku.
const LASKOS := [[0.0, 0.0, 0.74], [0.25, 0.42, 0.93], [0.55, 0.8, 1.0], [0.84, 1.0, 1.0], [0.84, 1.0, 0.86], [0.97, 0.12, 0.7]]
const OHITA := ["arm", "hand", "thumb", "index", "middle", "ring", "pinky", "clavicle"]


## pitka = nilkkaan ulottuva hame (1800-luvun kansannainen). istuva = aina istuvan hahmon hame: takaosa myötäilee reisiä
## (A-linjan takahelma kääntyisi istuessa reisien alle penkin läpi), ja sivut levenevät vain vähän.
static func lisaa(c: Node3D, vari: Color, pitka := false, istuva := false) -> MeshInstance3D:
	var o := {"yla": YLA, "ala": -0.03, "luu": "calf_l", "laskos": true, "vara": VARA, "levenee": LEVENEE}
	if pitka:
		o.merge({"ala": 0.03, "luu": "foot_l", "vara": VARA + 0.013, "levenee": 0.13}, true)
	if istuva:
		o.merge({"levenee": 0.05, "istuva": true}, true)
	var mi := _pue(c, "Hame", vari, o)
	if mi != null and c._top_mi != null:  # paita on hameen sisässä (paidalla ja vartalolla on sama verkon avaruus)
		ClothFit.shirt_in_skirt(c._top_mi, mi.mesh.get_meta("vyo"))
	return mi


## Kävelytakin helma hameen päällä: vyötärön yläpuolelta lantiolle, edessä kolme nappia. pitka = talvitakki housujen päällä polveen asti.
static func takki(c: Node3D, vari: Color, pitka := false) -> MeshInstance3D:
	if pitka:
		var mi := _pue(c, "Talvitakinhelma", vari, {"yla": 0.17, "ala": 0.02, "luu": "calf_l", "laskos": false, "vara": VARA + 0.019, "vara_yla": VARA + 0.003, "levenee": 0.13})
		if mi != null and c._top_mi != null:  # takin yläosa (paita) päättyy vyötärösaumaan helman sisään
			ClothFit.shirt_in_skirt(c._top_mi, mi.mesh.get_meta("vyo"))
		return mi
	return _pue(c, "Takinhelma", vari, {"yla": 0.17, "ala": -0.11, "luu": "pelvis", "laskos": false, "vara": VARA + 0.019, "vara_yla": VARA + 0.003, "levenee": 0.17})


static func _pue(c: Node3D, nimi: String, vari: Color, o: Dictionary) -> MeshInstance3D:
	var body: MeshInstance3D = c.body_mi
	if body == null or body.skin == null:
		return null
	var pf: Variant = c.body_mat.get_shader_parameter("pants_puff")
	var sf: Variant = c.body_mat.get_shader_parameter("shirt_puff")
	var puff := Vector2(sf if sf != null else 0.022, pf if pf != null else 0.014)  # paita, housut (varjostimen oletukset)
	# Hameen alla olevat housut (oma verkkonsa) ovat vartalon ulkopuolella: kehä mitataan niidenkin päältä.
	var housut: MeshInstance3D = null
	for n in body.get_parent().get_children():
		if n is MeshInstance3D and n.visible and String(n.name).begins_with("Pants_"):
			housut = n
	var avain := "%s_v3_%s%s_%d_%d_%s" % [nimi, o.luu, "_istuva" if o.get("istuva", false) else "", roundi(puff.x * 1000.0), roundi(puff.y * 1000.0), housut.name if housut != null else &""]
	if not body.mesh.has_meta(avain):
		body.mesh.set_meta(avain, _tee(body, c.skeleton, puff, o, housut))
	var mi := MeshInstance3D.new()
	mi.name = nimi
	mi.mesh = body.mesh.get_meta(avain)
	mi.skin = body.skin
	mi.transform = body.transform
	mi.skeleton = body.skeleton
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_color = vari
	m.roughness = 0.94
	m.metallic_specular = 0.25
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	c.skeleton.add_child(mi)
	return mi


static func _tee(body: MeshInstance3D, sk: Skeleton3D, puff: Vector2, o: Dictionary, housut: MeshInstance3D) -> ArrayMesh:
	var src: Dictionary = Pose._src_arrays(body)
	var sv: PackedVector3Array = src.vs
	var sn: PackedVector3Array = src.ns
	var sb: PackedInt32Array = src.bi
	var sw: PackedFloat32Array = src.bw
	var cs: PackedColorArray = src.cs
	var per: int = src.per
	var verkkoon := body.transform.affine_inverse()  # luuston avaruus -> verkon avaruus
	var luu_y := func(nm: String) -> float: return (verkkoon * sk.get_bone_global_rest(sk.find_bone(nm)).origin).y
	var y0: float = luu_y.call("pelvis") + float(o.yla)
	var y1: float = luu_y.call(o.luu) + float(o.ala)
	# Lantion ja jalkojen pinta vaatteen pöyhennyksineen; lepoasennon kädet pois (skinissä luu voi olla nimenä tai numerona).
	var kelpaa := {}
	for b in body.skin.get_bind_count():
		var nm := str(body.skin.get_bind_name(b))
		if nm == "":
			nm = sk.get_bone_name(body.skin.get_bind_bone(b))
		nm = nm.to_lower()
		kelpaa[b] = not OHITA.any(func(t: String) -> bool: return nm.contains(t))
	var pinta: Array = []  # [piste, verkon kärki]
	for i in sv.size():
		if sv[i].y < y1 - 0.08 or sv[i].y > y0 + 0.08:
			continue
		var best := 0
		for k in per:
			if sw[i * per + k] > sw[i * per + best]:
				best = k
		if not kelpaa.get(sb[i * per + best], false):
			continue
		var luokka := roundi(cs[i].r * 4.0) if cs.size() == sv.size() else 0
		pinta.append([sv[i] + sn[i] * (puff.x if luokka == 1 else puff.y if luokka == 2 else 0.0), i])
	var kangas := PackedVector3Array()
	if housut != null:
		var t := verkkoon * housut.transform
		for i in housut.mesh.get_surface_count():
			for v: Vector3 in housut.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
				kangas.append(t * v)
	# Kehät: keskipiste, säde joka suuntaan ja luupainot.
	var dy := (y0 - y1) / (RIVIT - 1)
	var kesk: Array[Vector2] = []
	var sade: Array = []
	var paino: Array = []
	for r in RIVIT:
		var y := y0 - r * dy
		var lahella: Array = pinta.filter(func(q: Array) -> bool: return absf((q[0] as Vector3).y - y) < maxf(dy, 0.03))
		var pts := PackedVector2Array()
		for q: Array in lahella:
			pts.append(Vector2(q[0].x, q[0].z))
		for v in kangas:
			if absf(v.y - y) < maxf(dy, 0.03):
				pts.append(Vector2(v.x, v.z))
		var keha := Geometry2D.convex_hull(pts)
		var k := Rect2(keha[0], Vector2.ZERO) if not keha.is_empty() else Rect2()
		for q in keha:
			k = k.expand(q)
		kesk.append(k.get_center())
		var s := PackedFloat32Array()
		var w: Array = []
		for j in KULMIA:
			var d := Vector2.from_angle(TAU * j / KULMIA)
			var osuma := 0.0
			for e in maxi(keha.size() - 1, 0):  # convex_hull palauttaa suljetun ketjun
				var p: Variant = Geometry2D.segment_intersects_segment(k.get_center(), k.get_center() + d * 2.0, keha[e], keha[e + 1])
				if p != null:
					osuma = maxf(osuma, (p - k.get_center()).length())
			s.append(osuma + lerpf(o.get("vara_yla", o.vara), o.vara, smoothstep(0.0, 4.0, float(r))))
			w.append(_painot(lahella, Vector3(k.get_center().x + d.x * osuma, y, k.get_center().y + d.y * osuma), sb, sw, per))
		sade.append(s)
		paino.append(_tasoita(_tasoita(w)))
	# A-linja: kehä ei kapene alaspäin vaan levenee, ja vyötäröllä laskos ei leviä irti.
	for r in range(1, RIVIT):
		kesk[r] = kesk[r - 1].lerp(kesk[r], 0.5) if r > RIVIT / 3 else kesk[r]
		for j in KULMIA:
			var d := Vector2.from_angle(TAU * j / KULMIA)
			var yla: float = sade[r - 1][j] + (kesk[r - 1] - kesk[r]).dot(d) + dy * float(o.levenee) * smoothstep(0.0, 3.0, float(r))
			if o.get("istuva", false):  # takana (-Z) pelkkä reisien pinta
				yla = lerpf(sade[r][j], yla, smoothstep(-0.35, 0.25, d.y))
			sade[r][j] = maxf(sade[r][j], yla)
	for r in RIVIT:  # kulmien välit pyöreiksi (vain ulospäin)
		var s: PackedFloat32Array = sade[r]
		var t := s.duplicate()
		for j in KULMIA:
			t[j] = maxf(s[j], (s[posmod(j - 1, KULMIA)] + s[(j + 1) % KULMIA]) * 0.5)
		sade[r] = t
	var am := _verkko(y0, dy, kesk, sade, paino, per, o)
	var sisa := PackedFloat32Array()
	for x: float in sade[0]:
		sisa.append(x - 0.007)
	am.set_meta("vyo", [y0, y0 - 0.012, kesk[0], sisa])
	return am


## Kuuden lähimmän vartalon pisteen luupainot käänteisen etäisyyden mukaan: {side: paino}, summa 1.
static func _painot(lahella: Array, p: Vector3, sb: PackedInt32Array, sw: PackedFloat32Array, per: int) -> Dictionary:
	var et: Array = []
	for q: Array in lahella:
		et.append([(q[0] as Vector3).distance_squared_to(p), q[1]])
	et.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var w := {}
	for q: Array in et.slice(0, 6):
		var k0 := 1.0 / (sqrt(q[0]) + 0.01)
		for k in per:
			var x: float = sw[q[1] * per + k]
			if x > 0.0:
				w[sb[q[1] * per + k]] = float(w.get(sb[q[1] * per + k], 0.0)) + x * k0
	return _summa1(w)


static func _summa1(w: Dictionary) -> Dictionary:
	var s := 0.0
	for k: int in w:
		s += w[k]
	for k: int in w:
		w[k] = w[k] / s
	return w


static func _sekoita(osat: Array) -> Dictionary:
	var w := {}
	for q: Array in osat:
		for k: int in q[0]:
			w[k] = float(w.get(k, 0.0)) + float(q[0][k]) * float(q[1])
	return _summa1(w)


static func _tasoita(w: Array) -> Array:
	var u: Array = []
	for j in w.size():
		u.append(_sekoita([[w[posmod(j - 1, w.size())], 0.25], [w[j], 0.5], [w[(j + 1) % w.size()], 0.25]]))
	return u


static func _verkko(y0: float, dy: float, kesk: Array[Vector2], sade: Array, paino: Array, per: int, o: Dictionary) -> ArrayMesh:
	# Sarakkeet: [kulma, laskoksen korkeus, sävy].
	var sar: Array = []
	if o.laskos:
		for i in LASKOKSIA:
			for l: Array in LASKOS:
				sar.append([(i + float(l[0])) * TAU / LASKOKSIA, l[1], l[2]])
	else:
		for i in 64:
			sar.append([i * TAU / 64, 0.0, 1.0])
	# Rivit: [rivi (murto), säteen lisä, laskoksen kerroin, sävy]. Vyötärönauha ylhäällä, helma taittuu sisään.
	var riv: Array = []
	if o.laskos:
		riv = [[0.0, -0.004, 0.0, 0.7], [0.0, 0.0035, 0.0, 0.78], [1.05, 0.0035, 0.0, 0.78], [1.05, -0.001, 0.0, 0.62]]
	for r in range(1 if o.laskos else 0, RIVIT):
		if r == 1:
			riv.append([1.1, 0.0, 0.05, 0.9])
			continue
		riv.append([float(r), 0.0, smoothstep(0.5, RIVIT * 0.75, float(r)), 1.0])
	riv.append([RIVIT - 1 + 0.12, -0.0015, 1.0, 0.92])
	riv.append([RIVIT - 1 + 0.08, -0.006, 1.0, 0.6])
	riv.append([RIVIT - 2.5, -0.016, 0.8, 0.45])
	var vs := PackedVector3Array()
	var cv := PackedColorArray()
	var bi := PackedInt32Array()
	var bw := PackedFloat32Array()
	var uv := PackedVector2Array()
	for q: Array in riv:
		var r0 := clampi(floori(q[0]), 0, RIVIT - 1)
		var r1 := mini(r0 + 1, RIVIT - 1)
		var f: float = float(q[0]) - r0
		var y: float = y0 - float(q[0]) * dy
		var ff := clampf(f, 0.0, 1.0)
		var k := kesk[r0].lerp(kesk[r1], ff)
		for s: Array in sar:
			var a: float = float(s[0]) / TAU * KULMIA
			var j0 := floori(a) % KULMIA
			var j1 := (j0 + 1) % KULMIA
			var g := a - floorf(a)
			var h := lerpf(lerpf(sade[r0][j0], sade[r0][j1], g), lerpf(sade[r1][j0], sade[r1][j1], g), ff)
			h += float(q[1]) + SYVA * float(s[1]) * float(q[2])
			var d := Vector2.from_angle(float(s[0]))
			vs.append(Vector3(k.x + d.x * h, y, k.y + d.y * h))
			var savy: float = float(q[3]) * lerpf(1.0, float(s[2]), clampf(float(q[2]) * 1.6, 0.0, 1.0))
			cv.append(Color(savy, savy, savy))
			uv.append(Vector2(float(s[0]) * 2.0, y * 4.0))
			_lisaa_paino(bi, bw, per, _sekoita([[paino[r0][j0], (1.0 - g) * (1.0 - ff) + 1e-4], [paino[r0][j1], g * (1.0 - ff)], [paino[r1][j0], (1.0 - g) * ff], [paino[r1][j1], g * ff]]))
	# Pinnat ja normaalit: kaksoissarake (sama kulma) jättää taitteen teräväksi.
	var n := sar.size()
	var ix := PackedInt32Array()
	var ns := PackedVector3Array()
	ns.resize(vs.size())
	for r in riv.size() - 1:
		for j in n:
			var j2 := (j + 1) % n
			if is_equal_approx(sar[j][0], sar[j2][0]):
				continue
			var a := r * n + j
			var b := r * n + j2
			var c := a + n
			var d := b + n
			for t: Array in [[a, b, c], [b, d, c]]:
				var nn := (vs[t[2]] - vs[t[0]]).cross(vs[t[1]] - vs[t[0]])  # Godotin etupuoli: kärjet myötäpäivään
				ix.append_array([t[0], t[1], t[2]])
				for v: int in t:
					ns[v] += nn
	for i in ns.size():
		ns[i] = ns[i].normalized()
	if not o.laskos:  # napit edessä (+Z)
		for b in 3:
			var r := 4 + b * 4
			var j := KULMIA / 4
			var p := Vector3(kesk[r].x, y0 - r * dy, kesk[r].y + sade[r][j] + 0.003)
			var alku := vs.size()
			for i in 9:
				var a := TAU * (i - 1) / 8.0
				vs.append(p + (Vector3(cos(a), sin(a), 0) * 0.0095 if i > 0 else Vector3(0, 0, 0.002)))
				ns.append(Vector3(0, 0, 1) if i == 0 else Vector3(cos(a), sin(a), 1.0).normalized())
				cv.append(Color(0.3, 0.28, 0.26))
				uv.append(Vector2.ZERO)
				_lisaa_paino(bi, bw, per, paino[r][j])
			for i in 8:
				ix.append_array([alku, alku + 1 + (i + 1) % 8, alku + 1 + i])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_COLOR] = cv
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_BONES] = bi
	arr[Mesh.ARRAY_WEIGHTS] = bw
	arr[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	return am


static func _lisaa_paino(bi: PackedInt32Array, bw: PackedFloat32Array, per: int, w: Dictionary) -> void:
	var k := w.keys()
	k.sort_custom(func(a: int, b: int) -> bool: return w[a] > w[b])
	var s := 0.0
	for i in mini(per, k.size()):
		s += w[k[i]]
	for i in per:
		bi.append(k[i] if i < k.size() else 0)
		bw.append(w[k[i]] / s if i < k.size() else 0.0)
