## Metsänpohjan kuvauspaikat kartalta (aluskasvit.gd): kohdat, joissa on puita ja lähes koko ympäristö on metsää. Kameran voi panna niihin
## silmän korkeudelle ja katsoa, näkyykö aluskasvillisuus. Testit: vaala_julkisivut ja kajaani_kuvat, `-- --metsa`.


## Palauttaa enintään n kohtaa (Vector3, maan pinta solmun kehyksessä) läheltä keskikohtaa, vähintään 120 m toisistaan.
static func kohdat(kartta: Node3D, keski: Vector2, n := 3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var kasvit: Node = null
	for s: Node in kartta.find_children("*", "Node3D", true, false):
		if s.get_script() != null and (s.get_script() as Script).resource_path.ends_with("/aluskasvit.gd"):
			kasvit = s
			break
	if kasvit == null:
		print("TESTI VIKA aluskasveja ei ole kartalla")
		return out
	for kierros in range(1, 60):
		for k in kierros * 4:
			var p := keski + Vector2.from_angle(TAU * k / (kierros * 4.0)) * kierros * 20.0
			var metsaa := 0
			var puita := 0
			for j in range(-3, 4):
				for i in range(-3, 4):
					var q := p + Vector2(i, j) * 4.0
					metsaa += 1 if kasvit._kelpaa.call(q.x, q.y) else 0
					if absi(i) < 3 and absi(j) < 3:
						puita += (kasvit._puut_ruudussa(Vector2i((p / 6.0).floor()) + Vector2i(i, j)) as Array).size()
			if metsaa < 42 or puita < 18 or out.any(func(o: Vector3) -> bool: return Vector2(o.x, o.z).distance_to(p) < 120.0):
				continue
			out.append(Vector3(p.x, kartta.h(p.x, p.y), p.y))
			print("METSÄNPOHJA kohta (%.0f, %.0f): puita %d, metsää %d/49" % [p.x, p.y, puita, metsaa])
			if out.size() >= n:
				return out
	return out


## Montako kasvia kameran ympärillä on nyt piirrettävänä (varvut, saniaiset, oksat).
static func kasveja(kartta: Node3D) -> Array:
	for s: Node in kartta.find_children("*", "Node3D", true, false):
		if s.get_script() != null and (s.get_script() as Script).resource_path.ends_with("/aluskasvit.gd"):
			return (s._mm as Array).map(func(m: MultiMesh) -> int:
				var nakyy := 0
				for i in m.instance_count:
					nakyy += 1 if m.get_instance_transform(i).basis.x.length() > 0.01 else 0
				return nakyy)
	return []
