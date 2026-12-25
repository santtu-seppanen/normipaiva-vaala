extends RefCounted
## Kiuaskivien keruu (scripts/kivet_game.gd) loppuun pelin omilla toiminnoilla: tähtäys kiveen, nosto käteen, hyvä sankoon ja
## kelvoton järveen. Ei oikoteitä: tila muuttuu vain _action- ja _alt_action-kutsuista. Testikohtauksille (main.gd) ja läpipeluulle.


## Pelin aikaa s sekuntia.
static func odota(g: Node3D, s: float) -> void:
	var t0: float = g._t
	while is_instance_valid(g) and not g._done and g._t - t0 < s:
		await g.get_tree().process_frame


## Katse kohtaan p (pelin kehyksessä).
static func katso(g: Node3D, p: Vector3) -> void:
	var a: Vector2 = g._aim_to(p)
	g._yaw = a.x
	g._pitch = a.y
	if "_seurattu" in g:
		g._seurattu = Vector2.ZERO  # pelaaja otti katseen: pelin oma vilkaisu ei enää palauta sitä


## Odottaa, kunnes peli on vaiheessa nimi (enintään raja sekuntia pelin aikaa). false = ei päästy.
static func vaiheeseen(g: Node3D, nimi: String, raja := 6.0) -> bool:
	var t0: float = g._t
	# "vapaa" = myös katse on palannut pelaajalle (heiton jälkeen se seuraa kiveä järvelle ja palaa).
	while is_instance_valid(g) and not g._done and (g.vaihe() != nimi or (nimi == "vapaa" and g.has_method("katse_vapaa") and not g.katse_vapaa())):
		if g._t - t0 > raja:
			return false
		await g.get_tree().process_frame
	return is_instance_valid(g) and not g._done


## Maassa oleva kivi i käteen: tähtäys ja nosto. false = kivi ei tullut käteen.
static func nosta(g: Node3D, i: int) -> bool:
	if not await vaiheeseen(g, "vapaa"):
		return false
	var kohde: Array = g.kivet_maassa().filter(func(k: Dictionary) -> bool: return k.i == i)
	if kohde.is_empty():
		return false
	katso(g, kohde[0].p)
	for k in 3:
		await g.get_tree().process_frame
	g._action()
	return await vaiheeseen(g, "kadessa") and g.kadessa().get("i", -1) == i


## Koko keruu: tarvittavat hyvät kivet sankoon, ja joka toisella kerralla yksi kelvoton järveen (jos niitä on). valissa(nimi)
## kutsutaan (ja odotetaan) kuvia varten. Palauttaa nostettujen kivien määrän; -1, jos peli ei valmistunut.
static func pelaa(g: Node3D, valissa := Callable()) -> int:
	var n := 0
	while is_instance_valid(g) and not g._done and g._loppu < 0.0 and n < 40:
		if not await vaiheeseen(g, "vapaa"):
			break
		if g._loppu >= 0.0:
			break
		var maassa: Array = g.kivet_maassa()
		var hyvat: Array = maassa.filter(func(k: Dictionary) -> bool:
			return k.laji == "hyva" and (g.isot if k.iso else g.pienet) < g.TARVE)
		var huonot: Array = maassa.filter(func(k: Dictionary) -> bool: return k.laji != "hyva")
		var pois: bool = n % 3 == 1 and not huonot.is_empty()
		var k: Dictionary = huonot[0] if pois else (hyvat[0] if not hyvat.is_empty() else {})
		if k.is_empty():
			await odota(g, 0.5)  # uusi kivi vierii kasasta
			n += 1
			continue
		if not await nosta(g, k.i):
			n += 1
			continue
		if valissa.is_valid():
			await valissa.call("kadessa_%s" % k.laji)
		if pois:
			g._alt_action()
		else:
			g._action()
		n += 1
		await g.get_tree().process_frame
	if not is_instance_valid(g):
		return n
	return n if g._loppu >= 0.0 or g._done else -1
