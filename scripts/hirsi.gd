extends RefCounted
## Pyöröhirsi savusaunan seiniin (mokki.gd _build_savusauna) ja tervaukseen (terva_game.gd): 20-kulmainen vaippa, jonka säde
## vaihtelee hieman hirren matkalla (veistetty, ei sorvattu), ja päissä oma pinta vuosirenkaineen. Hirren akseli on verkon +Y
## kuten build.gd:n sylinterissä, joten sama paikka ja kierto käy molemmille. Kuviot ja terva: shaders/hirsi.gdshader.

const B := preload("res://scripts/build.gd")

const R := 0.09  # hirren säde (m)
const JAKO := 0.17  # hirsien väli pystyssä: alempi uppoaa ylemmän varaukseen 1 cm
const PYKALIA := 20  # vaipan kulmia
const VALI := 0.16  # poikkileikkausten väli hirren suuntaan (m)
const KUPERUUS := 0.0025  # säteen vaihtelu (m, +-)
const NURKKA := 0.25  # hirsi jatkuu nurkan yli seinän keskilinjasta (pitkänurkka)
const SIVU_PITUUS := 2.9 + 2.0 * NURKKA  # savusaunan sivuseinän hirsi (mokki.gd SAUNA_SIZE.y)


## Sivuseinän hirret [[y, säde, siemen], ...]: puoli jakoa päätyseinää ylempänä, joten nurkassa ne limittyvät (salvos). Alin on ohut.
static func sivuhirret(korkeus: float, siemen: int) -> Array:
	var v: Array = [[0.07, 0.075, siemen]]
	var y := 0.14 + JAKO / 2.0
	while y < korkeus:
		v.append([y, R, siemen + v.size()])
		y += JAKO
	return v


## Säteen poikkeama kohdassa a (m hirren alusta) hirrelle siemen: sama kaava verkolle ja harjan osumalle.
static func sade(a: float, siemen: int, r := R) -> float:
	var s := float(siemen) * 1.7
	return r + KUPERUUS * (0.6 * sin(a * 2.3 + s) + 0.4 * sin(a * 5.1 + s * 2.1))


## Hirren verkko. kartta(p) = kohta terva-kartalla (0..1) verkon pisteelle p, tai tyhjä (ei kartalla).
static func verkko(pituus: float, siemen: int, r := R, kartta := Callable()) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen * 7919 + 13
	var savy := rng.randf()
	var arpa := rng.randf()
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	var n := maxi(1, ceili(pituus / VALI))
	for i in n + 1:
		var a := pituus * i / n
		var q := sade(a, siemen, r)
		for k in PYKALIA + 1:
			var u := TAU * k / PYKALIA
			var ulos := Vector3(cos(u), 0, sin(u))
			pts.append(ulos * q + Vector3(0, a - pituus / 2.0, 0))
			nrm.append(ulos)
			uv.append(Vector2(a, float(k) / PYKALIA))
			col.append(Color(1.0, savy, arpa))
			if i < n and k < PYKALIA:
				var j := i * (PYKALIA + 1) + k
				idx.append_array([j, j + PYKALIA + 2, j + PYKALIA + 1, j, j + 1, j + PYKALIA + 2])  # etupuoli myötäpäivään
	for paa: int in [0, n]:
		var ylos := Vector3(0, 1.0 if paa == n else -1.0, 0)
		var alku := pts.size()
		pts.append(Vector3(0, pituus * paa / n - pituus / 2.0, 0))
		for k in PYKALIA + 1:
			pts.append(pts[paa * (PYKALIA + 1) + k])
			if k < PYKALIA:
				idx.append_array([alku, alku + 1 + k, alku + 2 + k] if paa == n else [alku, alku + 2 + k, alku + 1 + k])
		for k in PYKALIA + 2:
			nrm.append(ylos)
			uv.append(Vector2.ZERO)
			col.append(Color(0.0, savy, arpa))
	for p in pts:
		uv2.append(kartta.call(p) if kartta.is_valid() else Vector2(-1, -1))
	var osat := []
	osat.resize(Mesh.ARRAY_MAX)
	osat[Mesh.ARRAY_VERTEX] = pts
	osat[Mesh.ARRAY_NORMAL] = nrm
	osat[Mesh.ARRAY_TEX_UV] = uv
	osat[Mesh.ARRAY_TEX_UV2] = uv2
	osat[Mesh.ARRAY_COLOR] = col
	osat[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, osat)
	return m


## Hirsi solmuna: sama merkitys paikalla ja kierrolla (asteina) kuin B.mesh(B.cyl(...)).
static func hirsi(parent: Node3D, pituus: float, paikka: Vector3, kierto: Vector3, siemen: int, r := R, kartta := Callable()) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = verkko(pituus, siemen, r, kartta)
	mi.material_override = B.shader_mat("res://shaders/hirsi.gdshader")
	mi.position = paikka
	mi.rotation_degrees = kierto
	parent.add_child(mi)
	return mi
