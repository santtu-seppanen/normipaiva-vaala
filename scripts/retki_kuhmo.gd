extends Node3D
## Kuhmon karhukätkö (retket.gd "kuhmo"): taskukohtaus kuten retki_tietokonemuseo.gd. Kävely player_walker.gd:llä.
## Takana puinen kätkö, jonka ikkunasta katsotaan niitylle; edessä penkki ja ikkunan luona [E] aloittaa kuvauksen (karhu_game.gd, tämän solmun
## lapsi: kuvaus(true) istuttaa oppaan penkille). Kameralaudalla lainakamera hernepussin päällä (jarkkari.gd), niityllä kolme syöttiä ja korpit.
## Opas kertoo karhuista ja kuvaamisesta. Paikka ja aikataulut "sanotaan"-muodossa, tarkistettava; kätkö on tyylitelty.
## Paikallinen -Z = takaseinä ja niitty, +Z = ovi ja kamera. Opas katsoo +Z:aan. Penkki: -Z = penkin etupuoli (kasvot ikkunaan päin); penkki on suora,
## tolpat ja rimat samasta mitasta (ei kallistusta).

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Looks := preload("res://scripts/looks.gd")
const Walker := preload("res://scripts/player_walker.gd")
const RetkiMaasto := preload("res://scripts/retki_maasto.gd")
const E := preload("res://scripts/retki_esineet.gd")

const Beast := preload("res://scripts/beast.gd")
const Jarkkari := preload("res://scripts/jarkkari.gd")
const Kiikari := preload("res://scripts/kiikari.gd")
const Korppi := preload("res://scripts/korppi.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Pose := preload("res://scripts/pose.gd")
## Kameran rungon paikka hernepussin varassa ja istujien paikat penkillä (istuin y 0,4725).
const KAMERA := Vector3(0.30, 0.9725, -3.17)
const PELAAJAN_ISTUIN := Vector3(0.30, 0.4725, -2.60)
const OPPAAN_ISTUIN := Vector3(-0.50, 0.4725, -2.60)
## Syötit niityllä: [paikka, säde, puun tai kiven korkeus, puoli (1 = karhu aina oikealta, 0 = tulosuunnasta)]. Karhu syö seisoen kuono tässä.
const KELO := [Vector3(1.00, 0.13, 0.85), Vector3(-1.10, 0.10, -0.95)]  # maapuun päät syötin 2 keskeltä
const SYOTIT := [[Vector3(-3.4, 0, -11.4), 0.34, 0.40, 0], [Vector3(3.7, 0, -9.8), 0.26, 0.34, 1], [Vector3(-8.8, 0, -14.4), 0.55, 0.50, 0]]
const NIITTY := [Color(0.33, 0.35, 0.14), Color(0.52, 0.47, 0.23), 0.0]
const LOGC := Color(0.45, 0.32, 0.2)
const HALF := Vector2(8.0, 6.0)

signal exited
signal acted(kind: String)

var active := false
var busy := false
var walker: CharacterBody3D
var hint := ""
var spot := ""
var legenda: RefCounted
var spots := {
	"ovi": [Vector3(6.4, 0, 4.8), "[E] Ulos: taksille takaisin lähtöpaikkaan"],
	"opas": [Vector3(-3.6, 0, 1.0), "[E] Juttele oppaan kanssa"],
	"kyltti": [Vector3(5.2, 0, 2.0), "[E] Lue infokyltti"],
	"ikkuna": [Vector3(0.0, 0, -2.2), "[E] Kuvaa karhuja ikkunasta"],
}
var _enter_frame := -1
var _guide: Node3D
var _bubble: Label3D
var _bubble_t := 0.0
const BUBBLE_AT := Vector3(-5.6, 0.4, 2.4)  # oppaan vasemmalla lattialla, ei hahmon päällä
const BUBBLE_FAR := 4.5
const GUIDE_LINES := ["Täällä istutaan hiljaa. Karhu tulee hämärässä, sanotaan, ja lähtee jos kuulee kahinaa.",
	"Etsimeen kannattaa saada karhu keskelle. Pystyssä seisova karhu katsoo suoraan kameraan, se on paras kuva.",
	"Kameran kanssa pitää olla selvin päin. Kuppi kädessä kuva tärähtää, ja karhu huomaa.",
	"Yleensä niitylle tulee yksi tai kaksi karhua illassa. Joskus ei yhtään, sanotaan."]
var _line := 0
var _sway_t := 0.0
var _bears: Array[Node3D] = []
var maasto: RefCounted
var kamera: Node3D  # lainakamera laudalla
var korpit: Array[Node3D] = []
var laudan_tavarat: Array[Node3D] = []  # väistyvät, kun valmiit kuvat levitetään laudalle
var _lamppu: OmniLight3D
var _oppaan_paikka := Transform3D()


func _ready() -> void:
	_build()
	walker = Walker.new()
	walker.alusta = "forest"
	walker.position = spots.ovi[0]
	walker.bounds = [Rect2(-HALF.x + 0.6, -HALF.y + 2.6, HALF.x * 2.0 - 1.2, HALF.y * 2.0 - 3.0)]
	add_child(walker)
	RetkiMaasto.kamera(walker)


func enter() -> void:
	active = true
	_enter_frame = Engine.get_process_frames()
	walker.position = spots.ovi[0] + Vector3(-2.6, 0, -0.9)
	walker.rotation.y = B.yaw_to(Vector3(-1, 0, -1))
	walker.visible = true
	walker.activate()


func leave() -> void:
	active = false
	walker.controls_enabled = false


func block_interact() -> void:
	_enter_frame = Engine.get_process_frames()


func say(text: String, t := 3.6) -> void:
	_bubble.text = text
	_bubble_t = t
	_guide.play("Idle_Talking", 0.2)


func next_line() -> String:
	_line = (_line + 1) % GUIDE_LINES.size()
	return GUIDE_LINES[_line]


func _process(delta: float) -> void:
	_bubble_t -= delta
	_sway_t += delta
	if _bubble.text != "" and (_bubble_t <= 0.0 or (active and walker.position.distance_to(_guide.position) > BUBBLE_FAR)):
		_bubble.text = ""
		_guide.play("Idle", 0.3)
	if active and not busy:
		for k in korpit:
			k.animoi(delta)
	for i in _bears.size():  # kaukainen karhu kulkee niityllä
		if not _bears[i].visible:
			continue
		_bears[i].position.x = -3.0 + sin(_sway_t * 0.12 + i * 2.0) * 9.0
		var v := cos(_sway_t * 0.12 + i * 2.0) * 1.08
		_bears[i].phase = "approach"
		_bears[i]._speed = absf(v)
		_bears[i].rotation.y = lerp_angle(_bears[i].rotation.y, -PI / 2.0 * signf(v), 1.0 - exp(-delta * 2.0))
		_bears[i]._animate(delta)
	if not active or busy or not walker.controls_enabled:
		hint = ""
		return
	var p := walker.position
	var best := ""
	var bd := 1.8
	for id in spots:
		var d := Vector2(p.x - spots[id][0].x, p.z - spots[id][0].z).length()
		if d < bd:
			bd = d
			best = id
	hint = ""
	spot = best
	if best == "":
		return
	hint = spots[best][1]
	if best == "ikkuna" and legenda != null and legenda.paras > 0:
		hint = "[E] Kuvaa karhuja ikkunasta (paras kuva %d / 100)" % legenda.paras
	if not Input.is_action_just_pressed("interact") or Engine.get_process_frames() == _enter_frame:
		return
	if best == "ovi":
		exited.emit()
	else:
		acted.emit(best)


# --- Rakennus -------------------------------------------------------------------------------

func _solid(size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	return B.solid(self, size, pos, col)


## Penkki: istuin ja selkänoja, neljä tolppaa. -Z = etupuoli (ikkunaan päin), selkänoja +Z-reunassa.
func _bench(c: Vector3, w: float) -> void:
	var wood := Color(0.5, 0.36, 0.22)
	for i in 3:
		S.puu(self, Vector3(w, 0.045, 0.125), c + Vector3(0, 0.45, -0.135 + i * 0.135), wood.darkened(0.06 * (i % 2)))
	for i in 2:
		S.puu(self, Vector3(w, 0.11, 0.03), c + Vector3(0, 0.66 + i * 0.16, 0.2), wood.darkened(0.08))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var h := 0.43 if sz < 0.0 else 0.9
			S.puu(self, Vector3(0.07, h, 0.06), c + Vector3(sx * (w / 2.0 - 0.1), h / 2.0, sz * 0.165 - 0.002), wood.darkened(0.25))


func _build() -> void:
	# Metsäaukio, pitkospuut kätkölle ja sen takana suoniitty lampineen, jossa karhu kulkee; ympärillä vaaran kuusikko.
	maasto = RetkiMaasto.luo(self, HALF, {"siemen": 11, "kivettomat": [Rect2(-17, -20.5, 32, 15)], "polut": [[[Vector2(13, 6.6), Vector2(6.4, 4.6), Vector2(2.0, 1.6), Vector2(0, -1.2), Vector2(0, -3)], 1.3, RetkiMaasto.POLKU],
			[[Vector2(-4.0, 0.6), Vector2(-1.0, 0.9), Vector2(1.6, 1.2)], 0.9, RetkiMaasto.POLKU]],
		"laikut": [[Vector2(0, -2.6), Vector2(5.2, 1.5), RetkiMaasto.POLKU], [Vector2(-2, -13.5), Vector2(19, 8.0), NIITTY, true]],
		"vedet": [{"alue": Rect2(0.5, -20.0, 11.0, 4.6), "y": -0.16, "syva": Color(0.05, 0.06, 0.05), "lapi": 0.15, "aalto": 0.2, "aallokko": 0.35}],
		"tasainen": [Rect2(-20, -22, 38, 18)], "tyhjat": [Rect2(-5.2, -3.7, 10.4, 2.4)],
		"metsa": {"n": 170, "osuudet": Vector3(0.38, 0.5, 0.12), "h": Vector2(7, 14), "pois": [Rect2(-19, -21.5, 36, 18)]},
		"ruoho": 9.0, "ruoho_h": 0.13, "kukat": [["horsma", Rect2(-8, -2.0, 16, 8), 22]], "varvut": 2400, "kivet": 34})
	# Kätkö: hirsinen takaseinä kuvausaukkoineen, sivuseinät, pylväät ja lautakatto, jonka päällä on turvetta.
	E.hirsiseina(self, Vector3(-5.0, 0, -3.4), Vector3(5.0, 0, -3.4), 2.25, [[4.2, 5.8, 0.9, 1.7]], 5)
	for sx: float in [-1.0, 1.0]:
		E.hirsiseina(self, Vector3(sx * 5.0, 0, -3.4), Vector3(sx * 5.0, 0, -1.95), 2.2, [], 31 + int(sx), 0.22, 0.085)
		E.este(self, Vector3(0.3, 2.2, 1.7), Vector3(sx * 5.0, 1.1, -2.6))
		S.puu(self, Vector3(0.12, 1.0, 0.25), Vector3(sx * 0.835, 1.3, -3.4), LOGC.darkened(0.15))  # aukon pielet
		S.osa(self, B.cyl(0.08, 0.09, 2.36, 12), Vector3(sx * 2.4, 1.18, -1.95), K.puu(LOGC, 1))  # katon pylväät
	E.este(self, Vector3(10.0, 2.2, 0.3), Vector3(0, 1.1, -3.4))
	S.puu(self, Vector3(1.9, 0.05, 0.42), Vector3(0, 0.86, -3.32), LOGC.lightened(0.12))  # kameralauta
	var katto := E.juuri(self, "Katto", Vector3(0, 2.36, -2.95))
	katto.rotation_degrees.x = -6.0
	for i in 5:
		S.osa(katto, B.cyl(0.06, 0.06, 2.6, 10), Vector3(-4.6 + i * 2.3, -0.1, 0), K.puu(LOGC, 1), Vector3(90, 0, 0))
	for i in 17:
		S.puu(katto, Vector3(10.7, 0.03, 0.15), Vector3(0, -0.02, -1.28 + i * 0.16), LOGC.darkened(0.1 + 0.05 * (i % 3)))
	var turve := S.osa(katto, S.pehmuste(Vector3(10.5, 0.13, 2.55), 0.06, 0.03), Vector3(0, 0.06, -0.03),
		B.shader_mat("res://shaders/ground.gdshader", {"color_a": Color(0.2, 0.26, 0.1), "color_b": Color(0.36, 0.36, 0.17), "scale": 1.2, "bump": 0.4}))
	turve.name = "Turve"
	S.puu(katto, Vector3(10.7, 0.15, 0.035), Vector3(0, 0.02, 1.34), LOGC.darkened(0.25))
	_bench(Vector3(0, 0, -2.6), 1.8)
	_sisus()
	_syotit()
	for i in 7:  # pitkospuut polulta kätkölle
		for sx: float in [-0.17, 0.17]:
			S.puu(self, Vector3(0.28, 0.05, 1.1), Vector3(3.4 - i * 0.52 + sx, 0.04, 2.7 - i * 0.62), Color(0.5, 0.46, 0.4).darkened(0.06 * (i % 2)), Vector3(0, 40, 0))
	E.kanto(self, Vector3(-6.2, 0, -1.2), 0.24)
	var bear := Beast.new()
	bear.kind = "karhu"
	bear.position = Vector3(-3, 0, -13.2)
	add_child(bear)
	bear.set_physics_process(false)
	_bears.append(bear)
	# Kyltit (kallistettu kameraa kohti, iso fontti).
	var bg := Color(0.2, 0.14, 0.09)
	var fg := Color(0.98, 0.92, 0.75)
	var edge := Color(0.7, 0.55, 0.35)
	var t1 := B.sign_plate(self, "KARHUKÄTKÖ", bg, fg, 0.34, 72, edge, "funkis", {"laji": Kyltit.PUU, "yksi": true})
	t1.position = Vector3(0, 2.62, -1.56)  # katon otsalaudassa (etupinta z -1,6)
	var info := B.sign_plate(self, "KUHMO\nKarhut kuvattavissa\nhämärässä", bg, fg, 0.34, 62, edge, "funkis", {"laji": Kyltit.PUU, "yksi": true, "otsikko": true})
	info.position = Vector3(5.2, 1.5, 0.9)  # tulopaikan ja kätkön välissä oikealla: ei pelaajan ja kameran välissä
	info.rotation_degrees.x = -35.0
	Kyltit.jaloille(info)
	E.kyltti_este(self, info)
	# Opas (katsoo +Z:aan).
	_guide = Looks.make(self, {"shirt": Color(0.3, 0.38, 0.25), "pants": Color(0.25, 0.22, 0.18),
		"shoes": Color(0.12, 0.1, 0.08), "shoe": "kavelykenka", "hair": "Hair_SimpleParted", "hair_color": Color(0.4, 0.3, 0.2), "height": 1.78})
	_guide.position = Vector3(-3.6, 0, -0.2)
	_guide.rotation.y = B.yaw_to(Vector3(0, 0, 1))
	_guide.play("Idle", 0.0)
	_bubble = B.bubble(self, BUBBLE_AT, Color.WHITE, 0.9)
	var lamp := OmniLight3D.new()
	_lamppu = lamp
	lamp.position = Vector3(0, 3.6, 1.0)
	lamp.light_color = Color(1.0, 0.85, 0.65)
	lamp.light_energy = 1.0
	lamp.omni_range = 12.0
	add_child(lamp)


# --- Kätkön sisus ja niityn syötit ---------------------------------------------------------------------------------------------------

## Kameralaudan tavarat, naamioverkko, kyltti ja penkin pehmusteet.
func _sisus() -> void:
	const LAUTA := 0.885  # kameralaudan yläpinta
	var pussi := Jarkkari.hernepussi()
	pussi.position = Vector3(KAMERA.x, LAUTA, KAMERA.z - 0.20)
	add_child(pussi)
	kamera = Jarkkari.malli()
	kamera.position = KAMERA
	Jarkkari.aseta(kamera, 0.3, 0.5)
	add_child(kamera)
	# Oppaan kiikari, termospullo ja kuppi, filmipurkit ja karhuvihko
	var kiikari := Kiikari.malli()
	kiikari.position = Vector3(-0.60, LAUTA + 0.0235, -3.24)
	kiikari.rotation.y = 0.35
	add_child(kiikari)
	var t := Muoto.new()
	var teras := Kiikari._aine(Color(0.62, 0.64, 0.65), 0.3, 0.7)
	var vihrea := Kiikari._aine(Color(0.10, 0.22, 0.15), 0.45, 0.2)
	t.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(0.041, 0), Vector2(0.043, 0.003), Vector2(0.043, 0.014)], teras, 30)
	t.sorvi(Vector3(0, 0.014, 0), Vector3.UP, [Vector2(0.0425, 0), Vector2(0.0425, 0.180), Vector2(0.0405, 0.186)], vihrea, 30)
	t.sorvi(Vector3(0, 0.200, 0), Vector3.UP, [Vector2(0.0405, 0), Vector2(0.0360, 0.006), Vector2(0.0360, 0.012), Vector2(0.0375, 0.014), Vector2(0.0345, 0.066), Vector2(0.0320, 0.070), Vector2(0, 0.070)], teras, 30)
	var termos := t.solmu(self, "Termos")
	termos.position = Vector3(-0.20, LAUTA, -3.36)
	for i in 3:
		var p := Jarkkari.filmipurkki()
		p.position = Vector3([0.60, 0.645, 0.575][i], LAUTA, [-3.30, -3.27, -3.255][i])
		add_child(p)
	var vihko := S.laatikko(self, Vector3(0.105, 0.008, 0.148), Vector3(-0.36, LAUTA + 0.004, -3.20), Kiikari._aine(Color(0.10, 0.12, 0.30), 0.7), Vector3(0, 12, 0))
	vihko.name = "Karhuvihko"
	var lappu := S.laatikko(self, Vector3(0.060, 0.0012, 0.030), Vector3(-0.362, LAUTA + 0.0086, -3.225), Kiikari._aine(Color(0.90, 0.88, 0.80), 0.8), Vector3(0, 12, 0))
	var kyna := S.osa(self, B.cyl(0.0036, 0.0036, 0.15, 6), Vector3(-0.285, LAUTA + 0.0036, -3.185), Kiikari._aine(Color(0.78, 0.60, 0.12), 0.5), Vector3(90, 30, 0))
	kyna.name = "Kyna"
	laudan_tavarat = [pussi, termos, vihko, kyna, lappu]
	# Naamioverkko aukon yläreunassa: repaleinen kangas, joka peittää kasvot niityltä
	for k in 2:
		var g := []
		for j in 6:
			var rivi := PackedVector3Array()
			for i in 45:
				var x := -0.83 + 1.66 * i / 44.0
				var pit := (0.13 + 0.05 * sin(i * 1.9 + k * 2.0) + 0.035 * sin(i * 0.7 + k)) * (1.0 - 0.35 * k)
				rivi.append(Vector3(x, 1.755 - (j / 5.0) * (0.06 + pit), -3.262 + 0.016 * k + 0.008 * sin(i * 0.9 + j * 0.8 + k * 3.0)))
			g.append(rivi)
		var c: Color = [Color(0.20, 0.23, 0.11), Color(0.29, 0.24, 0.14)][k]
		E.kangas(self, g, c, func(i: int, j: int) -> float: return 0.72 + 0.38 * absf(sin(i * 2.3 + j * 0.55 + k)))
	for k in 2:  # istuintyynyt
		var ty := S.osa(self, S.pehmuste(Vector3(0.40, 0.04, 0.34), 0.018, 0.012), Vector3([PELAAJAN_ISTUIN.x, OPPAAN_ISTUIN.x][k], 0.488, -2.60), K.kangas([Color(0.30, 0.33, 0.22), Color(0.42, 0.24, 0.16)][k], 0))
		ty.set_meta("pehmea", true)  # istuja painuu tyynyyn
	var hiljaa := B.sign_plate(self, "HILJAA\nkarhu kuulee", Color(0.93, 0.91, 0.84), Color(0.45, 0.08, 0.05), 0.05, 11, Color(0.45, 0.08, 0.05), "funkis", {"laji": Kyltit.PUU, "yksi": true, "otsikko": true})
	hiljaa.position = Vector3(1.22, 1.36, -3.262)


## Syötit: kanto, maatunut kelo ja iso kivi, joiden koloihin opas on pannut ruokaa, ja niitä nokkivat korpit.
func _syotit() -> void:
	var a: Vector3 = SYOTIT[0][0]
	E.vanha_kanto(self, a, 0.27, 0.40, 4)
	for i in 4:
		RetkiMaasto.kivi(self, a + Vector3(cos(i * 1.7 + 0.4) * 0.40, 0, sin(i * 1.7 + 0.4) * 0.36), Vector3(0.13, 0.10, 0.12), i % 3, i * 1.3)
	var b: Vector3 = SYOTIT[1][0]
	E.maapuu(self, b + KELO[0], b + KELO[1], 0.20, 0.13)
	for i in 4:  # oksantyngät
		var t := 0.22 + i * 0.19
		var o: Vector3 = b + (KELO[0] as Vector3).lerp(KELO[1], t)
		var su := Vector3(sin(i * 2.4) * 0.5, 0.9, cos(i * 2.1) * 0.6).normalized()
		E.maapuu(self, o + su * 0.09, o + su * (0.30 + 0.09 * (i % 2)), 0.030, 0.012, 20 + i)
	var c: Vector3 = SYOTIT[2][0]
	RetkiMaasto.kivi(self, c, Vector3(0.62, 0.52, 0.50), 1, 0.7)
	RetkiMaasto.kivi(self, c + Vector3(0.74, 0, 0.22), Vector3(0.26, 0.20, 0.24), 2, 2.0)
	for i in 3:
		var k := Korppi.new()
		k.position = [a + Vector3(-0.62, 0, 0.42), a + Vector3(0.75, 0, 0.30), b + Vector3(-0.95, 0, 0.35)][i]
		k.rotation.y = [-0.9, 1.1, 0.2][i]
		add_child(k)
		korpit.append(k)


## Kuvaus alkaa tai loppuu: opas istuu penkille pelaajan viereen, kävelijä ja maisemakarhu pois.
func kuvaus(on: bool) -> void:
	busy = on
	walker.visible = not on
	for b in _bears:
		b.visible = not on
	_lamppu.visible = not on
	_bubble.text = ""
	if on:
		_oppaan_paikka = _guide.transform
		_guide.play("Sitting_Idle", 0.0)
		_guide.anim.advance(3.0)
		Pose.seat(_guide, Vector3(0, 0, -1), OPPAAN_ISTUIN + Vector3(0, 0.026, 0))
		Pose.feet_to_floor(_guide, 0.0, Vector3(0, 0, -1))
		Pose.nojaa_eteen(_guide, 0.22)
	else:
		_guide.clear_overrides()
		_guide.clear_ik()
		_guide.transform = _oppaan_paikka
		_guide.play("Idle", 0.0)
