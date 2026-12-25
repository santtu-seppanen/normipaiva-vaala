extends Node3D
## Vessa ja huussi ilman koko peliä: mallit (pontto.gd, huussi.gd) eri suunnista ja huussi leikattuna sekä vessapelin
## (wc_game.gd) jokainen vaihe kummallakin paikalla pelin omalla kameralla. Tarkistaa myös kulun (osumatarkkuus, lammikot,
## ponnistukset, arkit, tukos), suihkun lähtöpaikan, läpimenot (Asento.solids) ja istuma-asennon (Asento.seat_report).
## Ajo: tools/testit/aja.sh tscn tools/testit/vessa.tscn [-- --osa=mallit,pontto,huussi,asut]
## Peli oikeilla paikoillaan koko pelissä: tools/testit/aja.sh scene vessakuvat.

const Pontto := preload("res://scripts/pontto.gd")
const Huussi := preload("res://scripts/huussi.gd")
const WcGame := preload("res://scripts/wc_game.gd")
const Looks := preload("res://scripts/looks.gd")
const Asento := preload("res://tools/testit/asento.gd")
const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")

var out := "user://vessa"
var vikoja := 0
var cam: Camera3D
var _tulos: Dictionary = {}
var _huudot: Array = []  # kuulolla olevan huudot käynnissä olevassa pelissä
var _lavastus: Node3D


var _g: Node3D  # käynnissä oleva peli (käsien mittaraportti)


func _ready() -> void:
	var osat := ["mallit", "pontto", "huussi", "asut"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--osa="):
			osat = Array(a.trim_prefix("--osa=").split(","))
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	seed(7)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.7, 0.8)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.88, 0.95)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.85, 0.7, 0)
	sun.shadow_enabled = true
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = 45.0
	add_child(cam)
	cam.current = true
	for o: String in osat:
		await call("_" + o)
		if is_instance_valid(_lavastus):
			_lavastus.queue_free()
		await _odota(0.15)
	print("VESSA %d vikaa" % vikoja)
	get_tree().quit()


# --- Lavastukset --------------------------------------------------------------------------------------------------------

## Pesuhuoneen nurkka kuten mökissä: laattalattia, seinä pöntön -X-puolella (paperiteline) ja säiliön takana.
func _huone() -> Node3D:
	_lavastus = Node3D.new()
	add_child(_lavastus)
	var lattia := MeshInstance3D.new()
	lattia.mesh = B.boxm(Vector3(4, 0.02, 4))
	lattia.material_override = K.lattia(0, Color(0.5, 0.22, 0.18), Color(0.4, 0.17, 0.14), 0.2)
	lattia.position = Vector3(1.0, -0.01, 0.5)
	_lavastus.add_child(lattia)
	var laatta := K.tapetti(Color(0.7, 0.7, 0.68), Color(0.93, 0.93, 0.91), Color(0.96, 0.96, 0.94), 4, 0.15, 0.04)
	for s: Array in [[Vector3(4, 2.4, 0.02), Vector3(1.0, 1.2, -0.46)], [Vector3(0.02, 2.4, 4), Vector3(-0.455, 1.2, 0.5)]]:
		var seina := MeshInstance3D.new()
		seina.mesh = B.boxm(s[0])
		seina.material_override = laatta
		seina.position = s[1]
		_lavastus.add_child(seina)
	var p := Pontto.tee_kalustettu(0.445)
	_lavastus.add_child(p)
	(p.get_meta("wc") as Dictionary).merge({"kamera_z": 1.9, "kamera_taka": 0.3}, true)  # kuten mökin pesuhuoneessa
	return p


func _piha() -> Node3D:
	_lavastus = Node3D.new()
	add_child(_lavastus)
	var maa := MeshInstance3D.new()
	maa.mesh = B.boxm(Vector3(12, 0.02, 12))
	maa.material_override = B.mat(Color(0.3, 0.42, 0.22))
	maa.position.y = -0.01
	_lavastus.add_child(maa)
	var hu := Huussi.tee()
	_lavastus.add_child(hu)
	return hu


# --- Mallit -------------------------------------------------------------------------------------------------------------

func _mallit() -> void:
	var p := _huone()
	cam.current = true
	for k: Array in [["pontto_etu", Vector3(0.9, 1.0, 1.3), Vector3(0, 0.4, -0.1)], ["pontto_ylta", Vector3(0.15, 1.5, 0.5), Vector3(0, 0.3, -0.05)],
			["pontto_sivu", Vector3(1.5, 0.6, -0.1), Vector3(0, 0.42, -0.1)], ["pontto_nurkka", Vector3(1.5, 1.3, 1.5), Vector3(-0.1, 0.45, -0.05)],
			["pontto_lahi", Vector3(0.35, 0.85, 0.5), Vector3(0, 0.36, 0)], ["pontto_rengas", Vector3(0.75, 1.05, 0.95), Vector3(0, 0.5, -0.1)]]:
		if k[0] == "pontto_rengas":  # ykkösen asento: rengaskin pystyssä
			((p.get_meta("wc") as Dictionary).rengas as Node3D).rotation_degrees.x = -Pontto.KANSI_KULMA
		cam.position = k[1]
		cam.look_at(k[2])
		await _kuva(k[0])
	_lavastus.queue_free()
	await _odota(0.1)
	var hu := _piha()
	var d: Dictionary = hu.get_meta("wc")
	for k: Array in [["huussi_etu", Vector3(1.6, 1.6, 3.4), Vector3(0, 1.15, 0), []], ["huussi_taka", Vector3(-1.8, 1.4, -3.2), Vector3(0, 1.1, 0), []],
			["huussi_auki_etu", Vector3(0.75, 1.45, 2.3), Vector3(0, 0.85, -0.3), ["etu"]], ["huussi_auki_sivu", Vector3(2.3, 1.55, 0.7), Vector3(0, 0.7, -0.2), ["oikea"]],
			["huussi_penkki", Vector3(0.5, 1.35, 0.5), Vector3(0, 0.5, -0.35), ["etu", "oikea"]],
			["huussi_sisa", Vector3(0.25, 1.5, 0.52), Vector3(-0.15, 1.2, -0.6), []]]:
		for nimi: String in d.seinat:
			(d.seinat[nimi] as Node3D).visible = not nimi in k[3]
		(d.ovi as Node3D).visible = not "etu" in k[3]
		for nimi: String in d.nurkat:
			var piilo := false
			for s: String in k[3]:
				piilo = piilo or nimi.contains(s)
			(d.nurkat[nimi] as Node3D).visible = not piilo
		cam.position = k[1]
		cam.look_at(k[2])
		await _kuva(k[0])


# --- Peli ---------------------------------------------------------------------------------------------------------------

func _peli(k: Node3D, mode: String, look := {}) -> Node3D:
	var g: Node3D = WcGame.new()
	g.mode = mode
	g.kaluste = k
	g.player_look = look
	# Kuulolla oleva oven takana (edessä vasemmalla): huutelee ohjeita tilanteen mukaan.
	g.huutelijat = [{"nimi": "Santtu", "paikka": k.to_global(Vector3(-0.5, 1.5, 2.6)), "mista": "oven takaa"}]
	_huudot = []
	g.huuto.connect(func(nimi: String, teksti: String) -> void:
		_huudot.append(teksti)
		print("VESSA huuto %s (%s): %s" % [nimi, mode, teksti]))
	_tulos = {}
	g.finished.connect(func(_m: String, r: Dictionary) -> void: _tulos = r)
	k.add_child(g)
	_g = g
	return g


func _pontto() -> void:
	await _kierros(_huone(), "pontto")


func _huussi() -> void:
	await _kierros(_piha(), "huussi")


## Kaikki vaiheet yhdellä paikalla: ykkönen (osuma, ohi, heikko paine, loppu) ja kakkonen (istuu, ponnistaa, liian kovaa,
## onnistuu, paperi, pyyhintä, loppu) sekä 12 arkin tukos (vain vesivessa tukkeutuu).
func _kierros(k: Node3D, p: String) -> void:
	var d: Dictionary = k.get_meta("wc")
	var g := _peli(k, "ykkonen")
	g.autopilot = true
	await _kunnes(func() -> bool: return g._phase == "virta" and g._osuma_laji != "", 8.0)
	await _odota(1.6)
	await _kuva(p + "_yk_1_virta")
	_suihkun_alku(g, p)
	_ok(g._osuma_laji in ["vesi", "posliini", "sisus"], "%s ykkönen: botti ei osu pönttöön (%s)" % [p, g._osuma_laji])
	_lapi(g, p + " ykkönen")
	await _odota(1.5)
	await _kuva(p + "_yk_2_osuma")
	var tarkkuus: float = g._inside / maxf(g._total, 0.01)
	_ok(tarkkuus > 0.9, "%s ykkönen: tarkkuus botilla %.2f" % [p, tarkkuus])
	g.autopilot_ohi = 0.42
	await _odota(1.2)
	await _kuva(p + "_yk_3_ohi")
	print("VESSA %s ohi: laji %s, lammikoita %d" % [p, g._osuma_laji, g._puddles.size()])
	_ok(g._puddles.size() > 0, "%s ykkönen: ohi mennyt ei jättänyt lammikkoa" % p)
	g.autopilot_ohi = 0.0
	g._virta_t = maxf(g._virta_t, 5.3)
	await _odota(0.8)
	await _kuva(p + "_yk_4_heikko")
	await _kunnes(func() -> bool: return not _tulos.is_empty() or g._phase == "loppu", 8.0)
	await _odota(1.3)
	await _kuva(p + "_yk_5_tulos")
	await _kunnes(func() -> bool: return not _tulos.is_empty() or g._vedetty, 8.0)
	await _odota(0.12)
	await _kuva(p + "_yk_6_veto")
	_lapi(g, p + " ykkösen kurotus")
	await _kunnes(func() -> bool: return not _tulos.is_empty(), 8.0)
	print("VESSA %s ykkönen tulos: %s" % [p, _tulos])
	_ok(_huudot.size() >= 2, "%s ykkönen: kuulolla oleva huusi vain %d kertaa" % [p, _huudot.size()])
	_ok(_tulos.get("done", false) and int(_tulos.get("puddles", 0)) > 0, "%s ykkönen: tulos %s" % [p, _tulos])
	_palautunut(d, p + " ykkönen")
	# Kakkonen
	g = _peli(k, "kakkonen")
	await _kunnes(func() -> bool: return g._phase == "ponnistus", 5.0)
	await _odota(0.5)
	await _kuva(p + "_ka_1_istuu")
	print("VESSA %s kakkosen kamera %s" % [p, (g._cam.position as Vector3).snapped(Vector3.ONE * 0.01)])
	_lapi(g, p + " kakkonen")
	_kulhossa(g, d, p)
	var virheet := Asento.seat_report(g._ch, g, float((d.aukko as Vector3).y), float(d.lattia), Vector3(0, 0, 1))
	_ok(virheet == 0, "%s kakkonen: istuma-asennossa %d virhettä" % [p, virheet])
	Input.action_press("interact")
	await _kunnes(func() -> bool: return g._paine >= 0.5, 5.0)
	await _kuva(p + "_ka_2_ponnistus")
	await _kunnes(func() -> bool: return g._hard > 0, 5.0)
	Input.action_release("interact")
	await _odota(0.3)
	await _kuva(p + "_ka_3_liikaa")
	await _kunnes(func() -> bool: return g._tauko <= 0.0, 5.0)
	Input.action_press("interact")
	await _kunnes(func() -> bool: return g._paine >= 0.5, 5.0)
	Input.action_release("interact")
	await _odota(0.45)
	await _kuva(p + "_ka_4_helpotus")
	_ok(g._pushes == 1, "%s kakkonen: vihreällä päästetty ei onnistunut (%d)" % [p, g._pushes])
	g.autopilot = true
	await _kunnes(func() -> bool: return g._phase == "paperi", 12.0)
	g.autopilot = false
	await _odota(0.4)
	for i in 4:
		await _paina("interact")
		await _odota(0.12)
	await _kuva(p + "_ka_5_paperi")
	await _paina("brake")
	await _odota(0.75)
	await _kuva(p + "_ka_6_pyyhinta")
	await _kunnes(func() -> bool: return not _tulos.is_empty() or g._phase == "loppu", 5.0)
	await _odota(1.3)
	await _kuva(p + "_ka_7_tulos")
	await _kunnes(func() -> bool: return not _tulos.is_empty() or g._vedetty, 8.0)
	await _odota(0.12)
	await _kuva(p + "_ka_7b_veto")
	_lapi(g, p + " kakkosen kurotus")
	await _odota(0.7)
	await _kuva(p + "_ka_7c_pyorre")
	await _kunnes(func() -> bool: return not _tulos.is_empty(), 8.0)
	print("VESSA %s kakkonen tulos: %s" % [p, _tulos])
	_ok(_huudot.size() >= 3, "%s kakkonen: kuulolla oleva huusi vain %d kertaa" % [p, _huudot.size()])
	_ok(_tulos.get("done", false) and int(_tulos.get("sheets", 0)) == 4 and int(_tulos.get("pushes", 0)) == 3 and not _tulos.get("clog", true),
		"%s kakkonen: tulos %s" % [p, _tulos])
	_palautunut(d, p + " kakkonen")
	# 12 arkkia: pönttö tukkeutuu, huussi ei.
	g = _peli(k, "kakkonen")
	await _kunnes(func() -> bool: return g._phase == "ponnistus", 5.0)
	g._pushes = 3
	g._vaihe("paperi")
	g.autopilot = true
	g.autopilot_arkit = 12
	await _kunnes(func() -> bool: return not _tulos.is_empty() or g._phase == "loppu", 12.0)
	await _odota(3.3 if d.huuhtelu else 1.2)  # tukos: vesi on noussut; huussin loppu on lyhyempi (ei huuhtelua)
	await _kuva(p + "_ka_8_arkkeja12")
	_lapi(g, p + " kurotus (12 arkkia)")
	await _kunnes(func() -> bool: return not _tulos.is_empty(), 8.0)
	_ok(bool(_tulos.get("clog", false)) == bool(d.huuhtelu), "%s 12 arkkia: tukos %s" % [p, _tulos.get("clog")])
	# Kesken lopetus palauttaa kaiken heti.
	g = _peli(k, "ykkonen")
	await _odota(1.8)
	g._valmis()
	await _odota(0.1)
	_ok(not _tulos.get("done", true), "%s: kesken lopetettu peli merkitty tehdyksi" % p)
	_palautunut(d, p + " kesken")


## Jokainen asu: istuu (kakkonen) ja seisoo (ykkönen); housukasa oikean värinen, ei läpimenoja, botti osuu.
func _asut() -> void:
	var k := _huone()
	for asu: String in ["tuulipuku", "farkut", "tyovaatteet", "hiihtohaalari", "nahkaliivi"]:
		var g := _peli(k, "kakkonen", Looks.player(asu))
		await _kunnes(func() -> bool: return g._phase == "ponnistus", 5.0)
		await _odota(0.4)
		await _kuva("asu_%s_ka" % asu)
		_lapi(g, asu + " kakkonen")
		g._valmis()
		await _odota(0.1)
		g = _peli(k, "ykkonen", Looks.player(asu))
		g.autopilot = true
		await _odota(2.8)
		await _kuva("asu_%s_yk" % asu)
		_suihkun_alku(g, asu)
		_lapi(g, asu + " ykkönen")
		var tarkkuus: float = g._inside / maxf(g._total, 0.01)
		_ok(tarkkuus > 0.9, "%s ykkönen: tarkkuus botilla %.2f" % [asu, tarkkuus])
		g._valmis()
		await _odota(0.1)


# --- Tarkistukset -------------------------------------------------------------------------------------------------------

## Suihku lähtee kärjestä ja käsi on varrella: suihkun ensimmäinen piste kärjessä, vasemman käden etäisyys varresta.
func _suihkun_alku(g: Node3D, p: String) -> void:
	var k: Array = g._karki()
	var kasi: Vector3 = g.to_local(g._ch.to_global(g._ch.bone_position("hand_l")))
	var varsi: Vector3 = ((k[0] as Vector3) + (k[1] as Vector3)) / 2.0
	print("VESSA %s ote: käsi-varsi %.3f m, kärki %s, tyvi %s, laji %s" % [p, kasi.distance_to(varsi), (k[0] as Vector3).snapped(Vector3.ONE * 0.001),
		(k[1] as Vector3).snapped(Vector3.ONE * 0.001), g._osuma_laji])
	var jl: Vector3 = g.to_local(g._ch.to_global(g._ch.bone_position("foot_l")))
	var jr: Vector3 = g.to_local(g._ch.to_global(g._ch.bone_position("foot_r")))
	print("VESSA %s jalat: vasen %s, oikea %s, kamera %s, animaatio %s" % [p, jl.snapped(Vector3.ONE * 0.01), jr.snapped(Vector3.ONE * 0.01),
		(g._cam.position as Vector3).snapped(Vector3.ONE * 0.01), g._ch.anim.current_animation])
	_ok(absf(jl.z - jr.z) < 0.12, "%s: jalat eivät ole rinnakkain (z-ero %.2f m)" % [p, absf(jl.z - jr.z)])
	_ok(not (g._ch.gen_karki() as Array).is_empty(), "%s: sukuelimiä ei löydy (suihku lähtee arviosta)" % p)
	_ok(kasi.distance_to(varsi) < 0.14, "%s: vasen käsi ei ole varrella (%.3f m)" % [p, kasi.distance_to(varsi)])


## Istuessa penis on taitettu kulhon sisään: tyvi ja kärki renkaan aukon sisäpuolella (säteen verran reunasta) ja kärki
## renkaan yläpinnan alla.
func _kulhossa(g: Node3D, d: Dictionary, p: String) -> void:
	var k: Array = g._ch.gen_karki()
	if k.is_empty():
		_ok(false, "%s kakkonen: sukuelimiä ei löydy" % p)
		return
	var ketjut: Array = g._ch.get("_gen_chains")
	var karki: Vector3 = g.to_local(k[0])
	var tyvi: Vector3 = g.to_local((ketjut[0] as Dictionary).p[0])
	var kesk: Vector3 = d.aukko
	var sade := float(k[2])
	var tulos := []
	for q: Vector3 in [tyvi, karki]:
		tulos.append(pow((q.x - kesk.x) / (float(d.a) - sade), 2.0) + pow((q.z - kesk.z) / (float(d.b) - sade), 2.0))
	print("VESSA %s istuu: tyvi %s (aukossa %.2f), kärki %s (aukossa %.2f), renkaan yläpinta %.3f, aukko %.3f x %.3f" % [p, (tyvi - kesk).snapped(Vector3.ONE * 0.001), tulos[0],
		(karki - kesk).snapped(Vector3.ONE * 0.001), tulos[1], kesk.y, float(d.a), float(d.b)])
	_ok(tulos[0] <= 1.0 and tulos[1] <= 1.0, "%s kakkonen: penis ei ole aukon sisäpuolella (tyvi %.2f, kärki %.2f; 1 = reuna)" % [p, tulos[0], tulos[1]])
	_ok(karki.y < kesk.y - 0.02, "%s kakkonen: kärki ei ole kulhon sisällä (%.3f, rengas %.3f)" % [p, karki.y, kesk.y])


func _lapi(g: Node3D, nimi: String) -> void:
	var n := Asento.solids(g._ch, g, 1.5)
	_ok(n == 0, "%s: %d läpimenoa" % [nimi, n])


## Pelin jälkeen kaluste on ennallaan: seinät näkyvät, kansi ja rengas alkuasennossa, vesi kirkas.
func _palautunut(d: Dictionary, nimi: String) -> void:
	var seinat: Dictionary = d.get("seinat", {})
	for s: String in seinat:
		_ok((seinat[s] as Node3D).visible, "%s: seinä %s jäi piiloon" % [nimi, s])
	if d.has("ovi"):
		_ok((d.ovi as Node3D).visible, "%s: ovi jäi piiloon" % nimi)
	var rengas: Node3D = d.get("rengas")
	if rengas != null and d.huuhtelu:
		_ok(absf(rengas.rotation_degrees.x) < 0.5, "%s: rengas jäi pystyyn" % nimi)
	_ok(absf((d.kansi as Node3D).rotation_degrees.x + 94.0) < 0.5, "%s: kansi ei ole alkuasennossa (%.1f)" % [nimi, (d.kansi as Node3D).rotation_degrees.x])
	var vesi: MeshInstance3D = d.get("vesi")
	if vesi != null:
		_ok(absf(vesi.position.y - float(d.vesi_y)) < 0.001, "%s: vedenpinta jäi koholle" % nimi)
	_ok(get_viewport().get_camera_3d() == cam, "%s: kamera ei palautunut" % nimi)


func _ok(ehto: bool, viesti: String) -> void:
	if not ehto:
		vikoja += 1
		print("VESSA VIKA ", viesti)


# --- Apurit -------------------------------------------------------------------------------------------------------------

## Odotus pelin ajassa (ruutujen deltat), ei seinäkelloajassa: kuormitetulla koneella ruudut venyvät, ja seinäkellolla
## kuva otettaisiin ennen kuin peli on ehtinyt kohtaan.
func _odota(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().process_frame
		t += get_process_delta_time()


func _kunnes(ehto: Callable, raja: float) -> void:
	var t := 0.0
	while not ehto.call():
		if t > raja:
			vikoja += 1
			print("VESSA VIKA aikaraja: ehto ei täyttynyt %.0f sekunnissa" % raja)
			return
		await get_tree().process_frame
		t += get_process_delta_time()


func _paina(toiminto: String) -> void:
	await get_tree().process_frame
	Input.action_press(toiminto)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(toiminto)
	await get_tree().process_frame


func _kuva(nimi: String) -> void:
	for i in 3:
		await get_tree().process_frame
	if OS.has_environment("NIVEL_LOKI") and is_instance_valid(_g) and is_instance_valid(_g._ch):
		# Käsien mitat nivelrajojen säätöön: kyynärpää ja ranne lantiosta (hahmon avaruus) ja rajattujen luiden määrä.
		var ch: Node3D = _g._ch
		var pel: Vector3 = ch.bone_position("pelvis")
		var osat: Array = []
		for lr: String in ["_l", "_r"]:
			var e: Vector3 = ch.bone_position("lowerarm" + lr) - pel
			var w: Vector3 = ch.bone_position("hand" + lr) - pel
			var f: Vector3 = (ch.bone_position("middle_01" + lr) - ch.bone_position("hand" + lr)).normalized()
			osat.append("%s kyynärpää %s ranne %s sormet %s" % [lr, e.snapped(Vector3.ONE * 0.01), w.snapped(Vector3.ONE * 0.01), f.snapped(Vector3.ONE * 0.01)])
		print("VESSA kädet %s: rajattu %d | %s" % [nimi, ch.nivel_korjaukset, " | ".join(osat)])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(nimi + ".png"))
