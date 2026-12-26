extends "res://scripts/rikos/osa.gd"
## Asemalaiturin hyvästit (#56, muuttotappio): sunnuntai-iltana klo 18.30 alkaen Kajaanin asemalaiturilla Tiina odottaa
## Oulun junaa (Vaalan kautta, lähtee 20.35: main.gd JUNAT["vaala"]), ja Jussi saattaa. Tiina lähtee Ouluun
## opiskelemaan; Kajaanista muutettiin 90-luvulla etenkin Ouluun ja Helsinkiin (lukuja ei esitetä).
## Hiljainen tarina ilman vitsejä: "Onko kaikki mukana?" -> reppu jäi Asemanbaariin tuolin selkään (sisätila
## kajaani_baari_interior.gd "asemanbaari", ovet kadulta ja laiturilta), pelaaja hakee sen. Kahvit voi hakea samalta tiskiltä (KAHVI_HINTA, vapaaehtoinen). Kun reppu on tuotu, kolme tapaa sanoa
## hyvästit; kaikki päättyvät samoin: juna tulee laiturille, Tiina nousee kyytiin (junaan_nousu.gd: ovi, astimet ja laukku),
## he vilkuttavat toisilleen (vilkutus.gd) ja lupaavat soittaa. Legendaarinen hetki "Asemalaiturin hyvästit" (endings.gd), maine +2 kerran, ei rahaa. Sen jälkeen pari ei
## enää tule laiturille. Osa käyttää rikos-osien rajapintaa kuten pilluralli (osa.gd).
## Kehys: juuri laiturin pinnalla, -Z = parin kasvot asemarakennukselle päin (laiturille tulija), +X = laiturin suunta.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Helena := preload("res://scripts/rikos/helena.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Ote := preload("res://scripts/ote.gd")
const Hihnat := preload("res://scripts/porukan_hihnat.gd")
const VaununOvi := preload("res://scripts/vaunun_ovi.gd")
const Nousu := preload("res://scripts/rikos/junaan_nousu.gd")
const Vilkutus := preload("res://scripts/vilkutus.gd")

const AUKI := 18 * 60 + 30
const LAHTO := 1235.0  # main.gd JUNAT["vaala"]: illan juna Vaalaan ja Ouluun 20.35
const SUNNUNTAI := 6  # main.gd _weekday(): 0 = maanantai
const PUHE_R := 2.6
const NAKYY_R := 180.0
const VALI_LAITURI := 13.0  # junaan nousun kohdasta (kohde "laituri", r 9) laituria pitkin
const KAHVI_HINTA := 2.4  # kaksi kahvia pahvimukeissa
const MAINE := 2.0
const LEGENDA := "asemalaiturin_hyvastit"

const TIINA := {"kuka": "tiina", "model": "female", "height": 1.66, "shirt": Color(0.34, 0.47, 0.66), "pants": Color(0.14, 0.15, 0.2),
	"hair": "Hair_Long", "hair_color": Color(0.62, 0.48, 0.28), "shoes": Color(0.9, 0.9, 0.88)}  # farkkutakki, mustat farkut
const JUSSI := {"kuka": "jussi", "height": 1.8, "shirt": Color(0.55, 0.16, 0.14), "pants": Color(0.2, 0.27, 0.42), "hair": "Hair_SimpleParted",
	"hair_color": Color(0.3, 0.22, 0.14), "shoes": Color(0.15, 0.13, 0.12)}  # punainen flanellipaita, farkut

const HELLO_EKA := "Jussi: \"Moi. Tiina lähtee Ouluun, opiskelemaan. Juna lähtee 20.35.\"\nTiina katsoo raiteita eikä sano mitään."
const HELLO := ["Jussi: \"Moi taas. Vielä hetki aikaa.\"", "Tiina: \"Moi. Mä yritän muistaa, mitä kaikkea mä unohdin.\"",
	"Jussi: \"Juna on kohta täällä. Ihan kohta.\""]
const HELLO_REPPU := "Tiina: \"Löytyikö se?\""
const PYYNTO := "Tiina avaa laukun, sulkee sen ja avaa uudestaan.\nTiina: \"Voi ei. Reppu. Mä jätin sen Asemanbaariin tuolin selkään. Siinä on kaikki paperit, opiskelutodistus ja passikuvat.\"\nJussi: \"Mää en jätä sua tähän yksin. Kerkeekö joku...?\""
const REPPU_KIITOS := "Tiina ottaa repun kahdella kädellä ja painaa sen rintaa vasten. Sitten se menee selkään, eikä lähde siitä enää.\nTiina: \"Kiitos. Ilman tätä mä olisin seissyt huomenna toimiston ovella tyhjin käsin.\""
const KAHVI_PYYNTO := "Jussi: \"Kahvit ois hyvä. Tiinalle maidolla.\""
const KAHVI_KIITOS := "Kaksi pahvimukia höyryää laiturin viileässä. Tiina puhaltaa omaansa ja nojaa Jussin olkaan."
const LINES := [
	"Tiina: \"Oulussa on asunto jo. Yksiö Raksilassa, kolmas kerros. Mä en oo ikinä asunut kolmannessa kerroksessa.\"",
	"Jussi: \"Mää jään tänne. Isän firmaan, jos sillä on töitä. Joku tänne pitää jäädä.\"",
	"Tiina: \"Puolet meidän luokasta on jo lähteny. Oulu, Helsinki, Tampere. Ihan ku ne ois sopinu.\"",
	"Jussi: \"Kajaaniin tuli ammattikorkea kokeiluna. Mää sanoin sille, että hae sinne. Se haki Ouluun.\"",
	"Tiina: \"Mä tuun jouluna. Ja ehkä syyslomalla, jos on rahaa junaan.\"",
	"Jussi: \"Mää kävin eilen sen kanssa Kaukametsässä viimeisen kerran. Siis viimeisen kerran ennen joulua.\"",
]
const SANAT := {
	"hyv_sano_soita": ["Sano: \"Soittakaa toisillenne. Joka sunnuntai.\"",
		"Jussi nyökkää. Tiina: \"Joka sunnuntai kuudelta. Mä soitan kopista, jos asunnossa ei oo vielä puhelinta.\""],
	"hyv_sano_juna": ["Sano: \"Oulu ei oo kaukana. Juna kulkee kumpaankin suuntaan.\"",
		"Tiina hymyilee ensimmäistä kertaa. Jussi: \"Niin kulkee. Mää tuun käymään, kun saan palkan.\""],
	"hyv_hiljaa": ["Älä sano mitään. Astu sivuun.",
		"Astut pari askelta sivuun. Tiina ja Jussi seisovat hetken otsat vastakkain eivätkä sano mitään."],
}
const LOPPU := "Juna nytkähtää liikkeelle. Tiina ikkunassa: \"Mä soitan heti, ku oon perillä!\" Jussi vilkuttaa: \"Mää vastaan! Ekalla soitolla!\""
const JUSSI_PERAAN := "Se soittaa. Se lupas."

var tavattu := false
var valmis := false  # legenda koettu: pari ei enää tule laiturille
var pyynto_day := -1  # päivä, jona reppu huomattiin
var reppu_day := -1  # reppu haettu baarista (pelaajalla)
var reppu_annettu_day := -1
var kahvi_pyynto_day := -1
var kahvi_day := -1  # kahvit ostettu (pelaajalla)
var kahvi_annettu_day := -1
var loppu_day := -1  # hyvästit sanottu tänään

var _k: Node3D  # kajaani.gd
var _v: Dictionary = {}  # juuri, Tiina, Jussi, laukku, reppu (solmut), kupla
const LAHTOON := 3.5  # s: ovi kiinni -> juna lähtee
var _nousu: Nousu
var _loppu := ""  # "" / "juna" (odotetaan junaa) / "nousu" / "kyydissa" (Tiina noussut, ovi kiinni) / "ohi"
var _loppu_t := 0.0
var _lahti := false  # juna lähti liikkeelle Tiina kyydissä
var _vilkutus := 0.0
var _tuolireppu: Node3D  # reppu Asemanbaarin tuolin selässä
var _deck: Array = []
var _last := -1


func _init() -> void:
	talkers = ["hyvastit"]


func paikalla() -> bool:
	if valmis and loppu_day != game.day:
		return false
	if loppu_day == game.day:
		return _loppu != ""  # loppukohtaus ja sen jälkeen: Jussi jää laiturille (Tiina on junassa)
	return game._weekday() == SUNNUNTAI and game.clock_min >= AUKI and game.clock_min < LAHTO


## Parin paikka kajaani.gd:n kehyksessä: [paikka, laiturin suunta, raiteelle] tai [] (laituria ei ole).
static func paikka(k: Node3D) -> Array:
	if k.platform_board == Vector3.ZERO or k.platform_seg.size() < 2:
		return []
	var a: Vector3 = k.platform_seg[0]
	var b: Vector3 = k.platform_seg[1]
	var along := Vector3(b.x - a.x, 0, b.z - a.z)
	var seg := along.length()
	along = along / maxf(seg, 0.001)
	var bu: float = (k.platform_board - a).dot(along)
	# Junaan nousun kohdasta sinne, missä laituria on enemmän (kohteen "laituri" säde 9 m + puhe 2,6 m).
	var u := bu + VALI_LAITURI if seg - bu > bu else bu - VALI_LAITURI
	u = clampf(u, 1.5, seg - 1.5)
	var at := a + along * u - (k.platform_dir as Vector3) * 0.3  # laatan keskeltä vähän asemalle päin, kauas raiteen reunasta
	return [Vector3(at.x, a.y + (b.y - a.y) * u / maxf(seg, 0.001), at.z), along, k.platform_dir]


# --- Rakennus ------------------------------------------------------------------------------------------------

func _rakenna() -> void:
	_k = game.kajaani
	var pk := paikka(_k)
	if pk.is_empty():
		return
	var root := Node3D.new()
	root.name = "Hyvastit"
	_k.add_child(root)
	root.position = pk[0]
	root.rotation.y = B.yaw_to(-(pk[2] as Vector3))  # -Z = asemalle päin
	var tiina := Looks.make(root, TIINA)
	tiina.position = Vector3(-0.4, 0, 0)
	tiina.rotation.y = deg_to_rad(-30.0)  # kääntyneenä Jussiin päin
	tiina.play("Idle", 0.0)
	var jussi := Looks.make(root, JUSSI)
	jussi.position = Vector3(0.45, 0, 0)
	jussi.play("Idle", 0.0)
	jussi.anim.advance(0.7)
	# Matkalaukku Tiinan vasemmalla (-X), kahva ylhäällä; reppu odottaa baarissa (näkyy Tiinan selässä tuonnin jälkeen).
	var lk: Node3D = Helena.matkalaukku(root, false)
	lk.position = Vector3(-1.15, 0, 0.1)
	lk.rotation.y = deg_to_rad(12.0)
	var rp: Array = Hihnat.reppu(tiina, reppu(root), Color(0.10, 0.10, 0.12))
	var body := StaticBody3D.new()
	root.add_child(body)
	body.add_child(B.box_shape(Vector3(1.6, 1.8, 0.45), Vector3(0, 0.9, 0)))
	body.add_child(B.box_shape(Vector3(Helena.LAUKKU.x, Helena.LAUKKU.y + Helena.LAUKKU_PYORA, Helena.LAUKKU.z),
		lk.position + Vector3(0, (Helena.LAUKKU.y + Helena.LAUKKU_PYORA) / 2.0, 0)))
	var kupla := B.bubble(jussi, Vector3(0, 2.15, 0))
	_v = {"root": root, "tiina": tiina, "jussi": jussi, "laukku": lk, "reppu": rp, "body": body,
		"layer": body.collision_layer, "kupla": kupla}
	_nayta_tavarat()


## Punainen 90-luvun koulureppu: pyöristetty säkki, kannen läppä solkineen, etutasku vetoketjuineen ja kantolenkki. Pohja
## y = 0, +Z = selkäpuoli. Olkahihnat tulevat vartalon mukaan (porukan_hihnat.gd reppu).
static func reppu(parent: Node3D) -> Node3D:
	var r := Node3D.new()
	r.name = "Reppu"
	parent.add_child(r)
	var u := Muoto.new()
	var puna := B.mat(Color(0.66, 0.11, 0.10))
	var tumma := B.mat(Color(0.40, 0.07, 0.07))
	var musta := B.mat(Color(0.07, 0.07, 0.08))
	var rengas := func(y: float, hx: float, z0: float, z1: float, s: float) -> PackedVector3Array:
		var o := PackedVector3Array()
		for p: Vector2 in Muoto.pyorista([Vector2(-hx, z0), Vector2(hx, z0), Vector2(hx, z1), Vector2(-hx, z1)], s, 4):
			o.append(Vector3(p.x, y, p.y))
		return o
	# Säkki: tumma vahvikepohja, pullistuva vartalo ja pyöreä yläosa. Selkäpuoli (z 0,088) on suora.
	u.loft([rengas.call(0.0, 0.125, -0.055, 0.07, 0.04), rengas.call(0.012, 0.150, -0.080, 0.086, 0.05), rengas.call(0.075, 0.158, -0.090, 0.088, 0.05)], tumma, true, 60.0)
	u.loft([rengas.call(0.075, 0.158, -0.090, 0.088, 0.05), rengas.call(0.20, 0.164, -0.098, 0.088, 0.055), rengas.call(0.34, 0.160, -0.092, 0.088, 0.055),
		rengas.call(0.42, 0.150, -0.075, 0.087, 0.055), rengas.call(0.465, 0.125, -0.045, 0.080, 0.05), rengas.call(0.485, 0.08, -0.01, 0.06, 0.03)], puna, true, 60.0)
	# Kannen läppä kulkee yläosan yli etupuolelle; sen reunassa on musta kantti.
	var lappa := []
	for q: Array in [[0.492, 0.055, 0.105], [0.490, 0.0, 0.135], [0.470, -0.050, 0.150], [0.425, -0.086, 0.158], [0.36, -0.102, 0.160], [0.295, -0.107, 0.156]]:
		lappa.append(PackedVector3Array([Vector3(-q[2], q[0], q[1]), Vector3(q[2], q[0], q[1]), Vector3(q[2], q[0] - 0.006, q[1] + 0.010), Vector3(-q[2], q[0] - 0.006, q[1] + 0.010)]))
	u.loft(lappa, B.mat(Color(0.74, 0.14, 0.12)), true, 50.0)
	u.tanko(Vector3(-0.156, 0.293, -0.104), Vector3(0.156, 0.293, -0.104), 0.006, musta, -1.0, 8)
	# Etutasku vetoketjuineen, solki ja sen hihna.
	u.loft([rengas.call(0.055, 0.105, -0.125, -0.07, 0.02), rengas.call(0.075, 0.122, -0.142, -0.07, 0.03), rengas.call(0.19, 0.122, -0.142, -0.07, 0.03),
		rengas.call(0.225, 0.110, -0.122, -0.07, 0.02)], puna, true, 60.0)
	u.putki([Vector3(-0.112, 0.196, -0.132), Vector3(-0.09, 0.202, -0.141), Vector3(0.09, 0.202, -0.141), Vector3(0.112, 0.196, -0.132)], 0.004, musta, 6, 3)
	u.tanko(Vector3(0.088, 0.20, -0.146), Vector3(0.090, 0.168, -0.149), 0.004, B.mat(Color(0.7, 0.7, 0.68)), -1.0, 6)
	u.loft([rengas.call(0.232, 0.013, -0.108, -0.098, 0.002), rengas.call(0.33, 0.013, -0.114, -0.104, 0.002)], musta, true)
	u.loft([rengas.call(0.262, 0.024, -0.122, -0.102, 0.006), rengas.call(0.300, 0.024, -0.124, -0.104, 0.006)], musta, true, 60.0)
	u.putki([Vector3(-0.035, 0.478, 0.075), Vector3(-0.030, 0.525, 0.080), Vector3(0.030, 0.525, 0.080), Vector3(0.035, 0.478, 0.075)], 0.007, musta, 6)  # kantolenkki
	u.solmu(r, "Sakki")
	return r


## Pahvimuki: valkoinen, ruskea raita ja muovikansi. Origo mukin puolivälissä.
static func _muki() -> Node3D:
	var m := Node3D.new()
	B.mesh(m, B.cyl(0.04, 0.032, 0.1, 10), Vector3(0, 0.0, 0), Color(0.96, 0.95, 0.92))
	B.mesh(m, B.cyl(0.039, 0.037, 0.025, 10), Vector3(0, 0.01, 0), Color(0.55, 0.33, 0.18))
	B.mesh(m, B.cyl(0.043, 0.043, 0.012, 10), Vector3(0, 0.056, 0), Color(0.85, 0.85, 0.82))
	return m


func _nayta_tavarat() -> void:
	if _v.is_empty():
		return
	for n: Node3D in _v.reppu:
		n.visible = reppu_annettu_day == game.day
	var kahvit: bool = kahvi_annettu_day == game.day and _loppu == ""  # juotu, kun hyvästit on sanottu
	for ch: Node3D in [_v.tiina, _v.jussi]:
		if kahvit and not ch.has_grip("_r"):
			Ote.hold(ch, "_r", _muki(), 0.036, Vector3.ZERO, {"pysty": 1.0})
		elif not kahvit and ch.has_grip("_r"):
			var m := Ote.release(ch, "_r")
			if m != null:
				m.queue_free()
			ch.clear_ik()


## Muki rinnan edessä: kyynärpää koukussa kyljen vieressä, höyryävä kahvi leuan alla.
func _mukikadet() -> void:
	for ch: Node3D in [_v.tiina, _v.jussi]:
		if not ch.has_grip("_r"):
			continue
		var olka: Vector3 = ch.bone_position("upperarm_r")
		var l: float = olka.distance_to(ch.bone_position("lowerarm_r"))
		var kasi := olka + Vector3(-0.07, -0.20, -0.29) * l / 0.28
		ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", kasi, olka + Vector3(0.12, -0.5, 0.05))


func _nayta(on: bool) -> void:
	if _v.is_empty() or not is_instance_valid(_v.root):
		return
	(_v.root as Node3D).visible = on
	(_v.body as StaticBody3D).collision_layer = _v.layer if on else 0


# --- Logiikka ------------------------------------------------------------------------------------------------

func tick_kajaani(_e: bool) -> void:
	var k: Node3D = game.kajaani
	if k == null or not k.built:
		return
	if not _v.is_empty() and not is_instance_valid(_v.root):
		_v = {}
	var on := paikalla()
	if on and _v.is_empty():
		_rakenna()
	if _v.is_empty():
		return
	var w: Node3D = k.walker
	var wp: Vector3 = k.mopo.global_position if k.riding else w.global_position
	var nakyy := on and (_v.root as Node3D).global_position.distance_to(wp) < NAKYY_R
	if not nakyy and _loppu in ["juna", "nousu", "kyydissa"]:
		_keskeyta()  # pelaaja lähti kesken lopun
	_nayta(nakyy)
	if not nakyy:
		return
	var dt := game.get_process_delta_time()
	if _loppu != "":
		_tick_loppu(k, dt)
		return
	_mukikadet()
	var jussi: Node3D = _v.jussi
	var to := wp - jussi.global_position
	to.y = 0.0
	if to.length() < 8.0:
		jussi.global_rotation.y = lerp_angle(jussi.global_rotation.y, B.yaw_to(to), 0.05)
	if game._talk_box.is_open() or k.riding or game._hint.text != "":
		return
	if to.length() < PUHE_R:
		game._talk_hint("hyvastit", jussi, true)


## Joka ruudussa, myös Kajaanin ulkopuolella (main.gd _process). Hyvästit on sanottu, mutta loppukohtaus jäi kesken (pelaaja nousi
## junaan tai meni sisään, päivä vaihtui tai peli ladattiin): legenda annetaan silti kerran, eikä loppu jatku
## seuraavana sunnuntaina.
func vahti() -> void:
	if loppu_day < 0 or game.cutscene.busy or game.state in ["cutscene", "minigame"]:
		return
	var tanaan: bool = loppu_day == game.day
	if not valmis and (not tanaan or _loppu == "" or game.state != "in_kajaani"):
		_keskeyta()
	elif _loppu != "" and not tanaan:
		_loppu = ""


func _keskeyta() -> void:
	if not valmis:
		_loppui()
	_loppu = "ohi" if loppu_day == game.day else ""
	_loppu_t = 99.0
	if _v.is_empty() or not is_instance_valid(_v.root):
		return
	if _nousu != null:
		_nousu.lopeta()
		_nousu = null
	for n: Variant in [_v.tiina, _v.laukku]:
		if is_instance_valid(n):  # junan mukana lähtenyt on jo vapautettu
			(n as Node3D).visible = false
	(_v.jussi as Node3D).clear_ik()
	(_v.kupla as Label3D).text = ""


## Laiturin pinnan korkeus maailman pisteessä (kajaani.gd platform_seg: laatan keskiviivan päät).
static func _pinta(k: Node3D, gp: Vector3) -> float:
	var a: Vector3 = k.platform_seg[0]
	var b: Vector3 = k.platform_seg[1]
	var q: Vector3 = k.to_local(gp)
	var ab := Vector2(b.x - a.x, b.z - a.z)
	var f := clampf(Vector2(q.x - a.x, q.z - a.z).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
	return (k.to_global(Vector3(q.x, lerpf(a.y, b.y, f), q.z)) as Vector3).y


## Loppukohtaus: juna pysähtyy ovi parin kohdalla, Tiina nousee kyytiin ja Jussi nostaa laukun perässä (junaan_nousu.gd), ovi
## sulkeutuu, juna lähtee, ja he vilkuttavat toisilleen.
func _tick_loppu(k: Node3D, dt: float) -> void:
	_loppu_t += dt
	var jussi: Node3D = _v.jussi
	var kupla: Label3D = _v.kupla
	match _loppu:
		"juna":
			# Tiina ja Jussi kääntyvät toisiinsa ja odottavat junaa.
			# Hahmon kasvot ovat -Z: Tiina (x < 0) katsoo +X:ään kulmalla -90°, Jussi (x > 0) -X:ään kulmalla +90°.
			var tiina: Node3D = _v.tiina
			tiina.rotation.y = lerp_angle(tiina.rotation.y, -PI * 0.5, 1.0 - exp(-3.0 * dt))
			jussi.rotation.y = lerp_angle(jussi.rotation.y, PI * 0.5, 1.0 - exp(-3.0 * dt))
			if k.train == null or _loppu_t > 90.0:  # juna ei tullut (lähestyminen kestää noin 30 s)
				_keskeyta()
				return
			if not k.train.calling():
				k.train.call_station(k.station_t, true)
			k.train.kohdista_ovi(_ovipaikka())
			if k.train.at_station() and _loppu_t > 3.0:
				if game.clock_min < LAHTO:  # jutellen odotettu aika: juna lähtee 20.35 kuten luvattiin (V-754)
					game._advance_clock(LAHTO - game.clock_min)
				var o: Dictionary = k.train.lahin_ovi(_ovipaikka())
				_loppu = "nousu"
				_loppu_t = 0.0
				_v.layer = 0  # parin ja laukun törmäyslaatikot pois: he lähtevät liikkeelle
				var ovi: Node3D = VaununOvi.tee(o.vaunu, o.pituus, o.s, o.d)
				_nousu = Nousu.new(ovi, tiina, jussi, _v.laukku, func(p: Vector3) -> float: return _pinta(k, p))
		"nousu":
			k.train.odota(LAHTOON)
			_nousu.tick(dt)
			if _nousu.valmis:
				k.train.lahde(LAHTOON)
				_loppu = "kyydissa"
				_loppu_t = 0.0
		"kyydissa":
			_vilkutus += dt
			var lahti: bool = not k.train.at_station()
			if is_instance_valid(_v.tiina):
				_nousu.vilkuta_ikkunasta(dt)
				# Jussin katse ja vartalo kääntyvät Tiinan mukana.
				var v: Vector3 = (_v.tiina as Node3D).global_position - jussi.global_position
				jussi.global_rotation.y = lerp_angle(jussi.global_rotation.y, B.yaw_to(Vector3(v.x, 0, v.z)), 1.0 - exp(-4.0 * dt))
			if lahti and not _lahti:
				_lahti = true
				_loppu_t = 0.0
				game._show_message(LOPPU, 6.0)
			var laskee := smoothstep(8.5, 9.3, _loppu_t) if _lahti else 0.0
			Vilkutus.aseta(jussi, "_r", _vilkutus, smoothstep(0.6, 1.4, _vilkutus) * (1.0 - laskee))
			if _lahti and _loppu_t > 9.4:
				_loppu = "ohi"
				_loppu_t = 0.0
				_nousu = null
				Vilkutus.pois(jussi, "_r")
				jussi.play("Idle", 0.4)
				kupla.text = JUSSI_PERAAN
				_loppui()
		"ohi":
			if _loppu_t > 5.0:
				kupla.text = ""


## Kohta laiturilla, jonka eteen vaunun ovi pysähtyy: Tiinan puolella, laukun ja hänen välissään.
func _ovipaikka() -> Vector3:
	return (_v.root as Node3D).to_global(Vector3(-0.8, 0, 2.5))


## Legenda: maine kerran, legendaarinen hetki kokoelmaan. Ei rahaa.
func _loppui() -> void:
	valmis = true
	var eka: bool = game.tilat.first("hyvastit_loppu", 0.4)
	game.tilat.add("moraali", 0.15)
	if eka:
		game.maine = clampf(game.maine + MAINE, 0.0, 100.0)
	game._ending(LEGENDA)
	if eka:
		game._queue_message("Kajaanista lähdettiin tuona aikana paljon, eikä kaikki palanneet. Tiina lupasi soittaa. Maine +%d." % int(MAINE), 5.0)


# --- Puhe ----------------------------------------------------------------------------------------------------

func hello(who: String) -> String:
	if who != "hyvastit":
		return ""
	var eka := not tavattu
	tavattu = true
	game.tilat.first("hyvastit_tavattu", 0.0)
	if not _v.is_empty():
		(_v.kupla as Label3D).text = ""
		(_v.jussi as Node3D).play("Idle_Talking", 0.3)
	if eka:
		return HELLO_EKA
	if pyynto_day == game.day and reppu_annettu_day != game.day:
		return HELLO_REPPU
	return HELLO.pick_random()


func options(who: String, o: Array) -> void:
	if who == "asemanbaari" and paikalla() and _loppu == "" and kahvi_pyynto_day == game.day and kahvi_day != game.day:
		o.append(game._opt("hyv_kahvit_osta", "Kaksi kahvia mukaan laiturille (%s mk)" % game._eur(KAHVI_HINTA), game.money >= KAHVI_HINTA, "rahat ei riitä", true))
	if who != "hyvastit":
		return
	var d: int = game.day
	if pyynto_day != d:
		o.append(game._opt("hyv_mukana", "Onko kaikki mukana?", true, "", true))
	elif reppu_annettu_day != d:
		o.append(game._opt("hyv_reppu", "Anna reppu Tiinalle", reppu_day == d, "Reppu on vielä Asemanbaarissa tuolin selässä", reppu_day == d))
	if kahvi_annettu_day != d:
		if kahvi_day == d:
			o.append(game._opt("hyv_kahvi_anna", "Anna kahvit", true, "", true))
		elif kahvi_pyynto_day != d:
			o.append(game._opt("hyv_kahvi", "Haenko teille kahvit?"))
	if reppu_annettu_day == d:
		for id: String in SANAT:
			o.append(game._opt(id, SANAT[id][0], true, "", true))
	o.append(game._opt("hyv_juttu", "Mitä Oulussa?"))


func choose(id: String) -> bool:
	if not id.begins_with("hyv_"):
		return false
	var d: int = game.day
	match id:
		"hyv_mukana":
			pyynto_day = d
			game.tilat.first("hyvastit_reppu", 0.0)
			game._talk_box.reply(PYYNTO, game._talk_options(), "Hae reppu Asemanbaarista (ovi aseman seinässä laiturin puolella). Juna lähtee 20.35.")
		"hyv_reppu":
			reppu_annettu_day = d
			Sfx.play("cloth", -4.0)
			_nayta_tavarat()
			game._talk_box.reply(REPPU_KIITOS, game._talk_options(), "")
		"hyv_kahvi":
			kahvi_pyynto_day = d
			game._talk_box.reply(KAHVI_PYYNTO, game._talk_options(), "Kaksi kahvia Asemanbaarin tiskiltä, %s mk." % game._eur(KAHVI_HINTA))
		"hyv_kahvit_osta":
			game.money -= KAHVI_HINTA
			kahvi_day = d
			Sfx.play("coin", -6.0)
			game._talk_box.reply("Myyjä täyttää kaksi pahvimukia, toiseen maitoa, ja painaa kannet kiinni. \"Vie äkkiä, ennen ku jäähtyy.\"", game._talk_options(),
				"Kaksi kahvia, −%s mk." % game._eur(KAHVI_HINTA))
		"hyv_kahvi_anna":
			kahvi_annettu_day = d
			game.tilat.add("moraali", 0.05)
			Sfx.nappi("poiminta")
			_nayta_tavarat()
			game._talk_box.reply(KAHVI_KIITOS, game._talk_options(), "")
		"hyv_juttu":
			game._talk_box.reply(_seuraava(), game._talk_options(), "")
		_:
			if SANAT.has(id):
				game._talk_box.close()
				_hyvastit(id)
	return true


## Hyvästit sanottu: vastaus viestinä, juna kutsutaan laiturille ja loppukohtaus alkaa (_tick_loppu).
func _hyvastit(id: String) -> void:
	loppu_day = game.day
	_loppu = "juna"
	_loppu_t = 0.0
	_vilkutus = 0.0
	_lahti = false
	_nayta_tavarat()
	game._show_message(SANAT[id][1], 5.5)
	var k: Node3D = game.kajaani
	if k != null and k.train != null:
		k.train.random = false
		k.train.call_station(k.station_t, true)
		if not _v.is_empty():
			k.train.kohdista_ovi(_ovipaikka())


func _seuraava() -> String:
	if _deck.is_empty():
		_deck = range(LINES.size())
		_deck.shuffle()
		if _deck.size() > 1 and _deck[0] == _last:
			_deck.append(_deck.pop_front())
	_last = _deck.pop_front()
	return LINES[_last]


## Asemanbaari (main.gd _enter_kbaari ja _on_kbaari_acted): sisään tultaessa Tiinan reppu roikkuu tuolin selässä, ja E ottaa
## sen mukaan. Ennen kuin Tiina on huomannut sen puuttuvan, reppu on vain jonkun unohtama. Kahvit: options "asemanbaari".
func kajaani_acted(kind: String) -> bool:
	match kind:
		"asemanbaari_sisaan":
			_reppu_baarissa()
		"asemanbaari_reppu":
			if not paikalla() or _loppu != "" or reppu_day == game.day:
				_reppu_baarissa()  # juna ehti lähteä, kun pelaaja oli baarissa
				game._show_message("Juna ehti lähteä. Myyjä vie repun tiskin taakse ja soittaa Tiinalle.", 4.0)
			elif pyynto_day != game.day:
				game._show_message("Punainen koulureppu tuolin selässä. Joku on unohtanut sen.", 3.5)
			else:
				reppu_day = game.day
				Sfx.nappi("poiminta")
				_reppu_baarissa()
				game.kbaari_int.bartender_say("Tuo on siinä roikkunu jo tunnin. Kerkeekö se vielä junaan?")
				game._show_message("Tiinan reppu mukaan. Tiina odottaa laiturilla.", 4.0)
			return true
	return false


## Reppu näkyviin tuolin selkään tai pois tilan mukaan, ja sen E-kohta baariin.
func _reppu_baarissa() -> void:
	var b: Node3D = game.kbaari_int
	var on: bool = paikalla() and _loppu == "" and reppu_day != game.day and reppu_annettu_day != game.day
	if on and not is_instance_valid(_tuolireppu):
		_tuolireppu = _reppu_tuolille(b.reppu_tuoli)
	if is_instance_valid(_tuolireppu):
		_tuolireppu.visible = on
	if on:
		b.spots["reppu"] = [b.reppu_tuoli.position + Vector3(0, 0, 0.75), "[E] Ota Tiinan reppu" if pyynto_day == game.day else "[E] Punainen reppu tuolin selässä"]
	else:
		b.spots.erase("reppu")


## Reppu roikkuu olkaimistaan pinnaselkäisen tuolin (ravintola.gd tuoli, laji 0) selkänojassa. Tuolin juuressa -Z on istujan
## etupuoli: yläpuu on kohdassa y 0,88, z 0,267 ja pinnat x = ±0,035 ja ±0,105. Olkain kulkee repun yläosasta yläpuun yli, sen
## etupuolta alas ja pinnojen välistä takaisin repun pohjaan.
static func _reppu_tuolille(tuoli: Node3D) -> Node3D:
	var n := Node3D.new()
	n.name = "Tuolireppu"
	tuoli.add_child(n)
	var r := reppu(n)
	r.position = Vector3(0, 0.40, 0.385)
	r.rotation.y = PI  # selkäpuoli (+Z) tuoliin päin
	var u := Muoto.new()
	for x: float in [-0.07, 0.07]:
		var c := Curve3D.new()  # pehmeä polku: pisteet (y, z)
		var pts := [Vector2(0.845, 0.318), Vector2(0.905, 0.296), Vector2(0.930, 0.268), Vector2(0.905, 0.238), Vector2(0.80, 0.215), Vector2(0.66, 0.192),
			Vector2(0.55, 0.176), Vector2(0.495, 0.195), Vector2(0.462, 0.245), Vector2(0.445, 0.302)]
		for i in pts.size():
			var t: Vector2 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]) / 6.0
			c.add_point(Vector3(x, pts[i].x, pts[i].y), Vector3(0, -t.x, -t.y), Vector3(0, t.x, t.y))
		var renkaat := []
		var pit := c.get_baked_length()
		for i in 33:
			var s := pit * i / 32.0
			var p := c.sample_baked(s, true)
			var d := (c.sample_baked(minf(s + 0.004, pit), true) - c.sample_baked(maxf(s - 0.004, 0.0), true)).normalized()
			var ylos := Vector3(0, -d.z, d.y) * 0.004  # nauhan paksuus
			var lev := Vector3(lerpf(0.022, 0.012, smoothstep(0.6, 0.8, s / pit)), 0, 0)  # pehmuste ylhäällä, kapea hihna alhaalla
			renkaat.append(PackedVector3Array([p - lev - ylos, p + lev - ylos, p + lev + ylos, p - lev + ylos]))
		u.loft(renkaat, B.mat(Color(0.10, 0.10, 0.12)), true, 40.0)
	u.solmu(n, "Olkaimet")
	return n


func tavarat() -> Array:
	var d: int = game.day
	var t: Array = []
	if reppu_day == d and reppu_annettu_day != d:
		t.append(["reppu", "Tiinan reppu", "Punainen reppu Asemanbaarista: opiskelupaperit ja passikuvat. Tiina odottaa laiturilla."])
	if kahvi_day == d and kahvi_annettu_day != d:
		t.append(["kahvi", "Kaksi kahvia", "Pahvimukit Asemanbaarista Tiinalle ja Jussille."])
	return t


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("rikos_hyvastit", "tila", {"tavattu": 1 if tavattu else 0, "valmis": 1 if valmis else 0, "pyynto_day": pyynto_day,
		"reppu_day": reppu_day, "reppu_annettu_day": reppu_annettu_day, "kahvi_pyynto_day": kahvi_pyynto_day,
		"kahvi_day": kahvi_day, "kahvi_annettu_day": kahvi_annettu_day, "loppu_day": loppu_day})


func load_from(cfg: ConfigFile) -> void:
	var d := _ints(cfg.get_value("rikos_hyvastit", "tila", {}))
	tavattu = d.get("tavattu", 0) == 1
	valmis = d.get("valmis", 0) == 1
	pyynto_day = d.get("pyynto_day", -1)
	reppu_day = d.get("reppu_day", -1)
	reppu_annettu_day = d.get("reppu_annettu_day", -1)
	kahvi_pyynto_day = d.get("kahvi_pyynto_day", -1)
	kahvi_day = d.get("kahvi_day", -1)
	kahvi_annettu_day = d.get("kahvi_annettu_day", -1)
	loppu_day = d.get("loppu_day", -1)
	_loppu = ""


# --- Testi: --scene=hyvastit ---------------------------------------------------------------------------------

var _vikoja := 0


func _vika(t: String) -> void:
	_vikoja += 1
	print("TESTI VIKA hyvastit: " + t)


func _tf(n: int) -> void:
	for i in n:
		await game.get_tree().process_frame


func _kuva(suffix: String) -> void:
	var path := "user://hyvastit%s.png" % suffix
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			path = a.substr(7).replace(".png", "%s.png" % suffix)
	await game.get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").kuva(game, path)
	print("HY kuva " + path)


func _lahikuva(suffix: String, from: Vector3, at: Vector3, fov := 45.0) -> void:
	var prev: Camera3D = game.get_viewport().get_camera_3d()
	var cam := Camera3D.new()
	cam.far = 3000.0
	game.add_child(cam)
	cam.fov = fov
	cam.look_at_from_position(from, at)
	cam.make_current()
	await _tf(4)
	await _kuva(suffix)
	cam.queue_free()
	if prev != null:
		prev.make_current()


## Kävelijä paikkaan (maailman kehys) katse kohti look_at.
func _siirra(at: Vector3, look_at: Vector3) -> void:
	var k: Node3D = game.kajaani
	var w: Node3D = k.walker
	var l: Vector3 = k.to_local(at)
	w.position = Vector3(l.x, maxf(k.h(l.x, l.z), l.y) + 0.3, l.z)
	var d := look_at - at
	d.y = 0.0
	w.rotation.y = B.yaw_to(d)
	w.velocity = Vector3.ZERO
	for i in 8:
		await game.get_tree().physics_frame
	await _tf(3)


func _valitse(id: String) -> void:
	var ok := false
	for o: Dictionary in game._talk_options():
		if o.id == id:
			ok = o.enabled
	if not ok:
		_vika("valinta %s ei ole tarjolla tai on estetty" % id)
	game._talk_choose(id)
	await _tf(6)


## Reppu ja kahvit Asemanbaarista: laiturin ovesta sisään, reppu tuolin selästä, kahvit tiskiltä ja laiturin ovesta ulos.
func _testi_baari(k: Node3D) -> void:
	var ovi: Vector3 = k.spots.asema_laituri[0]
	await _siirra(k.to_global(ovi), k.to_global(ovi) + Vector3(0, 0, 1))
	if k.spot != "asema_laituri":
		_vika("aseman laituriovella vihje on '%s'" % k.spot)
	game._testi_hud = true  # vihjeet ja viestit kuuluvat kuviin (--nohud piilottaisi ne)
	game._hud.visible = true
	await _tf(4)
	await _kuva("_06_aseman_ovi")
	game._on_kajaani_acted("asema_laituri")
	await _tf(12)
	if game.state != "in_kbaari" or game.kbaari_int.kind != "asemanbaari":
		_vika("Asemanbaariin ei päästy (tila %s)" % game.state)
		return
	var b: Node3D = game.kbaari_int
	if b.walker.position.x > 0.0:
		_vika("laiturin ovesta tullaan väärään päähän")
	if not is_instance_valid(_tuolireppu) or not _tuolireppu.is_visible_in_tree() or not b.spots.has("reppu"):
		_vika("Tiinan reppua ei ole tuolin selässä")
		return
	await _kuva("_06a_asemanbaari")
	await _lahikuva("_06b_reppu_tuolilla", b.to_global(Vector3(-3.1, 1.45, 3.7)), b.to_global(b.reppu_tuoli.position + Vector3(0, 0.62, 0.2)), 34.0)
	await _lahikuva("_06c_reppu_sivulta", b.to_global(b.reppu_tuoli.position + Vector3(1.25, 0.95, 0.15)), b.to_global(b.reppu_tuoli.position + Vector3(0, 0.66, 0.25)), 38.0)
	b.walker.position = b.spots.reppu[0] + Vector3(0.35, 0.05, 0.3)
	b.walker.rotation.y = B.yaw_to(Vector3(-0.35, 0, -1))
	await _tf(6)
	if b.spot != "reppu" or not game._hint.text.contains("Tiinan reppu"):
		_vika("repun kohdalla vihje on '%s'" % game._hint.text)
	await _kuva("_06d_ota_reppu")
	b.acted.emit("reppu")
	await _tf(4)
	if _tuolireppu.visible or b.spots.has("reppu"):
		_vika("reppu jäi tuolin selkään, vaikka se otettiin")
	await _kuva("_06e_reppu_mukana")
	b.walker.position = b.spots.tiski[0] + Vector3(0, 0.05, 0)
	await _tf(4)
	b.acted.emit("tiski")
	await _tf(8)
	await _kuva("_06f_tiski")
	await _valitse("hyv_kahvit_osta")
	for o: Dictionary in game._talk_options():
		if o.id == "hyv_kahvit_osta":
			_vika("kahvit voi ostaa kahdesti")
	await _kuva("_06g_kahvit")
	game._talk_box.close()
	await _tf(4)
	b.ulos = "laituri"
	b.exited.emit()
	await _tf(10)
	for i in 20:
		await game.get_tree().physics_frame
	var w: Vector3 = k.walker.position
	print("HY laiturin ovesta ulos: kävelijä %s, ovi %s, tila %s" % [w, ovi, game.state])
	if game.state != "in_kajaani" or Vector2(w.x - ovi.x, w.z - ovi.z).length() > 1.5 or absf(w.y - ovi.y) > 0.12:
		_vika("laiturin ovesta ulos tullaan väärään paikkaan")
	await _kuva("_06h_takaisin_laiturilla")
	# Portaita alas laiturille ja takaisin ylös: jalat pysyvät portaan pinnalla (ennen portailla ei ollut törmäystä).
	var alas: Vector3 = (k.spots.asema_laituri[0] - Vector3(k._station_center().x, 0, k._station_center().y)) * Vector3(1, 0, 1)
	alas = alas.normalized()
	for suunta: float in [1.0, -1.0]:
		var alku_y: float = w.y
		k.walker.rotation.y = B.yaw_to(k.global_transform.basis * alas * suunta)
		Input.action_press("forward")
		for i in 100:
			await game.get_tree().physics_frame
		Input.action_release("forward")
		w = k.walker.position
		print("HY portaat %s: y %.2f -> %.2f, %.1f m ovelta" % ["alas" if suunta > 0.0 else "ylös", alku_y, w.y, Vector2(w.x - ovi.x, w.z - ovi.z).length()])
		if (suunta > 0.0 and alku_y - w.y < 0.3) or (suunta < 0.0 and absf(w.y - ovi.y) > 0.12):
			_vika("aseman portaita ei pääse %s" % ("alas" if suunta > 0.0 else "ylös"))
	game._testi_hud = false


func testi(_arg: String) -> void:
	_vikoja = 0
	tavattu = false
	valmis = false
	for v in ["pyynto_day", "reppu_day", "reppu_annettu_day", "kahvi_pyynto_day", "kahvi_day", "kahvi_annettu_day", "loppu_day"]:
		set(v, -1)
	_loppu = ""
	game.endings.counts.erase(LEGENDA)
	game.tilat.firsts.erase("hyvastit_loppu")
	game.day = 7  # sunnuntai
	game.clock_min = 17.0 * 60.0
	game.money = 20.0
	game.maine = 10.0
	game._ensure_kajaani()
	var k: Node3D = game.kajaani
	k.ensure_built()
	game._enter_kajaani()
	game._msg.text = ""
	await _tf(10)
	var pk := paikka(k)
	if pk.is_empty():
		_vika("laituria ei löytynyt (kajaani.gd platform_seg)")
		return
	var spot: Vector3 = pk[0]
	var dl := Vector2(spot.x - k.platform_board.x, spot.z - k.platform_board.z).length()
	print("HY paikka %s, laiturista %.1f m, laiturin pinta %.2f / %.2f" % [spot.round(), dl, spot.y, k.platform_board.y])
	if dl < 9.0 + PUHE_R + 0.5:
		_vika("pari liian lähellä junaan nousun kohtaa (%.1f m): laiturin E peittää puheen" % dl)
	if absf(spot.y - k.platform_board.y) > 0.3:
		_vika("pari ei ole laiturin pinnalla (y %.2f vs %.2f)" % [spot.y, k.platform_board.y])
	# Aikaikkuna: sunnuntai klo 17 ei, klo 19 kyllä, maanantai klo 19 ei, sunnuntai klo 20.40 ei.
	print("HY su 17.00 paikalla %s" % paikalla())
	if paikalla():
		_vika("paikalla sunnuntaina klo 17")
	game.day = 8
	game.clock_min = 19.0 * 60.0
	print("HY ma 19.00 paikalla %s" % paikalla())
	if paikalla():
		_vika("paikalla maanantaina")
	game.day = 7
	game.clock_min = 20.0 * 60.0 + 40.0
	if paikalla():
		_vika("paikalla junan lähdön jälkeen")
	game.clock_min = 19.0 * 60.0
	if not paikalla():
		_vika("ei paikalla sunnuntaina klo 19")
	var sw: Vector3 = k.to_global(spot)
	var fwd: Vector3 = k.global_transform.basis * (-(pk[2] as Vector3))  # parin kasvot (asemalle päin)
	var alo: Vector3 = k.global_transform.basis * (pk[1] as Vector3)
	await _siirra(sw + fwd * 2.0, sw)
	await _tf(5)
	if _v.is_empty() or not (_v.root as Node3D).visible:
		_vika("paria ei näy laiturilla")
		return
	# Läpimenot: hahmot, laukku ja (tuotu) reppu.
	for n: Node3D in _v.reppu:
		n.visible = true
	var Asento: GDScript = load("res://tools/testit/asento.gd")
	var lapi := 0
	for ch: Node3D in [_v.tiina, _v.jussi]:
		lapi += Asento.solids(ch, _v.root, 2.0)
	print("HY läpimenot %d" % lapi)
	if lapi > 0:
		_vika("läpimenoja %d" % lapi)
	for n: Node3D in _v.reppu:
		n.visible = false
	await _lahikuva("_01_laituri", sw + fwd * 9.0 + alo * 6.0 + Vector3(0, 4.0, 0), sw + Vector3(0, 1.0, 0), 50.0)
	await _lahikuva("_02_pari", sw + fwd * 3.2 + alo * 0.6 + Vector3(0, 1.6, 0), sw + Vector3(-0.2, 1.0, 0) + alo * -0.3, 45.0)
	await _kuva("_03_pelikamera")
	# Puhe: pyyntö -> reppu baarista -> kahvit -> hyvästit.
	game._talk_open("hyvastit", _v.jussi)
	await _tf(8)
	await _kuva("_04_tervehdys")
	await _valitse("hyv_mukana")
	await _kuva("_05_reppu_unohtui")
	for o: Dictionary in game._talk_options():
		if o.id == "hyv_reppu" and o.enabled:
			_vika("repun voi antaa ennen kuin sitä on haettu")
		if SANAT.has(o.id):
			_vika("hyvästit tarjolla ennen reppua")
	await _valitse("hyv_kahvi")
	game._talk_box.close()
	await _tf(4)
	var m0: float = game.money
	await _testi_baari(k)
	print("HY baari: reppu %s, kahvit %s, rahaa %.2f -> %.2f, reppu repussa %s" % [reppu_day == game.day, kahvi_day == game.day, m0, game.money, tavarat().size()])
	if reppu_day != game.day or kahvi_day != game.day or absf(m0 - game.money - KAHVI_HINTA) > 0.01 or tavarat().size() != 2:
		_vika("reppu tai kahvit eivät tarttuneet baarista")
	await _siirra(sw + fwd * 2.0, sw)
	game._talk_open("hyvastit", _v.jussi)
	await _tf(6)
	await _valitse("hyv_reppu")
	await _valitse("hyv_kahvi_anna")
	await _valitse("hyv_juttu")
	await _kuva("_07_juttu")
	var n_sanat: int = game._talk_options().filter(func(o: Dictionary) -> bool: return SANAT.has(o.id) and o.enabled).size()
	print("HY hyvästivalintoja %d" % n_sanat)
	if n_sanat != 3:
		_vika("hyvästivalintoja %d, pitäisi olla 3" % n_sanat)
	await _lahikuva("_08_reppu_ja_kahvit", sw + fwd * 2.6 - alo * 0.9 + Vector3(0, 1.5, 0), sw + Vector3(0, 0.8, 0) - alo * 0.5, 40.0)
	var maine0: float = game.maine
	var juna_oli: bool = k.train.calling()
	print("HY juna laiturilla tai tulossa jo ennen hyvästejä: %s" % juna_oli)
	await _valitse("hyv_sano_soita")
	await _kuva("_09_sanat")
	# Juna laiturille, Tiina kyytiin, Jussi vilkuttaa.
	var t0 := Time.get_ticks_msec()
	RenderingServer.render_loop_enabled = false  # nopeammin: piirretään vain kuvattavat ruudut (ruutu.gd)
	var kuva_juna := false
	var kuva_kaanto := false
	var kuvatut := {}  # nousun vaihe -> kuvattu
	var kasi_max := -INF  # Jussin oikean käden korkeus päästä vilkuttaessa
	var kasi_x := Vector2(INF, -INF)
	var tiina_kyydissa := false
	while _loppu != "ohi" and Time.get_ticks_msec() - t0 < 240000:
		await _tf(1)
		if _loppu == "juna" and not kuva_kaanto and _loppu_t > 2.5:
			# Pari kääntyy toisiinsa: kummankin kasvot (-Z) osoittavat toista kohti (V-137).
			kuva_kaanto = true
			var ti: Node3D = _v.tiina
			var ju: Node3D = _v.jussi
			var dt_: float = (-ti.global_transform.basis.z).dot((ju.global_position - ti.global_position).normalized())
			var dj: float = (-ju.global_transform.basis.z).dot((ti.global_position - ju.global_position).normalized())
			print("HY kääntyminen: Tiina kohti Jussia %.2f, Jussi kohti Tiinaa %.2f" % [dt_, dj])
			if dt_ < 0.8 or dj < 0.8:
				_vika("Tiina ja Jussi eivät käänny toisiinsa")
			await _lahikuva("_09b_toisiinsa", sw + fwd * 2.6 + Vector3(0, 1.5, 0), sw + Vector3(0, 1.2, 0), 40.0)
		if _loppu == "nousu":
			if kuvatut.is_empty():
				var o: Node3D = _nousu.ovi
				var pl: Vector3 = _nousu.vaunu.to_local(_v.tiina.global_position)
				print("HY ovi: puoli %.0f, pää %.0f, Tiina vaunun kehyksessä %s, ovelle %.2f m" % [o.s, o.d, pl.snapped(Vector3.ONE * 0.01), absf(pl.z - o.oz)])
				# Laiturille kutsuttu juna pysähtyy ovi kohdalla; jos juna seisoi siinä jo, lähin ovi on enintään puolen ovivälin päässä.
				if absf(pl.z - o.oz) > (13.0 if juna_oli else 1.0):
					_vika("juna ei pysähtynyt ovi parin kohdalla (%.1f m)" % absf(pl.z - o.oz))
				if pl.y < 0.1 or pl.y > 0.9:
					_vika("laiturin korkeus kiskosta %.2f m" % pl.y)
			var ov: Vector3 = _nousu.vaunu.to_global(_nousu.ovi.edessa(1.7, 1.5))
			var ul: Vector3 = -fwd
			for q: Array in [["nousu", 1.2, "_09c_nousu"], ["veto", 0.9, "_09d_laukku"]]:
				if _nousu.vaihe == q[0] and _nousu._ajat[0] > q[1] and not kuvatut.has(q[0]):
					kuvatut[q[0]] = true
					await _lahikuva(q[2], ov - ul * 3.4 + alo * 2.0 + Vector3(0, 0.7, 0), ov + Vector3(0, -0.1, 0), 45.0)
			kuvatut["alku"] = true
		if _loppu == "kyydissa" and _vilkutus > 1.5 and _loppu_t < 8.0:
			var j: Node3D = _v.jussi
			var kr: Vector3 = j.bone_position("hand_r")
			kasi_max = maxf(kasi_max, kr.y - j.bone_position("upperarm_r").y)
			kasi_x = Vector2(minf(kasi_x.x, kr.x), maxf(kasi_x.y, kr.x))
			if _lahti and is_instance_valid(_v.tiina) and _v.tiina.is_visible_in_tree():
				var tl: Vector3 = _nousu.vaunu.to_local(_v.tiina.global_position)
				tiina_kyydissa = absf(tl.y - 1.2) < 0.05 and absf(tl.x) < 1.3  # eteisen lattialla, liikkuu junan mukana
		if _loppu == "kyydissa" and not kuva_juna and _lahti and _loppu_t > 1.2:
			kuva_juna = true
			var tp: Vector3 = _v.tiina.global_position + Vector3(0, 1.2, 0)
			var jp: Vector3 = _v.jussi.global_position
			await _lahikuva("_10_vilkutus", jp + (jp - tp).slide(Vector3.UP).normalized() * 2.6 + alo * 1.2 + Vector3(0, 1.9, 0), (jp + Vector3(0, 1.5, 0)).lerp(tp, 0.4), 50.0)
			await _lahikuva("_10b_jussi", jp + (tp - jp).slide(Vector3.UP).normalized() * 1.9 + Vector3(0, 1.6, 0), jp + Vector3(0, 1.35, 0), 45.0)
			await _kuva("_11_juna_pelikamera")
	RenderingServer.render_loop_enabled = true
	print("HY vilkutus: käsi olkapäästä %.2f m, heilahdus %.2f m, Tiina kyydissä %s" % [kasi_max, kasi_x.y - kasi_x.x, tiina_kyydissa])
	if kasi_max < 0.15 or kasi_x.y - kasi_x.x < 0.08:
		_vika("Jussi ei vilkuta (V-121 b)")
	if not tiina_kyydissa:
		_vika("Tiina ei ole lähtevän vaunun eteisessä (V-121 a)")
	for q: String in ["nousu", "veto"]:
		if not kuvatut.has(q):
			_vika("nousun vaihe %s puuttui (V-121 a)" % q)
	print("HY loppu %s (%.0f s), maine %.1f -> %.1f, legenda %s, tehtävä %s" % [_loppu, (Time.get_ticks_msec() - t0) / 1000.0,
		maine0, game.maine, game.endings.counts.get(LEGENDA, 0), "hyvastit_loppu" in game.tilat.firsts])
	if _loppu != "ohi":
		_vika("loppukohtaus jäi kesken (%s)" % _loppu)
	if not kuva_juna:
		_vika("juna ei lähtenyt Tiina kyydissä")
	if absf(game.maine - maine0 - MAINE) > 0.01:
		_vika("maine ei noussut %d" % int(MAINE))
	if int(game.endings.counts.get(LEGENDA, 0)) != 1:
		_vika("legendaarinen hetki ei kirjautunut")
	await _tf(10)
	await _kuva("_12_jussi_jaa")
	# Kerran: seuraavana sunnuntaina paria ei enää ole.
	game.day = 14
	if paikalla():
		_vika("pari palasi laiturille legendan jälkeen")
	# Tallennus.
	var cfg := ConfigFile.new()
	save_to(cfg)
	valmis = false
	load_from(cfg)
	if not valmis or not tavattu:
		_vika("tallennus ei säilynyt")
	# Kesken jäänyt loppu (V-137): hyvästit sanottu, päivä vaihtuu ennen junaa -> legenda silti, ei haamua ensi sunnuntaina.
	valmis = false
	game.endings.counts.erase(LEGENDA)
	game.day = 7
	loppu_day = 7
	_loppu = "juna"
	game.day = 8
	await _tf(3)
	print("HY kesken jäänyt loppu: valmis %s, _loppu '%s', legenda %s" % [valmis, _loppu, game.endings.counts.get(LEGENDA, 0)])
	if not valmis or _loppu != "" or int(game.endings.counts.get(LEGENDA, 0)) != 1:
		_vika("kesken jäänyt loppu ei päättynyt päivän vaihtuessa")
	game.day = 14
	game.clock_min = 19.0 * 60.0
	if paikalla():
		_vika("pari palasi laiturille kesken jääneen lopun jälkeen")
	game.day = 7
	print("HY valmis, vikoja %d" % _vikoja)
