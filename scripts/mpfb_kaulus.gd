extends RefCounted
## Paidan kaulus MPFB-hahmoille (look.kaulus, flanellipaidassa aina): MPFB-paidan pääntie on leveä venepääntie, joten
## paitapuseron ja pikeen kaulus rakennetaan kahdesta osasta: 1) olkakaarroke = rungon ihon kuori kaulan juuresta paidan
## alle (täyttää pääntien, edessä V-aukko, varjostimen leikkaus uniformilla `pt`), 2) käännetty kaulus kaulan ympäri:
## pystyosa ja alas taitettu lehti, jonka kärjet ovat edessä pidemmät. Säde mitataan ihosta säteellä jokaiseen suuntaan ja
## pisteet saavat lähimmän ihopisteen luupainot, joten kaulus seuraa kaulaa ja hartioita.

const N := 44  # pisteitä kaulan ympäri
const AUKKO := 0.30  # kauluksen aukon puolikas edessä (rad)
const EDESSA := 0.054  # kauluksen juuri edessä niskaa alempana (m)

static var _verkot := {}  # tyyppi -> {"kaarroke": ArrayMesh, "lehti": ArrayMesh, "pt": Vector4}


## Lisää kauluksen luurankoon paidan materiaalilla. Palauttaa solmun tai null.
static func lisaa(sk: Skeleton3D, body: MeshInstance3D, kind: String, paita: ShaderMaterial) -> Node3D:
	if not _verkot.has(kind):
		_verkot[kind] = _tee(sk, body)
	var d: Dictionary = _verkot[kind]
	if d.is_empty():
		return null
	var juuri: MeshInstance3D = null
	for osa: String in ["kaarroke", "lehti"]:
		var mi := MeshInstance3D.new()
		mi.name = "Kaulus" if osa == "lehti" else "Kaarroke"
		mi.mesh = d[osa]
		mi.skin = body.skin
		mi.transform = body.transform
		var sm: ShaderMaterial = paita.duplicate()
		if osa == "kaarroke":
			sm.set_shader_parameter("pt", d.pt)
		else:
			sm.set_shader_parameter("lehti", 1.0)
		mi.material_override = sm
		sk.add_child(mi)
		mi.skeleton = mi.get_path_to(sk)
		juuri = mi
	return juuri


static func _tee(sk: Skeleton3D, body: MeshInstance3D) -> Dictionary:
	var ni := sk.find_bone("neck_01")
	var hi := sk.find_bone("Head")
	if ni < 0 or hi < 0 or body == null or body.mesh == null:
		return {}
	var inv := body.transform.affine_inverse()
	var kaula := inv * sk.get_bone_global_rest(ni).origin
	var paa := inv * sk.get_bone_global_rest(hi).origin
	var tm := body.mesh.generate_triangle_mesh()
	var arr := body.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var per := bo.size() / v.size()
	var yj := kaula.y - 0.014  # kauluksen juuri niskassa; edessä EDESSA alempana (mitattu: kaulakuoppa 7 cm neck_01:n alla)
	# --- Kaarroke: rungon kolmiot kaulan juuresta paidan pääntien alle.
	var kv := PackedVector3Array()
	var kn := PackedVector3Array()
	var kb := PackedInt32Array()
	var kw := PackedFloat32Array()
	var ki := PackedInt32Array()
	var kc := PackedColorArray()
	var uusi := {}
	var alue := PackedInt32Array()  # lähimmän pisteen hakuun
	for i in v.size():
		if absf(v[i].x) < 0.2 and v[i].y > yj - 0.16 and v[i].y < yj + 0.09:
			alue.append(i)
	for t in range(0, ix.size(), 3):
		var ok := true
		for k in 3:
			var p := v[ix[t + k]]
			ok = ok and absf(p.x) < 0.15 and p.y > yj - 0.14 and p.y < yj + 0.045
		if not ok:
			continue
		for k in 3:
			var q := ix[t + k]
			if not uusi.has(q):
				uusi[q] = kv.size()
				kv.append(v[q] + n[q] * lerpf(0.0095, 0.002, smoothstep(0.075, 0.125, absf(v[q].x))))  # painuu paidan alle
				kc.append(Color.WHITE)
				kn.append(n[q])
				for b in per:
					kb.append(bo[q * per + b])
					kw.append(we[q * per + b])
			ki.append(uusi[q])
	if kv.is_empty():
		return {}
	# --- Lehti: profiili kaulan ympäri. a = 0 edessä (+Z), PI takana.
	var lv := PackedVector3Array()
	var lb := PackedInt32Array()
	var lw := PackedFloat32Array()
	var li := PackedInt32Array()
	var lc := PackedColorArray()  # r = varjo: pystyosa ja lehden alla tumma, taite vaalea, reunassa tikkaus
	var suunta := (paa - kaula).normalized()
	const RIVIT := 6
	for j in N + 1:
		var a := lerpf(AUKKO, TAU - AUKKO, float(j) / N)
		var ed := 0.5 + 0.5 * cos(a)  # 1 edessä, 0 takana
		var dir := Vector3(sin(a), 0, cos(a))
		var juuri := yj - EDESSA * ed  # kaulan juuri laskee eteen
		var karki := pow(clampf(1.0 - (minf(a, TAU - a) - AUKKO) / 0.5, 0.0, 1.0), 1.5)  # kärki aukon vieressä
		var pit := 0.036 + 0.010 * ed + 0.016 * karki
		var ylos := 0.026 - 0.004 * ed
		for r in RIVIT:
			var y := 0.0
			var ulos := 0.0
			match r:
				0:
					y = juuri - 0.006
					ulos = 0.0095
				1:
					y = juuri + ylos
					ulos = 0.006
				2:
					y = juuri + ylos + 0.0025
					ulos = 0.0095
				3:
					y = juuri + ylos - 0.002
					ulos = 0.0135
				4:
					y = juuri + ylos - pit * 0.55
					ulos = 0.0205
				5:
					y = juuri + ylos - pit
					ulos = 0.0265
			# Akseli taipuu kaulan mukana; säde ihosta.
			var c := kaula + suunta * ((y - kaula.y) / maxf(suunta.y, 0.3))
			c.y = y
			var osu := tm.intersect_ray(c, dir)
			var sade := 0.07
			if not osu.is_empty():
				sade = Vector2(osu.position.x - c.x, osu.position.z - c.z).length()
			# Hartian kohdalla vaakasäde karkaa kauas: lehti lepää hartialla eikä levene yli 3,5 cm kaulasta.
			var c2 := kaula + suunta * ((juuri + ylos - kaula.y) / maxf(suunta.y, 0.3))
			c2.y = juuri + ylos
			var osu2 := tm.intersect_ray(c2, dir)
			var kaulan := 0.07 if osu2.is_empty() else Vector2(osu2.position.x - c2.x, osu2.position.z - c2.z).length()
			var p := c + dir * (minf(sade, kaulan + 0.034 * float(r >= 4) + 0.006) + ulos)
			if r >= 4 and sade > kaulan + 0.040:  # hartia lehden alla: nosta lehti hartian pinnan päälle
				var alas := tm.intersect_ray(p + Vector3(0, 0.12, 0), Vector3.DOWN)
				if not alas.is_empty():
					p.y = maxf(p.y, alas.position.y + 0.016 + 0.003 * (r - 4))
			if r == 5:
				p += Vector3(-sin(a), 0, 0.0) * 0.010 * karki  # kärki kääntyy hieman keskelle
			lv.append(p)
			lc.append(Color([0.6, 0.72, 0.95, 1.0, 1.0, 1.0][r], 1.0 if r >= 3 else 0.0, float(r - 3) / 2.0, 1))
			var lahin := alue[0]
			var ld := INF
			for q in alue:
				var dd := v[q].distance_squared_to(p)
				if dd < ld:
					ld = dd
					lahin = q
			for b in per:
				lb.append(bo[lahin * per + b])
				lw.append(we[lahin * per + b])
	for j in N:
		for r in RIVIT - 1:
			var q := j * RIVIT + r
			li.append_array([q, q + RIVIT, q + 1, q + 1, q + RIVIT, q + RIVIT + 1])
	var ln := PackedVector3Array()
	ln.resize(lv.size())
	for t in range(0, li.size(), 3):
		var f := (lv[li[t + 1]] - lv[li[t]]).cross(lv[li[t + 2]] - lv[li[t]])
		for k in 3:
			ln[li[t + k]] += f
	for q in ln.size():
		ln[q] = ln[q].normalized()
		var ulosp := Vector3(lv[q].x - kaula.x, 0, lv[q].z - kaula.z).normalized()
		var sisa := q % RIVIT <= 1
		if (ln[q].dot(ulosp) < 0.0) != sisa:
			ln[q] = -ln[q]
	# Molemmat puolet omina kolmioinaan (varjostin piirtää vain etupuolet): taustapuolen normaali vastakkain.
	var m := lv.size()
	lv.append_array(lv.duplicate())
	lb.append_array(lb.duplicate())
	lw.append_array(lw.duplicate())
	for q in m:
		lc.append(Color(0.55, 0, 0, 1))
	for q in m:
		ln.append(-ln[q])
	var li2 := PackedInt32Array()
	for t in range(0, li.size(), 3):
		var f := (lv[li[t + 1]] - lv[li[t]]).cross(lv[li[t + 2]] - lv[li[t]])
		var eteen := f.dot(ln[li[t]]) < 0.0  # Godotin etupuoli on myötäpäivään
		var o := [li[t], li[t + 1], li[t + 2]] if eteen else [li[t], li[t + 2], li[t + 1]]
		li2.append_array([o[0], o[1], o[2], o[0] + m, o[2] + m, o[1] + m])
	li = li2
	return {"kaarroke": _verkko(kv, kn, kc, kb, kw, ki, per), "lehti": _verkko(lv, ln, lc, lb, lw, li, per),
		# V-aukon kärki (y), jyrkkyys, kaarrokkeen yläreuna takana ja edessä (varjostimen leikkaus, mpfb_cloth.gdshader).
		"pt": Vector4(yj - 0.105, 0.36, yj + 0.004, yj - EDESSA + 0.006)}


static func _verkko(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, b: PackedInt32Array, w: PackedFloat32Array, i: PackedInt32Array, per: int) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_BONES] = b
	a[Mesh.ARRAY_WEIGHTS] = w
	a[Mesh.ARRAY_INDEX] = i
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	return me
