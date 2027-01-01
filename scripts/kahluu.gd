extends RefCounted
## Kahluuraja jalan kulkijalle (on_foot.gd): vyötäröä syvemmälle ei pääse. Järvien pohja on kartoissa tasaisesti 1,2 m pinnan alla,
## joten ilman rajaa pohjaa pitkin sai kävellä loputtomasti. Rajalla hahmo pysähtyy tai liukuu rannan suuntaan, laiturin reunalta
## ei astuta syvään, ja syvään hypännyt palaa kuivalle. Kajaanissa joen virta pysäyttää jo rannassa (kajaani.gd _vedessa).

signal raja  # kahlattiin vyötärölle asti
signal putosi  # syvään pudonnut nostettiin kuivalle

const SYVIN := 0.95  # vettä jaloista vyötärölle (hahmo 1,8 m)
const PUDONNUT := 1.0  # tätä syvemmällä seisova on pudonnut syvään (laiturilta tai hypäten)
const UPOKSISSA_S := 0.6
const HIDASTUS := 0.55  # vyötäröä myöten vedessä kävely hidastuu näin paljon
const ETEEN := [0.35, 0.7]  # m: syvyys luetaan hahmon edestä; yksi syvä kohta (lautojen rako) ei pysäytä
const KULMAT := [0.0, 40.0, -40.0, 75.0, -75.0]  # rajalla liu'utaan rannan suuntaan

var k: CharacterBody3D
var pinta_fn: Callable  # globaali paikka -> vedenpinnan y, -INF = ei vettä
var syvyys := 0.0  # vettä jaloista ylöspäin (m), kuivalla 0
var _upoksissa := 0.0
var _kuivat: Array[Vector3] = []  # viimeisimmät kuivat paikat, uusin viimeisenä
var _raja_ms := -100000


func _init(kulkija: CharacterBody3D, pinta: Callable) -> void:
	k = kulkija
	pinta_fn = pinta


## Joka fysiikkaruudussa ennen liikettä: syvyys, kuiva paikka muistiin ja syvään pudonneen nosto. true = siirrettiin kuivalle.
func paivita(delta: float) -> bool:
	var p := k.global_position
	syvyys = maxf(float(pinta_fn.call(p)) - p.y, 0.0)
	if syvyys < 0.1:
		_upoksissa = 0.0
		if k.is_on_floor() and (_kuivat.is_empty() or _kuivat[-1].distance_to(p) > 0.7):
			_kuivat.append(p)
			if _kuivat.size() > 3:
				_kuivat.pop_front()
		return false
	if syvyys < PUDONNUT:
		_upoksissa = 0.0
		return false
	if _upoksissa == 0.0:
		Sfx.play("molskahdus", -3.0)
	_upoksissa += delta
	if _upoksissa < UPOKSISSA_S:
		return false
	_upoksissa = 0.0
	k.global_position = _kuiva(p)
	k.velocity = Vector3.ZERO
	syvyys = 0.0
	putosi.emit()
	return true


## Vauhdin kerroin vedessä.
func hidastus() -> float:
	return 1.0 - HIDASTUS * clampf(syvyys / SYVIN, 0.0, 1.0)


## Vaakanopeus rajattuna: syvemmälle kuin vyötärölle ei mennä, vaan liu'utaan rannan suuntaan tai pysähdytään.
func rajaa(v: Vector3) -> Vector3:
	var suunta := Vector3(v.x, 0, v.z)
	var nopeus := suunta.length()
	if nopeus < 0.05:
		return v
	suunta /= nopeus
	for aste: float in KULMAT:
		var d := suunta.rotated(Vector3.UP, deg_to_rad(aste))
		if _sopii(d):
			if aste == 0.0:
				return v
			_ilmoita()
			var u := d * nopeus * cos(deg_to_rad(aste))
			return Vector3(u.x, v.y, u.z)
	_ilmoita()
	return Vector3(0, v.y, 0)


func _ilmoita() -> void:
	if syvyys > 0.3 and Time.get_ticks_msec() - _raja_ms > 6000:
		_raja_ms = Time.get_ticks_msec()
		raja.emit()


func _sopii(d: Vector3) -> bool:
	for m: float in ETEEN:
		var s := _syvyys_kohdassa(k.global_position + d * m, 0.6)
		if s <= maxf(SYVIN, syvyys - 0.01):  # jo liian syvällä saa kulkea matalampaan
			return true
	return false


## Veden syvyys kohdassa: pinnasta siihen, mille jalka osuisi (pohja, laituri, silta, vene). Ei mitään alla: ei rajaa.
func _syvyys_kohdassa(p: Vector3, ylhaalta: float) -> float:
	var pinta: float = pinta_fn.call(p)
	if pinta == -INF:
		return 0.0
	var alku := Vector3(p.x, maxf(k.global_position.y, pinta) + ylhaalta, p.z) if k.global_position.y < pinta else p + Vector3.UP * ylhaalta
	var q := PhysicsRayQueryParameters3D.create(alku, alku + Vector3.DOWN * 12.0, k.collision_mask, [k.get_rid()])
	var osuma := k.get_world_3d().direct_space_state.intersect_ray(q)
	return pinta - (osuma.position as Vector3).y if not osuma.is_empty() else 0.0


## Kuiva paikka: edellinen muistettu (laiturin reunaa kauempana), muuten lähin kuiva kohta ympäriltä.
func _kuiva(p: Vector3) -> Vector3:
	for i in range(maxi(_kuivat.size() - 2, 0), _kuivat.size()):
		if _kuivat[i].distance_to(p) < 12.0:
			return _kuivat[i] + Vector3.UP * 0.1
	for r in range(1, 50):
		for s in 20:
			var q := p + Vector3(cos(TAU * s / 20.0), 0, sin(TAU * s / 20.0)) * float(r) * 1.5
			var maa := PhysicsRayQueryParameters3D.create(q + Vector3.UP * 6.0, q + Vector3.DOWN * 6.0, k.collision_mask, [k.get_rid()])
			var osuma := k.get_world_3d().direct_space_state.intersect_ray(maa)
			if not osuma.is_empty() and float(pinta_fn.call(q)) - (osuma.position as Vector3).y < 0.1:
				return (osuma.position as Vector3) + Vector3.UP * 0.2
	return p
