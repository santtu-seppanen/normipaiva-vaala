extends Node
## Puut pois Vaalan ajoradoilta (V-620, #375; vaala.gd _raivaa_ajopinnat). Ajo: aja.sh scene puut_tiella. Laskee rungot
## (forest.gd trunks_near), jotka ovat ajettavalla pinnalla (drivable) 1,3 km:n säteellä keskustasta: ennen korjausta 2152,
## joista 959 vähintään 0,8 m reunan sisällä. Yksikin runko reunan sisällä = TESTI VIKA. Lisäksi työvoimatoimiston oven edusta.
## Kuvat puut_tiella_<paikka>.png kohdista, joissa mopo jäi läpipeluussa kiinni.

const KESKUSTA := Vector2(8000, -5700)
const SADE := 1300.0
const PAIKAT := {"katu1": Vector2(7907, -6280), "katu2": Vector2(7966, -6383), "katu3": Vector2(8161, -6780),
	"kmarket": Vector2(8411, -6106), "tyokkari": Vector2(8067, -5938)}

var main
var shot_dir := ""
var vikoja := 0


func run() -> void:
	main.clock_min = 12.0 * 60.0
	main.mokki.ensure_built()
	main._start_mopo()
	var trip: Node3D = main.mopo_trip
	var vl: Node3D = trip.vaala
	trip.set_world("vaala")
	for i in 30:
		await get_tree().process_frame
	var fo: Node3D = vl.forest
	var maa := Vector3(KESKUSTA.x, vl.h(KESKUSTA.x, KESKUSTA.y), KESKUSTA.y)
	var kaikki: PackedVector4Array = fo.trunks_near(vl.to_global(maa), SADE)
	var tiella := 0
	var sisalla: Array[String] = []
	for tv in kaikki:
		var p := vl.to_local(Vector3(tv.x, tv.y, tv.z))
		if not vl.drivable(p.x, p.z):
			continue
		tiella += 1
		var ok := 0
		for k in 8:
			var a := TAU * k / 8.0
			if vl.drivable(p.x + cos(a) * 0.8, p.z + sin(a) * 0.8):
				ok += 1
		if ok == 8:
			var ovi := ""
			var ov := 60.0
			for d: Dictionary in vl.doors:
				var e := Vector2(d.pos.x - p.x, d.pos.z - p.z).length()
				if e < ov:
					ov = e
					ovi = " %s %.0f m" % [str(d.get("id", d.get("text", "?"))).left(20), e]
			sisalla.append("(%.0f, %.0f%s)" % [p.x, p.z, ovi])
	print("PT puita %d, ajettavalla pinnalla %d, vähintään 0,8 m reunan sisällä %d" % [kaikki.size(), tiella, sisalla.size()])
	if kaikki.size() < 5000:
		_vika("puita vain %d: raivaus vei metsän tai puut eivät latautuneet" % kaikki.size())
	if not sisalla.is_empty():
		_vika("puu ajoradalla: %s" % ", ".join(sisalla.slice(0, 20)))
	# Parkkiruudut: ei runkoja pysäköityjen autojenkaan välissä (ei ajoaluetta).
	for poly in vl.data.parkings:
		var pts := PackedVector2Array()
		for q in poly:
			pts.append(Vector2(q[0], q[1]))
		var n := 0
		for tv in kaikki:
			var p := vl.to_local(Vector3(tv.x, tv.y, tv.z))
			n += 1 if Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), pts) else 0
		if n > 0:
			_vika("parkkiruudussa %d puuta: (%.0f, %.0f)" % [n, pts[0].x, pts[0].y])
	# Ovien edustat: 3 m ovesta ulospäin ei runkoa 2 m:n säteellä.
	for d: Dictionary in vl.doors:
		if d.get("walk", false) and not d.id in vl.JULKISET_OVET:
			continue
		var o: Vector3 = d.get("out", Vector3.ZERO)
		var e: Vector3 = d.pos + o * 3.0
		var n: int = fo.trunks_near(vl.to_global(e), 2.0).size()
		if n > 0:
			_vika("oven edessä %d puuta: %s (%.0f, %.0f)" % [n, str(d.get("text", d.get("id", "?"))).left(40), d.pos.x, d.pos.z])
	if shot_dir != "":
		var cam := Camera3D.new()
		add_child(cam)
		for nimi: String in PAIKAT:
			var q: Vector2 = PAIKAT[nimi]
			var at := Vector3(q.x, vl.h(q.x, q.y), q.y)
			trip.mopo.position = at + Vector3(0, 0.6, 0)
			for i in 40:
				await get_tree().process_frame
			var mista := Vector3(-13, 9, 13)
			for d: Dictionary in vl.doors:  # ovesta otetaan kuva edestä, ettei kamera jää talon sisään
				if nimi == "tyokkari" and Vector2(d.pos.x, d.pos.z).distance_to(q) < 12.0 and d.get("out", Vector3.ZERO) != Vector3.ZERO:
					at = d.pos + Vector3.UP
					mista = (d.out as Vector3) * 11.0 + Vector3.UP * 2.5
			if nimi == "kmarket":
				mista = Vector3(-6, 26, 20)
			cam.look_at_from_position(vl.to_global(at + mista), vl.to_global(at))
			cam.make_current()
			for i in 40:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(shot_dir.path_join("puut_tiella_%s.png" % nimi))
		cam.queue_free()
	print("PT valmis, vikoja %d" % vikoja)


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)
