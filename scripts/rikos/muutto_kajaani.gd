extends "res://scripts/rikos/osa.gd"
## Luku 8 Muutto (#170, docs/tarinarunko.md "Luku 8: Muutto" ja "Loput"). Kun luku 7 on tehty (toimeentulo ja asunto),
## Kajaanin kämpän ovelle tulee kohta. Asunto ratkaisee talon: Helenan vuokrailmoitus (kaks huonetta ja keittiö) on
## keskustassa Pohjolankatu 12:ssa, Valjuksen ilmoitustaulun yksiö ja pomon kämppä Lehtikankaalla Sudenpolku 4:ssä
## (talot OSM:stä, assets/kajaani/kartta.json; kumpikin 90-luvun kerrostalo). Muuttoraha MUUTTORAHA mk (takuu ja
## ensimmäinen vuokra). Ovella kysytään kerran: "Muutetaanko? Tästä ei ole paluuta." Suostuttua yö Valjuksessa
## (main.gd _kajaani_morning) ja muuttopäivän aamuna loppu valitaan mittareista (valitse), loppukohtaus kämpän ovella
## (cutscene.gd tarina_loppu) ja päiväkirjaan LOPPU (endings.gd TARINA). Salaisen lopun ehdoilla Santtu tuo ensin
## mökin avaimet: Kajaani (loppu 6) tai Paapeli (loppu 7, kohtaus mökin pihalla). Loppujen 1–3 ja 7 jälkeen jatko alkaa
## Paapelista (1–3: velka ja kuumuus nollaan), loppujen 4–6 jälkeen Kajaanista kämpän ovelta. Muut loput jäävät
## haettaviksi: 1–3 ja 7 jälkeen ovi kysyy uudelleen, 4–6 jälkeen kämppä on koti (ovi vain kertoo sen).
## Liput: muuttoraha, muutettu, loppu_nahty ja loppu_<n> (n = 1–7). Vaiheet quests.gd luku_muutto.

const Looks := preload("res://scripts/looks.gd")
const B := preload("res://scripts/build.gd")
const TarinaTila := preload("res://scripts/tarina_tila.gd")
const MuuttoProps := preload("res://scripts/muutto_props.gd")

const MUUTTORAHA := 200
const KYSYMYS := "Muutetaanko? Tästä ei ole paluuta."
const EI_RAHAA := "Kajaanin kämppä. Muuttoon tarvitaan %d mk (takuu ja ensimmäinen vuokra). Sulla on %d mk."
const MUUTTO_OK := "Muutetaan."
const MUUTTO_EI := "Ei vielä."
const KOTI := "Kajaanin kämppä: koti. Muuttolaatikot on vielä purkamatta."
const KATOS_YLA := 2.59  # kajaani.gd _door_mesh: oven katoksen yläpinta
const KUORMA := "Muuttokuorma on jo tilattu."
## Talot: [OSM id, katu (oven puoli), osoite].
const TALOT := {
	"keskusta": [37974577, "Pohjolankatu", "Pohjolankatu 12"],
	"lehtikangas": [825143905, "Sudenpolku", "Sudenpolku 4"],
}
const PUHE_R := 1.8
const PAALLYSTE := 0.08  # Kajaanin katujen ja laattojen näkyvä pinta törmäysmaaston yllä (kajaani.gd: 0,06–0,08 m)
## Loppujen rajat (docs/tarinarunko.md "Loput", V-263 (2) ja (5)).
const KUUMUUS_PIDATYS := 90.0  # muuttoaamuna
const KUUMUUS_RATSATTU := 50.0  # ratsattu kämppä vie pidätykseen vain, jos kuumuus ei ole laskenut tämän alle
const HELENA_RAJA := 60.0
const LUOTTAMUS_RAJA := 70.0
const ISANTA_LUOTTAMUS := 100.0
const ISANTA_HELENA := 80.0
## Paapelin legendat salaiseen loppuun: mökin legendaariset hetket ja onnellinen loppu (endings.gd).
const PAAPELIN_LEGENDAT := ["savusauna", "tynnyrisauna", "mokkibileet"]
## Loppu n -> endings.gd id.
const LOPPU_ID := {1: "tarina_pidatetty", 2: "tarina_perinta", 3: "tarina_kuriiri", 4: "tarina_harmaa",
	5: "tarina_yksin", 6: "tarina_normipaiva", 7: "tarina_isanta"}
## Jatko Paapelista: aamun teksti lopun mukaan.
const PAAPELIIN := {
	1: "Vuosi Kajaanin putkassa. Santtu haki vankilan portilta: \"Patja on vielä kuistilla.\"\n",
	2: "Sinut jätettiin Paapelin mökin pihaan vain kassi mukana.\n",
	3: "Lehtikankaan kämppä jäi tyhjäksi. Paapelin kuisti odotti, ja Santtu keitti kahvit kysymättä mitään.\n",
	7: "Helena muutti Paapeliin. Santtu lähti Ouluun ja jätti avaimet naulaan.\n",
}
## Omakotitalo (#130, V-277) lopuissa: talo ei muuta loppua (tarinarunko päätös 10), mutta jatko Paapelista (1–3 ja 7)
## vie sen, ja aamun tekstissä kerrotaan miten. Loput 4–6 jättävät talon (aamut alkavat talosta, main.gd _kajaani_koti).
const TALO_LOPPU := {
	1: "Hakakadun talo meni pankille: vankilavuonna lainaerät jäivät maksamatta.\n",
	2: "Hakakadun talo myytiin, ja rahat menivät mopopojille.\n",
	3: "Hakakadun talo myytiin pois. Kahta tyhjää kotia ei jaksanut.\n",
	7: "Hakakadun talo myytiin, ja rahoilla Paapelin mökkiin tuli uusi katto.\n",
}
const TALO_JAA := "Hakakatu 14 on yhä sun: kämppä arkeen, oma piha viikonloppuihin."
const SANTTU_AVAIMET := "Tässä on mökin avaimet. Kumman otat: Kajaanin vai Paapelin?"
const AVAIN_KAJAANI := "Kajaaniin. Helena odottaa."
const AVAIN_PAAPELI := "Jään Paapeliin."

var muutettu := false  # muutto tehty ja kämppä on koti (loput 4–6)
var muutto_day := -1  # muuttopäivä (suostumuksen jälkeinen aamu); -1 = ei sovittu
var loppu := 0  # viimeisin loppu (1–7), 0 = ei vielä
var talo := ""  # "keskusta" tai "lehtikangas": muutetun kämpän talo
var _ovi: Node3D = null
var _kyltti: Node3D = null  # rapun kyltti (_rakenna_ovi)
var _ovi_talo := ""
var _seq := false  # loppujakso käynnissä (välianimaatio, avainten valinta, siirtymä)
var _avaimet := false  # Santun avainten valinta auki: keskustelu avataan uudelleen, jos se suljetaan valitsematta


func _init() -> void:
	talkers = ["muutto", "santtu_avaimet"]


func _t():
	return game.quests.tarina


## Luku 7 tehty: toimeentulo ja asunto (quests.gd luku_kajaani k7_toimeentulo, k7_asunto).
func luku7_tehty() -> bool:
	var t = _t()
	var tulo: bool = t.lippu("tehdas_vuoro") or t.lippu("koju_paikka") or t.lippu("kuriiri_kamppa")
	var asunto: bool = t.lippu("helena_ilmoitus") or t.lippu("kajaani_ilmoitus") or t.lippu("kuriiri_kamppa")
	return tulo and asunto


## Asunnon talo: Helenan ilmoitus keskustaan, muuten Lehtikankaalle; "" = ei asuntoa vielä.
func asunnon_talo() -> String:
	var t = _t()
	if t.lippu("helena_ilmoitus"):
		return "keskusta"
	if t.lippu("kajaani_ilmoitus") or t.lippu("kuriiri_kamppa"):
		return "lehtikangas"
	return ""


## Mittarit loppua varten (muuttoaamuna).
func arvot() -> Dictionary:
	var t = _t()
	var he = game.rikos_osa("helena")
	var ve = game.rikos_osa("velka")
	var legendat := true
	for id: String in PAAPELIN_LEGENDAT:
		if not game.endings.counts.has(id):
			legendat = false
	return {"kuumuus": t.arvo("kuumuus"), "ratsattu": t.lippu("kamppa_ratsattu"),
		"velka": int(ve.velka) if ve != null else 0, "tie": TarinaTila.tien_nimi(t.tie_osuus()),
		"helena": 0.0 if he != null and he.lahtenyt else t.arvo("helena"), "luottamus": t.arvo("luottamus"),
		"tynnyrisauna": t.lippu("tynnyrisauna_tehty") or "tynnyrisauna" in game.endings.counts, "legendat": legendat,
		"open": t.lippu("open_pelattu")}


## Loppu mittareista (docs/tarinarunko.md "Loput"), ensimmäinen täyttyvä. Salainen 7 ennen 6:ta (sen ehdot sisältävät
## 6:n ehdot), ja 5 kattaa kaiken muun (V-263 (2): puhdas tie, Helena >= 60 ja luottamus < 70 ei jää ilman loppua).
static func valitse(a: Dictionary) -> int:
	var kuumuus: float = a.get("kuumuus", 0.0)
	if kuumuus >= KUUMUUS_PIDATYS or (a.get("ratsattu", false) and kuumuus >= KUUMUUS_RATSATTU):
		return 1
	if int(a.get("velka", 0)) > 0:
		return 2
	var tie: String = a.get("tie", "puhdas")
	if tie == "pimea":
		return 3
	var helena: float = a.get("helena", 0.0)
	var luottamus: float = a.get("luottamus", 0.0)
	if luottamus >= ISANTA_LUOTTAMUS and helena >= ISANTA_HELENA and a.get("tynnyrisauna", false) and a.get("legendat", false) and a.get("open", false):
		return 7
	if tie == "puhdas" and helena >= HELENA_RAJA and luottamus >= LUOTTAMUS_RAJA:
		return 6
	if tie == "harmaa" and helena >= HELENA_RAJA:
		return 4
	return 5


# --- Ovi Kajaanissa ---------------------------------------------------------------------------------------------

## Ovi, kyltti ja kohta talon kadun puoleiselle seinälle (kuten kajaani.gd _build_kaj_paikat). Palauttaa oven
## edustan (Kajaanin kehyksessä) tai Vector3.INF.
func _rakenna_ovi(k: Node3D, nimi: String) -> Vector3:
	var tt: Array = TALOT[nimi]
	var bd: Dictionary = k._bld(int(tt[0]))
	if bd.is_empty():
		return Vector3.INF
	var pts: PackedVector2Array = k._pts(bd.pts)
	var e: Array = k._edge_facing(pts, tt[1], 5.0)
	if e.is_empty():
		var dr: Array = k._door_for(pts, k._base_of(pts) + 0.25, false)
		e = [dr[0], dr[1], 4.0]
	var out: Vector2 = e[1]
	var m: Vector2 = e[0]
	if _ovi != null and is_instance_valid(_ovi):
		_ovi.queue_free()
	_ovi = Node3D.new()
	_ovi.name = "MuuttoOvi"
	k.add_child(_ovi)
	var gy: float = k.h(m.x + out.x * 0.8, m.y + out.y * 0.8)
	_ovi.position = Vector3(m.x, gy, m.y) + Vector3(out.x, 0, out.y) * 0.05
	_ovi.rotation.y = atan2(out.x, out.y)
	var door := MeshInstance3D.new()
	door.mesh = k._door_mesh(Color(0.42, 0.3, 0.2))
	_ovi.add_child(door)
	# Rapun kyltti oven katoksen yllä: osoite ja rappu (B.sign_plate, CLAUDE.md "Kyltit"). Alareuna KATOS_YLA:n
	# yläpuolelle kyltin mitatusta korkeudesta (kajaani.gd _door_mesh: katos y 2,51–2,59, 1,1 m seinästä).
	var kyl: Node3D = B.sign_plate(_ovi, "%s · A" % tt[2], Color(0.12, 0.2, 0.42), Color(0.95, 0.95, 0.9), 0.26, 40)
	kyl.position = Vector3(0, KATOS_YLA + 0.06 + float(kyl.get_meta("height")) * 0.5, 0.06)
	_kyltti = kyl
	_ovi_talo = nimi
	var p := m + out * 1.3
	return Vector3(p.x, k.h(p.x, p.y), p.y)


## Oven edusta ja ulospäin (Kajaanin kehyksessä): välianimaation lavastus.
func oven_paikka() -> Dictionary:
	var k: Node3D = game.kajaani
	if _ovi == null or not is_instance_valid(_ovi) or k == null:
		return {}
	var out: Vector3 = _ovi.transform.basis.z
	var at: Vector3 = _ovi.position + Vector3(out.x, 0, out.z) * 1.3
	at.y = k.h(at.x, at.z)
	return {"at": at, "out": Vector3(out.x, 0, out.z).normalized()}


func _ovi_teksti() -> String:
	if muutettu:
		return "[E] Kotiin: %s" % TALOT[_ovi_talo][2]
	return "[E] Kajaanin kämppä: %s" % TALOT[_ovi_talo][2]


func tick_kajaani(_e: bool) -> void:
	var k: Node3D = game.kajaani
	if k == null or not k.built:
		return
	var nimi := talo if muutettu else (asunnon_talo() if luku7_tehty() else "")
	if nimi == "":
		if k.spots.has("muutto_ovi"):
			k.spots.erase("muutto_ovi")
		return
	if _ovi == null or not is_instance_valid(_ovi) or _ovi_talo != nimi:
		var p := _rakenna_ovi(k, nimi)
		if p == Vector3.INF:
			return
		k.spots["muutto_ovi"] = [p, _ovi_teksti(), PUHE_R]
	(k.spots["muutto_ovi"] as Array)[1] = _ovi_teksti()
	_raha_lippu()
	var vapaa: bool = game.state == "in_kajaani" and not game._talk_box.is_open() and not game.cutscene.busy
	if _avaimet and vapaa:
		game._talk_open("santtu_avaimet", null)
	elif muutto_day >= 0 and game.day >= muutto_day and not _seq and vapaa:
		# Jatko tallennuksesta muuttopäivän aamuna (kohtaus ei palaa kesken, V-258): kohtaus alusta.
		_seq = true
		_aamu_kohtaus()


func tick(_e: bool) -> void:
	_raha_lippu()


## Muuttoraha koossa: päiväkirjan vaihe (lippu jää, vaikka raha kuluisi; ovi tarkistaa rahan erikseen).
func _raha_lippu() -> void:
	var t = _t()
	if luku7_tehty() and not t.lippu("muuttoraha") and game.money >= MUUTTORAHA:
		t.aseta_lippu("muuttoraha")


func kajaani_acted(kind: String) -> bool:
	if kind != "muutto_ovi":
		return false
	if muutettu:
		game._enter_talo("ovi", "kerrostalo")  # kämppä on koti: sisätila (main.gd, kamppa_interior.gd "kerrostalo", V-271)
		game._show_message(KOTI, 3.5)
		return true
	if _seq or muutto_day >= 0:
		game._show_message(KUORMA, 3.0)
		return true
	if game.money < MUUTTORAHA:
		game._show_message(EI_RAHAA % [MUUTTORAHA, int(game.money)], 4.0)
		return true
	game._talk_open("muutto", null, KYSYMYS)
	return true


func hello(who: String) -> String:
	if who == "santtu_avaimet":
		return SANTTU_AVAIMET
	return ""


func options(who: String, o: Array) -> void:
	match who:
		"muutto":
			if not muutettu and game.money >= MUUTTORAHA:
				o.append(game._opt("muutto_kylla", MUUTTO_OK, true, "", true))
				o.append(game._opt("muutto_ei", MUUTTO_EI))
		"santtu_avaimet":
			o.append(game._opt("muutto_kajaani", AVAIN_KAJAANI, true, "", true))
			o.append(game._opt("muutto_paapeli", AVAIN_PAAPELI, true, "", true))


func choose(id: String) -> bool:
	match id:
		"muutto_kylla":
			game._talk_box.close()
			_suostu()
			return true
		"muutto_ei":
			game._talk_box.close()
			return true
		"muutto_kajaani":
			_avaimet = false
			game._talk_box.close()
			_kohtaus(6)
			return true
		"muutto_paapeli":
			_avaimet = false
			game._talk_box.close()
			_valitse_paapeli()
			return true
	return false


## Suostumus: muuttoraha pois, yö Valjuksessa ja muuttopäivän aamu kämpän ovella.
func _suostu() -> void:
	game.money -= MUUTTORAHA
	talo = asunnon_talo()
	muutto_day = game.day + 1
	_t().aseta_lippu("muutettu")
	_seq = true
	game._kajaani_morning("", "Muuttopäivän aamu.", false)  # kohtaus 0,6 s päästä: aamun rivit ja lappu jäisivät sen alle
	game._save_game()
	game.get_tree().create_timer(0.6).timeout.connect(_aamu_kohtaus)


## Muuttopäivän aamu: loppu mittareista. Salaisen lopun ehdoilla ensin Santun avaimet.
func _aamu_kohtaus() -> void:
	var n := valitse(arvot())
	if n == 7:
		_kohtaus(-7)  # Santtu ovella avainten kanssa, sitten valinta
		return
	_kohtaus(n)


## Kohtaus kämpän ovella (n = 1–7; -7 = Santun avaimet ennen valintaa).
func _kohtaus(n: int) -> void:
	var k: Node3D = game.kajaani
	var op := oven_paikka()
	if op.is_empty():
		ovi_valmiiksi()
		op = oven_paikka()
	_seq = true
	game._note.hide()  # Valjuksen aamulappu (_kajaani_morning) ei jää kohtauksen päälle
	game.state = "cutscene"
	k.busy = true
	k.walker.controls_enabled = false
	game._hud.visible = false
	game._hint.text = ""
	for nd: Node3D in [k.walker, k.mopo]:
		if nd != null and not nd in game.cutscene.hide_nodes:
			game.cutscene.hide_nodes.append(nd)
	game.cutscene.tarina_loppu(n, _paikat(op), _cast(n), func() -> void: _kohtaus_ohi(n))


## Traileri (tools/traileri/traileri.gd): loppukohtaus n talon nimi ovella ilman pelin tilaa; cast_lisa korvaa
## näyttelijöitä (esim. "talbot"). done kohtauksen jälkeen (myös, jos ovea ei voi rakentaa).
func esita(n: int, nimi: String, done: Callable, cast_lisa := {}) -> void:
	var k: Node3D = game.kajaani
	if k == null or _rakenna_ovi(k, nimi) == Vector3.INF:
		done.call()
		return
	var cast := _cast(n)
	cast.merge(cast_lisa, true)
	game.cutscene.tarina_loppu(n, _paikat(oven_paikka()), cast, done)


## Kohtauksen paikat oven edustasta (oven_paikka): at maassa, fwd ovelta ulos ja maa (piste -> jalat maan tai näkyvän
## päällysteen päällä).
func _paikat(op: Dictionary) -> Dictionary:
	var k: Node3D = game.kajaani
	var kt: Transform3D = k.global_transform
	var cs: Node = game.cutscene
	var maa := func(p: Vector3) -> Vector3:
		var l: Vector3 = kt.affine_inverse() * p
		var y0: float = (kt * Vector3(l.x, k.h(l.x, l.z), l.z)).y
		var y: float = maxf(cs._maa(p, y0), y0)
		# Kadut, jalkakäytävät, parkit ja aukiot ovat näkyvinä pintoina 6–8 cm törmäysmaaston yllä (kajaani.gd _ribbon,
		# _poly_surface): jalat niiden päälle, jos jalkojen alla (0,3 m) on päällyste.
		for d: Vector3 in [Vector3.ZERO, Vector3(0.3, 0, 0), Vector3(-0.3, 0, 0), Vector3(0, 0, 0.3), Vector3(0, 0, -0.3)]:
			if k.surface_at(p + d) == "asphalt":
				return Vector3(p.x, y + PAALLYSTE, p.z)
		return Vector3(p.x, y, p.z)
	var p := {"at": maa.call(kt * op.at), "fwd": (kt.basis * op.out).normalized(), "maa": maa}
	if _kyltti != null and is_instance_valid(_kyltti):
		p["kyltti"] = _kyltti.to_global(Vector3(0, float(_kyltti.get_meta("height")) * 0.5, 0))
	return p


## Ovi rakennetaan heti (esim. jatko tallennuksesta suoraan muuttopäivään).
func ovi_valmiiksi() -> void:
	var k: Node3D = game.kajaani
	var nimi := talo if talo != "" else asunnon_talo()
	if nimi == "" or k == null:
		return
	var p := _rakenna_ovi(k, nimi)
	if p != Vector3.INF:
		k.spots["muutto_ovi"] = [p, _ovi_teksti(), PUHE_R]


func _cast(n: int) -> Dictionary:
	var t = _t()
	return {"pelaaja": Looks.player(), "santtu": preload("res://scripts/mokki.gd").SANTTU_LOOK,
		"masa": preload("res://scripts/rikos/amikset.gd").LOOKS.masa, "poliisi": preload("res://scripts/ratsia.gd").COP,
		"vaimo": t.lippu("vaimo_normipaiva") and n in [4, 5, 6], "talbot": "talbot_maalattu" in game.tilat.firsts}


func _kohtaus_ohi(n: int) -> void:
	var k: Node3D = game.kajaani
	for nd: Node3D in [k.walker, k.mopo]:
		game.cutscene.hide_nodes.erase(nd)
	if n == -7:
		# Avainten valinta ovella: keskustelu ennen jatkoa (kävelijä näkyy, ohjaus palaa vasta lopun jälkeen).
		game.state = "in_kajaani"
		k.busy = false
		k.walker.visible = true
		k.walker.activate_camera()
		game._hud.visible = true
		_avaimet = true
		game._talk_open("santtu_avaimet", null)
		return
	_kirjaa(n)
	if n in [1, 2, 3]:
		var ve = game.rikos_osa("velka")
		if ve != null:
			ve.velka = 0
			ve.paivat = 0
			ve.otettu = 0
		_t().aseta("kuumuus", 0.0)
		muutettu = false
		talo = ""
		_paapeliin(n)
		return
	# Loput 4–6: kämppä on koti, jatko kämpän ovelta.
	muutettu = true
	_seq = false
	game.state = "in_kajaani"
	k.busy = false
	var op := oven_paikka()
	if not op.is_empty():
		k.enter_at(op.at + (op.out as Vector3) * 0.6, atan2(-(op.out as Vector3).x, -(op.out as Vector3).z))  # kävelijän eteen on -Z: kasvot kadulle
	k.walker.visible = true
	k.walker.controls_enabled = true
	k.walker.activate_camera()
	k.block_interact()
	game._hud.visible = true
	game._save_game()
	var ot = game.rikos_osa("omakotitalo")
	if ot != null and ot.omistaja:
		game._queue_message(TALO_JAA, 4.0)
	_jatkuu()


## Lopun viesti heti: jonossa voi olla muuttoaamun viestejä yli minuutiksi (V-648).
func _jatkuu() -> void:
	const JATKUU := "Normipäivä jatkuu. Muut loput jäävät haettaviksi."
	if not game._viesti_heti(JATKUU, 4.0):
		game._queue_message(JATKUU, 4.0)


## Onko Helena kotona: normipäivän loppu (6) ja kämppä kotina.
func helena_kotona() -> bool:
	return muutettu and loppu == 6 and not game.rikos_osa("helena").lahtenyt


## Kämpän huoneet: Helenan ilmoitus keskustassa on kaks huonetta ja keittiö, Lehtikangas yksiö.
func huoneita() -> int:
	return 2 if talo == "keskusta" else 1


func _kirjaa(n: int) -> void:
	loppu = n
	muutto_day = -1
	var t = _t()
	t.aseta_lippu("loppu_nahty")
	t.aseta_lippu("loppu_%d" % n)
	game._ending(LOPPU_ID[n])


## Jatko Paapelista uutena päivänä (loput 1–3 ja 7): Kajaani pois kuten häviössä (main.gd _kajaani_pois).
func _paapeliin(n: int) -> void:
	var st: String = game.state
	game._kajaani_pois("in_kajaani" if st == "cutscene" else st)
	game._juna_lippu = ""
	game._bussi_reset()
	if game._in_vaala and game.mopo_trip != null:
		if game.mopo_trip.on_foot != null:
			game.walker_out.controls_enabled = false
			game.mopo_trip.on_foot = null
		game.state = game._vaala_state
		game._mopo_end_quiet()
	var wake: Vector3 = game.mokki.porch_pos(0.9) - Vector3(0, 0.3, 0)
	_seq = false
	game._new_day(wake, false, PAAPELIIN.get(n, "") + _talo_loppu(n))
	_jatkuu()
	if n == 7:
		_seq = true
		game.get_tree().create_timer(1.5).timeout.connect(_isanta_kohtaus)  # aamun häivytyksen jälkeen mökin pihalla


## Talo pois lopuissa 1–3 ja 7 (TALO_LOPPU): pankki tai myynti, käsiraha ja laina nollaan (omakotitalo.gd _luovu).
## Palauttaa aamun rivin ("" = ei taloa).
func _talo_loppu(n: int) -> String:
	var ot = game.rikos_osa("omakotitalo")
	if ot == null or not ot.omistaja or not TALO_LOPPU.has(n):
		return ""
	ot._luovu()
	return TALO_LOPPU[n]


## Santun avaimet: Paapeli. Kohtaus mökin pihalla uuden päivän alussa (_paapeliin).
func _valitse_paapeli() -> void:
	_kirjaa(7)
	muutettu = false
	talo = ""
	_paapeliin(7)


func _isanta_kohtaus() -> void:
	_seq = true
	var m: Node3D = game.mokki
	var at: Vector3 = m.gpos(Vector3(m.NUOTIO_LOCAL.x + 2.2, 0, m.NUOTIO_LOCAL.z))
	# Etusuunta mökistä poispäin (kuten kämpän ovelta kadulle): kamera seisoo avoimella pihalla ja mökki on taustalla.
	# Mökin suuntaan kamera joutui kuistille, jonka pylväillä ei ole törmäyskappaleita (_hl_vapaa ei näe niitä).
	var fwd: Vector3 = at - m.gpos(Vector3(m.COTTAGE_LOCAL.x, 0, m.COTTAGE_LOCAL.y))
	fwd.y = 0.0
	# Lavan origo 2,2 m mökkiin päin: hahmot (z -1,0...-1,2 eli etusuuntaan) seisovat samassa vapaassa kohdassa kuin
	# ennen suunnan kääntöä, eivät nuotiopaikan penkillä.
	at -= fwd.normalized() * 2.2
	var cs: Node = game.cutscene
	var hiekka := _hiekka_kolmiot()
	var maa := func(p: Vector3) -> Vector3:
		var l: Vector3 = m.to_local(p)
		var y0: float = m.to_global(Vector3(l.x, m.seat_ground(l.x, l.z), l.z)).y  # yhteisen maailman pihan pinta
		# Säde osuu maastoon, ei hiekkaan (hiekalla ei törmäyskappaletta): jalat hiekan pinnalle, ei 5-8 cm sisään.
		# +1,5 cm: hahmo seisoo yhdessä pisteessä, mutta hiekka kallistuu jalkaterien alla (läpimenotarkistus 1,2 cm).
		return Vector3(p.x, maxf(cs._maa(p, y0), _pinta_y(hiekka, p) + 0.015), p.z)
	var p := {"at": at, "fwd": fwd.normalized(), "maa": maa, "paapeli": true}
	game._act_begin()
	cs.hide_nodes = [game.walker_out, game.mopo_trip.mopo] if game.mopo_trip != null else [game.walker_out]
	for nd in m.santtu_nodes():  # Santtu lähti Ouluun: ei mökin Santtua kohtaukseen
		if nd != null:
			cs.hide_nodes.append(nd)
	cs.tarina_loppu(7, p, _cast(7), func() -> void:
		cs.hide_nodes = []
		game._act_end()
		_seq = false
		game._save_game())


## Mökin pihan hiekkaverkon kolmiot maailman koordinaateissa (vaala.gd _build_mokki_yard: maaston myötäinen verkko
## 5 cm maaston yllä, ilman törmäyskappaletta, joten säde ei osu siihen). Tyhjä, jos pihaa ei ole.
func _hiekka_kolmiot() -> PackedVector3Array:
	var out := PackedVector3Array()
	var piha := game.find_child("MokinPiha", true, false) as Node3D
	if piha == null:
		return out
	for c in piha.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			var mi := c as MeshInstance3D
			var tr := mi.global_transform
			for v in mi.mesh.get_faces():
				out.append(tr * v)
	return out


## Pinnan korkein kohta pisteen kohdalla (pystysuora säde kolmioihin), -INF = ei osumaa.
static func _pinta_y(kolmiot: PackedVector3Array, p: Vector3) -> float:
	var paras := -INF
	var o := Vector3(p.x, p.y + 50.0, p.z)
	for i in range(0, kolmiot.size() - 2, 3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(o, Vector3.DOWN, kolmiot[i], kolmiot[i + 1], kolmiot[i + 2])
		if hit != null:
			paras = maxf(paras, (hit as Vector3).y)
	return paras


## Uuden päivän alku: muuttopäivä, joka jäi väliin, perutaan. (Jatko tallennuksesta muuttopäivän aamuna: kohtaus
## käynnistyy Kajaanissa tick_kajaani:n kautta, koska load_from nollaa _seq:n.) Ei aamulapun riviä.
func aamu(_at_m: bool) -> String:
	if muutto_day >= 0 and game.day > muutto_day and not _seq:
		muutto_day = -1  # muuttopäivä jäi väliin (esim. heräsi muualta): ovi kysyy uudelleen
		_t().aseta_lippu("muutettu", false)
	return ""


func progress(key: String) -> String:
	if key == "muuttoraha":
		return "%d / %d mk" % [mini(int(game.money), MUUTTORAHA), MUUTTORAHA]
	if key == "kamppa_osoite":
		return osoite()
	return ""


## Asunnon osoite päiväkirjaan ja viesteihin ("" = ei asuntoa vielä). Kartalla merkki "Oma kämppä" (paper_map.gd).
func osoite() -> String:
	var nimi := talo if talo != "" else asunnon_talo()
	return str(TALOT[nimi][2]) if nimi != "" else ""


func tavarat() -> Array:
	return []


func riskit() -> Dictionary:
	if not luku7_tehty() or loppu > 0:
		return {}
	return {"otsikko": "Muutto Kajaaniin", "rivit": ["Muuttoraha: %d / %d mk" % [mini(int(game.money), MUUTTORAHA), MUUTTORAHA],
		"Muuttopäivän aamuna mittarit ratkaisevat lopun."]}


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("rikos_muutto_kajaani", "muutettu", muutettu)
	cfg.set_value("rikos_muutto_kajaani", "muutto_day", muutto_day)
	cfg.set_value("rikos_muutto_kajaani", "loppu", loppu)
	cfg.set_value("rikos_muutto_kajaani", "talo", talo)


func load_from(cfg: ConfigFile) -> void:
	muutettu = bool(cfg.get_value("rikos_muutto_kajaani", "muutettu", false))
	muutto_day = int(cfg.get_value("rikos_muutto_kajaani", "muutto_day", -1))
	loppu = int(cfg.get_value("rikos_muutto_kajaani", "loppu", 0))
	talo = str(cfg.get_value("rikos_muutto_kajaani", "talo", ""))
	_seq = false
	if _ovi != null and is_instance_valid(_ovi):
		_ovi.queue_free()
	_ovi = null
	_ovi_talo = ""
