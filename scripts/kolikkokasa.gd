extends RefCounted
## Kolikot voittokourussa (pajatso ja hedelmäpeli): putoava kolikko pyörii, kimpoaa kourun pohjasta ja asettuu kasaan.
## Kasa kasvaa voiton mukaan, joten iso voitto näyttää isolta ilman erillistä tehostetta.
## Käyttö: osuma() kolikon osuessa kouruun, askel(delta) joka ruudulla, piirra(ci) kourun päälle, maara(n) kun kolikoita otetaan pois.

const MG := preload("res://scripts/mg_draw.gd")
const G := 1500.0
const PAKSUUS := 4.0  # litteänä makaavan kolikon paksuus ruudulla

var kouru := Rect2()   # pohja = alareuna; pelin pitää ajan tasalla (ikkunan koko muuttuu)
var sade := 11.0
var _pomput: Array = []  # [paikka kourun vasemmasta alakulmasta, nopeus, kulma, kulmanopeus, pomppuja]
var _lepo: Array = []    # [sarake, kerros, siirtymä, kallistus]
var _korkeus: PackedInt32Array = []


func _sarakkeita() -> int:
	return maxi(3, int((kouru.size.x - sade * 2.0) / (sade * 1.5)))


## Kolikko osui kourun tasolle paikassa p (samat koordinaatit kuin kouru) nopeudella v.
func osuma(p: Vector2, v: Vector2) -> void:
	var x := clampf(p.x - kouru.position.x, sade, kouru.size.x - sade)
	_pomput.append([Vector2(x, 0.0), Vector2(v.x * 0.5 + randf_range(-70, 70), -minf(absf(v.y) * 0.32, 260.0)), randf() * TAU, randf_range(9, 16), 0])


func maara(n: int) -> void:
	while _lepo.size() + _pomput.size() > n and not _lepo.is_empty():
		var ylin := 0
		for i in _lepo.size():
			if _lepo[i][1] >= _lepo[ylin][1]:
				ylin = i
		_korkeus[_lepo[ylin][0]] -= 1
		_lepo.remove_at(ylin)


func askel(delta: float) -> void:
	var n := _sarakkeita()
	if _korkeus.size() != n:
		_korkeus.resize(n)
	for i in range(_pomput.size() - 1, -1, -1):
		var c: Array = _pomput[i]
		c[1].y += G * delta
		c[0] += c[1] * delta
		c[2] += c[3] * delta
		if c[0].x < sade or c[0].x > kouru.size.x - sade:
			c[0].x = clampf(c[0].x, sade, kouru.size.x - sade)
			c[1].x *= -0.5
		var s := _sarake(c[0].x)
		if c[1].y > 0.0 and c[0].y >= -_korkeus[s] * PAKSUUS:
			c[4] += 1
			if c[4] >= 3 or absf(c[1].y) < 90.0:
				_pomput.remove_at(i)
				_asetu(s)
			else:
				c[0].y = -_korkeus[s] * PAKSUUS
				c[1] = Vector2(c[1].x * 0.6 + randf_range(-25, 25), -c[1].y * 0.42)


func _sarake(x: float) -> int:
	return clampi(int((x - sade) / maxf(kouru.size.x - sade * 2.0, 1.0) * _korkeus.size()), 0, _korkeus.size() - 1)


## Kolikko valuu matalampaan naapuriin, joten kasa on loiva keko eikä torni.
func _asetu(s: int) -> void:
	for k in _korkeus.size():
		var alin := s
		for o: int in [s - 1, s + 1]:
			if o >= 0 and o < _korkeus.size() and _korkeus[o] < _korkeus[alin] - 1:
				alin = o
		if alin == s:
			break
		s = alin
	_lepo.append([s, _korkeus[s], randf_range(-0.35, 0.35), randf_range(-0.09, 0.09)])
	_korkeus[s] += 1


func piirra(ci: CanvasItem) -> void:
	var pohja := kouru.position + Vector2(0, kouru.size.y)
	var jarj := _lepo.duplicate()
	jarj.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	for c: Array in jarj:
		var x: float = sade + (c[0] + 0.5 + c[2]) / maxf(_korkeus.size(), 1) * (kouru.size.x - sade * 2.0)
		kolikko(ci, pohja + Vector2(x, -c[1] * PAKSUUS - PAKSUUS), sade, 0.34, c[3])
	for c: Array in _pomput:
		kolikko(ci, pohja + c[0] + Vector2(0, -sade * 0.6), sade, sin(c[2]), c[2] * 0.2)


## Markan kolikko: litteys -1..1 (1 = kasvot katsojaan, 0 = syrjällään), reuna, sisäkehä, leijonan tilalla "1" ja kiilto.
static func kolikko(ci: CanvasItem, c: Vector2, r: float, litteys: float, kallistus := 0.0) -> void:
	var l := maxf(absf(litteys), 0.12)
	var paksu := r * 0.26 * sqrt(maxf(0.0, 1.0 - l * l))
	var ulko := _soikio(c, r, l, kallistus)
	var ala := _soikio(c + Vector2(0, paksu), r, l, kallistus)
	ci.draw_colored_polygon(_kasva(ala, c + Vector2(0, paksu), 1.12), MG.OUTLINE)
	ci.draw_colored_polygon(ala, Color(0.5, 0.36, 0.1))
	ci.draw_colored_polygon(ulko, Color(0.98, 0.84, 0.42))
	ci.draw_colored_polygon(_kasva(ulko, c, 0.8), Color(0.82, 0.62, 0.2))
	ci.draw_colored_polygon(_kasva(ulko, c + Vector2(0, -0.04 * r), 0.72), Color(0.93, 0.76, 0.32))
	if l > 0.5:
		ci.draw_line(c + Vector2(0, -r * 0.38 * l), c + Vector2(0, r * 0.36 * l), Color(0.6, 0.42, 0.1), maxf(1.5, r * 0.2))
	ci.draw_polyline(ulko.slice(9, 14), Color(1, 1, 0.9, 0.9), maxf(1.0, r * 0.13))


static func _soikio(c: Vector2, r: float, l: float, kallistus: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for j in 18:
		var a := TAU * j / 18.0
		pts.append(c + Vector2(cos(a) * r, sin(a) * r * l).rotated(kallistus))
	return pts


static func _kasva(p: PackedVector2Array, c: Vector2, k: float) -> PackedVector2Array:
	var u := PackedVector2Array()
	for q in p:
		u.append(c + (q - c) * k)
	return u
