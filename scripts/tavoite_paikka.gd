extends RefCounted
## Tarinan tavoitteen paikka kartalla: oranssi "!" kompassissa, tutkassa ja paperikartalla (docs/tarinan-ohjaus.md).
## hae antaa paikat kartan kehyksessä (kuten paper_map.gd _frame_to_world): "neittava" ja "vaala" = Vaalan kehys, "kajaani" =
## Kajaanin kehys. Kun kohde on toisella kartalla, paikka on matkan seuraava askel: mopo, kunnan raja tai asema.

const Mokki := preload("res://scripts/mokki.gd")
const Amis := preload("res://scripts/vaala_amis.gd")
const Raitti := preload("res://scripts/vaala_raitti.gd")

const KAISUAN_TYOT := {"m_niitto": "niitto", "m_karhous": "karhous", "m_paalaus": "paalaus", "m_latoon": "latoon",
	"m_paalikauppa": "paalikauppa"}


## vaihe = quests.gd tavoite_vaihe, kartta = missä pelaaja on. Tyhjä = ei paikkaa (rahan keruu, lopun aamu).
static func hae(game: Node, vaihe: String, kartta: String) -> Array:
	if kartta == "neittava" and game.arki != null:
		var a: Array = game.arki.merkit()  # ensimmäinen ilta ja hommapäivän lista
		if not a.is_empty():
			if game.arki.prologi():
				a = a.slice(0, 1)  # tavoiterivin askare ensin (arki.gd tavoite_rivit); tutka näyttää kaikki
			return a.map(func(m: Array) -> Vector2: return _piha(m[0]))
	if vaihe == "" or not kartta in ["neittava", "vaala", "kajaani"]:
		return []
	var k := kohde(game, vaihe)
	if k.is_empty():
		return []
	return k[1] if k[0] == kartta else _matkalla(game, kartta, k[0])


static func _piha(p: Vector3) -> Vector2:
	return Mokki.to_map2(Vector2(p.x, p.z))


static func _xz(p: Vector3) -> Array:
	return [] if p == Vector3.ZERO or p == Vector3.INF else [Vector2(p.x, p.z)]


## [kartta, [paikat]]. Vaalan ja Kajaanin paikat ovat tyhjiä, kunnes kartta on rakennettu (sinne matkalla riittää kartan nimi).
static func kohde(game: Node, vaihe: String) -> Array:
	var m = game.mokki
	var mt = game.mopo_trip
	if m == null or mt == null:
		return []
	var t = game.quests.tarina
	var santtu: Array = ["neittava", [_piha(m.santtu.position)] if m.santtu != null and m.santtu.visible else []]
	if KAISUAN_TYOT.has(vaihe):
		return ["neittava", [_piha(m.kaisua.tavoite_paikka(KAISUAN_TYOT[vaihe]))] if m.kaisua != null and m.kaisua.site != null else []]
	match vaihe:
		"puhu:santtu", "santtu", "esittely", "t_alku", "avaimet":
			return santtu
		"halko":  # ensimmäisen illan askareet myös, kun ne jäivät tekemättä (illalla paikat antaa arki.gd)
			return ["neittava", [_piha(Mokki.NUOTIO_LOCAL if game._carry == "halot" else Mokki.HALKO_LOCAL)]]
		"kahvi":
			return santtu if game._carry == "kahvi" else ["neittava", [_piha(Mokki.DOOR_LOCAL)]]
		"kalja":
			return ["neittava", [_piha(Mokki.GUEST_LOCAL)]]
		"yo":
			return ["neittava", [_piha(Mokki.DOOR_LOCAL)]]
		"sauna", "loylyt":
			return ["neittava", [_piha(Mokki.SAUNA_LOCAL)]]
		"m_kaisua", "t_vanteet", "t_kuljetus":
			return ["neittava", [_piha(m.kaisua.site.isanta[0])] if m.kaisua != null and m.kaisua.site != null else []]
		"t_terva":
			return ["neittava", [_piha(Mokki.TERVA_LOCAL)]]
		"t_laudat":
			return ["neittava", [_piha(Mokki.PUU_SAW_LOCAL)]]
		"t_korjaus", "t_loylyt":
			return ["neittava", _xz(mt.neittava.barrel_door)]
	if vaihe.begins_with("k7_") or vaihe.begins_with("m8_"):
		return _kajaani(game, vaihe)
	var h = game.rikos_osa("helena")
	var ka = game.rikos_osa("kamppa")
	if vaihe == "h_paapeli" and h.kyydissa_kohde("paapeli"):
		return santtu
	if vaihe == "k_avain" and mt.alue == "neittava" and t.arvo("luottamus") >= ka.SUOSITUS_RAJA:
		return santtu  # Santtu suosittelee Kiertotien asuntoa; muuten ensimmäinen vapaa huone on Gasthausissa
	if not mt.vaala_valmis():
		return ["vaala", []]
	var vl = mt.vaala
	var p: Array = []
	match vaihe:
		"siitari", "puhu:siitari", "h_duetto", "h_lupaus", "h_paapeli":
			p = _xz(vl.siitari_door)
		"h_valssi":
			p = _xz(vl.lava_door if h.kyydissa_kohde("lava") else vl.siitari_door)
		"lava":
			p = _xz(vl.lava_door)
		"kiihdytys", "puhu:nuoret":
			p = _xz(vl._zabuki)
		"v_tyokkari":
			p = _xz(vl.door_pos("tyokkari"))
		"v_helena", "h_laituri":
			if vaihe == "h_laituri" and h.kyydissa:
				p = _xz(vl.uitto_door)
			elif vaihe == "h_laituri" and h.pyynto_day == game.day and not h.kylmat():
				p = _xz(vl.kmarket_door)
			else:
				var l: Array = h.paikka(vl)
				p = [] if l.is_empty() else _xz(l[0])
		"v_talbot":
			p = [Amis.PIHA]
		"v_turnajaiset":
			p = [game.rikos_osa("turnajaiset")._kentat.get("vaala", {}).get("c", vl._tori_c)]
		"k_avain":
			p = [Raitti.gasthaus_xz()]
		"k_muutto", "k_kajaani":
			p = _xz(vl.door_pos(ka.ovi()))
	return ["vaala", p]


static func _kajaani(game: Node, vaihe: String) -> Array:
	var k = game.kajaani
	if vaihe in ["m8_raha", "m8_aamu"]:
		return []  # rahaa saa mistä vain, ja aamu tulee nukkumalla
	if k == null or not k.built:
		return ["kajaani", []]
	var t = game.quests.tarina
	var h = game.rikos_osa("helena")
	var tehdas = game.rikos_osa("paperitehdas")
	var spot := func(id: String) -> Array: return _xz(k.spots[id][0]) if k.spots.has(id) else []
	var p: Array = []
	match vaihe:
		"k7_toimeentulo":  # tehdas ja koju, joiden väliltä pelaaja valitsee
			if not t.lippu("tehdas_palkattu") and tehdas.suositukset().size() >= tehdas.SUOSITUKSIA:
				p += spot.call("taneli")  # Tero puhuu työnjohtajalle
			else:
				p.append(tehdas.portti_xz())
			if t.lippu("serkku_vinkki") or t.lippu("serkku_tavattu"):
				p += _xz(game.rikos_osa("koju")._koju_tf().origin)
		"k7_asunto":
			if h.linna_kutsuttu():
				p += spot.call("linna")
			elif h.kajaanissa() and not t.lippu("helena_ilmoitus"):
				p += spot.call("taneli")
			if p.is_empty() or h.toimeentulo():
				p += spot.call("valjus")
		"m8_muutto":
			p += spot.call("muutto_ovi")
	return ["kajaani", p]


## Toiselle kartalle: Kajaaniin junalla Vaalan asemalta, kunnan rajan yli mopolla. Jalan ensin mopon luo.
static func _matkalla(game: Node, kartta: String, minne: String) -> Array:
	var mt = game.mopo_trip
	if kartta == "kajaani":
		return _xz(game.kajaani.platform_board) if game.kajaani != null else []
	if kartta == "vaala" and minne == "kajaani":
		return _xz(mt.vaala.station_door)
	if not game._mopo_auki():
		return []
	var parkissa: Node3D = game.mokki.mopo_parked
	if game.player == game.walker_out and parkissa != null and parkissa.visible:
		return [_piha(game.mokki.to_local(parkissa.global_position))]
	if mt.on_foot != null and is_instance_valid(mt.on_foot) and mt.mopo != null and not mt.mopo_toisella:
		return _xz(mt.world.to_local(mt.mopo.global_position))
	return [mt.raja_point()]
