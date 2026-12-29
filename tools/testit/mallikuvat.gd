extends Node3D
## Pienten esinemallien lähikuvat valoisassa studiossa (kökköjen mallien läpikäynti V-930…V-947): jokainen malli vinosti edestä,
## sivulta, takaa ja ylhäältä. Kamera lasketaan mallin mitoista, joten uusi malli tarvitsee vain rivin MALLIT-taulukkoon.
## Tulostaa mitat, kolmiomäärän ja rakennusajan. Ajo: tools/testit/aja.sh tscn tools/testit/mallikuvat.tscn [--malli=haulikko,…]

const B := preload("res://scripts/build.gd")
const Omat := preload("res://scripts/omat_tyokalut.gd")
const Tv := preload("res://scripts/tervahauta_valineet.gd")
const Pikku := preload("res://scripts/pikkuesineet.gd")
const Kala := preload("res://scripts/kala3d.gd")
const Vapa := preload("res://scripts/vapa.gd")
const Soittimet := preload("res://scripts/soittimet.gd")
const Mankka := preload("res://scripts/mankka.gd")
const Piha := preload("res://scripts/pihaesineet.gd")
const Maisema := preload("res://scripts/keisarin_maisema.gd")
const KaisuaKoneet := preload("res://scripts/kaisua_koneet.gd")
const Kajaani := preload("res://scripts/kajaani.gd")
const Humppa := preload("res://scripts/humppa_band.gd")
const Pumppu := preload("res://scripts/pumppu_malli.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Tori := preload("res://scripts/torin_tavarat.gd")
const OmaKadet := preload("res://scripts/oma_kadet.gd")
const Torikioski := preload("res://scripts/torikioski.gd")

# Suunnat kohteesta kameraan. "omat" = mallin omat lähikuvat: [nimi, kameran suunta, kohde, leveys m].
const SUUNNAT := {"vino": Vector3(-0.75, 0.55, -1.0), "kylki": Vector3(-1, 0.12, 0), "taka": Vector3(0.8, 0.6, 1.0), "paalta": Vector3(0.05, 1, 0.12)}

var vikoja := 0
var out := "user://mallikuvat"
var _cam: Camera3D


## Lettukisan annos: lautanen, viiden letun pino (päällimmäisestä yksi kolmannes syöty), kerma ja hillo.
func _lettu() -> Node3D:
	var n := Pikku.lettulautanen()
	for i in 5:
		var l := Node3D.new()
		l.position.y = 0.021 + 0.009 * (i + 0.5)
		l.rotation.y = i * 1.3
		n.add_child(l)
		for k in 3 if i < 4 else 2:
			var m := MeshInstance3D.new()
			m.mesh = Pikku.lettusektori(i % Pikku.LETTULAJEJA, k, 0.12)
			l.add_child(m)
	var ke := Pikku.kermanokare()
	ke.position.y = 0.021 + 0.045
	n.add_child(ke)
	return n


func _mallit() -> Dictionary:
	return {
		"haulikko": [Omat.haulikko, [["lukko", Vector3(-1, 0.35, 0.25), Vector3(0, -0.02, 0.03), 0.24], ["liipaisin", Vector3(1, -0.1, 0.3), Vector3(0, -0.03, 0.06), 0.2],
			["suu", Vector3(-0.5, 0.35, -1), Vector3(0, 0, -0.66), 0.12], ["silma", Vector3(0, 0.16, 1), Vector3(0, 0.0, -0.1), 0.3]]],
		"haulikko_auki": [_auki, [["pesat", Vector3(-0.35, 0.75, 1), Vector3(0, 0, -0.01), 0.16]]],
		"patruuna": [Omat.patruuna, []],
		"patruuna_ammuttu": [Omat.patruuna.bind(true), []],
		"sorkkarauta": [Omat.sorkkarauta, [["kynsi", Vector3(-0.8, 0.7, -0.6), Vector3(0, 0.49, -0.04), 0.16], ["taltta", Vector3(-0.8, 0.1, 0.8), Vector3(0, -0.03, 0), 0.12]]],
		"kasiharja": [Omat.kasiharja, [["jouhet", Vector3(-0.8, 0.3, -0.9), Vector3(0, 0.39, -0.02), 0.2]]],
		"vasara": [OmaKadet.tee_tyokalu.bind("vasara"), []],
		"avain": [OmaKadet.tee_tyokalu.bind("avain"), []],
		"pensseli": [OmaKadet.tee_tyokalu.bind("pensseli"), []],
		"onkivapa": [_solmuun.bind(Vapa.onki), [["kahva", Vector3(0.4, 0.2, -1), Vector3(0, 0.3, 0), 0.6], ["tyvi", Vector3(0.4, 0.3, -1), Vector3(0, 0.1, 0), 0.32]]],
		"perhovapa": [_solmuun.bind(Vapa.perho), [["kahva", Vector3(-1.0, 0.25, -0.6), Vector3(0, 0.15, -0.02), 0.36], ["lenkki", Vector3(-1.0, 0.25, -0.6), Vector3(0, 0.72, 0), 0.16], ["tyvi", Vector3(-1.0, 0.25, -0.6), Vector3(0, 0.05, 0), 0.5]]],
		"trumpetti": [Soittimet.trumpetti, [["mannat", Vector3(1.0, 0.5, -0.2), Vector3(-0.015, -0.02, -0.21), 0.26]]],
		"pasuuna": [Soittimet.pasuuna, []],
		"baritoni": [Soittimet.baritoni.bind(false, Vector3(0, 0.445, 0.13)), [["mannat", Vector3(0.5, 0.3, -1.0), Vector3(-0.03, 0.03, -0.05), 0.5]]],
		"tuuba": [Soittimet.baritoni.bind(true, Vector3(0, 0.445, 0.16)), []],
		"klarinetti": [Soittimet.klarinetti.bind(Vector3(0, 0.25, 0.12), Vector3(0, -0.2, -0.12)), []],
		"saksofoni": [Soittimet.saksofoni, []],
		"haitari": [_haitari, [["koskettimet", Vector3(0.6, 0.2, -1.0), Vector3(0.28, 0.05, 0), 0.4], ["bassot", Vector3(-1.0, 0.2, -0.5), Vector3(-0.2, 0, 0), 0.5]]],
		"rummut": [_rummut, []],
		"lautanen": [Soittimet.lautanen.bind(0.25), []],
		"lettulautanen": [Pikku.lettulautanen, []],
		"lettu": [_lettu, [["reuna", Vector3(0.4, 0.35, 1), Vector3(0, 0.02, 0.05), 0.2]]],
		"hillopurkki": [Pikku.hillopurkki, [["etu", Vector3(0.1, 0.3, 1), Vector3(0, 0.05, 0), 0.16]]],
		"kahvikoju": [Torikioski.kahvikoju, [["kaukaa", Vector3(0.8, 0.25, 1), Vector3(0, 1.2, 0), 12.0], ["kaukaa_takaa", Vector3(0.9, 0.2, -1), Vector3(0, 1.2, 0), 12.0]]],
		"torigrilli": [Torikioski.grilli, [["kaukaa", Vector3(0.8, 0.25, 1), Vector3(0, 1.2, 0), 12.0]]],
		"kahvimuki": [Pikku.kahvimuki, []],
		"heittokoho": [Pikku.heittokoho, []],
		"lusikka": [Pikku.lusikkauistin.bind(false), []],
		"lusikka_kupari": [Pikku.lusikkauistin.bind(true), []],
		"spray": [Pikku.spraypurkki.bind(Color(0.95, 0.2, 0.55)), [["etiketti", Vector3(0.3, 0.15, 1), Vector3(0, 0.01, 0), 0.13]]],
		"lapio": [Tv.lapio, [["tera", Vector3(0.4, 0.3, 1), Vector3(0, 0.95, 0), 0.5], ["selka", Vector3(-0.4, 0.3, -1), Vector3(0, 0.9, 0), 0.6], ["kahva", Vector3(0.5, 0.3, 1), Vector3(0, 0.08, 0), 0.35]]],
		"soihtu": [Tv.soihtu, [["karki", Vector3(0.4, 0.3, 1), Vector3(0, 0.27, 0), 0.4]]],
		"tervatynnyri": [Tv.tynnyri, [["suu", Vector3(0.3, 0.9, 1), Vector3(0, 0.2, 0), 0.8]]],
		"tervatynnyri_kansi": [Tv.tynnyri.bind(0.215, true), []],
		"tervakouru": [Tv.kouru.bind(1.2), []],
		"palanut_kasa": [Tv.palanut_kasa, [["lahi", Vector3(0.3, 0.45, 1), Vector3(0, 0.2, 0.3), 1.6]]],
		"kannykka": [Pikku.kannykka, [["etu", Vector3(0.25, 0.15, 1), Vector3(0, 0.005, 0), 0.21], ["napit", Vector3(-0.2, -0.1, 1), Vector3(0, -0.015, 0.01), 0.09], ["selka", Vector3(-0.4, 0.3, -1), Vector3(0, 0.005, 0), 0.21]]],
		"ruusu": [Pikku.ruusu, [["kukka", Vector3(0.4, 0.7, 1), Vector3(0, 0.235, 0), 0.13], ["sivu", Vector3(1, 0.05, 0.4), Vector3(0, 0.22, 0), 0.14]]],
		"haarukka": [Pikku.haarukka, [["piikit", Vector3(0.6, 0.6, -0.5), Vector3(0, 0, -0.12), 0.11]]],
		"lettupala": [Pikku.lettupala, []],
		"postilaatikko": [Piha.postilaatikko.bind("14"), [["etu", Vector3(0.35, 0.25, 1), Vector3(0, 1.17, 0.15), 0.6], ["selka", Vector3(-0.8, 0.4, -1), Vector3(0, 1.15, 0.1), 0.7], ["kaukaa", Vector3(0.5, 0.3, 1), Vector3(0, 1.15, 0.1), 1.3]]],
		"puomi": [Piha.puomi.bind(4, -0.05), [["kone", Vector3(0.7, 0.35, 1), Vector3(0, 0.7, 0.1), 1.6], ["paa", Vector3(0.6, 0.4, 1), Vector3(3.0, 0.7, 0.27), 1.2], ["paino", Vector3(-1, 0.5, 0.7), Vector3(-0.3, 0.95, 0.2), 0.9]]],
		"kokko": [_kokko, [["lahi", Vector3(0.5, 0.2, 1), Vector3(0, 1.0, 0.8), 1.6]]],
		"pahvimuki": [Piha.pahvimuki, [["kansi", Vector3(0.3, 0.9, 1), Vector3(0, 0.04, 0), 0.12]]],
		"koivupolkky": [_polkky, []],
		"kanto": [_kantokivi.bind(true), []],
		"kivi": [_kantokivi.bind(false), []],
		"kivi2": [_solmuun.bind(Piha.luonnonkivi.bind(0.45, 7)), []],
		"kivi3": [_solmuun.bind(Piha.luonnonkivi.bind(0.3, 23)), []],
		"puimuri": [_puimuri, [["oikea", Vector3(1, 0.12, 0.0), Vector3(0, 1.9, 0.6), 5.2], ["vasen", Vector3(-1, 0.12, 0.0), Vector3(0, 1.9, 0.6), 5.2], ["etu", Vector3(-0.55, 0.4, -1), Vector3(0, 1.6, -0.8), 5.6],
			["perasta", Vector3(0.6, 0.45, 1), Vector3(0, 1.9, 2.0), 5.0], ["poyta", Vector3(-0.8, 0.5, -1), Vector3(-1.2, 0.8, -2.4), 2.6], ["tasanne", Vector3(-0.7, 0.45, -1), Vector3(0, 2.8, -0.7), 2.0],
			["hihnat", Vector3(-1, 0.1, 0.25), Vector3(-0.9, 1.7, 1.5), 2.6], ["sailio", Vector3(0.7, 1.0, -0.6), Vector3(0, 3.3, 1.6), 3.0], ["paaty", Vector3(-1, 0.25, -0.35), Vector3(-2.2, 0.8, -2.5), 1.8],
			["suu", Vector3(-1, -0.1, 0.8), Vector3(-0.95, 3.7, 4.6), 2.4]]],
		"paalain": [_paalain, [["vasen", Vector3(-1, 0.15, 0), Vector3(0, 1.0, 1.7), 3.2], ["etu", Vector3(0.5, 0.4, -1), Vector3(0, 0.9, 1.6), 2.6], ["taka", Vector3(0.6, 0.35, 1), Vector3(0, 1.0, 2.6), 2.8],
			["noukin", Vector3(0.5, 0.25, -1), Vector3(0, 0.4, 1.8), 1.7]]],
		"paalain_auki": [_paalain.bind(-1.2), [["taka", Vector3(0.8, 0.2, 1), Vector3(0, 1.5, 2.8), 3.6]]],
		"pumppu": [_solmuun.bind(Pumppu.rakenna), []],
		"kioski_kahvi": [_kioski.bind("kahvi"), [["edesta", Vector3(0.35, 0.25, 1), Vector3(0, 1.4, 0.6), 3.4], ["luukku", Vector3(-0.2, 0.25, 1), Vector3(0, 1.35, 1.0), 1.7]]],
		"kioski_grilli": [_kioski.bind("grilli"), [["edesta", Vector3(0.45, 0.2, 1), Vector3(0, 1.4, 0.6), 4.0], ["luukku", Vector3(0.3, 0.12, 1), Vector3(0.3, 1.35, 1.0), 2.2], ["perasta", Vector3(0.8, 0.4, -1), Vector3(0, 1.3, -0.4), 4.2]]],
		"tori_mansikka0": [Tori.tavara.bind("mansikka", 0), []],
		"tori_mustikka0": [Tori.tavara.bind("mustikka", 0), []],
		"tori_puolukka0": [Tori.tavara.bind("puolukka", 0), []],
		"tori_herne0": [Tori.tavara.bind("herne", 0), []],
		"tori_peruna0": [Tori.tavara.bind("peruna", 0), []],
		"tori_kala0": [Tori.tavara.bind("kala", 0), []],
		"tori_kala1": [Tori.tavara.bind("kala", 1), []],
		"tori_kala2": [Tori.tavara.bind("kala", 2), []],
		"tori_vihannes0": [Tori.tavara.bind("vihannes", 0), []],
		"tori_vihannes1": [Tori.tavara.bind("vihannes", 1), []],
		"tori_vihannes2": [Tori.tavara.bind("vihannes", 2), []],
		"tori_leipa0": [Tori.tavara.bind("leipa", 0), []],
		"tori_leipa1": [Tori.tavara.bind("leipa", 1), []],
		"tori_leipa2": [Tori.tavara.bind("leipa", 2), []],
		"tori_kasityo0": [Tori.tavara.bind("kasityo", 0), []],
		"tori_kasityo1": [Tori.tavara.bind("kasityo", 1), []],
		"tori_kasityo2": [Tori.tavara.bind("kasityo", 2), []],
		"tori_sakki": [Tori.perunasakki, []],
		"tori_ruukku": [Tori.kukkaruukku, [["kukat", Vector3(0.3, 0.6, 1), Vector3(0, 0.55, 0.2), 0.6]]],
		"tori_kukkateline": [Tori.kukkateline.bind(5.0), [["lahi", Vector3(0.3, 0.4, 1), Vector3(0, 0.6, 0.6), 0.9]]],
		"tori_vaaterekki": [Tori.vaaterekki.bind(3.0), [["lahi", Vector3(0.9, 0.3, 1), Vector3(-0.3, 1.4, 0), 1.0]]],
		"tori_poyta": [Tori.myyntipoyta.bind(3.0, 1.4, 0.89, true), []],
		"tori_poyta2": [Tori.myyntipoyta.bind(2.6, 0.96, 0.82), []],
		"tori_lippu": [Tori.lippulappu, []],
		"tori_katos": [Tori.raitakatos.bind(3.12, 1.7, Color(0.62, 0.08, 0.08)), []],
		"tori_penkki": [Tori.penkki, [["paaty", Vector3(1, 0.2, 0.5), Vector3(0.7, 0.45, 0), 1.1]]],
		"koju_mansikka": [_koju.bind("mansikka"), []],
		"koju_peruna": [_koju.bind("peruna"), []],
		"koju_kala": [_koju.bind("kala"), []],
		"koju_vihannes": [_koju.bind("vihannes"), []],
		"koju_leipa": [_koju.bind("leipa"), []],
		"koju_kasityo": [_koju.bind("kasityo"), []],
		"teltta_kukat": [_teltta.bind(true), [["edesta", Vector3(0.45, 0.2, 1), Vector3(0, 1.0, 0.6), 4.6]]],
		"teltta_vaatteet": [_teltta.bind(false), [["edesta", Vector3(0.45, 0.2, 1), Vector3(0, 1.2, 0.6), 4.6]]],
		"mankka": [Mankka.mankka, [["etu", Vector3(0.1, 0.1, 1), Vector3(0, 0.1, 0.06), 0.5], ["lahi", Vector3(0.2, 0.35, 1), Vector3(0, 0.11, 0.06), 0.24], ["ylha", Vector3(-0.3, 0.9, 0.7), Vector3(0, 0.2, 0), 0.5]]],
		"treenivahvistin": [Mankka.treenivahvistin, [["etu", Vector3(1, 0.25, 0.35), Vector3(0.07, -0.14, 0), 0.4], ["nupit", Vector3(1, 0.5, 0.2), Vector3(0.08, -0.06, 0), 0.22]]],
		"tervaspuu": [Pikku.tervaspuu.bind(0.62, 0.09, 1), []],
		"tervaspuu3": [Pikku.tervaspuu.bind(0.62, 0.09, 3), []],
		"turve": [Pikku.turve.bind(Vector3(0.62, 0.1, 0.42), 0), []],
		"kalalaatikko": [Pikku.kalalaatikko, []],
		"muikku": [Kala.kevyt.bind("muikku", 0.2), []],
		"ahven": [Kala.kevyt.bind("ahven", 0.24), []],
		"kiiski": [Kala.kevyt.bind("kiiski", 0.15), []],
	}


static func _auki() -> Node3D:
	var n := Omat.haulikko()
	(n.get_node("piiput") as Node3D).rotation.x = Omat.AUKI
	(n.get_node("vipu") as Node3D).rotation.y = -0.5
	return n


func _ready() -> void:
	var vain := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--malli="):
			vain = Array(a.trim_prefix("--malli=").split(","))
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.64, 0.68, 0.72)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.9, 1.0)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var taivas := Sky.new()
	taivas.sky_material = ProceduralSkyMaterial.new()
	env.sky = taivas
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -145, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 8.0
	add_child(sun)
	_cam = Camera3D.new()
	_cam.fov = 24.0
	_cam.near = 0.01
	add_child(_cam)
	_cam.current = true
	var mallit := _mallit()
	for nimi: String in mallit:
		if not vain.is_empty() and nimi not in vain:
			continue
		var auki := Muoto.avoimia
		var t0 := Time.get_ticks_usec()
		var n: Node3D = (mallit[nimi][0] as Callable).call()
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		add_child(n)
		var raja := AABB()
		var eka := true
		var kolmioita := 0
		for mi: GeometryInstance3D in ([n] if n is GeometryInstance3D else []) + n.find_children("*", "GeometryInstance3D", true, false):
			var r := mi.global_transform * mi.get_aabb()
			raja = r if eka else raja.merge(r)
			eka = false
			var verkko: Mesh = mi.mesh if mi is MeshInstance3D else (mi.multimesh.mesh if mi is MultiMeshInstance3D else null)
			for i in (verkko.get_surface_count() if verkko != null else 0):
				kolmioita += int(verkko.surface_get_array_index_len(i) if verkko is ArrayMesh and verkko.surface_get_array_index_len(i) > 0 else verkko.surface_get_arrays(i)[0].size()) / 3 * (mi.multimesh.instance_count if mi is MultiMeshInstance3D else 1)
		print("MALLI %s: koko %.3f x %.3f x %.3f m, %d kolmiota, %.0f ms" % [nimi, raja.size.x, raja.size.y, raja.size.z, kolmioita, ms])
		if Muoto.avoimia > auki:
			vikoja += 1
			print("TESTI VIKA mallikuvat: %s: %d päätyä jäi auki (Muoto.kansi)" % [nimi, Muoto.avoimia - auki])
		if raja.size.length() < 0.001:
			vikoja += 1
			print("TESTI VIKA mallikuvat: %s on tyhjä" % nimi)
		var c := raja.get_center()
		var sade := raja.size.length() / 2.0
		for s: String in SUUNNAT:
			# Mallin nurkat kameran kehyksessä: koko malli mahtuu ruutuun pienin reunoin.
			var b := Basis.looking_at(-(SUUNNAT[s] as Vector3), Vector3.UP if s != "paalta" else Vector3.FORWARD).inverse()
			var puoli := Vector2.ZERO
			for k in 8:
				var q := b * (raja.get_endpoint(k) - c)
				puoli = puoli.max(Vector2(absf(q.x), absf(q.y)))
			await _kuva("%s_%s" % [nimi, s], c, SUUNNAT[s], maxf(puoli.y, puoli.x * 9.0 / 16.0) * 1.12 / tan(deg_to_rad(12.0)) + sade * 0.5)
		for o: Array in mallit[nimi][1]:
			await _kuva("%s_%s" % [nimi, o[0]], o[2], o[1], float(o[3]) / 2.0 / tan(deg_to_rad(12.0)) * 0.75)
		n.queue_free()
		await get_tree().process_frame
	print("MALLIKUVAT vikoja %d" % vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)


func _kuva(nimi: String, kohde: Vector3, suunta: Vector3, matka: float) -> void:
	_cam.look_at_from_position(kohde + suunta.normalized() * matka, kohde, Vector3.UP if absf(suunta.normalized().y) < 0.98 else Vector3.FORWARD)
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(nimi + ".png"))


## Malli, jonka tekijä lisää sen annettuun solmuun.
func _solmuun(tee: Callable) -> Node3D:
	var n := Node3D.new()
	tee.call(n)
	return n


## Humppabändin koko rumpusetti (kalvon nimi, telineet ja symbaalit) ilman rumpalia ja kapuloita, samalla funktiolla kuin bändissä.
func _rummut() -> Node3D:
	var bandi: Node3D = Humppa.new()
	bandi.set_process(false)
	add_child(bandi)
	bandi._add_drums(Vector3.ZERO, {"model": "male"})
	var m: Dictionary = bandi._members[-1]
	var n: Node3D = m.kit
	(m.ch as Node3D).get_parent().remove_child(m.ch)
	(m.ch as Node3D).queue_free()
	for k: Node3D in m.sticks:
		if is_instance_valid(k) and k.get_parent() != null:
			k.visible = false
	n.get_parent().remove_child(n)
	bandi.queue_free()
	return n


## Harmonikka palje auki soittoasennossa (humppa_band.gd siirtää bassopuolta samoin).
func _haitari() -> Node3D:
	var n: Node3D = Soittimet.haitari()
	(n.get_node("palje") as Node3D).scale.x = 0.9
	(n.get_node("basso") as Node3D).position.x = 0.145 - 0.306 * 0.9 - 0.05
	return n


func _kokko() -> Node3D:
	var n := Node3D.new()
	Piha.kokko(n, func(_a: float, _r: float) -> float: return 0.0)
	return n


func _polkky() -> Node3D:
	var n := Node3D.new()
	n.add_child(Piha.koivupolkky(0.17, 0.62, 2))
	return n


func _kantokivi(kanto: bool) -> Node3D:
	var n := Node3D.new()
	if kanto:
		Maisema.kanto(n, 0.3, 30)
	else:
		Maisema.kivi(n, 0.4, 40)
	return n


static func _puimuri() -> Node3D:
	var n := Node3D.new()
	KaisuaKoneet.puimuri(n)
	return n


static func _paalain(kulma := 0.0) -> Node3D:
	var n := Node3D.new()
	var osat: Dictionary = KaisuaKoneet._paalain(n)
	(osat.gate as Node3D).rotation.x = kulma
	return n


## Torin pöytä tai teltta kokonaan tavaroineen samalla funktiolla kuin torilla (kajaani.gd).
func _koju(tavara: String) -> Node3D:
	var n := Node3D.new()
	var tori: Node3D = Kajaani.new()
	tori._market_stall(n, tavara, _arpa())
	tori.free()
	return n


## Kioski kylttineen ja myyjineen. Hahmo tarvitsee puun, joten solmu käy puussa rakennuksen ajan.
func _kioski(laji: String) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var tori: Node3D = Kajaani.new()
	tori._tori_kiosk(n, laji)
	remove_child(n)
	return n


func _teltta(kukat: bool) -> Node3D:
	var n := Node3D.new()
	var tori: Node3D = Kajaani.new()
	tori._tori_tent(n, 5.0, kukat, _arpa())
	tori.free()
	return n


func _arpa() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	return r
