extends RefCounted
## Talopintojen kiertosuunta ulospäin. Godot piirtää läpinäkymättömän pinnan varjon aina vain etupuolelta (jaettu varjomateriaali), vaikka pinnan oma
## varjostin olisi kaksipuolinen (facade, roof). Sisäänpäin kiertyvä seinä tai katto näkyy silloin oikein mutta ei varjosta: talosta putosi maahan
## vain päätykolmion varjo (Vaala ja Kajaani 1.1.2027 asti). Kaksipuolinen varjo ei kelpaa: se raidoittaa katon.
## Etupuoli = (b - a) x (c - a) osoittaa poispäin katsojasta. Tarkistus: tools/testit/kiertosuunta.gd.


## Pohjan pisteet järjestyksessä, jossa seinä (a alhaalla, b alhaalla, b ylhäällä, a ylhäällä) on etupuoli ulospäin.
static func ulos(pts: PackedVector2Array) -> PackedVector2Array:
	var ala := 0.0
	for i in pts.size():
		ala += (pts[i] - pts[0]).cross(pts[(i + 1) % pts.size()] - pts[0])
	if ala >= 0.0:
		return pts
	var out := pts.duplicate()
	out.reverse()
	return out


## Kolmio etupuoli suuntaan n.
static func kolmio(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	for v: Vector3 in ([a, b, c] if (b - a).cross(c - a).dot(n) < 0.0 else [a, c, b]):
		st.add_vertex(v)


## Kattojen verkko: kolmiot, jotka katsovat alaspäin, käännetään ylöspäin, ja normaalit lasketaan vasta sitten. Pystyt pinnat jäävät ennalleen.
static func katto(st: SurfaceTool) -> ArrayMesh:
	var arr := st.commit_to_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	if v.is_empty():
		return st.commit()
	var varit: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	for i in range(0, v.size() - 2, 3):
		var x := (v[i + 1] - v[i]).cross(v[i + 2] - v[i])
		if x.y <= x.length() * 0.02:
			continue
		var t := v[i + 1]
		v[i + 1] = v[i + 2]
		v[i + 2] = t
		if not varit.is_empty():
			var c := varit[i + 1]
			varit[i + 1] = varit[i + 2]
			varit[i + 2] = c
		if not uv.is_empty():
			var u := uv[i + 1]
			uv[i + 1] = uv[i + 2]
			uv[i + 2] = u
	var uusi := SurfaceTool.new()
	uusi.begin(Mesh.PRIMITIVE_TRIANGLES)
	uusi.set_smooth_group(-1)
	for i in v.size():
		if not varit.is_empty():
			uusi.set_color(varit[i])
		if not uv.is_empty():
			uusi.set_uv(uv[i])
		uusi.add_vertex(v[i])
	uusi.generate_normals()
	return uusi.commit()
