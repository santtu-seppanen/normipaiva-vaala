extends RefCounted
## Suntion vanha 8x30-prismakiikari (mitat oikeasta: leveys 16 cm, pituus 12 cm) ja kiikarin näkymä ruudulla. Mallin kehys: origo putkien
## välissä prismakotelon keskellä, -Z katsottavaan päin, +Y ylös, okulaarit +Z:ssa. Oikea käsi pitää oikeasta putkesta ja kotelosta: PUTKI on
## työkalun kehys oma_kadet.gd ote():lle (akseli +Y putkea pitkin, peukalon puoli silmään päin), PUTKI_R niiden yhteinen säde.

const Muoto := preload("res://scripts/muoto.gd")

const PUTKI := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)), Vector3(0.0455, 0.0, -0.010))
const PUTKI_R := 0.0262
const LENKKI := Vector3(0.058, 0.010, 0.031)  # hihnan kiinnitys (oikea; vasen peilataan)
const HIHNAN_LEVEYS := 0.009


static func _aine(c: Color, karheus: float, metalli := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = karheus
	m.metallic = metalli
	return m


static func malli() -> Node3D:
	var n := Node3D.new()
	n.name = "Kiikari"
	var nahka := _aine(Color(0.055, 0.052, 0.05), 0.78)
	var musta := _aine(Color(0.035, 0.035, 0.038), 0.36)
	var messinki := _aine(Color(0.62, 0.46, 0.2), 0.36, 0.55)  # maali kulunut reunoista messingille
	var kumi := _aine(Color(0.05, 0.05, 0.052), 0.9)
	var lasi := _aine(Color(0.10, 0.07, 0.20), 0.04, 0.65)
	var m := Muoto.new()
	var eteen := Vector3(0, 0, -1)
	for s: float in [-1.0, 1.0]:
		# Prismakotelo: pyöristetty laatikko okulaarin ja objektiivin akselien ympärillä
		var renkaat := []
		for q: Array in [[0.0235, 0.0235, 0.0195], [0.0225, 0.0255, 0.0225], [0.004, 0.0263, 0.0235], [-0.0165, 0.0263, 0.0235], [-0.0185, 0.0240, 0.0205]]:
			renkaat.append(Muoto.soikio(Vector3(s * 0.0425, 0, q[0]), Vector3(q[1], 0, 0), Vector3(0, q[2], 0), 28, 2.6))
		m.loft(renkaat, nahka)
		for z: float in [0.0238, -0.0188]:  # peitelevyt kotelon päissä
			m.loft([Muoto.soikio(Vector3(s * 0.0425, 0, z), Vector3(0.0247, 0, 0), Vector3(0, 0.0214, 0), 28, 2.6), Muoto.soikio(Vector3(s * 0.0425, 0, z + 0.0022 * signf(z)), Vector3(0.0240, 0, 0), Vector3(0, 0.0207, 0), 28, 2.6)], musta)
		# Objektiiviputki: tyvessä messinkireuna, nahkapinta ja musta etureunus
		var o := Vector3(s * 0.050, 0, -0.0205)
		m.sorvi(o, eteen, [Vector2(0.0, 0), Vector2(0.0215, 0), Vector2(0.0218, 0.002), Vector2(0.0212, 0.004)], messinki, 28)
		m.sorvi(o + eteen * 0.004, eteen, [Vector2(0.0205, 0), Vector2(0.0212, 0.002), Vector2(0.0207, 0.030)], nahka, 28)
		m.sorvi(o + eteen * 0.034, eteen, [Vector2(0.0207, 0), Vector2(0.0222, 0.001), Vector2(0.0224, 0.010), Vector2(0.0218, 0.012), Vector2(0.0188, 0.012), Vector2(0.0176, 0.004)], musta, 28)
		m.sorvi(o + eteen * 0.0462, eteen, [Vector2(0.0218, 0), Vector2(0.0214, 0.0006), Vector2(0.0190, 0.0006)], messinki, 28)
		m.sorvi(o + eteen * 0.0385, eteen, [Vector2(0.0180, 0), Vector2(0.0120, 0.0012), Vector2(0, 0.0017)], lasi, 24, 80.0)
		# Okulaari: messinkikierre, tarkennusrengas ja kumisuppilo
		var k := Vector3(s * 0.032, 0, 0.026)
		m.sorvi(k, Vector3(0, 0, 1), [Vector2(0.0, 0), Vector2(0.0128, 0), Vector2(0.0128, 0.008)], messinki, 24)
		m.sorvi(k + Vector3(0, 0, 0.008), Vector3(0, 0, 1), [Vector2(0.0128, 0), Vector2(0.0152, 0.001), Vector2(0.0152, 0.012), Vector2(0.0140, 0.013)], musta, 24)
		for i in 20:  # pyälletty rengas
			var a := i * TAU / 20.0
			var d := Vector3(cos(a), sin(a), 0) * 0.0152
			m.tanko(k + d + Vector3(0, 0, 0.0095), k + d + Vector3(0, 0, 0.0195), 0.0008, musta, -1.0, 5)
		m.sorvi(k + Vector3(0, 0, 0.021), Vector3(0, 0, 1), [Vector2(0.0140, 0), Vector2(0.0166, 0.002), Vector2(0.0172, 0.010), Vector2(0.0166, 0.0125), Vector2(0.0130, 0.0118), Vector2(0.0105, 0.004)], kumi, 24)
		m.sorvi(k + Vector3(0, 0, 0.024), Vector3(0, 0, 1), [Vector2(0.0108, 0), Vector2(0, 0.0008)], lasi, 20, 80.0)
		# Hihnan lenkki kotelon takalevyssä; nahkahihna kulkee siitä kantajan niskaan (hihna())
		m.jousi(Vector3(s * LENKKI.x, LENKKI.y, LENKKI.z - 0.002), Vector3(s * LENKKI.x, LENKKI.y, LENKKI.z - 0.0005), 0.0045, 0.0009, 1.0, messinki)
	# Keskiakseli, sillat ja tarkennuspyörä
	m.sorvi(Vector3(0, 0, -0.034), Vector3(0, 0, 1), [Vector2(0, 0), Vector2(0.0062, 0), Vector2(0.0066, 0.002), Vector2(0.0066, 0.060), Vector2(0, 0.060)], musta, 18)
	for z: float in [-0.024, 0.014]:
		m.loft([Muoto.soikio(Vector3(-0.024, -0.001, z), Vector3(0, 0.0065, 0), Vector3(0, 0, 0.0042), 12, 3.0), Muoto.soikio(Vector3(0, 0, z), Vector3(0, 0.0098, 0), Vector3(0, 0, 0.0048), 12, 3.0),
			Muoto.soikio(Vector3(0.024, -0.001, z), Vector3(0, 0.0065, 0), Vector3(0, 0, 0.0042), 12, 3.0)], musta)
	m.sorvi(Vector3(0, 0, 0.0262), Vector3(0, 0, 1), [Vector2(0, 0), Vector2(0.0095, 0), Vector2(0.0108, 0.001), Vector2(0.0108, 0.011), Vector2(0.0095, 0.012), Vector2(0, 0.012)], musta, 22)
	for i in 22:
		var a := i * TAU / 22.0
		var d := Vector3(cos(a), sin(a), 0) * 0.0108
		m.tanko(d + Vector3(0, 0, 0.0278), d + Vector3(0, 0, 0.0368), 0.0008, messinki if i % 11 == 0 else musta, -1.0, 5)
	for mi: MeshInstance3D in [m.solmu(n, "Runko")]:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Hihna: solmu, jonka verkko lasketaan uudelleen joka ruutu (paivita_hihna).
static func hihna() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Hihna"
	mi.mesh = ImmediateMesh.new()
	var m := _aine(Color(0.23, 0.13, 0.07), 0.7)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Nahkaremmit lenkeistä (kiikarin asento tf) niskan pisteisiin [vasen, oikea], kaikki hihnan emon kehyksessä. Roikkuu keskeltä.
static func paivita_hihna(mi: MeshInstance3D, tf: Transform3D, niska: Array) -> void:
	var im: ImmediateMesh = mi.mesh
	im.clear_surfaces()
	for i in 2:
		var a := tf * (LENKKI * Vector3(-1.0 if i == 0 else 1.0, 1, 1))
		var b: Vector3 = niska[i]
		var lahto := tf.basis.z * 0.07  # remmi lähtee kiikarista taaksepäin
		var painuma := Vector3(0, -0.06, 0)
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for k in 17:
			var u := k / 16.0
			var p := a.bezier_interpolate(a + lahto, (a + b) / 2.0 + painuma, b, u)
			var t := (a.bezier_derivative(a + lahto, (a + b) / 2.0 + painuma, b, u)).normalized()
			var sivu := t.cross(tf.basis.y).normalized()
			var n := sivu.cross(t).normalized()
			for r: float in [-0.5, 0.5]:
				im.surface_set_normal(n)
				im.surface_add_vertex(p + sivu * HIHNAN_LEVEYS * r)
		im.surface_end()


## Kiikarin näkymä: kaksi limittäistä pyöreää aukkoa, muu musta, reunassa pehmeä varjo. a = peitto 0..1, sumu = aukon oma pimeys 0..1
## (kiikarin noustessa silmille kuva on hetken musta).
static func piirra(ci: CanvasItem, sz: Vector2, a: float, sumu := 0.0) -> void:
	if a < 0.02:
		return
	if sumu > 0.0:
		ci.draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, sumu))
	var r := aukon_sade(sz)
	var c1 := Vector2(sz.x * 0.5 - r * 0.30, sz.y * 0.5)
	var c2 := Vector2(sz.x * 0.5 + r * 0.30, sz.y * 0.5)
	var yla := _aukko(c1, c2, r)
	for puoli: float in [1.0, -1.0]:
		var poly := PackedVector2Array([Vector2(0, c1.y), Vector2(0, c1.y - puoli * sz.y), Vector2(sz.x, c1.y - puoli * sz.y), Vector2(sz.x, c1.y)])
		for k in range(yla.size() - 1, -1, -1):
			poly.append(Vector2(yla[k].x, c1.y + puoli * (yla[k].y - c1.y)))
		ci.draw_colored_polygon(poly, Color(0, 0, 0, a))
	for k in 14:
		var pts := _aukko(c1, c2, r - k * 3.0)
		for q in range(pts.size() - 2, -1, -1):  # alapuolisko perään: yhtenäinen silmukka
			pts.append(Vector2(pts[q].x, 2.0 * c1.y - pts[q].y))
		ci.draw_polyline(pts, Color(0, 0, 0, a * 0.8 * pow(1.0 - k / 14.0, 1.6)), 4.0, true)


static func aukon_sade(sz: Vector2) -> float:
	return sz.y * 0.47


## Kahden limittäisen ympyrän yhteisen ääriviivan yläpuolisko vasemmalta oikealle.
static func _aukko(c1: Vector2, c2: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var raja := acos(clampf((c2.x - c1.x) * 0.5 / r, -1.0, 1.0))  # leikkauspisteen kulma keskiviivalta
	for i in 41:
		out.append(c1 + Vector2.from_angle(lerpf(PI, TAU - raja, i / 40.0)) * r)
	for i in range(1, 41):
		out.append(c2 + Vector2.from_angle(lerpf(PI + raja, TAU, i / 40.0)) * r)
	return out
