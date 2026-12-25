extends RefCounted
## Oikeiden ketjujen ja yritysten merkit 90-luvun asussa (docs/kyltit.md, Esikuvat). Merkit on piirretty itse vuosikertomusten ja Wikipedian
## logoista mitattuihin paikkoihin; kuvatiedostoja ei ole kopioitu. Ruutu = merkin korkeuden kymmenesosa, x oikealle, y alas.

const Kyltit := preload("res://scripts/kyltit.gd")

const S_SINI := Color(0.08, 0.38, 0.75)
const OP_ORANSSI := Color(0.97, 0.52, 0.10)
const TAP_VIHREA := Color(0.0, 0.50, 0.16)
const ENSO_VIHREA := Color(0.03, 0.40, 0.24)
const RAY_PUNA := Color(0.90, 0.05, 0.22)
const ANT_PUNA := Color(0.90, 0.09, 0.11)
const ANT_TURKOOSI := Color(0.02, 0.55, 0.50)
const VEIK_PUNA := Color(0.88, 0.05, 0.32)
const VEIK_SINI := Color(0.01, 0.58, 0.88)
const ALKO_PUNA := Color(0.62, 0.0, 0.10)
const ALKO_KELTA := Color(1.0, 0.70, 0.15)
const MUSTA := Color(0.05, 0.05, 0.06)
const VALKO := Color(0.97, 0.97, 0.96)

## Merkin leveys ruutuina (korkeus aina 10).
const LEVEYS := {"s-market": 50.85, "op": 10.0, "tapiola": 13.4, "tapiola_vaaka": 40.0, "enso": 47.0, "ray": 7.1, "anttila": 63.8, "anttila_a": 10.0,
	"veikkaus": 8.0, "veikkaus_vaaka": 46.0, "apila": 10.2, "vr": 26.1, "alko": 28.1, "k-rauta": 100.0, "k": 10.0}
## Kyltin teksti (testien ja kylttikuvien nimi).
const NIMI := {"s-market": "S-MARKET", "op": "OP", "tapiola": "TAPIOLA", "tapiola_vaaka": "TAPIOLA", "enso": "ENSO", "ray": "RAY", "anttila": "ANTTILA",
	"anttila_a": "A", "veikkaus": "VEIKKAUS", "veikkaus_vaaka": "VEIKKAUS", "apila": "RAY", "vr": "VR", "alko": "ALKO", "k-rauta": "K-RAUTA", "k": "K"}


## Piirtoalusta: kerää monikulmiot väreittäin ja tekee niistä yhden verkon väriä ja tasoa kohden.
class Alusta:
	var n: Node3D
	var k: float  # metriä ruudussa
	var keski: Vector2
	var omat: Array[ShaderMaterial] = []
	var pinnat: Array  # valomainoksen pinnat (hehku yöllä) tai tyhjä
	var porras: float  # tasojen korkeusero: riittävä myös kaukana origosta (sijainti pyöristyy 1–2 mm:iin)
	var syv: float  # kohokirjainten syvyys (seinän pinnasta alimpaan tasoon)
	var kasat := {}

	func _init(solmu: Node3D, kork: float, leveys: float, valot: Array, syvyys: float) -> void:
		n = solmu
		k = kork / 10.0
		keski = Vector2(leveys / 2.0, 5.0)
		pinnat = valot
		porras = clampf(kork * 0.012, 0.004, 0.012)
		syv = syvyys

	func muoto(p: PackedVector2Array, vari: Color, taso := 1) -> void:
		var q := PackedVector2Array()
		for v in p:
			q.append(Vector2(v.x - keski.x, keski.y - v.y) * k)
		var ala := 0.0
		for i in q.size():
			ala += q[i].cross(q[(i + 1) % q.size()])
		if ala < 0.0:
			q.reverse()
		var avain := [vari, taso]
		if not kasat.has(avain):
			kasat[avain] = []
		kasat[avain].append(q)

	func ympyra(c: Vector2, r: float, vari: Color, taso := 1) -> void:
		var p := PackedVector2Array()
		for i in 48:
			p.append(c + Vector2.from_angle(TAU * i / 48.0) * r)
		muoto(p, vari, taso)

	## Viiva polkua pitkin: pyöreät tai suorat päät, kulmat ulkoa pyöreät.
	func viiva(p: PackedVector2Array, lev: float, vari: Color, taso := 1, pyorea := true) -> void:
		var iso := PackedVector2Array()  # kaarien tarkkuus on kiinteä mitta: pienestä polusta tulisi kulmikas
		for v in p:
			iso.append(v * 200.0)
		for m: PackedVector2Array in Geometry2D.offset_polyline(iso, lev * 100.0, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND if pyorea else Geometry2D.END_BUTT):
			if Geometry2D.is_polygon_clockwise(m):
				continue
			var q := PackedVector2Array()
			for v in m:
				if q.is_empty() or q[q.size() - 1].distance_to(v / 200.0) > 0.04:
					q.append(v / 200.0)
			muoto(q, vari, taso)

	## Teksti laatikkoon (ruutuina): kirjaimet venytetään täsmälleen leveyteen ja korkeuteen. kallistus = x-siirto korkeutta kohti.
	func teksti(t: String, f: Font, box: Rect2, vari: Color, taso := 1, kallistus := 0.0) -> void:
		var tm := TextMesh.new()
		tm.text = t
		tm.font = f
		tm.font_size = 64
		tm.pixel_size = 0.01
		tm.curve_step = 0.6
		tm.depth = 1.0
		var bb := tm.get_aabb()
		var sy := box.size.y * k / bb.size.y
		var sx := (box.size.x - kallistus * box.size.y) * k / bb.size.x
		var z := syv + porras * taso
		var c := box.get_center()
		var o := Vector3((c.x - keski.x) * k, (keski.y - c.y) * k, z / 2.0)
		var bas := Basis(Vector3(sx, 0, 0), Vector3(kallistus * sy, sy, 0), Vector3(0, 0, z))
		var am := ArrayMesh.new()
		for si in tm.get_surface_count():  # levyn pinnan UV:t varjostimelle (kyltti.gdshader): TextMeshin omilla teksti luettaisiin levyn reunaksi
			var arr := tm.surface_get_arrays(si)
			var pv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nv: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var uv := PackedVector2Array()
			var uv2 := PackedVector2Array()
			for i in pv.size():
				pv[i] = o + bas * (pv[i] - bb.get_center())
				uv.append(Vector2(pv[i].x, pv[i].y))
				uv2.append(Vector2(1.0 if nv[i].z > 0.5 else 0.0, 0.0))
			var ulos := []
			ulos.resize(Mesh.ARRAY_MAX)
			ulos[Mesh.ARRAY_VERTEX] = pv
			ulos[Mesh.ARRAY_NORMAL] = nv
			ulos[Mesh.ARRAY_TANGENT] = arr[Mesh.ARRAY_TANGENT]
			ulos[Mesh.ARRAY_TEX_UV] = uv
			ulos[Mesh.ARRAY_TEX_UV2] = uv2
			ulos[Mesh.ARRAY_INDEX] = arr[Mesh.ARRAY_INDEX]
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ulos)
		var mi := MeshInstance3D.new()
		mi.mesh = am
		mi.material_override = _pinta(vari, Vector2(keski.x * 2.0, 10.0) * k)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)

	func _pinta(vari: Color, koko: Vector2) -> ShaderMaterial:
		var m := Kyltit.pinta(Kyltit.AKRYYLI, vari, vari, koko, {"kuluma": 0.15, "ruuvit": 0.0, "pyoristys": 0.0, "reuna_lev": 0.0, "oma": true})
		pinnat.append(m)
		omat.append(m)
		return m

	func valmis() -> void:
		for avain: Array in kasat:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var z := syv + porras * float(avain[1])
			for kp: PackedVector2Array in kasat[avain]:
				var ind := Geometry2D.triangulate_polygon(kp)
				if ind.is_empty():
					push_warning("Merkit: monikulmio ei kolmioidu (%d pistettä)" % kp.size())
				st.set_normal(Vector3(0, 0, 1))
				st.set_uv2(Vector2(1, 0))
				for t in range(0, ind.size(), 3):
					var kolmio := [kp[ind[t]], kp[ind[t + 1]], kp[ind[t + 2]]]
					if (kolmio[1] - kolmio[0]).cross(kolmio[2] - kolmio[0]) > 0.0:
						kolmio.reverse()  # etupinta myötäpäivään
					for q: Vector2 in kolmio:
						st.set_uv(q)
						st.add_vertex(Vector3(q.x, q.y, z))
				st.set_uv2(Vector2(0, 0))
				for i in kp.size():
					var a := kp[i]
					var b := kp[(i + 1) % kp.size()]
					var e := (b - a).normalized()
					if e == Vector2.ZERO:
						continue
					st.set_normal(Vector3(e.y, -e.x, 0))
					for q: Array in [[a, z], [b, 0.0], [a, 0.0], [a, z], [b, z], [b, 0.0]]:
						st.set_uv(q[0])
						st.add_vertex(Vector3(q[0].x, q[0].y, q[1]))
			st.generate_tangents()
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.material_override = _pinta(avain[0], Vector2(keski.x * 2.0, 10.0) * k)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(mi)


## Kaaren pisteet: kulmat asteina, 0 = oikealle, 90 = alas (y alas).
static func kaari(c: Vector2, r: float, a0: float, a1: float, osia := 16) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in osia + 1:
		var a := deg_to_rad(lerpf(a0, a1, float(i) / osia))
		out.append(c + Vector2(cos(a), sin(a)) * r)
	return out


static func _p(luvut: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, luvut.size(), 2):
		out.append(Vector2(luvut[i], luvut[i + 1]))
	return out


## Käyrä pisteiden kautta (Catmull–Rom).
static func _kayra(p: PackedVector2Array, osia := 8) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in p.size() - 1:
		for j in osia:
			out.append(p[i].cubic_interpolate(p[i + 1], p[maxi(i - 1, 0)], p[mini(i + 2, p.size() - 1)], float(j) / osia))
	out.append(p[p.size() - 1])
	return out


## Merkki ilman taustaa: keskipiste origossa, takapinta z = 0, etupinta kohti +Z, korkeus kork (m). opts: vari (yksivärinen merkki, esim. junan
## kyljen valkoinen VR), syv (kohokirjainten syvyys m), pinnat (valomainoksen lista, johon hehkuvat pinnat lisätään), osa (true = kyltin osa, ei oma kyltti),
## hehku (valaistun levyn päällä oleva merkki hehkuu samalla voimalla).
static func merkki(parent: Node3D, nimi: String, kork: float, opts := {}) -> Node3D:
	var n := Node3D.new()
	n.name = "Merkki"
	parent.add_child(n)
	var valot: Array = opts.get("pinnat", [])
	var w: float = LEVEYS[nimi]
	var a := Alusta.new(n, kork, w, valot, opts.get("syv", 0.0))
	match nimi:
		"s-market":  # SOK:n toimintakertomus 1994, s. 30
			_s(a, opts.get("vari", S_SINI))
			a.teksti("MARKET", Kyltit.fontti("lihava"), Rect2(6.2, 3.75, 44.6, 6.0), opts.get("vari", S_SINI), 1, 0.2)
		"op":  # Osuuspankkiryhmän vuosikertomus 1997, kansi
			a.ympyra(Vector2(5, 5), 5.0, VALKO, 1)
			a.ympyra(Vector2(5, 5), 4.55, OP_ORANSSI, 2)
			for s: float in [-1.0, 1.0]:
				a.ympyra(Vector2(5.0 + s * 1.24, 5), 1.70, VALKO, 3)
				a.ympyra(Vector2(5.0 + s * 1.24, 5), 0.72, OP_ORANSSI, 5)
			a.viiva(_p([5, 2.4, 5, 7.6]), 1.12, VALKO, 4)
		"tapiola", "tapiola_vaaka":  # Tapiola-yhtiöt, vuosikertomus 1996
			var vaaka := nimi == "tapiola_vaaka"
			var c := Vector2(4.95, 5.0) if vaaka else Vector2(6.7, 3.0)
			var r := 4.95 if vaaka else 2.95
			_puu(a, c, r / 4.98)
			if vaaka:
				_tapiola(a, Vector2(11.5, 1.8), 27.8 / 27.8)
			else:
				_tapiola(a, Vector2(0.2, 6.5), 13.0 / 27.8)
		"enso":  # Enso-Gutzeit Oy, vuosikertomus 1995, ja Enso, vuosikertomus 1996
			_eg(a, ENSO_VIHREA)
			a.teksti("ENSO", Kyltit.fontti("funkis"), Rect2(20.5, 1.3, 26.0, 7.4), MUSTA)
		"ray":  # Raha-automaattiyhdistys, vuosikertomus 1996
			_apila(a, 1.0)
			_ray(a)
		"apila":  # pelkkä RAY:n apila
			_apila(a, 1.44)
		"anttila":  # Keskon vuosikertomus 1996, s. 21
			_anttila_a(a)
			_anttila(a, Vector2(11.6, 0.0), 1.0)
		"anttila_a":
			_anttila_a(a)
		"veikkaus":  # Oy Veikkaus Ab, vuosikertomus 1996
			a.teksti("VEIKKAUS", Kyltit.fontti("funkis"), Rect2(0.3, 0.05, 7.6, 1.2), MUSTA, 1, 0.2)
			_veikkaus(a, Vector2.ZERO, 1.0)
		"veikkaus_vaaka":
			_veikkaus(a, Vector2(0.0, -2.2), 1.22)
			a.teksti("VEIKKAUS", Kyltit.fontti("funkis"), Rect2(11.5, 2.0, 34.0, 6.0), MUSTA, 1, 0.2)
		"vr":  # Valtionrautatiet ja VR-Yhtymä 1985–2009
			_vr(a, opts.get("vari", Color(0.84, 0.10, 0.20)))
		"alko":  # Alko 1990-luvulta vuoteen 2007
			_alko(a)
		"k-rauta":  # Keskon vuosikertomus 1996, s. 7
			_krauta(a)
		"k":  # K-ruutu (Keskon vuosikertomus 1995, s. 9)
			a.muoto(_p([0, 0, 10, 0, 10, 10, 0, 10]), Kyltit.KK_SINI, 1)
			a.muoto(_p([0, 0, 10, 0, 10, 0.8, 0, 0.8]), Kyltit.KK_PUNA, 2)
			a.muoto(_p([0, 9.2, 10, 9.2, 10, 10, 0, 10]), Kyltit.KK_VIHR, 2)
			a.teksti("K", Kyltit.fontti("lihava"), Rect2(1.7, 1.7, 6.8, 6.6), VALKO, 2)
	a.valmis()
	for m: ShaderMaterial in a.omat:
		m.set_shader_parameter("hehku", opts.get("hehku", 0.0))
	n.set_meta("width", w * kork / 10.0)
	n.set_meta("height", kork)
	if not opts.get("osa", false):
		n.set_meta("kyltti", NIMI[nimi])  # kylttikuvat ja tarkistus (tools/testit/kyltit_kuvat.gd)
	return n


static func _s(a: Alusta, vari: Color) -> void:  # kaksi rinnakkaista nauhaa
	var ulko := func(r1: float, r2: float) -> PackedVector2Array:  # säteet ylä- ja alakaaressa
		var p := PackedVector2Array([Vector2(5.95, 4.25 - r1)])
		p.append_array(kaari(Vector2(5.5, 4.25), r1, -90.0, -180.0))
		p.append_array(kaari(Vector2(0.5, 5.7), r2, 0.0, 90.0))
		p.append(Vector2(0.0, 5.7 + r2))
		return p
	for q: Array in [[4.25, 0.75 + 0.0, 2.68, 2.32], [2.32, 2.68, 0.75, 4.25]]:
		var p: PackedVector2Array = ulko.call(q[0], q[1])
		var t: PackedVector2Array = ulko.call(q[2], q[3])
		t.reverse()
		p.append_array(t)
		a.muoto(p, vari)


static func _puu(a: Alusta, c: Vector2, s: float) -> void:  # pyöreä puu, mitat 10 ruudun ympyrästä
	a.ympyra(c, 4.98 * s, TAP_VIHREA, 1)
	for q: Array in [[5.05, 1.25, 5.05, 8.75], [1.3, 5.63, 8.8, 5.63], [2.85, 1.95, 5.05, 4.05], [7.2, 1.95, 5.05, 4.05], [1.5, 3.6, 3.6, 5.6], [8.55, 3.6, 6.5, 5.6]]:
		a.viiva(PackedVector2Array([c + (Vector2(q[0], q[1]) - Vector2(5, 4.98)) * s, c + (Vector2(q[2], q[3]) - Vector2(5, 4.98)) * s]), 1.1 * s, VALKO, 2)


static func _tapiola(a: Alusta, o: Vector2, s: float) -> void:  # TAPIOLA pyöreäpäisin viivoin; s = 1: leveys 27,8, korkeus 5 ruutua
	var lev := 1.15 * s
	if s >= 1.0:
		o.y += 0.7
	for p: PackedVector2Array in [_p([0.55, 0.6, 4.8, 0.6]), _p([2.65, 0.6, 2.65, 4.45]), _p([4.4, 4.45, 6.5, 0.6, 8.75, 4.45]), _p([6.1, 3.7, 8.1, 3.7]),
			PackedVector2Array([Vector2(9.95, 4.45), Vector2(9.95, 0.6)]) + kaari(Vector2(11.8, 1.9), 1.3, -90.0, 90.0) + _p([11.2, 3.2]), _p([14.5, 0.6, 14.5, 4.45]),
			_p([21.0, 0.6, 21.0, 4.4, 23.0, 4.4, 25.1, 0.6, 27.2, 4.45]), _p([24.8, 3.65, 26.6, 3.65])]:
		var q := PackedVector2Array()
		for v in p:
			q.append(o + v * s)
		a.viiva(q, lev, MUSTA)
	for ka: Array in [[-90.0, 90.0], [90.0, 270.0]]:  # O kahtena puolikkaana: monikulmiossa ei ole reikää
		a.viiva(kaari(o + Vector2(17.75, 2.5) * s, 1.95 * s, ka[0], ka[1]), lev, MUSTA, 1, false)


static func _eg(a: Alusta, vari: Color) -> void:
	var e := _p([8.6, 0.85, 5.0, 0.85])
	e.append_array(kaari(Vector2(5, 5), 4.15, -90.0, -270.0, 20))
	e.append_array(_p([8.6, 9.15]))
	a.viiva(e, 1.7, vari, 1, false)
	a.viiva(_p([0.9, 4.95, 5.4, 4.95]), 1.7, vari, 1, false)
	a.viiva(kaari(Vector2(11.7, 5), 4.15, -21.0, -184.0, 20), 1.7, vari, 1, false)
	a.viiva(kaari(Vector2(11.7, 5), 4.15, 184.0, -8.0, 24), 1.7, vari, 1, false)
	a.muoto(_p([8.0, 0.0, 12.0, 0.0, 12.0, 1.7, 8.1, 1.7]), vari)
	a.muoto(_p([8.0, 10.0, 12.0, 10.0, 12.0, 8.3, 8.1, 8.3]), vari)
	a.viiva(_p([10.2, 4.95, 16.6, 4.95]), 1.7, vari, 1, false)


static func _apila(a: Alusta, s: float) -> void:
	for c: Vector2 in [Vector2(3.65, 1.43), Vector2(1.62, 3.45), Vector2(5.68, 3.45), Vector2(3.65, 5.48)]:
		a.ympyra(c * s, 1.42 * s, RAY_PUNA)
	var varsi := _p([2.2, 4.85, 1.45, 5.3, 0.9, 6.0, 0.65, 6.9, 1.8, 6.9, 1.65, 6.3, 1.68, 5.7])
	for i in varsi.size():
		varsi[i] *= s
	a.muoto(varsi, RAY_PUNA)


static func _ray(a: Alusta) -> void:  # egyptienne: tasapaksut viivat ja suorat päätteet
	for p: PackedVector2Array in [_p([0.55, 7.6, 0.55, 9.85]), _p([0.0, 7.6, 1.2, 7.6]) + kaari(Vector2(1.25, 8.25), 0.62, -90.0, 90.0) + _p([0.55, 8.87]), _p([1.05, 8.87, 1.7, 9.83, 2.15, 9.83]),
			_p([0.0, 9.84, 1.1, 9.84]), _p([2.55, 9.84, 3.28, 7.6]), _p([3.28, 7.6, 4.3, 9.84]), _p([2.9, 9.0, 3.9, 9.0]), _p([2.85, 7.6, 3.5, 7.6]), _p([2.2, 9.84, 3.1, 9.84]), _p([3.75, 9.84, 4.8, 9.84]),
			_p([5.0, 7.6, 5.85, 8.85, 6.7, 7.6]), _p([5.85, 8.8, 5.85, 9.85]), _p([4.6, 7.6, 5.6, 7.6]), _p([6.15, 7.6, 7.1, 7.6]), _p([5.35, 9.84, 6.35, 9.84])]:
		a.viiva(p, 0.32 if p.size() == 2 and p[0].y == p[1].y else 0.42, MUSTA, 1, false)


static func _anttila_a(a: Alusta) -> void:  # taiteltu A turkoosissa ruudussa
	a.muoto(Kyltit.pyorea(_p([0, 0, 9.95, 0, 9.95, 9.95, 0, 9.95]), 0.45), ANT_TURKOOSI, 1)
	a.muoto(_p([3.8, 1.1, 6.65, 1.1, 9.25, 7.05, 7.55, 9.1, 3.9, 8.15, 3.55, 8.9, 0.45, 8.9]), VALKO, 2)
	a.muoto(_p([3.95, 1.35, 6.4, 1.35, 3.3, 8.65, 0.78, 8.65]), ANT_PUNA, 3)
	a.muoto(_p([6.55, 1.7, 8.8, 6.75, 5.85, 5.95, 5.25, 4.65]), ANT_PUNA, 3)
	a.muoto(_p([4.75, 5.9, 8.85, 7.05, 7.35, 8.85, 3.9, 7.85]), ANT_PUNA, 3)
	a.muoto(_p([5.2, 5.05, 5.55, 5.8, 4.95, 5.65]), ANT_TURKOOSI, 3)


static func _anttila(a: Alusta, o: Vector2, s: float) -> void:  # pyöreät kirjaimet, viivan paksuus 3 ruutua
	for x: float in [0.0, 42.9]:
		for p: Array in [[5.1, 1.6, 2.1, 8.35], [5.1, 1.6, 7.8, 8.35], [3.6, 7.25, 6.4, 7.25]]:
			a.viiva(PackedVector2Array([o + Vector2(x + p[0], p[1]) * s, o + Vector2(x + p[2], p[3]) * s]), (1.95 if p[1] == 7.25 else 2.95) * s, ANT_PUNA)
	for p: Array in [[11.6, 1.6, 11.6, 8.35], [16.9, 1.6, 16.9, 8.35], [11.6, 1.6, 16.9, 8.35], [20.4, 1.6, 31.1, 1.6], [22.9, 1.6, 22.9, 8.35], [28.6, 1.6, 28.6, 8.35],
			[34.5, 1.6, 34.5, 8.35], [38.1, 1.6, 38.1, 8.35], [38.1, 8.35, 41.5, 8.35]]:
		a.viiva(PackedVector2Array([o + Vector2(p[0], p[1]) * s, o + Vector2(p[2], p[3]) * s]), 3.05 * s, ANT_PUNA)


static func _veikkaus(a: Alusta, o: Vector2, s: float) -> void:  # kolmio pallon päällä ja musta varjo
	var kolmio := func(d: Vector2) -> PackedVector2Array:
		return PackedVector2Array([o + (Vector2(0.32, 1.9) + d) * s, o + (Vector2(7.2, 1.9) + d) * s, o + (Vector2(2.27, 7.8) + d) * s])
	var v := Vector2(0.5, 0.21)
	a.muoto(kolmio.call(v), MUSTA, 1)
	a.ympyra(o + (Vector2(2.27, 7.5) + v) * s, 2.28 * s, MUSTA, 1)
	a.ympyra(o + Vector2(2.27, 7.5) * s, 2.28 * s, VEIK_SINI, 2)
	a.muoto(kolmio.call(Vector2.ZERO), VEIK_PUNA, 3)


static func _vr(a: Alusta, vari: Color) -> void:  # kolme nauhaa: ylempi, alempi ja R:n vasen jalka
	var d := Vector2(0.537, 0.843)  # V:n sakaran suunta
	var nor := Vector2(0.843, -0.537)
	var kx := 10.77
	var lev := 1.42
	for q: Array in [[2.65, 0.9], [0.69, 2.15]]:  # taitteen säde ja nauhan alku
		var r: float = q[0]
		var c := Vector2(5.2, 3.37)
		var y := c.y - r
		var p := PackedVector2Array([Vector2(q[1], y)])
		p.append_array(kaari(c, r, -90.0, rad_to_deg(nor.angle()), 10))
		var c2 := Vector2(2.0 * kx - c.x, c.y)
		if r > 1.0:
			p.append(Vector2(kx, 7.2))
		else:
			p.append_array(kaari(Vector2(kx, 7.2), 1.96, 180.0 + rad_to_deg(nor.angle()), -rad_to_deg(nor.angle()), 12))
		p.append_array(kaari(c2, r, 180.0 - rad_to_deg(nor.angle()), 270.0, 10))
		var rk := 3.8 - y  # R:n kaari
		p.append_array(kaari(Vector2(22.3, 3.8), rk, -90.0, 90.0, 20))
		if r < 1.0:
			p.append(Vector2(16.9, 3.8 + rk))
			a.muoto(_p([17.0, 3.8 + rk - lev / 2.0, 17.0, 3.8 + rk + lev / 2.0, 16.0, 3.8 + rk + lev / 2.0]), vari)
		a.viiva(p, lev, vari, 1, false)
		a.muoto(_p([q[1] - 0.88, y - lev / 2.0, q[1] + 0.02, y - lev / 2.0, q[1] + 0.02, y + lev / 2.0]), vari)
	a.muoto(_p([20.7, 6.0, 22.4, 6.0, 23.4, 7.2, 25.1, 9.8, 23.5, 9.8]), vari)
	var jalka := _p([15.5, 6.7])
	jalka.append_array(kaari(Vector2(18.6, 8.9), 2.2, -90.0, rad_to_deg(nor.angle()), 10))
	jalka.append(jalka[jalka.size() - 1] + d * 4.0)
	for m: PackedVector2Array in Geometry2D.offset_polyline(jalka, lev / 2.0, Geometry2D.JOIN_ROUND, Geometry2D.END_BUTT):
		for o: PackedVector2Array in Geometry2D.intersect_polygons(m, _p([0, 0, 30, 0, 30, 9.8, 0, 9.8])):
			a.muoto(o, vari)
	a.muoto(_p([15.52, 6.0, 15.52, 7.41, 14.7, 7.41]), vari)


static func _alko(a: Alusta) -> void:
	var c := Vector2(3.7, 3.75)
	a.ympyra(c, 3.7, ALKO_KELTA, 1)
	a.ympyra(c, 3.4, ALKO_PUNA, 2)
	a.muoto(kaari(Vector2(3.7, 1.6), 1.8, 0.0, 180.0, 18), VALKO, 3)  # pikari: malja ja jalka
	a.muoto(_p([3.7, 3.42, 5.5, 6.25, 4.5, 6.25, 3.7, 5.1, 2.95, 6.25, 1.95, 6.25]), VALKO, 3)
	for q: Array in [[7.0, 9.4, 17.2, 0.55, 1.05], [17.2, 0.55, 12.15, 8.6, 0.95], [8.0, 5.95, 15.8, 5.95, 0.42], [20.5, 0.55, 15.35, 8.6, 1.0], [15.5, 8.5, 21.6, 3.7, 0.5],
			[23.85, 0.55, 18.75, 8.6, 1.0], [18.9, 8.5, 24.75, 3.75, 0.48], [22.35, 5.8, 21.85, 8.6, 0.95], [21.95, 8.6, 25.2, 5.9, 0.5]]:
		a.viiva(_p([q[0], q[1], q[2], q[3]]), q[4], ALKO_PUNA)
	a.viiva(_kayra(_p([27.45, 4.5, 26.2, 5.2, 24.9, 6.5, 24.3, 7.8, 24.6, 8.55, 25.3, 8.75])), 0.85, ALKO_PUNA)
	a.viiva(_kayra(_p([25.3, 8.75, 26.4, 8.3, 27.2, 7.2, 27.6, 5.7, 27.45, 4.5])), 0.85, ALKO_PUNA)


static func _krauta(a: Alusta) -> void:
	for q: Array in [[0.0, 16.2, Color(1.0, 0.86, 0.02)], [15.6, 10.6, Kyltit.KK_SINI], [26.3, 11.0, VALKO]]:  # vinot ruudut mustin reunoin
		var x: float = q[0]
		var w: float = q[1]
		a.muoto(_p([x + 2.9, 0, x + w, 0, x + w - 2.9, 10, x, 10]), MUSTA, 1)
		a.muoto(_p([x + 3.3, 1.0, x + w - 1.0, 1.0, x + w - 3.3, 9.0, x + 1.0, 9.0]), q[2], 2)
	a.teksti("K-RAUTA", Kyltit.fontti("lihava"), Rect2(37.0, 0.7, 62.8, 8.8), MUSTA, 1, 0.26)


## Valaistu mainoskotelo merkillä: origo kotelon takapinnan keskellä kuten Kyltit.valolaatikko (kaksi = true: keskellä, merkki molemmin puolin).
## h = kotelon korkeus. opts: pohja (väri), merkki (merkin osuus korkeudesta, 0.62), lev (kotelon leveys), syv, kaksi, aina (sisätilan kotelon valo, ei katuvalojen mukaan).
static func kotelo(parent: Node3D, nimi: String, h: float, opts := {}) -> Node3D:
	var kork: float = h * float(opts.get("merkki", 0.62))
	var lm: float = LEVEYS[nimi] * kork / 10.0
	var w := maxf(lm + (h - kork) * 1.2, opts.get("lev", 0.0))
	var syv: float = opts.get("syv", 0.16)
	var kaksi: bool = opts.get("kaksi", false)
	var n := Kyltit.valolaatikko(parent, "", opts.get("pohja", VALKO), MUSTA, {"font": 10, "lev": w, "kork": h, "syv": syv, "kaksi": kaksi,
		"kehys": opts.get("kehys", Color(0.70, 0.71, 0.72))})
	for l: Label3D in n.kirjaimet:
		l.free()
	n.kirjaimet.clear()
	for s: float in ([1.0, -1.0] if kaksi else [1.0]):
		var m := merkki(n, nimi, kork, {"pinnat": n.pinnat, "osa": true})
		m.position.z = (0.0 if kaksi else syv / 2.0) + s * (syv / 2.0 + 0.001)
		m.rotation.y = 0.0 if s > 0.0 else PI
	n.aina = opts.get("aina", 0.0)
	n.aseta(false)
	if not kaksi:
		n.set_meta("paksuus", 0.0)  # takapinta z = 0: Kyltit.tolppaan ja seinasta
	return Kyltit._merkitse(n, NIMI[nimi], Vector2(w + 0.05, h + 0.05))


## Tavallinen kilpi (pelti tai emali) merkillä: origo levyn keskellä kuten Kyltit.levy. opts: pohja, reuna, merkki, lev, laji, yksi (takana ei merkkiä).
static func kilpi(parent: Node3D, nimi: String, h: float, opts := {}) -> Node3D:
	var kork: float = h * float(opts.get("merkki", 0.66))
	var w := maxf(LEVEYS[nimi] * kork / 10.0 + (h - kork) * 1.2, opts.get("lev", 0.0))
	var n := Node3D.new()
	n.name = "Kyltti"
	parent.add_child(n)
	var pohja: Color = opts.get("pohja", VALKO)
	var paksuus := 0.03
	var koko := Vector2(w, h)
	n.set_meta("paksuus", paksuus)
	Kyltit._osa(n, Kyltit.levyverkko(koko, h * 0.06, paksuus), Kyltit.pinta(opts.get("laji", Kyltit.PELTI), pohja, opts.get("reuna", pohja), koko,
		{"kuluma": opts.get("kuluma", 0.3), "ruuvit": opts.get("ruuvit", 1.0), "pyoristys": h * 0.06, "reuna_lev": h * 0.035 if opts.has("reuna") else 0.0, "reuna_sis": h * 0.03}))
	for s: float in ([1.0] if opts.get("yksi", true) else [1.0, -1.0]):
		var m := merkki(n, nimi, kork, {"osa": true})
		m.position.z = s * (paksuus / 2.0 + 0.001)
		m.rotation.y = 0.0 if s > 0.0 else PI
	return Kyltit._merkitse(n, NIMI[nimi], koko)
