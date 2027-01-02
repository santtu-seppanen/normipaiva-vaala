extends "res://scripts/rikos/osa.gd"
## Pappa-Tunturi-turnajaiset (#105): joka kartallisella paikkakunnalla on turnajaiskenttä, airut ja oma sankkopääritari.
## Mitä isompi paikkakunta, sitä tarkempi ja nopeampi vastustaja. Itse ottelu on scripts/turnajaiset_game.gd.
## Uusi paikkakunta = yksi rivi PAIKAT-listaan (kartta, kentän ankkuri ja vastustaja) ja ankkurin haku _ankkuri():ssa;
## kenttä etsii itse vapaan tasaisen kaistan ankkurin läheltä (_etsi). Paikat ilman karttaa (Kuhmo, Sotkamo, Kalajoki)
## lisätään, kun niillä on kartta.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Peli := preload("res://scripts/turnajaiset_game.gd")

## Järjestys = vaikeus (pienin paikka ensin). v m/s, sigma = tähtäysvirhe m, p_sankko = tähtää sankkoon, vaisto = heilunta m.
const PAIKAT := [
	{"id": "neittava", "nimi": "Neittävä", "missa": "Neittävän pellolla", "raha": 5.0, "maine": 1.0,
		"opp": {"nimi": "Sankko-Sakke", "hattu": "sankko_puuilo", "vari": Color(0.2, 0.45, 0.25), "v": 7.4, "sigma": 0.31, "p_sankko": 0.4, "vaisto": 0.04,
			"look": {"shirt": Color(0.25, 0.4, 0.25), "pants": Color(0.25, 0.3, 0.42), "jeans": true, "shoe": "tyokenka", "hair": "Hair_Buzzed",
				"hair_color": Color(0.45, 0.3, 0.15), "height": 1.74, "bulk": 0.5}},
		"airut": {"shirt": Color(0.55, 0.2, 0.2), "pants": Color(0.2, 0.2, 0.22), "shoe": "tyokenka", "hair": "Hair_Buzzed", "iakas": true, "hair_color": Color(0.7, 0.7, 0.7),
			"height": 1.72, "bulk": 0.9, "glasses": true}},
	{"id": "vaala", "nimi": "Vaala", "missa": "Vaalan torilla", "raha": 10.0, "maine": 2.0,
		"opp": {"nimi": "Tokmannin Tane", "hattu": "sankko_tokmanni", "vari": Color(0.1, 0.12, 0.14), "v": 8.6, "sigma": 0.15, "p_sankko": 0.65, "vaisto": 0.11,
			"look": {"shirt": Color(0.12, 0.12, 0.14), "pants": Color(0.12, 0.12, 0.14), "shoe": "lenkkari", "shoes": Color(0.9, 0.9, 0.9), "hair": "Hair_Long",
				"hair_color": Color(0.15, 0.1, 0.08), "height": 1.8, "bulk": -0.5, "tracksuit": {"a": Color(0.12, 0.12, 0.14), "b": Color(0.8, 0.1, 0.1)}}},
		"airut": {"model": "female", "shirt": Color(0.9, 0.8, 0.3), "pants": Color(0.3, 0.35, 0.5), "jeans": true, "shoe": "lenkkari", "hair": "Hair_Long",
			"hair_color": Color(0.6, 0.35, 0.2), "height": 1.66, "bulk": 0.2}},
	{"id": "kajaani", "nimi": "Kajaani", "missa": "Kajaanin liikuntapuiston kentällä", "raha": 25.0, "maine": 3.0,
		"opp": {"nimi": "Sir Seppo Sankkopää", "hattu": "sankko_puuilo", "vari": Color(0.85, 0.72, 0.08), "v": 9.8, "sigma": 0.10, "p_sankko": 0.8, "vaisto": 0.18,
			"look": {"shirt": Color(0.75, 0.75, 0.78), "pants": Color(0.2, 0.2, 0.24), "shoe": "tyokenka", "hair": "Hair_Long", "hair_color": Color(0.75, 0.6, 0.3),
				"height": 1.86, "bulk": 0.2, "shoulders": 0.5}},
		"airut": {"shirt": Color(0.2, 0.3, 0.55), "pants": Color(0.75, 0.72, 0.65), "shoe": "lenkkari", "hair": "Hair_Buzzed", "hair_color": Color(0.25, 0.18, 0.1),
			"height": 1.82, "bulk": -0.2}},
]
const KAISUA_PELLOT := ["1074444652", "1074444653", "1074444678", "1074444679"]  # Kaisuan tilan viljelypellot (maatila_paikka.gd): ei kenttää niille
const GOLF_PELLOT := ["1074850766", "1074850767"]  # Neittävä Golf (golf_rata.gd NEITTAVA)
## Kenttien valmiit paikat (hakujen _etsi ja _etsi_pelto tulokset): [keskipiste, kierto] kartan kehyksessä.
const VALMIIT := {
	"neittava": [Vector2(-515.3122, 118.4968), -1.354384],
	"vaala": [Vector2(8199.9219, -6070.1606), 1.832596],
}
const AUKI := Vector2(12.0, 22.0)  # kellonajat (h)
const AIRUT_AT := Vector3(-5.6, 0, -9.0)  # kentän kehyksessä: kyltin vieressä radan sivussa

var voitot := {}  # paikan id -> päivä (ensimmäinen voitto)
var ottelut := {}  # paikan id -> otteluiden määrä
var voitto_tanaan := {}  # paikan id -> päivä, jona viimeksi voitettu (yksi voitto päivässä)

var _kentat := {}  # paikan id -> {root, world, airut, c, yaw}
var _peli: Node3D
var _nyt := ""
var _lahella := ""  # paikka, jonka airutin kanssa puhutaan
var _tapa := ""  # miten pelaaja pysäytettiin: "mokki" (kävelyalue), "matka" (mopomatka) tai "kajaani"
var _tila0 := "ulkona"


func _init() -> void:
	talkers = ["airut"]


func kaynnissa() -> bool:
	return _peli != null and is_instance_valid(_peli)


static func paikka(id: String) -> Dictionary:
	for p: Dictionary in PAIKAT:
		if p.id == id:
			return p
	return {}


## Kentän ankkuri kartan kehyksessä: tästä läheltä etsitään vapaa kaista.
func _ankkuri(id: String, world: Node3D) -> Vector2:
	match id:
		"neittava":
			return Mokki.to_map2(Vector2.ZERO)  # varalla: kenttä etsitään pelloilta (_etsi_pelto)
		"vaala":
			return world._tori_c
		"kajaani":
			return world.LP_C
	return Vector2.ZERO


# --- Kentän paikka ja rakennus -------------------------------------------------------------------------------------------

## Vapaa, tasainen kaista (pituus Peli.L + 2, leveys 11 m) ankkurin läheltä: [keskipiste, kierto] tai [] jos ei löydy.
## Korkeusero enintään 0,7 m, ei vettä, eikä törmäyskappaleita (talot, autot, puut, kojut) 0,45 ja 1,4 m:n korkeudella.
const HAKU_R := [0.0, 8.0, 16.0, 24.0, 34.0, 46.0, 60.0, 80.0]  # hakurenkaat ankkurista (m)


func _etsi(world: Node3D, anchor: Vector2, ohi: Array) -> Array:
	var tila: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	for r: float in HAKU_R:
		for ai in (1 if r == 0.0 else 10):
			var c := anchor + Vector2.from_angle(ai * TAU / 10.0) * r
			for yi in 24:  # täysi kierros: kyltti ja airut ovat radan toisella sivulla
				var yaw := yi * PI / 12.0
				if _vapaa(world, tila, c, yaw, ohi):
					return [c, yaw]
	return []


## Neittävä: kenttä pellolle (OSM:n pellot, mokki.gd map_data), ei Kaisuan tilan viljelypelloille, mökin kävelyalueen
## sisään ja mahdollisimman lähelle mökkiä. Palauttaa [keskipiste, kierto] karttakehyksessä tai [].
func _etsi_pelto(world: Node3D, ohi: Array) -> Array:
	var tila: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var data: Dictionary = Mokki.map_data()
	var half := Peli.L / 2.0 + 1.0
	var ehdokkaat: Array = []
	for i in data.fields.size():
		if str(data.field_ids[i]) in KAISUA_PELLOT or str(data.field_ids[i]) in GOLF_PELLOT:
			continue
		var bb: Rect2 = data.field_bbox[i]
		var poly: PackedVector2Array = data.fields[i]
		var x := bb.position.x + 6.0
		while x < bb.end.x:
			var z := bb.position.y + 6.0
			while z < bb.end.y:
				var c := Vector2(x, z)
				if Geometry2D.is_point_in_polygon(c, poly):
					ehdokkaat.append([c.length(), c, poly])
				z += 8.0
			x += 8.0
	ehdokkaat.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for e: Array in ehdokkaat:
		var c: Vector2 = e[1]
		var poly: PackedVector2Array = e[2]
		for yi in 24:
			var dir := Vector2.from_angle(yi * PI / 12.0)
			var side := dir.orthogonal()
			var ok := true
			for u: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
				for v: float in [-8.0, 0.0, 8.0]:
					var q := c + dir * u * half + side * v
					if not Geometry2D.is_point_in_polygon(q, poly) or Mokki.zone_sd(Mokki.to_map2(q)) > -4.0:
						ok = false
						break
				if not ok:
					break
			if not ok:
				continue
			var cm := Mokki.to_map2(c)
			var dm := Mokki.to_map2(c + dir) - cm
			var yaw := atan2(dm.x, dm.y)
			if _vapaa(world, tila, cm, yaw, ohi):
				return [cm, yaw]
	return []


func _vapaa(world: Node3D, tila: PhysicsDirectSpaceState3D, c: Vector2, yaw: float, ohi: Array) -> bool:
	var xf := Transform3D(Basis(Vector3.UP, yaw), Vector3(c.x, 0, c.y))
	var half := Peli.L / 2.0 + 1.0
	var lo := INF
	var hi := -INF
	for x: float in [-5.5, -2.5, 0.0, 2.5, 5.5]:
		var z := -half
		while z <= half:
			var p := xf * Vector3(x, 0, z)
			if world.has_method("wet") and world.wet(p.x, p.z):
				return false
			var y: float = world.h(p.x, p.z)
			lo = minf(lo, y)
			hi = maxf(hi, y)
			if hi - lo > 0.7:
				return false
			z += 3.0
	var rays: Array = []
	for x: float in [-5.5, -3.8, -2.0, -0.65, 0.65, 2.0, 3.8, 5.5]:
		rays.append([Vector3(x, 0, -half), Vector3(x, 0, half)])
	for x: float in [-7.0, -8.5]:  # kyltin ja airuen alue
		rays.append([Vector3(x, 0, -13.0), Vector3(x, 0, 1.0)])
	rays.append([Vector3(-9.0, 0, -6.0), Vector3(-5.5, 0, -6.0)])
	var z2 := -half
	while z2 <= half:
		rays.append([Vector3(-5.5, 0, z2), Vector3(5.5, 0, z2)])
		z2 += 4.0
	for ry: Array in rays:
		for hy: float in [0.45, 1.4]:
			var a := xf * (ry[0] as Vector3)
			var b := xf * (ry[1] as Vector3)
			a.y = hi + hy
			b.y = hi + hy
			var q := PhysicsRayQueryParameters3D.create(world.to_global(a), world.to_global(b))
			q.exclude = ohi
			if not tila.intersect_ray(q).is_empty():
				return false
	# Ei kadun, pyörätien eikä polun päälle (V-155: Vaalan kenttä katkaisi torin pyörätien, mopo jumittui aitaan).
	# Viimeisenä, koska haku käy kaikki sivutiet läpi: tänne asti pääsee vain muutama ehdokas.
	# Ei kuvien mukaan tehdyille liikepihoille (Tekstiili, Kaleva, matkustajakoti): ne ovat kauppojen parkkeja.
	if world.has_method("oma_piha"):
		for x: float in [-5.5, 0.0, 5.5]:
			for zf: float in [-1.0, 0.0, 1.0]:
				var p4 := xf * Vector3(x, 0, zf * half)
				if world.oma_piha(Vector2(p4.x, p4.z)):
					return false
	if world.has_method("_near_side_road"):
		for x: float in [-5.5, -2.75, 0.0, 2.75, 5.5]:
			var z3 := -half
			while z3 <= half:
				var p3 := xf * Vector3(x, 0, z3)
				if world._near_side_road(Vector2(p3.x, p3.z), 2.5):
					return false
				z3 += 2.5
	return true


## Haun tulos valmiina (VALMIIT), jos kaista on yhä vapaa: kartat eivät muutu pelin aikana, ja haku jumitti Vaalaan saapumisen
## 10 s ja aloituksen 0,8 s (V-630). Tyhjä = kartta on muuttunut: haetaan kuten ennen ja päivitetään taulukko (testi
## turnajaiset ja --diag-tuloste "VALMIS PAIKKA EI KELPAA").
func _valmis(id: String, world: Node3D, ohi: Array) -> Array:
	if not VALMIIT.has(id):
		return []
	var v: Array = VALMIIT[id]
	if _vapaa(world, world.get_world_3d().direct_space_state, v[0], v[1], ohi):
		return v.duplicate()
	if B.diag():
		print("TURNAJAISET kenttä %s: VALMIS PAIKKA EI KELPAA, haetaan uusi" % id)
	return []


## haettu: esirakenna-haun tulos ([keskipiste, kierto] tai []), muuten haetaan nyt.
func _rakenna(id: String, world: Node3D, ohi: Array, haettu = null) -> void:
	var p := paikka(id)
	var anchor := _ankkuri(id, world)
	var loyto: Array = haettu if haettu is Array else _valmis(id, world, ohi)
	if loyto.is_empty() and not haettu is Array:
		loyto = _etsi_pelto(world, ohi) if id == "neittava" else _etsi(world, anchor, ohi)
	var loytyi := not loyto.is_empty()
	if not loytyi:
		loyto = [anchor, 0.0]
	var c: Vector2 = loyto[0]
	var yaw: float = loyto[1]
	var root := Node3D.new()
	root.name = "Turnajaiset_" + id
	world.add_child(root)
	# Pinta (asfaltti, nurmimatto) voi olla maaston korkeusmallin yllä: nosto mitataan säteellä kentän keskeltä.
	var h0: float = world.h(c.x, c.y)
	var q0 := PhysicsRayQueryParameters3D.create(world.to_global(Vector3(c.x, h0 + 3.0, c.y)), world.to_global(Vector3(c.x, h0 - 1.0, c.y)))
	q0.exclude = ohi
	var osuma: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(q0)
	var nosto := 0.0
	if not osuma.is_empty():
		nosto = clampf(world.to_local(osuma.position).y - h0, 0.0, 0.5)
	if id == "kajaani":
		nosto = maxf(nosto, 0.08)  # Kajaanin pintaverkot (asfaltti, kentän nurmi) ovat 7–10 cm korkeusmallin yllä (getaway.gd PINTA)
	root.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(c.x, h0 + nosto, c.y))
	var gy := func(x: float, z: float) -> float:
		var q := root.transform * Vector3(x, 0, z)
		return float(world.h(q.x, q.z)) + nosto - root.position.y
	Peli.rakenna_kentta(root, gy, p.nimi)
	var airut := Looks.make(root, p.airut)
	airut.position = Vector3(AIRUT_AT.x, float(gy.call(AIRUT_AT.x, AIRUT_AT.z)) + 0.05, AIRUT_AT.z)  # nurmen ja asfaltin reunaverkot ovat korkeusmallin yllä
	airut.rotation.y = B.yaw_to(Vector3(-1, 0, 0.4))  # kasvot radalta poispäin tulijaa kohti
	airut.play("Idle", 0.0)
	Looks.Hatut.add(airut, "ritari12")  # airuella 12-päkin ritarikypärä
	_kentat[id] = {"root": root, "world": world, "airut": airut, "c": c, "yaw": yaw, "loytyi": loytyi, "nosto": nosto}
	if B.diag():
		print("TURNAJAISET kenttä %s: keskipiste (%.0f, %.0f), kierto %.0f°, ankkurista %.0f m%s" % [id, c.x, c.y, rad_to_deg(yaw),
			c.distance_to(anchor), "" if loytyi else " (VAPAATA KAISTAA EI LÖYTYNYT)"], ", pinnan nosto %.2f m, tarkka [Vector2(%.4f, %.4f), %.6f]" % [nosto, c.x, c.y, yaw])


func _kentta(id: String, world: Node3D, ohi: Array) -> Dictionary:
	var k: Dictionary = _kentat.get(id, {})
	if k.is_empty() or not is_instance_valid(k.root) or k.world != world:
		_rakenna(id, world, ohi)
		k = _kentat[id]
	return k


## Kenttä valmiiksi vaiheittain (korutiini) ennen ensimmäistä tickiä. Tallennuksen jatko kutsuu tätä latauksen aikana
## (main.gd _jatko_turnajaiset): Vaalassa haku käy läpi satoja ehdokkaita, ja yhdellä kertaa se jumittaa ruudun noin
## 12 s. step_cb(teksti, osuus) odottaa ruudunpäivityksen noin 0,1 s:n työn välein. Neittävän peltohaku jää tickille.
func esirakenna(id: String, world: Node3D, ohi: Array, step_cb: Callable) -> void:
	var k: Dictionary = _kentat.get(id, {})
	if id == "neittava" or paikka(id).is_empty() or (not k.is_empty() and is_instance_valid(k.root) and k.world == world):
		return
	var loyto: Array = _valmis(id, world, ohi)
	if loyto.is_empty():
		loyto = await _etsi_vaiheittain(world, _ankkuri(id, world), ohi, step_cb)
	if not is_instance_valid(world):
		return
	k = _kentat.get(id, {})
	if k.is_empty() or not is_instance_valid(k.root) or k.world != world:  # tick ei rakentanut sitä välissä
		_rakenna(id, world, ohi, loyto)
		_kentat[id].vaiheittain = true  # tallennus_jatko-testi: rakennettu latauksen aikana


## Kuten _etsi, mutta ruutu välissä (step_cb) noin 0,1 s:n työn välein.
func _etsi_vaiheittain(world: Node3D, anchor: Vector2, ohi: Array, step_cb: Callable) -> Array:
	var t := Time.get_ticks_msec()
	for ri in HAKU_R.size():
		var r: float = HAKU_R[ri]
		for ai in (1 if r == 0.0 else 10):
			var c := anchor + Vector2.from_angle(ai * TAU / 10.0) * r
			for yi in 24:
				if Time.get_ticks_msec() - t > 100:
					await step_cb.call("Turnajaiskenttä", float(ri) / HAKU_R.size())
					if not is_instance_valid(world):
						return []
					t = Time.get_ticks_msec()
				var yaw := yi * PI / 12.0
				if _vapaa(world, world.get_world_3d().direct_space_state, c, yaw, ohi):
					return [c, yaw]
	return []


# --- Tikit -----------------------------------------------------------------------------------------------------------

func tick(_e: bool) -> void:
	var mt: Node = game.mopo_trip
	if mt == null or not mt.active or kaynnissa():
		return
	var id: String = mt.alue
	if paikka(id).is_empty():
		return
	var world: Node3D = mt.world_node(id)
	if world == null or not world.get("built"):
		return
	var ohi: Array = [(mt.mopo as CollisionObject3D).get_rid()]
	if mt.on_foot != null:
		ohi.append((mt.on_foot as CollisionObject3D).get_rid())
	var k := _kentta(id, world, ohi)
	if game._talk_box.is_open() or game._hint.text != "":
		return
	var walk: Node3D = mt.on_foot if mt.on_foot != null else mt.mopo
	_vihje(id, k, world.to_local(walk.global_position), mt.on_foot != null)


## Mökin kävelyalueella (tila "ulkona", ei mopomatkaa) main.gd _outside_logic kutsuu tätä: Neittävän kenttä on mökin
## alueella, jossa osien tick ei pyöri. true = airut on vieressä (puhevihje näkyy, mökin muut vihjeet ohitetaan).
func tick_mokki() -> bool:
	var mt: Node = game.mopo_trip
	if kaynnissa():
		return true
	if mt == null or mt.neittava == null or not mt.neittava.built or game.walker_out == null:
		return false
	var world: Node3D = mt.neittava
	var ohi: Array = [(game.walker_out as CollisionObject3D).get_rid()]
	if mt.mopo != null:
		ohi.append((mt.mopo as CollisionObject3D).get_rid())
	var k := _kentta("neittava", world, ohi)
	if game._talk_box.is_open():
		return false
	var pl: Node3D = game.player
	var airut: Node3D = k.airut
	var d := world.to_local(pl.global_position) - (k.root as Node3D).transform * airut.position
	if Vector2(d.x, d.z).length() >= 2.8:
		return false
	_lahella = "neittava"
	game._talk_hint("airut", airut, pl == game.walker_out)
	return true


func tick_kajaani(_e: bool) -> void:
	var k: Node3D = game.kajaani
	if k == null or not k.built or kaynnissa():
		return
	var ohi: Array = [(k.walker as CollisionObject3D).get_rid()]
	if k.mopo != null:
		ohi.append((k.mopo as CollisionObject3D).get_rid())
	var kt := _kentta("kajaani", k, ohi)
	if game._talk_box.is_open() or game._hint.text != "":
		return
	_vihje("kajaani", kt, k.mopo.position if k.riding else k.walker.position, not k.riding)


func _vihje(id: String, k: Dictionary, wp: Vector3, jalan: bool) -> void:
	var airut: Node3D = k.airut
	var ap: Vector3 = (k.root as Node3D).transform * airut.position
	if Vector2(wp.x - ap.x, wp.z - ap.z).length() < 2.8:
		_lahella = id
		game._talk_hint("airut", airut, jalan)


# --- Puhe ------------------------------------------------------------------------------------------------------------

func _auki() -> bool:
	var h: float = game.clock_min / 60.0
	return h >= AUKI.x and h < AUKI.y


func _voitettu_tanaan(id: String) -> bool:
	return int(voitto_tanaan.get(id, -1)) == int(game.day)


func hello(who: String) -> String:
	if who != "airut":
		return ""
	var p := paikka(_lahella)
	if p.is_empty():
		return ""
	var o: Dictionary = p.opp
	if voitot.has(p.id):
		return "Kas, %s mestari! %s hioo sankkoaan vieläkin. Uusinta käy, mutta kunnia on jo jaettu." % [_gen(p.nimi), o.nimi]
	return "Tervetuloa Pappa-Tunturi-turnajaisiin! Sankko päähän, pömpelipeitsi käteen ja roskiksen kansi kilveksi. Vastassa %s. " % o.nimi + \
		"Kaksi voitettua ajoa ratkaisee, sankkoon osuma on kolme pistettä ja kilpeen yksi. Kamppeet saa lainaan."


static func _gen(nimi: String) -> String:
	return {"Neittävä": "Neittävän", "Vaala": "Vaalan", "Kajaani": "Kajaanin"}.get(nimi, nimi + "n")


func options(who: String, o: Array) -> void:
	if who != "airut" or paikka(_lahella).is_empty():
		return
	var p := paikka(_lahella)
	var ok := _auki() and not _voitettu_tanaan(p.id)
	var syy := "voitit jo tänään, uusinta huomenna" if _voitettu_tanaan(p.id) else "turnajaiset ajetaan klo %d–%d" % [int(AUKI.x), int(AUKI.y)]
	o.append(game._opt("turnajaiset_aja", "Aja turnajaiset: %s (lainasankko, ei maksa mitään)" % (p.opp as Dictionary).nimi, ok, syy, not voitot.has(p.id)))
	o.append(game._opt("turnajaiset_muut", "Missä muualla ajetaan?"))


func choose(id: String) -> bool:
	if not id.begins_with("turnajaiset_"):
		return false
	match id:
		"turnajaiset_aja":
			game._talk_box.close()
			_aloita(_lahella)
		"turnajaiset_muut":
			var rivit: Array = []
			for p: Dictionary in PAIKAT:
				rivit.append("%s (%s)%s" % [p.missa, (p.opp as Dictionary).nimi, ", voitettu" if voitot.has(p.id) else ""])
			game._talk_box.reply("Turnajaisia ajetaan joka kylässä, jossa on mopoja ja sankkoja: " + "; ".join(rivit) +
				". Mitä isompi paikka, sitä kovempi ritari.", game._talk_options())
	return true


# --- Ottelu ----------------------------------------------------------------------------------------------------------

func _aloita(id: String, bot := -1.0, pakota: Array = []) -> void:
	if kaynnissa() or not _kentat.has(id):
		return
	var k: Dictionary = _kentat[id]
	var world: Node3D = k.world
	var p := paikka(id)
	_nyt = id
	ottelut[id] = int(ottelut.get(id, 0)) + 1
	_tapa = "kajaani" if id == "kajaani" else ("matka" if game._in_vaala else "mokki")
	if _tapa == "kajaani":
		var kj: Node3D = game.kajaani
		kj.walker.controls_enabled = false
		kj.walker.set("speed", 0.0)
		kj.walker.visible = false
	elif _tapa == "mokki":
		_tila0 = game.state
		game.state = "mopokisa"
		game.walker_out.controls_enabled = false
		game.walker_out.speed = 0.0
		game.walker_out.visible = false
	else:
		var mt: Node = game.mopo_trip
		mt.stop()
		game._mopo_foot_inside()
		game.state = "mopokisa"
		game._mopo_label.visible = false
		game._compass.visible = false
	game._hud.visible = false
	(k.airut as Node3D).play("Idle_Talking", 0.3)
	_peli = Peli.new()
	_peli.opp = p.opp
	_peli.paikka = p.nimi
	# Pelaajalle lainataan se sankko, jota vastustajalla ei ole.
	_peli.my_hattu = "sankko_tokmanni" if (p.opp as Dictionary).hattu == "sankko_puuilo" else "sankko_puuilo"
	_peli.drunk = game.tilat.value("humala")
	_peli.bot = bot
	_peli.pakota = pakota
	var nosto: float = k.get("nosto", 0.0)
	_peli.ground = func(x: float, z: float) -> float: return float(world.h(x, z)) + nosto
	_peli.transform = (k.root as Node3D).transform
	_peli.finished.connect(_loppu)
	world.add_child(_peli)
	game.tilat.first("turnajaiset", 0.2)


func _loppu(tulos: Dictionary) -> void:
	var id := _nyt
	var p := paikka(id)
	var k: Dictionary = _kentat.get(id, {})
	if _peli != null and is_instance_valid(_peli):
		_peli.queue_free()
	_peli = null
	_nyt = ""
	if not k.is_empty() and is_instance_valid(k.airut):
		(k.airut as Node3D).play("Idle", 0.3)
	game._hud.visible = true
	if _tapa == "kajaani":
		var kj: Node3D = game.kajaani
		kj.walker.visible = true
		kj.walker.controls_enabled = true
		if kj.walker.has_method("activate_camera"):
			kj.walker.activate_camera()
	elif _tapa == "mokki":
		game.state = _tila0
		game.walker_out.visible = true
		game.walker_out.controls_enabled = true
		if game.walker_out.has_method("activate_camera"):
			game.walker_out.activate_camera()
	else:
		game.state = game._vaala_state
		game._mopo_label.visible = true
		game._compass.visible = true
		game._mopo_resume()
		game.mopo_trip._resume_frame = Engine.get_process_frames()
	game._talk_end_frame = Engine.get_process_frames()
	var o: Dictionary = p.opp
	if tulos.kesken:
		game._show_message("Jätit turnajaiset kesken. Airut: \"Sankko takaisin, ja tuu toiste.\"", 3.5)
		return
	var ajot: Vector2i = tulos.ajot
	if not tulos.won:
		game.tilat.add("moraali", -0.05)
		game._show_message("%s voitti turnajaiset (ajot %d–%d). Sankko ja peitsi takaisin airuelle. \"Uusinta käy vaikka heti.\"" % [o.nimi, ajot.x, ajot.y], 4.5)
		return
	voitto_tanaan[id] = game.day
	game.mielihyva = clampf(game.mielihyva + 4.0, 0.0, 100.0)
	if voitot.has(id):
		game._show_message("Voitit taas: %s kaatui (ajot %d–%d). Mielihyvä +4. Palkinto on jo jaettu." % [o.nimi, ajot.x, ajot.y], 4.0)
		return
	voitot[id] = game.day
	game.ansio(float(p.raha), "rehellinen")
	game.maine = clampf(game.maine + float(p.maine), 0.0, 100.0)
	game.tilat.first("turnaus_" + id, 0.4)
	var seur := ""
	for q: Dictionary in PAIKAT:
		if not voitot.has(q.id):
			seur = " Airut: \"Seuraavaksi %s. Siellä odottaa %s.\"" % [q.missa, (q.opp as Dictionary).nimi]
			break
	game._show_message("%s TURNAJAISTEN VOITTAJA! %s kaatui (ajot %d–%d). Palkinto %s mk, maine +%d, mielihyvä +4. Voitettu %d / %d.%s" % [
		_gen(p.nimi).to_upper(), o.nimi, ajot.x, ajot.y, game._eur(float(p.raha)), int(p.maine), voitot.size(), PAIKAT.size(), seur], 6.0)
	if voitot.size() >= PAIKAT.size():
		game._ending("turnajaiskuningas")
	game._save_game()


# --- Päiväkirja ja tallennus -----------------------------------------------------------------------------------------

func riskit() -> Dictionary:
	if ottelut.is_empty() and voitot.is_empty():
		return {}
	var rivit: Array = ["Turnajaisten voittaja %d / %d" % [voitot.size(), PAIKAT.size()]]
	for p: Dictionary in PAIKAT:
		rivit.append("%s, %s: %s" % [p.nimi, (p.opp as Dictionary).nimi, "voitettu" if voitot.has(p.id) else ("hävitty, uusinta odottaa" if ottelut.has(p.id) else "ajamatta")])
	return {"otsikko": "Pappa-Tunturi-turnajaiset", "rivit": rivit}


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("rikos_turnajaiset", "voitot", voitot)
	cfg.set_value("rikos_turnajaiset", "ottelut", ottelut)
	cfg.set_value("rikos_turnajaiset", "voitto_tanaan", voitto_tanaan)


func load_from(cfg: ConfigFile) -> void:
	voitot = _ints(cfg.get_value("rikos_turnajaiset", "voitot", {}))
	ottelut = _ints(cfg.get_value("rikos_turnajaiset", "ottelut", {}))
	voitto_tanaan = _ints(cfg.get_value("rikos_turnajaiset", "voitto_tanaan", {}))


# --- Testi (--scene=turnajaiset | turnajaiset_vaala | turnajaiset_kajaani) -----------------------------------------------

var _vikoja := 0


func _vika(t: String) -> void:
	_vikoja += 1
	print("TESTI VIKA turnajaiset: " + t)


func _tf(n: int) -> void:
	for i in n:
		await game.get_tree().process_frame


func _kuva(suffix: String) -> void:
	var path := "user://turnajaiset%s.png" % suffix
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			path = a.substr(7).replace(".png", "%s.png" % suffix)
	await game.get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").kuva(game, path)
	print("TURNAJAISET kuva " + path)


func _lahikuva(suffix: String, from: Vector3, at: Vector3, fov := 45.0) -> void:
	var prev: Camera3D = game.get_viewport().get_camera_3d()
	var cam := Camera3D.new()
	cam.far = 3000.0
	game.add_child(cam)
	cam.fov = fov
	cam.look_at_from_position(from, at, Vector3.UP if absf((at - from).normalized().y) < 0.95 else Vector3.FORWARD)
	cam.make_current()
	await _tf(4)
	await _kuva(suffix)
	cam.queue_free()
	if prev != null and is_instance_valid(prev):
		prev.make_current()


## Pelin kuva pysäytettynä (ruutu vastaa mitattua hetkeä).
func _pelikuva(suffix: String) -> void:
	_peli.set_process(false)
	await _tf(2)
	await _kuva(suffix)
	if kaynnissa():
		_peli.set_process(true)


func _odota(ehto: Callable, max_f := 1500) -> bool:
	var n := 0
	while n < max_f:
		if not kaynnissa():
			return false
		if ehto.call():
			return true
		await game.get_tree().process_frame
		n += 1
	return false


## K9: 400 ottelua per paikka vakiotaitoisella botilla; voittoprosentti laskee paikan koon mukana.
func _testi_tilasto() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 105
	var ed := 101.0
	var pros: Array = []
	for p: Dictionary in PAIKAT:
		var w := 0
		for i in 400:
			if Peli.simuloi(p.opp, 0.6, r):
				w += 1
		var pr := w / 4.0
		pros.append(pr)
		if pr >= ed:
			_vika("vaikeus ei nouse: %s %.0f %% (edellinen %.0f %%)" % [p.id, pr, ed])
		ed = pr
	print("TURNAJAISET K9 botin voittoprosentit %s: %s" % [PAIKAT.map(func(p: Dictionary) -> String: return p.id), pros])
	if float(pros[0]) < 70.0:
		_vika("helpoin paikka liian vaikea (%.0f %%)" % float(pros[0]))
	if float(pros[-1]) > 35.0:
		_vika("vaikein paikka liian helppo (%.0f %%)" % float(pros[-1]))


func _aabb(n: Node3D) -> AABB:
	var bb := AABB()
	var eka := true
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D()
		var q: Node3D = mi
		while q != n:
			xf = q.transform * xf
			q = q.get_parent()
		var a: AABB = xf * mi.get_aabb()
		bb = a if eka else bb.merge(a)
		eka = false
	return bb


func testi(arg: String) -> void:
	_vikoja = 0
	var tw := 0
	while (game.cutscene.busy or game.state != "ulkona") and tw < 600:
		await game.get_tree().process_frame
		tw += 1
	var id := arg if arg != "" else "neittava"
	var p := paikka(id)
	voitot = {}
	ottelut = {}
	voitto_tanaan = {}
	var raha0: float = game.money
	var hattu0: String = Looks.hat
	game.trailer_safe = true
	game.clock_min = 13.0 * 60.0
	game._ratsia_stage = "done"
	game._tutka_stage = "done"
	_testi_tilasto()
	var world: Node3D
	if id == "kajaani":
		game._ensure_kajaani()
		game.kajaani.ensure_built()
		game._enter_kajaani()
		world = game.kajaani
	elif id == "vaala":
		game.mokki.ensure_built()
		game._start_mopo()
		await _tf(20)
		var vl: Node3D = game.mopo_trip.vaala
		game.mopo_trip.siirra("vaala", vl.siitari_door, 0.0)
		world = vl
	else:
		game.mokki.ensure_built()
		game._ensure_mopo_trip()
		world = game.mopo_trip.neittava
	var n := 0
	while not _kentat.has(id) and n < 8000:  # Neittävällä osat tikittävät vasta, kun Vaalan kartta on rakennettu taustalla
		await game.get_tree().process_frame
		n += 1
	if not _kentat.has(id):
		_vika("kenttää ei rakennettu (%s)" % id)
		var mt: Node = game.mopo_trip
		print("TURNAJAISET tila: state %s, mopo_trip %s, active %s, alue %s, built %s, valmis %s" % [game.state, mt != null, mt.active if mt != null else null,
			mt.alue if mt != null else "", world.get("built") if world != null else null, game._vaala_valmis()])
		print("TURNAJAISET valmis, vikoja %d" % _vikoja)
		return
	var k: Dictionary = _kentat[id]
	var root: Node3D = k.root
	if not k.loytyi:
		_vika("vapaata kaistaa ei löytynyt (%s)" % id)
	game.clock_min = 13.0 * 60.0
	# Pelaaja jalan airuen eteen.
	var airut: Node3D = k.airut
	var edessa: Vector3 = airut.global_position - airut.global_basis.z.normalized() * 1.6 + Vector3(0, 0.3, 0)
	if id == "kajaani":
		world.walker.position = world.to_local(edessa)
	elif id == "neittava":
		game.walker_out.global_position = edessa
	else:
		game.mopo_trip.siirra(id, world.to_local(root.to_global(Vector3(-9.0, 0.3, -12.0))), 0.0)
		await _tf(10)
		if game.mopo_trip.on_foot == null:
			game._mopo_dismount()
		game.walker_out.global_position = edessa
	await _tf(30)
	game.clock_min = 13.0 * 60.0
	# K1: kenttä kuvina (yleiskuva, ylhäältä, kyltti, airut).
	var c := root.global_position
	var zf := root.global_basis.z.normalized()
	var xr := root.global_basis.x.normalized()
	await _lahikuva("_01_kentta", c - xr * 22.0 - zf * 16.0 + Vector3(0, 9.0, 0), c + Vector3(0, 0.8, 0), 55.0)
	await _lahikuva("_02_ylhaalta", c + Vector3(0, 46.0, 0) + zf * 0.1, c, 60.0)
	await _lahikuva("_03_kyltti", root.to_global(Vector3(-1.5, 1.9, -7.5)), root.to_global(Vector3(-7.2, 1.7, -6.5)), 50.0)
	await _lahikuva("_04_airut", edessa + Vector3(0, 1.3, 0) - airut.global_basis.z * 1.4 + airut.global_basis.x * 0.8, airut.global_position + Vector3(0, 1.3, 0), 45.0)
	var Asento: GDScript = load("res://tools/testit/asento.gd")
	var la: int = Asento.solids(airut, world, 2.0)
	if la > 0:
		_vika("airuen läpimenoja %d" % la)
	print("TURNAJAISET vihje '%s', tervehdys '%s'" % [game._hint.text, hello("airut") if _lahella == id else "(ei lähellä)"])
	if _lahella != id:
		_vika("airuen puhevihje ei auennut (%s)" % id)
	_lahella = id
	if id == "neittava":  # mopo airuen vieressä (V-697): F nousee selkään ja pois, vaikka puhevihje on esillä
		var mp: CharacterBody3D = game.mopo_trip.mopo
		mp.visible = true
		mp.global_position = edessa + airut.global_basis.x.normalized() * 1.3
		for selassa: bool in [true, false]:
			await _tf(5)
			Input.action_press("mount")
			await _tf(1)
			Input.action_release("mount")
			await _tf(5)
			print("TURNAJAISET mopo airuen vieressä: %s, vihje '%s'" % ["selässä" if game.player == mp else "jalan", game._hint.text])
			if (game.player == mp) != selassa:
				_vika("F airuen vieressä: %s" % ("mopon selkään ei päässyt" if selassa else "mopon selästä ei päässyt"))
		game.walker_out.global_position = edessa
		mp.global_position = edessa + airut.global_basis.x.normalized() * 6.0
		await _tf(5)
	var opt: Dictionary = {}
	for o: Dictionary in game._talk_options("airut"):
		if o.id == "turnajaiset_aja":
			opt = o
	if not opt.get("enabled", false):
		_vika("ottelua ei tarjottu klo 13 (%s)" % str(opt))
	game.clock_min = 9.0 * 60.0
	for o: Dictionary in game._talk_options("airut"):
		if o.id == "turnajaiset_aja" and o.enabled:
			_vika("ottelu tarjolla klo 9")
	game.clock_min = 13.0 * 60.0
	# Ottelu 1: botti ajaa, tulokset pakotettu (sankko, vastustajan sankko, ohi, sankko + kilpi) = voitto 2–1.
	var m0: float = game.maine
	var mh0: float = game.mielihyva
	var r0: float = game.money
	for q: Dictionary in PAIKAT:
		if q.id != id:
			voitot[q.id] = 1  # muut jo voitettu: tämä voitto tuo legendan
	var hud0: bool = game._hud.visible
	_aloita(id, 0.8, [[3, 0], [1, 3], [0, 0], [3, 1]])
	await _tf(3)
	if not kaynnissa():
		_vika("ottelu ei käynnistynyt")
		print("TURNAJAISET valmis, vikoja %d" % _vikoja)
		return
	if game._hud.visible:
		_vika("pelin HUD näkyy ottelussa")
	await _testi_ottelu(id, Asento)
	n = 0
	while kaynnissa() and n < 3000:
		await game.get_tree().process_frame
		n += 1
	await _tf(5)
	print("TURNAJAISET ottelun jälkeen: raha %+.0f, maine %+.1f, mielihyvä %+.1f, voitot %s, viesti '%s'" % [game.money - r0, game.maine - m0,
		game.mielihyva - mh0, voitot, game._msg.text])
	if not voitot.has(id):
		_vika("voittoa ei kirjattu")
	if absf(game.money - r0 - float(p.raha)) > 0.01:
		_vika("palkintoraha %.2f, piti olla %.2f" % [game.money - r0, float(p.raha)])
	if absf(game.maine - m0 - float(p.maine)) > 0.01 and game.maine < 99.9:
		_vika("maine %+.2f, piti olla %+.0f" % [game.maine - m0, float(p.maine)])
	if Looks.hat != hattu0:
		_vika("pelaajan hattu vaihtui (%s -> %s)" % [hattu0, Looks.hat])
	if game._hud.visible != hud0 or (id == "vaala" and game.state != game._vaala_state) or (id == "neittava" and game.state != "ulkona"):
		_vika("tila ei palautunut (state %s, hud %s)" % [game.state, game._hud.visible])
	await _kuva("_30_ottelun_jalkeen")
	for o: Dictionary in game._talk_options("airut"):
		if o.id == "turnajaiset_aja" and o.enabled:
			_vika("uusinta tarjolla voittopäivänä")
	# Tallennus ja lataus.
	var cfg := ConfigFile.new()
	save_to(cfg)
	var v0 := voitot.duplicate()
	voitot = {}
	load_from(cfg)
	if voitot != v0:
		_vika("tallennus: voitot %s, piti olla %s" % [voitot, v0])
	print("TURNAJAISET päiväkirja %s" % str(riskit()))
	# Ottelu 2: keskeytys kesken ajon, ei palkintoa.
	voitto_tanaan = {}
	var r1: float = game.money
	_aloita(id, 0.8)
	await _odota(func() -> bool: return _peli._phase == "ajo")
	await _tf(20)
	Input.action_press("mount")  # kesken ottelun lopetus vaatii pidon (lopetus.gd)
	await _odota(func() -> bool: return false, 200)  # palaa heti, kun ottelu on loppunut
	Input.action_release("mount")
	await _tf(10)
	if kaynnissa():
		_vika("keskeytys ei lopettanut ottelua")
	if game.money != r1:
		_vika("keskeytys muutti rahoja")
	if game._hud.visible != hud0 or (id == "vaala" and game.state != game._vaala_state) or (id == "neittava" and game.state != "ulkona"):
		_vika("keskeytys: tila ei palautunut (state %s)" % game.state)
	print("TURNAJAISET keskeytys: viesti '%s'" % game._msg.text)
	await _kuva("_31_keskeytyksen_jalkeen")
	game.money = raha0
	game.trailer_safe = false
	print("TURNAJAISET valmis, vikoja %d" % _vikoja)


func _testi_ottelu(id: String, Asento: GDScript) -> void:
	var pl: Node3D = _peli
	var me: Dictionary = pl._me
	var op: Dictionary = pl._op
	await _tf(6)
	# Mitat (K4) ja asennot (K13) alkuasetelmasta peli pysäytettynä.
	pl.set_process(false)
	var varsi: MeshInstance3D = (me.peitsi as Node3D).get_node("Varsi")
	var vl: float = (varsi.mesh as CylinderMesh).height
	var kuppi := _aabb(me.pomppeli)
	var kilpi := _aabb(me.kilpi)
	var sk: Vector3 = me.get("sankko_koko", Vector3.ZERO)
	print("TURNAJAISET mitat: varsi %.2f m, kuppi Ø %.3f m, kilpi Ø %.2f m, sankko %s" % [vl, maxf(kuppi.size.x, kuppi.size.y),
		maxf(kilpi.size.x, kilpi.size.z), sk.snapped(Vector3.ONE * 0.01)])
	for r: Dictionary in [me, op]:
		if (r.root as Node3D).has_node("Keula/PeiliL") or (r.root as Node3D).has_node("Keula/PeiliR") or not (r.root as Node3D).has_node("Keula/Kahvat"):
			_vika("mopon peilit paikallaan tai kahvat puuttuvat (%s)" % (r.root as Node3D).name)
	if maxf(kuppi.size.x, kuppi.size.y) < 0.12 or maxf(kuppi.size.x, kuppi.size.y) > 0.15:
		_vika("kumikupin halkaisija %.3f" % maxf(kuppi.size.x, kuppi.size.y))
	if maxf(kilpi.size.x, kilpi.size.z) < 0.4 or maxf(kilpi.size.x, kilpi.size.z) > 0.55:
		_vika("kilven halkaisija %.2f" % maxf(kilpi.size.x, kilpi.size.z))
	for rd: Dictionary in [me, op]:
		var ch: Node3D = rd.ch
		var nimi := "_me" if rd.me else "_opp"
		# Ranteen tavoite vs. ranneluu.
		var ik: Array = ch._ik.get("arm_r", [])
		if not ik.is_empty():
			var ero: float = (ch.bone_position("hand_r") - (ik[3] as Vector3)).length()
			print("TURNAJAISET %s oikea ranne tavoitteesta %.3f m" % [nimi, ero])
			if ero > 0.03:
				_vika("%s käsi ei yllä peitseen (%.3f m)" % [nimi, ero])
		# Ote: rystysten keskikohdan etäisyys varren akselista (nyrkki varren ympärillä = 2–5 cm).
		if ch.skeleton.find_bone("index_01_r") >= 0:
			var ry: Vector3 = (rd.peitsi as Node3D).to_local(ch.to_global((ch.bone_position("index_01_r") + ch.bone_position("pinky_01_r")) / 2.0))
			var hl: Vector3 = (rd.peitsi as Node3D).to_local(ch.to_global(ch.bone_position("hand_r")))
			print("TURNAJAISET %s ote: rystyset varresta %.3f m (z %.2f), ranne varresta %.3f m" % [nimi, Vector2(ry.x, ry.y).length(), ry.z, Vector2(hl.x, hl.y).length()])
			if Vector2(ry.x, ry.y).length() > 0.075:
				_vika("%s nyrkki ei ole varren ympärillä (%.3f m)" % [nimi, Vector2(ry.x, ry.y).length()])
		var lapi: int = Asento.solids(ch, pl, 2.0)
		if lapi > 0:
			_vika("%s läpimenoja %d" % [nimi, lapi])
		var gp: Vector3 = (rd.root as Node3D).global_position + Vector3(0, 1.2, 0)
		var f: Vector3 = -(rd.root as Node3D).global_basis.z.normalized()
		var s: Vector3 = (rd.root as Node3D).global_basis.x.normalized()
		await _lahikuva("_10%s_edesta" % nimi, gp + f * 3.0 + Vector3(0, 0.3, 0), gp, 42.0)
		await _lahikuva("_11%s_vasen" % nimi, gp - s * 3.0 + Vector3(0, 0.3, 0) + f * 0.4, gp + f * 0.4, 42.0)
		await _lahikuva("_12%s_oikea" % nimi, gp + s * 3.0 + Vector3(0, 0.3, 0) + f * 0.4, gp + f * 0.4, 42.0)
		await _lahikuva("_13%s_ylhaalta" % nimi, gp + Vector3(0, 3.2, 0) + f * 0.6, gp + f * 0.6, 45.0)
		await _lahikuva("_14%s_kasi" % nimi, gp + s * 0.9 + f * 0.9 + Vector3(0, 0.45, 0), (rd.root as Node3D).to_global(Peli.GRIP), 30.0)
	pl._cam.make_current()
	pl.set_process(true)
	await _pelikuva("_20_intro")
	var ruudut: Array = []
	for ajo in 4:
		if not await _odota(func() -> bool: return pl._ajo == ajo + 1 and pl._phase == "ajo"):
			_vika("ajo %d ei alkanut" % (ajo + 1))
			return
		if ajo == 0:
			await _pelikuva("_21_lahto")
		# Ajon puoliväli: ruutuajat ja kuva.
		var t0 := Time.get_ticks_usec()
		while kaynnissa() and pl._phase == "ajo" and float(op.z) - float(me.z) > 9.0:
			await game.get_tree().process_frame
			var t1 := Time.get_ticks_usec()
			ruudut.append((t1 - t0) / 1000.0)
			t0 = t1
		if not kaynnissa():
			return
		# Lähikuva ennen ohitusta (K11): sankon koko ja paikka ruudulla, peitsen kärki näkyvissä.
		if ajo == 0 and pl._phase == "ajo":
			var cam: Camera3D = pl._cam
			var sc: Vector3 = pl._kohde_piste(op, 1)
			var w: float = (op.sankko_koko as Vector3).x
			var a := cam.unproject_position(sc - cam.global_basis.x * w / 2.0)
			var b := cam.unproject_position(sc + cam.global_basis.x * w / 2.0)
			var vp := game.get_viewport().get_visible_rect().size
			var kp := cam.unproject_position(pl._karki(me))
			print("TURNAJAISET K11 väli %.1f m: sankko %.0f px, x %.0f %%, kärki (%.0f, %.0f) / %s, fov %.0f" % [float(op.z) - float(me.z),
				absf(b.x - a.x), (a.x + b.x) / 2.0 / vp.x * 100.0, kp.x, kp.y, vp, cam.fov])
			if absf(b.x - a.x) < 40.0:
				_vika("sankko lähikuvassa %.0f px" % absf(b.x - a.x))
			if (a.x + b.x) / 2.0 / vp.x < 0.4 or (a.x + b.x) / 2.0 / vp.x > 0.6:
				_vika("sankko ei ruudun keskellä (%.0f %%)" % ((a.x + b.x) / 2.0 / vp.x * 100.0))
			if not Rect2(Vector2.ZERO, vp).has_point(kp):
				_vika("peitsen kärki ei näy")
			await _pelikuva("_22_ajo_lahella")
		if not await _odota(func() -> bool: return pl._phase == "osuma"):
			return
		await _tf(8)
		await _pelikuva("_23_osuma%d_a" % (ajo + 1))
		await _odota(func() -> bool: return pl._phase != "osuma" or pl._pt > 1.3)
		await _pelikuva("_24_osuma%d_b" % (ajo + 1))
		if ajo == 0:
			await _odota(func() -> bool: return pl._phase != "osuma" or pl._pt > 2.3)
			await _pelikuva("_25_osuma1_c")
		await _odota(func() -> bool: return pl._phase == "tulos")
		if ajo == 0:
			await _pelikuva("_26_tulos")
	await _odota(func() -> bool: return pl._phase == "loppu" and pl._pt > 1.0)
	if kaynnissa():
		await _pelikuva("_27_loppu")
	# K8: vauhdit ja ajon kesto.
	for l: Dictionary in pl.loki:
		print("TURNAJAISET K8 ajo %d: v %.1f m/s, vastustaja %.1f m/s, kesto %.2f s" % [int(l.ajo), float(l.v), float(l.v_opp), float(l.t)])
		if float(l.v) > 11.0 or float(l.v) < 8.0:
			_vika("pelaajan vauhti ohituksessa %.1f m/s" % float(l.v))
		if float(l.t) < 3.0 or float(l.t) > 7.0:
			_vika("ajon kesto %.2f s" % float(l.t))
	ruudut.sort()
	if not ruudut.is_empty():
		print("TURNAJAISET K18 ruutuajat ajossa: mediaani %.1f ms, p95 %.1f ms, max %.1f ms (%d ruutua)" % [ruudut[ruudut.size() / 2],
			ruudut[int(ruudut.size() * 0.95)], ruudut[-1], ruudut.size()])
