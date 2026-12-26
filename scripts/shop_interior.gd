extends Node3D
## K-Marketin sisätila: oluthylly, kassajono kolikoita laskevine harmaapäineen ja naapurin Anna-Liisa.

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Ketjumerkit := preload("res://scripts/ketjumerkit.gd")
const Juomat := preload("res://scripts/juomat.gd")
const Kaljakori := preload("res://scripts/kaljakori.gd")
const Looks := preload("res://scripts/looks.gd")
const Walker := preload("res://scripts/player_walker.gd")
const Neighbor := preload("res://scripts/neighbor.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Myymala := preload("res://scripts/myymala.gd")
const Tavarat := preload("res://scripts/tavarat.gd")

const HALF := Vector2(11.9, 8.9)  # seinien sisäpinnat
const WALL_H := 3.5

const DOOR := Vector3(0, 0, 7.6)
const ENTRY := Vector3(0, 0, 5.6)
const COOLER_SPOT := Vector3(-6, 0, -7.2)
const GRILL_SPOT := Vector3(-9.6, 0, 6.4)
const BEER_PRICE := 12.90
## Grillihyllyn tuotteet: avain -> [nimi, hinta].
const EXTRAS := {"makkara": ["grillimakkara", 3.50], "tikut": ["tulitikut", 1.20]}
## Karkkiteline kassan lähellä (heräteostos): suklaalevy.
const CANDY_SPOT := Vector3(5.2, 0, 7.2)
## Alkon hylly vasemmalla seinällä (vain Vaalan K-Market Tervaportissa, vaala = true): viina kätköviinaksi.
const ALKO_SPOT := Vector3(-10.4, 0, -2.0)
const ALKO := ["Koskenkorva 0,5 l", 21.90]
const ALKO_MAX := 2
## Veikkaus-piste oikealla seinällä kassajonon takana (vain Vaalan K-Market Tervaportti): Lotto-kuponki täytetään
## pisteen tasolla omin käsin (lotto_kuponki.gd, main.gd avaa) ja maksetaan kassalla; arvonta lauantaina Siitarin telkkarista.
const LOTTO_SPOT := Vector3(10.4, 0, 1.4)
const LOTTO_PRICE := 2.5  # ruudukkomaksu vuoden 1993 kupongissa
const CANDY := ["suklaa", "suklaalevy", 2.49]
## Leipähylly karkkitelineen vieressä: eväät (syödään T:llä, ks. main.gd _eat_menu). Avain -> [nimi, hinta].
const BAKERY_SPOT := Vector3(3.2, 0, 7.2)
const BAKERY := {"pulla": ["korvapuusti", 1.50], "piirakka": ["lihapiirakka", 2.20]}
## Kotiviinihylly etuseinällä oven vasemmalla: turbohiiva ja sokeri (kotiviini autotallin saavissa, main.gd).
const BREW_SPOT := Vector3(-4.0, 0, 7.2)
const BREW := {"turbohiiva": ["turbohiiva", 4.90], "sokeri": ["sokeri 1 kg", 1.60]}
## Rautahylly etuseinällä kotiviinihyllyn vasemmalla: sähköpyörän kiinnitystarvikkeet (ebike.gd).
## Avain -> [nimi, hinta, liitoksia].
const TARVIKE_SPOT := Vector3(-6.6, 0, 7.2)
const TARVIKE := {"teippi": ["jeesusteippi", 4.90, 3], "nippu": ["nippusiteet 50 kpl", 2.50, 4],
	"sahkoteippi": ["sähköteippi", 2.20, 2]}
## Tuote -> laatikon koko (muoto erottaa tuotteet toisistaan).
const PRODUCTS := {
	"tamponi": Vector3(0.1, 0.12, 0.07), "maito": Vector3(0.09, 0.24, 0.09), "ristikkolehti": Vector3(0.14, 0.02, 0.2),
	"voi": Vector3(0.12, 0.06, 0.08), "jogurtti": Vector3(0.09, 0.1, 0.09), "tiskiaine": Vector3(0.07, 0.22, 0.05),
	"vessapaperi": Vector3(0.14, 0.14, 0.14), "kahvi": Vector3(0.09, 0.18, 0.06), "hammastahna": Vector3(0.16, 0.04, 0.04),
	"kynttilä": Vector3(0.05, 0.2, 0.05),
}
const COLORS := {
	"punainen": Color(0.85, 0.12, 0.1), "sininen": Color(0.15, 0.35, 0.85), "vihreä": Color(0.15, 0.62, 0.2),
	"keltainen": Color(0.95, 0.85, 0.15), "violetti": Color(0.55, 0.25, 0.72),
}
const SHELF_X := 11.45  # hyllyn keskilinja; pelaaja seisoo sen edessä (x ~ 10.4)
const SHELF_Z0 := -8.0  # ensimmäisen lokeron alku, lokerot 1 m välein +Z-suuntaan
const QUEUE_FRONT := Vector3(7.6, 0, 5.4)
const QUEUE_STEP := Vector3(0, 0, -1.4)
const SPOT_RADIUS := 1.1
const GRANDPA_SPEED := 1.1

const COUNTING := [
	"5 senttiä...", "10...", "20...", "25...", "ai hetkinen...",
	"missäs se viiskymppinen oli...", "...", "alotetaan alusta.", "5 senttiä...",
	"onko teillä bonuskorttia?", "no ei ole.", "10...",
]
const CASHIER_LINES := ["Seuraava!", "Bonuskortti?", "Kuitti mukaan?"]
## Viime hetken lisäykset, kun vuoro on jo loppumassa: [harmaapää, kassa, lisäaika s].
const LAST_MINUTE := [
	["Ottaisin vielä yhden ässäarvan.", "Onnea arvontaan!", 4.0],
	["Ainiin, oli se pakettiki vielä!", "Mikäs paketti se oli?", 6.0],
	["Ja kaks ässäarpaa, ku on perjantai.", "Kaks ässää, olkaa hyvä.", 4.5],
	["Ainiin! Se paketti... mihinkäs mää sen lapun laitoin...", "Otetaan vaikka nimellä.", 7.0],
]

signal paid(total: float)
signal busted
signal exited(bought: bool)
signal lotto_requested  # Veikkaus-pisteellä E: main.gd avaa kupongin tai tarkistaa vanhan
var at_till := false  # kassalla vuorossa: main.gd näyttää puhevihjeen kauppiaalle

var active := false
var has_beer := false
var has_paid := false
var stolen := false  # juoksukaljat: rahat ei riittäneet, kaljat ja viinat vietiin maksamatta
var cart := {}  # grillituotteet: avain -> hinta
## Moraali-tilan palkinto/haitta (main.gd _stat_effects): kassan loppusumman kerroin (0,9 / 1,1).
var price_mult := 1.0
var bag := {}  # (ei käytössä)
var _sel := {}  # lokeron valittu väri: tuote -> värin indeksi
var _items := {}  # tuote -> väri -> MeshInstance3D (valittu nostetaan esiin)
var money := 20.0  # main päivittää ennen sisääntuloa
## Vaalan K-Market Tervaportti: Alkon hylly näkyvissä, eikä naapurin Anna-Liisa (neighbor.gd) tule kauppaan.
var vaala := false
var alko := true  # Vaalassa: Alkon hylly (Tervaportti)
var _alko: Node3D

var walker: CharacterBody3D
var neighbor: CharacterBody3D
var hint := ""

var _queue: Array[Node3D] = []
var _leaving: Array[Node3D] = []
var _queue_started := false
var _serve_t := 0.0
var _count_i := 0
var _count_t := 0.0
var _count_label: Label3D
var _cashier_bubble: Label3D
var _cashier: Node3D
var _cashier_t := 0.0
var _neighbor_t := -1.0
var _neighbor_spawned := false


func _ready() -> void:
	_build_room()
	_build_checkout()
	_build_alko()
	_build_veikkaus()
	walker = Walker.new()
	walker.alusta = "tile"
	walker.position = DOOR
	walker.bounds = [Rect2(-12.0, -9.0, 24.0, 18.0)]  # myymälän seinät
	add_child(walker)
	for i in 3:
		_queue.append(_grandpa(QUEUE_FRONT + QUEUE_STEP * i, i))
	_count_label = B.label(self, "", Vector3.ZERO, 44, Color(1, 1, 0.8), true)


func enter() -> void:
	active = true
	walker.position = ENTRY
	walker.rotation.y = 0.0
	walker.activate()
	_alko.visible = vaala and alko
	_veikkaus.visible = vaala
	if not vaala and not _neighbor_spawned and _neighbor_t < 0.0:
		_neighbor_t = randf_range(4.0, 10.0)


func leave() -> void:
	active = false
	walker.controls_enabled = false


var busy := false  # syö/juo-valikko auki (main.gd): ovi ja hyllyt eivät reagoi E:hen
var _enter_frame := -1


func _process(delta: float) -> void:
	_update_grandpas(delta)
	_cashier_t -= delta
	if _cashier_t <= 0.0:
		_cashier_bubble.text = ""
		_cashier.play("Idle", 0.4)
	if not active:
		return

	if _neighbor_t > 0.0:
		_neighbor_t -= delta
		if _neighbor_t <= 0.0:
			_spawn_neighbor()

	var p := walker.position
	var my_spot := QUEUE_FRONT + QUEUE_STEP * _queue.size()
	var has_items := has_beer or not cart.is_empty() or not bag.is_empty()
	var in_queue := has_items and not has_paid and _flat(p, my_spot) < SPOT_RADIUS
	if in_queue and not _queue_started:
		_queue_started = true
		_serve_t = randf_range(5.0, 8.0)

	hint = ""
	at_till = false
	var e := Input.is_action_just_pressed("interact") and not busy and Engine.get_process_frames() != _enter_frame
	var broke := not has_paid and _total() > money + 0.001
	if _flat(p, DOOR) < 1.4:
		if has_items and not has_paid:
			# Maksamatta saa lähteä milloin vain, mutta kauppias tulee perään (main.gd _start_shop_chase).
			hint = "[E] Lähde maksamatta (%s mk) – kauppias tulee perään!%s" % [_eur(_total()),
				"" if not broke else "  · Tai vie tavarat takaisin hyllyyn."]
			if e:
				_run_out()
		else:
			hint = "[E] Poistu kaupasta"
			if e:
				exited.emit(has_paid and has_beer)
	elif not has_paid and _shelf_section(p) != "":
		_shelf_logic(_shelf_section(p), e)
	elif _flat(p, GRILL_SPOT) < 1.6 and not has_paid:
		var next := ""
		for k in EXTRAS:
			if not cart.has(k):
				next = k
				break
		if next == "":
			hint = "Makkarat ja tikut kassissa. Kassalle!"
		else:
			hint = "[E] Ota %s (%s mk)" % [EXTRAS[next][0], _eur(EXTRAS[next][1])]
			if e:
				cart[next] = EXTRAS[next][1]
				walker.set_carrying(true)
				Sfx.nappi("poiminta")
		_return_logic(EXTRAS)
	elif _flat(p, BAKERY_SPOT) < 1.2 and not has_paid:
		var next := ""
		for k in BAKERY:
			if not cart.has(k):
				next = k
				break
		if next == "":
			hint = "Korvapuusti ja lihapiirakka kassissa."
		else:
			hint = "[E] Ota %s (%s mk)" % [BAKERY[next][0], _eur(BAKERY[next][1])]
			if e:
				cart[next] = BAKERY[next][1]
				walker.set_carrying(true)
				Sfx.nappi("poiminta")
		_return_logic(BAKERY)
	elif vaala and alko and _flat(p, ALKO_SPOT) < 1.5 and not has_paid:
		var n := alko_count()
		if n >= ALKO_MAX:
			hint = "Kaksi pulloa riittää. Kassalle!"
		else:
			hint = "[E] Ota %s Alkon hyllystä (%s mk)" % [ALKO[0], _eur(ALKO[1])]
			if e:
				cart["viina%d" % n] = ALKO[1]
				walker.set_carrying(true)
				Sfx.play("kilahdus", -5.0)
		if n > 0:
			hint += "   [Q] palauta pullo hyllyyn"
			if Input.is_action_just_pressed("bell"):
				cart.erase("viina%d" % (n - 1))
				_update_carry()
				Sfx.play("kilahdus", -7.0)
	elif vaala and _flat(p, LOTTO_SPOT) < 1.3 and not has_paid:
		if lotto_note != "":
			hint = lotto_note
			if e:
				lotto_requested.emit()
		elif cart.has("lotto"):
			hint = "[E] Täytä kuponki uudelleen   [Q] palauta kuponki telineeseen"
			if e:
				lotto_requested.emit()
			if Input.is_action_just_pressed("bell"):
				cart.erase("lotto")
				lotto_rivi = []
				Sfx.play("cloth", -8.0, 1.2)
		else:
			hint = "[E] Lotto: täytä kuponki (%s mk, arvonta lauantaina klo 20.45)" % _eur(LOTTO_PRICE)
			if e:
				lotto_requested.emit()
	elif _flat(p, BREW_SPOT) < 1.2 and not has_paid:
		var next := ""
		for k in BREW:
			if not cart.has(k):
				next = k
				break
		if next == "":
			hint = "Turbohiiva ja sokeri kassissa."
		else:
			hint = "[E] Ota %s (%s mk)" % [BREW[next][0], _eur(BREW[next][1])]
			if e:
				cart[next] = BREW[next][1]
				walker.set_carrying(true)
				Sfx.nappi("poiminta")
		_return_logic(BREW)
	elif _flat(p, TARVIKE_SPOT) < 1.2 and not has_paid:
		var next := ""
		for k in TARVIKE:
			if not cart.has(k):
				next = k
				break
		if next == "":
			hint = "Teipit ja nippusiteet kassissa."
		else:
			hint = "[E] Ota %s (%s mk)" % [TARVIKE[next][0], _eur(TARVIKE[next][1])]
			if e:
				cart[next] = TARVIKE[next][1]
				walker.set_carrying(true)
				Sfx.nappi("poiminta")
		_return_logic(TARVIKE)
	elif _flat(p, CANDY_SPOT) < 1.2 and not has_paid:
		if cart.has(CANDY[0]):
			hint = "[E] Palauta %s telineeseen" % CANDY[1]
			if e:
				cart.erase(CANDY[0])
				_update_carry()
				Sfx.nappi("poiminta", -3.0, 0.85)
		else:
			hint = "[E] Ota %s (%s mk)" % [CANDY[1], _eur(CANDY[2])]
			if e:
				cart[CANDY[0]] = CANDY[2]
				walker.set_carrying(true)
				Sfx.nappi("poiminta")
	elif not has_paid and _flat(p, COOLER_SPOT) < 1.5:
		hint = "[E] Ota kuutonen keskaria" if not has_beer else "[E] Palauta kuutonen kylmiöön"
		if e:
			has_beer = not has_beer
			_update_carry()
			Sfx.nappi("poiminta", 0.0, 1.0 if has_beer else 0.85)
	elif not has_paid and in_queue and _queue.is_empty():
		at_till = true  # kauppiaan kanssa puhutaan keskusteluikkunassa (main.gd): maksu, ostokset tiskille, neuvot
	elif not has_paid and in_queue:
		hint = "Jonotat... edessä %d harmaapäätä" % _queue.size()
	elif not has_paid and has_items:
		hint = "Kassajonoon (keltainen ympyrä)%s" % ("" if has_beer else " – tai kaljat takaseinältä")
		if broke:
			hint += "
Rahat ei riitä (%s / %s mk): palauta tavaraa samaan hyllyyn, josta otit" % [_eur(money), _eur(_total())]
	elif not has_paid:
		hint = where_text()
	else:
		hint = "Maksettu! Ulos ovesta."


## Mistä mitäkin löytyy (vihje ja kauppiaan neuvo).
func where_text() -> String:
	return "Kaljat takaseinältä, grillitarvikkeet oven vierestä, teipit rautahyllystä" + \
		(", Alko vasemmalta seinältä" if vaala and alko else "")


## Kassalla: summa, riittävätkö rahat ja hinnan mielialalisä (main.gd keskusteluikkuna).
func till_total() -> float:
	return _total()


func can_pay() -> bool:
	return _total() <= money + 0.001


func own_items() -> bool:
	return has_beer or not cart.is_empty()


func price_note() -> String:
	if price_mult < 1.0:
		return "Hyvä mieli: kassa antaa −10 %."
	if price_mult > 1.0:
		return "Nyrpeä naama: +10 %."
	return ""


func pay() -> void:
	var total := _total()
	has_paid = true
	Sfx.play("register")
	paid.emit(total)


## Omat ostokset (kalja, kori) jätetään tiskille.
func leave_own() -> void:
	has_beer = false
	cart.clear()
	_update_carry()
	Sfx.play("rattle", -10.0, 0.8)


## Maksamatta ulos: kaikki korin tavarat lähtevät mukaan, kauppias tulee perään.
func _run_out() -> void:
	stolen = true
	has_paid = true
	_cashier_say("Hei! Maksamatta! Tuu takasin!")
	Sfx.play("door", -1.0, 1.3)
	exited.emit(has_beer)


## Montako Alkon pulloa korissa.
func alko_count() -> int:
	var n := 0
	for k in cart:
		if String(k).begins_with("viina"):
			n += 1
	return n


## Alkon hylly vasemmalla seinällä: tummat hyllyt, kirkkaita ja ruskeita pulloja, kyltti ALKO.
var _veikkaus: Node3D
var lotto_rivi: Array = []  # korissa olevan kupongin rivi (cart["lotto"])
var lotto_note := ""  # main.gd: esim. tarkistamaton vanha kuponki tai jo ostettu kuponki (vihje Veikkaus-pisteellä)


## Veikkaus-piste seinällä: kupongintäyttötaso, kuponkilokerot, viime viikon rivi ja LOTTO-juliste (myymala.gd kuponkipiste).
func _build_veikkaus() -> void:
	_veikkaus = Node3D.new()
	add_child(_veikkaus)
	var piste := Myymala.kuponkipiste()
	piste.position = Vector3(HALF.x - 0.012, 0, LOTTO_SPOT.z)
	piste.rotation.y = -PI / 2.0  # etu kauppaan päin (-X)
	_veikkaus.add_child(piste)
	var juliste := B.sign_plate(_veikkaus, "LOTTO lauantaina", Color(1.0, 0.85, 0.15), Color(0.1, 0.27, 0.62), 0.22,
			40, Color(0.1, 0.27, 0.62), "lihava", {"laji": Kyltit.PAPERI, "ruuvit": 0.0})
	juliste.position = Vector3(HALF.x - 0.05, 2.45, LOTTO_SPOT.z)
	juliste.rotation.y = -PI / 2.0
	Kyltit.skaalaa(juliste, 0.8)
	S.yhdista(_veikkaus)  # oma juuri: piste piilotetaan muissa kaupoissa


## Oluiden kylmäkaappi (8 x 2,3 x 1 m, etu +Z): neljä lasiovea, hyllyillä tölkit kahdessa kerroksessa ja pullot, alla
## kaljakorit. at = keskikohta lattialla.
func _olutkaappi(at: Vector3) -> void:
	var valkoinen := Color(0.85, 0.85, 0.88)
	var body := StaticBody3D.new()
	body.position = at + Vector3(0, 1.15, 0)
	body.add_child(B.box_shape(Vector3(8, 2.3, 1)))
	add_child(body)
	B.mesh(self, B.boxm(Vector3(8, 2.3, 0.06)), at + Vector3(0, 1.15, -0.47), Color(0.93, 0.95, 0.97))
	B.mesh(self, B.boxm(Vector3(8, 0.2, 1)), at + Vector3(0, 0.1, 0), valkoinen)
	B.mesh(self, B.boxm(Vector3(8, 0.2, 1)), at + Vector3(0, 2.2, 0), valkoinen)
	for sx: float in [-1.0, 1.0]:
		B.mesh(self, B.boxm(Vector3(0.1, 1.9, 1)), at + Vector3(sx * 3.95, 1.15, 0), valkoinen)
	var valo := B.mesh(self, B.boxm(Vector3(7.7, 0.03, 0.08)), at + Vector3(0, 2.08, 0.36), Color.WHITE)
	valo.material_override = B.unshaded(Color(0.95, 0.98, 1.0))
	for k in 5:  # ovien karmit ja vetimet
		var x := -3.8 + k * 1.9
		B.mesh(self, B.boxm(Vector3(0.07, 1.9, 0.05)), at + Vector3(x, 1.15, 0.5), Color(0.25, 0.26, 0.28))
		if k < 4:
			B.mesh(self, B.boxm(Vector3(0.025, 0.5, 0.03)), at + Vector3(x + 0.1, 1.15, 0.545), Color(0.7, 0.71, 0.74))
			var lasi := B.mesh(self, B.boxm(Vector3(1.83, 1.9, 0.012)), at + Vector3(x + 0.95, 1.15, 0.5), Color.WHITE)
			var lm := StandardMaterial3D.new()
			lm.albedo_color = Color(0.72, 0.88, 0.95, 0.1)
			lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			lm.roughness = 0.05
			lasi.material_override = lm
			lasi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for y: float in [0.68, 1.14, 1.6]:
		B.mesh(self, B.boxm(Vector3(7.8, 0.02, 0.8)), at + Vector3(0, y - 0.01, -0.02), Color(0.8, 0.82, 0.85))
		B.mesh(self, B.boxm(Vector3(7.8, 0.04, 0.012)), at + Vector3(0, y - 0.015, 0.386), Color(1.0, 0.86, 0.2))  # hintalista
	for i in 16:  # kaljakorit sokkelin päällä
		var kori := Kaljakori.rakenna(self, [Color(0.62, 0.05, 0.05), Color(0.12, 0.2, 0.5), Color(0.78, 0.55, 0.06)][(i / 4) % 3], ["KOFFI", "LAPIN KUUMA", "KONTIO"][(i / 4) % 3])
		kori.position = at + Vector3(-3.55 + i * 0.473, 0.2, 0.2)
	var tolkit := ["tolkki:kontio", "tolkki:lapin_kuuma", "tolkki:koffi", "tolkki:olvo", "tolkki:karjula", "tolkki:erikoinen", "tolkki:uljas", "tolkki:lonkero"]
	var pullot := ["pullo:lapin_kuuma", "pullo:koffi", "pullo:kontio", "pullo:sinertava", "pullo:karjula", "pullo:olvo"]
	for q: Array in [[0.68, 0], [0.68 + 0.116, 0], [1.6, 3], [1.6 + 0.116, 3]]:  # sama siemen: päällekkäiset tölkit ovat samaa merkkiä
		Juomat.baaririvi(self, at + Vector3(-3.8, q[0], 0.3), at + Vector3(3.8, q[0], 0.3), 0.0, 40 + int(q[1]), tolkit, 0.082, {"sama": [8, 14]})
	Juomat.baaririvi(self, at + Vector3(-3.8, 1.14, 0.3), at + Vector3(3.8, 1.14, 0.3), 0.0, 44, pullot, 0.09, {"sama": [8, 14], "seg": 10})


func _build_alko() -> void:
	_alko = Node3D.new()
	add_child(_alko)
	var at := ALKO_SPOT + Vector3(-1.0, 0, 0)
	# Avohylly: tausta, päädyt, sokkeli ja kolme hyllyä. Törmäys on koko hyllyn kokoinen.
	var runko := Color(0.18, 0.18, 0.2)
	var body := StaticBody3D.new()
	body.position = at + Vector3(0, 1.1, 0)
	body.add_child(B.box_shape(Vector3(0.75, 2.2, 3.6)))
	_alko.add_child(body)
	B.mesh(_alko, B.boxm(Vector3(0.05, 2.2, 3.6)), at + Vector3(-0.325, 1.1, 0), runko)
	for sz: float in [-1.0, 1.0]:
		B.mesh(_alko, B.boxm(Vector3(0.7, 2.2, 0.04)), at + Vector3(0, 1.1, sz * 1.78), runko)
	B.mesh(_alko, B.boxm(Vector3(0.66, 0.42, 3.52)), at + Vector3(0, 0.21, 0), runko)
	B.mesh(_alko, B.boxm(Vector3(0.7, 0.05, 3.6)), at + Vector3(0, 2.2, 0), runko)
	var valikoima := [["viini:viini", "kuohu:skumppa"], ["viski:viski", "viini:viini", "viina:rommi"], ["viina:kossu", "viina:jallu", "viina:minttu", "viina:kossu"]]
	for k in 3:
		var hy := 0.55 + k * 0.5
		B.mesh(_alko, B.boxm(Vector3(0.62, 0.04, 3.52)), at + Vector3(0.0, hy - 0.04, 0), Color(0.75, 0.75, 0.78))
		B.mesh(_alko, B.boxm(Vector3(0.012, 0.045, 3.52)), at + Vector3(0.314, hy - 0.04, 0), Color(0.93, 0.93, 0.9))  # hintalista
		for rivi in 2:
			Juomat.baaririvi(_alko, at + Vector3(0.22 - rivi * 0.16, hy - 0.02, -1.68), at + Vector3(0.22 - rivi * 0.16, hy - 0.02, 1.68), PI / 2.0,
				7 + k * 2, valikoima[k], 0.115, {"sama": [4, 7], "seg": 14 if rivi == 0 else 8})
	var sign := Ketjumerkit.kotelo(_alko, "alko", 0.48, {"merkki": 0.72, "syv": 0.1, "aina": 0.1})
	sign.position = at + Vector3(0.24, 2.53, 0)
	sign.rotation.y = PI / 2.0


## Minkä tuotteen lokeron edessä pelaaja seisoo ("" = ei minkään).
func _shelf_section(p: Vector3) -> String:
	if _items.is_empty() or p.x < SHELF_X - 1.8:  # värihyllyä ei rakenneta enää (Päivin kauppalista poistettiin)
		return ""
	var i := floori(p.z - SHELF_Z0)
	return PRODUCTS.keys()[i] if i >= 0 and i < PRODUCTS.size() else ""


## Lokero: Q vaihtaa valittua väriä, E ottaa valitun kassiin, vaihtaa kassissa olevan tai palauttaa sen.
func _shelf_logic(prod: String, e: bool) -> void:
	var cols: Array = COLORS.keys()
	if Input.is_action_just_pressed("bell"):
		_sel[prod] = (_sel.get(prod, 0) + 1) % cols.size()
		Sfx.play("rattle", -14.0, 1.6)
	var col: String = cols[_sel.get(prod, 0)]
	_highlight(prod, col)
	var have: String = bag.get(prod, "")
	if have == col:
		hint = "[E] Palauta %s %s hyllyyn   [Q] vaihda väriä" % [col, prod]
	elif have != "":
		hint = "[E] Vaihda %s %s → %s   [Q] vaihda väriä" % [have, prod, col]
	else:
		hint = "[E] Ota %s %s   [Q] vaihda väriä" % [col, prod]
	if not e:
		return
	if have == col:
		bag.erase(prod)
		_update_carry()
		Sfx.nappi("poiminta", -3.0, 0.85)
	else:
		bag[prod] = col
		walker.set_carrying(true)
		Sfx.nappi("poiminta")


## Valittu väri nousee lokerossa esiin.
## Hyllyn kohdalla Q palauttaa viimeksi otetun tuotteen (items: tuote -> [nimi, hinta]).
func _return_logic(items: Dictionary) -> void:
	var last := ""
	for k in items:
		if cart.has(k):
			last = k
	if last == "":
		return
	hint += "   [Q] palauta %s" % items[last][0]
	if Input.is_action_just_pressed("bell"):
		cart.erase(last)
		_update_carry()
		Sfx.nappi("poiminta", -3.0, 0.85)


## Kassi kädessä vain, jos siinä on jotain.
func _update_carry() -> void:
	walker.set_carrying(has_beer or not cart.is_empty() or not bag.is_empty())


func _highlight(prod: String, col: String) -> void:
	for p in _items:
		for c in _items[p]:
			var mi: MeshInstance3D = _items[p][c]
			var lift := 0.14 if p == prod and c == col else 0.0
			mi.position.y = mi.get_meta("y0") + lift
			mi.scale = Vector3.ONE * (1.4 if lift > 0.0 else 1.0)


func _total() -> float:
	var t := BEER_PRICE if has_beer else 0.0
	for k in cart:
		t += cart[k]
	return snappedf(t * price_mult, 0.01)


func _eur(v: float) -> String:
	return ("%.2f" % v).replace(".", ",")


func _update_grandpas(delta: float) -> void:
	for i in _queue.size():
		_step_toward(_queue[i], QUEUE_FRONT + QUEUE_STEP * i, delta)
	for g in _leaving.duplicate():
		if _step_toward(g, DOOR, delta):
			_leaving.erase(g)
			g.queue_free()

	if _queue.is_empty():
		_count_label.text = ""
		return
	var front := _queue[0]
	_count_label.position = front.position + Vector3(0, 2.6, 0)
	if not _queue_started:
		_count_label.text = ""
		return
	_count_t -= delta
	if _count_t <= 0.0:
		var line: String = COUNTING[_count_i % COUNTING.size()]
		_count_label.text = line
		if line.length() > 8:
			Sfx.babble(front, "mummo", line)
		else:
			Sfx.play_on(front, "coin", -2.0)
		_count_i += 1
		_count_t = 1.3
	_serve_t -= delta
	if _serve_t <= 0.0 and not front.has_meta("extra") and randf() < 0.55:
		# Harmaapää keksii vielä jotain: ässäarpa tai unohtunut paketti.
		var extra: Array = LAST_MINUTE.pick_random()
		front.set_meta("extra", true)
		_count_label.text = extra[0]
		_count_t = 2.5
		Sfx.babble(front, "mummo", extra[0])
		_cashier_say(extra[1])
		_serve_t = extra[2]
		return
	if _serve_t <= 0.0:
		_queue.pop_front()
		_leaving.append(front)
		_cashier_say(CASHIER_LINES.pick_random())
		_serve_t = randf_range(5.0, 8.0)
		_count_i = 0


## Liikuttaa hahmoa kohti pistettä. Palauttaa true kun perillä.
func _step_toward(n: Node3D, goal: Vector3, delta: float) -> bool:
	var to_g := goal - n.position
	to_g.y = 0.0
	if to_g.length() < 0.05:
		n.play("Idle_Talking" if n == _front() and _queue_started else "Idle", 0.3)
		n.rotation.y = lerp_angle(n.rotation.y, B.yaw_to(Vector3(0, 0, 1)), 1.0 - exp(-4.0 * delta))
		return true
	n.rotation.y = lerp_angle(n.rotation.y, B.yaw_to(to_g), 1.0 - exp(-6.0 * delta))
	n.position += to_g.normalized() * minf(GRANDPA_SPEED * delta, to_g.length())
	n.play("Walk", 0.25, GRANDPA_SPEED / 1.4)
	return false


func _front() -> Node3D:
	return _queue[0] if not _queue.is_empty() else null


func _spawn_neighbor() -> void:
	_neighbor_spawned = true
	neighbor = Neighbor.new()
	neighbor.position = DOOR
	neighbor.target = walker
	var wps: Array[Vector3] = [
		Vector3(-3, 0, 5.5), Vector3(-7, 0, 5.5), Vector3(-7, 0, -6.8), Vector3(-3, 0, -6.8),
		Vector3(3.5, 0, -6.8), Vector3(3.5, 0, 5.5),
	]
	neighbor.waypoints = wps
	neighbor.pauses = {2: 2.0, 4: 1.5, 5: 1.0}
	neighbor.busted.connect(func() -> void: busted.emit())
	add_child(neighbor)


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _cashier_say(text: String, t := 2.0) -> void:
	_cashier_bubble.text = text
	_cashier_t = t
	_cashier.play("Idle_Talking", 0.3)
	Sfx.babble(_cashier, "kassa", text)


# --- Rakennus ----------------------------------------------------------------

func _build_room() -> void:
	var kerma := Color(0.86, 0.85, 0.8)
	# Vaalea terrazzolattia, pestävä alaosa seinissä ja takaseinällä ketjun keltainen otsalista sinisin raidoin (Kyltit.kk_market). Etuseinä on matala kameran takia, törmäys täyskorkea.
	S.huone(self, HALF, WALL_H, K.lattia(5, Color(0.5, 0.5, 0.46), Color(0.36, 0.35, 0.33), 1.0),
		K.tapetti(kerma, kerma, kerma, 3, 0.3, 0.12, 1.1, Color(0.62, 0.66, 0.68)), {}, Color(0.3, 0.3, 0.32), S.ETU_H, 0.12)
	S.laatikko(self, Vector3(HALF.x * 2.0, 0.5, 0.03), Vector3(0, 3.22, -HALF.y + 0.015), K.emali(Kyltit.KK_KELTA))
	S.laatikko(self, Vector3(HALF.x * 2.0, 0.05, 0.034), Vector3(0, 2.94, -HALF.y + 0.017), K.emali(Kyltit.KK_SINI))
	S.laatikko(self, Vector3(2.4, 0.05, 0.2), Vector3(0, S.ETU_H + 0.02, HALF.y + 0.07), K.emali(Kyltit.KK_SINI))
	S.aseta(self, S.kuramatto(Vector2(2.2, 1.2)), Vector3(0, 0, 8.2))
	var exit := B.sign_plate(B.sign_pole(self, Vector3(1.7, 0, 8.6), 1.78), "ULOS", Color(0.05, 0.55, 0.25), Color.WHITE, 0.22, 36, Color.WHITE, "lihava", {"yksi": true})  # teksti kameraan päin, takana kiinnikkeet
	exit.position.y = 1.9
	Kyltit.tolppaan(exit)
	for z: float in [-6.0, -0.5, 5.0]:
		S.aseta(self, S.loisteputki(1.5), Vector3(-HALF.x, 3.0, z), Vector3(1, 0, 0))
		S.aseta(self, S.loisteputki(1.5), Vector3(HALF.x, 3.0, z), Vector3(-1, 0, 0))

	# Hyllysaarekkeet (1,2 x 1,9 x 9 m, kuten ennenkin): etu +X, tarjouspääty oven puolella.
	var saarekkeet := [[-9.0, ["pesu", "hygienia", "paperi"], ["elain", "pesu", "paperi"], "limsa", "PESU · PAPERI"],
		[-5.0, ["keksit", "makeiset", "limsa"], ["murot", "pasta", "mausteet"], "kahvi", "KEKSIT · LIMSAT"],
		[-1.0, ["kahvi", "sailykkeet", "leipa"], ["sailykkeet", "mausteet", "kahvi"], "keksit", "KAHVI · SÄILYKKEET"]]
	for i in 3:
		var q: Array = saarekkeet[i]
		S.aseta(self, Myymala.gondoli(9.0, 1.9, 1.2, q[1], q[2], q[3], 40 + i), Vector3(q[0], 0, -1.5), Vector3(1, 0, 0))
		var ky := Myymala.tolppakyltti(q[4], Color(0.1, 0.22, 0.45), 1.74, 2.2, 0.26, 42)
		ky.position = Vector3(q[0], 0, 2.42)
		add_child(ky)
	var kortit := [["LIMSA 1,5 L", "9,90", "+ pantti"], ["KAHVI 500 G", "16,90", "pkt"], ["KEKSIT", "5,95", "pkt"]]
	for i in 3:
		var ko := Myymala.tarjouskortti(kortit[i][0], kortit[i][1], kortit[i][2], Vector2(0.62, 0.4))
		ko.position = Vector3(saarekkeet[i][0], 1.64, 2.56)
		ko.rotation.x = -0.12
		add_child(ko)

	# Maitokaappi ja hevi vapaalle seinälle, pakasteallas niiden väliin.
	S.aseta(self, Myymala.kylmahylly(6.4, 2.1, 0.85, ["jogurtti", "maito", "maito", "juusto"], 21), Vector3(4.4, 0, -HALF.y))
	var maito := B.sign_plate(self, "MAITO · JUUSTO", Color(0.12, 0.32, 0.65), Color.WHITE, 0.5, 90, Color.WHITE, "lihava", {"ruuvit": 0.0, "kuluma": 0.1})
	maito.position = Vector3(4.4, 2.55, -HALF.y + 0.08)
	S.aseta(self, Myymala.hevihylly(8, 1), Vector3(HALF.x, 0, -5.4), Vector3(-1, 0, 0))
	var hevi := B.sign_plate(self, "HEDELMÄT · VIHANNEKSET", Color(0.1, 0.42, 0.2), Color.WHITE, 0.36, 62, Color.WHITE, "lihava", {"ruuvit": 0.0, "kuluma": 0.1})
	hevi.position = Vector3(HALF.x - 0.04, 2.1, -5.4)
	hevi.rotation.y = -PI / 2.0
	S.aseta(self, Myymala.hevivaaka(), Vector3(11.4, 0, -2.5), Vector3(-1, 0, 0))
	S.aseta(self, Myymala.pakasteallas(3.6, 1.7, 31), Vector3(6.9, 0, -4.6), Vector3(1, 0, 0))
	var pak := Myymala.tolppakyltti("PAKASTEET", Color(0.12, 0.32, 0.65), 0.88, 1.75, 0.24, 40)
	pak.position = Vector3(6.9, 0, -4.6)
	add_child(pak)

	# Pullonpalautus vasemmalla seinällä, ilmoitustaulu ja kello, kärryt ja korit oven vieressä, lehdet kassan jälkeen.
	S.aseta(self, Myymala.pullonpalautus(), Vector3(-HALF.x, 0, 2.6), Vector3(1, 0, 0))
	var lava := Kaljakori.rakenna(self, Color(0.62, 0.05, 0.05), "KOFFI")
	lava.position = Vector3(-11.55, 0, 3.4)
	S.aseta(self, S.ilmoitustaulu(Vector2(1.3, 0.9), 4, "MYYDÄÄN · OSTETAAN"), Vector3(-HALF.x, 1.75, 3.9), Vector3(1, 0, 0))
	S.aseta(self, S.kello(0.2, S.kello_min(self)), Vector3(0.0, 2.45, -HALF.y))
	S.aseta(self, Myymala.ostoskorit(), Vector3(-1.95, 0, 8.45))
	S.aseta(self, Myymala.ostoskarryt(6), Vector3(9.6, 0, 8.45))
	S.aseta(self, Myymala.lehtihylly(1.6, 4), Vector3(HALF.x, 0, 7.1), Vector3(-1, 0, 0))
	S.aseta(self, S.sammutin(), Vector3(HALF.x, 0.9, 3.2), Vector3(-1, 0, 0))

	# Oluthylly takaseinällä.
	_olutkaappi(Vector3(-6, 0, -8.4))
	var beer_sign := B.sign_plate(self, "OLUET", Kyltit.KK_PUNA, Color.WHITE, 0.46, 72, Color.WHITE, "lihava", {"ruuvit": 0.0, "kuluma": 0.1})
	beer_sign.position = Vector3(-6, 2.605, -8.82)  # kaapin katon (2,3 m) ja otsalistan (2,915 m) väliin

	_build_telineet()

	for p in [Vector3(-8, 3.2, -3), Vector3(0, 3.2, -3), Vector3(8, 3.2, 3), Vector3(-6, 3.2, 5)]:
		var l := OmniLight3D.new()
		l.position = p
		l.omni_range = 12.0
		l.light_energy = 0.25
		l.light_specular = 0.15  # kiiltävä lattia: ei valopilkkuja joka lampusta
		add_child(l)


## Toimintopisteiden telineet: grilliallas vasemmalla seinällä sekä rauta-, kotiviini-, leipä- ja karkkiteline etuseinää vasten (hyllyt
## myymälään päin, myytävä tuote päällisellä, jonka kamera näkee).
func _build_telineet() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# Grilliallas: makkarapaketit, päädyssä tulitikut ja hiilisäkit.
	var ga := GRILL_SPOT + Vector3(-1.3, 0, 0)
	S.aseta(self, Myymala.pakasteallas(2.4, 1.2, 3, "makkara", false), ga, Vector3(1, 0, 0))
	S.laatikko(self, Vector3(1.0, 0.03, 0.5), ga + Vector3(0, 0.9, 0.85), K.rosteri())
	var e := S.Era.new()
	for i in 8:  # tulitikkurasiat: keltainen etiketti, raapaisupinta kyljessä
		var p := ga + Vector3(-0.3 + (i % 4) * 0.13, 0.94 + (i / 4) * 0.024, 0.8 + (i % 2) * 0.03)
		e.laatikko(Vector3(0.1, 0.022, 0.06), p, Color(0.93, 0.9, 0.82), Vector3(0, i * 13.0 - 40.0, 0))
		e.laatikko(Vector3(0.088, 0.002, 0.05), p + Vector3(0, 0.012, 0), Color(0.95, 0.75, 0.12), Vector3(0, i * 13.0 - 40.0, 0))
		e.laatikko(Vector3(0.03, 0.002, 0.03), p + Vector3(0, 0.0132, 0), Color(0.75, 0.1, 0.08), Vector3(0, i * 13.0 - 40.0, 0))
	var t := Tavarat.new()
	for i in 4:  # grillihiilisäkit lattialla altaan päässä
		t.lisaa(Tavarat.PUSSI, Transform3D(Basis(Vector3.UP, PI / 2.0 + rng.randf_range(-0.15, 0.15)), Vector3(-11.55 + (i % 2) * 0.32, (i / 2) * 0.02, 4.55 + (i / 2) * 0.3)),
			Vector3(0.36, 0.55, 0.2), Color(0.32, 0.2, 0.12), 0.72)
	_kyltti("GRILLI", Color(0.8, 0.15, 0.1), ga + Vector3(-0.35, 0, 0), 0.88, 1.45, 0.2, 36)

	# Leipäteline: korvapuustit ja lihapiirakat vadeilla.
	S.aseta(self, Myymala.teline(["leipa", "leipa"], Color(0.72, 0.52, 0.32), 12, true), BAKERY_SPOT + Vector3(0, 0, 1.2), Vector3(0, 0, -1))
	for q: Array in [["pulla", -0.24], ["piirakka", 0.24]]:
		var vati := BAKERY_SPOT + Vector3(q[1], 1.08, 1.2)
		e.laatikko(Vector3(0.44, 0.008, 0.4), vati, Color(0.86, 0.87, 0.88))
		e.laatikko(Vector3(0.4, 0.002, 0.36), vati + Vector3(0, 0.005, 0), Color(0.93, 0.88, 0.76))
		for i in 9:
			var p := vati + Vector3((i % 3 - 1) * 0.13, 0.008, (i / 3 - 1) * 0.12)
			if q[0] == "pulla":
				Myymala.korvapuusti(e, p, rng.randf_range(-20.0, 20.0))
			else:
				Myymala.lihapiirakka(e, p, rng.randf_range(-25.0, 25.0))
	_kyltti("LEIPÄ", Color(0.8, 0.55, 0.2), BAKERY_SPOT + Vector3(0, 0, 1.4), 1.08, 1.5, 0.14, 26)

	# Karkkiteline: suklaalevyt pinoissa.
	S.aseta(self, Myymala.teline(["makeiset", "keksit"], Color(0.88, 0.89, 0.9), 14), CANDY_SPOT + Vector3(0, 0, 1.2), Vector3(0, 0, -1))
	for i in 10:
		for k in rng.randi_range(2, 6):
			var b := Basis(Vector3.UP, rng.randf_range(-0.08, 0.08)) * Basis(Vector3.RIGHT, -PI / 2.0)
			t.lisaa(Tavarat.LAATIKKO, Transform3D(b, CANDY_SPOT + Vector3(-0.37 + (i % 5) * 0.185, 1.072 + k * 0.012, 1.13 + (i / 5) * 0.2 + 0.0)), Vector3(0.155, 0.075, 0.011),
				[Color(0.1, 0.25, 0.7), Color(0.45, 0.15, 0.5), Color(0.75, 0.1, 0.12), Color(0.9, 0.7, 0.15), Color(0.3, 0.17, 0.1)][i % 5], 0.1 + (i % 5) * 0.17)
	_kyltti("KARKIT", Color(0.6, 0.12, 0.35), CANDY_SPOT + Vector3(0, 0, 1.4), 1.08, 1.5, 0.14, 26)

	# Kotiviiniteline: turbohiivapussit pystyssä ja sokeripaketit; lasipullo ja vesilukko päädyssä.
	S.aseta(self, Myymala.teline(["mausteet", "sailykkeet"], Color(0.84, 0.85, 0.86), 16), BREW_SPOT + Vector3(0, 0, 1.2), Vector3(0, 0, -1))
	for i in 8:
		var turbo := i < 4
		t.lisaa(Tavarat.PUSSI if turbo else Tavarat.LAATIKKO, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.1, 0.1)),
			BREW_SPOT + Vector3(-0.38 + (i % 4) * 0.15, 1.066, 1.3 if turbo else 1.1)), Vector3(0.13, 0.19, 0.045) if turbo else Vector3(0.1, 0.17, 0.07),
			Color(0.15, 0.25, 0.6) if turbo else Color(0.93, 0.94, 0.95), 0.45 if turbo else 0.27)
	Myymala.lasipullo(self, BREW_SPOT + Vector3(0.33, 1.066, 1.2))
	_kyltti("KOTIVIINI", Color(0.45, 0.1, 0.3), BREW_SPOT + Vector3(0, 0, 1.4), 1.08, 1.5, 0.14, 26)

	# Rautateline: jeesusteippi- ja sähköteippirullat, nippusidepussit ja lamput.
	S.aseta(self, Myymala.teline(["hygienia", "elain"], Color(0.5, 0.52, 0.55), 18), TARVIKE_SPOT + Vector3(0, 0, 1.2), Vector3(0, 0, -1))
	for i in 6:
		var iso := i < 3
		Myymala.teippirulla(e, TARVIKE_SPOT + Vector3(-0.36 + (i % 3) * (0.13 if iso else 0.1), 1.066, 1.3 if iso else 1.1), 0.055 if iso else 0.036, 0.05 if iso else 0.02,
			2 if iso else 4, Color(0.6, 0.62, 0.62) if iso else Color(0.1, 0.22, 0.7))
	for i in 6:
		t.lisaa(Tavarat.PUSSI, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.12, 0.12)), TARVIKE_SPOT + Vector3(0.1 + (i % 3) * 0.14, 1.066, 1.1 + (i / 3) * 0.2)),
			Vector3(0.11, 0.2, 0.02), Color(0.93, 0.93, 0.9), 0.62)
	_kyltti("RAUTA", Color(0.2, 0.22, 0.25), TARVIKE_SPOT + Vector3(0, 0, 1.4), 1.08, 1.5, 0.14, 26)
	e.valmis(self, "Telineiden tavarat")
	t.valmis(self)


func _kyltti(teksti: String, pohja: Color, at: Vector3, y0: float, y: float, kork: float, fontti: int) -> void:
	var ky := Myymala.tolppakyltti(teksti, pohja, y0, y, kork, fontti)
	ky.position = at
	add_child(ky)


func _build_checkout() -> void:
	S.aseta(self, Myymala.kassatiski(), Vector3(9, 0, 5.2), Vector3(-1, 0, 0))
	S.aseta(self, Myymala.tupakkakaappi(), Vector3(HALF.x, 1.05, 5.0), Vector3(-1, 0, 0))
	S.aseta(self, S.laatikosto(1.5, 0.9, 0.4, 3, 3, Color(0.8, 0.8, 0.78)), Vector3(HALF.x, 0, 5.0), Vector3(-1, 0, 0))
	# Kassakyltti roikkuu tiskin yllä.
	var till_sign := B.sign_plate(self, "KASSA", Kyltit.KK_KELTA, Kyltit.KK_PUNA, 0.4, 70, Kyltit.KK_SINI, "lihava", {"laji": Kyltit.AKRYYLI, "ruuvit": 0.0, "hehku": 0.7})
	till_sign.position = Vector3(9, 2.7, 5.2)
	till_sign.rotation.y = PI / 2.0
	for dz in [-0.3, 0.3]:
		B.mesh(self, B.cyl(0.008, 0.008, 0.8, 4), Vector3(9, 3.1, 5.2 + dz), Color(0.3, 0.3, 0.3))
	S.yhdista(self)
	_cashier = Looks.make(self, Looks.CASHIER)
	_cashier.position = Vector3(10.2, 0, 5.2)
	_cashier.rotation.y = B.yaw_to(Vector3(-1, 0, 0))
	_cashier_bubble = B.bubble(self, Vector3(10.2, 2.3, 5.2), Color.WHITE, 0.7)
	# Jonopaikkamerkit lattiassa.
	for i in 5:
		var ring := MeshInstance3D.new()
		ring.mesh = B.cyl(0.5, 0.5, 0.02)
		ring.material_override = B.unshaded(Color(1, 0.85, 0.1, 0.35))
		ring.position = QUEUE_FRONT + QUEUE_STEP * i + Vector3(0, 0.02, 0)
		add_child(ring)


func _grandpa(pos: Vector3, i: int) -> Node3D:
	var g := Looks.make(self, Looks.GRANDPAS[i % Looks.GRANDPAS.size()])
	Looks.hunch(g, 0.4)
	g.position = pos
	g.rotation.y = B.yaw_to(Vector3(0, 0, 1))
	B.guide(g, "Harmaapää", Vector3(0, 2.05, 0), 36, Color(0.85, 0.85, 0.85), true)
	return g
