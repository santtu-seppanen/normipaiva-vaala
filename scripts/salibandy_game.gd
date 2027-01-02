extends Node3D
## Salibandyilta Vaalan Karhun urheilutalolla (#111 idea 8, main.gd _start_salibandy). Oma 3D-lavastus taskussa kuten
## urheilutalon disko (CLAUDE.md malli 2): sali päivänvalossa, kaukalo (20 x 11 m) matalin laidoin, pienpelimaalit
## päädyissä ilman maalivahteja ja kolme kolmea vastaan. Pelaaja on Karhun (keltaiset) kolmas mies, vastassa puulaaki
## Uitto (punaiset). Peli kestää kolme minuuttia, tasatulos jää tasapeliksi.
## Ohjaus: liike suuntanäppäimillä ruudun suuntiin, juoksu (sprint) kuluttaa kuntoa. Pallon kanssa toiminto laukoo
## kohti maalia ja hyppy syöttää kulkusuunnan puoleiselle kanssapelaajalle; ilman palloa toiminto yrittää riistoa
## (1,25 m:n päästä) ja hyppy pyytää syöttöä. Mount lopettaa.
## Säännöt ovat pihapelin: ei maalivahteja, ei jäähyjä, laidasta pallo kimpoaa, maalin jälkeen aloitus keskeltä
## päästäneelle joukkueelle. Tekoäly: pallollinen kuljettaa kohti maalia, väistää lähintä vastustajaa, laukoo 6,5 m:n
## sisältä ja syöttää paineen alla; pallottomat hakevat tukipaikan, puolustaessa lähin prässää ja pakki pysyy maalin edessä.
## Kehys: +X = Karhun hyökkäyssuunta, +Z = kameran puoli. Keksittyä: joukkueet, nimet ja koko vuoro; siitä, pelattiinko
## Vaalassa salibandya 90-luvulla juuri urheilutalolla, ei ole lähdettä. Salin sisustus on arvio (kuvaa sisältä ei ole).
## finished(r): {quit, omat, vieraat, voitto, tasan, maalit, syotot, riistot, laukaukset}.

signal finished(r: Dictionary)

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Sali := preload("res://scripts/liikuntasali.gd")
const Looks := preload("res://scripts/looks.gd")
const HintBar := preload("res://scripts/hint_bar.gd")
const Ote := preload("res://scripts/ote.gd")
const Riemu := preload("res://scripts/riemu.gd")
## Peliohjaimen poikkeukset (syote.gd): vasen tatti on portaaton.
const OHJAIN := {"analogi": true}

const PUU_C := Color(0.45, 0.3, 0.16)
const RX := 10.0
const RZ := 5.5
const GOAL_HALF := 0.8      # maalin suun puolikas (m)
const GOAL_H := 0.95
const MATCH_S := 180.0
const RUN := 4.6
const SPRINT := 6.1
const AI_RUN := [4.35, 4.4]  # Karhun kaverit, Uitto
const ACC := 24.0
const PR := 0.36            # pelaajan säde
const BALL_R := 0.11        # oikeaa (3,6 cm) isompi, jotta pallo näkyy
const SHOT_V := 17.0
const PASS_V := 12.0
const STEAL_R := 1.25
const CORNER := 1.4          # kulman viiste (m)
const SHOOT_R := 6.5
const NAMES := [["Sinä", "Jarkko", "Mika"], ["Tane", "Kepa", "Rane"]]
const TEAM := ["KARHU", "UITTO"]
const TEAM_COL := [Color(0.96, 0.78, 0.08), Color(0.78, 0.12, 0.12)]
const START := [Vector2(-1.3, 0.0), Vector2(-3.6, -3.0), Vector2(-6.8, 1.6)]
const STICK_T := Vector3(0.06, 1.0, -0.2)    # mailan yläpää (hahmon kehys: -Z eteen, +X oikealle)
const CAM_DIR := Vector3(0.0, 0.66, 0.75)    # kameran suunta tähtäyspisteestä (ylhäältä sivusta)
const PALM := 0.075          # ranteesta nyrkin keskelle (m)
const CAM_PAN := 5.4         # kameran sivuttaisliike pallon mukana (m)
const STICK_B := Vector3(0.34, 0.04, -0.6)   # lapa lattialla

var bot := false            # pelaajaa ohjaa tekoäly (testi, tasapainon simulointi)
var auto := false           # testi: ei näppäimistöä (test_move ja press ohjaavat)
var test_move := Vector2.ZERO
var headless_fast := false  # testi: ei hahmojen animaatiopäivityksiä (simulointi nopeutettuna)

var _pl: Array = []
var _ball := {"p": Vector2.ZERO, "v": Vector2.ZERO, "owner": -1, "cd": 0.0, "last": -1, "air": 0.0}
var _ball_n: Node3D
var _ring: MeshInstance3D
var _score := [0, 0]
var _t := MATCH_S
var _phase := "alku"        # alku, peli, maali, loppu
var _pt := 0.0
var _kick := 0              # aloittava joukkue
var _cam: Camera3D
var _cam_x := 0.0
var _cam_fixed := false
var _cam_d := 17.0
var _cam_tz := 0.9
var _hud: Control
var _keys: Control
var _narr := ""
var _narr_t := 0.0
var _stamina := 100.0
var _call_t := 0.0          # pelaaja pyytää syöttöä
var _stats := {"maalit": 0, "syotot": 0, "riistot": 0, "laukaukset": 0}
var _done := false
var _board: Node3D
var _crowd: Array = []
var _rng := RandomNumberGenerator.new()
var _last_scorer := ""


func _ready() -> void:
	add_to_group("minipeli")
	_rng.seed = 9521
	_build_hall()
	_build_players()
	_ball_n = Node3D.new()
	add_child(_ball_n)
	var bm := B.mesh(_ball_n, B.sphere(BALL_R, 14), Vector3.ZERO, Color(0.98, 0.98, 0.95))
	if bm is GeometryInstance3D:
		(bm as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for k in 6:  # pallon reiät tummina pilkkuina
		var a := TAU * k / 6.0
		B.mesh(_ball_n, B.sphere(0.022, 6), Vector3(cos(a) * 0.085, 0.045 * (1 if k % 2 == 0 else -1), sin(a) * 0.085), Color(0.25, 0.25, 0.28))
	# Rengas lattiassa pallon alla, jotta pieni pallo löytyy kaukaa.
	_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.3
	tm.outer_radius = 0.36
	tm.rings = 24
	tm.ring_segments = 4
	_ring.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(1, 1, 1, 0.85)
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring.material_override = rm
	_ring.scale = Vector3(1, 0.05, 1)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_cam = Camera3D.new()
	_cam.fov = 40.0
	_cam.far = 200.0
	add_child(_cam)
	_cam.make_current()
	_frame_cam()
	_place_cam(1.0)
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
	_kickoff(0)
	_say("Karhun salibandyvuoro: yksi puuttuu, sinä pelaat keltaisissa. Hyökkäät oikealle.", 5.0)


# --- Sali -------------------------------------------------------------------------------------------------------------

func _varjo(size: Vector3, at: Vector3) -> void:
	var m := B.mesh(self, B.boxm(size), at, Color(0.9, 0.86, 0.74))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


## Sali on sama kuin nuorisodiskossa (liikuntasali.gd), nyt valot päällä: lamelliparketti kenttäviivoineen, kalkkihiekkatiiliseinät
## ja puupaneeli, yläikkunat rimojen takana, seinävalaisimet suojakoreissa, puolapuut, korit, tulostaulu, välinevaraston ovi, patjat,
## hyppyarkku, pallokärry ja penkit. Esikuvat liikuntasali.gd:n alussa.
func _build_hall() -> void:
	var hx := Sali.HALF.x
	var hz := Sali.HALF.y
	var korkeus := 6.0
	var pinnat := Sali.pinnat(false, korkeus - 0.45)
	var ikkunat := []
	for k in 6:
		ikkunat.append(-hx + 2.6 + k * (hx * 2.0 - 5.2) / 5.0)
	var varasto := (float(ikkunat[4]) + float(ikkunat[5])) * 0.5  # välinevaraston ovi kahden ikkunan välissä (aukot eivät saa olla päällekkäin)
	var ulko := 2.4       # ulko-oven keskikohta oikealla seinällä
	var taka_aukot: Array = ikkunat.map(func(x: float) -> Array: return [x + hx - 1.2, x + hx + 1.2, 4.1, 5.3])
	taka_aukot.append([varasto + hx - 0.8, varasto + hx + 0.8, 0.0, 2.1])
	S.huone(self, Sali.HALF, korkeus, pinnat[0], pinnat[1], {"taka": taka_aukot, "oikea": [[hz + ulko - 1.2, hz + ulko + 1.2, 0.0, 2.3]]},
		Color(0.5, 0.33, 0.17), S.ETU_H, 0.12)
	# Paneelin päällyslista seinillä (ovien kohdalla poikki).
	var lista_c := Color(0.58, 0.39, 0.2)
	S.lista(self, Vector2(-hx, -hz), Vector2(hx, -hz), Sali.PANEELI_Y, 0.045, 0.03, lista_c, [[varasto + hx - 0.87, varasto + hx + 0.87]])
	S.lista(self, Vector2(hx, -hz), Vector2(hx, hz), Sali.PANEELI_Y, 0.045, 0.03, lista_c, [[hz + ulko - 1.31, hz + ulko + 1.31], [hz + 0.75 - 0.085, hz + 0.75 + 0.085]])
	S.lista(self, Vector2(-hx, hz), Vector2(-hx, -hz), Sali.PANEELI_Y, 0.045, 0.03, lista_c)
	Sali.kenttaviivat(self, false, false)
	var blue := Color(0.15, 0.3, 0.6)
	_line(Vector2(0, -RZ), Vector2(0, RZ), blue, 0.07)
	_circle(Vector2.ZERO, 1.5, blue)
	for sx: float in [-1.0, 1.0]:  # maalialueet
		var gx := sx * RX
		_line(Vector2(gx - sx * 2.4, -1.9), Vector2(gx - sx * 2.4, 1.9), blue, 0.06)
		_line(Vector2(gx - sx * 2.4, -1.9), Vector2(gx, -1.9), blue, 0.06)
		_line(Vector2(gx - sx * 2.4, 1.9), Vector2(gx, 1.9), blue, 0.06)
	# Katto ja etuseinä ovat vain varjoina: pelin kamera katsoo saliin etuseinän yli ja katon läpi. Ilta-aurinko ei saa paistaa
	# sisään: valkoinen pallo hukkuisi kaukalon valolaikkuihin. Siksi myös takaseinän ikkunarivin ulkopuolella on varjolevy (maisema
	# lasin takana on valaisematon, joten se näkyy yhä). Yleisvalo on näkymätön (kuusi valoa katon rajassa), valaisimet ovat seinillä.
	_varjo(Vector3(hx * 2.0 + 0.6, 0.2, hz * 2.0 + 0.6), Vector3(0, 6.1, 0))
	_varjo(Vector3(hx * 2.0 + 0.4, 6.0, 0.2), Vector3(0, 3.0, hz + 0.1))
	_varjo(Vector3(hx * 2.0 + 0.6, 2.2, 0.1), Vector3(0, 4.9, -hz - 0.45))
	for k in 6:
		var lx := -8.0 + (k % 3) * 8.0
		var lz := -2.6 + (k / 3) * 5.2
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(lx, 5.6, lz)
		lamp.omni_range = 13.0
		lamp.omni_attenuation = 0.8
		lamp.light_energy = 1.25
		lamp.light_color = Color(1.0, 0.97, 0.9)
		lamp.shadow_enabled = k % 3 == 1 or k == 0 or k == 5
		add_child(lamp)
	var taka := Vector3(0, 0, 1)
	var oik := Vector3(-1, 0, 0)
	var vas := Vector3(1, 0, 0)
	for x: float in ikkunat:
		S.aseta(self, S.ikkuna(2.4, 1.2, 3, 1), Vector3(x, 4.1, -hz))
		S.aseta(self, Sali.ikkunan_rimat(2.4, 1.2), Vector3(x, 4.1, -hz))
		S.aseta(self, Sali.valaisin(), Vector3(x, korkeus - 0.22, -hz), taka)
	for z: float in [-5.6, 0.0, 5.6]:
		S.aseta(self, Sali.valaisin(), Vector3(hx, korkeus - 0.22, z), oik)
		S.aseta(self, Sali.valaisin(), Vector3(-hx, korkeus - 0.22, z), vas)
	for z: float in [-3.4, 4.6]:
		S.aseta(self, Sali.saleikko(), Vector3(hx, 4.7, z), oik)
		S.aseta(self, Sali.saleikko(), Vector3(-hx, 4.7, z), vas)
	Sali.puolapuut(self, [-11.6, -10.6, -9.6, -8.6, -7.6, -1.5, -0.5, 0.5, 1.5, 10.3, 11.3])
	for sx: float in [-1.0, 1.0]:
		Sali.kori(self, sx)
	# Takaseinä: välinevaraston ovi, kello ja kaiutin.
	S.aseta(self, Sali.varastonovi(1.6, 2.1), Vector3(varasto, 0, -hz), taka)
	var kyltti := B.sign_plate(self, "VÄLINEVARASTO", Color(0.93, 0.93, 0.9), Color(0.12, 0.12, 0.14), 0.12, 20, Color(0.6, 0.6, 0.58), "virallinen", {"laji": Kyltit.EMALI})
	kyltti.position = Vector3(varasto, 2.33, -hz + Kyltit.seinasta(kyltti))
	S.aseta(self, S.kello(0.24, 18.5 * 60.0), Vector3(6.0, 3.35, -hz), taka)
	S.aseta(self, Sali.kaiutin(), Vector3(-4.16, 3.6, -hz), taka)
	# Oikea seinä: ulko-ovi, naulakot, ilmoitustaulu, sammutin, ensiapukaappi, katkaisija ja penkki.
	S.aseta(self, S.pariovi(2.4, 2.3, Color(0.35, 0.2, 0.1), Color(0.5, 0.48, 0.42)), Vector3(hx, 0, ulko), oik)
	S.aseta(self, S.poistumiskyltti("ULOS"), Vector3(hx, 2.56, ulko), oik)
	S.aseta(self, S.kuramatto(Vector2(2.2, 1.0)), Vector3(hx - 0.62, 0, ulko), oik)
	S.aseta(self, S.sammutin(), Vector3(hx, 0.55, 0.75), oik)
	S.aseta(self, K.naulakko(4, TEAM_COL[1].darkened(0.3), PUU_C), Vector3(hx, 1.62, -4.4), oik)
	S.aseta(self, K.naulakko(4, Color(0.12, 0.2, 0.45), PUU_C), Vector3(hx, 1.62, -5.6), oik)
	S.aseta(self, S.ilmoitustaulu(Vector2(1.4, 0.9), 91, "VAALAN KARHU"), Vector3(hx, 1.95, -2.4), oik)
	S.aseta(self, S.sahko(1), Vector3(hx, 1.2, ulko + 1.5), oik)
	S.aseta(self, Sali.ensiapukaappi(), Vector3(hx, 1.62, ulko + 2.2), oik)
	S.aseta(self, S.roskakori(0), Vector3(hx - 0.22, 0, ulko + 1.62))
	S.aseta(self, Sali.penkki(3.0, 0.35, Sali.PUU, false), Vector3(hx - 0.38, 0, 6.6), oik)
	# Vasen seinä: patjapino takanurkassa, hyppyarkku, pallokärry, kartiot ja penkki; lattiamoppi takaseinän oikeassa nurkassa.
	Sali.patjat(self, Vector3(-11.75, 0, -6.6), false)
	S.aseta(self, Sali.hyppyarkku(false), Vector3(-12.45, 0, -3.6), vas)  # pituus seinän suuntaan
	S.aseta(self, Sali.pallokarry(), Vector3(-12.55, 0, 3.2), vas)
	S.aseta(self, Sali.penkki(3.0, 0.35, Sali.PUU, false), Vector3(-hx + 0.38, 0, 6.6), vas)
	S.aseta(self, Sali.lattiamoppi(), Vector3(12.35, 0, -hz), taka)
	# Vuoron tavarat takaseinän vierellä: kassit, juomapullot, pallosanko, kartiot, varamailat ja pyyhkeet penkillä.
	S.aseta(self, K.urheilukassi(Color(0.12, 0.14, 0.2), false), Vector3(-6.4, 0, -hz + 0.72), Vector3(0.3, 0, 1).normalized())
	S.aseta(self, K.urheilukassi(Color(0.55, 0.1, 0.1), false), Vector3(6.35, 0, -hz + 0.95), Vector3(-0.2, 0, 1).normalized())
	S.aseta(self, K.urheilukassi(Color(0.1, 0.32, 0.22), false), Vector3(0.75, 0, -hz + 0.62), Vector3(0.12, 0, 1).normalized())
	var e := S.Era.new()
	var pullot := [[-2.0, 0.62, Color(0.95, 0.8, 0.15)], [-1.86, 0.8, Color(0.9, 0.9, 0.92)], [1.95, 0.7, Color(0.8, 0.15, 0.12)], [2.1, 0.86, Color(0.9, 0.9, 0.92)],
		[5.95, 0.42, Color(0.2, 0.45, 0.75)], [-6.05, 0.3, Color(0.15, 0.55, 0.3)]]
	for pu: Array in pullot:
		Sali.juomapullo(e, Vector3(pu[0], 0, -hz + float(pu[1])), pu[2])
	Sali.juomapullo(e, Vector3(-2.75, 0.47, -hz + 0.74), Color(0.95, 0.8, 0.15))  # penkillä
	Sali.pallosanko(e, Vector3(-0.75, 0, -hz + 0.72))
	Sali.kartiot(e, Vector3(-6.85, 0, -hz + 0.32))
	for k in 3:  # varamailat nojaavat patjapinoon
		Sali.maila(e, Vector3(-10.33 + k * 0.05, 0.0, -6.75 + k * 0.17), Vector3(-10.79, 0.78, -6.85 + k * 0.17), Color(0.12, 0.12, 0.13) if k != 1 else Color(0.9, 0.9, 0.88),
			TEAM_COL[k % 2])
	for k in 3:  # ja takaseinään varaston oven vieressä
		Sali.maila(e, Vector3(6.98 + k * 0.14, 0.0, -hz + 0.4), Vector3(7.0 + k * 0.13, 0.93, -hz + 0.02), Color(0.9, 0.9, 0.88) if k == 1 else Color(0.12, 0.12, 0.13),
			[TEAM_COL[0], Color(0.15, 0.3, 0.7), TEAM_COL[1]][k], Vector3(-1, 0, 0.3))
	e.valmis(self, "Varakamat")
	S.osa(self, S.pehmuste(Vector3(0.42, 0.045, 0.24), 0.02, 0.006), Vector3(-2.45, 0.493, -hz + 0.75), K.kangas(Color(0.9, 0.9, 0.86), 1, Color(0.25, 0.45, 0.7), Color.BLACK, 0.04),
		Vector3(0, 8, 0))
	S.osa(self, S.pehmuste(Vector3(0.5, 0.07, 0.26), 0.03, 0.012), Vector3(5.38, 0.505, -hz + 0.76), K.kangas(TEAM_COL[1].darkened(0.25), 5), Vector3(0, -6, 0))
	# Laidat: valkoiset, puoli metriä, kulmat pyöristetty; maalien kohdalla aukko.
	var bcol := Color(0.97, 0.97, 0.95)
	var cc := CORNER
	var pts: Array[Vector2] = [Vector2(-RX + cc, -RZ), Vector2(RX - cc, -RZ), Vector2(RX, -RZ + cc), Vector2(RX, -GOAL_HALF - 0.05)]
	_boards(pts, bcol)
	_boards([Vector2(RX, GOAL_HALF + 0.05), Vector2(RX, RZ - cc), Vector2(RX - cc, RZ), Vector2(-RX + cc, RZ), Vector2(-RX, RZ - cc), Vector2(-RX, GOAL_HALF + 0.05)], bcol)
	_boards([Vector2(-RX, -GOAL_HALF - 0.05), Vector2(-RX, -RZ + cc), Vector2(-RX + cc, -RZ)], bcol)
	for sx: float in [-1.0, 1.0]:
		_goal(sx)
	# Penkit takaseinällä.
	for k in 2:
		S.aseta(self, Sali.penkki(3.6, 0.47, Sali.PUU, false), Vector3(-4.0 + k * 8.0, 0, -hz + 0.75))
	_board = Sali.tulostaulu(TEAM[0], TEAM[1], ["0", "0"], "PELI", _kello_teksti())
	_board.scale = Vector3.ONE * 1.12
	S.aseta(self, _board, Vector3(0, 3.42, -hz))
	_update_board()
	var seura := B.sign_plate(self, "VAALAN KARHU", Color(0.96, 0.78, 0.08), Color(0.08, 0.08, 0.08), 0.3, 44, Color(0.08, 0.08, 0.08), "lihava", {"laji": Kyltit.EMALI})
	Kyltit.skaalaa(seura, 0.6 / float(seura.get_meta("height")))
	seura.position = Vector3(-9.6, 3.35, -hz + Kyltit.seinasta(seura))
	S.yhdista(self)
	# Katsojat penkeillä (yhdistämisen jälkeen: hahmot eivät kuulu yhteiseen verkkoon).
	var looks: Array = [{"model": "female", "shirt": Color(0.75, 0.3, 0.5), "pants": Color(0.2, 0.25, 0.45), "hair_color": Color(0.5, 0.3, 0.12)},
		{"model": "male", "shirt": Color(0.2, 0.45, 0.3), "pants": Color(0.25, 0.25, 0.28), "hair_color": Color(0.2, 0.15, 0.1)},
		{"model": "male", "shirt": Color(0.5, 0.5, 0.55), "pants": Color(0.15, 0.2, 0.35), "hair_color": Color(0.75, 0.65, 0.4)},
		{"model": "female", "shirt": Color(0.9, 0.85, 0.5), "pants": Color(0.3, 0.2, 0.2), "hair_color": Color(0.85, 0.75, 0.45)}]
	for k in looks.size():
		var holder := Node3D.new()
		holder.position = Vector3([-5.0, -3.6, 3.2, 4.6][k], 0.0, -hz + 0.78)
		holder.rotation.y = PI
		add_child(holder)
		var c: Node3D = Looks.make(holder, looks[k])
		c.position = Vector3(0, 0.02, 0)
		c.play("Sitting_Idle", 0.0)
		_crowd.append(c)


func _kello_teksti() -> String:
	return "%d:%02d" % [int(ceilf(_t)) / 60, int(ceilf(_t)) % 60]


func _update_board() -> void:
	var t: Dictionary = _board.get_meta("tekstit")
	(t.oma as Label3D).text = str(_score[0])
	(t.vieras as Label3D).text = str(_score[1])
	(t.aika as Label3D).text = _kello_teksti()


func _line(a: Vector2, b: Vector2, col: Color, w: float) -> void:
	var d := b - a
	var m := B.mesh(self, B.boxm(Vector3(d.length(), 0.004, w)), Vector3((a.x + b.x) * 0.5, 0.006, (a.y + b.y) * 0.5), col, Vector3(0, -rad_to_deg(atan2(d.y, d.x)), 0))
	(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _circle(c: Vector2, r: float, col: Color) -> void:
	for k in 24:
		var a0 := TAU * k / 24.0
		var a1 := TAU * (k + 1) / 24.0
		_line(c + Vector2(cos(a0), sin(a0)) * r, c + Vector2(cos(a1), sin(a1)) * r, col, 0.06)


## Kaukalon laita pisteiden välissä: valkoiset muovilevyt parin metrin paloina, sininen pyöreä yläreuna, saumoissa liitosrauta ja
## tukijalka ulkopuolella. Viisto kulma (pelin törmäysraja, CORNER) piirretään loivana kaarena, joka kulkee viisteen päiden kautta
## ja pullistuu ulospäin KAARI metriä: oikean kaukalon kulmapala on kaareva, eikä laita ole missään törmäysrajan sisäpuolella.
func _boards(pts: Array, col: Color) -> void:
	const KAARI := 0.13
	var sini := K.emali(Color(0.12, 0.3, 0.6))
	var valk := K.emali(col)
	var rauta := Color(0.66, 0.68, 0.7)
	var e := S.Era.new()
	var tie: Array[Vector2] = []
	var suora: Array[bool] = []
	tie.append(pts[0])
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var d := b - a
		if absf(d.x) > 0.01 and absf(d.y) > 0.01:
			var ulos := Vector2(d.y, -d.x).normalized()
			if ulos.dot((a + b) * 0.5) < 0.0:
				ulos = -ulos
			for k in range(1, 5):
				var t := k / 4.0
				tie.append(a.lerp(b, t) + ulos * KAARI * 4.0 * t * (1.0 - t))
				suora.append(false)
		else:
			tie.append(b)
			suora.append(true)
	for i in tie.size() - 1:
		var a := tie[i]
		var b := tie[i + 1]
		var d := b - a
		var ulos := Vector2(d.y, -d.x).normalized()
		if ulos.dot((a + b) * 0.5) < 0.0:
			ulos = -ulos
		var kulma := -rad_to_deg(atan2(d.y, d.x))
		var m := (a + b) * 0.5 + ulos * 0.03
		var a3 := Vector3(a.x + ulos.x * 0.03, 0.495, a.y + ulos.y * 0.03)
		var b3 := Vector3(b.x + ulos.x * 0.03, 0.495, b.y + ulos.y * 0.03)
		S.laatikko(self, Vector3(d.length() + 0.04, 0.48, 0.05), Vector3(m.x, 0.24, m.y), valk, Vector3(0, kulma, 0))
		K.putki(self, a3, b3, 0.034, sini, 10)
		S.osa(self, B.sphere(0.034, 10), b3, sini)
		if i == 0:
			S.osa(self, B.sphere(0.034, 10), a3, sini)
		if not suora[i]:
			continue
		var kpl := maxi(1, roundi(d.length() / 2.0))
		for k in kpl + 1:
			var q := a.lerp(b, float(k) / kpl) + ulos * 0.03
			if k > 0 and k < kpl:
				e.laatikko(Vector3(0.008, 0.455, 0.054), Vector3(q.x, 0.25, q.y), Color(0.6, 0.62, 0.64), Vector3(0, kulma, 0))
			if absf(q.y) < GOAL_HALF + 0.3 and absf(q.x) > RX - 0.1:
				continue  # maalin vieressä ei tukea: se jäisi maalin sivuverkon viereen
			# Liitosrauta levyn ulkopinnassa, vino tuki ja kumitassu lattialla.
			e.laatikko(Vector3(0.1, 0.3, 0.012), Vector3(q.x + ulos.x * 0.03, 0.27, q.y + ulos.y * 0.03), rauta, Vector3(0, kulma, 0))
			var yla := Vector3(q.x + ulos.x * 0.04, 0.36, q.y + ulos.y * 0.04)
			var ala := Vector3(q.x + ulos.x * 0.27, 0.025, q.y + ulos.y * 0.27)
			var v := ala - yla
			e.b.add(B.boxm(Vector3(0.026, v.length(), 0.026)), Transform3D(Basis(Quaternion(Vector3.UP, v.normalized())), (yla + ala) * 0.5), rauta)
			e.laatikko(Vector3(0.07, 0.014, 0.3), Vector3(q.x + ulos.x * 0.17, 0.007, q.y + ulos.y * 0.17), Color(0.16, 0.17, 0.19), Vector3(0, kulma, 0))
	e.valmis(self, "Laidan osat")


## Maali päätylaidan aukossa: punainen putkikehikko ja valkoinen verkko (liikuntasali.gd). Suu kenttään päin, syvyys 0,7 m laidan taakse.
func _goal(sx: float) -> void:
	S.aseta(self, Sali.salibandymaali(GOAL_HALF, GOAL_H), Vector3(sx * RX, 0, 0), Vector3(-sx, 0, 0))


# --- Pelaajat ---------------------------------------------------------------------------------------------------------

func _build_players() -> void:
	var hair := [Color(0.5, 0.35, 0.15), Color(0.15, 0.1, 0.08), Color(0.8, 0.7, 0.4), Color(0.3, 0.2, 0.1), Color(0.6, 0.3, 0.1), Color(0.1, 0.1, 0.1)]
	for team in 2:
		for k in 3:
			var i := team * 3 + k
			var skin := Color(1.0, 0.86, 0.76)
			var look := {"model": "male", "shirt": TEAM_COL[team], "pants": Color(0.08, 0.08, 0.1) if team == 0 else Color(0.12, 0.16, 0.4),
				"shoes": Color(0.95, 0.95, 0.95), "shoe": "lenkkari", "hair_color": hair[i], "height": [1.8, 1.86, 1.74, 1.82, 1.77, 1.9][i], "stripes": false,
				"shorts_y": 0.56, "sleeve_x": 0.3, "bare_skin": skin, "skin": skin}
			if i == 0:
				# Pelaaja omana itsenään (tukka ja vartalo Looks.PLAYER), mutta Karhun peliasussa ilman lippistä.
				look.merge({"hair": Looks.PLAYER.hair, "hair_color": Looks.PLAYER_HAIR, "height": Looks.PLAYER.height, "belly": Looks.PLAYER.belly,
					"sag": Looks.PLAYER.sag, "bulk": Looks.PLAYER.bulk, "shoulders": Looks.PLAYER.shoulders}, true)
				look.merge(Looks.PLAYER_PARTA, true)
			var root := Node3D.new()
			add_child(root)
			var c: Node3D = Looks.make(root, look)
			# Pelinumero selässä (kyltti ei ole seinässä vaan paidassa: pelkkä numero kankaalla).
			var stick := Node3D.new()
			stick.position = STICK_T
			c.add_child(stick)
			var shaft := STICK_B - STICK_T
			B.tube(stick, Vector3.ZERO, shaft, 0.013, Color(0.1, 0.1, 0.12) if team == 0 else Color(0.92, 0.92, 0.9))
			B.tube(stick, Vector3.ZERO, shaft * 0.22, 0.016, Color(0.85, 0.85, 0.8) if team == 0 else Color(0.15, 0.15, 0.18))  # grippi
			for lr: String in ["_l", "_r"]:
				var ote := {"sivuava": true}
				var grip: Dictionary = Ote.solve(c, lr, 0.016, ote, Ote.fit(c, lr, 0.016, ote))
				if not grip.is_empty():
					c.set_grip(lr, grip.rots)
			var blade := B.mesh(stick, B.boxm(Vector3(0.26, 0.075, 0.016)), shaft + Vector3(-0.1, 0.02, -0.03), TEAM_COL[team].lightened(0.1), Vector3(0, 12, 0))
			blade.set_meta("lapa", true)
			var mark: MeshInstance3D = null
			if i == 0:  # pelaajan merkki: keltainen rengas jaloissa
				mark = MeshInstance3D.new()
				var tm := TorusMesh.new()
				tm.inner_radius = 0.5
				tm.outer_radius = 0.58
				mark.mesh = tm
				var mm := StandardMaterial3D.new()
				mm.albedo_color = Color(0.3, 1.0, 0.4, 0.9)
				mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mark.material_override = mm
				mark.scale = Vector3(1, 0.05, 1)
				mark.position = Vector3(0, 0.02, 0)
				mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root.add_child(mark)
			_pl.append({"i": i, "team": team, "k": k, "root": root, "c": c, "stick": stick, "p": Vector2.ZERO, "v": Vector2.ZERO,
				"face": Vector2(1.0 if team == 0 else -1.0, 0.0), "user": i == 0, "role": ["k", "h", "p"][k], "steal_cd": 0.0, "stun": 0.0, "swing": 0.0,
				"carry_t": 0.0, "nopick": 0.0, "anim": "", "think": 0.0, "name": NAMES[team][k]})


func _kickoff(team: int) -> void:
	_kick = team
	for pl: Dictionary in _pl:
		var s: Vector2 = START[int(pl.k)]
		pl.p = s if int(pl.team) == 0 else Vector2(-s.x, -s.y)
		if int(pl.team) != team and int(pl.k) == 0:
			pl.p.x += 1.8 * (-1.0 if int(pl.team) == 0 else 1.0)  # vastustaja keskiympyrän ulkopuolelle
		pl.v = Vector2.ZERO
		pl.face = Vector2(1.0 if int(pl.team) == 0 else -1.0, 0.0)
		pl.stun = 0.0
		pl.carry_t = 0.0
		pl.steal_cd = 1.0
		pl.nopick = 0.0
	var kp: Dictionary = _pl[team * 3]
	var kf: Vector2 = kp.face
	kp.p = -(kf * 0.66 + Vector2(-kf.y, kf.x) * 0.26)
	_ball.p = Vector2.ZERO
	_ball.owner = team * 3
	_ball.v = Vector2.ZERO
	_ball.cd = 0.0
	_ball.last = -1
	_ball.air = 0.0
	_sync_nodes(0.0)


func _sfx(n: String, db := 0.0, pitch := 1.0) -> void:
	if not headless_fast:
		Sfx.play(n, db, pitch)


func _palaute(kohta: String) -> void:
	if not headless_fast:
		Sfx.palaute(kohta)


## Kaukalon viistetty kulma: piste takaisin kulmalaidan sisäpuolelle (r = kappaleen säde).
func _corner(p: Vector2, r: float) -> Vector2:
	var lim := RX + RZ - CORNER - r * 1.414
	var over := absf(p.x) + absf(p.y) - lim
	if over > 0.0:
		p.x -= signf(p.x) * over * 0.5
		p.y -= signf(p.y) * over * 0.5
	return p


## Tasapainon simulointi (testi): matches ottelua tekoälyllä ilman piirtoa, palauttaa tulokset [[karhu, uitto], ...].
func simulate(matches: int, dt := 1.0 / 60.0) -> Array:
	var out: Array = []
	var b0 := bot
	bot = true
	headless_fast = true
	for m in matches:
		_score = [0, 0]
		_t = MATCH_S
		_kickoff(m % 2)
		_phase = "peli"
		while _t > 0.0:
			if _phase == "maali":
				_kickoff(_kick)
				_phase = "peli"
			_t -= dt
			_step(dt)
		out.append(_score.duplicate())
	bot = b0
	headless_fast = false
	_score = [0, 0]
	_t = MATCH_S
	_stats = {"maalit": 0, "syotot": 0, "riistot": 0, "laukaukset": 0}
	_phase = "alku"
	_pt = 0.0
	_kickoff(0)
	_update_board()
	return out


# --- Kulku ------------------------------------------------------------------------------------------------------------

func _say(t: String, secs := 3.0) -> void:
	_narr = t
	_narr_t = secs


func _process(delta: float) -> void:
	if _done:
		return
	tick(delta)


## Yksi askel (testi kutsuu suoraan nopeutettuun simulointiin).
func tick(delta: float) -> void:
	_narr_t -= delta
	_pt += delta
	if not bot and not auto and Lopetus.pyydetty(_phase != "loppu"):
		_end(_phase != "loppu")
		return
	match _phase:
		"alku":
			if _pt > 2.2:
				_phase = "peli"
				_pt = 0.0
				_sfx("alert", -8.0, 1.5)
		"maali":
			for pl: Dictionary in _pl:
				pl.v = (pl.v as Vector2).move_toward(Vector2.ZERO, 10.0 * delta)
				pl.p += (pl.v as Vector2) * delta
			if _pt > 2.0:
				_kickoff(_kick)
				_phase = "peli"
				_pt = 0.0
		"peli":
			_t -= delta
			Sfx.aika(_t)
			if ceilf(_t) != ceilf(_t + delta) and not headless_fast:  # seinätaulun kello sekunnin välein
				_update_board()
			_step(delta)
			if _t <= 0.0:
				_t = 0.0
				_phase = "loppu"
				_pt = 0.0
				_sfx("alert", -6.0, 1.2)
				if _score[0] > _score[1] and not headless_fast:
					Riemu.juhli(self, _pl.filter(func(q: Dictionary) -> bool: return int(q.team) == 0).map(func(q: Dictionary) -> Node3D: return q.c) + _crowd, 3, 4.0)
				_palaute("voitto" if _score[0] > _score[1] else ("onnistuminen" if _score[0] == _score[1] else "havio"))
		"loppu":
			for pl: Dictionary in _pl:
				pl.v = (pl.v as Vector2).move_toward(Vector2.ZERO, 10.0 * delta)
			if (bot and _pt > 0.8) or (not bot and not auto and _pt > 1.2 and Input.is_action_just_pressed("interact")):
				_end(false)
				return
	_sync_nodes(delta)
	_place_cam(delta * 3.0)
	_update_keys()
	_hud.queue_redraw()


func _dir(team: int) -> float:
	return 1.0 if team == 0 else -1.0


func _step(delta: float) -> void:
	_call_t = maxf(0.0, _call_t - delta)
	var human: bool = not bot
	for pl: Dictionary in _pl:
		pl.steal_cd = maxf(0.0, float(pl.steal_cd) - delta)
		pl.stun = maxf(0.0, float(pl.stun) - delta)
		pl.swing = maxf(0.0, float(pl.swing) - delta)
		pl.nopick = maxf(0.0, float(pl.nopick) - delta)
		pl.think = maxf(0.0, float(pl.think) - delta)
		var want := Vector2.ZERO
		if bool(pl.user) and human:
			var d := test_move
			if not auto:
				d = Vector2(Input.get_action_strength("right") - Input.get_action_strength("left"), Input.get_action_strength("back") - Input.get_action_strength("forward"))
			var sp := RUN
			if d.length() > 0.1 and (Input.is_action_pressed("sprint") and not auto) and _stamina > 1.0:
				sp = SPRINT
				_stamina = maxf(0.0, _stamina - 22.0 * delta)
			else:
				_stamina = minf(100.0, _stamina + 9.0 * delta)
			want = d.limit_length(1.0) * sp
			if not auto:
				if Input.is_action_just_pressed("interact"):
					press("interact")
				if Input.is_action_just_pressed("jump"):
					press("jump")
		else:
			var tgt := _ai(pl, delta)
			var to := tgt - (pl.p as Vector2)
			var sp2: float = AI_RUN[int(pl.team)] if not bool(pl.user) else RUN
			want = to.normalized() * sp2 * clampf(to.length() / 0.8, 0.0, 1.0)
		if int(_ball.owner) == int(pl.i):
			want *= 0.92
			pl.carry_t = float(pl.carry_t) + delta
		else:
			pl.carry_t = 0.0
		if float(pl.stun) > 0.0:
			want = Vector2.ZERO
		pl.v = (pl.v as Vector2).move_toward(want, ACC * delta)
		pl.p = (pl.p as Vector2) + (pl.v as Vector2) * delta
		pl.p.x = clampf(pl.p.x, -RX + PR, RX - PR)
		pl.p.y = clampf(pl.p.y, -RZ + PR, RZ - PR)
		pl.p = _corner(pl.p, PR)
		if (pl.v as Vector2).length() > 0.6:
			pl.face = (pl.face as Vector2).lerp((pl.v as Vector2).normalized(), minf(1.0, 12.0 * delta)).normalized()
		elif int(_ball.owner) == int(pl.i):
			var g := Vector2(RX * _dir(int(pl.team)), 0.0) - (pl.p as Vector2)
			pl.face = (pl.face as Vector2).lerp(g.normalized(), minf(1.0, 6.0 * delta)).normalized()
	# Pelaajat eivät mene toistensa läpi.
	for a in _pl.size():
		for b in range(a + 1, _pl.size()):
			var d2: Vector2 = (_pl[b].p as Vector2) - (_pl[a].p as Vector2)
			var l := d2.length()
			if l < PR * 2.0 and l > 0.001:
				var push := d2 / l * (PR * 2.0 - l) * 0.5
				_pl[a].p = _corner((_pl[a].p as Vector2) - push, PR)
				_pl[b].p = _corner((_pl[b].p as Vector2) + push, PR)
	_ball_step(delta)


func _blade(pl: Dictionary) -> Vector2:
	var f: Vector2 = pl.face
	var r := Vector2(-f.y, f.x)  # oikea (ylhäältä katsoen, +Z alas)
	return (pl.p as Vector2) + f * 0.66 + r * 0.26


func _ball_step(delta: float) -> void:
	_ball.cd = maxf(0.0, float(_ball.cd) - delta)
	_ball.air = maxf(0.0, float(_ball.air) - delta)
	var o := int(_ball.owner)
	if o >= 0:
		var bp := _blade(_pl[o])
		bp.x = clampf(bp.x, -RX + BALL_R, RX - BALL_R)
		bp.y = clampf(bp.y, -RZ + BALL_R, RZ - BALL_R)
		_ball.p = _corner(bp, BALL_R)
		_ball.v = _pl[o].v
		return
	var p: Vector2 = _ball.p
	var v: Vector2 = _ball.v
	v = v.move_toward(Vector2.ZERO, 2.6 * delta)
	p += v * delta
	# Maali tai laita.
	if absf(p.x) > RX - BALL_R:
		if absf(p.y) < GOAL_HALF - BALL_R * 0.5 and signf(v.x) == signf(p.x):
			if absf(p.x) > RX + 0.15:
				_goal_scored(0 if p.x > 0.0 else 1)
				_ball.p = Vector2(signf(p.x) * (RX + 0.35), p.y)
				_ball.v = Vector2.ZERO
				return
		else:
			p.x = signf(p.x) * (RX - BALL_R)
			v.x = -v.x * 0.62
			if v.length() > 3.0:
				_sfx("step_wood", -12.0, 1.5)
	if absf(p.y) > RZ - BALL_R:
		p.y = signf(p.y) * (RZ - BALL_R)
		v.y = -v.y * 0.62
		if v.length() > 3.0:
			_sfx("step_wood", -12.0, 1.5)
	var pc := _corner(p, BALL_R)
	if pc != p:
		var n2 := Vector2(signf(p.x), signf(p.y)).normalized()
		if v.dot(n2) > 0.0:
			v = v.bounce(n2) * 0.62
			if v.length() > 3.0:
				_sfx("step_wood", -12.0, 1.5)
		p = pc
	_ball.p = p
	_ball.v = v
	# Poiminta tai torjunta.
	var best := -1
	var bd := 0.62
	for pl: Dictionary in _pl:
		if float(pl.stun) > 0.0 or float(pl.nopick) > 0.0 or (int(pl.i) == int(_ball.last) and float(_ball.cd) > 0.0):
			continue
		var d := (_blade(pl) - p).length()
		d = minf(d, ((pl.p as Vector2) - p).length())
		if d < bd:
			bd = d
			best = int(pl.i)
	if best >= 0:
		var sp := v.length()
		if sp > 13.0 and _rng.randf() < 0.45:
			# Kova laukaus kimpoaa jalasta tai mailasta.
			var n := (p - (_pl[best].p as Vector2)).normalized()
			_ball.v = (v.bounce(n) if n.length() > 0.1 else -v) * 0.4
			_ball.last = best
			_ball.cd = 0.25
			_sfx("step_hard", -10.0, 1.3)
		elif sp <= 13.0 or _rng.randf() < 0.5:
			_take(best)


func _take(i: int) -> void:
	var prev := int(_ball.last)
	_ball.owner = i
	_ball.last = i
	_pl[i].carry_t = 0.0
	_pl[i].think = 0.25
	if bool(_pl[i].user) and prev >= 0 and prev != i and int(_pl[prev].team) == 0:
		_call_t = 0.0


func _nearest_opp(pl: Dictionary) -> Array:
	var best := -1
	var bd := INF
	for q: Dictionary in _pl:
		if int(q.team) != int(pl.team):
			var d := (q.p as Vector2).distance_to(pl.p)
			if d < bd:
				bd = d
				best = int(q.i)
	return [best, bd]


## Onko syöttö- tai laukauslinja vapaa vastustajista (etäisyys viivasta yli r)?
func _lane_clear(a: Vector2, b: Vector2, team: int, r: float) -> bool:
	for q: Dictionary in _pl:
		if int(q.team) == team:
			continue
		var c := Geometry2D.get_closest_point_to_segment(q.p, a, b)
		if c.distance_to(q.p) < r and c.distance_to(a) > 0.5:
			return false
	return true


func _best_mate(pl: Dictionary) -> int:
	var best := -1
	var bs := -INF
	var dir := _dir(int(pl.team))
	for q: Dictionary in _pl:
		if int(q.team) != int(pl.team) or int(q.i) == int(pl.i):
			continue
		if not _lane_clear(pl.p, q.p, int(pl.team), 0.7):
			continue
		var s := ((q.p as Vector2).x - (pl.p as Vector2).x) * dir - absf((q.p as Vector2).distance_to(pl.p) - 5.0) * 0.3 + float(_nearest_opp(q)[1]) * 0.5
		if bool(q.user) and _call_t > 0.0:
			s += 6.0
		if s > bs:
			bs = s
			best = int(q.i)
	return best


## Tekoäly: palauttaa kohdepisteen ja tekee laukaukset, syötöt ja riistot.
func _ai(pl: Dictionary, _delta: float) -> Vector2:
	var team := int(pl.team)
	var dir := _dir(team)
	var goal := Vector2(RX * dir, 0.0)
	var own := Vector2(-RX * dir, 0.0)
	var p: Vector2 = pl.p
	var o := int(_ball.owner)
	var bp: Vector2 = _ball.p
	if o == int(pl.i):
		var d := p.distance_to(goal)
		var no: Array = _nearest_opp(pl)
		if float(pl.think) <= 0.0:
			if d < SHOOT_R and (_lane_clear(bp, goal, team, 0.55) or float(pl.carry_t) > 3.0 or d < 3.2):
				_shoot(int(pl.i))
				return p
			if _call_t > 0.0 and team == 0 and not bool(pl.user) and _lane_clear(bp, _pl[0].p, team, 0.7):
				_pass(int(pl.i), 0)
				return p
			if (float(no[1]) < 1.8 and float(pl.carry_t) > 0.5) or float(pl.carry_t) > 4.2:
				var m := _best_mate(pl)
				if m >= 0:
					_pass(int(pl.i), m)
					return p
				if float(pl.carry_t) > 4.2:
					_shoot(int(pl.i))
					return p
			pl.think = 0.2
		var tgt := goal - Vector2(dir * 1.8, 0.0)
		if int(no[0]) >= 0 and float(no[1]) < 3.2:
			var op: Vector2 = _pl[int(no[0])].p
			if (op.x - p.x) * dir > -0.5:  # vastustaja edessä: kierrä sivulta
				var side := signf(p.y - op.y)
				if side == 0.0:
					side = 1.0 if int(pl.i) % 2 == 0 else -1.0
				if absf(p.y + side * 2.5) > RZ - 1.0:
					side = -side
				tgt = Vector2(p.x + dir * 3.0, clampf(p.y + side * 3.0, -RZ + 0.9, RZ - 0.9))
		return tgt
	var role := String(pl.role)
	if o >= 0 and int(_pl[o].team) == team:
		var cp: Vector2 = _pl[o].p
		var side2 := -1.0 if int(pl.k) == 1 else 1.0
		if absf(cp.y) > 1.0:
			side2 = -signf(cp.y) if role == "h" else side2
		match role:
			"p":
				return Vector2(clampf(cp.x - dir * 5.0, -RX + 2.5, RX - 2.5), cp.y * 0.3)
			"h":
				return Vector2(clampf(maxf(cp.x * dir + 4.0, 3.0) * dir, -RX + 1.6, RX - 1.6), side2 * 2.6)
			_:
				return Vector2(clampf(cp.x + dir * 2.0, -RX + 1.6, RX - 1.6), side2 * 3.0)
	# Vastustajalla tai irtopallo: lähin (tekoälyistä) prässää tai hakee, pakki maalin eteen, muut väliin.
	var target := bp + (_ball.v as Vector2) * 0.25 if o < 0 else (_pl[o].p as Vector2) + (_pl[o].v as Vector2) * 0.15
	var nearest := -1
	var nd := INF
	for q: Dictionary in _pl:
		if int(q.team) != team or (bool(q.user) and not bot):
			continue
		var dd := (q.p as Vector2).distance_to(target) + (1.2 if String(q.role) == "p" and o >= 0 else 0.0)
		if dd < nd:
			nd = dd
			nearest = int(q.i)
	if nearest == int(pl.i):
		if o >= 0 and p.distance_to(_pl[o].p) < STEAL_R - 0.1 and float(pl.steal_cd) <= 0.0:
			_steal(int(pl.i))
		return target
	if role == "p" or (role != "h" and o >= 0):
		var gd := (bp - own)
		return own + gd.normalized() * minf(3.0, gd.length() * 0.5)
	# Merkkaa vapaata vastustajaa syöttölinjalla.
	var mk := Vector2(clampf(bp.x - dir * 2.0, -RX + 1.5, RX - 1.5), -signf(bp.y if absf(bp.y) > 0.5 else 1.0) * 2.4)
	for q: Dictionary in _pl:
		if int(q.team) != team and int(q.i) != o and String(q.role) != "p":
			mk = (q.p as Vector2).lerp(bp, 0.3)
			break
	return mk


func _shoot(i: int) -> void:
	var pl: Dictionary = _pl[i]
	if int(_ball.owner) != i:
		return
	var dir := _dir(int(pl.team))
	var d := absf(RX * dir - (pl.p as Vector2).x)
	var err := (0.22 if bool(pl.user) and not bot else 0.5) * (0.6 + d / 6.0) + (pl.v as Vector2).length() * 0.03
	var aim := Vector2(RX * dir + dir * 0.4, _rng.randf_range(-GOAL_HALF * 0.6, GOAL_HALF * 0.6) + _rng.randfn(0.0, err))
	var from: Vector2 = _ball.p
	_ball.owner = -1
	_ball.last = i
	_ball.cd = 0.35
	_ball.v = (aim - from).normalized() * (SHOT_V if bool(pl.user) else SHOT_V - 2.0)
	_ball.air = 0.5
	pl.swing = 0.3
	pl.nopick = 0.4
	pl.face = (aim - (pl.p as Vector2)).normalized()
	if bool(pl.user):
		_stats.laukaukset += 1
	_sfx("whoosh", -8.0, 1.3)
	_sfx("step_hard", -6.0, 1.6)


func _pass(i: int, to: int) -> void:
	var pl: Dictionary = _pl[i]
	if int(_ball.owner) != i or to < 0:
		return
	var q: Dictionary = _pl[to]
	var from: Vector2 = _ball.p
	var dist := from.distance_to(q.p)
	var aim := (q.p as Vector2) + (q.v as Vector2) * (dist / PASS_V) * 0.8
	_ball.owner = -1
	_ball.last = i
	_ball.cd = 0.35
	_ball.v = (aim - from).normalized() * PASS_V
	pl.swing = 0.18
	pl.nopick = 0.35
	if bool(pl.user):
		_stats.syotot += 1
	_sfx("step_hard", -10.0, 1.9)


func _steal(i: int) -> bool:
	var pl: Dictionary = _pl[i]
	var o := int(_ball.owner)
	if o < 0 or int(_pl[o].team) == int(pl.team) or float(pl.steal_cd) > 0.0 or float(pl.stun) > 0.0:
		return false
	if (pl.p as Vector2).distance_to(_pl[o].p) > STEAL_R:
		return false
	pl.swing = 0.2
	var chance := 0.55 if bool(pl.user) and not bot else 0.3
	if steal_force >= 0.0:
		chance = steal_force
	if _rng.randf() < chance:
		_pl[o].stun = 0.35
		_pl[o].nopick = 0.7
		_take(i)
		_ball.last = i
		pl.steal_cd = 0.4
		if bool(pl.user):
			_stats.riistot += 1
			_say("Riisto!", 1.2)
		_sfx("step_hard", -8.0, 1.1)
		return true
	pl.steal_cd = 0.9
	pl.stun = 0.15
	_sfx("step_wood", -12.0, 1.8)
	return false


var steal_force := -1.0  # testi: riiston onnistumisen todennäköisyys


func _goal_scored(team: int) -> void:
	_score[team] += 1
	var scorer := int(_ball.last)
	var nimi := "Oma maali" if scorer < 0 or int(_pl[scorer].team) != team else String(_pl[scorer].name)
	_last_scorer = nimi
	if scorer == 0 and team == 0 and not bot:
		_stats.maalit += 1
		nimi = "Sinä"
	if scorer == 0 and team == 0 and bot:
		_stats.maalit += 1
	_phase = "maali"
	_pt = 0.0
	_kick = 1 - team
	_update_board()
	_say("MAALI! %s %d – %d %s (%s)" % [TEAM[0], _score[0], _score[1], TEAM[1], nimi], 2.4)
	_palaute("onnistuminen" if team == 0 else "virhe")
	_sfx("aplodit", -8.0)
	_sfx("alert", -10.0, 1.5)
	if not headless_fast:
		for pl: Dictionary in _pl:
			if int(pl.team) == team:
				(pl.c as Node3D).play("Jump", 0.1)
				pl.anim = "Jump"
		for c in _crowd:
			c.play("Sitting_Talking", 0.2)
		if team == 0:
			Riemu.juhli(self, _crowd, 2, 1.9, false)


## Näppäin: toiminto = laukaus tai riisto, hyppy = syöttö tai syötön pyyntö.
func press(a: String) -> void:
	if _phase != "peli":
		return
	var pl: Dictionary = _pl[0]
	if a == "interact":
		if int(_ball.owner) == 0:
			_shoot(0)
		else:
			_steal(0)
	elif a == "jump":
		if int(_ball.owner) == 0:
			# Syöttö kulkusuunnan puoleiselle kaverille (ilman suuntaa paremmin sijoittuneelle).
			var best := -1
			var bs := -INF
			for q: Dictionary in _pl:
				if int(q.team) != 0 or int(q.i) == 0:
					continue
				var to := ((q.p as Vector2) - (pl.p as Vector2))
				var s := (pl.face as Vector2).dot(to.normalized()) * 2.0 + (0.8 if _lane_clear(pl.p, q.p, 0, 0.7) else 0.0) - to.length() * 0.05
				if s > bs:
					bs = s
					best = int(q.i)
			_pass(0, best)
		else:
			_call_t = 1.6
			if int(_ball.owner) > 0 and int(_ball.owner) < 3:
				_say("Syötä!", 1.0)


# --- Näkymä -----------------------------------------------------------------------------------------------------------

func _sync_nodes(delta: float) -> void:
	for pl: Dictionary in _pl:
		var root: Node3D = pl.root
		var p: Vector2 = pl.p
		root.position = Vector3(p.x, 0.0, p.y)
		var f: Vector2 = pl.face
		root.rotation.y = B.yaw_to(Vector3(f.x, 0, f.y))
		if headless_fast:
			continue
		var c: Node3D = pl.c
		var sp := (pl.v as Vector2).length()
		var an := "Idle" if sp < 0.9 else ("Sprint" if sp > 5.3 else "Jog_Fwd")
		if _phase == "maali" and String(pl.anim) == "Jump":
			an = "Jump"
		if an != String(pl.anim):
			pl.anim = an
			c.play(an, 0.15)
		# Maila: heilautus laukauksessa ja syötössä, kädet mailan varressa.
		var stick: Node3D = pl.stick
		var sw := float(pl.swing)
		stick.rotation.y = 0.0 if sw <= 0.0 else sin(clampf(sw / 0.3, 0.0, 1.0) * PI) * -0.9
		stick.rotation.x = 0.0 if sw <= 0.0 else sin(clampf(sw / 0.3, 0.0, 1.0) * PI) * 0.25
		var shaft: Vector3 = stick.basis * (STICK_B - STICK_T)
		var top := STICK_T + shaft * 0.03
		var low := STICK_T + shaft * 0.3
		# IK vie ranteen kohteeseen: ranne jää kämmenen mitan (PALM) verran varresta olkapäähän päin, jotta nyrkki osuu varteen.
		for hk: Array in [["_l", top, -0.5], ["_r", low, 0.5]]:
			var lr: String = hk[0]
			var sh: Vector3 = c.bone_position("upperarm" + lr)
			var tp: Vector3 = hk[1]
			c.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, tp - (tp - sh).normalized() * PALM, sh + Vector3(float(hk[2]), -0.35, 0.2))
	var bp: Vector2 = _ball.p
	var lift := sin(clampf(float(_ball.air) / 0.5, 0.0, 1.0) * PI) * 0.3 if int(_ball.owner) < 0 else 0.0
	_ball_n.position = Vector3(bp.x, BALL_R + lift, bp.y)
	if delta > 0.0:
		_ball_n.rotate_x((_ball.v as Vector2).y * delta / BALL_R * 0.5)
		_ball_n.rotate_z(-(_ball.v as Vector2).x * delta / BALL_R * 0.5)
	_ring.position = Vector3(bp.x, 0.012, bp.y)
	_ring.visible = absf(bp.x) < RX + 0.1


## Kamera sivulta ylhäältä: seuraa palloa pituussuunnassa niin, että koko kaukalon leveys (lähi- ja takalaita) näkyy.
func _place_cam(w: float) -> void:
	if _cam_fixed:
		return
	var bx := clampf((_ball.p as Vector2).x * 0.8, -CAM_PAN, CAM_PAN)
	_cam_x = lerpf(_cam_x, bx, clampf(w, 0.0, 1.0))
	_cam.look_at_from_position(to_global(Vector3(_cam_x, 0.0, _cam_tz) + CAM_DIR * _cam_d), to_global(Vector3(_cam_x, 0.0, _cam_tz)), Vector3.UP)


## Rajaus lasketaan: takalaidan yläreuna tulostaulun alle (16 % ruudun korkeudesta) ja etulaidan alareuna näppäinohjeen
## ylle (90 %). Haetaan kameran etäisyys ja tähtäyspisteen z, joilla projektiot osuvat lähimmäs.
func _frame_cam() -> void:
	var h := float(get_viewport().get_visible_rect().size.y)
	var best := INF
	for di in 60:
		var d := 9.0 + di * 0.25
		for zi in 40:
			var tz := -2.0 + zi * 0.1
			_cam.look_at_from_position(to_global(Vector3(0, 0, tz) + CAM_DIR * d), to_global(Vector3(0, 0, tz)), Vector3.UP)
			var far_y := _cam.unproject_position(to_global(Vector3(0, 0.5, -RZ))).y
			var near_y := _cam.unproject_position(to_global(Vector3(0, 0.0, RZ))).y
			var err := absf(far_y - h * 0.16) + absf(near_y - h * 0.9)
			if err < best:
				best = err
				_cam_d = d
				_cam_tz = tz


func _update_keys() -> void:
	if not _hud.visible:
		_keys.set_text("")
	elif _phase == "loppu":
		_keys.set_text("%s jatka" % Settings.cap("interact"))
	elif int(_ball.owner) == 0:
		_keys.set_text("%s laukaus   %s syöttö   %s juoksu   %s lopeta" % [Settings.cap("interact"), Settings.cap("jump"), Settings.cap("sprint"), Lopetus.cap()])
	else:
		_keys.set_text("%s riisto   %s pyydä syöttöä   %s juoksu   %s lopeta" % [Settings.cap("interact"), Settings.cap("jump"), Settings.cap("sprint"), Lopetus.cap()])


func _font() -> Font:
	return ThemeDB.fallback_font


func _panel(r: Rect2, border := Color(1, 1, 1, 0.16)) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.09, 0.88)
	sb.set_corner_radius_all(10)
	sb.border_color = border
	sb.set_border_width_all(2)
	_hud.draw_style_box(sb, r)


func _draw_hud() -> void:
	var sz := _hud.size
	var f := _font()
	var cream := Color(0.95, 0.94, 0.88)
	var gold := Color(1.0, 0.9, 0.6)
	# Tulos ja kello.
	var sr := Rect2(sz.x * 0.5 - 190.0, 12.0, 380.0, 50.0)
	_panel(sr)
	_hud.draw_rect(Rect2(sr.position + Vector2(12, 13), Vector2(16, 24)), TEAM_COL[0])
	_hud.draw_rect(Rect2(sr.end - Vector2(28, 37), Vector2(16, 24)), TEAM_COL[1])
	_hud.draw_string(f, sr.position + Vector2(36, 33), TEAM[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, cream)
	_hud.draw_string(f, sr.position + Vector2(0, 35), "%d – %d" % [_score[0], _score[1]], HORIZONTAL_ALIGNMENT_CENTER, sr.size.x, 26, gold)
	_hud.draw_string(f, sr.position + Vector2(0, 33), TEAM[1], HORIZONTAL_ALIGNMENT_RIGHT, sr.size.x - 36.0, 19, cream)
	var tr := Rect2(sz.x * 0.5 - 44.0, 66.0, 88.0, 28.0)
	_panel(tr)
	var secs := ceili(_t)
	_hud.draw_string(f, tr.position + Vector2(0, 21), "%d.%02d" % [secs / 60, secs % 60], HORIZONTAL_ALIGNMENT_CENTER, tr.size.x, 17, cream if _t > 20.0 else Color(1.0, 0.5, 0.4))
	# Pelaajan merkki ja kunto.
	var head: Vector3 = (_pl[0].root as Node3D).global_position + Vector3(0, 2.05, 0)
	if not _cam.is_position_behind(head):
		var sp := _cam.unproject_position(head)
		_hud.draw_colored_polygon(PackedVector2Array([sp + Vector2(-9, -16), sp + Vector2(9, -16), sp + Vector2(0, -2)]), Color(0.3, 1.0, 0.4))
		_hud.draw_string(f, sp + Vector2(-30, -22), "SINÄ", HORIZONTAL_ALIGNMENT_CENTER, 60, 14, Color(0.3, 1.0, 0.4))
	var kr := Rect2(16.0, 14.0, 150.0, 40.0)
	_panel(kr)
	_hud.draw_string(f, kr.position + Vector2(10, 17), "Kunto", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, cream)
	_hud.draw_rect(Rect2(kr.position + Vector2(10, 23), Vector2(130, 9)), Color(0.2, 0.2, 0.22))
	_hud.draw_rect(Rect2(kr.position + Vector2(10, 23), Vector2(130 * _stamina / 100.0, 9)), Color(0.4, 0.8, 0.45) if _stamina > 25.0 else Color(0.9, 0.4, 0.3))
	if _narr_t > 0.0 and _narr != "" and _phase != "loppu":
		var big := _phase == "maali"
		var fs := 26 if big else 18
		var nw := minf(sz.x - 80.0, f.get_string_size(_narr, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 48.0)
		var nr := Rect2((sz.x - nw) * 0.5, 104.0, nw, 50.0 if big else 38.0)
		_panel(nr, gold)
		_hud.draw_string(f, nr.position + Vector2(0, 34 if big else 26), _narr, HORIZONTAL_ALIGNMENT_CENTER, nw, fs, cream)
	if _phase == "loppu":
		var cw := 560.0
		var er := Rect2((sz.x - cw) * 0.5, sz.y * 0.28, cw, 210.0)
		_panel(er)
		var title := "VOITTO!" if _score[0] > _score[1] else ("TASAPELI" if _score[0] == _score[1] else "TAPPIO")
		_hud.draw_string(f, er.position + Vector2(0, 42), title, HORIZONTAL_ALIGNMENT_CENTER, cw, 26, gold)
		var rows: Array[String] = ["%s %d – %d %s" % [TEAM[0], _score[0], _score[1], TEAM[1]],
			"Omat maalit %d · laukaukset %d · syötöt %d · riistot %d" % [_stats.maalit, _stats.laukaukset, _stats.syotot, _stats.riistot], "",
			"Jarkko: \"Hyvä vuoro! Tuu huomennakin.\"" if _score[0] >= _score[1] else "Jarkko: \"Ei se mitään. Huomenna uusiksi.\""]
		for i in rows.size():
			_hud.draw_string(f, er.position + Vector2(0, 82 + i * 30.0), rows[i], HORIZONTAL_ALIGNMENT_CENTER, cw, 18 if i == 0 else 16, cream if i < 3 else Color(0.75, 0.85, 1.0))


func result() -> Dictionary:
	return {"quit": false, "omat": _score[0], "vieraat": _score[1], "voitto": _score[0] > _score[1], "tasan": _score[0] == _score[1],
		"maalit": _stats.maalit, "syotot": _stats.syotot, "riistot": _stats.riistot, "laukaukset": _stats.laukaukset}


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
	return {"phase": _phase, "t": _t, "score": _score.duplicate(), "owner": int(_ball.owner), "ball": _ball.p, "ball_v": _ball.v, "stamina": _stamina,
		"narr": _narr, "call": _call_t, "stats": _stats.duplicate()}


func players() -> Array:
	return _pl


func cam() -> Camera3D:
	return _cam


func set_hud(v: bool) -> void:
	_hud.visible = v


func set_cam(pos: Vector3, target: Vector3, up := Vector3.UP) -> void:
	_cam_fixed = true
	_cam.look_at_from_position(to_global(pos), to_global(target), up)


func free_cam() -> void:
	_cam_fixed = false


## Pallo pelaajalle tai irti paikkaan (testi).
func give_ball(i: int, at := Vector2.INF) -> void:
	_ball.owner = i
	_ball.last = i
	_ball.v = Vector2.ZERO
	_ball.cd = 0.0
	if at != Vector2.INF:
		_ball.p = at


func set_player(i: int, p: Vector2, face := Vector2.INF) -> void:
	_pl[i].p = p
	_pl[i].v = Vector2.ZERO
	if face != Vector2.INF:
		_pl[i].face = face.normalized()


func start_play() -> void:
	if _phase == "alku":
		_phase = "peli"
		_pt = 0.0


func set_time(t: float) -> void:
	_t = t


func press_end() -> void:
	if _phase == "loppu":
		_end(false)
