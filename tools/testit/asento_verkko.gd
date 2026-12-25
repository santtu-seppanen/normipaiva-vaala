extends Node
## Läpimenotarkistuksen (asento.gd syvyys_verkossa) oma testi, ei tarvitse peliä: yhdistetty verkko antaa saman tuloksen kuin
## samat osat perusmuotoina (V-775). Ajo: tools/testit/aja.sh --headless tscn tools/testit/asento_verkko.tscn

const Asento := preload("res://tools/testit/asento.gd")

var vikoja := 0


func _lierio(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 48
	return c


func _laatikko(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b


func _pallo(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = 2.0 * r
	return s


## osat: [[mesh, Transform3D], ...]; pisteet laatikosta. Sallittu ero: pinnan lähellä 3 mm (monikulmio, suunnat).
func _vertaa(nimi: String, osat: Array, alue: AABB) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for o: Array in osat:
		st.append_from(o[0], 0, o[1])
	var m := st.commit()
	var tri := Asento.palat(m)
	var rng := RandomNumberGenerator.new()
	rng.seed = 775
	var sisalla := 0
	var vaara := 0
	var yli := 0.0
	var huonoin := ""
	var t0 := Time.get_ticks_usec()
	for i in 6000:
		var p := alue.position + Vector3(rng.randf(), rng.randf(), rng.randf()) * alue.size
		var tosi := -INF
		for o: Array in osat:
			var inv := (o[1] as Transform3D).affine_inverse()
			tosi = maxf(tosi, Asento._depth_local(o[0], inv * p, inv.basis * Vector3.UP, 0.0))
		var saatu := Asento.syvyys_verkossa(tri, p, Vector3.UP, 0.0)
		if tosi > 0.003:
			sisalla += 1
		if (tosi > 0.003 and saatu <= 0.0) or (tosi < -0.003 and saatu > 0.0):
			vaara += 1
			huonoin = "%s tosi %.4f saatu %.4f" % [p, tosi, saatu]
		elif tosi > 0.003 and saatu > maxf(tosi, 0.0) * 1.8 + 0.004:
			yli = maxf(yli, saatu - tosi)
	var ok := vaara == 0 and yli < 0.02
	if not ok:
		vikoja += 1
	print("%s %s: paloja %d, pisteitä 6000, sisällä %d, väärin %d %s, syvyys enintään %.3f m yli osan oman, %.2f s" % ["VERKKO OK" if ok else "TESTI VIKA",
		nimi, tri.size(), sisalla, vaara, huonoin, yli, (Time.get_ticks_usec() - t0) / 1e6])


func _ready() -> void:
	var i := Transform3D.IDENTITY
	_vertaa("tappi", [[_lierio(0.015, 0.18), i]], AABB(Vector3(-0.03, -0.1, -0.03), Vector3(0.06, 0.2, 0.06)))
	_vertaa("kaksi tappia", [[_lierio(0.015, 0.18), i.translated(Vector3(-0.3, 0, 0))], [_lierio(0.015, 0.18), i.translated(Vector3(0.3, 0, 0))]],
		AABB(Vector3(-0.34, -0.1, -0.03), Vector3(0.68, 0.2, 0.06)))
	# Pöydän valurautajalka: pylväs, laippa, levy ja ristijalka; pylvään ja kauluksen yläpinnat samalla korkeudella.
	var jalka := [[_lierio(0.045, 0.7), i.translated(Vector3(0, 0.35, 0))], [_lierio(0.09, 0.04), i.translated(Vector3(0, 0.68, 0))],
		[_laatikko(Vector3(0.5, 0.012, 0.5)), i.translated(Vector3(0, 0.706, 0))], [_laatikko(Vector3(0.6, 0.05, 0.08)), i.translated(Vector3(0, 0.025, 0))],
		[_laatikko(Vector3(0.08, 0.05, 0.6)), i.translated(Vector3(0, 0.025, 0))]]
	_vertaa("pöydän jalka", jalka, AABB(Vector3(-0.32, -0.02, -0.32), Vector3(0.64, 0.75, 0.64)))
	_vertaa("pallo laatikossa", [[_pallo(0.1), i.translated(Vector3(0, 0.1, 0))], [_laatikko(Vector3(0.3, 0.1, 0.3)), i]],
		AABB(Vector3(-0.2, -0.1, -0.2), Vector3(0.4, 0.35, 0.4)))
	_vertaa("vinot rimat", [[_laatikko(Vector3(0.04, 0.8, 0.04)), i.rotated(Vector3.RIGHT, 0.5)], [_laatikko(Vector3(0.04, 0.8, 0.04)), i.rotated(Vector3.RIGHT, -0.5)]],
		AABB(Vector3(-0.05, -0.45, -0.3), Vector3(0.1, 0.9, 0.6)))
	# Yksittäinen levy ei ole umpikappale: sen alla oleva piste ei ole sisällä.
	var pl := PlaneMesh.new()
	pl.size = Vector2(2, 2)
	var st := SurfaceTool.new()
	st.append_from(pl, 0, i.translated(Vector3(0, 1, 0)))
	var d := Asento.syvyys_verkossa(Asento.palat(st.commit()), Vector3(0.1, 0.5, 0.1), Vector3.UP, 0.0)
	print("%s yksittäinen levy: syvyys alla %.3f" % ["VERKKO OK" if d <= 0.0 else "TESTI VIKA", d])
	print("VERKKO valmis, vikoja %d" % (vikoja + (1 if d > 0.0 else 0)))
	get_tree().quit()
