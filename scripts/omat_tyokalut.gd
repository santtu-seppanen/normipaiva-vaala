extends RefCounted
## Pelaajan omassa kädessä näkyvät työkalut läheltä katsottuna (V-930): metsästyshaulikko (hunt_game.gd), sorkkarauta (oma_kadet.gd,
## laituri_game.gd) ja rännien käsiharja (ranni_game.gd). Kirves, vasara, jakoavain ja tervaharja tulevat valmiista malleista
## (pihatyokalut.gd, tyokalut.gd, tervavalineet.gd). Esikuvat: rinnakkaispiippuinen Ugartechea 2000 (suora englantilainen tukki, kaksi
## liipaisinta, hopeanharmaa lukkorunko) ja joutsenkaulainen kuusikulmarauta; docs/tekijanoikeudet.md.

const B := preload("res://scripts/build.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Lukko := preload("res://scripts/lukko.gd")
const Tk := preload("res://scripts/pihatyokalut.gd")

# Haulikko: origo piippujen perässä niiden välissä, -Z piipun suuhun, +Y ylös (tähtäinkisko).
const PIIPPU := 0.70
const SARANA := Vector3(0, -0.021, -0.040)  # piiput taittuvat tämän ympäri
const AUKI := -0.62  # taittokulma ladattaessa (rad)
const KISKO_Y := 0.0128  # tähtäinkiskon pinta perässä
const JYVA := Vector3(0, 0.0132, -0.692)
const TUKKI_R := 0.0172  # kahvan säde käden kohdalla
const TUKKI_OTE := Vector3(0, -0.0360, 0.116)
const TUKKI_SUUNTA := Vector3(0, 0.38, -0.925)  # kahvan akseli peukalon suuntaan (eteenpäin)
const ETU_R := 0.0225  # etutukki ja piiput yhdessä
const ETU_OTE := Vector3(0, -0.0085, -0.185)
const PATRUUNA_X := 0.0142

static var _verkot := {}
static var _aineet := {}


static func _aine(nimi: String) -> ShaderMaterial:
	var m: ShaderMaterial = Lukko.hae(_aineet, nimi)
	if m == null:
		var o: Dictionary = {
			"sinistys": {"vari": Color(0.035, 0.038, 0.05), "karheus": 0.24, "metalli": 0.75, "lika": 0.12, "lohkeama": 0.12, "pohja": Color(0.24, 0.24, 0.25)},
			"runko": {"vari": Color(0.55, 0.55, 0.54), "karheus": 0.33, "metalli": 0.8, "lika": 0.45},
			"hylsy": {"vari": Color(0.40, 0.025, 0.02), "karheus": 0.42, "lika": 0.1},
			"rauta": {"vari": Color(0.42, 0.035, 0.022), "karheus": 0.42, "lika": 0.45, "lohkeama": 0.62, "pohja": Color(0.3, 0.29, 0.28)},
			"karki": {"vari": Color(0.40, 0.40, 0.40), "karheus": 0.36, "metalli": 0.75, "lika": 0.4, "ruoste": 0.1},
		}[nimi]
		m = B.shader_mat("res://shaders/leikkuri.gdshader", o)
		Lukko.aseta(_aineet, nimi, m)
	return m


static func _himmea(vari: Color, karheus: float) -> StandardMaterial3D:
	return preload("res://scripts/porukan_varusteet.gd").kiilto(vari, 0.0, karheus)


static func _tukki(nimi: String, kentta: Vector4, vino: float) -> ShaderMaterial:
	var m: ShaderMaterial = Lukko.hae(_aineet, nimi)
	if m == null:
		m = B.shader_mat("res://shaders/tukki.gdshader", {"karhennus": kentta, "vino": vino, "siemen": 3.0 if nimi == "etu" else 0.0})
		Lukko.aseta(_aineet, nimi, m)
	return m


static func _osa(n: Node3D, nimi: String, tee: Callable) -> MeshInstance3D:
	var v: Mesh = Lukko.hae(_verkot, nimi)
	if v == null:
		var m := Muoto.new()
		tee.call(m)
		v = m.verkko()
		Lukko.aseta(_verkot, nimi, v)
	var mi := MeshInstance3D.new()
	mi.mesh = v
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	return mi


# --- Haulikko ------------------------------------------------------------------------------------------------------

## Rinnakkaispiippuinen kaliiperi 12. Lapset: "piiput" (saranan kohdalla; taita rotation.x = AUKI * k), "vipu" (avausvipu, rotation.y)
## ja metatieto "patruunat" = [vasen, oikea] piippujen perässä.
static func haulikko() -> Node3D:
	var n := Node3D.new()
	_osa(n, "haulikko_runko", _haulikon_runko)
	_osa(n, "haulikko_tukki", _haulikon_tukki)
	var vipu := Node3D.new()
	vipu.name = "vipu"
	vipu.position = Vector3(0, 0.0135, 0.022)
	n.add_child(vipu)
	_osa(vipu, "haulikko_vipu", _haulikon_vipu)
	var piiput := Node3D.new()
	piiput.name = "piiput"
	piiput.position = SARANA
	n.add_child(piiput)
	var sis := Node3D.new()
	sis.position = -SARANA
	piiput.add_child(sis)
	_osa(sis, "haulikko_piiput", _haulikon_piiput)
	var pat := []
	for s: float in [-1.0, 1.0]:
		var p := patruuna()
		p.position = Vector3(s * PATRUUNA_X, 0, 0)
		sis.add_child(p)
		pat.append(p)
	n.set_meta("patruunat", pat)
	return n


## Haulikonpatruuna: hylsyn kanta origossa, hylsy -Z:aan. ammuttu = suu auki (tähtitaitos poissa).
static func patruuna(ammuttu := false) -> Node3D:
	var n := Node3D.new()
	_osa(n, "patruuna_auki" if ammuttu else "patruuna", func(m: Muoto) -> void:
		var messinki := Tk._kiilto(Color(0.80, 0.62, 0.30), 0.3)
		var d := Vector3(0, 0, -1)
		m.sorvi(Vector3.ZERO, d, [Vector2(0, 0.0004), Vector2(0.0029, 0.0004), Vector2(0.0030, 0), Vector2(0.0108, 0), Vector2(0.0111, 0.0004), Vector2(0.0111, 0.0014),
			Vector2(0.0103, 0.0018), Vector2(0.0103, 0.0150), Vector2(0.0100, 0.0154)], messinki, 24)
		m.tanko(Vector3(0, 0, 0.0001), Vector3(0, 0, -0.0003), 0.0026, Tk._kiilto(Color(0.6, 0.45, 0.25), 0.4), -1.0, 14)  # nalli
		var hylsy := _aine("hylsy")
		if ammuttu:
			m.sorvi(Vector3.ZERO, d, [Vector2(0.0100, 0.0150), Vector2(0.0100, 0.0690), Vector2(0.0092, 0.0690), Vector2(0.0092, 0.030), Vector2(0, 0.030)], hylsy, 24)
		else:
			m.sorvi(Vector3.ZERO, d, [Vector2(0.0100, 0.0150), Vector2(0.0100, 0.0570), Vector2(0.0094, 0.0585), Vector2(0.0070, 0.0580), Vector2(0, 0.0560)], hylsy, 24))
	return n


static func _haulikon_piiput(m: Muoto) -> void:
	var sin := _aine("sinistys")
	var musta := _himmea(Color(0.004, 0.004, 0.004), 1.0)
	var pat := _himmea(Color(0.16, 0.16, 0.17), 0.35)
	for s: float in [-1.0, 1.0]:
		var a := Vector3(s * PATRUUNA_X, 0, 0)
		var d := Vector3(-s * 0.0032, 0, -PIIPPU).normalized()  # piiput lähenevät suuta kohti
		m.sorvi(a, d, [Vector2(0.0112, 0), Vector2(0.0140, 0), Vector2(0.0141, 0.004), Vector2(0.0139, 0.070), Vector2(0.0126, 0.13), Vector2(0.0114, 0.30),
			Vector2(0.0108, 0.55), Vector2(0.0110, PIIPPU - 0.0004), Vector2(0.0107, PIIPPU), Vector2(0.0093, PIIPPU)], sin, 28)
		m.sorvi(a, d, [Vector2(0.0093, PIIPPU), Vector2(0.0093, PIIPPU - 0.09), Vector2(0, PIIPPU - 0.09)], musta, 24)
		m.sorvi(a, d, [Vector2(0, 0.069), Vector2(0.0104, 0.069), Vector2(0.0104, 0.0016), Vector2(0.0112, 0.0014), Vector2(0.0112, 0)], pat, 24)
	# Kisko piippujen välissä: matta yläpinta hieman koverana, ja alapuolen täyte.
	var kisko := []
	var ala := []
	for i in 9:
		var t := i / 8.0
		var z := -0.0005 - (PIIPPU - 0.001) * t
		var y := lerpf(KISKO_Y, 0.0118, t)
		var w := lerpf(0.0062, 0.0036, t)
		kisko.append(PackedVector3Array([Vector3(-w, y, z), Vector3(-w * 0.4, y - 0.0005, z), Vector3(w * 0.4, y - 0.0005, z), Vector3(w, y, z), Vector3(w, 0.0, z), Vector3(-w, 0.0, z)]))
		ala.append(PackedVector3Array([Vector3(-w, 0, z), Vector3(w, 0, z), Vector3(w * 0.8, -lerpf(0.0085, 0.0062, t), z), Vector3(-w * 0.8, -lerpf(0.0085, 0.0062, t), z)]))
	m.loft(kisko, _himmea(Color(0.05, 0.05, 0.055), 0.72), true, 25.0)
	m.loft(ala, sin, true, 25.0)
	m.tanko(JYVA + Vector3(0, -0.002, 0), JYVA, 0.0012, Tk._kiilto(Color(0.85, 0.66, 0.28), 0.2), -1.0, 10)
	m.sorvi(JYVA + Vector3(0, -0.0002, 0), Vector3.UP, [Vector2(0.0012, 0), Vector2(0.0021, 0.0008), Vector2(0.0023, 0.0018), Vector2(0.0016, 0.0032), Vector2(0, 0.0037)],
		Tk._kiilto(Color(0.88, 0.70, 0.32), 0.18), 14)
	# Saranahaka piippujen alla: näkyy taitettuna.
	for z: Vector2 in [Vector2(-0.044, -0.026), Vector2(-0.017, -0.004)]:
		m.levy(Muoto.pyorista([Vector2(z.x, -0.009), Vector2(z.y, -0.009), Vector2(z.y, -0.0255), Vector2(z.x, -0.0255)], 0.0025, 4), 0.0055, 0.0008, _aine("runko"))
	# Etutukki: hoikka "lohkare", joka jatkaa rungon linjaa ja kapenee eteen; ruutukarhennus kyljissä.
	var puu := _tukki("etu", Vector4(-0.215, -0.085, -0.0085, -0.0200), 0.0)
	m.runko([[-0.0485, -0.001, -0.0315, 0.0200], [-0.056, 0.0005, -0.0325, 0.0212], [-0.085, 0.0008, -0.0322, 0.0222], [-0.15, 0.0, -0.0305, 0.0215], [-0.21, -0.001, -0.0270, 0.0190],
		[-0.245, -0.002, -0.0225, 0.0160], [-0.262, -0.003, -0.0175, 0.0120], [-0.268, -0.004, -0.0130, 0.0070]], puu, 28, 2.5)
	m.runko([[-0.0425, -0.004, -0.0300, 0.0188], [-0.0490, -0.002, -0.0312, 0.0198]], _aine("runko"), 28, 2.8)  # etutukin rauta
	m.sorvi(Vector3(0, -0.0300, -0.155), Vector3(0, -1, 0.05), [Vector2(0, -0.002), Vector2(0.0052, -0.002), Vector2(0.0052, 0.0010), Vector2(0.0040, 0.0016), Vector2(0, 0.0016)], _aine("runko"), 16)


static func _haulikon_runko(m: Muoto) -> void:
	var r := _aine("runko")
	# Sivukuva: piippujen alla kulkeva palkki, pystyrinta z = 0:ssa ja taaksepäin laskeva selkä.
	var sivu := Muoto.pyorista([[Vector2(-0.0415, -0.0155), 0.002], [Vector2(0.0, -0.0155), 0.004], [Vector2(0.0004, 0.0110), 0.003], [Vector2(0.009, 0.0148), 0.006], [Vector2(0.034, 0.0140), 0.02],
		[Vector2(0.060, 0.0060), 0.006], [Vector2(0.064, -0.0320), 0.004], [Vector2(0.010, -0.0330), 0.02], [Vector2(-0.0415, -0.0300), 0.005]], 0.004, 5)
	m.levy(sivu, func(p: Vector2) -> float: return 0.0198 - maxf(p.y - 0.002, 0.0) * 0.55, 0.0024, r, 0.0, 4)
	# Rinnan pallomaiset olat piippujen takana.
	for s: float in [-1.0, 1.0]:
		m.sorvi(Vector3(s * PATRUUNA_X, 0, 0.0006), Vector3.BACK, [Vector2(0, 0), Vector2(0.0136, 0), Vector2(0.0140, 0.002), Vector2(0.0128, 0.008), Vector2(0.0085, 0.014), Vector2(0, 0.017)], r, 22, 50.0)
		m.tanko(Vector3(s * PATRUUNA_X, 0, 0.0008), Vector3(s * PATRUUNA_X, 0, -0.0002), 0.0016, _himmea(Color(0.1, 0.1, 0.1), 0.5), -1.0, 10)  # iskurin reikä
		_kaiverrus(m, s)
		# Saranatapin kanta ja kaksi uraruuvia kyljessä.
		for q: Array in [[Vector2(-0.0335, -0.0225), 0.0036, 0.3], [Vector2(0.0435, -0.0245), 0.0024, 1.1], [Vector2(0.0500, -0.0050), 0.0021, 0.1]]:
			var x: float = 0.0198 - maxf((q[0] as Vector2).y - 0.002, 0.0) * 0.55
			var k := Vector3(s * x, (q[0] as Vector2).y, (q[0] as Vector2).x)
			m.tanko(k - Vector3(s * 0.001, 0, 0), k + Vector3(s * 0.0004, 0, 0), q[1], Tk._kiilto(Color(0.5, 0.5, 0.5), 0.35), -1.0, 18)
			var u := Vector3(0, sin(q[2]), cos(q[2])) * float(q[1]) * 0.85
			m.tanko(k - u + Vector3(s * 0.00042, 0, 0), k + u + Vector3(s * 0.00042, 0, 0), 0.0003, _himmea(Color(0.03, 0.03, 0.03), 0.8), -1.0, 6)
	# Kaksi liipaisinta ja kaari, joka jatkuu kahvan alle.
	var kiilto := Tk._kiilto(Color(0.62, 0.62, 0.62), 0.25)
	for q: Array in [[0.024, 0.0], [0.043, 0.0018]]:
		var z: float = q[0]
		m.putki([Vector3(q[1], -0.029, z), Vector3(q[1], -0.038, z - 0.0005), Vector3(q[1], -0.046, z - 0.0035), Vector3(q[1], -0.0515, z - 0.0085)],
			func(t: float) -> float: return lerpf(0.0026, 0.0015, t), kiilto, 10, 5)
	var kaaren := Muoto.kaari([Vector3(0, -0.0315, 0.002), Vector3(0, -0.0365, 0.0005), Vector3(0, -0.0500, 0.0040), Vector3(0, -0.0585, 0.0200), Vector3(0, -0.0590, 0.0420),
		Vector3(0, -0.0520, 0.0600), Vector3(0, -0.0410, 0.0730), Vector3(0, -0.0440, 0.0950), Vector3(0, -0.0530, 0.1200)], 6)
	_nauha(m, kaaren, 0.0058, 0.0010, _aine("sinistys"))
	# Varmistin tukin niskassa.
	m.tf = Transform3D(Basis(Vector3.RIGHT, 0.30), Vector3(0, 0.0042, 0.0660))
	m.levy(Muoto.pyorista([Vector2(-0.0055, -0.001), Vector2(0.0055, -0.001), Vector2(0.0045, 0.0022), Vector2(-0.0045, 0.0022)], 0.0008, 3), 0.0030, 0.0006, kiilto)
	m.tf = Transform3D.IDENTITY


## Litteä teräsnauha pisteitä pitkin YZ-tasossa: puolileveys x:n suuntaan ja puolipaksuus.
static func _nauha(m: Muoto, pts: PackedVector3Array, w: float, t: float, mat: Material) -> void:
	var renkaat := []
	for i in pts.size():
		var tan := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var nor := tan.cross(Vector3.RIGHT).normalized()
		var ww := w * (0.72 if i < 3 or i > pts.size() - 4 else 1.0)
		renkaat.append(Muoto.soikio(pts[i], Vector3(ww, 0, 0), nor * t, 12, 3.0))
	m.loft(renkaat, mat, true, 40.0)


## Kylkien kaiverrus: kehysviiva ja kaksi köynnöskierukkaa matalina tummina urina.
static func _kaiverrus(m: Muoto, s: float) -> void:
	var ura := _himmea(Color(0.12, 0.12, 0.12), 0.7)
	var kohta := func(p: Vector2) -> Vector3: return Vector3(s * (0.01985 - maxf(p.y - 0.002, 0.0) * 0.55), p.y, p.x)
	var kehys := Muoto.pyorista([Vector2(-0.026, -0.0190), Vector2(0.004, -0.0190), Vector2(0.007, -0.0010), Vector2(0.046, -0.0010), Vector2(0.053, -0.0275), Vector2(0.006, -0.0290), Vector2(-0.026, -0.0265)], 0.003, 4)
	var k3 := []
	for q in kehys:
		k3.append(kohta.call(q))
	m.putki(k3, 0.00022, ura, 4, 1, true)
	for q: Array in [[Vector2(0.0265, -0.0150), 0.0085, 1.0, 0.2], [Vector2(0.0125, -0.0215), 0.0050, -1.0, 2.4], [Vector2(0.0410, -0.0120), 0.0055, -1.0, 0.9], [Vector2(-0.0125, -0.0230), 0.0032, 1.0, 1.2]]:
		var pts := []
		for i in 27:
			var t := i / 26.0
			var a: float = q[3] + float(q[2]) * t * 11.0
			pts.append(kohta.call((q[0] as Vector2) + Vector2(cos(a), sin(a)) * float(q[1]) * (1.0 - 0.86 * t)))
		m.putki(pts, 0.00020, ura, 4, 1)
		for i in 5:  # lehdet kierukan ulkoreunalla
			var a: float = q[3] + float(q[2]) * i * 1.1
			var u := Vector2(cos(a), sin(a))
			var v := Vector2(-u.y, u.x) * float(q[2])
			var r0: float = float(q[1]) * (1.0 - 0.86 * i * 0.1)
			m.putki([kohta.call((q[0] as Vector2) + u * r0), kohta.call((q[0] as Vector2) + u * (r0 + 0.0011) + v * 0.0014), kohta.call((q[0] as Vector2) + u * (r0 + 0.0008) + v * 0.0030)], 0.00026, ura, 4, 3)


static func _haulikon_vipu(m: Muoto) -> void:
	var r := _aine("runko")
	m.sorvi(Vector3(0, -0.001, 0), Vector3.UP, [Vector2(0.0062, 0), Vector2(0.0062, 0.0022), Vector2(0.0052, 0.0032), Vector2(0, 0.0034)], r, 18)
	var renkaat := []
	for q: Array in [[0.0, 0.0010, 0.0050, 0.0012], [0.012, 0.0002, 0.0034, 0.0013], [0.026, -0.0018, 0.0032, 0.0014], [0.032, -0.0024, 0.0050, 0.0022], [0.037, -0.0026, 0.0058, 0.0028], [0.041, -0.0032, 0.0040, 0.0018]]:
		renkaat.append(Muoto.soikio(Vector3(0, q[1], q[0]), Vector3(q[2], 0, 0), Vector3(0, q[3], 0), 14, 2.4))
	m.loft(renkaat, r, true, 45.0)


static func _haulikon_tukki(m: Muoto) -> void:
	var puu := _tukki("tukki", Vector4(0.080, 0.148, -0.0120, -0.0330), 0.43)
	# [z, yläreuna, alareuna, puolileveys]: ohut suora kahva, poskipakka nousee sen takana ja perä levenee.
	m.runko([[0.0560, 0.0090, -0.0322, 0.0180], [0.0700, 0.0035, -0.0350, 0.0176], [0.0900, -0.0070, -0.0410, 0.0168], [0.1150, -0.0185, -0.0525, 0.0165], [0.1400, -0.0290, -0.0640, 0.0165],
		[0.1560, -0.0320, -0.0710, 0.0170], [0.1660, -0.0305, -0.0755, 0.0176], [0.1760, -0.0262, -0.0800, 0.0182], [0.1880, -0.0242, -0.0850, 0.0188], [0.2400, -0.0280, -0.1060, 0.0205],
		[0.3200, -0.0350, -0.1370, 0.0225], [0.4000, -0.0425, -0.1660, 0.0238], [0.4260, -0.0450, -0.1740, 0.0238]], puu, 36, 2.45)
	m.runko([[0.4260, -0.0448, -0.1742, 0.0239], [0.4320, -0.0455, -0.1745, 0.0236], [0.4345, -0.0480, -0.1720, 0.0215]], _himmea(Color(0.03, 0.028, 0.027), 0.6), 36, 2.45)  # perälevy


# --- Sorkkarauta ---------------------------------------------------------------------------------------------------

## Kuusikulmainen joutsenkaula: varsi +Y (taltta alhaalla), kynsi kaartuu -Z:aan. r = kuusikulmion säde (kärkeen). Kynnen kärki SORKKA.
const SORKKA := Vector3(0, 0.506, -0.104)


static func sorkkarauta(r := 0.012) -> Node3D:
	var n := Node3D.new()
	_osa(n, "sorkkarauta_%d" % roundi(r * 10000.0), func(m: Muoto) -> void:
		var pun := _aine("rauta")
		var ter := _aine("karki")
		# [kohta, puolileveys x, puolipaksuus]; ylhäällä kaula litistyy leveäksi kynneksi.
		var k := Muoto.kaari([Vector3(0, 0.0, 0), Vector3(0, 0.20, 0), Vector3(0, 0.40, 0), Vector3(0, 0.445, -0.001), Vector3(0, 0.478, -0.010), Vector3(0, 0.503, -0.030), Vector3(0, 0.513, -0.054)], 5)
		m.loft(_kanki(k, func(t: float) -> Vector2: return Vector2(lerpf(1.0, 1.22, smoothstep(0.82, 1.0, t)), lerpf(1.0, 0.62, smoothstep(0.8, 1.0, t))) * r), pun, false, 25.0)
		m.loft(_kanki(PackedVector3Array([Vector3(0, 0.513, -0.054), Vector3(0, 0.5145, -0.064), Vector3(0, 0.5140, -0.072)]),
			func(t: float) -> Vector2: return Vector2(lerpf(1.22, 1.32, t), lerpf(0.62, 0.46, t)) * r), ter, true, 25.0)
		for s: float in [-1.0, 1.0]:  # kaksi kynttä, välissä naulan V-ura
			var kynsi := []
			for q: Array in [[Vector3(0, 0.5140, -0.0715), 0.04, 1.32, 0.46], [Vector3(0, 0.5125, -0.084), 0.16, 1.30, 0.34], [Vector3(0, 0.5095, -0.095), 0.30, 1.22, 0.20], [SORKKA, 0.44, 1.10, 0.06]]:
				var p: Vector3 = q[0]
				var a: float = float(q[1]) * r * s
				var b: float = float(q[2]) * r * s
				var h: float = float(q[3]) * r
				kynsi.append(PackedVector3Array([p + Vector3(a, h, 0), p + Vector3(b, h * 0.6, 0), p + Vector3(b, -h * 0.6, 0), p + Vector3(a, -h, 0)]))
			m.loft(kynsi, ter, true, 25.0)
		# Taltta: hieman vinossa ja hiottu.
		m.loft(_kanki(PackedVector3Array([Vector3(0, 0.0, 0), Vector3(0, -0.026, 0.001)]), func(t: float) -> Vector2: return Vector2(lerpf(1.0, 1.15, t), lerpf(1.0, 0.72, t)) * r), pun, true, 25.0)
		m.loft(_kanki(PackedVector3Array([Vector3(0, -0.025, 0.001), Vector3(0, -0.046, 0.004), Vector3(0, -0.066, 0.0085)]),
			func(t: float) -> Vector2: return Vector2(lerpf(1.15, 1.35, t), lerpf(0.70, 0.07, t)) * r), ter, true, 25.0))
	return n


static func _kanki(pts: PackedVector3Array, koko: Callable) -> Array:
	var renkaat := []
	for i in pts.size():
		var tan := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var nor := tan.cross(Vector3.RIGHT).normalized()
		var k: Vector2 = koko.call(float(i) / (pts.size() - 1))
		var q := PackedVector3Array()
		for j in 6:
			var a := TAU * (j + 0.5) / 6.0
			q.append(pts[i] + Vector3.RIGHT * cos(a) * k.x + nor * sin(a) * k.y)
		renkaat.append(q)
	return renkaat


# --- Käsiharja -----------------------------------------------------------------------------------------------------

## Rännien käsiharja: sorvattu varsi +Y:n suuntaan (käsi alapäässä), lauta y 0,29–0,49 ja jouhet -Z:aan.
static func kasiharja() -> Node3D:
	var n := Node3D.new()
	_osa(n, "kasiharja", func(m: Muoto) -> void:
		var puu := Tk._puu(Color(0.62, 0.43, 0.23), 4.0, 0.5)
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, -0.016), Vector2(0.008, -0.0145), Vector2(0.0135, -0.008), Vector2(0.0152, 0.002), Vector2(0.0146, 0.03), Vector2(0.0145, 0.10), Vector2(0.0138, 0.17),
			Vector2(0.0122, 0.225), Vector2(0.0118, 0.255), Vector2(0.0125, 0.300), Vector2(0, 0.300)], puu, 24)
		# Lauta samasta puusta: kapenee varteen ja pyöristyy päästä.
		var lauta := Muoto.pyorista([[Vector2(-0.0105, 0.262), 0.006], [Vector2(-0.024, 0.296), 0.016], [Vector2(-0.0265, 0.40), 0.05], [Vector2(-0.0235, 0.492), 0.014], [Vector2(0.0235, 0.492), 0.014],
			[Vector2(0.0265, 0.40), 0.05], [Vector2(0.024, 0.296), 0.016], [Vector2(0.0105, 0.262), 0.006]], 0.01, 5)
		m.tf = Transform3D(Tk.SIVUUN, Vector3.ZERO)
		m.levy(lauta, 0.0105, 0.0045, puu)
		m.tf = Transform3D.IDENTITY
		m.sorvi(Vector3(0, 0.476, -0.012), Vector3.BACK, [Vector2(0.0034, 0), Vector2(0.0034, 0.0235), Vector2(0.0046, 0.0236)], _himmea(Color(0.05, 0.035, 0.02), 0.9), 14))  # ripustusreikä
	var karvat := MeshInstance3D.new()
	var v: Mesh = Lukko.hae(_verkot, "kasiharja_karvat")
	if v == null:
		v = _karvat()
		Lukko.aseta(_verkot, "kasiharja_karvat", v)
	karvat.mesh = v
	karvat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(karvat)
	return n


## Viisi riviä kuitutuppoja: tuppi laudassa on tiukka ja harjaantuu ulospäin; reunimmaiset ja käytössä kuluneet kärjet taipuvat.
static func _karvat() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 15:
		for j in 5:
			var x0 := (j - 2.0) * 0.0095
			var y0 := 0.300 + i * 0.0125 + (0.003 if j % 2 == 1 else 0.0)
			if absf(j - 2.0) == 2.0 and (i == 0 or i == 14):
				continue
			for kuitu in 15:
				var a := rng.randf() * TAU
				var s0 := sqrt(rng.randf()) * 0.0025
				var tyvi := Vector3(x0 + cos(a) * s0, y0 + sin(a) * s0, -0.0095)
				var ulos := Vector3(cos(a) * s0 * 1.5 + x0 * 0.28, sin(a) * s0 * 1.5 + (i - 7.0) * 0.0009 + 0.003, 0.0)
				var pit := rng.randf_range(0.039, 0.046)
				var savy := Color(0.72, 0.56, 0.30).lerp(Color(0.40, 0.28, 0.14), rng.randf() * 0.7)
				var k := rng.randf() * PI
				var s := Vector3(cos(k), sin(k), 0)
				var nrm := Vector3(-s.y, s.x, -0.3).normalized()
				var ed := tyvi
				for osa in 2:
					var t := (osa + 1) / 2.0
					var p := tyvi + Vector3(0, 0, -pit * t) + ulos * t * t
					var wa := lerpf(0.0008, 0.0004, osa / 2.0)
					var wb := lerpf(0.0008, 0.0004, t)
					var ca := savy.darkened(0.55 - 0.45 * osa / 2.0)
					var cb := savy.darkened(0.55 - 0.45 * t)
					for q: Array in [[ed - s * wa, ca], [p - s * wb, cb], [p + s * wb, cb], [ed - s * wa, ca], [p + s * wb, cb], [ed + s * wa, ca]]:
						st.set_color(q[1])
						st.set_normal(nrm)
						st.add_vertex(q[0])
					ed = p
	var v := st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.8
	v.surface_set_material(0, m)
	return v
