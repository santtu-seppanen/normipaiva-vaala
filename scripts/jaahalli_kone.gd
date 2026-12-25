## Jäänhoitokoneen kori (jaahalli_game.gd _build_machine): vain grafiikkaa. Eteenpäin -Z, maa y = 0, leveys n. 2,3 m.
## Muodot tehdään sivukuvina (muoto.gd levy): lumisäiliö, keula ja jalkatila ovat eri kappaleita, joten kuljettajan jalat ja selkä
## mahtuvat ohjaamoon. Esikuva: 80–90-luvun ajettava jäänhoitokone (valkoinen kori, kuljettaja edessä, hänen takanaan lumisäiliö
## ja koneen perässä hydraulisylintereillä laskettava hoitolaite).

const B := preload("res://scripts/build.gd")
const S := preload("res://scripts/sisustus.gd")
const K := preload("res://scripts/kalusteet.gd")
const Muoto := preload("res://scripts/muoto.gd")
const O := preload("res://scripts/jaahalli_osat.gd")


## Kori koneen solmuun. istuin = istuintyynyn keskikohta, lev = hoitolaitteen leveys.
static func kori(p: Node3D, istuin: Vector3, lev: float) -> void:
	var val := K.emali(Color(0.94, 0.94, 0.92))
	var sini := K.emali(Color(0.15, 0.3, 0.65))
	var tumma := K.emali(Color(0.14, 0.14, 0.16))
	var m := Muoto.new()
	# Lumisäiliö: etuseinä kuljettajan selän takana, kansi viettää eteen, takakulma pyöreä.
	m.levy(Muoto.pyorista([Vector2(-0.38, 0.72), Vector2(1.72, 0.72), [Vector2(1.72, 1.86), 0.14], [Vector2(-0.38, 1.9), 0.06]], 0.045), 1.02, 0.04, val, 0.0, 2)
	# Keula: viisto nokka valoineen, takana jalkatila vasemmalla ja konepelti oikealla.
	m.levy(Muoto.pyorista([[Vector2(-1.97, 0.55), 0.06], [Vector2(-1.97, 1.02), 0.1], [Vector2(-1.8, 1.23), 0.1], [Vector2(-1.5, 1.25), 0.045], Vector2(-1.46, 0.55)], 0.045), 1.0, 0.035, val, 0.0, 2)
	m.levy(Muoto.pyorista([Vector2(-1.5, 0.6), [Vector2(-1.5, 1.25), 0.03], [Vector2(-0.36, 1.34), 0.05], Vector2(-0.36, 0.6)], 0.03), 0.47, 0.025, val, 0.5, 2)
	# Vasemman kyljen matala helma jalkatilan vieressä.
	m.levy(Muoto.pyorista([Vector2(-1.5, 0.55), [Vector2(-1.5, 1.02), 0.05], [Vector2(-1.1, 0.92), 0.08], [Vector2(-0.36, 0.95), 0.05], Vector2(-0.36, 0.55)], 0.03), 0.02, 0.008, val, -0.97, 2)
	# Alusta ja puskuri.
	m.levy(Muoto.pyorista([Vector2(-1.9, 0.36), Vector2(1.7, 0.36), Vector2(1.7, 0.74), Vector2(-1.9, 0.6)], 0.03), 0.84, 0.02, tumma, 0.0, 1)
	m.levy(Muoto.pyorista([Vector2(-2.05, 0.4), Vector2(-1.9, 0.4), Vector2(-1.9, 0.56), Vector2(-2.05, 0.56)], 0.04), 1.02, 0.03, tumma, 0.0, 2)
	# Säiliön siniset raidat (kyljissä 2 cm irti: pelin kyltti istuu niiden alla).
	m.levy(Muoto.pyorista([Vector2(-0.4, 1.38), Vector2(1.735, 1.38), Vector2(1.735, 1.5), Vector2(-0.4, 1.5)], 0.02), 1.03, 0.008, sini, 0.0, 1)
	m.levy(Muoto.pyorista([Vector2(-0.4, 0.8), Vector2(1.735, 0.8), Vector2(1.735, 0.84), Vector2(-0.4, 0.84)], 0.01), 1.028, 0.006, sini, 0.0, 1)
	# Istuin: tyyny ja selkänoja, jalusta alla.
	var musta := K.emali(Color(0.11, 0.11, 0.13))
	var ty := Muoto.new()
	ty.levy(Muoto.pyorista([Vector2(istuin.z - 0.25, istuin.y - 0.06), [Vector2(istuin.z - 0.25, istuin.y + 0.05), 0.04], Vector2(istuin.z + 0.2, istuin.y + 0.055), Vector2(istuin.z + 0.2, istuin.y - 0.06)], 0.03),
		0.25, 0.025, musta, istuin.x, 2)
	ty.levy(Muoto.pyorista([Vector2(istuin.z + 0.25, istuin.y + 0.0), Vector2(istuin.z + 0.33, istuin.y), [Vector2(istuin.z + 0.35, istuin.y + 0.58), 0.03], [Vector2(istuin.z + 0.285, istuin.y + 0.58), 0.03]], 0.02),
		0.24, 0.016, musta, istuin.x, 2)
	ty.solmu(p, "Istuin").set_meta("pehmea", 0.03)  # vaahtomuovityyny: istuja painuu siihen
	m.levy(Muoto.pyorista([Vector2(istuin.z - 0.2, 0.7), Vector2(istuin.z + 0.3, 0.7), Vector2(istuin.z + 0.24, istuin.y - 0.05), Vector2(istuin.z - 0.16, istuin.y - 0.05)], 0.025), 0.2, 0.02, tumma, istuin.x, 1)
	m.solmu(p, "Kori")
	var e := S.Era.new()
	var ter := Color(0.62, 0.64, 0.67)
	# Jalkatilan lattia (pohja 0,83) kumiritilällä ja polkimet.
	O.pala(e, Vector2(-0.94, 0.02), Vector2(0.72, 0.815), Vector2(-1.5, -0.5), Color(0.2, 0.2, 0.22))
	# Keulan säleikkö, valojen kehykset ja vilkut.
	for k in 6:
		O.pala(e, Vector2(-0.42, 0.42), Vector2(0.68 + k * 0.05, 0.7 + k * 0.05), Vector2(-1.985, -1.965), Color(0.16, 0.16, 0.18))
	for s: float in [-0.7, 0.7]:
		e.lierio(0.12, 0.12, 0.03, Vector3(s, 0.86, -1.975), Color(0.7, 0.71, 0.73), Vector3(90, 0, 0), 18)
		O.pala(e, Vector2(s * 1.27 - 0.05, s * 1.27 + 0.05), Vector2(0.62, 0.68), Vector2(-1.985, -1.965), Color(0.95, 0.5, 0.08))
	# Pyörät: kuviolliset renkaat nastoineen, vanteet ja pultit; lokasuojan kaaret.
	for sx: float in [-1.0, 1.0]:
		for wz: float in [-1.25, 1.2]:
			var c := Vector3(sx * 1.02, 0.32, wz)
			e.lierio(0.3, 0.3, 0.22, c, Color(0.08, 0.08, 0.085), Vector3(0, 0, 90), 24)
			for k in 18:
				var a := k * TAU / 18.0
				e.laatikko(Vector3(0.225, 0.022, 0.06), c + Vector3(0, 0.309 * cos(a), 0.309 * sin(a)), Color(0.11, 0.11, 0.115), Vector3(rad_to_deg(a), 0, 0))
			e.lierio(0.17, 0.17, 0.02, c + Vector3(sx * 0.107, 0, 0), Color(0.85, 0.85, 0.84), Vector3(0, 0, 90), 20)
			e.lierio(0.07, 0.07, 0.05, c + Vector3(sx * 0.115, 0, 0), ter, Vector3(0, 0, 90), 14)
			for k in 5:
				var a := k * TAU / 5.0
				e.lierio(0.014, 0.014, 0.02, c + Vector3(sx * 0.12, 0.115 * cos(a), 0.115 * sin(a)), ter.darkened(0.3), Vector3(0, 0, 90), 6)
			for k in 7:
				var a := PI * (k + 0.5) / 7.0
				e.laatikko(Vector3(0.26, 0.016, 0.175), c + Vector3(-sx * 0.01, 0.37 * sin(a), 0.37 * cos(a)), Color(0.2, 0.2, 0.22), Vector3(90.0 - rad_to_deg(a), 0, 0))
	# Kaiteet säiliön kannen reunoilla, letku, huoltoluukku saranoineen ja kiipeämisaskelma.
	for s: float in [-0.93, 0.93]:
		O.putki(e, Vector3(s, 2.0, 0.1), Vector3(s, 2.0, 1.45), 0.018, ter, 8)
		for z: float in [0.1, 0.78, 1.45]:
			O.putki(e, Vector3(s, 1.84, z), Vector3(s, 2.0, z), 0.015, ter, 8)
		O.pala(e, Vector2(s * 1.12 - 0.1, s * 1.12 + 0.1), Vector2(0.48, 0.51), Vector2(-0.85, -0.45), ter.darkened(0.25))
	O.pala(e, Vector2(-0.6, 0.6), Vector2(1.895, 1.915), Vector2(0.25, 1.35), Color(0.85, 0.86, 0.86))
	for x: float in [-0.4, 0.4]:
		O.pala(e, Vector2(x - 0.06, x + 0.06), Vector2(1.91, 1.93), Vector2(0.22, 0.3), ter)
	# Hoitolaite: kotelo, terän kiristysruuvit, päätylevyt, hydraulisylinterit ja vetoliina jäällä.
	var hz := 2.05
	O.pala(e, Vector2(-lev / 2.0, lev / 2.0), Vector2(0.16, 0.52), Vector2(hz - 0.3, hz + 0.28), Color(0.6, 0.62, 0.65))
	O.pala(e, Vector2(-lev / 2.0 - 0.02, lev / 2.0 + 0.02), Vector2(0.52, 0.58), Vector2(hz - 0.33, hz + 0.33), Color(0.15, 0.3, 0.65))
	O.sauva(e, Vector3(0, 0.55, hz + 0.31), Vector3(0, 0.1, hz + 0.46), lev, 0.02, Color(0.5, 0.52, 0.55))
	for s: float in [-1.0, 1.0]:
		O.pala(e, Vector2(s * lev / 2.0 - 0.02, s * lev / 2.0 + 0.02), Vector2(0.03, 0.62), Vector2(hz - 0.36, hz + 0.44), Color(0.15, 0.3, 0.65))
		O.putki(e, Vector3(s * 0.7, 0.56, hz + 0.05), Vector3(s * 0.7, 1.2, 1.78), 0.035, Color(0.25, 0.26, 0.28), 10)
		O.putki(e, Vector3(s * 0.7, 0.56, hz + 0.05), Vector3(s * 0.7, 0.9, 1.905), 0.05, Color(0.85, 0.6, 0.1), 12)
		O.putki(e, Vector3(s * 0.95, 0.58, hz), Vector3(s * 0.95, 0.76, hz), 0.022, ter, 8)
		e.lierio(0.08, 0.08, 0.025, Vector3(s * 0.95, 0.77, hz), Color(0.7, 0.12, 0.1), Vector3.ZERO, 16)
		O.pala(e, Vector2(s * 0.88 - 0.07, s * 0.88 + 0.07), Vector2(1.0, 1.1), Vector2(1.71, 1.735), Color(0.75, 0.08, 0.06))  # takavalot
	for k in 9:
		O.pala(e, Vector2(-lev / 2.0 + 0.12 + k * (lev - 0.3) / 8.0, -lev / 2.0 + 0.18 + k * (lev - 0.3) / 8.0), Vector2(0.2, 0.48), Vector2(hz + 0.28, hz + 0.3), Color(0.5, 0.52, 0.55))
	O.pala(e, Vector2(-lev / 2.0, lev / 2.0), Vector2(0.004, 0.026), Vector2(hz + 0.3, hz + 0.72), Color(0.1, 0.16, 0.35))
	O.pala(e, Vector2(-lev / 2.0, lev / 2.0), Vector2(0.004, 0.03), Vector2(hz + 0.72, hz + 0.75), Color(0.75, 0.78, 0.82))
	# Säiliön takaseinän vesiputki ja peili kuljettajan sivulla.
	O.putki(e, Vector3(-0.2, 0.6, 1.76), Vector3(-0.2, 1.55, 1.76), 0.03, Color(0.12, 0.12, 0.13), 10)
	O.putki(e, Vector3(-0.2, 1.55, 1.76), Vector3(-0.2, 1.55, 1.7), 0.03, Color(0.12, 0.12, 0.13), 10)
	O.putki(e, Vector3(-0.96, 1.2, -1.58), Vector3(-1.02, 1.72, -1.62), 0.012, ter, 8)
	e.laatikko(Vector3(0.18, 0.24, 0.03), Vector3(-1.02, 1.8, -1.62), Color(0.12, 0.12, 0.13), Vector3(0, -14, 0))
	e.laatikko(Vector3(0.155, 0.21, 0.004), Vector3(-1.016, 1.8, -1.602), Color(0.7, 0.78, 0.84), Vector3(0, -14, 0))
	# Vilkun tolppa konepelliltä säiliön etureunan ohi (vilkku pelistä: 0,6; 2,0; -0,4).
	O.putki(e, Vector3(0.6, 1.3, -0.42), Vector3(0.6, 1.9, -0.4), 0.018, ter, 8)
	e.lierio(0.1, 0.11, 0.03, Vector3(0.6, 1.9, -0.4), Color(0.14, 0.14, 0.16), Vector3.ZERO, 16)
	# Kojetaulu ja vivut kuljettajan oikealla puolella konepellillä.
	e.laatikko(Vector3(0.34, 0.12, 0.05), Vector3(0.3, 1.36, -1.36), Color(0.14, 0.14, 0.16), Vector3(-25, 0, 0))
	for k in 3:
		e.lierio(0.036, 0.036, 0.008, Vector3(0.2 + k * 0.1, 1.372, -1.33), Color(0.93, 0.93, 0.9), Vector3(65, 0, 0), 14)
		O.putki(e, Vector3(0.18 + k * 0.1, 1.27, -0.85), Vector3(0.18 + k * 0.1, 1.45, -0.9), 0.01, ter, 8)
		e.pallo(0.026, Vector3(0.18 + k * 0.1, 1.46, -0.9), [Color(0.8, 0.12, 0.1), Color(0.1, 0.1, 0.12), Color(0.9, 0.72, 0.1)][k])
	e.valmis(p, "Koneen_osat")
	for s: float in [-0.7, 0.7]:
		S.osa(p, B.cyl(0.095, 0.095, 0.01, 18), Vector3(s, 0.86, -1.992), K.hehku(Color(1, 0.96, 0.8), 1.6), Vector3(90, 0, 0))
	_varjo(p)


## Pehmeä varjo koneen alla (hallin valot eivät tee varjoja): kone istuu jäällä eikä leiju.
static func _varjo(p: Node3D) -> void:
	var g := Gradient.new()
	g.set_color(0, Color(0.05, 0.08, 0.14, 0.62))
	g.set_color(1, Color(0.05, 0.08, 0.14, 0.0))
	g.add_point(0.62, Color(0.05, 0.08, 0.14, 0.5))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = t
	var q := PlaneMesh.new()
	q.size = Vector2(3.3, 5.9)
	var mi := MeshInstance3D.new()
	mi.name = "Varjo"
	mi.mesh = q
	mi.material_override = m
	mi.position = Vector3(0, 0.012, 0.15)
	p.add_child(mi)


## Ratti kuljettajan käsien kohdalle: ohut kehä (säde 0,19), kolme puolaa, napa ja ohjauspylväs jalkatilan lattiaan.
static func ratti(p: Node3D, kesk: Vector3, kallistus: float) -> void:
	var n := Node3D.new()
	n.name = "Ratti"
	n.position = kesk
	n.rotation.x = kallistus
	p.add_child(n)
	var kumi := K.emali(Color(0.1, 0.1, 0.11))
	var tm := TorusMesh.new()  # perusmuoto: läpimenotarkistus mittaa ohuen kehän syvyyden akselista
	tm.inner_radius = 0.177
	tm.outer_radius = 0.203
	tm.rings = 40
	tm.ring_segments = 10
	var kh := MeshInstance3D.new()
	kh.name = "Kehä"
	kh.mesh = tm
	kh.material_override = kumi
	kh.set_meta("liikkuu", true)
	n.add_child(kh)
	var ter := K.emali(Color(0.55, 0.57, 0.6))
	var o := Muoto.new()
	for a: float in [0.0, PI, PI * 1.5]:  # puolat käsien (45 ja 135 astetta) ohi
		o.tanko(Vector3.ZERO, Vector3(0.18 * cos(a), 0, 0.18 * sin(a)), 0.009, ter, -1.0, 6)
	o.tanko(Vector3(0, -0.03, 0), Vector3(0, 0.015, 0), 0.035, kumi, -1.0, 12)
	o.solmu(n, "Puolat")
	var pv := Muoto.new()
	pv.tanko(kesk, Vector3(kesk.x, 0.82, -1.42), 0.022, ter, -1.0, 10)
	pv.solmu(p, "Ohjauspylvas")
