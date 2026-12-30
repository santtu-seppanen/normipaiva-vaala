extends Node
## Santun puuhat oikeilla paikoillaan mökin pihalla (santtu_puuhat.gd, santtu_tyo.gd, V-929): työkalu osuu kohteeseen (pölkky, tukki, komposti,
## naula, mutteri, vesi), kädet pysyvät varressa, vartalo ei mene esineiden läpi ja työkalut palaavat paikoilleen. Kuva jokaisesta vaiheesta.
## Ajo: aja.sh scene santtu_pihalla_kuvat [-- --vain=halko,saha,polkyt,pelit]

const Asento := preload("res://tools/testit/asento.gd")

## puuha -> kuvattavat vaiheet (tyhjä = ei työliikettä, yksi kuva)
const PUUHAT := {"halko": [0.0, 0.05, 0.40, 0.92], "saha": [0.0, 0.5], "komposti": [0.0, 0.36, 0.56], "naputus": [0.0, 0.7], "mopo": [0.0, 0.5], "pumppu": [0.0, 0.5],
	"onki": [0.06, 0.5], "tikka": [0.0, 0.7], "pingis": [0.5], "lava": [0.0], "sauna": [], "syli": [], "nurmi": [0.0], "kahvi": []}

var main
var shot_dir := ""
var vikoja := 0
var _cam: Camera3D


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	var vain: PackedStringArray = []
	for a in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.trim_prefix("--vain=").split(",")
	var m: Node3D = main.mokki
	m.ensure_built()
	main.clock_min = 13.0 * 60.0
	main.walker_out.controls_enabled = false
	main.walker_out.global_position = m.gpos(Vector3(-2.0, 0.4, -14.0))
	for i in 10:
		await get_tree().process_frame
	main.set_process(false)
	var pu: Node = m.puuhat
	pu.enabled = true
	_cam = Camera3D.new()
	_cam.fov = 40.0
	main.add_child(_cam)
	_cam.current = true
	for id: String in PUUHAT:
		if vain.is_empty() or id in vain:
			await _puuha(m, pu, id)
	if vain.is_empty() or "nurmi" in vain:  # kitkentäpaikka arvotaan rinteeseen: kahdeksan arvontaa, jalat maan pinnalla jokaisessa
		await _kitkupaikat(m, pu)
	if vain.is_empty() or "polkyt" in vain:  # istuinpölkyt, pingispölkky ja saunan jakkara tyhjinä läheltä
		pu._abort()
		pu.set_process(false)
		m.santtu.position = Vector3(-30, 0, -30)
		for q: Array in [["santtu", m.SANTTU_LOCAL], ["vieras", m.GUEST_LOCAL], ["pingis", m.PINGIS_LOCAL], ["hakkuu", m.PUU_CHOP_LOCAL], ["jakkara", m.SAUNA_C + Vector3(-1.1, 0, 3.35)]]:
			var at: Vector3 = m.to_global(Vector3(q[1].x, m.walk_y(q[1].x, q[1].z) + 0.3, q[1].z))
			_cam.look_at_from_position(at + Vector3(0.9, 0.75, 1.0), at)
			await load("res://tools/testit/ruutu.gd").kuva(self, shot_dir.path_join("polkky_%s.png" % q[0]) if shot_dir != "" else "user://polkky_%s.png" % q[0])
	if vain.is_empty() or "keittaja" in vain:  # korpikeittäjän istumapölkky metsässä
		var k: Node3D = main.kalle
		if k.has_method("ensure_built"):
			k.ensure_built()
		var at: Vector3 = k.to_global(Vector3(-0.9, 0.25, -0.4))
		main.walker_out.global_position = at + Vector3(3.0, 1.0, 3.0)
		_cam.look_at_from_position(k.to_global(Vector3(-2.3, 1.3, 1.2)), at)
		for i in 30:
			await get_tree().process_frame
		await load("res://tools/testit/ruutu.gd").kuva(self, shot_dir.path_join("polkky_keittaja.png") if shot_dir != "" else "user://polkky_keittaja.png")
	if vain.is_empty() or "pelit" in vain:
		pu._abort()
		pu.set_process(false)
		main._mokki_polkyt = 2
		await _peli(m, "saha", main._start_mokki_saw)
		await _peli(m, "halko", main._start_mokki_chop)
	print("TESTI %s santtu_pihalla: vikoja %d" % ["OK" if vikoja == 0 else "VIKA", vikoja])


## Pelaajan sahaus ja halkominen samoilla paikoilla: pihan omat työkalut piilossa pelin ajan, kottikärryt eivät ole tiellä.
func _peli(m: Node3D, nimi: String, alku: Callable) -> void:
	alku.call()
	for i in 45:
		await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").kuva(self, shot_dir.path_join("peli_%s.png" % nimi) if shot_dir != "" else "user://peli_%s.png" % nimi)
	var g: Node = null
	for c in m.get_children():
		if c.has_method("_quit"):
			g = c
	var n := "Saw" if nimi == "saha" else "Axe"
	var piilossa: bool = not (m.find_child(n, true, false) as Node3D).visible
	var alkoi := g != null  # lopetettu peli vapautuu
	if alkoi:
		g._quit()
	for i in 10:
		await get_tree().process_frame
	var esilla: bool = (m.find_child(n, true, false) as Node3D).visible
	print("PIHALLA peli %s: käynnistyi %s, %s piilossa pelissä %s ja takaisin %s%s" % [nimi, alkoi, n, piilossa, esilla,
		"" if alkoi and piilossa and esilla else " TESTI VIKA"])
	if not alkoi or not piilossa or not esilla:
		vikoja += 1
	_cam.current = true


func _kitkupaikat(m: Node3D, pu: Node) -> void:
	var s: Node3D = m.santtu
	for i in 8:
		pu._abort()
		pu._spots.clear()
		pu.set_process(true)
		pu.debug_start("nurmi")
		_cam.global_position = s.global_position + Vector3(0, 2.0, 2.0)
		var t := 0.0
		while t < 1.8 or (m.tyo != null and m.tyo._polvi < 1.0 and t < 6.0):
			await get_tree().process_frame
			t += get_process_delta_time()
		pu.set_process(false)
		var lapi: int = Asento.solids(s, m)
		if lapi > 0:
			vikoja += 1
		print("PIHALLA kitkentäpaikka %d (%.1f, %.1f): läpimenoja %d%s" % [i, s.position.x, s.position.z, lapi, "" if lapi == 0 else " TESTI VIKA"])
	pu._abort()


func _puuha(m: Node3D, pu: Node, id: String) -> void:
	var s: Node3D = m.santtu
	pu.set_process(true)
	if id == "kahvi":
		pu._abort()
		m.santtu.position = m.santtu_seat()
		s.play("Sitting_Idle", 0.0)
	else:
		pu.debug_start(id)
	# Kamera lähelle heti: kaukana hahmon luut päivittyvät harvemmin, ja mittaus lukisi vanhan asennon.
	_cam.global_position = s.global_position + Vector3(0, 2.0, 2.0)
	# Asento valmiiksi: polvistuminen ja jalkojen lukitus vievät noin 1,5 s pelin aikaa.
	var t := 0.0
	while t < 1.8 or (s.current() == "Fixing_Kneeling" and m.tyo != null and m.tyo._polvi < 1.0 and t < 6.0):
		await get_tree().process_frame
		t += get_process_delta_time()
	pu.set_process(false)
	var tyo: RefCounted = m.tyo
	var vaiheet: Array = PUUHAT[id] if tyo != null and not PUUHAT[id].is_empty() else [-1.0]
	for u: float in vaiheet:
		if u >= 0.0:
			for i in 6:
				t += 0.05
				tyo.paivita(u, t)
				await get_tree().process_frame
			if id == "onki" and u > 0.0 and u < 0.1:
				tyo.saalis(preload("res://scripts/ruoka_mallit.gd").savukala())
			if u == 0.0 and pu._spot.get("steps", [{}])[0].has("fx") and id != "syli":
				pu._effect(pu._spot.steps[0].fx, pu._spot.steps[0])
			if id == "halko" and u == 0.4:  # puolikkaat maassa: lähikuva
				var n: Node3D = pu._fx[0][0]
				_cam.look_at_from_position(n.global_position + Vector3(0.5, 0.45, 0.7), n.global_position)
				await load("res://tools/testit/ruutu.gd").kuva(self, shot_dir.path_join("halko_puolikas.png") if shot_dir != "" else "user://p.png")
				var ali: float = (m.to_local(n.global_position) as Vector3).y - 0.078 - m.pinta_h(m.to_local(n.global_position).x, m.to_local(n.global_position).z)
				print("PIHALLA puolikas maassa: pohja %.3f m pinnasta" % ali)
		if u >= 0.0:
			var d := maxf(tyo.irti("_l"), tyo.irti("_r"))
			var lapi: int = Asento.solids(s, m)
			var ok := d < 0.03 and lapi == 0
			if not ok:
				vikoja += 1
			print("PIHALLA %s vaihe %.2f: käsi enintään %.3f m varresta, läpimenoja %d%s" % [id, u, d, lapi, "" if ok else " TESTI VIKA"])
		for q: Array in [["a", Vector3(-0.80, 0.30, -0.62)], ["b", Vector3(0.88, 0.22, -0.50)]]:
			var keski := Vector3(0, 0.85, -0.35)
			var d := 3.4
			if s.current() == "Fixing_Kneeling":
				keski = Vector3(0, 0.45, -0.3)
				d = 2.6
			elif id == "onki":
				keski = Vector3(0, 0.3, -1.3)
				d = 6.0
			elif id == "kahvi":
				d = 1.6
			elif id == "mopo":  # Santun puolelta, ei mopon takaa
				q = [q[0], Vector3(-0.9 if q[0] == "a" else 0.6, 0.45, 0.35 if q[0] == "a" else 0.8)]
			if id == "sauna":  # seinän vieressä: kuvat takaa
				q = [q[0], Vector3(-0.7 if q[0] == "a" else 0.7, 0.25, 0.7)]
			var gt: Transform3D = s.global_transform.orthonormalized()
			_cam.look_at_from_position(gt * (keski + (q[1] as Vector3).normalized() * d), gt * keski)
			var nimi := "%s_%02d_%s.png" % [id, roundi(maxf(u, 0.0) * 100), q[0]]
			await load("res://tools/testit/ruutu.gd").kuva(self, shot_dir.path_join(nimi) if shot_dir != "" else "user://" + nimi)
	if id == "syli":  # syli täynnä halkoja matkalla saunalle
		m.santtu_prop("halot")
		s.play("Walk", 0.0)
		for i in 6:
			await get_tree().process_frame
		var gs: Transform3D = s.global_transform.orthonormalized()
		_cam.look_at_from_position(gs * Vector3(2.0, 1.5, -1.6), gs * Vector3(0, 0.95, -0.1))
		await load("res://tools/testit/ruutu.gd").kuva(self, shot_dir.path_join("syli_50_a.png") if shot_dir != "" else "user://syli.png")
	pu._abort()
	for i in 3:
		await get_tree().process_frame
	for n: String in ["Saw", "Axe"]:
		if not (m.find_child(n, true, false) as Node3D).visible:
			vikoja += 1
			print("TESTI VIKA santtu_pihalla: %s jäi piiloon puuhan %s jälkeen" % [n, id])
