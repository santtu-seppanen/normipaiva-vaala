extends Node3D
## Kajaanin vanhan linja-autoaseman (Tiihonen 1968) odotushalli sisältä: terrazzolattia, ruskea rimapaneeli seinien
## alaosassa ja valkoinen yläosa, oranssit 70-luvun kiinteät tuolirivit selkä selkää vasten, Matkahuollon tiski
## takaseinällä (virkailija lasin takana, MATKAHUOLTO-kyltti), lähtevien vuorojen taulu, kioski -X-päädyssä (lehdet,
## makeiset, kahvi), säilytyslokerot ja WC-ovi +X-päädyssä, seinäkello ja loisteputket. Odottajia penkeillä.
## Kävely player_walker.gd:llä ylhäältä kuvattuna (kamera +Z:n puolelta). Paikallinen +Z = laiturien puoli (matala
## lasiseinä, kaksi pariovea "LAITUREILLE": ulos Kajaanin pihalle), -Z = takaseinä (tiski ja taulu).
## main.gd: tila "in_linja", tiski -> keskustelu "matkahuolto", kioski -> "linja_kioski", taulu -> lähtevät vuorot.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Walker := preload("res://scripts/player_walker.gd")

const HALF := Vector2(9.0, 5.5)
const WALL_H := 3.4
const FLOOR_A := Color(0.74, 0.72, 0.68)  # terrazzo
const FLOOR_B := Color(0.66, 0.64, 0.6)
const PANEL := Color(0.45, 0.29, 0.16)
const UPPER := Color(0.92, 0.91, 0.87)
const SEAT := Color(0.9, 0.45, 0.12)  # oranssi muovi
const MH_BLUE := Color(0.12, 0.25, 0.62)
const SEAT_Y := 0.46  # istuimen yläpinta

var spot := ""
## id -> [paikka, vihje]. ovi0 ja ovi1 vastaavat aseman pariovia (kajaani.gd spots linja_halli0/1).
var spots := {
	"ovi0": [Vector3(-4.5, 0, 4.9), "[E] Ulos laitureille"],
	"ovi1": [Vector3(4.5, 0, 4.9), "[E] Ulos laitureille"],
	"tiski": [Vector3(0.0, 0, -3.6), "[E] Matkahuollon tiski: liput ja aikataulut"],
	"taulu": [Vector3(5.6, 0, -4.2), "[E] Lähtevät linja-autot"],
	"kioski": [Vector3(-7.0, 0, -1.6), "[E] Kioski: kahvi, munkki ja Iltalehti"],
	"lokero": [Vector3(7.55, 0, -2.3), "[E] Säilytyslokerot"],  # luku 7 (#170): kuriirin lokero 14 (rikos/kuriiri.gd)
}
## Säilytyslokerot +X-päädyssä: LOKERO_SARAKKEET saraketta (Z) x LOKERO_RIVIT riviä, numerot sarakkeittain ylhäältä alas
## (pelaaja katsoo +X:ään: 1–4 vasemmalla eli -Z:ssa). Lokero 14 (sarake 3, toinen ylhäältä) on oikea lokero: ovi
## saranassa (-Z-reuna), sisällä kirjekuori ja toimituksen jälkeen paketti (lokero_nayta, lokero_toimitus).
const LOKERO_X := HALF.x - 0.35  # lokeroston keskikohta X:ssä (syvyys 0,5, etupinta HALF.x - 0,6)
const LOKERO_Z0 := -3.95  # ensimmäisen sarakkeen keskikohta
const LOKERO_W := 0.62  # sarakkeen leveys (Z)
const LOKERO_H := 0.5  # rivin korkeus
const LOKERO_SARAKKEET := 4
const LOKERO_RIVIT := 4
const LOKERO_14 := Vector2i(3, 1)  # [sarake, rivi ylhäältä]
## Odottajat: ulkonäkö, paikka, katse ja asento ("Sitting_Idle" tuolirivillä, "Idle" seisoo).
const PEOPLE := [
	{"name": "Mummo", "at": Vector3(-1.0, 0, 0.5), "face": Vector3(0, 0, 1), "pose": "Sitting_Idle",
		"look": {"model": "female", "shirt": Color(0.55, 0.2, 0.3), "pants": Color(0.25, 0.22, 0.3), "shoes": Color(0.15, 0.12, 0.1),
			"hair": "Hair_Long", "old": true, "hair_color": Color(0.82, 0.82, 0.8), "height": 1.58, "belly": 0.4}},
	{"name": "Varusmies", "at": Vector3(2.0, 0, -0.5), "face": Vector3(0, 0, -1), "pose": "Sitting_Idle",
		"look": {"shirt": Color(0.3, 0.34, 0.22), "pants": Color(0.3, 0.34, 0.22), "shoes": Color(0.08, 0.08, 0.08), "shoe": "tyokenka",
			"hair": "Hair_Buzzed", "hair_color": Color(0.35, 0.25, 0.15), "height": 1.8}},
	{"name": "Opiskelija", "at": Vector3(3.0, 0, 0.5), "face": Vector3(0, 0, 1), "pose": "Sitting_Idle",
		"look": {"model": "female", "shirt": Color(0.2, 0.45, 0.55), "pants": Color(0.15, 0.18, 0.3), "shoes": Color(0.9, 0.9, 0.88),
			"shoe": "lenkkari", "hair": "Hair_Long", "hair_color": Color(0.3, 0.2, 0.12), "height": 1.66}},
	{"name": "Matkamies", "at": Vector3(4.6, 0, -3.2), "face": Vector3(0.3, 0, -1), "pose": "Idle",
		"look": {"shirt": Color(0.6, 0.55, 0.45), "pants": Color(0.3, 0.28, 0.25), "shoes": Color(0.2, 0.15, 0.1),
			"hair": "Hair_Buzzed", "hair_color": Color(0.5, 0.45, 0.4), "height": 1.78, "belly": 0.6}},
]
const AMBIENT := ["Kuhmon auto on taas myöhässä.", "Onkohan Oulun pikavuorossa tilaa?", "Lomille, lomille!",
	"Ostin lipun jo eilen, varmuuden vuoksi.", "Tuolta grillistä saa hyvät makkaraperunat.", "Kahvi on kioskilla parempaa kuin junassa."]

signal exited(where: String)
signal acted(kind: String)

var active := false
var busy := false
var walker: CharacterBody3D
var hint := ""
var built := false
var clerk: Node3D
var kiosk_seller: Node3D
var _enter_frame := -1
var _people: Array[Node3D] = []
var _bubbles := {}
var _board: Label3D
var _chat_t := 6.0
var lokero_ovi: Node3D  # lokeron 14 oven saranasolmu (rotation.y: 0 kiinni, LOKERO_AUKI auki)
var _lokero_kuori: Node3D
var _lokero_paketti: Node3D
var _lokero_tw: Tween
const LOKERO_AUKI := -1.75  # ovi kääntyy hallin puolelle (-X)


func ensure_built() -> void:
	if built:
		return
	built = true
	_build_room()
	_build_counter()
	_build_furniture()
	_build_people()
	walker = Walker.new()
	walker.alusta = "tile"
	walker.position = spots.ovi0[0]
	walker.bounds = [Rect2(-HALF, HALF * 2.0)]
	add_child(walker)


## from: "ovi0" tai "ovi1" (aseman pariovi, josta tultiin).
func enter(from := "ovi0") -> void:
	ensure_built()
	for who in _bubbles:
		_bubbles[who].text = ""
	active = true
	busy = false
	_enter_frame = Engine.get_process_frames()
	walker.position = (spots[from][0] as Vector3) + Vector3(0, 0, -1.0)
	walker.rotation.y = B.yaw_to(Vector3(0, 0, -1))
	walker.activate()


func leave() -> void:
	active = false
	if walker != null:
		walker.controls_enabled = false


func set_board(text: String) -> void:
	if _board != null:
		_board.text = text


func block_interact() -> void:
	_enter_frame = Engine.get_process_frames()


## Osan oma hahmo hallissa (rikos/kuriiri.gd lokeromies): puhekupla kuten odottajilla. poista_puhuja ennen hahmon
## vapautusta (kuplat käydään läpi _processissa).
func lisaa_puhuja(who: Node3D) -> void:
	if not _bubbles.has(who):
		_bubbles[who] = B.bubble(who, Vector3(0, 1.85, 0), Color.WHITE, 0.7)


func poista_puhuja(who: Node3D) -> void:
	_bubbles.erase(who)


## Lokeron 14 tila heti (testikuvat, tallennuksen jatko): ovi auki tai kiinni, kirjekuori ja paketti näkyvissä tai ei.
func lokero_nayta(auki: bool, kuori: bool, paketti: bool) -> void:
	ensure_built()
	if _lokero_tw != null and _lokero_tw.is_valid():
		_lokero_tw.kill()
	lokero_ovi.rotation.y = LOKERO_AUKI if auki else 0.0
	_lokero_kuori.visible = kuori
	_lokero_paketti.visible = paketti


## Toimitus (rikos/kuriiri.gd): ovi aukeaa, kirjekuori lähtee, paketti jää ja ovi painuu kiinni.
func lokero_toimitus() -> void:
	lokero_nayta(false, true, false)
	Sfx.play("rattle", -8.0, 1.3)
	_lokero_tw = create_tween()
	_lokero_tw.tween_property(lokero_ovi, "rotation:y", LOKERO_AUKI, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_lokero_tw.tween_interval(0.6)
	_lokero_tw.tween_callback(func() -> void:
		_lokero_kuori.visible = false
		_lokero_paketti.visible = true
		Sfx.play("cloth", -8.0))
	_lokero_tw.tween_interval(0.9)
	_lokero_tw.tween_property(lokero_ovi, "rotation:y", 0.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_lokero_tw.tween_callback(func() -> void: Sfx.play("door_close", -9.0, 1.4))


## Puhekupla hahmon pään yllä (virkailija, myyjä tai odottaja).
func say(who: Node3D, text: String, t := 3.6) -> void:
	if not _bubbles.has(who):
		return
	var b: Label3D = _bubbles[who]
	b.text = text
	b.set_meta("t", t)


func _process(delta: float) -> void:
	if not built:
		return
	for who in _bubbles:
		var b: Label3D = _bubbles[who]
		if b.text == "":
			continue
		var left: float = b.get_meta("t") - delta
		b.set_meta("t", left)
		if left <= 0.0:
			b.text = ""
	if not active or busy or not walker.controls_enabled:
		hint = ""
		return
	_chat_t -= delta
	if _chat_t <= 0.0:
		_chat_t = randf_range(10.0, 18.0)
		say(_people.pick_random(), AMBIENT.pick_random())
	var p := walker.position
	var best := ""
	var bd := 1.5
	for id in spots:
		var d := Vector2(p.x - spots[id][0].x, p.z - spots[id][0].z).length()
		if d < bd:
			bd = d
			best = id
	spot = best
	hint = "" if best == "" else spots[best][1]
	if best == "" or not Input.is_action_just_pressed("interact") or Engine.get_process_frames() == _enter_frame:
		return
	if best.begins_with("ovi"):
		exited.emit(best)
	else:
		acted.emit(best)


# --- Rakennus ---------------------------------------------------------------------

func _build_room() -> void:
	B.mesh(self, B.boxm(Vector3(80, 0.2, 80)), Vector3(0, -0.2, 0), Color(0.06, 0.06, 0.07))
	# Terrazzolattia ruuduittain kahdella sävyllä ja tummia kivirouheen pilkkuja.
	B.mesh(self, B.boxm(Vector3(HALF.x * 2.0, 0.1, HALF.y * 2.0)), Vector3(0, -0.05, 0), FLOOR_A)
	for ix in int(HALF.x * 2.0 / 1.2):
		for iz in int(HALF.y * 2.0 / 1.2):
			if (ix + iz) % 2 == 0:
				B.mesh(self, B.boxm(Vector3(1.18, 0.008, 1.18)), Vector3(-HALF.x + 0.6 + ix * 1.2, 0.004, -HALF.y + 0.6 + iz * 1.2), FLOOR_B)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1968
	var dots := MultiMesh.new()
	dots.transform_format = MultiMesh.TRANSFORM_3D
	dots.mesh = B.boxm(Vector3(0.022, 0.006, 0.016))
	dots.instance_count = 1400
	for i in dots.instance_count:
		dots.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU),
			Vector3(rng.randf_range(-HALF.x, HALF.x), 0.01, rng.randf_range(-HALF.y, HALF.y))))
	var dm := MultiMeshInstance3D.new()
	dm.multimesh = dots
	dm.material_override = B.mat(Color(0.48, 0.46, 0.42))
	add_child(dm)
	# Seinät: takaseinä ja päädyt täysikorkeina, laiturien puoli matalana (kamera); alaosaan rimapaneeli.
	for w in [[Vector2(-HALF.x, -HALF.y), Vector2(HALF.x, -HALF.y)], [Vector2(-HALF.x, -HALF.y), Vector2(-HALF.x, HALF.y)],
			[Vector2(HALF.x, -HALF.y), Vector2(HALF.x, HALF.y)]]:
		B.wall(self, w[0], w[1], WALL_H, UPPER, WALL_H)
	B.mesh(self, B.boxm(Vector3(HALF.x * 2.0, 1.2, 0.04)), Vector3(0, 0.6, -HALF.y + 0.12), PANEL)
	for sx: float in [-1.0, 1.0]:
		B.mesh(self, B.boxm(Vector3(0.04, 1.2, HALF.y * 2.0)), Vector3(sx * (HALF.x - 0.12), 0.6, 0), PANEL)
	for i in int(HALF.x * 2.0 / 0.25):
		B.mesh(self, B.boxm(Vector3(0.02, 1.2, 0.02)), Vector3(-HALF.x + 0.12 + i * 0.25, 0.6, -HALF.y + 0.15), PANEL.darkened(0.3))
	B.mesh(self, B.boxm(Vector3(HALF.x * 2.0, 0.06, 0.06)), Vector3(0, 1.22, -HALF.y + 0.15), Color(0.3, 0.18, 0.1))
	# Laiturien puoli: matala ruskea alaosa ja lasiseinän puitteet, pariovien kohdalla aukko ja kynnys.
	var brown := Color(0.26, 0.17, 0.11)
	var x := -HALF.x
	for d: String in ["ovi0", "ovi1"]:
		var dx: float = spots[d][0].x
		B.wall(self, Vector2(x, HALF.y), Vector2(dx - 1.0, HALF.y), 0.55, brown, 0.55)
		x = dx + 1.0
		B.mesh(self, B.boxm(Vector3(2.0, 0.04, 0.3)), Vector3(dx, 0.02, HALF.y), Color(0.35, 0.35, 0.36))
		for e: float in [-0.5, 0.5]:  # lasiovet auki sisäänpäin
			var leaf := B.mesh(self, B.boxm(Vector3(0.9, 0.55, 0.05)), Vector3(dx + e * 1.9, 0.28, HALF.y - 0.45), brown)
			leaf.rotation.y = e * 1.2
		var lp := B.sign_plate(self, "LAITUREILLE  →", MH_BLUE, Color.WHITE, 0.22, 34)
		lp.position = Vector3(dx, 0.8, HALF.y - 0.05)
		lp.rotation.x = -0.6  # kallistettu kameraan päin (matalan seinän yläreunassa)
	B.wall(self, Vector2(x, HALF.y), Vector2(HALF.x, HALF.y), 0.55, brown, 0.55)
	# Loisteputket ja valo.
	for i in 4:
		var lx := -6.0 + i * 4.0
		var tube := B.mesh(self, B.boxm(Vector3(1.4, 0.06, 0.14)), Vector3(lx, WALL_H - 0.1, -1.0), Color(0.95, 0.97, 1.0))
		tube.material_override = B.unshaded(Color(0.95, 0.97, 1.0))
		var light := OmniLight3D.new()
		light.position = Vector3(lx, WALL_H - 0.4, 0.0)
		light.omni_range = 8.0
		light.light_energy = 0.6
		light.light_color = Color(0.92, 0.96, 1.0)
		add_child(light)
	# Seinäkello takaseinällä tiskin yllä.
	var clock := B.mesh(self, B.cyl(0.32, 0.32, 0.05, 24), Vector3(-3.2, 2.6, -HALF.y + 0.16), Color.WHITE, Vector3(90, 0, 0))
	clock.material_override = B.unshaded(Color(0.97, 0.97, 0.93))
	B.mesh(self, B.cyl(0.34, 0.34, 0.04, 24), Vector3(-3.2, 2.6, -HALF.y + 0.14), Color(0.15, 0.15, 0.16), Vector3(90, 0, 0))
	B.mesh(self, B.boxm(Vector3(0.03, 0.24, 0.02)), Vector3(-3.2, 2.7, -HALF.y + 0.2), Color(0.05, 0.05, 0.05))
	B.mesh(self, B.boxm(Vector3(0.18, 0.03, 0.02)), Vector3(-3.12, 2.6, -HALF.y + 0.2), Color(0.05, 0.05, 0.05))


## Matkahuollon tiski takaseinällä: puinen tiski, lasiseinä puhereikineen, kassakone ja lippupino, virkailija,
## MATKAHUOLTO-kyltti sinisellä levyllä ja pyöreä merkki; vieressä lähtevien vuorojen taulu.
func _build_counter() -> void:
	var cz := -HALF.y + 1.0
	B.solid(self, Vector3(4.6, 1.05, 0.7), Vector3(0, 0.52, cz + 0.35), Color(0.5, 0.33, 0.18))
	B.mesh(self, B.boxm(Vector3(4.7, 0.05, 0.8)), Vector3(0, 1.07, cz + 0.35), Color(0.82, 0.8, 0.74))  # laminaattikansi
	for k in 3:
		var gx := -1.5 + k * 1.5
		var g := B.mesh(self, B.boxm(Vector3(1.4, 1.1, 0.03)), Vector3(gx, 1.65, cz + 0.1), Color(0.7, 0.8, 0.85))
		g.material_override = B.unshaded(Color(0.75, 0.85, 0.9, 0.35))
		B.mesh(self, B.boxm(Vector3(0.05, 1.1, 0.06)), Vector3(gx - 0.72, 1.65, cz + 0.1), Color(0.75, 0.76, 0.78))
		B.mesh(self, B.cyl(0.07, 0.07, 0.035, 12), Vector3(gx, 1.45, cz + 0.1), Color(0.6, 0.6, 0.62), Vector3(90, 0, 0))  # puhereikä
		B.mesh(self, B.boxm(Vector3(0.5, 0.03, 0.2)), Vector3(gx, 1.1, cz + 0.25), Color(0.6, 0.6, 0.62))  # rahakouru
	B.mesh(self, B.boxm(Vector3(0.05, 1.1, 0.06)), Vector3(2.27, 1.65, cz + 0.1), Color(0.75, 0.76, 0.78))
	B.mesh(self, B.boxm(Vector3(4.6, 0.08, 0.1)), Vector3(0, 2.22, cz + 0.1), Color(0.75, 0.76, 0.78))
	# Kassakone ja lippukone tiskin takana, lomakehylly takaseinällä.
	B.mesh(self, B.boxm(Vector3(0.4, 0.22, 0.35)), Vector3(-0.6, 1.2, cz - 0.15), Color(0.85, 0.84, 0.8))
	B.mesh(self, B.boxm(Vector3(0.3, 0.1, 0.12)), Vector3(-0.6, 1.36, cz - 0.25), Color(0.1, 0.12, 0.1))
	B.mesh(self, B.boxm(Vector3(0.3, 0.3, 0.3)), Vector3(0.6, 1.25, cz - 0.15), Color(0.35, 0.36, 0.38))
	B.mesh(self, B.boxm(Vector3(2.4, 1.6, 0.3)), Vector3(0, 1.4, -HALF.y + 0.3), Color(0.55, 0.36, 0.2))
	for k in 4:
		B.mesh(self, B.boxm(Vector3(2.3, 0.03, 0.28)), Vector3(0, 0.75 + k * 0.4, -HALF.y + 0.3), Color(0.4, 0.26, 0.14))
		for j in 6:
			B.mesh(self, B.boxm(Vector3(0.22, 0.28, 0.04)), Vector3(-1.0 + j * 0.4, 0.9 + k * 0.4, -HALF.y + 0.36),
				[Color(0.95, 0.95, 0.9), Color(0.75, 0.85, 0.95), Color(0.95, 0.88, 0.6)][(j + k) % 3])
	# Kyltti: MATKAHUOLTO ja pyöreä merkki.
	var mp := B.sign_plate(self, "MATKAHUOLTO", MH_BLUE, Color.WHITE, 0.4, 70)
	mp.position = Vector3(0.4, 2.75, -HALF.y + 0.18)
	var logo := Node3D.new()
	logo.position = Vector3(-1.9, 2.75, -HALF.y + 0.18)
	add_child(logo)
	B.mesh(logo, B.cyl(0.34, 0.34, 0.04, 28), Vector3.ZERO, MH_BLUE, Vector3(90, 0, 0))
	B.mesh(logo, B.cyl(0.23, 0.23, 0.05, 28), Vector3.ZERO, Color(0.97, 0.97, 0.97), Vector3(90, 0, 0))
	B.mesh(logo, B.boxm(Vector3(0.68, 0.1, 0.055)), Vector3.ZERO, MH_BLUE)
	var lip := B.sign_plate(self, "LIPUT · PAKETIT · AIKATAULUT", Color(0.97, 0.97, 0.95), MH_BLUE, 0.2, 30)
	lip.position = Vector3(0, 2.38, cz + 0.12)
	# Lähtevien vuorojen taulu: tumma levy reunuksineen, keltainen teksti (main.gd set_board).
	var bx: float = spots.taulu[0].x
	B.mesh(self, B.boxm(Vector3(2.5, 1.6, 0.06)), Vector3(bx, 2.1, -HALF.y + 0.14), Color(0.8, 0.8, 0.8))
	B.mesh(self, B.boxm(Vector3(2.4, 1.5, 0.07)), Vector3(bx, 2.1, -HALF.y + 0.15), Color(0.04, 0.06, 0.16))
	var head := B.sign_plate(self, "LÄHTEVÄT · AVGÅENDE", MH_BLUE, Color.WHITE, 0.2, 30)
	head.position = Vector3(bx, 3.08, -HALF.y + 0.15)
	# Vasen tasaus ankkuroituu sijaintiin (ei rivitystä): teksti alkaa levyn vasemmasta reunasta.
	_board = B.label(self, "", Vector3(bx - 1.1, 2.1, -HALF.y + 0.2), 26, Color(1.0, 0.85, 0.2))
	_board.pixel_size = 0.0045  # 2,3 m levy: 27 merkin rivi mahtuu
	_board.outline_size = 0
	_board.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_board.font = SystemFont.new()
	(_board.font as SystemFont).font_names = PackedStringArray(["DejaVu Sans Mono", "Liberation Mono", "Courier New", "monospace"])


func _build_furniture() -> void:
	# Kiinteät tuolirivit (oranssi muovi, kromiputkijalat) selkä selkää vasten, kaksi riviparia.
	for rx: float in [-1.0, 3.0]:
		for side: float in [-1.0, 1.0]:
			for k in 5:
				var sx := rx - 1.0 + k * 0.5
				B.mesh(self, B.boxm(Vector3(0.46, 0.06, 0.44)), Vector3(sx, SEAT_Y - 0.03, side * 0.42), SEAT)
				B.mesh(self, B.boxm(Vector3(0.46, 0.46, 0.05)), Vector3(sx, SEAT_Y + 0.26, side * 0.17), SEAT.darkened(0.05))
		B.mesh(self, B.boxm(Vector3(2.6, 0.05, 0.08)), Vector3(rx, 0.3, 0), Color(0.75, 0.76, 0.78))
		for e: float in [-1.2, 1.2]:
			B.mesh(self, B.boxm(Vector3(0.06, 0.42, 1.0)), Vector3(rx + e, 0.21, 0), Color(0.7, 0.71, 0.73))
		var body := StaticBody3D.new()
		body.position = Vector3(rx, 0, 0)
		body.add_child(B.box_shape(Vector3(2.6, 1.0, 1.0), Vector3(0, 0.5, 0)))
		add_child(body)
		B.mesh(self, B.cyl(0.18, 0.16, 0.55, 12), Vector3(rx + 1.55, 0.28, 0), Color(0.25, 0.3, 0.28))  # roska-astia
	# Kioski -X-päädyssä: tiski, lasivitriini makeisineen, lehtiteline ja kahvinkeitin; KIOSKI-kyltti.
	var kx := -HALF.x + 1.0
	B.solid(self, Vector3(0.7, 1.0, 3.0), Vector3(kx + 0.6, 0.5, -1.6), Color(0.85, 0.82, 0.75))
	B.mesh(self, B.boxm(Vector3(0.8, 0.05, 3.1)), Vector3(kx + 0.6, 1.02, -1.6), Color(0.7, 0.15, 0.12))
	var vit := B.mesh(self, B.boxm(Vector3(0.5, 0.35, 1.2)), Vector3(kx + 0.6, 1.22, -2.4), Color(0.7, 0.8, 0.85))
	vit.material_override = B.unshaded(Color(0.75, 0.85, 0.9, 0.35))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k in 14:  # makeispussit vitriinissä
		B.mesh(self, B.boxm(Vector3(0.12, 0.14, 0.08)), Vector3(kx + 0.5 + rng.randf_range(-0.12, 0.12), 1.13, -2.9 + k * 0.075),
			Color.from_hsv(rng.randf(), 0.75, 0.9))
	B.mesh(self, B.boxm(Vector3(0.28, 0.38, 0.22)), Vector3(kx + 0.6, 1.24, -0.6), Color(0.15, 0.15, 0.16))  # kahvinkeitin
	B.mesh(self, B.cyl(0.08, 0.07, 0.16, 12), Vector3(kx + 0.66, 1.13, -0.6), Color(0.3, 0.2, 0.12))  # pannu
	for k in 4:  # lehtiteline tiskin edessä
		B.mesh(self, B.boxm(Vector3(0.04, 0.4, 0.3)), Vector3(kx + 1.0, 0.55 + k * 0.12, -0.2 - k * 0.32),
			[Color(0.95, 0.95, 0.9), Color(0.9, 0.85, 0.2), Color(0.95, 0.3, 0.2), Color(0.3, 0.5, 0.85)][k], Vector3(0, 0, -15))
	B.mesh(self, B.boxm(Vector3(0.06, 0.9, 1.4)), Vector3(kx + 1.0, 0.45, -0.7), Color(0.6, 0.6, 0.62))
	var ks := B.sign_plate(self, "KIOSKI", Color(0.75, 0.12, 0.1), Color(1.0, 0.95, 0.85), 0.32, 54)
	ks.position = Vector3(-HALF.x + 0.14, 2.5, -1.6)
	ks.rotation.y = PI / 2.0
	# Säilytyslokerot ja WC +X-päädyssä.
	_build_lockers()
	B.mesh(self, B.boxm(Vector3(0.06, 2.1, 1.0)), Vector3(HALF.x - 0.14, 1.05, 1.2), Color(0.35, 0.45, 0.4))  # WC-ovi
	B.mesh(self, B.boxm(Vector3(0.04, 0.05, 0.14)), Vector3(HALF.x - 0.2, 1.0, 0.85), Color(0.8, 0.8, 0.82))
	var wc := B.sign_plate(self, "WC", Color(0.97, 0.97, 0.95), Color(0.1, 0.1, 0.1), 0.22, 36)
	wc.position = Vector3(HALF.x - 0.13, 2.35, 1.2)
	wc.rotation.y = -PI / 2.0
	# Matkalaukku ja kassi odottajien vieressä.
	B.mesh(self, B.boxm(Vector3(0.45, 0.6, 0.22)), Vector3(4.9, 0.3, -2.7), Color(0.45, 0.2, 0.15))
	B.mesh(self, B.boxm(Vector3(0.4, 0.3, 0.25)), Vector3(-0.3, 0.15, 1.15), Color(0.2, 0.35, 0.25))


## Säilytyslokerot (ks. LOKERO_*): tumma runko, harmaat peltiovet raoin, messinkinen numerolaatta, lukko ja vapaissa
## lokeroissa avain oranssilla nupilla. Lokero 14 on ontto: runko jätetään sen kohdalta pois, ja ovi on saranasolmussa.
func _build_lockers() -> void:
	var casing := Color(0.27, 0.29, 0.31)
	var door := Color(0.6, 0.63, 0.65)
	var brass := Color(0.8, 0.68, 0.32)
	var front := LOKERO_X - 0.25  # rungon etupinta
	var y0 := 0.05  # alimman rivin alareuna (sokkeli)
	var top := y0 + LOKERO_RIVIT * LOKERO_H
	var z_lo := LOKERO_Z0 - LOKERO_W / 2.0
	var z_hi := z_lo + LOKERO_SARAKKEET * LOKERO_W
	var c14 := LOKERO_14
	var z14 := LOKERO_Z0 + c14.x * LOKERO_W
	var y14 := y0 + (LOKERO_RIVIT - 1 - c14.y + 0.5) * LOKERO_H
	# Runko: sarakkeet ennen lokeron 14 saraketta yhtenä, sen sarake lokeron ala- ja yläpuolelta.
	var zc := z_lo + c14.x * LOKERO_W
	B.mesh(self, B.boxm(Vector3(0.5, top, zc - z_lo)), Vector3(LOKERO_X, top / 2.0, (z_lo + zc) / 2.0), casing)
	var lo_top := y14 - LOKERO_H / 2.0
	var hi_bot := y14 + LOKERO_H / 2.0
	B.mesh(self, B.boxm(Vector3(0.5, lo_top, LOKERO_W)), Vector3(LOKERO_X, lo_top / 2.0, z14), casing)
	B.mesh(self, B.boxm(Vector3(0.5, top - hi_bot, LOKERO_W)), Vector3(LOKERO_X, (top + hi_bot) / 2.0, z14), casing)
	if c14.x < LOKERO_SARAKKEET - 1:
		B.mesh(self, B.boxm(Vector3(0.5, top, z_hi - zc - LOKERO_W)), Vector3(LOKERO_X, top / 2.0, (zc + LOKERO_W + z_hi) / 2.0), casing)
	# Lokeron 14 sisus: takaseinä ja sivuseinä (+Z), pohja ja katto ovat rungon paloja.
	B.mesh(self, B.boxm(Vector3(0.02, LOKERO_H, LOKERO_W)), Vector3(LOKERO_X + 0.23, y14, z14), casing.darkened(0.45))
	B.mesh(self, B.boxm(Vector3(0.5, LOKERO_H, 0.02)), Vector3(LOKERO_X, y14, z14 + LOKERO_W / 2.0 - 0.01), casing.darkened(0.2))
	B.mesh(self, B.boxm(Vector3(0.52, 0.04, z_hi - z_lo + 0.02)), Vector3(LOKERO_X - 0.01, top + 0.02, (z_lo + z_hi) / 2.0), casing.darkened(0.1))
	B.mesh(self, B.boxm(Vector3(0.04, y0, z_hi - z_lo)), Vector3(front + 0.02, y0 / 2.0, (z_lo + z_hi) / 2.0), Color(0.12, 0.12, 0.13))  # sokkeli
	var n := 0
	for c in LOKERO_SARAKKEET:
		for r in LOKERO_RIVIT:
			n += 1
			var z := LOKERO_Z0 + c * LOKERO_W
			var y := y0 + (LOKERO_RIVIT - 1 - r + 0.5) * LOKERO_H
			var parent: Node3D = self
			var at := Vector3(front - 0.012, y, z)
			if Vector2i(c, r) == c14:
				lokero_ovi = Node3D.new()
				lokero_ovi.name = "Lokero14"
				lokero_ovi.position = Vector3(front - 0.012, y, z - LOKERO_W / 2.0 + 0.02)  # sarana -Z-reunassa
				add_child(lokero_ovi)
				parent = lokero_ovi
				at = Vector3(0, 0, LOKERO_W / 2.0 - 0.02)
			B.mesh(parent, B.boxm(Vector3(0.02, LOKERO_H - 0.04, LOKERO_W - 0.04)), at, door)
			B.mesh(parent, B.boxm(Vector3(0.006, 0.012, LOKERO_W - 0.12)), at + Vector3(-0.012, 0.16, 0), door.lightened(0.15))  # prässätty ura
			B.mesh(parent, B.boxm(Vector3(0.006, 0.012, LOKERO_W - 0.12)), at + Vector3(-0.012, -0.17, 0), door.darkened(0.1))
			var plate := B.sign_plate(parent, str(n), brass, Color(0.12, 0.1, 0.06), 0.1, 28, brass.darkened(0.3))
			plate.scale = Vector3.ONE * 0.35
			plate.rotation.y = -PI / 2.0
			plate.position = at + Vector3(-0.014, 0.1, -0.12)
			var lock_at := at + Vector3(-0.016, 0.0, 0.21)
			B.mesh(parent, B.cyl(0.018, 0.018, 0.012, 12), lock_at, Color(0.7, 0.7, 0.72), Vector3(0, 0, 90))
			B.mesh(parent, B.boxm(Vector3(0.014, 0.05, 0.016)), lock_at + Vector3(-0.006, -0.06, 0), brass)  # vedin
			if Vector2i(c, r) != c14:  # vapaan lokeron avain lukossa (lokeron 14 avain on paketin pohjassa)
				B.mesh(parent, B.boxm(Vector3(0.03, 0.012, 0.004)), lock_at + Vector3(-0.02, 0, 0), Color(0.75, 0.72, 0.6))
				B.mesh(parent, B.boxm(Vector3(0.012, 0.03, 0.026)), lock_at + Vector3(-0.04, 0, 0), Color(0.95, 0.45, 0.1))
	# Lokeron 14 sisältö: kirjekuori nojaa takaseinään, paketti pohjalla (näkyvissä vasta toimituksen jälkeen).
	_lokero_kuori = Node3D.new()
	_lokero_kuori.position = Vector3(LOKERO_X + 0.17, y14 - LOKERO_H / 2.0 + 0.08, z14)
	_lokero_kuori.rotation.z = -0.25
	add_child(_lokero_kuori)
	B.mesh(_lokero_kuori, B.boxm(Vector3(0.012, 0.12, 0.23)), Vector3.ZERO, Color(0.86, 0.76, 0.55))
	B.mesh(_lokero_kuori, B.boxm(Vector3(0.004, 0.035, 0.23)), Vector3(-0.007, 0.04, 0), Color(0.78, 0.68, 0.47))  # läppä
	_lokero_paketti = Node3D.new()
	_lokero_paketti.position = Vector3(LOKERO_X - 0.03, y14 - LOKERO_H / 2.0 + 0.09, z14 - 0.02)
	add_child(_lokero_paketti)
	var kraft := Color(0.62, 0.45, 0.28)
	B.mesh(_lokero_paketti, B.boxm(Vector3(0.24, 0.14, 0.3)), Vector3.ZERO, kraft)
	B.mesh(_lokero_paketti, B.boxm(Vector3(0.245, 0.145, 0.05)), Vector3.ZERO, Color(0.7, 0.7, 0.68))  # jeesusteippi
	B.mesh(_lokero_paketti, B.boxm(Vector3(0.05, 0.145, 0.305)), Vector3.ZERO, Color(0.7, 0.7, 0.68))
	_lokero_paketti.visible = false
	var lb := StaticBody3D.new()
	lb.position = Vector3(LOKERO_X, 1.0, (z_lo + z_hi) / 2.0)
	lb.add_child(B.box_shape(Vector3(0.6, 2.0, z_hi - z_lo)))
	add_child(lb)
	var lk := B.sign_plate(self, "SÄILYTYSLOKEROT", Color(0.3, 0.32, 0.34), Color.WHITE, 0.2, 30)
	lk.position = Vector3(HALF.x - 0.14, 2.5, (z_lo + z_hi) / 2.0)
	lk.rotation.y = -PI / 2.0


func _build_people() -> void:
	# Virkailija tiskin takana ja kioskin myyjä.
	clerk = Looks.make(self, {"model": "female", "shirt": Color(0.75, 0.85, 0.95), "pants": Color(0.15, 0.2, 0.35), "shoes": Color(0.1, 0.1, 0.1),
		"hair": "Hair_Long", "hair_color": Color(0.6, 0.45, 0.25), "height": 1.66})
	clerk.position = Vector3(0.0, 0, -HALF.y + 0.7)
	clerk.play("Idle", 0.0)
	_bubbles[clerk] = B.bubble(clerk, Vector3(0, 1.85, 0), Color.WHITE, 0.7)
	kiosk_seller = Looks.make(self, {"model": "female", "shirt": Color(0.85, 0.2, 0.2), "pants": Color(0.2, 0.2, 0.22), "shoes": Color(0.2, 0.2, 0.2),
		"hair": "Hair_Long", "hair_color": Color(0.85, 0.75, 0.45), "height": 1.62, "belly": 0.3})
	kiosk_seller.position = Vector3(-HALF.x + 0.45, 0, -1.6)
	kiosk_seller.rotation.y = B.yaw_to(Vector3(1, 0, 0))
	kiosk_seller.play("Idle", 0.0)
	_bubbles[kiosk_seller] = B.bubble(kiosk_seller, Vector3(0, 1.85, 0), Color.WHITE, 0.7)
	for i in PEOPLE.size():
		var pd: Dictionary = PEOPLE[i]
		var c := Looks.make(self, pd.look)
		c.position = pd.at
		c.rotation.y = B.yaw_to(pd.face)
		c.play(pd.pose, 0.0)
		c.anim.advance(randf_range(0.0, 2.0))
		if pd.pose == "Sitting_Idle":
			Pose.seat(c, pd.face, Vector3(pd.at.x, SEAT_Y, pd.at.z))
			Pose.feet_to_floor(c, 0.0, pd.face)
		else:
			var body := StaticBody3D.new()
			body.position = pd.at
			body.add_child(B.capsule_shape(0.3, 1.4))
			add_child(body)
		_bubbles[c] = B.bubble(c, Vector3(0, 1.85, 0), Color.WHITE, 0.7)
		_people.append(c)
