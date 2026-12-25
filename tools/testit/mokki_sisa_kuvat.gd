extends Node3D
## Paapelin mökin sisätila (scripts/mokki_interior.gd) kuvina ilman muuta maailmaa: nopea tarkistus kalusteille.
## Ajo: tools/testit/aja.sh tscn tools/testit/mokki_sisa_kuvat.tscn [kansio]   (kuvat kansioon mokki_<nimi>.png)
## Valaistus kuten pelissä päivällä (taivas, kesäiltapäivän aurinko, SSAO), sisätila origossa ilman kattoa kuten
## sisällä ollessa. Kuvat: pelikamera (player_walker.gd CAM_OFFSET) neljästä kohdasta, yleiskuva ylhäältä ja
## silmän korkeudelta keittiö, ruokapöytä, takka ja lipasto, sohvat ja TV, makuuhuone, pesuhuone ja sauna.
## Lisäksi ulkoa katsottava tila (katto ja täyskorkeat seinät, portal_extras) yhdestä kulmasta.
## Tulostaa MOKKI_SISA-rivin: solmut ja MeshInstance3D-määrä (piirtokutsujen karkea mittari) ja erämeshit (_yhdista).
## SAAVUTETTAVUUS: pääseekö kävelijä jokaiseen toimintopisteeseen ja valitseeko piste vihjeen (_saavutettavuus).
## Valinnat: --vain=keittio,tupa,... kuvaa vain luetellut (kuvan koko nimi, tai huoneen nimi HUONEET-taulukosta);
## --lapi ajaa läpimenotarkistuksen (Asento.solids) Santulle hänen seisomapaikoillaan ja kävelijälle jokaisessa
## toimintopisteessä (lähin vapaa kohta): rivi LAPIMENOT, yksikin läpimeno on vika. Saunan ja pesutilan
## toimintopisteet jätetään tarkistamatta (OHITA_LAPI).

const Interior := preload("res://scripts/mokki_interior.gd")
const B := preload("res://scripts/build.gd")
const CAM_OFFSET := Vector3(0, 10, 5.5)  # player_walker.gd
const Asento := preload("res://tools/testit/asento.gd")
## Huone -> kuvat (--vain=<huone>).
const HUONEET := {
	"tupa": ["peli_tupa", "poyta", "sohvat", "tv", "takka", "pa", "poyta_lahi", "paalla_tv", "paalla_takka"],
	"keittio": ["peli_keittio", "keittio", "keittio2", "keittio3", "paalla_tiskit"],
	"eteinen": ["peli_ovi", "ovi_uuni", "eteinen"],
	"makuu": ["peli_makuu", "makuu", "makuu2", "vaatekaappi"],
	"sauna": ["peli_pesu", "pesu", "pesu2", "sauna", "kiuas", "wc", "sauna_ovelta", "kiuas_lahi", "lauteet", "suihku_lahi", "penkki"],
	"ikkunat": ["ikkuna_keittio", "ikkuna_keittio2", "ikkuna_makuu", "ikkuna_lovi", "ulko_katto"],
}
const OHITA_LAPI := ["ovi2", "suihku", "wc", "sauna", "sangot"]

var _out := ""
var _cam: Camera3D
var _int: Node3D
var _ms := 0
var _vain: Array[String] = []  # tyhjä = kaikki kuvat
var _lapi := false
var _vapaat: Array[Vector3] = []  # kävelijän vapaat kohdat (_saavutettavuus)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 and not args[0].begins_with("--") else "user://mokki_sisa"
	DirAccess.make_dir_recursive_absolute(_out)
	for a in args:
		if a == "--lapi":
			_lapi = true
		elif a.begins_with("--vain="):
			for n: String in a.trim_prefix("--vain=").split(",", false):
				_vain.append(n)
				_vain.append_array(HUONEET.get(n, []))
	_env()
	_int = Interior.new()
	var t0 := Time.get_ticks_msec()
	add_child(_int)
	_ms = Time.get_ticks_msec() - t0
	_cam = Camera3D.new()
	_cam.fov = 60.0
	add_child(_cam)
	_cam.current = true
	_aja.call_deferred()


func _env() -> void:
	var sky := Sky.new()
	sky.sky_material = B.shader_mat("res://shaders/sky.gdshader")
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.85
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 1.8
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34, 145, 0)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)


## Kävelijän kapseli (player_walker.gd: säde 0,3, korkeus 1,8) ruudukolla 0,1 m sisäovelta ja pesuhuoneen ovelta
## tulvatäytöllä: tulostaa jokaiselle toimintopisteelle lähimmän saavutettavan kohdan etäisyyden (SAAVUTETTAVUUS).
## Vihje syttyy 1,3 m:n päässä (mokki_interior.gd), joten yli 0,6 m on jo vika (piste kalusteen sisällä tai saarroksissa).
func _saavutettavuus() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var ss := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.8
	q.shape = cap
	q.exclude = [_int.walker.get_rid()]
	var x0: float = -Interior.HALF.x
	var z0: float = Interior.BACK
	var nx := int((Interior.HALF.x * 2.0) / 0.1) + 1
	var nz := int((Interior.HALF.y - Interior.BACK) / 0.1) + 1
	var vapaa := {}
	var nahty := {}
	var jono: Array[Vector2i] = []
	for alku: Vector3 in [Interior.SPOTS.ovi[0] + Vector3(0, 0, 1.5), Interior.SPOTS.ovi2[0] + Vector3(0, 0, 0.9)]:
		var c := Vector2i(roundi((alku.x - x0) / 0.1), roundi((alku.z - z0) / 0.1))
		jono.append(c)
		nahty[c] = true
	while not jono.is_empty():
		var c: Vector2i = jono.pop_back()
		q.transform = Transform3D(Basis(), Vector3(x0 + c.x * 0.1, 0.96, z0 + c.y * 0.1))
		if not ss.intersect_shape(q, 1).is_empty():
			continue
		vapaa[c] = true
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + d
			if n.x < 0 or n.y < 0 or n.x >= nx or n.y >= nz or nahty.has(n):
				continue
			nahty[n] = true
			jono.append(n)
	# Vihjeen valinta kuten mokki_interior.gd (lähin piste alle 1,3 m): montako vapaata ruutua valitsee pisteen.
	var valitsee := {}
	for c: Vector2i in vapaa:
		var bd := 1.3
		var bid := ""
		for id: String in Interior.SPOTS:
			var sp: Vector3 = Interior.SPOTS[id][0]
			var d := Vector2(x0 + c.x * 0.1 - sp.x, z0 + c.y * 0.1 - sp.z).length()
			if d < bd:
				bd = d
				bid = id
		valitsee[bid] = valitsee.get(bid, 0) + 1
	var viat := 0
	for id: String in Interior.SPOTS:
		var sp: Vector3 = Interior.SPOTS[id][0]
		var best := 99.0
		for c: Vector2i in vapaa:
			best = minf(best, Vector2(x0 + c.x * 0.1 - sp.x, z0 + c.y * 0.1 - sp.z).length())
		var ok: bool = best <= 0.6 and int(valitsee.get(id, 0)) > 0
		viat += 0 if ok else 1
		print("SAAVUTETTAVUUS %-11s %.2f m, valitsee %d ruutua %s" % [id, best, valitsee.get(id, 0), "OK" if ok else "TESTI VIKA ei saavutettavissa"])
		if not ok:  # mikä estää: törmäyskappaleet pisteessä
			q.transform = Transform3D(Basis(), Vector3(sp.x, 0.96, sp.z))
			for h: Dictionary in ss.intersect_shape(q, 8):
				var co: Node3D = h.collider
				print("SAAVUTETTAVUUS   este %s %s" % [co.name, co.global_position])
	for c: Vector2i in vapaa:
		_vapaat.append(Vector3(x0 + c.x * 0.1, 0, z0 + c.y * 0.1))
	print("SAAVUTETTAVUUS vapaita ruutuja %d, vikoja %d" % [vapaa.size(), viat])  # vika näkyy aja.sh:n löydöissä


## Läpimenot: Santtu seisomapaikoillaan (SANTTU_STANDS) ja kävelijä toimintopisteissä huoneen kalusteita vastaan.
func _lapimenot() -> void:
	var n := 0
	var santtu: Node3D = _int._santtu
	var kavelija: Node3D = _int.walker
	var kohdat: Array = []
	for id: String in Interior.SANTTU_STANDS:
		if id != "pesu":
			kohdat.append([santtu, "santtu_" + id, Interior.SANTTU_STANDS[id][-1]])
	for id: String in Interior.SPOTS:
		if OHITA_LAPI.has(id):
			continue
		var sp: Vector3 = Interior.SPOTS[id][0]
		var best := Vector3(99, 0, 99)
		for v: Vector3 in _vapaat:
			if v.distance_to(sp) < best.distance_to(sp):
				best = v
		kohdat.append([kavelija, id, best])
	for k: Array in kohdat:
		var hahmo: Node3D = k[0]
		santtu.visible = hahmo == santtu
		kavelija.visible = hahmo == kavelija
		hahmo.position = k[2]
		for i in 6:
			await get_tree().process_frame
		var m := Asento.solids(hahmo if hahmo == santtu else hahmo._body, self, 2.0)
		if m > 0:
			print("LAPIMENOT   %s: %d" % [k[1], m])
		n += m
	santtu.visible = false
	kavelija.visible = false
	print("LAPIMENOT mokki: %d läpimenoa (%d kohtaa)" % [n, kohdat.size()])


func _snap(nimi: String, pos: Vector3, at: Vector3, fov := 60.0) -> void:
	if not _vain.is_empty() and not _vain.has(nimi):
		return
	_cam.fov = fov
	_cam.global_position = pos
	_cam.look_at(at, Vector3.UP)
	for i in 3:
		await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").kuva(self, "%s/mokki_%s.png" % [_out, nimi])
	print("kuva ", nimi)


func _aja() -> void:
	for i in 10:
		await get_tree().process_frame
	var n := _int.find_children("*", "MeshInstance3D", true, false).size()
	var erat := _int.find_children("Era_*", "MeshInstance3D", false, false).size()
	print("MOKKI_SISA meshejä %d (erämeshejä %d), solmuja %d, rakennus %d ms" % [n, erat, _int.find_children("*", "", true, false).size(), _ms])
	await _saavutettavuus()
	if _lapi:
		await _lapimenot()
	_int.portal_extras.visible = false
	# Pelikamera (kävelijän kohta + CAM_OFFSET, katse 0,8 m kävelijän yläpuolelle).
	for e: Array in [["peli_tupa", Vector3(-1.0, 0, 1.0)], ["peli_keittio", Vector3(-3.0, 0, -2.6)],
			["peli_pesu", Vector3(3.0, 0, -3.8)], ["peli_makuu", Vector3(4.3, 0, 1.6)], ["peli_ovi", Vector3(-6.0, 0, 0.4)]]:
		var p: Vector3 = e[1]
		await _snap(e[0], p + CAM_OFFSET, p + Vector3.UP * 0.8)
	await _snap("yla", Vector3(0, 15, 6.5), Vector3(0, 0, -0.6), 58.0)
	# Silmän korkeudelta (1,6 m) lähikuvat.
	await _snap("keittio", Vector3(-1.4, 1.6, -2.3), Vector3(-3.6, 1.0, -4.6), 66.0)
	await _snap("keittio2", Vector3(-0.6, 1.55, -2.2), Vector3(-4.2, 1.0, -4.2), 62.0)
	await _snap("keittio3", Vector3(-2.3, 1.55, -2.6), Vector3(0.1, 1.1, -4.5), 62.0)
	await _snap("poyta_lahi", Vector3(-3.1, 1.45, 0.5), Vector3(-3.3, 0.72, 1.6), 62.0)
	await _snap("poyta", Vector3(-0.4, 1.6, 0.0), Vector3(-3.4, 0.6, 1.8), 62.0)
	await _snap("sohvat", Vector3(-2.8, 1.6, -1.2), Vector3(-2.4, 0.5, 3.3), 66.0)
	await _snap("tv", Vector3(-3.4, 1.5, 2.2), Vector3(-4.2, 0.8, -1.6), 62.0)
	await _snap("takka", Vector3(-1.6, 1.5, 0.6), Vector3(0.7, 0.8, -0.5), 62.0)
	await _snap("pa", Vector3(-1.9, 1.6, -0.2), Vector3(-0.2, 0.7, 2.6), 62.0)
	await _snap("ovi_uuni", Vector3(-3.2, 1.6, 1.0), Vector3(-6.6, 1.0, -0.4), 62.0)
	await _snap("eteinen", Vector3(-4.9, 1.5, 0.5), Vector3(-6.5, 1.0, -1.3), 66.0)
	await _snap("vaatekaappi", Vector3(3.7, 1.5, 2.0), Vector3(1.6, 1.0, 0.0), 62.0)
	await _snap("makuu", Vector3(2.0, 1.6, 3.0), Vector3(5.6, 0.9, 0.4), 66.0)
	await _snap("makuu2", Vector3(5.6, 1.6, 2.6), Vector3(3.2, 0.7, 2.9), 66.0)
	await _snap("pesu", Vector3(1.6, 1.6, -3.0), Vector3(6.4, 1.0, -4.2), 66.0)
	await _snap("pesu2", Vector3(6.2, 1.6, -3.0), Vector3(3.0, 0.8, -3.4), 66.0)
	await _snap("sauna", Vector3(2.8, 1.6, -2.4), Vector3(3.6, 0.8, -1.0), 70.0)
	await _snap("kiuas", Vector3(3.6, 1.5, -1.9), Vector3(1.5, 0.8, -1.0), 66.0)
	await _snap("wc", Vector3(4.6, 1.5, -3.4), Vector3(6.6, 0.7, -2.6), 66.0)
	await _snap("sauna_ovelta", Vector3(2.85, 1.55, -2.95), Vector3(4.2, 0.6, -1.0), 72.0)
	await _snap("kiuas_lahi", Vector3(2.35, 1.25, -1.45), Vector3(1.4, 0.55, -1.0), 50.0)
	await _snap("lauteet", Vector3(1.8, 1.7, -2.2), Vector3(4.4, 0.6, -1.0), 62.0)
	await _snap("suihku_lahi", Vector3(5.5, 1.5, -3.85), Vector3(6.9, 1.35, -4.35), 58.0)
	await _snap("penkki", Vector3(3.4, 1.2, -3.8), Vector3(4.2, 0.4, -2.9), 55.0)
	# Päällä olevat: TV, takan tuli ja likaiset astiat tiskipöydällä.
	_int._tv_screen.visible = true
	_int._takka_fire.visible = true
	_int.set_dishes(6)
	await _snap("paalla_tv", Vector3(-3.4, 1.3, 0.4), Vector3(-3.9, 0.8, -1.5), 62.0)
	await _snap("paalla_takka", Vector3(-1.0, 1.2, -0.4), Vector3(0.5, 0.6, -0.9), 62.0)
	await _snap("paalla_tiskit", Vector3(-3.3, 1.5, -3.3), Vector3(-4.1, 0.95, -4.6), 62.0)
	_int._tv_screen.visible = false
	_int._takka_fire.visible = false
	_int.set_dishes(0)
	# Ulkoa katsottava tila (katto ja seinät) ikkunan korkeudelta: kuistin puolelta.
	_int.portal_extras.visible = true
	# Ikkunanäkymät kuten mokki_ikkunat.gd: kamera ulkona ikkunan edessä, ikkunaseinän kerros pois.
	for e: Array in [["ikkuna_keittio", Vector3(-2.1, 1.5, -6.6), Vector3(-2.6, 1.0, 0.5), "etu"],
			["ikkuna_keittio2", Vector3(-4.5, 1.5, -6.6), Vector3(-4.0, 1.0, 0.5), "etu"],
			["ikkuna_pesu", Vector3(4.4, 1.5, -6.6), Vector3(4.0, 0.9, -2.0), "pesu"],
			["ikkuna_makuu", Vector3(4.0, 1.5, 5.4), Vector3(4.5, 0.9, 0.0), "taka"],
			["ikkuna_lovi", Vector3(-6.3, 1.5, -3.4), Vector3(-5.0, 0.9, 1.5), "lovi"]]:
		_cam.cull_mask = 0xFFFFF & ~int(_int.PORTAL_LAYERS[e[3]])
		await _snap(e[0], e[1], e[2], 70.0)
	_cam.cull_mask = 0xFFFFF
	await _snap("ulko_katto", Vector3(-3.0, 6.0, -12.0), Vector3(0, 1.0, 0), 50.0)
	get_tree().quit()
