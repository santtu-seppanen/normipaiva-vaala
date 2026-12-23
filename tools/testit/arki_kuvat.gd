extends Node
## Luku 1 Arki (#161), osa B: välikohtausten kuvat ja tarkistukset. Ajo: tools/testit/aja.sh scene arki_kuvat
## 1. Ääni (K9): jokaisella LOYLY_JUTTU- ja KUISTI_JUTTU-repliikillä on tiiviste hakemisto.jsonissa oikeassa
##    ryhmässä (santtu/ tai pelaaja/) ja mp3-tiedosto.
## 2. Ensimmäiset löylyt Santun kanssa (sauna_relax + LOYLY_JUTTU): aloitus, keskustelun alku, nauru, viimeinen repliikki
##    ja loppu; molempien päät kuvassa keskustelun ajan (unproject), repliikkien järjestys ja valojen palautus (K10).
## 3. Kuistin iltaruoka (kuisti_ilta) kalalla ja makkaralla: aloitus, keskikohta, haukku, loppu; suurennokset ruoasta ja
##    kasvoista, ruoan koko ruudulla (>= 40 px), kärjen etäisyys suuhun haukatessa, istujien läpimenot (Asento.solids) ja
##    istuma (Asento.seat_report).
## Kuvat --shot-kansioon (shot_dir). Vikarivit "TESTI VIKA ...".

const ArkiRepliikit := preload("res://scripts/arki_repliikit.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Pose := preload("res://scripts/pose.gd")

var main
var shot_dir := "user://arki_kuvat"
var viat := 0


func _vika(t: String) -> void:
	viat += 1
	print("TESTI VIKA ", t)


func _odota(n: int) -> void:
	for i in n:
		await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").piirra(self)


func _kuva(nimi: String) -> Image:
	await _odota(2)
	var img: Image = await load("res://tools/testit/ruutu.gd").otos(self)
	img.save_png(shot_dir.path_join(nimi + ".png"))
	print("kuva ", nimi)
	return img


## Suurennos: ruudun kohta px, puolikoko r px, kolminkertaisena.
func _zoom(img: Image, px: Vector2, r: int, nimi: String) -> void:
	var rect := Rect2i(Vector2i(px) - Vector2i(r, r), Vector2i(r * 2, r * 2)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if rect.size.x < 8 or rect.size.y < 8:
		_vika("%s: suurennoksen kohta ruudun ulkopuolella (%s)" % [nimi, px])
		return
	var c := img.get_region(rect)
	c.resize(rect.size.x * 3, rect.size.y * 3, Image.INTERPOLATE_LANCZOS)
	c.save_png(shot_dir.path_join(nimi + ".png"))
	print("kuva ", nimi)


## Odottaa, kunnes ehto täyttyy (enintään sec s pelin reaaliajassa).
func _kunnes(ehto: Callable, sec: float, mita: String) -> bool:
	var t0 := Time.get_ticks_msec()
	while not ehto.call():
		if Time.get_ticks_msec() - t0 > sec * 1000.0:
			_vika("aikaraja: " + mita)
			return false
		await get_tree().process_frame
	return true


func _paa_ruudulla(cam: Camera3D, ch: Node3D, nimi: String, kuva: String) -> void:
	var p: Vector3 = ch.to_global(ch.bone_position("Head"))
	var s := cam.unproject_position(p)
	var size := get_viewport().get_visible_rect().size
	var ok := not cam.is_position_behind(p) and s.x > 20 and s.x < size.x - 20 and s.y > 20 and s.y < size.y * 0.72
	print("PAA %s %s: ruudulla (%.0f, %.0f) %s" % [kuva, nimi, s.x, s.y, "ok" if ok else "EI"])
	if not ok:
		_vika("%s: %s:n pää ei ole kuvassa (tekstityksen yllä)" % [kuva, nimi])


func run() -> void:
	DirAccess.make_dir_recursive_absolute(shot_dir)
	_aanet()
	main.mokki.ensure_built()
	# Kuten pelin kutsujat (main.gd _sauna_cutscene, _kuisti_ilta): tila välianimaatioksi, ettei pelin logiikka
	# (paperikartan avaus, Santun kävely, vihjeet) käynnisty kuvien aikana.
	main.state = "cutscene"
	main.player.controls_enabled = false
	main._hud.visible = false
	await _odota(20)
	await _loylyt()
	for ruoka in ["kala", "makkara"]:
		await _kuisti(ruoka)
	print("ARKI_KUVAT valmis, vikoja %d" % viat)


# --- 1. äänet ---------------------------------------------------------------------------------------------------

func _aanet() -> void:
	var idx: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/aanet/hakemisto.json"))
	# Esittelykävely (ESITTELY) poistettiin ensimmäisen illan uudistuksessa; uusien iltarepliikkien äänet: V-329.
	var rivit: Array = []
	rivit.append_array(ArkiRepliikit.LOYLY_JUTTU)
	rivit.append_array(ArkiRepliikit.KUISTI_JUTTU)
	var puuttuu := 0
	for r in rivit:
		var key: String = "%s/%s" % [r[0], Sfx.voice_key(r[1])]
		var mp3 := "res://assets/aanet/%s.mp3" % key
		if idx.get(key, "") != r[1] or not ResourceLoader.exists(mp3):
			puuttuu += 1
			_vika("ääni puuttuu: %s \"%s\"" % [key, r[1]])
		elif Sfx.voice_length(r[0], r[1]) <= 0.0:
			puuttuu += 1
			_vika("ääni ei soi (pituus 0): %s" % key)
	print("AANET %d/%d repliikillä ääni" % [rivit.size() - puuttuu, rivit.size()])


# --- 2. löylyt --------------------------------------------------------------------------------------------------

func _loylyt() -> void:
	var cs = main.cutscene
	var sun_e: float = cs.sun.light_energy
	var amb_e: float = cs.env.ambient_light_energy
	var valmis := [false]
	cs.test_hold = true
	var palautettu := [0.0, 0.0]
	cs.sauna_relax(main.mokki.sauna_frame(), false, func() -> void:
		valmis[0] = true
		palautettu[0] = cs.sun.light_energy
		palautettu[1] = cs.env.ambient_light_energy, {}, true, main.mokki.santtu_nodes(),
		ArkiRepliikit.LOYLY_JUTTU)
	var sub: Label = cs._sub
	var cam: Camera3D = cs._cam
	await _kunnes(func() -> bool: return cs._title.text == "SAVUSAUNA", 10.0, "löylyjen otsikko")
	await get_tree().create_timer(1.2).timeout
	await _kuva("loyly_aloitus")
	# Repliikit järjestyksessä: tekstitys vaihtuu, odotetaan jokaista.
	var nimet := ["juttu1", "juttu2", "juttu3", "nauru", "viimeinen"]
	for i in ArkiRepliikit.LOYLY_JUTTU.size():
		var l: Array = ArkiRepliikit.LOYLY_JUTTU[i]
		var want := "%s: \"%s\"" % [ArkiRepliikit.nimi(l[0]), l[1]]
		if not await _kunnes(func() -> bool: return sub.text == want, 40.0, "löylyrepliikki %d" % (i + 1)):
			cs.test_hold = false
			return
		await get_tree().create_timer(0.6 if i != 3 else 0.35).timeout  # nauru: keskellä hytkettä
		var img := await _kuva("loyly_" + nimet[i])
		var st: Dictionary = cs.sauna_cast.get("st", {})
		var s: Node3D = st.get("santtu")
		var hero: Node3D = cs.sauna_cast.get("hero")
		if s == null:
			_vika("Santtu ei istu löylyissä keskustelun aikana")
		else:
			_paa_ruudulla(cam, s, "Santtu", "loyly_" + nimet[i])
			_paa_ruudulla(cam, hero, "pelaaja", "loyly_" + nimet[i])
			if i == 0:
				_zoom(img, cam.unproject_position((hero.to_global(hero.bone_position("Head")) + s.to_global(s.bone_position("Head"))) / 2.0),
					200, "loyly_kasvot")
	await _kunnes(func() -> bool: return sub.text.begins_with("Hörppy"), 30.0, "löylyjen hörppy keskustelun jälkeen")
	await get_tree().create_timer(2.0).timeout
	await _kuva("loyly_loppu")
	cs.test_hold = false
	await _kunnes(func() -> bool: return valmis[0], 10.0, "löylyjen done")
	await _odota(3)
	if not is_equal_approx(palautettu[0], sun_e) or not is_equal_approx(palautettu[1], amb_e):
		_vika("löylyjen valot eivät palautuneet (%.3f/%.3f vs %.3f/%.3f)" % [palautettu[0], palautettu[1], sun_e, amb_e])
	await get_tree().create_timer(1.0).timeout
	if cs.busy:
		_vika("löylyt: cutscene.busy jäi päälle")


# --- 3. kuisti --------------------------------------------------------------------------------------------------

func _lay() -> Dictionary:
	var m = main.mokki
	if m.has_method("kuisti_lay"):
		return m.kuisti_lay()
	# A:n kuisti_lay puuttuu vielä: arkkitehtuurin mitoilla (mökin kehys, kansi + 0,62, istuin + 0,47).
	print("KUISTI ei tarkistettu: kuisti_lay puuttuu, arvioitu asettelu")
	var d: float = m.h(m.COTTAGE_LOCAL.x, m.COTTAGE_LOCAL.y) + 0.62
	var f: Transform3D = m.global_transform
	return {"frame": f, "hero": f * Vector3(1.08, d + 0.05, 3.05), "santtu": f * Vector3(1.92, d + 0.05, 3.05),
		"face": (f.basis * Vector3(0, 0, 1)).normalized(), "deck_y": (f * Vector3(0, d, 0)).y, "seat_y": (f * Vector3(0, d + 0.47, 0)).y}


func _kuisti(ruoka: String) -> void:
	var cs = main.cutscene
	main.clock_min = 21.0 * 60.0
	await _odota(3)
	var sun_e: float = cs.sun.light_energy
	var valmis := [false]
	var lay := _lay()
	cs.test_hold = true
	var palautettu := [0.0]  # valo done-hetkellä (sen jälkeen päivän rytmi jatkaa säätöä kellon mukaan)
	cs.kuisti_ilta(lay, ruoka, ArkiRepliikit.KUISTI_JUTTU, func() -> void:
		valmis[0] = true
		palautettu[0] = cs.sun.light_energy,
		main.mokki.santtu_nodes())
	var cam: Camera3D = cs._cam
	var sub: Label = cs._sub
	var p := "kuisti_%s_" % ruoka
	await _kunnes(func() -> bool: return cs._title.text == "ILTA KUISTILLA", 10.0, "kuistin otsikko")
	await get_tree().create_timer(1.6).timeout
	var cast: Dictionary = cs.kuisti_cast
	var hero: Node3D = cast.hero
	var santtu: Node3D = cast.santtu
	var food: Node3D = cast.food
	var st: Dictionary = cast.st
	var img := await _kuva(p + "aloitus")
	_paa_ruudulla(cam, hero, "pelaaja", p + "aloitus")
	_paa_ruudulla(cam, santtu, "Santtu", p + "aloitus")
	# Istuma ja läpimenot levossa (ruoka sylissä).
	var front: Vector3 = lay.face
	print("ISTUMA %s pelaaja:" % ruoka)
	Asento.seat_report(hero, cs._props, lay.seat_y, lay.deck_y, front)
	print("ISTUMA %s Santtu:" % ruoka)
	Asento.seat_report(santtu, cs._props, lay.seat_y, lay.deck_y, front)
	var lapi: int = Asento.solids(hero, cs._props) + Asento.solids(santtu, cs._props)
	print("LAPIMENOT %s levossa: %d" % [ruoka, lapi])
	# Keskikohta: Santun ensimmäinen repliikki kuistilla (ruoka sylissä, kaksi kolmasosaa jäljellä), sitten haukut.
	var sl: Array = ArkiRepliikit.KUISTI_JUTTU[0]
	var haukut := 1
	await _kunnes(func() -> bool: return st.suulla >= 1, 20.0, "%s haukku 1" % ruoka)
	await _haukku_mitta(ruoka, 1, food, cast)
	await _kunnes(func() -> bool: return sub.text == "Santtu: \"%s\"" % sl[1], 30.0, "kuistin Santun repliikki")
	await get_tree().create_timer(1.0).timeout
	img = await _kuva(p + "keskikohta")
	_paa_ruudulla(cam, hero, "pelaaja", p + "keskikohta")
	_paa_ruudulla(cam, santtu, "Santtu", p + "keskikohta")
	var pit: float = 0.235 if ruoka == "kala" else 0.15
	var px := cam.unproject_position(food.global_position).distance_to(
		cam.unproject_position(food.global_transform * Vector3(0, 0, -pit)))
	print("RUOKA %s keskikohta: ehjän ruoan pituus ruudulla %.0f px" % [ruoka, px])
	if px < 40.0:
		_vika("%s: ruoka ruudulla vain %.0f px" % [ruoka, px])
	_zoom(img, cam.unproject_position(food.global_transform * Vector3(0, 0, -pit * 0.4)), 140, p + "ruoka_suurennos")
	_zoom(img, cam.unproject_position(hero.to_global(hero.bone_position("Head"))), 140, p + "kasvot")
	print("LAPIMENOT %s keskikohta: %d" % [ruoka, Asento.solids(hero, cs._props) + Asento.solids(santtu, cs._props)])
	await _kadet(cs, santtu, hero, p)
	for b in [2, 3]:
		await _kunnes(func() -> bool: return st.suulla == b, 30.0, "%s haukku %d" % [ruoka, b])
		await _haukku_mitta(ruoka, b, food, cast)
		if b == 2:
			img = await _kuva(p + "haukku")
			_zoom(img, cam.unproject_position(cast.mouth), 150, p + "haukku_suurennos")
			print("LAPIMENOT %s haukatessa: %d" % [ruoka, Asento.solids(hero, cs._props)])
		haukut += 1
	print("HAUKUT %s: %d" % [ruoka, haukut])
	await _kunnes(func() -> bool: return sub.text.begins_with("Ilta hämärtyy"), 30.0, "kuistin loppu")
	await get_tree().create_timer(2.6).timeout
	await _kuva(p + "loppu")
	cs.test_hold = false
	await _kunnes(func() -> bool: return valmis[0], 10.0, "kuistin done")
	await _odota(3)
	if not is_equal_approx(palautettu[0], sun_e):
		_vika("kuistin valo ei palautunut (%.3f vs %.3f)" % [palautettu[0], sun_e])
	await get_tree().create_timer(1.0).timeout


## Vapaat kädet polvilla (V-208): Santun kädet ja pelaajan vasen lähikuvina edestä, sivulta ja ylhäältä väliaikaisella
## kameralla, ja kämmenen ja sormien alin rako reiden pintaan (Pose.limb_points, kuten Pose._fit_hands).
func _kadet(cs, santtu: Node3D, hero: Node3D, p: String) -> void:
	var old_cam: Camera3D = get_viewport().get_camera_3d()
	var cam := Camera3D.new()
	cam.fov = 30.0
	cs._props.add_child(cam)
	cam.current = true
	for e in [[santtu, ["_l", "_r"], "santtu"], [hero, ["_l"], "pelaaja"]]:
		var ch: Node3D = e[0]
		var leg := Pose.limb_points(ch, ch, ["thigh_l", "thigh_r", "calf_l", "calf_r"])
		var mid := Vector3.ZERO
		for lr: String in e[1]:
			var names := []
			for i in ch.skeleton.get_bone_count():
				var bn: String = ch.skeleton.get_bone_name(i)
				if bn.ends_with(lr) and bn.get_slice("_", 0) in ["hand", "thumb", "index", "middle", "ring", "pinky"]:
					names.append(bn)
			var gap := INF
			for q in Pose.limb_points(ch, ch, names):
				var top := Pose.top_y(leg, q, 0.03)
				if top > -INF:
					gap = minf(gap, q.y - top)
			print("KADET %s %s%s: käden alin rako reiteen %.3f m" % [p, e[2], lr, gap])
			mid += ch.to_global(ch.bone_position("hand" + lr))
		mid /= float(e[1].size())
		var fwd: Vector3 = -ch.global_basis.z
		var right: Vector3 = ch.global_basis.x * (1.0 if e[1].has("_r") else -1.0)  # sivukuva käden puolelta
		var d := 0.55 if e[1].size() == 2 else 0.45
		for v in [["edesta", fwd * d + Vector3(0, d * 0.3, 0), Vector3.UP], ["sivulta", right * d + Vector3(0, d * 0.2, 0), Vector3.UP],
				["ylhaalta", Vector3(0, d * 0.8, 0) + fwd * d * 0.35, fwd]]:
			cam.look_at_from_position(mid + v[1], mid, v[2])
			await _kuva("%skadet_%s_%s" % [p, e[2], v[0]])
	if old_cam != null:
		old_cam.current = true
	cam.queue_free()


## Mittaus haukun hetkellä (st.suulla asetettu tweenin lopussa). Kaksi ruutua odotusta: suulla-lippu nousee tweenin
## käsittelyssä ruudun lopussa, ja kuisti_ilta:n upd (process_frame) ja luuston IK vievät käden suulle vasta seuraavissa
## ruuduissa; heti luettuna luut olivat vielä lepoasennossa (V-209). Pala pysyy suulla 0,15 s (n. 9 ruutua).
func _haukku_mitta(ruoka: String, b: int, food: Node3D, cast: Dictionary) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var tip := _karki(food)
	var mouth: Vector3 = cast.mouth
	var hero: Node3D = cast.hero
	var hand: Vector3 = hero.to_global(hero.bone_position("hand_r"))
	print("HAUKKU %s %d: kärki-suu %.3f m (ranne-tavoite %.3f m, olka-tavoite %.3f m)" % [ruoka, b, tip.distance_to(mouth),
		hand.distance_to(cast.goal), hero.to_global(hero.bone_position("upperarm_r")).distance_to(cast.goal)])
	if tip.distance_to(mouth) > 0.06:
		_vika("%s haukku %d: ruoan kärki %.3f m suusta" % [ruoka, b, tip.distance_to(mouth)])


## Ruoan haukattavan pään kärki (ensimmäinen näkyvä pala, -Z-suunnan ääripiste).
func _karki(food: Node3D) -> Vector3:
	var palat: Array = food.get_meta("palat")
	var reach := 0.0
	for pala: Node3D in palat:
		if pala.visible:
			for c in pala.get_children():
				if c is MeshInstance3D:
					var ab: AABB = (c as MeshInstance3D).get_aabb()
					reach = maxf(reach, -(ab.position.z + c.position.z))
			break
	if reach == 0.0:
		reach = 0.05
	return food.global_transform * Vector3(0, 0, -reach)
