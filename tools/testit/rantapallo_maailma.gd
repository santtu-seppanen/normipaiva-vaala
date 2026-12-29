extends RefCounted
## Rantajalkapallo oikealla kentällä (scripts/rantapallo_game.gd, retki_kalajoki.gd). Kutsuu main.gd:n kohtaus "kalajoki".
## Ajo: aja.sh scene kalajoki -- [--osa=vaiheet|arki|ilta|video]. Ilman osaa: vaiheet (juhannusaatto).
##   vaiheet = jokainen pelin vaihe kuvina (alku, kuljetus, lataus, potku, nosto, pusku, maali, yli rajan, voitto)
##   arki    = tavallinen päivä: ranta ennen peliä ja sen jälkeen, tila ja hahmot palautuvat
##   ilta    = sama kenttä illalla
##   video   = kokonainen ottelu, jossa tekoäly pelaa molempia

var m: Node
var g: Node3D
var _polku := ""


func _ok(cond: bool, t: String) -> void:
	print(("RP OK " if cond else "TESTI VIKA rantapallo: ") + t)


static func _osa() -> String:
	for a in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if a.begins_with("--osa="):
			return a.trim_prefix("--osa=")
	return "vaiheet"


func _kuva(nimi: String) -> void:
	await (load("res://tools/testit/ruutu.gd") as GDScript).kuva(m, _polku.replace(".png", "_%s.png" % nimi))


func _odota(s: float) -> void:
	var t := 0.0
	while t < s:
		await m.get_tree().process_frame
		t += m.get_process_delta_time()


func _kunnes(ehto: Callable, raja: float) -> bool:
	var t := 0.0
	while t < raja:
		if ehto.call():
			return true
		await m.get_tree().process_frame
		t += m.get_process_delta_time()
	return ehto.call()


func _avaa() -> void:
	m._kalajoki_acted("kentta")
	g = null
	for c in m.retki_int.get_children():
		if c.get_script() == load("res://scripts/rantapallo_game.gd"):
			g = c
	_ok(g != null and m.state == "minigame", "peli on kentän lapsi, tila %s" % m.state)
	var huono := []
	for puoli: float in [-1.0, 1.0]:  # kamera pallon mukana maalin puolella: koko maali ja kulma näkyvät
		g._aseta_kamera(puoli * g.PANOROINTI)
		for q: Vector3 in [Vector3(6, 0, 2.5), Vector3(6, 1.5, 1.5), Vector3(6, 1.5, -1.5), Vector3(0, 0, 2.5), Vector3(0, 0, -2.5)]:
			var r: Vector2 = g._cam.unproject_position(g.to_global(Vector3(q.x * puoli, q.y, q.z)))
			if not Rect2(0, 70, 1280, 580).has_point(r):
				huono.append([q * puoli, r])
	g._aseta_kamera(0.0)
	var a: Vector2 = g._cam.unproject_position(g.to_global(Vector3(-0.2, 0.2, 0)))
	var b: Vector2 = g._cam.unproject_position(g.to_global(Vector3(0.2, 0.2, 0)))
	_ok(huono.is_empty() and a.distance_to(b) >= 38.0, "rajaus: maalit kuvassa %s, pallo %.0f px, kameran etäisyys %.1f m" % [huono, a.distance_to(b), g._cam_d])


## Pelaajan tai pallon tila suoraan kuvattavaan hetkeen.
func _tila(i: int, p: Vector2, face: Vector2, omistaja := -1) -> void:
	g._pl[i].p = p
	g._pl[i].v = Vector2.ZERO
	g._pl[i].face = face
	if omistaja >= 0:
		g._omistaja = omistaja
		g._pallo = Vector3(p.x + face.x * 0.5, 0.2, p.y + face.y * 0.5)


func aja(main: Node, polku: String) -> void:
	m = main
	_polku = polku
	match _osa():
		"video":
			await _video()
		"arki":
			await _arki()
		"ilta":
			m.clock_min = 21 * 60.0 + 40.0
			await _odota(0.5)
			await _kuva("ilta_ranta")
			_avaa()
			g.bot = true
			await _odota(4.0)
			await _kuva("ilta_peli")
			g._score = [3, 1]
			g._lopeta(true)
		_:
			await _vaiheet()
	await m.get_tree().process_frame
	_ok(m.state == "in_retki" and m.retki_int.walker.visible and m.retki_int.walker.controls_enabled and not m.retki_int.busy, "pelin jälkeen kävelijä ohjaimissa, tila %s" % m.state)
	_ok(m.get_viewport().get_camera_3d() == m.retki_int.walker._cam, "kamera palasi kävelijälle")
	for i in 12:
		await m.get_tree().process_frame
	await _kuva("jalkeen")


## Läpimenot: kaikki näkyvät hahmot kentällä ja sen laidalla.
func _lapi(nimi: String) -> void:
	var asento: GDScript = load("res://tools/testit/asento.gd")
	var hahmot := []
	asento._chars(m.retki_int, hahmot)
	var n := 0
	var lkm := 0
	for h: Node3D in hahmot:
		if h.is_visible_in_tree():
			lkm += 1
			n += asento.solids(h, m, 1.2)
	_ok(n == 0, "%s: läpimenoja %d (%d hahmoa)" % [nimi, n, lkm])


func _vaiheet() -> void:
	_avaa()
	g.testi = true
	await _odota(0.7)
	await _kuva("0_alku")
	_lapi("alku")
	await _kunnes(func() -> bool: return g._phase == "peli", 3.0)
	# Kuljetus kohti maalia.
	_tila(1, Vector2(3.4, -0.9), Vector2(-1, 0))
	_tila(0, Vector2(-2.6, 0.6), Vector2(1, 0), 0)
	g._ohj = {"liike": Vector2(1, 0), "spurtti": true, "potku": false, "hyppy": false}
	await _odota(0.55)
	await _kuva("1_kuljetus")
	# Lataus ja potku kulmaan (vahti toisella laidalla, vastustaja jäänyt taakse).
	_tila(1, Vector2(-4.2, -1.0), Vector2(1, 0))
	_tila(0, Vector2(2.2, 0.7), Vector2(1, 0), 0)
	g._mv[1].z = -0.9
	g._mv[1].nako = Vector2(3, -1.6)
	g._ohj = {"liike": Vector2(1, 0.8), "spurtti": false, "potku": true, "hyppy": false}
	await _odota(0.4)
	await _kuva("2_lataus")
	g._ohj.potku = false
	g._mv[1].z = -0.9  # vahti jäi toiselle laidalle
	await _kunnes(func() -> bool: return g._omistaja < 0, 0.5)
	await _kuva("3_potku")
	g._ohj.liike = Vector2.ZERO
	var meni: bool = await _kunnes(func() -> bool: return g._phase == "maali", 1.6)
	_ok(meni and g._score[0] == 1, "potku kulmaan on maali %s (pallo %s, vahti %.2f, %s)" % [g._score, g._pallo, g._mv[1].z, g._tilasto])
	await _odota(0.7)
	await _kuva("4_maali")
	await _kunnes(func() -> bool: return g._phase == "peli", 3.0)
	# Vahti ottaa laukauksen kiinni ja heittää omalleen, sitten sormenpäätorjunta.
	_tila(1, Vector2(-1.5, -1.8), Vector2(1, 0))
	_tila(0, Vector2(2.6, 0.0), Vector2(1, 0))
	g._omistaja = -1
	g._vahdilla = -1
	g._mv[1].z = 0.0
	g._pallo = Vector3(3.4, 0.6, 0.0)
	g._pv = Vector3(7.5, 1.5, 0.1)
	g._uusi_laukaus()
	g._pl[0].cd = 1.5
	var sai: bool = await _kunnes(func() -> bool: return g._vahdilla == 1, 1.2)
	_ok(sai, "vahti ottaa keskelle tulevan pallon kiinni")
	await _odota(0.45)
	await _kuva("4b_vahti_syli")
	_lapi("vahdin syli")
	await _kunnes(func() -> bool: return g._vahdilla < 0, 2.0)
	await _odota(0.25)
	await _kuva("4c_vahti_heitto")
	_tila(1, Vector2(-1.5, -1.8), Vector2(1, 0))
	_tila(0, Vector2(2.6, 0.0), Vector2(1, 0))
	g._omistaja = -1
	g._mv[1].z = 0.2
	g._pallo = Vector3(4.4, 0.7, 0.85)
	g._pv = Vector3(11.0, 1.4, 0.0)
	g._uusi_laukaus()
	g._mv[1].ohi = false
	g._pl[0].cd = 1.5
	for i in 40:  # torjunta osuu 70 %:lla: siemen niin, että tämä osuu
		g._rng.seed = i
		if g._rng.randf() < 0.5:
			g._rng.seed = i
			break
	var torjui: bool = await _kunnes(func() -> bool: return g._mv[1].torjunta > 0.0, 0.8)
	_ok(torjui, "vahti torjuu sormenpäillä")
	await _odota(0.2)
	await _kuva("4d_vahti_torjunta")
	await _odota(0.7)
	g._phase = "peli"
	g._vahdilla = -1
	# Nosto ja pusku.
	_tila(1, Vector2(-3.4, 1.0), Vector2(1, 0))
	_tila(0, Vector2(1.6, 0.0), Vector2(1, 0), 0)
	await _odota(0.1)
	g._ohj = {"liike": Vector2.ZERO, "spurtti": false, "potku": false, "hyppy": true}
	await _odota(0.12)
	g._ohj.hyppy = false
	await _odota(0.38)
	_ok(g._pallo.y > 1.2, "nosto vie pallon ilmaan (%.2f m)" % g._pallo.y)
	await _kuva("5_nosto")
	g._pallo = Vector3(g._pl[0].p.x + 0.35, 2.75, g._pl[0].p.y)
	g._pv = Vector3(0, -0.5, 0)
	g._pl[0].cd = 0.0
	g._ohj = {"liike": Vector2(1, 0), "spurtti": false, "potku": false, "hyppy": true}
	var puski: bool = await _kunnes(func() -> bool: return g._tilasto.puskut[0] > 0, 0.8)
	_ok(puski, "pusku osui ilmassa olevaan palloon")
	await _kuva("6_pusku")
	g._ohj = {"liike": Vector2.ZERO, "spurtti": false, "potku": false, "hyppy": false}
	await _odota(0.9)
	# Liika voima: yli maalin ja rajan. Lähtö omalta puolelta: latauksen aikana juostaan 1,6 m, ja alle 3 metristä vahti yltää vielä palloon.
	g._phase = "peli"
	g._vahdilla = -1
	_tila(1, Vector2(-4.4, -1.6), Vector2(1, 0))
	_tila(0, Vector2(-0.8, 0.8), Vector2(1, 0), 0)
	g._ohj = {"liike": Vector2(1, 0), "spurtti": false, "potku": true, "hyppy": false}
	await _odota(0.9)
	await _kuva("7_liikaa")
	g._ohj.potku = false
	var ennen: int = g._score[0]
	var yli: bool = await _kunnes(func() -> bool: return g._phase == "ulkona", 2.0)
	_ok(yli and g._score[0] == ennen, "täysi lataus nousee yli maalin (%s)" % g._phase)
	await _kuva("8_yli")
	g._ohj.liike = Vector2.ZERO
	await _kunnes(func() -> bool: return g._phase == "peli", 3.0)
	# Vastustaja saa pallon ja tekee maalin.
	_tila(0, Vector2(2.0, 2.0), Vector2(1, 0))
	_tila(1, Vector2(-1.4, 0.0), Vector2(-1, 0), 1)
	await _kunnes(func() -> bool: return g._pl[1].potku > 0.0 or g._phase == "maali", 6.0)
	await _kuva("9_vastustaja")
	var m1: bool = await _kunnes(func() -> bool: return g._phase == "maali", 8.0)
	print("RP vastustajan yritys: maali %s, tulos %s" % [m1, g._score])
	await _odota(0.6)
	await _kuva("10_vastus_maali")
	# Voitto.
	g._score = [2, 1]
	g._phase = "peli"
	g._omistaja = -1
	g._vahdilla = -1
	_tila(1, Vector2(-4.0, 1.6), Vector2(1, 0))
	_tila(0, Vector2(3.0, 0.0), Vector2(1, 0), 0)
	g._mv[1].z = 0.95
	g._mv[1].nako = Vector2(3, 1.8)
	g._ohj = {"liike": Vector2(1, -0.8), "spurtti": false, "potku": true, "hyppy": false}
	await _odota(0.3)
	g._ohj = {"liike": Vector2(1, -0.8), "spurtti": false, "potku": false, "hyppy": false}
	await _kunnes(func() -> bool: return g._phase == "loppu", 5.0)
	await _odota(0.8)
	await _kuva("11_voitto")
	_lapi("voitto")
	_ok(g._phase == "loppu" and g._score[0] == 3, "ottelu päättyi %s" % [g._score])
	await _odota(1.0)
	await _kuva("12_voitto2")
	g._lopeta(true)


func _arki() -> void:
	m.retki_int.set_juhannus(false)
	await _odota(0.4)
	await _kuva("arki_ranta")
	m.retki_int.walker.position = Vector3(-1.6, 0, 1.0)
	await _odota(0.5)
	await _kuva("arki_kentalla")
	_avaa()
	g.bot = true
	await _odota(5.0)
	await _kuva("arki_peli")
	await _odota(2.0)
	await _kuva("arki_peli2")
	g._score = [1, 3]
	g._lopeta(false)


func _video() -> void:
	await _odota(1.0)
	_avaa()
	g.bot = true
	seed(4)
	g._rng.seed = 21
	await _kunnes(func() -> bool: return g._phase == "loppu", 75.0)
	await _odota(3.4)
	g._lopeta(g._score[0] > g._score[1])
