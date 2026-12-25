extends Node3D
## Manamansalon muistokirkko ja hautausmaasaari (retket.gd "manamansalo"): taskukohtaus kuten retki_hanhikivi.gd. Kävely player_walker.gd:llä.
## Legenda (manamansalo_legenda.gd, main.gd): `legenda` asetetaan ennen enter()iä, ja kivijalan kynttilä seuraa sen tilaa.
## Faktat (hautausmaasaari, Kainuun ensimmäinen kirkko 1559, nimen "kuolemansaari" tulkinta) "sanotaan"-muodossa, tarkistettava.
## Paikallinen -Z = Oulujärvi (takaseinä), +Z = tie ja parkki (kamera). Kirkko on x -3, hautausmaa x 3..13.

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Walker := preload("res://scripts/player_walker.gd")
const RetkiMaasto := preload("res://scripts/retki_maasto.gd")
const E := preload("res://scripts/retki_esineet.gd")
const Vehicles := preload("res://scripts/vehicles.gd")

const SIGN_TILT := 38.0  # asteita: levyn normaali kääntyy +Z:sta ylös kameraa kohti
const S := preload("res://scripts/sisustus.gd")
const K := preload("res://scripts/kalusteet.gd")
const Forest := preload("res://scripts/forest.gd")
const HALF := Vector2(15.0, 10.0)
const SHORE_Z := -6.4  # rantaviiva: kävelyraja

signal exited
signal acted(kind: String)

var active := false
var busy := false
var walker: CharacterBody3D
var hint := ""
var spot := ""
var legenda: RefCounted
var spots := {
	"ovi": [Vector3(-12.0, 0, 6.4), "[E] Taksille: takaisin lähtöpaikkaan"],
	"opas": [Vector3(-3.0, 0, 2.1), "[E] Juttele oppaan kanssa"],
	"infotaulu": [Vector3(3.4, 0, 2.3), "[E] Lue hautausmaan infotaulu"],
	"jaanteet": [Vector3(9.0, 0, 0.6), "[E] Tutki kirkon kivijalkaa"],
}
var _enter_frame := -1
var _guide: Node3D
var _bubble: Label3D
var _bubble_t := 0.0
const BUBBLE_AT := Vector3(-6.4, 0.4, 2.6)  # kuplan alareuna: oppaan (x -3) vasemmalla puolella, nurmen yllä (HUD-viestit ovat ruudun oikealla)
const BUBBLE_FAR := 4.5  # kupla sulkeutuu, kun pelaaja kävelee tätä kauemmas oppaasta
var _candle: Node3D
var _t := 0.0


func _ready() -> void:
	_build()
	walker = Walker.new()
	walker.alusta = "grass"
	walker.position = spots.ovi[0]
	walker.bounds = [Rect2(-HALF.x, SHORE_Z, HALF.x * 2.0, HALF.y - SHORE_Z)]
	add_child(walker)
	RetkiMaasto.kamera(walker)


func enter() -> void:
	active = true
	_enter_frame = Engine.get_process_frames()
	walker.position = spots.ovi[0] + Vector3(1.6, 0, -1.0)
	walker.rotation.y = B.yaw_to(Vector3(1, 0, -1))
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


func _process(delta: float) -> void:
	_t += delta
	_bubble_t -= delta
	if _bubble.text != "" and (_bubble_t <= 0.0 or (active and walker.position.distance_to(_guide.position) > BUBBLE_FAR)):
		_bubble.text = ""
		_guide.play("Idle", 0.3)
	_candle.visible = legenda != null and legenda.found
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
	if not Input.is_action_just_pressed("interact") or Engine.get_process_frames() == _enter_frame:
		return
	if best == "ovi":
		exited.emit()
	else:
		acted.emit(best)


func _on_test_exit() -> void:
	exited.emit()


# --- Rakennus -------------------------------------------------------------------------------

func _solid(size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	return B.solid(self, size, pos, col)


## Kyltti tolpalla: levy kallistettu kameraa kohti (kamera on +Z:n puolella ylhäällä), tolppa levyn alla.
func _post_sign(plate: Node3D, foot: Vector3, h: float) -> void:
	plate.position = foot + Vector3(0, h + 0.2, 0.05)
	plate.rotation_degrees.x = -SIGN_TILT
	Kyltit.jaloille(plate, foot.y, false)
	E.kyltti_este(self, plate)


## Kirkon ruutuikkuna seinän pinnassa (yaw: +Z ulospäin).
func _ikkuna(p: Vector3, yaw: float) -> void:
	var n := E.juuri(self, "Ikkuna", p, yaw)
	var valk := Color(0.93, 0.92, 0.87)
	S.laatikko(n, Vector3(0.66, 1.2, 0.02), Vector3(0, 0, 0.0), K.lasi(Color(0.16, 0.21, 0.26), 0.95))
	for s: float in [-1.0, 1.0]:
		S.puu(n, Vector3(0.09, 1.38, 0.05), Vector3(s * 0.375, 0, 0.012), valk)
		S.puu(n, Vector3(0.84, 0.09, 0.05), Vector3(0, s * 0.645, 0.014), valk)
	S.puu(n, Vector3(0.035, 1.2, 0.03), Vector3(0, 0, 0.014), valk)
	for y: float in [-0.2, 0.2]:
		S.puu(n, Vector3(0.66, 0.03, 0.03), Vector3(0, y, 0.013), valk)


func _build() -> void:
	# Oulujärven ranta: nurmi, sorapolut tieltä kirkolle ja hautausmaalle, kivikkoranta ja järvenselkä, reunoilla mäntykangas.
	RetkiMaasto.luo(self, HALF, {"siemen": 21, "polut": [[[Vector2(-11, 9), Vector2(-11, 4.2), Vector2(-9.6, 2.6), Vector2(-3, 2.4), Vector2(4, 2.7), Vector2(7.6, 2.5), Vector2(9, 1.4), Vector2(9, 0.2)], 1.4, RetkiMaasto.SORA],
			[[Vector2(-3, 2.4), Vector2(-3, 0.8)], 1.6, RetkiMaasto.SORA], [[Vector2(-70, 9.4), Vector2(-15, 8.8), Vector2(15, 8.8), Vector2(70, 9.6)], 3.2, RetkiMaasto.ASFALTTI]],
		"vedet": [{"alue": Rect2(-400, -600, 800, 600.0 + SHORE_Z - 0.6), "y": -0.3, "syv": 1.6, "ranta": 5.0, "mutka": 0.6, "syva": Color(0.07, 0.17, 0.23), "lapi": 0.3, "aalto": 0.35, "pohja": RetkiMaasto.HIEKKA, "vaahto": true}],
		"avoin": Vector2(0, -1), "selka": 330.0, "ranta_z": SHORE_Z,
		"tyhjat": [Rect2(-5.5, -5.8, 5.0, 6.5), Rect2(7.0, -3.8, 4.0, 3.2), Rect2(-19.4, 7.2, 5.2, 2.4)],
		"metsa": {"n": 90, "osuudet": Vector3(0.75, 0.1, 0.15), "h": Vector2(8, 14)},
		"puut": [[-13.8, -2.4, 11.0, Forest.PINE], [-9.4, -4.8, 12.0, Forest.PINE], [1.6, -5.4, 10.0, Forest.PINE], [14.5, -5.4, 11.0, Forest.PINE], [14.7, 1.2, 10.0, Forest.BIRCH],
			[-14.6, 1.6, 10.0, Forest.BIRCH]],
		"ruoho": 14.0, "ruoho_h": 0.1, "kukat": [["kakkara", Rect2(-14, -5.5, 28, 13), 70], ["horsma", Rect2(-14, -5.5, 28, 13), 50]], "kivet": 40, "varvut": 1300})
	RetkiMaasto.tieviivat(self, -36.0, 36.0, 8.8, 3.2)
	for i in 34:  # kivikkoranta
		var r := 0.16 + fposmod(i * 0.173, 0.3)
		RetkiMaasto.kivi(self, Vector3(-22.0 + i * 1.32 + sin(i * 2.3) * 0.4, -0.22, SHORE_Z - 0.35 - fposmod(i * 0.71, 1.1)), Vector3(r * 1.2, r * 0.8, r), i % 3, i * 1.1, Color(0.47, 0.46, 0.45), 0.1)
	# Muistokirkko: punamullattu lautaseinä kivijalalla, valkoiset nurkat ja ikkunat, tumma harjakatto, risti harjalla, ovi päädyssä (+Z).
	var church := Vector3(-3.0, 0, -2.5)
	var wall := Color(0.47, 0.13, 0.09)
	var valk := Color(0.93, 0.92, 0.87)
	S.laatikko(self, Vector3(4.76, 0.42, 6.36), church + Vector3(0, 0.12, 0), RetkiMaasto.kivipinta(Color(0.5, 0.49, 0.48), 0.1))
	E.rimaseinat(self, Vector3(4.6, 2.7, 6.2), church + Vector3(0, 1.65, 0), wall)
	E.este(self, Vector3(4.6, 3.0, 6.2), church + Vector3(0, 1.5, 0))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			S.puu(self, Vector3(0.18, 2.7, 0.18), church + Vector3(sx * 2.28, 1.65, sz * 3.08), valk)
	E.harjakatto(self, church + Vector3(0, 3.0, 0), 4.7, 6.2, 33.0, Color(0.13, 0.13, 0.15), wall, valk)
	var ovi := S.ovi(0.95, 1.95, 1, Color(0.3, 0.19, 0.12), valk)
	ovi.position = church + Vector3(0, 0.3, 3.11)
	add_child(ovi)
	for i in 2:
		S.laatikko(self, Vector3(1.7 - i * 0.3, 0.15, 0.5), church + Vector3(0, 0.07 + i * 0.15, 3.62 - i * 0.3), RetkiMaasto.kivipinta(Color(0.55, 0.54, 0.52), 0.0))
	for sz: float in [-1.9, 0.0, 1.9]:
		for sx: float in [-1.0, 1.0]:
			_ikkuna(church + Vector3(sx * 2.33, 1.75, sz), PI / 2.0 * sx)
	var risti := E.juuri(self, "Risti", church + Vector3(0, 4.55, 3.0))
	S.puu(risti, Vector3(0.1, 1.5, 0.1), Vector3(0, 0.75, 0), valk)
	S.puu(risti, Vector3(0.7, 0.1, 0.1), Vector3(0, 1.05, 0), valk)
	# Opas kirkon oven edessä.
	_guide = Looks.make(self, {"shirt": Color(0.2, 0.42, 0.3), "pants": Color(0.25, 0.25, 0.3),
		"shoes": Color(0.15, 0.12, 0.1), "shoe": "kavelykenka", "hair": "Hair_Buzzed", "hair_color": Color(0.55, 0.5, 0.45), "height": 1.7})
	_guide.position = Vector3(-3.0, 0, 1.4)
	_guide.rotation.y = B.yaw_to(Vector3(0, 0, 1))
	_guide.play("Idle", 0.0)
	# Puhekupla on oppaan vieressä nurmella (ei oppaan pään päällä), jottei se peitä kirkkoa; sijainti maailmassa.
	_bubble = B.bubble(self, BUBBLE_AT, Color.WHITE, 0.8)
	# Hautausmaa: valkoinen säleaita (kolme sivua, länsi auki; portti kaakosta polulle), ristit, hautakivet ja nurmikummut.
	for q: Array in [[Vector3(2.5, 0, -5.4), Vector3(13.5, 0, -5.4)], [Vector3(13.5, 0, -5.4), Vector3(13.5, 0, 2.0)], [Vector3(2.5, 0, 1.75), Vector3(8.2, 0, 1.75)], [Vector3(9.8, 0, 1.75), Vector3(13.5, 0, 1.75)]]:
		E.saleaita(self, q[0], q[1])
	for i in 9:
		var gp := Vector3(4.2 + (i % 5) * 2.15, 0, -4.4 + (i / 5) * 3.4)
		if gp.distance_to(Vector3(9.0, 0, -2.2)) < 2.6:
			continue
		if i % 2 == 0:
			E.puuristi(self, gp, deg_to_rad(fposmod(i * 17.0, 24.0) - 12.0), deg_to_rad(fposmod(i * 7.0, 8.0) - 4.0))
		else:
			E.hautakivi(self, gp, deg_to_rad(fposmod(i * 11.0, 16.0) - 8.0), 0.7 + 0.12 * (i % 3))
		E.hautakumpu(self, gp + Vector3(0, 0, 1.0))
	# Kirkon kivijalka: matala kumpu, jonka päällä kivirivi suorakaiteena (sanotaan 1559); kynttilä ilmestyy löydön jälkeen.
	var fj := Vector3(9.0, 0, -2.2)
	S.osa(self, B.sphere(1.0, 24), fj + Vector3(0, -0.02, 0), B.shader_mat("res://shaders/ground.gdshader", {"color_a": Color(0.25, 0.33, 0.13), "color_b": Color(0.4, 0.42, 0.2), "scale": 1.2, "bump": 0.3})).scale = Vector3(2.5, 0.16, 1.9)
	for i in 22:  # kivet suorakaiteen kehällä: kaksi pitkää ja kaksi lyhyttä sivua
		var t := i / 22.0 * 9.6
		var q := Vector2(t - 1.5, -1.05) if t < 3.0 else (Vector2(1.5, t - 4.0) if t < 5.1 else (Vector2(6.6 - t, 1.05) if t < 8.1 else Vector2(-1.5, 9.1 - t)))
		var r := 0.24 + 0.05 * sin(i * 2.7)
		RetkiMaasto.kivi(self, fj + Vector3(q.x, 0.03, q.y), Vector3(r * 1.1, r * 0.75, r), i % 3, i * 1.9, Color(0.48, 0.47, 0.45), 0.5)
	var fj_sign := B.sign_plate(self, "KIVIJALKKA\nSanotaan: ensimmäinen kirkko 1559", Color(0.95, 0.93, 0.82), Color(0.1, 0.2, 0.3), 0.22, 26, Color(0.15, 0.25, 0.45), "funkis", {"laji": Kyltit.EMALI, "yksi": true, "otsikko": true})
	fj_sign.position = fj + Vector3(2.4, 1.0, 1.0)
	Kyltit.jaloille(fj_sign, fj.y, false)
	E.kyltti_este(self, fj_sign)
	_candle = Node3D.new()
	_candle.position = fj + Vector3(0, 0.2, 0)
	add_child(_candle)
	S.osa(_candle, B.cyl(0.07, 0.055, 0.12, 14), Vector3(0, 0.06, 0), K.lasi(Color(0.75, 0.12, 0.08), 0.55))
	S.osa(_candle, B.cyl(0.045, 0.045, 0.16, 12), Vector3(0, 0.08, 0), B.mat(Color(0.95, 0.92, 0.8)))
	S.osa(_candle, B.sphere(0.02, 8), Vector3(0, 0.2, 0), B.unshaded(Color(1.0, 0.8, 0.35))).scale = Vector3(1, 2.0, 1)
	var cl := OmniLight3D.new()
	cl.position = Vector3(0, 0.5, 0)
	cl.light_color = Color(1.0, 0.8, 0.45)
	cl.light_energy = 1.2
	cl.omni_range = 4.0
	_candle.add_child(cl)
	_candle.visible = false
	# Infotaulu hautausmaan portilla (vihje 2): tarina huhuna, nimen tulkinta epävarma.
	# Kyltit mitoitetaan pelikameralle: fontti 64, taulu kallistettu kameraa kohti (TILT yhdestä luvusta), ei puiden takana.
	var info := B.sign_plate(self, "MANAMANSALO\nSanotaan: metsästäjien\nhautausmaa, kirkko 1559.\nNimen tulkinta epävarma.",
		Color(0.95, 0.93, 0.82), Color(0.1, 0.2, 0.3), 0.34, 64, Color(0.15, 0.25, 0.45), "", {"yksi": true})
	_post_sign(info, Vector3(3.4, 0, 1.0), 2.2)
	E.taksi(self, Vector3(-16.8, 0, 8.3))  # tulopaikan vasemmalla puolella, ei pelaajan ja kameran välissä
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, 4.0, 2.0)
	lamp.light_color = Color(1.0, 0.95, 0.8)
	lamp.light_energy = 0.6
	lamp.omni_range = 16.0
	add_child(lamp)
