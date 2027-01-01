extends Node3D
## Tikanheitto mökin pihalla, minipeli: heittoviivalta katsotaan männyn tikkataulua, tähdätään hiirellä
## (kosketuksella vetämällä) ja heitetään vasemmalla napilla / E. Käsi huojuu, humalassa enemmän; oikea nappi
## pohjassa (kosketuksella Keskity) rauhoittaa hetkeksi. Kolme kierrosta, kolme tikkaa kierroksella; lopuksi
## verrataan Santun tulokseen. Taulu on oikean tikkataulun mittainen ja pisteytys kuten oikeassa (tuplat, triplat,
## bull). F lopettaa. mokki.gd:n lapsi identiteettimuunnoksella: koordinaatit ovat mökin paikallisia.
## finished(total, santtu): pelaajan ja Santun pisteet (total < 0 = lopetettiin kesken).
## Santtu heittää joka kierroksella pelaajan jälkeen ja juo samat kaljat: hänen kätensä vapisee sitä enemmän, mitä pidemmällä
## kisa on (_santun_hajonta). Tulosta ei tiedetä ennen viimeistä tikkaa.
## mode "mokki": suomalainen mökkitikka toisessa männyssä: renkaat 1–10 kuin ampumataulussa (keskellä 10), viisi tikkaa
## kierroksella, kolme kierrosta, pisteet yhteen.
## Säännöt molemmissa: kisan aikana juodaan BEERS kaljaa (Santtu tarjoaa), tasaisesti heittojen väliin. Santtu ojentaa pullon,
## pullot kilahtavat ja kumpikin juo omansa tyhjäksi taulun edessä (kippis.gd). Jokainen kalja
## nostaa pelin humalaa (drunk) BEER_DRUNK:lla imeytyen hetkessä: käsi ja koko kroppa huojuu enemmän, keskittyminen
## auttaa vähemmän, ja humalassa (yli LURCH_FROM) tulee satunnaisia isoja horjahduksia, jotka heilauttavat kuvaa ja
## tähtäystä. Juodut kaljat (beers) main.gd kirjaa tiloihin (_drink) pelin jälkeen, myös kesken lopetetusta.
## Treeni ilman Santtua ja kaljoja on perivä skripti darts_treeni.gd (_aloitus, _osuman_jalkeen, _tauko_ohi, _end).

signal finished(total: int, santtu: int)

const Roiskeet := preload("res://scripts/roiskeet.gd")
const Riemu := preload("res://scripts/riemu.gd")
const B := preload("res://scripts/build.gd")
const Juomat := preload("res://scripts/juomat.gd")
const Kippis := preload("res://scripts/kippis.gd")

## Sektorit ylhäältä myötäpäivään.
const ORDER := [20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5]
## Säteet metreinä (oikea tikkataulu): bull, ulkobull, triplan sisä/ulko, tuplan sisä/ulko, taulun reuna.
const R_BULL := 0.00635
const R_OUTER_BULL := 0.0159
const R_TRIPLE := [0.099, 0.107]
const R_DOUBLE := [0.162, 0.170]
const R_BOARD := 0.225
## Taulujen pinnan syvyydet (etupinta -Z): rungon etupinta z ≈ 0, värialueet FACE_Z ja numerot LABEL_Z. Välien on
## oltava millejä, ei kymmenyksiä: alle millin raot välkkyvät kaukaa ja liikkuessa (syvyystarkkuus ja varjot).
const FACE_Z := -0.004
const LABEL_Z := -0.008
const THROW_DIST := 2.37
const EYE_UP := 0.2  # silmät taulun keskustan yläpuolella
const DARTS := 3
const ROUNDS := 3
const SENS := 0.0009
const FLIGHT := 0.28
const M_R := 0.21  # mökkitikkataulun säde (Summer Sport -taulu 42 cm)
const M_RING := M_R / 10.0  # rengasväli: keskus 10, uloin 1
const M_DARTS := 5
const M_THROW_DIST := 5.0  # suomalaisen tikanheiton heittomatka miehillä (fi.wikipedia Tikanheitto)
const BEERS := 6  # pakolliset kaljat kisan aikana
const BEER_DRUNK := 0.12  # humalan nousu kaljasta (sama kuin main.gd _drink)
const ABSORB := 0.05  # humalan imeytyminen pelissä (humalaa / s)
const KIPPIS_Z := 2.75  # kippis tämän verran taulun edessä (m): kamera katsoo tauluun päin, ja taulu jää hahmojen väliin
const KIPPIS_KAMERA := 2.35  # kameran etäisyys hahmoista (m)
const KIPPIS_VAUHTI := [1.0, 1.3]  # ensimmäinen kalja ja muut
const SANTUN_VALI := 0.55  # Santun heittojen väli (s)
## Santun hajonta (m) selvänä ja lisä humalaa kohti: tikassa hän tähtää triplakahteenkymppiin, mökkitikassa keskelle. Viritetty
## niin, että huolellinen pelaaja voittaa noin joka toisen kisan (tools/testit/tikkakisa.gd --osa=tasapaino).
const SANTTU_HAJONTA := {"darts": [0.018, 0.032], "mokki": [0.026, 0.080]}
## Santun viinapää: sama kalja nostaa hänen humalaansa vain tämän osan pelaajan noususta. Hänen kätensä pysyy siis lähes samana
## koko kisan, ja pelaajan etumatka on otettava alkukierroksilla.
const SANTTU_SIETO := 0.5
const SANTTU_ALKU := 0.6  # tämän osan pelaajan alkuhumalasta Santtukin on jo juonut: samassa seurassa on istuttu
const KIPPIS_REPLIIKIT := ["Kippis! Säännöt on säännöt.", "Toinen jalaka!", "Kolomas menee jo tottumuksesta.", "Näätkö sää jo kaks taulua? Mulla on vasta yks.",
	"Viijes... vai oliko tää kuuves?", "Viiminen! Pohojanmaan kautta!"]
const LURCH_FROM := 0.3  # tästä humalasta alkaen isoja horjahduksia

## Taulun keskipiste ja kehys mökin koordinaateissa (mokki.gd asettaa ennen add_childia).
var board_center := Vector3.ZERO
var drunk := 0.0  # 0..1, humalatila lisää huojuntaa ja hajontaa
var mode := "darts"  # "darts" tai "mokki" (mökkitikka)

var _aim := Vector2.ZERO  # tähtäyspiste taulun tasossa (x oikealle, y ylös)
var _t := 0.0
var _focus := 0.0  # 0..1 keskittyminen (oikea nappi), kestää hetken
var _focus_left := 2.5
var _round := 0
var _dart := 0
var _rounds: Array = []  # kierrosten pisteet
var _thrown: Array = []  # taululla olevat tikat
var _flying: Dictionary = {}
var _phase := "aim"  # aim | fly | pause | drink | santtu (Santun heittovuoro) | end
var _pause_t := 0.0
var _santtu := 0  # Santun pisteet tähän mennessä
var _santun_kierrokset: Array = []
var _santun_lento: Array = []  # [tikka, lähtö, osuma, aika]
var _santun_tikat := 0
var _alkuhumala := 0.0  # pelaajan humala kisan alussa
var _santun_t := 0.0
var _saved_cam := []
var kippis: Node3D  # pelaaja ja Santtu juomassa (kippis.gd), muuten piilossa
var ilman_hahmoja := false  # tasapainotesti: sadat kisat ilman piirtoa
var _pihan_santtu: Array = []  # [solmu, ...] pelin ajaksi piilotetut pihan Santtu ja hänen nimensä
var _kupla: Label3D
var _keys: Control
var beers := 0  # juodut kaljat (main.gd kirjaa tiloihin)
var _drunk_target := 0.0
var _drink_t := 0.0
var _cam_base := Transform3D.IDENTITY
var _lurch := Vector2.ZERO  # horjahduksen siirtymä taulun tasossa (m)
var _lurch_v := Vector2.ZERO
var _lurch_cd := 4.0
var _base_fov := 26.0

var _cam: Camera3D
var _cross: Control
var _layer: CanvasLayer
var _title: Label
var _score_l: Label
var _sub: Label
var _sub_t := 0.0


func _ready() -> void:
	_cam = Camera3D.new()
	_cam.near = 0.05
	_cam.fov = 26.0  # taulu isona, kuin katse keskittyisi siihen
	add_child(_cam)
	var dist := M_THROW_DIST if mode == "mokki" else THROW_DIST
	if mode == "mokki":
		_cam.fov = 16.0  # viiden metrin päästä taulu näkyy pienempänä; kapeampi kuva pitää renkaat luettavina
	var eye := board_center + Vector3(0, EYE_UP, -dist)
	_cam.transform = Transform3D(Basis.looking_at(board_center + Vector3(0, 0.03, 0) - eye, Vector3.UP), eye)
	_cam_base = _cam.transform
	_base_fov = _cam.fov
	_cam.current = true
	_drunk_target = drunk
	_alkuhumala = drunk
	_build_hud()
	if not ilman_hahmoja:
		_rakenna_kippis()
	_saved_cam = [CamCtl.yaw, CamCtl.pitch]
	CamCtl.need_mouse = true
	if Touch.active:
		Touch.look.connect(_move_aim)
		Touch.set_extra([[-1, "Keskity"]])
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_aloitus()


## Kisan alku: säännöt ruudulle ja ensimmäinen kalja ennen ensimmäistä heittoa (_to_aim).
func _aloitus() -> void:
	if mode == "mokki":
		_say("Mökkitikka: kolme kierrosta, viisi tikkaa. Kymppi keskellä. Säännöt: kisan aikana juodaan kuusi kaljaa, Santtu tarjoaa!", 3.5)
	else:
		_say("Tikanheitto: kolme kierrosta, kolme tikkaa. Säännöt: kisan aikana juodaan kuusi kaljaa, Santtu tarjoaa!", 3.5)
	_phase = "pause"
	_pause_t = 1.2


func _exit_tree() -> void:
	for n: Node3D in _pihan_santtu:
		if is_instance_valid(n):
			n.visible = true
	CamCtl.need_mouse = false
	if Touch.active:
		Touch.look.disconnect(_move_aim)
		Touch.set_extra([])


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or _phase == "end" or Touch.active:
		return
	if _phase == "drink" and Settings.klikkaus(event):
		_kulauta()
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_move_aim(CamCtl.liike(event))
	elif Settings.klikkaus(event):
		_throw()


func _move_aim(rel: Vector2) -> void:
	if get_tree().paused or _phase == "end":
		return
	var sens: float = SENS * Settings.get_v("mouse_sens_fps")
	var inv := -1.0 if Settings.get_v("invert_y") else 1.0
	_aim += Vector2(rel.x, -rel.y * inv) * sens
	_aim = _aim.limit_length(R_BOARD + 0.1)


func _process(delta: float) -> void:
	_t += delta
	if _phase != "drink":
		_aim = (_aim + Syote.tahtays(delta) * Vector2(1.0, -1.0) * SENS).limit_length(R_BOARD + 0.1)  # myös liikenäppäimillä (V-1006)
	if _phase != "end" and Lopetus.pyydetty(_phase != "valmis"):
		_end(true)
		return
	if Input.is_action_just_pressed("interact"):
		if _phase == "aim":
			_throw()
		elif _phase == "drink":
			_kulauta()
	# Keskittyminen: oikea nappi pohjassa rauhoittaa, mutta vain hetken (sitten käsi alkaa täristä).
	var hold: bool = (Settings.hiiri_alhaalla("jump") or Input.is_action_pressed("jump") or Touch.aim) and _phase == "aim"
	if hold and _focus_left > 0.0:
		_focus = move_toward(_focus, 1.0, delta * 3.0)
		_focus_left -= delta
	else:
		_focus = move_toward(_focus, 0.0, delta * 4.0)
		if not hold:
			_focus_left = minf(2.5, _focus_left + delta * 0.8)
	drunk = move_toward(drunk, minf(_drunk_target, 1.0), ABSORB * delta)
	_update_lurch(delta)
	match _phase:
		"fly":
			_update_flight(delta)
		"pause":
			_pause_t -= delta
			if _pause_t <= 0.0:
				_tauko_ohi()
		"drink":
			_update_drink(delta)
		"santtu":
			_update_santtu(delta)
	_update_cam()
	_update_hud(delta)


## Tauon jälkeen: ensimmäinen heitto, Santun vuoro tai seuraava kierros.
func _tauko_ohi() -> void:
	if _round == 0 and _dart == 0 and _rounds.is_empty():
		_to_aim()
	elif _santun_kierrokset.size() < _rounds.size():
		_santun_vuoro()
	else:
		_next_round()


## Näppäinohje vaiheen mukaan: juodessa voi vain kulauttaa pullon kerralla (ei ensimmäistä).
func _nappaimet() -> void:
	var lopeta := "%s lopeta" % Lopetus.cap()
	if _phase == "drink":
		_keys.set_text(("%s kulauta kerralla   " % Settings.cap("interact", "Hiiri vasen") if beers > 0 else "") + lopeta)
	else:
		_keys.set_text("%s heitä   %s keskity (pidä pohjassa, hetken)   %s" % [Settings.cap("interact", "Hiiri vasen"),
			Settings.cap("jump", "Hiiri oikea"), lopeta])


## Heittovuoro, ellei ole kaljan aika: kaljat jaetaan tasaisesti heittojen väliin (ensimmäinen ennen ensimmäistä).
func _to_aim() -> void:
	var done := _round * _darts() + _dart
	if beers < BEERS and done >= (beers * _darts() * ROUNDS) / BEERS:
		_phase = "drink"
		_nappaimet()
		_drink_t = 0.0
		if kippis != null:
			kippis.alusta()
			kippis.visible = true
		Sfx.play("tolkki", -5.0)
		_say("Kalja %d/%d" % [beers + 1, BEERS], 1.8)
		if _kupla != null:
			_kupla.text = KIPPIS_REPLIIKIT[beers % KIPPIS_REPLIIKIT.size()]
		return
	_phase = "aim"
	_nappaimet()


## Kippis (kippis.gd): Santtu ojentaa pullon, pullot kilahtavat ja kumpikin juo; lopuksi humala alkaa imeytyä.
func _update_drink(delta: float) -> void:
	_drink_t += delta * float(KIPPIS_VAUHTI[mini(beers, 1)])
	if kippis != null:
		kippis.aseta(minf(_drink_t, Kippis.KESTO), drunk, _t, santun_humala())
	if _drink_t >= Kippis.KESTO:
		_kalja_juotu()


## Heittonappi juodessa: pullo tyhjäksi kerralla. Ensimmäinen kippis näytetään kokonaan.
func _kulauta() -> void:
	if beers > 0 and _drink_t > 0.4:
		_kalja_juotu()


func _kalja_juotu() -> void:
	if kippis != null:
		kippis.visible = false
	if _kupla != null:
		_kupla.text = ""
	beers += 1
	_drunk_target += BEER_DRUNK
	if beers == BEERS:
		_say("Kuudes kalja alas. Nyt ei enää juoda, nyt heitetään!", 1.8)
	_to_aim()


## Pelaaja ja Santtu kippistämään taulun eteen. Pihalla istuva Santtu piiloon pelin ajaksi (peli voidaan rakentaa myös ilman
## mökkiä, testit), ja hänen asunsa on sama.
func _rakenna_kippis() -> void:
	var talo := get_parent()
	var pihalla: bool = talo != null and talo.has_method("watcher_node")
	if pihalla:
		for n: Variant in [talo.watcher_node("santtu"), talo.get("_name_label")]:
			if n is Node3D and n.visible:
				n.visible = false
				_pihan_santtu.append(n)
	var paikka := Vector3(board_center.x, _maa(board_center.x, board_center.z - KIPPIS_Z), board_center.z - KIPPIS_Z)
	kippis = Kippis.new()
	kippis.position = paikka
	add_child(kippis)
	kippis.rakenna((load("res://scripts/mokki.gd") as GDScript).get_script_constant_map()["SANTTU_LOOK"],
		func(x: float, z: float) -> float: return _maa(paikka.x + x, paikka.z + z) - paikka.y)
	kippis.aani.connect(func(nimi: String) -> void: Sfx.play(nimi, -3.0 if nimi == "kilahdus" else -5.0))
	kippis.visible = false
	_kupla = B.bubble(self, paikka + Vector3(-Kippis.VALI / 2.0, 1.88, 0), Color.WHITE, 0.45)  # pieni: kamera on kapea (32 astetta)
	_kupla.voice = "santtu"


## Maan korkeus mökin koordinaateissa (ilman mökkiä taulun korkeudesta).
func _maa(x: float, z: float) -> float:
	var talo := get_parent()
	return talo.call("h", x, z) if talo != null and talo.has_method("h") else board_center.y - 1.5


## Santun vuoro: pelaajan tikat pois taulusta ja omat tilalle yksi kerrallaan heittoviivalta pelaajan vierestä.
func _santun_vuoro() -> void:
	_tikat_pois()
	_santun_kierrokset.append(0)
	_santun_tikat = 0
	_santun_t = 0.35
	_phase = "santtu"
	_say("Santun vuoro.", 1.2)


func _update_santtu(delta: float) -> void:
	_santun_t -= delta
	if _santun_tikat < _darts() and _santun_t <= 0.0:
		_santun_t = SANTUN_VALI
		_santun_tikat += 1
		var tikka := _dart_mesh(true)
		add_child(tikka)
		var lahto := _cam_base.origin + Vector3(-0.75, -0.1, 0.3)
		_santun_lento.append([tikka, lahto, santun_osuma(mode, santun_humala()), 0.0])
		_lenna(tikka, lahto, _santun_lento[-1][2], 0.0)
		Sfx.play("whoosh", -10.0, 1.3)
	for l: Array in _santun_lento.duplicate():
		l[3] += delta / _lentoaika()
		_lenna(l[0], l[1], l[2], l[3])
		if l[3] >= 1.0:
			_santun_lento.erase(l)
			var res := _osuma(l[0], l[2])
			_santun_kierrokset[-1] += res[0]
			_santtu += res[0]
	if _santun_tikat >= _darts() and _santun_lento.is_empty():
		_phase = "pause"
		_pause_t = 1.5
		_say("Santtu: %d" % _santun_kierrokset[-1], 1.5)


## Santun humala kisassa: samat kaljat kuin pelaajalla ja osa siitä, mitä pelaaja oli juonut jo ennen kisaa, mutta parempi
## viinapää (SANTTU_SIETO).
func santun_humala() -> float:
	return minf((_alkuhumala * SANTTU_ALKU + beers * BEER_DRUNK) * SANTTU_SIETO, 1.0)


## Santun heiton osumakohta taulun tasossa: hajonta kasvaa kaljojen mukana.
static func santun_osuma(peli: String, humala: float) -> Vector2:
	var h: Array = SANTTU_HAJONTA[peli]
	var s: float = float(h[0]) + float(h[1]) * humala
	return (Vector2(0, 0.103) if peli == "darts" else Vector2.ZERO) + Vector2(randfn(0.0, s), randfn(0.0, s))


## Iso horjahdus: humalassa satunnainen tönäisy, joka vaimenee jousena (heilahtaa yli ja takaisin).
func _update_lurch(delta: float) -> void:
	_lurch_v += (-16.0 * _lurch - 4.5 * _lurch_v) * delta
	_lurch += _lurch_v * delta
	if drunk < LURCH_FROM or _phase != "aim":
		return
	_lurch_cd -= delta * drunk
	if _lurch_cd > 0.0:
		return
	_lurch_cd = randf_range(1.6, 3.6)
	var dir := Vector2.from_angle(randf() * TAU)
	_lurch_v += dir * randf_range(0.35, 0.6) * drunk * (1.4 if mode == "mokki" else 1.0)
	Sfx.play("step_grass", -2.0, 0.7)
	if randf() < 0.4:
		_say(["Hups.", "Oho, maa kallistuu.", "Wuu-uu.", "Kuka liikutti taulua?"][randi() % 4], 1.2)


## Kamera huojuu humalan mukaan (koko kroppa), horjahdus kallistaa ja kaljan juonti nostaa katseen.
func _update_cam() -> void:
	var roll := sin(_t * 0.55) * 0.02 * drunk + _lurch.x * 0.5
	var pitch := sin(_t * 0.8 + 0.7) * 0.012 * drunk + _lurch.y * 0.25
	_cam.fov = _base_fov
	if _phase == "drink" and kippis != null:
		# Kippis nähdään sivusta: hahmot vastakkain, taulu heidän välissään taustalla. Humala keinuttaa tätäkin kuvaa.
		var kohde: Vector3 = kippis.position + Vector3(0, 1.46, 0)
		var silma := kohde + Vector3(0.18 * sin(_t * 0.35), 0.08, -KIPPIS_KAMERA)
		_cam.fov = 34.0
		_cam.transform = Transform3D(Basis.looking_at(kohde - silma, Vector3.UP) * Basis(Vector3.FORWARD, roll), silma)
		return
	_cam.transform = Transform3D(_cam_base.basis * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.FORWARD, roll), _cam_base.origin)


## Huojunta: hengitys ja käden vapina, humalassa moninkertainen, keskittyessä pieni.
func _sway() -> Vector2:
	# Keskittyminen auttaa humalassa vähemmän (selvänä 0,3, täydessä humalassa 0,8 huojunnasta jää).
	var amp := (0.012 + 0.05 * drunk) * lerpf(1.0, 0.3 + 0.5 * drunk, _focus) * (1.5 if mode == "mokki" else 1.0)
	var shake := 0.0 if _focus_left > 0.0 else 0.006
	return Vector2(sin(_t * 1.3) + 0.5 * sin(_t * 3.1 + 1.0), cos(_t * 1.1) + 0.5 * sin(_t * 2.7)) * amp \
		+ Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake + _lurch


func _board_point(p: Vector2) -> Vector3:
	return board_center + Vector3(-p.x, p.y, 0)  # taulu katsoo -Z:aan: pelaajan oikea on mökin -X


func _throw() -> void:
	if _phase != "aim" or get_tree().paused:
		return
	var spread := (0.011 + 0.03 * drunk) * (1.6 if mode == "mokki" else 1.0)  # viisi metriä: hajonta isompi
	var tahtain := _aim + _sway()
	var hit := tahtain + Vector2(randfn(0.0, spread), randfn(0.0, spread))
	var dart := _dart_mesh()
	add_child(dart)
	_flying = {"node": dart, "from": _cam.position + Vector3(0.12, -0.15, 0.3), "hit": hit, "tahtain": tahtain, "t": 0.0}
	_phase = "fly"
	Sfx.play("whoosh", -6.0, 1.4)


func _update_flight(delta: float) -> void:
	_flying.t += delta / _lentoaika()
	_lenna(_flying.node, _flying.from, _flying.hit, _flying.t)
	if _flying.t < 1.0:
		return
	_osuman_jalkeen(_osuma(_flying.node, _flying.hit))


## Oma tikka osui: pisteet kierrokselle ja seuraava tikka tai tauko (res = _osuma).
func _osuman_jalkeen(res: Array) -> void:
	if _rounds.size() <= _round:
		_rounds.append(0)
	_rounds[_round] += res[0]
	_say(res[1], 1.6)
	_dart += 1
	if _dart >= _darts():
		_phase = "pause"
		_pause_t = 1.6
	else:
		_to_aim()


func _lentoaika() -> float:
	return FLIGHT * 1.6 if mode == "mokki" else FLIGHT


## Tikka radallaan (t 0..1): pieni kaari, kärki tauluun päin.
func _lenna(tikka: Node3D, lahto: Vector3, osuma: Vector2, t: float) -> void:
	var to := _board_point(osuma) + Vector3(0, 0, -0.11)  # kärjen pää (-0,10 m) uppoaa sentin tauluun
	var k := minf(t, 1.0)
	tikka.transform = Transform3D(Basis.looking_at(Vector3(0, 0, 1), Vector3.UP), lahto.lerp(to, k) + Vector3(0, sin(k * PI) * 0.08, 0))


## Tikka perillä: jää tauluun tai putoaa nurmikolle. Palauttaa [pisteet, selite].
func _osuma(tikka: Node3D, p: Vector2) -> Array:
	var res := score(p) if mode == "darts" else score_mokki(p)
	if res[0] == 0:
		tikka.queue_free()  # ohi taulun: tikka putoaa nurmikolle
	else:
		_thrown.append(tikka)
		Roiskeet.polly3d(self, _board_point(p) + Vector3(0, 0, -0.11), Color(0.75, 0.62, 0.42), 7, 0.6, 0.008, false, -3.0, 0.5)  # sisalia pölähtää
	Sfx.play("step_wood" if res[0] > 0 else "step_grass", -4.0, 1.6)
	return res


func _tikat_pois() -> void:
	for d in _thrown:
		d.queue_free()
	_thrown.clear()


func _next_round() -> void:
	if _round + 1 < ROUNDS:  # viimeiset tikat jäävät tauluun loppukuvaan
		_tikat_pois()
	_dart = 0
	_round += 1
	if _round >= ROUNDS:
		_end(false)
	else:
		_say("Kierros %d." % (_round + 1), 1.5)
		_to_aim()


func _darts() -> int:
	return M_DARTS if mode == "mokki" else DARTS


## Mökkitikan pisteet: renkaat 1–10 keskeltä ulos, kymppi keskellä (M_RING levyiset renkaat).
static func score_mokki(p: Vector2) -> Array:
	var r := p.length()
	if r > M_R:
		return [0, "Ohi taulun."]
	var n: int = 10 - int(r / M_RING)
	return [n, "KYMPPI!" if n == 10 else "%d" % n]


## Osuman sektorin numero (1–20), 0 = häränsilmä tai ohi pistealueen.
static func sektori(p: Vector2) -> int:
	var r := p.length()
	if r <= R_OUTER_BULL or r > R_DOUBLE[1]:
		return 0
	return ORDER[int(fposmod(90.0 - rad_to_deg(atan2(p.y, p.x)) + 9.0, 360.0) / 18.0) % 20]


## Pisteet ja selite osumakohdasta taulun tasossa (metreinä, x oikealle, y ylös).
static func score(p: Vector2) -> Array:
	var r := p.length()
	if r <= R_BULL:
		return [50, "BULLSEYE! 50"]
	if r <= R_OUTER_BULL:
		return [25, "Bull 25"]
	if r > R_DOUBLE[1]:
		return [0, "Ohi taulun." if r > R_BOARD else "Reunaan, ei pisteitä."]
	var n := sektori(p)
	if r > R_TRIPLE[0] and r <= R_TRIPLE[1]:
		return [n * 3, "Tripla %d = %d" % [n, n * 3]]
	if r > R_DOUBLE[0]:
		return [n * 2, "Tupla %d = %d" % [n, n * 2]]
	return [n, "%d" % n]


func _end(quit: bool) -> void:
	_phase = "end"
	var total := 0
	for s in _rounds:
		total += s
	if quit:
		if kippis != null:
			kippis.visible = false
		_say("Lopetit tikanheiton.", 1.5)
	elif total > _santtu:
		_say("Yhteensä %d, Santtu %d. Voitit Santun!" % [total, _santtu], 3.0)
		Sfx.palaute("voitto")
	elif total == _santtu:
		_say("Yhteensä %d, Santtu %d. Tasapeli!" % [total, _santtu], 3.0)
		Sfx.palaute("onnistuminen")
	else:
		_say("Yhteensä %d, Santtu %d. Santtu vei tällä kertaa." % [total, _santtu], 3.0)
		Sfx.palaute("havio")
	if not quit:
		_santtu_kuvaan(total)
	get_tree().create_timer(3.8 if not quit else 0.8, false).timeout.connect(func() -> void:
		CamCtl.yaw = _saved_cam[0]
		CamCtl.pitch = _saved_cam[1]
		finished.emit(-1 if quit else total, _santtu)
		queue_free())


## Loppukuva: Santtu seisoo taulun vieressä, ja kamera loittonee niin, että tikat ja hän mahtuvat kuvaan. Voittanut Santtu
## tuulettaa, hävinnyt taputtaa.
func _santtu_kuvaan(total: int) -> void:
	if kippis == null:
		return
	kippis.vapauta()
	kippis.pelaaja.visible = false
	kippis.visible = true
	var s: Node3D = kippis.isanta
	var eye := _cam_base.origin
	var p := Vector3(board_center.x + 1.0, 0.0, board_center.z - 0.35)
	var maa := _maa(p.x, p.z)
	p.y = maa
	s.position = p - kippis.position
	s.rotation = Vector3(0, B.yaw_to(Vector3(eye.x - p.x, 0, eye.z - p.z)), 0)
	_cross.visible = false
	_cam_base = Transform3D(Basis.looking_at(Vector3(board_center.x + 0.55, maa + 1.15, board_center.z) - eye, Vector3.UP), eye)
	create_tween().tween_property(self, "_base_fov", rad_to_deg(2.0 * atan(1.12 / absf(board_center.z - eye.z))), 0.5).set_trans(Tween.TRANS_SINE)
	Riemu.juhli(self, [s], 2 if total > _santtu else (3 if total < _santtu else 1), 3.2)


## santun: Santun tikoissa on siniset sulat.
func _dart_mesh(santun := false) -> Node3D:
	if mode == "mokki":
		return _mokki_dart_mesh(Color(0.12, 0.28, 0.75) if santun else Color(0.86, 0.12, 0.1))
	# Tikka: kärki +Z (look_at osoittaa -Z:n kohteeseen, joten malli rakennetaan -Z:aan).
	# Pelin mittakaavassa noin kaksinkertainen, jotta tikat erottuvat taulusta heittoviivalta.
	var d := Node3D.new()
	var s := 2.0
	B.mesh(d, B.cyl(0.0015 * s, 0.0005 * s, 0.03 * s, 6), Vector3(0, 0, -0.07 * s + 0.07), Color(0.8, 0.8, 0.82), Vector3(90, 0, 0))
	B.mesh(d, B.cyl(0.004 * s, 0.004 * s, 0.05 * s, 8), Vector3(0, 0, -0.035 * s + 0.07), Color(0.75, 0.62, 0.2), Vector3(90, 0, 0))
	B.mesh(d, B.cyl(0.0015 * s, 0.0015 * s, 0.04 * s, 6), Vector3(0, 0, 0.01 * s + 0.07), Color(0.1, 0.1, 0.1), Vector3(90, 0, 0))
	for k in 2:
		var fl := Vector3(0.024 * s if k == 0 else 0.002, 0.002 if k == 0 else 0.024 * s, 0.03 * s)
		B.mesh(d, B.boxm(fl), Vector3(0, 0, 0.03 * s + 0.07), Color(0.15, 0.4, 0.95) if santun else Color(1.0, 0.85, 0.1))
	return d


## Jykevä mökkitikka (esikuva Tikkataulu.JPG): lyhyt paksu harmaa metallirunko, lyhyt kärki ja isot punaiset
## muoviset ristisulat (neljä siipeä). Kärki -Z:aan kuten _dart_mesh; pelin mittakaavassa noin kaksinkertainen.
func _mokki_dart_mesh(sulat: Color) -> Node3D:
	var d := Node3D.new()
	var s := 2.2
	var metal := Color(0.5, 0.52, 0.55)
	B.mesh(d, B.cyl(0.0022 * s, 0.0008 * s, 0.022 * s, 8), Vector3(0, 0, -0.06 * s + 0.07), Color(0.82, 0.82, 0.84), Vector3(90, 0, 0))  # kärki
	B.mesh(d, B.cyl(0.0075 * s, 0.006 * s, 0.035 * s, 12), Vector3(0, 0, -0.032 * s + 0.07), metal, Vector3(90, 0, 0))  # paksu runko
	B.mesh(d, B.cyl(0.0035 * s, 0.0035 * s, 0.025 * s, 8), Vector3(0, 0, -0.003 * s + 0.07), sulat, Vector3(90, 0, 0))  # muovivarsi
	for k in 2:
		var fl := Vector3(0.034 * s if k == 0 else 0.0025, 0.0025 if k == 0 else 0.034 * s, 0.032 * s)
		B.mesh(d, B.boxm(fl), Vector3(0, 0, 0.022 * s + 0.07), sulat)  # ristisulat
	return d


## Oikean näköinen tikkataulu (sektorit, tupla- ja triplarenkaat, bull, numerot). Etupinta -Z:aan, x = taulun
## vasen (katsojan oikea on -X), y ylös. Käytetään sekä pihan tauluna (mokki.gd) että minipelissä.
## Suomalainen mökkitikkataulu (esikuva fi.wikipedia "Tikanheitto", Commons Tikkataulu.JPG): pyöreä taulu, renkaat
## vuorotellen valkoinen ja vihreä (1 valkoinen, 2 vihreä, ... 10 vihreä keskellä), vihreä reunus, numerot pysty- ja
## vaakarivissä renkaan vastavärillä (valkoisella vihreä, vihreällä valkoinen). Roikkuu naulassa koukusta.
## Etupinta -Z:aan kuten make_board.
static func make_mokki_board(parent: Node3D) -> Node3D:
	var board := Node3D.new()
	parent.add_child(board)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3(0, 0, -1))
	var disc := func(r0: float, r1: float, col: Color, z: float) -> void:
		st.set_color(col)
		var seg := 64
		for k in seg:
			var t0 := TAU * k / seg
			var t1 := TAU * (k + 1) / seg
			var p00 := Vector3(-cos(t0) * r0, sin(t0) * r0, z)
			var p01 := Vector3(-cos(t0) * r1, sin(t0) * r1, z)
			var p10 := Vector3(-cos(t1) * r0, sin(t1) * r0, z)
			var p11 := Vector3(-cos(t1) * r1, sin(t1) * r1, z)
			for v in [p00, p11, p01, p00, p10, p11]:
				st.add_vertex(v)
	var white := Color(0.94, 0.94, 0.9)
	var green := Color(0.17, 0.52, 0.2)
	# Renkaat eivät mene päällekkäin, joten ne ovat samassa tasossa FACE_Z:ssa rungon etupinnan edessä (rako
	# vähintään 3 mm: 0,3 mm:n rako välkkyi liikkuessa, kun runko ja renkaat taistelivat syvyydestä).
	disc.call(M_R, M_R + 0.012, green, FACE_Z)  # vihreä reunus
	for k in range(1, 11):  # rengas k: säde M_RING * (11 - k - 1) … M_RING * (11 - k)
		var r1 := M_RING * (11 - k)
		disc.call(r1 - M_RING if k < 10 else 0.0, r1, white if k % 2 == 1 else green, FACE_Z)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.9
	mi.material_override = mat
	board.add_child(mi)
	# Taulun runko (puristettu kuitulevy) ja naula koukkuineen yläreunassa.
	B.mesh(board, B.cyl(M_R + 0.012, M_R + 0.012, 0.025, 48), Vector3(0, 0, 0.0128), Color(0.2, 0.42, 0.18), Vector3(90, 0, 0))
	B.mesh(board, B.boxm(Vector3(0.01, 0.03, 0.004)), Vector3(0, M_R + 0.02, 0.002), Color(0.5, 0.5, 0.52))
	B.mesh(board, B.cyl(0.004, 0.004, 0.05, 8), Vector3(0, M_R + 0.035, -0.0), Color(0.45, 0.45, 0.47), Vector3(90, 0, 0))
	for k in range(1, 10):  # rengasnumerot ylös, alas, vasemmalle ja oikealle renkaan vastavärillä
		var rr := M_RING * (10 - k) + M_RING * 0.5
		for d in [Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0)]:
			var lab := Label3D.new()
			lab.text = str(k)
			lab.font_size = 64
			lab.pixel_size = 0.00042
			lab.modulate = green if k % 2 == 1 else white
			lab.outline_size = 0
			lab.position = Vector3(-d.x * rr, d.y * rr, LABEL_Z)
			lab.rotation.y = PI
			board.add_child(lab)
	return board


static func make_board(parent: Node3D) -> Node3D:
	var board := Node3D.new()
	parent.add_child(board)
	var cols := {"black": Color(0.08, 0.08, 0.08), "cream": Color(0.93, 0.88, 0.72), "red": Color(0.78, 0.08, 0.08),
		"green": Color(0.05, 0.45, 0.2)}
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3(0, 0, -1))
	var ring := func(r0: float, r1: float, a0: float, a1: float, col: Color, z: float) -> void:
		st.set_color(col)
		var seg := 4
		for k in seg:
			var t0 := deg_to_rad(lerpf(a0, a1, float(k) / seg))
			var t1 := deg_to_rad(lerpf(a0, a1, float(k + 1) / seg))
			var p00 := Vector3(-cos(t0) * r0, sin(t0) * r0, z)
			var p01 := Vector3(-cos(t0) * r1, sin(t0) * r1, z)
			var p10 := Vector3(-cos(t1) * r0, sin(t1) * r0, z)
			var p11 := Vector3(-cos(t1) * r1, sin(t1) * r1, z)
			for v in [p00, p11, p01, p00, p10, p11]:
				st.add_vertex(v)
	# Musta numerorengas ja reunus.
	for i in 40:
		ring.call(R_DOUBLE[1], R_BOARD, i * 9.0, (i + 1) * 9.0, cols.black, FACE_Z)
	for i in 20:
		# Sektori i on keskeltä kulmassa 90° - 18° * i (myötäpäivään ylhäältä).
		var ac := 90.0 - 18.0 * i
		var a0 := ac - 9.0
		var a1 := ac + 9.0
		var dark := i % 2 == 0
		ring.call(R_OUTER_BULL, R_TRIPLE[0], a0, a1, cols.black if dark else cols.cream, FACE_Z)
		ring.call(R_TRIPLE[0], R_TRIPLE[1], a0, a1, cols.red if dark else cols.green, FACE_Z)
		ring.call(R_TRIPLE[1], R_DOUBLE[0], a0, a1, cols.black if dark else cols.cream, FACE_Z)
		ring.call(R_DOUBLE[0], R_DOUBLE[1], a0, a1, cols.red if dark else cols.green, FACE_Z)
	for i in 20:
		ring.call(R_BULL, R_OUTER_BULL, i * 18.0, (i + 1) * 18.0, cols.green, FACE_Z)
		ring.call(0.0, R_BULL, i * 18.0, (i + 1) * 18.0, cols.red, FACE_Z)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true  # pistevärit ovat sRGB-värejä (muuten kerma harmaantuu ja punainen tummuu)
	mat.roughness = 0.85
	mi.material_override = mat
	board.add_child(mi)
	# Taulun runko ja numerot.
	B.mesh(board, B.cyl(R_BOARD + 0.01, R_BOARD + 0.01, 0.04, 32), Vector3(0, 0, 0.021), Color(0.12, 0.12, 0.12),
		Vector3(90, 0, 0))
	for i in 20:
		var ac := deg_to_rad(90.0 - 18.0 * i)
		var lab := Label3D.new()
		lab.text = str(ORDER[i])
		lab.font_size = 48
		lab.pixel_size = 0.0006
		lab.modulate = Color(0.95, 0.95, 0.95)
		lab.outline_size = 0
		lab.position = Vector3(-cos(ac) * 0.197, sin(ac) * 0.197, LABEL_Z)
		lab.rotation.y = PI  # teksti -Z:n suuntaan
		board.add_child(lab)
	return board


func _build_hud() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 5
	add_child(_layer)
	_cross = Control.new()
	_cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_cross)
	for spec in [[Vector2(18, 2), Vector2(-13, 0)], [Vector2(18, 2), Vector2(13, 0)], [Vector2(2, 18), Vector2(0, -13)],
			[Vector2(2, 18), Vector2(0, 13)], [Vector2(3, 3), Vector2.ZERO]]:
		var r := ColorRect.new()
		var sz: Vector2 = spec[0]
		var off: Vector2 = spec[1]
		r.color = Color(1, 0.25, 0.2, 0.95) if off == Vector2.ZERO else Color(1, 1, 1, 0.9)
		r.position = off - sz / 2.0
		r.size = sz
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cross.add_child(r)
	_title = _label(26, 0.0, 44, 84, HORIZONTAL_ALIGNMENT_CENTER)
	_score_l = _label(22, 0.0, 12, 120, HORIZONTAL_ALIGNMENT_LEFT)
	_sub = _label(30, 1.0, -170, -120, HORIZONTAL_ALIGNMENT_CENTER)
	_sub.add_theme_color_override("font_color", Color(1.0, 0.92, 0.6))
	_keys = preload("res://scripts/hint_bar.gd").new()  # näppäinohjeet hattuina, näppäimet asetuksista
	_keys.compact = true
	_keys.centered = true
	_layer.add_child(_keys)
	_nappaimet()


func _label(size: int, anchor_y: float, top: float, bottom: float, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.anchor_right = 1.0
	l.anchor_top = anchor_y
	l.anchor_bottom = anchor_y
	l.offset_left = 24
	l.offset_right = -24
	l.offset_top = top
	l.offset_bottom = bottom
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(l)
	return l


func _say(text: String, seconds: float) -> void:
	_sub.text = text
	_sub_t = seconds


func _update_hud(delta: float) -> void:
	var pt := _board_point(_aim + _sway())
	_cross.visible = _phase == "aim"
	_cross.position = _cam.unproject_position(to_global(pt))
	_tekstit()
	if _sub_t > 0.0:
		_sub_t -= delta
		if _sub_t <= 0.0:
			_sub.text = ""


## Otsikko ja pisteet vasemmassa yläkulmassa.
func _tekstit() -> void:
	var left := "➶ ".repeat(_darts() - _dart) if _phase == "aim" else ""
	_title.text = "%s · kierros %d/%d   %s" % ["MÖKKITIKKA" if mode == "mokki" else "TIKANHEITTO", mini(_round + 1, ROUNDS), ROUNDS, left]
	var lines := PackedStringArray()
	var total := 0
	for i in _rounds.size():
		lines.append("Kierros %d: %d" % [i + 1, _rounds[i]] + ("  (Santtu %d)" % _santun_kierrokset[i] if i < _santun_kierrokset.size() else ""))
		total += _rounds[i]
	lines.append("Yhteensä: %d" % total)
	lines.append("Santtu: %d" % _santtu)
	_score_l.text = "\n".join(lines)
