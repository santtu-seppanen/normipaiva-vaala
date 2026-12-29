extends Object
## Suomalaiset liikennemerkit 90-luvun asussa (docs/kyltit.md): oikeat muodot ja kuviot monikulmioista (kyltit.gd Piirros), levyn takana harmaa pelti.
## Merkki on keskeltä paikallaan, kuva +Z. Kehikko: suorakaide- ja pyöreät merkit 0,64 m, kolmio 0,9 m (tien merkkien keskikoko).
## Käyttö: Merkit.merkki(vanhempi, "umpitie"), Merkit.tolpassa(vanhempi, paikka, suunta, ["kiertoliittyma"], korkeus).

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")

const SININEN := Color(0.0, 0.31, 0.66)
const KELTAINEN := Color(1.0, 0.84, 0.05)
const PUNAINEN := Color(0.80, 0.07, 0.10)
const VALKO := Color(0.96, 0.96, 0.95)
const MUSTA := Color(0.05, 0.05, 0.05)
const TAKA := Color(0.55, 0.56, 0.57)


static func _suora(lev: float, kork: float, r := 0.04) -> PackedVector2Array:
	return Kyltit.keha(Vector2(lev, kork), r)


## Levy ja sen etupinnan kerrokset. muoto = levyn kehä vastapäivään.
static func _pohja(n: Node3D, muoto: PackedVector2Array, koko: Vector2) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Kyltit.levyverkko(koko, 0.0, 0.012, muoto)
	var m := StandardMaterial3D.new()
	m.albedo_color = TAKA
	m.metallic = 0.4
	m.roughness = 0.5
	mi.material_override = m
	n.add_child(mi)


static func _ymp(r: float, sivuja := 48) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in sivuja:
		p.append(Vector2.from_angle(TAU * i / sivuja) * r)
	return p


static func _siirra(pts: Array, k: float, c: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in pts:
		out.append(p * k + c)
	return out


## nimi: umpitie, taksi, kiertoliittyma, ohitus, suojatie, korkeus (arvo "4,6 m"), nopeus (arvo "50"), pysakki (kaukoliikenne, sininen),
## paikallispysakki (keltainen), pysakointi, stop, kolmio (väistämisvelvollisuus). opts: arvo, koko (kerroin).
static func merkki(vanhempi: Node3D, nimi: String, opts := {}) -> Node3D:
	var n := Node3D.new()
	n.name = "Merkki"
	vanhempi.add_child(n)
	var d := Kyltit.Piirros.new()
	var koko := Vector2(0.64, 0.64)
	var arvo: String = opts.get("arvo", "")
	var z := 0.006 + Kyltit.RAKO  # kuva irti levystä (levyn pinta 6 mm)
	var zt := z + Kyltit.RAKO  # tekstit kuvan päällä
	match nimi:
		"umpitie", "suojatie", "pysakointi", "pysakki", "paikallispysakki":
			var kelt := nimi == "paikallispysakki"
			_pohja(n, _suora(0.64, 0.64), koko)
			d.alue(_suora(0.636, 0.636), MUSTA if kelt else VALKO)
			d.alue(_suora(0.60, 0.60, 0.026), KELTAINEN if kelt else SININEN)
			match nimi:
				"umpitie":
					d.alue(PackedVector2Array([Vector2(-0.021, 0.18), Vector2(-0.021, -0.245), Vector2(0.021, -0.245), Vector2(0.021, 0.18)]), VALKO)
					d.alue(PackedVector2Array([Vector2(-0.079, 0.249), Vector2(-0.079, 0.176), Vector2(0.079, 0.176), Vector2(0.079, 0.249)]), VALKO)
					d.alue(PackedVector2Array([Vector2(-0.069, 0.239), Vector2(-0.069, 0.186), Vector2(0.069, 0.186), Vector2(0.069, 0.239)]), PUNAINEN)
				"pysakointi":
					Kyltit.teksti(n, "P", Vector3(0, 0, zt), 96, VALKO, Kyltit.fontti("virallinen"))
				"suojatie":
					_suojatie(d)
				_:
					_bussi(d, MUSTA if kelt else VALKO, KELTAINEN if kelt else SININEN)
		"taksi":
			koko = Vector2(0.72, 0.39)
			_pohja(n, _suora(0.72, 0.39), koko)
			d.alue(_suora(0.716, 0.386), MUSTA)
			d.alue(_suora(0.668, 0.338, 0.022), KELTAINEN)
			Kyltit.teksti(n, "TAKSI", Vector3(0, 0, zt), 46, MUSTA, Kyltit.fontti("kapea"), 0.58)
		"kiertoliittyma", "ohitus":
			_pohja(n, _ymp(0.32), koko)
			d.alue(_ymp(0.318), VALKO)
			d.alue(_ymp(0.302), SININEN)
			if nimi == "kiertoliittyma":
				for k in 3:
					d.alue(_kaarinuoli(0.215, 0.145, deg_to_rad(-10.0 + 120.0 * k), deg_to_rad(66.0)), VALKO)
			else:
				for s: float in [-1.0, 1.0]:
					d.nuoli(Vector2(s * 0.045, 0.09), Vector2(s * 0.235, -0.1), 0.075, VALKO, 2.4)
		"korkeus", "nopeus":
			_pohja(n, _ymp(0.32), koko)
			d.alue(_ymp(0.318), KELTAINEN)
			d.alue(_ymp(0.308), PUNAINEN)
			d.alue(_ymp(0.240), KELTAINEN)
			if nimi == "korkeus":
				for s: float in [-1.0, 1.0]:
					d.alue(PackedVector2Array([Vector2(-0.055, s * 0.2), Vector2(0.055, s * 0.2), Vector2(0, s * 0.13)]) if s > 0.0
						else PackedVector2Array([Vector2(0.055, s * 0.2), Vector2(-0.055, s * 0.2), Vector2(0, s * 0.13)]), MUSTA)
			Kyltit.teksti(n, arvo, Vector3(0, 0, zt), 38 if nimi == "korkeus" else 64, MUSTA, Kyltit.fontti("kapea"), 0.40)
		"stop":
			var kah := PackedVector2Array()
			for i in 8:
				kah.append(Vector2.from_angle(TAU * (i + 0.5) / 8.0))
			_pohja(n, _siirra(Array(kah), 0.346, Vector2.ZERO), koko)
			d.alue(_siirra(Array(kah), 0.344, Vector2.ZERO), VALKO)
			d.alue(_siirra(Array(kah), 0.322, Vector2.ZERO), PUNAINEN)
			Kyltit.teksti(n, "STOP", Vector3(0, 0, zt), 50, VALKO, Kyltit.fontti("kapea"), 0.50)
		"kolmio":
			koko = Vector2(0.9, 0.78)
			var kol := PackedVector2Array([Vector2(-0.45, 0.26), Vector2(0, -0.52), Vector2(0.45, 0.26)])
			_pohja(n, Kyltit.pyorea(kol, 0.04), koko)
			d.alue(Kyltit.pyorea(_siirra(Array(kol), 0.99, Vector2.ZERO), 0.04), KELTAINEN)
			d.alue(Kyltit.pyorea(_siirra(Array(kol), 0.965, Vector2.ZERO), 0.038), PUNAINEN)
			d.alue(Kyltit.pyorea(_siirra(Array(kol), 0.66, Vector2.ZERO), 0.02), KELTAINEN)
	d.valmis(n, z)
	var kk: float = opts.get("koko", 1.0)
	n.scale = Vector3.ONE * kk
	n.set_meta("width", koko.x * kk)
	n.set_meta("height", koko.y * kk)
	n.set_meta("kyltti", "merkki " + nimi + (" " + arvo if arvo != "" else ""))
	return n


## Kiertoliittymän nuoli: rengaskaaren pala ja kärki vastapäivään. a0 = alkukulma, kaari = pituus radiaaneina.
static func _kaarinuoli(ru: float, rs: float, a0: float, kaari: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	var a1 := a0 + kaari
	for i in 9:
		p.append(Vector2.from_angle(lerpf(a0, a1, i / 8.0)) * ru)
	var rm := (ru + rs) / 2.0
	p.append(Vector2.from_angle(a1) * (rm + 0.082))
	p.append(Vector2.from_angle(a1 + 0.52) * (rm + 0.012))
	p.append(Vector2.from_angle(a1) * (rm - 0.082))
	for i in 9:
		p.append(Vector2.from_angle(lerpf(a1, a0, i / 8.0)) * rs)
	return p


## Suojatie: valkoinen kolmio, raidat ja kävelijä (merkki 511).
static func _suojatie(d: Kyltit.Piirros) -> void:
	d.alue(PackedVector2Array([Vector2(-0.296, -0.215), Vector2(0.296, -0.215), Vector2(0, 0.296)]), VALKO)
	for x: float in [-0.19, -0.095, 0.0, 0.095, 0.19]:
		var v := x * 0.22
		d.alue(PackedVector2Array([Vector2(x - 0.022 + v * 0.6, -0.2), Vector2(x + 0.022 + v * 0.6, -0.2), Vector2(x + 0.018 - v * 0.2, -0.125), Vector2(x - 0.018 - v * 0.2, -0.125)]), MUSTA)
	d.ympyra(Vector2(0.0, 0.175), 0.027, MUSTA, 20)
	d.alue(PackedVector2Array([Vector2(-0.04, 0.13), Vector2(-0.035, 0.0), Vector2(0.036, 0.0), Vector2(0.046, 0.13), Vector2(0.02, 0.146), Vector2(-0.02, 0.146)]), MUSTA)
	d.viiva(Vector2(-0.032, 0.125), Vector2(-0.07, 0.055), 0.024, MUSTA)
	d.viiva(Vector2(-0.066, 0.062), Vector2(-0.082, 0.026), 0.02, MUSTA)
	d.viiva(Vector2(0.036, 0.125), Vector2(0.066, 0.07), 0.024, MUSTA)
	d.viiva(Vector2(0.064, 0.078), Vector2(0.076, 0.012), 0.02, MUSTA)
	d.viiva(Vector2(-0.012, 0.012), Vector2(-0.062, -0.09), 0.04, MUSTA)
	d.viiva(Vector2(-0.056, -0.075), Vector2(-0.108, -0.158), 0.032, MUSTA)
	d.viiva(Vector2(-0.104, -0.152), Vector2(-0.134, -0.142), 0.02, MUSTA)
	d.viiva(Vector2(0.012, 0.012), Vector2(0.055, -0.08), 0.04, MUSTA)
	d.viiva(Vector2(0.05, -0.07), Vector2(0.1, -0.158), 0.032, MUSTA)
	d.viiva(Vector2(0.094, -0.158), Vector2(0.132, -0.154), 0.02, MUSTA)


## Linja-auto edestä (pysäkkimerkin kuvio): kori, tuulilasi, ajovalot, puskuri ja pyörät.
static func _bussi(d: Kyltit.Piirros, v: Color, pohja: Color) -> void:
	var kori := func(l: float, a: float, y: float, r: float) -> PackedVector2Array:
		var p := Kyltit.keha(Vector2(l, y - a), r)
		for i in p.size():
			p[i].y += (y + a) / 2.0
		return p
	for s: float in [-1.0, 1.0]:
		d.alue(kori.call(0.075, -0.225, -0.13, 0.012).duplicate() if s < 0.0 else kori.call(0.075, -0.225, -0.13, 0.012), pohja)
	d.alue(kori.call(0.36, -0.175, 0.215, 0.045), v)
	for s: float in [-1.0, 1.0]:
		var pyora := PackedVector2Array([Vector2(s * 0.13 - 0.035, -0.225), Vector2(s * 0.13 + 0.035, -0.225), Vector2(s * 0.13 + 0.035, -0.165), Vector2(s * 0.13 - 0.035, -0.165)])
		d.alue(pyora, v)
		d.viiva(Vector2(s * 0.185, 0.12), Vector2(s * 0.215, 0.12), 0.018, v)
		d.viiva(Vector2(s * 0.213, 0.135), Vector2(s * 0.213, 0.05), 0.026, v)
	d.alue(kori.call(0.29, 0.155, 0.19, 0.012), pohja)
	d.alue(kori.call(0.31, -0.035, 0.135, 0.022), pohja)
	d.viiva(Vector2(0, -0.035), Vector2(0, 0.135), 0.012, v)
	for s: float in [-1.0, 1.0]:
		d.ympyra(Vector2(s * 0.125, -0.095), 0.027, pohja, 24)
	d.viiva(Vector2(-0.07, -0.095), Vector2(0.07, -0.095), 0.016, pohja)


## Merkit tolpassa päällekkäin ylhäältä alas. suunta = kuvan suunta (vaakavektori), nimet = merkin nimi tai [nimi, opts].
static func tolpassa(vanhempi: Node3D, paikka: Vector3, suunta: Vector3, nimet: Array, korkeus := 2.6) -> Node3D:
	var tolppa := B.sign_pole(vanhempi, paikka, korkeus)
	tolppa.rotation.y = atan2(suunta.x, suunta.z)
	var y := korkeus - 0.03
	for q: Variant in nimet:
		var m := merkki(tolppa, q) if q is String else merkki(tolppa, q[0], q[1])
		var h: float = m.get_meta("height")
		m.position = Vector3(0, y - h / 2.0, 0.042)
		for dy: float in [-0.25, 0.25]:  # putkikiinnikkeet
			B.mesh(tolppa, B.boxm(Vector3(0.09, 0.03, 0.075)), Vector3(0, y - h / 2.0 + dy * h, 0.0), Color(0.55, 0.56, 0.58))
		y -= h + 0.04
	return tolppa


## Pysäkin aikataulukotelo tolpassa: ajat = [[suunta, [minuutit keskiyöstä]]]. paikka = kotelon keskikohta tolpan akselilla.
static func aikataulu(vanhempi: Node3D, paikka: Vector3, suunta: Vector3, ajat: Array) -> Node3D:
	var rivit := PackedStringArray(["LINJA-AUTOT"])
	for q: Array in ajat:
		rivit.append(str(q[0]))
		var kello: Array = (q[1] as Array).map(func(t: float) -> String: return "%d.%02d" % [int(t) / 60 % 24, int(t) % 60])
		for k in range(0, kello.size(), 3):
			rivit.append("  ".join(PackedStringArray(kello.slice(k, k + 3))))
	var l := Kyltit.levy(vanhempi, "\n".join(rivit), VALKO, MUSTA, {"font": 9, "fontti": "virallinen", "lev": 0.42, "paksuus": 0.02, "ruuvit": 0.0,
		"otsikko": true, "yksi": true})
	l.name = "Aikataulu"
	l.rotation.y = atan2(suunta.x, suunta.z)
	l.position = paikka + suunta.normalized() * 0.05
	return l


## Linja-autopysäkki: merkki tolpassa ja sen alla valkoinen lisäkilpi (pysäkin nimi tai suunnat). paikallinen = keltainen paikallisliikenteen merkki.
static func pysakki(vanhempi: Node3D, paikka: Vector3, suunta: Vector3, kilpi := "", paikallinen := false) -> Node3D:
	var t := tolpassa(vanhempi, paikka, suunta, ["paikallispysakki" if paikallinen else "pysakki"], 2.75)
	if kilpi != "":
		var l := Kyltit.levy(t, kilpi, VALKO, MUSTA, {"font": 22, "fontti": "virallinen", "lev": 0.64, "paksuus": 0.012, "ruuvit": 0.0, "yksi": true})  # tolppa on takana
		l.position = Vector3(0, 2.75 - 0.03 - 0.64 - 0.04 - float(l.get_meta("height")) / 2.0, 0.042)
	return t


## Merkki tolppineen yhtenä verkkona monistettavaksi (MultiMesh), kuva +Z ja juuri maassa. Vain merkit, joissa ei ole tekstiä.
static func tolppaverkko(nimi: String, korkeus := 2.6) -> ArrayMesh:
	var n := Node3D.new()
	tolpassa(n, Vector3.ZERO, Vector3(0, 0, 1), [nimi], korkeus)
	var am := ArrayMesh.new()
	var pino := [[n, Transform3D.IDENTITY]]
	while not pino.is_empty():
		var o: Array = pino.pop_back()
		var mi := o[0] as MeshInstance3D
		if mi != null:
			var m: Mesh = B.Verkot.kuori(mi.mesh)
			for i in mi.mesh.get_surface_count():
				var st := SurfaceTool.new()
				st.append_from(m, i, o[1])
				st.commit(am)
				am.surface_set_material(am.get_surface_count() - 1, mi.material_override if mi.material_override != null else mi.mesh.surface_get_material(i))
		for c in (o[0] as Node).get_children():
			if c is Node3D:
				pino.append([c, (o[1] as Transform3D) * (c as Node3D).transform])
	n.free()
	return am
