extends RefCounted
## Sukat MPFB-hahmolle (look.sukat = väri, look.sukka_raidat = varren raitojen väri; V-232). MakeHumanissa ei ole sukkaa.
##
## Verkko lasketaan jalkaterästä (Feet-lisäosa, lepoasento, +Z = varpaat):
## - kantapää, jalkapöytä ja varsi: jalkaterän pinta PAKSUUS verran ulospäin
## - kärki: varpaat ovat yhdessä pussissa, joka on varpaiden pisteiden kupera verho (kuin kireä kangas): SUUNTIA tukitasoa
##   rajaa sen, joten jokainen varpaan piste on varmasti sisällä. Pussin alku sulautuu jalkaterän pintaan (LIITOS).
## Kärjen pisteet saavat lähimmän jalkaterän pisteen luupainot, joten kärki taipuu päkiästä varpaiden mukana.
## UV = (neuloksen matka varren suusta varpaisiin m, 0), UV2 = (korkeus varren suusta alaspäin m, matka varpaista m).
const Lukko := preload("res://scripts/lukko.gd")
const SHADER := "res://shaders/mpfb_sukka.gdshader"
const PAKSUUS := 0.0016
const KARKI_ALKU := 0.56  # kärkipussi alkaa tästä osuudesta jalan pituutta (kannasta)
const LIITOS := 0.16  # pussin alku sulautuu jalkaterän pintaan tällä matkalla (osuus jalan pituudesta)
const N := 44  # pisteitä poikkileikkauksen ympäri
const LITTEYS := 2.0  # jalkaterä on leveä ja matala: säteet tihenevät sivuille, missä kehä kaartuu jyrkimmin
const RIVIT := 22  # poikkileikkauksia kärjessä
const SUUNTIA := 340  # tukitasoja kuperassa verhossa
static var _verkot := {}  # jalkaterän verkko -> sukan verkko


static func liita(feet: MeshInstance3D, vari: Color, raidat := Color(0, 0, 0, 0)) -> void:
	if not Lukko.on(_verkot, feet.mesh):
		Lukko.aseta(_verkot, feet.mesh, _rakenna(feet.mesh))
	var mesh: ArrayMesh = Lukko.hae(_verkot, feet.mesh)
	var m := ShaderMaterial.new()
	m.shader = load(SHADER)
	m.set_shader_parameter("vari", vari)
	m.set_shader_parameter("raidat", raidat)
	if mesh != null:
		feet.mesh = mesh
	feet.material_override = m


static func _rakenna(jalka: ArrayMesh) -> ArrayMesh:
	var a := jalka.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var bo: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var we: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	if v.is_empty() or bo.is_empty():
		return null
	var per := bo.size() / v.size()
	var z0 := INF
	var z1 := -INF
	var y1 := -INF
	var zs := -INF  # säären etupinta: siitä eteenpäin neulos kulkee jalkapöytää pitkin
	for p in v:
		if p.y < 0.05:
			z0 = minf(z0, p.z)
		else:
			zs = maxf(zs, p.z if p.y > 0.12 else -INF)
		z1 = maxf(z1, p.z)
		y1 = maxf(y1, p.y)
	var pit := z1 - z0
	var raja := z0 + KARKI_ALKU * pit
	# Takaosa ja varsi: jalkaterän kolmiot, joista varpaat (kärjen sisällä) jätetään pois.
	var kartta := PackedInt32Array()
	kartta.resize(v.size())
	kartta.fill(-1)
	var ov := PackedVector3Array()
	var on := PackedVector3Array()
	var ou := PackedVector2Array()
	var os := PackedVector2Array()
	var ob := PackedInt32Array()
	var ow := PackedFloat32Array()
	var oi := PackedInt32Array()
	for t in range(0, ix.size(), 3):
		if minf(v[ix[t]].z, minf(v[ix[t + 1]].z, v[ix[t + 2]].z)) > raja + (LIITOS + 0.03) * pit:
			continue
		for e in 3:
			var i := ix[t + e]
			if kartta[i] < 0:
				kartta[i] = ov.size()
				ov.append(v[i] + n[i] * PAKSUUS)
				on.append(n[i])
				ou.append(Vector2(y1 - v[i].y, z1 - v[i].z))
				os.append(Vector2(y1 - v[i].y + maxf(v[i].z - zs, 0.0), 0.0))
				ob.append_array(bo.slice(i * per, (i + 1) * per))
				ow.append_array(we.slice(i * per, (i + 1) * per))
			oi.append(kartta[i])
	for puoli: float in [1.0, -1.0]:
		_karki(puoli, v, n, bo, we, per, raja, pit * LIITOS, y1, zs, ov, on, ou, os, ob, ow, oi)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = ov
	arr[Mesh.ARRAY_NORMAL] = on
	arr[Mesh.ARRAY_TEX_UV] = os
	arr[Mesh.ARRAY_TEX_UV2] = ou
	arr[Mesh.ARRAY_BONES] = ob
	arr[Mesh.ARRAY_WEIGHTS] = ow
	arr[Mesh.ARRAY_INDEX] = oi
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, jalka.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
	return m


## Yhden jalan kärkipussi.
static func _karki(puoli: float, v: PackedVector3Array, n: PackedVector3Array, bo: PackedInt32Array, we: PackedFloat32Array, per: int, raja: float, liitos: float,
		y1: float, zs: float, ov: PackedVector3Array, on: PackedVector3Array, ou: PackedVector2Array, os: PackedVector2Array,
		ob: PackedInt32Array, ow: PackedFloat32Array, oi: PackedInt32Array) -> void:
	var pts := PackedInt32Array()
	var zp := -INF
	for i in v.size():
		if v[i].x * puoli > 0.0 and v[i].z > raja - 0.004:
			pts.append(i)
			zp = maxf(zp, v[i].z)
	if pts.size() < 50:
		return
	# Keskiviiva: päkiän poikkileikkauksen keskikohdasta kärjen (etummaiset 6 mm) keskikohtaan.
	var c0 := _keski(v, pts, raja - 0.004, raja + 0.006)
	var c1 := _keski(v, pts, zp - 0.006, zp)
	# Kupera verho tukitasoina: n · p <= h(n) kaikille varpaiden pisteille (suunnat tasaisesti pallolla, Fibonaccin kierre).
	var ns := PackedVector3Array()
	var hs := PackedFloat32Array()
	for k in SUUNTIA:
		var nz := 1.0 - 1.25 * (k + 0.5) / SUUNTIA  # taaksepäin osoittavia suuntia ei tarvita (pussi on takaa auki)
		var keha := sqrt(maxf(1.0 - nz * nz, 0.0))
		var nn := Vector3(cos(k * 2.399963) * keha, sin(k * 2.399963) * keha, nz)
		var h := -INF
		for i in pts:
			h = maxf(h, nn.dot(v[i]))
		ns.append(nn)
		hs.append(h + PAKSUUS)
	# Jalkaterän oma poikkileikkaus pussin alussa: siihen pussi sulautuu.
	var iho := PackedFloat32Array()
	iho.resize(N)
	for i in pts:
		if v[i].z < raja + 0.008:
			var d := Vector2(v[i].x, v[i].y) - c0
			var k := posmod(roundi(atan2(d.y * LITTEYS, d.x) / TAU * N), N)
			iho[k] = maxf(iho[k], d.length())
	var alku := ov.size()
	var ihon := PackedInt32Array()  # pussin pisteen lähin jalkaterän piste: liitoksessa normaali liukuu sen normaalista
	var z_loppu := zp + PAKSUUS * 0.97
	for r in RIVIT:
		var t := float(r) / (RIVIT - 1)
		var z := lerpf(raja, z_loppu, 1.0 - pow(1.0 - t, 2.0))  # tiheämmin kärkeä kohti
		var c := c0.lerp(c1, clampf((z - raja) / (zp - raja), 0.0, 1.0))
		var o := Vector3(c.x, c.y, z)
		var u := smoothstep(0.0, liitos, z - raja)
		for k in N:
			var th := TAU * k / N
			var d := Vector3(cos(th), sin(th) / LITTEYS, 0.0).normalized()
			var s := 0.2
			for q in SUUNTIA:
				var nd := ns[q].dot(d)
				if nd > 0.02:
					s = minf(s, maxf(hs[q] - ns[q].dot(o), 0.0) / nd)
			if u < 1.0 and iho[k] > 0.0:
				s = lerpf(minf(iho[k] - 0.001, s), s, u)
			var p := o + d * s
			ov.append(p)
			on.append(d)
			ou.append(Vector2(y1 - p.y, maxf(zp - p.z, 0.0)))
			os.append(Vector2(y1 - p.y + maxf(p.z - zs, 0.0), 0.0))
			var lahin := pts[0]
			var paras := INF
			for q in range(0, pts.size(), 2):  # joka toinen riittää: painot muuttuvat varpaissa hitaasti
				var e := v[pts[q]].distance_squared_to(p)
				if e < paras:
					paras = e
					lahin = pts[q]
			ihon.append(lahin)
			ob.append_array(bo.slice(lahin * per, (lahin + 1) * per))
			ow.append_array(we.slice(lahin * per, (lahin + 1) * per))
	for r in RIVIT - 1:
		for k in N:
			var i0 := alku + r * N + k
			var i1 := alku + r * N + (k + 1) % N
			oi.append_array(PackedInt32Array([i0, i1, i0 + N, i1, i1 + N, i0 + N]))
	# Kärjen umpipää: viimeinen rengas on lähes piste, keskipiste sulkee sen.
	var paa := ov.size()
	var viim := alku + (RIVIT - 1) * N
	ov.append(Vector3(c1.x, c1.y, zp + PAKSUUS))
	on.append(Vector3(0, 0, 1))
	ou.append(Vector2(y1 - c1.y, 0.0))
	os.append(os[viim])
	ob.append_array(ob.slice(viim * per, (viim + 1) * per))
	ow.append_array(ow.slice(viim * per, (viim + 1) * per))
	for k in N:
		oi.append_array(PackedInt32Array([viim + k, viim + (k + 1) % N, paa]))
	# Normaalit pinnasta: naapuripisteiden erotuksista renkaan ympäri ja pituussuunnassa.
	for r in RIVIT:
		for k in N:
			var i := alku + r * N + k
			var ymp := ov[alku + r * N + (k + 1) % N] - ov[alku + r * N + (k + N - 1) % N]
			var pitk := ov[alku + mini(r + 1, RIVIT - 1) * N + k] - ov[alku + maxi(r - 1, 0) * N + k]
			var nn := ymp.cross(pitk).normalized()
			if nn.length() < 0.5:
				nn = Vector3(0, 0, 1)
			elif nn.dot(on[i] + Vector3(0, 0, 0.2)) < 0.0:
				nn = -nn
			var u := smoothstep(0.35, 1.0, clampf((ov[i].z - raja) / liitos, 0.0, 1.0))
			on[i] = n[ihon[r * N + k]].lerp(nn, u).normalized()


static func _keski(v: PackedVector3Array, pts: PackedInt32Array, za: float, zb: float) -> Vector2:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for i in pts:
		if v[i].z >= za and v[i].z <= zb:
			lo = lo.min(Vector2(v[i].x, v[i].y))
			hi = hi.max(Vector2(v[i].x, v[i].y))
	return (lo + hi) * 0.5
