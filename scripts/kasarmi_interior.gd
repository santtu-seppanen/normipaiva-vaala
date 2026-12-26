extends Node3D
## KASARMI 1:n (Pioneeri- ja viestikasarmi, Hoikankangas) sisältä: porras B:n ovelta käytävä ja tupa 104 (retki_varuskunta.gd
## enter_kasarmi, erillinen tasku kartan ulkopuolella). Kävely player_walker.gd:llä ylhäältä kuvattuna, kuten pelin muut
## sisätilat. 60-luvun kasarmin tupa (8 miestä): neljä kerrossänkyä (punkat) sivuseinillä päädyt seinää vasten, vuoteet
## pedattu (harmaa villahuopa kireällä, lakanan valkoinen käänne pääpuolessa), jokaisen punkan jalkopäässä pinkka (taiteltu
## M/62-takki, housut, verkkari, valkoinen pyyhe päällimmäisenä, reunat suorassa), oven seinällä peltiset vaatekaapit (kaksi
## auki: hyllyillä pinkat, naulassa maastopuku), keskellä pöytä ja jakkarat, ikkuna takaseinällä, lattiassa linoleum.
## Kaappien päällä reput ja kypärät, takaseinällä hylly pakkeineen ja kenttäpulloineen. Käytävällä muiden tupien ovet
## numerokyltein, päivystäjän pöytä avaintauluineen, asetelineet, kenkähuollon penkki, ilmoitustaulu ja sammutin. Tilan mitat ja kalusteet ovat arvio (ei kuvaa
## tämän kasarmin tuvasta; yleinen puolustusvoimien tupa 1960–90-luvuilla).
## Paikallinen: käytävä x-akselin suuntaan (porraskäytävän ovi +X-päässä), tupa käytävästä -Z:aan, kamera +Z-puolelta.
## Kohteet: "kasarmi_ulos" (porraskäytävän ovi), "punkka" (oma punkka: lepää hetki), "tupalainen" (tuvanvanhin juttelee).

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Sotilas := preload("res://scripts/sotilas.gd")
const Walker := preload("res://scripts/player_walker.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Ravintola := preload("res://scripts/ravintola.gd")

const KAYTAVA := Rect2(-10.0, -1.2, 20.0, 2.4)
const TUPA := Rect2(-3.0, -8.2, 6.0, 7.0)
const WALL_H := 2.8
const LINO := Color(0.62, 0.55, 0.42)
const WALL := Color(0.86, 0.85, 0.78)
const PANEL := Color(0.55, 0.62, 0.55)  # seinän alaosan öljymaali
const GREY_BLANKET := Color(0.42, 0.43, 0.42)
const STEEL := Color(0.58, 0.6, 0.55)
const PANEELI_H := 1.15
const OVI_W := 1.1
const KAAPPI_Z := -1.625  # kaapin selkä on kiinni oviseinän tuvan puolessa (-1,34)
## Muut tuvat: [oven keskikohta x, kyltti].
const TUVAT := [[-7.5, "TUPA 101"], [-3.9, "TUPA 102"], [6.9, "TUPA 105"]]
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
var _ikkuna: Node3D
var _kello: Node3D
var _kupu: SphereMesh
var _erat := {}  # nimi -> S.Era: saman kankaan osat yhteen verkkoon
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
	S.yhdista(self)
	_build_people()
	walker = Walker.new()
	walker.alusta = "linoleum"
	walker.position = spots.kasarmi_ulos[0]
	# Oviaukon alue ulottuu reilusti molempiin huoneisiin: kävelijä kutistaa jokaista aluetta säteensä verran (BOUND_MARGIN),
	# ja kutistettujenkin alueiden pitää limittyä, muuten ovi on umpinainen (V-694).
	walker.bounds = [KAYTAVA, Rect2(-OVI_W * 0.5, KAYTAVA.position.y - 1.2, OVI_W, 2.4), TUPA]
	add_child(walker)


func enter() -> void:
	ensure_built()
	active = true
	walker.position = spots.kasarmi_ulos[0] + Vector3(-1.0, 0, 0)
	walker.rotation.y = B.yaw_to(Vector3(-1, 0, 0))
	walker.activate()
	S.paivita_taivas([_ikkuna], S.kello_min(self))
	S.aseta_kello(_kello, S.kello_min(self))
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

## Kuori (sisustus.gd): käytävällä mosaiikkibetoni, tuvassa linoleumi, seinissä vaalea maali ja alaosassa öljymaali. Käytävän
## etuseinä on matala (kamera katsoo yli). Käytävän takaseinä on samalla tuvan oviseinä, joten tuvan seinät alkavat sen takaa.
func _build_rooms() -> void:
	var seina := K.tapetti(WALL, WALL, WALL, 3, 0.3, 0.12, PANEELI_H, PANEL)
	var kx := KAYTAVA.end.x
	var kz := KAYTAVA.end.y
	var tx := TUPA.end.x
	var tz := TUPA.position.y
	var saumaz := -kz - S.T * 0.5  # lattioiden raja kynnyksen alla
	var kaytava := K.lattia(5, Color(0.42, 0.4, 0.35), Color(0.27, 0.25, 0.22), 1.6)
	var etu := kz + S.T
	S.pinta(self, Vector3(kx * 2.0 + 2.0 * S.T, 0.1, etu - saumaz), Vector3(0, -0.05, (etu + saumaz) * 0.5), kaytava)
	var taka := tz - S.T
	S.pinta(self, Vector3(tx * 2.0 + 2.0 * S.T, 0.1, saumaz - taka), Vector3(0, -0.05, (saumaz + taka) * 0.5), K.lattia(0, LINO, LINO.darkened(0.07), 0.7))
	S.puu(self, Vector3(OVI_W, 0.022, S.T + 0.03), Vector3(0, 0.011, -kz - S.T * 0.5), Color(0.4, 0.27, 0.16))
	B.mesh(self, B.boxm(Vector3(80, 0.2, 80)), Vector3(0, -0.4, -3.0), Color(0.03, 0.03, 0.035))
	# [a, b, korkeus, aukot]: huone jää kulkusuunnasta oikealle.
	var ulos_u := kz - 0.55
	var aukko := [kx - OVI_W * 0.5, kx + OVI_W * 0.5, 0.0, 2.2]
	var ovet: Array = [aukko]
	for o: Array in TUVAT:
		ovet.append([kx + float(o[0]) - 0.475, kx + float(o[0]) + 0.475, 0.0, 2.1])
	var tupa_alku := -kz - S.T - 0.13
	var sivut := [
		[Vector2(-kx, -kz), Vector2(kx, -kz), WALL_H, ovet],
		[Vector2(kx, -kz), Vector2(kx, kz), WALL_H, [[ulos_u, ulos_u + 1.1, 0.0, 2.15]]],
		[Vector2(kx, kz), Vector2(-kx, kz), S.ETU_H, []],
		[Vector2(-kx, kz), Vector2(-kx, -kz), WALL_H, []],
		[Vector2(tx, tz), Vector2(tx, tupa_alku), WALL_H, []],
		[Vector2(-tx, tupa_alku), Vector2(-tx, tz), WALL_H, []],
		[Vector2(-tx, tz), Vector2(tx, tz), WALL_H, [[tx - 1.2, tx + 1.2, 0.92, 2.24]]],
	]
	for v: Array in sivut:
		var au: Array = v[3]
		S.seina(self, v[0], v[1], v[2], seina, au, WALL_H)
		var ma := au.filter(func(w: Array) -> bool: return w[2] < 0.05).map(func(w: Array) -> Array: return [w[0] - 0.07, w[1] + 0.07])
		S.lista(self, v[0], v[1], 0.0, 0.1, 0.014, Color(0.26, 0.24, 0.22), ma)
		if float(v[2]) > 1.0:  # maalattu raita öljymaalin yläreunassa
			var ra: Array = ma.duplicate()
			if v[0] == Vector2(-tx, tz):
				ra = [[tx - 1.27, tx + 1.27]]
			S.lista(self, v[0], v[1], PANEELI_H, 0.025, 0.003, Color(0.3, 0.36, 0.31), ra)
	# Tuvan puolen jalkalista oviseinällä.
	S.lista(self, Vector2(tx, -kz - S.T), Vector2(-tx, -kz - S.T), 0.0, 0.1, 0.014, Color(0.26, 0.24, 0.22), [[tx - 0.62, tx + 0.62]])
	# Tuvan oviaukon karmi (ovi on auki tupaan päin).
	var km := K.emali(Color(0.62, 0.6, 0.52))
	for sx: float in [-1.0, 1.0]:
		S.laatikko(self, Vector3(0.05, 2.2, S.T + 0.02), Vector3(sx * (OVI_W * 0.5 - 0.025), 1.1, -kz - S.T * 0.5), km)
		S.laatikko(self, Vector3(0.08, 2.28, 0.02), Vector3(sx * (OVI_W * 0.5 + 0.035), 1.14, -kz + 0.01), km)
	S.laatikko(self, Vector3(OVI_W, 0.05, S.T + 0.02), Vector3(0, 2.175, -kz - S.T * 0.5), km)
	S.laatikko(self, Vector3(OVI_W + 0.15, 0.08, 0.02), Vector3(0, 2.24, -kz + 0.01), km)
	# Ikkuna, verhot ja patterit.
	_ikkuna = S.ikkuna(2.4, 1.32, 3, 1)
	S.aseta(self, _ikkuna, Vector3(0, 0.92, tz))
	S.aseta(self, S.verhot(2.4, 1.32, K.kangas(Color(0.55, 0.52, 0.36), 5), 0.1, 0.42), Vector3(0, 0.92, tz))
	for x: float in [-0.62, 0.62]:
		S.aseta(self, K.patteri(1.05, true), Vector3(x, 0, tz))


## Kyltti seinän pintaan (p). Teksti piirretään isolla fontilla ja levy pienennetään, jotta pieni kyltti on terävä.
func _kyltti(teksti: String, p: Vector3, skaala: float, yaw := 0.0, pohja := Color(0.95, 0.95, 0.92), vari := Color(0.1, 0.1, 0.1)) -> void:
	var n := B.sign_plate(self, teksti, pohja, vari, 0.0, 48, vari.lerp(pohja, 0.25), "virallinen",
		{"laji": Kyltit.EMALI if "\n" not in teksti else Kyltit.PAPERI, "otsikko": true, "ruuvit": 1.0 if "\n" not in teksti else 0.0})
	Kyltit.skaalaa(n, skaala)
	n.rotation.y = yaw
	n.position = p + Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.02)


# --- Tupa -----------------------------------------------------------------------------------------------------------

## Tupa: kerrossängyt sivuseinillä (päädyt seinää vasten, jalkopää käytävälle keskelle), pinkat jalkopäissä, vaatekaapit
## oven seinällä, pöytä ja jakkarat ikkunan edessä, varustehylly ja siivousvälineet takanurkissa. Samaa kangasta olevat vuodevaatteet ja
## pikkutavarat kootaan yhteisiin verkkoihin (S.Era).
func _build_tupa() -> void:
	for e: String in ["patja", "huopa", "raita", "lakana", "tyyny", "pyyhe", "tavara"]:
		_erat[e] = S.Era.new()
	for sx: float in [-1.0, 1.0]:
		for zc: float in [-3.2, -5.6]:
			_kerrossanky(Vector3(sx * (TUPA.end.x - 1.02), 0, zc), sx)
	# Vaatekaapit oven seinällä tuvan puolella: neljä kummallakin puolella ovea, kaksi auki.
	var k := 0
	for sx: float in [-1.0, 1.0]:
		for i in 4:
			_kaappi(Vector3(sx * (0.85 + i * 0.6), 0, KAAPPI_Z), k == 1 or k == 6, k)
			k += 1
	_poyta(-7.0)
	_varustehylly(Vector3(TUPA.end.x, 0, -7.25))
	_siivousnurkka(Vector3(-TUPA.end.x, 0, -7.85))
	_kyltti("TUPA 104\nPunkat pedataan ennen aamupalaa\nLattia lakaistaan joka ilta\nHiljaisuus klo 22.00", Vector3(-TUPA.end.x, 1.75, -6.85), 0.24, PI / 2.0)
	S.aseta(self, S.loisteputki(1.5), Vector3(0, 2.62, TUPA.position.y), Vector3(0, 0, 1))
	S.aseta(self, S.loisteputki(1.5), Vector3(0, 2.6, TUPA.end.y - S.T), Vector3(0, 0, -1))
	S.aseta(self, S.sahko(1), Vector3(-0.72, 1.25, TUPA.end.y - S.T), Vector3(0, 0, -1))
	var kankaat := {"patja": K.kangas(Color(0.84, 0.83, 0.77), 1, Color(0.5, 0.56, 0.68), Color(0.42, 0.46, 0.58), 0.035),
		"huopa": K.kangas(GREY_BLANKET, 0, GREY_BLANKET.lightened(0.12), GREY_BLANKET.darkened(0.2), 0.012),
		"raita": K.kangas(Color(0.16, 0.2, 0.3), 0, Color(0.2, 0.25, 0.36), Color(0.1, 0.13, 0.2), 0.012),
		"lakana": K.kangas(Color(0.93, 0.93, 0.9), 5), "tyyny": K.kangas(Color(0.95, 0.95, 0.92), 5),
		"pyyhe": K.kangas(Color(0.82, 0.86, 0.9), 0, Color(0.9, 0.92, 0.94), Color(0.7, 0.76, 0.84), 0.01)}
	for e: String in _erat:
		(_erat[e] as S.Era).valmis(self, e.capitalize(), kankaat.get(e))
	S.valo(self, Vector3(0, 2.3, -4.6), Color(1.0, 0.96, 0.86), 0.6, 7.0)


## Kerrossänky: harmaa teräsputkirunko (tolpat, päätyjen putkikaaret ja pinnat, tikkaat jalkopäässä, jousipohja), kaksi pedattua
## punkkaa ja kummankin jalkopäässä pinkka, alla maiharit ja lenkkarit ja päädyssä pyyhe. side = -1 vasen, +1 oikea seinä (pää
## seinää vasten).
func _kerrossanky(c: Vector3, side: float) -> void:
	var L := 2.0
	var W := 0.9
	S.este(self, Vector3(L, 1.7, W), c + Vector3(0, 0.85, 0))
	var m := K.emali(STEEL)
	var kumi := B.mat(Color(0.08, 0.08, 0.08))
	for x: float in [-L * 0.5, L * 0.5]:
		for z: float in [-W * 0.5, W * 0.5]:
			S.osa(self, B.cyl(0.02, 0.02, 1.72, 10), c + Vector3(x, 0.87, z), m)
			S.osa(self, B.cyl(0.026, 0.026, 0.04, 10), c + Vector3(x, 0.02, z), kumi)
			S.osa(self, B.sphere(0.022, 10), c + Vector3(x, 1.73, z), m)
		for y: float in [0.74, 1.68]:  # päätykaari ja pinnat
			K.putki(self, c + Vector3(x, y, -W * 0.5), c + Vector3(x, y, W * 0.5), 0.014, m)
			for i in 3:
				var zz := -W * 0.25 + i * W * 0.25
				K.putki(self, c + Vector3(x, y - 0.3, zz), c + Vector3(x, y, zz), 0.007, m, 6)
	for y: float in [0.42, 1.38]:
		for z: float in [-W * 0.5, W * 0.5]:
			S.laatikko(self, Vector3(L, 0.045, 0.02), c + Vector3(0, y, z), m)
		for x: float in [-L * 0.5, L * 0.5]:
			S.laatikko(self, Vector3(0.02, 0.045, W), c + Vector3(x, y, 0), m)
		S.laatikko(self, Vector3(L - 0.04, 0.012, W - 0.04), c + Vector3(0, y - 0.004, 0), K.emali(STEEL.darkened(0.3)))  # jousipohja
		_vuode(c + Vector3(0, y + 0.005, 0), L, W, side)
		punkat += 1
	# Tikkaat jalkopäässä.
	var fx := c.x - side * L * 0.5
	for y: float in [0.98, 1.16]:
		K.putki(self, Vector3(fx, y, c.z - 0.45), Vector3(fx, y, c.z + 0.45), 0.013, m)
	var t: S.Era = _erat.tavara
	_kengat(t, Vector3(c.x - side * 0.72, 0, c.z - 0.2), -side, true)
	_kengat(t, Vector3(c.x - side * 0.72, 0, c.z + 0.1), -side, false)
	# Pyyhe alapunkan päätykaaressa: riippuu molemmin puolin putken yli.
	var py: S.Era = _erat.pyyhe
	var pz := c.z + 0.18
	for s: float in [-1.0, 1.0]:
		py.laatikko(Vector3(0.008, 0.3 + 0.04 * s, 0.34), Vector3(fx + s * 0.018, 0.755 - (0.3 + 0.04 * s) * 0.5, pz), Color.WHITE)
	py.lierio(0.022, 0.022, 0.34, Vector3(fx, 0.75, pz), Color.WHITE, Vector3(90, 0, 0))


## Pyöreäreunainen peite: laatikot ja yläreunojen lieriöt samaan verkkoon. ala = alareunan keskipiste.
static func _peite(e: S.Era, koko: Vector3, ala: Vector3, r: float) -> void:
	e.laatikko(Vector3(koko.x, koko.y - r, koko.z), ala + Vector3(0, (koko.y - r) * 0.5, 0), Color.WHITE)
	e.laatikko(Vector3(koko.x, r, koko.z - 2.0 * r), ala + Vector3(0, koko.y - r * 0.5, 0), Color.WHITE)
	for s: float in [-1.0, 1.0]:
		e.lierio(r, r, koko.x, ala + Vector3(0, koko.y - r, s * (koko.z * 0.5 - r)), Color.WHITE, Vector3(0, 0, 90), 16)


## Pedattu vuode: raitapatja, harmaa villahuopa kireällä (raidat päissä), lakanan käänne ja tyyny pääpuolessa (seinän puolella),
## pinkka jalkopäässä. top = jousipohjan yläpinta.
func _vuode(top: Vector3, L: float, W: float, side: float) -> void:
	_peite(_erat.patja, Vector3(L - 0.05, 0.12, W - 0.07), top, 0.03)
	var paa := side * (L * 0.5 - 0.02)
	var jalka := -side * (L * 0.5 - 0.02)
	var raja := side * (L * 0.5 - 0.62)
	_peite(_erat.huopa, Vector3(absf(raja - jalka), 0.115, W - 0.035), top + Vector3((raja + jalka) * 0.5, 0.022, 0), 0.03)
	for d: float in [0.5, 0.56]:  # huovan raidat jalkopäässä
		_peite(_erat.raita, Vector3(0.028, 0.116, W - 0.031), top + Vector3(jalka + side * d, 0.0225, 0), 0.03)
	_peite(_erat.lakana, Vector3(absf(paa - raja) + 0.1, 0.112, W - 0.042), top + Vector3((paa + raja) * 0.5 - side * 0.05, 0.02, 0), 0.03)
	_peite(_erat.lakana, Vector3(0.2, 0.121, W - 0.028), top + Vector3(raja - side * 0.06, 0.022, 0), 0.032)  # käänne huovan päällä
	var ty: S.Era = _erat.tyyny
	ty.b.add(B.capsule(0.12, 0.66), Transform3D(Basis.from_scale(Vector3(1.4, 0.62, 1.0)) * Basis(Vector3.RIGHT, PI / 2.0),
		top + Vector3(side * (L * 0.5 - 0.24), 0.185, 0)), Color.WHITE)
	_pinkka(top + Vector3(-side * (L * 0.5 - 0.26), 0.138, 0))


## Pinkka: taitetut vaatteet päällekkäin reunat suorassa (alhaalta: maastotakki, housut, harmaa verkkari, sukat ja valkoinen
## pyyhe päällimmäisenä). Kerroksen etu- ja takareuna on pyöreä taite, ja paksu vaate on kahdessa taitteessa.
func _pinkka(base: Vector3) -> void:
	var layers := [[0.056, Color(0.33, 0.38, 0.24), 2], [0.046, Color(0.27, 0.32, 0.2), 2], [0.04, Color(0.45, 0.46, 0.47), 2],
		[0.026, Color(0.2, 0.22, 0.18), 1], [0.036, Color(0.93, 0.93, 0.9), 2]]
	var e: S.Era = _erat.tavara
	var y := 0.0
	for l: Array in layers:
		var osia: int = l[2]
		var t: float = float(l[0]) / osia
		for i in osia:
			var c: Color = (l[1] as Color).darkened(0.07 * i)
			e.laatikko(Vector3(0.32, t * 0.96, 0.38 - t), base + Vector3(0, y + t * 0.5, 0), c)
			for s: float in [-1.0, 1.0]:
				e.lierio(t * 0.48, t * 0.48, 0.32, base + Vector3(0, y + t * 0.5, s * (0.19 - t * 0.5)), c, Vector3(0, 0, 90), 8)
			y += t
	pinkat += 1


## Kenkäpari lattialla kärki suuntaan sx (X): maiharit (varsi, nauhat, nahkapohja) tai valkoiset lenkkarit.
static func _kengat(e: S.Era, p: Vector3, sx: float, maihari: bool) -> void:
	var c := Color(0.06, 0.055, 0.05) if maihari else Color(0.86, 0.86, 0.84)
	for s: float in [-1.0, 1.0]:
		var q := p + Vector3(0, 0, s * 0.055)
		e.laatikko(Vector3(0.2, 0.02, 0.085), q + Vector3(0, 0.01, 0), Color(0.03, 0.03, 0.03) if maihari else Color(0.7, 0.7, 0.68))
		e.lierio(0.0425, 0.0425, 0.02, q + Vector3(sx * 0.1, 0.01, 0), Color(0.03, 0.03, 0.03) if maihari else Color(0.7, 0.7, 0.68))
		e.pallo(0.043, q + Vector3(sx * 0.085, 0.035, 0), c, Vector3(1.35, 0.95, 1.0))  # kärki
		e.laatikko(Vector3(0.12, 0.055, 0.074), q + Vector3(sx * 0.02, 0.047, 0), c)
		e.pallo(0.042, q + Vector3(-sx * 0.075, 0.045, 0), c, Vector3(0.9, 1.2, 0.95))  # kantapää
		if maihari:
			e.lierio(0.047, 0.04, 0.16, q + Vector3(-sx * 0.055, 0.14, 0), c, Vector3.ZERO, 12)
			e.lierio(0.05, 0.05, 0.012, q + Vector3(-sx * 0.055, 0.22, 0), c.lightened(0.08), Vector3.ZERO, 12)
			e.lierio(0.04, 0.04, 0.002, q + Vector3(-sx * 0.055, 0.227, 0), Color(0.02, 0.02, 0.02), Vector3.ZERO, 12)
		else:
			e.lierio(0.034, 0.034, 0.002, q + Vector3(-sx * 0.05, 0.095, 0), Color(0.3, 0.32, 0.4), Vector3.ZERO, 12)
			e.laatikko(Vector3(0.07, 0.012, 0.0755), q + Vector3(sx * 0.0, 0.05, 0), Color(0.15, 0.3, 0.6), Vector3(0, 0, sx * 25))
		for i in 4:
			var kx: float = sx * (0.055 - i * 0.022) if not maihari else -sx * (0.01 - i * 0.002)
			var ky := (0.078 + i * 0.005) if not maihari else (0.1 + i * 0.03)
			e.laatikko(Vector3(0.006, 0.005, 0.04), q + Vector3(kx, ky, 0), Color(0.95, 0.95, 0.93) if not maihari else Color(0.16, 0.15, 0.14))


## Peltinen vaatekaappi (0,6 x 0,55 x 1,8 m), harmaanvihreä: ovi kehyksineen, tuuletusraot, nimilappu, salpa ja munalukko, päällä
## reppu tai kypärä. open: ovi auki, hyllyillä pinkat, naulakossa maastopuku ja oven sisäpinnalla peili ja kuvia.
func _kaappi(c: Vector3, open: bool, nro: int) -> void:
	var col := Color(0.5, 0.56, 0.5)
	var m := K.emali(col)
	var e: S.Era = _erat.tavara
	S.este(self, Vector3(0.6, 1.8, 0.55), c + Vector3(0, 0.9, 0))
	var zf := c.z - 0.275  # ovi tuvan puolella (-Z)
	S.laatikko(self, Vector3(0.58, 0.08, 0.5), c + Vector3(0, 0.04, 0.02), K.emali(col.darkened(0.5)))
	if nro % 3 == 1:
		_reppu(c + Vector3(0, 1.8, 0.02))
	elif nro % 3 == 2:
		_kypara(c + Vector3(0.04, 1.8, 0), PI / 2.0, 0.0)
	var ovi := Node3D.new()
	ovi.name = "KaapinOvi"
	ovi.position = Vector3(c.x + 0.29, 0.08, zf)
	add_child(ovi)
	S.laatikko(ovi, Vector3(0.572, 1.7, 0.018), Vector3(-0.29, 0.86, 0), m)
	S.laatikko(ovi, Vector3(0.47, 0.72, 0.006), Vector3(-0.29, 0.46, -0.011), K.emali(col.lightened(0.05)))
	S.laatikko(ovi, Vector3(0.47, 0.72, 0.006), Vector3(-0.29, 1.25, -0.011), K.emali(col.lightened(0.05)))
	var o := S.Era.new()
	for i in 5:
		o.laatikko(Vector3(0.26, 0.008, 0.004), Vector3(-0.29, 1.44 + i * 0.03, -0.0145), col.darkened(0.6))
		o.laatikko(Vector3(0.26, 0.008, 0.004), Vector3(-0.29, 0.16 + i * 0.03, -0.0145), col.darkened(0.6))
	o.laatikko(Vector3(0.13, 0.05, 0.003), Vector3(-0.29, 1.28, -0.0155), Color(0.62, 0.62, 0.6))
	o.laatikko(Vector3(0.12, 0.04, 0.001), Vector3(-0.29, 1.28, -0.0175), Color(0.96, 0.95, 0.9))
	o.laatikko(Vector3(0.09, 0.006, 0.001), Vector3(-0.29, 1.287, -0.0185), Color(0.15, 0.15, 0.2))
	o.laatikko(Vector3(0.05, 0.004, 0.001), Vector3(-0.31, 1.272, -0.0185), Color(0.3, 0.3, 0.35))
	o.laatikko(Vector3(0.035, 0.12, 0.012), Vector3(-0.52, 0.86, -0.015), Color(0.6, 0.6, 0.6))
	o.laatikko(Vector3(0.03, 0.034, 0.014), Vector3(-0.52, 0.8, -0.026), Color(0.78, 0.62, 0.25))  # munalukko
	for sx: float in [-0.009, 0.009]:
		o.lierio(0.0025, 0.0025, 0.03, Vector3(-0.52 + sx, 0.825, -0.026), Color(0.75, 0.75, 0.75), Vector3.ZERO, 6)
	if not open:
		o.valmis(ovi, "Heloitus")
		S.laatikko(self, Vector3(0.592, 1.72, 0.53), c + Vector3(0, 0.94, 0.01), m)
		return
	# Oven sisäpinta (+Z): peili, perhekuva ja kalenteri.
	o.laatikko(Vector3(0.16, 0.22, 0.003), Vector3(-0.2, 1.3, 0.011), Color(0.75, 0.82, 0.86))
	o.laatikko(Vector3(0.1, 0.13, 0.002), Vector3(-0.42, 1.33, 0.011), Color(0.95, 0.95, 0.92), Vector3(0, 0, 4))
	o.laatikko(Vector3(0.085, 0.09, 0.001), Vector3(-0.42, 1.34, 0.0125), Color(0.45, 0.6, 0.75), Vector3(0, 0, 4))
	o.laatikko(Vector3(0.2, 0.28, 0.002), Vector3(-0.31, 0.92, 0.011), Color(0.93, 0.92, 0.86))
	o.laatikko(Vector3(0.17, 0.1, 0.001), Vector3(-0.31, 0.99, 0.0125), Color(0.3, 0.5, 0.36))
	for i in 5:
		o.laatikko(Vector3(0.16, 0.004, 0.001), Vector3(-0.31, 0.92 - i * 0.022, 0.0125), Color(0.5, 0.5, 0.5))
	o.valmis(ovi, "Heloitus")
	ovi.rotation.y = deg_to_rad(-100.0)
	# Kuori: sivut, takaseinä, katto, pohja ja hyllyt.
	for x: float in [-0.29, 0.29]:
		S.laatikko(self, Vector3(0.014, 1.72, 0.54), c + Vector3(x, 0.94, 0.005), m)
	S.laatikko(self, Vector3(0.58, 1.72, 0.014), c + Vector3(0, 0.94, 0.268), K.emali(col.darkened(0.1)))
	for y: float in [0.09, 1.793, 1.45, 1.15]:
		S.laatikko(self, Vector3(0.568, 0.014, 0.53), c + Vector3(0, y, 0), K.emali(col.lightened(0.05)))
	_pinkka(c + Vector3(-0.09, 1.458, -0.02))
	_pinkka(c + Vector3(-0.09, 1.158, -0.02))
	e.lierio(0.03, 0.03, 0.15, c + Vector3(0.18, 1.535, -0.05), Color(0.2, 0.45, 0.7))  # partavaahto, saippuakotelo, kirje
	e.pallo(0.03, c + Vector3(0.18, 1.61, -0.05), Color(0.95, 0.95, 0.95), Vector3(1, 0.5, 1))
	e.laatikko(Vector3(0.1, 0.035, 0.065), c + Vector3(0.17, 1.178, -0.08), Color(0.8, 0.35, 0.3))
	e.laatikko(Vector3(0.12, 0.006, 0.17), c + Vector3(0.17, 1.16, 0.08), Color(0.96, 0.95, 0.9), Vector3(0, 12, 0))
	# Maastopuku henkarissa: takki hihoineen ja sen alla housut.
	var cam := ShaderMaterial.new()
	cam.shader = Sotilas.camo_shader()
	K.putki(self, c + Vector3(-0.28, 1.1, 0.02), c + Vector3(0.28, 1.1, 0.02), 0.01, K.kromi())
	var puku := Node3D.new()
	puku.position = c + Vector3(-0.03, 0, 0.03)
	puku.rotation.y = 0.12
	add_child(puku)
	S.osa(puku, B.cyl(0.13, 0.19, 0.5, 14), Vector3(0, 0.78, 0), cam).scale = Vector3(1, 1, 0.42)
	S.osa(puku, B.cyl(0.05, 0.13, 0.05, 14), Vector3(0, 1.05, 0), cam).scale = Vector3(1, 1, 0.5)
	for sx: float in [-1.0, 1.0]:
		S.osa(puku, B.capsule(0.052, 0.52), Vector3(sx * 0.175, 0.77, 0.0), cam, Vector3(0, 0, sx * 9.0)).scale = Vector3(0.9, 1, 0.8)
		S.osa(puku, B.cyl(0.075, 0.06, 0.4, 12), Vector3(sx * 0.07, 0.35, 0.02), cam).scale = Vector3(1, 1, 0.6)


## Kenttäreppu makuulla kaapin päällä: pussi, kansiläppä, taskut ja hihnat (p = alapinta).
func _reppu(p: Vector3) -> void:
	var c := Color(0.29, 0.33, 0.21)
	var e: S.Era = _erat.tavara
	e.laatikko(Vector3(0.42, 0.2, 0.36), p + Vector3(0, 0.105, 0), c)
	for s: float in [-1.0, 1.0]:
		e.lierio(0.1, 0.1, 0.36, p + Vector3(s * 0.21, 0.105, 0), c, Vector3(90, 0, 0), 14)
	e.laatikko(Vector3(0.3, 0.13, 0.05), p + Vector3(0, 0.09, -0.2), c.lightened(0.05))
	e.laatikko(Vector3(0.44, 0.02, 0.38), p + Vector3(0, 0.212, -0.01), c.darkened(0.12))
	for x: float in [-0.11, 0.11]:
		e.laatikko(Vector3(0.026, 0.23, 0.006), p + Vector3(x, 0.11, -0.228), c.darkened(0.45))
		e.laatikko(Vector3(0.026, 0.006, 0.36), p + Vector3(x, 0.225, -0.05), c.darkened(0.45))
		e.laatikko(Vector3(0.034, 0.024, 0.008), p + Vector3(x, 0.14, -0.232), Color(0.6, 0.6, 0.58))


## Pöytä ja kolme jakkaraa ikkunan edessä: peltimukeja, korttipeli kesken, lehti ja pöytäradio ikkunalaudalla.
func _poyta(tz: float) -> void:
	var pv := Color(0.66, 0.5, 0.31)
	var po := K.poyta(Vector2(1.4, 0.8), 0, pv)
	S.aseta(self, po, Vector3(0, 0, tz))
	for p: Vector3 in [Vector3(-0.95, 0, tz), Vector3(0.95, 0, tz), Vector3(0.3, 0, tz + 0.65)]:
		S.aseta(self, K.jakkara(pv.darkened(0.1)), p)
	var y: float = po.get_meta("pinta_y")
	var e: S.Era = _erat.tavara
	for q: Array in [[Vector3(0.36, y, tz - 0.12), Color(0.24, 0.4, 0.3)], [Vector3(-0.48, y, tz + 0.02), Color(0.9, 0.9, 0.86)]]:
		var p: Vector3 = q[0]
		e.lierio(0.041, 0.038, 0.085, p + Vector3(0, 0.0425, 0), q[1], Vector3.ZERO, 18)
		e.lierio(0.037, 0.037, 0.002, p + Vector3(0, 0.0855, 0), Color(0.2, 0.12, 0.07), Vector3.ZERO, 18)
		for k: Array in [[0.022, 0.0], [0.062, 0.0], [0.042, 1.0]]:
			e.laatikko(Vector3(0.026, 0.007, 0.008) if k[1] == 0.0 else Vector3(0.007, 0.045, 0.008), p + Vector3(0.048 + 0.012 * float(k[1]), k[0], 0), q[1])
	# Kortit: pakka, kolme kasaa ja levitetty käsi.
	var val := Color(0.96, 0.95, 0.92)
	var pun := Color(0.72, 0.12, 0.12)
	e.laatikko(Vector3(0.062, 0.016, 0.09), Vector3(-0.06, y + 0.008, tz - 0.05), val, Vector3(0, 14, 0))
	e.laatikko(Vector3(0.055, 0.001, 0.083), Vector3(-0.06, y + 0.0168, tz - 0.05), pun, Vector3(0, 14, 0))
	for i in 5:
		var kk := Vector3(0.05 + i * 0.022, y + 0.001 + i * 0.0006, tz + 0.2 + absf(i - 2.0) * 0.005)
		e.laatikko(Vector3(0.062, 0.0006, 0.09), kk, val, Vector3(0, 24 - i * 12, 0))
		e.laatikko(Vector3(0.03, 0.0006, 0.045), kk + Vector3(0, 0.0005, 0), pun if i % 2 == 0 else Color(0.12, 0.12, 0.14), Vector3(0, 24 - i * 12, 0))
	e.laatikko(Vector3(0.28, 0.004, 0.38), Vector3(-0.42, y + 0.002, tz - 0.18), Color(0.9, 0.89, 0.84), Vector3(0, -16, 0))
	e.laatikko(Vector3(0.24, 0.001, 0.06), Vector3(-0.385, y + 0.0046, tz - 0.31), Color(0.7, 0.1, 0.1), Vector3(0, -16, 0))
	e.laatikko(Vector3(0.2, 0.001, 0.13), Vector3(-0.42, y + 0.0046, tz - 0.18), Color(0.55, 0.56, 0.55), Vector3(0, -16, 0))
	# Matkaradio ikkunalaudalla.
	var r := Vector3(0.7, 0.92, TUPA.position.y + 0.09)
	e.laatikko(Vector3(0.26, 0.15, 0.06), r + Vector3(0, 0.075, 0), Color(0.13, 0.13, 0.15))
	e.lierio(0.05, 0.05, 0.004, r + Vector3(-0.065, 0.07, 0.031), Color(0.3, 0.3, 0.32), Vector3(90, 0, 0), 20)
	e.laatikko(Vector3(0.1, 0.03, 0.003), r + Vector3(0.06, 0.11, 0.031), Color(0.92, 0.86, 0.6))
	for i in 2:
		e.lierio(0.013, 0.013, 0.012, r + Vector3(0.04 + i * 0.045, 0.05, 0.034), Color(0.75, 0.75, 0.75), Vector3(90, 0, 0), 14)
	e.lierio(0.002, 0.003, 0.3, r + Vector3(0.17, 0.27, 0), Color(0.8, 0.8, 0.8), Vector3(0, 0, -24), 6)


## Varustehylly oikealla seinällä takana (seina = seinän piste lattialla): puuhylly, tasoilla kypärät ja naulakossa taisteluvyöt.
func _varustehylly(seina: Vector3) -> void:
	var c := Color(0.58, 0.44, 0.28)
	var L := 1.5
	var x := seina.x - 0.19
	var e: S.Era = _erat.tavara
	for sz: float in [-1.0, 0.0, 1.0]:
		S.puu(self, Vector3(0.36, 1.7, 0.03), Vector3(x, 0.85, seina.z + sz * L * 0.5), c)
	for y: float in [0.12, 0.62, 1.12, 1.62]:
		S.puu(self, Vector3(0.36, 0.028, L), Vector3(x, y, seina.z), c.lightened(0.06))
	for t in 2:
		for i in 4:
			var p := Vector3(x, 0.634 + t * 0.5, seina.z - 0.56 + i * 0.375)
			_kypara(p, 0.0, 0.04 * ((i + t) % 2))
	for i in 2:
		_reppu_pysty(Vector3(x, 0.134, seina.z - 0.38 + i * 0.76))
	for i in 3:  # kenttäpullot ja pakit ylimmällä tasolla
		var p := Vector3(x, 1.634, seina.z - 0.5 + i * 0.5)
		e.lierio(0.075, 0.075, 0.14, p + Vector3(0, 0.07, 0), Color(0.31, 0.35, 0.24), Vector3.ZERO, 18)
		e.lierio(0.078, 0.078, 0.025, p + Vector3(0, 0.142, 0), Color(0.36, 0.4, 0.29), Vector3.ZERO, 18)
		e.lierio(0.05, 0.05, 0.16, p + Vector3(0, 0.08, 0.17), Color(0.22, 0.26, 0.17), Vector3.ZERO, 14)
		e.lierio(0.018, 0.018, 0.03, p + Vector3(0, 0.175, 0.17), Color(0.1, 0.1, 0.1), Vector3.ZERO, 10)
	S.este(self, Vector3(0.38, 1.7, L + 0.03), Vector3(x, 0.85, seina.z))


## Kypärä tasolla (p = alareuna, yaw = etusuunta X:stä): puolipallon kupu, leveä reuna ja leukahihna.
func _kypara(p: Vector3, yaw: float, vaalea: float) -> void:
	if _kupu == null:
		_kupu = SphereMesh.new()
		_kupu.is_hemisphere = true
		_kupu.radius = 0.13
		_kupu.height = 0.13
		_kupu.radial_segments = 24
		_kupu.rings = 8
	var e: S.Era = _erat.tavara
	var c := Sotilas.OLIVE.lightened(vaalea)
	var k := Basis(Vector3.UP, yaw)
	e.b.add(_kupu, Transform3D(k * Basis.from_scale(Vector3(1.12, 1.2, 0.95)), p + Vector3(0, 0.018, 0)), c)
	e.b.add(B.cyl(0.13, 0.143, 0.02, 24), Transform3D(k * Basis.from_scale(Vector3(1.12, 1.0, 0.95)), p + Vector3(0, 0.01, 0)), c.darkened(0.12))
	e.b.add(B.boxm(Vector3(0.02, 0.006, 0.2)), Transform3D(k, p + Vector3(0.06, 0.003, 0)), Color(0.12, 0.12, 0.1))


func _reppu_pysty(p: Vector3) -> void:
	var c := Color(0.27, 0.31, 0.2)
	var e: S.Era = _erat.tavara
	e.laatikko(Vector3(0.24, 0.36, 0.4), p + Vector3(0.02, 0.19, 0), c)
	e.lierio(0.12, 0.12, 0.4, p + Vector3(0.02, 0.35, 0), c.darkened(0.08), Vector3(90, 0, 0), 16)
	for s: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.05, 0.16, 0.15), p + Vector3(-0.12, 0.13, s * 0.1), c.lightened(0.06))
		e.laatikko(Vector3(0.006, 0.3, 0.024), p + Vector3(-0.146, 0.2, s * 0.1), c.darkened(0.45))


## Siivousvälineet vasemmassa takanurkassa: sinkkiämpäri, lattiaharja, kihveli ja rättipatteri.
func _siivousnurkka(seina: Vector3) -> void:
	var e: S.Era = _erat.tavara
	var p := seina + Vector3(0.28, 0, 0.12)
	S.osa(self, B.cyl(0.15, 0.11, 0.28, 20), p + Vector3(0, 0.14, 0), K.rosteri(Color(0.62, 0.64, 0.66)))
	e.lierio(0.138, 0.138, 0.004, p + Vector3(0, 0.281, 0), Color(0.25, 0.28, 0.3), Vector3.ZERO, 20)
	e.laatikko(Vector3(0.2, 0.02, 0.12), p + Vector3(0.05, 0.29, 0.02), Color(0.7, 0.68, 0.6), Vector3(8, 20, 14))
	# Harja nojaa seinään: varsi harjasta (lattialla) seinän pintaan.
	var h0 := seina + Vector3(0.24, 0.09, 0.52)
	K.putki(self, h0, seina + Vector3(0.02, 1.5, 0.46), 0.012, K.puu(Color(0.72, 0.56, 0.36), 1))
	S.puu(self, Vector3(0.06, 0.04, 0.4), h0 + Vector3(0, -0.01, 0), Color(0.6, 0.42, 0.24))
	e.laatikko(Vector3(0.05, 0.07, 0.39), h0 + Vector3(0, -0.055, 0), Color(0.2, 0.17, 0.13))
	e.laatikko(Vector3(0.22, 0.012, 0.24), seina + Vector3(0.46, 0.012, 0.16), Color(0.7, 0.12, 0.1))
	e.laatikko(Vector3(0.014, 0.05, 0.24), seina + Vector3(0.355, 0.03, 0.16), Color(0.7, 0.12, 0.1))


# --- Käytävä --------------------------------------------------------------------------------------------------------

## Käytävä: muiden tupien ovet (numerokyltit), päivystäjän pöytä, asetelineessä rynnäkkökiväärit, ilmoitustaulu, päiväjärjestys, sammutin,
## kello, kattolamput ja porraskäytävän ovi.
func _build_corridor() -> void:
	var zb := KAYTAVA.position.y
	var eteen := Vector3(0, 0, 1)
	var ovi_c := Color(0.5, 0.35, 0.21)
	for o: Array in TUVAT:
		S.aseta(self, S.ovi(0.95, 2.1, 0, ovi_c, Color(0.62, 0.6, 0.52)), Vector3(o[0], 0, zb), eteen)
		_kyltti(o[1], Vector3(o[0], 2.33, zb), 0.42)
	_kyltti("TUPA 104", Vector3(0, 2.42, zb), 0.42)
	_aseteline(Vector3(-5.7, 0, zb))
	_paivystaja(Vector3(2.35, 0, zb))
	_kyltti("PÄIVÄJÄRJESTYS\n6.00 Herätys\n6.15 Aamupala\n7.30 Palvelus\n11.00 Lounas\n16.30 Päivällinen\n17.30 Vapaa-aika\n21.45 Iltatoimet\n22.00 Hiljaisuus", Vector3(-2.15, 1.72, zb), 0.26, 0.0, Color(0.96, 0.95, 0.9), Color(0.1, 0.12, 0.2))
	S.aseta(self, S.ilmoitustaulu(Vector2(1.3, 0.86), 104, "ILMOITUKSET"), Vector3(4.75, 1.66, zb), eteen)
	S.aseta(self, S.sammutin(), Vector3(8.35, 0.55, zb), eteen)
	_kello = S.kello(0.17)
	S.aseta(self, _kello, Vector3(1.1, 2.32, zb), eteen)
	for x: float in [-9.0, 9.2]:
		S.aseta(self, K.patteri(1.0, true), Vector3(x, 0, zb), eteen)
	for x: float in [-5.7, 2.35, 4.75, 8.35]:
		S.aseta(self, S.loisteputki(1.2), Vector3(x, 2.58, zb), eteen)
	S.aseta(self, S.sahko(1), Vector3(-0.78, 1.28, zb), eteen)
	# Penkki ja kenkäharjat käytävän vasemmassa päässä.
	S.aseta(self, S.rimapenkki(1.5, Color(0.6, 0.45, 0.28), Color(0.2, 0.22, 0.2), false), Vector3(KAYTAVA.position.x + 0.32, 0, 0.1), Vector3(1, 0, 0))
	_kyltti("KENKIEN HUOLTO", Vector3(KAYTAVA.position.x, 1.75, 0.1), 0.32, PI / 2.0)
	var e := S.Era.new()
	var py := 0.46
	for i in 3:
		var p := Vector3(KAYTAVA.position.x + 0.3, py, -0.35 + i * 0.22)
		e.laatikko(Vector3(0.05, 0.025, 0.16), p + Vector3(0, 0.03, 0), Color(0.5, 0.32, 0.17), Vector3(0, 8 - i * 7, 0))
		e.laatikko(Vector3(0.045, 0.02, 0.15), p + Vector3(0, 0.01, 0), Color(0.1, 0.09, 0.08), Vector3(0, 8 - i * 7, 0))
	e.lierio(0.035, 0.035, 0.022, Vector3(KAYTAVA.position.x + 0.3, py + 0.011, 0.34), Color(0.1, 0.1, 0.12), Vector3.ZERO, 18)
	e.lierio(0.03, 0.03, 0.001, Vector3(KAYTAVA.position.x + 0.3, py + 0.0225, 0.34), Color(0.75, 0.15, 0.1), Vector3.ZERO, 18)
	_kengat(e, Vector3(KAYTAVA.position.x + 0.32, 0.0, 0.62), 1.0, true)
	e.valmis(self, "Kenkahuolto")
	# Porraskäytävän ovi (+X-pää).
	var oik := Vector3(-1, 0, 0)
	S.aseta(self, S.ovi(1.1, 2.15, 0, ovi_c, Color(0.62, 0.6, 0.52), {"lasi": true}), Vector3(KAYTAVA.end.x, 0, 0), oik)
	S.aseta(self, S.poistumiskyltti("PORRAS B · ULOS"), Vector3(KAYTAVA.end.x, 2.42, 0), oik)
	S.aseta(self, S.kuramatto(Vector2(1.0, 0.8)), Vector3(KAYTAVA.end.x - 0.55, 0, 0), oik)
	S.valo(self, Vector3(0, 2.4, 0), Color.WHITE, 0.4, 11.0)


## Aseteline käytävän seinällä: puurunko, perälevyjen kourut, piippujen lovet ja lukitustanko, kuusi rynnäkkökivääriä pystyssä
## (RK 62, sotilas.gd). seina = telineen keskikohta seinän juuressa.
func _aseteline(seina: Vector3) -> void:
	var c := Color(0.45, 0.32, 0.2)
	var L := 1.5
	S.puu(self, Vector3(L, 1.35, 0.025), seina + Vector3(0, 0.72, 0.0125), c)
	S.puu(self, Vector3(L, 0.06, 0.34), seina + Vector3(0, 0.1, 0.17), c.darkened(0.1))
	S.puu(self, Vector3(L, 0.09, 0.03), seina + Vector3(0, 0.17, 0.33), c)
	S.puu(self, Vector3(L, 0.05, 0.13), seina + Vector3(0, 1.02, 0.065), c)
	for sx: float in [-1.0, 1.0]:
		S.puu(self, Vector3(0.035, 1.38, 0.34), seina + Vector3(sx * L * 0.5, 0.69, 0.17), c.darkened(0.05))
	K.putki(self, seina + Vector3(-L * 0.5, 0.86, 0.17), seina + Vector3(L * 0.5, 0.86, 0.17), 0.009, K.kromi())
	S.laatikko(self, Vector3(0.05, 0.055, 0.022), seina + Vector3(L * 0.5 + 0.03, 0.83, 0.17), K.emali(Color(0.75, 0.6, 0.25)))
	for i in 6:
		var g := Sotilas.rk62()
		# Piippu ylös, lipas ja kahva huoneeseen päin.
		g.basis = Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, PI / 2.0)
		g.position = seina + Vector3(-0.6 + i * 0.24, 0.462, 0.085)
		add_child(g)
	_kyltti("ASETELINE · 1. JOUKKUE", seina + Vector3(0, 1.62, 0), 0.32)
	S.este(self, Vector3(L + 0.04, 1.4, 0.36), seina + Vector3(0, 0.7, 0.18))


## Päivystäjän pöytä seinän vieressä: puhelin, päiväkirja, avaintaulu ja pöytälamppu, tuoli pöydän päässä.
func _paivystaja(seina: Vector3) -> void:
	var c := Color(0.55, 0.4, 0.24)
	var h := 0.74
	S.puu(self, Vector3(1.15, 0.035, 0.58), seina + Vector3(0, h - 0.0175, 0.3), c.lightened(0.05))
	S.puu(self, Vector3(0.36, 0.66, 0.52), seina + Vector3(-0.37, 0.37, 0.29), c)
	for sz: float in [0.06, 0.54]:
		S.puu(self, Vector3(0.05, h - 0.035, 0.05), seina + Vector3(0.53, (h - 0.035) * 0.5, sz), c)
	var e := S.Era.new()
	for i in 3:
		e.laatikko(Vector3(0.33, 0.195, 0.012), seina + Vector3(-0.37, 0.16 + i * 0.21, 0.555), c.lightened(0.08))
		e.laatikko(Vector3(0.09, 0.014, 0.014), seina + Vector3(-0.37, 0.17 + i * 0.21, 0.566), Color(0.6, 0.6, 0.58))
	S.este(self, Vector3(1.15, h, 0.58), seina + Vector3(0, h * 0.5, 0.3))
	S.aseta(self, K.puhelin(Color(0.12, 0.13, 0.12)), seina + Vector3(-0.38, h, 0.26), Vector3(0.25, 0, 1))
	# Päiväkirja auki, kynä, leima ja kahvimuki.
	for s: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.17, 0.012, 0.25), seina + Vector3(0.12 + s * 0.086, h + 0.007, 0.34), Color(0.95, 0.94, 0.88), Vector3(0, 0, -s * 2.0))
		for i in 8:
			e.laatikko(Vector3(0.13, 0.0006, 0.0025), seina + Vector3(0.12 + s * 0.086, h + 0.0138, 0.25 + i * 0.024), Color(0.35, 0.4, 0.6))
	e.lierio(0.004, 0.004, 0.14, seina + Vector3(0.2, h + 0.018, 0.4), Color(0.1, 0.2, 0.6), Vector3(0, 30, 90), 8)
	e.lierio(0.04, 0.036, 0.085, seina + Vector3(0.44, h + 0.0425, 0.2), Color(0.24, 0.4, 0.3), Vector3.ZERO, 18)
	e.lierio(0.035, 0.035, 0.002, seina + Vector3(0.44, h + 0.0855, 0.2), Color(0.2, 0.12, 0.07), Vector3.ZERO, 18)
	# Avaintaulu seinällä.
	S.puu(self, Vector3(0.62, 0.36, 0.02), seina + Vector3(0.05, 1.5, 0.01), c.darkened(0.15))
	for i in 10:
		var p := seina + Vector3(-0.2 + (i % 5) * 0.125, 1.58 - (i / 5) * 0.15, 0.024)
		e.lierio(0.004, 0.004, 0.02, p, Color(0.8, 0.8, 0.78), Vector3(90, 0, 0), 6)
		if i != 3 and i != 8:
			e.laatikko(Vector3(0.026, 0.036, 0.004), p + Vector3(0, -0.028, 0.006), Color(0.85, 0.7, 0.2) if i % 2 == 0 else Color(0.7, 0.2, 0.15))
			e.laatikko(Vector3(0.007, 0.04, 0.003), p + Vector3(0.004, -0.062, 0.004), Color(0.72, 0.72, 0.7), Vector3(0, 0, 8))
	e.valmis(self, "Paivystaja")
	_kyltti("PÄIVYSTÄJÄ", seina + Vector3(0.05, 1.84, 0), 0.4, 0.0, Color(0.1, 0.25, 0.45), Color(0.97, 0.97, 0.95))
	var t := Ravintola.tuoli(0, Color(0.5, 0.36, 0.22), Color(0.3, 0.34, 0.26))
	S.aseta(self, t, seina + Vector3(0.95, 0, 0.36), Vector3(-1, 0, 0.12))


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
	kaveri.position = Vector3(1.75, 0, -2.2)
	kaveri.rotation.y = B.yaw_to(Vector3(0, 0, 1))
	kaveri.play("Interact", 0.0)
