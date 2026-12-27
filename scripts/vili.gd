extends "res://scripts/traffic_car.gd"
## Vili, Neittävän kylän villikko, Kaisuan isännän poika ja Santun pikkuveli: takatukka, farkkuliivi ja itse viritetty krossimopo. Ajaa Neittävän nimettyjä teitä
## (setup_graph, sama tieverkko kuin kartalla), keulii, savuttaa ja pysähtyy joskus juttelemaan. Puhe ja paikalle tulo:
## rikos/vili.gd. Solmu on top_level: tieverkko ja sijainti maailman koordinaateissa.

const Kyltit := preload("res://scripts/kyltit.gd")
const Mopo := preload("res://scripts/mopo.gd")
const MopoMalli := preload("res://scripts/mopo_malli.gd")
const Mokki := preload("res://scripts/mokki.gd")

const LOOK_VILI := {
	"shirt": Color(0.36, 0.48, 0.66), "pants": Color(0.09, 0.09, 0.11), "shoes": Color(0.92, 0.92, 0.9), "shoe": "lenkkari",
	"hair": "Hair_Long", "hair_color": Color(0.66, 0.5, 0.26), "height": 1.78, "bulk": -0.2, "skin": Color(1.0, 0.85, 0.74), "cap": "",
}
const MAALI := Color(0.95, 0.36, 0.04)
const VAUHTI := 17.5  # m/s, 63 km/h: paperit on viidenkympin
const TIET := ["Neittäväntie", "Nuojuankoskentie", "Kaisuantie", "Keskimmäisentie", "Taka-Salmisentie", "Etu-Salmisentie", "Salmisentie",
	"Mökkiperäntie", "Uutelanperäntie", "Keisarintie", "Romanontie"]
const NAKYY := 260.0  # tätä kauempana hahmoa ja mopoa ei piirretä eikä asentoa lasketa

var kuski: Node3D
var matka := 0.0  # m pysähtymiskohtaan
var seis := false  # pysähtyy juttelemaan (rikos/vili.gd)
var _malli_n: Node3D
var _pyorat: Array[Node3D] = []
var _keula := 0.0  # keulimisen kulma, rad
var _keula_t := 0.0
var _keula_cd := 12.0
var _kallistus := 0.0
var _yaw0 := 0.0
var _savu: CPUParticles3D
var _hanta: Node3D


func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 0
	collision_mask = 0
	top_level = true
	add_to_group(GROUP)
	name = "Vili"
	cruise = VAUHTI
	lane = 1.5
	_malli_n = Node3D.new()
	add_child(_malli_n)
	_pyorat = Mopo.build_model(_malli_n, "krossi", MAALI, {"peilit": false})
	kuski = Mopo.make_rider(_malli_n, LOOK_VILI, "krossi")
	_viritykset()
	_engine = Moottori.silmukka(self, "mopo", 1.0)
	_engine.set_meta("saato", 1.22)  # iso pytty ja avoin putki: kireämpi ääni
	Mopo.pose_rider(kuski)


## Viritykset: avoin kromiputki pystyyn, ketunhäntä antennissa ja lätkä, jossa lukee VILI.
func _viritykset() -> void:
	var kromi := Color(0.82, 0.83, 0.86)
	B.tube(_malli_n, Vector3(0.13, 0.34, -0.12), Vector3(0.19, 0.42, 0.42), 0.024, kromi)
	B.tube(_malli_n, Vector3(0.19, 0.42, 0.42), Vector3(0.21, 0.72, 0.92), 0.042, kromi)
	B.tube(_malli_n, Vector3(0.21, 0.72, 0.92), Vector3(0.212, 0.75, 0.97), 0.03, Color(0.07, 0.07, 0.08))
	_savu = CPUParticles3D.new()
	_savu.amount = 26
	_savu.lifetime = 1.3
	_savu.local_coords = false
	_savu.position = Vector3(0.212, 0.76, 0.99)
	_savu.direction = Vector3(0, 0.5, 1)
	_savu.spread = 14.0
	_savu.initial_velocity_min = 0.6
	_savu.initial_velocity_max = 1.4
	_savu.gravity = Vector3(0, 0.5, 0)
	_savu.scale_amount_min = 0.5
	_savu.scale_amount_max = 1.5
	var q := QuadMesh.new()
	q.size = Vector2(0.3, 0.3)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.62, 0.65, 0.74, 0.22)  # kaksitahtiöljyn sininen
	sm.albedo_texture = _pehmea()
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.billboard_keep_scale = true
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = sm
	_savu.mesh = q
	_malli_n.add_child(_savu)
	# Antenni takalokarissa, päässä ketunhäntä: neljä kapenevaa palaa, valkoinen pää.
	B.tube(_malli_n, Vector3(-0.1, 0.8, 0.82), Vector3(-0.12, 1.75, 0.95), 0.005, Color(0.15, 0.15, 0.16))
	_hanta = Node3D.new()
	_hanta.position = Vector3(-0.12, 1.74, 0.95)
	_malli_n.add_child(_hanta)
	for p: Array in [[0.02, 0.045, 0.1, 0.05], [0.045, 0.062, 0.14, 0.17], [0.062, 0.05, 0.13, 0.305], [0.05, 0.004, 0.13, 0.435]]:
		B.mesh(_hanta, B.cyl(p[0], p[1], p[2], 10), Vector3(0, -float(p[3]), 0),
			Color(0.8, 0.36, 0.1) if p[3] < 0.4 else Color(0.95, 0.92, 0.86))
	# Maitotonkka hihnoilla satulan perällä: Vili kuskaa Korpi-Kallen pontikkaa (vain koriste ja puhetta, rikos/vili.gd).
	var pelti := Color(0.66, 0.67, 0.69)
	B.mesh(_malli_n, B.boxm(Vector3(0.24, 0.02, 0.26)), Vector3(0, 0.92, 0.8), Color(0.12, 0.12, 0.13))
	B.mesh(_malli_n, B.cyl(0.115, 0.115, 0.24, 18), Vector3(0, 1.05, 0.8), pelti)
	B.mesh(_malli_n, B.cyl(0.065, 0.113, 0.07, 18), Vector3(0, 1.205, 0.8), pelti)
	B.mesh(_malli_n, B.cyl(0.075, 0.07, 0.05, 18), Vector3(0, 1.262, 0.8), pelti.darkened(0.12))
	for y: float in [0.99, 1.1]:
		B.mesh(_malli_n, B.cyl(0.118, 0.118, 0.018, 18), Vector3(0, y, 0.8), Color(0.15, 0.13, 0.1))
	var kilpi := B.sign_plate(_malli_n, "VILI", Color(0.98, 0.84, 0.1), Color(0.08, 0.06, 0.05), 0.13)
	Kyltit.skaalaa(kilpi, 0.62)
	kilpi.position = Vector3(0, 0.66, 0.99)


static func _pehmea() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 32
	t.height = 32
	return t


## Neittävän nimetyt tiet solmuiksi (kuten kajaani.gd _build_traffic): sama piste kahdella tiellä = risteys, ja tien pää, joka
## jää toisen tien viereen, liitetään siihen. karttaan = mökin kartan piste maailman koordinaatteihin.
static func tieverkko(maailma: Node3D) -> Array:
	var idx := {}
	var solmut: Array[Vector3] = []
	var naapurit: Array = []
	var nopea: Array = []
	var paat: Array[int] = []
	for r: Dictionary in Mokki.map_data().roads:
		if not r.name in TIET:
			continue
		var ed := -1
		var ed_p := Vector2.INF
		var pts: PackedVector2Array = r.pts
		for i in pts.size():
			var m := Mokki.to_map2(pts[i])
			# Vain pelissä oikeasti olevat tiet: kartassa on teitä, joita ei ole rakennettu (ajokoodi metsää tai peltoa).
			if Mokki.real_sd(m) > -12.0 or maailma.wet(m.x, m.y, 0.25) or not _tiella(maailma, m):
				if ed >= 0:
					paat.append(ed)
				ed = -1
				continue
			var jono: Array[Vector2] = []
			if ed >= 0 and ed_p.distance_to(m) > 20.0:
				var n := int(ed_p.distance_to(m) / 20.0)
				for t in range(1, n + 1):
					jono.append(ed_p.lerp(m, float(t) / (n + 1)))
			jono.append(m)
			for q in jono:
				var kk := Vector2i(roundi(q.x * 2.0), roundi(q.y * 2.0))
				if not idx.has(kk):
					idx[kk] = solmut.size()
					solmut.append(maailma.to_global(Vector3(q.x, maailma.h(q.x, q.y), q.y)))
					naapurit.append([])
					nopea.append(r.type in ["tertiary", "unclassified"])
				var id: int = idx[kk]
				if ed >= 0 and ed != id and not id in naapurit[ed]:
					naapurit[ed].append(id)
					naapurit[id].append(ed)
				elif ed < 0:
					paat.append(id)
				ed = id
			ed_p = m
		if ed >= 0:
			paat.append(ed)
	for a in paat:  # liittymä, jossa tiellä ei ole yhteistä pistettä
		if naapurit[a].size() != 1:
			continue
		var paras := -1
		var pd := 14.0
		for b in solmut.size():
			var d := solmut[a].distance_to(solmut[b])
			if b != a and not b in naapurit[a] and d < pd and not naapurit[a].any(func(c: int) -> bool: return b in naapurit[c]):
				pd = d
				paras = b
		if paras >= 0:
			naapurit[a].append(paras)
			naapurit[paras].append(a)
	# Suurin yhtenäinen osa.
	var osa: Array = []
	var nahty := {}
	for s in solmut.size():
		if nahty.has(s):
			continue
		var pino := [s]
		var o: Array = []
		nahty[s] = true
		while not pino.is_empty():
			var v: int = pino.pop_back()
			o.append(v)
			for w: int in naapurit[v]:
				if not nahty.has(w):
					nahty[w] = true
					pino.append(w)
		if o.size() > osa.size():
			osa = o
	var uusi := {}
	for i in osa.size():
		uusi[osa[i]] = i
	var us: Array[Vector3] = []
	var un: Array = []
	var uf: Array = []
	for v: int in osa:
		us.append(solmut[v])
		un.append(naapurit[v].map(func(w: int) -> int: return uusi[w]))
		uf.append(nopea[v])
	return [us, un, uf]


static func _tiella(maailma: Node3D, m: Vector2) -> bool:
	return maailma.drive_code(Vector3(m.x, 0, m.y)) in [maailma.ROAD, maailma.SHOULDER, maailma.YARD]


func lahin_solmu(p: Vector3) -> int:
	var paras := 0
	for i in _nodes.size():
		if _nodes[i].distance_squared_to(p) < _nodes[paras].distance_squared_to(p):
			paras = i
	return paras


func keuli(sek := 2.6) -> void:
	_keula_t = sek
	_keula_cd = randf_range(14.0, 30.0)


func vauhti() -> float:
	return _speed


func _physics_process(delta: float) -> void:
	cruise = VAUHTI
	if seis:  # rullaa pelaajan kohdalle ja pysähtyy siihen
		cruise = minf(VAUHTI, sqrt(8.0 * matka)) if matka > 0.6 else 0.0
	super(delta)
	var kam := get_viewport().get_camera_3d()
	var lahella := kam != null and kam.global_position.distance_to(global_position) < NAKYY
	_malli_n.visible = lahella
	_savu.emitting = lahella
	if not lahella:
		return
	# Keuliminen suoralla vauhdissa: etupyörä nousee taka-akselin ympäri.
	_keula_cd -= delta
	var kaarre := wrapf(rotation.y - _yaw0, -PI, PI) / maxf(delta, 0.001)
	_yaw0 = rotation.y
	if _keula_cd <= 0.0 and _speed > 9.0 and absf(kaarre) < 0.15:
		keuli()
	_keula_t = maxf(_keula_t - delta, 0.0)
	var ylos := _keula_t > 0.0 and _speed > 4.0
	_keula = lerpf(_keula, 0.55 + 0.06 * sin(_keula_t * 5.0) if ylos else 0.0, 1.0 - exp(-(4.0 if ylos else 6.0) * delta))
	_kallistus = lerpf(_kallistus, clampf(kaarre * _speed * 0.05, -0.45, 0.45), 1.0 - exp(-5.0 * delta))
	var kanta := Basis(Vector3.BACK, _kallistus) * Basis(Vector3.RIGHT, _keula)
	var napa := MopoMalli.TAKA
	_malli_n.transform = Transform3D(kanta, napa - Basis(Vector3.RIGHT, _keula) * napa)
	for k in _pyorat.size():
		if k == 1 or _keula < 0.05:
			_pyorat[k].rotation.x -= _speed * delta / 0.3
	MopoMalli.kaanna(_malli_n, clampf(atan(1.18 * kaarre / maxf(_speed, 3.0)), -0.36, 0.36))
	_hanta.rotation.x = lerpf(_hanta.rotation.x, -clampf(_speed * 0.085, 0.0, 1.35) + 0.12 * sin(Time.get_ticks_msec() * 0.012), 1.0 - exp(-6.0 * delta))
	Mopo.pose_rider(kuski)
