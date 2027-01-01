extends Node3D
## Illalliset Karolineburgin kartanossa (#111 idea 15, main.gd _start_karolineburg): legendaarinen hetki pelattavana
## kohtauksena. Oma 3D-lavastus (CLAUDE.md malli 2): kartanon sali kynttilänvalossa 1830-luvulla, kolme pöytää (isäntä,
## piirilääkäri Lönnrot ja rouvat), tarjoilupöytä keittiön oven vieressä ja runonlaulaja uunin kupeessa.
## Pelaaja on kartanon tarjoilija: isäntä kutsuu ruokalajin pöytään (maljat, keitto, paisti, kahvi; neljä ruokalajia
## kolmeen pöytään = 12 tarjoilua, kaksi kerrallaan, kärsivällisyys 30 s). Tarjoilupöydältä otetaan oikea tarjotin (E)
## ja viedään oikean pöydän eteen (E). Tarjottimen kanssa kävellään: juoksu läikyttää. Runonlaulun aikana (kahdesti
## kesken illallisen) ei juosta ollenkaan: kolina häiritsee. Lopuksi runonlaulaja laulaa vielä kerran ja Lönnrot
## kirjoittaa. Laulun sanoja ei esitetä (vain kerronta).
## Sali ja kalusteet rakennetaan kartanosali.gd:n osista (kuori, ikkunat, ovet, kaakeliuuni, pöydät, tuolit, senkki, kattaukset) ja
## yhdistetään lopuksi (S.yhdista); ikkunoiden maisema ja kaappikello seuraavat pelin kelloa. Taso: docs/sisatilat.md.
## Kehys: +X = keittiön ja tarjoilupöydän seinä, -X = uuni ja runonlaulaja, -Z = ikkunaseinä, +Z = kameran puoli.
## Pöytien vieraat istuvat takasivulla (kasvot +Z) ja vasemmassa päädyssä (kasvot +X); etusivu on tarjoilijan.
## Keksittyä: illallisten kulku, ruokalajit, vieraat (pormestari, rovasti, apteekkari ja rouvat nimettöminä), sali ja
## sen sisustus. Lähteen mukaan kartanossa (valmistui 1836) pidettiin juhlia, joihin kaupungin johtomiehet, mm.
## piirilääkäri Elias Lönnrot, osallistuivat (yksi lähde). Isäntä on nimetön: issue nimesi isännäksi Norbladin, mutta
## lähteen mukaan Norblad asui kartanossa vasta 1886 alkaen, Lönnrotin kuoleman (1884) jälkeen.
## finished(r): {quit, pisteet, max, arvosana, tarjoiltu, myohassa, vaarin, laikkyi, kolina}.

signal finished(r: Dictionary)

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Kartano := preload("res://scripts/kartanosali.gd")
const Juomalasit := preload("res://scripts/juomalasit.gd")
const Looks := preload("res://scripts/looks.gd")
const HintBar := preload("res://scripts/hint_bar.gd")
const Ote := preload("res://scripts/ote.gd")
const Pose := preload("res://scripts/pose.gd")
const Riemu := preload("res://scripts/riemu.gd")
## Peliohjaimen poikkeukset (syote.gd): vasen tatti on portaaton.
const OHJAIN := {"analogi": true}

const HALF := Vector2(7.0, 4.6)
const WALL_H := 3.6
const PR := 0.3
const WALK := 2.3
const RUN := 4.0
const ACC := 18.0
const TABLE := Vector2(2.3, 1.0)
const TABLES := [
	{"name": "Isännän pöytä", "pos": Vector2(0.0, -2.1), "via": [Vector2(-1.05, 3.0), Vector2(-1.05, -0.95)]},
	{"name": "Lönnrotin pöytä", "pos": Vector2(-3.6, 0.9), "via": [Vector2(-3.6, 3.0)]},
	{"name": "Rouvien pöytä", "pos": Vector2(2.3, 0.9), "via": [Vector2(2.3, 3.0)]},
]
const GUESTS := [
	[{"n": "Isäntä", "f": false, "coat": Color(0.1, 0.12, 0.25), "hair": Color(0.45, 0.4, 0.36)},
		{"n": "Kartanon rouva", "f": true, "coat": Color(0.45, 0.12, 0.2), "hair": Color(0.3, 0.2, 0.12)},
		{"n": "Pormestari", "f": false, "coat": Color(0.12, 0.12, 0.13), "hair": Color(0.75, 0.74, 0.7)}],
	[{"n": "Lönnrot", "f": false, "coat": Color(0.2, 0.16, 0.12), "hair": Color(0.18, 0.13, 0.1)},
		{"n": "Rovasti", "f": false, "coat": Color(0.06, 0.06, 0.07), "hair": Color(0.8, 0.8, 0.78)},
		{"n": "Apteekkari", "f": false, "coat": Color(0.15, 0.25, 0.2), "hair": Color(0.5, 0.33, 0.15)}],
	[{"n": "Pormestarinna", "f": true, "coat": Color(0.2, 0.3, 0.5), "hair": Color(0.6, 0.58, 0.55)},
		{"n": "Apteekkarin rouva", "f": true, "coat": Color(0.5, 0.4, 0.15), "hair": Color(0.45, 0.25, 0.1)},
		{"n": "Neiti", "f": true, "coat": Color(0.75, 0.7, 0.55), "hair": Color(0.8, 0.65, 0.35)}],
]
const SEATS := [Vector2(-0.55, -0.85), Vector2(0.55, -0.85), Vector2(-1.55, 0.0)]  # pöydän suhteen; kaksi takana, yksi päädyssä
const KINDS := ["maljat", "keitto", "paisti", "kahvi"]
const KIND_NAME := {"maljat": "Maljat", "keitto": "Keitto", "paisti": "Paisti", "kahvi": "Kahvi"}
const KIND_CALL := {"maljat": "Maljat", "keitto": "Keittoa", "paisti": "Paistia", "kahvi": "Kahvia"}
const LIQUID := ["maljat", "keitto", "kahvi"]
const STATION_X := 5.6
const STATION_Z := [-1.5, -0.35, 0.8, 1.95]
const PICK_R := 1.15
const SERVE_R := 1.05
const PATIENCE := 30.0
const GAP := 4.0
const SONG_S := 20.0
const SONG_AFTER := [3, 8]      # laulu alkaa, kun näin monta tilausta on hoidettu
const END_SONG_S := 7.0
const MAX_ACTIVE := 2
const PTS_FAST := 3
const PTS_SLOW := 2
const GRADES := [[30, "Kiitettävä"], [22, "Hyvä"], [12, "Välttävä"], [0, "Heikko"]]
const AISLE := Vector2(4.7, 3.0)
const CAM_DIR := Vector3(0.0, 0.72, 0.69)
const ITEM_K := 1.35           # kannettava tarjotin hieman oikeaa isompi, jotta se näkyy ylhäältä
const PALM := 0.075

var bot := false
var auto := false              # testi: ei näppäimistöä (test_move, press)
var test_move := Vector2.ZERO
var test_run := false

var _p := Vector2(4.7, 2.2)
var _v := Vector2.ZERO
var _face := Vector2(-1, 0)
var _root: Node3D
var _c: Node3D
var _anim := ""
var _carry := ""               # kannettava laji tai ""
var _spilled := false
var _spill_acc := 0.0
var _carry_n: Node3D
var _tray_tilt := 0.0
var _orders: Array = []        # jono: {table, kind}
var _active: Array = []        # {table, kind, t, max}
var _done_n := 0               # hoidetut (tarjoiltu tai myöhästynyt)
var _gap := 2.5
var _song := 0.0
var _songs_done := 0
var _noise_acc := 0.0
var _noise_cd := 0.0
var _phase := "alku"           # alku, peli, runo, loppu
var _pt := 0.0
var _score := 0
var _stats := {"tarjoiltu": 0, "myohassa": 0, "vaarin": 0, "laikkyi": 0, "kolina": 0}
var _narr := ""
var _narr_t := 0.0
var _cam: Camera3D
var _cam_fixed := false
var _hud: Control
var _keys: Control
var _done := false
var _obst: Array[Rect2] = []
var _stove := Vector2(-6.15, -3.75)
var _guests: Array = []        # [pöytä][paikka] hahmo
const LAULAJA_ETEEN := 0.28  # laulajan paikka penkin keskeltä eteen ilman näyttöä (muuten lasketaan: _istuta_laulaja)
const KANTELE_RANNE := -0.45  # soittavan käden kallistus: ranne sormenpäitä ylempänä, kämmen irti kanteleesta (rad)
var _singer: Node3D
var _kantele: Node3D
var _table_items: Array = [[], [], []]
var _sali: Node3D              # salin kiinteät osat (kuori ja kalusteet): yhdistetään rakentamisen lopuksi (S.yhdista)
var _ikkunat: Array = []
var _flames: Array[MeshInstance3D] = []
var _lights: Array[OmniLight3D] = []
var _tehot: Array[float] = [1.7, 1.7, 1.7, 1.3, 1.0]  # kynttilävalojen teho kellon mukaan (_valaistus)
var _yleisvalo: OmniLight3D
var _env: Environment
var _bot_path: Array[Vector2] = []
var _bot_goal := ""
var _t := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("minipeli")
	_rng.seed = 1836
	_build_room()
	_build_tables()
	_build_sideboard()
	_build_singer()
	S.yhdista(_sali)
	Kartano.paivita_taivas(_ikkunat, S.kello_min(self))
	_build_player()
	_cam = Camera3D.new()
	_cam.fov = 40.0
	_cam.far = 120.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.02, 0.04)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 3.0  # valkoiset liinat ja listat eivät pala puhki kynttilöiden vieressä
	_env = env
	_valaistus(S.kello_min(self))
	_cam.environment = env
	add_child(_cam)
	_cam.make_current()
	_frame_cam()
	var layer := CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.draw.connect(_draw_hud)
	layer.add_child(_hud)
	_keys = HintBar.new()
	_keys.compact = true
	_keys.centered = true
	layer.add_child(_keys)
	for c in 4:
		var ts := [0, 1, 2]
		for i in range(2, 0, -1):
			var j := _rng.randi_range(0, i)
			var tmp: int = ts[i]
			ts[i] = ts[j]
			ts[j] = tmp
		for t: int in ts:
			_orders.append({"table": t, "kind": KINDS[c]})
	_say("Karolineburg, 1830-luku. Olet kartanon tarjoilija: vie isännän kutsuma ruokalaji oikeaan pöytään.", 6.0)
	_sync(0.0)


# --- Sali -------------------------------------------------------------------------------------------------------------

func _box(size: Vector3, pos: Vector3, col: Color, shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := B.mesh(self, B.boxm(size), pos, col, rot)
	m.cast_shadow = shadow
	return m


func _build_room() -> void:
	var hx := HALF.x
	var hz := HALF.y
	var only := GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_sali = Node3D.new()
	_sali.name = "Sali"
	add_child(_sali)
	# Kuori (kartanosali.gd): lankkulattia, liimamaalatut seinät boordeineen, peilipaneeli ja listat. Takaseinässä kolme ikkuna-aukkoa,
	# oikealla takana keittiön oviaukko; vasemman seinän pariovelle vain listojen katko (aukon korkeus 0).
	var iw := 1.42
	var iy := 0.98
	var ih := 2.16
	var taka: Array = []
	for k in 3:
		var x := -4.4 + k * 4.4
		taka.append([x + hx - iw / 2.0, x + hx + iw / 2.0, iy, iy + ih])
	Kartano.kuori(_sali, HALF, WALL_H, {"taka": taka, "oikea": [[-3.5 + hz - 0.525, -3.5 + hz + 0.525, 0.0, 2.1]], "vasen": [[2.7 + hz - 0.75, 2.7 + hz + 0.75, 0.0, 0.0]]})
	# Etuseinä ja katto vain varjoina (kamera katsoo niiden läpi).
	_box(Vector3(hx * 2.0 + 0.9, 0.2, hz * 2.0 + 0.9), Vector3(0, WALL_H + 0.1, 0), Color.BLACK, only)
	_box(Vector3(hx * 2.0 + 0.9, WALL_H, 0.2), Vector3(0, WALL_H / 2.0, hz + 0.1), Color.BLACK, only)
	S.aseta(_sali, Kartano.matto(Vector2(5.2, 3.1)), Vector3(-0.6, 0, -0.5))
	# Ikkunat takaseinällä: korkeat kuusiruutuiset syvissä smyygeissä, musliiniverhot ja kappa. Maisema seuraa pelin kelloa.
	for k in 3:
		var x := -4.4 + k * 4.4
		var ik := Kartano.ikkuna(iw, ih, x)
		S.aseta(_sali, ik, Vector3(x, iy, -hz))
		_ikkunat.append(ik)
		S.aseta(_sali, Kartano.verhot(iw, ih), Vector3(x, iy, -hz))
	# Muotokuvat ikkunoiden välissä kullatuissa kehyksissä, lampetit molemmin puolin.
	for k in 2:
		var x := -2.2 + k * 4.4
		S.aseta(_sali, Kartano.muotokuva(Vector2(0.74, 0.99), 2.0 if k == 0 else 7.0), Vector3(x, 2.25, -hz))
		_sconce(Vector3(x - 0.75, 1.9, -hz), Vector3(0, 0, 1))
		_sconce(Vector3(x + 0.75, 1.9, -hz), Vector3(0, 0, 1))
	# Keittiön ovi oikealla seinällä takana: lehti auki käytävään, perällä lieden kajo.
	S.aseta(_sali, Kartano.keittionovi(1.05, 2.1), Vector3(hx, 0, -3.5), Vector3(-1, 0, 0))
	# Oikea seinä senkin yllä: maisemamaalaus ja lampetit, etuosassa empirepeili.
	S.aseta(_sali, Kartano.muotokuva(Vector2(1.3, 0.8), 3.0, 1), Vector3(hx, 2.0, 0.2), Vector3(-1, 0, 0))
	for z: float in [-1.25, 1.65]:
		_sconce(Vector3(hx, 1.9, z), Vector3(-1, 0, 0))
	S.aseta(_sali, Kartano.peili(Vector2(0.62, 1.05)), Vector3(hx, 1.75, 3.65), Vector3(-1, 0, 0))
	# Vasen seinä: suljettu pariovi eteiseen, varjokuvat ja kaappikello penkin päässä (penkin esteen sisällä).
	S.aseta(_sali, Kartano.pariovi(1.5, 2.3), Vector3(-hx, 0, 2.7), Vector3(1, 0, 0))
	S.aseta(_sali, Kartano.siluetti(1.0, false), Vector3(-hx, 1.82, 1.0), Vector3(1, 0, 0))
	S.aseta(_sali, Kartano.siluetti(-1.0, true), Vector3(-hx, 1.82, 1.36), Vector3(1, 0, 0))
	S.aseta(_sali, Kartano.kaappikello(S.kello_min(self)), Vector3(-hx, 0, -0.62), Vector3(1, 0, 0))
	# Kaakeliuuni takavasemmassa nurkassa: pyöreä valkoinen pylväsuuni, messinkiluukut huoneeseen päin.
	S.aseta(_sali, Kartano.kaakeliuuni(0.56), Vector3(_stove.x, 0, _stove.y), Vector3(1, 0, 1))
	# Yleisvalo: kynttilöiden lisäksi pehmeä täyttövalo ylhäältä, jotta hahmot erottuvat.
	var fill := OmniLight3D.new()
	fill.position = Vector3(0, 3.3, 1.5)
	fill.omni_range = 16.0
	fill.light_specular = 0.0  # ei kiiltoläikkää lakattuun lattiaan
	add_child(fill)
	_yleisvalo = fill
	_obst.append(Rect2(-hx, -2.05, 1.45, 1.75))  # runonlaulajan penkki
	_obst.append(Rect2(STATION_X + 0.45, -2.4, 1.2, 5.1))  # tarjoilupöytä


## Seinälampetti kohtaan at seinän pinnassa (etu = suunta huoneeseen): messinkikilpi, varsi, kynttilä ja liekki.
func _sconce(at: Vector3, etu: Vector3) -> void:
	var l := Kartano.lampetti()
	S.aseta(_sali, l, at, etu)
	_candle(l, l.get_meta("kynttila"), 0.14)


## Kynttilä kohtaan at (vanhemman kehyksessä). Liekki jää yhdistämisen ulkopuolelle (meta "liikkuu"): peli lepattaa sitä.
## Salin valo pelin kellon mukaan: päivällä ikkunoista tulee vaaleaa yleisvaloa, illalla ja yöllä valaisevat vain kynttilät (lämmin
## hämärä, jossa pöydät ovat valon keskellä). Päivän osuus samasta auringon korkeudesta kuin ikkunoiden maisema (Kartano.paivita_taivas).
func _valaistus(kello_min: float) -> void:
	var paiva := clampf((26.0 + 30.0 * cos((kello_min - 13.5 * 60.0) / 1440.0 * TAU)) / 20.0, 0.0, 1.0)
	_env.ambient_light_color = Color(1.0, 0.74, 0.5).lerp(Color(0.98, 0.93, 0.84), paiva)
	_env.ambient_light_energy = lerpf(0.3, 0.55, paiva)
	_yleisvalo.light_color = Color(1.0, 0.76, 0.5).lerp(Color(1.0, 0.94, 0.84), paiva)
	_yleisvalo.light_energy = lerpf(0.25, 0.5, paiva)
	for i in _tehot.size():
		_tehot[i] = [1.7, 1.7, 1.7, 1.3, 1.0][i] * lerpf(1.0, 0.7, paiva)


func _candle(parent: Node3D, at: Vector3, h: float) -> void:
	var k := Kartano.kynttila(h)
	k.position = at
	parent.add_child(k)
	_flames.append(k.get_meta("liekki"))


func _chair(at: Vector2, face: Vector2) -> void:
	var n := Kartano.tuoli()  # etupuoli -Z kuten istujalla, selkänoja +Z
	# at on istujan juuri (istumapaikka, ennallaan): tuolin keskikohta on sen takana, jotta lantio on istuimella eikä selkänojan läpi.
	n.position = Vector3(at.x, 0, at.y) - Vector3(face.x, 0, face.y) * Kartano.ISTUJA_Z
	n.rotation.y = B.yaw_to(Vector3(face.x, 0, face.y))
	_sali.add_child(n)


func _guest_look(g: Dictionary) -> Dictionary:
	var skin := Color(1.0, 0.86, 0.76)
	var look := {"model": "female" if bool(g.f) else "male", "shirt": g.coat, "pants": g.coat if bool(g.f) else Color(0.75, 0.72, 0.62),
		"shoes": Color(0.08, 0.07, 0.06), "hair_color": g.hair, "hair": "Hair_Buns" if bool(g.f) else "Hair_SimpleParted", "stripes": false,
		"mpfb_shirt": "long", "mpfb_pants": "long", "skin": skin}
	if String(g.n) == "Lönnrot":
		look["kuka"] = "lonnrot"  # nimetty vieras saa kasvot (ilmeet.gd)
	return look


## Aikakauden asusteet hahmon rintakehän luuhun (hahmon kehys: -Z eteen): herroilla korkea valkoinen kaulus ja
## kaulaliina rusetilla, valkoinen paidanrinta ja takin tummat käänteet; rouvilla leveä valkoinen pitsikaulus
## (pelerine) ja rintaneula.
func _dress(c: Node3D, g: Dictionary) -> void:
	var n := Node3D.new()
	var white := Color(0.97, 0.97, 0.95)
	if bool(g.f):
		var col := B.mesh(n, B.sphere(0.2, 16), Vector3(0, 0.0, 0.01), white)
		col.scale = Vector3(1.08, 0.2, 0.8)
		B.mesh(n, B.sphere(0.205, 16), Vector3(0, -0.012, 0.01), Color(0.88, 0.87, 0.82)).scale = Vector3(1.08, 0.14, 0.8)
		B.mesh(n, B.sphere(0.018, 8), Vector3(0, 0.0, -0.155), Color(0.8, 0.65, 0.2))
		c.attach("spine_03", n, Vector3(0, 0.2, 0.0))
	else:
		var coat: Color = g.coat
		B.mesh(n, B.boxm(Vector3(0.075, 0.2, 0.02)), Vector3(0, -0.11, -0.012), white)  # paidanrinta
		for sx: float in [-1.0, 1.0]:  # takin käänteet vinosti paidanrinnan reunoilla
			B.mesh(n, B.boxm(Vector3(0.05, 0.22, 0.022)), Vector3(sx * 0.058, -0.1, -0.016), coat.darkened(0.25), Vector3(0, 0, sx * 14.0))
		B.mesh(n, B.cyl(0.062, 0.066, 0.05, 14), Vector3(0, 0.035, 0.035), white)  # korkea kaulus
		B.mesh(n, B.boxm(Vector3(0.12, 0.04, 0.03)), Vector3(0, 0.005, -0.02), white)  # rusetti
		B.mesh(n, B.boxm(Vector3(0.035, 0.05, 0.034)), Vector3(0, 0.005, -0.022), Color(0.88, 0.88, 0.85))
		c.attach("spine_03", n, Vector3(0, 0.2, -0.105))


## Istuvan rouvan pitkä hame umpinaisista paloista istujan kehyksessä (-Z eteen): helma sylin yli ja kellona
## lattiaan niin, että sääret ja jalkaterät jäävät sen sisään. Hame on pehmeää kangasta: se laskeutuu tuolin istuimen
## etureunan ja etujalkojen yli (sisäkkäisyys tarkoituksella, meta "pehmea").
func _seated_skirt(holder: Node3D, col: Color) -> void:
	var lap := B.mesh(holder, B.sphere(0.5, 18), Vector3(0, 0.55, -0.2), col)
	lap.scale = Vector3(0.58, 0.21, 0.74)
	lap.set_meta("pehmea", true)
	var fall := B.mesh(holder, B.cyl(0.26, 0.36, 0.55, 20), Vector3(0, 0.275, -0.24), col.darkened(0.05))
	fall.scale = Vector3(1.0, 1.0, 1.1)
	fall.set_meta("pehmea", true)
	var band := B.mesh(holder, B.cyl(0.365, 0.365, 0.035, 20), Vector3(0, 0.02, -0.24), col.darkened(0.28))  # helman nauha
	band.scale = Vector3(1.0, 1.0, 1.1)
	band.set_meta("pehmea", true)


func _build_tables() -> void:
	# Pöydän keskelle jäävät tavarat pöydittäin [rakentaja, x, z]: takasivun kattausten välissä, tarjottimien paikkojen (etureuna) takana.
	var keski := [[[Kartano.hedelmamalja, -0.02, -0.27], [Kartano.karahvi, 0.24, -0.12], [Kartano.suola_astia, -0.24, -0.1]],
		[[Kartano.karahvi, 0.1, -0.3], [Kartano.suola_astia, 0.26, -0.1]],
		[[Kartano.leipakori, -0.03, -0.27], [Kartano.karahvi, 0.25, -0.1]]]
	for ti in TABLES.size():
		var tp: Vector2 = TABLES[ti].pos
		var t := Kartano.poyta(TABLE)  # liinan pinta 0,773, helma pehmeä
		t.position = Vector3(tp.x, 0, tp.y)
		_sali.add_child(t)
		# Kynttelikkö pöydän takareunalla (ei tarjoilupaikan edessä): jalka, kolme haaraa ja kynttilät.
		var cz := -0.3
		var ky := Kartano.kynttelikko()
		ky.position = Vector3(0.9, 0.773, cz)
		t.add_child(ky)
		for at: Vector3 in ky.get_meta("kynttilat"):
			_candle(ky, at, 0.13)
		for a: Array in keski[ti]:
			var esine: Node3D = (a[0] as Callable).call()
			esine.position = Vector3(a[1], 0.773, a[2])
			t.add_child(esine)
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(0.9, 1.45, cz + 0.1)
		lamp.omni_range = 6.5
		lamp.omni_attenuation = 1.1
		lamp.light_energy = 1.7
		lamp.light_color = Color(1.0, 0.78, 0.45)
		lamp.shadow_enabled = true
		t.add_child(lamp)
		_lights.append(lamp)
		# Vieraat tuoleillaan ja kattaukset heidän edessään.
		var row: Array = []
		for si in SEATS.size():
			var sp: Vector2 = SEATS[si]
			var face := Vector2(0, 1) if si < 2 else Vector2(1, 0)
			_chair(tp + sp, face)
			var g: Dictionary = GUESTS[ti][si]
			var holder := Node3D.new()
			holder.position = Vector3(tp.x + sp.x, 0.03, tp.y + sp.y)
			holder.rotation.y = B.yaw_to(Vector3(face.x, 0, face.y))
			add_child(holder)
			var c: Node3D = Looks.make(holder, _guest_look(g))
			c.play("Sitting_Talking" if (ti + si) % 2 == 0 else "Sitting_Idle", 0.0)
			_dress(c, g)
			if bool(g.f):
				_seated_skirt(holder, g.coat)
			row.append(c)
			# Kattaus: sinireunainen lautanen ja lautasliina, haarukka, veitsi ja lasi. Päädyn kattaus on hieman takasivun puolella ja sen
			# lasi lautasen takana: pöydän etureuna jää tarjottimille.
			var pp := sp + face * 0.52 + (Vector2(0, -0.08) if si == 2 else Vector2.ZERO)
			S.aseta(t, Kartano.kattaus(Vector2(0.0, -0.18) if si == 2 else Vector2(0.15, -0.17)), Vector3(pp.x, 0.773, pp.y), Vector3(-face.x, 0, -face.y))
		_guests.append(row)
		_obst.append(Rect2(tp.x - 1.95, tp.y - 1.25, 3.1, 1.75))
	# Lönnrotin muistivihko, mustepullo ja sulkakynä hänen lautasensa takana.
	var lp: Vector2 = TABLES[1].pos
	var vihko := Kartano.muistivihko()
	vihko.position = Vector3(lp.x - 0.42, 0.773, lp.y - 0.09)
	vihko.rotation.y = deg_to_rad(10.0)
	_sali.add_child(vihko)


## Tarjoiltava laji tarjottimellaan (origo tarjottimen pohjan keskellä): hopeatarjotin, posliini, kupari ja ruoka omilla pinnoillaan.
func _item(kind: String) -> Node3D:
	var n := Node3D.new()
	var hopea := Kartano.hopea()
	S.osa(n, B.cyl(0.2, 0.19, 0.014, 20), Vector3(0, 0.007, 0), hopea).scale = Vector3(1.25, 1.0, 0.85)
	S.osa(n, B.cyl(0.205, 0.205, 0.008, 20), Vector3(0, 0.018, 0), K.emali(Color(0.66, 0.66, 0.7))).scale = Vector3(1.25, 1.0, 0.85)
	match kind:
		"maljat":
			for k in 3:
				var gx := (k - 1) * 0.13
				var gz := 0.04 if k == 1 else -0.03
				var malja := Juomalasit.tee("viinilasi", {"juoma": "punaviini"})
				malja.position = Vector3(gx, 0.022, gz)
				malja.scale = Vector3.ONE * 0.84
				n.add_child(malja)
		"keitto":
			var pos := K.emali(Color(0.95, 0.95, 0.96))
			S.osa(n, B.cyl(0.07, 0.085, 0.03, 14), Vector3(0, 0.035, 0), pos)
			S.osa(n, B.sphere(0.13, 16), Vector3(0, 0.12, 0), pos).scale = Vector3(1.15, 0.72, 0.9)
			S.osa(n, B.cyl(0.135, 0.135, 0.012, 16), Vector3(0, 0.15, 0), K.emali(Color(0.13, 0.22, 0.5))).scale = Vector3(1.15, 1.0, 0.9)
			S.osa(n, B.sphere(0.105, 14), Vector3(0, 0.17, 0), pos).scale = Vector3(1.1, 0.5, 0.88)
			S.osa(n, B.sphere(0.02, 8), Vector3(0, 0.235, 0), Kartano.messinki())
			for sx: float in [-1.0, 1.0]:
				S.laatikko(n, Vector3(0.05, 0.02, 0.03), Vector3(sx * 0.16, 0.13, 0), pos)
		"paisti":
			S.osa(n, B.sphere(0.12, 14), Vector3(-0.02, 0.075, 0), K.emali(Color(0.42, 0.2, 0.09))).scale = Vector3(1.3, 0.62, 0.85)
			S.osa(n, B.sphere(0.1, 12), Vector3(-0.02, 0.1, 0), K.emali(Color(0.54, 0.28, 0.13))).scale = Vector3(1.2, 0.45, 0.7)
			for k in 3:  # leikatut viipaleet
				S.osa(n, B.cyl(0.055, 0.055, 0.012, 12), Vector3(0.15 + k * 0.018, 0.045, 0.0), B.mat(Color(0.7, 0.42, 0.32)), Vector3(0, 0, 70)).scale = Vector3(1, 1, 0.8)
			for k in 5:
				S.osa(n, B.sphere(0.022, 8), Vector3(-0.15 + k * 0.07, 0.04, 0.12), B.mat(Color(0.85, 0.5, 0.12) if k % 2 == 0 else Color(0.3, 0.5, 0.2)))
				S.osa(n, B.sphere(0.02, 8), Vector3(-0.14 + k * 0.07, 0.04, -0.12), B.mat(Color(0.9, 0.82, 0.5)))
		"kahvi":
			var kupari := K.emali(Color(0.7, 0.38, 0.18))
			var puu := B.mat(Color(0.2, 0.15, 0.1))
			S.osa(n, B.cyl(0.05, 0.075, 0.16, 14), Vector3(-0.1, 0.1, 0), kupari)
			S.osa(n, B.cyl(0.02, 0.052, 0.03, 14), Vector3(-0.1, 0.195, 0), K.emali(Color(0.76, 0.45, 0.24)))
			S.osa(n, B.sphere(0.012, 8), Vector3(-0.1, 0.22, 0), puu)
			K.putki(n, Vector3(-0.045, 0.1, 0), Vector3(0.0, 0.17, 0), 0.012, kupari)
			K.putkiketju(n, [Vector3(-0.16, 0.15, 0), Vector3(-0.2, 0.1, 0), Vector3(-0.16, 0.06, 0)], 0.008, puu)
			var pos := K.emali(Color(0.95, 0.95, 0.96))
			for k in 3:
				var cx := 0.06 + (k % 2) * 0.11
				var cz := -0.07 + (k / 2) * 0.13 + (0.0 if k < 2 else -0.06)
				S.osa(n, B.cyl(0.045, 0.045, 0.006, 10), Vector3(cx, 0.024, cz), pos)
				S.osa(n, B.cyl(0.03, 0.022, 0.04, 10), Vector3(cx, 0.047, cz), pos)
				S.osa(n, B.cyl(0.026, 0.026, 0.004, 10), Vector3(cx, 0.066, cz), B.mat(Color(0.22, 0.12, 0.06)))
	return n


func _build_sideboard() -> void:
	var x := STATION_X + 0.95
	# Senkki (pituus Z, ovet saliin päin): liinan pinta 0,89. Paikallinen +X = salin +Z.
	var se := Kartano.senkki(4.9, 0.7)
	S.aseta(_sali, se, Vector3(x, 0, 0.2), Vector3(-1, 0, 0))
	for k in KINDS.size():
		var it := _item(KINDS[k])
		it.position = Vector3(x - 0.02, 0.89, STATION_Z[k])
		it.scale = Vector3.ONE * 1.15
		_sali.add_child(it)
	# Tarjottimien väleissä seinän puolella: lautaspinot, viinipullot ja karahvi.
	for a: Array in [[Kartano.lautaspino.bind(8), -0.93, 0.1], [Kartano.pullo, 0.14, 0.2], [Kartano.pullo, 0.3, 0.14], [Kartano.karahvi, 1.3, 0.16], [Kartano.lautaspino.bind(4), 1.5, 0.02]]:
		var esine: Node3D = (a[0] as Callable).call()
		esine.position = Vector3(x + float(a[2]), 0.89, a[1])
		_sali.add_child(esine)
	for z: float in [-2.05, 2.5]:  # kynttilät tarjoilupöydän päissä
		var jalka := Kartano.kynttilanjalka()
		jalka.position = Vector3(x, 0.89, z)
		_sali.add_child(jalka)
		_candle(jalka, jalka.get_meta("kynttila") - Vector3(0, 0.006, 0), 0.2)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(x - 0.5, 1.7, 0.2)
	lamp.omni_range = 5.5
	lamp.light_energy = 1.3
	lamp.light_color = Color(1.0, 0.8, 0.5)
	add_child(lamp)
	_lights.append(lamp)


## Runonlaulaja penkillä uunin kupeessa: harmaa sarkatakki, huopahattu ja viisikielinen kantele sylissä.
func _build_singer() -> void:
	var bp := Vector3(-HALF.x + 0.62, 0, -1.2)
	# Penkki: istuinlauta 0,42 x 0,06 x 1,5 korkeudella 0,43 (testi mittaa laulajan lautaa vasten). Päässä haarikka.
	S.aseta(_sali, Kartano.penkki(1.5, 0.42, 0.43), bp)
	S.aseta(_sali, Kartano.haarikka(), bp + Vector3(-0.04, 0.46, 0.6), Vector3(0.6, 0, 1))
	var holder := Node3D.new()
	holder.position = bp + Vector3(LAULAJA_ETEEN, 0.02, 0)
	holder.rotation.y = B.yaw_to(Vector3(1, 0, 0))
	add_child(holder)
	_singer = Looks.make(holder, {"model": "male", "shirt": Color(0.45, 0.44, 0.42), "pants": Color(0.38, 0.36, 0.33), "shoes": Color(0.3, 0.2, 0.12),
		"old": true, "hair_color": Color(0.85, 0.85, 0.82), "hair": "Hair_SimpleParted", "stripes": false, "mpfb_shirt": "long", "mpfb_pants": "long", "height": 1.7})
	_singer.play("Sitting_Idle", 0.0)
	Looks.add_felt_hat(_singer, Color(0.25, 0.22, 0.2))
	# Kantele sylissä (hahmon kehys: -Z eteen, +X oikealle): kapea puolisuunnikas, viisi kieltä ja virityspuikot.
	_kantele = Node3D.new()
	_singer.add_child(_kantele)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := Vector3(-0.36, 0, -0.05)
	var b := Vector3(-0.36, 0, 0.05)
	var c := Vector3(0.36, 0, 0.12)
	var d := Vector3(0.36, 0, -0.1)
	for y: float in [0.0, 0.035]:
		for tri: Array in [[a, b, c], [a, c, d]]:
			var order: Array = tri if y > 0.0 else [tri[0], tri[2], tri[1]]
			for v: Vector3 in order:
				st.add_vertex(v + Vector3(0, y, 0))
	var ring: Array = [a, b, c, d]
	for i in 4:
		var p0: Vector3 = ring[i]
		var p1: Vector3 = ring[(i + 1) % 4]
		var up := Vector3(0, 0.035, 0)
		for v: Vector3 in [p0, p0 + up, p1 + up, p0, p1 + up, p1]:
			st.add_vertex(v)
	st.generate_normals()
	var body := MeshInstance3D.new()
	body.mesh = st.commit()
	var km := B.mat(Color(0.7, 0.52, 0.28))
	km.cull_mode = BaseMaterial3D.CULL_DISABLED
	body.material_override = km
	_kantele.add_child(body)
	for k in 5:
		var t := k / 4.0
		B.tube(_kantele, Vector3(-0.33, 0.042, lerpf(-0.035, 0.035, t)), Vector3(0.33, 0.042, lerpf(-0.08, 0.1, t)), 0.0025, Color(0.85, 0.8, 0.6))
		B.mesh(_kantele, B.cyl(0.006, 0.006, 0.03, 6), Vector3(0.33, 0.05, lerpf(-0.08, 0.1, t)), Color(0.2, 0.15, 0.1))
	_istuta_laulaja(bp)
	var lamp := OmniLight3D.new()
	lamp.position = bp + Vector3(0.9, 1.6, 0.3)
	lamp.omni_range = 4.5
	lamp.light_energy = 1.0
	lamp.light_color = Color(1.0, 0.72, 0.4)
	add_child(lamp)
	_lights.append(lamp)
	_sconce(Vector3(-HALF.x, 1.9, 0.4), Vector3(1, 0, 0))


## Laulaja penkille ja kantele reisille paistetusta vartalosta laskien (hahmon avaruus: -Z eteen). Istuvan lantio on
## animaatiossa hahmon keskikohdan takana, joten penkin etureuna sovitetaan pohkeiden taakse. Ilman näyttöä (headless)
## verkkoa ei ole: penkkikohta ja kanteleen paikka jäävät vakioihin.
func _istuta_laulaja(bp: Vector3) -> void:
	_kantele.position = Vector3(0.0, 0.64, 0.0)
	_kantele.rotation.x = -deg_to_rad(9.0)
	_singer.refresh_pose()
	var saaret := Pose.limb_points(_singer, _singer, ["calf_l", "calf_r"])
	var reidet := Pose.limb_points(_singer, _singer, ["thigh_l", "thigh_r"])
	var vatsa := Pose.limb_points(_singer, _singer, ["pelvis", "spine_01", "spine_02", "spine_03"])
	if saaret.is_empty() or reidet.is_empty() or vatsa.is_empty():
		return
	var takana := -INF
	for q in saaret:
		if q.y < 0.46 and q.y > 0.2:
			takana = maxf(takana, q.z)
	var holder: Node3D = _singer.get_parent()
	holder.position.x = bp.x + 0.21 + takana + 0.015
	# Kanteleen takareuna vatsan eteen ja pohja reisien pinnalle: reisien kaltevuus polvia kohti, korkeus korkeimmasta kohdasta.
	var edessa := INF
	for q in vatsa:
		if q.y > 0.63 and q.y < 0.76:
			edessa = minf(edessa, q.z)
	var z := edessa - 0.015 - 0.085
	var lonkka: Vector3 = (_singer.bone_position("thigh_l") + _singer.bone_position("thigh_r")) / 2.0
	var polvi: Vector3 = (_singer.bone_position("calf_l") + _singer.bone_position("calf_r")) / 2.0
	var a := -atan2(lonkka.y - polvi.y, absf(lonkka.z - polvi.z))
	var y := -INF
	for q in reidet:
		if absf(q.z - z) < 0.11 and q.y > polvi.y:
			y = maxf(y, q.y + tan(a) * (q.z - z))
	_kantele.position = Vector3(0.0, y + 0.002, z)
	_kantele.rotation.x = a


func _build_player() -> void:
	_root = Node3D.new()
	add_child(_root)
	var skin := Color(1.0, 0.86, 0.76)
	# Pelaaja omana itsenään (tukka ja vartalo Looks.PLAYER) kartanon palvelijan asussa: valkoinen paita, tumma liivi
	# ja housut sekä valkoinen esiliina.
	_c = Looks.make(_root, {"model": "male", "shirt": Color(0.95, 0.94, 0.9), "pants": Color(0.12, 0.11, 0.1), "shoes": Color(0.08, 0.07, 0.06),
		"hair": Looks.PLAYER.hair, "hair_color": Looks.PLAYER_HAIR, "height": Looks.PLAYER.height, "belly": Looks.PLAYER.belly, "sag": Looks.PLAYER.sag,
		"bulk": Looks.PLAYER.bulk, "shoulders": Looks.PLAYER.shoulders, "stripes": false, "mpfb_shirt": "long", "mpfb_pants": "long", "skin": skin}.merged(Looks.PLAYER_PARTA))
	var apron := Node3D.new()
	B.mesh(apron, B.boxm(Vector3(0.36, 0.5, 0.02)), Vector3(0, -0.22, 0), Color(0.97, 0.97, 0.95))
	B.mesh(apron, B.boxm(Vector3(0.4, 0.04, 0.03)), Vector3(0, 0.03, 0), Color(0.9, 0.9, 0.88))
	_c.attach("pelvis", apron, Vector3(0, 0.08, -0.17))
	var mark := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.42
	tm.outer_radius = 0.48
	mark.mesh = tm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.4, 1.0, 0.5, 0.85)
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mark.material_override = mm
	mark.scale = Vector3(1, 0.05, 1)
	mark.position = Vector3(0, 0.025, 0)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(mark)


# --- Kulku ------------------------------------------------------------------------------------------------------------

func _say(t: String, secs := 3.0) -> void:
	_narr = t
	_narr_t = secs


func _process(delta: float) -> void:
	if _done:
		return
	tick(delta)


func tick(delta: float) -> void:
	_t += delta
	_pt += delta
	_narr_t -= delta
	if not bot and not auto and Lopetus.pyydetty(_phase != "loppu"):
		_end(_phase != "loppu")
		return
	match _phase:
		"alku":
			if _pt > 2.0:
				_phase = "peli"
				_pt = 0.0
		"peli":
			_orders_step(delta)
			_move(delta)
			if _done_n >= 12 and _active.is_empty():
				_phase = "runo"
				_pt = 0.0
				_song = END_SONG_S
				_drop_carry()
				_say("Pöydät on katettu. Runonlaulaja aloittaa vielä yhden runon, ja Lönnrot kastaa sulkakynänsä.", END_SONG_S)
				Sfx.palaute("onnistuminen")
		"runo":
			_song = maxf(0.0, _song - delta)
			_v = _v.move_toward(Vector2.ZERO, ACC * delta)
			if _pt > END_SONG_S or (_pt > 1.0 and not auto and not bot and Input.is_action_just_pressed("interact")):
				_phase = "loppu"
				_pt = 0.0
				_song = 0.0
				_taputukset(4.0 if _score >= int(GRADES[1][0]) else 2.4)
				Sfx.palaute("voitto" if _score >= int(GRADES[1][0]) else "onnistuminen")
		"loppu":
			if (bot and _pt > 0.8) or (not bot and not auto and _pt > 1.0 and Input.is_action_just_pressed("interact")):
				_end(false)
				return
	_sync(delta)
	_update_keys()
	_hud.queue_redraw()


func singing() -> bool:
	return _song > 0.0


func _orders_step(delta: float) -> void:
	if _song > 0.0:
		_song = maxf(0.0, _song - delta)
		if _song == 0.0:
			_say("Runo päättyi. Vieraat taputtavat.", 2.5)
			_taputukset(2.4)
	_gap -= delta
	if _gap <= 0.0 and _active.size() < MAX_ACTIVE and not _orders.is_empty():
		var o: Dictionary = _orders.pop_front()
		o["t"] = PATIENCE
		o["max"] = PATIENCE
		_active.append(o)
		_gap = GAP
		_say("Isäntä: \"%s %s!\"" % [KIND_CALL[o.kind], _allative(int(o.table))], 3.5)
		Sfx.play("bell", -10.0, 1.4)
	for o: Dictionary in _active.duplicate():
		o.t = float(o.t) - delta * (0.6 if _song > 0.0 else 1.0)  # laulun aikana vieraat kuuntelevat eivätkä hoputa
		if float(o.t) <= 0.0:
			_active.erase(o)
			_resolve()
			_stats.myohassa += 1
			_say("%s jäi ilman: %s ei ehtinyt." % [TABLES[int(o.table)].name, String(KIND_NAME[o.kind]).to_lower()], 3.0)
			Sfx.palaute("virhe")


## Vieraat taputtavat runolle paikoiltaan (kartanon väki ei tuuleta).
func _taputukset(secs: float) -> void:
	var vaki: Array = []
	for row: Array in _guests:
		vaki.append_array(row)
	Riemu.juhli(self, vaki, 2, secs, false)
	Sfx.play("aplodit", -4.0)


func _allative(t: int) -> String:
	return ["minun pöytääni", "tohtori Lönnrotin pöytään", "rouvien pöytään"][t]


## Tilaus hoidettu (tarjoiltu tai myöhässä): laulut alkavat tiettyjen määrien jälkeen.
func _resolve() -> void:
	_done_n += 1
	if _songs_done < SONG_AFTER.size() and _done_n >= int(SONG_AFTER[_songs_done]):
		_songs_done += 1
		_song = SONG_S
		_noise_acc = 0.0
		_say("Runonlaulaja aloittaa. Liiku hiljaa: älä juokse runon aikana.", 4.5)
		Sfx.play("alert", -12.0, 0.7)


func _move(delta: float) -> void:
	var want := Vector2.ZERO
	var run := false
	if bot:
		var bm: Array = _bot()
		want = bm[0]
		run = bm[1]
	else:
		var d := test_move
		run = test_run
		if not auto:
			d = Vector2(Input.get_action_strength("right") - Input.get_action_strength("left"), Input.get_action_strength("back") - Input.get_action_strength("forward"))
			run = Input.is_action_pressed("sprint")
			if Input.is_action_just_pressed("interact"):
				press("interact")
		want = d.limit_length(1.0)
	var sp := RUN if run else WALK
	_v = _v.move_toward(want * sp, ACC * delta)
	_p += _v * delta
	_collide()
	if _v.length() > 0.4:
		_face = _face.lerp(_v.normalized(), minf(1.0, 12.0 * delta)).normalized()
	var running := _v.length() > WALK + 0.5
	# Juoksu tarjottimen kanssa läikyttää.
	if _carry != "" and running and not _spilled:
		_spill_acc += delta
		if _spill_acc > 0.7:
			_spilled = true
			_stats.laikkyi += 1
			_say("Läikkyi! Tarjottimen kanssa kävellään." if _carry in LIQUID else "Paisti liukui vadin reunalle! Tarjottimen kanssa kävellään.", 3.0)
			Sfx.play("water" if _carry in LIQUID else "kilahdus", -2.0)
	elif not running:
		_spill_acc = maxf(0.0, _spill_acc - delta)
	_tray_tilt = lerpf(_tray_tilt, clampf(_spill_acc / 0.7, 0.0, 1.0) if not _spilled else 0.35, minf(1.0, 8.0 * delta))
	# Juoksu laulun aikana kolisee.
	_noise_cd = maxf(0.0, _noise_cd - delta)
	if _song > 0.0 and running:
		_noise_acc += delta
		if _noise_acc > 0.6 and _noise_cd <= 0.0:
			_noise_acc = 0.0
			_noise_cd = 1.5
			_stats.kolina += 1
			_score = maxi(0, _score - 1)
			_say("Isäntä: \"Hss! Runo on kesken.\" (−1)", 2.5)
			Sfx.play("step_wood", -2.0, 0.8)
	elif not running:
		_noise_acc = maxf(0.0, _noise_acc - delta * 0.5)


func _collide() -> void:
	for it in 3:
		_p.x = clampf(_p.x, -HALF.x + PR, HALF.x - PR)
		_p.y = clampf(_p.y, -HALF.y + PR, HALF.y - PR)
		for r: Rect2 in _obst:
			var g := r.grow(PR)
			if not g.has_point(_p):
				continue
			# Lähin reuna, jonka takana on vielä lattiaa (seinää vasten olevasta kalusteesta ei työnnetä seinän sisään).
			var best := Vector2.INF
			for q: Vector2 in [Vector2(g.position.x, _p.y), Vector2(g.end.x, _p.y), Vector2(_p.x, g.position.y), Vector2(_p.x, g.end.y)]:
				if absf(q.x) > HALF.x - PR + 0.001 or absf(q.y) > HALF.y - PR + 0.001:
					continue
				if q.distance_to(_p) < best.distance_to(_p):
					best = q
			if best != Vector2.INF:
				_p = best
		var ds := _p - _stove
		if ds.length() < 0.66 + PR:
			_p = _stove + (ds.normalized() if ds.length() > 0.01 else Vector2(0.7, 0.7)) * (0.66 + PR)


func station_pos(k: int) -> Vector2:
	return Vector2(STATION_X, STATION_Z[k])


func serve_pos(t: int) -> Vector2:
	return (TABLES[t].pos as Vector2) + Vector2(0, TABLE.y / 2.0 + 0.65)


## Lähin tarjoilupöydän laji tai pöytä, jonka luona pelaaja on: ["asema", k] / ["poyta", t] / [].
func near() -> Array:
	var best: Array = []
	var bd := INF
	for k in KINDS.size():
		var d := _p.distance_to(station_pos(k))
		if d < PICK_R and d < bd:
			bd = d
			best = ["asema", k]
	for t in TABLES.size():
		var d := _p.distance_to(serve_pos(t))
		if d < SERVE_R and d < bd:
			bd = d
			best = ["poyta", t]
	return best


func press(a: String) -> void:
	if a != "interact" or _phase != "peli":
		return
	var n := near()
	if n.is_empty():
		return
	if String(n[0]) == "asema":
		var kind: String = KINDS[int(n[1])]
		if _carry == "":
			_take(kind)
		elif _carry == kind and not _spilled:
			_drop_carry()
			_say("Laskit tarjottimen takaisin.", 1.5)
		else:
			# Vaihto: läikkynyt tai väärä tarjotin jää tarjoilupöydälle ja uusi lähtee mukaan.
			_drop_carry()
			_take(kind)
		return
	var t := int(n[1])
	if _carry == "":
		_say("Kädet ovat tyhjät. Hae tarjotin tarjoilupöydältä.", 2.0)
		return
	for o: Dictionary in _active:
		if int(o.table) == t and String(o.kind) == _carry:
			_serve(o)
			return
	_stats.vaarin += 1
	_score = maxi(0, _score - 1)
	var who: String = GUESTS[t][0].n
	_say("%s: \"Tätä ei kutsuttu tähän pöytään.\" (−1)" % who, 3.0)
	Sfx.palaute("virhe", -4.0)


func _take(kind: String) -> void:
	_carry = kind
	_spilled = false
	_spill_acc = 0.0
	_carry_n = _item(kind)
	_carry_n.scale = Vector3.ONE * ITEM_K
	_c.add_child(_carry_n)
	for lr: String in ["_l", "_r"]:
		var ote := {"sivuava": true}
		var grip: Dictionary = Ote.solve(_c, lr, 0.02, ote, Ote.fit(_c, lr, 0.02, ote))
		if not grip.is_empty():
			_c.set_grip(lr, grip.rots)
	Sfx.nappi("poiminta", -2.0)


func _drop_carry() -> void:
	if _carry_n != null:
		_carry_n.queue_free()
		_carry_n = null
	_carry = ""
	_spilled = false
	_spill_acc = 0.0
	_c.clear_ik()
	for lr: String in ["_l", "_r"]:
		Ote.release(_c, lr)


func _serve(o: Dictionary) -> void:
	var pts := PTS_FAST if float(o.t) > float(o.max) * 0.5 else PTS_SLOW
	if _spilled:
		pts -= 1
	_score += pts
	_stats.tarjoiltu += 1
	_active.erase(o)
	var t := int(o.table)
	# Tarjotin jää pöydän etureunalle (enintään neljä vierekkäin).
	var it := _item(_carry)
	var slot: int = (_table_items[t] as Array).size()
	var tp: Vector2 = TABLES[t].pos
	it.position = Vector3(tp.x - 0.78 + slot * 0.5, 0.775, tp.y + 0.22)
	it.scale = Vector3.ONE * 0.95
	add_child(it)
	(_table_items[t] as Array).append(it)
	var who: String = GUESTS[t][slot % 3].n
	_say("%s: \"%s\" (+%d)" % [who, "Kiitos, mutta puolet on tarjottimella." if _spilled else ("Kas, sukkelaan kävi. Kiitos!" if pts == PTS_FAST else "Kiitos. Jo oli aikakin."), pts], 3.0)
	Sfx.play("kilahdus" if _carry in LIQUID else "register", -8.0)
	for c: Node3D in _guests[t]:
		c.play("Sitting_Talking", 0.2)
	_drop_carry()
	_resolve()


# --- Tekoäly (testi ja tasapaino) -------------------------------------------------------------------------------------

func _bot() -> Array:
	if _bot_path.is_empty():
		_bot_plan()
	if _bot_path.is_empty():
		return [Vector2.ZERO, false]
	var tgt: Vector2 = _bot_path[0]
	var to := tgt - _p
	if to.length() < 0.25:
		_bot_path.pop_front()
		if _bot_path.is_empty():
			press("interact")
			_bot_goal = ""
		return [Vector2.ZERO, false]
	return [to.normalized(), _carry == "" and _song <= 0.0]


func _bot_plan() -> void:
	if _carry == "":
		if _active.is_empty():
			return
		var o: Dictionary = _active[0]
		for o2: Dictionary in _active:
			if float(o2.t) < float(o.t):
				o = o2
		var k := KINDS.find(String(o.kind))
		_bot_path = _route(AISLE)
		_bot_path.append(station_pos(k) + Vector2(-0.15, 0))
		_bot_goal = "asema"
	else:
		for o: Dictionary in _active:
			if String(o.kind) == _carry:
				var t := int(o.table)
				_bot_path = [AISLE]
				for wp: Vector2 in TABLES[t].via:
					_bot_path.append(wp)
				_bot_path.append(serve_pos(t))
				_bot_goal = "poyta"
				return
		_bot_path = [station_pos(KINDS.find(_carry)) + Vector2(-0.15, 0)]


## Reitti nykyisestä paikasta käytävän kautta: pöytien edestä suoraan alas käytävälle ja sitä pitkin.
func _route(to: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if _p.y < 1.9 and _p.x < 3.6:
		if _p.y < -0.5:  # isännän pöydän edestä ensin keskikäytävään
			out.append(Vector2(-1.05, _p.y))
			out.append(Vector2(-1.05, 3.0))
		else:
			out.append(Vector2(_p.x, 3.0))
	out.append(to)
	return out


# --- Näkymä -----------------------------------------------------------------------------------------------------------

func _sync(delta: float) -> void:
	_root.position = Vector3(_p.x, 0, _p.y)
	_root.rotation.y = B.yaw_to(Vector3(_face.x, 0, _face.y))
	var sp := _v.length()
	var an := "Idle" if sp < 0.5 else ("Jog_Fwd" if sp > WALK + 0.5 else "Walk")
	if an != _anim:
		_anim = an
		_c.play(an, 0.15)
	if _carry_n != null:
		# Tarjotin rinnan edessä kahdella kädellä; läikkyessä se kallistuu.
		var tp := Vector3(0.0, 1.02, -0.42)
		_carry_n.position = tp
		_carry_n.rotation = Vector3(_tray_tilt * 0.35, 0, sin(_t * 9.0) * 0.12 * _tray_tilt)
		for hk: Array in [["_l", -1.0], ["_r", 1.0]]:
			var lr: String = hk[0]
			var sd: float = hk[1]
			var hp := tp + Vector3(sd * 0.25 * ITEM_K, -0.02, 0.02)
			var sh: Vector3 = _c.bone_position("upperarm" + lr)
			_c.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, hp - (hp - sh).normalized() * PALM, sh + Vector3(sd * 0.5, -0.4, 0.1))
	# Liekit lepattavat ja valo elää hieman.
	for i in _flames.size():
		var f := _flames[i]
		f.scale = Vector3(0.8, 1.7 + sin(_t * 11.0 + i * 1.7) * 0.25, 0.8)
	for i in _lights.size():
		_lights[i].light_energy = _tehot[mini(i, 4)] * (1.0 + sin(_t * 7.0 + i * 2.1) * 0.05)
	# Runonlaulaja soittaa laulun aikana: kädet kanteleen kielillä, muuten sylissä.
	if _singer != null:
		var playing := _song > 0.0
		var want := "Sitting_Talking" if playing else "Sitting_Idle"
		if _singer.get_meta("an", "") != want:
			_singer.set_meta("an", want)
			_singer.play(want, 0.3)
		for hk: Array in [["_l", -1.0], ["_r", 1.0]]:
			var lr: String = hk[0]
			var sd: float = hk[1]
			# Sormenpää kielelle: ranne sormien mitan päähän, sormet eteen ja hieman sisään. Näppäily pitkin kieliä, sormi nousee välillä.
			var ph := _t * 6.0 + sd * 1.4
			var pluck := Vector3(sin(ph * 0.5) * 0.03, maxf(0.0, sin(ph)) * 0.014, cos(ph) * 0.02) if playing else Vector3.ZERO
			var karki: Vector3 = _kantele.transform * (Vector3(sd * 0.13, 0.05, 0.0) + pluck)
			var into := Vector3(0, -1, 0).rotated(Vector3.RIGHT, KANTELE_RANNE)
			var asento: Basis = Pose.palm_basis(_singer, lr, Vector3(-sd * 0.35, 0, -1.0), into)
			var luu: Transform3D = _singer.model.transform * _singer.skeleton.transform \
				* _singer.skeleton.get_bone_global_pose(_singer.skeleton.find_bone("hand" + lr))
			var sormi: Vector3 = _singer.bone_position("middle_03" + lr)
			sormi += (sormi - _singer.bone_position("middle_02" + lr)) * 0.8  # keskisormen viimeisen luun kärki
			var mitta: Vector3 = luu.basis.orthonormalized().inverse() * (sormi - luu.origin)
			var sh: Vector3 = _singer.bone_position("upperarm" + lr)
			_singer.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, karki - asento * mitta, sh + Vector3(sd * 0.35, -0.5, 0.2))
			_singer.set_ik_orient("arm" + lr, asento, 1.0)
	if delta < 0.0:
		return


## Rajaus lasketaan: takaseinän lattianraja 22 % ja etureunan lattia 90 % ruudun korkeudesta, koko sali näkyy.
func _frame_cam() -> void:
	var h := float(get_viewport().get_visible_rect().size.y)
	var best := INF
	var bd := 16.0
	var bz := 0.0
	for di in 60:
		var d := 9.0 + di * 0.25
		for zi in 40:
			var tz := -2.0 + zi * 0.1
			_cam.look_at_from_position(to_global(Vector3(0, 0, tz) + CAM_DIR * d), to_global(Vector3(0, 0, tz)), Vector3.UP)
			var far_y := _cam.unproject_position(to_global(Vector3(0, 0.0, -HALF.y))).y
			var near_y := _cam.unproject_position(to_global(Vector3(0, 0.0, HALF.y))).y
			var err := absf(far_y - h * 0.22) + absf(near_y - h * 0.9)
			if err < best:
				best = err
				bd = d
				bz = tz
	_cam.look_at_from_position(to_global(Vector3(0, 0, bz) + CAM_DIR * bd), to_global(Vector3(0, 0, bz)), Vector3.UP)


func _update_keys() -> void:
	if not _hud.visible:
		_keys.set_text("")
		return
	var e := Settings.cap("interact")
	if _phase == "loppu":
		_keys.set_text("%s jatka" % e)
		return
	if _phase == "runo":
		_keys.set_text("%s ohita" % e)
		return
	var act := ""
	var n := near()
	if not n.is_empty():
		if String(n[0]) == "asema":
			var kind: String = KINDS[int(n[1])]
			if _carry == "":
				act = "%s ota %s" % [e, String(KIND_NAME[kind]).to_lower()]
			elif _carry == kind and not _spilled:
				act = "%s laske takaisin" % e
			else:
				act = "%s vaihda: %s" % [e, String(KIND_NAME[kind]).to_lower()]
		elif _carry != "":
			act = "%s tarjoile: %s" % [e, TABLES[int(n[1])].name]
	var rest := "%s juoksu   %s lopeta" % [Settings.cap("sprint"), Lopetus.cap()]
	_keys.set_text(("%s   " % act if act != "" else "") + rest)


func _font() -> Font:
	return ThemeDB.fallback_font


func _panel(r: Rect2, border := Color(1, 1, 1, 0.16), bg := Color(0.06, 0.05, 0.05, 0.88)) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(10)
	sb.border_color = border
	sb.set_border_width_all(2)
	_hud.draw_style_box(sb, r)


## Lajin kuvake 2D:nä (keskipiste c, koko s): malja, liemimalja, paisti tai kahvipannu.
func _icon(kind: String, c: Vector2, s: float) -> void:
	var line := Color(0.12, 0.08, 0.06)
	match kind:
		"maljat":
			_hud.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.42, -0.6) * s, c + Vector2(0.42, -0.6) * s, c + Vector2(0.06, 0.0) * s, c + Vector2(-0.06, 0.0) * s]), Color(0.75, 0.12, 0.2))
			_hud.draw_polyline(PackedVector2Array([c + Vector2(-0.45, -0.72) * s, c + Vector2(-0.06, 0.0) * s, c + Vector2(0.06, 0.0) * s, c + Vector2(0.45, -0.72) * s]), Color(0.92, 0.95, 1.0), 2.0)
			_hud.draw_line(c, c + Vector2(0, 0.5) * s, Color(0.92, 0.95, 1.0), 2.0)
			_hud.draw_line(c + Vector2(-0.28, 0.52) * s, c + Vector2(0.28, 0.52) * s, Color(0.92, 0.95, 1.0), 2.5)
		"keitto":
			var pts := PackedVector2Array()
			for i in 13:
				var a := PI * i / 12.0
				pts.append(c + Vector2(cos(a) * 0.62, sin(a) * 0.5 + 0.0) * s)
			_hud.draw_colored_polygon(pts, Color(0.96, 0.96, 0.98))
			_hud.draw_rect(Rect2(c + Vector2(-0.66, -0.1) * s, Vector2(1.32, 0.12) * s), Color(0.25, 0.35, 0.65))
			var lid := PackedVector2Array()
			for i in 13:
				var a := PI + PI * i / 12.0
				lid.append(c + Vector2(cos(a) * 0.5, sin(a) * 0.32 - 0.1) * s)
			_hud.draw_colored_polygon(lid, Color(0.9, 0.9, 0.94))
			_hud.draw_circle(c + Vector2(0, -0.48) * s, 0.08 * s, Color(0.8, 0.65, 0.25))
			_hud.draw_rect(Rect2(c + Vector2(-0.25, 0.5) * s, Vector2(0.5, 0.1) * s), Color(0.9, 0.9, 0.94))
		"paisti":
			var pl := PackedVector2Array()
			var ro := PackedVector2Array()
			for i in 20:
				var a := TAU * i / 20.0
				pl.append(c + Vector2(cos(a) * 0.75, sin(a) * 0.3 + 0.28) * s)
				ro.append(c + Vector2(cos(a) * 0.52, sin(a) * 0.36 - 0.02) * s)
			_hud.draw_colored_polygon(pl, Color(0.82, 0.84, 0.88))
			_hud.draw_colored_polygon(ro, Color(0.5, 0.26, 0.12))
			_hud.draw_arc(c + Vector2(-0.05, -0.1) * s, 0.3 * s, PI * 1.1, PI * 1.75, 8, Color(0.75, 0.45, 0.25), 2.0)
			_hud.draw_circle(c + Vector2(-0.6, 0.3) * s, 0.09 * s, Color(0.9, 0.55, 0.15))
			_hud.draw_circle(c + Vector2(0.6, 0.3) * s, 0.09 * s, Color(0.35, 0.55, 0.25))
		"kahvi":
			_hud.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.28, -0.55) * s, c + Vector2(0.18, -0.55) * s, c + Vector2(0.34, 0.55) * s, c + Vector2(-0.44, 0.55) * s]), Color(0.75, 0.42, 0.2))
			_hud.draw_colored_polygon(PackedVector2Array([c + Vector2(0.2, -0.2) * s, c + Vector2(0.62, -0.5) * s, c + Vector2(0.66, -0.38) * s, c + Vector2(0.28, 0.1) * s]), Color(0.75, 0.42, 0.2))
			_hud.draw_arc(c + Vector2(-0.48, 0.0) * s, 0.26 * s, PI * 0.5, PI * 1.5, 8, line.lightened(0.3), 3.0)
			_hud.draw_rect(Rect2(c + Vector2(-0.18, -0.72) * s, Vector2(0.26, 0.17) * s), Color(0.6, 0.33, 0.15))


func _draw_hud() -> void:
	var sz := _hud.size
	var f := _font()
	var cream := Color(0.96, 0.93, 0.85)
	var gold := Color(1.0, 0.86, 0.55)
	# Tilanne: tarjoilut ja pisteet.
	var sr := Rect2(sz.x * 0.5 - 170.0, 12.0, 340.0, 44.0)
	_panel(sr)
	_hud.draw_string(f, sr.position + Vector2(16, 29), "Tarjoiltu %d / 12" % _stats.tarjoiltu, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, cream)
	_hud.draw_string(f, sr.position + Vector2(0, 29), "Pisteet %d" % _score, HORIZONTAL_ALIGNMENT_RIGHT, sr.size.x - 16.0, 18, gold)
	# Tilaukset vasemmalla.
	var orr := Rect2(16.0, 12.0, 300.0, 34.0 + maxi(1, _active.size()) * 46.0)
	_panel(orr)
	_hud.draw_string(f, orr.position + Vector2(12, 22), "Isännän kutsut", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, gold)
	if _active.is_empty():
		_hud.draw_string(f, orr.position + Vector2(12, 56), "Ei kutsuja juuri nyt." if _phase == "peli" else "", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, cream.darkened(0.25))
	for i in _active.size():
		var o: Dictionary = _active[i]
		var y := orr.position.y + 32.0 + i * 46.0
		_icon(String(o.kind), Vector2(orr.position.x + 30.0, y + 20.0), 22.0)
		_hud.draw_string(f, Vector2(orr.position.x + 58.0, y + 17.0), "%s: %s" % [TABLES[int(o.table)].name, String(KIND_NAME[o.kind]).to_lower()], HORIZONTAL_ALIGNMENT_LEFT, 230, 15, cream)
		var k := clampf(float(o.t) / float(o.max), 0.0, 1.0)
		_hud.draw_rect(Rect2(orr.position.x + 58.0, y + 25.0, 226.0, 8.0), Color(0.22, 0.2, 0.18))
		_hud.draw_rect(Rect2(orr.position.x + 58.0, y + 25.0, 226.0 * k, 8.0), Color(0.45, 0.8, 0.45) if k > 0.5 else (Color(0.95, 0.75, 0.3) if k > 0.25 else Color(0.9, 0.35, 0.3)))
	# Kädessä.
	var cr := Rect2(sz.x - 216.0, 12.0, 200.0, 62.0)
	_panel(cr)
	_hud.draw_string(f, cr.position + Vector2(12, 22), "Kädessä", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, gold)
	if _carry == "":
		_hud.draw_string(f, cr.position + Vector2(12, 46), "ei mitään", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, cream.darkened(0.25))
	else:
		_icon(_carry, cr.position + Vector2(30, 40), 18.0)
		_hud.draw_string(f, cr.position + Vector2(58, 46), String(KIND_NAME[_carry]) + (" (läikkynyt)" if _spilled else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.6, 0.5) if _spilled else cream)
		if not _spilled and _spill_acc > 0.05:
			_hud.draw_rect(Rect2(cr.position + Vector2(12, 52), Vector2(176.0 * clampf(_spill_acc / 0.7, 0.0, 1.0), 5)), Color(0.95, 0.5, 0.3))
	# Pöytien nimet ja kutsut pöytien yllä, tarjoilupöydän lajien nimet.
	for t in TABLES.size():
		var tp: Vector2 = TABLES[t].pos
		var w3 := to_global(Vector3(tp.x, 1.9, tp.y - 0.6))
		if _cam.is_position_behind(w3):
			continue
		var sp := _cam.unproject_position(w3)
		var want := ""
		var kk := 0.0
		for o: Dictionary in _active:
			if int(o.table) == t:
				want = String(o.kind)
				kk = clampf(float(o.t) / float(o.max), 0.0, 1.0)
		var tw := f.get_string_size(TABLES[t].name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 20.0 + (40.0 if want != "" else 0.0)
		var br := Rect2(sp.x - tw * 0.5, sp.y - 20.0, tw, 40.0 if want != "" else 26.0)
		_panel(br, gold if want != "" else Color(1, 1, 1, 0.16), Color(0.06, 0.05, 0.05, 0.8))
		_hud.draw_string(f, br.position + Vector2(10.0 + (40.0 if want != "" else 0.0), 18.0), TABLES[t].name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, cream)
		if want != "":
			_icon(want, br.position + Vector2(26, 20), 16.0)
			_hud.draw_rect(Rect2(br.position + Vector2(50, 26), Vector2((tw - 60.0) * kk, 6)), Color(0.45, 0.8, 0.45) if kk > 0.5 else (Color(0.95, 0.75, 0.3) if kk > 0.25 else Color(0.9, 0.35, 0.3)))
	for k in KINDS.size():
		var w3 := to_global(Vector3(STATION_X + 0.95, 1.5, STATION_Z[k]))
		if _cam.is_position_behind(w3):
			continue
		var sp := _cam.unproject_position(w3)
		var nm: String = KIND_NAME[KINDS[k]]
		var tw := f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 16.0
		_panel(Rect2(sp.x - tw * 0.5, sp.y - 12.0, tw, 22.0), Color(1, 1, 1, 0.16), Color(0.06, 0.05, 0.05, 0.8))
		_hud.draw_string(f, Vector2(sp.x - tw * 0.5 + 8.0, sp.y + 4.0), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, cream)
	# Runonlaulu: palkki ja muistutus.
	if _song > 0.0 and _phase == "peli":
		var rr := Rect2(sz.x * 0.5 - 230.0, 62.0, 460.0, 34.0)
		_panel(rr, Color(0.6, 0.75, 1.0))
		_hud.draw_string(f, rr.position + Vector2(0, 17), "Runonlaulu: liiku hiljaa, älä juokse", HORIZONTAL_ALIGNMENT_CENTER, rr.size.x, 15, Color(0.8, 0.88, 1.0))
		_hud.draw_rect(Rect2(rr.position + Vector2(14, 23), Vector2((rr.size.x - 28.0) * _song / SONG_S, 5)), Color(0.6, 0.75, 1.0))
	if _narr_t > 0.0 and _narr != "" and _phase != "loppu":
		var nw := minf(sz.x - 80.0, f.get_string_size(_narr, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 44.0)
		var nr := Rect2((sz.x - nw) * 0.5, sz.y - 112.0, nw, 38.0)
		_panel(nr, gold)
		_hud.draw_string(f, nr.position + Vector2(0, 25), _narr, HORIZONTAL_ALIGNMENT_CENTER, nw, 17, cream)
	if _phase == "loppu":
		var cw := 600.0
		var er := Rect2((sz.x - cw) * 0.5, sz.y * 0.24, cw, 250.0)
		_panel(er, gold)
		_hud.draw_string(f, er.position + Vector2(0, 42), "ILLALLISET KAROLINEBURGISSA", HORIZONTAL_ALIGNMENT_CENTER, cw, 24, gold)
		var rows: Array[String] = ["Arvosana: %s (%d / %d pistettä)" % [grade(), _score, 36],
			"Tarjoiltu %d / 12 · myöhässä %d · väärään pöytään %d" % [_stats.tarjoiltu, _stats.myohassa, _stats.vaarin],
			"Läikkyi %d · kolinaa runon aikana %d" % [_stats.laikkyi, _stats.kolina], "",
			"Lönnrot sulki muistivihkonsa: \"Tämä ilta kannatti kirjoittaa ylös.\""]
		for i in rows.size():
			_hud.draw_string(f, er.position + Vector2(0, 84 + i * 30.0), rows[i], HORIZONTAL_ALIGNMENT_CENTER, cw, 18 if i == 0 else 16, cream if i < 4 else Color(0.8, 0.88, 1.0))


func grade() -> String:
	for g: Array in GRADES:
		if _score >= int(g[0]):
			return String(g[1])
	return "Heikko"


func result() -> Dictionary:
	var r := {"quit": false, "pisteet": _score, "max": 36, "arvosana": grade()}
	r.merge(_stats)
	return r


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
	return {"phase": _phase, "p": _p, "carry": _carry, "spilled": _spilled, "score": _score, "done": _done_n, "active": _active.duplicate(true),
		"queue": _orders.size(), "song": _song, "stats": _stats.duplicate(), "narr": _narr, "grade": grade()}


func cam() -> Camera3D:
	return _cam


func set_hud(v: bool) -> void:
	_hud.visible = v


func set_cam(pos: Vector3, target: Vector3, up := Vector3.UP) -> void:
	_cam_fixed = true
	_cam.look_at_from_position(to_global(pos), to_global(target), up)


func free_cam() -> void:
	_cam_fixed = false
	_frame_cam()


func set_pos(p: Vector2, face := Vector2.INF) -> void:
	_p = p
	_v = Vector2.ZERO
	if face != Vector2.INF:
		_face = face.normalized()


func start_play() -> void:
	if _phase == "alku":
		_phase = "peli"
		_pt = 0.0


func start_song(s := SONG_S) -> void:
	_song = s
	_noise_acc = 0.0


## Seuraava tilaus heti (testi).
func spawn_now() -> void:
	_gap = 0.0


func press_end() -> void:
	if _phase == "runo":
		_phase = "loppu"
		_pt = 0.0
		_song = 0.0
	elif _phase == "loppu":
		_end(false)
