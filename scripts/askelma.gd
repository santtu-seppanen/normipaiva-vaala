extends RefCounted
## Matalan reunan yli astuminen (reunakivi, laatta, kynnys). Kapseli (säde 0,3 m, floor_max 45°) nousee itse vain noin
## 9 cm:n pystyreunan; korkeampi on sille seinä. Pelitesti 24.12.2026: Pitkän Tanelin terassi (18 cm) ja Linnansillan
## jalkakäytävä (15 cm) pysäyttivät kävelijän päätarinan reitillä, ja vain hyppy vei yli.

const KORKEUS := 0.2  # m, korkein reuna, jonka yli astutaan (portaan nousu)
const ETEEN := 0.12  # m, kuinka pitkälle reunan päälle kapseli siirtyy
const MIN_NY := 0.71  # pinnan normaalin y reunan päällä: jyrkempi on seinä


## Kutsutaan move_and_slide():n jälkeen, kun kappale on lattialla ja osui seinään. liike = haluttu vaakanopeus. Siirtää
## kappaleen reunan päälle ja palauttaa nousun metreinä (0 = ei matalaa reunaa edessä).
static func astu(b: CharacterBody3D, liike: Vector3) -> float:
	var suunta := Vector3(liike.x, 0, liike.z)
	if suunta.length() < 0.1:
		return 0.0
	var eteen := suunta.normalized() * ETEEN
	var t := b.global_transform
	if not b.test_move(t, eteen):
		return 0.0  # mikään ei ole tiellä
	var ylos := Vector3.UP * (KORKEUS + 0.02)
	if b.test_move(t, ylos) or b.test_move(t.translated(ylos), eteen):
		return 0.0  # katto tai seinä, ei reuna
	var osuma := KinematicCollision3D.new()
	var t2 := t.translated(ylos + eteen)
	if not b.test_move(t2, -ylos, osuma) or osuma.get_normal().y < MIN_NY:
		return 0.0
	var uusi := t2.origin + osuma.get_travel()
	var nousu := uusi.y - t.origin.y
	if nousu < 0.02:
		return 0.0
	b.global_position = uusi
	return nousu
