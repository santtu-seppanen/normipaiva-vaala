extends RefCounted
## 90-luvun suomalainen linja-auto (12 m, kaksiakselinen pika- ja vakiovuoroauto): yhteinen malli Kajaanin linja-autoaseman
## pihaliikenteelle (linja_autoliikenne.gd) ja bussimatkan välianimaatiolle (cutscene.gd bus_ride).
## Kehys kuten Vehicles-autoissa: keula -Z, kuljettaja vasemmalla (-X), ovet oikealla kyljellä (+X), maa y = 0.
## Kori: kylkipaneelit kaarevin pyöräaukoin ja ovien kohdalta katkaistuina (aukoista näkyy pyörä ja tumma pyöräkotelo),
## vyölinja, ikkunanauha puoliläpinäkyvää lasia pilarein (matkustamo: _verhoilu ja _penkki), pyöristetty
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
const HEIGHT := 3.42
const WHEEL_R := 0.5
const KAARI := 0.6  # pyöränaukon säde
const HELMA := 0.32  # kyljen alareuna
const AXLES := [-3.6, 2.4]  # etu- ja taka-akseli (z)
const DOORS := [[-5.55, -4.5], [0.0, 1.05]]  # etuovi ja keskiovi (z0, z1) oikealla kyljellä
const BELT := 1.74  # vyölinja (matkustamon ikkunoiden alareuna): 0,68 lattiasta eli istujan kyynärpään kohdalla
const BELT_EDESSA := 1.24  # tuulilasin, etuoven edustan ja kuljettajan sivuikkunan alareuna (kuljettaja istuu matalammalla)
const PORRAS_Z := -4.0  # vyölinjan porras vasemmalla kyljellä: kuljettajan sivuikkuna päättyy ja matkustamo alkaa
const WIN_TOP := 2.78  # ikkunanauhan yläreuna: istujan silmien (n. 2,35) ja päälaen (n. 2,5) yläpuolella
const ROOF_Y := 3.12  # kattokuoren alapinta (matkustamon katto, 2,0 m lattiasta)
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
			var pts := PackedVector2Array([Vector2(o[0], HELMA), Vector2(o[1], HELMA)])
			if sx < 0.0:  # vyölinja laskee kuljettajan ikkunan kohdalla
				pts.append_array([Vector2(o[1], BELT), Vector2(PORRAS_Z, BELT), Vector2(PORRAS_Z, BELT_EDESSA), Vector2(o[0], BELT_EDESSA)])
			else:
				var yla: float = BELT_EDESSA if o[1] <= DOORS[0][0] else BELT
				pts.append_array([Vector2(o[1], yla), Vector2(o[0], yla)])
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
	# Vyölinjan lista, ikkunanauha (lasi), pilarit ja sisätila. Jaksot [z0, z1, alareuna]: oikealla katkaistu ovien kohdalta
	# (avattu ovi ei saa jäädä lasin taakse).
	for sx: float in [-1.0, 1.0]:
		var jaksot: Array = [[zf + 0.15, PORRAS_Z, BELT_EDESSA], [PORRAS_Z, zb - 0.3, BELT]] if sx < 0.0 else \
			[[zf + 0.15, DOORS[0][0], BELT_EDESSA], [DOORS[0][1], DOORS[1][0], BELT], [DOORS[1][1], zb - 0.3, BELT]]
		for j: Array in jaksot:
			var ala: float = j[2] + 0.06
			var wh: float = WIN_TOP - ala
			Vehicles.part(bn, B.boxm(Vector3(0.07, 0.1, j[1] - j[0])), Vector3(sx * (hw - 0.03), ala - 0.03, (j[0] + j[1]) / 2.0), paint)
			Vehicles.part(bn, B.boxm(Vector3(0.02, wh, j[1] - j[0])), Vector3(sx * (hw - 0.01), ala + wh / 2.0, (j[0] + j[1]) / 2.0), glass)
			for r: float in [ala + 0.012, WIN_TOP - 0.012]:  # kumitiiviste lasin ylä- ja alareunassa
				Vehicles.part(bn, B.boxm(Vector3(0.012, 0.024, j[1] - j[0])), Vector3(sx * (hw + 0.002), r, (j[0] + j[1]) / 2.0), dark)
		for pz: float in _pilarit(sx):
			var ala: float = BELT if pz >= PORRAS_Z else BELT_EDESSA
			Vehicles.part(bn, B.boxm(Vector3(0.05, WIN_TOP - ala, 0.11)), Vector3(sx * hw, (WIN_TOP + ala) / 2.0, pz), paint)
		Vehicles.part(bn, B.boxm(Vector3(0.05, WIN_TOP - BELT, 0.5)), Vector3(sx * hw, (WIN_TOP + BELT) / 2.0, zb - 0.25), paint)  # takakulma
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
	var sec := PackedVector2Array([Vector2(-hw, ROOF_Y), Vector2(hw, ROOF_Y), Vector2(hw, HEIGHT - 0.27), Vector2(hw - 0.07, HEIGHT - 0.15),
		Vector2(hw - 0.23, HEIGHT - 0.05), Vector2(hw - 0.45, HEIGHT), Vector2(-hw + 0.45, HEIGHT), Vector2(-hw + 0.23, HEIGHT - 0.05), Vector2(-hw + 0.07, HEIGHT - 0.15),
		Vector2(-hw, HEIGHT - 0.27)])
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
			"kylki": hw, "vyo": BELT_EDESSA + 0.04, "katto": HEIGHT, "lasi_x": hw, "vyo_x": hw, "katto_x": hw, "levein": BELT_EDESSA + 0.04, "kupera": 0.0,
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


# --- Matkustamo --------------------------------------------------------------------------------------------------------
# Esikuvat: Commons "MAN Lion's Coach (old generation) interior.jpg" (linjurin sisätila Suomessa: korkeat kuviolliset selkänojat,
# harmaat niskaliinat, hattuhyllyt valaisimineen, tummat laskosverhot, ikkunan alareuna istujan kyynärpäässä) ja "Inside
# Netti-Nysse bus.JPG" (vaaleat verhouslevyt, sivukanavat).

const PUTKI := Color(0.75, 0.76, 0.78)
const RIVIVALI := 0.86
const ISTUIN_W := 0.225  # istuimen puolileveys
const ISTUIN_X := [0.885, 0.43]  # ikkuna- ja käytäväpaikan keskikohta


## Penkkirivien z-paikat kyljellä sx (oikealla keskioven kohta jää auki).
static func penkkirivit(sx: float) -> Array:
	var r: Array = []
	var z := -3.7 + (RIVIVALI if sx < 0.0 else 0.0)  # vasemmalla ensimmäinen rivi jää väliseinän taakse
	while z < 5.3:
		if sx < 0.0 or z < DOORS[1][0] - 0.6 or z > DOORS[1][1] + 0.3:
			r.append(z)
		z += RIVIVALI
	return r


static func _pilarit(sx: float) -> Array:
	var r: Array = [PORRAS_Z] if sx < 0.0 else []
	var z := -2.7 if sx < 0.0 else -3.0
	while z < LENGTH / 2.0 - 0.5:
		if sx < 0.0 or not DOORS.any(func(d: Array) -> bool: return z > d[0] - 0.08 and z < d[1] + 0.08):
			r.append(z)
		z += 1.38
	if sx > 0.0:
		r.append_array([DOORS[0][1] + 0.05, DOORS[1][0] - 0.05, DOORS[1][1] + 0.05])
	return r


## Pehmuste: pyöristetty poikkileikkaus (superellipsi) kuljetettuna pitkin osia [y, z, puolileveys, puolipaksuus, normaalin kulma].
## Normaali osoittaa istujaan; sivutuet nousevat istujan puolella (tuki). Suljettu molemmista päistä.
static func _pehmuste(osat: Array, tuki: float) -> ArrayMesh:
	var n := 24
	var renkaat: Array = []
	for o: Array in osat:
		var rengas := PackedVector3Array()
		var nrm := Vector3(0, sin(o[4]), -cos(o[4]))
		for k in n:
			var a := TAU * k / n
			var c := cos(a)
			var s := sin(a)
			var u := signf(c) * pow(absf(c), 0.42)
			var d: float = signf(s) * pow(absf(s), 0.55) * o[3]
			if s > 0.0:
				d += tuki * pow(absf(u), 4.0) * minf(o[3] / 0.05, 1.0) * s
			rengas.append(Vector3(u * o[2], o[0], o[1]) + nrm * d)
		renkaat.append(rengas)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kesk := Vector3.ZERO
	for r: PackedVector3Array in renkaat:
		for q in r:
			kesk += q
	kesk /= renkaat.size() * n
	var kolmio := func(a: Vector3, b: Vector3, c: Vector3, ulos: Vector3) -> void:
		if (b - a).cross(c - a).dot(ulos) > 0.0:  # Godot: etupuoli myötäpäivään
			var x := b
			b = c
			c = x
		for q: Vector3 in [a, b, c]:
			st.add_vertex(q)
	for i in renkaat.size() - 1:
		var r0: PackedVector3Array = renkaat[i]
		var r1: PackedVector3Array = renkaat[i + 1]
		var c0 := Vector3(0, osat[i][0], osat[i][1])
		var c1 := Vector3(0, osat[i + 1][0], osat[i + 1][1])
		for k in n:
			var j := (k + 1) % n
			var ulos := (r0[k] + r0[j] + r1[k] + r1[j]) / 4.0 - (c0 + c1) / 2.0
			kolmio.call(r0[k], r0[j], r1[j], ulos)
			kolmio.call(r0[k], r1[j], r1[k], ulos)
	for e: Array in [[0, 1], [renkaat.size() - 1, renkaat.size() - 2]]:
		var r: PackedVector3Array = renkaat[e[0]]
		var c := Vector3(0, osat[e[0]][0], osat[e[0]][1])
		var ulos := c - Vector3(0, osat[e[1]][0], osat[e[1]][1])
		for k in n:
			kolmio.call(c, r[k], r[(k + 1) % n], ulos)
	st.index()
	st.generate_normals()
	return st.commit()


static var _meshit := {}


## Selkänojan keskilinja: [y, z, puolileveys, puolipaksuus, normaalin kulma]. Kallistus 9° ja pyöristetty yläreuna.
static func _selka(ds := 0.0, dw := 0.0, y0 := 0.36) -> Array:
	var r: Array = []
	for o: Array in [[0.36, 0.15, 0.035], [0.39, 0.205, 0.055], [0.55, 0.215, 0.066], [0.75, 0.21, 0.06], [0.95, 0.205, 0.056], [1.08, 0.195, 0.05],
			[1.15, 0.175, 0.043], [1.19, 0.14, 0.03], [1.205, 0.09, 0.012]]:
		if o[0] >= y0:
			r.append([o[0], 0.215 + (o[0] - 0.36) * tan(deg_to_rad(9.0)), o[1] + dw, o[2] + ds, deg_to_rad(9.0)])
	return r


## Istuin: tyyny ja selkänoja yhtenä verkkona, lattia y = 0, istumapinta y = 0,48, etupuoli -Z.
static func _istuin_mesh() -> ArrayMesh:
	if not _meshit.has("istuin"):
		var st := SurfaceTool.new()
		var pi2 := PI / 2.0
		st.append_from(_pehmuste(_selka(), 0.03), 0, Transform3D.IDENTITY)
		st.append_from(_pehmuste([[0.4, 0.23, 0.19, 0.03, pi2], [0.405, 0.2, 0.215, 0.06, pi2], [0.41, 0.0, ISTUIN_W, 0.07, pi2],
			[0.415, -0.16, ISTUIN_W, 0.066, pi2], [0.405, -0.225, 0.215, 0.054, pi2 - 0.3], [0.385, -0.255, 0.19, 0.03, pi2 - 0.8]], 0.018), 0, Transform3D.IDENTITY)
		_meshit.istuin = st.commit()
	return _meshit.istuin


## Muovinen takakuori ja istuimen pohja.
static func _kuori_mesh() -> ArrayMesh:
	if not _meshit.has("kuori"):
		var st := SurfaceTool.new()
		var o: Array = []
		for s: Array in _selka(-0.012, -0.012):
			if s[0] < 1.1:
				o.append([s[0], s[1] + 0.03, s[2], s[3], s[4]])
		st.append_from(_pehmuste(o, 0.0), 0, Transform3D.IDENTITY)
		st.append_from(_pehmuste([[0.34, 0.24, 0.18, 0.02, PI / 2.0], [0.34, 0.2, 0.2, 0.03, PI / 2.0], [0.345, -0.18, 0.2, 0.03, PI / 2.0],
			[0.35, -0.22, 0.18, 0.015, PI / 2.0]], 0.0), 0, Transform3D.IDENTITY)
		_meshit.kuori = st.commit()
	return _meshit.kuori


## Niskaliina selkänojan yläosan yli.
static func _liina_mesh() -> ArrayMesh:
	if not _meshit.has("liina"):
		_meshit.liina = _pehmuste(_selka(0.006, -0.05, 0.94), 0.012)
	return _meshit.liina


## 90-luvun linja-autoplyysi: tummansininen pohja, jossa turkoosia, punaista ja keltaista viirua. Kuvio kulkee korin mukana.
static func _plyysi() -> StandardMaterial3D:
	if not _meshit.has("plyysi"):
		var rng := RandomNumberGenerator.new()
		rng.seed = 1991
		var k := 128
		var im := Image.create(k, k, false, Image.FORMAT_RGB8)
		for y in k:
			for x in k:
				im.set_pixel(x, y, Color(0.1, 0.15, 0.33).lightened(rng.randf() * 0.07))
		for i in 46:
			var p := Vector2(rng.randf() * k, rng.randf() * k)
			var a := rng.randf_range(-0.5, 0.5) + (PI / 2.0 if i % 3 == 0 else 0.6)
			var vari: Color = [Color(0.2, 0.52, 0.6), Color(0.7, 0.2, 0.24), Color(0.8, 0.64, 0.26), Color(0.32, 0.4, 0.72)][i % 4]
			for s in rng.randi_range(9, 18):
				a += rng.randf_range(-0.16, 0.16)
				p += Vector2(cos(a), sin(a))
				for d in (2 if i % 2 == 0 else 1):
					im.set_pixel(posmod(int(p.x) + d, k), posmod(int(p.y), k), vari.lightened(rng.randf() * 0.1))
		im.generate_mipmaps()
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(im)
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 2.6
		m.roughness = 1.0
		m.metallic_specular = 0.1
		_meshit.plyysi = m
	return _meshit.plyysi


static func _keinonahka() -> StandardMaterial3D:
	if not _meshit.has("nahka"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.13, 0.13, 0.15)
		m.roughness = 0.6
		_meshit.nahka = m
	return _meshit.nahka


## Kahden istuimen penkki kyljellä sx rivillä z: istuimet, kuoret, niskaliinat, käsinoja, jalka ja kädensija käytävällä.
static func _penkki(bn: Node3D, sx: float, z: float) -> void:
	for x: float in ISTUIN_X:
		var p := Vector3(sx * x, FLOOR, z)
		Vehicles.part(bn, _istuin_mesh(), p, _plyysi())
		Vehicles.part(bn, _kuori_mesh(), p, Vehicles.plastic())
		Vehicles.part(bn, _liina_mesh(), p, B.mat(Color(0.66, 0.68, 0.71)))
	var kx := sx * 0.182  # käytävän reuna
	Vehicles._bevel_box(bn, Vector3(0.045, 0.05, 0.3), Vector3(kx, FLOOR + 0.64, z + 0.06), 0.018, _keinonahka())
	Vehicles.part(bn, B.boxm(Vector3(0.025, 0.24, 0.04)), Vector3(kx, FLOOR + 0.52, z + 0.17), Vehicles.plastic())
	Vehicles._bevel_box(bn, Vector3(0.05, 0.33, 0.09), Vector3(sx * 0.39, FLOOR + 0.165, z + 0.02), 0.012, B.mat(Color(0.3, 0.31, 0.33)))
	Vehicles._bevel_box(bn, Vector3(0.06, 0.03, 0.4), Vector3(sx * 0.39, FLOOR + 0.018, z + 0.02), 0.01, B.mat(Color(0.3, 0.31, 0.33)))
	Vehicles.part(bn, B.boxm(Vector3(0.78, 0.04, 0.05)), Vector3(sx * 0.77, FLOOR + 0.3, z + 0.02), B.mat(Color(0.3, 0.31, 0.33)))  # palkki seinään
	var y := FLOOR + 1.02
	var tz := z + 0.215 + 0.66 * tan(deg_to_rad(9.0))
	B.tube(bn, Vector3(sx * 0.228, y - 0.1, tz), Vector3(sx * 0.194, y - 0.07, tz + 0.02), 0.011, PUTKI)
	B.tube(bn, Vector3(sx * 0.194, y - 0.07, tz + 0.02), Vector3(sx * 0.194, y + 0.05, tz + 0.03), 0.011, PUTKI)
	B.tube(bn, Vector3(sx * 0.194, y + 0.05, tz + 0.03), Vector3(sx * 0.228, y + 0.08, tz + 0.025), 0.011, PUTKI)


## Seinäverhous ikkunoiden alla, ikkunapenkki, pilarien verhous, laskosverhot, hattuhyllyt valaisimineen, käytävämatto ja kattovalot.
static func _verhoilu(bn: Node3D) -> void:
	var hw := WIDTH / 2.0
	var x := hw - 0.09
	var levy := B.mat(Color(0.7, 0.68, 0.63))
	var kangas := B.mat(Color(0.3, 0.33, 0.42))
	var verho := B.mat(Color(0.45, 0.16, 0.17))
	var verho2 := B.mat(Color(0.36, 0.12, 0.13))
	var lamppu := B.unshaded(Color(1.0, 0.96, 0.86))
	var tausta := LENGTH / 2.0 - 0.12
	for sx: float in [-1.0, 1.0]:
		var osat: Array = [[PORRAS_Z, tausta]] if sx < 0.0 else [[DOORS[0][1] + 0.02, DOORS[1][0] - 0.02], [DOORS[1][1] + 0.02, tausta]]
		for o: Array in osat:
			var zc: float = (o[0] + o[1]) / 2.0
			var zl: float = o[1] - o[0]
			Vehicles.part(bn, B.boxm(Vector3(0.02, BELT - FLOOR, zl)), Vector3(sx * x, (BELT + FLOOR) / 2.0, zc), levy)
			Vehicles.part(bn, B.boxm(Vector3(0.024, 0.34, zl)), Vector3(sx * (x - 0.002), FLOOR + 0.42, zc), kangas)
			Vehicles._bevel_box(bn, Vector3(0.06, 0.03, zl), Vector3(sx * (hw - 0.035), BELT + 0.075, zc), 0.01, levy)  # ikkunapenkki
			Vehicles._bevel_box(bn, Vector3(0.05, 0.1, zl), Vector3(sx * (x - 0.03), FLOOR + 0.08, zc), 0.015, B.mat(Color(0.42, 0.42, 0.43)))  # lämpökanava
			# Hattuhylly: pohja, pyöristetty etureuna, kaide ja valonauha.
			Vehicles.part(bn, B.boxm(Vector3(0.44, 0.022, zl)), Vector3(sx * (hw - 0.3), WIN_TOP + 0.07, zc), kangas)
			Vehicles._bevel_box(bn, Vector3(0.05, 0.09, zl), Vector3(sx * (hw - 0.53), WIN_TOP + 0.09, zc), 0.02, levy)
			Vehicles.part(bn, B.boxm(Vector3(0.022, 0.03, zl - 0.1)), Vector3(sx * (hw - 0.56), WIN_TOP + 0.08, zc), lamppu)
			B.tube(bn, Vector3(sx * (hw - 0.53), WIN_TOP + 0.18, o[0] + 0.03), Vector3(sx * (hw - 0.53), WIN_TOP + 0.18, o[1] - 0.03), 0.011, PUTKI)
			B.tube(bn, Vector3(sx * (x - 0.02), WIN_TOP - 0.02, o[0] + 0.03), Vector3(sx * (x - 0.02), WIN_TOP - 0.02, o[1] - 0.03), 0.008, PUTKI)  # verhotanko
			Vehicles.part(bn, B.boxm(Vector3(0.06, ROOF_Y - WIN_TOP, zl)), Vector3(sx * (hw - 0.11), (ROOF_Y + WIN_TOP) / 2.0, zc), levy)
		for z: float in penkkirivit(sx):  # lukuvalot ja ilmasuuttimet hyllyn alla istujien yllä
			Vehicles._bevel_box(bn, Vector3(0.2, 0.025, 0.3), Vector3(sx * 0.92, WIN_TOP + 0.05, z - 0.05), 0.01, B.mat(Color(0.5, 0.5, 0.5)))
			for k: float in [-0.05, 0.05]:
				Vehicles.part(bn, B.cyl(0.022, 0.022, 0.02, 10), Vector3(sx * 0.92 + k, WIN_TOP + 0.035, z), Vehicles.plastic())
		for z: float in _pilarit(sx):
			if z < PORRAS_Z - 0.1 or (sx > 0.0 and DOORS.any(func(d: Array) -> bool: return z > d[0] - 0.1 and z < d[1] + 0.1)):
				continue
			Vehicles._bevel_box(bn, Vector3(0.05, WIN_TOP - BELT - 0.08, 0.13), Vector3(sx * (hw - 0.05), (WIN_TOP + BELT + 0.08) / 2.0, z), 0.015, levy)
			for k in 5:  # laskostettu verho pilarin edessä
				Vehicles._bevel_box(bn, Vector3(0.045, WIN_TOP - BELT - 0.12, 0.045), Vector3(sx * (x - 0.02 - 0.014 * (k % 2)), (WIN_TOP + BELT + 0.06) / 2.0, z + (k - 2) * 0.04),
					0.014, verho if k % 2 == 0 else verho2)
			Vehicles.part(bn, B.boxm(Vector3(0.075, 0.03, 0.17)), Vector3(sx * (x - 0.027), BELT + 0.42, z), verho2)  # verhoside
	Vehicles.part(bn, B.boxm(Vector3(0.34, 0.012, LENGTH / 2.0 - PORRAS_Z - 0.4)), Vector3(0, FLOOR + 0.004, (LENGTH / 2.0 + PORRAS_Z) / 2.0), B.mat(Color(0.17, 0.17, 0.2)))
	for z: float in [-3.0, -0.6, 1.8, 4.2]:  # kattovalaisimet
		Vehicles._bevel_box(bn, Vector3(0.22, 0.035, 1.1), Vector3(0, ROOF_Y - 0.055, z), 0.012, lamppu)


## Matkustamo lasien takana: lattia, istuinrivit kahden istuimen penkein, kattoverhous, kojelauta, ratti ja kuljettaja.
static func _interior(bn: Node3D, driver: bool) -> void:
	var hw := WIDTH / 2.0
	# Matkustamon lattia kuljettajan takaa, kuljettajan ja etuoven kohdalla matalampi lattia (yläpinnat FLOOR ja DRIVER_FLOOR).
	var fz0 := DRIVER_Z + 0.7  # kuljettajan istuimen takareunan takana
	Vehicles.part(bn, B.boxm(Vector3(WIDTH - 0.16, 0.06, LENGTH / 2.0 - 0.3 - fz0)), Vector3(0, FLOOR - 0.03, (fz0 + LENGTH / 2.0 - 0.3) / 2.0), B.mat(Color(0.3, 0.3, 0.32)))
	Vehicles.part(bn, B.boxm(Vector3(WIDTH - 0.16, 0.06, fz0 + LENGTH / 2.0 - 0.15)), Vector3(0, DRIVER_FLOOR - 0.03, (fz0 - LENGTH / 2.0 + 0.15) / 2.0), B.mat(Color(0.3, 0.3, 0.32)))
	Vehicles.part(bn, B.boxm(Vector3(WIDTH - 0.16, FLOOR - DRIVER_FLOOR, 0.06)), Vector3(0, (FLOOR + DRIVER_FLOOR) / 2.0, fz0), B.mat(Color(0.26, 0.26, 0.28)))
	Vehicles.part(bn, B.boxm(Vector3(WIDTH - 0.16, 0.04, LENGTH - 0.4)), Vector3(0, ROOF_Y - 0.02, 0.1), B.mat(Color(0.85, 0.84, 0.8)))
	_verhoilu(bn)
	for sx: float in [-1.0, 1.0]:
		for z: float in penkkirivit(sx):
			_penkki(bn, sx, z)
	# Kuljettajan paikka: kojelauta, ratti ja istuin.
	Vehicles.part(bn, B.boxm(Vector3(WIDTH - 0.2, 0.28, 0.32)), Vector3(0, BELT_EDESSA + 0.02, -5.76), B.mat(Color(0.12, 0.12, 0.13)))
	Vehicles.ohjauspyora(bn, RATTI, RATTI_R, B.mat(Color(0.1, 0.1, 0.1)), 0.7)
	var kp := Vector3(-0.72, DRIVER_FLOOR - 0.1, DRIVER_Z + 0.1)
	for o: Array in [[_istuin_mesh(), _keinonahka()], [_kuori_mesh(), Vehicles.plastic()]]:
		Vehicles.part(bn, o[0], kp, o[1])
	Vehicles._bevel_box(bn, Vector3(0.34, 0.24, 0.34), Vector3(-0.72, DRIVER_FLOOR + 0.12, DRIVER_Z + 0.02), 0.03, Vehicles.plastic())  # jalusta
	# Väliseinä kuljettajan takana: laminaattilevy, putkikehys ja savulasi.
	var vz := PORRAS_Z + 0.02
	Vehicles._bevel_box(bn, Vector3(0.86, 0.95, 0.03), Vector3(-0.72, FLOOR + 0.42, vz), 0.01, B.mat(Color(0.5, 0.48, 0.46)))
	Vehicles.part(bn, B.boxm(Vector3(0.8, 0.5, 0.012)), Vector3(-0.72, FLOOR + 1.16, vz), Osat.lasi())
	B.tube(bn, Vector3(-0.28, FLOOR, vz), Vector3(-0.28, ROOF_Y - 0.03, vz), 0.018, PUTKI)
	B.tube(bn, Vector3(-1.15, FLOOR + 1.42, vz), Vector3(-0.28, FLOOR + 1.42, vz), 0.014, PUTKI)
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
				if not is_instance_valid(ch) or not ch.is_inside_tree():
					return  # bussi poistettiin saman tien (laiturin tyhjennys)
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
	Vehicles.part(bn, B.boxm(Vector3(WIDTH, BELT_EDESSA - 0.3, 0.1)), Vector3(0, (BELT_EDESSA + 0.3) / 2.0, zf + 0.05), paint)
	Vehicles.part(bn, B.boxm(Vector3(WIDTH + 0.01, 0.22, 0.012)), Vector3(0, 0.89, zf - 0.001), stripe_m)
	# Tuulilasi kallistettuna (alareuna edempänä), keskipilari ja A-pilarit.
	var ws := Vehicles.slab(bn, Vector3(0, BELT_EDESSA + 0.04, zf + 0.0), Vector3(0, WIN_TOP + 0.02, zf + 0.16), WIDTH - 0.12, 0.02, glass)
	ws.name = "Tuulilasi"
	Vehicles.slab(bn, Vector3(0, BELT_EDESSA + 0.04, zf - 0.02), Vector3(0, WIN_TOP + 0.02, zf + 0.14), 0.07, 0.05, B.mat(Color(0.1, 0.1, 0.1)))
	for sx: float in [-1.0, 1.0]:
		Vehicles.slab(bn, Vector3(sx * (hw - 0.04), BELT_EDESSA, zf + 0.02), Vector3(sx * (hw - 0.04), WIN_TOP + 0.04, zf + 0.18), 0.09, 0.1, paint)
		# Pyyhkimet lepoasennossa alareunassa.
		Vehicles.part(bn, B.boxm(Vector3(0.75, 0.025, 0.025)), Vector3(sx * 0.55, BELT_EDESSA + 0.1, zf - 0.02), B.mat(Color(0.08, 0.08, 0.08)), Vector3(0, 0, sx * 0.12))
	# Kohdekyltti: musta kotelo tuulilasin yllä, oranssi teksti.
	Vehicles.part(bn, B.boxm(Vector3(WIDTH - 0.1, 0.42, 0.1)), Vector3(0, WIN_TOP + 0.29, zf), paint)
	var teksti := dest  # tyhjää reunoille: kyltti on aina keulan levyinen
	while ThemeDB.fallback_font.get_string_size(teksti, HORIZONTAL_ALIGNMENT_LEFT, -1, 42).x * 0.005 < 1.55:
		teksti = " " + teksti + " "
	var dp := B.sign_plate(bn, teksti, Color(0.03, 0.03, 0.03), Color(1.0, 0.62, 0.1), 0.2, 42, Color(0.03, 0.03, 0.03))
	dp.position = Vector3(0, WIN_TOP + 0.29, zf - 0.075)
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
		var a := Vector3(sx * (hw - 0.05), ROOF_Y, zf + 0.25)
		var m := Vector3(sx * (hw + 0.22), ROOF_Y, zf - 0.2)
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
	Vehicles.part(bn, B.boxm(Vector3(1.8, 0.62, 0.03)), Vector3(0, 2.2, zb + 0.012), glass)
	Vehicles.part(bn, B.boxm(Vector3(1.88, 0.7, 0.03)), Vector3(0, 2.2, zb + 0.002), B.mat(Color(0.05, 0.05, 0.06)))  # takaikkunan kumilista ja tumma sisus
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
