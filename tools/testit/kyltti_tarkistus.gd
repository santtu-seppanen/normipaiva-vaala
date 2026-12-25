extends RefCounted
## Kyltin kiinnityksen mittaus kolmioista (kyltit_kuvat.gd --tarkista): sädesarja levyn läpi, eteen, taakse ja reunoista ulos.
## Löydökset: LÄPI (jokin kulkee levyn läpi: katto, tolppa, lista), PEITTÄÄ (jokin tekstin edessä alle 1,2 m), IRTI (ei kosketa mitään),
## IKKUNA (levyn takana lasi), OSIN TYHJÄN PÄÄLLÄ (seinäkyltti ulkonee seinän reunan yli), YLI REUNAN (teksti ei mahdu levylle).

const RUUTU := 8.0  # MultiMesh-osien ruudukko (m)
const KOSKETUS := 0.035  # pienempi rako on kiinni

var _kolmiot := {}  # Mesh -> TriangleMesh
var _osat := {}  # MultiMeshInstance3D -> {Vector2i: PackedInt32Array}
var _pinnat: Array = []  # [GeometryInstance3D, maailman AABB]


## Kartan näkyvät pinnat (kaukoversiot pois).
func keraa(w: Node3D) -> void:
	_pinnat.clear()
	for g: Node in w.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if not gi.is_visible_in_tree() or gi.visibility_range_begin > 0.0 or not (gi is MeshInstance3D or gi is MultiMeshInstance3D):
			continue
		if gi is MeshInstance3D and (gi as MeshInstance3D).mesh == null:
			continue
		if gi is MultiMeshInstance3D and ((gi as MultiMeshInstance3D).multimesh == null or (gi as MultiMeshInstance3D).multimesh.mesh == null):
			continue
		_pinnat.append([gi, gi.global_transform * gi.get_aabb()])


func _verkko(m: Mesh) -> TriangleMesh:
	if not _kolmiot.has(m):
		_kolmiot[m] = m.generate_triangle_mesh()
	return _kolmiot[m]


func _ruudukko(mi: MultiMeshInstance3D) -> Dictionary:
	if _osat.has(mi):
		return _osat[mi]
	var out := {}
	var mm := mi.multimesh
	var bb := mm.mesh.get_aabb()
	var nakyvat := mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
	for i in nakyvat:
		var a := mi.global_transform * mm.get_instance_transform(i) * bb
		for x in range(floori(a.position.x / RUUTU), floori(a.end.x / RUUTU) + 1):
			for z in range(floori(a.position.z / RUUTU), floori(a.end.z / RUUTU) + 1):
				var c := Vector2i(x, z)
				if not out.has(c):
					out[c] = []
				(out[c] as Array).append(i)
	_osat[mi] = out
	return out


## Alueen (maailman AABB) kappaleet: [TriangleMesh, käänteismuunnos, solmu].
func _lahella(alue: AABB, omat: Node) -> Array:
	var out := []
	for p: Array in _pinnat:
		if not is_instance_valid(p[0]) or not alue.intersects(p[1]):
			continue
		var gi: GeometryInstance3D = p[0]
		if omat == gi or omat.is_ancestor_of(gi) or _tilapainen(gi):
			continue
		if gi is MeshInstance3D:
			var t := _verkko((gi as MeshInstance3D).mesh)
			if t != null:
				out.append([t, gi.global_transform.affine_inverse(), gi])
		else:
			var mi := gi as MultiMeshInstance3D
			var ruudut := _ruudukko(mi)
			var otetut := {}
			var bb := mi.multimesh.mesh.get_aabb()
			for x in range(floori(alue.position.x / RUUTU), floori(alue.end.x / RUUTU) + 1):
				for z in range(floori(alue.position.z / RUUTU), floori(alue.end.z / RUUTU) + 1):
					for i: int in ruudut.get(Vector2i(x, z), []):
						if otetut.has(i):
							continue
						otetut[i] = true
						var xf := mi.global_transform * mi.multimesh.get_instance_transform(i)
						if alue.intersects(xf * bb):
							var t := _verkko(mi.multimesh.mesh)
							if t != null:
								out.append([t, xf.affine_inverse(), gi])
	return out


## Ihmiset ja autot kyltin edessä eivät ole kyltin vika.
static func _tilapainen(g: GeometryInstance3D) -> bool:
	if "Bussi_" in str(g.get_path()):
		return true
	if g is MeshInstance3D and (g as MeshInstance3D).skin != null:
		return true
	var ma := g.material_override
	if ma == null and g is MeshInstance3D and (g as MeshInstance3D).mesh.get_surface_count() > 0:
		ma = (g as MeshInstance3D).get_active_material(0)
	return ma is ShaderMaterial and (ma as ShaderMaterial).shader != null and (ma as ShaderMaterial).shader.resource_path.get_file() == "auto_maali.gdshader"


## Lähin osuma janalla: [etäisyys, solmu] tai [].
func _osuma(lahella: Array, a: Vector3, b: Vector3) -> Array:
	var paras := []
	var m := INF
	for l: Array in lahella:
		var inv: Transform3D = l[1]
		var r := (l[0] as TriangleMesh).intersect_segment(inv * a, inv * b)
		if r.is_empty():
			continue
		var d := (inv.affine_inverse() * (r.position as Vector3)).distance_to(a)
		if d < m:
			m = d
			paras = [d, l[2]]
			if ((l[1] as Transform3D).basis.transposed() * (r.normal as Vector3)).dot(b - a) > 0.0:
				paras[0] = 0.0  # alkupiste on kappaleen sisällä (tolppa päättyy mainoksen sisään)
	return paras


static func _nimi(w: Node, g: GeometryInstance3D) -> String:
	var ma := g.material_override
	if ma == null and g is MeshInstance3D and (g as MeshInstance3D).mesh.get_surface_count() > 0:
		ma = (g as MeshInstance3D).get_active_material(0)
	elif ma == null and g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh.mesh.get_surface_count() > 0:
		ma = (g as MultiMeshInstance3D).multimesh.mesh.surface_get_material(0)
	var laji := ""
	if ma is ShaderMaterial and (ma as ShaderMaterial).shader != null:
		laji = (ma as ShaderMaterial).shader.resource_path.get_file()
	elif ma is BaseMaterial3D:
		laji = "#" + (ma as BaseMaterial3D).albedo_color.to_html(false)
	return "%s[%s]" % [str(w.get_path_to(g)).right(46), laji]


static func _yleisin(d: Dictionary) -> String:
	var paras := ""
	for k: String in d:
		if paras == "" or d[k] > d[paras]:
			paras = k
	return paras


## Löydökset tekstinä. koko = levyn leveys ja korkeus (m, skaalattuna).
func tarkista(w: Node3D, n: Node3D, koko: Vector2) -> PackedStringArray:
	var out := PackedStringArray()
	var bx := n.global_basis.x.normalized()
	var by := n.global_basis.y.normalized()
	var bz := n.global_basis.z.normalized()
	var k := n.global_basis.x.length()
	var irto := str(n.name).begins_with("Irtokirjaimet") or n.find_child("Irtokirjaimet*", false, false) != null
	var t: float = float(n.get_meta("paksuus", 0.03)) * k
	var maalattu := not n.has_meta("width")  # pelkkä teksti esineen pinnassa: ei levyä
	# Etu- ja takapinta omista osista: runko = leveimmät omat verkot (valolaatikon origo on takana, levyn keskellä).
	var etu := t / 2.0 + 0.004
	var taka := -t / 2.0
	var omat := AABB()
	var inv := n.global_transform.affine_inverse()
	var on_osia := 0
	var ez := -INF
	var tz := INF
	for g: Node in [n] + n.find_children("*", "MeshInstance3D", true, false):
		if not g is MeshInstance3D or (g as MeshInstance3D).mesh == null:
			continue
		var bb: AABB = inv * (g as MeshInstance3D).global_transform * (g as MeshInstance3D).mesh.get_aabb()
		omat = bb if on_osia == 0 else omat.merge(bb)
		on_osia += 1
		if bb.size.x * k > koko.x * 0.6 and bb.size.y * k > koko.y * 0.5:
			ez = maxf(ez, bb.end.z * k)
			tz = minf(tz, bb.position.z * k)
	if ez > -INF:
		etu = ez + 0.003
		taka = tz
	if maalattu:
		etu = 0.0
		taka = 0.0
	var o := n.global_position
	var r := koko.length() / 2.0 + 1.4
	var lah := _lahella(AABB(o - Vector3.ONE * r, Vector3.ONE * r * 2.0), n)
	var nx := clampi(ceili(koko.x / 0.12), 5, 40)
	var ny := clampi(ceili(koko.y / 0.08), 5, 24)
	var lapi := {}
	var edessa := {}
	var takana := {}
	var eteen := INF  # lähin este tekstin edessä
	var lasi := 0
	var rako := INF
	var tausta := 0
	for iy in ny:
		for ix in nx:
			var p := o + bx * koko.x * ((ix + 0.5) / nx - 0.5) * 0.985 + by * koko.y * ((iy + 0.5) / ny - 0.5) * 0.97
			var l := [] if maalattu else _osuma(lah, p + bz * etu, p + bz * ((etu + taka) / 2.0))  # takapuoliskon upotus ei näy
			if not l.is_empty():
				var a := _nimi(w, l[1])
				lapi[a] = int(lapi.get(a, 0)) + 1
			var e := _osuma(lah, p + bz * (etu + 0.004), p + bz * 1.2)
			if not e.is_empty():
				var a := _nimi(w, e[1])
				edessa[a] = int(edessa.get(a, 0)) + 1
				eteen = minf(eteen, e[0])
			var tk := _osuma(lah, p + bz * (taka + 0.003), p + bz * (taka - 0.5))
			if not tk.is_empty():
				var a := _nimi(w, tk[1])
				takana[a] = int(takana.get(a, 0)) + 1
				if float(tk[0]) < 0.12:
					tausta += 1
				rako = minf(rako, tk[0])
				if _on_lasi(tk[1]):
					lasi += 1
	var kaikki := float(nx * ny)
	if not lapi.is_empty():
		var s := 0
		for a: String in lapi:
			s += lapi[a]
		if s / kaikki > 0.03:
			out.append("LÄPI %.0f %% (%s)" % [100.0 * s / kaikki, _yleisin(lapi)])
	if not edessa.is_empty():
		var s := 0
		for a: String in edessa:
			s += edessa[a]
		if s / kaikki > 0.06:  # ulokekyltin konsolin pää saa näkyä
			out.append("PEITTÄÄ %.0f %% (%.2f m edessä, %s)" % [100.0 * s / kaikki, eteen, _yleisin(edessa)])
	# Ohuet tolpat takana jäävät pisteiden väliin: tiheät vaakarivit.
	if rako > KOSKETUS:
		for y: float in [-0.35, -0.15, 0.0, 0.15, 0.27, 0.295, 0.4]:
			var m := clampi(ceili(koko.x / 0.02), 10, 400)
			for i in m:
				var p := o + bx * koko.x * ((i + 0.5) / m - 0.5) + by * koko.y * y + bz * (taka + 0.003)
				var h := _osuma(lah, p, p - bz * 0.5)
				if not h.is_empty():
					rako = minf(rako, h[0])
	# Reunoista ulos: ulokekyltin konsolit, ripustus ja alusta.
	if rako > KOSKETUS:
		var reuna := INF
		for suunta: Array in [[bx, by, koko.x, koko.y], [-bx, by, koko.x, koko.y], [by, bx, koko.y, koko.x], [-by, bx, koko.y, koko.x]]:
			var m := clampi(ceili(float(suunta[3]) / 0.02), 8, 200)
			for i in m:
				for zz: float in [0.0, -t * 0.35]:
					var a: Vector3 = o + (suunta[0] as Vector3) * (float(suunta[2]) / 2.0 - 0.02) + (suunta[1] as Vector3) * float(suunta[3]) * ((i + 0.5) / m - 0.5) + bz * zz
					var h := _osuma(lah, a, a + (suunta[0] as Vector3) * 0.6)
					if not h.is_empty():
						reuna = minf(reuna, maxf(float(h[0]) - 0.02, 0.0))
		rako = minf(rako, reuna)
	# Omat jalat ja raudat (osa kylttiä): etäisyys niiden ulkoreunoista alas ja taakse.
	if rako > KOSKETUS and on_osia > 1:
		var ni := clampi(ceili(omat.size.x * k / 0.04), 24, 160)  # tolppa voi olla vain 6 cm paksu
		for i in ni:
			for j in 6:
				var u := (i + 0.5) / float(ni)
				var v := (j + 0.5) / 6.0
				for ab: Array in [[Vector3(u, 0, v), -by], [Vector3(u, v, 0), -bz], [Vector3(0, u, v), -bx], [Vector3(1, u, v), bx]]:
					var a: Vector3 = n.global_transform * (omat.position + omat.size * (ab[0] as Vector3)) - (ab[1] as Vector3) * 0.02
					var h := _osuma(lah, a, a + (ab[1] as Vector3) * 0.5)
					if not h.is_empty():
						rako = minf(rako, maxf(float(h[0]) - 0.02, 0.0))
					# Pitkän tolpan sisällä (tolppa päättyy kyltin alareunaan): sivulle lähtevä säde osuu pintaan sisältä.
					var q := a + (ab[1] as Vector3) * 0.03
					var sis := _osuma(lah, q, q + (bx if absf((ab[1] as Vector3).dot(bx)) < 0.5 else bz) * 0.3)
					if not sis.is_empty() and float(sis[0]) == 0.0:
						rako = 0.0
	if rako > (0.06 if irto else KOSKETUS) and koko.x > 0.0:  # koko 0 = teksti suoraan esineessä (auton kyljessä)
		out.append("IRTI (lähin %s, omia osia %d)" % ["%.2f m" % rako if rako < INF else "yli 0,5 m", on_osia])
	if lasi / kaikki > 0.02:
		out.append("IKKUNA %.0f %% (%s)" % [100.0 * lasi / kaikki, _yleisin(takana)])
	elif tausta / kaikki > 0.4 and tausta / kaikki < 0.97:
		out.append("OSIN TYHJÄN PÄÄLLÄ %.0f %% (%s)" % [100.0 - 100.0 * tausta / kaikki, _yleisin(takana)])
	for l: Node in n.find_children("*", "Label3D", true, false):
		var bb := (l as Label3D).get_aabb()
		var lk := (l as Label3D).global_basis.x.length()
		if bb.size.x * lk > koko.x + 0.01 and n.has_meta("width"):
			out.append("YLI REUNAN (%.2f / %.2f m)" % [bb.size.x * lk, koko.x])
			break
	return out


## Ikkunalasi: läpikuultava tai hyvin tumma ja sileä pinta, tai lasivarjostin.
static func _on_lasi(g: GeometryInstance3D) -> bool:
	var nimi := str(g.name).to_lower()
	if "ikkuna" in nimi or "lasi" in nimi:
		return true
	var ma := g.material_override
	if ma == null and g is MeshInstance3D and (g as MeshInstance3D).mesh.get_surface_count() > 0:
		ma = (g as MeshInstance3D).get_active_material(0)
	elif ma == null and g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh.mesh.get_surface_count() > 0:
		ma = (g as MultiMeshInstance3D).multimesh.mesh.surface_get_material(0)
	if ma is ShaderMaterial and (ma as ShaderMaterial).shader != null:
		var v := (ma as ShaderMaterial).shader.resource_path.get_file()
		return "glass" in v or "lasi" in v or "ikkuna" in v or "window" in v
	if ma is BaseMaterial3D:
		var bm := ma as BaseMaterial3D
		return bm.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA or (bm.albedo_color.get_luminance() < 0.18 and bm.roughness < 0.45 and bm.albedo_color.b >= bm.albedo_color.r)
	return false
