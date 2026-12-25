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
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Walker := preload("res://scripts/player_walker.gd")
const Pose := preload("res://scripts/pose.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Ravintola := preload("res://scripts/ravintola.gd")
const Muoto := preload("res://scripts/muoto.gd")

const HALF := Vector2(10.0, 6.5)
const WALL_H := 3.6
const SISA := Vector2(HALF.x - 0.02, HALF.y - 0.02)  # seinien sisäpinnat
const ETEEN := Vector3(0, 0, 1)
const VAS := Vector3(1, 0, 0)  # vasemman seinän etu huoneeseen
const OIK := Vector3(-1, 0, 0)
const TISKI_Y := 1.055
const LAMINAATTI := Color(0.7, 0.71, 0.69)
const FLOOR := Color(0.33, 0.38, 0.45)  # harmaansininen neulahuopa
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
const CLS_SISA := Vector2(CLS_HALF.x - 0.1, CLS_HALF.y - 0.1)  # luokan seinien sisäpinnat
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
var _ikkunat: Array = []
var _kello: Node3D
var _luokan_kello: Node3D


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
	_build_classroom()
	S.yhdista(self)  # ennen hahmoja
	_build_people()
	_build_kurssilaiset()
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
	S.paivita_taivas(_ikkunat, S.kello_min(self))
	for k: Node3D in [_kello, _luokan_kello]:
		S.aseta_kello(k, S.kello_min(self))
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

## Paikka seinällä kyltille: levyn takapinta seinää vasten. mitta = levyn mittakaava (sign_plate: 1 px = 5 mm).
func _kyltti(p: Node3D, teksti: String, pos: Vector3, etu: Vector3, bg: Color, fg: Color, h := 0.2, koko := 30, mitta := 1.0, reuna := Color.WHITE) -> Node3D:
	# Vaalea pohja on pahvi- tai paperilappu, värillinen maalattu opaste.
	var lappu := bg.get_luminance() > 0.6 and koko < 30
	var k := B.sign_plate(p, teksti, bg, fg, h, koko, reuna, "virallinen",
		{"laji": Kyltit.PAPERI if lappu else Kyltit.PELTI, "ruuvit": 0.0, "kuluma": 0.2})
	Kyltit.skaalaa(k, mitta)
	k.rotation.y = atan2(etu.x, etu.z)
	k.position = pos + etu * Kyltit.seinasta(k)
	return k


func _build_room() -> void:
	# Valkoiseksi maalattu tiili, sinertävä neulahuopa ja takaseinällä ylhäällä punapuitteinen ikkunanauha (kuten julkisivussa).
	var seinat := K.tapetti(WALL, WALL.darkened(0.05), WALL.darkened(0.12), 5, 0.27, 0.12)
	var ikk: Array = []
	for k in 7:
		var wx := -8.0 + k * 2.6
		if absf(wx - BOOK_POS.x) > 1.8:  # kotiseutuhyllyn kohdalla seinä on umpinainen
			ikk.append(wx)
	var dx: float = spots.ovi[0].x
	S.huone(self, SISA, WALL_H, K.lattia(7, FLOOR, FLOOR.darkened(0.1), 0.5), seinat, {
		"taka": ikk.map(func(x: float) -> Array: return [x + SISA.x - 0.95, x + SISA.x + 0.95, 2.55, 3.45]),
		"vasen": [[1.0 + SISA.y - 0.5, 1.0 + SISA.y + 0.5, 0.0, 2.1]],
		"etu": [[dx + SISA.x - 1.1, dx + SISA.x + 1.1, 0.0, 0.0]]}, BIRCH_D)
	for x: float in ikk:
		_ikkunat.append(S.aseta(self, S.ikkuna(1.9, 0.9, 2, 1, RED, {"lauta": false}), Vector3(x, 2.55, -SISA.y)))
	for x: float in [-5.4, 2.4]:
		S.aseta(self, K.patteri(1.5), Vector3(x, 0, -SISA.y))
	# Neulahuovan saumat ja sisääntulon klinkkerialue messinkilistoineen. Laatan pinta jää kuramaton (12 mm) alle.
	var e := S.Era.new()
	for ix in 9:
		e.laatikko(Vector3(0.012, 0.004, SISA.y * 2.0), Vector3(-8.0 + ix * 2.0, 0.001, 0), FLOOR.darkened(0.22))
	S.pinta(self, Vector3(4.3, 0.006, 2.5), Vector3(-SISA.x + 2.15, 0.003, SISA.y - 1.25), K.lattia(4, Color(0.47, 0.27, 0.2), Color(0.42, 0.24, 0.18), 0.22))
	e.laatikko(Vector3(4.32, 0.016, 0.03), Vector3(-SISA.x + 2.16, 0.008, SISA.y - 2.5), Color(0.72, 0.6, 0.34))
	e.laatikko(Vector3(0.03, 0.016, 2.5), Vector3(-SISA.x + 4.31, 0.008, SISA.y - 1.25), Color(0.72, 0.6, 0.34))
	e.valmis(self, "Saumat")
	S.aseta(self, S.etuovi(2.2, BIRCH_D, "ULOS"), Vector3(dx, 0, SISA.y), Vector3(0, 0, -1))
	_kyltti(self, "KAINUUN MAAKUNTAKIRJASTO", Vector3(-3.0, 2.12, -SISA.y), ETEEN, KIRJASTO_BLUE, Color.WHITE, 0.3, 46, 0.8)
	# Aulan seinä: ilmoitustaulu, esitteet, kello, naulakko ja sammutin.
	S.aseta(self, S.ilmoitustaulu(Vector2(1.3, 0.85), 21, "TAPAHTUMIA"), Vector3(-SISA.x, 1.6, 3.0), VAS)
	S.aseta(self, S.esiteteline(3, 4, 9), Vector3(-SISA.x, 1.35, 4.35), VAS)
	S.aseta(self, K.naulakko(5, Color(0.42, 0.3, 0.2), BIRCH_D), Vector3(-SISA.x, 1.65, 5.6), VAS)
	S.aseta(self, S.sammutin(), Vector3(-SISA.x, 0.55, 0.05), VAS)
	_kello = S.kello(0.19, S.kello_min(self), RED)
	S.aseta(self, _kello, Vector3(-SISA.x, 2.75, 3.0), VAS)
	S.aseta(self, S.tietojuliste("LUE HYVÄ KIRJA", 7, Color(0.95, 0.86, 0.55), Color(0.7, 0.18, 0.14), Vector2(0.6, 0.84)), Vector3(-6.0 + 1.0, 1.65, -SISA.y))
	# Valaistus: tasainen loisteputkivalo, putket seinillä.
	for q: Array in [[Vector3(-SISA.x, 2.75, -2.1), VAS], [Vector3(SISA.x, 2.8, -0.6), OIK], [Vector3(SISA.x, 2.8, 1.6), OIK], [Vector3(BOOK_POS.x, 2.75, -SISA.y), ETEEN]]:
		S.aseta(self, S.loisteputki(1.25), q[0], q[1])
	for lx: float in [-7.0, -2.5, 2.0, 6.5]:
		for lz: float in [-3.0, 2.0]:
			S.valo(self, Vector3(lx, WALL_H - 0.4, lz), Color(1.0, 0.985, 0.95), 0.42, 7.0)
	for q: Array in [[Vector3(-1.2, 0, -5.9), 0, 1.75, 3], [Vector3(9.3, 0, 5.8), 1, 1.6, 5], [Vector3(-9.45, 0, 2.0), 0, 1.5, 8]]:
		S.aseta(self, S.lattiakasvi(q[1], q[2], q[3], Color(0.72, 0.4, 0.26)), q[0])


## Koivupöytä neljällä jalalla: kansi, sarjat ja reunalista. Kannen yläpinta = h, etu +Z.
func _poyta(p: Node3D, koko: Vector2, h: float, pos: Vector3, etu := Vector3(0, 0, 1), tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Poyta"
	S.puu(n, Vector3(koko.x, 0.03, koko.y), Vector3(0, h - 0.015, 0), BIRCH, Vector3.ZERO, 0.4)
	for s: float in [-1.0, 1.0]:
		S.puu(n, Vector3(koko.x, 0.034, 0.012), Vector3(0, h - 0.016, s * (koko.y / 2.0 + 0.005)), BIRCH_D)
		S.puu(n, Vector3(0.012, 0.034, koko.y + 0.02), Vector3(s * (koko.x / 2.0 + 0.005), h - 0.016, 0), BIRCH_D)
		S.puu(n, Vector3(koko.x - 0.12, 0.07, 0.02), Vector3(0, h - 0.065, s * (koko.y / 2.0 - 0.07)), BIRCH_D)
		for t: float in [-1.0, 1.0]:
			S.puu(n, Vector3(0.05, h - 0.03, 0.05), Vector3(s * (koko.x / 2.0 - 0.06), (h - 0.03) / 2.0, t * (koko.y / 2.0 - 0.06)), BIRCH)
	if tormays:
		S.este(n, Vector3(koko.x, h, koko.y), Vector3(0, h / 2.0, 0))
	return S.aseta(p, n, pos, etu)


## Yksittäinen kirja erään: kannet, sivut ja selkä. xf = kirjan keskipiste, x = leveys, y = paksuus, z = korkeus (selkä -x).
func _kirja(e: S.Era, xf: Transform3D, lev: float, paks: float, kork: float, c: Color) -> void:
	e.b.add(B.boxm(Vector3(lev - 0.012, paks - 0.007, kork - 0.012)), xf, Color(0.94, 0.91, 0.82))
	for s: float in [-1.0, 1.0]:
		e.b.add(B.boxm(Vector3(lev, 0.0035, kork)), xf * Transform3D(Basis.IDENTITY, Vector3(0, s * (paks / 2.0 - 0.00175), 0)), c)
	e.b.add(B.boxm(Vector3(0.004, paks, kork)), xf * Transform3D(Basis.IDENTITY, Vector3(-lev / 2.0, 0, 0)), c.darkened(0.1))
	e.b.add(B.boxm(Vector3(lev * 0.62, 0.0008, kork * 0.13)), xf * Transform3D(Basis.IDENTITY, Vector3(0, paks / 2.0 + 0.0003, -kork * 0.25)), c.lightened(0.6))
	e.b.add(B.boxm(Vector3(lev * 0.5, 0.0008, kork * 0.3)), xf * Transform3D(Basis.IDENTITY, Vector3(0, paks / 2.0 + 0.0003, kork * 0.14)), c.lerp(Color(0.9, 0.7, 0.4), 0.45))


## Lainaustiski aulassa: koivuinen kulmatiski ja harmaa laminaattikansi, kortit, eräpäiväleimasin, pääte virkailijalle,
## palautuskärry, varaushylly ja kyltti LAINAUS · PALAUTUS tolppien varassa.
func _build_desk() -> void:
	var cz := 1.6
	S.este(self, Vector3(4.0, 1.0, 0.7), Vector3(-3.4, 0.5, cz))
	S.este(self, Vector3(0.7, 1.0, 1.8), Vector3(-1.7, 0.5, cz - 1.25))
	_tiskin_osa(4.0, Vector3(-3.4, 0, cz), ETEEN)
	_tiskin_osa(1.8, Vector3(-1.7, 0, cz - 1.25), VAS)
	var lam := K.emali(LAMINAATTI)
	S.laatikko(self, Vector3(4.2, 0.04, 0.85), Vector3(-3.375, TISKI_Y - 0.02, cz + 0.02), lam)
	S.laatikko(self, Vector3(0.85, 0.04, 1.83), Vector3(-1.7, TISKI_Y - 0.02, cz - 1.32), lam)
	S.puu(self, Vector3(4.22, 0.05, 0.02), Vector3(-3.375, TISKI_Y - 0.022, cz + 0.455), BIRCH)
	S.puu(self, Vector3(0.02, 0.05, 2.7), Vector3(-1.265, TISKI_Y - 0.022, cz - 0.88), BIRCH)
	var y := TISKI_Y
	S.aseta(self, S.paate(), Vector3(-4.6, y, cz + 0.12), Vector3(0, 0, -1))
	var e := S.Era.new()
	# Leimasintyyny, eräpäiväleimasin ja leimasinkaruselli.
	e.laatikko(Vector3(0.13, 0.018, 0.09), Vector3(-3.75, y + 0.009, cz + 0.02), Color(0.2, 0.21, 0.23))
	e.laatikko(Vector3(0.11, 0.004, 0.07), Vector3(-3.75, y + 0.019, cz + 0.02), Color(0.16, 0.14, 0.42))
	e.laatikko(Vector3(0.05, 0.02, 0.025), Vector3(-3.6, y + 0.01, cz + 0.03), Color(0.12, 0.1, 0.1))
	e.lierio(0.008, 0.011, 0.035, Vector3(-3.6, y + 0.037, cz + 0.03), Color(0.5, 0.3, 0.15))
	e.pallo(0.015, Vector3(-3.6, y + 0.064, cz + 0.03), Color(0.5, 0.3, 0.15))
	e.lierio(0.05, 0.055, 0.012, Vector3(-3.4, y + 0.006, cz - 0.1), Color(0.2, 0.2, 0.22), Vector3.ZERO, 20)
	e.lierio(0.005, 0.005, 0.16, Vector3(-3.4, y + 0.085, cz - 0.1), Color(0.6, 0.6, 0.62))
	e.lierio(0.048, 0.048, 0.006, Vector3(-3.4, y + 0.14, cz - 0.1), Color(0.2, 0.2, 0.22), Vector3.ZERO, 20)
	for i in 6:
		var a := i * TAU / 6.0
		var q := Vector3(-3.4 + cos(a) * 0.044, y, cz - 0.1 + sin(a) * 0.044)
		e.lierio(0.006, 0.008, 0.05, q + Vector3(0, 0.112, 0), Color(0.55, 0.33, 0.17), Vector3.ZERO, 8)
		e.laatikko(Vector3(0.022, 0.014, 0.012), q + Vector3(0, 0.08, 0), Color(0.12, 0.1, 0.1), Vector3(0, -rad_to_deg(a), 0))
	# Lainauskortisto: puulaatikko, kortit ja aakkosliuskat.
	var kp := Vector3(-3.05, y, cz + 0.02)
	for s: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.012, 0.1, 0.36), kp + Vector3(s * 0.085, 0.05, 0), BIRCH_D)
		e.laatikko(Vector3(0.18, 0.1 if s > 0.0 else 0.07, 0.012), kp + Vector3(0, 0.05 if s > 0.0 else 0.035, -s * 0.18), BIRCH_D)
	e.laatikko(Vector3(0.17, 0.01, 0.35), kp + Vector3(0, 0.006, 0), BIRCH_D)
	for i in 30:
		var tab := i % 5 == 0
		var kc: Color = [Color(0.93, 0.6, 0.45), Color(0.6, 0.78, 0.55), Color(0.55, 0.7, 0.86)][int(i / 5) % 3] if tab else Color(0.95, 0.93, 0.86)
		e.laatikko(Vector3(0.15, 0.1, 0.002), kp + Vector3(0, 0.065, -0.15 + i * 0.0095), kc, Vector3(-9, 0, 0))
		if tab:
			e.laatikko(Vector3(0.03, 0.016, 0.002), kp + Vector3(-0.05 + int(i / 5) * 0.02, 0.122, -0.158 + i * 0.0095), kc, Vector3(-9, 0, 0))
	# Palautettujen pino, kyniä mukissa ja lappuja.
	var by := y
	for k in 4:
		var paks: float = [0.034, 0.042, 0.028, 0.036][k]
		_kirja(e, Transform3D(Basis(Vector3.UP, deg_to_rad([4.0, -7.0, 11.0, -3.0][k])), Vector3(-2.45, by + paks / 2.0, cz + 0.05)), 0.17, paks, 0.24,
			[Color(0.55, 0.16, 0.13), Color(0.18, 0.33, 0.5), Color(0.78, 0.66, 0.32), Color(0.24, 0.42, 0.28)][k])
		by += paks
	e.lierio(0.035, 0.03, 0.09, Vector3(-4.05, y + 0.045, cz + 0.22), Color(0.2, 0.36, 0.6), Vector3.ZERO, 16)
	for k in 5:
		e.lierio(0.0035, 0.0035, 0.14, Vector3(-4.05 + (k - 2) * 0.009, y + 0.1, cz + 0.22 + (k % 2) * 0.012), [Color(0.85, 0.65, 0.1), Color(0.1, 0.2, 0.6), Color(0.7, 0.1, 0.1), Color(0.1, 0.1, 0.1), Color(0.85, 0.65, 0.1)][k], Vector3(k * 3 - 6, 0, 12 - k * 6), 6)
	e.laatikko(Vector3(0.1, 0.022, 0.1), Vector3(-3.93, y + 0.011, cz + 0.05), Color(0.97, 0.9, 0.55), Vector3(0, 9, 0))
	e.valmis(self, "Tiskin tavarat")
	S.aseta(self, K.kasvi(true), Vector3(-1.72, y, cz + 0.1))
	S.aseta(self, S.lehtipino(4, 5), Vector3(-1.72, y, cz - 0.75), VAS)
	var jalka := S.puu(self, Vector3(0.46, 0.016, 0.07), Vector3(-2.02, y + 0.008, cz + 0.33), BIRCH_D)
	jalka.name = "Hiljaisuuskyltti"
	var hk := _kyltti(self, "Hiljaisuutta, olkaa hyvä", Vector3(-2.02, y + 0.052, cz + 0.33), ETEEN, Color(0.97, 0.96, 0.92), Color(0.2, 0.2, 0.2), 0.12, 24, 0.44, BIRCH_D)
	hk.rotation.x = -0.25
	# Kyltti tolppien varassa tiskin takana.
	var ks := _kyltti(self, "LAINAUS · PALAUTUS", Vector3(-3.4, 2.32, 0.4), ETEEN, KIRJASTO_BLUE, Color.WHITE, 0.24, 38, 0.9)
	var pw: float = ks.get_meta("width") * 0.45 - 0.05
	for s: float in [-1.0, 1.0]:
		K.putki(self, Vector3(-3.4 + s * pw, 0, 0.385), Vector3(-3.4 + s * pw, 2.44, 0.385), 0.016, K.kromi())
		S.osa(self, B.cyl(0.12, 0.13, 0.02, 20), Vector3(-3.4 + s * pw, 0.01, 0.385), K.emali(Color(0.2, 0.2, 0.22)))
	# Virkailijan tuoli ja varatut kirjat matalassa hyllyssä.
	_toimistotuoli(self, Vector3(-4.75, 0, 0.72), Vector3(0.3, 0, 1), Color(0.24, 0.32, 0.46), false)
	var vh := _shelf(Vector3(-4.4, 0, -0.55), 1.8, 0.0, [1.0], 2, 500)
	_kyltti(vh, "VARATUT", Vector3(0, 0.93, 0.15), ETEEN, Color(0.95, 0.94, 0.9), Color(0.2, 0.2, 0.22), 0.12, 24, 0.6, BIRCH_D)
	_palautuskarry(Vector3(-0.6, 0, cz + 0.6))


## Tiskin runko: sokkeli, koivulevyt saumoineen ja punainen lista kannen alla. Etu +Z asiakkaalle.
func _tiskin_osa(lev: float, pos: Vector3, etu: Vector3) -> void:
	var n := Node3D.new()
	n.name = "Tiski"
	S.laatikko(n, Vector3(lev - 0.04, 0.1, 0.6), Vector3(0, 0.05, 0), B.mat(Color(0.12, 0.12, 0.13)))
	S.puu(n, Vector3(lev, TISKI_Y - 0.14, 0.68), Vector3(0, 0.1 + (TISKI_Y - 0.14) / 2.0, 0), BIRCH_D)
	var kpl := roundi(lev / 0.66)
	var w := lev / kpl
	for i in kpl:
		S.puu(n, Vector3(w - 0.012, TISKI_Y - 0.24, 0.016), Vector3(-lev / 2.0 + (i + 0.5) * w, 0.11 + (TISKI_Y - 0.24) / 2.0, 0.343), BIRCH.darkened(0.03 * float(i % 2)))
	S.laatikko(n, Vector3(lev, 0.05, 0.02), Vector3(0, TISKI_Y - 0.075, 0.345), K.emali(RED))
	var e := S.Era.new()  # virkailijan puolella laatikot ja avohyllyt
	for i in kpl:
		var x := -lev / 2.0 + (i + 0.5) * w
		if i % 2 == 0:
			for r in 3:
				e.laatikko(Vector3(w - 0.03, 0.24, 0.016), Vector3(x, 0.25 + r * 0.26, -0.344), BIRCH)
				e.laatikko(Vector3(0.11, 0.012, 0.02), Vector3(x, 0.32 + r * 0.26, -0.36), Color(0.6, 0.6, 0.62))
		else:
			e.laatikko(Vector3(w - 0.03, 0.74, 0.004), Vector3(x, 0.52, -0.341), Color(0.3, 0.23, 0.15))
			e.laatikko(Vector3(w - 0.03, 0.02, 0.012), Vector3(x, 0.52, -0.345), BIRCH)
			e.laatikko(Vector3(w * 0.6, 0.1, 0.006), Vector3(x, 0.21, -0.344), Color(0.85, 0.83, 0.76))
	e.valmis(n, "Laatikot")
	S.aseta(self, n, pos, etu)


## Palautuskärry: teräsputkirunko, kaksi koivulevyä reunoineen, kääntyvät pyörät ja palautetut kirjat.
func _palautuskarry(c: Vector3) -> void:
	var n := Node3D.new()
	n.name = "Palautuskarry"
	var m := K.kromi()
	for sx: float in [-1.0, 1.0]:
		K.putkiketju(n, [Vector3(sx * 0.44, 0.08, -0.18), Vector3(sx * 0.44, 0.98, -0.18), Vector3(sx * 0.44, 1.02, -0.14), Vector3(sx * 0.44, 1.02, 0.14),
			Vector3(sx * 0.44, 0.98, 0.18), Vector3(sx * 0.44, 0.08, 0.18)], 0.013, m)
		for sz: float in [-1.0, 1.0]:
			S.osa(n, B.cyl(0.035, 0.035, 0.022, 16), Vector3(sx * 0.44, 0.036, sz * 0.18), B.mat(Color(0.1, 0.1, 0.1)), Vector3(90, 20, 0))
			S.osa(n, B.cyl(0.012, 0.012, 0.026, 10), Vector3(sx * 0.44, 0.036, sz * 0.18), K.rosteri(), Vector3(90, 20, 0))
			S.laatikko(n, Vector3(0.03, 0.03, 0.03), Vector3(sx * 0.44, 0.08, sz * 0.18), K.rosteri())
	var r := Kirjarivi.new()
	for ly: float in [0.3, 0.72]:
		S.puu(n, Vector3(0.9, 0.022, 0.4), Vector3(0, ly, 0), BIRCH)
		for sz: float in [-1.0, 1.0]:
			S.puu(n, Vector3(0.9, 0.05, 0.012), Vector3(0, ly + 0.02, sz * 0.2), BIRCH_D)
		r.rivi(Transform3D(Basis.IDENTITY, Vector3(0, ly + 0.011, 0.17)), 0.82, 7 + int(ly * 10.0))
	r.valmis(n)
	_kyltti(n, "PALAUTETUT", Vector3(0, 0.62, 0.21), ETEEN, Color(0.97, 0.9, 0.55), Color(0.15, 0.15, 0.15), 0.1, 20, 0.45, Color(0.5, 0.45, 0.2))
	S.este(n, Vector3(0.9, 0.9, 0.45), Vector3(0, 0.45, 0))
	S.aseta(self, n, c)


## Toimistotuoli (istuimen yläpinta 0,485, etu +Z): viisihaarainen jalka pyörineen, kaasujousi, kangasistuin ja selkänoja.
func _toimistotuoli(p: Node3D, pos: Vector3, etu: Vector3, c: Color, tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Toimistotuoli"
	var musta := B.mat(Color(0.1, 0.1, 0.11))
	for i in 5:
		var a := i * TAU / 5.0 + 0.3
		var d := Vector3(cos(a), 0, sin(a))
		K.putki(n, Vector3(0, 0.11, 0), d * 0.27 + Vector3(0, 0.065, 0), 0.016, musta, 6)
		S.osa(n, B.sphere(0.028, 10), d * 0.27 + Vector3(0, 0.028, 0), musta)
	S.osa(n, B.cyl(0.028, 0.032, 0.14, 12), Vector3(0, 0.17, 0), musta)
	S.osa(n, B.cyl(0.015, 0.015, 0.2, 10), Vector3(0, 0.33, 0), K.kromi())
	S.laatikko(n, Vector3(0.24, 0.025, 0.24), Vector3(0, 0.405, 0), musta)
	var km := K.kangas(c, 0, c.darkened(0.18), c.lightened(0.12), 0.012)
	S.laatikko(n, Vector3(0.44, 0.02, 0.42), Vector3(0, 0.425, 0), musta)
	S.laatikko(n, Vector3(0.46, 0.036, 0.44), Vector3(0, 0.451, 0), km)
	S.laatikko(n, Vector3(0.42, 0.016, 0.4), Vector3(0, 0.477, 0), km)
	K.putkiketju(n, [Vector3(0, 0.41, -0.1), Vector3(0, 0.42, -0.25), Vector3(0, 0.5, -0.285), Vector3(0, 0.86, -0.3)], 0.014, musta, 6)
	S.laatikko(n, Vector3(0.42, 0.36, 0.03), Vector3(0, 0.8, -0.262), km, Vector3(-3, 0, 0))
	S.laatikko(n, Vector3(0.37, 0.31, 0.012), Vector3(0, 0.8, -0.243), km, Vector3(-3, 0, 0))
	S.laatikko(n, Vector3(0.43, 0.37, 0.012), Vector3(0, 0.8, -0.28), musta, Vector3(-3, 0, 0))
	if tormays:
		S.este(n, Vector3(0.46, 0.5, 0.5), Vector3(0, 0.25, -0.05))
	return S.aseta(p, n, pos, etu)


## Korttiluettelo ja yleisöpääte vasemmalla seinällä: tamminen laatikosto messinkivetimin, sen vieressä pöydällä beige
## pääte vihreällä tekstillä (1991).
func _build_catalog() -> void:
	S.aseta(self, S.laatikosto(1.9, 1.3, 0.7, 6, 9, Color(0.62, 0.42, 0.24), true), Vector3(-SISA.x, 0, -2.9), VAS)
	var e := S.Era.new()
	for s: float in [-1.0, 1.0]:  # kansilista
		e.laatikko(Vector3(0.74, 0.03, 0.03), Vector3(-SISA.x + 0.36, 1.31, -2.9 + s * 0.95), Color(0.5, 0.32, 0.17))
	e.laatikko(Vector3(0.03, 0.03, 1.93), Vector3(-SISA.x + 0.7, 1.31, -2.9), Color(0.5, 0.32, 0.17))
	for k in 14:  # hakulappuja ja lyijykyniä kannella
		e.laatikko(Vector3(0.1, 0.0012, 0.075), Vector3(-9.45, 1.302 + k * 0.0013, -2.5), Color(0.96, 0.95, 0.9), Vector3(0, k * 3.0, 0))
	for k in 3:
		e.lierio(0.0035, 0.0035, 0.09, Vector3(-9.42 + k * 0.014, 1.305, -2.36), [Color(0.85, 0.6, 0.1), Color(0.6, 0.12, 0.1), Color(0.85, 0.6, 0.1)][k], Vector3(90, 20 + k * 14, 0), 6)
	e.valmis(self, "Laput")
	S.aseta(self, K.kasvi(false), Vector3(-9.72, 1.3, -3.6))
	_kyltti(self, "KORTTILUETTELO", Vector3(-SISA.x, 1.95, -2.9), VAS, Color(0.97, 0.96, 0.92), Color(0.2, 0.2, 0.2), 0.16, 28, 0.9, BIRCH_D)
	_kyltti(self, "Kortisto päättyi 1991.\nUudet kirjat: pääte", Vector3(-SISA.x, 1.58, -2.9), VAS, Color(0.97, 0.9, 0.55), Color(0.15, 0.15, 0.15), 0.1, 22, 0.42, Color(0.6, 0.52, 0.25))
	# Yleisöpääte.
	_poyta(self, Vector2(1.1, 0.7), 0.75, Vector3(-SISA.x + 0.36, 0, -1.2), VAS)
	S.aseta(self, S.paate(Color(0.45, 1.0, 0.5), "KAJAANIN KAUPUNGINKIRJASTO\n\n1 Tekijä\n2 Nimeke\n3 Aihe\n\nHAKU: _"), Vector3(-SISA.x + 0.28, 0.75, -1.2), VAS)
	S.aseta(self, K.jakkara(BIRCH), Vector3(-8.75, 0, -1.25))
	_kyltti(self, "YLEISÖPÄÄTE", Vector3(-SISA.x, 1.95, -1.2), VAS, KIRJASTO_BLUE, Color.WHITE, 0.16, 28, 0.9)
	_kyltti(self, "HAKUOHJE\n1. Valitse numero\n2. Kirjoita sana\n3. Paina ENTER", Vector3(-SISA.x, 1.5, -1.2), VAS, Color(0.97, 0.97, 0.94), Color(0.15, 0.15, 0.2), 0.1, 20, 0.36, Color(0.6, 0.6, 0.6))


## Kirjarivit yhtenä verkkona: selkämykset vierekkäin (pyöristys sävyllä), signumtarra, nimiö ja kultaraidat, sarjoja, nojaavia
## kirjoja, pinoja ja aukkoja. Vain näkyvät pinnat: selkä, sivut ja yläreuna.
class Kirjarivi:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()

	const VARIT := [Color(0.5, 0.13, 0.11), Color(0.14, 0.24, 0.42), Color(0.16, 0.34, 0.22), Color(0.72, 0.6, 0.3), Color(0.86, 0.83, 0.75), Color(0.34, 0.21, 0.13),
		Color(0.15, 0.15, 0.18), Color(0.66, 0.38, 0.16), Color(0.4, 0.24, 0.36), Color(0.5, 0.6, 0.68), Color(0.8, 0.79, 0.74), Color(0.3, 0.42, 0.45), Color(0.58, 0.45, 0.33)]

	## Nelikulmio, kulmat vastapäivään edestä katsottuna.
	func neli(xf: Transform3D, a: Vector3, b: Vector3, cc: Vector3, d: Vector3, vari: Color) -> void:
		var qa := xf * a
		var qb := xf * b
		var qc := xf * cc
		var qd := xf * d
		var nn := (qb - qa).cross(qc - qa).normalized()
		v.append_array([qa, qc, qb, qa, qd, qc])
		for i in 6:
			n.append(nn)
			c.append(vari)

	## Kirja: xf = selän alareunan keskikohta, x oikealle, y ylös, z selästä ulos.
	func kirja(xf: Transform3D, w: float, h: float, d: float, vari: Color, koriste: int, tarra := true) -> void:
		var x := w / 2.0
		var r := x * 0.62
		neli(xf, Vector3(-x, 0, -0.004), Vector3(-r, 0, 0), Vector3(-r, h, 0), Vector3(-x, h, -0.004), vari.darkened(0.28))
		neli(xf, Vector3(-r, 0, 0), Vector3(r, 0, 0), Vector3(r, h, 0), Vector3(-r, h, 0), vari)
		neli(xf, Vector3(r, 0, 0), Vector3(x, 0, -0.004), Vector3(x, h, -0.004), Vector3(r, h, 0), vari.darkened(0.2))
		neli(xf, Vector3(-x, h, -0.004), Vector3(x, h, -0.004), Vector3(x, h, -d), Vector3(-x, h, -d), Color(0.88, 0.84, 0.74))
		neli(xf, Vector3(-x, 0, -d), Vector3(-x, 0, -0.004), Vector3(-x, h, -0.004), Vector3(-x, h, -d), vari.darkened(0.1))
		neli(xf, Vector3(x, 0, -0.004), Vector3(x, 0, -d), Vector3(x, h, -d), Vector3(x, h, -0.004), vari.darkened(0.1))
		var z := 0.0008
		if tarra:
			neli(xf, Vector3(-x * 0.78, 0.018, z), Vector3(x * 0.78, 0.018, z), Vector3(x * 0.78, 0.046, z), Vector3(-x * 0.78, 0.046, z), Color(0.95, 0.94, 0.88))
			neli(xf, Vector3(-x * 0.5, 0.034, z * 2.0), Vector3(x * 0.5, 0.034, z * 2.0), Vector3(x * 0.5, 0.038, z * 2.0), Vector3(-x * 0.5, 0.038, z * 2.0), Color(0.25, 0.25, 0.28))
		var kulta := Color(0.86, 0.72, 0.38) if vari.get_luminance() < 0.45 else Color(0.25, 0.2, 0.2)
		match koriste:
			0:  # pystyteksti
				neli(xf, Vector3(-x * 0.2, h * 0.36, z), Vector3(x * 0.2, h * 0.36, z), Vector3(x * 0.2, h * 0.86, z), Vector3(-x * 0.2, h * 0.86, z), kulta)
			1:  # kultaraidat ja nimiökenttä
				for y: float in [0.6, 0.86]:
					neli(xf, Vector3(-x * 0.9, h * y, z), Vector3(x * 0.9, h * y, z), Vector3(x * 0.9, h * y + 0.004, z), Vector3(-x * 0.9, h * y + 0.004, z), kulta)
				neli(xf, Vector3(-x * 0.55, h * 0.68, z), Vector3(x * 0.55, h * 0.68, z), Vector3(x * 0.55, h * 0.8, z), Vector3(-x * 0.55, h * 0.8, z), kulta)
			2:  # toisenvärinen yläosa
				neli(xf, Vector3(-x * 0.96, h * 0.72, z), Vector3(x * 0.96, h * 0.72, z), Vector3(x * 0.96, h * 0.93, z), Vector3(-x * 0.96, h * 0.93, z), vari.lightened(0.45))

	## Rivi pituudelle pit (keskellä xf, x rivin suunta, z ulos). laji 0 kirjat, 1 videokasetit, 2 kuvakirjat.
	func rivi(xf: Transform3D, pit: float, siemen: int, laji := 0) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = siemen * 7919 + 13
		var x := -pit / 2.0
		var loppu := pit / 2.0
		if rng.randf() < 0.35:
			loppu -= rng.randf_range(0.05, 0.22) * pit
		var sarja := 0
		var w := 0.03
		var h := 0.22
		var d := 0.16
		var vari := Color.WHITE
		var kor := 0
		while x < loppu - 0.012:
			if sarja > 0:
				sarja -= 1
			elif laji == 1:
				w = 0.027
				h = 0.19
				d = 0.11
				vari = Color.from_hsv(rng.randf(), rng.randf_range(0.0, 0.7), rng.randf_range(0.12, 0.75))
				kor = rng.randi() % 3
			else:
				if rng.randf() < 0.05 and laji == 0:
					sarja = rng.randi_range(4, 11)
				w = rng.randf_range(0.016, 0.052) if laji == 0 else rng.randf_range(0.008, 0.018)
				h = rng.randf_range(0.18, 0.285) if laji == 0 else rng.randf_range(0.2, 0.3)
				d = h * rng.randf_range(0.66, 0.74)
				vari = VARIT[rng.randi() % VARIT.size()] if laji == 0 else Color.from_hsv(rng.randf(), rng.randf_range(0.45, 0.8), rng.randf_range(0.55, 0.95))
				vari = vari.lightened(rng.randf_range(0.0, 0.12)).darkened(rng.randf_range(0.0, 0.12))
				kor = rng.randi() % 4 if laji == 0 else 3
			if x + w > loppu:
				break
			if sarja == 0 and laji == 0:
				var t := rng.randf()
				if t < 0.02 and x + h * 0.32 + w < loppu:  # aukko, johon kirja nojaa
					var a := rng.randf_range(0.14, 0.26)
					var p := Vector3(x + h * sin(a), 0, rng.randf_range(-0.012, 0.0))
					kirja(xf * Transform3D(Basis(Vector3.BACK, a), p + Vector3(w / 2.0 * cos(a), w / 2.0 * sin(a), 0)), w, h, d, vari, kor)
					x += h * sin(a) + w * cos(a) + 0.004
					continue
				if t < 0.032 and x + 0.27 < loppu:  # makaava pino
					var y := 0.0
					for i in rng.randi_range(2, 4):
						var ph := rng.randf_range(0.2, 0.26)
						var pw := rng.randf_range(0.022, 0.045)
						kirja(xf * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(x + ph + rng.randf_range(0.0, 0.01), y + pw / 2.0, 0)), pw, ph, 0.16, VARIT[rng.randi() % VARIT.size()], 0, false)
						y += pw
					x += 0.28
					continue
			kirja(xf * Transform3D(Basis.IDENTITY, Vector3(x + w / 2.0, 0, rng.randf_range(-0.018, 0.0) if sarja == 0 else -0.004)), w - 0.0015, h, d, vari, kor, laji < 2)
			x += w
		if loppu < pit / 2.0 - 0.03:  # metallinen kirjatuki
			neli(xf, Vector3(loppu + 0.006, 0, -0.03), Vector3(loppu + 0.006, 0, -0.13), Vector3(loppu + 0.006, 0.15, -0.13), Vector3(loppu + 0.006, 0.15, -0.03), Color(0.5, 0.52, 0.55))

	func valmis(p: Node3D, nimi := "Kirjat") -> void:
		if v.is_empty():
			return
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var mi := MeshInstance3D.new()
		mi.name = nimi
		mi.mesh = am
		mi.material_override = B.vcol_srgb_mat()
		p.add_child(mi)


const SHELF_D := 0.3  # hyllyn syvyys yhdeltä puolelta
const SHELF_STEP := 0.36  # hyllyvälit


## Avoin koivuhylly: takalevy, päädyt, kansi, sokkeli, välipystyt metrin välein ja hyllylevyt, joiden reunassa on luokkalaput;
## kirjat levyillä selkä ulospäin. Paikallinen +Z on etupuoli (sides [1]), kaksipuolisessa [1, -1] myös takapuoli. rot_deg
## kääntää koko hyllyn y-akselin ympäri. Törmäys yhtenä laatikkona hyllyn ulkomittojen mukaan. skip(lv, side) palauttaa
## [alku, loppu] -välin (x), joka jätetään kirjoista tyhjäksi (kotiseutuhyllyn esillä oleva kirja), tai tyhjän taulukon.
## laji: Kirjarivi.rivi (0 kirjat, 1 videot, 2 kuvakirjat).
func _shelf(c: Vector3, L: float, rot_deg: float, sides: Array, levels: int, seed_i: int, skip := Callable(), laji := 0) -> Node3D:
	var root := Node3D.new()
	root.name = "Hylly"
	root.position = c
	root.rotation_degrees.y = rot_deg
	add_child(root)
	var H := 0.1 + levels * SHELF_STEP + 0.04
	var zmin := -SHELF_D if -1.0 in sides else -0.02
	var zmax := SHELF_D if 1.0 in sides else 0.02
	var zk := (zmin + zmax) / 2.0
	S.puu(root, Vector3(L, H - 0.02, 0.018), Vector3(0, H / 2.0, 0), BIRCH_D)
	for ex: float in [-L / 2.0, L / 2.0]:
		S.puu(root, Vector3(0.032, H, zmax - zmin), Vector3(ex, H / 2.0, zk), BIRCH)
	S.puu(root, Vector3(L + 0.06, 0.032, zmax - zmin + 0.02), Vector3(0, H + 0.012, zk), BIRCH)
	var e := S.Era.new()
	var r := Kirjarivi.new()
	var jako := maxi(1, roundi(L / 1.05))
	var osa := L / jako
	for side: float in sides:
		var zc := side * SHELF_D / 2.0
		e.laatikko(Vector3(L, 0.1, 0.02), Vector3(0, 0.05, side * (SHELF_D - 0.03)), Color(0.24, 0.2, 0.17))  # sokkeli
		for j in range(1, jako):
			e.laatikko(Vector3(0.022, H - 0.12, SHELF_D - 0.012), Vector3(-L / 2.0 + j * osa, 0.1 + (H - 0.12) / 2.0, zc - side * 0.006), BIRCH.darkened(0.05))
		var kaanto := Basis.IDENTITY if side > 0.0 else Basis(Vector3.UP, PI)
		for lv in levels:
			var y := 0.1 + lv * SHELF_STEP
			e.laatikko(Vector3(L, 0.022, SHELF_D - 0.012), Vector3(0, y, zc - side * 0.006), BIRCH.darkened(0.03 * float(lv % 2)))
			e.laatikko(Vector3(L - 0.03, 0.028, 0.012), Vector3(0, y, side * (SHELF_D - 0.006)), BIRCH_D)
			var gap: Array = skip.call(lv, side) if skip.is_valid() else []
			for j in jako:
				var x0 := -L / 2.0 + j * osa + 0.022
				var x1 := x0 + osa - 0.044
				e.laatikko(Vector3(0.1, 0.02, 0.002), Vector3(x0 + 0.1, y, side * (SHELF_D + 0.0012)), Color(0.96, 0.95, 0.88))  # luokkalappu
				e.laatikko(Vector3(0.06, 0.005, 0.001), Vector3(x0 + 0.1, y, side * (SHELF_D + 0.0026)), Color(0.2, 0.2, 0.25))
				var valit := [[x0, x1]]
				if not gap.is_empty() and gap[0] > x0 and gap[1] < x1:
					valit = [[x0, gap[0]], [gap[1], x1]]
				for k in valit.size():
					var va: Array = valit[k]
					r.rivi(Transform3D(kaanto, Vector3((va[0] + va[1]) / 2.0, y + 0.011, side * (SHELF_D - 0.035))), va[1] - va[0], seed_i + lv * 31 + j * 7 + k * 3 + (500 if side < 0.0 else 0), laji)
	e.valmis(root, "Hyllylevyt")
	r.valmis(root)
	S.este(root, Vector3(L + 0.04, H, zmax - zmin), Vector3(0, H / 2.0, zk))
	return root


## Kyltti hyllyn päällä kahdella jalalla, teksti molemmin puolin.
func _hyllykyltti(p: Node3D, teksti: String, y: float, bg := KIRJASTO_BLUE, fg := Color.WHITE, mitta := 0.8) -> void:
	var k := _kyltti(p, teksti, Vector3(0, y + 0.2, 0), ETEEN, bg, fg, 0.18, 30, mitta)
	k.position.z = 0.0
	var w: float = k.get_meta("width") * mitta * 0.32
	for s: float in [-1.0, 1.0]:
		K.putki(p, Vector3(s * w, y, 0), Vector3(s * w, y + 0.14, 0), 0.007, K.kromi(), 6)


## Hyllyrivit oikealla: kaksipuoliset koivuhyllyt (5 hyllylevyä) kahdessa rivissä, luokkakyltit päällä ja päädyissä; seinällä
## videot ja musiikki, sen vieressä levylaari ja kuuntelupöytä; edessä lastenosasto; huonekasvit.
func _build_shelves() -> void:
	var rows := [[Vector3(3.0, 0, -0.6), "KAUNOKIRJALLISUUS", "84\nROMAANIT\nRUNOT"], [Vector3(3.0, 0, 2.6), "TIETOKIRJALLISUUS", "1–9\nTIETO-\nKIRJAT"]]
	for ri in rows.size():
		var L := 7.0
		var h := _shelf(rows[ri][0], L, 0.0, [1.0, -1.0], 5, 100 + ri * 20)
		_hyllykyltti(h, rows[ri][1], 1.965)
		_kyltti(h, rows[ri][2], Vector3(-L / 2.0 - 0.017, 1.45, 0), OIK, KIRJASTO_BLUE, Color.WHITE, 0.16, 26, 0.55)
	_shelf(Vector3(SISA.x, 0, 0.5), 4.0, -90.0, [1.0], 5, 200, Callable(), 1)
	_kyltti(self, "MUSIIKKI · VIDEOT", Vector3(SISA.x, 2.3, 0.5), OIK, KIRJASTO_BLUE, Color.WHITE, 0.2, 34, 0.9)
	_levylaari(Vector3(SISA.x - 0.32, 0, -2.9), OIK)
	_kuuntelupoyta(Vector3(SISA.x - 0.27, 0, -4.5))
	_build_lapset()


## Levylaari: koivulaatikko jaloilla ja äänilevyt kolmessa sarakkeessa kannet eteenpäin.
func _levylaari(pos: Vector3, etu: Vector3) -> void:
	var n := Node3D.new()
	n.name = "Levylaari"
	var e := S.Era.new()
	for s: float in [-1.0, 1.0]:
		S.puu(n, Vector3(0.025, 0.42, 0.6), Vector3(s * 0.56, 0.64, 0), BIRCH)
		S.puu(n, Vector3(1.1, 0.42 if s < 0.0 else 0.26, 0.025), Vector3(0, 0.64 if s < 0.0 else 0.56, s * 0.3), BIRCH)
		for t: float in [-1.0, 1.0]:
			S.puu(n, Vector3(0.05, 0.45, 0.05), Vector3(s * 0.52, 0.225, t * 0.26), BIRCH_D)
	S.puu(n, Vector3(1.1, 0.02, 0.58), Vector3(0, 0.44, 0), BIRCH_D)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for s in 3:
		var x := -0.36 + s * 0.36
		e.laatikko(Vector3(0.012, 0.36, 0.56), Vector3(x + 0.18, 0.63, 0), BIRCH_D)
		for i in 17:
			var z := -0.24 + i * 0.026
			var c := Color.from_hsv(rng.randf(), rng.randf_range(0.1, 0.7), rng.randf_range(0.25, 0.9))
			e.laatikko(Vector3(0.315, 0.315, 0.004), Vector3(x, 0.615 + rng.randf_range(0.0, 0.015), z), c, Vector3(-14, 0, 0))
			if i == 16:  # etummaisen kansi
				var kb := Basis(Vector3.RIGHT, deg_to_rad(-14.0))
				e.laatikko(Vector3(0.26, 0.05, 0.001), Vector3(x, 0.622, z) + kb * Vector3(0, 0.11, 0.003), c.lightened(0.6), Vector3(-14, 0, 0))
				e.lierio(0.075, 0.075, 0.001, Vector3(x, 0.622, z) + kb * Vector3(0, -0.03, 0.003), Color(0.08, 0.08, 0.09), Vector3(76, 0, 0), 24)
				e.lierio(0.028, 0.028, 0.001, Vector3(x, 0.622, z) + kb * Vector3(0, -0.03, 0.004), c.lightened(0.4), Vector3(76, 0, 0), 18)
	e.valmis(n, "Levyt")
	_kyltti(n, "ÄÄNILEVYT", Vector3(0, 0.56, 0.313), ETEEN, KIRJASTO_BLUE, Color.WHITE, 0.12, 22, 0.55)
	S.este(n, Vector3(1.16, 0.9, 0.62), Vector3(0, 0.45, 0))
	S.aseta(self, n, pos, etu)


## Kuuntelupöytä: levysoitin, vahvistin ja kuulokkeet, tuoli edessä.
func _kuuntelupoyta(pos: Vector3) -> void:
	var n := _poyta(self, Vector2(1.1, 0.5), 0.72, pos, OIK)
	var y := 0.72
	S.puu(n, Vector3(0.44, 0.08, 0.36), Vector3(-0.24, y + 0.05, 0), Color(0.36, 0.22, 0.13))
	S.laatikko(n, Vector3(0.42, 0.012, 0.34), Vector3(-0.24, y + 0.096, 0), K.rosteri())
	S.osa(n, B.cyl(0.15, 0.15, 0.018, 32), Vector3(-0.28, y + 0.111, 0), B.mat(Color(0.12, 0.12, 0.13)))
	S.osa(n, B.cyl(0.146, 0.146, 0.004, 32), Vector3(-0.28, y + 0.122, 0), K.emali(Color(0.03, 0.03, 0.035)))
	S.osa(n, B.cyl(0.05, 0.05, 0.005, 24), Vector3(-0.28, y + 0.1225, 0), B.mat(Color(0.75, 0.2, 0.15)))
	K.putkiketju(n, [Vector3(-0.08, y + 0.1, -0.12), Vector3(-0.08, y + 0.14, -0.12), Vector3(-0.09, y + 0.14, 0.04), Vector3(-0.17, y + 0.13, 0.1)], 0.005, K.kromi(), 6)
	S.laatikko(n, Vector3(0.36, 0.11, 0.28), Vector3(0.26, y + 0.055, -0.06), K.rosteri(Color(0.62, 0.62, 0.62)))
	for i in 4:
		S.osa(n, B.cyl(0.014 if i < 3 else 0.026, 0.014 if i < 3 else 0.026, 0.02, 16), Vector3(0.13 + i * 0.075, y + 0.05, 0.088), K.kromi(), Vector3(90, 0, 0))
	var m := B.mat(Color(0.1, 0.1, 0.11))
	var kk := Vector3(0.28, y + 0.112, -0.06)  # kuulokkeet vahvistimen päällä
	K.putkiketju(n, [kk + Vector3(-0.085, 0.03, 0), kk + Vector3(-0.075, 0.1, 0), kk + Vector3(-0.03, 0.135, 0), kk + Vector3(0.03, 0.135, 0), kk + Vector3(0.075, 0.1, 0), kk + Vector3(0.085, 0.03, 0)], 0.007, m, 6)
	for s: float in [-1.0, 1.0]:
		S.osa(n, B.cyl(0.036, 0.036, 0.03, 18), kk + Vector3(s * 0.08, 0.036, 0), m, Vector3(0, 0, 90))
	_kyltti(n, "KUUNTELUPISTE\nLevy tiskiltä", Vector3(0, 1.45, -0.27), ETEEN, Color(0.97, 0.96, 0.92), Color(0.2, 0.2, 0.2), 0.12, 24, 0.55, BIRCH_D)
	_toimistotuoli(self, pos + Vector3(-0.62, 0, 0.05), Vector3(1, 0, -0.15), Color(0.5, 0.16, 0.14), true)


## Lastenosasto etuoikealla: pyöreä matto ja säkkituolit, matala kaksipuolinen hylly, kuvakirjalaarit, pieni pöytä piirustuksineen.
func _build_lapset() -> void:
	var h := _shelf(Vector3(4.0, 0, 4.6), 3.6, 0.0, [1.0, -1.0], 2, 400, Callable(), 2)
	_hyllykyltti(h, "LASTEN KIRJAT", 0.875, Color(0.95, 0.75, 0.2), Color(0.25, 0.15, 0.1))
	var rk := Vector3(1.0, 0, 4.75)
	var varit := [Color(0.18, 0.36, 0.58), Color(0.9, 0.72, 0.24), Color(0.72, 0.2, 0.16), Color(0.88, 0.85, 0.76), Color(0.25, 0.5, 0.34)]
	for i in 5:
		S.osa(self, B.cyl(1.08 - i * 0.21, 1.08 - i * 0.21, 0.008, 40), rk + Vector3(0, 0.005 + i * 0.0016, 0), K.kangas(varit[i], 5, varit[i].darkened(0.1), varit[i], 0.02))
	for k in 2:
		_sakkituoli(Vector3(0.6 + k * 0.85, 0.012, 4.9 - k * 0.3), [Color(0.62, 0.12, 0.1), Color(0.16, 0.34, 0.55)][k], 3 + k)
	for k in 2:
		_kuvakirjalaari(Vector3(7.2 + k * 1.0, 0, 4.4), [Color(0.2, 0.42, 0.68), Color(0.78, 0.26, 0.18)][k], 410 + k)
	# Pieni pöytä ja kaksi jakkaraa: piirustuksia ja vahaliituja.
	var tp := Vector3(6.3, 0, 5.85)
	S.osa(self, B.cyl(0.42, 0.42, 0.028, 32), tp + Vector3(0, 0.5, 0), K.emali(Color(0.93, 0.76, 0.28)))
	S.osa(self, B.cyl(0.425, 0.425, 0.014, 32), tp + Vector3(0, 0.497, 0), K.puu(BIRCH_D, 0))
	for i in 3:
		var a := i * TAU / 3.0 + 0.4
		K.putki(self, tp + Vector3(cos(a) * 0.3, 0.49, sin(a) * 0.3), tp + Vector3(cos(a) * 0.36, 0, sin(a) * 0.36), 0.02, K.puu(BIRCH, 1))
	S.este(self, Vector3(0.6, 0.5, 0.6), tp + Vector3(0, 0.25, 0))
	var e := S.Era.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 3:
		var p := tp + Vector3(-0.17 + i * 0.16, 0.5155 + i * 0.001, [0.1, -0.13, 0.12][i])
		_piirustus(e, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)) * Basis(Vector3.RIGHT, -PI / 2.0), p), i)
	for i in 7:
		e.lierio(0.0045, 0.0045, 0.075, tp + Vector3(rng.randf_range(-0.3, 0.3), 0.521, rng.randf_range(-0.26, 0.26)), Color.from_hsv(i / 7.0, 0.75, 0.85), Vector3(90, rng.randf_range(0, 180), 0), 6)
	for i in 2:
		var q := tp + Vector3([-0.62, 0.6][i], 0, [-0.15, 0.1][i])
		S.osa(self, B.cyl(0.15, 0.15, 0.03, 24), q + Vector3(0, 0.3, 0), K.emali([Color(0.72, 0.2, 0.16), Color(0.2, 0.42, 0.66)][i]))
		for j in 3:
			var a := j * TAU / 3.0
			K.putki(self, q + Vector3(cos(a) * 0.1, 0.29, sin(a) * 0.1), q + Vector3(cos(a) * 0.14, 0, sin(a) * 0.14), 0.014, K.puu(BIRCH, 1), 6)
	# Lasten piirustuksia seinällä.
	for i in 6:
		var p := Vector3(SISA.x - 0.003, 1.72 - int(i / 3) * 0.4, 3.6 + (i % 3) * 0.44)
		_piirustus(e, Transform3D(Basis(Vector3.UP, -PI / 2.0) * Basis(Vector3.BACK, rng.randf_range(-0.06, 0.06)) * Basis.from_scale(Vector3(1.25, 1.25, 1)), p), i)
	e.valmis(self, "Piirustukset")
	_kyltti(self, "LASTEN KUVIA", Vector3(SISA.x, 2.12, 4.04), OIK, Color(0.95, 0.75, 0.2), Color(0.25, 0.15, 0.1), 0.14, 26, 0.7)


## Lapsen piirustus: paperi (0,28 x 0,2) ja vahaliitukuva. xf = paperin keskipiste, z ulos. laji 0 talo, 1 aurinko ja kukka, 2 kala,
## 3 auto, 4 kissa, 5 kuusi.
func _piirustus(e: S.Era, xf: Transform3D, laji: int) -> void:
	var z := [0.0012]
	var lev := func(k: Vector2, p: Vector2, c: Color, rot := 0.0) -> void:
		z[0] += 0.0005
		e.b.add(B.boxm(Vector3(k.x, k.y, 0.0008)), xf * Transform3D(Basis(Vector3.BACK, deg_to_rad(rot)), Vector3(p.x, p.y, z[0])), c)
	var ymp := func(r: float, p: Vector2, c: Color, sx := 1.0) -> void:
		z[0] += 0.0005
		e.b.add(B.cyl(r, r, 0.0008, 18), xf * Transform3D(Basis.from_scale(Vector3(sx, 1, 1)) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(p.x, p.y, z[0])), c)
	e.b.add(B.boxm(Vector3(0.28, 0.2, 0.0015)), xf, Color(0.97, 0.96, 0.92))
	var viher := Color(0.35, 0.62, 0.28)
	match laji % 6:
		0:
			lev.call(Vector2(0.25, 0.03), Vector2(0, -0.075), viher)
			lev.call(Vector2(0.1, 0.08), Vector2(-0.02, -0.02), Color(0.78, 0.25, 0.2))
			lev.call(Vector2(0.078, 0.078), Vector2(-0.02, 0.022), Color(0.3, 0.25, 0.25), 45.0)
			lev.call(Vector2(0.098, 0.05), Vector2(-0.02, -0.005), Color(0.78, 0.25, 0.2))
			lev.call(Vector2(0.024, 0.045), Vector2(-0.02, -0.037), Color(0.95, 0.8, 0.3))
			ymp.call(0.022, Vector2(0.095, 0.06), Color(0.97, 0.8, 0.2))
		1:
			lev.call(Vector2(0.25, 0.02), Vector2(0, -0.08), viher)
			ymp.call(0.028, Vector2(-0.08, 0.05), Color(0.97, 0.8, 0.2))
			for i in 6:
				lev.call(Vector2(0.095, 0.004), Vector2(-0.08, 0.05), Color(0.97, 0.7, 0.15), i * 30.0)
			lev.call(Vector2(0.006, 0.09), Vector2(0.05, -0.035), viher)
			for i in 5:
				ymp.call(0.016, Vector2(0.05 + cos(i * TAU / 5.0) * 0.022, 0.02 + sin(i * TAU / 5.0) * 0.022), Color(0.85, 0.3, 0.55))
			ymp.call(0.012, Vector2(0.05, 0.02), Color(0.97, 0.85, 0.3))
		2:
			lev.call(Vector2(0.27, 0.19), Vector2.ZERO, Color(0.6, 0.8, 0.92))
			ymp.call(0.04, Vector2(-0.01, 0), Color(0.95, 0.55, 0.2), 1.6)
			lev.call(Vector2(0.045, 0.045), Vector2(0.07, 0), Color(0.95, 0.55, 0.2), 45.0)
			ymp.call(0.006, Vector2(-0.05, 0.01), Color(0.1, 0.1, 0.1))
			for i in 3:
				ymp.call(0.007, Vector2(-0.095, 0.02 + i * 0.022), Color(0.9, 0.96, 1.0))
		3:
			lev.call(Vector2(0.26, 0.012), Vector2(0, -0.06), Color(0.4, 0.4, 0.42))
			lev.call(Vector2(0.16, 0.045), Vector2(0, -0.018), Color(0.2, 0.4, 0.75))
			lev.call(Vector2(0.085, 0.04), Vector2(-0.01, 0.022), Color(0.2, 0.4, 0.75))
			lev.call(Vector2(0.03, 0.026), Vector2(-0.028, 0.02), Color(0.75, 0.88, 0.95))
			lev.call(Vector2(0.03, 0.026), Vector2(0.01, 0.02), Color(0.75, 0.88, 0.95))
			for x: float in [-0.045, 0.045]:
				ymp.call(0.019, Vector2(x, -0.042), Color(0.12, 0.12, 0.12))
		4:
			ymp.call(0.045, Vector2(0, -0.02), Color(0.45, 0.42, 0.42), 1.1)
			ymp.call(0.032, Vector2(0, 0.045), Color(0.45, 0.42, 0.42))
			for s: float in [-1.0, 1.0]:
				lev.call(Vector2(0.02, 0.02), Vector2(s * 0.021, 0.074), Color(0.45, 0.42, 0.42), 45.0)
				ymp.call(0.005, Vector2(s * 0.012, 0.05), Color(0.4, 0.8, 0.3))
				lev.call(Vector2(0.04, 0.002), Vector2(s * 0.03, 0.036), Color(0.15, 0.15, 0.15), s * 8.0)
			lev.call(Vector2(0.07, 0.01), Vector2(0.07, -0.035), Color(0.45, 0.42, 0.42), 35.0)
		_:
			lev.call(Vector2(0.27, 0.05), Vector2(0, -0.07), Color(0.85, 0.9, 0.96))
			lev.call(Vector2(0.012, 0.03), Vector2(0, -0.05), Color(0.45, 0.28, 0.15))
			for i in 3:
				lev.call(Vector2(0.062 - i * 0.013, 0.062 - i * 0.013), Vector2(0, -0.015 + i * 0.034), Color(0.16, 0.44, 0.24), 45.0)
			ymp.call(0.007, Vector2(0, 0.095), Color(0.97, 0.8, 0.2))


## Säkkituoli: keinonahkainen pisaramuoto, painunut istuin ja saumalaskokset.
func _sakkituoli(p: Vector3, c: Color, siemen: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var vaihe := rng.randf() * TAU
	var m := Muoto.new()
	var renkaat: Array = []
	var prof := [[0.0, 0.33], [0.03, 0.4], [0.1, 0.44], [0.2, 0.445], [0.3, 0.41], [0.4, 0.34], [0.5, 0.25], [0.58, 0.165], [0.64, 0.09], [0.67, 0.045], [0.71, 0.05], [0.73, 0.03]]
	for q: Array in prof:
		var y: float = q[0]
		var r: float = q[1]
		var taakse := Vector3(sin(vaihe), 0, cos(vaihe)) * (0.2 * smoothstep(0.2, 0.7, y))  # kärki kallellaan
		var ren := PackedVector3Array()
		for k in 36:
			var a := TAU * k / 36.0
			var rr := r * (1.0 + 0.022 * sin(a * 6.0) + 0.035 * sin(a * 2.0 + vaihe) + 0.02 * sin(a * 11.0 + y * 9.0) * smoothstep(0.25, 0.6, y))
			var d := Vector3(cos(a), 0, sin(a))
			var painuma := 0.07 * smoothstep(0.25, 0.45, y) * maxf(0.0, -d.dot(Vector3(sin(vaihe), 0, cos(vaihe))))
			ren.append(Vector3(0, y - painuma, 0) + d * rr + taakse)
		renkaat.append(ren)
	m.loft(renkaat, Ravintola.paallinen(c), true)
	var mi := m.solmu(self, "Sakkituoli")
	mi.position = p
	S.este(self, Vector3(0.6, 0.5, 0.6), p + Vector3(0, 0.25, 0))


## Kuvakirjalaari: maalattu laatikko, kaksi väliseinää ja kuvakirjat kannet lukijaan päin.
func _kuvakirjalaari(p: Vector3, c: Color, siemen: int) -> void:
	var m := K.emali(c)
	for s: float in [-1.0, 1.0]:
		S.laatikko(self, Vector3(0.022, 0.45, 0.8), p + Vector3(s * 0.389, 0.225, 0), m)
		S.laatikko(self, Vector3(0.756, 0.45 if s < 0.0 else 0.36, 0.022), p + Vector3(0, 0.225 if s < 0.0 else 0.18, s * 0.389), m)
	S.laatikko(self, Vector3(0.756, 0.02, 0.756), p + Vector3(0, 0.14, 0), K.emali(c.darkened(0.25)))
	for z: float in [-0.13, 0.13]:
		S.laatikko(self, Vector3(0.756, 0.24, 0.014), p + Vector3(0, 0.27, z), m)
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var e := S.Era.new()
	for rivi in 3:
		for s in 3:
			for k in 3:
				var kc := Color.from_hsv(rng.randf(), rng.randf_range(0.35, 0.75), rng.randf_range(0.6, 0.95))
				var xf := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-13.0)), p + Vector3(-0.245 + s * 0.245 + rng.randf_range(-0.008, 0.008), 0.28 + rng.randf_range(0.0, 0.03) + 0.012 * (2 - k), -0.25 + rivi * 0.26 - 0.05 + k * 0.035))
				e.b.add(B.boxm(Vector3(0.21, 0.26, 0.009)), xf, kc)
				if k == 2:
					e.b.add(B.boxm(Vector3(0.17, 0.03, 0.001)), xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.103, 0.005)), kc.lightened(0.7))
					_piirustus(e, xf * Transform3D(Basis.from_scale(Vector3(0.66, 0.78, 1)), Vector3(0, -0.012, 0.0055)), rng.randi() % 6)
	e.valmis(self, "Kuvakirjat")
	S.este(self, Vector3(0.8, 0.45, 0.8), p + Vector3(0, 0.225, 0))


## Kotiseutuosasto takaseinällä: matalampi seinähylly, kyltti KOTISEUTUOSASTO · KAINUU, ja ylimmällä levyllä kansi
## esillä kirja "Pikkukaupungin unelmia" (tummanvihreä kangaskansi, kultainen nimiö; ulkoasu arvio, kirjaa ei nähty).
## Vieressä vitriini (vanhat esineet) ja Kainuun kartta.
func _build_local_shelf() -> void:
	var cx: float = BOOK_POS.x
	_shelf(Vector3(cx, 0, -SISA.y), 3.4, 0.0, [1.0], 4, 300, func(lv: int, _side: float) -> Array:
		return [-0.2, 0.2] if lv == 3 else [])
	_kyltti(self, "KOTISEUTUOSASTO · KAINUU", Vector3(cx, 2.05, -SISA.y), ETEEN, Color(0.55, 0.36, 0.2), Color(0.98, 0.93, 0.8), 0.24, 38, 0.9)
	# Kirja: kansi kohti lukijaa, nojaa taaksepäin telineessä.
	_book = Node3D.new()
	_book.set_meta("liikkuu", true)
	_book.position = BOOK_POS
	_book.rotation.x = deg_to_rad(-12.0)
	add_child(_book)
	var green := Color(0.13, 0.3, 0.22)
	var kulta := Color(0.92, 0.78, 0.35)
	B.mesh(_book, B.boxm(Vector3(0.19, 0.26, 0.044)), Vector3(0.004, 0.135, 0), Color(0.95, 0.93, 0.86))  # sivut
	B.mesh(_book, B.boxm(Vector3(0.205, 0.275, 0.006)), Vector3(0, 0.1375, 0.025), green)  # etukansi
	B.mesh(_book, B.boxm(Vector3(0.205, 0.275, 0.006)), Vector3(0, 0.1375, -0.025), green)  # takakansi
	B.mesh(_book, B.boxm(Vector3(0.012, 0.275, 0.056)), Vector3(-0.1, 0.1375, 0), green.darkened(0.15))  # selkä
	for s: float in [-1.0, 1.0]:  # kultakehys kannessa
		B.mesh(_book, B.boxm(Vector3(0.178, 0.0018, 0.0008)), Vector3(0.004, 0.1375 + s * 0.122, 0.0284), kulta)
		B.mesh(_book, B.boxm(Vector3(0.0018, 0.244, 0.0008)), Vector3(0.004 + s * 0.088, 0.1375, 0.0284), kulta)
	var t := B.sign_plate(_book, "PIKKUKAUPUNGIN\nUNELMIA", green, kulta, 0.05, 13, kulta, "antiikva", {"ruuvit": 0.0, "kuluma": 0.15})
	t.position = Vector3(0.004, 0.19, 0.029)
	Kyltit.skaalaa(t, 0.2)  # sign_plate: 1 px = 5 mm, kansi on vain 20 cm leveä
	var vol := B.sign_plate(_book, "KAJAANIN HISTORIA 4", green, kulta, 0.025, 8, green, "antiikva", {"ruuvit": 0.0, "kuluma": 0.15})
	vol.position = Vector3(0.004, 0.07, 0.029)
	Kyltit.skaalaa(vol, 0.16)
	var tel := K.lasi(Color(0.85, 0.92, 0.95), 0.4)  # pleksiteline
	S.laatikko(self, Vector3(0.22, 0.004, 0.13), BOOK_POS + Vector3(0, 0.002, 0.0), tel)
	S.laatikko(self, Vector3(0.22, 0.03, 0.004), BOOK_POS + Vector3(0, 0.017, 0.055), tel)
	# Vitriini: puujalka, lasikupu ja pellavalla vanhoja esineitä.
	var v := Vector3(8.6, 0, -SISA.y + 0.3)
	S.puu(self, Vector3(1.1, 0.8, 0.5), v + Vector3(0, 0.46, 0), Color(0.45, 0.29, 0.17))
	S.laatikko(self, Vector3(1.04, 0.07, 0.44), v + Vector3(0, 0.035, 0), B.mat(Color(0.12, 0.1, 0.09)))
	S.laatikko(self, Vector3(1.06, 0.006, 0.46), v + Vector3(0, 0.863, 0), K.kangas(Color(0.82, 0.77, 0.66), 0, Color(0.74, 0.69, 0.58), Color(0.88, 0.84, 0.74), 0.012))
	var e := S.Era.new()
	for s: float in [-1.0, 1.0]:
		for q: float in [-1.0, 1.0]:
			e.laatikko(Vector3(0.018, 0.27, 0.018), v + Vector3(s * 0.541, 0.99, q * 0.241), Color(0.62, 0.48, 0.24))
		e.laatikko(Vector3(1.1, 0.018, 0.018), v + Vector3(0, 1.125, s * 0.241), Color(0.62, 0.48, 0.24))
		e.laatikko(Vector3(0.018, 0.018, 0.5), v + Vector3(s * 0.541, 1.125, 0), Color(0.62, 0.48, 0.24))
	_kirja(e, Transform3D(Basis(Vector3.UP, 0.12), v + Vector3(-0.33, 0.886, 0.02)), 0.19, 0.04, 0.26, Color(0.32, 0.18, 0.1))
	e.lierio(0.075, 0.06, 0.09, v + Vector3(0.02, 0.911, -0.05), Color(0.36, 0.23, 0.13), Vector3.ZERO, 18)  # tervakippo varsineen
	e.lierio(0.066, 0.066, 0.004, v + Vector3(0.02, 0.957, -0.05), Color(0.06, 0.04, 0.03), Vector3.ZERO, 18)
	e.laatikko(Vector3(0.17, 0.016, 0.028), v + Vector3(0.14, 0.945, -0.05), Color(0.36, 0.23, 0.13), Vector3(0, 0, 9))
	for k in 3:  # valokuvia ja nimilaput
		var kp := v + Vector3(0.22 + k * 0.12, 0.868, 0.11 - k * 0.09)
		e.laatikko(Vector3(0.11, 0.002, 0.08), kp, Color(0.86, 0.82, 0.72), Vector3(0, 14 - k * 13, 0))
		e.laatikko(Vector3(0.095, 0.001, 0.064), kp + Vector3(0, 0.0014, 0), Color(0.45, 0.4, 0.33), Vector3(0, 14 - k * 13, 0))
		e.laatikko(Vector3(0.06, 0.001, 0.02), kp + Vector3(0, 0.002, 0.012), Color(0.27, 0.23, 0.19), Vector3(0, 14 - k * 13, 0))
	for x: float in [-0.33, 0.04]:
		e.laatikko(Vector3(0.09, 0.002, 0.035), v + Vector3(x, 0.868, 0.19), Color(0.97, 0.96, 0.92), Vector3(6, 0, 0))
		e.laatikko(Vector3(0.06, 0.001, 0.005), v + Vector3(x, 0.87, 0.187), Color(0.25, 0.25, 0.28), Vector3(6, 0, 0))
	e.valmis(self, "Vitriinin esineet")
	var lasi := K.lasi(Color(0.8, 0.9, 0.95), 0.14)
	S.laatikko(self, Vector3(1.08, 0.006, 0.48), v + Vector3(0, 1.125, 0), lasi)
	S.laatikko(self, Vector3(1.08, 0.25, 0.005), v + Vector3(0, 0.99, 0.243), lasi)
	S.este(self, Vector3(1.1, 1.1, 0.5), v + Vector3(0, 0.55, 0))
	_kartta(Vector3(8.6, 1.72, -SISA.y))


## Kehystetty Kainuun kartta (viitteellinen): Oulujärvi, vesireitit, rajat, kunnat pisteinä ja mittakaava.
func _kartta(p: Vector3) -> void:
	var n := Node3D.new()
	n.name = "Kartta"
	var w := 0.9
	var h := 0.8
	for s: float in [-1.0, 1.0]:
		S.puu(n, Vector3(0.03, h + 0.06, 0.025), Vector3(s * (w / 2.0 + 0.015), 0, 0.0125), Color(0.4, 0.25, 0.14))
		S.puu(n, Vector3(w, 0.03, 0.025), Vector3(0, s * (h / 2.0 + 0.015), 0.0125), Color(0.4, 0.25, 0.14))
	var e := S.Era.new()
	e.laatikko(Vector3(w, h, 0.006), Vector3(0, 0, 0.003), Color(0.93, 0.89, 0.76))
	e.laatikko(Vector3(w - 0.08, h - 0.08, 0.001), Vector3(0, 0, 0.0065), Color(0.8, 0.84, 0.64))
	var vesi := Color(0.45, 0.66, 0.8)
	var z := 0.0075
	for q: Array in [[-0.22, -0.02, 0.085, 1.5, -20.0], [-0.13, -0.06, 0.05, 1.6, -35.0], [-0.29, 0.03, 0.04, 1.4, 10.0], [0.12, 0.05, 0.02, 2.6, 30.0], [0.2, 0.12, 0.018, 2.8, 55.0],
			[0.09, -0.12, 0.02, 2.4, -10.0], [0.24, -0.05, 0.022, 2.2, 15.0], [0.02, 0.2, 0.016, 2.5, 70.0], [0.27, -0.2, 0.016, 2.4, 80.0], [-0.05, 0.13, 0.013, 2.4, -20.0]]:
		z += 0.0002
		e.b.add(B.cyl(q[2], q[2], 0.0008, 22), Transform3D(Basis(Vector3.BACK, deg_to_rad(q[4])) * Basis.from_scale(Vector3(q[3], 1, 1)) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(q[0], q[1], z)), vesi)
	var kerros := [z + 0.003]  # viivat päällekkäin eri tasoilla
	var viiva := func(pts: Array, c: Color, lev: float) -> void:
		kerros[0] += 0.0003
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			e.b.add(B.boxm(Vector3(a.distance_to(b) + lev * 0.5, lev, 0.0008)), Transform3D(Basis(Vector3.BACK, (b - a).angle()), Vector3((a.x + b.x) / 2.0, (a.y + b.y) / 2.0, kerros[0])), c)
	viiva.call([Vector2(-0.4, 0.1), Vector2(-0.34, 0.05), Vector2(-0.3, 0.03)], vesi, 0.006)
	viiva.call([Vector2(-0.1, -0.08), Vector2(-0.03, -0.1), Vector2(0.06, -0.12), Vector2(0.16, -0.08), Vector2(0.24, -0.05)], vesi, 0.006)
	viiva.call([Vector2(-0.14, 0.02), Vector2(-0.04, 0.06), Vector2(0.07, 0.03), Vector2(0.17, 0.08), Vector2(0.2, 0.16)], vesi, 0.006)
	viiva.call([Vector2(-0.36, 0.2), Vector2(-0.2, 0.3), Vector2(0.05, 0.33), Vector2(0.3, 0.26), Vector2(0.36, 0.05), Vector2(0.34, -0.2), Vector2(0.18, -0.3), Vector2(-0.1, -0.26), Vector2(-0.34, -0.16), Vector2(-0.38, 0.0), Vector2(-0.36, 0.2)],
		Color(0.7, 0.3, 0.25), 0.004)
	viiva.call([Vector2(-0.36, 0.1), Vector2(-0.2, -0.14), Vector2(-0.09, -0.11), Vector2(0.1, 0.0), Vector2(0.3, 0.22)], Color(0.8, 0.45, 0.2), 0.003)
	for q: Vector2 in [Vector2(-0.33, 0.07), Vector2(-0.1, -0.1), Vector2(0.09, -0.02), Vector2(0.16, 0.18), Vector2(0.22, -0.1), Vector2(-0.12, 0.09), Vector2(-0.02, 0.26)]:
		e.lierio(0.007, 0.007, 0.001, Vector3(q.x, q.y, 0.0145), Color(0.2, 0.15, 0.15), Vector3(90, 0, 0), 12)
	e.valmis(n, "Karttakuva")
	_kyltti(n, "KAINUU", Vector3(0.28, -0.31, 0.007), ETEEN, Color(0.95, 0.92, 0.82), Color(0.25, 0.2, 0.2), 0.1, 20, 0.3, Color(0.4, 0.25, 0.14))
	S.laatikko(n, Vector3(w, h, 0.002), Vector3(0, 0, 0.019), K.lasi(Color(0.85, 0.92, 0.95), 0.08))
	S.aseta(self, n, p)


## Lukupöytä tuoleineen aulan ja hyllyjen välissä (ei istujia), nojatuolit ikkunan alla, sanomalehdet kepeissä ja
## lehtiteline, jossa Kyltyyri-lehti.
func _build_reading() -> void:
	var tc := Vector3(-3.0, 0, -3.4)
	_poyta(self, Vector2(2.4, 1.1), 0.76, tc)
	for k in 4:  # tuolit: koivu, punainen istuin; selkä pöydästä poispäin
		var sx := -0.7 if k % 2 == 0 else 0.7
		var sz := -0.85 if k < 2 else 0.85
		var ch := tc + Vector3(sx, 0, sz)
		S.aseta(self, Ravintola.tuoli(1, BIRCH, RED), ch, Vector3(0.06 * (k - 1), 0, -signf(sz)))
		S.este(self, Vector3(0.44, 0.5, 0.44), ch + Vector3(0, 0.25, 0))
	var e := S.Era.new()
	_sanomalehti(e, Transform3D(Basis(Vector3.UP, 0.1), tc + Vector3(-0.68, 0.764, 0.2)), 4)
	S.aseta(self, S.lehtipino(3, 14), tc + Vector3(0.1, 0.76, 0.05), Vector3(0.2, 0, 1))
	_kirja(e, Transform3D(Basis(Vector3.UP, -0.35), tc + Vector3(0.62, 0.779, -0.2)), 0.18, 0.036, 0.25, Color(0.2, 0.32, 0.46))
	_kirja(e, Transform3D(Basis(Vector3.UP, 0.2), tc + Vector3(0.63, 0.81, -0.19)), 0.16, 0.026, 0.23, Color(0.62, 0.42, 0.18))
	for q: Array in [[Vector3(-5.95, 0, -5.45), Vector3(0.25, 0, 1)], [Vector3(-4.75, 0, -5.45), Vector3(-0.25, 0, 1)]]:
		S.aseta(self, K.nojatuoli(Color(0.24, 0.34, 0.46), BIRCH_D), q[0], q[1])
	# Lehtiteline vasemmassa takakulmassa: kolme kaltevaa tasoa ja lehdet kansi esillä.
	var n := Node3D.new()
	n.name = "Lehtiteline"
	for s: float in [-1.0, 1.0]:
		S.puu(n, Vector3(0.026, 1.6, 0.35), Vector3(s * 0.8, 0.8, 0.175), BIRCH)
	S.puu(n, Vector3(1.58, 1.6, 0.016), Vector3(0, 0.8, 0.008), BIRCH_D)
	S.puu(n, Vector3(1.64, 0.03, 0.36), Vector3(0, 1.61, 0.18), BIRCH)
	S.puu(n, Vector3(1.58, 0.1, 0.02), Vector3(0, 0.05, 0.31), BIRCH_D)
	var kb := Basis(Vector3.RIGHT, deg_to_rad(-24.0))
	var kansi := [["KYLTYYRI", Color(0.78, 0.26, 0.18)], ["SEURA", Color(0.9, 0.52, 0.2)], ["APU", Color(0.2, 0.42, 0.7)], ["SUOMEN\nKUVALEHTI", Color(0.88, 0.8, 0.3)], ["TM", Color(0.2, 0.2, 0.22)], ["KYLTYYRI", Color(0.3, 0.48, 0.34)],
		["KOTI", Color(0.82, 0.6, 0.6)], ["METSÄ", Color(0.26, 0.42, 0.24)], ["KALASTUS", Color(0.24, 0.5, 0.6)], ["HIIHTO", Color(0.82, 0.88, 0.94)], ["MUSIIKKI", Color(0.5, 0.24, 0.42)], ["KAINUU", Color(0.7, 0.6, 0.36)],
		["TIEDE", Color(0.16, 0.2, 0.42)], ["MATKA", Color(0.9, 0.72, 0.4)], ["KÄSITYÖ", Color(0.72, 0.34, 0.4)]]
	for r in 3:
		var y := 0.3 + r * 0.46
		var tk := Vector3(0, y, 0.2)
		n.add_child(_kallistettu(Vector3(1.55, 0.42, 0.012), tk, kb, K.puu(BIRCH, 0)))
		n.add_child(_kallistettu(Vector3(1.55, 0.02, 0.05), tk + kb * Vector3(0, -0.2, 0.025), kb, K.puu(BIRCH_D, 0)))
		n.add_child(_kallistettu(Vector3(1.55, 0.05, 0.008), tk + kb * Vector3(0, -0.18, 0.05), kb, K.puu(BIRCH_D, 0)))
		for s in 5:
			var q: Array = kansi[r * 5 + s]
			var c: Color = q[1]
			var xf := Transform3D(kb, tk + kb * Vector3(-0.6 + s * 0.3, -0.03, 0.02))
			for k in 3:
				e.b.add(B.boxm(Vector3(0.215, 0.29, 0.004)), Transform3D(Basis.IDENTITY, Vector3(-7.4, 0, -SISA.y)) * xf * Transform3D(Basis.IDENTITY, Vector3(k * 0.004, k * 0.003, -0.008 + k * 0.004)), Color(0.92, 0.91, 0.86) if k < 2 else c)
			var pohja := Transform3D(Basis.IDENTITY, Vector3(-7.4, 0, -SISA.y)) * xf
			e.b.add(B.boxm(Vector3(0.18, 0.15, 0.001)), pohja * Transform3D(Basis.IDENTITY, Vector3(0.008, -0.03, 0.003)), c.lightened(0.45))
			e.b.add(B.cyl(0.05, 0.05, 0.001, 18), pohja * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(-0.02 + (s % 3) * 0.02, -0.03, 0.004)), c.darkened(0.25))
			e.b.add(B.boxm(Vector3(0.12, 0.008, 0.001)), pohja * Transform3D(Basis.IDENTITY, Vector3(-0.01, -0.12, 0.003)), Color(0.96, 0.95, 0.92))
			var l := S.teksti(n, q[0], Vector3.ZERO, 4, Color(0.1, 0.1, 0.1) if c.get_luminance() > 0.5 else Color.WHITE)
			S.sovita(l, 0.175)  # kannen leveys
			l.transform = xf * Transform3D(Basis.IDENTITY, Vector3(0.006, 0.105, 0.0065))
	S.este(n, Vector3(1.6, 1.6, 0.35), Vector3(0, 0.8, 0.175))
	S.aseta(self, n, Vector3(-7.4, 0, -SISA.y))
	_kyltti(self, "LEHDET", Vector3(-7.4, 1.86, -SISA.y), ETEEN, KIRJASTO_BLUE, Color.WHITE, 0.16, 28, 0.9)
	# Sanomalehtiteline vasemmalla seinällä: lehdet kepeissä.
	var t := Node3D.new()
	t.name = "Sanomalehtiteline"
	for s: float in [-1.0, 1.0]:
		S.puu(t, Vector3(0.03, 1.35, 0.05), Vector3(s * 0.46, 0.68, 0.03), BIRCH_D)
		t.add_child(_kallistettu(Vector3(0.03, 1.2, 0.05), Vector3(s * 0.46, 0.62, 0.22), Basis(Vector3.RIGHT, deg_to_rad(-20.0)), K.puu(BIRCH_D, 1)))
		S.puu(t, Vector3(0.03, 0.04, 0.46), Vector3(s * 0.46, 0.05, 0.22), BIRCH_D)
	var es := S.Era.new()
	for i in 5:
		var y := 1.12 - i * 0.17
		var z := 0.13 + i * 0.062
		es.lierio(0.011, 0.011, 1.04, Vector3(0, y, z), Color(0.5, 0.32, 0.17), Vector3(0, 0, 90))
		es.pallo(0.018, Vector3(0.53, y, z), Color(0.5, 0.32, 0.17))
		for k in 3:
			es.laatikko(Vector3(0.8, 0.4, 0.002), Vector3(0.0, y - 0.2 + k * 0.006, z + 0.012 + k * 0.004), Color(0.9, 0.89, 0.84).darkened(0.03 * float(2 - k)))
		es.laatikko(Vector3(0.62, 0.05, 0.001), Vector3(0.0, y - 0.045, z + 0.0215), [Color(0.1, 0.14, 0.3), Color(0.1, 0.1, 0.1), Color(0.6, 0.12, 0.1), Color(0.1, 0.1, 0.1), Color(0.1, 0.3, 0.2)][i])
		for s in 4:
			for r in 3:
				es.laatikko(Vector3(0.16, 0.004, 0.001), Vector3(-0.28 + s * 0.186, y - 0.09 - r * 0.016, z + 0.0215), Color(0.45, 0.45, 0.46))
		es.laatikko(Vector3(0.2, 0.055, 0.001), Vector3(-0.2 + 0.13 * (i % 4), y - 0.107, z + 0.0222), Color(0.52, 0.52, 0.53))
	es.valmis(t, "Sanomalehdet")
	S.este(t, Vector3(0.98, 1.3, 0.46), Vector3(0, 0.65, 0.23))
	S.aseta(self, t, Vector3(-SISA.x, 0, -5.05), VAS)
	_kyltti(self, "SANOMALEHDET", Vector3(-SISA.x, 1.62, -5.05), VAS, KIRJASTO_BLUE, Color.WHITE, 0.14, 24, 0.75)
	e.valmis(self, "Lehdet ja kirjat")


func _kallistettu(koko: Vector3, pos: Vector3, kb: Basis, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = B.boxm(koko)
	mi.material_override = mat
	mi.transform = Transform3D(kb, pos)
	return mi


## Avattu sanomalehti pöydällä: kaksi sivua, taite, palstat ja kuvat. xf = keskipiste, y ylös.
func _sanomalehti(e: S.Era, xf: Transform3D, siemen: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	for s: float in [-1.0, 1.0]:
		var sivu := xf * Transform3D(Basis(Vector3.BACK, s * 0.02), Vector3(s * 0.2, 0.004, 0))
		e.b.add(B.boxm(Vector3(0.4, 0.004, 0.56)), sivu, Color(0.9, 0.89, 0.84))
		e.b.add(B.boxm(Vector3(0.36, 0.001, 0.04)), sivu * Transform3D(Basis.IDENTITY, Vector3(0, 0.0025, -0.24)), Color(0.12, 0.14, 0.26) if s < 0.0 else Color(0.3, 0.3, 0.32))
		for p in 4:
			var x := -0.135 + p * 0.09
			var kuva := rng.randi() % 5
			for r in 12:
				if r == kuva + 2 and p % 2 == 0:
					e.b.add(B.boxm(Vector3(0.078, 0.001, 0.07)), sivu * Transform3D(Basis.IDENTITY, Vector3(x, 0.0025, -0.19 + r * 0.036 + 0.015)), Color(0.5, 0.5, 0.5))
				elif not (r == kuva + 3 and p % 2 == 0):
					e.b.add(B.boxm(Vector3(0.076 * rng.randf_range(0.75, 1.0), 0.0008, 0.018)), sivu * Transform3D(Basis.IDENTITY, Vector3(x, 0.0024, -0.19 + r * 0.036)), Color(0.66, 0.65, 0.62))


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


## Kouluttaja Raija taulun edessä ja kolme oppilasta koneilla (istuvat, kasvot näyttöä kohti -Z).
func _build_kurssilaiset() -> void:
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


# --- ATK-luokka (#50) -----------------------------------------------------------------------------------------------

func _build_classroom() -> void:
	# Salin länsiseinällä ovi luokkaan ja kyltti.
	S.aseta(self, S.ovi(1.0, 2.1, 0, BIRCH, RED, {"puulehti": true, "lasi": true}), Vector3(-SISA.x, 0, 1.0), VAS)
	_kyltti(self, "ATK-LUOKKA", Vector3(-SISA.x, 2.36, 1.0), VAS, KIRJASTO_BLUE, Color.WHITE, 0.2, 34, 0.9)
	_cls = Node3D.new()
	_cls.name = "ATK-luokka"
	_cls.position = CLS
	add_child(_cls)
	var h := CLS_SISA
	S.huone(_cls, h, WALL_H, K.lattia(0, Color(0.6, 0.58, 0.51), Color(0.55, 0.53, 0.46), 0.6),
		K.tapetti(Color(0.9, 0.89, 0.83), Color(0.86, 0.85, 0.79), Color(0.8, 0.79, 0.72), 3, 0.3, 0.2, 1.0, Color(0.72, 0.78, 0.8)), {
		"vasen": [[1.7 + h.y - 0.5, 1.7 + h.y + 0.5, 0.0, 2.1]],
		"oikea": [[-1.5 + h.y - 0.8, -1.5 + h.y + 0.8, 1.2, 2.4], [0.7 + h.y - 0.8, 0.7 + h.y + 0.8, 1.2, 2.4]]}, BIRCH_D)
	S.aseta(_cls, S.ovi(1.0, 2.1, 0, BIRCH, RED, {"puulehti": true, "lasi": true}), Vector3(-h.x, 0, 1.7), VAS)
	S.aseta(_cls, S.poistumiskyltti("ULOS"), Vector3(-h.x, 2.38, 1.7), VAS)
	for z: float in [-1.5, 0.7]:
		_ikkunat.append(S.aseta(_cls, S.ikkuna(1.6, 1.2, 2, 1, RED), Vector3(h.x, 1.2, z), OIK))
		S.aseta(_cls, S.salekaihdin(1.5, 0.52), Vector3(h.x - 0.01, 2.36, z), OIK)
		S.aseta(_cls, K.patteri(1.3), Vector3(h.x, 0, z), OIK)
	S.aseta(_cls, K.kasvi(true), Vector3(h.x - 0.08, 1.2, 0.35))
	_build_taulu(h)
	# Vasen seinä: tulostinpöytä, naulakko ja näppäinjuliste; roskakori paperituppoineen.
	_tulostin(Vector3(-h.x + 0.32, 0, -1.75))
	S.aseta(_cls, K.naulakko(4, Color(0.24, 0.3, 0.42), BIRCH_D), Vector3(-h.x, 1.7, 0.55), VAS)
	_nappaimistotaulu(Vector3(-h.x, 1.72, -0.55))
	S.aseta(_cls, S.roskakori(1), Vector3(-h.x + 0.25, 0, -0.95))
	S.aseta(_cls, S.kello(0.17, S.kello_min(self)), Vector3(2.75, 2.75, -h.y))
	_luokan_kello = _cls.get_child(_cls.get_child_count() - 1)
	S.aseta(_cls, S.sahko(0), Vector3(-h.x, 1.1, 1.02), VAS)
	S.aseta(_cls, S.lattiakasvi(1, 1.5, 12, Color(0.72, 0.4, 0.26)), Vector3(-h.x + 0.35, 0, -h.y + 0.4))
	# Koneet: koivupöydät rivissä, näyttöpäätteet ruutu +Z:aan (oppilas istuu +Z:n puolella kasvot -Z:aan).
	var e := S.Era.new()
	for i in CLS_DESKS.size():
		var x: float = CLS_DESKS[i]
		# Pöytä jaloilla (jalkatila istujalle): kansi, neljä jalkaa ja takapaneeli; törmäys vain takaosassa.
		_poyta(_cls, Vector2(1.3, 0.75), 0.75, Vector3(x, 0, 0.2), ETEEN, false)
		S.puu(_cls, Vector3(1.16, 0.36, 0.016), Vector3(x, 0.5, -0.13), BIRCH)
		S.este(_cls, Vector3(1.3, 0.72, 0.35), Vector3(x, 0.36, 0.0))
		_pc(Vector3(x, 0.75, 0.05), i, e)
		_toimistotuoli(_cls, Vector3(x, 0, 0.95), Vector3(0, 0, -1), Color(0.22, 0.29, 0.5))
	e.laatikko(Vector3(6.2, 0.05, 0.05), Vector3(0, 0.3, -0.17), Color(0.75, 0.74, 0.7))  # johtokouru pöytien takana
	e.valmis(_cls, "Pöytien tavarat")
	for lx: float in [-2.0, 2.0]:
		S.valo(_cls, Vector3(lx, WALL_H - 0.4, 0), Color(1.0, 0.985, 0.95), 0.5, 7.0)
		S.aseta(_cls, S.loisteputki(1.25), Vector3(lx * 0.62, 2.95, -h.y))


## Valkotaulu alumiinikehyksin ja tussein (kurssin aiheet käsin kirjoitettuna) ja fläppitaulu.
func _build_taulu(h: Vector2) -> void:
	var t := Node3D.new()
	t.name = "Valkotaulu"
	S.laatikko(t, Vector3(3.2, 1.2, 0.02), Vector3(0, 0, 0.01), K.emali(Color(0.95, 0.96, 0.96)))
	var alu := K.rosteri(Color(0.76, 0.77, 0.78))
	for s: float in [-1.0, 1.0]:
		S.laatikko(t, Vector3(3.26, 0.035, 0.03), Vector3(0, s * 0.605, 0.015), alu)
		S.laatikko(t, Vector3(0.035, 1.2, 0.03), Vector3(s * 1.612, 0, 0.015), alu)
	S.laatikko(t, Vector3(2.2, 0.012, 0.09), Vector3(0, -0.625, 0.05), alu)
	S.laatikko(t, Vector3(2.2, 0.02, 0.006), Vector3(0, -0.612, 0.092), alu)
	var e := S.Era.new()
	for k in 4:
		var c: Color = [Color(0.1, 0.2, 0.7), Color(0.8, 0.1, 0.1), Color(0.1, 0.5, 0.2), Color(0.1, 0.1, 0.1)][k]
		e.lierio(0.009, 0.009, 0.13, Vector3(-0.45 + k * 0.2, -0.608, 0.055), Color(0.93, 0.93, 0.92), Vector3(0, 6 * k, 90))
		e.lierio(0.0095, 0.0095, 0.04, Vector3(-0.51 + k * 0.2, -0.608, 0.055), c, Vector3(0, 6 * k, 90))
	e.laatikko(Vector3(0.13, 0.035, 0.05), Vector3(0.62, -0.6, 0.055), Color(0.2, 0.3, 0.55))
	e.laatikko(Vector3(0.13, 0.012, 0.05), Vector3(0.62, -0.613, 0.055), Color(0.35, 0.35, 0.36))
	# Piirretty näyttö, hiiri ja nuolet
	var sin_c := Color(0.12, 0.22, 0.65)
	var pun := Color(0.78, 0.15, 0.12)
	for q: Array in [[0.95, 0.28, 0.5, 0.012, 0], [0.95, -0.08, 0.5, 0.012, 0], [0.7, 0.1, 0.012, 0.37, 0], [1.2, 0.1, 0.012, 0.37, 0], [0.95, -0.13, 0.16, 0.012, 0], [0.95, -0.105, 0.012, 0.05, 0]]:
		e.laatikko(Vector3(q[2], q[3], 0.001), Vector3(q[0], q[1], 0.021), sin_c)
	for q: Array in [[0.9, 0.12, 0.2, 0.01], [0.9, 0.22, 0.2, 0.01], [0.8, 0.17, 0.01, 0.1], [1.0, 0.17, 0.01, 0.1]]:
		e.laatikko(Vector3(q[2], q[3], 0.001), Vector3(q[0], q[1], 0.021), pun)
	e.laatikko(Vector3(0.09, 0.01, 0.001), Vector3(0.6, 0.17, 0.021), pun, Vector3(0, 0, -4))
	for s: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.04, 0.01, 0.001), Vector3(0.635, 0.17 + s * 0.012, 0.0212), pun, Vector3(0, 0, -s * 38.0))
	e.valmis(t, "Taulun piirros")
	for q: Array in [["ATK-ALKEET", Vector3(-0.55, 0.42, 0.022), 13, sin_c], ["1. hiiri ja ikkunat", Vector3(-0.62, 0.16, 0.022), 9, Color(0.12, 0.12, 0.14)], ["2. DOS: dir, cd, copy", Vector3(-0.55, -0.06, 0.022), 9, Color(0.12, 0.12, 0.14)],
			["3. tallenna levykkeelle!", Vector3(-0.5, -0.28, 0.022), 9, pun], ["ikkuna", Vector3(0.44, 0.17, 0.022), 7, pun]]:
		var l := S.teksti(t, q[0], q[1], q[2], q[3])
		l.rotation.z = 0.012
	e = S.Era.new()
	e.laatikko(Vector3(0.95, 0.008, 0.001), Vector3(-0.55, 0.33, 0.021), sin_c, Vector3(0, 0, 0.8))
	e.valmis(t, "Alleviivaus")
	S.aseta(_cls, t, Vector3(0, 1.62, -h.y))
	# Fläppitaulu
	var flap := Node3D.new()
	flap.name = "Fläppitaulu"
	for sx: float in [-1.0, 1.0]:
		K.putki(flap, Vector3(sx * 0.36, 0, 0.16), Vector3(sx * 0.28, 1.72, 0), 0.013, alu, 8)
	K.putki(flap, Vector3(0, 0, -0.38), Vector3(0, 1.7, 0), 0.013, alu, 8)
	var kb := Basis(Vector3.RIGHT, deg_to_rad(-5.5))
	flap.add_child(_kallistettu(Vector3(0.68, 0.96, 0.014), Vector3(0, 1.27, 0.05), kb, K.emali(Color(0.86, 0.87, 0.87))))
	for k in 3:
		flap.add_child(_kallistettu(Vector3(0.63, 0.88, 0.0015), Vector3(0.002 * k, 1.265 - 0.002 * k, 0.061 + k * 0.002), kb, K.pahvi(Color(0.97, 0.965, 0.94))))
	flap.add_child(_kallistettu(Vector3(0.66, 0.035, 0.02), Vector3(0, 1.72, 0.03), kb, alu))
	for q: Array in [["HIIRI", 0.3, 12, sin_c], ["klik = valitse", 0.1, 7, Color(0.12, 0.12, 0.14)], ["klik-klik = avaa", -0.04, 7, Color(0.12, 0.12, 0.14)], ["pidä = raahaa", -0.18, 7, pun]]:
		var l := S.teksti(flap, q[0], Vector3.ZERO, q[2], q[3])
		l.transform = Transform3D(kb, Vector3(0, 1.265, 0.068) + kb * Vector3(0, q[1], 0))
	S.aseta(_cls, flap, Vector3(2.9, 0, -h.y + 0.62), Vector3(-0.34, 0, 1))


## Matriisitulostin pöydällä: ketjulomake alta tulostimen läpi, painettuja sivuja taitettuna taakse.
func _tulostin(pos: Vector3) -> void:
	var n := _poyta(_cls, Vector2(0.9, 0.55), 0.72, pos, VAS)
	var y := 0.72
	var b := K.emali(Color(0.8, 0.78, 0.71))
	S.laatikko(n, Vector3(0.52, 0.1, 0.3), Vector3(0, y + 0.055, 0.02), b)
	S.laatikko(n, Vector3(0.5, 0.035, 0.2), Vector3(0, y + 0.118, 0.06), K.emali(Color(0.72, 0.7, 0.64)))
	S.laatikko(n, Vector3(0.42, 0.02, 0.05), Vector3(0, y + 0.108, -0.09), B.mat(Color(0.08, 0.08, 0.08)))
	S.osa(n, B.cyl(0.022, 0.022, 0.05, 16), Vector3(0.28, y + 0.08, -0.06), B.mat(Color(0.1, 0.1, 0.1)), Vector3(0, 0, 90))
	var e := S.Era.new()
	var paperi := Color(0.95, 0.95, 0.92)
	for k in 9:
		var q := Vector3(0, y + 0.12 + k * 0.03, -0.09 - pow(k / 8.0, 2.0) * 0.07)
		e.laatikko(Vector3(0.38, 0.034, 0.0015), q, paperi if k % 2 == 0 else Color(0.82, 0.92, 0.84), Vector3(-k * 4.0, 0, 0))
		if k > 0:
			e.laatikko(Vector3(0.24 - (k * 37 % 5) * 0.03, 0.006, 0.001), q + Vector3(-0.03, 0, 0.0015), Color(0.4, 0.4, 0.45), Vector3(-k * 4.0, 0, 0))
	for k in 26:  # paperipino lattialla
		e.laatikko(Vector3(0.38, 0.004, 0.28), Vector3(0.0, 0.03 + k * 0.0045, 0.0), paperi.darkened(0.03 * float(k % 3)))
	e.laatikko(Vector3(0.42, 0.028, 0.32), Vector3(0, 0.014, 0), Color(0.62, 0.48, 0.32))
	for k in 5:
		e.laatikko(Vector3(0.012, 0.005, 0.008), Vector3(-0.2 + k * 0.03, y + 0.137, 0.14), [Color(0.2, 0.8, 0.3), Color(0.3, 0.3, 0.3), Color(0.3, 0.3, 0.3), Color(0.8, 0.5, 0.1), Color(0.3, 0.3, 0.3)][k])
	for k in 3:  # levykelaatikko
		e.laatikko(Vector3(0.095, 0.095, 0.004), Vector3(-0.36, y + 0.06, -0.05 + k * 0.02), [Color(0.12, 0.12, 0.14), Color(0.2, 0.3, 0.6), Color(0.6, 0.6, 0.6)][k], Vector3(-12, 0, 0))
	e.laatikko(Vector3(0.12, 0.04, 0.16), Vector3(-0.36, y + 0.02, -0.02), Color(0.5, 0.52, 0.55))
	e.valmis(n, "Paperit")


## Seinätaulu: näppäimistö ja tärkeimmät näppäimet punaisella.
func _nappaimistotaulu(p: Vector3) -> void:
	var n := Node3D.new()
	n.name = "Näppäintaulu"
	var e := S.Era.new()
	e.laatikko(Vector3(0.86, 0.6, 0.005), Vector3(0, 0, 0.0025), Color(0.95, 0.94, 0.88))
	e.laatikko(Vector3(0.86, 0.1, 0.001), Vector3(0, 0.25, 0.0055), Color(0.16, 0.3, 0.55))
	e.laatikko(Vector3(0.78, 0.28, 0.001), Vector3(0, -0.01, 0.0055), Color(0.6, 0.6, 0.58))
	for r in 4:
		for k in 14:
			var tark := (r == 0 and k == 0) or (r == 1 and k == 13) or (r == 3 and k == 0)
			e.laatikko(Vector3(0.046, 0.05, 0.002), Vector3(-0.351 + k * 0.054, 0.09 - r * 0.058, 0.0065), Color(0.85, 0.3, 0.25) if tark else Color(0.97, 0.97, 0.95))
	e.laatikko(Vector3(0.3, 0.038, 0.002), Vector3(-0.05, -0.135, 0.0065), Color(0.97, 0.97, 0.95))
	for k in 3:
		e.laatikko(Vector3(0.03, 0.03, 0.001), Vector3(-0.34 + k * 0.25, -0.225, 0.006), Color(0.85, 0.3, 0.25))
	e.valmis(n, "Taulu")
	S.teksti(n, "NÄPPÄIMISTÖ", Vector3(0, 0.25, 0.007), 6, Color.WHITE)
	for q: Array in [["ESC", -0.265], ["ENTER", 0.0], ["SHIFT", 0.25]]:
		S.teksti(n, q[0], Vector3(q[1], -0.225, 0.0068), 4, Color(0.15, 0.15, 0.18))
	S.aseta(_cls, n, p, VAS)


## Mikrotietokone pöydällä: keskusyksikkö levykeasemineen vaakana, kuvaputkinäyttö päällä (ikkunat ruudulla), näppäimistö,
## hiiri johtoineen ja matto. Pikkuosat erään e.
func _pc(p: Vector3, i: int, e: S.Era) -> void:
	var beige := Color(0.85, 0.82, 0.73)
	var b := K.emali(beige)
	S.laatikko(_cls, Vector3(0.44, 0.13, 0.4), p + Vector3(0, 0.068, -0.05), b)
	e.laatikko(Vector3(0.42, 0.003, 0.002), p + Vector3(0, 0.04, 0.151), beige.darkened(0.35))
	for y: float in [0.068, 0.098]:  # levykeasemat
		e.laatikko(Vector3(0.15, 0.024, 0.002), p + Vector3(0.11, y, 0.151), beige.darkened(0.1))
		e.laatikko(Vector3(0.1, 0.004, 0.002), p + Vector3(0.11, y + 0.003, 0.1525), Color(0.1, 0.1, 0.1))
		e.laatikko(Vector3(0.012, 0.006, 0.006), p + Vector3(0.165, y - 0.005, 0.153), beige.darkened(0.25))
	for k in 9:
		e.laatikko(Vector3(0.003, 0.05, 0.002), p + Vector3(-0.19 + k * 0.012, 0.085, 0.151), beige.darkened(0.45))
	e.laatikko(Vector3(0.03, 0.016, 0.006), p + Vector3(-0.045, 0.1, 0.152), Color(0.75, 0.3, 0.2))
	e.laatikko(Vector3(0.008, 0.008, 0.003), p + Vector3(-0.045, 0.07, 0.152), Color(0.25, 0.95, 0.3))
	S.osa(_cls, B.cyl(0.09, 0.11, 0.025, 20), p + Vector3(0, 0.145, -0.07), b)
	S.laatikko(_cls, Vector3(0.37, 0.32, 0.1), p + Vector3(0, 0.32, 0.03), b)
	S.laatikko(_cls, Vector3(0.33, 0.28, 0.16), p + Vector3(0, 0.32, -0.09), b)
	S.laatikko(_cls, Vector3(0.24, 0.2, 0.12), p + Vector3(0, 0.32, -0.21), b)
	S.laatikko(_cls, Vector3(0.31, 0.245, 0.003), p + Vector3(0, 0.33, 0.081), B.mat(Color(0.1, 0.1, 0.1)))
	S.laatikko(_cls, Vector3(0.285, 0.22, 0.004), p + Vector3(0, 0.33, 0.082), K.hehku(Color(0.0, 0.36, 0.38), 0.55))
	for k in 6:
		e.laatikko(Vector3(0.2, 0.003, 0.002), p + Vector3(0, 0.485, -0.03 - k * 0.012), beige.darkened(0.4))
	e.laatikko(Vector3(0.016, 0.01, 0.004), p + Vector3(0.15, 0.185, 0.081), beige.darkened(0.3))
	# Ruudulla ikkuna, otsikkopalkki, teksti ja kuvakkeet
	var r := S.Era.new()
	var ik := p + Vector3(-0.03, 0.345, 0.0848)
	r.laatikko(Vector3(0.18, 0.13, 0.0005), ik, Color(0.8, 0.8, 0.8))
	r.laatikko(Vector3(0.174, 0.014, 0.0005), ik + Vector3(0, 0.055, 0.0006), Color(0.05, 0.05, 0.5))
	r.laatikko(Vector3(0.166, 0.095, 0.0005), ik + Vector3(0, -0.012, 0.0006), Color(0.97, 0.97, 0.97))
	if i != CLS_FREE:
		for k in 6:
			r.laatikko(Vector3(0.05 + ((k * 5 + i * 3) % 7) * 0.014, 0.004, 0.0005), ik + Vector3(-0.078 + (0.05 + ((k * 5 + i * 3) % 7) * 0.014) / 2.0, 0.024 - k * 0.013, 0.0011), Color(0.15, 0.15, 0.2))
	for k in 4:
		r.laatikko(Vector3(0.018, 0.018, 0.0005), p + Vector3(0.115, 0.415 - k * 0.045, 0.0848), [Color(0.95, 0.85, 0.35), Color(0.85, 0.85, 0.88), Color(0.85, 0.35, 0.3), Color(0.35, 0.75, 0.4)][k])
	r.laatikko(Vector3(0.285, 0.013, 0.0005), p + Vector3(0, 0.227, 0.0848), Color(0.78, 0.78, 0.78))
	r.valmis(_cls, "Ruutu", _ruutumat())
	# Näppäimistö ja kierrejohto
	e.laatikko(Vector3(0.45, 0.02, 0.17), p + Vector3(0, 0.016, 0.3), beige, Vector3(4, 0, 0))
	for rivi in 5:
		for k in 15:
			e.laatikko(Vector3(0.0215, 0.008, 0.0215), p + Vector3(-0.187 + k * 0.0267, 0.029 - (rivi - 2) * 0.0019, 0.3 + (rivi - 2) * 0.027), Color(0.94, 0.93, 0.87) if k > 0 and k < 13 else Color(0.66, 0.64, 0.58), Vector3(4, 0, 0))
	K.putkiketju(_cls, [p + Vector3(-0.1, 0.02, 0.22), p + Vector3(-0.13, 0.01, 0.18), p + Vector3(-0.23, 0.008, 0.1), p + Vector3(-0.25, 0.008, -0.15)], 0.004, b, 6)
	# Hiiri ja matto
	e.laatikko(Vector3(0.2, 0.005, 0.18), p + Vector3(0.38, 0.0025, 0.3), [Color(0.15, 0.2, 0.42), Color(0.5, 0.14, 0.14), Color(0.15, 0.2, 0.42), Color(0.14, 0.34, 0.26)][i])
	var hiiri := S.osa(_cls, B.sphere(0.035, 14), p + Vector3(0.38, 0.016, 0.3), b)
	hiiri.scale = Vector3(0.88, 0.55, 1.45)
	e.laatikko(Vector3(0.0015, 0.004, 0.035), p + Vector3(0.38, 0.0325, 0.275), beige.darkened(0.5))
	K.putkiketju(_cls, [p + Vector3(0.38, 0.016, 0.252), p + Vector3(0.36, 0.01, 0.18), p + Vector3(0.27, 0.007, 0.1), p + Vector3(0.25, 0.007, -0.12)], 0.0028, b, 6)
	# Johdot kouruun, moniste ja levyke
	K.putkiketju(_cls, [p + Vector3(0.05, 0.05, -0.26), p + Vector3(0.05, 0.02, -0.29), p + Vector3(0.06, -0.2, -0.255), p + Vector3(0.06, -0.42, -0.24)], 0.005, B.mat(Color(0.12, 0.12, 0.12)), 6)
	e.laatikko(Vector3(0.21, 0.002, 0.29), p + Vector3(-0.42, 0.002, 0.2), Color(0.96, 0.96, 0.93), Vector3(0, 7 - i * 5, 0))
	for k in 8:
		e.laatikko(Vector3(0.12 + (k * 3 % 4) * 0.012, 0.001, 0.005), p + Vector3(-0.42, 0.0035, 0.12 + k * 0.022), Color(0.5, 0.5, 0.52), Vector3(0, 7 - i * 5, 0))
	e.laatikko(Vector3(0.09, 0.003, 0.094), p + Vector3(-0.41, 0.0055, 0.4 - 0.02 * i), Color(0.14, 0.14, 0.16), Vector3(0, 20 - i * 14, 0))
	e.laatikko(Vector3(0.065, 0.001, 0.045), p + Vector3(-0.41, 0.0075, 0.4 - 0.02 * i), Color(0.94, 0.93, 0.88), Vector3(0, 20 - i * 14, 0))


static var _ruutu_mat: StandardMaterial3D

## Kuvaruudun sisältö: verteksivärit ilman valaistusta.
static func _ruutumat() -> StandardMaterial3D:
	if _ruutu_mat == null:
		_ruutu_mat = StandardMaterial3D.new()
		_ruutu_mat.vertex_color_use_as_albedo = true
		_ruutu_mat.vertex_color_is_srgb = true
		_ruutu_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _ruutu_mat
