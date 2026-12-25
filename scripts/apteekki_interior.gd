extends Node3D
## Vaalan apteekki sisältä (erillinen tasku kuten Siitarin baari): pieni vaalea liiketila, tiski ja farmaseutti tiskin
## takana, lääkelaatikostot ja -hyllyt takaseinällä, itsehoitohyllyt, vuoronumerot, odotustuolit ja henkilövaaka. Kävely player_walker.gd:llä ylhäältä kuvattuna.
## Tiskin valikko (reseptilääkkeet ja käsikauppa) on main.gd:ssä (acted("tiski")), ulko-ovelta exited.
## Paikallinen +X = ulko-ovi, -Z = tiski ja hyllyt takaseinällä, +Z = tien puoli (kamera).

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Walker := preload("res://scripts/player_walker.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")

const HALF := Vector2(6.0, 4.5)
const WALL_H := 3.0
const GREEN := Color(0.05, 0.45, 0.26)
const LINES := ["Seuraava, olkaa hyvä.", "Resepti mukana? Ilman reseptiä vain käsikauppaa.", "Panadol vai Burana? Molemmat on tuolla.",
	"Kolmiolääkkeet vain reseptillä, ei neuvotella.", "Muistakaa juoda vettä.", "Apteekki on auki arkisin yhdeksästä viiteen."]

signal exited
signal acted(kind: String)

## Toimintopisteet: id -> [paikka, vihje].
var spots := {
	"ovi": [Vector3(5.2, 0, 2.2), "[E] Ulos ja mopolle"],
	"tiski": [Vector3(-0.5, 0, -0.9), "[E] Apteekin tiski: reseptilääkkeet ja käsikauppa"],
}
var spot := ""
var hint := ""
var active := false
var busy := false
var walker: CharacterBody3D
var _enter_frame := -1
var built := false
var _pharmacist: Node3D
var _bubble: Label3D
var _bubble_t := 0.0
var _chat_t := 8.0
var _ikkunat: Array[Node3D] = []  # ikkunoiden taivas kellon mukaan


## Rakennetaan vasta ensimmäisellä käynnillä.
func ensure_built() -> void:
	if built:
		return
	built = true
	_build_room()
	_build_counter()
	_build_shelves()
	S.yhdista(self)
	_pharmacist = Looks.make(self, {"model": "female", "shirt": Color(0.96, 0.96, 0.94), "pants": Color(0.2, 0.22, 0.26),
		"shoes": Color(0.95, 0.95, 0.95), "shoe": "lenkkari", "hair": "Hair_Buns", "hair_color": Color(0.35, 0.25, 0.18), "height": 1.66})
	_pharmacist.position = Vector3(-0.5, 0, -3.3)
	_pharmacist.rotation.y = B.yaw_to(Vector3(0, 0, 1))
	_pharmacist.play("Idle", 0.0)
	_bubble = B.bubble(_pharmacist, Vector3(0, 1.85, 0), Color.WHITE, 0.7)
	walker = Walker.new()
	walker.alusta = "tile"
	walker.position = spots.ovi[0]
	walker.bounds = [Rect2(-HALF, HALF * 2.0)]
	add_child(walker)


func enter() -> void:
	ensure_built()
	S.paivita_taivas(_ikkunat, S.kello_min(self))
	active = true
	_enter_frame = Engine.get_process_frames()
	walker.position = spots.ovi[0] + Vector3(-1.2, 0, 0)
	walker.rotation.y = B.yaw_to(Vector3(1, 0, 0))
	walker.activate()
	say("Hyvää päivää! Apteekki palvelee.")


func leave() -> void:
	active = false
	if built:
		walker.controls_enabled = false


func say(text: String, t := 3.4) -> void:
	if _bubble == null:
		return
	_bubble.text = text
	_bubble_t = t
	_pharmacist.play("Idle_Talking", 0.3)


## Valikosta palatessa sama E-painallus ei saa avata uutta toimintoa.
func block_interact() -> void:
	_enter_frame = Engine.get_process_frames()


func _process(delta: float) -> void:
	if not built:
		return
	if _bubble_t > 0.0:
		_bubble_t -= delta
		if _bubble_t <= 0.0:
			_bubble.text = ""
			_pharmacist.play("Idle", 0.3)
	if not active or busy or not walker.controls_enabled:
		hint = ""
		return
	_chat_t -= delta
	if _chat_t <= 0.0:
		_chat_t = randf_range(10.0, 18.0)
		say(LINES.pick_random())
	var p := walker.position
	var best := ""
	var bd := 1.4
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
	if not Input.is_action_just_pressed("interact") or Engine.get_process_frames() == _enter_frame:
		return
	if best == "ovi":
		exited.emit()
	else:
		acted.emit(best)


# --- Rakennus (pinnat ja kalusteet: sisustus.gd) --------------------------------------------------------------------

func _build_room() -> void:
	var kerma := Color(0.93, 0.92, 0.86)
	var seinat := K.tapetti(kerma, kerma, kerma, 3, 0.3, 0.1, 0.9, Color(0.72, 0.82, 0.74))
	S.huone(self, HALF, WALL_H, K.lattia(4, Color(0.75, 0.76, 0.73), Color(0.57, 0.64, 0.6), 0.4), seinat,
		{"oikea": [[5.95, 7.45, 0.0, 2.25]], "taka": [[3.05, 3.95, 0.0, 2.1]], "vasen": [[2.3, 3.8, 0.95, 2.3], [5.2, 6.7, 0.95, 2.3]]},
		Color(0.55, 0.62, 0.56))
	# Vihreä raita (apteekin tunnusväri) paneelin yläreunassa: taka- ja sivuseinät, ovien kohdat auki.
	var o := Vector2(-HALF.x, -HALF.y)
	S.lista(self, Vector2(HALF.x, -HALF.y), Vector2(HALF.x, HALF.y), 0.85, 0.09, 0.014, GREEN, [[5.85, 7.55]])
	S.lista(self, Vector2(-HALF.x, HALF.y), o, 0.85, 0.09, 0.014, GREEN)
	# Ulko-ovi oikealla, varaston ovi hyllyjen välissä, ikkunat vasemmalla verhoineen ja pattereineen.
	var ulko := S.ovi(1.5, 2.25, 2, Color(0.88, 0.88, 0.85), Color(0.88, 0.88, 0.85))
	_ikkunat.append(ulko)
	S.aseta(self, ulko, Vector3(HALF.x, 0, 2.2), Vector3(-1, 0, 0))
	S.aseta(self, S.poistumiskyltti(), Vector3(HALF.x, 2.55, 2.2), Vector3(-1, 0, 0))
	S.aseta(self, S.kuramatto(Vector2(1.4, 0.9)), Vector3(HALF.x - 0.6, 0, 2.2), Vector3(-1, 0, 0))
	S.aseta(self, S.ovi(0.9, 2.1, 0, Color(0.87, 0.88, 0.84), Color(0.87, 0.88, 0.84), {"kyltti": "HENKILÖKUNTA", "kyltti_koko": 14}),
		Vector3(-2.5, 0, -HALF.y), Vector3(0, 0, 1))
	for z: float in [-1.45, 1.45]:
		var ik := S.ikkuna(1.5, 1.35, 2, 1)
		_ikkunat.append(ik)
		S.aseta(self, ik, Vector3(-HALF.x, 0.95, z), Vector3(1, 0, 0))
		S.aseta(self, S.verhot(1.5, 1.35, K.kangas(Color(0.95, 0.95, 0.9), 1, Color(0.62, 0.78, 0.66), Color(0.9, 0.92, 0.86), 0.05), 0.1, 0.26, Color(0.85, 0.85, 0.82)),
			Vector3(-HALF.x, 0.95, z), Vector3(1, 0, 0))
		S.aseta(self, K.patteri(1.2), Vector3(-HALF.x, 0, z), Vector3(1, 0, 0))
	for x: float in [-0.35, 0.3]:
		var k := K.kasvi(x > 0.0)
		k.position = Vector3(-HALF.x + 0.1, 0.95, 1.45 + x)
		add_child(k)
	# APTEEKKI-kyltti ja valaistu vihreä risti takaseinällä hyllyjen yläpuolella.
	var sign_p := B.sign_plate(self, "APTEEKKI", GREEN, Color.WHITE, 0.42, 62, Color(0.9, 0.95, 0.9), "lihava", {"laji": Kyltit.AKRYYLI, "ruuvit": 0.0, "hehku": 0.7})
	sign_p.position = Vector3(-0.5, 2.68, -HALF.y + 0.03)
	for arm: Vector3 in [Vector3(0.5, 0.17, 0.07), Vector3(0.17, 0.5, 0.07)]:
		S.laatikko(self, arm + Vector3(0.03, 0.03, -0.01), Vector3(-2.5, 2.62, -HALF.y + 0.03), K.emali(Color(0.9, 0.92, 0.9)))
		S.laatikko(self, arm, Vector3(-2.5, 2.62, -HALF.y + 0.036), K.hehku(Color(0.05, 0.62, 0.3), 1.1))
	var notice := B.sign_plate(self, "Kolmiolääkkeet ▲\nvain reseptillä", Color(0.97, 0.97, 0.95), Color(0.75, 0.08, 0.08), 0.17,
			26, Color(0.75, 0.08, 0.08), "virallinen", {"laji": Kyltit.PAPERI, "ruuvit": 0.0})
	notice.position = Vector3(3.0, 2.68, -HALF.y + 0.03)
	S.aseta(self, S.kello(0.18, S.kello_min(self)), Vector3(5.2, 2.3, -HALF.y))
	S.aseta(self, S.numerotaulu("47"), Vector3(1.3, 2.66, -HALF.y))
	# Valot: putket seinien yläosassa (kattolamppu roikkuisi yläkamerasta tyhjän päällä) ja yleisvalo.
	S.aseta(self, S.loisteputki(1.25), Vector3(-HALF.x, 2.75, 0.0), Vector3(1, 0, 0))
	S.aseta(self, S.loisteputki(1.25), Vector3(HALF.x, 2.75, -1.6), Vector3(-1, 0, 0))
	S.valo(self, Vector3(-2.2, 2.6, -1.0), Color(1.0, 0.98, 0.93), 0.7, 9.0)
	S.valo(self, Vector3(2.6, 2.6, 0.9), Color(1.0, 0.98, 0.93), 0.7, 9.0)


## Tiski asiakkaan puolelta peililevyin; päällä kassa, pääte, reseptikori ja pientavaraa. Asiakastila: vuoronumerot, tuolit, vaaka.
func _build_counter() -> void:
	var t := S.aseta(self, S.tiski(6.4, 0.8, 1.1, Color(0.95, 0.95, 0.92), Color(0.18, 0.47, 0.33)), Vector3(-0.5, 0, -2.2))
	var kansi := 1.1
	S.aseta(t, S.kassakone(), Vector3(2.3, kansi, -0.05), Vector3(0, 0, -1))
	S.aseta(t, S.paate(), Vector3(-1.1, kansi, -0.02), Vector3(0, 0, -1))
	S.aseta(t, S.messinkivaaka(), Vector3(-2.75, kansi, 0.05))
	S.aseta(t, S.huhmar(), Vector3(-2.4, kansi, 0.12))
	# Reseptikori: odottavat paperipussit nimilappuineen.
	var e := S.Era.new()
	for i in 4:
		e.laatikko(Vector3(0.42, 0.012, 0.012), Vector3(0.75, kansi + 0.02 + i * 0.035, 0.05 + 0.16), Color(0.6, 0.6, 0.62))
		e.laatikko(Vector3(0.42, 0.012, 0.012), Vector3(0.75, kansi + 0.02 + i * 0.035, 0.05 - 0.16), Color(0.6, 0.6, 0.62))
		for sx: float in [-1.0, 1.0]:
			e.laatikko(Vector3(0.012, 0.012, 0.32), Vector3(0.75 + sx * 0.21, kansi + 0.02 + i * 0.035, 0.05), Color(0.6, 0.6, 0.62))
	for i in 6:
		var x := 0.59 + i * 0.062
		e.laatikko(Vector3(0.045, 0.2, 0.13), Vector3(x, kansi + 0.11, 0.05 + 0.01 * float(i % 3)), Color(0.94, 0.94, 0.9), Vector3(0, 0, 4 - 3 * (i % 3)))
		e.laatikko(Vector3(0.047, 0.05, 0.132), Vector3(x, kansi + 0.13, 0.05 + 0.01 * float(i % 3)), GREEN, Vector3(0, 0, 4 - 3 * (i % 3)))
	# Kurkkupastilliteline ja kynä ketjussa.
	for r in 3:
		e.laatikko(Vector3(0.3, 0.008, 0.07), Vector3(1.55, kansi + 0.05 + r * 0.085, 0.2 - r * 0.055), Color(0.9, 0.9, 0.88), Vector3(12, 0, 0))
		for i in 4:
			S.pakkaus(e, 2, Vector3(1.44 + i * 0.073, kansi + 0.055 + r * 0.085, 0.2 - r * 0.055),
				[Color(0.2, 0.5, 0.8), Color(0.85, 0.7, 0.1), Color(0.75, 0.15, 0.2), Color(0.25, 0.6, 0.35)][(i + r) % 4], Vector3(0.062, 0.05, 0.02))
	for sx: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.008, 0.26, 0.2), Vector3(1.55 + sx * 0.155, kansi + 0.13, 0.13), Color(0.9, 0.9, 0.88))
	e.lierio(0.004, 0.004, 0.13, Vector3(-0.2, kansi + 0.008, 0.22), Color(0.1, 0.2, 0.6), Vector3(90, 40, 0))
	e.laatikko(Vector3(0.21, 0.002, 0.15), Vector3(-0.35, kansi + 0.001, 0.2), Color(0.97, 0.97, 0.94), Vector3(0, 7, 0))
	e.valmis(t, "Tiskitavarat")
	var ky := B.sign_plate(t, "RESEPTIT", GREEN, Color.WHITE, 0.14, 24, Color(0.9, 0.95, 0.9), "lihava", {"ruuvit": 0.0, "kuluma": 0.1})
	ky.position = Vector3(0, 0.78, 0.435)
	S.aseta(self, S.vuoronumerolaite(), Vector3(4.2, 0, -0.6), Vector3(0.6, 0, 1))
	S.este(self, Vector3(0.3, 1.3, 0.3), Vector3(4.2, 0.65, -0.6))
	# Odotuspaikka: tuolit, lehtipöytä, kasvi, vaaka ja roskakori.
	S.aseta(self, S.tuolirivi(3, Color(0.16, 0.42, 0.32)), Vector3(-3.8, 0, 2.85), Vector3(0, 0, -1))
	var poyta := K.poyta(Vector2(0.62, 0.5), 0, Color(0.72, 0.55, 0.36))
	poyta.position = Vector3(-2.5, 0, 2.9)
	poyta.scale.y = 0.72
	add_child(poyta)
	for q: Array in [[-0.14, 6, 1], [0.15, 3, 4]]:
		S.aseta(self, S.lehtipino(q[1], q[2]), Vector3(-2.5 + q[0], _poydan_pinta(poyta), 2.9), Vector3(0.2, 0, 1))
	S.aseta(self, S.lattiakasvi(0, 1.35, 3), Vector3(-5.55, 0, 3.75))
	S.aseta(self, S.henkilovaaka(), Vector3(-5.55, 0, 0.02), Vector3(1, 0, 0))
	S.aseta(self, S.roskakori(0), Vector3(-1.95, 0, 3.0), Vector3(0, 0, -1))


func _poydan_pinta(p: Node3D) -> float:
	var y := 0.0
	for mi: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false):
		var ab := p.transform * (mi.transform * mi.get_aabb())
		y = maxf(y, ab.end.y)
	return y


## Takaseinän lääkelaatikostot ja avohyllyt, oikean seinän itsehoitohylly ja matala keskihylly, julisteet.
func _build_shelves() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var varit := [Color(0.16, 0.45, 0.7), Color(0.78, 0.16, 0.16), Color(0.2, 0.55, 0.35), Color(0.9, 0.62, 0.12), Color(0.45, 0.25, 0.55), Color(0.1, 0.6, 0.65),
		Color(0.85, 0.4, 0.5), Color(0.35, 0.4, 0.45)]
	for hy: Array in [[-4.45, 2.7], [-0.55, 2.7], [2.55, 3.1]]:
		var x: float = hy[0]
		var lev: float = hy[1]
		S.aseta(self, S.laatikosto(lev, 1.0, 0.45, 9 if lev < 3.0 else 10, 5), Vector3(x, 0, -HALF.y))
		var h := S.aseta(self, S.avohylly(lev, 1.35, 0.3, 4, Color(0.94, 0.94, 0.91), Color(0.2, 0.55, 0.38), false, false), Vector3(x, 1.0, -HALF.y))
		var e := S.Era.new()
		for y: float in h.get_meta("tasot"):
			S.pakkausrivi(e, -lev / 2.0 + 0.04, lev / 2.0 - 0.04, y, 0.235, 0.2, rng, varit, [0, 0, 0, 1, 2, 3], 1)
		e.valmis(h, "Laakkeet")
	# Pesuallas ja lääkkeiden valmistuspöytä nurkassa.
	S.aseta(self, K.pesuallas(), Vector3(5.2, 0, -HALF.y))
	# Itsehoitohylly oikealla seinällä.
	var it := S.aseta(self, S.avohylly(2.1, 1.75, 0.42, 4), Vector3(HALF.x, 0, 0.1), Vector3(-1, 0, 0))
	var e2 := S.Era.new()
	for y: float in it.get_meta("tasot"):
		S.pakkausrivi(e2, -1.01, 1.01, y, 0.34, 0.26, rng, varit, [0, 1, 2, 3, 3], 3)
	e2.valmis(it, "Itsehoito")
	var ky := B.sign_plate(it, "ITSEHOITO", GREEN, Color.WHITE, 0.17, 28, Color(0.9, 0.95, 0.9), "lihava", {"ruuvit": 0.0, "kuluma": 0.1})
	ky.position = Vector3(0, 1.9, 0.03)
	# Matala keskihylly: iho- ja hiustuotteet molemmin puolin.
	for puoli: float in [1.0, -1.0]:
		var k := S.aseta(self, S.avohylly(1.8, 1.05, 0.34, 3), Vector3(1.1, 0, 2.3), Vector3(0, 0, puoli))
		var e3 := S.Era.new()
		for y: float in k.get_meta("tasot"):
			S.pakkausrivi(e3, -0.86, 0.86, y, 0.27, 0.2, rng, varit, [1, 2, 3, 3], 3)
		for i in 7:  # tarjouspurkit hyllyn päällä
			if puoli > 0.0:
				S.pakkaus(e3, 3, Vector3(-0.6 + i * 0.2, 1.05, 0.12), varit[(i * 3) % varit.size()], Vector3(0.07, 0.2, 0.07))
		e3.valmis(k, "Kosmetiikka")
	S.aseta(self, S.tietojuliste("HAMMASPESU\n2 x PÄIVÄSSÄ", 0, Color(0.9, 0.95, 0.97), Color(0.35, 0.65, 0.85), Vector2(0.55, 0.78), {"kehys": Color(0.85, 0.85, 0.83)}),
		Vector3(-HALF.x, 1.75, -3.4), Vector3(1, 0, 0))
	S.aseta(self, S.tietojuliste("SUOJAA IHOSI", 4, Color(0.55, 0.8, 0.92), Color(0.95, 0.5, 0.15), Vector2(0.55, 0.78), {"kehys": Color(0.85, 0.85, 0.83)}),
		Vector3(-HALF.x, 1.75, 3.55), Vector3(1, 0, 0))
	S.aseta(self, S.tietojuliste("SYDÄMEN ASIALLA", 1, Color(0.97, 0.95, 0.9), Color(0.82, 0.12, 0.15), Vector2(0.5, 0.7), {"kehys": Color(0.85, 0.85, 0.83)}),
		Vector3(HALF.x, 1.75, -2.6), Vector3(-1, 0, 0))
	S.aseta(self, S.esiteteline(3, 3, 5), Vector3(HALF.x, 1.5, 3.75), Vector3(-1, 0, 0))
	S.aseta(self, S.sammutin(), Vector3(HALF.x, 0.35, -3.7), Vector3(-1, 0, 0))
	S.aseta(self, S.sahko(1), Vector3(HALF.x, 1.1, 1.27), Vector3(-1, 0, 0))
	S.aseta(self, S.sahko(0), Vector3(-HALF.x, 0.25, 0.0), Vector3(1, 0, 0))
