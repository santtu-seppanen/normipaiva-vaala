extends RefCounted
## Laiturin tai lauteiden korjauspeli (scripts/laituri_game.gd ja sen perilliset) loppuun pelin omilla toiminnoilla:
## tähtäys lautaan, vääntö, uusi lauta ja naulat (napautus pystyyn, sitten täydet iskut, vino naula irti). Ei oikoteitä:
## tila muuttuu vain _action- ja _alt_action-kutsuista. Testikohtauksille (main.gd) ja läpipeluulle.

const LaituriGame := preload("res://scripts/laituri_game.gd")


## Pelin aikaa s sekuntia.
static func odota(g: Node3D, s: float) -> void:
	var t0: float = g._t
	while is_instance_valid(g) and g._t - t0 < s:
		await g.get_tree().process_frame


## Katse kohtaan p (pelin kehyksessä).
static func katso(g: Node3D, p: Vector3) -> void:
	var a: Vector2 = g._aim_to(p)
	g._yaw = a.x
	g._pitch = a.y
	g._katse = Vector3.INF
	g._hiiri_t = 0.0


## Yksi isku: nappi pohjassa s sekuntia, sitten irti ja odotus, että vasara on taas koholla.
static func lyo(g: Node3D, s: float) -> void:
	g.sim_press = true
	g._action()
	await odota(g, s)
	g.sim_press = false
	for i in 2:
		await g.get_tree().process_frame
	while is_instance_valid(g) and g._swing_t >= 0.0:
		await g.get_tree().process_frame


## Kaikki keskeneräiset laudat valmiiksi. valissa(i) kutsutaan (ja odotetaan), kun laudan i tila vaihtuu (kuvia varten).
## Palauttaa iskujen määrän; -1, jos peli ei valmistunut.
static func pelaa(g: Node3D, valissa := Callable()) -> int:
	var n := 0
	var guard := 0
	var edellinen := ""
	while is_instance_valid(g) and not g.all_done and guard < 240:
		guard += 1
		var a: Array = g._aim()
		var i: int = a[1]
		if i < 0 or g.state[i].s == "valmis":
			for j in g.state.size():
				if g.state[j].s != "valmis":
					katso(g, Vector3(0.2, 0.03, j * g.jako))
					break
			for k in 3:
				await g.get_tree().process_frame
			continue
		var nyt := "%d %s" % [i, g.state[i].s]
		if nyt != edellinen and valissa.is_valid():
			edellinen = nyt
			await odota(g, 0.5)
			await valissa.call(i)
		match g.state[i].s:
			"laho", "tyhja":
				g._action()
				await odota(g, 0.3)
			"uusi":
				await odota(g, 0.55)
				var kn: Array = g._kohde_naula(g._aim())
				if kn.is_empty():
					continue
				if g.state[kn[0]].bent[kn[1]]:  # humalassa tähtäin heiluu: vino naula irti ja uusi yritys
					g._alt_action()
					await odota(g, 0.4)
					continue
				await lyo(g, 0.02 if g.state[kn[0]].nails[kn[1]] < LaituriGame.PIDOSSA else 0.6)
				n += 1
	return n if is_instance_valid(g) and g.all_done else -1
