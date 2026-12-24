extends RefCounted
## Varpaankynnet MPFB-hahmolle (V-562): kynsilevyt jalkaterän (Feet-lisäosa) pinnasta, lakattuina tai luonnonvärisinä.
##
## MakeHumanin jalkaterässä on mallinnettu kynsi ja kynsivalli, mutta ihotekstuurissa kynsiä ei ole, ja meikkimaskin
## (meikki.gd, 1024 px) tarkkuus on pikkuvarpaan kynnessä vain 3 pikseliä. Siksi kynsi leikataan jalkaterän kolmioista
## omaksi verkokseen: rajat (RAJAT) on merkitty kerran UV-avaruudessa, ja ne käyvät kaikille rungoille, koska perusverkko on
## sama. Leikkauksen pisteiden paikka, normaali ja luupainot lasketaan kolmion kärjistä, joten levy seuraa jalkaterää.
const Lukko := preload("res://scripts/lukko.gd")
const NOSTO := 0.0003  # m: levy ihon pinnasta (lakan ja kynnen paksuus)
const YKS := 1e-5  # RAJAT-lukujen yksikkö (UV)
const PEILI_U := 38945  # vasemman ja oikean jalan UV-saarekkeet ovat peilikuvia: u' = PEILI_U - u
const KARKI := 0.82  # luonnonkynnen vaalea kärki alkaa tästä osuudesta kynnen pituutta
const LUONNON := Color(0.98, 0.8, 0.74)  # luonnonkynsi: ihon sävyn kerroin
## Kynnen raja (u, v, u, v, ...) isovarpaasta pikkuvarpaaseen, hahmon vasen jalka (+X).
const RAJAT := [
	[28019, 97608, 28103, 97641, 28196, 97682, 28302, 97744, 28372, 97809, 28315, 97972, 28224, 98124, 28126, 98250, 28074, 98282, 28002, 98291, 27867, 98231, 27764, 98148, 27726, 98084, 27738, 97976, 27827, 97777, 27936, 97663],
	[31148, 98577, 31204, 98566, 31264, 98556, 31320, 98549, 31372, 98548, 31407, 98582, 31421, 98661, 31401, 98823, 31337, 98846, 31284, 98854, 31199, 98861, 31160, 98846, 31136, 98778, 31123, 98645, 31141, 98618],
	[33465, 97831, 33511, 97806, 33591, 97769, 33692, 97734, 33721, 97763, 33705, 97860, 33687, 97889, 33654, 97928, 33611, 97950, 33568, 97964, 33533, 97954, 33502, 97941, 33475, 97883],
	[35298, 96274, 35321, 96222, 35360, 96163, 35407, 96099, 35444, 96065, 35477, 96058, 35521, 96102, 35551, 96149, 35562, 96192, 35516, 96268, 35469, 96329, 35423, 96366, 35377, 96357, 35313, 96315],
	[36208, 94311, 36205, 94244, 36221, 94163, 36240, 94098, 36293, 94087, 36363, 94098, 36411, 94119, 36455, 94153, 36479, 94202, 36480, 94262, 36463, 94308, 36425, 94327, 36374, 94334, 36307, 94332, 36248, 94324],
]
static var _verkot := {}  # jalkaterän verkko -> kynsien verkko


## Kynnet jalkaterään. lakka = kynsilakan väri (alfa 0 = ei lakkaa: luonnonkynsi ihon sävyyn).
static func liita(feet: MeshInstance3D, iho: Color, lakka := Color(0, 0, 0, 0)) -> MeshInstance3D:
	if not Lukko.on(_verkot, feet.mesh):
		Lukko.aseta(_verkot, feet.mesh, _rakenna(feet.mesh))
	var mesh: ArrayMesh = Lukko.hae(_verkot, feet.mesh)
	if mesh == null:
		return null
	var mi := MeshInstance3D.new()
	mi.name = "Varpaankynnet"
	mi.mesh = mesh
	mi.skin = feet.skin
	var m := StandardMaterial3D.new()
	if lakka.a > 0.01:
		m.albedo_color = Color(lakka, 1.0)
		m.roughness = 0.18
		m.clearcoat_enabled = true
		m.clearcoat_roughness = 0.1
	else:
		m.albedo_color = iho * LUONNON
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.38
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	feet.add_child(mi)  # näkyy ja piiloutuu jalkaterän mukana
	mi.skeleton = mi.get_path_to(feet.get_node(feet.skeleton))
	return mi


static func _rakenna(jalka: ArrayMesh) -> ArrayMesh:
	var a := jalka.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var bo: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var we: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	if v.is_empty() or uv.is_empty() or bo.is_empty():
		return null
	var per := bo.size() / v.size()
	var rajat: Array[PackedVector2Array] = []
	var alueet: Array[Rect2] = []
	for peili in 2:
		for r: Array in RAJAT:
			var p := _silota(r, peili == 1)
			var alue := Rect2(p[0], Vector2.ZERO)
			for q in p:
				alue = alue.expand(q)
			rajat.append(p)
			alueet.append(alue)
	var kaikki := alueet[0]
	for r in alueet:
		kaikki = kaikki.merge(r)
	var ov := PackedVector3Array()
	var on := PackedVector3Array()
	var ob := PackedInt32Array()
	var ow := PackedFloat32Array()
	var oi := PackedInt32Array()
	var kynsi := PackedInt32Array()  # pisteen kynsi (0–9): kärjen väri
	for t in range(0, ix.size(), 3):
		var k: Array[int] = [ix[t], ix[t + 1], ix[t + 2]]
		var u0 := uv[k[0]] / YKS
		if not kaikki.grow(400.0).has_point(u0):
			continue
		var kolmio := PackedVector2Array([u0, uv[k[1]] / YKS, uv[k[2]] / YKS])
		var laatikko := Rect2(kolmio[0], Vector2.ZERO).expand(kolmio[1]).expand(kolmio[2])
		for r in rajat.size():
			if not alueet[r].intersects(laatikko, true):
				continue
			for pala: PackedVector2Array in Geometry2D.intersect_polygons(kolmio, rajat[r]):
				var osat := Geometry2D.triangulate_polygon(pala)
				if osat.is_empty():
					continue
				var alku := ov.size()
				for q in pala:
					var w := _paino(q, kolmio)
					var nn := (n[k[0]] * w.x + n[k[1]] * w.y + n[k[2]] * w.z).normalized()
					ov.append(v[k[0]] * w.x + v[k[1]] * w.y + v[k[2]] * w.z + nn * NOSTO)
					on.append(nn)
					kynsi.append(r)
					_luut(ob, ow, k, w, bo, we, per)
				# Kiertosuunta jalkaterän kolmiosta (paikat, ei UV: peilatussa saarekkeessa kierto on toinen).
				var suunta := (v[k[1]] - v[k[0]]).cross(v[k[2]] - v[k[0]])
				for o in range(0, osat.size(), 3):
					var i0 := alku + osat[o]
					var i1 := alku + osat[o + 1]
					var i2 := alku + osat[o + 2]
					if (ov[i1] - ov[i0]).cross(ov[i2] - ov[i0]).dot(suunta) < 0.0:
						var x := i1
						i1 = i2
						i2 = x
					oi.append_array(PackedInt32Array([i0, i1, i2]))
	if oi.is_empty():
		return null
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = ov
	arr[Mesh.ARRAY_NORMAL] = on
	arr[Mesh.ARRAY_COLOR] = _varit(ov, kynsi)
	arr[Mesh.ARRAY_BONES] = ob
	arr[Mesh.ARRAY_WEIGHTS] = ow
	arr[Mesh.ARRAY_INDEX] = oi
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Raja yksikköinä YKS, kulmat kerran pyöristettyinä (Chaikin); peili = oikean jalan saareke.
static func _silota(r: Array, peili: bool) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(0, r.size(), 2):
		p.append(Vector2(PEILI_U - float(r[i]) if peili else float(r[i]), float(r[i + 1])))
	var out := PackedVector2Array()
	for i in p.size():
		var q := p[(i + 1) % p.size()]
		out.append(p[i].lerp(q, 0.25))
		out.append(p[i].lerp(q, 0.75))
	return out


## Pisteen q painokertoimet kolmion kärjille.
static func _paino(q: Vector2, k: PackedVector2Array) -> Vector3:
	var a := k[1] - k[0]
	var b := k[2] - k[0]
	var d := a.cross(b)
	if absf(d) < 1e-6:
		return Vector3(1, 0, 0)
	var s := clampf((q - k[0]).cross(b) / d, 0.0, 1.0)
	var t := clampf(a.cross(q - k[0]) / d, 0.0, 1.0 - s)
	return Vector3(1.0 - s - t, s, t)


## Neljä painavinta luuta kolmion kärkien painoista.
static func _luut(ob: PackedInt32Array, ow: PackedFloat32Array, k: Array[int], w: Vector3, bo: PackedInt32Array, we: PackedFloat32Array, per: int) -> void:
	var summa := {}
	for c in 3:
		for e in per:
			var p := we[k[c] * per + e] * w[c]
			if p > 0.0:
				var l := bo[k[c] * per + e]
				summa[l] = float(summa.get(l, 0.0)) + p
	var parhaat := summa.keys()
	parhaat.sort_custom(func(x: int, y: int) -> bool: return summa[x] > summa[y])
	var yht := 0.0
	for e in mini(4, parhaat.size()):
		yht += summa[parhaat[e]]
	for e in 4:
		var on_luu := e < parhaat.size() and yht > 0.0
		ob.append(int(parhaat[e]) if on_luu else 0)
		ow.append(float(summa[parhaat[e]]) / yht if on_luu else 0.0)


## Luonnonkynnen sävy: kärki (varpaan pää, +Z) vaaleampi kuin kynnen levy.
static func _varit(ov: PackedVector3Array, kynsi: PackedInt32Array) -> PackedColorArray:
	var lo := {}
	var hi := {}
	for i in ov.size():
		var z := ov[i].z
		lo[kynsi[i]] = minf(lo.get(kynsi[i], INF), z)
		hi[kynsi[i]] = maxf(hi.get(kynsi[i], -INF), z)
	var out := PackedColorArray()
	for i in ov.size():
		var t := (ov[i].z - float(lo[kynsi[i]])) / maxf(float(hi[kynsi[i]]) - float(lo[kynsi[i]]), 1e-5)
		out.append(Color(0.9, 0.86, 0.85).lerp(Color.WHITE, smoothstep(KARKI - 0.06, KARKI + 0.04, t)))
	return out
