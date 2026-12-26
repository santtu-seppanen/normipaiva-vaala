extends Node3D
## Korppi: musta, sinertävä kiilto, kiilapyrstö, järeä nokka ja partasulat. Pituus 62 cm, siipiväli 1,25 m. Katsoo -Z:aan, origo jaloissa.
## tila: "maassa" (nokkii ja vilkuilee), "lento" (siivet lyövät). Käyttö: k.animoi(delta).

const Muoto := preload("res://scripts/muoto.gd")

var tila := "maassa"
var _t := 0.0
var _runko: Node3D
var _paa: Node3D
var _siivet: Array[Node3D] = []
var _karjet: Array[Node3D] = []
var _supussa: Node3D
var _nok := 0.0


static func _musta(sini := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.010, 0.011, 0.014 + 0.010 * sini)
	m.roughness = 0.50
	m.metallic_specular = 0.6
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _ready() -> void:
	_t = randf() * 10.0
	_runko = Node3D.new()
	_runko.position = Vector3(0, 0.17, 0)
	add_child(_runko)
	var hoyhen := _musta(1.0)
	var m := Muoto.new()
	var r := func(z: float, y: float, lev: float, kork: float) -> PackedVector3Array:
		return Muoto.soikio(Vector3(0, y, z), Vector3(lev, 0, 0), Vector3(0, kork, 0), 20, 2.0)
	m.loft([r.call(-0.180, 0.082, 0.040, 0.046), r.call(-0.140, 0.060, 0.056, 0.064), r.call(-0.075, 0.026, 0.070, 0.078), r.call(0.0, 0.004, 0.072, 0.076), r.call(0.080, -0.002, 0.056, 0.052), r.call(0.150, 0.000, 0.030, 0.022), r.call(0.175, 0.000, 0.018, 0.010)], hoyhen)
	# Kiilapyrstö: päällekkäiset sulat, keskimmäiset pisimmät
	for i in 9:
		var u := (i - 4) / 4.0
		var pit := 0.20 - 0.075 * absf(u)
		var a := Vector3(0.012 * u, 0.004 - 0.002 * absf(u), 0.150)
		var s := Vector3(sin(u * 0.32), -0.02, cos(u * 0.32))
		var sivu := Vector3(cos(u * 0.32), 0, -sin(u * 0.32))
		m.hila([PackedVector3Array([a - sivu * 0.008, a + sivu * 0.008]), PackedVector3Array([a + s * pit * 0.7 - sivu * 0.015, a + s * pit * 0.7 + sivu * 0.015]),
			PackedVector3Array([a + s * pit - sivu * 0.004, a + s * pit + sivu * 0.004])], hoyhen)
	m.solmu(_runko, "Ruumis")
	# Jalat
	var j := Muoto.new()
	var jalka := _musta()
	for s: float in [-1.0, 1.0]:
		j.tanko(Vector3(s * 0.030, 0.115, 0.012), Vector3(s * 0.032, 0.012, 0.0), 0.0055, jalka, 0.0045, 7)
		for k: Vector3 in [Vector3(0.0, 0.004, -0.050), Vector3(0.024, 0.004, -0.040), Vector3(-0.024, 0.004, -0.040), Vector3(0.0, 0.004, 0.034)]:
			j.tanko(Vector3(s * 0.032, 0.012, 0.0), Vector3(s * 0.032, 0, 0) + k, 0.0038, jalka, 0.0016, 6)
	j.solmu(self, "Jalat")
	# Pää ja nokka
	_paa = Node3D.new()
	_paa.position = Vector3(0, 0.085, -0.155)
	_runko.add_child(_paa)
	var p := Muoto.new()
	p.loft([r.call(0.050, -0.022, 0.046, 0.054), r.call(0.012, 0.002, 0.046, 0.053), r.call(-0.026, 0.018, 0.040, 0.043), r.call(-0.054, 0.021, 0.029, 0.031), r.call(-0.072, 0.017, 0.017, 0.020)], hoyhen)
	var nokka := _musta()
	nokka.roughness = 0.28
	p.loft([r.call(-0.066, 0.016, 0.0140, 0.0180), r.call(-0.095, 0.018, 0.0115, 0.0165), r.call(-0.122, 0.012, 0.0072, 0.0110), r.call(-0.142, 0.001, 0.0020, 0.0030)], nokka)
	for i in 26:  # partasulat: pörheä kurkku
		var u := ((i % 9) - 4.0) / 4.0
		var zz := -0.040 + 0.026 * float(i / 9)
		p.tanko(Vector3(u * 0.026, -0.010 - 0.006 * float(i / 9), zz), Vector3(u * 0.034, -0.048 - 0.008 * float(i / 9) - 0.008 * (i % 2), zz + 0.012), 0.0060, hoyhen, 0.0010, 5)
	var silma := StandardMaterial3D.new()
	silma.albedo_color = Color(0.03, 0.018, 0.012)
	silma.roughness = 0.05
	for s: float in [-1.0, 1.0]:
		p.sorvi(Vector3(s * 0.0325, 0.030, -0.046), Vector3(s, 0.1, -0.35).normalized(), [Vector2(0.0050, 0), Vector2(0.0040, 0.0022), Vector2(0, 0.0032)], silma, 12)
	p.solmu(_paa, "Paa")
	# Suppusiivet kylkiä pitkin ja erilliset lentosiivet
	_supussa = Node3D.new()
	_runko.add_child(_supussa)
	var w := Muoto.new()
	for s: float in [-1.0, 1.0]:
		for i in 7:
			var u := i / 6.0
			var a := Vector3(s * (0.066 - 0.010 * u), 0.050 - 0.055 * u, -0.095 + 0.02 * u)
			var b := Vector3(s * (0.072 - 0.004 * u), 0.030 - 0.060 * u, 0.02)
			var c := Vector3(s * (0.026 + 0.012 * u), 0.020 - 0.022 * u, 0.235 - 0.09 * u)
			w.hila([PackedVector3Array([a + Vector3(0, 0.008, 0), a - Vector3(0, 0.010, 0)]), PackedVector3Array([b + Vector3(0, 0.016, 0), b - Vector3(s * 0.002, 0.014, 0)]), PackedVector3Array([c + Vector3(0, 0.005, 0), c - Vector3(0, 0.005, 0)])], hoyhen)
	w.solmu(_supussa, "Siipi")
	for s: float in [-1.0, 1.0]:
		var tyvi := Node3D.new()
		tyvi.position = Vector3(s * 0.055, 0.045, -0.055)
		_runko.add_child(tyvi)
		var karki := Node3D.new()
		karki.position = Vector3(s * 0.26, 0, 0)
		tyvi.add_child(karki)
		var sm := Muoto.new()
		sm.hila([PackedVector3Array([Vector3(0, 0.006, -0.050), Vector3(0, 0.010, 0.02), Vector3(0, 0, 0.170)]), PackedVector3Array([Vector3(s * 0.13, 0.010, -0.070), Vector3(s * 0.13, 0.014, 0.0), Vector3(s * 0.13, 0, 0.165)]),
			PackedVector3Array([Vector3(s * 0.262, 0.006, -0.062), Vector3(s * 0.262, 0.010, 0.0), Vector3(s * 0.262, 0, 0.150)])], hoyhen)
		sm.solmu(tyvi, "Kyynarsiipi")
		var ks := Muoto.new()
		for i in 7:  # käsisulat sormina
			var u := i / 6.0
			var a := Vector3(0, 0.004, -0.058 + 0.030 * i)
			var suunta := Vector3(s * cos(0.15 + u * 1.15), 0, -0.10 + sin(0.15 + u * 1.15) * 0.95).normalized()
			var pit := 0.31 - 0.11 * u
			var sivu := suunta.cross(Vector3.UP) * 0.019
			ks.hila([PackedVector3Array([a - sivu, a + sivu]), PackedVector3Array([a + suunta * pit * 0.7 - sivu * 0.8, a + suunta * pit * 0.7 + sivu * 0.8]), PackedVector3Array([a + suunta * pit - sivu * 0.2, a + suunta * pit + sivu * 0.2])], hoyhen)
		ks.solmu(karki, "Kasisulat")
		_siivet.append(tyvi)
		_karjet.append(karki)
	animoi(0.0)


func animoi(delta: float) -> void:
	_t += delta
	var lento := tila == "lento"
	_supussa.visible = not lento
	for i in 2:
		_siivet[i].visible = lento
		var s := -1.0 if i == 0 else 1.0
		var lyo := sin(_t * 17.0)
		_siivet[i].rotation = Vector3(0.10 * cos(_t * 17.0), 0, s * (0.15 + 0.62 * lyo))
		_karjet[i].rotation = Vector3(0, 0, s * (0.55 * sin(_t * 17.0 - 1.0) - 0.05))
	(get_node("Jalat") as Node3D).visible = not lento or _t < 0.1
	if lento:
		_runko.rotation.x = 0.06
		_runko.position.y = 0.17 + 0.02 * sin(_t * 17.0 + PI)
		_paa.rotation = Vector3.ZERO
		return
	_runko.position.y = 0.17
	# Nokkii lyhyissä sarjoissa ja nostaa välillä pään
	var sarja := fposmod(_t, 4.3)
	_nok = lerpf(_nok, 1.0 if sarja < 2.1 else 0.0, 1.0 - exp(-9.0 * delta))
	var isku := maxf(0.0, sin(_t * 8.0)) * _nok
	_runko.rotation.x = -0.32 * _nok - 0.30 * isku + 0.22 * (1.0 - _nok)
	_paa.rotation = Vector3(-0.45 * _nok - 0.35 * isku, (1.0 - _nok) * 0.7 * signf(sin(_t * 1.7)) * smoothstep(0.0, 0.3, absf(sin(_t * 1.7))), 0)
