extends RefCounted
## Hoikankankaan sotilaskodin sali ja linjaston kiinteät osat (sotku_game.gd): kuori, takaseinän hyllyt ja keittiön luukku, linjaston
## runko tarjotinkiskoineen, takatiski ja salin kalusteet. Koordinaatit pelin lavastuksesta: linjasto X:n suuntaan, asiakkaat -Z:n
## puolella, takaseinä +Z:ssa (z = Z1), ikkunaseinä +X, ulko-ovi -X-seinässä ja sali jatkuu -Z:aan kameran taakse.
##
## Esikuvat (haettu 2026-12-25; Hoikankankaan sotilaskodin omaa sisäkuvaa ei löytynyt, V-280):
## - Senaatti-kiinteistöt, rakennushistoriaselvitys "Hoikankankaan varuskuntakerho, Kajaani" (2017): varuskunnan keskusryhmä (ruokala,
##   urheilutalo ja sotilaskoti 1967) on punatiiltä, ja saman varuskunnan kerhon sisäpinnat ovat puhtaaksimuurattua tummaksi
##   poltettua punatiiltä ja slammattua tiiltä, kuultokäsiteltyä mäntylautaa, puurima- ja lautakattoja upotetuin valaisimin,
##   vinyylilaattaa ja keittiössä klinkkeriä ja valkoista kaakelia; ikkunapuitteet kuultokäsiteltyä puuta, ympärillä mäntykangas.
## - Yle 74-20226515 (Kajaanin Sotilaskotiyhdistyksen sotilaskoti Vuosangassa): lautakatto loisteputkin, puupaneeliseinä ja puiset
##   tavarahyllyt tiskin takana, teräskantinen linjasto ja lasivitriini, musta irtokirjaintaulu hinnastona, pieni pöytälippu.
## - Yle 3-9638867 (Lappeenrannan sotilaskoti): puutiski ja teräksinen tarjotinhylly, karkkilaatikot, pyörivä postikorttiteline,
##   valkoiset lokerohyllyt ja alakaapit, salissa vaaleat pöydät. Yle 3-11984477: pitkä puutiski, harmaa laikukas lattia ja
##   tarjoilukärry. Yle 3-7835285: ruudulliset pöytäliinat ja vihreät servietit.
## Tuotemerkkejä ei ole: pakkaukset ovat tavarat.gd:n keksittyjä etikettejä.

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Ravintola := preload("res://scripts/ravintola.gd")
const Myymala := preload("res://scripts/myymala.gd")
const Tavarat := preload("res://scripts/tavarat.gd")
const Baaripelit := preload("res://scripts/baaripelit.gd")
const PINTA := preload("res://shaders/sotku_huone.gdshader")

const X0 := -6.15  # oviseinän sisäpinta (-X)
const X1 := 2.65  # ikkunaseinän sisäpinta (+X)
const Z0 := -7.4  # salin päätyseinä (-Z)
const Z1 := 1.55  # takaseinä linjaston takana (+Z)
const H := 2.9  # katon alapinta
const KATTO_KERROS := 1 << 9  # katto omassa kerroksessaan: 0,3 m sen alla olevat yleisvalot tekisivät siihen kirkkaat läikät
const RAJA := -2.6  # henkilökunnan puolen klinkkerilattian reuna (x): takatiskin pään ja kioskihyllyn välissä
const OVI_Z := -2.6  # ulko-oven keskikohta oviseinällä (pelin DOOR_AT)
const IKKUNAT: Array[float] = [-5.7, -3.5, -1.3]  # ikkunoiden keskikohdat (z)
const MANTY := Color(0.66, 0.46, 0.24)  # kuultokäsitelty mänty: hyllyt, listat ja kalusteiden reunat
const SEINA := Color(0.68, 0.53, 0.33)  # takaseinän mäntypaneeli (hyllyjä vaaleampi, etteivät ne huku seinään)
const VIHREA := Color(0.2, 0.38, 0.24)  # sotilaskodin vihreä
const TIKKI := Color(0.5, 0.31, 0.16)  # linjaston petsattu puu


## Salin oma pintavarjostin (shaders/sotku_huone.gdshader): laji 0 tiili, 1 ponttilauta, 2 vinyylilaatta. o = muut uniformit.
static func pinta(laji: int, v1: Color, v2: Color, v3: Color, koko: float, o := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PINTA
	m.set_shader_parameter("laji", laji)
	m.set_shader_parameter("v1", v1)
	m.set_shader_parameter("v2", v2)
	m.set_shader_parameter("v3", v3)
	m.set_shader_parameter("koko", koko)
	for k: String in o:
		m.set_shader_parameter(k, o[k])
	return m


static func _klinkkeri() -> ShaderMaterial:
	return pinta(2, Color(0.5, 0.25, 0.17), Color(0.44, 0.21, 0.14), Color(0.62, 0.58, 0.52), 0.15, {"karheus": 0.5})


static func _teras() -> StandardMaterial3D:
	return K.rosteri(Color(0.72, 0.73, 0.75))


static func _musta() -> StandardMaterial3D:
	return K.emali(Color(0.09, 0.09, 0.1))


# --- Kuori ----------------------------------------------------------------------------------------------------------

## Lattia (vinyylilaatta, henkilökunnan puolella klinkkeri), seinät aukkoineen, lautakatto palkkeineen ja valaisimineen, listat,
## ikkunat verhoineen ja pattereineen, ulko-ovi ja keittiön ovi. luukku = keittiön luukun aukko [x0, x1, y0, y1], tx0..tx1 = linjasto.
static func kuori(p: Node3D, luukku: Array, tx0: float, tx1: float) -> void:
	var t := S.T
	var cx := (X0 + X1) / 2.0
	var cz := (Z0 + Z1) / 2.0
	var laatta := pinta(2, Color(0.67, 0.64, 0.55), Color(0.54, 0.51, 0.44), Color(0.27, 0.25, 0.22), 0.3, {"karheus": 0.36})
	S.pinta(p, Vector3(X1 - X0 + 2.0 * t, 0.1, t - Z0), Vector3(cx, -0.05, (Z0 - t) / 2.0), laatta)
	S.pinta(p, Vector3(RAJA - X0 + t, 0.1, Z1 + t), Vector3((RAJA + X0 - t) / 2.0, -0.05, (Z1 + t) / 2.0), laatta)
	S.pinta(p, Vector3(X1 + t - RAJA, 0.1, Z1 + t), Vector3((X1 + t + RAJA) / 2.0, -0.05, (Z1 + t) / 2.0), _klinkkeri())
	# Kynnyslistat laatan ja klinkkerin rajalla (linjaston alla raja jää sokkelin alle).
	var lista := K.rosteri(Color(0.72, 0.66, 0.48))
	S.laatikko(p, Vector3(X1 - tx1 - 0.02, 0.005, 0.035), Vector3((X1 + tx1 + 0.02) / 2.0, 0.0025, 0.0), lista)
	S.laatikko(p, Vector3(tx0 - 0.02 - RAJA, 0.005, 0.035), Vector3((tx0 - 0.02 + RAJA) / 2.0, 0.0025, 0.0), lista)
	S.laatikko(p, Vector3(0.035, 0.005, Z1), Vector3(RAJA, 0.0025, Z1 / 2.0), lista)

	var manty := pinta(1, SEINA, SEINA, SEINA, 0.095, {"karheus": 0.5, "likaa": 0.05})
	var tiili := pinta(0, Color(0.46, 0.19, 0.13), Color(0.58, 0.27, 0.17), Color(0.66, 0.63, 0.57), 0.285, {"likaa": 0.1})
	var slammi := pinta(0, Color(0.74, 0.72, 0.66), Color(0.8, 0.78, 0.73), Color(0.64, 0.62, 0.57), 0.285, {"likaa": 0.12})
	# Takaseinä: mäntypaneeli, keittiön ovi vasemmassa päässä ja luukku. Aukot matkana ikkunaseinän nurkasta.
	S.seina(p, Vector2(X1, Z1), Vector2(X0, Z1), H, manty, [[0.05, 0.85, 0.0, 2.05], [X1 - float(luukku[1]), X1 - float(luukku[0]), luukku[2], luukku[3]]])
	S.seina(p, Vector2(X0, Z1), Vector2(X0, Z0), H, tiili, [[Z1 - OVI_Z - 0.85, Z1 - OVI_Z + 0.85, 0.0, 2.1]])
	S.seina(p, Vector2(X0, Z0), Vector2(X1, Z0), H, tiili)
	var aukot: Array = []
	for z: float in IKKUNAT:
		aukot.append([z - Z0 - 0.75, z - Z0 + 0.75, 0.85, 2.2])
	S.seina(p, Vector2(X1, Z0), Vector2(X1, Z1), H, slammi, aukot)
	# Jalkalistat ja kattolistat.
	var tumma := Color(0.3, 0.19, 0.1)
	S.lista(p, Vector2(X1, Z1), Vector2(X0, Z1), 0.0, 0.07, 0.014, tumma, [[0.0, 0.95]])
	S.lista(p, Vector2(X0, Z1), Vector2(X0, Z0), 0.0, 0.07, 0.014, tumma, [[Z1 - OVI_Z - 0.97, Z1 - OVI_Z + 0.97]])
	S.lista(p, Vector2(X0, Z0), Vector2(X1, Z0), 0.0, 0.07, 0.014, tumma)
	S.lista(p, Vector2(X1, Z0), Vector2(X1, Z1), 0.0, 0.07, 0.014, tumma)
	for ab: Array in [[Vector2(X1, Z1), Vector2(X0, Z1)], [Vector2(X0, Z1), Vector2(X0, Z0)], [Vector2(X0, Z0), Vector2(X1, Z0)], [Vector2(X1, Z0), Vector2(X1, Z1)]]:
		S.lista(p, ab[0], ab[1], H - 0.045, 0.045, 0.028, MANTY.darkened(0.18))

	# Katto: lakattu mäntylauta kentissä, välissä maalatut betonipalkit ja jokaisessa kentässä loisteputkivalaisimet.
	var katto := pinta(1, Color(0.6, 0.44, 0.26), MANTY, MANTY, 0.12, {"karheus": 0.6})
	S.pinta(p, Vector3(X1 - X0 + 2.0 * t, 0.1, Z1 - Z0 + 2.0 * t), Vector3(cx, H + 0.05, cz), katto).layers = KATTO_KERROS
	for z: float in [-1.2, -5.2]:  # lattiasta ja pöydistä heijastuva tasainen valo kattoon
		var kv := S.valo(p, Vector3(cx, 0.5, z), Color(1.0, 0.95, 0.86), 1.1, 9.0)
		kv.light_cull_mask = KATTO_KERROS
		kv.light_specular = 0.0
	for z: float in [-2.75, -5.0]:
		var palkki := S.laatikko(p, Vector3(X1 - X0, 0.26, 0.24), Vector3(cx, H - 0.13, z), B.mat(Color(0.78, 0.77, 0.72)))
		palkki.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x: float in [1.4, -0.6, -2.6, -4.6]:
		for z: float in [0.2, -1.6, -3.9, -6.2]:
			var v := kattovalaisin()
			v.position = Vector3(x, H, z)
			p.add_child(v)
	# Salin yleisvalo (linjaston valot ovat pelin lavastuksessa): kantama loppuu ennen tiskiä, joten pelin kuva ei muutu.
	for x: float in [1.5, -1.6, -4.6]:
		S.valo(p, Vector3(x, 2.5, -5.4), Color(1.0, 0.95, 0.86), 0.95, 4.4).light_cull_mask &= ~KATTO_KERROS

	# Ikkunat mäntykankaalle, ruutuverhot, patterit ja kukat ikkunalaudoilla.
	var verho := K.kangas(Color(0.94, 0.94, 0.89), 2, VIHREA, Color.WHITE, 0.07)
	for i in IKKUNAT.size():
		var z := IKKUNAT[i]
		S.aseta(p, S.ikkuna(1.5, 1.35, 3, 1, Color(0.45, 0.29, 0.15), {"lauta_c": MANTY}), Vector3(X1, 0.85, z), Vector3(-1, 0, 0))
		S.aseta(p, S.verhot(1.5, 1.35, verho, 0.1, 0.3, Color(0.45, 0.29, 0.15)), Vector3(X1, 0.85, z), Vector3(-1, 0, 0))
		S.aseta(p, K.patteri(1.3), Vector3(X1, 0.0, z), Vector3(-1, 0, 0))
		S.aseta(p, K.kasvi(true), Vector3(X1 - 0.06, 0.85, z - 0.36 + 0.5 * float(i % 2)), Vector3(-1, 0, 0))
		S.aseta(p, K.kasvi(false), Vector3(X1 - 0.06, 0.85, z + 0.4 - 0.62 * float(i % 2)), Vector3(-1, 0, 0))

	# Ulko-ovi: vihreäksi maalattu lasinen pariovi, poistumiskyltti ja kuramatto.
	S.aseta(p, S.pariovi(1.7, 2.1, VIHREA.darkened(0.1), Color(0.9, 0.89, 0.84)), Vector3(X0, 0.0, OVI_Z), Vector3(1, 0, 0))
	S.aseta(p, S.poistumiskyltti("ULOS"), Vector3(X0, 2.43, OVI_Z), Vector3(1, 0, 0))
	S.aseta(p, S.kuramatto(Vector2(1.5, 0.8)), Vector3(X0 + 0.5, 0.0, OVI_Z), Vector3(1, 0, 0))
	# Keittiön ovi takaseinän vasemmassa päässä.
	var kovi := S.ovi(0.8, 2.05, 0, Color(0.78, 0.77, 0.71), Color(0.78, 0.77, 0.71), {"kyltti": "KEITTIÖ", "kyltti_koko": 18})
	S.aseta(p, kovi, Vector3(X1 - 0.45, 0.0, Z1), Vector3(0, 0, -1))
	S.aseta(p, S.sahko(1), Vector3(X1 - 0.98, 1.1, Z1), Vector3(0, 0, -1))


## Katon loisteputkivalaisin: juuri katon pinnassa, runko alaspäin. Valkoinen peltikotelo, opaalilevy ja häikäisysuojan säleet.
static func kattovalaisin() -> Node3D:
	var n := Node3D.new()
	n.name = "Kattovalaisin"
	var runko := K.emali(Color(0.92, 0.92, 0.89))
	S.laatikko(n, Vector3(1.32, 0.06, 0.3), Vector3(0, -0.03, 0), runko)
	S.laatikko(n, Vector3(1.25, 0.012, 0.23), Vector3(0, -0.063, 0), K.hehku(Color(1.0, 0.97, 0.9), 1.5))
	for i in 11:
		S.laatikko(n, Vector3(0.006, 0.026, 0.23), Vector3(-0.6 + i * 0.12, -0.076, 0), runko)
	for sz: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(1.27, 0.03, 0.012), Vector3(0, -0.075, sz * 0.121), runko)
	for g in n.get_children():
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


# --- Takaseinä ------------------------------------------------------------------------------------------------------

## Hyllykkö tavaroineen: sisustus.gd:n avohylly mäntyisenä ja tasoilla tavarat.gd:n pakkauksia (osastot alhaalta ylös).
static func tavarahylly(lev: float, h: float, syv: float, osastot: Array, siemen: int, o := {}) -> Node3D:
	var n := S.avohylly(lev, h, syv, osastot.size(), MANTY, VIHREA, true, false)
	var tasot: Array = n.get_meta("tasot")
	var tv := Tavarat.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	for i in tasot.size():
		var y: float = tasot[i]
		var yla: float = float(tasot[i + 1]) if i + 1 < tasot.size() else h - 0.02
		tv.rivi(Transform3D(Basis.IDENTITY, Vector3(-lev / 2.0 + 0.03, y, syv - 0.012)), lev - 0.06, yla - y - 0.035, syv - 0.05, osastot[i], rng, o)
	tv.valmis(n)
	return n


static func _kattila(p: Node3D, pos: Vector3, r: float, h: float) -> void:
	var m := _teras()
	S.osa(p, B.cyl(r, r, h, 20), pos + Vector3(0, h / 2.0, 0), m)
	S.osa(p, B.cyl(r * 1.03, r * 1.03, 0.012, 20), pos + Vector3(0, h + 0.006, 0), m)
	S.osa(p, B.sphere(0.016, 8), pos + Vector3(0, h + 0.024, 0), _musta())
	for sx: float in [-1.0, 1.0]:
		S.laatikko(p, Vector3(0.045, 0.012, 0.03), pos + Vector3(sx * (r + 0.02), h * 0.78, 0), m)


## Seinähylly kuppipinoille (takapinta z = 0, etu +Z, juuri lattian tasolla hyllyn keskellä): kaksi mäntylautaa kannakkeineen.
## Alalaudan (yläpinta 1,315) kupit asettaa peli; ylälaudalla lautaspinot, lasit ja peltipurkit.
static func kuppihylly(lev := 1.0) -> Node3D:
	var n := Node3D.new()
	n.name = "Kuppihylly"
	var teras := _teras()
	for y: float in [1.3, 1.64]:
		S.puu(n, Vector3(lev, 0.03, 0.25), Vector3(0, y, 0.125), MANTY)
		for sx: float in [-1.0, 1.0]:
			var x := sx * (lev / 2.0 - 0.12)
			S.laatikko(n, Vector3(0.028, 0.2, 0.006), Vector3(x, y - 0.115, 0.003), teras)
			S.laatikko(n, Vector3(0.028, 0.006, 0.21), Vector3(x, y - 0.018, 0.108), teras)
			K.putki(n, Vector3(x, y - 0.2, 0.008), Vector3(x, y - 0.024, 0.19), 0.006, teras, 6)
	var e := S.Era.new()
	var yla := 1.655
	for k in 2:  # lautaspinot
		for j in 9:
			e.lierio(0.1, 0.07, 0.011, Vector3(lev / 2.0 - 0.17 - k * 0.24, yla + 0.006 + j * 0.012, 0.125), Color(0.97, 0.97, 0.94) if j % 2 == 0 else Color(0.88, 0.88, 0.85), Vector3.ZERO, 18)
	for k in 2:  # peltipurkit: kahvi ja tee
		var c: Color = [Color(0.55, 0.14, 0.1), Color(0.16, 0.34, 0.24)][k]
		var px := -lev / 2.0 + 0.075 + k * 0.125
		e.lierio(0.055, 0.055, 0.15 - k * 0.02, Vector3(px, yla + 0.075 - k * 0.01, 0.12), c, Vector3.ZERO, 16)
		e.lierio(0.057, 0.057, 0.012, Vector3(px, yla + 0.156 - k * 0.02, 0.12), Color(0.7, 0.7, 0.68), Vector3.ZERO, 16)
		e.laatikko(Vector3(0.06, 0.05, 0.002), Vector3(px, yla + 0.07 - k * 0.01, 0.1755), Color(0.95, 0.93, 0.85))
	# Alalaudan päässä sokeripala- ja teepussilaatikot (kupit ovat laudan toisessa päässä).
	e.laatikko(Vector3(0.14, 0.07, 0.1), Vector3(-lev / 2.0 + 0.11, 1.35, 0.12), Color(0.2, 0.36, 0.62))
	e.laatikko(Vector3(0.1, 0.002, 0.06), Vector3(-lev / 2.0 + 0.11, 1.386, 0.12), Color(0.95, 0.95, 0.92))
	e.laatikko(Vector3(0.12, 0.05, 0.08), Vector3(-lev / 2.0 + 0.1, 1.41, 0.12), Color(0.8, 0.62, 0.2), Vector3(0, 8, 0))
	e.valmis(n, "Astiat")
	for k in 3:  # juomalasit purkkien ja lautasten välissä
		var lasi := S.osa(n, B.cyl(0.032, 0.027, 0.1, 12), Vector3(-0.06 - k * 0.075, yla + 0.05, 0.14), K.lasi(Color(0.85, 0.93, 0.96), 0.3))
		lasi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Takaseinän kalusteet: luukun puitteet ja terästaso, keittiö luukun takana, kuppihylly, kioskin hyllyt, kello, lehtihylly ja taulu.
## kyltit = pelin kylttien alat [x0, x1, y0, y1] (SOTILASKOTI, hinnasto): hyllyt ja kello sovitetaan niiden ohi. tx0 = linjaston pää.
static func takaseina(p: Node3D, luukku: Array, kyltit: Array, tx0: float) -> void:
	var lx0: float = luukku[0]
	var lx1: float = luukku[1]
	var ly0: float = luukku[2]
	var ly1: float = luukku[3]
	var lcx := (lx0 + lx1) / 2.0
	var lw := lx1 - lx0
	var teras := _teras()
	var puite := MANTY.darkened(0.14)
	# Luukun puitteet samassa kohdassa kuin ennen (kylttien välissä) ja terästaso seinän läpi keittiöön.
	S.puu(p, Vector3(lw + 0.06, 0.06, 0.03), Vector3(lcx, ly1, Z1 - 0.015), puite)
	for x: float in [lx0, lx1]:
		S.puu(p, Vector3(0.05, ly1 - ly0 - 0.03, 0.03), Vector3(x, (ly0 + ly1) / 2.0 - 0.015, Z1 - 0.015), puite)
	S.laatikko(p, Vector3(lw + 0.06, 0.05, 0.5), Vector3(lcx, ly0, Z1 - 0.025), teras)
	for sx: float in [-1.0, 1.0]:
		K.putki(p, Vector3(lcx + sx * 0.6, ly0 - 0.13, Z1 - 0.004), Vector3(lcx + sx * 0.6, ly0 - 0.028, Z1 - 0.2), 0.008, teras, 6)

	# Keittiö luukun takana: kaakeliseinät, klinkkerilattia, teräksinen työtaso, hylly kattiloineen ja loisteputki seinällä.
	var kz := Z1 + S.T
	var kaakeli := K.tapetti(Color(0.93, 0.93, 0.9), Color.WHITE, Color(0.66, 0.67, 0.66), 7, 0.15, 0.06)
	S.pinta(p, Vector3(3.1, 2.7, 0.06), Vector3(lcx, 1.35, kz + 1.33), kaakeli)
	for sx: float in [-1.0, 1.0]:
		S.pinta(p, Vector3(0.06, 2.7, 1.3), Vector3(lcx + sx * 1.52, 1.35, kz + 0.65), kaakeli)
	S.laatikko(p, Vector3(3.1, 0.06, 1.36), Vector3(lcx, 2.62, kz + 0.68), B.mat(Color(0.9, 0.9, 0.87)))
	S.pinta(p, Vector3(3.1, 0.06, 1.36), Vector3(lcx, -0.03, kz + 0.68), _klinkkeri())
	S.laatikko(p, Vector3(2.9, 0.86, 0.56), Vector3(lcx, 0.43, kz + 1.02), K.emali(Color(0.86, 0.86, 0.83)))
	S.laatikko(p, Vector3(2.94, 0.04, 0.6), Vector3(lcx, 0.88, kz + 1.0), teras)
	S.laatikko(p, Vector3(2.3, 0.02, 0.26), Vector3(lcx, 1.5, kz + 1.17), teras)
	for sx: float in [-1.0, 1.0]:
		K.putki(p, Vector3(lcx + sx * 0.9, 1.36, kz + 1.295), Vector3(lcx + sx * 0.9, 1.49, kz + 1.07), 0.007, teras, 6)
	_kattila(p, Vector3(lcx - 0.75, 1.51, kz + 1.16), 0.13, 0.2)
	_kattila(p, Vector3(lcx - 0.38, 1.51, kz + 1.16), 0.11, 0.15)
	_kattila(p, Vector3(lcx + 0.72, 1.51, kz + 1.16), 0.15, 0.24)
	_kattila(p, Vector3(lcx + 0.95, 0.9, kz + 0.98), 0.17, 0.26)
	var e := S.Era.new()
	for j in 7:  # kulhopino hyllyllä
		e.lierio(0.105, 0.06, 0.03, Vector3(lcx + 0.2, 1.525 + j * 0.016, kz + 1.16), Color(0.95, 0.95, 0.92) if j % 2 == 0 else Color(0.86, 0.86, 0.84), Vector3.ZERO, 16)
	# Työtasolla taikinakulho, kaulin, jauhopussi ja pelti paistettuja munkkeja.
	e.lierio(0.2, 0.12, 0.13, Vector3(lcx - 0.75, 0.965, kz + 0.96), Color(0.9, 0.9, 0.88), Vector3.ZERO, 20)
	e.pallo(0.17, Vector3(lcx - 0.75, 1.0, kz + 0.96), Color(0.93, 0.84, 0.62), Vector3(1, 0.42, 1))
	e.lierio(0.028, 0.028, 0.34, Vector3(lcx - 0.3, 0.93, kz + 0.86), Color(0.78, 0.6, 0.36), Vector3(0, 25, 90), 10)
	e.laatikko(Vector3(0.17, 0.25, 0.1), Vector3(lcx - 1.15, 1.025, kz + 1.08), Color(0.95, 0.94, 0.9))
	e.laatikko(Vector3(0.172, 0.07, 0.102), Vector3(lcx - 1.15, 1.03, kz + 1.08), Color(0.16, 0.3, 0.6))
	e.laatikko(Vector3(0.62, 0.016, 0.42), Vector3(lcx + 0.28, 0.908, kz + 0.96), Color(0.5, 0.51, 0.53))
	for ix in 5:
		for iz in 3:
			e.pallo(0.05, Vector3(lcx + 0.05 + ix * 0.115, 0.95, kz + 0.84 + iz * 0.12), Color(0.7, 0.4, 0.15), Vector3(1, 0.72, 1))
	e.valmis(p, "Keittio")
	S.aseta(p, S.loisteputki(1.25), Vector3(lcx, 2.28, kz + 1.3), Vector3(0, 0, -1))
	S.valo(p, Vector3(lcx, 2.0, kz + 0.62), Color(1.0, 0.97, 0.9), 1.0, 2.3)

	# Kuppihylly luukun ja keittiön oven välissä.
	S.aseta(p, kuppihylly(1.0), Vector3(1.12, 0.0, Z1), Vector3(0, 0, -1))

	# Kioskin hyllyt hinnaston alla takatiskin päällä: makeiset ja tupakat. Korkeus kylttien alareunan mukaan.
	var hx0 := tx0 + 0.05
	var hx1 := tx0 + 0.85
	var yla := 1.72
	var kello_x := tx0 - 0.1
	for ky: Array in kyltit:
		if float(ky[0]) < hx1 and float(ky[1]) > hx0:
			yla = minf(yla, float(ky[2]) - 0.04)
		if float(ky[1]) < lx0 + 0.3:
			kello_x = minf(kello_x, float(ky[0]) - 0.27)  # hinnaston oikealla puolella (ruudulla), ei sen päällä
	var korkeus := yla - 0.9
	if korkeus > 0.4:
		var hutch := tavarahylly(hx1 - hx0, korkeus, 0.2, ["makeiset", "tupakka"], 11, {"syvia": 2})
		S.aseta(p, hutch, Vector3((hx0 + hx1) / 2.0, 0.9, Z1), Vector3(0, 0, -1))
	S.aseta(p, K.kahvinkeitin(), Vector3(hx1 + 0.26, 0.9, Z1 - 0.2), Vector3(0, 0, -1))
	S.aseta(p, S.kello(0.17, 16.0 * 60.0 + 4.0), Vector3(kello_x, 2.3, Z1), Vector3(0, 0, -1))

	# Korkea kioskihylly linjaston päässä: limsat, keksit, makeiset, hygienia ja kahvit; päällä pöytälippu.
	var korkea := tavarahylly(1.3, 1.95, 0.3, ["limsa", "keksit", "makeiset", "hygienia", "kahvi"], 23)
	S.aseta(p, korkea, Vector3(tx0 - 0.8, 0.0, Z1), Vector3(0, 0, -1))
	var lippu := S.Era.new()
	var lp := Vector3(tx0 - 1.2, 1.95, Z1 - 0.15)
	lippu.lierio(0.035, 0.045, 0.02, lp + Vector3(0, 0.01, 0), Color(0.72, 0.6, 0.3), Vector3.ZERO, 12)
	lippu.lierio(0.004, 0.004, 0.3, lp + Vector3(0, 0.17, 0), Color(0.72, 0.6, 0.3), Vector3.ZERO, 6)
	lippu.laatikko(Vector3(0.18, 0.11, 0.002), lp + Vector3(-0.095, 0.26, 0), Color(0.97, 0.97, 0.97))
	for sz: float in [-1.0, 1.0]:
		lippu.laatikko(Vector3(0.18, 0.03, 0.0008), lp + Vector3(-0.095, 0.26, sz * 0.0015), Color(0.05, 0.2, 0.55))
		lippu.laatikko(Vector3(0.03, 0.11, 0.0008), lp + Vector3(-0.065, 0.26, sz * 0.0015), Color(0.05, 0.2, 0.55))
	lippu.valmis(p, "Poytalippu")

	# Lehtihylly ja maisemataulu oviseinän puoleisessa päässä.
	S.aseta(p, Myymala.lehtihylly(1.2, 3, 7, false), Vector3(X0 + 1.35, 0.0, Z1), Vector3(0, 0, -1))
	S.aseta(p, Ravintola.taulu(0, Vector2(0.9, 0.6), MANTY.darkened(0.25)), Vector3(X0 + 1.35, 1.95, Z1), Vector3(0, 0, -1))


# --- Linjasto ja takatiski ------------------------------------------------------------------------------------------

## Linjaston runko (x0..x1, etureuna etu_z asiakkaiden puolella, takareuna -etu_z, teräskannen pinta kansi_y): kehys ja peilit
## asiakkaiden puolella, potkulevy, sisäänvedetty sokkeli, teräskansi pyöristetyin etureunoin, tarjotinkisko kannakkeineen ja
## henkilökunnan puolella avoimet hyllyt. Sokkeli on henkilökunnan puolella 12 cm sisempänä (-Z = asiakkaat, +Z = henkilökunta):
## seisovan hahmon varpaat mahtuvat tiskin alle (ennen ne olivat rungon sisällä).
## Osat jäävät perusmuodoiksi omaan solmuunsa (ei S.yhdista), koska hahmot seisovat rungossa kiinni: läpimenotarkistus mittaa
## perusmuodon lähimmästä pinnasta, yhdistetyn verkon pystysuunnassa.
static func linjasto(p: Node3D, x0: float, x1: float, etu_z: float, kansi_y: float) -> void:
	var w := x1 - x0
	var cx := (x0 + x1) / 2.0
	var taka_z := -etu_z
	var syv := taka_z - etu_z
	var teras := K.rosteri(Color(0.74, 0.75, 0.77))
	var sisus := K.emali(Color(0.84, 0.83, 0.78))
	var ala := 0.13  # sokkelin korkeus
	var yla := kansi_y - 0.04  # rungon yläreuna teräskannen alla
	var rh := yla - ala
	var ry := (yla + ala) / 2.0
	# Sokkeli: asiakkaiden puolella 5 cm ja henkilökunnan puolella 12 cm sisempänä.
	S.laatikko(p, Vector3(w - 0.06, ala, syv - 0.17), Vector3(cx, ala / 2.0, (etu_z + 0.05 + taka_z - 0.12) / 2.0), _musta())
	S.puu(p, Vector3(w, 0.03, syv), Vector3(cx, ala + 0.015, 0.0), TIKKI.darkened(0.1))
	S.puu(p, Vector3(w, 0.03, syv), Vector3(cx, yla - 0.015, 0.0), TIKKI.darkened(0.1))
	# Teräskansi samassa kohdassa kuin ennen (pelin tavarat ovat sen päällä) ja pyöristetty etureuna.
	S.laatikko(p, Vector3(w + 0.04, 0.04, syv + 0.06), Vector3(cx, kansi_y - 0.02, 0.0), teras)
	S.osa(p, B.cyl(0.02, 0.02, w + 0.04, 12), Vector3(cx, kansi_y - 0.02, etu_z - 0.03), teras, Vector3(0, 0, 90))
	# Asiakkaiden puoli: taustalevy, kehys (pystypuut ja vaakapuut) ja peilit pystysyin.
	var kenttia := 8
	var kl := w / kenttia
	S.puu(p, Vector3(w - 0.044, rh - 0.06, 0.02), Vector3(cx, ry, etu_z + 0.03), TIKKI.darkened(0.25))
	for i in kenttia + 1:
		var x := clampf(x0 + i * kl, x0 + 0.035, x1 - 0.035)
		S.puu(p, Vector3(0.07, rh - 0.06, 0.02), Vector3(x, ry, etu_z + 0.01), TIKKI)
	S.puu(p, Vector3(w, 0.08, 0.018), Vector3(cx, yla - 0.07, etu_z + 0.011), TIKKI)
	S.puu(p, Vector3(w, 0.1, 0.018), Vector3(cx, ala + 0.08, etu_z + 0.011), TIKKI)
	var py0 := ala + 0.13
	var py1 := yla - 0.11
	for i in kenttia:
		S.puu(p, Vector3(kl - 0.07, py1 - py0, 0.008), Vector3(x0 + (i + 0.5) * kl, (py0 + py1) / 2.0, etu_z + 0.016), TIKKI.lightened(0.12))
	S.laatikko(p, Vector3(w - 0.01, 0.075, 0.004), Vector3(cx, ala + 0.07, etu_z - 0.002), teras)
	# Päädyt.
	for sx: float in [-1.0, 1.0]:
		S.puu(p, Vector3(0.022, rh - 0.06, syv - 0.04), Vector3(cx + sx * (w / 2.0 - 0.011), ry, 0.0), TIKKI)
	# Henkilökunnan puoli: väliseinät, välihylly ja otsalista; hyllyillä astioita ja varastoa.
	for i in range(1, kenttia):
		S.laatikko(p, Vector3(0.02, rh - 0.06, syv - 0.06), Vector3(x0 + i * kl, ry, 0.01), sisus)
	S.laatikko(p, Vector3(w - 0.05, 0.02, syv - 0.1), Vector3(cx, 0.52, 0.02), sisus)
	S.puu(p, Vector3(w, 0.05, 0.02), Vector3(cx, yla - 0.055, taka_z - 0.01), TIKKI)
	var e := S.Era.new()
	var tv := Tavarat.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in kenttia:
		var kx := x0 + (i + 0.5) * kl
		for taso: float in [ala + 0.03, 0.53]:
			match rng.randi() % 5:
				0:  # lautaspinot
					for k in 2:
						for j in 10:
							e.lierio(0.1, 0.07, 0.011, Vector3(kx - 0.11 + k * 0.22, taso + 0.006 + j * 0.012, 0.14), Color(0.97, 0.97, 0.94) if j % 2 == 0 else Color(0.87, 0.87, 0.84), Vector3.ZERO, 16)
				1:  # varatarjottimet
					for j in 7:
						e.laatikko(Vector3(0.42, 0.012, 0.32), Vector3(kx, taso + 0.008 + j * 0.016, 0.1), Color(0.42, 0.24, 0.14) if j % 2 == 0 else Color(0.36, 0.2, 0.12))
				2:  # serviettilaatikot
					for k in 3:
						e.laatikko(Vector3(0.13, 0.1, 0.2), Vector3(kx - 0.15 + k * 0.15, taso + 0.05, 0.16), Color(0.9, 0.9, 0.86))
						e.laatikko(Vector3(0.132, 0.04, 0.202), Vector3(kx - 0.15 + k * 0.15, taso + 0.05, 0.16), VIHREA)
				3:  # kahvi- ja keksipakkaukset
					tv.rivi(Transform3D(Basis.IDENTITY, Vector3(kx - kl / 2.0 + 0.03, taso, taka_z - 0.05)), kl - 0.06, 0.28, 0.22, "kahvi" if taso < 0.4 else "keksit", rng, {"syvia": 2})
				_:  # kuppipinot
					for k in 3:
						for j in 4:
							e.lierio(0.04, 0.03, 0.07, Vector3(kx - 0.14 + k * 0.14, taso + 0.035 + j * 0.05, 0.16), Color(0.96, 0.96, 0.93), Vector3.ZERO, 12)
	e.valmis(p, "Varasto")
	tv.valmis(p)
	# Tarjotinkisko: kolme teräsputkea samassa kohdassa kuin ennen, päätytulpat ja kannakkeet (lattateräs, vinotuki ja seinälevy).
	var kisko := Node3D.new()
	kisko.name = "Tarjotinkisko"
	p.add_child(kisko)
	for k in 3:
		var kz := etu_z - 0.08 - k * 0.07
		S.osa(kisko, B.cyl(0.013, 0.013, w, 10), Vector3(cx, kansi_y - 0.06, kz), teras, Vector3(0, 0, 90))
		for sx: float in [-1.0, 1.0]:
			S.osa(kisko, B.sphere(0.013, 8), Vector3(cx + sx * w / 2.0, kansi_y - 0.06, kz), teras)
	for i in 6:
		var bx := x0 + 0.2 + i * (w - 0.4) / 5.0
		S.laatikko(kisko, Vector3(0.03, 0.008, 0.24), Vector3(bx, kansi_y - 0.077, etu_z - 0.12), teras)
		K.putki(kisko, Vector3(bx, kansi_y - 0.082, etu_z - 0.22), Vector3(bx, kansi_y - 0.3, etu_z - 0.006), 0.008, teras, 6)
		S.laatikko(kisko, Vector3(0.045, 0.3, 0.006), Vector3(bx, kansi_y - 0.19, etu_z - 0.003), teras)
	S.yhdista(kisko)


## Takatiski henkilökunnan takana takaseinää vasten (x0..x1, z 1,07..Z1, taso 0,9): valkoiset laminaattiovet ja laatikostot,
## mäntyinen vedinlista, terästaso ja roiskelevy. Ovien etupinta on 2 cm taempana kuin vanhan laatikon (seisovan hahmon kantapää)
## ja sokkeli sisempänä. Päällä tarjotinpino ja lautasia.
static func takatiski(p: Node3D, x0: float, x1: float) -> void:
	var w := x1 - x0
	var cx := (x0 + x1) / 2.0
	var ez := 1.07  # ovien etupinta
	var teras := K.rosteri(Color(0.74, 0.75, 0.77))
	var valk := K.emali(Color(0.9, 0.89, 0.84))
	S.laatikko(p, Vector3(w - 0.04, 0.1, Z1 - ez - 0.1), Vector3(cx, 0.05, (ez + 0.1 + Z1) / 2.0), _musta())
	S.laatikko(p, Vector3(w, 0.77, Z1 - ez - 0.018), Vector3(cx, 0.485, (ez + 0.018 + Z1) / 2.0), K.emali(Color(0.8, 0.79, 0.74)))
	var kpl := 8
	var ol := w / kpl
	for i in kpl:
		var x := x0 + (i + 0.5) * ol
		if i == 2 or i == 5:  # laatikosto
			for j in 3:
				S.laatikko(p, Vector3(ol - 0.008, 0.226, 0.018), Vector3(x, 0.237 + j * 0.234, ez + 0.009), valk)
				S.puu(p, Vector3(ol - 0.14, 0.022, 0.012), Vector3(x, 0.325 + j * 0.234, ez), MANTY)
		else:
			S.laatikko(p, Vector3(ol - 0.008, 0.694, 0.018), Vector3(x, 0.471, ez + 0.009), valk)
	S.puu(p, Vector3(w, 0.035, 0.03), Vector3(cx, 0.8455, ez + 0.015), MANTY)
	S.laatikko(p, Vector3(w + 0.02, 0.03, Z1 - 1.05), Vector3(cx, 0.885, (1.05 + Z1) / 2.0), teras)
	S.laatikko(p, Vector3(w, 0.08, 0.008), Vector3(cx, 0.94, Z1 - 0.004), teras)
	# Tarjotinpino ja lautaspinot kuppihyllyn alla.
	var e := S.Era.new()
	for k in 7:
		e.laatikko(Vector3(0.45, 0.014, 0.34), Vector3(1.3, 0.908 + k * 0.018, 1.3), Color(0.42, 0.24, 0.14) if k % 2 == 0 else Color(0.37, 0.21, 0.12), Vector3(0, 1.5 * float(k % 3) - 1.5, 0))
	for k in 2:
		for j in 12:
			e.lierio(0.085, 0.06, 0.009, Vector3(0.82 - k * 0.2, 0.905 + j * 0.01, 1.3 + k * 0.06), Color(0.97, 0.97, 0.94) if j % 2 == 0 else Color(0.87, 0.87, 0.84), Vector3.ZERO, 16)
	e.valmis(p, "Tarjottimet")


# --- Sali -----------------------------------------------------------------------------------------------------------

## Salin ruokapöytä (pituus X 1,2 m, syvyys 0,75, kansi 0,74): laminaattikansi mäntyreunoin, musta teräsputkirunko, ruutuliina
## poikittain ja pöydällä serviettiteline, sokerisirotin ja kukka-astia.
static func ruokapoyta(siemen: int) -> Node3D:
	var n := Node3D.new()
	n.name = "Ruokapoyta"
	var lev := 1.2
	var syv := 0.75
	var h := 0.74
	var musta := _musta()
	S.laatikko(n, Vector3(lev - 0.024, 0.026, syv - 0.024), Vector3(0, h - 0.013, 0), K.emali(Color(0.87, 0.84, 0.75)))
	for sz: float in [-1.0, 1.0]:
		S.puu(n, Vector3(lev, 0.03, 0.012), Vector3(0, h - 0.015, sz * (syv / 2.0 - 0.006)), MANTY)
		S.laatikko(n, Vector3(lev - 0.14, 0.03, 0.02), Vector3(0, h - 0.045, sz * (syv / 2.0 - 0.07)), musta)
	for sx: float in [-1.0, 1.0]:
		S.puu(n, Vector3(0.012, 0.03, syv - 0.024), Vector3(sx * (lev / 2.0 - 0.006), h - 0.015, 0), MANTY)
		S.laatikko(n, Vector3(0.02, 0.03, syv - 0.14), Vector3(sx * (lev / 2.0 - 0.07), h - 0.045, 0), musta)
		for sz: float in [-1.0, 1.0]:
			K.putki(n, Vector3(sx * (lev / 2.0 - 0.07), 0.0, sz * (syv / 2.0 - 0.07)), Vector3(sx * (lev / 2.0 - 0.07), h - 0.03, sz * (syv / 2.0 - 0.07)), 0.016, musta, 8)
	S.laatikko(n, Vector3(0.36, 0.003, syv - 0.03), Vector3(0, h + 0.0015, 0), K.kangas(Color(0.95, 0.95, 0.9), 2, VIHREA, Color.WHITE, 0.045))
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var e := S.Era.new()
	var y := h + 0.003
	# Serviettiteline: teräslevyt ja vihreät servietit.
	for sz: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.11, 0.07, 0.003), Vector3(-0.06, y + 0.035, 0.06 + sz * 0.02), Color(0.62, 0.63, 0.65))
	e.laatikko(Vector3(0.12, 0.006, 0.05), Vector3(-0.06, y + 0.003, 0.06), Color(0.62, 0.63, 0.65))
	e.laatikko(Vector3(0.1, 0.09, 0.03), Vector3(-0.06, y + 0.05, 0.06), VIHREA.lightened(0.15))
	# Sokerisirotin.
	e.lierio(0.03, 0.034, 0.1, Vector3(0.07, y + 0.05, 0.08), Color(0.88, 0.9, 0.9), Vector3.ZERO, 12)
	e.lierio(0.012, 0.032, 0.03, Vector3(0.07, y + 0.115, 0.08), Color(0.66, 0.67, 0.69), Vector3.ZERO, 12)
	# Kukka-astia ja kukka.
	var kukka: Color = [Color(0.85, 0.16, 0.18), Color(0.95, 0.78, 0.15), Color(0.92, 0.5, 0.7)][rng.randi() % 3]
	e.lierio(0.03, 0.04, 0.1, Vector3(0.02, y + 0.05, -0.07), Color(0.93, 0.93, 0.9), Vector3.ZERO, 12)
	for k in 3:
		var a := k * TAU / 3.0 + rng.randf()
		var kp := Vector3(0.02 + cos(a) * 0.03, y + 0.2 + 0.03 * k, -0.07 + sin(a) * 0.03)
		e.lierio(0.003, 0.003, 0.12 + 0.03 * k, Vector3(0.02 + cos(a) * 0.015, y + 0.14 + 0.015 * k, -0.07 + sin(a) * 0.015), Color(0.2, 0.45, 0.2), Vector3(sin(a) * 10.0, 0, -cos(a) * 10.0), 5)
		e.pallo(0.022, kp, kukka, Vector3(1, 0.7, 1))
		e.pallo(0.009, kp + Vector3(0, 0.012, 0), Color(0.95, 0.85, 0.3))
	# Joillakin pöydillä kahvikuppi ja munkkilautanen jäljellä.
	if rng.randf() < 0.6:
		var kx := rng.randf_range(0.28, 0.42) * (1.0 if rng.randf() < 0.5 else -1.0)
		Ravintola.kahvikuppi(e, Vector3(kx, y - 0.003, -0.2), rng.randf_range(0.0, 360.0))
		e.lierio(0.08, 0.055, 0.01, Vector3(kx + 0.02, y + 0.003, 0.14), Color(0.96, 0.96, 0.93), Vector3.ZERO, 16)
		e.pallo(0.045, Vector3(kx + 0.02, y + 0.038, 0.14), Color(0.72, 0.42, 0.16), Vector3(1, 0.7, 1))
	e.valmis(n, "Kattaus")
	return n


## Pyörivä postikorttiteline: jalusta, tanko ja neljä kerrosta nelisivuisia lankataskuja kortteineen. Juuri lattialla.
static func korttiteline(siemen := 3) -> Node3D:
	var n := Node3D.new()
	n.name = "Korttiteline"
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	S.osa(n, B.cyl(0.2, 0.23, 0.03, 24), Vector3(0, 0.015, 0), _musta())
	S.osa(n, B.cyl(0.016, 0.016, 1.62, 10), Vector3(0, 0.84, 0), K.kromi())
	S.osa(n, B.sphere(0.03, 12), Vector3(0, 1.66, 0), K.kromi())
	var e := S.Era.new()
	var lanka := Color(0.12, 0.12, 0.13)
	for kerros in 4:
		var y := 0.62 + kerros * 0.27
		for sivu in 4:
			var a := sivu * 90.0 + 12.0
			var b := Basis(Vector3.UP, deg_to_rad(a))
			for k in 2:
				var kanta := Transform3D(b, Vector3(0, y, 0)) * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-10.0)), Vector3((k - 0.5) * 0.125, 0, 0.115))
				var taivas := Color.from_hsv(rng.randf_range(0.5, 0.62), rng.randf_range(0.25, 0.6), rng.randf_range(0.75, 0.95))
				var maa := Color.from_hsv(rng.randf_range(0.08, 0.4), rng.randf_range(0.35, 0.7), rng.randf_range(0.35, 0.75))
				e.b.add(B.boxm(Vector3(0.105, 0.15, 0.004)), kanta * Transform3D(Basis.IDENTITY, Vector3(0, 0.085, 0)), Color(0.97, 0.96, 0.92))
				e.b.add(B.boxm(Vector3(0.093, 0.075, 0.001)), kanta * Transform3D(Basis.IDENTITY, Vector3(0, 0.118, 0.0025)), taivas)
				e.b.add(B.boxm(Vector3(0.093, 0.06, 0.001)), kanta * Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0.0025)), maa)
				e.b.add(B.boxm(Vector3(0.115, 0.006, 0.006)), kanta * Transform3D(Basis.IDENTITY, Vector3(0, 0.035, 0.006)), lanka)
				e.b.add(B.boxm(Vector3(0.115, 0.006, 0.014)), kanta * Transform3D(Basis.IDENTITY, Vector3(0, 0.004, 0.0)), lanka)
			e.b.add(B.boxm(Vector3(0.006, 0.006, 0.12)), Transform3D(b, Vector3(0, y + 0.004, 0)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.06)), lanka)
	e.valmis(n, "Kortit")
	return n


## Astianpalautuskärry seinää vasten (takapinta z = 0, etu +Z): teräsputkirunko, johteet, pyörät ja muutama palautettu tarjotin astioineen.
static func tarjotinkarry() -> Node3D:
	var n := Node3D.new()
	n.name = "Tarjotinkarry"
	var teras := _teras()
	var musta := B.mat(Color(0.12, 0.12, 0.13))
	for sx: float in [-1.0, 1.0]:
		for z: float in [0.04, 0.4]:
			K.putki(n, Vector3(sx * 0.27, 0.09, z), Vector3(sx * 0.27, 1.5, z), 0.012, teras, 8)
			S.osa(n, B.cyl(0.035, 0.035, 0.025, 12), Vector3(sx * 0.27, 0.035, z), musta, Vector3(0, 0, 90))
		for y: float in [0.11, 1.5]:
			K.putki(n, Vector3(sx * 0.27, y, 0.04), Vector3(sx * 0.27, y, 0.4), 0.012, teras, 8)
		for i in 9:
			S.laatikko(n, Vector3(0.022, 0.004, 0.36), Vector3(sx * 0.253, 0.3 + i * 0.13, 0.22), teras)
	for y: float in [0.11, 1.5]:
		K.putki(n, Vector3(-0.27, y, 0.04), Vector3(0.27, y, 0.04), 0.012, teras, 8)
	var e := S.Era.new()
	for i: int in [0, 1, 3, 4, 6]:
		var ty := 0.309 + i * 0.13
		e.laatikko(Vector3(0.49, 0.012, 0.36), Vector3(0, ty, 0.225 + 0.012 * float(i % 2)), Color(0.42, 0.24, 0.14))
		if i % 3 != 2:
			e.lierio(0.08, 0.055, 0.01, Vector3(-0.1, ty + 0.011, 0.22), Color(0.96, 0.96, 0.93), Vector3.ZERO, 14)
			e.lierio(0.04, 0.03, 0.07, Vector3(0.11, ty + 0.041, 0.2), Color(0.96, 0.96, 0.93), Vector3.ZERO, 12)
			e.laatikko(Vector3(0.09, 0.006, 0.09), Vector3(-0.08, ty + 0.02, 0.24), VIHREA.lightened(0.2), Vector3(0, 20, 0))
	e.valmis(n, "Tarjottimet")
	return n


## Salin kalusteet: ruokapöydät tuoleineen kameran takana, sohvaryhmä ja telkkari oviseinän nurkassa, pajatso, ilmoitustaulu,
## naulakko, sammutin, postikorttiteline, astianpalautuskärry, taulut ja viherkasvit. Asiakkaiden kulkualue (jono ovelta tiskille,
## x -6,0..-1,2 ja z -4,0..-0,5) ja pelin kameran näkymä tiskille jäävät tyhjiksi.
static func sali(p: Node3D) -> void:
	var tuolin_puu := Color(0.62, 0.45, 0.26)
	var rng := RandomNumberGenerator.new()
	rng.seed = 19
	var nro := 0
	for paikka: Vector2 in [Vector2(1.3, -4.65), Vector2(-0.65, -4.65), Vector2(-2.6, -4.65), Vector2(1.3, -6.5), Vector2(-0.65, -6.5), Vector2(-2.6, -6.5)]:
		nro += 1
		var poyta := ruokapoyta(40 + nro)
		poyta.position = Vector3(paikka.x, 0.0, paikka.y)
		p.add_child(poyta)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var tuoli := Ravintola.tuoli(1, tuolin_puu, VIHREA, true)
				# Tuolin etu (+Z) pöytään päin; muutama tuoli hieman vinossa tai ulompana.
				var ulos := 0.56 + (rng.randf_range(0.0, 0.1) if rng.randf() < 0.35 else 0.0)
				tuoli.position = Vector3(paikka.x + sx * 0.29, 0.0, paikka.y + sz * minf(ulos, 0.58))
				tuoli.rotation.y = (0.0 if sz < 0.0 else PI) + deg_to_rad(rng.randf_range(-5.0, 5.0))
				p.add_child(tuoli)

	# Sohvaryhmä oviseinän ja päätyseinän nurkassa: sohva seinää vasten (etu +X), nojatuoli pöydän toisella puolella (etu -Z),
	# telkkari päätyseinän telineessä.
	var kangas := K.kangas(Color(0.2, 0.33, 0.25), 0, Color(0.26, 0.39, 0.3), Color(0.16, 0.27, 0.2), 0.018)
	var runko := K.kangas(Color(0.16, 0.26, 0.2), 0, Color(0.2, 0.31, 0.24), Color(0.12, 0.21, 0.16), 0.018)
	S.aseta(p, Ravintola.nahkasohva(2.0, 3, Color(0.22, 0.34, 0.26), false, kangas, runko), Vector3(X0, 0.0, -6.2), Vector3(1, 0, 0))
	S.aseta(p, Ravintola.nahkasohva(0.95, 1, Color(0.22, 0.34, 0.26), false, kangas, runko), Vector3(-4.65, 0.0, -4.62), Vector3(0, 0, -1))
	S.aseta(p, Ravintola.sohvapoyta(Vector2(1.1, 0.6), Color(0.45, 0.3, 0.16), false), Vector3(-4.65, 0.0, -6.2), Vector3(1, 0, 0))
	var lehdet := S.lehtipino(4, 6)
	lehdet.position = Vector3(-4.6, 0.46, -6.35)
	lehdet.rotation.y = 0.4
	p.add_child(lehdet)
	S.aseta(p, Ravintola.telkkari(), Vector3(-4.65, 1.95, Z0), Vector3(0, 0, 1))
	S.aseta(p, S.lattiakasvi(0, 1.45, 4), Vector3(-3.65, 0.0, Z0 + 0.38), Vector3(0, 0, 1))
	S.aseta(p, S.lattiakasvi(1, 1.6, 9), Vector3(X1 - 0.3, 0.0, Z0 + 0.3), Vector3(0, 0, 1))
	# Päätyseinän taulut pöytien kohdalla.
	S.aseta(p, Ravintola.taulu(3, Vector2(0.9, 0.6), MANTY.darkened(0.25)), Vector3(-1.5, 1.6, Z0), Vector3(0, 0, 1))
	S.aseta(p, Ravintola.taulu(0, Vector2(1.0, 0.65), MANTY.darkened(0.25)), Vector3(0.6, 1.6, Z0), Vector3(0, 0, 1))

	# Oviseinä: pajatso sohvan ja oven välissä, sammutin oven pielessä, ilmoitustaulu ja naulakko linjaston puolella.
	var pajatso := Baaripelit.pajatso(p, "PAJATSO")
	pajatso.position = Vector3(X0, 0.0, -4.55)
	pajatso.rotation.y = PI / 2.0
	S.aseta(p, S.sammutin(), Vector3(X0, 0.5, -3.72), Vector3(1, 0, 0))
	S.aseta(p, S.ilmoitustaulu(Vector2(1.1, 0.8), 4, "ILMOITUKSIA"), Vector3(X0, 1.5, -0.85), Vector3(1, 0, 0))
	S.aseta(p, K.naulakko(5), Vector3(X0, 1.65, 0.45), Vector3(1, 0, 0))
	S.aseta(p, S.sahko(1), Vector3(X0, 1.1, -1.55), Vector3(1, 0, 0))
	var teline := korttiteline()
	teline.position = Vector3(X0 + 0.37, 0.0, Z1 - 0.35)
	p.add_child(teline)
	# Ikkunaseinä: astianpalautuskärry linjaston päässä keittiön oven lähellä (pelin kameran kuvan ulkopuolella) ja roskakori
	# ikkunoiden välissä.
	S.aseta(p, tarjotinkarry(), Vector3(X1, 0.0, -0.1), Vector3(-1, 0, 0))
	S.aseta(p, S.roskakori(2, Color(0.35, 0.37, 0.36)), Vector3(X1 - 0.38, 0.0, -4.6), Vector3(-1, 0, 0))
