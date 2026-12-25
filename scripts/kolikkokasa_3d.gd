extends MultiMeshInstance3D
## Kolikot putoavat kaukaloon ja jäävät kasaan (pajatso_game.gd: voittokouru, vaihtokuppi ja pelaajan kämmen). Lepopaikka valitaan
## muutamasta ehdokkaasta matalimman mukaan, ja kolikko jää niiden kolikoiden päälle, joiden kanssa se menee limittäin: kasa leviää
## itsestään, eivätkä kolikot mene toistensa läpi. 2D-pelien vastine on kolikkokasa.gd.
## Käyttö: var k := Kasa.new(); parent.add_child(k); k.aseta(Rect2 (x, z), pohjan y, verkko, säde, paksuus); k.pudota(mista, viive);
## joka ruutu n = k.askel(delta) (montako laskeutui); k.tayta(n) asettaa heti n kolikkoa; k.lepo() = kasassa olevat.

const G := 9.81

var alue := Rect2()
var pohja := 0.0
var sade := 0.011
var paksuus := 0.0019
var _lepo: Array = []  # [paikka, kanta]
var _ilmassa: Array = []  # {"viive", "t", "kesto", "mista", "v", "kohde", "kanta", "pomppu"}
var _rng := RandomNumberGenerator.new()


func aseta(a: Rect2, y: float, verkko: Mesh, r: float, t: float, enint := 90) -> void:
	alue = a
	pohja = y
	sade = r
	paksuus = t
	_rng.seed = 7
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = verkko
	multimesh.instance_count = enint
	multimesh.visible_instance_count = 0


func lepo() -> int:
	return _lepo.size()


func matkalla() -> int:
	return _ilmassa.size()


## Korkeus, jolle kolikko jää kohdassa (x, z): alla olevien kolikoiden päälle.
func _korkeus(x: float, z: float) -> float:
	var y := pohja + paksuus / 2.0
	var kaikki := _lepo.map(func(l: Array) -> Vector3: return l[0]) + _ilmassa.map(func(f: Dictionary) -> Vector3: return f.kohde)
	for q: Vector3 in kaikki:
		if Vector2(q.x - x, q.z - z).length() < sade * 1.9:
			y = maxf(y, q.y + paksuus * 1.12)
	return y


func _paikka(x0: float) -> Vector3:
	var paras := Vector3(0, INF, 0)
	for i in 7:
		var x := clampf(x0 + _rng.randf_range(-1.0, 1.0) * sade * (1.0 + i * 0.9), alue.position.x + sade, maxf(alue.position.x + sade, alue.end.x - sade))
		var z := _rng.randf_range(alue.position.y + sade, maxf(alue.position.y + sade, alue.end.y - sade))
		var q := Vector3(x, _korkeus(x, z), z)
		if q.y < paras.y - paksuus * 0.5:
			paras = q
	return paras


func _kanta() -> Basis:
	return Basis(Vector3.UP, _rng.randf_range(0.0, TAU)) * (Basis(Vector3.RIGHT, PI) if _rng.randf() < 0.5 else Basis())


func pudota(mista: Vector3, viive := 0.0) -> void:
	if _lepo.size() + _ilmassa.size() >= multimesh.instance_count:
		return
	var k := _paikka(mista.x)
	var t := sqrt(maxf(2.0 * (mista.y - k.y), 0.004) / G)
	_ilmassa.append({"viive": viive, "t": 0.0, "kesto": t, "mista": mista, "kohde": k, "kanta": _kanta(), "pomppu": false, "akseli": Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)).normalized()})


func askel(delta: float) -> int:
	var osui := 0
	for i in range(_ilmassa.size() - 1, -1, -1):
		var f: Dictionary = _ilmassa[i]
		if f.viive > 0.0:
			f.viive -= delta
			continue
		f.t += delta
		if f.t < f.kesto:
			continue
		if not f.pomppu:  # ensimmäinen osuma: pieni hyppy samaan paikkaan
			f.pomppu = true
			f.t = 0.0
			f.kesto = 0.09
			osui += 1
		else:
			_lepo.append([f.kohde, f.kanta])
			_ilmassa.remove_at(i)
	_paivita()
	return osui


func _paivita() -> void:
	var n := 0
	for l: Array in _lepo:
		multimesh.set_instance_transform(n, Transform3D(l[1], l[0]))
		n += 1
	for f: Dictionary in _ilmassa:
		if f.viive > 0.0:
			continue
		var u: float = clampf(f.t / f.kesto, 0.0, 1.0)
		var q: Vector3
		var kulma: float
		if f.pomppu:
			q = f.kohde + Vector3(0, 0.006 * 4.0 * u * (1.0 - u), 0)
			kulma = 0.45 * (1.0 - u)
		else:
			q = (f.mista as Vector3).lerp(f.kohde, u)
			q.y = lerpf(f.mista.y, f.kohde.y, u * u)
			kulma = lerpf(7.0, 0.45, u)
		multimesh.set_instance_transform(n, Transform3D(Basis(f.akseli, kulma) * (f.kanta as Basis), q))
		n += 1
	multimesh.visible_instance_count = n


## Kolikot pois kasan päältä (n kappaletta); ilmassa olevat ensin loppuun.
func poista(n: int) -> void:
	while n > 0 and not _ilmassa.is_empty() and _lepo.is_empty():
		_ilmassa.pop_back()
		n -= 1
	_lepo.sort_custom(func(a: Array, b: Array) -> bool: return a[0].y < b[0].y)
	for i in n:
		if not _lepo.is_empty():
			_lepo.pop_back()
	_paivita()


## Tasan n kolikkoa levossa heti.
func tayta(n: int) -> void:
	n = clampi(n, 0, multimesh.instance_count)
	if _lepo.size() > n:
		poista(_lepo.size() - n)
	while _lepo.size() < n:
		_lepo.append([_paikka(alue.get_center().x), _kanta()])
	_paivita()
