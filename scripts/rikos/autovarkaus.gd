extends "res://scripts/rikos/osa.gd"
## F: ohiajavan auton kaappaus ja GTA-tyylinen tähtijahti (käyttäjän toive). Pelimekaniikkaa: pelkkä valinta, ei keinoja.
## Liikenneauto pysähtyy jalankulkijan eteen. Kun se seisoo ja pelaaja on jalan sen vieressä, E kaappaa auton: kuski
## hyppää ulos huutaen ja soittaa, ja tähtiä tulee 5. Pelaajan mopo (mopo.gd set_car) muuttuu autoksi, joten kaikki
## "player == mopo" -vahdit (keskustelu, ovet, tanssi) toimivat sellaisinaan. Autosta noustaan F:llä (main.gd
## _mopo_mount_logic kutsuu nouse()): auto jää hylätyksi propiksi päivän loppuun, ja oma mopo palaa paikkaan, josta se
## kaapattaessa oli.
## Kaappaus alkaa heti viidellä tähdellä (superäkäinen jahtaaja); tähdet putoavat pakomatkalla. Lisäksi: +1 joka TAHTI_AJO s
## ajoa ja +1 kovasta törmäyksestä (seinä, puu tai toinen auto). Jahtaaja: konstaapeli Roivainen (roivainen_auto.gd,
## heat_mult 1,0–1,5). Pako: jahtaaja ei näe pelaajaa tähdet × PIILO_PER_TAHTI s, minkä jälkeen tähti putoaa PUDOTUS s
## välein. Kuminauha ≥ 4 tähdellä: yli KUMI_R m päässä oleva jahtaaja siirtyy näkymättömiin pelaajan lähelle.
## Kiinni: Roivainen -> _rikos_loppu("pidatys"). Ei tallenneta: lataus ja uusi päivä nollaavat jahdin.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Vehicles := preload("res://scripts/vehicles.gd")
const TrafficCar := preload("res://scripts/traffic_car.gd")
const RoivainenAuto := preload("res://scripts/rikos/roivainen_auto.gd")
const TahdetHud := preload("res://scripts/rikos/tahdet_hud.gd")

const OVI := Vector3(-1.25, 0.0, -0.1)  # kuljettajan ovi auton kehyksessä (vasen kylki, etuovi; Vehicles.car kahva z -0,1)
const OVI_VAN := Vector3(-1.3, 0.0, -1.3)  # pakettiauton (Hiace) ohjaamon ovi z -1,84…-0,76, keula -2,3
const OVI_R := 2.5
const KYLKI := Vector2(2.4, 2.6)  # kaapattava, kun pelaaja on auton kehyksessä tämän laatikon (x sivulle, z pituussuuntaan) sisällä
const KAAPPAUS_NOPEUS := 2.0  # m/s: tätä hitaampi auto kaapataan (pysähtyvä tai lähtevä auto ei karkaa käsistä)
const PIDA_R := 9.0  # pysähtynyt auto odottaa, kun pelaaja on näin lähellä sitä (kuski jähmettyy)
const MAX_TAHDET := 5
const TAHTI_AJO := 25.0  # s ajoa jahdin aikana = +1 tähti
const TORMAYS_VALI := 1.5  # s: yksi kova törmäys kerrallaan
const KOLARI_NOPEUS := 8.0  # m/s suhteellinen nopeus liikenneautoon = kova törmäys
const NAKO_R := 45.0  # jahtaaja näkee näin kauas (näköyhteys)
const PIILO_PER_TAHTI := 4.0
const PUDOTUS := 8.0
const KUMI_R := 120.0
const KUMI_VALI := 6.0
const KUMI_ETAISYYS := Vector2(60.0, 100.0)  # siirto tieverkon solmuun tältä etäisyydeltä, kameran taakse
const KUMI_TAHDET := 4  # tästä ylöspäin kuminauha
const HEAT := [1.0, 1.0, 1.125, 1.25, 1.375, 1.5]  # Roivaisen nopeuskerroin tähtien mukaan
const KUSKI_T := 9.0  # s kuski näkyy (juoksee ja soittaa)
const KUSKI_LOOK := {"shirt": Color(0.35, 0.45, 0.6), "pants": Color(0.2, 0.2, 0.25), "shoes": Color(0.3, 0.2, 0.12), "shoe": "kavelykenka",
	"hair": "Hair_SimpleParted", "hair_color": Color(0.45, 0.35, 0.25), "height": 1.78, "belly": 0.5}

var tahdet := 0
var autossa := false
var kaappaukset := 0  # tänään (Riskit-sivu)
var pakoja := 0  # tänään onnistuneet pakomatkat

var _auto: CharacterBody3D  # pelaajan mopo autotilassa
var _koti := Transform3D()  # mopon paikka ennen kaappausta (mopo_tripin kehys)
var _vari := Color.WHITE
var _van := false
var _malli := "saab"
var _ajo_t := 0.0
var _piilo_t := 0.0
var _pudotus_t := 0.0
var _tormays_t := 0.0
var _kumi_t := 0.0
var _hylatyt: Array[Node3D] = []
var _kuski: Node3D
var _kuski_kupla: Label3D
var _kuski_t := 0.0
var _kuski_dir := Vector3.ZERO
var _pidetty: Node3D  # liikenneauto, joka odottaa pelaajaa (ei lähde ovelta)
var _roivainen: CharacterBody3D
var _hud: CanvasLayer
var nakyy := false  # jahtaaja näkee pelaajan (testi ja HUD)
var _delta_ms := 0


func setup() -> void:
	neittavalla = true  # liikenneautot, tie ja Roivainen ovat aktiivisella kartalla (mt.world): Vaalan karttaa ei tarvita
	_hud = TahdetHud.new()
	_hud.game = game
	game.add_child(_hud)


# --- Kaappaus --------------------------------------------------------------------------------------------------

func _vaala() -> bool:
	return game._in_vaala and game.mopo_trip != null and game.mopo_trip.active


func _jalan() -> bool:
	if _vaala():
		return game.mopo_trip.on_foot != null
	return game.player == game.walker_out


func _liikenne() -> Array:
	if not _vaala():
		return []
	return game.mopo_trip._cars.filter(func(c: Node) -> bool: return c.visible)


## Pysähtynyt liikenneauto, jonka kuljettajan oven vieressä pelaaja seisoo; null = ei mitään.
func _ovi(c: Node3D) -> Vector3:
	return OVI_VAN if c.van else OVI


func kaapattava() -> Node3D:
	if autossa or not _jalan() or game.state != "ulkona" or game.cutscene.busy:
		return null
	var p: Vector3 = game.player.global_position
	var best: Node3D = null
	var best_d := INF
	for c in _liikenne():
		if absf(c._speed) >= KAAPPAUS_NOPEUS:
			continue
		# Mikä tahansa kylki käy (ei vain kuljettajan ovi): "aina voi varastaa", kun auto seisoo vierellä.
		var q: Vector3 = c.global_transform.affine_inverse() * p
		var door: Vector3 = c.global_transform * _ovi(c)
		var d := Vector2(p.x - door.x, p.z - door.z).length()
		if (absf(q.x) < KYLKI.x and absf(q.z) < KYLKI.y) or d < OVI_R:
			if d < best_d:
				best_d = d
				best = c
	return best


func tick(e: bool) -> void:
	var delta: float = game.get_process_delta_time()
	_kuski_tick(delta)
	if game.state != "ulkona":
		return
	if autossa and _jalan():
		# Auto jäi päälle, vaikka pelaaja on jalan (jokin muu polku nosti ulos ilman nouse()-kutsua): siivotaan, jottei
		# autossa-lippu lukitse kaikkia seuraavia kaappauksia.
		nouse(true, false)
	_pida_auto()
	var c := kaapattava()
	# Vain toinen [E]-vihje (ovi, juttelu) vie vuoron: esim. [F] Nouse mopon selkään mopon luona ei saa estää kaappausta.
	if c != null and not game._hint.text.contains("[E]") and not game._talk_box.is_open():
		game._hint.text = "[E] Kaappaa auto"
		if e:
			kaappaa(c)
			return
	if autossa:
		_kolarit(delta)
		if tahdet > 0 and _kuuma() and absf(_auto.speed) > 3.0:  # ajo jahtaajan tietäessä (ei piilossa seisten)
			_ajo_t += delta
			if _ajo_t >= TAHTI_AJO:
				_ajo_t = 0.0
				_lisaa(1, "")
	if tahdet > 0:
		_jahti(delta)
	_hud.tahdet = tahdet
	_hud.nakyy = nakyy
	_hud.otsikko = "ROIVAINEN" if tahdet > 0 else ""


## Pysähtynyt auto odottaa, kun pelaaja on lähellä kuljettajan ovea (muuten se lähtisi heti, kun pelaaja ei ole
## enää keulan edessä).
func _pida_auto() -> void:
	if autossa or not _jalan():
		_pidetty = null
		return
	var p: Vector3 = game.player.global_position
	if _pidetty != null and is_instance_valid(_pidetty):
		if _lahella(_pidetty, p):
			_pidetty._speed = 0.0
			return
		_pidetty = null
	for c in _liikenne():
		if absf(c._speed) < 1.0 and _lahella(c, p):
			_pidetty = c
			return


## Pelaaja on auton ovella tai sen vieressä (PIDA_R): auto ei lähde.
func _lahella(c: Node3D, p: Vector3) -> bool:
	var door: Vector3 = c.global_transform * _ovi(c)
	return Vector2(p.x - door.x, p.z - door.z).length() < PIDA_R or c.global_position.distance_to(p) < PIDA_R


func kaappaa(c: Node3D) -> void:
	_vari = c.color
	_van = c.van
	_malli = c.malli if c.malli != "" else "saab"
	var tr: Transform3D = c.global_transform
	_ovi_kuski = _ovi(c)
	_kuski_ulos(tr)
	kaappaukset += 1
	_pidetty = null
	var mt: Node3D = game.mopo_trip
	var mp: CharacterBody3D = mt.mopo
	_koti = mp.transform
	var lt: Transform3D = mt.global_transform.affine_inverse() * tr
	mt._respawn_car(c)  # liikenneauto siirtyy muualle tielle (sama solmu jatkaa liikenteenä)
	mp.transform = Transform3D(lt.basis, lt.origin + Vector3(0, 0.1, 0))
	mp.velocity = Vector3.ZERO
	mp.set_car(true, _vari, _van, _malli)
	if not mp.car_crashed.is_connected(_on_kolari):
		mp.car_crashed.connect(_on_kolari)
	game._mopo_remount()
	_auto = mp
	autossa = true
	_ajo_t = 0.0
	Sfx.play("torvi", 3.0)
	_aloita_jahti()


## Autosta jalan (F): auto jää hylätyksi propiksi, oma mopo palaa paikalleen. Jahti jatkuu jalan.
## pakko = vauhdista välittämättä (kiinnijäänti, uusi päivä); jalkaan = false: main.gd on jo siirtänyt pelaajan.
func nouse(pakko := false, jalkaan := true) -> void:
	if not autossa or _auto == null:
		return
	if not pakko and absf(_auto.speed) > 3.0:
		game._show_message("Hidasta ensin!", 1.2)
		return
	autossa = false
	var tr: Transform3D = _auto.global_transform
	var ulos: Vector3 = tr * Vector3(-1.7, 0.3, -0.1)
	var mt: Node3D = game.mopo_trip
	var lt: Transform3D = mt.global_transform.affine_inverse() * tr
	_hylkaa(mt, lt, Callable(mt.world, "h"))
	_auto.set_car(false)
	_auto.transform = _koti
	_auto.velocity = Vector3.ZERO
	if jalkaan:
		_jalkaan_vaala(ulos, tr.basis.get_euler().y)
	_auto = null
	if tahdet > 0 and not pakko:
		game._show_message("Jalan karkuun! Roivainen on yhä perässä.", 2.5)


func _jalkaan_vaala(at: Vector3, yaw: float) -> void:
	var w: CharacterBody3D = game.walker_out
	w.global_position = at
	w.global_rotation.y = yaw
	w.velocity = Vector3.ZERO
	w.speed = 0.0
	w.visible = true
	w.process_mode = Node.PROCESS_MODE_INHERIT
	w.controls_enabled = true
	w.set_carrying(game.beers > 0)
	game.mopo_trip.set_on_foot(w)
	game._mopo_follow(w)
	game._mopo_dry = w.global_position


## Hylätty auto: staattinen kappale samalla värillä ja muodolla, maassa kiinni.
func _hylkaa(parent: Node3D, tr: Transform3D, ground: Callable) -> void:
	var body := StaticBody3D.new()
	parent.add_child(body)
	var p := tr.origin
	body.transform = Transform3D(Basis(Vector3.UP, tr.basis.get_euler().y), Vector3(p.x, ground.call(p.x, p.z), p.z))
	body.add_child(B.box_shape(Vector3(1.8, 1.4, 4.2), Vector3(0, 0.85, 0)))
	if _van:
		Vehicles.van(body, _vari)
	else:
		Vehicles.henkiloauto(body, _malli, _vari)
	body.set_meta("hylatty_auto", true)
	_hylatyt.append(body)


# --- Kuski ----------------------------------------------------------------------------------------------------

const KUSKI_HUUDOT := ["HEI! MUN AUTO!", "Haloo?! Mun auto vietiin! Joo, ihan just!"]


var _ovi_kuski := OVI


func _kuski_ulos(tr: Transform3D) -> void:
	_poista_kuski()
	var parent: Node3D = game.mopo_trip
	_kuski = Looks.make(parent, KUSKI_LOOK)
	var door: Vector3 = tr * (_ovi_kuski + Vector3(-0.15, 0, 0))
	_kuski_dir = (tr.basis * Vector3(-1, 0, 0.6)).normalized()
	_kuski_dir.y = 0.0
	_kuski.global_position = door
	_kuski.rotation.y = B.yaw_to(_kuski_dir)
	_kuski.play("Sprint", 0.1)
	_kuski_kupla = B.bubble(_kuski, Vector3(0, 2.05, 0), Color(1.0, 0.95, 0.85))
	_kuski_kupla.text = KUSKI_HUUDOT[0]
	_kuski_t = KUSKI_T
	_maahan(_kuski)


func _kuski_tick(delta: float) -> void:
	if _kuski == null or not is_instance_valid(_kuski):
		return
	_kuski_t -= delta
	if _kuski_t <= 0.0:
		_poista_kuski()
		return
	if _kuski_t > KUSKI_T - 3.0:
		_kuski.global_position += _kuski_dir * 4.5 * delta  # juoksee kauemmas
		_maahan(_kuski)
	elif _kuski_kupla.text == KUSKI_HUUDOT[0]:
		_kuski_kupla.text = KUSKI_HUUDOT[1]
		_kuski.play("Idle_Talking", 0.3)
		var to: Vector3 = game.player.global_position - _kuski.global_position
		_kuski.rotation.y = B.yaw_to(Vector3(to.x, 0, to.z))


func _maahan(n: Node3D) -> void:
	var l: Vector3 = n.position
	n.position.y = game.mopo_trip.world.h(l.x, l.z)


func _poista_kuski() -> void:
	if _kuski != null and is_instance_valid(_kuski):
		_kuski.queue_free()
	_kuski = null
	_kuski_kupla = null


# --- Tähdet ja jahti -------------------------------------------------------------------------------------------

func _lisaa(n: int, syy: String) -> void:
	var ennen := tahdet
	tahdet = clampi(tahdet + n, 0, MAX_TAHDET)
	_piilo_t = 0.0
	_pudotus_t = 0.0
	if tahdet > ennen:
		Sfx.palaute("vaara")
		if syy != "":
			game._show_message(syy, 2.0)
	_paivita_jahtaaja()


func _aloita_jahti() -> void:
	tahdet = MAX_TAHDET  # superäkäinen jahtaaja: viisi tähteä heti (Roivainen 1,5 × nopeudella)
	_piilo_t = 0.0
	_pudotus_t = 0.0
	_kumi_t = 0.0
	_luo_roivainen()
	game._show_message("AUTO KAAPATTU! Kuski soitti poliisille.\nRoivainen on SUPERÄKÄINEN ja lähti perään viidellä tähdellä. Pakoon!", 3.5)
	_paivita_jahtaaja()


## Kova törmäys (pelaajan auto päin seinää): +1 tähti.
func _on_kolari() -> void:
	if not autossa or tahdet <= 0 or _tormays_t > 0.0:
		return
	_tormays_t = TORMAYS_VALI
	_lisaa(1, "RYSÄYS! Lisää tähtiä.")


## Liikenneautot: ne eivät ole fysiikassa pelaajan kanssa (collision_layer 0), joten kolari tarkistetaan tässä.
## Päällekkäin = liikenneauto pysähtyy ja pelaajan vauhti katkeaa; kova vauhtiero = kova törmäys.
func _kolarit(delta: float) -> void:
	_tormays_t = maxf(0.0, _tormays_t - delta)
	if _auto == null:
		return
	var inv: Transform3D = _auto.global_transform.affine_inverse()
	var fwd: Vector3 = -_auto.global_transform.basis.z
	for c in _liikenne():
		var l: Vector3 = inv * c.global_position
		if absf(l.x) > 1.9 or absf(l.z) > 4.3:
			continue
		var cf: Vector3 = -c.global_transform.basis.z
		var rel: float = (fwd * _auto.speed - cf * c._speed).length()
		c._speed = 0.0
		if rel > KOLARI_NOPEUS and absf(_auto.speed) > 4.0:  # pelaaja ajoi päin (ei, kun liikenne tönäisee seisovaa)
			Sfx.play("punch_heavy", 0.0, 0.6)
			Sfx.play("glass", -6.0, 0.9)
			_auto.speed *= 0.3
			if tahdet > 0 and _tormays_t <= 0.0:
				_tormays_t = TORMAYS_VALI
				_lisaa(1, "KOLARI! Lisää tähtiä.")
		elif l.z * signf(_auto.speed) < 0.0:
			_auto.speed = clampf(_auto.speed, -2.0, 2.0)  # puskee toista autoa: ei ajeta läpi


## Jahtaaja (Roivainen) seuraa tähtiä: vauhti, näkyvyys, kuminauha ja pako.
func _jahti(delta: float) -> void:
	if _roivainen != null and is_instance_valid(_roivainen) and _roivainen.vaala != game.mopo_trip.world:
		_luo_roivainen()  # kartta vaihtui rajalla kesken jahdin: vanhan kartan tie ja maasto eivät päde uudella
	var ajajat := _jahtaajat()
	nakyy = false
	for a in ajajat:
		if _nakee(a):
			nakyy = true
	if nakyy:
		_piilo_t = 0.0
		_pudotus_t = 0.0
	else:
		_piilo_t += delta
		if _piilo_t >= tahdet * PIILO_PER_TAHTI:
			_pudotus_t += delta
			if _pudotus_t >= PUDOTUS:
				_pudotus_t = 0.0
				tahdet -= 1
				if tahdet <= 0:
					_lopeta_jahti(true)
					return
	_paivita_jahtaaja()
	_kumi_t -= delta
	if tahdet >= KUMI_TAHDET and _kumi_t <= 0.0:
		for a in ajajat:
			if a.global_position.distance_to(game.player.global_position) > KUMI_R:
				_kumilla(a)
				_kumi_t = KUMI_VALI


func _jahtaajat() -> Array:
	var out: Array = []
	if _roivainen != null and is_instance_valid(_roivainen):
		out.append(_roivainen)
	return out


func _nakee(a: Node3D) -> bool:
	var p: Vector3 = game.player.global_position
	if a.global_position.distance_to(p) > NAKO_R:
		return false
	var ex: Array[RID] = [(a as CollisionObject3D).get_rid(), (game.player as CollisionObject3D).get_rid()]
	return B.line_of_sight(a, a.global_position + Vector3.UP * 1.3, p + Vector3.UP, ex)


## Kuuma vaihe (ei vielä piilossa tarpeeksi kauan): jahtaaja tietää, missä pelaaja on (kuten radiolla).
func _kuuma() -> bool:
	return tahdet > 0 and _piilo_t < tahdet * PIILO_PER_TAHTI


func _paivita_jahtaaja() -> void:
	var heat: float = HEAT[clampi(tahdet, 0, MAX_TAHDET)]
	if _roivainen != null and is_instance_valid(_roivainen):
		_roivainen.heat_mult = heat
		_roivainen.active = _kuuma() or nakyy
		_roivainen.target = game.player


func _on_kiinni_poliisi() -> void:
	if game.state != "ulkona" or tahdet <= 0:
		return
	_lopeta_jahti(false)
	nouse(true)
	game._rikos_loppu("pidatys", "Autovarkaus: Roivainen pysäytti varastetun auton.")


func _luo_roivainen() -> void:
	_poista_roivainen()
	var mt: Node3D = game.mopo_trip
	_roivainen = RoivainenAuto.new()
	_roivainen.vaala = mt.world
	_roivainen.line = mt._line
	_roivainen.target = game.player
	mt.add_child(_roivainen)
	_roivainen.caught.connect(_on_kiinni_poliisi)
	var lp: Vector3 = mt.to_local(game.player.global_position)
	var ni: Array = mt.world.nearest(lp)
	var i: int = ni[0] if ni[0] >= 0 else mt._sample
	# 70 näytettä (140 m) taaksepäin tai eteenpäin, kumpi mahtuu tielle.
	var back := i - 70 if i - 70 > 2 else i + 70
	_roivainen.place_at(float(back), 1 if back < i else -1)


func _poista_roivainen() -> void:
	if _roivainen != null and is_instance_valid(_roivainen):
		_roivainen.queue_free()
	_roivainen = null


## Kuminauha: kaukana oleva jahtaaja näkymättömiin pelaajan lähelle (tieverkon solmu, mieluiten kameran takana).
func _kumilla(a: Node3D) -> void:
	if a != _roivainen:
		return
	var mt: Node3D = game.mopo_trip
	var ni: Array = mt.world.nearest(mt.to_local(game.player.global_position))
	if ni[0] < 0:
		return
	var i: int = ni[0]
	var back := i - 40 if i - 40 > 2 else i + 40
	_roivainen.place_at(float(back), 1 if back < i else -1)


func _lopeta_jahti(pako: bool) -> void:
	tahdet = 0
	nakyy = false
	_piilo_t = 0.0
	_pudotus_t = 0.0
	_poista_roivainen()
	if pako:
		pakoja += 1
		game.tilat.add("stressi", 0.15)
		game._show_message("PÄÄSIT KARKUUN! Tähdet sammuivat.", 3.0)


## Kaikki pois: auto, jahti, kuski ja hylätyt autot (uusi päivä ja lataus).
func nollaa() -> void:
	if autossa:
		nouse(true, false)
	autossa = false
	_lopeta_jahti(false)
	_poista_kuski()
	for h in _hylatyt:
		if is_instance_valid(h):
			h.queue_free()
	_hylatyt.clear()
	_pidetty = null
	if _hud != null:
		_hud.tahdet = 0


func aamu(_at_m: bool) -> String:
	nollaa()
	kaappaukset = 0
	pakoja = 0
	return ""


func load_from(_cfg: ConfigFile) -> void:
	nollaa()


func riskit() -> Dictionary:
	if kaappaukset == 0 and tahdet == 0:
		return {}
	var rivit: Array = []
	if tahdet > 0:
		rivit.append("Jahti päällä: %d/5 tähteä, perässä Roivainen." % tahdet)
	rivit.append("Kaapattuja autoja tänään: %d. Karkuun päästy: %d." % [kaappaukset, pakoja])
	rivit.append("Tähti tulee 25 s ajosta ja kolarista. Piiloon (ei näköyhteyttä), niin tähdet sammuvat.")
	return {"otsikko": "Takaa-ajo", "rivit": rivit}


# --- Testi: aja.sh scene riskit --riski=autovarkaus --arg=vaala --------------------------------------------------

var _vikoja := 0
var _aika := 0.0  # pelin aika testissä (s)


func _vika(t: String) -> void:
	_vikoja += 1
	print("TESTI VIKA autovarkaus: " + t)


func _tf(n: int) -> void:
	for i in n:
		if game.state != "cutscene":
			game.clock_min = 12.0 * 60.0
		await game.get_tree().process_frame
		_aika += game.get_process_delta_time()


## Odottaa pelin aikaa s sekuntia (tai kunnes ehto täyttyy); palauttaa kuluneen ajan.
func _odota(s: float, ehto := Callable()) -> float:
	var t0 := _aika
	while _aika - t0 < s:
		await _tf(1)
		if ehto.is_valid() and ehto.call():
			break
	return _aika - t0


func _kuva(suffix: String) -> void:
	var path := "user://riskit_autovarkaus%s.png" % suffix
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			path = a.substr(7).replace(".png", "_autovarkaus%s.png" % suffix)
	await _tf(3)
	await load("res://tools/testit/ruutu.gd").kuva(game, path)  # myös --nopea-ajossa
	print("AUTOVARKAUS kuva " + path)


## Lähikuva omalla kameralla kohteesta at suunnasta dir (maailman kehys), etäisyys dist.
func _lahikuva(suffix: String, at: Vector3, dir: Vector3, dist: float) -> void:
	var prev: Camera3D = game.get_viewport().get_camera_3d()
	var cam := Camera3D.new()
	game.add_child(cam)
	cam.fov = 45.0
	cam.global_position = at + dir.normalized() * dist
	cam.look_at(at, Vector3.FORWARD if absf(dir.normalized().y) > 0.9 else Vector3.UP)
	cam.make_current()
	await _kuva(suffix)
	cam.queue_free()
	if prev != null:
		prev.make_current()


func _paina(action: String) -> void:
	# Tapahtumana (ei action_press): painallus näkyy seuraavan ruudun is_action_just_pressed-tarkistuksissa.
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await game.get_tree().process_frame
	await game.get_tree().process_frame
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
	await game.get_tree().process_frame


func _tila(t: String) -> void:
	print("AUTOVARKAUS %s: autossa %s tähdet %d näkyy %s piilo %.1f, pelaaja %s, roivainen %s" % [
		t, autossa, tahdet, nakyy, _piilo_t, "mopo/auto" if _vaala() and game.player == game.mopo_trip.mopo else "jalan",
		_roivainen != null and is_instance_valid(_roivainen)])


func testi(_arg: String) -> void:
	_vikoja = 0
	await _testi_vaala()
	print("AUTOVARKAUS testi valmis, %d vikaa" % _vikoja)


## Kartan vaihto kesken jahdin (raja B) ja takaisin: Roivainen tulee perässä uuden kartan tielle.
func _testi_raja(mt: Node3D, mp: Node3D) -> void:
	var kotona: Transform3D = mp.transform
	for alue: String in ["vaala", "neittava"]:
		var w: Node3D = mt.world_node(alue)
		if alue == "vaala":
			var i: int = w.nearest(w.siitari_door)[0]
			mp.position = w.road_pos(maxi(i, 100)) + Vector3.UP * 0.4
		else:
			mp.transform = kotona
		mp.velocity = Vector3.ZERO
		mt.set_world(alue)
		await _tf(4)
		if _roivainen == null or not is_instance_valid(_roivainen):
			_vika("raja %s: jahti päättyi" % alue)
			return
		var rp: Vector3 = _roivainen.position
		var ero: float = rp.y - w.h(rp.x, rp.z)
		var tielle: float = w.nearest(rp)[1]
		print("AUTOVARKAUS raja %s: Roivainen %.0f m päässä, %.2f m maasta, %.1f m tiestä" % [alue, rp.distance_to(mp.position), ero, tielle])
		if _roivainen.vaala != w or absf(ero) > 1.0 or tielle > 6.0 or rp.distance_to(mp.position) > 250.0:
			_vika("raja %s: Roivainen ei ole uuden kartan tiellä" % alue)


func _testi_vaala() -> void:
	if game.player != game.walker_out:
		game._toggle_mount()
	game._start_mopo()
	var mt: Node3D = game.mopo_trip
	await _tf(20)
	var vl: Node3D = mt.world
	var mp: CharacterBody3D = mt.mopo
	# Mopo tielle mökiltä (näyte 60), jalan viereen.
	var i0 := 60
	var rd: Vector3 = vl.road_dir(i0)
	mp.position = vl.road_pos(i0) + rd.cross(Vector3.UP) * 1.6 + Vector3(0, 0.6, 0)
	mp.rotation.y = atan2(-rd.x, -rd.z)
	await _tf(5)
	game._mopo_dismount()
	await _tf(5)
	var koti: Transform3D = mp.transform
	var c: Node3D = mt._cars[0]
	for o in mt._cars:
		if o != c:
			o.set_line_t(float(mt._line.size() - 10), 1)
	c.set_line_t(float(i0 + 12), -1)
	c._speed = 0.0
	c._place_on_line(0.0)
	await _tf(3)
	var door: Vector3 = c.global_transform * _ovi(c)
	var lw: Vector3 = mt.to_local(door)
	game.walker_out.global_position = mt.to_global(Vector3(lw.x, vl.h(lw.x, lw.z) + 0.3, lw.z))
	await _odota(1.0)
	print("AUTOVARKAUS Vaala ovella: vihje '%s', auto %.2f m/s" % [game._hint.text, c._speed])
	if game._hint.text != "[E] Kaappaa auto":
		_vika("Vaala: vihje '%s'" % game._hint.text)
	await _kuva("_vaala_ovella")
	await _paina("interact")
	await _tf(3)
	_tila("Vaala kaappaus")
	if not autossa or not mp.car or game.player != mp or _roivainen == null:
		_vika("Vaala: kaappaus")
	await _kuva("_vaala_kaappaus")
	if _roivainen == null:
		return  # kaappaus ei alkanut: vika on jo kirjattu, loppua ei voi mitata
	# Roivaisen lähestyminen ja nopeus: enintään 6 s tai kunnes 20 m päässä. Pelaaja seisoo paikallaan, joten 5 tähden
	# Roivainen (n. 74 m:stä) ehtisi muuten pidättää hänet jo n. 4 s:ssa, jolloin jahti päättyy ja _roivainen on null.
	var d0: float = _roivainen.global_position.distance_to(mp.global_position)
	var d1 := d0
	var rmax := 0.0
	var t0 := _aika
	while _aika - t0 < 6.0 and d1 > 20.0:
		await _tf(1)
		if _roivainen == null or not is_instance_valid(_roivainen):
			break
		rmax = maxf(rmax, _roivainen._speed)
		d1 = _roivainen.global_position.distance_to(mp.global_position)
	if _roivainen == null or not is_instance_valid(_roivainen):
		_vika("Vaala: Roivainen pidätti ennen kuin lähestyminen mitattiin")
		return
	print("AUTOVARKAUS Roivainen %.0f m -> %.0f m (%.1f s), nopeus %.1f m/s (%.1f × %.3f)" % [d0, d1, _aika - t0, rmax,
		RoivainenAuto.SPEED, _roivainen.heat_mult])
	if d1 >= d0:
		_vika("Roivainen ei lähesty")
	var fwd: Vector3 = -mp.global_basis.z
	_roivainen.process_mode = Node.PROCESS_MODE_DISABLED  # paikallaan kuvan ajan
	var ci: int = vl.nearest(mp.position)[0]
	var cdir: int = 1 if vl.road_dir(ci).dot(-mp.global_basis.z) > 0.0 else -1
	_roivainen.place_at(float(ci - cdir * 12), cdir)  # 24 m takana tiellä, kaistalla ja maaston kallistuksella
	await _tf(6)
	await _kuva("_vaala_roivainen_peli")
	# Kamera kaapatun auton edessä katsoo taaksepäin: auto ja perässä tuleva Roivainen samassa kuvassa.
	await _lahikuva("_vaala_roivainen", mp.global_position - fwd * 11.0 + Vector3.UP, fwd * 1.0 + mp.global_basis.x * 0.3 + Vector3.UP * 0.3, 20.0)
	var rp: Vector3 = _roivainen.global_position + Vector3(0, 0.8, 0)
	await _lahikuva("_roivainen_sivulta", rp, _roivainen.global_basis * Vector3(1, 0.25, -0.5), 7.0)
	_roivainen.process_mode = Node.PROCESS_MODE_INHERIT
	await _testi_raja(mt, mp)
	if _roivainen == null or not is_instance_valid(_roivainen):
		return
	# Kiinni: pidätys, mopo takaisin paikalleen.
	_roivainen.position = mt.to_local(mp.global_position + fwd * 2.0)
	await _odota(3.0, func() -> bool: return game.state == "cutscene")
	print("AUTOVARKAUS Vaala kiinni: tila %s, mopo kotona %.2f m, car %s" % [game.state, mp.transform.origin.distance_to(koti.origin), mp.car])
	if game.state != "cutscene" or mp.car or mp.transform.origin.distance_to(koti.origin) > 1.0:
		_vika("Vaala: Roivaisen kiinniotto")
	await _odota(2.0)
	await _kuva("_vaala_kiinni")
