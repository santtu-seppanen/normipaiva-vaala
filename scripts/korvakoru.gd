extends Node3D
## Korvakoru, joka roikkuu ja heilahtaa (looks.gd add_glam): origo on korvanlehden reiässä, koru lapsena sen alla. Heiluri: korun
## painopiste kulkee maailmassa vaimennettuna painovoiman mukaan ja pysyy varren päässä reiästä. Kulma pään alaspäin-suunnasta
## rajataan: ulospäin ja eteen tai taakse RAJA, kaulaa kohti vain KAULAAN, ettei koru painu ihoon, kun pää kallistuu.

const VAIMENNUS := 6.0  # 1/s: heilahdus rauhoittuu noin puolessa sekunnissa (rengas hankaa reiän reunaan)
const PAINO := 9.8
const RAJA := deg_to_rad(30.0)  # suurin heilahdus pään suhteen mihin tahansa suuntaan
const KAULAAN := deg_to_rad(5.0)
const HYPPY := 0.4  # reikä siirtyi ruudussa tätä enemmän (m): hahmo siirrettiin, heiluri aloittaa levosta

var puoli := 1.0  # +1 = hahmon oikea korva (+X)
var varsi := 0.026  # painopisteen etäisyys reiästä (m)
var _p := Vector3.INF  # painopiste maailmassa
var _v := Vector3.ZERO
var _reika := Vector3.INF
var _lepo := Basis.IDENTITY  # korun lepokanta kiinnityksen kehyksessä


func alusta() -> void:
	_lepo = transform.basis


func _process(delta: float) -> void:
	if not is_visible_in_tree() or delta <= 0.0:
		return
	var kanta: Basis = (get_parent() as Node3D).global_basis * _lepo
	var k := kanta.get_scale().y
	var pituus := varsi * k
	var o := global_position
	if _reika == Vector3.INF or o.distance_to(_reika) > HYPPY:
		_p = o + Vector3.DOWN * pituus
		_v = Vector3.ZERO
	_reika = o
	var askel := minf(delta, 0.1) / 4.0
	for i in 4:
		_v += Vector3.DOWN * PAINO * askel
		_v *= exp(-VAIMENNUS * askel)
		var uusi := o + (_p + _v * askel - o).normalized() * pituus
		_v = (uusi - _p) / askel
		_p = uusi
	var s := (kanta.orthonormalized().inverse() * (_p - o)).normalized()  # suunta pään kehyksessä (lepo: alas)
	var ulos := clampf(atan2(s.x * puoli, -s.y), -KAULAAN, RAJA)
	var eteen := clampf(atan2(s.z, -s.y), -RAJA, RAJA)
	var sivu := Vector2(tan(ulos) * puoli, tan(eteen)).limit_length(tan(RAJA))  # vino heilahdus samaan rajaan
	var suunta := Vector3(sivu.x, -1.0, sivu.y).normalized()
	basis = _lepo * Basis(Quaternion(Vector3.DOWN, suunta))
	var rajattu := o + kanta.orthonormalized() * suunta * pituus
	if rajattu.distance_squared_to(_p) > 1e-10:
		_p = rajattu  # koru nojaa kaulaan tai rajaan: ei vauhtia rajan läpi
		_v *= 0.5
