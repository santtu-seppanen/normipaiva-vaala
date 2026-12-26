extends Node
## Karttojen kehyksen siirto (mopo_trip.gd KEHYS, #432): kun kartta vaihtuu Neittävältä Vaalaan ja takaisin, kaiken kartalla olevan pitää
## siirtyä mukana. Testi kirjaa jokaisen pelin 3D-solmun paikan kartan kehyksessä ennen vaihtoa ja sen jälkeen: ero = solmu jäi vanhaan
## paikkaan (uusi top_level-solmu tai pääsolmun lapsi). Huoneet ja lavasteet (y alle KARTTA_ALIN_Y) eivät saa liikkua. Lisäksi muistetut
## maailman paikat (main.gd _on_kehys_siirtyi), tallennuksen paikan muunnos, vaihdon kesto ja kävelijän seisominen maassa vaihdon jälkeen.
## Ajo: tools/testit/aja.sh --headless tscn tools/testit/kehys_siirto.tscn

const SIETO := 0.02  # m: vanhan paikan pyöristys 8–16 km:n päässä on 1 mm, kierretyissä solmuissa enemmän
## Vili (vili.gd) ja mökin nurmikko (lawn.gd) ovat maailman koordinaateissa mutta piilossa Vaalassa: kehys palaa Neittävällä samaan paikkaan.
const EI := ["Vili"]

const Roivainen := preload("res://scripts/roivainen_metsassa.gd")

var _vikoja := 0
var _roiva: Node3D


func _ready() -> void:
	_aja.call_deferred()


func _vika(t: String) -> void:
	_vikoja += 1
	print("TESTI VIKA " + t)


func _aja() -> void:
	var main_gd: GDScript = load("res://scripts/main.gd")
	main_gd.skip_menu = true
	var m: Node3D = load("res://main.tscn").instantiate()
	add_child(m)
	while m.get("mokki") == null or not m.ladattu:
		await get_tree().process_frame
	for i in 30:
		await get_tree().process_frame
	m.clock_min = 12 * 60
	m._start_mopo(false)
	var mt: Node3D = m.mopo_trip
	await mt.vaala_rakenna(func(_t: String, _o: float) -> void: pass)
	m._ensure_mokki_lawn()
	m._ensure_kajaani()
	mt.set_world("neittava")
	_roiva = Roivainen.new()  # muistaa pannun maailman paikan: kehys_siirto
	_roiva.process_mode = Node.PROCESS_MODE_DISABLED
	m.add_child(_roiva)
	_roiva.global_position = m.mokki.global_position + Vector3(20, 0, 20)
	_roiva.pannu = _roiva.global_position + Vector3(5, 0, 0)
	m._mopo_dismount()
	for i in 20:
		await get_tree().physics_frame
	# Pelaaja jalan mökin pihalla, sitten hyppy Vaalaan (kuten juna tai kyyti) ja takaisin.
	await _vaihto(m, "vaala")
	await _hyppy(m, "vaala", mt.vaala.station_board)
	await _hyppy(m, "neittava", mt.neittava.mokki_mopo + Vector3(3, 0, 3))
	await _vaihto(m, "vaala")
	await _vaihto(m, "neittava")
	_tallennus(m)
	await _herays(m)
	print("KEHYS valmis, vikoja %d" % _vikoja)
	get_tree().quit()


## Suora vaihto: jokaisen kartalla olevan solmun paikka kehyksessä ennallaan, muiden paikka maailmassa ennallaan.
func _vaihto(m: Node3D, alue: String) -> void:
	var mt: Node3D = m.mopo_trip
	if mt.alue == alue:
		return
	m.set_process(false)  # sync_world ei saa vaihtaa karttaa takaisin kesken vertailun
	var vanha: Vector3 = mt.position
	var ennen := {}
	_kirjaa(m, ennen)
	m._mopo_dry = mt.to_global(Vector3(10, 130, 20))
	m._retki_from = Vector3(2000, 1.0, 2000)
	var t0 := Time.get_ticks_usec()
	mt.set_world(alue)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	var siirto: Vector3 = mt.position - vanha
	if siirto.length() < 1000.0:
		_vika("%s: kehys ei siirtynyt (%s)" % [alue, siirto])
	var jai := {}
	var ohi := {}
	if mt.active:
		for c: Node3D in mt._cars:
			ohi[c] = true  # liikenneautot sijoitetaan uuden kartan tielle (_spawn_cars)
	var kartalla := 0
	for n: Node3D in ennen:
		if not is_instance_valid(n) or ohi.has(n) or ohi.has(n.get_parent()) or n.name in EI:
			if is_instance_valid(n):
				ohi[n] = true  # myös lapset (_kirjaa: vanhempi ennen lapsia)
			continue
		var oli: Vector3 = ennen[n]
		var pitaa := siirto if mt.kartalla(oli, vanha) else Vector3.ZERO
		if n == m.kajaani or m.kajaani.is_ancestor_of(n) or m.mokki_lawn.is_ancestor_of(n):
			pitaa = Vector3.ZERO
		elif pitaa != Vector3.ZERO:
			kartalla += 1
		elif mt.is_ancestor_of(n) or m.mokki.is_ancestor_of(n) or n == mt or n == m.mokki:
			continue  # kartan lapsi muulla korkeudella (kartan juuri, vielä sijoittamaton hahmo): siirtyy vanhempansa mukana
		if (n.global_position - oli - pitaa).length() > SIETO:
			ohi[n] = true  # vain ylin jäänyt solmu
			var sk: Variant = n.get_script()
			var p := "%s (%s %s)" % [str(m.get_path_to(n)).right(90), n.get_class(), (sk as Script).resource_path.get_file() if sk != null else ""]
			jai[p] = "%s, paikka kartalla %s" % [(n.global_position - oli - pitaa).round(), (oli - vanha).round()]
	if m.mokki_lawn.visible != (alue == "neittava"):
		_vika("%s: mökin nurmikko näkyy väärällä kartalla" % alue)
	for p: String in jai:
		if jai.size() <= 25:
			_vika("%s: %s väärässä paikassa, ero %s" % [alue, p, jai[p]])
	if jai.size() > 25:
		_vika("%s: %d solmua väärässä paikassa, esim. %s" % [alue, jai.size(), jai.keys().slice(0, 12)])
	if (m._mopo_dry - mt.to_global(Vector3(10, 130, 20))).length() > SIETO or m._retki_from != Vector3(2000, 1.0, 2000):
		_vika("%s: muistettu paikka väärin: %s, %s" % [alue, m._mopo_dry, m._retki_from])
	if (_roiva.pannu - _roiva.global_position - Vector3(5, 0, 0)).length() > SIETO:
		_vika("%s: Roivaisen muistama pannun paikka jäi jälkeen" % alue)
	for f: Dictionary in m.mokki_forage:
		if (f.pos - (f.node as Node3D).global_position).length() > 0.05:
			_vika("%s: marjapaikka %s jäi jälkeen" % [alue, f.kind])
			break
	print("KEHYS %s: %d solmua kartalla siirtyi, vaihto %.0f ms, kehys %s" % [alue, kartalla, ms, mt.position])
	m.set_process(true)


## Pelin oma reitti: kävelijä siirretään toisen kartan pisteeseen, ja main.gd _process vaihtaa kartan (sync_world).
func _hyppy(m: Node3D, alue: String, l: Vector3) -> void:
	var mt: Node3D = m.mopo_trip
	var w: CharacterBody3D = m.walker_out
	var p := Vector3(l.x, mt.world_node(alue).h(l.x, l.z) + 0.4, l.z)
	if alue == "vaala" and not m._in_vaala:  # Paapelin pihassa matka päättyi: ilman uutta matkaa kävelijä palautetaan pihaan (_mokki_zone_clamp)
		m._start_mopo(false)
		m._mopo_dismount()
	m._place_on_foot(mt.to_global(p))  # kartta vaihtuu itse (sync_world), kuten junalla ja kyydillä
	for i in 60:
		await get_tree().physics_frame
	var q: Vector3 = mt.to_local(w.global_position)
	var maa: float = q.y - mt.world.h(q.x, q.z)
	var cam := get_viewport().get_camera_3d()
	var kd: float = cam.global_position.distance_to(w.global_position) if cam != null else INF
	print("KEHYS hyppy %s: kartta %s, kävelijä %.2f m kohteesta ja %.2f m maasta, kamera %.1f m" % [alue, mt.alue, Vector2(q.x - p.x, q.z - p.z).length(), maa, kd])
	if mt.alue != alue or Vector2(q.x - p.x, q.z - p.z).length() > 1.5 or absf(maa) > 1.5 or kd > 15.0:
		_vika("hyppy %s: kävelijä tai kamera väärässä paikassa" % alue)
	if (mt.position - mt.KEHYS[alue]).length() > 0.01:
		_vika("hyppy %s: kehys %s" % [alue, mt.position])


## Häviö Vaalassa, herätys Paapelin kuistilla: kartta vaihtuu kesken välianimaation (cutscene.gd wasted_phone, herays_kartta), joten
## heräävän hahmon ja uuden päivän paikka pitää laskea siirtyneessä kehyksessä.
func _herays(m: Node3D) -> void:
	var mt: Node3D = m.mopo_trip
	await _hyppy(m, "vaala", mt.vaala.station_board)
	if mt.alue != "vaala":
		_vika("herätys: häviö ei tapahdu Vaalassa")
	var oikea := Vector3.INF  # herätyspaikka, kun kartta on vaihtunut
	m._lose("Testi", "yliannos")
	if m.state != "cutscene":
		_vika("herätys: häviö ei alkanut (tila %s)" % m.state)
		return
	var hahmo := false
	var t0 := Time.get_ticks_msec()
	while m.cutscene.busy or m.state == "cutscene":
		if mt.alue == "neittava" and not hahmo:
			oikea = m.mokki.porch_pos(0.9)
			for n: Node in m.cutscene._props.get_children():
				if n is Node3D and (n as Node3D).global_position.distance_to(oikea) < 1.0:
					hahmo = true
		if Time.get_ticks_msec() - t0 > 90000:
			_vika("herätys: välianimaatio ei päättynyt")
			return
		await get_tree().process_frame
	for i in 30:
		await get_tree().physics_frame
	var d: float = m.player.global_position.distance_to(m.mokki.porch_pos(0.9))
	print("KEHYS herätys: kartta %s, pelaaja %.2f m kuistin paikasta, herääjä kuistilla %s, päivä %d" % [mt.alue, d, hahmo, m.day])
	if mt.alue != "neittava" or d > 2.0 or not hahmo:
		_vika("herätys: väärä paikka")


## Tallennettu paikka toisessa kehyksessä palautuu samaan kartan kohtaan.
func _tallennus(m: Node3D) -> void:
	var mt: Node3D = m.mopo_trip
	var l := Vector3(7850, 125, -5600)
	for kehys: Vector3 in [mt.KEHYS.vaala, mt.KEHYS.neittava, m.VAALA_POS_VANHA]:
		var p := {"pos": l + kehys, "kartta_pos": kehys}
		if kehys == m.VAALA_POS_VANHA:
			p.erase("kartta_pos")
		if (mt.to_local(m._jatko_piste(p)) - l).length() > SIETO:
			_vika("tallennettu paikka kehyksestä %s: %s" % [kehys, mt.to_local(m._jatko_piste(p))])


func _kirjaa(n: Node, ulos: Dictionary) -> void:
	if n is SubViewport:
		return  # minipelin oma maailma
	if n is Node3D:
		ulos[n] = (n as Node3D).global_position
	for c in n.get_children():
		_kirjaa(c, ulos)
