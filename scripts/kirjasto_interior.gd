extends Node3D
## Kajaanin pääkirjasto (Seminaarinkatu 15, Seppo Valjus Ky 1985, Kainuun maakuntakirjasto 1988) sisältä, 90-luku:
## aula ja lainaustiski (kirjastonhoitaja), korttiluettelo ja yleisöpääte (1991: uusia tietoja ei enää viety
## kortistoon), kirjahyllyrivit, kotiseutuosasto (kirja "Pikkukaupungin unelmia", Kajaanin kaupungin historia 4, 1994),
## lukupöytä ja lehtiteline (kirjaston oma lehti Kyltyyri 1988-92). Lähde: kajaani.fi kirjaston historiikki
## (tiedostot/32109). Sisätilasta ei löytynyt kuvia (Commons, Finna): asu on 80-luvun suomalaisen pääkirjaston
## tyypillinen (koivuhyllyt, harmaansininen neulahuopa, valkoiset seinät, loisteputket), arvio.
## Kävely player_walker.gd:llä ylhäältä kuvattuna (kamera +Z:n puolelta). Paikallinen +Z = ulko-oven puoli (matala
## etuseinä), -Z = takaseinä (kotiseutuosasto, maakuntakirjaston kyltti), -X = aula ja tiski, +X = hyllyrivit.
## main.gd: tila "in_kirjasto"; tiski -> keskustelu "kirjastonhoitaja", hylly -> kirja käteen, pääte -> haku, ovi -> ulos.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Walker := preload("res://scripts/player_walker.gd")
const Pose := preload("res://scripts/pose.gd")

const HALF := Vector2(10.0, 6.5)
const WALL_H := 3.6
const FLOOR := Color(0.42, 0.46, 0.52)  # harmaansininen neulahuopa
const FLOOR_B := Color(0.38, 0.42, 0.48)
const WALL := Color(0.93, 0.92, 0.88)
const BIRCH := Color(0.86, 0.74, 0.55)  # koivuviilu
const BIRCH_D := Color(0.74, 0.61, 0.42)
const RED := Color(0.62, 0.14, 0.12)  # talon punaiset puitteet (julkisivu) toistuvat sisällä
const KIRJASTO_BLUE := Color(0.16, 0.3, 0.55)
const BOOK_POS := Vector3(5.6, 0.1 + 3 * 0.36 + 0.011, -HALF.y + 0.2)  # kotiseutuhyllyn keskellä, kansi esillä
## ATK-luokka (#50): oma huone länsiseinän oven takana (sama sisätila, kaukana kirjastosalista, walker siirretään ovella).
## Paikallinen -Z = taulu ja kouluttaja, +Z = matala etuseinä (kamera). Neljä konetta rivissä, kolmas vapaa pelaajalle.
const CLS := Vector3(0, 0, -30)
const CLS_HALF := Vector2(4.5, 3.2)
const CLS_DESKS := [-2.4, -0.8, 0.8, 2.4]
const CLS_FREE := 2  # vapaa kone (x 0,8)
const ATK_AMBIENT := ["Hiiri matolle, ei ilmaan.", "Kaksi kertaa, nopeasti.", "Tallentakaa usein. Sähköt voi mennä.",
	"Kahvitauko kahdeltatoista.", "Ei se kone hajoa, vaikka painaa väärää nappia."]

var spot := ""
var book_taken := false  # kirja otettu hyllystä, ei vielä lainattu
var book_out := false  # lainassa (main.gd): hyllyssä tyhjä paikka
var spots := {
	"ovi": [Vector3(-8.0, 0, 5.9), "[E] Ulos Seminaarinkadulle"],
	"tiski": [Vector3(-3.4, 0, 2.9), "[E] Lainaustiski"],
	"paate": [Vector3(-7.6, 0, -2.0), "[E] Yleisöpääte ja korttiluettelo"],
	"hylly": [Vector3(5.6, 0, -4.9), "[E] Kotiseutuosasto: Pikkukaupungin unelmia"],
	"luokka": [Vector3(-9.3, 0, 1.0), "[E] ATK-luokka"],
	"luokka_ulos": [CLS + Vector3(-3.6, 0, 2.5), "[E] Takaisin kirjastosaliin"],
	"kone": [CLS + Vector3(0.8, 0, 1.5), "[E] Istu koneelle: ATK-alkeet"],
	"kouluttaja": [CLS + Vector3(-1.4, 0, -1.7), "[E] Puhu kouluttajalle"],
}
const AMBIENT := ["Hiljaisuutta, olkaa hyvä.", "Eräpäivä on kolmen viikon päästä.", "Uudet Harlekiinit tuli tänään hyllyyn.",
	"Kortistoon ei enää lisätä mitään. Haku on päätteellä.", "Videot ovat musiikkiosaston puolella.", "Kaukolainat tulevat Oulusta torstaina."]

signal exited(where: String)
signal acted(kind: String)

var active := false
var busy := false
var walker: CharacterBody3D
var hint := ""
var built := false
var librarian: Node3D
var browser: Node3D
var _book: Node3D
var _enter_frame := -1
var _bubbles := {}
var _chat_t := 8.0
var raija: Node3D  # ATK-kouluttaja
var oppilaat: Array = []
var _course := -1  # -1 ei asetettu, 0 tyhjä luokka, 1 kurssi käynnissä
var _cls: Node3D


func ensure_built() -> void:
	if built:
		return
	built = true
	_build_room()
	_build_desk()
	_build_catalog()
	_build_shelves()
	_build_local_shelf()
	_build_reading()
	_build_people()
	_build_classroom()
	walker = Walker.new()
	walker.alusta = "carpet"
	walker.position = spots.ovi[0]
	walker.bounds = [Rect2(-HALF, HALF * 2.0), Rect2(Vector2(CLS.x, CLS.z) - CLS_HALF, CLS_HALF * 2.0)]
	add_child(walker)


func enter() -> void:
	ensure_built()
	for who in _bubbles:
		_bubbles[who].text = ""
	active = true
	busy = false
	book_taken = false
	_update_book()
	_enter_frame = Engine.get_process_frames()
	walker.position = (spots.ovi[0] as Vector3) + Vector3(0, 0, -1.0)
	walker.rotation.y = B.yaw_to(Vector3(0, 0, -1))
	walker.activate()


func leave() -> void:
	active = false
	if walker != null:
		walker.controls_enabled = false


func block_interact() -> void:
	_enter_frame = Engine.get_process_frames()


func say(who: Node3D, text: String, t := 3.6) -> void:
	if not _bubbles.has(who):
		return
	var b: Label3D = _bubbles[who]
	b.text = text
	b.set_meta("t", t)


## Kirja hyllyssä, kädessä (book_taken) tai lainassa (book_out): hyllyssä näkyy vain, kun se on paikallaan.
func _update_book() -> void:
	if _book != null:
		_book.visible = not book_taken and not book_out
	spots.hylly[1] = ("[E] Kotiseutuosasto: Pikkukaupungin unelmia lainassa" if book_out else
		("[E] Palauta kirja hyllyyn" if book_taken else "[E] Kotiseutuosasto: ota Pikkukaupungin unelmia"))


func set_book(taken: bool, out: bool) -> void:
	book_taken = taken
	book_out = out
	_update_book()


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
		_chat_t = randf_range(14.0, 22.0)
		if in_classroom():
			say(raija, ATK_AMBIENT.pick_random())
		else:
			say(librarian, AMBIENT.pick_random())
	var p := walker.position
	var best := ""
	var bd := 1.6
	for id in spots:
		var d := Vector2(p.x - spots[id][0].x, p.z - spots[id][0].z).length()
		if d < bd:
			bd = d
			best = id
	spot = best
	hint = "" if best == "" else spots[best][1]
	if best == "" or not Input.is_action_just_pressed("interact") or Engine.get_process_frames() == _enter_frame:
		return
	if best == "ovi":
		exited.emit("ovi")
	elif best == "luokka":
		goto_classroom(true)
	elif best == "luokka_ulos":
		goto_classroom(false)
	else:
		acted.emit(best)


func in_classroom() -> bool:
	return walker != null and walker.position.z < -15.0


## Ovesta luokkaan tai takaisin salin puolelle (walker siirretään, kamera seuraa).
func goto_classroom(into: bool) -> void:
	Sfx.play("door", -6.0)
	walker.position = CLS + Vector3(-3.6, 0, 1.7) if into else Vector3(-8.5, 0, 1.0)
	walker.rotation.y = B.yaw_to(Vector3(1, 0, -0.4) if into else Vector3(1, 0, 0))
	walker.velocity = Vector3.ZERO
	block_interact()


## Kurssipäivä (main.gd: ma–to 10–15): oppilaat koneilla; muulloin luokka on tyhjä ja Raija valmistelee.
func set_course(on: bool) -> void:
	if _course == int(on):
		return
	_course = int(on)
	for o: Node3D in oppilaat:
		o.visible = on
		for c in o.find_children("*", "CollisionObject3D", true, false):
			(c as CollisionObject3D).collision_layer = 1 if on else 0


# --- Rakennus ---------------------------------------------------------------------

func _build_room() -> void:
	B.mesh(self, B.boxm(Vector3(80, 0.2, 80)), Vector3(0, -0.2, 0), Color(0.06, 0.06, 0.07))
	B.mesh(self, B.boxm(Vector3(HALF.x * 2.0, 0.1, HALF.y * 2.0)), Vector3(0, -0.05, 0), FLOOR)
	for ix in int(HALF.x * 2.0 / 1.5):  # neulahuovan saumat
		B.mesh(self, B.boxm(Vector3(0.03, 0.006, HALF.y * 2.0)), Vector3(-HALF.x + 0.75 + ix * 1.5, 0.003, 0), FLOOR_B)
	# Seinät: takaseinä ja päädyt täysikorkeina valkoisina, alhaalla koivujalkalista.
	for w in [[Vector2(-HALF.x, -HALF.y), Vector2(HALF.x, -HALF.y)], [Vector2(-HALF.x, -HALF.y), Vector2(-HALF.x, HALF.y)],
			[Vector2(HALF.x, -HALF.y), Vector2(HALF.x, HALF.y)]]:
		B.wall(self, w[0], w[1], WALL_H, WALL, WALL_H)
	B.mesh(self, B.boxm(Vector3(HALF.x * 2.0, 0.12, 0.03)), Vector3(0, 0.06, -HALF.y + 0.11), BIRCH_D)
	# Ikkunanauha takaseinällä ylhäällä (punaiset puitteet kuten julkisivussa).
	for k in 7:
		var wx := -8.0 + k * 2.6
		if absf(wx - 5.6) < 1.8:
			continue  # kotiseutuhyllyn kohdalla seinä on umpinainen
		var gl := B.mesh(self, B.boxm(Vector3(1.9, 0.9, 0.04)), Vector3(wx, 3.0, -HALF.y + 0.12), Color(0.7, 0.82, 0.92))
		gl.material_override = B.unshaded(Color(0.72, 0.84, 0.94))
		B.mesh(self, B.boxm(Vector3(2.0, 0.08, 0.06)), Vector3(wx, 2.52, -HALF.y + 0.14), RED)
		B.mesh(self, B.boxm(Vector3(2.0, 0.08, 0.06)), Vector3(wx, 3.48, -HALF.y + 0.14), RED)
		B.mesh(self, B.boxm(Vector3(0.06, 1.0, 0.06)), Vector3(wx, 3.0, -HALF.y + 0.14), RED)
	var kyltti := B.sign_plate(self, "KAINUUN MAAKUNTAKIRJASTO", KIRJASTO_BLUE, Color.WHITE, 0.32, 52)
	kyltti.position = Vector3(-4.0, 2.75, -HALF.y + 0.16)
	# Etuseinä matalana (kamera): sisäänkäynnin aukko, lasiovet ja ulos-kyltti.
	var dx: float = spots.ovi[0].x
	B.wall(self, Vector2(-HALF.x, HALF.y), Vector2(dx - 1.1, HALF.y), 0.55, WALL.darkened(0.05), 0.55)
	B.wall(self, Vector2(dx + 1.1, HALF.y), Vector2(HALF.x, HALF.y), 0.55, WALL.darkened(0.05), 0.55)
	for e: float in [-0.5, 0.5]:
		var leaf := B.mesh(self, B.boxm(Vector3(1.0, 0.55, 0.05)), Vector3(dx + e * 2.1, 0.28, HALF.y - 0.5), Color(0.5, 0.62, 0.7))
		leaf.rotation.y = e * 1.2
	B.mesh(self, B.boxm(Vector3(2.4, 0.015, 1.2)), Vector3(dx, 0.012, HALF.y - 0.7), Color(0.2, 0.2, 0.22))  # ovimatto
	var out_sign := B.sign_plate(self, "ULOS  →", KIRJASTO_BLUE, Color.WHITE, 0.22, 34)
	out_sign.position = Vector3(dx, 0.8, HALF.y - 0.05)
	out_sign.rotation.x = -0.6
	# Valaistus: loisteputkien tasainen valo.
	for lx: float in [-7.0, -2.5, 2.0, 6.5]:
		for lz: float in [-3.0, 2.0]:
			var light := OmniLight3D.new()
			light.position = Vector3(lx, WALL_H - 0.4, lz)
			light.omni_range = 7.0
			light.light_energy = 0.42
			light.light_color = Color(0.95, 0.97, 1.0)
			add_child(light)


## Lainaustiski aulassa: koivuinen kulmatiski, harmaa laminaattikansi, lainauskone (eräpäiväleimasin ja leimasintyyny),
## palautuskärry ja kyltti LAINAUS · PALAUTUS.
func _build_desk() -> void:
	var cz := 1.6
	B.solid(self, Vector3(4.0, 1.0, 0.7), Vector3(-3.4, 0.5, cz), BIRCH)
	B.mesh(self, B.boxm(Vector3(4.15, 0.05, 0.85)), Vector3(-3.4, 1.03, cz), Color(0.7, 0.7, 0.68))
	B.solid(self, Vector3(0.7, 1.0, 1.8), Vector3(-1.7, 0.5, cz - 1.25), BIRCH)  # tiskin kulma
	B.mesh(self, B.boxm(Vector3(0.85, 0.05, 1.9)), Vector3(-1.7, 1.03, cz - 1.25), Color(0.7, 0.7, 0.68))
	for k in 5:
		B.mesh(self, B.boxm(Vector3(0.7, 0.7, 0.02)), Vector3(-5.0 + k * 0.8, 0.5, cz + 0.36), BIRCH_D)
	# Leimasin ja tyyny, kortit ja kirjapino tiskillä.
	B.mesh(self, B.boxm(Vector3(0.16, 0.03, 0.1)), Vector3(-3.8, 1.07, cz + 0.1), Color(0.15, 0.15, 0.4))
	B.mesh(self, B.cyl(0.03, 0.03, 0.12, 8), Vector3(-3.55, 1.12, cz + 0.1), Color(0.2, 0.15, 0.1))
	B.mesh(self, B.boxm(Vector3(0.09, 0.03, 0.09)), Vector3(-3.55, 1.06, cz + 0.1), Color(0.35, 0.35, 0.35))
	for k in 4:
		B.mesh(self, B.boxm(Vector3(0.26, 0.05, 0.2)), Vector3(-2.7, 1.08 + k * 0.05, cz + 0.05), [Color(0.7, 0.2, 0.15),
			Color(0.2, 0.4, 0.6), Color(0.85, 0.75, 0.3), Color(0.3, 0.5, 0.3)][k], Vector3(0, k * 9.0, 0))
	B.mesh(self, B.boxm(Vector3(0.42, 0.3, 0.36)), Vector3(-4.6, 1.21, cz - 0.05), Color(0.82, 0.8, 0.72))  # kassakone / lainauskone
	B.mesh(self, B.boxm(Vector3(0.3, 0.08, 0.02)), Vector3(-4.6, 1.3, cz + 0.13), Color(0.1, 0.25, 0.12))
	var ks := B.sign_plate(self, "LAINAUS · PALAUTUS", KIRJASTO_BLUE, Color.WHITE, 0.22, 34)
	ks.position = Vector3(-3.4, 2.35, cz - 0.9)
	var hiljaa := B.sign_plate(self, "Hiljaisuutta, olkaa hyvä", Color(0.97, 0.96, 0.92), Color(0.2, 0.2, 0.2), 0.12, 20)
	hiljaa.position = Vector3(-2.3, 1.12, cz + 0.37)
	hiljaa.rotation.x = -0.35
	# Palautuskärry tiskin vieressä: metallirunko, kaksi koivulevyä, pyörät; palautetut kirjat levyillä.
	var cc := Vector3(-0.6, 0, cz + 0.6)
	var steel := Color(0.62, 0.63, 0.66)
	for ex: float in [-0.42, 0.42]:
		for ez: float in [-0.18, 0.18]:
			B.mesh(self, B.boxm(Vector3(0.03, 0.85, 0.03)), cc + Vector3(ex, 0.5, ez), steel)
			B.mesh(self, B.cyl(0.04, 0.04, 0.03, 10), cc + Vector3(ex, 0.04, ez), Color(0.12, 0.12, 0.12), Vector3(90, 0, 0))
	for ly: float in [0.3, 0.82]:
		B.mesh(self, B.boxm(Vector3(0.9, 0.025, 0.42)), cc + Vector3(0, ly, 0), BIRCH)
		_book_strip(self, cc + Vector3(0, ly + 0.013, 0), 0.8, 7 + int(ly * 10))
	var cart := StaticBody3D.new()
	cart.position = cc + Vector3(0, 0.45, 0)
	cart.add_child(B.box_shape(Vector3(0.9, 0.9, 0.45)))
	add_child(cart)


## Korttiluettelo ja yleisöpääte vasemmalla seinällä: tammenvärinen laatikosto (6 x 5 lokeroa messinkiset
## nimikehyksin ja vetimin) ja sen vieressä pöydällä beige pääte vihreällä tekstillä (1991).
func _build_catalog() -> void:
	var x := -HALF.x + 0.45
	B.solid(self, Vector3(0.7, 1.3, 1.9), Vector3(x, 0.65, -2.9), Color(0.55, 0.36, 0.2))
	for r in 5:
		for c in 6:
			var q := Vector3(x + 0.36, 0.35 + r * 0.22, -3.7 + c * 0.32)
			B.mesh(self, B.boxm(Vector3(0.02, 0.18, 0.28)), q, Color(0.6, 0.4, 0.23))
			B.mesh(self, B.boxm(Vector3(0.012, 0.05, 0.1)), q + Vector3(0.012, 0.05, 0), Color(0.85, 0.7, 0.3))  # nimikehys
			B.mesh(self, B.sphere(0.018), q + Vector3(0.02, -0.03, 0), Color(0.8, 0.65, 0.3))  # veto
	var kort := B.sign_plate(self, "KORTTILUETTELO", Color(0.97, 0.96, 0.92), Color(0.2, 0.2, 0.2), 0.14, 22)
	kort.position = Vector3(x + 0.1, 1.55, -2.9)
	kort.rotation.y = PI / 2.0
	# Pääte pöydällä.
	B.solid(self, Vector3(0.7, 0.75, 1.1), Vector3(x + 0.05, 0.37, -1.2), BIRCH)
	B.mesh(self, B.boxm(Vector3(0.45, 0.4, 0.45)), Vector3(x + 0.05, 0.98, -1.2), Color(0.86, 0.83, 0.74))  # näyttö
	var scr := B.mesh(self, B.boxm(Vector3(0.02, 0.28, 0.34)), Vector3(x + 0.29, 0.99, -1.2), Color(0.05, 0.15, 0.06))
	scr.material_override = B.unshaded(Color(0.04, 0.16, 0.06))
	var txt := Label3D.new()  # näytön teksti (ei kyltti: kuvaruudun sisältö)
	txt.text = "KAJAANIN KAUPUNGINKIRJASTO\nHAKU: _"
	txt.font_size = 14
	txt.pixel_size = 0.0014
	txt.modulate = Color(0.45, 1.0, 0.5)
	txt.outline_size = 0
	txt.position = Vector3(x + 0.305, 1.01, -1.2)
	txt.rotation.y = PI / 2.0
	add_child(txt)
	B.mesh(self, B.boxm(Vector3(0.22, 0.03, 0.42)), Vector3(x + 0.3, 0.76, -1.2), Color(0.84, 0.81, 0.72))  # näppäimistö
	var pk := B.sign_plate(self, "YLEISÖPÄÄTE", KIRJASTO_BLUE, Color.WHITE, 0.14, 22)
	pk.position = Vector3(x + 0.08, 1.55, -1.2)
	pk.rotation.y = PI / 2.0


## Kirjarivi yhtenä verkkona: selkämykset vierekkäin pituus len paikallisen x:n suuntaan, satunnaiset leveydet ja
## korkeudet, 80-90-luvun kirjastomuovitettujen selkämysten värit. Pistevärit sRGB:nä (CLAUDE.md).
func _book_strip(parent: Node3D, c: Vector3, length: float, seed_i: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_i
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := [Color(0.62, 0.12, 0.1), Color(0.12, 0.25, 0.5), Color(0.15, 0.4, 0.22), Color(0.85, 0.72, 0.3), Color(0.9, 0.88, 0.82),
		Color(0.35, 0.2, 0.12), Color(0.15, 0.15, 0.18), Color(0.75, 0.42, 0.15), Color(0.5, 0.25, 0.45), Color(0.6, 0.7, 0.8)]
	var x := -length / 2.0
	while x < length / 2.0 - 0.03:
		var w := rng.randf_range(0.025, 0.065)
		var hh := rng.randf_range(0.17, 0.29)
		var dd := rng.randf_range(0.14, 0.2)
		var col: Color = cols[rng.randi() % cols.size()]
		col = col.lightened(rng.randf_range(-0.05, 0.12))
		if rng.randf() < 0.04:
			x += w  # aukko: kirja lainassa
			continue
		_box_into(st, Vector3(x + w / 2.0, hh / 2.0, 0), Vector3(w * 0.94, hh, dd), col)
		# Kirjaston selkätarra (signum) alaosassa.
		_box_into(st, Vector3(x + w / 2.0, 0.035, dd / 2.0 + 0.001), Vector3(w * 0.7, 0.03, 0.002), Color(0.96, 0.95, 0.9))
		x += w
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.75
	mi.material_override = m
	mi.position = c
	parent.add_child(mi)


func _box_into(st: SurfaceTool, c: Vector3, s: Vector3, col: Color) -> void:
	var h := s / 2.0
	var v := [Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z),
		Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z)]
	var faces := [[4, 5, 6, 7], [1, 0, 3, 2], [0, 4, 7, 3], [5, 1, 2, 6], [7, 6, 2, 3], [0, 1, 5, 4]]
	st.set_color(col)
	for f: Array in faces:
		var a: Vector3 = c + v[f[0]]
		var b: Vector3 = c + v[f[1]]
		var cc: Vector3 = c + v[f[2]]
		var d: Vector3 = c + v[f[3]]
		for p in [a, cc, b, a, d, cc]:  # Godot: etupuoli myötäpäivään
			st.add_vertex(p)


const SHELF_D := 0.3  # hyllyn syvyys yhdeltä puolelta
const SHELF_STEP := 0.36  # hyllyvälit


## Avoin koivuhylly: takalevy, päädyt, kansi, sokkeli ja hyllylevyt, kirjat levyillä selkä ulospäin. Paikallinen +Z on
## etupuoli (sides [1]), kaksipuolisessa [1, -1] myös takapuoli. rot_deg kääntää koko hyllyn y-akselin ympäri.
## Törmäys yhtenä laatikkona hyllyn ulkomittojen mukaan. skip(lv, side) palauttaa [alku, loppu] -välin (x), joka jätetään
## kirjoista tyhjäksi (kotiseutuhyllyn esillä oleva kirja), tai tyhjän taulukon.
func _shelf(c: Vector3, L: float, rot_deg: float, sides: Array, levels: int, seed_i: int, skip := Callable()) -> Node3D:
	var root := Node3D.new()
	root.position = c
	root.rotation_degrees.y = rot_deg
	add_child(root)
	var H := 0.1 + levels * SHELF_STEP + 0.04
	B.mesh(root, B.boxm(Vector3(L, H, 0.03)), Vector3(0, H / 2.0, 0), BIRCH_D)
	for side: float in sides:
		var zc := side * SHELF_D / 2.0
		for ex: float in [-L / 2.0, L / 2.0]:
			B.mesh(root, B.boxm(Vector3(0.035, H, SHELF_D)), Vector3(ex, H / 2.0, zc), BIRCH)
		B.mesh(root, B.boxm(Vector3(L + 0.035, 0.035, SHELF_D)), Vector3(0, H, zc), BIRCH)
		B.mesh(root, B.boxm(Vector3(L, 0.1, 0.02)), Vector3(0, 0.05, side * (SHELF_D - 0.01)), BIRCH_D)  # sokkeli
		for lv in levels:
			var y := 0.1 + lv * SHELF_STEP
			B.mesh(root, B.boxm(Vector3(L, 0.022, SHELF_D)), Vector3(0, y, zc), BIRCH)
			B.mesh(root, B.boxm(Vector3(L, 0.03, 0.012)), Vector3(0, y, side * SHELF_D), BIRCH_D)  # levyn etureuna
			var gap: Array = skip.call(lv, side) if skip.is_valid() else []
			var bz := side * 0.14
			var holder := root
			if side < 0.0:
				holder = Node3D.new()  # takapuolen kirjat käännetään, jotta selkätarrat ovat ulospäin
				holder.rotation_degrees.y = 180.0
				root.add_child(holder)
				bz = 0.14
			var s0 := -L / 2.0 + 0.04
			var s1 := L / 2.0 - 0.04
			if gap.is_empty():
				_book_strip(holder, Vector3(0, y + 0.011, bz), s1 - s0, seed_i + lv * 2 + int(side < 0.0))
			else:
				_book_strip(holder, Vector3((s0 + gap[0]) / 2.0, y + 0.011, bz), gap[0] - s0, seed_i + lv * 2)
				_book_strip(holder, Vector3((gap[1] + s1) / 2.0, y + 0.011, bz), s1 - gap[1], seed_i + lv * 2 + 50)
	var zmin := -SHELF_D if -1.0 in sides else -0.02
	var zmax := SHELF_D if 1.0 in sides else 0.02
	var body := StaticBody3D.new()
	body.position = Vector3(0, H / 2.0, (zmin + zmax) / 2.0)
	body.add_child(B.box_shape(Vector3(L + 0.04, H, zmax - zmin)))
	root.add_child(body)
	return root


## Hyllyrivit oikealla: kaksipuoliset koivuhyllyt (5 hyllylevyä) kahdessa rivissä ja päätyjen luokkakyltit.
func _build_shelves() -> void:
	var rows := [[Vector3(3.0, 0, -0.6), "84 KAUNOKIRJALLISUUS"], [Vector3(3.0, 0, 2.6), "1–9 TIETOKIRJAT"]]
	for ri in rows.size():
		var c: Vector3 = rows[ri][0]
		var L := 7.0
		_shelf(c, L, 0.0, [1.0, -1.0], 5, 100 + ri * 20)
		var sk := B.sign_plate(self, rows[ri][1], KIRJASTO_BLUE, Color.WHITE, 0.16, 24)
		sk.position = c + Vector3(-L / 2.0 - 0.04, 2.1, 0)
		sk.rotation.y = -PI / 2.0
	# Seinähylly oikeassa päädyssä (musiikkiosaston puoli), etupuoli kohti -X.
	_shelf(Vector3(HALF.x - 0.02, 0, 0.5), 4.0, -90.0, [1.0], 5, 200)
	# Lastenosasto etuoikealla: matala kaksipuolinen hylly, kuvakirjalaatikot ja punaiset säkkituolit.
	_shelf(Vector3(4.0, 0, 4.6), 3.6, 0.0, [1.0, -1.0], 2, 400)
	var lk := B.sign_plate(self, "LASTEN KIRJAT", Color(0.95, 0.75, 0.2), Color(0.25, 0.15, 0.1), 0.16, 24)
	lk.position = Vector3(4.0, 1.25, 4.6)
	for k in 2:
		var bx := Vector3(7.2 + k * 1.0, 0, 4.4)
		B.solid(self, Vector3(0.8, 0.45, 0.8), bx + Vector3(0, 0.225, 0), [Color(0.2, 0.45, 0.75), Color(0.85, 0.3, 0.2)][k])
		_book_strip(self, bx + Vector3(0, 0.45, -0.1), 0.7, 410 + k)
	for k in 2:
		var bag := B.mesh(self, B.sphere(0.38, 12), Vector3(0.6 + k * 0.85, 0.26, 4.9 - k * 0.3), Color(0.75, 0.15, 0.12))  # hyllyn pääty x 2,2
		bag.scale = Vector3(1.0, 0.65, 1.0)
	# Huonekasvit (fiikus ja rahapuu) ruukuissa: aula ja lukunurkka.
	for pc: Vector3 in [Vector3(-9.3, 0, 3.6), Vector3(-1.2, 0, -5.9), Vector3(9.3, 0, 5.8)]:
		B.mesh(self, B.cyl(0.24, 0.18, 0.42, 14), pc + Vector3(0, 0.21, 0), Color(0.72, 0.4, 0.25))
		B.mesh(self, B.cyl(0.03, 0.03, 0.9, 6), pc + Vector3(0, 0.85, 0), Color(0.35, 0.25, 0.15))
		for j in 7:
			var a := TAU * j / 7.0
			var lf := B.mesh(self, B.sphere(0.24, 10), pc + Vector3(cos(a) * 0.22, 1.15 + (j % 3) * 0.18, sin(a) * 0.22),
				Color(0.18, 0.42, 0.2).lightened((j % 3) * 0.06))
			lf.scale = Vector3(1.0, 0.7, 1.0)
	var mk := B.sign_plate(self, "MUSIIKKI · VIDEOT", KIRJASTO_BLUE, Color.WHITE, 0.16, 24)
	mk.position = Vector3(HALF.x - 0.06, 2.3, 0.5)
	mk.rotation.y = -PI / 2.0


## Kotiseutuosasto takaseinällä: matalampi seinähylly, kyltti KOTISEUTUOSASTO · KAINUU, ja ylimmällä levyllä kansi
## esillä kirja "Pikkukaupungin unelmia" (tummanvihreä kangaskansi, kultainen nimiö; ulkoasu arvio, kirjaa ei nähty).
func _build_local_shelf() -> void:
	var cx: float = BOOK_POS.x
	_shelf(Vector3(cx, 0, -HALF.y + 0.02), 3.4, 0.0, [1.0], 4, 300, func(lv: int, _side: float) -> Array:
		return [-0.2, 0.2] if lv == 3 else [])
	var ks := B.sign_plate(self, "KOTISEUTUOSASTO · KAINUU", Color(0.55, 0.36, 0.2), Color(0.98, 0.93, 0.8), 0.2, 30)
	ks.position = Vector3(cx, 2.05, -HALF.y + 0.16)
	# Kirja: kansi kohti lukijaa, nojaa taaksepäin telineessä.
	_book = Node3D.new()
	_book.position = BOOK_POS
	_book.rotation.x = deg_to_rad(-12.0)
	add_child(_book)
	var green := Color(0.13, 0.3, 0.22)
	B.mesh(_book, B.boxm(Vector3(0.19, 0.26, 0.044)), Vector3(0.004, 0.135, 0), Color(0.95, 0.93, 0.86))  # sivut
	B.mesh(_book, B.boxm(Vector3(0.205, 0.275, 0.006)), Vector3(0, 0.1375, 0.025), green)  # etukansi
	B.mesh(_book, B.boxm(Vector3(0.205, 0.275, 0.006)), Vector3(0, 0.1375, -0.025), green)  # takakansi
	B.mesh(_book, B.boxm(Vector3(0.012, 0.275, 0.056)), Vector3(-0.1, 0.1375, 0), green.darkened(0.15))  # selkä
	var t := B.sign_plate(_book, "PIKKUKAUPUNGIN\nUNELMIA", green, Color(0.92, 0.78, 0.35), 0.05, 13, Color(0.92, 0.78, 0.35))
	t.position = Vector3(0, 0.19, 0.03)
	t.scale = Vector3.ONE * 0.2  # sign_plate: 1 px = 5 mm, kansi on vain 20 cm leveä
	var vol := B.sign_plate(_book, "KAJAANIN HISTORIA 4", green, Color(0.92, 0.78, 0.35), 0.025, 8, green)
	vol.position = Vector3(0, 0.07, 0.03)
	vol.scale = Vector3.ONE * 0.3
	B.mesh(self, B.boxm(Vector3(0.24, 0.02, 0.1)), BOOK_POS + Vector3(0, 0.005, 0.03), Color(0.75, 0.75, 0.78))  # teline


## Lukupöytä tuoleineen aulan ja hyllyjen välissä (ei istujia) ja lehtiteline, jossa Kyltyyri-lehti.
func _build_reading() -> void:
	var tc := Vector3(-3.0, 0, -3.4)
	B.solid(self, Vector3(2.4, 0.74, 1.1), tc + Vector3(0, 0.37, 0), BIRCH)
	B.mesh(self, B.boxm(Vector3(2.45, 0.04, 1.15)), tc + Vector3(0, 0.76, 0), BIRCH_D)
	for k in 4:  # tuolit: koivu, punainen istuin
		var sx := -0.7 if k % 2 == 0 else 0.7
		var sz := -0.85 if k < 2 else 0.85
		var ch := tc + Vector3(sx, 0, sz)
		# Koivutuoli: neljä jalkaa, punainen pehmustettu istuin ja selkänoja pöydästä poispäin (+-Z).
		for lx: float in [-0.19, 0.19]:
			for lz: float in [-0.19, 0.19]:
				B.mesh(self, B.boxm(Vector3(0.035, 0.44, 0.035)), ch + Vector3(lx, 0.22, lz), BIRCH_D)
		B.mesh(self, B.boxm(Vector3(0.44, 0.03, 0.44)), ch + Vector3(0, 0.44, 0), BIRCH_D)
		B.mesh(self, B.boxm(Vector3(0.42, 0.05, 0.42)), ch + Vector3(0, 0.48, 0), RED)
		for lx: float in [-0.19, 0.19]:
			B.mesh(self, B.boxm(Vector3(0.035, 0.42, 0.035)), ch + Vector3(lx, 0.67, signf(sz) * 0.19), BIRCH_D)
		B.mesh(self, B.boxm(Vector3(0.42, 0.16, 0.03)), ch + Vector3(0, 0.78, signf(sz) * 0.19), BIRCH_D)
		var cb := StaticBody3D.new()
		cb.position = ch + Vector3(0, 0.25, 0)
		cb.add_child(B.box_shape(Vector3(0.44, 0.5, 0.44)))
		add_child(cb)
	for k in 3:  # lehdet pöydällä
		B.mesh(self, B.boxm(Vector3(0.4, 0.012, 0.3)), tc + Vector3(-0.6 + k * 0.6, 0.79, 0.05 - k * 0.1),
			[Color(0.92, 0.92, 0.88), Color(0.85, 0.3, 0.2), Color(0.95, 0.85, 0.3)][k], Vector3(0, k * 14.0, 0))
	# Lehtiteline vasemmassa takakulmassa: kaltevat hyllyt ja lehdet kansi esillä.
	var rx := -7.4
	var rz := -HALF.y + 0.5
	B.solid(self, Vector3(1.6, 1.6, 0.35), Vector3(rx, 0.8, rz), BIRCH)
	var mags := [["KYLTYYRI", Color(0.85, 0.3, 0.2)], ["KAINUUN\nSANOMAT", Color(0.95, 0.95, 0.92)], ["SUOMEN\nKUVALEHTI", Color(0.9, 0.82, 0.2)],
		["APU", Color(0.2, 0.45, 0.75)], ["SEURA", Color(0.95, 0.5, 0.2)], ["TM", Color(0.2, 0.2, 0.22)]]
	for k in mags.size():
		var q := Vector3(rx - 0.5 + (k % 3) * 0.5, 0.65 + int(k / 3) * 0.6, rz + 0.2)
		var mg := B.sign_plate(self, mags[k][0], mags[k][1], Color(0.1, 0.1, 0.1) if (mags[k][1] as Color).get_luminance() > 0.5 else Color.WHITE, 0.12, 16)
		mg.position = q
		mg.scale = Vector3.ONE * 0.7
		mg.rotation.x = deg_to_rad(-15.0)
	var lk := B.sign_plate(self, "LEHDET", KIRJASTO_BLUE, Color.WHITE, 0.14, 22)
	lk.position = Vector3(rx, 1.75, rz + 0.19)


func _build_people() -> void:
	librarian = Looks.make(self, {"model": "female", "shirt": Color(0.55, 0.38, 0.45), "pants": Color(0.25, 0.22, 0.24),
		"shoes": Color(0.2, 0.15, 0.12), "hair": "Hair_Buns", "iakas": true, "hair_color": Color(0.72, 0.72, 0.7), "height": 1.63, "belly": 0.2})
	librarian.position = Vector3(-3.4, 0, 0.75)
	librarian.rotation.y = B.yaw_to(Vector3(0, 0, 1))  # tiskin takana kohti lainaajaa
	librarian.play("Idle", 0.0)
	_bubbles[librarian] = B.bubble(librarian, Vector3(0, 1.75, 0), Color.WHITE, 0.7)
	# Selailija hyllyrivin päässä (seisoo, kasvot hyllyä kohti).
	browser = Looks.make(self, {"shirt": Color(0.3, 0.45, 0.35), "pants": Color(0.25, 0.3, 0.45), "shoes": Color(0.15, 0.15, 0.15),
		"hair": "Hair_SimpleParted", "hair_color": Color(0.4, 0.3, 0.2), "height": 1.76})
	browser.position = Vector3(4.6, 0, 0.3)
	browser.rotation.y = B.yaw_to(Vector3(0, 0, -1))
	browser.play("Idle", 0.0)


# --- ATK-luokka (#50) -----------------------------------------------------------------------------------------------

func _build_classroom() -> void:
	# Salin länsiseinällä ovi luokkaan ja kyltti.
	B.mesh(self, B.boxm(Vector3(0.06, 2.1, 1.0)), Vector3(-HALF.x + 0.13, 1.05, 1.0), BIRCH)
	B.mesh(self, B.sphere(0.035), Vector3(-HALF.x + 0.18, 1.0, 0.65), Color(0.75, 0.75, 0.75))
	for dz: float in [-0.54, 0.54]:
		B.mesh(self, B.boxm(Vector3(0.08, 2.2, 0.08)), Vector3(-HALF.x + 0.14, 1.1, 1.0 + dz), RED)
	B.mesh(self, B.boxm(Vector3(0.08, 0.08, 1.16)), Vector3(-HALF.x + 0.14, 2.2, 1.0), RED)
	var ks := B.sign_plate(self, "ATK-LUOKKA", KIRJASTO_BLUE, Color.WHITE, 0.2, 30)
	ks.position = Vector3(-HALF.x + 0.13, 2.5, 1.0)
	ks.rotation.y = PI / 2.0
	_cls = Node3D.new()
	_cls.name = "ATK-luokka"
	_cls.position = CLS
	add_child(_cls)
	var hx := CLS_HALF.x
	var hz := CLS_HALF.y
	B.mesh(_cls, B.boxm(Vector3(hx * 2.0, 0.1, hz * 2.0)), Vector3(0, -0.05, 0), Color(0.62, 0.6, 0.52))  # muovimatto
	for ix in int(hx * 2.0 / 0.6):  # laatat
		B.mesh(_cls, B.boxm(Vector3(0.015, 0.004, hz * 2.0)), Vector3(-hx + 0.3 + ix * 0.6, 0.002, 0), Color(0.55, 0.53, 0.46))
	for w in [[Vector2(-hx, -hz), Vector2(hx, -hz)], [Vector2(-hx, -hz), Vector2(-hx, hz)], [Vector2(hx, -hz), Vector2(hx, hz)]]:
		B.wall(_cls, w[0], w[1], WALL_H, Color(0.9, 0.9, 0.84), WALL_H)
	B.wall(_cls, Vector2(-hx, hz), Vector2(hx, hz), 0.55, Color(0.86, 0.86, 0.8), 0.55)
	# Ovi länsiseinällä (pelaaja tulee kirjastosalista) ja ikkunat itäseinällä.
	B.mesh(_cls, B.boxm(Vector3(0.06, 2.1, 1.0)), Vector3(-hx + 0.13, 1.05, 1.7), BIRCH)
	B.mesh(_cls, B.boxm(Vector3(0.08, 2.2, 0.08)), Vector3(-hx + 0.14, 1.1, 1.16), RED)
	B.mesh(_cls, B.boxm(Vector3(0.08, 2.2, 0.08)), Vector3(-hx + 0.14, 1.1, 2.24), RED)
	B.mesh(_cls, B.boxm(Vector3(0.08, 0.08, 1.16)), Vector3(-hx + 0.14, 2.2, 1.7), RED)
	for k in 2:
		var gl := B.mesh(_cls, B.boxm(Vector3(0.04, 1.2, 1.6)), Vector3(hx - 0.04, 1.8, -1.5 + k * 2.2), Color(0.72, 0.84, 0.94))
		gl.material_override = B.unshaded(Color(0.74, 0.86, 0.95))
		B.mesh(_cls, B.boxm(Vector3(0.08, 0.08, 1.7)), Vector3(hx - 0.06, 1.18, -1.5 + k * 2.2), RED)
	# Valkotaulu ja kurssin aiheet tussilla, sivulla fläppitaulu.
	B.mesh(_cls, B.boxm(Vector3(3.2, 1.2, 0.04)), Vector3(0, 1.6, -hz + 0.05), Color(0.97, 0.97, 0.97))
	B.mesh(_cls, B.boxm(Vector3(3.3, 0.06, 0.08)), Vector3(0, 0.98, -hz + 0.08), Color(0.6, 0.6, 0.62))  # tussikouru
	var taulu := B.sign_plate(_cls, "ATK-ALKEET\nhiiri · ikkunat · DOS", Color(0.97, 0.97, 0.97), Color(0.1, 0.2, 0.6), 0.2, 30,
		Color(0.97, 0.97, 0.97))
	taulu.position = Vector3(0, 1.75, -hz + 0.08)
	for k in 3:
		B.mesh(_cls, B.cyl(0.012, 0.012, 0.12, 6), Vector3(-0.3 + k * 0.18, 1.01, -hz + 0.1), [Color(0.1, 0.2, 0.7),
			Color(0.8, 0.1, 0.1), Color(0.1, 0.5, 0.2)][k], Vector3(0, 0, 90))
	var flap := Node3D.new()
	_cls.add_child(flap)
	flap.position = Vector3(2.9, 0, -hz + 0.6)
	flap.rotation.y = deg_to_rad(-20.0)
	for sx: float in [-0.35, 0.35]:
		B.tube(flap, Vector3(sx, 0, 0.15), Vector3(sx * 0.8, 1.6, 0), 0.015, Color(0.5, 0.5, 0.52))
	B.tube(flap, Vector3(0, 0, -0.3), Vector3(0, 1.6, 0), 0.015, Color(0.5, 0.5, 0.52))
	var fp := B.sign_plate(flap, "HIIRI\n← klik →\nklik-klik!", Color(0.98, 0.98, 0.95), Color(0.15, 0.15, 0.15), 0.12, 20,
		Color(0.98, 0.98, 0.95))
	fp.position = Vector3(0, 1.3, 0.03)
	# Koneet: koivupöydät rivissä, näyttöpäätteet ruutu +Z:aan (oppilas istuu +Z:n puolella kasvot -Z:aan).
	for i in CLS_DESKS.size():
		var x: float = CLS_DESKS[i]
		# Pöytä jaloilla (jalkatila istujalle): kansi, neljä jalkaa ja takapaneeli; törmäys vain takaosassa.
		for lx: float in [-0.6, 0.6]:
			for lz: float in [-0.13, 0.53]:
				B.mesh(_cls, B.boxm(Vector3(0.05, 0.72, 0.05)), Vector3(x + lx, 0.36, lz), BIRCH_D)
		B.mesh(_cls, B.boxm(Vector3(1.2, 0.4, 0.02)), Vector3(x, 0.5, -0.14), BIRCH)
		B.mesh(_cls, B.boxm(Vector3(1.3, 0.04, 0.75)), Vector3(x, 0.7, 0.2), BIRCH)
		var db := StaticBody3D.new()
		_cls.add_child(db)
		db.position = Vector3(x, 0.36, 0.0)
		db.add_child(B.box_shape(Vector3(1.3, 0.72, 0.35)))
		B.mesh(_cls, B.boxm(Vector3(1.34, 0.03, 0.79)), Vector3(x, 0.735, 0.2), Color(0.82, 0.8, 0.76))
		_pc(Vector3(x, 0.75, 0.05), i)
		var ch := Vector3(x, 0, 0.95)
		B.mesh(_cls, B.cyl(0.03, 0.03, 0.42, 8), ch + Vector3(0, 0.21, 0), Color(0.2, 0.2, 0.22))
		B.mesh(_cls, B.cyl(0.26, 0.26, 0.03, 5), ch + Vector3(0, 0.03, 0), Color(0.2, 0.2, 0.22))
		B.mesh(_cls, B.boxm(Vector3(0.46, 0.07, 0.44)), ch + Vector3(0, 0.45, 0), Color(0.25, 0.32, 0.55))
		B.mesh(_cls, B.boxm(Vector3(0.42, 0.42, 0.06)), ch + Vector3(0, 0.78, 0.24), Color(0.25, 0.32, 0.55))
		var cb := StaticBody3D.new()
		_cls.add_child(cb)
		cb.position = ch + Vector3(0, 0.25, 0.05)
		cb.add_child(B.box_shape(Vector3(0.46, 0.5, 0.5)))
	# Valot.
	for lx: float in [-2.0, 2.0]:
		var light := OmniLight3D.new()
		light.position = Vector3(lx, WALL_H - 0.4, 0)
		light.omni_range = 7.0
		light.light_energy = 0.5
		light.light_color = Color(0.95, 0.97, 1.0)
		_cls.add_child(light)
	# Kouluttaja Raija taulun edessä ja kolme oppilasta koneilla (istuvat, kasvot näyttöä kohti -Z).
	raija = Looks.make(_cls, {"kuka": "raija", "model": "female", "shirt": Color(0.45, 0.25, 0.5), "pants": Color(0.18, 0.18, 0.22),
		"shoes": Color(0.15, 0.12, 0.1), "hair": "Hair_Buns", "hair_color": Color(0.55, 0.32, 0.2),
		"height": 1.66, "belly": 0.2})
	raija.position = Vector3(-1.4, 0, -2.4)
	raija.rotation.y = B.yaw_to(Vector3(0.2, 0, 1))
	raija.play("Idle", 0.0)
	_bubbles[raija] = B.bubble(raija, Vector3(0, 1.8, 0), Color.WHITE, 0.7)
	var looks := [
		{"shirt": Color(0.35, 0.3, 0.25), "pants": Color(0.2, 0.22, 0.3), "jeans": true, "shoes": Color(0.2, 0.15, 0.1),
			"hair": "Hair_Buzzed", "iakas": true, "hair_color": Color(0.6, 0.6, 0.58), "beard": true, "belly": 0.6, "height": 1.78},  # Eino, sahalta
		{"model": "female", "shirt": Color(0.85, 0.55, 0.6), "pants": Color(0.22, 0.24, 0.35), "shoes": Color(0.25, 0.2, 0.15),
			"hair": "Hair_Long", "hair_color": Color(0.35, 0.25, 0.15), "height": 1.64},
		{"shirt": Color(0.2, 0.35, 0.6), "pants": Color(0.15, 0.15, 0.18), "jeans": true, "shoes": Color(0.9, 0.9, 0.88),
			"shoe": "lenkkari", "hair": "Hair_SimpleParted", "hair_color": Color(0.3, 0.22, 0.12), "height": 1.82},
	]
	var seats := [0, 1, 3]
	for k in 3:
		var o := Looks.make(_cls, looks[k])
		o.play("Sitting_Idle", 0.0)
		o.anim.advance(k * 0.7)
		Pose.seat(o, Vector3(0, 0, -1), Vector3(CLS_DESKS[seats[k]], 0.49, 0.95))
		Pose.feet_to_floor(o, 0.0, Vector3(0, 0, -1))
		oppilaat.append(o)


## Näyttöpääte pöydällä: keskusyksikkö vaakana, CRT-näyttö päällä (ruutu sinivihreä työpöytä), näppäimistö ja hiiri.
func _pc(p: Vector3, i: int) -> void:
	var beige := Color(0.86, 0.83, 0.74)
	B.mesh(_cls, B.boxm(Vector3(0.44, 0.13, 0.4)), p + Vector3(0, 0.065, -0.05), beige)
	B.mesh(_cls, B.boxm(Vector3(0.14, 0.02, 0.005)), p + Vector3(0.1, 0.07, 0.152), Color(0.15, 0.15, 0.15))  # levykeasema
	B.mesh(_cls, B.boxm(Vector3(0.012, 0.012, 0.005)), p + Vector3(-0.15, 0.06, 0.152), Color(0.2, 0.9, 0.2))  # virtavalo
	B.mesh(_cls, B.boxm(Vector3(0.36, 0.32, 0.34)), p + Vector3(0, 0.3, -0.08), beige)
	B.mesh(_cls, B.boxm(Vector3(0.24, 0.2, 0.2)), p + Vector3(0, 0.3, -0.33), beige.darkened(0.08))  # kuvaputken pullistuma
	var scr := B.mesh(_cls, B.boxm(Vector3(0.28, 0.22, 0.01)), p + Vector3(0, 0.31, 0.094), Color(0.0, 0.5, 0.5))
	scr.material_override = B.unshaded(Color(0.0, 0.42, 0.44) if i != CLS_FREE else Color(0.0, 0.5, 0.52))
	var win := B.mesh(_cls, B.boxm(Vector3(0.14, 0.08, 0.004)), p + Vector3(-0.04, 0.34, 0.1), Color(0.75, 0.75, 0.75))
	win.material_override = B.unshaded(Color(0.78, 0.78, 0.78))
	var bar := B.mesh(_cls, B.boxm(Vector3(0.14, 0.012, 0.004)), p + Vector3(-0.04, 0.378, 0.101), Color(0.0, 0.0, 0.5))
	bar.material_override = B.unshaded(Color(0.0, 0.0, 0.55))
	B.mesh(_cls, B.boxm(Vector3(0.44, 0.03, 0.16)), p + Vector3(0, 0.015, 0.3), beige)  # näppäimistö
	for r in 3:
		B.mesh(_cls, B.boxm(Vector3(0.4, 0.008, 0.03)), p + Vector3(0, 0.033, 0.25 + r * 0.04), beige.lightened(0.12))
	B.mesh(_cls, B.boxm(Vector3(0.2, 0.004, 0.18)), p + Vector3(0.38, 0.002, 0.3), Color(0.15, 0.2, 0.42))  # hiirimatto
	var m := B.mesh(_cls, B.sphere(0.035, 10), p + Vector3(0.38, 0.015, 0.3), beige)
	m.scale = Vector3(0.9, 0.5, 1.4)
