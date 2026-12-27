## Muuttopäivän esineet (luku 6 "Oma kämppä", cutscene.gd muuttopaiva): mummon nojatuoli, muuttolaatikko, auton
## kattoteline ja kiristyshihnat. Nojatuoli ja laatikko ovat kumpikin yhdessä funktiossa (sisustuksen huonekalut voidaan
## myöhemmin yhdistää niihin). Ei class_name: const MuuttoProps := preload("res://scripts/muutto_props.gd").

const B := preload("res://scripts/build.gd")

# Nojatuolin mitat (tuolin avaruudessa: origo lattiassa jalkojen keskellä, -Z = tuolin etupuoli eli istujan katse,
# +X = istujan oikea käsi, +Y ylös). Kantajien otteet lasketaan näistä (cutscene.gd _muutto_tuoli_ote).
const TUOLI_KASINOJA_X := 0.345  # käsinojan keskilinja
const TUOLI_KASINOJA_Y := 0.62  # käsinojan yläpinta
const TUOLI_KASINOJA_T := 0.04  # käsinojan paksuus (alapinta y 0,58)
const TUOLI_KASINOJA_W := 0.07  # käsinojan leveys
const TUOLI_KASINOJA_Z0 := -0.37  # käsinojan etupää (pyöristys 0,035 tämän edessä)
const TUOLI_KASINOJA_Z1 := 0.25  # käsinojan takapää (kiinni selkänojan sivussa)
const TUOLI_ISTUIN_Y := 0.34  # istuinrungon yläpinta: selkänojan alareuna
const TUOLI_SELKA_Z := 0.24  # selkänojan etupinta alhaalla
const TUOLI_SELKA_KALLISTUS := 12.0  # selkänoja kallistuu taakse (astetta)
const TUOLI_SELKA_PAKSUUS := 0.12
const TUOLI_SELKA_KORKEUS := 0.54  # selkänojan levyn korkeus alareunasta (ylärulla päälle)
const TUOLI_SELKA_RULLA := 0.065  # ylärullan säde
const TUOLI_SELKA_PUOLI := 0.27  # selkänojan puolileveys
const TUOLI_ETUTOLPPA_X := 0.315  # käsinojan etutolppa käsinojan sisäreunassa (ote käsinojan alta jää sen ulkopuolelle)
const TUOLI_ETUTOLPPA_Z := -0.17  # etutolppa käsinojan alla istuintyynyn etureunan takana (Masan ote edessä, z -0,32)
const TUOLI_JALKA := 0.17  # jalkojen korkeus (istuinrungon alapinta)


## Selkänojan takapinnan z tuolin korkeudella y (kantajan vartalon rako lasketaan tästä).
static func tuoli_selka_taka_z(y: float) -> float:
	var k := deg_to_rad(TUOLI_SELKA_KALLISTUS)
	var yy := clampf(y, TUOLI_ISTUIN_Y, TUOLI_ISTUIN_Y + TUOLI_SELKA_KORKEUS * cos(k))
	var z := TUOLI_SELKA_Z + (yy - TUOLI_ISTUIN_Y) * tan(k) + TUOLI_SELKA_PAKSUUS / cos(k)
	# Ylärulla: keskipiste levyn yläreunan keskellä, säde TUOLI_SELKA_RULLA.
	var rulla := Vector2(TUOLI_SELKA_Z + TUOLI_SELKA_KORKEUS * sin(k) + TUOLI_SELKA_PAKSUUS * 0.5 * cos(k),
		TUOLI_ISTUIN_Y + TUOLI_SELKA_KORKEUS * cos(k) - TUOLI_SELKA_PAKSUUS * 0.5 * sin(k))
	var dy := y - rulla.y
	if absf(dy) < TUOLI_SELKA_RULLA:
		z = maxf(z, rulla.x + sqrt(TUOLI_SELKA_RULLA * TUOLI_SELKA_RULLA - dy * dy))
	return z


## Selkänojan kyljen kosketuspiste tuolin avaruudessa tuolin korkeudella y: kyljen pinta (x = sx * (puolileveys +
## kedra)) levyn paksuuden takaosassa (syvyys 0..1 etupinnasta takapintaan). Kyljen normaali on ±X (levy kallistuu vain
## X-akselin ympäri). Kantaja halaa tuolia tästä (cutscene.gd _muutto_tuoli_ote).
static func tuoli_selka_kylki(y: float, sx: float, syvyys := 0.6) -> Vector3:
	var k := deg_to_rad(TUOLI_SELKA_KALLISTUS)
	var lz := TUOLI_SELKA_PAKSUUS * syvyys
	var ly := (y - TUOLI_ISTUIN_Y + lz * sin(k)) / cos(k)
	return Vector3(sx * (TUOLI_SELKA_PUOLI + 0.007), y, TUOLI_SELKA_Z + ly * sin(k) + lz * cos(k))


## Tuolin korkein kohta (selkänojan ylärulla).
static func tuoli_korkeus() -> float:
	var k := deg_to_rad(TUOLI_SELKA_KALLISTUS)
	return TUOLI_ISTUIN_Y + TUOLI_SELKA_KORKEUS * cos(k) - TUOLI_SELKA_PAKSUUS * 0.5 * sin(k) + TUOLI_SELKA_RULLA


## Mummon nojatuolin kukkakangas: sama kuosi muutossa ja kämpässä (kamppa_interior.gd), kirkkaus = kuluneisuus.
static func kukkakangas(kirkkaus := 0.86) -> StandardMaterial3D:
	# Kangas: 48 px:n kuvioruutu (kaksi kukkaa vinottain, nuput ja lehdet), saumaton, kolmitasoprojektio (triplanar)
	# tuolin omassa avaruudessa, joten kuvio pysyy kankaassa tuolin liikkuessa.
	const KOKO := 48
	var img := Image.create(KOKO, KOKO, true, Image.FORMAT_RGBA8)
	var pohja := Color(0.47, 0.28, 0.24)
	img.fill(pohja)
	var tapu := func(cx: float, cy: float, r: float, col: Color) -> void:
		for yy in range(int(floor(cy - r - 1.0)), int(ceil(cy + r + 1.0)) + 1):
			for xx in range(int(floor(cx - r - 1.0)), int(ceil(cx + r + 1.0)) + 1):
				var d := Vector2(xx + 0.5 - cx, yy + 0.5 - cy).length()
				var a := clampf(r + 0.5 - d, 0.0, 1.0)
				if a <= 0.0:
					continue
				var px := posmod(xx, KOKO)
				var py := posmod(yy, KOKO)
				img.set_pixel(px, py, img.get_pixel(px, py).lerp(col, a))
	var lehti := Color(0.36, 0.4, 0.24)
	var terale := Color(0.88, 0.8, 0.64)
	var hede := Color(0.8, 0.58, 0.22)
	for k: Vector2 in [Vector2(12, 12), Vector2(36, 36)]:
		for i in 2:  # lehdet kukan alla vinottain
			var a := 0.7 + i * 2.6
			tapu.call(k.x + cos(a) * 7.5, k.y + sin(a) * 7.5, 2.4, lehti)
			tapu.call(k.x + cos(a) * 9.5, k.y + sin(a) * 9.5, 1.6, lehti)
		for i in 5:
			var a := TAU * i / 5.0 + k.x * 0.1
			tapu.call(k.x + cos(a) * 4.2, k.y + sin(a) * 4.2, 3.0, terale)
		tapu.call(k.x, k.y, 2.0, hede)
	for k: Vector2 in [Vector2(36, 12), Vector2(12, 36)]:
		tapu.call(k.x, k.y, 1.8, Color(0.72, 0.46, 0.36))
		tapu.call(k.x + 2.5, k.y - 2.0, 1.0, lehti)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = Color(kirkkaus, kirkkaus, kirkkaus)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(9.0, 9.0, 9.0)  # kuvioruutu n. 11 cm, kukka n. 3 cm
	m.roughness = 0.96
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


## Mummon nojatuoli 60-luvulta: kukkakuvioinen kangasverhoilu (kulunut: istuimen etureuna ja selkänojan ylärulla
## vaaleampia, alaosa tummempi), selkänojassa napitus, puiset käsinojat ja kartiojalat messinkikengin, oikeassa
## käsinojassa tupakan polttojälki. Käsinojien alla on tyhjää (kantaja ottaa käsinojasta alta): käsinoja on kiinni
## etutolpassa (käsinojan sisäreunassa) ja takaa selkänojan kyljessä. Etupuoli -Z (katso mitat yllä), origo lattiassa.
static func nojatuoli() -> Node3D:
	var n := Node3D.new()
	n.name = "Nojatuoli"
	var k_ala := kukkakangas(0.66)  # alaosa ja helma: varjossa ja likaisempi
	var k_keski := kukkakangas(0.86)
	var k_kulunut := kukkakangas(1.0)  # istuimen etureuna, selkänojan ylärulla
	var osa := func(m: Mesh, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = mat
		mi.position = pos
		mi.rotation_degrees = rot
		n.add_child(mi)
		return mi
	var puu := Color(0.4, 0.24, 0.12)  # tiikkisävyinen petsattu koivu
	var puu_kulunut := Color(0.52, 0.34, 0.18)
	var messinki := Color(0.78, 0.62, 0.3)
	# Jalat: kartiomaiset, hieman ulos ja etu- tai taaksepäin harittavat, messinkikengät.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := Vector3(sx * 0.27, TUOLI_JALKA * 0.5, sz * 0.27)
			var rot := Vector3(-sz * 6.0, 0, sx * 6.0)  # alapää ulos (z-kierto) ja eteen/taakse (x-kierto)
			B.mesh(n, B.cyl(0.022, 0.014, TUOLI_JALKA, 10), p, puu, rot)
			var b := Basis.from_euler(Vector3(deg_to_rad(rot.x), 0, deg_to_rad(rot.z)), EULER_ORDER_YXZ)
			B.mesh(n, B.cyl(0.0155, 0.0155, 0.02, 10), p + b * Vector3(0, -TUOLI_JALKA * 0.5 + 0.01, 0), messinki, rot)
	# Istuinrunko (verhoiltu helma) ja sen alla musta pölykangas.
	var runko_z0 := -0.33
	var runko_z1 := 0.3
	osa.call(B.boxm(Vector3(0.66, TUOLI_ISTUIN_Y - TUOLI_JALKA, runko_z1 - runko_z0)),
		Vector3(0, (TUOLI_ISTUIN_Y + TUOLI_JALKA) * 0.5, (runko_z0 + runko_z1) * 0.5), k_ala)
	B.mesh(n, B.boxm(Vector3(0.64, 0.004, runko_z1 - runko_z0 - 0.02)), Vector3(0, TUOLI_JALKA - 0.002, (runko_z0 + runko_z1) * 0.5),
		Color(0.08, 0.07, 0.07))
	# Helman alareunan tumma reunus (nauha) ja istuintyyny: laatikko, etureunassa pyöreä rulla (kulunut, vaalea).
	for sz: float in [-1.0, 1.0]:
		var zz := runko_z0 - 0.003 if sz < 0.0 else runko_z1 + 0.003
		B.mesh(n, B.boxm(Vector3(0.665, 0.018, 0.006)), Vector3(0, TUOLI_JALKA + 0.012, zz), Color(0.26, 0.15, 0.12))
	var tyyny_y := TUOLI_ISTUIN_Y + 0.05
	osa.call(B.boxm(Vector3(0.56, 0.1, 0.5)), Vector3(0, tyyny_y, -0.04), k_keski)
	osa.call(B.cyl(0.05, 0.05, 0.56, 14), Vector3(0, tyyny_y, -0.29), k_kulunut, Vector3(0, 0, 90))
	# Kedra (paspeli) tyynyn etu- ja sivureunoissa.
	var kedra := Color(0.34, 0.19, 0.16)
	B.mesh(n, B.cyl(0.007, 0.007, 0.56, 6), Vector3(0, tyyny_y + 0.05, -0.04 - 0.25), kedra, Vector3(0, 0, 90))
	for sx: float in [-1.0, 1.0]:
		B.mesh(n, B.cyl(0.007, 0.007, 0.5, 6), Vector3(sx * 0.28, tyyny_y + 0.05, -0.04), kedra, Vector3(90, 0, 0))
	# Selkänoja: levy kallistettuna taakse (nivel alareunan etureunassa), ylärulla ja napitus 3 x 2.
	var selka := Node3D.new()
	selka.position = Vector3(0, TUOLI_ISTUIN_Y, TUOLI_SELKA_Z)
	selka.rotation.x = deg_to_rad(TUOLI_SELKA_KALLISTUS)
	n.add_child(selka)
	var levy := MeshInstance3D.new()
	levy.mesh = B.boxm(Vector3(TUOLI_SELKA_PUOLI * 2.0, TUOLI_SELKA_KORKEUS, TUOLI_SELKA_PAKSUUS))
	levy.material_override = k_keski
	levy.position = Vector3(0, TUOLI_SELKA_KORKEUS * 0.5, TUOLI_SELKA_PAKSUUS * 0.5)
	selka.add_child(levy)
	var rulla := MeshInstance3D.new()
	rulla.mesh = B.cyl(TUOLI_SELKA_RULLA, TUOLI_SELKA_RULLA, TUOLI_SELKA_PUOLI * 2.0, 16)
	rulla.material_override = k_kulunut
	rulla.position = Vector3(0, TUOLI_SELKA_KORKEUS, TUOLI_SELKA_PAKSUUS * 0.5)
	rulla.rotation_degrees = Vector3(0, 0, 90)
	selka.add_child(rulla)
	for i in 3:
		for j in 2:
			B.mesh(selka, B.sphere(0.013, 8), Vector3((i - 1) * 0.15, 0.2 + j * 0.18, -0.004), Color(0.3, 0.16, 0.13))
	# Kedra selkänojan sivureunoissa (etupinnan reuna).
	for sx: float in [-1.0, 1.0]:
		B.mesh(selka, B.cyl(0.007, 0.007, TUOLI_SELKA_KORKEUS, 6), Vector3(sx * TUOLI_SELKA_PUOLI, TUOLI_SELKA_KORKEUS * 0.5, 0.0), kedra)
	# Käsinojat: puu, pyöristetty etupää, kulunut yläpinta. Etutolppa käsinojan sisäreunassa istuinrungon päältä,
	# takapää selkänojan kyljessä korvakkeella (selkänojan ja käsinojan välissä).
	var nojan_pituus := TUOLI_KASINOJA_Z1 - TUOLI_KASINOJA_Z0
	var noja_y := TUOLI_KASINOJA_Y - TUOLI_KASINOJA_T * 0.5
	for sx: float in [-1.0, 1.0]:
		var x := sx * TUOLI_KASINOJA_X
		B.mesh(n, B.boxm(Vector3(TUOLI_KASINOJA_W, TUOLI_KASINOJA_T, nojan_pituus)),
			Vector3(x, noja_y, (TUOLI_KASINOJA_Z0 + TUOLI_KASINOJA_Z1) * 0.5), puu)
		B.mesh(n, B.cyl(TUOLI_KASINOJA_W * 0.5, TUOLI_KASINOJA_W * 0.5, TUOLI_KASINOJA_T, 14), Vector3(x, noja_y, TUOLI_KASINOJA_Z0), puu)
		B.mesh(n, B.boxm(Vector3(TUOLI_KASINOJA_W * 0.6, 0.003, nojan_pituus * 0.8)),
			Vector3(x, TUOLI_KASINOJA_Y + 0.0015, TUOLI_KASINOJA_Z0 + nojan_pituus * 0.42), puu_kulunut)
		var tolppa_h := TUOLI_KASINOJA_Y - TUOLI_KASINOJA_T - TUOLI_ISTUIN_Y + 0.01
		B.mesh(n, B.boxm(Vector3(0.035, tolppa_h, 0.04)),
			Vector3(sx * TUOLI_ETUTOLPPA_X, TUOLI_ISTUIN_Y - 0.005 + tolppa_h * 0.5, TUOLI_ETUTOLPPA_Z), puu, Vector3(-6.0, 0, 0))
		var korv_x0 := TUOLI_SELKA_PUOLI - 0.005
		var korv_x1 := TUOLI_KASINOJA_X - TUOLI_KASINOJA_W * 0.5 + 0.005
		B.mesh(n, B.boxm(Vector3(korv_x1 - korv_x0, TUOLI_KASINOJA_T * 0.9, 0.1)),
			Vector3(sx * (korv_x0 + korv_x1) * 0.5, noja_y, TUOLI_KASINOJA_Z1), puu)
	# Tupakan polttojälki oikean käsinojan etuosassa ("Älä polta tupakkaa siinä").
	B.mesh(n, B.cyl(0.011, 0.011, 0.002, 10), Vector3(TUOLI_KASINOJA_X + 0.008, TUOLI_KASINOJA_Y + 0.0035, TUOLI_KASINOJA_Z0 + 0.1),
		Color(0.09, 0.05, 0.03))
	B.mesh(n, B.cyl(0.016, 0.016, 0.001, 10), Vector3(TUOLI_KASINOJA_X + 0.008, TUOLI_KASINOJA_Y + 0.003, TUOLI_KASINOJA_Z0 + 0.1),
		Color(0.26, 0.15, 0.08))
	return n


## Muuttolaatikko (aaltopahvi): runko liukuvärillä (vaalea yläreuna, tumma pohja), kannen läpät saumoineen, ruskea
## pakkausteippi sauman yli ja etu- ja takasivulta alas, tummemmat pystyreunat ja etusivulla tussilla kirjoitettu lappu.
## size = leveys x korkeus x syvyys; origo pohjan keskellä, -Z = etusivu (lappu), sauma ja teippi Z-suuntaan, joten
## kantajan kämmenet ovat X-kyljillä teipin ulkopuolella.
static func muuttolaatikko(size: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = "Muuttolaatikko"
	const T := 0.006  # läppien paksuus
	var w := size.x
	var h := size.y
	var d := size.z
	var hb := h - T  # rungon yläreuna (läpät päällä)
	var ala := Color(0.5, 0.37, 0.22)
	var yla := Color(0.75, 0.59, 0.38)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Kolmio normaalin puolelle näkyväksi (Godotissa etupinta myötäpäivään), väri korkeuden mukaan.
	var tahko := func(q: Array, nrm: Vector3) -> void:
		for tri: Array in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
			var a: Vector3 = tri[0]
			var b: Vector3 = tri[1]
			var c: Vector3 = tri[2]
			if (b - a).cross(c - a).dot(nrm) > 0.0:
				var t := b
				b = c
				c = t
			for p: Vector3 in [a, b, c]:
				st.set_normal(nrm)
				st.set_color(ala.lerp(yla, clampf(p.y / hb, 0.0, 1.0)))
				st.add_vertex(p)
	var x0 := -w * 0.5
	var x1 := w * 0.5
	var z0 := -d * 0.5
	var z1 := d * 0.5
	tahko.call([Vector3(x1, 0, z0), Vector3(x1, hb, z0), Vector3(x1, hb, z1), Vector3(x1, 0, z1)], Vector3.RIGHT)
	tahko.call([Vector3(x0, 0, z0), Vector3(x0, hb, z0), Vector3(x0, hb, z1), Vector3(x0, 0, z1)], Vector3.LEFT)
	tahko.call([Vector3(x0, 0, z1), Vector3(x0, hb, z1), Vector3(x1, hb, z1), Vector3(x1, 0, z1)], Vector3.BACK)
	tahko.call([Vector3(x0, 0, z0), Vector3(x0, hb, z0), Vector3(x1, hb, z0), Vector3(x1, 0, z0)], Vector3.FORWARD)
	tahko.call([Vector3(x0, hb, z0), Vector3(x1, hb, z0), Vector3(x1, hb, z1), Vector3(x0, hb, z1)], Vector3.UP)
	tahko.call([Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x1, 0, z1), Vector3(x0, 0, z1)], Vector3.DOWN)
	var runko := MeshInstance3D.new()
	runko.mesh = st.commit()
	runko.material_override = B.vcol_srgb_mat()
	n.add_child(runko)
	# Kannen läpät: kaksi levyä, sauma keskellä (3 mm rako) Z-suuntaan; ulkoreunat hieman runkoa vaaleampia.
	var lappa := Color(0.8, 0.65, 0.43)
	for sx: float in [-1.0, 1.0]:
		B.mesh(n, B.boxm(Vector3(w * 0.5 - 0.0015, T, d)), Vector3(sx * (w * 0.25 + 0.00075), hb + T * 0.5, 0), lappa)
	B.mesh(n, B.boxm(Vector3(0.003, T * 0.5, d - 0.004)), Vector3(0, hb + T * 0.25, 0), Color(0.3, 0.22, 0.13))  # sauman varjo
	# Aaltopahvin leikatut pystyreunat tummempina.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			B.mesh(n, B.boxm(Vector3(0.005, hb, 0.005)), Vector3(sx * (w * 0.5 - 0.0015), hb * 0.5, sz * (d * 0.5 - 0.0015)),
				Color(0.44, 0.32, 0.19))
	# Pakkausteippi: kiiltävä, hieman pahvia vaaleampi; sauman yli ja etu- ja takasivulta alas.
	var teippi := StandardMaterial3D.new()
	teippi.albedo_color = Color(0.82, 0.66, 0.42)
	teippi.roughness = 0.32
	var tw := minf(0.05, w * 0.18)
	var yla_teippi := MeshInstance3D.new()
	yla_teippi.mesh = B.boxm(Vector3(tw, 0.0016, d + 0.0032))
	yla_teippi.material_override = teippi
	yla_teippi.position = Vector3(0, h + 0.0008, 0)
	n.add_child(yla_teippi)
	var alas := minf(0.075, hb * 0.3)
	for sz: float in [-1.0, 1.0]:
		var sivu := MeshInstance3D.new()
		sivu.mesh = B.boxm(Vector3(tw, alas, 0.0016))
		sivu.material_override = teippi
		sivu.position = Vector3(0, h - alas * 0.5, sz * (d * 0.5 + 0.0008))
		n.add_child(sivu)
	# Lappu etusivulla: valkoinen paperi teipin vieressä ja tussilla kirjoitetut rivit (sanan muotoiset viivat). Pinnat
	# selvästi erillään (paperin etupinta 3 mm ja tussi 5 mm pahvin pinnasta), etteivät ne välky kaukaa (syvyyspuskuri).
	var lw := minf(0.14, w * 0.32)
	var lh := minf(0.085, hb * 0.32)
	var lx := w * 0.25
	var ly := hb * 0.55
	B.mesh(n, B.boxm(Vector3(lw, lh, 0.002)), Vector3(lx, ly, z0 - 0.002), Color(0.93, 0.92, 0.86))
	var tussi := Color(0.08, 0.08, 0.1)
	var rivit := [[0.0, 0.8], [-0.28, 0.55], [0.27, 0.62]]
	for r: Array in rivit:
		var rl: float = lw * float(r[1])
		B.mesh(n, B.boxm(Vector3(rl, lh * 0.11, 0.001)), Vector3(lx - lw * 0.42 + rl * 0.5, ly + lh * float(r[0]), z0 - 0.0045), tussi)
	# Tussilla vedetty nuoli (tämä puoli ylös) vasempaan yläkulmaan: varsi ja kärjen sakarat, joiden yläpäät kohtaavat
	# varren yläpäässä (^, ei Y).
	var nx := -w * 0.3
	B.mesh(n, B.boxm(Vector3(0.008, hb * 0.18, 0.001)), Vector3(nx, hb * 0.72, z0 - 0.0045), tussi)
	for s: float in [-1.0, 1.0]:
		B.mesh(n, B.boxm(Vector3(0.007, 0.03, 0.001)), Vector3(nx + s * 0.009, hb * 0.72 + hb * 0.09 - 0.01, z0 - 0.0045), tussi,
			Vector3(0, 0, s * 40.0))
	return n


## Kattoteline: poikittaiset mustat tangot jalkoineen auton katolle (origo katon pinnalla keskellä). Tangot X-suuntaan
## z-kohtiin z_tangot, pituus leveys; tankojen yläpinta TELINE_Y katon yläpuolella.
const TELINE_Y := 0.075


static func kattoteline(leveys: float, z_tangot: Array) -> Node3D:
	var n := Node3D.new()
	n.name = "Kattoteline"
	for z: float in z_tangot:
		B.mesh(n, B.boxm(Vector3(leveys, 0.03, 0.035)), Vector3(0, TELINE_Y - 0.015, z), Color(0.06, 0.06, 0.07))
		for sx: float in [-1.0, 1.0]:
			B.mesh(n, B.boxm(Vector3(0.05, TELINE_Y - 0.025, 0.07)), Vector3(sx * (leveys * 0.5 - 0.07), (TELINE_Y - 0.025) * 0.5, z),
				Color(0.12, 0.12, 0.13))
			B.mesh(n, B.boxm(Vector3(0.012, 0.034, 0.04)), Vector3(sx * leveys * 0.5, TELINE_Y - 0.015, z), Color(0.2, 0.2, 0.21))
	return n


## Litteä kiristyshihna pisteiden pts kautta (vanne tai kuorma): jokainen väli on ohut nauha, jonka leveys on suuntaan
## sivu (oletus Z). Kiristin (soljen laatikko) ensimmäisen ja toisen pisteen välille, jos solki = true.
static func hihna(parent: Node3D, pts: Array, leveys: float, vari: Color, sivu := Vector3.BACK, solki := false) -> void:
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var x := (b - a).normalized()
		var z := (sivu - x * sivu.dot(x)).normalized()
		var y := z.cross(x)
		var mi := B.mesh(parent, B.boxm(Vector3(a.distance_to(b) + 0.004, 0.004, leveys)), (a + b) * 0.5, vari)
		mi.basis = Basis(x, y, z)
		if solki and i == 0:
			var s := B.mesh(parent, B.boxm(Vector3(0.06, 0.018, leveys + 0.012)), a.lerp(b, 0.5) + y * 0.01, Color(0.55, 0.56, 0.58))
			s.basis = Basis(x, y, z)


## Kumiköysi (pyöreä, koukut päissä) pisteiden pts kautta, esim. mopon tavaratelineen laatikon yli.
static func kumikoysi(parent: Node3D, pts: Array, vari: Color) -> void:
	for i in pts.size() - 1:
		B.tube(parent, pts[i], pts[i + 1], 0.0065, vari)
	for p: Vector3 in [pts[0], pts[pts.size() - 1]]:
		B.mesh(parent, B.sphere(0.011, 8), p, Color(0.15, 0.15, 0.16))
