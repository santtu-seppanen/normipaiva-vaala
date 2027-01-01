extends RefCounted
## Ulkona seisovia pikkuesineitä (V-944): suomalainen muovinen postilaatikko tolpassa, portin puomi koneistoineen, kokon puupino ja
## pahvinen kahvimuki. Esikuvat: Commonsin kuvat Tevaniemen postilaatikoista ja puomikoneistosta (docs/tekijanoikeudet.md).
## Verkot tehdään kerran (pikkuesineet.gd _osa). Kuvat: tools/testit/mallikuvat.tscn --malli=postilaatikko,puomi,kokko,pahvimuki.

const B := preload("res://scripts/build.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Pikku := preload("res://scripts/pikkuesineet.gd")
const Puupinta := preload("res://scripts/puupinta.gd")

const PUOMI_Y := 1.0      # puomin keskilinja maasta
const PUOMI_OSA := 0.8    # punaisen ja valkoisen kentän pituus
const PUOMI_SIVU := 0.27  # puomi kulkee koneiston kyljessä


## Muovinen postilaatikko (31 x 38 x 21 cm) painekyllästetyssä tolpassa, luukku ja nimiura +Z:aan. Juuri maassa.
static func postilaatikko(numero: String, vari := Color(0.12, 0.25, 0.20)) -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "postilaatikko%s%s" % [numero, vari.to_html()], func(m: Muoto) -> void:
		var muovi := Pikku._maali(vari, 0.5)
		var puu := Pikku._puu(Color(0.36, 0.33, 0.20), Vector3.UP, 2.0, 0.85)
		var valko := Pikku._maali(Color(0.90, 0.90, 0.86), 0.45)
		var musta := Pikku._maali(Color(0.03, 0.03, 0.03), 0.5)
		var teras := Pikku._metalli(Color(0.62, 0.63, 0.65), 0.35)
		# Tolppa (viistetty pää) ja taustalauta.
		m.loft([_nelio(0.0, 0.048, 0.048), _nelio(1.36, 0.048, 0.048), _nelio(1.385, 0.030, 0.030)], puu, true, 30.0)
		Pikku.laatta(m, 0.0, 1.17, Vector2(0.22, 0.12), 0.072, 0.024, Pikku._puu(Color(0.36, 0.33, 0.20), Vector3.RIGHT, 5.0, 0.85), 0.003)
		# Laatikko: ylöspäin levenevä kaukalo, pyöreät nurkat. Selkä taustalautaa vasten.
		var z0 := 0.072
		var r := []
		for q: Array in [[0.985, 0.120, 0.150], [0.990, 0.127, 0.162], [1.010, 0.130, 0.168], [1.285, 0.148, 0.198], [1.292, 0.152, 0.204], [1.300, 0.152, 0.204]]:
			var ring := Muoto.soikio(Vector3(0, q[0], z0 + float(q[2]) / 2.0), Vector3(q[1], 0, 0), Vector3(0, 0, -float(q[2]) / 2.0), 40, 9.0)
			r.append(ring)
		m.loft(r, muovi, true, 32.0)
		# Kansi: takaa korkea, eteen loiveneva ja etureunasta alas taittuva lippa.
		var kansi := []
		for i in 15:
			var t := i / 14.0
			var z := lerpf(z0 - 0.002, z0 + 0.232, t)
			var y := 1.372 - 0.062 * t - 0.020 * pow(t, 6.0)
			var ala := 1.296 if t < 0.93 else lerpf(1.296, 1.262, (t - 0.93) / 0.07)
			var w := 0.160 - 0.010 * pow(absf(t * 2.0 - 1.0), 8.0)
			kansi.append(Muoto.soikio(Vector3(0, (y + ala) / 2.0, z), Vector3(w, 0, 0), Vector3(0, (y - ala) / 2.0, 0), 32, 7.0))
		m.loft(kansi, muovi, true, 32.0)
		for s: float in [-1.0, 1.0]:  # saranatapit
			m.tanko(Vector3(s * 0.140, 1.318, z0 + 0.006), Vector3(s * 0.166, 1.318, z0 + 0.006), 0.008, muovi, -1.0, 14)
		# Nimiura, numero ja lukko.
		var etu := func(y: float) -> float: return z0 + lerpf(0.168, 0.198, clampf((y - 1.01) / 0.275, 0.0, 1.0))
		for q: Array in [[1.238, Vector2(0.150, 0.030), muovi, 0.0045], [1.238, Vector2(0.134, 0.020), valko, 0.0055], [1.125, Vector2(0.085, 0.075), valko, 0.0030]]:
			m.tf = Transform3D(Basis(Vector3.RIGHT, 0.108), Vector3(0, q[0], etu.call(q[0])))
			Pikku.laatta(m, 0.0, 0.0, q[1], q[3], 0.006, q[2], 0.004, 0.0008)
			if q[0] < 1.2:
				Pikku.tasoteksti(m, numero, 0.045, Vector3(0, 0, float(q[3]) + 0.0004), musta)
			else:
				Pikku.tasoteksti(m, "EI MAINOKSIA", 0.0095, Vector3(0, 0, float(q[3]) + 0.0004), musta)
			m.tf = Transform3D.IDENTITY
		var ly := 1.045
		m.sorvi(Vector3(0, ly, etu.call(ly) - 0.002), Vector3(0, -0.1, 1), [Vector2(0.011, 0), Vector2(0.011, 0.004), Vector2(0.009, 0.0055), Vector2(0, 0.0055)], teras, 20)
		m.tanko(Vector3(0, ly - 0.004, etu.call(ly) + 0.0038), Vector3(0, ly + 0.004, etu.call(ly) + 0.0038), 0.0010, musta, -1.0, 6))
	return n


static func _nelio(y: float, x: float, z: float) -> PackedVector3Array:
	return Muoto.soikio(Vector3(0, y, 0), Vector3(x, 0, 0), Vector3(0, 0, -z), 24, 14.0)


## Portin puomi: koneisto origossa maassa, puomi +X:ään kyljessä z = PUOMI_SIVU korkeudella PUOMI_Y, osat = kenttien määrä.
## tuki_y = maan korkeus puomin päässä suhteessa origoon (tukihaarukan jalka).
static func puomi(osat: int, tuki_y := 0.0) -> Node3D:
	var n := Node3D.new()
	n.name = "Puomi"
	Pikku._osa(n, "puomi%d/%.2f" % [osat, tuki_y], func(m: Muoto) -> void:
		var maali := Pikku._maali(Color(0.72, 0.53, 0.07), 0.42)
		var tumma := Pikku._maali(Color(0.06, 0.06, 0.065), 0.55)
		var teras := Pikku._metalli(Color(0.55, 0.56, 0.58), 0.4)
		var puna := Pikku._maali(Color(0.62, 0.035, 0.03), 0.38)
		var valko := Pikku._maali(Color(0.86, 0.86, 0.83), 0.38)
		var betoni := Pikku._maali(Color(0.42, 0.41, 0.39), 0.95)
		# Betonijalusta, peltikaappi viistetyllä katolla, ovi saumoineen, lukko ja tuuletussäleet.
		m.loft([_nelio(-0.25, 0.30, 0.27), _nelio(0.045, 0.30, 0.27), _nelio(0.06, 0.285, 0.255)], betoni, true, 30.0)
		m.loft([_nelio(0.06, 0.235, 0.205), _nelio(0.075, 0.235, 0.205), _nelio(0.080, 0.215, 0.185), _nelio(1.13, 0.215, 0.185), _nelio(1.135, 0.232, 0.202), _nelio(1.165, 0.232, 0.202), _nelio(1.20, 0.190, 0.160)], maali, true, 30.0)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				m.tanko(Vector3(sx * 0.255, 0.058, sz * 0.225), Vector3(sx * 0.255, 0.078, sz * 0.225), 0.011, teras, -1.0, 6)
		for puoli: float in [1.0, -1.0]:  # ovi molemmilla puolilla: ajoradalle ja aidan puolelle
			m.tf = Transform3D(Basis(Vector3.UP, PI / 2.0 - puoli * PI / 2.0), Vector3.ZERO)
			Pikku.laatta(m, 0.0, 0.50, Vector2(0.352, 0.760), 0.1862, 0.002, tumma, 0.008, 0.0003)
			Pikku.laatta(m, 0.0, 0.50, Vector2(0.344, 0.752), 0.1890, 0.005, maali, 0.007, 0.0015)
			m.sorvi(Vector3(0.135, 0.56, 0.188), Vector3.BACK, [Vector2(0.014, 0), Vector2(0.014, 0.005), Vector2(0.010, 0.007), Vector2(0, 0.007)], teras, 18)
			for k in 6:
				Pikku.laatta(m, 0.0, 0.20 + k * 0.022, Vector2(0.20, 0.008), 0.1905, 0.002, tumma, 0.003, 0.0004)
			for k in 2:
				m.tanko(Vector3(-0.176, 0.25 + k * 0.50, 0.189), Vector3(-0.176, 0.32 + k * 0.50, 0.189), 0.007, teras, -1.0, 10)
		m.tf = Transform3D.IDENTITY
		# Keltainen varoitusvalo katolla.
		m.sorvi(Vector3(-0.09, 1.198, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.050, 0), Vector2(0.050, 0.022), Vector2(0.044, 0.024)], tumma, 24)
		m.sorvi(Vector3(-0.09, 1.222, 0), Vector3.UP, [Vector2(0.044, 0), Vector2(0.043, 0.045), Vector2(0.034, 0.066), Vector2(0.016, 0.076), Vector2(0, 0.078)], Pikku._maali(Color(0.85, 0.38, 0.02), 0.15), 24)
		# Akseli, laippa ja U-kiinnike, joka pitää puomin.
		var y := PUOMI_Y
		var z := PUOMI_SIVU
		m.sorvi(Vector3(0, y, 0.184), Vector3.BACK, [Vector2(0.085, 0), Vector2(0.085, 0.010), Vector2(0.050, 0.014), Vector2(0.034, 0.016), Vector2(0.034, 0.040), Vector2(0, 0.040)], teras, 28)
		for k in 6:
			var a := k * TAU / 6.0
			m.tanko(Vector3(cos(a) * 0.068, y + sin(a) * 0.068, 0.192), Vector3(cos(a) * 0.068, y + sin(a) * 0.068, 0.202), 0.0075, teras, -1.0, 6)
		for sz: float in [-1.0, 1.0]:
			Pikku.laatta(m, 0.02, y, Vector2(0.46, 0.118), z + sz * 0.044 + 0.004, 0.008, maali, 0.012, 0.0015)
		for k in 4:
			m.tanko(Vector3(-0.16 + k * 0.12, y + (0.028 if k % 2 == 0 else -0.028), z - 0.056), Vector3(-0.16 + k * 0.12, y + (0.028 if k % 2 == 0 else -0.028), z + 0.060), 0.008, teras, -1.0, 6)
		# Puomi: kapeneva soikea alumiiniprofiili, punaiset ja valkoiset kentät, päässä kumitulppa ja alareunassa turvakumi.
		var x0 := 0.05
		var x1 := x0 + osat * PUOMI_OSA
		var prof := func(x: float, lisa := 0.0) -> PackedVector3Array:
			var t := clampf((x - x0) / (x1 - x0), 0.0, 1.0)
			return Muoto.soikio(Vector3(x, y, z), Vector3(0, 0, 0.036 - 0.006 * t + lisa), Vector3(0, 0.052 - 0.012 * t + lisa, 0), 24, 3.2)
		m.loft([prof.call(-0.62), prof.call(x0)], teras, true, 40.0)
		for k in osat:
			m.loft([prof.call(x0 + k * PUOMI_OSA), prof.call(x0 + (k + 1) * PUOMI_OSA)], puna if k % 2 == 0 else valko, true, 40.0)
			if k > 0:  # heijastin kentän keskellä molemmin puolin
				for sz: float in [-1.0, 1.0]:
					m.sorvi(Vector3(x0 + (k + 0.5) * PUOMI_OSA, y, z + sz * 0.030), Vector3(0, 0, sz), [Vector2(0.027, 0), Vector2(0.027, 0.007), Vector2(0.022, 0.009), Vector2(0, 0.009)], valko if k % 2 == 0 else puna, 18)
		m.loft([prof.call(x1 - 0.02, 0.004), prof.call(x1 + 0.02, 0.004), prof.call(x1 + 0.028, -0.006)], tumma, true, 40.0)
		# Vastapaino: teräslevyjä häntäpäässä.
		for k in 5:
			m.loft([Muoto.soikio(Vector3(-0.60 + k * 0.052, y - 0.02, z), Vector3(0, 0, 0.075), Vector3(0, 0.125, 0), 28, 6.0), Muoto.soikio(Vector3(-0.60 + k * 0.052 + 0.044, y - 0.02, z), Vector3(0, 0, 0.075), Vector3(0, 0.125, 0), 28, 6.0)], tumma, true, 40.0)
		m.tanko(Vector3(-0.625, y - 0.07, z), Vector3(-0.355, y - 0.07, z), 0.012, teras, -1.0, 10)
		# Tukihaarukka puomin päässä: putki, laippa ja V-haarukka kumeilla.
		var tx := x1 - 0.30
		m.sorvi(Vector3(tx, tuki_y, z), Vector3.UP, [Vector2(0, 0), Vector2(0.10, 0), Vector2(0.10, 0.012), Vector2(0.034, 0.014), Vector2(0.032, y - tuki_y - 0.13), Vector2(0, y - tuki_y - 0.13)], maali, 20)
		var hy := y - 0.135
		m.putki([Vector3(tx, hy + 0.17, z - 0.075), Vector3(tx, hy + 0.05, z - 0.062), Vector3(tx, hy, z - 0.030), Vector3(tx, hy, z + 0.030), Vector3(tx, hy + 0.05, z + 0.062), Vector3(tx, hy + 0.17, z + 0.075)], 0.012, maali, 10, 4)
		Pikku.laatta(m, tx, y - 0.068, Vector2(0.05, 0.045), z + 0.030, 0.060, tumma, 0.004, 0.003))
	return n


## Kokon puupino: koivu- ja mäntyrankoja kartiossa ja niiden sisällä risuja. maa = Callable(kulma, säde) -> maan korkeus origosta.
static func kokko(n: Node3D, maa: Callable) -> void:
	for k in 16:
		var a := TAU * k / 16.0
		var tyvi: float = maa.call(a, 1.6)
		var r := 0.085 + 0.018 * float((k * 5) % 3)
		var pit := 3.0 + 0.16 * ((k * 7) % 4)
		var lg := B.mesh(n, B.cyl(r * 0.78, r, pit, 14), Vector3(cos(a) * 0.9, 1.3 + tyvi, sin(a) * 0.9), Color.WHITE)
		lg.rotation = Vector3(-sin(a) * 0.45, 0, cos(a) * 0.45)  # yläpäät keskelle yhteen
		lg.material_override = Puupinta.koivu(0.09, k % 4) if k % 3 != 0 else Puupinta.manty(0.09, k % 4)
	Pikku._osa(n, "kokon_risut", func(m: Muoto) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 24
		var oksa := [Pikku._maali(Color(0.13, 0.09, 0.06), 0.95), Pikku._maali(Color(0.21, 0.15, 0.10), 0.95), Pikku._maali(Color(0.30, 0.22, 0.15), 0.95)]
		for k in 190:
			var a := rng.randf() * TAU
			var t := rng.randf()
			var y := 0.05 + 2.1 * t
			var sade := 1.12 * (1.0 - t * 0.86)
			var p := Vector3(cos(a) * sade, y, sin(a) * sade)
			var ylos := (Vector3(0, 2.6, 0) - p).normalized()
			var sivu := ylos.cross(p.normalized()).normalized()
			var d := (ylos * rng.randf_range(0.5, 1.0) + sivu * rng.randf_range(-0.9, 0.9) + p.normalized() * rng.randf_range(-0.1, 0.35)).normalized()
			var l := rng.randf_range(0.35, 0.8)
			var paksu := rng.randf_range(0.007, 0.018)
			var mat: Material = oksa[k % 3]
			var taite := p + d * l * 0.5 + Vector3(rng.randf_range(-0.05, 0.05), rng.randf_range(-0.05, 0.05), rng.randf_range(-0.05, 0.05))
			m.tanko(p - d * l * 0.5, taite, paksu, mat, paksu * 0.7, 5)
			m.tanko(taite, p + d * l + Vector3(0, 0.05, 0), paksu * 0.7, mat, paksu * 0.25, 5)
			for h in 2:
				var q := taite.lerp(p + d * l, 0.2 + h * 0.35)
				m.tanko(q, q + (d + sivu * (0.9 if h == 0 else -0.8) + p.normalized() * 0.3).normalized() * l * 0.35, paksu * 0.42, mat, paksu * 0.12, 4)
		# Sydän: tumma heinä- ja lastukasa, ettei pinosta näy läpi.
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(1.02, 0.0), Vector2(0.86, 0.5), Vector2(0.55, 1.1), Vector2(0.30, 1.7), Vector2(0.10, 2.15), Vector2(0, 2.2)], Pikku._maali(Color(0.055, 0.040, 0.026), 0.98), 18, 5.0))


## Pahvinen kahvimuki kansineen: origo mukin puolivälissä, 10 cm, ote säteellä 36 mm.
static func pahvimuki() -> Node3D:
	var n := Node3D.new()
	n.name = "Pahvimuki"
	Pikku._osa(n, "pahvimuki", func(m: Muoto) -> void:
		var pahvi := Pikku._maali(Color(0.86, 0.84, 0.78), 0.6)
		var ruskea := Pikku._maali(Color(0.28, 0.135, 0.06), 0.65)
		var kansi := Pikku._maali(Color(0.90, 0.90, 0.88), 0.28)
		m.sorvi(Vector3(0, -0.050, 0), Vector3.UP, [Vector2(0, 0.004), Vector2(0.0285, 0.004), Vector2(0.0290, 0.0), Vector2(0.0315, 0.0), Vector2(0.0320, 0.0015), Vector2(0.0400, 0.098), Vector2(0.0412, 0.0985), Vector2(0.0412, 0.1005), Vector2(0, 0.1005)], pahvi, 40)
		# Ruskea painettu raita ja kuppi höyryineen.
		var sade := func(y: float) -> float: return lerpf(0.0320, 0.0400, (y + 0.0485) / 0.0965)
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(float(sade.call(-0.022)), -0.022), Vector2(float(sade.call(-0.022)) + 0.0003, -0.022), Vector2(float(sade.call(0.022)) + 0.0003, 0.022), Vector2(float(sade.call(0.022)), 0.022)], ruskea, 40)
		for k in 3:
			Pikku.kaariteksti(m, "KAHVI", 0.0105, 0.0366, 0.0, k * TAU / 3.0, pahvi)
		# Kansi: reuna mukin suun päällä, korotettu rengas ja juomareikä.
		m.sorvi(Vector3(0, 0.0445, 0), Vector3.UP, [Vector2(0.0412, 0), Vector2(0.0432, 0), Vector2(0.0436, 0.004), Vector2(0.0428, 0.0085), Vector2(0.0405, 0.0095), Vector2(0.0392, 0.0165), Vector2(0.0372, 0.0175), Vector2(0.0355, 0.0165), Vector2(0.0348, 0.0120), Vector2(0, 0.0120)], kansi, 40, 30.0)
		m.tf = Transform3D(Basis(), Vector3(0, 0, -0.0235))
		m.sorvi(Vector3(0, 0.0563, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.0042, 0), Vector2(0.0040, 0.0006), Vector2(0, 0.0006)], Pikku._maali(Color(0.05, 0.025, 0.012), 0.3), 14)
		m.tf = Transform3D.IDENTITY)
	return n


## Koivupölkky pystyssä (golfin pokaalin jalusta): r = säde, h = korkeus maasta, juuri 24 cm maassa. Juuri maan pinnassa.
static func koivupolkky(r: float, h: float, siemen := 0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = B.cyl(r, r * 1.12, h + 0.24, 36)
	mi.position.y = (h - 0.24) / 2.0
	mi.material_override = Puupinta.koivu(r * 1.06, siemen)
	return mi


## Luonnonkivi: jään pyöristämä lohkare. Muoto on epäsäännöllinen monitahokas (tasot eri suunnissa), jonka särmät on pyöristetty ja
## pinta kuhmurainen; kylkeen jää pienempi kivi. Pohja on hieman maan alla. r = kiven säde (m), k = muodon siemen.
static func luonnonkivi(isa: Node3D, r: float, k: int, sammal := 0.5) -> void:
	for q: Array in [[Vector3.ZERO, r, k], [Vector3(r * 0.98, 0, r * 0.42), r * 0.4, k + 1]]:
		var mi := MeshInstance3D.new()
		mi.mesh = _lohkare(q[1], q[2])
		mi.position = q[0]
		mi.rotation.y = int(q[2]) * 1.3
		var savyt := [Color(0.42, 0.4, 0.385), Color(0.46, 0.4, 0.37), Color(0.36, 0.36, 0.36)]
		mi.material_override = B.shader_mat("res://shaders/luonnonkivi.gdshader", {"savy": savyt[absi(int(q[2])) % 3], "sammal": sammal, "siemen": float(int(q[2]) % 17)})
		isa.add_child(mi)


static func _lohkare(r: float, k: int) -> ArrayMesh:
	var arpa := RandomNumberGenerator.new()
	arpa.seed = k * 7919 + 31
	var tasot: Array[Vector4] = []  # normaali ja etäisyys keskeltä (säteen osuuksina)
	for i in 15:
		var y := 1.0 - 2.0 * (i + 0.5) / 15.0
		var a := i * 2.399963 + arpa.randf_range(-0.35, 0.35)
		var v := Vector3(sqrt(1.0 - y * y) * cos(a), y + arpa.randf_range(-0.16, 0.16), sqrt(1.0 - y * y) * sin(a)).normalized()
		tasot.append(Vector4(v.x, v.y, v.z, arpa.randf_range(0.74, 1.0)))
	var kohina := FastNoiseLite.new()
	kohina.seed = k * 13 + 5
	kohina.frequency = 1.5
	kohina.fractal_octaves = 4
	var mitat := Vector3(arpa.randf_range(1.0, 1.2), arpa.randf_range(0.72, 0.86), arpa.randf_range(0.82, 0.98))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lohkot := 44
	var renkaat := 26
	for j in renkaat + 1:
		for i in lohkot + 1:
			var fi := PI * j / renkaat
			var a := TAU * (i % lohkot) / lohkot
			var d := Vector3(sin(fi) * cos(a), cos(fi), sin(fi) * sin(a))
			var summa := 0.0  # pehmeä minimi tasojen etäisyyksistä: särmät pyöristyvät
			var lahin := 9.0
			var toinen := 9.0
			for t in tasot:
				var c := d.dot(Vector3(t.x, t.y, t.z))
				if c > 0.12:
					var e := t.w / c
					summa += exp(-13.0 * e)
					if e < lahin:
						toinen = lahin
						lahin = e
					else:
						toinen = minf(toinen, e)
			var sade := minf(-log(summa) / 13.0, 1.25)
			var kuhmu := kohina.get_noise_3dv(d * 1.5)
			sade *= 1.0 + 0.1 * kuhmu + 0.025 * kohina.get_noise_3dv(d * 7.0)
			var p := d * sade * mitat * r + Vector3(0, r * 0.26, 0)
			st.set_color(Color(clampf(0.75 + kuhmu * 1.6, 0.0, 1.0), clampf(p.y / r, 0.0, 1.0), 0))
			st.add_vertex(p)
	for j in renkaat:
		for i in lohkot:
			var a0 := j * (lohkot + 1) + i
			for q: int in [a0, a0 + lohkot + 1, a0 + 1, a0 + 1, a0 + lohkot + 1, a0 + lohkot + 2]:
				st.add_index(q)
	st.generate_normals()
	return st.commit()
