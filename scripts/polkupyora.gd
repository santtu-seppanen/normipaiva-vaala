extends RefCounted
## Polkupyörien mallit: "miesten" = 28-tuumainen matkapyörä suoralla yläputkella, "naisten" = sama matalalla kaarevalla
## rungolla ja etukorilla ja "jopo" = yksivaihteinen 24-tuumainen paksulla keskiputkella ja korkealla tangolla. Lokasuojat,
## ketjusuoja, tavarateline, dynamovalo, soittokello, heijastimet ja seisontatuki. Esikuvat Wikimedia Commons, luokka
## Helkama bicycles. Keula on -Z, maa y = 0, keskiö origon yllä. Verkot lasketaan kerran tyyliä kohden.
## Käyttö: Polkupyora.rakenna(parent, "naisten", Color(...), {"tuki": true, "kori": true}).

const Lukko := preload("res://scripts/lukko.gd")
const Malli := preload("res://scripts/mopo_malli.gd")
const Muoto := preload("res://scripts/muoto.gd")

const KALLISTUS := 0.105  # rad: seisontatuen varassa pyörä nojaa vasemmalle (-X)
const NAKYY := 160.0  # m
## r = pyörän säde, etu ja taka = akselien z, kaula = ohjauslaakerin ylä- ja alapää (z, y), satula ja tanko = korkeudet.
const MITAT := {
	"miesten": {"r": 0.35, "etu": -0.655, "taka": 0.46, "kaula": [Vector2(-0.405, 0.93), Vector2(-0.456, 0.79)], "satula": 0.99, "tanko": 1.05},
	"naisten": {"r": 0.35, "etu": -0.655, "taka": 0.46, "kaula": [Vector2(-0.405, 0.93), Vector2(-0.456, 0.79)], "satula": 0.95, "tanko": 1.08},
	"jopo": {"r": 0.3, "etu": -0.63, "taka": 0.42, "kaula": [Vector2(-0.42, 0.8), Vector2(-0.478, 0.64)], "satula": 0.9, "tanko": 1.06}}
const KESKIO := Vector2(0.0, 0.28)  # (z, y)

static var _verkot := {}


## Pyörä solmun parent alle; palauttaa pyörän solmun. o: tuki = seisontatuki alhaalla ja pyörä sen varassa kallellaan,
## kori = rautalankakori tangon edessä, lukko = false jättää satulan alta lukkovaijerin pois.
static func rakenna(parent: Node3D, tyyli := "miesten", vari := Color(0.1, 0.22, 0.14), o := {}) -> Node3D:
	var n := Node3D.new()
	n.name = "Polkupyora"
	parent.add_child(n)
	var v: Dictionary = Lukko.hae(_verkot, tyyli) if Lukko.on(_verkot, tyyli) else {}
	if v.is_empty():
		v = _laske(MITAT[tyyli], tyyli)
		Lukko.aseta(_verkot, tyyli, v)
	var k := n
	if o.get("tuki", false):
		k = Node3D.new()
		k.rotation.z = KALLISTUS
		n.add_child(k)
	_osa(k, "Runko", v.runko, vari)
	_osa(k, "TukiAlas" if o.get("tuki", false) else "TukiYlos", v.tuki_alas if o.get("tuki", false) else v.tuki_ylos, vari)
	if o.get("kori", false):
		_osa(k, "Kori", v.kori, vari)
	return n


static func _osa(parent: Node3D, nimi: String, m: ArrayMesh, vari: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.name = nimi
	mi.mesh = m
	mi.visibility_range_end = NAKYY
	for i in m.get_surface_count():
		if m.surface_get_material(i) == Malli._m("maali"):
			mi.set_surface_override_material(i, Malli._maali(vari))
	parent.add_child(mi)


static func _p(x: float, a: Vector2) -> Vector3:  # (z, y) -> avaruuteen
	return Vector3(x, a.y, a.x)


static func _laske(m: Dictionary, tyyli: String) -> Dictionary:
	var u := Muoto.new()
	var kromi := Malli._m("kromi")
	var alu := Malli._m("alu")
	var musta := Malli._m("musta")
	var kumi := Malli._m("kumi")
	var maali := Malli._m("maali")
	var r: float = m.r
	var etu := Vector2(m.etu, r)
	var taka := Vector2(m.taka, r)
	var ka: Vector2 = m.kaula[0]
	var kb: Vector2 = m.kaula[1]
	var akseli := (ka - kb).normalized()  # ohjauslaakerin suunta ylös
	var st := Vector2(0.342, 0.94)  # satulaputken suunta ylös
	var st_yla := KESKIO + st * ((float(m.satula) - 0.2 - KESKIO.y) / st.y)

	# Pyörät: 36 pinnaa, alumiinivanne, takana napajarru, heijastin pinnoissa.
	for c: Vector2 in [etu, taka]:
		u.tf = Transform3D(Basis.IDENTITY, _p(0, c))
		u.pyora(r, 0.0175, {"kumi": kumi, "vanne": alu, "pinna": kromi, "napa": alu},
			{"pinnoja": 36, "napa_r": 0.02 if c == etu else 0.031, "napa_l": 0.034, "pinna_r": 0.001})
		for a: float in [0.6, 0.6 + PI]:
			var q := Vector3(0, cos(a), sin(a)) * r * 0.66
			u.levy(PackedVector2Array([Vector2(q.z - 0.028, q.y - 0.012), Vector2(q.z + 0.028, q.y - 0.012), Vector2(q.z + 0.028, q.y + 0.012), Vector2(q.z - 0.028, q.y + 0.012)]),
				0.005, 0.004, Malli._m("oranssi"))
		u.tf = Transform3D.IDENTITY

	# Runko.
	u.tanko(_p(0, kb), _p(0, ka), 0.0185, maali, -1.0, 14)
	for e: Vector2 in [ka, kb]:
		u.sorvi(_p(0, e) - _p(0, akseli) * 0.007, _p(0, akseli), [Vector2(0, 0), Vector2(0.0215, 0), Vector2(0.0225, 0.004), Vector2(0.0225, 0.01), Vector2(0.021, 0.014), Vector2(0, 0.014)], kromi, 16)
	u.tanko(_p(0, KESKIO), _p(0, st_yla), 0.0155, maali, -1.0, 14)
	u.sorvi(Vector3(-0.036, KESKIO.y, 0), Vector3.RIGHT, [Vector2(0, 0), Vector2(0.021, 0), Vector2(0.021, 0.072), Vector2(0, 0.072)], maali, 16)
	match tyyli:
		"miesten":
			u.tanko(_p(0, st_yla - st * 0.02), _p(0, ka - akseli * 0.035), 0.0145, maali, -1.0, 14)
			u.tanko(_p(0, kb + akseli * 0.03), _p(0, KESKIO), 0.0165, maali, -1.0, 14)
		"naisten":  # kaksi kaarevaa putkea vierekkäin alas satulaputken juureen
			var s1 := KESKIO + st * 0.2
			u.putki([_p(0, ka - akseli * 0.035), Vector3(0, 0.71, -0.345), Vector3(0, 0.535, -0.2), Vector3(0, 0.465, -0.06), _p(0, s1)], 0.0135, maali, 12, 6)
			u.putki([_p(0, kb + akseli * 0.028), Vector3(0, 0.6, -0.36), Vector3(0, 0.41, -0.2), Vector3(0, 0.31, -0.07), _p(0, KESKIO)], 0.0155, maali, 12, 6)
		"jopo":
			u.putki([_p(0, (ka + kb) * 0.5), Vector3(0, 0.6, -0.36), Vector3(0, 0.46, -0.2), Vector3(0, 0.375, -0.06), _p(0, KESKIO + st * 0.1)], 0.021, maali, 14, 6)
	for sx: float in [-1.0, 1.0]:  # taka- ja satulahaarukka
		u.putki([Vector3(sx * 0.022, KESKIO.y, 0.012), Vector3(sx * 0.045, lerpf(KESKIO.y, r, 0.35), taka.x * 0.38), Vector3(sx * 0.058, r, taka.x)], 0.009, maali, 8, 3)
		u.putki([_p(sx * 0.014, st_yla - st * 0.025), _p(sx * 0.044, (st_yla - st * 0.025).lerp(taka, 0.3)), _p(sx * 0.058, taka)], 0.0075, maali, 8, 3)
		u.sorvi(Vector3(sx * 0.045, r, taka.x), Vector3(sx, 0, 0), [Vector2(0, 0), Vector2(0.017, 0), Vector2(0.017, 0.016), Vector2(0.0095, 0.017), Vector2(0.0095, 0.026), Vector2(0, 0.027)], kromi, 6, 20.0)
		# Etuhaarukka: kruunusta alas ja kärki eteen.
		var kr := kb - akseli * 0.024
		u.putki([_p(sx * 0.012, kr), _p(sx * 0.036, kr - akseli * 0.012), _p(sx * 0.044, kr.lerp(etu, 0.3)), _p(sx * 0.049, kr.lerp(etu, 0.75) + Vector2(0.014, 0)), _p(sx * 0.05, etu)],
			func(t: float) -> float: return lerpf(0.0125, 0.0075, t), maali, 10, 4)
		u.sorvi(Vector3(sx * 0.044, r, etu.x), Vector3(sx, 0, 0), [Vector2(0, 0), Vector2(0.013, 0), Vector2(0.013, 0.013), Vector2(0.009, 0.014), Vector2(0.009, 0.022), Vector2(0, 0.023)], kromi, 6, 20.0)

	# Lokasuojat aisoineen; takana punainen heijastin.
	var ls := maali if tyyli != "miesten" else musta
	var lr := r + 0.02
	u.kouru(Muoto.kaarre(etu, lr, 142.0, -22.0, 22), 0.025, 0.013, ls, 0.002)
	u.kouru(Muoto.kaarre(taka, lr, 182.0, -4.0, 24), 0.025, 0.013, ls, 0.002)
	for sx: float in [-1.0, 1.0]:
		for d: Array in [[etu, 5.0], [taka, 22.0]]:
			var k: Vector2 = d[0]
			var a := deg_to_rad(float(d[1]))
			u.tanko(_p(sx * 0.052, k), _p(sx * 0.026, k + Vector2(cos(a), sin(a)) * (lr - 0.006)), 0.0021, kromi, -1.0, 5)
	var ta := deg_to_rad(18.0)
	u.sorvi(_p(0, taka + Vector2(cos(ta), sin(ta)) * lr), _p(0, Vector2(cos(ta), sin(ta) * 0.6)), [Vector2(0.018, 0), Vector2(0.02, 0.003), Vector2(0.02, 0.011), Vector2(0.015, 0.015), Vector2(0, 0.016)], Malli._m("puna"), 18)

	# Ketjusuoja: ratas ja takanapa saman kuoren alla. Kammet vastakkain, polkimet kumipaloin.
	var c1 := KESKIO
	var c2 := taka + Vector2(-0.015, 0)
	var r1 := 0.096
	var r2 := 0.036
	var fii := (c2 - c1).angle()
	var beta := acos((r1 - r2) / c1.distance_to(c2))
	var piiri := PackedVector2Array()
	for i in 17:
		piiri.append(c1 + Vector2.from_angle(lerpf(fii + beta, fii + TAU - beta, i / 16.0)) * r1)
	for i in 7:
		piiri.append(c2 + Vector2.from_angle(lerpf(fii - beta, fii + beta, i / 6.0)) * r2)
	u.levy(piiri, 0.011, 0.006, musta, 0.082 - 0.011)
	u.sorvi(Vector3(0.081, KESKIO.y, 0), Vector3.RIGHT, [Vector2(0, 0), Vector2(0.052, 0), Vector2(0.052, 0.003), Vector2(0.044, 0.005), Vector2(0, 0.005)], alu, 24)
	u.tanko(Vector3(-0.09, KESKIO.y, 0), Vector3(0.1, KESKIO.y, 0), 0.0085, kromi, -1.0, 10)
	for sx: float in [-1.0, 1.0]:
		var kampi := Vector2(-0.119, -0.119) * sx  # oikea etualas, vasen takaylös
		var pää := KESKIO + kampi
		u.tanko(Vector3(sx * 0.094, KESKIO.y, 0), _p(sx * 0.1, pää), 0.011, alu, 0.0085, 8)
		u.tanko(_p(sx * 0.1, pää), _p(sx * 0.2, pää), 0.005, kromi, -1.0, 8)
		for dz: float in [-1.0, 1.0]:
			u.runko([[pää.x + dz * 0.012, pää.y + 0.011, pää.y - 0.011, 0.045], [pää.x + dz * 0.034, pää.y + 0.011, pää.y - 0.011, 0.045]], kumi, 12, 7.0, sx * 0.156)
		for x: float in [0.114, 0.198]:
			u.levy(PackedVector2Array([pää + Vector2(-0.036, -0.012), pää + Vector2(0.036, -0.012), pää + Vector2(0.036, 0.012), pää + Vector2(-0.036, 0.012)]), 0.0025, 0.002, alu, sx * x)

	# Satula: nahkainen istuin, kiskot ja takajouset.
	var sy: float = m.satula
	var sp := KESKIO + st * ((sy - 0.055 - KESKIO.y) / st.y)
	u.sorvi(_p(0, st_yla) - _p(0, st) * 0.004, _p(0, st), [Vector2(0, 0), Vector2(0.021, 0), Vector2(0.021, 0.016), Vector2(0.0135, 0.018), Vector2(0, 0.018)], kromi, 14)
	u.tanko(_p(0, st_yla), _p(0, sp), 0.0128, kromi, -1.0, 12)
	var osat := []
	for d: Array in [[-0.155, -0.012, -0.022, 0.008], [-0.146, -0.002, -0.034, 0.02], [-0.1, 0.003, -0.036, 0.028], [-0.03, 0.0, -0.04, 0.045], [0.03, 0.0, -0.046, 0.08],
			[0.075, 0.006, -0.05, 0.104], [0.108, 0.006, -0.046, 0.1], [0.126, -0.004, -0.034, 0.075]]:
		osat.append([sp.x + float(d[0]), sy + float(d[1]), sy + float(d[2]), d[3]])
	u.runko(osat, Malli._m("penkki"), 22, 2.6)
	for sx: float in [-1.0, 1.0]:
		u.putki([Vector3(sx * 0.012, sy - 0.034, sp.x - 0.135), Vector3(sx * 0.02, sy - 0.062, sp.x - 0.05), Vector3(sx * 0.024, sy - 0.066, sp.x + 0.03), Vector3(sx * 0.055, sy - 0.088, sp.x + 0.085)], 0.0035, kromi, 6, 3)
		u.jousi(Vector3(sx * 0.056, sy - 0.09, sp.x + 0.088), Vector3(sx * 0.056, sy - 0.042, sp.x + 0.088), 0.013, 0.0024, 4.0, kromi)
	u.sorvi(Vector3(-0.026, sy - 0.064, sp.x), Vector3.RIGHT, [Vector2(0, 0), Vector2(0.013, 0), Vector2(0.013, 0.052), Vector2(0, 0.052)], kromi, 12)

	# Ohjainkannatin ja taaksepäin kaartuva tanko, kumikahvat, jarrukahva, soittokello ja jarruvaijeri.
	var ty: float = m.tanko
	var kk := ka + akseli * ((ty - 0.03 - ka.y) / akseli.y)
	var tz := kk.x - 0.045
	u.tanko(_p(0, ka), _p(0, kk), 0.0112, kromi, -1.0, 12)
	u.putki([_p(0, kk - akseli * 0.012), _p(0, kk) + Vector3(0, 0.012, -0.012), Vector3(0, ty, tz)], 0.0125, kromi, 10, 3)
	u.sorvi(Vector3(-0.022, ty, tz), Vector3.RIGHT, [Vector2(0, 0), Vector2(0.0175, 0), Vector2(0.0175, 0.044), Vector2(0, 0.044)], kromi, 14)
	var nousu := 0.05 if tyyli == "jopo" else 0.028
	var kahva := Vector3(0.262, ty + nousu - 0.006, tz + 0.12)
	var kaari := [Vector3(0.2, ty + nousu + 0.002, tz + 0.03), Vector3(0.12, ty + nousu * 0.7, tz - 0.018), Vector3(0.045, ty, tz)]
	var suunta := Vector3(0.34, -0.06, 0.94).normalized()
	var pts := [kahva * Vector3(-1, 1, 1) + suunta * Vector3(-1, 1, 1) * 0.1, kahva * Vector3(-1, 1, 1)]
	for q: Vector3 in kaari:
		pts.append(q * Vector3(-1, 1, 1))
	for i in 3:
		pts.append(kaari[2 - i])
	pts += [kahva, kahva + suunta * 0.1]
	u.putki(pts, 0.0112, kromi, 10, 5)
	for sx: float in [-1.0, 1.0]:
		var pit := []
		for q: Array in [[0.0, 0.016], [0.004, 0.0185], [0.1, 0.0165], [0.112, 0.0175], [0.118, 0.012]]:
			pit.append(Vector2(q[1], q[0]))
		u.sorvi(kahva * Vector3(sx, 1, 1), suunta * Vector3(sx, 1, 1), [Vector2(0, 0)] + pit + [Vector2(0, 0.119)], kumi, 14)
	var jv := kahva - suunta * 0.03  # etujarrun kahva oikealla
	u.sorvi(jv - suunta * 0.012, suunta, [Vector2(0, 0), Vector2(0.017, 0), Vector2(0.017, 0.022), Vector2(0, 0.022)], alu, 12)
	u.putki([jv + Vector3(0.012, -0.012, -0.012), jv + suunta * 0.03 + Vector3(0.026, -0.022, -0.012), jv + suunta * 0.1 + Vector3(0.036, -0.03, -0.012)], 0.0045, alu, 6, 3)
	u.putki([jv + Vector3(0, -0.012, -0.014), Vector3(0.12, ty - 0.02, tz - 0.09), Vector3(0.03, ka.y - 0.02, tz - 0.08), _p(0.02, kb - akseli * 0.03 + Vector2(-0.03, 0))], 0.0028, musta, 5, 5)
	var kello := Vector3(-0.15, ty + nousu * 0.85 + 0.012, tz - 0.006)
	u.sorvi(kello, Vector3(0, 1, 0), [Vector2(0.006, 0), Vector2(0.006, 0.006), Vector2(0.027, 0.007), Vector2(0.026, 0.017), Vector2(0.018, 0.026), Vector2(0.006, 0.03), Vector2(0, 0.0305)], kromi, 20)

	# Dynamovalo ohjauslaakerin edessä ja dynamo haarukassa.
	var lamppu := _p(0, kb + akseli * 0.05) + Vector3(0, 0.0, -0.045)
	u.putki([_p(0, kb + akseli * 0.02) + Vector3(0, 0, -0.016), lamppu + Vector3(0, -0.03, 0.0), lamppu], 0.004, kromi, 6, 3)
	u.sorvi(lamppu + Vector3(0, 0, 0.012), Vector3(0, -0.06, -1), [Vector2(0, 0), Vector2(0.016, 0.003), Vector2(0.03, 0.017), Vector2(0.036, 0.036), Vector2(0.0375, 0.05), Vector2(0.034, 0.052)], kromi, 22)
	u.sorvi(lamppu + Vector3(0, -0.003, -0.037), Vector3(0, -0.06, -1), [Vector2(0.0345, 0), Vector2(0.025, 0.004), Vector2(0, 0.006)], Malli._m("lasi"), 22)
	var dy := _p(0.045, etu.lerp(kb, 0.74)) + Vector3(0.012, 0, 0.012)
	u.sorvi(dy - _p(0, akseli) * 0.045, _p(0, akseli), [Vector2(0, 0), Vector2(0.014, 0.001), Vector2(0.0155, 0.006), Vector2(0.0155, 0.045), Vector2(0.008, 0.05), Vector2(0.008, 0.06), Vector2(0.0105, 0.061), Vector2(0.0105, 0.072), Vector2(0, 0.073)], alu, 14)

	# Tavarateline: kehä, poikki- ja pitkittäislangat, jousisanka ja jalat akselille.
	var hy := r + lr + 0.03
	var h0 := taka.x - 0.24
	var h1 := taka.x + 0.27
	u.putki([Vector3(-0.012, hy - 0.004, h0 - 0.02), Vector3(-0.05, hy, h0 + 0.02), Vector3(-0.06, hy, h0 + 0.12), Vector3(-0.06, hy, h1 - 0.03), Vector3(-0.045, hy, h1),
		Vector3(0.045, hy, h1), Vector3(0.06, hy, h1 - 0.03), Vector3(0.06, hy, h0 + 0.12), Vector3(0.05, hy, h0 + 0.02), Vector3(0.012, hy - 0.004, h0 - 0.02)], 0.005, musta, 7, 4)
	for i in 4:
		var z := lerpf(h0 + 0.1, h1 - 0.08, i / 3.0)
		u.tanko(Vector3(-0.06, hy, z), Vector3(0.06, hy, z), 0.0035, musta, -1.0, 6)
	u.putki([Vector3(-0.03, hy + 0.006, h0 + 0.09), Vector3(-0.034, hy + 0.014, h0 + 0.2), Vector3(-0.034, hy + 0.008, h1 - 0.09), Vector3(0, hy + 0.012, h1 - 0.055), Vector3(0.034, hy + 0.008, h1 - 0.09),
		Vector3(0.034, hy + 0.014, h0 + 0.2), Vector3(0.03, hy + 0.006, h0 + 0.09)], 0.0032, kromi, 6, 4)
	for sx: float in [-1.0, 1.0]:
		for z: float in [taka.x + 0.02, taka.x + 0.16]:
			u.putki([Vector3(sx * 0.066, r + 0.006, taka.x), Vector3(sx * 0.066, lerpf(r, hy, 0.5), lerpf(taka.x, z, 0.6)), Vector3(sx * 0.06, hy, z)], 0.0045, musta, 6, 2)
		u.tanko(_p(sx * 0.02, st_yla - st * 0.06), Vector3(sx * 0.05, hy, h0 + 0.03), 0.0038, musta, -1.0, 6)

	return {"runko": u.verkko(), "tuki_alas": _tuki(true), "tuki_ylos": _tuki(false), "kori": _kori(tz, ty)}


## Seisontatuki keskiön takana vasemmalla; alhaalla kärki osuu maahan, kun pyörä on KALLISTUS-kulmassa.
static func _tuki(alas: bool) -> ArrayMesh:
	var u := Muoto.new()
	var a := Vector3(-0.045, 0.275, 0.075)
	var x := -0.165
	var b := Vector3(x, -x * tan(KALLISTUS) + 0.007, 0.115) if alas else Vector3(-0.075, 0.3, 0.36)
	u.putki([a, a.lerp(b, 0.12) + Vector3(-0.01, 0, 0), a.lerp(b, 0.85), b], 0.0068, Malli._m("alu"), 8, 3)
	u.sorvi(a + Vector3(0.022, 0, 0), Vector3.LEFT, [Vector2(0, 0), Vector2(0.015, 0), Vector2(0.015, 0.03), Vector2(0, 0.03)], Malli._m("alu"), 12)
	return u.verkko()


## Rautalankakori tangon edessä: seinät levenevät ylöspäin, kaksi paksumpaa vannetta ja verkko langoista.
static func _kori(tz: float, ty: float) -> ArrayMesh:
	var u := Muoto.new()
	var lanka := Malli._m("musta")
	var y1 := ty - 0.05
	var y0 := y1 - 0.22
	var keha := func(t: float, n: int) -> PackedVector3Array:  # t = 0 pohja, 1 yläreuna
		var a := Vector2(lerpf(0.125, 0.17, t), lerpf(0.085, 0.125, t))
		var out := PackedVector3Array()
		for i in n:
			var th := TAU * i / n
			var c := Vector2(cos(th), sin(th))
			var e := pow(pow(absf(c.x), 5.0) + pow(absf(c.y), 5.0), -0.2)
			out.append(Vector3(c.x * e * a.x, lerpf(y0, y1, t), tz - 0.055 - 0.125 + c.y * e * a.y))
		return out
	for i in 8:
		var t := i / 7.0
		u.putki(Array(keha.call(t, 28)), 0.0032 if i in [0, 7] else 0.0013, lanka, 5, 1, true)
	var ala: PackedVector3Array = keha.call(0.0, 56)
	var yla: PackedVector3Array = keha.call(1.0, 56)
	for i in 56:
		u._pinna(ala[i], yla[i], 0.0014, lanka)
	for i in range(3, 26):
		u._pinna(ala[i], ala[56 - i], 0.0014, lanka)
	for sx: float in [-0.05, 0.05]:  # kannatin tankoon
		u.putki([Vector3(sx, y1 - 0.01, tz - 0.05), Vector3(sx, y1 + 0.02, tz - 0.03), Vector3(sx, ty, tz)], 0.0035, lanka, 6, 2)
	return u.verkko()
