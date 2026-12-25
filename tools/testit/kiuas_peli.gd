extends "res://tools/testit/kivet_peli.gd"
## Savusaunan kiuas (scripts/kiuas.gd) ja kiuaskivien vaihto (scripts/kiuas_game.gd) oikeassa savusaunassa ilman koko pihaa.
## aja.sh tscn tools/testit/kiuas_peli.tscn [--osa=malli | --osa=kadet [--haku] | --osa=kattavuus]
## Tarkistaa: kiukaan mallin kuvat kolmessa tilassa (rapautuneet kivet, vaihto kesken, uudet kivet), ladottujen kivien välit oikeista
## verkoista kaikilla uusien kivien järjestyksillä, pelin vaiheet ja säännöt (päältä ensin, isot alas, pienet päälle), käden
## asennot (NIVEL_LOKI=1), käden osuvuuden kiveen ja läpimenot. Käden apurit tulevat kivet_peli.gd:stä.

const Kiuas := preload("res://scripts/kiuas.gd")
const KiuasGame := preload("res://scripts/kiuas_game.gd")
const KiuasAuto := preload("res://tools/testit/kiuas_auto.gd")
const Tyo := preload("res://scripts/savusauna_tyo.gd")

var runko: Node3D  # savusaunan runko (mokki.gd _build_savusauna)
var kiuas: Node3D  # kiukaan kehys
var kivet: Node3D  # vaihdettavat kivet pelin ulkopuolella (mokki.gd _kiuas_kivet)
var kulmakuvat := false  # --osa=kadet: jokaisesta käden asennosta kuvat myös sivuilta ja ylhäältä


class Sauna extends Node3D:
	var hahmo: Node3D
	var kupla: Label3D
	var kiuas: Array = []
	var kivet: Node3D

	func h(_x: float, _z: float) -> float:
		return 0.0

	func watcher_node(_who: String) -> Node3D:
		return hahmo

	func watcher_bubble(_who: String) -> Label3D:
		return kupla

	func watcher_say(_who: String, text: String, _s: float) -> void:
		kupla.text = text

	func sauna_katto_esiin() -> void:
		pass

	func kiuas_piiloon(piiloon: bool) -> void:
		kivet.visible = not piiloon
		if not piiloon:
			Kiuas.kivet(kivet, kiuas, not Kiuas.valmis(kiuas))


func _ready() -> void:
	out = "user://kiuas_peli"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_sauna()
	await _frames(10)
	if args.has("--osa=malli"):
		await _malli()
	else:
		kulmakuvat = args.has("--osa=kadet")
		_peli()
		await _frames(20)
		if args.has("--osa=video"):
			await _video()
		elif args.has("--osa=lepo"):
			await Auto.vaiheeseen(g, "vapaa")
			await _hae_lepo([_kiukaasta(1), _kiukaasta(0), _kiukaasta(2), _kiukaasta(5), _penkilta(0), _penkilta(2), _penkilta(5)])
		else:
			get_tree().process_frame.connect(_seuraa_liiketta)
			await _pelaa()
			_liike_tulos()
	print("KG valmis, vikoja %d, kuvat %s" % [vikoja, out])
	get_tree().quit()


func _video() -> void:
	await _wait(1.5)
	await KiuasAuto.pelaa(g, func(nimi: String) -> void: await _wait(0.9 if nimi.begins_with("kadessa") else 0.25))
	await _video_loppu()


## Savusauna kuten pihalla: runko mokki.gd:stä, päivänvalo ovesta, ulkona nurmi.
func _sauna() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.6, 0.72, 0.82)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	env.environment.ambient_light_energy = 0.55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 150, 0)  # iltapäivän aurinko järven puolelta: ovesta sisään
	sun.shadow_enabled = true
	sun.light_energy = 1.2
	add_child(sun)
	B.mesh(self, B.boxm(Vector3(30, 0.1, 30)), Vector3(0, -0.35, 0), Color(0.36, 0.44, 0.26))
	isanta = Sauna.new()
	add_child(isanta)
	var m: Node3D = Mokki.new()
	m._build_savusauna()
	runko = m._sauna_body
	m.remove_child(runko)
	runko.position = Vector3.ZERO
	isanta.add_child(runko)
	kiuas = m._kiuas_runko
	kivet = m._kiuas_kivet
	m.free()
	isanta.kivet = kivet
	isanta.kiuas = Kiuas.tila_alku()
	isanta.hahmo = Looks.make(isanta, Mokki.SANTTU_LOOK)
	isanta.hahmo.position = Vector3(-0.8, 0.12, 2.0)
	isanta.kupla = Label3D.new()
	isanta.add_child(isanta.kupla)


## Kahden kiven väli oikeista verkoista (m): pienin etäisyys kiven a pisteistä kiven b pintaan ja päinvastoin (< 0 = sisäkkäin).
func _vali(a: Node3D, b: Node3D) -> float:
	var d := INF
	for pari: Array in [[a, b], [b, a]]:
		for p in _pisteet(pari[0]):
			d = minf(d, _pinnasta(pari[1], p))
	return d


## Kiukaan malli: kuvat kolmessa tilassa ja ladottujen kivien välit.
func _malli() -> void:
	var valo := Tyo.lyhty(kiuas, Vector3(-0.27, Kiuas.PENKKI_Y, -0.79))
	Tyo.paivanvalo(kiuas, Vector3(-1.75, 0.81, 0.9), Vector3(-2.42, 1.16, -0.8))
	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.near = 0.03
	add_child(cam)
	cam.current = true
	var kuvat := [["1pelaaja", Kiuas.pelista(Kiuas.SILMA), Vector3(-0.2, 0.6, 0.0)], ["2edesta", Vector3(-1.55, 0.7, 0.05), Vector3(0.0, 0.42, 0.0)],
		["3ylhaalta", Vector3(-0.3, 1.75, 0.0), Vector3(-0.05, 0.5, 0.0)], ["4ovelta", Vector3(-1.45, 1.45, 0.85), Vector3(-0.1, 0.5, -0.1)],
		["5lauteilta", Vector3(-1.0, 1.25, -0.95), Vector3(-0.15, 0.55, 0.0)], ["6eturivi", Vector3(-0.85, 0.95, 0.0), Vector3(-0.2, 0.62, 0.0)],
		["7suu", Vector3(-1.2, 0.3, 0.12), Vector3(0.0, 0.25, 0.0)]]
	for tila: Array in [["a_vanhat", Kiuas.tila_alku(), false], ["b_kesken", [1, Kiuas.TYHJA, 0, Kiuas.TYHJA, Kiuas.TYHJA, Kiuas.TYHJA], true],
			["c_uudet", Kiuas.tila_valmis(), false]]:
		Kiuas.kivet(kivet, tila[1], tila[2])
		await _frames(3)
		for v: Array in kuvat:
			cam.look_at_from_position(kiuas.to_global(v[1]), kiuas.to_global(v[2]))
			await _frames(2)
			await _snap("m_%s_%s" % [tila[0], v[0]])
	# Ladonta: rapautuneet kivet ja uudet kivet jokaisessa järjestyksessä. Kivet eivät saa mennä toistensa läpi eivätkä leijua.
	var jarjestykset: Array = [Kiuas.tila_alku()]
	for a: Array in [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]:
		for b: Array in [[3, 4, 5], [3, 5, 4], [4, 3, 5], [4, 5, 3], [5, 3, 4], [5, 4, 3]]:
			jarjestykset.append(a + b)
	var syvin := INF
	var irti := -INF
	var korkeudet := [0.0, 0.0, 0.0]
	for tila: Array in jarjestykset:
		for c in kivet.get_children():
			c.free()
		var ladotut := Kiuas.lado(kivet, tila)
		await _frames(1)
		for k in Kiuas.PAIKKOJA:
			var n: Node3D = ladotut[k][0]
			var ryhma := 0 if k < 3 else (1 if k < 5 else 2)
			korkeudet[ryhma] += n.position.y / (jarjestykset.size() * [3.0, 2.0, 1.0][ryhma])
			var lahin := INF
			for j: int in Kiuas.TUET[k]:
				lahin = minf(lahin, _vali(n, ladotut[j][0]))
			if k >= Kiuas.ISOT_PAIKAT:
				syvin = minf(syvin, lahin)
				irti = maxf(irti, lahin)
			for j in k:  # muut kuin tukikivet: ei saa osua
				if not (Kiuas.TUET[k] as Array).has(j):
					syvin = minf(syvin, _vali(n, ladotut[j][0]))
			# Isot kiskoilla: alin piste kiskon kohdalla on kiskon laessa.
			if k < Kiuas.ISOT_PAIKAT:
				var alin := INF
				for p in _pisteet(n):
					var q := kiuas.to_local(p)
					for kx: float in Kiuas.KISKOT_X:
						if absf(q.x - kx) <= Kiuas.KISKO / 2.0:
							alin = minf(alin, q.y)
				syvin = minf(syvin, alin - Kiuas.ARINA_Y)
				irti = maxf(irti, alin - Kiuas.ARINA_Y)
	_ok(syvin > -0.002, "ladotut kivet: syvin päällekkäisyys %.1f mm (%d järjestystä)" % [-syvin * 1000.0, jarjestykset.size()])
	_ok(irti < 0.004, "ladotut kivet: suurin rako tukikiveen tai kiskoon %.1f mm" % (irti * 1000.0))
	print("KG paikkojen korkeudet: isot %.3f, pienet %.3f, päällimmäinen %.3f (kiuas.gd PAIKAN_Y %s)" % (korkeudet + [Kiuas.PAIKAN_Y]))
	# Lauteen kivet: lankun pinnassa.
	Kiuas.kivet(kivet, Kiuas.tila_alku(), true)
	await _frames(2)
	for c in kivet.get_children():
		if c.get_meta("laji", "") == "hyva":
			var alin := INF
			for p in _pisteet(c):
				alin = minf(alin, kiuas.to_local(p).y)
			_ok(absf(alin - Kiuas.PENKKI_Y) < 0.001, "kivi lauteella: alin kohta %.3f (lauteen laki %.3f)" % [alin, Kiuas.PENKKI_Y])
	valo.queue_free()
	cam.queue_free()


## Peli kiukaan eteen kuten main.gd sen käynnistää: pelin kehys = kiukaan kehys käännettynä (katse kiukaan +X) pelaajan paikalla.
func _peli() -> void:
	g = KiuasGame.new()
	g.kota = isanta
	g.tila = isanta.kiuas
	g.transform = isanta.global_transform.affine_inverse() * kiuas.global_transform * Transform3D(Basis(Vector3.UP, PI / 2.0), Kiuas.PELAAJA)
	isanta.add_child(g)


## Käden asento pysäytettynä: kuva (jos kuva != ""), nivelrajat (NIVEL_LOKI=1), käden osuvuus haluttuun, käsi kiven pinnassa ja
## läpimenot.
func _tarkista(nimi: String, kivi: Node3D, kiinni: bool, kuva := "") -> void:
	g.set_process(false)
	if kuva != "":
		await _snap(kuva)
	_asento(nimi)
	var r := _arvio()
	var t_: Array = g._omat._tyokalut["_r"]
	var ranne: Vector3 = ((t_[1] as Transform3D) * (t_[0].kasi as Transform3D)).origin
	var olka: Vector3 = g._omat.hahmo.transform * (g._omat._olat["_r"] as Vector3)
	print("KG arvio %s: korj %d, %.0f mm, %.0f°" % ([nimi] + r), "  ulottuma %.2f, nojaus %s, katse (%.2f, %.2f), kumarrus %.2f" % [
		ranne.distance_to(olka) / g._omat._kasivarsi, (g._nojaus as Vector3).snapped(Vector3.ONE * 0.01), g._yaw, g._pitch, g.kumarrus()])
	_ok(int(r[0]) == 0 and float(r[1]) < 4.0 and float(r[2]) < 4.0, "asento %s: korjauksia %d, käsi %.0f mm ja %.0f° ohi" % ([nimi] + r))
	if kivi != null and is_instance_valid(kivi):
		_kasi_kivessa(nimi, kivi, kiinni)
	_lapimenot(nimi, kivi if kivi != null and is_instance_valid(kivi) else null)
	if kulmakuvat:
		await _kulmat(nimi.replace(" ", "_"), g._v.origin)
	g.set_process(true)


## Kuva pysäytetystä pelistä (vaihe ei etene kuvan aikana).
func _pkuva(nimi: String) -> void:
	if nimi == "":
		return
	g.set_process(false)
	await _snap(nimi)
	g.set_process(true)


func _kiukaasta(k: int) -> Dictionary:
	for kv: Dictionary in g.kivet_kiukaassa():
		if kv.paikka == k:
			return kv
	return {}


func _penkilta(u: int) -> Dictionary:
	for kv: Dictionary in g.kivet_penkilla():
		if kv.uusi == u:
			return kv
	return {}


## Rapautunut kivi paikasta k sankoon vaihe vaiheelta: kuvat (jos kuva != "") ja käden tarkistukset.
func _poista(k: int, kuva: String) -> void:
	var kv := _kiukaasta(k)
	var n: Node3D = g._kivet[kv.i].n
	await Auto.vaiheeseen(g, "vapaa")
	_katso(kv.p)
	await _frames(4)
	_ok(g._kohde == kv.i, "tähtäin valitsi paikan %d kiven" % k)
	if kuva != "":
		await _snap(kuva + "a_tahtain")
	g._action()
	await _vaihe("kurotus", 0.6)
	await _pkuva(kuva + "b_kurotus" if kuva != "" else "")
	await _vaihe("tartu", 0.95)
	await _tarkista("tartu paikka %d" % k, n, true, kuva + "c_tartu" if kuva != "" else "")
	await _vaihe("nosto", 0.9)
	await _tarkista("nosto paikka %d" % k, n, true, kuva + "d_nosto" if kuva != "" else "")
	await _vaihe("sankoon", 0.45)
	await _pkuva(kuva + "e_murenee" if kuva != "" else "")
	await _vaihe("sankoon", 0.97)
	await _tarkista("sangon yllä paikka %d" % k, n, true, kuva + "f_sangon_ylla" if kuva != "" else "")
	await _vaihe("pudotus", 0.45)
	await _pkuva(kuva + "g_pudotus" if kuva != "" else "")
	await Auto.vaiheeseen(g, "paluu")
	await _wait(0.2)
	await _pkuva(kuva + "h_sangossa" if kuva != "" else "")
	await Auto.vaiheeseen(g, "vapaa")
	_ok(int(g.tila[k]) == Kiuas.TYHJA, "paikka %d tyhjä" % k)


## Uusi kivi u lauteelta paikkaan k vaihe vaiheelta.
func _lado(u: int, k: int, kuva: String) -> void:
	var kv := _penkilta(u)
	var n: Node3D = g._kivet[kv.i].n
	await Auto.vaiheeseen(g, "vapaa")
	_katso(kv.p)
	await _frames(4)
	_ok(g._kohde == kv.i, "tähtäin valitsi lauteelta kiven %d" % u)
	if kuva != "":
		await _snap(kuva + "a_tahtain")
	g._action()
	await _vaihe("tartu", 0.95)
	await _tarkista("tartu lauteelta %d" % u, n, true, kuva + "b_tartu" if kuva != "" else "")
	await Auto.vaiheeseen(g, "kadessa")
	await _wait(0.5)
	await _tarkista("kädessä %d" % u, n, false, kuva + "c_kadessa" if kuva != "" else "")
	_katso(g.paikan_kohta(k))
	await _frames(4)
	_ok(g._paikka_kohde == k and g._haamu.visible, "tähtäin valitsi paikan %d (kohde %d)" % [k, g._paikka_kohde])
	if kuva != "":
		await _snap(kuva + "d_haamu")
	g._action()
	await _vaihe("paikalle", 0.6)
	await _pkuva(kuva + "e_paikalle" if kuva != "" else "")
	await _vaihe("paikalle", 0.97)
	await _tarkista("laskee paikkaan %d" % k, n, true, kuva + "f_laskee" if kuva != "" else "")
	await _vaihe("irrotus", 0.9)
	await _pkuva(kuva + "g_irti" if kuva != "" else "")
	await Auto.vaiheeseen(g, "vapaa")
	_ok(int(g.tila[k]) >= 0 and Kiuas.kiven_nro(g.tila[k]) == u, "kivi %d paikassa %d (tila %s)" % [u, k, g.tila])


## Koko vaihto: säännöt, vaiheet, kuvat ja käden tarkistukset joka tartunnassa ja laskussa.
func _pelaa() -> void:
	var valmis := [false]
	g.valmis.connect(func() -> void: valmis[0] = true)
	await _wait(0.6)
	await _snap("01_alku")
	_ok(g.kivet_kiukaassa().size() == 6 and g.kivet_penkilla().size() == 6, "alussa 6 kiveä kiukaassa ja 6 lauteella")
	_ok(not kivet.visible, "saunan omat kivet piilossa pelin ajan")
	var pienin := INF
	for kv: Dictionary in g.kivet_kiukaassa():
		pienin = minf(pienin, _px(g._kivet[kv.i].n))
	_ok(pienin >= 40.0, "pienin kiukaan kivi ruudulla %.0f px" % pienin)
	var sanko_px: Vector2 = g._cam.unproject_position(g._sanko.global_position + Vector3(0, Kivi.SANKO_H, 0))
	print("KG sangon suu ruudulla alussa %s" % sanko_px.round())
	# Säännöt: alimmaista ei saa ensin, eikä uutta kiveä ennen kuin vanhat on poistettu.
	var kv_: Dictionary = _kiukaasta(1)
	_katso(kv_.p)
	await _frames(4)
	g._action()
	await _frames(3)
	_ok(g.vaihe() == "vapaa" and int(g.tila[1]) == Kiuas.VANHA and g._sub.text != "", "alimmaista ei saa ensin ('%s')" % g._sub.text)
	await _snap("02_paalta_ensin")
	kv_ = _penkilta(0)
	_katso(kv_.p)
	await _frames(4)
	_ok(_px(g._kivet[kv_.i].n) >= 40.0, "lauteen kivi ruudulla %.0f px" % _px(g._kivet[kv_.i].n))
	await _snap("03_lauteen_kivet")
	g._action()
	await _frames(3)
	_ok(g.vaihe() == "vapaa" and g._sub.text != "", "uutta ei saa ennen kuin vanhat on poistettu ('%s')" % g._sub.text)
	# Rapautuneet pois päältä alkaen.
	await _poista(5, "04")
	_ok(g.pudonneita == 1 and g._sangossa.get_child_count() == 4, "murska sangossa: %d lohkoa" % g._sangossa.get_child_count())
	await _poista(3, "")
	await _poista(4, "")
	await _poista(0, "05")
	await _poista(1, "")
	await _poista(2, "")
	await _wait(0.4)
	_ok(Kiuas.vanhoja(g.tila) == 0 and g._sangossa.get_child_count() == 24, "kaikki rapautuneet sangossa (%d lohkoa)" % g._sangossa.get_child_count())
	var laki := 0.0
	for c in g._sangossa.get_children():
		laki = maxf(laki, (c as Node3D).position.y)
	_ok(laki < Kivi.SANKO_H, "murska mahtuu sankoon (ylin lohko %.0f mm pohjasta, reuna %.0f)" % [laki * 1000.0, Kivi.SANKO_H * 1000.0])
	_katso(g._sanko.position + Vector3(0, 0.2, 0))
	await _frames(4)
	await _snap("06_murska")
	# Uudet: pieni ei kelpaa ison paikalle eikä ilmaan; takaisin lauteelle.
	kv_ = _penkilta(3)
	_katso(kv_.p)
	await _frames(4)
	g._action()
	await Auto.vaiheeseen(g, "kadessa")
	await _wait(0.4)
	_katso(g.paikan_kohta(0))
	await _frames(4)
	await _snap("07_pieni_ison_paikalle")
	g._action()
	await _frames(3)
	_ok(g.vaihe() == "kadessa" and g._sub.text != "", "pieni ei mene ison paikalle ('%s')" % g._sub.text)
	_katso(g.paikan_kohta(3))
	await _frames(4)
	await _snap("08_ilmaan")
	g._action()
	await _frames(3)
	_ok(g.vaihe() == "kadessa" and int(g.tila[3]) == Kiuas.TYHJA, "pieni ei pysy ilmassa ('%s')" % g._sub.text)
	g._alt_action()
	await _vaihe("takaisin", 0.97)
	await _snap("09_takaisin")
	await _tarkista("takaisin lauteelle", g._kivet[kv_.i].n, true)
	await Auto.vaiheeseen(g, "vapaa")
	_ok(_penkilta(3).size() > 0, "pieni kivi takaisin lauteella")
	# Isot kiskoille, pienet päälle.
	await _lado(1, 0, "10")
	kv_ = _penkilta(0)
	_katso(kv_.p)
	await _frames(4)
	g._action()
	await Auto.vaiheeseen(g, "kadessa")
	_katso(g.paikan_kohta(3))
	await _frames(4)
	g._action()
	await _frames(3)
	_ok(g.vaihe() == "kadessa", "iso ei mene pienen paikalle")
	g._alt_action()
	await Auto.vaiheeseen(g, "vapaa")
	await _lado(0, 1, "")
	await _lado(2, 2, "")
	await _lado(4, 3, "11")
	await _lado(3, 4, "")
	await _lado(5, 5, "12")
	await _wait(0.8)
	await _snap("13_valmis")
	_ok(Kiuas.valmis(g.tila), "kiuas valmis (tila %s)" % [g.tila])
	# Ladotut kivet eivät mene toistensa läpi (pelin omat asennot).
	var syvin := INF
	for a: Dictionary in g.kivet_kiukaassa():
		for j: int in Kiuas.TUET[a.paikka]:
			syvin = minf(syvin, _vali(g._kivet[a.i].n, g._kivet[_kiukaasta(j).i].n))
	_ok(syvin > -0.002 and syvin < 0.004, "ladotut kivet pelissä: väli tukikiviin %.1f mm" % (syvin * 1000.0))
	while is_instance_valid(g) and not valmis[0]:
		await get_tree().process_frame
	_ok(valmis[0], "peli ilmoitti valmistuneensa")
	await _frames(5)
	_ok(kivet.visible and kivet.get_child_count() == 6, "saunan kivet näkyvissä pelin jälkeen (%d)" % kivet.get_child_count())
