extends RefCounted
## Puoliperävaunurekka -Z-suuntaan (docs/muoto.md): 90-luvun nokaton veturi makuuhytillä ja umpikori, n. 2,55 × 4,0 × 14,8 m.
## Esikuvana 1992 Scania 3-sarja (Wikimedia Commons, 1992 Scania (K927 UWL)): hieman viisto keula, korin väriset vaakasäleet tummassa
## maskissa, ajovalot ja vilkut maskin alla, iso peltipuskuri, aurinkolippa, ilmanohjain katolla, hytin takana ilmanottokotelo,
## portaat etupyörän edessä ja kylmäkylkinen iso peili. Ei merkkejä. Käyttö: cutscene.gd taxi_ride(truck = true).

const B := preload("res://scripts/build.gd")
const V := preload("res://scripts/vehicles.gd")
const Osat := preload("res://scripts/auto_osat.gd")
const Muoto := preload("res://scripts/auto_muoto.gd")

const SIDE := 1.23  # hytin kyljen x
const FRONT := -7.92  # keulapinta z
const TAKA := -5.72  # hytin takaseinä z
const HELMA := 0.86  # hytin alareuna = puskurin yläreuna
const VYO := 2.16  # ikkunoiden alareuna
const YLA := 3.04  # ikkunoiden yläreuna
const KATTO := 3.24
const TL := Vector2(FRONT + 0.03, FRONT + 0.27)  # tuulilasin ala- ja yläreunan z
const LASI_X := 1.17
const BP := -6.42  # B-pilari: oven takareuna z
const ETU := -6.55  # etuakseli z
const VETO := -4.05  # vetoakseli z
const TELI := [4.6, 5.9]  # perävaunun akselit z
const R := 0.52  # 315/80R22.5
const KAARI := R + 0.09
const VAUNU := Vector2(-5.36, 6.75)  # perävaunun korin etu- ja takaseinä z
const LAVA := 1.2  # perävaunun korin alareuna
const KORKEUS := 4.0


static func rakenna(parent: Node3D, color: Color, text := "RAAHEN KULJETUS") -> Array[Node3D]:
	var maali := veturi(parent, color, "RAH-870")
	var musta := V.plastic()
	var kumi := V.rubber()
	var alu := V._mat("rekka_alu", Color(0.72, 0.73, 0.75), 0.85, 0.38)
	var first := parent.get_child_count()
	_vaunu(parent, maali, musta, alu, kumi)
	V._plate(parent, Vector3(0, 0.98, VAUNU.y + 0.05), true, "PER-412")
	V._merge_parts(parent, first, "rekka/vaunu/" + color.to_html())
	for sx in [-1.0, 1.0]:  # kylkien kyltit (tekstit eivät yhdisty verkkoon)
		var sp := B.sign_plate(parent, text, color, Color.WHITE, 1.3, 120, Color.WHITE, "lihava", {"ruuvit": 0.0, "reuna_sis": 0.05})
		sp.position = Vector3(sx * 1.292, 2.75, 0.7)
		sp.rotation.y = sx * PI / 2.0
	var wheels: Array[Node3D] = []
	var vanne := V._mat("rekkavanne", Color(0.8, 0.8, 0.78), 0.35, 0.45)
	for sx in [-0.98, 0.98]:
		for wz: float in [ETU, VETO] + TELI:
			wheels.append(V.wheel(parent, Vector3(sx, R, wz), R, 0.34, 0, vanne, 0.55))
	return wheels


## Pelkkä veturi ilman pyöriä (myös penkkarirekan ohjaamo, penkkarit_game.gd): veto = false jättää pois vetoakselin, vetopöydän ja
## takavalot, kun auton takaosa rakennetaan muualla. Palauttaa korin maalin.
static func veturi(parent: Node3D, color: Color, kilpi: String, veto := true) -> Material:
	var first := parent.get_child_count()
	var maali := Osat.maali(color, "rekka", ETU, R, VETO)
	var musta := V.plastic()
	var alu := V._mat("rekka_alu", Color(0.72, 0.73, 0.75), 0.85, 0.38)
	_hytti(parent, maali, musta, alu)
	_keula(parent, maali, musta, alu)
	_alusta(parent, musta, alu, V.rubber(), veto)
	V._plate(parent, Vector3(0, 0.52, FRONT - 0.17), false, kilpi)
	var avain := "rekka/veturi" if veto else "rekka/ohjaamo"
	V._merge_parts(parent, first, avain + "/" + color.to_html(), Muoto.mitat({"avain": avain, "kylki": SIDE, "vyo": VYO,
		"katto": KATTO, "lasi_x": LASI_X, "vyo_x": 1.19, "katto_x": 1.09, "levein": VYO, "kupera": 0.0, "keula": FRONT, "pera": 20.0,
		"tl0": TL.x, "tl1": TL.y, "hl0": 20.0, "hl1": 20.0, "nokka_kap": 0.075, "nokka_pit": 0.7, "pera_kap": 0.0, "pelti_kup": 0.0,
		"katto_kup": 0.03, "tl_kaari": 0.10, "hl_kaari": 0.0}))
	return maali


## Hytti: alakori pyörän aukolla, makuutila, pilarit, katto, lasit, sisusta, ilmanohjain ja ilmanottokotelo.
static func _hytti(parent: Node3D, maali: Material, musta: Material, alu: Material) -> void:
	var lasi := Osat.lasi()
	var sisus := V._mat("ponysisus", Color(0.13, 0.13, 0.14), 0.0, 0.85)
	var penkki := V._mat("rekkapenkki", Color(0.24, 0.27, 0.36), 0.0, 0.95)
	V._bevel(parent, Osat.aukot(PackedVector2Array([Vector2(FRONT, HELMA), Vector2(TAKA, HELMA), Vector2(TAKA, VYO), Vector2(FRONT + 0.05, VYO),
		Vector2(FRONT, VYO - 0.07)]), [ETU], KAARI, R), SIDE, 0.05, maali)
	V._bevel(parent, PackedVector2Array([Vector2(BP + 0.03, VYO - 0.05), Vector2(TAKA, VYO - 0.05), Vector2(TAKA, YLA + 0.05), Vector2(BP + 0.03, YLA + 0.05)]),
		LASI_X + 0.03, 0.03, maali)  # makuutila
	# Katto: pyöristetyt kulmat, etureuna tuulilasin linjassa.
	var x := LASI_X + 0.03
	var kalt := (TL.y - TL.x) / (YLA - VYO)
	V._loft(parent, PackedVector2Array([Vector2(-x, YLA), Vector2(x, YLA), Vector2(x, KATTO - 0.12), Vector2(x - 0.05, KATTO - 0.04), Vector2(x - 0.14, KATTO),
		Vector2(-x + 0.14, KATTO), Vector2(-x + 0.05, KATTO - 0.04), Vector2(-x, KATTO - 0.12)]), Vector2(TL.x - 0.02 - kalt * VYO, kalt), Vector2(TAKA, 0), maali)
	# Lasit ja pilarit.
	var w0 := Vector3(0, VYO, TL.x)
	var w1 := Vector3(0, YLA, TL.y)
	V.slab(parent, w0, w1, LASI_X * 2.0, 0.02, lasi)
	for y: Array in [[0.0, 0.05], [0.955, 1.0]]:  # tuulilasin kumilistat
		V.slab(parent, w0.lerp(w1, y[0]) + Vector3(0, 0, -0.004), w0.lerp(w1, y[1]) + Vector3(0, 0, -0.004), LASI_X * 2.0 - 0.02, 0.03, musta)
	for sx in [-1.0, 1.0]:
		V.slab(parent, w0 + Vector3(sx * LASI_X, 0, 0.02), w1 + Vector3(sx * LASI_X, 0, 0.02), 0.07, 0.09, maali)  # A-pilari
		V._side_panel(parent, sx * LASI_X, [Vector2(TL.x + 0.08, VYO), Vector2(TL.y + 0.05, YLA), Vector2(BP + 0.04, YLA), Vector2(BP + 0.04, VYO)], lasi)
		var fx: float = sx * (LASI_X + 0.012)
		V.slab(parent, Vector3(fx, VYO, TL.x + 0.1), Vector3(fx, YLA, TL.y + 0.07), 0.02, 0.035, musta)
		_laatikko(parent, Vector3(0.02, 0.035, BP - TL.y), Vector3(fx, YLA - 0.015, (BP + TL.y) / 2.0 + 0.03), musta)
		_laatikko(parent, Vector3(0.02, 0.03, BP - TL.x), Vector3(fx, VYO + 0.012, (BP + TL.x) / 2.0 + 0.04), musta)
		_laatikko(parent, Vector3(0.02, YLA - VYO, 0.04), Vector3(fx, (YLA + VYO) / 2.0, BP + 0.03), musta)
		# Ovi: saumat, kahva, kylkiuurre ja makuutilan painanne.
		var sz: float = sx * (SIDE + 0.002)
		for dz: float in [FRONT + 0.16, BP + 0.03]:
			_laatikko(parent, Vector3(0.008, VYO - 1.24, 0.012), Vector3(sz, (VYO + 1.24) / 2.0, dz), musta)
		_laatikko(parent, Vector3(0.012, 0.012, TAKA - FRONT - 0.16), Vector3(sz, 1.72, (TAKA + FRONT) / 2.0 + 0.04), musta)
		_laatikko(parent, Vector3(0.03, 0.05, 0.2), Vector3(sx * (SIDE + 0.012), 1.86, BP - 0.14), musta)
		V._bevel_box(parent, Vector3(0.03, YLA - VYO - 0.16, TAKA - BP - 0.2), Vector3(sx * (LASI_X + 0.032), (YLA + VYO) / 2.0, (TAKA + BP) / 2.0 + 0.02), 0.014, maali)
		V._wheel_arch(parent, sx, SIDE, HELMA, ETU, KAARI, R, KAARI + 0.07, musta, musta)
		# Portaat etupyörän edessä: kaksi ritiläporrasta syvennyksessä.
		for k in 2:
			V._bevel_box(parent, Vector3(0.3, 0.05, 0.4), Vector3(sx * (SIDE - 0.13), 0.42 + k * 0.32, FRONT + 0.5), 0.012, alu)
			for j in 4:
				_laatikko(parent, Vector3(0.28, 0.006, 0.018), Vector3(sx * (SIDE - 0.13), 0.448 + k * 0.32, FRONT + 0.36 + j * 0.09), musta)
		_laatikko(parent, Vector3(0.04, 0.62, 0.46), Vector3(sx * (SIDE - 0.3), 0.62, FRONT + 0.5), musta)
		# Peilit: iso peili kahdella varrella ja pieni laajakulmapeili sen yllä.
		for py: float in [2.32, 3.0]:
			_tanko(parent, Vector3(sx * LASI_X, py, TL.x + 0.3), Vector3(sx * (LASI_X + 0.36), py, TL.x - 0.11), 0.014, musta)
		V._bevel_box(parent, Vector3(0.22, 0.5, 0.09), Vector3(sx * (LASI_X + 0.36), 2.6, TL.x - 0.12), 0.03, musta)
		_laatikko(parent, Vector3(0.18, 0.45, 0.01), Vector3(sx * (LASI_X + 0.36), 2.6, TL.x - 0.073), Osat.peili())
		V._bevel_box(parent, Vector3(0.2, 0.17, 0.08), Vector3(sx * (LASI_X + 0.36), 2.97, TL.x - 0.12), 0.025, musta)
		_laatikko(parent, Vector3(0.16, 0.13, 0.01), Vector3(sx * (LASI_X + 0.36), 2.97, TL.x - 0.078), Osat.peili())
		# Istuimet: korkea selkänoja ja niskatuki.
		var ix: float = sx * 0.56
		V.slab(parent, Vector3(ix, VYO - 0.2, -6.66), Vector3(ix, VYO + 0.34, -6.58), 0.5, 0.13, penkki)
		V._bevel_box(parent, Vector3(0.3, 0.18, 0.1), Vector3(ix, VYO + 0.45, -6.56), 0.03, penkki)
	# Sisusta: lattia, kojelauta, ratti, makuutilan verho takana ja kattoverhoilu.
	_laatikko(parent, Vector3(LASI_X * 2.0 - 0.06, 0.01, TAKA - TL.x - 0.1), Vector3(0, VYO + 0.004, (TAKA + TL.x) / 2.0 + 0.04), sisus)
	V._bevel_box(parent, Vector3(LASI_X * 2.0 - 0.1, 0.14, 0.42), Vector3(0, VYO + 0.05, TL.x + 0.34), 0.04, sisus)
	_laatikko(parent, Vector3(LASI_X * 2.0 - 0.06, YLA - VYO, 0.02), Vector3(0, (YLA + VYO) / 2.0, BP + 0.02), V._mat("rekkaverho", Color(0.42, 0.36, 0.27), 0.0, 0.95))
	_laatikko(parent, Vector3(LASI_X * 2.0 - 0.06, 0.012, BP - TL.y), Vector3(0, YLA - 0.008, (BP + TL.y) / 2.0), V._mat("ponykatto", Color(0.7, 0.68, 0.64), 0.0, 0.9))
	V.ohjauspyora(parent, V.ISTUIMET.rekka.ratti, V.ISTUIMET.rekka.ratti_r, sisus, 0.5)
	# Aurinkolippa: tummennettu akryyli kahdella varrella.
	var lippa := V._mat("rekkalippa", Color(0.05, 0.05, 0.06, 0.82), 0.1, 0.15, 0.82)
	V.slab(parent, Vector3(0, KATTO - 0.08, TL.y - 0.02), Vector3(0, KATTO - 0.24, TL.y - 0.32), 2.2, 0.012, lippa)
	for sx in [-0.8, 0.0, 0.8]:
		V.slab(parent, Vector3(sx, KATTO - 0.06, TL.y + 0.04), Vector3(sx, KATTO - 0.22, TL.y - 0.31), 0.025, 0.02, musta)
	# Ilmanohjain katolla ja sen kylkilevyt, ilmanottokotelo hytin takana vasemmalla, äänitorvet ja kattovalot.
	V._bevel(parent, PackedVector2Array([Vector2(-7.05, KATTO - 0.02), Vector2(TAKA + 0.02, KATTO - 0.02), Vector2(TAKA + 0.02, 3.86), Vector2(-5.95, 3.88),
		Vector2(-6.25, 3.78), Vector2(-6.6, 3.55)]), 1.06, 0.07, maali)
	_laatikko(parent, Vector3(0.3, 1.7, 0.24), Vector3(-0.98, 2.5, TAKA + 0.13), maali)
	for k in 9:
		_laatikko(parent, Vector3(0.012, 0.02, 0.18), Vector3(-1.134, 2.72 + k * 0.05, TAKA + 0.13), musta)
	for sx in [-1.0, 1.0]:
		V.part(parent, B.cyl(0.025, 0.05, 0.42, 14), Vector3(sx * 0.32, KATTO + 0.07, TL.y + 0.28), alu, Vector3(-PI / 2.0, 0, 0))
		V._bevel_box(parent, Vector3(0.1, 0.045, 0.06), Vector3(sx * 0.88, KATTO + 0.01, TL.y + 0.16), 0.015, Osat.valolasi(Osat.ORANSSI))


## Keula: tumma maski ja korin väriset säleet, ajovalot, puskuri sumuvaloineen, pyyhkimet ja kulmien ilmanohjaimet.
static func _keula(parent: Node3D, maali: Material, musta: Material, alu: Material) -> void:
	var z := FRONT
	V._bevel_box(parent, Vector3(2.2, 0.62, 0.05), Vector3(0, 1.45, z), 0.015, musta)
	for k in 4:
		V._bevel_box(parent, Vector3(2.16, 0.095, 0.06), Vector3(0, 1.23 + k * 0.148, z - 0.025), 0.02, maali)
	for sx in [-1.0, 1.0]:
		V._bevel_box(parent, Vector3(0.1, 0.72, 0.2), Vector3(sx * (SIDE - 0.02), 1.46, z + 0.07), 0.03, musta)  # kulman ilmanohjain
		# Ajovalo ja vilkku samassa mustassa kehyksessä maskin alla.
		V._bevel_box(parent, Vector3(0.56, 0.21, 0.04), Vector3(sx * 0.9, 1.0, z - 0.005), 0.012, musta)
		Osat.umpio(parent, Vector3(sx * 0.82, 1.0, z - 0.027), Vector2(0.34, 0.165))
		Osat.kehys(parent, Vector3(sx * 0.82, 1.0, z - 0.022), Vector2(0.34, 0.165), 0.01, 0.024, alu)
		_laatikko(parent, Vector3(0.13, 0.165, 0.03), Vector3(sx * 1.075, 1.0, z - 0.02), Osat.valolasi(Osat.ORANSSI))
		V._bevel_box(parent, Vector3(0.24, 0.13, 0.03), Vector3(sx * 0.82, 0.66, z - 0.16), 0.01, musta)
		Osat.umpio(parent, Vector3(sx * 0.82, 0.66, z - 0.177), Vector2(0.2, 0.095))
	_laatikko(parent, Vector3(0.5, 0.1, 0.02), Vector3(0, 1.0, z - 0.012), musta)
	V._bevel_box(parent, Vector3(SIDE * 2.0 + 0.02, 0.42, 0.34), Vector3(0, 0.64, z + 0.01), 0.06, maali)  # puskuri
	_laatikko(parent, Vector3(0.62, 0.12, 0.02), Vector3(0, 0.7, z - 0.158), musta)
	_laatikko(parent, Vector3(SIDE * 2.0 - 0.12, 0.06, 0.2), Vector3(0, 0.41, z + 0.06), musta)  # helmalista
	_laatikko(parent, Vector3(1.9, 0.025, 0.03), Vector3(0, VYO - 0.08, z - 0.004), musta)  # raitisilma-aukko
	for sx in [-0.62, 0.05, 0.72]:  # kolme pyyhintä: varsi ja sulka lasin alareunassa
		var a := Vector3(sx + 0.24, VYO - 0.02, TL.x - 0.025)
		var b := Vector3(sx - 0.3, VYO + 0.13, TL.x + 0.015)
		_tanko(parent, a, a.lerp(b, 0.55), 0.009, musta)
		_tanko(parent, a.lerp(b, 0.05) + Vector3(0, 0.03, 0), b + Vector3(0, 0.02, 0), 0.007, musta)


## Veturin runko: kiskot, tankki, akku- ja paineilmakotelo, vetopöytä, takalokasuojat, valot ja roiskeläpät.
static func _alusta(parent: Node3D, musta: Material, alu: Material, kumi: Material, veto: bool) -> void:
	var runko := V._mat("rekkarunko", Color(0.13, 0.13, 0.14), 0.3, 0.7)
	for sx in [-1.0, 1.0]:
		V._bevel_box(parent, Vector3(0.09, 0.27, 5.0), Vector3(sx * 0.42, 0.93, -5.25), 0.015, runko)
	for z: float in ([ETU, VETO] if veto else [ETU]):
		V.part(parent, B.cyl(0.07, 0.07, 1.7, 10), Vector3(0, R, z), runko, Vector3(0, 0, PI / 2.0))
	V.part(parent, B.cyl(0.05, 0.05, 2.0, 10), Vector3(0, 0.72, -5.2), runko, Vector3(PI / 2.0, 0, 0))  # kardaani
	# Alumiininen polttoainetankki vasemmalla ja akkukotelo oikealla, molemmissa pannat.
	V._bevel(parent, PackedVector2Array([Vector2(-5.72, 0.42), Vector2(-4.82, 0.42), Vector2(-4.82, 1.0), Vector2(-5.72, 1.0)]), 0.3, 0.09, alu, Vector3(-0.88, 0, 0))
	V.part(parent, B.cyl(0.06, 0.06, 0.04, 16), Vector3(-0.98, 1.02, -5.55), musta)
	V._bevel_box(parent, Vector3(0.56, 0.5, 0.6), Vector3(0.9, 0.72, -5.45), 0.03, musta)
	V.part(parent, B.cyl(0.13, 0.13, 0.7, 16), Vector3(0.78, 0.62, -4.88), runko, Vector3(0, 0, PI / 2.0))
	for z: float in [-5.5, -5.04]:
		_laatikko(parent, Vector3(0.615, 0.6, 0.035), Vector3(-0.88, 0.71, z), musta)
	if not veto:
		return
	V.part(parent, B.sphere(0.2, 14), Vector3(0, R, VETO), runko)  # perä
	V._bevel_box(parent, Vector3(0.9, 0.06, 1.0), Vector3(0, 1.13, VETO - 0.1), 0.02, runko)  # vetopöytä perävaunun alla
	for sx in [-1.0, 1.0]:
		Osat.kaaripelti(parent, sx * 0.98, 0.44, R + 0.08, 0.02, R, VETO, deg_to_rad(18.0), deg_to_rad(162.0), musta)
		_laatikko(parent, Vector3(0.46, 0.42, 0.02), Vector3(sx * 0.98, 0.5, VETO + 0.74), kumi)
		_laatikko(parent, Vector3(0.3, 0.11, 0.05), Vector3(sx * 0.72, 0.9, -2.72), Osat.valolasi(Osat.PUNAINEN))


## Perävaunu: valkoinen umpikori alumiinilistoin, runko, seisontatuet, alleajosuojat, sivuvalot, takaovet lukkotankoineen ja valopalkki.
static func _vaunu(parent: Node3D, maali: Material, musta: Material, alu: Material, kumi: Material) -> void:
	var valk := Osat.maali(Color(0.90, 0.90, 0.87), "rekka", TELI[0], R, TELI[1])
	var runko := V._mat("rekkarunko", Color(0.13, 0.13, 0.14), 0.3, 0.7)
	var pit := VAUNU.y - VAUNU.x
	var kz := (VAUNU.x + VAUNU.y) / 2.0
	V._bevel_box(parent, Vector3(2.55, KORKEUS - LAVA, pit), Vector3(0, (KORKEUS + LAVA) / 2.0, kz), 0.05, valk)
	for sx in [-1.0, 1.0]:
		V._bevel_box(parent, Vector3(0.05, 0.14, pit + 0.01), Vector3(sx * 1.262, LAVA + 0.06, kz), 0.012, alu)
		V._bevel_box(parent, Vector3(0.05, 0.1, pit + 0.01), Vector3(sx * 1.262, KORKEUS - 0.05, kz), 0.012, alu)
		for z: float in [VAUNU.x + 0.02, VAUNU.y - 0.02]:
			V._bevel_box(parent, Vector3(0.07, KORKEUS - LAVA, 0.07), Vector3(sx * 1.256, (KORKEUS + LAVA) / 2.0, z), 0.02, alu)
		_laatikko(parent, Vector3(0.012, 0.09, pit - 0.1), Vector3(sx * 1.279, LAVA + 0.22, kz), maali)  # korin värinen raita
		var n := 10
		for k in range(1, n):  # levyjen saumat ja sivuvalot
			var z := lerpf(VAUNU.x, VAUNU.y, float(k) / n)
			_laatikko(parent, Vector3(0.006, KORKEUS - LAVA - 0.24, 0.012), Vector3(sx * 1.276, (KORKEUS + LAVA) / 2.0 + 0.01, z), V._mat("rekkasauma", Color(0.62, 0.62, 0.6), 0.1, 0.6))
			if k % 3 == 0:
				_laatikko(parent, Vector3(0.02, 0.05, 0.11), Vector3(sx * 1.29, LAVA + 0.06, z), Osat.valolasi(Osat.ORANSSI))
		V._bevel_box(parent, Vector3(0.1, 0.24, pit - 2.2), Vector3(sx * 0.48, LAVA - 0.13, kz + 0.9), 0.015, runko)  # runkopalkki
		# Seisontatuet ja alleajosuoja.
		V._bevel_box(parent, Vector3(0.13, 0.62, 0.13), Vector3(sx * 0.72, 0.82, -1.95), 0.015, runko)
		_laatikko(parent, Vector3(0.24, 0.03, 0.26), Vector3(sx * 0.72, 0.5, -1.95), runko)
		for y: float in [0.56, 0.86]:
			V._bevel_box(parent, Vector3(0.03, 0.11, 4.9), Vector3(sx * 1.2, y, 1.35), 0.01, alu)
		for z: float in [-0.9, 1.35, 3.6]:
			_laatikko(parent, Vector3(0.05, 0.72, 0.07), Vector3(sx * 1.17, 0.85, z), runko)
		for z: float in TELI:
			Osat.kaaripelti(parent, sx * 0.98, 0.44, R + 0.08, 0.02, R, z, deg_to_rad(18.0), deg_to_rad(162.0), musta)
		_laatikko(parent, Vector3(0.46, 0.5, 0.02), Vector3(sx * 0.98, 0.52, TELI[1] + 0.68), kumi)
	for z: float in TELI:
		V.part(parent, B.cyl(0.08, 0.08, 1.7, 10), Vector3(0, R, z), runko, Vector3(0, 0, PI / 2.0))
		for sx in [-1.0, 1.0]:
			V.slab(parent, Vector3(sx * 0.5, 0.72, z - 0.45), Vector3(sx * 0.5, 0.66, z + 0.3), 0.08, 0.05, runko)
	_laatikko(parent, Vector3(0.9, 0.04, 0.1), Vector3(0, 0.98, -1.95), runko)
	V._bevel_box(parent, Vector3(1.0, 0.36, 0.8), Vector3(0, 0.82, 2.4), 0.03, runko)  # kuormalavakotelo
	# Takaovet: keskisauma, neljä lukkotankoa kahvoineen, saranat ja kumitiivisteet.
	var tz := VAUNU.y + 0.004
	_laatikko(parent, Vector3(0.014, KORKEUS - LAVA - 0.2, 0.012), Vector3(0, (KORKEUS + LAVA) / 2.0, tz), musta)
	for y: float in [LAVA + 0.12, KORKEUS - 0.1]:
		_laatikko(parent, Vector3(2.44, 0.014, 0.012), Vector3(0, y, tz), musta)
	for sx in [-1.0, 1.0]:
		for tx: float in [0.28, 0.82]:
			V.part(parent, B.cyl(0.017, 0.017, KORKEUS - LAVA - 0.2, 10), Vector3(sx * tx, (KORKEUS + LAVA) / 2.0, tz + 0.035), alu)
			for y: float in [LAVA + 0.2, 2.1, 3.1, KORKEUS - 0.2]:
				_laatikko(parent, Vector3(0.09, 0.05, 0.05), Vector3(sx * tx, y, tz + 0.02), alu)
			_laatikko(parent, Vector3(0.34, 0.035, 0.018), Vector3(sx * (tx + 0.13), 1.72, tz + 0.05), alu)
		for y: float in [1.5, 2.25, 3.0, 3.72]:
			_laatikko(parent, Vector3(0.16, 0.06, 0.03), Vector3(sx * 1.17, y, tz + 0.01), alu)
		# Takavalopalkin valoryhmä: punainen, vilkku ja peruutusvalo, sekä punainen heijastinkolmio.
		V._bevel_box(parent, Vector3(0.52, 0.15, 0.06), Vector3(sx * 0.92, 0.98, tz - 0.01), 0.012, musta)
		_laatikko(parent, Vector3(0.19, 0.11, 0.03), Vector3(sx * 1.06, 0.98, tz + 0.025), Osat.valolasi(Osat.PUNAINEN))
		_laatikko(parent, Vector3(0.13, 0.11, 0.03), Vector3(sx * 0.89, 0.98, tz + 0.025), Osat.valolasi(Osat.ORANSSI))
		_laatikko(parent, Vector3(0.1, 0.11, 0.03), Vector3(sx * 0.765, 0.98, tz + 0.025), Osat.valolasi(Osat.KIRKAS))
		_laatikko(parent, Vector3(0.09, 0.05, 0.03), Vector3(sx * 1.12, KORKEUS - 0.05, tz + 0.01), Osat.valolasi(Osat.PUNAINEN))
		_laatikko(parent, Vector3(0.07, 0.5, 0.05), Vector3(sx * 0.55, 0.8, tz - 0.12), runko)
	V._bevel_box(parent, Vector3(2.4, 0.13, 0.09), Vector3(0, 0.58, tz - 0.1), 0.015, alu)  # alleajosuoja takana
	_laatikko(parent, Vector3(2.3, 0.16, 0.05), Vector3(0, 0.98, tz - 0.04), runko)


## Pyöreä tanko pisteestä a pisteeseen b.
static func _tanko(parent: Node3D, a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD).normalized()
	var mi := V.part(parent, B.cyl(r, r, a.distance_to(b), 8), Vector3.ZERO, mat)
	mi.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2.0)


static func _laatikko(parent: Node3D, koko: Vector3, paikka: Vector3, mat: Material) -> MeshInstance3D:
	return V.part(parent, B.boxm(koko), paikka, mat)
