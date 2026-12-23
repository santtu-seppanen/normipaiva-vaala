extends RefCounted
## Verkon pinnan piirto sen UV-avaruuteen: jokaiselle tekselille lasketaan kolmion sisään interpoloitu lepoasennon piste
## ja kutsutaan funktiota sillä. Käyttö: meikin maski ihon UV-avaruudessa (meikki.gd). Tulos ei riipu verkon tiheydestä.


## Piirtää kuvaan img pinnan (vs, uv, ix). arvo(p: Vector3) -> Color tai null (teksseli jätetään). muunnos vie pisteet
## haluttuun avaruuteen ennen kutsua. yli = kuinka paljon kolmion reunan yli piirretään (barysentrinen): reunan yli
## piirretty arvo ei korvaa toisen kolmion sisältä piirrettyä, joten UV-saaren reunalle ei jää tyhjää teksseliä, jonka
## lineaarinen suodatus sekoittaisi mukaan. tila = kuvan kokoinen tavutaulu (0 tyhjä, 1 reunan yli, 2 sisältä); sama taulu
## usealle pinnalle, kun ne piirretään samaan kuvaan.
static func piirra(img: Image, tila: PackedByteArray, vs: PackedVector3Array, uv: PackedVector2Array, ix: PackedInt32Array, arvo: Callable,
		muunnos := Transform3D(), yli := 0.5) -> PackedByteArray:
	var w := img.get_width()
	var h := img.get_height()
	if tila.size() != w * h:
		tila = PackedByteArray()
		tila.resize(w * h)
	if uv.size() != vs.size() or ix.is_empty():
		return tila
	var koko := Vector2(w, h)
	for t in range(0, ix.size(), 3):
		var p0 := uv[ix[t]] * koko
		var p1 := uv[ix[t + 1]] * koko
		var p2 := uv[ix[t + 2]] * koko
		var ala := (p1 - p0).cross(p2 - p0)
		if absf(ala) < 1e-7:
			continue
		var q0 := muunnos * vs[ix[t]]
		var q1 := muunnos * vs[ix[t + 1]]
		var q2 := muunnos * vs[ix[t + 2]]
		for y in range(maxi(0, floori(minf(p0.y, minf(p1.y, p2.y))) - 1), mini(h - 1, ceili(maxf(p0.y, maxf(p1.y, p2.y))) + 1) + 1):
			for x in range(maxi(0, floori(minf(p0.x, minf(p1.x, p2.x))) - 1), mini(w - 1, ceili(maxf(p0.x, maxf(p1.x, p2.x))) + 1) + 1):
				var q := Vector2(x + 0.5, y + 0.5)
				var b0 := (p1 - q).cross(p2 - q) / ala
				var b1 := (p2 - q).cross(p0 - q) / ala
				var b2 := 1.0 - b0 - b1
				var pienin := minf(b0, minf(b1, b2))
				if pienin < -yli:
					continue
				var laji := 2 if pienin >= 0.0 else 1
				var k := y * w + x
				if tila[k] > laji or (tila[k] == 2 and laji == 2):
					continue  # sisältä piirretty jää; reunan yli piirretty ei korvaa mitään jo piirrettyä parempaa
				var c: Variant = arvo.call(q0 * b0 + q1 * b1 + q2 * b2)
				if c == null:
					continue
				img.set_pixel(x, y, c)
				tila[k] = laji
	return tila
