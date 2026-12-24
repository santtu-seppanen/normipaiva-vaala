extends RefCounted
## Säären iho sukan sisään (V-654). Rungosta on poistettu jalkaterä kenkien alta, ja ihon reuna jää 5–13 mm mallin sukan suun
## yläpuolelle: paljailla säärillä (hame, shortsit) väliin jäi rako, josta näkyi maisema.
##
## Puuttuva iho on jalkaterän lisäosassa (Feet), jonka yläreuna on sama sauma. Siitä otetaan yläosa (KORKEUS saumasta alas), ja
## se vedetään sukan alla SISAAN verran sisään, jottei iho tule sukan läpi.
const Lukko := preload("res://scripts/lukko.gd")
const KORKEUS := 0.05  # m sauman alimmasta kohdasta alaspäin
const SISAAN := 0.0025
const LIUKU := 0.006  # siirto kasvaa saumasta alaspäin tällä matkalla
static var _verkot := {}  # jalkaterän verkko -> nilkan verkko


## lisa = Mpfb.extras-taulun Feet-rivi [verkko, skin, paikka].
static func liita(sk: Skeleton3D, lisa: Array, iho: Material) -> void:
	if not Lukko.on(_verkot, lisa[0]):
		Lukko.aseta(_verkot, lisa[0], _rakenna(lisa[0]))
	var mesh: ArrayMesh = Lukko.hae(_verkot, lisa[0])
	if mesh == null:
		return
	var mi := MeshInstance3D.new()
	mi.name = "Nilkka"
	mi.mesh = mesh
	mi.skin = lisa[1]
	mi.transform = lisa[2]
	mi.material_override = iho
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sk.add_child(mi)
	mi.skeleton = mi.get_path_to(sk)


static func _rakenna(jalka: ArrayMesh) -> ArrayMesh:
	var a := jalka.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var y1 := -INF
	for p in v:
		y1 = maxf(y1, p.y)
	# Särmät paikan mukaan (UV-sauma jakaa pisteitä): vain yhdessä kolmiossa oleva särmä on verkon reuna.
	var sarmat := {}
	var ylos := y1 - KORKEUS * 2.0
	for t in range(0, ix.size(), 3):
		if minf(v[ix[t]].y, minf(v[ix[t + 1]].y, v[ix[t + 2]].y)) < ylos:
			continue
		for e in 3:
			var p := (v[ix[t + e]] * 1e5).round()
			var q := (v[ix[t + (e + 1) % 3]] * 1e5).round()
			var k := [p, q] if p < q else [q, p]
			sarmat[k] = int(sarmat.get(k, 0)) + 1
	var sauma := PackedVector3Array()
	var y0 := INF
	for k: Array in sarmat:
		var p: Vector3 = k[0] * 1e-5
		if sarmat[k] == 1 and p.y > y1 - KORKEUS * 0.6:
			sauma.append(p)
			sauma.append(k[1] * 1e-5)
			y0 = minf(y0, p.y)
	if sauma.is_empty():
		return null
	var valitut := PackedInt32Array()
	for t in range(0, ix.size(), 3):
		if maxf(v[ix[t]].y, maxf(v[ix[t + 1]].y, v[ix[t + 2]].y)) > y0 - KORKEUS:
			valitut.append_array(ix.slice(t, t + 3))
	var uv := v.duplicate()
	var tehty := {}
	for i in valitut:
		if tehty.has(i):
			continue
		tehty[i] = true
		var paras := INF
		var ys := y1
		for p in sauma:
			var e := Vector2(p.x - v[i].x, p.z - v[i].z).length_squared()
			if e < paras:
				paras = e
				ys = p.y
		uv[i] = v[i] - n[i] * SISAAN * smoothstep(0.0, LIUKU, ys - v[i].y)
	a[Mesh.ARRAY_VERTEX] = uv
	# Vain käytetyt pisteet: koko jalkaterän 9 900 pistettä kulkisi muuten turhaan luustomuunnoksen läpi.
	var jarj := PackedInt32Array(tehty.keys())
	var uusi := {}
	for k in jarj.size():
		uusi[jarj[k]] = k
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for s in Mesh.ARRAY_MAX:
		if a[s] == null or s == Mesh.ARRAY_INDEX:
			continue
		var per: int = a[s].size() / v.size()
		var osa: Variant = a[s].slice(0, 0)
		for i in jarj:
			osa.append_array(a[s].slice(i * per, (i + 1) * per))
		out[s] = osa
	for k in valitut.size():
		valitut[k] = uusi[valitut[k]]
	out[Mesh.ARRAY_INDEX] = valitut
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, jalka.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
	return m
