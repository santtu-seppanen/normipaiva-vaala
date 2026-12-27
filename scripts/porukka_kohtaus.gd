extends RefCounted
## Laavun porukan välikohtaukset Keskimmäisen nuotiolla (rikos/porukka.gd, docs/tarinarunko.md "Laavun porukka"),
## cutscene.gd:n kameralla ja apufunktioilla (cs). Kohtauksen kehys: origo nuotiossa, +Z järvelle, +X tynnyrisaunalle.
##   kohtaaminen: sankari kävelee nuotiolle, Esa istuu penkillä ja Joni seisoo tulen takana; he eivät usko, kuka saunan korjasi.
##   jalkeen: löylykisan jälkeen kaikki neljä nuotiolla, ja Korpi-Kalle kertoo korjaajan.
## Testikohdat (cs.test_pysayta): "laavu_saapuu", "laavu_puhe", "laavu_kalle".

const Looks := preload("res://scripts/looks.gd")
const Liiketyyli := preload("res://scripts/liiketyyli.gd")
const Pose := preload("res://scripts/pose.gd")
const Ote := preload("res://scripts/ote.gd")
const Leiri := preload("res://scripts/laavu_porukka.gd")
const Tavarat := preload("res://scripts/leirin_tavarat.gd")
const Korpikeittaja := preload("res://scripts/korpikeittaja.gd")

var cs: Node  # cutscene.gd
var vl: Node3D  # vaala.gd (Neittävä)
var _st: Dictionary
var _hahmot := {}  # nimi -> hahmo (testi lukee)
var _metsat: Array  # forest.gd-solmut (kameran esteet)
var _puut: PackedVector4Array
var _kehys: Transform3D
var _ground: Callable
var _ryhma := {}  # ryhmäkuva: {"cam", "look"} (_kamera)


func _init(cutscene: Node, vaala: Node3D, metsat: Array) -> void:
	cs = cutscene
	vl = vaala
	_metsat = metsat


func _lavasta() -> void:
	cs._begin()
	await cs._fade_to(1.0, 0.5)
	for n in cs.hide_nodes:
		if is_instance_valid(n):
			n.visible = false
	cs._cam.current = true
	cs._cam.fov = 48.0
	_ground = func(p: Vector3) -> Vector3:
		var l: Vector3 = vl.to_local(p)
		return vl.to_global(Vector3(l.x, vl.h(l.x, l.z), l.z))
	var d := Vector3(vl.laavu_lake.x, 0, vl.laavu_lake.y)
	_st = cs._farm_stage(vl.to_global(vl.laavu_fire), vl.global_basis * -d, _ground)
	_kehys = (_st.g as Node3D).global_transform
	var tuli: Node3D = cs.nuotio(_st.g)
	Sfx.loop_on(tuli, "nuotio", -4.0)
	Tavarat.lisaa(_st.g, func(x: float, z: float) -> float: return (_st.on_ground.call(Vector3(x, 0, z)) as Vector3).y)
	cs._piippu_savu(_st.g, (vl.barrel_frame() as Transform3D) * Vector3(0.45, 3.85, -1.2))
	_puut = PackedVector4Array()
	for fo in _metsat:
		if is_instance_valid(fo) and (fo as Node3D).is_visible_in_tree():
			_puut.append_array(fo.trunks_near(_kehys.origin, 16.0, 1.5))


func _hahmo(nimi: String, look: Dictionary, at: Vector3, katse: Vector3, lippis := false) -> Node3D:
	var c: Node3D = cs._farm_person(_st, look, at, katse, lippis)
	Liiketyyli.rento(c)
	_hahmot[nimi] = c
	return c


## Hahmo hirsipenkille (sivu -1 = saunasta kauempi penkki, 1 = saunan puoleinen), kasvot nuotiolle.
func _penkille(c: Node3D, sivu: float, z: float) -> void:
	var g: Node3D = _st.g
	var pohja: float = (_st.on_ground.call(Vector3(sivu * Leiri.PENKKI, 0, 0)) as Vector3).y
	var etu := Vector3(-sivu, 0, 0)
	c.play("Sitting_Idle", 0.0)
	Pose.nojaa_eteen(c)
	Pose.seat(c, etu, Vector3(sivu * Leiri.PENKKI, pohja + Leiri.ISTUIN, z))
	for k in 4:
		await cs.get_tree().process_frame
	Pose.pakarat_pintaan(c, g, pohja + Leiri.ISTUIN - 0.004)
	var lattia := -INF  # maan ylin kohta jalkojen alla (kalteva piha)
	for dx: float in [0.25, 0.5, 0.75]:
		for dz: float in [-0.2, 0.2]:
			lattia = maxf(lattia, (_st.on_ground.call(Vector3(sivu * (Leiri.PENKKI - dx), 0, z + dz)) as Vector3).y)
	Pose.feet_to_floor(c, lattia + 0.006, etu)
	c.refresh_pose()
	for k in 3:  # reiden pinta mitataan verkosta vasta, kun jalkojen IK on siinä
		await cs.get_tree().process_frame
	Pose.hands_on_thighs(c, g)


## Kamera kohtauksen kehyksessä: hahmot (pää ja lantio) vapaina puista ja esineistä (cutscene.gd _laavu_kamera).
func _kamera(nimi: String, katse: Vector3, nimet: Array, paikka: Vector3, d0: float, d1: float, lahenna := 1.0) -> Dictionary:
	var kohteet: Array = []
	for n: String in nimet:
		var p: Vector3 = (_hahmot[n] as Node3D).position
		var istuu: bool = (_hahmot[n] as Node3D)._current == "Sitting_Idle"
		kohteet.append(p + Vector3(0, 1.35 if istuu else 1.8, 0))
		kohteet.append(p + Vector3(0, 0.3 if istuu else 0.5, 0))
	return cs._laavu_kamera(nimi, _kehys, _puut, _ground, katse, kohteet, paikka, d0, d1, _st.bubble, lahenna)


## Repliikki. lahi = puhujan puolikuva (_puhekuva), muuten kamera palaa ryhmäkuvaan (_ryhma).
func _puhu(r: Array, viimeinen := "", lahi := false) -> void:
	var c: Node3D = _hahmot[r[0]]
	var istuu: bool = c._current in ["Sitting_Idle", "Sitting_Talking"]
	if not istuu:
		c.play("Idle_Talking", 0.2)
	cs._farm_say(_st, c, r[0], r[1], 1.55 if istuu else 2.0)
	var kuva := _puhekuva(r[0], istuu) if lahi else _ryhma
	if lahi and not cs.tynnyri_kamera["puhe_" + r[0]].ok:
		kuva = _ryhma
	if not kuva.is_empty():
		_kuvaan(kuva)
	if viimeinen != "":
		await cs._testikohta(viimeinen)
	await cs._wait(cs._puhekesto(maxf(2.4, 1.0 + r[1].length() * 0.055), r[0], r[1]))
	if not istuu:
		c.play("Idle", 0.2)


func _kuvaan(k: Dictionary) -> void:
	cs._cam.global_position = _st.tg.call(k.cam)
	cs._cam.look_at(_st.tg.call(k.look), Vector3.UP)


## Puhujan puolikuva (pää ja rinta) viistosti edestä nuotion puolelta. Haetaan joka repliikille, koska kuplan korkeus vaihtelee.
func _puhekuva(nimi: String, istuu: bool) -> Dictionary:
	var c: Node3D = _hahmot[nimi]
	var p := c.position
	var paa := 1.32 if istuu else 1.78
	var etu := -c.basis.z
	var sivu := 0.55 if etu.cross(Vector3(0, 0, 1)).y > 0.0 else -0.55  # järven puolelta (+Z), laavu ja metsä taustalla
	var suunta := (Basis(Vector3.UP, sivu) * etu).normalized()
	var katse := p + Vector3(0, paa - 0.22, 0)
	return cs._laavu_kamera("puhe_" + nimi, _kehys, _puut, _ground, katse, [p + Vector3(0, paa, 0), p + Vector3(0, paa - 0.55, 0)],
		katse + suunta * 2.7 + Vector3(0, 0.15, 0), 2.2, 4.2, _st.bubble, 1.0)


## Kohtaaminen: laaja kuva laavusta, jossa sankari kävelee nuotiolle, sitten puhe lähempää.
func kohtaaminen(repliikit: Array, done: Callable) -> void:
	await _lavasta()
	var esa := _hahmo("Esa", Looks.ESA, Vector3(-Leiri.PENKKI, 0, 0.1), Vector3.ZERO)
	var joni := _hahmo("Joni", Looks.JONI, Vector3(0.75, 0, -1.55), Vector3(2.6, 0, 1.4))
	var sina := _hahmo("Sinä", Looks.player(), Vector3(2.6, 0, 1.4), Vector3(0.6, 0, -0.9), true)
	Ote.hold(joni, "_r", Leiri.sandels(), 0.033, Vector3(0, 0.06, 0), {"pysty": 1.0})
	await _penkille(esa, -1.0, 0.1)
	Ote.hold(esa, "_l", Leiri.kuksa(), 0.036, Vector3(0, 0.035, 0), {"pysty": 1.0})
	var laaja := _kamera("porukka_laaja", Vector3(1.0, 1.3, -0.6), ["Sinä", "Esa", "Joni"], Vector3(1.6, 2.3, 8.4), 7.0, 10.5, 0.92)
	var polku := [Vector3(6.8, 0, 3.4), Vector3(4.6, 0, 2.4), Vector3(2.6, 0, 1.4)]
	sina.play("Walk", 0.0)
	cs._walk_path(_st, sina, polku, 0.0)
	cs._fade_to(0.0, 0.8)
	var a: Vector3 = laaja.cam
	var k: Vector3 = laaja.look
	await cs._farm_move(_st, a, k + (a - k) * 0.92, k, k, 5.0, func(s: float) -> void: cs._walk_path(_st, sina, polku, s / 4.6))
	cs._walk_path(_st, sina, polku, 1.0)
	cs._face(sina, joni.position)
	sina.play("Idle", 0.2)
	await cs._testikohta("laavu_saapuu")
	var lahi := _lahikuva("porukka_lahi", Vector3(0.45, 1.25, -0.2), ["Sinä", "Esa", "Joni"], repliikit)
	_ryhma = lahi
	for i in repliikit.size():  # alku ja loppu ryhmäkuvassa, väli puhujien puolikuvina
		var reuna := i == 0 or i == repliikit.size() - 1
		await _puhu(repliikit[i], "laavu_puhe" if i == repliikit.size() - 1 else ("laavu_lahi_%d" % i if not reuna else ""), not reuna)
	await _lopeta("JONI JA ESA", "Golfari ja erämies. Sauna on vallattu.", done)
	_pura()


## Puhekuva: kamera haetaan pisimmän repliikin kuplalla sen puhujan kohdalla, jotta kaikki kuplat mahtuvat palkin alle.
func _lahikuva(nimi: String, katse: Vector3, nimet: Array, repliikit: Array) -> Dictionary:
	var pisin: Array = repliikit[0]
	for r: Array in repliikit:
		if r[1].length() > pisin[1].length():
			pisin = r
	var c: Node3D = _hahmot[pisin[0]]
	cs._farm_say(_st, c, pisin[0], pisin[1], 1.55 if c._current == "Sitting_Idle" else 2.0)
	return _kamera(nimi, katse, nimet, katse + Vector3(0.7, 0.35, 5.2), 4.2, 7.5)




## Kisan jälkeen: Esa ja sankari penkeillä, Joni ja Korpi-Kalle seisovat tulen takana.
func jalkeen(repliikit: Array, done: Callable) -> void:
	await _lavasta()
	var esa := _hahmo("Esa", Looks.ESA, Vector3(-Leiri.PENKKI, 0, 0.1), Vector3.ZERO)
	var sina := _hahmo("Sinä", Looks.player(), Vector3(Leiri.PENKKI, 0, 0.1), Vector3.ZERO, true)
	var joni := _hahmo("Joni", Looks.JONI, Vector3(-0.75, 0, -1.35), Vector3(0.4, 0, 0.6))
	var kalle := _hahmo("Kalle", Korpikeittaja.KALLE, Vector3(0.75, 0, -1.3), Vector3(-0.2, 0, 0.6))
	Ote.hold(joni, "_r", Leiri.sandels(), 0.033, Vector3(0, 0.06, 0), {"pysty": 1.0})
	Ote.hold(kalle, "_l", Leiri.sandels(), 0.033, Vector3(0, 0.06, 0), {"pysty": 1.0})
	await _penkille(esa, -1.0, 0.1)
	await _penkille(sina, 1.0, 0.1)
	Ote.hold(esa, "_l", Leiri.kuksa(), 0.036, Vector3(0, 0.035, 0), {"pysty": 1.0})
	Ote.hold(sina, "_r", Leiri.sandels(), 0.033, Vector3(0, 0.06, 0), {"pysty": 1.0})
	var kuva := _lahikuva("porukka_jalkeen", Vector3(0.0, 1.1, -0.5), ["Sinä", "Esa", "Joni", "Kalle"], repliikit)
	cs._fade_to(0.0, 0.8)
	_ryhma = kuva
	_kuvaan(kuva)
	for i in repliikit.size():
		if i == 1:  # Jonin katse Kalleen, kun Kalle kertoo korjaajan
			cs._face(joni, kalle.position)
		if i == 3:
			cs._face(kalle, joni.position)
		await _puhu(repliikit[i], "laavu_kalle" if i == 1 else "", i > 1 and i < repliikit.size() - 1)
	await _lopeta("LAAVUN PORUKKA", "Sauna, nuotio ja kaksi kaveria.", done)
	_pura()


## Neittävän Openin ilta: neljä kaveria nuotiolla saunan jälkeen, pokaali kiven päällä tulen vieressä ja kahvi siinä.
func open_ilta(repliikit: Array, otsikko: String, ala: String, done: Callable) -> void:
	await _lavasta()
	var esa := _hahmo("Esa", Looks.ESA, Vector3(-Leiri.PENKKI, 0, 0.1), Vector3.ZERO)
	var sina := _hahmo("Sinä", Looks.player(), Vector3(Leiri.PENKKI, 0, 0.1), Vector3.ZERO, true)
	var joni := _hahmo("Joni", Looks.JONI, Vector3(-0.8, 0, -1.4), Vector3(0.1, 0, 0.8))
	var kalle := _hahmo("Kalle", Korpikeittaja.KALLE, Vector3(0.7, 0, -1.35), Vector3(-0.1, 0, 0.8))
	var pokaali := preload("res://scripts/golf_mallit.gd").pokaali()
	Ote.hold(kalle, "_r", pokaali, 0.0525, Vector3(0, 0.155, 0), {"pysty": 1.0})
	Ote.hold(joni, "_r", Leiri.sandels(), 0.033, Vector3(0, 0.06, 0), {"pysty": 1.0})
	await _penkille(esa, -1.0, 0.1)
	await _penkille(sina, 1.0, 0.1)
	Ote.hold(esa, "_l", Leiri.kuksa(), 0.036, Vector3(0, 0.035, 0), {"pysty": 1.0})
	Ote.hold(sina, "_r", Leiri.kuksa(), 0.036, Vector3(0, 0.035, 0), {"pysty": 1.0})
	Sfx.play("lintu_kuikka", -8.0)
	var kuva := _lahikuva("open_ilta", Vector3(0.0, 1.1, -0.5), ["Sinä", "Esa", "Joni", "Kalle"], repliikit)
	cs._fade_to(0.0, 1.0)
	_ryhma = kuva
	_kuvaan(kuva)
	for i in repliikit.size():
		if repliikit[i][0] == "Joni" and i > 0:
			cs._face(joni, kalle.position)
		await _puhu(repliikit[i], "open_ilta" if i == 0 else "", i > 0 and i < repliikit.size() - 1)
	await _lopeta(otsikko, ala, done)
	_pura()


## Yövahdin ilta: Esa saunan puoleisella ja sankari laavun puoleisella penkillä (samat paikat kuin pelissä), Joni seisoo tulen
## takana ja menee lopuksi laavuun nukkumaan.
func yo_alku(repliikit: Array, done: Callable) -> void:
	await _lavasta()
	var esa := _hahmo("Esa", Looks.ESA, Vector3(Leiri.PENKKI, 0, 0.0), Vector3.ZERO)
	var sina := _hahmo("Sinä", Looks.player(), Vector3(-Leiri.PENKKI, 0, 0.1), Vector3.ZERO, true)
	var joni := _hahmo("Joni", Looks.JONI, Vector3(-0.35, 0, -1.35), Vector3(0.6, 0, 0.8))
	await _penkille(esa, 1.0, 0.0)
	await _penkille(sina, -1.0, 0.1)
	Ote.hold(esa, "_l", Leiri.kuksa(), 0.036, Vector3(0, 0.035, 0), {"pysty": 1.0})
	Sfx.play_at(_st.tg.call(Vector3(-60, 6, -80)), "susi_ulvonta", -6.0)
	var kuva := _lahikuva("yo_alku", Vector3(0.0, 1.1, -0.4), ["Sinä", "Esa", "Joni"], repliikit)
	cs._fade_to(0.0, 0.8)
	_ryhma = kuva
	_kuvaan(kuva)
	for i in repliikit.size():
		if i == 4:
			cs._face(joni, Vector3(-0.2, 0, -3.0))
		await _puhu(repliikit[i], "yo_puhe" if i == 0 else "", i > 0 and i < repliikit.size() - 1)
	cs._farm_say(_st, esa, "", "")
	await cs._fade_to(1.0, 0.6)
	_st.bubble.queue_free()
	await cs._end(done)
	_pura()


## Yövahdin aamu: aurinko nousee järveltä, Joni herää laavusta ja kysyy, tapahtuiko mitään.
func yo_aamu(repliikit: Array, otsikko: String, ala: String, done: Callable) -> void:
	await _lavasta()
	var esa := _hahmo("Esa", Looks.ESA, Vector3(Leiri.PENKKI, 0, 0.0), Vector3.ZERO)
	var sina := _hahmo("Sinä", Looks.player(), Vector3(-Leiri.PENKKI, 0, 0.1), Vector3.ZERO, true)
	var look := Looks.JONI.duplicate()
	look.erase("sandels")
	var joni := _hahmo("Joni", look, Vector3(0.1, 0, -1.45), Vector3(0.1, 0, 0.8))
	await _penkille(esa, 1.0, 0.0)
	await _penkille(sina, -1.0, 0.1)
	Ote.hold(esa, "_l", Leiri.kuksa(), 0.036, Vector3(0, 0.035, 0), {"pysty": 1.0})
	Ote.hold(sina, "_r", Leiri.kuksa(), 0.036, Vector3(0, 0.035, 0), {"pysty": 1.0})
	Sfx.play("lintu_kuikka", -8.0)
	var kuva := _lahikuva("yo_aamu", Vector3(0.0, 1.1, -0.4), ["Sinä", "Esa", "Joni"], repliikit)
	cs._fade_to(0.0, 1.0)
	_ryhma = kuva
	_kuvaan(kuva)
	for i in repliikit.size():
		await _puhu(repliikit[i], "yo_aamu" if i == 0 else "yo_ei" if i == 1 else "", i > 0 and i < repliikit.size() - 1)
	var _joni := joni
	await _lopeta(otsikko, ala, done)
	_pura()


## Maan pinnan lambda viittaa tähän olioon: viittauskehä auki kohtauksen lopussa, muuten olio jää muistiin. Kutsu vasta
## kohtauksen korutiinin viimeisenä (olio voi vapautua heti sen jälkeen).
func _pura() -> void:
	_ground = Callable()
	_st = {}


func _lopeta(otsikko: String, ala: String, done: Callable) -> void:
	cs._farm_say(_st, _hahmot.Esa, "", "")
	cs._farm_title(otsikko, ala)
	cs._band.visible = true
	await cs._wait(2.4)
	_st.bubble.queue_free()
	await cs._end(done)
