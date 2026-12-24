extends Node

const B := preload("res://scripts/build.gd")
## Getaway-video Kajaanissa: yksi yhtäjaksoinen ajo kypäräkameralla (kuskin pää, kallistus mutkissa, tärinä) kovaa
## kaupungin läpi kaikkien hienojen rakennusten ohi (BUILDING_LOOKS, kirkot, asemat, kirjasto, linna; patsaat eivät).
## Reitti: rakennusten lähimmät ajokadut järjestyksessä, väliin katuverkon reitti (kajaani.gd street_route); reitin
## piikit (käy kadulla ja kääntyy takaisin) poistetaan, jotta ajo ei tee U-käännöksiä. Mopo boost 1,35 (n. 80 km/h),
## nopeus mutkan mukaan, väistö säteillä, osuma ei kaada. Ilman tekstejä.
## Ajo: GODOT_AIKARAJA=5400 tools/testit/aja.sh --video scene kajaani_getaway
## Reitti ilman videota: aja.sh --headless scene kajaani_getaway --ga=reitti
## Vain osa reitistä (m alusta): --ga-alku=2000 --ga-loppu=2400, esim. kuiva-ajon jumin kohta uudelleen

var main: Node3D
var k: Node3D
var mp: CharacterBody3D
var cam: Camera3D
var shot_path := ""
var shot_n := 0
var frame_n := 0

const VTOP := 22.0  # m/s suoralla (79 km/h)
const VTURN := 4.5  # m/s jyrkimmässä mutkassa (6 m/s:lla mopo kaarsi Linnankadun kulmassa terassille)

# [nimi, rakennuksen keskipiste]: järjestys on reitti.
const STOPS := [
	["Lähetyskoti", Vector2(-320, -81)],
	["Linja-autoasema", Vector2(-435, -250)],
	["Lyseo", Vector2(-300, -240)],
	["Kainuun museo ja Sissilinna", Vector2(-40, -228)],
	["Kauppakatu 1–3", Vector2(-77, -390)],
	["Hupari", Vector2(646, -325)],
	["Hotelli Kajaani", Vector2(769, -325)],
	["Kaukametsä", Vector2(248, -697)],
	["Hotelli Kajanus", Vector2(137, -674)],
	["Koivukosken voimalaitos", Vector2(-138, -728)],
	["Kauppatori", Vector2(-163, -500)],
	["Kaupunginteatteri", Vector2(-213, -473)],
	["Kaupungintalo", Vector2(-242, -398)],
	["Anttila", Vector2(-220, -571)],
	["Yhdyspankki ja Valjus", Vector2(-275, -545)],
	["Kauppakatu 9", Vector2(-275, -600)],
	["Wuori ja Texman", Vector2(-350, -615)],
	["Kajaanin kirkko", Vector2(-462, -565)],
	["Ortodoksinen kirkko", Vector2(-572, -468)],
	["Kino Sisu", Vector2(-941, -454)],
	["Keskuskoulu", Vector2(-688, -634)],
	["Seurahuone", Vector2(-327, -672)],
	["Pekka Heikkisen leipomo", Vector2(-274, -701)],
	["Kapteenin Kulma", Vector2(-380, -699)],
	["Kauppakatu 17", Vector2(-394, -751)],
	["Kauppakatu 30 (Domino)", Vector2(-473, -734)],
	["Raatihuone", Vector2(-504, -778)],
	["Taidemuseo", Vector2(-530, -760)],
	["Kainuun Sanomat", Vector2(-516, -806)],
	["Pitkä Taneli", Vector2(-432, -800)],
	["Wanha Kerho", Vector2(-630, -931)],
	["Seminaari", Vector2(-675, -1090)],
	["Satamakatu 2", Vector2(-966, -1071)],
	["Pääkirjasto", Vector2(-547, -1020)],
	["Koskikara", Vector2(-388, -976)],
	["Ämmäkosken voimala", Vector2(-416, -1049)],
	["Lussitupa", Vector2(-337, -1132)],
	["Karolineburg", Vector2(-369, -1253)],
	# Viimeisenä: Linnansilta on linnan saarelle umpikuja (kapealla sillalla U-käännös jäi kaiteeseen), joten video
	# päättyy sillalle kohti linnaa.
	["Kajaanin linna", Vector2(-285, -1034)],
]


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(tag: String) -> void:
	if shot_path == "":
		return
	shot_n += 1
	await load("res://tools/testit/ruutu.gd").kuva(self, shot_path.replace(".png", "_%03d_%s.png" % [shot_n, tag]))


func _route_len(r: PackedVector2Array) -> float:
	var s := 0.0
	for i in r.size() - 1:
		s += r[i].distance_to(r[i + 1])
	return s


## Kohteiden järjestys katuverkon etäisyyksillä: lähin naapuri ja 2-opt, alku asemalla ja loppu viimeisessä (linna).
## Käsin tehty järjestys kulki joen yli edestakaisin (11,7 km).
func _optimize(start: Vector2) -> Array:
	var n := STOPS.size()
	var nodes: Array[Vector2] = [start]
	for st: Array in STOPS:
		nodes.append(k.nearest_street(st[1], true)[0])
	var m := n + 1
	var dist: Array = []
	for a in m:
		var row := PackedFloat32Array()
		row.resize(m)
		for b in m:
			if a == b:
				continue
			var r: PackedVector2Array = k.street_route(nodes[a], nodes[b])
			row[b] = (_route_len(r) + nodes[a].distance_to(r[0]) + r[r.size() - 1].distance_to(nodes[b])) if r.size() > 0 else nodes[a].distance_to(nodes[b]) * 3.0
		dist.append(row)
	# Lähin naapuri (loppu n kiinteä), sitten 2-opt sisäväleille.
	var tour: Array[int] = [0]
	var left := {}
	for i in range(1, n):
		left[i] = true
	while not left.is_empty():
		var last: int = tour[tour.size() - 1]
		var best := -1
		for c: int in left:
			if best < 0 or dist[last][c] < dist[last][best]:
				best = c
		tour.append(best)
		left.erase(best)
	tour.append(n)
	var tlen := func(t: Array[int]) -> float:
		var s := 0.0
		for i in t.size() - 1:
			s += dist[t[i]][t[i + 1]]
		return s
	var improved := true
	while improved:
		improved = false
		for i in range(1, tour.size() - 2):
			for j in range(i + 1, tour.size() - 1):
				var d0: float = dist[tour[i - 1]][tour[i]] + dist[tour[j]][tour[j + 1]]
				var d1: float = dist[tour[i - 1]][tour[j]] + dist[tour[i]][tour[j + 1]]
				if d1 + 0.5 < d0:
					var seg := tour.slice(i, j + 1)
					seg.reverse()
					for q in seg.size():
						tour[i + q] = seg[q]
					improved = true
	print("GA järjestys optimoitu: %.0f m" % tlen.call(tour))
	var out: Array = []
	for i in range(1, tour.size()):
		out.append(STOPS[tour[i] - 1])
	return out


## Lyhyt reitti (--ga=lyhyt, enintään 2 min): asemalta ydinkeskustaan, pillurallin kierros (Kauppakatu, Kirkkokatu,
## Pohjolankatu, Lönnrotinkatu; kajaani.gd pilluralli_reitti) kierroksia LYHYT_KIERROKSET ja Linnansillan yli pohjoiseen
## Ahontielle (silta etelästä pohjoiseen saaren kautta, 138 m).
const LYHYT_KIERROKSET := 0.6  # 2 min:iin mahtuu (asemalta keskustaan n. 45 s, silta ja loppu n. 30 s)
const LYHYT_POHJOISEEN := 80.0  # m sillan pohjoispäästä


func _plan_short() -> Dictionary:
	var start := Vector2(mp.position.x, mp.position.z)
	var loop3: PackedVector3Array = k.pilluralli_reitti()
	var loop := PackedVector2Array()
	for q in loop3:  # globaali kehys (pilluralli_reitti), 2 m välein
		var ql: Vector3 = k.to_local(q)
		loop.append(Vector2(ql.x, ql.z))
	var looplen := _route_len(loop)
	# Kierrokselle asemaa lähimmästä kohdasta.
	var i0 := 0
	for i in loop.size():
		if loop[i].distance_to(start) < loop[i0].distance_to(start):
			i0 = i
	var pts := PackedVector2Array([start])
	for q in k.street_route(start, loop[i0]):
		pts.append(q)
	var want := looplen * LYHYT_KIERROKSET
	var acc := 0.0
	var i := i0
	while acc < want:
		var a := loop[i % loop.size()]
		var b := loop[(i + 1) % loop.size()]
		pts.append(b)
		acc += a.distance_to(b)
		i += 1
	# Linnansilta etelästä pohjoiseen.
	var nend: Vector2 = k._ls_a
	var send: Vector2 = k._ls_a + k._ls_d * 138.0
	var cur := pts[pts.size() - 1]
	for q in k.street_route(cur, send):
		pts.append(q)
	pts.append(send - k._ls_d * 4.0)
	for t in range(20, 138, 20):
		pts.append(send - k._ls_d * float(t))
	pts.append(nend - k._ls_d * 3.0)
	# Pohjoiseen Ahontietä: katuverkon reitti sillan pohjoispäästä kaukaiseen pohjoiseen pisteeseen, LYHYT_POHJOISEEN m.
	var north: PackedVector2Array = k.street_route(nend, nend + Vector2(30.0, -400.0))
	var nacc := 0.0
	var prevq := nend
	for q in north:
		nacc += prevq.distance_to(q)
		prevq = q
		if q.distance_to(pts[pts.size() - 1]) > 2.0:
			pts.append(q)
		if nacc > LYHYT_POHJOISEEN:
			break
	var res := _collapse(_clear_obstacles(_densify(pts)), {})
	print("GA lyhyt: kierros %.0f m, kierroksia %.2f, reitti %.0f m" % [looplen, LYHYT_KIERROKSET, _route_len(res[0])])
	return {"pts": res[0], "marks": [], "removed": res[1], "uturns": 0}


## Esteet reitiltä: jokainen piste pallokyselyllä (säde 1,3 m, mopon korkeudella, ei maastoa); osuessa piste siirretään
## sivuun 1-4 m ensimmäiseen vapaaseen ja ajettavaan kohtaan (Pitkän Tanelin terassi ulottuu Linnankadulle, jonka
## keskiviivalla reitti kulki, ja mopo jäi siihen kiinni).
func _clear_obstacles(pts: PackedVector2Array) -> PackedVector2Array:
	var space := k.get_world_3d().direct_space_state
	var qp := PhysicsShapeQueryParameters3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.3
	qp.shape = sph
	qp.collision_mask = 1
	qp.exclude = [mp.get_rid()]
	var blocked := func(q: Vector2) -> bool:
		if k.on_bridge(Vector3(q.x, 0, q.y)):
			return false  # sillan kansi ja kaiteet ovat samaa kappaletta
		qp.transform = Transform3D(Basis(), k.to_global(Vector3(q.x, k.h(q.x, q.y) + 0.8, q.y)))
		return not space.intersect_shape(qp, 1).is_empty()
	var vapaa := func(c: Vector2) -> bool:
		return k.drivable(c.x, c.y) and k._no_building(c, 1.0) and not blocked.call(c)
	var normaali := func(i: int) -> Vector2:
		return (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized().orthogonal()
	var siirto := {}  # reittipiste -> siirto sivulle (m)
	for i in pts.size():
		if blocked.call(pts[i]):
			for m: float in [1.0, -1.0, 2.0, -2.0, 3.0, -3.0, 4.0, -4.0]:
				if vapaa.call(pts[i] + normaali.call(i) * m):
					siirto[i] = m
					break
	# Naapuripisteet mukaan: siirto pysyy 5 m esteen molemmin puolin ja palaa reitille 13 m:n päässä. Pelkkien osuvien
	# pisteiden siirto jätti jyrkän mutkan, jonka mopo oikaisi esteen kulman läpi.
	var levea := siirto.duplicate()
	for i: int in siirto:
		for suunta: int in [-1, 1]:
			var d := 0.0
			var j := i + suunta
			while j >= 0 and j < pts.size():
				d += pts[j].distance_to(pts[j - suunta])
				if d > 13.0:
					break
				var m: float = siirto[i] * clampf((13.0 - d) / 8.0, 0.0, 1.0)
				if not siirto.has(j) and absf(m) > absf(float(levea.get(j, 0.0))) and vapaa.call(pts[j] + normaali.call(j) * m):
					levea[j] = m
				j += suunta
	var out := PackedVector2Array()
	for i in pts.size():
		out.append(pts[i] + normaali.call(i) * float(levea.get(i, 0.0)))
	if not siirto.is_empty():
		print("GA esteiden takia siirrettyjä reittipisteitä %d (naapureineen %d)" % [siirto.size(), levea.size()])
	return out


## Reitin osa valitsimista --ga-alku=<m> ja --ga-loppu=<m> (matka reitin alusta); ilman niitä koko reitti.
func _osa(pts: PackedVector2Array) -> PackedVector2Array:
	var alku := 0.0
	var loppu := INF
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ga-alku="):
			alku = float(a.substr(10))
		elif a.begins_with("--ga-loppu="):
			loppu = float(a.substr(11))
	if alku <= 0.0 and loppu == INF:
		return pts
	var out := PackedVector2Array()
	var s := 0.0
	for i in pts.size():
		if i > 0:
			s += pts[i].distance_to(pts[i - 1])
		if s >= alku and s <= loppu:
			out.append(pts[i])
	if out.size() < 2:
		print("TESTI VIKA reitin osa %.0f-%.0f m on tyhjä (reitti %.0f m)" % [alku, loppu, s])
		return pts
	if alku > 0.0:
		_place_mopo(out[0], (out[1] - out[0]).normalized())
	return out


## Reitti tiheämmäksi (enintään 3 m välit), jotta esteen kohta löytyy pisteestä.
func _densify(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array([pts[0]])
	for i in range(1, pts.size()):
		var a := out[out.size() - 1]
		var n := int(a.distance_to(pts[i]) / 3.0)
		for m in range(1, n + 1):
			out.append(a.lerp(pts[i], float(m) / (n + 1)))
		out.append(pts[i])
	return out


## Pistojen kutistus: yli 120°:n piikki (alle 25 m edellisestä) pois toistuvasti, paitsi keep-pisteet; ei kaksoispisteitä
## (poistettu kärki jätti ennen B, B, jolloin kääntöä ei tunnistettu ja mopo kääntyi paikallaan).
func _collapse(src: PackedVector2Array, keep: Dictionary) -> Array:
	var pts := src
	var removed := 0
	var changed := true
	while changed:
		changed = false
		var out := PackedVector2Array([pts[0]])
		for i in range(1, pts.size() - 1):
			var a := (pts[i] - out[out.size() - 1]).normalized()
			var b := (pts[i + 1] - pts[i]).normalized()
			var kept := keep.has(Vector2i(roundi(pts[i].x * 10.0), roundi(pts[i].y * 10.0)))
			if not kept and a.dot(b) < -0.5 and pts[i].distance_to(out[out.size() - 1]) < 25.0:
				removed += 1
				changed = true
			elif pts[i].distance_to(out[out.size() - 1]) > 0.5:
				out.append(pts[i])
		out.append(pts[pts.size() - 1])
		pts = out
	return [pts, removed]


func _dist_to_route(c: Vector2, r: PackedVector2Array) -> float:
	var best := INF
	for q in range(r.size() - 1):
		best = minf(best, Geometry2D.get_closest_point_to_segment(c, r[q], r[q + 1]).distance_to(c))
	return best


## Koko reitti: asemalta rakennusten lähimmille ajokaduille; piikit ja tiheät pisteet pois.
func _plan() -> Dictionary:
	var start := Vector2(mp.position.x, mp.position.z)
	var pts := PackedVector2Array([start])
	var marks: Array = []  # [reitin indeksi, nimi]
	var cur := start
	var tips: Array = []  # [kohteen katupiste, rakennus]
	var order := _optimize(start)
	for st: Array in order:
		var c: Vector2 = st[1]
		var tgt: Vector2 = k.nearest_street(c, true)[0]
		var leg: PackedVector2Array = k.street_route(cur, tgt)
		# Rakennuksen kohdalle kadun projektiota (tgt) ei lisätä: se oli usein katuverkon sivussa, ja käynti siinä teki
		# rakennuksen kohdalle mutkan, jonka takia mopo jarrutti ilman näkyvää syytä. Katuverkon reitti kulkee ohi.
		if leg.is_empty():
			leg.append(tgt)
		for q in leg:
			if q.distance_to(pts[pts.size() - 1]) > 2.0:
				pts.append(q)
		marks.append([pts.size() - 1, st[0]])
		print("GA osuus %-28s %5.0f m (kadulle %.0f m rakennuksesta)" % [st[0], _route_len(leg) + cur.distance_to(leg[0]) if leg.size() > 0 else 0.0, c.distance_to(tgt)])
		cur = leg[leg.size() - 1]
		tips.append([cur, c])
	# Päällekkäiset pisteet pois (umpikujan kärki oli reitissä kahdesti, jolloin kääntöä ei tunnistettu).
	var dd := PackedVector2Array([pts[0]])
	for q in pts:
		if q.distance_to(dd[dd.size() - 1]) > 0.5:
			dd.append(q)
	pts = dd
	# Umpikujapistot (käy ja palaa samaa katua) kutistetaan pois: U-käännökset näyttivät turhalta ympyrän vedolta. Pisto
	# jää, jos sen päässä on kohde, joka ilman sitä jäisi yli 100 m reitistä (Hupari, Kino Sisu, Satamakatu 2 ym.).
	var full := pts
	var res := _collapse(full, {})
	var keep := {}
	for ti in tips.size():
		var c: Vector2 = tips[ti][1]
		if _dist_to_route(c, res[0]) > 100.0:
			keep[Vector2i(roundi(tips[ti][0].x * 10.0), roundi(tips[ti][0].y * 10.0))] = true
	res = _collapse(full, keep)
	pts = res[0]
	var removed: int = res[1]
	# Umpikujat (Linnansilta linnalle, Kalkkisillantie Lussituvalle): kärkeen pisaranmuotoinen U-käännös sille puolelle,
	# jolla on ajettavaa tilaa, ettei mopo käänny paikallaan kaidetta vasten.
	var uturns := 0
	var u := PackedVector2Array([pts[0]])
	for i in range(1, pts.size() - 1):
		var a := (pts[i] - pts[i - 1]).normalized()
		var b := (pts[i + 1] - pts[i]).normalized()
		if a.dot(b) >= -0.85:
			u.append(pts[i])
		else:
			var n := a.orthogonal()
			var room := 0
			for sd in [1.0, -1.0]:
				var ok := 0
				for m in range(1, 6):
					var q: Vector2 = pts[i] + n * sd * m
					if k.drivable(q.x, q.y) and k._no_building(q, 1.0):
						ok += 1
				if sd == 1.0:
					room = ok
				elif ok > room:
					n = -n
			# Käännös 10 m ennen kärkeä (umpikujan päässä mopo osui päätyyn ja jäi jumiin): ensin vastakkaiselle reunalle,
			# sitten kaari ympäri.
			var base: Vector2 = pts[i] - a * minf(10.0, pts[i].distance_to(pts[i - 1]) * 0.8)
			u.append(base - n * 1.5)
			u.append(base + a * 2.0 + n * 1.0)
			u.append(base + n * 3.0)
			u.append(base - a * 2.0 + n * 3.0)
			uturns += 1
	u.append(pts[pts.size() - 1])
	# Esteiden väistö vasta valmiiseen reittiin: U-käännökset lasketaan harvoista pisteistä (V-522, Pitkän Tanelin terassi).
	u = _clear_obstacles(_densify(u))
	# Näkyvyys: jokaisen kohteen lyhin etäisyys lopulliseen reittiin.
	for st: Array in STOPS:
		var c: Vector2 = st[1]
		var best := INF
		for q in range(u.size() - 1):
			best = minf(best, Geometry2D.get_closest_point_to_segment(c, u[q], u[q + 1]).distance_to(c))
		print("GA näkyvyys %-28s %4.0f m" % [st[0], best])
	return {"pts": u, "marks": marks, "removed": removed, "uturns": uturns}


## Reitin piste matkan s päässä kohdasta from (pisteestä i eteenpäin).
func _at_dist(pts: PackedVector2Array, i: int, from: Vector2, s: float) -> Vector2:
	var p := from
	var j := i
	while j < pts.size():
		var d := p.distance_to(pts[j])
		if d >= s:
			return p.lerp(pts[j], s / maxf(d, 0.001))
		s -= d
		p = pts[j]
		j += 1
	return pts[pts.size() - 1]


## Mutka edessä nettokääntönä: neljässä osassa lookin matkalta suurin kahden peräkkäisen osan suunnan ero, ja suunta
## nyt vs. kauempana. Ennen laskettiin kaikkien pikkukulmien summa, jolloin OSM-pisteiden siksak ja rakennuspisteiden
## mutkat näyttivät jyrkiltä mutkilta ja mopo jarrutti suoralla.
func _turn_net(pts: PackedVector2Array, i: int, from: Vector2, look: float) -> float:
	var q0 := from
	var best := 0.0
	var prev := Vector2.ZERO
	var d0 := (_at_dist(pts, i, from, 3.0) - from).normalized()
	for k3 in 4:
		var q1 := _at_dist(pts, i, from, look * (k3 + 1) / 4.0)
		if q1.distance_to(q0) < 1.0:
			continue
		var d := (q1 - q0).normalized()
		if prev != Vector2.ZERO:
			best = maxf(best, absf(prev.angle_to(d)))
		if k3 >= 1 and d0 != Vector2.ZERO:
			best = maxf(best, absf(d0.angle_to((q1 - from).normalized())) * 0.8)
		prev = d
		q0 = q1
	return best


## Mutkan jyrkkyys edessä: kulman muutosten summa matkalla look (m) pisteestä i alkaen.
func _turn_ahead(pts: PackedVector2Array, i: int, from: Vector2, look: float) -> float:
	var s := 0.0
	var tot := 0.0
	var prev := (pts[i] - from).normalized() if pts[i].distance_to(from) > 0.1 else Vector2.ZERO
	var p := from
	var j := i
	while j < pts.size() - 1 and s < look:
		s += p.distance_to(pts[j])
		var d := (pts[j + 1] - pts[j]).normalized()
		if prev != Vector2.ZERO:
			tot += absf(prev.angle_to(d))
		prev = d
		p = pts[j]
		j += 1
	return tot


func _avoid() -> Vector3:
	var space := mp.get_world_3d().direct_space_state
	var o := mp.global_position + Vector3(0, 0.4, 0)  # matalat kaiteet ja terassit (0,7 m:n säde meni yli)
	var fwd := -mp.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var reach := 6.0 + absf(mp.speed) * 0.5
	var res := Vector3(0, 0, INF)
	for s in 3:
		var dir := fwd.rotated(Vector3.UP, [0.3, -0.3, 0.0][s])
		var q := PhysicsRayQueryParameters3D.create(o, o + dir * reach, 1, [mp.get_rid()])
		var hit := space.intersect_ray(q)
		if hit.is_empty() or absf((hit.normal as Vector3).y) > 0.6:
			continue
		var dd: float = o.distance_to(hit.position)
		if s == 0:
			res.x = 1.0 - dd / reach
		elif s == 1:
			res.y = 1.0 - dd / reach
		else:
			res.z = dd
	return res


var _stuck_at := {}


## Sama reittipiste jumissa toista kertaa: siirto eteenpäin (peruutus ei auttanut).
func stuck_n_here(i: int) -> bool:
	_stuck_at[i] = int(_stuck_at.get(i, 0)) + 1
	return _stuck_at[i] > 2


## Suora p -> q ajoalueella (1 m välein).
func _clear_line(p: Vector2, q: Vector2) -> bool:
	var n := int(p.distance_to(q))
	for s in range(1, n + 1):
		var r := p.lerp(q, float(s) / maxf(n, 1))
		if not k.drivable(r.x, r.y) or not k._no_building(r, 1.2):
			return false
	return true


## Videon ajo ilman pelin ajorajoituksia: mopo.gd kysyy maailmalta (vaala) pinnan ja korkeuden ja drivable-metodilla
## pitää mopon ajoalueella (reunaa vasten nopeus käännetään reunan suuntaiseksi tai pysäytetään). Kuivan ajon jumeista
## osa oli reunassa (Kino Sisu, seminaari, Kaukametsä, Lussitupa): sijainen ilman drivable-metodia ohittaa reunasäännön
## ja antaa aina katupinnan. Peliin ei kosketa.
func _video_drive() -> void:
	var gs := GDScript.new()
	gs.source_code = "extends Node3D\nvar k: Node3D\nvar road := 0\nfunc drive_code(_p: Vector3) -> int:\n\treturn road\nfunc h(x: float, z: float) -> float:\n\treturn k.h(x, z)\n"
	gs.reload()
	var proxy: Node3D = gs.new()
	proxy.k = k
	proxy.road = int(k._vc.ROAD)
	add_child(proxy)
	mp.vaala = proxy


## Vaakasuora osuma kiinteään esineeseen (kaide, terassi, penkki): esine pois mopon törmäyksistä, ettei mopo jää siihen
## kiinni (kuivassa ajossa Raatihuoneentorilla, Pitkän Tanelin terassilla ja leipomon kulmassa). Ei siltojen kansille
## eikä lattioille (normaali ylöspäin) eikä sillalla ollessa.
func _ghost_hits() -> void:
	return  # ei ohituksia: mopo ajoi terassin kaiteen ja tuolien läpi (näkyi videossa); jumissa peruutus
	for cc in mp.get_slide_collision_count():
		var col := mp.get_slide_collision(cc)
		var ob := col.get_collider() as CollisionObject3D
		if ob == null or absf(col.get_normal().y) > 0.5 or (ob.collision_layer & 16) != 0:
			continue
		if k.on_bridge(mp.position):
			continue
		var cl := k.to_local(col.get_position())
		if not k._no_building(Vector2(cl.x, cl.z), 0.6):
			continue  # talo: ei koskaan läpi (videossa kurvattiin talon läpi)
		mp.add_collision_exception_with(ob)
		ghosted += 1


var ghosted := 0


## Ajovalo: keila tielle ja hehkuva lasi (mopo.gd:ssä ajovalo on pelkkä levy).
func _headlight() -> void:
	var vis: Node3D = mp._visual
	var sl := SpotLight3D.new()
	sl.position = Vector3(0, 0.95, -0.7)
	sl.rotation = Vector3(deg_to_rad(-9.0), 0, 0)  # -Z eteen, hieman alas
	sl.light_color = Color(1.0, 0.93, 0.75)
	sl.light_energy = 7.0
	sl.spot_range = 38.0
	sl.spot_angle = 24.0
	sl.spot_attenuation = 0.8
	sl.shadow_enabled = false
	vis.add_child(sl)
	var lens := MeshInstance3D.new()
	lens.mesh = B.cyl(0.078, 0.078, 0.025, 16)
	lens.position = Vector3(0, 0.95, -0.668)
	lens.rotation = Vector3(deg_to_rad(90.0), 0, 0)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.97, 0.85)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.95, 0.8)
	m.emission_energy_multiplier = 6.0
	lens.material_override = m
	vis.add_child(lens)
	var tail := OmniLight3D.new()  # takavalo
	tail.position = Vector3(0, 0.72, 0.9)
	tail.light_color = Color(1.0, 0.1, 0.05)
	tail.light_energy = 1.2
	tail.omni_range = 2.5
	vis.add_child(tail)


func _place_mopo(p: Vector2, dir: Vector2) -> void:
	mp.position = Vector3(p.x, k.h(p.x, p.y) + 0.35, p.y)
	mp.rotation.y = atan2(-dir.x, -dir.y)
	mp.velocity = Vector3.ZERO
	mp.speed = 0.0


var _cam_yaw := 0.0
var _cam_roll := 0.0
var _shake_t := 0.0


## Kypäräkamera: kuskin pään kohdalla hieman edessä, suunta mopon mukaan pehmennettynä, kallistus mopon kallistuksesta,
## vauhdin mukainen tärinä.
func _helmet(dt: float) -> void:
	var rider: Node3D = mp._rider
	var head: Vector3 = rider.to_global(rider.bone_position("Head"))
	var yaw: float = mp.global_rotation.y
	_cam_yaw = lerp_angle(_cam_yaw, yaw, 1.0 - exp(-9.0 * dt))
	var lean: float = mp._visual.rotation.z
	_cam_roll = lerpf(_cam_roll, lean * 0.9, 1.0 - exp(-7.0 * dt))
	_shake_t += dt * (8.0 + absf(mp.speed))
	var sp := clampf(absf(mp.speed) / VTOP, 0.0, 1.0)
	var shake := Vector3(sin(_shake_t * 1.7) * 0.006, sin(_shake_t * 2.3) * 0.01, 0.0) * (0.3 + sp)
	var basis := Basis(Vector3.UP, _cam_yaw) * Basis(Vector3.RIGHT, deg_to_rad(-3.0) + shake.y * 0.5) * Basis(Vector3.BACK, _cam_roll + shake.x)
	var fwd := basis * Vector3(0, 0, -1)
	var want := head + Vector3(fwd.x, 0, fwd.z).normalized() * 0.32 + Vector3(0, 0.14, 0) + shake
	# Ei seinän sisään: säde pään takaa kameran paikkaan (hipaisussa kamera meni talon sisään).
	var back := head - Vector3(fwd.x, 0, fwd.z).normalized() * 0.3 + Vector3(0, 0.14, 0)
	var q := PhysicsRayQueryParameters3D.create(back, want + (want - back).normalized() * 0.25, 1, [mp.get_rid()])
	var hit := mp.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		want = (hit.position as Vector3) - (want - back).normalized() * 0.25
	cam.global_transform = Transform3D(basis, want)
	cam.fov = lerpf(74.0, 84.0, sp)  # vauhdin tuntu


func run() -> void:
	main.clock_min = 19.0 * 60.0 + 40.0  # kesäilta, matala valo
	main._ensure_kajaani()
	k = main.kajaani
	k.ensure_built()
	main._enter_kajaani()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot_path = a.substr(7)
	main._msg.modulate.a = 0.0
	main._hud.visible = false
	main.trailer_safe = true
	for c in main.get_children():
		if c is CanvasLayer:
			c.visible = false
	for car: Node in k.cars:
		for cn: Dictionary in car.hit.get_connections():
			car.hit.disconnect(cn.callable)
	for cn: Dictionary in k.mopo.crashed.get_connections():
		k.mopo.crashed.disconnect(cn.callable)
	mp = k.mopo
	await _frames(40)
	if "--ga=lod" in OS.get_cmdline_user_args():
		await _lod_test()
		print("TESTI valmis")
		get_tree().quit()
		return
	if "--ga=tausta" in OS.get_cmdline_user_args():
		await _title_backdrops()
		return
	var short := "--ga=lyhyt" in OS.get_cmdline_user_args()
	var plan := _plan_short() if short else _plan()
	var pts: PackedVector2Array = plan.pts
	pts = _osa(pts)
	print("GA reitti %d pistettä, %.0f m, piikkejä poistettu %d, U-käännöksiä %d" % [pts.size(), _route_len(pts), plan.removed, plan.uturns])
	for m: Array in plan.marks:
		print("GA kohde %s indeksissä %d" % [m[1], m[0]])
	if "--ga=reitti" in OS.get_cmdline_user_args():
		for ii in (range(130, 152) + range(228, 246)):
			var q := pts[ii]
			print("GA piste %d %s ajettava %s silta %s katu %s" % [ii, q.round(), k.drivable(q.x, q.y), k.on_bridge(Vector3(q.x, 0, q.y)), k.nearest_street(q, false).slice(1)])
		return
	get_tree().process_frame.connect(func() -> void: frame_n += 1)
	var lay := CanvasLayer.new()
	lay.layer = 120
	add_child(lay)
	var black := ColorRect.new()
	black.color = Color(0.02, 0.02, 0.03)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	lay.add_child(black)
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 3000.0
	add_child(cam)
	cam.current = true
	k._mopo_on()
	mp.boost = 1.35
	_headlight()
	_video_drive()
	mp._rider.visible = false  # kuskin nyrkit näkyivät kuvan alareunassa harmaina palloina; pää on kameran takana
	cam.current = true
	_cam_yaw = mp.global_rotation.y
	var fade := create_tween()
	fade.tween_property(black, "modulate:a", 0.0, 1.0)
	# Ajo.
	var i := 1
	var still := 0.0
	var t := 0.0
	var next_shot := 0.0
	var dt := 1.0 / 30.0
	var stuck_n := 0
	var reverse_t := 0.0
	var slow_t := 0.0
	var slow_n := 0
	var dry := "--ga=kuiva" in OS.get_cmdline_user_args()
	var why_t := {}
	var spin_hist: Array = []
	var last_spin := -100.0
	var spin_n := 0
	var inside_n := 0
	while i < pts.size():
		var p := Vector2(mp.position.x, mp.position.z)
		# Eteneminen reitillä: mopo projisoidaan lähimpään janaan seuraavien 20 pisteen sisällä, ja seurattava piste on
		# sen janan loppu. Ennen ohi mennyt piste (leveä mutka) jäi seurattavaksi, ja mopo kääntyi hakemaan sitä ja
		# pyöri ympyrää. Ohitettuun ei palata.
		# Ikkuna 35 m reittiä eteenpäin ja vain mopon kulkusuuntaiset janat: muuten projektio hyppäsi rinnalla kulkevalle
		# myöhemmälle osuudelle (umpikujan paluu samaa katua), ja mopo kääntyi ympäri.
		var bestd := INF
		var bestj := i
		var vel := Vector2(mp.velocity.x, mp.velocity.z)
		var span := 0.0
		for jj in range(maxi(i - 1, 0), pts.size() - 1):
			var sd := pts[jj + 1] - pts[jj]
			if jj >= i:
				span += sd.length()
				if span > 35.0:
					break
			if vel.length() > 3.0 and sd.dot(vel) < 0.0:
				continue
			var cq := Geometry2D.get_closest_point_to_segment(p, pts[jj], pts[jj + 1])
			var dq := cq.distance_to(p)
			if dq < bestd - 0.01:
				bestd = dq
				bestj = jj + 1
		i = maxi(i, bestj)
		while i < pts.size() - 1 and p.distance_to(pts[i]) < 3.0:
			i += 1
		if i >= pts.size() - 1 and p.distance_to(pts[pts.size() - 1]) < 4.0:
			break
		# Pure pursuit: kohde reitillä n. 6 + 0,45 * v m edessä.
		var look := 6.0 + absf(mp.speed) * 0.45
		var tgt := pts[i]
		var acc := p.distance_to(pts[i])
		var j := i
		while acc < look and j < pts.size() - 1:
			acc += pts[j].distance_to(pts[j + 1])
			j += 1
			tgt = pts[j]
		# Ei oikaista ajoalueen ulkopuolelta (ennen mopo ajoi mutkissa ja risteyksissä nurmelle tai parkkiin, jossa
		# mopo.gd _keep_on_road rajaa nopeuden 2,5 m/s:iin, ja jäi jumiin): kohde lähemmäs, kunnes suora on ajettavaa.
		while j > i and not _clear_line(p, tgt):
			j -= 1
			tgt = pts[j]
		var d := (tgt - p).normalized()
		var err := wrapf(atan2(-d.x, -d.y) - mp.rotation.y, -PI, PI)
		var turn := _turn_net(pts, i, p, 14.0 + absf(mp.speed) * 1.6)
		var vmax := clampf(VTOP - turn * 18.0, VTURN, VTOP)
		var why := "mutka" if turn > 0.25 else ""
		if turn > 2.4:
			vmax = 3.5  # U-käännös
		if absf(err) > 0.7:
			vmax = minf(vmax, VTURN)
			why = "suunta"
		var av := _avoid()
		if av.z < 5.0:
			vmax = minf(vmax, 4.0)
			why = "este"
		# Ajoalueen reuna edessä: vain jos reittikin menee sinne (ennen 2 m ruudukon reuna risteyksissä jarrutti turhaan).
		var ra := _at_dist(pts, i, p, 4.0 + absf(mp.speed) * 0.5)
		var rb := _at_dist(pts, i, p, 7.0 + absf(mp.speed) * 0.5)
		if not k.drivable(ra.x, ra.y) and not k.drivable(rb.x, rb.y) and not k.on_bridge(Vector3(ra.x, 0, ra.y)):
			vmax = minf(vmax, 9.0)
			why = "reuna"
		if vmax < 14.0 and dry:
			why_t[why] = float(why_t.get(why, 0.0)) + dt
		var thr := 1.0 if mp.speed < vmax else (-1.0 if mp.speed > vmax + 1.0 else 0.0)
		mp.autopilot = Vector2(thr, clampf(err * 3.0 + (av.y - av.x) * 0.8, -1.0, 1.0))
		if reverse_t > 0.0:
			reverse_t -= dt
			mp.autopilot = Vector2(-1.0, -signf(err))  # peruutus irti esteestä, keula kohti reittiä
		_ghost_hits()
		_helmet(dt)
		if t >= next_shot and not dry:
			next_shot += 6.0 if "--ga=testi" in OS.get_cmdline_user_args() else 15.0
			_shot("ajo")  # ei odoteta: ohjaus pysähtyisi kuvan ajaksi ja mopo ajaisi harhaan
		await get_tree().process_frame
		dt = get_process_delta_time()
		t += dt
		var pp := Vector2(mp.position.x, mp.position.z)
		# Pyöriminen: suunnan kokonaismuutos viimeisen 8 s aikana yli 300°.
		spin_hist.append([t, mp.rotation.y])
		while spin_hist.size() > 0 and t - float(spin_hist[0][0]) > 8.0:
			spin_hist.pop_front()
		var spin := 0.0
		for sh in range(1, spin_hist.size()):
			spin += absf(wrapf(float(spin_hist[sh][1]) - float(spin_hist[sh - 1][1]), -PI, PI))
		if spin > deg_to_rad(300.0) and t - last_spin > 8.0:
			last_spin = t
			spin_n += 1
			print("GA pyörii %s, aika %.0f s, piste %d" % [mp.position.round(), t, i])
		if not k._no_building(pp, 0.0) and not k.on_bridge(mp.position):
			inside_n += 1
			if inside_n % 30 == 1:
				print("GA talon sisällä %s (%.0f m alusta), aika %.0f s" % [mp.position.round(), _route_len(pts.slice(0, i + 1)), t])
		if absf(mp.speed) < 3.0:
			slow_t += dt
		elif slow_t > 0.0:
			if slow_t > 0.7:
				print("GA hidas %.1f s kohdassa %s, aika %.0f s" % [slow_t, mp.position.round(), t])
				slow_n += 1
			slow_t = 0.0
		still = still + dt if absf(mp.speed) < 0.8 and reverse_t <= 0.0 else 0.0
		if still > 0.6:
			stuck_n += 1
			print("GA jumi %s, piste %d/%d (%.0f m alusta), aika %.0f s, ajettava %s" % [mp.position.round(), i, pts.size(),
				_route_len(pts.slice(0, i + 1)), t, k.drivable(p.x, p.y)])
			for cc in mp.get_slide_collision_count():
				var col := mp.get_slide_collision(cc)
				var ob := col.get_collider() as Node
				print("GA   osuma %s / %s kerros %d normaali %s" % [ob.name if ob else "?", ob.get_parent().name if ob and ob.get_parent() else "", (ob as CollisionObject3D).collision_layer if ob is CollisionObject3D else -1, col.get_normal().snapped(Vector3.ONE * 0.01)])
			print("GA   nopeus %.2f, kaasu %s, kohde %s, kulma %.2f, reuna %.2f, lattialla %s" % [mp.speed, mp.autopilot, tgt.round(), err, mp._curb, mp.is_on_floor()])
			# Toistuvassa jumissa (peruutus ei auttanut) vinot osumat (kanavan reunus, rinteen muuri) pois, paitsi maasto,
			# sillat ja talot; ensimmäisellä kerralla vain peruutus (terassin läpi ajo näkyi videossa).
			for cc in (mp.get_slide_collision_count() if int(_stuck_at.get(i, 0)) >= 1 else 0):
				var col2 := mp.get_slide_collision(cc)
				var ob2 := col2.get_collider() as CollisionObject3D
				var cl2 := k.to_local(col2.get_position())
				if ob2 != null and (ob2.collision_layer & 16) == 0 and not k.on_bridge(mp.position) and k._no_building(Vector2(cl2.x, cl2.z), 0.6):
					mp.add_collision_exception_with(ob2)
					ghosted += 1
			if stuck_n_here(i):
				var nx := pts[mini(i + 1, pts.size() - 1)]
				_place_mopo(pts[i], (nx - pts[i]).normalized() if nx != pts[i] else d)
				i += 1
			else:
				reverse_t = 0.8
			still = 0.0
		if "--ga=testi" in OS.get_cmdline_user_args() and t > float(OS.get_environment("GA_TESTI") if OS.get_environment("GA_TESTI") != "" else "90"):
			break
		if t > 1500.0:
			print("TESTI VIKA ajo kesti yli 25 min")
			break
	# Loppu: hidastus ja häivytys.
	for n in 45:
		mp.autopilot = Vector2(-1.0, 0.0)
		_helmet(dt)
		await get_tree().process_frame
	black.modulate.a = 0.0
	var f2 := create_tween()
	f2.tween_property(black, "modulate:a", 1.0, 1.2)
	for n in 45:
		_helmet(dt)
		await get_tree().process_frame
	print("GA valmis: %.0f s, jumeja %d, hidastumisia %d, ohitettuja esineitä %d, talon sisällä %d ruutua, %d kuvaa" % [t, stuck_n, slow_n, ghosted, inside_n, shot_n])
	print("GA alle 50 km/h syy (s): %s, pyörimisiä %d" % [why_t, spin_n])
	if spin_n > 0:
		print("TESTI VIKA mopo pyöri %d kertaa" % spin_n)
	if inside_n > 0:
		print("TESTI VIKA mopo talon sisällä %d ruutua" % inside_n)
	if stuck_n > 0:
		print("TESTI VIKA %d jumia" % stuck_n)


## Nimiruudun taustat (--ga=tausta): ilmakuvat ilta-auringossa ilman tekstejä (tools/video/vhs.py --nimi).
func _title_backdrops() -> void:
	main.clock_min = 21.0 * 60.0 + 20.0
	await _frames(20)
	cam = Camera3D.new()
	cam.fov = 55.0
	cam.far = 4000.0
	add_child(cam)
	cam.current = true
	main._env.fog_enabled = false
	var lin: Vector3 = k.spots.linna[0]
	var shots := [
		["linna", Vector3(lin.x - 120.0, 0, lin.z - 150.0), 70.0, Vector3(lin.x + 60.0, 0, lin.z + 260.0), 0.0],
		["keskusta", Vector3(-150.0, 0, -1000.0), 110.0, Vector3(-330.0, 0, -620.0), 0.0],
		["silta", Vector3(lin.x + 90.0, 0, lin.z - 60.0), 18.0, Vector3(lin.x - 10.0, 0, lin.z + 20.0), 4.0],
	]
	for sh: Array in shots:
		var p: Vector3 = sh[1]
		var t: Vector3 = sh[3]
		cam.global_position = k.to_global(Vector3(p.x, k.h(p.x, p.z) + float(sh[2]), p.z))
		cam.look_at(k.to_global(Vector3(t.x, k.h(t.x, t.z) + float(sh[4]), t.z)), Vector3.UP)
		await _frames(6)
		if shot_path != "":
			await load("res://tools/testit/ruutu.gd").kuva(self, shot_path.replace(".png", "_tausta_%s.png" % sh[0]))


## Puiden tasot (--ga=lod): kuvat samasta paikasta tavallisena ja tasot värjättyinä (lähi vihreä, keski punainen,
## kauko sininen), ylhäältä ja maan tasalta. Tasojen väliin jäävä aukko näkyy puuttomana renkaana.
func _lod_test() -> void:
	main._hud.visible = false
	for c in main.get_children():
		if c is CanvasLayer:
			c.visible = false
	var lf: Node = k.get_node_or_null("KajaaninPuut")
	print("GA lod: lähi %.0f, keski %.0f, kauko %.0f, laatu %d" % [lf.near_end, lf.mid_end, lf._far_end, Settings.get_v("quality")])
	cam = Camera3D.new()
	cam.fov = 70.0
	cam.far = 4000.0
	add_child(cam)
	cam.current = true
	main._env.fog_enabled = false
	var spots := [["ylha", Vector3(-300.0, 0, -1180.0), 60.0, Vector3(-300.0, 0, -900.0), 0.0],
		["maa", Vector3(-221.0, 0, -1190.0), 1.7, Vector3(-150.0, 0, -1500.0), 4.0]]
	# Aukkolaskenta: puu, jonka tason (puun etäisyys) lohko on Godotin näkyvyysalueen ulkopuolella (etäisyys kamerasta
	# lohkon AABB:n keskipisteeseen), ei piirry lainkaan.
	for sh: Array in spots:
		var p0: Vector3 = sh[1]
		cam.global_position = k.to_global(Vector3(p0.x, k.h(p0.x, p0.z) + float(sh[2]), p0.z))
		for f in 60:
			await get_tree().process_frame
		var cl: Vector3 = lf.to_local(cam.global_position)
		var gaps := {"lähi": 0, "keski": 0}
		var tot := {"lähi": 0, "keski": 0}
		for kk: Vector2i in lf._built:
			var nodes: Array = lf._built[kk]
			var ni := 0
			for sp in lf.SPECIES:
				var r: Vector2i = lf._range(lf.near_tab, kk.y * lf.nnx + kk.x, sp)
				if r.y == 0:
					continue
				for lvl in 2:
					var mmi: GeometryInstance3D = nodes[ni + lvl]
					var cen: Vector3 = mmi.global_transform * mmi.custom_aabb.get_center()
					var dc := cam.global_position.distance_to(cen)
					var shown := dc >= mmi.visibility_range_begin and (mmi.visibility_range_end == 0.0 or dc < mmi.visibility_range_end)
					for ti in range(r.x, r.x + r.y):
						var tx: float = lf.data_a[ti * 4]
						var tz: float = lf.data_a[ti * 4 + 2]
						if lf.data_a[ti * 4 + 1] < -500.0:
							continue
						var d := Vector2(tx - cl.x, tz - cl.z).length()
						var need: bool = (d < lf.near_end) if lvl == 0 else (d >= lf.near_end and d < (lf.BUSH_END if sp == lf.BUSH else lf.mid_end))  # pensaat tarkoituksella vain 140 m:iin
						if need:
							var key: String = ["lähi", "keski"][lvl]
							tot[key] += 1
							if not shown:
								gaps[key] += 1
								if gaps[key] <= 4:
									print("GA lod   %s puu d %.0f, lohkoon %.0f, alue %.0f-%.0f, laatikko y %.0f-%.0f, kamera y %.0f" % [key, d, dc, mmi.visibility_range_begin, mmi.visibility_range_end, mmi.custom_aabb.position.y, mmi.custom_aabb.end.y, cl.y])
				ni += 2
		print("GA lod aukko %s: piirtämättä lähitasolta %d / %d, keskitasolta %d / %d" % [sh[0], gaps["lähi"], tot["lähi"], gaps["keski"], tot["keski"]])
		if gaps["lähi"] + gaps["keski"] > 0:
			print("TESTI VIKA puita piirtämättä (LOD-aukko) %s: %d" % [sh[0], gaps["lähi"] + gaps["keski"]])
	for pass_i in 2:
		if pass_i == 1:
			var cols := {"near": Color(0.1, 1.0, 0.1), "mid": Color(1.0, 0.1, 0.1), "far": Color(0.1, 0.3, 1.0)}
			for lvl: String in cols:
				for m: Mesh in lf._meshes[lvl]:
					for si in m.get_surface_count():
						var mat := m.surface_get_material(si) as ShaderMaterial
						if mat != null:
							mat.set_shader_parameter("color", cols[lvl])
							mat.set_shader_parameter("savytys", Vector3(cols[lvl].r, cols[lvl].g, cols[lvl].b) * 3.0)  # kaukopuun kortti
		for sh: Array in spots:
			var p: Vector3 = sh[1]
			var t: Vector3 = sh[3]
			cam.global_position = k.to_global(Vector3(p.x, k.h(p.x, p.z) + float(sh[2]), p.z))
			cam.look_at(k.to_global(Vector3(t.x, k.h(t.x, t.z) + float(sh[4]), t.z)), Vector3.UP)
			for f in 40:  # lohkojen rakennus kameran ympärille (8 lohkoa ruudussa)
				await get_tree().process_frame
			if shot_path != "":
				await load("res://tools/testit/ruutu.gd").kuva(self, shot_path.replace(".png", "_lod_%s_%s.png" % [sh[0], ["tavallinen", "varit"][pass_i]]))
