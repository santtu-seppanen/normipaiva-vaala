extends RefCounted
## Pyöreä julistepylväs torin laidalle suomalaisen esikuvan mukaan (Oulu, docs/tekijanoikeudet.md): kapea teräsjalka, harmaanvalkoinen
## levylieriö saumoineen, johon julisteet on liimattu kaarelle vanhojen riekaleiden päälle, ja ylhäällä kapeampi nimivanne kansineen.
## Origo maassa pylvään keskellä. Ks. docs/kyltit.md.

const Kyltit := preload("res://scripts/kyltit.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Pikku := preload("res://scripts/pikkuesineet.gd")

const R := 0.55  # kyljen säde
const KAISTA := 0.045  # m, julisteen taivutusjako
const VALKEA := Color(0.74, 0.76, 0.74)
const JULISTEET := [["KESÄ-\nTEATTERI", Color(0.95, 0.8, 0.2), "cooper"], ["RUNO-\nVIIKKO", Color(0.2, 0.35, 0.65), "antiikva"],
	["TANSSIT\nLA 21–01", Color(0.8, 0.15, 0.15), "sivellin"], ["KIRPPIS", Color(0.25, 0.55, 0.3), "lihava"],
	["SIRKUS", Color(0.95, 0.5, 0.15), "cooper"], ["ELOKUVA", Color(0.15, 0.15, 0.18), "neon"]]


static func tee() -> Node3D:
	var n := Node3D.new()
	n.name = "Julistepylvas"
	Pikku._osa(n, "julistepylvas", _runko)
	n.add_child(_riekaleet())
	for k in JULISTEET.size():
		var j: Array = JULISTEET[k]
		var pc: Color = j[1]
		var tc := Color(0.08, 0.08, 0.1) if pc.get_luminance() > 0.5 else Color(0.97, 0.97, 0.95)
		var t := Node3D.new()
		Kyltit.juliste(t, str(j[0]), pc, tc, Vector2(0.5, 0.75), {"fontti": j[2], "siemen": k})
		var l := taivuta(t.get_child(0), R + 0.004)
		l.position.y = [1.36, 1.62, 1.44, 1.70, 1.38, 1.60][k]  # käsin liimatut: eri korkeuksilla
		l.rotation.y = TAU * k / JULISTEET.size() + 0.05 * sin(k * 2.9)
		n.add_child(l)
		t.free()
	var nimi := Node3D.new()
	for s: float in [0.0, PI]:
		var tk := Node3D.new()
		Kyltit.teksti(tk, "KAINUUN ULKOMAINOS", Vector3(0, 0, 0.002), 40, Color(0.12, 0.13, 0.13), Kyltit.fontti("funkis"), 0.80)
		var o := taivuta(tk, 0.425)
		o.rotation.y = s
		nimi.add_child(o)
		tk.free()
	nimi.position.y = 2.79
	n.add_child(nimi)
	return n


static func _runko(m: Muoto) -> void:
	var levy := Pikku._maali(VALKEA, 0.75)
	var jalka := Pikku._maali(Color(0.56, 0.58, 0.57), 0.6)
	var ruoste := Pikku._maali(Color(0.32, 0.16, 0.08), 0.95)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, -0.25), Vector2(0.400, -0.25), Vector2(0.400, 0.375), Vector2(0, 0.375)], jalka, 48, 30.0)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0.360), Vector2(R - 0.012, 0.360), Vector2(R + 0.008, 0.364), Vector2(R + 0.010, 0.372), Vector2(R + 0.010, 0.412), Vector2(R + 0.006, 0.418), Vector2(R, 0.420), Vector2(R, 2.560),
		Vector2(R + 0.006, 2.562), Vector2(R + 0.010, 2.568), Vector2(R + 0.010, 2.608), Vector2(R + 0.004, 2.618), Vector2(R - 0.020, 2.630), Vector2(0, 2.650)], levy, 72, 30.0)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 2.620), Vector2(0.425, 2.620), Vector2(0.425, 2.890), Vector2(0.455, 2.896), Vector2(0.462, 2.904), Vector2(0.462, 2.946), Vector2(0.452, 2.958), Vector2(0.400, 2.976), Vector2(0.260, 2.996), Vector2(0, 3.004)], levy, 64, 30.0)
	for k in 6:  # levysaumat listoineen ja kantaruuvit
		var a := TAU * (k + 0.5) / 6.0
		var u := Vector3(sin(a), 0, cos(a))
		m.putki([u * (R + 0.0005) + Vector3(0, 0.421, 0), u * (R + 0.0005) + Vector3(0, 2.559, 0)], 0.0045, Pikku._maali(VALKEA.darkened(0.22), 0.7), 6)
		for y: float in [0.392, 2.588]:
			m.sorvi(u * (R + 0.009) + Vector3(0, y, 0), u, [Vector2(0, 0), Vector2(0.009, 0), Vector2(0.008, 0.004), Vector2(0, 0.0055)], Pikku._metalli(Color(0.55, 0.56, 0.57), 0.45), 12)
	for k in 5:  # ruostuneet tarkistusreiät jalassa
		var a := 0.5 + k * 0.17
		var u := Vector3(sin(a), 0, cos(a))
		m.sorvi(u * 0.3985 + Vector3(0, 0.10, 0), u, [Vector2(0, 0), Vector2(0.020, 0), Vector2(0.017, 0.0032), Vector2(0, 0.0034)], ruoste, 14)


## Vanhojen julisteiden riekaleet: haalistuneita repaleisia paperinpaloja kyljessä, yksi verkko.
static func _riekaleet() -> MeshInstance3D:
	var d := Kyltit.Piirros.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1961
	var savyt := [Color(0.90, 0.89, 0.84), Color(0.84, 0.80, 0.66), Color(0.68, 0.74, 0.78), Color(0.80, 0.66, 0.60), Color(0.62, 0.66, 0.58), Color(0.93, 0.92, 0.90)]
	for i in 26:
		var c := Vector2(rng.randf_range(-PI, PI) * R * 0.98, rng.randf_range(0.62, 2.40))
		var k := Vector2(rng.randf_range(0.05, 0.20), rng.randf_range(0.04, 0.24))
		var pts := PackedVector2Array()
		for j in 14:  # epätasainen suorakaide
			var a := TAU * j / 14.0
			var q := Vector2(cos(a), sin(a))
			q /= maxf(absf(q.x), absf(q.y))
			pts.append(c + q * k * rng.randf_range(0.66, 1.0))
		d.alue(pts, savyt[i % savyt.size()])
	var tk := Node3D.new()
	var litt := d.valmis(tk, 0.0012)
	var mi := MeshInstance3D.new()
	mi.name = "Riekaleet"
	mi.mesh = _kaarelle(litt.mesh, litt.transform, R)
	mi.material_override = litt.material_override
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 70.0
	tk.free()
	return mi


## Litteä kyltti (pinta z = 0, etupuoli +Z) lieriön kylkeen: palauttaa solmun, jonka origo on lieriön akselilla ja kyltin keskikohta suunnassa +Z.
## Verkot halkaistaan KAISTAn levyisiksi ja taivutetaan, ja Label3D-teksti tehdään TextMeshinä samaan taivutukseen.
static func taivuta(taso: Node3D, r: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Juliste"
	for c in taso.get_children():
		var verkko: Mesh
		var mat: Material
		if c is MeshInstance3D:
			verkko = c.mesh
			mat = c.material_override
		elif c is Label3D:
			var tm := TextMesh.new()
			tm.text = c.text
			tm.font = c.font
			tm.font_size = c.font_size
			tm.pixel_size = c.pixel_size
			tm.line_spacing = c.line_spacing
			tm.depth = 0.0
			tm.curve_step = 4.0
			verkko = tm
			var sm := StandardMaterial3D.new()
			sm.albedo_color = c.modulate
			sm.roughness = 0.8
			mat = sm
		else:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = _kaarelle(verkko, (c as Node3D).transform, r) if c is MeshInstance3D else _kirjaimet(verkko, (c as Node3D).transform, r)
		mi.material_override = mat
		if not c is MeshInstance3D or (c as Node3D).position.z > 0.008:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 120.0
		n.add_child(mi)
	return n


## Kirjainten kolmiot ovat kapeita: pelkät kärjet siirretään kaarelle, ei halkaisua.
static func _kirjaimet(verkko: Mesh, tf: Transform3D, r: float) -> ArrayMesh:
	var a := verkko.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var no := PackedVector3Array()
	no.resize(v.size())
	for i in v.size():
		var q := tf * v[i]
		var u := Vector3(sin(q.x / r), 0, cos(q.x / r))
		v[i] = u * (r + q.z) + Vector3(0, q.y, 0)
		no[i] = u
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	b[Mesh.ARRAY_VERTEX] = v
	b[Mesh.ARRAY_NORMAL] = no
	b[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
	return am


static func _kaarelle(verkko: Mesh, tf: Transform3D, r: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in verkko.get_surface_count():
		var a := verkko.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var no: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var ind := PackedInt32Array(range(v.size())) if a[Mesh.ARRAY_INDEX] == null else PackedInt32Array(a[Mesh.ARRAY_INDEX])
		var onko := [a[Mesh.ARRAY_COLOR] != null, a[Mesh.ARRAY_TEX_UV] != null, a[Mesh.ARRAY_TEX_UV2] != null, a[Mesh.ARRAY_TANGENT] != null]
		for t in range(0, ind.size(), 3):
			var kulmio := []  # [paikka, normaali, väri, uv, uv2]
			for k in 3:
				var i := ind[t + k]
				kulmio.append([tf * v[i], tf.basis * no[i], a[Mesh.ARRAY_COLOR][i] if onko[0] else Color.WHITE, a[Mesh.ARRAY_TEX_UV][i] if onko[1] else Vector2.ZERO,
					a[Mesh.ARRAY_TEX_UV2][i] if onko[2] else Vector2.ZERO])
			var suunta := 1.0
			if onko[3]:
				suunta = signf(a[Mesh.ARRAY_TANGENT][ind[t] * 4])
			var x0 := minf(kulmio[0][0].x, minf(kulmio[1][0].x, kulmio[2][0].x))
			var x1 := maxf(kulmio[0][0].x, maxf(kulmio[1][0].x, kulmio[2][0].x))
			for b in range(floori(x0 / KAISTA + 0.0001), maxi(floori(x0 / KAISTA + 0.0001) + 1, ceili(x1 / KAISTA - 0.0001))):
				var pala := _leikkaa(_leikkaa(kulmio, b * KAISTA, 1.0), (b + 1) * KAISTA, -1.0)
				for k in range(1, pala.size() - 1):
					for q: Array in [pala[0], pala[k], pala[k + 1]]:
						var kulma: float = q[0].x / r
						var kanta := Basis(Vector3.UP, kulma)
						st.set_normal((kanta * (q[1] as Vector3)).normalized())
						if onko[0]:
							st.set_color(q[2])
						if onko[1]:
							st.set_uv(q[3])
						if onko[2]:
							st.set_uv2(q[4])
						if onko[3]:
							st.set_tangent(Plane(kanta * Vector3(suunta, 0, 0), 1.0))
						st.add_vertex(Vector3(0, q[0].y, 0) + kanta * Vector3(0, 0, r + q[0].z))
	return st.commit()


## Monikulmio puolitasoon merkki · (x − raja) ≥ 0; muut arvot lineaarisesti väliin.
static func _leikkaa(kulmio: Array, raja: float, merkki: float) -> Array:
	var ulos := []
	for i in kulmio.size():
		var a: Array = kulmio[i]
		var b: Array = kulmio[(i + 1) % kulmio.size()]
		var da: float = (a[0].x - raja) * merkki
		var db: float = (b[0].x - raja) * merkki
		if da >= 0.0:
			ulos.append(a)
		if (da > 0.0 and db < 0.0) or (da < 0.0 and db > 0.0):
			var u := da / (da - db)
			ulos.append([a[0].lerp(b[0], u), a[1].lerp(b[1], u), a[2].lerp(b[2], u), a[3].lerp(b[3], u), a[4].lerp(b[4], u)])
	return ulos
