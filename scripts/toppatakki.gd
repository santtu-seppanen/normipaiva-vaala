extends RefCounted
## Toppatakki ja kintaat talvikohtauksiin (penkkarit, ratsian talviasu; docs/vaatteet.md). Takki muotoillaan pitkähihaisesta
## paidasta (cloth_fit.gd on jo laskenut helman): pinta siirtyy ulospäin täytteen verran, helmassa ja hihansuissa on kireä
## resori, jonka yli täyte pullistuu, ja vaakatikkaus kuristaa täytteen kanaviin. Kuosin (kaarroke, raita, vetoketju, tikkaus,
## taskut) piirtää mpfb_cloth.gdshader (paita 11). Pystykaulus on oma täytetty rengas kaulan ympärillä.
## look.toppa = true tai {"paksuus": täyte (m), "tikki": tikkausväli (m, 0 = sileä), "kaarroke": hartioiden väri,
## "raita": kaarrokkeen reunaraita, "kaulus": pystykauluksen korkeus (m, 0 = ei)}. look.kintaat = kintaiden väri, look.huivi = huivin väri.

const Lukko := preload("res://scripts/lukko.gd")
const ClothFit := preload("res://scripts/cloth_fit.gd")
const KangasLepo := preload("res://scripts/kangas_lepo.gd")

const PAKSUUS := 0.024  # täyte vartalossa (m)
const HIHA := 0.68  # hihan täyte vartaloon verrattuna
const KYLKI := 0.4  # täyte kainalon alla ja hihan alapinnassa: käsi mahtuu kyljen viereen
const TIKKI := 0.082  # vaakatikkausten väli (m)
const KURO := 0.45  # tikkaus painaa täytteestä näin suuren osan
const RESORI := 0.050  # helman ja hihansuun resorin korkeus (m)
const PULLISTUS := 0.007  # täyte pullistuu resorin yli (m)
const KAULUS := 0.056
const HUIVI := 0.072  # huivin korkeus (m)
const KINNAS := 0.0026  # kintaan neuloksen paksuus (m)
const KINNAS_MASKI := "res://assets/characters/mpfb/tex/kinnas_peitto.png"  # tools/paita_peitto.py
const SUU := 0.0065  # hihansuun resori näin kaukana ranteen ihosta (m), mahtuu kintaan päälle

static var _verkot := {}


static func arvot(look: Dictionary) -> Dictionary:
	var t: Variant = look.get("toppa", false)
	return t if t is Dictionary else {}


## Paidan verkko toppatakiksi (character.gd, ClothFit.shirt on jo ajettu).
static func muotoile(mi: MeshInstance3D, sk: Skeleton3D, body: MeshInstance3D, look: Dictionary) -> void:
	var d := arvot(look)
	var paksuus := float(d.get("paksuus", PAKSUUS))
	var tikki := float(d.get("tikki", TIKKI))
	var avain := "%s|%.3f|%.3f" % [ClothFit._id(mi.mesh), paksuus, tikki]
	if not Lukko.on(_verkot, avain):
		var m := _tee(mi.mesh, sk, body.mesh, paksuus, tikki)
		m.set_meta("fit_id", "toppa/" + avain)
		Lukko.aseta(_verkot, avain, m)
	mi.mesh = Lukko.hae(_verkot, avain)
	var sm := mi.material_override as ShaderMaterial
	var ab := mi.mesh.get_aabb()
	var pm: Vector4 = sm.get_shader_parameter("pmitat")
	sm.set_shader_parameter("pmitat", Vector4(pm.x, pm.y, ab.position.y, ab.end.x))


## Takin värit ja tikkaus paidan materiaaliin (perusvaate.gd paita, ennen kaulusta: kaarroke kopioi materiaalin).
static func kuosi(sm: ShaderMaterial, look: Dictionary) -> void:
	var d := arvot(look)
	var pohja: Color = look.get("shirt", Color(0.3, 0.3, 0.35))
	sm.set_shader_parameter("toppa", Vector4(float(d.get("tikki", TIKKI)), 1.0 if d.has("kaarroke") else 0.0, RESORI, 0.0))
	sm.set_shader_parameter("kuosi2", d.get("kaarroke", pohja))
	sm.set_shader_parameter("kuosi3", d.get("raita", pohja))
	sm.set_shader_parameter("rough", 0.7)


static func _tee(src: Mesh, sk: Skeleton3D, iho: Mesh, paksuus: float, tikki: float) -> ArrayMesh:
	var pinta := iho.generate_triangle_mesh()
	var kyyn := sk.get_bone_global_rest(sk.find_bone("lowerarm_l")).origin
	var kasi := sk.get_bone_global_rest(sk.find_bone("hand_l")).origin
	var olka := sk.get_bone_global_rest(sk.find_bone("upperarm_l")).origin
	var kaula := sk.get_bone_global_rest(sk.find_bone("neck_01")).origin
	var ab := src.get_aabb()
	var ox := absf(olka.x)
	var out := ArrayMesh.new()
	for si in src.get_surface_count():
		var arr := src.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var h := _hitsi(v)  # saumojen kaksoispisteet liikkuvat yhdessä
		var ulos := _tasoita(v, n, ix, h, 2)
		# Täyte ilman tikkausta: normaalit lasketaan tästä pinnasta, tikkauksen varjostus tulee varjostimesta.
		for i in v.size():
			var p := v[i]
			var nn := ulos[i]
			var hiha := smoothstep(ox - 0.03, ox + 0.06, absf(p.x)) * smoothstep(olka.y - 0.24, olka.y - 0.18, p.y)  # leveä helma ei ole hiha
			var alla := lerpf(smoothstep(olka.y - 0.03, olka.y - 0.09, p.y) * smoothstep(0.75, 0.95, absf(nn.x)) * smoothstep(olka.y - 0.42, olka.y - 0.25, p.y),
				smoothstep(-0.35, -0.85, nn.y), hiha)
			var t := paksuus * lerpf(1.0, HIHA, hiha) * lerpf(1.0, KYLKI, alla)
			# Kaulan juuressa täyte alkaa nollasta: pääntien reuna pysyy kaarrokkeen pinnassa kauluksen alla.
			t *= smoothstep(0.07, 0.23, Vector3(p.x, (p.y - kaula.y + 0.045) * 0.8, p.z - kaula.z).length())
			var res := lerpf(p.y - ab.position.y, ab.end.x - absf(p.x), 1.0 if hiha > 0.5 else 0.0)
			t = lerpf(0.0, t + PULLISTUS * smoothstep(RESORI + 0.10, RESORI + 0.02, res), smoothstep(RESORI - 0.006, RESORI + 0.018, res))
			v[i] = p + nn * t
			if hiha > 0.5 and res < RESORI + 0.012:
				# Kireä hihansuu: ranteen ihon viereen (säde kyynärvarren akselille), resorin yläpäässä takaisin täytteen alle.
				var s := signf(p.x)
				var a := Vector3(kyyn.x * s, kyyn.y, kyyn.z)
				var b := Vector3(kasi.x * s, kasi.y, kasi.z)
				var kesk := a + (b - a) * ((v[i].x - a.x) / (b.x - a.x))
				var suunta := (v[i] - kesk).normalized()
				var os := pinta.intersect_ray(kesk + suunta * 0.12, -suunta)
				if not os.is_empty():
					var tavoite: Vector3 = kesk + suunta * ((os.position as Vector3).distance_to(kesk) + SUU)
					if tavoite.distance_to(kesk) < v[i].distance_to(kesk):
						v[i] = v[i].lerp(tavoite, smoothstep(RESORI + 0.012, RESORI - 0.012, res))
		n = _normaalit(v, ix, h, n)
		if tikki > 0.0:
			for i in v.size():
				v[i] -= n[i] * paksuus * KURO * _kuro(v[i], n[i], olka, ox, tikki, minf(v[i].y - ab.position.y, ab.end.x - absf(v[i].x)))
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_TANGENT] = null
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, (src as ArrayMesh).surface_get_format(si) & ClothFit.KANAVAT)
		out.surface_set_material(si, src.surface_get_material(si))
	return out


## Tikkauksen kuristus 0..1 (1 = sauman kohdalla): vartalossa kanavat ovat korkeuden, hihassa pituuden mukaan (sama jako kuin
## varjostimessa). Hartioiden kaarroke on sileä.
static func _kuro(p: Vector3, n: Vector3, olka: Vector3, ox: float, tikki: float, res: float) -> float:
	var hihassa := absf(p.x) > ox + 0.02 and p.y > olka.y - 0.2
	var t := (absf(p.x) if hihassa else p.y) / tikki
	var k := absf(t - floorf(t) - 0.5) * 2.0
	var w := smoothstep(RESORI, RESORI + 0.02, res)
	if not hihassa:
		w *= smoothstep(olka.y - 0.075, olka.y - 0.10, p.y) * smoothstep(0.8, 0.5, n.y)
	return (1.0 - sqrt(maxf(1.0 - k * k, 0.0))) * w


## Sama paikka = sama hitsattu piste.
static func _hitsi(v: PackedVector3Array) -> PackedInt32Array:
	var h := PackedInt32Array()
	h.resize(v.size())
	var nahty := {}
	for i in v.size():
		var k := Vector3i((v[i] * 20000.0).round())
		h[i] = nahty.get_or_add(k, i)
	return h


## Normaalit tasoitettuna naapureiden yli: täyte ei toista vartalon kuoppia.
static func _tasoita(_v: PackedVector3Array, n: PackedVector3Array, ix: PackedInt32Array, h: PackedInt32Array, kierroksia: int) -> PackedVector3Array:
	var a := PackedVector3Array()
	a.resize(n.size())
	for i in n.size():
		a[h[i]] += n[i]
	for i in n.size():
		a[i] = a[i].normalized() if h[i] == i else Vector3.ZERO
	for k in kierroksia:
		var b := a.duplicate()
		for t in range(0, ix.size(), 3):
			var q := [h[ix[t]], h[ix[t + 1]], h[ix[t + 2]]]
			var s: Vector3 = a[q[0]] + a[q[1]] + a[q[2]]
			for j in 3:
				b[q[j]] += s * 0.34
		for i in b.size():
			a[i] = b[i].normalized() if h[i] == i else Vector3.ZERO
	for i in n.size():
		a[i] = a[h[i]]
	return a


static func _normaalit(v: PackedVector3Array, ix: PackedInt32Array, h: PackedInt32Array, vanha: PackedVector3Array) -> PackedVector3Array:
	var a := PackedVector3Array()
	a.resize(v.size())
	for t in range(0, ix.size(), 3):
		var f := (v[ix[t + 1]] - v[ix[t]]).cross(v[ix[t + 2]] - v[ix[t]])
		for j in 3:
			a[h[ix[t + j]]] += f
	var samat := 0.0
	for i in v.size():
		samat += a[h[i]].normalized().dot(vanha[i])
	var ulos := PackedVector3Array()
	ulos.resize(v.size())
	for i in v.size():
		var q := a[h[i]].normalized() * (1.0 if samat >= 0.0 else -1.0)
		ulos[i] = q if q.length() > 0.5 else vanha[i]
	return ulos


# --- Pystykaulus ---

## Täytetty pystykaulus kaulan ympäri (character.gd: kaarroke on jo lisätty ja uniform kaulam asetettu).
static func kaulus(sk: Skeleton3D, body: MeshInstance3D, paita: MeshInstance3D, look: Dictionary) -> void:
	var kork := float(arvot(look).get("kaulus", KAULUS))
	var sm := paita.material_override as ShaderMaterial
	var km: Variant = sm.get_shader_parameter("kaulam")
	if kork <= 0.0 or not km is Vector4 or (km as Vector4).z <= 0.0:
		return
	var avain := "kaulus|%s|%.3f" % [ClothFit._id(paita.mesh), kork]
	if not Lukko.on(_verkot, avain):
		Lukko.aseta(_verkot, avain, _kaulusrengas(sk, km, kork, paita.mesh.generate_triangle_mesh(), body.mesh.generate_triangle_mesh()))
	var mi := MeshInstance3D.new()
	mi.name = "Toppakaulus"
	mi.mesh = Lukko.hae(_verkot, avain)
	mi.skin = body.skin
	mi.transform = body.transform
	var m: ShaderMaterial = sm.duplicate()
	m.set_shader_parameter("pt", Vector4.ZERO)
	m.set_shader_parameter("reuna_alas", 0.0)
	var t: Vector4 = m.get_shader_parameter("toppa")
	m.set_shader_parameter("toppa", Vector4(t.x, t.y, t.z, (km as Vector4).x))
	mi.material_override = m
	sk.add_child(mi)
	mi.skeleton = mi.get_path_to(sk)


## Neulehuivi kaulan ympäri, päät takin alla (look.huivi = väri): sama rengas laskoksilla. Paidan kaulus jää huivin alle.
static func huivi(sk: Skeleton3D, body: MeshInstance3D, paita: MeshInstance3D, vari: Color) -> void:
	var km: Variant = (paita.material_override as ShaderMaterial).get_shader_parameter("kaulam")
	if not km is Vector4 or (km as Vector4).z <= 0.0:
		return
	var avain := "huivi|%s" % ClothFit._id(paita.mesh)
	if not Lukko.on(_verkot, avain):
		Lukko.aseta(_verkot, avain, _kaulusrengas(sk, km, HUIVI, paita.mesh.generate_triangle_mesh(), body.mesh.generate_triangle_mesh(), 0.0055))
	var mi := MeshInstance3D.new()
	mi.name = "Huivi"
	mi.mesh = Lukko.hae(_verkot, avain)
	mi.skin = body.skin
	mi.transform = body.transform
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/mpfb_cloth.gdshader")
	sm.set_shader_parameter("color", vari)
	sm.set_shader_parameter("rough", 0.95)
	sm.set_shader_parameter("neulos", 2.0)
	sm.set_shader_parameter("kaulam", km)
	mi.material_override = sm
	sk.add_child(mi)
	mi.skeleton = mi.get_path_to(sk)


## laskos = huivin poimujen syvyys (m), 0 = takin kaulus. Juuri istuu takin pinnassa joka suunnassa (säde alas), jotta kaulus ei leiju rinnan edessä ja vetoketju jatkuu.
static func _kaulusrengas(sk: Skeleton3D, km: Vector4, kork: float, takki: TriangleMesh, iho: TriangleMesh, laskos := 0.0) -> ArrayMesh:
	const N := 48
	# Poikkileikkaus: x = etäisyys kaulan ihosta, y = korkeus kauluksen juuresta (osuus korkeudesta). Alareuna on takin alla.
	var profiili: Array[Vector2] = [Vector2(0.066, -0.42), Vector2(0.055, -0.16), Vector2(0.050, 0.06), Vector2(0.049, 0.28), Vector2(0.044, 0.47), Vector2(0.045, 0.66), Vector2(0.041, 0.85),
		Vector2(0.034, 0.97), Vector2(0.026, 1.0), Vector2(0.019, 0.95), Vector2(0.015, 0.78), Vector2(0.014, 0.45), Vector2(0.014, 0.05), Vector2(0.011, -0.5)]
	const ULKO := 5  # profiilin alimmat ulkopinnan rivit, jotka väistävät takin pintaa
	var kaula := sk.find_bone("neck_01")
	var rinta := sk.find_bone("spine_03")
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var bo := PackedInt32Array()
	var we := PackedFloat32Array()
	var ix := PackedInt32Array()
	var pinnat: Array[TriangleMesh] = [takki, iho]
	var suunnat := PackedVector2Array()  # x sivulle, y eteen (+Z = etu lepoasennossa)
	var sateet := PackedFloat32Array()  # kaulan säde
	var pohja := PackedFloat32Array()  # takin pinnan korkeus kauluksen juuressa
	for i in N:
		var s := Vector2(sin(TAU * i / N), cos(TAU * i / N))
		suunnat.append(s)
		sateet.append(km.z * km.w / Vector2(s.x * km.w, s.y * km.z).length() + 0.006 * (0.5 + 0.5 * s.y))  # edessä leuan alla väljempi
		var r := sateet[i] + 0.060
		var y := km.x - 0.06
		for t in pinnat:
			var os := t.intersect_ray(Vector3(s.x * r, km.x + 0.06, km.y + s.y * r), Vector3.DOWN)
			if not os.is_empty():
				y = maxf(y, (os.position as Vector3).y)
		pohja.append(minf(y, km.x + 0.02))
	pohja = _rengas_tasoita(pohja, 6)
	# Ulkopinta kulkee joka korkeudella takin pinnan ulkopuolella (säde sivulta), vain alin rivi on sen sisällä: raja on tasainen
	# viiva eikä rinta työnny kauluksen läpi.
	var ulko: Array[PackedFloat32Array] = []
	for j in ULKO:
		var rivi := PackedFloat32Array()
		for i in N:
			var s := suunnat[i]
			var y := _kaulus_y(pohja[i], km.x, s.y, kork, profiili[j].y)
			var r := sateet[i] + profiili[j].x
			for t in pinnat:
				var os := t.intersect_ray(Vector3(s.x * 0.3, y, km.y + s.y * 0.3), Vector3(-s.x, 0.0, -s.y))
				if not os.is_empty():
					var rp := Vector2((os.position as Vector3).x, (os.position as Vector3).z - km.y).length()
					if rp < sateet[i] + 0.11:  # kauempana on hartia, johon kaulus uppoaa
						r = maxf(r, rp + 0.003)
			rivi.append(r)
		rivi = _rengas_tasoita(rivi, 3)
		if j > 0:  # ei levene ylöspäin
			for i in N:
				rivi[i] = minf(rivi[i], ulko[j - 1][i])
		ulko.append(rivi)
	for i in N + 1:
		var a := TAU * i / N
		var s := suunnat[i % N]
		for j in profiili.size():
			var q: Vector2 = profiili[j]
			var r: float = ulko[j][i % N] if j < ULKO else sateet[i % N] + q.x
			var y := _kaulus_y(pohja[i % N], km.x, s.y, kork, q.y)
			if j == 0:
				r -= 0.012
				y -= 0.010
			y += laskos * 1.6 * sin(a * 2.0 + 0.7) * clampf(q.y, 0.0, 1.0)
			r += laskos * (sin(q.y * 9.0 + sin(a + 0.4) * 1.6) + 0.5 * sin(q.y * 17.0 - a * 2.0)) * (1.0 if j < 8 else 0.3)
			v.append(Vector3(s.x * r, y, km.y + s.y * r))
			uv.append(Vector2(a, q.y))
			var w := lerpf(0.0, 0.5, clampf(q.y, 0.0, 1.0))  # yläreuna seuraa kaulaa, juuri takkia
			bo.append_array(PackedInt32Array([kaula, rinta, 0, 0]))
			we.append_array(PackedFloat32Array([w, 1.0 - w, 0.0, 0.0]))
	var m := profiili.size()
	for i in N:
		for j in m - 1:
			var k := i * m + j
			ix.append_array(PackedInt32Array([k, k + m, k + 1, k + 1, k + m, k + m + 1]))
	var h := _hitsi(v)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	var ulos := PackedVector3Array()
	for i in v.size():
		ulos.append(Vector3(v[i].x, 0.0, v[i].z - km.y).normalized() * (1.0 if (i % m) < 8 else -1.0))
	var n := _normaalit(v, ix, h, ulos)
	# Kolmioiden etupuoli normaalin puolelle (Godotissa myötäpäivään).
	var f := (v[ix[1]] - v[ix[0]]).cross(v[ix[2]] - v[ix[0]])
	if f.dot(n[ix[0]]) > 0.0:
		for t in range(0, ix.size(), 3):
			var x := ix[t + 1]
			ix[t + 1] = ix[t + 2]
			ix[t + 2] = x
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_BONES] = bo
	arr[Mesh.ARRAY_WEIGHTS] = we
	arr[Mesh.ARRAY_INDEX] = ix
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, KangasLepo.kanavat(arr), [], {}, KangasLepo.MUOTO)
	return out


static func _kaulus_y(pohja: float, juuri: float, etu: float, kork: float, q: float) -> float:
	var ed := 0.5 + 0.5 * etu
	return lerpf(pohja, juuri - 0.022 * ed + kork * lerpf(1.0, 0.92, ed), (q + 0.42) / 1.42)


static func _rengas_tasoita(a: PackedFloat32Array, kierroksia: int) -> PackedFloat32Array:
	var n := a.size()
	for k in kierroksia:
		var u := a.duplicate()
		for i in n:
			u[i] = (a[posmod(i - 1, n)] + a[i] * 2.0 + a[(i + 1) % n]) * 0.25
		a = u
	return a


# --- Kintaat ---

## Neuleiset sormikkaat: vartalon oma käden pinta ranteesta sormenpäihin neuloksen verran ulompana. Ranne jää hihan resorin alle.
static func kintaat(sk: Skeleton3D, body: MeshInstance3D, vari: Color) -> void:
	var avain := "kintaat|%s" % ClothFit._id(body.mesh)
	if not Lukko.on(_verkot, avain):
		Lukko.aseta(_verkot, avain, _kadet(sk, body.mesh))
	var mi := MeshInstance3D.new()
	mi.name = "Kintaat"
	mi.mesh = Lukko.hae(_verkot, avain)
	mi.skin = body.skin
	mi.transform = body.transform
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/mpfb_cloth.gdshader")
	sm.set_shader_parameter("color", vari)
	sm.set_shader_parameter("rough", 0.95)
	sm.set_shader_parameter("neulos", 1.0)
	mi.material_override = sm
	sk.add_child(mi)
	mi.skeleton = mi.get_path_to(sk)
	# Nyrkin taitteissa iho voi tulla neuloksen läpi: iho kintaan alla on kintaan värinen (mpfb_skin.gdshader).
	var im := body.material_override as ShaderMaterial
	if im != null:
		im.set_shader_parameter("kinnas_maski", load(KINNAS_MASKI))
		im.set_shader_parameter("kinnas", Color(vari, 1.0))


static func _kadet(sk: Skeleton3D, src: Mesh) -> ArrayMesh:
	var ranne := absf(sk.get_bone_global_rest(sk.find_bone("hand_l")).origin.x) - 0.095  # hihan alla, ettei ranne vilahda käden noustessa
	var arr := src.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var uusi := {}
	var jarj: Array[int] = []
	var ui := PackedInt32Array()
	for t in range(0, ix.size(), 3):
		if absf(v[ix[t]].x) < ranne or absf(v[ix[t + 1]].x) < ranne or absf(v[ix[t + 2]].x) < ranne:
			continue
		for j in 3:
			var i := ix[t + j]
			if not uusi.has(i):
				uusi[i] = jarj.size()
				jarj.append(i)
			ui.append(uusi[i])
	var per: int = (arr[Mesh.ARRAY_BONES] as PackedInt32Array).size() / v.size()
	var uv := PackedVector3Array()
	var un := PackedVector3Array()
	var ub := PackedInt32Array()
	var uw := PackedFloat32Array()
	for i in jarj:
		uv.append(v[i] + n[i] * KINNAS)
		un.append(n[i])
		for k in per:
			ub.append(arr[Mesh.ARRAY_BONES][i * per + k])
			uw.append(arr[Mesh.ARRAY_WEIGHTS][i * per + k])
	var out := ArrayMesh.new()
	if ui.is_empty():
		return out
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = uv
	a[Mesh.ARRAY_NORMAL] = un
	a[Mesh.ARRAY_BONES] = ub
	a[Mesh.ARRAY_WEIGHTS] = uw
	a[Mesh.ARRAY_INDEX] = ui
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, KangasLepo.kanavat(a), [], {},
		KangasLepo.MUOTO | (Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0))
	return out
