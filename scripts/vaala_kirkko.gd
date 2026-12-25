extends RefCounted
## Vaalan kirkko Torintien päässä (tie.json keskusta.kirkko; tools/vaala_kirkkotie.py):
## valkoinen puukirkko, jyrkkä tumma harjakatto, korkeat kaarikattoiset ikkunat, kuparinvihreä tornin huippu kultaristeineen ja
## nimikyltti tien puolella. Lisäksi alttarin pääty (kuori), tornin kello, kivetty reitti tielle ja pieni hautausmaa laivan vieressä.
## Paikallinen kehys: +Z = julkisivu (torni ja pääovi, tielle päin), -Z = alttarin pääty, X = laivan leveys (juuri-solmun +X on
## data-akselin ax vastakohta). Rakennuksessa ei ole sisätilaa.

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")

const WALL := Color(0.94, 0.93, 0.88)
const ROOF := Color(0.2, 0.21, 0.24)
const COPPER := Color(0.33, 0.56, 0.5)
const GOLD := Color(0.85, 0.7, 0.25)
const GLASS := Color(0.14, 0.2, 0.3)
const STONE := Color(0.5, 0.5, 0.5)

const WALL_H := 6.4     # laivan seinän korkeus
const TOWER_H := 11.5
const TOWER_W := 5.6    # torni X-suunnassa
const TOWER_D := 5.2    # torni Z-suunnassa


## Rakentaa kirkon ja palauttaa pääoven edustan (maan tasossa).
static func build(v: Node3D, kd: Dictionary) -> Vector3:
	if kd.has("pts"):
		return build_yksi(v, kd)
	var f := Vector2(kd.face[0], kd.face[1]).normalized()
	var c := Vector2(kd.c[0], kd.c[1])
	var l: float = kd.len
	var w: float = kd.depth
	var yaw := atan2(f.x, f.y)
	var tz := l / 2.0 + 2.0                  # tornin keskipiste (Z)
	var front := tz + TOWER_D / 2.0          # tornin etuseinä (Z)
	var ax := Vector2(-f.y, f.x)
	var base := INF
	for z in [-l / 2.0 - 4.0, front]:
		for x in [-w / 2.0, w / 2.0]:
			var q: Vector2 = c + f * z + ax * x
			base = minf(base, v.h(q.x, q.y))
	base -= 0.05
	var root := Node3D.new()
	root.position = Vector3(c.x, base, c.y)
	root.rotation.y = yaw
	v.add_child(root)
	var body := StaticBody3D.new()
	root.add_child(body)

	# Laiva: kivijalka, valkoiset lautaseinät kulmalaudoin, räystäs ja jyrkkä tumma katto.
	B.mesh(root, B.boxm(Vector3(w + 0.4, 0.7, l + 0.4)), Vector3(0, 0.35, 0), STONE)
	B.mesh(root, B.boxm(Vector3(w, WALL_H - 0.7, l)), Vector3(0, 0.7 + (WALL_H - 0.7) / 2.0, 0), WALL)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			B.mesh(root, B.boxm(Vector3(0.34, WALL_H - 0.7, 0.34)), Vector3(sx * (w / 2.0 - 0.1), 0.7 + (WALL_H - 0.7) / 2.0, sz * (l / 2.0 - 0.1)), WALL.darkened(0.08))
	B.mesh(root, B.boxm(Vector3(w + 1.8, 0.2, l + 1.8)), Vector3(0, WALL_H + 0.05, 0), WALL.darkened(0.25))
	var prism := PrismMesh.new()
	prism.size = Vector3(w + 1.8, 5.4, l + 1.8)
	B.mesh(root, prism, Vector3(0, WALL_H + 2.7, 0), ROOF)
	body.add_child(B.box_shape(Vector3(w, WALL_H, l), Vector3(0, WALL_H / 2.0, 0)))
	# Korkeat ikkunat pitkillä sivuilla (valkoinen karmi, tumma lasi, kaarimainen yläosa).
	for z in [-7.5, -3.5, 0.5, 4.5]:
		_window(root, Vector3(w / 2.0, 0, z), 90.0)
		_window(root, Vector3(-w / 2.0, 0, z), -90.0)
	# Alttarin pääty: matala kuori omalla katollaan ja ikkunalla, laivan päätyharjalla kulta-risti.
	var cz := -l / 2.0 - 1.8
	B.mesh(root, B.boxm(Vector3(7.0, 5.0, 4.6)), Vector3(0, 2.5, cz), WALL)
	B.mesh(root, B.boxm(Vector3(7.4, 0.5, 5.0)), Vector3(0, 0.25, cz), STONE)
	var cprism := PrismMesh.new()
	cprism.size = Vector3(8.0, 2.6, 5.6)
	B.mesh(root, cprism, Vector3(0, 5.0 + 1.3, cz), ROOF)
	B.mesh(root, B.boxm(Vector3(1.3, 2.4, 0.1)), Vector3(0, 2.9, cz - 2.33), Color.WHITE)
	B.mesh(root, B.boxm(Vector3(1.0, 2.1, 0.12)), Vector3(0, 2.9, cz - 2.35), GLASS)
	body.add_child(B.box_shape(Vector3(7.0, 5.0, 4.6), Vector3(0, 2.5, cz)))
	B.mesh(root, B.boxm(Vector3(0.14, 1.4, 0.14)), Vector3(0, WALL_H + 5.4 + 0.5, -l / 2.0 - 0.1), GOLD)
	B.mesh(root, B.boxm(Vector3(0.8, 0.14, 0.14)), Vector3(0, WALL_H + 5.4 + 0.8, -l / 2.0 - 0.1), GOLD)

	# Torni julkisivupäässä: valkoinen runko, äänirei'illä varustettu yläosa, kello, kuparinvihreä huippu, pallo ja risti.
	var th := TOWER_H
	B.mesh(root, B.boxm(Vector3(TOWER_W, th, TOWER_D)), Vector3(0, th / 2.0, tz), WALL)
	body.add_child(B.box_shape(Vector3(TOWER_W, th, TOWER_D), Vector3(0, th / 2.0, tz)))
	B.mesh(root, B.boxm(Vector3(TOWER_W + 0.3, 0.35, TOWER_D + 0.3)), Vector3(0, th, tz), WALL.darkened(0.25))
	for sgn in [-1.0, 1.0]:
		B.mesh(root, B.boxm(Vector3(0.1, 2.6, 1.0)), Vector3(sgn * (TOWER_W / 2.0 + 0.05), th - 2.0, tz), GLASS)
	B.mesh(root, B.boxm(Vector3(1.0, 2.6, 0.1)), Vector3(0, th - 2.0, tz + TOWER_D / 2.0 + 0.05), GLASS)
	B.mesh(root, B.boxm(Vector3(TOWER_W + 0.04, 0.12, TOWER_D + 0.04)), Vector3(0, 4.3, tz), WALL.darkened(0.18))  # vyölauta
	var spire := B.mesh(root, B.cyl(0.0, 3.9, 9.5, 4), Vector3(0, th + 4.75, tz), COPPER, Vector3(0, 45, 0))
	spire.scale = Vector3(1.0, 1.0, 1.0)
	B.mesh(root, B.sphere(0.35, 8), Vector3(0, th + 9.6, tz), GOLD)
	B.mesh(root, B.boxm(Vector3(0.14, 1.8, 0.14)), Vector3(0, th + 10.6, tz), GOLD)
	B.mesh(root, B.boxm(Vector3(0.9, 0.14, 0.14)), Vector3(0, th + 10.9, tz), GOLD)
	# Kello tornin etuseinässä ovan yläpuolella: valkoinen kehä, tumma kehys ja viisarit.
	var cy := 7.8
	var cfz := tz + TOWER_D / 2.0
	B.mesh(root, B.cyl(0.95, 0.95, 0.12, 24), Vector3(0, cy, cfz + 0.06), Color(0.15, 0.15, 0.17), Vector3(90, 0, 0))
	B.mesh(root, B.cyl(0.82, 0.82, 0.14, 24), Vector3(0, cy, cfz + 0.07), Color(0.97, 0.96, 0.92), Vector3(90, 0, 0))
	B.mesh(root, B.boxm(Vector3(0.07, 0.6, 0.05)), Vector3(0.0, cy + 0.26, cfz + 0.16), Color(0.1, 0.1, 0.12))
	B.mesh(root, B.boxm(Vector3(0.5, 0.07, 0.05)), Vector3(0.2, cy - 0.04, cfz + 0.16), Color(0.1, 0.1, 0.12))

	# Pääovi tornin etuseinässä: valkoiset karmit, kaksi ruskeaa ovenlehteä, katos ja portaat.
	B.mesh(root, B.boxm(Vector3(2.8, 3.5, 0.14)), Vector3(0, 1.95, front + 0.02), Color.WHITE)
	B.mesh(root, B.boxm(Vector3(1.2, 3.2, 0.16)), Vector3(-0.62, 1.8, front + 0.04), Color(0.4, 0.22, 0.1))
	B.mesh(root, B.boxm(Vector3(1.2, 3.2, 0.16)), Vector3(0.62, 1.8, front + 0.04), Color(0.4, 0.22, 0.1))
	B.mesh(root, B.boxm(Vector3(3.4, 0.14, 1.2)), Vector3(0, 3.85, front + 0.55), WALL.darkened(0.3))
	B.mesh(root, B.boxm(Vector3(3.4, 0.3, 1.4)), Vector3(0, 0.15, front + 0.7), STONE.lightened(0.1))
	body.add_child(B.box_shape(Vector3(3.4, 0.3, 1.4), Vector3(0, 0.15, front + 0.7)))

	# Nimikyltti tien puolella tolpissa.
	var stand := Node3D.new()
	stand.position = Vector3(6.2, 0, front + 6.0)
	root.add_child(stand)
	for x in [-0.8, 0.8]:
		B.mesh(stand, B.boxm(Vector3(0.08, 1.5, 0.08)), Vector3(x, 0.75, 0), Color(0.3, 0.3, 0.32))
	var plate := B.sign_plate(stand, "VAALAN KIRKKO", Color(0.96, 0.94, 0.88), Color(0.2, 0.15, 0.1), 0.3, 40,
		Color(0.2, 0.15, 0.1), "antiikva", {"laji": Kyltit.PUU})
	plate.position = Vector3(0, 1.25, 0)

	# Piha: kivetty reitti ovelta tien päähän (maastoon sovitettuna), valaisimet ja kukkapenkit oven eteen.
	var piece := 2.0
	var n := 5
	for k in n:
		var q := _at(c, f, ax, 0.0, front + 1.4 + piece * (k + 0.5))
		var m := B.mesh(v, B.boxm(Vector3(2.6, 0.05, piece + 0.05)), Vector3(q.x, v.h(q.x, q.y) + 0.04, q.y), Color(0.64, 0.62, 0.58),
			Vector3(0, rad_to_deg(yaw), 0))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for sx in [-3.0, 3.0]:
		var lq := _at(c, f, ax, sx, front + 3.0)
		var lp := Vector3(lq.x, v.h(lq.x, lq.y), lq.y)
		B.mesh(v, B.cyl(0.05, 0.06, 3.4, 8), lp + Vector3(0, 1.7, 0), Color(0.3, 0.32, 0.34))
		B.mesh(v, B.sphere(0.3, 10), lp + Vector3(0, 3.5, 0), Color.WHITE).material_override = B.unshaded(Color(1.0, 0.97, 0.85))
	var rng := RandomNumberGenerator.new()
	rng.seed = 6208
	for sx in [-1.0, 1.0]:
		for k in 5:
			var bq := _at(c, f, ax, sx * (2.1 + rng.randf_range(0.0, 0.5)), front + 0.6 + k * 0.6)
			var bp := Vector3(bq.x, v.h(bq.x, bq.y), bq.y)
			B.mesh(v, B.sphere(0.45, 8), bp + Vector3(0, 0.35, 0), Color(0.18 + rng.randf() * 0.08, 0.4, 0.17)).scale = Vector3(1.2, 0.8, 1.0)
			if k % 2 == 0:
				B.mesh(v, B.sphere(0.12, 6), bp + Vector3(0, 0.75, 0), Color(0.88, 0.85, 0.9))

	# Hautausmaa laivan itäpuolella (+X): matala valkoinen aita ja hautakivirivit, osassa puuristi.
	_graveyard(v, root, c, f, ax, w, l)
	return Vector3(c.x + f.x * (front + 2.4), v.h(c.x + f.x * (front + 2.4), c.y + f.y * (front + 2.4)), c.y + f.y * (front + 2.4))


## Kirkon paikallinen piste (x sivulle, z julkisivun suuntaan) maailman xz-tasossa.
static func _at(c: Vector2, f: Vector2, ax: Vector2, x: float, z: float) -> Vector2:
	return c + f * z + ax * x


## Korkea ikkuna seinässä: solmun +Z osoittaa ulospäin (yaw 90 = +X-seinä, -90 = -X-seinä, 180 = takaseinä).
static func _window(root: Node3D, at: Vector3, yaw_deg: float) -> void:
	var win := Node3D.new()
	win.position = at
	win.rotation_degrees.y = yaw_deg
	root.add_child(win)
	B.mesh(win, B.boxm(Vector3(1.6, 3.8, 0.1)), Vector3(0, 3.7, 0.03), Color.WHITE)
	B.mesh(win, B.boxm(Vector3(1.25, 3.4, 0.12)), Vector3(0, 3.7, 0.05), GLASS)
	var arch := B.mesh(win, PrismMesh.new(), Vector3(0, 5.7, 0.04), GLASS)
	arch.scale = Vector3(1.25, 0.6, 0.1)
	B.mesh(win, B.boxm(Vector3(0.07, 3.4, 0.14)), Vector3(0, 3.7, 0.06), Color.WHITE)


static func _graveyard(v: Node3D, root: Node3D, c: Vector2, f: Vector2, ax: Vector2, w: float, l: float) -> void:
	var x0 := w / 2.0 + 3.0
	var x1 := x0 + 8.0
	var z0 := -l / 2.0 - 1.0
	var z1 := l / 2.0 - 2.0
	var fence := Color(0.88, 0.87, 0.82)
	# Aita: neljä sivua, aukko laivan puoleisessa reunassa kulkua varten jää avoimeksi (portti etelässä).
	for seg in [[Vector2(x1, z0), Vector2(x1, z1)], [Vector2(x0, z0), Vector2(x1, z0)], [Vector2(x0, z1), Vector2(x1, z1)]]:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		var d := b - a
		var m := (a + b) / 2.0
		var mq := _at(c, f, ax, m.x, m.y)
		var bar := B.mesh(v, B.boxm(Vector3(0.08, 0.08, d.length())), Vector3(mq.x, v.h(mq.x, mq.y) + 0.8, mq.y), fence,
			Vector3(0, rad_to_deg(atan2(f.x * d.y + ax.x * d.x, f.y * d.y + ax.y * d.x)), 0))
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var posts := maxi(2, int(d.length() / 2.5))
		for k in posts + 1:
			var pp := a + d * (float(k) / posts)
			var pq := _at(c, f, ax, pp.x, pp.y)
			B.mesh(v, B.boxm(Vector3(0.1, 1.0, 0.1)), Vector3(pq.x, v.h(pq.x, pq.y) + 0.5, pq.y), fence)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1962
	var rows := 5
	for r in rows:
		var cols := 3
		for k in cols:
			var gx := x0 + 1.8 + r * 1.55
			var gz := z0 + 2.0 + k * 4.4 + rng.randf_range(-0.3, 0.3)
			var gq := _at(c, f, ax, gx, gz)
			var gp := Vector3(gq.x, v.h(gq.x, gq.y), gq.y)
			var rot := Vector3(0, rad_to_deg(atan2(f.x, f.y)), 0)  # kivet katsovat tielle (+Z)
			if (r + k) % 4 == 3:
				B.mesh(v, B.boxm(Vector3(0.1, 1.1, 0.1)), gp + Vector3(0, 0.55, 0), Color(0.4, 0.28, 0.16), rot)
				B.mesh(v, B.boxm(Vector3(0.6, 0.1, 0.1)), gp + Vector3(0, 0.85, 0), Color(0.4, 0.28, 0.16), rot)
			else:
				var gh := 0.7 + rng.randf() * 0.3
				B.mesh(v, B.boxm(Vector3(0.55, gh, 0.14)), gp + Vector3(0, gh / 2.0, 0), Color(0.36, 0.37, 0.4).lightened(rng.randf() * 0.12), rot)
			B.mesh(v, B.boxm(Vector3(0.7, 0.06, 1.7)), gp + Vector3(0, 0.03, 0) - Vector3(f.x, 0, f.y) * 0.9, Color(0.42, 0.38, 0.32), rot)  # kumpu kiven takana


# --- 1:1-Vaala (tools/vaala_yksi.py kirkko): oikea Vaalan kirkko OSM-pohjalla ------------------------------------------
## Esikuva: Vaalan kirkko (Dag Englund 1961, laajennus Matti Leiber 1988; fi.wikipedia, Commons "Vaala church.JPG"):
## valkoiseksi maalattu tiilinen pitkäkirkko loivalla vaaleanharmaalla peltiharjakatolla ja kapeilla korkeilla ikkunoilla,
## sen ympärillä matala tasakattoinen seurakuntakeskus (koko OSM-pohja, valkoinen tiili, ikkunarivi) ja erillinen neliskanttinen
## valkoinen kellotapuli jyrkällä pelti-pyramidihuipulla, ylhäällä säleiköt ja alhaalla kaariaukko. Kirkkosali on pohjan
## pitkällä akselilla julkisivu kadulle (kd.face), sen pääty pohjan reunassa; tapuli sen vieressä pohjan ulkopuolella.
const Y_WALL := Color(0.93, 0.92, 0.88)
const Y_ROOF := Color(0.7, 0.72, 0.74)
const Y_FASCIA := Color(0.62, 0.64, 0.66)
const Y_SOCKLE := Color(0.46, 0.46, 0.47)
const Y_GLASS := Color(0.16, 0.22, 0.3)
const WING_H := 3.8    # seurakuntakeskuksen seinä
const NAVE_H := 7.2    # kirkkosalin seinä
const NAVE_RISE := 2.6 # harjan nousu (loiva)
const BELL_H := 15.0
const BELL_W := 4.2
const SPIRE_H := 9.0


static func build_yksi(v: Node3D, kd: Dictionary) -> Vector3:
	var f := Vector2(kd.face[0], kd.face[1]).normalized()
	var ax := Vector2(-f.y, f.x)
	var c0 := Vector2(kd.c[0], kd.c[1])
	var l: float = kd.len
	var w: float = kd.depth
	var poly := PackedVector2Array()
	for q in kd.pts:
		poly.append(Vector2(q[0], q[1]))
	if poly.size() > 3 and poly[0].distance_to(poly[poly.size() - 1]) < 0.01:
		poly.remove_at(poly.size() - 1)
	# Pohjan etureuna kirkkosalin akselilla (julkisivun suuntaan): sali päättyy siihen.
	var t_edge := 0.0
	for k in poly.size():
		var hit = Geometry2D.segment_intersects_segment(c0, c0 + f * 200.0, poly[k], poly[(k + 1) % poly.size()])
		if hit != null:
			t_edge = maxf(t_edge, c0.distance_to(hit))
	var c := c0 + f * (t_edge - l / 2.0)
	var base := INF
	for q in poly:
		base = minf(base, v.h(q.x, q.y))
	base -= 0.05
	var yaw := atan2(f.x, f.y)
	var body := StaticBody3D.new()
	v.add_child(body)
	_wings(v, body, poly, base)
	# Kirkkosali: sokkeli, valkoinen tiiliseinä, päätykolmiot, loiva peltikatto ja kapeat korkeat ikkunat.
	var root := Node3D.new()
	root.position = Vector3(c.x, base, c.y)
	root.rotation.y = yaw
	v.add_child(root)
	B.mesh(root, B.boxm(Vector3(w + 0.3, 0.6, l + 0.3)), Vector3(0, 0.3, 0), Y_SOCKLE)
	B.mesh(root, B.boxm(Vector3(w, NAVE_H - 0.6, l)), Vector3(0, 0.6 + (NAVE_H - 0.6) / 2.0, 0), Y_WALL)
	var gable := PrismMesh.new()
	gable.size = Vector3(w, NAVE_RISE, l)
	B.mesh(root, gable, Vector3(0, NAVE_H + NAVE_RISE / 2.0, 0), Y_WALL)
	var a := atan2(NAVE_RISE, w / 2.0)
	var plate_w := (w / 2.0 + 0.7) / cos(a)
	for sx in [-1.0, 1.0]:
		var px: float = sx * (w / 2.0 + 0.7) / 2.0 - sx * 0.35
		var py: float = NAVE_H + NAVE_RISE / 2.0 - (0.7 / 2.0) * tan(a) + 0.12
		B.mesh(root, B.boxm(Vector3(plate_w, 0.16, l + 0.5)), Vector3(px, py, 0), Y_ROOF, Vector3(0, 0, -sx * rad_to_deg(a)))
	B.mesh(root, B.boxm(Vector3(0.3, 0.3, l + 0.6)), Vector3(0, NAVE_H + NAVE_RISE + 0.08, 0), Y_FASCIA)
	body.add_child(_shape_at(root, Vector3(w, NAVE_H, l), Vector3(0, NAVE_H / 2.0, 0)))
	var nwin := int((l - 4.0) / 3.0)
	for k in nwin:
		var z := -l / 2.0 + 2.0 + (k + 0.5) * (l - 4.0) / nwin
		for sx in [-1.0, 1.0]:
			B.mesh(root, B.boxm(Vector3(0.12, 4.9, 1.0)), Vector3(sx * (w / 2.0 + 0.04), 3.6, z), Color.WHITE)
			B.mesh(root, B.boxm(Vector3(0.14, 4.6, 0.75)), Vector3(sx * (w / 2.0 + 0.05), 3.6, z), Y_GLASS)
	# Pääty kadulle: korkea ristikkoikkuna ja pääovi katoksineen.
	var front := l / 2.0
	B.mesh(root, B.boxm(Vector3(3.0, 3.6, 0.12)), Vector3(0, NAVE_H - 0.4, front + 0.04), Color.WHITE)
	B.mesh(root, B.boxm(Vector3(2.7, 3.3, 0.14)), Vector3(0, NAVE_H - 0.4, front + 0.05), Y_GLASS)
	B.mesh(root, B.boxm(Vector3(0.12, 3.3, 0.16)), Vector3(0, NAVE_H - 0.4, front + 0.06), Color.WHITE)
	B.mesh(root, B.boxm(Vector3(2.7, 0.12, 0.16)), Vector3(0, NAVE_H - 0.4, front + 0.06), Color.WHITE)
	B.mesh(root, B.boxm(Vector3(2.6, 3.0, 0.14)), Vector3(0, 1.5 + 0.6, front + 0.04), Color.WHITE)
	B.mesh(root, B.boxm(Vector3(1.1, 2.7, 0.16)), Vector3(-0.58, 1.35 + 0.6, front + 0.06), Color(0.42, 0.26, 0.14))
	B.mesh(root, B.boxm(Vector3(1.1, 2.7, 0.16)), Vector3(0.58, 1.35 + 0.6, front + 0.06), Color(0.42, 0.26, 0.14))
	B.mesh(root, B.boxm(Vector3(4.6, 0.16, 2.2)), Vector3(0, 3.6, front + 1.1), Y_FASCIA)
	for sx in [-2.0, 2.0]:
		B.mesh(root, B.boxm(Vector3(0.18, 3.0, 0.18)), Vector3(sx, 2.1, front + 2.0), Color.WHITE)
	B.mesh(root, B.boxm(Vector3(3.6, 0.3, 1.6)), Vector3(0, 0.15, front + 0.8), Y_SOCKLE.lightened(0.2))
	B.mesh(root, B.boxm(Vector3(0.14, 1.5, 0.14)), Vector3(0, NAVE_H + NAVE_RISE + 0.9, front - 0.3), GOLD)
	B.mesh(root, B.boxm(Vector3(0.8, 0.14, 0.14)), Vector3(0, NAVE_H + NAVE_RISE + 1.2, front - 0.3), GOLD)
	# Kellotapuli julkisivun vieressä pohjan ulkopuolella.
	var tq := Vector3(w / 2.0 + 4.0, 0, front + 3.5)
	var tw := Vector2(c.x, c.y) + ax * -tq.x + f * tq.z  # juuren +X = -ax (yaw = atan2(f.x, f.y))
	var tb: float = v.h(tw.x, tw.y) - 0.05
	var tower := Node3D.new()
	tower.position = Vector3(tw.x, tb, tw.y)
	tower.rotation.y = yaw
	v.add_child(tower)
	B.mesh(tower, B.boxm(Vector3(BELL_W + 0.2, 0.5, BELL_W + 0.2)), Vector3(0, 0.25, 0), Y_SOCKLE)
	B.mesh(tower, B.boxm(Vector3(BELL_W, BELL_H, BELL_W)), Vector3(0, BELL_H / 2.0, 0), Y_WALL)
	B.mesh(tower, B.boxm(Vector3(BELL_W + 1.0, 0.3, BELL_W + 1.0)), Vector3(0, BELL_H + 0.1, 0), Y_FASCIA)
	for side in 4:
		var r := Node3D.new()
		r.rotation.y = side * PI / 2.0
		tower.add_child(r)
		for sx in [-0.8, 0.8]:
			B.mesh(r, B.boxm(Vector3(0.9, 3.0, 0.1)), Vector3(sx, BELL_H - 2.6, BELL_W / 2.0 + 0.03), Color(0.3, 0.31, 0.33))
			for k in 8:
				B.mesh(r, B.boxm(Vector3(0.9, 0.05, 0.12)), Vector3(sx, BELL_H - 3.9 + k * 0.36, BELL_W / 2.0 + 0.06), Color(0.55, 0.56, 0.58))
		# Kaariaukko alhaalla (läpikulku kellojen alta).
		B.mesh(r, B.boxm(Vector3(1.8, 2.8, 0.1)), Vector3(0, 1.9, BELL_W / 2.0 + 0.02), Color(0.2, 0.2, 0.21))
		B.mesh(r, B.cyl(0.9, 0.9, 0.1, 16), Vector3(0, 3.3, BELL_W / 2.0 + 0.02), Color(0.2, 0.2, 0.21), Vector3(90, 0, 0))
	B.mesh(tower, B.cyl(0.0, (BELL_W + 0.9) * 0.7071, SPIRE_H, 4), Vector3(0, BELL_H + 0.25 + SPIRE_H / 2.0, 0), Y_ROOF, Vector3(0, 45, 0))
	B.mesh(tower, B.boxm(Vector3(0.16, 2.0, 0.16)), Vector3(0, BELL_H + SPIRE_H + 1.2, 0), GOLD)
	B.mesh(tower, B.boxm(Vector3(1.0, 0.16, 0.16)), Vector3(0, BELL_H + SPIRE_H + 1.6, 0), GOLD)
	var tbody := StaticBody3D.new()
	tower.add_child(tbody)
	tbody.add_child(B.box_shape(Vector3(BELL_W, BELL_H, BELL_W), Vector3(0, BELL_H / 2.0, 0)))
	# Nimikyltti kadun puolella (taustalevy ja reunus).
	var stand := Node3D.new()
	stand.position = Vector3(-(w / 2.0 + 2.0), 0, front + 7.0)
	root.add_child(stand)
	stand.position.y = v.h(c.x + f.x * (front + 7.0), c.y + f.y * (front + 7.0)) - base
	for x in [-1.1, 1.1]:
		B.mesh(stand, B.boxm(Vector3(0.1, 1.8, 0.1)), Vector3(x, 0.9, 0), Color(0.3, 0.3, 0.32))
	var plate := B.sign_plate(stand, "VAALAN KIRKKO", Color(0.96, 0.94, 0.88), Color(0.2, 0.15, 0.1), 0.45, 64,
		Color(0.2, 0.15, 0.1), "antiikva", {"laji": Kyltit.PUU})
	plate.position = Vector3(0, 1.45, 0)
	var dq := c + f * (front + 2.6)
	return Vector3(dq.x, v.h(dq.x, dq.y), dq.y)


## Seurakuntakeskus: OSM-pohja pystyseininä (sokkeli, valkoinen tiili, ikkunarivi), tasakatto peltireunuksella.
static func _wings(v: Node3D, body: StaticBody3D, poly: PackedVector2Array, base: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := poly.size()
	for k in n:
		var a := poly[k]
		var b := poly[(k + 1) % n]
		var seg := b - a
		var L := seg.length()
		if L < 0.05:
			continue
		var out := Vector2(seg.y, -seg.x) / L
		if Geometry2D.is_point_in_polygon((a + b) / 2.0 + out * 0.3, poly):
			out = -out  # ulospäin kiertosuunnasta riippumatta
		for band in [[0.0, 0.5, Y_SOCKLE], [0.5, WING_H, Y_WALL]]:
			st.set_color(band[2])
			st.set_normal(Vector3(out.x, 0, out.y))
			var p0 := Vector3(a.x, base + band[0], a.y)
			var p1 := Vector3(b.x, base + band[0], b.y)
			var p2 := Vector3(b.x, base + band[1], b.y)
			var p3 := Vector3(a.x, base + band[1], a.y)
			var o3 := Vector3(out.x, 0, out.y)
			var quad := [p0, p2, p1, p0, p3, p2]
			if (p2 - p0).cross(p1 - p0).dot(o3) > 0.0:
				quad = [p0, p1, p2, p0, p2, p3]  # etupinta ulospäin (ristitulo seinän sisään)
			for q in quad:
				st.add_vertex(q)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(L, WING_H, 0.4)
		cs.shape = bs
		var mid := (a + b) / 2.0 - out * 0.2
		cs.transform = Transform3D(Basis(Vector3.UP, atan2(-seg.y, seg.x)), Vector3(mid.x, base + WING_H / 2.0, mid.y))
		body.add_child(cs)
		# Ikkunarivi 3,4 m välein.
		var cnt := int((L - 1.5) / 3.4)
		for i in cnt:
			var t := (i + 0.5) / cnt
			var wp := a.lerp(b, t) + out * 0.05
			var yaw := atan2(out.x, out.y)
			B.mesh(v, B.boxm(Vector3(1.9, 1.5, 0.1)), Vector3(wp.x, base + 2.0, wp.y), Color.WHITE, Vector3(0, rad_to_deg(yaw), 0))
			B.mesh(v, B.boxm(Vector3(1.7, 1.3, 0.12)), Vector3(wp.x, base + 2.0, wp.y), Y_GLASS, Vector3(0, rad_to_deg(yaw), 0))
	# Tasakatto ja reunus.
	var tris := Geometry2D.triangulate_polygon(poly)
	st.set_color(Y_ROOF.darkened(0.05))
	st.set_normal(Vector3.UP)
	for i in range(0, tris.size(), 3):
		var t0 := poly[tris[i]]
		var t1 := poly[tris[i + 1]]
		var t2 := poly[tris[i + 2]]
		# Etupinta ylöspäin (Godot: myötäpäivään ylhäältä katsottuna, ristitulon y < 0).
		var order := [t0, t1, t2] if (Vector3(t1.x - t0.x, 0, t1.y - t0.y).cross(Vector3(t2.x - t0.x, 0, t2.y - t0.y))).y < 0.0 else [t0, t2, t1]
		for q: Vector2 in order:
			st.add_vertex(Vector3(q.x, base + WING_H, q.y))
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.9
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED  # kiertosuunta vaihtelee OSM-pohjissa
	m.material_override = mat
	v.add_child(m)
	for k in n:
		var a2 := poly[k]
		var b2 := poly[(k + 1) % n]
		var mid2 := (a2 + b2) / 2.0
		B.mesh(v, B.boxm(Vector3(a2.distance_to(b2) + 0.3, 0.35, 0.3)), Vector3(mid2.x, base + WING_H + 0.1, mid2.y), Y_FASCIA,
			Vector3(0, rad_to_deg(atan2(-(b2 - a2).y, (b2 - a2).x)), 0))


static func _shape_at(root: Node3D, size: Vector3, pos: Vector3) -> CollisionShape3D:
	var cs := B.box_shape(size, pos)
	cs.transform = root.transform * Transform3D(Basis(), pos)
	return cs
