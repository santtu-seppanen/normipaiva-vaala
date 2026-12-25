extends CanvasLayer
## Löylykisa naisen saunassa (kolmiomittauksen iltakiva, K-18 ja vähän rivo): pelaaja ja kaksi kaveria istuvat
## ylälauteella alasti pyyhkeidensä päällä, ja nainen heittää kiukaalle löylyä pitkävartisella kauhalla tasaisin välein.
## Viimeisenä lauteilla istuva voittaa. Paennut nousee, ja istuinpyyhe jää lauteille: hän kävelee ovesta ulos.
## Mekaniikka: tuska kasvaa löylyn mukaan. Hengitysrengas sykkii: haukku (interact) uloshengityksen kohdalla (vihreä
## kaari) laskee tuskaa, väärään aikaan tuska nousee (paniikki). Täysi tuska = pakenet.
## Saunahuone rakennetaan omaksi huoneekseen naisen talon yläpuolelle (kuten olohuone, rasvanappi_hall.gd:n kerros
## LAYER): kerrostalon sähkösauna 90-luvulta (osat saunahuone.gd): kuusipaneeli, kaksi laudetta, sähkökiuas kivineen ja
## suojakaiteineen, laattalattia kaivoineen, ikkuna, ovi, mittarit ja tiimalasi. Lämpö näkyy höyrynä (hiukkaset)
## ja ympäristön sumuna, ei ruudun päälle piirrettynä. Ruudulla vain käyttöliittymä.

signal finished(result: Dictionary)

const Room := preload("res://scripts/ilta_room.gd")
const Hall := preload("res://scripts/rasvanappi_hall.gd")
const Looks := preload("res://scripts/looks.gd")
const B := preload("res://scripts/build.gd")
const Cutscene := preload("res://scripts/cutscene.gd")
const Kalusteet := preload("res://scripts/kalusteet.gd")
const Sisustus := preload("res://scripts/sisustus.gd")
const Saunahuone := preload("res://scripts/saunahuone.gd")

## Saunan koordinaatit: lattia y = 0, takaseinä z = 0 (lauteet), ovi ja kamera +Z:n puolella. -Z on lauteen takaosa,
## istujien etu on +Z.
const ROOM := Vector3(2.8, 2.25, 2.4)  # leveys X, korkeus, syvyys Z
const BENCH_TOP := 1.0  # ylälauteen pinta
const BENCH_D := 0.62  # ylälauteen syvyys takaseinästä
const SEAT_X := [1.45, 0.82, 2.08]  # 0 pelaaja keskellä, 1 vasen, 2 oikea
const KIUAS := Vector3(0.42, 0.0, 1.55)
const PIPE := Vector3(0.26, 0.95, 1.55)  # piippu kiukaan seinänpuoleisessa reunassa (kauhan tieltä), alapää kivien tasolla
const PIPE_R := 0.07
const WOMAN_AT := Vector3(0.3, 0.0, 0.3)  # nainen istuu ylälauteen vasemmassa päässä (x)
const CENTER := Vector3(1.4, 0.0, 1.0)
const LATTIA_Y := 0.015  # laattalattian pinta seinien vieressä (viettää kaivoon)
const KAIVO := Vector2(1.55, 1.6)  # lattiakaivo (x, z)
const IKKUNA := Vector2(0.45, 1.85)  # takaseinän ikkunan keskikohta (x, y)
const IKKUNA_KOKO := Vector2(0.5, 0.3)
const OVI_Z := 1.22  # oviaukon keskikohta oikealla seinällä: pakoreitti (_pako_reitti, z = BENCH_D + 0,55) kulkee siitä
const OVI_W := 0.78  # oviaukko seinässä; karmi (3 cm) seinän paksuudessa, vapaa leveys 0,72 (hahmolle 0,3 m reitin molemmin puolin)
const OVI_H := 1.95
const THROW_EVERY := 6.5
const BREATH := 2.2  # hengityksen jakso (s)
const EXHALE := Vector2(0.55, 0.85)  # uloshengitys jakson osuutena (vihreä kaari)

var site := "vaala"
var anchor: Node3D
var sun: DirectionalLight3D
var style := {}
var people: Array = []  # [pelaaja, vasen kaveri, oikea kaveri, nainen]
var lines := {}
var auto := false

var _room: Node3D
var _env: Environment
var _cam: Camera3D
var _cam_base: Transform3D
var _chars: Array = []
var _sitters: Array = []  # {"pain", "out", "sisu", "skill", "breath_t", "done_cycle", "nod"}
var _towels: Array = []  # lauteille jäävät pyyhkeet (näkyviin paetessa)
var _steam: CPUParticles3D
var _glow: OmniLight3D
var _ladle: Node3D  # löylykauha (-Z = varresta kuppiin, origo kädensijassa)
var _ladle_water: Node3D
var _ladle_cup: Node3D  # kuppi reunuksineen ja vesineen: pidetään pystyssä maailmassa (kallistus vain kaadettaessa)
var _ladle_rest := Vector3.ZERO
var _ladle_min_gap := 9.0  # pienin rako kauhan ja piipun välillä (m), testi tulostaa
var _throw_anim := 9.0  # heiton aika (s): kurotus kiukaalle, kallistus, paluu
var _bubbles: Array = ["", "", "", ""]
var _bubble_t := [0.0, 0.0, 0.0, 0.0]
var _phase := "alku"
var _t := 0.0
var _heat := 1  # löylyjen määrä
var _throw_t := 3.0
var _story := ""
var _ui: Control
var _keys: Node
var _shake := 0.0
var _flash := 0.0  # oma onnistunut / epäonnistunut hengitys (renkaan väri)
var _flash_ok := true
var _sun_mask := 0
var _rng := RandomNumberGenerator.new()
var _order: Array = []  # paenneet järjestyksessä


func _ready() -> void:
	layer = 6
	add_to_group("esc_lopettaa")
	_rng.randomize()
	_build()
	_ui = Control.new()
	_ui.anchor_right = 1.0
	_ui.anchor_bottom = 1.0
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.draw.connect(_draw_ui)
	add_child(_ui)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	add_child(_keys)
	_story = "Löylykisa! Viimeisenä lauteilla voittaa. Hengitä ulos, kun rengas on vihreällä: tuska laskee."
	_say(3, _line("alku", "Löylykisa! Pyyhkeet alle."))


func _exit_tree() -> void:
	if sun != null and is_instance_valid(sun):
		sun.light_cull_mask = _sun_mask
	if is_instance_valid(_room):
		_room.queue_free()


# --- Sauna ja hahmot ----------------------------------------------------------------------------------------------

func _build() -> void:
	_room = Node3D.new()
	anchor.get_parent().add_child(_room)
	_room.top_level = true
	_room.global_transform = Transform3D(Basis(), anchor.global_position + Vector3(-1.4, 250, -6.0))
	if sun != null:
		_sun_mask = sun.light_cull_mask
		sun.light_cull_mask = _sun_mask & ~Hall.LAYER
	# Liikkumattomat osat omaan solmuun: pienet osat yhdistetään ennen hahmoja (sisustus.gd yhdista). Lauteet jäävät suoraan
	# huoneeseen, koska istujien asento tarkistetaan rima kerrallaan (tools/testit/asento.gd).
	var huone := Node3D.new()
	huone.name = "Huone"
	_room.add_child(huone)
	_build_huone(huone)
	_build_kiuas(huone)
	Sisustus.yhdista(huone)
	# Lauteet: ylälaude takaseinää vasten (rimat), alalaude jalkoja varten, tukipilarit.
	var ennen := _room.get_child_count()
	_bench(BENCH_TOP, 0.0, BENCH_D)
	_lautapinta(ennen)
	var step_y := _seat_people()
	ennen = _room.get_child_count()
	_bench(step_y, BENCH_D, 0.42)
	for x: float in _post_xs():
		B.mesh(_room, B.boxm(Vector3(0.06, BENCH_TOP - 0.03, 0.06)), Vector3(x, (BENCH_TOP - 0.03) / 2.0, BENCH_D - 0.06), Saunahuone.RUNKO)
		B.mesh(_room, B.boxm(Vector3(0.06, step_y - 0.03, 0.06)), Vector3(x, (step_y - 0.03) / 2.0, BENCH_D + 0.36), Saunahuone.RUNKO)
	_lautapinta(ennen)
	# Nainen ylälauteen vasemmassa päässä kiukaan puolella, pitkävartinen kauha kädessä, alasti kuten kaikki saunassa.
	var w := Looks.make(_room, _asu(people[3].look, 3))
	w.rotation.y = PI
	w.play("Sitting_Idle", 0.0)
	w.anim.advance(0.01)
	var wp: Vector3 = w.basis * w.bone_position("pelvis")
	w.position = Vector3(WOMAN_AT.x - wp.x, BENCH_TOP + 0.1 - wp.y, BENCH_D * 0.45 - wp.z)
	_chars.append(w)
	_ladle = _make_ladle()
	_ladle_rest = Vector3(WOMAN_AT.x + 0.2, step_y + 0.12, BENCH_D + 0.45)  # kuppi alalauteella naisen polven edessä
	# Kiulu lattialla naisen vieressä, alalauteen edessä.
	Sisustus.aseta(_room, Saunahuone.kiulu(0.13, 0.11, 0.2), Vector3(0.95, LATTIA_Y, 1.25), Vector3(0.5, 0, 1))
	_valot_ja_kamera(KIUAS + Vector3(0.2, 0.4, 0.2), Vector3(ROOM.x / 2.0, ROOM.y - 0.2, 1.4), KIUAS + Vector3(0, 0.85, 0))


## Valot, höyry ja kamera (huone jo rakennettu). Paikat huoneessa: kiukaan hehku, kattovalo ja höyryn lähde kivien päällä.
func _valot_ja_kamera(hehku: Vector3, lamppu: Vector3, hoyry: Vector3) -> void:
	# Valot: kiukaan hehku ja lämmin kattovalo; ympäristö sumuinen (höyry).
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.5, 0.2)
	_glow.light_energy = 1.4
	_glow.omni_range = 2.6
	_glow.position = hehku
	_room.add_child(_glow)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.8, 0.55)
	lamp.light_energy = 1.5
	lamp.omni_range = 4.5
	lamp.shadow_enabled = true
	lamp.position = lamppu
	_room.add_child(lamp)
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.1, 0.07, 0.05)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.85, 0.6, 0.45)
	_env.ambient_light_energy = 0.35
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.fog_enabled = true
	_env.fog_light_color = Color(0.95, 0.85, 0.75)
	_env.fog_density = 0.02
	_env.glow_enabled = true
	_env.glow_intensity = 0.3
	# Höyry kiukaalta.
	_steam = CPUParticles3D.new()
	_steam.amount = 60
	_steam.lifetime = 2.6
	_steam.emitting = false
	_steam.one_shot = true
	_steam.explosiveness = 0.7
	_steam.direction = Vector3(0.3, 1, -0.4)
	_steam.spread = 30.0
	_steam.initial_velocity_min = 0.4
	_steam.initial_velocity_max = 0.9
	_steam.gravity = Vector3(0, 0.15, 0)
	_steam.scale_amount_min = 1.0
	_steam.scale_amount_max = 2.0
	var sm := QuadMesh.new()  # pehmeäreunaiset pilvet kameraan päin (pallot näyttivät kuplilta)
	sm.size = Vector2(0.34, 0.34)
	_steam.mesh = sm
	var haip := Curve.new()  # pilvi kasvaa noustessaan
	haip.add_point(Vector2(0, 0.35))
	haip.add_point(Vector2(1, 1.0))
	_steam.scale_amount_curve = haip
	var vari := Gradient.new()
	vari.set_color(0, Color(1, 1, 1, 1))
	vari.set_color(1, Color(1, 1, 1, 0))
	_steam.color_ramp = vari
	var stm := StandardMaterial3D.new()
	stm.albedo_color = Color(1, 0.97, 0.93, 0.16)
	stm.albedo_texture = Cutscene._savu_tex()
	stm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	stm.vertex_color_use_as_albedo = true
	stm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_steam.material_override = stm
	_steam.position = hoyry
	_room.add_child(_steam)
	_cam = Camera3D.new()
	_cam.fov = 58.0
	_cam.cull_mask = Hall.LAYER
	_cam.environment = _env
	_room.add_child(_cam)
	_frame_cam()
	_cam.current = true
	_set_layers(_room)


func _set_layers(n: Node) -> void:
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers = Hall.LAYER
	if n is Light3D:
		(n as Light3D).light_cull_mask = Hall.LAYER
	for c in n.get_children():
		_set_layers(c)


## Lauteiden tukipilarien x (klonkku_game.gd: keskipilari pois, pelaaja makaa lauteiden alla).
func _post_xs() -> Array:
	return [0.25, ROOM.x / 2.0, ROOM.x - 0.25]


## Huoneen kuori ja seinätavarat (saunahuone.gd): kuusipaneeli pystyyn, katto vaakaan, laattalattia ja kaato kaivoon, ikkuna,
## ovi pakoreitin kohdalla (_pako_reitti), selkänoja, mittarit, tiimalasi, valaisin kattovalon kohdalla ja venttiili.
func _build_huone(h: Node3D) -> void:
	var kuuma := Vector4(KIUAS.x, 0.75, KIUAS.z, 0.95)
	var seina := Saunahuone.paneeli(1, {"kuuma": kuuma, "katonraja": ROOM.y - 0.5})
	var t := Sisustus.T
	Saunahuone.seina(h, Vector3(-0.1, 0, -t), Vector3(ROOM.x + 0.1, ROOM.y, 0), seina,
		[[IKKUNA.x - IKKUNA_KOKO.x / 2.0, IKKUNA.x + IKKUNA_KOKO.x / 2.0, IKKUNA.y - IKKUNA_KOKO.y / 2.0, IKKUNA.y + IKKUNA_KOKO.y / 2.0]])
	Saunahuone.seina(h, Vector3(-0.1, 0, 0), Vector3(0, ROOM.y, ROOM.z), seina)
	Saunahuone.seina(h, Vector3(ROOM.x, 0, 0), Vector3(ROOM.x + 0.1, ROOM.y, ROOM.z), seina,
		[[OVI_Z - OVI_W / 2.0, OVI_Z + OVI_W / 2.0, 0.0, OVI_H]])
	Sisustus.pinta(h, Vector3(ROOM.x, 0.04, ROOM.z), Vector3(ROOM.x / 2.0, ROOM.y + 0.02, ROOM.z / 2.0),
		Saunahuone.paneeli(0, {"siemen": 3.0, "v1": Saunahuone.KUUSI.darkened(0.1)}))
	# Katto-, nurkka- ja jalkalistat (laatta 10 cm). Lauteiden takana ei ole tilaa listoille istujien kohdalla: jalkalista jää alas.
	var laatta := Saunahuone.laatta(Color(0.6, 0.6, 0.57), Color(0.33, 0.32, 0.3), 0.1, Vector4(KAIVO.x, 0, KAIVO.y, 0.5))
	for s: float in [0.0, 1.0]:
		var x := lerpf(0.011, ROOM.x - 0.011, s)
		Saunahuone.lauta(h, Vector3(0.022, 0.035, ROOM.z), Vector3(x, ROOM.y - 0.0175, ROOM.z / 2.0), Saunahuone.KUUSI, 2.0 + s)
		Saunahuone.lauta(h, Vector3(0.022, ROOM.y - 0.1, 0.022), Vector3(x, ROOM.y / 2.0 + 0.05, 0.011), Saunahuone.KUUSI, 4.0 + s)
		var lx := lerpf(0.005, ROOM.x - 0.005, s)
		if s == 0.0:
			Sisustus.pinta(h, Vector3(0.01, 0.1, ROOM.z), Vector3(lx, 0.05, ROOM.z / 2.0), laatta)
		else:  # oikealla jalkalista katkeaa oviaukkoon
			var z0 := OVI_Z - OVI_W / 2.0
			var z1 := OVI_Z + OVI_W / 2.0
			Sisustus.pinta(h, Vector3(0.01, 0.1, z0), Vector3(lx, 0.05, z0 / 2.0), laatta)
			Sisustus.pinta(h, Vector3(0.01, 0.1, ROOM.z - z1), Vector3(lx, 0.05, (z1 + ROOM.z) / 2.0), laatta)
	Saunahuone.lauta(h, Vector3(ROOM.x, 0.035, 0.022), Vector3(ROOM.x / 2.0, ROOM.y - 0.0175, 0.011), Saunahuone.KUUSI, 6.0)
	Sisustus.pinta(h, Vector3(ROOM.x, 0.1, 0.01), Vector3(ROOM.x / 2.0, 0.05, 0.005), laatta)
	Saunahuone.kaatolattia(h, Rect2(0, 0, ROOM.x, ROOM.z), KAIVO, LATTIA_Y, LATTIA_Y - 0.018, laatta)
	Saunahuone.lattiakaivo(h, Vector3(KAIVO.x, LATTIA_Y - 0.015, KAIVO.y))
	var ikkuna := Saunahuone.ikkuna(IKKUNA_KOKO.x, IKKUNA_KOKO.y)
	Sisustus.aseta(h, ikkuna, Vector3(IKKUNA.x, IKKUNA.y - IKKUNA_KOKO.y / 2.0, 0))
	Sisustus.paivita_taivas([ikkuna], 1350.0)  # kesäyö
	_build_ovi(h, laatta)
	# Selkänoja: kaksi rimaa korokkeilla takaseinässä istujien selkien takana.
	for y: float in [1.33, 1.46]:
		Saunahuone.lauta(h, Vector3(ROOM.x - 0.1, 0.085, 0.02), Vector3(ROOM.x / 2.0, y, 0.03), Saunahuone.HAAPA, y * 9.0, Vector3.ZERO, Saunahuone.HAAPA_SYY)
	for x: float in [0.25, ROOM.x / 2.0, ROOM.x - 0.25]:
		Saunahuone.lauta(h, Vector3(0.05, 0.25, 0.02), Vector3(x, 1.395, 0.01), Saunahuone.RUNKO, x)
	Sisustus.aseta(h, Saunahuone.mittaripari(84.0, 26.0), Vector3(2.52, 1.8, 0))
	Sisustus.aseta(h, Saunahuone.tiimalasi(), Vector3(0, 1.5, 0.86), Vector3(1, 0, 0))
	Sisustus.aseta(h, Saunahuone.valaisin(), Vector3(ROOM.x / 2.0, ROOM.y, 1.4))
	Sisustus.aseta(h, Saunahuone.venttiili(), Vector3(2.05, 2.08, 0))
	Sisustus.aseta(h, Saunahuone.selkaharja(), Vector3(ROOM.x, 1.7, 2.05), Vector3(-1, 0, 0))


## Oviaukko oikealla seinällä (V-685): karmi seinän paksuudessa (x ROOM.x … ROOM.x + 0,1), joten mikään ei työnny huoneeseen
## alalauteen pään eteen; ovilehti on auki ulospäin pesuhuoneeseen saranapuolelle (z suurempi reuna) pois pakoreitiltä. Aukon
## takana pesuhuoneen nurkka: laattalattia, laatoitettu seinä ja katto, jotta aukosta ei näy tyhjää.
func _build_ovi(h: Node3D, laatta: ShaderMaterial) -> void:
	var t := 0.1  # seinän paksuus
	var z0 := OVI_Z - OVI_W / 2.0
	var z1 := OVI_Z + OVI_W / 2.0
	var k := 0.03  # karmin paksuus
	var c := Color(0.72, 0.53, 0.33)
	for z: float in [z0 + k / 2.0, z1 - k / 2.0]:
		Saunahuone.lauta(h, Vector3(t, OVI_H, k), Vector3(ROOM.x + t / 2.0, OVI_H / 2.0, z), c.darkened(0.08), z * 3.0)
	Saunahuone.lauta(h, Vector3(t, k, OVI_W), Vector3(ROOM.x + t / 2.0, OVI_H - k / 2.0, OVI_Z), c.darkened(0.08), 7.0)
	# Kynnys lattian tasossa (ei kohoumaa jaloille) ja vuorilistat huoneen puolella aukon ympärillä, 1,5 cm seinästä.
	Saunahuone.lauta(h, Vector3(t, 0.012, OVI_W - 2.0 * k), Vector3(ROOM.x + t / 2.0, LATTIA_Y - 0.006, OVI_Z), c.darkened(0.2), 9.0)
	for z: float in [z0 - 0.025, z1 + 0.025]:
		Saunahuone.lauta(h, Vector3(0.015, OVI_H + 0.05, 0.05), Vector3(ROOM.x - 0.0075, (OVI_H + 0.05) / 2.0, z), c, z * 5.0)
	Saunahuone.lauta(h, Vector3(0.015, 0.05, OVI_W + 0.1), Vector3(ROOM.x - 0.0075, OVI_H + 0.025, OVI_Z), c, 11.0)
	# Ovilehti: saranat aukon z1-reunassa seinän ulkopinnalla, auki 100° ulospäin (lehti kohti +X).
	var sarana := Node3D.new()
	sarana.name = "Saunanovi"
	h.add_child(sarana)
	sarana.position = Vector3(ROOM.x + t + 0.02, LATTIA_Y, z1 - k)
	sarana.rotation.y = deg_to_rad(-100.0)
	var lw := OVI_W - 2.0 * k
	var lh := OVI_H - k - 0.02
	for z: float in [-0.0375, -(lw - 0.0375)]:
		Saunahuone.lauta(sarana, Vector3(0.04, lh, 0.075), Vector3(0, lh / 2.0 + 0.01, z), c, 5.0 + z)
	for y: float in [0.1, lh - 0.045]:
		Saunahuone.lauta(sarana, Vector3(0.04, 0.09, lw - 0.15), Vector3(0, y + 0.01, -lw / 2.0), c, 8.0 + y)
	Sisustus.laatikko(sarana, Vector3(0.006, lh - 0.2, lw - 0.15), Vector3(0, lh / 2.0 + 0.03, -lw / 2.0), Kalusteet.lasi(Color(0.34, 0.2, 0.1), 0.6))
	for sx: float in [-1.0, 1.0]:  # vedin molemmin puolin
		Sisustus.osa(sarana, B.cyl(0.014, 0.014, 0.28, 12), Vector3(sx * 0.055, 1.05, -(lw - 0.045)), Kalusteet.puu(c.darkened(0.2), 1))
		for sy: float in [-1.0, 1.0]:
			Sisustus.osa(sarana, B.cyl(0.011, 0.011, 0.035, 10), Vector3(sx * 0.0375, 1.05 + sy * 0.1, -(lw - 0.045)), Kalusteet.puu(c.darkened(0.25), 1), Vector3(0, 0, 90))
	for sy: float in [0.12, 0.88]:
		Sisustus.osa(sarana, B.cyl(0.009, 0.009, 0.09, 10), Vector3(0, lh * sy, 0.005), Kalusteet.kromi())
	# Pesuhuoneen nurkka aukon takana: laattalattia, vaalea laattaseinä vastapäätä ja sivuilla, tumma katto.
	var px := ROOM.x + t
	var pw := 1.3
	# Nurkka kattaa aukon ja auki olevan ovilehden (z 0,4 … 2,1), muttei ylety huoneen etureunaan asti, ettei se näy ulkokuvissa.
	var pz0 := 0.4
	var pz1 := 2.1
	var pd := pz1 - pz0
	var pm := (pz0 + pz1) / 2.0
	var seina_l := Saunahuone.laatta(Color(0.82, 0.83, 0.8), Color(0.55, 0.56, 0.54), 0.15)
	Sisustus.pinta(h, Vector3(pw, 0.02, pd), Vector3(px + pw / 2.0, LATTIA_Y - 0.01, pm), laatta)
	Sisustus.pinta(h, Vector3(0.02, ROOM.y, pd), Vector3(px + pw + 0.01, ROOM.y / 2.0, pm), seina_l)
	for z: float in [pz0 - 0.01, pz1 + 0.01]:
		Sisustus.pinta(h, Vector3(pw, ROOM.y, 0.02), Vector3(px + pw / 2.0, ROOM.y / 2.0, z), seina_l)
	Sisustus.laatikko(h, Vector3(pw, 0.02, pd), Vector3(px + pw / 2.0, ROOM.y + 0.01, pm), B.mat(Color(0.72, 0.72, 0.7)))


## Laude: rimat (6 cm, 1 cm raot) syvyyssuunnassa z0..z0+depth korkeudella y.
func _bench(y: float, z0: float, depth: float) -> void:
	var n := floori(depth / 0.07)
	for i in n:
		B.mesh(_room, B.boxm(Vector3(ROOM.x - 0.08, 0.035, 0.06)), Vector3(ROOM.x / 2.0, y - 0.018, z0 + 0.035 + i * 0.07),
			Color(0.86, 0.7, 0.48).darkened(0.04 * (i % 2)))
	B.mesh(_room, B.boxm(Vector3(ROOM.x - 0.08, 0.08, 0.03)), Vector3(ROOM.x / 2.0, y - 0.07, z0 + depth - 0.02),
		Color(0.7, 0.52, 0.32))
	for x: float in _post_xs():  # poikkipuut rimojen alla
		B.mesh(_room, B.boxm(Vector3(0.05, 0.06, depth - 0.08)), Vector3(x, y - 0.066, z0 + depth / 2.0 - 0.01), Color(0.7, 0.52, 0.32))


## Lauteiden puut (huoneen lapset numerosta alkaen, mitat ennallaan) höylätyksi puuksi: jokaisella rimalla omat lustot, ja rimoihin
## puutapit poikkipuiden kohdalle.
func _lautapinta(alkaen: int) -> void:
	var tapit := Sisustus.Era.new()
	for i in range(alkaen, _room.get_child_count()):
		var mi := _room.get_child(i) as MeshInstance3D
		if mi == null or not mi.mesh is BoxMesh:
			continue
		var k := (mi.mesh as BoxMesh).size
		var rima := k.x > 1.0 and k.y < 0.05
		var akseli := 0 if k.x > 0.2 else (1 if k.y > 0.2 else 2)
		var c := Saunahuone.HAAPA if rima else Saunahuone.RUNKO.lightened(0.12 if k.x > 1.0 else 0.0)
		mi.material_override = Saunahuone.lautapuu(c, akseli, float(i) * 1.37, Saunahuone.HAAPA_SYY if rima else Saunahuone.KUUSI_SYY, 0.12 if rima else 0.3)
		if rima:
			for x: float in [0.25, ROOM.x - 0.25]:
				tapit.lierio(0.008, 0.008, 0.001, mi.position + Vector3(x - ROOM.x / 2.0, k.y / 2.0, 0), Color(0.5, 0.33, 0.18))
	tapit.valmis(_room, "Tapit")


## Sähkökiuas kivineen (vaippa ja reunus samassa paikassa ja samankokoisena kuin törmäyksissä ja löylynheitossa: kivien huippu jää
## kauhan alle), puinen suojakaide ja syöttökaapeli seinän kytkentärasiaan. Kerrostalon sähkökiukaassa ei ole piippua: PIPE on
## yhä kauhan radan mittauspiste (_place_ladle).
func _build_kiuas(h: Node3D) -> void:
	Sisustus.aseta(h, Saunahuone.sahkokiuas(Vector3(0.48, 0.82, 0.48), 0.885), KIUAS + Vector3(0, LATTIA_Y, 0), Vector3(1, 0, 0))
	Saunahuone.kaide(h, [Vector2(0.0, KIUAS.z - 0.275), Vector2(0.7, KIUAS.z - 0.275), Vector2(0.7, KIUAS.z + 0.285), Vector2(0.0, KIUAS.z + 0.285)], 0.56)
	var kumi := B.mat(Color(0.05, 0.05, 0.05))
	Sisustus.laatikko(h, Vector3(0.035, 0.09, 0.09), Vector3(0.0175, 0.36, KIUAS.z + 0.05), Kalusteet.emali(Color(0.9, 0.9, 0.87)))
	Kalusteet.putkiketju(h, [Vector3(0.02, 0.32, KIUAS.z + 0.05), Vector3(0.03, 0.2, KIUAS.z + 0.05), Vector3(0.09, 0.14, KIUAS.z + 0.03), Vector3(0.22, 0.15, KIUAS.z)], 0.007, kumi)


const LADLE_LEN := 0.74  # kädensijasta kupin keskelle


## Löylykauha: sorvattu puuvarsi nupilla, messinkiholkki ja alaspäin taipuva kaula, kupera messinkikuppi reunuksineen
## ja vesi kupissa. -Z = varresta kuppiin; kuppi roikkuu kaulan päässä aukko ylöspäin.
func _make_ladle() -> Node3D:
	var l := Node3D.new()
	_room.add_child(l)
	var wood := Color(0.62, 0.42, 0.24)
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.78, 0.55, 0.28)
	brass.metallic = 0.8
	brass.roughness = 0.35
	B.mesh(l, B.sphere(0.022, 10), Vector3(0, 0, 0.1), wood.darkened(0.15))  # nuppi varren päässä
	var handle := MeshInstance3D.new()  # kapeneva varsi kädensijasta holkkiin
	var hm := CylinderMesh.new()
	hm.top_radius = 0.0175
	hm.bottom_radius = 0.012
	hm.height = 0.7
	hm.radial_segments = 10
	handle.mesh = hm
	handle.material_override = B.mat(wood)
	handle.rotation.x = -PI / 2.0  # sylinterin y -> -Z
	handle.position = Vector3(0, 0, 0.1 - 0.35)
	l.add_child(handle)
	for z: float in [0.04, -0.02]:  # tummat syyrenkaat kädensijassa
		B.mesh(l, B.cyl(0.0182, 0.0182, 0.006, 10), Vector3(0, 0, z), wood.darkened(0.35), Vector3(PI / 2.0, 0, 0))
	var ferrule := MeshInstance3D.new()
	ferrule.mesh = B.cyl(0.014, 0.013, 0.05, 10)
	ferrule.material_override = brass
	ferrule.rotation.x = PI / 2.0
	ferrule.position = Vector3(0, 0, -0.62)
	l.add_child(ferrule)
	var neck := B.tube(l, Vector3(0, 0, -0.64), Vector3(0, -0.035, -LADLE_LEN + 0.04), 0.006, Color.WHITE)
	neck.material_override = brass
	var cup := MeshInstance3D.new()  # avoin kuppi: kylki ja pohja, sisäpinta näkyy (cull pois)
	var cm := CylinderMesh.new()
	cm.top_radius = 0.052
	cm.bottom_radius = 0.036
	cm.height = 0.055
	cm.radial_segments = 18
	cm.cap_top = false
	cup.mesh = cm
	var cup_mat: StandardMaterial3D = brass.duplicate()
	cup_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cup.material_override = cup_mat
	var grp := Node3D.new()
	grp.position = Vector3(0, -0.06, -LADLE_LEN)
	l.add_child(grp)
	_ladle_cup = grp
	grp.add_child(cup)
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.048
	tm.outer_radius = 0.057
	tm.rings = 18
	tm.ring_segments = 6
	rim.mesh = tm
	rim.material_override = brass
	rim.position = Vector3(0, 0.0275, 0)
	grp.add_child(rim)
	var water := MeshInstance3D.new()
	water.mesh = B.cyl(0.046, 0.046, 0.004, 16)
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.45, 0.62, 0.75, 0.8)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.roughness = 0.05
	water.material_override = wm
	water.position = Vector3(0, 0.015, 0)
	grp.add_child(water)
	_ladle_water = water
	return l


## Kauha naisen oikeassa kädessä: levossa kuppi alalauteella polven edessä, heitossa käsi kurottaa ja kuppi nousee
## kiukaan kivien ylle, kallistuu (vesi kaatuu, höyry) ja palaa. Käsi IK:lla kädensijaan.
func _place_ladle(delta: float) -> void:
	var w: Node3D = _chars[3]
	_throw_anim += delta
	var t := _throw_anim
	var reach := smoothstep(0.0, 0.55, t) * (1.0 - smoothstep(1.3, 1.9, t))
	var pour := smoothstep(0.6, 0.85, t) * (1.0 - smoothstep(1.05, 1.35, t))
	var sh := _room.to_local(w.to_global(w.bone_position("upperarm_r")))
	var over := KIUAS + Vector3(0.1, 0.98, 0.1)  # kivien etuosan yllä (piippu on kiukaan takareunassa)
	var cup := _ladle_rest.lerp(over, reach)
	var dir := (cup - sh)
	var dist := dir.length()
	dir = dir / maxf(dist, 0.001)
	var hand := sh + dir * clampf(dist - LADLE_LEN, 0.22, 0.5)
	cup = hand + dir * LADLE_LEN
	var inv := w.transform.affine_inverse()
	w.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", inv * hand, inv * (hand + Vector3(0.25, -0.35, -0.1)))
	# Kauha kämmenen keskelle sen mukaan, mihin käsi IK:lla oikeasti päätyi (ranne + kämmen kyynärvarren jatkeena).
	var wr := _room.to_local(w.to_global(w.bone_position("hand_r")))
	var el := _room.to_local(w.to_global(w.bone_position("lowerarm_r")))
	var grip := wr + (wr - el).normalized() * 0.075
	dir = (cup - grip).normalized()
	cup = grip + dir * LADLE_LEN
	_ladle.position = grip
	_ladle.look_at(_room.to_global(cup), Vector3.UP)
	for i in 11:  # rako piippuun pitkin vartta ja kuppia (piippu pystysuora PIPE.y:stä ylös)
		var q := grip.lerp(cup + Vector3(0, -0.05, 0), i / 10.0)
		if q.y > PIPE.y - 0.03:
			var r := 0.06 if i == 10 else 0.02
			_ladle_min_gap = minf(_ladle_min_gap, Vector2(q.x - PIPE.x, q.z - PIPE.z).length() - PIPE_R - r)
	# Kuppi roikkuu kaulan päässä aukko ylöspäin; kaadettaessa se kallistuu varren suunnassa poispäin naisesta.
	var fwd := Vector3(dir.x, 0, dir.z).normalized()
	var tilt := Basis(fwd.cross(Vector3.UP).normalized(), -pour * 1.7)
	_ladle_cup.global_basis = _room.global_basis * tilt
	_ladle_cup.global_position = _room.to_global(cup + Vector3(0, -0.05, 0))
	_ladle_water.visible = t < 0.8 or t > 2.2
	Room.set_layers(_ladle)


## Ulkonäkö saunassa: sama kuin Uiton ja mökin saunassa (cutscene.gd sauna_look): alasti ja paljain jaloin, miehet ja
## nainen. Pyyhe on istuimena lauteella (_seat_people).
static func _nude_look(base: Dictionary) -> Dictionary:
	return Cutscene.sauna_look(base)


## Kisaajan asu (aliluokka voi vaihtaa).
func _asu(base: Dictionary, i := -1) -> Dictionary:
	var look := _nude_look(base)
	if i >= 0 and i < people.size() and String(people[i].get("id", "")) == "timo":  # Sivikki-Timo saunoo sukat jalassa
		look["sukat"] = Color(0.93, 0.93, 0.9)
		look["sukka_raidat"] = Color(0.75, 0.1, 0.1)
	return look


## Istujat ylälauteelle: lantio laudepinnan yläpuolelle. Palauttaa alalauteen korkeuden jalkapohjien alle (mitattu
## matalimman jalkaterän luusta, jotta jalat lepäävät eivätkä mene laudetta läpi).
func _seat_people() -> float:
	var towel_cols := [Color(0.95, 0.95, 0.92), Color(0.25, 0.45, 0.75), Color(0.85, 0.3, 0.2)]
	var low := 9.0
	for s in 3:
		var c := Looks.make(_room, _asu(people[s].look, s))
		c.rotation.y = PI  # etu +Z
		c.play("Sitting_Idle", 0.0)
		c.anim.advance(0.01)
		var pel: Vector3 = c.basis * c.bone_position("pelvis")
		c.position = Vector3(SEAT_X[s] - pel.x, BENCH_TOP + 0.1 - pel.y, BENCH_D * 0.45 - pel.z)
		_chars.insert(s, c)
		for f in ["ball_l", "ball_r", "foot_l", "foot_r"]:
			low = minf(low, c.to_global(c.bone_position(f)).y - _room.global_position.y)
		_sitters.append({"pain": 0.0, "out": false, "sisu": 1.0, "skill": 0.75, "breath_t": _rng.randf() * BREATH,
			"done_cycle": -1, "nod": 0.0})
		# Pyyhe istuimena (suomalaiseen tapaan alasti pyyhkeen päällä); jää lauteille, kun istuja pakenee.
		var tw := MeshInstance3D.new()
		tw.mesh = B.boxm(Vector3(0.5, 0.012, 0.42))
		tw.material_override = B.mat(towel_cols[s])
		tw.position = Vector3(SEAT_X[s], BENCH_TOP + 0.006, BENCH_D * 0.5)
		tw.rotation.y = _rng.randf_range(-0.12, 0.12)
		_room.add_child(tw)
		_towels.append(tw)
	# Luonteet: Esa ja Tero sisukkaita, Timolla sukat jalassa (tuskaisempi), Joni tasainen.
	for s in [1, 2]:
		match String(people[s].id):
			"esa":
				_sitters[s].sisu = 0.85
				_sitters[s].skill = 0.8
			"tero":
				_sitters[s].sisu = 0.9
				_sitters[s].skill = 0.72
			"timo":
				_sitters[s].sisu = 1.1
				_sitters[s].skill = 0.7
			_:
				_sitters[s].skill = 0.68
	return clampf(low - 0.03, 0.35, BENCH_TOP - 0.3)


## Kamera oven puolelta: kolme istujaa ja kiuas ruudulle, istujien päät yläosaan (projisoitu, ei arvata).
func _frame_cam() -> void:
	var vs := get_viewport().get_visible_rect().size
	var aim := Vector3(1.2, 1.15, 0.6)
	for i in 40:
		var d := 0.0 + i * 0.06
		var eye := Vector3(1.85, 1.6 + d * 0.15, ROOM.z - 0.15 + d)
		_cam.transform = Transform3D(Basis.looking_at(aim - eye, Vector3.UP), eye)
		var l := _cam.unproject_position(_room.to_global(Vector3(SEAT_X[1] - 0.3, BENCH_TOP + 0.6, 0.3)))
		var r := _cam.unproject_position(_room.to_global(Vector3(SEAT_X[2] + 0.3, BENCH_TOP + 0.6, 0.3)))
		var k := _cam.unproject_position(_room.to_global(KIUAS + Vector3(-0.2, 0.7, 0)))
		var w := _cam.unproject_position(_room.to_global(Vector3(WOMAN_AT.x - 0.2, BENCH_TOP + 0.8, 0.3)))
		if l.x >= vs.x * 0.05 and r.x <= vs.x * 0.97 and k.x >= 0.0 and w.x >= vs.x * 0.02 and w.y >= vs.y * 0.08:
			break
	_cam_base = _cam.transform


# --- Kisa ---------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	_place_ladle(delta)
	for s in 4:
		if _bubble_t[s] > 0.0:
			_bubble_t[s] -= delta
			if _bubble_t[s] <= 0.0:
				_bubbles[s] = ""
	if Input.is_action_just_pressed("mount") and _phase != "loppu" and _phase != "valmis":
		_finish({"luovutti": true, "kiva": "loyly"})
		return
	match _phase:
		"alku":
			if _t > 3.0:
				_phase = "kisa"
				_t = 0.0
				_story = ""
		"kisa":
			_race(delta)
		"loppu":
			if _pressed() or (auto and _t > 2.0):
				_finish({"voitto": _winner() == 0, "loylyt": _heat, "kiva": "loyly"})
	for s in 3:
		var e: Dictionary = _sitters[s]
		e.nod = move_toward(e.nod, 0.0, delta * 1.5)
		if not e.out:
			var c: Node3D = _chars[s]
			# Hengitys näkyy rinnassa ja päässä; tuska painaa päätä alas.
			c.set_override("spine_03", Vector3.RIGHT, sin((_t + e.breath_t) / BREATH * TAU) * 0.04 - e.pain * 0.12)
			c.set_override("neck_01", Vector3.RIGHT, e.pain * 0.35 + e.nod)
	_flash = maxf(0.0, _flash - delta * 2.0)
	_shake = maxf(0.0, _shake - delta * 2.5)
	_cam.transform = _cam_base.translated_local(Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.02)
	_env.fog_density = lerpf(_env.fog_density, minf(0.02 + 0.005 * _heat, 0.06), delta)
	_glow.light_energy = 1.3 + sin(_t * 7.0) * 0.12 + 0.05 * _heat
	_update_keys()
	_ui.queue_redraw()


func _pressed() -> bool:
	return Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump")


## Hengityksen vaihe 0..1 istujalle s (pelaajalla pelin kello, tekoälyllä oma vaihe).
func _phase_of(s: int) -> float:
	var e: Dictionary = _sitters[s]
	return fmod(_t + (0.0 if s == 0 else float(e.breath_t)), BREATH) / BREATH


func _race(delta: float) -> void:
	# Löylyä tasaisin välein: höyry, sihahdus, tärähdys.
	_throw_t -= delta
	if _throw_t <= 0.0:
		_throw_t = THROW_EVERY
		_heat += 1
		_throw_anim = 0.0
		get_tree().create_timer(0.75).timeout.connect(func() -> void:
			if not is_instance_valid(_steam):
				return
			_steam.restart()
			Sfx.play("loyly", -5.0)
			_shake = 0.6)
		if _rng.randf() < 0.6:
			_say(3, _line("heitto", "Lisää löylyä!"))
	var rate := 0.008 + 0.0065 * _heat
	for s in 3:
		var e: Dictionary = _sitters[s]
		if e.out:
			continue
		e.pain += rate * float(e.sisu) * delta
		var cyc := floori((_t + (0.0 if s == 0 else float(e.breath_t))) / BREATH)
		var ph := _phase_of(s)
		if s == 0 and not auto:
			if _pressed():
				_breathe(s, ph >= EXHALE.x and ph <= EXHALE.y and cyc != int(e.done_cycle), cyc)
		elif ph > (EXHALE.x + EXHALE.y) / 2.0 and cyc != int(e.done_cycle):
			var skill: float = 0.92 if s == 0 else float(e.skill)
			_breathe(s, _rng.randf() < skill, cyc)
		if e.pain >= 1.0:
			_flee(s)
	var left := _sitting()
	if left.size() == 1 or _sitters[0].out:
		_end()


func _breathe(s: int, ok: bool, cyc: int) -> void:
	var e: Dictionary = _sitters[s]
	e.done_cycle = cyc
	e.pain = clampf(e.pain + (-0.12 if ok else 0.06), 0.0, 1.0)
	e.nod = -0.15 if ok else 0.2
	if s == 0:
		_flash = 1.0
		_flash_ok = ok
		Sfx.play("breath" if ok else "pant", -8.0, 1.0)


func _sitting() -> Array:
	var out: Array = []
	for s in 3:
		if not _sitters[s].out:
			out.append(s)
	return out


## Paon alku, loppu (huoneessa) ja kesto (s): alalauteen edestä oikealle kohti ovea (+X), ei kameran editse.
func _pako_reitti(s: int) -> Array:
	return [Vector3(SEAT_X[s], 0.0, BENCH_D + 0.55), Vector3(ROOM.x + 0.3, 0.0, BENCH_D + 0.55), 1.6]


## Pako: nousee lauteilta, istuinpyyhe jää lauteelle, ja kävelee ovesta ulos.
func _flee(s: int) -> void:
	var e: Dictionary = _sitters[s]
	e.out = true
	_order.append(s)
	var old: Node3D = _chars[s]
	var at := old.position
	old.queue_free()
	var c := Looks.make(_room, _asu(people[s].look, s))
	var reitti := _pako_reitti(s)
	c.position = reitti[0]
	c.rotation.y = B.yaw_to(reitti[1] - reitti[0])
	c.play("Walk", 0.0, 1.4)
	_chars[s] = c
	_set_layers(c)
	var tw := c.create_tween()
	tw.tween_property(c, "position", reitti[1], reitti[2])
	tw.tween_callback(func() -> void: c.visible = false)
	Sfx.play("door", -8.0)
	Sfx.play("step_wood", -10.0)
	_shake = 0.5
	if s == 0:
		_say(3, _line("pakenee_sina", "Pyyhe jäi lauteille!"))
	else:
		var own: Array = lines.get("pakenee", {}).get(String(people[s].id), [])
		_say(s, own.pick_random() if not own.is_empty() else "Mää lähen!")
	var _unused := at


func _winner() -> int:
	var left := _sitting()
	if left.size() == 1:
		return left[0]
	# Pelaaja pakeni, ja muita on vielä lauteilla: vähiten tuskainen voittaa.
	var best := -1
	for s: int in left:
		if best < 0 or _sitters[s].pain < _sitters[best].pain:
			best = s
	return best if best >= 0 else 1


func _end() -> void:
	_phase = "loppu"
	_t = 0.0
	var w := _winner()
	Sfx.palaute(_tulosaani(w))
	if w == 0:
		_story = "Voitit! %d löylyä, ja kaverit pakenivat pyyhkeet lauteille. %s heittää vielä yhden sulle." % [_heat,
			people[3].name]
		_say(3, _line("voitto", "Sää kestit."))
	else:
		_story = "%s voitti %d löylyllä. Sun pyyhe jäi lauteille, ja kaikki näki." % [people[w].name, _heat]
		var t: String = _line("havio", "%s voitti!")
		_say(3, t % people[w].name if "%s" in t else t)


func _tulosaani(w: int) -> String:
	return "voitto" if w == 0 else "havio"


func _finish(r: Dictionary) -> void:
	if _phase == "valmis":
		return
	_phase = "valmis"
	r["jarjestys"] = _order.duplicate()  # lähteneiden paikat (0 = pelaaja) lähtöjärjestyksessä
	finished.emit(r)
	queue_free()


# --- Puhe ja käyttöliittymä ---------------------------------------------------------------------------------------

func _line(key: String, fallback: String) -> String:
	var l: Variant = lines.get(key, [])
	return (l as Array).pick_random() if l is Array and not (l as Array).is_empty() else fallback


func _say(s: int, text: String) -> void:
	_bubbles[s] = "%s: %s" % [people[s].name, text] if s != 0 else text
	_bubble_t[s] = 3.4


func _update_keys() -> void:
	match _phase:
		"kisa":
			_keys.set_text("%s hengitä ulos (vihreällä)   %s lopeta" % [Settings.cap("interact"), Settings.cap("mount")])
		"loppu":
			_keys.set_text("%s jatka" % Settings.cap("interact"))
		_:
			_keys.set_text("%s lopeta" % Settings.cap("mount"))


func _draw_ui() -> void:
	var vs := _ui.size
	var font := ThemeDB.fallback_font
	var names: Array = []
	for s: int in _sitting():
		names.append("Sinä" if s == 0 else String(people[s].name))
	var top := "LÖYLYKISA   Löylyjä %d   Lauteilla: %s" % [_heat, ", ".join(names)]
	Room.box(_ui, Rect2(vs.x / 2.0 - 380, 14, 760, 40), Color(0, 0, 0, 0.55))
	_ui.draw_string(font, Vector2(vs.x / 2.0 - 370, 42), top, HORIZONTAL_ALIGNMENT_CENTER, 740, 20, Color.WHITE)
	if _story != "":
		var r := Rect2(vs.x / 2.0 - 400, 62, 800, 60)
		Room.box(_ui, r)
		_ui.draw_multiline_string(font, r.position + Vector2(16, 25), _story, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 32, 18, 2,
			Color(1.0, 0.92, 0.75))
	if _phase == "alku":
		_ui.draw_string(font, Vector2(0, vs.y * 0.45), str(maxi(1, 3 - floori(_t))), HORIZONTAL_ALIGNMENT_CENTER, vs.x, 96,
			Color(1, 0.95, 0.8))
	for s in 4:
		if s < 3 and _sitters[s].out:
			continue
		Room.bubble(_ui, _cam, _chars[s], _bubbles[s], 130.0 if _story != "" else 64.0, 170.0)
	if _sitters[0].out:
		return
	# Hengitysrengas: vihreä kaari = uloshengitys, osoitin kiertää; keskellä oma tuska.
	var c := Vector2(vs.x / 2.0, vs.y - 118)
	var rad := 46.0
	_ui.draw_circle(c, rad + 10, Color(0, 0, 0, 0.55))
	_ui.draw_arc(c, rad, 0, TAU, 48, Color(1, 1, 1, 0.25), 8.0)
	_ui.draw_arc(c, rad, -PI / 2.0 + EXHALE.x * TAU, -PI / 2.0 + EXHALE.y * TAU, 24, Color(0.3, 0.9, 0.4), 10.0)
	var a := -PI / 2.0 + _phase_of(0) * TAU
	_ui.draw_line(c, c + Vector2(cos(a), sin(a)) * (rad + 6), Color.WHITE, 4.0)
	var pain: float = _sitters[0].pain
	var col := Color(0.3, 0.9, 0.4) if _flash_ok else Color(1, 0.3, 0.2)
	_ui.draw_circle(c, 26.0 + 4.0 * _flash, Color(1.0, 0.35, 0.2).lerp(Color(0.95, 0.85, 0.7), 1.0 - pain).lerp(col, _flash * 0.6))
	_ui.draw_string(font, c + Vector2(-60, 8), "%d %%" % roundi(pain * 100.0), HORIZONTAL_ALIGNMENT_CENTER, 120, 20,
		Color(0.1, 0.05, 0.03))
	_ui.draw_string(font, c + Vector2(-100, -rad - 18), "TUSKA", HORIZONTAL_ALIGNMENT_CENTER, 200, 16, Color.WHITE)


# --- Testi (tools/testit/iltakivat_kuvat.gd) ----------------------------------------------------------------------

func test_target() -> Array:
	var c: Node3D = _chars[0]
	return [c.to_global(c.bone_position("Head")), 0.11]


func test_closeup() -> void:
	var p := Vector3(SEAT_X[0], BENCH_TOP + 0.55, 0.3)
	var eye := p + Vector3(0.25, 0.1, 1.2)
	_cam_base = Transform3D(Basis.looking_at(p - eye, Vector3.UP), eye)
	_cam.transform = _cam_base


## Läpimenotarkistuksen keskipiste (iltakivat_kuvat.gd käyttää CENTERiä, jos test_target puuttuu).
func _hall_center() -> Vector3:
	return _room.to_global(CENTER)


## Lähikuva naisesta ja kauhasta kesken heiton (kuppi kiukaan yllä kallistumassa): saunavaatteet ja kauha.
func test_closeup2() -> void:
	_throw_anim = 0.82
	var p := Vector3(0.45, 1.25, 0.9)
	var eye := p + Vector3(0.75, 0.25, 1.25)
	_cam_base = Transform3D(Basis.looking_at(p - eye, Vector3.UP), eye)
	_cam.transform = _cam_base
