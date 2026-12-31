extends RefCounted
## Vaalan ja Kajaanin talojen räystäät (vaala.gd, kajaani.gd): räystäs- ja otsalaudat, aluslaudoitus, vesikourut, syöksytorvet
## mutkineen, nurkkalaudat ja tasakaton reunapelti. Osat kerätään ruuduittain yhteen verkkoon (Erat), joten koko naapurusto on
## yksi piirtokutsu, ja näkyvyysetäisyys jättää kaukaiset osat pois. Talossa on noin 150-250 kolmiota. Mitat lasketaan samoista
## luvuista kuin katto (_gable: räystäs laskee katon kulmassa seinän yläreunasta).

const B := preload("res://scripts/build.gd")
const KOURU := Color(0.62, 0.63, 0.65)
const VALKO := Color(0.92, 0.92, 0.89)
const RUUTU := 140.0
const NAKYY := 230.0


## Ruutu (RUUTU m) -> B.Batch. valmis() tekee solmut; ruudun solmu on ruudun keskellä, josta näkyvyysetäisyys lasketaan.
class Erat:
	var _e := {}

	func era(p: Vector2) -> B.Batch:
		var k := Vector2i(floori(p.x / RUUTU), floori(p.y / RUUTU))
		if not _e.has(k):
			_e[k] = B.Batch.new()
		return _e[k]

	func valmis(isa: Node3D) -> void:
		for k: Vector2i in _e:
			var bt: B.Batch = _e[k]
			if bt.is_empty():
				continue
			var o := Vector3((k.x + 0.5) * RUUTU, 0, (k.y + 0.5) * RUUTU)
			for op: Array in bt._ops:
				op[1] = (op[1] as Transform3D).translated(-o)
			var mi := MeshInstance3D.new()
			mi.name = "Raystaat_%d_%d" % [k.x, k.y]
			mi.mesh = bt.commit()
			mi.material_override = B.talo_mat()
			mi.position = o
			mi.visibility_range_end = NAKYY + RUUTU * 0.7
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # ohuet listat eivät heitä omaa varjoa: lappeen varjo riittää
			isa.add_child(mi)
		_e.clear()


static func _l(bt: B.Batch, xf: Transform3D, koko: Vector3, p: Vector3, vari: Color, bs := Basis()) -> void:
	bt.add(B.boxm(koko), xf * Transform3D(bs, p), vari)


## Alaspäin katsova pinta (aluslaudoitus): keskikohta, leveys x:n ja syvyys z:n suunnassa, kallistus x- tai z-akselin ympäri.
static func _alus(bt: B.Batch, xf: Transform3D, koko: Vector2, p: Vector3, vari: Color, bs: Basis) -> void:
	var q := QuadMesh.new()
	q.size = koko
	bt.add(q, xf * Transform3D(bs * Basis(Vector3.RIGHT, PI / 2.0), p), vari)


## Harja- tai aumakaton räystäät. c, ax, ay, koko = rungon laatikko (harja ax:n suuntaan), y = seinän yläreuna, nousu harjalle, ov =
## räystään ulottuma, maa = func(x, z) -> maan korkeus. pohja = talon pohjapiirros: syöksytorvi vain, kun nurkka on oikeasti seinässä.
static func harja(bt: B.Batch, obb: Dictionary, y: float, nousu: float, ov: float, auma: bool, lista: Color, kourut: bool, maa: Callable, pohja: PackedVector2Array, suora := false) -> void:
	var c: Vector2 = obb.center
	var ax: Vector2 = obb.ax
	var ex: float = obb.size.x / 2.0
	var ey: float = obb.size.y / 2.0
	var hx := ex + ov
	var hy := ey + ov
	var x3 := Vector3(ax.x, 0, ax.y)
	var xf := Transform3D(Basis(x3, Vector3.UP, x3.cross(Vector3.UP)), Vector3(c.x, 0, c.y))
	var lasku := 0.0 if suora else nousu / maxf(ey, 0.5) * ov  # suora: räystään reuna on seinän yläreunan korkeudella (vaala.gd _hip_roof)
	var ye := y - lasku
	var kulma := atan2(nousu + lasku, hy)
	var alus := lista.darkened(0.16)
	var lape := Vector2(hy, nousu + lasku).length()
	for sg: float in [-1.0, 1.0]:
		_raystas(bt, xf, hx, ye, sg, hy, ov, lasku, lista, alus, kourut)
		if not auma:
			for sx: float in [-1.0, 1.0]:  # otsalauta lappeen päässä ja sen alla aluslaudat
				var bs := Basis(Vector3.RIGHT, sg * kulma)
				var keski := Vector3(sx * (hx + 0.016), (ye + y + nousu) / 2.0, sg * hy / 2.0)
				_l(bt, xf, Vector3(0.032, 0.21, lape), keski + bs.y * 0.09, lista, bs)
				_alus(bt, xf, Vector2(ov, lape), Vector3(sx * (ex + ov / 2.0), keski.y, keski.z) - bs.y * 0.05, alus, bs)
		if kourut:
			var paat: Array = [-1.0, 1.0] if ex > 6.0 else [sg]
			for sx: float in paat:
				_syoksy(bt, xf, Vector3(sx * (ex - 0.2), ye, sg * (hy + 0.05)), Vector3(sx * (ex - 0.2), y - 0.55, sg * (ey + 0.075)), maa, pohja)
	if auma:
		var xz := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO)
		for sg: float in [-1.0, 1.0]:
			_raystas(bt, xf * xz, hy, ye, sg, hx, ov, lasku, lista, alus, kourut)


## Yksi räystäs: räystäslauta, kouru ja aluslaudat. pit = puolikas pituus, ulos = räystään etäisyys keskeltä z:n suunnassa.
static func _raystas(bt: B.Batch, xf: Transform3D, pit: float, ye: float, sg: float, ulos: float, ov: float, lasku: float, lista: Color, alus: Color, kouru: bool) -> void:
	_l(bt, xf, Vector3(pit * 2.0, 0.17, 0.03), Vector3(0, ye - 0.06, sg * (ulos - 0.02)), lista)
	if kouru:
		_l(bt, xf, Vector3(pit * 2.0 - 0.06, 0.085, 0.115), Vector3(0, ye - 0.035, sg * (ulos + 0.055)), KOURU)
	var k := atan2(lasku, ov)
	_alus(bt, xf, Vector2(pit * 2.0, Vector2(ov, lasku).length()), Vector3(0, ye + lasku / 2.0 - 0.05, sg * (ulos - ov / 2.0)), alus, Basis(Vector3.RIGHT, sg * k))


## Syöksytorvi: mutka kourusta seinälle ja suora osa maahan.
static func _syoksy(bt: B.Batch, xf: Transform3D, kourusta: Vector3, seinalle: Vector3, maa: Callable, pohja: PackedVector2Array) -> void:
	var w := xf * seinalle
	if not pohja.is_empty():
		var p := Vector2(w.x, w.z)
		var d := INF
		for i in pohja.size():
			d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, pohja[i], pohja[(i + 1) % pohja.size()])))
		if d > 0.3:
			return
	var ala: float = float(maa.call(w.x, w.z)) + 0.18
	if seinalle.y - ala < 0.8:
		return
	var m := kourusta - seinalle
	_l(bt, xf, Vector3(0.075, m.length() + 0.04, 0.075), seinalle + m / 2.0, KOURU, Basis(Vector3.RIGHT, atan2(m.z, m.y)))
	_l(bt, xf, Vector3(0.075, seinalle.y - ala, 0.075), Vector3(seinalle.x, (seinalle.y + ala) / 2.0, seinalle.z), KOURU)


## Nurkkalaudat puutalon ulkokulmiin: pystylauta kummallekin seinälle, 25 mm seinän pinnasta.
static func nurkat(bt: B.Batch, pohja: PackedVector2Array, y0: float, y1: float, vari: Color) -> void:
	var n := pohja.size()
	if n > 14 or y1 - y0 < 0.6:
		return
	for i in n:
		var a := pohja[(i - 1 + n) % n]
		var b := pohja[i]
		var d := pohja[(i + 1) % n]
		var u := (b - a).normalized()
		var v := (d - b).normalized()
		if a.distance_to(b) < 0.9 or b.distance_to(d) < 0.9 or absf(u.dot(v)) > 0.25:
			continue
		if Geometry2D.is_point_in_polygon(b + (u - v) * 0.1, pohja):
			continue  # sisänurkka
		var x3 := Vector3(u.x, 0, u.y)
		var p := b - (u - v) * 0.045
		bt.add(B.boxm(Vector3(0.14, y1 - y0, 0.14)), Transform3D(Basis(x3, Vector3.UP, x3.cross(Vector3.UP)), Vector3(p.x, (y0 + y1) / 2.0, p.y)), vari)


## Tasakaton reunapelti kaiteen päällä: tippanokka ulkoreunassa. y = kaiteen yläpinta.
static func reunapelti(bt: B.Batch, pohja: PackedVector2Array, y: float, vari: Color) -> void:
	for i in pohja.size():
		var a := pohja[i]
		var b := pohja[(i + 1) % pohja.size()]
		var l := a.distance_to(b)
		if l < 0.3:
			continue
		var u := (b - a) / l
		var x3 := Vector3(u.x, 0, u.y)
		bt.add(B.boxm(Vector3(l + 0.24, 0.13, 0.30)), Transform3D(Basis(x3, Vector3.UP, x3.cross(Vector3.UP)), Vector3((a.x + b.x) / 2.0, y - 0.02, (a.y + b.y) / 2.0)), vari)
