extends Node3D
## Kajaanin taidemuseo (#57): Linnankatu 14, entinen poliisitalo (Eino Pitkänen 1936, kaupungin ensimmäinen funkistalo).
## Taidehalliksi se saneerattiin 1985, ja taidemuseona se avattiin huhtikuussa 1993. Uudisrakennuksesta luovuttiin
## laman takia, ja yksi vanha putkahuone säilytettiin muistona (kajaani.fi "Poliisilaitoksesta taidemuseoksi",
## docomomo.fi). Sisäkuvia ei ole käytetty: asu on arvio (valkoiset seinät, harmaa kivilattia, kattokiskot ja
## taulut, veistokset, aulan tiski, avajaiskahvit pyöreällä pöydällä ja putkahuone kaltereineen +X-päädyssä).
## Paikallinen +Z = sisäänkäynti (matala etuseinä kävelykameraa varten), -Z = päägallerian seinä, jonka kolme taulua
## pelaaja suoristaa (taulu_game.gd). main.gd: tila "in_museo"; johtaja -> keskustelu, kahvi, putka -> istu putkassa,
## ovi -> ulos. Taulut ovat keksittyjä (ei oikeita teoksia).

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Walker := preload("res://scripts/player_walker.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Ravintola := preload("res://scripts/ravintola.gd")
const Muoto := preload("res://scripts/muoto.gd")
const MAALAUS := preload("res://shaders/maalaus.gdshader")

const HALF := Vector2(7.0, 6.0)
const WALL_H := 3.6
const WALL_IN := 0.1  # seinän pinta (B.wall on 0,2 m paksu keskiviivansa molemmin puolin)
const SISA := Vector2(HALF.x - WALL_IN, HALF.y - WALL_IN)  # seinien sisäpinnat
const ETEEN := Vector3(0, 0, 1)
const VAS := Vector3(1, 0, 0)  # vasemman seinän etu huoneeseen
const OIK := Vector3(-1, 0, 0)
const VALK := Color(0.95, 0.94, 0.91)
const HANG := [Vector3(-3.2, 2.05, -HALF.y + WALL_IN + 0.02), Vector3(0.0, 2.05, -HALF.y + WALL_IN + 0.02), Vector3(3.2, 2.05, -HALF.y + WALL_IN + 0.02)]
const PAINT_SIZE := Vector2(1.1, 0.8)
const CELL_X := 4.6  # putkan kalteriseinä
const CELL_Z := Vector2(-3.2, 0.2)  # putkan z-väli
const BENCH := Vector3(6.55, 0.45, -1.5)  # putkan penkin istuinpinta (selkä +X-seinää vasten, etu -X)
## Keksityt taulut: [nimi, tyyli 0 maisema / 1 abstrakti / 2 talvi / 3 kaupunki, siemen].
const WORKS := [["Vaaran ilta", 0, 1.0], ["Punainen liike", 1, 2.0], ["Pakkasaamu Paltaniemellä", 2, 3.0],
	["Kauppakatu sateessa", 3, 4.0], ["Oulujärven selkä", 0, 5.0], ["Sininen sävellys", 1, 6.0], ["Uittotukit", 2, 7.0]]

var spots := {
	"ovi": [Vector3(4.6, 0, 5.4), "[E] Ulos Linnankadulle"],
	"johtaja": [Vector3(-3.6, 0, 3.0), "[E] Juttele museonjohtajan kanssa"],
	"kahvi": [Vector3(0.6, 0, 2.4), "[E] Avajaiskahvit"],
	"putka": [Vector3(4.0, 0, -1.5), "[E] Istu putkaan (säilytetty putkahuone)"],
	"taulut": [Vector3(0.0, 0, -4.4), "[E] Katso tauluja"],
}

signal exited(where: String)
signal acted(kind: String)

var active := false
var busy := false
var walker: CharacterBody3D
var hint := ""
var built := false
var director: Node3D
var guests: Array = []
var paintings: Array = []  # pääseinän kolme taulua: Node3D-nivel naulan kohdalla (rotation.z = kallistus)
var levels: Array = []  # vesivaa'an kupla (taulun päällä)
var straight := false  # taulut suoristettu (main.gd asettaa)
var me_seated: Node3D
var paint_cam: Camera3D
var me_standing: Node3D  # pelaajan hahmo taulun vieressä minipelissä
var _paikat := {}  # hahmojen omat paikat loppukuvan ajalta
var _bubbles := {}
var _enter_frame := -1
var _sit_t := 0.0
var _cell_cam: Camera3D
var _ikkunat: Array = []
static var _aiheet := {}  # aihe -> Shader (_maalausvarjostin)


func ensure_built() -> void:
	if built:
		return
	built = true
	_build_room()
	_build_gallery()
	_build_lobby()
	_build_cell()
	S.yhdista(self)  # ennen hahmoja
	_build_people()
	walker = Walker.new()
	walker.alusta = "tile"
	walker.position = spots.ovi[0]
	walker.bounds = [Rect2(-HALF, HALF * 2.0)]  # putkan seinät ja kalterit törmäävät
	add_child(walker)
	paint_cam = Camera3D.new()
	paint_cam.fov = 40.0
	add_child(paint_cam)
	_cell_cam = Camera3D.new()
	_cell_cam.fov = 55.0
	add_child(_cell_cam)
	_cell_cam.look_at_from_position(to_global(Vector3(2.6, 1.55, -1.2)), to_global(Vector3(6.4, 0.9, -1.5)))


func enter() -> void:
	ensure_built()
	for who in _bubbles:
		_bubbles[who].text = ""
	active = true
	busy = false
	_enter_frame = Engine.get_process_frames()
	set_straight(straight)
	S.paivita_taivas(_ikkunat, S.kello_min(self))
	walker.visible = true
	walker.position = (spots.ovi[0] as Vector3) + Vector3(0, 0, -0.9)
	walker.rotation.y = B.yaw_to(Vector3(0, 0, -1))
	walker.activate()


func leave() -> void:
	active = false
	stand_up()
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


## Taulut suoraan (avajaiset valmiit) tai vinoon (ennen ripustusapua): kukin oma kallistuksensa.
func set_straight(on: bool) -> void:
	straight = on
	for i in paintings.size():
		set_tilt(i, 0.0 if on else [7.0, -5.5, 9.0][i])


func set_tilt(i: int, deg: float) -> void:
	(paintings[i] as Node3D).rotation.z = deg_to_rad(deg)
	# Kupla liikkuu vaa'an sisällä kallistuksen mukaan (rajoitettu lasiputken päihin).
	(levels[i] as Node3D).position.x = clampf(-deg * 0.012, -0.12, 0.12)


## Minipelin kamera ja pelaajan hahmo taulun i vieressä (hahmo vasemmalla, taulu keskellä ja isona).
func frame_painting(i: int) -> void:
	busy = true
	walker.controls_enabled = false
	walker.visible = false
	var h: Vector3 = HANG[i]
	paint_cam.fov = 40.0
	if me_standing == null:
		me_standing = Looks.make(self, Looks.player())
		Looks.add_cap(me_standing)
	me_standing.visible = true
	me_standing.position = Vector3(h.x - 1.0, 0, h.z + 0.75)
	me_standing.rotation.y = B.yaw_to(Vector3(0.45, 0, -1))
	me_standing.play("Idle", 0.2)
	var c := Vector3(h.x, h.y - PAINT_SIZE.y / 2.0 - 0.05, h.z)
	paint_cam.look_at_from_position(to_global(c + Vector3(-0.35, 0.1, 2.4)), to_global(c + Vector3(-0.08, 0.15, 0)))  # taulu kerrontalaatikon alle
	paint_cam.current = true


## Loppukuva: kaikki kolme taulua seinällä, pelaaja, museonjohtaja ja vieraat niiden välissä kasvot kameraan. Paikat on laskettu
## niin, ettei kukaan ole taulun edessä kamerasta katsoen. Palauttaa hahmot (pelaaja toisena: riemu.gd tuulettaa nyrkillä).
func loppukuva() -> Array:
	var kam := Vector3(0, 1.62, -0.9)
	var rivi: Array = [guests[0], me_standing, guests[2], director]
	var paikat := [Vector3(-1.72, 0, -4.8), Vector3(-1.0, 0, -4.2), Vector3(1.72, 0, -4.8), Vector3(1.0, 0, -4.3)]
	for i in rivi.size():
		var c: Node3D = rivi[i]
		_paikat[c] = c.transform
		c.position = paikat[i]
		c.rotation.y = B.yaw_to(((kam - paikat[i]) * Vector3(0.55, 0, 1)).normalized())
		c.play("Idle", 0.0)
	paint_cam.look_at_from_position(to_global(kam), to_global(Vector3(0, 1.42, -HALF.y)))
	paint_cam.fov = 52.0
	return rivi


func end_painting() -> void:
	for c: Node3D in _paikat:
		c.transform = _paikat[c]
	_paikat.clear()
	busy = false
	if me_standing != null:
		me_standing.visible = false
	walker.visible = true
	walker.position = spots.taulut[0]
	walker.activate()
	block_interact()


## Putkassa istuminen: pelaaja penkille, kamera kaltereiden takaa. Nousee itsestään muutaman sekunnin päästä.
func sit_in_cell() -> void:
	busy = true
	walker.controls_enabled = false
	walker.visible = false
	if me_seated == null:
		me_seated = Looks.make(self, Looks.player())
		Looks.add_cap(me_seated)
		me_seated.play("Sitting_Idle", 0.0)
		Pose.seat(me_seated, Vector3(-1, 0, 0), BENCH)
		Pose.feet_to_floor(me_seated, 0.0, Vector3(-1, 0, 0))
	me_seated.visible = true
	_cell_cam.current = true
	_sit_t = 5.0


func stand_up() -> void:
	if not built or me_seated == null or not me_seated.visible:
		return
	me_seated.visible = false
	_sit_t = 0.0
	busy = false
	walker.visible = true
	walker.position = spots.putka[0]
	walker.activate()
	block_interact()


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
	if _sit_t > 0.0:
		_sit_t -= delta
		if _sit_t <= 0.0:
			stand_up()
	if not active or busy or not walker.controls_enabled:
		hint = ""
		return
	var p := walker.position
	var best := ""
	var bd := 1.3
	for id in spots:
		var d := Vector2(p.x - spots[id][0].x, p.z - spots[id][0].z).length()
		if d < bd:
			bd = d
			best = id
	hint = "" if best == "" else spots[best][1]
	if best == "" or not Input.is_action_just_pressed("interact") or Engine.get_process_frames() == _enter_frame:
		return
	if best == "ovi":
		exited.emit("ovi")
	else:
		acted.emit(best)


# --- Rakennus ---------------------------------------------------------------------------------------------------

func _kyltti(p: Node3D, teksti: String, pos: Vector3, etu: Vector3, bg: Color, fg: Color, h := 0.2, koko := 30, mitta := 1.0, reuna := Color.WHITE) -> Node3D:
	# Vaalea pohja on pahvi- tai paperilappu, värillinen maalattu opaste.
	var lappu := bg.get_luminance() > 0.6 and koko < 30
	var k := B.sign_plate(p, teksti, bg, fg, h, koko, reuna, "virallinen" if lappu else "funkis",
		{"laji": Kyltit.PAPERI if lappu else Kyltit.PELTI, "ruuvit": 0.0, "kuluma": 0.2})
	Kyltit.skaalaa(k, mitta)
	k.rotation.y = atan2(etu.x, etu.z)
	k.position = pos + etu * Kyltit.seinasta(k)
	return k


func _build_room() -> void:
	# Terrazzolattia (poliisitalon alkuperäinen) messinkisaumoin, valkoiset seinät, tumma holkkalista ja funkiksen nauhaikkunat.
	var seinat := K.tapetti(VALK, VALK.darkened(0.03), VALK.darkened(0.07), 3, 0.3, 0.06)
	S.huone(self, SISA, WALL_H, K.lattia(5, Color(0.63, 0.61, 0.56), Color(0.44, 0.42, 0.39), 0.3), seinat, {
		"vasen": [-2.6, 0.0, 2.6].map(func(z: float) -> Array: return [z + SISA.y - 0.9, z + SISA.y + 0.9, 1.84, 3.04]),
		"oikea": [[BENCH.z + SISA.y - 0.3, BENCH.z + SISA.y + 0.3, 2.75, 3.05]],
		"etu": [[spots.ovi[0].x + SISA.x - 1.0, spots.ovi[0].x + SISA.x + 1.0, 0.0, 0.0]]}, Color(0.24, 0.24, 0.25), S.ETU_H, 0.12)
	var e := S.Era.new()
	var messinki := Color(0.66, 0.56, 0.34)
	for k in range(1, 7):
		e.laatikko(Vector3(0.008, 0.003, SISA.y * 2.0), Vector3(-7.0 + k * 2.0, 0.001, 0), messinki)
	for k in range(1, 6):
		e.laatikko(Vector3(SISA.x * 2.0, 0.003, 0.008), Vector3(0, 0.001, -6.0 + k * 2.0), messinki)
	e.valmis(self, "Saumat")
	for z: float in [-2.6, 0.0, 2.6]:
		_ikkunat.append(S.aseta(self, S.ikkuna(1.8, 1.2, 3, 1, Color(0.94, 0.94, 0.92)), Vector3(-SISA.x, 1.84, z), VAS))
		S.aseta(self, K.patteri(1.3), Vector3(-SISA.x, 0, z), VAS)
	S.aseta(self, S.etuovi(2.0, Color(0.3, 0.2, 0.13), "ULOS"), Vector3(spots.ovi[0].x, 0, SISA.y), Vector3(0, 0, -1))
	S.aseta(self, S.sammutin(), Vector3(SISA.x, 0.55, 0.75), OIK)
	# Katto alaspäin (kävelykamera näkee läpi) ja valokiskot spotteineen.
	var ceil := MeshInstance3D.new()
	var cq := QuadMesh.new()
	cq.size = Vector2(HALF.x * 2.0, HALF.y * 2.0)
	ceil.mesh = cq
	ceil.position = Vector3(0, WALL_H, 0)
	ceil.rotation_degrees.x = 90.0
	ceil.material_override = B.mat(Color(0.93, 0.92, 0.9))
	add_child(ceil)
	_valokisko(Vector3(0, WALL_H - 0.12, -HALF.y + 2.3), 7.6, HANG.map(func(h: Vector3) -> Vector3: return h + Vector3(0, -0.5, 0)))
	_valokisko(Vector3(-4.6, WALL_H - 0.12, 0.0), 0.0, [Vector3(-SISA.x, 1.25, -1.3), Vector3(-SISA.x, 1.25, 1.3)])
	for lp: Vector3 in [Vector3(-3.5, 3.3, -3.0), Vector3(1.0, 3.3, -3.0), Vector3(-3.5, 3.3, 2.0), Vector3(1.5, 3.3, 2.0), Vector3(5.8, 3.3, -1.5)]:
		S.valo(self, lp, Color(1.0, 0.96, 0.9), 0.55, 7.0)
	var spot_l := SpotLight3D.new()  # pääseinän taulut
	spot_l.position = Vector3(0, 3.4, -HALF.y + 2.6)
	spot_l.rotation_degrees.x = -42.0
	spot_l.spot_range = 6.0
	spot_l.spot_angle = 60.0
	spot_l.light_energy = 1.2
	add_child(spot_l)


## Kattokisko ja kohdevalot, jotka osoittavat kohteisiin. lev = kiskon pituus x:n suuntaan, 0 = kisko z:n suuntaan kohteiden yli.
func _valokisko(p: Vector3, lev: float, kohteet: Array) -> void:
	var musta := K.emali(Color(0.1, 0.1, 0.105))
	var z_suunta := lev <= 0.0
	S.laatikko(self, Vector3(0.035, 0.03, 4.2) if z_suunta else Vector3(lev, 0.03, 0.035), p, musta)
	for k: Vector3 in kohteet:
		for s: float in [-0.32, 0.32]:
			var a := Vector3(p.x, p.y - 0.02, k.z + s) if z_suunta else Vector3(k.x + s, p.y - 0.02, p.z)
			var l := Node3D.new()
			S.osa(self, B.cyl(0.008, 0.008, 0.1, 8), a + Vector3(0, -0.04, 0), musta)
			add_child(l)
			l.transform = Transform3D(Basis.looking_at((k - a).normalized()), a + Vector3(0, -0.12, 0))  # valo -Z:aan
			S.osa(l, B.cyl(0.05, 0.042, 0.17, 20), Vector3(0, 0, 0), K.emali(Color(0.92, 0.92, 0.9)), Vector3(-90, 0, 0))
			S.osa(l, B.cyl(0.043, 0.043, 0.004, 20), Vector3(0, 0, -0.086), K.hehku(Color(1.0, 0.94, 0.8), 2.0), Vector3(-90, 0, 0))
			for y in 3:
				S.osa(l, B.cyl(0.0475 - y * 0.0015, 0.0475 - y * 0.0015, 0.006, 20), Vector3(0, 0, 0.03 + y * 0.018), musta, Vector3(-90, 0, 0))


## Päägalleria: pääseinän kolme taulua (nivel naulassa, vesivaaka päällä) ja sivuseinän taulut nimilaattoineen,
## keskellä museopenkki, nurkissa veistokset jalustoilla.
func _build_gallery() -> void:
	for i in 3:
		var h: Vector3 = HANG[i]
		B.mesh(self, B.cyl(0.008, 0.008, 0.04, 6), h + Vector3(0, 0, 0.02), Color(0.3, 0.3, 0.3), Vector3(90, 0, 0))  # naula
		var piv := Node3D.new()
		piv.position = h
		piv.set_meta("liikkuu", true)
		add_child(piv)
		var w: Array = WORKS[i]
		_painting(piv, Vector3(0, -PAINT_SIZE.y / 2.0 - 0.12, 0.03), PAINT_SIZE, int(w[1]), float(w[2]))
		# Ripustusnaru naulasta kehyksen kulmiin.
		for sx: float in [-1.0, 1.0]:
			B.tube(piv, Vector3(0, 0, 0.02), Vector3(sx * PAINT_SIZE.x * 0.35, -0.12, 0.01), 0.003, Color(0.2, 0.2, 0.2))
		# Vesivaaka kehyksen yläreunalla: keltainen runko, lasiputki ja kupla.
		var top := Vector3(0, -0.12 + 0.025, 0.07)
		B.mesh(piv, B.boxm(Vector3(0.4, 0.035, 0.03)), top, Color(0.95, 0.75, 0.1))
		for s: float in [-1.0, 1.0]:
			B.mesh(piv, B.boxm(Vector3(0.012, 0.037, 0.032)), top + Vector3(s * 0.2, 0, 0), Color(0.12, 0.12, 0.12))
			B.mesh(piv, B.boxm(Vector3(0.4, 0.004, 0.0305)), top + Vector3(0, s * 0.0165, 0), Color(0.8, 0.8, 0.82))
		var tube := B.mesh(piv, B.boxm(Vector3(0.28, 0.018, 0.005)), top + Vector3(0, 0, 0.016), Color(0.75, 0.95, 0.5))
		tube.material_override = B.unshaded(Color(0.7, 0.92, 0.45))
		for mx: float in [-0.025, 0.025]:
			B.mesh(piv, B.boxm(Vector3(0.003, 0.02, 0.002)), top + Vector3(mx, 0, 0.019), Color(0.1, 0.1, 0.1))
		var bn := Node3D.new()  # kuplan nivel (set_tilt siirtää x:ää)
		bn.position = top
		piv.add_child(bn)
		var bub := B.mesh(bn, B.sphere(0.008, 8), Vector3(0, 0, 0.019), Color.WHITE)
		bub.scale = Vector3(2.4, 1.0, 0.6)
		bub.material_override = B.unshaded(Color(1, 1, 0.95))
		levels.append(bn)
		paintings.append(piv)
		var lappu := _label(Vector3(h.x, 1.32, -SISA.y), ETEEN, i)  # vasen reuna vinon kehyksen ulkopuolelle, pitkäkin nimi
		lappu.position.x += PAINT_SIZE.x / 2.0 + 0.2 + float(lappu.get_meta("width")) * lappu.scale.x / 2.0
	# Sivuseinän (-X) taulut ikkunoiden välissä ja +X-seinällä putkan edessä.
	for k in 2:
		var w: Array = WORKS[3 + k]
		var z := -1.3 + k * 2.6
		var n := Node3D.new()
		n.position = Vector3(-SISA.x + 0.02, 0.65, z)  # ikkunoiden alapuolella
		n.rotation.y = PI / 2.0
		add_child(n)
		_painting(n, Vector3(0, 0.6, 0.03), Vector2(0.9, 0.7), int(w[1]), float(w[2]))
		_label(Vector3(-SISA.x, 0.73, z - 0.3), VAS, 3 + k)
	for k in 2:
		var w: Array = WORKS[5 + k]
		var n := Node3D.new()
		n.position = Vector3(SISA.x - 0.02, 1.0, 2.3 + k * 2.0)
		n.rotation.y = -PI / 2.0
		add_child(n)
		_painting(n, Vector3(0, 0.6, 0.03), Vector2(0.8, 1.0), int(w[1]), float(w[2]))
		_label(Vector3(SISA.x, 0.92, 2.3 + k * 2.0 - 0.25), OIK, 5 + k)
	_museopenkki(Vector3(0, 0, -1.4))
	_veistos(Vector3(-6.0, 0, -5.0), 0, "LAINE\nPronssi")
	_veistos(Vector3(5.7, 0, -4.9), 1, "KIVEN UNI\nKipsi")
	# Kosteus- ja lämpömittari seinällä (piirturi).
	var g := Node3D.new()
	g.name = "Piirturi"
	S.puu(g, Vector3(0.36, 0.02, 0.17), Vector3(0, -0.09, 0.085), Color(0.4, 0.27, 0.16))
	S.laatikko(g, Vector3(0.3, 0.025, 0.13), Vector3(0, -0.067, 0.085), K.emali(Color(0.2, 0.22, 0.24)))
	S.osa(g, B.cyl(0.046, 0.046, 0.11, 24), Vector3(0.07, 0.0, 0.085), K.pahvi(Color(0.95, 0.94, 0.88)))
	var e := S.Era.new()
	for i in 14:
		e.laatikko(Vector3(0.0095, 0.0016, 0.001), Vector3(0.07 + sin((i - 6.5) * 0.17) * 0.0464, 0.012 + sin(i * 0.9) * 0.009, 0.085 + cos((i - 6.5) * 0.17) * 0.0464), Color(0.7, 0.1, 0.1), Vector3(0, rad_to_deg((i - 6.5) * 0.17), 0))
	e.laatikko(Vector3(0.14, 0.003, 0.003), Vector3(-0.02, 0.015, 0.138), Color(0.6, 0.6, 0.62), Vector3(0, 0, 3))
	e.valmis(g, "Käyrä")
	S.laatikko(g, Vector3(0.3, 0.15, 0.13), Vector3(0, 0.02, 0.085), K.lasi(Color(0.85, 0.92, 0.95), 0.12))
	S.aseta(self, g, Vector3(5.0, 1.35, -SISA.y), ETEEN)


## Nimilaatta: teoksen nimi ja tekniikka.
func _label(p: Vector3, etu: Vector3, i: int) -> Node3D:
	return _kyltti(self, "%s\n%s" % [WORKS[i][0], ["Öljy kankaalle, 1988", "Akryyli, 1991", "Öljy kankaalle, 1974", "Öljy levylle, 1983", "Öljy kankaalle, 1979", "Akryyli, 1992", "Öljy kankaalle, 1966"][i]], p, etu,
		Color(0.97, 0.97, 0.95), Color(0.15, 0.15, 0.15), 0.12, 22, 0.3, Color(0.8, 0.8, 0.78))


## Museopenkki: musta nahkatyyny (nappirivit), puukehys ja teräsjalat. Törmäys kuten ennen.
func _museopenkki(c: Vector3) -> void:
	S.puu(self, Vector3(1.8, 0.06, 0.45), c + Vector3(0, 0.33, 0), Color(0.42, 0.28, 0.17))
	for sx: float in [-1.0, 1.0]:
		K.putkiketju(self, [c + Vector3(sx * 0.78, 0.3, -0.19), c + Vector3(sx * 0.78, 0.012, -0.19), c + Vector3(sx * 0.78, 0.012, 0.19), c + Vector3(sx * 0.78, 0.3, 0.19)], 0.014, K.kromi())
	var nahka := Ravintola.paallinen(Color(0.09, 0.085, 0.085))
	for i in 3:
		S.laatikko(self, Vector3(0.585, 0.06, 0.44), c + Vector3(-0.595 + i * 0.595, 0.392, 0), nahka)
		S.laatikko(self, Vector3(0.555, 0.016, 0.41), c + Vector3(-0.595 + i * 0.595, 0.428, 0), nahka)
		for k in 6:
			S.osa(self, B.sphere(0.012, 8), c + Vector3(-0.595 + i * 0.595 - 0.18 + (k % 3) * 0.18, 0.434, -0.1 + int(k / 3) * 0.2), nahka)
	S.este(self, Vector3(1.8, 0.42, 0.45), c + Vector3(0, 0.21, 0))


## Veistos valkoisella jalustalla: laji 0 kiertyvä pronssiaalto, 1 kipsinen pehmeä muoto (keksittyjä teoksia).
func _veistos(c: Vector3, laji: int, nimi: String) -> void:
	S.laatikko(self, Vector3(0.44, 0.95, 0.44), c + Vector3(0, 0.495, 0), K.emali(Color(0.95, 0.95, 0.93)))
	S.laatikko(self, Vector3(0.4, 0.02, 0.4), c + Vector3(0, 0.01, 0), B.mat(Color(0.15, 0.15, 0.16)))
	_kyltti(self, nimi, c + Vector3(0, 0.76, 0.22), ETEEN, Color(0.97, 0.97, 0.95), Color(0.15, 0.15, 0.15), 0.12, 24, 0.24, Color(0.8, 0.8, 0.78))
	S.este(self, Vector3(0.46, 1.5, 0.46), c + Vector3(0, 0.75, 0))
	var m := Muoto.new()
	var renkaat: Array = []
	var y0 := 0.97
	if laji == 0:
		var pronssi := StandardMaterial3D.new()
		pronssi.albedo_color = Color(0.36, 0.23, 0.12)
		pronssi.metallic = 0.75
		pronssi.roughness = 0.38
		S.laatikko(self, Vector3(0.2, 0.03, 0.2), c + Vector3(0, y0 + 0.015, 0), B.mat(Color(0.13, 0.13, 0.14)))
		for i in 30:
			var t := i / 29.0
			var a := t * 3.4
			var lev := 0.035 + 0.115 * sin(PI * pow(t, 0.75))
			var pak := 0.018 + 0.016 * (1.0 - t)
			var kes := Vector3(0.07 * sin(t * 5.2), y0 + 0.03 + t * 0.66, 0.045 * sin(t * 4.0 + 1.0))
			renkaat.append(Muoto.soikio(kes, Vector3(cos(a), 0, sin(a)) * lev, Vector3(-sin(a), 0, cos(a)) * pak, 22, 2.2))
		m.loft(renkaat, pronssi, true)
	else:
		var kipsi := B.mat(Color(0.93, 0.92, 0.88))
		for i in 34:
			var t := i / 33.0
			var r := 0.155 * sqrt(maxf(0.0, sin(PI * clampf(t, 0.012, 0.988)))) * (1.0 - 0.36 * exp(-pow((t - 0.6) / 0.1, 2.0))) * (1.0 - 0.22 * t)
			var kes := Vector3(0.05 * sin(t * 4.5 - 0.6), y0 - 0.004 + t * 0.55, 0.035 * cos(t * 5.0))
			renkaat.append(Muoto.soikio(kes, Vector3(r * 1.12, 0.12 * r, 0), Vector3(0, 0, r * 0.9), 26, 2.0))
		m.loft(renkaat, kipsi, true)
	var mi := m.solmu(self, "Veistos")
	mi.position = c


## Taulu: kultainen tai musta kehys (yläreuna vaalea, alareuna tumma), passepartout ja maalaus varjostimella.
func _painting(parent: Node3D, c: Vector3, size: Vector2, style: int, seed: float) -> void:
	var gold := style % 2 == 0
	var fc := Color(0.72, 0.56, 0.25) if gold else Color(0.12, 0.12, 0.12)
	var fw := 0.07
	for e in [[Vector3(0, size.y / 2.0 + fw / 2.0, 0), Vector3(size.x + fw * 2.0, fw, 0.05), 0.12],
			[Vector3(0, -size.y / 2.0 - fw / 2.0, 0), Vector3(size.x + fw * 2.0, fw, 0.05), -0.15],
			[Vector3(-size.x / 2.0 - fw / 2.0, 0, 0), Vector3(fw, size.y, 0.05), 0.0],
			[Vector3(size.x / 2.0 + fw / 2.0, 0, 0), Vector3(fw, size.y, 0.05), -0.05]]:
		var col: Color = fc.lightened(e[2]) if e[2] > 0.0 else fc.darkened(-e[2])
		B.mesh(parent, B.boxm(e[1]), c + e[0], col)
		var pysty: bool = e[1].y > e[1].x
		var sis: Vector3 = e[0] - e[0].normalized() * (fw / 2.0 - 0.006)  # sisäreunan lista ja ulkoreunan pyörölista
		var ulk: Vector3 = e[0] + e[0].normalized() * (fw / 2.0 - 0.012)
		B.mesh(parent, B.boxm(Vector3(0.012, size.y, 0.062) if pysty else Vector3(size.x, 0.012, 0.062)), c + sis, Color(0.93, 0.78, 0.42) if gold else Color(0.62, 0.5, 0.28))
		B.mesh(parent, B.cyl(0.012, 0.012, (size.y if pysty else size.x) + fw * 2.0 - 0.02, 10), c + ulk + Vector3(0, 0, 0.026), col.lightened(0.12),
			Vector3.ZERO if pysty else Vector3(0, 0, 90))
	B.mesh(parent, B.boxm(Vector3(size.x, size.y, 0.02)), c + Vector3(0, 0, -0.005), Color(0.95, 0.94, 0.9))
	var q := QuadMesh.new()
	q.size = size - Vector2(0.12, 0.12)
	var m := MeshInstance3D.new()
	m.mesh = q
	m.position = c + Vector3(0, 0, 0.007)
	var sm := ShaderMaterial.new()
	sm.shader = _maalausvarjostin(style)
	sm.set_shader_parameter("seed", seed)
	m.material_override = sm
	parent.add_child(m)


## Maalausvarjostin aiheelle (maalaus.gdshader AIHE): jokainen aihe käännetään omaksi varjostimekseen.
static func _maalausvarjostin(aihe: int) -> Shader:
	if not _aiheet.has(aihe):
		var v := Shader.new()
		v.code = MAALAUS.code.replace("shader_type spatial;", "shader_type spatial;\n#define AIHE %d" % aihe)
		_aiheet[aihe] = v
	return _aiheet[aihe]


## Aula: vastaanottotiski esitteineen, avajaiskahvit pyöreällä pöydällä (termoskannu, kupit, pullat ja kukat) ja
## museon kyltti aulan seinällä.
func _build_lobby() -> void:
	var dc := Vector3(-3.6, 0, 4.0)
	S.aseta(self, S.tiski(2.2, 0.6, 1.04, Color(0.93, 0.92, 0.88), Color(0.2, 0.17, 0.16), 0), dc, Vector3(0, 0, -1))
	var y := 1.04
	var e := S.Era.new()
	for k in 4:  # näyttelyluettelot pinoissa
		var c: Color = [Color(0.78, 0.24, 0.16), Color(0.18, 0.34, 0.55), Color(0.86, 0.72, 0.3), Color(0.28, 0.46, 0.32)][k]
		var kpl := 4 + (k * 3) % 5
		for i in kpl:
			e.laatikko(Vector3(0.15, 0.005, 0.21), dc + Vector3(-0.9 + k * 0.18, y + 0.0025 + i * 0.0052, -0.12), Color(0.94, 0.93, 0.89) if i < kpl - 1 else c, Vector3(0, (i * 5 % 7) - 3, 0))
		var yy := y + kpl * 0.0052 + 0.0005
		e.laatikko(Vector3(0.11, 0.001, 0.09), dc + Vector3(-0.9 + k * 0.18, yy, -0.1), c.lightened(0.45))
		e.laatikko(Vector3(0.1, 0.001, 0.016), dc + Vector3(-0.9 + k * 0.18, yy, -0.19), Color(0.96, 0.95, 0.92))
	# Vieraskirja auki ja kynä, lippulaatikko, puhelin
	for s: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.17, 0.012, 0.24), dc + Vector3(0.1 + s * 0.086, y + 0.012, -0.1), Color(0.95, 0.93, 0.86), Vector3(0, 0, -s * 3.0))
		for k in 7:
			e.laatikko(Vector3(0.07 + (k * 5 % 4) * 0.014, 0.0008, 0.003), dc + Vector3(0.09 + s * 0.086, y + 0.0195, -0.19 + k * 0.027), Color(0.2, 0.25, 0.5), Vector3(0, 0, -s * 3.0))
	e.laatikko(Vector3(0.36, 0.006, 0.26), dc + Vector3(0.1, y + 0.003, -0.1), Color(0.42, 0.13, 0.12))
	e.lierio(0.004, 0.004, 0.14, dc + Vector3(0.33, y + 0.006, -0.12), Color(0.1, 0.1, 0.12), Vector3(90, 25, 0), 8)
	e.laatikko(Vector3(0.22, 0.09, 0.16), dc + Vector3(0.62, y + 0.045, 0.08), Color(0.3, 0.42, 0.34))
	e.laatikko(Vector3(0.05, 0.012, 0.006), dc + Vector3(0.62, y + 0.094, 0.08), Color(0.7, 0.7, 0.72))
	e.valmis(self, "Tiskin tavarat")
	S.aseta(self, K.puhelin(Color(0.16, 0.16, 0.17)), dc + Vector3(0.95, y, 0.05), Vector3(0, 0, 1))
	_kyltti(self, "LIPUT 10 mk\nTaidemuseon ystävät vapaa pääsy", dc + Vector3(0.62, 0.56, -0.318), Vector3(0, 0, -1), Color(0.97, 0.96, 0.92), Color(0.2, 0.2, 0.2), 0.12, 24, 0.36, Color(0.6, 0.55, 0.45))
	_kyltti(self, "KAJAANIN TAIDEMUSEO", Vector3(-SISA.x, 2.45, 4.7), VAS, Color(0.3, 0.2, 0.14), Color(0.95, 0.92, 0.84), 0.24, 36, 0.8, Color(0.66, 0.56, 0.34))
	_kyltti(self, "AVAJAISVIIKKO\nTERVETULOA!", Vector3(-SISA.x, 1.95, 4.7), VAS, Color(0.95, 0.92, 0.84), Color(0.55, 0.12, 0.12), 0.2, 34, 0.62, Color(0.55, 0.12, 0.12))
	S.aseta(self, S.esiteteline(2, 5, 31), Vector3(-SISA.x, 1.3, 4.7), VAS)
	_korttiteline(Vector3(-5.75, 0, 3.35))
	S.aseta(self, S.lattiakasvi(0, 1.6, 17, Color(0.86, 0.85, 0.81)), Vector3(-6.45, 0, 5.5))
	# Sateenvarjoteline ovella.
	var u := Vector3(3.15, 0, 5.55)
	S.osa(self, B.cyl(0.13, 0.115, 0.5, 24), u + Vector3(0, 0.25, 0), K.emali(Color(0.17, 0.18, 0.19)))
	S.osa(self, B.cyl(0.12, 0.12, 0.004, 24), u + Vector3(0, 0.501, 0), B.mat(Color(0.03, 0.03, 0.03)))
	for k in 2:
		var a := u + Vector3(-0.03 + k * 0.05, 0.1, 0.02 - k * 0.05)
		var b := a + Vector3(0.05 - k * 0.12, 0.66, 0.03)
		K.putki(self, a, b, 0.02, B.mat([Color(0.1, 0.1, 0.12), Color(0.45, 0.1, 0.12)][k]))
		K.putkiketju(self, [b, b + Vector3(0, 0.09, 0), b + Vector3(0.025, 0.125, 0), b + Vector3(0.06, 0.12, 0), b + Vector3(0.07, 0.085, 0)], 0.009, K.puu(Color(0.42, 0.26, 0.14), 1))
	_kahvipoyta(Vector3(0.6, 0, 3.3))


## Pyörivä korttiteline: taidekortteja neljällä sivulla.
func _korttiteline(p: Vector3) -> void:
	S.osa(self, B.cyl(0.2, 0.22, 0.025, 28), p + Vector3(0, 0.0125, 0), K.emali(Color(0.12, 0.12, 0.13)))
	S.osa(self, B.cyl(0.014, 0.014, 1.66, 12), p + Vector3(0, 0.84, 0), K.kromi())
	S.osa(self, B.sphere(0.022, 12), p + Vector3(0, 1.67, 0), K.kromi())
	var e := S.Era.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 44
	for s in 4:
		var kb := Basis(Vector3.UP, s * PI / 2.0 + 0.3)
		for r in 5:
			for k in 2:
				var q := kb * Vector3(-0.06 + k * 0.12, 0, 0.13) + p + Vector3(0, 0.72 + r * 0.19, 0)
				var xf := Transform3D(kb * Basis(Vector3.RIGHT, -0.14), q)
				var c := Color.from_hsv(rng.randf(), rng.randf_range(0.25, 0.7), rng.randf_range(0.4, 0.9))
				e.b.add(B.boxm(Vector3(0.104, 0.15, 0.006)), xf, Color(0.96, 0.95, 0.92))
				e.b.add(B.boxm(Vector3(0.09, 0.125, 0.001)), xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.006, 0.0036)), c)
				e.b.add(B.boxm(Vector3(0.09, 0.04 + rng.randf() * 0.03, 0.001)), xf * Transform3D(Basis.IDENTITY, Vector3(0, -0.03, 0.0042)), c.darkened(0.4))
				e.b.add(B.cyl(0.016, 0.016, 0.001, 14), xf * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(rng.randf_range(-0.02, 0.02), 0.035, 0.0042)), c.lightened(0.5))
				e.b.add(B.boxm(Vector3(0.108, 0.004, 0.02)), Transform3D(kb, q + Vector3(0, -0.078, 0) + kb * Vector3(0, 0, 0.006)), Color(0.55, 0.56, 0.58))
			e.b.add(B.boxm(Vector3(0.24, 0.006, 0.006)), Transform3D(kb, kb * Vector3(0, 0, 0.115) + p + Vector3(0, 0.72 + r * 0.19, 0)), Color(0.55, 0.56, 0.58))
	e.valmis(self, "Kortit")
	S.este(self, Vector3(0.36, 1.6, 0.36), p + Vector3(0, 0.8, 0))


## Avajaiskahvit: pyöreä pöytä, laskostuva valkoinen liina, termoskannu, kupit, pullavati, maitokannu, sokerit ja tulppaanit.
func _kahvipoyta(tc: Vector3) -> void:
	S.este(self, Vector3(0.12, 0.74, 0.12), tc + Vector3(0, 0.37, 0))
	S.osa(self, B.cyl(0.03, 0.03, 0.72, 12), tc + Vector3(0, 0.36, 0), K.kromi())
	S.osa(self, B.cyl(0.24, 0.26, 0.02, 28), tc + Vector3(0, 0.01, 0), K.emali(Color(0.16, 0.16, 0.17)))
	var y := 0.782
	var m := Muoto.new()
	var renkaat: Array = []
	for q: Array in [[0.3, 0.34, 0.09], [0.345, 0.45, 0.075], [0.36, 0.56, 0.05], [0.372, 0.66, 0.022], [0.4, 0.735, 0.006], [0.502, 0.772, 0.0], [0.496, y, 0.0], [0.02, y, 0.0]]:
		var ren := PackedVector3Array()
		for k in 72:
			var a := TAU * k / 72.0
			var aalto: float = q[2]
			var r: float = (0.5 if q[1] < 0.75 else q[0]) + aalto * (0.42 * cos(a * 12.0) + 0.14 * cos(a * 5.0 + 0.7))
			ren.append(Vector3(cos(a) * r, q[1], sin(a) * r))
		renkaat.append(ren)
	m.loft(renkaat, K.kangas(Color(0.95, 0.945, 0.92), 5, Color(0.9, 0.89, 0.86), Color(0.97, 0.97, 0.95), 0.01), false)
	var li := m.solmu(self, "Liina")
	li.position = tc
	# Termoskannu
	var t := tc + Vector3(-0.2, y, -0.12)
	S.osa(self, B.cyl(0.062, 0.068, 0.22, 26), t + Vector3(0, 0.11, 0), K.rosteri(Color(0.78, 0.79, 0.8)))
	S.osa(self, B.cyl(0.045, 0.062, 0.04, 26), t + Vector3(0, 0.24, 0), K.emali(Color(0.1, 0.1, 0.11)))
	S.osa(self, B.cyl(0.036, 0.045, 0.03, 26), t + Vector3(0, 0.275, 0), K.emali(Color(0.1, 0.1, 0.11)))
	S.laatikko(self, Vector3(0.045, 0.02, 0.022), t + Vector3(-0.065, 0.262, 0), K.emali(Color(0.1, 0.1, 0.11)), Vector3(0, 0, -16))
	K.putkiketju(self, [t + Vector3(0.05, 0.255, 0), t + Vector3(0.105, 0.245, 0), t + Vector3(0.115, 0.2, 0), t + Vector3(0.108, 0.08, 0), t + Vector3(0.062, 0.06, 0)], 0.01, K.emali(Color(0.1, 0.1, 0.11)))
	var e := S.Era.new()
	for k in 5:
		var a := TAU * k / 5.0 + 0.4
		Ravintola.kahvikuppi(e, tc + Vector3(cos(a) * 0.37, y, sin(a) * 0.37), rad_to_deg(a) + 50.0, Color(0.96, 0.95, 0.93), k % 2 == 0)
		e.lierio(0.0025, 0.0025, 0.1, tc + Vector3(cos(a + 0.24) * 0.38, y + 0.008, sin(a + 0.24) * 0.38), Color(0.75, 0.75, 0.77), Vector3(90, 90.0 - rad_to_deg(a), 0), 6)
	# Pullavati: korvapuustit kierteineen ja raesokeri
	var v := tc + Vector3(0.13, y, 0.07)
	e.lierio(0.155, 0.11, 0.014, v + Vector3(0, 0.007, 0), Color(0.93, 0.93, 0.95), Vector3.ZERO, 32)
	for k in 7:
		var a := TAU * k / 6.0
		var q := v + (Vector3(cos(a) * 0.09, 0.034, sin(a) * 0.09) if k < 6 else Vector3(0, 0.062, 0))
		e.pallo(0.042, q, Color(0.74, 0.48, 0.22), Vector3(1.0, 0.56, 0.86))
		for s: float in [-1.0, 1.0]:
			e.lierio(0.021, 0.021, 0.006, q + Vector3(s * 0.034, 0.003, 0), Color(0.86, 0.64, 0.36), Vector3(0, 0, 90), 14)
			e.lierio(0.011, 0.011, 0.008, q + Vector3(s * 0.034, 0.003, 0), Color(0.42, 0.22, 0.1), Vector3(0, 0, 90), 12)
		e.laatikko(Vector3(0.012, 0.006, 0.05), q + Vector3(0, 0.0225, 0), Color(0.5, 0.28, 0.12))
		for j in 5:
			e.laatikko(Vector3(0.004, 0.004, 0.004), q + Vector3(-0.022 + j * 0.011, 0.024, -0.012 + (j * 7 % 5) * 0.006), Color(0.97, 0.96, 0.93), Vector3(20 * j, 30 * j, 0))
	# Maitokannu, sokeriastia ja lautasliinat
	var mk := tc + Vector3(-0.04, y, 0.13)
	e.lierio(0.024, 0.03, 0.075, mk + Vector3(0, 0.0375, 0), Color(0.95, 0.95, 0.94), Vector3.ZERO, 20)
	e.lierio(0.021, 0.021, 0.001, mk + Vector3(0, 0.0757, 0), Color(0.99, 0.98, 0.94), Vector3.ZERO, 20)
	e.lierio(0.035, 0.026, 0.04, mk + Vector3(-0.1, 0.02, 0.0), Color(0.95, 0.95, 0.94), Vector3.ZERO, 20)
	for k in 8:
		e.laatikko(Vector3(0.012, 0.01, 0.012), mk + Vector3(-0.1 + cos(k * 2.4) * 0.016, 0.043 + (k % 3) * 0.004, sin(k * 2.4) * 0.016), Color(0.98, 0.98, 0.97), Vector3(k * 13, k * 40, 0))
	for k in 6:
		e.laatikko(Vector3(0.12, 0.002, 0.12), tc + Vector3(0.02, y + 0.001 + k * 0.0022, -0.33), Color(0.6, 0.14, 0.16) if k % 2 == 0 else Color(0.66, 0.18, 0.2), Vector3(0, k * 11, 0))
	# Tulppaanit lasimaljakossa
	var mv := tc + Vector3(0.06, y, -0.17)
	for k in 7:
		var a := k * 2.4
		var kal := 0.012 + 0.006 * k
		var yla := mv + Vector3(cos(a) * kal * 2.3, 0.27 + 0.02 * (k % 3), sin(a) * kal * 2.3)
		var ala := mv + Vector3(-cos(a) * 0.016, 0.02, -sin(a) * 0.016)
		var d := yla - ala
		e.b.add(B.cyl(0.0035, 0.0035, snappedf(d.length(), 0.001), 6), Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), (yla + ala) / 2.0), Color(0.3, 0.5, 0.22))
		var c: Color = [Color(0.8, 0.12, 0.16), Color(0.94, 0.78, 0.2), Color(0.94, 0.92, 0.88)][k % 3]
		e.pallo(0.021, yla, c, Vector3(0.9, 1.35, 0.9))
		for s in 3:
			e.pallo(0.013, yla + Vector3(cos(a + s * 2.1) * 0.01, 0.017, sin(a + s * 2.1) * 0.01), c.lightened(0.12), Vector3(0.7, 1.4, 0.7))
		if k % 2 == 0:
			e.b.add(B.sphere(0.03, 8), Transform3D(Basis(Quaternion(Vector3.UP, (d + Vector3(cos(a) * 0.12, 0, sin(a) * 0.12)).normalized())) * Basis.from_scale(Vector3(0.35, 2.4, 0.08)), ala.lerp(yla, 0.68)), Color(0.26, 0.46, 0.2))
	e.valmis(self, "Kahvitarjoilu")
	S.osa(self, B.cyl(0.034, 0.03, 0.15, 24), mv + Vector3(0, 0.075, 0), K.lasi(Color(0.75, 0.88, 0.92), 0.35))
	S.osa(self, B.cyl(0.03, 0.028, 0.09, 24), mv + Vector3(0, 0.05, 0), K.lasi(Color(0.65, 0.8, 0.85), 0.35))


## Säilytetty putkahuone +X-päädyssä: kaksiväriseksi maalatut kuluneet seinät raapustuksineen, kalteriseinä ja avoin
## kalteriovi lukkoineen, lankkupenkki viltteineen takaseinällä, ämpäri nurkassa, pieni ikkuna ylhäällä ja kyltti.
func _build_cell() -> void:
	var plaster := Color(0.8, 0.77, 0.67)
	var iron := K.emali(Color(0.16, 0.17, 0.18))
	var lev := SISA.x - CELL_X
	var kx := (CELL_X + SISA.x) / 2.0
	var likainen := K.tapetti(plaster, plaster.darkened(0.06), plaster.darkened(0.14), 3, 0.3, 0.9, 1.35, Color(0.4, 0.47, 0.42))
	var valkoinen := K.tapetti(VALK, VALK.darkened(0.03), VALK.darkened(0.07), 3, 0.3, 0.06)
	for s in 2:  # väliseinät: putkan puoli kulunut, näyttelysalin puoli valkoinen
		var z: float = [CELL_Z.x, CELL_Z.y][s]
		var sis := 1.0 if s == 0 else -1.0
		S.pinta(self, Vector3(lev, WALL_H, 0.075), Vector3(kx, WALL_H / 2.0, z + sis * 0.0375), likainen)
		S.pinta(self, Vector3(lev, WALL_H, 0.075), Vector3(kx, WALL_H / 2.0, z - sis * 0.0375), valkoinen)
		S.este(self, Vector3(lev, WALL_H, 0.15), Vector3(kx, WALL_H / 2.0, z))
		S.laatikko(self, Vector3(lev, 0.12, 0.02), Vector3(kx, 0.06, z - sis * 0.085), K.emali(Color(0.24, 0.24, 0.25)))
	var pit := CELL_Z.y - CELL_Z.x
	var kz := (CELL_Z.x + CELL_Z.y) / 2.0
	S.pinta(self, Vector3(0.012, 2.72, pit - 0.15), Vector3(SISA.x - 0.006, 1.36, kz), likainen)
	S.pinta(self, Vector3(0.012, WALL_H - 3.08, pit - 0.15), Vector3(SISA.x - 0.006, (WALL_H + 3.08) / 2.0, kz), likainen)
	for s: float in [-1.0, 1.0]:
		S.pinta(self, Vector3(0.012, 0.36, pit / 2.0 - 0.41), Vector3(SISA.x - 0.006, 2.9, BENCH.z + s * (0.335 + (pit / 2.0 - 0.41) / 2.0)), likainen)
	S.pinta(self, Vector3(lev, 0.012, pit - 0.15), Vector3(kx, 0.006, kz), K.lattia(0, Color(0.45, 0.45, 0.43), Color(0.38, 0.38, 0.36), 0.5))
	# Kalteriseinä: pystytangot ja poikkiraudat, ovi auki (kääntynyt sisään) z-välin pohjoispäässä.
	var door_z0 := CELL_Z.y - 1.0
	var z := CELL_Z.x + 0.14
	while z < door_z0:
		S.osa(self, B.cyl(0.015, 0.015, 2.28, 10), Vector3(CELL_X, 1.14, z), iron)
		z += 0.13
	for y: float in [0.06, 1.1, 2.25]:
		S.laatikko(self, Vector3(0.05, 0.055, door_z0 - CELL_Z.x - 0.075), Vector3(CELL_X, y, (CELL_Z.x + 0.075 + door_z0) / 2.0), iron)
	for zz: float in [door_z0, CELL_Z.y - 0.1]:
		S.laatikko(self, Vector3(0.06, 2.3, 0.05), Vector3(CELL_X, 1.15, zz), iron)
	S.pinta(self, Vector3(0.08, WALL_H - 2.3, pit - 0.15), Vector3(CELL_X, 2.3 + (WALL_H - 2.3) / 2.0, kz), valkoinen)
	S.este(self, Vector3(0.1, 2.3, door_z0 - CELL_Z.x), Vector3(CELL_X, 1.15, (CELL_Z.x + door_z0) / 2.0))
	var door := Node3D.new()  # avoin ovi saranasta (door_z0) sisäänpäin
	door.position = Vector3(CELL_X, 0, door_z0)
	door.rotation_degrees.y = -70.0
	add_child(door)
	for k in 6:
		S.osa(door, B.cyl(0.015, 0.015, 2.12, 10), Vector3(0, 1.12, 0.16 + k * 0.125), iron)
	for y: float in [0.08, 1.02, 2.18]:
		S.laatikko(door, Vector3(0.04, 0.055, 0.84), Vector3(0, y, 0.47), iron)
	for zz: float in [0.06, 0.88]:
		S.laatikko(door, Vector3(0.045, 2.15, 0.045), Vector3(0, 1.13, zz), iron)
	S.laatikko(door, Vector3(0.07, 0.22, 0.14), Vector3(0, 1.18, 0.82), K.emali(Color(0.28, 0.29, 0.3)))  # lukkokotelo ja avain
	S.osa(door, B.cyl(0.018, 0.018, 0.078, 14), Vector3(0, 1.21, 0.82), K.rosteri(Color(0.66, 0.6, 0.45)), Vector3(0, 0, 90))
	K.putkiketju(door, [Vector3(-0.036, 1.15, 0.82), Vector3(-0.1, 1.15, 0.82)], 0.005, K.rosteri())
	S.osa(door, B.cyl(0.02, 0.02, 0.006, 16), Vector3(-0.115, 1.15, 0.82), K.rosteri(), Vector3(90, 0, 0))
	for y: float in [0.35, 1.9]:
		S.osa(door, B.cyl(0.018, 0.018, 0.12, 12), Vector3(0, y, 0.025), iron)
	# Penkki takaseinällä: neljä lankkua kahden kannattimen päällä, taitettu huopa ja tyyny.
	S.este(self, Vector3(0.5, 0.06, 1.8), Vector3(HALF.x - 0.3 - 0.1, BENCH.y - 0.03, BENCH.z))
	for i in 4:
		S.puu(self, Vector3(0.118, 0.04, 1.8), Vector3(SISA.x - 0.44 + i * 0.125, BENCH.y - 0.02, BENCH.z), Color(0.42, 0.29, 0.18).darkened(0.05 * float(i % 2)))
	for bz: float in [-0.7, 0.7]:
		S.puu(self, Vector3(0.46, 0.06, 0.07), Vector3(SISA.x - 0.25, BENCH.y - 0.07, BENCH.z + bz), Color(0.34, 0.23, 0.14))
		S.puu(self, Vector3(0.07, BENCH.y - 0.1, 0.07), Vector3(SISA.x - 0.43, (BENCH.y - 0.1) / 2.0, BENCH.z + bz), Color(0.34, 0.23, 0.14))
	var huopa := K.kangas(Color(0.4, 0.4, 0.39), 1, Color(0.3, 0.3, 0.3), Color(0.55, 0.2, 0.18), 0.05, 0.4)
	for i in 3:
		S.laatikko(self, Vector3(0.4 - i * 0.01, 0.028, 0.32 - i * 0.012), Vector3(SISA.x - 0.24, BENCH.y + 0.014 + i * 0.028, BENCH.z - 0.72), huopa, Vector3(0, i * 1.5, 0))
	# Ämpäri nurkassa, muki ja raapustukset seinissä.
	var a := Vector3(SISA.x - 0.3, 0.012, CELL_Z.x + 0.32)
	S.osa(self, B.cyl(0.14, 0.105, 0.26, 24), a + Vector3(0, 0.13, 0), K.rosteri(Color(0.55, 0.56, 0.56)))
	S.osa(self, B.cyl(0.13, 0.13, 0.004, 24), a + Vector3(0, 0.261, 0), B.mat(Color(0.05, 0.05, 0.05)))
	S.osa(self, B.cyl(0.146, 0.146, 0.014, 24), a + Vector3(0, 0.25, 0), K.rosteri(Color(0.62, 0.63, 0.63)))
	K.putkiketju(self, [a + Vector3(-0.14, 0.24, 0), a + Vector3(-0.12, 0.17, 0.09), a + Vector3(0, 0.13, 0.14), a + Vector3(0.12, 0.17, 0.09), a + Vector3(0.14, 0.24, 0)], 0.005, K.rosteri())
	var e := S.Era.new()
	var naarmu := Color(0.82, 0.8, 0.72)
	for r in 3:  # tukkimiehen kirjanpito takaseinällä
		for k in 5:
			e.laatikko(Vector3(0.002, 0.075, 0.006) if k < 4 else Vector3(0.002, 0.13, 0.006), Vector3(SISA.x - 0.0125, 1.12 - r * 0.012, BENCH.z + 0.35 + r * 0.14 + (k if k < 4 else 1.5) * 0.02), naarmu, Vector3((k * 3 % 5) - 2 if k < 4 else 62, 0, 0))
	e.valmis(self, "Raapustukset")
	for q: Array in [["PENA 1957", Vector3(SISA.x - 0.0135, 1.22, BENCH.z - 0.45), OIK, 5], ["MÄ EN OLLU SE", Vector3(5.9, 1.12, CELL_Z.x + 0.0765), ETEEN, 5], ["juhannus -72", Vector3(SISA.x - 0.0135, 0.86, BENCH.z + 0.1), OIK, 4]]:
		var l := S.teksti(self, q[0], q[1], q[3] + 2, naarmu, "kasin")
		l.rotation = Vector3(0, atan2(q[2].x, q[2].z), 0.05)
	# Ikkuna kaltereineen
	_ikkunat.append(S.aseta(self, S.ikkuna(0.6, 0.3, 1, 1, Color(0.7, 0.68, 0.6), {"lauta": false}), Vector3(SISA.x, 2.75, BENCH.z), OIK))
	for k in 5:
		S.osa(self, B.cyl(0.009, 0.009, 0.3, 8), Vector3(SISA.x + 0.012, 2.9, BENCH.z - 0.2 + k * 0.1), iron)
	S.aseta(self, K.seinalamppu(0), Vector3(kx - 0.3, 2.35, CELL_Z.x + 0.075), ETEEN)
	_kyltti(self, "PUTKAHUONE\nKAJAANIN POLIISILAITOS 1936–1985", Vector3(CELL_X - 0.04, 2.62, door_z0 - 1.0), OIK, Color(0.95, 0.92, 0.84), Color(0.25, 0.2, 0.15), 0.14, 26, 0.75, Color(0.5, 0.4, 0.28))
	# Salin puolella talon historiaa: kehystetty kuva ja teksti.
	_talokuva(Vector3(5.75, 1.62, CELL_Z.y + 0.075))
	_kyltti(self, "Talo valmistui poliisilaitokseksi 1936.\nTaidehalli 1985, taidemuseo 1993.\nPutka jätettiin muistoksi.", Vector3(5.75, 1.12, CELL_Z.y + 0.075), ETEEN, Color(0.97, 0.97, 0.95), Color(0.15, 0.15, 0.15), 0.12, 24, 0.3, Color(0.8, 0.8, 0.78))


## Kehystetty mustavalkokuva funkistalosta (piirretty, viitteellinen).
func _talokuva(p: Vector3) -> void:
	var n := Node3D.new()
	n.name = "Talokuva"
	var e := S.Era.new()
	var z := [0.012]
	var pala := func(k: Vector2, q: Vector2, h: float) -> void:
		z[0] += 0.0004
		e.laatikko(Vector3(k.x, k.y, 0.0008), Vector3(q.x, q.y, z[0]), Color(h, h * 0.97, h * 0.9))
	for s: float in [-1.0, 1.0]:
		S.puu(n, Vector3(0.86, 0.025, 0.022), Vector3(0, s * 0.29, 0.011), Color(0.14, 0.11, 0.09))
		S.puu(n, Vector3(0.025, 0.6, 0.022), Vector3(s * 0.42, 0, 0.011), Color(0.14, 0.11, 0.09))
	pala.call(Vector2(0.83, 0.57), Vector2.ZERO, 0.94)
	pala.call(Vector2(0.68, 0.42), Vector2.ZERO, 0.72)
	pala.call(Vector2(0.68, 0.09), Vector2(0, -0.165), 0.5)
	pala.call(Vector2(0.5, 0.21), Vector2(0.04, -0.02), 0.86)
	pala.call(Vector2(0.51, 0.012), Vector2(0.04, 0.09), 0.35)
	for r in 2:
		pala.call(Vector2(0.4, 0.036), Vector2(0.06, 0.045 - r * 0.075), 0.28)
		for k in 7:
			pala.call(Vector2(0.004, 0.036), Vector2(-0.12 + k * 0.06, 0.045 - r * 0.075), 0.88)
	pala.call(Vector2(0.045, 0.08), Vector2(-0.16, -0.085), 0.2)
	pala.call(Vector2(0.075, 0.008), Vector2(-0.16, -0.038), 0.4)
	pala.call(Vector2(0.075, 0.03), Vector2(0.2, -0.13), 0.16)
	pala.call(Vector2(0.04, 0.02), Vector2(0.195, -0.108), 0.2)
	for x: float in [-0.29, 0.33]:
		pala.call(Vector2(0.008, 0.16), Vector2(x, -0.05), 0.3)
		pala.call(Vector2(0.055, 0.1), Vector2(x, 0.06), 0.34)
	e.valmis(n, "Kuva")
	S.laatikko(n, Vector3(0.83, 0.57, 0.002), Vector3(0, 0, 0.021), K.lasi(Color(0.85, 0.92, 0.95), 0.08))
	S.aseta(self, n, p, ETEEN)


func _build_people() -> void:
	director = Looks.make(self, {"model": "female", "shirt": Color(0.15, 0.15, 0.18), "pants": Color(0.15, 0.15, 0.18), "shoes": Color(0.1, 0.08, 0.07),
		"hair": "Hair_Buns", "hair_color": Color(0.55, 0.35, 0.2), "height": 1.68})
	director.position = Vector3(-3.6, 0, 4.65)
	director.rotation.y = B.yaw_to(Vector3(0, 0, -1))
	director.play("Idle", 0.0)
	_bubbles[director] = B.bubble(director, Vector3(0, 1.95, 0), Color.WHITE, 0.7)
	var looks := [
		[Vector3(-4.6, 0, -0.5), Vector3(-1, 0, -0.3), {"shirt": Color(0.4, 0.3, 0.25), "pants": Color(0.25, 0.25, 0.28), "hair": "Hair_SimpleParted", "old": true, "hair_color": Color(0.75, 0.75, 0.72), "height": 1.75}],
		[Vector3(1.3, 0, 2.9), Vector3(-1, 0, 0.2), {"model": "female", "shirt": Color(0.6, 0.25, 0.35), "pants": Color(0.2, 0.2, 0.25), "hair": "Hair_Long", "hair_color": Color(0.85, 0.72, 0.4), "height": 1.66}],
		[Vector3(1.0, 0, -3.6), Vector3(-0.2, 0, -1), {"shirt": Color(0.2, 0.35, 0.3), "pants": Color(0.3, 0.28, 0.25), "hair": "Hair_Long", "hair_color": Color(0.2, 0.15, 0.1), "height": 1.8}],
	]
	for g: Array in looks:
		var look: Dictionary = (g[2] as Dictionary).duplicate()
		look.merge({"shoes": Color(0.12, 0.1, 0.08)})
		var c := Looks.make(self, look)
		c.position = g[0]
		c.rotation.y = B.yaw_to(g[1])
		c.play("Idle", 0.0)
		c.anim.advance(randf() * 2.0)
		_bubbles[c] = B.bubble(c, Vector3(0, 1.95, 0), Color.WHITE, 0.6)
		guests.append(c)
