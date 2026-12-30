extends RefCounted
## EU-mittauksen merkkipaalut (eu_mittaus.gd, pirtti.gd): sahattu 22 x 38 mm kuusirima, veistetty kärki, spraymaalattu pää ja
## kuitunauhan pätkä, sekä paalunippu selässä. Nippu ja sen köysi sovitetaan hahmon näkyvään pintaan (pose.gd limb_points),
## joten ne eivät mene selän sisään millään asulla. Paalun origo kärjessä, +Y ylös. Testi: tools/testit/paalunippu.tscn.

const Muoto := preload("res://scripts/muoto.gd")
const Pikku := preload("res://scripts/pikkuesineet.gd")
const Kalusteet := preload("res://scripts/kalusteet.gd")
const Pose := preload("res://scripts/pose.gd")
const B := preload("res://scripts/build.gd")

const PITUUS := 1.2
const LEV := 0.019  # riman puolikas leveys ja paksuus
const PAK := 0.011
const ORANSSI := Color(0.96, 0.30, 0.05)
const KELTAINEN := Color(0.95, 0.80, 0.08)
const NARU := Color(0.72, 0.60, 0.38)
const KALLISTUS := 0.28  # nippu vinossa selässä: yläpäät oikean olan takana
const RAKO := 0.018  # selän ja nipun väli: juostessa selkä ja pää taipuvat vielä n. 1 cm nippua kohti
const VARTALO := ["pelvis", "spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r"]
const PAA := ["neck_01", "Head"]


## Yksi paalu. nauha = kuitunauha solmittuna maalatun pään alle (maastossa), nipussa ilman.
static func paalu(keltainen := false, nauha := true, siemen := 0) -> Node3D:
	var n := Node3D.new()
	n.name = "Merkkipaalu"
	var k := posmod(siemen, 4)
	Pikku._osa(n, "merkkipaalu%d%s" % [k, "k" if keltainen else "o"], func(m: Muoto) -> void: _rima(m, k, KELTAINEN if keltainen else ORANSSI))
	if nauha:
		Pikku._osa(n, "merkkipaalu_nauha%d" % (k % 2), func(m: Muoto) -> void: _nauha(m, k % 2))
	return n


static func _poikki(y: float, sx: float, sz: float, dx := 0.0, dz := 0.0) -> PackedVector3Array:
	var v := minf(0.0016, minf(sx, sz) * 0.45)  # särmän viiste
	var out := PackedVector3Array()
	for q: Vector2 in [Vector2(sx, -sz + v), Vector2(sx, sz - v), Vector2(sx - v, sz), Vector2(-sx + v, sz), Vector2(-sx, sz - v),
			Vector2(-sx, -sz + v), Vector2(-sx + v, -sz), Vector2(sx - v, -sz)]:
		out.append(Vector3(q.x + dx, y, q.y + dz))
	return out


static func _rima(m: Muoto, k: int, vari: Color) -> void:
	var puu := Kalusteet.puu(Color(0.80, 0.65, 0.43).darkened(0.05 * (k % 3)), 1, 0.8)
	var tuore := Kalusteet.puu(Color(0.90, 0.78, 0.56), 1, 0.85)  # kirveellä veistetty kärki on vaaleampi
	var kaari := 0.004 * (1.0 if k % 2 == 0 else -1.0)  # sahatavara on aina vähän kiero
	var keski := func(y: float) -> float: return kaari * sin(PI * y / PITUUS)
	var karki := 0.15 + 0.012 * k
	m.loft([_poikki(0.0, 0.004, 0.003, 0.003), _poikki(karki * 0.5, 0.0105, 0.0085, 0.002, 0.001), _poikki(karki, LEV, PAK, keski.call(karki))],
		tuore, true, 20.0)
	var renkaat := []
	for i in 7:
		var y := lerpf(karki, PITUUS - 0.17, i / 6.0)
		renkaat.append(_poikki(y, LEV, PAK, keski.call(y)))
	m.loft(renkaat, puu, false, 20.0)
	# Spraymaali: ohut sumureuna puun ja maalin välissä, sitten täysi väri päähän asti.
	var maali := Pikku._maali(vari, 0.7)
	var sumu := Pikku._maali(vari.lerp(Color(0.80, 0.65, 0.43), 0.45), 0.8)
	var y0 := PITUUS - 0.17
	m.loft([_poikki(y0, LEV, PAK, keski.call(y0)), _poikki(y0 + 0.022, LEV + 0.0002, PAK + 0.0002, keski.call(y0))], sumu, false, 20.0)
	m.loft([_poikki(y0 + 0.022, LEV + 0.0002, PAK + 0.0002, keski.call(y0)), _poikki(PITUUS - 0.003, LEV + 0.0002, PAK + 0.0002),
		_poikki(PITUUS, LEV - 0.002, PAK - 0.002)], maali, true, 20.0)


## Kuitunauha riman ympäri, solmu ja kaksi roikkuvaa päätä.
static func _nauha(m: Muoto, k: int) -> void:
	var kangas := Pikku._kaksipuolinen(Color(0.93, 0.20, 0.10), 0.85)
	var y0 := PITUUS - 0.215
	m.loft([_poikki(y0 - 0.012, LEV + 0.0015, PAK + 0.0015), _poikki(y0, LEV + 0.0032, PAK + 0.0032), _poikki(y0 + 0.012, LEV + 0.0015, PAK + 0.0015)],
		kangas, false, 60.0)
	var solmu := []
	for q: Array in [[-0.012, 0.006, 0.0035], [-0.007, 0.010, 0.006], [0.0, 0.012, 0.0075], [0.007, 0.010, 0.006], [0.012, 0.006, 0.0035]]:
		solmu.append(Muoto.soikio(Vector3(0.0, y0 + q[0], PAK + 0.006), Vector3(q[1], 0, 0), Vector3(0, 0, q[2]), 10))
	m.loft(solmu, kangas, true, 60.0)
	for s: float in [-1.0, 1.0]:
		var pit := (0.24 if s > 0.0 else 0.17) + 0.03 * k
		var g := []
		for i in 9:
			var t := i / 8.0
			var kesk := Vector3(s * (0.006 + 0.035 * sin(t * 1.7) + 0.006 * sin(t * 9.0 + k)), y0 - pit * t, PAK + 0.010 + 0.02 * sin(t * 2.2) + 0.007 * sin(t * 8.0 + s))
			var kierto := 0.5 * s * t + 0.5 * sin(t * 5.0 + k * 2.0)
			var lev := lerpf(0.006, 0.0125, minf(t * 5.0, 1.0))
			var poikki := Vector3(cos(kierto), 0.12 * s * sin(t * 6.0), sin(kierto)).normalized() * lev
			g.append(PackedVector3Array([kesk - poikki, kesk, kesk + poikki]))
		m.avoin(g, kangas, Vector3(0, 0, 1), 60.0)


## Paalunippu hahmon selkään: viisi paalua kahdessa kerroksessa, naruilla sidottuna, ja köysi oikean olan yli vasempaan kylkeen.
## Palauttaa nipun juuren (kiinni rinnassa, luu spine_03): näkyvyys siitä. null ilman näyttöä (pintaa ei voi mitata).
static func selkaan(ch: Node3D) -> Node3D:
	var n := Node3D.new()
	n.name = "Paalunippu"
	var ba: BoneAttachment3D = ch.attach("spine_03", n, Vector3.ZERO)
	ba.transform = ch.skeleton.get_bone_global_pose(ch.skeleton.find_bone("spine_03"))
	var pinta := Pose.limb_points(ch, n, VARTALO, 0, null, null, true)  # hahmon avaruuden suunnat: +Z = selkä, +X = oikea
	if pinta.is_empty():
		return n
	var koysi := _koyden_reitti(pinta)  # ilman päätä: köysi kulkee olalla
	pinta.append_array(Pose.limb_points(ch, n, PAA, 0, null, null, true))
	var m := Muoto.new()
	m.putki(Array(koysi), 0.0045, Kalusteet.kangas(NARU, 5), 7, 1, true)
	m.solmu(n, "Koysi")
	n.set_meta("koysi", koysi)
	# Nipun suunta: s = pitkittäin (ylös oikealle), u = poikittain. Selän päälle pienimmälle syvyydelle, jolla mikään piste ei jää sisään.
	var ak := Vector3(sin(KALLISTUS), cos(KALLISTUS), 0.0)
	var poik := Vector3(cos(KALLISTUS), -sin(KALLISTUS), 0.0)
	var keski := Vector3(0.03, 0.12, 0.0)
	var rajat: Array[Vector2] = []
	for p: Vector3 in pinta:
		var r := p - keski
		if p.z > -0.05 and absf(r.dot(poik)) < 0.09 and absf(r.dot(ak)) < PITUUS / 2.0 + 0.05:
			rajat.append(Vector2(r.dot(ak), p.z))
	for p: Vector3 in koysi:
		var r := p - keski
		if p.z > 0.0 and absf(r.dot(poik)) < 0.08:
			rajat.append(Vector2(r.dot(ak), p.z + 0.0045 - RAKO + 0.002))
	var paras := [INF, 0.0, 0.0]
	for i in 61:
		var kulma := (i - 30) * 0.012
		var a := -INF
		for q in rajat:
			a = maxf(a, q.y - kulma * q.x)
		var hinta := a + 0.12 * absf(kulma)
		if hinta < paras[0]:
			paras = [hinta, a, kulma]
	var nippu := Node3D.new()
	nippu.name = "Nippu"
	var y := (ak + Vector3(0, 0, paras[2])).normalized()
	var z := poik.cross(y).normalized()
	nippu.transform = Transform3D(Basis(poik, y, z), Vector3(keski.x, keski.y, paras[1] + RAKO))  # z = 0: nipun selänpuoleinen pinta
	n.add_child(nippu)
	_nippu(nippu)
	return n


## Nippu omassa avaruudessaan: origo keskellä selän puolella, +Y pitkittäin, +Z poispäin selästä.
static func _nippu(juuri: Node3D) -> void:
	var paikat := [Vector2(-0.0395, 0.0), Vector2(0.0, 0.0), Vector2(0.0395, 0.0), Vector2(-0.020, 0.0225), Vector2(0.0205, 0.0225)]
	for i in paikat.size():
		var p := paalu(false, false, i)
		p.position = Vector3(paikat[i].x, -PITUUS / 2.0 + [0.0, 0.018, -0.012, 0.01, -0.02][i], paikat[i].y + PAK)
		p.rotation.z = [0.004, -0.003, -0.005, 0.006, -0.004][i]
		juuri.add_child(p)
	var kehys := [Vector2(-0.0600, 0.0), Vector2(0.0600, 0.0), Vector2(0.0605, 0.021), Vector2(0.0415, 0.0455), Vector2(-0.0410, 0.0455), Vector2(-0.0605, 0.021)]
	var m := Muoto.new()
	var naru := Kalusteet.kangas(NARU.lightened(0.1), 5)
	var kierros := func(y: float, r: float, mat: Material, vino: float) -> void:
		var p := []
		for q: Vector2 in kehys:
			var ulos := (q - Vector2(0, 0.022)).normalized() * (r + 0.0005)
			p.append(Vector3(q.x + ulos.x, y + vino * q.x, maxf(q.y + ulos.y, r * 0.2)))
		m.putki(p, r, mat, 6, 1, true)
	for y0: float in [-0.34, 0.36]:  # paalinaru kolmesti ympäri, solmu ja päät
		for k in 3:
			kierros.call(y0 + k * 0.0055, 0.0022, naru, 0.03 * (k - 1))
		m.sorvi(Vector3(0.010, y0 + 0.005, 0.0465), Vector3(0, 0, 1), [Vector2(0, 0), Vector2(0.006, 0.001), Vector2(0.0065, 0.004), Vector2(0, 0.008)], naru, 8)
		for s: float in [-1.0, 1.0]:
			m.putki([Vector3(0.010, y0 + 0.005, 0.0505), Vector3(0.010 + s * 0.018, y0 - 0.008, 0.054), Vector3(0.010 + s * 0.026, y0 - 0.045, 0.049)], 0.002, naru, 5, 4)
	for k in 2:  # köysi nipun ympäri
		kierros.call(-0.012 + k * 0.0095, 0.0045, Kalusteet.kangas(NARU, 5), 0.10)
	m.solmu(juuri, "Narut")


## Köyden silmukka vartalon ympäri tasossa, joka kulkee oikean olan yli ja vasemman kyljen ali: leikkauksen kupera verho, koska
## kiristetty köysi ei seuraa kuoppia.
static func _koyden_reitti(pinta: PackedVector3Array) -> PackedVector3Array:
	var ola := Vector2(0.105, -INF)
	var kylki := Vector2(0.0, -0.17)
	for p in pinta:
		if absf(p.x - ola.x) < 0.015 and absf(p.z) < 0.10:
			ola.y = maxf(ola.y, p.y)
		if absf(p.y - kylki.y) < 0.02:
			kylki.x = minf(kylki.x, p.x)
	var e := (ola - kylki).normalized()
	var nor := Vector2(-e.y, e.x)
	var tasossa := PackedVector2Array()
	for p in pinta:
		var q := Vector2(p.x, p.y) - kylki
		if absf(q.dot(nor)) < 0.016 and q.dot(e) < ola.distance_to(kylki) + 0.03:
			tasossa.append(Vector2(q.dot(e), p.z))
	var verho := Geometry2D.convex_hull(tasossa)
	var ulos := Geometry2D.offset_polygon(verho, 0.010, Geometry2D.JOIN_ROUND)
	var reuna: PackedVector2Array = ulos[0] if not ulos.is_empty() else verho
	var pit := 0.0
	for i in reuna.size():
		pit += reuna[i].distance_to(reuna[(i + 1) % reuna.size()])
	var out := PackedVector3Array()
	var n := 60
	var matka := 0.0
	var i0 := 0
	for k in n:
		var kohde := pit * k / n
		while matka + reuna[i0].distance_to(reuna[(i0 + 1) % reuna.size()]) < kohde:
			matka += reuna[i0].distance_to(reuna[(i0 + 1) % reuna.size()])
			i0 = (i0 + 1) % reuna.size()
		var q := reuna[i0].move_toward(reuna[(i0 + 1) % reuna.size()], kohde - matka)
		var xy := kylki + e * q.x
		out.append(Vector3(xy.x, xy.y, q.y))
	return out


static var _nauha_mat: StandardMaterial3D


## Puomitusnauha pisteiden kautta: litteä, 5 cm korkea, punavalkoinen vinoraita. Yksi verkko koko välille.
static func puomitusnauha(pts: PackedVector3Array) -> MeshInstance3D:
	if _nauha_mat == null:
		var kuva := Image.create(64, 16, false, Image.FORMAT_RGB8)
		for x in 64:
			for y in 16:
				kuva.set_pixel(x, y, Color(0.90, 0.12, 0.08) if posmod(x + y, 64) < 32 else Color(0.96, 0.95, 0.92))
		kuva.generate_mipmaps()
		_nauha_mat = StandardMaterial3D.new()
		_nauha_mat.albedo_texture = ImageTexture.create_from_image(kuva)
		_nauha_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_nauha_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_nauha_mat.roughness = 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var l := 0.0
	for i in pts.size():
		var t := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var sivu := t.cross(Vector3.UP).normalized()
		var kier := 0.35 * sin(l * 0.9) * (0.0 if i == 0 or i == pts.size() - 1 else 1.0)  # nauha kiertyy vähän matkalla
		var yla := (Vector3.UP * cos(kier) + sivu * sin(kier)) * 0.025
		if i > 0:
			l += pts[i].distance_to(pts[i - 1])
		for s: float in [1.0, -1.0]:
			st.set_normal(sivu)
			st.set_uv(Vector2(l / 0.5, 0.5 - 0.5 * s))
			st.add_vertex(pts[i] + yla * s)
		if i > 0:
			for k: int in [0, 1, 2, 2, 1, 3]:
				st.add_index((i - 1) * 2 + k)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _nauha_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
