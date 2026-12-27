extends Node
## Luku 3 Tynnyrisauna, korjausminipeli laavulla (#165, tynnyri_korjaus_game.gd, tynnyri_laavu.gd, main.gd
## _tynnyri_korjaus). Ajo: aja.sh scene tynnyri_korjaus.
## Tarkistaa: K1 Santun valinta näkyy, kun tarvikkeet ovat laavulla; K2 keskeytys palauttaa rikkinäisen saunan ja kasan
## eikä aseta lippua; K3 peli alkaa laavulla (Santtu kannolla, läpimenotarkistus); K4 lahot irti (ehjän vääntö on virhe);
## K5 laudat ja naulat (ohi lyönti virhe); K6 vanteet (liika kiristys katkaisee, lukitus vihreällä); K7 tervaus ja valuma;
## K8 kysymys Santulta laskee tähtiä; K9 piippu, ovi, puut ja tuli; K10 loppu: lippu, tähdet, ehjä sauna ja paluu mökille;
## K11 tallennus. Kuvat shot_dir-kansioon jokaisesta vaiheesta (tk_*), toiminnan kohde rajattuna (tk_*_lahi).

const Quests := preload("res://scripts/quests.gd")
const TynnyriSauna := preload("res://scripts/tynnyrisauna.gd")
const Asento := preload("res://tools/testit/asento.gd")

var main
var shot_dir := ""
var vikoja := 0
var g  # käynnissä oleva peli

const ARKI_FIRSTS := ["santtu", "arki_kahvi", "arki_halko", "arki_kalja", "savusauna_loylyt"]
const KAISUA_FIRSTS := ["maatila_kaisua_isanta", "maatila_kaisua_niitto", "maatila_kaisua_karhous", "maatila_kaisua_paalaus",
	"maatila_kaisua_latoon", "maatila_kaisua_puinti", "maatila_kaisua_kuivuri", "maatila_kaisua_paalikauppa"]


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("TK OK " + t)
	else:
		_vika(t)


## Vähintään n ruutua ja n / 60 sekuntia peliaikaa: nopealla koneella (headless) pelkät ruudut loppuivat kesken siirtymien.
func _frames(n: int) -> void:
	var s := 0.0
	var i := 0
	while i < n or s < n / 60.0:
		await get_tree().process_frame
		s += get_process_delta_time()
		i += 1


func _t():
	return main.quests.tarina


func _shot(nimi: String) -> void:
	if shot_dir == "":
		return
	await _frames(4)
	await load("res://tools/testit/ruutu.gd").kuva(self, shot_dir.path_join(nimi + ".png"))
	print("kuva ", nimi)


## Lähikuva: pelin kamera hetkeksi kapeaksi kohti pistettä (pelin kehyksessä), sitten takaisin.
func _shot_lahi(nimi: String, p: Vector3, fov := 24.0) -> void:
	if shot_dir == "":
		return
	var cam: Camera3D = g._cam
	var y0: float = g._yaw
	var p0: float = g._pitch
	g.aim(p)
	g.set_process(false)
	cam.fov = fov
	await _shot(nimi)
	g.set_process(true)
	g._yaw = y0
	g._pitch = p0


func _active() -> String:
	var a: Array = main.quests.active_step(main.tilat.firsts, main.quest_flag)
	return a[1].id if not a.is_empty() else "-"


func _odota_peli() -> bool:
	var n := 0
	while main._tynnyri_peli == null and n < 600:
		await get_tree().process_frame
		n += 1
	g = main._tynnyri_peli
	if g != null:
		g.pidata = true
		g.testi = true  # ei tuulenpuuskia: testi tähtää aim()-funktiolla
		g._gust_t = -1.0
		g._gust_next = 1.0e9
	await _frames(20)
	return g != null


func _odota_loppu() -> void:
	var n := 0
	while (main._tynnyri_peli != null or main.state == "minigame" or main.cutscene._fade.color.a > 0.01) and n < 1500:
		await get_tree().process_frame
		n += 1


func _klik(p: Vector3, n := 1) -> void:
	for i in n:
		g.aim(p)
		await _frames(2)
		g._action()
		await _frames(2)


func _pinta(k: int, z: float, lift := 0.03) -> Vector3:
	var a: float = k * g.STEP
	return Vector3(cos(a) * (g.R + lift), g.CY + sin(a) * (g.R + lift), z)


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	var m = main.mokki
	m.ensure_built()
	tw = 0
	while not m.kaisua.built and tw < 3000:
		await get_tree().process_frame
		tw += 1
	main._ensure_mopo_trip()
	main.clock_min = 12.0 * 60.0
	var q0 = main.quests
	main.quests = Quests.new()
	main.quests.tarina.lahteet = q0.tarina.lahteet
	var tyn0 = main.tynnyri
	main.tynnyri = TynnyriSauna.new()
	var firsts0: Array = main.tilat.firsts.duplicate()
	var fixed0: bool = m.sauna_fixed
	m.sauna_fixed = true
	for f in ARKI_FIRSTS + KAISUA_FIRSTS:
		if not main.tilat.firsts.has(f):
			main.tilat.firsts.append(f)
	for l in ["ilta_esitelty", "hommat_ok", "kaisua_vanteet"]:
		_t().aseta_lippu(l)
	_t().aseta("luottamus", 30.0)
	main.quests.heard["t_alku"] = true
	main.tynnyri.terva = TynnyriSauna.TERVA_L
	main.tynnyri.laudat = TynnyriSauna.LAUDAT
	main.tynnyri.kuljetettu = true
	main._tynnyri_nakyma()

	_k1()
	await _k2()
	await _k3_k10()
	_k11()

	main.quests = q0
	main.tynnyri = tyn0
	main.tilat.firsts = firsts0
	m.sauna_fixed = fixed0
	main._tynnyri_nakyma()
	print("TK tulos: %s" % ("kaikki kunnossa" if vikoja == 0 else "%d vikaa" % vikoja))


## K1: valinta Santulla, kun tarvikkeet ovat laavulla ja sauna korjaamatta.
func _k1() -> void:
	_ok(_active() == "t_korjaus", "K1 aktiivinen vaihe %s" % _active())
	var o: Array = main._talk_options("santtu")
	var ids: Array = o.map(func(x: Dictionary) -> String: return x.id)
	_ok("tynnyri_korjaa" in ids, "K1 Santun valinta: %s" % str(ids))


## K2: keskeytys kesken irrotuksen: sauna ja kasa ennalleen, ei lippua.
func _k2() -> void:
	main._tynnyri_korjaus()
	if not await _odota_peli():
		_vika("K2 peli ei alkanut")
		return
	var body: Node3D = main.mopo_trip.neittava.barrel_body()
	var laho: Dictionary = g._laho[0]
	var n: Node3D = laho.node
	var xf0: Transform3D = n.transform
	await _klik(_pinta(laho.k, laho.z), 3)
	_ok(laho.vaannot == 3, "K2 laho pala irti ennen keskeytystä")
	await _frames(40)
	g._quit()
	await _odota_loppu()
	_ok(n.visible and n.transform.is_equal_approx(xf0), "K2 laho pala palautui paikalleen")
	_ok(body.get_node("TynnyriRikki").visible and body.get_node("TynnyriTarvikkeet").visible and not body.get_node("TynnyriEhja").visible,
		"K2 sauna rikki ja kasa koossa")
	_ok(not _t().lippu("tynnyrisauna_korjattu") and main.state == "ulkona" and main.player.visible, "K2 ei lippua, takaisin mökillä (%s)" % main.state)


func _k3_k10() -> void:
	main._tynnyri_korjaus()
	if not await _odota_peli():
		_vika("K3 peli ei alkanut")
		return
	var host: Node3D = g.kota
	_ok(main.state == "minigame" and not main.player.visible and not main.mokki.santtu.visible, "K3 peli laavulla, pelaaja ja mökin Santtu piilossa")
	_ok(host.santtu != null and host.santtu.current().begins_with("Sitting"), "K3 Santtu istuu kannolla")
	await _frames(30)
	_ok(Asento.solids(host.santtu, host) == 0, "K3 Santun läpimenot (kanto, maa)")
	await _shot("tk_alku")
	await _shot_lahi("tk_alku_kylki", Vector3(g.R, g.CY - 0.3, -0.2), 40.0)
	var sp: Vector3 = host.santtu.position + Vector3(0, 0.8, 0)
	await _shot_lahi("tk_santtu_kannolla", sp, 30.0)

	# K4: ehjän laudan vääntö on virhe, lahot irti.
	var v0: int = g.virheet
	await _klik(_pinta(27, 0.0))
	_ok(g.virheet == v0 + 1, "K4 ehjän vääntö on virhe (%d)" % g.virheet)
	await _frames(50)
	for i in g._laho.size():
		var l: Dictionary = g._laho[i]
		await _klik(_pinta(l.k, l.z), 2)
		if i == 0:
			await _shot_lahi("tk_irti_lahi", _pinta(l.k, l.z), 30.0)
		await _klik(_pinta(l.k, l.z), 1)
	await _frames(40)
	_ok(g.vaihe == "laudat", "K4 lahot irti: vaihe %s, väännöt %s" % [g.vaihe, str(g._laho.map(func(l: Dictionary) -> int: return l.vaannot))])
	await _shot("tk_irti_valmis")

	# K5: laudat ja naulat; ohi lyönti on virhe.
	v0 = g.virheet
	for pi in g._paikat.size():
		var p: Dictionary = g._paikat[pi]
		for j in 2:
			await _klik(_pinta(p.k, p.z + (0.0 if j == 0 else 0.05)))
			await _frames(25)
			if pi == 0 and j == 0:
				await _klik(_pinta(p.k, p.z + 0.05, 0.07))  # laudan keskelle, ei naulaan
				_ok(g.virheet == v0 + 1, "K5 ohi lyönti on virhe (%d)" % g.virheet)
				await _frames(50)
			for nl: Dictionary in p.naulat:
				if nl.lauta != j:
					continue
				var tries := 0
				while nl.lyonnit < 2 and tries < 6:
					await _klik(g.to_local((nl.node as Node3D).global_position))
					tries += 1
				if pi == 0 and j == 0 and nl == p.naulat[0]:
					await _shot_lahi("tk_naula_lahi", g.to_local((nl.node as Node3D).global_position), 20.0)
		if pi == 2:
			await _shot("tk_laudat_kesken")
	await _frames(20)
	var tila: Array = []
	for p: Dictionary in g._paikat:
		tila.append([p.k, p.z, p.laudat.map(func(b: Node3D) -> bool: return b.visible), p.naulat.map(func(x: Dictionary) -> int: return x.lyonnit)])
	_ok(g.vaihe == "vanteet", "K5 laudat naulattu: vaihe %s, paikat %s" % [g.vaihe, str(tila)])
	if g.vaihe != "vanteet":
		return
	await _shot_lahi("tk_laudat_valmis", Vector3(g.R, g.CY - 0.3, -0.2), 45.0)

	# K6: vanteet kasasta, ylikiristys ja lukitus.
	var c: Vector3 = g.KASA + g.KASA_VANTEET
	var gy: float = g.ground_y(Vector2(c.x + 1.0, c.z))
	await _klik(Vector3(c.x + 1.0, gy + 0.04, c.z))
	_ok(g._vanne_paalla, "K6 vanne kasasta kuoreen")
	g.aim(Vector3(g.R, g.CY - 0.2, -0.9))
	await _shot("tk_vanne_loysa")
	v0 = g.virheet
	var naps := false
	for i in 14:
		await _klik(g.pultti_nyt())
		if g.virheet > v0:
			naps = true
			break
	_ok(naps, "K6 liika kiristys katkaisee pultin")
	await _frames(50)
	for vi in 2:
		if vi == 1:
			await _klik(Vector3(c.x + 1.0, gy + 0.04, c.z))
		var tries := 0
		while g._vanteet[vi].kireys < g.KIREYS_OK.x + 0.03 and tries < 12:
			await _klik(g.pultti_nyt())
			tries += 1
		if vi == 0:
			g.aim(g.pultti_nyt() + Vector3(0, -0.25, 0))
			await _shot("tk_vanne_kiristys")
		g._alt_action()
		await _frames(10)
	_ok(g.vaihe == "terva" and g._vanteet[0].lukossa and g._vanteet[1].lukossa, "K6 vanteet lukossa: vaihe %s" % g.vaihe)

	# K7: tervaus pensseli pohjassa solu kerrallaan (aika-askel annetaan suoraan: ruutu kerrallaan liian hidas); yksi
	# kohta valuu (sama solu yli 1,6 s).
	v0 = g.virheet
	await _frames(100)  # kyykkyyn
	var keys: Array = g._solut.keys()
	keys.sort()
	var ohi := []
	for key: Vector2i in keys:  # jokainen solu osuttavissa kyykystä
		var kk: int = TynnyriSauna.KYLKI[key.x]
		g.aim(_pinta(kk, -1.6 + (key.y + 0.5) * g.TERVA_SOLU))
		var hh: Dictionary = g._hit_barrel()
		if hh.is_empty() or hh.k != kk or int((hh.z + 1.6) / g.TERVA_SOLU) != key.y:
			ohi.append([key, kk, hh.get("k", -1)])
	_ok(ohi.is_empty(), "K7 kaikki solut tähdättävissä kyykystä (ohi %s, silmä %s)" % [ohi, g.eye])
	var first := true
	for key: Vector2i in keys:
		if g.vaihe != "terva":
			break
		var k: int = TynnyriSauna.KYLKI[key.x]
		var z: float = -1.6 + (key.y + 0.5) * g.TERVA_SOLU
		g.aim(_pinta(k, z))
		g.pensseli_pohjassa = true
		g._tervaa(0.7)
		if first:
			g._tervaa(1.0)
		g.pensseli_pohjassa = false
		g._tervaa(0.0)  # nappi ylös: seuraava solu alkaa alusta
		if first:
			_ok(g.virheet == v0 + 1, "K7 paikalleen jäänyt pensseli valuttaa (%d)" % g.virheet)
			await _frames(40)
			await _shot_lahi("tk_terva_valuma", _pinta(k, z, 0.07), 25.0)
			first = false
		if key == keys[keys.size() / 2]:
			await _shot("tk_terva_kesken")
	_ok(g.vaihe == "kiuas", "K7 tervattu: vaihe %s (peitto %.2f)" % [g.vaihe, g._terva_peitto()])

	# K8: kysymys Santulta.
	g._kysy()
	_ok(g.kysymykset == 1 and main.mokki.santtu != host.santtu and host._bubble.text.contains("Piippu"), "K8 kysymys: %d, '%s'" % [g.kysymykset, host._bubble.text.left(40)])
	await _frames(90)  # kamera siirtyy oven päätyyn
	await _shot("tk_kiuas_alku")

	# K9: piippu, ovi, puut ja tuli.
	await _klik(g._piippu_paikka())
	await _frames(40)
	await _klik(Vector3(0.05, g.CY - 0.15, g.OVI_Z))
	await _frames(50)
	await _shot("tk_ovi_auki")
	await _klik(Vector3(0.1, g.CY - 0.5, g.KIUAS_Z))
	await _frames(10)
	await _klik(Vector3(0.1, g.CY - 0.5, g.KIUAS_Z))
	await _frames(40)
	_ok(g.vaihe == "loppu" and g.valmis and g.tahdet == 2, "K9 tuli palaa: vaihe %s, tähdet %d" % [g.vaihe, g.tahdet])
	_ok(g.help_text.find("lukitse") < 0 and g.help_text.find("jatka") >= 0, "K10 loppuruudun ohje '%s' (V-241)" % g.help_text)
	await _shot("tk_tuli")
	await _shot_lahi("tk_tuli_lahi", Vector3(0.1, g.CY - 0.5, g.KIUAS_Z), 30.0)
	await _frames(150)
	await _shot_lahi("tk_savu", g._piippu_paikka() + Vector3(0, 1.3, 0), 60.0)
	await _shot("tk_loppu")

	# K10: paluu mökille.
	g.pidata = false
	await _odota_loppu()
	var body: Node3D = main.mopo_trip.neittava.barrel_body()
	_ok(_t().lippu("tynnyrisauna_korjattu") and main.tynnyri.tahdet == 2 and main.tynnyri.kysymykset == 1, "K10 lippu ja tähdet %d" % main.tynnyri.tahdet)
	_ok(body.get_node("TynnyriEhja").visible and not body.get_node("TynnyriRikki").visible and not body.get_node("TynnyriTarvikkeet").visible,
		"K10 sauna ehjä, kasa pois")
	_ok(main.state == "ulkona" and main.player.visible and main.mokki.santtu.visible and not is_instance_valid(host), "K10 takaisin mökillä (%s)" % main.state)
	_ok(not main._tynnyri_korjattavissa() and _active() != "t_korjaus", "K10 korjausvaihe tehty, aktiivinen %s" % _active())


## K11: tähdet ja kysymykset tallentuvat.
func _k11() -> void:
	var cfg := ConfigFile.new()
	main.tynnyri.save_to(cfg)
	var t2 := TynnyriSauna.new()
	t2.load_from(cfg)
	_ok(t2.tahdet == 2 and t2.kysymykset == 1 and t2.kuljetettu, "K11 tallennus")
	_ok(TynnyriSauna.tahdet_kysymyksista(0) == 3 and TynnyriSauna.tahdet_kysymyksista(2) == 2 and TynnyriSauna.tahdet_kysymyksista(3) == 1,
		"K11 tähtiasteikko")
