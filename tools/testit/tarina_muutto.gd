extends Node
## Luku 8 Muutto ja loput (#170, docs/tarinarunko.md "Luku 8" ja "Loput", rikos/muutto_kajaani.gd). Ajo: aja.sh scene
## tarina_muutto [--nopea] (myös NIVEL_LOKI=1; TM_LOPUT=1,2,3,4,5,7k,7p rajaa ajettavat loput). Kuvat <polku>_tm_*.png.
## Tarkistaa: lopun valinta mittareista (taulukko, V-263 (2) aukko ja jäähtynyt ratsia), ovi ja rapun kyltti vasta luvun
## 7 jälkeen ja asunnon mukaan (Pohjolankatu 12 tai Sudenpolku 4), muuttoraha (viesti, lippu, edistyminen), kysymys ja
## kieltäytyminen, jokainen loppu kämpän ovella (kohtauksen vaiheet kuvina, rajaus laskettu, ei läpimenoja, otsikko,
## jälkikirjoitus vain lipulla, LOPPU päiväkirjaan, jatko: 1–3 Paapelista velka ja kuumuus nollassa, 4–6 kämpän ovelta
## ja ovi on koti), salainen loppu (Santun avaimet, suljettu valinta palaa, Kajaani -> 6, Paapeli -> 7 mökin pihalla),
## jatko tallennuksesta muuttoaamuna (kohtaus alusta) sekä tallennus ja vanha tallennus. Rivit TM, viat TESTI VIKA.

const Quests := preload("res://scripts/quests.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Muutto := preload("res://scripts/rikos/muutto_kajaani.gd")
const Cutscene := preload("res://scripts/cutscene.gd")
const Endings := preload("res://scripts/endings.gd")

var main
var vikoja := 0
var mk  # rikos/muutto_kajaani.gd


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("TM OK " + t)
	else:
		_vika(t)


func _t():
	return main.quests.tarina


func _shot_base() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7)
	return OS.get_user_data_dir().path_join("tarina_muutto.png")


func _path(suffix: String) -> String:
	return _shot_base().replace(".png", "_tm_" + suffix + ".png")


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await Ruutu.kuva(self, _path(suffix))
	print("kuva ", suffix)


func _snap_at(suffix: String, pos: Vector3, look: Vector3, fov := 50.0) -> void:
	var tc := Camera3D.new()
	tc.far = 3000.0
	tc.fov = fov
	main.add_child(tc)
	tc.look_at_from_position(pos, look, Vector3.UP)
	var prev := get_viewport().get_camera_3d()
	tc.current = true
	await _frames(6)
	await _snap(suffix)
	tc.queue_free()
	if prev != null:
		prev.current = true


## Odota ehtoa enintään sek sekuntia seinäkelloa (hidas kone: ruutumäärä ei kerro ajasta).
func _odota(ehto: Callable, sek: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while not ehto.call():
		if (Time.get_ticks_msec() - t0) / 1000.0 > sek:
			return false
		await get_tree().process_frame
	return true


func _line() -> String:
	return str(main._talk_box._line)


func _ids(who: String) -> Array:
	return main._talk_options(who).map(func(o: Dictionary) -> String: return o.id)


func _close_talk() -> void:
	if main._talk_box.is_open():
		main._talk_box.close()
	await _frames(3)


func _rivit() -> String:
	var d: Dictionary = main.quests.build(main.tilat.firsts, main.quest_flag, [], main.quest_progress, main.day)
	for c in d.chapters:
		if String(c.title).begins_with("8. Muutto"):
			return " | ".join((c.get("rows", []) as Array).map(func(r): return ("[x] " if r[1] else "[ ] ") + String(r[0]).left(48)))
	return "(luku 8 ei näy)"


## Kajaaniin (kadulle) kellonaikaan klo.
func _kajaaniin(klo: float) -> void:
	main.clock_min = klo
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	if main.state != "in_kajaani":
		main._enter_kajaani()
	await _frames(20)


## Kävelijä Kajaanin kadulla pisteeseen at (maailma), katse kohteeseen.
func _siirra(at: Vector3, katse: Vector3) -> void:
	var k: Node3D = main.kajaani
	var w: Node3D = k.walker
	var l: Vector3 = k.to_local(at)
	w.position = Vector3(l.x, k.h(l.x, l.z) + 0.3, l.z)
	var d := katse - at
	w.rotation.y = atan2(-d.x, -d.z)
	w.velocity = Vector3.ZERO
	for i in 8:
		await get_tree().physics_frame
	await _frames(4)


## Mittarit lopulle n (Muutto.valitse antaa n:n; 7 = salaisen lopun ehdot).
func _mittarit(n: int) -> void:
	var t = _t()
	var ve = main.rikos_osa("velka")
	var he = main.rikos_osa("helena")
	if he != null:
		he.lahtenyt = false
	if ve != null:
		ve.velka = 0
	t.aseta("kuumuus", 10.0)
	t.aseta_lippu("kamppa_ratsattu", false)
	t.aseta("helena", 30.0)
	t.aseta("luottamus", 40.0)
	t.aseta_lippu("tynnyrisauna_tehty", false)
	t.aseta_lippu("vaimo_normipaiva", false)
	t.aseta_lippu("open_pelattu", n == 7)  # Neittävän Open (rikos/porukka_open.gd) on yksi salaisen lopun ehdoista
	t.tie = {"rehellinen": 300.0}
	for id: String in Muutto.PAAPELIN_LEGENDAT:
		main.endings.counts.erase(id)
	match n:
		1:
			t.aseta("kuumuus", 95.0)
		2:
			if ve != null:
				ve.velka = 120
		3:
			t.tie = {"rehellinen": 100.0, "huume": 300.0}
		4:
			t.tie = {"rehellinen": 100.0, "harmaa": 100.0}
			t.aseta("helena", 65.0)
			t.aseta_lippu("vaimo_normipaiva")  # jälkikirjoitus näkyy
		5:
			t.aseta("helena", 65.0)  # V-263 (2): puhdas, Helena >= 60, luottamus < 70
		6:
			t.aseta("helena", 70.0)
			t.aseta("luottamus", 80.0)
		7:
			t.aseta("helena", 85.0)
			t.aseta("luottamus", 100.0)
			t.aseta_lippu("tynnyrisauna_tehty")
			for id: String in Muutto.PAAPELIN_LEGENDAT:
				main.endings.counts[id] = 1


## Luvun 7 tulos (toimeentulo ja asunto) talon mukaan.
func _luku7(talo: String) -> void:
	var t = _t()
	for l in ["tehdas_vuoro", "koju_paikka", "kuriiri_kamppa", "helena_ilmoitus", "kajaani_ilmoitus"]:
		t.aseta_lippu(l, false)
	if talo == "":
		return
	t.aseta_lippu("tehdas_vuoro")
	t.aseta_lippu("helena_ilmoitus" if talo == "keskusta" else "kajaani_ilmoitus")


## Ovi ja kyltti: kuva kadulta oven edestä.
func _ovi_kuva(nimi: String) -> void:
	var k: Node3D = main.kajaani
	var op: Dictionary = mk.oven_paikka()
	if op.is_empty():
		_vika("oven paikka puuttuu (%s)" % nimi)
		return
	var at: Vector3 = k.to_global(op.at)
	var out: Vector3 = (k.global_transform.basis * (op.out as Vector3)).normalized()
	var ovi: Vector3 = k.to_global(mk._ovi.position)
	await _snap_at(nimi, at + out * 4.5 + Vector3(0, 1.6, 0), ovi + Vector3(0, 1.5, 0), 50.0)
	var side := out.cross(Vector3.UP).normalized()
	# Kyltti on oven katoksen yllä (muutto_kajaani.gd KATOS_YLA): kamera niin ylhäällä ja kaukana, että katoksen
	# reuna (1,1 m seinästä, y 2,59) jää kyltin alareunan alle.
	var kyl: Node3D = mk._kyltti
	var kp: Vector3 = kyl.global_position if kyl != null else ovi + Vector3(0, 2.85, 0)
	await _snap_at(nimi + "_kyltti", ovi + out * 3.2 + side * 0.4 + Vector3(0, 2.8, 0), kp, 40.0)


## Ovelta muuttoon: kysymys, suostumus, yö Valjuksessa ja kohtaus (n = odotettu kohtaus, -7 = Santun avaimet).
func _muuta(n_odotettu: int) -> bool:
	main.money = 260.0
	main.kajaani.block_interact()
	var op: Dictionary = mk.oven_paikka()
	if op.is_empty():
		_vika("ovi puuttuu ennen muuttoa")
		return false
	var k: Node3D = main.kajaani
	await _siirra(k.to_global(op.at), k.to_global(mk._ovi.position))
	main._on_kajaani_acted("muutto_ovi")
	await _frames(3)
	_ok(main._talk_box.is_open() and _line() == Muutto.KYSYMYS and "muutto_kylla" in _ids("muutto"),
		"ovella kysymys '%s'" % _line())
	var d0: int = main.day
	var ot = main.rikos_osa("omakotitalo")
	# Oma talo (V-277): muuttoaamuna myös talon sähkö ja lainaerä (omakotitalo.gd aamu).
	var kulut: float = float(ot.LAMMITYS) + float(ot.ERA) if ot != null and ot.omistaja else 0.0
	main._talk_choose("muutto_kylla")
	await _frames(3)
	_ok(is_equal_approx(main.money, 60.0 - kulut), "muuttoraha maksettu (%.0f mk, talon kulut %.0f mk)" % [main.money, kulut])
	_ok(main.day == d0 + 1 and mk.muutto_day == main.day, "yö Valjuksessa: päivä %d, muuttopäivä %d" % [main.day, mk.muutto_day])
	_ok(_t().lippu("muutettu"), "lippu muutettu")
	var alkoi: bool = await _odota(func() -> bool: return main.cutscene.busy, 60.0)
	_ok(alkoi, "muuttoaamun kohtaus alkoi")
	return alkoi


## Kohtauksen vaiheet: pysäytys, rajaus, läpimenot ja kuvat. Palauttaa otsikkotekstin.
func _kohtaus(n: int, etuliite: String) -> String:
	var cs = main.cutscene
	var spec: Dictionary = Cutscene.LOPPU_KOHTAUS[n]
	var kohdat: Array = ["loppu_alku"]
	for i in (spec.repliikit as Array).size():
		kohdat.append("loppu_repliikki_%d" % i)
	if spec.otsikko != "":
		kohdat.append("loppu_otsikko")
	if spec.get("kortti", false):
		kohdat.append("loppu_kortti")
	for kk in kohdat:
		cs.test_pysayta[kk] = true
	var otsikko := ""
	for kk in kohdat:
		var tuli: bool = await _odota(func() -> bool: return cs.test_odottaa == kk, 600.0)
		_ok(tuli, "%s: kohtaus kohdassa %s" % [etuliite, kk])
		if not tuli:
			break
		await _frames(8)
		var cast: Dictionary = cs.tarina_loppu_cast
		if kk != "loppu_kortti":
			var ku: Dictionary = cast.get("kuvat", {}).get(kk, {})
			print("TM rajaus %s %s: %s" % [etuliite, kk, str(ku)])
			_ok(ku.get("ok", false), "%s: rajaus %s löytyi laskemalla" % [etuliite, kk])
		if kk == "loppu_alku":
			var hahmot: Array = cast.get("hahmot", [])
			_ok(hahmot.size() == (spec.hahmot as Array).size(), "%s: hahmoja %d" % [etuliite, hahmot.size()])
			for ch: Node3D in hahmot:
				var ll: int = Asento.solids(ch, cast.st.g, 1.5)
				_ok(ll == 0, "%s: %s ilman läpimenoja (%d)" % [etuliite, ch.name, ll])
			_ok((cast.get("laatikot", []) as Array).size() == 4, "%s: muuttolaatikot" % etuliite)
			if n == 6:
				_ok(cast.get("auto") != null and cast.get("tuoli") != null, "%s: Talbot kadulla ja nojatuoli" % etuliite)
		if kk == "loppu_repliikki_0" and spec.get("kassi", false):
			var kassi_ok: bool = await _odota(func() -> bool:
				var ks = cs.tarina_loppu_cast.get("kassi")
				return ks != null and is_instance_valid(ks) and ks.position.y < 0.3, 30.0)
			_ok(kassi_ok, "%s: kassi putosi maahan" % etuliite)
		if kk == "loppu_otsikko":
			otsikko = "%s\n%s" % [cs._title.text, cs._sub.text]
			_ok(cs._title.text.contains(spec.otsikko), "%s: otsikko '%s'" % [etuliite, cs._title.text])
		if kk == "loppu_kortti":
			_ok(cs._title.text.replace("\n", " ") == Cutscene.LOPPU_KORTTI and cs._fade.color.a > 0.95 \
				and cs._fade.size.x >= get_viewport().get_visible_rect().size.x - 1.0,
				"%s: kortti '%s' mustalla (häivytys %.2f, leveys %.0f)" % [etuliite, cs._title.text, cs._fade.color.a, cs._fade.size.x])
		await _snap("%s_%s" % [etuliite, kk])
		cs.test_pysayta.erase(kk)
	for kk in kohdat:
		cs.test_pysayta.erase(kk)
	var ohi: bool = await _odota(func() -> bool: return not cs.busy, 120.0)
	_ok(ohi, "%s: kohtaus päättyi" % etuliite)
	await _frames(10)
	return otsikko


## Jatko lopun jälkeen.
func _jatko(n: int, etuliite: String) -> void:
	var t = _t()
	_ok(mk.loppu == n and t.lippu("loppu_%d" % n) and t.lippu("loppu_nahty"), "%s: liput loppu_%d ja loppu_nahty" % [etuliite, n])
	_ok(main.endings.counts.has(Muutto.LOPPU_ID[n]), "%s: päiväkirjaan %s" % [etuliite, Endings.name_of(Muutto.LOPPU_ID[n])])
	_ok(Endings.is_loppu(Muutto.LOPPU_ID[n]) and Muutto.LOPPU_ID[n] in Endings.TARINA, "%s: tarinan loppu" % etuliite)
	_ok(mk.muutto_day == -1, "%s: muuttopäivä kuitattu" % etuliite)
	if n in [1, 2, 3, 7]:
		var ve = main.rikos_osa("velka")
		_ok(main.state == "ulkona" and not main.kajaani.visible, "%s: jatko Paapelista (%s)" % [etuliite, main.state])
		var porch: Vector3 = main.mokki.porch_pos(0.9)
		var wp: Vector3 = main.walker_out.global_position
		_ok(Vector2(wp.x, wp.z).distance_to(Vector2(porch.x, porch.z)) < 3.0, "%s: herätys mökin kuistilla (%.1f m)" % [etuliite,
			Vector2(wp.x, wp.z).distance_to(Vector2(porch.x, porch.z))])
		if n != 7:
			_ok((ve == null or ve.velka == 0) and t.arvo("kuumuus") == 0.0, "%s: velka %s ja kuumuus %.0f nollassa" % [etuliite,
				str(ve.velka if ve != null else 0), t.arvo("kuumuus")])
		_ok(not mk.muutettu and mk.talo == "", "%s: kämppä ei jäänyt kodiksi" % etuliite)
	else:
		_ok(main.state == "in_kajaani" and mk.muutettu, "%s: jatko Kajaanista kämpän ovelta (%s)" % [etuliite, main.state])
		var k: Node3D = main.kajaani
		var op: Dictionary = mk.oven_paikka()
		var wl: Vector3 = k.walker.position
		var d: float = Vector2(wl.x, wl.z).distance_to(Vector2(op.at.x, op.at.z)) if not op.is_empty() else 99.0
		_ok(d < 2.5, "%s: kävelijä oven edessä (%.1f m)" % [etuliite, d])
		var eteen: Vector3 = -k.walker.global_transform.basis.z
		var ulos: Vector3 = (k.global_transform.basis * (op.out as Vector3)) if not op.is_empty() else Vector3.ZERO
		_ok(eteen.dot(ulos) > 0.5, "%s: kasvot kadulle (%.2f)" % [etuliite, eteen.dot(ulos)])
		# HUD:ia ei tarkisteta: aja.sh antaa --nohud, jolloin main.gd piilottaa sen joka ruudussa.
		_ok(k.walker.visible and k.walker.controls_enabled and not k.busy and not main.cutscene.busy,
			"%s: ohjaus palasi (näkyy %s, ohjaus %s, busy %s, tila %s)" % [etuliite, k.walker.visible,
			k.walker.controls_enabled, k.busy, main.state])
		await _snap(etuliite + "_jatko")
		main.kajaani.block_interact()
		main._on_kajaani_acted("muutto_ovi")
		await _frames(2)
		_ok(str(main._msg.text) == Muutto.KOTI and not main._talk_box.is_open(), "%s: ovi on koti ('%s')" % [etuliite, main._msg.text])
		# V-271: ovesta kämpän sisätilaan (kamppa_interior.gd "kerrostalo"), kalusteet Vaalan kämpästä, ja takaisin ovelle.
		_ok(main.state == "in_talo" and main.talo_int.variant == "kerrostalo", "%s: kämpän sisätila (tila %s, %s)" % [etuliite,
			main.state, main.talo_int.variant if main.talo_int != null else "-"])
		if main.state == "in_talo":
			await _frames(6)
			# V-648: loppu 6 = Helena kotona ja ovi toiseen huoneeseen (kaks huonetta ja keittiö), muissa lopuissa Helenaa ei ole.
			var he: Node3D = main.talo_int.guest_at("ikkuna")
			_ok((he != null) == (n == 6), "%s: Helena kotona %s" % [etuliite, he != null])
			_ok(main.talo_int.spots.has("makuuhuone") == (mk.talo == "keskusta"), "%s: makuuhuoneen ovi (talo %s)" % [etuliite, mk.talo])
			if he != null:
				_ok(load("res://tools/testit/asento.gd").solids(he, main.talo_int) == 0, "%s: Helena ei mene kalusteiden sisään" % etuliite)
			main._hud.visible = true
			main._msg_queue.push_front(["Aamun vanha viesti", 4.0, main._awake_min(), -1.0, "", Callable()])
			mk._jatkuu()
			_ok(str(main._msg.text).begins_with("Normipäivä jatkuu"), "%s: lopun viesti heti ('%s')" % [etuliite, main._msg.text])
			if n == 6:
				await _snap(etuliite + "_kamppa_sisa")
				# Sängyllä päivä vaihtuu, ja aamu alkaa kämpästä (ei Valjuksesta eikä Vaalasta).
				var d0: int = main.day
				main._on_talo_acted("sanky")
				if main._item_menu.is_open() and main._menu_mode == "helena_yo":
					main._item_menu.visible = false
					main._item_menu.chosen.emit("nuku")  # Helena kotona: sänky kysyy ensin
				var t0 := Time.get_ticks_msec()
				while (main.day == d0 or main.state != "in_talo" or main.cutscene.busy) and Time.get_ticks_msec() - t0 < 90000:
					await get_tree().process_frame
				_ok(main.day == d0 + 1 and main.state == "in_talo" and main.talo_int.variant == "kerrostalo",
					"%s: aamu kämpästä (päivä %d -> %d, tila %s)" % [etuliite, d0, main.day, main.state])
				await _frames(6)
				await _snap(etuliite + "_kamppa_aamu")
			main._on_talo_exited()
			await _frames(3)
			var wl2: Vector3 = k.walker.position
			var d2: float = Vector2(wl2.x, wl2.z).distance_to(Vector2(op.at.x, op.at.z)) if not op.is_empty() else 99.0
			_ok(main.state == "in_kajaani" and d2 < 2.5, "%s: ulos kämpän ovelle (%s, %.1f m)" % [etuliite, main.state, d2])


## Muutto-osa alkutilaan seuraavaa loppua varten (kuten uusi kierros).
func _nollaa() -> void:
	mk.load_from(ConfigFile.new())
	for l in ["muuttoraha", "muutettu", "loppu_nahty"]:
		_t().aseta_lippu(l, false)


func _ajetaan(nimi: String) -> bool:
	var e := OS.get_environment("TM_LOPUT")
	return e == "" or nimi in e.split(",")


func run() -> void:
	var t0 := 0.0
	while (main.state != "ulkona" or main.cutscene.busy) and t0 < 60.0:
		await get_tree().create_timer(0.1).timeout
		t0 += 0.1
	var lahteet = main.quests.tarina.lahteet
	main.quests = Quests.new()
	main.quests.tarina.lahteet = lahteet
	main.tilat.firsts = []
	var counts0: Dictionary = main.endings.counts.duplicate()
	mk = main.rikos_osa("muutto_kajaani")
	if mk == null:
		_vika("rikos/muutto_kajaani.gd puuttuu RIKOS_OSAT-listasta")
		return
	_nollaa()
	# --- Lopun valinta mittareista (docs/tarinarunko.md "Loput").
	var taulu := [
		[{"kuumuus": 95.0, "tie": "puhdas", "helena": 90.0, "luottamus": 100.0}, 1, "kuumuus 95 voittaa kaiken"],
		[{"kuumuus": 55.0, "ratsattu": true}, 1, "ratsattu ja kuumuus 55"],
		[{"kuumuus": 30.0, "ratsattu": true, "tie": "puhdas", "helena": 20.0}, 5, "ratsattu, mutta jäähtynyt (30)"],
		[{"velka": 50, "tie": "pimea"}, 2, "velka ennen pimeää tietä"],
		[{"tie": "pimea", "helena": 90.0, "luottamus": 100.0}, 3, "pimeä tie"],
		[{"tie": "puhdas", "helena": 85.0, "luottamus": 100.0, "tynnyrisauna": true, "legendat": true, "open": true}, 7, "salainen loppu"],
		[{"tie": "harmaa", "helena": 85.0, "luottamus": 100.0, "tynnyrisauna": true, "legendat": true, "open": true}, 7, "salainen myös harmaalla"],
		[{"tie": "puhdas", "helena": 85.0, "luottamus": 100.0, "tynnyrisauna": true, "legendat": false, "open": true}, 6, "ilman legendoja 6"],
		[{"tie": "puhdas", "helena": 85.0, "luottamus": 100.0, "tynnyrisauna": true, "legendat": true, "open": false}, 6, "ilman Neittävän Openia 6"],
		[{"tie": "puhdas", "helena": 65.0, "luottamus": 75.0}, 6, "normipäivä"],
		[{"tie": "harmaa", "helena": 65.0, "luottamus": 90.0}, 4, "harmaa mies"],
		[{"tie": "puhdas", "helena": 65.0, "luottamus": 50.0}, 5, "V-263 (2) aukko: puhdas, Helena 65, luottamus 50"],
		[{"tie": "harmaa", "helena": 30.0}, 5, "harmaa ilman Helenaa"],
		[{}, 5, "tyhjä"],
	]
	for r: Array in taulu:
		var n: int = Muutto.valitse(r[0])
		_ok(n == r[1], "valinta %s -> %d (%d)" % [r[2], r[1], n])
	for n in [1, 2, 3, 4, 5, 6, 7]:
		_mittarit(n)
		_ok(Muutto.valitse(mk.arvot()) == n, "testin mittarit lopulle %d (%s)" % [n, str(mk.arvot())])
	_mittarit(6)
	main.rikos_osa("helena").lahtenyt = true
	_ok(mk.arvot().helena == 0.0 and Muutto.valitse(mk.arvot()) == 5, "Helena lähtenyt: Helena 0 -> loppu 5")
	main.rikos_osa("helena").lahtenyt = false
	# --- Ovi vasta luvun 7 jälkeen.
	_luku7("")
	main.money = 50.0
	await _kajaaniin(10.0 * 60.0)
	await _frames(10)
	_ok(not main.kajaani.spots.has("muutto_ovi") and not mk.luku7_tehty(), "ennen luvun 7 loppua ei muuttoovea")
	_ok(not _rivit().contains("[x]"), "luku 8 kesken: %s" % _rivit())
	_luku7("lehtikangas")
	await _frames(10)
	_ok(mk.luku7_tehty() and mk.asunnon_talo() == "lehtikangas", "Valjuksen ilmoitus: Lehtikangas")
	_ok(main.kajaani.spots.has("muutto_ovi") and mk._ovi_talo == "lehtikangas", "ovi Sudenpolulla")
	if mk._ovi != null:
		await _ovi_kuva("ovi_lehtikangas")
	_luku7("keskusta")
	await _frames(10)
	_ok(mk.asunnon_talo() == "keskusta" and mk._ovi_talo == "keskusta", "Helenan ilmoitus: ovi Pohjolankadulle")
	var kyltti := ""
	if mk._ovi != null:
		for c in mk._ovi.find_children("*", "Label3D", true, false):
			kyltti = (c as Label3D).text
		await _ovi_kuva("ovi_keskusta")
	_ok(kyltti.contains("Pohjolankatu 12"), "rapun kyltti '%s'" % kyltti)
	print("TM luku 8: %s" % _rivit())
	# --- Raha ja kysymys.
	var op: Dictionary = mk.oven_paikka()
	if not op.is_empty():
		await _siirra(main.kajaani.to_global(op.at), main.kajaani.to_global(mk._ovi.position))
	var vihje: String = str(main.kajaani.spots.get("muutto_ovi", [0, ""])[1])
	_ok(vihje.contains("Pohjolankatu 12"), "puhepisteen vihje '%s'" % vihje)
	main.kajaani.block_interact()
	main._on_kajaani_acted("muutto_ovi")
	await _frames(2)
	_ok(str(main._msg.text).contains("200") and not main._talk_box.is_open(), "rahaa ei ole: '%s'" % main._msg.text)
	_ok(not _t().lippu("muuttoraha") and mk.progress("muuttoraha") == "50 / 200 mk", "edistyminen %s" % mk.progress("muuttoraha"))
	main.money = 230.0
	await _frames(6)
	_ok(_t().lippu("muuttoraha") and main.quest_progress("muuttoraha") == "200 / 200 mk", "muuttoraha koossa (lippu, %s)" %
		main.quest_progress("muuttoraha"))
	main.kajaani.block_interact()
	main._on_kajaani_acted("muutto_ovi")
	await _frames(3)
	_ok(main._talk_box.is_open() and _line() == Muutto.KYSYMYS, "kysymys '%s'" % _line())
	await _snap("kysymys")
	_ok(_ids("muutto") == ["muutto_kylla", "muutto_ei"] or _ids("muutto").slice(0, 2) == ["muutto_kylla", "muutto_ei"],
		"valinnat %s" % str(_ids("muutto")))
	main._talk_choose("muutto_ei")
	await _frames(3)
	_ok(not main._talk_box.is_open() and is_equal_approx(main.money, 230.0) and mk.muutto_day == -1, "kieltäytyminen ei maksa")
	print("TM luku 8: %s" % _rivit())
	# --- Loput.
	var kierrokset: Array = [[1, "1"], [2, "2"], [3, "3"], [5, "5"], [-7, "7k"], [-7, "7p"]]
	for kr: Array in kierrokset:
		var nimi: String = kr[1]
		if not _ajetaan(nimi):
			continue
		var n: int = kr[0]
		print("TM --- loppu %s" % nimi)
		_nollaa()
		if main.state != "in_kajaani":
			await _kajaaniin(10.0 * 60.0)
		_luku7("keskusta")
		_mittarit(7 if n == -7 else n)
		var ot = main.rikos_osa("omakotitalo")
		if ot != null:  # V-277: talo lopuissa 1 (pankille) ja 5 (jää), muissa ei taloa
			ot.load_from(ConfigFile.new())
			if nimi in ["1", "5"]:
				ot.omistaja = true
				ot.laina = 4000.0
		await _frames(6)
		if not await _muuta(n):
			await _close_talk()
			continue
		if n != -7:
			var ots: String = await _kohtaus(n, "l%d" % n)
			_ok(not ots.contains(Cutscene.LOPPU_VAIMO), "l%d: ei jälkikirjoitusta ilman lippua" % n)
			await _odota(func() -> bool: return main.state in ["ulkona", "in_kajaani"] and not main.cutscene.busy, 120.0)
			await _frames(30)
			await _jatko(n, "l%d" % n)
			if ot != null and nimi == "1":
				_ok(not ot.omistaja and ot.laina == 0.0, "l1: talo meni pankille (omistaja %s, laina %.0f)" % [ot.omistaja, ot.laina])
			elif ot != null and nimi == "5":
				_ok(ot.omistaja and main._kajaani_koti() == "talo", "l5: talo jäi, ja aamut alkavat talosta (%s)" % main._kajaani_koti())
				ot.load_from(ConfigFile.new())
			continue
		# Salainen loppu: Santtu tuo avaimet.
		await _kohtaus(-7, "l7_avaimet" if nimi == "7k" else "l7b_avaimet")
		var auki: bool = await _odota(func() -> bool: return main._talk_box.is_open(), 30.0)
		_ok(auki and _line() == Muutto.SANTTU_AVAIMET, "Santun avaimet: '%s'" % _line())
		_ok(_ids("santtu_avaimet") == ["muutto_kajaani", "muutto_paapeli"], "avainten valinnat %s" % str(_ids("santtu_avaimet")))
		_ok(mk.loppu != 7 and not _t().lippu("loppu_nahty"), "valinta ennen lopun kirjausta")
		if nimi == "7k":
			if not "talbot_maalattu" in main.tilat.firsts:
				main.tilat.firsts.append("talbot_maalattu")  # loppu 6: Masan Talbot kadulla
			await _snap("l7_avaimet_valinta")
			await _close_talk()
			var takaisin: bool = await _odota(func() -> bool: return main._talk_box.is_open(), 10.0)
			_ok(takaisin and _line() == Muutto.SANTTU_AVAIMET, "suljettu valinta palaa")
			main._talk_choose("muutto_kajaani")
			await _frames(3)
			await _kohtaus(6, "l6")
			await _odota(func() -> bool: return main.state == "in_kajaani" and not main.cutscene.busy, 120.0)
			await _frames(30)
			await _jatko(6, "l6")
		else:
			main._talk_choose("muutto_paapeli")
			await _frames(3)
			var paapeli: bool = await _odota(func() -> bool: return main.cutscene.busy and not main.kajaani.visible, 120.0)
			_ok(paapeli, "isännän kohtaus alkoi Paapelissa")
			# Kohtaus piilottaa mökin Santun vasta häivytyksen (0,5 s) jälkeen (cutscene.gd tarina_loppu).
			var santtu_piilossa: bool = await _odota(func() -> bool:
				for nd in main.mokki.santtu_nodes():
					if nd != null and nd.visible:
						return false
				return true, 5.0)
			_ok(santtu_piilossa, "Santtu lähti: ei mökin Santtua kohtauksessa")
			await _kohtaus(7, "l7")
			await _odota(func() -> bool: return main.state == "ulkona" and not main.cutscene.busy, 120.0)
			await _frames(30)
			await _jatko(7, "l7")
	# --- Loppu 4: jatko tallennuksesta muuttopäivän aamuna (kohtaus alusta, ei kesken) ja jälkikirjoitus.
	if _ajetaan("4"):
		print("TM --- loppu 4 (tallennuksesta)")
		_nollaa()
		if main.state != "in_kajaani":
			await _kajaaniin(8.0 * 60.0)
		_luku7("keskusta")
		_mittarit(4)
		var cfg := ConfigFile.new()
		cfg.set_value("rikos_muutto_kajaani", "muutto_day", main.day)
		cfg.set_value("rikos_muutto_kajaani", "talo", "keskusta")
		mk.load_from(cfg)
		_ok(mk.muutto_day == main.day and not mk._seq, "tallennus: muuttopäivä tänään")
		var alkoi: bool = await _odota(func() -> bool: return main.cutscene.busy, 30.0)
		_ok(alkoi, "muuttoaamun kohtaus käynnistyi tallennuksesta")
		if alkoi:
			var ots: String = await _kohtaus(4, "l4")
			_ok(ots.contains(Cutscene.LOPPU_VAIMO), "l4: jälkikirjoitus lipulla vaimo_normipaiva")
			await _odota(func() -> bool: return main.state == "in_kajaani" and not main.cutscene.busy, 120.0)
			await _frames(30)
			await _jatko(4, "l4")
	print("TM luku 8: %s" % _rivit())
	# --- Tallennus.
	var c2 := ConfigFile.new()
	mk.muutettu = true
	mk.loppu = 4
	mk.talo = "keskusta"
	mk.muutto_day = -1
	mk.save_to(c2)
	mk.load_from(ConfigFile.new())
	_ok(not mk.muutettu and mk.loppu == 0 and mk.talo == "" and mk.muutto_day == -1, "vanha tallennus: oletukset")
	mk.load_from(c2)
	_ok(mk.muutettu and mk.loppu == 4 and mk.talo == "keskusta", "lataus: muutettu, loppu 4, keskusta")
	# Päiväkirjan loput takaisin (yhteinen testitallennus).
	main.endings.counts = counts0
	print("TM valmis, vikoja %d" % vikoja)
