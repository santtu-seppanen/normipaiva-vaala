extends RefCounted
## Savusaunan räppänän (scripts/rappana_game.gd) ja oven (scripts/ovi_game.gd) korjaus loppuun pelin omilla toiminnoilla.
## Testikohtauksille ja läpipeluulle. valissa(nimi) kutsutaan (ja odotetaan) kuvia varten.


static func odota(g: Node3D, s: float) -> void:
	var t0: float = g._t
	while is_instance_valid(g) and not g._done and g._t - t0 < s:
		await g.get_tree().process_frame


static func _kuva(valissa: Callable, nimi: String) -> void:
	if valissa.is_valid():
		await valissa.call(nimi)


static func rappana(g: Node3D, valissa := Callable()) -> bool:
	g.set_meta("testi", true)
	while is_instance_valid(g) and not g._done and g.vaihe == g.SALPA:
		if g._lyo < 0.0 and g._esiin > 0.95 and g._salpa < 3:
			await odota(g, 0.25)
			g._action()
			await odota(g, 0.2)
			await _kuva(valissa, "salpa_%d" % g._salpa)
		await g.get_tree().process_frame
	for i in 2:
		while is_instance_valid(g) and not g._done and g.vaihe == g.OLJY and g.oljy[i] < g.TIPPOJA:
			var a: Vector2 = g._aim_to(g._tappi(i) + Vector3(0, 0, -0.015))
			g._yaw = move_toward(g._yaw, a.x, 0.02)
			g._pitch = move_toward(g._pitch, a.y, 0.02)
			var tappi: Vector3 = g._tappi(i)
			g.pohjassa = Vector2(tappi.x, tappi.y - g.LUUKUN_Y).distance_to(g._karki) < 0.012
			await g.get_tree().process_frame
		await _kuva(valissa, "oljy_%d" % i)
	if is_instance_valid(g):
		g.pohjassa = false
	var kuvattu := 0
	while is_instance_valid(g) and not g._done and g.vaihe <= g.NYKI:
		if g.vaihe == g.NYKI and g._esiin > 0.95 and g._v >= 0.0 and g._x >= -0.12 and g._x < 0.3 and g._nykays < 0.1:
			g._action()
			if is_instance_valid(g) and int(g.irti * 3.0) >= kuvattu:
				kuvattu += 1
				await _kuva(valissa, "nyki_%d" % kuvattu)
		await g.get_tree().process_frame
	while is_instance_valid(g) and not g._done and g.vaihe == g.KEPPI and g._vaihe_t < 1.35:
		await g.get_tree().process_frame
	await _kuva(valissa, "keppi_0")
	g.pohjassa = true
	var seuraava := 0.35
	while is_instance_valid(g) and not g._done and g.vaihe == g.KEPPI:
		if g._nosto > seuraava:
			await _kuva(valissa, "keppi_%d" % int(seuraava * 100.0))
			seuraava += 0.35
		await g.get_tree().process_frame
	if is_instance_valid(g):
		g.pohjassa = false
	return is_instance_valid(g) and g.vaihe == g.VALMIS


static func ovi(g: Node3D, valissa := Callable()) -> bool:
	g.set_meta("testi", true)
	var kuvattu := 0
	await odota(g, 0.7)
	await _kuva(valissa, "kiila_alku")
	while is_instance_valid(g) and not g._done and g.vaihe == g.KIILA:
		if g._lyo < 0.0 and g._voima < 0.0 and g._suora_t <= 0.0 and g._katse_t >= 1.0 and g._esiin > 0.95:
			var k: float = g.kallistus(g.syvyys)
			if k < -g.SUORASSA:
				g._alt_action()
				await odota(g, 0.3)
				continue
			var voima := 0.95 if k > 0.009 else 0.35
			g.pohjassa = true
			while is_instance_valid(g) and not g._done and g._voima < voima:
				await g.get_tree().process_frame
			if kuvattu == 0:
				await _kuva(valissa, "kiila_nosto")
			g.pohjassa = false
			while is_instance_valid(g) and not g._done and g._lyo < 1.0:
				await g.get_tree().process_frame
			kuvattu += 1
			if kuvattu in [1, 5]:
				await _kuva(valissa, "kiila_isku%d" % kuvattu)
		await g.get_tree().process_frame
	await _kuva(valissa, "suorassa")
	var kuvat := {}
	while is_instance_valid(g) and not g._done and g.vaihe == g.RUUVIT:
		var i: int = g.ruuvi
		if g._katse_t < 1.0 or g._esiin < 0.95 or g._odota_irti:
			g.pohjassa = false
		elif g.kireys[i] >= 0.68:
			if not kuvat.has("k%d" % i):
				kuvat["k%d" % i] = true
				await _kuva(valissa, "ruuvi%d_kirea" % i)
			g.pohjassa = false
		elif g._phi <= g.VETO_LOPPU + 0.01:
			g.pohjassa = false
		elif g._phi >= g.VETO_ALKU - 0.01:
			if not kuvat.has("a%d" % i):
				kuvat["a%d" % i] = true
				await _kuva(valissa, "ruuvi%d_alku" % i)
			g.pohjassa = true
		await g.get_tree().process_frame
	if is_instance_valid(g):
		g.pohjassa = false
	while is_instance_valid(g) and not g._done and g.vaihe == g.KOKEILU:
		if g._sulje < 0.0 and g._esiin > 0.96:
			await odota(g, 0.4)
			await _kuva(valissa, "kokeilu")
			g._action()
		await g.get_tree().process_frame
	return is_instance_valid(g) and g.vaihe == g.VALMIS
