extends RefCounted
## Ruokakaupan kalusteet: hyllysaareke, kylmähylly, pakasteallas, hevihylly, kassatiski, telineet, ostoskärryt ja -korit. Tuotteet ovat
## tavarat.gd:n pakkauksia, pinnat ja apurit sisustus.gd:stä. Kaikissa etu = +Z ja juuri lattialla. Kuvaus: docs/sisatilat.md.

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Tavarat := preload("res://scripts/tavarat.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Ketjumerkit := preload("res://scripts/ketjumerkit.gd")
const Lottoesineet := preload("res://scripts/lotto_esineet.gd")
const Lottopaperi := preload("res://scripts/lotto_paperi.gd")

const HYLLY := Color(0.9, 0.9, 0.87)


static func _rng(siemen: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = siemen
	return r


## Hintalista: lappuja epätasaisin välein, joka seitsemäs iso keltainen tarjouslappu. a = listan vasen pää, x oikealle.
static func hintalaput(e: S.Era, kanta: Transform3D, lev: float, rng: RandomNumberGenerator) -> void:
	var x := rng.randf_range(0.05, 0.15)
	while x < lev - 0.06:
		var tarjous := rng.randf() < 0.14
		var koko := Vector3(0.1, 0.07, 0.002) if tarjous else Vector3(0.05, 0.028, 0.002)
		var t := kanta * Transform3D(Basis.IDENTITY, Vector3(x, -0.012 if tarjous else 0.0, 0.004 if tarjous else 0.002))
		e.b.add(B.boxm(koko), t, Color(1.0, 0.87, 0.15) if tarjous else Color(0.97, 0.97, 0.94))
		e.b.add(B.boxm(Vector3(koko.x * 0.6, koko.y * 0.3, 0.001)), t * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0016)), Color(0.75, 0.1, 0.08) if tarjous else Color(0.2, 0.2, 0.22))
		x += rng.randf_range(0.16, 0.34)


## Hyllysaareke (gondoli): pituus X:n suuntaan, hyllyt molemmin puolin, sokkeli, selkälevy, pylväät ja hintalistat; -X-päässä tarjouspääty.
## osastot_etu ja osastot_taka = Tavarat.OSASTOT-avaimia vasemmalta oikealle asiakkaan suunnasta. Mitat mahtuvat laatikkoon pit x h x lev.
static func gondoli(pit: float, h: float, lev: float, osastot_etu: Array, osastot_taka: Array, paaty: String, siemen: int,
		lista := Kyltit.KK_PUNA, tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Gondoli"
	var rng := _rng(siemen)
	var c := K.emali(HYLLY)
	var tumma := K.emali(Color(0.28, 0.28, 0.3))
	var py := 0.5  # tarjouspäädyn syvyys
	var x0 := -pit / 2.0 + py
	var x1 := pit / 2.0
	var l := x1 - x0
	var kx := (x0 + x1) / 2.0
	var tasot := [0.16, 0.54, 0.86, 1.16, 1.45]
	var hy := h - 0.16  # selkälevyn yläreuna: ylin taso avoin
	S.laatikko(n, Vector3(pit - 0.06, 0.13, lev - 0.1), Vector3(0, 0.065, 0), tumma)
	S.laatikko(n, Vector3(l, hy - 0.13, 0.03), Vector3(kx, (hy + 0.13) / 2.0, 0), c)
	S.laatikko(n, Vector3(l, 0.03, 0.06), Vector3(kx, hy, 0), c)
	S.laatikko(n, Vector3(0.025, hy - 0.05, lev - 0.04), Vector3(x1 - 0.0125, (hy + 0.05) / 2.0, 0), c)
	S.laatikko(n, Vector3(0.025, hy - 0.05, lev - 0.04), Vector3(x0 + 0.0125, (hy + 0.05) / 2.0, 0), c)
	var valeja := maxi(1, roundi(l / 1.0))
	for i in range(1, valeja):
		S.laatikko(n, Vector3(0.035, hy - 0.13, 0.055), Vector3(x0 + l * i / valeja, (hy + 0.13) / 2.0, 0), tumma)
	var t := Tavarat.new()
	var e := S.Era.new()
	for sivu: float in [1.0, -1.0]:
		var osastot: Array = osastot_etu if sivu > 0.0 else osastot_taka
		for i in tasot.size():
			var syv := lev / 2.0 - 0.02 if i == 0 else lev / 2.0 - 0.1
			var y: float = tasot[i]
			S.laatikko(n, Vector3(l - 0.05, 0.02, syv - 0.015), Vector3(kx, y - 0.01, sivu * (syv / 2.0 + 0.0075)), c)
			S.laatikko(n, Vector3(l - 0.05, 0.036, 0.008), Vector3(kx, y - 0.012, sivu * (syv + 0.004)), K.emali(lista))
			var kanta := Transform3D(Basis(Vector3.UP, 0.0 if sivu > 0.0 else PI), Vector3(x0 + 0.03 if sivu > 0.0 else x1 - 0.03, y, sivu * syv))
			hintalaput(e, kanta * Transform3D(Basis.IDENTITY, Vector3(0, -0.012, 0.008)), l - 0.06, rng)
			var vapaa: float = (tasot[i + 1] - y - 0.05) if i < tasot.size() - 1 else 0.33
			var osa := (l - 0.06) / osastot.size()
			for k in osastot.size():
				t.rivi(kanta * Transform3D(Basis.IDENTITY, Vector3(osa * k, 0, 0)), osa - 0.01, vapaa, syv - 0.05, osastot[k], rng,
					{"syvia": 3 if i == tasot.size() - 1 else 2, "avoin": i == tasot.size() - 1})
	# Tarjouspääty: samaa tuotetta kolmella tasolla ja iso hintakyltti.
	var pk := Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(-pit / 2.0 + 0.02, 0, 0))
	S.laatikko(n, Vector3(0.02, hy + 0.1, lev - 0.06), Vector3(x0 - 0.01, (hy + 0.1) / 2.0, 0), K.emali(lista))
	for y: float in [0.16, 0.62, 1.02]:
		S.laatikko(n, Vector3(py - 0.04, 0.02, lev - 0.08), Vector3(-pit / 2.0 + py / 2.0, y - 0.01, 0), c)
		S.laatikko(n, Vector3(0.008, 0.036, lev - 0.08), Vector3(-pit / 2.0 + 0.016, y - 0.012, 0), K.emali(lista))
		var kanta := pk * Transform3D(Basis.IDENTITY, Vector3(-lev / 2.0 + 0.05, y, 0))
		hintalaput(e, kanta * Transform3D(Basis.IDENTITY, Vector3(0, -0.012, 0.006)), lev - 0.1, rng)
		t.rivi(kanta, lev - 0.1, 0.36, py - 0.08, paaty, rng, {"syvia": 5, "min": 3, "max": 6, "vajaa": 0.05, "pino": 3, "avoin": y > 1.0})
	e.valmis(n, "Hintalaput")
	t.valmis(n)
	if tormays:
		S.este(n, Vector3(pit, h, lev), Vector3(0, h / 2.0, 0))
	return n


## Keltainen tarjouskortti: tuote, hinta ja yksikkö. Taustalevy ja reunus; keskipiste origossa, etu +Z.
static func tarjouskortti(tuote: String, hinta: String, yks := "kpl", koko := Vector2(0.42, 0.3)) -> Node3D:
	var n := Node3D.new()
	n.name = "Tarjous"
	S.laatikko(n, Vector3(koko.x + 0.02, koko.y + 0.02, 0.006), Vector3(0, 0, -0.003), B.mat(Color(0.8, 0.1, 0.08)))
	S.laatikko(n, Vector3(koko.x, koko.y, 0.006), Vector3(0, 0, 0.001), B.mat(Color(1.0, 0.87, 0.15)))
	S.laatikko(n, Vector3(koko.x, koko.y * 0.24, 0.004), Vector3(0, koko.y * 0.38, 0.004), B.mat(Color(0.8, 0.1, 0.08)))
	S.sovita(S.teksti(n, tuote, Vector3(0, koko.y * 0.375, 0.008), int(koko.y * 20), Color(1, 0.97, 0.9)), koko.x * 0.9)
	S.sovita(S.teksti(n, hinta, Vector3(0, -koko.y * 0.04, 0.008), int(koko.y * 52), Color(0.1, 0.08, 0.08), "lihava"), koko.x * 0.86)
	S.teksti(n, yks, Vector3(koko.x * 0.3, -koko.y * 0.38, 0.008), int(koko.y * 15), Color(0.1, 0.08, 0.08))
	return n


## Avoin kylmähylly seinää vasten (maito, juusto): takapinta z = 0, sokkelissa ritilä, viisi tasoa, lipassa valo ja yökaihtimen rulla.
static func kylmahylly(lev: float, h: float, syv: float, osastot: Array, siemen: int, tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Kylmahylly"
	var rng := _rng(siemen)
	var val := K.emali(Color(0.92, 0.93, 0.94))
	var sisus := K.emali(Color(0.82, 0.88, 0.92))
	S.laatikko(n, Vector3(lev, h, 0.06), Vector3(0, h / 2.0, 0.03), sisus)
	S.laatikko(n, Vector3(lev, 0.34, syv), Vector3(0, 0.17, syv / 2.0), val)
	S.laatikko(n, Vector3(lev, 0.05, 0.03), Vector3(0, 0.33, syv + 0.01), K.emali(Color(0.2, 0.32, 0.55)))
	S.laatikko(n, Vector3(lev, 0.16, syv * 0.75), Vector3(0, h - 0.08, syv * 0.375), val)
	S.laatikko(n, Vector3(lev - 0.1, 0.02, 0.05), Vector3(0, h - 0.17, syv * 0.66), K.hehku(Color(0.95, 0.98, 1.0), 1.6))
	S.osa(n, B.cyl(0.035, 0.035, lev - 0.06, 12), Vector3(0, h - 0.19, syv * 0.75), K.emali(Color(0.75, 0.77, 0.8)), Vector3(0, 0, 90))
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.04, h - 0.34, syv * 0.78), Vector3(sx * (lev / 2.0 - 0.02), (h + 0.34) / 2.0, syv * 0.39), val)
		S.laatikko(n, Vector3(0.04, 0.24, syv * 0.22), Vector3(sx * (lev / 2.0 - 0.02), 0.46, syv * 0.89), val)
	var e := S.Era.new()
	for i in int(lev / 0.05):
		e.laatikko(Vector3(0.018, 0.09, 0.004), Vector3(-lev / 2.0 + 0.04 + i * 0.05, 0.12, syv + 0.001), Color(0.35, 0.37, 0.4))
	var t := Tavarat.new()
	var tasot := [0.38, 0.72, 1.04, 1.34, 1.62]
	for i in tasot.size():
		var y: float = tasot[i]
		if y > h - 0.4:
			break
		var s: float = syv - 0.06 - 0.09 * mini(i, 3) - (0.0 if i == 0 else 0.06)
		S.laatikko(n, Vector3(lev - 0.08, 0.016, s - 0.06), Vector3(0, y - 0.008, (s + 0.06) / 2.0), K.rosteri())
		S.laatikko(n, Vector3(lev - 0.08, 0.036, 0.008), Vector3(0, y - 0.01, s + 0.004), K.emali(Color(0.2, 0.32, 0.55)))
		var kanta := Transform3D(Basis.IDENTITY, Vector3(-lev / 2.0 + 0.05, y, s))
		hintalaput(e, kanta * Transform3D(Basis.IDENTITY, Vector3(0, -0.01, 0.008)), lev - 0.1, rng)
		var vapaa: float = (tasot[i + 1] if i < tasot.size() - 1 else h - 0.2) - y - 0.04
		var osa := (lev - 0.1) / osastot.size()
		for k in osastot.size():
			t.rivi(kanta * Transform3D(Basis.IDENTITY, Vector3(osa * k, 0, 0)), osa - 0.01, minf(vapaa, 0.28), s - 0.12, osastot[k], rng,
				{"syvia": 3 if i == 0 else 2, "min": 3, "max": 7})
	e.valmis(n, "Hintalaput")
	t.valmis(n)
	if tormays:
		S.este(n, Vector3(lev, h, syv), Vector3(0, h / 2.0, syv / 2.0))
	return n


## Pakasteallas saarekkeena: pituus X, valkoinen kaukalo, harmaa törmäyslista, huurteinen reuna, pakkaukset ja liukuvat lasikannet.
static func pakasteallas(pit: float, lev: float, siemen: int, osasto := "pakaste", kannet := true, tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Pakasteallas"
	var h := 0.88
	var pohja := 0.52
	var val := K.emali(Color(0.94, 0.95, 0.96))
	S.laatikko(n, Vector3(pit - 0.12, 0.1, lev - 0.12), Vector3(0, 0.05, 0), K.emali(Color(0.2, 0.2, 0.22)))
	S.laatikko(n, Vector3(pit, pohja - 0.1, lev), Vector3(0, (pohja + 0.1) / 2.0, 0), val)
	for sz: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(pit, h - pohja, 0.07), Vector3(0, (h + pohja) / 2.0, sz * (lev / 2.0 - 0.035)), val)
		S.laatikko(n, Vector3(pit + 0.03, 0.07, 0.03), Vector3(0, 0.42, sz * (lev / 2.0 + 0.012)), K.emali(Color(0.35, 0.37, 0.4)))
		S.laatikko(n, Vector3(pit, 0.03, 0.09), Vector3(0, h, sz * (lev / 2.0 - 0.04)), K.emali(Color(0.2, 0.32, 0.55)))
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.07, h - pohja, lev - 0.14), Vector3(sx * (pit / 2.0 - 0.035), (h + pohja) / 2.0, 0), val)
		S.laatikko(n, Vector3(0.03, 0.07, lev + 0.03), Vector3(sx * (pit / 2.0 + 0.012), 0.42, 0), K.emali(Color(0.35, 0.37, 0.4)))
		S.laatikko(n, Vector3(0.09, 0.03, lev), Vector3(sx * (pit / 2.0 - 0.04), h, 0), K.emali(Color(0.2, 0.32, 0.55)))
	var valeja := maxi(1, roundi(pit / 0.9))
	var vali := (pit - 0.14) / valeja
	var rng := _rng(siemen)
	var t := Tavarat.new()
	for i in valeja:
		var x := -pit / 2.0 + 0.07 + vali * (i + 0.5)
		if i > 0:  # huurteinen väliverkko
			S.laatikko(n, Vector3(0.012, h - pohja - 0.06, lev - 0.14), Vector3(x - vali / 2.0, (h + pohja) / 2.0 - 0.03, 0), K.emali(Color(0.86, 0.92, 0.96)))
		t.kasa(Transform3D(Basis.IDENTITY, Vector3(x, pohja + rng.randf_range(0.02, 0.08), 0)), Vector2(vali - 0.06, lev - 0.2), 3, osasto, rng)
		if kannet:
			var ka := S.laatikko(n, Vector3(vali - 0.02, 0.008, lev * 0.56), Vector3(x, h + 0.02 + 0.012 * (i % 2), lev * (0.2 if (i + siemen) % 3 else -0.18)), K.lasi(Color(0.8, 0.9, 0.95), 0.16))
			ka.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for sz: float in [-1.0, 1.0]:
				S.laatikko(n, Vector3(vali - 0.02, 0.016, 0.025), ka.position + Vector3(0, 0, sz * lev * 0.28), K.rosteri())
			S.laatikko(n, Vector3(0.16, 0.02, 0.02), ka.position + Vector3(0, 0.014, lev * 0.27), K.emali(Color(0.2, 0.2, 0.22)))
	t.valmis(n)
	if tormays:
		S.este(n, Vector3(pit, h, lev), Vector3(0, h / 2.0, 0))
	return n


## Hedelmät ja vihannekset [väri, väri 2, leveys, korkeus, pituus, nimi, hinta].
const HEVI := [
	[Color(0.75, 0.12, 0.1), Color(0.85, 0.5, 0.2), 0.075, 0.07, 0.075, "Omena", "9,90"], [Color(0.95, 0.55, 0.08), Color(0.92, 0.48, 0.06), 0.08, 0.078, 0.08, "Appelsiini", "7,90"],
	[Color(0.92, 0.8, 0.2), Color(0.88, 0.76, 0.18), 0.04, 0.042, 0.19, "Banaani", "8,50"], [Color(0.82, 0.13, 0.08), Color(0.88, 0.22, 0.1), 0.065, 0.058, 0.065, "Tomaatti", "12,90"],
	[Color(0.13, 0.36, 0.12), Color(0.18, 0.42, 0.15), 0.042, 0.042, 0.28, "Kurkku", "9,90"], [Color(0.62, 0.48, 0.28), Color(0.55, 0.4, 0.22), 0.065, 0.055, 0.085, "Peruna", "2,90"],
	[Color(0.93, 0.45, 0.1), Color(0.88, 0.4, 0.1), 0.034, 0.034, 0.17, "Porkkana", "4,50"], [Color(0.68, 0.82, 0.5), Color(0.6, 0.76, 0.42), 0.17, 0.15, 0.17, "Kaali", "3,90"],
	[Color(0.75, 0.5, 0.2), Color(0.8, 0.58, 0.28), 0.06, 0.055, 0.06, "Sipuli", "3,50"], [Color(0.55, 0.72, 0.2), Color(0.65, 0.78, 0.25), 0.075, 0.07, 0.075, "Omena", "8,90"],
	[Color(0.78, 0.62, 0.35), Color(0.62, 0.42, 0.42), 0.12, 0.1, 0.12, "Lanttu", "2,50"], [Color(0.95, 0.85, 0.2), Color(0.92, 0.8, 0.15), 0.055, 0.053, 0.075, "Sitruuna", "11,90"],
]


## Hevihylly seinää vasten: kaksi viistoa riviä vihreitä laatikoita, puinen etulevy ja hintakortit tikuissa. Takapinta z = 0.
static func hevihylly(sarakkeita: int, siemen := 1, tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Hevihylly"
	var lk := Vector2(0.56, 0.42)  # laatikko
	var lev := sarakkeita * (lk.x + 0.02) + 0.06
	var syv := 1.0
	var pv := Color(0.55, 0.38, 0.22)
	S.puu(n, Vector3(lev, 0.5, 0.03), Vector3(0, 0.27, syv - 0.03), pv)
	S.laatikko(n, Vector3(lev - 0.04, 0.06, syv - 0.1), Vector3(0, 0.03, syv / 2.0), K.emali(Color(0.22, 0.2, 0.18)))
	for sx: float in [-1.0, 1.0]:
		S.puu(n, Vector3(0.03, 0.52, syv - 0.02), Vector3(sx * (lev / 2.0 - 0.015), 0.27, syv / 2.0), pv.darkened(0.1))
		S.puu(n, Vector3(0.03, 0.5, 0.52), Vector3(sx * (lev / 2.0 - 0.015), 0.76, 0.26), pv.darkened(0.1))
	S.puu(n, Vector3(lev, 0.28, 0.025), Vector3(0, 0.76, 0.52), pv)
	S.laatikko(n, Vector3(lev, 0.5, 0.02), Vector3(0, 1.35, 0.01), K.peili())
	S.puu(n, Vector3(lev, 0.04, 0.04), Vector3(0, 1.62, 0.02), pv)
	var rng := _rng(siemen)
	var t := Tavarat.new()
	var e := S.Era.new()
	var vih := Color(0.1, 0.36, 0.2)
	var kalt := Basis(Vector3.RIGHT, 0.3)
	for r in 2:
		for i in sarakkeita:
			var laji: Array = HEVI[(i + r * sarakkeita + siemen) % HEVI.size()]
			var kanta := Transform3D(kalt, Vector3(-lev / 2.0 + 0.03 + (i + 0.5) * (lk.x + 0.02), 0.56 if r == 0 else 0.94, 0.755 if r == 0 else 0.29))
			e.b.add(B.boxm(Vector3(lk.x, 0.012, lk.y)), kanta, vih)
			for s: float in [-1.0, 1.0]:
				e.b.add(B.boxm(Vector3(0.012, 0.11, lk.y)), kanta * Transform3D(Basis.IDENTITY, Vector3(s * (lk.x / 2.0 - 0.006), 0.055, 0)), vih.lightened(0.06))
				e.b.add(B.boxm(Vector3(lk.x, 0.11, 0.012)), kanta * Transform3D(Basis.IDENTITY, Vector3(0, 0.055, s * (lk.y / 2.0 - 0.006))), vih)
			t.hedelmat(kanta * Transform3D(Basis.IDENTITY, Vector3(0, 0.008, 0)), Vector2(lk.x - 0.03, lk.y - 0.03), 2 if laji[3] > 0.07 else 3, laji, rng)
			var kortti := Node3D.new()
			kortti.transform = kanta * Transform3D(Basis(Vector3.RIGHT, -0.45), Vector3(0, 0.21, -lk.y / 2.0 + 0.03))
			n.add_child(kortti)
			S.laatikko(kortti, Vector3(0.006, 0.14, 0.006), Vector3(0, -0.09, -0.004), K.emali(Color(0.8, 0.8, 0.8)))
			S.laatikko(kortti, Vector3(0.2, 0.11, 0.004), Vector3.ZERO, B.mat(Color(0.98, 0.97, 0.9)))
			S.laatikko(kortti, Vector3(0.2, 0.034, 0.002), Vector3(0, 0.038, 0.003), B.mat(Color(0.1, 0.42, 0.2)))
			S.teksti(kortti, laji[5], Vector3(0, 0.038, 0.005), 4, Color.WHITE)
			S.sovita(S.teksti(kortti, laji[6], Vector3(0, -0.016, 0.004), 9, Color(0.75, 0.08, 0.06), "lihava"), 0.18)  # lappu 20 cm
	e.valmis(n, "Laatikot")
	t.valmis(n)
	if tormays:
		S.este(n, Vector3(lev, 1.0, syv), Vector3(0, 0.5, syv / 2.0))
	return n


## Hedelmävaaka tarratulostimella jalassa: lautanen, näyttö ja kuvanäppäimet.
static func hevivaaka() -> Node3D:
	var n := Node3D.new()
	n.name = "Hevivaaka"
	var val := K.emali(Color(0.88, 0.88, 0.85))
	S.laatikko(n, Vector3(0.44, 0.04, 0.4), Vector3(0, 0.02, 0), K.emali(Color(0.25, 0.25, 0.27)))
	S.laatikko(n, Vector3(0.16, 0.8, 0.14), Vector3(0, 0.42, -0.04), val)
	S.laatikko(n, Vector3(0.4, 0.1, 0.4), Vector3(0, 0.86, 0), val)
	S.laatikko(n, Vector3(0.38, 0.012, 0.34), Vector3(0, 0.925, 0.02), K.rosteri())
	S.osa(n, B.cyl(0.018, 0.018, 0.4, 12), Vector3(0, 1.1, -0.17), val)
	S.laatikko(n, Vector3(0.4, 0.26, 0.07), Vector3(0, 1.38, -0.17), val, Vector3(-12, 0, 0))
	var e := S.Era.new()
	for i in 6:
		for j in 3:
			var laji: Array = HEVI[(i + j * 6) % HEVI.size()]
			e.laatikko(Vector3(0.046, 0.04, 0.004), Vector3(-0.14 + i * 0.056, 1.42 - j * 0.05, -0.143 + j * 0.0106), (laji[0] as Color).lightened(0.15), Vector3(-12, 0, 0))
	e.valmis(n, "Nappaimet")
	S.laatikko(n, Vector3(0.22, 0.035, 0.004), Vector3(-0.05, 1.475, -0.154), B.mat(Color(0.03, 0.06, 0.05)), Vector3(-12, 0, 0))
	S.laatikko(n, Vector3(0.07, 0.035, 0.004), Vector3(0.14, 1.475, -0.154), B.mat(Color(0.96, 0.96, 0.94)), Vector3(-12, 0, 0))
	S.este(n, Vector3(0.44, 1.5, 0.4), Vector3(0, 0.75, 0))
	return n


## Kassatiski: pituus X (hihna -X-päässä, pakkauspää +X), asiakas +Z:n puolella, kassa -Z:n puolella. Mitat lev 2,6, syv 1,0, h 1,0.
static func kassatiski(vari := Kyltit.KK_PUNA, tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Kassatiski"
	var lev := 2.6
	var syv := 1.0
	var run := K.emali(Color(0.87, 0.87, 0.84))
	var ter := K.rosteri()
	S.laatikko(n, Vector3(lev - 0.1, 0.1, syv - 0.22), Vector3(0, 0.05, -0.04), K.emali(Color(0.2, 0.2, 0.22)))
	S.laatikko(n, Vector3(lev, 0.78, syv - 0.16), Vector3(0, 0.49, -0.08), run)
	S.laatikko(n, Vector3(lev, 0.1, 0.012), Vector3(0, 0.8, syv / 2.0 - 0.155), K.emali(vari))
	# Kansi: hihna, jakajalistat, lukulaitteen kohta ja viisto pakkauspää.
	S.laatikko(n, Vector3(lev, 0.05, syv - 0.06), Vector3(0, 0.9, -0.03), ter)
	S.laatikko(n, Vector3(1.26, 0.02, 0.5), Vector3(-0.63, 0.935, 0.16), B.mat(Color(0.07, 0.07, 0.08)))
	for z: float in [-0.1, 0.42]:
		S.laatikko(n, Vector3(1.3, 0.05, 0.025), Vector3(-0.63, 0.945, z), ter)
	S.osa(n, B.cyl(0.025, 0.025, 0.5, 12), Vector3(0.0, 0.93, 0.16), ter, Vector3(90, 0, 0))
	S.laatikko(n, Vector3(0.36, 0.02, 0.34), Vector3(0.24, 0.93, 0.16), K.emali(Color(0.15, 0.15, 0.17)))
	S.laatikko(n, Vector3(0.2, 0.006, 0.14), Vector3(0.24, 0.943, 0.16), K.lasi(Color(0.5, 0.1, 0.1), 0.5))
	S.laatikko(n, Vector3(0.84, 0.02, 0.62), Vector3(0.86, 0.935, 0.13), ter, Vector3(0, 0, -2.0))
	for z: float in [-0.2, 0.45]:
		S.laatikko(n, Vector3(0.86, 0.08, 0.02), Vector3(0.86, 0.96, z), ter)
	S.laatikko(n, Vector3(0.02, 0.08, 0.66), Vector3(1.28, 0.95, 0.125), ter)
	S.laatikko(n, Vector3(0.6, 0.05, 0.025), Vector3(0.85, 0.97, 0.13), ter, Vector3(0, 14, 0))
	var kone := S.kassakone()
	S.aseta(n, kone, Vector3(0.22, 0.925, -0.26), Vector3(0, 0, -1))
	# Seuraava asiakas -palikka ja ostokset hihnalla.
	S.laatikko(n, Vector3(0.05, 0.045, 0.4), Vector3(-0.42, 0.968, 0.16), K.emali(vari))
	var rng := _rng(11)
	var t := Tavarat.new()
	for q: Array in [[Tavarat.LAATIKKO, -0.22, 0.05, 0.072, 0.235, Tavarat.SIN, 0.31], [Tavarat.PUSSI, -0.14, 0.28, 0.24, 0.1, Tavarat.RUS, 0.62], [Tavarat.LAATIKKO, -0.7, 0.2, 0.085, 0.165, Tavarat.PUN, 0.12],
			[Tavarat.TOLKKI, -0.82, 0.08, 0.075, 0.11, Tavarat.KEL, 0.5], [Tavarat.PULLO, 0.85, 0.3, 0.09, 0.27, Tavarat.VIH, 0.77], [Tavarat.LAATIKKO, 1.05, 0.0, 0.19, 0.27, Tavarat.KEL, 0.22]]:
		t.lisaa(q[0], Transform3D(Basis(Vector3.UP, rng.randf_range(-0.6, 0.6)), Vector3(q[1], 0.946, q[2])), Vector3(q[3], q[4], minf(q[3], 0.1)), q[5], q[6])
	# Makeishylly tiskin etupuolella hihnan alla: kolme tasoa patukoita ja pusseja.
	for i in 3:
		var y := 0.24 + i * 0.2
		S.laatikko(n, Vector3(1.6, 0.012, 0.14), Vector3(-0.45, y, syv / 2.0 - 0.09), run)
		S.laatikko(n, Vector3(1.6, 0.03, 0.006), Vector3(-0.45, y + 0.006, syv / 2.0 - 0.018), K.emali(vari))
		t.rivi(Transform3D(Basis.IDENTITY, Vector3(-1.24, y + 0.006, syv / 2.0 - 0.02)), 1.58, 0.17, 0.12, "makeiset", rng, {"syvia": 3, "pino": 4})
	t.valmis(n)
	# Muovikassit telineessä pakkauspään alla.
	S.laatikko(n, Vector3(0.5, 0.34, 0.03), Vector3(0.9, 0.55, syv / 2.0 - 0.13), K.emali(Color(0.94, 0.94, 0.92)))
	S.laatikko(n, Vector3(0.44, 0.1, 0.012), Vector3(0.9, 0.6, syv / 2.0 - 0.11), K.emali(vari))
	S.teksti(n, "Kassi 0,50", Vector3(0.9, 0.6, syv / 2.0 - 0.1), 7, Color.WHITE)
	if tormays:
		S.este(n, Vector3(lev, 1.0, syv), Vector3(0, 0.5, 0))
	return n


## Matala myyntiteline 1,0 x 1,1 x 0,5 m: sokkeli, kaksi hyllyä (etu +Z) ja avoin päällinen kehyksineen, johon kutsuja asettaa tavarat.
static func teline(osastot: Array, c: Color, siemen: int, puinen := false, tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Teline"
	var mat: Material = K.puu(c, 1) if puinen else K.emali(c)
	var vaaka: Material = K.puu(c, 0) if puinen else K.emali(c)
	S.laatikko(n, Vector3(0.96, 0.08, 0.44), Vector3(0, 0.04, -0.01), K.emali(Color(0.22, 0.22, 0.24)))
	S.laatikko(n, Vector3(1.0, 1.0, 0.02), Vector3(0, 0.58, -0.24), mat)
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.025, 1.04, 0.5), Vector3(sx * 0.4875, 0.58, 0), mat)
	var t := Tavarat.new()
	var rng := _rng(siemen)
	var e := S.Era.new()
	for i in 2:
		var y := 0.1 + i * 0.46
		S.laatikko(n, Vector3(0.95, 0.02, 0.46), Vector3(0, y, 0), vaaka)
		S.laatikko(n, Vector3(0.95, 0.034, 0.008), Vector3(0, y, 0.236), K.emali(Kyltit.KK_PUNA))
		var kanta := Transform3D(Basis.IDENTITY, Vector3(-0.465, y + 0.01, 0.23))
		hintalaput(e, kanta * Transform3D(Basis.IDENTITY, Vector3(0, -0.01, 0.01)), 0.93, rng)
		t.rivi(kanta, 0.93, 0.36, 0.4, osastot[i % osastot.size()], rng, {"syvia": 3})
	S.laatikko(n, Vector3(1.0, 0.03, 0.5), Vector3(0, 1.05, 0), vaaka)
	for sz: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(1.0, 0.06, 0.015), Vector3(0, 1.09, sz * 0.2425), vaaka)
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.015, 0.06, 0.47), Vector3(sx * 0.4925, 1.09, 0), mat)
	e.valmis(n, "Hintalaput")
	t.valmis(n)
	if tormays:
		S.este(n, Vector3(1.0, 1.1, 0.5), Vector3(0, 0.55, 0))
	return n


## Kyltti kahdella tolpalla telineen tai hyllyn takareunassa: keskipiste korkeudella y tasosta y0.
static func tolppakyltti(teksti: String, pohja: Color, y0: float, y: float, kork := 0.14, fontti := 26) -> Node3D:
	var n := Node3D.new()
	n.name = "Tolppakyltti"
	var ky := B.sign_plate(n, teksti, pohja, Color.WHITE, kork, fontti, Color.WHITE, "lihava", {"ruuvit": 0.0, "kuluma": 0.15})
	ky.position.y = y
	for sx: float in [-1.0, 1.0]:
		S.osa(n, B.cyl(0.008, 0.008, y - kork / 2.0 - y0, 8), Vector3(sx * 0.16, (y - kork / 2.0 + y0) / 2.0, 0.0), K.kromi())  # kyltin alareunaan: teksti näkyy molemmin puolin
	return n


static var _karry: Mesh


## Ostoskärryt sisäkkäin rivissä: kpl kärryä X:n suuntaan, työntöaisa -X-päässä.
static func ostoskarryt(kpl := 5, tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Ostoskarryt"
	if _karry == null:
		var e := S.Era.new()
		var tan := Color(0.72, 0.74, 0.76)
		var lanka := func(a: Vector3, b: Vector3, r: float, c: Color) -> void:
			var d := b - a
			var y := d.normalized()
			var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
			e.b.add(B.cyl(r, r, d.length(), 5), Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2.0), c)
		# Kori kapenee eteen: takareuna korkeampi. Sivut, pohja ja etuseinä langoista.
		for s: float in [-1.0, 1.0]:
			for i in 7:
				var f := i / 6.0
				lanka.call(Vector3(-0.42, 0.52 + f * 0.46, s * (0.23 + 0.05 * f)), Vector3(0.42, 0.58 + f * 0.3, s * (0.18 + 0.03 * f)), 0.003 if i < 6 else 0.007, tan)
			for i in 9:
				var g := i / 8.0
				lanka.call(Vector3(-0.42 + g * 0.84, 0.52 + g * 0.06, s * (0.23 - g * 0.05)), Vector3(-0.42 + g * 0.84, 0.98 - g * 0.1, s * (0.28 - g * 0.07)), 0.003, tan)
			lanka.call(Vector3(-0.42, 0.98, s * 0.28), Vector3(-0.56, 1.02, s * 0.27), 0.01, tan)
			lanka.call(Vector3(-0.44, 0.95, s * 0.26), Vector3(-0.3, 0.16, s * 0.25), 0.011, tan)
			lanka.call(Vector3(-0.4, 0.14, s * 0.26), Vector3(0.46, 0.14, s * 0.19), 0.011, tan)
			lanka.call(Vector3(0.3, 0.14, s * 0.2), Vector3(0.05, 0.55, s * 0.2), 0.009, tan)
			for x: float in [-0.36, 0.42]:
				e.lierio(0.05, 0.05, 0.025, Vector3(x, 0.05, s * (0.25 if x < 0.0 else 0.19)), Color(0.12, 0.12, 0.13), Vector3(90, 0, 0), 12)
				e.laatikko(Vector3(0.03, 0.08, 0.03), Vector3(x, 0.1, s * (0.25 if x < 0.0 else 0.19)), tan)
		for i in 8:
			var z := -0.21 + i * 0.06
			lanka.call(Vector3(-0.42, 0.52, z), Vector3(0.42, 0.58, z * 0.8), 0.003, tan)
			lanka.call(Vector3(0.42, 0.58, z * 0.8), Vector3(0.42, 0.88, z * 0.92), 0.003, tan)
		for i in 4:
			var f := i / 3.0
			lanka.call(Vector3(0.42, 0.58 + f * 0.3, -0.18 - 0.03 * f), Vector3(0.42, 0.58 + f * 0.3, 0.18 + 0.03 * f), 0.003 if i < 3 else 0.007, tan)
		lanka.call(Vector3(-0.56, 1.02, -0.28), Vector3(-0.56, 1.02, 0.28), 0.014, Kyltit.KK_PUNA)
		_karry = e.b.commit()
	for i in kpl:
		var mi := MeshInstance3D.new()
		mi.mesh = _karry
		mi.material_override = _lankamat()
		mi.position = Vector3((i - (kpl - 1) / 2.0) * 0.22, 0, 0)
		n.add_child(mi)
	if tormays:
		S.este(n, Vector3(1.05 + (kpl - 1) * 0.22, 1.05, 0.6), Vector3(-0.05, 0.52, 0))
	return n


static var _lanka: StandardMaterial3D


static func _lankamat() -> StandardMaterial3D:
	if _lanka == null:
		_lanka = B.vcol_srgb_mat().duplicate() as StandardMaterial3D
		_lanka.metallic = 0.55
		_lanka.roughness = 0.35
	return _lanka


## Pino ostoskoreja telineessä.
static func ostoskorit(kpl := 7, c := Color(0.8, 0.12, 0.1), tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Ostoskorit"
	var e := S.Era.new()
	e.laatikko(Vector3(0.5, 0.05, 0.38), Vector3(0, 0.03, 0), Color(0.6, 0.62, 0.64))
	for i in kpl:
		var y := 0.06 + i * 0.055
		var k := c.darkened(0.12 * (i % 2))
		for s: float in [-1.0, 1.0]:
			e.laatikko(Vector3(0.44, 0.2, 0.01), Vector3(0, y + 0.1, s * 0.145), k)
			e.laatikko(Vector3(0.01, 0.2, 0.29), Vector3(s * 0.215, y + 0.1, 0), k)
			e.laatikko(Vector3(0.48, 0.022, 0.022), Vector3(0, y + 0.2, s * 0.155), k.lightened(0.08))
			e.laatikko(Vector3(0.022, 0.022, 0.33), Vector3(s * 0.23, y + 0.2, 0), k.lightened(0.08))
	var yp := 0.06 + (kpl - 1) * 0.055
	e.laatikko(Vector3(0.42, 0.008, 0.28), Vector3(0, yp + 0.01, 0), c.darkened(0.3))
	for s: float in [-1.0, 1.0]:  # päällimmäisen sangat laskettuina reunoille
		e.laatikko(Vector3(0.3, 0.014, 0.014), Vector3(0, yp + 0.222, s * 0.13), Color(0.12, 0.12, 0.13))
	e.valmis(n, "Korit")
	if tormays:
		S.este(n, Vector3(0.5, 0.65, 0.38), Vector3(0, 0.33, 0))
	return n


## Tupakkakaappi seinällä kassan takana: takapinta z = 0, juuri kaapin alareunassa.
static func tupakkakaappi(lev := 1.5, h := 0.85) -> Node3D:
	var n := Node3D.new()
	n.name = "Tupakkakaappi"
	var c := K.emali(Color(0.3, 0.31, 0.33))
	S.laatikko(n, Vector3(lev, h, 0.02), Vector3(0, h / 2.0, 0.01), c)
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.025, h, 0.17), Vector3(sx * lev / 2.0, h / 2.0, 0.085), c)
	S.laatikko(n, Vector3(lev + 0.025, 0.14, 0.19), Vector3(0, h + 0.05, 0.095), K.emali(Color(0.9, 0.9, 0.87)))
	S.teksti(n, "Ei alle 18-vuotiaille", Vector3(0, h + 0.05, 0.193), 8, Color(0.75, 0.1, 0.08))
	var t := Tavarat.new()
	var rng := _rng(5)
	for i in 7:
		var y := 0.02 + i * 0.115
		S.laatikko(n, Vector3(lev - 0.02, 0.008, 0.14), Vector3(0, y, 0.09), c)
		t.rivi(Transform3D(Basis.IDENTITY, Vector3(-lev / 2.0 + 0.02, y + 0.004, 0.155)), lev - 0.04, 0.1, 0.12, "tupakka", rng, {"syvia": 2, "min": 3, "max": 6, "rako": 0.002})
	t.valmis(n)
	return n


## Lehtihylly: porrastetut tasot, joilla lehdet nojaavat taaksepäin. Takapinta z = 0.
static func lehtihylly(lev := 1.6, tasoja := 4, siemen := 2, tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Lehtihylly"
	var pv := Color(0.62, 0.45, 0.27)
	var t := Tavarat.new()
	var rng := _rng(siemen)
	var syv := 0.16 * tasoja + 0.04
	for sx: float in [-1.0, 1.0]:
		for i in tasoja:
			var y := 0.2 + i * 0.33
			S.puu(n, Vector3(0.025, y + 0.16, 0.17), Vector3(sx * lev / 2.0, (y + 0.16) / 2.0, syv - 0.08 - i * 0.16), pv)
	for i in tasoja:
		var y := 0.2 + i * 0.33
		var z := syv - 0.02 - i * 0.16
		S.puu(n, Vector3(lev, y, 0.015), Vector3(0, y / 2.0, z), pv)
		S.puu(n, Vector3(lev, 0.015, 0.16), Vector3(0, y, z - 0.08), pv)
		S.laatikko(n, Vector3(lev - 0.03, 0.05, 0.004), Vector3(0, y + 0.035, z), K.lasi(Color(0.85, 0.92, 0.95), 0.25))
		t.rivi(Transform3D(Basis(Vector3.RIGHT, -0.28), Vector3(-lev / 2.0 + 0.02, y + 0.01, z - 0.01)), lev - 0.04, 0.32, 0.03, "lehdet", rng,
			{"syvia": 3, "min": 1, "max": 1, "vajaa": 0.0, "rako": 0.015})
	t.valmis(n)
	if tormays:
		S.este(n, Vector3(lev, 0.2 + 0.33 * tasoja, syv), Vector3(0, (0.2 + 0.33 * tasoja) / 2.0, syv / 2.0))
	return n


## Pullonpalautusautomaatti: takapinta z = 0, pyöreä syöttöaukko, näyttö, kuittiaukko ja korin aukko alhaalla.
static func pullonpalautus(tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Pullonpalautus"
	var run := K.emali(Color(0.8, 0.81, 0.8))
	S.laatikko(n, Vector3(0.95, 1.85, 0.45), Vector3(0, 0.925, 0.225), run)
	S.laatikko(n, Vector3(0.95, 0.3, 0.02), Vector3(0, 1.68, 0.46), K.emali(Color(0.1, 0.45, 0.25)))
	S.sovita(S.teksti(n, "PULLOT JA KORIT", Vector3(0, 1.72, 0.473), 12, Color.WHITE), 0.86)
	S.teksti(n, "pantti takaisin", Vector3(0, 1.61, 0.473), 7, Color(0.9, 0.95, 0.85))
	S.laatikko(n, Vector3(0.6, 0.42, 0.012), Vector3(-0.08, 1.24, 0.455), K.rosteri())
	S.osa(n, B.cyl(0.095, 0.095, 0.03, 24), Vector3(-0.16, 1.24, 0.462), K.emali(Color(0.15, 0.4, 0.22)), Vector3(90, 0, 0))
	S.osa(n, B.cyl(0.075, 0.075, 0.034, 24), Vector3(-0.16, 1.24, 0.462), B.mat(Color(0.03, 0.03, 0.04)), Vector3(90, 0, 0))
	S.laatikko(n, Vector3(0.16, 0.06, 0.006), Vector3(0.1, 1.34, 0.463), B.mat(Color(0.03, 0.06, 0.05)))
	S.sovita(S.teksti(n, "0,00 mk", Vector3(0.1, 1.34, 0.468), 7, Color(0.4, 1.0, 0.55), "naytto"), 0.145)
	S.osa(n, B.cyl(0.02, 0.02, 0.02, 14), Vector3(0.06, 1.2, 0.463), K.hehku(Color(0.2, 0.9, 0.35), 1.4), Vector3(90, 0, 0))
	S.laatikko(n, Vector3(0.08, 0.012, 0.012), Vector3(0.14, 1.2, 0.463), B.mat(Color(0.04, 0.04, 0.05)))
	S.laatikko(n, Vector3(0.62, 0.46, 0.012), Vector3(0, 0.45, 0.452), B.mat(Color(0.05, 0.05, 0.06)))
	for i in 9:
		S.osa(n, B.cyl(0.018, 0.018, 0.58, 8), Vector3(0, 0.24, 0.4 - i * 0.04), K.kromi(), Vector3(0, 0, 90))
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.03, 0.5, 0.03), Vector3(sx * 0.325, 0.45, 0.46), K.rosteri())
	S.laatikko(n, Vector3(0.68, 0.03, 0.03), Vector3(0, 0.7, 0.46), K.rosteri())
	if tormays:
		S.este(n, Vector3(0.95, 1.85, 0.45), Vector3(0, 0.925, 0.225))
	return n


# --- Yksittäiset tuotteet ---------------------------------------------------------------------------------------------

## Korvapuusti: kaksi kierrettä puristettuna yhteen keskeltä, kaneliraidat päissä ja raesokeri päällä.
static func korvapuusti(e: S.Era, p: Vector3, kulma: float) -> void:
	var kb := Basis(Vector3.UP, deg_to_rad(kulma))
	var pulla := Color(0.72, 0.45, 0.2)
	var kaneli := Color(0.36, 0.19, 0.09)
	for s: float in [-1.0, 1.0]:
		var kesk := p + kb * Vector3(s * 0.026, 0.027, 0)
		var makaa := kb * Basis(Vector3.BACK, PI / 2.0) * Basis(Vector3.BACK, s * -0.35)
		e.b.add(B.cyl(0.028, 0.03, 0.05, 14), Transform3D(makaa, kesk), pulla)
		for i in 3:  # kierteen kerrokset renkaina ulkopäässä
			e.b.add(B.cyl(0.026 - i * 0.008, 0.026 - i * 0.008, 0.052 + i * 0.001, 14), Transform3D(makaa, kesk), kaneli if i % 2 == 0 else pulla.lightened(0.12))
	e.b.add(B.cyl(0.013, 0.02, 0.05, 12), Transform3D(kb * Basis(Vector3.RIGHT, PI / 2.0), p + Vector3(0, 0.04, 0)), pulla.lightened(0.06))
	for i in 9:
		var a := i * 2.4
		e.laatikko(Vector3(0.005, 0.004, 0.005), p + kb * Vector3(cos(a) * 0.012 * sqrt(i), 0.0555 - 0.0006 * i, sin(a) * 0.008 * sqrt(i)), Color(0.97, 0.96, 0.92), Vector3(0, i * 40.0, 0))


## Lihapiirakka: uppopaistettu litteä soikio, vaaleampi saumareuna ja ruskea laki.
static func lihapiirakka(e: S.Era, p: Vector3, kulma: float) -> void:
	var kb := Basis(Vector3.UP, deg_to_rad(kulma)) * Basis.from_scale(Vector3(1.0, 1.0, 0.68))
	e.b.add(B.cyl(0.06, 0.064, 0.012, 18), Transform3D(kb, p + Vector3(0, 0.008, 0)), Color(0.78, 0.56, 0.28))
	e.b.add(B.cyl(0.045, 0.058, 0.012, 18), Transform3D(kb, p + Vector3(0, 0.019, 0)), Color(0.64, 0.38, 0.16))
	e.b.add(B.cyl(0.024, 0.045, 0.006, 18), Transform3D(kb, p + Vector3(0, 0.028, 0)), Color(0.58, 0.33, 0.13))


## Teippirullat pinossa pystyakselin ympäri: teippi, pahvihylsy ja reikä.
static func teippirulla(e: S.Era, p: Vector3, r: float, lev: float, kpl: int, c: Color) -> void:
	for i in kpl:
		var y := (i + 0.5) * (lev + 0.0015)
		e.lierio(r, r, lev, p + Vector3(0, y, 0), c.darkened(0.08 * (i % 2)), Vector3.ZERO, 18)
	var yl := kpl * (lev + 0.0015)
	e.lierio(r * 0.7, r * 0.7, 0.0012, p + Vector3(0, yl, 0), Color(0.68, 0.52, 0.34), Vector3.ZERO, 18)
	e.lierio(r * 0.62, r * 0.62, 0.0018, p + Vector3(0, yl, 0), Color(0.12, 0.1, 0.09), Vector3.ZERO, 18)


## Viiden litran lasipullo korissa ja vesilukko (kotiviini). p = pohja.
static func lasipullo(par: Node3D, p: Vector3) -> void:
	var lasi := K.lasi(Color(0.45, 0.65, 0.5), 0.45)
	for q: Array in [[0.085, 0.085, 0.16, 0.09], [0.03, 0.085, 0.06, 0.2], [0.022, 0.026, 0.05, 0.255]]:
		S.osa(par, B.cyl(q[0], q[1], q[2], 20), p + Vector3(0, q[3], 0), lasi)
	S.osa(par, B.cyl(0.092, 0.088, 0.09, 20), p + Vector3(0, 0.046, 0), K.puu(Color(0.62, 0.45, 0.25), 0))
	S.osa(par, B.cyl(0.02, 0.018, 0.025, 14), p + Vector3(0, 0.285, 0), B.mat(Color(0.75, 0.2, 0.12)))
	for q: Array in [[0.0, 0.33, 0.08], [0.02, 0.36, 0.04]]:
		S.osa(par, B.cyl(0.004, 0.004, q[2], 8), p + Vector3(q[0], q[1], 0), K.lasi(Color(0.85, 0.92, 0.95), 0.5))


## Kupongintäyttöpiste seinällä: vino kirjoitustaso, jossa kuponki ja kynä narussa, taustalevyssä kolme lokeroa kuponkeja, päällä valaistu
## otsalevy ja sivulla tulostaulu. Takapinta z = 0 (seinä), etu +Z, juuri lattialla. Leveys 1,2 m.
static func kuponkipiste(sin_c := Color(0.1, 0.27, 0.62), kelta := Color(1.0, 0.83, 0.13)) -> Node3D:
	var n := Node3D.new()
	n.name = "Kuponkipiste"
	var sm := K.emali(sin_c)
	var km := K.emali(kelta)
	var vm := K.emali(Color(0.93, 0.93, 0.91))
	S.laatikko(n, Vector3(1.2, 0.08, 0.36), Vector3(0, 0.04, 0.2), K.emali(Color(0.16, 0.16, 0.18)))
	S.laatikko(n, Vector3(1.14, 0.8, 0.4), Vector3(0, 0.48, 0.22), sm)
	S.laatikko(n, Vector3(1.145, 0.05, 0.405), Vector3(0, 0.76, 0.22), km)
	for sx: float in [-1.0, 1.0]:  # ovet ja vetimet
		S.laatikko(n, Vector3(0.53, 0.56, 0.012), Vector3(sx * 0.28, 0.42, 0.422), K.emali(sin_c.lightened(0.05)))
		S.laatikko(n, Vector3(0.012, 0.12, 0.018), Vector3(sx * 0.05, 0.56, 0.434), K.kromi())
	S.laatikko(n, Vector3(1.2, 2.02, 0.025), Vector3(0, 1.05, 0.0125), sm)  # taustalevy
	var taso := Node3D.new()  # vino kirjoitustaso: etureuna alempana
	taso.position = Vector3(0, 0.97, 0.26)
	taso.rotation_degrees = Vector3(16, 0, 0)
	n.add_child(taso)
	S.laatikko(taso, Vector3(1.24, 0.03, 0.5), Vector3.ZERO, K.puu(Color(0.74, 0.58, 0.40), 0, 0.42))  # pyökkilaminaatti
	S.laatikko(taso, Vector3(1.24, 0.030, 0.015), Vector3(0, 0.0045, 0.2525), sm)  # matala reuna: kynä ei vieri lattialle
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.025, 0.2, 0.42), Vector3(sx * 0.5975, 0.9, 0.22), sm)
	var e := S.Era.new()
	var kuponki := func(era: S.Era, p: Transform3D, c: Color) -> void:  # kaukokuva kupongista: ruudukot vaaleina laattoina ja logon pallo
		era.b.add(B.boxm(Vector3(0.22, 0.0010, 0.107)), p, Color(0.965, 0.96, 0.935))
		for i in 12:
			era.b.add(B.boxm(Vector3(0.0275, 0.0003, 0.0330)), p * Transform3D(Basis.IDENTITY, Vector3(-0.0797 + (i % 6) * 0.029, 0.0006, -0.0275 + (i / 6) * 0.0348)), c.lerp(Color.WHITE, 0.62))
		era.b.add(B.cyl(0.0088, 0.0088, 0.0004, 18), p * Transform3D(Basis.IDENTITY, Vector3(0.0974, 0.0006, 0.004)), c)
	# Tason tavarat omana solmunaan (lotto_kuponki.gd piilottaa sen pelin ajaksi): kaksi kuponkia ja kynä kuulaketjussa.
	var tavarat := Node3D.new()
	tavarat.name = "Tasotavarat"
	tavarat.transform = taso.transform * Transform3D(Basis(), Vector3(0, 0.015, 0))
	n.add_child(tavarat)
	var te := S.Era.new()
	kuponki.call(te, Transform3D(Basis(Vector3.UP, 0.12), Vector3(-0.27, 0.0006, 0.06)), Lottopaperi.VARIT.vakio)
	kuponki.call(te, Transform3D(Basis(Vector3.UP, -0.10), Vector3(0.06, 0.0006, 0.02)), Lottopaperi.VARIT.lotto)
	Lottoesineet.pidike(tavarat)
	var kp := Transform3D(Basis(), Lottoesineet.PIDIKE) * Lottoesineet.kynan_paikka()
	Lottoesineet.kyna(tavarat).transform = kp
	Lottoesineet.ripusta(Lottoesineet.ketju(tavarat), kp * Vector3(0, Lottoesineet.KYNA_L, 0), Lottoesineet.PIDIKE + Lottoesineet.LENKKI)
	# Kuponkilokerot: kirkas etureuna ja nippu kuponkeja pystyssä, logot ylhäällä.
	var lajit := [["VAKIO", Lottopaperi.VARIT.vakio], ["LOTTO", Lottopaperi.VARIT.lotto], ["VIKING LOTTO", Lottopaperi.VARIT.viking]]
	for i in 3:
		var x := -0.36 + i * 0.36
		S.laatikko(n, Vector3(0.3, 0.015, 0.09), Vector3(x, 1.2, 0.07), vm)
		for sx: float in [-1.0, 1.0]:
			S.laatikko(n, Vector3(0.008, 0.16, 0.09), Vector3(x + sx * 0.146, 1.28, 0.07), vm)
		for k in 5:
			for sx: float in [-1.0, 1.0]:
				var p := Lottoesineet.lokerossa(x + sx * 0.07, k)
				if i == 1 and sx > 0.0 and k == 4:  # etummainen lottokuponki: pelissä pelaaja ottaa sen
					kuponki.call(te, tavarat.transform.affine_inverse() * p, lajit[i][1])
				else:
					kuponki.call(e, p, lajit[i][1])
		var la := S.laatikko(n, Vector3(0.29, 0.1, 0.004), Vector3(x, 1.255, 0.113), K.lasi(Color(0.9, 0.95, 1.0), 0.15))
		la.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		S.laatikko(n, Vector3(0.26, 0.045, 0.004), Vector3(x, 1.235, 0.117), K.emali(lajit[i][1]))
		S.sovita(S.teksti(n, lajit[i][0], Vector3(x, 1.235, 0.12), 6, Color.WHITE), 0.24)
	te.valmis(tavarat, "Kupongit")
	# Tulosilmoitus: valkoinen paperi, otsikko ja numeropallot.
	S.laatikko(n, Vector3(0.98, 0.3, 0.003), Vector3(0, 1.62, 0.027), B.mat(Color(0.97, 0.96, 0.92)))
	S.teksti(n, "VIIME VIIKON OIKEA RIVI", Vector3(0, 1.725, 0.03), 7, sin_c)
	var rivi := [4, 9, 13, 22, 28, 31, 37]
	for i in 7:
		var p := Vector3(-0.39 + i * 0.13, 1.61, 0.03)
		e.lierio(0.05, 0.05, 0.002, p, kelta, Vector3(90, 0, 0), 24)
		e.lierio(0.042, 0.042, 0.0026, p, Color(0.98, 0.97, 0.93), Vector3(90, 0, 0), 24)
		S.teksti(n, str(rivi[i]), p + Vector3(0, 0, 0.003), 8, Color(0.1, 0.1, 0.12))
	S.teksti(n, "Lisänumerot 7 · 19 · 34", Vector3(0, 1.51, 0.03), 5, Color(0.25, 0.25, 0.28))
	e.valmis(n, "Kupongit")
	# Valaistu otsalevy.
	S.laatikko(n, Vector3(1.3, 0.3, 0.14), Vector3(0, 2.02, 0.07), sm)
	S.laatikko(n, Vector3(1.24, 0.24, 0.006), Vector3(0, 2.02, 0.143), K.hehku(Color(0.97, 0.97, 0.95), 0.35))
	S.laatikko(n, Vector3(1.24, 0.02, 0.008), Vector3(0, 1.915, 0.145), km)
	var mk := Ketjumerkit.merkki(n, "veikkaus_vaaka", 0.17, {"hehku": 0.35})
	mk.position = Vector3(0, 2.03, 0.147)
	return n
