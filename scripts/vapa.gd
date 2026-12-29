extends RefCounted
## Virveli: korkkikahva, avokela vavan alla, musta vapa ja vapalenkit. Tyvi origossa, kärki +Y:ssä korkeudella PITUUS ja vavan
## alapuoli -Z. Kädet kohtiin OIKEA ja VASEN (y, säde). Verkko lasketaan kerran.

const Lukko := preload("res://scripts/lukko.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Vehicles := preload("res://scripts/vehicles.gd")

const PITUUS := 2.6
const OIKEA := Vector2(0.4, 0.013)
const VASEN := Vector2(0.155, 0.0135)
## Muut vavat: pituus ja otekohdat (y, säde). Bamburuokossa on naruksi punottu kahva, perhovavassa korkkikahva kelan yläpuolella.
const ONKI := {"pituus": 3.4, "oikea": Vector2(0.42, 0.0165), "vasen": Vector2(0.21, 0.0175)}
const PERHO := {"pituus": 2.7, "oikea": Vector2(0.215, 0.0125), "vasen": Vector2(0.0, 0.004)}  # vasen käsi siimassa
const PERHO_LENKKI := 0.72  # ensimmäinen siimalenkki

static var _verkot := {}


static func virveli(parent: Node3D) -> Node3D:
	return _aseta(parent, "Virveli", _laske)


## Kolmiosainen bamburuoko: solmut, messinkiholkit, punottu kahva, kumitulppa ja siimasilmukka kärjessä.
static func onki(parent: Node3D) -> Node3D:
	return _aseta(parent, "Onki", _laske_onki)


## Kaksiosainen perhovapa: korkkikahva, puinen kelan istuin, perhokela vihreine siimoineen ja käärmelenkit.
static func perho(parent: Node3D) -> Node3D:
	return _aseta(parent, "Perhovapa", _laske_perho)


static func _aseta(parent: Node3D, nimi: String, laske: Callable) -> Node3D:
	var m: ArrayMesh = Lukko.hae(_verkot, nimi) if Lukko.on(_verkot, nimi) else null
	if m == null:
		m = laske.call()
		Lukko.aseta(_verkot, nimi, m)
	var mi := MeshInstance3D.new()
	mi.name = nimi
	mi.mesh = m
	parent.add_child(mi)
	return mi


static func _laske() -> ArrayMesh:
	var u := Muoto.new()
	var korkki := Vehicles._mat("vapa_korkki", Color(0.72, 0.52, 0.33), 0.0, 0.85)
	var musta := Vehicles._mat("vapa_musta", Color(0.05, 0.05, 0.06), 0.1, 0.35)
	var teras := Vehicles._mat("vapa_teras", Color(0.7, 0.71, 0.73), 0.5, 0.3)
	var ylos := Vector3.UP
	u.sorvi(Vector3.ZERO, ylos, [Vector2(0, 0), Vector2(0.012, 0), Vector2(0.0148, 0.004), Vector2(0.0148, 0.016), Vector2(0.0135, 0.02)], musta, 14)
	u.sorvi(Vector3.ZERO, ylos, [Vector2(0.0135, 0.02), Vector2(0.0135, 0.19), Vector2(0.012, 0.2)], korkki, 14)
	u.sorvi(Vector3.ZERO, ylos, [Vector2(0.012, 0.2), Vector2(0.0125, 0.21), Vector2(0.0105, 0.215), Vector2(0.0105, 0.325), Vector2(0.0125, 0.33), Vector2(0.0125, 0.34)], musta, 14)
	u.sorvi(Vector3.ZERO, ylos, [Vector2(0.0125, 0.34), Vector2(0.013, 0.35), Vector2(0.013, 0.45), Vector2(0.0075, 0.48), Vector2(0.0055, 0.482)], korkki, 14)
	u.sorvi(Vector3.ZERO, ylos, [Vector2(0.0055, 0.482), Vector2(0.004, 1.2), Vector2(0.0025, 1.9), Vector2(0.0012, PITUUS), Vector2(0, PITUUS)], musta, 8)
	for g: Vector2 in [Vector2(0.75, 0.016), Vector2(1.1, 0.0115), Vector2(1.45, 0.0085), Vector2(1.8, 0.0065), Vector2(2.12, 0.005), Vector2(2.38, 0.0042), Vector2(PITUUS - 0.004, 0.0035)]:
		var c := Vector3(0, g.x, -g.y - 0.0055)
		var rengas := []
		for i in 12:
			var a := TAU * i / 12.0
			rengas.append(c + Vector3(sin(a), 0, cos(a)) * g.y)
		u.putki(rengas, 0.0011, teras, 5, 1, true)
		u.tanko(Vector3(0, g.x - 0.014, -0.0035), c + Vector3(0, 0, g.y), 0.001, teras, -1.0, 5)
		u.sorvi(Vector3(0, g.x - 0.018, 0), ylos, [Vector2(0.0035, 0), Vector2(0.0058, 0.002), Vector2(0.0058, 0.016), Vector2(0.0035, 0.018)], Vehicles._mat("vapa_puna", Color(0.5, 0.06, 0.05), 0.1, 0.4), 8)
	# Avokela: jalka, runko, puola siimoineen, kaari ja kampi vasemmalla.
	u.runko([[-0.002, 0.312, 0.228, 0.006], [-0.0135, 0.306, 0.234, 0.007]], musta, 12, 4.0)
	u.runko([[-0.013, 0.282, 0.258, 0.0055], [-0.036, 0.276, 0.255, 0.005], [-0.052, 0.272, 0.244, 0.009]], musta, 12, 3.0)
	u.sorvi(Vector3(0, 0.212, -0.071), ylos, [Vector2(0, 0), Vector2(0.012, 0.002), Vector2(0.02, 0.012), Vector2(0.0235, 0.034), Vector2(0.0235, 0.062), Vector2(0.021, 0.066)], musta, 16)
	u.sorvi(Vector3(0, 0.278, -0.071), ylos, [Vector2(0.0245, 0), Vector2(0.0245, 0.012), Vector2(0.021, 0.0135)], teras, 18)
	u.sorvi(Vector3(0, 0.291, -0.071), ylos, [Vector2(0.0185, 0), Vector2(0.0185, 0.021)], Vehicles._mat("vapa_siima", Color(0.72, 0.8, 0.62), 0.0, 0.4), 16)
	u.sorvi(Vector3(0, 0.312, -0.071), ylos, [Vector2(0.0185, 0), Vector2(0.0225, 0.002), Vector2(0.0225, 0.0045), Vector2(0.014, 0.008), Vector2(0.008, 0.0135), Vector2(0, 0.0145)], teras, 16)
	u.putki([Vector3(0.0255, 0.284, -0.071), Vector3(0.031, 0.302, -0.079), Vector3(0.022, 0.32, -0.094), Vector3(0, 0.326, -0.1), Vector3(-0.022, 0.32, -0.094), Vector3(-0.031, 0.302, -0.079), Vector3(-0.0255, 0.284, -0.071)], 0.0014, teras, 6, 4)
	u.tanko(Vector3(-0.018, 0.246, -0.071), Vector3(-0.045, 0.246, -0.071), 0.0042, teras)
	u.putki([Vector3(-0.045, 0.246, -0.071), Vector3(-0.052, 0.236, -0.075), Vector3(-0.054, 0.206, -0.086)], 0.0036, teras, 8, 4)
	u.sorvi(Vector3(-0.05, 0.204, -0.087), Vector3(-1, 0, 0), [Vector2(0, 0), Vector2(0.006, 0.001), Vector2(0.0085, 0.01), Vector2(0.0085, 0.022), Vector2(0.006, 0.028), Vector2(0, 0.029)], musta, 12)
	return u.verkko()


static func _laske_onki() -> ArrayMesh:
	var u := Muoto.new()
	var ylos := Vector3.UP
	var ruoko := Vehicles._mat("vapa_bambu", Color(0.74, 0.58, 0.29), 0.0, 0.42)
	var solmu := Vehicles._mat("vapa_bambusolmu", Color(0.40, 0.27, 0.12), 0.0, 0.6)
	var messinki := Vehicles._mat("vapa_messinki", Color(0.78, 0.60, 0.28), 0.8, 0.32)
	var naru := Vehicles._mat("vapa_naru", Color(0.20, 0.22, 0.17), 0.0, 0.9)
	var musta := Vehicles._mat("vapa_musta", Color(0.05, 0.05, 0.06), 0.1, 0.35)
	var pit: float = ONKI.pituus
	var sade := func(y: float) -> float: return lerpf(0.0142, 0.0022, pow(y / pit, 0.85))
	u.sorvi(Vector3.ZERO, ylos, [Vector2(0, -0.004), Vector2(0.013, -0.004), Vector2(0.0165, 0.002), Vector2(0.0165, 0.022), Vector2(0.0145, 0.026)], musta, 14)
	# Ruoko: solmuvälit lyhenevät tyvessä; solmussa paksunnos ja tumma rengas.
	var prof := [Vector2(sade.call(0.0), 0.0)]
	var y := 0.075
	var vali := 0.105
	while y < pit - 0.05:
		var r: float = sade.call(y)
		prof.append_array([Vector2(r * 0.985, y - 0.010), Vector2(r * 1.10, y - 0.002), Vector2(r * 1.12, y + 0.001), Vector2(r * 0.97, y + 0.006), Vector2(r, y + 0.03)])
		if y > 0.56:
			u.sorvi(Vector3(0, y, 0), ylos, [Vector2(r * 1.11, -0.0022), Vector2(r * 1.15, -0.0005), Vector2(r * 1.13, 0.0016), Vector2(r * 1.02, 0.0026)], solmu, 9)
		y += vali
		vali = minf(vali * 1.07, 0.21)
	prof.append_array([Vector2(sade.call(pit), pit), Vector2(0, pit)])
	u.sorvi(Vector3.ZERO, ylos, prof, ruoko, 10)
	for h: float in [pit / 3.0, pit * 2.0 / 3.0]:  # liitosholkit
		var r: float = float(sade.call(h)) * 1.12
		u.sorvi(Vector3(0, h, 0), ylos, [Vector2(r, -0.036), Vector2(r * 1.14, -0.035), Vector2(r * 1.14, -0.030), Vector2(r * 1.05, -0.029), Vector2(r * 1.05, 0.024), Vector2(r * 1.14, 0.025), Vector2(r * 1.14, 0.031), Vector2(r, 0.032)], messinki, 14)
	# Punottu kahva: kierteinen naru.
	var kierre := []
	var kierroksia := 86
	for i in kierroksia * 10 + 1:
		var a := TAU * i / 10.0
		var t := float(i) / (kierroksia * 10)
		kierre.append(Vector3(cos(a) * 0.0152, lerpf(0.030, 0.520, t), sin(a) * 0.0152))
	u.sorvi(Vector3.ZERO, ylos, [Vector2(0.0140, 0.028), Vector2(0.0156, 0.030), Vector2(0.0156, 0.520), Vector2(0.0130, 0.523)], naru, 14)
	u.putki(kierre, 0.0021, naru, 4, 1)
	# Siima: silmukka kärjessä ja vyyhti kahvan yläpuolella kahdessa pinteessä.
	var teras := Vehicles._mat("vapa_teras", Color(0.7, 0.71, 0.73), 0.5, 0.3)
	var ren := []
	for i in 10:
		ren.append(Vector3(0, pit + 0.004 + cos(TAU * i / 10.0) * 0.0045, sin(TAU * i / 10.0) * 0.0045))
	u.putki(ren, 0.0009, teras, 5, 1, true)
	return u.verkko()


static func _laske_perho() -> ArrayMesh:
	var u := Muoto.new()
	var ylos := Vector3.UP
	var korkki := Vehicles._mat("vapa_korkki", Color(0.72, 0.52, 0.33), 0.0, 0.85)
	var musta := Vehicles._mat("vapa_musta", Color(0.05, 0.05, 0.06), 0.1, 0.35)
	var teras := Vehicles._mat("vapa_teras", Color(0.7, 0.71, 0.73), 0.5, 0.3)
	var puu := Vehicles._mat("vapa_puu", Color(0.27, 0.12, 0.055), 0.0, 0.3)
	var blankki := Vehicles._mat("vapa_ruskea", Color(0.20, 0.085, 0.035), 0.1, 0.25)
	var siima := Vehicles._mat("vapa_perhosiima", Color(0.62, 0.74, 0.22), 0.0, 0.4)
	var sido := Vehicles._mat("vapa_puna", Color(0.5, 0.06, 0.05), 0.1, 0.4)
	var pit: float = PERHO.pituus
	# Kelan istuin: metalliset renkaat ja puinen täyte.
	u.sorvi(Vector3.ZERO, ylos, [Vector2(0, 0), Vector2(0.0095, 0), Vector2(0.0118, 0.003), Vector2(0.0118, 0.020), Vector2(0.0098, 0.021)], teras, 16)
	u.sorvi(Vector3.ZERO, ylos, [Vector2(0.0098, 0.021), Vector2(0.0098, 0.098)], puu, 16)
	u.sorvi(Vector3.ZERO, ylos, [Vector2(0.0098, 0.064), Vector2(0.0116, 0.065), Vector2(0.0116, 0.077), Vector2(0.0098, 0.078)], teras, 16)
	u.sorvi(Vector3.ZERO, ylos, [Vector2(0.0098, 0.096), Vector2(0.0122, 0.097), Vector2(0.0122, 0.106)], teras, 16)
	# Kahva: täyteläinen, molemmista päistä levenevä korkki.
	u.sorvi(Vector3.ZERO, ylos, [Vector2(0.0122, 0.106), Vector2(0.0138, 0.112), Vector2(0.0132, 0.135), Vector2(0.0118, 0.165), Vector2(0.0126, 0.215), Vector2(0.0122, 0.245), Vector2(0.0108, 0.262), Vector2(0.0122, 0.276), Vector2(0.0118, 0.283), Vector2(0.0050, 0.286)], korkki, 18)
	u.sorvi(Vector3.ZERO, ylos, [Vector2(0.0050, 0.285), Vector2(0.0047, 0.60), Vector2(0.0038, 1.36), Vector2(0.0022, 2.1), Vector2(0.0010, pit), Vector2(0, pit)], blankki, 8)
	u.sorvi(Vector3(0, 1.36, 0), ylos, [Vector2(0.0038, -0.035), Vector2(0.0052, -0.034), Vector2(0.0050, 0.030), Vector2(0.0037, 0.032)], sido, 10)
	for i in 9:  # käärmelenkit ja kärkilenkki
		var y := lerpf(0.72, pit - 0.004, pow(i / 8.0, 0.85))
		var r := lerpf(0.0060, 0.0030, i / 8.0)
		var rv := lerpf(0.0047, 0.0012, y / pit)
		u.putki([Vector3(0, y - r * 2.6, -rv), Vector3(r * 0.5, y - r, -rv - r * 0.5), Vector3(r, y - r * 0.2, -rv - r * 1.5), Vector3(-r, y + r * 0.2, -rv - r * 1.5), Vector3(-r * 0.5, y + r, -rv - r * 0.5), Vector3(0, y + r * 2.6, -rv)], 0.0006, teras, 5, 3)
		for s: float in [-1.0, 1.0]:
			u.sorvi(Vector3(0, y + s * r * 2.3 - 0.006, 0), ylos, [Vector2(rv, 0), Vector2(rv + 0.0009, 0.001), Vector2(rv + 0.0009, 0.011), Vector2(rv, 0.012)], sido, 8)
	# Perhokela: reiällinen kehikko, siima puolalla ja kampi; akseli X, istuimen alla (-Z).
	var c := Vector3(0, 0.052, -0.056)
	u.runko([[-0.0085, 0.080, 0.024, 0.0055], [-0.0125, 0.076, 0.028, 0.0060]], musta, 12, 4.0)
	u.tanko(Vector3(0, 0.052, -0.010), Vector3(0, 0.052, -0.020), 0.0055, musta, -1.0, 10)
	var x := Vector3.RIGHT
	for s: float in [-1.0, 1.0]:
		u.sorvi(c + x * s * 0.0135, x * s, [Vector2(0.0330, -0.0020), Vector2(0.0375, -0.0015), Vector2(0.0385, 0.0005), Vector2(0.0370, 0.0024), Vector2(0.0315, 0.0026), Vector2(0.0300, 0.0010)], musta, 28)
		for i in 8:  # puolat, joiden välistä siima näkyy
			var a := TAU * i / 8.0
			var d := Vector3(0, cos(a), sin(a))
			u.tanko(c + x * s * 0.0138 + d * 0.008, c + x * s * 0.0138 + d * 0.031, 0.0021, musta, -1.0, 6)
		u.sorvi(c + x * s * 0.0135, x * s, [Vector2(0.0100, -0.001), Vector2(0.0100, 0.0025), Vector2(0.0070, 0.0045), Vector2(0, 0.0048)], teras, 16)
	u.sorvi(c - x * 0.0115, x, [Vector2(0.004, 0), Vector2(0.0290, 0.0), Vector2(0.0298, 0.0115), Vector2(0.0290, 0.0230), Vector2(0.004, 0.0230)], siima, 24)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		var d := Vector3(0, cos(a), sin(a)) * 0.0372
		u.tanko(c + d - x * 0.0135, c + d + x * 0.0135, 0.0019, musta, -1.0, 6)
	u.sorvi(c + Vector3(-0.0160, -0.020, 0.0), -x, [Vector2(0.0030, 0), Vector2(0.0042, 0.003), Vector2(0.0052, 0.014), Vector2(0.0040, 0.0185), Vector2(0, 0.019)], korkki, 12)
	return u.verkko()
