extends Node3D
## Oma marjapöytä Kajaanin Kauppatorilla (Marjat ja sienet, osa C): pelaaja myy ämpärin marjat ja sienikorin sienet
## litroittain torin ostajille ja tinkii. Peli on pelimaailmassa 3D:nä: pöytä on torin rannan puoleisessa myyntirivissä
## (kajaani.gd _build_tori kutsuu build_stall), ja peli lisätään pöydän lapseksi (pöydän kehys: +Z = asiakkaiden puoli
## käytävälle, -Z = myyjän puoli). Pelaajan hahmo seisoo pöydän takana, asiakkaat tulevat käytävältä yksi kerrallaan.
## Asiakas haluaa litran tai muutaman yhtä lajia ja tarjoaa litrahinnan. Pelaajan pyyntö alkaa hintalapun hinnasta
## (REILU): W/S nostaa ja laskee, E tarjoaa pyynnöllä, välilyönti hyväksyy asiakkaan tarjouksen ja Q jättää kaupan
## tekemättä. Pyyntö enintään asiakkaan piilotetun rajan = kauppa; muuten asiakas korottaa tarjoustaan puoliväliin rajaan
## ja kärsivällisyys vähenee, ja loppuun kulunut kärsivällisyys vie asiakkaan pois. Roskaiset marjat (main.gd marja_roska)
## laskevat rajaa: asiakas katsoo ämpäriin. Myynti päättyy, kun tavara loppuu, MAX_CUSTOMERS asiakasta on käynyt tai
## pelaaja pakkaa pöydän (F pohjassa). Keksittyä: hinnat (arviot pelin hintatasolla, V-282), asiakkaat ja repliikit.

signal finished(r: Dictionary)

const Ote := preload("res://scripts/ote.gd")
const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")

const LAJIT := ["mustikka", "puolukka", "hilla", "kantarelli", "herkkutatti"]
const MARJAT := ["mustikka", "puolukka", "hilla"]
const REILU := {"puolukka": 2.0, "mustikka": 2.6, "hilla": 14.0, "kantarelli": 6.0, "herkkutatti": 5.0}  # hintalappu mk/l (arvio)
const NIMI := {"puolukka": "puolukoita", "mustikka": "mustikoita", "hilla": "hilloja", "kantarelli": "kantarelleja", "herkkutatti": "herkkutatteja"}
const LAPPU := {"puolukka": "PUOLUKKA", "mustikka": "MUSTIKKA", "hilla": "HILLA", "kantarelli": "KANTARELLI", "herkkutatti": "HERKKUTATTI"}
const STEP := 0.1
const STEP_KALLIS := 0.5  # hillan litrahinta on moninkertainen: pyyntö liikkuu isommin askelin
const MAX_CUSTOMERS := 8
const TOP := 0.82  # pöydän pinta
const FRONT := Vector3(-0.95, 0, 1.0)  # asiakas pöydän edessä vasemmalla (kamera oikealta, ei peitä tavaroita)
const SELLER := Vector3(0.25, 0, -0.75)
const TULO: Array[Vector3] = [Vector3(-6.5, 0, 2.9), Vector3(-1.6, 0, 2.5)]  # käytävältä pöydälle
const LAHTO: Array[Vector3] = [Vector3(-1.9, 0, 2.2), Vector3(-6.8, 0, 3.3)]
const MITTA_KOTI := Vector3(1.12, TOP, 0.24)  # litranmitta pöydän oikeassa päässä
const PUSSI := Vector3(-0.55, TOP, 0.34)  # täysi pussi pöydän etureunalla asiakkaan puolella
const SLOT_X := [-0.75, -0.2, 0.35, 0.82]  # astioiden paikat pöydällä (lajijärjestyksessä)
const SLOT_X5 := [-0.88, -0.48, -0.08, 0.34, 0.78]  # kaikki viisi lajia
const ROSKA_HUOMIO := 0.08  # tätä roskaisemmat marjat asiakas huomaa
const ASIAKKAAT := {
	"mummo": {"pitaa": ["puolukka", "mustikka", "hilla"], "avaus": 0.72, "raja": Vector2(0.95, 1.15), "karsiv": 3, "litrat": Vector2i(1, 2),
		"tarjous": "Ihania %s! Ottasin %s. Annatko %s litralta?",
		"look": {"model": "female", "shirt": Color(0.55, 0.42, 0.6), "pants": Color(0.3, 0.3, 0.34), "hair": "Hair_Buns",
			"old": true, "hair_color": Color(0.82, 0.82, 0.8), "height": 1.56, "belly": 0.4}},
	"mokkilainen": {"pitaa": ["mustikka", "kantarelli", "herkkutatti", "puolukka", "hilla"], "avaus": 0.8, "raja": Vector2(1.1, 1.4), "karsiv": 2,
		"litrat": Vector2i(1, 3), "tarjous": "Mökille %s, %s. Käykö %s litralta?",
		"look": {"shirt": Color(0.2, 0.55, 0.65), "pants": Color(0.75, 0.7, 0.55), "hair": "Hair_SimpleParted",
			"hair_color": Color(0.35, 0.25, 0.15), "height": 1.78, "belly": 0.3}},
	"kokki": {"pitaa": ["kantarelli", "herkkutatti", "hilla"], "avaus": 0.75, "raja": Vector2(1.0, 1.3), "karsiv": 2, "litrat": Vector2i(2, 4),
		"tarjous": "Ravintolaan %s, %s. %s litralta, niin otan heti.",
		"look": {"shirt": Color(0.95, 0.95, 0.93), "pants": Color(0.2, 0.2, 0.22), "hair": "Hair_Buzzed",
			"hair_color": Color(0.2, 0.15, 0.1), "height": 1.82, "belly": 0.5}},
	"turisti": {"pitaa": ["mustikka", "kantarelli", "puolukka", "hilla"], "avaus": 0.85, "raja": Vector2(1.2, 1.5), "karsiv": 1, "litrat": Vector2i(1, 1),
		"tarjous": "Oho, oikeita %s! %s. Saako %s litralta?",
		"look": {"shirt": Color(0.95, 0.8, 0.25), "pants": Color(0.82, 0.76, 0.6), "hair": "Hair_Buzzed",
			"hair_color": Color(0.75, 0.6, 0.35), "height": 1.86, "belly": 0.2}},
	"emanta": {"pitaa": ["puolukka", "mustikka"], "avaus": 0.65, "raja": Vector2(0.9, 1.1), "karsiv": 3, "litrat": Vector2i(2, 4),
		"tarjous": "Säilöön %s, %s. Ei kai %s litralta liikaa ole?",
		"look": {"model": "female", "shirt": Color(0.75, 0.3, 0.3), "pants": Color(0.25, 0.25, 0.35), "hair": "Hair_Buns",
			"hair_color": Color(0.45, 0.32, 0.2), "height": 1.64, "belly": 0.5}},
}
const TINKI := ["Liian kallis. %s?", "Ei nyt sentään. Entä %s?", "Hmm. %s, viimeinen tarjous?"]
const LAHTEE := ["Ei näillä hinnoilla.", "Kalliiks menee. Kattelen muualta.", "No ei sitten."]

var stock := {}  # laji -> litrat (main.gd)
var roska := 0.0  # marjojen roskaosuus (main.gd marja_roska)
var sappi := false  # tattien joukossa on sappitatteja (main.gd kori_sappi): ensimmäinen tatin ostaja huomaa ne
var sappi_huomattu := false
var maksu := 0.0  # torimaksu (yhteenvetoon)
var seed_value := 0

var _rng := RandomNumberGenerator.new()
var _alku := {}  # laji -> litrat alussa (astioiden täyttö)
var _myyty := {}  # laji -> litrat
var _tulot := 0.0
var _spawned := 0
var _kaupat := 0
var _tyhjin := 0  # lähti ilman kauppaa
var _spawn_t := 1.2
var _order: Array = []  # testi: pakotettu asiakasjärjestys [tyyppi, laji, litrat]
var _c := {}  # asiakas: {node, tyyppi, laji, litrat, tarjous, raja, mieli, tila, polku, anim, pussi}
var _lahtevat: Array = []
var _pyynto := 0.0
var _over := false
var _done := false
var _busy := 0.0
var _cam: Camera3D
var _hud_c: Control
var _keys: Control
var _me: Node3D
var _astiat := {}  # laji -> sisältösolmu (nousee ja laskee täytön mukaan)
var _mitta: Node3D
var _bubble := ""
var _bubble_t := 0.0
var _floats: Array = []  # [teksti, maailman paikka, ikä]
var _shake := 0.0


# --- Apuvälineet --------------------------------------------------------------------------------------------------

static func _m(c: Color, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


static func _box(parent: Node3D, size: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, m: Material, segs := 20, open := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	cm.cap_top = not open
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _ball(parent: Node3D, scale: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 10
	sm.rings = 5
	mi.mesh = sm
	mi.material_override = m
	mi.position = pos
	mi.scale = scale
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Avoin astia: ulkoseinä ilman kantta, sisäseinä (näkyy ylhäältä) ja reunus. Pohja origossa.
static func _astia(parent: Node3D, pos: Vector3, r_top: float, r_bot: float, h: float, col: Color, rough := 0.5) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	_cyl(n, r_top, r_bot, h, Vector3(0, h / 2.0, 0), _m(col, rough), 22, true)
	var sisa := _m(col.darkened(0.12), rough)
	sisa.cull_mode = BaseMaterial3D.CULL_FRONT
	_cyl(n, r_top - 0.006, r_bot - 0.006, h - 0.01, Vector3(0, h / 2.0 + 0.005, 0), sisa, 22, true)
	var reunus := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = r_top - 0.008
	tm.outer_radius = r_top + 0.01
	tm.rings = 24
	tm.ring_segments = 6
	reunus.mesh = tm
	reunus.material_override = _m(col.lightened(0.08), rough)
	reunus.position = Vector3(0, h, 0)
	reunus.scale.y = 0.6
	n.add_child(reunus)
	return n


## Pysyvä toripaikka (kajaani.gd _build_tori): harmaa pukkipöytä kuten torin muilla myyjillä ja pahvikyltti
## "TORIPAIKKA 17 · VAPAA" (meta "vapaa" = kyltti, peli piilottaa sen myynnin ajaksi). n:n kehys: +Z = asiakkaiden puoli.
static func build_stall(n: Node3D) -> void:
	var grey := Color(0.66, 0.68, 0.66)
	for k in 4:
		B.mesh(n, B.boxm(Vector3(2.6, 0.04, 0.24)), Vector3(0, TOP - 0.02, -0.36 + k * 0.24), grey.darkened(0.04 * (k % 2)))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var leg := B.mesh(n, B.boxm(Vector3(0.06, 0.85, 0.06)), Vector3(sx * 0.95, 0.4, sz * 0.32), grey.darkened(0.15))
			leg.rotation.z = sx * 0.12
		B.mesh(n, B.boxm(Vector3(0.08, 0.06, 0.9)), Vector3(sx * 0.95, 0.75, 0), grey.darkened(0.1))
	var body := StaticBody3D.new()
	body.add_child(B.box_shape(Vector3(2.6, 0.85, 1.0), Vector3(0, 0.42, 0)))
	n.add_child(body)
	var kyltti := Node3D.new()
	kyltti.position = Vector3(0, TOP, 0.3)
	n.add_child(kyltti)
	var plate := B.sign_plate(kyltti, "TORIPAIKKA 17\nVAPAA · 15 MK", Color(0.84, 0.7, 0.5), Color(0.12, 0.1, 0.08), 0.3,
			44, Color(0.6, 0.45, 0.3), "tussi", {"laji": Kyltit.PUU})
	Kyltit.skaalaa(plate, 0.3)
	plate.position.y = float(plate.get_meta("height")) * 0.15 + 0.02
	plate.rotation.x = -0.25
	_irrota_teksti(plate, 0.3)
	n.set_meta("vapaa", kyltti)


## Pienennetyn kyltin teksti 15 mm irti levystä. Kun Kajaani oli 37 km päässä origosta (ennen #432), sign_platen
## 5 mm:n rako (pienennettynä 1,5 mm) katosi liukulukutarkkuuteen: teksti jäi levyn sisään ja hintalappu näkyi tyhjänä (vrt. kajaani.gd Karolineburgin taulu).
static func _irrota_teksti(plate: Node3D, k: float) -> void:
	for l: Node in plate.find_children("*", "Label3D", true, false):
		(l as Label3D).position.z = signf((l as Label3D).position.z) * 0.015 / k


# --- Peli ---------------------------------------------------------------------------------------------------------

func _ready() -> void:
	add_to_group("minipeli")
	Syote.kursori_peliin(self)
	if seed_value != 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()
	var paikka: Node3D = get_parent()
	if paikka.has_meta("vapaa"):
		(paikka.get_meta("vapaa") as Node3D).visible = false
	for k in LAJIT:
		if int(stock.get(k, 0)) > 0:
			_alku[k] = int(stock[k])
	_me = Looks.make(self, Looks.player())
	Looks.add_cap(_me)  # sama päähine kuin ulkona (V-756)
	_me.position = SELLER
	_me.rotation.y = PI  # kasvot asiakkaisiin (+Z)
	_me.play.call_deferred("Idle", 0.0)
	_build_goods()
	_cam = Camera3D.new()
	_cam.fov = 45.0
	_cam.far = 600.0
	add_child(_cam)
	_frame_cam()
	_cam.current = true
	var hud := CanvasLayer.new()
	hud.layer = 8
	add_child(hud)
	_hud_c = Control.new()
	_hud_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_c.draw.connect(_draw_hud)
	hud.add_child(_hud_c)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	hud.add_child(_keys)
	_update_view()


## Tavarat pöydälle: jokaiselle lajille astia (marjat valkoisessa ämpärissä, sienet pajukorissa), hintalappu edessä,
## litranmitta oikeassa päässä, paperipussipino ja rahalipas.
func _build_goods() -> void:
	var i := 0
	var lajit: Array = _alku.keys()
	for k: String in LAJIT:
		if not _alku.has(k):
			continue
		var x: float = SLOT_X5[i] if lajit.size() > 4 else (SLOT_X[i] if lajit.size() > 2 else [-0.55, 0.3][i])
		i += 1
		var marja: bool = k in MARJAT
		var h := 0.28 if marja else 0.17
		var r_top := 0.16 if marja else 0.2
		var astia := _astia(self, Vector3(x, TOP, -0.08), r_top, r_top - 0.035, h, Color(0.93, 0.93, 0.9) if marja else Color(0.62, 0.45, 0.26),
			0.45 if marja else 0.95)
		if marja:
			for a: float in [-1.0, 1.0]:  # sanka kiinnityskorvista ylös
				_box(astia, Vector3(0.012, 0.012, 0.012), Vector3(a * r_top, h - 0.03, 0), _m(Color(0.6, 0.6, 0.6), 0.4, 0.6))
		else:
			for y: float in [0.04, 0.09, 0.14]:  # punoksen vyöt
				var vy := MeshInstance3D.new()
				var tm := TorusMesh.new()
				var rr: float = lerpf(r_top - 0.035, r_top, y / h)
				tm.inner_radius = rr - 0.004
				tm.outer_radius = rr + 0.008
				tm.rings = 22
				tm.ring_segments = 4
				vy.mesh = tm
				vy.material_override = _m(Color(0.45, 0.3, 0.16), 0.95)
				vy.position = Vector3(0, y, 0)
				vy.scale.y = 0.5
				astia.add_child(vy)
			# Kahvan kaari: puolikas ellipsi reunalta reunalle, palat pisteestä seuraavaan limittäin (ei rakoja).
			var kaari := PackedVector3Array()
			for s in 15:
				var a := PI * s / 14.0
				kaari.append(Vector3(cos(a) * (r_top - 0.012), h - 0.01 + sin(a) * 0.15, 0))
			for s in 14:
				var d: Vector3 = kaari[s + 1] - kaari[s]
				var kp := _box(astia, Vector3(d.length() + 0.008, 0.016, 0.022), (kaari[s] + kaari[s + 1]) / 2.0,
					_m(Color(0.55, 0.38, 0.2), 0.95))
				kp.rotation.z = atan2(d.y, d.x)
		# Sisältö: pinta (nousee ja laskee) ja sen päällä marjoja tai sieniä.
		var sis := Node3D.new()
		astia.add_child(sis)
		_astiat[k] = [sis, h, r_top]
		var col: Color = {"mustikka": Color(0.16, 0.18, 0.4), "puolukka": Color(0.72, 0.07, 0.1), "hilla": Color(1.0, 0.56, 0.1),
			"kantarelli": Color(0.95, 0.66, 0.15), "herkkutatti": Color(0.5, 0.3, 0.16)}[k]
		_cyl(sis, r_top - 0.012, r_top - 0.012, 0.02, Vector3.ZERO, _m(col.darkened(0.3), 0.6), 18)
		for j in (16 if marja else 9):
			var ka := TAU * j / (16.0 if marja else 9.0) * 1.7
			var kr := (r_top - 0.035) * sqrt(fmod(j * 0.618, 1.0))
			var p := Vector3(cos(ka) * kr, 0.012, sin(ka) * kr)
			if marja:
				_ball(sis, Vector3.ONE * 0.034, p, _m(col, 0.35))
			elif k == "kantarelli":
				var sk := _cyl(sis, 0.032, 0.01, 0.03, p + Vector3(0, 0.012, 0), _m(col, 0.7), 10)
				sk.rotation.z = 0.3 * sin(j * 1.3)
			else:
				_cyl(sis, 0.016, 0.02, 0.035, p + Vector3(0, 0.012, 0), _m(Color(0.9, 0.86, 0.75), 0.8), 8)
				_ball(sis, Vector3(0.075, 0.04, 0.075), p + Vector3(0, 0.035, 0), _m(col, 0.6))
		# Hintalappu: pahvi ja tussi, astian edessä nojallaan.
		var lappu := B.sign_plate(self, "%s\n%s mk/l" % [LAPPU[k], _mk(float(REILU[k]))], Color(0.86, 0.73, 0.52), Color(0.1, 0.08, 0.06), 0.3, 40,
			Color(0.6, 0.45, 0.3))
		Kyltit.skaalaa(lappu, 0.26)
		lappu.position = Vector3(x, TOP + float(lappu.get_meta("height")) * 0.13 + 0.01, 0.3)
		lappu.rotation.x = -0.3
		_irrota_teksti(lappu, 0.26)
	# Litranmitta: alumiininen kuppi ja kahva (hieman oikeaa isompi, että kaato näkyy).
	_mitta = _astia(self, MITTA_KOTI, 0.075, 0.07, 0.17, Color(0.78, 0.79, 0.8), 0.3)
	_box(_mitta, Vector3(0.02, 0.11, 0.02), Vector3(0.09, 0.09, 0), _m(Color(0.7, 0.71, 0.72), 0.3, 0.7))
	_box(_mitta, Vector3(0.03, 0.015, 0.02), Vector3(0.08, 0.14, 0), _m(Color(0.7, 0.71, 0.72), 0.3, 0.7))
	_box(_mitta, Vector3(0.03, 0.015, 0.02), Vector3(0.08, 0.04, 0), _m(Color(0.7, 0.71, 0.72), 0.3, 0.7))
	# Paperipussipino, rahalipas ja sanomalehti.
	for k in 5:
		_box(self, Vector3(0.2, 0.012, 0.13), Vector3(-1.12, TOP + 0.006 + k * 0.013, 0.2), _m(Color(0.72, 0.56, 0.36).darkened(0.03 * (k % 2)), 0.9))
	_box(self, Vector3(0.24, 0.09, 0.16), Vector3(0.75, TOP + 0.045, -0.36), _m(Color(0.25, 0.4, 0.3), 0.5, 0.4))
	_box(self, Vector3(0.1, 0.012, 0.014), Vector3(0.75, TOP + 0.096, -0.36), _m(Color(0.75, 0.75, 0.7), 0.4, 0.6))
	_box(self, Vector3(0.34, 0.006, 0.26), Vector3(-1.0, TOP + 0.003, -0.3), _m(Color(0.9, 0.89, 0.85), 0.9))


## Kamera rajataan laskemalla: pöydän keskikohta ruudun keskellä ja pöydän päät noin 780 px:n päässä toisistaan, eli
## astiat isoina (ämpäri n. 80 px, litranmitta yli 40 px). Kamera tulee oikealta edestä, asiakas seisoo vasemmalla.
func _frame_cam() -> void:
	var target := Vector3(0.05, 1.02, 0.15)
	var dir := Vector3(0.5, 0.52, 1.0).normalized()
	var d := 5.5
	for i in 40:
		_cam.look_at_from_position(to_global(target + dir * d), to_global(target))
		_cam.force_update_transform()
		if table_px() >= 780.0 or d < 2.4:
			break
		d -= 0.1


func _mk(v: float) -> String:
	return ("%.2f" % v).replace(".", ",")


func _say(t: String, secs := 3.0) -> void:
	_bubble = t
	_bubble_t = secs


func _process(delta: float) -> void:
	_bubble_t -= delta
	_shake = maxf(0.0, _shake - delta * 2.5)
	for f: Array in _floats.duplicate():
		f[2] = float(f[2]) + delta
		if float(f[2]) > 1.6:
			_floats.erase(f)
	if _done:
		return
	if Lopetus.pyydetty(not _over):
		if _over:
			_end(false)
		else:
			quit()
		return
	if _over:
		_busy = maxf(0.0, _busy - delta)
		if (Input.is_action_just_pressed("interact") or Syote.klikattu()) and _busy <= 0.0:
			_end(false)
		_tick_lahtevat(delta)
		_hud_c.queue_redraw()
		return
	for a in ["forward", "back", "interact", "jump", "bell"]:
		if Input.is_action_just_pressed(a):
			press(a)
	# Hiiri: rulla säätää pyyntöä, paneelin rivin klikkaus hyväksyy tarjouksen tai myy pyynnöllä, oikea nappi hylkää.
	if Syote.rulla() != 0:
		press("forward" if Syote.rulla() > 0 else "back")
	if Syote.klikattu():
		var rivi := _paneelin_rivi(_hud_c.size)
		if rivi != "":
			press(rivi)
	elif Syote.klikattu("jump"):
		press("bell")
	_sim(delta)
	_update_view()
	_hud_c.queue_redraw()


func _sim(delta: float) -> void:
	_busy = maxf(0.0, _busy - delta)
	_tick_lahtevat(delta)
	if _c.is_empty():
		if _varasto() <= 0 or _spawned >= MAX_CUSTOMERS:
			if _lahtevat.is_empty() or _varasto() <= 0:
				_finish()
			return
		_spawn_t -= delta
		if _spawn_t <= 0.0:
			_spawn()
		return
	var n: Node3D = _c.node
	match String(_c.tila):
		"tulee":
			if _walk(_c, delta):
				_c.tila = "poydalla"
				n.play("Idle", 0.25)
				_c.anim = "Idle"
				_pyynto = snappedf(float(REILU[_c.laji]), STEP)
				var w: Dictionary = ASIAKKAAT[_c.tyyppi]
				if sappi and _c.laji == "herkkutatti":
					_sappi_paljastuu()
					return
				var alku := ""
				if _c.laji in MARJAT and roska > ROSKA_HUOMIO:
					alku = "Onpa lehtiä ja raakoja seassa. "
				_say(alku + String(w.tarjous) % [NIMI[_c.laji], _litrat_txt(int(_c.litrat)), _mk(float(_c.tarjous))], 5.0)
		"poydalla":
			n.rotation.y = lerp_angle(n.rotation.y, 0.0, minf(1.0, delta * 8.0))  # kasvot pöytään (-Z)
			_c.mieli = float(_c.mieli) - delta / 30.0
			if float(_c.mieli) <= 0.0:
				_say("Ei tässä koko päivää jouda seistä.", 2.5)
				Sfx.palaute("virhe", -4.0)
				_lahde(false)


## Asiakas tunnistaa sappitatin: ei kauppaa, ja tatit lähtevät myynnistä (main.gd heittää sappitatit pois).
func _sappi_paljastuu() -> void:
	sappi_huomattu = true
	stock["herkkutatti"] = 0
	if _astiat.has("herkkutatti"):
		(_astiat["herkkutatti"][0] as Node3D).visible = false
	_say("Hei, tuohan on sappitatti! Tumma verkko ja punertavat pillit. Pane tatit pois, ennen ku joku syö!", 5.0)
	Sfx.palaute("virhe")
	_shake = 0.6
	_lahde(false)


func _varasto() -> int:
	var t := 0
	for k in stock:
		t += int(stock[k])
	return t


func _litrat_txt(l: int) -> String:
	return "litra" if l == 1 else "%d litraa" % l


func _spawn() -> void:
	var rig: Array = _order.pop_front() if not _order.is_empty() else []
	var tyyppi := ""
	var laji := ""
	if not rig.is_empty():
		tyyppi = rig[0]
		laji = rig[1]
	else:
		var tyypit: Array = ASIAKKAAT.keys().filter(func(t): return (ASIAKKAAT[t].pitaa as Array).any(func(k): return int(stock.get(k, 0)) > 0))
		if tyypit.is_empty():
			_spawned = MAX_CUSTOMERS
			return
		tyyppi = tyypit[_rng.randi_range(0, tyypit.size() - 1)]
		var lajit: Array = (ASIAKKAAT[tyyppi].pitaa as Array).filter(func(k): return int(stock.get(k, 0)) > 0)
		laji = lajit[_rng.randi_range(0, lajit.size() - 1)]
	var w: Dictionary = ASIAKKAAT[tyyppi]
	var lr: Vector2i = w.litrat
	var litrat := mini(int(stock.get(laji, 0)), _rng.randi_range(lr.x, lr.y) if rig.size() < 3 else int(rig[2]))
	if litrat <= 0:
		return
	var reilu: float = REILU[laji]
	var rr: Vector2 = w.raja
	var raja := reilu * _rng.randf_range(rr.x, rr.y)
	if laji in MARJAT and roska > ROSKA_HUOMIO:
		raja *= 1.0 - roska * 1.5  # roskaisista marjoista ei makseta täyttä hintaa
	raja = snappedf(raja, STEP)
	var tarjous := minf(raja, snappedf(reilu * float(w.avaus) * _rng.randf_range(0.95, 1.05), STEP))
	var n := Looks.make(self, w.look)
	n.position = TULO[0]
	n.play.call_deferred("Walk", 0.0)
	_c = {"node": n, "tyyppi": tyyppi, "laji": laji, "litrat": litrat, "tarjous": tarjous, "raja": raja, "mieli": 1.0, "tila": "tulee",
		"polku": [TULO[1], FRONT], "anim": "Walk", "pussi": null}
	_spawned += 1


## Kävely polun pisteitä pitkin; true, kun viimeinen piste on saavutettu.
func _walk(c: Dictionary, delta: float, speed := 1.4) -> bool:
	var n: Node3D = c.node
	var polku: Array = c.polku
	if polku.is_empty():
		return true
	var to: Vector3 = polku[0]
	var d := to - n.position
	d.y = 0.0
	if d.length() < 0.06:
		polku.pop_front()
		return polku.is_empty()
	n.position += d.normalized() * minf(d.length(), speed * delta)
	n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 8.0))
	if c.anim != "Walk":
		c.anim = "Walk"
		n.play("Walk", 0.2)
	return false


func _tick_lahtevat(delta: float) -> void:
	for c: Dictionary in _lahtevat.duplicate():
		if _walk(c, delta, 1.5):
			(c.node as Node3D).queue_free()
			_lahtevat.erase(c)


func _lahde(kauppa: bool) -> void:
	if _c.is_empty():
		return
	if not kauppa:
		_tyhjin += 1
	_c.tila = "lahtee"
	_c.polku = LAHTO.duplicate()
	_lahtevat.append(_c)
	_c = {}
	_spawn_t = _rng.randf_range(1.5, 3.0)


## Näppäin (pelaaja ja testi): forward ja back = pyyntö, interact = tarjoa pyynnöllä, jump = hyväksy asiakkaan
## tarjous, bell = ei kauppaa.
func press(action: String) -> void:
	if _done or _over or _c.is_empty() or _c.tila != "poydalla" or _busy > 0.0:
		return
	match action:
		"forward":
			_pyynto = snappedf(_pyynto + _askel(), STEP)
			Sfx.play("register", -18.0, 1.5)
		"back":
			_pyynto = maxf(STEP, snappedf(_pyynto - _askel(), STEP))
			Sfx.play("register", -18.0, 1.2)
		"interact":
			_tarjoa(_pyynto)
		"jump":
			_tarjoa(float(_c.tarjous))
		"bell":
			_say("No ei sitten.", 2.0)
			_lahde(false)


## Tinkimispaneelin paikka ruudulla.
func _paneeli(sz: Vector2) -> Rect2:
	return Rect2((sz.x - 520.0) / 2.0, sz.y - 168.0, 520.0, 104.0)


## Kursorin alla oleva paneelin rivi: "jump" = tarjous (hyväksy), "interact" = oma pyyntö (myy), "" = ei kumpikaan.
func _paneelin_rivi(sz: Vector2) -> String:
	for r: Array in [["jump", 36.0], ["interact", 68.0]]:
		if _rivin_alue(_paneeli(sz), r[1]).has_point(Syote.kohta()):
			return r[0]
	return ""


func _rivin_alue(pr: Rect2, y: float) -> Rect2:
	return Rect2(pr.position + Vector2(24.0, y), Vector2(pr.size.x - 48.0, 29.0))


func _askel() -> float:
	return STEP_KALLIS if float(REILU[_c.laji]) > 10.0 else STEP


func _tarjoa(hinta: float) -> void:
	var tarjous: float = _c.tarjous
	var raja: float = _c.raja
	if hinta <= tarjous + 0.001 or hinta <= raja + 0.001:
		_kauppa(hinta)
		return
	# Liian kallis: asiakas korottaa puoliväliin rajaansa ja kärsivällisyys vähenee.
	_c.mieli = float(_c.mieli) - 1.0 / (float(ASIAKKAAT[_c.tyyppi].karsiv) + 0.5)
	Sfx.palaute("virhe", -6.0)
	_shake = 0.4
	if float(_c.mieli) <= 0.0:
		_say(LAHTEE[_rng.randi_range(0, LAHTEE.size() - 1)], 2.5)
		_lahde(false)
		return
	var uusi := minf(raja, snappedf(tarjous + (raja - tarjous) * 0.5, STEP))
	if uusi <= tarjous + 0.001:
		_say("Enempää en anna kuin %s." % _mk(tarjous), 3.0)
	else:
		_c.tarjous = uusi
		_say(TINKI[_rng.randi_range(0, TINKI.size() - 1)] % _mk(uusi), 3.0)
	(_c.node as Node3D).play("Idle_Talking", 0.2)


func _kauppa(hinta: float) -> void:
	var c := _c
	var laji: String = c.laji
	var l: int = c.litrat
	var summa := snappedf(hinta * l, 0.05)
	c.tila = "kauppa"  # maksaa ja odottaa pussia: näppäimet eivät enää myy tälle asiakkaalle
	stock[laji] = int(stock[laji]) - l
	_myyty[laji] = int(_myyty.get(laji, 0)) + l
	_tulot += summa
	_kaupat += 1
	_busy = 1.3
	var tarjous: float = c.tarjous
	var raja: float = c.raja
	var tyyt := "Kiitos, hyviä on!" if hinta <= tarjous + 0.001 else ("No olkoon. Kiitos." if hinta <= (tarjous + raja) / 2.0 + 0.001 else
		"Kallista, mutta kai ne on sen arvoisia.")
	# Litranmitta astiasta pussiin, pussi asiakkaalle.
	_me.play("Interact", 0.15)
	var astia: Node3D = (_astiat[laji][0] as Node3D).get_parent()
	var tw := create_tween()
	tw.tween_property(_mitta, "position", astia.position + Vector3(0, 0.36, 0), 0.25)
	tw.tween_property(_mitta, "position", PUSSI + Vector3(0, 0.3, 0), 0.3)
	tw.tween_property(_mitta, "rotation:z", 1.6, 0.18)
	tw.tween_property(_mitta, "rotation:z", 0.0, 0.15)
	tw.tween_property(_mitta, "position", MITTA_KOTI, 0.25)
	var pussi := Pussi.new()
	pussi.tee(_m(Color(0.74, 0.57, 0.36), 0.9), _m(Color(0.63, 0.48, 0.3), 0.9))
	pussi.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), PUSSI + Vector3(0, Pussi.SUU, 0))
	add_child(pussi)
	pussi.scale = Vector3.ONE * 0.05
	var tw2 := create_tween()
	tw2.tween_interval(0.55)
	tw2.tween_property(pussi, "scale", Vector3.ONE, 0.2)
	tw2.tween_interval(0.25)
	tw2.tween_callback(func() -> void:
		Sfx.play("coin", -5.0)
		_floats.append(["+%s mk" % _mk(summa), to_global(PUSSI + Vector3(0, 0.5, 0)), 0.0])
		if is_instance_valid(c.node):
			(c.node as Node3D).play("Interact", 0.15)
			Ote.hold(c.node, "_r", pussi, Pussi.R)  # rullattu suu nyrkissä, pussi roikkuu
			c.pussi = pussi
			_say(tyyt, 2.5)
		_me.play("Idle", 0.3))
	tw2.tween_interval(0.7)
	tw2.tween_callback(func() -> void:
		if _c == c:
			_lahde(true))


func _finish() -> void:
	if _over:
		return
	_over = true
	_busy = 1.0
	Sfx.palaute("onnistuminen" if _tulot > 0.0 else "virhe")
	_me.play("Idle", 0.3)
	_update_view()


func result() -> Dictionary:
	return {"quit": false, "myyty": _myyty.duplicate(), "tulot": _tulot, "asiakkaat": _spawned, "kaupat": _kaupat, "tyhjin": _tyhjin,
		"sappi": sappi_huomattu}


func _end(q: bool) -> void:
	if _done:
		return
	_done = true
	var r := result()
	r.quit = q
	var paikka: Node3D = get_parent()
	if paikka.has_meta("vapaa"):
		(paikka.get_meta("vapaa") as Node3D).visible = true
	finished.emit(r)
	queue_free()


func quit() -> void:
	_end(true)


func _update_view() -> void:
	for k in _astiat:
		var a: Array = _astiat[k]
		var frac := clampf(float(stock.get(k, 0)) / maxf(1.0, float(_alku.get(k, 1))), 0.0, 1.0)
		var sis: Node3D = a[0]
		var h: float = a[1]
		var r_top: float = a[2]
		var y := 0.03 + (h - 0.06) * frac
		sis.visible = frac > 0.0
		sis.position.y = y
		# Ämpäri ja kori kapenevat alaspäin (pohjan säde r_top − 0,035, _build_goods): pinta kavennetaan sisäseinän
		# säteeseen pinnan alareunan korkeudella, ettei se pistä seinän läpi, kun astia tyhjenee.
		var r_in := r_top - 0.041 + 0.035 * clampf((y - 0.01) / h, 0.0, 1.0) - 0.002
		var sk := minf(1.0, r_in / (r_top - 0.012))
		sis.scale = Vector3(sk, 1.0, sk)
	if _over:
		_keys.set_text("%s pöydän takaa pois" % Settings.cap("interact", "Hiiri vasen"))
	elif not _c.is_empty() and _c.tila == "poydalla":
		_keys.set_text("%s tai [Rulla] pyyntö   %s myy pyynnöllä   %s hyväksy tarjous   %s ei kauppaa   %s pakkaa pöytä" % [
			Settings.pair("forward", "back"), Settings.cap("interact", "Hiiri vasen"), Settings.cap("jump"), Settings.cap("bell", "Hiiri oikea"), Lopetus.cap()])
	else:
		_keys.set_text("%s pakkaa pöytä" % Lopetus.cap())


# --- Käyttöliittymä -----------------------------------------------------------------------------------------------

func _font() -> Font:
	return ThemeDB.fallback_font


func _text(s: String, pos: Vector2, size: int, col: Color, w := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_hud_c.draw_string(_font(), pos + Vector2(1, 1), s, align, w, size, Color(0, 0, 0, 0.7))
	_hud_c.draw_string(_font(), pos, s, align, w, size, col)


func _panel(r: Rect2, col := Color(0.06, 0.07, 0.09, 0.84), radius := 10) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(radius)
	sb.border_color = Color(1, 1, 1, 0.16)
	sb.set_border_width_all(1)
	_hud_c.draw_style_box(sb, r)


func _wrap(s: String, size: int, width: float) -> Array[String]:
	var out: Array[String] = []
	var cur := ""
	for word in s.split(" "):
		var t := (cur + " " + word).strip_edges()
		if _font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width and cur != "":
			out.append(cur)
			cur = word
		else:
			cur = t
	if cur != "":
		out.append(cur)
	return out


## Puhekupla asiakkaan pään yläpuolella, kärki osoittaa puhujaan; kärsivällisyys palkkina alareunassa.
## Puhekuplan kärki pään päälle pään luusta: hahmon juuri on lattialla, ja asiakas nojaa pöytään päin, joten juuren
## yläpuolinen piste jäi pään taakse ja yläpuolelle.
func _kupla_kohta(ch: Node3D) -> Vector3:
	if ch.has_method("bone_position"):
		return ch.to_global(ch.bone_position("Head")) + Vector3(0, 0.24, 0)
	return ch.global_position + Vector3(0, 1.75, 0)


func _draw_bubble(text: String, head: Vector3, sz: Vector2, patience := -1.0) -> void:
	var sp := _cam.unproject_position(head)
	var lines := _wrap(text, 18, 270.0)
	var bw := 294.0
	var bh := 14.0 + lines.size() * 22.0 + (10.0 if patience >= 0.0 else 0.0)
	var brc := Rect2(clampf(sp.x - bw / 2.0, 10.0, sz.x - bw - 10.0), clampf(sp.y - bh - 22.0, 54.0, sz.y - 260.0), bw, bh)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.96, 0.96, 0.92)
	sb.set_corner_radius_all(14)
	sb.border_color = Color(0.1, 0.1, 0.12)
	sb.set_border_width_all(2)
	_hud_c.draw_style_box(sb, brc)
	var tip := Vector2(clampf(sp.x, brc.position.x + 20.0, brc.end.x - 20.0), brc.end.y)
	_hud_c.draw_colored_polygon(PackedVector2Array([tip + Vector2(-9, -1), tip + Vector2(9, -1), Vector2(sp.x, maxf(sp.y - 4.0, tip.y + 6.0))]),
		Color(0.96, 0.96, 0.92))
	for i in lines.size():
		_hud_c.draw_string(_font(), Vector2(brc.position.x + 12, brc.position.y + 22 + i * 22.0), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 18,
			Color(0.1, 0.1, 0.12))
	if patience >= 0.0:
		var pr := Rect2(brc.position.x + 12, brc.end.y - 13, bw - 24, 6)
		_hud_c.draw_rect(pr, Color(0, 0, 0, 0.15))
		_hud_c.draw_rect(Rect2(pr.position, Vector2(pr.size.x * clampf(patience, 0.0, 1.0), pr.size.y)),
			Color(0.3, 0.7, 0.35).lerp(Color(0.9, 0.3, 0.25), 1.0 - clampf(patience, 0.0, 1.0)))


func _draw_hud() -> void:
	var sz := _hud_c.size
	# Yläpalkki: paikka, varasto, tulot ja asiakkaat.
	_panel(Rect2(12, 6, sz.x - 24, 38), Color(0.06, 0.07, 0.09, 0.86), 8)
	_text("OMA MARJAPÖYTÄ · KAUPPATORI", Vector2(26, 32), 18, Color(1, 0.9, 0.6))
	var var_txt := PackedStringArray()
	for k: String in LAJIT:
		if _alku.has(k):
			var_txt.append("%s %d l" % [NIMI[k], int(stock.get(k, 0))])
	_text(" · ".join(var_txt), Vector2(330, 32), 16, Color(0.92, 0.92, 0.92))
	_text("Myyty %s mk   Asiakkaita %d/%d" % [_mk(_tulot), _spawned, MAX_CUSTOMERS], Vector2(sz.x - 330, 32), 17, Color(1, 1, 1))
	for f: Array in _floats:
		var p := _cam.unproject_position(f[1]) + Vector2(0, -40.0 * float(f[2]))
		var a := clampf(1.6 - float(f[2]), 0.0, 1.0)
		_hud_c.draw_string(_font(), p + Vector2(-40, 0), String(f[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.3, 0.9, 0.35, a))
	if _over:
		var cw := 560.0
		var cr := Rect2((sz.x - cw) / 2.0, sz.y * 0.22, cw, 214.0)
		_panel(cr, Color(0.05, 0.06, 0.08, 0.93))
		_text("TORIPÄIVÄ OHI", Vector2(cr.position.x, cr.position.y + 40), 26, Color(1, 0.9, 0.6), cw, HORIZONTAL_ALIGNMENT_CENTER)
		var myyty := PackedStringArray()
		for k: String in LAJIT:
			if int(_myyty.get(k, 0)) > 0:
				myyty.append("%d l %s" % [int(_myyty[k]), NIMI[k]])
		var rows: Array[String] = ["Myyty: %s" % (", ".join(myyty) if not myyty.is_empty() else "ei mitään"),
			"Tulot %s mk · torimaksu %s mk · käteen %s mk" % [_mk(_tulot), _mk(maksu), _mk(_tulot - maksu)],
			"Asiakkaita %d, kauppoja %d, tyhjin käsin %d" % [_spawned, _kaupat, _tyhjin]]
		if _varasto() > 0:
			rows.append("Jäljelle %d l: ne lähtevät takaisin ämpäriin ja koriin." % _varasto())
		for i in rows.size():
			_text(rows[i], Vector2(cr.position.x, cr.position.y + 84 + i * 28.0), 18, Color(0.9, 0.9, 0.9), cw, HORIZONTAL_ALIGNMENT_CENTER)
		return
	if _c.is_empty() or _c.tila != "poydalla":
		var puhuja: Node3D = null
		if not _c.is_empty() and _c.tila == "kauppa":
			puhuja = _c.node
		elif not _lahtevat.is_empty():
			puhuja = (_lahtevat[-1] as Dictionary).node
		if _bubble_t > 0.0 and is_instance_valid(puhuja):
			_draw_bubble(_bubble, _kupla_kohta(puhuja), sz)
		return
	var n: Node3D = _c.node
	_draw_bubble(_bubble if _bubble_t > 0.0 else "%s, %s. %s litralta?" % [NIMI[_c.laji].capitalize(), _litrat_txt(int(_c.litrat)),
		_mk(float(_c.tarjous))], _kupla_kohta(n), sz, float(_c.mieli))
	# Tinkimispaneeli alhaalla: tarjous ja oma pyyntö litralta ja yhteensä.
	var pw := 520.0
	var off := Vector2(sin(_shake * 40.0) * 8.0 * _shake, 0)
	var pr := _paneeli(sz)
	pr.position += off
	_panel(pr)
	if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:  # klikattava rivi kursorin alla korostuu
		var kohdalla := _paneelin_rivi(sz)
		if kohdalla != "":
			_panel(_rivin_alue(pr, 36.0 if kohdalla == "jump" else 68.0), Color(1, 0.9, 0.6, 0.22), 6)
	var l: int = _c.litrat
	_text("Asiakas haluaa %d l %s" % [l, NIMI[_c.laji]], Vector2(pr.position.x, pr.position.y + 28), 18, Color(1, 0.9, 0.6), pw,
		HORIZONTAL_ALIGNMENT_CENTER)
	_text("Tarjous %s mk/l = %s mk" % [_mk(float(_c.tarjous)), _mk(float(_c.tarjous) * l)], Vector2(pr.position.x, pr.position.y + 56), 18,
		Color(0.85, 0.85, 0.85), pw, HORIZONTAL_ALIGNMENT_CENTER)
	_text("Pyyntösi %s mk/l = %s mk" % [_mk(_pyynto), _mk(_pyynto * l)], Vector2(pr.position.x, pr.position.y + 86), 22,
		Color(0.55, 0.95, 0.55) if _pyynto <= float(_c.tarjous) + 0.001 else Color(1, 1, 1), pw, HORIZONTAL_ALIGNMENT_CENTER)


# --- Testi ------------------------------------------------------------------------------------------------------

func state() -> Dictionary:
	return {"varasto": stock.duplicate(), "myyty": _myyty.duplicate(), "tulot": _tulot, "asiakkaat": _spawned, "kaupat": _kaupat,
		"tyhjin": _tyhjin, "loppu": _over, "pyynto": _pyynto, "asiakas": {} if _c.is_empty() else {"tyyppi": _c.tyyppi, "laji": _c.laji,
		"litrat": _c.litrat, "tarjous": _c.tarjous, "raja": _c.raja, "mieli": _c.mieli, "tila": _c.tila}}


func rig(order: Array) -> void:
	_order = order.duplicate(true)


func set_raja(raja: float, tarjous: float) -> void:
	if not _c.is_empty():
		_c.raja = raja
		_c.tarjous = tarjous


func busy() -> bool:
	return _busy > 0.0


func cam() -> Camera3D:
	return _cam


func customer() -> Node3D:
	return null if _c.is_empty() else _c.node


func goods_node(laji: String) -> Node3D:
	return null if not _astiat.has(laji) else (_astiat[laji][0] as Node3D).get_parent()


func measure() -> Node3D:
	return _mitta


## Pöydän päiden etäisyys ruudulla (px): kameran rajaus.
func table_px() -> float:
	return _cam.unproject_position(to_global(Vector3(-1.3, TOP, 0))).distance_to(_cam.unproject_position(to_global(Vector3(1.3, TOP, 0))))


## Esineen koko ruudulla (px): pallon (keskus, säde) halkaisija kameran etäisyydellä.
func size_px(center: Vector3, r: float) -> float:
	var g := to_global(center)
	var right := _cam.global_basis.x * r
	return _cam.unproject_position(g - right).distance_to(_cam.unproject_position(g + right))


## Paperipussi, jonka suu on rullattu kiinni: rulla on otteen sylinteri (+Y = rullan suunta, ote.gd), ja pussi roikkuu sen
## alla painovoiman suuntaan, kääntyi käsi miten tahansa.
class Pussi extends Node3D:
	const R := 0.013
	const SUU := 0.215  # rullan korkeus pussin pohjasta
	const KALLISTUS := 0.52  # rad: nyrkin ollessa pystymmässä paperi taipuu rullan alta, eikä pussi käänny kyljelleen
	var _riippu: Node3D
	var _sivu := Vector3.RIGHT  # pussin suun suunta vaakatasossa

	func tee(paperi: Material, taite: Material) -> void:
		set_notify_transform(true)
		var rulla := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = R
		c.bottom_radius = R
		c.height = 0.15
		rulla.mesh = c
		rulla.material_override = taite
		add_child(rulla)
		_riippu = Node3D.new()
		add_child(_riippu)
		# Runko: pohja levyinen, suuta kohti litistyvä (leveys Z, paksuus X), kyljissä taitokset.
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var tasot := [[-SUU, 0.05, 0.075], [-SUU + 0.1, 0.053, 0.077], [-0.05, 0.034, 0.076], [-0.004, 0.006, 0.074]]
		var reuna := func(k: Array) -> Array:
			return [Vector3(k[1], k[0], k[2]), Vector3(-k[1], k[0], k[2]), Vector3(-k[1] * 0.72, k[0], 0),
				Vector3(-k[1], k[0], -k[2]), Vector3(k[1], k[0], -k[2]), Vector3(k[1] * 0.92, k[0], 0)]
		for i in tasot.size() - 1:
			var a: Array = reuna.call(tasot[i])
			var b: Array = reuna.call(tasot[i + 1])
			for j in 6:
				var j2 := (j + 1) % 6
				_nelio(st, a[j], a[j2], b[j2], b[j])
		var p: Array = reuna.call(tasot[0])
		_nelio(st, p[0], p[1], p[3], p[4])
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var m: StandardMaterial3D = (paperi as StandardMaterial3D).duplicate()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = m
		_riippu.add_child(mi)

	static func _nelio(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
		st.set_smooth_group(-1)
		for v: Vector3 in [a, c, b, a, d, c]:
			st.add_vertex(v)

	# Käsi liikkuu vasta ruudun lopussa, kun luuranko päivittyy: _process:ssa suoristettu pussi kallistui ruudun
	# jäljessä nopeassa ojennuksessa (V-737), joten pussi suoristetaan heti, kun käsi on siirtänyt sitä.
	func _notification(what: int) -> void:
		if what == NOTIFICATION_TRANSFORM_CHANGED and _riippu != null and is_inside_tree():
			_suorista()

	func _suorista() -> void:
		var g := global_basis
		var s := g.get_scale().x
		var a := g.y.normalized()
		var vaaka := Vector3(a.x, 0, a.z)
		if vaaka.length() > 0.05:
			_sivu = vaaka.normalized()
		var kulma := clampf(asin(clampf(a.y, -1.0, 1.0)), -KALLISTUS, KALLISTUS)
		var z := _sivu * cos(kulma) + Vector3.UP * sin(kulma)
		var ylos := Vector3.UP * cos(kulma) - _sivu * sin(kulma)
		_riippu.global_basis = Basis(ylos.cross(z), ylos, z).scaled(Vector3.ONE * s)
