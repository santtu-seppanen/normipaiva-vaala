## Hahmon asennon ja kalusteen tarkistus testikohtauksiin (CLAUDE.md "Hahmojen asennot ja kalusteet"):
## kuvat edestä, molemmista päädyistä, ylhäältä ja takaa koottuna yhdeksi kuvaksi sekä raajojen rako pintaan.
## Esimerkki: tools/testit/janttu_kuvat.gd.
##   const Asento := preload("res://tools/testit/asento.gd")
##   await Asento.views(cam, out, "uni", keskipiste, koko, etusuunta)
##   Asento.report(hahmo, self, [["upperarm_l", "lowerarm_l", "hand_l"]], ["pelvis", "spine_01", "spine_02", "spine_03"])

const Pose := preload("res://scripts/pose.gd")
const Lapimenot := preload("res://scripts/lapimenot.gd")
const Terrain := preload("res://scripts/terrain.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")

const RAJA := 0.035  # luun keskilinjan pienin sallittu rako pintaan (raajan puolipaksuus hihan kanssa)


## Ottaa kuvat edestä, päädyistä, ylhäältä ja takaa ja kokoaa ne 3x2-ruudukoksi <out>/<prefix>_koottu.png
## (yksi kuva katsottavaksi). center = asetelman keskipiste, size = sen pituus metreinä, front = etusuunta
## (vaakataso, esim. Vector3(0, 0, -1) kun -Z on penkin etupuoli).
static func views(cam: Camera3D, out: String, prefix: String, center: Vector3, size: float, front: Vector3, check := true) -> void:
	front = Vector3(front.x, 0, front.z).normalized()
	if check:
		solids_near(cam, center, size)
	var side := front.cross(Vector3.UP).normalized()
	var d := size * 1.6
	var kulmat := [
		["edesta", center + front * d + Vector3(0, size * 0.35, 0)],
		["vino", center + (front + side * 0.8).normalized() * d + Vector3(0, size * 0.5, 0)],
		["paaty_a", center + side * d + Vector3(0, size * 0.15, 0)],
		["paaty_b", center - side * d + Vector3(0, size * 0.15, 0)],
		["ylhaalta", center + Vector3(0, d * 1.2, 0) + front * 0.01],
		["takaa", center - front * d + Vector3(0, size * 0.45, 0)],
	]
	var imgs := []
	for k in kulmat:
		cam.look_at_from_position(k[1], center, Vector3.UP if k[0] != "ylhaalta" else -front)
		for i in 3:
			await cam.get_tree().process_frame
		imgs.append(await Ruutu.otos(cam))
	if imgs[0] == null:
		return  # --headless: ruutukuvaa ei ole
	var w: int = imgs[0].get_width() / 2
	var h: int = imgs[0].get_height() / 2
	var sheet := Image.create(w * 3, h * 2, false, imgs[0].get_format())
	for i in imgs.size():
		var im: Image = imgs[i]
		im.resize(w, h, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(im, Rect2i(0, 0, w, h), Vector2i((i % 3) * w, (i / 3) * h))
	sheet.save_png(out.path_join(prefix + "_koottu.png"))
	print("kuva ", prefix, "_koottu (", ", ".join(kulmat.map(func(k): return k[0])), ")")


## Tulostaa ketjujen (esim. olkavarsi -> kyynärvarsi -> käsi) raon pintaan, jonka muodostavat surface-luiden
## verkko (esim. vartalo). Rako alle RAJA = "LÄPI"; ensimmäisen luun alkupuolta ei lasketa (nivelen juuri).
## Palauttaa läpimenojen määrän (0 = kunnossa).
## Ilman näyttöä verkkoa ei paisteta, joten aja ikkunallisena.
static func report(ch: Node3D, space: Node3D, chains: Array, surface: Array) -> int:
	var pts := Pose.limb_points(ch, space, surface)
	if pts.is_empty():
		print("RAKO: ei pintaa (headless?), ei tarkistettu")
		return 0
	var bad := 0
	for chain in chains:
		var rows := Pose.clearance(ch, space, chain, pts)
		var low := INF
		for r in rows:
			if r[0] == chain[0] and r[1] < 0.5:
				continue  # nivelen juuri (olkapää, lonkka) on luonnostaan vartalon sisällä
			low = minf(low, r[2])
			if r[2] < RAJA:
				bad += 1
				print("RAKO LÄPI %s t=%.2f rako=%.3f m" % [r[0], r[1], r[2]])
		print("RAKO %s: pienin %.3f m (%d pistettä pinnan kohdalla)" % [chain[-1], low, rows.size()])
	return bad


## Istuvan hahmon tarkistus: lantion rako istuimeen (seat_y, K8: -0,03...0,03), jalkaterien korkeus lattiasta
## (floor_y, K5), jalkojen risteys, polvet edessä ja kasvojen suunta (K6). front = kalusteen etusuunta (vaakataso).
## space = solmu, jonka avaruudessa seat_y/floor_y ovat. Palauttaa virheiden määrän.
static func seat_report(ch: Node3D, space: Node3D, seat_y: float, floor_y: float, front: Vector3, cross_ok := false) -> int:
	front = Vector3(front.x, 0, front.z).normalized()
	var bad := 0
	var bp := func(b: String) -> Vector3: return space.to_local(ch.to_global(ch.bone_position(b)))
	var pel: Vector3 = bp.call("pelvis")
	var pts := Pose.limb_points(ch, space, ["pelvis", "thigh_l", "thigh_r"])
	var low := INF
	for q in pts:
		if Vector2(q.x - pel.x, q.z - pel.z).length() < 0.15:
			low = minf(low, q.y)
	if low == INF:
		low = pel.y - Pose.HIP_OVER_SEAT  # ei pintaa (headless): arvio luusta
	var gap := low - seat_y
	var ok := gap >= -0.03 and gap <= 0.03
	print("ASENTO lantion rako istuimeen %.3f m %s" % [gap, "OK" if ok else "VIRHE"])
	bad += 0 if ok else 1
	var side := front.cross(Vector3.UP).normalized()
	for lr in ["_l", "_r"]:
		var ft: Vector3 = bp.call("foot" + lr)
		print("ASENTO foot%s korkeus lattiasta %.3f m (nilkkaluu)" % [lr, ft.y - floor_y])
	var cross: float = ((bp.call("foot_l") - bp.call("foot_r")) as Vector3).dot(side) * ((bp.call("thigh_l") - bp.call("thigh_r")) as Vector3).dot(side)
	if cross_ok:
		print("ASENTO jalat: nilkat saa olla ristissä (%s)" % ("ristissä" if cross <= 0.0 else "eivät ristissä"))
		for lr in ["_l", "_r"]:  # polvet pysyvät oman lonkan puolella
			var kn: float = ((bp.call("calf" + lr) as Vector3) - pel).dot(side) * ((bp.call("thigh" + lr) as Vector3) - pel).dot(side)
			print("ASENTO polvi%s oman lonkan puolella %s" % [lr, "OK" if kn > 0.0 else "VIRHE"])
			bad += 0 if kn > 0.0 else 1
	else:
		print("ASENTO jalat %s" % ("ei ristissä" if cross > 0.0 else "RISTISSÄ"))
		bad += 0 if cross > 0.0 else 1
	for lr in ["_l", "_r"]:
		var d: float = ((bp.call("calf" + lr) - bp.call("thigh" + lr)) as Vector3).dot(front)
		print("ASENTO polvi%s lonkan edessä %.3f m %s" % [lr, d, "OK" if d > 0.0 else "VIRHE"])
		bad += 0 if d > 0.0 else 1
	var face: float = (-ch.global_transform.basis.z).dot(front)
	print("ASENTO kasvot vs etu: %.3f %s" % [face, "OK" if face > 0.9 else "VIRHE"])
	bad += 0 if face > 0.9 else 1
	return bad


## Kalusteen kallistuvien osien (tolpat, laudat) Y-akselit ovat yhdensuuntaiset (K7). Palauttaa virheiden määrän.
static func bench_report(parts: Array) -> int:
	var bad := 0
	for i in range(1, parts.size()):
		var d: float = (parts[0] as Node3D).global_transform.basis.y.normalized().dot((parts[i] as Node3D).global_transform.basis.y.normalized())
		if d < 0.999:
			bad += 1
			print("ASENTO kaluste: osa %s ei ole yhdensuuntainen (%.4f)" % [(parts[i] as Node3D).name, d])
	print("ASENTO kaluste: %d osaa, %d virhettä" % [parts.size(), bad])
	return bad


## Selän rako selkänojaan (K8): ylä- ja keskiselän takapinnan pienin etäisyys tasosta (back_pt, back_n = normaali
## istujaa kohti, space-avaruus). OK, kun -0,03...0,03. Palauttaa virheiden määrän.
static func back_report(ch: Node3D, space: Node3D, back_pt: Vector3, back_n: Vector3) -> int:
	var n := back_n.normalized()
	var pts := Pose.limb_points(ch, space, ["spine_02", "spine_03"])
	if pts.is_empty():
		print("ASENTO selkä: ei pintaa (headless?), ei tarkistettu")
		return 0
	var low := INF
	for q in pts:
		low = minf(low, (q - back_pt).dot(n))
	var ok := low >= -0.03 and low <= 0.03
	print("ASENTO selän rako selkänojaan %.3f m %s" % [low, "OK" if ok else "VIRHE"])
	return 0 if ok else 1


const SOLID_MIN_PTS := 8  # läpimenoksi kutsutaan, kun kappaleen sisällä on vähintään näin monta pistettä
const SOLID_DEPTH := 0.01  # pistettä pidetään sisällä, kun se on näin syvällä pinnan alla
const SOLID_TOP := 0.03  # ylöspäin osoittavalle pinnalle (istuin, pöytä, maa) 2 cm:n sietoraja lisäksi


## Kaikki hahmot (solmu, jolla on bone_position ja skeleton) puun alla.
static func _chars(n: Node, out: Array) -> void:
	if n is Node3D and n.has_method("bone_position") and n.get("skeleton") != null:
		out.append(n)
	for c in n.get_children():
		_chars(c, out)


static func _meshes(n: Node, out: Array) -> void:
	# Näkyvyysalue: karkeat maastotasot (visibility_range_begin > 100 m) eivät ole näkyvissä hahmon luona, joten niiden
	# hieman korkeampi pinta ei ole läpimeno.
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null and (n as MeshInstance3D).is_visible_in_tree() \
			and (n as MeshInstance3D).visibility_range_begin < 100.0:
		out.append(n)
	for c in n.get_children():
		_meshes(c, out)


## Pisteen syvyys primitiivin sisällä paikallisessa avaruudessa (<= 0: ulkona). upl = ylös paikallisessa avaruudessa, tol = ylöspäin osoittavan pinnan sietoraja.
static func _depth_local(m: Mesh, p: Vector3, upl: Vector3, tol: float) -> float:
	if m is BoxMesh:
		var h: Vector3 = (m as BoxMesh).size * 0.5
		var best := INF
		for ax in 3:
			for sg in [-1.0, 1.0]:
				var dd: float = h[ax] - sg * p[ax]
				if upl[ax] * sg > 0.7:
					dd -= tol
				best = minf(best, dd)
		return best
	if m is CylinderMesh:
		var c := m as CylinderMesh
		var t := clampf(p.y / c.height + 0.5, 0.0, 1.0)
		var rad := lerpf(c.bottom_radius, c.top_radius, t)
		var dtop: float = c.height * 0.5 - p.y - (tol if upl.y > 0.7 else 0.0)
		var dbot: float = c.height * 0.5 + p.y - (tol if upl.y < -0.7 else 0.0)
		return minf(minf(dtop, dbot), rad - Vector2(p.x, p.z).length())
	if m is SphereMesh:
		return (m as SphereMesh).radius - p.length() - (tol if p.normalized().dot(upl) > 0.7 else 0.0)
	if m is CapsuleMesh:
		var cm := m as CapsuleMesh
		var seg := maxf(cm.height * 0.5 - cm.radius, 0.0)
		var q := Vector3(p.x, p.y - clampf(p.y, -seg, seg), p.z)
		return cm.radius - q.length() - (tol if q.normalized().dot(upl) > 0.7 else 0.0)
	return -1.0


## Verkko säteitä varten. TriangleMesh.intersect_ray ei näe kolmiota, jonka sivujen ristitulo on alle 1e-5 (sivut n. 3 mm), joten
## ohuet putket ja tiheät pinnat jäivät huomaamatta tai laskettiin väärin: kolmiot suurennetaan, ja osuma() ottaa sen huomioon.
const SUURENNOS := 50.0
static func kolmiot(m: Mesh) -> TriangleMesh:
	if m.has_meta("kolmiot"):
		return m.get_meta("kolmiot")
	var f := m.get_faces()
	if f.is_empty():
		return null
	var t := kolmioverkko(f)
	m.set_meta("kolmiot", t)
	return t


## Kolmioiden kärjistä verkko, jota osuma() osaa lukea (suurennos ja pintojen suunnat).
static func kolmioverkko(f: PackedVector3Array) -> TriangleMesh:
	var t := TriangleMesh.new()
	t.create_from_faces(Transform3D(Basis.from_scale(Vector3.ONE * SUURENNOS), Vector3.ZERO) * f)
	var ulos := PackedVector3Array()  # kolmion ulkopinnan suunta: säteen antama normaali on aina sädettä vasten
	ulos.resize(f.size() / 3)
	for i in ulos.size():
		ulos[i] = (f[i * 3 + 2] - f[i * 3]).cross(f[i * 3 + 1] - f[i * 3]).normalized()
	t.set_meta("ulos", ulos)
	return t


static func osuma(t: TriangleMesh, o: Vector3, d: Vector3) -> Dictionary:
	var h := t.intersect_ray(o * SUURENNOS, d)
	if not h.is_empty():
		h["position"] = (h["position"] as Vector3) / SUURENNOS
		h["ulos"] = (t.get_meta("ulos") as PackedVector3Array)[int(h["face_index"])]
	return h


## Verkon yhtenäiset palat [[TriangleMesh, AABB], ...]: yhdistetty verkko (sisustus.gd yhdista) takaisin osiinsa, jotta
## päällekkäiset tappi, laippa ja levy tarkistetaan kukin omana umpikappaleenaan. Kolmiot ovat samaa palaa, kun niillä on
## yhteinen kärki (0,02 mm).
const PALAT_KOLMIOITA := 300000  # isompaa verkkoa ei jaeta (kortteli): yhtenä kappaleena
static func palat(m: Mesh) -> Array:
	if m.has_meta("palat"):
		return m.get_meta("palat")
	var f := m.get_faces()
	var out := []
	var n := f.size() / 3
	if n > PALAT_KOLMIOITA:
		out.append([kolmiot(m), m.get_aabb()])
	elif n > 0:
		var isa := PackedInt32Array()
		isa.resize(n)
		for i in n:
			isa[i] = i
		var eka := {}  # kärki -> ensimmäinen kolmio
		for i in n * 3:
			var kk := Vector3i((f[i] * 50000.0).round())
			var a := i / 3
			while isa[a] != a:
				isa[a] = isa[isa[a]]
				a = isa[a]
			if eka.has(kk):
				var b: int = eka[kk]
				while isa[b] != b:
					isa[b] = isa[isa[b]]
					b = isa[b]
				isa[maxi(a, b)] = mini(a, b)
			else:
				eka[kk] = a
		var osat := {}
		for i in n:
			var a := i
			while isa[a] != a:
				a = isa[a]
			if not osat.has(a):
				osat[a] = []
			(osat[a] as Array).append(i)
		for a: int in osat:
			if (osat[a] as Array).size() < 4:
				continue  # alle neljä kolmiota: levy, ei umpikappale
			var pf := PackedVector3Array()
			for i: int in osat[a]:
				pf.append(f[i * 3])
				pf.append(f[i * 3 + 1])
				pf.append(f[i * 3 + 2])
			var bb := AABB(pf[0], Vector3.ZERO)
			for q in pf:
				bb = bb.expand(q)
			out.append([kolmioverkko(pf), bb.grow(0.0001)])
	m.set_meta("palat", out)
	return out


## Pisteen syvyys verkon syvimmässä palassa, ks. _syvyys_palassa.
static func syvyys_verkossa(verkon_palat: Array, lp: Vector3, upl: Vector3, tol: float) -> float:
	var s := 0.0
	for p: Array in verkon_palat:
		if (p[1] as AABB).has_point(lp):
			s = maxf(s, _syvyys_palassa(p[0], lp, upl, tol))
	return s


## Pisteen syvyys (paikallisissa metreissä) palan sisällä, 0 = ulkona. Kuuteen suuntaan lasketaan ulos- ja sisäänmenot
## pinnan suunnan mukaan: piste on sisällä, kun ulosmenoja on enemmän vähintään viidessä suunnassa (yksi saa sotkeutua
## yhteneviin pintoihin, ja levy tai avoin kuori ei ole umpikappale). Syvyys on matka lähimpään kohtaan, jossa pääsee ulos.
## V-775: ennen laskettiin vain osumien pariteetti ylöspäin, jolloin ohut pystytanko oli korkeutensa syvyinen.
## upl = ylös paikallisessa avaruudessa (yksikkövektori), tol = ylöspäin osoittavan pinnan sietoraja.
const VERKKO_ASKEL := 0.0002
const VERKKO_OSUMIA := 24
static func _syvyys_palassa(tri: TriangleMesh, lp: Vector3, upl: Vector3, tol: float) -> float:
	var sivu := upl.cross(Vector3.RIGHT if absf(upl.x) < 0.8 else Vector3.BACK).normalized()
	var etu := upl.cross(sivu)
	var sisalla := 0
	var ohi := 0
	var syvyys := INF
	for d: Vector3 in [upl, -upl, sivu, -sivu, etu, -etu]:
		var osumat := []  # [etäisyys, +1 ulos / -1 sisään, pinnan normaali]
		var o := lp
		var summa := 0
		for _i in VERKKO_OSUMIA:
			var h := osuma(tri, o, d)
			if h.is_empty():
				break
			var suunta := 1 if (h["ulos"] as Vector3).dot(d) > 0.0 else -1
			summa += suunta
			osumat.append([((h["position"] as Vector3) - lp).dot(d), suunta, h["ulos"]])
			o = h["position"] + d * VERKKO_ASKEL
		if summa <= 0:
			ohi += 1
			if ohi > 1:
				return 0.0
			continue
		sisalla += 1
		for s: Array in osumat:
			summa -= int(s[1])
			if summa <= 0:
				syvyys = minf(syvyys, float(s[0]) - (tol if (s[2] as Vector3).normalized().dot(upl) > 0.7 else 0.0))
				break
	return maxf(syvyys, 0.0) if sisalla >= 5 else 0.0


## Hahmon (ch) läpimenotarkistus: paistaa koko verkon, etsii radius-säteeltä kiinteät kappaleet (kalusteet, muiden
## hahmojen paistetut pinnat, maa ja lattia) ja ilmoittaa jokaisen, jonka sisällä on vähintään SOLID_MIN_PTS pistettä
## (SOLID_DEPTH sisempänä pintaa; ylöspäin osoittava pinta +SOLID_TOP). Hahmon omat lapset (pipo, kassi) ohitetaan.
## Palauttaa läpimenevien kappaleiden määrän. Ilman näyttöä (headless) ei paisteta eikä tarkisteta.
static func solids(ch: Node3D, space: Node3D, radius := 2.0, vain := []) -> int:
	var skel: Skeleton3D = ch.skeleton
	var bones := []
	for i in skel.get_bone_count():
		bones.append(skel.get_bone_name(i))
	var grp_bones := {"kädet": [], "jalat": [], "pää": [], "vartalo": []}
	for bn: String in bones:
		var gn := "vartalo"
		if bn.contains("arm") or bn.contains("hand") or bn.contains("shoulder") or bn.contains("clavicle") or bn.contains("thumb") or bn.contains("index") or bn.contains("middle") or bn.contains("ring") or bn.contains("pinky"):
			gn = "kädet"
		elif bn.contains("thigh") or bn.contains("calf") or bn.contains("foot") or bn.contains("ball") or bn.contains("toe"):
			gn = "jalat"
		elif bn.contains("head") or bn.contains("neck"):
			gn = "pää"
		(grp_bones[gn] as Array).append(bn)
	var pts := PackedVector3Array()
	var grp_of := PackedStringArray()
	for gn: String in grp_bones:
		if (grp_bones[gn] as Array).is_empty():
			continue
		var gpts := Pose.limb_points(ch, space, grp_bones[gn])
		pts.append_array(gpts)
		for _i in gpts.size():
			grp_of.append(gn)
	if pts.is_empty():
		print("LÄPI ", ch.name, ": ei pintaa (headless?), ei tarkistettu")
		return 0
	var gp := PackedVector3Array()
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for q in pts:
		var g := space.to_global(q)
		gp.append(g)
		lo = lo.min(g)
		hi = hi.max(g)
	var box := AABB(lo, hi - lo).grow(radius)
	var root := ch.get_tree().current_scene
	var all := []
	_meshes(root, all)
	var found := 0
	var tested := 0
	for mi: MeshInstance3D in all:
		# Joustava pinta (meta "pehmea" lukuna, esim. nojatuolin selkätyyny 0,03): pisteet saavat painua näin syvälle.
		var jousto := float(mi.get_meta("pehmea")) if mi.has_meta("pehmea") and typeof(mi.get_meta("pehmea")) == TYPE_FLOAT else 0.0
		if ch.is_ancestor_of(mi) or (mi.has_meta("pehmea") and jousto <= 0.0) or (mi.has_meta("draped") and not mi.has_meta("yhdistetty")):
			continue  # oma kiinnitys (pipo, kassi), oma iho, pehmeät kappaleet (meta "pehmea" = true) ja maaston laatat ("draped": maa tarkistetaan säteellä). merge_staticin yhdistämät kalusteet ("yhdistetty") tarkistetaan (V-775)
		var m: Mesh = mi.mesh
		var xf: Transform3D = mi.global_transform
		var tri := []  # muun kuin perusmuodon palat
		var lbox := xf * m.get_aabb()
		if mi.skin != null:
			continue  # hahmojen iho käsitellään erikseen (_chars_touch)
		if not lbox.intersects(box) or not (vain.is_empty() or vain.any(func(v: Node3D) -> bool: return v.is_ancestor_of(mi))):
			continue
		var prim := m is BoxMesh or m is CylinderMesh or m is SphereMesh or m is CapsuleMesh
		var rengas := m as TorusMesh  # ratti: ohut kehä, syvyys kehän akselista (pystysäde liioittelee pystyssä kehässä)
		if not prim and rengas == null:
			if m is PlaneMesh or m is QuadMesh:
				continue
			tri = palat(m)
			if tri.is_empty():
				continue
		tested += 1
		var raja := maxf(SOLID_DEPTH, jousto) if rengas == null else (rengas.outer_radius - rengas.inner_radius) * 0.2
		var inv := xf.affine_inverse()
		var scl := xf.basis.get_scale().abs().min_axis_index()
		var k: float = xf.basis.get_scale().abs()[scl]
		var upl := (inv.basis * Vector3.UP).normalized()
		var n := 0
		var deepest := 0.0
		var gcount := {}
		var vlo := Vector3(INF, INF, INF)
		var vhi := -vlo
		for gi in gp.size():
			var g := gp[gi]
			if not lbox.has_point(g):
				continue
			var lp := inv * g
			var dep := 0.0
			if prim:
				dep = _depth_local(m, lp, upl, SOLID_TOP / k) * k
			elif rengas != null:
				var puoli := (rengas.outer_radius - rengas.inner_radius) / 2.0
				dep = (puoli - Vector2(Vector2(lp.x, lp.z).length() - rengas.inner_radius - puoli, lp.y).length()) * k
			else:
				dep = syvyys_verkossa(tri, lp, upl, SOLID_TOP / k) * k
			if dep > raja:
				n += 1
				gcount[grp_of[gi]] = int(gcount.get(grp_of[gi], 0)) + 1
				vlo = vlo.min(g)
				vhi = vhi.max(g)
				deepest = maxf(deepest, dep + (SOLID_TOP if prim and _depth_local(m, lp, upl, 0.0) * k > dep + 0.001 else 0.0))
		if n >= SOLID_MIN_PTS:
			found += 1
			print("LÄPI %s %s -> %s [%s %s] pisteitä %d syvin %.3f m, ryhmät %s, pisteiden alue %s .. %s" % [ch.name, ch.global_position.snapped(Vector3.ONE * 0.01), str(root.get_path_to(mi)), m.get_class(), lbox, n, deepest, str(gcount), vlo.snapped(Vector3.ONE * 0.01), vhi.snapped(Vector3.ONE * 0.01)])
	if vain.is_empty():
		found += _ground(ch, space, bones)
		found += _chars_touch(ch, space, gp, bones, root)
	print("LÄPI %s: %d kappaletta tarkistettu, %d läpimenoa" % [ch.name, tested, found])
	return found


## Miehen sukuelimet (Genitals-osa, mpfb_rig.gd _genitals_drape) kiinteiden kappaleiden (lauteet, penkit) sisällä: syvin
## kohta metreinä (0 = ei läpimenoa tai osaa ei näy). Ei istuimen sietorajaa (SOLID_TOP): pakarat painuvat laudetta vasten,
## mutta sukuelin lepää lauteen pinnalla eikä mene sen läpi. Tulostaa SUKUELIN-rivin.
static func sukuelimet(ch: Node3D, space: Node3D) -> float:
	var skel: Skeleton3D = ch.skeleton
	var gm := skel.get_node_or_null("Genitals") as MeshInstance3D
	if gm == null or not gm.is_visible_in_tree():
		return 0.0
	var piilo := []
	for c in skel.get_children():
		if c is MeshInstance3D and c != gm and (c as MeshInstance3D).visible:
			(c as MeshInstance3D).visible = false
			piilo.append(c)
	var bones := []
	for i in skel.get_bone_count():
		bones.append(skel.get_bone_name(i))
	var pts := Pose.limb_points(ch, space, bones)
	for c in piilo:
		(c as MeshInstance3D).visible = true
	if pts.is_empty():
		return 0.0
	var gp := PackedVector3Array()
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for q in pts:
		var g := space.to_global(q)
		gp.append(g)
		lo = lo.min(g)
		hi = hi.max(g)
	var box := AABB(lo, hi - lo).grow(0.05)
	var all := []
	_meshes(ch.get_tree().current_scene, all)
	var syvin := 0.0
	var missa := ""
	var n_sis := 0
	for mi: MeshInstance3D in all:
		if ch.is_ancestor_of(mi) or mi.skin != null or mi.has_meta("pehmea") or (mi.has_meta("draped") and not mi.has_meta("yhdistetty")):
			continue
		var m: Mesh = mi.mesh
		var xf: Transform3D = mi.global_transform
		if not (xf * m.get_aabb()).intersects(box) or m is PlaneMesh or m is QuadMesh:
			continue
		var prim := m is BoxMesh or m is CylinderMesh or m is SphereMesh or m is CapsuleMesh
		var tri := [] if prim else palat(m)
		if not prim and tri.is_empty():
			continue
		var inv := xf.affine_inverse()
		var k: float = xf.basis.get_scale().abs()[xf.basis.get_scale().abs().min_axis_index()]
		var upl := (inv.basis * Vector3.UP).normalized()
		for g in gp:
			var lp := inv * g
			var dep := 0.0
			if prim:
				dep = _depth_local(m, lp, upl, 0.0) * k
			else:
				dep = syvyys_verkossa(tri, lp, upl, 0.0) * k
			if dep > 0.002:
				n_sis += 1
			if dep > syvin:
				syvin = dep
				missa = str(ch.get_tree().current_scene.get_path_to(mi))
	# Alin piste ja lähin sen alla oleva ylöspäin osoittava pinta (säde alas): rako lauteeseen.
	var alin := gp[0]
	for g in gp:
		if g.y < alin.y:
			alin = g
	var rq := PhysicsRayQueryParameters3D.create(alin + Vector3(0, 0.25, 0), alin - Vector3(0, 0.6, 0))
	var osu := ch.get_world_3d().direct_space_state.intersect_ray(rq)
	var pinta := "ei törmäyspintaa alla" if osu.is_empty() else "törmäyspinta %.3f (%s)" % [(osu.position as Vector3).y, (osu.collider as Node).name]
	var kansi := -INF  # verkkojen rajauslaatikoiden yläreunat alimman pisteen kohdalla (lauteet ovat laatikoita)
	var kansi_nimi := ""
	for mi: MeshInstance3D in all:
		if ch.is_ancestor_of(mi) or mi.skin != null:
			continue
		var bb: AABB = mi.global_transform * mi.mesh.get_aabb()
		if bb.size.y > 1.5 or maxf(bb.size.x, bb.size.z) > 6.0:
			continue
		if alin.x >= bb.position.x and alin.x <= bb.end.x and alin.z >= bb.position.z and alin.z <= bb.end.z \
				and bb.end.y > alin.y - 0.25 and bb.end.y < alin.y + 0.25 and bb.end.y > kansi:
			kansi = bb.end.y
			kansi_nimi = str(mi.name)
	pinta += ", verkon kansi %.3f (%s)" % [kansi, kansi_nimi] if kansi > -INF else ", ei verkkoa alla"
	for c in ch.get("_gen_chains"):
		var ys := []
		for q: Vector3 in c.p:
			ys.append("%.3f" % q.y)
		print("SUKUKETJU %s: istuin %.3f, nivelet y %s, säde %s" % [ch.name, float(c.get("seat", -INF)), ys, c.rad])
	if OS.get_environment("SUKU_DEBUG") != "":
		var bk: ArrayMesh = gm.bake_mesh_from_current_skeleton_pose()
		var bmin := Vector3(INF, INF, INF)
		var bmax := -bmin
		for v in bk.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var gv: Vector3 = gm.global_transform * v
			bmin = bmin.min(gv)
			bmax = bmax.max(gv)
		print("SUKU_DEBUG paistettu (Godot) %s..%s, laskettu %s..%s, Genitals.transform %s, body.transform %s" % [
			bmin.snapped(Vector3.ONE * 0.001), bmax.snapped(Vector3.ONE * 0.001), lo.snapped(Vector3.ONE * 0.001),
			hi.snapped(Vector3.ONE * 0.001), gm.transform, ch.body_mi.transform])
		for mi: MeshInstance3D in all:
			if ch.is_ancestor_of(mi) or mi.skin != null:
				continue
			var bb: AABB = mi.global_transform * mi.mesh.get_aabb()
			if alin.x >= bb.position.x and alin.x <= bb.end.x and alin.z >= bb.position.z and alin.z <= bb.end.z \
					and bb.end.y > alin.y - 0.1 and bb.position.y < alin.y + 0.4:
				var sis := 0
				for g in gp:
					if bb.has_point(g):
						sis += 1
				print("SUKU_DEBUG %s (%s, isä %s) %s aabb %s..%s pehmea %s draped %s pisteitä aabb:ssa %d" % [mi.name, mi.mesh.get_class(),
					mi.get_parent().name, str(ch.get_tree().current_scene.get_path_to(mi)).right(60), bb.position.snapped(Vector3.ONE * 0.01),
					bb.end.snapped(Vector3.ONE * 0.01), mi.has_meta("pehmea"), mi.has_meta("draped"), sis])
	print("SUKUELIN %s: %d pistettä, %d kappaleen sisällä, syvin %.3f m %s; alin %.3f, %s" % [ch.name, gp.size(), n_sis, syvin, missa,
		alin.y, pinta])
	if sauma(ch) > 0.003:
		print("TESTI VIKA sukuelinten sauma aukeaa (SAUMA-rivi, %s)" % ch.name)
	if reidet(ch) > 0.005:
		print("TESTI VIKA sukuelimet reiden sisällä (REISI-rivi, %s)" % ch.name)
	return syvin


## Sukuelinten sauma rungon ihoon ja peniksen ja pussin välillä (mpfb_rig.gd _genitals_drape): kiinnitysrenkaan pisteelle
## (verkon ylin 6 %) lähin rungon piste lepoasennossa, ja asennossa näiden etäisyyden muutos; osien yhteisten pisteiden
## (sauma) etäisyys asennossa. Palauttaa suurimman raon metreinä ja tulostaa SAUMA-rivin. Ilman puristuslaatikoita
## (press_boxes) rungon piste ilman painumaa.
static func sauma(ch: Node3D) -> float:
	var skel: Skeleton3D = ch.skeleton
	var gm := skel.get_node_or_null("Genitals") as MeshInstance3D
	if gm == null or not gm.is_visible_in_tree() or ch.body_mi == null:
		return 0.0
	var gs: Dictionary = Pose._src_arrays(gm)
	var bs: Dictionary = Pose._src_arrays(ch.body_mi)
	if gs.is_empty() or bs.is_empty():
		return 0.0
	var gv: PackedVector3Array = gs.vs
	var bv: PackedVector3Array = bs.vs
	var top := -INF
	var bot := INF
	for q in gv:
		top = maxf(top, q.y)
		bot = minf(bot, q.y)
	var rengas := 0.0
	for i in gv.size():
		if top - gv[i].y >= (top - bot) * 0.06:
			continue
		var best := -1
		var bd := INF
		for j in bv.size():
			var dd := gv[i].distance_squared_to(bv[j])
			if dd < bd:
				bd = dd
				best = j
		var d0 := sqrt(bd)
		var d1 := _skinned(skel, gm, gs, i).distance_to(_skinned(skel, ch.body_mi, bs, best))
		rengas = maxf(rengas, absf(d1 - d0))
	var sauma_osat := 0.0
	for i in gv.size():
		for j in range(i + 1, gv.size()):
			if gv[i].distance_squared_to(gv[j]) < 1e-10:
				sauma_osat = maxf(sauma_osat, _skinned(skel, gm, gs, i).distance_to(_skinned(skel, gm, gs, j)))
	print("SAUMA %s: kiinnitysrengas rungosta enintään %.4f m (muutos lepoasennosta), osien saumat enintään %.4f m" % [
		ch.name, rengas, sauma_osat])
	return maxf(rengas, sauma_osat)


## Sukuelinten verkon pisteiden syvyys reisien sisällä (Lapimenot.parts: säde lihan sisällä, + REISI_PINTA = arvioitu
## iho); reiden yläpäässä säde kapenee kuten character.gd _gen_reisivoima (pussi painuu reisien väliin). Palauttaa syvimmän (m) ja tulostaa REISI-rivin, jos tulosta.
const REISI_PINTA := 0.008
## Kiinnityskohtien (tyven rengas ja osien sauma) ympäristö jää pois reisimittauksesta: se on haaran ihossa, ja reiden
## kappaleen arvio (sylinteri) leikkaa haaraa jo seistessä levossa (2,5 cm:n rajauksella 1,9 cm syvyys tyven sivuilla).
## Saunan haarakuvissa (SUKU_LAHI=1, ylhäältä) näissä kohdissa ei näy läpimenoa, joten mitataan vapaat osat.
const REISI_KIINNITYS := 0.04
static func reidet(ch: Node3D, tulosta := true) -> float:
	var skel: Skeleton3D = ch.skeleton
	var gm := skel.get_node_or_null("Genitals") as MeshInstance3D
	if gm == null or not gm.is_visible_in_tree() or ch.body_mi == null:
		return 0.0
	var gs: Dictionary = Pose._src_arrays(gm)
	var ps: Dictionary = Lapimenot.parts(ch)
	if gs.is_empty() or ps.is_empty():
		return 0.0
	# Kiinnityskohdat (tyven rengas ja osien sauma, REISI_KIINNITYS säteellä) ovat haaran ihossa: ne eivät ole läpimenoja.
	var gv: PackedVector3Array = gs.vs
	var top := -INF
	var bot := INF
	for q in gv:
		top = maxf(top, q.y)
		bot = minf(bot, q.y)
	var att := PackedVector3Array()
	for i in gv.size():
		if top - gv[i].y < (top - bot) * 0.06:
			att.append(gv[i])
		for j in range(i + 1, gv.size()):
			if gv[i].distance_squared_to(gv[j]) < 1e-10:
				att.append(gv[i])
	var vapaa := []
	for i in gv.size():
		var ok := true
		for q in att:
			if gv[i].distance_to(q) < REISI_KIINNITYS:
				ok = false
				break
		if ok:
			vapaa.append(i)
	var syvin := 0.0
	var missa := ""
	for nm in ["thigh_l", "thigh_r"]:
		if not ps.has(nm):
			continue
		var pt: Dictionary = ps[nm]
		var gi := skel.get_bone_global_pose(pt.bi).affine_inverse()
		var ax: Vector3 = pt.a
		var t0: float = pt.t0
		var t1: float = pt.t1
		for i: int in vapaa:
			var d: Vector3 = gi * _skinned(skel, gm, gs, i) - (pt.c as Vector3)
			var tt := d.dot(ax)
			if tt < t0 or tt > t1:
				continue
			var kap := lerpf(0.75, 1.0, smoothstep(t0, t0 + (t1 - t0) * 0.15, tt))  # = character.gd GEN_THIGH_TOP, _FROM
			var syv := Lapimenot._radius(pt, tt, d) * kap + REISI_PINTA - (d - ax * tt).length()
			if syv > syvin:
				syvin = syv
				missa = "%s (lepo %s, t %.2f / %.2f..%.2f)" % [nm, gv[i], tt, t0, t1]
	if tulosta:
		print("REISI %s: sukuelimet reiden sisällä syvimmillään %.3f m %s" % [ch.name, syvin, missa])
	return syvin


## Verkon pisteen vi paikka luurangon avaruudessa nykyasennossa (skinnaus kuten Pose.limb_points, ilman painumaa).
static func _skinned(skel: Skeleton3D, mi: MeshInstance3D, src: Dictionary, vi: int) -> Vector3:
	var per: int = src.per
	var out := Vector3.ZERO
	for k in per:
		var wk: float = (src.bw as PackedFloat32Array)[vi * per + k]
		if wk > 0.0:
			out += (Pose._bind_mat(skel, mi.skin, (src.bi as PackedInt32Array)[vi * per + k]) * (src.vs as PackedVector3Array)[vi]) * wk
	return out


## Tarkistaa kaikki hahmot, jotka ovat center-pisteen lähellä (size/2 + 0.5 m). Kutsutaan views-kuvauksen yhteydessä.
static func solids_near(cam: Camera3D, center: Vector3, size: float, radius := 2.0) -> int:
	var root := cam.get_tree().current_scene
	var list := []
	_chars(root, list)
	var bad := 0
	for c: Node3D in list:
		if not c.is_visible_in_tree() or c.global_position.distance_to(center) > size * 0.5 + 0.5:
			continue
		var space: Node3D = root if root is Node3D else c.get_parent() as Node3D
		bad += solids(c, space, radius)
	return bad


## Hahmo toisen hahmon pinnan läpi/kiinni: A:n pisteet (ei kädet ja sormet, jotka saavat koskettaa) alle 5 mm päässä B:n
## paistetuista pisteistä. Paistettu verkko ei ole umpinainen, joten mitataan etäisyyttä, ei sisäpuolisuutta.
static func _chars_touch(ch: Node3D, space: Node3D, gp: PackedVector3Array, bones: Array, root: Node) -> int:
	var others := []
	_chars(root, others)
	var found := 0
	var mine := []
	for b: String in bones:
		if not (b.contains("hand") or b.contains("thumb") or b.contains("index") or b.contains("middle") or b.contains("ring") or b.contains("pinky")):
			mine.append(b)
	var mp := Pose.limb_points(ch, space, mine)
	for o: Node3D in others:
		if o == ch or not o.is_visible_in_tree() or o.global_position.distance_to(ch.global_position) > 3.0:
			continue
		# Toisen hahmon tarkoituksella koskettavat kämmenet (meta kosketus_luut, PariOte.hand_to) ja niiden sormet pois.
		var marked: Dictionary = o.get_meta("kosketus_luut", {})
		var ob := []
		for i in (o.get("skeleton") as Skeleton3D).get_bone_count():
			var bn := (o.get("skeleton") as Skeleton3D).get_bone_name(i)
			var skip := false
			for mh: String in marked:
				var lr := mh.right(2)
				if bn == mh or (bn.ends_with(lr) and (bn.contains("thumb") or bn.contains("index") or bn.contains("middle") or bn.contains("ring") or bn.contains("pinky"))):
					skip = true
			if not skip:
				ob.append(bn)
		var cell := {}
		for q in Pose.limb_points(o, space, ob):
			cell[Vector3i((q / 0.01).floor())] = q
		var n := 0
		var near := INF
		for q in mp:
			var c := Vector3i((q / 0.01).floor())
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					for dz in range(-1, 2):
						var key := c + Vector3i(dx, dy, dz)
						if cell.has(key):
							var d: float = (cell[key] as Vector3).distance_to(q)
							if d < 0.005:
								near = minf(near, d)
								n += 1
		if n >= SOLID_MIN_PTS:
			found += 1
			print("LÄPI %s -> %s (hahmo) pisteitä %d lähin %.3f m" % [ch.name, o.name, n, near])
	return found


## Maa: fysiikkasäde alas jokaisesta pisteestä (maski Terrain.COLLISION_LAYER); piste on maan sisällä, kun maa on sen
## yläpuolella yli SOLID_DEPTH + SOLID_TOP. Jalkaterät (foot, ball, toe) ja muu keho raportoidaan erikseen.
## Palauttaa kappaleiden (0-2) määrän.
static func _ground(ch: Node3D, space: Node3D, bones: Array) -> int:
	var feet := []
	var rest := []
	for b: String in bones:
		(feet if b.begins_with("foot") or b.begins_with("ball") or b.begins_with("toe") else rest).append(b)
	var ss := ch.get_world_3d().direct_space_state
	var found := 0
	for grp in [["jalkaterä", feet], ["muu", rest]]:
		var n := 0
		var deepest := 0.0
		var gy := 0.0
		for q in Pose.limb_points(ch, space, grp[1] as Array):
			var g := space.to_global(q)
			var hit := ss.intersect_ray(PhysicsRayQueryParameters3D.create(g + Vector3(0, 1, 0), g - Vector3(0, 2, 0), Terrain.COLLISION_LAYER))
			if hit.is_empty():
				continue
			var dep: float = (hit["position"] as Vector3).y - g.y - SOLID_TOP
			if dep > SOLID_DEPTH:
				n += 1
				if dep > deepest:
					deepest = dep
					gy = (hit["position"] as Vector3).y
		if n >= SOLID_MIN_PTS:
			found += 1
			print("LÄPI %s -> maa (%s) pisteitä %d syvin %.3f m, maa y %.3f" % [ch.name, grp[0], n, deepest, gy])
	return found
