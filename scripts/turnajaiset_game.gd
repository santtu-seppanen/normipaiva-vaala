extends Node3D
## Pappa-Tunturi-turnajaiset (#105): kaksi sankkopääritaria ajaa mopoilla vastakkain lauta-aidan eri puolilla ja tähtää
## peitsellä (kaksi harjanvartta teipattuna, kärjessä vessanpömpeli) toisen sankkoon tai kilpeen (roskiksen kansi).
## Sankko 3 pistettä (lähtee lentoon vain, jos vauhtia on tarpeeksi), kilpi 1, ohi 0. Ajon voittaa enemmän pisteitä
## saanut, tasan = ei kumpikaan; ottelun voittaa kaksi ajoa. Tasan mennyt ajo uusitaan, enintään viisi ajoa.
##
## Kehys: solmun +Z = pelaajan ajosuunta, aita x = 0. Pelaaja ajaa x = -LANE (aita vasemmalla), vastustaja x = +LANE
## suuntaan -Z. Mopon ja hahmon oma etusuunta on -Z (pelaajan mopo käännetty 180°). Mopon kehyksessä vasen = -X, joten
## vastustajan kaista on aina mopon kehyksen x = -2 * LANE. Peitsi on oikeassa kädessä ja osoittaa vinosti vasemmalle
## aidan yli; kilpi on vasemmassa kyynärvarressa aidan puolella.
## Kutsuja (rikos/turnajaiset.gd) antaa maan korkeuden (ground) ja vastustajan (opp) ja sijoittaa solmun kentälle.

signal finished(tulos: Dictionary)

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Ote := preload("res://scripts/ote.gd")
const Pose := preload("res://scripts/pose.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Mopo := preload("res://scripts/mopo.gd")
const HintBar := preload("res://scripts/hint_bar.gd")
const MG := preload("res://scripts/mg_draw.gd")
const Moottori := preload("res://scripts/moottori.gd")
const Riemu := preload("res://scripts/riemu.gd")
## Peliohjaimen poikkeukset (syote.gd): RT kaasu, X vaihtaa maalin.
const OHJAIN := {"ajo": true, "toinen": "jump"}

const L := 40.0  # radan pituus
const START := 18.0  # lähtöpaikat z = -START ja +START
const FENCE := 16.0  # aidan päät
const FENCE_H := 0.95
const LANE := 0.65
const REACH := 1.45  # peitsen kärki mopon keskipisteen edessä
const VARSI_R := 0.013  # peitsen varren säde
const GRIP := Vector3(0.30, 1.27, -0.24)  # ote peitsestä mopon kehyksessä (-Z eteen)
const REMMI_LEV := 0.014  # kilven remmin puolileveys
const KILPI_VALI := 0.105  # kilven levy kyynärvarren akselista
const BUTT := 0.32  # varren perä otteen takana
const V_MAX := 10.0  # m/s, turnausmopon huippu (ei 60 km/h)
const ACC := 2.8
const V_KNOCK := 6.5  # tätä hitaammalla sankko vain kolahtaa (1 piste)
const R_SANKKO := 0.19  # kärjen etäisyys sankon keskipisteestä ohituksessa
const R_KILPI := 0.30
const AIM_X := 0.5  # tähtäyksen sivuliike vastustajan kaistan keskiviivasta (m)
const AIM_V := 0.95  # m/s
const AJOJA := 5

## Vastustaja: nimi, look, hattu ("sankko_puuilo" / "sankko_tokmanni"), vari (mopo), v (m/s), sigma (tähtäysvirhe m),
## p_sankko (0..1 tähtää sankkoon), vaisto (sivuheilunnan laajuus m).
var opp := {}
var my_hattu := "sankko_tokmanni"
var paikka := ""
var drunk := 0.0
var ground := Callable()  # (emon x, emon z) -> y; tyhjä = tasainen
var bot := -1.0  # testin pelaajabotti: 0..1 taito, -1 = ihminen
var rng := RandomNumberGenerator.new()

var _me := {}
var _op := {}
var _phase := "intro"  # intro | lahto | ajo | osuma | tulos | loppu | ohi
var _pt := 0.0
var _t := 0.0
var _ajo := 1
var _voitot := Vector2i.ZERO  # ajovoitot (minä, vastustaja)
var _pisteet := Vector2i.ZERO
var _viime := {}  # viimeisin ajo: {me, opp, teksti}
var _slow := 1.0
var _shake := 0.0
var _cross := Vector3.ZERO
var _lentavat: Array = []
var _katsojat: Array = []
var _cam: Camera3D
var _prev_cam: Camera3D
var _hud: CanvasLayer
var _hud_c: Control
var _keys: Control
var _engine: AudioStreamPlayer
var _kohde := 1  # 1 = sankko, 0 = kilpi
const HIIRI := 0.0012  # m/px: hiirellä tähtäys
var _hiiri := 0.0  # hiiren liike edellisen askeleen jälkeen (px)
var _aim_x := 0.0
var _say := ""
var _done := false
var loki: Array = []  # testille: ajojen tulokset
var pakota: Array = []  # testille: ajon n tulos [minä, vastustaja] (osuma()-arvot), ohittaa lasketun


# --- Laskenta (puhdas, sama pelissä ja bottitilastossa) -----------------------------------------------------------

## Osuman pisteet: kärjen paikka ja kohteiden keskipisteet tasossa, joka on kohtisuorassa ajosuuntaan (x, y).
## 3 = sankko lentää, 2 = sankkoon liian hiljaa (1 piste), 1 = kilpi, 0 = ohi.
static func osuma(karki: Vector2, sankko: Vector2, kilpi: Vector2, v: float) -> int:
	if karki.distance_to(sankko) <= R_SANKKO:
		return 3 if v >= V_KNOCK else 2
	if karki.distance_to(kilpi) <= R_KILPI:
		return 1
	return 0


static func pisteet(o: int) -> int:
	return 3 if o == 3 else (1 if o > 0 else 0)


## Kärjen huojunnan laajuus (m): vauhti ja humala lisäävät.
static func huojunta(v: float, humala: float) -> float:
	var u := clampf(v / V_MAX, 0.0, 1.0)
	return 0.025 + 0.10 * u * u + humala * 0.14


## Vastustajan tähtäysvirheen keskihajonta (m): nopeaan kohteeseen on vaikeampi osua.
static func opp_sigma(sigma: float, v_me: float) -> float:
	return sigma * (0.55 + 0.75 * clampf(v_me / V_MAX, 0.0, 1.0))


## Bottitilasto (testin K9): yksi ottelu ilman solmuja. taito 0..1 = pelaajabotin seurantatarkkuus.
## Kohteiden paikat mopon kehyksessä: sankko (0, 1.62), kilpi (0.42, 1.14) kaistan keskiviivasta aitaan päin.
static func simuloi(o: Dictionary, taito: float, r: RandomNumberGenerator) -> bool:
	var w := Vector2i.ZERO
	var p := Vector2i.ZERO
	for i in AJOJA:
		var v := V_MAX * 0.97
		var sway: float = float(o.vaisto) * sin(r.randf() * TAU)
		var sankko := Vector2(sway, 1.62)
		var kilpi := Vector2(0.42 + sway * 0.3, 1.14)
		# Botti seuraa sankkoa: virhe = huojunta + seurantavirhe, joka pienenee taidon mukana ja kasvaa väistön mukana.
		var h := huojunta(v, 0.0)
		var seur := lerpf(0.16, 0.035, taito) + float(o.vaisto) * lerpf(0.9, 0.35, taito)
		var karki := sankko + Vector2(r.randfn(0.0, h * 0.7 + seur), r.randfn(0.0, h * 0.7))
		var mine := pisteet(osuma(karki, sankko, kilpi, v))
		var s := opp_sigma(float(o.sigma), v)
		var tk: Vector2 = Vector2(0, 1.62) if r.randf() < float(o.p_sankko) else Vector2(0.42, 1.14)
		var ok := tk + Vector2(r.randfn(0.0, s), r.randfn(0.0, s))
		var theirs := pisteet(osuma(ok, Vector2(0, 1.62), Vector2(0.42, 1.14), float(o.v)))
		p += Vector2i(mine, theirs)
		if mine > theirs:
			w.x += 1
		elif theirs > mine:
			w.y += 1
		if w.x >= 2 or w.y >= 2:
			break
	if w.x != w.y:
		return w.x > w.y
	return p.x > p.y  # tasan: kotikenttäetu vastustajalle


# --- Kenttä (pysyvä: rikos/turnajaiset.gd rakentaa maailmaan, testi samoin) --------------------------------------------

## Lauta-aita, lähtöviivat, viirinauha ja kyltti. gy = Callable(paikallinen x, z) -> paikallinen y.
static func rakenna_kentta(root: Node3D, gy: Callable, nimi: String) -> void:
	var puu := Color(0.62, 0.47, 0.3)
	var puu2 := Color(0.5, 0.37, 0.23)
	var valk := Color(0.93, 0.92, 0.88)
	var pun := Color(0.75, 0.12, 0.1)
	# Aita: tolpat 2 m välein ja kaksi lautaa; ylälauta punavalkoinen.
	var n := int(FENCE * 2.0 / 2.0)
	for i in n + 1:
		var z := -FENCE + i * 2.0
		var y: float = gy.call(0.0, z)
		B.mesh(root, B.boxm(Vector3(0.09, FENCE_H + 0.05, 0.09)), Vector3(0, y + (FENCE_H + 0.05) / 2.0, z), puu2)
		if i < n:
			var y1: float = gy.call(0.0, z + 2.0)
			var ym := (y + y1) / 2.0
			var kalt := atan2(y1 - y, 2.0)
			for k in 2:
				var b := B.mesh(root, B.boxm(Vector3(0.028, 0.14, 2.0)), Vector3(0.03, ym + (FENCE_H - 0.08 if k == 0 else 0.5), z + 1.0),
					(valk if i % 2 == 0 else pun) if k == 0 else puu)
				b.rotation.x = -kalt
	var body := StaticBody3D.new()
	body.position = Vector3(0, float(gy.call(0.0, 0.0)) + FENCE_H / 2.0, 0)
	body.add_child(B.box_shape(Vector3(0.12, FENCE_H, FENCE * 2.0)))
	root.add_child(body)
	# Lähtöviivat (kalkkia) molemmissa päissä.
	for s: float in [-1.0, 1.0]:
		var lz := s * START
		var lx := -s * LANE
		B.mesh(root, B.boxm(Vector3(1.5, 0.012, 0.14)), Vector3(lx, float(gy.call(lx, lz)) + 0.012, lz - s * 0.95), valk)  # etupyörän edessä
	# Viirinauha kahden riu'un välissä aidan yllä.
	var riuku := 3.1
	var varit := [pun, Color(0.95, 0.8, 0.1), Color(0.15, 0.35, 0.7), valk, Color(0.15, 0.5, 0.25)]
	var viireja := 32
	for nx: float in [-2.9, 2.9]:  # nauha radan molemmin puolin: riu'ut eivät ole ajajan näkölinjalla
		var paat: Array = []
		for s: float in [-1.0, 1.0]:
			var z := s * (FENCE + 0.6)
			var y: float = gy.call(nx, z)
			B.mesh(root, B.cyl(0.03, 0.04, riuku, 8), Vector3(nx, y + riuku / 2.0, z), puu2)
			paat.append(Vector3(nx, y + riuku - 0.05, z))
		var naru: Array = []
		for i in viireja + 1:
			var u := float(i) / viireja
			var p: Vector3 = (paat[0] as Vector3).lerp(paat[1], u)
			p.y -= sin(u * PI) * 0.55  # naru roikkuu
			naru.append(p)
		for i in viireja:
			B.tube(root, naru[i], naru[i + 1], 0.006, Color(0.9, 0.9, 0.85))
			var c: Vector3 = ((naru[i] as Vector3) + naru[i + 1]) / 2.0
			var pm := PrismMesh.new()
			pm.size = Vector3(0.2, 0.26, 0.004)
			var v := B.mesh(root, pm, c - Vector3(0, 0.14, 0), varit[i % varit.size()])
			v.rotation = Vector3(PI, PI / 2.0, 0)  # kärki alas, levy radan suuntaan nähden poikittain
	# Kyltti radan sivussa pelaajan puolella (katsojien takana): levy kahdella tolpalla, teksti rataa kohti.
	var kz := -6.0
	var kx := -7.2
	var ky: float = gy.call(kx, kz)
	var kyltti := Node3D.new()
	kyltti.position = Vector3(kx, ky, kz)
	kyltti.rotation.y = -PI / 2.0  # levyn +Z radalle (+X)
	root.add_child(kyltti)
	for s: float in [-1.0, 1.0]:
		B.mesh(kyltti, B.boxm(Vector3(0.09, 2.5, 0.09)), Vector3(s * 1.45, 1.25, -0.06), puu2)
	var levy := B.sign_plate(kyltti, "PAPPA-TUNTURI-\nTURNAJAISET\n%s" % nimi.to_upper(), Color(0.95, 0.9, 0.72), Color(0.5, 0.1, 0.08), 1.05,
			64, Color(0.5, 0.1, 0.08), "cooper", {"laji": Kyltit.PUU})
	levy.position = Vector3(0, 1.9, 0)


# --- Rakennus ----------------------------------------------------------------------------------------------------

func _gy(x: float, z: float) -> float:
	if not ground.is_valid():
		return 0.0
	var p := transform * Vector3(x, 0, z)
	return float(ground.call(p.x, p.z)) - position.y


func _ready() -> void:
	add_to_group("ohjain")
	_prev_cam = get_viewport().get_camera_3d()
	_me = _ratsastaja(Looks.player(), Color(0.72, 0.08, 0.06), my_hattu, true)
	_op = _ratsastaja(opp.get("look", {}), opp.get("vari", Color(0.1, 0.3, 0.6)), opp.get("hattu", "sankko_puuilo"), false)
	_yleiso()
	_cam = Camera3D.new()
	_cam.far = 2500.0
	_cam.fov = 55.0
	add_child(_cam)
	_cam.current = true
	_engine = Moottori.soitin(self, "mopo", -7.0)
	_engine.play()
	_hud = CanvasLayer.new()
	_hud.layer = 6
	add_child(_hud)
	_hud_c = Control.new()
	_hud_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_c.draw.connect(_draw_hud)
	_hud.add_child(_hud_c)
	_keys = HintBar.new()
	_keys.compact = true
	_keys.centered = true
	_hud.add_child(_keys)
	_alku()


## Mopo, kuski, sankko, kilpi ja peitsi. Palauttaa tilan sanakirjana.
func _ratsastaja(look: Dictionary, col: Color, hattu: String, me: bool) -> Dictionary:
	var root := Node3D.new()
	root.name = "Ritari_me" if me else "Ritari_opp"
	add_child(root)
	Mopo.build_model(root, "pappa", col, {"peilit": false})  # peilit irrotettu turnajaisiin: peitsi kulkee tangon yli
	var ch := Looks.make(root, look)
	Mopo.istu(ch)
	var rd := {"root": root, "ch": ch, "me": me, "hattu": hattu, "z": 0.0, "v": 0.0, "aim": Vector2(0, 1.5), "lean": 0.0,
		"hit": 0.0, "sankko": null, "vaihe": rng.randf() * TAU}
	# Jalat tapeille ja vasen käsi ohjaustangon kahvalle (kilpi on remmeillä kyynärvarressa). Oikea käsi pitää peitsestä vinolla
	# sylinteriotteella (ote.gd).
	Mopo.pose_rider(ch)
	var opts := {"oblique": 0.45, "sivuava": true}  # 0,6:lla etusormen kärki painui varteen 11 mm (ote_varret --vinot=0.6)
	rd["ote"] = Ote.solve(ch, "_r", VARSI_R, opts, Ote.fit(ch, "_r", VARSI_R, opts))
	ch.set_grip("_r", (rd.ote as Dictionary).rots)
	ch.refresh_pose()
	_kilpi(rd)
	_peitsi(rd)
	_pue_sankko(rd)
	return rd


## Roskiksen kansi vasemman kyynärvarren ulkosyrjällä: pyöreä peltikansi (Ø 48 cm), reunus, kupu ja nuppi ulkona,
## remmi sisäpuolella. Levyn akseli osoittaa vasemmalle ja hieman eteen (vastaantulijaa kohti).
func _kilpi(rd: Dictionary) -> void:
	var ch: Node3D = rd.ch
	var a: Vector3 = ch.position + ch.bone_position("lowerarm_l")
	var b: Vector3 = ch.position + ch.bone_position("hand_l")
	# Levy kyynärvarren suuntaisena sen ulkopuolella niin kaukana, että kahvasta pitävä käsi mahtuu reunan sisäpuolelle.
	var u := (b - a).normalized()
	var nrm := Vector3(-0.93, 0.12, -0.34)
	nrm = (nrm - u * nrm.dot(u)).normalized()
	var k := Node3D.new()
	k.name = "Kilpi"
	(rd.root as Node3D).add_child(k)
	k.transform = Transform3D(Basis(u, nrm, u.cross(nrm)), a.lerp(b, 0.3) + nrm * KILPI_VALI)
	var pelti := Color(0.62, 0.65, 0.68)
	B.mesh(k, B.cyl(0.24, 0.24, 0.012, 28), Vector3.ZERO, pelti)
	B.mesh(k, B.cyl(0.19, 0.235, 0.03, 28), Vector3(0, 0.02, 0), pelti.lightened(0.08))  # kupu
	B.mesh(k, B.cyl(0.1, 0.19, 0.02, 24), Vector3(0, 0.044, 0), pelti.lightened(0.14))
	var tm := TorusMesh.new()
	tm.inner_radius = 0.228
	tm.outer_radius = 0.252
	tm.rings = 28
	tm.ring_segments = 8
	B.mesh(k, tm, Vector3(0, 0.004, 0), pelti.darkened(0.25))  # taitettu reuna
	B.mesh(k, B.cyl(0.012, 0.012, 0.03, 8), Vector3(0, 0.065, 0), Color(0.12, 0.12, 0.13))  # nupin varsi
	B.mesh(k, B.cyl(0.03, 0.03, 0.014, 12), Vector3(0, 0.085, 0), Color(0.12, 0.12, 0.13))  # nuppi
	# Nahkaremmit kyynärvarren ympäri: kiristetty kaari levystä mitatun hihan yli ja takaisin levyyn.
	var iho := PackedVector3Array()
	for q in Pose.limb_points(ch, k, ["lowerarm_l", "hand_l"], 0, null, null, true):
		if q.y < 0.0 and absf(q.x) < 0.09:
			iho.append(q)
	var nahka := StandardMaterial3D.new()
	nahka.albedo_color = Color(0.3, 0.2, 0.12)
	nahka.roughness = 0.75
	var m := Muoto.new()
	for s: float in [-1.0, 1.0]:
		var x := s * 0.06
		var kuori := PackedVector2Array([Vector2(-0.055, 0.0), Vector2(0.055, 0.0)])
		for q in iho:
			if absf(q.x - x) < REMMI_LEV + 0.004:
				kuori.append(Vector2(q.z, q.y))
		if kuori.size() < 5:  # ilman paistettua verkkoa (headless): arvio kyynärvarren paksuudesta
			for t in 9:
				kuori.append(Vector2.from_angle(-PI * t / 8.0) * 0.045 + Vector2(0, -KILPI_VALI))
		kuori = Geometry2D.convex_hull(kuori)
		kuori = Geometry2D.offset_polygon(kuori, 0.003, Geometry2D.JOIN_ROUND)[0]
		# Kaari järjestyksessä levyn toiselta reunalta toiselle (levyn takana oleva osa pois).
		var kaari: Array = []
		for p2 in kuori:
			if p2.y < -0.002:
				kaari.append(p2)
		var kesk := Vector2(0, -KILPI_VALI * 0.5)
		kaari.sort_custom(func(p: Vector2, r: Vector2) -> bool: return fposmod((p - kesk).angle() - PI * 0.5, TAU) < fposmod((r - kesk).angle() - PI * 0.5, TAU))
		var rata: Array = [Vector2(signf((kaari[0] as Vector2).x) * 0.062, 0.0)] + kaari + [Vector2(signf((kaari[-1] as Vector2).x) * 0.062, 0.0)]
		var renkaat := []
		for n in rata.size():
			var tan: Vector2 = ((rata[mini(n + 1, rata.size() - 1)] as Vector2) - (rata[maxi(n - 1, 0)] as Vector2)).normalized()
			var nor := Vector2(-tan.y, tan.x) * 0.0016
			var pp: Vector2 = rata[n]
			renkaat.append(Muoto.soikio(Vector3(x, pp.y, pp.x), Vector3(REMMI_LEV, 0, 0), Vector3(0, nor.y, nor.x), 12, 6.0))
		m.loft(renkaat, nahka)
		for e: float in [-1.0, 1.0]:  # niitit levyssä
			B.mesh(k, B.sphere(0.006, 8), Vector3(x, -0.007, e * 0.066), pelti.lightened(0.1))
	m.solmu(k, "Remmit")
	rd["kilpi"] = k


## Peitsi: kaksi harjanvartta teipattu peräkkäin, kärjessä vessanpömpelin kumikuppi (suu eteen). Rakennetaan
## paikalliselle -Z-akselille; paikka ja suunta lasketaan joka ruutu tähtäyksestä (_peitsi_asento).
func _peitsi(rd: Dictionary) -> void:
	var p := Node3D.new()
	p.name = "Peitsi"
	(rd.root as Node3D).add_child(p)
	var len0 := (Vector3(-2.0 * LANE, 1.45, -REACH) - GRIP).length()
	rd["peitsi"] = p
	rd["len"] = len0
	var puu := Color(0.78, 0.63, 0.4)
	var total := len0 + BUTT - 0.07
	var varsi := B.mesh(p, B.cyl(VARSI_R, VARSI_R, total, 10), Vector3(0, 0, BUTT - total / 2.0), puu, Vector3(90, 0, 0))
	varsi.name = "Varsi"
	# Jatkos keskellä: ilmastointiteippiä kolme kierrosta.
	for i in 3:
		B.mesh(p, B.cyl(0.0165, 0.0165, 0.05, 10), Vector3(0, 0, -len0 * 0.45 + (i - 1) * 0.07), Color(0.7, 0.72, 0.74), Vector3(90, 0, 0))
	B.mesh(p, B.cyl(0.015, 0.015, 0.02, 10), Vector3(0, 0, BUTT - 0.01), puu.darkened(0.2), Vector3(90, 0, 0))  # perän kierteet
	_pomppeli(rd)


func _pomppeli(rd: Dictionary) -> void:
	var p: Node3D = rd.peitsi
	var k := Node3D.new()
	k.name = "Pomppeli"
	k.position = Vector3(0, 0, -float(rd.len))
	p.add_child(k)
	var kumi := Color(0.72, 0.16, 0.1)
	# Kuppi: kapea kaula varressa, levenee suulle (Ø 13 cm). Sylinterin akseli Y käännetään -Z:lle (yläpää eteen).
	B.mesh(k, B.cyl(0.03, 0.02, 0.03, 16), Vector3(0, 0, 0.065), kumi.darkened(0.15), Vector3(-90, 0, 0))
	B.mesh(k, B.cyl(0.055, 0.03, 0.035, 20), Vector3(0, 0, 0.033), kumi, Vector3(-90, 0, 0))
	B.mesh(k, B.cyl(0.065, 0.055, 0.022, 20), Vector3(0, 0, 0.006), kumi.lightened(0.06), Vector3(-90, 0, 0))
	B.mesh(k, B.cyl(0.058, 0.058, 0.004, 20), Vector3(0, 0, -0.004), Color(0.25, 0.05, 0.04), Vector3(-90, 0, 0))  # suun varjo
	rd["pomppeli"] = k


func _pue_sankko(rd: Dictionary) -> void:
	if rd.sankko != null and is_instance_valid(rd.sankko):
		return
	var sk: Skeleton3D = (rd.ch as Node3D).skeleton
	var ennen := sk.get_children()
	Looks.Hatut.add(rd.ch, rd.hattu)
	for n in sk.get_children():
		if not ennen.has(n) and n is BoneAttachment3D:
			rd.sankko = n
	# Sankon keskipiste kiinnityksen kehyksessä (verkkojen yhteinen laatikko).
	var att: Node3D = rd.sankko
	if att == null:
		return
	var bb := AABB()
	var eka := true
	for mi: MeshInstance3D in att.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D()
		var q: Node3D = mi
		while q != att:
			xf = q.transform * xf
			q = q.get_parent()
		var a: AABB = xf * mi.get_aabb()
		bb = a if eka else bb.merge(a)
		eka = false
	rd["sankko_c"] = bb.get_center()
	rd["sankko_koko"] = bb.size


func _yleiso() -> void:
	var looks := [
		{"shirt": Color(0.2, 0.4, 0.25), "pants": Color(0.2, 0.2, 0.25), "hair": "Hair_Buzzed", "hair_color": Color(0.3, 0.2, 0.1), "height": 1.8, "bulk": 0.3, "shoe": "tyokenka"},
		{"model": "female", "shirt": Color(0.85, 0.3, 0.4), "pants": Color(0.3, 0.38, 0.6), "jeans": true, "hair": "Hair_Long", "hair_color": Color(0.8, 0.65, 0.3), "height": 1.65, "bulk": -0.4, "shoe": "lenkkari"},
		{"shirt": Color(0.9, 0.85, 0.3), "pants": Color(0.15, 0.15, 0.18), "hair": "Hair_Long", "hair_color": Color(0.12, 0.1, 0.08), "height": 1.74, "bulk": -0.6, "shoe": "lenkkari",
			"tracksuit": {"a": Color(0.5, 0.1, 0.5), "b": Color(0.1, 0.6, 0.6)}},
		{"model": "female", "shirt": Color(0.6, 0.75, 0.9), "pants": Color(0.35, 0.3, 0.25), "hair": "Hair_Long", "hair_color": Color(0.4, 0.25, 0.15), "height": 1.6, "bulk": 0.4, "shoe": "lenkkari"},
		{"shirt": Color(0.3, 0.3, 0.33), "pants": Color(0.25, 0.3, 0.45), "jeans": true, "hair": "Hair_Buzzed", "iakas": true, "hair_color": Color(0.6, 0.6, 0.6), "height": 1.7, "bulk": 0.8, "shoe": "tyokenka", "glasses": true},
		{"shirt": Color(0.75, 0.2, 0.15), "pants": Color(0.2, 0.25, 0.4), "jeans": true, "hair": "Hair_Long", "hair_color": Color(0.55, 0.35, 0.15), "height": 1.78, "bulk": -0.3, "shoe": "lenkkari"},
	]
	var paikat := [Vector2(-4.3, -3.2), Vector2(-4.6, -1.6), Vector2(-4.2, 0.2), Vector2(-4.7, 2.0), Vector2(4.4, -1.2), Vector2(4.2, 1.4)]
	for i in paikat.size():
		var p: Vector2 = paikat[i]
		var c := Looks.make(self, looks[i])
		c.position = Vector3(p.x, _gy(p.x, p.y) + 0.05, p.y)
		c.rotation.y = B.yaw_to(Vector3(-p.x, 0, 0))
		c.play("Idle_Talking" if i % 3 == 1 else "Idle", 0.0)
		if i == 0 or i == 4:
			Looks.add_cap(c)
		_katsojat.append(c)


# --- Kulku -------------------------------------------------------------------------------------------------------

func _alku() -> void:
	_phase = "intro"
	_pt = 0.0
	_slow = 1.0
	_me.z = -START
	_op.z = START
	for rd: Dictionary in [_me, _op]:
		rd.v = 0.0
		rd.lean = 0.0
		rd.hit = 0.0
		rd.vaihe = rng.randf() * TAU
		_pue_sankko(rd)
		if rd.pomppeli == null or not is_instance_valid(rd.pomppeli) or (rd.pomppeli as Node).get_parent() != rd.peitsi:
			_pomppeli(rd)
		_noja(rd)
	for f: Dictionary in _lentavat:
		if is_instance_valid(f.n):
			(f.n as Node).queue_free()
	_lentavat.clear()
	_aim_x = 0.0
	_kohde = 1
	# Vastustajan ajon valinnat: kohde ja tähtäysvirheen suunta (koko skaalataan pelaajan vauhdilla ohituksessa).
	_op["tahtaa"] = 1 if rng.randf() < float(opp.get("p_sankko", 0.5)) else 0
	_op["virhe"] = Vector2(rng.randfn(0.0, 1.0), rng.randfn(0.0, 1.0))
	_op["react"] = rng.randf_range(0.05, 0.3)
	_say = "AJO %d. %s vastaan sinä." % [_ajo, opp.get("nimi", "Sankkopää")]
	_sijoita(0.0)
	_kamera(0.0, true)


func _process(delta: float) -> void:
	if _done:
		return
	var dt := delta * _slow
	_t += dt
	_pt += delta
	if _phase != "ohi" and Lopetus.pyydetty():
		_lopeta(true)
		return
	match _phase:
		"intro":
			if _pt > 1.6:
				_phase = "lahto"
				_pt = 0.0
				_say = "VALMIINA..."
		"lahto":
			if _pt > 1.1:
				_phase = "ajo"
				_pt = 0.0
				_say = ""
				Sfx.play("whoosh", -8.0, 1.3)
		"ajo":
			_ohjaus(dt)
			_op.v = minf(float(_op.v) + ACC * dt, float(opp.get("v", 8.0))) if _pt > float(_op.react) else 0.0
			_me.z = float(_me.z) + float(_me.v) * dt
			_op.z = float(_op.z) - float(_op.v) * dt
			if float(_op.z) - float(_me.z) <= REACH:
				_sijoita(dt)
				_ohitus()
		"osuma":
			_slow = move_toward(_slow, 1.0, delta * 0.9) if _pt > 0.7 else 0.22
			_rullaa(dt)
			if _pt > 2.9:
				_phase = "tulos"
				_pt = 0.0
				_slow = 1.0
		"tulos":
			_rullaa(dt)
			if _pt > 2.2:
				_seuraava()
		"loppu":
			_rullaa(dt)
			if _pt > 3.0:
				_lopeta(false)
				return
	_sijoita(dt)
	_lenna(dt)
	_kamera(delta, false)
	Moottori.aja(_engine, float(_me.v), 0.8 if _phase == "ajo" else 0.0, dt)
	if _phase in ["lahto", "ajo"]:
		_keys.set_text("%s kaasu   [Hiiri] tai %s tähtää sivulle   %s %s   %s lopeta" % [Settings.cap("forward"), Settings.pair("left", "right"),
			Settings.cap("jump"), "tähtää kilpeen" if _kohde == 1 else "tähtää sankkoon", Lopetus.cap()])
	else:
		_keys.set_text("%s lopeta" % Lopetus.cap())
	_hud_c.queue_redraw()


## Hiiri sivulle tähtää kuten A ja D. Liike kootaan askeleen _ohjaus:lle.
func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not get_tree().paused and not Touch.active:
		_hiiri += CamCtl.liike(ev).x * float(Settings.get_v("mouse_sens_fps"))


## Pelaajan kaasu ja tähtäys (tai testin botti).
func _ohjaus(dt: float) -> void:
	var kaasu := Input.is_action_pressed("forward")
	var sivu := Input.get_axis("left", "right")
	if bot >= 0.0:
		kaasu = true
		_kohde = 1
		# Botti seuraa sankkoa: tavoite = sankon paikka omassa kehyksessä, viive ja virhe taidon mukaan.
		var tgt := _kohde_piste(_op, 1)
		var loc: Vector3 = (_me.root as Node3D).to_local(tgt)
		var want := loc.x + 2.0 * LANE + sin(_t * 3.1) * lerpf(0.18, 0.02, bot)
		sivu = clampf((want - _aim_x) * lerpf(3.0, 12.0, bot), -1.0, 1.0)
	elif Input.is_action_just_pressed("jump"):
		_kohde = 1 - _kohde
		Sfx.play("cloth", -10.0, 1.4)
	_me.v = minf(float(_me.v) + ACC * dt, V_MAX) if kaasu else maxf(float(_me.v) - 1.6 * dt, 0.0)
	_aim_x = clampf(_aim_x + sivu * AIM_V * dt + (_hiiri * HIIRI if bot < 0.0 else 0.0), -AIM_X, AIM_X)
	_hiiri = 0.0


## Kohteen keskipiste maailmassa: 1 = sankko, 0 = kilpi.
func _kohde_piste(rd: Dictionary, kohde: int) -> Vector3:
	if kohde == 1:
		if rd.sankko != null and is_instance_valid(rd.sankko) and rd.has("sankko_c"):
			return (rd.sankko as Node3D).global_transform * (rd.sankko_c as Vector3)
		return (rd.ch as Node3D).to_global((rd.ch as Node3D).bone_position("Head") + Vector3(0, 0.08, 0))
	return (rd.kilpi as Node3D).global_position


func _karki(rd: Dictionary) -> Vector3:
	return (rd.peitsi as Node3D).to_global(Vector3(0, 0, -float(rd.len)))


## Mopot paikoilleen, kallistukset, tähtäykset ja peitsen ote.
func _sijoita(dt: float) -> void:
	# Vastustaja heiluu sivulle (väistö): kallistus renkaiden kosketuspisteen ympäri.
	var ajossa := _phase == "ajo"
	var vaisto: float = opp.get("vaisto", 0.05)
	var want_lean := 0.0
	if ajossa:
		want_lean = asin(clampf(vaisto * sin(_t * 4.4 + float(_op.vaihe)) / 1.6, -0.3, 0.3))
	_op.lean = lerpf(float(_op.lean), want_lean, clampf(dt * 8.0, 0.0, 1.0))
	_me.lean = lerpf(float(_me.lean), 0.0, clampf(dt * 6.0, 0.0, 1.0))
	for rd: Dictionary in [_me, _op]:
		var root: Node3D = rd.root
		var x := -LANE if rd.me else LANE
		root.position = Vector3(x, _gy(x, float(rd.z)) + 0.02, float(rd.z))
		root.rotation = Vector3(0, PI if rd.me else 0.0, float(rd.lean))
		rd.hit = maxf(float(rd.hit) - dt * 1.4, 0.0)
		_noja(rd)
	# Tähtäykset mopon kehyksessä.
	var amp := huojunta(float(_me.v), drunk)
	var w := Vector2(sin(_t * 5.3) * 0.7 + sin(_t * 8.9 + 1.3) * 0.3, sin(_t * 6.1 + 0.7) * 0.7 + sin(_t * 10.3) * 0.3) * amp
	var ky: float = (_me.root as Node3D).to_local(_kohde_piste(_op, _kohde)).y
	if not ajossa and _phase != "lahto" and _phase != "intro":
		w = Vector2.ZERO
	var my_aim := Vector2(_aim_x, ky) + w
	_me.aim = (_me.aim as Vector2).lerp(my_aim, clampf(dt * 14.0, 0.0, 1.0)) if dt > 0.0 else my_aim
	var ot: Vector3 = (_op.root as Node3D).to_local(_kohde_piste(_me, int(_op.get("tahtaa", 1))))
	var s := opp_sigma(float(opp.get("sigma", 0.25)), float(_me.v))
	var op_aim := Vector2(ot.x + 2.0 * LANE, ot.y) + (_op.get("virhe", Vector2.ZERO) as Vector2) * s
	op_aim.x = clampf(op_aim.x, -0.7, 0.7)
	op_aim.y = clampf(op_aim.y, 0.8, 2.1)
	_op.aim = (_op.aim as Vector2).lerp(op_aim, clampf(dt * 5.0, 0.0, 1.0)) if dt > 0.0 else op_aim
	for rd: Dictionary in [_me, _op]:
		_peitsi_asento(rd)


## Ajoasennon etunoja; osuma heilauttaa ylävartalon taakse sen verran, että vasen käsi yltää yhä kahvaan, ja pään enemmän.
func _noja(rd: Dictionary) -> void:
	var a: float = Mopo.ISTUMA.pappa[1]
	(rd.ch as Node3D).set_override("spine_01", Vector3.RIGHT, -a + 0.17 * float(rd.hit))
	(rd.ch as Node3D).set_override("Head", Vector3.RIGHT, a * 0.5 + 0.4 * float(rd.hit))


## Peitsi otteesta kärkeen ja oikea käsi varteen (rd.ote).
func _peitsi_asento(rd: Dictionary) -> void:
	var p: Node3D = rd.peitsi
	var aim: Vector2 = rd.aim
	var tip := Vector3(-2.0 * LANE + aim.x, aim.y, -REACH)
	var d := (tip - GRIP).normalized()
	p.transform = Transform3D(Basis.looking_at(d, Vector3.UP), GRIP)
	var ch: Node3D = rd.ch
	# Kämmen varren päältä, peukalo kärkeen päin ja kyynärpää alhaalla kyljen vieressä: ranne taipuu vain noin 10°.
	var k := Ote.kasi(rd.ote, GRIP - ch.position, d, Vector3(0.24, -0.86, -0.45), Vector3(0.56, 0.5, -0.66))
	ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", k.origin, ch.bone_position("upperarm_r") + Vector3(0.1, -0.5, 0.5))
	ch.set_ik_orient("arm_r", k.basis, 1.0)


## Ohituksen hetki: molempien osumat ratkaistaan samalla ruudulla.
func _ohitus() -> void:
	var oma := _ratkaise(_me, _op)
	var vas := _ratkaise(_op, _me)
	if _ajo - 1 < pakota.size():
		oma = int(pakota[_ajo - 1][0])
		vas = int(pakota[_ajo - 1][1])
	_cross = (((_me.root as Node3D).position + (_op.root as Node3D).position) / 2.0) + Vector3(0, 1.3, 0)
	var pm := pisteet(oma)
	var po := pisteet(vas)
	_pisteet += Vector2i(pm, po)
	if pm > po:
		_voitot.x += 1
	elif po > pm:
		_voitot.y += 1
	var nimi: String = opp.get("nimi", "Sankkopää")
	var t := ""
	match oma:
		3: t = "SANKKO LENSI! +3"
		2: t = "Sankko kolahti, vauhtia liian vähän. +1"
		1: t = "Kilpeen! +1"
		_: t = "Ohi meni."
	match vas:
		3: t += "  %s vei sinun sankkosi: 3." % nimi
		2: t += "  %s kolautti sankkoasi: 1." % nimi
		1: t += "  %s osui kilpeesi: 1." % nimi
		_: t += "  %s ajoi ohi." % nimi
	_viime = {"me": oma, "opp": vas, "teksti": t}
	loki.append({"ajo": _ajo, "me": oma, "opp": vas, "v": float(_me.v), "v_opp": float(_op.v), "t": _pt})
	_say = t
	_osumapalaute(_me, _op, oma)
	_osumapalaute(_op, _me, vas)
	if oma == 0 and vas == 0:
		Sfx.play("whoosh", -6.0, 0.8)
	_phase = "osuma"
	_pt = 0.0
	_slow = 0.22
	if B.diag():
		print("TURNAJAISET ajo %d: minä %d (v %.1f), vastustaja %d (v %.1f), kesto %.2f s" % [_ajo, oma, float(_me.v), vas, float(_op.v),
			float(loki[-1].t)])


func _ratkaise(a: Dictionary, b: Dictionary) -> int:
	var k := to_local(_karki(a))
	var s := to_local(_kohde_piste(b, 1))
	var ki := to_local(_kohde_piste(b, 0))
	return osuma(Vector2(k.x, k.y), Vector2(s.x, s.y), Vector2(ki.x, ki.y), float(a.v))


## Osuman näkyvä seuraus: sankko lentää pömpeli kiinni pohjassa, kilpi kumahtaa, kuski horjahtaa.
func _osumapalaute(a: Dictionary, b: Dictionary, o: int) -> void:
	if o == 0:
		return
	var suunta := Vector3(0, 0, 1.0 if a.me else -1.0)
	b.hit = 1.0 if o == 3 else 0.55
	b.lean = float(b.lean) + (0.16 if o == 3 else 0.07) * (1.0 if b.me else -1.0)
	_shake = maxf(_shake, 0.5 if o == 3 else 0.25)
	_polly(to_local(_karki(a)), Color(0.95, 0.9, 0.75))
	if o == 3:
		Sfx.play("tolkki", 3.0)
		Sfx.play("punch_heavy", -4.0, 1.1)
		var att: Node3D = b.sankko
		var hold := Node3D.new()
		add_child(hold)
		hold.global_transform = att.global_transform
		for c in att.get_children():
			att.remove_child(c)
			hold.add_child(c)
		att.queue_free()
		b.sankko = null
		# Pömpeli imeytyy sankkoon ja lähtee mukaan.
		var pk: Node3D = a.pomppeli
		var gt := pk.global_transform
		pk.get_parent().remove_child(pk)
		hold.add_child(pk)
		pk.global_transform = gt
		a.pomppeli = null
		var c0: Vector3 = hold.to_global(b.sankko_c)
		_lentavat.append({"n": hold, "v": suunta * float(a.v) * 0.5 + Vector3(rng.randf_range(-0.8, 0.8), 3.6, 0),
			"w": Vector3(rng.randf_range(-7, 7), rng.randf_range(-3, 3), rng.randf_range(-7, 7)), "c": hold.to_local(c0), "maa": 0})
	else:
		Sfx.play("punch", -3.0, 0.8 if o == 1 else 1.3)
		Sfx.play("tolkki", -3.0)


func _polly(p: Vector3, col: Color) -> void:
	var ps := CPUParticles3D.new()
	ps.amount = 18
	ps.lifetime = 0.5
	ps.one_shot = true
	ps.explosiveness = 1.0
	ps.direction = Vector3.UP
	ps.spread = 80.0
	ps.initial_velocity_min = 1.0
	ps.initial_velocity_max = 2.6
	ps.gravity = Vector3(0, -5.0, 0)
	var sm := SphereMesh.new()
	sm.radius = 0.025
	sm.height = 0.05
	sm.material = B.unshaded(col)
	ps.mesh = sm
	add_child(ps)
	ps.position = p
	ps.emitting = true
	get_tree().create_timer(2.0, false).timeout.connect(ps.queue_free)


## Lentävät sankot: heittoliike, pyöriminen, yksi pomppu ja pysähdys maahan.
func _lenna(dt: float) -> void:
	for f: Dictionary in _lentavat:
		var n: Node3D = f.n
		if not is_instance_valid(n) or int(f.maa) >= 2:
			continue
		f.v = (f.v as Vector3) + Vector3(0, -9.8, 0) * dt
		n.position += (f.v as Vector3) * dt
		var w: Vector3 = f.w
		if w.length() > 0.01:
			n.transform.basis = Basis(w.normalized(), w.length() * dt) * n.transform.basis
		var c: Vector3 = n.transform * (f.c as Vector3)
		var gy := _gy(c.x, c.z) + 0.14
		if c.y < gy and (f.v as Vector3).y < 0.0:
			n.position.y += gy - c.y
			f.maa = int(f.maa) + 1
			f.v = Vector3((f.v as Vector3).x * 0.5, -(f.v as Vector3).y * 0.35, (f.v as Vector3).z * 0.5)
			f.w = w * 0.4
			Sfx.play("tolkki", -3.0)
			if int(f.maa) >= 2:
				f.v = Vector3.ZERO


## Ohituksen jälkeen mopot rullaavat radan päähän ja pysähtyvät.
func _rullaa(dt: float) -> void:
	for rd: Dictionary in [_me, _op]:
		var suunta := 1.0 if rd.me else -1.0
		var jaljella := START - suunta * float(rd.z)
		var raja := sqrt(maxf(2.0 * 3.2 * maxf(jaljella, 0.0), 0.0))
		rd.v = minf(float(rd.v), raja)
		rd.z = float(rd.z) + suunta * float(rd.v) * dt


func _seuraava() -> void:
	var ratkesi := _voitot.x >= 2 or _voitot.y >= 2 or _ajo >= AJOJA
	if not ratkesi:
		_ajo += 1
		_alku()
		return
	_phase = "loppu"
	_pt = 0.0
	var won := _voitin()
	_say = "VOITTO! Ajot %d–%d, pisteet %d–%d." % [_voitot.x, _voitot.y, _pisteet.x, _pisteet.y] if won \
		else "%s voitti. Ajot %d–%d, pisteet %d–%d." % [opp.get("nimi", "Sankkopää"), _voitot.x, _voitot.y, _pisteet.x, _pisteet.y]
	Sfx.palaute("voitto" if won else "havio")
	for c: Node3D in _katsojat:
		c.play("Idle" if won else "Idle_Talking", 0.3)
	if won:
		Riemu.juhli(self, _katsojat, 3, 4.5)


func _voitin() -> bool:
	if _voitot.x != _voitot.y:
		return _voitot.x > _voitot.y
	return _pisteet.x > _pisteet.y


func _lopeta(kesken: bool) -> void:
	if _done:
		return
	_done = true
	_phase = "ohi"
	_engine.stop()
	_hud.queue_free()
	if is_instance_valid(_prev_cam):
		_prev_cam.current = true
	finished.emit({"won": (not kesken) and _voitin(), "kesken": kesken, "ajot": _voitot, "pisteet": _pisteet})


# --- Kamera ------------------------------------------------------------------------------------------------------

## Ajossa kamera kulkee vastustajan kaistan yllä pelaajan takana: peitsen kärki ja vastaan tuleva sankko ovat samalla
## linjalla kuvan keskellä, pelaajan mopo rajautuu oikeaan alakulmaan. Zoom pitää sankon vähintään n. 45 px leveänä,
## kun väliä on alle 10 m. Osumassa sivukuva ohituskohdasta.
func _kamera(delta: float, heti: bool) -> void:
	var pos: Vector3
	var look: Vector3
	var fov := 55.0
	if _phase in ["intro", "lahto", "ajo"]:
		var mz: float = _me.z
		var sankko := to_local(_kohde_piste(_op, 1))
		var d := maxf(sankko.z - (mz - 3.4), 2.0)
		pos = Vector3(0.28, _gy(0.28, mz - 3.4) + 2.05, mz - 3.4)
		look = Vector3(LANE * 0.55, sankko.y - 0.15, mz + minf(d - 3.4, 9.0))
		# Kaukana laaja kuva, lähestyessä zoom: sankko pysyy n. 46 px leveänä (0,3 m * 720 px / (2 * 2,3)).
		fov = lerpf(55.0, clampf(rad_to_deg(2.0 * atan(2.3 / d)), 20.0, 55.0), clampf((30.0 - d) / 14.0, 0.0, 1.0))
	else:
		var kohde: Dictionary = _op if int(_viime.get("me", 0)) >= int(_viime.get("opp", 0)) else _me
		if _phase == "loppu":
			kohde = _me
		var kp: Vector3 = (kohde.root as Node3D).position + Vector3(0, 1.25, 0)
		var seur := kp
		for f: Dictionary in _lentavat:
			if is_instance_valid(f.n) and _phase != "loppu":
				seur = (f.n as Node3D).transform * (f.c as Vector3)  # lentävä sankko vie katseen
		if _lentavat.is_empty() and _phase != "loppu":
			seur = _cross  # ei sankkoa ilmassa: katse ohituskohdassa
		var sivu := -1.0 if kohde.me else 1.0
		pos = Vector3(sivu * 2.5, _cross.y + 0.9, _cross.z + (1.0 if kohde.me else -1.0) * 2.2)  # aidan ja yleisön välistä, aidan yli
		if _phase == "loppu":
			pos = kp + Vector3(-2.6, 0.5, 3.4)
		look = seur
		fov = 58.0
	if _shake > 0.0:
		_shake = maxf(_shake - delta * 1.6, 0.0)
		pos += Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), 0) * _shake * 0.12
	var want := Transform3D(Basis.looking_at(look - pos, Vector3.UP), pos)
	if heti or _phase in ["intro", "lahto", "ajo"] or _pt < 0.05:
		_cam.transform = want
		_cam.fov = fov
	else:
		_cam.transform = _cam.transform.interpolate_with(want, clampf(delta * 6.0, 0.0, 1.0))
		_cam.fov = lerpf(_cam.fov, fov, clampf(delta * 6.0, 0.0, 1.0))


# --- Ruutu -------------------------------------------------------------------------------------------------------

func _draw_hud() -> void:
	var ci := _hud_c
	var s := ci.size
	var f := ThemeDB.fallback_font
	var nimi: String = opp.get("nimi", "Sankkopää")
	# Pistetaulu ylhäällä keskellä: ajovoitot palloina ja pisteet.
	var w := 780.0  # pitkä nimi ("Sir Seppo Sankkopää") mahtuu voittopallojen viereen (V-751)
	var r := Rect2((s.x - w) / 2.0, 14, w, 64)
	MG.box(ci, r, Color(0.1, 0.07, 0.05, 0.86), 10, 4, Color(0.75, 0.6, 0.25), 2)
	ci.draw_string(f, r.position + Vector2(0, 24), "PAPPA-TUNTURI-TURNAJAISET · %s · AJO %d" % [paikka.to_upper(), _ajo], HORIZONTAL_ALIGNMENT_CENTER, w, 16,
		Color(1.0, 0.86, 0.4))
	ci.draw_string(f, r.position + Vector2(18, 52), "SINÄ  %d p" % _pisteet.x, HORIZONTAL_ALIGNMENT_LEFT, 200, 20, Color(1, 0.97, 0.9))
	ci.draw_string(f, r.position + Vector2(w - 318, 52), "%s  %d p" % [nimi, _pisteet.y], HORIZONTAL_ALIGNMENT_RIGHT, 300, 20, Color(1, 0.97, 0.9))
	for i in 2:
		ci.draw_circle(r.position + Vector2(w / 2.0 - 46 + i * 22, 46), 8, Color(0.95, 0.75, 0.15) if i < _voitot.x else Color(0.3, 0.26, 0.2))
		ci.draw_circle(r.position + Vector2(w / 2.0 + 24 + i * 22, 46), 8, Color(0.85, 0.2, 0.15) if i < _voitot.y else Color(0.3, 0.26, 0.2))
	ci.draw_string(f, r.position + Vector2(w / 2.0 - 8, 52), "–", HORIZONTAL_ALIGNMENT_LEFT, 20, 18, Color(1, 0.97, 0.9))
	if _phase in ["lahto", "ajo"]:
		# Vauhtimittari: raja, jonka yli sankko lähtee lentoon.
		var m := Rect2(s.x - 96, s.y * 0.36, 30, 220)
		MG.box(ci, m.grow(6), Color(0.1, 0.07, 0.05, 0.8), 6)
		var u := clampf(float(_me.v) / V_MAX, 0.0, 1.0)
		ci.draw_rect(Rect2(m.position.x, m.end.y - m.size.y * u, m.size.x, m.size.y * u), Color(0.95, 0.6, 0.15) if float(_me.v) < V_KNOCK else Color(0.35, 0.8, 0.35))
		var ky := m.end.y - m.size.y * V_KNOCK / V_MAX
		ci.draw_rect(Rect2(m.position.x - 6, ky - 2, m.size.x + 12, 4), Color(1, 1, 1))
		ci.draw_string(f, Vector2(m.position.x - 46, m.end.y + 26), "VAUHTI", HORIZONTAL_ALIGNMENT_CENTER, 120, 15, Color(1, 0.97, 0.9))
		ci.draw_string(f, Vector2(m.position.x - 124, ky + 5), "sankko lähtee", HORIZONTAL_ALIGNMENT_RIGHT, 112, 13, Color(1, 0.97, 0.9))
		# Tähtäin: rengas kärjen kohdalla ruudulla.
		var kp := _karki(_me)
		if not _cam.is_position_behind(kp):
			var sp := _cam.unproject_position(kp)
			ci.draw_arc(sp, 20, 0, TAU, 28, Color(1, 1, 1, 0.85), 2.0)
			ci.draw_string(f, sp + Vector2(-60, 40), "SANKKO" if _kohde == 1 else "KILPI", HORIZONTAL_ALIGNMENT_CENTER, 120, 14, Color(1, 1, 1, 0.9))
	if _say != "":
		var bw := minf(s.x - 80.0, 860.0)
		var br := Rect2((s.x - bw) / 2.0, 92, bw, 46)
		MG.box(ci, br, Color(0.98, 0.94, 0.82, 0.95), 10, 4, Color(0.35, 0.25, 0.15), 2)
		ci.draw_string(f, br.position + Vector2(0, 30), _say, HORIZONTAL_ALIGNMENT_CENTER, bw, 19, Color(0.2, 0.14, 0.08))
