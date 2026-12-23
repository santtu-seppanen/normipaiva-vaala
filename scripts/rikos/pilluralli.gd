extends "res://scripts/rikos/osa.gd"
## Kajaanin pilluralli (#16): iltaisin klo 18–24 nuoret ajelevat tuunatuilla autoilla keskustan kierrosta (Kauppakatu,
## Kirkkokatu, Pohjolankatu, Lönnrotinkatu; kajaani.gd pilluralli_reitti) ja kokoontuvat Raatihuoneentorin parkkiin
## Kauppakatu 30:n liiketalon eteen (kajaani.gd _plan_pilluralli) luukuttamaan 90-luvun musiikkia. Lähteet ja tulkinnat:
## docs/pelin-sisalto.md "Pilluralli".
## Autot on tuunattu ammattikoulun taidoilla ja pienellä budjetilla (Vehicles.tuunaa): hattuhyllyllä isot bassot,
## itse tehty spoileri, tuulilasin nauha, kylkiraita, lisävalot, pohjamaalilaikku. Muuhun ei raha riitä.
## Kulku: porukka (keksitty Jarno ja kaverit, alaikäisiä) pyytää hakemaan kymppikassin kaupasta ja antaa rahat (KASSI_RAHAT).
## Kauppakatu 30:n kaupasta (ovi parkin puolella, kohde "pk_kauppa", auki 9–21) ostetaan kymppikassi (KASSI_HINTA,
## loput rahat jää pelaajalle). Kassi Jarnolle: palkaksi kaksi pulloa olutta (beers += 2). Sen jälkeen porukka pyytää
## takapenkille: kyyti on kierros oikeilla kaduilla (Volvo, pelaaja takapenkillä, radiosta ysäribiisi) ja päättyy
## takaisin parkkiin, kello +KYYTI_MIN. Kassin voi hakea kerran päivässä, kyyti kerran päivässä kassin jälkeen.
## Perjantaina ja lauantaina kierrosta ajaa kolme autoa, muina iltoina kaksi.
## Kehys: juuri (root) on autorivin keskikohdassa, +Z = suunta liiketalosta parkkiin (autojen keula), autot riviin X:n
## suuntaan, perät kohti liiketaloa, porukka perien takana.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Ote := preload("res://scripts/ote.gd")
const Vehicles := preload("res://scripts/vehicles.gd")
const TrafficCar := preload("res://scripts/traffic_car.gd")
const Headphones := preload("res://scripts/headphones.gd")

const AUKI := Vector2(18 * 60, 0)  # 18–24 (loppu ennen alkua = puoleenyöhön)
const VIIKONLOPPU := [4, 5]  # pe ja la: enemmän autoja kierroksella
const KASSI_HINTA := 19.9  # kymppikassi keskiolutta (kutonen 12,90 mk, BEER_PRICE)
const KASSI_RAHAT := 20.0  # porukka antaa kaksikymppisen
const PALKKA_PULLOT := 2
const KYYTI_MIN := 40.0
const KYYTI_S := 75.0  # kyydin kesto enintään (s), kierros noin 1 km
const KYYTI_NOPEUS := 10.0  # 36 km/h: pilluralli ajetaan hiljaa, että näkee ja näkyy
const RISTEILY_NOPEUS := 8.5
const PUHE_R := 2.6
const NAKYY_R := 260.0
const BASSO_HZ := Vector2(35.0, 120.0)

## Autot rivissä (juuren kehys): malli, väri, tuunauksen variantti (Vehicles.TUUNAUS_NAUHAT jne.), x.
## Keskimmäinen Volvo on Jarnon auto, jolla kyyti ajetaan.
const RIVI := [
	{"malli": "saab", "vari": Color(0.07, 0.07, 0.08), "variant": 1, "x": -3.1},
	{"malli": "volvo", "vari": Color(0.42, 0.05, 0.06), "variant": 2, "x": 0.0},
	{"malli": "lada", "vari": Color(0.86, 0.8, 0.55), "variant": 3, "x": 3.1},
]
## Kierroksen autot: malli, väri, variantti.
const RISTEILIJAT := [
	{"malli": "saab", "vari": Color(0.78, 0.78, 0.8), "variant": 0},
	{"malli": "lada", "vari": Color(0.12, 0.3, 0.55), "variant": 4},
	{"malli": "volvo", "vari": Color(0.05, 0.25, 0.12), "variant": 1},
]

## Porukka: 90-luvun nuoriso (tuulipuvut, farkut, jakkupuku-takit, lippikset), keksityt nimet. Jarno on johtaja.
const JARNO := {"kuka": "jarno", "shirt": Color(0.1, 0.1, 0.12), "pants": Color(0.22, 0.3, 0.5), "jeans": true, "shoes": Color(0.92, 0.92, 0.9),
	"shoe": "lenkkari", "hair": "Hair_SimpleParted", "hair_color": Color(0.32, 0.22, 0.12), "height": 1.78, "bulk": -0.6}
const PORUKKA := [
	{"model": "female", "shirt": Color(0.85, 0.2, 0.5), "pants": Color(0.12, 0.12, 0.15), "shoes": Color(0.95, 0.95, 0.95), "shoe": "lenkkari",
		"hair": "Hair_Long", "hair_color": Color(0.85, 0.7, 0.4), "height": 1.64, "bulk": -0.7},
	{"shirt": Color(0.75, 0.75, 0.78), "pants": Color(0.1, 0.35, 0.5), "shoes": Color(0.9, 0.9, 0.9), "hair": "Hair_Buzzed",
		"hair_color": Color(0.8, 0.68, 0.45), "height": 1.75, "bulk": -0.6, "tracksuit": {"a": Color(0.1, 0.35, 0.55), "b": Color(0.85, 0.85, 0.85)}},
	{"model": "female", "shirt": Color(0.2, 0.45, 0.75), "pants": Color(0.25, 0.32, 0.5), "jeans": true, "shoes": Color(0.15, 0.15, 0.15),
		"shoe": "lenkkari", "hair": "Hair_Long", "hair_color": Color(0.2, 0.12, 0.07), "height": 1.62, "bulk": -0.7},
	{"shirt": Color(0.55, 0.1, 0.1), "pants": Color(0.18, 0.18, 0.2), "shoes": Color(0.2, 0.2, 0.2), "shoe": "lenkkari",
		"hair": "Hair_Buzzed", "hair_color": Color(0.15, 0.1, 0.07), "height": 1.8, "bulk": -0.65},
]
## Porukan paikat (juuren kehys, perien takana) ja animaatiot; lippis ja pullo.
const PAIKAT := [
	[Vector3(0.9, 0, -3.4), "Idle_Talking"],  # Jarno Volvon perän takana
	[Vector3(-0.6, 0, -4.4), "Idle_Talking"],
	[Vector3(0.6, 0, -5.4), "Idle"],
	[Vector3(-1.9, 0, -3.6), "Idle"],
	[Vector3(2.2, 0, -4.6), "Idle_Talking"],
]
const PULLO := [false, true, true, false, true]
const LIPPIS := [false, false, true, false, true]

const HELLO_EKA := "No moro! Jarno. Toi viininpunanen Volvo on mun. Kuuntele, ku takahyllyllä on kakssataa wattia. Kuulit varmaan jo Kauppakadulle asti."
const HELLO := ["No moro taas! Kierros on ajettu jo varmaan viiskyt kertaa tänään.", "Terve! Basso potkii, kuulitsä?",
	"Moro. Kytät ei oo vielä käyny. Ne tulee yhentoista jälkeen."]
const PYYNTO := "Kuule, sä näytät täysi-ikäseltä. Haetsä meille kymppikassin tosta kaupasta? Me ei saada ostaa. Tässä kakskymppiä, ja saat kaks pulloa palkaks."
const PYYNTO_KIINNI := "Harmi, kauppa meni jo kiinni. Ois tarvinnu kymppikassin. Tuu huomenna aikasemmin, ennen yheksää."
const ODOTTAA := ["Kauppa on just tossa, liiketalon ovi parkin puolella. Kymppikassi, ei mitään muuta.",
	"Ootko jo hakenu? Kassi, kymmenen pulloa. Me oottaa tässä."]
const KIITOS := "Jes! Kymppikassi! Tässä sun palkka, kaks pulloa. Hei, lähetkö kierrokselle? Takapenkillä on tilaa."
const KUTSU := ["Hyppää takapenkille! Mennään kierros. Kauppakatu, Kirkkokatu, Pohjolankatu ja takas.",
	"Tuu kyytiin! Mikko vaihtaa vasemmalle puolelle, sä saat ikkunapaikan."]
const KYYTI_TEHTY := "Kierros ajettu! Mennään kohta uusiks, mut bensa pitää säästää. Huomenna taas."
const LINES := [
	"Spoileri on tehty koulun metallipajassa. Opettaja luuli, että se on kottikärryjen osa.",
	"Takahyllyllä on kakssataa wattia. Vahvistin on lainassa Mikon isoveljeltä. Se ei tiiä.",
	"Kauppakatu, Kirkkokatu, Pohjolankatu, Lönnrotinkatu. Ja uusiks. Ja uusiks.",
	"Bensa maksaa, mut mitäs muutakaan täällä tekis. Kotona äiti kattoo Kauniita ja rohkeita.",
	"Lisävalot on Lada Samaran romusta. Ne toimii, jos vähän koputtaa.",
	"Tuulilasin nauha piti tilata Oulusta. Kesti kolme viikkoo.",
	"Saabissa on enemmän ruostetta ku peltiä, mut basso soi.",
	"Kytät tulee yhentoista jälkeen. Sit lähetään Huparille tai Onnelaan.",
	"Kaikki parhaat biisit on kasetilla. Radiosta nauhotettu, alussa on juontajan ääni.",
	"Ladassa ei oo ku kolme vaihetta, mut ei tällä vauhilla tarvikkaan.",
]
## Kyydin repliikit (juttelukupla autossa); %s = soiva biisi.
const KYYTI_LINES := ["Jarno: \"Laitetaan tää kovemmalle!\"", "(Radiosta: %s. Basso jyskää takahyllyllä.)",
	"Sanna: \"Moikataan noita Saabissa!\"", "Mikko: \"Kauppakatu on taas täynnä. Kaikki ajaa samaa kierrosta.\"",
	"Jarno: \"Kato, Pitkän Tanelin terassilla on tyttöjä. Hiljaa ohi.\"", "(Ikkunat auki, kalja kädessä, ysärihitti soi.)",
	"Jarno: \"Pohjolankadulla saa vähän kiihdyttää.\"", "Sanna: \"Tää on parasta koko viikossa.\""]

var tavattu := false
var rahat := false  # porukan rahat taskussa, kassi hakematta
var kassi := false  # kymppikassi ostettu, viemättä
var kassi_day := -1  # päivä, jona kassi vietiin
var kyyti_day := -1
var kyydit := 0

var _k: Node3D  # kajaani.gd
var _root: Node3D
var _autot: Array = []  # parkin autot [{"node", "body", "layer", "kaiuttimet"}]
var _porukka: Array = []  # hahmot (0 = Jarno)
var _kupla: Label3D
var _risteilijat: Array = []
var _musa: AudioStreamPlayer3D
var _bus_idx := -1
var _pumppu := 0.0
var _pumppu_max := 0.001
var _kyydissa := false
var _kyyti_auto: Node3D  # testin lähikuvat
var _on := false
var _on_kierros := false
var _on_vkl := false
var _kam_suunta := Quaternion.IDENTITY  # kyydin kameran pehmennetty suunta ja korkeus
var _kam_y := 0.0
var _deck: Array = []
var _last := -1


func _init() -> void:
	talkers = ["pilluralli", "pk_kassa"]


func paikalla() -> bool:
	return game._between(game.clock_min, AUKI)


func viikonloppu() -> bool:
	return game._weekday() in VIIKONLOPPU


# --- Rakennus ------------------------------------------------------------------------------------------------

## Parkin autot, porukka ja musiikki kajaani.gd:n lapsiksi (kerran, kun Kajaani on rakennettu).
func _rakenna() -> void:
	_k = game.kajaani
	_root = Node3D.new()
	_root.name = "Pilluralli"
	_k.add_child(_root)
	_root.position = _k.pilluralli_spot
	var out: Vector3 = _k.pilluralli_out
	_root.rotation.y = atan2(out.x, out.z)  # juuren +Z = out
	for a: Dictionary in RIVI:
		var body := StaticBody3D.new()
		body.position = Vector3(a.x, 0, 0)
		body.rotation.y = PI  # auton keula (-Z) juuren +Z:aan, perä liiketaloon päin
		_root.add_child(body)
		var lp: Vector3 = _root.transform * body.position  # kajaani.gd:n paikallinen kehys
		body.position.y = _k.h(lp.x, lp.z) - _root.position.y
		Vehicles.henkiloauto(body, a.malli, a.vari)
		var tu: Dictionary = Vehicles.tuunaa(body, a.malli, a.variant)
		body.add_child(B.box_shape(Vector3(1.75, 1.4, 4.5), Vector3(0, 0.75, 0.1)))
		_autot.append({"node": body, "layer": body.collision_layer, "kaiuttimet": tu.kaiuttimet, "malli": a.malli})
	# Porukka perien takana.
	var looks: Array = [JARNO] + PORUKKA
	for i in looks.size():
		var lp: Vector3 = PAIKAT[i][0]
		var ch := Looks.make(_root, looks[i])
		var lk: Vector3 = _root.transform * lp
		ch.position = Vector3(lp.x, _k.h(lk.x, lk.z) - _root.position.y, lp.z)
		var c := Vector3(0, 0, -4.4)
		ch.rotation.y = B.yaw_to(c - lp) if i > 0 else B.yaw_to(Vector3(0, 0, -1))
		ch.play(PAIKAT[i][1], 0.0)
		ch.anim.advance(randf() * 2.0)
		if LIPPIS[i]:
			Looks.add_cap(ch)
		if PULLO[i]:
			Ote.hold(ch, "_r", _pullo(), 0.031, Vector3(0, -0.02, 0), {"pysty": 1.0})  # sylinteriote, pullo pystyssä
		_porukka.append(ch)
	_kupla = B.bubble(_porukka[0], Vector3(0, 2.1, 0))
	# Musiikki Volvon takahyllyltä: kauas kuuluu vain basso (vaimennuksen alipäästö), lähellä koko biisi.
	_musa = AudioStreamPlayer3D.new()
	_musa.stream = Headphones.random_90s()
	_musa.bus = _basso_bus()
	_musa.volume_db = -2.0
	_musa.unit_size = 7.0
	_musa.max_distance = 170.0
	_musa.attenuation_filter_cutoff_hz = 900.0
	_musa.attenuation_filter_db = -36.0
	_musa.position = Vector3(0, 1.2, -1.2)
	_root.add_child(_musa)
	_rakenna_risteilijat()
	_nayta(false, false)


## Kierroksen autot liikenteen autoina (TrafficCar, tuunattu) kierroksen viivalla tasaisin välein.
func _rakenna_risteilijat() -> void:
	var reitti: PackedVector3Array = _k.pilluralli_reitti()
	if reitti.size() < 20:
		return
	var pts: Array = Array(reitti)
	for i in RISTEILIJAT.size():
		var a: Dictionary = RISTEILIJAT[i]
		var car := TrafficCar.new()
		car.tuunattu = a.variant
		car.malli = a.malli
		car.color = a.vari
		car.kuski_look = PORUKKA[(i + 1) % PORUKKA.size()] if i != 1 else JARNO
		car.cruise = RISTEILY_NOPEUS
		car.lane = 1.6
		car.top_level = true
		car.target_fn = _kohde
		car.hit.connect(func() -> void:
			if _k.riding:
				_k._mopo_fall("car")
			_k.car_hit.emit())
		car.line_ended = func(c: Node) -> void: c.set_line_t(1.0, 1)  # kierros jatkuu alusta
		_root.add_child(car)
		car.setup_line(pts, 1.0 + (pts.size() - 3) * float(i) / RISTEILIJAT.size(), 1)
		var mus := AudioStreamPlayer3D.new()
		mus.stream = Headphones.random_90s()
		mus.bus = "Music"
		mus.volume_db = -8.0
		mus.unit_size = 5.0
		mus.max_distance = 110.0
		mus.attenuation_filter_cutoff_hz = 700.0
		mus.attenuation_filter_db = -36.0
		mus.position = Vector3(0, 1.1, 1.2)
		car.add_child(mus)
		_risteilijat.append({"car": car, "mus": mus})


## Liikenteen autojen jarrutuskohde kuten kajaani.gd _build_traffic: mopo tai jalankulkija.
func _kohde() -> Node3D:
	if _k == null:
		return null
	if _k.riding:
		return _k.mopo
	return _k.walker if _k.walker != null and _k.walker.visible else null


## Ruskea olutpullo (0,33 l) käteen: lieriö, olkapää, kaula ja kultainen korkki, keltainen etiketti.
func _pullo() -> Node3D:
	var n := Node3D.new()
	var brown := Color(0.32, 0.17, 0.05)
	B.mesh(n, B.cyl(0.031, 0.031, 0.13, 12), Vector3(0, -0.02, 0), brown)
	B.mesh(n, B.cyl(0.014, 0.031, 0.04, 12), Vector3(0, 0.065, 0), brown)
	B.mesh(n, B.cyl(0.013, 0.013, 0.05, 10), Vector3(0, 0.11, 0), brown)
	B.mesh(n, B.cyl(0.015, 0.015, 0.008, 10), Vector3(0, 0.138, 0), Color(0.85, 0.7, 0.2))
	B.mesh(n, B.cyl(0.0315, 0.0315, 0.06, 12), Vector3(0, -0.02, 0), Color(0.95, 0.85, 0.3))
	return n


## Oma väylä basson mittaukseen (spektrianalysaattori): kaiuttimien kartiot pumppaavat soivan biisin bassoa.
func _basso_bus() -> String:
	var nm := "Pilluralli"
	_bus_idx = AudioServer.get_bus_index(nm)
	if _bus_idx < 0:
		AudioServer.add_bus()
		_bus_idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(_bus_idx, nm)
		AudioServer.set_bus_send(_bus_idx, "Music")
		AudioServer.add_bus_effect(_bus_idx, AudioEffectSpectrumAnalyzer.new())
	return nm


## Parkin autot ja porukka näkyvät NAKYY_R:n päähän, kierroksen autot koko ajan, kun rallia ajetaan (paikalla).
func _nayta(on: bool, kierros: bool) -> void:
	_on = on
	_on_kierros = kierros
	_on_vkl = viikonloppu()
	if _root == null:
		return
	for a: Dictionary in _autot:
		var body: StaticBody3D = a.node
		body.visible = on
		body.collision_layer = int(a.layer) if on else 0
	for ch: Node3D in _porukka:
		ch.visible = on
		ch.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	for r: Dictionary in _risteilijat:
		var car: Node3D = r.car
		var n := _risteilijat.find(r)
		var mukana := kierros and (n < 2 or viikonloppu())
		car.visible = mukana
		car.process_mode = Node.PROCESS_MODE_INHERIT if mukana else Node.PROCESS_MODE_DISABLED
		# Pysäytetty auto pois liikenteen ryhmästä: muuten muut jonottavat näkymättömän auton takana (_follow_speed).
		if mukana and not car.is_in_group(TrafficCar.GROUP):
			car.add_to_group(TrafficCar.GROUP)
		elif not mukana and car.is_in_group(TrafficCar.GROUP):
			car.remove_from_group(TrafficCar.GROUP)
		(r.mus as AudioStreamPlayer3D).playing = mukana
	if _musa != null and _musa.playing != on and _musa.stream != null:
		_musa.playing = on


# --- Logiikka ------------------------------------------------------------------------------------------------

func tick_kajaani(_e: bool) -> void:
	var k: Node3D = game.kajaani
	if k == null or not k.built or k.pilluralli_spot == Vector3.INF:
		return
	if _root == null or not is_instance_valid(_root):
		_rakenna()
	var w: Node3D = k.walker
	var wp: Vector3 = k.mopo.global_position if k.riding else w.global_position
	var kierros := paikalla()
	var on := kierros and _root.global_position.distance_to(wp) < NAKYY_R
	if on != _on or kierros != _on_kierros or _on_vkl != viikonloppu():
		_nayta(on, kierros)
	if not on or _kyydissa:
		return
	_basso()
	w.set_carrying(kassi)
	var jarno: Node3D = _porukka[0]
	var to := wp - jarno.global_position
	to.y = 0.0
	if to.length() < 10.0:
		jarno.global_rotation.y = lerp_angle(jarno.global_rotation.y, B.yaw_to(to), 0.08)
	if game._talk_box.is_open() or k.riding or game._hint.text != "":
		return
	if to.length() < PUHE_R:
		game._talk_hint("pilluralli", jarno, true)


## Basso spektristä (BASSO_HZ): kartiot pumppaavat ja autot nytkähtävät hieman. Huippu normalisoidaan liukuvasti.
func _basso() -> void:
	if _bus_idx < 0 or _musa == null or not _musa.playing:
		return
	var an := AudioServer.get_bus_effect_instance(_bus_idx, 0) as AudioEffectSpectrumAnalyzerInstance
	if an == null:
		return
	var mag := an.get_magnitude_for_frequency_range(BASSO_HZ.x, BASSO_HZ.y).length()
	_pumppu_max = maxf(_pumppu_max * 0.995, mag)
	var p := clampf(mag / maxf(_pumppu_max, 0.0001), 0.0, 1.0)
	p = p * p
	_pumppu = maxf(p, _pumppu * 0.8)
	for a: Dictionary in _autot:
		for c: Node3D in a.kaiuttimet:
			c.scale = Vector3(1.0, 1.0 + _pumppu * 2.5, 1.0)
	var volvo: Node3D = _autot[1].node
	volvo.rotation.x = _pumppu * 0.006  # takahyllyn basso keinuttaa perää


# --- Puhe ----------------------------------------------------------------------------------------------------

func hello(who: String) -> String:
	if who == "pk_kassa":
		return ["Päivää. Kymppikassi? Ne on tossa ovensuussa.", "Iltaa. Pullopalautus on tuolla perällä.",
			"Ootko varma, että ne pojat ulkona ei oo sun? No, ei kuulu mulle."].pick_random()
	if who != "pilluralli":
		return ""
	var eka := not tavattu
	tavattu = true
	game.tilat.first("pilluralli_tavattu", 0.0)
	if not _porukka.is_empty():
		_kupla.text = ""
	if eka:
		return HELLO_EKA
	if kyyti_day == game.day:
		return KYYTI_TEHTY
	if kassi:
		return "Onks toi kymppikassi? Onks se meille?"
	if kassi_day == game.day:
		return KUTSU.pick_random()
	if rahat:
		return ODOTTAA.pick_random()
	return HELLO.pick_random()


func options(who: String, o: Array) -> void:
	if who == "pk_kassa":
		var on: bool = game.is_open("kauppa30")
		o.append(game._opt("pk_osta_kassi", "Kymppikassi keskiolutta (%s mk)" % game._eur(KASSI_HINTA),
			on and not kassi and game.money >= KASSI_HINTA,
			"kassi on jo kädessä" if kassi else ("kauppa sulkeutuu" if not on else "rahat ei riitä"), rahat))
		return
	if who != "pilluralli":
		return
	if kassi:
		o.append(game._opt("pk_anna", "Anna kymppikassi Jarnolle", true, "", true))
	elif kassi_day == game.day and kyyti_day != game.day:
		o.append(game._opt("pk_kyyti", "Hyppää takapenkille kierrokselle (%d min)" % int(KYYTI_MIN), true, "", true))
	elif not rahat and kassi_day != game.day:
		o.append(game._opt("pk_pyynto", "Mitä te täällä?", true, "", game.is_open("kauppa30")))
	o.append(game._opt("pk_juttu", "Kerro autosta."))


func choose(id: String) -> bool:
	if not id.begins_with("pk_"):
		return false
	match id:
		"pk_juttu":
			game._talk_box.reply(_seuraava(), game._talk_options(), "")
		"pk_pyynto":
			if not game.is_open("kauppa30"):
				game._talk_box.reply(PYYNTO_KIINNI, game._talk_options(), "Kauppa on auki 9–21.")
			else:
				rahat = true
				game.money += KASSI_RAHAT  # ei ansio: ostoon annettu raha
				Sfx.play("coin", -6.0)
				game._talk_box.reply(PYYNTO, game._talk_options(), "Jarno antoi %s mk. Rahaa %s mk. Kauppa: Kauppakatu 30, ovi parkin puolella." % [
					game._eur(KASSI_RAHAT), game._eur(game.money)])
		"pk_anna":
			kassi = false
			rahat = false
			kassi_day = game.day
			game.beers += PALKKA_PULLOT
			game.tilat.add("moraali", 0.1)
			game.tilat.first("pilluralli_kassi", 0.3)
			Sfx.nappi("poiminta")
			if game.kajaani != null:
				game.kajaani.walker.set_carrying(false)
			game._talk_box.reply(KIITOS, game._talk_options(), "Palkka: %d pulloa olutta (kannossa %d). T juo." % [PALKKA_PULLOT, game.beers])
		"pk_kyyti":
			game._talk_box.close()
			kyyti()
		"pk_osta_kassi":
			if game.money < KASSI_HINTA or kassi:
				game._talk_box.reply("Ei riitä, valitettavasti.", game._talk_options(), "Rahaa %s mk." % game._eur(game.money))
			else:
				game.money -= KASSI_HINTA
				kassi = true
				Sfx.nappi("poiminta")
				if game.kajaani != null:
					game.kajaani.walker.set_carrying(true)
				game._talk_box.reply("Kymppikassi, %s. Painava on, kanna alhaalta." % game._eur(KASSI_HINTA), game._talk_options(),
					"Kymppikassi −%s mk. Rahaa %s mk. Vie se Jarnolle parkkiin." % [game._eur(KASSI_HINTA), game._eur(game.money)])
	return true


func _seuraava() -> String:
	if _deck.is_empty():
		_deck = range(LINES.size())
		_deck.shuffle()
		if _deck.size() > 1 and _deck[0] == _last:
			_deck.append(_deck.pop_front())
	_last = _deck.pop_front()
	return LINES[_last]


func kajaani_acted(kind: String) -> bool:
	if kind != "pk_kauppa":
		return false
	if not game.is_open("kauppa30"):
		game._show_message(game.closed_text("kauppa30"), 3.0)
		return true
	game._talk_open("pk_kassa", null)
	return true


func tavarat() -> Array:
	if kassi:
		return [["kymppikassi", "Kymppikassi (pojille)", "Kymmenen pulloa keskiolutta Jarnon porukalle Raatihuoneentorin parkkiin."]]
	return []


# --- Kyyti ---------------------------------------------------------------------------------------------------

## Kierros takapenkillä: Jarnon Volvo lähtee parkin vierestä Kauppakadulta, ajaa kierroksen oikeilla kaduilla muun
## liikenteen seassa ja tuo takaisin. Kamera vaihtaa kuvakulmaa; radiosta soi ysäribiisi; E lopettaa aikaisemmin.
func kyyti() -> void:
	var k: Node3D = game.kajaani
	var reitti: PackedVector3Array = k.pilluralli_reitti()
	if reitti.size() < 20 or _autot.size() < 2:
		game._show_message("Volvo ei käynnisty. \"Huomenna uusiks\", Jarno sanoo.", 3.0)
		return
	_kyydissa = true
	var alku_kello: float = game.clock_min
	game.state = "cutscene"
	game._hud.visible = false
	k.busy = true
	var w: Node3D = k.walker
	w.controls_enabled = false
	var ui := _ui()
	await _feidi(ui, 1.0, 0.4)
	w.visible = false
	w.process_mode = Node.PROCESS_MODE_DISABLED
	var parkki: Node3D = _autot[1].node
	parkki.visible = false
	_jarno_nakyy(false)
	if _musa != null:
		_musa.stream_paused = true
	# Lähtö: kierroksen piste, joka on lähimpänä parkkia (Kauppakadun puoli).
	var pts: Array = Array(reitti)
	var i0 := 1
	var bd := INF
	for i in range(1, pts.size() - 2):
		var d: float = (pts[i] as Vector3).distance_to(_root.global_position)
		if d < bd:
			bd = d
			i0 = i
	var car := TrafficCar.new()
	car.tuunattu = int(RIVI[1].variant)
	car.malli = "volvo"
	car.color = RIVI[1].vari
	car.kuski_look = JARNO
	car.cruise = KYYTI_NOPEUS
	car.lane = 1.6
	car.top_level = true
	car.line_ended = func(c: Node) -> void: c.set_line_t(1.0, 1)
	_root.add_child(car)
	car.setup_line(pts, float(i0), 1)
	_kyyti_auto = car
	var istujat := _kyytilaiset(car)
	var kupla := B.bubble(car, Vector3(0, 2.1, 0), Color.WHITE, 1.0, false)
	var cam := Camera3D.new()
	cam.fov = 55.0
	cam.far = 900.0
	k.add_child(cam)
	cam.make_current()
	var path := Headphones.random_90s_path()
	var biisi: String = str(Headphones.TITLES.get(path.get_file().get_basename(), "ysärihitti"))
	Sfx.music_play(0.6, 0.0, path)
	ui.title.text = "PILLURALLI"
	ui.sub.text = "Kauppakatu · Kirkkokatu · Pohjolankatu · Lönnrotinkatu"
	ui.hint.text = "%s Jää kyydistä" % Settings.cap("interact")
	var t := 0.0
	var ajettu := 0.0
	var kierros := (pts.size() - 3) * 2.0
	var prev: Vector3 = car.global_position
	_feidi(ui, 0.0, 0.6)
	while t < KYYTI_S and ajettu < kierros - 20.0:
		await game.get_tree().process_frame
		var dt: float = game.get_process_delta_time()
		t += dt
		ajettu += Vector2(car.global_position.x - prev.x, car.global_position.z - prev.z).length()
		prev = car.global_position
		_kamera(cam, car, t, dt)
		kupla.text = KYYTI_LINES[int(t / 4.0) % KYYTI_LINES.size()].replace("%s", biisi)
		if t > 4.0:
			ui.title.text = ""
			ui.sub.text = ""
		if t > 1.0 and Input.is_action_just_pressed("interact"):
			break
		if B.diag() and Engine.get_process_frames() % 30 == 0:
			print("PK kyyti t %.1f ajettu %.0f auto %s kamera %s kajaani näkyy %s" % [t, ajettu, car.global_position.round(),
				cam.global_position.round(), k.is_visible_in_tree()])
			var fw: Vector3 = -car.global_transform.basis.z
			for o in game.get_tree().get_nodes_in_group(TrafficCar.GROUP):
				if o != car and (o as Node3D).global_position.distance_to(car.global_position) < 25.0:
					var to: Vector3 = (o as Node3D).global_position - car.global_position
					print("PK   lähellä %s tuunattu %d nopeus %.1f edessä %.1f sivulla %.1f suunta %.2f" % [o.name, o.tuunattu, o._speed,
						to.dot(fw), absf(to.dot(fw.cross(Vector3.UP))), (-(o as Node3D).global_transform.basis.z).dot(fw)])
	await _feidi(ui, 1.0, 0.5)
	for ch in istujat:
		(ch as Node3D).queue_free()
	car.queue_free()
	cam.queue_free()
	Sfx.music_stop(1.0)
	parkki.visible = true
	_jarno_nakyy(true)
	if _musa != null:
		_musa.stream_paused = false
	# Takaisin parkkiin Volvon kylkeen.
	var side: Vector3 = _root.global_transform.basis.x
	var at: Vector3 = parkki.global_position + side * 1.5 - _root.global_transform.basis.z * 0.5
	var la: Vector3 = k.to_local(at)
	w.position = Vector3(la.x, k.h(la.x, la.z) + 0.3, la.z)
	w.rotation.y = B.yaw_to(_root.global_transform.basis.z) - k.global_rotation.y
	w.velocity = Vector3.ZERO
	w.process_mode = Node.PROCESS_MODE_INHERIT
	w.visible = true
	w.controls_enabled = true
	w.activate_camera()
	k.busy = false
	k.block_interact()
	game.clock_min = fmod(alku_kello + KYYTI_MIN, 1440.0)
	kyyti_day = game.day
	kyydit += 1
	for s in ["moraali", "stressi", "vireys"]:
		game.tilat.ensure(s)
	game.tilat.add("moraali", 0.3)
	game.tilat.add("stressi", 0.2)
	game.tilat.add("vireys", -0.1)
	game.tilat.first("pilluralli_kyyti", 0.5)
	game.state = "in_kajaani"
	game._hud.visible = true
	_kyydissa = false
	await _feidi(ui, 0.0, 0.5)
	ui.layer.queue_free()
	game._show_message("Kierros ajettu, kello %s. Korvissa soi vielä basso. Tilat: moraali +0,30, stressi +0,20, vireys −0,10." % game._hhmm(game.clock_min), 4.5)
	game._save_game()


## Jarno parkissa piiloon kyydin ajaksi (hän ajaa).
func _jarno_nakyy(on: bool) -> void:
	if _porukka.is_empty():
		return
	(_porukka[0] as Node3D).visible = on
	(_porukka[1] as Node3D).visible = on


## Kyytiin: Sanna etupenkille, pelaaja vasemmalle takapenkille ja Mikko oikealle. Palauttaa hahmot.
func _kyytilaiset(car: Node3D) -> Array:
	var out: Array = []
	var sanna := Looks.make(car, PORUKKA[0])
	sanna.play("Sitting_Idle", 0.0)
	Vehicles.istuta(sanna, "volvo", "etu")
	out.append(sanna)
	var hero := Looks.make(car, Looks.player())
	Looks.add_cap(hero)
	hero.play("Sitting_Idle", 0.0)
	Vehicles.istuta(hero, "volvo", "taka_v")
	out.append(hero)
	var mikko := Looks.make(car, PORUKKA[1])
	mikko.play("Sitting_Idle", 0.0)
	Vehicles.istuta(mikko, "volvo", "taka_o")
	out.append(mikko)
	return out


## Kuvakulmat vuorotellen (8 s kukin): takaa yläviistosta, kyljestä takaikkunan kohdalta (pelaaja takapenkillä),
## edestä (tuulilasin nauha ja kuski) ja takaa matalalta (spoileri ja hattuhyllyn kaiuttimet).
## Suunta ja korkeus seuraavat autoa pehmeästi: auto kääntyy reitin pisteissä kerralla useita asteita, eikä kuva saa nykäistä.
func _kamera(cam: Camera3D, car: Node3D, t: float, dt: float) -> void:
	var p: Vector3 = car.global_position
	var vaihto := fmod(t, 8.0) < dt * 1.5 or t < dt * 1.5  # kuvakulma vaihtuu: suoraan uuteen paikkaan
	var suunta := car.global_basis.get_rotation_quaternion()
	_kam_suunta = suunta if vaihto else _kam_suunta.slerp(suunta, 1.0 - exp(-5.0 * dt)).normalized()
	_kam_y = p.y if vaihto else lerpf(_kam_y, p.y, 1.0 - exp(-8.0 * dt))
	p.y = _kam_y
	var b := Basis(_kam_suunta)
	var from: Vector3
	var at: Vector3
	match int(t / 8.0) % 4:
		0:
			from = p + b * Vector3(1.8, 3.2, 8.5)
			at = p + b * Vector3(0, 0.8, -3.0)
		1:
			from = p + b * Vector3(-3.4, 1.35, 1.6)
			at = p + b * Vector3(-0.3, 1.0, 0.6)
		2:
			from = p + b * Vector3(1.2, 1.5, -6.5)
			at = p + b * Vector3(0, 1.0, 0)
		_:
			from = p + b * Vector3(-0.9, 0.8, 5.2)
			at = p + b * Vector3(0, 1.0, 1.0)
	cam.look_at_from_position(from, at, Vector3.UP)


## Kyydin ruutu: pimennys, otsikko ja näppäinohje (oma kerros: kyyti on Kajaanin maailmassa, ei välianimaation lavalla).
func _ui() -> Dictionary:
	var layer := CanvasLayer.new()
	layer.layer = 40
	game.add_child(layer)
	var fade := ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fade)
	var title := Label.new()
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.position = Vector2(-600, 60)
	title.size = Vector2(1200, 120)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 88)
	title.add_theme_color_override("font_color", Color(0.45, 0.9, 1.0))
	title.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.1))
	title.add_theme_constant_override("outline_size", 14)
	layer.add_child(title)
	var sub := Label.new()
	sub.set_anchors_preset(Control.PRESET_CENTER_TOP)
	sub.position = Vector2(-600, 170)
	sub.size = Vector2(1200, 50)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 30)
	sub.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.1))
	sub.add_theme_constant_override("outline_size", 8)
	layer.add_child(sub)
	var hint := Label.new()
	hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint.position = Vector2(-300, -60)
	hint.size = Vector2(600, 40)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 24)
	hint.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.1))
	hint.add_theme_constant_override("outline_size", 6)
	layer.add_child(hint)
	return {"layer": layer, "fade": fade, "title": title, "sub": sub, "hint": hint}


func _feidi(ui: Dictionary, a: float, sec: float) -> void:
	var tw: Tween = game.create_tween()
	tw.tween_property(ui.fade, "color:a", a, sec)
	await tw.finished


# --- Uusi päivä ja tallennus ---------------------------------------------------------------------------------

func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("rikos_pilluralli", "tila", {"tavattu": 1 if tavattu else 0, "rahat": 1 if rahat else 0, "kassi": 1 if kassi else 0,
		"kassi_day": kassi_day, "kyyti_day": kyyti_day, "kyydit": kyydit})


func load_from(cfg: ConfigFile) -> void:
	var d := _ints(cfg.get_value("rikos_pilluralli", "tila", {}))
	tavattu = d.get("tavattu", 0) == 1
	rahat = d.get("rahat", 0) == 1
	kassi = d.get("kassi", 0) == 1
	kassi_day = d.get("kassi_day", -1)
	kyyti_day = d.get("kyyti_day", -1)
	kyydit = d.get("kyydit", 0)


# --- Testi: --scene=pilluralli [--pk=kuvat] ----------------------------------------------------------------------

var _vikoja := 0


func _vika(t: String) -> void:
	_vikoja += 1
	print("TESTI VIKA pilluralli: " + t)


func _tf(n: int) -> void:
	for i in n:
		await game.get_tree().process_frame


func _kuva(suffix: String) -> void:
	var path := "user://pilluralli%s.png" % suffix
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			path = a.substr(7).replace(".png", "%s.png" % suffix)
	await game.get_tree().process_frame
	await RenderingServer.frame_post_draw
	game.get_viewport().get_texture().get_image().save_png(path)
	print("PK kuva " + path)


## Lähikuva omalla kameralla from -> at (maailman kehys).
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
	w.position = Vector3(l.x, k.h(l.x, l.z) + 0.3, l.z)
	var d := look_at - at
	d.y = 0.0
	w.rotation.y = B.yaw_to(d)
	w.velocity = Vector3.ZERO
	for i in 8:
		await game.get_tree().physics_frame
	await _tf(3)


func testi(arg: String) -> void:
	_vikoja = 0
	# Testin HOME on ajojen yhteinen: edellisen ajon tallennus voi tuoda kassin tai tehdyn kyydin samalle päivälle.
	rahat = false
	kassi = false
	kassi_day = -1
	kyyti_day = -1
	var k: Node3D
	game.clock_min = 17.0 * 60.0
	game.money = 50.0
	game.beers = 0
	game._ensure_kajaani()
	k = game.kajaani
	k.ensure_built()
	game._enter_kajaani()
	game._msg.text = ""
	await _tf(10)
	if k.pilluralli_spot == Vector3.INF or k.pilluralli_kauppa == Vector3.INF:
		_vika("kokoontumispaikkaa tai kaupan ovea ei laskettu (kajaani.gd _plan_pilluralli)")
		return
	print("PK rivi %s, ovi %s, out %s" % [k.pilluralli_spot.round(), k.pilluralli_kauppa.round(), k.pilluralli_out])
	if arg == "kyyti":
		game.clock_min = 19.0 * 60.0
		await _siirra(k.to_global(k.pilluralli_spot - k.pilluralli_out * 9.0), k.to_global(k.pilluralli_spot))
		kassi_day = game.day
		var kl: float = game.clock_min
		kyyti()
		var tk := Time.get_ticks_msec()
		var nk := 0
		while _kyydissa and Time.get_ticks_msec() - tk < 600000:
			await game.get_tree().process_frame
			if Time.get_ticks_msec() - tk > nk * 20000:
				nk += 1
				await _kuva("_kyyti_%02d" % nk)
		print("PK kyyti ohi: tila %s kello %s -> %s" % [game.state, game._hhmm(kl), game._hhmm(game.clock_min)])
		return
	# Aikaikkuna: klo 17 ei paikalla, klo 19 paikalla.
	print("PK klo 17 paikalla %s" % paikalla())
	if paikalla():
		_vika("paikalla klo 17")
	game.clock_min = 19.0 * 60.0
	await _tf(3)
	await _siirra(k.to_global(k.pilluralli_spot - k.pilluralli_out * 9.0), k.to_global(k.pilluralli_spot))
	if not paikalla() or _root == null or not (_autot[1].node as Node3D).visible:
		_vika("porukka ei ole paikalla klo 19 (paikalla %s)" % paikalla())
	# Kierros: pisteet Kauppakadulla, Kirkkokadulla, Pohjolankadulla ja Lönnrotinkadulla.
	var reitti: PackedVector3Array = k.pilluralli_reitti()
	var kadut := {}
	var muut := 0
	for i in range(0, reitti.size(), 3):
		var l: Vector3 = k.to_local(reitti[i])
		var ns: Array = k.nearest_street(Vector2(l.x, l.z), true)
		var nm: String = str(ns[1])
		kadut[nm] = int(kadut.get(nm, 0)) + 1
		if not nm in ["Kauppakatu", "Kirkkokatu", "Pohjolankatu", "Lönnrotinkatu"]:
			muut += 1
	print("PK kierros %d pistettä (%.0f m), kadut %s" % [reitti.size(), reitti.size() * 2.0, kadut])
	if reitti.size() < 250 or muut > reitti.size() / 3 / 8:
		_vika("kierros ei kulje Kauppakatu–Kirkkokatu–Pohjolankatu–Lönnrotinkatu (muita katuja %d)" % muut)
	# Kuvat asetelmasta.
	var rg: Vector3 = _root.global_position
	var bx: Vector3 = _root.global_transform.basis.x
	var bz: Vector3 = _root.global_transform.basis.z
	await _lahikuva("_01_ylhaalta", rg + Vector3(0, 38, 0) + bz * 12.0, rg - bz * 4.0, 60.0)
	await _lahikuva("_02_edesta", rg + bz * 12.0 + bx * 3.0 + Vector3(0, 2.2, 0), rg + Vector3(0, 0.9, 0), 55.0)
	await _lahikuva("_03_porukka", rg - bz * 3.0 + bx * 8.5 + Vector3(0, 1.7, 0), rg - bz * 4.4 + Vector3(0, 1.1, 0), 50.0)
	await _lahikuva("_04_paadysta", rg + bx * 11.0 - bz * 1.0 + Vector3(0, 1.6, 0), rg + Vector3(0, 0.9, -1.0), 50.0)
	for i in _autot.size():
		var c: Node3D = _autot[i].node
		var cp := c.global_position
		var cb: Basis = c.global_transform.basis  # auton -Z = keula
		await _lahikuva("_05_auto%d_taka" % i, cp + cb * Vector3(1.6, 1.6, 5.2), cp + cb * Vector3(0, 0.9, 1.6), 40.0)
		await _lahikuva("_06_auto%d_keula" % i, cp + cb * Vector3(-1.4, 1.3, -5.6), cp + cb * Vector3(0, 0.8, -1.4), 40.0)
		await _lahikuva("_07_auto%d_ylaviisto" % i, cp + cb * Vector3(-2.0, 3.0, 5.6), cp + cb * Vector3(0, 0.9, 0.6), 45.0)
	await _lahikuva("_08_kauppa", k.to_global(k.pilluralli_kauppa) + Vector3(k.pilluralli_kauppa_out.x, 0, k.pilluralli_kauppa_out.z) * 9.0
		+ Vector3(0, 2.0, 0), k.to_global(k.pilluralli_kauppa) + Vector3(0, 1.4, 0), 55.0)
	if not _risteilijat.is_empty():
		var rc: Node3D = _risteilijat[0].car
		await _tf(30)
		await _lahikuva("_09_kierros", rc.global_position + rc.global_transform.basis * Vector3(-4.0, 2.0, -7.0), rc.global_position + Vector3(0, 0.9, 0), 50.0)
		var moved: Vector3 = rc.global_position
		await _tf(60)
		print("PK risteilijä liikkui %.1f m" % moved.distance_to(rc.global_position))
		for r: Dictionary in _risteilijat:
			var rcar: Node3D = r.car
			if not rcar.visible and rcar.is_in_group(TrafficCar.GROUP):
				_vika("piilotettu kierroksen auto on yhä liikenteen ryhmässä (muut jonottavat sen takana)")
		if moved.distance_to(rc.global_position) < 2.0:
			_vika("kierroksen auto ei liiku")
	if arg == "kuvat":
		print("PK valmis, vikoja %d" % _vikoja)
		return
	# Jarnon luo: puhevihje ja pyyntö.
	var jarno: Node3D = _porukka[0]
	await _siirra(jarno.global_position + jarno.global_transform.basis.z * -1.6, jarno.global_position)
	await _kuva("_10_puhevihje")
	game._talk_open("pilluralli", jarno)
	var ids: Array = game._talk_options("pilluralli").map(func(o: Dictionary) -> String: return o.id)
	print("PK valinnat %s" % [ids])
	if not "pk_pyynto" in ids:
		_vika("pyyntöä ei tarjota")
	var m0: float = game.money
	game._talk_choose("pk_pyynto")
	await _kuva("_11_pyynto")
	print("PK rahat %.2f -> %.2f, rahat %s" % [m0, game.money, rahat])
	if not rahat or absf(game.money - m0 - KASSI_RAHAT) > 0.01:
		_vika("porukka ei antanut rahoja")
	game._talk_box.close()
	await _tf(5)
	# Kauppa: ovelle, vihje, kymppikassi.
	await _siirra(k.to_global(k.spots.pk_kauppa[0]), k.to_global(k.pilluralli_kauppa))
	print("PK kaupan ovella vihje '%s'" % k.hint)
	if not k.hint.contains("Kauppa"):
		_vika("kaupan ovella ei vihjettä")
	game._on_kajaani_acted("pk_kauppa")
	m0 = game.money
	game._talk_choose("pk_osta_kassi")
	await _kuva("_12_kassa")
	print("PK kassi %s, rahat %.2f -> %.2f" % [kassi, m0, game.money])
	if not kassi or absf(m0 - game.money - KASSI_HINTA) > 0.01:
		_vika("kymppikassia ei ostettu")
	var inv: Array = game.inventory_items().map(func(it: Dictionary) -> String: return it.icon)
	if not "kymppikassi" in inv:
		_vika("kymppikassi ei näy repussa")
	game._talk_box.close()
	await _tf(5)
	await _lahikuva("_13_kassi_kadessa", k.walker.global_position + k.walker.global_transform.basis * Vector3(1.6, 1.4, -2.6),
		k.walker.global_position + Vector3(0, 0.9, 0), 45.0)
	# Kassi Jarnolle: palkka.
	await _siirra(jarno.global_position + jarno.global_transform.basis.z * -1.6, jarno.global_position)
	game._talk_open("pilluralli", jarno)
	var b0: int = game.beers
	game._talk_choose("pk_anna")
	print("PK pullot %d -> %d, kassi %s" % [b0, game.beers, kassi])
	if game.beers - b0 != PALKKA_PULLOT or kassi:
		_vika("palkka ei tullut")
	ids = game._talk_options("pilluralli").map(func(o: Dictionary) -> String: return o.id)
	if not "pk_kyyti" in ids:
		_vika("kyytiä ei tarjota kassin jälkeen (%s)" % [ids])
	# Kyyti: kuvat kuvakulmista, kesto, kello ja paluu parkkiin.
	var kello: float = game.clock_min
	game._talk_choose("pk_kyyti")
	# Kuvat pelin ajassa (ohjelmistopiirrolla ruutu voi kestää sekunteja): kuvakulmat 0–3 ja lähikuva takapenkistä,
	# sitten E jättää kyydistä (koko kierros kestäisi testissä liian kauan).
	var t0 := Time.get_ticks_msec()
	var s := 0.0
	var otettu := {}
	while _kyydissa and Time.get_ticks_msec() - t0 < 900000:
		await game.get_tree().process_frame
		s += game.get_process_delta_time()
		for kk: float in [4.5, 12.5, 20.5, 28.5]:
			if s > kk and not otettu.has(kk):
				otettu[kk] = true
				await _kuva("_14_kyyti_%02d" % int(kk))
				if kk == 12.5 and _kyyti_auto != null:
					_kyyti_auto.process_mode = Node.PROCESS_MODE_DISABLED  # auto paikalleen lähikuvien ajaksi
					var ab: Basis = _kyyti_auto.global_transform.basis
					var ap: Vector3 = _kyyti_auto.global_position
					await _lahikuva("_14_takapenkki", ap + ab * Vector3(-2.3, 1.3, 0.9), ap + ab * Vector3(-0.3, 0.95, 0.75), 40.0)
					await _lahikuva("_14_takapenkki_ylhaalta", ap + ab * Vector3(0, 4.0, 0.6), ap + ab * Vector3(0, 0.6, 0.4), 50.0)
					await _lahikuva("_14_etupenkki", ap + ab * Vector3(2.4, 1.3, -0.2), ap + ab * Vector3(0.3, 0.95, -0.1), 40.0)
					_kyyti_auto.process_mode = Node.PROCESS_MODE_INHERIT
		if s > 30.0 and not otettu.has("e"):
			otettu["e"] = true
			var ev := InputEventAction.new()
			ev.action = "interact"
			ev.pressed = true
			Input.parse_input_event(ev)
			await game.get_tree().process_frame
			var ev2 := InputEventAction.new()
			ev2.action = "interact"
			ev2.pressed = false
			Input.parse_input_event(ev2)
	await _tf(40)
	print("PK kyydin jälkeen tila %s, kello %s -> %s, ensikerta %s, kävelijä %s" % [game.state, game._hhmm(kello),
		game._hhmm(game.clock_min), "pilluralli_kyyti" in game.tilat.firsts, k.walker.visible])
	if game.state != "in_kajaani" or not k.walker.visible:
		_vika("kyydistä ei palattu parkkiin")
	if absf(fposmod(game.clock_min - kello, 1440.0) - KYYTI_MIN) > 6.0:
		_vika("kello ei siirtynyt %d min" % int(KYYTI_MIN))
	if not "pilluralli_kyyti" in game.tilat.firsts:
		_vika("kyytiä ei kirjattu (päiväkirja)")
	if k.walker.global_position.distance_to(_root.global_position) > 12.0:
		_vika("kävelijä ei ole parkissa kyydin jälkeen")
	await _kuva("_15_paluu")
	# Tallennus.
	var cfg := ConfigFile.new()
	save_to(cfg)
	var d0 := [tavattu, kassi_day, kyyti_day, kyydit]
	tavattu = false
	kyydit = 0
	load_from(cfg)
	if [tavattu, kassi_day, kyyti_day, kyydit] != d0:
		_vika("tallennus ei palauta tilaa")
	print("PK valmis, vikoja %d" % _vikoja)
