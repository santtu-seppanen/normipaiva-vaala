extends Node
## Tikan treenitilat (#528, scripts/darts_treeni.gd, main.gd _tikka_valikko). Ajo: aja.sh scene mokki_tikkatreeni [--vain=darts|tehtavat|mokki|muut] (tehtavat = tikan numerot ja tuplat)
## Molemmat taulut: E avaa valikon, "Treenaa" ja vapaa heitto näppäimillä, heitot, sarja ja keskiarvo lasketaan, F palauttaa
## pihalle. Tehtävät (numerot, tuplat, kympit) heitetään ohjatuin osumin: tulos, oma ennätys ja se, ettei huonompi tulos muuta
## sitä. Koko ajan: ei kaljoja, humala, tilat, kisan ennätykset ja Tikkamestari ennallaan. Lisäksi treeni Santun ollessa poissa
## (kisan riviä ei voi valita), huojunta humalassa ja ennätykset tallennuksesta takaisin. Kuvat _<peli>_*. Rivit TT.

const DartsGame := preload("res://scripts/darts_game.gd")
const DartsTreeni := preload("res://scripts/darts_treeni.gd")
const Mokki := preload("res://scripts/mokki.gd")

var main
var path := ""
var vikoja := 0


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("TT OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


func _ruutuja(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Oikea näppäinpainallus (näppäinasetuksen fyysinen näppäin).
func _nappi(toiminto: String) -> void:
	for ev: InputEvent in InputMap.action_get_events(toiminto):
		if ev is InputEventKey:
			for alas in [true, false]:
				var k: InputEventKey = ev.duplicate()
				k.pressed = alas
				Input.parse_input_event(k)
				await _ruutuja(2)
			return
	_ok(false, "toiminnolla %s ei ole näppäintä" % toiminto)


func _kuva(nimi: String) -> void:
	if path != "" and DisplayServer.get_name() != "headless":
		await load("res://tools/testit/ruutu.gd").kuva(self, path.replace(".png", nimi + ".png"))


func _peli() -> Node3D:
	for c in main.mokki.get_children():
		if c is DartsGame and not c.is_queued_for_deletion():
			return c
	return null


func _taululle(peli: String) -> void:
	var puu: Vector3 = Mokki.MTIKKA_TREE if peli == "mokki" else Mokki.DART_TREE
	main.walker_out.global_position = main.mokki.gpos(puu + Vector3(0.2, 0.4, -1.1))
	for i in 90:  # kamera ehtii siirron perässä
		await get_tree().physics_frame


## Kursori riville id ja E.
func _valitse(id: String) -> void:
	var rivit: Array = main._item_menu._items.map(func(r: Array) -> String: return r[0])
	_ok(id in rivit, "valikossa on rivi %s %s" % [id, rivit])
	for i in rivit.size():
		if main._item_menu._items[main._item_menu._sel][0] == id:
			break
		await _nappi("back")
	await _nappi("interact")


## Heitto ohjattuun kohtaan (hajonta ja huojunta pois), odottaa osuman ja mahdollisen tauon.
func _heita(g: Node3D, kohta: Vector2, odota := true) -> void:
	for i in 600:
		if g._phase == "aim":
			break
		await get_tree().process_frame
	g._throw()
	g._flying.hit = kohta
	g._flying.t = 0.9  # lento lyhyeksi: testissä heitetään satakunta tikkaa
	while g._phase == "fly":
		await get_tree().process_frame
	if odota and g._phase == "pause":
		g._pause_t = 0.0
		await _ruutuja(2)


## Numeron keskikohta taulussa (tupla: tuplarenkaan keskellä).
func _kohta(n: int, tupla: bool) -> Vector2:
	var a := deg_to_rad(90.0 - 18.0 * DartsGame.ORDER.find(n))
	return Vector2.from_angle(a) * (0.166 if tupla else 0.13)


func _lopeta(g: Node3D) -> void:
	await load("res://tools/testit/pida.gd").f(get_tree())
	for i in 240:
		if not is_instance_valid(g):
			break
		await get_tree().process_frame
	await _ruutuja(2)
	_ok(main.state == "ulkona" and main.player.visible and main.player.controls_enabled and main._hud.visible,
		"F palauttaa pihalle (tila %s, hahmo %s näkyy %s, ohjaus %s, hud %s)" % [main.state, main.player.name, main.player.visible, main.player.controls_enabled, main._hud.visible])


## Asiat, joihin treeni ei saa koskea.
func _tilanne() -> Dictionary:
	var t := {"tikka": main.tikka_ennatys, "mtikka": main.mtikka_ennatys, "kaljat": main.beers,
		"mestari": [main.tilat.firsts.has("tikka"), main.tilat.firsts.has("mokkitikka"), main.tilat.firsts.has("tikka_voitto"), main.tilat.firsts.has("mokkitikka_voitto")],
		"yli": main.tilat.yli}
	return t


func run() -> void:
	var vain := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.trim_prefix("--vain=")
	seed(528)
	main._testi_hud = true  # --nohud piilottaisi HUD:n ja valikon joka ruudussa
	main._hud.visible = true
	RenderingServer.render_loop_enabled = false  # vain kuvattavat ruudut piirretään (ruutu.gd)
	main.tikka_treeni = {}
	main.tikka_ennatys = 71
	main.mtikka_ennatys = 88
	_ok(DartsTreeni.parempi("numerot", 30, 34) and not DartsTreeni.parempi("numerot", 35, 34) and DartsTreeni.parempi("numerot", 50, 0)
		and DartsTreeni.parempi("tuplat", 5, 4) and not DartsTreeni.parempi("kympit", 0, 0), "ennätyksen vertailu")
	_ok(main.mokki.santtu != null, "piha valmis")
	for peli: String in ["darts", "mokki"]:
		if vain == "" or vain == peli:
			await _peli_lapi(peli)
	if vain == "" or vain == "tehtavat":
		var alku := _tilanne()
		await _numerot()
		await _tuplat()
		_ok(_tilanne() == alku, "tehtävät: kisan ennätykset, kaljat ja Tikkamestari ennallaan")
		await _ennatysvalikko("darts")
	if vain == "" or vain == "muut":
		await _poissa()
		await _humala()
		_tallennus()
	print("TT valmis, vikoja %d" % vikoja)


func _peli_lapi(peli: String) -> void:
	var alku := _tilanne()
	var mieli := [main.tilat.value("moraali"), main.tilat.value("keskittyminen"), main.tilat.value("humala")]
	await _taululle(peli)
	_ok("treeni" in main._hint.text, "%s: vihje '%s'" % [peli, main._hint.text])
	await _nappi("interact")
	_ok(main._item_menu.is_open() and main._menu_mode == "tikka", "%s: E avaa valikon" % peli)
	await _kuva("_%s_1_valikko" % peli)
	await _valitse("treeni")
	_ok(main._item_menu.is_open(), "%s: treenin valinta auki" % peli)
	await _kuva("_%s_2_treenivalikko" % peli)
	await _valitse("takaisin")
	_ok(main._item_menu.is_open() and main._item_menu._items[0][0] == "kisa", "%s: Takaisin vie ensimmäiseen valikkoon" % peli)
	await _valitse("treeni")
	await _valitse("vapaa")
	var g := _peli()
	_ok(g != null and g is DartsTreeni and g.tehtava == "vapaa" and main.state == "minigame", "%s: vapaa heitto alkaa" % peli)
	if g == null:
		return
	_ok(g.kippis == null and main.mokki.watcher_node("santtu").visible, "%s: Santtu jää pihalle, ei kippistä" % peli)
	# Yksi heitto oikealla näppäimellä: hajonta on käden oma.
	while g._phase != "aim":
		await get_tree().process_frame
	await _kuva("_%s_3_vapaa_alku" % peli)
	await _nappi("interact")
	while g._phase == "fly":
		await get_tree().process_frame
	_ok(g.heittoja == 1 and "cm tähtäimestä" in g._sub.text, "%s: E heittää: '%s'" % [peli, g._sub.text])
	var odotettu: int = g.summa
	var kohdat: Array = [Vector2(0.012, 0.103), Vector2(-0.03, 0.06)] if peli == "darts" else [Vector2(0.01, 0.005), Vector2(-0.05, 0.03), Vector2(0.08, -0.02), Vector2(0.0, 0.3)]
	for q: Vector2 in kohdat:
		odotettu += int((DartsGame.score(q) if peli == "darts" else DartsGame.score_mokki(q))[0])
		await _heita(g, q, false)
	await _ruutuja(3)
	await _kuva("_%s_4_vapaa_sarja" % peli)
	var n: int = kohdat.size() + 1
	_ok(g.heittoja == n and g.summa == odotettu and absf(g.keskiarvo() - float(odotettu) / n) < 0.001, "%s: %d heittoa, summa %d, keskiarvo %.2f" % [peli, g.heittoja, g.summa, g.keskiarvo()])
	_ok(g._phase == "pause" and g.sarja.size() == g._darts() and "Sarjan keskiarvo" in g._score_l.text, "%s: sarja täynnä, keskiarvo näkyy" % peli)
	for i in 3 * g._darts():
		await _heita(g, Vector2(0.02, 0.05))
	_ok(g.heittoja == n + 3 * g._darts() and g._phase == "aim" and g._thrown.is_empty(), "%s: heittoja rajatta (%d), taulu tyhjenee sarjojen välissä" % [peli, g.heittoja])
	_ok(g.beers == 0 and g._santtu == 0 and g._santun_kierrokset.is_empty(), "%s: ei kaljoja eikä Santun vuoroja" % peli)
	await _lopeta(g)
	_ok("keskiarvo" in main._msg.text, "%s: yhteenveto '%s'" % [peli, main._msg.text])
	if peli == "mokki":
		await _kympit()
	var loppu := _tilanne()
	_ok(loppu == alku, "%s: kisan ennätykset, kaljat ja Tikkamestari ennallaan %s" % [peli, loppu])
	var mieli2 := [main.tilat.value("moraali"), main.tilat.value("keskittyminen"), main.tilat.value("humala")]
	_ok(mieli2[0] <= mieli[0] + 0.001 and mieli2[1] <= mieli[1] + 0.001 and mieli2[2] <= mieli[2] + 0.001, "%s: moraali, keskittyminen ja humala eivät nouse %s -> %s" % [peli, mieli, mieli2])
	if peli == "mokki":
		await _ennatysvalikko(peli)
	# Kisa alkaa samasta valikosta entisellään: Santun vuorot ja kaljat.
	await _taululle(peli)
	await _nappi("interact")
	await _valitse("kisa")
	var k := _peli()
	_ok(k != null and not k is DartsTreeni and k.mode == peli and k.kippis != null, "%s: kisa Santtua vastaan alkaa valikosta" % peli)
	if k != null:
		await _lopeta(k)


## Tehtävien ennätykset valikossa; Q sulkee.
func _ennatysvalikko(peli: String) -> void:
	await _taululle(peli)
	await _nappi("interact")
	await _valitse("treeni")
	_ok(main._item_menu._items.any(func(r: Array) -> bool: return "ennätys" in r[1]), "%s: ennätykset valikossa %s" % [peli, main._item_menu._items])
	await _kuva("_%s_8_ennatykset" % peli)
	await _nappi("bell")
	_ok(not main._item_menu.is_open() and main.player.controls_enabled, "%s: Q sulkee valikon" % peli)


func _numerot() -> void:
	main._start_darts("darts", "numerot")
	var g := _peli()
	var tikkoja := 0
	for k in 20:
		if k % 5 == 2:  # ohi: väärä numero ei kelpaa
			await _heita(g, _kohta(g.kohteet[0] % 20 + 1, false))
			tikkoja += 1
			_ok(g.osumia == k, "numerot: väärä numero ei vie eteenpäin")
		if k == 6:
			while g._phase != "aim":
				await get_tree().process_frame
			await _kuva("_darts_5_numerot")
		await _heita(g, _kohta(g.kohteet[0], k % 3 == 0))
		tikkoja += 1
	_ok(g._phase == "valmis" and g.heittoja == tikkoja and int(main.tikka_treeni.get("numerot", 0)) == tikkoja, "numerot: valmis %d tikalla, ennätys %s" % [tikkoja, main.tikka_treeni])
	await _ruutuja(3)
	await _kuva("_darts_6_numerot_valmis")
	# Uudestaan E:llä: huonompi tulos ei muuta ennätystä.
	await get_tree().create_timer(0.7).timeout
	await _nappi("interact")
	_ok(g._phase in ["pause", "aim"] and g.heittoja == 0 and g.kohteet.size() == 20, "numerot: E aloittaa alusta")
	for k in 8:
		await _heita(g, Vector2(0.0, 0.3))
	for k in 20:
		await _heita(g, _kohta(g.kohteet[0], false))
	_ok(g._phase == "valmis" and g.heittoja == 28 and int(main.tikka_treeni.numerot) == tikkoja, "numerot: huonompi tulos (%d) ei muuta ennätystä (%d)" % [g.heittoja, main.tikka_treeni.numerot])
	await _lopeta(g)


func _tuplat() -> void:
	main._start_darts("darts", "tuplat")
	var g := _peli()
	for k in DartsTreeni.TUPLA_TIKAT:
		if k == 3:  # edellinen osui tuplaan: uusi kohde ei ole tikan alla
			while g._phase != "aim":
				await get_tree().process_frame
			await _kuva("_darts_7_tuplat")
		await _heita(g, _kohta(g.kohteet[0], k % 2 == 0))  # joka toinen osuu tuplaan, joka toinen saman numeron yksöseen
	_ok(g._phase == "valmis" and g.osumia == 15 and int(main.tikka_treeni.get("tuplat", 0)) == 15, "tuplat: %d osumaa %d tikalla, ennätys %s" % [g.osumia, g.heittoja, main.tikka_treeni.get("tuplat")])
	await _lopeta(g)


func _kympit() -> void:
	main._start_darts("mokki", "kympit")
	var g := _peli()
	for k in 4:
		await _heita(g, Vector2(0.005, -0.004))
	_ok(g.putki == 4 and int(main.tikka_treeni.get("kympit", 0)) == 4, "kympit: putki 4 yli sarjan, ennätys heti")
	await _heita(g, Vector2(0.05, 0.0), false)
	_ok(g.putki == 0 and g.pisin == 4, "kympit: kahdeksikko katkaisee putken")
	await _ruutuja(3)
	await _kuva("_mokki_5_kympit")
	for k in 2:
		await _heita(g, Vector2.ZERO)
	_ok(g.putki == 2 and int(main.tikka_treeni.kympit) == 4, "kympit: lyhyempi putki ei muuta ennätystä")
	await _lopeta(g)


## Heippapäivän aamu: Santtu Vaalassa. Kisan rivi näkyy, mutta sitä ei voi valita; treeni toimii.
func _poissa() -> void:
	var vanha := [main.arki.heippa_day, main.arki.palannut, main.clock_min]
	main.arki.heippa_day = main.day
	main.arki.palannut = false
	main.clock_min = 9.0 * 60.0
	await _taululle("darts")
	_ok(main.arki.santtu_poissa(), "Santtu poissa")
	await _nappi("interact")
	_ok(main._item_menu.is_open() and main._item_menu._items[0][0] == "kisa" and main._item_menu._sel == 1, "poissa: kisa näkyy, valmiina treenin rivi")
	await _nappi("forward")
	await _nappi("interact")
	_ok(main._item_menu.is_open() and _peli() == null and main.state == "ulkona", "poissa: kisaa ei voi valita")
	await _kuva("_poissa_valikko")
	await _valitse("treeni")
	await _valitse("vapaa")
	var g := _peli()
	_ok(g is DartsTreeni, "poissa: treeni alkaa")
	if g != null:
		_ok(g.huutelijat.filter(func(h: Dictionary) -> bool: return h.nimi == "Santtu").is_empty(), "poissa: Santtu ei huutele")
		await _heita(g, Vector2.ZERO)
		await _lopeta(g)
	main.arki.heippa_day = vanha[0]
	main.arki.palannut = vanha[1]
	main.clock_min = vanha[2]


## Humala huojuttaa kättä myös treenissä, eikä muutu treenin aikana.
func _humala() -> void:
	var laajuus := {}
	for h: float in [0.0, 0.7]:
		main.tilat.add("humala", h - main.tilat.value("humala"))
		main._start_darts("darts", "vapaa")
		var g := _peli()
		while g._phase != "aim":
			await get_tree().process_frame
		var d0: float = g.drunk
		var isoin := 0.0
		for i in 400:
			g._t = i * 0.05
			isoin = maxf(isoin, g._sway().length())
		laajuus[h] = isoin
		for k in 6:
			await _heita(g, Vector2.ZERO)
		if h > 0.0:
			_ok(d0 > 0.3 and absf(g.drunk - d0) < 0.001, "humala treenissä %.2f -> %.2f" % [d0, g.drunk])
		await _lopeta(g)
	_ok(laajuus[0.7] > laajuus[0.0] * 2.0, "käsi huojuu humalassa enemmän (%.3f m, selvänä %.3f m)" % [laajuus[0.7], laajuus[0.0]])
	main.tilat.add("humala", -main.tilat.value("humala"))


func _tallennus() -> void:
	var oikea := {"numerot": 31, "tuplat": 6, "kympit": 5}
	main.tikka_treeni = oikea.duplicate()
	main._save_game()
	var cfg := ConfigFile.new()
	cfg.load(main.SAVE_PATH)
	_ok(cfg.get_value("mokki", "tikka_treeni", {}) == oikea, "ennätykset tallennuksessa")
	main.tikka_treeni = {}
	main._load_game()
	_ok(main.tikka_treeni == oikea and main.tikka_ennatys == 71 and main.mtikka_ennatys == 88, "ennätykset takaisin latauksessa %s" % main.tikka_treeni)
