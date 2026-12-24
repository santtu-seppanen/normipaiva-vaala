extends RefCounted
## Suomenhevonen valjaissa (keisarin_kyyti_game.gd): rautias, liinaharja, vuohiskarvat ja läsi. Kaarevat osat lasketaan
## poikkileikkauksista (muoto.gd, riista.gd _ruumis). Solmut katsovat -Z:aan; verkot on mallinnettu +Z:aan (z = eteen) ja
## käännetty puoli kierrosta. Valjaat: länget ja rinnukset, luokki ja aisakello, satula, mahavyö ja suitset.
## Käyttö: rakenna(isa) -> {"paa", "hanta", "jalat": [[lonkka, polvi, vaihe, etujalka], ...]}. Kuvat: tools/testit/kyyti_kuvat.tscn.

const B := preload("res://scripts/build.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Riista := preload("res://scripts/riista.gd")

const RAUTIAS := Color(0.47, 0.25, 0.12)
const LIINA := Color(0.82, 0.68, 0.43)
const NAHKA := Color(0.13, 0.09, 0.06)
const VIIPURI := Color(0.5, 0.12, 0.08)   # luokin ja länkien punamulta
const MESSINKI := Color(0.72, 0.55, 0.2)
const LUOKKI_X := 0.47         # aisan ja luokin pään sivu
const PAA := Vector3(0, 1.88, -1.1)
const HANTA := Vector3(0, 1.4, 0.82)
## Selkälinja [z, y, puolileveys, ylös, alas]: lautanen, selkä, säkä ja kaula niskaan.
const RUNKO := [[-0.875, 1.2, 0.01, 0.01, 0.01], [-0.855, 1.2, 0.15, 0.15, 0.2], [-0.74, 1.2, 0.262, 0.265, 0.31], [-0.5, 1.185, 0.312, 0.325, 0.32],
	[-0.2, 1.155, 0.325, 0.315, 0.345], [0.1, 1.145, 0.328, 0.325, 0.36], [0.34, 1.165, 0.3, 0.375, 0.365], [0.5, 1.235, 0.262, 0.35, 0.375],
	[0.63, 1.35, 0.205, 0.285, 0.335], [0.77, 1.49, 0.16, 0.235, 0.275], [0.9, 1.62, 0.13, 0.195, 0.215], [1.02, 1.75, 0.108, 0.16, 0.165],
	[1.1, 1.84, 0.095, 0.12, 0.125], [1.14, 1.88, 0.05, 0.05, 0.05]]
## Pää omassa kehyksessään (origo niskassa): poski, otsa, nenäluu ja turpa.
const KALLO := [[-0.1, 0.0, 0.02, 0.02, 0.03], [-0.07, 0.005, 0.078, 0.072, 0.1], [0.01, -0.01, 0.102, 0.092, 0.16], [0.1, -0.07, 0.098, 0.084, 0.165],
	[0.2, -0.145, 0.076, 0.074, 0.122], [0.3, -0.222, 0.06, 0.064, 0.082], [0.39, -0.292, 0.061, 0.062, 0.074], [0.455, -0.345, 0.056, 0.054, 0.062],
	[0.492, -0.376, 0.034, 0.032, 0.038], [0.502, -0.384, 0.005, 0.005, 0.005]]
const SILMA := Vector3(0.094, 0.0, 0.115)


static func rakenna(isa: Node3D) -> Dictionary:
	var karva := Riista._turkki(0.55, 0.03, 0.9)
	var jouhi := Riista._turkki(1.5, 0.03, 0.35)
	var nahka := Riista._kiilto(NAHKA, 0.55)
	var puna := Riista._kiilto(VIIPURI, 0.6)
	var kulta := Riista._kiilto(MESSINKI, 0.4)
	_osa(isa, "hevonen/runko", func(m: Muoto) -> void: Riista._ruumis(m, RUNKO, karva, 30), _karvan_vari,
		func(p: Vector3) -> float: return smoothstep(0.45, 0.75, p.z))
	_osa(isa, "hevonen/harja", func(m: Muoto) -> void: _harja(m, jouhi), _jouhen_vari, 1.0)
	_osa(isa, "hevonen/valjaat", func(m: Muoto) -> void: _valjaat(m, nahka, puna, kulta))
	# Pää nyökkää niskan ympäri.
	var paa := Node3D.new()
	paa.name = "Paa"
	paa.position = PAA
	isa.add_child(paa)
	_osa(paa, "hevonen/paa", func(m: Muoto) -> void:
		Riista._ruumis(m, KALLO, karva, 26)
		for s: float in [-1.0, 1.0]:
			Riista._silma(m, Vector3(s * (SILMA.x - 0.012), SILMA.y, SILMA.z), 0.021, Color(0.09, 0.05, 0.03), s)
			Riista._korva(m, Vector3(s * 0.055, 0.075, -0.035), Vector3(s * 0.035, 0.15, 0.005), Vector3(s * 0.35, 0.0, 1), 0.032, karva), _paan_vari, 0.0)
	_osa(paa, "hevonen/otsatukka", func(m: Muoto) -> void:
		for k in 9:
			var x := lerpf(-0.04, 0.04, k / 8.0)
			m.putki([Vector3(x * 0.4, 0.085, -0.03), Vector3(x * 0.9, 0.105, 0.035), Vector3(x * 1.3, 0.075, 0.1), Vector3(x * 1.5, 0.02 - 0.012 * (k % 3), 0.17 + 0.01 * (k % 2))],
				func(u: float) -> float: return 0.012 * (1.0 - 0.85 * u * u), jouhi, 6, 4), _jouhen_vari, 1.0)
	_osa(paa, "hevonen/suitset", func(m: Muoto) -> void: _suitset(m, nahka, kulta))
	# Häntä.
	var hanta := Node3D.new()
	hanta.name = "Hanta"
	hanta.position = HANTA
	isa.add_child(hanta)
	_osa(hanta, "hevonen/hanta", func(m: Muoto) -> void: _hanta(m, jouhi), _jouhen_vari, 1.0)
	# Jalat: ravissa vastakkaiset parit samassa tahdissa.
	var jalat := []
	for l: Array in [[-0.185, -0.5, 0.0, true], [0.185, -0.5, PI, true], [-0.19, 0.52, PI, false], [0.19, 0.52, 0.0, false]]:
		var etu: bool = l[3]
		var lonkka := Node3D.new()
		lonkka.position = Vector3(l[0], 1.02 if etu else 1.06, l[1])
		isa.add_child(lonkka)
		_osa(lonkka, "hevonen/%s" % ("etu" if etu else "taka"), func(m: Muoto) -> void: Riista._ruumis(m, ETUJALKA if etu else TAKAJALKA, karva, 18), _jalan_vari, 1.0)
		var polvi := Node3D.new()
		polvi.position = Vector3(0, -0.5, 0) if etu else Vector3(0, -0.52, 0.1)
		lonkka.add_child(polvi)
		_osa(polvi, "hevonen/%s_saari" % ("etu" if etu else "taka"), func(m: Muoto) -> void: _saari(m, etu, karva, jouhi), _saaren_vari, 1.0)
		jalat.append([lonkka, polvi, float(l[2]), etu])
	return {"paa": paa, "hanta": hanta, "jalat": jalat}


## Osa riista.gd:n välimuistiin, käännettynä katsomaan -Z:aan.
static func _osa(isa: Node3D, avain: String, tee: Callable, vari := Callable(), pysty: Variant = 0.0) -> MeshInstance3D:
	var mi := Riista._osa(isa, avain, tee, vari, pysty)
	mi.rotation.y = PI
	return mi


# --- Värit ------------------------------------------------------------------------------------------------------------

static func _karvan_vari(p: Vector3, n: Vector3) -> Color:
	var c := RAUTIAS.lerp(Color(0.55, 0.31, 0.15), 0.6 * smoothstep(0.1, 0.9, n.y))
	c = c.lerp(Color(0.6, 0.4, 0.23), 0.7 * smoothstep(-0.4, -0.95, n.y))  # vaaleampi vatsa
	return c.lerp(Color(0.42, 0.21, 0.1), 0.4 * smoothstep(0.6, 1.0, p.z))


static func _paan_vari(p: Vector3, n: Vector3) -> Color:
	var c := RAUTIAS.lerp(Color(0.53, 0.29, 0.14), 0.5 * smoothstep(0.0, 0.8, n.y))
	# Läsi otsasta turpaan.
	var lev := lerpf(0.032, 0.02, smoothstep(0.1, 0.3, p.z)) + 0.006 * sin(p.z * 40.0)
	c = c.lerp(Color(0.92, 0.89, 0.84), smoothstep(lev + 0.007, lev - 0.004, absf(p.x)) * smoothstep(0.2, 0.5, n.y + n.z * 0.6) * smoothstep(0.045, 0.075, p.z) * smoothstep(0.46, 0.42, p.z))
	c = c.lerp(Color(0.25, 0.17, 0.14), 0.75 * smoothstep(0.36, 0.45, p.z) * smoothstep(0.03, 0.045, absf(p.x) + maxf(-n.y, 0.0) * 0.05))
	var sierain := Vector3(signf(p.x) * 0.052, -0.32, 0.452)
	c = c.lerp(Color(0.05, 0.03, 0.03), smoothstep(0.022, 0.012, Vector3((p.x - sierain.x) * 0.6, (p.y - sierain.y) * 0.75, p.z - sierain.z).length()))
	c = c.lerp(Color(0.18, 0.09, 0.05), 0.6 * smoothstep(0.045, 0.026, p.distance_to(Vector3(signf(p.x) * SILMA.x, SILMA.y, SILMA.z))))
	return c


static func _jouhen_vari(p: Vector3, _n: Vector3) -> Color:
	var s := Riista._sotku(Vector3(roundf(p.z * 26.0), roundf(p.x * 24.0), 3.0))
	return LIINA.lerp(Color(0.62, 0.46, 0.27), 0.55 * s).lerp(Color(0.93, 0.83, 0.62), 0.25 * (1.0 - s))


static func _jalan_vari(p: Vector3, _n: Vector3) -> Color:
	return RAUTIAS.lerp(Color(0.4, 0.21, 0.11), 0.5 * smoothstep(-0.1, -0.5, p.y))


static func _saaren_vari(p: Vector3, _n: Vector3) -> Color:
	if p.y < -0.425 and p.z > -0.02:  # kavio
		return Color(0.24, 0.2, 0.165).lerp(Color(0.13, 0.11, 0.1), smoothstep(-0.44, -0.52, p.y))
	return Color(0.4, 0.21, 0.11).lerp(LIINA, 0.75 * smoothstep(-0.27, -0.4, p.y))


# --- Jouhet -----------------------------------------------------------------------------------------------------------

## Harja: suortuvat kaulan harjanteelta oikealle kyljelle (mallin kehyksessä -x), pinnan päällä ja kärjestä ohenevina.
static func _harja(m: Muoto, mat: Material) -> void:
	var q := Riista._tihea(RUNKO, 8)
	var i0 := 0
	while float(q[i0][0]) < 0.47:
		i0 += 1
	var i1 := q.size() - 10
	for k in 44:
		var f := float(k) / 43.0
		var fi := lerpf(i0, i1, f)
		var a: Array = q[int(fi)]
		var b: Array = q[mini(int(fi) + 1, q.size() - 1)]
		var o := []
		for j in 5:
			o.append(lerpf(a[j], b[j], fi - int(fi)))
		var t := Vector2(float(b[0]) - float(a[0]), float(b[1]) - float(a[1])).normalized()
		var ylos := Vector3(0, t.x, -t.y)
		var kesk := Vector3(0, o[1], o[0])
		var s := Riista._sotku(Vector3(k, 1, 2))
		var alas := lerpf(0.75, 1.25, s) * lerpf(1.5, 2.0, f)  # kulma harjanteelta alas kylkeä pitkin (rad)
		var pts := []
		for h in 6:
			var an := alas * h / 5.0
			var ulos := 0.012 + 0.014 * sin(PI * minf(h / 5.0, 1.0)) + 0.008 * Riista._sotku(Vector3(k, h, 5))
			var p := kesk + Vector3(-sin(an) * (float(o[2]) + ulos), 0, 0) + ylos * cos(an) * (float(o[3 if an < PI / 2.0 else 4]) + ulos)
			p += Vector3(0, -0.05, -0.022) * (h / 5.0) * (0.5 + s)  # jouhet roikkuvat suoraan alas, eivät kohtisuoraan kaulaan
			pts.append(p)
		m.putki(pts, func(u: float) -> float: return 0.021 * (1.0 - 0.8 * u * u) * (0.8 + 0.4 * s), mat, 6, 3)


## Häntä: paksu tyvi, leveä keskeltä ja harveneva kärki lähes kintereisiin.
static func _hanta(m: Muoto, mat: Material) -> void:
	for k in 26:
		var a := TAU * k * 0.382
		var r := sqrt((k + 0.5) / 26.0)
		var ux := cos(a) * r
		var uz := sin(a) * r
		var pit := lerpf(1.02, 0.72, r) + 0.08 * Riista._sotku(Vector3(k, 4, 4))
		m.putki([Vector3(ux * 0.018, 0.012 + uz * 0.018, 0.04), Vector3(ux * 0.032, -0.02 + uz * 0.012, -0.075), Vector3(ux * 0.05, -0.17, -0.125 + uz * 0.045),
			Vector3(ux * 0.078, -0.45, -0.145 + uz * 0.062), Vector3(ux * 0.075, -0.45 - (pit - 0.45) * 0.6, -0.14 + uz * 0.055), Vector3(ux * 0.045, -pit, -0.12 + uz * 0.03)],
			func(u: float) -> float: return 0.021 * sin(PI * clampf(0.22 + u * 0.75, 0.0, 1.0)) + 0.002, mat, 6, 3)


# --- Jalat ------------------------------------------------------------------------------------------------------------

const ETUJALKA := [[-0.03, 0.3, 0.03, 0.05, 0.05], [-0.01, 0.21, 0.08, 0.14, 0.12], [0.0, 0.06, 0.1, 0.165, 0.15], [-0.02, -0.1, 0.088, 0.115, 0.12],
	[-0.02, -0.25, 0.064, 0.076, 0.075], [-0.006, -0.39, 0.047, 0.052, 0.052], [0.0, -0.47, 0.052, 0.056, 0.052], [0.0, -0.53, 0.046, 0.048, 0.047], [0.0, -0.565, 0.02, 0.02, 0.02]]
const TAKAJALKA := [[-0.04, 0.31, 0.03, 0.07, 0.07], [-0.02, 0.21, 0.072, 0.17, 0.17], [0.0, 0.03, 0.118, 0.225, 0.22], [0.045, -0.13, 0.11, 0.18, 0.185],
	[0.02, -0.28, 0.076, 0.105, 0.11], [-0.055, -0.41, 0.05, 0.06, 0.062], [-0.098, -0.49, 0.047, 0.055, 0.062], [-0.104, -0.55, 0.042, 0.047, 0.047], [-0.104, -0.585, 0.018, 0.018, 0.018]]


## Sääri polvesta tai kintereestä kavioon, vuohiskarvat takana.
static func _saari(m: Muoto, etu: bool, karva: Material, jouhi: Material) -> void:
	var y := 0.0 if etu else -0.02
	Riista._ruumis(m, [[0.0, 0.05, 0.022, 0.022, 0.022], [0.002, 0.01, 0.048, 0.05, 0.048], [0.0, -0.07, 0.039, 0.041, 0.041], [0.0, -0.2, 0.034, 0.036, 0.039],
		[0.002, -0.3 + y, 0.037, 0.039, 0.043], [0.008, -0.355 + y, 0.045, 0.046, 0.053], [0.032, -0.405 + y, 0.038, 0.04, 0.042], [0.05, -0.44 + y, 0.044, 0.048, 0.044], [0.056, -0.46 + y, 0.03, 0.03, 0.03]], karva, 16)
	var r := []
	for e: Array in [[0.05, -0.43, 0.046, 0.05, 0.045], [0.062, -0.465, 0.053, 0.063, 0.05], [0.076, -0.512, 0.06, 0.076, 0.056], [0.077, -0.52, 0.056, 0.071, 0.053]]:
		r.append(Muoto.soikio(Vector3(0, float(e[1]) + y, e[0]), Vector3(e[2], 0, 0), Vector3(0, 0, e[3]), 18, 2.2, Vector3(0, 0, -float(e[4]))))
	m.loft(r, karva)
	for k in 9:
		var a := lerpf(-1.25, 1.25, k / 8.0)
		var u := Vector3(sin(a), 0, -cos(a))
		m.putki([Vector3(0, -0.31 + y, 0.004) + u * 0.034, Vector3(0, -0.36 + y, 0.0) + u * 0.058, Vector3(0, -0.41 + y, 0.004) + u * 0.066, Vector3(0, -0.45 + y - 0.008 * (k % 3), 0.012) + u * 0.06],
			func(t: float) -> float: return 0.0125 * (1.0 - 0.8 * t * t), jouhi, 6, 3)


# --- Valjaat ----------------------------------------------------------------------------------------------------------

## Poikkileikkaus linjan kohdassa z: [keskikohta, ylös-suunta, puolileveys, ylös, alas].
static func _leikkaus(linja: Array, z: float) -> Array:
	var q := Riista._tihea(linja, 8)
	var i := 0
	while i < q.size() - 2 and float(q[i + 1][0]) < z:
		i += 1
	var a: Array = q[i]
	var b: Array = q[i + 1]
	var f := clampf((z - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.0001), 0.0, 1.0)
	var t := Vector2(float(b[0]) - float(a[0]), float(b[1]) - float(a[1])).normalized()
	return [Vector3(0, lerpf(a[1], b[1], f), z), Vector3(0, t.x, -t.y), lerpf(a[2], b[2], f), lerpf(a[3], b[3], f), lerpf(a[4], b[4], f)]


## Hihna kappaleen ympäri linjan kohdassa z: leveys pitkin linjaa ja paksuus ihosta ulos.
static func _vyo(m: Muoto, linja: Array, z: float, leveys: float, paksuus: float, mat: Material, n := 30) -> void:
	var e := _leikkaus(linja, z)
	var ylos: Vector3 = e[1]
	var pit := Vector3(0, -ylos.z, ylos.y)
	var r := []
	for k: Array in [[-0.5, 0.0], [-0.5, 0.8], [-0.35, 1.0], [0.35, 1.0], [0.5, 0.8], [0.5, 0.0]]:
		var u: float = -0.002 + (paksuus + 0.002) * float(k[1])
		r.append(Muoto.soikio((e[0] as Vector3) + pit * leveys * float(k[0]), Vector3(float(e[2]) + u, 0, 0), ylos * (float(e[3]) + u), n, 2.0, -ylos * (float(e[4]) + u)))
	m.hila(r, mat)


static func _valjaat(m: Muoto, nahka: Material, puna: Material, kulta: Material) -> void:
	# Länget: pehmustettu rengas kaulan tyvellä ja puiset rinnuspuut sen etureunassa.
	var e := _leikkaus(RUNKO, 0.6)
	var ylos: Vector3 = e[1]
	var pit := Vector3(0, -ylos.z, ylos.y)
	var keha := Muoto.soikio(e[0], Vector3(float(e[2]) + 0.035, 0, 0), ylos * (float(e[3]) + 0.045), 28, 2.0, -ylos * (float(e[4]) + 0.035))
	m.putki(Array(keha), 0.045, nahka, 12, 1, true)
	for s: float in [-1.0, 1.0]:
		var pts := []
		for k in 9:
			var a := lerpf(1.5, -1.32, k / 8.0)
			var y := sin(a)
			pts.append((e[0] as Vector3) + pit * 0.045 + Vector3(s * cos(a) * (float(e[2]) + 0.07), 0, 0) + ylos * y * ((float(e[3]) if y > 0.0 else float(e[4])) + 0.075))
		pts.push_front((pts[0] as Vector3) + ylos * 0.07 + Vector3(s * 0.02, 0, 0))
		m.putki(pts, func(u: float) -> float: return 0.02 + 0.007 * sin(PI * u), puna, 10, 4)
		# Rahe längestä aisaan ja luokin päähän.
		m.putki([Vector3(s * 0.3, 1.2, 0.68), Vector3(s * 0.4, 1.15, 0.69), Vector3(s * LUOKKI_X, 1.12, 0.67)], 0.014, nahka, 8, 4)
	# Luokki: koivuinen kaari säkän yllä, messinkirenkaat ja aisakello.
	var kaari := []
	for k in 13:
		var a := PI * k / 12.0
		kaari.append(Vector3(cos(a) * LUOKKI_X * (1.0 + 0.05 * sin(a)), 1.02 + pow(sin(a), 0.85) * 1.08, 0.66))
	m.putki(kaari, func(u: float) -> float: return 0.026 + 0.012 * sin(PI * u), puna, 12, 4)
	var tihea := Muoto.kaari(kaari, 4)
	for k in [7, 13, 19, 29, 35, 41]:
		var p := tihea[k]
		var d := (tihea[k + 1] - tihea[k - 1]).normalized()
		m.sorvi(p - d * 0.012, d, [Vector2(0.03, 0), Vector2(0.041, 0.003), Vector2(0.041, 0.021), Vector2(0.03, 0.024)], kulta, 14)
	m.sorvi(Vector3(0, 2.075, 0.66), Vector3.DOWN, [Vector2(0, -0.012), Vector2(0.012, 0), Vector2(0.024, 0.02), Vector2(0.032, 0.05), Vector2(0.046, 0.085), Vector2(0.044, 0.09), Vector2(0.03, 0.055), Vector2(0, 0.03)], kulta, 16)
	# Satula, mahavyö ja aisankannattimet.
	_vyo(m, RUNKO, 0.2, 0.055, 0.012, nahka, 34)
	var su := _leikkaus(RUNKO, 0.2)
	var kerrokset := []
	for r: Array in [[-0.12, 0.004], [-0.115, 0.032], [0.115, 0.032], [0.12, 0.004]]:
		var pinta := PackedVector3Array()
		for k in 15:
			var a := lerpf(-1.0, 1.0, k / 14.0)
			pinta.append((su[0] as Vector3) + Vector3(sin(a) * (float(su[2]) + float(r[1])), cos(a) * (float(su[3]) + float(r[1])), r[0]))
		for k in 15:
			var a := lerpf(1.0, -1.0, k / 14.0)
			pinta.append((su[0] as Vector3) + Vector3(sin(a) * (float(su[2]) - 0.01), cos(a) * (float(su[3]) - 0.01), r[0]))
		kerrokset.append(pinta)
	m.loft(kerrokset, puna)
	for s: float in [-1.0, 1.0]:
		m.putki([Vector3(s * 0.27, 1.36, 0.2), Vector3(s * 0.4, 1.22, 0.24), Vector3(s * 0.478, 1.06, 0.3)], 0.013, nahka, 8, 4)
		m.sorvi(Vector3(s * 0.478, 1.06, 0.27), Vector3(0, 0, 1), [Vector2(0.036, 0), Vector2(0.05, 0.004), Vector2(0.05, 0.056), Vector2(0.036, 0.06)], nahka, 14)


static func _suitset(m: Muoto, nahka: Material, kulta: Material) -> void:
	_vyo(m, KALLO, 0.27, 0.026, 0.006, nahka, 24)   # turpahihna
	_vyo(m, KALLO, 0.0, 0.024, 0.006, nahka, 24)    # niska- ja leukahihna
	var e := _leikkaus(KALLO, 0.27)
	var f := _leikkaus(KALLO, 0.0)
	for s: float in [-1.0, 1.0]:
		m.putki([(e[0] as Vector3) + Vector3(s * (float(e[2]) + 0.005), 0, 0), Vector3(s * 0.093, -0.115, 0.16), (f[0] as Vector3) + Vector3(s * (float(f[2]) + 0.006), -0.04, 0)], 0.009, nahka, 8, 4)
		# Kuolainrengas, johon ohjas kiinnittyy.
		var kesk := Vector3(s * 0.078, -0.265, 0.31)
		var rengas := []
		for k in 12:
			var a := TAU * k / 12.0
			rengas.append(kesk + Vector3(0, cos(a), sin(a)) * 0.032)
		m.putki(rengas, 0.0055, kulta, 6, 1, true)
	m.putki([Vector3(-0.078, -0.272, 0.32), Vector3(0, -0.275, 0.33), Vector3(0.078, -0.272, 0.32)], 0.007, kulta, 6, 3)
