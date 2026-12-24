extends Node3D
## Kajaanin vanhan linja-autoaseman (Tiihonen 1968) odotushalli sisältä: terrazzolattia, ruskea rimapaneeli seinien
## alaosassa ja valkoinen yläosa, oranssit 70-luvun kiinteät tuolirivit selkä selkää vasten, Matkahuollon tiski
## takaseinällä (virkailija lasin takana, MATKAHUOLTO-kyltti), lähtevien vuorojen taulu, kioski -X-päädyssä (lehdet,
## makeiset, kahvi), säilytyslokerot ja WC-ovi +X-päädyssä, seinäkello ja loisteputket. Odottajia penkeillä.
## Kävely player_walker.gd:llä ylhäältä kuvattuna (kamera +Z:n puolelta). Paikallinen +Z = laiturien puoli (matala
## lasiseinä, kaksi pariovea "LAITUREILLE": ulos Kajaanin pihalle), -Z = takaseinä (tiski ja taulu).
## main.gd: tila "in_linja", tiski -> keskustelu "matkahuolto", kioski -> "linja_kioski", taulu -> lähtevät vuorot.

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Walker := preload("res://scripts/player_walker.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Ravintola := preload("res://scripts/ravintola.gd")

const HALF := Vector2(9.0, 5.5)
const SISA := Vector2(8.88, 5.38)  # seinien sisäpinnat
const WALL_H := 3.4
const PANEELI_Y := 1.22  # rimapaneelin yläreuna
const WC_Z := 1.2  # WC-ovi oikeassa päädyssä
const ETEEN := Vector3(0, 0, 1)
const VAS := Vector3(1, 0, 0)  # vasemman päädyn esineiden etu
const OIK := Vector3(-1, 0, 0)
const FLOOR_A := Color(0.74, 0.72, 0.68)  # terrazzo
const FLOOR_B := Color(0.66, 0.64, 0.6)
const PANEL := Color(0.45, 0.29, 0.16)
const UPPER := Color(0.92, 0.91, 0.87)
const SEAT := Color(0.9, 0.45, 0.12)  # oranssi muovi
const MH_BLUE := Color(0.12, 0.25, 0.62)
const SEAT_Y := 0.435  # istuimen yläpinta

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
var _kello: Node3D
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
	S.yhdista(self)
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
	S.aseta_kello(_kello, S.kello_min(self))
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
	# Terrazzolattia messinkisaumoin, ruskea rimapaneeli seinien alaosassa ja maalattu vaalea yläosa.
	var ylaosa := K.tapetti(UPPER, UPPER.darkened(0.04), UPPER.darkened(0.08), 3, 0.3, 0.12, PANEELI_Y, PANEL.darkened(0.35))
	S.huone(self, SISA, WALL_H, K.lattia(5, FLOOR_A.darkened(0.08), FLOOR_B.darkened(0.3), 0.3), ylaosa, {
		"oikea": [[WC_Z + SISA.y - 0.45, WC_Z + SISA.y + 0.45, 0.0, 2.1]],
		"etu": [[spots.ovi0[0].x + SISA.x - 1.0, spots.ovi0[0].x + SISA.x + 1.0, 0.0, 0.0], [spots.ovi1[0].x + SISA.x - 1.0, spots.ovi1[0].x + SISA.x + 1.0, 0.0, 0.0]]},
		Color(0.2, 0.14, 0.1), S.ETU_H, 0.1)
	var e := S.Era.new()
	var messinki := Color(0.66, 0.56, 0.34)
	for k in range(1, 9):
		e.laatikko(Vector3(0.008, 0.003, SISA.y * 2.0), Vector3(-9.0 + k * 2.0, 0.001, 0), messinki)
	for k in range(1, 6):
		e.laatikko(Vector3(SISA.x * 2.0, 0.003, 0.008), Vector3(0, 0.001, -6.0 + k * 2.0), messinki)
	# Pystyrimat (takaseinä ja päädyt), sävyt vaihtelevat rimasta toiseen.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1968
	for i in int(SISA.x * 2.0 / 0.085):
		var x := -SISA.x + 0.0425 + i * 0.085
		e.laatikko(Vector3(0.055, PANEELI_Y - 0.12, 0.024), Vector3(x, 0.1 + (PANEELI_Y - 0.12) / 2.0, -SISA.y + 0.012), PANEL.lightened(rng.randf_range(0.0, 0.1)))
	for i in int(SISA.y * 2.0 / 0.085):
		var z := -SISA.y + 0.0425 + i * 0.085
		for sx: float in [-1.0, 1.0]:
			if sx > 0.0 and absf(z - WC_Z) < 0.56:
				continue
			e.laatikko(Vector3(0.024, PANEELI_Y - 0.12, 0.055), Vector3(sx * (SISA.x - 0.012), 0.1 + (PANEELI_Y - 0.12) / 2.0, z), PANEL.lightened(rng.randf_range(0.0, 0.1)))
	e.valmis(self, "Saumat ja rimat")
	var vt := Vector2(-SISA.x, -SISA.y)
	var ot := Vector2(SISA.x, -SISA.y)
	S.lista(self, vt, ot, PANEELI_Y - 0.02, 0.05, 0.045, PANEL.darkened(0.3))
	S.lista(self, ot, Vector2(SISA.x, SISA.y), PANEELI_Y - 0.02, 0.05, 0.045, PANEL.darkened(0.3), [[WC_Z + SISA.y - 0.54, WC_Z + SISA.y + 0.54]])
	S.lista(self, Vector2(-SISA.x, SISA.y), vt, PANEELI_Y - 0.02, 0.05, 0.045, PANEL.darkened(0.3))
	# Laiturien puoli: kaksi oviaukkoa ja matala seinä, jonka päällä lasiseinän alapuite pystytankojen tyngin.
	var ruskea := Color(0.26, 0.17, 0.11)
	for d: String in ["ovi0", "ovi1"]:
		S.aseta(self, S.etuovi(2.0, ruskea, "LAITUREILLE"), Vector3(spots[d][0].x, 0, SISA.y), Vector3(0, 0, -1))
	# Loisteputket seinillä ja yleisvalo.
	for x: float in [-6.4, -4.6, 3.3, 7.4]:
		S.aseta(self, S.loisteputki(1.25), Vector3(x, 3.2, -SISA.y))
	for z: float in [1.6, 3.8]:
		S.aseta(self, S.loisteputki(1.25), Vector3(-SISA.x, 2.95, z), VAS)
		S.aseta(self, S.loisteputki(1.25), Vector3(SISA.x, 2.95, z), OIK)
	for x: float in [-6.0, 0.0, 6.0]:
		S.valo(self, Vector3(x, 2.9, -0.6), Color(0.94, 0.97, 1.0), 0.75, 9.0).light_specular = 0.2
	_kello = S.kello(0.3, S.kello_min(self))
	S.aseta(self, _kello, Vector3(-3.2, 2.62, -SISA.y))


func _kyltti(teksti: String, at: Vector3, etu: Vector3, pohja: Color, vari: Color, korkeus: float, koko: int) -> void:
	S.aseta(self, B.sign_plate(self, teksti, pohja, vari, korkeus, koko, vari, "lihava" if koko >= 40 else "virallinen", {"ruuvit": 0.0, "kuluma": 0.25}), at, etu)


## Matkahuollon tiski takaseinällä: puinen tiski, alumiinikehyksinen lasi kolmella luukulla, kassakone, pakettivaaka ja lippukone,
## virkailija, pakettihylly, MATKAHUOLTO-kyltti sinisellä levyllä ja pyöreä merkki; vieressä lähtevien vuorojen taulu.
func _build_counter() -> void:
	var tz := -4.15
	S.aseta(self, S.tiski(4.6, 0.7, 1.05, Color(0.5, 0.33, 0.18), Color(0.7, 0.66, 0.56), 1), Vector3(0, 0, tz))
	var alu := K.rosteri(Color(0.78, 0.79, 0.8))
	var lasi := K.lasi(Color(0.75, 0.85, 0.9), 0.22)
	var gz := tz + 0.05
	var e := S.Era.new()
	for k in 4:
		S.laatikko(self, Vector3(0.05, 1.12, 0.06), Vector3(-2.25 + k * 1.5, 1.61, gz), alu)
	S.laatikko(self, Vector3(4.55, 0.06, 0.07), Vector3(0, 2.19, gz), alu)
	for k in 3:
		var gx := -1.5 + k * 1.5
		# Luukku alhaalla auki, lasi ylempänä, puhereikä ja rahakouru.
		S.laatikko(self, Vector3(1.44, 0.84, 0.01), Vector3(gx, 1.74, gz), lasi)
		S.laatikko(self, Vector3(1.44, 0.025, 0.03), Vector3(gx, 1.31, gz), alu)
		S.osa(self, B.cyl(0.075, 0.075, 0.016, 28), Vector3(gx, 1.6, gz), alu, Vector3(90, 0, 0))
		for r in 7:
			var a := TAU * r / 6.0
			var o := Vector3.ZERO if r == 6 else Vector3(cos(a), sin(a), 0) * 0.04
			e.lierio(0.009, 0.009, 0.019, Vector3(gx, 1.6, gz) + o, Color(0.05, 0.05, 0.06), Vector3(90, 0, 0), 10)
		S.laatikko(self, Vector3(0.42, 0.012, 0.24), Vector3(gx, 1.056, gz + 0.02), alu)
		e.laatikko(Vector3(0.34, 0.002, 0.17), Vector3(gx, 1.0635, gz + 0.02), Color(0.42, 0.43, 0.45))
		var nimi: String = ["PAKETIT", "LIPUT", "TIEDUSTELU"][k]
		_kyltti(nimi, Vector3(gx, 2.05, gz + 0.02), ETEEN, Color(0.97, 0.97, 0.95), MH_BLUE, 0.13, 22)
	# Kuulakärkikynä narussa, lomakkeet ja esitteet asiakkaan puolella
	for q: Array in [[-2.0, Color(0.95, 0.9, 0.62)], [-1.87, Color(0.78, 0.88, 0.95)], [2.02, Color(0.95, 0.95, 0.92)]]:
		for i in 4:
			e.laatikko(Vector3(0.11, 0.004, 0.16), Vector3(q[0], 1.054 + i * 0.004, tz + 0.27), (q[1] as Color).darkened(0.05 * (i % 2)), Vector3(0, i * 2.0 - 3.0, 0))
	S.aseta(self, S.kassakone(), Vector3(-0.35, 1.05, tz - 0.16), Vector3(0, 0, -1))
	# Pakettivaaka ja paketti
	var vk := Vector3(-1.55, 1.05, tz - 0.14)
	S.laatikko(self, Vector3(0.34, 0.07, 0.3), vk + Vector3(0, 0.035, 0), K.emali(Color(0.75, 0.76, 0.74)))
	S.laatikko(self, Vector3(0.36, 0.012, 0.32), vk + Vector3(0, 0.084, 0), K.rosteri())
	S.laatikko(self, Vector3(0.06, 0.34, 0.05), vk + Vector3(-0.2, 0.17, -0.1), K.emali(Color(0.75, 0.76, 0.74)))
	S.osa(self, B.cyl(0.1, 0.1, 0.05, 28), vk + Vector3(-0.2, 0.42, -0.1), K.emali(Color(0.95, 0.95, 0.92)), Vector3(90, 0, 0))
	_paketti(e, vk + Vector3(0.02, 0.09, 0), Vector3(0.24, 0.15, 0.2), 8.0, 1)
	# Lippukone: harmaa kotelo, näppäimet ja lippurulla
	var lk := Vector3(0.75, 1.05, tz - 0.15)
	S.laatikko(self, Vector3(0.3, 0.2, 0.28), lk + Vector3(0, 0.1, 0), K.emali(Color(0.42, 0.44, 0.46)))
	for r in 4:
		for s in 5:
			e.laatikko(Vector3(0.03, 0.008, 0.026), lk + Vector3(-0.09 + s * 0.045, 0.204, -0.09 + r * 0.038), Color(0.9, 0.89, 0.84) if s < 4 else Color(0.75, 0.2, 0.15))
	e.lierio(0.045, 0.045, 0.06, lk + Vector3(0, 0.235, 0.08), Color(0.95, 0.94, 0.88), Vector3(0, 0, 90), 20)
	S.aseta(self, K.puhelin(Color(0.2, 0.2, 0.22)), Vector3(1.75, 1.05, tz - 0.15), Vector3(0, 0, -1))
	# Pakettihylly takaseinällä
	var hylly := S.aseta(self, S.avohylly(4.2, 1.85, 0.3, 4, Color(0.52, 0.36, 0.2), Color(0.35, 0.22, 0.12), true, false), Vector3(0, 0, -SISA.y))
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var i := 0
	for y: float in hylly.get_meta("tasot"):
		var x := -2.0
		while x < 1.95:
			var w := rng.randf_range(0.16, 0.42)
			if x + w > 2.04:
				break
			if rng.randf() < 0.84:
				_paketti(e, Vector3(x + w / 2.0, y, -SISA.y + 0.15), Vector3(w - 0.02, rng.randf_range(0.12, 0.33), rng.randf_range(0.18, 0.25)), rng.randf_range(-4.0, 4.0), i)
			i += 1
			x += w + rng.randf_range(0.01, 0.05)
	S.este(self, Vector3(4.2, 1.85, 0.3), Vector3(0, 0.925, -SISA.y + 0.15))
	e.valmis(self, "Matkahuollon tavarat")
	# Kyltti: MATKAHUOLTO ja pyöreä merkki.
	_kyltti("MATKAHUOLTO", Vector3(0.4, 2.78, -SISA.y + 0.04), ETEEN, MH_BLUE, Color.WHITE, 0.4, 70)
	var logo := Node3D.new()
	S.aseta(self, logo, Vector3(-1.9, 2.78, -SISA.y + 0.03))
	S.osa(logo, B.cyl(0.34, 0.34, 0.04, 48), Vector3.ZERO, K.emali(MH_BLUE), Vector3(90, 0, 0))
	S.osa(logo, B.cyl(0.23, 0.23, 0.044, 40), Vector3.ZERO, K.emali(Color(0.97, 0.97, 0.97)), Vector3(90, 0, 0))
	S.laatikko(logo, Vector3(0.66, 0.1, 0.048), Vector3.ZERO, K.emali(MH_BLUE))
	# Lähtevien vuorojen taulu: alumiinikehys, tummansininen pohja, keltainen teksti (main.gd set_board) ja valaisin yllä.
	var bx: float = spots.taulu[0].x
	var bz := -SISA.y
	S.laatikko(self, Vector3(2.42, 1.52, 0.05), Vector3(bx, 2.08, bz + 0.025), B.mat(Color(0.03, 0.045, 0.12)))
	for s: float in [-1.0, 1.0]:
		S.laatikko(self, Vector3(2.5, 0.05, 0.08), Vector3(bx, 2.08 + s * 0.77, bz + 0.04), alu)
		S.laatikko(self, Vector3(0.05, 1.59, 0.08), Vector3(bx + s * 1.225, 2.08, bz + 0.04), alu)
	_kyltti("LÄHTEVÄT · AVGÅENDE", Vector3(bx, 3.02, bz + 0.03), ETEEN, MH_BLUE, Color.WHITE, 0.2, 30)
	# Vasen tasaus ankkuroituu sijaintiin (ei rivitystä): teksti alkaa levyn vasemmasta reunasta.
	_board = B.label(self, "", Vector3(bx - 1.1, 2.08, bz + 0.06), 26, Color(1.0, 0.85, 0.2))
	_board.pixel_size = 0.0045  # 2,3 m levy: 27 merkin rivi mahtuu
	_board.outline_size = 0
	_board.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_board.font = SystemFont.new()
	(_board.font as SystemFont).font_names = PackedStringArray(["DejaVu Sans Mono", "Liberation Mono", "Courier New", "monospace"])
	# Aikataulut, ilmoitustaulu ja julisteet
	for q: Array in [[3.45, 1], [3.45 + 4.55, 2]]:
		S.aseta(self, S.aikataulu("PIKAVUOROT" if q[1] == 1 else "PAIKALLISLIIKENNE", Vector2(0.72, 0.98), MH_BLUE if q[1] == 1 else Color(0.05, 0.42, 0.26), q[1]), Vector3(q[0], 1.9, -SISA.y))
	S.aseta(self, S.ilmoitustaulu(Vector2(1.3, 0.9), 5, "ILMOITUKSIA"), Vector3(-5.1, 1.9, -SISA.y))
	S.aseta(self, S.tietojuliste("Kainuuseen bussilla", 3, Color(0.86, 0.9, 0.93), Color(0.1, 0.28, 0.5), Vector2(0.6, 0.84), {"kehys": Color(0.75, 0.76, 0.78)}), Vector3(-6.45, 1.95, -SISA.y))
	S.aseta(self, S.sammutin(), Vector3(2.62, 0.55, -SISA.y))


## Paketti tai kirjekuorimatto Eraan: pahvi, teippi tai naru ja osoitelappu.
func _paketti(e: S.Era, p: Vector3, koko: Vector3, kierto: float, laji: int) -> void:
	var c: Color = [Color(0.62, 0.45, 0.28), Color(0.7, 0.53, 0.34), Color(0.55, 0.39, 0.24), Color(0.86, 0.84, 0.78)][laji % 4]
	var kb := Basis(Vector3.UP, deg_to_rad(kierto))
	var osa := func(k: Vector3, q: Vector3, v: Color) -> void:
		e.b.add(B.boxm(k), Transform3D(kb, p + kb * q), v)
	osa.call(koko, Vector3(0, koko.y / 2.0, 0), c)
	if laji % 3 == 0:  # naru ristiin
		osa.call(Vector3(koko.x + 0.004, koko.y + 0.004, 0.005), Vector3(0, koko.y / 2.0, 0), Color(0.9, 0.86, 0.72))
		osa.call(Vector3(0.005, koko.y + 0.004, koko.z + 0.004), Vector3(0, koko.y / 2.0, 0), Color(0.9, 0.86, 0.72))
	else:  # teippi
		osa.call(Vector3(0.045, koko.y + 0.002, koko.z + 0.002), Vector3(0, koko.y / 2.0, 0), Color(0.72, 0.58, 0.38))
	osa.call(Vector3(minf(0.13, koko.x * 0.55), minf(0.075, koko.y * 0.5), 0.002), Vector3(koko.x * 0.14, koko.y * 0.55, koko.z / 2.0 + 0.0025), Color(0.97, 0.96, 0.92))
	for r in 3:
		osa.call(Vector3(minf(0.09, koko.x * 0.38) * (1.0 - 0.2 * r), 0.005, 0.001), Vector3(koko.x * 0.13, koko.y * 0.55 + 0.016 - r * 0.016, koko.z / 2.0 + 0.004), Color(0.2, 0.22, 0.35))


func _build_furniture() -> void:
	# Kiinteät tuolirivit (oranssi muovi, teräsjalat) selkä selkää vasten, kaksi riviparia.
	for rx: float in [-1.0, 3.0]:
		for side: float in [-1.0, 1.0]:
			S.aseta(self, S.tuolirivi(5, SEAT, 0.5, false), Vector3(rx, 0, side * 0.42), Vector3(0, 0, side))
		S.este(self, Vector3(2.6, 1.0, 1.3), Vector3(rx, 0.5, 0))
		S.aseta(self, S.roskakori(2, Color(0.3, 0.36, 0.33)), Vector3(rx + 1.6, 0, 0))
	_build_kioski()
	# Säilytyslokerot, WC ja puhelimet +X-päädyssä.
	_build_lockers()
	S.aseta(self, S.ovi(0.9, 2.1, 0, Color(0.35, 0.45, 0.4), Color(0.26, 0.17, 0.11)), Vector3(SISA.x, 0, WC_Z), OIK)
	S.este(self, Vector3(0.14, 2.1, 1.0), Vector3(SISA.x + 0.07, 1.05, WC_Z))
	_kyltti("WC", Vector3(SISA.x - 0.02, 2.36, WC_Z), OIK, Color(0.97, 0.97, 0.95), Color(0.1, 0.1, 0.1), 0.22, 36)
	for z: float in [2.35, 3.15]:
		S.aseta(self, S.kolikkopuhelin(), Vector3(SISA.x, 1.45, z), OIK)
	S.aseta(self, S.henkilovaaka(Color(0.75, 0.2, 0.16)), Vector3(SISA.x - 0.3, 0, 4.2), OIK)
	S.aseta(self, S.lattiakasvi(0, 1.6, 31, Color(0.55, 0.52, 0.48)), Vector3(8.25, 0, 5.0))
	S.aseta(self, S.lattiakasvi(1, 1.7, 32, Color(0.55, 0.52, 0.48)), Vector3(-0.0, 0, 4.85))
	# Odottajien tavarat: matkalaukku, ostoskassi ja varusmiehen kassi.
	S.aseta(self, S.matkalaukku(Vector3(0.58, 0.42, 0.18), Color(0.45, 0.2, 0.15), 1, false), Vector3(5.05, 0, -2.85), Vector3(0.4, 0, 1).normalized())
	S.aseta(self, S.muovikassi(Vector3(0.34, 0.34, 0.2), Color(0.93, 0.93, 0.9), Color(0.15, 0.4, 0.25), 4), Vector3(-0.45, 0, 1.0))
	S.aseta(self, K.urheilukassi(Color(0.27, 0.3, 0.2), false), Vector3(1.35, 0, -0.95), Vector3(0.2, 0, -1).normalized())


## Kioski -X-päädyssä: tiski, makeisvitriini, kahvinkeitin ja munkit, lehtiteline edessä, takahylly ja KIOSKI-kyltti tolppien varassa.
## Vieressä jäätelöarkku, seisomapöytä ja passikuva-automaatti.
func _build_kioski() -> void:
	var tx := -7.4
	var kz := -1.6
	var puna := Color(0.72, 0.13, 0.1)
	S.aseta(self, S.tiski(3.0, 0.7, 1.0, Color(0.88, 0.85, 0.77), puna, 0), Vector3(tx, 0, kz), VAS)
	var e := S.Era.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# Tolpat ja otsalauta: raidallinen reuna ja kyltti
	for s: float in [-1.0, 1.0]:
		S.laatikko(self, Vector3(0.05, 1.35, 0.05), Vector3(tx + 0.3, 1.67, kz + s * 1.47), K.kromi())
	S.laatikko(self, Vector3(0.06, 0.34, 3.06), Vector3(tx + 0.3, 2.42, kz), K.emali(puna))
	for i in 17:
		e.laatikko(Vector3(0.012, 0.1, 0.09), Vector3(tx + 0.336, 2.2, kz - 1.44 + i * 0.18), Color(0.97, 0.95, 0.9))
		e.laatikko(Vector3(0.012, 0.1, 0.09), Vector3(tx + 0.336, 2.2, kz - 1.53 + i * 0.18), puna)
	_kyltti("KIOSKI", Vector3(tx + 0.345, 2.44, kz), VAS, puna.darkened(0.1), Color(1.0, 0.95, 0.85), 0.26, 46)
	# Makeisvitriini: lasikupu, kolme hyllyä, pussit ja patukat
	var v := Vector3(tx, 1.0, kz - 0.85)
	S.laatikko(self, Vector3(0.52, 0.36, 1.2), v + Vector3(0, 0.18, 0), K.lasi(Color(0.8, 0.88, 0.92), 0.2))
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			S.laatikko(self, Vector3(0.016, 0.37, 0.016), v + Vector3(s * 0.255, 0.185, t * 0.595), K.kromi())
		S.laatikko(self, Vector3(0.016, 0.016, 1.2), v + Vector3(s * 0.255, 0.365, 0), K.kromi())
	S.laatikko(self, Vector3(0.36, 0.008, 1.17), v + Vector3(-0.06, 0.19, 0), K.lasi(Color(0.8, 0.9, 0.9), 0.3))
	for taso in 2:
		for r in 3:
			var z := -0.54
			while z < 0.5:
				var c := Color.from_hsv(rng.randf(), rng.randf_range(0.5, 0.85), rng.randf_range(0.6, 0.95))
				var kpl := rng.randi_range(1, 3)
				var levy := rng.randf_range(0.05, 0.1)
				for q in kpl:
					if z + levy > 0.56:
						break
					var hh := rng.randf_range(0.09, 0.13) if r == 0 else 0.03
					e.laatikko(Vector3(0.03 if r == 0 else 0.1, hh, levy - 0.006), v + Vector3(-0.17 + r * 0.13 + (0.04 if taso == 0 else 0.0), 0.004 + taso * 0.192 + hh / 2.0, z + levy / 2.0), c.darkened(0.06 * (q % 2)))
					e.laatikko(Vector3(0.031 if r == 0 else 0.06, 0.02 if r == 0 else 0.031, levy - 0.02), v + Vector3(-0.17 + r * 0.13 + (0.04 if taso == 0 else 0.0), 0.004 + taso * 0.192 + hh * (0.6 if r == 0 else 0.5), z + levy / 2.0), c.lightened(0.55))
					z += levy
				z += 0.012
	# Kassa, kahvinkeitin, mukit, munkit kuvun alla, tikkaripurkki
	S.aseta(self, S.kassakone(), Vector3(tx - 0.08, 1.0, kz + 0.05), Vector3(-1, 0, 0))
	S.aseta(self, K.kahvinkeitin(), Vector3(tx - 0.12, 1.0, kz + 1.2), VAS)
	for s in 2:
		for k in 6 - s:
			e.lierio(0.036, 0.028, 0.05, Vector3(tx + 0.08 + s * 0.09, 1.025 + k * 0.014, kz + 1.32), Color(0.95, 0.94, 0.9), Vector3.ZERO, 16)
	var mk := Vector3(tx + 0.08, 1.0, kz + 0.72)
	S.osa(self, B.cyl(0.17, 0.15, 0.015, 32), mk + Vector3(0, 0.008, 0), K.emali(Color(0.95, 0.94, 0.9)))
	for k in 7:
		var a := TAU * k / 6.0
		var o := Vector3(0, 0.05, 0) if k == 6 else Vector3(cos(a) * 0.09, 0.0, sin(a) * 0.09)
		var tor := TorusMesh.new()
		tor.inner_radius = 0.014
		tor.outer_radius = 0.05
		tor.rings = 20
		tor.ring_segments = 10
		e.b.add(tor, Transform3D(Basis.IDENTITY, mk + o + Vector3(0, 0.034, 0)), Color(0.72, 0.44, 0.2))
		e.lierio(0.036, 0.04, 0.006, mk + o + Vector3(0, 0.047, 0), Color(0.93, 0.86, 0.74), Vector3.ZERO, 14)
	var kupu := S.osa(self, B.sphere(0.165, 24), mk + Vector3(0, 0.02, 0), K.lasi(Color(0.85, 0.92, 0.95), 0.16))
	kupu.scale.y = 0.95
	S.osa(self, B.sphere(0.014, 12), mk + Vector3(0, 0.185, 0), K.kromi())
	var tk := Vector3(tx + 0.2, 1.0, kz + 0.38)
	S.osa(self, B.cyl(0.05, 0.05, 0.14, 24), tk + Vector3(0, 0.07, 0), K.lasi(Color(0.85, 0.92, 0.95), 0.25))
	for k in 9:
		var a := TAU * k / 9.0
		var c := Color.from_hsv(k / 9.0, 0.75, 0.92)
		e.lierio(0.002, 0.002, 0.17, tk + Vector3(cos(a) * 0.022, 0.09, sin(a) * 0.022), Color(0.96, 0.95, 0.92), Vector3(sin(a) * 9.0, 0, -cos(a) * 9.0), 6)
		e.pallo(0.017, tk + Vector3(cos(a) * 0.038, 0.18 + 0.012 * (k % 2), sin(a) * 0.038), c)
	# Lehtiteline tiskin edessä: ritiläkehikko, lehdet kannet asiakkaaseen päin
	var lx := tx + 0.42
	for y: float in [0.24, 0.6]:
		S.laatikko(self, Vector3(0.09, 0.012, 1.5), Vector3(lx, y, kz + 0.55), K.kromi())
		S.laatikko(self, Vector3(0.008, 0.012, 1.5), Vector3(lx + 0.05, y + 0.1, kz + 0.55), K.kromi())
		for j in 6:
			var c := Color.from_hsv(fposmod(j * 0.23 + y, 1.0), 0.7, 0.85)
			var lp := Vector3(lx + 0.0, y + 0.165, kz - 0.06 + j * 0.243)
			for t in 3:
				e.laatikko(Vector3(0.006, 0.3, 0.215), lp + Vector3(-0.02 + t * 0.012, 0.004 * t, 0), c.darkened(0.12 * (2 - t)), Vector3(0, 0, 8))
			e.laatikko(Vector3(0.002, 0.05, 0.19), lp + Vector3(-0.003, 0.115, 0), Color(0.98, 0.96, 0.9), Vector3(0, 0, 8))
			e.laatikko(Vector3(0.002, 0.13, 0.13), lp + Vector3(0.0125, 0.0, 0.02), c.lerp(Color(0.9, 0.7, 0.55), 0.6), Vector3(0, 0, 8))
	# Takahylly: tupakat, karkkipurkit ja limsapullot
	var hy := S.aseta(self, S.avohylly(2.6, 2.05, 0.2, 5, Color(0.9, 0.88, 0.82), puna, false, false), Vector3(-SISA.x, 0, kz), VAS)
	S.este(self, Vector3(0.2, 2.05, 2.6), Vector3(-SISA.x + 0.1, 1.02, kz))
	var ti := 0
	for y: float in hy.get_meta("tasot"):
		var z := kz - 1.22
		while z < kz + 1.2:
			var c := Color.from_hsv(rng.randf(), rng.randf_range(0.4, 0.85), rng.randf_range(0.45, 0.95))
			for q in rng.randi_range(2, 5):
				if z > kz + 1.2:
					break
				var p := Vector3(-SISA.x + 0.12, y, z)
				if ti < 2:  # limsapullot
					e.lierio(0.031, 0.031, 0.17, p + Vector3(0, 0.085, 0), c.darkened(0.25), Vector3.ZERO, 12)
					e.lierio(0.012, 0.028, 0.06, p + Vector3(0, 0.2, 0), c.darkened(0.25), Vector3.ZERO, 12)
					e.lierio(0.0135, 0.0135, 0.018, p + Vector3(0, 0.238, 0), Color(0.95, 0.94, 0.9), Vector3.ZERO, 12)
					e.lierio(0.0318, 0.0318, 0.06, p + Vector3(0, 0.1, 0), Color(0.96, 0.94, 0.88), Vector3.ZERO, 12)
					z += 0.07
				elif ti == 2:  # purkit
					e.lierio(0.045, 0.045, 0.13, p + Vector3(0, 0.065, 0), c, Vector3.ZERO, 14)
					e.lierio(0.047, 0.047, 0.02, p + Vector3(0, 0.14, 0), Color(0.85, 0.85, 0.86), Vector3.ZERO, 14)
					z += 0.1
				else:  # tupakka-askit pinoissa
					for k in 3:
						e.laatikko(Vector3(0.025, 0.086, 0.054), p + Vector3(0.03, 0.045 + k * 0.088, 0), c if k % 2 == 0 else c.lightened(0.06))
						e.laatikko(Vector3(0.001, 0.03, 0.05), p + Vector3(0.0432, 0.062 + k * 0.088, 0), Color(0.96, 0.95, 0.9))
					z += 0.06
			z += 0.02
		ti += 1
	e.valmis(self, "Kioskin tavarat")
	# Jäätelöarkku liukulasein ja tarroin
	var ja := Vector3(-8.3, 0, 0.62)
	S.osa(self, S.pehmuste(Vector3(0.95, 0.8, 0.62), 0.03), ja + Vector3(0, 0.45, 0), K.emali(Color(0.94, 0.95, 0.96)))
	S.laatikko(self, Vector3(0.9, 0.05, 0.56), ja + Vector3(0, 0.025, 0), B.mat(Color(0.12, 0.12, 0.13)))
	S.laatikko(self, Vector3(0.95, 0.045, 0.62), ja + Vector3(0, 0.865, 0), K.rosteri())
	for s: float in [-1.0, 1.0]:
		S.laatikko(self, Vector3(0.44, 0.012, 0.52), ja + Vector3(s * 0.21, 0.892 + 0.006 * s, 0), K.lasi(Color(0.75, 0.88, 0.95), 0.55))
	_kyltti("JÄÄTELÖÄ", ja + Vector3(0, 0.5, 0.33), ETEEN, Color(0.1, 0.35, 0.68), Color.WHITE, 0.17, 26)
	S.este(self, Vector3(0.95, 0.9, 0.62), ja + Vector3(0, 0.45, 0))
	# Seisomapöytä: kahvikupit ja tuhkakuppi
	var sp := Vector3(-6.5, 0, 1.75)
	S.aseta(self, Ravintola.poyta(0.34, 1.05, Color(0.78, 0.74, 0.64)), sp)
	var e2 := S.Era.new()
	Ravintola.kahvikuppi(e2, sp + Vector3(0.12, 1.052, 0.1), 60.0)
	Ravintola.kahvikuppi(e2, sp + Vector3(-0.15, 1.052, -0.05), 200.0, Color(0.96, 0.95, 0.92), false)
	Ravintola.tuhkakuppi(e2, sp + Vector3(0.05, 1.052, -0.16), 5)
	e2.valmis(self, "Seisomapoydan tavarat")
	_passikuvat(Vector3(-SISA.x, 0, 3.5))


## Passikuva-automaatti (takapinta seinässä, etu +X): sininen kotelo, verho, pyörivä jakkara, kuvaliuskat ja hintakyltti.
func _passikuvat(at: Vector3) -> void:
	var n := Node3D.new()
	n.name = "Passikuva-automaatti"
	S.aseta(self, n, at, VAS)
	var c := K.emali(Color(0.12, 0.3, 0.58))
	var vaalea := K.emali(Color(0.92, 0.91, 0.87))
	var w := 1.7
	var h := 2.0
	var d := 0.78
	S.laatikko(n, Vector3(w, h, 0.03), Vector3(0, h / 2.0, 0.015), vaalea)
	S.laatikko(n, Vector3(0.62, h, d), Vector3(w / 2.0 - 0.31, h / 2.0, d / 2.0), c)  # kamerakotelo
	S.laatikko(n, Vector3(0.04, h, d), Vector3(-w / 2.0 + 0.02, h / 2.0, d / 2.0), c)
	S.laatikko(n, Vector3(w, 0.06, d), Vector3(0, h - 0.03, d / 2.0), c)
	S.laatikko(n, Vector3(w, 0.05, d), Vector3(0, 0.025, d / 2.0), K.emali(Color(0.2, 0.2, 0.22)))
	S.laatikko(n, Vector3(w, 0.24, 0.03), Vector3(0, h - 0.12, d + 0.005), vaalea)
	var ky := B.sign_plate(n, "PASSIKUVAT 4 kpl · 20 mk", Color(0.95, 0.8, 0.15), Color(0.1, 0.12, 0.3), 0.17,
			24, Color(0.1, 0.12, 0.3), "cooper", {"laji": Kyltit.AKRYYLI, "ruuvit": 0.0, "hehku": 0.7})
	ky.position = Vector3(0, h - 0.12, d + 0.03)
	# Puoliksi vedetty verho, jakkara ja peililasi
	K.putki(n, Vector3(-w / 2.0 + 0.04, h - 0.28, d - 0.03), Vector3(w / 2.0 - 0.62, h - 0.28, d - 0.03), 0.01, K.kromi())
	var verho := S.osa(n, S._laskokset(0.5, 1.0), Vector3(-w / 2.0 + 0.31, h - 0.29, d - 0.03), K.kangas(Color(0.62, 0.16, 0.14), 5))
	verho.name = "Verho"
	S.osa(n, B.cyl(0.16, 0.16, 0.04, 24), Vector3(-0.28, 0.55, d / 2.0), Ravintola.musta(0.5))
	S.osa(n, B.cyl(0.022, 0.022, 0.5, 14), Vector3(-0.28, 0.29, d / 2.0), K.kromi())
	S.laatikko(n, Vector3(0.008, 0.4, 0.34), Vector3(w / 2.0 - 0.624, 1.25, d / 2.0), Ravintola.tummapeili())
	# Mallikuvat etupaneelissa: neljä liuskaa kasvosiluetein, rahareikä ja kuva-aukko
	var e := S.Era.new()
	for s in 3:
		for r in 4:
			var p := Vector3(w / 2.0 - 0.5 + s * 0.16, 1.55 - r * 0.115, d + 0.002)
			e.laatikko(Vector3(0.12, 0.108, 0.003), p, Color(0.95, 0.95, 0.93))
			e.laatikko(Vector3(0.1, 0.092, 0.001), p + Vector3(0, 0, 0.002), Color(0.6, 0.7, 0.8) if s != 1 else Color(0.72, 0.72, 0.72))
			e.pallo(0.019, p + Vector3(0, 0.01, 0.0025), Color(0.85, 0.66, 0.54) if s != 1 else Color(0.62, 0.62, 0.62), Vector3(1, 1.25, 0.06))
			e.pallo(0.022, p + Vector3(0, 0.022, 0.0021), [Color(0.3, 0.18, 0.1), Color(0.15, 0.15, 0.15), Color(0.78, 0.62, 0.3)][s], Vector3(1, 0.85, 0.06))
			e.laatikko(Vector3(0.062, 0.022, 0.001), p + Vector3(0, -0.034, 0.0028), [Color(0.62, 0.15, 0.15), Color(0.3, 0.3, 0.3), Color(0.15, 0.35, 0.3)][s])
	e.laatikko(Vector3(0.12, 0.09, 0.004), Vector3(w / 2.0 - 0.31, 1.0, d + 0.002), Color(0.7, 0.71, 0.73))
	e.laatikko(Vector3(0.006, 0.04, 0.002), Vector3(w / 2.0 - 0.31, 1.01, d + 0.005), Color(0.04, 0.04, 0.04))
	e.laatikko(Vector3(0.09, 0.2, 0.004), Vector3(w / 2.0 - 0.31, 0.72, d + 0.002), Color(0.05, 0.05, 0.06))
	e.valmis(n, "Mallikuvat")
	S.este(n, Vector3(w, h, d), Vector3(0, h / 2.0, d / 2.0))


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
				lokero_ovi.set_meta("liikkuu", true)
				lokero_ovi.position = Vector3(front - 0.012, y, z - LOKERO_W / 2.0 + 0.02)  # sarana -Z-reunassa
				add_child(lokero_ovi)
				parent = lokero_ovi
				at = Vector3(0, 0, LOKERO_W / 2.0 - 0.02)
			B.mesh(parent, B.boxm(Vector3(0.02, LOKERO_H - 0.04, LOKERO_W - 0.04)), at, door)
			B.mesh(parent, B.boxm(Vector3(0.006, 0.012, LOKERO_W - 0.12)), at + Vector3(-0.012, 0.16, 0), door.lightened(0.15))  # prässätty ura
			B.mesh(parent, B.boxm(Vector3(0.006, 0.012, LOKERO_W - 0.12)), at + Vector3(-0.012, -0.17, 0), door.darkened(0.1))
			var plate := B.sign_plate(parent, str(n), brass, Color(0.12, 0.1, 0.06), 0.1, 28, brass.darkened(0.3), "virallinen", {"laji": Kyltit.MESSINKI})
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
	_lokero_kuori.set_meta("liikkuu", true)
	add_child(_lokero_kuori)
	B.mesh(_lokero_kuori, B.boxm(Vector3(0.012, 0.12, 0.23)), Vector3.ZERO, Color(0.86, 0.76, 0.55))
	B.mesh(_lokero_kuori, B.boxm(Vector3(0.004, 0.035, 0.23)), Vector3(-0.007, 0.04, 0), Color(0.78, 0.68, 0.47))  # läppä
	_lokero_paketti = Node3D.new()
	_lokero_paketti.position = Vector3(LOKERO_X - 0.03, y14 - LOKERO_H / 2.0 + 0.09, z14 - 0.02)
	_lokero_paketti.set_meta("liikkuu", true)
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
	var lk := B.sign_plate(self, "SÄILYTYSLOKEROT", Color(0.3, 0.32, 0.34), Color.WHITE, 0.2, 30, Color.WHITE, "virallinen", {"ruuvit": 0.0, "kuluma": 0.1})
	lk.position = Vector3(SISA.x - 0.02, 2.5, (z_lo + z_hi) / 2.0)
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
	kiosk_seller.position = Vector3(-8.22, 0, -1.6)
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
