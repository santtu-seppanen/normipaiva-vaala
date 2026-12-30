extends Node3D
## Vaalan tuparien välikohtaukset (tupari_kohtaus.gd) ilman muuta peliä: jokainen testikohta kuvaksi ja läpimenot.
## siitari: pöytä ja kolme kierrosta sekä porukka lavalla. aamu: kolme kämppää lahjoineen. ovi: Esa kämpän ovella ja aamu pihalla
## kolmella ovella (Vaalan kartta). yo: tii ja vieraspeli torilla (Vaalan kartta).
## Ajo: tools/testit/aja.sh tscn tools/testit/tupari_kuvat.tscn [siitari|aamu|ovi|yo]
## Repliikit ääneen oikealla nopeudella videoksi: aja.sh --video tscn tools/testit/tupari_kuvat.tscn siitari --puhe

const Vaala := preload("res://scripts/vaala.gd")
const Rata := preload("res://scripts/yogolf_rata.gd")
const Cut := preload("res://scripts/cutscene.gd")
const Kohtaus := preload("res://scripts/tupari_kohtaus.gd")
const Osa := preload("res://scripts/rikos/porukka_tuparit.gd")
const Siitari := preload("res://scripts/siitari_interior.gd")
const Kamppa := preload("res://scripts/kamppa_interior.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Looks := preload("res://scripts/looks.gd")
const OVET := {"kiertotie": "kamppa_kiertotie", "gasthaus": "gasthaus", "asema": "kamppa_asema"}

var out := "user://tupari"
var _viat := 0
var _puhe := false  # --puhe: ei kelausta, 3D piirretään koko ajan
var _raja := 60000  # ms, kohdan odotus enintään
var _osa := "siitari"
var _vain := ""
var cs: Node
var _v: Node3D
var _rata: Node3D
var _env: Environment
var _aurinko: DirectionalLight3D
var siitari_int: Node3D  # porukka_tuparit.gd _laulaja lukee pelistä


## Karaokepelin sijainen: porukka_tuparit.gd kertoo laulu_game.gd:lle, kenen vuoro on.
class LauluPeli extends Node:
	var laulu: Node


func _ok(e: bool, m: String) -> void:
	print(("TUPARI OK " if e else "TESTI VIKA ") + m)
	_viat += 0 if e else 1


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--puhe":
			_puhe = true
			_raja = 600000
		elif a in ["siitari", "aamu", "ovi", "yo"]:
			_osa = a
		elif a in OVET:
			_vain = a
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	get_viewport().disable_3d = not _puhe
	_valo(_osa == "yo")
	cs = Cut.new()
	add_child(cs)
	cs.env = _env
	cs.sun = _aurinko
	cs.pikakelaus = 1.0 if _puhe else 5.0  # kohtaus pysähtyy testikohtiin, väli kelataan
	Engine.time_scale = 1.0 if _puhe else 4.0
	await get_tree().process_frame
	match _osa:
		"siitari": await _siitari()
		"aamu": await _aamu()
		_:
			_v = Vaala.new("vaala")
			add_child(_v)
			_v.ensure_built()
			for k in 5:
				await get_tree().physics_frame
			await call("_" + _osa)
	print("TESTI %s" % ("valmis" if _viat == 0 else "VIKA %d" % _viat))
	print("TUPARI %s: %d vikaa" % ["OK" if _viat == 0 else "VIKA", _viat])
	get_tree().quit()


func _valo(yo: bool) -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.035, 0.05, 0.11) if yo else Color(0.62, 0.76, 0.92)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.42, 0.5, 0.78) if yo else Color(0.85, 0.88, 0.95)
	_env.ambient_light_energy = 0.34 if yo else 0.55
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.glow_enabled = true
	_env.adjustment_enabled = true
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_aurinko = DirectionalLight3D.new()
	_aurinko.rotation_degrees = Vector3(-38, 130, 0)
	_aurinko.light_color = Color(0.6, 0.7, 1.0) if yo else Color(1.0, 0.93, 0.8)
	_aurinko.light_energy = 0.22 if yo else 1.1
	_aurinko.shadow_enabled = true
	add_child(_aurinko)


func _kuva(nimi: String) -> void:
	get_viewport().disable_3d = false
	for k in 3:
		await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join(nimi + ".png"))
	get_viewport().disable_3d = not _puhe


## Kohtaus pikakelauksella testikohdasta toiseen: kuva ja läpimenot joka kohdassa.
func _aja(k: RefCounted, kohdat: Array, etu: String, valmis: Callable, tarkista := []) -> void:
	for n: String in kohdat:
		cs.test_pysayta[n] = true
	for n: String in kohdat:
		var t0 := Time.get_ticks_msec()
		while cs.test_odottaa != n and Time.get_ticks_msec() - t0 < _raja and not valmis.call():
			await get_tree().process_frame
		_ok(cs.test_odottaa == n, "%s: kohta %s" % [etu, n])
		if cs.test_odottaa != n:
			break
		for q in 4:
			await get_tree().process_frame
		await _kuva("tk_%s_%s" % [etu, n.trim_prefix("tupa_")])
		for id: String in k.hahmot:
			var c: Node3D = k.hahmot[id]
			if is_instance_valid(c) and c.is_inside_tree() and (tarkista.is_empty() or n in tarkista):
				_ok(Asento.solids(c, k._st.g) == 0, "%s %s: %s ilman läpimenoja" % [etu, n, id])
		cs.test_pysayta.erase(n)
		cs.test_odottaa = ""
	var t1 := Time.get_ticks_msec()
	while not valmis.call() and Time.get_ticks_msec() - t1 < _raja:
		await get_tree().process_frame
	_ok(valmis.call(), "%s: kohtaus päättyi" % etu)
	while cs._layer.visible:
		await get_tree().process_frame


func _siitari() -> void:
	var si := Siitari.new()
	add_child(si)
	si.ensure_built()
	si.walker.visible = false
	var v := [false]
	var k := Kohtaus.new(cs)
	k.siitari(si, Osa.SIITARI, func() -> void: v[0] = true)
	await _aja(k, ["tupa_poyta1", "tupa_poyta2", "tupa_poyta3", "tupa_kolmas", "tupa_nousee"], "siitari", func() -> bool: return v[0],
		["tupa_poyta1", "tupa_poyta3", "tupa_nousee"])
	si.enter()
	si.walker.visible = true
	si.to_stage()
	si.lavalle([Looks.JONI, Looks.ESA])
	si.set_screen("Suo on hiljaa")
	var o := Osa.new()
	o.game = self
	siitari_int = si
	var lp := LauluPeli.new()
	lp.laulu = load("res://scripts/laulu_game.gd").new()
	o.peli = lp
	for r: String in ["Suo on hiljaa", "Väylä oli pitkä ja pallo ojaan"]:
		o._laulaja(r)
		# Karaoken suu liikkuu säkeistön laulajilla, ei aina pelaajalla (laulu_game.gd vuorossa).
		var kuka: Node3D = si.lavalla[0] if r.begins_with("Väylä") else si.lavalla[1]
		_ok(lp.laulu._laulavat() == [kuka], "suu liikkuu oikealla laulajalla: %s" % r)
		for q in 20:
			await get_tree().process_frame
		await _kuva("tk_lava_" + r.substr(0, 3))
	lp.laulu.free()
	lp.free()
	for c: Node3D in si.lavalla:
		_ok(Asento.solids(c, si) == 0, "lavalla ilman läpimenoja")


func _huone(v: String) -> Node3D:
	var h := Kamppa.new()
	add_child(h)
	h.position = Vector3(0, 300, 0)
	h.set_variant(v)
	h.set_kalusteet({"sanky": true, "poyta": true, "jaakaappi": true, "nojatuoli": true})
	h.set_lahjat(true)
	h.ensure_built()
	h.walker.visible = false
	return h


func _aamu() -> void:
	for v: String in OVET:
		if _vain != "" and v != _vain:
			continue
		var h := _huone(v)
		await get_tree().process_frame
		var ok := [false]
		var k := Kohtaus.new(cs)
		k.aamu(h, v, [], Callable(), Osa.AAMU, "TUPARIT", "Sarvet seinällä, lamppu nurkassa, Esa pihalla.", func() -> void: ok[0] = true)
		await _aja(k, ["tupa_aamu", "tupa_sarvet", "tupa_lamppu"], v, func() -> bool: return ok[0], ["tupa_aamu"])
		h.queue_free()
		await get_tree().process_frame


func _maa(p: Vector3) -> Vector3:
	var l := _v.to_local(p)
	var y: float = _rata.maa(l.x, l.z) if _rata != null else _v.h(l.x, l.z) + Osa.pinta(_v, l)
	return _v.to_global(Vector3(l.x, y, l.z))


func _ovi() -> void:
	for v: String in OVET:
		if _vain != "" and v != _vain:
			continue
		var ovi := {}
		for d in _v.doors:
			if d.id == OVET[v]:
				ovi = d
		_ok(not ovi.is_empty(), "%s: ovi kartalla" % v)
		if ovi.is_empty():
			continue
		var ok := [false]
		var k := Kohtaus.new(cs)
		k.ovella(_v.to_global(ovi.pos), ovi.out, _maa, func() -> void: ok[0] = true)
		await _aja(k, ["tupa_ovi"], v, func() -> bool: return ok[0])
		var h := _huone(v)
		ok = [false]
		k = Kohtaus.new(cs)
		k.aamu(h, v, [_v.to_global(ovi.pos), ovi.out], _maa, Osa.AAMU_UUSI, "TUPARIT", "Esa pihalla.", func() -> void: ok[0] = true)
		await _aja(k, ["tupa_ulkona"], v, func() -> bool: return ok[0])
		h.queue_free()


func _yo() -> void:
	var ok := [false]
	var k := Kohtaus.new(cs)
	k.tiilla(func() -> Node3D:
		_rata = Rata.new()
		_v.add_child(_rata)
		_rata.rakenna_yo(_v)
		await get_tree().process_frame
		return _rata, _maa, Osa.TII, func() -> void: ok[0] = true)
	await _aja(k, ["tupa_tii", "tupa_raitti"], "yo", func() -> bool: return ok[0], ["tupa_tii"])
	ok = [false]
	k = Kohtaus.new(cs)
	var rep := {"alku": [["roivainen", Osa.VIERAS_ALKU[0]], ["joni", Osa.VIERAS_ALKU[1]], ["roivainen", Osa.VIERAS_ALKU[2]], ["esa", Osa.VIERAS_ESA.hiljaa]],
		"loppu": Osa.VIERAS_LOPPU}
	k.vieraspeli(_rata, Rata.tiella(178.0)[0], _maa, rep, "VAALAN YÖGOLF", "Siitarista torille 5 lyöntiä, ikkunoita 0. Roivainen: yksi putti.",
		func() -> void: ok[0] = true)
	await _aja(k, ["tupa_roivainen", "tupa_roivainen2", "tupa_putti", "tupa_reika", "tupa_vieras"], "yo", func() -> bool: return ok[0],
		["tupa_roivainen", "tupa_putti"])
