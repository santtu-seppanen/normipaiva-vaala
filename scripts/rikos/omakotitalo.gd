extends "res://scripts/rikos/osa.gd"
## Kajaanin omakotitalo (#130): kallein koti ja tarinan isoin tavoite luvun 7 jälkeen (docs/tarinarunko.md päätös 10).
##
## Paikka: Hakakatu 14 Lehtikankaalla (OSM 825143739, omakotitalo 107 m², harjakatto laserista). Lehtikankaan
## pientaloalue on sama Kajaanin kaupungin ilmakuvissa 1987, 2001 ja 2021 (tools/kartta/LUEMINUT.md "Omakotitalo").
## Talon ikää, väriä ja sisätilaa ei tiedetä: sisätila on 70-luvun tupakeittiö (kamppa_interior.gd "talo").
##
## Kauppa: kun luku 7 on tehty (toimeentulo ja asunto, muutto_kajaani.gd luku7_tehty), talon pihaan tulee MYYTÄVÄNÄ-
## kyltti ja välittäjä (puhuja "talon_valittaja", näyttö NAYTTO). Kaksi tapaa:
##  - pankkilaina (Osuuspankki): käsiraha KASIRAHA mk, loput ERA mk/aamu. Pankki vaatii vakituisen työn (lippu
##    tehdas_palkattu), ei velkaa mopopojille (velka.gd) eikä kuumuutta PANKKI_KUUMUUS tai yli. RASTIT_MAX maksamatonta
##    erää peräkkäin: pankki ottaa talon, ja käsiraha menee.
##  - käteinen HINTA mk: kuumuudella LIKAINEN_KUUMUUS tai yli talo on "likainen" (huumerahaa, kuumuus +LIKAINEN_LISA),
##    ja pidätys vie sen takavarikkoon.
## Kulut: sähkö ja lämmitys LAMMITYS mk/aamu (maksamatta jäänyt ei kerry).
##
## Kaupan jälkeen välianimaatio (cutscene.gd talon_avaimet) ja ensimmäinen ilta talossa (legendaarinen hetki
## "oma_talo", lavastettu). Talo on sen jälkeen koti: ovesta sisään (main.gd _enter_talo, tila "in_talo"), sänky
## vaihtaa päivän ja aamu alkaa talosta (main.gd _talo_morning), samoin sammuminen Kajaanissa.
## Liput: talo_ostettu. Ensimmäiset: talo_naytto, oma_talo.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")

const TALO := 825143739  # Hakakatu 14 (OSM)
const KATU := "Hakakatu"
const OSOITE := "Hakakatu 14"
const NAYTTO := Vector2(12 * 60, 18 * 60)
const HINTA := 9000
const KASIRAHA := 1800  # 20 %
const ERA := 15.0
const LAMMITYS := 2.0
const RASTIT_MAX := 5
const PANKKI_KUUMUUS := 30.0
const LIKAINEN_KUUMUUS := 50.0
const LIKAINEN_LISA := 8.0
const OVI_R := 1.8
const VALITTAJA_R := 2.6
const KATOS_YLA := 2.59  # kajaani.gd _door_mesh: oven katoksen yläpinta

const VALITTAJA_LOOK := {"model": "female", "shirt": Color(0.86, 0.3, 0.36), "pants": Color(0.18, 0.18, 0.22),
	"skirt": Color(0.18, 0.18, 0.22), "shorts_y": 0.55, "bare_skin": Color(0.62, 0.5, 0.44), "shoes": Color(0.12, 0.1, 0.1),
	"shoe": "kavelykenka", "hair": "Hair_Long", "hair_color": Color(0.62, 0.42, 0.2), "height": 1.66, "bulk": -0.1,
	"shoulders": -0.4, "muscle": -0.8}
const VALITTAJA_EKA := "Päivää! Hakakatu neljätoista, Lehtikankaan rauhallisin katu. Puutalo, tupakeittiö, kaks makkaria ja sauna. Saa kattoa."
const VALITTAJA_TERVE := ["Tervetuloa taas näyttöön. Talo on vielä myynnissä, mutta ei kauaa.",
	"No päivää! Ootteko miettineet? Pankki kyllä soittaa, jos paperit on kunnossa."]
const TIEDOT := "Hinta yhdeksäntuhatta. Pankkilainalla käsiraha tuhatkahdeksansataa ja loput viistoista päivässä. Osuuspankki haluaa nähdä vakituisen työpaikan ja puhtaat paperit. Käteisellä saa heti."
const LAINA_OK := "Pankki sanoi kyllä! Tuhatkahdeksansataa nyt, loput erissä. Onneksi olkoon."
const KATEINEN_OK := "Käteisellä? No... yhdeksäntuhatta. Lasketaan yhdessä."
const LIKAINEN_RIVI := "Kymppejä ja vitosia muovipussissa. Mää en kysy mitään, mutta mää en myöskään unohda."
const EI_NYT := "Miettikää rauhassa. Näyttö on joka päivä kahdestatoista kuuteen."
const ILTA := "Ensimmäinen ilta omassa talossa. Lattia natisee, ja jääkaappi hurisee. Kaikki on omaa."
const ILTA_HELENA := "Ensimmäinen ilta omassa talossa. Helena istuu nojatuolissa ja sanoo: \"Tässä voi asua.\""
const PANKKI_VEI := "Pankki otti talon: %d lainaerää jäi maksamatta. Käsiraha meni, avaimet palautettiin."
const TAKAVARIKKO := "Poliisi takavarikoi Hakakadun talon: se maksettiin huumerahalla."

var omistaja := false  # talo on oma (koti)
var laina := 0.0  # lainaa jäljellä mk
var rastit := 0
var likainen := false
var osto_day := -1
var tavattu := false
var _aamu_rivi := ""

var _k := {}  # Kajaanin solmut: root, ovi, kyltti, posti, myytava, valittaja, ovi_p (oven edusta), out (ulos)


func _init() -> void:
	talkers = ["talon_valittaja"]


func _t() -> RefCounted:
	return game.quests.tarina


func _velka() -> int:
	var ve = game.rikos_osa("velka")
	return int(ve.velka) if ve != null else 0


## Talo tarjolla: luku 7 tehty (toimeentulo ja asunto) eikä taloa ole vielä ostettu.
func myynnissa() -> bool:
	if omistaja:
		return false
	var mk = game.rikos_osa("muutto_kajaani")
	return mk != null and mk.luku7_tehty()


func naytto() -> bool:
	return myynnissa() and game._between(game.clock_min, NAYTTO)


## Pankin syy olla myöntämättä lainaa ("" = laina käy).
func pankin_syy() -> String:
	if not _t().lippu("tehdas_palkattu"):
		return "pankki vaatii vakituisen työn"
	if _velka() > 0:
		return "velkaa %d mk" % _velka()
	if _t().arvo("kuumuus") >= PANKKI_KUUMUUS:
		return "pankki on kuullut huhuja"
	if game.money < KASIRAHA:
		return "käsirahaan %d mk" % KASIRAHA
	return ""


# --- Kajaanin talo ja piha -----------------------------------------------------------------------------------------

## Ovi kadun puoleiselle seinälle (kuten muutto_kajaani.gd _rakenna_ovi), nimikyltti, postilaatikko kadun reunaan,
## MYYTÄVÄNÄ-kyltti ja välittäjä pihalle.
func _rakenna(k: Node3D) -> void:
	var bd: Dictionary = k._bld(TALO)
	if bd.is_empty():
		return
	var pts: PackedVector2Array = k._pts(bd.pts)
	var e: Array = k._edge_facing(pts, KATU, 5.0)
	if e.is_empty():
		var dr: Array = k._door_for(pts, k._base_of(pts) + 0.25, false)
		e = [dr[0], dr[1], 4.0]
	var out: Vector2 = e[1]
	var m: Vector2 = e[0]
	var root := Node3D.new()
	root.name = "Omakotitalo"
	k.add_child(root)
	_k = {"root": root}
	var ovi := Node3D.new()
	ovi.name = "TaloOvi"
	root.add_child(ovi)
	var gy: float = k.h(m.x + out.x * 0.8, m.y + out.y * 0.8)
	ovi.position = Vector3(m.x, gy, m.y) + Vector3(out.x, 0, out.y) * 0.05
	ovi.rotation.y = atan2(out.x, out.y)
	var door := MeshInstance3D.new()
	door.mesh = k._door_mesh(Color(0.55, 0.22, 0.14))
	ovi.add_child(door)
	var kyl: Node3D = B.sign_plate(ovi, OSOITE.to_upper(), Color(0.12, 0.2, 0.42), Color(0.95, 0.95, 0.9), 0.18, 34)
	kyl.position = Vector3(0, KATOS_YLA + 0.06 + float(kyl.get_meta("height")) * 0.5, 0.06)
	_k["ovi"] = ovi
	_k["kyltti"] = kyl
	var op := m + out * 1.3
	_k["ovi_p"] = Vector3(op.x, k.h(op.x, op.y), op.y)
	_k["out"] = Vector3(out.x, 0, out.y)
	# Kadun reuna: oven edestä ulos, kunnes ollaan tiellä (enintään 14 m), ja siitä 1,5 m takaisin pihan puolelle.
	var reuna := m + out * 6.0
	for i in range(2, 15):
		var q := m + out * float(i)
		if k.surface_at(Vector3(q.x, 0, q.y)) == "asphalt":
			reuna = m + out * maxf(float(i) - 1.5, 3.0)
			break
	var sivu := Vector2(-out.y, out.x)
	_k["posti"] = _postilaatikko(root, k, reuna + sivu * 1.6, out)
	_k["myytava"] = _myytava(root, k, reuna - sivu * 1.8, out)
	var vp := m + out * 3.0 - sivu * 1.2
	var va := Looks.make(root, VALITTAJA_LOOK)
	va.name = "Valittaja"
	# Maa viettää kenkien välillä: korkeus ylimmästä kohdasta kenkien alta, muuten toinen kenkä painuu maahan (V-619).
	var vy := -INF
	for dx: float in [-0.16, 0.0, 0.16]:
		for dz: float in [-0.16, 0.0, 0.16]:
			vy = maxf(vy, k.h(vp.x + dx, vp.y + dz))
	va.position = Vector3(vp.x, vy, vp.y)
	va.rotation.y = atan2(-(out.x + sivu.x * 0.4), -(out.y + sivu.y * 0.4))  # malli katsoo -Z:aan: kasvot kadulle
	va.play("Idle", 0.0)
	_k["valittaja"] = va
	_paivita()


## Postilaatikko tolpassa (vihreä peltilaatikko, luukku kadulle päin) ja nimilappu.
func _postilaatikko(root: Node3D, k: Node3D, p: Vector2, out: Vector2) -> Node3D:
	var n := Node3D.new()
	n.name = "Postilaatikko"
	root.add_child(n)
	n.position = Vector3(p.x, k.h(p.x, p.y), p.y)
	n.rotation.y = atan2(out.x, out.y)
	B.mesh(n, B.boxm(Vector3(0.08, 1.05, 0.08)), Vector3(0, 0.525, 0), Color(0.42, 0.3, 0.2))
	var vihrea := Color(0.16, 0.38, 0.22)
	B.mesh(n, B.boxm(Vector3(0.36, 0.3, 0.48)), Vector3(0, 1.2, 0), vihrea)
	B.mesh(n, B.cyl(0.18, 0.18, 0.48, 14), Vector3(0, 1.35, 0), vihrea, Vector3(90, 0, 0))
	B.mesh(n, B.boxm(Vector3(0.3, 0.26, 0.012)), Vector3(0, 1.22, 0.245), Color(0.13, 0.32, 0.18))
	B.mesh(n, B.boxm(Vector3(0.1, 0.02, 0.02)), Vector3(0, 1.3, 0.255), Color(0.8, 0.8, 0.78))
	var lappu := B.sign_plate(n, "14", Color(0.96, 0.96, 0.92), Color(0.08, 0.08, 0.1), 0.07, 24)
	lappu.position = Vector3(0, 1.13, 0.255)
	return n


## MYYTÄVÄNÄ-kyltti kahdessa tolpassa kadun reunassa (B.sign_plate, CLAUDE.md "Kyltit").
func _myytava(root: Node3D, k: Node3D, p: Vector2, out: Vector2) -> Node3D:
	var n := Node3D.new()
	n.name = "Myytavana"
	root.add_child(n)
	n.position = Vector3(p.x, k.h(p.x, p.y), p.y)
	n.rotation.y = atan2(out.x, out.y)
	for sx: float in [-0.55, 0.55]:
		B.mesh(n, B.boxm(Vector3(0.07, 1.7, 0.07)), Vector3(sx, 0.85, 0), Color(0.88, 0.88, 0.85))
	var kyl := B.sign_plate(n, "MYYTÄVÄNÄ\nNÄYTTÖ 12–18", Color(0.96, 0.95, 0.9), Color(0.75, 0.1, 0.1), 0.2, 40,
		Color(0.75, 0.1, 0.1))
	kyl.position = Vector3(0, 1.3, 0.05)
	return n


func _paivita() -> void:
	if _k.is_empty() or not is_instance_valid(_k.root):
		return
	(_k.myytava as Node3D).visible = myynnissa()
	var va: Node3D = _k.valittaja
	va.visible = naytto() or (game._talk_who == "talon_valittaja" and game._talk_box.is_open())


func tick_kajaani(e: bool) -> void:
	var k: Node3D = game.kajaani
	if k == null or not k.built:
		return
	if not myynnissa() and not omistaja:
		if k.spots.has("talo_ovi"):
			k.spots.erase("talo_ovi")
		if not _k.is_empty() and is_instance_valid(_k.root):
			(_k.root as Node3D).visible = false
		return
	if _k.is_empty() or not is_instance_valid(_k.root):
		_rakenna(k)
		if _k.is_empty():
			return
	(_k.root as Node3D).visible = true
	_paivita()
	var teksti := "[E] %s: koti" % OSOITE if omistaja else "[E] %s (myytävänä)" % OSOITE
	k.spots["talo_ovi"] = [_k.ovi_p, teksti, OVI_R]
	if game.state != "in_kajaani" or game._talk_box.is_open() or game.cutscene.busy or k.busy or k.riding:
		return
	if game._hint.text != "":
		return
	var va: Node3D = _k.valittaja
	var wp: Vector3 = k.walker.position
	if va.visible and Vector2(wp.x - va.position.x, wp.z - va.position.z).length() < VALITTAJA_R:
		game._talk_hint("talon_valittaja", va, true)


func kajaani_acted(kind: String) -> bool:
	if kind != "talo_ovi":
		return false
	if omistaja:
		game._enter_talo("ovi", "talo")
		return true
	if naytto():
		game._talk_open("talon_valittaja", _k.get("valittaja"))
	else:
		game._show_message("%s, myytävänä. Näyttö joka päivä %d–%d." % [OSOITE, int(NAYTTO.x / 60), int(NAYTTO.y / 60)], 3.5)
	return true


## Oven edusta ja ulospäin (Kajaanin kehyksessä): välianimaation lavastus ja jatko talosta ulos.
func oven_paikka() -> Dictionary:
	if _k.is_empty() or not is_instance_valid(_k.root):
		return {}
	return {"at": _k.ovi_p, "out": _k.out}


## Rakentaa talon solmut heti (jatko tallennuksesta talon sisältä tai aamu talossa ennen ensimmäistä Kajaanin ruutua).
func valmiiksi() -> void:
	var k: Node3D = game.kajaani
	if k != null and k.built and (_k.is_empty() or not is_instance_valid(_k.root)):
		_rakenna(k)


# --- Puhe ----------------------------------------------------------------------------------------------------------

func hello(who: String) -> String:
	if who != "talon_valittaja":
		return ""
	var va: Node3D = _k.get("valittaja")
	if va != null:
		va.play("Idle_Talking", 0.3)
	if not tavattu:
		tavattu = true
		game.tilat.first("talo_naytto", 0.2)
		return VALITTAJA_EKA
	return VALITTAJA_TERVE[game.day % VALITTAJA_TERVE.size()]


func options(who: String, o: Array) -> void:
	if who != "talon_valittaja" or not myynnissa():
		return
	o.append(game._opt("talo_tiedot", "Paljonko se maksaa?"))
	var syy := pankin_syy()
	o.append(game._opt("talo_laina", "Osta pankkilainalla (käsiraha %d mk, %s mk/päivä)" % [KASIRAHA, game._eur(ERA)],
		syy == "", syy, true))
	o.append(game._opt("talo_kateinen", "Osta käteisellä (%d mk)" % HINTA, game.money >= HINTA,
		"rahaa %s mk" % game._eur(game.money)))
	o.append(game._opt("talo_ei", "Mietin vielä."))


func choose(id: String) -> bool:
	if not id.begins_with("talo_") or game._talk_who != "talon_valittaja":
		return false
	match id:
		"talo_tiedot":
			game._talk_box.reply(TIEDOT, game._talk_options(), "")
		"talo_laina":
			if pankin_syy() != "":
				return true
			game.money -= KASIRAHA
			laina = float(HINTA - KASIRAHA)
			game._talk_box.reply(LAINA_OK, [], "")
			_kaupat()
		"talo_kateinen":
			if game.money < HINTA:
				return true
			game.money -= HINTA
			laina = 0.0
			var rivi := KATEINEN_OK
			if _t().arvo("kuumuus") >= LIKAINEN_KUUMUUS:
				likainen = true
				_t().muuta("kuumuus", LIKAINEN_LISA)
				rivi = LIKAINEN_RIVI
			game._talk_box.reply(rivi, [], "")
			_kaupat()
		"talo_ei":
			game._talk_box.reply(EI_NYT, [], "")
			game.get_tree().create_timer(1.6).timeout.connect(func() -> void:
				if game._talk_who == "talon_valittaja":
					game._talk_box.close())
		_:
			return false
	return true


## Kaupat tehty: avaimet välianimaatiossa, sitten ensimmäinen ilta talossa.
func _kaupat() -> void:
	omistaja = true
	osto_day = game.day
	rastit = 0
	_t().aseta_lippu("talo_ostettu")
	game.tilat.first("oma_talo", 0.5)
	game.get_tree().create_timer(1.8).timeout.connect(func() -> void:
		if game._talk_box.is_open():
			game._talk_box.close()
		_avaimet())


func _avaimet() -> void:
	var k: Node3D = game.kajaani
	var op := oven_paikka()
	if op.is_empty() or k == null:
		_ilta()
		return
	game.state = "cutscene"
	k.busy = true
	k.walker.controls_enabled = false
	game._hud.visible = false
	game._hint.text = ""
	for nd: Node3D in [k.walker, k.mopo, _k.valittaja]:
		if nd != null and not nd in game.cutscene.hide_nodes:
			game.cutscene.hide_nodes.append(nd)
	var kt: Transform3D = k.global_transform
	var cs: Node = game.cutscene
	var maa := func(p: Vector3) -> Vector3:
		var l: Vector3 = kt.affine_inverse() * p
		var y0: float = (kt * Vector3(l.x, k.h(l.x, l.z), l.z)).y
		return Vector3(p.x, maxf(cs._maa(p, y0), y0), p.z)
	var p := {"at": maa.call(kt * (op.at as Vector3)), "fwd": (kt.basis * (op.out as Vector3)).normalized(), "maa": maa,
		"kyltti": (_k.kyltti as Node3D).to_global(Vector3(0, float((_k.kyltti as Node3D).get_meta("height")) * 0.5, 0)),
		"pelaaja": Looks.player(), "valittaja": VALITTAJA_LOOK}
	cs.talon_avaimet(p, func() -> void:
		for nd: Node3D in [k.walker, k.mopo, _k.valittaja]:
			cs.hide_nodes.erase(nd)
		k.busy = false
		_ilta())


## Ensimmäinen ilta: kello vähintään 20, talon sisälle, Helena nojatuoliin (jos ei lähtenyt).
func _ilta() -> void:
	if game.clock_min < 20.0 * 60.0:
		game.clock_min = 20.0 * 60.0
	game._hud.visible = true
	game._enter_talo("ovi", "talo")
	var he = game.rikos_osa("helena")
	var helena: bool = he != null and not he.lahtenyt and _t().arvo("helena") >= 40.0
	if helena:
		game.talo_int.seat_guest(game.cutscene.HELENA, "nojatuoli")
	game._ending("oma_talo")
	game._show_message(ILTA_HELENA if helena else ILTA, 5.0)


# --- Päivä, tapahtumat ja tallennus --------------------------------------------------------------------------------

func aamu(_at_m: bool) -> String:
	var rivit: Array = []
	if _aamu_rivi != "":
		rivit.append(_aamu_rivi)
		_aamu_rivi = ""
	if not omistaja:
		return " ".join(rivit)
	var lammitys := minf(LAMMITYS, maxf(game.money, 0.0))
	game.money -= lammitys
	rivit.append("Talon sähkö ja lämmitys −%s mk." % game._eur(lammitys) if lammitys >= LAMMITYS
		else "Talon sähkö ja lämmitys jäi maksamatta.")
	if laina > 0.0:
		var era := minf(ERA, laina)
		if game.money >= era:
			game.money -= era
			laina -= era
			rastit = 0
			rivit.append("Lainaerä −%s mk (lainaa jäljellä %s mk)." % [game._eur(era), game._eur(laina)] if laina > 0.0
				else "Viimeinen lainaerä maksettu: talo on kokonaan sun.")
		else:
			rastit += 1
			if rastit >= RASTIT_MAX:
				rivit.append(PANKKI_VEI % rastit)
				_luovu()
				return " ".join(rivit)
			rivit.append("Lainaerä jäi maksamatta (%d / %d). Pankki lähetti muistutuksen." % [rastit, RASTIT_MAX])
	return " ".join(rivit)


## Talo menee (pankki tai takavarikko): taas myyntiin. Jos ollaan sisällä, ulos ovelle.
func _luovu() -> void:
	omistaja = false
	laina = 0.0
	rastit = 0
	likainen = false
	if game.state == "in_talo":
		game._on_talo_exited()


func on_event(ev: String, _data: Dictionary) -> void:
	if ev == "pidatys" and omistaja and likainen:
		_aamu_rivi = TAKAVARIKKO
		_luovu()


func riskit() -> Dictionary:
	if not omistaja:
		return {}
	var rivit: Array = []
	if laina > 0.0:
		rivit.append("Talolainaa %s mk, erä %s mk joka aamu. Maksamatta %d / %d." % [game._eur(laina), game._eur(ERA), rastit,
			RASTIT_MAX])
	if likainen:
		rivit.append("Talo on maksettu huumerahalla: pidätys vie sen.")
	return {"otsikko": "Talo: " + OSOITE, "rivit": rivit} if not rivit.is_empty() else {}


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("talo", "omistaja", omistaja)
	cfg.set_value("talo", "laina", laina)
	cfg.set_value("talo", "rastit", rastit)
	cfg.set_value("talo", "likainen", likainen)
	cfg.set_value("talo", "osto_day", osto_day)
	cfg.set_value("talo", "tavattu", tavattu)
	cfg.set_value("talo", "aamu_rivi", _aamu_rivi)


func load_from(cfg: ConfigFile) -> void:
	omistaja = bool(cfg.get_value("talo", "omistaja", false))
	laina = float(cfg.get_value("talo", "laina", 0.0))
	rastit = int(cfg.get_value("talo", "rastit", 0))
	likainen = bool(cfg.get_value("talo", "likainen", false))
	osto_day = int(cfg.get_value("talo", "osto_day", -1))
	tavattu = bool(cfg.get_value("talo", "tavattu", false))
	_aamu_rivi = str(cfg.get_value("talo", "aamu_rivi", ""))
