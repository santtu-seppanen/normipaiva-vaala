extends RefCounted
## Hiidenportin kiipeily rotkon seinällä (scripts/rotko_game.gd, retki_hiidenportti.gd). Kutsuu main.gd:n kohtaus "hiidenportti".
## Ajo: aja.sh scene hiidenportti -- [--osa=vaiheet|ohjaus|paikka|video|humala]. Ilman osaa: vaiheet.
##   vaiheet = jokainen pelin vaihe kuvina (alku, kurotus, seinä, ravistus, heikko ote, irtokivi, putoaminen, punnerrus, huippu)
##   ohjaus  = oikea hiiri ja näppäimet: ote, ravistus ja lopetus
##   paikka  = rotko, lampi ja seinä kahdeksasta suunnasta ilman peliä
##   video   = kokonainen nousu, jossa botti kiipeää (yksi putoaminen mukana)
##   humala  = sama nousu humalassa: rengas heiluu ja kuva keinuu

var m: Node
var g: Node3D
var _polku := ""


func _ok(cond: bool, t: String) -> void:
	print(("HP OK " if cond else "TESTI VIKA rotko: ") + t)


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


func _lapi(nimi: String) -> void:
	var asento: GDScript = load("res://tools/testit/asento.gd")
	var n: int = asento.solids(g._me, m, 1.6)
	n += asento.solids(m.retki_int._guide, m, 1.2)
	_ok(n == 0, "%s: läpimenoja %d" % [nimi, n])


## Ranteen etäisyys otteesta: käsi on siellä, missä sen pitää.
func _kiinni(nimi: String) -> void:
	for lr: String in ["_l", "_r"]:
		var i: int = g._kadet[lr]
		if i < 0:
			continue
		var r: Vector3 = g._me.transform * (g._me.bone_position("hand" + lr) as Vector3)
		var d := r.distance_to(g._ranne_otteessa(i))
		_ok(d < 0.05, "%s: %s käsi %.1f cm ranteen paikasta" % [nimi, "oikea" if lr == "_r" else "vasen", d * 100.0])


func aja(main: Node, polku: String) -> void:
	m = main
	_polku = polku
	if _osa() == "paikka":
		await _paikka()
		return
	m._start_hiidenportti()
	for c in m.retki_int.get_children():
		if c.get_script() == load("res://scripts/rotko_game.gd"):
			g = c
	_ok(g != null and m.state == "minigame" and m._minigame_open(), "peli on rotkon lapsi, tila %s" % m.state)
	match _osa():
		"video":
			await _video(0.0)
		"ohjaus":
			await _ohjaus()
		"humala":
			await _video(0.8)
		_:
			await _vaiheet()
	if is_instance_valid(g):
		g._lopeta()
	await m.get_tree().process_frame
	await m.get_tree().process_frame
	_ok(m.state == "in_retki" and m.retki_int.walker.visible and m.retki_int.walker.controls_enabled and not m.retki_int.busy, "pelin jälkeen kävelijä ohjaimissa, tila %s" % m.state)
	_ok(m.get_viewport().get_camera_3d() == m.retki_int.walker._cam and not m._minigame_open(), "kamera palasi kävelijälle")
	for i in 12:
		await m.get_tree().process_frame
	await _kuva("jalkeen")


## Näkyvätkö ulottuvilla olevat otteet kuvassa ja riittävän isoina?
func _rajaus(nimi: String) -> void:
	var huono := []
	for i: int in g.ulottuvat():
		var r: Vector2 = g._ruutu(g._otteet[i].p)
		if not Rect2(60, 90, 1160, 560).has_point(r):
			huono.append([i, r])
	var a: Vector2 = g._ruutu(g._keski() - Vector3(0.1, 0, 0))
	var b: Vector2 = g._ruutu(g._keski() + Vector3(0.1, 0, 0))
	_ok(huono.is_empty() and a.distance_to(b) > 30.0, "%s: rajaus, ulottuvilla %d, kuvan ulkona %s, 20 cm = %.0f px" % [nimi, g.ulottuvat().size(), huono, a.distance_to(b)])


## Yksi siirto oikealla ajoituksella (luja) tai liian ajoissa päästettynä (heikko).
func _siirto(i: int, luja := true) -> void:
	g.paina(i)
	if g._kurotus.is_empty():
		_ok(false, "ote %d ei ulotu" % i)
		return
	await _kunnes(func() -> bool: return g._kurotus.is_empty() or g._kurotus.t >= (g.KUROTUS_S if luja else 0.2), 2.0)
	g.paasta()
	await _kunnes(func() -> bool: return g._kurotus.is_empty(), 2.0)


func _vaiheet() -> void:
	g.testi = true
	await _odota(0.6)
	await _kuva("0_alku")
	_lapi("alku")
	await _kunnes(func() -> bool: return g._vaihe == "hylly", 3.0)
	_rajaus("alku")
	# Ensimmäinen kurotus puolivälissä ja molemmat kädet kiinni.
	g._osoitettu = g.reitti()
	g.paina(g._osoitettu)
	await _odota(0.28)
	await _kuva("1_kurotus")
	await _kunnes(func() -> bool: return g._kurotus.is_empty() or g._kurotus.t >= g.KUROTUS_S, 2.0)
	g.paasta()
	await _kunnes(func() -> bool: return g._kurotus.is_empty(), 1.0)
	await _siirto(g.reitti())
	await _odota(0.5)
	await _kuva("2_seinalla")
	_lapi("seinällä")
	_kiinni("seinällä")
	_rajaus("seinällä")
	# Yksi siirto lisää, sitten käsi irti ja putoaminen.
	await _siirto(g.reitti())
	await _odota(0.45)
	await _kuva("3_ylempana")
	_lapi("ylempänä")
	_kiinni("ylempänä")
	g._voimat = 0.3
	g._irti("_l" if g._otteet[g._kadet._l].p.y < g._otteet[g._kadet._r].p.y else "_r", "Käsi lipesi!")
	await _odota(0.5)
	await _kuva("4_yhdella_kadella")
	_lapi("yhdellä kädellä")
	g._putoa("Voimat loppuivat!")
	await _odota(0.3)
	await _kuva("5_putoaa")
	await _odota(0.7)
	await _kuva("6_koydessa")
	_lapi("köydessä")
	await _kunnes(func() -> bool: return g._vaihe == "hylly", 3.0)
	_ok(g._putoamisia == 1 and g._hylly == 0, "putoaminen: hylly %d, putoamisia %d" % [g._hylly, g._putoamisia])
	# Hyllyn reuna ja punnerrus.
	g._voimat = 1.0
	await _reunalle()
	for k: Array in [["7_punnerrus", 0.42], ["8_punnerrus", 0.72]]:
		await _kunnes(func() -> bool: return g._t >= g.MANTTELI_S * float(k[1]) or g._vaihe != "mantteli", 2.0)
		await _kuva(k[0])
		_lapi(k[0])
	await _kunnes(func() -> bool: return g._vaihe == "hylly", 3.0)
	await _odota(0.5)
	await _kuva("9_hylly")
	_lapi("hyllyllä")
	_rajaus("hyllyllä")
	# Irtokivi: tartutaan ja se murtuu.
	var irto := -1
	var kahva := false
	for k in 9:
		for i: int in g.ulottuvat():
			if g._otteet[i].laji == g.Seina.IRTO and not g._otteet[i].poissa and g._kadet._l + g._kadet._r > 0:
				irto = i
		if not kahva and g._voi_ravistaa():
			kahva = true
			g._voimat = 0.45
			g._ravistaa = true
			await _odota(0.7)
			await _kuva("10_ravistus")
			_lapi("ravistus")
			_ok(g._voimat > 0.5, "ravistus palauttaa voimia: %.2f" % g._voimat)
			g._ravistaa = false
		if irto >= 0 and kahva:
			break
		await _siirto(g.reitti())
		if g._vaihe != "seina" and g._vaihe != "hylly":
			break
	_ok(kahva, "kahva löytyi ravistukseen")
	_ok(irto >= 0, "irtokivi ulottuvilla")
	if irto >= 0:
		g._voimat = 0.8
		await _siirto(irto, false)
		await _odota(0.8)
		await _kuva("11_irtokivi")
		await _kunnes(func() -> bool: return g._otteet[irto].poissa, 3.0)
		await _odota(0.22)
		await _kuva("12_murtuu")
		_ok(g._otteet[irto].poissa and g._tilasto.irronneet == 1, "irtokivi irtosi")
	# Kolmas jakso ja huippu.
	g._vaiheeseen("hylly")
	g._hylly = 2
	g._voimat = 1.0
	await _odota(1.4)
	await _kuva("13_ylin_hylly")
	_lapi("ylin hylly")
	await _reunalle()
	await _kunnes(func() -> bool: return g._vaihe == "huippu", 3.0)
	await _odota(1.2)
	await _kuva("14_huippu")
	await _odota(2.6)
	await _kuva("15_maisema")
	_lapi("huippu")
	_ok(g._tulos, "ylhäällä")


func _reunalle() -> void:
	for k in 12:
		if g._vaihe != "hylly" and g._vaihe != "seina":
			break
		g._voimat = maxf(g._voimat, 0.6)
		await _siirto(g.reitti())
	_ok(g._vaihe == "mantteli", "reunalle: vaihe %s" % g._vaihe)


func _hiiri(at: Vector2, alas: bool) -> void:
	var mm := InputEventMouseMotion.new()
	mm.position = at
	mm.global_position = at
	m.get_viewport().push_input(mm)
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	mb.position = at
	mb.global_position = at
	mb.pressed = alas
	m.get_viewport().push_input(mb)


func _ohjaus() -> void:
	await _kunnes(func() -> bool: return g._vaihe == "hylly", 3.0)
	# Hiiri: painallus otteen päällä, päästö renkaan osuessa.
	for k in 2:
		var i: int = g.reitti()
		await _odota(0.2)
		_hiiri(g._ruutu(g._otteet[i].p), true)
		_ok(not g._kurotus.is_empty() and g._kurotus.i == i, "hiiren painallus aloittaa kurotuksen otteeseen %d" % i)
		await _kunnes(func() -> bool: return g._kurotus.is_empty() or g._kurotus.t >= g.KUROTUS_S - 0.03, 2.0)
		_hiiri(g._ruutu(g._otteet[i].p), false)
		await _kunnes(func() -> bool: return g._kurotus.is_empty(), 1.0)
		_ok(i in [g._kadet._l, g._kadet._r] and g._tilasto.lujat == k + 1, "hiiri: käsi otteessa ja luja (%d lujaa)" % g._tilasto.lujat)
	# Näppäimet: suunta valitsee otteen, toiminto tarttuu.
	Input.action_press("forward")
	await _odota(0.05)
	Input.action_release("forward")
	await _odota(0.05)
	var valittu: int = g._osoitettu
	_ok(g._nappain and valittu in g.ulottuvat(), "näppäin valitsi otteen %d" % valittu)
	await _kuva("nappaimet")
	Input.action_press("interact")
	await _odota(0.05)
	await _kunnes(func() -> bool: return g._kurotus.is_empty() or g._kurotus.t >= g.KUROTUS_S - 0.03, 2.0)
	Input.action_release("interact")
	await _odota(0.3)
	_ok(valittu in [g._kadet._l, g._kadet._r] and g._tilasto.lujat == 3, "näppäin: käsi otteessa ja luja")
	g._voimat = 0.5
	Input.action_press("jump")
	await _odota(0.5)
	_ok(g._ravistaa == g._voi_ravistaa(), "ravistus näppäimestä: %s, voimat %.2f" % [g._ravistaa, g._voimat])
	Input.action_release("jump")
	await _odota(0.1)
	Input.action_press("mount")
	await _odota(0.1)
	Input.action_release("mount")
	_ok(not is_instance_valid(g), "lopetusnäppäin sulkee pelin")


func _video(humala: float) -> void:
	g.bot = true
	g.taito = 0.8
	g.drunk = humala
	var pudotettu := false
	var t := 0.0
	while t < 90.0 and not (g._vaihe == "huippu" and g._t > 6.0):
		await m.get_tree().process_frame
		t += m.get_process_delta_time()
		if not pudotettu and g._hylly == 1 and g._vaihe == "seina" and g._juuri.y > 3.95 and g._kurotus.is_empty():
			pudotettu = true
			g._irti("_l", "Käsi lipesi!")
			await _odota(0.7)
			g._putoa("Voimat loppuivat!")
	_ok(g._vaihe == "huippu", "nousu perille %.0f s, putoamisia %d" % [t, g._putoamisia])
	await _kuva("huippu")


func _paikka() -> void:
	var rt: Node3D = m.retki_int
	var cam := Camera3D.new()
	rt.add_child(cam)
	cam.far = 3000.0
	var n := 0
	for a: Array in [
		[Vector3(2.6, 2.3, -10.0), Vector3(-2.2, 2.0, -12.7), 42.0], [Vector3(2.4, 6.2, -9.9), Vector3(-2.8, 5.6, -12.7), 42.0],
		[Vector3(1.8, 9.8, -9.8), Vector3(-3.4, 9.0, -12.8), 42.0], [Vector3(-4.6, 12.7, -11.4), Vector3(0.6, 3.0, -26.0), 55.0],
		[Vector3(0.2, 1.7, -4.4), Vector3(-0.4, 2.0, -16.0), 60.0], [Vector3(4.6, 3.4, -12.2), Vector3(-2.2, 3.0, -12.2), 40.0],
		[Vector3(0.6, 5.6, -17.5), Vector3(-2.8, 5.0, -12.6), 50.0], [Vector3(-3.4, 12.4, -13.0), Vector3(3.0, 4.0, -9.0), 60.0]]:
		cam.look_at_from_position(rt.to_global(a[0]), rt.to_global(a[1]))
		cam.fov = a[2]
		cam.make_current()
		for i in 12:
			await m.get_tree().process_frame
		await _kuva("paikka_%d" % n)
		n += 1
	cam.queue_free()
