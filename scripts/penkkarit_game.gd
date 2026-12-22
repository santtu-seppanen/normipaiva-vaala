extends CanvasLayer
## Penkkarit Kauppakadulla (#111 idea 11, main.gd _start_penkkarit, kajaani.gd _build_penkkarit_spot): Kajaanin lyseon
## taululta kuviteltu helmikuinen torstai 1996. Pelaaja on lyseon abi penkkarirekan lavalla ja heittää karkkeja
## Kauppakadun väelle Kauppatorilta Raatihuoneentorille. Oma 3D-lavastus SubViewportissa (CLAUDE.md malli 2): peli on
## kesässä, joten talvinen katu, hanget ja valo tehdään erikseen (pelin kellonaika ei vaikuta).
## Ohjaus: vasen/oikea ja eteen/taakse siirtävät tähtäysrengasta (rekan kehyksessä), toiminto heittää kourallisen
## karkkia. Karkki lentää kaaressa ja perii rekan vauhdin, joten se laskeutuu renkaan kohdalle. Lapset haluavat kaksi,
## mummot yhden, lehtori kerran (toinen on lahjontaa); päähän, ajoradalle, koiralle, kauppiaan rappuun ja
## näyteikkunaan heittäminen maksaa pisteitä. Pisteet enintään 102, arvosana osuudesta.
## Kehys: katu kulkee -Z-suuntaan (s = matka Lönnrotinkadun eteläiseltä ajoradalta, todellinen s - 493 m), x =
## sivusuunta, +x = koillispuoli (parittomat numerot: Anttila, Seurahuone). Rekka ja hahmot katsovat -Z.
## Talot: kajaani.gd BUILDING_LOOKS ja FACADE_SIGNS (värit, kerrokset, kyltit), katu suoristettu ja julkisivujen
## etäisyys rajattu. Keksittyä: koko peli ja säännöt, päivämäärä 15.2.1996, reitti, rekka ja sen kankaat, asut,
## yleisö (lehtori, poliisi, koira, kauppiaat) ja Kainuun Sanomien mittarin lukema.
## finished(r): {quit, pisteet, max, arvosana, heitot, lapset, mummot, paahan, ajoradalle, koiralle, ikkunaan,
## kauppiaat, hankeen, lehtori, jaljella, aika}.

signal finished(r: Dictionary)

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const HintBar := preload("res://scripts/hint_bar.gd")
const V := preload("res://scripts/vehicles.gd")
const Hatut := preload("res://scripts/hatut.gd")
const Pose := preload("res://scripts/pose.gd")
const DOG := preload("res://assets/animals/ShibaInu.glb")

const START_S := -14.0          # pelaajan paikka (lavan takaosa) alussa: ohjaamon keula noin s -5
const END_S := 330.0            # pysähdys Raatihuoneentorin kohdalla
const CRUISE := 3.2             # rekan vauhti (m/s, noin 11,5 km/h)
const SLOW := 1.6               # risteyksissä (poliisi ja lehtori)
const SLOW_AT := [126.0, 246.0] # Koivukoskenkatu ja Kirkkokatu
const EMPTY_V := 5.0            # säkki tyhjä: loppumatka reippaammin
const ACCEL := 0.8
const ROAD := 3.5               # ajoradan puolileveys
const BANK := 4.6               # hangen ulkoreuna (jalkakäytävä alkaa)
const WALK_Y := 0.12            # jalkakäytävän pinta (polanne)
const BANK_Y := 0.9             # hangen harja
const STOCK := 50
const COOLDOWN := 0.4
const CATCH_R := 1.3
const HEAD_R := 0.32
const FETCH_R := 2.5
const BED_Y := 1.35             # lavan lattia
const MX := 10.0                # tähtäys sivulle enintään
const MA := Vector2(3.0, 18.0)  # tähtäys eteenpäin pelaajasta
const GRADES := [[0.8, "Kiitettävä"], [0.55, "Hyvä"], [0.3, "Välttävä"], [0.0, "Heikko"]]
const SNOW := Color(0.86, 0.89, 0.94)
const SNOW_SHADE := Color(0.68, 0.74, 0.84)
const DIRTY := Color(0.6, 0.6, 0.58)

## Julkisivut: [puoli, s0, s1, etäisyys keskiviivasta, korkeus, kerrokset, väri, katto ("tasa"/"harja"),
## liikekerroksen väri, ikkunan puite, markiisi (Color tai null), kyltit [[teksti, tausta, teksti, korkeus, "nauha"/"pysty"/"katto", paikka s]]]
## Lähde kajaani.gd BUILDING_LOOKS ja FACADE_SIGNS; "yleinen" = ei tietoa, keksitty sävy.
const FACADES := [
	[-1, -70.0, -14.0, 9.5, 6.8, 1, Color(0.78, 0.77, 0.68), "harja", Color(0.62, 0.64, 0.6), Color(0.96, 0.96, 0.94), null, []],  # kaupunginteatteri
	[-1, 3.0, 22.0, 11.0, 8.0, 2, Color(0.82, 0.81, 0.77), "tasa", Color(0.75, 0.74, 0.7), Color(0.3, 0.22, 0.15), null,
		[["CITY BINGO", Color(0.1, 0.25, 0.65), Color.WHITE, 0.55, "pysty", 17.0], ["PARTURI · KAMPAAMO", Color(0.95, 0.95, 0.92), Color(0.15, 0.15, 0.2), 0.42, "nauha", 8.0]], 1.6],
	[-1, 22.0, 42.0, 9.5, 14.3, 4, Color(0.27, 0.29, 0.29), "tasa", Color(0.22, 0.23, 0.23), Color(0.15, 0.15, 0.15), null,
		[["YHDYSPANKKI", Color(0.97, 0.97, 0.95), Color(0.05, 0.45, 0.2), 0.5, "pysty", 27.0]], 2.4],
	[-1, 42.0, 95.0, 9.0, 14.6, 3, Color(0.88, 0.88, 0.85), "tasa", Color(0.45, 0.42, 0.4), Color(0.25, 0.25, 0.27), Color(0.1, 0.1, 0.1),
		[["hotelli VALJUS", Color(0.95, 0.95, 0.95), Color(0.1, 0.25, 0.7), 1.0, "katto", 68.0], ["APTEEKKI", Color(0.1, 0.45, 0.25), Color.WHITE, 0.5, "pysty", 50.0],
		["Vaatehuone", Color(0.95, 0.94, 0.9), Color(0.75, 0.08, 0.08), 0.5, "nauha", 82.0]], 1.8],
	[-1, 95.0, 120.0, 9.0, 11.0, 3, Color(0.85, 0.82, 0.74), "tasa", Color(0.5, 0.46, 0.4), Color(0.3, 0.24, 0.18), null, []],  # yleinen
	[-1, 132.0, 150.0, 9.0, 9.5, 2, Color(0.62, 0.5, 0.38), "harja", Color(0.5, 0.4, 0.3), Color(0.3, 0.22, 0.15), Color(0.15, 0.3, 0.75),
		[["TEXMAN", Color(0.95, 0.95, 0.92), Color(0.12, 0.2, 0.55), 0.5, "pysty", 136.0]]],
	[-1, 150.0, 176.0, 9.0, 7.5, 2, Color(0.95, 0.95, 0.93), "tasa", Color(0.85, 0.85, 0.82), Color(0.2, 0.2, 0.2), null,
		[["WUOREN KIRJAKAUPPA", Color(0.97, 0.97, 0.95), Color(0.05, 0.05, 0.05), 0.5, "nauha", 162.0]]],
	[-1, 176.0, 186.0, 9.0, 7.0, 2, Color(0.93, 0.88, 0.74), "tasa", Color(0.8, 0.75, 0.62), Color(0.3, 0.24, 0.18), Color(0.15, 0.5, 0.25),
		[["PEKKA PIETARIN TORI", Color(0.95, 0.93, 0.86), Color(0.5, 0.1, 0.1), 0.38, "nauha", 181.0]]],
	[-1, 186.0, 204.0, 9.0, 7.4, 2, Color(0.86, 0.72, 0.42), "tasa", Color(0.7, 0.58, 0.35), Color(0.35, 0.22, 0.12), Color(0.85, 0.15, 0.12),
		[["SUUTARI", Color(0.95, 0.93, 0.86), Color(0.15, 0.12, 0.1), 0.45, "pysty", 189.0], ["VAPO", Color(0.1, 0.5, 0.25), Color.WHITE, 0.45, "pysty", 195.0],
		["KIOSKI · GRILLI", Color(0.8, 0.1, 0.1), Color.WHITE, 0.42, "nauha", 200.0]]],
	[-1, 204.0, 240.0, 9.0, 12.9, 4, Color(0.94, 0.94, 0.92), "tasa", Color(0.4, 0.4, 0.42), Color(0.15, 0.15, 0.17), null,
		[["INSTRUMENTARIUM", Color(0.94, 0.94, 0.92), Color(0.8, 0.08, 0.08), 0.5, "nauha", 222.0]], 2.6],
	[-1, 252.0, 296.0, 9.0, 12.7, 4, Color(0.86, 0.84, 0.78), "harja", Color(0.55, 0.52, 0.46), Color(0.3, 0.26, 0.2), null, []],  # yleinen
	[-1, 296.0, 336.0, 9.0, 5.7, 1, Color(0.86, 0.87, 0.85), "tasa", Color(0.75, 0.76, 0.74), Color(0.25, 0.25, 0.27), null,
		[["DOMINO", Color(0.08, 0.08, 0.08), Color(0.98, 0.85, 0.1), 0.6, "nauha", 330.0]]],
	[-1, 382.0, 436.0, 9.0, 15.8, 4, Color(0.95, 0.9, 0.7), "tasa", Color(0.6, 0.5, 0.35), Color(0.3, 0.22, 0.15), Color(0.85, 0.15, 0.12),
		[["KAINUUN SANOMAT", Color(0.12, 0.12, 0.12), Color(0.98, 0.98, 0.98), 1.1, "katto", 410.0], ["−14°", Color(0.08, 0.05, 0.05), Color(0.95, 0.15, 0.1), 0.9, "pysty", 388.0]]],
	[1, 3.0, 55.0, 8.1, 6.4, 1, Color(0.82, 0.84, 0.86), "tasa", Color(0.75, 0.77, 0.8), Color(0.35, 0.35, 0.38), null,
		[["ANTTILA", Color(0.82, 0.84, 0.86), Color(0.85, 0.08, 0.08), 1.0, "nauha", 14.0]]],
	[1, 55.0, 120.0, 8.0, 14.0, 4, Color(0.91, 0.86, 0.74), "tasa", Color(0.42, 0.33, 0.32), Color(0.4, 0.3, 0.2), null, []],  # Kauppakatu 9
	[1, 132.0, 160.0, 9.0, 12.0, 4, Color(0.9, 0.88, 0.8), "tasa", Color(0.5, 0.47, 0.42), Color(0.3, 0.26, 0.2), null, []],  # yleinen
	[1, 160.0, 195.0, 9.0, 14.0, 4, Color(0.94, 0.94, 0.91), "tasa", Color(0.75, 0.75, 0.72), Color(0.2, 0.2, 0.22), Color(0.55, 0.08, 0.1),
		[["SEURAHUONE", Color(0.55, 0.08, 0.1), Color(0.97, 0.93, 0.82), 0.6, "nauha", 177.0]]],
	[1, 195.0, 240.0, 8.4, 13.0, 4, Color(0.92, 0.92, 0.9), "harja", Color(0.55, 0.5, 0.45), Color(0.35, 0.25, 0.18), null, []],  # Kauppakatu 15
	[1, 252.0, 300.0, 9.0, 13.5, 4, Color(0.9, 0.9, 0.86), "tasa", Color(0.3, 0.28, 0.27), Color(0.15, 0.15, 0.15), null, []],  # Kuvakeskus Hynninen
	[1, 300.0, 345.0, 11.2, 16.8, 4, Color(0.95, 0.95, 0.94), "tasa", Color(0.35, 0.35, 0.37), Color(0.15, 0.15, 0.15), null,
		[["RADIO KAJAUS", Color(0.95, 0.95, 0.94), Color(0.1, 0.3, 0.75), 0.9, "katto", 322.0]], 2.4],
	[1, 382.0, 420.0, 9.0, 7.0, 2, Color(0.8, 0.77, 0.66), "tasa", Color(0.3, 0.27, 0.25), Color(0.35, 0.25, 0.18), null, []],  # Kauppakatu 23
	[1, 420.0, 450.0, 9.0, 16.5, 5, Color(0.88, 0.88, 0.86), "tasa", Color(0.4, 0.4, 0.42), Color(0.15, 0.15, 0.17), null, [], 2.4],  # Kauppakatu 25
]
## Risteykset ja aukiot: [s0, s1] (julkisivuissa aukko, hangessa aukko). Lönnrotinkatu, Koivukoskenkatu, Kirkkokatu,
## Raatihuoneentori ja Linnankatu.
const GAPS := [[-14.0, 3.0], [120.0, 132.0], [240.0, 252.0], [336.0, 380.0]]
## Yleisö: [s, puoli, jäsenet]. lapsi_hanki = lapsi hangen päällä.
const GROUPS := [
	[16.0, -1, ["lapsi", "lapsi", "aikuinen"]],
	[34.0, 1, ["mummo", "lapsi", "aikuinen"]],
	[54.0, -1, ["lapsi", "aikuinen"]],
	[74.0, 1, ["lapsi_hanki", "mummo"]],
	[94.0, -1, ["koira", "aikuinen", "lapsi"]],
	[110.0, 1, ["lapsi", "aikuinen"]],
	[123.0, 1, ["poliisi"]],
	[136.0, -1, ["lapsi", "lapsi", "mummo"]],
	[158.0, -1, ["kauppias", "lapsi"]],
	[176.0, 1, ["mummo", "lapsi", "lapsi"]],
	[195.0, -1, ["kauppias", "lapsi"]],
	[218.0, 1, ["lapsi", "aikuinen"]],
	[244.0, -1, ["lehtori", "lapsi", "aikuinen"]],
	[268.0, 1, ["kauppias", "mummo"]],
	[286.0, -1, ["lapsi", "lapsi_hanki"]],
	[306.0, 1, ["mummo", "lapsi", "lapsi"]],
	[322.0, -1, ["lapsi", "aikuinen"]],
]
const KID_COLS := [Color(0.85, 0.12, 0.12), Color(0.1, 0.35, 0.85), Color(0.95, 0.78, 0.1), Color(0.1, 0.6, 0.35), Color(0.6, 0.15, 0.65),
	Color(0.95, 0.45, 0.1), Color(0.15, 0.7, 0.8)]
const CANDY_COLS := [Color(0.95, 0.2, 0.25), Color(0.98, 0.8, 0.1), Color(0.2, 0.6, 0.95), Color(0.3, 0.8, 0.3), Color(0.95, 0.5, 0.1), Color(0.85, 0.3, 0.85)]

var bot := false
var auto := false
var test_aim := Vector2.ZERO    # testin ohjaus (x sivulle, y eteen)

var _vp: SubViewport
var _stage: Node3D
var _cam: Camera3D
var _hud: Control
var _keys: Control
var _rig: Node3D                # rekka (origo pelaajan kohdalla maassa)
var _wheels: Array[Node3D] = []
var _player: Node3D
var _sack: Node3D
var _abis: Array = []           # [hahmo, tapa, vaihe]
var _ring: MeshInstance3D
var _arc: Array[MeshInstance3D] = []
var _people: Array = []         # {kind, pos, side, wants, got, node, c, group, t, st, bubble, bt}
var _groups: Array = []         # {s, nodes}
var _flying: Array = []         # {node, from, to, t, dur, rot}
var _piles: Array = []          # [node, ikä]
var _puffs: Array = []          # [node, ikä, nopeus]
var _pops: Array = []           # {pos, text, col, t}
var _snow: CPUParticles3D
var _murmur: AudioStreamPlayer
var _whistle: AudioStreamPlayer
var _applause: AudioStreamPlayer
var _phase := "alku"            # alku, ajo, perilla, loppu
var _pt := 0.0
var _t := 0.0
var _s := START_S
var _v := 0.0
var _mx := 6.0
var _ma := 10.0
var _cd := 0.0
var _swing := -1.0              # heiton vaihe 0..1 (-1 = ei heittoa)
var _swing_to := Vector3.ZERO
var _swing_for := {}             # botin kohde (pend-laskuri)
var _released := false
var _cam_off := Vector3(0, 8, 7)
var _cam_look := Vector3(0, 0, -8)
var _puff_t := 0.0
var _yaw := 0.0
var _stock := STOCK
var _points := 0
var _max := 0
var _stats := {"heitot": 0, "lapset": 0, "mummot": 0, "paahan": 0, "ajoradalle": 0, "koiralle": 0, "ikkunaan": 0, "kauppiaat": 0, "hankeen": 0}
var _teacher := ""
var _time := 0.0
var _narr := ""
var _narr_t := 0.0
var _told := {}
var _done := false
var _cam_fixed := false
var _chase := Vector2(5.0, 5.0)   # takakamera (korkeus, etäisyys pelaajasta), lasketaan _frame_cam
var _shake := 0.0
var _rng := RandomNumberGenerator.new()
var _lit_mat: StandardMaterial3D


func _ready() -> void:
	add_to_group("esc_lopettaa")
	layer = 7
	_rng.seed = 1996
	var svc := SubViewportContainer.new()
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.size = Vector2i(get_viewport().get_visible_rect().size)
	svc.add_child(_vp)
	_stage = Node3D.new()
	_vp.add_child(_stage)
	_lit_mat = StandardMaterial3D.new()
	_lit_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lit_mat.vertex_color_use_as_albedo = true
	_lit_mat.vertex_color_is_srgb = true
	_build_sky()
	_build_street()
	_build_facades()
	_build_square()
	_build_truck()
	_build_crowd()
	_build_aim()
	_cam = Camera3D.new()
	_cam.fov = 55.0
	_cam.far = 600.0
	_stage.add_child(_cam)
	_cam.current = true
	_frame_cam()
	var hud := CanvasLayer.new()
	hud.layer = 8
	add_child(hud)
	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.draw.connect(_draw_hud)
	hud.add_child(_hud)
	_keys = HintBar.new()
	_keys.compact = true
	_keys.centered = true
	hud.add_child(_keys)
	_build_audio()
	_say("Kuvittele: torstai 15.2.1996, pakkasta 14 astetta. Lyseon abit lähtevät penkkareihin.", 6.0)
	_sync(0.0)


# --- Apurit -----------------------------------------------------------------------------------------------------------

func _say(t: String, secs := 3.0) -> void:
	_narr = t
	_narr_t = secs


func _ball(parent: Node3D, pos: Vector3, radii: Vector3, col: Color, segs := 12) -> MeshInstance3D:
	var mi := B.mesh(parent, B.sphere(1.0, segs), pos, col)
	mi.scale = radii
	return mi


func _box(parent: Node3D, size: Vector3, pos: Vector3, col: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	return B.mesh(parent, B.boxm(size), pos, col, rot)


## Kyltti (B.sign_plate) haluttuun korkeuteen skaalattuna.
func _plate(parent: Node3D, text: String, bg: Color, fg: Color, want_h: float, pos: Vector3, rot_y: float, font := 64) -> Node3D:
	var p := B.sign_plate(parent, text, bg, fg, 0.3, font, fg.lerp(bg, 0.5))
	var k := want_h / float(p.get_meta("height"))
	p.scale = Vector3.ONE * k
	p.position = pos
	p.rotation.y = rot_y
	return p


## Maan korkeus kohdassa (x, s): ajorata, hanki (aukot ryhmien ja risteysten kohdalla) ja jalkakäytävä.
func _gy(x: float, s: float) -> float:
	var ax := absf(x)
	if ax <= ROAD:
		return 0.02
	if ax < BANK:
		if _bank_open(s):
			return WALK_Y * 0.5
		var u := (ax - ROAD) / (BANK - ROAD)
		return lerpf(0.35, BANK_Y, sin(u * PI)) if u < 0.5 else lerpf(BANK_Y * 0.8, BANK_Y, sin(u * PI))
	return WALK_Y


func _bank_open(s: float) -> bool:
	for g: Array in GAPS:
		if s > float(g[0]) and s < float(g[1]):
			return true
	for gr: Array in GROUPS:
		if absf(s - float(gr[0]) - 0.9) < 1.6 and not (gr[2] as Array).has("lapsi_hanki"):
			return true
	return false


## Julkisivun etäisyys keskiviivasta kohdassa s puolella sd (INF = ei taloa).
func _facade_off(sd: int, s: float) -> float:
	for f: Array in FACADES:
		if int(f[0]) == sd and s >= float(f[1]) and s <= float(f[2]):
			return float(f[3])
	return INF


# --- Lavastus: taivas, katu ja hanget ---------------------------------------------------------------------------------

func _build_sky() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.22, 0.42, 0.78)
	sm.sky_horizon_color = Color(0.66, 0.74, 0.86)
	sm.ground_horizon_color = Color(0.7, 0.75, 0.82)
	sm.ground_bottom_color = Color(0.5, 0.55, 0.62)
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.92
	env.fog_enabled = true
	env.fog_density = 0.0016
	env.fog_light_color = Color(0.72, 0.78, 0.88)
	we.environment = env
	_stage.add_child(we)
	# Helmikuun aurinko (15.2. klo 13, 64° N): noin 14° korkeudella etelästä. Katu kulkee luoteeseen, joten valo tulee
	# takaa vasemmalta: koillispuolen julkisivujen yläosat paistavat, katu on vasemman puolen talojen varjossa.
	var sun := DirectionalLight3D.new()
	var dir := Vector3(0.79, 0.0, -0.62).normalized() * cos(deg_to_rad(14.0)) + Vector3(0, -sin(deg_to_rad(14.0)), 0)
	sun.basis = Basis.looking_at(dir, Vector3.UP)
	sun.light_energy = 1.1
	sun.light_color = Color(1.0, 0.9, 0.78)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	_stage.add_child(sun)
	# Pakkasen hilekiteet ilmassa: kevyt hiutalesade kameran ympärillä.
	_snow = CPUParticles3D.new()
	_snow.amount = 260
	_snow.lifetime = 5.0
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow.emission_box_extents = Vector3(14, 5, 14)
	_snow.direction = Vector3(0.2, -1, 0)
	_snow.spread = 25.0
	_snow.gravity = Vector3(0, -0.4, 0)
	_snow.initial_velocity_min = 0.2
	_snow.initial_velocity_max = 0.6
	var qm := QuadMesh.new()
	qm.size = Vector2(0.035, 0.035)
	var sm2 := StandardMaterial3D.new()
	sm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm2.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm2.albedo_color = Color(1, 1, 1, 0.85)
	sm2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.material = sm2
	_snow.mesh = qm
	_stage.add_child(_snow)


func _ground(size: Vector3, pos: Vector3, a: Color, b: Color, sc := 0.05) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = B.boxm(size)
	mi.position = pos
	mi.material_override = B.shader_mat("res://shaders/ground.gdshader", {"color_a": a, "color_b": b, "scale": sc, "fine_scale": 1.4,
		"bump": 0.35, "roughness_v": 0.9, "stripes": 0.0})
	_stage.add_child(mi)
	return mi


func _build_street() -> void:
	var s0 := -90.0
	var s1 := 450.0
	var L := s1 - s0
	var zc := -(s0 + s1) * 0.5
	# Kaukainen lumikenttä talojen takana ja aukoissa.
	_ground(Vector3(400, 0.02, L + 200), Vector3(0, -0.03, zc), SNOW, SNOW_SHADE, 0.02)
	# Ajorata: polanteeksi ajettu lumi, ja pyöränurat ruskeanharmaina.
	_ground(Vector3(ROAD * 2.0, 0.04, L), Vector3(0, 0.0, zc), Color(0.76, 0.76, 0.77), Color(0.62, 0.6, 0.57), 0.08)
	# Jalkakäytävät hiekoitettuna.
	for sd: float in [-1.0, 1.0]:
		_ground(Vector3(9.0, 0.24, L), Vector3(sd * (BANK + 4.5), 0.0, zc), Color(0.8, 0.81, 0.84), Color(0.66, 0.61, 0.53), 0.15)
	# Risteävät kadut.
	for g: Array in GAPS.slice(0, 3):
		var sm := (float(g[0]) + float(g[1])) * 0.5
		_ground(Vector3(120, 0.045, float(g[1]) - float(g[0]) - 2.0), Vector3(0, 0.001, -sm), Color(0.76, 0.76, 0.77), Color(0.62, 0.6, 0.57), 0.08)
	var bt := B.Batch.new()
	for x: float in [-2.6, -0.9, 0.9, 2.6]:  # urat
		bt.add(B.boxm(Vector3(0.38, 0.01, L)), Transform3D(Basis(), Vector3(x, 0.025, zc)), Color(0.55, 0.5, 0.44))
		bt.add(B.boxm(Vector3(0.12, 0.012, L)), Transform3D(Basis(), Vector3(x + 0.08, 0.027, zc)), Color(0.46, 0.42, 0.37))
	# Hanget: lumivallit ajoradan ja jalkakäytävän välissä, likainen tienpuoli. Aukot ryhmien ja risteysten kohdalla.
	for sd: float in [-1.0, 1.0]:
		var s := s0
		while s < s1:
			var step := _rng.randf_range(0.8, 1.1)
			if not _bank_open(s) and not _bank_open(s + 0.8) and not _bank_open(s - 0.8):
				var hgt := _rng.randf_range(0.8, 1.0)
				var x := sd * _rng.randf_range(4.0, 4.1)
				var b := Basis(Vector3.UP, _rng.randf_range(-0.12, 0.12)).scaled(Vector3(_rng.randf_range(0.6, 0.68), hgt, _rng.randf_range(1.3, 1.7)))
				bt.add(B.sphere(1.0, 16), Transform3D(b, Vector3(x, -0.08, -s)), SNOW.lerp(SNOW_SHADE, _rng.randf_range(0.0, 0.35)))
				var b2 := Basis().scaled(Vector3(0.3, hgt * 0.42, _rng.randf_range(1.1, 1.4)))
				bt.add(B.sphere(1.0, 12), Transform3D(b2, Vector3(sd * 3.6, -0.04, -s)), DIRTY.lerp(SNOW_SHADE, _rng.randf_range(0.2, 0.55)))
			s += step
	# Lumikinokset talojen seinustoilla ja kaukaisen kentän kumpareet.
	for i in 140:
		var sd := -1.0 if i % 2 == 0 else 1.0
		var s := _rng.randf_range(s0, s1)
		var off := _facade_off(int(sd), s)
		if off == INF:
			continue
		var b := Basis().scaled(Vector3(_rng.randf_range(0.4, 0.7), _rng.randf_range(0.25, 0.45), _rng.randf_range(0.6, 1.4)))
		bt.add(B.sphere(1.0, 8), Transform3D(b, Vector3(sd * (off - 0.3), WALK_Y, -s)), SNOW)
	var mi := MeshInstance3D.new()
	mi.mesh = bt.commit()
	mi.material_override = B.vcol_srgb_mat()
	_stage.add_child(mi)
	# Puomivalaisimet koillispuolella 28 m välein (kajaani.gd _boom_lamp), lumihattu valaisimessa.
	var ls := 6.0
	while ls < 420.0:
		if not _bank_open(ls):
			_lamp(Vector3(4.15, 0, -ls))
		ls += 28.0


func _lamp(at: Vector3) -> void:
	var grey := Color(0.55, 0.57, 0.6)
	var lp := Node3D.new()
	lp.position = at
	_stage.add_child(lp)
	B.mesh(lp, B.cyl(0.06, 0.12, 7.4, 8), Vector3(0, 3.7, 0), grey)
	for k in 6:  # kaareva puomi ajoradan ylle
		var u0 := k / 6.0
		var u1 := (k + 1) / 6.0
		var a := Vector3(-sin(u0 * PI * 0.5) * 1.9, 7.4 + (1.0 - cos(u0 * PI * 0.5)) * 0.0 + u0 * 0.9, 0)
		var b := Vector3(-sin(u1 * PI * 0.5) * 1.9, 7.4 + u1 * 0.9, 0)
		B.tube(lp, a, b, 0.045, grey)
	_box(lp, Vector3(0.7, 0.16, 0.32), Vector3(-1.95, 8.25, 0), Color(0.4, 0.42, 0.45))
	_box(lp, Vector3(0.6, 0.03, 0.26), Vector3(-1.95, 8.16, 0), Color(0.85, 0.85, 0.8))
	_ball(lp, Vector3(-1.95, 8.36, 0), Vector3(0.36, 0.07, 0.17), SNOW, 8)
	_ball(lp, Vector3(0, 0.15, 0), Vector3(0.45, 0.35, 0.45), SNOW, 8)


# --- Julkisivut ja Raatihuoneentori -----------------------------------------------------------------------------------

func _build_facades() -> void:
	var bt := B.Batch.new()
	for f: Array in FACADES:
		_facade(bt, f)
	var mi := MeshInstance3D.new()
	mi.mesh = bt.commit()
	mi.material_override = B.vcol_srgb_mat()
	_stage.add_child(mi)
	for f: Array in FACADES:
		_facade_signs(f)


## Yksi julkisivu: seinä, liikekerros näyteikkunoineen ja ovineen, ikkunarivit lumilistoineen, katto lumineen ja markiisit.
func _facade(bt: B.Batch, f: Array) -> void:
	var sd := float(f[0])
	var s0 := float(f[1])
	var s1 := float(f[2])
	var off := float(f[3])
	var h := float(f[4])
	var fl := int(f[5])
	var col: Color = f[6]
	var roof := String(f[7])
	var shop: Color = f[8]
	var frame: Color = f[9]
	var awn = f[10]
	var ww := float(f[12]) if f.size() > 12 else 1.2
	var L := s1 - s0
	var sc := -(s0 + s1) * 0.5
	var face := sd * off
	var I := Basis()
	var glass := Color(0.22, 0.27, 0.34)
	var glass_hi := Color(0.45, 0.52, 0.62)
	bt.add(B.boxm(Vector3(8.0, h, L)), Transform3D(I, Vector3(sd * (off + 4.0), h * 0.5, sc)), col)
	var gf := 4.0 if fl > 1 else h - 0.9
	# Liikekerros: oma sävy, sokkeli ja näyteikkunat 3,2 m välein, ovi joka neljännessä.
	bt.add(B.boxm(Vector3(0.1, gf, L)), Transform3D(I, Vector3(face - sd * 0.05, gf * 0.5, sc)), shop)
	bt.add(B.boxm(Vector3(0.14, 0.4, L)), Transform3D(I, Vector3(face - sd * 0.07, 0.2, sc)), shop.darkened(0.35))
	var n := maxi(1, int(L / 3.2))
	var step := L / n
	for k in n:
		var s := s0 + (k + 0.5) * step
		if k % 4 == 1:
			bt.add(B.boxm(Vector3(0.14, 2.3, 1.3)), Transform3D(I, Vector3(face - sd * 0.08, 1.15, -s)), frame)
			bt.add(B.boxm(Vector3(0.16, 2.1, 0.5)), Transform3D(I, Vector3(face - sd * 0.09, 1.1, -s - 0.28)), glass.darkened(0.3))
			bt.add(B.boxm(Vector3(0.16, 2.1, 0.5)), Transform3D(I, Vector3(face - sd * 0.09, 1.1, -s + 0.28)), glass.darkened(0.3))
			continue
		var wh := minf(2.5, gf - 1.0)
		bt.add(B.boxm(Vector3(0.14, wh + 0.16, step - 0.5)), Transform3D(I, Vector3(face - sd * 0.08, 0.55 + wh * 0.5, -s)), frame)
		bt.add(B.boxm(Vector3(0.16, wh, step - 0.7)), Transform3D(I, Vector3(face - sd * 0.09, 0.55 + wh * 0.5, -s)), glass)
		bt.add(B.boxm(Vector3(0.17, wh * 0.25, step - 0.7)), Transform3D(I, Vector3(face - sd * 0.095, 0.55 + wh * 0.85, -s)), glass_hi)
		bt.add(B.boxm(Vector3(0.3, 0.12, step - 0.4)), Transform3D(I, Vector3(face - sd * 0.15, 0.52, -s)), SNOW)  # lumi ikkunalaudalla
		if awn != null:
			var ab := Basis(Vector3(0, 0, 1), sd * 0.45)
			bt.add(B.boxm(Vector3(1.2, 0.05, step - 0.3)), Transform3D(ab, Vector3(face - sd * 0.55, gf - 0.55, -s)), awn)
			bt.add(B.boxm(Vector3(0.03, 0.25, step - 0.3)), Transform3D(I, Vector3(face - sd * 1.08, gf - 0.92, -s)), (awn as Color).darkened(0.2))
			bt.add(B.boxm(Vector3(1.0, 0.06, step - 0.5)), Transform3D(ab, Vector3(face - sd * 0.55, gf - 0.5, -s)), SNOW)
	# Ylemmät kerrokset: ikkunarivit.
	if fl > 1:
		var fh := (h - gf - 0.5) / (fl - 1)
		var nw := maxi(1, int(L / (ww + 1.2)))
		var wstep := L / nw
		for r in fl - 1:
			var wy := gf + (r + 0.5) * fh
			var wwh := minf(1.45, fh - 0.9)
			for k in nw:
				var s := s0 + (k + 0.5) * wstep
				bt.add(B.boxm(Vector3(0.08, wwh + 0.14, ww + 0.14)), Transform3D(I, Vector3(face - sd * 0.04, wy, -s)), frame)
				bt.add(B.boxm(Vector3(0.1, wwh, ww)), Transform3D(I, Vector3(face - sd * 0.05, wy, -s)), glass)
				bt.add(B.boxm(Vector3(0.11, wwh * 0.3, ww)), Transform3D(I, Vector3(face - sd * 0.055, wy + wwh * 0.3, -s)), glass_hi)
				bt.add(B.boxm(Vector3(0.12, wwh, 0.05)), Transform3D(I, Vector3(face - sd * 0.06, wy, -s)), frame)  # välikarmi
				bt.add(B.boxm(Vector3(0.24, 0.07, ww + 0.2)), Transform3D(I, Vector3(face - sd * 0.12, wy - wwh * 0.5 - 0.07, -s)), SNOW)
	# Katto: tasakatossa räystäslista ja lumikansi, harjakatossa lumiset lappeet.
	if roof == "harja":
		var rise := 3.0
		var dep := 8.0
		var ang := atan2(rise, dep * 0.5)
		var slope := sqrt(rise * rise + dep * dep * 0.25)
		for k: float in [-1.0, 1.0]:
			var b := Basis(Vector3(0, 0, 1), -k * ang)
			var c := Vector3(sd * (off + 4.0) + k * dep * 0.25, h + rise * 0.5, sc)
			bt.add(B.boxm(Vector3(slope + 0.6, 0.18, L + 0.4)), Transform3D(b, c), Color(0.3, 0.3, 0.32))
			bt.add(B.boxm(Vector3(slope + 0.5, 0.2, L + 0.3)), Transform3D(b, c + b.y * 0.15), SNOW)
	else:
		bt.add(B.boxm(Vector3(0.4, 0.5, L)), Transform3D(I, Vector3(face + sd * 0.1, h + 0.05, sc)), col.darkened(0.25))
		bt.add(B.boxm(Vector3(7.6, 0.3, L - 0.3)), Transform3D(I, Vector3(sd * (off + 4.0), h + 0.1, sc)), SNOW)
	# Seinän kerroslistat ja lumikinos sokkelilla.
	bt.add(B.boxm(Vector3(0.16, 0.2, L)), Transform3D(I, Vector3(face - sd * 0.08, gf + 0.05, sc)), col.darkened(0.15))


func _facade_signs(f: Array) -> void:
	var sd := float(f[0])
	var off := float(f[3])
	var h := float(f[4])
	var fl := int(f[5])
	var gf := 4.0 if fl > 1 else h - 0.9
	for sg: Array in f[11]:
		var s := float(sg[5])
		var want := float(sg[3])
		match String(sg[4]):
			"nauha":
				var y := gf - 0.65 if fl > 1 else h - 0.45 - want * 0.5
				_plate(_stage, String(sg[0]), sg[1], sg[2], want, Vector3(sd * (off - 0.14), y, -s), -sd * PI * 0.5, 72)
			"pysty":
				var y := gf + 1.6
				var p := _plate(_stage, String(sg[0]), sg[1], sg[2], want, Vector3(sd * (off - 1.0), y, -s), 0.0, 72)
				_box(_stage, Vector3(1.0, 0.05, 0.05), Vector3(sd * (off - 0.5), y + want * 0.5 + 0.08, -s), Color(0.2, 0.2, 0.22))
				_box(_stage, Vector3(float(p.get_meta("width")) * p.scale.x + 0.1, 0.1, 0.22), Vector3(sd * (off - 1.0), y + want * 0.5 + 0.06, -s), SNOW)
			"katto":
				var y := h + 0.35 + want * 0.5
				_plate(_stage, String(sg[0]), sg[1], sg[2], want, Vector3(sd * (off + 0.3), y, -s), -sd * PI * 0.5, 96)
				for dz: float in [-2.0, 2.0]:
					_box(_stage, Vector3(0.08, want + 0.4, 0.08), Vector3(sd * (off + 0.4), h + (want + 0.4) * 0.5, -s + dz), Color(0.15, 0.15, 0.17))


## Raatihuoneentori (90-luvulla asfaltoitu pysäköintialue): lumiset autot ja Engelin raatihuone (1831) tornineen
## aukion länsilaidalla (kajaani.gd 5281-5293: okra laudoitus, valkoiset pilasterit, kahdeksankulmainen kellotorni,
## valkoinen lyhty ja huippu).
func _build_square() -> void:
	_ground(Vector3(40, 0.05, 30), Vector3(-24.0, 0.0, -351.0), SNOW, Color(0.7, 0.7, 0.72), 0.06)
	_ground(Vector3(30, 0.05, 20), Vector3(22.0, 0.0, -355.0), SNOW, Color(0.7, 0.7, 0.72), 0.06)
	var cols := [Color(0.7, 0.1, 0.08), Color(0.85, 0.85, 0.82), Color(0.15, 0.25, 0.5), Color(0.25, 0.4, 0.3), Color(0.5, 0.48, 0.45)]
	var mallit := ["volvo", "", "volvo_farmari", "", "volvo"]
	for i in 5:
		var p := Vector3(-11.0 - (i % 2) * 6.5, 0.02, -340.0 - i * 4.6)
		B.parked_car(_stage, p, 90.0, cols[i], mallit[i])
		_ball(_stage, p + Vector3(0, 1.42, 0.0), Vector3(0.75, 0.1, 1.0), SNOW, 10)
		_ball(_stage, p + Vector3(0.0, 1.0, 0.0) + Vector3(-1.6, 0, 0), Vector3(0.5, 0.07, 0.75), SNOW, 8)
	var rh := Node3D.new()
	rh.position = Vector3(-30.0, 0, -352.0)
	_stage.add_child(rh)
	var ochre := Color(0.88, 0.72, 0.5)
	var white := Color(0.96, 0.95, 0.92)
	_box(rh, Vector3(10.0, 0.8, 22.0), Vector3(0, 0.4, 0), Color(0.55, 0.55, 0.57))
	_box(rh, Vector3(10.0, 5.2, 22.0), Vector3(0, 3.4, 0), ochre)
	for k in 5:  # ikkunat aukiolle
		var z := -8.0 + k * 4.0
		_box(rh, Vector3(0.12, 2.3, 1.4), Vector3(5.02, 3.3, z), white)
		_box(rh, Vector3(0.14, 2.0, 1.1), Vector3(5.05, 3.3, z), Color(0.22, 0.27, 0.34))
		_box(rh, Vector3(0.3, 0.1, 1.5), Vector3(5.1, 2.2, z), SNOW)
	for z: float in [-11.0, -6.0, 6.0, 11.0]:
		_box(rh, Vector3(0.2, 5.2, 0.5), Vector3(5.05, 3.4, z), white)
	# Aumakatto (nelikulmainen pyramidi venytettynä) lumisena ja päätykolmio.
	var roof := B.mesh(rh, B.cyl(0.02, 1.0, 1.0, 4), Vector3(0, 7.1, 0), SNOW, Vector3(0, 45, 0))
	roof.scale = Vector3(8.6, 2.3, 16.5)
	_box(rh, Vector3(10.6, 0.3, 22.6), Vector3(0, 6.0, 0), white)
	# Kellotorni: kahdeksankulmio, kellotaulut, valkoinen lyhty, huippu ja pallo.
	B.mesh(rh, B.cyl(1.55, 1.55, 4.0, 8), Vector3(0, 9.0, 0), ochre)
	B.mesh(rh, B.cyl(1.75, 1.75, 0.25, 8), Vector3(0, 11.1, 0), white)
	for a in 4:
		var d := Vector3(cos(a * PI * 0.5), 0, sin(a * PI * 0.5))
		var cf := B.mesh(rh, B.cyl(0.55, 0.55, 0.05, 20), Vector3(0, 9.6, 0) + d * 1.5, white, Vector3(0, -a * 90.0, 90))
		cf.rotation = Vector3(0, -a * PI * 0.5, PI * 0.5)
		_box(rh, Vector3(0.06, 0.4, 0.05), Vector3(0, 9.72, 0) + d * 1.56, Color(0.1, 0.1, 0.1))
	B.mesh(rh, B.cyl(0.95, 0.95, 2.6, 8), Vector3(0, 12.5, 0), white)
	for a in 8:
		var d := Vector3(cos(a * TAU / 8.0 + 0.39), 0, sin(a * TAU / 8.0 + 0.39))
		_box(rh, Vector3(0.1, 1.4, 0.4), Vector3(0, 12.6, 0) + d * 0.9, Color(0.18, 0.2, 0.24), Vector3(0, -rad_to_deg(a * TAU / 8.0 + 0.39), 0))
	B.mesh(rh, B.cyl(0.02, 1.1, 2.0, 8), Vector3(0, 14.8, 0), Color(0.3, 0.32, 0.35))
	B.mesh(rh, B.cyl(0.03, 1.0, 1.2, 8), Vector3(0, 14.5, 0), SNOW)
	_ball(rh, Vector3(0, 16.0, 0), Vector3.ONE * 0.18, Color(0.85, 0.7, 0.3))
	B.mesh(rh, B.cyl(0.02, 0.02, 0.9, 6), Vector3(0, 16.5, 0), Color(0.2, 0.2, 0.2))
	# Aukion pylväsvalaisimet.
	for p: Vector3 in [Vector3(-8.0, 0, -338.0), Vector3(-8.0, 0, -364.0), Vector3(12.0, 0, -350.0)]:
		B.mesh(_stage, B.cyl(0.07, 0.1, 5.0, 8), p + Vector3(0, 2.5, 0), Color(0.2, 0.2, 0.22))
		_ball(_stage, p + Vector3(0, 5.2, 0), Vector3(0.3, 0.3, 0.3), Color(0.95, 0.92, 0.8))
		_ball(_stage, p + Vector3(0, 5.45, 0), Vector3(0.3, 0.08, 0.3), SNOW)


# --- Rekka, abit ja pelaaja -------------------------------------------------------------------------------------------

## Penkkarirekka: kuorma-auton ohjaamo (vehicles.gd truck) ja 7 m:n lava laitoineen, kaiteineen, kankaineen ja
## viireineen. Kehys: origo pelaajan kohdalla maassa, -Z eteen; lavan lattia BED_Y, lava z -5,2…1,8.
const TRUCK_X := 0.9
const BED_Z := Vector2(-5.2, 1.8)

func _build_truck() -> void:
	_rig = Node3D.new()
	_stage.add_child(_rig)
	var cab := V.paint(Color(0.72, 0.1, 0.08))
	var dark := V.plastic()
	var chrome := V.chrome()
	var wood := Color(0.5, 0.36, 0.22)
	V.part(_rig, B.boxm(Vector3(1.0, 0.3, 9.9)), Vector3(0, 0.75, -2.9), dark)
	V.part(_rig, B.boxm(Vector3(2.5, 2.3, 2.3)), Vector3(0, 2.15, -6.5), cab)
	V.part(_rig, B.boxm(Vector3(2.44, 0.5, 2.0)), Vector3(0, 3.55, -6.35), cab)
	V.part(_rig, B.boxm(Vector3(2.2, 1.0, 0.04)), Vector3(0, 2.75, -7.66), V.glass())
	V.part(_rig, B.boxm(Vector3(2.42, 0.16, 0.28)), Vector3(0, 3.33, -7.73), cab)
	V.part(_rig, B.boxm(Vector3(1.6, 0.8, 0.05)), Vector3(0, 1.6, -7.67), dark)
	for k in 5:
		V.part(_rig, B.boxm(Vector3(1.56, 0.05, 0.06)), Vector3(0, 1.3 + k * 0.15, -7.69), chrome)
	for sx: float in [-1.0, 1.0]:
		V.part(_rig, B.boxm(Vector3(0.42, 0.2, 0.06)), Vector3(sx * 0.98, 1.2, -7.68), V.lamp(Color(1.0, 0.98, 0.9)))
		V.part(_rig, B.boxm(Vector3(0.03, 0.8, 1.2)), Vector3(sx * 1.25, 2.7, -6.85), V.glass())
		V.part(_rig, B.boxm(Vector3(0.12, 0.55, 0.22)), Vector3(sx * 1.62, 2.7, -7.35), dark)
		V.part(_rig, B.boxm(Vector3(0.08, 0.06, 0.5)), Vector3(sx * 1.4, 2.95, -7.5), dark, Vector3(0, sx * 0.5, 0))
		V.part(_rig, B.boxm(Vector3(0.3, 0.06, 0.6)), Vector3(sx * 1.22, 0.75, -6.65), chrome)
		V.part(_rig, B.cyl(0.3, 0.3, 1.1, 14), Vector3(sx * 0.85, 0.95, -4.5), chrome, Vector3(PI / 2.0, 0, 0))
		for wz: float in [-6.3, -0.2, 1.1]:
			V.part(_rig, B.boxm(Vector3(0.62, 0.06, 1.3)), Vector3(sx * 0.98, 1.17, wz), dark)
	V.part(_rig, B.boxm(Vector3(2.56, 0.4, 0.2)), Vector3(0, 0.82, -7.7), dark)
	V.part(_rig, B.cyl(0.07, 0.07, 1.4, 8), Vector3(1.05, 3.4, -5.3), chrome)
	_ball(_rig, Vector3(0, 3.82, -6.35), Vector3(1.15, 0.08, 0.95), SNOW, 10)  # lunta ohjaamon katolla
	# Lava: lattia, puulaidat, kaide ja takalaita.
	var bl := BED_Z.y - BED_Z.x
	var bz := (BED_Z.x + BED_Z.y) * 0.5
	_box(_rig, Vector3(2.5, 0.14, bl), Vector3(0, BED_Y - 0.07, bz), Color(0.35, 0.28, 0.2))
	_box(_rig, Vector3(2.4, 0.3, bl), Vector3(0, BED_Y - 0.3, bz), Color(0.12, 0.12, 0.13))
	for sx: float in [-1.0, 1.0]:
		_box(_rig, Vector3(0.06, 0.5, bl), Vector3(sx * 1.24, BED_Y + 0.25, bz), wood)
		_box(_rig, Vector3(0.07, 0.04, bl), Vector3(sx * 1.24, BED_Y + 0.12, bz), wood.darkened(0.3))
		_box(_rig, Vector3(0.07, 0.04, bl), Vector3(sx * 1.24, BED_Y + 0.37, bz), wood.darkened(0.3))
		var z := BED_Z.x + 0.1
		while z <= BED_Z.y + 0.01:
			_box(_rig, Vector3(0.06, 1.15, 0.06), Vector3(sx * 1.24, BED_Y + 0.58, z), Color(0.75, 0.75, 0.78))
			z += 1.15
		_box(_rig, Vector3(0.05, 0.05, bl), Vector3(sx * 1.24, BED_Y + 1.15, bz), Color(0.75, 0.75, 0.78))
		_box(_rig, Vector3(0.04, 0.04, bl), Vector3(sx * 1.24, BED_Y + 0.8, bz), Color(0.75, 0.75, 0.78))
	_box(_rig, Vector3(2.48, 0.05, 0.05), Vector3(0, BED_Y + 1.0, -1.75), Color(0.75, 0.75, 0.78))  # poikkituki pitkän lavan keskellä
	_box(_rig, Vector3(2.5, 0.5, 0.06), Vector3(0, BED_Y + 0.25, BED_Z.y), wood)
	_box(_rig, Vector3(2.5, 0.05, 0.05), Vector3(0, BED_Y + 1.15, BED_Z.y), Color(0.75, 0.75, 0.78))
	for sx: float in [-1.24, 0.0, 1.24]:
		_box(_rig, Vector3(0.06, 1.15, 0.06), Vector3(sx, BED_Y + 0.58, BED_Z.y), Color(0.75, 0.75, 0.78))
	V.part(_rig, B.boxm(Vector3(0.3, 0.14, 0.05)), Vector3(-1.0, 0.95, BED_Z.y + 0.05), V.lamp(Color(0.8, 0.04, 0.03)))
	V.part(_rig, B.boxm(Vector3(0.3, 0.14, 0.05)), Vector3(1.0, 0.95, BED_Z.y + 0.05), V.lamp(Color(0.8, 0.04, 0.03)))
	# Kankaat: kyljissä lakanabanderollit, takana LUKULOMALLE! ja ohjaamon takaseinässä ABI -96. Maalatut kirjaimet.
	for sx: float in [-1.0, 1.0]:
		var b := _plate(_rig, "KAJAANIN LYSEON ABIT -96", Color(0.97, 0.96, 0.92), Color(0.1, 0.2, 0.65), 0.7,
			Vector3(sx * 1.3, BED_Y + 0.75, bz), sx * PI * 0.5, 96)
		b.scale.x *= minf(1.0, (bl - 0.4) / (float(b.get_meta("width")) * b.scale.x))
	_plate(_rig, "LUKULOMALLE!", Color(0.97, 0.96, 0.92), Color(0.8, 0.1, 0.1), 0.5, Vector3(0, BED_Y + 0.62, BED_Z.y + 0.06), 0.0, 96)
	_plate(_rig, "ABI -96", Color(0.98, 0.85, 0.1), Color(0.1, 0.1, 0.12), 0.75, Vector3(0, 2.75, -5.33), 0.0, 96)
	# Viirinauhat ohjaamon katolta takakaiteen kulmiin.
	for sx: float in [-1.0, 1.0]:
		var a := Vector3(sx * 1.1, 3.85, -5.5)
		var b := Vector3(sx * 1.24, BED_Y + 1.18, BED_Z.y)
		for k in 18:
			var u := (k + 0.5) / 18.0
			var p := a.lerp(b, u) + Vector3(0, -sin(u * PI) * 0.45, 0)
			var fl := _box(_rig, Vector3(0.012, 0.2, 0.2), p + Vector3(0, -0.1, 0), CANDY_COLS[k % CANDY_COLS.size()], Vector3(45, 0, 0))
			fl.scale = Vector3(1, 1, 0.75)
		B.tube(_rig, a, a.lerp(b, 0.5) + Vector3(0, -0.45, 0), 0.008, Color(0.9, 0.9, 0.9))
		B.tube(_rig, a.lerp(b, 0.5) + Vector3(0, -0.45, 0), b, 0.008, Color(0.9, 0.9, 0.9))
	# Pyörät: etuakseli ja telit lavan alla.
	for sx: float in [-0.98, 0.98]:
		for wz: float in [-6.3, -0.2, 1.1]:
			_wheels.append(V.wheel(_rig, Vector3(sx, 0.52, wz), 0.52, 0.34, 0, chrome, 0.55))
	V.part(_rig, B.boxm(Vector3(0.6, 0.06, 0.03)), Vector3(0, 0.9, -7.82), V.paint(Color(0.97, 0.97, 0.95)))
	var plate := _plate(_rig, "ABI-96", Color(0.97, 0.97, 0.95), Color(0.05, 0.05, 0.05), 0.1, Vector3(0, 0.9, -7.84), PI, 64)
	plate.scale *= 1.0
	# Kuski ohjaamossa (vasemmalla), lippis.
	var drv: Node3D = Looks.make(_rig, {"shirt": Color(0.25, 0.3, 0.38), "pants": Color(0.15, 0.17, 0.25), "shoes": Color(0.1, 0.08, 0.07),
		"shoe": "tyokenka", "hair": "Hair_Buzzed", "hair_color": Color(0.3, 0.22, 0.15), "height": 1.78, "belly": 0.6, "beard": true,
		"mpfb_shirt": "long", "mpfb_pants": "long"})
	drv.play("Driving", 0.0)
	Pose.seat(drv, Vector3(0, 0, -1), Vector3(-0.55, 1.62, -6.55))
	# Pelaaja: lyseon abi hiihtohaalarissa lavan perällä, karkkisäkki oikealla puolella.
	_player = Looks.make(_rig, Looks.player("hiihtohaalari"))
	_player.position = Vector3(0, BED_Y, 0)
	_player.play("Idle", 0.0)
	_sack = Node3D.new()
	_sack.position = Vector3(0.48, BED_Y, 0.2)
	_rig.add_child(_sack)
	_ball(_sack, Vector3(0, 0.34, 0), Vector3(0.27, 0.36, 0.25), Color(0.72, 0.6, 0.4), 14)
	B.mesh(_sack, B.cyl(0.2, 0.17, 0.1, 14), Vector3(0, 0.66, 0), Color(0.62, 0.5, 0.32))  # rullattu suu
	for k in 9:
		var a := k * 2.4
		_ball(_sack, Vector3(cos(a) * 0.1 * (k % 3) * 0.6, 0.7 + (k % 2) * 0.02, sin(a) * 0.1 * (k % 3) * 0.6), Vector3(0.035, 0.022, 0.03), CANDY_COLS[k % CANDY_COLS.size()], 8)
	_build_abis()


func _pipo(c: Node3D, col: Color, k := 1.0) -> void:
	var pipo := Node3D.new()
	var cap := B.mesh(pipo, B.sphere(0.5, 14), Vector3.ZERO, col)
	cap.scale = Vector3(0.21, 0.16, 0.22)
	B.mesh(pipo, B.cyl(0.108, 0.11, 0.05, 16), Vector3(0, -0.035, 0), col.darkened(0.25))  # käänne
	B.mesh(pipo, B.sphere(0.035, 8), Vector3(0, 0.085, 0), Color(0.95, 0.93, 0.88))  # tupsu
	pipo.scale = Vector3.ONE * k
	Looks.tuck_hair_if_hair(c)  # tukka pipon alle (V-132 b)
	Looks.attach_head(c, pipo, Vector3(0, 0.142 if k >= 1.0 else 0.158, -0.005))  # käänne kulmakarvojen yläpuolelle (kuvasta)


## Mummon talvitakin helma lantiosta polviin (kartio ja napit, mummot.gd:n hameen mitoin).
func _coat_hem(c: Node3D, col: Color, k: float) -> void:
	var sk := Node3D.new()
	B.mesh(sk, B.cyl(0.175, 0.235, 0.5, 24), Vector3(0, -0.21, 0), col).scale = Vector3(1.0, 1.0, 0.85)
	B.mesh(sk, B.cyl(0.237, 0.237, 0.035, 24), Vector3(0, -0.445, 0), col.darkened(0.2)).scale = Vector3(1.0, 1.0, 0.85)
	for b in 3:
		B.mesh(sk, B.sphere(0.009, 6), Vector3(0, 0.0 - b * 0.11, 0.155 + b * 0.012), col.darkened(0.55))
	sk.scale = Vector3.ONE * k
	c.attach("pelvis", sk, Vector3(0, 0.1, -0.01) * k)


## Karvalakki: lieriö ja korvaläpät ruskeaa turkista.
func _karvalakki(c: Node3D, col: Color) -> void:
	var h := Node3D.new()
	# Reunus otsan yläosaan, ei silmille (kuvasta: 0,03 m alempana peitti silmät).
	B.mesh(h, B.cyl(0.112, 0.118, 0.1, 16), Vector3(0, 0.035, 0), col)
	B.mesh(h, B.cyl(0.125, 0.125, 0.04, 16), Vector3(0, -0.012, 0), col.darkened(0.2))
	for sx: float in [-1.0, 1.0]:
		_box(h, Vector3(0.03, 0.08, 0.09), Vector3(sx * 0.12, -0.05, 0.01), col.darkened(0.15))
	Looks.attach_head(c, h, Vector3(0, 0.15, 0))


## Abit lavalla: kuusi naamiaisasua (keksitty). Tavat: tanssi tai vilkutus (IK).
func _build_abis() -> void:
	var looks := [
		[{"shirt": Color(0.95, 0.4, 0.1), "pants": Color(0.15, 0.15, 0.2), "hair": "Hair_Buzzed", "height": 1.8}, "kaljakypara", Vector3(-0.8, 0, -4.4)],
		[{"shirt": Color(0.25, 0.32, 0.18), "pants": Color(0.25, 0.32, 0.18), "hair": "Hair_Long", "height": 1.78, "bulk": 0.2}, "rambo", Vector3(0.75, 0, -4.1)],
		[{"model": "male", "shirt": Color(0.96, 0.95, 0.93), "pants": Color(0.96, 0.95, 0.93), "hair": "Hair_SimpleParted", "height": 1.82}, "mekko", Vector3(-0.85, 0, -2.6)],
		[{"shirt": Color(0.78, 0.8, 0.84), "pants": Color(0.78, 0.8, 0.84), "skin": Color(0.6, 0.85, 0.55), "hair": "Hair_Buzzed", "height": 1.75}, "folio", Vector3(0.8, 0, -2.3)],
		[{"shirt": Color(0.08, 0.08, 0.1), "pants": Color(0.08, 0.08, 0.1), "hair": "Hair_SimpleParted", "height": 1.7}, "chaplin", Vector3(-0.85, 0, -1.0)],
		[{"model": "female", "shirt": Color(0.1, 0.55, 0.85), "pants": Color(0.95, 0.85, 0.1), "hair": "Hair_Long", "hair_color": Color(0.85, 0.7, 0.35), "height": 1.68}, "pipo", Vector3(0.9, 0, -0.9)],
	]
	for i in looks.size():
		var L: Array = looks[i]
		var lk: Dictionary = (L[0] as Dictionary).duplicate()
		lk.merge({"shoes": Color(0.1, 0.1, 0.1), "hair_color": Color(0.3, 0.2, 0.12), "mpfb_shirt": "long", "mpfb_pants": "long", "shirt_puff": 0.02}, false)
		var c: Node3D = Looks.make(_rig, lk)
		c.position = (L[2] as Vector3) + Vector3(0, BED_Y, 0)
		c.rotation.y = 0.0 if i % 2 == 0 else PI * 0.15 * (1 if i % 4 == 1 else -1)
		match String(L[1]):
			"kaljakypara", "rambo", "folio":
				Hatut.add(c, String(L[1]))
			"mekko":
				Looks.add_gown(c, Color(0.97, 0.96, 0.94))  # sulhanen morsiuspuvussa
				Looks.add_glam(c, true)
			"chaplin":
				Looks.add_chaplin(c)
				Looks.add_felt_hat(c, Color(0.06, 0.06, 0.07), 1.0)
			"pipo":
				_pipo(c, Color(0.95, 0.85, 0.1))
		var tapa := "tanssi" if i in [0, 3, 4] else "vilkku"
		c.play("Dance" if tapa == "tanssi" else "Idle", 0.2, 0.8 + i * 0.07)
		_abis.append([c, tapa, i * 0.9])


func _wave(ch: Node3D, t: float, amp := 1.0) -> void:
	var sh: Vector3 = ch.bone_position("upperarm_r")
	var side := Vector3(signf(sh.x), 0, 0)
	var tgt := sh + Vector3(0, 0.5, 0) + side * (0.2 + sin(t * 7.0) * 0.12 * amp) + Vector3(0, 0, -0.12)
	var pole := sh + side * 0.5 + Vector3(0, -0.3, 0.2)
	ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", tgt, pole)
	ch.set_open_hand("r", 1.0)


# --- Yleisö -----------------------------------------------------------------------------------------------------------

func _build_crowd() -> void:
	var cop: Dictionary = preload("res://scripts/ratsia.gd").COP
	for gi in GROUPS.size():
		var g: Array = GROUPS[gi]
		var s0 := float(g[0])
		var sd := float(g[1])
		var members: Array = g[2]
		for j in members.size():
			var kind := String(members[j])
			var s := s0 + j * 0.85
			var x := sd * (5.25 + _rng.randf_range(0.0, 0.45))
			var y := WALK_Y
			if kind == "lapsi_hanki":
				x = sd * 4.05
				y = BANK_Y - 0.08
			elif kind == "lapsi":
				x = sd * (5.05 + _rng.randf_range(0.0, 0.3))
			elif kind == "kauppias":
				var off := _facade_off(int(sd), s)
				x = sd * ((off if off != INF else 9.0) - 0.7)
			elif kind == "poliisi" or kind == "lehtori":
				x = sd * 5.4
			var p := {"kind": "lapsi" if kind == "lapsi_hanki" else kind, "pos": Vector3(x, y, -s), "side": sd, "got": 0, "group": gi,
				"st": "idle", "t": 0.0, "h": 1.75, "huus": false, "phase": _rng.randf() * TAU}
			if kind == "koira":
				p.pos = Vector3(sd * 4.85, WALK_Y * 0.5, -s)
				var m: Node3D = DOG.instantiate()
				m.scale = Vector3.ONE * 0.3
				var root := Node3D.new()
				root.position = p.pos
				root.add_child(m)
				m.rotation.y = PI
				_stage.add_child(root)
				var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false)
				for an: String in ["Idle", "Gallop", "Eating", "Walk"]:
					if ap.has_animation(an):
						ap.get_animation(an).loop_mode = Animation.LOOP_LINEAR
				ap.play("Idle")
				p.node = root
				p.ap = ap
				p.h = 0.5
				p.home = p.pos
				_people.append(p)
				continue
			var look := _look_for(kind, gi * 7 + j)
			if kind == "poliisi":
				look = cop.duplicate()
			# Pakkaspäivä: pitkät hihat ja lahkeet, toppavaatteen pullistus (lapsilla toppapuku).
			look.merge({"mpfb_shirt": "long", "mpfb_pants": "long", "shirt_puff": 0.034 if kind.begins_with("lapsi") else 0.022,
				"pants_puff": 0.034 if kind.begins_with("lapsi") else 0.012}, true)
			var c: Node3D = Looks.make(_stage, look)
			c.position = p.pos
			c.rotation.y = atan2(sd, -0.4)  # kasvot ajoradalle ja tulevaa rekkaa kohti (etu -Z)
			p.h = float(look.get("height", 1.75))
			match kind:
				"lapsi", "lapsi_hanki":
					_pipo(c, KID_COLS[(gi * 3 + j) % KID_COLS.size()].lightened(0.15), 0.92)
				"mummo":
					# Kuten mummot.gd: permanentti huopahatun alla ja talvitakin helma polviin.
					var mk: float = float(p.h) / 1.8
					Looks.add_perm(c, Color(0.93, 0.92, 0.9), mk, true)
					Looks.add_felt_hat(c, [Color(0.35, 0.2, 0.25), Color(0.2, 0.22, 0.3), Color(0.4, 0.32, 0.22)][(gi + j) % 3], mk)
					_coat_hem(c, look.shirt as Color, mk)
				"aikuinen":
					if (gi + j) % 2 == 0:
						_karvalakki(c, Color(0.3, 0.22, 0.15))
					else:
						_pipo(c, Color(0.2, 0.22, 0.3))
				"lehtori":
					_karvalakki(c, Color(0.55, 0.45, 0.35))
				"poliisi":
					_karvalakki(c, Color(0.08, 0.1, 0.18))
			c.play("Idle", 0.0, 0.9 + _rng.randf() * 0.2)
			p.node = c
			var bub := B.bubble(_stage, p.pos + Vector3(0, p.h + 0.55, 0))
			p.bubble = bub
			p.bt = 0.0
			_people.append(p)
	# Pisteiden yläraja: lapset 2 × 2, mummot 3 ja lehtorin ensimmäinen 4.
	for p: Dictionary in _people:
		match String(p.kind):
			"lapsi":
				_max += 4
			"mummo":
				_max += 3
			"lehtori":
				_max += 4


func _look_for(kind: String, seed_i: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = 4000 + seed_i
	var coats := [Color(0.2, 0.25, 0.4), Color(0.35, 0.18, 0.15), Color(0.25, 0.3, 0.22), Color(0.3, 0.3, 0.32), Color(0.45, 0.35, 0.25)]
	var hairs := ["Hair_Buzzed", "Hair_SimpleParted", "Hair_Long"]
	match kind:
		"lapsi", "lapsi_hanki":
			var girl := r.randf() < 0.45
			return {"model": "female" if girl else "male", "shirt": KID_COLS[seed_i % KID_COLS.size()], "pants": Color(0.12, 0.14, 0.2).lerp(Color(0.3, 0.3, 0.35), r.randf()),
				"shoes": Color(0.15, 0.15, 0.17), "shoe": "kuukenka", "hair": "Hair_Long" if girl else hairs[r.randi() % 2],
				"hair_color": Color(r.randf_range(0.2, 0.85), r.randf_range(0.15, 0.7), r.randf_range(0.08, 0.4)),
				"height": r.randf_range(1.25, 1.4), "bulk": -0.85, "shoulders": -0.8, "pants_puff": 0.03}
		"mummo":
			return {"model": "female", "shirt": [Color(0.45, 0.3, 0.42), Color(0.3, 0.32, 0.4), Color(0.5, 0.38, 0.28)][seed_i % 3], "pants": Color(0.3, 0.25, 0.22),
				"shoes": Color(0.2, 0.14, 0.1), "shoe": "kavelykenka", "hair": "", "perm": Color(0.93, 0.92, 0.9), "hair_color": Color(0.85, 0.85, 0.83),
				"height": 1.56, "skin": Color(1.0, 0.9, 0.86), "bulk": 0.35, "belly": 0.3, "shoulders": -0.4, "muscle": -1.0}
		"kauppias":
			return {"model": "male" if seed_i % 2 == 0 else "female", "shirt": Color(0.93, 0.93, 0.9), "pants": Color(0.15, 0.15, 0.18),
				"shoes": Color(0.1, 0.1, 0.1), "shoe": "nauhakenka", "hair": hairs[seed_i % 3], "hair_color": Color(0.3, 0.22, 0.15), "height": 1.74, "belly": 0.4}
		"lehtori":
			return {"model": "male", "shirt": Color(0.45, 0.32, 0.2), "pants": Color(0.35, 0.35, 0.37), "shoes": Color(0.12, 0.1, 0.08), "shoe": "nauhakenka",
				"hair": "Hair_SimpleParted", "hair_color": Color(0.5, 0.45, 0.4), "beard": true, "height": 1.77, "belly": 0.5}
	var woman := r.randf() < 0.5
	return {"model": "female" if woman else "male", "shirt": coats[seed_i % coats.size()], "pants": Color(0.15, 0.16, 0.2), "shoes": Color(0.1, 0.1, 0.1),
		"shoe": "nauhakenka", "hair": "Hair_Long" if woman else hairs[r.randi() % 2], "hair_color": Color(r.randf_range(0.15, 0.6), r.randf_range(0.1, 0.45), r.randf_range(0.05, 0.3)),
		"height": r.randf_range(1.62, 1.72) if woman else r.randf_range(1.72, 1.84), "belly": r.randf_range(0.0, 0.6)}


# --- Tähtäin, äänet -----------------------------------------------------------------------------------------------------

func _build_aim() -> void:
	var tm := TorusMesh.new()
	tm.inner_radius = 0.34
	tm.outer_radius = 0.44
	tm.rings = 24
	tm.ring_segments = 8
	_ring = MeshInstance3D.new()
	_ring.mesh = tm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.no_depth_test = true
	m.render_priority = 5
	m.albedo_color = Color(1.0, 0.85, 0.2)
	_ring.material_override = m
	_ring.scale = Vector3(1, 0.3, 1)
	_stage.add_child(_ring)
	var outer := MeshInstance3D.new()
	var tm2 := TorusMesh.new()
	tm2.inner_radius = CATCH_R - 0.03
	tm2.outer_radius = CATCH_R + 0.03
	tm2.rings = 48
	tm2.ring_segments = 4
	outer.mesh = tm2
	var m2 := m.duplicate() as StandardMaterial3D
	m2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m2.albedo_color = Color(1, 1, 1, 0.45)
	outer.material_override = m2
	outer.name = "Ulko"
	_ring.add_child(outer)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.no_depth_test = true
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.albedo_color = Color(1, 1, 1, 0.6)
	dm.render_priority = 4
	for k in 10:
		var d := MeshInstance3D.new()
		d.mesh = B.sphere(0.045, 6)
		d.material_override = dm
		_stage.add_child(d)
		_arc.append(d)


func _build_audio() -> void:
	_murmur = AudioStreamPlayer.new()
	var st: AudioStreamWAV = preload("res://scripts/vala_game.gd").murmur(6.0, 14, 96, 150.0)
	st.loop_mode = AudioStreamWAV.LOOP_FORWARD
	st.loop_end = st.data.size() / (2 if st.format == AudioStreamWAV.FORMAT_16_BITS else 1)
	_murmur.stream = st
	_murmur.volume_db = -20.0
	add_child(_murmur)
	_murmur.play()
	_whistle = AudioStreamPlayer.new()
	_whistle.stream = _synth("pilli")
	_whistle.volume_db = -12.0
	add_child(_whistle)
	_applause = AudioStreamPlayer.new()
	_applause.stream = _synth("aplodit")
	_applause.volume_db = -10.0
	add_child(_applause)


## Pilli (liikennepoliisin trillipilli) ja aplodit kohinasta (kuten teatteri_game.gd _noise_stream).
func _synth(kind: String) -> AudioStreamWAV:
	var rate := 22050
	var secs := 0.7 if kind == "pilli" else 4.0
	var n := int(rate * secs)
	var data := PackedByteArray()
	data.resize(n * 2)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var r := RandomNumberGenerator.new()
	r.seed = 77
	if kind == "aplodit":
		for c in 300:
			var at := r.randi() % n
			var amp := r.randf_range(0.4, 1.0)
			for j in mini(660, n - at):
				buf[at + j] += (r.randf() * 2.0 - 1.0) * amp * exp(-float(j) / rate * 160.0) * 0.5
	for i in n:
		var t := float(i) / rate
		var v := 0.0
		if kind == "pilli":
			var trill := 0.5 + 0.5 * signf(sin(TAU * 28.0 * t))
			v = sin(TAU * (2900.0 + 120.0 * sin(TAU * 28.0 * t)) * t) * (0.35 + 0.25 * trill) * minf(t * 30.0, 1.0) * minf((secs - t) * 12.0, 1.0)
		else:
			v = buf[i] * minf(t * 2.0, 1.0) * minf((secs - t) * 1.2, 1.0)
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 24000.0))
	var st := AudioStreamWAV.new()
	st.format = AudioStreamWAV.FORMAT_16_BITS
	st.mix_rate = rate
	st.data = data
	return st


# --- Kulku ------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _done:
		return
	tick(delta)


func tick(delta: float) -> void:
	_t += delta
	_pt += delta
	_narr_t -= delta
	_cd -= delta
	if not bot and not auto and (Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE)):
		quit()
		return
	match _phase:
		"alku":
			_aim_input(delta)
			if _pt > 4.0 or (_pt > 0.6 and not auto and not bot and Input.is_action_just_pressed("interact")):
				start_drive()
		"ajo":
			_time += delta
			_drive(delta)
			_aim_input(delta)
			if bot:
				_bot(delta)
			elif not auto and Input.is_action_just_pressed("interact"):
				throw()
			_narrate()
		"perilla":
			_v = move_toward(_v, 0.0, 2.0 * delta)
			_s = minf(_s + _v * delta, END_S)
			if _pt > 4.5 and _flying.is_empty():
				_phase = "loppu"
				_pt = 0.0
				Sfx.palaute("voitto" if _frac() >= float(GRADES[1][0]) else "onnistuminen")
		"loppu":
			if (bot and _pt > 0.8) or (not bot and not auto and _pt > 1.0 and Input.is_action_just_pressed("interact")):
				_end(false)
				return
	_update_flying(delta)
	_sync(delta)
	_update_keys()
	_hud.queue_redraw()


func start_drive() -> void:
	if _phase != "alku":
		return
	_phase = "ajo"
	_pt = 0.0
	_v = 0.5
	_say("Rekka lähtee. Heitä karkit jalkakäytävälle lasten eteen: ei päähän eikä ajoradalle.", 5.0)
	Sfx.play("torvi", -5.0, 0.82)


func _drive(delta: float) -> void:
	var target := CRUISE
	for sa: float in SLOW_AT:
		if absf(_s - sa) < 14.0:
			target = SLOW
	if _stock <= 0:
		target = EMPTY_V
	target = minf(target, sqrt(maxf(0.0, 2.0 * 0.7 * (END_S - _s))))
	_v = move_toward(_v, target, ACCEL * delta)
	_s += _v * delta
	if _s >= END_S - 0.05 and _v < 0.15:
		_s = END_S
		_v = 0.0
		_phase = "perilla"
		_pt = 0.0
		_applause.play()
		_say("Raatihuoneentori. Rekka pysähtyy, ja abit huutavat koko torille: LUKULOMALLE!", 4.5)


## Tähtäin kadun koordinaateissa: x (-MX…MX) ja eteenpäin pelaajasta a (0…16 m).
func _aim_input(delta: float) -> void:
	var ix := 0.0
	var ia := 0.0
	if test_aim != Vector2.ZERO:
		ix = test_aim.x
		ia = test_aim.y
	elif not bot and not auto:
		ix = Input.get_action_strength("right") - Input.get_action_strength("left")
		ia = Input.get_action_strength("forward") - Input.get_action_strength("back")
	_ma = clampf(_ma + ia * 7.0 * delta, 0.0, 16.0)
	_mx = clampf(_mx + ix * 9.0 * delta, -_max_x(_ma), _max_x(_ma))


## Tähtäimen sivuraja etäisyyden mukaan (kameran näkymä levenee eteenpäin): rekan vieressä 6,8 m, 12 m:stä 10 m.
func _max_x(a: float) -> float:
	return lerpf(6.8, MX, clampf((a - 1.0) / 11.0, 0.0, 1.0))


func marker() -> Vector3:
	var s := _s + _ma
	return Vector3(_mx, _gy(_mx, s), -s)


func _hand_world() -> Vector3:
	return _player.global_transform * (_player.bone_position("hand_r") as Vector3)


## Heitto: kourallinen karkkia lentää kaaressa tähtäimen kohtaan (kohta katuun nähden heittohetkellä: heittäjä
## ottaa rekan vauhdin huomioon). Lento ja kaaren korkeus matkasta.
func throw() -> bool:
	if _stock <= 0 or _cd > 0.0 or _swing >= 0.0 or (_phase != "ajo" and _phase != "alku"):
		if _stock <= 0 and _phase == "ajo":
			_say("Säkki on tyhjä.", 2.0)
		return false
	_cd = COOLDOWN
	_swing = 0.0
	_released = false
	_swing_to = marker()
	return true


func _release() -> void:
	var from := _hand_world()
	var to := _swing_to
	var d := Vector2(to.x - from.x, to.z - from.z).length()
	var dur := clampf(0.45 + 0.035 * d, 0.55, 1.2)
	var node := Node3D.new()
	_stage.add_child(node)
	for k in 4:
		var c: Color = CANDY_COLS[(_stats.heitot * 3 + k) % CANDY_COLS.size()]
		var w := _ball(node, Vector3(_rng.randf_range(-0.08, 0.08), _rng.randf_range(-0.05, 0.05), _rng.randf_range(-0.08, 0.08)), Vector3(0.045, 0.03, 0.03), c, 8)
		for sx: float in [-1.0, 1.0]:  # kääreen kierretyt päät
			B.mesh(w, B.cyl(0.0, 0.7, 0.9, 6), Vector3(sx * 1.4, 0, 0), c.lightened(0.3), Vector3(0, 0, sx * 90.0))
	node.position = from
	_flying.append({"node": node, "from": from, "to": to, "t": 0.0, "dur": dur, "apex": 1.0 + 0.07 * d, "for": _swing_for})
	_swing_for = {}
	_stock -= 1
	_stats.heitot += 1
	Sfx.play("whoosh", -16.0, 1.3 + _rng.randf() * 0.2)
	if _stock == 10:
		_say("Karkkia enää kymmenen kourallista.", 2.5)


func _update_flying(delta: float) -> void:
	for i in range(_flying.size() - 1, -1, -1):
		var f: Dictionary = _flying[i]
		f.t += delta
		var u := clampf(f.t / f.dur, 0.0, 1.0)
		var p: Vector3 = (f.from as Vector3).lerp(f.to, u) + Vector3(0, f.apex * 4.0 * u * (1.0 - u), 0)
		(f.node as Node3D).position = p
		(f.node as Node3D).rotation += Vector3(7.0, 4.0, 3.0) * delta
		if u >= 1.0:
			_flying.remove_at(i)
			if not (f["for"] as Dictionary).is_empty():
				f["for"].pend = int(f["for"].get("pend", 0)) - 1
			_land(f.to, f.node)


## Kaikki ilmassa olevat karkit maahan heti (testi).
func settle() -> void:
	if _swing >= 0.0:
		if not _released:
			_release()
		_swing = -1.0
		_player.clear_ik()
	for f: Dictionary in _flying.duplicate():
		f.t = f.dur
	_update_flying(0.0)


func _near(p: Vector3, kinds: Array, r: float, pred := Callable()) -> Dictionary:
	var best := {}
	var bd := r
	for q: Dictionary in _people:
		if not kinds.has(String(q.kind)):
			continue
		var d := Vector2(p.x - q.pos.x, p.z - q.pos.z).length()
		if d < bd and (not pred.is_valid() or pred.call(q)):
			bd = d
			best = q
	return best


func _dist(p: Vector3, q: Dictionary) -> float:
	return INF if q.is_empty() else Vector2(p.x - q.pos.x, p.z - q.pos.z).length()


func _police_near(s: float) -> Dictionary:
	for q: Dictionary in _people:
		if q.kind == "poliisi" and absf(-float(q.pos.z) - s) < 22.0:
			return q
	return {}


## Laskeutuminen ja pisteet: pää, koira, ajorata, julkisivu, lapset, mummot, lehtori, kauppias, hanki.
func _land(p: Vector3, node: Node3D) -> void:
	var s := -p.z
	var ax := absf(p.x)
	var head := _near(p, ["lapsi", "mummo", "aikuinen", "kauppias", "lehtori", "poliisi"], HEAD_R)
	var keep := true
	var rest := p
	if not head.is_empty():
		var pen := -5 if head.kind in ["lehtori", "poliisi"] else -3
		_score(pen, "päähän", p, "paahan")
		_react(head, "hit")
		rest = head.pos + Vector3(0.3 * signf(-float(head.side)), 0.0, 0.1)
	else:
		var dog := _near(p, ["koira"], 1.0)
		if not dog.is_empty():
			_score(-3, "koiralle", p, "koiralle")
			_react(dog, "syo", p)
			keep = false
		elif ax < ROAD:
			var cop := _police_near(s)
			_score(-4 if not cop.is_empty() else -2, "ajoradalle", p, "ajoradalle")
			if not cop.is_empty():
				_whistle.play()
				_line(cop, "Jalkakäytävälle, pojat! Ei lapsia autojen eteen!", 3.0)
				cop.node.play("Interact", 0.2)
				cop.st = "react"
				cop.t = 0.0  # _update_people palauttaa Idleen 1,2 s:n päästä
			if not _told.has("ajorata"):
				_told.ajorata = true
				_say("Ajoradalle ei heitetä: lapset juoksisivat autojen eteen.", 3.5)
		elif ax > _facade_off(int(signf(p.x)), s) - 0.15:
			_score(-1, "kling!", p, "ikkunaan")
			Sfx.play("glass", -14.0, 1.6)
			rest.x = signf(p.x) * (_facade_off(int(signf(p.x)), s) - 0.35)
		else:
			var pk := _pick(p)
			var q: Dictionary = pk[1]
			match String(pk[0]):
				"kid":
					q.got = int(q.got) + 1
					_score(2, "", p, "lapset")
					_react(q, "catch", p)
					keep = false
				"gran":
					q.got = 1
					_score(3, "", p, "mummot")
					_react(q, "catch", p)
					keep = false
				"teach":
					if _teacher == "":
						_teacher = "kiitti"
						_score(4, "", p, "")
						_line(q, "Kiitos! Ja muistakaa lukea, kirjoitukset alkavat maaliskuussa.", 3.5)
					else:
						_teacher = "lahjonta"
						_score(-2, "lahjontaa", p, "")
						_line(q, "Lahjontaa? Ei vaikuta arvosanaan.", 3.0)
					_react(q, "catch", p)
					keep = false
				"shop":
					_score(-1, "rappuun", p, "kauppiaat")
					_line(q, ["Ei mun rappuun!", "Kuka nuo taas lakaisee?", "Hei, asiakkaat liukastuu!"][int(_stats.kauppiaat) % 3], 2.5)
				"fetch":
					q.got = int(q.got) + 1
					_score(1, "", p, "lapset")
					_react(q, "catch", p)
					keep = false
				_:
					if ax < BANK:
						_score(0, "lumeen", p, "hankeen")
					else:
						_score(0, "", p, "")
	if keep:
		node.rotation = Vector3.ZERO
		node.position = Vector3(rest.x, _gy(rest.x, -rest.z) + 0.03, rest.z)
		_piles.append([node, 0.0])
	else:
		node.queue_free()
	if _piles.size() > 40:
		(_piles.pop_front()[0] as Node3D).queue_free()


func _score(pts: int, label: String, p: Vector3, stat: String) -> void:
	_points = maxi(0, _points + pts)
	if stat != "":
		_stats[stat] = int(_stats[stat]) + 1
	var txt := ("%+d" % pts if pts != 0 else "0") + ("" if label == "" else " " + label)
	var col := Color(0.5, 0.95, 0.5) if pts > 0 else (Color(1.0, 0.45, 0.4) if pts < 0 else Color(0.85, 0.88, 0.95))
	_pops.append({"pos": p + Vector3(0, 1.2, 0), "text": txt, "col": col, "t": 0.0})
	if pts > 0:
		Sfx.play("pickup", -12.0, 1.0 + pts * 0.08)
	elif pts < 0 and label == "päähän":
		Sfx.play("punch", -14.0, 1.6)


func _line(q: Dictionary, txt: String, secs := 2.5) -> void:
	if not q.has("bubble"):
		return
	(q.bubble as Label3D).text = txt
	q.bt = secs


func _react(q: Dictionary, what: String, at := Vector3.ZERO) -> void:
	if q.kind == "koira":
		q.st = "syo"
		q.t = 0.0
		q.target = at
		(q.ap as AnimationPlayer).play("Gallop")
		Sfx.play("dog", -12.0)
		var owner := _near(q.pos, ["aikuinen"], 3.0)
		if not owner.is_empty():
			_line(owner, "Ei Musti! Suklaa on koiralle myrkkyä!", 3.0)
		return
	var c: Node3D = q.node
	c.clear_ik()
	q.t = 0.0
	match what:
		"hit":
			q.st = "hit"
			c.restart("Hit_Head", 0.1)
			var lines := {"lapsi": ["Aiii!", "Au!"], "mummo": ["Ai! Varo vähän!", "Voi hyvä isä!"], "aikuinen": ["Au! Hei!", "Katso mihin heität!"],
				"kauppias": ["Au!"], "lehtori": ["Au! Tämä muistetaan kirjoituksissa."], "poliisi": ["Hei! Tästä tulee sakko."]}
			var ls: Array = lines.get(String(q.kind), ["Au!"])
			_line(q, String(ls[_stats.paahan % ls.size()]), 2.5)
		"catch":
			q.st = "catch"
			q.target = at
			c.rotation.y = atan2(-(at.x - q.pos.x), -(at.z - q.pos.z))
			if q.kind == "lapsi":
				c.restart("Crouch_Idle", 0.15)
				var ls := ["Jee!", "Kiitos!", "Lisää!", "Toinenki!", "Sain!"]
				_line(q, ls[(int(q.group) + int(q.got)) % ls.size()], 1.8)
			else:
				c.restart("Interact", 0.15)
				if q.kind == "mummo":
					_line(q, ["Kiitos, kultapieni!", "No voi, kiitos!", "Onnea kirjoituksiin!"][int(q.group) % 3], 2.5)


## Yleisön ja abien liike: lapset vilkuttavat lähestyvälle rekalle, kääntyvät katsomaan, kyykistyvät karkin luo
## ja hyppäävät. Kaukana olevat hahmot pysäytetään (prosessointi pois).
func _update_people(delta: float) -> void:
	var pp := _rig.position + Vector3(0, 0, 0)
	for q: Dictionary in _people:
		var ds := -float(q.pos.z) - _s
		var near := ds > -30.0 and ds < 75.0
		var node: Node3D = q.node
		node.process_mode = Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED
		if q.has("bubble"):
			(q.bubble as Label3D).visible = ds > -10.0 and ds < 40.0
			q.bt = float(q.bt) - delta
			if float(q.bt) <= 0.0 and (q.bubble as Label3D).text != "":
				(q.bubble as Label3D).text = ""
		if not near:
			continue
		q.t = float(q.t) + delta
		if q.kind == "koira":
			_update_dog(q, delta)
			continue
		var c: Node3D = node
		match String(q.st):
			"idle", "wave":
				var to: Vector3 = pp - (q.pos as Vector3)
				var want := atan2(-to.x, -to.z)
				c.rotation.y = lerp_angle(c.rotation.y, want, minf(1.0, delta * 2.0))
				var eager: bool = q.kind == "lapsi" and int(q.got) < 2 and ds > -6.0 and ds < 28.0 and _phase == "ajo"
				if eager:
					q.st = "wave"
					_wave(c, _t + float(q.phase), 1.0)
					if not q.huus and ds < 16.0 and int(q.group) % 2 == 0:
						q.huus = true
						_line(q, ["Karkkia!", "Tänne!", "Mullekki!"][int(q.group) % 3], 2.0)
				elif q.st == "wave":
					q.st = "idle"
					c.clear_ik()
			"catch":
				if q.kind == "lapsi":
					if float(q.t) > 0.7 and c.current() == "Crouch_Idle":
						c.restart("Jump", 0.15)
					if float(q.t) > 1.6:
						q.st = "idle"
						c.play("Idle", 0.25)
				elif float(q.t) > 1.4:
					q.st = "idle"
					c.play("Idle", 0.25)
			"hit":
				if float(q.t) > 1.0:
					q.st = "idle"
					c.play("Idle", 0.25)
			"react":
				if float(q.t) > 1.2:
					q.st = "idle"
					c.play("Idle", 0.25)


func _update_dog(q: Dictionary, delta: float) -> void:
	var root: Node3D = q.node
	var ap: AnimationPlayer = q.ap
	match String(q.st):
		"syo":
			var to: Vector3 = q.target - root.position
			to.y = 0.0
			if to.length() > 0.25:
				root.position += to.normalized() * minf(to.length(), 3.5 * delta)
				root.rotation.y = atan2(-to.x, -to.z)
			elif ap.current_animation != "Eating":
				ap.play("Eating")
				q.t = 0.0
			if ap.current_animation == "Eating" and float(q.t) > 1.4:
				q.st = "palaa"
				ap.play("Walk")
		"palaa":
			var to: Vector3 = q.home - root.position
			to.y = 0.0
			if to.length() > 0.1:
				root.position += to.normalized() * minf(to.length(), 1.5 * delta)
				root.rotation.y = atan2(-to.x, -to.z)
			else:
				q.st = "idle"
				ap.play("Idle")
		_:
			root.rotation.y = lerp_angle(root.rotation.y, atan2(float(q.side), -0.3), delta)
	root.position.y = _gy(root.position.x, -root.position.z) * 0.5


## Kertoja: risteysten varoitukset ja vaiheet.
func _narrate() -> void:
	if not _told.has("poliisi") and _s > 92.0:
		_told.poliisi = true
		_say("Koivukoskenkadun kulmassa seisoo poliisi. Ei ajoradalle.", 3.5)
	if not _told.has("lehtori") and _s > 212.0:
		_told.lehtori = true
		_say("Kirkkokadun kulmassa odottaa äidinkielen lehtori.", 3.5)
	if not _told.has("puoli") and _s > 170.0 and _narr_t < -1.0:
		_told.puoli = true
		_say("Puolivälissä: lapsia %d / %d, mummoja %d / 6." % [_kids_got(), _kids_total(), int(_stats.mummot)], 3.0)


func _kids_got() -> int:
	var n := 0
	for q: Dictionary in _people:
		if q.kind == "lapsi" and int(q.got) > 0:
			n += 1
	return n


func _kids_total() -> int:
	var n := 0
	for q: Dictionary in _people:
		if q.kind == "lapsi":
			n += 1
	return n


func _grans_got() -> int:
	var n := 0
	for q: Dictionary in _people:
		if q.kind == "mummo" and int(q.got) > 0:
			n += 1
	return n


# --- Kuvan päivitys ---------------------------------------------------------------------------------------------------

const SWING_T := 0.36
const SWING_KEYS := [[0.0, Vector3(0.36, 0.78, 0.18)], [0.35, Vector3(0.3, 0.62, 0.32)], [0.6, Vector3(0.22, 1.3, -0.45)], [1.0, Vector3(0.14, 1.55, -0.5)]]

func _sync(delta: float) -> void:
	_rig.position = Vector3(TRUCK_X, 0, -_s)
	for w: Node3D in _wheels:
		w.rotation.x -= _v * delta / 0.52
	# Pelaaja: katse tähtäimeen, heitossa alakautta heilautus (IK hahmon avaruudessa) ja irrotus kaaren kohdalla 0,6.
	var tgt := _swing_to if _swing >= 0.0 else marker()
	var to := tgt - _player.global_position
	var want := atan2(-to.x, -to.z)
	_player.rotation.y = lerp_angle(_player.rotation.y, want, minf(1.0, delta * (12.0 if _swing >= 0.0 else 4.0)))
	if _swing >= 0.0:
		_swing += delta / SWING_T
		var u := minf(_swing, 1.0)
		var hp: Vector3 = SWING_KEYS[0][1]
		for k in range(1, SWING_KEYS.size()):
			var a: Array = SWING_KEYS[k - 1]
			var b: Array = SWING_KEYS[k]
			if u <= float(b[0]):
				hp = (a[1] as Vector3).lerp(b[1], smoothstep(float(a[0]), float(b[0]), u))
				break
		_player.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", hp, Vector3(0.65, 1.0, 0.35))
		_player.set_open_hand("r", 0.0 if u < 0.6 else 1.0)
		if u >= 0.6 and not _released:
			_released = true
			_release()
		if _swing >= 1.0:
			_swing = -1.0
			_player.clear_ik()
	_sack.scale = Vector3.ONE * lerpf(0.6, 1.0, float(_stock) / STOCK)
	# Abit: tanssi tai vilkutus; perillä kaikki vilkuttavat.
	for a: Array in _abis:
		var c: Node3D = a[0]
		if a[1] == "vilkku" or _phase == "perilla" or _phase == "loppu":
			_wave(c, _t + float(a[2]), 1.0)
	_update_people(delta)
	for pl: Array in _piles:
		pl[1] = float(pl[1]) + delta
	# Tähtäin ja ennustettu kaari.
	var show := _phase == "ajo" or _phase == "alku"
	var mp := marker()
	_ring.visible = show
	_ring.position = mp + Vector3(0, 0.06, 0)
	var j := _judge(mp)
	(_ring.material_override as StandardMaterial3D).albedo_color = Color(0.4, 1.0, 0.45) if j > 0 else (Color(1.0, 0.32, 0.28) if j < 0 else Color(1.0, 0.85, 0.2))
	var from := _hand_world() if show else Vector3.ZERO
	var d := Vector2(mp.x - from.x, mp.z - from.z).length()
	for k in _arc.size():
		var u := (k + 1.0) / (_arc.size() + 1.0)
		_arc[k].visible = show and _swing < 0.0 and not _cam_fixed  # testin lähikuvissa kaari peittäisi hahmoja
		_arc[k].position = from.lerp(mp, u) + Vector3(0, (1.0 + 0.07 * d) * 4.0 * u * (1.0 - u), 0)
	# Pakoputken huurut.
	_puff_t -= delta
	if _puff_t <= 0.0 and _phase != "loppu":
		_puff_t = 0.18 if _v > 0.1 else 0.35
		var pm := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(1.0, 1.0)
		pm.mesh = qm
		pm.material_override = _puff_mat()
		pm.position = _rig.position + Vector3(1.05, 4.15, -5.3)
		pm.scale = Vector3.ONE * 0.25
		_stage.add_child(pm)
		_puffs.append([pm, 0.0])
	for i in range(_puffs.size() - 1, -1, -1):
		var pf: Array = _puffs[i]
		pf[1] = float(pf[1]) + delta
		var pm: MeshInstance3D = pf[0]
		pm.position += Vector3(0.15, 0.7, 0.5) * delta
		pm.scale = Vector3.ONE * (0.35 + float(pf[1]) * 0.6)
		pm.transparency = clampf(0.35 + float(pf[1]) / 2.2 * 0.65, 0.0, 1.0)
		if float(pf[1]) > 2.2:
			pm.queue_free()
			_puffs.remove_at(i)
	for i in range(_pops.size() - 1, -1, -1):
		_pops[i].t = float(_pops[i].t) + delta
		if float(_pops[i].t) > 1.4:
			_pops.remove_at(i)
	if not _cam_fixed:
		_place_cam()
	_snow.global_position = _cam.global_position + (-_cam.global_basis.z) * 8.0


var _pm: StandardMaterial3D

## Pakokaasun ja huurun pehmeä pilvi: billboard-tasolla säteittäinen liukuma valkoisesta läpinäkyvään.
func _puff_mat() -> StandardMaterial3D:
	if _pm != null:
		return _pm
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new()
	gr.set_color(0, Color(0.9, 0.91, 0.93, 0.8))
	gr.set_color(1, Color(0.9, 0.91, 0.93, 0.0))
	gt.gradient = gr
	_pm = StandardMaterial3D.new()
	_pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_pm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_pm.albedo_texture = gt
	return _pm


## Ennuste tähtäimen kohdalle (renkaan väri): 1 hyvä, -1 huono, 0 neutraali.
func _judge(p: Vector3) -> int:
	var s := -p.z
	var ax := absf(p.x)
	if not _near(p, ["lapsi", "mummo", "aikuinen", "kauppias", "lehtori", "poliisi"], HEAD_R).is_empty():
		return -1
	if not _near(p, ["koira"], 1.0).is_empty() or ax < ROAD or ax > _facade_off(int(signf(p.x)), s) - 0.15:
		return -1
	match String(_pick(p)[0]):
		"kid", "gran", "fetch":
			return 1
		"teach":
			return 1 if _teacher == "" else -1
		"shop":
			return -1
	return 0


## Kuka ottaa jalkakäytävälle osuneen karkin (sama päätös pisteille ja renkaan värille): renkaan sisällä lähin, joka
## ottaa vastaan (lapsi alle kaksi, mummo ensimmäisen, lehtori). Kiitetty lehtori väistää lapsia ja mummoja: hän ottaa
## toisen (lahjonta) vain, jos kukaan muu ei ole renkaassa. Muuten kauppias, sitten lapsi poimintamatkalla (+1).
func _pick(p: Vector3) -> Array:
	var kid := _near(p, ["lapsi"], CATCH_R, func(q: Dictionary) -> bool: return int(q.got) < 2)
	var gran := _near(p, ["mummo"], CATCH_R, func(q: Dictionary) -> bool: return int(q.got) < 1)
	var teach := _near(p, ["lehtori"], CATCH_R)
	if _teacher != "" and not (kid.is_empty() and gran.is_empty()):
		teach = {}
	var best := ""
	var bd := INF
	for c: Array in [["kid", kid], ["gran", gran], ["teach", teach]]:
		var d := _dist(p, c[1])
		if d < bd:
			bd = d
			best = String(c[0])
	match best:
		"kid":
			return ["kid", kid]
		"gran":
			return ["gran", gran]
		"teach":
			return ["teach", teach]
	var shop := _near(p, ["kauppias"], CATCH_R)
	if not shop.is_empty():
		return ["shop", shop]
	var near_kid := _near(p, ["lapsi"], FETCH_R, func(q: Dictionary) -> bool: return int(q.got) < 2)
	if not near_kid.is_empty() and absf(p.x) >= BANK - 0.3:
		return ["fetch", near_kid]
	return ["", {}]


func _place_cam() -> void:
	_cam.look_at_from_position(_rig.position + _cam_off, _rig.position + _cam_look, Vector3.UP)


## Kamera lasketaan: takaa ja ylhäältä niin, että koko heittoalue (x ±MX, 0…16 m pelaajan edessä) ja pelaaja
## mahtuvat kuvaan HUD:n ja ohjerivin väliin; näistä lähin paikka (pelaaja suurin).
func _frame_cam() -> void:
	_sync_rig_only()
	var sz := Vector2(_vp.size)
	var base := _rig.position
	var pts: Array[Vector3] = []
	for a: float in [1.0, 12.0, 16.0]:
		for x: float in [-_max_x(a), _max_x(a)]:
			pts.append(Vector3(x, 0.1, base.z - a))
	pts.append(base + Vector3(0, BED_Y + 1.9, 0))
	pts.append(base + Vector3(0, BED_Y, 0.4))
	for sx: float in [-5.6, 5.6]:  # jalkakäytävät näkyvät 24 m eteen: lapset ehtii nähdä ajoissa
		pts.append(Vector3(sx, 0.1, base.z - 24.0))
	var best := INF
	# Vähintään 6,5 m korkealta: abien päiden ja ohjaamon yli näkee jalkakäytäville. Ohjaamo saa peittää ajoradan
	# keskeltä (sinne ei heitetä). Laskettu: lapsi 10 m:n päässä noin 54 px, 20 m:n päässä noin 38 px (1280 × 720).
	for chi in range(65, 150, 2):
		var ch := chi / 10.0
		for cdi in range(-20, 130, 2):
			var cd := cdi / 10.0
			for la: float in [6.0, 8.0, 10.0, 12.0, 14.0]:
				var pos := base + Vector3(-TRUCK_X, ch, cd)
				var look := base + Vector3(-TRUCK_X, 0.0, -la)
				_cam.look_at_from_position(pos, look, Vector3.UP)
				var ok := true
				for p: Vector3 in pts:
					if _cam.is_position_behind(p):
						ok = false
						break
					var sp := _cam.unproject_position(p)
					if sp.x < 24.0 or sp.x > sz.x - 24.0 or sp.y < 96.0 or sp.y > sz.y - 128.0:
						ok = false
						break
				if not ok:
					continue
				var dist := Vector2(ch, cd).length()
				if dist < best:
					best = dist
					_cam_off = pos - base
					_cam_look = look - base
	_place_cam()


func _sync_rig_only() -> void:
	_rig.position = Vector3(TRUCK_X, 0, -_s)


# --- Botti (testi) ------------------------------------------------------------------------------------------------------

## Botti tähtää lähimpään vielä karkkia haluavaan (lapsi, mummo, lehtori kerran) jalkakäytävän tai hangen kohtaan
## ajoradan puolelle, ei päähän, koiraan eikä kauppiaan rappuun.
func _bot(delta: float) -> void:
	var tq := {}
	var best := INF
	for q: Dictionary in _people:
		var need := 0
		match String(q.kind):
			"lapsi":
				need = 2
			"mummo":
				need = 1
			"lehtori":
				need = 1 if _teacher == "" else 0
		if int(q.got) + int(q.get("pend", 0)) >= need:
			continue
		var a := -float(q.pos.z) - _s
		if a < 1.0 or a > 15.0:
			continue
		if a < best:
			best = a
			tq = q
	if tq.is_empty():
		return
	var aim := Vector3.INF
	var sd := float(tq.side)
	for dx: float in [0.7, 0.5, 0.9, -0.5]:
		for dz: float in [0.0, 0.5, -0.5, 0.9, -0.9]:
			var p := Vector3(tq.pos.x - sd * dx, 0.0, tq.pos.z + dz)
			if absf(p.x) < ROAD + 0.2:
				continue
			p.y = _gy(p.x, -p.z)
			var safe := _near(p, ["lapsi", "mummo", "aikuinen", "kauppias", "lehtori", "poliisi"], HEAD_R + 0.15).is_empty() and _near(p, ["koira"], 1.2).is_empty()
			if safe and _judge(p) > 0 and Vector2(p.x - tq.pos.x, p.z - tq.pos.z).length() < CATCH_R - 0.15:
				aim = p
				break
		if aim != Vector3.INF:
			break
	if aim == Vector3.INF:
		return
	var da := -aim.z - _s
	_ma = move_toward(_ma, clampf(da, 0.0, 16.0), 7.0 * delta)
	_mx = clampf(move_toward(_mx, aim.x, 9.0 * delta), -_max_x(_ma), _max_x(_ma))
	# Heittokohta on tähtäimen paikka heiton hetkellä: tarkistetaan se eikä tavoitetta (toleranssi on suurempi kuin
	# pään marginaali, ja tähtäin voi pysähtyä sivurajaan).
	var mk := marker()
	var safe_now := _near(mk, ["lapsi", "mummo", "aikuinen", "kauppias", "lehtori", "poliisi"], HEAD_R + 0.1).is_empty() \
		and _near(mk, ["koira"], 1.1).is_empty() and _judge(mk) > 0
	if safe_now and absf(_mx - aim.x) < 0.2 and absf(_ma - da) < 0.25 and _cd <= 0.0 and _swing < 0.0:
		_swing_for = tq
		if throw():
			tq.pend = int(tq.get("pend", 0)) + 1
		else:
			_swing_for = {}


# --- Käyttöliittymä --------------------------------------------------------------------------------------------------

func _update_keys() -> void:
	if not _hud.visible:
		_keys.set_text("")
		return
	var e := Settings.cap("interact")
	match _phase:
		"alku":
			_keys.set_text("%s matkaan   %s %s tähtää" % [e, Settings.pair("left", "right"), Settings.pair("forward", "back")])
		"ajo":
			_keys.set_text("%s %s tähtää   %s heitä   %s lopeta" % [Settings.pair("left", "right"), Settings.pair("forward", "back"), e, Settings.cap("mount")])
		"loppu":
			_keys.set_text("%s jatka" % e)
		_:
			_keys.set_text("")


func _panel(r: Rect2, border := Color(1, 1, 1, 0.16), bg := Color(0.06, 0.05, 0.05, 0.86)) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(10)
	sb.border_color = border
	sb.set_border_width_all(2)
	_hud.draw_style_box(sb, r)


func _draw_hud() -> void:
	var sz := _hud.size
	var f: Font = ThemeDB.fallback_font
	var cream := Color(0.96, 0.93, 0.85)
	var gold := Color(1.0, 0.86, 0.55)
	if _phase != "loppu":
		# Reitti: Lönnrotinkadulta Raatihuoneentorille.
		var pr := Rect2(sz.x * 0.5 - 230.0, 12.0, 460.0, 50.0)
		_panel(pr)
		_hud.draw_string(f, pr.position + Vector2(14, 20), "Kauppakatu", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, gold)
		_hud.draw_string(f, pr.position + Vector2(0, 20), "Raatihuoneentorille %d m" % int(maxf(0.0, END_S - _s)), HORIZONTAL_ALIGNMENT_RIGHT, pr.size.x - 14.0, 14, cream)
		var bx := pr.position.x + 14.0
		var bw := pr.size.x - 28.0
		_hud.draw_rect(Rect2(bx, pr.position.y + 30.0, bw, 8), Color(0.22, 0.2, 0.18))
		var k := clampf((_s - START_S) / (END_S - START_S), 0.0, 1.0)
		_hud.draw_rect(Rect2(bx, pr.position.y + 30.0, bw * k, 8), gold)
		for sa: float in SLOW_AT:
			var zx := bx + bw * (sa - START_S) / (END_S - START_S)
			_hud.draw_rect(Rect2(zx - 1.5, pr.position.y + 27.0, 3, 14), Color(0.6, 0.75, 1.0))
		# Säkki ja pisteet.
		var mr := Rect2(16.0, 12.0, 250.0, 118.0)
		_panel(mr)
		var x0 := mr.position.x + 14.0
		_hud.draw_string(f, mr.position + Vector2(14, 22), "Karkkia säkissä", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, gold)
		_hud.draw_string(f, mr.position + Vector2(0, 22), "%d" % _stock, HORIZONTAL_ALIGNMENT_RIGHT, mr.size.x - 14.0, 14, cream)
		var cw := (mr.size.x - 28.0) / STOCK
		for i in STOCK:
			var c: Color = CANDY_COLS[i % CANDY_COLS.size()] if i < _stock else Color(0.25, 0.23, 0.22)
			_hud.draw_rect(Rect2(x0 + i * cw, mr.position.y + 30.0, cw - 1.0, 9), c)
		_hud.draw_string(f, Vector2(x0, mr.position.y + 62.0), "Pisteet", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, gold)
		_hud.draw_string(f, Vector2(x0, mr.position.y + 62.0), "%d / %d" % [_points, _max], HORIZONTAL_ALIGNMENT_RIGHT, mr.size.x - 28.0, 14, cream)
		_hud.draw_string(f, Vector2(x0, mr.position.y + 84.0), "Lapset", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, gold)
		_hud.draw_string(f, Vector2(x0, mr.position.y + 84.0), "%d / %d" % [_kids_got(), _kids_total()], HORIZONTAL_ALIGNMENT_RIGHT, mr.size.x - 28.0, 14, cream)
		_hud.draw_string(f, Vector2(x0, mr.position.y + 106.0), "Mummot", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, gold)
		_hud.draw_string(f, Vector2(x0, mr.position.y + 106.0), "%d / 6" % _grans_got(), HORIZONTAL_ALIGNMENT_RIGHT, mr.size.x - 28.0, 14, cream)
		# Pistepomput tapahtumapaikan yllä.
		for pp: Dictionary in _pops:
			var wp: Vector3 = pp.pos + Vector3(0, float(pp.t) * 0.9, 0)
			if _cam.is_position_behind(wp):
				continue
			var sp := _cam.unproject_position(wp)
			var col: Color = pp.col
			col.a = clampf(1.6 - float(pp.t) * 1.2, 0.0, 1.0)
			_hud.draw_string_outline(f, sp + Vector2(-60, 0), String(pp.text), HORIZONTAL_ALIGNMENT_CENTER, 120, 20, 5, Color(0, 0, 0, col.a))
			_hud.draw_string(f, sp + Vector2(-60, 0), String(pp.text), HORIZONTAL_ALIGNMENT_CENTER, 120, 20, col)
	if _narr_t > 0.0 and _narr != "" and _phase != "loppu":
		var nw := minf(sz.x - 80.0, f.get_string_size(_narr, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 44.0)
		var nr := Rect2((sz.x - nw) * 0.5, sz.y - 112.0, nw, 38.0)
		_panel(nr, gold)
		_hud.draw_string(f, nr.position + Vector2(0, 25), _narr, HORIZONTAL_ALIGNMENT_CENTER, nw, 17, cream)
	if _phase == "loppu":
		var cw2 := 640.0
		var er := Rect2((sz.x - cw2) * 0.5, sz.y * 0.24, cw2, 250.0)
		_panel(er, gold)
		_hud.draw_string(f, er.position + Vector2(0, 42), "PENKKARIT 15.2.1996", HORIZONTAL_ALIGNMENT_CENTER, cw2, 24, gold)
		var flavor := {"Kiitettävä": "Koko Kauppakatu sai karkkia, eikä kukaan saanut päähänsä. Lukulomalle!",
			"Hyvä": "Lapset hymyilevät ja lehtori nyökkää. Huomenna wanhojen tanssit.",
			"Välttävä": "Osa karkeista meni hankeen. Ensi vuonna joku muu heittää.",
			"Heikko": "Kauppakadulla puhutaan vielä pitkään karkeista, jotka osuivat päähän."}
		var rows: Array[String] = ["Arvosana: %s (%d / %d pistettä)" % [grade(), _points, _max],
			"Lapset sai karkkia: %d / %d · mummot %d / 6" % [_kids_got(), _kids_total(), _grans_got()],
			"Heittoja %d · päähän %d · ajoradalle %d · koiralle %d" % [int(_stats.heitot), int(_stats.paahan), int(_stats.ajoradalle), int(_stats.koiralle)],
			"", String(flavor[grade()])]
		for i in rows.size():
			_hud.draw_string(f, er.position + Vector2(0, 86 + i * 30.0), rows[i], HORIZONTAL_ALIGNMENT_CENTER, cw2, 18 if i == 0 else 16, cream if i < 3 else Color(0.8, 0.88, 1.0))


func _frac() -> float:
	return float(_points) / float(maxi(1, _max))


func grade() -> String:
	for g: Array in GRADES:
		if _frac() >= float(g[0]):
			return String(g[1])
	return "Heikko"


func result() -> Dictionary:
	return {"quit": false, "pisteet": _points, "max": _max, "arvosana": grade(), "heitot": int(_stats.heitot), "lapset": _kids_got(),
		"mummot": _grans_got(), "paahan": int(_stats.paahan), "ajoradalle": int(_stats.ajoradalle), "koiralle": int(_stats.koiralle),
		"ikkunaan": int(_stats.ikkunaan), "kauppiaat": int(_stats.kauppiaat), "hankeen": int(_stats.hankeen), "lehtori": _teacher,
		"jaljella": _stock, "aika": _time}


func _end(q: bool) -> void:
	if _done:
		return
	_done = true
	var r := result()
	r.quit = q
	finished.emit(r)
	queue_free()


func quit() -> void:
	_end(true)


# --- Testi ------------------------------------------------------------------------------------------------------------

func state() -> Dictionary:
	return {"phase": _phase, "s": _s, "v": _v, "stock": _stock, "points": _points, "max": _max, "narr": _narr, "grade": grade(),
		"time": _time, "kids": _kids_got(), "grans": _grans_got(), "teacher": _teacher, "stats": _stats.duplicate(), "flying": _flying.size(),
		"marker": marker(), "swing": _swing}


func targets() -> Array:
	return _people


func truck() -> Node3D:
	return _rig


func player() -> Node3D:
	return _player


func cam() -> Camera3D:
	return _cam


func set_hud(v: bool) -> void:
	_hud.visible = v


func set_cam(pos: Vector3, target: Vector3, up := Vector3.UP) -> void:
	_cam_fixed = true
	_cam.look_at_from_position(pos, target, up)


func free_cam() -> void:
	_cam_fixed = false
	_place_cam()


func set_drive(s: float, v := CRUISE) -> void:
	_s = s
	_v = v


func set_points(n: int) -> void:
	_points = n


func set_marker(x: float, a: float) -> void:
	_ma = clampf(a, 0.0, 16.0)
	_mx = clampf(x, -_max_x(_ma), _max_x(_ma))


## Testi: tähtäin kohtaan p (kadun koordinaatit) ja heitto heti.
func throw_to(p: Vector3) -> bool:
	set_marker(p.x, -p.z - _s)
	_cd = 0.0
	return throw()


func press_end() -> void:
	if _phase == "perilla":
		_phase = "loppu"
		_pt = 0.0
	elif _phase == "loppu":
		_end(false)
