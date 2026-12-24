extends RefCounted
## 90-luvun suomalainen linja-auto (12 m, kaksiakselinen pika- ja vakiovuoroauto): yhteinen malli Kajaanin linja-autoaseman
## pihaliikenteelle (linja_autoliikenne.gd) ja bussimatkan välianimaatiolle (cutscene.gd bus_ride).
## Kehys kuten Vehicles-autoissa: keula -Z, kuljettaja vasemmalla (-X), ovet oikealla kyljellä (+X), maa y = 0.
## Kori: kylkipaneelit kaarevin pyöräaukoin ja ovien kohdalta katkaistuina (aukoista näkyy pyörä ja tumma pyöräkotelo),
## vyölinja, ikkunanauha puoliläpinäkyvää lasia pilarein (sisällä istuinrivit, lattia ja kuljettaja), pyöristetty
## katto, kalteva tuulilasi keskipilarein, kohdekyltti, "jäniksenkorva"-peilit, ajo- ja takavalot, moottoriluukun säleikkö,
## puskurit ja rekisterikilvet. Etuovi ja keskiovi ovat kaksilehtiset taittuvat ovet (set_doors), pyörät pyörivät (roll).

const B := preload("res://scripts/build.gd")
const Vehicles := preload("res://scripts/vehicles.gd")
const Osat := preload("res://scripts/auto_osat.gd")
const Muoto := preload("res://scripts/auto_muoto.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")

const LENGTH := 12.0
const WIDTH := 2.5
const HEIGHT := 3.25
const WHEEL_R := 0.5
const KAARI := 0.6  # pyöränaukon säde
const HELMA := 0.32  # kyljen alareuna
const AXLES := [-3.6, 2.4]  # etu- ja taka-akseli (z)
const DOORS := [[-5.55, -4.5], [0.0, 1.05]]  # etuovi ja keskiovi (z0, z1) oikealla kyljellä
const BELT := 1.24  # vyölinja (ikkunanauhan alareuna)
const WIN_TOP := 2.42  # ikkunanauhan yläreuna
const ROOF_Y := 2.95  # kattokuoren alapinta (matkustamon katto)
const FLOOR := 1.12  # matkustamon lattia
const DOOR_FRONT := -5.02  # etuoven keskikohta (z): nousukohta
const DRIVER_FLOOR := 0.78  # kuljettajan paikan lattia (matkustamoa matalampi, kuten 90-luvun pikavuoroautoissa)
const DRIVER_Z := -4.62  # kuljettajan istuimen keskikohta
const RATTI := Vector3(-0.72, 1.78, -5.02)  # ratin napa: 0,6 istuimen yläpuolella ja 0,4 sen edessä
const RATTI_R := 0.225

## Liikennöitsijöiden värit (90-luvun tyyliin, ei oikeita yhtiöitä): [kori, raita, toinen raita].
const LIVERIES := [
	[Color(0.95, 0.95, 0.92), Color(0.78, 0.12, 0.1), Color(0.95, 0.55, 0.1)],
	[Color(0.93, 0.9, 0.78), Color(0.12, 0.3, 0.62), Color(0.12, 0.3, 0.62)],
	[Color(0.95, 0.95, 0.92), Color(0.12, 0.45, 0.25), Color(0.85, 0.75, 0.2)],
	[Color(0.85, 0.12, 0.1), Color(0.95, 0.95, 0.92), Color(0.2, 0.2, 0.22)],
]


## Rakentaa bussin parentin alle ja palauttaa juurisolmun. Metat: "doors" (ovilehtien saranat: [solmu, kiertosuunta]),
## "wheels" (pyörivät solmut), "driver" (kuljettaja tai null), "dest" (kohdekyltin solmu).
## Keulan ja perän kulmat pyöristyvät ja tuulilasi kaartuu yhdistettäessä (auto_muoto.gd). merge = false jättää osat erillisiksi ja
## suoriksi (vain läpimenotarkistus Asento.solids, joka tarvitsee osat).
static func build(parent: Node3D, body: Color, stripe: Color, stripe2: Color, dest: String, plate := "KAJ-123",
		driver := true, merge := true) -> Node3D:
	var bn := Node3D.new()
	bn.name = "Linja-auto"
	parent.add_child(bn)
	var paint := Osat.maali(body, "bussi", AXLES[0], WHEEL_R, AXLES[1])
	var stripe_m := Osat.maali(stripe, "bussi", AXLES[0], WHEEL_R, AXLES[1])
	var stripe2_m := Osat.maali(stripe2, "bussi", AXLES[0], WHEEL_R, AXLES[1])
	var dark := Vehicles.plastic()
	var inner := B.mat(Color(0.06, 0.06, 0.07))
	var glass := Osat.lasi()
	var hw := WIDTH / 2.0
	var zf := -LENGTH / 2.0
	var zb := LENGTH / 2.0
	# Sisärunko (tumma): näkyy vain ovi- ja pyöräaukoista.
	Vehicles.part(bn, B.boxm(Vector3(1.2, DRIVER_FLOOR - 0.44, LENGTH - 0.2)), Vector3(0, (DRIVER_FLOOR + 0.4) / 2.0, 0), inner)
	# Kylkipaneelit (0,32 .. vyölinja): oikealla katkaistu ovien kohdalta, pyörien kohdalla kaareva aukko, reunus ja kotelo.
	for sx: float in [-1.0, 1.0]:
		var osat: Array = [[zf + 0.05, zb - 0.05]] if sx < 0.0 else [[zf + 0.05, DOORS[0][0]], [DOORS[0][1], DOORS[1][0]], [DOORS[1][1], zb - 0.05]]
		for o: Array in osat:
			var kaaret: Array = AXLES.filter(func(az: float) -> bool: return az > o[0] and az < o[1])
			var pts := PackedVector2Array([Vector2(o[0], HELMA), Vector2(o[1], HELMA), Vector2(o[1], BELT), Vector2(o[0], BELT)])
			Vehicles._bevel(bn, Osat.aukot(pts, kaaret, KAARI, WHEEL_R), 0.04, 0.008, paint, Vector3(sx * (hw - 0.04), 0, 0))
			# Raidat: leveä alaraita ja ohut linja vyölinjan alla.
			var alku: float = o[0] if o[0] > zf + 0.1 else zf  # keulan raitaan asti
			Osat.raita(bn, sx, hw, alku, o[1], 0.78, 1.0, kaaret, KAARI + 0.07, WHEEL_R, stripe_m)
			Osat.raita(bn, sx, hw, alku, o[1], 1.13, 1.18, [], 0.0, 0.0, stripe2_m)
		for az: float in AXLES:
			Osat.kotelo(bn, sx, hw, HELMA, az, KAARI, WHEEL_R, 0.6)
			Vehicles._arch(bn, sx * hw, sx, Vector2(az, WHEEL_R), KAARI, KAARI + 0.06, 0.022, -asin((WHEEL_R - HELMA) / (KAARI + 0.06)), dark)
		# Tavaratilan luukkujen saumat akselien välissä (tummat pystyviivat).
		for lz: float in ([-2.6, -1.1, 0.4, 1.6] if sx < 0.0 else [-2.6, -1.1]):
			Vehicles.part(bn, B.boxm(Vector3(0.01, 0.42, 0.014)), Vector3(sx * (hw + 0.004), 0.55, lz), dark)
			if sx < 0.0 or lz < -1.5:
				Vehicles.part(bn, B.boxm(Vector3(0.02, 0.03, 0.14)), Vector3(sx * (hw + 0.008), 0.42, lz + 0.75), Vehicles.chrome())  # luukun kahva
	# Vyölinjan lista, ikkunanauha (lasi), pilarit ja sisätila.
	for sx: float in [-1.0, 1.0]:  # vyölistat kyljissä (matkustamo jää vapaaksi)
		Vehicles.part(bn, B.boxm(Vector3(0.1, 0.1, LENGTH - 0.12)), Vector3(sx * (hw - 0.045), BELT + 0.03, 0), paint)
	var wh := WIN_TOP - BELT - 0.06
	var wy := BELT + 0.06 + wh / 2.0
	for sx: float in [-1.0, 1.0]:
		var gz: Array = [zf + 0.15]  # lasinauha: oikealla katkaistu ovien kohdalta (avattu ovi ei saa jäädä lasin taakse)
		if sx > 0.0:
			for d: Array in DOORS:
				gz.append_array([d[0], d[1]])
		gz.append(zb - 0.3)
		for i in range(0, gz.size(), 2):
			var g0: float = gz[i]
			var g1: float = gz[i + 1]
			Vehicles.part(bn, B.boxm(Vector3(0.02, wh, g1 - g0)), Vector3(sx * (hw - 0.01), wy, (g0 + g1) / 2.0), glass)
		var pz := zf + 0.55
		while pz < zb - 0.2:
			var in_door := false
			if sx > 0.0:
				for d: Array in DOORS:
					if pz > d[0] - 0.08 and pz < d[1] + 0.08:
						in_door = true
			if not in_door:
				Vehicles.part(bn, B.boxm(Vector3(0.05, wh, 0.11)), Vector3(sx * hw, wy, pz), paint)
			pz += 1.38
		Vehicles.part(bn, B.boxm(Vector3(0.05, wh, 0.5)), Vector3(sx * hw, wy, zb - 0.25), paint)  # takakulma
	_interior(bn, driver)
	# Ovet: kaksi taittuvaa lehteä, saranat aukon reunoissa; kiinni lehdet kyljen tasossa.
	var doors: Array = []
	for d: Array in DOORS:
		var dw: float = (float(d[1]) - float(d[0])) / 2.0
		for k in 2:
			var hinge := Node3D.new()
			hinge.position = Vector3(hw - 0.02, 0, d[0] if k == 0 else d[1])
			bn.add_child(hinge)
			var sz := 1.0 if k == 0 else -1.0  # lehti kulkee saranasta aukon keskelle
			var dh := WIN_TOP - 0.36
			for ez: float in [0.035, dw - 0.045]:  # lehden kehys: pystyt, ylä- ja alareuna; keskellä lasi (sisätila näkyy)
				Vehicles.part(hinge, B.boxm(Vector3(0.04, dh, 0.07)), Vector3(0, 0.36 + dh / 2.0, sz * ez), dark)
			for ey: Array in [[0.41, 0.1], [0.36 + dh - 0.035, 0.07]]:
				Vehicles.part(hinge, B.boxm(Vector3(0.04, ey[1], dw - 0.02)), Vector3(0, ey[0], sz * dw / 2.0), dark)
			Vehicles.part(hinge, B.boxm(Vector3(0.015, dh - 0.16, dw - 0.14)), Vector3(0, 0.36 + dh / 2.0 + 0.02, sz * dw / 2.0), glass)
			Vehicles.part(hinge, B.boxm(Vector3(0.06, 0.035, dw - 0.14)), Vector3(0.0, 1.25, sz * dw / 2.0), Vehicles.chrome())
			doors.append([hinge, sz])
		# Portaat: kaksi askelmaa keltaisin reunoin ja kaide.
		for s in 2:
			var sy := 0.42 + s * 0.35
			Vehicles.part(bn, B.boxm(Vector3(0.36, 0.05, d[1] - d[0] - 0.06)), Vector3(hw - 0.2 - s * 0.36, sy, (d[0] + d[1]) / 2.0), B.mat(Color(0.32, 0.33, 0.34)))
			Vehicles.part(bn, B.boxm(Vector3(0.05, 0.052, d[1] - d[0] - 0.06)), Vector3(hw - 0.04 - s * 0.36, sy + 0.002, (d[0] + d[1]) / 2.0), B.mat(Color(0.95, 0.78, 0.1)))
		B.tube(bn, Vector3(hw - 0.5, FLOOR, d[1] - 0.05), Vector3(hw - 0.5, WIN_TOP - 0.1, d[1] - 0.05), 0.02, Color(0.8, 0.8, 0.82))
	bn.set_meta("doors", doors)
	# Katto: pyöristetty poikkileikkaus koko pituudelta, kattoluukut ja ilmastointikotelo.
	# Kattokuori: kyljet ja päädyt ikkunoiden yläpuolelta ROOF_Y:hyn, umpinainen pyöristetty katto vasta sen yllä
	# (matkustamon sisäkorkeus: istuvan pää ei osu kattoon).
	for sx: float in [-1.0, 1.0]:
		_side(bn, sx, zf + 0.05, zb - 0.05, WIN_TOP, ROOF_Y, paint)
	Vehicles.part(bn, B.boxm(Vector3(WIDTH, ROOF_Y - WIN_TOP, 0.1)), Vector3(0, (WIN_TOP + ROOF_Y) / 2.0, zf + 0.1), paint)
	var sec := PackedVector2Array([Vector2(-hw, ROOF_Y), Vector2(hw, ROOF_Y), Vector2(hw, 2.98), Vector2(hw - 0.07, 3.1),
		Vector2(hw - 0.23, 3.2), Vector2(hw - 0.45, HEIGHT), Vector2(-hw + 0.45, HEIGHT), Vector2(-hw + 0.23, 3.2), Vector2(-hw + 0.07, 3.1),
		Vector2(-hw, 2.98)])
	Vehicles._loft(bn, sec, Vector2(zf + 0.05 - 0.8 * ROOF_Y, 0.8), Vector2(zb + 0.6 * ROOF_Y, -0.6), paint)  # päädyt viistoja
	for hz: float in [-2.2, 1.8]:
		Vehicles._bevel_box(bn, Vector3(0.85, 0.1, 0.85), Vector3(0, HEIGHT + 0.04, hz), 0.03, B.mat(Color(0.72, 0.74, 0.76)))
	Vehicles._bevel_box(bn, Vector3(1.5, 0.24, 2.2), Vector3(0, HEIGHT + 0.09, 4.2), 0.07, paint)
	_front(bn, paint, stripe_m, glass, dest, plate)
	_rear(bn, paint, stripe_m, glass, plate)
	# Pyörät: etuakselilla yksittäiset, taka-akselilla paripyörät; vanteet valkoiset kuten 90-luvun busseissa.
	var wheels: Array = []
	var rim := Vehicles._mat("rekkavanne", Color(0.8, 0.8, 0.78), 0.35, 0.45)
	for az: float in AXLES:
		for sx: float in [-1.0, 1.0]:
			var tw := 0.3 if az < 0.0 else 0.52
			wheels.append(Vehicles.wheel(bn, Vector3(sx * (hw - tw / 2.0 - 0.03), WHEEL_R, az), WHEEL_R, tw, 0, rim, 0.62))
	bn.set_meta("wheels", wheels)
	# Korin kiinteät osat yhdeksi meshiksi (pinta materiaalia kohden): ovet, pyörät, kyltit ja kuljettaja jäävät omiksi.
	if merge:
		Vehicles._merge_parts(bn, 0, "linja_auto/%s/%s/%s" % [body.to_html(), stripe.to_html(), stripe2.to_html()], Muoto.mitat({"avain": "linja_auto",
			"kylki": hw, "vyo": BELT + 0.04, "katto": HEIGHT, "lasi_x": hw, "vyo_x": hw, "katto_x": hw, "levein": BELT + 0.04, "kupera": 0.0,
			"keula": zf, "pera": zb, "tl0": zf, "tl1": zf + 0.18, "hl0": zb, "hl1": zb, "nokka_kap": 0.13, "nokka_pit": 0.42, "pera_kap": 0.07,
			"pera_pit": 0.3, "pelti_kup": 0.0, "katto_kup": 0.0, "tl_kaari": 0.09, "hl_kaari": 0.04, "suora": Vector2(zf + 0.75, zb - 0.55)}))
	return bn


## Ovet auki (t = 1) tai kiinni (t = 0): lehdet taittuvat sisäänpäin saranoidensa ympäri.
static func set_doors(bus: Node3D, t: float) -> void:
	for d: Array in bus.get_meta("doors", []):
		(d[0] as Node3D).rotation.y = -float(d[1]) * clampf(t, 0.0, 1.0) * 1.35


## Pyörät kulkeneen matkan mukaan (m).
static func roll(bus: Node3D, dist: float) -> void:
	for w: Node3D in bus.get_meta("wheels", []):
		w.rotation.x = -dist / WHEEL_R


## Kylkipaneeli sx-puolella z0..z1, y0..y1.
static func _side(bn: Node3D, sx: float, z0: float, z1: float, y0: float, y1: float, m: Material) -> void:
	if z1 - z0 < 0.02:
		return
	Vehicles.part(bn, B.boxm(Vector3(0.08, y1 - y0, z1 - z0)), Vector3(sx * (WIDTH / 2.0 - 0.04), (y0 + y1) / 2.0, (z0 + z1) / 2.0), m)


## Matkustamo lasien takana: lattia, istuinrivit kahden istuimen penkein, kattoverhous, kojelauta, ratti ja kuljettaja.
static func _interior(bn: Node3D, driver: bool) -> void:
	var hw := WIDTH / 2.0
	# Matkustamon lattia kuljettajan takaa, kuljettajan ja etuoven kohdalla matalampi lattia (yläpinnat FLOOR ja DRIVER_FLOOR).
	var fz0 := DRIVER_Z + 0.7  # kuljettajan istuimen takareunan takana
	Vehicles.part(bn, B.boxm(Vector3(WIDTH - 0.16, 0.06, LENGTH / 2.0 - 0.3 - fz0)), Vector3(0, FLOOR - 0.03, (fz0 + LENGTH / 2.0 - 0.3) / 2.0), B.mat(Color(0.3, 0.3, 0.32)))
	Vehicles.part(bn, B.boxm(Vector3(WIDTH - 0.16, 0.06, fz0 + LENGTH / 2.0 - 0.15)), Vector3(0, DRIVER_FLOOR - 0.03, (fz0 - LENGTH / 2.0 + 0.15) / 2.0), B.mat(Color(0.3, 0.3, 0.32)))
	Vehicles.part(bn, B.boxm(Vector3(WIDTH - 0.16, FLOOR - DRIVER_FLOOR, 0.06)), Vector3(0, (FLOOR + DRIVER_FLOOR) / 2.0, fz0), B.mat(Color(0.26, 0.26, 0.28)))
	Vehicles.part(bn, B.boxm(Vector3(WIDTH - 0.16, 0.04, LENGTH - 0.4)), Vector3(0, ROOF_Y - 0.02, 0.1), B.mat(Color(0.85, 0.84, 0.8)))
	var fabric := B.mat(Color(0.22, 0.3, 0.55))
	var z := -3.7
	while z < 5.3:
		for sx: float in [-1.0, 1.0]:
			if sx > 0.0 and z > DOORS[1][0] - 0.6 and z < DOORS[1][1] + 0.3:
				continue  # keskiovi
			var x := sx * (hw - 0.55)
			Vehicles.part(bn, B.boxm(Vector3(0.86, 0.12, 0.44)), Vector3(x, FLOOR + 0.42, z), fabric)
			Vehicles.part(bn, B.boxm(Vector3(0.86, 0.62, 0.1)), Vector3(x, FLOOR + 0.76, z + 0.25), fabric)
			Vehicles.part(bn, B.boxm(Vector3(0.86, 0.12, 0.12)), Vector3(x, FLOOR + 1.1, z + 0.27), B.mat(Color(0.85, 0.85, 0.82)))  # niskatuki
		z += 0.86
	# Kuljettajan paikka: kojelauta, ratti ja istuin.
	Vehicles.part(bn, B.boxm(Vector3(WIDTH - 0.2, 0.28, 0.32)), Vector3(0, BELT + 0.02, -5.76), B.mat(Color(0.12, 0.12, 0.13)))
	Vehicles.ohjauspyora(bn, RATTI, RATTI_R, B.mat(Color(0.1, 0.1, 0.1)), 0.7)
	Vehicles.part(bn, B.boxm(Vector3(0.5, 0.12, 0.5)), Vector3(-0.72, DRIVER_FLOOR + 0.35, DRIVER_Z + 0.02), B.mat(Color(0.15, 0.15, 0.17)))
	Vehicles.part(bn, B.boxm(Vector3(0.5, 0.75, 0.1)), Vector3(-0.72, DRIVER_FLOOR + 0.8, DRIVER_Z + 0.32), B.mat(Color(0.15, 0.15, 0.17)))
	bn.set_meta("driver", null)
	if driver:
		var ch: Node3D = Looks.make(bn, {"shirt": Color(0.75, 0.82, 0.92), "pants": Color(0.15, 0.17, 0.25), "shoes": Color(0.1, 0.08, 0.07),
			"shoe": "nauhakenka", "hair": "Hair_Buzzed", "hair_color": Color(0.35, 0.3, 0.25), "height": 1.76, "belly": 0.5})
		ch.play("Driving", 0.0)
		Pose.seat(ch, Vector3(0, 0, -1), Vector3(-0.72, DRIVER_FLOOR + 0.41, DRIVER_Z))
		Pose.feet_to_floor(ch, DRIVER_FLOOR, Vector3(0, 0, -1))
		Vehicles.kadet_rattiin(ch, RATTI, RATTI_R)
		# Rakennusvaiheessa luuston asento ei ole vielä animaation mukainen (lonkka n. 6 cm liian alhaalla), jolloin jalat jäävät
		# lattian sisään (V-65): asetetaan jalat uudelleen, kun asento on päivittynyt puussa.
		var settle := func() -> void:
			for i in 2:
				await ch.get_tree().process_frame
			if is_instance_valid(ch):
				ch.refresh_pose()  # kaukana kamerasta asento päivittyy vain joka 8. ruutu (character.gd _lod_interval)
				Pose.feet_to_floor(ch, DRIVER_FLOOR, Vector3(0, 0, -1))
				Vehicles.kadet_rattiin(ch, RATTI, RATTI_R)
				ch.refresh_pose()
		if ch.is_inside_tree():
			settle.call()
		else:
			ch.tree_entered.connect(settle, CONNECT_ONE_SHOT)
		bn.set_meta("driver", ch)


## Keula: matala maski, tuulilasi kahtena ruutuna keskipilarein ja pyyhkimin, kohdekyltti, ajovalot, vilkut, säleikkö,
## puskuri, kilpi ja peilit.
static func _front(bn: Node3D, paint: Material, stripe_m: Material, glass: Material, dest: String, plate: String) -> void:
	var hw := WIDTH / 2.0
	var zf := -LENGTH / 2.0
	Vehicles.part(bn, B.boxm(Vector3(WIDTH, BELT - 0.3, 0.1)), Vector3(0, (BELT + 0.3) / 2.0, zf + 0.05), paint)
	Vehicles.part(bn, B.boxm(Vector3(WIDTH + 0.01, 0.22, 0.012)), Vector3(0, 0.89, zf - 0.001), stripe_m)
	# Tuulilasi kallistettuna (alareuna edempänä), keskipilari ja A-pilarit.
	var ws := Vehicles.slab(bn, Vector3(0, BELT + 0.04, zf + 0.0), Vector3(0, WIN_TOP + 0.02, zf + 0.16), WIDTH - 0.12, 0.02, glass)
	ws.name = "Tuulilasi"
	Vehicles.slab(bn, Vector3(0, BELT + 0.04, zf - 0.02), Vector3(0, WIN_TOP + 0.02, zf + 0.14), 0.07, 0.05, B.mat(Color(0.1, 0.1, 0.1)))
	for sx: float in [-1.0, 1.0]:
		Vehicles.slab(bn, Vector3(sx * (hw - 0.04), BELT, zf + 0.02), Vector3(sx * (hw - 0.04), WIN_TOP + 0.04, zf + 0.18), 0.09, 0.1, paint)
		# Pyyhkimet lepoasennossa alareunassa.
		Vehicles.part(bn, B.boxm(Vector3(0.75, 0.025, 0.025)), Vector3(sx * 0.55, BELT + 0.1, zf - 0.02), B.mat(Color(0.08, 0.08, 0.08)), Vector3(0, 0, sx * 0.12))
	# Kohdekyltti: musta kotelo tuulilasin yllä, oranssi teksti.
	Vehicles.part(bn, B.boxm(Vector3(WIDTH - 0.1, 0.42, 0.1)), Vector3(0, WIN_TOP + 0.26, zf), paint)
	var teksti := dest  # tyhjää reunoille: kyltti on aina keulan levyinen
	while ThemeDB.fallback_font.get_string_size(teksti, HORIZONTAL_ALIGNMENT_LEFT, -1, 42).x * 0.005 < 1.55:
		teksti = " " + teksti + " "
	var dp := B.sign_plate(bn, teksti, Color(0.03, 0.03, 0.03), Color(1.0, 0.62, 0.1), 0.2, 42, Color(0.03, 0.03, 0.03), "", {"ruuvit": 0.0, "kuluma": 0.0, "hehku": 1})
	dp.position = Vector3(0, WIN_TOP + 0.26, zf - 0.075)
	bn.set_meta("dest", dp)
	# Maski: säleikkö, nelikulmaiset ajovalot pareittain, vilkut, puskuri ja kilpi.
	var grille := B.mat(Color(0.1, 0.1, 0.11))
	Vehicles.part(bn, B.boxm(Vector3(1.1, 0.34, 0.04)), Vector3(0, 0.62, zf - 0.01), grille)
	for k in 4:
		Vehicles.part(bn, B.boxm(Vector3(1.0, 0.025, 0.05)), Vector3(0, 0.5 + k * 0.08, zf - 0.02), Vehicles.chrome())
	for sx: float in [-1.0, 1.0]:
		for k in 2:
			var lx := sx * (0.78 + k * 0.26)
			Vehicles.part(bn, B.boxm(Vector3(0.23, 0.17, 0.04)), Vector3(lx, 0.62, zf - 0.01), Vehicles.plastic())
			Osat.umpio(bn, Vector3(lx, 0.62, zf - 0.031), Vector2(0.2, 0.14))
			Osat.kehys(bn, Vector3(lx, 0.62, zf - 0.03), Vector2(0.2, 0.14), 0.012, 0.02, Vehicles.chrome())
		Vehicles.part(bn, B.boxm(Vector3(0.14, 0.08, 0.05)), Vector3(sx * 1.08, 0.8, zf - 0.015), Osat.valolasi(Osat.ORANSSI))
		# Peilit: varsi katon etukulmasta eteen ja alas, peili varren päässä (jäniksenkorvat).
		var a := Vector3(sx * (hw - 0.05), 2.95, zf + 0.25)
		var m := Vector3(sx * (hw + 0.22), 2.95, zf - 0.2)
		var e := Vector3(sx * (hw + 0.24), 2.25, zf - 0.38)
		B.tube(bn, a, m, 0.025, Color(0.1, 0.1, 0.1))
		B.tube(bn, m, e, 0.025, Color(0.1, 0.1, 0.1))
		Vehicles._bevel_box(bn, Vector3(0.24, 0.42, 0.08), e + Vector3(0, -0.15, -0.015), 0.025, B.mat(Color(0.1, 0.1, 0.1)))
		Vehicles.part(bn, B.boxm(Vector3(0.18, 0.34, 0.01)), e + Vector3(0, -0.15, 0.03), Osat.peili())
	Vehicles._bevel_box(bn, Vector3(WIDTH + 0.04, 0.24, 0.22), Vector3(0, 0.36, zf - 0.02), 0.04, B.mat(Color(0.18, 0.18, 0.19)))
	Vehicles._plate(bn, Vector3(0, 0.37, zf - 0.13), false, plate)


## Perä: moottoriluukku säleineen, takavalot, takaikkuna, puskuri ja kilpi.
static func _rear(bn: Node3D, paint: Material, stripe_m: Material, glass: Material, plate: String) -> void:
	var hw := WIDTH / 2.0
	var zb := LENGTH / 2.0
	Vehicles.part(bn, B.boxm(Vector3(WIDTH, ROOF_Y - 0.3, 0.1)), Vector3(0, (ROOF_Y + 0.3) / 2.0, zb - 0.05), paint)
	Vehicles.part(bn, B.boxm(Vector3(WIDTH + 0.01, 0.22, 0.012)), Vector3(0, 0.89, zb + 0.001), stripe_m)
	Vehicles.part(bn, B.boxm(Vector3(1.8, 0.62, 0.03)), Vector3(0, 1.86, zb + 0.012), glass)
	Vehicles.part(bn, B.boxm(Vector3(1.88, 0.7, 0.03)), Vector3(0, 1.86, zb + 0.002), B.mat(Color(0.05, 0.05, 0.06)))  # takaikkunan kumilista ja tumma sisus
	var grille := B.mat(Color(0.14, 0.14, 0.15))
	Vehicles.part(bn, B.boxm(Vector3(1.6, 0.42, 0.03)), Vector3(0, 0.56, zb + 0.01), grille)
	for k in 6:
		Vehicles.part(bn, B.boxm(Vector3(1.56, 0.025, 0.04)), Vector3(0, 0.38 + k * 0.07, zb + 0.02), paint)
	for sx: float in [-1.0, 1.0]:
		var lx := sx * (hw - 0.17)
		Vehicles.part(bn, B.boxm(Vector3(0.2, 0.62, 0.04)), Vector3(lx, 0.95, zb + 0.01), B.mat(Color(0.12, 0.12, 0.12)))
		Vehicles.part(bn, B.boxm(Vector3(0.16, 0.18, 0.05)), Vector3(lx, 1.14, zb + 0.015), Osat.valolasi(Osat.PUNAINEN))
		Vehicles.part(bn, B.boxm(Vector3(0.16, 0.14, 0.05)), Vector3(lx, 0.95, zb + 0.015), Osat.valolasi(Osat.ORANSSI))
		Vehicles.part(bn, B.boxm(Vector3(0.16, 0.12, 0.05)), Vector3(lx, 0.78, zb + 0.015), Osat.valolasi(Osat.KIRKAS))
	Vehicles._bevel_box(bn, Vector3(WIDTH + 0.04, 0.24, 0.2), Vector3(0, 0.36, zb + 0.02), 0.04, B.mat(Color(0.18, 0.18, 0.19)))
	Vehicles._plate(bn, Vector3(0, 0.37, zb + 0.12), true, plate)
