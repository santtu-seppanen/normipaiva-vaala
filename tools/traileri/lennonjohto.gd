extends RefCounted
## Trailerin lavastus (jytina.gd): Utajärven lennonjohto, josta utajärviset lähettävät ja ohjaavat lennokkinsa. Ei pelissä.
## Esikuva käyttäjän valokuva lennonjohtotornista (2026-12-25): ulospäin kallistuvat ikkunat, niiden alla viisto ohjauspulpetti
## täynnä nappeja, istuva lennonjohtaja luuri kädessä ja seisovat miehet vieressä. Kenttä ja torni ovat keksittyjä.
##
## Kehys: origo tornin lattialla, ikkuna ja kiitotie -Z:ssa, pulpetti z = -1,6..-0,8 ja ohjaajat sen takana kasvot -Z:aan.
## Käyttö: var t := Lennonjohto.lavasta(solmu); 5 ruutua; Lennonjohto.istuta(t).

const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Malli := preload("res://scripts/lennokki_malli.gd")
const V := preload("res://scripts/vehicles.gd")
const B := preload("res://scripts/build.gd")

const Seat := preload("res://scripts/seat.gd")
const Ote := preload("res://scripts/ote.gd")
const Sotilas := preload("res://scripts/sotilas.gd")

const HARMAA := Color(0.4, 0.43, 0.43)
## Kaksi istuvaa ohjaajaa ja kaksi seisojaa: [ulkonäkö, paikka, suunta, istuu, maastopuku].
const OHJAAJAT := [
	[{"shirt": HARMAA, "pants": HARMAA, "shoes": Color(0.08, 0.08, 0.08), "shoe": "tyokenka", "hair": "Hair_SimpleParted",
		"hair_color": Color(0.16, 0.11, 0.08), "height": 1.76, "belly": 0.2}, Vector3(-0.2, 0, -0.38), 0.0, true, false],
	[{"shirt": HARMAA, "pants": HARMAA, "shoes": Color(0.08, 0.08, 0.08), "shoe": "tyokenka", "hair": "Hair_Buzzed",
		"hair_color": Color(0.5, 0.4, 0.26), "height": 1.74, "belly": 0.1}, Vector3(1.75, 0, -0.38), 0.0, true, false],
	[{"shirt": HARMAA, "pants": HARMAA, "shoes": Color(0.08, 0.08, 0.08), "shoe": "tyokenka", "hair": "Hair_Buzzed",
		"hair_color": Color(0.35, 0.24, 0.15), "height": 1.8, "belly": 0.1}, Vector3(0.95, 0, 0.3), 0.35, false, false],
	[{"shirt": Color(0.3, 0.33, 0.2), "pants": Color(0.3, 0.33, 0.2), "shoes": Color(0.08, 0.08, 0.08), "shoe": "tyokenka", "hair": "Hair_SimpleParted",
		"hair_color": Color(0.42, 0.28, 0.16), "height": 1.86, "belly": 0.5, "bulk": 0.3}, Vector3(0.1, 0, 0.62), 0.45, false, true]]
const PULPETTI := Vector3(0, 0.92, -1.22)  # kannen keskikohta
const KALTEVUUS := 0.28  # rad, etureuna (ohjaajan puoli) alempana
const Lippu := preload("res://scripts/utajarvi_lippu.gd")
const KOKO := 2.0  # lennokin mittakaava kentällä
const KISKOT_X := [-1.0, -8.0, -15.0, -22.0]
const KISKO_Z := -13.0  # kiskon alapää
const KISKO_Y := 1.5  # yläpaarre alapäässä
const KISKO_L := 10.0
const KISKO_KULMA := 0.3  # rad
const TORNI := 6.0  # m: lattia kentän pinnasta


# --- Torni ja kenttä -------------------------------------------------------------------------------------------------

## Tornin huone, kiitotie ja miehistö. Palauttaa {"miehet", "tuolit", "koneet": lennokit kiskoillaan}.
static func lavasta(isa: Node3D) -> Dictionary:
	var seina := V._mat("torni_seina", Color(0.74, 0.73, 0.68), 0.0, 0.9)
	var karmi := V._mat("torni_karmi", Color(0.2, 0.2, 0.19), 0.3, 0.6)
	var kaihdin := V._mat("torni_kaihdin", Color(0.08, 0.09, 0.1), 0.0, 0.7)
	V.part(isa, B.boxm(Vector3(8.0, 0.1, 5.0)), Vector3(0, -0.05, 0.75), V._mat("torni_lattia", Color(0.25, 0.26, 0.28), 0.0, 0.9))
	V.part(isa, B.boxm(Vector3(8.6, 0.14, 5.7)), Vector3(0, 2.62, 0.55), seina)
	V.part(isa, B.boxm(Vector3(8.0, 2.6, 0.1)), Vector3(0, 1.3, 3.2), seina)
	V.part(isa, B.boxm(Vector3(8.0, 0.92, 0.1)), Vector3(0, 0.46, -1.7), seina)
	# Ulospäin kallistuva ikkunaseinä: karmit, vaakapuut ja ylös rullattu tumma kaihdin.
	var kall := atan2(0.35, 1.65)
	var pit := Vector2(0.35, 1.65).length()
	for i in 7:
		V.part(isa, B.boxm(Vector3(0.09, pit, 0.12)), Vector3(-4.0 + i * 8.0 / 6.0, 0.92 + 0.82, -1.7 - 0.175), karmi, Vector3(-kall, 0, 0))
	V.part(isa, B.boxm(Vector3(8.0, 0.07, 0.16)), Vector3(0, 0.95, -1.7), karmi)
	V.part(isa, B.boxm(Vector3(8.2, 0.12, 0.16)), Vector3(0, 2.52, -2.04), karmi)
	V.part(isa, B.boxm(Vector3(8.0, 0.2, 0.03)), Vector3(0, 2.4, -1.95), kaihdin, Vector3(-kall, 0, 0))
	for s: float in [-1.0, 1.0]:  # päätyikkunat
		V.part(isa, B.boxm(Vector3(0.1, 0.92, 4.9)), Vector3(4.0 * s, 0.46, 0.75), seina)
		for z: float in [-1.7, -0.1, 1.5, 3.1]:
			V.part(isa, B.boxm(Vector3(0.12, 1.65, 0.09)), Vector3(4.0 * s, 1.74, z), karmi)
		V.part(isa, B.boxm(Vector3(0.03, 0.2, 4.9)), Vector3(3.96 * s, 2.42, 0.75), kaihdin)
	_pulpetti(isa)
	# Torni ulkoa: jalusta, masto ja kyltti kiitotielle päin.
	V.part(isa, B.boxm(Vector3(4.6, TORNI, 3.6)), Vector3(0, -TORNI / 2.0 - 0.1, 0.4), seina)
	V.part(isa, B.cyl(0.03, 0.05, 4.0, 8), Vector3(1.6, 4.7, 0.6), karmi)
	var iso := B.sign_plate(isa, "UTAJÄRVI", Color(0.1, 0.25, 0.5), Color.WHITE, 0.7, 90)
	iso.position = Vector3(0, -1.3, -1.45)
	iso.rotation.y = PI
	_kentta(isa)
	# Lipputanko kentän laidassa: utajärvisten lippu näkyy myös tornin ikkunasta.
	V.part(isa, B.cyl(0.05, 0.09, 11.0, 12), Vector3(9.0, -TORNI + 5.5, -13.0), V._mat("kentta_valko", Color(0.92, 0.92, 0.9), 0.0, 0.8))
	var lippu := Lippu.liehuva(isa, 4.4)
	lippu.position = Vector3(8.93, -TORNI + 10.8, -13.0)
	lippu.rotation.y = PI  # tuuli vie kankaan kiitotien päälle päin
	var miehet: Array = []
	var tuolit: Array = []
	for o: Array in OHJAAJAT:
		var r := Looks.make(isa, Sotilas.look(o[0]) if o[4] else o[0])
		if o[4]:
			Sotilas.dress(r, false)
		r.position = o[1]
		r.rotation.y = o[2]
		r.play("Sitting_Idle" if o[3] else "Idle", 0.0)
		miehet.append(r)
		if o[3]:
			tuolit.append(_tuoli(isa, o[1]))
	return {"miehet": miehet, "tuolit": tuolit, "koneet": _kiskot(isa)}


## Ohjaajat tuoleille: vasen käsi pulpetilla, oikeassa käyrä radioluuri suun edessä (ensimmäinen) tai ohjainsauva (toinen).
## Kutsu, kun hahmot ovat olleet puussa vähintään 4 ruutua.
static func istuta(t: Dictionary) -> void:
	for i in 2:
		var r: Node3D = t.miehet[i]
		Pose.sit(r, t.tuolit[i], Pose.SUORA)
		r.set_override("spine_01", Vector3.RIGHT, -0.2)
		r.refresh_pose()
		var inv := r.transform.affine_inverse()
		var x: float = (OHJAAJAT[i][1] as Vector3).x
		_kasi_pulpetille(r, "_l", inv, x - 0.24)
		if i == 0:
			var paa: Vector3 = r.bone_position("Head")
			var ranne := paa + Vector3(0.13, -0.12, -0.2)
			r.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", ranne, ranne + Vector3(0.35, -0.5, 0.15))
			var luuri := Node3D.new()
			var musta := V._mat("torni_musta", Color(0.05, 0.05, 0.055), 0.1, 0.5)
			V.part(luuri, B.cyl(0.018, 0.018, 0.15, 14), Vector3.ZERO, musta)
			V.part(luuri, B.cyl(0.03, 0.026, 0.045, 16), Vector3(0, 0.09, 0), musta)
			Ote.hold(r, "_r", luuri, 0.018)
		else:
			_kasi_pulpetille(r, "_r", inv, x + 0.24)


## Kämmen pulpetin viistolle kannelle kohtaan x (lavastuksen kehyksessä).
static func _kasi_pulpetille(r: Node3D, lr: String, inv: Transform3D, x: float) -> void:
	var kansi := Basis(Vector3.RIGHT, KALTEVUUS)
	var ranne := inv * (PULPETTI + kansi * Vector3(x, 0.025 + 0.035, 0.3))
	r.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, ranne, ranne + Vector3(-0.3 if lr == "_l" else 0.3, -0.3, 0.4))
	r.set_ik_orient("arm" + lr, Pose.palm_basis(r, lr, kansi * Vector3(0, 0, -1), kansi * Vector3(0, -1, 0)), 1.0)


static func _tuoli(isa: Node3D, p: Vector3) -> Node3D:
	var n := Node3D.new()
	isa.add_child(n)
	n.position = Vector3(p.x, 0, p.z)
	var kangas := V._mat("torni_tuoli", Color(0.12, 0.16, 0.24), 0.0, 0.95)
	var metalli := V._mat("torni_jalka", Color(0.3, 0.3, 0.32), 0.6, 0.4)
	V.part(n, B.boxm(Vector3(0.46, 0.07, 0.44)), Vector3(0, 0.445, 0), kangas)
	V.part(n, B.boxm(Vector3(0.42, 0.42, 0.06)), Vector3(0, 0.8, 0.28), kangas)
	V.part(n, B.boxm(Vector3(0.05, 0.35, 0.03)), Vector3(0, 0.55, 0.27), metalli)
	V.part(n, B.cyl(0.03, 0.03, 0.36, 12), Vector3(0, 0.23, 0), metalli)
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		V.part(n, B.boxm(Vector3(0.04, 0.03, 0.26)), Vector3(sin(a) * 0.13, 0.05, cos(a) * 0.13), metalli, Vector3(0, a, 0))
	Seat.spot(n, {"seat": Vector3(0, 0.48, 0), "front": Vector3(0, 0, -1), "depth": 0.44, "width": 0.46, "ground": 0.0})
	return n


## Ohjauspulpetti ikkunan alla: viisto kansi nappeineen, liukusäätimineen, tutkineen ja papereineen sekä pysty mittaririvi takana.
static func _pulpetti(isa: Node3D) -> void:
	var runko := V._mat("torni_laite", Color(0.27, 0.29, 0.3), 0.2, 0.6)
	var levy := V._mat("torni_levy", Color(0.12, 0.13, 0.14), 0.2, 0.55)
	var vaalea := V._mat("torni_nappi", Color(0.75, 0.75, 0.7), 0.0, 0.5)
	var musta := V._mat("torni_musta", Color(0.05, 0.05, 0.055), 0.1, 0.5)
	var valot := [_hehku("torni_valo0", Color(0.3, 1.0, 0.4), 1.3), _hehku("torni_valo1", Color(1.0, 0.7, 0.2), 1.3), _hehku("torni_valo2", Color(1.0, 0.25, 0.2), 1.3)]
	V.part(isa, B.boxm(Vector3(7.6, 0.84, 0.5)), Vector3(0, 0.42, -1.4), runko)
	var k := Node3D.new()
	isa.add_child(k)
	k.position = PULPETTI
	k.rotation.x = KALTEVUUS
	V.part(k, B.boxm(Vector3(7.6, 0.05, 0.84)), Vector3.ZERO, runko)
	V.part(k, B.boxm(Vector3(7.6, 0.05, 0.05)), Vector3(0, 0.0, 0.43), musta)  # pehmustettu etureuna
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for m in 13:  # paneelit vierekkäin
		var x := -3.6 + m * 0.6
		V.part(k, B.boxm(Vector3(0.56, 0.012, 0.44)), Vector3(x, 0.028, -0.16), levy)
		if m % 4 == 1:  # tutka
			V.part(k, B.cyl(0.19, 0.19, 0.03, 30), Vector3(x, 0.035, -0.16), musta)
			V.part(k, B.cyl(0.165, 0.165, 0.008, 30), Vector3(x, 0.054, -0.16), _hehku("torni_tutka", Color(0.02, 0.22, 0.09), 0.6))
			var viiva := _hehku("torni_viiva", Color(0.3, 1.0, 0.45), 1.6)
			for r: float in [0.07, 0.135]:
				var t := TorusMesh.new()
				t.inner_radius = r - 0.004
				t.outer_radius = r
				V.part(k, t, Vector3(x, 0.058, -0.16), viiva)
			V.part(k, B.boxm(Vector3(0.005, 0.004, 0.15)), Vector3(x + 0.035, 0.06, -0.22), viiva, Vector3(0, -0.5, 0))
			for q: Vector2 in [Vector2(0.06, 0.05), Vector2(0.09, 0.02)]:
				V.part(k, B.cyl(0.011, 0.011, 0.005, 10), Vector3(x + q.x, 0.06, -0.16 + q.y), viiva)
			continue
		for a in 6:
			for b in 5:
				var p := Vector3(x - 0.21 + a * 0.084, 0.042, -0.33 + b * 0.085)
				if m % 4 == 3 and b > 1:  # liukusäätimet
					if b == 3:
						V.part(k, B.boxm(Vector3(0.008, 0.004, 0.2)), p, musta)
						V.part(k, B.boxm(Vector3(0.03, 0.025, 0.02)), p + Vector3(0, 0.01, rng.randf_range(-0.08, 0.08)), vaalea)
					continue
				var u := rng.randf()
				if u < 0.55:
					V.part(k, B.boxm(Vector3(0.042, 0.016, 0.034)), p, vaalea if u < 0.35 else musta)
				elif u < 0.78:
					V.part(k, B.boxm(Vector3(0.042, 0.016, 0.034)), p, valot[rng.randi() % 3])
				else:
					V.part(k, B.cyl(0.016, 0.02, 0.026, 12), p, musta)
	for x: float in [-1.0, 0.85, 2.5]:  # lentosuunnitelmat
		V.part(k, B.boxm(Vector3(0.21, 0.004, 0.27)), Vector3(x, 0.028, 0.22), V._mat("torni_paperi", Color(0.95, 0.95, 0.92), 0.0, 0.9), Vector3(0, 0.25, 0))
	for x: float in [-0.2, 1.75]:  # ohjainsauva kummankin ohjaajan edessä
		V.part(k, B.cyl(0.035, 0.045, 0.03, 14), Vector3(x, 0.04, 0.16), musta)
		V.part(k, B.cyl(0.011, 0.011, 0.13, 10), Vector3(x, 0.11, 0.16), vaalea)
		V.part(k, B.cyl(0.02, 0.017, 0.06, 12), Vector3(x, 0.19, 0.16), valot[2])
	V._merge_parts(k, 0, "torni_pulpetti")
	# Mittaririvi ikkunalaudan edessä.
	var r2 := Node3D.new()
	isa.add_child(r2)
	r2.position = Vector3(0, 1.13, -1.6)
	r2.rotation.x = -0.25
	V.part(r2, B.boxm(Vector3(7.6, 0.2, 0.08)), Vector3.ZERO, runko)
	for m in 22:
		var x := -3.6 + m * 0.343
		if m % 3 == 0:
			V.part(r2, B.boxm(Vector3(0.24, 0.13, 0.012)), Vector3(x, 0, 0.044), _hehku("torni_naytto", Color(0.1, 0.35, 0.3), 0.7))
		else:
			V.part(r2, B.cyl(0.05, 0.05, 0.014, 20), Vector3(x, 0, 0.044), musta, Vector3(PI / 2.0, 0, 0))
			V.part(r2, B.boxm(Vector3(0.006, 0.04, 0.004)), Vector3(x, 0.012, 0.053), vaalea, Vector3(0, 0, rng.randf_range(-1.0, 1.0)))
	V._merge_parts(r2, 0, "torni_mittarit")


## Liennytys: Tytti (Vaalan kunnanjohtajaehdokas) kättelee utajärvistä kiskojen edessä. Palauttaa [Tytti, utajärvinen].
const TYTTI := {"model": "female", "shirt": Color(0.12, 0.25, 0.5), "pants": Color(0.1, 0.12, 0.2), "shoes": Color(0.06, 0.05, 0.05), "shoe": "kavelykenka",
	"hair": "Hair_Long", "hair_color": Color(0.62, 0.45, 0.24), "height": 1.68}
const KATTELY := Vector3(3.4, -TORNI + 0.05, -30.0)
const KATTELY_R := 0.37  # puolet kättelijöiden välistä


static func kattelijat(isa: Node3D) -> Array:
	var o: Array = []
	for i in 2:
		var r := Looks.make(isa, TYTTI if i == 0 else Sotilas.look(OHJAAJAT[3][0]))
		if i == 1:
			Sotilas.dress(r, false)
		r.position = KATTELY + Vector3(KATTELY_R if i == 0 else -KATTELY_R, 0, 0)
		r.rotation.y = PI / 2.0 if i == 0 else -PI / 2.0  # -Z = kasvot: Tytti katsoo -X:ään, utajärvinen +X:ään
		r.play("Idle", 0.0)
		o.append(r)
	return o


## Kättelyn oikeat kädet yhteiseen pisteeseen; t liikuttaa kättelyä ylös ja alas.
static func kattele(o: Array, t: float) -> void:
	var piste := Vector3(0, 1.0 + sin(t * 8.0) * 0.025 * clampf(3.0 - t, 0.0, 1.0), 0)
	for r: Node3D in o:
		var ranne := piste + Vector3(0.018, 0, -KATTELY_R + 0.05)  # hahmon kehyksessä: -Z = kohti toista, +X = oikea
		r.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", ranne, ranne + Vector3(0.25, -0.5, 0.3))
		r.set_ik_orient("arm_r", Pose.palm_basis(r, "_r", Vector3(0, 0, -1), Vector3(-1, 0, 0)), 1.0)


## Laukaisukiskot: jokaisella lennokilla oma viisto ristikkokisko tornin edessä, keula -Z:aan ja ylöspäin. Kiskojen välissä on
## tilaa moottorille, ja kelkan satulat kannattavat runkoa. Palauttaa lennokkien juuret kiskojen järjestyksessä.
static func _kiskot(isa: Node3D) -> Array:
	var teras := V._mat("kisko_teras", Color(0.36, 0.39, 0.4), 0.5, 0.5)
	var kulkupinta := V._mat("kisko_pinta", Color(0.72, 0.73, 0.74), 0.8, 0.3)
	var betoni := V._mat("kisko_betoni", Color(0.62, 0.61, 0.58), 0.0, 0.95)
	var varoitus := V._mat("torni_pukki", Color(0.85, 0.6, 0.1), 0.1, 0.6)
	var koneet: Array = []
	for x: float in KISKOT_X:
		var maa := Node3D.new()
		isa.add_child(maa)
		maa.position = Vector3(x, -TORNI + 0.05, KISKO_Z)
		V.part(maa, B.boxm(Vector3(2.0, 0.2, 11.5)), Vector3(0, 0.1, -4.9), betoni)
		var k := Node3D.new()
		maa.add_child(k)
		k.position.y = KISKO_Y
		k.rotation.x = KISKO_KULMA
		for sx: float in [-0.36, 0.36]:
			V.part(k, B.boxm(Vector3(0.12, 0.1, KISKO_L)), Vector3(sx, 0, -KISKO_L / 2.0), teras)
			V.part(k, B.boxm(Vector3(0.06, 0.03, KISKO_L)), Vector3(sx, 0.065, -KISKO_L / 2.0), kulkupinta)
			V.part(k, B.boxm(Vector3(0.1, 0.1, KISKO_L)), Vector3(sx, -1.05, -KISKO_L / 2.0), teras)
			for i in 9:
				V.part(k, B.boxm(Vector3(0.07, 1.0, 0.07)), Vector3(sx, -0.52, -0.05 - i * (KISKO_L - 0.1) / 8.0), teras)
				if i < 8:
					var vali := (KISKO_L - 0.1) / 8.0
					var pit := Vector2(vali, 1.0).length()
					V.part(k, B.boxm(Vector3(0.05, 0.05, pit)), Vector3(sx, -0.52, -0.05 - (i + 0.5) * vali), teras, Vector3(atan2(1.0, vali), 0, 0))
		for i in 9:  # poikkisiteet alapaarteessa: moottori mahtuu kulkemaan kiskojen välissä
			V.part(k, B.boxm(Vector3(0.72, 0.07, 0.07)), Vector3(0, -1.05, -0.05 - i * (KISKO_L - 0.1) / 8.0), teras)
		V.part(k, B.boxm(Vector3(0.9, 0.3, 0.1)), Vector3(0, -0.85, 0.05), varoitus)
		for m: float in [0.8, 5.0, 9.2]:  # jalat alapaarteesta betoniin
			var p := k.transform * Vector3(0, -1.05, -m)
			for sx: float in [-0.36, 0.36]:
				V.part(maa, B.boxm(Vector3(0.12, maxf(0.05, p.y - 0.2), 0.12)), Vector3(sx, 0.2 + (p.y - 0.2) / 2.0, p.z), teras)
		V._merge_parts(k, 0, "utajarvi_kisko")
		var m := Malli.luo(isa, 1)
		(m.root as Node3D).transform = kiskolla(koneet.size(), 0.0)
		koneet.append(m.root)
	return koneet


## Lennokin i asento, kun se on kulkenut matkan s kiskoa pitkin (lavastuksen kehyksessä). Kiskon jälkeen nousukulma loivenee
## arvoon loppu (rad).
static func kiskolla(i: int, s: float, loppu := 0.1) -> Transform3D:
	var kulma := KISKO_KULMA
	var ylos := Basis(Vector3.RIGHT, KISKO_KULMA)
	var p := Vector3(KISKOT_X[i], -TORNI + 0.05 + KISKO_Y, KISKO_Z) + ylos * Vector3(0, 0.08 + 0.2 * KOKO, -4.6)
	var kisko := KISKO_L - 4.6
	var kuljettu := 0.0
	while kuljettu < s:
		var askel := minf(0.5, s - kuljettu)
		kulma = lerpf(KISKO_KULMA, loppu, smoothstep(0.0, 18.0, kuljettu - kisko))
		p += Vector3(0, sin(kulma), -cos(kulma)) * askel
		kuljettu += askel
	return Transform3D(Basis(Vector3.RIGHT, kulma).scaled(Vector3.ONE * KOKO), p)


static func _hehku(nimi: String, vari: Color, teho: float) -> StandardMaterial3D:
	var m := V._mat(nimi, vari, 0.0, 0.5)
	m.emission_enabled = true
	m.emission = vari
	m.emission_energy_multiplier = teho
	return m


## Kiitotie tornista poispäin, asemataso ja metsänreuna.
static func _kentta(isa: Node3D) -> void:
	var y := -TORNI
	var valko := V._mat("kentta_valko", Color(0.92, 0.92, 0.9), 0.0, 0.8)
	var asfaltti := V._mat("kentta_asfaltti", Color(0.27, 0.27, 0.28), 0.0, 0.9)
	V.part(isa, B.boxm(Vector3(700, 0.2, 700)), Vector3(0, y - 0.1, -355), V._mat("kentta_nurmi", Color(0.36, 0.5, 0.2), 0.0, 1.0))
	V.part(isa, B.boxm(Vector3(18, 0.06, 560)), Vector3(0, y + 0.03, -300), asfaltti)
	V.part(isa, B.boxm(Vector3(60, 0.05, 40)), Vector3(0, y + 0.025, -28), asfaltti)
	for i in 14:
		V.part(isa, B.boxm(Vector3(0.7, 0.02, 14)), Vector3(0, y + 0.08, -90 - i * 34.0), valko)
	for i in 6:
		V.part(isa, B.boxm(Vector3(1.3, 0.02, 12)), Vector3(-6.5 + i * 2.6, y + 0.08, -68), valko)
	# Metsä: kuusia kahdessa rivissä kentän ympärillä.
	var kuusi := V._mat("kentta_kuusi", Color(0.12, 0.25, 0.13), 0.0, 1.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = B.cyl(0.0, 3.4, 15.0, 7)
	mm.instance_count = 260
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in mm.instance_count:
		var p: Vector3
		if i < 120:
			p = Vector3(rng.randf_range(-190, 190), 0, rng.randf_range(-625, -595))
		else:
			p = Vector3((1.0 if i % 2 == 0 else -1.0) * rng.randf_range(62, 88), 0, rng.randf_range(-600, -50))
		var k := rng.randf_range(0.75, 1.25)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * k), Vector3(p.x, y + 7.5 * k, p.z)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = kuusi
	isa.add_child(mi)
