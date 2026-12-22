extends Node3D
## KASARMI 1:n (Pioneeri- ja viestikasarmi, Hoikankangas) sisältä: porras B:n ovelta käytävä ja tupa 104 (retki_varuskunta.gd
## enter_kasarmi, erillinen tasku kartan ulkopuolella). Kävely player_walker.gd:llä ylhäältä kuvattuna, kuten pelin muut
## sisätilat. 60-luvun kasarmin tupa (8 miestä): neljä kerrossänkyä (punkat) sivuseinillä päädyt seinää vasten, vuoteet
## pedattu (harmaa villahuopa kireällä, lakanan valkoinen käänne pääpuolessa), jokaisen punkan jalkopäässä pinkka (taiteltu
## M/62-takki, housut, verkkari, valkoinen pyyhe päällimmäisenä, reunat suorassa), oven seinällä peltiset vaatekaapit (kaksi
## auki: hyllyillä pinkat, naulassa maastopuku), keskellä pöytä ja jakkarat, ikkuna takaseinällä, lattiassa linoleum.
## Käytävällä muiden tupien ovet numerokyltein, ilmoitustaulu ja sammutin. Tilan mitat ja kalusteet ovat arvio (ei kuvaa
## tämän kasarmin tuvasta; yleinen puolustusvoimien tupa 1960–90-luvuilla).
## Paikallinen: käytävä x-akselin suuntaan (porraskäytävän ovi +X-päässä), tupa käytävästä -Z:aan, kamera +Z-puolelta.
## Kohteet: "kasarmi_ulos" (porraskäytävän ovi), "punkka" (oma punkka: lepää hetki), "tupalainen" (tuvanvanhin juttelee).

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Sotilas := preload("res://scripts/sotilas.gd")
const Walker := preload("res://scripts/player_walker.gd")

const KAYTAVA := Rect2(-10.0, -1.2, 20.0, 2.4)
const TUPA := Rect2(-3.0, -8.2, 6.0, 7.0)
const WALL_H := 2.8
const LINO := Color(0.62, 0.55, 0.42)
const WALL := Color(0.86, 0.85, 0.78)
const PANEL := Color(0.55, 0.62, 0.55)  # seinän alaosan öljymaali
const GREY_BLANKET := Color(0.42, 0.43, 0.42)
const STEEL := Color(0.58, 0.6, 0.55)
const LINES := ["Tervetuloa tupaan! Kenkiä ei punkalle.", "Pinkat suoraksi, aamulla tulee tarkastus.", "Ylä-punkka on vapaa, jos haluat torkkua.",
	"Hernekeittoa oli taas. Ilta tulee pitkä.", "Tupa 104, kaheksan miestä ja yks ikkuna. Koti ku koti."]

## Toimintopisteet: id -> [paikka, vihje, säde].
var spots := {
	"kasarmi_ulos": [Vector3(9.2, 0, 0.0), "[E] Ulos porraskäytävästä takakentälle", 1.4],
	"punkka": [Vector3(0.7, 0, -3.2), "[E] Oma punkka: torku hetki", 0.9],
	"tupalainen": [Vector3(-0.9, 0, -6.6), "[E] Juttele tuvanvanhimman kanssa", 1.2],
}
var spot := ""
var hint := ""
var active := false
var walker: CharacterBody3D
var built := false
var punkat := 0
var pinkat := 0
## Testin kuvakulmat: [silmä, katsepiste] paikallisessa avaruudessa.
var kuvat: Array = [
	[Vector3(0.0, 2.4, -1.8), Vector3(0.0, 0.6, -6.8)],
	[Vector3(-0.2, 1.6, -2.0), Vector3(2.0, 0.7, -3.2)],
	[Vector3(-0.7, 1.5, -3.3), Vector3(-1.45, 1.3, -1.5)],
	[Vector3(-8.0, 1.7, 0.6), Vector3(4.0, 1.1, -0.4)],
]
var _vanhin: Node3D
var _bubble: Label3D
var _bubble_t := 0.0
var _rng := RandomNumberGenerator.new()


func ensure_built() -> void:
	if built:
		return
	built = true
	_rng.seed = 104
	_build_rooms()
	_build_tupa()
	_build_corridor()
	_build_people()
	walker = Walker.new()
	walker.alusta = "linoleum"
	walker.position = spots.kasarmi_ulos[0]
	walker.bounds = [KAYTAVA, Rect2(-0.5, -1.6, 1.0, 0.8), TUPA]
	add_child(walker)


func enter() -> void:
	ensure_built()
	active = true
	walker.position = spots.kasarmi_ulos[0] + Vector3(-1.0, 0, 0)
	walker.rotation.y = B.yaw_to(Vector3(-1, 0, 0))
	walker.activate()
	say("Hei! Tupa 104 on tässä vasemmalla. Kengät jalassa saa tulla.")


func leave() -> void:
	active = false
	if built:
		walker.controls_enabled = false


func say(text: String, t := 3.4) -> void:
	if _bubble == null:
		return
	_bubble.text = text
	_bubble_t = t
	_vanhin.play("Idle_Talking", 0.3)


func _process(delta: float) -> void:
	if _bubble_t > 0.0:
		_bubble_t -= delta
		if _bubble_t <= 0.0:
			_bubble.text = ""
			_vanhin.play("Idle", 0.3)
	if not active or walker == null:
		return
	spot = ""
	hint = ""
	if not walker.controls_enabled:
		return
	var p := walker.position
	var bd := INF
	for id: String in spots:
		var sp: Array = spots[id]
		var d := Vector2(p.x - (sp[0] as Vector3).x, p.z - (sp[0] as Vector3).z).length()
		if d < float(sp[2]) and d < bd:
			bd = d
			spot = id
	if spot != "":
		hint = str(spots[spot][1])


func random_line() -> String:
	return LINES[_rng.randi() % LINES.size()]


# --- Rakenne --------------------------------------------------------------------------------------------------------

## Lattiat (linoleum), seinät (vaalea maali, alaosa öljymaalilla), käytävän etuseinä matalana (kamera katsoo yli), tuvan
## takaseinällä ikkuna. Seinät törmäävät.
func _build_rooms() -> void:
	B.mesh(self, B.boxm(Vector3(KAYTAVA.size.x, 0.1, KAYTAVA.size.y)), Vector3(0, -0.05, 0), LINO.darkened(0.08))
	B.mesh(self, B.boxm(Vector3(TUPA.size.x, 0.1, TUPA.size.y)), Vector3(0, -0.05, TUPA.get_center().y), LINO)
	for i in 10:  # linoleumin laattasaumat tuvassa
		B.mesh(self, B.boxm(Vector3(TUPA.size.x, 0.004, 0.01)), Vector3(0, 0.002, -1.2 - i * 0.7), LINO.darkened(0.15))
	# Käytävän takaseinä (tupien puoli) oviaukkoineen ja etuseinä (matala).
	var zb := KAYTAVA.position.y
	for seg: Vector2 in [Vector2(KAYTAVA.position.x, -0.55), Vector2(0.55, KAYTAVA.end.x)]:
		_wall(Vector3((seg.x + seg.y) * 0.5, 0, zb - 0.06), Vector3(seg.y - seg.x, WALL_H, 0.12))
	B.mesh(self, B.boxm(Vector3(1.1, 0.5, 0.12)), Vector3(0, WALL_H - 0.25, zb - 0.06), WALL)  # oven ylitys
	_wall(Vector3(0, 0, KAYTAVA.end.y + 0.06), Vector3(KAYTAVA.size.x, 0.5, 0.12))
	_wall(Vector3(KAYTAVA.position.x - 0.06, 0, 0), Vector3(0.12, WALL_H, KAYTAVA.size.y))
	_wall(Vector3(KAYTAVA.end.x + 0.06, 0, 0), Vector3(0.12, WALL_H, KAYTAVA.size.y))
	# Tuvan sivuseinät ja takaseinä.
	_wall(Vector3(TUPA.position.x - 0.06, 0, TUPA.get_center().y), Vector3(0.12, WALL_H, TUPA.size.y))
	_wall(Vector3(TUPA.end.x + 0.06, 0, TUPA.get_center().y), Vector3(0.12, WALL_H, TUPA.size.y))
	_wall(Vector3(0, 0, TUPA.position.y - 0.06), Vector3(TUPA.size.x, WALL_H, 0.12))
	# Ikkuna takaseinällä: lasi, puitteet ja ikkunalauta, verho sivuilla.
	var wz := TUPA.position.y + 0.01
	B.mesh(self, B.boxm(Vector3(2.4, 1.3, 0.03)), Vector3(0, 1.55, wz), Color(0.62, 0.78, 0.9))
	for x in [-1.2, 0.0, 1.2]:
		B.mesh(self, B.boxm(Vector3(0.07, 1.36, 0.06)), Vector3(x, 1.55, wz + 0.02), Color(0.95, 0.95, 0.93))
	for y in [0.9, 2.2]:
		B.mesh(self, B.boxm(Vector3(2.48, 0.07, 0.06)), Vector3(0, y, wz + 0.02), Color(0.95, 0.95, 0.93))
	B.mesh(self, B.boxm(Vector3(2.6, 0.04, 0.22)), Vector3(0, 0.88, wz + 0.1), Color(0.95, 0.95, 0.93))
	for sx in [-1.0, 1.0]:
		B.mesh(self, B.boxm(Vector3(0.5, 1.6, 0.04)), Vector3(sx * 1.5, 1.5, wz + 0.08), Color(0.62, 0.58, 0.4))
	# Patteri ikkunan alla.
	for i in 12:
		B.mesh(self, B.boxm(Vector3(0.05, 0.5, 0.08)), Vector3(-0.66 + i * 0.12, 0.45, wz + 0.12), Color(0.92, 0.92, 0.9))


## Seinä: yläosa vaalea, alaosa (1,1 m) öljymaalilla, törmäys koko korkeudelta.
func _wall(base: Vector3, size: Vector3) -> void:
	var low := minf(1.1, size.y)
	B.box(self, Vector3(size.x, low, size.z), base + Vector3(0, low * 0.5, 0), PANEL)
	if size.y > low:
		B.mesh(self, B.boxm(Vector3(size.x, size.y - low, size.z)), base + Vector3(0, low + (size.y - low) * 0.5, 0), WALL)


## Tupa: kerrossängyt sivuseinillä (päädyt seinää vasten, jalkopää käytävälle keskelle), pinkat jalkopäissä, vaatekaapit
## oven seinällä, pöytä ja jakkarat ikkunan edessä, kattolamput.
func _build_tupa() -> void:
	for sx: float in [-1.0, 1.0]:
		for zc: float in [-3.2, -5.6]:
			_kerrossanky(Vector3(sx * (TUPA.end.x - 1.02), 0, zc), sx)
	# Vaatekaapit oven seinällä tuvan puolella: neljä kummallakin puolella ovea, kaksi auki.
	var k := 0
	for sx: float in [-1.0, 1.0]:
		for i in 4:
			var x := sx * (0.85 + i * 0.6)
			_kaappi(Vector3(x, 0, TUPA.end.y - 0.3), k == 1 or k == 6)
			k += 1
	# Pöytä ja jakkarat.
	var tz := -7.0
	B.box(self, Vector3(1.4, 0.04, 0.8), Vector3(0, 0.74, tz), Color(0.7, 0.55, 0.36))
	for sx in [-0.62, 0.62]:
		for sz in [-0.32, 0.32]:
			B.mesh(self, B.boxm(Vector3(0.05, 0.72, 0.05)), Vector3(sx, 0.36, tz + sz), Color(0.3, 0.3, 0.3))
	for p: Vector3 in [Vector3(-0.95, 0, tz), Vector3(0.95, 0, tz), Vector3(0.3, 0, tz + 0.65)]:
		B.mesh(self, B.cyl(0.17, 0.17, 0.04, 14), p + Vector3(0, 0.46, 0), Color(0.68, 0.52, 0.32))
		for a in 3:
			var ang := TAU * a / 3.0
			B.tube(self, p + Vector3(cos(ang) * 0.12, 0.45, sin(ang) * 0.12), p + Vector3(cos(ang) * 0.18, 0.0, sin(ang) * 0.18), 0.012, Color(0.3, 0.3, 0.3))
	# Pöydällä: muki ja korttipakka.
	B.mesh(self, B.cyl(0.04, 0.035, 0.09, 12), Vector3(0.3, 0.81, tz - 0.1), Color(0.9, 0.9, 0.86))
	B.mesh(self, B.boxm(Vector3(0.09, 0.02, 0.06)), Vector3(-0.25, 0.77, tz + 0.1), Color(0.75, 0.1, 0.1))
	for z in [-2.8, -6.0]:  # kattolamppu (kupu)
		B.mesh(self, B.cyl(0.18, 0.28, 0.12, 14), Vector3(0, WALL_H - 0.12, z), Color(0.96, 0.95, 0.9))
	var light := OmniLight3D.new()
	light.position = Vector3(0, 2.3, -4.6)
	light.omni_range = 7.0
	light.light_energy = 0.6
	light.light_color = Color(1.0, 0.96, 0.86)
	add_child(light)


## Kerrossänky: harmaa teräsputkirunko, kaksi patjaa (pedattu: harmaa huopa kireällä, lakanan käänne pääpuolessa, tyyny
## pääpuolessa seinää vasten) ja kummankin punkan jalkopäässä pinkka. side = -1 vasen, +1 oikea seinä (pää seinää vasten).
func _kerrossanky(c: Vector3, side: float) -> void:
	var L := 2.0
	var W := 0.9
	var body := StaticBody3D.new()
	body.position = c
	add_child(body)
	body.add_child(B.box_shape(Vector3(L, 1.7, W), Vector3(0, 0.85, 0)))
	for x in [-L * 0.5, L * 0.5]:
		for z in [-W * 0.5, W * 0.5]:
			B.mesh(self, B.boxm(Vector3(0.04, 1.75, 0.04)), c + Vector3(x, 0.875, z), STEEL)
	for y in [0.42, 1.38]:
		for z in [-W * 0.5, W * 0.5]:
			B.mesh(self, B.boxm(Vector3(L, 0.04, 0.04)), c + Vector3(0, y, z), STEEL)
		for x in [-L * 0.5, L * 0.5]:
			B.mesh(self, B.boxm(Vector3(0.04, 0.04, W)), c + Vector3(x, y, 0), STEEL)
		_vuode(c + Vector3(0, y + 0.02, 0), L, W, side)
		punkat += 1
	# Tikkaat jalkopäässä.
	var fx := c.x - side * L * 0.5
	for y in [0.7, 1.0]:
		B.mesh(self, B.boxm(Vector3(0.03, 0.03, W)), Vector3(fx, y, c.z), STEEL)


## Pedattu vuode: patja, huopa kireällä ja reunat taitettu alle, lakanan käänne ja tyyny pääpuolessa (seinän puolella),
## pinkka jalkopäässä.
func _vuode(top: Vector3, L: float, W: float, side: float) -> void:
	B.mesh(self, B.boxm(Vector3(L - 0.04, 0.12, W - 0.06)), top + Vector3(0, 0.06, 0), Color(0.85, 0.82, 0.72))
	B.mesh(self, B.boxm(Vector3(L - 0.02, 0.03, W - 0.02)), top + Vector3(0, 0.13, 0), GREY_BLANKET)
	for z in [-1.0, 1.0]:  # huovan reuna taitettu alle (tumma raita)
		B.mesh(self, B.boxm(Vector3(L - 0.02, 0.1, 0.012)), top + Vector3(0, 0.08, z * (W * 0.5 - 0.005)), GREY_BLANKET.darkened(0.15))
	var head := top + Vector3(side * (L * 0.5 - 0.35), 0, 0)
	B.mesh(self, B.boxm(Vector3(0.3, 0.032, W - 0.01)), head + Vector3(-side * 0.1, 0.15, 0), Color(0.96, 0.96, 0.94))  # lakanan käänne
	var pillow := B.mesh(self, B.boxm(Vector3(0.36, 0.1, W - 0.2)), head + Vector3(side * 0.08, 0.2, 0), Color(0.97, 0.97, 0.95))
	pillow.scale = Vector3(1.0, 1.0, 1.0)
	_pinkka(top + Vector3(-side * (L * 0.5 - 0.3), 0.145, 0), side)


## Pinkka: taitetut vaatteet päällekkäin reunat suorassa (alhaalta: M/62-takki oliivi, housut, harmaa verkkari, sukat,
## valkoinen pyyhe päällimmäisenä). Jokainen kerros eri paksuinen, taitekohdat tummempina viivoina.
func _pinkka(base: Vector3, _side: float) -> void:
	var layers := [[0.055, Color(0.33, 0.38, 0.24)], [0.045, Color(0.3, 0.35, 0.22)], [0.04, Color(0.45, 0.46, 0.47)],
		[0.025, Color(0.2, 0.22, 0.18)], [0.035, Color(0.97, 0.97, 0.95)]]
	var y := 0.0
	for l: Array in layers:
		var t: float = l[0]
		B.mesh(self, B.boxm(Vector3(0.32, t, 0.38)), base + Vector3(0, y + t * 0.5, 0), l[1])
		B.mesh(self, B.boxm(Vector3(0.322, 0.004, 0.382)), base + Vector3(0, y + t - 0.002, 0), (l[1] as Color).darkened(0.25))
		y += t
	pinkat += 1


## Peltinen vaatekaappi (0,6 x 0,55 x 1,8 m), harmaanvihreä, tuuletusraot ja nimilappu. open: ovi auki, hyllyillä pinkat
## ja kypärä, naulakossa maastopuku.
func _kaappi(c: Vector3, open: bool) -> void:
	var col := Color(0.5, 0.56, 0.5)
	var body := StaticBody3D.new()
	body.position = c + Vector3(0, 0.9, 0)
	add_child(body)
	body.add_child(B.box_shape(Vector3(0.6, 1.8, 0.55)))
	var front := -1.0  # ovi tuvan puolella (-Z)
	if not open:
		B.mesh(self, B.boxm(Vector3(0.58, 1.8, 0.55)), c + Vector3(0, 0.9, 0), col)
		for i in 4:
			B.mesh(self, B.boxm(Vector3(0.3, 0.012, 0.01)), c + Vector3(0, 1.55 + i * 0.04, front * 0.28), col.darkened(0.4))
		B.mesh(self, B.boxm(Vector3(0.12, 0.05, 0.01)), c + Vector3(0, 1.3, front * 0.28), Color(0.95, 0.95, 0.9))
		B.mesh(self, B.boxm(Vector3(0.03, 0.12, 0.02)), c + Vector3(0.22, 1.0, front * 0.285), Color(0.25, 0.25, 0.25))
		return
	# Auki: kuori (sivut, takaseinä, katto, pohja), hyllyt ja sisältö, ovi 100° auki.
	for x in [-0.29, 0.29]:
		B.mesh(self, B.boxm(Vector3(0.02, 1.8, 0.55)), c + Vector3(x, 0.9, 0), col)
	B.mesh(self, B.boxm(Vector3(0.58, 1.8, 0.02)), c + Vector3(0, 0.9, 0.265), col.darkened(0.1))
	for y in [0.02, 1.79, 1.45, 1.15]:
		B.mesh(self, B.boxm(Vector3(0.56, 0.02, 0.53)), c + Vector3(0, y, 0), col.lightened(0.05))
	_pinkka(c + Vector3(-0.08, 1.46, 0.0), 1.0)
	_pinkka(c + Vector3(-0.08, 1.16, 0.0), 1.0)
	var kyp := B.mesh(self, B.sphere(0.13, 14), c + Vector3(0.15, 1.88, 0), Sotilas.OLIVE)
	kyp.scale = Vector3(1.0, 0.7, 1.1)
	# Maastopuku henkarissa.
	B.mesh(self, B.boxm(Vector3(0.4, 0.6, 0.06)), c + Vector3(0, 0.78, 0.05), Sotilas.M91[1])
	B.mesh(self, B.boxm(Vector3(0.36, 0.45, 0.05)), c + Vector3(0, 0.32, 0.08), Sotilas.M91[2])
	var door := Node3D.new()
	door.position = c + Vector3(0.3, 0, front * 0.275)
	door.rotation.y = deg_to_rad(-100.0)
	add_child(door)
	B.mesh(door, B.boxm(Vector3(0.58, 1.78, 0.02)), Vector3(-0.29, 0.9, 0), col)
	B.mesh(door, B.boxm(Vector3(0.12, 0.05, 0.01)), Vector3(-0.29, 1.3, -0.012), Color(0.95, 0.95, 0.9))


## Käytävä: muiden tupien ovet (numerokyltit), ilmoitustaulu, sammutin, kattolamput ja porraskäytävän ovi.
func _build_corridor() -> void:
	var zb := KAYTAVA.position.y
	for i: int in [0, 1, 2, 4]:
		var x := -7.5 + i * 3.6
		if absf(x) < 1.2:
			continue
		B.mesh(self, B.boxm(Vector3(0.95, 2.1, 0.06)), Vector3(x, 1.05, zb + 0.01), Color(0.55, 0.4, 0.25))
		B.mesh(self, B.boxm(Vector3(0.04, 0.04, 0.08)), Vector3(x + 0.36, 1.0, zb + 0.06), Color(0.8, 0.75, 0.6))
		var n := B.sign_plate(self, "TUPA %d" % (101 + i if i < 3 else 105), Color(0.97, 0.97, 0.95), Color(0.1, 0.1, 0.1), 0.14, 40, Color(0.2, 0.2, 0.2))
		n.position = Vector3(x, 2.3, zb + 0.06)
	var oma := B.sign_plate(self, "TUPA 104", Color(0.97, 0.97, 0.95), Color(0.1, 0.1, 0.1), 0.14, 40, Color(0.2, 0.2, 0.2))
	oma.position = Vector3(-0.85, 1.9, zb + 0.06)
	# Ilmoitustaulu: korkkilevy ja paperilaput.
	B.mesh(self, B.boxm(Vector3(1.2, 0.8, 0.03)), Vector3(4.6, 1.5, zb + 0.02), Color(0.7, 0.55, 0.38))
	for i in 5:
		B.mesh(self, B.boxm(Vector3(0.2, 0.28, 0.01)), Vector3(4.15 + i * 0.22, 1.5 + (0.12 if i % 2 == 0 else -0.14), zb + 0.04), Color(0.97, 0.97, 0.93))
	var it := B.sign_plate(self, "ILMOITUKSET", Color(0.97, 0.97, 0.95), Color(0.1, 0.1, 0.1), 0.12, 34, Color(0.2, 0.2, 0.2))
	it.position = Vector3(4.6, 2.03, zb + 0.04)
	# Sammutin.
	B.mesh(self, B.cyl(0.08, 0.08, 0.5, 12), Vector3(7.0, 0.55, zb + 0.12), Color(0.8, 0.08, 0.06))
	# Porraskäytävän ovi (+X-pää) ja lamppu.
	B.mesh(self, B.boxm(Vector3(0.06, 2.1, 1.1)), Vector3(KAYTAVA.end.x - 0.01, 1.05, 0), Color(0.45, 0.32, 0.2))
	B.mesh(self, B.boxm(Vector3(0.04, 1.2, 0.5)), Vector3(KAYTAVA.end.x - 0.03, 1.35, 0), Color(0.6, 0.75, 0.85))
	var ulos := B.sign_plate(self, "PORRAS B · ULOS", Color(0.1, 0.55, 0.25), Color(0.97, 0.97, 0.95), 0.14, 40, Color(0.95, 0.95, 0.9))
	ulos.position = Vector3(KAYTAVA.end.x - 0.06, 2.35, 0)
	ulos.rotation.y = -PI / 2.0
	for x in [-6.0, -1.5, 3.0, 7.5]:
		B.mesh(self, B.boxm(Vector3(0.9, 0.05, 0.2)), Vector3(x, WALL_H - 0.05, 0), Color(0.97, 0.97, 0.93))
	var cl := OmniLight3D.new()
	cl.position = Vector3(0, 2.4, 0)
	cl.omni_range = 11.0
	cl.light_energy = 0.4
	add_child(cl)


## Tuvanvanhin pöydän luona (M91-puku, ei kypärää) ja tupakaveri vaatekaapin luona verkkareissa.
func _build_people() -> void:
	_vanhin = Looks.make(self, Sotilas.look({"skin": Color(0.95, 0.8, 0.7), "hair": "Hair_Buzzed", "hair_color": Color(0.45, 0.32, 0.2), "height": 1.79}))
	Sotilas.dress(_vanhin, false, false)
	_vanhin.position = Vector3(-0.9, 0, -6.1)
	_vanhin.rotation.y = B.yaw_to(Vector3(0.3, 0, 1))
	_vanhin.play("Idle", 0.0)
	_bubble = B.bubble(_vanhin, Vector3(0, 1.95, 0), Color.WHITE, 0.7)
	var kaveri := Looks.make(self, {"model": "male", "shirt": Color(0.36, 0.4, 0.3), "pants": Color(0.4, 0.42, 0.44), "shoes": Color(0.9, 0.9, 0.88),
		"skin": Color(1.0, 0.86, 0.76), "hair": "Hair_Buzzed", "hair_color": Color(0.8, 0.65, 0.4), "height": 1.75})
	kaveri.position = Vector3(1.75, 0, -2.0)
	kaveri.rotation.y = B.yaw_to(Vector3(0, 0, 1))
	kaveri.play("Interact", 0.0)
