extends RefCounted
## Kiuaskivien vaihto (scripts/kiuas_game.gd) loppuun pelin omilla toiminnoilla: tähtäys kiveen tai paikkaan ja toimintanäppäin.
## Ei oikoteitä: tila muuttuu vain _action- ja _alt_action-kutsuista. Testikohtauksille (main.gd) ja läpipeluulle.

const Auto := preload("res://tools/testit/kivet_auto.gd")
const Kiuas := preload("res://scripts/kiuas.gd")


static func _tahtaa(g: Node3D, p: Vector3) -> void:
	Auto.katso(g, p)
	for k in 3:
		await g.get_tree().process_frame


## Rapautunut kivi paikasta k sankoon. false = kivi ei lähtenyt (sen päällä on kivi) tai peli ei palannut vapaaksi.
static func ota(g: Node3D, k: int) -> bool:
	if not await Auto.vaiheeseen(g, "vapaa"):
		return false
	var kohde: Array = g.kivet_kiukaassa().filter(func(kv: Dictionary) -> bool: return kv.paikka == k and kv.uusi < 0)
	if kohde.is_empty():
		return false
	await _tahtaa(g, kohde[0].p)
	g._action()
	await g.get_tree().process_frame
	if g.vaihe() == "vapaa":
		return false
	return await Auto.vaiheeseen(g, "vapaa", 8.0) and int(g.tila[k]) == Kiuas.TYHJA


## Uusi kivi numero u lauteelta käteen. false = ei tullut käteen (vanhoja kiviä on vielä kiukaassa).
static func nosta(g: Node3D, u: int) -> bool:
	if not await Auto.vaiheeseen(g, "vapaa"):
		return false
	var kohde: Array = g.kivet_penkilla().filter(func(kv: Dictionary) -> bool: return kv.uusi == u)
	if kohde.is_empty():
		return false
	await _tahtaa(g, kohde[0].p)
	g._action()
	await g.get_tree().process_frame
	if g.vaihe() == "vapaa":
		return false
	return await Auto.vaiheeseen(g, "kadessa")


## Kädessä oleva kivi paikkaan k. false = peli ei hyväksynyt paikkaa.
static func lado(g: Node3D, k: int) -> bool:
	await _tahtaa(g, g.paikan_kohta(k))
	g._action()
	await g.get_tree().process_frame
	if g.vaihe() == "kadessa":
		return false
	return await Auto.vaiheeseen(g, "vapaa", 8.0) and int(g.tila[k]) >= 0


## Koko vaihto: rapautuneet pois päältä alkaen, sitten uudet isot kiskoille ja pienet päälle. valissa(nimi) kutsutaan (ja odotetaan)
## kuvia varten. true = kiuas valmis.
static func pelaa(g: Node3D, valissa := Callable()) -> bool:
	for k: int in [5, 3, 4, 0, 1, 2]:
		if is_instance_valid(g) and not g._done and int(g.tila[k]) == Kiuas.VANHA:
			if not await ota(g, k):
				return false
			if valissa.is_valid():
				await valissa.call("pois_%d" % k)
	for k in Kiuas.PAIKKOJA:
		if not is_instance_valid(g) or g._done:
			break
		if int(g.tila[k]) != Kiuas.TYHJA:
			continue
		var sopivat: Array = g.kivet_penkilla().filter(func(kv: Dictionary) -> bool: return bool(kv.iso) == (k < Kiuas.ISOT_PAIKAT))
		if sopivat.is_empty() or not await nosta(g, sopivat[0].uusi):
			return false
		if valissa.is_valid():
			await valissa.call("kadessa_%d" % k)
		if not await lado(g, k):
			return false
		if valissa.is_valid():
			await valissa.call("ladottu_%d" % k)
	return is_instance_valid(g) and Kiuas.valmis(g.tila)
