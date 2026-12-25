extends RefCounted
## Kädenväännön baarin (bar_game.gd) huoneen osat: nurkka Pitkästä Tanelista (Kajaani, Linnankatu). Sama pubi kuin taneli_interior.gd,
## jonka paperitehtaan porukan pöydässä vääntö käydään, joten pinnat, värit ja kalusteet ovat samat. Huone on pelin oma 6,8 x 6,8 m:n
## kulissi kaukana kartan ulkopuolella: neljä seinää ja katto, koska kamera on huoneen sisällä ja ulkomaailman aurinko paistaisi
## muuten sisään.
## Esikuvat (haettu 2026-12-25; kuvia ei ole pelissä):
## - Yle 15.1.2015 "Hiljaisin baarikuukausi passaa ravintolan remontointiin" (yle.fi/a/3-7029829, kuvat 13-3-7030038, -39 ja -40):
##   Tanelin sali tyhjänä ennen remonttia, "vuosikymmenet liki alkuperäisessä kuosissaan": ruskeaksi petsattu pystylauta, tumma
##   paneelikatto palkkeineen, harmaaksi kulunut lankkulattia, seinää kiertävä penkki kahdella tummalla selkälaudalla, lyijypuitteiset
##   vinoruutuikkunat rivissä ja niiden yllä kapea hylly konsoleilla, järeät neliskanttiset pylväät, liitutaulu pylväässä ja kadun
##   puolella tummapuitteiset ruutuikkunat (huurrelasi, yllä vaaleat laskosverhot, leveällä ikkunalaudalla messinkiset lyhdyt).
## - Kaleva 30.4.2017, kuvagalleria "Vanhat baarit ja pubit pohjoisessa" (kaleva.fi/galleriat/vanhat-baarit-ja-pubit-pohjoisessa-
##   tunnelmakuvat-k/2495177): kyläbaarien ja pubien arkea: pajatso seinällä, hanat ja nurin käännetyt lasit tiskillä, pyöreät
##   puupöydät ja tuhkakupit.
## - Jukeboksi ja pajatso: baaripelit.gd (Wikimedia Commons, docs/tekijanoikeudet.md). Vääntöpöytä: docs/minipelien-grafiikka.md.
## Arvioita: kalusteiden paikat tässä nurkassa (pubin oikea pohja ei ole tiedossa, V-163), pokaalit, mainospeili ja valaisimet.
## Sopimus kuten kalusteissa: juuri lattialla (seinäesineillä seinän pinnassa z = 0), etu +Z. Törmäyksiä ei ole: huoneessa ei kävellä.

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Ravintola := preload("res://scripts/ravintola.gd")

const HALF := Vector2(3.4, 3.4)  # seinien sisäpinta (x, z)
const KATTO := 2.9  # katon alapinta
const T := 0.14  # seinän paksuus (kuten sisustus.gd)
## Aukot: oven tai ikkunan keskikohta seinän suunnassa, leveys ja korkeus.
const TAKAOVI := Vector3(2.75, 0.9, 2.05)  # takaseinä: x, leveys, korkeus
const ULKO_OVI := Vector3(2.5, 1.1, 2.15)  # oikea seinä: z, leveys, korkeus
const IKKUNA_X := [-1.65, 1.65]  # kadun puolen ikkunoiden keskikohdat
const IKKUNA := Vector3(2.6, 0.8, 1.5)  # leveys, alareuna, korkeus
## Baarimikon seisomapaikka tiskin takana (x-väli takaseinällä): käyntiasennossa oikea sääri ja kantapää ulottuvat seinän pintaan
## (mitattu paistetusta verkosta: x -0,73...0,00, z -3,40...-2,70), joten välillä ei ole alakaappia eikä jalkalistaa.
const MIKKO := Vector2(-0.8, 0.05)
## Värit kuten taneli_interior.gd:ssä (Ylen 2015 kuvista).
const PANEL := Color(0.36, 0.22, 0.12)
const PANEL_SEAM := Color(0.2, 0.12, 0.07)
const DARK_WOOD := Color(0.12, 0.08, 0.05)
const GOLD := Color(0.93, 0.72, 0.3)
const TISKI := Color(0.27, 0.155, 0.085)
const NAHKA := Color(0.36, 0.07, 0.06)


## Päivänvalon osuus 0..1 kellosta (sama auringon korkeus kuin S.paivita_taivas).
static func paiva(kello_min: float) -> float:
	return clampf((26.0 + 30.0 * cos((kello_min - 13.5 * 60.0) / 1440.0 * TAU)) / 20.0, 0.0, 1.0)


## Seinä kuten S.seina (a -> b sisäpinnan viiva, huone kulkusuunnasta oikealla, aukot [[u0, u1, y0, y1], ...]), mutta ilman törmäyksiä.
static func seina(p: Node3D, a: Vector2, b: Vector2, h: float, mat: ShaderMaterial, aukot := []) -> void:
	var d := (b - a).normalized()
	var ulos := Vector2(d.y, -d.x)
	var js: Array = aukot.duplicate()
	js.sort_custom(func(m: Array, n: Array) -> bool: return m[0] < n[0])
	var palat := []  # [u0, u1, y0, y1]; päät nurkkien yli, ettei nurkkaan jää rakoa
	var u := -T
	for w: Array in js:
		palat.append([u, w[0], 0.0, h])
		palat.append([w[0], w[1], 0.0, w[2]])
		palat.append([w[0], w[1], w[3], h])
		u = w[1]
	palat.append([u, a.distance_to(b) + T, 0.0, h])
	for q: Array in palat:
		var u0: float = q[0]
		var u1: float = q[1]
		var y0: float = q[2]
		var y1: float = q[3]
		if u1 - u0 < 0.002 or y1 - y0 < 0.002:
			continue
		var c: Vector2 = a + d * (u0 + u1) / 2.0 + ulos * T / 2.0
		S.pinta(p, Vector3(absf(d.x) * (u1 - u0) + absf(d.y) * T, y1 - y0, absf(d.y) * (u1 - u0) + absf(d.x) * T), Vector3(c.x, (y0 + y1) / 2.0, c.y), mat)


## Kuori: lankkulattia, neljä lautaseinää aukkoineen (WC:n ovi, ulko-ovi, kaksi katuikkunaa), tumma paneelikatto palkkeineen,
## jalka- ja kattolistat sekä näkymätön varjokuori. Varjokuori pitää auringon ulkona, vaikka ovessa on lasi: valolaikku lattialla
## hukuttaisi pöydän lampun valon.
static func kuori(h: Node3D) -> void:
	var hx := HALF.x
	var hz := HALF.y
	var ulko := Vector3(hx * 2.0 + 2.0 * T, 0.1, hz * 2.0 + 2.0 * T)
	S.pinta(h, ulko, Vector3(0, -0.05, 0), K.lattia(6, Color(0.37, 0.3, 0.23), Color(0.27, 0.21, 0.16), 0.2))
	# Katto on himmeää paneelia (laji 3): lakattuna (laji 6) yleisvalot heijastuivat siitä kirkkaina läiskinä ilman näkyvää lamppua.
	var katto := S.pinta(h, ulko, Vector3(0, KATTO + 0.05, 0), K.lattia(3, Color(0.15, 0.1, 0.065), Color(0.12, 0.08, 0.052), 0.12))
	katto.rotation.y = PI / 2.0  # paneelit Z-suuntaan, palkit niiden poikki
	for z: float in [-2.7, -1.1, 0.5, 2.1]:
		S.puu(h, Vector3(hx * 2.0, 0.16, 0.14), Vector3(0, KATTO - 0.08, z), DARK_WOOD.lightened(0.04))
	var mat := K.tapetti(PANEL, PANEL_SEAM, PANEL_SEAM, 6, 0.17, 0.3)
	var ikkunat := []
	for x: float in IKKUNA_X:
		ikkunat.append([hx - x - IKKUNA.x / 2.0, hx - x + IKKUNA.x / 2.0, IKKUNA.y, IKKUNA.y + IKKUNA.z])
	var sivut := [
		[Vector2(-hx, -hz), Vector2(hx, -hz), [[TAKAOVI.x + hx - TAKAOVI.y / 2.0, TAKAOVI.x + hx + TAKAOVI.y / 2.0, 0.0, TAKAOVI.z]]],
		[Vector2(hx, -hz), Vector2(hx, hz), [[ULKO_OVI.x + hz - ULKO_OVI.y / 2.0, ULKO_OVI.x + hz + ULKO_OVI.y / 2.0, 0.0, ULKO_OVI.z]]],
		[Vector2(hx, hz), Vector2(-hx, hz), ikkunat],
		[Vector2(-hx, hz), Vector2(-hx, -hz), []]]
	for s: Array in sivut:
		var au: Array = s[2]
		seina(h, s[0], s[1], KATTO, mat, au)
		var listan_aukot: Array = au.filter(func(w: Array) -> bool: return w[2] < 0.05).map(func(w: Array) -> Array: return [w[0] - 0.08, w[1] + 0.08])
		if is_equal_approx((s[0] as Vector2).y, -hz) and is_equal_approx((s[1] as Vector2).y, -hz):
			listan_aukot.append([MIKKO.x + hx, MIKKO.y + hx])  # takaseinä: baarimikon kantapää ulottuu seinään, ei jalkalistaa
		S.lista(h, s[0], s[1], 0.0, 0.11, 0.018, DARK_WOOD, listan_aukot)
		S.lista(h, s[0], s[1], KATTO - 0.14, 0.14, 0.05, DARK_WOOD)
	var varjo := B.mat(Color(0.02, 0.02, 0.02))
	for q: Array in [[Vector3(8.0, 3.7, 0.1), Vector3(0, 1.6, -3.8)], [Vector3(8.0, 3.7, 0.1), Vector3(0, 1.6, 3.8)], [Vector3(0.1, 3.7, 8.0), Vector3(-3.8, 1.6, 0)],
			[Vector3(0.1, 3.7, 8.0), Vector3(3.8, 1.6, 0)], [Vector3(8.0, 0.1, 8.0), Vector3(0, 3.4, 0)]]:
		S.laatikko(h, q[0], q[1], varjo).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


## Kiinteä seinäpenkki (Yle 2015, sama kuin taneli_interior.gd:n penkki): paksu istuinlauta, viininpunainen nahkapehmuste saumoineen,
## päätylaudat ja kaksi tummaa vaakalautaa selkänojana. Juuri seinän pinnassa penkin keskellä, pituus L, istuimen yläpinta 0,47.
static func seinapenkki(L: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Seinapenkki"
	var c := PANEL.darkened(0.15)
	var nahka := Ravintola.paallinen(NAHKA)
	S.puu(n, Vector3(L, 0.045, 0.46), Vector3(0, 0.4, 0.26), c)
	S.puu(n, Vector3(L, 0.09, 0.03), Vector3(0, 0.35, 0.475), c.darkened(0.2))
	S.laatikko(n, Vector3(L - 0.1, 0.05, 0.42), Vector3(0, 0.447, 0.25), nahka)
	S.osa(n, B.cyl(0.025, 0.025, L - 0.1, 10), Vector3(0, 0.447, 0.46), nahka, Vector3(0, 0, 90))
	var tyynyja := maxi(1, roundi(L / 0.85))
	for i in range(1, tyynyja):  # pehmusteen saumat
		S.laatikko(n, Vector3(0.008, 0.052, 0.47), Vector3(-L / 2.0 + 0.05 + (L - 0.1) * i / tyynyja, 0.447, 0.252), Ravintola.paallinen(NAHKA.darkened(0.45)))
	var kpl := maxi(2, roundi(L / 1.5)) + 1
	for i in kpl:
		var x := lerpf(-L / 2.0 + 0.03, L / 2.0 - 0.03, float(i) / (kpl - 1))
		S.puu(n, Vector3(0.05, 0.38, 0.4), Vector3(x, 0.19, 0.24), c.darkened(0.1))
		S.puu(n, Vector3(0.06, 0.74, 0.05), Vector3(x, 0.77, 0.035), DARK_WOOD)
	for y: float in [0.78, 1.0]:
		S.puu(n, Vector3(L, 0.13, 0.035), Vector3(0, y, 0.075), DARK_WOOD.lightened(0.05), Vector3(-6, 0, 0))
	S.puu(n, Vector3(L + 0.04, 0.035, 0.1), Vector3(0, 1.15, 0.05), DARK_WOOD)
	return n


## Järeä neliskanttinen puupylväs (Yle 2015, kuten taneli_interior.gd _post): viistetyt kulmat, jalka- ja kattolista.
static func pylvas(korkeus := KATTO) -> Node3D:
	var n := Node3D.new()
	n.name = "Pylvas"
	S.puu(n, Vector3(0.32, korkeus, 0.26), Vector3(0, korkeus / 2.0, 0), PANEL)
	S.puu(n, Vector3(0.26, korkeus, 0.32), Vector3(0, korkeus / 2.0, 0), PANEL)
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			S.puu(n, Vector3(0.042, korkeus, 0.042), Vector3(s * 0.13, korkeus / 2.0, t * 0.13), PANEL.darkened(0.1), Vector3(0, 45, 0))
	S.puu(n, Vector3(0.38, 0.14, 0.38), Vector3(0, 0.07, 0), DARK_WOOD)
	S.puu(n, Vector3(0.4, 0.12, 0.4), Vector3(0, korkeus - 0.06, 0), DARK_WOOD)
	S.puu(n, Vector3(0.36, 0.04, 0.36), Vector3(0, korkeus - 0.15, 0), DARK_WOOD.lightened(0.05))
	return n


## Huurrelasin valo: päivällä vaalea taivas ja katu, illalla tumma sininen ja katulampun lämmin kajo alhaalla (paiva_k 0..1).
static func huurrelasi(paiva_k: float) -> StandardMaterial3D:
	var yo := [Color(0.05, 0.07, 0.13), Color(0.09, 0.1, 0.16), Color(0.34, 0.22, 0.12), Color(0.1, 0.09, 0.09)]
	var pv := [Color(0.5, 0.63, 0.82), Color(0.72, 0.78, 0.83), Color(0.5, 0.48, 0.44), Color(0.3, 0.31, 0.32)]
	var g := Gradient.new()
	var varit := PackedColorArray()
	for i in 4:
		varit.append((yo[i] as Color).lerp(pv[i], paiva_k))
	g.offsets = PackedFloat32Array([0.0, 0.45, 0.82, 1.0])
	g.colors = varit
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 4
	t.height = 64
	t.fill_from = Vector2(0, 0)
	t.fill_to = Vector2(0, 1)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.16, 0.18, 0.2)
	m.roughness = 0.3
	m.emission_enabled = true
	m.emission_texture = t
	m.emission_energy_multiplier = lerpf(0.9, 0.8, paiva_k)  # päivällä himmeämpi: kirkkaampana lasi paloi tasaisen valkoiseksi
	return m


## Kadun puolen ikkuna aukkoon w x h (juuri aukon keskellä alareunassa seinän sisäpinnalla, +Z huoneeseen; Yle 2015): tumma karmi ja
## puitteet (nx ruutua kahdessa rivissä), huurrelasi, leveä ikkunalauta kolmella konsolilla ja ylös vedetty vaalea laskosverho.
static func katuikkuna(w: float, h: float, paiva_k: float, nx := 4) -> Node3D:
	var n := Node3D.new()
	n.name = "Katuikkuna"
	var c := DARK_WOOD.lightened(0.04)
	var k := 0.07
	var zc := -T / 2.0
	for y: float in [k / 2.0, h - k / 2.0]:
		S.puu(n, Vector3(w, k, T + 0.02), Vector3(0, y, zc), c)
	for sx: float in [-1.0, 1.0]:
		S.puu(n, Vector3(k, h, T + 0.02), Vector3(sx * (w - k) / 2.0, h / 2.0, zc), c)
		S.puu(n, Vector3(0.09, h + 0.11, 0.025), Vector3(sx * (w / 2.0 + 0.045), h / 2.0 + 0.055, 0.0125), c)  # vuorilaudat
	S.puu(n, Vector3(w + 0.26, 0.11, 0.03), Vector3(0, h + 0.055, 0.015), c)
	for i in range(1, nx):
		S.puu(n, Vector3(0.05, h - 2.0 * k, 0.06), Vector3(-w / 2.0 + w * i / nx, h / 2.0, zc + 0.02), c)
	S.puu(n, Vector3(w - 2.0 * k, 0.05, 0.065), Vector3(0, h * 0.5, zc + 0.02), c)
	var ruutu := QuadMesh.new()
	ruutu.size = Vector2(w - 2.0 * k + 0.02, h - 2.0 * k + 0.02)
	S.osa(n, ruutu, Vector3(0, h / 2.0, zc - 0.02), huurrelasi(paiva_k))
	var kiilto := S.laatikko(n, Vector3(w - 2.0 * k, h - 2.0 * k, 0.004), Vector3(0, h / 2.0, zc - 0.008), K.lasi(Color(0.8, 0.88, 0.92), 0.1))
	kiilto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Ikkunalauta: leveä lankku, etureunan lista ja konsolit.
	S.puu(n, Vector3(w + 0.3, 0.04, 0.32), Vector3(0, -0.02, 0.11), c.lightened(0.06))
	S.puu(n, Vector3(w + 0.3, 0.07, 0.025), Vector3(0, -0.075, 0.255), c)
	for i in 3:  # konsolit päissä ja keskellä: patterit mahtuvat väliin
		var x := lerpf(-w / 2.0 + 0.05, w / 2.0 - 0.05, i / 2.0)
		S.puu(n, Vector3(0.05, 0.16, 0.05), Vector3(x, -0.12, 0.025), c)
		S.puu(n, Vector3(0.05, 0.05, 0.22), Vector3(x, -0.115, 0.13), c, Vector3(-32, 0, 0))
	# Laskosverho: yläosa suorana, alaosa laskoksilla pinossa, ja nostonarut.
	var kangas := K.kangas(Color(0.74, 0.7, 0.6), 0, Color(0.82, 0.78, 0.68), Color(0.6, 0.56, 0.48), 0.012)
	var vh := h * 0.34
	var vw := w + 0.1
	S.puu(n, Vector3(vw + 0.04, 0.045, 0.05), Vector3(0, h + 0.09, 0.055), c)
	S.laatikko(n, Vector3(vw, vh, 0.006), Vector3(0, h + 0.07 - vh / 2.0, 0.06), kangas)
	for i in 3:  # ommellut vaakakujat
		S.laatikko(n, Vector3(vw, 0.014, 0.012), Vector3(0, h + 0.07 - vh * (i + 1) / 4.0, 0.062), kangas)
	for i in 4:  # pinotut laskokset
		S.laatikko(n, Vector3(vw + 0.004 * i, 0.03, 0.022 + 0.007 * i), Vector3(0, h + 0.07 - vh - 0.012 - i * 0.021, 0.064 + 0.003 * i), kangas, Vector3(8.0 - 5.0 * i, 0, 0))
	for sx: float in [-0.36, 0.0, 0.36]:
		S.laatikko(n, Vector3(0.003, vh, 0.003), Vector3(sx * vw, h + 0.07 - vh / 2.0, 0.071), B.mat(Color(0.86, 0.84, 0.76)))
	S.laatikko(n, Vector3(0.003, 0.55, 0.003), Vector3(vw / 2.0 - 0.04, h - vh - 0.25, 0.085), B.mat(Color(0.86, 0.84, 0.76)))
	S.osa(n, B.cyl(0.009, 0.006, 0.03, 8), Vector3(vw / 2.0 - 0.04, h - vh - 0.54, 0.085), K.puu(c, 1))
	return n


## Messinkinen kynttilälyhty ikkunalaudalla (Yle 2015: kullanväriset lieriöt): vaippa, reunus, kynttilä ja liekin hehku.
static func lyhty() -> Node3D:
	var n := Node3D.new()
	n.name = "Lyhty"
	var m := Ravintola.messinki()
	S.osa(n, B.cyl(0.05, 0.05, 0.11, 20), Vector3(0, 0.055, 0), m)
	S.osa(n, B.cyl(0.054, 0.054, 0.012, 20), Vector3(0, 0.006, 0), m)
	S.osa(n, B.cyl(0.054, 0.054, 0.01, 20), Vector3(0, 0.107, 0), m)
	S.osa(n, B.cyl(0.044, 0.044, 0.002, 20), Vector3(0, 0.111, 0), K.emali(Color(0.2, 0.12, 0.05)))
	S.osa(n, B.cyl(0.018, 0.018, 0.02, 12), Vector3(0, 0.116, 0), K.emali(Color(0.93, 0.9, 0.8)))
	var liekki := S.osa(n, B.sphere(0.008, 8), Vector3(0, 0.134, 0), K.hehku(Color(1.0, 0.75, 0.3), 3.0))
	liekki.scale = Vector3(1, 1.6, 1)
	liekki.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Vihreä emalinen riippuvalaisin pöydän yllä: juuri kuvun alareunan keskellä, johto ja kattorasia korkeudella ylos. Hehkuva
## levy on kuvun valaistu sisäpinta ja lamppu pilkistää reunan alta. Valo itse on kutsujan SpotLight heti kuvun alla, joten mikään
## osa ei heitä varjoa (kutsuja pitää valaisimen myös S.yhdista:n ulkopuolella).
static func riippuvalaisin(ylos: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Riippuvalaisin"
	var vihrea := K.emali(Color(0.06, 0.27, 0.16))
	var messinki := Ravintola.messinki()
	S.osa(n, B.cyl(0.006, 0.006, ylos - 0.2, 6), Vector3(0, 0.2 + (ylos - 0.2) / 2.0, 0), Ravintola.musta(0.6))
	S.osa(n, B.cyl(0.03, 0.05, 0.035, 16), Vector3(0, ylos - 0.0175, 0), K.emali(Color(0.9, 0.88, 0.82)))  # kattorasia
	S.osa(n, B.cyl(0.05, 0.2, 0.13, 32), Vector3(0, 0.065, 0), vihrea)
	S.osa(n, B.cyl(0.03, 0.052, 0.05, 20), Vector3(0, 0.15, 0), vihrea)
	S.osa(n, B.cyl(0.022, 0.03, 0.035, 16), Vector3(0, 0.19, 0), messinki)
	var reuna := TorusMesh.new()
	reuna.inner_radius = 0.193
	reuna.outer_radius = 0.207
	reuna.rings = 32
	reuna.ring_segments = 8
	S.osa(n, reuna, Vector3(0, 0.003, 0), vihrea)
	S.osa(n, B.cyl(0.19, 0.19, 0.006, 32), Vector3(0, 0.004, 0), B.unshaded(Color(1.0, 0.93, 0.74)))
	S.osa(n, B.cyl(0.02, 0.016, 0.03, 12), Vector3(0, 0.0, 0), messinki)
	S.osa(n, B.sphere(0.03, 14), Vector3(0, -0.02, 0), K.hehku(Color(1.0, 0.9, 0.66), 2.5))
	for mi: MeshInstance3D in n.get_children():
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Vääntäjän puujakkara: kolme istuinlautaa (yläpinta ist), pyöristetyt etu- ja takareunat, neljä jalkaa, sivusarjat ja pienat.
## Ulkomitat koko.x x koko.y ja jalkojen paikat ovat täsmälleen pelin vanhan laatikkojakkaran, joten istujan asento ei muutu.
static func puujakkara(koko := Vector2(0.44, 0.4), ist := 0.45, c := Color(0.4, 0.24, 0.13)) -> Node3D:
	var n := Node3D.new()
	n.name = "Puujakkara"
	var jalka := c.darkened(0.2)
	var r := 0.03
	var lauta := (koko.y - 2.0 * r) / 3.0
	for i in 3:
		S.puu(n, Vector3(koko.x, 2.0 * r, lauta - 0.004), Vector3(0, ist - r, (i - 1) * lauta), c.lightened(0.03 + 0.04 * (i % 2)))
	S.puu(n, Vector3(koko.x - 0.01, 0.05, koko.y - 2.0 * r - 0.01), Vector3(0, ist - r, 0), c.darkened(0.5))  # lautojen rakojen pohja
	for sz: float in [-1.0, 1.0]:
		S.osa(n, B.cyl(r, r, koko.x, 12), Vector3(0, ist - r, sz * (koko.y / 2.0 - r)), K.puu(c.lightened(0.03), 1), Vector3(0, 0, 90))
	for dx: float in [-0.17, 0.17]:
		for dz: float in [-0.15, 0.15]:
			S.puu(n, Vector3(0.045, ist - 0.05, 0.045), Vector3(dx, (ist - 0.05) / 2.0, dz), jalka)
		S.puu(n, Vector3(0.03, 0.03, 0.3), Vector3(dx, 0.14, 0), jalka)
		S.puu(n, Vector3(0.022, 0.05, 0.3 - 0.045), Vector3(dx, ist - 0.085, 0), jalka)  # sarja istuimen alla
	return n


## Kapea hylly konsoleilla ikkunoiden yllä (Yle 2015) ja sillä vääntökisojen pokaalit ja vanha kahvipannu. Seinän pinta z = 0,
## juuri hyllyn yläpinnan keskellä.
static func pokaalihylly(lev: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Pokaalihylly"
	S.puu(n, Vector3(lev, 0.025, 0.13), Vector3(0, -0.0125, 0.065), DARK_WOOD.lightened(0.05))
	var kpl := maxi(2, roundi(lev / 0.6)) + 1
	for i in kpl:
		var x := lerpf(-lev / 2.0 + 0.06, lev / 2.0 - 0.06, float(i) / (kpl - 1))
		S.puu(n, Vector3(0.03, 0.11, 0.025), Vector3(x, -0.08, 0.0125), DARK_WOOD)
		S.puu(n, Vector3(0.03, 0.025, 0.12), Vector3(x, -0.06, 0.06), DARK_WOOD, Vector3(-38, 0, 0))
	var messinki := Ravintola.messinki()
	var hopea := K.kromi()
	var paikat := [[-0.36, 0.2, messinki], [-0.16, 0.13, hopea], [0.05, 0.16, messinki], [0.38, 0.11, hopea]]
	for q: Array in paikat:
		var x: float = q[0] * lev
		var kork: float = q[1]
		var m: Material = q[2]
		S.puu(n, Vector3(0.06, 0.025, 0.06), Vector3(x, 0.0125, 0.065), Color(0.1, 0.07, 0.05))  # jalusta
		S.laatikko(n, Vector3(0.04, 0.012, 0.002), Vector3(x, 0.013, 0.096), messinki)  # laatta
		S.osa(n, B.cyl(0.008, 0.016, kork * 0.4, 10), Vector3(x, 0.025 + kork * 0.2, 0.065), m)
		S.osa(n, B.cyl(kork * 0.22, 0.01, kork * 0.45, 16), Vector3(x, 0.025 + kork * 0.4 + kork * 0.225, 0.065), m)
		var rengas := TorusMesh.new()
		rengas.inner_radius = kork * 0.11
		rengas.outer_radius = kork * 0.15
		rengas.rings = 12
		rengas.ring_segments = 6
		for sx: float in [-1.0, 1.0]:
			S.osa(n, rengas, Vector3(x + sx * kork * 0.27, 0.025 + kork * 0.66, 0.065), m, Vector3(90, 0, 0))
	# Kuparinen kahvipannu.
	var kupari := StandardMaterial3D.new()
	kupari.albedo_color = Color(0.72, 0.4, 0.22)
	kupari.metallic = 0.8
	kupari.roughness = 0.35
	var px := 0.22 * lev
	S.osa(n, B.cyl(0.035, 0.055, 0.1, 16), Vector3(px, 0.05, 0.065), kupari)
	S.osa(n, B.cyl(0.012, 0.036, 0.018, 16), Vector3(px, 0.109, 0.065), kupari)
	S.osa(n, B.sphere(0.01, 8), Vector3(px, 0.123, 0.065), Ravintola.musta(0.5))
	K.putkiketju(n, [Vector3(px - 0.05, 0.03, 0.065), Vector3(px - 0.08, 0.07, 0.065), Vector3(px - 0.09, 0.1, 0.065)], 0.008, kupari, 8)
	K.putkiketju(n, [Vector3(px + 0.04, 0.09, 0.065), Vector3(px + 0.085, 0.085, 0.065), Vector3(px + 0.085, 0.035, 0.065), Vector3(px + 0.05, 0.03, 0.065)], 0.006,
		Ravintola.musta(0.5), 8)
	return n


## Mainospeili (pelin oma olutmerkki): savupeili tummassa puukehyksessä, kultaiset viivat ja teksti. Seinän pinta z = 0, juuri keskellä.
static func mainospeili(teksti: String, alateksti: String, koko := Vector2(0.62, 0.44)) -> Node3D:
	var n := Node3D.new()
	n.name = "Mainospeili"
	var w := koko.x
	var hh := koko.y
	S.laatikko(n, Vector3(w, hh, 0.012), Vector3(0, 0, 0.008), Ravintola.tummapeili())
	for s: float in [-1.0, 1.0]:
		S.puu(n, Vector3(w + 0.1, 0.055, 0.035), Vector3(0, s * (hh / 2.0 + 0.02), 0.0175), DARK_WOOD.lightened(0.06))
		S.puu(n, Vector3(0.055, hh + 0.1, 0.035), Vector3(s * (w / 2.0 + 0.02), 0, 0.0175), DARK_WOOD.lightened(0.06))
		S.laatikko(n, Vector3(w - 0.07, 0.006, 0.002), Vector3(0, s * (hh / 2.0 - 0.04), 0.0155), Ravintola.messinki())
		S.laatikko(n, Vector3(0.006, hh - 0.07, 0.002), Vector3(s * (w / 2.0 - 0.04), 0, 0.0155), Ravintola.messinki())
	var l := S.teksti(n, teksti, Vector3(0, hh * 0.1, 0.02), int(w * 26), GOLD)
	S.sovita(l, w - 0.14)
	var a := S.teksti(n, alateksti, Vector3(0, -hh * 0.24, 0.02), int(w * 11), Color(0.93, 0.88, 0.74))
	S.sovita(a, w - 0.14)
	return n


## Tumma taustalauta vanhalle kyltille (B.sign_plate): lauta seinän pinnasta (z = 0) kyltin takapintaan (syv) ja kehyslista 12 mm
## ulompana, kyltin etupinnan tasalla. koko = kyltin leveys ja korkeus.
static func kyltin_tausta(koko: Vector2, syv := 0.034) -> Node3D:
	var n := Node3D.new()
	n.name = "KyltinTausta"
	S.puu(n, Vector3(koko.x + 0.1, koko.y + 0.1, syv), Vector3(0, 0, syv / 2.0), DARK_WOOD.lightened(0.04))
	for s: float in [-1.0, 1.0]:
		S.puu(n, Vector3(koko.x + 0.16, 0.03, syv + 0.012), Vector3(0, s * (koko.y / 2.0 + 0.065), (syv + 0.012) / 2.0), DARK_WOOD)
		S.puu(n, Vector3(0.03, koko.y + 0.16, syv + 0.012), Vector3(s * (koko.x / 2.0 + 0.065), 0, (syv + 0.012) / 2.0), DARK_WOOD)
	return n


## 90-luvun kassakone tiskillä (etu +Z = myyjän puoli, näytön asiakaspuoli -Z): rahalaatikko, viisto näppäimistö, näyttö ja kuittirulla.
static func kassakone() -> Node3D:
	var n := Node3D.new()
	n.name = "Kassakone"
	var runko := K.emali(Color(0.78, 0.75, 0.66))
	var tumma := K.emali(Color(0.2, 0.2, 0.21))
	S.laatikko(n, Vector3(0.4, 0.1, 0.42), Vector3(0, 0.05, 0), runko)  # rahalaatikko
	S.laatikko(n, Vector3(0.37, 0.075, 0.006), Vector3(0, 0.05, 0.212), K.emali(Color(0.7, 0.67, 0.58)))
	S.laatikko(n, Vector3(0.1, 0.012, 0.012), Vector3(0, 0.05, 0.219), tumma)  # vedin
	S.osa(n, B.cyl(0.008, 0.008, 0.004, 10), Vector3(0.14, 0.05, 0.216), K.kromi(), Vector3(90, 0, 0))  # lukko
	S.laatikko(n, Vector3(0.38, 0.1, 0.22), Vector3(0, 0.15, -0.1), runko)  # takaosa: kirjoitin ja näyttö
	var taso := Node3D.new()  # viisto näppäimistö
	taso.position = Vector3(0, 0.1, 0.2)
	taso.rotation.x = deg_to_rad(-20.0)
	n.add_child(taso)
	S.laatikko(taso, Vector3(0.38, 0.03, 0.22), Vector3(0, 0.012, -0.11), runko)
	var e := S.Era.new()
	for i in 4:
		for j in 4:
			var c: Color = Color(0.9, 0.89, 0.84) if i < 3 else [Color(0.75, 0.15, 0.1), Color(0.15, 0.4, 0.2), Color(0.2, 0.3, 0.6), Color(0.85, 0.7, 0.2)][j]
			e.laatikko(Vector3(0.034, 0.01, 0.03), Vector3(-0.13 + i * 0.045, 0.031, -0.175 + j * 0.04), c)
	e.laatikko(Vector3(0.07, 0.01, 0.07), Vector3(0.11, 0.031, -0.155), Color(0.25, 0.25, 0.27))
	e.laatikko(Vector3(0.07, 0.01, 0.03), Vector3(0.11, 0.031, -0.055), Color(0.15, 0.4, 0.2))
	e.valmis(taso, "Napit")
	S.laatikko(n, Vector3(0.2, 0.06, 0.05), Vector3(0.07, 0.235, -0.12), tumma, Vector3(-12, 0, 0))  # näyttö
	S.laatikko(n, Vector3(0.17, 0.035, 0.004), Vector3(0.07, 0.24, -0.094), K.hehku(Color(0.1, 0.5, 0.2), 0.5), Vector3(-12, 0, 0))
	S.teksti(n, "12,00", Vector3(0.1, 0.24, -0.091), 2, Color(0.5, 1.0, 0.6)).rotation.x = deg_to_rad(-12.0)
	S.osa(n, B.cyl(0.03, 0.03, 0.07, 14), Vector3(-0.12, 0.2, -0.12), K.emali(Color(0.95, 0.95, 0.92)), Vector3(0, 0, 90))  # kuittirulla
	S.laatikko(n, Vector3(0.06, 0.05, 0.001), Vector3(-0.12, 0.235, -0.09), B.mat(Color(0.96, 0.96, 0.93)), Vector3(25, 0, 0))
	return n
