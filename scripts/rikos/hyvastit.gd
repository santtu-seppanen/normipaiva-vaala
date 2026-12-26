extends "res://scripts/rikos/osa.gd"
## Asemalaiturin hyvästit (#56, muuttotappio): sunnuntai-iltana klo 18.30 alkaen Kajaanin asemalaiturilla Tiina odottaa
## Oulun junaa (Vaalan kautta, lähtee 20.35: main.gd JUNAT["vaala"]), ja Jussi saattaa. Tiina lähtee Ouluun
## opiskelemaan; Kajaanista muutettiin 90-luvulla etenkin Ouluun ja Helsinkiin (lukuja ei esitetä).
## Hiljainen tarina ilman vitsejä: "Onko kaikki mukana?" -> reppu jäi Asemanbaariin (aseman ovi, kohde "asema"), pelaaja
## hakee sen. Kahvit voi hakea samasta baarista (KAHVI_HINTA, vapaaehtoinen). Kun reppu on tuotu, kolme tapaa sanoa
## hyvästit; kaikki päättyvät samoin: juna tulee laiturille, Tiina nousee kyytiin, Jussi vilkuttaa, ja he lupaavat
## soittaa. Legendaarinen hetki "Asemalaiturin hyvästit" (endings.gd), maine +2 kerran, ei rahaa. Sen jälkeen pari ei
## enää tule laiturille. Osa käyttää rikos-osien rajapintaa kuten pilluralli (osa.gd).
## Kehys: juuri laiturin pinnalla, -Z = parin kasvot asemarakennukselle päin (laiturille tulija), +X = laiturin suunta.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Helena := preload("res://scripts/rikos/helena.gd")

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
const REPPU_KIITOS := "Tiina ottaa repun kahdella kädellä ja painaa sen rintaa vasten.\nTiina: \"Kiitos. Ilman tätä mä olisin seissyt huomenna toimiston ovella tyhjin käsin.\""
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
var _v: Dictionary = {}  # juuri, Tiina, Jussi, laukku, reppu, mukit, kupla
const NOUSU_MAX := 4.2  # m: pisin kävely junalle, jos vaunun kylkeä ei tule vastaan
var _nousu_m := 0.0
var _loppu := ""  # "" / "juna" (odotetaan junaa) / "kyydissa" (Tiina noussut) / "ohi"
var _loppu_t := 0.0
var _vilkutus := 0.0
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
	# Matkalaukku Tiinan vasemmalla (-X), kahva ylhäällä; reppu odottaa baarissa (näkyy laukun vieressä tuonnin jälkeen).
	var lk: Node3D = Helena.matkalaukku(root)
	lk.position = Vector3(-1.15, 0, 0.1)
	lk.rotation.y = deg_to_rad(12.0)
	var rp := reppu(root)
	rp.position = Vector3(-1.2, 0, -0.38)
	rp.rotation.y = deg_to_rad(-20.0)
	rp.visible = false
	var mukit: Array = []
	for ch: Node3D in [tiina, jussi]:
		var m := _muki()
		ch.attach("hand_r", m, Vector3(0.0, -0.08, 0.04))
		m.visible = false
		mukit.append(m)
	var body := StaticBody3D.new()
	root.add_child(body)
	body.add_child(B.box_shape(Vector3(1.6, 1.8, 0.45), Vector3(0, 0.9, 0)))
	body.add_child(B.box_shape(Vector3(Helena.LAUKKU.x, Helena.LAUKKU.y + Helena.LAUKKU_PYORA, Helena.LAUKKU.z),
		lk.position + Vector3(0, (Helena.LAUKKU.y + Helena.LAUKKU_PYORA) / 2.0, 0)))
	var kupla := B.bubble(jussi, Vector3(0, 2.15, 0))
	_v = {"root": root, "tiina": tiina, "jussi": jussi, "laukku": lk, "reppu": rp, "mukit": mukit, "body": body,
		"layer": body.collision_layer, "kupla": kupla}
	_nayta_tavarat()


## Punainen 90-luvun koulureppu: pohja, pyöristetty kansi ja solki, etutasku vetoketjuineen, olkahihnat selkäpuolella
## (+Z) ja kantolenkki. Sävytys: vaaleampi kansi, tummempi pohja. Juuri maassa, +Z = selkäpuoli.
static func reppu(parent: Node3D) -> Node3D:
	var r := Node3D.new()
	r.name = "Reppu"
	parent.add_child(r)
	var red := Color(0.72, 0.13, 0.12)
	B.mesh(r, B.boxm(Vector3(0.32, 0.04, 0.17)), Vector3(0, 0.02, 0), red.darkened(0.45))  # pohja
	B.mesh(r, B.boxm(Vector3(0.32, 0.36, 0.17)), Vector3(0, 0.22, 0), red)
	B.mesh(r, B.cyl(0.085, 0.085, 0.32, 12), Vector3(0, 0.4, 0), red.lightened(0.12), Vector3(0, 0, 90))  # pyöreä kansi
	B.mesh(r, B.boxm(Vector3(0.3, 0.17, 0.02)), Vector3(0, 0.36, -0.095), red.lightened(0.1), Vector3(-8, 0, 0))  # kansiläppä
	B.mesh(r, B.boxm(Vector3(0.05, 0.04, 0.02)), Vector3(0, 0.28, -0.106), Color(0.12, 0.12, 0.12))  # solki
	B.mesh(r, B.boxm(Vector3(0.24, 0.16, 0.06)), Vector3(0, 0.13, -0.11), red.darkened(0.12))  # etutasku
	B.mesh(r, B.boxm(Vector3(0.22, 0.012, 0.012)), Vector3(0, 0.205, -0.142), Color(0.1, 0.1, 0.1))  # vetoketju
	B.mesh(r, B.boxm(Vector3(0.02, 0.03, 0.01)), Vector3(0.09, 0.19, -0.145), Color(0.75, 0.75, 0.72))  # vetimen kieli
	for sx: float in [-0.08, 0.08]:
		B.mesh(r, B.boxm(Vector3(0.045, 0.36, 0.015)), Vector3(sx, 0.23, 0.093), Color(0.12, 0.12, 0.14))  # olkahihnat
	B.mesh(r, B.cyl(0.012, 0.012, 0.08, 6), Vector3(0, 0.49, 0.03), Color(0.12, 0.12, 0.14), Vector3(0, 0, 90))  # kantolenkki
	return r


## Pahvimuki: valkoinen, ruskea raita ja muovikansi.
static func _muki() -> Node3D:
	var m := Node3D.new()
	B.mesh(m, B.cyl(0.04, 0.032, 0.1, 10), Vector3(0, 0.0, 0), Color(0.96, 0.95, 0.92))
	B.mesh(m, B.cyl(0.039, 0.037, 0.025, 10), Vector3(0, 0.01, 0), Color(0.55, 0.33, 0.18))
	B.mesh(m, B.cyl(0.043, 0.043, 0.012, 10), Vector3(0, 0.056, 0), Color(0.85, 0.85, 0.82))
	return m


func _nayta_tavarat() -> void:
	if _v.is_empty():
		return
	(_v.reppu as Node3D).visible = reppu_annettu_day == game.day
	for m: Node3D in _v.mukit:
		m.visible = kahvi_annettu_day == game.day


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
	for n in [_v.tiina, _v.laukku, _v.reppu]:
		(n as Node3D).visible = false
	(_v.jussi as Node3D).clear_ik()
	(_v.kupla as Label3D).text = ""


## Loppukohtaus: juna laiturille, Tiina kyytiin (piiloon, kun juna on pysähtynyt), Jussi vilkuttaa junan perään.
func _tick_loppu(k: Node3D, dt: float) -> void:
	_loppu_t += dt
	var tiina: Node3D = _v.tiina
	var jussi: Node3D = _v.jussi
	var kupla: Label3D = _v.kupla
	match _loppu:
		"juna":
			# Tiina ja Jussi kääntyvät toisiinsa ja odottavat junaa.
			# Hahmon kasvot ovat -Z: Tiina (x < 0) katsoo +X:ään kulmalla -90°, Jussi (x > 0) -X:ään kulmalla +90°.
			tiina.rotation.y = lerp_angle(tiina.rotation.y, -PI * 0.5, 0.05)
			jussi.rotation.y = lerp_angle(jussi.rotation.y, PI * 0.5, 0.05)
			var juna_ok: bool = k.train != null and k.train.at_station()
			if (juna_ok and _loppu_t > 3.0) or _loppu_t > 70.0:  # takaraja selvästi junan lähestymisaikaa (n. 30 s) pidempi
				if game.clock_min < LAHTO:  # jutellen odotettu aika: juna lähtee 20.35 kuten luvattiin (V-754)
					game._advance_clock(LAHTO - game.clock_min)
				_loppu = "nousu"
				_loppu_t = 0.0
				_nousu_m = 0.0
				tiina.play("Walk", 0.25)
		"nousu":
			# Tiina kävelee laukkuineen junalle (+Z = raiteelle) ja katoaa vasta vaunun kyljessä (V-121: katosi paikaltaan).
			tiina.rotation.y = lerp_angle(tiina.rotation.y, PI, 0.15)
			jussi.rotation.y = lerp_angle(jussi.rotation.y, PI, 0.06)  # Jussi kääntyy katsomaan perään
			var askel := 1.25 * dt
			var edessa := false
			if _nousu_m > 0.6:
				var a0: Vector3 = tiina.global_position + Vector3(0, 1.0, 0)
				var q := PhysicsRayQueryParameters3D.create(a0, a0 + (_v.root as Node3D).global_transform.basis * Vector3(0, 0, 0.5))
				edessa = not k.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
			if edessa or _nousu_m > NOUSU_MAX:
				_loppu = "kyydissa"
				_loppu_t = 0.0
				tiina.visible = false
				(_v.laukku as Node3D).visible = false
				(_v.reppu as Node3D).visible = false
				jussi.rotation.y = PI  # kasvot junaan (+Z = raiteelle)
				game._show_message(LOPPU, 6.0)
			else:
				_nousu_m += askel
				for n in [tiina, _v.laukku, _v.reppu]:
					(n as Node3D).position.z += askel
		"kyydissa":
			_vilkutus += dt
			_vilkuta(jussi, _vilkutus)
			var lahti: bool = k.train == null or not k.train.at_station()
			if lahti and _loppu_t > 8.0:
				_loppu = "ohi"
				_loppu_t = 0.0
				jussi.clear_ik()
				jussi.play("Idle", 0.4)
				kupla.text = JUSSI_PERAAN
				_loppui()
		"ohi":
			if _loppu_t > 5.0:
				kupla.text = ""


## Vilkutus: vapaa vasen käsi pään sivulle ja edestakaisin (oikeassa kädessä on kahvimuki, V-121 b; IK hahmon omassa
## kehyksessä, -Z = eteen).
func _vilkuta(ch: Node3D, t: float) -> void:
	var sh: Vector3 = ch.bone_position("upperarm_l")
	var side := Vector3(signf(sh.x), 0, 0)
	var tgt := sh + Vector3(0, 0.5, 0) + side * (0.2 + sin(t * 7.0) * 0.12) + Vector3(0, 0, -0.12)
	var pole := sh + side * 0.5 + Vector3(0, -0.3, 0.2)
	ch.set_ik("arm_l", "upperarm_l", "lowerarm_l", "hand_l", tgt, pole)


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
	if who != "hyvastit":
		return
	var d: int = game.day
	if pyynto_day != d:
		o.append(game._opt("hyv_mukana", "Onko kaikki mukana?", true, "", true))
	elif reppu_annettu_day != d:
		o.append(game._opt("hyv_reppu", "Anna reppu Tiinalle", reppu_day == d, "Reppu on vielä Asemanbaarissa (aseman ovi)", reppu_day == d))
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
			game._talk_box.reply(PYYNTO, game._talk_options(), "Hae reppu Asemanbaarista (aseman ovi). Juna lähtee 20.35.")
		"hyv_reppu":
			reppu_annettu_day = d
			Sfx.play("cloth", -4.0)
			_nayta_tavarat()
			game._talk_box.reply(REPPU_KIITOS, game._talk_options(), "")
		"hyv_kahvi":
			kahvi_pyynto_day = d
			game._talk_box.reply(KAHVI_PYYNTO, game._talk_options(), "Kaksi kahvia Asemanbaarista, %s mk." % game._eur(KAHVI_HINTA))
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
	game._show_message(SANAT[id][1], 5.5)
	var k: Node3D = game.kajaani
	if k != null and k.train != null:
		k.train.random = false
		k.train.call_station(k.station_t, true)


func _seuraava() -> String:
	if _deck.is_empty():
		_deck = range(LINES.size())
		_deck.shuffle()
		if _deck.size() > 1 and _deck[0] == _last:
			_deck.append(_deck.pop_front())
	_last = _deck.pop_front()
	return LINES[_last]


## Aseman ovi (kajaani.gd kohde "asema"): reppu baarista ja tilatut kahvit. false = ei asiaa, pelin oma aseman teksti.
func kajaani_acted(kind: String) -> bool:
	if kind != "asema" or not paikalla() or _loppu != "":
		return false
	var d: int = game.day
	var rivit: Array = []
	if pyynto_day == d and reppu_day != d:
		reppu_day = d
		Sfx.nappi("poiminta")
		rivit.append("Asemanbaarin myyjä nostaa tiskin takaa punaisen repun: \"Tämäkö? Se roikku tuolin selässä. Kerkeekö se vielä junaan?\" Reppu mukaan.")
	if kahvi_pyynto_day == d and kahvi_day != d:
		if game.money >= KAHVI_HINTA:
			game.money -= KAHVI_HINTA
			kahvi_day = d
			Sfx.play("coin", -6.0)
			rivit.append("Kaksi kahvia pahvimukeissa, toiseen maitoa. −%s mk." % game._eur(KAHVI_HINTA))
		else:
			rivit.append("Kahveihin ei riitä rahat (%s mk)." % game._eur(KAHVI_HINTA))
	if rivit.is_empty():
		return false
	game._show_message("\n".join(rivit), 5.0)
	return true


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
	(_v.reppu as Node3D).visible = true
	var Asento: GDScript = load("res://tools/testit/asento.gd")
	var lapi := 0
	for ch: Node3D in [_v.tiina, _v.jussi]:
		lapi += Asento.solids(ch, _v.root, 2.0)
	print("HY läpimenot %d" % lapi)
	if lapi > 0:
		_vika("läpimenoja %d" % lapi)
	(_v.reppu as Node3D).visible = false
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
	var asema_spot: Vector3 = k.spots.asema[0]
	var sc: Vector2 = k._station_center()
	var ulos := Vector3(asema_spot.x - sc.x, 0, asema_spot.z - sc.y).normalized()  # ovelta kadulle
	await _siirra(k.to_global(asema_spot + ulos * 2.0), k.to_global(asema_spot))
	game._on_kajaani_acted("asema")
	await _tf(4)
	await _kuva("_06_asemanbaari")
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
	await _valitse("hyv_sano_soita")
	await _kuva("_09_sanat")
	# Juna laiturille, Tiina kyytiin, Jussi vilkuttaa.
	var t0 := Time.get_ticks_msec()
	var kuva_juna := false
	var kuva_kaanto := false
	var kuva_nousu := false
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
		if _loppu == "nousu" and not kuva_nousu and _nousu_m > 0.9:
			kuva_nousu = true
			await _lahikuva("_09c_nousu", sw + alo * 4.0 - fwd * 0.8 + Vector3(0, 1.6, 0), sw + Vector3(0, 1.1, 0) - fwd * 1.2, 50.0)
		if _loppu == "kyydissa" and not kuva_juna and _vilkutus > 0.6:
			kuva_juna = true
			# V-121 (b): Jussi vilkuttaa vapaalla vasemmalla kädellä, mukikäsi (oikea) pysyy alhaalla.
			var ju2: Node3D = _v.jussi
			var hl: float = ju2.bone_position("hand_l").y
			var hr: float = ju2.bone_position("hand_r").y
			var pa: float = ju2.bone_position("Head").y
			var ur: float = ju2.bone_position("upperarm_r").y
			print("HY nousu: Tiina käveli %.2f m (enintään %.1f)" % [_nousu_m, NOUSU_MAX])
			if _nousu_m > NOUSU_MAX:
				_vika("Tiina ei päässyt vaunun kylkeen (V-121 a)")
			print("HY vilkutus: vasen käsi %.2f, pää %.2f, oikea käsi %.2f, oikea olka %.2f" % [hl, pa, hr, ur])
			if hl < pa - 0.1 or hr > ur:
				_vika("Jussi ei vilkuta vapaalla kädellä tai mukikäsi nousi (V-121 b)")
			await _lahikuva("_10_vilkutus", sw + alo * 4.0 - fwd * 0.8 + Vector3(0, 1.6, 0), sw + Vector3(0, 1.4, 0) - fwd * 1.5, 50.0)
			await _kuva("_11_juna_pelikamera")
	print("HY loppu %s (%.0f s), maine %.1f -> %.1f, legenda %s, tehtävä %s" % [_loppu, (Time.get_ticks_msec() - t0) / 1000.0,
		maine0, game.maine, game.endings.counts.get(LEGENDA, 0), "hyvastit_loppu" in game.tilat.firsts])
	if _loppu != "ohi":
		_vika("loppukohtaus jäi kesken (%s)" % _loppu)
	if not kuva_juna:
		_vika("Tiina ei noussut junaan")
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
