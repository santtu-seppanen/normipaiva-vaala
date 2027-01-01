extends RefCounted
## Vaalan ja Kajaanin talojen räystäät (vaala.gd, kajaani.gd): räystäs- ja otsalaudat, aluslaudoitus, vesikourut, syöksytorvet
## mutkineen, nurkkalaudat ja tasakaton reunapelti. Osat kerätään ruuduittain yhteen verkkoon (Erat), joten koko naapurusto on
## yksi piirtokutsu, ja näkyvyysetäisyys jättää kaukaiset osat pois. Talossa on noin 150-250 kolmiota. Mitat lasketaan samoista
## luvuista kuin katto (_gable: räystäs laskee katon kulmassa seinän yläreunasta).

const B := preload("res://scripts/build.gd")
const Verkot := preload("res://scripts/verkot.gd")
const KOURU := Color(0.62, 0.63, 0.65)
const VALKO := Color(0.92, 0.92, 0.89)
const KATE := Color(0.27, 0.27, 0.28, B.PINTA_HUOPA)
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


const PUUN_KULMA := 1.43  # tan 55°: jyrkempi laserharja on katon yläpuolinen puun latva (oikeat harjakatot ovat enintään n. 50°)


## Laserista mitattu harjan nousu (m). Jos kulma on mahdoton, harja on mitattu puusta: tilalle tavallinen 30° katto. lev = leveys harjaa vastaan.
static func laserharja(nousu: float, lev: float) -> float:
	return nousu if nousu < lev / 2.0 * PUUN_KULMA else lev / 2.0 * 0.577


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
	var siipi: bool = obb.get("siipi", false)  # -x-pää on rungon katon sisällä: siinä ei ole räystästä eikä otsalautaa
	var paadyt: Array = [1.0] if siipi else [-1.0, 1.0]
	for sg: float in [-1.0, 1.0]:
		_raystas(bt, xf * Transform3D(Basis(), Vector3(ov / 2.0 if siipi else 0.0, 0, 0)), hx - (ov / 2.0 if siipi else 0.0), ye, sg, hy, ov, lasku, lista, alus, kourut)
		if not auma:
			for sx: float in paadyt:  # otsalauta lappeen päässä ja sen alla aluslaudat
				var bs := Basis(Vector3.RIGHT, sg * kulma)
				var keski := Vector3(sx * (hx + 0.016), (ye + y + nousu) / 2.0, sg * hy / 2.0)
				_l(bt, xf, Vector3(0.032, 0.21, lape), keski + bs.y * 0.09, lista, bs)
				_alus(bt, xf, Vector2(ov, lape), Vector3(sx * (ex + ov / 2.0), keski.y, keski.z) - bs.y * 0.05, alus, bs)
		if kourut:
			var paat: Array = [1.0] if siipi else ([-1.0, 1.0] if ex > 6.0 else [sg])
			for sx: float in paat:
				_syoksy(bt, xf, Vector3(sx * (ex - 0.2), ye, sg * (hy + 0.05)), Vector3(sx * (ex - 0.2), y - 0.55, sg * (ey + 0.075)), maa, pohja)
	if auma:
		var xz := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO)
		for sg: float in paadyt:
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


## Kulmatalon (L, T, U) katto osina: jakaa pohjan suorakaiteiksi. Palauttaa kattolaatikot {center, size, angle, ax, ay} kuten _obb:
## ensin runko (harja obb.ax:n suuntaan), sitten siivet (harja rungosta poispäin, "siipi": true, "nousu": osuus rungon noususta).
## Suorakaide palautuu sellaisenaan. Alle KUISTI m:n syvennys jää rungon katon alle (alakatto() tekee siihen katon alapinnan).
## Tyhjä lista: pohja ei jakaudu suorakaiteiksi (vino tai pyöreä talo).
const KUISTI := 2.4


static func siivet(pts: PackedVector2Array, obb: Dictionary, auma := false, syvyys := 0) -> Array:
	var c: Vector2 = obb.center
	var ax: Vector2 = obb.ax
	var ay: Vector2 = obb.ay
	var ala := 0.0
	var us: Array = []
	var vs: Array = []
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		ala += (a - c).cross(b - c) / 2.0  # keskipisteestä: kartan koordinaateilla 32-bittinen cross heittää useita neliömetrejä
		us.append((a - c).dot(ax))
		vs.append((a - c).dot(ay))
	ala = absf(ala)
	us = _portaat(us)
	vs = _portaat(vs)
	var nu := us.size() - 1
	var nv := vs.size() - 1
	if nu < 1 or nv < 1 or nu * nv > 200:
		return []
	var on := {}  # ruutu -> 1 taloa, 2 kuistin syvennystä
	var pohja := 0.0
	for i in nu:
		for j in nv:
			if Geometry2D.is_point_in_polygon(c + ax * (us[i] + us[i + 1]) / 2.0 + ay * (vs[j] + vs[j + 1]) / 2.0, pts):
				on[Vector2i(i, j)] = 1
				pohja += (us[i + 1] - us[i]) * (vs[j + 1] - vs[j])
	if absf(pohja - ala) > ala * 0.10:
		return []
	# Matala syvennys rungon katon alle: tyhjä ruutujono, jonka syvyys seinästä pohjan laatikon reunaan on alle KUISTI.
	for i in nu:
		for j in nv:
			if on.has(Vector2i(i, j)):
				continue
			for s: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var k := Vector2i(i, j)
				var ruudut: Array = []
				while k.x >= 0 and k.y >= 0 and k.x < nu and k.y < nv and on.get(k, 0) != 1:
					ruudut.append(k)
					k += s
				if k.x >= 0 and k.y >= 0 and k.x < nu and k.y < nv:
					continue  # tähän suuntaan ei pääse ulos
				k = Vector2i(i, j) - s
				while k.x >= 0 and k.y >= 0 and k.x < nu and k.y < nv and on.get(k, 0) != 1:
					ruudut.append(k)
					k -= s
				var syv := 0.0
				for r: Vector2i in ruudut:
					syv += (us[r.x + 1] - us[r.x]) if s.x != 0 else (vs[r.y + 1] - vs[r.y])
				if syv < KUISTI and k.x >= 0 and k.y >= 0 and k.x < nu and k.y < nv:
					on[Vector2i(i, j)] = 2
					break
	var out: Array = []
	var katettu := {}
	var runko := Rect2()
	while out.size() < 8:
		var paras := Rect2i()
		var uusi := 0.0
		var koko := 0.0
		for i0 in nu:
			for j0 in nv:
				var j_max := nv
				for i1 in range(i0, nu):
					var j1 := j0
					while j1 < j_max and on.has(Vector2i(i1, j1)):
						j1 += 1
					j_max = j1
					if j_max == j0:
						break
					var kaikki := 0.0
					var lisa := 0.0
					for i in range(i0, i1 + 1):
						for j in range(j0, j_max):
							var m: float = (us[i + 1] - us[i]) * (vs[j + 1] - vs[j])
							kaikki += m
							if not katettu.has(Vector2i(i, j)) and on[Vector2i(i, j)] == 1:
								lisa += m
					if lisa > uusi + 0.05 or (lisa > uusi - 0.05 and kaikki < koko - 0.05):
						uusi = lisa
						koko = kaikki
						paras = Rect2i(i0, j0, i1 - i0 + 1, j_max - j0)
		if uusi < 3.0:
			break
		for i in range(paras.position.x, paras.end.x):
			for j in range(paras.position.y, paras.end.y):
				katettu[Vector2i(i, j)] = true
		var r := Rect2(us[paras.position.x], vs[paras.position.y], us[paras.end.x] - us[paras.position.x], vs[paras.end.y] - vs[paras.position.y])
		if out.is_empty():
			runko = r
			out.append(_osa(obb, r, Vector2.RIGHT, false))
			continue
		out.append(_siipi(obb, r, runko, auma))
	# Vinossa oleva lisärakennus ei asetu rungon ruudukkoon: runko erikseen ja loput palat omaan suuntaansa.
	var auki := 0.0
	for p: PackedVector2Array in avoimet(pts, out):
		auki += absf(pinta_ala(p))
	if auki > ala * 0.12 and syvyys < 2 and out.size() > 1:
		var osat: Array = [out[0]]
		for p: PackedVector2Array in avoimet(pts, [out[0]]):
			if absf(pinta_ala(p)) < 12.0:
				continue
			var omat := siivet(p, suunnattu(p), auma, syvyys + 1)
			for o: Dictionary in omat:
				o.nousu = minf(float(o.nousu) * float(omat[0].size.y) / runko.size.y, 0.97)
				o.lisa = true
				osat.append(o)
		return osat
	return out


## Suunnattu laatikko pisimmän sivun mukaan (kuten vaala.gd _obb).
static func suunnattu(pts: PackedVector2Array) -> Dictionary:
	var e := Vector2.ZERO
	for i in pts.size():
		var d := pts[(i + 1) % pts.size()] - pts[i]
		if d.length_squared() > e.length_squared():
			e = d
	var ax := e.normalized()
	var ay := ax.orthogonal()
	var mn := Vector2(INF, INF)
	var mx := -mn
	for p in pts:
		var q := Vector2((p - pts[0]).dot(ax), (p - pts[0]).dot(ay))
		mn = mn.min(q)
		mx = mx.max(q)
	var k := (mn + mx) / 2.0
	return {"center": pts[0] + ax * k.x + ay * k.y, "size": mx - mn, "angle": ax.angle(), "ax": ax, "ay": ay}


## Lajitellut koordinaatit, alle 0,5 m:n välit yhdistetty.
static func _portaat(v: Array) -> Array:
	v.sort()
	var out: Array = [v[0]]
	for x: float in v:
		if x - float(out[-1]) > 0.5:
			out.append(x)
	out[-1] = maxf(out[-1], v[-1])
	return out


static func _osa(obb: Dictionary, r: Rect2, suunta: Vector2, siipi: bool) -> Dictionary:
	var ax: Vector2 = obb.ax
	var ay: Vector2 = obb.ay
	var m := r.get_center()
	var x := ax * suunta.x + ay * suunta.y
	return {"center": (obb.center as Vector2) + ax * m.x + ay * m.y, "size": r.size if suunta.y == 0.0 else Vector2(r.size.y, r.size.x),
		"angle": x.angle(), "ax": x, "ay": x.orthogonal(), "siipi": siipi, "nousu": 1.0}


## Siipi rungon kyljessä: harja rungosta poispäin. Sisäpää jatkuu rungon katon sisään siihen, missä lappeet kohtaavat. Limittäin oleva
## siipi (osa siitä on rungon vieressä, ei kyljessä) saa koko pituutensa ja molemmat päädyt ("lisa": true), muuten vierusta jää auki.
static func _siipi(obb: Dictionary, r: Rect2, runko: Rect2, auma: bool) -> Dictionary:
	var d := r.get_center() - runko.get_center()
	var ulkona := Vector2(maxf(r.end.x - runko.end.x, runko.position.x - r.position.x), maxf(r.end.y - runko.end.y, runko.position.y - r.position.y))
	var puoli := runko.size.y / 2.0
	if ulkona.y >= ulkona.x:  # rungon pitkällä sivulla
		var s := signf(d.y)
		var nousu := minf(r.size.x / runko.size.y, 0.97)
		var sisa := runko.get_center().y + s * puoli * (1.0 - nousu)
		var ulko := r.end.y if s > 0.0 else r.position.y
		if ulkona.x > 0.3 and absf(ulko - sisa) < r.size.y - 0.3:
			return _lisaosa(obb, r, Vector2(0, s), nousu)
		var o := _osa(obb, Rect2(r.position.x, minf(sisa, ulko), r.size.x, absf(ulko - sisa)), Vector2(0, s), true)
		o.nousu = nousu
		return o
	var s2 := signf(d.x)
	var nousu2 := minf(r.size.y / runko.size.y, 0.97)
	var sisa2 := (runko.end.x if s2 > 0.0 else runko.position.x) - s2 * (puoli * nousu2 if auma else 0.3)
	var ulko2 := r.end.x if s2 > 0.0 else r.position.x
	if ulkona.y > 0.3 and absf(ulko2 - sisa2) < r.size.x - 0.3:
		return _lisaosa(obb, r, Vector2(s2, 0), nousu2)
	var o2 := _osa(obb, Rect2(minf(sisa2, ulko2), r.position.y, absf(ulko2 - sisa2), r.size.y), Vector2(s2, 0), true)
	o2.nousu = nousu2
	return o2


static func _lisaosa(obb: Dictionary, r: Rect2, suunta: Vector2, nousu: float) -> Dictionary:
	var o := _osa(obb, r, suunta, false)
	o.nousu = nousu
	o.lisa = true
	return o


## Pohjan osat, joita kattolaatikot eivät peitä (vinot nurkat, pienet kulmat): monikulmiot.
static func avoimet(pts: PackedVector2Array, osat: Array) -> Array:
	var auki: Array = [pts]
	for o: Dictionary in osat:
		var a: Vector2 = (o.ax as Vector2) * o.size.x / 2.0
		var b: Vector2 = (o.ay as Vector2) * o.size.y / 2.0
		var k: Vector2 = o.center
		var laatikko := PackedVector2Array([k - a - b, k + a - b, k + a + b, k - a + b])
		var uudet: Array = []
		for p: PackedVector2Array in auki:
			uudet.append_array(Geometry2D.clip_polygons(p, laatikko))
		auki = uudet
	return auki.filter(func(p: PackedVector2Array) -> bool: return absf(pinta_ala(p)) > 0.15)


## Etumerkillinen ala (m²). Lasketaan ensimmäisestä pisteestä: kartan koordinaateilla 32-bittinen cross heittää useita neliömetrejä.
static func pinta_ala(p: PackedVector2Array) -> float:
	var ala := 0.0
	for i in p.size():
		ala += (p[i] - p[0]).cross(p[(i + 1) % p.size()] - p[0]) / 2.0
	return ala


## Katon tasainen alapinta seinän yläreunan korkeudella y siihen, missä kattolaatikko ulottuu pohjan yli (kuistin syvennys): muuten
## alhaalta näkyisi yksipuolisen katon läpi taivaalle.
static func alakatto(bt: B.Batch, obb: Dictionary, pts: PackedVector2Array, y: float, vari: Color) -> void:
	var c: Vector2 = obb.center
	var a: Vector2 = (obb.ax as Vector2) * obb.size.x / 2.0
	var b: Vector2 = (obb.ay as Vector2) * obb.size.y / 2.0
	for p: PackedVector2Array in Geometry2D.clip_polygons(PackedVector2Array([c - a - b, c + a - b, c + a + b, c - a + b]), pts):
		var ala := 0.0
		var keha := 0.0
		for i in p.size():
			var q := p[(i + 1) % p.size()]
			ala += (p[i] - c).cross(q - c) / 2.0
			keha += p[i].distance_to(q)
		if absf(ala) < 0.4 or absf(ala) < keha * 0.12 or Geometry2D.is_polygon_clockwise(p) != Geometry2D.is_polygon_clockwise(PackedVector2Array([c - a - b, c + a - b, c + a + b, c - a + b])):
			continue  # kapea suikale tai reikä
		_levy(bt, p, y, vari, Vector3.DOWN)


## Vaakasuora monikulmio korkeudella y, etupuoli suuntaan n (ylös tai alas).
static func _levy(bt: B.Batch, p: PackedVector2Array, y: float, vari: Color, n: Vector3) -> void:
	var t := Geometry2D.triangulate_polygon(p)
	if t.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Verkot.vari(vari))
	st.set_uv(Vector2.ZERO)
	st.set_normal(n)
	for i in range(0, t.size(), 3):
		var k: Array = [t[i], t[i + 1], t[i + 2]]
		if (p[k[1]] - p[k[0]]).cross(p[k[2]] - p[k[0]]) * n.y < 0.0:
			k.reverse()
		for m: int in k:
			st.add_vertex(Vector3(p[m].x, y, p[m].y))
	st.index()
	bt.add_verkko(Verkot.valmis(st), Transform3D())


## Kattolaatikot talolle: siivet() tai pelkkä pohjan laatikko, ja syvennyksiin katon alapinta. suora = kuvan mukaan tehty talo, jonka
## katto on tarkoituksella yksi laatikko.
static func katot(bt: B.Batch, pts: PackedVector2Array, obb: Dictionary, y: float, lista: Color, auma := false, suora := false) -> Array:
	var osat: Array = [] if suora or pts.is_empty() else siivet(pts, obb, auma)
	if osat.is_empty():
		osat = [obb]
	for o: Dictionary in osat:
		if not pts.is_empty():
			o.pts = pts
			alakatto(bt, o, pts, y - 0.02, lista.darkened(0.16))
	if not suora and not pts.is_empty():  # mitä laatikot eivät peitä, saa tasakaton: muuten ylhäältä näkyisi talon sisään
		for p: PackedVector2Array in avoimet(pts, osat):
			_levy(bt, p, y, KATE, Vector3.UP)
	return osat
