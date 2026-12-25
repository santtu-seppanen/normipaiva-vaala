extends RefCounted
## Vaalan kunnantalon sali vaalihuoneena (vaalihuone_game.gd, docs/sisatilat.md): huoneen kuori ja vaalikalusteet. Pelin vakiot,
## pysähdyspaikat ja kyltit ovat pelin skriptissä; täällä on vain rakentajia. Sisäkuvaa Vaalan kunnantalosta ei löytynyt, joten sali on
## 1960–80-luvun virastotalon kokoushuone yleisesti: mosaiikkiparketti, maalattu lasikuitutapetti ja lakattu mäntypaneeli, alakatto
## reikälevyistä ja upotetuista loisteputkivalaisimista, isot ikkunat tuuletusikkunoineen, matalat patterit ja verhot.
## Esikuvat (Wikimedia Commons, Category:Polling stations in Finland, haettu 25.12.2026; kuvat scratchpadin lahteet-kansiossa):
## - "Municipal elections 1968 (JOKAÖN3A E03-5).tif": lautakunta pitkän liinoitetun pöydän takana, leimasin ja leimasintyyny pöydällä,
##   seinässä paneeli ja lista.
## - "Election of Folktinget 1970 (JOKABBL3B A78-1).tif": sinkitty, niitattu peltiuurna, saranoitu kansi ja rako, sivuilla kantokahvat.
## - "Valbås och funktionärsbord Natura 2019.jpg" ja "Vallokal Natura 2019.jpg": puurunkoinen koppi levyseinin ja kangasverhoin, jalat
##   auki alhaalta; matalat patterit ikkunoiden alla, kattoplafondit.
## - "Jyväskylä kunnallisvaalit 2017.jpg", "Presidentinvaali 2018.jpg": levykopit jaloilla, kirjoitushylly ja kynä narussa.
## Keksittyä: kunnan vaakuna (vihreä kenttä, kultainen aurinko ja koskiaallot; ei Vaalan oikea tervavenevaakuna), raanu etuseinällä,
## piha ja käytävä.
## Kehys kuten pelissä: takaseinä z = ZT (ikkunat), vasen x = XV (ovi käytävään), oikea x = XO, etuseinä z = ZE kameran takana.
## Käyttö: const Sali := preload("res://scripts/vaalisali.gd")

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const R := preload("res://scripts/radiostudio.gd")
const Ravintola := preload("res://scripts/ravintola.gd")
const SEINA := preload("res://shaders/vaalisali_seina.gdshader")
const LATTIA := preload("res://shaders/sali_lattia.gdshader")

const XV := -6.6
const XO := 6.0
const ZT := -5.9
const ZE := 2.8
const H := 3.2
const T := 0.14          # seinän paksuus
const PANEELI_Y := 0.95  # mäntypaneelin yläreuna
const PANEELI_T := 0.04  # paneelin paksuus seinän pinnasta
const IKKUNAT := [-4.6, -2.4, -0.2]  # ikkunoiden keskikohdat takaseinällä (x)
const IK_W := 1.5
const IK_Y := 1.1        # aukon alareuna
const IK_H := 1.54       # yläreuna 2,64: verhotanko (2,76) jää VAALIHUONE-kyltin (alareuna 2,81) alle
const OVI_Z := -2.7      # oviaukon keskikohta vasemmalla seinällä
const OVI_W := 1.25
const OVI_H := 2.15
const KAYTAVA_X := -9.2  # käytävän takaseinä
const MAA_Y := -0.35     # pihan pinta salin lattiasta
const EI_VARJOA := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
const MANTY := Color(0.66, 0.45, 0.24)   # lakattu mäntypaneeli
const PUU := Color(0.5, 0.33, 0.19)      # kalusteiden ja ovenkarmien petsattu puu
const MAALI := Color(0.87, 0.84, 0.74)
const VALKO := Color(0.93, 0.92, 0.88)
const VERKA := Color(0.15, 0.37, 0.24)

static var _lippumatit := {}


# --- Materiaalit ----------------------------------------------------------------------------------------------------

## Seinä: paneeli_y:n alla mäntypaneeli (0 = pelkkä maali, 100 = pelkkä paneeli).
static func seinamat(paneeli_y := PANEELI_Y, maali := MAALI) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SEINA
	m.set_shader_parameter("maali", maali)
	m.set_shader_parameter("paneeli", MANTY)
	m.set_shader_parameter("paneeli_y", paneeli_y)
	return m


## Sinkitty pelti (uurna): himmeä metalli, ei kromin peiliä.
static func pelti(c := Color(0.64, 0.67, 0.69)) -> StandardMaterial3D:
	return R.muovi(c, 0.4, 0.5)


## Pisteväritetty kangas molemmin puolin (liput). valaistu = false: ikkunan takainen lippu, jota huoneen valot eivät koske.
static func lippumat(valaistu := true) -> StandardMaterial3D:
	if not _lippumatit.has(valaistu):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.9
		if not valaistu:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_lippumatit[valaistu] = m
	return _lippumatit[valaistu]


# --- Huoneen kuori --------------------------------------------------------------------------------------------------

## Seinä kuten sisustus.gd seina, mutta ilman törmäyskappaleita (minipelin lavastus): a -> b on sisäpinnan viiva, huone
## kulkusuunnasta oikealla, aukot = [[u0, u1, y0, y1], ...] matkana a:sta.
static func seina(p: Node3D, a: Vector2, b: Vector2, h: float, mat: ShaderMaterial, aukot := []) -> void:
	var d := (b - a).normalized()
	var ulos := Vector2(d.y, -d.x)
	var pit := a.distance_to(b)
	var pala := func(u0: float, u1: float, y0: float, y1: float) -> void:
		if u1 - u0 < 0.002 or y1 - y0 < 0.002:
			return
		var c := a + d * (u0 + u1) / 2.0 + ulos * T / 2.0
		S.pinta(p, Vector3(absf(d.x) * (u1 - u0) + absf(d.y) * T, y1 - y0, absf(d.y) * (u1 - u0) + absf(d.x) * T), Vector3(c.x, (y0 + y1) / 2.0, c.y), mat)
	var js: Array = aukot.duplicate()
	js.sort_custom(func(m: Array, n: Array) -> bool: return m[0] < n[0])
	var u := -T  # päät nurkkien yli, ettei nurkkaan jää rakoa
	for w: Array in js:
		pala.call(u, w[0], 0.0, h)
		pala.call(w[0], w[1], 0.0, w[2])
		pala.call(w[0], w[1], w[3], h)
		u = w[1]
	pala.call(u, pit + T, 0.0, h)


## Lattia, alakatto valaisimineen, seinät paneeleineen ja listoineen, ikkunat verhoineen ja pattereineen, ovi ja käytävä. Lattian
## ja seinien mitat ovat samat kuin vanhassa laatikkosalissa (lattialaatta 13 x 9 m, katon alapinta 3,2 m).
static func kuori(p: Node3D) -> void:
	var lattia := ShaderMaterial.new()
	lattia.shader = LATTIA
	lattia.set_shader_parameter("v1", Color(0.78, 0.58, 0.33))
	lattia.set_shader_parameter("v2", Color(0.66, 0.46, 0.25))
	lattia.set_shader_parameter("koko", 0.16)
	S.pinta(p, Vector3(13.0, 0.1, 9.0), Vector3(-0.3, -0.05, -1.7), lattia)
	# Alakatto: 60 cm:n reikälevyt, jako alkaa vasemmasta takanurkasta, joten valaisimet (1,2 x 0,6) osuvat ruutuihin.
	var katto := R.levy_mat(Color(0.9, 0.89, 0.84), Color(0.28, 0.27, 0.25))
	katto.set_shader_parameter("ofs", Vector3(-0.3 - XV, 0.0, -1.7 - ZT))
	S.laatikko(p, Vector3(13.0, 0.1, 9.0), Vector3(-0.3, H + 0.05, -1.7), katto)
	for lx: float in [-4.8, -1.8, 1.2, 4.2]:
		for lz: float in [-4.4, -2.0, 0.4, 2.2]:
			var v := R.kattovalaisin(1.2, 0.6)
			v.position = Vector3(lx, H, lz)
			p.add_child(v)
	# Vesikatto: näkymätön varjolevy, jonka räystäs päättyy takaseinään. Aurinko tulee takaseinän takaa ja pääsee sisään vain ikkunoista
	# (läiskät lattiassa z -5,1…-3,8, lautakunnan pöytä on z = 0:ssa), ei käytävän yli eikä seinän ja katon saumasta.
	var vesikatto := S.laatikko(p, Vector3(20.0, 0.05, 10.2), Vector3(-2.0, H + 0.2, -1.1), B.mat(Color.WHITE))
	vesikatto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var sm := seinamat(0.0)
	var aukot := []
	for wx: float in IKKUNAT:
		aukot.append([wx - IK_W / 2.0 - XV, wx + IK_W / 2.0 - XV, IK_Y, IK_Y + IK_H])
	var oz0 := OVI_Z - OVI_W / 2.0
	var oz1 := OVI_Z + OVI_W / 2.0
	seina(p, Vector2(XV, ZT), Vector2(XO, ZT), H + 0.05, sm, aukot)
	seina(p, Vector2(XO, ZT), Vector2(XO, ZE), H + 0.05, sm)
	seina(p, Vector2(XV, ZE), Vector2(XV, ZT), H + 0.05, sm, [[ZE - oz1, ZE - oz0, 0.0, OVI_H]])
	# Etuseinä z = ZE: yksipuolinen, näkyy vain sisältä (pelin kamera on sen takana). Paneeli on tässä seinässä varjostimessa: listoja
	# tai muita kappaleita ei saa olla keskellä (x -3,3…3,3), koska ne näkyisivät kameraan takaapäin.
	var etu := MeshInstance3D.new()
	etu.name = "Etuseina"
	var qm := QuadMesh.new()
	qm.size = Vector2(13.0, 3.3)
	etu.mesh = qm
	var em := seinamat(PANEELI_Y)
	em.set_shader_parameter("ofs", Vector3(0.0, 1.6, 0.0))
	etu.material_override = em
	etu.position = Vector3(-0.3, 1.6, ZE)
	etu.rotation.y = PI
	etu.cast_shadow = EI_VARJOA
	p.add_child(etu)
	# Raanu etuseinällä (keksitty): yksipuolinen pinta, joten sekään ei näy pelin kameraan takaapäin. Raidat vaakaan (pinta käännetty).
	var raanu := MeshInstance3D.new()
	raanu.name = "Raanu"
	var rq := QuadMesh.new()
	rq.size = Vector2(1.9, 1.3)
	raanu.mesh = rq
	raanu.material_override = K.kangas(Color(0.55, 0.14, 0.12), 3, Color(0.8, 0.6, 0.2), Color(0.16, 0.2, 0.3), 0.075)
	raanu.position = Vector3(0.3, 2.05, ZE - 0.008)
	raanu.rotation = Vector3(0.0, PI, PI / 2.0)
	raanu.cast_shadow = EI_VARJOA
	p.add_child(raanu)
	# Mäntypaneeli kolmella seinällä (takaseinällä sama 4 cm:n levy kuin ennen: KANSANÄÄNESTYS-kyltti on sen edessä), yläreunassa lista.
	var pm := seinamat(100.0)
	var lista_c := MANTY.darkened(0.25)
	S.pinta(p, Vector3(XO - XV, PANEELI_Y, PANEELI_T), Vector3((XV + XO) / 2.0, PANEELI_Y / 2.0, ZT + PANEELI_T / 2.0), pm)
	var vz0 := ZT + PANEELI_T
	for osa: Array in [[vz0, oz0 - 0.09], [oz1 + 0.09, ZE]]:
		S.pinta(p, Vector3(PANEELI_T, PANEELI_Y, osa[1] - osa[0]), Vector3(XV + PANEELI_T / 2.0, PANEELI_Y / 2.0, (osa[0] + osa[1]) / 2.0), pm)
	S.pinta(p, Vector3(PANEELI_T, PANEELI_Y, ZE - vz0), Vector3(XO - PANEELI_T / 2.0, PANEELI_Y / 2.0, (vz0 + ZE) / 2.0), pm)
	var oviaukko := [[ZE - oz1 - 0.09, ZE - oz0 + 0.09]]
	for l: Array in [[PANEELI_Y - 0.005, 0.05, PANEELI_T + 0.02, lista_c], [0.0, 0.08, PANEELI_T + 0.014, MANTY.darkened(0.4)]]:
		S.lista(p, Vector2(XV, ZT), Vector2(XO, ZT), l[0], l[1], l[2], l[3])
		S.lista(p, Vector2(XO, ZT), Vector2(XO, ZE), l[0], l[1], l[2], l[3])
		S.lista(p, Vector2(XV, ZE), Vector2(XV, ZT), l[0], l[1], l[2], l[3], oviaukko)
	# Ikkunat: karmi ja puitteet, verhot ikkunalaudan alle (pitkät peittäisivät KANSANÄÄNESTYS-kyltin) ja matala patteri kyltin alla.
	var verho := K.kangas(Color(0.5, 0.57, 0.44), 0, Color(0.64, 0.68, 0.52), Color(0.36, 0.43, 0.33), 0.05)
	for i in IKKUNAT.size():
		var wx: float = IKKUNAT[i]
		S.aseta(p, ikkuna(IK_W, IK_H, i), Vector3(wx, IK_Y, ZT))
		S.aseta(p, S.verhot(IK_W, IK_H, verho, 0.11, 0.34, Color(0.9, 0.89, 0.85)), Vector3(wx, IK_Y, ZT))
		S.aseta(p, patteri(1.3), Vector3(wx, 0.0, ZT + PANEELI_T))
	ovi(p)
	kaytava(p)


## Ikkuna aukkoon w x h (juuri aukon keskellä alareunassa seinän sisäpinnalla, +Z huoneeseen): karmi seinän ulkoreunassa, iso kiinteä
## ruutu ja oikealla kapea tuuletusikkuna painikkeineen, ikkunalauta ja vuorilaudat. Maisema rakennetaan erikseen (maisema).
## kasvi: 0 ja 2 = pelargonia ikkunalaudalla, 1 = viherkasvi.
static func ikkuna(w: float, h: float, kasvi := -1) -> Node3D:
	var n := Node3D.new()
	n.name = "Ikkuna"
	var m := K.emali(VALKO)
	var k := 0.05
	var syv := 0.09
	var zc := -T + syv / 2.0  # karmi z -0,14…-0,05, sisäpuolelle jää 5 cm:n smyygi
	S.laatikko(n, Vector3(w, k, syv), Vector3(0, h - k / 2.0, zc), m)
	S.laatikko(n, Vector3(w, k, syv), Vector3(0, k / 2.0, zc), m)
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(k, h - 2.0 * k, syv), Vector3(sx * (w - k) / 2.0, h / 2.0, zc), m)
	var jako := w / 2.0 - 0.43
	S.laatikko(n, Vector3(0.05, h - 2.0 * k, syv), Vector3(jako, h / 2.0, zc), m)
	var pw := 0.04  # puitteen leveys
	for r: Array in [[-w / 2.0 + k, jako - 0.025, false], [jako + 0.025, w / 2.0 - k, true]]:
		var x0: float = r[0]
		var x1: float = r[1]
		var cx := (x0 + x1) / 2.0
		for sy: float in [-1.0, 1.0]:
			S.laatikko(n, Vector3(x1 - x0, pw, 0.045), Vector3(cx, h / 2.0 + sy * (h / 2.0 - k - pw / 2.0), zc + 0.012), m)
		for sx: float in [-1.0, 1.0]:
			S.laatikko(n, Vector3(pw, h - 2.0 * k - 2.0 * pw, 0.045), Vector3(cx + sx * ((x1 - x0) / 2.0 - pw / 2.0), h / 2.0, zc + 0.012), m)
		var lasi := S.laatikko(n, Vector3(x1 - x0 - 2.0 * pw, h - 2.0 * k - 2.0 * pw, 0.005), Vector3(cx, h / 2.0, zc), K.lasi(Color(0.8, 0.88, 0.94), 0.13))
		lasi.cast_shadow = EI_VARJOA
		if r[2]:
			var px := x0 + pw / 2.0
			S.laatikko(n, Vector3(0.022, 0.11, 0.008), Vector3(px, h * 0.5, zc + 0.039), K.kromi())
			K.putkiketju(n, [Vector3(px, h * 0.5 + 0.02, zc + 0.04), Vector3(px, h * 0.5 + 0.02, zc + 0.075), Vector3(px, h * 0.5 - 0.08, zc + 0.078)], 0.007, K.kromi(), 6)
			for yy: float in [0.3, h - 0.3]:
				S.osa(n, B.cyl(0.008, 0.008, 0.08, 8), Vector3(x1 - 0.002, yy, zc + 0.038), K.kromi())
	# Ikkunalauta: smyygin pohjalla ja 7 cm seinän pinnasta (verhot riippuvat sen edessä z = 0,1:ssä), vuorilaudat seinän pinnassa.
	S.laatikko(n, Vector3(w, 0.028, 0.05), Vector3(0, 0.014, -0.025), m)
	S.laatikko(n, Vector3(w + 0.12, 0.028, 0.07), Vector3(0, 0.014, 0.035), m)
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.06, h + 0.06 - 0.028, 0.015), Vector3(sx * (w / 2.0 + 0.03), (h + 0.06 + 0.028) / 2.0, 0.0075), m)
	S.laatikko(n, Vector3(w + 0.12, 0.06, 0.015), Vector3(0, h + 0.03, 0.0075), m)
	if kasvi >= 0:
		var ruukku := K.kasvi(kasvi != 1)
		ruukku.scale = Vector3.ONE * 0.75
		ruukku.position = Vector3(-0.3 + 0.22 * kasvi, 0.028, 0.02)
		n.add_child(ruukku)
	return n


## Matala levypatteri ikkunan alle (takapinta z = 0 = paneelin pinta, etu +Z): yläreuna 0,44, jotta paneelin kyltti jää näkyviin.
static func patteri(lev := 1.3) -> Node3D:
	var n := Node3D.new()
	n.name = "Patteri"
	var c := Color(0.92, 0.91, 0.87)
	var m := K.emali(c)
	var y0 := 0.13
	var hh := 0.3
	S.laatikko(n, Vector3(lev, hh, 0.05), Vector3(0, y0 + hh / 2.0, 0.06), m)
	var e := S.Era.new()
	var kpl := int(lev / 0.04)
	for i in kpl:
		e.laatikko(Vector3(0.016, hh - 0.03, 0.008), Vector3(-lev / 2.0 + 0.02 + i * (lev - 0.04) / (kpl - 1), y0 + hh / 2.0, 0.089), c.darkened(0.08))
	e.valmis(n, "Rivat")
	S.laatikko(n, Vector3(lev + 0.01, 0.012, 0.07), Vector3(0, y0 + hh + 0.006, 0.055), K.emali(c.darkened(0.12)))
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.03, 0.05, 0.04), Vector3(sx * lev * 0.36, y0 + hh - 0.05, 0.018), m)
	# Termostaatti ja putki lattiaan
	var vy := y0 + hh - 0.05
	S.osa(n, B.cyl(0.022, 0.022, 0.05, 12), Vector3(lev / 2.0 + 0.045, vy, 0.06), K.emali(Color(0.96, 0.96, 0.95)), Vector3(0, 0, 90))
	K.putkiketju(n, [Vector3(lev / 2.0, vy, 0.06), Vector3(lev / 2.0 + 0.015, vy, 0.06), Vector3(lev / 2.0 + 0.015, 0.0, 0.06)], 0.008, K.kromi())
	K.putkiketju(n, [Vector3(-lev / 2.0, y0 + 0.04, 0.06), Vector3(-lev / 2.0 - 0.015, y0 + 0.04, 0.06), Vector3(-lev / 2.0 - 0.015, 0.0, 0.06)], 0.008, K.kromi())
	return n


## Ovi käytävään vasemmassa seinässä: puukarmi ja vuorilaudat, messinkilista kynnyksen paikalla ja auki oleva laakaovi. Lehti on
## saranoitu takaseinän puoleiseen pieleen ja avattu 100° saliin, joten se on poissa äänestäjien reitiltä (z -2,7 ja -3,0).
static func ovi(p: Node3D) -> void:
	var z0 := OVI_Z - OVI_W / 2.0
	var z1 := OVI_Z + OVI_W / 2.0
	for z: float in [z0 + 0.02, z1 - 0.02]:
		S.puu(p, Vector3(T + 0.02, OVI_H, 0.04), Vector3(XV - T / 2.0, OVI_H / 2.0, z), PUU)
	S.puu(p, Vector3(T + 0.02, 0.04, OVI_W - 0.08), Vector3(XV - T / 2.0, OVI_H - 0.02, OVI_Z), PUU)
	# Vuorilaudat: salin puolella paneelia (4 cm) paksummat, käytävän puolella ohuet.
	for v: Array in [[XV + 0.025, 0.05], [XV - T - 0.011, 0.022]]:
		for z: float in [z0 - 0.045, z1 + 0.045]:
			S.puu(p, Vector3(v[1], OVI_H + 0.09, 0.09), Vector3(v[0], (OVI_H + 0.09) / 2.0, z), PUU)
		S.puu(p, Vector3(v[1], 0.09, OVI_W), Vector3(v[0], OVI_H + 0.045, OVI_Z), PUU)
	S.laatikko(p, Vector3(T + 0.02, 0.006, OVI_W - 0.08), Vector3(XV - T / 2.0, 0.0, OVI_Z), Ravintola.messinki())
	var lehti := Node3D.new()
	lehti.name = "Ovilehti"
	lehti.position = Vector3(XV + 0.066, 0.0, z0 + 0.04)
	lehti.rotation_degrees.y = 10.0  # paikallinen +X = lehden suunta saranasta: 10° = saliin ja hieman takaseinää kohti
	p.add_child(lehti)
	var lw := OVI_W - 0.09
	var lh := OVI_H - 0.05
	S.puu(lehti, Vector3(lw, lh, 0.04), Vector3(lw / 2.0 + 0.01, lh / 2.0 + 0.008, 0.0), Color(0.62, 0.42, 0.23))
	for sz: float in [-1.0, 1.0]:
		S.laatikko(lehti, Vector3(0.04, 0.17, 0.006), Vector3(lw - 0.06, 1.02, sz * 0.023), K.kromi())
		K.putkiketju(lehti, [Vector3(lw - 0.06, 1.05, sz * 0.02), Vector3(lw - 0.06, 1.05, sz * 0.065), Vector3(lw - 0.18, 1.05, sz * 0.067)], 0.009, K.kromi())
		S.laatikko(lehti, Vector3(lw - 0.02, 0.18, 0.004), Vector3(lw / 2.0 + 0.01, 0.12, sz * 0.022), K.rosteri())
	for yy: float in [0.25, lh - 0.25]:
		S.osa(lehti, B.cyl(0.011, 0.011, 0.1, 8), Vector3(-0.004, yy, 0.0), K.kromi())


## Käytävän pätkä oven takana (äänestäjät tulevat sieltä): linoleumi, vaaleanvihreät seinät, katto, plafondi ja naulakot takkeineen.
## Katto pitää myös auringon poissa oviaukosta.
static func kaytava(p: Node3D) -> void:
	var x0 := KAYTAVA_X
	var x1 := XV - T
	var z0 := -5.4
	var z1 := -0.6
	var kh := 2.6
	var kx := (x0 + x1) / 2.0
	var kz := (z0 + z1) / 2.0
	S.pinta(p, Vector3(XV - 0.2 - x0 + T, 0.1, z1 - z0 + 2.0 * T), Vector3((x0 - T + XV - 0.2) / 2.0, -0.05, kz), K.lattia(0, Color(0.5, 0.53, 0.46), Color(0.43, 0.46, 0.4), 3.0))
	var km := seinamat(0.0, Color(0.8, 0.84, 0.77))
	S.pinta(p, Vector3(T, kh, z1 - z0 + 2.0 * T), Vector3(x0 - T / 2.0, kh / 2.0, kz), km)
	for z: float in [z0 - T / 2.0, z1 + T / 2.0]:
		S.pinta(p, Vector3(x1 - x0, kh, T), Vector3(kx, kh / 2.0, z), km)
	S.laatikko(p, Vector3(x1 - x0 + T, 0.1, z1 - z0 + 2.0 * T), Vector3(kx - T / 2.0, kh + 0.05, kz), B.mat(Color(0.9, 0.9, 0.87)))
	S.lista(p, Vector2(x0, z1), Vector2(x0, z0), 0.0, 0.08, 0.014, Color(0.4, 0.4, 0.38))
	# Plafondi katossa ja sen valo
	S.osa(p, B.cyl(0.15, 0.15, 0.025, 20), Vector3(kx, kh - 0.0125, OVI_Z), K.emali(VALKO)).cast_shadow = EI_VARJOA
	var kupu := S.osa(p, B.sphere(0.14, 16), Vector3(kx, kh - 0.03, OVI_Z), K.hehku(Color(1.0, 0.96, 0.86), 1.3))
	kupu.scale = Vector3(1.0, 0.5, 1.0)
	kupu.cast_shadow = EI_VARJOA
	S.valo(p, Vector3(kx, kh - 0.35, OVI_Z), Color(1.0, 0.95, 0.85), 0.7, 3.6)
	S.aseta(p, K.naulakko(5, Color(0.2, 0.28, 0.42)), Vector3(x0, 1.62, OVI_Z - 0.5), Vector3(1, 0, 0))
	S.aseta(p, K.naulakko(4, Color(0.46, 0.3, 0.2)), Vector3(x0, 1.62, OVI_Z + 0.55), Vector3(1, 0, 0))


# --- Piha ikkunoiden takana -----------------------------------------------------------------------------------------

## Syksyinen piha takaseinän takana oikeina kappaleina: nurmi ja lehtimatto, hiekkakäytävä, pensaat ja aita ruskassa, koivut, pihlajat
## ja kuuset, salko liehuvine lippuineen (vaalipäivä on liputuspäivä), tie, sänkipelto, metsänreuna ja taivas. Valaisematon eikä heitä
## varjoa. Pelin kamera katsoo ikkunoita yläviistosta (kamera 3,05 m, ikkunan yläreuna 2,64 m), joten siitä näkyy vain maa ja alle
## 2,5 m korkeat asiat 13–80 metrin päässä: ruska on siksi myös pensaissa, aidassa ja maassa, ei vain latvoissa.
static func maisema(p: Node3D) -> Node3D:
	var n := Node3D.new()
	n.name = "Maisema"
	p.add_child(n)
	var zs := ZT - T
	var e := S.Era.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 16101994
	e.laatikko(Vector3(200.0, 0.04, 50.0), Vector3(-12.0, MAA_Y - 0.02, zs - 25.0), Color(0.44, 0.52, 0.27))   # nurmi
	e.laatikko(Vector3(200.0, 0.04, 2.4), Vector3(-12.0, MAA_Y - 0.008, zs - 9.5), Color(0.68, 0.65, 0.58))    # hiekkakäytävä
	e.laatikko(Vector3(200.0, 0.04, 7.0), Vector3(-12.0, MAA_Y - 0.008, zs - 53.5), Color(0.41, 0.41, 0.43))   # maantie
	e.laatikko(Vector3(200.0, 0.04, 44.0), Vector3(-12.0, MAA_Y - 0.02, zs - 79.0), Color(0.74, 0.65, 0.37))   # sänkipelto
	var keltaiset := [Color(0.93, 0.76, 0.16), Color(0.9, 0.66, 0.12), Color(0.86, 0.55, 0.1), Color(0.95, 0.82, 0.25)]
	var punaiset := [Color(0.72, 0.2, 0.1), Color(0.82, 0.36, 0.1), Color(0.6, 0.13, 0.1), Color(0.86, 0.48, 0.12)]
	# Koivut: paikat on valittu niin, että runkoja näkyy pelin kamerasta jokaisesta ikkunasta.
	var koivut := [Vector3(-8.0, 8.5, -13.2), Vector3(-11.2, 9.5, -20.0), Vector3(-13.6, 9.0, -25.5), Vector3(-4.9, 10.0, -17.6), Vector3(-7.2, 9.0, -27.0),
		Vector3(-3.3, 8.0, -11.2), Vector3(-0.9, 8.5, -10.6), Vector3(-1.6, 10.0, -19.5), Vector3(0.7, 9.0, -26.0), Vector3(3.6, 9.5, -14.0), Vector3(7.5, 8.5, -11.0),
		Vector3(-18.0, 9.5, -16.0), Vector3(-24.0, 10.0, -28.0), Vector3(-16.5, 9.0, -36.0), Vector3(6.0, 10.0, -30.0), Vector3(12.0, 9.0, -20.0), Vector3(-30.0, 9.0, -18.0)]
	for k: Vector3 in koivut:
		var at := Vector3(k.x, MAA_Y, k.z)
		_koivu(e, at, k.y, rng, keltaiset)
		for i in 5:  # pudonneet lehdet rungon ympärillä
			var a := rng.randf() * TAU
			var d := rng.randf_range(0.3, 2.6)
			var r := rng.randf_range(0.5, 1.3)
			e.lierio(r, r, 0.004, at + Vector3(cos(a) * d, 0.005 + 0.003 * i, sin(a) * d * 0.8), (keltaiset[rng.randi() % 4] as Color).lerp(Color(0.6, 0.55, 0.25), 0.35), Vector3.ZERO, 10)
	for k: Vector3 in [Vector3(-21.0, 13.0, -40.0), Vector3(-10.0, 14.0, -43.0), Vector3(-3.0, 12.0, -41.0), Vector3(4.5, 15.0, -44.0), Vector3(-29.0, 14.0, -44.0),
			Vector3(11.0, 13.0, -40.0), Vector3(-36.0, 12.0, -39.0), Vector3(18.0, 14.0, -38.5)]:
		_kuusi(e, Vector3(k.x, MAA_Y, k.z), k.y)
	# Pensaat ruskassa ikkunoiden näkemissä: aronia ja pihlaja punaisina, loput keltaisina.
	var pensaat := [Vector3(-7.4, 0.8, -15.8), Vector3(-9.9, 0.95, -18.2), Vector3(-12.3, 0.85, -22.5), Vector3(-10.4, 0.7, -16.6), Vector3(-3.7, 0.85, -15.2),
		Vector3(-5.6, 0.9, -19.0), Vector3(-6.6, 1.0, -23.5), Vector3(-0.6, 0.8, -15.6), Vector3(0.5, 0.95, -19.4), Vector3(-1.9, 0.9, -23.6), Vector3(2.2, 0.8, -17.0),
		Vector3(-15.5, 0.9, -19.0), Vector3(-19.0, 1.0, -24.0), Vector3(5.5, 0.9, -21.0), Vector3(-2.6, 0.75, -17.9), Vector3(-8.3, 0.8, -21.0)]
	for i in pensaat.size():
		var k: Vector3 = pensaat[i]
		var varit: Array = punaiset if i % 3 != 2 else keltaiset
		for j in 4:
			var a := j * TAU / 4.0 + rng.randf()
			var r := k.y * rng.randf_range(0.7, 1.0)
			var c: Color = varit[rng.randi() % 4]
			e.pallo(r, Vector3(k.x + cos(a) * k.y * 0.45, MAA_Y + r * 0.55 + j * 0.12, k.z + sin(a) * k.y * 0.45), c.darkened(0.18 - 0.07 * j), Vector3(1.0, 0.8, 1.0))
	# Orapihlaja-aita ruskassa pihan rajalla ja tien varren pylväät.
	var ax := -62.0
	while ax < 34.0:
		var kork := rng.randf_range(1.15, 1.4)
		e.laatikko(Vector3(1.75, kork, 1.0), Vector3(ax, MAA_Y + kork / 2.0, -34.0), (punaiset[rng.randi() % 4] as Color).lerp(Color(0.55, 0.4, 0.15), 0.3))
		e.pallo(0.62, Vector3(ax + 0.3, MAA_Y + kork, -34.0), (keltaiset[rng.randi() % 4] as Color).lerp(Color(0.7, 0.3, 0.1), 0.4), Vector3(1.4, 0.5, 0.9))
		ax += 1.7
	for lx: float in [-9.0, 1.2]:  # pihavalaisimet käytävän varressa
		e.lierio(0.04, 0.05, 3.6, Vector3(lx, MAA_Y + 1.8, zs - 8.0), Color(0.2, 0.26, 0.22), Vector3.ZERO, 8)
		e.pallo(0.2, Vector3(lx, MAA_Y + 3.75, zs - 8.0), Color(0.93, 0.93, 0.88))
	# Puistonpenkki käytävän varressa
	var penkki := Vector3(-5.6, MAA_Y, zs - 11.2)
	for i in 3:
		e.laatikko(Vector3(1.7, 0.03, 0.09), penkki + Vector3(0, 0.45, -0.12 + i * 0.12), Color(0.36, 0.5, 0.36))
	e.laatikko(Vector3(1.7, 0.12, 0.03), penkki + Vector3(0, 0.75, -0.2), Color(0.36, 0.5, 0.36))
	for sx: float in [-0.7, 0.7]:
		e.laatikko(Vector3(0.06, 0.8, 0.07), penkki + Vector3(sx, 0.4, -0.2), Color(0.16, 0.17, 0.16))
		e.laatikko(Vector3(0.06, 0.45, 0.07), penkki + Vector3(sx, 0.225, 0.14), Color(0.16, 0.17, 0.16))
	# Metsänreuna pellon takana: kuusia ja keltaisia koivuja utuisina, takana tumma selänne.
	var utu := Color(0.72, 0.8, 0.86)
	e.laatikko(Vector3(300.0, 9.0, 2.0), Vector3(-12.0, MAA_Y + 4.5, zs - 106.0), Color(0.2, 0.3, 0.24).lerp(utu, 0.35))
	var fx := -150.0
	while fx < 126.0:
		var fh := rng.randf_range(11.0, 17.0)
		if rng.randf() < 0.55:
			e.lierio(0.0, fh * 0.2, fh, Vector3(fx, MAA_Y + fh / 2.0, zs - 103.0 + rng.randf() * 3.0), Color(0.14, 0.26, 0.18).lerp(utu, 0.3), Vector3.ZERO, 6)
		else:
			e.pallo(fh * 0.3, Vector3(fx, MAA_Y + fh * 0.62, zs - 102.0 + rng.randf() * 3.0), (keltaiset[rng.randi() % 4] as Color).lerp(utu, 0.3), Vector3(1.0, 1.25, 1.0))
		fx += rng.randf_range(2.6, 4.4)
	# Pilvet
	for pv: Vector3 in [Vector3(-70.0, 38.0, 24.0), Vector3(-20.0, 52.0, 30.0), Vector3(28.0, 34.0, 20.0), Vector3(70.0, 60.0, 28.0), Vector3(-110.0, 64.0, 26.0)]:
		e.pallo(pv.z, Vector3(pv.x, pv.y, zs - 150.0), Color(0.96, 0.96, 0.95), Vector3(1.0, 0.22, 0.2))
		e.pallo(pv.z * 0.6, Vector3(pv.x + pv.z * 0.7, pv.y - 2.0, zs - 150.0), Color(0.93, 0.94, 0.95), Vector3(1.0, 0.22, 0.2))
	# Lipputanko pihalla
	var salko := Vector3(0.6, MAA_Y, zs - 6.6)
	e.lierio(0.035, 0.06, 7.6, salko + Vector3(0, 3.8, 0), Color(0.95, 0.95, 0.93), Vector3.ZERO, 10)
	e.pallo(0.07, salko + Vector3(0, 7.65, 0), Color(0.85, 0.7, 0.25))
	var mi := e.valmis(n, "Piha", R.valo_mat())
	mi.cast_shadow = EI_VARJOA
	var huippu := salko + Vector3(0.04, 7.5, 0)
	var liehuva := MeshInstance3D.new()
	liehuva.name = "Pihalippu"
	liehuva.mesh = lippuverkko(func(u: float, v: float) -> Vector3:
		return huippu + Vector3(u * 2.0, -v * 1.22 - 0.22 * u * u, 0.14 * sin(u * 7.5 + v * 1.5) * u))
	liehuva.material_override = lippumat(false)
	liehuva.cast_shadow = EI_VARJOA
	n.add_child(liehuva)
	# Taivas: liukuväri horisontista ylös.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tz := zs - 160.0
	var ala := Color(0.86, 0.9, 0.93)
	var yla := Color(0.47, 0.64, 0.88)
	var nurkat := [[Vector3(-300.0, -8.0, tz), ala], [Vector3(280.0, -8.0, tz), ala], [Vector3(280.0, 170.0, tz), yla], [Vector3(-300.0, 170.0, tz), yla]]
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_color(nurkat[i][1])
		st.set_normal(Vector3(0, 0, 1))
		st.add_vertex(nurkat[i][0])
	var taivas := MeshInstance3D.new()
	taivas.name = "Taivas"
	taivas.mesh = st.commit()
	taivas.material_override = lippumat(false)
	taivas.cast_shadow = EI_VARJOA
	n.add_child(taivas)
	return n


## Koivu Eraan: valkoinen runko mustin tuohenarvin ja latvus palloista, alaoksat varjossa tummempina.
static func _koivu(e: S.Era, at: Vector3, h: float, rng: RandomNumberGenerator, varit: Array) -> void:
	var r := 0.1 + h * 0.012
	var rh := h * 0.8
	e.lierio(r * 0.5, r, rh, at + Vector3(0, rh / 2.0, 0), Color(0.92, 0.92, 0.88), Vector3.ZERO, 8)
	e.lierio(r * 1.02, r * 1.15, 0.5, at + Vector3(0, 0.25, 0), Color(0.3, 0.29, 0.27), Vector3.ZERO, 8)  # tumma tyvi
	for i in 9:
		var y := 0.6 + i * 0.42 + rng.randf() * 0.2
		var ry := lerpf(r, r * 0.5, y / rh)
		var a := rng.randf_range(-1.2, 1.2)  # salin puoleisella kyljellä (+Z)
		e.laatikko(Vector3(ry * rng.randf_range(0.7, 1.3), 0.05, 0.03), at + Vector3(sin(a) * ry * 0.96, y, cos(a) * ry * 0.96), Color(0.14, 0.13, 0.12), Vector3(0, rad_to_deg(a), 0))
	for i in 10:
		var t := i / 9.0
		var rr := lerpf(h * 0.24, h * 0.11, t) * rng.randf_range(0.8, 1.15)
		var c: Color = varit[rng.randi() % varit.size()]
		e.pallo(rr, at + Vector3(rng.randf_range(-1.0, 1.0) * h * 0.15 * (1.0 - t * 0.6), lerpf(h * 0.42, h * 0.95, t), rng.randf_range(-1.0, 1.0) * h * 0.15 * (1.0 - t * 0.6)),
			c.darkened(0.24 * (1.0 - t)), Vector3(1.0, 0.85, 1.0))


static func _kuusi(e: S.Era, at: Vector3, h: float) -> void:
	e.lierio(0.12, 0.2, h * 0.25, at + Vector3(0, h * 0.125, 0), Color(0.3, 0.22, 0.16), Vector3.ZERO, 6)
	for i in 4:
		var t := i / 3.0
		var kh := h * 0.42
		e.lierio(0.0, lerpf(h * 0.24, h * 0.1, t), kh, at + Vector3(0, h * 0.14 + kh / 2.0 + t * h * 0.46, 0), Color(0.11, 0.23, 0.15).lerp(Color(0.2, 0.36, 0.2), t), Vector3.ZERO, 8)


# --- Liput ja vaakuna -----------------------------------------------------------------------------------------------

## Suomen lippu verkkona (mitat 18 x 11, risti 5–8 ja 4–7): kohta(u, v) -> Vector3, u = liehuva suunta tangosta (0…1) ja v = tangon
## suunta ylhäältä alas (0…1). Ruudukko on jaettu ristin rajojen mukaan, joten värin raja on terävä. Molemmat puolet (lippumat).
static func lippuverkko(kohta: Callable) -> ArrayMesh:
	var nu := 36
	var nv := 22
	var sininen := Color(0.0, 0.21, 0.5)
	var valkoinen := Color(0.97, 0.97, 0.96)
	var pts := []
	for i in nu + 1:
		var sarake := PackedVector3Array()
		for j in nv + 1:
			sarake.append(kohta.call(float(i) / nu, float(j) / nv))
		pts.append(sarake)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in nu:
		for j in nv:
			st.set_color(sininen if (i >= 10 and i < 16) or (j >= 8 and j < 14) else valkoinen)
			st.set_smooth_group(0)
			for q: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i, j + 1), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				st.add_vertex((pts[q.x] as PackedVector3Array)[q.y])
	st.generate_normals()
	return st.commit()


## Suomen lippu salossa lattiajalustalla (juuri jalustan alla): tanko nojaa 25° suuntaan -X (saliin päin takaseinää pitkin) ja kangas
## riippuu tangon yläosasta suoraan alas laskoksilla. Tangon kärki on (-1,05, 2,3, 0,14) ja lipun alanurkka n. 0,5 m lattiasta.
static func lippu() -> Node3D:
	var n := Node3D.new()
	n.name = "Lippu"
	S.osa(n, B.cyl(0.15, 0.18, 0.05, 20), Vector3(0, 0.025, 0), K.emali(Color(0.2, 0.2, 0.22)))
	S.osa(n, B.cyl(0.028, 0.04, 0.18, 12), Vector3(-0.035, 0.13, 0.005), Ravintola.messinki(), Vector3(0, 0, 24.5))
	var tyvi := Vector3(0, 0.05, 0)
	var karki := Vector3(-1.05, 2.3, 0.14)
	K.putki(n, tyvi, karki, 0.016, K.puu(Color(0.82, 0.74, 0.56), 1, 0.4), 10)
	var suunta := (karki - tyvi).normalized()
	S.osa(n, B.sphere(0.028, 12), karki + suunta * 0.02, Ravintola.messinki())
	var nuppi := S.osa(n, B.cyl(0.0, 0.02, 0.09, 10), karki + suunta * 0.085, Ravintola.messinki())
	nuppi.basis = Basis(Vector3.UP.cross(suunta).normalized(), Vector3.UP.angle_to(suunta))
	var yla := karki - suunta * 0.02
	var salko_h := 0.7   # lipun korkeus tankoa pitkin
	var liehu := 1.15    # lipun pituus, riippuu alas
	var sivu := Vector3(suunta.z, 0.0, -suunta.x).normalized()  # vaakasuunta tankoa vastaan kohtisuoraan
	var kangas := MeshInstance3D.new()
	kangas.name = "Lippukangas"
	kangas.mesh = lippuverkko(func(u: float, v: float) -> Vector3:
		var aalto := sin(v * 9.0 + u * 2.4) * 0.05 + sin(v * 17.0 - u * 3.0) * 0.018
		return yla - suunta * (salko_h * v) + Vector3(0, -liehu * u, 0) + sivu * (aalto * minf(1.0, u * 5.0)) + Vector3(-0.05 * sin(u * PI) * (1.0 - v), 0, 0))
	kangas.material_override = lippumat()
	kangas.set_meta("pehmea", true)
	n.add_child(kangas)
	return n


## Pöytälippu: marmorijalusta, messinkitanko ja pieni lippu (juuri pöydän pinnassa).
static func poytalippu() -> Node3D:
	var n := Node3D.new()
	n.name = "Poytalippu"
	S.osa(n, B.cyl(0.035, 0.04, 0.018, 16), Vector3(0, 0.009, 0), K.emali(Color(0.86, 0.85, 0.8)))
	S.osa(n, B.cyl(0.0035, 0.0035, 0.36, 8), Vector3(0, 0.198, 0), Ravintola.messinki())
	S.osa(n, B.sphere(0.008, 8), Vector3(0, 0.382, 0), Ravintola.messinki())
	var kangas := MeshInstance3D.new()
	kangas.mesh = lippuverkko(func(u: float, v: float) -> Vector3:
		return Vector3(-0.004 - u * 0.16, 0.37 - v * 0.098 - 0.012 * u * u, 0.006 * sin(u * 6.0)))
	kangas.material_override = lippumat()
	n.add_child(kangas)
	return n


## Kunnan vaakuna seinälle (takapinta z = 0, juuri keskellä): puinen taustalevy ja kilpi. Keksitty, ei Vaalan oikea vaakuna: vihreä
## kenttä ja kultainen aurinko, alla sininen kenttä ja kaksi hopeista aaltokoroa (koski). Ei tekstiä.
static func vaakuna(lev := 0.46) -> Node3D:
	var n := Node3D.new()
	n.name = "Vaakuna"
	var h := lev * 1.18
	S.puu(n, Vector3(lev + 0.16, h + 0.16, 0.022), Vector3(0, 0, 0.011), PUU.darkened(0.15))
	var y_s := h * 0.05  # tästä alaspäin kilpi kapenee kärkeen
	var puoli := func(y: float) -> float:
		if y >= y_s:
			return lev / 2.0
		return lev / 2.0 * pow(maxf(cos((y_s - y) / (y_s + h / 2.0) * PI / 2.0), 0.0), 0.75)
	var kulta := Color(0.86, 0.68, 0.2)
	var vari := func(x: float, y: float) -> Color:
		var hw: float = puoli.call(y)
		if hw - absf(x) < lev * 0.035 or y > h / 2.0 - lev * 0.035 or y < -h / 2.0 + lev * 0.07:
			return kulta
		if y > 0.0:
			var q := Vector2(x, y - h * 0.25)
			var kulma := atan2(q.y, q.x)
			if q.length() < lev * 0.13 or (q.length() < lev * 0.2 and q.length() > lev * 0.15 and cos(kulma * 12.0) > 0.3):
				return kulta
			return Color(0.1, 0.38, 0.22)
		var yy := y + lev * 0.022 * sin(x / lev * 20.0)
		if (yy < -h * 0.07 and yy > -h * 0.13) or (yy < -h * 0.21 and yy > -h * 0.27):
			return Color(0.93, 0.93, 0.9)
		return Color(0.1, 0.24, 0.52)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rivit := 70
	var sarakkeet := 56
	for j in rivit:
		var ya := -h / 2.0 + h * j / rivit
		var yb := -h / 2.0 + h * (j + 1) / rivit
		var wa: float = puoli.call(ya)
		var wb: float = puoli.call(yb)
		for i in sarakkeet:
			var ua := -1.0 + 2.0 * i / sarakkeet
			var ub := -1.0 + 2.0 * (i + 1) / sarakkeet
			var um := (ua + ub) / 2.0
			st.set_color(vari.call(um * (wa + wb) / 2.0, (ya + yb) / 2.0))
			st.set_normal(Vector3(0, 0, 1))
			var q := [Vector3(ua * wa, ya, 0), Vector3(ub * wa, ya, 0), Vector3(ub * wb, yb, 0), Vector3(ua * wb, yb, 0)]
			for idx: int in [0, 2, 1, 0, 3, 2]:
				st.add_vertex(q[idx])
	var kilpi := MeshInstance3D.new()
	kilpi.name = "Kilpi"
	kilpi.mesh = st.commit()
	kilpi.material_override = lippumat()
	kilpi.position.z = 0.028
	kilpi.cast_shadow = EI_VARJOA
	n.add_child(kilpi)
	return n


# --- Vaalikalusteet -------------------------------------------------------------------------------------------------

## Liinan roikkuva reuna pöydän ympäri (kuten kartanosali.gd _helma): laskokset syvenevät alaspäin ja kulmissa kangas roikkuu
## alempana. Pehmeää kangasta (meta "pehmea").
static func helma(koko: Vector2, y: float, pudotus: float, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var piiri := 2.0 * (koko.x + koko.y)
	var kpl := int(piiri / 0.022)
	var rivit := 5
	for i in kpl + 1:
		var u := piiri * i / kpl
		var q := Vector2.ZERO
		var ulos := Vector2.ZERO
		var kulma := 0.0  # etäisyys lähimpään kulmaan
		if u < koko.x:
			q = Vector2(-koko.x / 2.0 + u, koko.y / 2.0)
			ulos = Vector2(0, 1)
			kulma = minf(u, koko.x - u)
		elif u < koko.x + koko.y:
			var v := u - koko.x
			q = Vector2(koko.x / 2.0, koko.y / 2.0 - v)
			ulos = Vector2(1, 0)
			kulma = minf(v, koko.y - v)
		elif u < 2.0 * koko.x + koko.y:
			var v := u - koko.x - koko.y
			q = Vector2(koko.x / 2.0 - v, -koko.y / 2.0)
			ulos = Vector2(0, -1)
			kulma = minf(v, koko.x - v)
		else:
			var v := u - 2.0 * koko.x - koko.y
			q = Vector2(-koko.x / 2.0, -koko.y / 2.0 + v)
			ulos = Vector2(-1, 0)
			kulma = minf(v, koko.y - v)
		var kf := 1.0 - smoothstep(0.0, 0.16, kulma)
		if kf > 0.0:  # kulmassa kangas kääntyy pyöreänä kartiona
			ulos = (ulos + q.sign() * kf * 0.7).normalized()
		for r in rivit + 1:
			var t := float(r) / rivit
			var aalto := (sin(u * 21.0) * 0.6 + sin(u * 33.0 + 1.3) * 0.4) * 0.011 * t
			var s := q + ulos * (aalto + 0.006 * t + kf * 0.035 * t)
			st.set_smooth_group(0)
			st.add_vertex(Vector3(s.x, y - t * (pudotus + kf * 0.07), s.y))
	for i in kpl:
		for r in rivit:
			var a := i * (rivit + 1) + r
			for x: int in [a, a + rivit + 1, a + 1, a + 1, a + rivit + 1, a + rivit + 2]:
				st.add_index(x)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Helma"
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.set_meta("pehmea", true)
	return mi


## Vaalilautakunnan pöytä (juuri lattialla pöydän keskellä, lautakunta +Z-puolella, äänestäjät -Z): kansi 4,6 x 0,85 korkeudella 0,75
## kuten ennen, etulevyn etupinta z = -0,415 (VAALILAUTAKUNTA-kyltti nojaa siihen), jalat x ±2,2 ja 0, z ±0,32 (lautakunnan
## jalkaterät ulottuvat z 0,46:een) ja vihreä verka, jonka yläpinta on 0,787 (leimasin seisoo sillä). Meta "pinta_y".
static func lautakunnan_poyta() -> Node3D:
	var n := Node3D.new()
	n.name = "LautakunnanPoyta"
	var lev := 4.6
	var syv := 0.85
	S.puu(n, Vector3(lev, 0.05, syv), Vector3(0, 0.75, 0), PUU)
	S.puu(n, Vector3(4.5, 0.6, 0.03), Vector3(0, 0.44, -0.4), PUU.darkened(0.1))
	for x: float in [-2.23, -1.5, -0.75, 0.75, 1.5, 2.23]:  # etulevyn pystylistat kyltin (x ±0,45) ulkopuolella
		S.puu(n, Vector3(0.05, 0.6, 0.008), Vector3(x, 0.44, -0.419), PUU.darkened(0.25))
	for sx: float in [-2.2, 0.0, 2.2]:
		for sz: float in [-0.32, 0.32]:
			S.puu(n, Vector3(0.06, 0.725, 0.06), Vector3(sx, 0.3625, sz), PUU.darkened(0.2))
		S.puu(n, Vector3(0.025, 0.08, 0.58), Vector3(sx, 0.685, 0), PUU.darkened(0.12))
	S.puu(n, Vector3(4.34, 0.08, 0.025), Vector3(0, 0.685, 0.32), PUU.darkened(0.12))
	var verka := K.kangas(VERKA, 0, VERKA.lightened(0.12), VERKA.darkened(0.2), 0.05)
	S.laatikko(n, Vector3(lev + 0.03, 0.012, syv + 0.03), Vector3(0, 0.781, 0), verka).name = "Verka"
	n.add_child(helma(Vector2(lev + 0.03, syv + 0.03), 0.787, 0.2, verka))
	n.set_meta("pinta_y", 0.787)
	return n


## Vaaliluettelo avoimena pöydällä (juuri pöydän pinnassa aukeaman keskellä, 0,64 x 0,46): kannet, kaksi sivupakkaa selästä
## kohoavina, nimirivit, syntymävuodet ja punaiset ennakkoäänimerkinnät viivoina. Ei luettavaa tekstiä (pelin luettelo on ruudulla).
static func luettelo() -> Node3D:
	var n := Node3D.new()
	n.name = "Vaaliluettelo"
	var e := S.Era.new()
	e.laatikko(Vector3(0.64, 0.01, 0.46), Vector3(0, 0.005, 0), Color(0.3, 0.12, 0.1))
	e.laatikko(Vector3(0.03, 0.016, 0.46), Vector3(0, 0.008, 0), Color(0.2, 0.08, 0.07))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1994
	for s: float in [-1.0, 1.0]:
		var rot := Vector3(0, 0, -s * 3.0)
		var kesk := Vector3(s * 0.155, 0.022, 0)
		e.laatikko(Vector3(0.3, 0.022, 0.42), kesk, Color(0.86, 0.84, 0.76), rot)
		e.laatikko(Vector3(0.298, 0.002, 0.418), kesk + Vector3(0, 0.012, 0), Color(0.96, 0.95, 0.89), rot)
		var py := kesk.y + 0.0138
		e.laatikko(Vector3(0.27, 0.001, 0.014), Vector3(kesk.x, py, -0.185), Color(0.3, 0.33, 0.45), rot)  # otsikkorivi
		for k in 13:
			var z := -0.155 + k * 0.026
			var nimi := rng.randf_range(0.1, 0.15)
			e.laatikko(Vector3(nimi, 0.001, 0.007), Vector3(kesk.x - 0.135 + nimi / 2.0, py, z), Color(0.2, 0.2, 0.26), rot)
			e.laatikko(Vector3(0.03, 0.001, 0.007), Vector3(kesk.x + 0.055, py, z), Color(0.2, 0.2, 0.26), rot)
			if rng.randf() < 0.28:
				e.laatikko(Vector3(0.045, 0.001, 0.008), Vector3(kesk.x + 0.108, py, z), Color(0.72, 0.14, 0.12), rot)
			else:
				e.laatikko(Vector3(0.009, 0.001, 0.009), Vector3(kesk.x + 0.095, py, z), Color(0.35, 0.35, 0.4), rot)
	e.laatikko(Vector3(0.012, 0.0015, 0.5), Vector3(0.0, 0.031, 0.03), Color(0.7, 0.12, 0.12))  # lukunauha
	e.valmis(n, "Luettelo")
	return n


## Vaaliuurna pikkupöydällä (juuri lattialla): sinkitty, niitattu peltilaatikko 0,52 x 0,42 x 0,42, jonka etupinta on z = -0,21
## (VAALIUURNA-kyltti on sen edessä), saranoitu kansi ja rako, kulmapellit niitteineen, kantokahvat, salpa ja riippulukko sekä
## sinettinauha ja lakkasinetti kannen sauman yli. Pöydän kansi 0,8 x 0,7 korkeudella 0,7 ja jalat kuten ennen.
static func uurna() -> Node3D:
	var n := Node3D.new()
	n.name = "Vaaliuurna"
	S.puu(n, Vector3(0.8, 0.04, 0.7), Vector3(0, 0.7, 0), PUU)
	for sx: float in [-0.34, 0.34]:
		for sz: float in [-0.29, 0.29]:
			S.puu(n, Vector3(0.05, 0.68, 0.05), Vector3(sx, 0.34, sz), PUU.darkened(0.2))
		S.puu(n, Vector3(0.022, 0.07, 0.53), Vector3(sx, 0.645, 0), PUU.darkened(0.12))
	for sz: float in [-0.29, 0.29]:
		S.puu(n, Vector3(0.63, 0.07, 0.022), Vector3(0, 0.645, sz), PUU.darkened(0.12))
	var pm := pelti()
	var tumma := pelti(Color(0.5, 0.53, 0.55))
	S.laatikko(n, Vector3(0.52, 0.42, 0.42), Vector3(0, 0.93, 0), pm)
	S.laatikko(n, Vector3(0.54, 0.03, 0.44), Vector3(0, 1.155, 0), tumma)
	S.laatikko(n, Vector3(0.28, 0.004, 0.07), Vector3(0, 1.172, 0), pm)       # raon vahvikelevy
	S.laatikko(n, Vector3(0.2, 0.004, 0.018), Vector3(0, 1.175, 0), B.mat(Color(0.03, 0.03, 0.03)))
	var e := S.Era.new()
	var niitti := Color(0.78, 0.8, 0.82)
	for sx: float in [-1.0, 1.0]:
		# Kulmapellit etu- ja takasärmissä ja niitit niissä
		for sz: float in [-1.0, 1.0]:
			S.laatikko(n, Vector3(0.034, 0.42, 0.004), Vector3(sx * 0.245, 0.93, sz * 0.2115), tumma)
			S.laatikko(n, Vector3(0.004, 0.42, 0.034), Vector3(sx * 0.2615, 0.93, sz * 0.195), tumma)
			for i in 6:
				var y := 0.76 + i * 0.068
				e.pallo(0.005, Vector3(sx * 0.245, y, sz * 0.2135), niitti)
				e.pallo(0.005, Vector3(sx * 0.2635, y, sz * 0.195), niitti)
		# Kantokahva kyljessä
		K.putkiketju(n, [Vector3(sx * 0.262, 1.0, -0.07), Vector3(sx * 0.3, 0.975, -0.07), Vector3(sx * 0.3, 0.975, 0.07), Vector3(sx * 0.262, 1.0, 0.07)], 0.006, K.kromi(), 6)
		for sz: float in [-0.07, 0.07]:
			S.laatikko(n, Vector3(0.004, 0.04, 0.03), Vector3(sx * 0.2625, 1.0, sz), tumma)
	for i in 9:  # kannen reunan niitit
		e.pallo(0.005, Vector3(-0.24 + i * 0.06, 1.155, -0.2215), niitti)
	e.valmis(n, "Niitit")
	# Saranat takana, salpa ja riippulukko edessä kannen sauman yli
	for sx: float in [-0.16, 0.16]:
		S.osa(n, B.cyl(0.008, 0.008, 0.07, 8), Vector3(sx, 1.142, 0.222), K.kromi(), Vector3(0, 0, 90))
	S.laatikko(n, Vector3(0.036, 0.075, 0.004), Vector3(0, 1.122, -0.2225), K.kromi())
	S.osa(n, B.cyl(0.007, 0.007, 0.012, 8), Vector3(0, 1.1, -0.228), K.kromi(), Vector3(90, 0, 0))
	S.laatikko(n, Vector3(0.046, 0.04, 0.016), Vector3(0, 1.05, -0.233), Ravintola.messinki())
	K.putkiketju(n, [Vector3(-0.013, 1.07, -0.233), Vector3(-0.013, 1.098, -0.233), Vector3(0.013, 1.098, -0.233), Vector3(0.013, 1.07, -0.233)], 0.004, K.kromi(), 6)
	S.laatikko(n, Vector3(0.04, 0.13, 0.002), Vector3(0.17, 1.105, -0.2215), B.mat(Color(0.95, 0.94, 0.88)))  # sinettinauha
	S.laatikko(n, Vector3(0.04, 0.002, 0.07), Vector3(0.17, 1.171, -0.186), B.mat(Color(0.95, 0.94, 0.88)))
	S.osa(n, B.cyl(0.019, 0.019, 0.006, 14), Vector3(0.17, 1.12, -0.2245), B.mat(Color(0.7, 0.08, 0.08)), Vector3(90, 0, 0))
	return n


## Äänestyskoppi (juuri lattialla suuaukon keskellä, suu +Z): mäntyrunko ja harmaat levyseinät, ulkomitat kuten ennen (sivut
## x ±0,60…0,64, z -0,875…0,275, korkeus 2,0, takaseinä z -0,86), jalat auki alhaalta (levyt alkavat 0,33:sta), kirjoitushylly
## 1,2 x 0,04 x 0,34 korkeudella 1,02 samassa kohdassa kuin ennen (äänestäjän vatsa on 2 cm sen etureunasta), kynä narussa,
## ohjelappu takaseinässä, verhotanko korkeudella 2,0 ja otsalauta numerokyltin takana. Verho on pelin omassa solmussa (koppiverho).
static func koppi() -> Node3D:
	var n := Node3D.new()
	n.name = "Aanestyskoppi"
	var pc := Color(0.72, 0.53, 0.3)
	var levy := R.muovi(Color(0.78, 0.8, 0.78), 0.75)
	var xs := 0.62
	var z_etu := 0.255
	var z_taka := -0.855
	var zk := (z_etu + z_taka) / 2.0
	var zl := z_etu - z_taka - 0.04
	for sx: float in [-1.0, 1.0]:
		S.puu(n, Vector3(0.04, 2.36, 0.04), Vector3(sx * xs, 1.18, z_etu), pc)
		S.puu(n, Vector3(0.04, 2.0, 0.04), Vector3(sx * xs, 1.0, z_taka), pc)
		for yy: float in [0.3, 1.97]:
			S.puu(n, Vector3(0.04, 0.06, zl), Vector3(sx * xs, yy, zk), pc)
		S.laatikko(n, Vector3(0.014, 1.61, zl), Vector3(sx * xs, 1.135, zk), levy)
		S.puu(n, Vector3(0.02, 0.03, 0.34), Vector3(sx * 0.603, 0.985, -0.66), pc.darkened(0.15))  # hyllyn kannatinrima
	for yy: float in [0.3, 1.97]:
		S.puu(n, Vector3(2.0 * xs - 0.04, 0.06, 0.04), Vector3(0, yy, z_taka), pc)
	S.laatikko(n, Vector3(2.0 * xs - 0.04, 1.61, 0.014), Vector3(0, 1.135, z_taka), levy)
	S.puu(n, Vector3(1.2, 0.04, 0.34), Vector3(0, 1.02, -0.66), PUU)
	# Otsalauta etutolppien välissä: numerokyltti (z 0,237…0,263) on sen edessä.
	S.puu(n, Vector3(2.0 * xs - 0.04, 0.32, 0.02), Vector3(0, 2.2, 0.222), pc)
	S.osa(n, B.cyl(0.012, 0.012, 2.0 * xs - 0.04, 10), Vector3(0, 2.0, 0.25), K.kromi(), Vector3(0, 0, 90))
	# Kynä hyllyllä narussa ja ohjelappu takaseinässä
	var e := S.Era.new()
	e.lierio(0.0045, 0.0045, 0.14, Vector3(0.3, 1.045, -0.64), Color(0.92, 0.76, 0.18), Vector3(90, 30, 0), 6)
	e.lierio(0.0, 0.0045, 0.014, Vector3(0.3 - 0.0385, 1.045, -0.64 - 0.0667), Color(0.25, 0.2, 0.15), Vector3(-90, 30, 0), 6)
	var pz := z_taka + 0.008
	e.laatikko(Vector3(0.3, 0.42, 0.002), Vector3(0, 1.52, pz), Color(0.96, 0.95, 0.9))
	e.laatikko(Vector3(0.26, 0.035, 0.001), Vector3(0, 1.69, pz + 0.0015), Color(0.12, 0.2, 0.4))
	for i in 9:
		e.laatikko(Vector3(0.24 if i % 3 != 2 else 0.15, 0.008, 0.001), Vector3(0.0 if i % 3 != 2 else -0.045, 1.635 - i * 0.026, pz + 0.0015), Color(0.25, 0.25, 0.3))
	for sx: float in [-0.06, 0.06]:  # KYLLÄ- ja EI-ruudut ilman tekstiä
		e.laatikko(Vector3(0.05, 0.05, 0.001), Vector3(sx, 1.36, pz + 0.0015), Color(0.2, 0.2, 0.25))
		e.laatikko(Vector3(0.04, 0.04, 0.001), Vector3(sx, 1.36, pz + 0.002), Color(0.96, 0.95, 0.9))
	e.valmis(n, "Pienet")
	K.putkiketju(n, [Vector3(0.36, 1.05, -0.6), Vector3(0.45, 1.06, -0.7), Vector3(0.5, 1.2, z_taka + 0.01)], 0.0015, B.mat(Color(0.85, 0.84, 0.78)), 4)
	return n


## Kopin verho pelin verhosolmuun (juuri vasemman etutolpan kohdalla lattialla, verho x 0…1,24; peli litistää solmua x-suunnassa,
## kun koppi on tyhjä): laskostettu sininen kangas tangosta (2,0) alas 0,42:een ja renkaat. Pehmeä.
static func koppiverho(cur: Node3D) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Verho"
	mi.mesh = S._laskokset(1.24, 1.55)
	mi.material_override = K.kangas(Color(0.17, 0.29, 0.52), 0, Color(0.27, 0.4, 0.62), Color(0.1, 0.18, 0.36), 0.05)
	mi.position = Vector3(0.62, 1.975, 0.0)
	mi.set_meta("pehmea", true)
	cur.add_child(mi)
	for f in 8:
		var r := S.osa(cur, B.cyl(0.019, 0.019, 0.006, 10), Vector3(0.08 + f * 0.155, 2.0, 0.0), K.kromi(), Vector3(0, 0, 90))
		r.set_meta("pehmea", true)


## Jonotolppa (juuri lattialla): painava jalusta, kromiputki ja nuppi, korkeus 0,95 ja jalustan säde 0,15 kuten ennen.
static func jonotolppa() -> Node3D:
	var n := Node3D.new()
	n.name = "Jonotolppa"
	S.osa(n, B.cyl(0.13, 0.15, 0.03, 20), Vector3(0, 0.015, 0), K.rosteri(Color(0.42, 0.43, 0.45)))
	S.osa(n, B.cyl(0.04, 0.11, 0.03, 20), Vector3(0, 0.045, 0), K.rosteri(Color(0.5, 0.51, 0.53)))
	S.osa(n, B.cyl(0.025, 0.025, 0.86, 12), Vector3(0, 0.49, 0), K.kromi())
	S.osa(n, B.cyl(0.034, 0.034, 0.03, 12), Vector3(0, 0.9, 0), K.kromi())
	S.osa(n, B.sphere(0.032, 12), Vector3(0, 0.928, 0), K.kromi()).scale = Vector3(1.0, 0.7, 1.0)
	return n


## Jononauha kahden tolpan välille: punainen samettiköysi, joka roikkuu keskeltä, ja messinkihaat päissä.
static func jonokoysi(p: Node3D, a: Vector3, b: Vector3, roikkuma := 0.1) -> void:
	var pts := []
	for i in 9:
		var t := i / 8.0
		pts.append(a.lerp(b, t) + Vector3(0, -roikkuma * 4.0 * t * (1.0 - t), 0))
	K.putkiketju(p, pts, 0.014, B.mat(Color(0.52, 0.08, 0.1)), 8)
	for q: Vector3 in [a, b]:
		S.osa(p, B.sphere(0.019, 8), q, Ravintola.messinki())


## Pumpputermos (juuri pöydän pinnassa).
static func termos(e: S.Era, at: Vector3) -> void:
	e.lierio(0.07, 0.074, 0.24, at + Vector3(0, 0.12, 0), Color(0.72, 0.2, 0.12), Vector3.ZERO, 16)
	e.lierio(0.074, 0.076, 0.02, at + Vector3(0, 0.01, 0), Color(0.12, 0.12, 0.13), Vector3.ZERO, 16)
	e.lierio(0.05, 0.072, 0.05, at + Vector3(0, 0.265, 0), Color(0.12, 0.12, 0.13), Vector3.ZERO, 16)
	e.lierio(0.03, 0.03, 0.02, at + Vector3(0, 0.3, 0), Color(0.75, 0.2, 0.12), Vector3.ZERO, 12)
	e.laatikko(Vector3(0.02, 0.02, 0.07), at + Vector3(0, 0.25, -0.09), Color(0.12, 0.12, 0.13), Vector3(25, 0, 0))
	e.laatikko(Vector3(0.022, 0.14, 0.016), at + Vector3(0, 0.15, 0.085), Color(0.12, 0.12, 0.13))
