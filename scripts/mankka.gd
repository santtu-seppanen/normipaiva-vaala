extends RefCounted
## Iso kasettimankka (tuparit, Kalajoen ranta) ja kannettava harjoitusvahvistin (Kalan koju). Esikuva: 90-luvun kaksipesäinen
## kasettiradio (Crown SZ-K220): pyöristetyt päädyt, kaksi luukkua, asteikko, näppäinrivit, taittokahva ja teleskooppiantenni.
## Verkot tehdään kerran (pikkuesineet.gd _osa). Kuvat: tools/testit/mallikuvat.tscn --malli=mankka,treenivahvistin.

const B := preload("res://scripts/build.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Pikku := preload("res://scripts/pikkuesineet.gd")
const Varusteet := preload("res://scripts/porukan_varusteet.gd")

const LEV := 0.52
const KORK := 0.205
const SYV := 0.135
const KAIUTIN_X := 0.172
const KAIUTIN_Y := 0.092
const KAIUTIN_R := 0.070


static func _ritila(jako: float, u := Vector3.RIGHT, v := Vector3.UP, vari := Color(0.10, 0.10, 0.11)) -> ShaderMaterial:
	return B.shader_mat("res://shaders/reikapelti.gdshader", {"jako": jako, "akseli_u": u, "akseli_v": v, "vari": vari})


## Juuri pohjan keskellä, etu +Z. Metat: kartiot (2 solmua, lepo position.z = 0, liike +Z), valot (6 lediä).
static func mankka(kuori := Color(0.44, 0.45, 0.48)) -> Node3D:
	var n := Node3D.new()
	n.name = "Mankka"
	Pikku._osa(n, "mankka%s" % kuori.to_html(), func(m: Muoto) -> void: _runko(m, kuori))
	Pikku._osa(n, "mankka_teksti", _tekstit)
	var kartiot := []
	for s: float in [-1.0, 1.0]:
		var k := Node3D.new()
		k.position = Vector3(s * KAIUTIN_X, KAIUTIN_Y, 0.0)
		n.add_child(k)
		Pikku._osa(k, "mankka_kartio", _kartio)
		kartiot.append(k)
	var valot := []
	for i in 6:
		var led := MeshInstance3D.new()
		led.mesh = B.boxm(Vector3(0.0085, 0.0045, 0.002))
		led.position = Vector3(-0.0525 + i * 0.012, 0.1435, SYV / 2.0 + 0.0022)
		led.material_override = B.unshaded(Color(0.12, 0.14, 0.12))
		n.add_child(led)
		valot.append(led)
	n.set_meta("kartiot", kartiot)
	n.set_meta("valot", valot)
	return n


static func _runko(m: Muoto, kuori: Color) -> void:
	var muovi := Varusteet.kiilto(kuori, 0.0, 0.42)
	var vaalea := Varusteet.kiilto(Color(0.085, 0.086, 0.094), 0.0, 0.38)
	var tumma := Varusteet.kiilto(Color(0.052, 0.052, 0.058), 0.0, 0.42)
	var musta := Varusteet.kiilto(Color(0.018, 0.018, 0.02), 0.0, 0.35)
	var kromi := Varusteet.kiilto(Color(0.78, 0.79, 0.81), 0.9, 0.22)
	var hopea := Varusteet.kiilto(Color(0.55, 0.56, 0.58), 0.6, 0.35)
	var lasi := Varusteet.kiilto(Color(0.035, 0.032, 0.03), 0.0, 0.06)
	var z := SYV / 2.0
	# Kuori: vaakaleikkaukset pohjasta kanteen, päädyt pyöreät.
	var r := []
	for q: Array in [[0.006, 0.93, 0.86], [0.008, 0.965, 0.94], [0.016, 0.99, 0.985], [0.03, 1.0, 1.0], [0.165, 1.0, 1.0], [0.186, 0.99, 0.97], [0.198, 0.965, 0.90], [KORK, 0.92, 0.80]]:
		var ring := Muoto.soikio(Vector3(0, q[0], 0), Vector3(LEV / 2.0 * q[1], 0, 0), Vector3(0, 0, z * q[2]), 56, 7.0)
		ring.reverse()
		r.append(ring)
	m.loft(r, muovi, true, 32.0)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			m.tanko(Vector3(sx * 0.2, 0.0, sz * 0.04), Vector3(sx * 0.2, 0.01, sz * 0.04), 0.012, musta, -1.0, 14)
	# Kaiutinpaneelit reikäpeltinä ja kaiutinrenkaat.
	for s: float in [-1.0, 1.0]:
		Pikku.laatta(m, s * KAIUTIN_X, 0.094, Vector2(0.158, 0.152), z + 0.0018, 0.003, _ritila(0.0042, Vector3.RIGHT, Vector3.UP, Color(0.17, 0.172, 0.18)), 0.018)
		m.sorvi(Vector3(s * KAIUTIN_X, KAIUTIN_Y, z), Vector3.BACK, [Vector2(KAIUTIN_R - 0.006, 0.0), Vector2(KAIUTIN_R + 0.0035, 0.0), Vector2(KAIUTIN_R + 0.003, 0.007), Vector2(KAIUTIN_R - 0.001, 0.0095), Vector2(KAIUTIN_R - 0.005, 0.0075), Vector2(KAIUTIN_R - 0.006, 0.0)], hopea, 48)
		m.sorvi(Vector3(s * KAIUTIN_X, KAIUTIN_Y, z), Vector3.BACK, [Vector2(0, 0.0), Vector2(KAIUTIN_R - 0.004, 0.0), Vector2(KAIUTIN_R - 0.004, 0.0025), Vector2(0, 0.0025)], musta, 40)
		for k in 4:
			var a := PI / 4.0 + k * PI / 2.0
			m.sorvi(Vector3(s * KAIUTIN_X + cos(a) * 0.081, KAIUTIN_Y + sin(a) * 0.076, z + 0.0015), Vector3.BACK, [Vector2(0.0036, 0), Vector2(0.0034, 0.0013), Vector2(0.0012, 0.0016), Vector2(0, 0.0010)], kromi, 12)
	# Keskiosa: etulevy, kaksi kasettiluukkua, joiden ikkunoista näkyy kasetti ja kelat.
	Pikku.laatta(m, 0.0, 0.094, Vector2(0.178, 0.152), z + 0.0012, 0.0022, vaalea, 0.006)
	for s: float in [-1.0, 1.0]:
		var x := s * 0.0445
		Pikku.laatta(m, x, 0.065, Vector2(0.084, 0.086), z + 0.0042, 0.0045, tumma, 0.005)
		Pikku.laatta(m, x, 0.073, Vector2(0.066, 0.036), z + 0.0050, 0.0016, musta, 0.012, 0.0007)
		Pikku.laatta(m, x, 0.073, Vector2(0.060, 0.030), z + 0.0052, 0.0010, lasi, 0.010, 0.0004)
		Pikku.laatta(m, x, 0.0785, Vector2(0.050, 0.013), z + 0.0055, 0.0008, Varusteet.kiilto(Color(0.80, 0.77, 0.68) if s < 0.0 else Color(0.62, 0.20, 0.16), 0.0, 0.5), 0.002, 0.0003)
		for h: float in [-1.0, 1.0]:
			var kk := Vector3(x + h * 0.0135, 0.0665, z + 0.0050)
			m.sorvi(kk, Vector3.BACK, [Vector2(0.0030, 0.0), Vector2(0.0056, 0.0), Vector2(0.0056, 0.0012), Vector2(0.0030, 0.0012), Vector2(0.0030, 0.0)], Varusteet.kiilto(Color(0.86, 0.86, 0.84), 0.0, 0.4), 18)
			for k in 3:
				var a := k * TAU / 3.0 + h
				m.tanko(kk + Vector3(cos(a), sin(a), 0) * 0.0032 + Vector3(0, 0, 0.0006), kk + Vector3(cos(a), sin(a), 0) * 0.0016 + Vector3(0, 0, 0.0006), 0.0005, Varusteet.kiilto(Color(0.86, 0.86, 0.84), 0.0, 0.4), -1.0, 5)
		Pikku.laatta(m, x, 0.0305, Vector2(0.050, 0.0065), z + 0.0062, 0.0030, vaalea, 0.003)  # avausuurre
	# Asteikko ja viisi liukusäädintä.
	Pikku.laatta(m, 0.0, 0.1585, Vector2(0.168, 0.0165), z + 0.0022, 0.0020, lasi, 0.003, 0.0006)
	m.tanko(Vector3(0.027, 0.1525, z + 0.0025), Vector3(0.027, 0.1645, z + 0.0025), 0.0007, Varusteet.kiilto(Color(0.95, 0.22, 0.08), 0.0, 0.4), -1.0, 6)
	Pikku.laatta(m, 0.0, 0.129, Vector2(0.168, 0.036), z + 0.0021, 0.0018, musta, 0.003, 0.0006)
	for i in 5:
		var x := 0.030 + i * 0.0115
		Pikku.laatta(m, x, 0.129, Vector2(0.0018, 0.028), z + 0.0023, 0.0006, Varusteet.kiilto(Color(0.004, 0.004, 0.004), 0.0, 0.9), 0.0008, 0.0002)
		Pikku.laatta(m, x, 0.129 + [0.007, 0.002, -0.004, 0.001, 0.008][i], Vector2(0.0078, 0.0045), z + 0.0062, 0.0045, hopea, 0.001, 0.0008)
	# Kannen näppäinrivit, nupit ja kahvan syvennys.
	var kansi := KORK
	for i in 12:
		var x := -0.105 + (i % 6) * 0.0165 + (0.115 if i >= 6 else 0.0)
		m.tf = Transform3D(Basis(Vector3.RIGHT, 0.30), Vector3(x, kansi + 0.002, 0.034))
		m.loft([Muoto.soikio(Vector3(0, -0.006, 0), Vector3(0.0074, 0, 0), Vector3(0, 0, -0.0125), 16, 6.0), Muoto.soikio(Vector3(0, 0.0055, 0), Vector3(0.0074, 0, 0), Vector3(0, 0, -0.0125), 16, 6.0), Muoto.soikio(Vector3(0, 0.0072, 0), Vector3(0.0064, 0, 0), Vector3(0, 0, -0.0112), 16, 6.0)],
			Varusteet.kiilto(Color(0.62, 0.10, 0.08), 0.0, 0.35) if i == 6 else hopea, true, 30.0)
		m.tf = Transform3D.IDENTITY
	for q: Array in [[-0.196, 0.0175], [-0.150, 0.0125], [0.150, 0.0125], [0.196, 0.0175]]:
		var rr: float = q[1]
		m.sorvi(Vector3(q[0], kansi - 0.004, 0.012), Vector3.UP, [Vector2(rr + 0.003, 0), Vector2(rr + 0.003, 0.0055), Vector2(rr, 0.0060), Vector2(rr * 0.94, 0.0165), Vector2(rr * 0.86, 0.018), Vector2(0, 0.018)], musta, 28)
		for k in 18:
			var a := k * TAU / 18.0
			var d := Vector3(cos(a), 0, sin(a))
			m.tanko(Vector3(q[0], kansi + 0.0025, 0.012) + d * rr * 0.985, Vector3(q[0], kansi + 0.0118, 0.012) + d * rr * 0.945, 0.0009, musta, -1.0, 5)
		m.tanko(Vector3(q[0], kansi + 0.0142, 0.012 + rr * 0.2), Vector3(q[0], kansi + 0.0142, 0.012 + rr * 0.8), 0.0008, Varusteet.kiilto(Color(0.95, 0.95, 0.93), 0.0, 0.5), -1.0, 5)
	# Taittokahva pystyssä: haarat saranoista kuoren päissä, välissä leveä ote.
	for s: float in [-1.0, 1.0]:
		m.tanko(Vector3(s * 0.232, 0.178, -0.022), Vector3(s * 0.268, 0.178, -0.022), 0.014, muovi, 0.013, 24)
		m.tanko(Vector3(s * 0.267, 0.178, -0.022), Vector3(s * 0.2705, 0.178, -0.022), 0.006, kromi, 0.0055, 16)
	var kahva := []
	var pts := Muoto.kaari([Vector3(-0.262, 0.178, -0.022), Vector3(-0.262, 0.235, -0.026), Vector3(-0.258, 0.283, -0.029), Vector3(-0.236, 0.303, -0.030), Vector3(-0.12, 0.306, -0.030), Vector3(0, 0.307, -0.030), Vector3(0.12, 0.306, -0.030),
		Vector3(0.236, 0.303, -0.030), Vector3(0.258, 0.283, -0.029), Vector3(0.262, 0.235, -0.026), Vector3(0.262, 0.178, -0.022)], 5)
	for i in pts.size():
		var t := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var sivu := t.cross(Vector3.BACK).normalized()
		kahva.append(Muoto.soikio(pts[i], sivu * 0.0055, Vector3(0, 0, 0.0115), 16, 3.0))
	m.loft(kahva, muovi, true, 40.0)
	# Teleskooppiantenni oikeassa takakulmassa.
	var a0 := Vector3(0.205, kansi + 0.004, -0.048)
	var suunta := Vector3(0.30, 0.94, -0.10).normalized()
	m.tanko(a0 + Vector3(0, -0.008, 0), a0 + Vector3(0, 0.004, 0), 0.0075, musta, 0.0065, 16)
	m.tanko(a0 + Vector3(-0.005, 0.006, 0), a0 + Vector3(0.005, 0.006, 0), 0.0045, kromi, -1.0, 14)
	var p := a0 + Vector3(0, 0.006, 0)
	for k in 5:
		var l := 0.105 - k * 0.004
		m.tanko(p, p + suunta * l, 0.0032 - k * 0.0005, kromi, -1.0, 12)
		p += suunta * l
	m.tanko(p, p + suunta * 0.007, 0.0028, kromi, 0.0022, 12)
	# Takana paristokotelon kansi, ruuvit, verkkojohdon liitin ja tuuletusraot.
	m.tf = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	Pikku.laatta(m, 0.04, 0.066, Vector2(0.26, 0.078), z + 0.0016, 0.003, vaalea, 0.006)
	for s: float in [-1.0, 1.0]:
		Pikku.laatta(m, 0.04 + s * 0.085, 0.098, Vector2(0.026, 0.009), z + 0.0030, 0.003, muovi, 0.002)
	Pikku.laatta(m, -0.17, 0.05, Vector2(0.030, 0.022), z + 0.0020, 0.003, musta, 0.004)
	for h: float in [-1.0, 1.0]:
		m.tanko(Vector3(-0.17 + h * 0.0055, 0.05, z + 0.001), Vector3(-0.17 + h * 0.0055, 0.05, z + 0.0045), 0.0014, kromi, -1.0, 8)
	for k in 9:
		Pikku.laatta(m, 0.04 + (k - 4) * 0.026, 0.135, Vector2(0.018, 0.0035), z + 0.0012, 0.002, musta, 0.0015, 0.0004)
	for q: Vector2 in [Vector2(-0.225, 0.03), Vector2(0.225, 0.03), Vector2(-0.225, 0.16), Vector2(0.225, 0.16)]:
		m.tanko(Vector3(q.x, q.y, z - 0.006), Vector3(q.x, q.y, z + 0.0008), 0.0045, musta, -1.0, 12)
	m.tf = Transform3D.IDENTITY


static func _tekstit(m: Muoto) -> void:
	var z := SYV / 2.0
	var valko := Varusteet.kiilto(Color(0.86, 0.86, 0.84), 0.0, 0.6)
	var kelta := Varusteet.kiilto(Color(0.92, 0.72, 0.22), 0.0, 0.6)
	for i in 7:
		Pikku.tasoteksti(m, ["88", "92", "96", "100", "104", "106", "108"][i], 0.0036, Vector3(-0.056 + i * 0.0205, 0.1622, z + 0.0024), valko)
		Pikku.tasoteksti(m, ["54", "60", "70", "80", "100", "140", "160"][i], 0.0032, Vector3(-0.056 + i * 0.0205, 0.1548, z + 0.0024), kelta)
	Pikku.tasoteksti(m, "FM", 0.0036, Vector3(-0.0745, 0.1622, z + 0.0024), valko)
	Pikku.tasoteksti(m, "AM", 0.0036, Vector3(-0.0745, 0.1548, z + 0.0024), kelta)
	Pikku.tasoteksti(m, "MEGA BASS", 0.0062, Vector3(-0.0435, 0.1290, z + 0.0023), kelta)
	Pikku.tasoteksti(m, "STEREO CASSETTE", 0.0034, Vector3(-0.0435, 0.1190, z + 0.0023), valko)
	for s: float in [-1.0, 1.0]:
		Pikku.tasoteksti(m, "TAPE A" if s < 0.0 else "TAPE B", 0.0042, Vector3(s * 0.0445 - 0.022, 0.0985, z + 0.0043), valko)
		Pikku.tasoteksti(m, "AUTO STOP" if s < 0.0 else "CONTINUOUS", 0.0030, Vector3(s * 0.0445 + 0.018, 0.0985, z + 0.0043), valko)
		Pikku.tasoteksti(m, "HIGH SPEED DUBBING" if s < 0.0 else "PLAY / RECORD", 0.0032, Vector3(s * 0.0445, 0.0445, z + 0.0043), valko)


## Kaiutinkartio renkaan pohjalla: kumireuna, kartio ja pölykupu. Origo etupinnan tasossa z = 0 (lepo).
static func _kartio(m: Muoto) -> void:
	var z := SYV / 2.0 + 0.0026
	var r := KAIUTIN_R - 0.0075
	var paperi := Varusteet.kiilto(Color(0.085, 0.085, 0.092), 0.0, 0.7)
	var kumi := Varusteet.kiilto(Color(0.02, 0.02, 0.022), 0.0, 0.5)
	m.sorvi(Vector3(0, 0, z), Vector3.BACK, [Vector2(r, 0.0), Vector2(r - 0.002, 0.0030), Vector2(r - 0.006, 0.0042), Vector2(r - 0.010, 0.0030), Vector2(r - 0.012, 0.0014)], kumi, 40)
	m.sorvi(Vector3(0, 0, z), Vector3.BACK, [Vector2(r - 0.012, 0.0014), Vector2(r * 0.55, 0.0006), Vector2(r * 0.52, 0.0012), Vector2(r * 0.49, 0.0005), Vector2(0.018, 0.0002)], paperi, 40, 60.0)
	m.sorvi(Vector3(0, 0, z), Vector3.BACK, [Vector2(0.020, 0.0002), Vector2(0.0195, 0.0030), Vector2(0.015, 0.0062), Vector2(0.008, 0.0080), Vector2(0, 0.0085)], Varusteet.kiilto(Color(0.50, 0.51, 0.53), 0.7, 0.25), 32)


# --- Kannettava harjoitusvahvistin -------------------------------------------------------------------------------------

## Kitaran harjoitusvahvistin kantokahvasta: origo kahvan otteessa, kaappi roikkuu alla. Etu (kaiutinkangas, nupit) +X,
## leveys Z-suunnassa: kaappi roikkuu kantajan sivulla etupuoli ulospäin.
static func treenivahvistin() -> Node3D:
	var n := Node3D.new()
	n.name = "Treenivahvistin"
	Pikku._osa(n, "treenivahvistin", _vahvistin)
	return n


static func _vahvistin(m: Muoto) -> void:
	# Rakennetaan etu +Z:aan ja käännetään lopuksi +X:ään.
	var ulos := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, -0.300, 0))
	m.tf = ulos
	var nahka := Varusteet.kiilto(Color(0.055, 0.055, 0.060), 0.0, 0.72)
	var musta := Varusteet.kiilto(Color(0.02, 0.02, 0.022), 0.0, 0.4)
	var kromi := Varusteet.kiilto(Color(0.78, 0.79, 0.81), 0.9, 0.22)
	var kulta := Varusteet.kiilto(Color(0.62, 0.50, 0.27), 0.6, 0.35)
	var valko := Varusteet.kiilto(Color(0.86, 0.84, 0.77), 0.0, 0.55)
	var l := 0.285
	var h := 0.265
	var s2 := 0.075
	Pikku.laatta(m, 0.0, h / 2.0 + 0.012, Vector2(l, h), s2, s2 * 2.0, nahka, 0.012, 0.006)
	# Etu: kaiutinkangas valkoisen nauhan sisällä, yläreunassa nuppipaneeli.
	Pikku.laatta(m, 0.0, 0.119, Vector2(l - 0.026, 0.190), s2 + 0.0012, 0.004, valko, 0.006)
	Pikku.laatta(m, 0.0, 0.119, Vector2(l - 0.034, 0.182), s2 + 0.0024, 0.004, _ritila(0.0030, Vector3.BACK, Vector3.UP, Color(0.27, 0.255, 0.24)), 0.005)
	Pikku.laatta(m, 0.0, 0.244, Vector2(l - 0.026, 0.040), s2 + 0.0015, 0.004, kulta, 0.003)
	for i in 5:
		var x := -0.078 + i * 0.035
		m.sorvi(Vector3(x, 0.243, s2 + 0.001), Vector3.BACK, [Vector2(0.0098, 0), Vector2(0.0098, 0.0025), Vector2(0.0078, 0.0035), Vector2(0.0070, 0.013), Vector2(0.0058, 0.0145), Vector2(0, 0.0145)], musta, 22)
		var a: float = [2.1, 0.9, 1.5, 0.4, 2.4][i]
		var kk := Vector3(x, 0.243, s2 + 0.0158)
		m.tanko(kk + Vector3(cos(a), sin(a), 0) * 0.0015, kk + Vector3(cos(a), sin(a), 0) * 0.0056, 0.0006, valko, -1.0, 5)
	m.sorvi(Vector3(-0.114, 0.243, s2 + 0.001), Vector3.BACK, [Vector2(0.0075, 0), Vector2(0.0075, 0.004), Vector2(0.0046, 0.005), Vector2(0.0034, 0.005), Vector2(0.0034, 0.001), Vector2(0, 0.001)], kromi, 18)
	m.sorvi(Vector3(0.098, 0.243, s2 + 0.001), Vector3.BACK, [Vector2(0.0042, 0), Vector2(0.0042, 0.003), Vector2(0.002, 0.0052), Vector2(0, 0.0056)], Varusteet.kiilto(Color(0.85, 0.08, 0.05), 0.0, 0.2), 14)
	Pikku.laatta(m, 0.118, 0.243, Vector2(0.011, 0.018), s2 + 0.0055, 0.006, musta, 0.002)
	for i in 5:
		Pikku.tasoteksti(m, ["GAIN", "VOLUME", "BASS", "MIDDLE", "TREBLE"][i], 0.0030, Vector3(-0.078 + i * 0.035, 0.2595, s2 + 0.0017), musta)
	Pikku.tasoteksti(m, "INPUT", 0.0030, Vector3(-0.114, 0.2595, s2 + 0.0017), musta)
	Pikku.laatta(m, -0.075, 0.186, Vector2(0.078, 0.022), s2 + 0.0050, 0.004, musta, 0.003)
	Pikku.tasoteksti(m, "TREENI 15", 0.0095, Vector3(-0.075, 0.186, s2 + 0.0052), valko)
	# Kulmasuojat, jalat ja takaseinän raot.
	for sx: float in [-1.0, 1.0]:
		for sy: float in [0.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var k := Vector3(sx * (l / 2.0 - 0.010), 0.012 + 0.010 + sy * (h - 0.020), sz * (s2 - 0.010))
				var palat := []
				for q: Array in [[-0.0125, 0.70], [-0.0105, 0.94], [-0.006, 1.0], [0.010, 1.0], [0.0125, 0.92]]:
					var ry := Muoto.soikio(k + Vector3(0, (sy * 2.0 - 1.0) * -float(q[0]), 0), Vector3(0.0125 * q[1], 0, 0), Vector3(0, 0, 0.0125 * q[1]), 16, 4.0)
					if sy < 0.5:
						ry.reverse()
					palat.append(ry)
				m.loft(palat, musta, true, 40.0)
		for sz: float in [-1.0, 1.0]:
			m.tanko(Vector3(sx * 0.105, 0.0, sz * 0.048), Vector3(sx * 0.105, 0.014, sz * 0.048), 0.011, musta, 0.013, 14)
	m.tf = ulos * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	Pikku.laatta(m, 0.0, 0.145, Vector2(l - 0.03, 0.20), s2 + 0.0012, 0.003, musta, 0.004)
	for k in 7:
		Pikku.laatta(m, 0.0, 0.085 + k * 0.015, Vector2(0.17, 0.005), s2 + 0.0016, 0.001, Varusteet.kiilto(Color(0.003, 0.003, 0.003), 0.0, 0.9), 0.002, 0.0003)
	m.tf = ulos
	# Kantokahva: kumihihna kahden metallikengän välissä.
	for sx: float in [-1.0, 1.0]:
		Pikku.laatta(m, sx * 0.068, 0.2805, Vector2(0.030, 0.010), 0.012, 0.024, kromi, 0.004, 0.002)
	var hihna := []
	for p: Vector3 in Muoto.kaari([Vector3(-0.072, 0.283, 0), Vector3(-0.056, 0.292, 0), Vector3(-0.030, 0.299, 0), Vector3(0, 0.300, 0), Vector3(0.030, 0.299, 0), Vector3(0.056, 0.292, 0), Vector3(0.072, 0.283, 0)], 4):
		hihna.append(Muoto.soikio(p, Vector3(0, -0.0045, 0), Vector3(0, 0, 0.0095), 14, 3.0))
	m.loft(hihna, musta, true, 40.0)
