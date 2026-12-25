extends Node
## Oma auto (#131): vaihtoautoliike Kettukalliolla (rikos/oma_auto.gd), kauppa, koeajo, avainten välianimaatio, ajo ja
## pysäköinti, kulut ja vika, osamaksu, huumerahalla ostettu auto, matkat Vaalaan ja takaisin, tallennus.
## Ajo: aja.sh scene oma_auto  (kuvat <polku>_oma_auto_*.png, lyhenne OA).

const Quests := preload("res://scripts/quests.gd")
const OmaAuto := preload("res://scripts/rikos/oma_auto.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("OA OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_oma_auto_" + suffix + ".png")
	return "user://oma_auto_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, _path(suffix))  # piirtää 3D:n myös --nopea-ajossa
	print("kuva ", suffix)


func _snap_at(suffix: String, pos: Vector3, look: Vector3, fov := 50.0) -> void:
	var tc := Camera3D.new()
	tc.far = 3000.0
	tc.fov = fov
	main.add_child(tc)
	tc.global_position = pos
	tc.look_at(look, Vector3.UP)
	var prev := get_viewport().get_camera_3d()
	tc.current = true
	await _frames(8)
	await _snap(suffix)
	tc.queue_free()
	if prev != null:
		prev.current = true


func _t():
	return main.quests.tarina


func _oa():
	return main.rikos_osa("oma_auto")


func _ids(who: String) -> Array:
	return main._talk_options(who).map(func(o: Dictionary) -> String: return o.id)


func _opt(who: String, id: String) -> Dictionary:
	for o in main._talk_options(who):
		if o.id == id:
			return o
	return {}


## Valinta keskustelun nykyisestä vastauksesta (reply-valinnat eivät ole _talk_options:ssa).
func _box_opt(id: String) -> Dictionary:
	for o in main._talk_box._options:
		if o.id == id:
			return o
	return {}


## Ehto täyttyy (seinäkelloa: hitaalla ohjelmallisella renderöinnillä ruutu kestää sekunteja).
func _kunnes(f: Callable, s := 600.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while not f.call() and Time.get_ticks_msec() - t0 < s * 1000.0:
		await get_tree().process_frame
	return f.call()


func _myyjalle() -> void:
	var k: Node3D = main.kajaani
	var my: Node3D = _oa()._k.myyja
	var f: Vector3 = -my.global_basis.z
	k.walker.position = my.position + Vector3(f.x, 0, f.z).normalized() * 1.5 + Vector3(0, 0.3, 0)
	k.walker.velocity = Vector3.ZERO
	await _frames(4)


func _kauppiaalle() -> void:
	await _myyjalle()
	main._talk_open("autokauppias", _oa()._k.myyja)
	await _frames(3)


## Auton törmäyslaatikon kanssa päällekkäiset kiinteät kappaleet (talot, puut, tolpat, toiset autot).
func _paallekkain(body: StaticBody3D) -> Array:
	var q := PhysicsShapeQueryParameters3D.new()
	var bx := BoxShape3D.new()
	bx.size = OmaAuto.AUTO_LAATIKKO * Vector3(0.96, 0.9, 0.96)
	q.shape = bx
	q.transform = body.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0.85, 0.07))
	q.exclude = [body.get_rid()]
	var out: Array = []
	for r in body.get_world_3d().direct_space_state.intersect_shape(q, 16):
		var c: Object = r.collider
		if c is CharacterBody3D or c is RigidBody3D:
			continue
		out.append(str((c as Node).get_path()).get_file() if c is Node else str(c))
	return out


## Kuvan kamera auton ympäriltä: ensimmäinen kohta, josta on näköyhteys autoon (aseman edessä talon seinä on lähellä).
func _vapaa_kamera(kohde: Vector3, b: Basis) -> Vector3:
	var ss: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	for o: Vector3 in [Vector3(-7.0, 3.0, -6.0), Vector3(7.0, 3.0, -6.0), Vector3(-7.0, 3.0, 6.0), Vector3(7.0, 3.0, 6.0),
			Vector3(0.0, 4.0, -9.0), Vector3(0.0, 4.0, 9.0)]:
		var c: Vector3 = kohde + b * o
		var q := PhysicsRayQueryParameters3D.create(c, kohde + Vector3(0, 0.6, 0))
		var hit: Dictionary = ss.intersect_ray(q)
		if hit.is_empty() or (hit.position as Vector3).distance_to(kohde) < 2.6:
			return c
	return kohde + b * Vector3(-7.0, 3.0, -6.0)


func run() -> void:
	var w0 := 0.0
	while (main.state != "ulkona" or main.cutscene.busy) and w0 < 60.0:
		await get_tree().create_timer(0.1).timeout
		w0 += 0.1
	var lahteet = main.quests.tarina.lahteet
	main.quests = Quests.new()
	main.quests.tarina.lahteet = lahteet
	main.tilat.firsts = []
	var oa = _oa()
	_ok(oa != null, "osa oma_auto ladattu")
	if oa == null:
		print("OA valmis, vikoja %d" % vikoja)
		return
	var Asento: GDScript = load("res://tools/testit/asento.gd")
	var cs = main.cutscene

	# --- Kajaaniin ja piha ---
	main.money = 5000.0
	main.clock_min = 12.0 * 60.0
	# Kajaaniin tullaan aina Vaalasta (mopomatka käynnissä): paluu Vaalaan jatkaa sitä.
	main._test_mopo("vaala")
	await _frames(30)
	main._mopo_dismount()  # Kajaaniin lähdetään jalan aseman edestä (mopo parkissa), kuten junalla
	await _frames(5)
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main._enter_kajaani()
	await _frames(40)
	var k: Node3D = main.kajaani
	_ok(not oa._k.is_empty() and is_instance_valid(oa._k.root), "piha rakennettu (Kettukalliontie 11)")
	if oa._k.is_empty():
		print("OA valmis, vikoja %d" % vikoja)
		return
	var s: Dictionary = oa._k.seina
	var m2: Vector2 = s.m
	var n2: Vector2 = s.n
	var u2: Vector2 = s.u
	print("OA piha: seinä (%.1f, %.1f), ulos (%.2f, %.2f), pituus %.1f m" % [m2.x, m2.y, n2.x, n2.y, s.pituus])
	_ok(n2.y < -0.5, "piha talon pohjoispuolella (ulos %.2f, %.2f)" % [n2.x, n2.y])
	_ok(k.play_rect().has_point(m2 + n2 * OmaAuto.PIHA_SYVYYS), "piha pelialueella")
	var puita := 0
	var metsa: Node3D = k.get_node("KajaaninPuut")
	for i in metsa.data_a.size() / 4:
		if metsa.data_a[i * 4 + 3] > 0.0 and Geometry2D.is_point_in_polygon(Vector2(metsa.data_a[i * 4], metsa.data_a[i * 4 + 2]), oa._k.poly):
			puita += 1
	_ok(puita == 0, "pihan asfaltilla ei kasva puita (%d)" % puita)
	_ok(oa._k.autot.size() == OmaAuto.AUTOT.size() and oa._k.laput.size() == OmaAuto.AUTOT.size(), "viisi autoa ja hintalappua")
	for id: String in oa._k.autot:
		var b: StaticBody3D = oa._k.autot[id]
		var p: Vector3 = b.position
		_ok(b.visible and k.drivable(p.x, p.z), "%s näkyy ja seisoo ajoalueella" % id)
		var pk: Array = _paallekkain(b)
		_ok(pk.is_empty(), "%s ei minkään päällä %s" % [id, str(pk)])
		var gy: float = k.h(p.x, p.z)
		_ok(absf(p.y - gy - OmaAuto.PAALLYSTE) < 0.05, "%s pihan pinnalla (%.2f m maaston yllä)" % [id, p.y - gy])
	var my: Node3D = oa._k.myyja
	_ok(my != null and my.visible, "myyjä pihalla klo 12")
	var lm: int = Asento.solids(my, k, 2.0)
	_ok(lm == 0, "myyjä ilman läpimenoja (%d)" % lm)
	var gy0: float = k.h(m2.x, m2.y)
	var keski := m2 + n2 * OmaAuto.RIVI
	var piha_c := Vector3(keski.x, gy0, keski.y)
	await _snap_at("01_piha", k.to_global(piha_c + Vector3(n2.x, 0, n2.y) * 22.0 + Vector3(u2.x, 0, u2.y) * 8.0 + Vector3(0, 7.0, 0)),
		k.to_global(piha_c - Vector3(n2.x, 0, n2.y) * 4.0 + Vector3(0, 1.0, 0)), 55.0)
	var seina_p := Vector3(m2.x, gy0, m2.y)
	await _snap_at("02_kyltti", k.to_global(seina_p + Vector3(n2.x, 0, n2.y) * 9.0 + Vector3(0, 2.4, 0)),
		k.to_global(seina_p + Vector3(0, 2.6, 0)), 45.0)
	var lappu: Node3D = oa._k.laput.saab
	var lf: Vector3 = lappu.global_basis.z
	await _snap_at("03_hintalappu", lappu.global_position + lf * 1.6 + Vector3(0, 1.3, 0) + lappu.global_basis.x * 0.6,
		lappu.global_position + Vector3(0, 0.9, 0) - lf * 1.5, 45.0)

	# --- Aukiolo ---
	main.clock_min = 19.0 * 60.0
	await _frames(3)
	_ok(not my.visible, "myyjä poissa klo 19")
	main.clock_min = 12.0 * 60.0
	await _frames(3)

	# --- Myyjä: tervehdys, autot, tinkiminen ---
	await _kauppiaalle()
	_ok(main._talk_box._line == OmaAuto.MYYJA_EKA and oa.tavattu, "myyjän ensimmäinen repliikki")
	var ids: Array = _ids("autokauppias")
	_ok(OmaAuto.AUTOT.all(func(a: Dictionary) -> bool: return ("auto_kerro_" + a.id) in ids) and "auto_tingi" in ids,
		"kaikki autot ja tinkiminen valikossa")
	var mf: Vector3 = -my.global_basis.z
	var ms: Vector3 = my.global_basis.x
	await _snap_at("04_myyja_puhuu", my.global_position + mf * 2.6 + ms * 1.6 + Vector3(0, 1.6, 0), my.global_position + Vector3(0, 1.4, 0), 40.0)
	main._talk_choose("auto_kerro_saab")
	await _frames(2)
	_ok(main._talk_box._line == OmaAuto.auto_tiedot("saab").kunto, "Saabin kuvaus")
	var om: Dictionary = _box_opt("auto_osamaksu_saab")
	_ok(not om.is_empty() and not om.get("enabled", true) and str(om.get("reason", "")).contains("vakituisen"), "osamaksu vaatii vakituisen työn")
	main._talk_choose("auto_muut")
	await _frames(2)
	_ok(main._talk_box._line == OmaAuto.MYYJA_MUUT, "takaisin autolistaan")
	var h0: int = oa.hinta("lada")
	main._talk_choose("auto_tingi")
	await _frames(2)
	_ok(oa.tingitty and oa.hinta("lada") == 590 and h0 == 650, "tinkiminen −10 %% (Lada %d -> %d)" % [h0, oa.hinta("lada")])
	_ok(not "auto_tingi" in _ids("autokauppias"), "tinkiä voi kerran")
	var lt: String = ""
	for l in (oa._k.laput.lada.get_meta("levy") as Node3D).get_children():
		if l is Label3D:
			lt = (l as Label3D).text
	_ok(lt.contains("590 mk"), "hintalappu päivittyi ('%s')" % lt.replace("\n", " / "))
	main._talk_box.close()
	await _frames(3)

	# --- Koeajo: auto palaa pihaan ---
	main.tilat.add("humala", 0.5)
	await _kauppiaalle()
	main._talk_choose("auto_kerro_pony")
	await _frames(2)
	_ok(not _box_opt("auto_koeajo_pony").get("enabled", true), "kännissä ei koeajoa")
	main._talk_box.close()
	main.tilat.add("humala", -1.0)
	await _frames(3)
	var mopo_ennen: Transform3D = k.mopo.transform
	await _kauppiaalle()
	main._talk_choose("auto_kerro_pony")
	await _frames(2)
	main._talk_choose("auto_koeajo_pony")
	await _frames(6)
	var pony: StaticBody3D = oa._k.autot.pony
	_ok(k.riding and k.mopo.car and oa._ajossa == "pony" and not pony.visible, "koeajo: ratissa, pihan Pony piilossa")
	_ok(k.mopo.global_position.distance_to(pony.global_position) < 0.5, "ajettava auto Ponyn paikalla")
	var pk := ""
	for au: Dictionary in oa.AUTOT:
		if au.id == "pony":
			pk = String(au.kilpi)
	var kilvet := 0
	for l: Label3D in k.mopo._car.find_children("*", "Label3D", true, false):
		if l.text == pk:
			kilvet += 1
	_ok(pk != "" and kilvet >= 2, "ajettavassa autossa oma kilpi %s edessä ja takana (%d) (V-274 3)" % [pk, kilvet])
	var kf: Vector3 = -k.mopo.global_basis.z
	await _snap_at("05_koeajo", k.mopo.global_position - kf * 6.0 + k.mopo.global_basis.x * 3.0 + Vector3(0, 2.6, 0),
		k.mopo.global_position + Vector3(0, 0.8, 0), 50.0)
	k.mopo.position += Vector3(kf.x, 0, kf.z) * 4.0
	await _frames(3)
	k._mopo_off(true)
	await _frames(6)
	_ok(oa._ajossa == "" and pony.visible and not k.mopo.car, "koeajo päättyi: Pony pihassa")
	_ok(k.mopo.transform.origin.distance_to(mopo_ennen.origin) < 0.2, "mopo palasi paikalleen")
	_ok(oa.koeajoja == 1 and main.tilat.firsts.has("auto_koeajo"), "koeajo kirjattu")
	await _frames(3)

	# --- Osto käteisellä: Volvo 240 ja avainten välianimaatio ---
	_t().aseta("kuumuus", 0.0)
	main.money = 3000.0
	main.clock_min = 12.0 * 60.0
	await _kauppiaalle()
	main._talk_choose("auto_kerro_volvo")
	await _frames(2)
	var hv: int = oa.hinta("volvo")
	main._talk_choose("auto_osta_volvo")
	await _frames(2)
	_ok(is_equal_approx(main.money, 3000.0 - hv) and hv == 1530, "Volvo ostettu %d mk (tingitty)" % hv)
	_ok(oa.oma == "volvo" and _t().lippu("auto_ostettu") and not oa.likainen and oa.osamaksu == 0.0, "oma auto ja lippu auto_ostettu")
	_ok(main._talk_box._line == OmaAuto.OSTO_RIVI and not _box_opt("auto_avaimet").is_empty(), "myyjä: kaupat, valinta 'Avaimet käteen'")
	_ok(not oa._k.autot.volvo.visible and oa._k.get("auto") != null and oa._k.auto.visible, "Volvo omana autona pihassa")
	var oma_body: StaticBody3D = oa._k.auto
	cs.test_pysayta = {"avaimet": true, "avaimet_lahi": true, "auto_otsikko": true}
	var m1: float = main.money
	main._talk_choose("auto_avaimet")
	for kk in ["avaimet", "avaimet_lahi", "auto_otsikko"]:
		_ok(await _kunnes(func() -> bool: return cs.test_odottaa == kk, 600.0), "välianimaatio kohdassa %s" % kk)
		await _frames(8)
		var cast: Dictionary = cs.oma_auto_cast
		var nimi: String = {"avaimet": "auto_avaimet", "avaimet_lahi": "auto_avainlahi"}.get(kk, "auto_otsikko")
		var ku: Dictionary = cast.get("kuvat", {}).get(nimi, {})
		print("OA rajaus %s: %s" % [nimi, str(ku)])
		_ok(ku.get("ok", false), "rajaus %s löytyi laskemalla" % nimi)
		_ok(oma_body.visible, "oma auto näkyy välianimaatiossa (%s)" % kk)
		if kk == "avaimet":
			for ch: Node3D in [cast.hero, cast.myyja]:
				var ll: int = Asento.solids(ch, cast.st.g, 1.5)
				_ok(ll == 0, "%s ilman läpimenoja (%d)" % [ch.name, ll])
			var ab: Vector3 = (cast.avaimet as Node3D).global_position
			var px: float = cs._cam.unproject_position(ab).distance_to(cs._cam.unproject_position(ab + cs._cam.global_basis.x * 0.08))
			print("OA avainnippu ruudulla %.0f px (8 cm)" % px)
		if kk == "avaimet_lahi":
			var ab2: Vector3 = (cast.avaimet as Node3D).global_position
			var px2: float = cs._cam.unproject_position(ab2).distance_to(cs._cam.unproject_position(ab2 + cs._cam.global_basis.x * 0.08))
			_ok(px2 >= 40.0, "lähikuvassa avainnippu %.0f px (8 cm)" % px2)
		await _snap(kk)
		cs.test_pysayta.erase(kk)
	_ok(await _kunnes(func() -> bool: return not cs.busy and main.state == "in_kajaani", 300.0), "välianimaation jälkeen Kajaanissa")
	await _frames(10)
	_ok(k.riding and k.mopo.car and oa._ajossa == "oma", "ensimmäinen ajo: ratissa")
	_ok(is_equal_approx(main.money, m1 - OmaAuto.BENSA) and oa.tankattu_day == main.day, "tankkaus −4 mk (%.0f)" % (m1 - main.money))
	_ok(not is_instance_valid(oma_body) or not oma_body.visible or oa._k.get("auto") == null, "propi pois ajon ajaksi")
	await _snap("06_ratissa")

	# --- Pysäköinti uuteen paikkaan ---
	kf = -k.mopo.global_basis.z
	var uusi: Vector3 = k.mopo.position + Vector3(kf.x, 0, kf.z) * 6.0
	k.mopo.position = Vector3(uusi.x, k.h(uusi.x, uusi.z) + 0.1, uusi.z)
	await _frames(3)
	k._mopo_off(true)
	await _frames(6)
	var ob: StaticBody3D = oa._k.get("auto")
	_ok(oa._ajossa == "" and ob != null and ob.visible, "pysäköity: oma auto propina")
	if ob != null:
		_ok(Vector2(ob.position.x - uusi.x, ob.position.z - uusi.z).length() < 0.3, "auto jäi siihen, mihin ajettiin")
		var wl: Vector3 = ob.transform.affine_inverse() * k.walker.position
		_ok(absf(wl.x) > 1.2 and wl.x < 0.0, "kuljettaja ulos vasemmalle kyljelle, ei auton sisään (x %.2f)" % wl.x)
		_ok(k.walker.position.distance_to(ob.transform * OmaAuto.OVI) < OmaAuto.OVI_R, "kävelijä kuljettajan ovella")
		await _snap_at("07_pysakoity", k.to_global(ob.position + ob.transform.basis * Vector3(-5.5, 2.2, -4.5)), k.to_global(ob.position + Vector3(0, 0.8, 0)), 50.0)
	# Auton valikko.
	main._talk_box.close()
	main._talk_open("oma_auto", null)
	await _frames(3)
	_ok(str(main._talk_box._line).contains("Volvo 240") and str(main._talk_box._line).contains("MOT-340"), "auton valikon otsikko")
	_ok(_opt("oma_auto", "auto_aja").get("enabled", false) and _opt("oma_auto", "auto_vaalaan").get("enabled", false), "aja ja aja Vaalaan")
	main._talk_box.close()
	main.tilat.add("humala", 0.5)
	_ok(not _opt("oma_auto", "auto_aja").get("enabled", true) and str(_opt("oma_auto", "auto_aja").get("reason", "")).contains("kortti"),
		"kännissä ei ajeta")
	main.tilat.add("humala", -1.0)
	_ok(_ids("autokauppias").all(func(i: String) -> bool: return i != "auto_kerro_volvo"), "oma auto ei myynnissä")
	var r0: Dictionary = oa.riskit()
	_ok(str(r0.get("rivit", [])).contains("Volvo 240"), "päiväkirjan riskit: oma auto")

	# --- Uusi päivä: kulut ---
	var m2r: float = main.money
	main.day += 1
	var ar: String = oa.aamu(true)
	_ok(is_equal_approx(main.money, m2r - OmaAuto.KULUT_PAIVA) and ar.contains("vakuutus"), "aamu: vakuutus ja vero −2 mk ('%s')" % ar)
	main.money = 1.0
	main.day += 1
	oa.aamu(true)
	_ok(is_equal_approx(main.money, 0.0), "kulut eivät vie miinukselle")
	_ok(str(_opt("oma_auto", "auto_aja").get("reason", "")).contains("bensa"), "ilman rahaa ei bensaa")

	# --- Vika: Lada hajoaa kolmantena päivänä ---
	main.money = 500.0
	oa.oma = "lada"
	oa.osto_day = main.day
	oa.korjattu = false
	oa.rikki = false
	oa._paivita_piha()
	main.day += 2
	oa.aamu(true)
	_ok(not oa.rikki, "Lada ei vielä hajoa 2. päivänä")
	main.day += 1
	var vr: String = oa.aamu(true)
	_ok(oa.rikki and vr.contains("laturi"), "Lada ei käynnisty 3. päivänä ('%s')" % vr)
	_ok(not _opt("oma_auto", "auto_aja").get("enabled", true), "rikki: ei ajoa")
	main._talk_open("oma_auto", null)
	await _frames(2)
	var c0: float = main.clock_min
	var mk: float = main.money
	main._talk_choose("auto_korjaa")
	await _frames(2)
	_ok(not oa.rikki and oa.korjattu and is_equal_approx(main.money, mk - 60.0) and absf(main.clock_min - c0 - 60.0) < 1.0,
		"korjaus 60 mk ja tunti")
	main._talk_box.close()
	main.day += 5
	oa.aamu(true)
	_ok(not oa.rikki, "korjattu vika ei tule uudelleen")

	# --- Vaihto ja osamaksu: Saab, rästit ja takaisinhaku ---
	oa.oma = "volvo"
	oa.kp = Vector3.INF
	oa._paivita_piha()
	main.money = 100.0
	_ok(oa.hyvitys() == 850, "Volvon hyvitys 850 mk (%d)" % oa.hyvitys())
	_t().aseta_lippu("tehdas_palkattu")
	await _kauppiaalle()
	main._talk_choose("auto_kerro_saab")
	await _frames(2)
	var ks: int = oa.kasiraha("saab")
	_ok(ks == 110, "Saabin käsiraha vaihdossa 110 mk ((1170 − 850) / 3) (%d)" % ks)
	_ok(not _box_opt("auto_osamaksu_saab").get("enabled", true), "käsiraha ei riitä (100 mk)")
	main.money = 200.0
	main._talk_choose("auto_muut")
	main._talk_choose("auto_kerro_saab")
	await _frames(2)
	_ok(_box_opt("auto_osamaksu_saab").get("enabled", false), "osamaksu tehtaan työllä")
	main._talk_choose("auto_osamaksu_saab")
	await _frames(2)
	_ok(oa.oma == "saab" and is_equal_approx(main.money, 200.0 - ks) and is_equal_approx(oa.osamaksu, 1170 - 850 - ks),
		"Saab osamaksulla: käsiraha %d, jäljellä %.0f" % [ks, oa.osamaksu])
	_ok(oa._k.autot.volvo.visible and not oa._k.autot.saab.visible, "vanha Volvo palasi pihaan myyntiin")
	_ok(main._talk_box._line == OmaAuto.OSAMAKSU_RIVI, "myyjän osamaksurivi")
	main._talk_box.close()
	await _frames(3)
	main.money = 20.0
	main.day += 1
	oa.aamu(true)
	_ok(is_equal_approx(main.money, 20.0 - 2.0 - 10.0) and oa.rastit == 0, "osamaksuerä −10 mk")
	for i in 2:
		main.money = 0.0
		main.day += 1
		oa.aamu(true)
	_ok(oa.rastit == 2 and oa.oma == "saab", "kaksi rästiä: auto vielä oma")
	main.money = 0.0
	main.day += 1
	var tr: String = oa.aamu(true)
	_ok(oa.oma == "" and tr.contains("takaisin") and oa._k.autot.saab.visible, "kolmas rästi: Saab haettiin takaisin ('%s')" % tr)

	# --- Huumerahalla ostettu auto ja pidätys ---
	_t().aseta("kuumuus", 60.0)
	main.money = 2000.0
	await _kauppiaalle()
	main._talk_choose("auto_kerro_pony")
	await _frames(2)
	main._talk_choose("auto_osta_pony")
	await _frames(2)
	_ok(oa.likainen and main._talk_box._line == OmaAuto.LIKAINEN_RIVI, "kuumuus 60: myyjä laskee setelit, auto likainen")
	_ok(_t().arvo("kuumuus") >= 64.9, "kuumuus +5 (%.0f)" % _t().arvo("kuumuus"))
	_ok(str(oa.riskit().get("rivit", [])).contains("huumerahalla"), "riskit: takavarikon uhka")
	main._talk_box.close()
	await _frames(3)
	main._rikos_event("pidatys", {})
	_ok(oa.oma == "" and oa._aamu_rivi.contains("takavarikoi"), "pidätys: auto takavarikkoon")
	main.day += 1
	_ok(oa.aamu(true).contains("takavarikoi"), "aamun lapussa takavarikko")
	_t().aseta("kuumuus", 0.0)

	# --- Tallennus ja lataus ---
	oa.oma = "volvo_farmari"
	oa.kp = Vector3(1.0, 2.0, 3.0)
	oa.kyaw = 0.5
	oa.osamaksu = 300.0
	oa.rastit = 1
	oa.likainen = true
	oa.matkat = 2
	var cfg := ConfigFile.new()
	oa.save_to(cfg)
	var o2 = OmaAuto.new()
	o2.game = main
	o2.load_from(cfg)
	_ok(o2.oma == "volvo_farmari" and o2.kp == Vector3(1, 2, 3) and is_equal_approx(o2.kyaw, 0.5) and is_equal_approx(o2.osamaksu, 300.0)
		and o2.rastit == 1 and o2.likainen and o2.tingitty and o2.tavattu and o2.matkat == 2 and o2.koeajoja == 1, "tallennus ja lataus")
	var o3 = OmaAuto.new()
	o3.game = main
	o3.load_from(ConfigFile.new())
	_ok(o3.oma == "" and o3.kp == Vector3.INF and not o3.tingitty, "vanha tallennus: ei autoa")
	# Ajo kesken tallennettaessa: lataus nousee autosta (V-258).
	oa.oma = "volvo"
	oa.kp = Vector3.INF
	oa.likainen = false
	oa.osamaksu = 0.0
	oa.rastit = 0
	oa.rikki = false
	oa._paivita_piha()
	await _frames(3)
	k.walker.position = (oa._k.auto as Node3D).transform * OmaAuto.OVI + Vector3(0, 0.3, 0)
	main.money = 500.0
	oa.aja()
	await _frames(4)
	_ok(oa._ajossa == "oma" and k.riding, "ajo ennen latausta")
	var cfg2 := ConfigFile.new()
	oa.save_to(cfg2)
	oa.load_from(cfg2)
	await _frames(4)
	_ok(oa._ajossa == "" and not k.riding and not k.mopo.car, "lataus kesken ajon: autosta pois, mopo mopona")

	# --- Matka Vaalaan omalla autolla ---
	oa._paivita_piha()
	await _frames(3)
	main.money = 500.0
	main.clock_min = 13.0 * 60.0
	var c1: float = main.clock_min
	var m0: int = oa.matkat
	cs.test_pysayta = {"auto_ajo": true}
	main._talk_open("oma_auto", null)
	await _frames(2)
	main._talk_choose("auto_vaalaan")
	_ok(await _kunnes(func() -> bool: return cs.test_odottaa == "auto_ajo", 900.0), "ajo Vaalaan: välianimaatio")
	await _frames(6)
	var ac: Dictionary = cs.oma_auto_cast
	_ok(ac.get("karry") != null and is_instance_valid(ac.karry), "mopo peräkärryssä")
	await _snap("08_ajo_vaalaan")
	if ac.get("karry") != null:
		var kp: Vector3 = (ac.karry as Node3D).global_position
		var cp: Vector3 = (ac.auto as Node3D).global_position
		var sd: Vector3 = (ac.auto as Node3D).global_basis.x
		await _snap_at("09_karry", (kp + cp) / 2.0 + sd * 5.5 + Vector3(0, 1.6, 0), (kp + cp) / 2.0 + Vector3(0, 0.7, 0), 45.0)
		cs._cam.current = true
	cs.test_pysayta.erase("auto_ajo")
	_ok(await _kunnes(func() -> bool: return not cs.busy and main.state == "ulkona" and main._in_vaala, 300.0), "perillä Vaalassa (tila %s, Vaalassa %s)" % [main.state, main._in_vaala])
	await _frames(20)
	_ok(oa.paikka == "vaala" and oa.matkat == m0 + 1 and is_equal_approx(main.money, 500.0 - OmaAuto.BENSA_VAALA), "bensa 5 mk ja auto Vaalassa (%s, matkat %d, rahat %.2f)" % [oa.paikka, oa.matkat, main.money])
	_ok(absf(main.clock_min - c1 - OmaAuto.AJO_MIN) < 5.0, "matka n. tunti (%s)" % main._hhmm(main.clock_min))
	_ok(oa._v.has("auto") and is_instance_valid(oa._v.auto), "auto Vaalan aseman pihassa")
	_ok(oa._k.get("auto") == null, "auto ei enää Kajaanissa")
	if oa._v.has("auto"):
		var va: StaticBody3D = oa._v.auto
		var pk2: Array = _paallekkain(va)
		_ok(pk2.is_empty(), "Vaalan auto ei minkään päällä %s" % str(pk2))
		var civ: Variant = main.get("_kolmio_civic")
		if civ is Node3D and is_instance_valid(civ):
			var dc: float = (civ as Node3D).global_position.distance_to(va.global_position)
			_ok(dc > 4.4, "Vaalan auto ei Teron ja Timon Sivikin päällä (%.1f m)" % dc)
		var wv: Vector3 = main.walker_out.global_position
		_ok(wv.distance_to(va.global_position) < 4.0, "pelaaja auton vieressä (%.1f m)" % wv.distance_to(va.global_position))
		await _snap_at("10_vaalan_asema", va.global_position + va.global_basis * Vector3(-7.0, 3.0, -6.0), va.global_position + Vector3(0, 0.8, 0), 50.0)
		await _snap("11_vaala_saapuminen")
		# Auton ovella E: Vaalan valikko.
		var ovi: Vector3 = va.global_transform * OmaAuto.OVI
		main.walker_out.global_position = ovi + Vector3(0, 0.4, 0)
		await _frames(4)
		_ok(str(main._hint.text).contains("Oma auto"), "Vaalassa auton ovella vihje ('%s')" % main._hint.text)
		main._on_vaala_door("oma_auto")  # mopo_trip doors: E lähimmällä ovella
		await _frames(2)
		_ok(main._talk_box.is_open(), "auton ovella E avaa auton valikon")
		_ok(_opt("oma_auto_vaala", "auto_kajaaniin").get("enabled", false), "Vaalasta Kajaaniin")
		# --- Takaisin Kajaaniin ---
		cs.test_pysayta = {"auto_ajo": true}
		main._talk_choose("auto_kajaaniin")
		_ok(await _kunnes(func() -> bool: return cs.test_odottaa == "auto_ajo", 900.0), "ajo Kajaaniin: välianimaatio")
		await _frames(6)
		await _snap("12_ajo_kajaaniin")
		cs.test_pysayta.erase("auto_ajo")
		_ok(await _kunnes(func() -> bool: return not cs.busy and main.state == "in_kajaani", 1200.0), "perillä Kajaanissa")
		await _frames(20)
		_ok(oa.paikka == "kajaani" and oa.matkat == m0 + 2 and (not is_instance_valid(va) or va.is_queued_for_deletion()), "auto pois Vaalasta")
		var kb: StaticBody3D = oa._k.get("auto")
		_ok(kb != null and kb.visible, "auto Kajaanin aseman edessä")
		if kb != null:
			_ok(_paallekkain(kb).is_empty(), "aseman auto ei minkään päällä %s" % str(_paallekkain(kb)))
			_ok(k.walker.position.distance_to(kb.position) < 4.0, "pelaaja auton vieressä")
			await _snap_at("13_kajaanin_asema", _vapaa_kamera(k.to_global(kb.position + Vector3(0, 0.8, 0)), kb.global_basis),
				k.to_global(kb.position + Vector3(0, 0.8, 0)), 50.0)
	print("OA valmis, vikoja %d" % vikoja)
