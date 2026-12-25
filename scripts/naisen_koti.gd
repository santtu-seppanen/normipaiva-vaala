extends RefCounted
## Naisen kodin (Vaala) keittiö sekä kuisti ja eteinen kolmiomittauksen kohtauksiin (kolmio_kohtaus.gd _build_kitchen ja
## _build_porch). Täällä on vain lavastus: huone, kalusteet ja kattaus. Hahmot, kamerat, valot, ovilehden liike, lahjat ja
## lettu ovat kohtauksen koodissa, ja sieltä annetaan mitat, joiden varaan ne on laskettu (keittiön liinan pinta, kuistin
## lahjapöydän pinta ja oven sarana).
## Sama koti kuin olohuoneessa: vanha punamullattu puutalo, sisältä remontoitu 80–90-luvun vaihteessa. Yhteistä ovat
## valkoiset listat ja peiliovet, kukkaboordi katonrajassa, lakattu lautalattia ja hunajanvärinen mänty.
## Esikuvat: Commons "19th century Pajukukkula (Sälgkulla) croft house in Sipoo, Finland 1997 (JOKASEK3C03E-7)" (Seppo
## Konstig, JOKA Journalistinen kuva-arkisto, CC BY 4.0: tupakeittiön valkoinen lautakatto, ikkuna työtason yllä,
## astiahyllyt ja riippuvalaisin pöydän yllä) ja MTV Uutisten juttu "Rivitalokeittiön muutos" (80-luvun alun keittiö
## ennen remonttia: nuppiovet, valkoinen kaakeli välitilassa, sinivalkoinen ruutukappa ja liesikupu).
## Koordinaatit kuten kohtauksessa: keittiössä pöytä z = 0,75 ja kamera +Z:ssa, ikkunaseinä takana (-Z). Kuistilla
## julkisivun pinta z = 0 ja piha +Z:ssa, kynnys y = 0,5, eteinen oven takana (-Z).

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Ravintola := preload("res://scripts/ravintola.gd")
const Gifts := preload("res://scripts/kolmio_lahjat_mallit.gd")

const VALKO := Color(0.93, 0.92, 0.88)  # maalatut listat, ovet ja ikkunanpuitteet (sama kuin olohuoneessa)
const MANTY := Color(0.6, 0.44, 0.27)  # hunajamänty
const MESSINKI := Color(0.78, 0.6, 0.28)
const SEINA := Color(0.42, 0.48, 0.58)  # kodin siniharmaa (boordin pohja kuten olohuoneessa)
const LATTIA := Color(0.5, 0.38, 0.27)
const PUNAMULTA := Color(0.55, 0.3, 0.24)
const SININEN := Color(0.3, 0.45, 0.7)  # keittiön ruutukankaat ja astioiden raita
const ST := 0.14  # seinän paksuus (sama kuin S.T: S.ikkuna ja S.ovi sopivat aukkoon)

# --- Keittiön mitat ---
const KX := 2.7  # huoneen puolileveys
const KZ0 := -1.55  # ikkunaseinän sisäpinta
const KZ1 := 3.6  # kameran takana olevan seinän sisäpinta
const KH := 2.6
const IK := Vector2(1.7, 1.2)  # ikkuna-aukko
const IK_Y := 1.0  # aukon alareuna työtason yllä
const KOVI_Z := -0.4  # eteisen ovi oikealla seinällä (aukon keskikohta)
const KOVI := Vector2(0.9, 2.06)
const TASO_Y := 0.9  # työtason yläpinta
const SYV := 0.6  # alakaappien syvyys
const YLA_Y0 := 1.45  # yläkaappien alareuna
const YLA_Y1 := 2.15
const YLA_SYV := 0.32

# --- Kuistin ja eteisen mitat ---
const TALO_X := 4.0  # julkisivun puolileveys
const TALO_H := 3.6  # räystään korkeus
const TALO_Z := -6.0  # talon takaseinä
const SOKKELI := 0.5
const UOVI_X := 0.55  # ulko-oven aukon puolileveys
const UOVI_Y := 2.6  # aukon yläreuna
const IKK_X := 2.3  # julkisivun ikkunoiden keskikohta (±)
const IKK_Y := 1.75
const IKK_AUKKO := Vector2(1.2, 1.15)
const RIMA := 0.14  # peiterimojen väli (= lautojen leveys varjostimessa)
const ASKEL_H := 0.167  # portaiden nousu ja etenemä (kuten ennen)
const ASKEL_Z := 0.36
const PORRAS_X := 0.9  # portaiden puolileveys
const EX0 := -0.75  # eteinen: vasen seinä (auki oleva ovilehti jää sitä vasten)
const EX1 := 1.45
const EZ0 := -2.75  # eteisen takaseinä
const EZ1 := -0.15  # julkisivuseinän sisäpinta
const EH := 2.5
const E_LATTIA := 0.518  # eteisen lattian pinta (ovilehden alareuna 0,52)


# --- Apurit ---------------------------------------------------------------------------------------------------------

static func _laat(p: Node3D, a: Vector3, b: Vector3, mat: Material) -> MeshInstance3D:
	return S.laatikko(p, (b - a).abs(), (a + b) / 2.0, mat)


## Kuvioitu pinta nurkasta nurkkaan: varjostimen ofs = paikka (+ siirto), joten kuvio jatkuu palasta toiseen.
static func _pala(p: Node3D, a: Vector3, b: Vector3, mat: ShaderMaterial, siirto := Vector3.ZERO) -> MeshInstance3D:
	var m := mat.duplicate() as ShaderMaterial
	m.set_shader_parameter("ofs", (a + b) / 2.0 + siirto)
	return S.laatikko(p, (b - a).abs(), (a + b) / 2.0, m)


## Seinälevy nurkasta nurkkaan ilman törmäyskappaleita (lavastuksen maailmassa ei ole fysiikkaa). aukot = [[u0, u1, y0, y1], ...]
## levyn pitkää akselia (x tai z) pitkin; aukot eivät saa limittyä.
static func _seina(p: Node3D, a: Vector3, b: Vector3, mat: ShaderMaterial, aukot := []) -> void:
	var lo := Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z))
	var hi := Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z))
	var pitka := 0 if hi.x - lo.x >= hi.z - lo.z else 2
	var js: Array = aukot.duplicate()
	js.sort_custom(func(m: Array, n: Array) -> bool: return m[0] < n[0])
	var osa := func(u0: float, u1: float, y0: float, y1: float) -> void:
		if u1 - u0 < 0.002 or y1 - y0 < 0.002:
			return
		var q0 := lo
		var q1 := hi
		q0[pitka] = u0
		q1[pitka] = u1
		q0.y = y0
		q1.y = y1
		_pala(p, q0, q1, mat)
	var u: float = lo[pitka]
	for w: Array in js:
		var w0: float = w[0]
		var w1: float = w[1]
		osa.call(u, w0, lo.y, hi.y)
		osa.call(w0, w1, lo.y, float(w[2]))
		osa.call(w0, w1, float(w[3]), hi.y)
		u = w1
	osa.call(u, float(hi[pitka]), lo.y, hi.y)


## Nauha suorakaiteen muotoisen huoneen seiniä pitkin (jalkalista, boordi, kattolista): korkeus y0..y1, ulkonema syv.
## aukot = {"taka" | "etu": [[x0, x1], ...], "vasen" | "oikea": [[z0, z1], ...]} jätetään auki (ovet, kaapit).
static func _keha(p: Node3D, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, syv: float, mat: Material, aukot := {},
		siirto := Vector3.ZERO) -> void:
	for sivu: String in ["taka", "etu", "vasen", "oikea"]:
		var pitkin_x := sivu == "taka" or sivu == "etu"
		var loppu := x1 if pitkin_x else z1
		var js: Array = (aukot.get(sivu, []) as Array).duplicate()
		js.sort_custom(func(m: Array, n: Array) -> bool: return m[0] < n[0])
		js.append([loppu, loppu])
		var u := x0 if pitkin_x else z0
		for w: Array in js:
			var w0: float = w[0]
			if w0 - u > 0.01:
				var a := Vector3(u, y0, z0)
				var b := Vector3(w0, y1, z0 + syv)
				match sivu:
					"etu":
						a = Vector3(u, y0, z1 - syv)
						b = Vector3(w0, y1, z1)
					"vasen":
						a = Vector3(x0, y0, u)
						b = Vector3(x0 + syv, y1, w0)
					"oikea":
						a = Vector3(x1 - syv, y0, u)
						b = Vector3(x1, y1, w0)
				if mat is ShaderMaterial:
					_pala(p, a, b, mat as ShaderMaterial, siirto)
				else:
					_laat(p, a, b, mat)
			u = float(w[1])


## Kodin boordi katonrajassa (sama kuin olohuoneessa): kukkanauha 15 cm, roosat raidat ylä- ja alareunassa ja valkoinen
## kattolista. Kukkarivi alkaa nauhan alareunasta (siirto), oli katon korkeus mikä tahansa.
static func _boordi(p: Node3D, x0: float, x1: float, z0: float, z1: float, katto: float, aukot := {}) -> void:
	var b0 := katto - 0.2
	var kuvio := K.tapetti(SEINA.darkened(0.25), Color(0.86, 0.6, 0.58), Color(0.5, 0.62, 0.48), 1, 0.16, 0.0)
	var siirto := Vector3(0, ceilf(b0 / 0.16 - 0.001) * 0.16 - b0, 0)
	_keha(p, x0, x1, z0, z1, b0, b0 + 0.15, 0.006, kuvio, aukot, siirto)
	var roosa := B.mat(Color(0.78, 0.5, 0.5))
	_keha(p, x0, x1, z0, z1, b0 - 0.012, b0, 0.008, roosa, aukot)
	_keha(p, x0, x1, z0, z1, b0 + 0.15, b0 + 0.162, 0.008, roosa, aukot)
	_keha(p, x0, x1, z0, z1, katto - 0.035, katto, 0.03, K.emali(VALKO), aukot)


## Posliinimateriaali pistevärein (astiat samassa verkossa).
static func _posliini() -> StandardMaterial3D:
	var m := B.vcol_srgb_mat().duplicate() as StandardMaterial3D
	m.roughness = 0.22
	return m


static func _varjoton(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_varjoton(c)


static func _pehmea(n: Node) -> void:
	if n is MeshInstance3D:
		n.set_meta("pehmea", true)
	for c in n.get_children():
		_pehmea(c)


# --- Keittiö --------------------------------------------------------------------------------------------------------

## Tupakeittiö aamulla. liina = pöytäliinan yläpinnan keskikohta (kohtauksen pöytä: kansi 2,6 x 0,9, kupit ja lettupino
## samoilla paikoilla kuin ennen). Hahmot seisovat pöydän takana z -0,1 ja kaappirivi on heidän takanaan ikkunaseinällä.
static func keittio(juuri: Node3D, liina: Vector3) -> Node3D:
	var h := Node3D.new()
	h.name = "Keittio"
	juuri.add_child(h)
	var ruutu := K.kangas(Color(0.95, 0.95, 0.93), 2, SININEN, Color.WHITE, 0.035)
	_keittion_kuori(h, ruutu)
	_kaapit(h)
	_tason_tavarat(h)
	_poyta(h, liina)
	_kattaus(h, liina)
	_kalusteet(h, ruutu)
	S.yhdista(h)
	return h


static func _keittion_kuori(h: Node3D, ruutu: Material) -> void:
	# Puolipaneeli (valkoinen helmipaneeli 0,96 m) ja sen yllä vaalea pikkukukkatapetti, kodin boordi katonrajassa.
	var tap := K.tapetti(Color(0.8, 0.84, 0.86), Color(0.96, 0.96, 0.93), Color(0.52, 0.64, 0.6), 1, 0.14, 0.03, 0.96, Color(0.9, 0.9, 0.86))
	_pala(h, Vector3(-KX - ST, -0.1, KZ0 - ST), Vector3(KX + ST, 0, KZ1 + ST), K.lattia(6, LATTIA.darkened(0.12), LATTIA.lightened(0.15), 0.14))
	_pala(h, Vector3(-KX - ST, KH, KZ0 - ST), Vector3(KX + ST, KH + 0.1, KZ1 + ST), K.lattia(6, Color(0.88, 0.87, 0.82), Color(0.94, 0.93, 0.89), 0.12))
	var ik2_y := 0.875  # toinen ikkuna patterin yllä (kuten olohuoneessa)
	_seina(h, Vector3(-KX - ST, 0, KZ0 - ST), Vector3(KX + ST, KH, KZ0), tap, [[-IK.x / 2.0, IK.x / 2.0, IK_Y, IK_Y + IK.y]])
	_seina(h, Vector3(-KX - ST, 0, KZ1), Vector3(KX + ST, KH, KZ1 + ST), tap, [[-IK.x / 2.0, IK.x / 2.0, ik2_y, ik2_y + IK.y]])
	_seina(h, Vector3(-KX - ST, 0, KZ0), Vector3(-KX, KH, KZ1), tap)
	_seina(h, Vector3(KX, 0, KZ0), Vector3(KX + ST, KH, KZ1), tap, [[KOVI_Z - KOVI.x / 2.0, KOVI_Z + KOVI.x / 2.0, 0.0, KOVI.y]])
	var valko := K.emali(VALKO)
	var ovi := [[KOVI_Z - KOVI.x / 2.0 - 0.08, KOVI_Z + KOVI.x / 2.0 + 0.08]]
	# Kaappirivi peittää ikkunaseinän ja nurkat (jääkaappi ja liesi), joten listat alkavat niiden edestä.
	var kaapit := {"taka": [[-KX, KX]], "vasen": [[KZ0, KZ0 + SYV + 0.02]], "oikea": [[KZ0, KZ0 + SYV + 0.08], ovi[0]]}
	_keha(h, -KX, KX, KZ0, KZ1, 0.0, 0.09, 0.016, valko, kaapit)
	_keha(h, -KX, KX, KZ0, KZ1, 0.955, 0.995, 0.022, valko, kaapit.merged({"etu": [[-IK.x / 2.0 - 0.07, IK.x / 2.0 + 0.07]]}, true))
	_boordi(h, -KX, KX, KZ0, KZ1, KH)
	_keittion_ikkuna(h, Vector3(0, IK_Y, KZ0), Vector3(0, 0, 1), ruutu, true)
	_keittion_ikkuna(h, Vector3(0, ik2_y, KZ1), Vector3(0, 0, -1), ruutu, false)
	S.aseta(h, K.patteri(1.5), Vector3(0, 0.1, KZ1), Vector3(0, 0, -1))
	S.aseta(h, S.ovi(KOVI.x, KOVI.y, 1, VALKO, VALKO), Vector3(KX, 0, KOVI_Z), Vector3(-1, 0, 0))
	S.aseta(h, S.sahko(1), Vector3(KX, 1.1, KOVI_Z + KOVI.x / 2.0 + 0.2), Vector3(-1, 0, 0))
	S.aseta(h, S.sahko(0), Vector3(-KX, 0.25, 0.3), Vector3(1, 0, 0))


## Ikkuna verhoineen: valkoiset puitteet, kapea ikkunalauta (leveä jäisi hanan tielle), ruutukankaiset sivuverhot ja kappa
## valkoisen verholaudan alla. yrtit = ruukut ikkunalaudalle.
static func _keittion_ikkuna(h: Node3D, pos: Vector3, etu: Vector3, kangas: Material, yrtit: bool) -> void:
	var ik := S.ikkuna(IK.x, IK.y, 2, 1, Color(0.95, 0.94, 0.9), {"lauta": false})
	S.aseta(h, ik, pos, etu)
	var pr: Array = ik.get_meta("taivas")
	(pr[0] as StandardMaterial3D).albedo_color = Color(0.76, 0.87, 1.0)  # kirkas aamutaivas
	S.puu(ik, Vector3(IK.x + 0.14, 0.026, 0.15), Vector3(0, -0.013, 0.045), VALKO)
	var v := S.verhot(IK.x, IK.y, kangas, -0.05, 0.3, VALKO)
	S.aseta(h, v, pos, etu)
	var kappa := MeshInstance3D.new()
	kappa.name = "Kappa"
	kappa.mesh = S._laskokset(IK.x + 0.36, 0.3)  # alareunastaan ±1,07: mahtuu yläkaappien (x ±1,1) väliin
	kappa.material_override = kangas
	kappa.position = Vector3(0, IK.y + 0.1, 0.13)
	v.add_child(kappa)
	S.laatikko(v, Vector3(IK.x + 0.5, 0.025, 0.17), Vector3(0, IK.y + 0.15, 0.085), K.emali(VALKO))
	if yrtit:
		# Pelargonia ja yrttiruukut ikkunalaudalla (hana on x -0,55, joten ruukut sen oikealla puolella).
		var x := -0.18
		for kukkii: bool in [true, false, false]:
			var k := K.kasvi(kukkii)
			k.position = Vector3(x, 0.0, 0.05)
			k.scale = Vector3.ONE * (1.0 if kukkii else 0.85)
			ik.add_child(k)
			x += 0.38


## Kaappirivi ikkunaseinällä vasemmalta: jääkaappikomero, laatikosto ja kaappi, tiskipöytä ikkunan alla, kaappi ja liesi
## nurkassa. Yläkaapit ikkunan molemmin puolin ja liesikupu. Mäntyiset kehysovet ja posliininupit, harmaankirjava
## laminaattitaso männynvärisellä reunalistalla, välitilassa valkoinen kaakeli ja sininen koristerivi.
static func _kaapit(h: Node3D) -> void:
	var zf := KZ0 + SYV  # etulevyjen pinta
	# Välitilan kaakelit (10 cm) seinän pinnassa, ikkunan alla kapea kaista työtason ja ikkunalaudan välissä.
	var kaakeli := K.tapetti(Color(0.94, 0.94, 0.91), Color.WHITE, Color(0.7, 0.7, 0.68), 7, 0.1, 0.0)
	var koriste := K.tapetti(Color(0.94, 0.94, 0.91), SININEN, Color(0.94, 0.94, 0.91), 4, 0.1, 0.0)
	for r: Array in [[-2.1, -IK.x / 2.0 - 0.07, YLA_Y0], [IK.x / 2.0 + 0.07, 2.08, YLA_Y0], [2.08, KX, 1.56]]:
		_pala(h, Vector3(r[0], TASO_Y, KZ0), Vector3(r[1], r[2], KZ0 + 0.008), kaakeli)
		_pala(h, Vector3(r[0], 1.2, KZ0 + 0.008), Vector3(r[1], 1.3, KZ0 + 0.0095), koriste)
	_pala(h, Vector3(-IK.x / 2.0 - 0.07, TASO_Y, KZ0), Vector3(IK.x / 2.0 + 0.07, IK_Y - 0.026, KZ0 + 0.008), kaakeli)
	_pala(h, Vector3(KX - 0.008, TASO_Y, KZ0), Vector3(KX, 1.56, zf + 0.08), kaakeli)
	_pala(h, Vector3(KX - 0.0095, 1.2, KZ0), Vector3(KX - 0.008, 1.3, zf + 0.08), koriste)

	# Jääkaappikomero x -2,7..-2,1: sivulevyt, 80-luvun jääkaappi ja yläkomero.
	var runko := MANTY.darkened(0.15)
	for x: float in [-KX + 0.009, -2.109]:
		S.puu(h, Vector3(0.018, YLA_Y1, SYV), Vector3(x, YLA_Y1 / 2.0, KZ0 + SYV / 2.0), runko)
	S.puu(h, Vector3(0.564, YLA_Y1 - 1.46, SYV - 0.02), Vector3(-2.4, (YLA_Y1 + 1.46) / 2.0, KZ0 + (SYV - 0.02) / 2.0), runko)
	_etulevy(h, Vector3(-2.4, (YLA_Y1 + 1.46) / 2.0, zf - 0.02), Vector2(0.564, YLA_Y1 - 1.46), Vector2(0.2, -0.26))
	S.aseta(h, K.jaakaappi(Color(0.93, 0.91, 0.84), false), Vector3(-2.4, 0, KZ0 + 0.305), Vector3(0, 0, 1))

	# Alakaapit. Tiskipöydän kohdalla runko on matala (altaan alla).
	_alakaappi(h, -2.1, -0.95, [[0.45, "laatikot"], [0.35, "ovi_o"], [0.35, "ovi_v"]], TASO_Y - 0.035)
	_alakaappi(h, -0.95, 0.95, [[0.475, "ovi_o"], [0.475, "ovi_v"], [0.475, "ovi_o"], [0.475, "ovi_v"]], 0.72)
	_alakaappi(h, 0.95, 2.08, [[0.45, "ovi_o"], [0.45, "ovi_v"], [0.23, "laatikot"]], TASO_Y - 0.035)
	var laminaatti := K.lattia(0, Color(0.74, 0.72, 0.66), Color(0.84, 0.82, 0.76), 10.0)
	for r: Array in [[-2.1, -0.95], [0.95, 2.08]]:
		_pala(h, Vector3(r[0], TASO_Y - 0.035, KZ0), Vector3(r[1], TASO_Y, zf + 0.02), laminaatti, Vector3(3.37, 0, 3.37))
		S.puu(h, Vector3(float(r[1]) - float(r[0]), 0.038, 0.012), Vector3((float(r[0]) + float(r[1])) / 2.0, TASO_Y - 0.019, zf + 0.026), MANTY)
	_tiskipoyta(h, -0.95, 0.95)
	_liesi(h, 2.38)

	# Yläkaapit ikkunan molemmin puolin ja kupukaappi lieden yllä.
	_ylakaappi(h, -2.1, -1.1, 2, YLA_Y0)
	_ylakaappi(h, 1.1, 2.08, 2, YLA_Y0)
	_ylakaappi(h, 2.08, 2.68, 1, 1.66)
	# Liesikupu: valkoinen runko, ruskea etulista, kytkimet, rasvasuodatin ja lampun lasi alla.
	var em := K.emali(Color(0.94, 0.93, 0.89))
	_laat(h, Vector3(2.08, 1.56, KZ0), Vector3(2.68, 1.66, KZ0 + 0.5), em)
	_laat(h, Vector3(2.08, 1.565, KZ0 + 0.5), Vector3(2.68, 1.655, KZ0 + 0.515), K.emali(Color(0.42, 0.27, 0.15)))
	for i in 2:
		_laat(h, Vector3(2.5 + i * 0.07, 1.595, KZ0 + 0.515), Vector3(2.54 + i * 0.07, 1.625, KZ0 + 0.522), K.emali(Color(0.9, 0.89, 0.85)))
	_laat(h, Vector3(2.13, 1.554, KZ0 + 0.06), Vector3(2.5, 1.56, KZ0 + 0.44), B.mat(Color(0.55, 0.56, 0.56)))
	_laat(h, Vector3(2.53, 1.554, KZ0 + 0.16), Vector3(2.64, 1.56, KZ0 + 0.34), K.emali(Color(0.97, 0.95, 0.85)))


## Mäntyinen kehysovi tai laatikon etulevy kaapin etupintaan (levyn takapinta z = c.z, etu +Z): levy, ura ja kohopeili.
## nuppi = posliininupin paikka levyn keskeltä (Vector2.INF = ei nuppia).
static func _etulevy(p: Node3D, c: Vector3, koko: Vector2, nuppi: Vector2) -> void:
	S.puu(p, Vector3(koko.x - 0.006, koko.y - 0.006, 0.018), c + Vector3(0, 0, 0.009), MANTY)
	S.laatikko(p, Vector3(koko.x - 0.1, koko.y - 0.1, 0.002), c + Vector3(0, 0, 0.019), B.mat(MANTY.darkened(0.5)))
	S.puu(p, Vector3(koko.x - 0.116, koko.y - 0.116, 0.005), c + Vector3(0, 0, 0.0205), MANTY.lightened(0.05))
	if nuppi != Vector2.INF:
		var np := c + Vector3(nuppi.x, nuppi.y, 0.018)
		var pos := K.emali(Color(0.95, 0.94, 0.9))
		S.osa(p, B.cyl(0.006, 0.009, 0.014, 10), np + Vector3(0, 0, 0.007), pos, Vector3(90, 0, 0))
		S.osa(p, B.sphere(0.015, 12), np + Vector3(0, 0, 0.021), pos)


## Alakaappi x0..x1: runko (yläpinta runko_y), sokkeli ja etulevyt. jako = [[leveys, "ovi_v" | "ovi_o" | "laatikot"], ...]
## vasemmalta (ovi_v = nuppi vasemmassa reunassa).
static func _alakaappi(p: Node3D, x0: float, x1: float, jako: Array, runko_y: float) -> void:
	var zr := KZ0 + SYV - 0.02
	S.puu(p, Vector3(x1 - x0, runko_y - 0.1, SYV - 0.02), Vector3((x0 + x1) / 2.0, 0.1 + (runko_y - 0.1) / 2.0, KZ0 + (SYV - 0.02) / 2.0), MANTY.darkened(0.15))
	S.laatikko(p, Vector3(x1 - x0, 0.1, SYV - 0.08), Vector3((x0 + x1) / 2.0, 0.05, KZ0 + (SYV - 0.08) / 2.0), B.mat(Color(0.12, 0.1, 0.08)))
	var y0 := 0.1
	var y1 := TASO_Y - 0.035
	var x := x0
	for j: Array in jako:
		var w: float = j[0]
		var laji: String = j[1]
		var cx := x + w / 2.0
		if laji == "laatikot":
			var lh := (y1 - y0) / 4.0
			for k in 4:
				_etulevy(p, Vector3(cx, y0 + lh * (k + 0.5), zr), Vector2(w, lh), Vector2.ZERO)
		else:
			var sx := -1.0 if laji == "ovi_v" else 1.0
			_etulevy(p, Vector3(cx, (y0 + y1) / 2.0, zr), Vector2(w, y1 - y0), Vector2(sx * (w / 2.0 - 0.045), (y1 - y0) / 2.0 - 0.075))
		x += w


## Yläkaappi x0..x1 (y0..YLA_Y1): runko, ovet nupit alanurkissa ja kruunulista.
static func _ylakaappi(p: Node3D, x0: float, x1: float, ovia: int, y0: float) -> void:
	var zr := KZ0 + YLA_SYV - 0.02
	S.puu(p, Vector3(x1 - x0, YLA_Y1 - y0, YLA_SYV - 0.02), Vector3((x0 + x1) / 2.0, (y0 + YLA_Y1) / 2.0, KZ0 + (YLA_SYV - 0.02) / 2.0), MANTY.darkened(0.15))
	S.puu(p, Vector3(x1 - x0 + 0.02, 0.03, YLA_SYV + 0.02), Vector3((x0 + x1) / 2.0, YLA_Y1 + 0.015, KZ0 + (YLA_SYV + 0.02) / 2.0), MANTY)
	var w := (x1 - x0) / ovia
	for i in ovia:
		var sx := 1.0 if i % 2 == 0 else -1.0
		if ovia == 1:
			sx = -1.0
		_etulevy(p, Vector3(x0 + w * (i + 0.5), (y0 + YLA_Y1) / 2.0, zr), Vector2(w, YLA_Y1 - y0), Vector2(sx * (w / 2.0 - 0.045), -(YLA_Y1 - y0) / 2.0 + 0.075))


## Rosterinen tiskipöytä x0..x1: allas on oikea syvennys (taso on koottu altaan ympärille), valutustaso urineen, hana,
## tiskiharja ja astiateline lautasineen.
static func _tiskipoyta(h: Node3D, x0: float, x1: float) -> void:
	var ro := K.rosteri()
	var tumma := K.rosteri(Color(0.56, 0.57, 0.58))
	var zf := KZ0 + SYV + 0.02
	var y0 := TASO_Y - 0.035
	var ax0 := -0.8  # allas
	var ax1 := -0.3
	var az0 := KZ0 + 0.2
	var az1 := KZ0 + 0.54
	_laat(h, Vector3(x0, y0, KZ0), Vector3(x1, TASO_Y, az0), ro)
	_laat(h, Vector3(x0, y0, az1), Vector3(x1, TASO_Y, zf), ro)
	_laat(h, Vector3(x0, y0, az0), Vector3(ax0, TASO_Y, az1), ro)
	_laat(h, Vector3(ax1, y0, az0), Vector3(x1, TASO_Y, az1), ro)
	var pohja := TASO_Y - 0.16
	_laat(h, Vector3(ax0 - 0.006, pohja - 0.006, az0 - 0.006), Vector3(ax1 + 0.006, pohja, az1 + 0.006), tumma)
	_laat(h, Vector3(ax0 - 0.006, pohja, az0 - 0.006), Vector3(ax0, y0, az1 + 0.006), tumma)
	_laat(h, Vector3(ax1, pohja, az0 - 0.006), Vector3(ax1 + 0.006, y0, az1 + 0.006), tumma)
	_laat(h, Vector3(ax0, pohja, az0 - 0.006), Vector3(ax1, y0, az0), tumma)
	_laat(h, Vector3(ax0, pohja, az1), Vector3(ax1, y0, az1 + 0.006), tumma)
	S.osa(h, B.cyl(0.028, 0.028, 0.003, 16), Vector3((ax0 + ax1) / 2.0, pohja + 0.0015, (az0 + az1) / 2.0), B.mat(Color(0.1, 0.1, 0.1)))
	for i in 9:  # valutustason urat
		_laat(h, Vector3(-0.2 + i * 0.07, TASO_Y, az0 + 0.02), Vector3(-0.192 + i * 0.07, TASO_Y + 0.0025, az1 - 0.02), tumma)
	# Hana altaan takana: jalka, pystyputki, kaareva juoksuputki ja vipu.
	var hx := -0.55
	var hz := KZ0 + 0.16
	var kr := K.kromi()
	S.osa(h, B.cyl(0.02, 0.024, 0.045, 14), Vector3(hx, TASO_Y + 0.0225, hz), kr)
	K.putkiketju(h, [Vector3(hx, TASO_Y + 0.04, hz), Vector3(hx, TASO_Y + 0.27, hz), Vector3(hx, TASO_Y + 0.3, hz + 0.05), Vector3(hx, TASO_Y + 0.27, hz + 0.17),
		Vector3(hx, TASO_Y + 0.22, hz + 0.19)], 0.011, kr, 10)
	K.putki(h, Vector3(hx + 0.02, TASO_Y + 0.045, hz), Vector3(hx + 0.075, TASO_Y + 0.075, hz), 0.007, kr)
	# Tiskiaine (ei etikettiä) ja tiskiharja altaan takareunalla.
	S.osa(h, B.cyl(0.02, 0.03, 0.15, 12), Vector3(-0.36, TASO_Y + 0.075, KZ0 + 0.1), K.emali(Color(0.3, 0.62, 0.36)))
	S.osa(h, B.cyl(0.008, 0.012, 0.03, 8), Vector3(-0.36, TASO_Y + 0.165, KZ0 + 0.1), K.emali(Color(0.9, 0.9, 0.86)))
	S.puu(h, Vector3(0.2, 0.014, 0.014), Vector3(-0.72, TASO_Y + 0.012, KZ0 + 0.1), Color(0.72, 0.58, 0.38), Vector3(0, 18, 0))
	_laat(h, Vector3(-0.66, TASO_Y + 0.002, KZ0 + 0.045), Vector3(-0.6, TASO_Y + 0.04, KZ0 + 0.085), B.mat(Color(0.9, 0.88, 0.8)))
	# Astiateline valutustasolla: valkoinen lankakehikko, lautaset pystyssä ja kaksi lasia ylösalaisin.
	var e := S.Era.new()
	var tx := 0.45
	var tz := (az0 + az1) / 2.0
	var lanka := Color(0.93, 0.93, 0.9)
	for sz: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.5, 0.008, 0.008), Vector3(tx, TASO_Y + 0.02, tz + sz * 0.14), lanka)
		e.laatikko(Vector3(0.5, 0.008, 0.008), Vector3(tx, TASO_Y + 0.1, tz + sz * 0.14), lanka)
	for i in 9:
		var x := tx - 0.24 + i * 0.06
		e.laatikko(Vector3(0.006, 0.006, 0.28), Vector3(x, TASO_Y + 0.02, tz), lanka)
		for sz: float in [-1.0, 1.0]:
			e.laatikko(Vector3(0.006, 0.08, 0.006), Vector3(x, TASO_Y + 0.06, tz + sz * 0.14), lanka)
	for i in 5:
		var x := tx - 0.2 + i * 0.06
		e.lierio(0.1, 0.1, 0.008, Vector3(x, TASO_Y + 0.125, tz), Color(0.97, 0.96, 0.93), Vector3(0, 0, 83), 24)
		e.lierio(0.07, 0.07, 0.0085, Vector3(x, TASO_Y + 0.125, tz), SININEN.lerp(Color.WHITE, 0.8), Vector3(0, 0, 83), 24)
	e.valmis(h, "Astiateline", _posliini())
	for i in 2:
		S.osa(h, B.cyl(0.032, 0.036, 0.1, 14), Vector3(tx + 0.17, TASO_Y + 0.075, tz - 0.06 + i * 0.12), K.lasi(Color(0.85, 0.92, 0.95), 0.3))


## 80-luvun sähköliesi (keskikohta cx): valkoinen emali, musta keittotaso ja neljä valurautalevyä, vääntimet, uunin luukku
## tummalla lasilla ja kromikahvalla, alalaatikko. Kahvassa ruutupyyhe, takalevyllä sininen emalikattila.
static func _liesi(h: Node3D, cx: float) -> void:
	var em := K.emali(Color(0.94, 0.93, 0.89))
	var musta := K.emali(Color(0.1, 0.1, 0.1))
	var zf := KZ0 + SYV
	_laat(h, Vector3(cx - 0.3, 0.02, KZ0 + 0.02), Vector3(cx + 0.3, TASO_Y - 0.012, zf - 0.02), em)
	_laat(h, Vector3(cx - 0.3, TASO_Y - 0.012, KZ0 + 0.02), Vector3(cx + 0.3, TASO_Y, zf), musta)
	_laat(h, Vector3(cx - 0.3, TASO_Y, KZ0 + 0.02), Vector3(cx + 0.3, TASO_Y + 0.05, KZ0 + 0.04), em)  # takareunan roiskelista
	for l: Array in [[-0.14, 0.44, 0.075], [0.14, 0.44, 0.09], [-0.14, 0.18, 0.09], [0.14, 0.18, 0.075]]:
		var lp := Vector3(cx + float(l[0]), TASO_Y, KZ0 + float(l[1]))
		var r: float = l[2]
		S.osa(h, B.cyl(r + 0.01, r + 0.01, 0.006, 24), lp + Vector3(0, 0.003, 0), K.kromi())
		S.osa(h, B.cyl(r, r, 0.01, 24), lp + Vector3(0, 0.006, 0), K.emali(Color(0.2, 0.2, 0.21)))
		S.osa(h, B.cyl(r * 0.3, r * 0.3, 0.011, 16), lp + Vector3(0, 0.006, 0), K.emali(Color(0.13, 0.13, 0.14)))
	_laat(h, Vector3(cx - 0.3, TASO_Y - 0.1, zf - 0.02), Vector3(cx + 0.3, TASO_Y - 0.012, zf), em)  # väännintaulu
	for i in 5:
		S.osa(h, B.cyl(0.018, 0.02, 0.022, 14), Vector3(cx - 0.22 + i * 0.11, TASO_Y - 0.056, zf + 0.011), musta, Vector3(90, 0, 0))
		_laat(h, Vector3(cx - 0.222 + i * 0.11, TASO_Y - 0.05, zf + 0.022), Vector3(cx - 0.218 + i * 0.11, TASO_Y - 0.038, zf + 0.024), em)
	_laat(h, Vector3(cx - 0.28, 0.24, zf - 0.02), Vector3(cx + 0.28, TASO_Y - 0.11, zf + 0.008), em)  # uunin luukku
	_laat(h, Vector3(cx - 0.2, 0.36, zf + 0.008), Vector3(cx + 0.2, 0.62, zf + 0.011), K.lasi(Color(0.08, 0.06, 0.05), 0.92))
	K.putki(h, Vector3(cx - 0.23, 0.72, zf + 0.05), Vector3(cx + 0.23, 0.72, zf + 0.05), 0.01, K.kromi())
	for sx: float in [-1.0, 1.0]:
		_laat(h, Vector3(cx + sx * 0.21 - 0.01, 0.71, zf + 0.008), Vector3(cx + sx * 0.21 + 0.01, 0.73, zf + 0.05), K.kromi())
	_laat(h, Vector3(cx - 0.28, 0.06, zf - 0.02), Vector3(cx + 0.28, 0.22, zf + 0.004), em)  # alalaatikko
	_laat(h, Vector3(cx - 0.12, 0.19, zf + 0.004), Vector3(cx + 0.12, 0.205, zf + 0.012), K.emali(Color(0.8, 0.79, 0.75)))
	# Pyyhe kahvalla: kahvan yli taitettu ruutukangas (etu- ja takaliepe).
	var pyyhe := K.kangas(Color(0.95, 0.94, 0.9), 2, Color(0.75, 0.2, 0.18), Color.WHITE, 0.025)
	_laat(h, Vector3(cx - 0.02, 0.42, zf + 0.061), Vector3(cx + 0.16, 0.735, zf + 0.065), pyyhe)
	_laat(h, Vector3(cx - 0.02, 0.56, zf + 0.035), Vector3(cx + 0.16, 0.735, zf + 0.039), pyyhe)
	_laat(h, Vector3(cx - 0.02, 0.731, zf + 0.035), Vector3(cx + 0.16, 0.735, zf + 0.065), pyyhe)
	# Sininen emalikattila takalevyllä: runko, kansi, nuppi ja korvat.
	var kp := Vector3(cx - 0.14, TASO_Y + 0.011, KZ0 + 0.18)
	var sin := K.emali(Color(0.2, 0.36, 0.62))
	S.osa(h, B.cyl(0.095, 0.09, 0.11, 24), kp + Vector3(0, 0.055, 0), sin)
	S.osa(h, B.cyl(0.05, 0.098, 0.022, 24), kp + Vector3(0, 0.121, 0), sin)
	S.osa(h, B.sphere(0.014, 10), kp + Vector3(0, 0.142, 0), musta)
	for sx: float in [-1.0, 1.0]:
		_laat(h, kp + Vector3(sx * 0.094 - 0.015, 0.08, -0.03), kp + Vector3(sx * 0.094 + 0.015, 0.092, 0.03), musta)


## Tavarat työtasoilla: purkkisarja ja matkaradio vasemmalla, leipälaatikko; oikealla lettutaikina kulhossa kauhoineen,
## munakenno ja jauhopussi (ei tekstejä).
static func _tason_tavarat(h: Node3D) -> void:
	var e := S.Era.new()
	var kerma := Color(0.92, 0.89, 0.8)
	# Kolme purkkia korkkikansin.
	for i in 3:
		var r := 0.058 - i * 0.008
		var kork := 0.19 - i * 0.035
		var p := Vector3(-2.02 + i * 0.125, TASO_Y, KZ0 + 0.15 + i * 0.01)
		e.lierio(r, r, kork, p + Vector3(0, kork / 2.0, 0), kerma, Vector3.ZERO, 20)
		e.lierio(r * 1.01, r * 1.01, 0.02, p + Vector3(0, kork * 0.55, 0), SININEN, Vector3.ZERO, 20)
		e.lierio(r * 0.82, r * 0.86, 0.022, p + Vector3(0, kork + 0.011, 0), Color(0.62, 0.45, 0.28), Vector3.ZERO, 16)
	# Taikinakulho ja kauha.
	var kp := Vector3(1.9, TASO_Y, KZ0 + 0.3)
	e.lierio(0.13, 0.075, 0.11, kp + Vector3(0, 0.055, 0), Color(0.9, 0.86, 0.74), Vector3.ZERO, 26)
	e.lierio(0.132, 0.13, 0.012, kp + Vector3(0, 0.112, 0), Color(0.94, 0.9, 0.78), Vector3.ZERO, 26)
	e.lierio(0.118, 0.118, 0.004, kp + Vector3(0, 0.117, 0), Color(0.95, 0.86, 0.56), Vector3.ZERO, 26)  # taikina
	e.valmis(h, "Purkit", _posliini())
	K.putki(h, kp + Vector3(0.03, 0.115, 0.02), kp + Vector3(0.17, 0.23, -0.1), 0.006, K.rosteri(), 8)
	S.osa(h, B.sphere(0.03, 12), kp + Vector3(0.03, 0.117, 0.02), K.rosteri()).scale = Vector3(1.0, 0.5, 1.0)
	# Munakenno (harmaa kuitu, kansi auki) ja kuusi munaa.
	var mk := Vector3(1.52, TASO_Y, KZ0 + 0.32)
	var kuitu := K.pahvi(Color(0.62, 0.6, 0.55))
	_laat(h, mk + Vector3(-0.075, 0, -0.05), mk + Vector3(0.075, 0.035, 0.05), kuitu)
	S.laatikko(h, Vector3(0.15, 0.006, 0.1), mk + Vector3(0, 0.07, -0.075), kuitu, Vector3(-70, 0, 0))
	for i in 6:
		var muna := S.osa(h, B.sphere(0.021, 12), mk + Vector3(-0.05 + (i % 3) * 0.05, 0.045, -0.024 + (i / 3) * 0.048), B.mat(Color(0.93, 0.85, 0.72)))
		muna.scale = Vector3(1.0, 1.25, 1.0)
	# Jauhopussi: paperipussi, yläreuna rullattu, sininen raita.
	var jp := Vector3(1.25, TASO_Y, KZ0 + 0.2)
	_laat(h, jp + Vector3(-0.055, 0, -0.035), jp + Vector3(0.055, 0.17, 0.035), K.pahvi(Color(0.93, 0.91, 0.84)))
	_laat(h, jp + Vector3(-0.056, 0.05, -0.036), jp + Vector3(0.056, 0.09, 0.036), K.pahvi(SININEN))
	S.osa(h, B.cyl(0.018, 0.018, 0.112, 10), jp + Vector3(0, 0.178, 0), K.pahvi(Color(0.9, 0.88, 0.8)), Vector3(0, 0, 90))
	# Matkaradio: harmaa runko, kaiutinritilä, asteikko, säätimet, kantokahva ja antenni.
	var rp := Vector3(-1.25, TASO_Y, KZ0 + 0.17)
	_laat(h, rp + Vector3(-0.15, 0, -0.045), rp + Vector3(0.15, 0.17, 0.045), K.emali(Color(0.2, 0.2, 0.22)))
	_laat(h, rp + Vector3(-0.14, 0.015, 0.045), rp + Vector3(0.02, 0.155, 0.049), B.mat(Color(0.55, 0.56, 0.57)))
	_laat(h, rp + Vector3(0.035, 0.1, 0.045), rp + Vector3(0.14, 0.15, 0.048), K.emali(Color(0.9, 0.88, 0.78)))
	_laat(h, rp + Vector3(0.07, 0.102, 0.048), rp + Vector3(0.074, 0.148, 0.05), B.mat(Color(0.8, 0.1, 0.08)))
	for i in 2:
		S.osa(h, B.cyl(0.016, 0.016, 0.012, 14), rp + Vector3(0.06 + i * 0.055, 0.05, 0.051), K.rosteri(), Vector3(90, 0, 0))
	K.putkiketju(h, [rp + Vector3(-0.13, 0.17, 0), rp + Vector3(-0.13, 0.2, 0), rp + Vector3(0.13, 0.2, 0), rp + Vector3(0.13, 0.17, 0)], 0.006, K.rosteri())
	K.putki(h, rp + Vector3(0.14, 0.17, -0.03), rp + Vector3(0.24, 0.5, -0.05), 0.003, K.kromi(), 6)
	# Leipälaatikko männystä: runko ja kaareva liukukansi (neljännessylinteri), nuppi.
	var lp := Vector3(-1.62, TASO_Y, KZ0 + 0.18)
	S.puu(h, Vector3(0.36, 0.1, 0.26), lp + Vector3(0, 0.05, 0), MANTY)
	S.osa(h, B.cyl(0.13, 0.13, 0.36, 20), lp + Vector3(0, 0.1, 0), K.puu(MANTY.lightened(0.06), 1), Vector3(0, 0, 90)).scale = Vector3(0.75, 1.0, 1.0)
	S.osa(h, B.sphere(0.013, 10), lp + Vector3(0, 0.12, 0.125), K.emali(Color(0.95, 0.94, 0.9)))


## Pitkä mäntypöytä (kansi 2,6 x 0,9 ja jalat samoilla paikoilla kuin ennen) ja sinivalkoinen ruutuvahakangas, jonka
## yläpinta on t.y. Pinnatuolit pöydän päissä ja kameran puolella.
static func _poyta(h: Node3D, t: Vector3) -> void:
	var kansi_y := t.y - 0.005
	S.puu(h, Vector3(2.6, 0.035, 0.9), Vector3(t.x, kansi_y - 0.0175, t.z), MANTY)
	for sz: float in [-1.0, 1.0]:
		S.puu(h, Vector3(2.34, 0.09, 0.022), Vector3(t.x, kansi_y - 0.08, t.z + sz * 0.39), MANTY.darkened(0.1))
	var jh := kansi_y - 0.035
	for sx: float in [-1.0, 1.0]:
		S.puu(h, Vector3(0.022, 0.09, 0.72), Vector3(t.x + sx * 1.21, kansi_y - 0.08, t.z), MANTY.darkened(0.1))
		for sz: float in [-1.0, 1.0]:
			S.osa(h, B.cyl(0.044, 0.03, jh, 4), Vector3(t.x + sx * 1.2, jh / 2.0, t.z + sz * 0.38), K.puu(MANTY.darkened(0.05), 1), Vector3(0, 45, 0))
	var vk := K.kangas(Color(0.95, 0.95, 0.93), 2, SININEN, Color.WHITE, 0.05)
	S.laatikko(h, Vector3(2.64, 0.005, 0.94), Vector3(t.x, t.y - 0.0025, t.z), vk).name = "Vahakangas"
	for sz: float in [-1.0, 1.0]:
		S.laatikko(h, Vector3(2.646, 0.15, 0.003), Vector3(t.x, t.y - 0.075, t.z + sz * 0.4715), vk)
	for sx: float in [-1.0, 1.0]:
		S.laatikko(h, Vector3(0.003, 0.15, 0.94), Vector3(t.x + sx * 1.3215, t.y - 0.075, t.z), vk)
	# Tuolit: kaksi kameran puolella hieman ulos vedettyinä (selkänojat liinan helman kohdalla, eivät kattauksen edessä)
	# ja yksi kummassakin päässä. Tuolin etu on +Z, joten etu = suunta pöytään.
	for x: float in [-0.62, 0.68]:
		S.aseta(h, K.tuoli(MANTY, false), Vector3(t.x + x, 0, t.z + 0.57), Vector3(0, 0, -1))
	S.aseta(h, K.tuoli(MANTY, false), Vector3(t.x - 1.62, 0, t.z + 0.03), Vector3(1, 0, 0))
	S.aseta(h, K.tuoli(MANTY, false), Vector3(t.x + 1.62, 0, t.z - 0.02), Vector3(-1, 0, 0))
	# Räsymatto pöydän alla. Pehmeä: kalusteiden jalat ja kengänkärjet painuvat mattoon (8 mm).
	var matto := K.rasymatto(Vector2(3.5, 1.5), Color(0.25, 0.38, 0.6), Color(0.85, 0.82, 0.72), Color(0.6, 0.25, 0.22))
	matto.position = Vector3(t.x, 0, t.z + 0.2)
	h.add_child(matto)
	_pehmea(matto)


## Lautanen Eraan: pohja, kohoava laita (litistetty rengas) ja sininen raita laidassa. Pohjan yläpinta p.y + 0,008.
static func _lautanen(e: S.Era, p: Vector3, r: float) -> void:
	var valk := Color(0.97, 0.96, 0.93)
	e.lierio(r * 0.72, r * 0.66, 0.008, p + Vector3(0, 0.004, 0), valk, Vector3.ZERO, 28)
	var laita := TorusMesh.new()
	laita.inner_radius = r * 0.64
	laita.outer_radius = r
	laita.rings = 28
	laita.ring_segments = 8
	e.b.add(laita, Transform3D(Basis.from_scale(Vector3(1.0, 0.07 / r * 0.6, 1.0)), p + Vector3(0, 0.011, 0)), valk)
	var raita := TorusMesh.new()
	raita.inner_radius = r * 0.9
	raita.outer_radius = r * 0.925
	raita.rings = 28
	raita.ring_segments = 6
	e.b.add(raita, Transform3D(Basis.from_scale(Vector3(1.0, 0.5, 1.0)), p + Vector3(0, 0.0165, 0)), SININEN)


## Kattaus liinalla (t = liinan pinta): lettupino lautasella, kermavaahtonokare ja mansikat, neljä kahvikuppia entisillä
## paikoillaan, jälkiruokalautaset, sokerikko ja kermakko, hillopurkki, illan mansikkarasia ja kermavaahtopurkki sekä
## ruusut maitotölkissä (tölkissä ei merkkiä).
static func _kattaus(h: Node3D, t: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 255
	var ast := S.Era.new()  # posliini ja lusikat
	var ruoka := S.Era.new()  # letut, kerma ja hillo (matta)
	var pino := t + Vector3(0, 0, 0.05)
	_lautanen(ast, pino, 0.17)
	var y := 0.008
	for i in 8:
		var r := rng.randf_range(0.118, 0.129)
		var d := Vector3(rng.randf_range(-0.007, 0.007), 0, rng.randf_range(-0.007, 0.007))
		ruoka.lierio(r - 0.003, r, 0.012, pino + d + Vector3(0, y + 0.006, 0), Color(0.9, 0.7, 0.38).darkened(0.14 * (i % 2)), Vector3.ZERO, 24)
		ruoka.lierio(r - 0.013, r - 0.013, 0.0126, pino + d + Vector3(0, y + 0.0063, 0), Color(0.84, 0.6, 0.28).lerp(Color(0.7, 0.44, 0.18), rng.randf()), Vector3.ZERO, 24)
		y += 0.0128
	# Kermavaahtonokare pinon päällä: kolme pienenevää kerrosta ja kärki.
	var kerma := Color(1.0, 0.98, 0.93)
	var kp := pino + Vector3(-0.03, y, 0.0)
	ruoka.pallo(0.052, kp + Vector3(0, 0.014, 0), kerma, Vector3(1.0, 0.42, 1.0))
	ruoka.pallo(0.038, kp + Vector3(0.004, 0.034, 0.003), kerma, Vector3(1.0, 0.5, 1.0))
	ruoka.pallo(0.024, kp + Vector3(0.0, 0.052, 0.0), kerma, Vector3(1.0, 0.6, 1.0))
	ruoka.lierio(0.0, 0.012, 0.022, kp + Vector3(0.002, 0.072, 0), kerma, Vector3(0, 0, -12), 8)
	# Mansikat pinon päällä ja lautasen reunalla (umpinaiset marjat, kolmio_lahjat_mallit.gd).
	var siemenet: Array[Transform3D] = []
	var marjat := Node3D.new()
	marjat.name = "Mansikat"
	h.add_child(marjat)
	for i in 5:
		var a := -0.6 + i * 0.62
		var mp := pino + Vector3(0.035 + cos(a) * 0.05, y + 0.02, sin(a) * 0.06)
		marjat.add_child(Gifts._marja(rng, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, 1.25) * Basis.from_scale(Vector3.ONE * 1.3), mp), siemenet))
	for i in 3:
		var a := 0.5 + i * 2.2
		var mp := pino + Vector3(cos(a) * 0.14, 0.036, sin(a) * 0.14)
		marjat.add_child(Gifts._marja(rng, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, 1.45) * Basis.from_scale(Vector3.ONE * 1.3), mp), siemenet))
	# Kupit asetteineen (paikat kuten ennen: x -0,85, -0,35, 0,45 ja 0,9, z +0,25), lusikka asetilla ja jälkiruokalautanen
	# kupin vieressä. Kahdella lautasella on jo kääritty lettu ja hilloa.
	var teras := Color(0.74, 0.75, 0.77)
	var i_kuppi := 0
	for cx: float in [-0.85, -0.35, 0.45, 0.9]:
		var cp := t + Vector3(cx, 0, 0.25)
		Ravintola.kahvikuppi(ast, cp, 35.0 + i_kuppi * 50.0, Color(0.96, 0.95, 0.92), true)
		var la := deg_to_rad(215.0 + i_kuppi * 50.0)
		var lk := cp + Vector3(cos(la) * 0.056, 0.0145, sin(la) * 0.056)
		ast.laatikko(Vector3(0.075, 0.002, 0.007), lk, teras, Vector3(0, -rad_to_deg(la) + 90.0, 0))
		ast.pallo(0.011, lk + Vector3(sin(la) * 0.042, 0.001, -cos(la) * 0.042), teras, Vector3(1.0, 0.3, 1.4))
		var lau := cp + Vector3(0.19, 0, 0.06)
		_lautanen(ast, lau, 0.092)
		if i_kuppi % 2 == 0:
			ruoka.lierio(0.014, 0.014, 0.11, lau + Vector3(-0.01, 0.022, 0.0), Color(0.86, 0.64, 0.32), Vector3(90, 25, 0), 12)
			ruoka.lierio(0.011, 0.011, 0.112, lau + Vector3(-0.01, 0.022, 0.0), Color(0.72, 0.46, 0.2), Vector3(90, 25, 0), 12)
			ruoka.pallo(0.02, lau + Vector3(0.03, 0.012, 0.02), Color(0.62, 0.06, 0.1), Vector3(1.0, 0.35, 1.0))
		i_kuppi += 1
	# Sokerikko ja kermakko.
	var sk := t + Vector3(-0.52, 0, -0.14)
	ast.lierio(0.042, 0.03, 0.05, sk + Vector3(0, 0.025, 0), Color(0.96, 0.95, 0.92), Vector3.ZERO, 20)
	ast.lierio(0.03, 0.044, 0.01, sk + Vector3(0, 0.055, 0), Color(0.96, 0.95, 0.92), Vector3.ZERO, 20)
	ast.pallo(0.009, sk + Vector3(0, 0.066, 0), SININEN)
	ast.lierio(0.0425, 0.0425, 0.006, sk + Vector3(0, 0.04, 0), SININEN, Vector3.ZERO, 20)
	var kk := t + Vector3(-0.66, 0, -0.06)
	ast.lierio(0.03, 0.034, 0.065, kk + Vector3(0, 0.0325, 0), Color(0.96, 0.95, 0.92), Vector3.ZERO, 18)
	ast.lierio(0.026, 0.026, 0.002, kk + Vector3(0, 0.064, 0), Color(0.98, 0.96, 0.88), Vector3.ZERO, 18)
	ast.laatikko(Vector3(0.022, 0.012, 0.02), kk + Vector3(0.032, 0.058, 0), Color(0.96, 0.95, 0.92), Vector3(0, 0, 20))
	var korva := TorusMesh.new()
	korva.inner_radius = 0.012
	korva.outer_radius = 0.019
	korva.rings = 14
	korva.ring_segments = 6
	ast.b.add(korva, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), kk + Vector3(-0.04, 0.034, 0)), Color(0.96, 0.95, 0.92))
	ast.lierio(0.0305, 0.0305, 0.006, kk + Vector3(0, 0.045, 0), SININEN, Vector3.ZERO, 18)
	# Hillopurkki: lasipurkki, punainen hillo, lusikka purkissa.
	var hp := t + Vector3(-0.2, 0, -0.2)
	ruoka.lierio(0.034, 0.034, 0.07, hp + Vector3(0, 0.035, 0), Color(0.5, 0.05, 0.09), Vector3.ZERO, 18)
	ast.lierio(0.036, 0.036, 0.012, hp + Vector3(0, 0.076, 0), Color(0.82, 0.8, 0.74), Vector3.ZERO, 18)
	ast.laatikko(Vector3(0.006, 0.11, 0.002), hp + Vector3(0.012, 0.1, 0), teras, Vector3(0, 0, -22))
	ast.valmis(h, "Astiat", _posliini())
	ruoka.valmis(h, "Ruoka")
	# Illan lahjat pöydällä: mansikkarasia ja kermavaahtopurkki.
	var rasia := Gifts.mansikat()
	rasia.position = t + Vector3(0.42, 0, -0.2)
	rasia.rotation.y = 0.35
	h.add_child(rasia)
	var purkki := Gifts.kermavaahto()
	purkki.position = t + Vector3(0.2, 0, -0.27)
	purkki.rotation.y = 2.4
	h.add_child(purkki)
	# Ruusut maitotölkissä (kohtauksen paikka): avattu harjatölkki, sininen vyö, varret, lehdet ja ruusut.
	var vp := t + Vector3(-1.05, 0, -0.15)
	var pahvi := K.pahvi(Color(0.95, 0.95, 0.93))
	_laat(h, vp + Vector3(-0.037, 0, -0.037), vp + Vector3(0.037, 0.2, 0.037), pahvi)
	_laat(h, vp + Vector3(-0.0378, 0.05, -0.0378), vp + Vector3(0.0378, 0.11, 0.0378), K.pahvi(SININEN))
	_laat(h, vp + Vector3(-0.0378, 0.125, -0.0378), vp + Vector3(0.0378, 0.135, 0.0378), K.pahvi(SININEN.lightened(0.35)))
	_laat(h, vp + Vector3(-0.032, 0.199, -0.032), vp + Vector3(0.032, 0.2005, 0.032), B.mat(Color(0.2, 0.3, 0.22)))
	for k in 4:  # avatun harjan läpät
		var a := k * PI / 2.0
		var ulos := Vector3(cos(a), 0, sin(a))
		S.laatikko(h, Vector3(0.074, 0.032, 0.002), vp + ulos * 0.043 + Vector3(0, 0.213, 0), pahvi, Vector3(-22, 90.0 - rad_to_deg(a), 0))
	var vihrea := B.mat(Color(0.2, 0.42, 0.18))
	for k in 6:
		var a := k * TAU / 6.0 + 0.4
		var r := 0.045 + 0.03 * (k % 2)
		var paa := vp + Vector3(cos(a) * r, 0.36 + 0.035 * (k % 3), sin(a) * r)
		var juuri := vp + Vector3(cos(a) * 0.012, 0.19, sin(a) * 0.012)
		K.putki(h, juuri, paa, 0.0035, vihrea, 6)
		for l in 2:
			var lk := juuri.lerp(paa, 0.45 + l * 0.25)
			var lehti := S.osa(h, B.sphere(0.5, 8), lk + Vector3(cos(a + 1.2 + l * 2.6) * 0.022, 0, sin(a + 1.2 + l * 2.6) * 0.022), vihrea)
			lehti.basis = Basis(Vector3.UP, -(a + 1.2 + l * 2.6)) * Basis.from_scale(Vector3(0.05, 0.006, 0.026))
		var kukka := Gifts._ruusu(rng)
		kukka.basis = Gifts._from_y(paa - juuri) * Basis.from_scale(Vector3.ONE * 1.7)
		kukka.position = paa - (paa - juuri).normalized() * 0.008
		h.add_child(kukka)


## Muut kalusteet: riippuvalaisin pöydän yllä, seinäkello ja kalenteri vasemmalla seinällä, patalaput lieden vieressä,
## astiakaappi, puusohva, taulu ja viherkasvi.
static func _kalusteet(h: Node3D, ruutu: Material) -> void:
	# Riippuvalaisin (aamulla sammuksissa): kattokuppi, johto, valkoinen emalikupu ja messinkirengas.
	var lx := 0.0
	var lz := 0.75
	var mess := K.rosteri(MESSINKI)
	var lamppu := Node3D.new()
	lamppu.name = "Riippuvalaisin"
	h.add_child(lamppu)
	S.osa(lamppu, B.cyl(0.05, 0.055, 0.03, 16), Vector3(lx, KH - 0.015, lz), K.emali(VALKO))
	K.putki(lamppu, Vector3(lx, KH - 0.03, lz), Vector3(lx, 2.27, lz), 0.004, B.mat(Color(0.9, 0.89, 0.85)), 6)
	S.osa(lamppu, B.cyl(0.03, 0.05, 0.05, 16), Vector3(lx, 2.245, lz), mess)
	S.osa(lamppu, B.cyl(0.055, 0.21, 0.13, 28), Vector3(lx, 2.155, lz), K.emali(Color(0.95, 0.94, 0.9)))
	# Kuvun suu: sisäpinta näkyy alta vaaleana (pelikamera katsoo kupua alaviistosta), reunassa messinkirengas ja keskellä lamppu.
	S.osa(lamppu, B.cyl(0.204, 0.204, 0.004, 28), Vector3(lx, 2.092, lz), B.mat(Color(0.93, 0.91, 0.84)))
	var rengas := TorusMesh.new()
	rengas.inner_radius = 0.2
	rengas.outer_radius = 0.216
	rengas.rings = 28
	rengas.ring_segments = 6
	S.osa(lamppu, rengas, Vector3(lx, 2.09, lz), mess)
	S.osa(lamppu, B.cyl(0.02, 0.026, 0.03, 10), Vector3(lx, 2.105, lz), mess)
	S.osa(lamppu, B.sphere(0.034, 12), Vector3(lx, 2.078, lz), B.mat(Color(0.97, 0.95, 0.88)))
	_varjoton(lamppu)
	# Vasen seinä: kello (aamu 8.40) ja seinäkalenteri (kuva ja päiväruudukko, ei tekstiä).
	S.aseta(h, S.kello(0.15, 520.0, Color(0.2, 0.3, 0.5)), Vector3(-KX, 2.02, -0.42), Vector3(1, 0, 0))
	var kal := Node3D.new()
	kal.name = "Kalenteri"
	S.aseta(h, kal, Vector3(-KX, 1.42, -0.42), Vector3(1, 0, 0))
	var e := S.Era.new()
	e.laatikko(Vector3(0.3, 0.44, 0.004), Vector3(0, 0, 0.002), Color(0.96, 0.95, 0.91))
	e.laatikko(Vector3(0.27, 0.2, 0.001), Vector3(0, 0.1, 0.0045), Color(0.55, 0.75, 0.9))  # kuva: taivas
	e.laatikko(Vector3(0.27, 0.07, 0.001), Vector3(0, 0.035, 0.005), Color(0.25, 0.45, 0.6))  # järvi
	e.laatikko(Vector3(0.27, 0.03, 0.001), Vector3(0, 0.075, 0.0055), Color(0.2, 0.4, 0.22))  # metsänranta
	e.lierio(0.022, 0.022, 0.001, Vector3(0.07, 0.15, 0.005), Color(1.0, 0.93, 0.6), Vector3(90, 0, 0), 14)  # aurinko
	for r in 5:
		for c in 7:
			var paiva := Color(0.75, 0.15, 0.12) if c == 6 else Color(0.25, 0.25, 0.28)
			e.laatikko(Vector3(0.018, 0.012, 0.001), Vector3(-0.108 + c * 0.036, -0.045 - r * 0.034, 0.0045), paiva)
	e.laatikko(Vector3(0.3, 0.012, 0.006), Vector3(0, 0.214, 0.003), Color(0.3, 0.3, 0.32))  # kierresidonta
	e.valmis(kal, "Kalenteri")
	# Patalaput koukuissa lieden vieressä oikealla seinällä (kaakelin pinnassa).
	for i in 2:
		var pz := KZ0 + 0.2 + i * 0.22
		_laat(h, Vector3(KX - 0.024, 1.52 - 0.17, pz - 0.085), Vector3(KX - 0.012, 1.52, pz + 0.085), ruutu if i == 0 else K.kangas(Color(0.95, 0.94, 0.9), 2, Color(0.75, 0.2, 0.18), Color.WHITE, 0.025))
		S.osa(h, B.cyl(0.004, 0.004, 0.03, 6), Vector3(KX - 0.025, 1.535, pz), K.kromi(), Vector3(0, 0, 90))
	# Astiakaappi vasemmalla seinällä ja puusohva oikealla (pelikameran ulkopuolella, mutta huone on kokonainen).
	S.aseta(h, _astiakaappi(), Vector3(-KX, 0, 1.45), Vector3(1, 0, 0))
	S.aseta(h, _puusohva(ruutu), Vector3(KX, 0, 1.75), Vector3(-1, 0, 0))
	S.aseta(h, Ravintola.taulu(0, Vector2(0.62, 0.42), MANTY.darkened(0.25)), Vector3(KX, 1.62, 1.75), Vector3(-1, 0, 0))
	S.aseta(h, S.lattiakasvi(0, 1.25, 2, Color(0.72, 0.42, 0.28)), Vector3(KX - 0.4, 0, 3.15), Vector3(0, 0, -1))
	S.aseta(h, S.lattiakasvi(1, 1.5, 3, Color(0.72, 0.42, 0.28)), Vector3(-KX + 0.4, 0, 3.1), Vector3(0, 0, -1))


## Mäntyinen astiakaappi (takapinta z = 0, etu +Z, leveys 1,1): alaosassa laatikot ja ovet, yläosassa avohyllyt, joilla
## lautaset nojaavat takalevyyn ja kupit ovat rivissä.
static func _astiakaappi() -> Node3D:
	var n := Node3D.new()
	n.name = "Astiakaappi"
	var w := 1.1
	var runko := MANTY.darkened(0.12)
	S.puu(n, Vector3(w, 0.76, 0.42), Vector3(0, 0.48, 0.21), runko)
	S.laatikko(n, Vector3(w - 0.06, 0.1, 0.38), Vector3(0, 0.05, 0.19), B.mat(Color(0.14, 0.11, 0.08)))
	S.puu(n, Vector3(w + 0.04, 0.03, 0.46), Vector3(0, 0.875, 0.23), MANTY)
	for i in 2:
		var cx := -w / 4.0 + i * w / 2.0
		_etulevy(n, Vector3(cx, 0.77, 0.42), Vector2(w / 2.0, 0.18), Vector2.ZERO)
		_etulevy(n, Vector3(cx, 0.39, 0.42), Vector2(w / 2.0, 0.58), Vector2((0.19 if i == 0 else -0.19), 0.2))
	# Yläosa: sivut, takalevy, kolme hyllyä ja kruunulista.
	for sx: float in [-1.0, 1.0]:
		S.puu(n, Vector3(0.022, 1.05, 0.24), Vector3(sx * (w / 2.0 - 0.011), 1.415, 0.12), MANTY)
	S.puu(n, Vector3(w - 0.04, 1.05, 0.012), Vector3(0, 1.415, 0.006), runko)
	S.puu(n, Vector3(w + 0.06, 0.04, 0.28), Vector3(0, 1.96, 0.14), MANTY)
	var e := S.Era.new()
	for k in 3:
		var hy := 1.1 + k * 0.3
		S.puu(n, Vector3(w - 0.04, 0.02, 0.23), Vector3(0, hy, 0.125), MANTY)
		S.puu(n, Vector3(w - 0.04, 0.012, 0.012), Vector3(0, hy + 0.045, 0.2), MANTY.darkened(0.1))  # lautaslista
		if k < 2:
			for i in 5:
				var x := -0.4 + i * 0.2
				e.lierio(0.095, 0.095, 0.01, Vector3(x, hy + 0.11, 0.05), Color(0.97, 0.96, 0.93), Vector3(78, 0, 0), 24)
				e.lierio(0.07, 0.07, 0.0105, Vector3(x, hy + 0.11, 0.0505), (SININEN if (i + k) % 2 == 0 else Color(0.8, 0.5, 0.5)).lerp(Color.WHITE, 0.55), Vector3(78, 0, 0), 24)
		else:
			for i in 6:
				Ravintola.kahvikuppi(e, Vector3(-0.42 + i * 0.168, hy + 0.01, 0.12), 90.0, Color(0.96, 0.95, 0.92), false)
	e.valmis(n, "Astiat", _posliini())
	# Pitsiliina tason päällä ja sillä hedelmäkulho (puukulho, omenoita).
	S.laatikko(n, Vector3(0.62, 0.002, 0.3), Vector3(0, 0.891, 0.25), K.pitsi(Color(0.97, 0.96, 0.9), 0.045))
	S.osa(n, B.cyl(0.13, 0.07, 0.06, 20), Vector3(0, 0.922, 0.26), K.puu(MANTY.darkened(0.3), 1))
	var he := S.Era.new()
	for i in 5:
		var a := i * TAU / 5.0
		he.pallo(0.036, Vector3(cos(a) * 0.06, 0.965, 0.26 + sin(a) * 0.06), [Color(0.75, 0.16, 0.12), Color(0.55, 0.65, 0.2), Color(0.85, 0.6, 0.15)][i % 3] as Color, Vector3(1.0, 0.92, 1.0))
	he.pallo(0.036, Vector3(0.0, 0.99, 0.26), Color(0.75, 0.16, 0.12), Vector3(1.0, 0.92, 1.0))
	he.valmis(n, "Hedelmat")
	return n


## Keittiön puusohva (takapinta z = 0, etu +Z, leveys 1,7): pinnaselkä, käsinojat, ruutupatja ja kaksi tyynyä.
static func _puusohva(ruutu: Material) -> Node3D:
	var n := Node3D.new()
	n.name = "Puusohva"
	var w := 1.7
	S.puu(n, Vector3(w, 0.05, 0.52), Vector3(0, 0.39, 0.3), MANTY)
	S.puu(n, Vector3(w - 0.1, 0.16, 0.022), Vector3(0, 0.29, 0.54), MANTY.darkened(0.1))
	for sx: float in [-1.0, 1.0]:
		for z: float in [0.07, 0.53]:
			S.puu(n, Vector3(0.06, 0.39 if z > 0.3 else 0.95, 0.06), Vector3(sx * (w / 2.0 - 0.03), (0.39 if z > 0.3 else 0.95) / 2.0, z), MANTY)
		S.puu(n, Vector3(0.06, 0.24, 0.06), Vector3(sx * (w / 2.0 - 0.03), 0.535, 0.53), MANTY)
		S.puu(n, Vector3(0.07, 0.035, 0.56), Vector3(sx * (w / 2.0 - 0.03), 0.67, 0.3), MANTY)
	S.puu(n, Vector3(w - 0.06, 0.09, 0.035), Vector3(0, 0.9, 0.06), MANTY)
	S.puu(n, Vector3(w - 0.06, 0.05, 0.03), Vector3(0, 0.5, 0.06), MANTY)
	for i in 13:
		S.osa(n, B.cyl(0.011, 0.011, 0.36, 8), Vector3(-0.72 + i * 0.12, 0.7, 0.06), K.puu(MANTY, 1))
	var patja := S.osa(n, S.pehmuste(Vector3(w - 0.14, 0.07, 0.46), 0.03, 0.01), Vector3(0, 0.45, 0.31), K.kangas(Color(0.6, 0.25, 0.22), 1, Color(0.85, 0.82, 0.72), Color(0.25, 0.38, 0.6), 0.09))
	patja.set_meta("pehmea", true)
	for sx: float in [-1.0, 1.0]:
		var tyyny := S.osa(n, S.pehmuste(Vector3(0.36, 0.1, 0.34), 0.045, 0.03), Vector3(sx * 0.55, 0.61, 0.2), ruutu, Vector3(62, sx * 12.0, 0))
		tyyny.set_meta("pehmea", true)
	return n


# --- Kuisti ja eteinen ----------------------------------------------------------------------------------------------

## Naisen talon kuisti illalla. poyta = lahjapöydän pinnan keskikohta (lahjat lasketaan sille), sarana = ovilehden
## saranan paikka (lehti 1,04 x 2,06 saranasta +X:ään, kiertyy sisään). kyltti = talon numerokyltin tila julkisivulla
## (kohtaus tekee kyltin; katoksen konsolit, vuorilaudat ja postilaatikko väistävät sitä). Palauttaa saranasolmun
## (kohtaus kääntää sitä).
static func kuisti(juuri: Node3D, poyta: Vector3, sarana: Vector3, kyltti := AABB()) -> Node3D:
	var h := Node3D.new()
	h.name = "Kuisti"
	juuri.add_child(h)
	_piha(h)
	_julkisivu(h, kyltti)
	_ulkoikkuna(h, Vector3(-IKK_X, IKK_Y, 0), -TALO_X + 0.2, EX0 - ST - 0.03, false)
	_ulkoikkuna(h, Vector3(IKK_X, IKK_Y, 0), EX1 + ST + 0.03, TALO_X - 0.2, true)
	_portaat(h)
	_katos(h, kyltti)
	_ulkotavarat(h, poyta, kyltti)
	_eteinen(h)
	S.yhdista(h)
	var s := Node3D.new()
	s.name = "Sarana"
	s.position = sarana
	s.set_meta("liikkuu", true)
	juuri.add_child(s)
	_ovilehti(s)
	S.yhdista(s)
	return s


## Piha: nurmi, laattapolku portaille (laatat samoilla paikoilla kuin ennen), ruohotuppaat, kukkapenkit ikkunoiden alla
## ja pihan reunalla kuusia ja koivu iltataivasta vasten.
static func _piha(h: Node3D) -> void:
	var nurmi := Color(0.22, 0.36, 0.16)
	_pala(h, Vector3(-30, -0.2, -30), Vector3(30, 0, 30), K.lattia(7, nurmi, nurmi, 0.5))
	var e := S.Era.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	for k in 6:
		var s := rng.randf_range(-0.03, 0.03)
		# Laatat on upotettu nurmeen: pinta 4 mm nurmen yllä, koska hahmot seisovat polulla maan tasossa (y = 0).
		e.laatikko(Vector3(1.0, 0.04, 0.5), Vector3(rng.randf_range(-0.015, 0.015), -0.016, 1.4 + k * 0.62), Color(0.55 + s, 0.53 + s, 0.5 + s), Vector3(0, rng.randf_range(-1.5, 1.5), 0))
	# Kukkapenkit sokkelin vieressä ikkunoiden alla: multa, reunakivet ja perennamättäät.
	for r: Array in [[-3.75, -1.95], [1.2, 3.75]]:
		var x0: float = r[0]
		var x1: float = r[1]
		e.laatikko(Vector3(x1 - x0, 0.05, 0.42), Vector3((x0 + x1) / 2.0, 0.025, 0.27), Color(0.16, 0.11, 0.08))
		var x := x0 + 0.08
		while x < x1:
			e.pallo(0.07, Vector3(x, 0.035, 0.5), Color(0.5, 0.49, 0.47).darkened(rng.randf() * 0.2), Vector3(1.2, 0.7, 0.9))
			x += 0.15
		x = x0 + 0.22
		while x < x1 - 0.1:
			var rr := rng.randf_range(0.13, 0.2)
			var vihrea := Color(0.16, 0.34, 0.14).lerp(Color(0.26, 0.44, 0.18), rng.randf())
			# Mätäs: keskipallo ja sen ympärillä pienempiä lehtipalloja, kukat pinnassa pihan puolella.
			var mk := Vector3(x, 0.05 + rr * 0.5, 0.24 + rng.randf_range(-0.04, 0.05))
			e.pallo(rr * 0.8, mk, vihrea.darkened(0.12), Vector3(1.0, 0.8, 0.85))
			for i in 9:
				var a := i * TAU / 9.0 + rng.randf() * 0.5
				var b := rng.randf_range(-0.1, 1.1)
				e.pallo(rr * rng.randf_range(0.36, 0.5), mk + Vector3(cos(a) * cos(b) * rr * 0.62, sin(b) * rr * 0.5, sin(a) * cos(b) * rr * 0.5), vihrea.lightened(rng.randf() * 0.14))
			var kukka := [Color(0.9, 0.75, 0.2), Color(0.8, 0.35, 0.55), Color(0.92, 0.9, 0.85)][rng.randi() % 3] as Color
			for i in 14:
				var a := rng.randf() * PI
				var b := rng.randf_range(0.1, 1.2)
				e.pallo(0.016, mk + Vector3(cos(a) * cos(b) * rr * 1.02, sin(b) * rr * 0.86, sin(a) * cos(b) * rr * 0.9), kukka.darkened(rng.randf() * 0.12))
			x += rr * 2.0 + rng.randf_range(0.02, 0.1)
	# Kuuset pihan laidoilla ja koivu vasemmalla (tummat hahmot taivasta vasten).
	for i in 34:
		var a := -0.35 + i * (PI + 0.7) / 33.0  # kaari talon takaa ja sivuilta
		var d := rng.randf_range(15.0, 21.0)
		var pp := Vector3(cos(a) * d, 0, -4.0 - sin(a) * d * 0.75 + (5.0 if absf(cos(a)) > 0.75 else 0.0))
		_kuusi(e, pp, rng.randf_range(7.0, 12.0), rng)
	for pp: Vector3 in [Vector3(-9.5, 0, 1.5), Vector3(-11.5, 0, 5.5), Vector3(10.0, 0, 2.0), Vector3(12.5, 0, 6.5)]:
		_kuusi(e, pp, rng.randf_range(6.0, 9.0), rng)
	var kp := Vector3(-6.4, 0, 2.6)
	e.lierio(0.05, 0.13, 7.6, kp + Vector3(0, 3.8, 0), Color(0.86, 0.85, 0.8), Vector3(0, 0, 2), 10)
	for i in 9:
		e.laatikko(Vector3(0.09, 0.03, 0.02), kp + Vector3(rng.randf_range(-0.05, 0.05), 0.5 + i * 0.45, 0.11 - i * 0.004), Color(0.12, 0.12, 0.12))
	for i in 30:  # latvus: pieniä pystyyn venytettyjä lehtipilviä, leveimmillään keskeltä ja kapenee latvaan
		var u := i / 29.0
		var a := i * 2.4
		var sade := sin(lerpf(0.5, PI, u)) * 1.5 * rng.randf_range(0.5, 1.0)
		var rr := lerpf(0.75, 0.4, u) * rng.randf_range(0.8, 1.15)
		e.pallo(rr, kp + Vector3(cos(a) * sade - 0.13, lerpf(3.3, 8.3, u), sin(a) * sade), Color(0.14, 0.3, 0.13).lerp(Color(0.22, 0.4, 0.16), rng.randf()), Vector3(1.0, 1.35, 1.0))
	e.valmis(h, "Piha")
	_ruoho(h, rng)


static func _kuusi(e: S.Era, p: Vector3, korkeus: float, rng: RandomNumberGenerator) -> void:
	var c := Color(0.05, 0.12, 0.08).lerp(Color(0.09, 0.18, 0.1), rng.randf())
	e.lierio(0.08, 0.14, korkeus * 0.25, p + Vector3(0, korkeus * 0.125, 0), Color(0.16, 0.12, 0.09), Vector3.ZERO, 6)
	for k in 5:
		var u := k / 4.0
		var kh := korkeus * lerpf(0.34, 0.24, u)
		e.lierio(0.0, korkeus * lerpf(0.2, 0.07, u), kh, p + Vector3(0, korkeus * lerpf(0.3, 0.88, u), 0), c.lightened(0.03 * k), Vector3.ZERO, 8)


## Ruohotuppaat nurmen reunoille (sokkelin, portaiden ja polun vierille) ja harvakseltaan pihalle: yksi MultiMesh.
## Hahmojen seisomapaikkojen ja polun kohdalla ei tuppaita (kengät eivät huku heinään).
static func _ruoho(h: Node3D, rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 7:
		var a := TAU * k / 7.0 + rng.randf() * 0.5
		var u := Vector3(cos(a), 0, sin(a))
		var s := Vector3(-u.z, 0, u.x) * 0.035
		var tyvi := u * rng.randf_range(0.02, 0.1)
		var yla := tyvi + u * rng.randf_range(0.08, 0.26) + Vector3.UP * rng.randf_range(0.65, 1.05)
		var vali := tyvi.lerp(yla, 0.55) - u * 0.03
		for t: Array in [[tyvi - s, 0.0], [tyvi + s, 0.0], [vali + s * 0.8, 0.55], [tyvi - s, 0.0], [vali + s * 0.8, 0.55], [vali - s * 0.8, 0.55],
				[vali - s * 0.8, 0.55], [vali + s * 0.8, 0.55], [yla, 1.0]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0, t[1]))
			st.add_vertex(t[0])
	var paikat: Array[Vector3] = []
	var hahmot := [Vector2(-1.2, 1.65), Vector2(-0.35, 1.95), Vector2(1.5, 1.7)]
	var yrita := func(x: float, z: float) -> void:
		if absf(x) < 0.75 and z > 1.0:
			return  # polku
		if absf(x) < PORRAS_X + 0.05 and z < 1.15:
			return  # portaat
		if x > -1.9 and x < -1.0 and z > 0.4 and z < 1.1:
			return  # lahjapöytä
		for hp: Vector2 in hahmot:
			if Vector2(x, z).distance_to(hp) < 0.55:
				return
		paikat.append(Vector3(x, 0, z))
	for i in 150:  # sokkelin ja penkkien vieri
		yrita.call(rng.randf_range(-4.3, 4.3), rng.randf_range(0.5, 0.72))
	for i in 60:  # portaiden ja polun reunat
		var sx := -1.0 if i % 2 == 0 else 1.0
		yrita.call(sx * rng.randf_range(0.78, 1.1), rng.randf_range(0.1, 5.0))
	for i in 420:  # piha
		yrita.call(rng.randf_range(-9.0, 9.0), rng.randf_range(0.8, 9.0))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = paikat.size()
	for i in paikat.size():
		var k := rng.randf_range(0.07, 0.16)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(0.16, k, 0.16)), paikat[i]))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Ruoho"
	mi.multimesh = mm
	mi.material_override = B.shader_mat("res://shaders/mini_ruoho.gdshader", {"tyvi": Color(0.1, 0.2, 0.07), "karki": Color(0.3, 0.45, 0.18), "tuuli": 0.04})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.add_child(mi)


## Julkisivu ja talon runko: harkkosokkeli, punamullattu pystylaudoitus peiterimoin, valkoiset nurkka- ja vesilaudat,
## räystäs kouruineen ja syöksytorvineen, pelti­katto ja päädyt. Ovi- ja ikkuna-aukot ovat oikeita aukkoja.
static func _julkisivu(h: Node3D, kyltti: AABB) -> void:
	var lauta := K.tapetti(PUNAMULTA, PUNAMULTA, PUNAMULTA, 2, RIMA, 0.2)
	var valko := K.emali(VALKO)
	var ix0 := IKK_X - IKK_AUKKO.x / 2.0
	var ix1 := IKK_X + IKK_AUKKO.x / 2.0
	var iy0 := IKK_Y - IKK_AUKKO.y / 2.0
	var iy1 := IKK_Y + IKK_AUKKO.y / 2.0
	_seina(h, Vector3(-TALO_X, SOKKELI, -0.15), Vector3(TALO_X, TALO_H, 0), lauta,
		[[-ix1, -ix0, iy0, iy1], [-UOVI_X - 0.1, UOVI_X + 0.1, SOKKELI, UOVI_Y + 0.12], [ix0, ix1, iy0, iy1]])
	_seina(h, Vector3(-TALO_X, SOKKELI, TALO_Z), Vector3(-TALO_X + 0.15, TALO_H, -0.15), lauta)
	_seina(h, Vector3(TALO_X - 0.15, SOKKELI, TALO_Z), Vector3(TALO_X, TALO_H, -0.15), lauta)
	_seina(h, Vector3(-TALO_X, SOKKELI, TALO_Z - 0.15), Vector3(TALO_X, TALO_H, TALO_Z), lauta)
	var harkko := K.tapetti(Color(0.34, 0.34, 0.33), Color(0.52, 0.52, 0.5), Color(0.45, 0.45, 0.44), 5, 0.6, 0.3)
	_pala(h, Vector3(-TALO_X - 0.03, -0.05, -0.15), Vector3(TALO_X + 0.03, SOKKELI, 0.05), harkko)
	_pala(h, Vector3(-TALO_X - 0.03, -0.05, TALO_Z - 0.18), Vector3(-TALO_X + 0.15, SOKKELI, -0.15), harkko)
	_pala(h, Vector3(TALO_X - 0.15, -0.05, TALO_Z - 0.18), Vector3(TALO_X + 0.03, SOKKELI, -0.15), harkko)
	# Vesilauta sokkelin päällä (viisto) ja sen alla suora lauta.
	_laat(h, Vector3(-TALO_X - 0.05, SOKKELI - 0.01, 0), Vector3(TALO_X + 0.05, SOKKELI + 0.09, 0.03), valko)
	S.laatikko(h, Vector3(TALO_X * 2.0 + 0.12, 0.02, 0.09), Vector3(0, SOKKELI + 0.085, 0.05), valko, Vector3(22, 0, 0))
	for sx: float in [-1.0, 1.0]:
		_laat(h, Vector3(sx * TALO_X, SOKKELI + 0.09, 0), Vector3(sx * (TALO_X - 0.14), TALO_H, 0.032), valko)  # nurkkalaudat
		_laat(h, Vector3(sx * TALO_X, SOKKELI + 0.09, -0.15), Vector3(sx * (TALO_X + 0.032), TALO_H, 0.032), valko)
	_laat(h, Vector3(-TALO_X, TALO_H - 0.14, 0), Vector3(TALO_X, TALO_H, 0.028), valko)  # otsalauta räystään alla
	# Peiterimat lautasaumoissa: yksi verkko. Rimat katkeavat ikkunoiden ja oven vuorilautoihin.
	var e := S.Era.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var k0 := int(ceilf((-TALO_X + 0.16) / RIMA))
	var k1 := int(floorf((TALO_X - 0.16) / RIMA))
	for k in range(k0, k1 + 1):
		var x := k * RIMA
		var valit := [[SOKKELI + 0.1, TALO_H - 0.14]]
		if absf(absf(x) - IKK_X) < IKK_AUKKO.x / 2.0 + 0.12:
			valit = [[SOKKELI + 0.1, iy0 - 0.11], [iy1 + 0.15, TALO_H - 0.14]]
		elif absf(x) < UOVI_X + 0.22:
			valit = [[UOVI_Y + 0.18, TALO_H - 0.14]]
		for v: Array in valit:
			var y0: float = v[0]
			var y1: float = v[1]
			e.laatikko(Vector3(0.045, y1 - y0, 0.02), Vector3(x, (y0 + y1) / 2.0, 0.01), PUNAMULTA.darkened(0.03 + 0.08 * rng.randf()))
	var n := int((-0.3 - TALO_Z) / RIMA)
	for k in n:  # päätyseinät
		for sx: float in [-1.0, 1.0]:
			e.laatikko(Vector3(0.02, TALO_H - SOKKELI - 0.1, 0.045), Vector3(sx * (TALO_X + 0.01), (TALO_H + SOKKELI + 0.1) / 2.0, -0.3 - k * RIMA), PUNAMULTA.darkened(0.03 + 0.08 * rng.randf()))
	e.valmis(h, "Rimat")
	# Räystäs: aluslaudoitus, otsalauta, kouru ja syöksytorvi oikeassa nurkassa.
	_laat(h, Vector3(-TALO_X - 0.45, TALO_H, -0.15), Vector3(TALO_X + 0.45, TALO_H + 0.03, 0.56), valko)
	_laat(h, Vector3(-TALO_X - 0.45, TALO_H - 0.02, 0.56), Vector3(TALO_X + 0.45, TALO_H + 0.17, 0.59), valko)
	var pelti := K.rosteri(Color(0.62, 0.63, 0.63))
	S.osa(h, B.cyl(0.06, 0.06, TALO_X * 2.0 + 0.95, 12), Vector3(0, TALO_H + 0.1, 0.65), pelti, Vector3(0, 0, 90))
	K.putkiketju(h, [Vector3(TALO_X - 0.2, TALO_H + 0.06, 0.65), Vector3(TALO_X - 0.2, TALO_H - 0.2, 0.3), Vector3(TALO_X - 0.2, TALO_H - 0.4, 0.09),
		Vector3(TALO_X - 0.2, 0.35, 0.09), Vector3(TALO_X - 0.2, 0.18, 0.25)], 0.04, pelti, 10)
	# Katto: kaksi lapetta (27 astetta), tumma saumapelti; pystysaumat etulappeella. Päätykolmiot laudoitettu.
	var kulma := 27.0
	var harja_z := TALO_Z / 2.0 - 0.075
	var lape_z := 0.66 - harja_z  # vaakamitta räystäältä harjalle
	var pit := lape_z / cos(deg_to_rad(kulma))
	var nousu := lape_z * tan(deg_to_rad(kulma))
	var katto := K.emali(Color(0.15, 0.16, 0.18))
	var ky := TALO_H + 0.17
	S.laatikko(h, Vector3(TALO_X * 2.0 + 0.9, 0.05, pit), Vector3(0, ky + nousu / 2.0, harja_z + lape_z / 2.0), katto, Vector3(kulma, 0, 0))
	S.laatikko(h, Vector3(TALO_X * 2.0 + 0.9, 0.05, pit), Vector3(0, ky + nousu / 2.0, harja_z - lape_z / 2.0), katto, Vector3(-kulma, 0, 0))
	var se := S.Era.new()
	for k in 17:
		se.laatikko(Vector3(0.03, 0.035, pit), Vector3(-TALO_X - 0.4 + k * 0.55, ky + nousu / 2.0 + 0.04, harja_z + lape_z / 2.0 + 0.015), Color(0.19, 0.2, 0.22), Vector3(kulma, 0, 0))
	se.valmis(h, "Saumat")
	for sx: float in [-1.0, 1.0]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3(sx, 0, 0))
		var hn := (-0.15 - harja_z) * tan(deg_to_rad(kulma))
		for v: Vector3 in [Vector3(0, 0, 0.0), Vector3(0, hn, harja_z + 0.15), Vector3(0, 0, TALO_Z + 0.3)]:
			st.add_vertex(v)
		var paaty := MeshInstance3D.new()
		paaty.name = "Paaty"
		paaty.mesh = st.commit()
		var pm := lauta.duplicate() as ShaderMaterial
		pm.set_shader_parameter("ofs", Vector3(sx * TALO_X, TALO_H, -0.15))
		paaty.material_override = pm
		paaty.position = Vector3(sx * (TALO_X - 0.005), TALO_H, -0.15)
		h.add_child(paaty)
	# Ulko-oven karmi (aukko ±0,55, y 0,5..2,6 kuten ennen), vuorilaudat, otsalauta ja lippa sekä kynnys. Talon numerokyltti
	# ulottuu karmin ja vuorilaudan päälle (kyltin paikka on kohtauksen): ne jäävät kyltin takapinnan taakse.
	var karmi_z := 0.06
	var vuori_z := 0.03
	if kyltti.size.x > 0.0 and kyltti.end.x > -UOVI_X - 0.2 and kyltti.position.x < UOVI_X + 0.2:
		karmi_z = minf(karmi_z, kyltti.position.z - 0.001)
		vuori_z = minf(vuori_z, kyltti.position.z - 0.003)
	for sx: float in [-1.0, 1.0]:
		_laat(h, Vector3(sx * UOVI_X, SOKKELI, -0.15), Vector3(sx * (UOVI_X + 0.1), UOVI_Y + 0.05, karmi_z), valko)
		_laat(h, Vector3(sx * (UOVI_X + 0.1), SOKKELI + 0.09, 0), Vector3(sx * (UOVI_X + 0.2), UOVI_Y + 0.05, vuori_z), valko)
	_laat(h, Vector3(-UOVI_X - 0.1, UOVI_Y, -0.15), Vector3(UOVI_X + 0.1, UOVI_Y + 0.12, karmi_z), valko)
	_laat(h, Vector3(-UOVI_X - 0.24, UOVI_Y + 0.05, 0), Vector3(UOVI_X + 0.24, UOVI_Y + 0.17, 0.035), valko)
	# Lippa ei heitä varjoa: kuistin lampun varjokartta piirsi siitä rimoitukseen sahalaitaisen raidan.
	_varjoton(S.laatikko(h, Vector3(UOVI_X * 2.0 + 0.58, 0.02, 0.1), Vector3(0, UOVI_Y + 0.175, 0.05), valko, Vector3(15, 0, 0)))
	S.puu(h, Vector3(UOVI_X * 2.0, 0.04, 0.2), Vector3(0, E_LATTIA - 0.02, -0.05), Color(0.33, 0.21, 0.12))


## Julkisivun ikkuna (keskikohta c, aukko IKK_AUKKO): karmi, vuorilaudat, vesipelti, ristipuitteet ja lasi. Lasin takana
## valaistu huone: hehkuva takaseinä (x0..x1), laskostetut verhot ja kappa, ikkunalaudalla pelargonia ja halutessa
## ikkunalamppu.
static func _ulkoikkuna(h: Node3D, c: Vector3, x0: float, x1: float, lamppu: bool) -> void:
	var valko := K.emali(VALKO)
	var w := IKK_AUKKO.x
	var hh := IKK_AUKKO.y
	for sx: float in [-1.0, 1.0]:
		_laat(h, c + Vector3(sx * w / 2.0, -hh / 2.0, -0.15), c + Vector3(sx * (w / 2.0 - 0.045), hh / 2.0, 0.012), valko)
		_laat(h, c + Vector3(sx * w / 2.0, -hh / 2.0 - 0.1, 0), c + Vector3(sx * (w / 2.0 + 0.1), hh / 2.0, 0.03), valko)
	for sy: float in [-1.0, 1.0]:
		_laat(h, c + Vector3(-w / 2.0, sy * hh / 2.0, -0.15), c + Vector3(w / 2.0, sy * (hh / 2.0 - 0.045), 0.012), valko)
	_laat(h, c + Vector3(-w / 2.0 - 0.13, hh / 2.0, 0), c + Vector3(w / 2.0 + 0.13, hh / 2.0 + 0.12, 0.034), valko)
	_varjoton(S.laatikko(h, Vector3(w + 0.34, 0.02, 0.1), c + Vector3(0, hh / 2.0 + 0.125, 0.05), valko, Vector3(15, 0, 0)))
	_laat(h, c + Vector3(-w / 2.0 - 0.1, -hh / 2.0 - 0.1, 0), c + Vector3(w / 2.0 + 0.1, -hh / 2.0 - 0.02, 0.03), valko)
	S.laatikko(h, Vector3(w + 0.24, 0.012, 0.12), c + Vector3(0, -hh / 2.0 - 0.012, 0.05), K.rosteri(Color(0.72, 0.72, 0.7)), Vector3(18, 0, 0))
	# Puitteet: keskikarmi, kaksi puitetta kehyksineen ja välipuite ylhäällä.
	var gy := hh / 2.0 - 0.045
	var gx := w / 2.0 - 0.045
	_laat(h, c + Vector3(-0.028, -gy, -0.07), c + Vector3(0.028, gy, 0.0), valko)
	for sx: float in [-1.0, 1.0]:
		var a := 0.028
		var b := gx
		_laat(h, c + Vector3(sx * a, -gy, -0.06), c + Vector3(sx * (a + 0.035), gy, -0.02), valko)
		_laat(h, c + Vector3(sx * (b - 0.035), -gy, -0.06), c + Vector3(sx * b, gy, -0.02), valko)
		for y: Array in [[-gy, -gy + 0.04], [gy - 0.04, gy], [gy * 0.32, gy * 0.32 + 0.03]]:
			_laat(h, c + Vector3(sx * a, y[0], -0.06), c + Vector3(sx * b, y[1], -0.02), valko)
	S.laatikko(h, Vector3(gx * 2.0, gy * 2.0, 0.004), c + Vector3(0, 0, -0.045), K.lasi(Color(0.75, 0.85, 0.95), 0.14))
	# Sisällä: lämmin valaistu seinä, verhot ja kappa, ikkunalauta kasveineen. Mikään ei heitä varjoa.
	var sis := Node3D.new()
	sis.name = "IkkunanTakana"
	h.add_child(sis)
	_laat(sis, Vector3(x0, 0.6, -0.62), Vector3(x1, 3.1, -0.6), K.hehku(Color(1.0, 0.78, 0.46), 1.0))
	_laat(sis, Vector3(x0, 0.6, -0.6), Vector3(x1, c.y - hh / 2.0 - 0.02, -0.33), K.hehku(Color(0.75, 0.5, 0.28), 0.5))  # huonekalujen tumma vyö
	var verho := K.hehku(Color(1.0, 0.92, 0.76), 0.85)
	for sx: float in [-1.0, 1.0]:
		var vm := MeshInstance3D.new()
		vm.mesh = S._laskokset(0.36, hh - 0.1)
		vm.material_override = verho
		vm.position = c + Vector3(sx * (gx - 0.15), gy, -0.13)
		sis.add_child(vm)
	var kappa := MeshInstance3D.new()
	kappa.mesh = S._laskokset(w - 0.06, 0.22)
	kappa.material_override = K.hehku(Color(1.0, 0.86, 0.66), 0.8)
	kappa.position = c + Vector3(0, gy, -0.105)
	sis.add_child(kappa)
	_laat(sis, c + Vector3(-gx, -gy - 0.03, -0.34), c + Vector3(gx, -gy, -0.075), valko)
	var kasvi := K.kasvi(true)
	kasvi.position = c + Vector3(-0.2 if lamppu else 0.12, -gy, -0.19)
	kasvi.scale = Vector3.ONE * 1.25
	sis.add_child(kasvi)
	if lamppu:
		var lp := c + Vector3(0.2, -gy, -0.2)
		S.osa(sis, B.cyl(0.04, 0.05, 0.02, 14), lp + Vector3(0, 0.01, 0), K.rosteri(MESSINKI))
		S.osa(sis, B.cyl(0.009, 0.012, 0.2, 8), lp + Vector3(0, 0.11, 0), K.rosteri(MESSINKI))
		S.osa(sis, B.cyl(0.06, 0.11, 0.14, 20), lp + Vector3(0, 0.26, 0), K.hehku(Color(1.0, 0.86, 0.56), 2.4))
	_varjoton(sis)


## Kuistin portaat (kolme askelmaa, nousu ja etenemä kuten ennen: ylin taso y 0,5) harmaaksi maalatuista laudoista, kulunut
## kulkukohta keskellä, ja valkoiset pinnakaiteet molemmin puolin. Kaiteen kaltevuus lasketaan askelmien nokkaviivasta.
static func _portaat(h: Node3D) -> void:
	var maali := K.lattia(2, Color(0.44, 0.45, 0.44), Color(0.5, 0.4, 0.3), 0.12)
	for i in 3:
		var top := SOKKELI - i * ASKEL_H
		var z0 := 0.05 + i * ASKEL_Z if i > 0 else 0.05
		var z1 := (i + 1) * ASKEL_Z
		_pala(h, Vector3(-PORRAS_X, 0, z0 - 0.05 if i > 0 else 0.05), Vector3(PORRAS_X, top - 0.035, z1), maali)
		_pala(h, Vector3(-PORRAS_X - 0.02, top - 0.035, i * ASKEL_Z), Vector3(PORRAS_X + 0.02, top, z1 + 0.025), maali)
	var valko := K.emali(VALKO)
	var kalt := -ASKEL_H / ASKEL_Z  # nokkaviivan dy/dz
	var kaide := func(z: float) -> float:  # käsijohteen yläpinnan korkeus kohdassa z
		return SOKKELI + 0.92 + kalt * (z - 0.12)
	var askel := func(z: float) -> float:  # askelman pinta kohdassa z
		return SOKKELI - floorf(z / ASKEL_Z) * ASKEL_H
	var za := 0.12
	var zb := 0.98
	for sx: float in [-1.0, 1.0]:
		var x := sx * (PORRAS_X - 0.05)
		for z: float in [za, zb]:
			var y0: float = askel.call(z)
			var y1: float = float(kaide.call(z)) + 0.03
			_laat(h, Vector3(x - 0.035, y0, z - 0.035), Vector3(x + 0.035, y1, z + 0.035), valko)
			S.osa(h, B.cyl(0.0, 0.05, 0.035, 4), Vector3(x, y1 + 0.0175, z), valko, Vector3(0, 45, 0))
		# Käsijohde ja alajuoksu samalla kaltevuudella.
		var pit := sqrt((zb - za) * (zb - za) + (kalt * (zb - za)) * (kalt * (zb - za)))
		var kulma := rad_to_deg(atan(-kalt))
		var zk := (za + zb) / 2.0
		S.laatikko(h, Vector3(0.09, 0.04, pit + 0.1), Vector3(x, float(kaide.call(zk)) - 0.02, zk), valko, Vector3(kulma, 0, 0))
		S.laatikko(h, Vector3(0.05, 0.04, pit - 0.07), Vector3(x, float(kaide.call(zk)) - 0.74, zk), valko, Vector3(kulma, 0, 0))
		var z := za + 0.115
		while z < zb - 0.08:
			var y1: float = float(kaide.call(z)) - 0.04
			var y0: float = float(kaide.call(z)) - 0.74
			_laat(h, Vector3(x - 0.013, y0, z - 0.013), Vector3(x + 0.013, y1, z + 0.013), valko)
			z += 0.105
	var matto := S.kuramatto(Vector2(0.72, 0.24), Color(0.5, 0.38, 0.22))
	matto.position = Vector3(0, SOKKELI, 0.2)
	h.add_child(matto)
	_pehmea(matto)


## Lippa oven yllä konsolien varassa ja sen etukulmasta riippuva kukka-amppeli. Konsolit ovat talon numerokyltin ja lampun
## ulkopuolella (vähintään x ±1,3; kyltin reunasta 6 cm), eikä tolppia ole: ne peittäisivät pelikamerasta lahjapöydän.
## Amppeli riippuu lipan vasemmasta etukulmasta lyhyissä ketjuissa: pelikamerasta se jää kyltin vasemmalle puolelle ja
## ikkunan yläpuolelle.
static func _katos(h: Node3D, kyltti: AABB) -> void:
	var valko := K.emali(VALKO)
	var konsoli := 1.3
	if kyltti.size.x > 0.0:
		konsoli = maxf(konsoli, maxf(absf(kyltti.position.x), absf(kyltti.end.x)) + 0.035 + 0.06)
	konsoli = minf(konsoli, IKK_X - IKK_AUKKO.x / 2.0 - 0.13 - 0.05)  # ikkunan otsalaudan sisäpuolelle
	var kx := konsoli + 0.12
	var z1 := 1.12
	var y_taka := 3.08
	var y_etu := 2.9
	var kulma := rad_to_deg(atan((y_taka - y_etu) / z1))
	var pit := sqrt(z1 * z1 + (y_taka - y_etu) * (y_taka - y_etu))
	# Aluslaudoitus hieman taitettua valkoista: lamppu on puolen metrin päässä sen alla ja puhdas valkoinen paloi puhki.
	S.laatikko(h, Vector3(kx * 2.0, 0.03, pit), Vector3(0, (y_taka + y_etu) / 2.0, z1 / 2.0), K.emali(Color(0.8, 0.79, 0.75)), Vector3(kulma, 0, 0))
	S.laatikko(h, Vector3(kx * 2.0 + 0.06, 0.025, pit + 0.06), Vector3(0, (y_taka + y_etu) / 2.0 + 0.03, z1 / 2.0 + 0.01), K.emali(Color(0.15, 0.16, 0.18)), Vector3(kulma, 0, 0))
	_laat(h, Vector3(-kx - 0.02, y_etu - 0.09, z1 - 0.01), Vector3(kx + 0.02, y_etu + 0.03, z1 + 0.02), valko)
	for sx: float in [-1.0, 1.0]:
		var x := sx * konsoli
		# Konsolit eivät heitä varjoa: lamppu on aivan oikean konsolin vieressä, ja varjokartta piirsi siitä seinään tumman läiskän.
		_varjoton(S.laatikko(h, Vector3(0.07, 0.07, pit), Vector3(x, (y_taka + y_etu) / 2.0 - 0.05, z1 / 2.0), valko, Vector3(kulma, 0, 0)))  # sivupalkki
		_varjoton(_laat(h, Vector3(x - 0.035, 2.2, 0.0), Vector3(x + 0.035, y_taka - 0.06, 0.06), valko))  # seinäpuu
		var a := Vector3(x, 2.26, 0.05)
		var b := Vector3(x, y_etu - 0.1, z1 - 0.14)
		var tuki := S.laatikko(h, Vector3(0.06, 0.06, a.distance_to(b)), (a + b) / 2.0, valko)  # vinotuki
		tuki.rotation_degrees.x = -rad_to_deg(atan2(b.y - a.y, b.z - a.z))
		_varjoton(tuki)
	# Amppeli vasemmassa etukulmassa: koukku, kolme ketjua, ruukku ja riippuvat kukat (pienet lehdet tiheässä, ei isoja palloja).
	var ap := Vector3(-(kx - 0.1), y_etu - 0.09, z1 - 0.06)
	var rp := ap + Vector3(0, -0.3, 0)
	var musta := B.mat(Color(0.1, 0.1, 0.1))
	S.osa(h, B.cyl(0.006, 0.006, 0.03, 6), ap + Vector3(0, 0.015, 0), musta)
	for k in 3:
		var a := k * TAU / 3.0 + 0.5
		K.putki(h, ap, rp + Vector3(cos(a) * 0.14, 0.06, sin(a) * 0.14), 0.003, musta, 5)
	S.osa(h, B.cyl(0.15, 0.09, 0.13, 18), rp, B.mat(Color(0.45, 0.27, 0.16)))
	var e := S.Era.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 46:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.03, 0.18)
		var y := 0.1 - d * rng.randf_range(0.1, 1.4)
		e.pallo(rng.randf_range(0.028, 0.045), rp + Vector3(cos(a) * d, y, sin(a) * d), Color(0.13, 0.33, 0.13).lerp(Color(0.27, 0.48, 0.2), rng.randf()), Vector3(1.0, 0.7, 1.0))
	for i in 34:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.07, 0.21)
		var y := 0.13 - d * rng.randf_range(0.1, 1.25)  # alin kukka lehtien alareunassa, ei irrallaan niiden alla
		e.pallo(0.019, rp + Vector3(cos(a) * d, y, sin(a) * d), [Color(0.85, 0.3, 0.55), Color(0.95, 0.8, 0.9), Color(0.6, 0.3, 0.75)][i % 3] as Color)
	e.valmis(h, "Amppeli")


## Kuistin irtaimet: vihreä lahjapöytä (pinta = poyta), seinälyhty kohtauksen lampun paikalla ja postilaatikko.
static func _ulkotavarat(h: Node3D, poyta: Vector3, kyltti: AABB) -> void:
	# Pöytä: lautakansi 0,7 x 0,5 (pinta poyta.y), sarjat ja jalat samoilla paikoilla kuin ennen (±0,3, ±0,2).
	var vihrea := Color(0.16, 0.32, 0.26)
	for i in 4:
		S.puu(h, Vector3(0.7, 0.028, 0.121), Vector3(poyta.x, poyta.y - 0.014, poyta.z - 0.1885 + i * 0.1257), vihrea.lightened(0.04 * (i % 2)), Vector3.ZERO, 0.6)
	for sz: float in [-1.0, 1.0]:
		S.puu(h, Vector3(0.6, 0.06, 0.02), Vector3(poyta.x, poyta.y - 0.058, poyta.z + sz * 0.2), vihrea.darkened(0.1))
	for sx: float in [-1.0, 1.0]:
		S.puu(h, Vector3(0.02, 0.06, 0.4), Vector3(poyta.x + sx * 0.3, poyta.y - 0.058, poyta.z), vihrea.darkened(0.1))
		S.puu(h, Vector3(0.02, 0.03, 0.4), Vector3(poyta.x + sx * 0.3, 0.2, poyta.z), vihrea.darkened(0.1))
		for sz: float in [-1.0, 1.0]:
			S.puu(h, Vector3(0.042, poyta.y - 0.028, 0.042), Vector3(poyta.x + sx * 0.3, (poyta.y - 0.028) / 2.0, poyta.z + sz * 0.2), vihrea)
	# Seinälyhty (valo: kohtauksen lamp (0,95, 2,45, 0,35)): taustalevy, varsi, hattu, kehikko ja hehkuvat lasit.
	var lyhty := Node3D.new()
	lyhty.name = "Lyhty"
	lyhty.position = Vector3(0.95, 2.45, 0.0)
	h.add_child(lyhty)
	var musta := K.emali(Color(0.08, 0.08, 0.09))
	_laat(lyhty, Vector3(-0.05, -0.02, 0.02), Vector3(0.05, 0.2, 0.034), musta)
	K.putkiketju(lyhty, [Vector3(0, 0.14, 0.03), Vector3(0, 0.19, 0.1), Vector3(0, 0.17, 0.17)], 0.008, musta)
	S.osa(lyhty, B.cyl(0.012, 0.1, 0.06, 4), Vector3(0, 0.14, 0.17), musta, Vector3(0, 45, 0))
	S.laatikko(lyhty, Vector3(0.11, 0.17, 0.11), Vector3(0, 0.025, 0.17), K.hehku(Color(1.0, 0.88, 0.62), 2.8))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_laat(lyhty, Vector3(sx * 0.058 - 0.006, -0.065, 0.17 + sz * 0.058 - 0.006), Vector3(sx * 0.058 + 0.006, 0.115, 0.17 + sz * 0.058 + 0.006), musta)
	_laat(lyhty, Vector3(-0.066, -0.08, 0.104), Vector3(0.066, -0.062, 0.236), musta)
	_varjoton(lyhty)
	# Postilaatikko numerokyltin alla: vihreä peltilaatikko, viisto kansi, luukun rako ja tyhjä nimikilpi.
	var pl := Vector3(-0.98, 1.58, 0.022)
	if kyltti.size.x > 0.0:
		pl.y = minf(pl.y, kyltti.position.y - 0.3)  # kansi jää kyltin alareunan alle
	var pv := K.emali(Color(0.1, 0.27, 0.2))
	_laat(h, pl + Vector3(-0.15, -0.17, 0), pl + Vector3(0.15, 0.15, 0.1), pv)
	S.laatikko(h, Vector3(0.32, 0.016, 0.135), pl + Vector3(0, 0.158, 0.058), pv, Vector3(14, 0, 0))
	_laat(h, pl + Vector3(-0.11, 0.07, 0.1), pl + Vector3(0.11, 0.085, 0.102), B.mat(Color(0.03, 0.03, 0.03)))
	_laat(h, pl + Vector3(-0.06, -0.06, 0.1), pl + Vector3(0.06, -0.02, 0.102), K.emali(Color(0.93, 0.92, 0.86)))
	S.osa(h, B.cyl(0.008, 0.008, 0.004, 8), pl + Vector3(0, -0.12, 0.102), K.rosteri(), Vector3(90, 0, 0))


## Eteinen oven takana (oma solmu: lattia y = E_LATTIA): lautalattia, kermanvärinen raitatapetti ja kodin boordi,
## naulakko takkeineen vasemmalla seinällä (ovilehti aukeaa sen eteen jäämättä), peili ja puhelinpöytä takaseinällä,
## olohuoneen peiliovi, räsymatto ja riippuva opaalikupu kohtauksen sisävalon paikalla (0, 2,6, -1,4).
static func _eteinen(h: Node3D) -> void:
	var e := Node3D.new()
	e.name = "Eteinen"
	e.position = Vector3(0, E_LATTIA, 0)
	h.add_child(e)
	var tap := K.tapetti(Color(0.9, 0.84, 0.7), Color(0.96, 0.92, 0.82), Color(0.66, 0.6, 0.42), 1, 0.16, 0.04)
	_pala(e, Vector3(EX0 - ST, -0.06, EZ0 - ST), Vector3(EX1 + ST, 0, EZ1), K.lattia(6, LATTIA.darkened(0.12), LATTIA.lightened(0.15), 0.14))
	_pala(e, Vector3(EX0 - ST, EH, EZ0 - ST), Vector3(EX1 + ST, EH + 0.08, EZ1), K.lattia(6, Color(0.88, 0.87, 0.82), Color(0.94, 0.93, 0.89), 0.12))
	var ovi_x := 0.8  # olohuoneen ovi takaseinällä
	_seina(e, Vector3(EX0 - ST, 0, EZ0 - ST), Vector3(EX1 + ST, EH, EZ0), tap, [[ovi_x - 0.45, ovi_x + 0.45, 0.0, 2.04]])
	_seina(e, Vector3(EX0 - ST, 0, EZ0), Vector3(EX0, EH, EZ1), tap)
	_seina(e, Vector3(EX1, 0, EZ0), Vector3(EX1 + ST, EH, EZ1), tap)
	# Julkisivuseinän sisäverhous ulko-oven ympärillä.
	var oy := UOVI_Y + 0.12 - E_LATTIA
	_seina(e, Vector3(EX0, 0, EZ1 - 0.012), Vector3(EX1, EH, EZ1), tap, [[-UOVI_X - 0.1, UOVI_X + 0.1, 0.0, oy]])
	var valko := K.emali(VALKO)
	var aukot := {"taka": [[ovi_x - 0.53, ovi_x + 0.53]], "etu": [[-UOVI_X - 0.1, UOVI_X + 0.1]]}
	_keha(e, EX0, EX1, EZ0, EZ1 - 0.012, 0.0, 0.09, 0.016, valko, aukot)
	_boordi(e, EX0, EX1, EZ0, EZ1 - 0.012, EH)
	S.aseta(e, S.ovi(0.9, 2.04, 1, VALKO, VALKO), Vector3(ovi_x, 0, EZ0), Vector3(0, 0, 1))
	# Naulakko vasemmalla seinällä: sininen takki ovea lähinnä olevassa koukussa, hattuhyllyllä pipo ja huivi.
	var naulakko := K.naulakko(5, Color(0.2, 0.3, 0.48), MANTY)
	S.aseta(e, naulakko, Vector3(EX0, 1.72, -1.9), Vector3(1, 0, 0))
	S.osa(naulakko, B.sphere(0.095, 14), Vector3(0.15, 0.3, 0.1), K.kangas(Color(0.7, 0.16, 0.14), 0, Color(0.85, 0.3, 0.25), Color(0.5, 0.1, 0.1), 0.03)).scale = Vector3(1.0, 0.8, 1.0)
	_laat(naulakko, Vector3(-0.3, 0.229, 0.03), Vector3(-0.02, 0.27, 0.17), K.kangas(Color(0.85, 0.8, 0.65), 1, Color(0.3, 0.4, 0.3), Color(0.6, 0.25, 0.2), 0.04))
	# Kumisaappaat ja kengät naulakon alla.
	var ke := S.Era.new()
	for i in 2:
		var z := -2.2 + i * 0.13
		ke.lierio(0.05, 0.047, 0.3, Vector3(EX0 + 0.1, 0.17, z), Color(0.12, 0.25, 0.16), Vector3.ZERO, 12)
		ke.laatikko(Vector3(0.24, 0.07, 0.095), Vector3(EX0 + 0.17, 0.035, z), Color(0.12, 0.25, 0.16))
		ke.laatikko(Vector3(0.245, 0.012, 0.1), Vector3(EX0 + 0.17, 0.006, z), Color(0.75, 0.72, 0.62))
		var z2 := -1.75 + i * 0.12
		ke.laatikko(Vector3(0.25, 0.06, 0.09), Vector3(EX0 + 0.16, 0.03, z2), Color(0.3, 0.18, 0.1))
		ke.laatikko(Vector3(0.11, 0.05, 0.088), Vector3(EX0 + 0.09, 0.08, z2), Color(0.3, 0.18, 0.1))
	ke.valmis(e, "Kengat")
	# Takaseinä: peili mäntykehyksessä ja puhelinpöytä puhelimineen.
	var px := -0.33
	var peili := StandardMaterial3D.new()
	peili.albedo_color = Color(0.72, 0.8, 0.86)
	peili.metallic = 0.35
	peili.roughness = 0.08
	_laat(e, Vector3(px - 0.2, 0.95, EZ0), Vector3(px + 0.2, 1.95, EZ0 + 0.025), K.puu(MANTY, 1))
	_laat(e, Vector3(px - 0.16, 0.99, EZ0 + 0.025), Vector3(px + 0.16, 1.91, EZ0 + 0.028), peili)
	var pp := K.puhelinpoyta(MANTY.darkened(0.1), false)
	S.aseta(e, pp, Vector3(px, 0, EZ0 + 0.18), Vector3(0, 0, 1))
	var puh := K.puhelin()
	puh.position = Vector3(0, float(pp.get_meta("pinta_y")) + 0.002, 0)
	pp.add_child(puh)
	S.laatikko(pp, Vector3(0.3, 0.002, 0.24), Vector3(0, float(pp.get_meta("pinta_y")) + 0.001, 0), K.pitsi(Color(0.97, 0.96, 0.9), 0.045))  # pitsiliina puhelimen alla
	# Oikea seinä: joutsentaulu ja kenkäpenkki; räsymatto käytävällä (ei oven edessä, jossa avaaja seisoo).
	S.aseta(e, Ravintola.taulu(3, Vector2(0.5, 0.36), MANTY.darkened(0.25)), Vector3(EX1, 1.55, -1.2), Vector3(-1, 0, 0))
	S.puu(e, Vector3(0.3, 0.035, 0.8), Vector3(EX1 - 0.17, 0.4, -1.2), MANTY)
	for sz: float in [-1.0, 1.0]:
		S.puu(e, Vector3(0.28, 0.385, 0.03), Vector3(EX1 - 0.17, 0.1925, -1.2 + sz * 0.36), MANTY.darkened(0.08))
	S.puu(e, Vector3(0.28, 0.02, 0.7), Vector3(EX1 - 0.17, 0.12, -1.2), MANTY.darkened(0.08))
	var matto := K.rasymatto(Vector2(1.5, 0.7), Color(0.62, 0.22, 0.18), Color(0.25, 0.4, 0.6), Color(0.85, 0.8, 0.65))
	matto.position = Vector3(0.15, 0, -1.75)
	matto.rotation.y = PI / 2.0
	e.add_child(matto)
	_pehmea(matto)
	S.aseta(e, S.sahko(1), Vector3(UOVI_X + 0.3, 1.1, EZ1 - 0.012), Vector3(0, 0, -1))
	# Riippuvalaisin: kattokuppi, ketju, messinkihattu ja opaalilasikupu (hehkuu; valo tulee kohtauksen OmniLightista).
	var lp := Vector3(0, 2.6 - E_LATTIA, -1.4)
	var mess := K.rosteri(MESSINKI)
	var lamppu := Node3D.new()
	lamppu.name = "Eteisvalo"
	e.add_child(lamppu)
	S.osa(lamppu, B.cyl(0.045, 0.05, 0.025, 14), Vector3(lp.x, EH - 0.0125, lp.z), mess)
	K.putki(lamppu, Vector3(lp.x, EH - 0.025, lp.z), lp + Vector3(0, 0.14, 0), 0.005, mess, 6)
	S.osa(lamppu, B.cyl(0.03, 0.075, 0.05, 16), lp + Vector3(0, 0.115, 0), mess)
	S.osa(lamppu, B.sphere(0.105, 18), lp, K.hehku(Color(1.0, 0.9, 0.7), 1.8))
	_varjoton(lamppu)


## Ulko-ovi saranasolmuun (lehti x 0..1,04, y 0..2,06, paksuus 0,06, ulkopinta +Z): tummanvihreä peiliovi, yläosassa
## kuusiruutuinen ikkuna, jonka takaa kajastaa eteisen valo, kaksi kohopeiliä, messinkinen potkulevy, painike ja
## pitkä kilpi molemmin puolin sekä sisäpuolella saranat ja ikkunan pitsiverho.
static func _ovilehti(s: Node3D) -> void:
	var w := 1.04
	var hh := 2.06
	var vihrea := Color(0.15, 0.32, 0.26)
	var maali := K.emali(vihrea)
	var syva := K.emali(vihrea.darkened(0.18))
	var mess := K.rosteri(MESSINKI)
	S.laatikko(s, Vector3(w, hh, 0.044), Vector3(w / 2.0, hh / 2.0, 0), syva)
	var lasi0 := 1.2  # ikkunakentän ala- ja yläreuna
	var lasi1 := 1.88
	for sz: float in [-1.0, 1.0]:
		var z0 := sz * 0.022
		var z1 := sz * 0.03
		# Kehys: pystypuut ja vaakapuut (alapuu, välipuu, lukkopuu ja yläpuu).
		for x: Array in [[0.0, 0.13], [w - 0.13, w]]:
			_laat(s, Vector3(x[0], 0, z0), Vector3(x[1], hh, z1), maali)
		for y: Array in [[0.0, 0.2], [0.58, 0.68], [1.06, lasi0], [lasi1, hh]]:
			_laat(s, Vector3(0.13, y[0], z0), Vector3(w - 0.13, y[1], z1), maali)
		# Kohopeilit.
		for y: Array in [[0.2, 0.58], [0.68, 1.06]]:
			_laat(s, Vector3(0.18, float(y[0]) + 0.05, z0), Vector3(w - 0.18, float(y[1]) - 0.05, sz * 0.027), maali)
		# Ikkuna: lämmin kajo ja puitteet (2 x 3 ruutua).
		_laat(s, Vector3(0.13, lasi0, z0), Vector3(w - 0.13, lasi1, sz * 0.0235), K.hehku(Color(1.0, 0.76, 0.46), 0.6))
		_laat(s, Vector3(w / 2.0 - 0.011, lasi0, z0), Vector3(w / 2.0 + 0.011, lasi1, sz * 0.029), maali)
		for k in 2:
			var y := lasi0 + (lasi1 - lasi0) * (k + 1) / 3.0
			_laat(s, Vector3(0.13, y - 0.011, z0), Vector3(w - 0.13, y + 0.011, sz * 0.029), maali)
		# Painike ja pitkä kilpi, avainpesä.
		var kx := w - 0.065
		_laat(s, Vector3(kx - 0.02, 0.9, z1), Vector3(kx + 0.02, 1.12, sz * 0.035), mess)
		K.putkiketju(s, [Vector3(kx, 1.05, sz * 0.034), Vector3(kx, 1.05, sz * 0.078), Vector3(kx - 0.12, 1.05, sz * 0.08)], 0.009, mess)
		S.osa(s, B.cyl(0.011, 0.011, 0.006, 10), Vector3(kx, 0.95, sz * 0.037), K.kromi(), Vector3(90, 0, 0))
	_laat(s, Vector3(0.06, 0.03, 0.03), Vector3(w - 0.06, 0.16, 0.0325), mess)  # potkulevy ulkona
	# Sisäpuoli: pitsiverho ikkunassa ja kolme saranaa saranapuolella.
	S.laatikko(s, Vector3(w - 0.3, lasi1 - lasi0 - 0.03, 0.002), Vector3(w / 2.0, (lasi0 + lasi1) / 2.0, -0.031), K.pitsi(Color(0.97, 0.96, 0.9), 0.04))
	for y: float in [0.25, 1.03, 1.81]:
		S.osa(s, B.cyl(0.011, 0.011, 0.11, 8), Vector3(-0.004, y, -0.034), K.kromi())
