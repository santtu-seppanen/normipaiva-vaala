extends RefCounted
## Kaksipuolisten talopintojen (facade, roof, talo_kaksi) kiertosuunta: jos kolmion kierto ja verteksinormaali ovat eri puolilla, Godot kääntää
## normaalin takapinnalla ja esimerkiksi katto valaistaan alta (Vaalan kirkon ja koulun katot olivat tummia ja vihertäviä 1.1.2027 asti).
## Palauttaa vialliset solmut: [solmun polku, varjostin, väärin päin olevaa pintaa m2, koko pinta m2].

const VARJOSTIMET := ["facade.gdshader", "roof.gdshader", "talo_kaksi.gdshader"]
const RAJA := 0.5  # m2


static func tarkista(juuri: Node) -> Array:
	var out: Array = []
	var kehys: Transform3D = (juuri as Node3D).global_transform.affine_inverse()
	for mi: MeshInstance3D in juuri.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var m := mi.material_override if mi.material_override != null else mi.get_active_material(s)
			if not (m is ShaderMaterial and (m as ShaderMaterial).shader != null):
				continue
			var nimi: String = (m as ShaderMaterial).shader.resource_path.get_file()
			if not VARJOSTIMET.has(nimi):
				continue
			var arr := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var ind: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var vaarin := 0.0
			var kaikki := 0.0
			var maara := ind.size() if not ind.is_empty() else v.size()
			var kohdat: Array = []  # suurimmat vialliset kolmiot [ala, paikka juuren kehyksessä, normaali]
			for i in range(0, maara - 2, 3):
				var a := ind[i] if not ind.is_empty() else i
				var b := ind[i + 1] if not ind.is_empty() else i + 1
				var c := ind[i + 2] if not ind.is_empty() else i + 2
				var x := (v[b] - v[a]).cross(v[c] - v[a])
				var ala := x.length() / 2.0
				kaikki += ala
				if x.dot(n[a]) > 0.0:
					vaarin += ala
					if ala > 0.05:
						kohdat.append([snappedf(ala, 0.1), (kehys * mi.global_transform * ((v[a] + v[b] + v[c]) / 3.0)).snappedf(0.1), n[a].snappedf(0.01)])
			if vaarin > RAJA:
				kohdat.sort_custom(func(p: Array, q: Array) -> bool: return p[0] > q[0])
				out.append([str(juuri.get_path_to(mi)), nimi, vaarin, kaikki, kohdat.slice(0, 5)])
	return out


static func raportti(juuri: Node) -> int:
	var viat := tarkista(juuri)
	for r: Array in viat:
		print("KIERTOSUUNTA väärin: %s (%s) %.0f / %.0f m2, esim. %s" % r)
	print("KIERTOSUUNTA %d solmua väärin päin" % viat.size())
	return viat.size()


## Sisäänpäin kiertyvät ulkopinnat: niistä ei synny varjoa (scripts/kierto.gd). Katto: alaspäin katsova pinta. Seinä: pinnan etupuoli on
## rakennuksen pohjan sisällä ja takapuoli ulkona. Kokonaan pohjan sisällä tai ulkona olevia pintoja (aidat, katokset) ei voi päätellä.
## rakennukset = tie.json- tai kartta.json-muodon buildings-lista juuren kehyksessä. Palauttaa [solmu, varjostin, väärin m2, tutkittu m2, esim.].
static func varjottomat(juuri: Node3D, rakennukset: Array) -> Array:
	var ruudut := {}  # Vector2i (20 m) -> [pohja, ...]
	for bd: Dictionary in rakennukset:
		var p := PackedVector2Array()
		for q: Array in bd.pts:
			p.append(Vector2(q[0], q[1]))
		var r := Rect2(p[0], Vector2.ZERO)
		for q in p:
			r = r.expand(q)
		for j in range(floori(r.position.y / 20.0), floori(r.end.y / 20.0) + 1):
			for i in range(floori(r.position.x / 20.0), floori(r.end.x / 20.0) + 1):
				if not ruudut.has(Vector2i(i, j)):
					ruudut[Vector2i(i, j)] = []
				(ruudut[Vector2i(i, j)] as Array).append([p, bd.id])
	var out: Array = []
	var kehys: Transform3D = juuri.global_transform.affine_inverse()
	for mi: MeshInstance3D in juuri.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.material_override is ShaderMaterial:
			continue
		var nimi: String = (mi.material_override as ShaderMaterial).shader.resource_path.get_file()
		if not nimi in ["facade.gdshader", "roof.gdshader"]:
			continue
		var xf := kehys * mi.global_transform
		var f := mi.mesh.get_faces()
		var vaarin := 0.0
		var kaikki := 0.0
		var talot := {}
		var ylos: Array = []  # katon yläpinnat: alapinta (räystään alus) on oikein, kun sen päällä on yläpinta
		var alas: Array = []
		var tutkittu := {}  # talo -> oikein päin olevaa seinää m2
		for i in range(0, f.size() - 2, 3):
			var a := xf * f[i]
			var b := xf * f[i + 1]
			var c := xf * f[i + 2]
			var x := (c - a).cross(b - a)  # etupuolelle
			var ala := x.length() / 2.0
			if ala < 0.05:
				continue
			var n := x / (ala * 2.0)
			var k := (a + b + c) / 3.0
			if nimi == "roof.gdshader":
				kaikki += ala
				if n.y < -0.05:
					alas.append([k, ala])
				elif n.y > 0.05:
					ylos.append([a, b, c])
				continue
			if absf(n.y) > 0.5:
				continue
			var nn := Vector2(n.x, n.z).normalized() * 0.35
			var kk := Vector2(k.x, k.z)
			var edessa = null  # talo, jonka sisälle pinta katsoo
			var takana := false  # kiinni olevien talojen yhteinen seinä on oikein, kun pinnan takana on talo
			for t: Array in ruudut.get(Vector2i(floori(kk.x / 20.0), floori(kk.y / 20.0)), []):
				takana = takana or Geometry2D.is_point_in_polygon(kk - nn, t[0])
				if Geometry2D.is_point_in_polygon(kk + nn, t[0]):
					edessa = t[1]
				elif Geometry2D.is_point_in_polygon(kk - nn, t[0]):
					tutkittu[t[1]] = float(tutkittu.get(t[1], 0.0)) + ala
			if takana or edessa != null:
				kaikki += ala
			if edessa != null and not takana:
				talot[edessa] = float(talot.get(edessa, 0.0)) + ala
		# Kuistin takaseinä ja katoksen suojaseinän sisäpinta katsovat taloon ihan oikein: vika on vasta, kun iso osa talon seinistä on väärin.
		if nimi == "facade.gdshader":
			for id: Variant in talot.keys():
				if float(talot[id]) < (float(talot[id]) + float(tutkittu.get(id, 0.0))) * 0.35:
					talot.erase(id)
				else:
					vaarin += float(talot[id])
		for q: Array in alas:
			var kq: Vector3 = q[0]
			if not ylos.any(func(t: Array) -> bool: return maxf(t[0].y, maxf(t[1].y, t[2].y)) > kq.y - 0.02 and Geometry2D.point_is_inside_triangle(
					Vector2(kq.x, kq.z), Vector2(t[0].x, t[0].z), Vector2(t[1].x, t[1].z), Vector2(t[2].x, t[2].z))):
				vaarin += float(q[1])
				talot[kq.snappedf(1.0)] = q[1]
		if vaarin > RAJA:
			var jarj := talot.keys()
			jarj.sort_custom(func(p: Variant, q: Variant) -> bool: return talot[p] > talot[q])
			out.append([str(juuri.get_path_to(mi)), nimi, vaarin, kaikki, jarj.slice(0, 6).map(func(p: Variant) -> String: return "%s: %.0f m2" % [p, talot[p]])])
	for r: Array in out:
		print("VARJOTTOMAT: %s (%s) %.0f / %.0f m2, esim. %s" % r)
	print("VARJOTTOMAT %d solmua" % out.size())
	return out
