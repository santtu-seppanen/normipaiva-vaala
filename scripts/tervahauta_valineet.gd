extends RefCounted
## Tervahaudan välineet (tervahauta_game.gd ja mökin metsän paikka mokki.gd _build_terva_site): pistolapio, tervassoihtu, maahan
## kaivettu kimpitynnyri ja tervakouru. Verkot tehdään kerran ja jaetaan. Kuvat: tools/testit/mallikuvat.tscn.

const B := preload("res://scripts/build.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Pikku := preload("res://scripts/pikkuesineet.gd")
const Tk := preload("res://scripts/pihatyokalut.gd")
const Varusteet := preload("res://scripts/porukan_varusteet.gd")

const LAPIO_PITUUS := 1.12  # kahvan keskeltä terän kärkeen
const LAPIO_R := 0.0180  # varren säde otteessa
const TYNNYRI_R := 0.262  # leveimmältä kohdalta
const TYNNYRI_H := 0.52

static var _aineet := {}


## Kiiltävä, lähes musta terva.
static func terva() -> StandardMaterial3D:
	return Varusteet.kiilto(Color(0.020, 0.013, 0.009), 0.0, 0.10)


## Pistolapio: D-kahva (poikkipuu X-suuntaan origossa), koivuvarsi, teräsholkki ja kaareva terä. Terä +Y:ssä, kovera puoli +Z.
static func lapio() -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "pistolapio", func(m: Muoto) -> void:
		var musta := Tk._aine("musta")
		m.sorvi(Vector3(-0.052, 0, 0), Vector3.RIGHT, [Vector2(0, 0), Vector2(0.0125, 0), Vector2(0.0140, 0.004), Vector2(0.0150, 0.052), Vector2(0.0140, 0.100), Vector2(0.0125, 0.104), Vector2(0, 0.104)], Varusteet.visa(), 16)
		for s: float in [-1.0, 1.0]:
			m.loft([Muoto.soikio(Vector3(s * 0.0570, -0.018, 0), Vector3(0.0045, 0, 0), Vector3(0, 0, 0.0125), 12, 2.6), Muoto.soikio(Vector3(s * 0.0580, 0.0, 0), Vector3(0.0055, 0, 0), Vector3(0, 0, 0.0165), 12, 2.6),
				Muoto.soikio(Vector3(s * 0.0560, 0.030, 0), Vector3(0.0050, 0, 0), Vector3(0, 0, 0.0130), 12, 2.6), Muoto.soikio(Vector3(s * 0.0400, 0.068, 0), Vector3(0.0062, 0.003, 0), Vector3(0, 0, 0.0115), 12, 2.6),
				Muoto.soikio(Vector3(s * 0.0140, 0.100, 0), Vector3(0.0100, 0.006, 0), Vector3(0, 0, 0.0130), 12, 2.6)], musta)
		m.sorvi(Vector3(0, 0.090, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.0170, 0), Vector2(0.0205, 0.008), Vector2(0.0205, 0.070), Vector2(0.0188, 0.074), Vector2(0.0160, 0.074)], musta, 18)
		var varsi := []
		for q: Array in [[0.150, 0.0172], [0.30, 0.0178], [0.50, LAPIO_R], [0.66, LAPIO_R], [0.74, 0.0175]]:
			varsi.append(Muoto.soikio(Vector3(0, q[0], 0), Vector3(q[1], 0, 0), Vector3(0, 0, q[1]), 18))
		m.loft(varsi, Tk._puu(Color(0.60, 0.45, 0.27), 2.0, 0.55))
		# Holkki niitteineen jatkuu terän selkään harjanteena.
		var rauta := Tk._aine("multa")
		m.loft([Muoto.soikio(Vector3(0, 0.625, 0), Vector3(0.0200, 0, 0), Vector3(0, 0, 0.0200), 18), Muoto.soikio(Vector3(0, 0.745, 0), Vector3(0.0200, 0, 0), Vector3(0, 0, 0.0200), 18),
			Muoto.soikio(Vector3(0, 0.800, -0.001), Vector3(0.0185, 0, 0), Vector3(0, 0, 0.0150), 18), Muoto.soikio(Vector3(0, 0.850, -0.004), Vector3(0.0150, 0, 0), Vector3(0, 0, 0.0085), 18),
			Muoto.soikio(Vector3(0, 0.930, -0.0085), Vector3(0.0070, 0, 0), Vector3(0, 0, 0.0040), 18)], rauta)
		for y: float in [0.655, 0.710]:
			m.sorvi(Vector3(0, y, 0.0195), Vector3.BACK, [Vector2(0.0045, 0), Vector2(0.0036, 0.0018), Vector2(0, 0.0026)], Tk._aine("teras"), 10)
		# Terä: rengas kiertää etupinnan ja selän, joten reuna on umpinainen. Hartiat, suorat kyljet ja pyöristetty kärki.
		var piste := func(y: float, w: float, u: float) -> Vector3:
			var t := (y - 0.800) / (LAPIO_PITUUS - 0.800)
			return Vector3(u * w, y, 0.030 * u * u * (1.0 - 0.55 * t) * w / 0.104 - 0.012 * sin(PI * clampf(t, 0.0, 1.0)) - 0.001)
		var renkaat := []
		for q: Array in [[0.800, 0.088], [0.806, 0.099], [0.830, 0.103], [0.900, 0.104], [0.970, 0.103], [1.020, 0.098], [1.055, 0.086], [1.082, 0.067], [1.102, 0.043], [1.115, 0.019], [LAPIO_PITUUS, 0.003]]:
			var ren := PackedVector3Array()
			for k in 13:
				ren.append(piste.call(q[0], q[1], lerpf(1.0, -1.0, k / 12.0)) + Vector3(0, 0, 0.0010))
			for k in 13:
				ren.append(piste.call(q[0], q[1], lerpf(-1.0, 1.0, k / 12.0)) - Vector3(0, 0, 0.0010))
			renkaat.append(ren)
		m.loft(renkaat, rauta, true, 50.0)
		for s: float in [-1.0, 1.0]:  # polkaisureuna hartioilla
			m.putki([Vector3(s * 0.022, 0.8010, 0.0000), Vector3(s * 0.055, 0.8010, 0.0050), Vector3(s * 0.090, 0.8015, 0.0205)], 0.0042, rauta, 8, 4)
		# Hioutunut kärki kiiltää.
		var hohde := []
		for q: Array in [[1.066, 0.0805], [1.086, 0.0630], [1.104, 0.0405], [1.1155, 0.0180]]:
			var rivi := PackedVector3Array()
			for k in 9:
				rivi.append(piste.call(q[0], float(q[1]) * 0.985, lerpf(1.0, -1.0, k / 8.0)) + Vector3(0, 0, 0.0016))
			hohde.append(rivi)
		m.avoin(hohde, Tk._aine("teras"), Vector3.BACK, 50.0))
	return n


## Tervassoihtu: kuorittu varsi, päässä rautalangalla sidottu tuohi- ja riepukäärö, josta tippuu tervaa. Varsi Y-akselilla, origo
## varren keskellä (varren säde 0,02), käärön yläpää y = 0,335. Lapsi "Liekki" on käärön ympärillä.
static func soihtu() -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "tervassoihtu", func(m: Muoto) -> void:
		var varsi := []
		for i in 9:
			var y := -0.30 + i * 0.066
			var r := 0.0200 + 0.0009 * sin(i * 2.3)
			varsi.append(Muoto.soikio(Vector3(0.0015 * sin(i * 1.1), y, 0.0015 * cos(i * 0.9)), Vector3(r, 0, 0), Vector3(0, 0, r * 0.96), 14))
		m.loft(varsi, Tk._puu(Color(0.50, 0.36, 0.20), 4.0, 0.7))
		for q: Array in [[-0.06, 0.4], [0.09, 2.6]]:  # karsitut oksantyngät
			var u := Vector3(sin(q[1]), 0.35, cos(q[1])).normalized()
			m.tanko(Vector3(0, q[0], 0) + u * 0.014, Vector3(0, q[0], 0) + u * 0.0245, 0.0052, Tk._puu(Color(0.34, 0.23, 0.13), 1.0), 0.0042, 9)
		# Käärö: päällekkäin kiedotut tuohi- ja riepukierrokset, joiden reunat törröttävät.
		var tuohi := Varusteet.kiilto(Color(0.33, 0.22, 0.135), 0.0, 0.75)
		var riepu := Varusteet.kiilto(Color(0.060, 0.042, 0.030), 0.0, 0.42)
		for i in 6:
			var y0 := 0.196 + i * 0.022
			var r0 := 0.0300 + 0.0060 * sin(PI * (i + 1) / 7.0) + 0.0012 * (i % 2)
			var ren := []
			for q: Array in [[0.0, 0.0215], [0.0015, r0], [0.016, r0 + 0.0022], [0.029, r0 + 0.0010], [0.0305, 0.0215]]:
				var rr := PackedVector3Array()
				for k in 20:
					var a := TAU * k / 20.0
					var r: float = float(q[1]) * (1.0 + 0.045 * sin(a * 3.0 + i * 2.1) + 0.02 * sin(a * 7.0 + i))
					rr.append(Vector3(cos(a) * r, y0 + float(q[0]) + 0.0045 * sin(a + i * 1.7), sin(a) * r))
				ren.append(rr)
			m.loft(ren, tuohi if i in [0, 2] else riepu, true, 40.0)
		for i in 7:  # repsottavat tuohen kielet
			var a := i * 0.93 + 0.2
			var u := Vector3(cos(a), 0, sin(a))
			var y := 0.205 + (i % 4) * 0.026
			m.putki([Vector3(0, y, 0) + u * 0.031, Vector3(0, y + 0.012, 0) + u * 0.043, Vector3(0, y + 0.008 + 0.006 * (i % 3), 0) + u * 0.053], func(t: float) -> float: return lerpf(0.0034, 0.0010, t), tuohi, 5, 3)
		for y: float in [0.224, 0.286]:  # rautalanka
			m.putki(range(14).map(func(k: int) -> Vector3: return Vector3(cos(TAU * k / 14.0) * 0.0395, y + 0.002 * sin(k * 2.0), sin(TAU * k / 14.0) * 0.0395)), 0.0011, Tk._aine("vanne"), 5, 2, true)
		for i in 3:  # valunut terva
			var a := i * 2.2 + 0.7
			var u := Vector3(cos(a), 0, sin(a))
			m.putki([u * 0.033 + Vector3(0, 0.204, 0), u * 0.0235 + Vector3(0, 0.188, 0), u * 0.0208 + Vector3(0, 0.150 - i * 0.02, 0)], func(t: float) -> float: return 0.0030 + 0.0016 * t, terva(), 7, 4))
	var tuli := preload("res://scripts/sotilasteltta.gd").liekki(n, 1.7, 0.062, 0.27)
	tuli.name = "Liekki"
	tuli.position = Vector3(0, 0.235, 0)
	return n


## Kimpitynnyri pystyssä, origo keskellä: pullistuvat kimmet, rautavanteet ja uurteessa pohja. terva_y = tervan pinta origosta (ylhäällä
## y = TYNNYRI_H / 2), kansi = lautakansi päällä. Lapsi "TervaPinta".
static func tynnyri(terva_y := 0.215, kansi := false) -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "tervatynnyri", func(m: Muoto) -> void:
		var kpl := 18
		var paks := 0.0115
		for i in kpl:
			var a := TAU * i / kpl
			var u := Vector3(sin(a), 0, cos(a))
			var sivu := Vector3(cos(a), 0, -sin(a))
			var renkaat := []
			for k in 7:
				var y := lerpf(-0.5, 0.5, k / 6.0) * TYNNYRI_H
				var r := _tynnyrin_sade(y) + 0.0006 * (i % 3)
				renkaat.append(Muoto.soikio(Vector3(0, y + (0.0015 * sin(i * 4.1) if k == 6 else 0.0), 0) + u * (r - paks), sivu * (r * tan(PI / kpl) - 0.0005), u * paks, 10, 5.5))
			m.loft(renkaat, Tk._puu([Color(0.36, 0.235, 0.125), Color(0.31, 0.20, 0.105), Color(0.395, 0.265, 0.145), Color(0.275, 0.175, 0.095)][i * 7 % 4], float(i % 6), 0.7))
		for y: float in [-0.225, -0.125, 0.105, 0.205]:
			var r0 := _tynnyrin_sade(y) + 0.0014
			var r1 := _tynnyrin_sade(y + 0.026) + 0.0014
			m.sorvi(Vector3(0, y, 0), Vector3.UP, [Vector2(r0, 0), Vector2(r0 + 0.0024, 0.0006), Vector2(r1 + 0.0024, 0.0254), Vector2(r1, 0.026)], Tk._aine("vanne"), 44, 50.0)
			m.sorvi(Vector3(0, y + 0.013, _tynnyrin_sade(y + 0.013) + 0.0030), Vector3.BACK, [Vector2(0.0055, 0), Vector2(0.0042, 0.0020), Vector2(0, 0.0028)], Tk._aine("vanne"), 10)
		for i in 5:  # reunan yli valunutta tervaa
			var a := i * 1.31 + 0.5
			var u := Vector3(sin(a), 0, cos(a))
			var h := 0.07 + 0.035 * (i * 3 % 4)
			m.putki([u * (_tynnyrin_sade(0.26) - 0.012) + Vector3(0, 0.2605, 0), u * (_tynnyrin_sade(0.25) + 0.0012) + Vector3(0, 0.250, 0), u * (_tynnyrin_sade(0.26 - h * 0.5) + 0.0030) + Vector3(0, 0.26 - h * 0.5, 0), u * (_tynnyrin_sade(0.26 - h) + 0.0032) + Vector3(0, 0.26 - h, 0)],
				func(t: float) -> float: return 0.0035 + 0.0022 * t, terva(), 7, 4))
	if kansi:
		Pikku._osa(n, "tervatynnyri_kansi", func(m: Muoto) -> void:
			var r := _tynnyrin_sade(0.26) + 0.008
			for i in 4:  # neljä lautaa ja kaksi poikkipienaa
				var x0 := lerpf(-r, r, i / 4.0) + 0.0012
				var x1 := lerpf(-r, r, (i + 1) / 4.0) - 0.0012
				var piiri := PackedVector3Array()
				for k in 7:
					var x := lerpf(x0, x1, k / 6.0)
					piiri.append(Vector3(x, 0, sqrt(maxf(r * r - x * x, 0.0001))))
				for k in 7:
					var x := lerpf(x1, x0, k / 6.0)
					piiri.append(Vector3(x, 0, -sqrt(maxf(r * r - x * x, 0.0001))))
				var yla := PackedVector3Array()
				var ala := PackedVector3Array()
				for q in piiri:
					ala.append(q + Vector3(0, 0.264, 0))
					yla.append(q + Vector3(0, 0.284 + 0.001 * (i % 2), 0))
				m.loft([ala, yla], Pikku._puu([Color(0.34, 0.25, 0.155), Color(0.30, 0.215, 0.13), Color(0.375, 0.28, 0.175), Color(0.32, 0.23, 0.14)][i], Vector3.BACK, i * 2.0), true, 30.0)
			for z: float in [-0.12, 0.12]:
				m.tf = Transform3D(Basis.IDENTITY, Vector3(0, 0.295, z))
				m.loft([Muoto.soikio(Vector3(-0.17, 0, 0), Vector3(0, 0, 0.024), Vector3(0, 0.0095, 0), 12, 6.0), Muoto.soikio(Vector3(0.17, 0, 0), Vector3(0, 0, 0.024), Vector3(0, 0.0095, 0), 12, 6.0)], Pikku._puu(Color(0.29, 0.205, 0.12), Vector3.RIGHT, z * 9.0))
				for x: float in [-0.13, -0.05, 0.05, 0.13]:
					m.sorvi(Vector3(x, 0.0095, 0), Vector3.UP, [Vector2(0.0038, 0), Vector2(0.0030, 0.0010), Vector2(0, 0.0014)], Tk._aine("vanne"), 8)
			m.tf = Transform3D.IDENTITY)
	var pinta := MeshInstance3D.new()
	pinta.name = "TervaPinta"
	pinta.mesh = B.cyl(_tynnyrin_sade(terva_y) - 0.016, _tynnyrin_sade(terva_y) - 0.016, 0.004, 32)
	pinta.material_override = terva()
	pinta.position.y = terva_y
	n.add_child(pinta)
	return n


static func _tynnyrin_sade(y: float) -> float:
	return TYNNYRI_R - 0.030 * pow(absf(y) / (TYNNYRI_H * 0.5), 2.0)


## Tervakouru: koverrettu puolikas runko X-akselin suunnassa, pohjalla tervajuova. Origo pohjan yläpinnassa keskellä.
static func kouru(pituus: float) -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "tervakouru%.2f" % pituus, func(m: Muoto) -> void:
		var renkaat := []
		var juova := []
		for i in 9:
			var x := lerpf(-0.5, 0.5, i / 8.0) * pituus
			var k := 1.0 + 0.03 * sin(i * 1.7)
			var ren := PackedVector3Array()
			for j in 13:  # ulkokylki (kuorimaton puolikas)
				var a := lerpf(0.0, PI, j / 12.0)
				ren.append(Vector3(x, 0.066 - sin(a) * 0.100 * k * (1.0 + 0.03 * sin(j * 2.9 + i)), cos(a) * 0.098 * k))
			for j in 11:  # veistetty sisäpinta
				var a := lerpf(PI, 0.0, j / 10.0)
				ren.append(Vector3(x, 0.066 - sin(a) * 0.066 * (1.0 + 0.02 * sin(j * 4.0 + i * 2.0)), cos(a) * 0.072))
			renkaat.append(ren)
			var ju := PackedVector3Array()
			for j in 7:
				var a := lerpf(-1.0, 1.0, j / 6.0) * (0.42 + 0.14 * sin(i * 2.1)) + PI * 0.5
				ju.append(Vector3(x, 0.0676 - sin(a) * 0.0655, cos(a) * 0.0715))
			juova.append(ju)
		m.loft(renkaat, Pikku._puu(Color(0.42, 0.30, 0.18), Vector3.RIGHT, 3.0, 0.85), true, 42.0)
		m.avoin(juova, terva(), Vector3.UP, 60.0))
	return n


static var _savu_mat: StandardMaterial3D


## Pehmeä savuläikkä hiukkasille (kameraan päin, reuna häipyy). Väri hiukkasen omasta väristä.
static func savulaikka(koko: float) -> QuadMesh:
	if _savu_mat == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.14), Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(0.5, 0.0)
		t.width = 64
		t.height = 64
		_savu_mat = StandardMaterial3D.new()
		_savu_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_savu_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_savu_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_savu_mat.billboard_keep_scale = true
		_savu_mat.vertex_color_use_as_albedo = true
		_savu_mat.albedo_texture = t
	var q := QuadMesh.new()
	q.size = Vector2(koko, koko)
	q.material = _savu_mat
	return q


## Poltetun haudan jäännös: painunut hiilikasa, jossa on kuopassa kytevä keskusta, tuhkaa, hiiltyneitä kantoja ja kärventyneitä
## turpeita. Origo haudan keskellä maassa, säde noin 1,45 m.
static func palanut_kasa() -> Node3D:
	var n := Node3D.new()
	var kohina := FastNoiseLite.new()
	kohina.seed = 11
	kohina.frequency = 1.0
	var korkeus := func(x: float, z: float) -> float:
		var r := Vector2(x, z).length() / 1.45
		var h := 0.40 * pow(maxf(1.0 - r * r, 0.0), 0.7) - 0.13 * exp(-r * r * 9.0)  # keskeltä painunut sisään
		return h + (kohina.get_noise_2d(x * 2.2, z * 2.2) * 0.10 + kohina.get_noise_2d(x * 7.0, z * 7.0 + 9.0) * 0.045) * clampf((1.0 - r) * 4.0, 0.0, 1.0) - 0.02
	# Pinta: pehmeä verkko, jossa hiili, tuhka ja multa sekoittuvat pisteväreinä.
	var pinta: Mesh = Pikku.Lukko.hae(Pikku._verkot, "palanut_kasa_pinta")
	if pinta == null:
		pinta = _kasan_pinta(kohina, korkeus)
		Pikku.Lukko.aseta(Pikku._verkot, "palanut_kasa_pinta", pinta)
	var pi := MeshInstance3D.new()
	pi.mesh = pinta
	n.add_child(pi)
	Pikku._osa(n, "palanut_kasa", func(m: Muoto) -> void:
		var hiili := Varusteet.kiilto(Color(0.030, 0.027, 0.025), 0.0, 0.85)
		var rng := RandomNumberGenerator.new()
		rng.seed = 8
		for i in 46:  # hiilenkappaleet
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf()) * 1.25
			var p := Vector3(cos(a) * r, 0, sin(a) * r)
			p.y = korkeus.call(p.x, p.z) + 0.012
			m.tf = Transform3D(Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, 0)), p)
			var s := rng.randf_range(0.025, 0.06)
			m.loft([Muoto.soikio(Vector3(0, -s, 0), Vector3(s * 0.7, 0, 0), Vector3(0, 0, s * 0.5), 6), Muoto.soikio(Vector3(0, s * 0.7, 0), Vector3(s * 0.8, 0, s * 0.1), Vector3(0, 0, s * 0.62), 6), Muoto.soikio(Vector3(0, s * 1.1, 0), Vector3(s * 0.4, 0, 0), Vector3(0, 0, s * 0.3), 6)], hiili, true, 20.0)
		m.tf = Transform3D.IDENTITY)
	# Hiiltyneet kannot törröttävät kasasta kaikkiin suuntiin.
	var musta := Pikku._puu(Color(0.040, 0.034, 0.030), Vector3.UP, 5.0, 0.97)
	for k in 9:
		var a := k * 0.72 + 0.3
		var r := 0.55 + 0.17 * (k * 3 % 4)
		var st: Node3D = Pikku.tervaspuu(0.55 + 0.12 * (k % 3), 0.060 + 0.008 * (k % 3), k)
		st.position = Vector3(cos(a) * r, float(korkeus.call(cos(a) * r, sin(a) * r)) + 0.05, sin(a) * r)
		st.basis = Basis(Vector3.UP, -a + 0.5 * sin(k * 2.0)) * Basis(Vector3.BACK, -1.15 - 0.22 * (k % 3))
		(st.get_child(0) as MeshInstance3D).material_override = musta
		n.add_child(st)
	var kärynnyt := Varusteet.kiilto(Color(0.105, 0.080, 0.045), 0.0, 0.95)
	for k in 5:
		var a := k * 1.26 + 0.75
		var p := Vector3(cos(a) * 1.02, 0, sin(a) * 1.02)
		p.y = float(korkeus.call(p.x, p.z)) + 0.035
		var tu: Node3D = Pikku.turve(Vector3(0.44, 0.08, 0.32), k % 2)
		tu.position = p
		tu.rotation = Vector3(0.22 * sin(a), -a + 0.7, -0.22 * cos(a))
		(tu.get_child(0) as MeshInstance3D).material_override = kärynnyt
		n.add_child(tu)
	return n


static func _kasan_pinta(kohina: FastNoiseLite, korkeus: Callable) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var renkaita := 40
	var seg := 96
	for i in renkaita + 1:
		for j in seg:
			var a := TAU * j / seg
			var r := 1.45 * i / renkaita * (1.0 + (0.06 * sin(a * 3.0 + 1.0) + 0.04 * sin(a * 7.0)) * i / renkaita)
			var p := Vector3(cos(a) * r, 0, sin(a) * r)
			p.y = korkeus.call(p.x, p.z) if i < renkaita else -0.05
			var iso := kohina.get_noise_2d(p.x * 3.0 + 5.0, p.z * 3.0)
			var pieni := kohina.get_noise_2d(p.x * 22.0, p.z * 22.0 + 3.0)
			var c := Color(0.030, 0.027, 0.025).lerp(Color(0.20, 0.19, 0.18), smoothstep(0.02, 0.32, iso + pieni * 0.45))
			c = c.lerp(Color(0.085, 0.060, 0.042), smoothstep(0.80, 1.0, r / 1.45 + pieni * 0.2))
			st.set_color(c)
			st.set_smooth_group(0)
			st.add_vertex(p)
	for i in renkaita:
		for j in seg:
			var a := i * seg + j
			var b := i * seg + (j + 1) % seg
			for k: int in [a, a + seg, b, b, a + seg, b + seg]:
				st.add_index(k)
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.97
	st.set_material(m)
	return st.commit()
