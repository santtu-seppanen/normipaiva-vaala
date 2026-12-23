extends Node3D
## Mantan Grillin Mega Manta -haaste (Kajaani, Sudenpolku 15; pohja lihapiirakkahaaste). Pelataan
## FPS-näkymässä Mantan terassin etukulman pihapöydässä (kajaani.gd _build_manta, manta_frame): kädessä kameran edessä
## Mega Manta (pitkä paahdettu sämpylä paperissa, kansi nojaa taakse; täytteinä pihvi, kebab, makkaraviipaleet,
## salaatti, tomaatti, kurkku, kurkkusalaatti, raastettu juusto, oranssi ja punainen tulinen kastike ja valkoinen
## kastike yli laidan; tulkinta esikuvista, V-164), pöydällä tarjottimella lisää ja pöydän takana kioskin kylki
## ennätystauluineen. Ympärillä myyjä (tuli luukulta), ennätyksen haltija jääkäri Heikkinen (lomalla, palvelusasussa
## baretti päässä) ja jonon väkeä kommentoivat puhekuplissa tilanteen mukaan.
## Montako Mega Mantaa (ja osaa) ehdit syödä TIME sekunnissa? Hyppy haukkaa (pala katoaa sämpylästä), vasen ja oikea
## vuorotellen pureskelevat (CHEWS kertaa haukun jälkeen), sitten voi haukata taas. Jokainen haukku täyttää vatsaa ja
## nostaa polttoa (Mantan tulinen kastike); vatsa sulattaa ja poltto laantuu hitaasti, ja limu (eteen, pullo huulille)
## laskee polttoa ja vatsaa mutta vie hetken. Täysi vatsa: "Ei mahdu!", täysi poltto: "Suu palaa!", ja haaste päättyy.
## Mounttaus (F) / Esc luovuttaa. Tulos haukkuina (BITES = yksi Mega Manta). finished(bites, reason).
## Kehys = haastekehys (kajaani.manta_frame): origo pöydän keskellä lattian tasolla, -Z kioskin kylkeä kohti, X pöydän
## pituussuunta; kioskin etupääty on -back * X (back = kajaani.manta_ts). Hahmojen etu on -Z (character.gd).

signal finished(bites: int, reason: String)

const MG := preload("res://scripts/mg_draw.gd")
const Room := preload("res://scripts/ilta_room.gd")
const Legenda := preload("res://scripts/megamanta_legenda.gd")
const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Riemu := preload("res://scripts/riemu.gd")
const TIME := 60.0
const BITES := 8  # haukkua (paloja) Mega Mantaa kohti
const CHEWS := 2  # pureskeluja haukun jälkeen (vasen ja oikea vuorotellen)
const BITE_FILL := 0.058
const DIGEST := 0.006  # vatsa sulattaa sekunnissa
const BITE_HEAT := 0.085  # tulinen kastike nostaa polttoa haukulla
const COOL := 0.012  # poltto laantuu sekunnissa
const SODA := 0.1  # limu laskee vatsaa
const SODA_COOL := 0.3  # limu laskee polttoa
const SODA_T := 1.1
## Pöytä (kajaani.gd: kansi 0,8 x 1,7, penkit z = ±0,7, istuin y 0,465) ja kioskin kylki z = -2,65.
const TABLE_Y := 0.765
const SEAT_Y := 0.465
const WALL_Z := -2.62
const BOARD := Vector3(0.0, 2.0, WALL_Z)  # ennätystaulu kioskin kyljessä (kajaani.gd manta_board), katsoo +Z
const EYE := Vector3(0.0, 1.2, 0.86)
const LOOK := Vector3(0.0, 0.9, -1.5)
const TRAY := Vector3(0.12, TABLE_Y, -0.02)
## Sämpylä: pituus X-akselilla BITES * SLICE, kansi saranoitu takareunaan ja nojaa taakse (esikuvan tapaan).
const SLICE := 0.04
const HL := BITES * SLICE / 2.0  # puolipituus 0,16 m
const BUN_W := 0.05  # puolileveys
const BOTTOM_D := 0.03
const LID_H := 0.036
const CUT_Y := 0.03  # halkiotaso (pohjan alin kohta y = 0)
const LID_TILT := 2.05  # kansi aukeaa takareunan saranasta taakse (n. 117°)
const CRUST := Color(0.72, 0.42, 0.17)  # paahdettu kuori
const CRUST_DARK := Color(0.52, 0.28, 0.1)
const CRUMB := Color(0.97, 0.9, 0.72)
const TOAST := Color(0.86, 0.62, 0.32)  # paahtunut halkiopinnan reuna
const PATTY := Color(0.56, 0.34, 0.17)
const KEBAB := Color(0.55, 0.32, 0.17)
const SAUSAGE := Color(0.72, 0.36, 0.3)
const TOMATO := Color(0.86, 0.14, 0.08)
const CUKE := Color(0.22, 0.45, 0.16)
const CUKE_IN := Color(0.78, 0.88, 0.6)
const LETTUCE := Color(0.84, 0.92, 0.62)  # jäävuorisalaatti, vaalea
const RELISH := Color(0.42, 0.55, 0.12)
const CHEESE := Color(0.98, 0.8, 0.28)
const ORANGE := Color(0.98, 0.5, 0.14)  # Mantan oranssi kastike
const HOT := Color(0.82, 0.1, 0.04)  # tulinen punainen
const WHITE := Color(0.97, 0.96, 0.9)  # valkosipulikastike
const PAPER := Color(0.97, 0.96, 0.92)
## Katsojat: myyjä (sama asu kuin luukulla, kajaani.gd), jääkäri Heikkinen (lomalla palvelusasussa, kuten
## lomamiehet.gd), paperitehtaan vuoromies ja opiskelija jonosta.
const MYYJA := {"kuka": "manta_myyja", "model": "female", "shirt": Color(0.95, 0.95, 0.95), "pants": Color(0.2, 0.2, 0.25), "hair": "Hair_Long",
	"hair_color": Color(0.25, 0.17, 0.12), "height": 1.66, "belly": 0.3}
const HEIKKINEN := {"kuka": "heikkinen", "shirt": Color(0.42, 0.44, 0.34), "pants": Color(0.29, 0.31, 0.23), "shoes": Color(0.08, 0.08, 0.08),
	"shoe": "tyokenka", "hair": "Hair_Buzzed", "hair_color": Color(0.4, 0.3, 0.18), "height": 1.84, "bulk": 0.3}
const BARETTI := Color(0.2, 0.31, 0.16)
const PAPERIMIES := {"kuka": "paperimies", "shirt": Color(0.2, 0.32, 0.55), "pants": Color(0.22, 0.24, 0.3), "shoes": Color(0.2, 0.15, 0.1),
	"shoe": "tyokenka", "hair": "Hair_SimpleParted", "hair_color": Color(0.45, 0.35, 0.22), "height": 1.8, "belly": 0.8, "beard": true}
const OPISKELIJA := {"kuka": "opiskelija", "model": "female", "shirt": Color(0.75, 0.25, 0.3), "pants": Color(0.15, 0.18, 0.32), "shoes": Color(0.9, 0.9, 0.88),
	"shoe": "lenkkari", "hair": "Hair_Long", "hair_color": Color(0.75, 0.6, 0.35), "height": 1.66}
const NAMES := {"myyja": "Myyjä", "heikkinen": "Jääkäri Heikkinen", "paperimies": "Paperimies", "opiskelija": "Opiskelija"}
## Repliikit tilanteittain: [puhuja, repliikki].
const SAY := {
	"start": [["myyja", "Mega Manta, tulisella. Kello käy, kun mää sanon NYT!"],
		["heikkinen", "Kaks Mega Mantaa. Koko prikaati on yrittäny, kukaan ei oo rikkonu."]],
	"cheer": [["paperimies", "Haukkaa! Kolmosvuoron jälkeen mää syön tuon ennen ku bussi tulee."],
		["opiskelija", "Vauhtia, jono kattoo!"], ["paperimies", "Ei se kastike tapa. Melkein."],
		["opiskelija", "Jono on jo nurkan takana, kaikki tuli kattoon!"], ["myyja", "Pureskele, pureskele!"]],
	"doubt": [["heikkinen", "Siviili. Alokkaatkin syö nopeemmin."], ["heikkinen", "Kato sitä, naama punanen ku liikennevalo."],
		["myyja", "Tulinen on tulinen. Kukaan ei sanonu, että se on helppo."],
		["heikkinen", "Leirillä mää söin kaks ja lähin vielä yöharjotukseen."]],
	"hot": [["myyja", "Kastike on talon oma. Sitä ei laimenneta kenellekään."], ["paperimies", "Höyryää korvista!"],
		["heikkinen", "Nyt se polttaa. Hikikin tulee kohta otsasta."]],
	"soda": [["myyja", "Limu ei oo huijaamista."], ["heikkinen", "Limua? Metsässä juotiin vettä."], ["opiskelija", "Juo, juo, se sammuttaa!"]],
	"full": [["myyja", "Ämpäri on luukun alla, jos tarvii."], ["heikkinen", "Kohta tulee takasin. Mää oon nähny tämän ennenki."],
		["paperimies", "Älä nyt vaan pöytään."]],
	"tie": [["heikkinen", "Ei... tasan kaks?"], ["paperimies", "TASAN KAKS! Vielä haukku!"]],
	"record": [["myyja", "UUSI ENNÄTYS! Mää haen tussin!"], ["heikkinen", "Ei käy! Sulla oli pienemmät sämpylät!"]],
}
const COUNT := ["YKS MEGA!", "KAKS MEGAA!", "KOLME!", "NELJÄ!", "VIIS!", "KUUS!"]

var record := 16  # haukkuina (2 Mega Mantaa)
var record_holder := "Jääkäri Heikkinen"
var drunk := 0.0
var back := 1.0  # pöydän takapää (kioskin perä) +X:n puolella, -back = etupääty (kajaani.manta_ts)
var seller: Node3D  # kajaani.manta_seller: piiloon luukulta, myyjä tulee pöydän ääreen
var board: Node3D  # kajaani.manta_board: ennätystaulu kioskin kyljessä (legenda vetää viivan ja teippaa lapun)
var legend := false  # ensimmäinen ennätyksen rikkominen lavastetaan (megamanta_legenda.gd), main.gd asettaa
var recall := false  # legenda nähty: Heikkinen tai myyjä muistelee haasteen alussa
var legend_seen := false  # haaste päättyi legendaan (main.gd ei näytä ennätysviestiä päiväkirjarivin päälle)

var _hud: CanvasLayer
var _ui: Control
var _keys: Control
var _story := ""  # kerronta laatikossa ylhäällä (tulos)
var _done := false
var _reason := ""
var _t := -2.0  # alkulaskenta
var _bites := 0  # kaikki haukut (tulos)
var _bite := 0  # haukkuja nykyisestä Mega Mantasta
var _chew := 0
var _last := ""
var _belly := 0.0
var _heat := 0.0
var _soda_t := 0.0
var _jaw := 0.0
var _talk_t := 3.0
var _new_one := 0.0  # uusi Mega Manta nousee käteen
var _said := {}
var _bub := {}  # puhuja -> [repliikki, aika]

var _cam: Camera3D
var _cam_base := Basis()
var _manta: Node3D
var _slices: Array[Node3D] = []
var _bottle: Node3D
var _crumbs: CPUParticles3D
var _steam: CPUParticles3D
var _tray_mantas: Array[Node3D] = []
var _tray: Node3D
var _people := {}


func _ready() -> void:
	add_to_group("esc_lopettaa")  # Esc lopettaa pelin: taukovalikko ei aukea (menu.gd)
	_build_scene()
	_cam = Camera3D.new()
	_cam.fov = 70.0
	add_child(_cam)
	_cam.current = true
	_cam.position = EYE
	_cam.look_at(to_global(LOOK), Vector3.UP)
	_cam_base = _cam.basis
	_build_hand()
	_build_hud()
	_story = "Ennätys: %s, %s. Myyjä nostaa kätensä..." % [record_holder, mantas_text(record)]
	if recall:  # Mega Mantan kuninkaan legenda muistetaan: paperit ja mittaus
		var m: Array = Legenda.MUISTO.pick_random()
		_say(m[0], m[1], 4.0)
	else:
		_event("start")


func _exit_tree() -> void:
	if is_instance_valid(seller):
		seller.visible = true  # takaisin luukulle


## Haukut Mega Mantoina tekstiksi: "2 Mega Mantaa", "1,3 Mega Mantaa" (kymmenykset alaspäin).
static func mantas_text(bites: int) -> String:
	return "%s Mega Mantaa" % mantas_num(bites)


static func mantas_num(bites: int) -> String:
	if bites % BITES == 0:
		return str(bites / BITES)
	return ("%.1f" % (floorf(bites * 10.0 / BITES) / 10.0)).replace(".", ",")


# --- Rakennus ------------------------------------------------------------------

func _build_scene() -> void:
	# Punainen muovitarjotin pöydällä ja kolme Mega Mantaa paperissa odottamassa.
	_tray = Node3D.new()
	add_child(_tray)
	_tray.position = TRAY
	var tc := Color(0.75, 0.12, 0.1)
	B.mesh(_tray, B.boxm(Vector3(0.44, 0.012, 0.32)), Vector3(0, 0.006, 0), tc).material_override = _gloss(tc, 0.4)
	for sx in [-1.0, 1.0]:
		B.mesh(_tray, B.boxm(Vector3(0.012, 0.022, 0.32)), Vector3(sx * 0.214, 0.015, 0), tc.darkened(0.15))
		B.mesh(_tray, B.boxm(Vector3(0.44, 0.022, 0.012)), Vector3(0, 0.015, sx * 0.154), tc.darkened(0.15))
	for k in 3:
		var m := Node3D.new()
		_tray.add_child(m)
		m.position = Vector3(0.0, 0.013, -0.1 + k * 0.1)
		m.rotation.y = 0.04 * (k - 1)
		m.scale = Vector3.ONE * 0.62  # tarjottimella pienempinä (lähempänä silmää kädessä oleva on täysikokoinen)
		for i in BITES:
			var s := Node3D.new()
			s.position = Vector3((i - (BITES - 1) / 2.0) * SLICE, 0, 0)
			m.add_child(s)
			manta_slice(s, i, false)
		_tray_mantas.append(m)
	# Katsojat pöydän ympärillä: myyjä (etupään puolelta, luukulta) ja Heikkinen kädet puuskassa penkin takana kioskin
	# kyljen edessä (taulu jää väliin näkyviin), paperimies pöydän takapäässä ja opiskelija hänen takanaan.
	_person("myyja", MYYJA, Vector3(-back * 0.85, 0, -1.18))
	_person("heikkinen", HEIKKINEN, Vector3(back * 0.85, 0, -1.22))
	_person("paperimies", PAPERIMIES, Vector3(back * 1.38, 0, -0.25))
	_person("opiskelija", OPISKELIJA, Vector3(back * 1.65, 0, -1.0))
	Looks.add_beret(_people.heikkinen, BARETTI)
	arms_crossed(_people.heikkinen)
	if seller != null:
		seller.visible = false  # myyjä tuli luukulta pöydän ääreen


func _person(key: String, look: Dictionary, at: Vector3) -> void:
	var c := Looks.make(self, look)
	var to := EYE - at
	c.rotation.y = atan2(-to.x, -to.z)
	c.position = at
	c.play("Idle", 0.0)
	c.anim.advance(randf() * 1.5)
	c.set_meta("pose", "Idle")
	c.name = NAMES[key]
	_people[key] = c


## Kädet puuskassa (hahmon avaruudessa, kuten piirakka_game.gd Juntti).
static func arms_crossed(j: Node3D) -> void:
	for side in [["_l", -1.0], ["_r", 1.0]]:
		var s: float = side[1]
		j.set_ik("arm" + side[0], "upperarm" + side[0], "lowerarm" + side[0], "hand" + side[0], Vector3(-s * 0.12, 1.27, -0.21),
			Vector3(s * 0.4, 1.1, 0.2))


## Sämpylän profiili pituussuunnassa: tasainen keskeltä, pyöristyy päistä (1 keskellä, 0 kärjessä).
static func bun_f(x: float) -> float:
	return pow(maxf(0.0, 1.0 - pow(absf(x) / HL, 6.0)), 0.3)


## Yksi Mega Mantan pala (SLICE pitkä X-akselilla, k = järjestys vasemmalta, 0..BITES-1). Jokainen osa on umpinainen
## kappale palan sisällä, joten haukku piilottaa koko palan ja seuraavan palan omat päätypinnat (leipä, pihvi) jäävät
## näkyviin. Kerrokset alhaalta: paperi, paahdettu pohja, kurkkusalaatti, pihvi, kebab, makkaraviipaleet, tomaatti ja
## kurkku, salaattisilppu, raastettu juusto, oranssi ja punainen kastike siksakkina ja valkoinen kastike yli etureunan.
## Kansi nojaa taakse saranastaan (takareuna). lod = false: tarjottimen sämpylät vähemmillä paloilla.
static func manta_slice(s: Node3D, k: int, lod := true) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 731 + k * 37
	var L := SLICE
	var pc := (k - (BITES - 1) / 2.0) * L  # palan keskikohta sämpylän keskeltä
	var f := minf(bun_f(pc - L * 0.25), bun_f(pc + L * 0.25))  # palan kapein kohta: täytteet pysyvät leivän päällä
	var w := BUN_W * f
	_bun_piece(s, -L / 2.0, L / 2.0, pc)
	_paper_piece(s, -L / 2.0, L / 2.0)
	var top := CUT_Y
	var inx := func(half: float) -> float:  # x palan sisältä niin, ettei osa pistä naapuripalaan
		return rng.randf_range(-L / 2.0 + half, L / 2.0 - half)
	# Kurkkusalaatti pohjalla.
	for i in (5 if lod else 2):
		var col := RELISH.lightened(rng.randf_range(-0.15, 0.25))
		var c := B.mesh(s, B.boxm(Vector3(0.007, 0.004, 0.007)), Vector3(inx.call(0.005), top + 0.002, rng.randf_range(-0.6, 0.85) * w), col)
		c.material_override = _gloss(col, 0.3)
	# Pihvi: tumma paistopinta, oma päätypinta joka palassa.
	if f > 0.55:
		var pt := B.mesh(s, B.boxm(Vector3(L, 0.013, w * 1.5)), Vector3(0, top + 0.0105, 0.004), PATTY)
		pt.material_override = _gloss(PATTY, 0.55)
		B.mesh(s, B.boxm(Vector3(L, 0.002, w * 1.42)), Vector3(0, top + 0.0172, 0.004), PATTY.darkened(0.25))  # paistopinta
	top += 0.017 if f > 0.55 else 0.004
	# Kebabsuikaleet.
	for i in (5 if lod else 2):
		var col := KEBAB.lightened(rng.randf_range(-0.15, 0.15))
		var kb := B.mesh(s, B.boxm(Vector3(0.016, 0.004, 0.007)), Vector3(inx.call(0.007), top + rng.randf_range(0.001, 0.005),
			rng.randf_range(-0.7, 0.85) * w), col)
		kb.rotation = Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-1.0, 1.0), rng.randf_range(-0.3, 0.3))
		kb.material_override = _gloss(col, 0.5)
	# Makkaraviipale ja tomaatti tai kurkku vuorotellen etureunassa, kallellaan eteen (näkyvät kuin esikuvassa).
	if f > 0.45:
		var sl := B.mesh(s, B.cyl(0.0145, 0.0145, 0.006, 14), Vector3(0, top + 0.009, -0.006 if k % 2 == 0 else 0.018), SAUSAGE)
		sl.rotation = Vector3(deg_to_rad(-62.0), 0, 0)
		sl.material_override = _gloss(SAUSAGE, 0.35)
		var face := B.mesh(sl, B.cyl(0.0125, 0.0125, 0.0062, 14), Vector3.ZERO, Color(0.88, 0.55, 0.48))  # vaalea sisus
		face.material_override = _gloss(Color(0.88, 0.55, 0.48), 0.45)
		var veg := B.mesh(s, B.cyl(0.0165, 0.0165, 0.005, 16), Vector3(0, top + 0.012, w * 0.82), TOMATO if k % 2 == 0 else CUKE)
		veg.rotation = Vector3(deg_to_rad(-48.0), 0, 0)
		veg.material_override = _gloss(TOMATO if k % 2 == 0 else CUKE, 0.25)
		var ic := Color(0.95, 0.45, 0.3) if k % 2 == 0 else CUKE_IN  # tomaatin siemenosa tai kurkun vaalea sisus
		B.mesh(veg, B.cyl(0.0125, 0.0125, 0.0052, 14), Vector3.ZERO, ic).material_override = _gloss(ic, 0.3)
	top += 0.01
	# Salaattisilppu kasana (pursuaa yli etureunan).
	# Kasan korkeus etu-takasuunnassa: korkein keskeltä, valuu yli etureunan (heap). Kastikkeet seuraavat pintaa.
	var heap := func(z: float) -> float:
		return top + 0.004 + 0.03 * maxf(0.0, 1.0 - pow(z / (w * 1.15), 2.0)) * f
	var n := 46 if lod else 10
	for i in n:
		var col := LETTUCE.lerp(Color(0.95, 0.97, 0.82), rng.randf()) if i % 7 != 0 else Color(0.62, 0.8, 0.4)
		var z := rng.randf_range(-0.8, 1.08) * w
		var ls := B.mesh(s, B.boxm(Vector3(rng.randf_range(0.01, 0.018), 0.002, rng.randf_range(0.003, 0.006))),
			Vector3(inx.call(0.009), lerpf(top, heap.call(z), rng.randf_range(0.35, 1.0)), z), col)
		ls.rotation = Vector3(rng.randf_range(-0.6, 0.6), rng.randf() * PI, rng.randf_range(-0.5, 0.5))
	# Raastettu juusto.
	for i in (5 if lod else 2):
		var cz := rng.randf_range(-0.55, 0.75) * w
		var cs := B.mesh(s, B.boxm(Vector3(0.011, 0.002, 0.0022)), Vector3(inx.call(0.006), heap.call(cz) + 0.001, cz), CHEESE)
		cs.rotation = Vector3(0, rng.randf() * PI, rng.randf_range(-0.3, 0.3))
	# Oranssi kastike siksakkina päällä ja tulisen punaisen pisarat.
	for i in 3:
		var x := -L * 0.5 + (i + 0.5) * L / 3.0
		var dz := (0.012 if (i + k) % 2 == 0 else -0.012) * f
		var sz := 0.006 + dz * 0.6
		var seg := B.mesh(s, B.boxm(Vector3(0.018, 0.003, 0.0065)), Vector3(x, heap.call(sz) + 0.002, sz), ORANGE)  # nauha pinnalla
		seg.material_override = _gloss(ORANGE, 0.2)
		seg.rotation.y = 0.85 if dz > 0.0 else -0.85
	for i in (3 if lod else 1):
		var hz := rng.randf_range(-0.4, 0.6) * w
		var d := B.mesh(s, B.sphere(0.0045, 8), Vector3(inx.call(0.005), heap.call(hz) + 0.001, hz), HOT)
		d.material_override = _gloss(HOT, 0.2)
		d.scale = Vector3(1.3, 0.5, 1.1)
	# Valkoinen kastike yli etureunan: möykky ja valuva tippa leivän kyljelle.
	if lod and f > 0.4 and k % 2 == 1:
		var blob := B.mesh(s, B.sphere(0.008, 10), Vector3(inx.call(0.009), heap.call(w * 0.8), w * 0.8), WHITE)
		blob.material_override = _gloss(WHITE, 0.25)
		blob.scale = Vector3(1.6, 0.7, 1.2)
		var drip := B.mesh(s, B.sphere(0.004, 8), Vector3(blob.position.x, CUT_Y + 0.014, w * 1.04), WHITE)  # valuu reunan yli
		drip.material_override = _gloss(WHITE, 0.25)
		drip.scale = Vector3(1.0, 2.0, 0.7)


## Leivän pala (pohja ja kansi) umpinaisena kappaleena, kuten piirakka_game.gd: puoliellipsin muotoinen kupu, halkiopinta
## (vaalea sisus, paahtunut reuna) ja omat päätypinnat. xa..xb palan avaruudessa, c = palan keskikohta sämpylän keskeltä.
## Pohja: halkio ylhäällä (y = CUT_Y), kupu alas. Kansi: halkio alhaalla, kupu ylös, kierretty takareunan saranasta
## LID_TILT taakse: sisus katsoo eteen ja ylös, kuori taakse.
static func _bun_piece(s: Node3D, xa: float, xb: float, c: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 3
	var segs := 14
	for half in [[-1.0, BOTTOM_D, 0.0], [1.0, LID_H, LID_TILT]]:
		var sgn: float = half[0]
		var dep: float = half[1]
		var tilt: float = half[2]
		var hinge := Vector3(0, CUT_Y, -BUN_W)
		var tf := func(p: Vector3) -> Vector3:
			return hinge + (p - hinge).rotated(Vector3.RIGHT, -tilt) if tilt != 0.0 else p
		var ring := func(x: float) -> Array:
			var f := bun_f(x + c)
			var pts: Array = []
			for i in segs + 1:
				var a := PI * i / segs
				pts.append(Vector3(x, CUT_Y + sgn * sin(a) * dep * f, cos(a) * BUN_W * f))
			return pts
		var xs: Array = []
		for r in rings + 1:
			xs.append(lerpf(xa, xb, float(r) / rings))
		for r in rings:
			var p0: Array = ring.call(xs[r])
			var p1: Array = ring.call(xs[r + 1])
			for i in segs:
				var a := PI * (i + 0.5) / segs
				var nrm: Vector3 = Vector3(0, sgn * sin(a) / dep, cos(a) / BUN_W).normalized().rotated(Vector3.RIGHT, -tilt)
				var col := CRUST.lerp(CRUST_DARK, 0.6 * pow(sin(a), 3.0)) if sgn < 0.0 else CRUST.lerp(CRUST.lightened(0.12), sin(a))
				var bc: Array = [col, col, col]
				_tri(st, [tf.call(p0[i]), tf.call(p1[i]), tf.call(p1[i + 1])], bc, nrm)
				_tri(st, [tf.call(p0[i]), tf.call(p1[i + 1]), tf.call(p0[i + 1])], bc, nrm)
		for r in rings:
			var w0 := BUN_W * bun_f(xs[r] + c)
			var w1 := BUN_W * bun_f(xs[r + 1] + c)
			var n := Vector3(0, -sgn, 0).rotated(Vector3.RIGHT, -tilt)
			for band in [[-1.0, -0.84, TOAST], [-0.84, 0.84, CRUMB], [0.84, 1.0, TOAST]]:
				var q := [Vector3(xs[r], CUT_Y, w0 * band[0]), Vector3(xs[r + 1], CUT_Y, w1 * band[0]),
					Vector3(xs[r + 1], CUT_Y, w1 * band[1]), Vector3(xs[r], CUT_Y, w0 * band[1])]
				var qc: Array = [band[2], band[2], band[2]]
				_tri(st, [tf.call(q[0]), tf.call(q[1]), tf.call(q[2])], qc, n)
				_tri(st, [tf.call(q[0]), tf.call(q[2]), tf.call(q[3])], qc, n)
		for end in [[xa, -1.0], [xb, 1.0]]:
			var pts: Array = ring.call(end[0])
			var center := Vector3(end[0], CUT_Y + sgn * dep * bun_f(end[0] + c) * 0.3, 0)
			var n := Vector3(end[1], 0, 0)
			for i in segs:
				_tri(st, [tf.call(center), tf.call(pts[i]), tf.call(pts[i + 1])], [CRUMB, TOAST, TOAST], n.rotated(Vector3.RIGHT, -tilt))
	var mi := MeshInstance3D.new()
	mi.name = "Leipa"
	mi.mesh = st.commit()
	mi.material_override = _bun_mat()
	s.add_child(mi)


## Rasvapaperi palan alla: pohja ja kaksi sivuläppää, joiden yläreuna on rypytetty.
static func _paper_piece(s: Node3D, xa: float, xb: float) -> void:
	var L := xb - xa
	B.mesh(s, B.boxm(Vector3(L, 0.0015, 0.12)), Vector3((xa + xb) / 2.0, -0.002, 0), PAPER)
	for sz in [-1.0, 1.0]:
		var flap := B.mesh(s, B.boxm(Vector3(L, 0.07, 0.0015)), Vector3((xa + xb) / 2.0, 0.026, sz * 0.075), PAPER.darkened(0.03))
		flap.rotation.x = sz * deg_to_rad(28.0)


## Kolmio oikein päin: kiertosuunta valitaan pinnan normaalin mukaan (kansi on kierretty, piirakka_game.gd).
static func _tri(st: SurfaceTool, p: Array, cols: Array, n: Vector3) -> void:
	var order := [0, 1, 2]
	if (p[1] - p[0]).cross(p[2] - p[0]).dot(n) > 0.0:
		order = [0, 2, 1]
	for i in order:
		st.set_color(cols[i])
		st.set_normal(n)
		st.add_vertex(p[i])


static var _bun_m: StandardMaterial3D


static func _bun_mat() -> StandardMaterial3D:
	if _bun_m == null:
		_bun_m = StandardMaterial3D.new()
		_bun_m.vertex_color_use_as_albedo = true
		_bun_m.vertex_color_is_srgb = true  # värit annettu tavallisina (sRGB) väreinä
		_bun_m.roughness = 0.6
		_bun_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _bun_m


static var _gloss_m := {}


## Kiiltävä materiaali (rasva, kastike, vihannekset): välimuistissa värin mukaan.
static func _gloss(col: Color, rough: float) -> StandardMaterial3D:
	var key := col.to_html() + str(rough)
	if not _gloss_m.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = rough
		m.metallic_specular = 0.7
		_gloss_m[key] = m
	return _gloss_m[key]


## Mega Manta kädessä kameran edessä: BITES palaa, vasen pää syödään ensin. Limupullo vasemmalla.
func _build_hand() -> void:
	_manta = Node3D.new()
	_cam.add_child(_manta)
	for k in BITES:
		var s := Node3D.new()
		s.position = Vector3((k - (BITES - 1) / 2.0) * SLICE, 0, 0)
		_manta.add_child(s)
		manta_slice(s, k)
		_slices.append(s)
	_bottle = Node3D.new()
	_cam.add_child(_bottle)
	var gc := Color(0.55, 0.3, 0.08)
	var glass := B.mesh(_bottle, B.cyl(0.026, 0.028, 0.16, 14), Vector3(0, 0.08, 0), gc)
	glass.material_override = _gloss(gc, 0.1)
	glass.transparency = 0.2
	B.mesh(_bottle, B.cyl(0.01, 0.024, 0.06, 12), Vector3(0, 0.19, 0), gc).material_override = _gloss(gc, 0.1)
	B.mesh(_bottle, B.cyl(0.011, 0.011, 0.012, 10), Vector3(0, 0.225, 0), Color(0.85, 0.82, 0.2))  # korkki
	B.mesh(_bottle, B.cyl(0.029, 0.029, 0.06, 14), Vector3(0, 0.075, 0), Color(0.98, 0.55, 0.1))  # oranssi etiketti
	_crumbs = _particles(Vector3(0.0, -0.09, -0.22), 14, 0.6, Vector3(0, -0.3, -1), Vector3(0, -3, 0), CRUST.darkened(0.1), 0.008)
	_steam = _particles(Vector3(0.0, -0.1, -0.18), 10, 1.2, Vector3(0, 1, -0.4), Vector3(0, 0.25, 0), Color(1, 1, 1, 0.35), 0.03)
	_steam.initial_velocity_min = 0.08
	_steam.initial_velocity_max = 0.2
	_steam.scale_amount_max = 2.2


func _particles(at: Vector3, n: int, life: float, dir: Vector3, grav: Vector3, col: Color, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = at
	p.emitting = false
	p.one_shot = true
	p.amount = n
	p.lifetime = life
	p.explosiveness = 0.9
	p.direction = dir
	p.spread = 50.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.8
	p.gravity = grav
	var m: PrimitiveMesh = SphereMesh.new() if col.a < 1.0 else BoxMesh.new()
	if m is SphereMesh:
		(m as SphereMesh).radius = size
		(m as SphereMesh).height = size * 2.0
		var mat := StandardMaterial3D.new()
		mat.albedo_color = col
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.material = mat
	else:
		(m as BoxMesh).size = Vector3.ONE * size
		m.material = B.mat(col)
	p.mesh = m
	_cam.add_child(p)
	return p


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 6
	add_child(_hud)
	_ui = Control.new()
	_ui.anchor_right = 1.0
	_ui.anchor_bottom = 1.0
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.draw.connect(_draw_ui)
	_hud.add_child(_ui)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	_hud.add_child(_keys)
	_set_keys()


func _set_keys() -> void:
	_keys.set_text("%s haukkaa   %s pureskele vuorotellen   %s limua   %s luovuta" % [Settings.cap("jump"),
		Settings.pair("left", "right"), Settings.cap("forward"), Settings.cap("mount")])


# --- Puheet --------------------------------------------------------------------

func _say(who: String, text: String, t := 2.6) -> void:
	if not _people.has(who):
		return
	_bub.clear()  # yksi puhuja kerrallaan: kuplat eivät peitä toisiaan
	_bub[who] = [text, t]
	var c: Node3D = _people[who]
	if c.get_meta("pose") == "Idle" and who != "heikkinen":
		c.play("Idle_Talking", 0.2)


## Tilanteen repliikki satunnaiselta puhujalta (sama repliikki ei toistu heti).
func _event(kind: String) -> void:
	var opts: Array = (SAY[kind] as Array).filter(func(l): return _said.get(kind, "") != l[1])
	var l: Array = opts.pick_random() if not opts.is_empty() else SAY[kind].pick_random()
	_said[kind] = l[1]
	_say(l[0], l[1])


# --- Peli ----------------------------------------------------------------------

func _process(delta: float) -> void:
	_animate(delta)
	_ui.queue_redraw()
	if _done:
		return
	_t += delta
	_jaw = maxf(0.0, _jaw - delta * 4.0)
	_soda_t = maxf(0.0, _soda_t - delta)
	_new_one = maxf(0.0, _new_one - delta * 3.0)
	if Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE):
		_say("heikkinen", "Mitä mää sanoin. Siviili.")
		_finish("luovutus", "Luovutit: %s. Myyjä: \"Ens kerralla miedolla.\"" % mantas_text(_bites))
		return
	if _t < 0.0:
		return
	tick(delta)
	if _soda_t <= 0.0:
		if Input.is_action_just_pressed("jump"):
			bite()
		for k in [["left", "L"], ["right", "R"]]:
			if Input.is_action_just_pressed(k[0]):
				chew(k[1])
		if Input.is_action_just_pressed("forward"):
			soda()
	_check_end()


## Vatsa sulattaa ja poltto laantuu (testi kutsuu suoraan).
func tick(delta: float) -> void:
	_belly = maxf(0.0, _belly - DIGEST * delta)
	_heat = maxf(0.0, _heat - COOL * delta)
	_talk_t -= delta
	if _talk_t <= 0.0 and _bites <= record:
		_talk_t = 4.5
		var r := randf()
		if _heat > 0.6 and r < 0.4:
			_event("hot")
		elif r < 0.6:
			_event("cheer")
		else:
			_event("doubt")


## Haukku: pala katoaa, vatsa täyttyy ja poltto nousee; viimeisestä palasta uusi Mega Manta käteen.
func bite() -> bool:
	if _chew > 0 or _soda_t > 0.0 or _done:
		return false
	var heat_before := _heat
	var full_before := _belly
	_slices[_bite].visible = false
	_bite += 1
	_bites += 1
	_chew = CHEWS
	_belly += BITE_FILL * (1.0 + drunk * 0.3)
	_heat += BITE_HEAT
	_jaw = 1.0
	_crumbs.restart()
	if _heat > 0.5:
		_steam.restart()
	Sfx.play("paperi", -14.0, 1.2)
	if _bite >= BITES:
		_bite = 0
		_new_one = 1.0
		for s in _slices:
			s.visible = true
		var eaten := _bites / BITES
		if eaten <= _tray_mantas.size():
			_tray_mantas[_tray_mantas.size() - eaten].visible = false
		Sfx.palaute("onnistuminen", -5.0)
		if _bites != record and _bites != record + 1:
			_say("paperimies", COUNT[mini(eaten - 1, COUNT.size() - 1)], 1.8)
	if _bites == record + 1:
		_story = "UUSI ENNÄTYS! Myyjä hakee tussin."
		Riemu.juhli(self, _people.values(), 3, 3.0)  # Heikkisen kädet ovat puuskassa: hän vain nyökkää
		_event("record")
	elif _bites == record:
		_event("tie")
	if full_before < 0.75 and _belly >= 0.75:
		_event("full")
	elif heat_before < 0.7 and _heat >= 0.7:
		_event("hot")
	return true


## Pureskelu: vasen ja oikea vuorotellen (side "L" / "R").
func chew(side: String) -> bool:
	if _chew <= 0 or side == _last or _done:
		return false
	_last = side
	_chew -= 1
	_jaw = 0.6
	return true


func soda() -> bool:
	if _soda_t > 0.0 or _done:
		return false
	_soda_t = SODA_T
	_belly = maxf(0.0, _belly - SODA)
	_heat = maxf(0.0, _heat - SODA_COOL)
	Sfx.play("tolkki", -8.0)
	if randf() < 0.6:
		_event("soda")
	return true


func _check_end() -> void:
	if _done:
		return
	Sfx.aika(TIME - _t)
	if _heat >= 1.0:
		_say("myyja", "Suu palaa! Haaste ohi, limua!")
		_finish("poltto", "SUU PALAA! Mantan tulinen voitti. %s." % mantas_text(_bites))
	elif _belly >= 1.0:
		_say("myyja", "Ei mahdu! Haaste ohi.")
		_finish("vatsa", "EI MAHDU! Vatsa täynnä. %s." % mantas_text(_bites))
	elif _t >= TIME:
		_say("myyja", "AIKA! %s." % mantas_text(_bites))
		_finish("aika", "Aika loppu! %s." % mantas_text(_bites))


func _finish(reason: String, text: String) -> void:
	_done = true
	_reason = reason
	_story = text
	_keys.set_text("")
	if legend and _bites > record:
		get_tree().create_timer(1.1).timeout.connect(_legend_begin)
		return
	get_tree().create_timer(2.4).timeout.connect(func() -> void:
		finished.emit(_bites, _reason)
		queue_free())


## Mega Mantan kuninkaan lavastettu hetki (megamanta_legenda.gd): FPS-käsi ja HUD piiloon, kuplat tyhjiksi ja tarjotin
## pois (legendassa oma tyhjä tarjotin ja paperit). Lopuksi kuten tavallinen loppu.
func _legend_begin() -> void:
	legend_seen = true
	_hud.visible = false
	_manta.visible = false
	_bottle.visible = false
	_tray.visible = false
	_bub.clear()
	var lg := Legenda.new()
	lg.game = self
	lg.people = _people
	lg.bites = _bites
	lg.back = back
	lg.finished.connect(func() -> void:
		finished.emit(_bites, _reason)
		queue_free())
	add_child(lg)


# --- Animaatio -----------------------------------------------------------------

## Kamera: pureskelu nyökyttää, limu kallistaa taakse, täyttyvä vatsa huojuttaa ja kova poltto väristää. Sämpylä käy
## suulla haukatessa (seuraava pala suuhun), uusi nousee käteen ja limupullo nousee huulille.
func _animate(delta: float) -> void:
	var sway := maxf(0.0, _belly - 0.55) * 2.2
	var tt := Time.get_ticks_msec() / 1000.0
	var nod := sin(_jaw * PI) * 0.06
	var drink := sin(clampf(_soda_t / SODA_T, 0.0, 1.0) * PI)
	var b := _cam_base
	b = b.rotated(b.x, drink * 0.35 - nod)
	b = b.rotated(Vector3.UP, sin(tt * 1.3) * 0.05 * sway)
	b = b.rotated(b.z, sin(tt * 0.9) * 0.05 * sway)
	_cam.basis = b
	var shiver := maxf(0.0, _heat - 0.6) * 0.006
	_cam.position = EYE + Vector3(sin(tt * 37.0) * shiver, -0.02 * _jaw + cos(tt * 41.0) * shiver, 0)
	# Mega Manta poikittain käsissä: haukatessa seuraava pala (vasen pää) suulle.
	var bite_u := maxf(_jaw - 0.6, 0.0) / 0.4
	var front := -HL + _bite * SLICE  # syömättömän osan vasen pää sämpylän avaruudessa
	var rest := Vector3(0.03 - front * 0.55, -0.15 - _new_one * 0.25, -0.38)
	var mouth := Vector3(-front - 0.03, -0.075, -0.17)
	_manta.position = rest.lerp(mouth, bite_u)
	_manta.rotation = Vector3(0.62 - bite_u * 0.2, 0.08 + bite_u * 0.35, 0.0)
	_bottle.position = Vector3(-0.24, -0.27, -0.42).lerp(Vector3(-0.05, -0.1, -0.2), drink)
	_bottle.rotation = Vector3(-drink * 1.7, 0, 0.1)
	for k in _bub.keys():
		_bub[k][1] -= delta
		if _bub[k][1] <= 0.0:
			_bub.erase(k)
			var c: Node3D = _people[k]
			c.play(c.get_meta("pose"), 0.3)


# --- HUD -----------------------------------------------------------------------

func _draw_ui() -> void:
	var sz := _ui.size
	var font := ThemeDB.fallback_font
	# Täyttyvä vatsa vihertää reunat, kova poltto punertaa ja sykkii.
	var green := clampf((_belly - 0.6) * 1.6, 0.0, 0.55)
	var red := clampf((_heat - 0.55) * 1.8, 0.0, 0.7) * (0.8 + 0.2 * sin(Time.get_ticks_msec() / 90.0))
	for e in [[green, Color(0.35, 0.55, 0.15)], [red, Color(0.95, 0.22, 0.05)]]:
		var a0: float = e[0]
		if a0 <= 0.0:
			continue
		for k in 6:
			var w := sz.x * (0.03 + k * 0.02)
			var col: Color = e[1]
			col.a = a0 * (1.0 - k / 6.0) * 0.5
			_ui.draw_rect(Rect2(Vector2.ZERO, Vector2(w, sz.y)), col)
			_ui.draw_rect(Rect2(Vector2(sz.x - w, 0), Vector2(w, sz.y)), col)
			_ui.draw_rect(Rect2(Vector2.ZERO, Vector2(sz.x, w * 0.5)), col)
			_ui.draw_rect(Rect2(Vector2(0, sz.y - w * 0.5), Vector2(sz.x, w * 0.5)), col)
	# Mittarit vasemmalla: vatsa ja poltto (liekki).
	_meter(Rect2(Vector2(36, sz.y * 0.2), Vector2(34, sz.y * 0.42)), _belly, "VATSA", Color(0.95, 0.85, 0.2), Color(0.85, 0.35, 0.15))
	var hb := Rect2(Vector2(108, sz.y * 0.2), Vector2(34, sz.y * 0.42))
	_meter(hb, _heat, "POLTTO", Color(1.0, 0.75, 0.15), Color(0.9, 0.08, 0.03))
	_flame(Vector2(hb.get_center().x, hb.position.y - 26.0), 15.0 + 6.0 * clampf(_heat, 0.0, 1.0))
	# Tilanne ylhäällä laatikossa.
	var info := "Alkaa: %d" % ceili(-_t) if _t < 0.0 else "%s   ·   aikaa %d s   ·   ennätys %s, %s" % [mantas_text(_bites),
		maxi(0, ceili(TIME - _t)), record_holder, mantas_num(record)]
	var ir := Rect2(sz.x / 2.0 - 330, 14, 660, 40)
	Room.box(_ui, ir)
	_ui.draw_string(font, ir.position + Vector2(0, 27), info, HORIZONTAL_ALIGNMENT_CENTER, ir.size.x, 20, Color(1.0, 0.95, 0.8))
	# Kerronta (alku, ennätys, tulos).
	if _story != "" and (_t < 0.6 or _done or _story.begins_with("UUSI")):
		var sr := Rect2(sz.x / 2.0 - 360, 62, 720, 40)
		Room.box(_ui, sr, Color(0.25, 0.06, 0.03, 0.85))
		_ui.draw_string(font, sr.position + Vector2(0, 27), _story, HORIZONTAL_ALIGNMENT_CENTER, sr.size.x, 19, Color(1.0, 0.85, 0.45))
	# Pureskelu: vasen ja oikea vuorotellen, vuorossa oleva näppäin kirkkaana (näppäimet asetuksista).
	if _chew > 0 and not _done:
		for i in 2:
			var side: String = ["L", "R"][i]
			var key := Settings.action_key(["left", "right"][i])
			var kr := Rect2(Vector2(sz.x * 0.06 + 150 + i * 84, sz.y * 0.76), Vector2(68, 52))
			var lit := side != _last
			MG.box(_ui, kr, Color(0.98, 0.95, 0.85) if lit else Color(0.5, 0.48, 0.45), 8, 4, Color(0.2, 0.15, 0.1), 2)
			_ui.draw_string(font, kr.position + Vector2(0, 36), key, HORIZONTAL_ALIGNMENT_CENTER, kr.size.x, 24, Color(0.15, 0.1, 0.05))
		_ui.draw_string_outline(font, Vector2(sz.x * 0.06 + 150, sz.y * 0.76 - 10), "PURESKELE", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color.BLACK)
		_ui.draw_string(font, Vector2(sz.x * 0.06 + 150, sz.y * 0.76 - 10), "PURESKELE", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	if _t < 0.0:
		_ui.draw_string_outline(font, Vector2(0, sz.y * 0.42), str(ceili(-_t)), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 90, 10, Color.BLACK)
		_ui.draw_string(font, Vector2(0, sz.y * 0.42), str(ceili(-_t)), HORIZONTAL_ALIGNMENT_CENTER, sz.x, 90, Color(1.0, 0.95, 0.4))
	for k in _bub:
		Room.bubble(_ui, _cam, _people[k], _bub[k][0], 112.0, 150.0)


func _meter(bar: Rect2, v: float, label: String, top: Color, full: Color) -> void:
	var font := ThemeDB.fallback_font
	MG.box(_ui, bar.grow(4), Color(0.08, 0.08, 0.08, 0.9), 8, 3)
	var fill := clampf(v, 0.0, 1.0)
	var c := top.lerp(full, fill)
	MG.grad_rect(_ui, Rect2(Vector2(bar.position.x, bar.end.y - bar.size.y * fill), Vector2(bar.size.x, bar.size.y * fill)),
		c.lightened(0.2), c.darkened(0.3))
	for k in 3:  # asteikko
		var y := bar.position.y + bar.size.y * (k + 1) / 4.0
		_ui.draw_line(Vector2(bar.position.x, y), Vector2(bar.position.x + 8, y), Color(1, 1, 1, 0.4), 2.0)
	_ui.draw_string_outline(font, bar.position + Vector2(-24, bar.size.y + 30), label, HORIZONTAL_ALIGNMENT_CENTER, 82, 16, 6, Color.BLACK)
	_ui.draw_string(font, bar.position + Vector2(-24, bar.size.y + 30), label, HORIZONTAL_ALIGNMENT_CENTER, 82, 16, Color.WHITE)


## Liekki polttomittarin yllä: kolme kerrosta (punainen, oranssi, keltainen), lepattaa.
func _flame(c: Vector2, r: float) -> void:
	var tt := Time.get_ticks_msec() / 1000.0
	for layer in [[1.0, Color(0.85, 0.12, 0.04)], [0.7, Color(1.0, 0.5, 0.08)], [0.42, Color(1.0, 0.9, 0.35)]]:
		var s: float = layer[0] * r
		var pts := PackedVector2Array()
		for i in 13:
			var a := PI * i / 12.0
			pts.append(c + Vector2(cos(a) * s * 0.75, sin(a) * s * 0.55))  # pyöreä pohja
		pts.append(c + Vector2(-s * 0.35 + sin(tt * 9.0) * s * 0.08, -s * 1.1))
		pts.append(c + Vector2(sin(tt * 7.0) * s * 0.15, -s * 1.9))
		pts.append(c + Vector2(s * 0.45, -s * 0.8))
		var poly := PackedVector2Array()
		poly.append_array(pts)
		_ui.draw_colored_polygon(poly, layer[1])
	_ui.draw_arc(c, r * 0.76, 0.0, PI, 10, MG.OUTLINE, 2.0)
