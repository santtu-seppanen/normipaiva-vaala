extends Node
## Näkeekö seurantakamera pelaajan (V-741): jokaisessa E-paikassa kahdeksasta suunnasta kamera sijoitetaan kuten pelissä (CamCtl.paikka)
## ja katsotaan näkyvistä verkoista (ei törmäyspinnoista), onko pään ja rinnan edessä katto, katos tai seinä. Törmäyksetön katos jää
## muuten huomaamatta: kamera nousee sen päälle. Ajo: aja.sh scene kamera_nakyma [--alue=mokki|vaala|kajaani]. Rivit KN; TESTI VIKA,
## kun jokin muu kuin puu tai pensas peittää pelaajan vähintään SUUNTIA_VIKA suunnasta.

const SUUNTIA := 8
const SUUNTIA_VIKA := 2
const KAPEA := 0.9  # m: tätä kapeammat (tolpat, tikkaat) eivät peitä pelaajaa kuin hetken
const SISALLA := ["HUUSSI_LOCAL"]  # E-paikka rakennuksen sisällä: kameraa ei katsota
const Mokki := preload("res://scripts/mokki.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")

var main
var shot_dir := ""
var vikoja := 0
var _verkot: Array = []  # [solmu, AABB maailmassa, Mesh, Transform3D]
var _kolmiot := {}
var _osuma := Vector3.ZERO  # viimeksi löytynyt este maailmassa


func _alue() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--alue="):
			return a.substr(7)
	return ""


## Näkyvät verkot juuren alta. MultiMeshin yksilöt (ovien lipat, pylväät) mukaan, isot joukot (ruoho, puut) pois.
func _keraa(juuri: Node) -> void:
	_verkot.clear()
	for n in juuri.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree() or g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			continue
		if _kyltti(g):
			continue
		if g is MeshInstance3D and g.mesh != null:
			var ab: AABB = g.global_transform * g.mesh.get_aabb()
			if maxf(ab.size.x, ab.size.z) > KAPEA:
				_verkot.append([g, ab, g.mesh, g.global_transform])
		elif g is MultiMeshInstance3D and g.multimesh != null and g.multimesh.mesh != null and g.multimesh.instance_count <= 600:
			var mm: MultiMesh = g.multimesh
			var ab := mm.mesh.get_aabb()
			for i in mm.instance_count:
				var t: Transform3D = g.global_transform * mm.get_instance_transform(i)
				_verkot.append([g, t * ab, mm.mesh, t])


## Ensimmäinen verkko janalla a–b (kamera–pelaaja) tai null.
func _este(ehd: Array, a: Vector3, b: Vector3) -> Node:
	for e: Array in ehd:
		if not (e[1] as AABB).grow(0.02).intersects_segment(a, b):
			continue
		var m: Mesh = e[2]
		if not _kolmiot.has(m):
			_kolmiot[m] = m.generate_triangle_mesh()
		var tm: TriangleMesh = _kolmiot[m]
		if tm == null:
			continue
		var inv: Transform3D = (e[3] as Transform3D).affine_inverse()
		var osuma := tm.intersect_segment(inv * a, inv * b)
		if not osuma.is_empty():
			_osuma = (e[3] as Transform3D) * (osuma.position as Vector3)
			return e[0]
	return null


func _nimi(n: Node, a: Vector3, b: Vector3) -> String:
	var p := str(main.get_path_to(n))
	var osat := p.split("/")
	var g := n as GeometryInstance3D
	var ab: AABB = g.global_transform * g.get_aabb()
	return "%s osuma %s koko %s keski %s" % ["/".join(osat.slice(maxi(0, osat.size() - 3))), (_osuma - b).snappedf(0.1), ab.size.snappedf(0.1), (ab.get_center() - b).snappedf(0.1)]


## Kyltti (kyltit.gd: metatiedot width ja height) saa jäädä kameran ja pelaajan väliin: kapea eikä sen alla olla.
func _kyltti(n: Node) -> bool:
	while n != null and n != main:
		if n.has_meta("height") and n.has_meta("width"):
			return true
		n = n.get_parent()
	return false


## Kohta kaikista suunnista. Palauttaa peitettyjen suuntien määrän.
func _kohta(nimi: String, p: Vector3, hahmo: CollisionObject3D) -> void:
	var space := main.get_world_3d().direct_space_state as PhysicsDirectSpaceState3D
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.6, p + Vector3.DOWN * 4.0, hahmo.collision_mask)
	q.exclude = [hahmo.get_rid()]
	var r := space.intersect_ray(q)
	if not r.is_empty():
		p = r.position
	if _verkot.size() < 200:
		vikoja += 1
		print("TESTI VIKA kartta ei ole näkyvissä (verkkoja %d): %s jää tarkistamatta" % [_verkot.size(), nimi])
		return
	var alue := AABB(p - Vector3(6, 1, 6), Vector3(12, 7, 12))
	var ehd := _verkot.filter(func(e: Array) -> bool: return alue.intersects(e[1]) and is_instance_valid(e[0]) and not hahmo.is_ancestor_of(e[0]))
	var peitossa := {}
	var n := 0
	for i in SUUNTIA:
		var kohde := p + Vector3.UP * 1.3
		var orbit := Basis(Vector3.UP, TAU * i / SUUNTIA) * Basis(Vector3.RIGHT, -0.12)
		var kam: Vector3 = CamCtl.paikka(main.get_world_3d(), kohde, kohde + orbit * Vector3(0, 2.6 * 0.35, 4.2), [hahmo.get_rid()])
		var paa := _este(ehd, kam, p + Vector3.UP * 1.6)
		var rinta := _este(ehd, kam, p + Vector3.UP * 1.15)
		if paa != null and rinta != null:
			n += 1
			_este(ehd, kam, p + Vector3.UP * 1.6)
			var t := _nimi(paa, kam, p)
			peitossa[t] = int(peitossa.get(t, 0)) + 1
	var rivi := "%s (%.1f, %.1f, %.1f): peitossa %d/%d %s" % [nimi, p.x, p.y, p.z, n, SUUNTIA, peitossa if n > 0 else ""]
	if n >= SUUNTIA_VIKA:
		vikoja += 1
		print("TESTI VIKA kamera ei näe pelaajaa: " + rivi)
	else:
		print("KN OK " + rivi)


## Pelikameran kuva neljästä suunnasta (--kuvat): kävelijä paikalle ja kamera asettuu itse.
func _kuvat(nimi: String, hahmo: CharacterBody3D, p: Vector3) -> void:
	if not OS.get_cmdline_user_args().has("--kuvat") or shot_dir == "":
		return
	for i in 4:
		hahmo.global_position = p + Vector3.UP * 0.2
		hahmo.velocity = Vector3.ZERO
		hahmo.global_rotation.y = TAU * i / 4
		CamCtl.yaw = 0.0
		for k in 40:
			await get_tree().physics_frame
		await Ruutu.kuva(self, shot_dir.path_join("kamera_%s_%d.png" % [nimi, i]))


func run() -> void:
	var alue := _alue()
	main.clock_min = 12.0 * 60.0
	main.mokki.ensure_built()
	if alue in ["", "mokki"]:
		var m: Node3D = main.mokki
		for i in 30:
			await get_tree().physics_frame
		_keraa(m)
		print("KN mökki, verkkoja %d" % _verkot.size())
		var vakiot: Dictionary = (Mokki as GDScript).get_script_constant_map()
		for v: String in vakiot:
			if v.ends_with("_LOCAL") and vakiot[v] is Vector3 and not v in SISALLA:
				var l: Vector3 = vakiot[v]
				if not Mokki.in_water(l.x, l.z):
					_kohta(v, m.gpos(Vector3(l.x, 0.3, l.z)), main.walker_out)
		for x: Array in [["savustin rannalta", Vector3(-12.4, 0.4, 20.6)], ["savusaunan terassi", Vector3(5.0, 0.6, 22.0)], ["kuistin edusta", Vector3(1.5, 0.4, 5.0)]]:
			_kohta(x[0], m.gpos(x[1]), main.walker_out)
			await _kuvat(String(x[0]).replace(" ", "_"), main.walker_out, m.gpos(x[1]))
	if alue in ["", "vaala"]:
		main._start_mopo()
		var vl: Node3D = main.mopo_trip.vaala  # kysely rakentaa kartan
		for i in 60:
			await get_tree().physics_frame
		# Mopo K-Marketin eteen: sync_world pitää kartan Vaalassa (muualla se palauttaisi Neittävän ja piilottaisi Vaalan).
		main.mopo_trip.set_world("vaala")
		main.mopo_trip.resume()
		main.mopo_trip.mopo.position = (vl.doors[0].pos as Vector3) + (vl.doors[0].get("out", Vector3.ZERO) as Vector3) * 4.0 + Vector3(0, 0.8, 0)
		main.mopo_trip.mopo.velocity = Vector3.ZERO
		for i in 30:
			await get_tree().physics_frame
		main._mopo_dismount()
		for i in 60:
			await get_tree().physics_frame
		_keraa(vl)
		print("KN Vaala, verkkoja %d" % _verkot.size())
		for d: Dictionary in vl.doors:
			var ulos: Vector3 = d.get("out", Vector3.ZERO)
			_kohta(d.id, main.mopo_trip.to_global((d.pos as Vector3) + ulos * 1.0 + Vector3(0, 0.3, 0)), main.walker_out)
			if d.id in ["kmarket", "bussi", "apteekki"]:
				await _kuvat(d.id, main.walker_out, main.mopo_trip.to_global((d.pos as Vector3) + ulos * 1.0))
	if alue in ["", "kajaani"]:
		main._ensure_kajaani()
		main.kajaani.ensure_built()
		main._enter_kajaani()
		for i in 60:
			await get_tree().physics_frame
		var k: Node3D = main.kajaani
		_keraa(k)
		print("KN Kajaani, verkkoja %d" % _verkot.size())
		for id: String in k.spots:
			_kohta(id, k.to_global((k.spots[id][0] as Vector3) + Vector3(0, 0.3, 0)), k.walker)
		for id: String in ["taneli", "kajaus", "kirjasto", "linja_laituri1"]:
			await _kuvat(id, k.walker, k.to_global(k.spots[id][0]))
	print("KN valmis, vikoja %d" % vikoja)
