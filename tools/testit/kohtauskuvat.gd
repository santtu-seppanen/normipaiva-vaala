extends Node
## Välianimaatioiden kuvasarjat: kohtaus alusta loppuun, kuva KUVAVALI sekunnin välein kohtauksen omasta kellosta
## (cutscene.gd _now_ms etenee ruuduittain, joten hidas piirto ei harvenna kuvia). Kuvat shot_dir-kansioon
## <kohtaus>_<sekunnit×10>.png, rivit KOHTAUS. Ajo:
##   KOHTAUS=savusauna,pentti_ride tools/testit/aja.sh scene kohtauskuvat
## Kohtaukset (oletus kaikki): savusauna, sisasauna, ensiloylyt, paapeli_helena, kuljetus, uitto, uitto_helena,
## pentti_ride, pentti_tour. KUVAVALI=<s> (oletus 1,0). Aja --kiintea (ajastimet, tweenit ja kello samassa tahdissa; ilman
## sitä kuvat hyppivät ajassa) ja AJO_KIINTEA_FPS=4..8 (harvempi tahti, nopeampi ajo) sekä AJO_RESOLUUTIO=960x540.
## KELAUS=<k> (cutscene.pikakelaus) nopeuttaa kohtausta, mutta animaatiot jäävät jälkeen. Kuvaus: docs/kehitys.md.

const Ruutu := preload("res://tools/testit/ruutu.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Cutscene := preload("res://scripts/cutscene.gd")
const TynnyriSauna := preload("res://scripts/tynnyrisauna.gd")
const Korpikeittaja := preload("res://scripts/korpikeittaja.gd")

const KAIKKI := ["savusauna", "sisasauna", "ensiloylyt", "paapeli_helena", "kuljetus", "uitto", "uitto_helena",
	"pentti_ride", "pentti_tour"]

var main
var shot_dir := ""
var vali := 1.0
var _mopolla := false


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	main.mokki.ensure_built()
	main.tilat.values["humala"] = 0.0  # tallennuksen humala näkyisi kaksoiskuvana
	if OS.has_environment("KUVAVALI"):
		vali = maxf(float(OS.get_environment("KUVAVALI")), 0.1)
	var lista: Array = KAIKKI
	if OS.get_environment("KOHTAUS") != "":
		lista = Array(OS.get_environment("KOHTAUS").split(","))
	# Vaalan kohtaukset viimeiseksi: mopomatka vie pelaajan Vaalaan.
	var vaala := lista.filter(func(k: String) -> bool: return k.begins_with("uitto") or k == "pentti_ride")
	var muut := lista.filter(func(k: String) -> bool: return not (k.begins_with("uitto") or k == "pentti_ride"))
	for k: String in muut + vaala:
		print("KOHTAUS %s alkaa" % k)
		var ok := false
		if has_method("_k_" + k):
			ok = await Callable(self, "_k_" + k).call()
		if not ok:
			print("KOHTAUS %s: ei käynnistynyt" % k)
			continue
		await _seuraa(k)
	print("KOHTAUS valmis")


## Kuvat kohtauksen alusta loppuun (busy). Ensimmäinen kuva, kun häivytys on auennut.
func _seuraa(tag: String, enint := 120.0) -> void:
	var cs = main.cutscene
	var n := 0
	while not cs.busy and n < 300:
		await get_tree().process_frame
		n += 1
	cs.pikakelaus = maxf(float(OS.get_environment("KELAUS")), 1.0) if OS.has_environment("KELAUS") else 1.0
	var t0: float = cs._now_ms()
	var r0 := Engine.get_frames_drawn()  # videon rajaus (aja.sh --video): ruudut alusta loppuun
	var seur := 0.0
	var kuvia := 0
	while cs.busy and (cs._now_ms() - t0) / 1000.0 < enint:
		var t: float = (cs._now_ms() - t0) / 1000.0
		if t >= seur:
			await Ruutu.kuva(self, shot_dir.path_join("%s_%04d.png" % [tag, int(round(seur * 10.0))]))
			kuvia += 1
			seur += vali
			continue
		await get_tree().process_frame
	print("KOHTAUS %s: %d kuvaa, %.1f s, ruudut %d-%d" % [tag, kuvia, (cs._now_ms() - t0) / 1000.0, r0, Engine.get_frames_drawn()])
	cs.pikakelaus = 1.0
	n = 0
	while cs.busy and n < 600:
		await get_tree().process_frame
		n += 1
	await _frames(10)


func _hide(nodes: Array) -> void:
	for nd in nodes:
		if nd != null and not nd in main.cutscene.hide_nodes:
			main.cutscene.hide_nodes.append(nd)


func _unhide(nodes: Array) -> void:
	for nd in nodes:
		main.cutscene.hide_nodes.erase(nd)


func _k_savusauna() -> bool:
	main.mokki.sauna_fixed = true
	main._sauna_cutscene(false)
	return true


func _k_sisasauna() -> bool:
	var cs = main.cutscene
	var mi = main.mokki_int
	if mi == null:
		return false
	cs.sauna_relax(mi.global_transform, false, func() -> void: pass, mi.sauna_layout(), true, mi.cutscene_nodes(), [])
	return true


func _laavu() -> Node3D:
	main._ensure_mopo_trip()
	var vl: Node3D = main.mopo_trip.neittava if main.mopo_trip != null else null
	if vl == null or not vl.has_method("barrel_frame"):
		return null
	return vl


func _ground(vl: Node3D) -> Callable:
	return func(p: Vector3) -> Vector3:
		var l: Vector3 = vl.to_local(p)
		return vl.to_global(Vector3(l.x, vl.h(l.x, l.z), l.z))


## Tynnyrisaunan ensilöylyt (main.gd _tynnyri_loylyt): saapuminen ja löylyt Santun suoran puheen kanssa, ilman Kallen
## kysymystä lopussa.
func _k_ensiloylyt() -> bool:
	var vl := _laavu()
	if vl == null:
		return false
	var cs = main.cutscene
	var hide: Array = [main.walker_out, main.mokki.santtu]
	_hide(hide)
	var frame: Transform3D = vl.barrel_frame()
	var cast := {"santtu_look": Mokki.SANTTU_LOOK, "kalle_look": Korpikeittaja.KALLE, "puut": main._laavun_puut, "otsikko": "ENSILÖYLYT",
		"ala": "Korjattu tynnyrisauna lämpiää laavulla."}  # kuten main.gd _tynnyri_loylyt
	cs.tynnyri_saapuminen(frame, _ground(vl), cast, TynnyriSauna.SAAPUU_REPLIIKIT, func() -> void:
		cs.sauna_relax(frame, false, func() -> void: _unhide(hide), Cutscene.SAUNA_TYNNYRI, true, [], TynnyriSauna.LOYLY_JUTTU))
	await _seuraa("ensiloylyt_saapuminen")
	return true


## Helena Paapelissa (main.gd, Helenan vierailu): saapuminen ja tynnyrisaunan löylyt Helenan kanssa.
func _k_paapeli_helena() -> bool:
	var vl := _laavu()
	if vl == null:
		return false
	var cs = main.cutscene
	var h = main.rikos_osa("helena")
	var hide: Array = [main.walker_out, main.mokki.santtu]
	_hide(hide)
	var frame: Transform3D = vl.barrel_frame()
	var cast := {"santtu_look": Mokki.SANTTU_LOOK, "kalle_look": Cutscene.HELENA, "toinen": "Helena", "otsikko": "PAAPELI",
		"ala": "Helena tapaa Santun.", "puut": main._laavun_puut}
	cs.sauna_guest = "helena"
	cs.tynnyri_saapuminen(frame, _ground(vl), cast, h.PAAPELI_SAAPUU, func() -> void:
		cs.sauna_relax(frame, false, func() -> void:
			_unhide(hide)
			cs.sauna_guest = "", Cutscene.SAUNA_TYNNYRI, true))
	await _seuraa("paapeli_helena_saapuminen")
	return true


func _k_kuljetus() -> bool:
	if main.mokki.kaisua == null:
		return false
	var tw := 0
	while not main.mokki.kaisua.built and tw < 3000:
		await get_tree().process_frame
		tw += 1
	main._tynnyri_kuljetus()
	return true


func _vaalaan() -> Node3D:
	if not _mopolla:
		_mopolla = true
		main._start_mopo()
		await _frames(30)
	var vl: Node3D = main.mopo_trip.vaala if main.mopo_trip != null else null
	return vl


## Mopo Uiton saunan ovelle, kuten pelaaja tulee (ovi "uittosauna"): Vaalan keskustasta saunaa ja sen sisätilaa ei
## piirretty (ensimmäisessä ajossa hahmot istuivat taivaalla).
func _uitolle(vl: Node3D) -> void:
	var mp: CharacterBody3D = main.mopo_trip.mopo
	var ulos := Vector3(-vl.uitto_dir.x, 0, -vl.uitto_dir.y)
	mp.position = vl.uitto_door + ulos * 3.0 + Vector3(0, 0.6, 0)
	mp.velocity = Vector3.ZERO
	await _frames(30)
	print("KOHTAUS uitto: mopo %s, sauna näkyy=%s" % [mp.global_position, vl._uitto_body.is_visible_in_tree()])


func _k_uitto() -> bool:
	var vl: Node3D = await _vaalaan()
	if vl == null or not vl.has_method("uitto_sauna_frame"):
		return false
	main.helena_vaalassa = false
	await _uitolle(vl)
	main._uitto_sauna()
	return true


func _k_uitto_helena() -> bool:
	var vl: Node3D = await _vaalaan()
	if vl == null or not vl.has_method("uitto_sauna_frame"):
		return false
	main.helena_vaalassa = true
	await _uitolle(vl)
	main._uitto_sauna()
	return true


## Pentin kyyti pelimaailmassa (rikos/pentti.gd _kyyti): mopo Pentin auton viereen Zabukin parkkiin, auto rakennetaan ja
## kohtaus kuvataan siitä. Ilman Vaalaa oma lavaste.
func _k_pentti_ride() -> bool:
	var stats := "Kyyti nro 1  ·  Kukaan ei nähnyt. Toivottavasti."
	var vl: Node3D = await _vaalaan()
	var p = main.rikos_osa("pentti")
	if vl == null or p == null or vl.pentti_spot == Vector3.INF:
		main.cutscene.pentti_ride(stats, func() -> void: pass)
		return true
	main.clock_min = 20.5 * 60.0
	for i in 7:  # Pentti on paikalla vain perjantaisin ja lauantaisin (pentti.gd PAIVAT)
		if p.paikalla():
			break
		main.day += 1
	var mt: Node = main.mopo_trip
	var fwd := Vector3(-sin(vl.pentti_yaw), 0, -cos(vl.pentti_yaw))
	var mp: CharacterBody3D = mt.mopo
	mp.position = vl.pentti_spot + fwd * 5.0 + fwd.cross(Vector3.UP) * -1.0 + Vector3(0, 0.6, 0)
	mp.velocity = Vector3.ZERO
	await _frames(5)
	p._tick_vaala(true)
	await _frames(5)
	var d: Dictionary = p._v
	if d.is_empty():
		print("KOHTAUS pentti_ride: autoa ei rakennettu, oma lavaste")
		main.cutscene.pentti_ride(stats, func() -> void: pass)
		return true
	var r: Node3D = d.root
	print("KOHTAUS pentti_ride: auto %s näkyy=%s mopo %s" % [r.global_position, r.is_visible_in_tree(), mp.global_position])
	main.cutscene.pentti_ride(stats, func() -> void: pass, {"root": d.root, "huuru": d.huuru, "piilota": [d.pentti, mt.on_foot, mp]})
	return true


func _k_pentti_tour() -> bool:
	main.cutscene.pentti_tour("Kajaani · Kuhmo · Suomussalmi\nOnnellinen loppu: Pentin kiertue", func() -> void: pass)
	return true
