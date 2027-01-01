extends RefCounted
## Alun välianimaatio (tarina: docs/tarinarunko.md): miksi sankari on Paapelissa. 3D-kohtaukset pelin hahmoilla ja
## lavasteilla cutscene.gd:n kameralla ja tekstityksellä:
##   1. "Olipa kerran...": yö alkuperäisen Normipäivän kodilla (paikkaa ei nimetä), nörtin huoneen ikkunassa näytön hehku.
##   2. Nörtin huone: sankari istuu koneella, putkinäytöllä alkuperäinen Normipäivä (vaimon karikatyyri).
##   3. Vaimo tulee ovelle ja näkee pelin: "Onko tuo... MINÄ?"
##   4. Etuovi aamulla: kassi lentää pihalle vaimon auton viereen, ovi paukahtaa kiinni.
##   5. Puhelinkoppi sateessa: Santtu vastaa.
##   6. Taksi (matkakohtaus.gd ja matkamaisema.gd): maantieltä soratielle, sankari etupenkillä.
##   7. Paapelin takapiha (oikea mökki): taksi jättää sankarin kassin kanssa ja kääntyy pihatielle, nimiruutu.
## Ulkolavasteet: alkulavaste.gd. Vuorokaudenaika vaihtuu kohtauksittain (_valo): kesäyö, aamu, sadepäivä ja ilta, joka jatkuu
## pelin ensimmäisen illan kellosta (main.gd ALKU_KELLO).
## Peli näyttää tästä tallennetun videon latauksen aikana (alkuvideo.gd, assets/video/alkuvideo.ogv). Tallennus:
## tools/testit/aja.sh --video scene alkuvideo, sitten tools/alkuvideo.sh (ks. docs/kehitys.md).
## Ilman videotallennusta (--scene=alkuvideo) kohtaus tallentaa tarkistuskuvat (kuva(nimi)).

const B := preload("res://scripts/build.gd")
const Juomat := preload("res://scripts/juomat.gd")
const Looks := preload("res://scripts/looks.gd")
const Vehicles := preload("res://scripts/vehicles.gd")
const Pose := preload("res://scripts/pose.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Moottori := preload("res://scripts/moottori.gd")
const Polkupyora := preload("res://scripts/polkupyora.gd")
const Lavaste := preload("res://scripts/alkulavaste.gd")
const Kal := preload("res://scripts/kalusteet.gd")
const Forest := preload("res://scripts/forest.gd")
const Loppukuvat := preload("res://scripts/loppukuvat.gd")
const Matka := preload("res://scripts/matkakohtaus.gd")
const Maisema := preload("res://scripts/matkamaisema.gd")
const Ote := preload("res://scripts/ote.gd")

const STAGE := Vector3(-9400, 0, 2200)  # lavasteet kartan ulkopuolella (juna -9000, -3400; taksitie -3400, -3400)
const SUB_COLOR := Color(1, 0.97, 0.9)
const LUURI_R := 0.016  # puhelimen luurin varren säde

var cs: Node  # cutscene.gd
var game: Node  # main.gd
var shot_dir := ""  # tarkistuskuvat (tyhjä = ei kuvia)
var _stage: Node3D
var _screen_vp: SubViewport
var _shake := 0.0


func _cam_at(pos: Vector3, look: Vector3) -> void:
	var sh := Vector3(sin(cs._now_ms() * 0.061), cos(cs._now_ms() * 0.047), 0) * 0.05 * _shake
	cs._cam.global_position = pos + sh
	cs._cam.look_at(look + sh, Vector3.UP)


## Kamera liukuu a -> b (paikka ja katse) sec sekuntia; step(u) kutsutaan joka ruutu (u 0..1).
func _move(pos_a: Vector3, look_a: Vector3, pos_b: Vector3, look_b: Vector3, sec: float, step := Callable()) -> void:
	var t0: float = cs._now_ms()
	while true:
		var u := clampf((cs._now_ms() - t0) / (sec * 1000.0), 0.0, 1.0)
		var e := u * u * (3.0 - 2.0 * u)
		_shake = maxf(_shake - cs.get_process_delta_time() * 2.5, 0.0)
		if pos_a != look_a:  # sama paikka ja katse = step ohjaa kameran itse
			_cam_at(pos_a.lerp(pos_b, e), look_a.lerp(look_b, e))
		if step.is_valid():
			step.call(u)
		if u >= 1.0:
			break
		await cs.get_tree().process_frame


var _taken := {}
## Alkuperäisen pelin tunnusmusiikki (alkuperäinen Normipäivä) soi koneelta, kun peli on auki: 27 s soitinosuudesta
## (112 s alusta, ennen sitä "Neljätoista kyyhkyä", jälkeen "Laavulla nuotio"), jossa ei lauleta: kertosäkeen sanat
## (punainen Hyundai, paikannimi) eivät kuulu alkuun. Soi n. 20 s (kohtaukset 1-3).
const THEME := "res://assets/music/normipaiva_alkuperainen.mp3"
var _music: AudioStreamPlayer


## Tunnari soimaan (jos ei jo soi) ja sen voimakkuus. Luetaan tiedostosta suoraan: tarvitaan vain videon
## tallennuksessa, ei tuontia. Musiikki kuuluu nörtin koneen pelistä, ei taustamusiikkina: oma väylä (Alkutunnari ->
## Music) rajaa kaistan pienen tietokonekaiuttimen kokoiseksi (ylipäästö 350 Hz, alipäästö `ylaraja`), ja ikkunan
## läpi kadulle alipäästö on matala (vaimea).
const TUNNARI_BUS := "Alkutunnari"
func _theme(db: float, ylaraja := 4500.0) -> void:
	var bi := AudioServer.get_bus_index(TUNNARI_BUS)
	if bi < 0:
		AudioServer.add_bus()
		bi = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bi, TUNNARI_BUS)
		AudioServer.set_bus_send(bi, "Music")
		var hp := AudioEffectHighPassFilter.new()
		hp.cutoff_hz = 350.0
		AudioServer.add_bus_effect(bi, hp)
		AudioServer.add_bus_effect(bi, AudioEffectLowPassFilter.new())
	(AudioServer.get_bus_effect(bi, 1) as AudioEffectLowPassFilter).cutoff_hz = ylaraja
	if not is_instance_valid(_music):
		_music = AudioStreamPlayer.new()
		_music.bus = TUNNARI_BUS
		var mp3 := AudioStreamMP3.new()
		mp3.data = FileAccess.get_file_as_bytes(THEME)
		_music.stream = mp3
		_music.volume_db = db
		cs.add_child(_music)
		_music.play()
	_music.volume_db = db


## Tarkistuskuva kerran, kun x ylittää rajan (hidas ohjelmistorenderöinti hyppää kapeiden ikkunoiden yli).
func _snap(x: float, at: float, nimi: String) -> void:
	if x >= at and not _taken.has(nimi):
		_taken[nimi] = true
		kuva(nimi)


## Paikattomat AudioStreamPlayerit pelimaailmassa (ei välianimaation omat) mykistettyyn väylään "Alkuhiljaisuus".
## Palauttaa [soitin, alkuperäinen väylä] -parit palautusta varten.
func _mute_world_players() -> Array:
	var bi := AudioServer.get_bus_index("Alkuhiljaisuus")
	if bi < 0:
		AudioServer.add_bus()
		bi = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bi, "Alkuhiljaisuus")
	AudioServer.set_bus_mute(bi, true)
	var out := []
	for n: Node in game.find_children("*", "AudioStreamPlayer", true, false):
		var p := n as AudioStreamPlayer
		if cs.is_ancestor_of(p) or p.bus == "Music":
			continue
		out.append([p, p.bus])
		p.bus = "Alkuhiljaisuus"
	return out


func kuva(nimi: String) -> void:
	if shot_dir == "":
		return
	await RenderingServer.frame_post_draw
	cs.get_viewport().get_texture().get_image().save_png(shot_dir + "/alku_" + nimi + ".png")
	print("ALKUKOHTAUS kuva " + nimi)


## Pelin valo ja taivas kellonajan mukaan (main.gd _day_rhythm, joka ei muuten päivity välianimaation aikana).
func _valo(kello: float) -> void:
	cs.busy = false
	game.clock_min = kello
	game._day_rhythm()
	cs.busy = true
	cs._cam.environment = null


## Sadepäivä: matala harmaa pilvikatto, himmeä valo ja usva lähellä. Kamera saa oman ympäristön, jotta peilaukset (SSR) ja usva
## eivät jää päälle.
func _sadevalo() -> void:
	_valo(11.0 * 60.0)
	var harmaa := Color(0.52, 0.56, 0.61)
	cs.sun.light_energy = 0.3
	cs.sun.light_color = Color(0.82, 0.88, 1.0)
	game._sky_mat.set_shader_parameter("top_color", harmaa * 0.72)
	game._sky_mat.set_shader_parameter("horizon_color", harmaa)
	game._sky_mat.set_shader_parameter("cloud_light", Color(0.55, 0.57, 0.61))
	game._sky_mat.set_shader_parameter("cloud_coverage", 0.97)
	var e: Environment = (game._env as Environment).duplicate()
	e.ambient_light_energy = 0.62
	e.fog_light_color = harmaa * 0.9
	e.fog_depth_begin = 12.0
	e.fog_depth_end = 150.0
	e.fog_depth_curve = 0.8
	e.ssr_enabled = true
	e.ssr_max_steps = 96
	e.ssr_fade_in = 0.1
	e.ssr_depth_tolerance = 0.4
	cs._cam.environment = e


func _clear_stage() -> void:
	if is_instance_valid(_stage):
		_stage.queue_free()
	_stage = Node3D.new()
	cs._props.add_child(_stage)


func _light(parent: Node3D, pos: Vector3, col: Color, energy: float, rng: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = true
	parent.add_child(l)
	return l


func _rain(parent: Node3D, center: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.amount = 1900
	p.lifetime = 0.75
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(9, 0.2, 9)
	p.position = center + Vector3(-2, 6.5, -4)
	p.direction = Vector3(0.1, -1, 0)
	p.spread = 2.0
	p.gravity = Vector3(0, -9.0, 0)
	p.initial_velocity_min = 7.0
	p.initial_velocity_max = 9.5
	var m := BoxMesh.new()
	m.size = Vector3(0.006, 0.38, 0.006)
	var mat := B.unshaded(Color(0.86, 0.91, 1.0, 0.28))
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA  # aivan kameran edessä pisara olisi leveä valkoinen palkki
	mat.distance_fade_min_distance = 0.8
	mat.distance_fade_max_distance = 2.4
	m.material = mat
	p.mesh = m
	p.preprocess = 1.0
	parent.add_child(p)
	# Pisaroiden roiskeet maassa
	var r := CPUParticles3D.new()
	r.amount = 420
	r.lifetime = 0.22
	r.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	r.emission_box_extents = Vector3(6, 0.0, 4.5)
	r.position = center + Vector3(-1, 0.01, -1)
	r.direction = Vector3.UP
	r.spread = 38.0
	r.initial_velocity_min = 0.5
	r.initial_velocity_max = 1.1
	var q := SphereMesh.new()
	q.radius = 0.007
	q.height = 0.014
	q.radial_segments = 6
	q.rings = 3
	q.material = B.unshaded(Color(0.9, 0.94, 1.0, 0.6))
	r.mesh = q
	parent.add_child(r)


## Koko alkukohtaus. done kutsutaan lopuksi (mustassa).
func run(done: Callable) -> void:
	cs._begin()
	for n in cs.hide_nodes:
		if is_instance_valid(n):
			n.visible = false
	await cs._fade_to(1.0, 0.01)
	cs._cam.current = true
	cs._sub.add_theme_color_override("font_color", SUB_COLOR)
	# Pelin metsä- ja tuuliäänet (Ambience) pois kodin, kopin ja taksin ajaksi: ne peittäisivät tunnarin ja
	# kuuluvat Paapeliin. Palautetaan pihakohtaukseen.
	# Pelimaailman paikattomat silmukat (mopon moottori mopo.gd _engine soi -12 dB kaikkialla) mykistettyyn väylään
	# koko kohtauksen ajaksi; ne jyrisivät videossa tunnarin alla.
	var hiljaa := _mute_world_players()
	var amb := AudioServer.get_bus_index("Ambience")
	var amb_db := AudioServer.get_bus_volume_db(amb) if amb >= 0 else 0.0
	if amb >= 0:
		AudioServer.set_bus_volume_db(amb, -80.0)
	# Testi: vain osa kohtauksista (aja.sh scene alkuvideo --alku=koti,kone,ovi,koppi,taksi,piha; vaimo kuuluu koneeseen).
	var osat := PackedStringArray(["koti", "kone", "ovi", "koppi", "taksi", "piha"])
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--alku="):
			osat = a.substr(7).split(",")
	if "koti" in osat:
		await _kaupunki()
	if "kone" in osat:
		await _kone()
		await _vaimo()
	if "ovi" in osat:
		await _ovi()
	if "koppi" in osat:
		await _koppi()
	if "taksi" in osat:
		await _taksi()
	if amb >= 0:
		AudioServer.set_bus_volume_db(amb, amb_db)
	if "piha" in osat:
		await _piha()
	for pb: Array in hiljaa:
		if is_instance_valid(pb[0]):
			pb[0].bus = pb[1]
	if is_instance_valid(_stage):
		_stage.queue_free()
	if is_instance_valid(_screen_vp):
		_screen_vp.queue_free()
	await cs._end(done)
	cs._title.add_theme_font_size_override("font_size", 150)


# --- 1. Koti yöllä -------------------------------------------------------------------------------------------------

## Kodin mitat alkuperäisen Normipäivän (DesmondX80/normipaiva, world.gd _build_home) mukaan: punatiilinen
## yksikerroksinen talo 19 x 10 m, musta peltikatto, valkoiset päätykolmiot ja räystäslaudat, isot valkokarmiset
## ikkunat kukkalaatikoineen, valkoinen ovi kapealla pystyikkunalla, musta piippu, autotalli oikeassa päädyssä,
## asfalttipiha ja tuija-aita. Paikallinen +Z = julkisivu (katu), kamera edessä.
## Osoitetta ei näytetä (ei kadunnimeä eikä talonumeroa), eikä vaimoa mainita nimeltä.
const HOUSE_L := 19.0
const HOUSE_D := 10.0
const HOUSE_H := 2.9
const HOUSE_RH := 1.5
const HOME_WIN := [-8.5, -5.0, -1.5, 3.5]
const HOME_DOOR_X := 1.2
const NERD_WIN := 3.5  # nörtin huoneen ikkuna: näytön sininen hehku
## Vaimo alkuperäisen pelin mukaan (siellä looks.gd PAIVI): punainen paita, tummat housut, pitkä ruskea tukka.
const VAIMO := {
	"model": "female", "shirt": Color(0.75, 0.2, 0.35), "pants": Color(0.12, 0.12, 0.16), "shoes": Color(0.2, 0.15, 0.12),
	"hair": "Hair_Long", "hair_color": Color(0.45, 0.28, 0.16), "height": 1.68,
}


## Koti lavasteeksi r:ään (origo talon keskellä maassa). Palauttaa nörtin huoneen ikkunan materiaalin
## (hehku) ja etuoven saranasolmun.
func _koti(r: Node3D, yo: bool) -> Dictionary:
	var l := HOUSE_L
	var d := HOUSE_D
	var h := HOUSE_H
	var rh := HOUSE_RH
	var white := Color(0.95, 0.95, 0.93)
	var brick := B.shader_mat("res://shaders/bricks.gdshader", {"brick": Color(0.55, 0.22, 0.15), "mortar": Color(0.72, 0.7, 0.66)})
	var roof := B.shader_mat("res://shaders/metal_roof.gdshader")
	var put := func(m: Mesh, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = mat
		mi.position = pos
		mi.rotation = rot
		r.add_child(mi)
		return mi
	put.call(B.boxm(Vector3(l + 0.1, 0.35, d + 0.1)), Vector3(0, 0.175, 0), B.mat(Color(0.55, 0.55, 0.53)))
	put.call(B.boxm(Vector3(l, h - 0.3, d)), Vector3(0, 0.3 + (h - 0.3) / 2.0, 0), brick)
	var ang := atan(rh / (d / 2.0))
	var half := (d / 2.0 + 0.6) / cos(ang)
	for sz in [-1.0, 1.0]:
		put.call(B.boxm(Vector3(l + 1.0, 0.07, half)), Vector3(0, h + rh / 2.0 - 0.06, sz * (d / 4.0 + 0.15)), roof, Vector3(sz * ang, 0, 0))
		put.call(B.boxm(Vector3(l + 1.0, 0.2, 0.05)), Vector3(0, h - 0.12, sz * (d / 2.0 + 0.58)), B.mat(white))
	for sx in [-1.0, 1.0]:
		var gable := PrismMesh.new()
		gable.size = Vector3(d, rh, 0.06)
		put.call(gable, Vector3(sx * (l / 2.0 + 0.02), h + rh / 2.0, 0), B.mat(white), Vector3(0, PI / 2.0, 0))
	put.call(B.boxm(Vector3(0.6, 1.3, 0.6)), Vector3(-3.0, h + rh - 0.1, -0.8), B.mat(Color(0.06, 0.06, 0.06)))
	put.call(B.boxm(Vector3(0.8, 0.06, 0.8)), Vector3(-3.0, h + rh + 0.6, -0.8), B.mat(Color(0.1, 0.1, 0.1)))
	# Julkisivu (+Z): ikkunat (valaistut keltaisina, nörtin huone sinisenä), kukkalaatikot, ovi, autotalli.
	var fz := d / 2.0 + 0.02
	var glow: StandardMaterial3D
	for wx: float in HOME_WIN:
		var laji := ("nortti" if wx == NERD_WIN else ("lampo" if wx == -5.0 else "pimea")) if yo else "paiva"
		var im: StandardMaterial3D = Lavaste.ikkuna(r, Vector3(wx, 1.65, fz), Vector2(1.45, 1.15), laji, yo and laji != "pimea")
		if wx == NERD_WIN:
			glow = im
		Lavaste.kukkalaatikko(r, Vector3(wx, 0.98, fz + 0.2), 1.3, [Color(0.85, 0.16, 0.22), Color(0.9, 0.4, 0.55)][int(absf(wx)) % 2], int(wx * 10.0))
	# Räystäskourut, syöksytorvet, harava-antenni ja piipun pelti
	var pelti := B.mat(Color(0.12, 0.12, 0.13))
	put.call(B.cyl(0.065, 0.065, l + 1.0, 10), Vector3(0, h - 0.13, d / 2.0 + 0.66), pelti, Vector3(0, 0, PI / 2.0))
	for sx: float in [-1.0, 1.0]:
		put.call(B.cyl(0.04, 0.04, h - 0.5, 10), Vector3(sx * (l / 2.0 - 0.12), 0.35 + (h - 0.5) / 2.0, fz + 0.06), pelti)
		B.tube(r, Vector3(sx * (l / 2.0 - 0.12), h - 0.16, fz + 0.06), Vector3(sx * (l / 2.0 - 0.12), h - 0.13, d / 2.0 + 0.62), 0.035, Color(0.12, 0.12, 0.13))
	var ant := Vector3(5.6, h + rh * 0.9, -0.6)
	B.tube(r, ant, ant + Vector3(0, 2.6, 0), 0.022, Color(0.62, 0.63, 0.65))
	B.tube(r, ant + Vector3(-0.7, 2.45, 0), ant + Vector3(0.9, 2.45, 0), 0.014, Color(0.62, 0.63, 0.65))
	for i in 8:
		var ax := -0.65 + i * 0.21
		B.tube(r, ant + Vector3(ax, 2.45, -0.34 + i * 0.022), ant + Vector3(ax, 2.45, 0.34 - i * 0.022), 0.008, Color(0.7, 0.71, 0.73))
	# Ovi: valkoinen ovilehti kapealla pystyikkunalla, sarana oven vasemmassa reunassa, aukeaa sisään (-Z).
	put.call(B.boxm(Vector3(1.2, 2.25, 0.04)), Vector3(HOME_DOOR_X, 1.43, fz - 0.03), B.mat(Color(0.12, 0.1, 0.09)))  # aukko eteiseen
	var hinge := Node3D.new()
	hinge.position = Vector3(HOME_DOOR_X - 0.52, 0.32, fz + 0.03)
	r.add_child(hinge)
	B.box(hinge, Vector3(1.04, 2.12, 0.05), Vector3(0.52, 1.06, 0), white, false)
	var slit := B.mesh(hinge, B.boxm(Vector3(0.12, 1.3, 0.06)), Vector3(0.52, 1.2, 0), Color.BLACK)
	slit.material_override = B.unshaded(Color(0.85, 0.65, 0.35)) if yo else Kal.lasi(Color(0.2, 0.24, 0.28), 0.95)
	for z in [-0.032, 0.032]:  # ovilehden urat
		for y in [0.35, 0.8, 1.7]:
			B.box(hinge, Vector3(0.3, 0.015, 0.004), Vector3(0.22, y, z), Color(0.8, 0.8, 0.78), false)
	B.box(hinge, Vector3(0.12, 0.04, 0.08), Vector3(0.9, 1.0, 0.05), Color(0.75, 0.75, 0.78), false)  # kahva
	var betoni := B.shader_mat("res://shaders/ground.gdshader", {"color_a": Color(0.5, 0.5, 0.48), "color_b": Color(0.64, 0.63, 0.6), "scale": 0.3, "fine_scale": 2.0, "bump": 0.1})
	put.call(B.boxm(Vector3(1.9, 0.3, 1.1)), Vector3(HOME_DOOR_X, 0.15, fz + 0.55), betoni)  # porras
	put.call(B.boxm(Vector3(1.3, 0.15, 0.4)), Vector3(HOME_DOOR_X, 0.075, fz + 1.3), betoni)
	put.call(B.boxm(Vector3(0.8, 0.02, 0.45)), Vector3(HOME_DOOR_X - 0.02, 0.31, fz + 0.78), Kal.kangas(Color(0.3, 0.2, 0.13), 1, Color(0.42, 0.3, 0.2), Color(0.2, 0.13, 0.08), 0.06))  # ovimatto
	put.call(B.cyl(0.16, 0.12, 0.28, 14), Vector3(HOME_DOOR_X + 0.78, 0.44, fz + 0.75), B.mat(Color(0.6, 0.3, 0.18)))  # ruukku
	Lavaste.kukat(r, "kakkara", Rect2(HOME_DOOR_X + 0.68, fz + 0.65, 0.2, 0.2), 0.56, 14, 0.8)
	put.call(B.boxm(Vector3(0.05, 0.3, 0.12)), Vector3(HOME_DOOR_X + 0.8, 2.25, fz + 0.04), pelti)
	put.call(B.cyl(0.07, 0.09, 0.03, 12), Vector3(HOME_DOOR_X + 0.8, 2.41, fz + 0.16), pelti)
	var lamp: MeshInstance3D = put.call(B.cyl(0.055, 0.045, 0.2, 12), Vector3(HOME_DOOR_X + 0.8, 2.29, fz + 0.16), B.unshaded(Color(1.0, 0.85, 0.55)) if yo else B.mat(Color(0.93, 0.92, 0.86)))
	lamp.name = "ovilamppu"
	put.call(B.boxm(Vector3(2.8, 2.3, 0.06)), Vector3(l / 2.0 - 2.4, 1.45, fz), B.mat(white))  # autotallin ovi
	for k in 5:
		put.call(B.boxm(Vector3(2.8, 0.02, 0.08)), Vector3(l / 2.0 - 2.4, 0.45 + k * 0.45, fz + 0.02), B.mat(Color(0.8, 0.8, 0.8)))
	put.call(B.boxm(Vector3(0.24, 0.05, 0.05)), Vector3(l / 2.0 - 2.4, 0.95, fz + 0.06), pelti)  # autotallin kahva
	# Asfalttipiha ajoliittymineen, reunakivet, autot (vaimon punainen Hyundai ja Volvo), tuija-aita kadun puolella.
	Lavaste.asfaltti(r, Vector2(14.3, 8.7), Vector3(2.55, 0.02, fz + 4.3))
	Lavaste.asfaltti(r, Vector2(9.6, 2.6), Vector3(1.6, 0.018, fz + 9.3))
	for i in 9:
		B.box(r, Vector3(0.1, 0.1, 0.92), Vector3(-4.65, 0.03, fz + 0.55 + i * 0.96), Color(0.55, 0.55, 0.53), false)
	B.parked_car(r, Vector3(-2.5, 0, fz + 4.0), 0.0, Color(0.15, 0.35, 0.75), "volvo")
	var pony := StaticBody3D.new()  # vaimon punainen Hyundai Pony (alkuperäisen pelin malli, Vehicles.pony)
	pony.position = Vector3(4.6, 0, fz + 4.0)
	r.add_child(pony)
	pony.add_child(B.box_shape(Vector3(1.6, 1.4, 4.0), Vector3(0, 0.7, 0)))
	Vehicles.pony(pony, Color(0.7, 0.06, 0.08), "PÄI-196")
	Lavaste.aita(r, Vector3(-l / 2.0 - 3.4, 0, fz + 9.0), Vector3(-4.4, 0, fz + 9.0), 1.65)
	Lavaste.aita(r, Vector3(6.6, 0, fz + 9.0), Vector3(l / 2.0 + 3.4, 0, fz + 9.0), 1.65, 0.95, 5)
	for sx: float in [-1.0, 1.0]:  # rajan aidat naapureihin
		Lavaste.aita(r, Vector3(sx * (l / 2.0 + 3.4), 0, -8.0), Vector3(sx * (l / 2.0 + 3.4), 0, fz + 8.8), 1.55, 0.95, 7 + int(sx))
	# Pyörät ikkunoiden välissä: toinen nojaa kahvastaan seinään (oikea kylki seinää kohti), toinen seisoo tuellaan.
	var nojaa := Polkupyora.rakenna(r, "miesten", Color(0.1, 0.22, 0.45))
	nojaa.transform = Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.BACK, -0.15), Vector3(-3.2, 0, fz + 0.478))
	var tuella := Polkupyora.rakenna(r, "naisten", Color(0.5, 0.07, 0.1), {"tuki": true, "kori": true})
	tuella.position = Vector3(-1.3, 0, fz + 1.0)
	tuella.rotation.y = -PI / 2.0 + 0.12
	return {"glow": glow, "hinge": hinge, "fz": fz}


## Katu ja naapurit: katu talon edessä, katulamppu, postilaatikot, naapurien talot, pihapuut ja metsänreuna takana.
func _kuja(r: Node3D, yo: bool) -> void:
	var fz := HOUSE_D / 2.0
	Lavaste.pinta(r, Vector2(260, 220), Vector3(0, -0.02, -20), Color(0.17, 0.25, 0.09), Color(0.3, 0.38, 0.15))
	Lavaste.asfaltti(r, Vector2(200, 6.0), Vector3(0, 0.01, fz + 13.0))
	for sz: float in [-1.0, 1.0]:  # sorapientareet
		Lavaste.pinta(r, Vector2(200, 0.7), Vector3(0, 0.004, fz + 13.0 + sz * 3.3), Color(0.33, 0.31, 0.27), Color(0.46, 0.43, 0.38), {"fine_scale": 2.0})
	B.mesh(r, B.cyl(0.33, 0.33, 0.012, 20), Vector3(1.6, 0.012, fz + 12.2), Color(0.14, 0.14, 0.15))  # kaivonkansi
	Lavaste.ruoho(r, [Rect2(-12.8, fz + 0.9, 8.0, 7.5), Rect2(-14.0, fz + 9.5, 9.5, 0.5), Rect2(6.7, fz + 9.5, 7.5, 0.5), Rect2(9.8, fz + 0.2, 2.8, 8.2)], 26.0, 0.1)
	Lavaste.ruoho(r, [Rect2(-40, fz + 9.4, 26, 0.6), Rect2(14, fz + 9.4, 26, 0.6)], 14.0, 0.22, 9)
	# Kukkapenkki ikkunoiden alla
	Lavaste.pinta(r, Vector2(4.6, 0.75), Vector3(-7.1, 0.02, fz + 0.45), Color(0.12, 0.08, 0.06), Color(0.2, 0.14, 0.1), {"fine_scale": 2.0})
	Lavaste.kukat(r, "lupiini", Rect2(-9.2, fz + 0.2, 4.2, 0.25), 0.0, 26, 0.7)
	Lavaste.kukat(r, "kakkara", Rect2(-9.3, fz + 0.5, 4.4, 0.3), 0.0, 60, 0.7, 8)
	Lavaste.katulamppu(r, Vector3(-8.8, 0, fz + 9.75), Vector3(0, 0, 1), yo)
	Lavaste.katulamppu(r, Vector3(-38.0, 0, fz + 9.75), Vector3(0, 0, 1), yo)
	Lavaste.katulamppu(r, Vector3(32.0, 0, fz + 9.75), Vector3(0, 0, 1), yo)
	Lavaste.postilaatikot(r, Vector3(7.7, 0, fz + 9.85), [Color(0.16, 0.32, 0.2), Color(0.72, 0.7, 0.64), Color(0.55, 0.14, 0.12)])
	var tumma := Color(0.17, 0.16, 0.16)
	Lavaste.talot(r, [
		["K2", Vector3(-27.0, 0, -1.0), PI, {"l": 15.0, "d": 9.5, "wall": Color(0.8, 0.74, 0.58), "roof": tumma, "trim": Color(0.3, 0.2, 0.14)}],
		["K1", Vector3(26.0, 0, -2.5), PI, {"l": 9.5, "d": 9.0, "wall": Color(0.5, 0.6, 0.68), "roof": Color(0.3, 0.14, 0.12), "trim": Color(0.93, 0.92, 0.88)}],
		["K1", Vector3(-49.0, 0, -2.0), PI, {"l": 9.5, "d": 9.0, "wall": Color(0.78, 0.66, 0.36), "roof": tumma, "trim": Color(0.93, 0.92, 0.88)}],
		["K2", Vector3(50.0, 0, -1.0), PI, {"l": 15.0, "d": 9.5, "wall": Color(0.72, 0.7, 0.66), "roof": tumma, "trim": Color(0.25, 0.17, 0.12)}],
		["K1", Vector3(-13.5, 0, -31.0), PI, {"l": 9.5, "d": 9.0, "wall": Color(0.84, 0.82, 0.74), "roof": Color(0.33, 0.15, 0.12), "trim": Color(0.93, 0.92, 0.88)}],
		["K1", Vector3(12.0, 0, -33.0), PI, {"l": 9.5, "d": 9.0, "wall": Color(0.62, 0.3, 0.2), "roof": tumma, "trim": Color(0.93, 0.92, 0.88)}],
	], 0.4 if yo else 0.0, 8)
	# Pihapuut: koivu ja omenapuut, naapurien männyt, talon takana sekametsä
	var pt: Array = Lavaste.metsikko(Rect2(-85, -78, 170, 38), 190, Vector2(12, 21), Vector3(0.4, 0.35, 0.25), 11)
	pt.append_array([[-11.2, fz + 5.6, 9.5, Forest.BIRCH], [-15.8, -9.0, 14.5, Forest.PINE], [-9.0, -13.5, 16.0, Forest.PINE], [-4.5, -15.0, 11.0, Forest.BIRCH],
		[2.0, -14.0, 15.5, Forest.PINE], [7.5, -12.5, 12.5, Forest.BIRCH], [11.0, -15.5, 17.0, Forest.PINE], [16.5, -8.5, 13.0, Forest.SPRUCE],
		[-19.0, -13.0, 12.0, Forest.SPRUCE], [17.5, fz + 4.0, 7.5, Forest.BIRCH], [-37.0, 3.0, 11.0, Forest.BIRCH], [37.5, 2.5, 12.0, Forest.BIRCH],
		[-17.0, fz + 5.0, 2.2, Forest.BUSH], [-20.0, fz + 7.0, 1.8, Forest.BUSH], [20.5, fz + 5.5, 2.0, Forest.BUSH], [33.0, fz + 5.0, 2.2, Forest.BUSH]])
	Lavaste.puut(r, pt)


func _kaupunki() -> void:
	_clear_stage()
	var r := _stage
	r.global_position = STAGE
	_valo(22.0 * 60.0 + 50.0)
	_kuja(r, true)
	var k := _koti(r, true)
	var glow_mat: StandardMaterial3D = k.glow
	var fz: float = k.fz
	var target := Vector3(NERD_WIN, 1.65, fz)
	_light(r, target + Vector3(0, 0, 0.8), Color(0.4, 0.6, 1.0), 0.9, 4.0)
	_light(r, Vector3(HOME_DOOR_X + 0.8, 2.2, fz + 0.5), Color(1.0, 0.8, 0.5), 0.8, 5.0)
	cs._title.add_theme_font_size_override("font_size", 84)
	cs._title.add_theme_color_override("font_color", Color(1.0, 0.8, 0.2))
	cs._otsikko_nosta()  # taivaalle, ei talon päälle
	var p0 := STAGE + Vector3(-3, 2.5, fz + 19.0)
	var p1 := STAGE + Vector3(NERD_WIN - 0.6, 1.75, fz + 4.2)
	var st := {"fl": 0.0}  # lambdat kaappaavat paikalliset arvoina: tila sanakirjaan
	cs._fade_to(0.0, 1.0)
	cs._title.text = "Olipa kerran..."
	cs._sub.text = "Kesä 1996."
	await _move(p0, STAGE + Vector3(0, 3.0, 0), p1, STAGE + target, 6.0, func(u: float) -> void:
		st.fl += cs.get_process_delta_time()
		glow_mat.albedo_color = Color(0.8, 0.86, 1.0).lerp(Color(1.12, 1.12, 1.1), 0.5 + 0.5 * sin(float(st.fl) * 13.0) * sin(float(st.fl) * 5.3))
		if u > 0.45:
			cs._title.text = ""
		if u > 0.35:  # tunnari kuuluu nörtin huoneen ikkunasta
			_theme(lerpf(-27.0, -15.0, (u - 0.35) / 0.65), 900.0)
		_snap(u, 0.12, "1_koti")
		_snap(u, 0.75, "1_ikkuna"))
	await cs._fade_to(1.0, 0.4)
	cs._sub.text = ""


# --- 2. Huone ja peli ---------------------------------------------------------------------------------------

var _hero: Node3D
var _room: Node3D
const ROOM := Vector3(40, 0, 0)  # STAGE:n sisällä
const SEAT := Vector3(0, 0.48, -0.55)  # tuolin istuinpinta (huoneen koordinaatit), kasvot -Z
const CRT_Z := -1.38


## Nörtin huone: tapetti, parketti, julisteet, hylly, naulakko ja sänky; pöydällä putkinäyttö, jonka ruudussa pyörii peli.
func _build_room() -> void:
	_clear_stage()
	_stage.global_position = STAGE + ROOM
	var r := _stage
	_room = r
	var pala := func(k: Vector3, p: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D: return Kal._laatikko(r, k, p, m, rot)
	var seina := Kal.tapetti(Color(0.44, 0.5, 0.52), Color(0.34, 0.41, 0.45), Color(0.6, 0.56, 0.42), 2, 0.3)
	var lista := B.mat(Color(0.88, 0.87, 0.82))
	pala.call(Vector3(4.4, 0.05, 4.6), Vector3(0, -0.025, -0.2), Kal.lattia(1, Color(0.5, 0.33, 0.18), Color(0.62, 0.43, 0.25), 0.14))
	pala.call(Vector3(4.4, 0.05, 4.6), Vector3(0, 2.625, -0.2), B.mat(Color(0.86, 0.85, 0.81)))
	pala.call(Vector3(4.4, 2.6, 0.1), Vector3(0, 1.3, -2.25), seina)
	pala.call(Vector3(0.1, 2.6, 4.6), Vector3(-2.2, 1.3, -0.2), seina)
	pala.call(Vector3(4.4, 2.6, 0.1), Vector3(0, 1.3, 2.1), seina)
	# Oikea seinä ja oviaukko (z -0.1..0.8), karmit, auki käännetty ovi eteisessä ja valokatkaisin
	pala.call(Vector3(0.1, 2.6, 2.05), Vector3(2.2, 1.3, -1.225), seina)
	pala.call(Vector3(0.1, 2.6, 1.3), Vector3(2.2, 1.3, 1.45), seina)
	pala.call(Vector3(0.1, 0.55, 0.9), Vector3(2.2, 2.325, 0.35), seina)
	for z: float in [-0.14, 0.84]:
		pala.call(Vector3(0.14, 2.12, 0.08), Vector3(2.19, 1.06, z), lista)
	pala.call(Vector3(0.14, 0.08, 1.06), Vector3(2.19, 2.09, 0.35), lista)
	pala.call(Vector3(0.012, 0.08, 0.08), Vector3(2.144, 1.1, 0.98), lista)
	pala.call(Vector3(0.012, 0.04, 0.03), Vector3(2.137, 1.1, 0.98), B.mat(Color(0.95, 0.94, 0.9)))
	for q: Array in [[Vector3(4.3, 0.08, 0.02), Vector3(0, 0.04, -2.19)], [Vector3(4.3, 0.08, 0.02), Vector3(0, 0.04, 2.04)], [Vector3(0.02, 0.08, 4.4), Vector3(-2.14, 0.04, -0.2)],
			[Vector3(0.02, 0.08, 1.95), Vector3(2.14, 0.04, -1.18)], [Vector3(0.02, 0.08, 1.15), Vector3(2.14, 0.04, 1.47)]]:
		pala.call(q[0], q[1], lista)  # jalkalistat
	# Eteinen: seinä, lattia ja takki naulassa
	pala.call(Vector3(1.4, 0.05, 2.4), Vector3(2.95, -0.025, 0.35), Kal.lattia(1, Color(0.42, 0.28, 0.16), Color(0.5, 0.35, 0.2), 0.14))
	pala.call(Vector3(0.1, 2.6, 2.4), Vector3(3.6, 1.3, 0.35), B.mat(Color(0.7, 0.64, 0.5)))
	for z: float in [-0.8, 1.5]:
		pala.call(Vector3(1.4, 2.6, 0.1), Vector3(2.95, 1.3, z), B.mat(Color(0.66, 0.6, 0.47)))
	pala.call(Vector3(1.4, 0.05, 2.4), Vector3(2.95, 2.62, 0.35), lista)
	var nk: Node3D = Kal.naulakko(4, Color(0.5, 0.18, 0.16))
	r.add_child(nk)
	nk.position = Vector3(3.54, 1.65, 0.5)
	nk.rotation.y = -PI / 2.0
	# Ikkuna vasemmalla seinällä: yö, karmit ja verhot
	pala.call(Vector3(0.02, 1.1, 1.0), Vector3(-2.145, 1.5, -0.6), B.unshaded(Color(0.045, 0.065, 0.14)))
	for z: float in [-1.13, -0.6, -0.07]:
		pala.call(Vector3(0.05, 1.2, 0.06), Vector3(-2.13, 1.5, z), lista)
	for y: float in [0.92, 2.08]:
		pala.call(Vector3(0.09, 0.06, 1.14), Vector3(-2.11, y, -0.6), lista)
	for sz: float in [-1.0, 1.0]:
		for i in 6:  # laskokset
			var kv := Color(0.55, 0.28, 0.2).darkened(0.14 * (i % 2))
			pala.call(Vector3(0.05, 1.6, 0.07), Vector3(-2.07 + 0.02 * (i % 2), 1.42, -0.6 + sz * (0.78 - i * 0.055)), B.mat(kv), Vector3(0, 20 if i % 2 == 0 else -20, 0))
	B.tube(r, Vector3(-2.08, 2.24, -1.5), Vector3(-2.08, 2.24, 0.3), 0.012, Color(0.45, 0.3, 0.16))
	var pat: Node3D = Kal.patteri(0.9)
	r.add_child(pat)
	pat.position = Vector3(-2.15, 0, -0.6)
	pat.rotation.y = PI / 2.0
	# Julisteet: takaseinällä koneen yllä ja oven pielessä
	for j: Array in [["METALLIA", Color(0.16, 0.13, 0.2), 0, Vector3(-0.66, 1.56, -2.195), 0.0], ["LEIJONAT -95", Color(0.12, 0.25, 0.6), 1, Vector3(0.82, 1.56, -2.195), 0.0],
			["TUNTURI", Color(0.92, 0.72, 0.3), 2, Vector3(2.145, 1.55, 1.42), -PI / 2.0], ["RUISROCK", Color(0.75, 0.2, 0.15), 0, Vector3(2.145, 1.6, -0.85), -PI / 2.0]]:
		var jl: Node3D = Kal.juliste(j[0], j[1], Color.WHITE, j[2])
		r.add_child(jl)
		jl.position = j[3]
		jl.rotation.y = j[4]
	# Kirjahylly peräseinällä: kirjat, diskettiboksit ja pokaali
	var hylly := Color(0.5, 0.34, 0.2)
	for y: float in [0.05, 0.5, 0.95, 1.4, 1.85]:
		Kal._puu(r, Vector3(1.1, 0.025, 0.26), Vector3(1.2, y, 1.9), hylly)
	for x: float in [0.65, 1.75]:
		Kal._puu(r, Vector3(0.025, 1.85, 0.26), Vector3(x, 0.93, 1.9), hylly)
	pala.call(Vector3(1.1, 1.8, 0.01), Vector3(1.2, 0.95, 2.03), B.mat(hylly.darkened(0.35)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 96
	for y: float in [0.0625, 0.5125, 0.9625, 1.4125]:
		var x := 0.69
		while x < 1.62:
			var w := rng.randf_range(0.02, 0.05)
			var h := rng.randf_range(0.2, 0.32)
			if rng.randf() < 0.14:
				x += 0.08
				continue
			pala.call(Vector3(w, h, 0.18), Vector3(x + w / 2.0, y + h / 2.0, 1.9), B.mat(Color.from_hsv(rng.randf(), rng.randf_range(0.2, 0.65), rng.randf_range(0.3, 0.75))))
			x += w + 0.003
	Kal._osa(r, B.cyl(0.05, 0.03, 0.1, 14), Vector3(1.0, 1.98, 1.88), Kal.rosteri(Color(0.85, 0.66, 0.25)))  # pokaali
	Kal._osa(r, B.cyl(0.035, 0.045, 0.06, 14), Vector3(1.0, 1.893, 1.88), B.mat(Color(0.15, 0.1, 0.08)))
	# Sänky vasemmassa takanurkassa ja matto
	var sanky: Node3D = Kal.sanky(Color(0.55, 0.36, 0.2), Color(0.3, 0.42, 0.62), -1.0, false)
	r.add_child(sanky)
	sanky.position = Vector3(-1.62, 0, 1.0)
	var matto: Node3D = Kal.rasymatto(Vector2(1.7, 1.1), Color(0.55, 0.24, 0.2), Color(0.25, 0.36, 0.5))
	r.add_child(matto)
	matto.position = Vector3(0.35, 0.001, 0.5)
	# Pöytä: kansi 0,76, jalat ja laatikosto
	var wood := Color(0.46, 0.3, 0.17)
	Kal._puu(r, Vector3(1.5, 0.04, 0.78), Vector3(0, 0.74, -1.46), wood)
	for lz: float in [-1.78, -1.14]:
		Kal._puu(r, Vector3(0.05, 0.72, 0.05), Vector3(-0.7, 0.36, lz), wood.darkened(0.25))
	Kal._puu(r, Vector3(0.36, 0.7, 0.68), Vector3(0.54, 0.37, -1.48), wood.darkened(0.12))
	for i in 3:
		Kal._puu(r, Vector3(0.32, 0.2, 0.015), Vector3(0.54, 0.6 - i * 0.22, -1.133), wood)
		pala.call(Vector3(0.1, 0.012, 0.02), Vector3(0.54, 0.62 - i * 0.22, -1.12), Kal.kromi())
	# Tietokone: pöytäkotelo, putkinäyttö ja ruutu, jossa SubViewportin peli
	var beige := Kal.emali(Color(0.78, 0.74, 0.62))
	var beige2 := Kal.emali(Color(0.7, 0.66, 0.55))
	var tumma := B.mat(Color(0.12, 0.12, 0.12))
	pala.call(Vector3(0.44, 0.085, 0.38), Vector3(0, 0.8025, CRT_Z - 0.21), beige)
	pala.call(Vector3(0.12, 0.018, 0.004), Vector3(0.12, 0.812, CRT_Z - 0.019), tumma)  # levykeasema
	pala.call(Vector3(0.03, 0.01, 0.008), Vector3(0.165, 0.795, CRT_Z - 0.018), beige2)
	pala.call(Vector3(0.022, 0.022, 0.008), Vector3(-0.18, 0.8, CRT_Z - 0.018), beige2)
	pala.call(Vector3(0.008, 0.006, 0.004), Vector3(-0.145, 0.8, CRT_Z - 0.018), Kal.hehku(Color(0.2, 0.95, 0.25), 1.5))
	for i in 5:
		pala.call(Vector3(0.09, 0.003, 0.002), Vector3(-0.07, 0.79 + i * 0.009, CRT_Z - 0.019), tumma)
	var ry := 0.99
	pala.call(Vector3(0.24, 0.02, 0.24), Vector3(0, 0.853, CRT_Z - 0.18), beige2)  # näytön jalusta
	for s: float in [-1.0, 1.0]:  # kehys ruudun ympärillä
		pala.call(Vector3(0.04, 0.32, 0.05), Vector3(s * 0.2, ry, CRT_Z - 0.015), beige)
		pala.call(Vector3(0.44, 0.03 if s > 0.0 else 0.04, 0.05), Vector3(0, ry + s * 0.148 - (0.005 if s < 0.0 else 0.0), CRT_Z - 0.015), beige)
	pala.call(Vector3(0.44, 0.33, 0.14), Vector3(0, ry - 0.003, CRT_Z - 0.11), beige)
	pala.call(Vector3(0.34, 0.27, 0.2), Vector3(0, ry - 0.005, CRT_Z - 0.28), beige2)
	for i in 7:  # jäähdytysraot sivuilla ja takana
		for s: float in [-1.0, 1.0]:
			pala.call(Vector3(0.004, 0.008, 0.13), Vector3(s * 0.171, ry - 0.07 + i * 0.022, CRT_Z - 0.28), tumma)
		pala.call(Vector3(0.22, 0.007, 0.004), Vector3(0, ry - 0.07 + i * 0.022, CRT_Z - 0.381), tumma)
	for i in 4:
		pala.call(Vector3(0.022, 0.009, 0.006), Vector3(0.05 + i * 0.03, ry - 0.153, CRT_Z + 0.012), beige2)
	pala.call(Vector3(0.007, 0.005, 0.004), Vector3(0.185, ry - 0.153, CRT_Z + 0.012), Kal.hehku(Color(0.2, 0.95, 0.25), 1.5))
	Kal.putkiketju(r, [Vector3(0.05, 0.9, CRT_Z - 0.38), Vector3(0.2, 0.78, CRT_Z - 0.42), Vector3(0.62, 0.77, CRT_Z - 0.4), Vector3(0.7, 0.4, -2.0)], 0.006, tumma)
	_screen_vp = SubViewport.new()
	_screen_vp.size = Vector2i(320, 240)
	_screen_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var draw := PeliRuutu.new()
	draw.size = Vector2(320, 240)
	_screen_vp.add_child(draw)
	cs.add_child(_screen_vp)
	var scr := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.36, 0.27)
	scr.mesh = q
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_texture = _screen_vp.get_texture()
	scr.material_override = sm
	scr.position = Vector3(0, ry, CRT_Z - 0.008)
	r.add_child(scr)
	# Näppäimistö: runko, viisi näppäinriviä ja numerot erikseen; hiiri ja matto
	pala.call(Vector3(0.46, 0.022, 0.16), Vector3(-0.02, 0.773, -1.08), beige, Vector3(3, 0, 0))
	for ri in 5:
		for ki in 17:
			if ki == 13 and ri < 4:
				continue
			pala.call(Vector3(0.02, 0.01, 0.02), Vector3(-0.225 + ki * 0.0256, 0.79 - ri * 0.0012, -1.14 + ri * 0.028), beige2 if ki in [0, 12, 14, 15, 16] or ri == 4 else B.mat(Color(0.88, 0.86, 0.78)))
	pala.call(Vector3(0.2, 0.004, 0.18), Vector3(0.36, 0.762, -1.14), B.mat(Color(0.14, 0.2, 0.42)))
	var hiiri := Kal._osa(r, B.sphere(0.034, 14), Vector3(0.36, 0.774, -1.14), beige)
	hiiri.scale = Vector3(0.9, 0.5, 1.5)
	Kal.putkiketju(r, [Vector3(0.36, 0.775, -1.19), Vector3(0.34, 0.767, -1.28), Vector3(0.26, 0.767, -1.36), Vector3(0.24, 0.767, -1.7)], 0.0025, beige2)
	for k in 3:
		_can(r, Vector3(0.45 + k * 0.09, 0.76, -1.35 - (k % 2) * 0.1), k == 2)
	# Tuhkakuppi, levykkeet etiketteineen, muistilehtiö ja kynä, keltaiset laput näytön reunassa
	Kal._osa(r, B.cyl(0.07, 0.055, 0.028, 20), Vector3(-0.55, 0.774, -1.3), Kal.lasi(Color(0.75, 0.55, 0.3), 0.75))
	Kal._osa(r, B.cyl(0.055, 0.05, 0.004, 20), Vector3(-0.55, 0.787, -1.3), B.mat(Color(0.3, 0.29, 0.28)))
	for k in 4:
		var dc: Color = [Color(0.08, 0.08, 0.1), Color(0.16, 0.26, 0.55), Color(0.55, 0.13, 0.13), Color(0.12, 0.12, 0.13)][k]
		var dp := Vector3(-0.42 + k * 0.022, 0.762 + k * 0.004, -1.52 + (k % 2) * 0.02)
		pala.call(Vector3(0.09, 0.0035, 0.094), dp, B.mat(dc), Vector3(0, k * 13 - 10, 0))
	pala.call(Vector3(0.066, 0.001, 0.045), Vector3(-0.354, 0.7765, -1.488), B.mat(Color(0.93, 0.92, 0.86)), Vector3(0, 29, 0))
	pala.call(Vector3(0.15, 0.012, 0.21), Vector3(-0.46, 0.766, -1.12), B.mat(Color(0.94, 0.93, 0.87)), Vector3(0, 12, 0))
	for i in 7:
		pala.call(Vector3(0.11 - (i % 3) * 0.02, 0.0006, 0.003), Vector3(-0.465 + i * 0.004, 0.7725, -1.19 + i * 0.022), B.mat(Color(0.2, 0.25, 0.5)), Vector3(0, 12, 0))
	B.tube(r, Vector3(-0.39, 0.777, -1.17), Vector3(-0.42, 0.777, -1.04), 0.004, Color(0.85, 0.65, 0.12))
	for i in 2:
		pala.call(Vector3(0.05, 0.05, 0.001), Vector3(-0.2 + i * 0.012, ry + 0.09 - i * 0.075, CRT_Z + 0.0115), B.mat(Color(0.98, 0.88, 0.35)), Vector3(0, 0, 4 - i * 9))
	# Pöytälamppu hyllyllä seinässä: lämmin valo takaseinään
	var sl: Node3D = Kal.seinalamppu(0)
	r.add_child(sl)
	sl.position = Vector3(-1.35, 1.6, -2.195)
	# Toimistotuoli: tähtijalka pyörineen, istuin ja selkänoja (selkänoja tuolin takana +Z)
	var kv := B.mat(Color(0.2, 0.25, 0.38))
	pala.call(Vector3(0.46, 0.06, 0.44), SEAT - Vector3(0, 0.03, 0), kv)
	pala.call(Vector3(0.42, 0.4, 0.05), SEAT + Vector3(0, 0.36, 0.25), kv, Vector3(-6, 0, 0))
	pala.call(Vector3(0.05, 0.3, 0.02), SEAT + Vector3(0, 0.09, 0.262), tumma)
	Kal._osa(r, B.cyl(0.028, 0.028, 0.3, 12), Vector3(SEAT.x, 0.27, SEAT.z), Kal.kromi())
	for i in 5:
		var su := Vector3(cos(TAU * i / 5.0 + 0.3), 0, sin(TAU * i / 5.0 + 0.3))
		B.tube(r, Vector3(SEAT.x, 0.12, SEAT.z), Vector3(SEAT.x, 0.075, SEAT.z) + su * 0.26, 0.018, Color(0.12, 0.12, 0.12))
		Kal._osa(r, B.sphere(0.028, 10), Vector3(SEAT.x, 0.028, SEAT.z) + su * 0.27, tumma)
	# Valot: ruudun hehku ulos päin (ei valaise näytön omaa koteloa) ja lämmin seinälamppu
	var kajo := SpotLight3D.new()
	kajo.position = Vector3(0, ry, CRT_Z + 0.015)
	kajo.rotation.y = PI  # keila +Z: sankarin kasvoihin
	kajo.light_color = Color(0.5, 0.72, 1.0)
	kajo.light_energy = 0.75
	kajo.spot_range = 3.4
	kajo.spot_attenuation = 0.6  # kasvot eivät pala puhki läheltä
	kajo.spot_angle = 72.0
	kajo.spot_angle_attenuation = 0.6
	kajo.shadow_enabled = true
	r.add_child(kajo)
	_light(r, Vector3(-1.3, 1.68, -1.75), Color(1.0, 0.72, 0.42), 0.9, 3.4)
	var tayte := _light(r, Vector3(1.1, 1.9, -0.2), Color(1.0, 0.86, 0.68), 0.35, 2.6)  # näytön kehys ja pöytä eivät jää mustiksi
	tayte.shadow_enabled = false
	# Sankari tuolilla
	_hero = Looks.make(r, Looks.player())
	Looks.add_cap(_hero)
	_hero.play("Sitting_Idle", 0.0)
	Pose.seat(_hero, Vector3(0, 0, -1), SEAT)
	Pose.feet_to_floor(_hero, 0.0, Vector3(0, 0, -1))


func _ilme(c: Node3D, ilme: String) -> void:
	if c.ilmeet != null:
		c.ilmeet.aseta(ilme)


func _can(r: Node3D, p: Vector3, tipped: bool) -> void:
	var c := Juomat.tee("tolkki:kontio", {"auki": true})
	c.transform = Juomat.maassa("tolkki", p, 0.35, 0.9) if tipped else Juomat.pysty(p, -0.4 + p.x)
	r.add_child(c)


## Sisätilan valo kameralle (loppukuvat.gd): himmeä perusvalo, ei taivasta eikä aurinkoa.
func _sisavalo(vari: Color, energia: float) -> void:
	var lk := Loppukuvat.new(cs)
	lk.n = _stage
	lk._huonevalo(vari, energia)


func _kone() -> void:
	_build_room()
	_sisavalo(Color(0.62, 0.68, 0.85), 0.28)
	var R := STAGE + ROOM
	var scr := R + Vector3(0, 0.99, CRT_Z)
	cs._fade_to(0.0, 0.5)
	_theme(-8.0)
	cs._sub.text = "Teit pelin. Sen nimi oli Normipäivä."
	await _move(R + Vector3(0.68, 1.45, 0.3), scr, R + Vector3(0.42, 1.24, -0.42), scr, 4.0, func(u: float) -> void:
		_snap(u, 0.45, "2_kone"))
	cs._sub.text = ""  # kuva puhuu: ruudulla vaimon karikatyyri
	await _move(R + Vector3(0.42, 1.24, -0.42), scr, R + Vector3(0.3, 1.09, -0.84), scr, 3.5, func(u: float) -> void:
		_snap(u, 0.6, "2_ruutu"))
	await cs._fade_to(1.0, 0.35)


# --- 3. Vaimo ovella --------------------------------------------------------------------------------------

func _vaimo() -> void:
	var R := STAGE + ROOM
	var wife := Looks.make(_room, VAIMO)
	wife.position = Vector3(2.7, 0, 0.35)
	wife.rotation.y = B.yaw_to(Vector3(-1, 0, 0))
	wife.play("Walk", 0.0)
	var stop := Vector3(1.28, 0, -0.48)  # pöydän päässä: näkee ruudun, eikä jää sankarin taakse
	var ceiling := _light(_room, Vector3(0, 2.45, -0.4), Color(1.0, 0.92, 0.75), 0.0, 7.0)  # vaimo sytyttää valon
	var bub := B.bubble(_room, stop + Vector3(0, 1.93, 0), Color.WHITE, 1.0, false)
	bub.voice = "vaimo"
	bub.no_depth_test = true
	var cam_a := R + Vector3(-1.45, 1.42, -1.5)
	var look := R + Vector3(0.55, 1.2, -0.25)
	cs._fade_to(0.0, 0.4)
	cs._sub.text = "Vaimo pelasi sen läpi yhdessä illassa."
	var st := {"walked": false, "talking": false}
	await _move(cam_a, look, cam_a + Vector3(0.15, 0, 0.1), look, 7.5, func(u: float) -> void:
		var t := u * 7.5
		if t < 1.6:
			wife.position = Vector3(2.7, 0, 0.35).lerp(stop, t / 1.6)
		elif not st.walked:
			st.walked = true
			wife.position = stop
			wife.rotation.y = B.yaw_to(Vector3(-1.3, 0, -0.9))
			wife.play("Idle", 0.3)
			ceiling.light_energy = 1.1
		if t > 2.0 and not st.talking:
			st.talking = true
			wife.play("Idle_Talking", 0.3)
			_ilme(wife, "yllattynyt")
			_ilme(_hero, "yllattynyt")
		if t > 4.2:
			_ilme(wife, "vihainen")
		bub.text = "Onko tuo... MINÄ?" if t > 2.0 and t < 5.6 else ""
		_theme(-8.0 if t < 2.0 else -17.0)  # hiljenee, kun vaimo puhuu
		# Sankari kääntää päätä vaimoon päin ja hikoilee
		_hero.set_override("neck_01", Vector3.UP, -0.5 * clampf((t - 2.6) / 0.6, 0.0, 1.0))
		if t > 4.2:
			cs._sub.text = "Hän tunnisti itsensä."
		_snap(t, 3.2, "3_vaimo"))
	bub.text = ""
	var m := _music
	cs.create_tween().tween_property(m, "volume_db", -60.0, 0.4)
	await cs._fade_to(1.0, 0.4)
	m.stop()
	m.queue_free()
	cs._sub.text = ""


# --- 4. Etuovi --------------------------------------------------------------------------------------

## Sankarin urheilukassi (kalusteet.gd) hieman pienempänä. Origo on kassin keskellä, pohja 0,12 m sen alla.
const KASSI_Y := 0.12

func _bag() -> Node3D:
	var bag := Node3D.new()
	var k: Node3D = Kal.urheilukassi(Color(0.15, 0.3, 0.68), false)
	k.scale = Vector3.ONE * 0.85
	k.position.y = -KASSI_Y
	bag.add_child(k)
	return bag


func _ovi() -> void:
	_clear_stage()
	var S := STAGE + Vector3(0, 0, 0)
	_stage.global_position = S
	var r := _stage
	_valo(7.0 * 60.0 + 10.0)  # aamuaurinko julkisivuun
	_kuja(r, false)
	var k := _koti(r, false)
	var hinge: Node3D = k.hinge
	var fz: float = k.fz
	var dx := HOME_DOOR_X
	hinge.rotation.y = deg_to_rad(80)  # auki sisään
	_light(r, Vector3(dx, 2.0, fz - 0.6), Color(1.0, 0.85, 0.55), 0.8, 3.0)  # eteisen valo
	# Vaimo ovensuussa portaan tasolla, sankari pihalla
	var wife := Looks.make(r, VAIMO)
	wife.position = Vector3(dx + 0.05, 0.3, fz + 0.3)  # portaalla oviaukon edessä (aukon tumma levy on fz - 0.03)
	wife.rotation.y = B.yaw_to(Vector3(-0.5, 0, 1))
	wife.play("Idle_Talking", 0.0)
	_ilme(wife, "vihainen")
	var hero := Looks.make(r, Looks.player())
	Looks.add_cap(hero)
	var hero_p := Vector3(dx - 1.3, 0.04, fz + 2.7)
	hero.position = hero_p
	hero.rotation.y = B.yaw_to(Vector3(dx, 0, fz) - Vector3(hero_p.x, 0, hero_p.z))
	hero.play("Idle", 0.0)
	var bag := _bag()
	r.add_child(bag)
	bag.visible = false
	var land := hero_p + Vector3(0.95, KASSI_Y - 0.02, -0.45)  # portaan (fz + 1,1) ja tekstityksen välissä
	var bub := B.bubble(r, Vector3(dx + 0.05, 2.38, fz + 0.3), Color.WHITE, 1.0, false)
	bub.voice = "vaimo"
	bub.no_depth_test = true
	var cam_p := S + Vector3(dx + 1.6, 1.7, fz + 7.4)  # vaimon Hyundai (x 3,8..5,4) jää oikealle rajauksen ulkopuolelle
	var look := S + Vector3(dx - 0.4, 1.0, fz + 1.2)
	cs._fade_to(0.0, 0.4)
	cs._sub.text = "Aamulla kassi lensi pihalle."
	var st := {"thrown": false, "landed": false, "closed": false}
	await _move(cam_p, look, cam_p + Vector3(-0.4, -0.1, -0.8), look, 8.5, func(u: float) -> void:
		var t := u * 8.5
		bub.text = "Mene vaikka Santulle!" if t > 0.2 and t < 3.0 else ""
		if t > 1.0 and t < 1.8:
			if not st.thrown:
				st.thrown = true
				bag.visible = true
				Sfx.play("whoosh", -4.0)
			var q := (t - 1.0) / 0.8
			bag.position = Vector3(dx + 0.1, 1.4, fz + 0.6).lerp(land, q) + Vector3(0, sin(q * PI) * 0.8, 0)
			bag.rotation = Vector3(q * 4.0, q * 2.0, 0)
		elif t >= 1.8 and not st.landed:
			st.landed = true
			bag.position = land
			bag.rotation = Vector3(0, 0.4, 0)
			Sfx.play("cloth", 0.0)
			hero.play("Idle_Talking", 0.2)
		_snap(t, 1.25, "4_kassi")
		if t > 3.4:  # vaimo vetäytyy, ovi kiinni
			wife.visible = false
			hinge.rotation.y = deg_to_rad(lerpf(80.0, 0.0, clampf((t - 3.4) / 0.25, 0.0, 1.0)))
			if not st.closed and t > 3.65:
				st.closed = true
				Sfx.play("door_close", 2.0)
				_shake = 1.0
				hero.play("Idle", 0.2)
				cs._sub.text = "Ovi meni lukkoon."
		if t > 4.0:
			hero.set_override("neck_01", Vector3.RIGHT, 0.35 * clampf((t - 4.0) / 0.6, 0.0, 1.0))  # katse kassiin
		_snap(t, 5.5, "4_ovi"))
	bub.text = ""
	await cs._fade_to(1.0, 0.4)
	cs._sub.text = ""


# --- 5. Puhelinkoppi -------------------------------------------------------------------------------------

func _koppi() -> void:
	_clear_stage()
	var S := STAGE + Vector3(120, 0, 0)
	_stage.global_position = S
	var r := _stage
	_sadevalo()
	Lavaste.kylanraitti(r)
	var unit: Vector3 = Lavaste.koppi(r).laite
	_light(r, Vector3(0, 2.1, 0), Color(1.0, 0.93, 0.76), 1.0, 2.6)
	_light(r, Vector3(0.1, 1.75, 0.4), Color(1.0, 0.93, 0.8), 0.35, 1.2).shadow_enabled = false  # kasvot erottuvat
	_rain(r, Vector3.ZERO)
	# Sankari kopissa kasvot puhelimeen (+X), luuri oikealla korvalla (oikea = +Z kun katse +X)
	var hero := Looks.make(r, Looks.player())
	Looks.add_cap(hero)
	hero.position = Vector3(-0.12, 0.135, 0.04)
	hero.rotation.y = B.yaw_to(Vector3(1, 0, 0.35))
	hero.play("Idle", 0.0)
	var bag := _bag()
	r.add_child(bag)
	bag.position = Vector3(-0.98, KASSI_Y, 0.1)  # kopin kupeessa sateessa
	bag.rotation.y = PI / 2.0
	# Luuri hahmon avaruudessa: varsi Y (yläpää = kuuloke), kupit -X (päätä kohti)
	var musta := B.mat(Color(0.05, 0.05, 0.06))
	var handset := Node3D.new()
	Kal._osa(handset, B.capsule(LUURI_R, 0.2), Vector3.ZERO, musta)
	for sy: float in [-1.0, 1.0]:
		Kal._osa(handset, B.cyl(0.027, 0.024, 0.03, 16), Vector3(-0.016, sy * 0.082, 0), musta, Vector3(0, 0, 90))
	hero.add_child(handset)
	var johto: MeshInstance3D = null
	const EAR := Vector3(0.09, 0.09, -0.01)  # oikea korva pään luusta (cutscene.gd wasted_phone)
	var varsi := Vector3(0.0, 0.8, 0.6).normalized()  # suusta korvaan (hahmon etu -Z)
	var bub := B.bubble(r, Vector3(1.25, 1.72, 0.35), Color.WHITE, 1.0, false)
	bub.no_depth_test = true
	var cam_p := S + Vector3(1.75, 1.6, 3.5)
	var look := S + Vector3(0.15, 1.5, 0.0)
	cs._fade_to(0.0, 0.4)
	cs._sub.text = "Ainoa, joka vastasi, oli Santtu."
	const TUUT := [0.5, 2.7]  # hälytysäänen alut (s): ääni 1 s kuten oikeasti, tauko lyhennetty (oikeasti 4 s)
	const VASTAUS := 4.4
	const KESTO := 10.4
	var st := {"spoke": false, "tuut": 0}
	await _move(cam_p, look, cam_p + Vector3(-0.6, -0.05, -0.95), look, KESTO, func(u: float) -> void:
		var t := u * KESTO
		var ear: Vector3 = hero.bone_position("Head") + hero.bone_delta("Head") * EAR
		var hold := ear + Vector3(0.036, 0, 0) - varsi * 0.078
		handset.position = hold
		handset.basis = Basis(Vector3.RIGHT, varsi, Vector3.RIGHT.cross(varsi))
		Ote.tartu(hero, "_r", LUURI_R, hold - varsi * 0.01, varsi, Vector3.LEFT, Vector3(-0.15, 0.6, -0.8), hold + Vector3(0.22, -0.45, 0.12))
		# Kierrejohto suukappaleesta puhelimen alareunaan, keskeltä roikkuen; lasketaan kerran, kun asento on asettunut
		if johto == null and t > 0.05:
			var a := r.to_local(handset.global_position - handset.global_basis.y * 0.105)
			var c := unit + Vector3(-0.03, -0.2, 0.09)
			var polku := PackedVector3Array()
			for i in 13:
				var w := i / 12.0
				polku.append(a.lerp(c, w) + Vector3(0, -0.2 * sin(w * PI), 0))
			johto = Kal.kierrejohto(polku, 0.0065, 0.0018, 80.0, Color(0.07, 0.07, 0.08))
			r.add_child(johto)
		if t < VASTAUS:
			if st.tuut < TUUT.size() and t >= TUUT[st.tuut]:
				st.tuut += 1
				Sfx.play("linja_tuut", -9.0)
			bub.text = "*tuut...*" if st.tuut > 0 and t < TUUT[st.tuut - 1] + 1.0 else ""
		else:
			bub.text = ""
			if not st.spoke:
				st.spoke = true
				Sfx.speak("santtu", "No tuu sitte Paapeliin. Mutta täällä tehdään töitä.", "Santtu", true)
			cs._sub.text = "Santtu puhelimessa: \"No tuu sitte Paapeliin. Mutta täällä tehdään töitä.\""
		_snap(t, 1.0, "5_koppi")
		_snap(t, 5.0, "5_santtu"))
	bub.text = ""
	await cs._fade_to(1.0, 0.4)
	cs._sub.text = ""


# --- 6. Taksi ---------------------------------------------------------------------------------------------

## Taksimatka kahdessa maisemassa: asfaltilla ohiajo ja tuulilasikuva, sitten leikkaus soratielle, jossa pöly nousee perässä.
func _taksi() -> void:
	_clear_stage()
	_stage.global_position = STAGE
	_valo(18.0 * 60.0 + 20.0)
	const V := 17.0
	const V_SORA := 13.0
	var mk := Matka.new(cs)
	mk.ilta = false
	var tie: Node3D = Maisema.luo(_stage, Vector3.ZERO, {"siemen": 41, "pellot": [[1.0, -130.0, -20.0]], "lato": -80.0, "pituus": 260.0, "ohiajo": [2.8 * V + 5.0, 6.6]})
	var sora: Node3D = Maisema.luo(_stage, Vector3(900, 0, 0), {"siemen": 57, "sora": true, "pituus": 220.0})
	sora.visible = false
	_tasoita(_stage)
	mk.m = tie
	var auto := Node3D.new()
	_stage.add_child(auto)
	var pyorat: Array = Vehicles.taxi(auto)
	var vaki: Array = mk._taksin_vaki(auto)
	mk._ajovalot(auto, Matka.VALOT.mercedes)
	mk._kupla = B.bubble(_stage, Vector3.ZERO, Color.WHITE, 1.0, false)
	mk._kupla.no_depth_test = true
	var kone := Moottori.soitin(cs._props, "auto", -7.0)
	Moottori.kierrokset(kone, 2.0)
	kone.play()
	var askel := func(t: Transform3D, matka: float, _aika: float) -> void:
		auto.global_transform = t
		mk._pyorita(pyorat, matka, 0.31)
	var ohi: Dictionary = mk._ohiajo(2.8, V, 6.6, 0.7, 0.8)
	var ohi_kam: Callable = ohi.kam
	ohi.kam = func(u: float, t: Transform3D, t0: float) -> Array:
		_snap(u, 0.62, "6_ohiajo")
		return ohi_kam.call(u, t, t0)
	await mk._aja([
		ohi.merged({"ala": ["Viimeiset rahat menivät taksiin."]}),
		{"s": 3.0, "ala": [""], "kupla": ["Paapeliin vai? Sehän on keskellä metsää."], "puhuja": vaki[0], "aani": "taksikuski",
			"kohta": func(t: Transform3D) -> Vector3: return t * Vector3(-0.35, Matka.KUPLA_AUTOSSA, 0.0),
			"kam": func(u: float, t: Transform3D, t0: float) -> Array:
				_snap(u, 0.5, "6_taksi")
				return mk._tuulilasista(u, t, t0)},
	], V, askel)
	mk._lopeta_tekstit()
	tie.visible = false
	sora.visible = true
	mk.m = sora
	_tiepoly(auto)
	await mk._aja([
		{"s": 3.6, "ala": ["Vaalasta vielä pitkä pätkä soratietä."], "kam": func(u: float, t: Transform3D, _t0: float) -> Array:
			_snap(u, 0.55, "6_soratie")
			return [t * Vector3(lerpf(-2.6, -1.4, u), lerpf(1.9, 4.2, u), lerpf(11.0, 15.0, u)), t * Vector3(0.0, 0.7, -5.0), 42.0]},
	], V_SORA, askel, 0.7, 20.0)
	kone.stop()
	await cs._fade_to(1.0, 0.4)
	cs._sub.text = ""
	cs._title.text = ""
	cs._cam.fov = 50.0


## Pölyvana takapyörien perässä: jää paikalleen tielle ja hajoaa ilmaan.
func _tiepoly(auto: Node3D) -> void:
	var p := CPUParticles3D.new()
	var q: QuadMesh = Maisema._pilvi_quad(Color(0.82, 0.75, 0.64, 0.5))
	q.size = Vector2.ONE * 1.9
	# Ilman tätä koko (scale_amount) ei vaikuta, ja vielä lähettämättömät hiukkaset piirtyvät mustina autoon.
	(q.material as StandardMaterial3D).billboard_keep_scale = true
	p.mesh = q
	p.amount = 110
	p.lifetime = 2.6
	p.preprocess = 0.3
	p.local_coords = false
	p.position = Vector3(0, 0.3, 2.3)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.8, 0.1, 0.2)
	p.direction = Vector3(0, 0.5, 1)
	p.spread = 40.0
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.6
	p.gravity = Vector3(0.2, 0.25, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.7
	var kaari := Curve.new()
	kaari.add_point(Vector2(0, 0.35))
	kaari.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = kaari
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	p.color_ramp = g
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	auto.add_child(p)


# --- 7. Paapelin piha ja nimiruutu ----------------------------------------------------------------------------

## Paapelin takapiha: taksi tuo sankarin pihatietä mökin taakse (pysäköinti, Paapelin mopo ja RC-helikopterin alusta), jättää
## hänet kassin kanssa takapihalle ja kääntyy takaisin pihatielle (mokki.gd RIDE_LOCAL -> takaseinä). Kamera mökin
## takanurkalla katsoo pihatielle. Lopuksi nimiruutu samaan kuvaan. Koordinaatit mökin paikallisia (+Z = kuisti ja järvi,
## -Z = takapiha ja tie), korkeus Mokki.h.
func _piha() -> void:
	_clear_stage()
	_valo(game.ALKU_KELLO)
	var mk: Node3D = game.mokki
	var kuopat := _tasoita(game)
	var anchor := Node3D.new()
	_stage.add_child(anchor)
	anchor.global_transform = mk.global_transform
	var gp := func(x: float, z: float) -> Vector3: return Vector3(x, Mokki.h(x, z), z)
	var hero_l: Vector3 = gp.call(1.4, -7.2)
	var hero := Looks.make(anchor, Looks.player())
	Looks.add_cap(hero)
	hero.position = hero_l
	var road_a := Vector3(1.0, 0, -4.5)  # pihatien pää takaseinällä
	var road_b := Mokki.RIDE_LOCAL  # Kaisuantien varressa
	var away := (road_b - road_a).normalized()
	hero.rotation.y = B.yaw_to(away)
	hero.play("Idle", 0.0)
	var bag := _bag()
	anchor.add_child(bag)
	bag.position = hero_l + Vector3(0.3, KASSI_Y, -0.8)  # kuvassa sankarin oikealla, tekstityksen yläpuolella
	bag.rotation.y = 0.4
	# Taksi pihatiellä sankarin edessä keula tielle päin: lähtee kohti Kaisuantietä.
	var cab := Node3D.new()
	anchor.add_child(cab)
	var start := road_a + away * 6.5
	var stop := road_a + away * 26.0
	var cab_yaw := B.yaw_to(away)
	Vehicles.maan_mukaan(cab, start, cab_yaw, Mokki.h)  # piha on rinteessä: auto maan mukaan kallelleen
	var pyorat: Array = Vehicles.taxi(cab)
	Vehicles.kuski(cab, "mercedes", Looks.TAXI_DRIVER)
	var cam: Vector3 = mk.to_global(gp.call(5.8, -5.4) + Vector3(0, 2.0, 0))  # sivummalla: sankari kokonaan ja kassi näkyvissä
	var look: Vector3 = mk.to_global(gp.call(-0.8, -11.5) + Vector3(0, 0.25, 0))
	var kone := Moottori.silmukka(cab, "auto", -2.0)
	kone.set_meta("saato", 0.85)  # dieselmersu käy matalammalla
	var edellinen := [0.0, start]  # aika ja paikka: moottorin nopeus liikkeestä
	cs._fade_to(0.0, 0.6)
	cs._sub.text = "Taksi jätti sinut Paapelin takapihalle vain kassi mukana."
	await _move(cam, look, cam + Vector3(0, 0.15, 0), look, 7.5, func(u: float) -> void:
		var t := u * 7.5
		var k := clampf((t - 2.0) / 5.0, 0.0, 1.0)
		var p: Vector3 = start.lerp(stop, k * k)
		Vehicles.maan_mukaan(cab, p, cab_yaw, Mokki.h)
		for w: Node3D in pyorat:
			w.rotation.x = -p.distance_to(start) / 0.31
		if t > float(edellinen[0]):
			var dt: float = t - float(edellinen[0])
			Moottori.aja(kone, p.distance_to(edellinen[1]) / dt, 0.8 if t > 2.0 and t < 6.5 else 0.0, dt)
			edellinen[0] = t
			edellinen[1] = p
		if t > 4.5:
			cs._sub.text = "Nyt elämä pitää louhia takaisin uomilleen."
		_snap(t, 1.5, "7_piha")
		_snap(t, 4.5, "7_taksi_lahtee"))
	cs._title.add_theme_font_size_override("font_size", 130)
	cs._title.add_theme_color_override("font_color", Color(1.0, 0.8, 0.2))
	cs._otsikko_nosta()  # taivaalle: ei sankarin kasvojen päälle
	cs._title.text = "NORMIPÄIVÄ"
	cs._sub.text = "Elämä takaisin uomilleen"
	await cs._wait(1.0)
	await kuva("8_nimi")
	await cs._wait(2.5)
	cs._title.text = ""
	cs._sub.text = ""
	for k: Array in kuopat:
		k[0].set_shader_parameter(k[1], k[2])


## Maanpinnan kuopat matalammiksi iltavaloon: matala aurinko tekee maavarjostimien (ground, ground_blend ja terrain) kuopista
## maastokuvion (avoimet-viat.md V-651). Palauttaa [materiaali, parametri, alkuperäinen arvo] palautusta varten.
const KUOPAT := 0.16

func _tasoita(n: Node) -> Array:
	var out := []
	var nahty := {}
	for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
		var lista: Array = [g.material_override]
		var mi := g as MeshInstance3D
		if mi != null and mi.mesh != null:
			for i in mi.mesh.get_surface_count():
				lista.append(mi.get_active_material(i))
		for m: Material in lista:
			var sm := m as ShaderMaterial
			if sm == null or nahty.has(sm) or sm.shader == null:
				continue
			nahty[sm] = true
			var nimi := sm.shader.resource_path.get_file()
			if nimi == "terrain.gdshader":  # pinnat vektoreina: z = kuopat
				for k: String in ["meadow_p", "forest_p", "field_p", "bog_p", "cut_p"]:
					var v: Variant = sm.get_shader_parameter(k)
					if v is Vector4:
						out.append([sm, k, v])
						sm.set_shader_parameter(k, Vector4(v.x, v.y, v.z * KUOPAT, v.w))
			elif nimi.begins_with("ground"):
				var ennen: Variant = sm.get_shader_parameter("bump")
				out.append([sm, "bump", ennen])
				sm.set_shader_parameter("bump", float(ennen if ennen != null else 0.7) * KUOPAT)
	return out


## Putkinäytön sisältö: alkuperäinen Normipäivä (pikseligrafiikka): punatiilinen talo, pakeneva sankari
## ja iso vihainen vaimo kaulin kädessä (karikatyyri), otsikko ja pyyhkäisyrivit.
class PeliRuutu extends Control:
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var px := size.x / 64.0
		var g := func(x: int, y: int, w: int, h: int, col: Color) -> void:
			draw_rect(Rect2(Vector2(x * px, y * px), Vector2(w * px, h * px)), col)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.35, 0.6, 1.0))
		g.call(0, 34, 64, 14, Color(0.25, 0.7, 0.25))
		g.call(0, 34, 64, 1, Color(0.4, 0.85, 0.35))
		g.call(4, 22, 16, 12, Color(0.75, 0.2, 0.15))
		g.call(2, 18, 20, 4, Color(0.08, 0.08, 0.09))
		g.call(8, 26, 4, 8, Color(0.35, 0.2, 0.1))
		g.call(14, 25, 4, 4, Color(1.0, 0.9, 0.5))
		var run := int(fmod(t * 6.0, 2.0))
		var hx := 26 + int(fmod(t * 2.0, 10.0))
		g.call(hx, 27, 3, 5, Color(0.1, 0.25, 0.6))
		g.call(hx, 24, 3, 3, Color(1.0, 0.85, 0.7))
		g.call(hx, 23, 3, 1, Color(0.1, 0.15, 0.3))
		g.call(hx + run, 32, 1, 2, Color(1, 1, 1))
		var wx := 44
		g.call(wx, 10, 14, 6, Color(0.45, 0.28, 0.16))
		g.call(wx - 1, 13, 16, 9, Color(0.45, 0.28, 0.16))
		g.call(wx + 2, 13, 10, 8, Color(1.0, 0.6, 0.55))
		g.call(wx + 3, 15, 2, 1, Color(0.1, 0.1, 0.1))
		g.call(wx + 9, 15, 2, 1, Color(0.1, 0.1, 0.1))
		g.call(wx + 4, 18, 6, 2, Color(0.6, 0.0, 0.0))
		g.call(wx + 1, 21, 12, 13, Color(0.75, 0.2, 0.35))
		g.call(wx - 4, 18 + int(fmod(t * 4.0, 2.0)), 6, 2, Color(0.85, 0.7, 0.45))
		g.call(wx - 1, 22, 3, 4, Color(1.0, 0.6, 0.55))
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(0, 7 * px), "NORMIPÄIVÄ", HORIZONTAL_ALIGNMENT_CENTER, size.x, int(5 * px), Color(1.0, 0.9, 0.2))
		if fmod(t, 0.8) < 0.5:
			draw_string(font, Vector2(0, 46 * px), "PAKENE!", HORIZONTAL_ALIGNMENT_CENTER, size.x, int(3 * px), Color.WHITE)
		for y in range(0, int(size.y), 3):
			draw_line(Vector2(0, y), Vector2(size.x, y), Color(0, 0, 0, 0.14), 1.0)
