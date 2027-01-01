extends Node3D
## Pelaajan oma kämppä (luku 6, docs/tarinarunko.md). Kolme vaihtoehtoa (variant):
##  - "kiertotie": Kiertotie 3, 70-luvun omakotitalon päädyn yksiö ja keittokomero: vaalea ympyrätapetti,
##    lamelliparketti, tummanpunainen ikkunankarmi verhoineen, patteri ja oranssiruskeat keittiökaapit. Siisti, kodikas.
##  - "gasthaus": huone Gasthaus Vaalassa (Vaalantie 16): vanha kukkatapetti ja maalattu paneeli, maalatut lattialaudat,
##    pesuallas peileineen, kapea ikkuna pitsiverhoin ja naulakko. Sänky, pieni pöytä ja tuoli kuuluvat huoneeseen
##    (aina, set_kalusteet ei vaikuta niihin); jääkaappi ja nojatuoli ovat omia. Vähän nuhjuinen mutta siisti.
##  - "asema": Vaalan aseman yläkerran ullakkokämppä: vinot katot molemmin puolin, vanhat lautaseinät, paljas
##    hehkulamppu, pieni päätyikkuna, pölyiset lattialaudat ja mopopoikien kätkö (laatikot ja urheilukassi). Synkkä.
##  - "talo": Kajaanin omakotitalon (Hakakatu 14, rikos/omakotitalo.gd) tupakeittiö: 70-luvun ruskea tapetti,
##    lamelliparketti, keittiö ja jääkaappi takaseinällä, ruokapöytä, nojatuoli television edessä, sänky ikkunan alla
##    ja saunan ovi vasemmalla seinällä (kohdat "sauna" ja "tv"). Kaikki kalusteet ovat aina (muutettu valmiiseen taloon).
##  - "kerrostalo": Kajaanin kerrostaloyksiö (luvun 8 loput 4–6, rikos/muutto_kajaani.gd: Pohjolankatu 12 tai Sudenpolku 4,
##    kumpikin OSM:ssä kerrostalo): 80-luvun vaalea kukkatapetti, vaalea parketti, leveä kolmiruutuinen ikkuna, keittiö
##    takaseinällä, televisio nojatuolin edessä (kohta "tv") ja purkamattomat muuttolaatikot. Kalusteet tulevat Vaalan
##    kämpästä (set_kalusteet), kuten muutossa.
## Kalusteet (set_kalusteet): sänky (muuten patja lattialla), pöytä ja kaksi tuolia, 80-luvun jääkaappi ja Santun mummon
## nojatuoli. Lankapuhelin on aina (pöydällä, jos pöytä on, muuten puhelinpöydällä tai jakkaralla), samoin
## muuttolaatikot ja juliste tai pari. Kalusteiden rakentajat ovat tiedostossa kalusteet.gd.
## Yläkamera ja kävely kuten muissa sisätiloissa (player_walker.gd). Paikallinen +Z = matala etuseinä ja ovi (kameran
## puoli), -Z = takaseinä ja ikkuna. Kalusteen etupuoli on sen paikallinen +Z; huoneessa suunta annetaan etuvektorina.

signal exited
signal acted(kind: String)  # "sanky", "puhelin", "nojatuoli", "jaakaappi", "laatikot"

const B := preload("res://scripts/build.gd")
const Juomat := preload("res://scripts/juomat.gd")
const Walker := preload("res://scripts/player_walker.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Seat := preload("res://scripts/seat.gd")
const Contact := preload("res://scripts/contact.gd")
const Elastic := preload("res://scripts/elastic.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Lahjat := preload("res://scripts/tupari_lahjat.gd")
const TvKuva := preload("res://scripts/tv_kuva.gd")
const MuuttoProps := preload("res://scripts/muutto_props.gd")

const VARIANTS := ["kiertotie", "gasthaus", "asema", "talo", "kerrostalo"]
const KALUSTEET := ["sanky", "poyta", "jaakaappi", "nojatuoli"]
const T := 0.14  # seinän paksuus (seinät ovat huoneen rajan ulkopuolella)
const ETU_H := 0.55  # matala etuseinä: yläkamera näkee yli
const SPOT_R := 1.4  # kohdan valintasäde
## enter ja block_interact estävät myös näin monta ruutua: huoneen rakennus ja varjostimien käännös voivat venyttää
## ensimmäiset ruudut yli 0,3 s:n, jolloin pelkkä aikaraja päästäisi saman painalluksen läpi.
const ESTO_RUUDUT := 8
const RING_CYCLE := 5.0  # soittojakso (s): soi RING_ON, sitten tauko
const RING_ON := 2.1  # äänitteen soitto-osa (puhelin.ogg), sitten jälkisointi
const HINTS := {
	"ovi": "[E] Ulos",
	"sanky": "[E] Nuku (päivä vaihtuu)",
	"puhelin": "[E] Puhelin",
	"nojatuoli": "[E] Istu nojatuoliin",
	"jaakaappi": "[E] Jääkaappi",
	"sauna": "[E] Saunaan (lämpenee puolessa tunnissa)",
	"tv": "[E] Katso telkkaria",
	"laatikot": "[E] Mopopoikien laatikot",
	"makuuhuone": "[E] Makuuhuoneen ovi",
	"suihku": "[E] Suihkuun",
}
const HINT_SOI := "[E] Vastaa puhelimeen"
const SOITTO_KUPLA := "*pirr pirr*"
## Seinät, vinokatot, katto ja kaikki niissä kiinni oleva (ikkunat taivaineen, verhot, listat, patterit, julisteet,
## naulakko, pesuallas, yläkaapit ja valaisimet): välianimaation tai testin kamera voi piilottaa ne yhdellä kertaa.
const SEINA_RYHMA := "kamppa_seina"

var active := false
var busy := false
var hint := ""
var spot := ""
var walker: CharacterBody3D
var spots := {}  # id -> [Vector3 paikka (paikallinen), vihje]; rakennetaan vaihtoehdon ja kalusteiden mukaan
var variant := "kiertotie"
## Nimetyt osat (sanky/patja, poyta, tuoli0, puhelin, puhelinteline, jaakaappi, nojatuoli, muuttolaatikko0, keittio,
## pesuallas, naulakko, laatikot ...) testikuville ja välianimaatioille.
var osat := {}

var _built := false
var _room: Node3D
var _furn: Node3D
var _guest_root: Node3D
var _L := {}  # vaihtoehdon pohjapiirros: rajat, kalusteiden paikat ja suunnat
var _room_osat := {}
var _kal := {"sanky": false, "poyta": false, "jaakaappi": false, "nojatuoli": false}
var kyltti: Node3D = null  # ULOS-kyltti etuseinällä (tupari_kohtaus.gd piilottaa omasta kuvastaan)
var _lahjat := false  # tuparilahjat esillä (set_lahjat)
var _seat_nodes := {}  # "sanky" / "nojatuoli" -> kaluste, jolla on Seat.spot
var _guests := {}  # paikka -> hahmo
var _enter_frame := -1
var _block_until := 0
var _ringing := false
var _ring_t := 0.0
var _ring_cycle := -1
var _ring_player: AudioStreamPlayer3D
var _handset: Node3D
var _handset_rest := Transform3D.IDENTITY
var _ring_bubble: Label3D
var _tarkennus := []  # [hahmo, kaluste, paikka, sukupolvi, ruutu]: istuma-asento tarkentuu _process:ssa (ei korutiinia)
var _taivaat := []  # [taivaan materiaali, metsänreunan materiaali] ikkunoiden takana: väri kellon mukaan
var _taivas_t := -999.0



# --- Julkinen rajapinta ---------------------------------------------------------------------------------------------

func ensure_built() -> void:
	if _built:
		return
	_built = true
	_guest_root = Node3D.new()
	_guest_root.name = "Vieraat"
	add_child(_guest_root)
	walker = Walker.new()
	walker.name = "Kavelija"
	add_child(walker)
	_rebuild_room()


## Vaihtaa kämpän ("kiertotie" | "gasthaus" | "asema"). Huone rakennetaan uudelleen; vanhat solmut irrotetaan heti
## (ei jäänteitä) ja vieraat poistetaan.
func set_variant(v: String) -> void:
	if not v in VARIANTS:
		push_warning("Kämppä: tuntematon vaihtoehto %s" % v)
		return
	if v == variant and _built:
		return
	variant = v
	if not _built:
		return
	clear_guests()
	_rebuild_room()
	if active:
		walker.position = spots["ovi"][0]


## Omat kalusteet {"sanky": bool, "poyta": bool, "jaakaappi": bool, "nojatuoli": bool}. Puuttuva avain = ennallaan.
## Kalustekerros rakennetaan uudelleen (piilotettu törmäyskappale jäisi muuten tielle), kohdat päivittyvät ja vieraat
## istutetaan uudelleen (nojatuolin vieras siirtyy sängylle, jos tuoli poistuu).
func set_kalusteet(k: Dictionary) -> void:
	var changed := false
	for key: String in KALUSTEET:
		if k.has(key) and bool(k[key]) != bool(_kal[key]):
			_kal[key] = bool(k[key])
			changed = true
	if _built and changed:
		_rebuild_furniture()


## Kajaanin kerrostalokämpän huoneet: 2 = ovi makuuhuoneeseen ("kaks huonetta ja keittiö", V-648), 1 = yksiö.
var _huoneita := 1


func set_huoneita(n: int) -> void:
	if n == _huoneita:
		return
	_huoneita = n
	if _built and variant == "kerrostalo":
		clear_guests()
		_rebuild_room()


## Tuparilahjat (rikos/porukka_tuparit.gd): Esan hirvensarvet seinälle ja Jonin Sandels-lamppu lattialle, jokaisessa kodissa.
func set_lahjat(on: bool) -> void:
	if on == _lahjat:
		return
	_lahjat = on
	if _built:
		_rebuild_furniture()


func enter(at := "ovi") -> void:
	ensure_built()
	active = true
	busy = false
	_enter_frame = Engine.get_process_frames()
	_block_until = Time.get_ticks_msec() + 300
	var face := Vector3(0, 0, -1)
	var id := at if spots.has(at) else "ovi"
	if id == "sanky":
		face = (_L["sanky"] as Array)[1]  # aamulla sängyn vierestä huoneeseen päin
	walker.position = spots[id][0]
	walker.rotation = Vector3(0, B.yaw_to(face), 0)
	walker.visible = true
	walker.activate()


## Poistuminen lopettaa soiton (vastaamaton puhelu); main.gd soittaa uudelleen phone_ring(true):lla, kun tullaan sisään.
func leave() -> void:
	active = false
	clear_guests()  # vieras ei jää yöksi (sänky, sammuminen, WASTED, ratsia): katselmointi sisatila-1
	hint = ""
	spot = ""
	phone_ring(false)
	tv_pois()
	if walker != null:
		walker.nouse()
		walker.controls_enabled = false
		walker.visible = false  # ei toista pelaajaa kämppää kuvaavaan välianimaatioon (WASTED-herätys sängyn vieressä)


func block_interact(t := 0.4) -> void:
	_enter_frame = Engine.get_process_frames()
	_block_until = Time.get_ticks_msec() + int(t * 1000.0)


## Puhelin soi: kuuloke hyppii haarukassa, "*pirr pirr*" puhelimen yllä (näkyy yläkamerasta), soittoääni toistuu
## RING_CYCLE välein ja kohdan vihje on "Vastaa". leave() lopettaa soiton.
func phone_ring(on: bool) -> void:
	_ringing = on
	_ring_t = 0.0
	_ring_cycle = -1
	if spots.has("puhelin"):
		spots["puhelin"][1] = HINT_SOI if on else HINTS["puhelin"]
	if not on:
		if _ring_player != null and is_instance_valid(_ring_player):
			_ring_player.stop()
		if _handset != null and is_instance_valid(_handset):
			_handset.transform = _handset_rest
		if _ring_bubble != null and is_instance_valid(_ring_bubble):
			_ring_bubble.text = ""


func is_ringing() -> bool:
	return _ringing


## Vieras (oikea 3D-hahmo, Looks.make): "nojatuoli" (vain jos tuoli on; muuten sängyn reunalle tai, jos sängyllä jo
## istutaan, ikkunan luo), "sanky" (sängyn tai patjan reunalle) tai "ikkuna" (seisoo ikkunan luona). Yksi vieras
## paikkaa kohden: uusi korvaa saman paikan vanhan.
## Asento tarkentuu (Pose.sit) muutaman ruudun kuluttua, kun verkko on paistettavissa: meta "istuu_valmis" = true.
func seat_guest(look: Dictionary, where: String) -> Node3D:
	ensure_built()
	var w := where
	if w == "nojatuoli" and not _eff()["nojatuoli"]:
		w = "sanky" if guest_at("sanky") == null else "ikkuna"
	if not w in ["nojatuoli", "sanky", "ikkuna"]:
		push_warning("Kämppä: tuntematon vieraan paikka %s" % where)
		w = "ikkuna"
	_remove_guest(w)
	var ch: Node3D = Looks.make(_guest_root, look)
	ch.name = "Vieras_" + w
	_guests[w] = ch
	_place_guest(ch, w)
	return ch


func clear_guests() -> void:
	for w: String in _guests.keys():
		_remove_guest(w)
	_guests.clear()


func guest_at(where: String) -> Node3D:
	var ch: Variant = _guests.get(where)
	return ch if ch != null and is_instance_valid(ch) else null


# --- Kohdat ja ohjaus -----------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_update_ring(delta)
	_tarkenna_vieraat()
	_paivita_taivas()
	if _tv_valo != null and _tv_valo.visible:
		_tv_valo.light_energy = TvKuva.hehku(Time.get_ticks_msec() / 1000.0)
	if not active or busy or walker == null or not walker.controls_enabled:
		hint = "[E] Nouse ylös" if active and not busy and walker != null and walker.istuu else ""
		spot = ""
		return
	var p := walker.position
	var best := ""
	var bd := SPOT_R
	for id: String in spots:
		var sp: Vector3 = spots[id][0]
		var d := Vector2(p.x - sp.x, p.z - sp.z).length()
		if d < bd:
			bd = d
			best = id
	spot = best
	hint = str(spots[best][1]) if best != "" else ""
	if best == "" or not Input.is_action_just_pressed("interact"):
		return
	if Engine.get_process_frames() - _enter_frame < ESTO_RUUDUT or Time.get_ticks_msec() < _block_until:
		return
	if best == "ovi":
		exited.emit()
	else:
		acted.emit(best)


var _tv_ruutu: MeshInstance3D  # telkkarin kuva ja sen valo (päällä vain katsottaessa)
var _tv_valo: OmniLight3D


## Pelaaja istuu mummon nojatuoliin, ja telkkari syttyy (laji = TvKuva-ohjelma, -1 = ei telkkaria) (V-755). Ilman
## nojatuolia telkkaria katsotaan seisaaltaan: vain ruutu syttyy.
func istu_nojatuoliin(laji := -1) -> void:
	if _tv_ruutu != null and laji >= 0:
		_tv_ruutu.material_override = TvKuva.materiaali(laji)
		_tv_ruutu.visible = true
		_tv_valo.visible = true
	var tuoli: Node3D = _seat_nodes.get("nojatuoli")
	if tuoli == null or not is_instance_valid(tuoli) or walker.istuu or guest_at("nojatuoli") != null:
		if laji >= 0:  # tuolia ei ole tai vieras istuu siinä: ruutu jää hetkeksi päälle
			get_tree().create_timer(6.0).timeout.connect(func() -> void:
				if not walker.istuu:
					tv_pois())
		return
	var nt: Array = _L["nojatuoli"]
	var etu: Vector3 = nt[1]
	var sivu := etu.cross(Vector3.UP)
	var g: Rect2 = (_L["bounds"] as Rect2).grow(-0.3)
	var kohde: Vector3 = (nt[0] as Vector3) + etu * 0.6 + Vector3(0, 0.75, 0)
	var kam: Vector3 = (nt[0] as Vector3) + etu * 1.7 + sivu * 1.3 + Vector3(0, 1.7, 0)  # istuja viistosti edestä
	if _tv_ruutu != null and laji >= 0:  # istujan takaa viistosti: ruutu ja istuja kuvassa
		kam = (nt[0] as Vector3) - etu * 1.5 + sivu * 0.9 + Vector3(0, 1.9, 0)
		var ruutu := to_local(_tv_ruutu.global_position)
		kohde = ruutu.lerp(kohde, 0.35)
		if not g.has_point(Vector2(kam.x, kam.z)):  # seinä selän takana: kuva sivulta, siltä puolelta jossa on tilaa
			var s := 1.0 if g.has_point(Vector2(nt[0].x + sivu.x * 2.0, nt[0].z + sivu.z * 2.0)) else -1.0
			kam = (nt[0] as Vector3) + etu * 0.35 + sivu * s * 2.0 + Vector3(0, 1.45, 0)
			kohde = ruutu.lerp((nt[0] as Vector3) + Vector3(0, 0.85, 0), 0.5)
	kam = Vector3(clampf(kam.x, g.position.x, g.end.x), kam.y, clampf(kam.z, g.position.y, g.end.y))
	walker.istu((nt[0] as Vector3) + Vector3(0, K.NT_ISTUIN, 0), etu, [kam, kohde], func(ch: Node3D) -> void: _tarkenna(ch, tuoli, "nojatuoli"))
	if not walker.nousi.is_connected(_nousi_tuolista):
		walker.nousi.connect(_nousi_tuolista)


func _nousi_tuolista() -> void:
	block_interact()
	tv_pois()


func tv_pois() -> void:
	if _tv_ruutu != null and is_instance_valid(_tv_ruutu):
		_tv_ruutu.visible = false
		_tv_valo.visible = false


func _eff() -> Dictionary:
	var e := _kal.duplicate()
	for k: String in (_L.get("aina", {}) as Dictionary):
		e[k] = true
	return e


func _rebuild_spots() -> void:
	var e := _eff()
	spots = {}
	spots["ovi"] = [_L["spot_ovi"], HINTS["ovi"]]
	var sk: Array = _L["sanky"]
	var bed_pos: Vector3 = sk[0] if e["sanky"] else (_L["patja"] as Array)[0]
	var syv := K.SK_PUOLI if e["sanky"] else K.PJ_PUOLI
	spots["sanky"] = [bed_pos + (sk[1] as Vector3) * (syv + 0.55), HINTS["sanky"]]
	spots["puhelin"] = [_L["spot_puhelin_poyta"] if e["poyta"] else _L["spot_puhelin_teline"],
		HINT_SOI if _ringing else HINTS["puhelin"]]
	if e["nojatuoli"]:
		var nt: Array = _L["nojatuoli"]
		spots["nojatuoli"] = [(nt[0] as Vector3) + (nt[1] as Vector3) * 0.9, HINTS["nojatuoli"]]
	if e["jaakaappi"]:
		var jk: Array = _L["jaakaappi"]
		spots["jaakaappi"] = [(jk[0] as Vector3) + (jk[1] as Vector3) * 0.85, HINTS["jaakaappi"]]
	if _L.has("spot_laatikot"):
		spots["laatikot"] = [_L["spot_laatikot"], HINTS["laatikot"]]
	for id: String in (_L.get("lisa_spots", {}) as Dictionary):  # variantin omat kohdat: id -> paikka (vihje HINTS)
		spots[id] = [_L["lisa_spots"][id], HINTS[id]]
	var g: Rect2 = (_L["bounds"] as Rect2).grow(-Walker.BOUND_MARGIN - 0.05)  # kävelijä mahtuu kohtaan rajoja vasten
	for id: String in spots:
		var sp: Vector3 = spots[id][0]
		spots[id][0] = Vector3(clampf(sp.x, g.position.x, g.end.x), 0.0, clampf(sp.z, g.position.y, g.end.y))


# --- Rakennus -------------------------------------------------------------------------------------------------------

func _rebuild_room() -> void:
	if _room != null:
		remove_child(_room)
		_room.queue_free()
	_room = Node3D.new()
	_room.name = "Huone"
	_room.set_meta("variantti", variant)
	add_child(_room)
	_L = {}
	_room_osat = {}
	_taivaat = []
	_taivas_t = -999.0
	match variant:
		"gasthaus":
			_build_gasthaus()
		"asema":
			_build_asema()
		"talo":
			_build_talo()
		"kerrostalo":
			_build_kerrostalo()
		_:
			_build_kiertotie()
	walker.bounds = [_L["bounds"]]
	_rebuild_furniture()
	S.vain_lahelta(_room)


func _rebuild_furniture() -> void:
	if _furn != null:
		remove_child(_furn)
		_furn.queue_free()
	_furn = Node3D.new()
	_furn.name = "Kalusteet"
	_furn.set_meta("variantti", variant)
	add_child(_furn)
	osat = _room_osat.duplicate()
	_seat_nodes = {}
	var e := _eff()
	var sk: Array = _L["sanky"]  # [paikka, etu, tyynyn puoli]
	if e["sanky"]:
		var b := K.sanky(_L["sanky_runko"], _L["sanky_peite"], sk[2])
		_aseta(b, sk[0], sk[1])
		osat["sanky"] = b
		_seat_nodes["sanky"] = b
	else:
		var pj := K.patja(_L["patja_peite"], sk[2])
		_aseta(pj, (_L["patja"] as Array)[0], sk[1])
		osat["patja"] = pj
		_seat_nodes["sanky"] = pj
	var puh_pos: Vector3
	var puh_etu: Vector3
	if e["poyta"]:
		var py: Array = _L["poyta"]  # [paikka, etu, koko, liina, puun väri]
		var t := K.poyta(py[2], py[3], py[4])
		_aseta(t, py[0], py[1])
		osat["poyta"] = t
		var i := 0
		for tu: Array in _L["tuolit"]:
			var c := K.tuoli(py[4])
			_aseta(c, tu[0], tu[1])
			osat["tuoli%d" % i] = c
			i += 1
		var pp: Array = _L["puhelin_poyta"]  # [siirtymä pöydän kehyksessä, etu]
		puh_pos = t.position + t.basis * (pp[0] as Vector3) + Vector3(0, float(t.get_meta("pinta_y")), 0)
		puh_etu = pp[1]
	else:
		var pt: Array = _L["puhelin_teline"]  # [paikka, etu, "jakkara" | "poyta"]
		var st: Node3D = K.jakkara() if pt[2] == "jakkara" else K.puhelinpoyta()
		_aseta(st, pt[0], pt[1])
		osat["puhelinteline"] = st
		puh_pos = st.position + Vector3(0, float(st.get_meta("pinta_y")), 0)
		puh_etu = pt[1]
	var ph := K.puhelin()
	_aseta(ph, puh_pos, puh_etu)
	osat["puhelin"] = ph
	_handset = ph.get_meta("kuuloke")
	_handset_rest = _handset.transform
	_ring_player = AudioStreamPlayer3D.new()
	_ring_player.name = "Soittoaani"
	_ring_player.stream = Sfx.stream("puhelin")
	_ring_player.bus = "SFX"
	_ring_player.unit_size = 6.0
	_ring_player.max_distance = 40.0
	_ring_player.position = Vector3(0, 0.1, 0)
	ph.add_child(_ring_player)
	_ring_bubble = B.bubble(ph, Vector3(0, 0.3, 0), Color(1.0, 0.85, 0.85), 0.8, false)
	_ring_bubble.name = "SoittoKupla"
	if e["jaakaappi"]:
		var jk: Array = _L["jaakaappi"]
		var f := K.jaakaappi()
		_aseta(f, jk[0], jk[1])
		osat["jaakaappi"] = f
	if e["nojatuoli"]:
		var nt: Array = _L["nojatuoli"]
		var a := K.nojatuoli(Color(0.47, 0.28, 0.24), Color(0.4, 0.24, 0.12))
		var kuosi := MuuttoProps.kukkakangas()  # sama mummon tuoli kuin muuttokuormassa (V-651)
		for osa: String in ["Istuintyyny", "Selkatyyny"]:
			(a.get_node(osa) as MeshInstance3D).material_override = kuosi
		_aseta(a, nt[0], nt[1])
		osat["nojatuoli"] = a
		_seat_nodes["nojatuoli"] = a
	if _lahjat:
		var l := Lahjat.aseta(_furn, variant)
		_s(l.sarvet)
		osat.merge(l)
	_ring_cycle = -1
	_rebuild_spots()
	_replace_guests()


## Seinäryhmään (SEINA_RYHMA): seinässä kiinni oleva osa piiloutuu seinän mukana. Palauttaa solmun.
func _s(n: Node3D) -> Node3D:
	n.add_to_group(SEINA_RYHMA)
	return n


## Asettaa solmun paikkaan ja kääntää sen paikallisen +Z:n (etupuolen) suuntaan etu.
func _aseta(n: Node3D, pos: Vector3, etu: Vector3, parent: Node3D = null) -> Node3D:
	n.position = pos
	n.rotation.y = atan2(etu.x, etu.z)
	(parent if parent != null else _furn).add_child(n)
	return n


func _box(size: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = B.boxm(size)
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	(parent if parent != null else _room).add_child(mi)
	return mi


## Pinta huoneen kehyksessä (seinä, lattia): varjostimen ofs = paikka, jotta kuvio jatkuu palasta toiseen.
func _pinta(size: Vector3, pos: Vector3, mat: ShaderMaterial, collide := false, parent: Node3D = null) -> MeshInstance3D:
	var m := mat.duplicate() as ShaderMaterial
	m.set_shader_parameter("ofs", pos)
	var mi := _box(size, pos, m, Vector3.ZERO, parent)
	if size.y > 0.3:
		mi.add_to_group(SEINA_RYHMA)
	if collide:
		var body := StaticBody3D.new()
		body.position = pos
		body.add_child(B.box_shape(size))
		_room.add_child(body)
	return mi


func _valo(pos: Vector3, c: Color, energia: float, kantama: float, varjot: bool) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = c
	l.light_energy = energia
	l.omni_range = kantama
	l.shadow_enabled = varjot
	_room.add_child(l)
	return l


## Seinävalaisin seinään (pos = seinän pinta, etu = seinästä huoneeseen) ja sen oma pieni valo lampun kohdalla.
func _seinavalo(lamppu: Node3D, pos: Vector3, etu: Vector3, c: Color, energia: float) -> void:
	_s(_aseta(lamppu, pos, etu, _room))
	_valo(lamppu.transform * (lamppu.get_meta("valo") as Vector3), c, energia, 3.2, false)


## Ullakon vinokatot näkyviin yläkameralle: vinokaton alin osa polviseinän päältä leikkauskorkeuteen asti (laatikko,
## jonka yläpinta on seinien yläreunojen tumma leikkauspinta, TAPETTI-varjostin) ja päätyseinään vinot listat kattojen
## kohdalle. Lattia hämärtyy vinokaton alla (lattiavarjostimen vino).
func _ullakon_reunat(hx: float, hz: float, polvi: float, katto: float, xk: float, mat: ShaderMaterial) -> void:
	var a := atan2(katto - polvi, hx - xk)  # vinokaton kulma vaakatasosta
	var y_leik := 1.45
	var pit := (y_leik - polvi) / sin(a)
	var lista := K.puu(Color(0.32, 0.23, 0.15), 0)
	for sx: float in [-1.0, 1.0]:
		var dv := Vector3(-sx * cos(a), sin(a), 0)  # vinoa ylös huoneeseen päin
		var nv := Vector3(sx * sin(a), cos(a), 0)  # katon yläpinnan normaali (ulos ja ylös)
		var m := mat.duplicate() as ShaderMaterial
		m.set_shader_parameter("ofs", Vector3(0, 10, 0))
		var reuna := _box(Vector3(pit, 0.06, 2.0 * hz + 2.0 * T), Vector3.ZERO, m)
		# 2 mm vinokaton sisäpinnan (yksipuolinen _vinokatto) takana, ettei alapinta välky sen kanssa
		reuna.transform = Transform3D(Basis(dv, nv, dv.cross(nv)), Vector3(sx * hx, polvi, 0) + dv * (pit / 2.0) + nv * 0.032)
		reuna.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_s(reuna)
		# Päätyseinän lista vinokaton reunassa koko matkalta polviseinästä tasakattoon
		var p0 := Vector3(sx * hx, polvi, -hz + 0.012)
		var p1 := Vector3(sx * xk, katto, -hz + 0.012)
		var ls := _box(Vector3(p0.distance_to(p1), 0.09, 0.024), Vector3.ZERO, lista)
		ls.transform = Transform3D(Basis(dv, Vector3(0, 0, 1).cross(dv), Vector3(0, 0, 1)), (p0 + p1) / 2.0 - nv * 0.045)
		_s(ls)


## Ikkunoiden takainen taivas kellon mukaan (vanhemman eli main.gd:n clock_min, sama auringon korkeus kuin main.gd
## _sun_elevation): päivällä vaalea, illalla hämärän sininen ja punertava, yöllä tumma. Ilman kelloa ennallaan.
func _paivita_taivas() -> void:
	var p := get_parent()
	if _taivaat.is_empty() or p == null or not ("clock_min" in p):
		return
	var t := float(p.get("clock_min"))
	if absf(t - _taivas_t) < 2.0:
		return
	_taivas_t = t
	var e := 26.0 + 30.0 * cos((t - 13.5 * 60.0) / 1440.0 * TAU)
	var day := clampf(e / 20.0, 0.0, 1.0)
	var low := 1.0 - clampf(absf(e - 4.0) / 14.0, 0.0, 1.0)
	var taivas := Color(0.13, 0.17, 0.32).lerp(Color(0.7, 0.81, 0.92), day).lerp(Color(0.86, 0.55, 0.42), low * 0.4)
	var metsa := Color(0.03, 0.05, 0.05).lerp(Color(0.17, 0.27, 0.18), day)
	for pr: Array in _taivaat:
		(pr[0] as StandardMaterial3D).albedo_color = taivas
		(pr[1] as StandardMaterial3D).albedo_color = metsa


func _lattia(hx: float, hz: float, mat: ShaderMaterial) -> void:
	_pinta(Vector3(2.0 * hx + 2.0 * T, 0.1, 2.0 * hz + 2.0 * T), Vector3(0, -0.05, 0), mat)
	B.mesh(_room, B.boxm(Vector3(60, 0.2, 60)), Vector3(0, -0.4, 0), Color(0.03, 0.03, 0.035))


## Takaseinä ikkuna-aukolla win = [x0, x1, y0, y1].
func _takaseina(hx: float, hz: float, h: float, mat: ShaderMaterial, win: Array) -> void:
	var z := -hz - T / 2.0
	var x0: float = win[0]
	var x1: float = win[1]
	var y0: float = win[2]
	var y1: float = win[3]
	_pinta(Vector3(x0 + hx + T, h, T), Vector3((-hx - T + x0) / 2.0, h / 2.0, z), mat, true)
	_pinta(Vector3(hx + T - x1, h, T), Vector3((x1 + hx + T) / 2.0, h / 2.0, z), mat, true)
	_pinta(Vector3(x1 - x0, y0, T), Vector3((x0 + x1) / 2.0, y0 / 2.0, z), mat, true)
	_pinta(Vector3(x1 - x0, h - y1, T), Vector3((x0 + x1) / 2.0, (y1 + h) / 2.0, z), mat)


func _sivuseinat(hx: float, hz: float, h: float, mat: ShaderMaterial) -> void:
	for sx: float in [-1.0, 1.0]:
		_pinta(Vector3(T, h, 2.0 * hz + 2.0 * T), Vector3(sx * (hx + T / 2.0), h / 2.0, 0), mat, true)


## Matala etuseinä oviaukolla, kynnys, ovenpielet ja ULOS-kyltti (kallistettu kameraa kohti kuten hotellissa).
func _etuseina(hx: float, hz: float, ovi_x: float, ovi_w: float, mat: ShaderMaterial) -> void:
	var z := hz + T / 2.0
	var a := ovi_x - ovi_w / 2.0
	var b := ovi_x + ovi_w / 2.0
	_pinta(Vector3(a + hx + T, ETU_H, T), Vector3((-hx - T + a) / 2.0, ETU_H / 2.0, z), mat, true)
	_pinta(Vector3(hx + T - b, ETU_H, T), Vector3((b + hx + T) / 2.0, ETU_H / 2.0, z), mat, true)
	var pieli := K.puu(Color(0.48, 0.32, 0.18), 1)
	_box(Vector3(ovi_w, 0.02, T), Vector3(ovi_x, 0.01, z), K.puu(Color(0.48, 0.32, 0.18), 0))
	for sx: float in [-1.0, 1.0]:
		_s(_box(Vector3(0.06, ETU_H + 0.05, T + 0.03), Vector3(ovi_x + sx * (ovi_w / 2.0 + 0.03), (ETU_H + 0.05) / 2.0, z), pieli))
	kyltti = B.sign_plate(_room, "ULOS", Color(0.16, 0.32, 0.2), Color(0.96, 0.96, 0.9), 0.2, 40, Color(0.96, 0.96, 0.9), "lihava", {"ruuvit": 0.0, "kuluma": 0.15})
	kyltti.position = Vector3(ovi_x, 0.85, hz - 0.04)
	kyltti.rotation.x = -0.6
	_s(kyltti)


## Istujan lähikameran näkemä kuori: katto alhaalta, etuseinän yläosa ja ovi sisältä. Pinnat ovat yksipuolisia, joten
## huoneen yläpuolella ja edessä kulkeva pelikamera katsoo niiden läpi.
func _lahikuori(hx: float, hz: float, h: float, ovi_x: float, seina: ShaderMaterial, katto_c: Color) -> void:
	S.katto(_room, Vector2(hx, hz), Vector3(0, h, 0), katto_c)
	var sisalta: ShaderMaterial = seina.duplicate()  # huoneen oma tapetti on kaksipuolinen: seinä peitti tuparien aamun kameran (V-890)
	sisalta.shader = K.tapetti(Color.WHITE, Color.WHITE, Color.WHITE, 0, 0.3, 0.2, 0.0, Color.WHITE, false).shader
	for t: Array in [[Vector2(hx * 2.0, h - ETU_H), Vector3(0, (h + ETU_H) / 2.0, hz - 0.002), sisalta],
			[Vector2(0.95, 2.05), Vector3(ovi_x, 1.03, hz - 0.006), K.puu(Color(0.62, 0.45, 0.27), 1)]]:
		var q := QuadMesh.new()
		q.size = t[0]
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = t[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.rotation.y = PI
		mi.position = t[1]
		_room.add_child(mi)


func _jalkalistat(hx: float, hz: float, c: Color, ovi_x: float, ovi_w: float) -> void:
	_s(_box(Vector3(2.0 * hx, 0.07, 0.014), Vector3(0, 0.035, -hz + 0.007), K.puu(c, 0)))
	for sx: float in [-1.0, 1.0]:
		_s(_box(Vector3(0.014, 0.07, 2.0 * hz), Vector3(sx * (hx - 0.007), 0.035, 0), K.puu(c, 2)))
	var a := ovi_x - ovi_w / 2.0 - 0.06
	var b := ovi_x + ovi_w / 2.0 + 0.06
	_s(_box(Vector3(a + hx, 0.07, 0.014), Vector3((a - hx) / 2.0, 0.035, hz - 0.007), K.puu(c, 0)))
	_s(_box(Vector3(hx - b, 0.07, 0.014), Vector3((b + hx) / 2.0, 0.035, hz - 0.007), K.puu(c, 0)))


## Ikkuna takaseinän aukkoon win = [x0, x1, y0, y1]: karmi, puitteet (nx x ny ruutua), lasi, ikkunalauta ja
## lasin takana maisema (taivas ja metsänreuna), joka jää seinän taakse piiloon yläkameralta.
func _ikkuna(win: Array, zw: float, kc: Color, nx: int, ny: int, likainen := false) -> void:
	var x0: float = win[0]
	var x1: float = win[1]
	var y0: float = win[2]
	var y1: float = win[3]
	var w := x1 - x0
	var hgt := y1 - y0
	var cx := (x0 + x1) / 2.0
	var cy := (y0 + y1) / 2.0
	var zc := zw - T / 2.0
	var km := K.emali(kc)
	var k := 0.06
	_s(_box(Vector3(w, k, T), Vector3(cx, y1 - k / 2.0, zc), km))
	_s(_box(Vector3(w, k, T), Vector3(cx, y0 + k / 2.0, zc), km))
	_s(_box(Vector3(k, hgt, T), Vector3(x0 + k / 2.0, cy, zc), km))
	_s(_box(Vector3(k, hgt, T), Vector3(x1 - k / 2.0, cy, zc), km))
	for i in range(1, nx):
		_s(_box(Vector3(0.05, hgt - 2.0 * k, 0.07), Vector3(x0 + w * i / nx, cy, zc + 0.02), km))
	for j in range(1, ny):
		_s(_box(Vector3(w - 2.0 * k, 0.03, 0.05), Vector3(cx, y0 + hgt * j / ny, zc + 0.02), km))
	var lasi := K.lasi(Color(0.62, 0.62, 0.55), 0.55) if likainen else K.lasi(Color(0.78, 0.86, 0.95), 0.25)
	_s(_box(Vector3(w - 2.0 * k, hgt - 2.0 * k, 0.006), Vector3(cx, cy, zc), lasi))
	_s(_box(Vector3(w + 0.12, 0.025, 0.2), Vector3(cx, y0 - 0.0125, zw + 0.05), K.puu(Color(0.82, 0.78, 0.68) if not likainen else Color(0.5, 0.42, 0.32), 0)))
	# Taivas ja metsänreuna lasin takana: värit päivitetään kellon mukaan (_paivita_taivas), illalla hämärä.
	var zt := zw - T - 0.06
	var taivas := B.unshaded(Color(0.7, 0.81, 0.92))
	var metsa := B.unshaded(Color(0.17, 0.27, 0.18))
	_s(_box(Vector3(w + 0.3, hgt + 0.3, 0.01), Vector3(cx, cy, zt), taivas))
	_s(_box(Vector3(w + 0.3, hgt * 0.32, 0.01), Vector3(cx, y0 + hgt * 0.16 - 0.15, zt + 0.012), metsa))
	_taivaat.append([taivas, metsa])


## Verho: laskokset pystykaistaleina vuorotellen edessä ja takana.
func _verho(x0: float, x1: float, y_top: float, y_bot: float, z: float, mat: Material, laskoksia := 6) -> void:
	var w := (x1 - x0) / laskoksia
	for i in laskoksia:
		var x := x0 + w * (i + 0.5)
		var dz := 0.016 if i % 2 == 0 else -0.016
		var rot := 28.0 if i % 2 == 0 else -28.0
		_s(_box(Vector3(w * 1.16, y_top - y_bot, 0.012), Vector3(x, (y_top + y_bot) / 2.0, z + dz), mat, Vector3(0, rot, 0)))


func _laatikot(lista: Array) -> void:  # [[koko, paikka, kierto astetta], ...]
	var i := _room_osat.keys().filter(func(k: String) -> bool: return k.begins_with("muuttolaatikko")).size()
	for b: Array in lista:
		var lb := K.muuttolaatikko(b[0])
		lb.position = b[1]
		lb.rotation_degrees.y = b[2]
		_room.add_child(lb)
		_room_osat["muuttolaatikko%d" % i] = lb
		i += 1


## Tyhjä tölkki: tila 0 pystyssä, 1 kyljellään, 2 rutattu.
func _tolkki(pos: Vector3, tila: int, yaw: float, merkki := "lapin_kuuma") -> Node3D:
	var t := Juomat.tee("tolkki:" + merkki, {"auki": true, "tila": tila})
	t.position = pos
	t.rotation_degrees.y = yaw
	_room.add_child(t)
	return t


## Suulakepuristettu monikulmio (x, y) z0..z1: ullakon päätyseinän palat.
func _prisma(poly: PackedVector2Array, z0: float, z1: float, mat: ShaderMaterial) -> MeshInstance3D:
	var ala := 0.0
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		ala += a.x * b.y - b.x * a.y
	if ala < 0.0:
		poly.reverse()  # vastapäivään (y ylös), jolloin reunan ulkonormaali on (e.y, -e.x)
	var tri := Geometry2D.triangulate_polygon(poly)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, tri.size(), 3):
		for k: int in [tri[i], tri[i + 2], tri[i + 1]]:
			st.set_normal(Vector3(0, 0, 1))
			st.add_vertex(Vector3(poly[k].x, poly[k].y, z1))
		for k: int in [tri[i], tri[i + 1], tri[i + 2]]:
			st.set_normal(Vector3(0, 0, -1))
			st.add_vertex(Vector3(poly[k].x, poly[k].y, z0))
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var e := (b - a).normalized()
		var n := Vector3(e.y, -e.x, 0)
		for v: Vector3 in [Vector3(a.x, a.y, z0), Vector3(b.x, b.y, z1), Vector3(b.x, b.y, z0),
				Vector3(a.x, a.y, z0), Vector3(a.x, a.y, z1), Vector3(b.x, b.y, z1)]:
			st.set_normal(n)
			st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := mat.duplicate() as ShaderMaterial
	m.set_shader_parameter("ofs", Vector3.ZERO)
	mi.material_override = m
	mi.add_to_group(SEINA_RYHMA)
	_room.add_child(mi)
	return mi


## Ullakon vinokatto alareunasta p0 yläreunaan p1 ((x, y), koko syvyys): yksipuolinen pinta katsoo huoneeseen ja alas,
## joten yläkamera ei näe sitä (kuten bändikämpän katto); kattotuolit näkyvät vinoina palkkeina.
func _vinokatto(p0: Vector2, p1: Vector2, hz: float, mat: ShaderMaterial) -> void:
	var d3 := Vector3(p1.x - p0.x, p1.y - p0.y, 0)
	var pit := d3.length()
	var d := d3 / pit
	var n := Vector3(d.y, -d.x, 0) if d.x > 0.0 else Vector3(-d.y, d.x, 0)  # huoneeseen ja alaspäin
	var keski := Vector3((p0.x + p1.x) / 2.0, (p0.y + p1.y) / 2.0, 0)
	var bas := Basis(d.cross(n), d, n)
	var q := QuadMesh.new()
	q.size = Vector2(2.0 * hz + 2.0 * T, pit)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	var m := mat.duplicate() as ShaderMaterial
	m.set_shader_parameter("ofs", Vector3(0, 10, 0))  # pinnan oma kehys: ei lattianrajan tummennusta
	mi.material_override = m
	mi.transform = Transform3D(bas, keski)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_to_group(SEINA_RYHMA)
	_room.add_child(mi)
	# Kattotuolit: yksipuoliset kaistaleet vinon pinnan edessä (huoneeseen päin), joten yläkamera ei näe niitä.
	var palkki := K.puu(Color(0.36, 0.27, 0.18), 1)
	var kq := QuadMesh.new()
	kq.size = Vector2(0.1, pit)
	var zr := -hz + 0.35
	while zr < hz:
		var r := MeshInstance3D.new()
		r.mesh = kq
		r.material_override = palkki
		r.transform = Transform3D(bas, keski + n * 0.004 + Vector3(0, 0, zr))
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.add_to_group(SEINA_RYHMA)
		_room.add_child(r)
		zr += 1.05


func _tasakatto(xk: float, y: float, hz: float, mat: ShaderMaterial) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(2.0 * xk, 2.0 * hz + 2.0 * T)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	var m := mat.duplicate() as ShaderMaterial
	m.set_shader_parameter("ofs", Vector3(0, 10, 0))
	mi.material_override = m
	mi.transform = Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)), Vector3(0, y, 0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_to_group(SEINA_RYHMA)
	_room.add_child(mi)


## Keittokomero takaseinällä x0 .. x0 + 1.7 (zb = takaseinän sisäpinta): liesi, allaskaappi ja laatikosto oranssein
## ovin, työtaso ja rosterinen allas, yläkaapit, liesituuletin, laatoitettu välitila, kahvinkeitin ja kattila.
func _keittio(x0: float, zb: float) -> void:
	var kn := Node3D.new()
	kn.name = "Keittio"
	_room.add_child(kn)
	_room_osat["keittio"] = kn
	var oranssi := K.emali(Color(0.87, 0.47, 0.12))
	var runko := K.puu(Color(0.34, 0.2, 0.1), 0)
	var kahva := B.mat(Color(0.2, 0.12, 0.06))
	var syv := 0.58
	var zf := zb + syv
	var lx := x0 + 0.3
	var em := K.emali(Color(0.94, 0.93, 0.89))
	var musta := K.emali(Color(0.1, 0.1, 0.1))
	_box(Vector3(0.6, 0.85, syv), Vector3(lx, 0.425, zb + syv / 2.0), em, Vector3.ZERO, kn)
	_box(Vector3(0.6, 0.012, syv), Vector3(lx, 0.856, zb + syv / 2.0), musta, Vector3.ZERO, kn)
	for p: Vector3 in [Vector3(-0.14, 0.075, 0.42), Vector3(0.14, 0.09, 0.42), Vector3(-0.14, 0.09, 0.16), Vector3(0.14, 0.075, 0.16)]:
		K._osa(kn, B.cyl(p.y + 0.01, p.y + 0.01, 0.008, 20), Vector3(lx + p.x, 0.864, zb + p.z), K.kromi())
		K._osa(kn, B.cyl(p.y, p.y, 0.012, 20), Vector3(lx + p.x, 0.867, zb + p.z), K.emali(Color(0.2, 0.2, 0.21)))
	_box(Vector3(0.6, 0.08, 0.02), Vector3(lx, 0.8, zf + 0.01), em, Vector3.ZERO, kn)
	for i in 4:
		K._osa(kn, B.cyl(0.017, 0.017, 0.022, 12), Vector3(lx - 0.21 + i * 0.14, 0.8, zf + 0.031), musta, Vector3(90, 0, 0))
	_box(Vector3(0.54, 0.5, 0.025), Vector3(lx, 0.44, zf + 0.0125), em, Vector3.ZERO, kn)
	_box(Vector3(0.38, 0.2, 0.004), Vector3(lx, 0.46, zf + 0.027), K.lasi(Color(0.08, 0.06, 0.05), 0.92), Vector3.ZERO, kn)
	K.putki(kn, Vector3(lx - 0.22, 0.66, zf + 0.055), Vector3(lx + 0.22, 0.66, zf + 0.055), 0.01, K.kromi())
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.02, 0.02, 0.04), Vector3(lx + sx * 0.2, 0.66, zf + 0.035), K.kromi(), Vector3.ZERO, kn)
	_box(Vector3(0.54, 0.1, 0.02), Vector3(lx, 0.1, zf + 0.01), em, Vector3.ZERO, kn)
	var cx := x0 + 0.6
	var cw := 1.1
	_box(Vector3(cw, 0.78, syv - 0.02), Vector3(cx + cw / 2.0, 0.47, zb + (syv - 0.02) / 2.0), runko, Vector3.ZERO, kn)
	_box(Vector3(cw, 0.08, syv - 0.08), Vector3(cx + cw / 2.0, 0.04, zb + (syv - 0.08) / 2.0), B.mat(Color(0.1, 0.07, 0.05)), Vector3.ZERO, kn)
	for i in 2:
		var dx := cx + 0.2 + i * 0.4
		_box(Vector3(0.392, 0.72, 0.02), Vector3(dx, 0.46, zf - 0.01), oranssi, Vector3.ZERO, kn)
		_box(Vector3(0.014, 0.12, 0.02), Vector3(dx + (0.16 if i == 0 else -0.16), 0.7, zf + 0.008), kahva, Vector3.ZERO, kn)
	for j in 3:
		var dy := 0.22 + j * 0.24
		_box(Vector3(0.292, 0.232, 0.02), Vector3(cx + 0.95, dy, zf - 0.01), oranssi, Vector3.ZERO, kn)
		_box(Vector3(0.12, 0.014, 0.02), Vector3(cx + 0.95, dy + 0.08, zf + 0.008), kahva, Vector3.ZERO, kn)
	_box(Vector3(cw, 0.035, syv + 0.02), Vector3(cx + cw / 2.0, 0.8775, zb + (syv + 0.02) / 2.0), K.puu(Color(0.6, 0.48, 0.33), 0, 0.35), Vector3.ZERO, kn)
	var ro := K.rosteri()
	_box(Vector3(0.8, 0.006, 0.56), Vector3(cx + 0.4, 0.898, zb + 0.3), ro, Vector3.ZERO, kn)
	_box(Vector3(0.38, 0.003, 0.34), Vector3(cx + 0.24, 0.9015, zb + 0.32), K.rosteri(Color(0.36, 0.37, 0.38)), Vector3.ZERO, kn)
	K._osa(kn, B.cyl(0.025, 0.025, 0.002, 12), Vector3(cx + 0.24, 0.9035, zb + 0.32), B.mat(Color(0.08, 0.08, 0.08)))
	for i in 6:
		_box(Vector3(0.006, 0.002, 0.3), Vector3(cx + 0.5 + i * 0.045, 0.9015, zb + 0.32), K.rosteri(Color(0.5, 0.51, 0.52)), Vector3.ZERO, kn)
	K.putki(kn, Vector3(cx + 0.24, 0.9, zb + 0.06), Vector3(cx + 0.24, 1.1, zb + 0.06), 0.011, K.kromi())
	K.putki(kn, Vector3(cx + 0.24, 1.1, zb + 0.06), Vector3(cx + 0.24, 1.07, zb + 0.24), 0.009, K.kromi())
	for sx: float in [-1.0, 1.0]:
		K._osa(kn, B.cyl(0.016, 0.02, 0.03, 10), Vector3(cx + 0.24 + sx * 0.08, 0.915, zb + 0.06), K.kromi())
	# Yläkaapit ja liesituuletin ovat seinässä kiinni (seinäryhmä)
	_s(_box(Vector3(1.7, 0.62, 0.32), Vector3(x0 + 0.85, 1.83, zb + 0.16), runko, Vector3.ZERO, kn))
	for i in 4:
		var ux := x0 + 0.2125 + i * 0.425
		_s(_box(Vector3(0.418, 0.6, 0.02), Vector3(ux, 1.83, zb + 0.33), oranssi, Vector3.ZERO, kn))
		_s(_box(Vector3(0.014, 0.1, 0.02), Vector3(ux + (0.17 if i % 2 == 0 else -0.17), 1.6, zb + 0.348), kahva, Vector3.ZERO, kn))
	_s(_box(Vector3(0.6, 0.1, 0.36), Vector3(lx, 1.47, zb + 0.18), K.emali(Color(0.5, 0.32, 0.17)), Vector3.ZERO, kn))
	_s(_box(Vector3(0.5, 0.008, 0.2), Vector3(lx, 1.418, zb + 0.22), B.mat(Color(0.3, 0.3, 0.3)), Vector3.ZERO, kn))
	_pinta(Vector3(1.7, 0.625, 0.01), Vector3(x0 + 0.85, 1.2075, zb + 0.005),
		K.tapetti(Color(0.9, 0.86, 0.76), Color(0.9, 0.52, 0.16), Color(0.48, 0.3, 0.16), 4, 0.15, 0.0), false, kn)
	_aseta(K.kahvinkeitin(), Vector3(cx + 0.95, 0.895, zb + 0.2), Vector3(0, 0, 1), kn)
	K._osa(kn, B.cyl(0.1, 0.095, 0.12, 18), Vector3(lx - 0.14, 0.932, zb + 0.16), K.emali(Color(0.85, 0.3, 0.12)))
	K._osa(kn, B.cyl(0.102, 0.102, 0.01, 18), Vector3(lx - 0.14, 0.997, zb + 0.16), K.emali(Color(0.82, 0.28, 0.1)))
	K._osa(kn, B.cyl(0.015, 0.015, 0.02, 8), Vector3(lx - 0.14, 1.01, zb + 0.16), musta)
	var body := StaticBody3D.new()
	body.position = Vector3(x0 + 0.85, 0.45, zb + 0.3)
	body.add_child(B.box_shape(Vector3(1.7, 0.9, 0.6)))
	kn.add_child(body)


# --- Vaihtoehdot ----------------------------------------------------------------------------------------------------

func _build_kiertotie() -> void:
	var hx := 3.0
	var hz := 2.3
	var h := 2.5
	var ovi_x := 1.9
	var tap := K.tapetti(Color(0.93, 0.88, 0.76), Color(0.88, 0.71, 0.5), Color(0.8, 0.53, 0.3), 0, 0.34, 0.12)
	var win := [-1.05, 0.15, 0.85, 2.05]
	_lattia(hx, hz, K.lattia(1, Color(0.58, 0.38, 0.2), Color(0.74, 0.54, 0.32), 0.24))
	_pinta(Vector3(2.5, 0.004, 1.15), Vector3(1.75, 0.002, -hz + 0.575), K.lattia(0, Color(0.4, 0.26, 0.16), Color(0.52, 0.36, 0.22), 0.3))
	_takaseina(hx, hz, h, tap, win)
	_lahikuori(hx, hz, h, ovi_x, tap, Color(0.86, 0.84, 0.78))
	_sivuseinat(hx, hz, h, tap)
	_etuseina(hx, hz, ovi_x, 0.95, tap)
	_jalkalistat(hx, hz, Color(0.4, 0.25, 0.13), ovi_x, 0.95)
	_ikkuna(win, -hz, Color(0.34, 0.07, 0.05), 2, 1)
	var verho := K.kangas(Color(0.86, 0.5, 0.16), 4, Color(0.95, 0.78, 0.45), Color(0.55, 0.28, 0.12), 0.16)
	_verho(-1.42, -0.98, 2.16, 0.78, -hz + 0.08, verho)
	_verho(0.08, 0.52, 2.16, 0.78, -hz + 0.08, verho)
	_s(K.putki(_room, Vector3(-1.5, 2.2, -hz + 0.08), Vector3(0.6, 2.2, -hz + 0.08), 0.012, K.puu(Color(0.4, 0.25, 0.12), 0)))
	_s(_aseta(K.patteri(0.9), Vector3(-0.35, 0, -hz), Vector3(0, 0, 1), _room))
	_s(_aseta(K.kasvi(), Vector3(-0.62, 0.85, -hz + 0.06), Vector3(0, 0, 1), _room))
	_keittio(0.62, -hz)
	# Jääkaapin paikka: pistorasia ja vaaleampi jälki linoleumissa (näkyvät, kun jääkaappia ei vielä ole)
	_s(_box(Vector3(0.08, 0.08, 0.02), Vector3(2.82, 0.32, -hz + 0.01), K.emali(Color(0.95, 0.95, 0.92))))
	for sx: float in [-1.0, 1.0]:
		_s(_box(Vector3(0.012, 0.012, 0.004), Vector3(2.82 + sx * 0.012, 0.32, -hz + 0.021), B.mat(Color(0.1, 0.1, 0.1))))
	_box(Vector3(0.54, 0.002, 0.56), Vector3(2.66, 0.005, -hz + 0.3), B.mat(Color(0.5, 0.36, 0.24)))
	# Yleisvalo näkymättömänä keskellä (kuten muissa sisätiloissa) ja oranssi lukuvalo seinällä nojatuolin yllä.
	_valo(Vector3(-0.5, 1.9, 0.5), Color(1.0, 0.86, 0.66), 0.9, 8.0, true)
	_valo(Vector3(1.6, 2.1, -1.4), Color(1.0, 0.92, 0.8), 0.3, 5.0, false)
	_seinavalo(K.seinalamppu(0), Vector3(-hx, 1.5, 0.95), Vector3(1, 0, 0), Color(1.0, 0.82, 0.55), 0.55)
	var j1 := K.juliste("ROUTASIELU", Color(0.14, 0.1, 0.16), Color(0.98, 0.86, 0.3), 0, Vector2(0.5, 0.7))
	_s(_aseta(j1, Vector3(-2.42, 1.5, -hz + 0.001), Vector3(0, 0, 1), _room))
	_room_osat["juliste0"] = j1
	var j2 := K.juliste("LEIJONAT 95", Color(0.96, 0.96, 0.94), Color(0.1, 0.22, 0.6), 1, Vector2(0.42, 0.56),
		Color(0.96, 0.96, 0.94), Color(0.1, 0.25, 0.62))
	_s(_aseta(j2, Vector3(-1.7, 1.6, -hz + 0.001), Vector3(0, 0, 1), _room))
	_room_osat["juliste1"] = j2
	_aseta(K.rasymatto(Vector2(1.5, 0.7)), Vector3(-1.94, 0, -0.75), Vector3(0, 0, 1), _room)
	_box(Vector3(0.8, 0.012, 0.5), Vector3(ovi_x, 0.006, hz - 0.32), K.kangas(Color(0.42, 0.3, 0.18), 0, Color(0.6, 0.48, 0.3), Color(0.25, 0.17, 0.1)))
	var naul := K.naulakko(3, Color(0.24, 0.3, 0.2))
	_s(_aseta(naul, Vector3(hx, 1.62, 1.35), Vector3(-1, 0, 0), _room))
	_room_osat["naulakko"] = naul
	_laatikot([[Vector3(0.55, 0.42, 0.42), Vector3(-2.5, 0, 1.75), 4.0],
		[Vector3(0.45, 0.32, 0.36), Vector3(-2.48, 0.42, 1.74), -10.0],
		[Vector3(0.5, 0.38, 0.4), Vector3(-1.75, 0, 1.9), 15.0]])
	_L["bounds"] = Rect2(-hx, -hz, 2.0 * hx, 2.0 * hz)
	_L["spot_ovi"] = Vector3(ovi_x, 0, hz - 0.55)
	_L["sanky"] = [Vector3(-1.94, 0, -hz + 0.5), Vector3(0, 0, 1), -1.0]
	_L["patja"] = [Vector3(-1.94, 0, -hz + 0.45)]
	_L["sanky_runko"] = Color(0.55, 0.36, 0.2)
	_L["sanky_peite"] = Color(0.3, 0.42, 0.6)
	_L["patja_peite"] = Color(0.6, 0.36, 0.2)
	_L["poyta"] = [Vector3(0.95, 0, -0.35), Vector3(0, 0, 1), Vector2(0.8, 0.6), 1, Color(0.6, 0.42, 0.25)]
	_L["tuolit"] = [[Vector3(0.35, 0, -0.35), Vector3(1, 0, 0)], [Vector3(1.55, 0, -0.35), Vector3(-1, 0, 0)]]
	_L["puhelin_poyta"] = [Vector3(0.18, 0, -0.06), Vector3(-0.2, 0, 1).normalized()]
	_L["spot_puhelin_poyta"] = Vector3(1.1, 0, -1.12)  # pöydän takana: kävelijä ei peitä puhelinta yläkameralta
	_L["puhelin_teline"] = [Vector3(hx - 0.25, 0, 0.3), Vector3(-1, 0, 0), "poyta"]
	_L["spot_puhelin_teline"] = Vector3(hx - 0.9, 0, 0.3)
	_L["nojatuoli"] = [Vector3(-2.38, 0, 0.35), Vector3(1, 0, 0.32).normalized()]
	_L["jaakaappi"] = [Vector3(2.66, 0, -hz + 0.3), Vector3(0, 0, 1)]
	_L["ikkuna"] = [Vector3(-0.45, 0, -1.72), Vector3(0.25, 0, 1).normalized()]


func _build_gasthaus() -> void:
	var hx := 2.4
	var hz := 2.0
	var h := 2.8
	var ovi_x := 1.2
	var tap := K.tapetti(Color(0.8, 0.76, 0.6), Color(0.68, 0.36, 0.34), Color(0.45, 0.53, 0.35), 1, 0.22, 0.38, 0.95,
		Color(0.55, 0.62, 0.52))
	var win := [-0.1, 0.6, 0.82, 2.2]
	_lattia(hx, hz, K.lattia(2, Color(0.5, 0.26, 0.17), Color(0.64, 0.5, 0.34), 0.16))
	_takaseina(hx, hz, h, tap, win)
	_lahikuori(hx, hz, h, ovi_x, tap, Color(0.84, 0.81, 0.73))
	_sivuseinat(hx, hz, h, tap)
	_etuseina(hx, hz, ovi_x, 0.9, tap)
	_jalkalistat(hx, hz, Color(0.42, 0.28, 0.17), ovi_x, 0.9)
	var lista := K.puu(Color(0.45, 0.3, 0.18), 0)
	var x0: float = win[0]
	var x1: float = win[1]
	_s(_box(Vector3(x0 + hx, 0.035, 0.022), Vector3((-hx + x0) / 2.0, 0.95, -hz + 0.011), lista))
	_s(_box(Vector3(hx - x1, 0.035, 0.022), Vector3((x1 + hx) / 2.0, 0.95, -hz + 0.011), lista))
	for sx: float in [-1.0, 1.0]:
		_s(_box(Vector3(0.022, 0.035, 2.0 * hz), Vector3(sx * (hx - 0.011), 0.95, 0), K.puu(Color(0.45, 0.3, 0.18), 2)))
	_ikkuna(win, -hz, Color(0.95, 0.95, 0.93), 2, 3)
	var pm := K.pitsi(Color(0.97, 0.96, 0.92), 0.05)
	_verho(-0.32, -0.04, 2.26, 0.86, -hz + 0.07, pm, 4)
	_verho(0.54, 0.82, 2.26, 0.86, -hz + 0.07, pm, 4)
	_s(_box(Vector3(1.2, 0.2, 0.01), Vector3(0.25, 2.2, -hz + 0.09), pm))
	_s(K.putki(_room, Vector3(-0.42, 2.31, -hz + 0.075), Vector3(0.92, 2.31, -hz + 0.075), 0.008, K.kromi()))
	_s(_aseta(K.patteri(0.65, true), Vector3(0.25, 0, -hz), Vector3(0, 0, 1), _room))
	_s(_aseta(K.kasvi(true), Vector3(0.45, 0.82, -hz + 0.06), Vector3(0, 0, 1), _room))
	var pa := K.pesuallas()
	_s(_aseta(pa, Vector3(hx, 0, -0.05), Vector3(-1, 0, 0), _room))
	_room_osat["pesuallas"] = pa
	var pb := StaticBody3D.new()  # kävelijä ei kulje altaan läpi
	pb.position = Vector3(hx - 0.22, 0.55, -0.05)
	pb.add_child(B.box_shape(Vector3(0.44, 1.1, 0.52)))
	_room.add_child(pb)
	var naul := K.naulakko(4, Color(0.3, 0.3, 0.33))
	_s(_aseta(naul, Vector3(hx, 1.7, 1.15), Vector3(-1, 0, 0), _room))
	_room_osat["naulakko"] = naul
	var taulu := K.juliste("", Color(0.95, 0.93, 0.86), Color.BLACK, 3, Vector2(0.46, 0.36))
	_s(_aseta(taulu, Vector3(-0.95, 1.62, -hz + 0.001), Vector3(0, 0, 1), _room))
	_room_osat["juliste0"] = taulu
	var j2 := K.juliste("LEIJONAT 95", Color(0.96, 0.96, 0.94), Color(0.1, 0.22, 0.6), 1, Vector2(0.36, 0.48),
		Color(0.96, 0.96, 0.94), Color(0.1, 0.25, 0.62))
	_s(_aseta(j2, Vector3(1.2, 1.55, -hz + 0.001), Vector3(0, 0, 1), _room))
	_room_osat["juliste1"] = j2
	# Yleisvalo näkymättömänä (kuten muissa sisätiloissa) ja messinkinen seinävalaisin sängyn päädyssä.
	_valo(Vector3(-0.2, 2.15, 0.55), Color(1.0, 0.84, 0.62), 0.85, 7.0, true)
	_valo(Vector3(1.4, 2.0, 0.6), Color(1.0, 0.9, 0.78), 0.25, 5.0, false)
	_seinavalo(K.seinalamppu(1), Vector3(-hx, 1.3, -1.6), Vector3(1, 0, 0), Color(1.0, 0.84, 0.6), 0.5)
	_aseta(K.rasymatto(Vector2(1.3, 0.6), Color(0.45, 0.5, 0.3), Color(0.7, 0.35, 0.3), Color(0.82, 0.78, 0.62)),
		Vector3(-0.95, 0, -0.95), Vector3(1, 0, 0), _room)
	_laatikot([[Vector3(0.5, 0.38, 0.4), Vector3(-0.4, 0, 1.62), 8.0],
		[Vector3(0.42, 0.3, 0.34), Vector3(0.22, 0, 1.72), -12.0]])
	_L["aina"] = {"sanky": true, "poyta": true}
	_L["bounds"] = Rect2(-hx, -hz, 2.0 * hx, 2.0 * hz)
	_L["spot_ovi"] = Vector3(ovi_x, 0, hz - 0.55)
	_L["sanky"] = [Vector3(-1.88, 0, -0.95), Vector3(1, 0, 0), 1.0]
	_L["patja"] = [Vector3(-1.95, 0, -0.95)]
	_L["sanky_runko"] = Color(0.88, 0.86, 0.8)
	_L["sanky_peite"] = Color(0.74, 0.5, 0.52)
	_L["patja_peite"] = Color(0.5, 0.4, 0.3)
	_L["poyta"] = [Vector3(0.25, 0, -1.6), Vector3(0, 0, 1), Vector2(0.65, 0.5), 2, Color(0.45, 0.3, 0.18)]
	_L["tuolit"] = [[Vector3(0.25, 0, -0.98), Vector3(0, 0, -1)]]
	_L["puhelin_poyta"] = [Vector3(0.14, 0, 0.02), Vector3(0.3, 0, 1).normalized()]
	_L["spot_puhelin_poyta"] = Vector3(0.95, 0, -1.25)
	_L["puhelin_teline"] = [Vector3(0.95, 0, -1.7), Vector3(0, 0, 1), "jakkara"]
	_L["spot_puhelin_teline"] = Vector3(0.95, 0, -1.1)
	_L["nojatuoli"] = [Vector3(-1.75, 0, 1.2), Vector3(1, 0, -0.2).normalized()]
	_L["jaakaappi"] = [Vector3(1.95, 0, -hz + 0.3), Vector3(0, 0, 1)]
	_L["ikkuna"] = [Vector3(-0.55, 0, -1.55), Vector3(0.3, 0, 1).normalized()]


func _build_asema() -> void:
	var hx := 3.0
	var hz := 2.6
	var polvi := 0.9
	var katto := 2.4
	var xk := hx - (katto - polvi) / tan(deg_to_rad(50.0))
	var ovi_x := 1.5
	var lauta := K.tapetti(Color(0.5, 0.4, 0.29), Color.BLACK, Color.BLACK, 2, 0.13, 0.45)
	var lauta1 := K.tapetti(Color(0.45, 0.36, 0.26), Color.BLACK, Color.BLACK, 2, 0.15, 0.3, 0.0, Color.BLACK, false)
	_lattia(hx, hz, K.lattia(3, Color(0.4, 0.34, 0.26), Color(0.48, 0.4, 0.31), 0.2, Vector2(hx, hz), hx - xk))
	for sx: float in [-1.0, 1.0]:
		_pinta(Vector3(T, polvi, 2.0 * hz + 2.0 * T), Vector3(sx * (hx + T / 2.0), polvi / 2.0, 0), lauta, true)
	var wy0 := 1.35
	var wy1 := 2.0
	var wx := 0.3
	var z0 := -hz - T
	var z1 := -hz
	_prisma(PackedVector2Array([Vector2(-hx, 0), Vector2(-wx, 0), Vector2(-wx, katto), Vector2(-xk, katto), Vector2(-hx, polvi)]), z0, z1, lauta)
	_prisma(PackedVector2Array([Vector2(wx, 0), Vector2(hx, 0), Vector2(hx, polvi), Vector2(xk, katto), Vector2(wx, katto)]), z0, z1, lauta)
	_pinta(Vector3(2.0 * wx, wy0, T), Vector3(0, wy0 / 2.0, -hz - T / 2.0), lauta)
	_pinta(Vector3(2.0 * wx, katto - wy1, T), Vector3(0, (wy1 + katto) / 2.0, -hz - T / 2.0), lauta)
	var seina := StaticBody3D.new()
	seina.position = Vector3(0, 1.0, -hz - T / 2.0)
	seina.add_child(B.box_shape(Vector3(2.0 * hx, 2.0, T)))
	_room.add_child(seina)
	_ikkuna([-wx, wx, wy0, wy1], -hz, Color(0.8, 0.78, 0.72), 2, 2, true)
	_etuseina(hx, hz, ovi_x, 0.9, lauta)
	_vinokatto(Vector2(-hx, polvi), Vector2(-xk, katto), hz, lauta1)
	_vinokatto(Vector2(hx, polvi), Vector2(xk, katto), hz, lauta1)
	_tasakatto(xk, katto, hz, lauta1)
	_ullakon_reunat(hx, hz, polvi, katto, xk, lauta1)
	# Yleisvalo näkymättömänä (kuten muissa sisätiloissa) ja paljas hehkulamppu posliinikannassa päätyseinällä.
	_valo(Vector3(0.0, 1.95, -0.3), Color(1.0, 0.8, 0.52), 1.0, 7.0, true)
	_seinavalo(K.seinalamppu(2), Vector3(-0.62, 1.8, -hz), Vector3(0, 0, 1), Color(1.0, 0.8, 0.5), 0.6)
	# Mopopoikien kätkö takanurkassa vinokaton alla: pinotut pahvilaatikot ja urheilukassi
	var kat := Node3D.new()
	kat.name = "Katko"
	_room.add_child(kat)
	_room_osat["laatikot"] = kat
	for b: Array in [[Vector3(0.6, 0.45, 0.45), Vector3(2.2, 0, -2.25), 5.0], [Vector3(0.5, 0.4, 0.42), Vector3(2.18, 0.45, -2.24), -8.0],
			[Vector3(0.55, 0.42, 0.5), Vector3(2.25, 0, -1.65), -4.0], [Vector3(0.4, 0.3, 0.35), Vector3(1.65, 0, -2.3), 12.0]]:
		var lb := K.muuttolaatikko(b[0])
		lb.position = b[1]
		lb.rotation_degrees.y = b[2]
		kat.add_child(lb)
	var kassi := K.urheilukassi()
	kassi.position = Vector3(2.3, 0, -0.95)
	kassi.rotation_degrees.y = 95.0
	kat.add_child(kassi)
	_tolkki(Vector3(-1.45, 0, -0.35), 1, 30.0)
	_tolkki(Vector3(-2.2, 0, -2.3), 0, 0.0, "kontio")
	_tolkki(Vector3(2.15, 0.85, -2.2), 0, 0.0)
	_tolkki(Vector3(1.8, 0, -1.25), 2, 70.0, "kontio")
	_s(_tolkki(Vector3(0.12, 1.35, -hz + 0.05), 0, 0.0))  # ikkunalaudalla
	var j1 := K.juliste("MOPOKERHO", Color(0.95, 0.82, 0.2), Color(0.1, 0.08, 0.08), 2, Vector2(0.45, 0.6),
		Color(0.95, 0.82, 0.2), Color(0.1, 0.08, 0.08))
	_s(_aseta(j1, Vector3(-1.1, 1.35, -hz + 0.001), Vector3(0, 0, 1), _room))
	_room_osat["juliste0"] = j1
	var j2 := K.juliste("LEIJONAT 95", Color(0.9, 0.9, 0.86), Color(0.1, 0.22, 0.6), 1, Vector2(0.38, 0.5),
		Color(0.9, 0.9, 0.86), Color(0.1, 0.25, 0.62))
	_s(_aseta(j2, Vector3(1.62, 1.25, -hz + 0.001), Vector3(0, 0, 1), _room))
	j2.rotation_degrees.z = -4.0
	_room_osat["juliste1"] = j2
	_laatikot([[Vector3(0.5, 0.38, 0.4), Vector3(0.45, 0, 1.95), -6.0], [Vector3(0.45, 0.32, 0.36), Vector3(-0.2, 0, 2.05), 10.0]])
	_L["bounds"] = Rect2(-2.4, -hz, 4.8, 2.0 * hz)
	_L["spot_ovi"] = Vector3(ovi_x, 0, hz - 0.55)
	_L["sanky"] = [Vector3(-2.47, 0, -0.95), Vector3(1, 0, 0), 1.0]
	_L["patja"] = [Vector3(-2.45, 0, -0.95)]
	_L["sanky_runko"] = Color(0.5, 0.34, 0.2)
	_L["sanky_peite"] = Color(0.45, 0.42, 0.36)
	_L["patja_peite"] = Color(0.45, 0.32, 0.22)
	_L["poyta"] = [Vector3(0.1, 0, 0.0), Vector3(0, 0, 1), Vector2(0.8, 0.6), 0, Color(0.5, 0.36, 0.22)]
	_L["tuolit"] = [[Vector3(-0.5, 0, 0.0), Vector3(1, 0, 0)], [Vector3(0.7, 0, 0.0), Vector3(-1, 0, 0)]]
	_L["puhelin_poyta"] = [Vector3(-0.15, 0, 0.05), Vector3(0, 0, 1)]
	_L["spot_puhelin_poyta"] = Vector3(-0.05, 0, -0.68)  # pöydän takana: kävelijä ei peitä puhelinta yläkameralta
	_L["puhelin_teline"] = [Vector3(-1.6, 0, -2.2), Vector3(0, 0, 1), "jakkara"]
	_L["spot_puhelin_teline"] = Vector3(-1.05, 0, -1.9)
	_L["nojatuoli"] = [Vector3(-1.75, 0, 1.45), Vector3(0.8, 0, -0.6).normalized()]
	_L["jaakaappi"] = [Vector3(0.85, 0, -hz + 0.3), Vector3(0, 0, 1)]
	_L["ikkuna"] = [Vector3(-0.5, 0, -2.15), Vector3(0.25, 0, 1).normalized()]
	_L["spot_laatikot"] = Vector3(1.45, 0, -0.75)


## Kajaanin omakotitalon tupakeittiö (rikos/omakotitalo.gd). Etu = +Z (matala seinä ja ulko-ovi oikealla), takaseinällä
## vasemmalta sänky, ikkuna patterin yllä, televisio, jääkaappi ja keittiö; saunan ovi vasemmalla seinällä.
func _build_talo() -> void:
	var hx := 4.2
	var hz := 2.8
	var h := 2.5
	var ovi_x := 3.0
	var tap := K.tapetti(Color(0.86, 0.76, 0.58), Color(0.62, 0.42, 0.24), Color(0.5, 0.3, 0.16), 0, 0.3, 0.08)
	var win := [-1.6, 0.0, 0.85, 2.05]
	_lattia(hx, hz, K.lattia(1, Color(0.62, 0.42, 0.22), Color(0.76, 0.56, 0.34), 0.24))
	_takaseina(hx, hz, h, tap, win)
	_lahikuori(hx, hz, h, ovi_x, tap, Color(0.88, 0.85, 0.77))
	_sivuseinat(hx, hz, h, tap)
	_etuseina(hx, hz, ovi_x, 0.95, tap)
	_jalkalistat(hx, hz, Color(0.4, 0.25, 0.13), ovi_x, 0.95)
	_ikkuna(win, -hz, Color(0.92, 0.92, 0.9), 2, 1)
	var verho := K.kangas(Color(0.78, 0.62, 0.3), 4, Color(0.92, 0.84, 0.6), Color(0.5, 0.32, 0.14), 0.16)
	_verho(-1.95, -1.5, 2.16, 0.8, -hz + 0.08, verho)
	_verho(-0.1, 0.35, 2.16, 0.8, -hz + 0.08, verho)
	_s(K.putki(_room, Vector3(-2.05, 2.2, -hz + 0.08), Vector3(0.45, 2.2, -hz + 0.08), 0.012, K.puu(Color(0.4, 0.25, 0.12), 0)))
	_s(_aseta(K.patteri(1.1), Vector3(-0.8, 0, -hz), Vector3(0, 0, 1), _room))
	_s(_aseta(K.kasvi(), Vector3(-0.35, 0.85, -hz + 0.06), Vector3(0, 0, 1), _room))
	_keittio(2.2, -hz)
	_tv(Vector3(0.75, 0, -hz + 0.25))
	_saunan_ovi(-hx, 0.9)
	_valo(Vector3(0.0, 1.9, 0.3), Color(1.0, 0.86, 0.66), 1.0, 10.0, true)
	_valo(Vector3(2.9, 2.1, -1.2), Color(1.0, 0.92, 0.8), 0.35, 5.0, false)
	_seinavalo(K.seinalamppu(0), Vector3(-hx, 1.5, -1.0), Vector3(1, 0, 0), Color(1.0, 0.82, 0.55), 0.5)
	var taulu := K.juliste("", Color(0.95, 0.93, 0.86), Color.BLACK, 3, Vector2(0.6, 0.45))
	_s(_aseta(taulu, Vector3(1.55, 1.6, -hz + 0.001), Vector3(0, 0, 1), _room))
	_room_osat["juliste0"] = taulu
	_aseta(K.rasymatto(Vector2(1.6, 0.8), Color(0.55, 0.3, 0.2), Color(0.85, 0.62, 0.3), Color(0.35, 0.45, 0.3)),
		Vector3(0.75, 0, -0.85), Vector3(1, 0, 0), _room)
	_box(Vector3(0.8, 0.012, 0.5), Vector3(ovi_x, 0.006, hz - 0.32), K.kangas(Color(0.42, 0.3, 0.18), 0, Color(0.6, 0.48, 0.3), Color(0.25, 0.17, 0.1)))
	var naul := K.naulakko(4, Color(0.24, 0.3, 0.2))
	_s(_aseta(naul, Vector3(hx, 1.62, 1.6), Vector3(-1, 0, 0), _room))
	_room_osat["naulakko"] = naul
	_laatikot([[Vector3(0.55, 0.42, 0.42), Vector3(-3.6, 0, 2.2), 6.0],
		[Vector3(0.45, 0.32, 0.36), Vector3(-3.58, 0.42, 2.18), -9.0]])
	_L["aina"] = {"sanky": true, "poyta": true, "jaakaappi": true, "nojatuoli": true}
	_L["bounds"] = Rect2(-hx, -hz, 2.0 * hx, 2.0 * hz)
	_L["spot_ovi"] = Vector3(ovi_x, 0, hz - 0.55)
	_L["sanky"] = [Vector3(-3.15, 0, -hz + 0.5), Vector3(0, 0, 1), -1.0]
	_L["patja"] = [Vector3(-3.15, 0, -hz + 0.45)]
	_L["sanky_runko"] = Color(0.5, 0.32, 0.18)
	_L["sanky_peite"] = Color(0.62, 0.3, 0.22)
	_L["patja_peite"] = Color(0.6, 0.36, 0.2)
	_L["poyta"] = [Vector3(2.9, 0, 0.3), Vector3(0, 0, 1), Vector2(1.1, 0.75), 1, Color(0.6, 0.42, 0.25)]
	_L["tuolit"] = [[Vector3(2.2, 0, 0.3), Vector3(1, 0, 0)], [Vector3(3.6, 0, 0.3), Vector3(-1, 0, 0)]]
	_L["puhelin_poyta"] = [Vector3(0.3, 0, -0.1), Vector3(-0.2, 0, 1).normalized()]
	_L["spot_puhelin_poyta"] = Vector3(3.2, 0, -0.55)  # pöydän takana: kävelijä ei peitä puhelinta yläkameralta
	_L["puhelin_teline"] = [Vector3(hx - 0.25, 0, -0.4), Vector3(-1, 0, 0), "poyta"]
	_L["spot_puhelin_teline"] = Vector3(hx - 0.9, 0, -0.4)
	_L["nojatuoli"] = [Vector3(0.75, 0, 0.6), Vector3(0, 0, -1)]
	_L["jaakaappi"] = [Vector3(1.85, 0, -hz + 0.3), Vector3(0, 0, 1)]
	_L["ikkuna"] = [Vector3(-0.8, 0, -2.0), Vector3(0.25, 0, 1).normalized()]
	_L["lisa_spots"] = {"sauna": Vector3(-hx + 0.7, 0, 0.9), "tv": Vector3(0.75, 0, -1.1)}


## Kajaanin kerrostaloyksiö (luvun 8 loput 4–6). Etu = +Z (matala seinä ja ulko-ovi oikealla). Takaseinällä vasemmalta
## sänky, leveä ikkuna patterin yllä ja keittiö jääkaappeineen; nojatuoli vasemmalla seinällä ja televisio sen edessä
## huoneen keskellä (kuvaruutu nojatuolia kohti). Muuttolaatikot pinoissa oven vieressä ja ikkunan alla.
func _build_kerrostalo() -> void:
	var hx := 3.2
	var hz := 2.4
	var h := 2.5
	var ovi_x := 2.1
	var tap := K.tapetti(Color(0.93, 0.91, 0.84), Color(0.78, 0.8, 0.7), Color(0.7, 0.6, 0.62), 1, 0.26, 0.04)
	var win := [-1.4, 0.6, 0.8, 2.1]
	_lattia(hx, hz, K.lattia(1, Color(0.72, 0.56, 0.36), Color(0.82, 0.68, 0.46), 0.22))
	_pinta(Vector3(2.6, 0.004, 1.2), Vector3(1.9, 0.002, -hz + 0.6), K.lattia(0, Color(0.56, 0.52, 0.44), Color(0.66, 0.62, 0.52), 0.3))
	_takaseina(hx, hz, h, tap, win)
	_lahikuori(hx, hz, h, ovi_x, tap, Color(0.93, 0.92, 0.88))
	_sivuseinat(hx, hz, h, tap)
	_etuseina(hx, hz, ovi_x, 0.95, tap)
	_jalkalistat(hx, hz, Color(0.86, 0.84, 0.78), ovi_x, 0.95)
	_ikkuna(win, -hz, Color(0.95, 0.95, 0.93), 3, 1)
	var verho := K.kangas(Color(0.62, 0.7, 0.66), 4, Color(0.84, 0.88, 0.8), Color(0.38, 0.46, 0.42), 0.18)
	_verho(-1.8, -1.35, 2.2, 0.75, -hz + 0.08, verho)
	_verho(0.5, 0.8, 2.2, 0.75, -hz + 0.08, verho)  # keittiö alkaa x 0,85
	_s(K.putki(_room, Vector3(-1.9, 2.24, -hz + 0.08), Vector3(0.82, 2.24, -hz + 0.08), 0.012, K.kromi()))
	_s(_aseta(K.patteri(1.4), Vector3(-0.4, 0, -hz), Vector3(0, 0, 1), _room))
	_keittio(0.85, -hz)  # 0,85–2,55; jääkaappi sen oikealla puolella
	_tv(Vector3(-0.7, 0, 0.95), Vector3(-1.0, 0, -0.45).normalized())
	_valo(Vector3(-0.4, 1.9, 0.4), Color(1.0, 0.88, 0.7), 0.9, 9.0, true)
	_valo(Vector3(2.0, 2.1, -1.4), Color(1.0, 0.93, 0.82), 0.35, 5.0, false)
	_seinavalo(K.seinalamppu(0), Vector3(-hx, 1.55, -0.6), Vector3(1, 0, 0), Color(1.0, 0.84, 0.6), 0.5)
	var taulu := K.juliste("", Color(0.9, 0.92, 0.95), Color.BLACK, 3, Vector2(0.55, 0.4))
	_s(_aseta(taulu, Vector3(-2.55, 1.6, -hz + 0.001), Vector3(0, 0, 1), _room))
	_room_osat["juliste0"] = taulu
	_aseta(K.rasymatto(Vector2(1.5, 0.75), Color(0.35, 0.45, 0.55), Color(0.85, 0.8, 0.62), Color(0.6, 0.3, 0.25)),
		Vector3(-1.6, 0, 0.35), Vector3(1, 0, 0), _room)
	_box(Vector3(0.8, 0.012, 0.5), Vector3(ovi_x, 0.006, hz - 0.32), K.kangas(Color(0.3, 0.3, 0.32), 0, Color(0.5, 0.5, 0.52), Color(0.2, 0.2, 0.22)))
	var naul := K.naulakko(3, Color(0.3, 0.3, 0.32))
	_s(_aseta(naul, Vector3(hx, 1.62, 1.45), Vector3(-1, 0, 0), _room))
	_room_osat["naulakko"] = naul
	# Purkamattomat muuttolaatikot (muutto_kajaani.gd KOTI: "Muuttolaatikot on vielä purkamatta").
	_laatikot([[Vector3(0.55, 0.42, 0.42), Vector3(0.9, 0, 1.95), 6.0],
		[Vector3(0.45, 0.32, 0.36), Vector3(0.92, 0.42, 1.94), -8.0],
		[Vector3(0.5, 0.38, 0.4), Vector3(0.25, 0, 2.0), -14.0],
		[Vector3(0.5, 0.36, 0.4), Vector3(0.6, 0, -1.55), 10.0]])
	_L["bounds"] = Rect2(-hx, -hz, 2.0 * hx, 2.0 * hz)
	_L["spot_ovi"] = Vector3(ovi_x, 0, hz - 0.55)
	_L["sanky"] = [Vector3(-2.15, 0, -hz + 0.5), Vector3(0, 0, 1), -1.0]
	_L["patja"] = [Vector3(-2.15, 0, -hz + 0.45)]
	_L["sanky_runko"] = Color(0.55, 0.36, 0.2)
	_L["sanky_peite"] = Color(0.3, 0.42, 0.6)
	_L["patja_peite"] = Color(0.6, 0.36, 0.2)
	_L["poyta"] = [Vector3(1.6, 0, -0.15), Vector3(0, 0, 1), Vector2(0.8, 0.6), 1, Color(0.6, 0.42, 0.25)]
	_L["tuolit"] = [[Vector3(1.0, 0, -0.15), Vector3(1, 0, 0)], [Vector3(2.2, 0, -0.15), Vector3(-1, 0, 0)]]
	_L["puhelin_poyta"] = [Vector3(0.18, 0, -0.06), Vector3(-0.2, 0, 1).normalized()]
	_L["spot_puhelin_poyta"] = Vector3(1.75, 0, -0.92)  # pöydän takana: kävelijä ei peitä puhelinta yläkameralta
	_L["puhelin_teline"] = [Vector3(hx - 0.25, 0, 0.35), Vector3(-1, 0, 0), "poyta"]
	_L["spot_puhelin_teline"] = Vector3(hx - 0.9, 0, 0.35)
	_L["nojatuoli"] = [Vector3(-2.6, 0, 0.55), Vector3(1, 0, 0.2).normalized()]
	_L["jaakaappi"] = [Vector3(2.85, 0, -hz + 0.3), Vector3(0, 0, 1)]
	_L["ikkuna"] = [Vector3(-0.4, 0, -1.85), Vector3(0.25, 0, 1).normalized()]
	_L["lisa_spots"] = {"tv": Vector3(0.15, 0, 1.0)}  # television oikealla puolella (edessä on nojatuolin kohta)
	_huoneen_ovi(-hx, 1.72)  # kylpyhuone
	_L["lisa_spots"]["suihku"] = Vector3(-hx + 0.45, 0, 1.72)
	if _huoneita > 1:
		_huoneen_ovi(hx, -1.0)
		_L["lisa_spots"]["makuuhuone"] = Vector3(hx - 0.45, 0, -1.0)


## 80-luvun putkitelevisio tiikkisellä tasolla (paikallinen +Z = kuvaruutu, etu = kuvaruudun suunta). Törmäys tasolle.
func _tv(pos: Vector3, etu := Vector3(0, 0, 1)) -> void:
	var tv := Node3D.new()
	tv.name = "Televisio"
	_room.add_child(tv)
	tv.position = pos
	tv.rotation.y = atan2(etu.x, etu.z)  # kuten _aseta
	_room_osat["tv"] = tv
	var tiikki := K.puu(Color(0.5, 0.3, 0.15), 0, 0.4)
	_box(Vector3(0.95, 0.5, 0.45), Vector3(0, 0.25, 0), tiikki, Vector3.ZERO, tv)
	_box(Vector3(0.9, 0.012, 0.42), Vector3(0, 0.505, 0), K.puu(Color(0.42, 0.25, 0.12), 0, 0.3), Vector3.ZERO, tv)
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.42, 0.38, 0.02), Vector3(sx * 0.225, 0.25, 0.225), K.puu(Color(0.46, 0.27, 0.13), 1, 0.4), Vector3.ZERO, tv)
		_box(Vector3(0.012, 0.08, 0.02), Vector3(sx * 0.03, 0.3, 0.24), B.mat(Color(0.75, 0.62, 0.35)), Vector3.ZERO, tv)
	var kuori := K.emali(Color(0.12, 0.12, 0.13))
	_box(Vector3(0.62, 0.48, 0.44), Vector3(0, 0.75, -0.02), kuori, Vector3.ZERO, tv)
	_box(Vector3(0.5, 0.38, 0.06), Vector3(0, 0.76, -0.27), kuori, Vector3.ZERO, tv)
	_box(Vector3(0.48, 0.36, 0.006), Vector3(0, 0.77, 0.203), K.lasi(Color(0.1, 0.14, 0.13), 0.85), Vector3.ZERO, tv)
	var kuva := QuadMesh.new()
	kuva.size = Vector2(0.45, 0.335)
	_tv_ruutu = B.mesh(tv, kuva, Vector3(0, 0.77, 0.2085), Color.BLACK)
	_tv_ruutu.visible = false
	_tv_valo = OmniLight3D.new()
	_tv_valo.light_color = Color(0.62, 0.75, 1.0)
	_tv_valo.omni_range = 3.2
	_tv_valo.position = Vector3(0, 0.85, 0.55)
	_tv_valo.visible = false
	tv.add_child(_tv_valo)
	_box(Vector3(0.62, 0.06, 0.012), Vector3(0, 0.54, 0.205), K.emali(Color(0.2, 0.2, 0.22)), Vector3.ZERO, tv)
	for i in 4:
		_box(Vector3(0.03, 0.015, 0.01), Vector3(0.12 + i * 0.045, 0.54, 0.214), K.kromi(), Vector3.ZERO, tv)
	K.putki(tv, Vector3(-0.08, 0.99, -0.05), Vector3(-0.22, 1.3, -0.1), 0.004, K.kromi())  # sisäantenni
	K.putki(tv, Vector3(0.08, 0.99, -0.05), Vector3(0.24, 1.28, -0.08), 0.004, K.kromi())
	var body := StaticBody3D.new()
	body.position = Vector3(0, 0.45, 0)
	body.add_child(B.box_shape(Vector3(0.95, 0.9, 0.46)))
	tv.add_child(body)


## Saunan ovi seinässä x = wx (lehti lautaa, pieni lasi, kahva ja karmi). Kohdan "sauna" eteen.
func _saunan_ovi(wx: float, z: float) -> void:
	var sx := signf(-wx)  # huoneeseen päin
	var karmi := K.puu(Color(0.66, 0.5, 0.3), 1, 0.5)
	var lehti := K.puu(Color(0.74, 0.58, 0.36), 1, 0.55)
	_s(_box(Vector3(0.03, 1.98, 0.78), Vector3(wx + sx * 0.015, 0.99, z), lehti))
	for dz: float in [-0.43, 0.43]:
		_s(_box(Vector3(0.05, 2.06, 0.07), Vector3(wx + sx * 0.025, 1.03, z + dz), karmi))
	_s(_box(Vector3(0.05, 0.07, 0.93), Vector3(wx + sx * 0.025, 2.03, z), karmi))
	for i in 6:  # lautaosat
		_s(_box(Vector3(0.004, 1.9, 0.006), Vector3(wx + sx * 0.032, 0.97, z - 0.33 + i * 0.13), K.puu(Color(0.58, 0.42, 0.24), 1)))
	_s(_box(Vector3(0.012, 0.5, 0.26), Vector3(wx + sx * 0.035, 1.42, z), K.lasi(Color(0.55, 0.45, 0.3), 0.6)))
	_s(_box(Vector3(0.05, 0.03, 0.14), Vector3(wx + sx * 0.06, 1.02, z + 0.28), K.puu(Color(0.4, 0.24, 0.12), 0)))


## 60-luvun kerrostalon väliovi sivuseinällä (x = wx, keskikohta z): sileä maalattu viilulevy, karmi ja vuorilistat,
## painike kilpineen, saranat ja kynnys.
func _huoneen_ovi(wx: float, z: float) -> void:
	var sx := signf(-wx)  # huoneeseen päin
	var maali := K.emali(Color(0.9, 0.88, 0.81))
	var lista := K.emali(Color(0.84, 0.82, 0.75))
	_s(_box(Vector3(0.03, 2.0, 0.8), Vector3(wx + sx * 0.012, 1.02, z), maali))
	for dz: float in [-0.435, 0.435]:
		_s(_box(Vector3(0.045, 2.09, 0.07), Vector3(wx + sx * 0.0225, 1.045, z + dz), lista))
	_s(_box(Vector3(0.045, 0.07, 0.94), Vector3(wx + sx * 0.0225, 2.065, z), lista))
	_s(_box(Vector3(0.05, 0.02, 0.8), Vector3(wx + sx * 0.025, 0.01, z), K.puu(Color(0.6, 0.44, 0.27), 0)))
	_s(_box(Vector3(0.006, 0.17, 0.035), Vector3(wx + sx * 0.03, 1.02, z + 0.33), K.kromi()))
	_s(K.putki(_room, Vector3(wx + sx * 0.03, 1.05, z + 0.33), Vector3(wx + sx * 0.075, 1.05, z + 0.33), 0.009, K.kromi()))
	_s(K.putki(_room, Vector3(wx + sx * 0.075, 1.05, z + 0.335), Vector3(wx + sx * 0.075, 1.05, z + 0.21), 0.009, K.kromi()))
	for y: float in [0.3, 1.75]:
		_s(K.putki(_room, Vector3(wx + sx * 0.034, y - 0.04, z - 0.395), Vector3(wx + sx * 0.034, y + 0.04, z - 0.395), 0.008, K.kromi()))


# --- Vieraat --------------------------------------------------------------------------------------------------------

func _remove_guest(w: String) -> void:
	var ch: Variant = _guests.get(w)
	_guests.erase(w)
	if ch != null and is_instance_valid(ch):
		(ch as Node).get_parent().remove_child(ch)
		(ch as Node).queue_free()


func _place_guest(ch: Node3D, w: String) -> void:
	var gen := int(ch.get_meta("istu_gen", 0)) + 1
	ch.set_meta("istu_gen", gen)
	ch.set_meta("kamppa_paikka", w)
	ch.set_meta("istuu_valmis", false)
	ch.clear_ik()
	ch.clear_contacts()
	# Edellisen paikan ohitukset pois: nojatuolin selkäkulmat jäivät muuten sängylle tai ikkunalle siirretyn vieraan
	# selkään (taaksepäin nojaava seisoja). Looks.make ei aseta ohituksia, joten tyhjästä aloittaminen on turvallista.
	ch.clear_overrides()
	if ch.has_meta("selka_kulmat"):
		ch.remove_meta("selka_kulmat")
	ch.lapimenot = true
	Contact.reset_hats(ch)
	var body: StaticBody3D = ch.get_node_or_null("VierasRunko")
	if body != null:
		ch.remove_child(body)
		body.queue_free()
	body = StaticBody3D.new()
	body.name = "VierasRunko"
	ch.add_child(body)
	if w == "ikkuna":
		var ik: Array = _L["ikkuna"]
		ch.play("Idle", 0.0)
		ch.position = ik[0]
		ch.rotation = Vector3(0, B.yaw_to(ik[1]), 0)
		body.add_child(B.capsule_shape(0.25, 1.7))
		ch.set_meta("istuu_valmis", true)
		return
	body.add_child(B.capsule_shape(0.25, 1.1))
	var node: Node3D = _seat_nodes[w]
	# Kehon läpimenokorjaus (Lapimenot) pois tarkennuksen loppuun (_tarkenna): Sitting_Idle-animaation kädet painuvat
	# alustavassa asennossa reisiin (Santtu 5-6 cm), ja korjaus kiertäisi kyynärpäätä yli nivelrajan (NIVELRAJA
	# kiertokulma). Pose.sit:n käsien sovitus (_fit_hands) mittaa silloin myös todellisen raon eikä korjattua.
	ch.lapimenot = false
	ch.play("Sitting_Idle", 0.0)
	var d := Seat.of(node)
	if is_inside_tree() and ch.is_inside_tree():
		# Alustava istutus heti (kalusteet ja vieraat ovat samassa kehyksessä); Pose.sit tarkentaa, kun verkko paistuu.
		var front: Vector3 = node.transform.basis * (d["front"] as Vector3)
		front = Vector3(front.x, 0, front.z).normalized()
		Pose.seat(ch, front, node.transform * (d["seat"] as Vector3))
		Pose.feet_to_floor(ch, 0.0, front)
	_tarkennus.append([ch, node, w, gen, Engine.get_process_frames()])


## Odottavat istujat tarkennetaan, kun verkko on paistettavissa (4 ruutua hahmon luonnista) ja vähintään ruutu on kulunut
## sijoituksesta. Ajetaan _process:ssa eikä korutiinina: jos huone tai vieras vapautetaan kesken, mitään ei jää odottamaan.
func _tarkenna_vieraat() -> void:
	if _tarkennus.is_empty():
		return
	var lista := _tarkennus
	_tarkennus = []
	var f := Engine.get_process_frames()
	for t: Array in lista:
		var ch: Variant = t[0]
		var node: Variant = t[1]
		if not is_instance_valid(ch) or (ch as Node).is_queued_for_deletion() or int((ch as Node).get_meta("istu_gen", 0)) != int(t[3]) \
				or not is_instance_valid(node) or (node as Node).is_queued_for_deletion():
			continue  # vieras poistettu tai istutettu jo uudelleen
		if not ((ch as Node).is_inside_tree() and (node as Node).is_inside_tree()) or f < int((ch as Node).get("born_frame")) + 4 or f <= int(t[4]):
			_tarkennus.append(t)
			continue
		_tarkenna(ch, node, str(t[2]))


func _tarkenna(ch: Node3D, node: Node3D, w: String) -> void:
	var opts := {}
	if w == "sanky" and node.name.begins_with("Patja"):
		opts = {"jalat_ulos": 1.6}  # matala patja: jalat pidemmälle eteen, ettei polvi nouse leukaan
	Pose.sit(ch, node, Pose.SUORA, opts)
	if w == "nojatuoli":
		_selka_nojaan(ch, node)
	ch.lapimenot = true  # pois _place_guest:ssa
	_kadet_irti(ch)
	_kadet_korjattuina(ch)
	ch.set_meta("istuu_valmis", true)


const KASI_LIUKU := 0.02  # käden liu'utus reittä pitkin kerrallaan (m)
const KASI_EHDOKKAITA := 9  # _kasi_ehdokas: 3 liu'utusta polvea kohti, 6 asentoa reiden ulkosyrjällä
## Ehdokkaat 3-8: käsi ulospäin (m) ja eteenpäin reittä pitkin (m) perusasennosta.
const KASI_ULOS := [[0.06, 0.0], [0.09, 0.0], [0.12, 0.0], [0.06, 0.04], [0.09, 0.04], [0.12, 0.04]]


## Kädet irti vartalosta. Jos kehon läpimenokorjaus (Lapimenot) siirtää kättä tai kyynärpäätä jossain Sitting_Idle-
## animaation vaiheessa (_korjattavat), käsi kokeilee ehdokasasentoja (_kasi_ehdokas) perusasennon (Pose.sit,
## _selka_nojaan) suhteen järjestyksessä, ja kämmen lasketaan joka kerta reiden pintaan (Pose._fit_hands paistetusta
## verkosta, läpimenokorjaus pois mittauksen ajaksi). Ensimmäinen ehdokas, jossa korjattavaa ei ole, jää voimaan; jos
## mikään ei kelpaa, käsi palaa perusasentoon ja korjaus paistetaan IK:hon (_kadet_korjattuina). Kämmen jää näin
## reidelle: pelkkä paisto nostaisi kättä ilmaan. Hahmon avaruudessa kuten set_ik; kädet erikseen (eri esteet).
func _kadet_irti(ch: Node3D) -> void:
	var ik: Dictionary = ch.get("_ik")
	var base := {}
	var idx := {"_l": -1, "_r": -1}
	for lr: String in ["_l", "_r"]:
		if ik.has("arm" + lr):
			base[lr] = [(ik["arm" + lr] as Array)[3], (ik["arm" + lr] as Array)[4]]
	var sivut := _korjattavat(ch)
	for it in KASI_EHDOKKAITA:
		if sivut.is_empty():
			break
		var moved := false
		for lr: String in sivut:
			if idx[lr] + 1 >= KASI_EHDOKKAITA:
				continue
			idx[lr] += 1
			var pe := _kasi_ehdokas(ch, lr, base[lr], idx[lr])
			(ik["arm" + lr] as Array)[3] = pe[0]
			(ik["arm" + lr] as Array)[4] = pe[1]
			moved = true
		if not moved:
			break
		ch.lapimenot = false
		Pose._fit_hands(ch)
		ch.lapimenot = true
		sivut = _korjattavat(ch)
	var palautettu := []
	for lr: String in sivut:
		if idx[lr] >= 0:
			(ik["arm" + lr] as Array)[3] = base[lr][0]
			(ik["arm" + lr] as Array)[4] = base[lr][1]
			palautettu.append(lr)
	if not palautettu.is_empty():
		ch.lapimenot = false
		Pose._fit_hands(ch)
		ch.lapimenot = true
	ch.refresh_pose()
	if B.diag() and (idx["_l"] >= 0 or idx["_r"] >= 0):
		print("KAMPPA kädet irti %s: ehdokas vasen %d, oikea %d (-1 = perusasento), perusasentoon palautettu %s" % [
			ch.name, idx["_l"], idx["_r"], str(palautettu)])


## Käden ehdokasasento i perusasennon base = [kohde, napa] suhteen (hahmon avaruus): [kohde, napa].
##  0-2: käsi ja kyynärpää liukuvat reittä pitkin polvea kohti ja hieman ulos KASI_LIUKU kerrallaan (sängyllä oikea
##       käsi pois rinnan alta).
##  3-8: käsi reiden ulkosyrjälle (KASI_ULOS) ja kyynärpää ulos sivulle: nojatuolissa nojaavan kyynärvarret kulkisivat
##       keskilinjan sylistä vatsan läpi (Helena: kyynärvarsi spine_01- ja spine_02-kappaleissa 2-3 cm); ulompaa ne
##       kulkevat vatsan sivuitse reiden suuntaisesti.
func _kasi_ehdokas(ch: Node3D, lr: String, base: Array, i: int) -> Array:
	var hip: Vector3 = ch.bone_position("thigh" + lr)
	var knee: Vector3 = ch.bone_position("calf" + lr)
	var hip_o: Vector3 = ch.bone_position("thigh" + ("_r" if lr == "_l" else "_l"))
	var fwd := Vector3(knee.x - hip.x, 0, knee.z - hip.z).normalized()
	var ulos := Vector3(hip.x - hip_o.x, 0, hip.z - hip_o.z).normalized()
	var p0: Vector3 = base[0]
	var e0: Vector3 = base[1]
	if i < 3:
		var dv := (fwd + ulos * 0.4).normalized() * KASI_LIUKU * (i + 1)
		return [p0 + dv, e0 + dv]
	var sh: Vector3 = ch.bone_position("upperarm" + lr)
	var u: Array = KASI_ULOS[i - 3]
	var p := p0 + ulos * float(u[0]) + fwd * float(u[1])
	return [p, (sh + p) * 0.5 + ulos * 0.25 + Vector3.DOWN * 0.05]


## Kädet, joita kehon läpimenokorjaus siirtää (käsi tai kyynärpää yli 2 mm) jossain animaation viidestä vaiheesta.
func _korjattavat(ch: Node3D) -> Array:
	var out := []
	var ik: Dictionary = ch.get("_ik")
	var ap: AnimationPlayer = ch.get("anim")
	var t0 := 0.0
	var pituus := 0.0
	if ap != null and ap.current_animation != "":
		t0 = ap.current_animation_position
		pituus = ap.current_animation_length
	var vanha: bool = ch.get("lapimenot")
	for vaihe: float in ([0.0, 0.2, 0.4, 0.6, 0.8] if pituus > 0.0 else [0.0]):
		if pituus > 0.0:
			ap.seek(fposmod(t0 + vaihe * pituus, pituus), true)
		ch.lapimenot = false
		ch.refresh_pose()
		var ennen := {}
		for lr: String in ["_l", "_r"]:
			ennen[lr] = [ch.bone_position("hand" + lr), ch.bone_position("lowerarm" + lr)]
		ch.lapimenot = true
		ch.refresh_pose()
		for lr: String in ["_l", "_r"]:
			if lr in out or not ik.has("arm" + lr):
				continue
			var e: Array = ennen[lr]
			if ch.bone_position("hand" + lr).distance_to(e[0]) > 0.002 or ch.bone_position("lowerarm" + lr).distance_to(e[1]) > 0.002:
				out.append(lr)
	if pituus > 0.0:
		ap.seek(t0, true)
	ch.lapimenot = vanha
	ch.refresh_pose()
	return out


## Varakeino, jos _kadet_irti ei löytänyt puhdasta asentoa: kehon läpimenokorjaus (Lapimenot) paistetaan käsien
## IK:hon, ettei sama korjaus toistu joka ruudulla (käsi voi silloin jäädä reiden yläpuolelle). Korjaus ajetaan
## animaation viidessä vaiheessa, ja käden kohde ja IK:n napa (kyynärpää) otetaan korjatusta asennosta (hahmon avaruus,
## kuten set_ik); osittainen korjaus jatkuu seuraavalla kierroksella (enintään 4 kertaa vaihetta kohden). Korjaus vie
## kättä vain ulos kappaleista, joten myöhemmän vaiheen korjaus ei tuo läpimenoa aiempaan vaiheeseen.
func _kadet_korjattuina(ch: Node3D) -> void:
	var ik: Dictionary = ch.get("_ik")
	var ap: AnimationPlayer = ch.get("anim")
	var t0 := 0.0
	var pituus := 0.0
	if ap != null and ap.current_animation != "":
		t0 = ap.current_animation_position
		pituus = ap.current_animation_length
	var ennen := 0
	var vaiheet := [0.0, 0.2, 0.4, 0.6, 0.8] if pituus > 0.0 else [0.0]
	for vaihe: float in vaiheet:
		if pituus > 0.0:
			ap.seek(fposmod(t0 + vaihe * pituus, pituus), true)
		ch.refresh_pose()
		ennen = maxi(ennen, int(ch.get("lapimeno_korjaukset")))
		for i in 4:
			if int(ch.get("lapimeno_korjaukset")) == 0:
				break
			for lr: String in ["_l", "_r"]:
				if ik.has("arm" + lr):
					var c: Array = ik["arm" + lr]
					c[3] = ch.bone_position("hand" + lr)
					c[4] = ch.bone_position("lowerarm" + lr)
			ch.refresh_pose()
	if pituus > 0.0:
		ap.seek(t0, true)
	ch.refresh_pose()
	if B.diag() and ennen > 0:
		print("KAMPPA kädet korjattuina %s: läpimenokorjauksia enintään %d -> %d" % [ch.name, ennen, int(ch.get("lapimeno_korjaukset"))])


const NOJA_PAINUMA := 0.015  # pakaroiden suurin painuma rakolevyyn tai selkätyynyn alareunaan (m)


## Selkä nojatuolin selkätyynyyn. Tuolissa on rako istuintyynyn ja selkätyynyn välissä ja sen takana rakolevy
## (kalusteet.gd nojatuoli): pakarat menevät tyynyn alle, joten koko selkä nojaa tyynyyn ilman notkoa eikä selkärankaa
## tarvitse taivuttaa kaarelle. Pose.sit SUORA istuttaa ensin (pakarat istuimelle), sitten tämä. Kaikki mitataan
## paistetusta verkosta maailman avaruudessa; kulmat + = taakse samasta x-akselista kuin Contact.lean_spine.
##  1. Selkäranka taakse tyynyn kulmassa (Contact.lean_spine, kuten Pose RENTO).
##  2. Koko hahmo vaakasuunnassa taakse, kunnes alaselkä (spine_01 tyynyn kohdalla) painuu tyynyyn; pakarat eivät saa
##     painua rakolevyyn eivätkä tyynyn alareunaan yli NOJA_PAINUMA (puolitushaku, jos ne tulevat vastaan ensin).
##  3. Keski- ja yläselkä (spine_02, spine_03) alhaalta ylös tyynyyn kääntämällä nikamaa nivelrajojen sisällä.
##  4. Niska ja pää: katse yhtä vaakasuora kuin istuessa (korkeintaan 5 astetta ylös), ei tuijoteta kattoon.
##  5. Jalat ojennukseen (kuten Pose RENTO), kädet syliin ja painuvat kontaktipinnat (istuin ja selkätyyny).
func _selka_nojaan(ch: Node3D, node: Node3D) -> void:
	var d := Seat.of(node)
	if not d.has("back") or not node.has_meta("selkatyyny") or not node.has_meta("rakolevy") or DisplayServer.get_name() == "headless":
		return
	# Välivaiheissa (selkä taakse, hahmon siirto) Pose.sit:n kädet jäisivät reisille olkapäiden siirtyessä: ilman käsien
	# IK:ta asennot, joita ei koskaan piirretä, eivät väännä kyynärpäätä nivelrajoille (kehon läpimenokorjaus on pois
	# _place_guest:sta _tarkenna:n loppuun). Kädet asetetaan uudelleen lopussa (vaihe 5).
	ch.clear_ik_chain("arm_l")
	ch.clear_ik_chain("arm_r")
	var lp := Pose.limb_points
	var bp: Vector3 = node.to_global(d["back"]["p"])
	var bn: Vector3 = (node.global_transform.basis * (d["back"]["n"] as Vector3)).normalized()
	var nh := Vector3(bn.x, 0, bn.z)
	var tyyny: MeshInstance3D = node.get_meta("selkatyyny")
	var levy: MeshInstance3D = node.get_meta("rakolevy")
	var tilt := asin(clampf(bn.y, 0.0, 0.9))
	var sink: float = Elastic.sink("selka", ch.body_shape)
	var tavoite := -sink * 0.7  # selkä painuu tyynyyn
	# Pisteen syvyys laatikon sisällä (<= 0 ulkona) ja onko piste selkätyynyn jalanjäljellä (2 cm marginaali).
	var syvyys := func(mi: MeshInstance3D, p: Vector3) -> float:
		var h: Vector3 = (mi.mesh as BoxMesh).size * 0.5
		var q: Vector3 = mi.global_transform.affine_inverse() * p
		return minf(minf(h.x - absf(q.x), h.y - absf(q.y)), h.z - absf(q.z))
	var th: Vector3 = (tyyny.mesh as BoxMesh).size * 0.5
	var tinv: Transform3D = tyyny.global_transform.affine_inverse()
	var rako := func(bones: Array) -> float:
		var g := INF
		for p in Contact.world_points(ch, lp, bones):
			var q: Vector3 = tinv * p
			if absf(q.x) <= th.x + 0.02 and absf(q.y) <= th.y + 0.02:
				g = minf(g, (p - bp).dot(bn))
		return g
	var painuma := func() -> float:  # lantion ja alaselän syvin piste rakolevyssä tai tyynyn sisällä alhaalta
		var w := 0.0
		for p in Contact.world_points(ch, lp, ["pelvis", "spine_01"]):
			w = maxf(w, float(syvyys.call(levy, p)))
			if (p - bp).dot(bn) < -sink - 0.004:  # etupinnan painumaa syvemmällä: tyynyn alla, ei sen edessä
				w = maxf(w, float(syvyys.call(tyyny, p)))
		return w
	var siirra := func(dd: float) -> void:  # etäisyys tyynyn tasoon pienenee dd (vaakasiirto -nh)
		ch.position += (ch.get_parent() as Node3D).global_transform.basis.inverse() * (-nh * dd / nh.length_squared())
		ch.refresh_pose()
	# Katseen nousukulma (rad, + = ylös): pään luun lepoasennon eteenpäin (-Z) osoittava suunta nykyasennossa.
	var sk: Skeleton3D = ch.skeleton
	var hi := sk.find_bone("Head")
	var to_ch: Basis = (ch.model.transform * sk.transform).basis.orthonormalized()
	var katse := func() -> float:
		ch.refresh_pose()
		var g := sk.get_bone_global_pose(hi).basis.orthonormalized()
		var r := sk.get_bone_global_rest(hi).basis.orthonormalized()
		var f: Vector3 = to_ch * (g * (r.inverse() * (to_ch.inverse() * Vector3.FORWARD)))
		return asin(clampf(f.normalized().y, -1.0, 1.0))
	var k0: float = katse.call() if hi >= 0 else 0.0
	# 1. Selkäranka tyynyn kulmaan
	var ang := {"pelvis": tilt * 0.2, "spine_01": tilt * 0.25, "spine_02": tilt * 0.3, "spine_03": tilt * 0.25, "neck_01": 0.0, "Head": 0.0}
	for b: String in ang:
		ch.set_override(b, Vector3.RIGHT, ang[b])
	ch.refresh_pose()
	# 2. Hahmo taakse, kunnes alaselkä on tyynyssä (pakarat raossa)
	var g0: float = rako.call(["spine_01"])
	var siirto := 0.0
	if g0 < INF:
		var want := g0 - tavoite
		siirra.call(want)
		siirto = want
		if want > 0.0 and float(painuma.call()) > NOJA_PAINUMA:
			var a := 0.0
			var b := want
			for j in 9:
				var m := (a + b) * 0.5
				siirra.call(m - siirto)
				siirto = m
				if float(painuma.call()) > NOJA_PAINUMA:
					b = m
				else:
					a = m
			siirra.call(a - siirto)
			siirto = a
	var g1: float = rako.call(["spine_01"])
	var pw: float = painuma.call()
	# 3. Keski- ja yläselkä tyynyyn alhaalta ylös (nivelet.gd: ojennus spine_02 24, spine_03 17 astetta)
	var raja := {"spine_02": [-0.2, 0.38], "spine_03": [-0.2, 0.26]}
	for rd in 24:
		var fixed := false
		for bone: String in ["spine_02", "spine_03"]:
			var g: float = rako.call([bone])
			if g == INF or absf(g - tavoite) <= 0.003:
				continue
			var r: Array = raja[bone]
			var na := clampf(float(ang[bone]) + atan2(g - tavoite, 0.12) * 0.7, r[0], r[1])
			if absf(na - float(ang[bone])) < 0.0005:
				continue  # nivelraja vastassa: seuraava nikama
			ang[bone] = na
			ch.set_override(bone, Vector3.RIGHT, na)
			ch.refresh_pose()
			fixed = true
			break
		if not fixed:
			break
	var g2: float = rako.call(["spine_02"])
	var g3: float = rako.call(["spine_03"])
	# 4. Katse vaakaan niskasta ja päästä
	var k1 := k0
	if hi >= 0:
		var kt := minf(k0, 0.09)
		for j in 10:
			k1 = katse.call()
			if absf(k1 - kt) < 0.015:
				break
			ang["neck_01"] = clampf(float(ang["neck_01"]) - (k1 - kt) * 0.4, -0.5, 0.4)
			ang["Head"] = clampf(float(ang["Head"]) - (k1 - kt) * 0.6, -0.5, 0.5)
			ch.set_override("neck_01", Vector3.RIGHT, ang["neck_01"])
			ch.set_override("Head", Vector3.RIGHT, ang["Head"])
	ch.set_meta("selka_kulmat", ang)
	# 5. Pakarat istuimelle, jalat ojennukseen, kädet syliin ja painuvat pinnat
	var front: Vector3 = node.global_transform.basis * (d["front"] as Vector3)
	front = Vector3(front.x, 0, front.z).normalized()
	var seat_g: Vector3 = node.to_global(d["seat"])
	var prof := Contact.profile(ch, lp)
	Contact.settle_seat(ch, node, seat_g.y, lp)
	_jalat_ojaan(ch, node, prof, front, seat_g)
	Pose.hands_on_thighs(ch, ch.get_parent() as Node3D, true)
	var kasi := Contact.clear_arms(ch, prof)
	Pose._fit_hands(ch)
	ch.set_contacts(Contact.contacts(node, seat_g.y))
	ch.refresh_pose()
	if B.diag():
		var prof_txt := []
		var pts := Contact.world_points(ch, lp, ["pelvis", "spine_01", "spine_02", "spine_03"])
		for k in 9:
			var y0 := seat_g.y + k * 0.06
			var m := INF
			for p in pts:
				if p.y >= y0 and p.y < y0 + 0.06:
					m = minf(m, (p - bp).dot(bn))
			prof_txt.append("%.2f:%s" % [y0 - seat_g.y, ("%.3f" % m) if m < INF else "-"])
		print("KAMPPA selkä nojaan %s: alaselän rako %.3f -> %.3f (siirto %.3f), pakaroiden painuma %.3f, keskiselkä %.3f, yläselkä %.3f, katse %.2f -> %.2f rad, käsivarsi %.3f, kulmat %s, selän profiili (korkeus istuimesta: rako) %s" % [
			node.name, g0, g1, siirto, pw, g2, g3, k0, k1, kasi, str(ang), " ".join(prof_txt)])


## Jalat ojennukseen kuten Pose RENTO (_place_legs): jalkaterä lonkan eteen 0,88 jalan mitasta, korkeus ja pohjan
## asento Contact.place_foot.
func _jalat_ojaan(ch: Node3D, node: Node3D, prof: Dictionary, front: Vector3, seat_g: Vector3) -> void:
	ch.refresh_pose()
	var solids := Contact.world_solids(node)
	for lr: String in ["_l", "_r"]:
		var hip: Vector3 = ch.to_global(ch.bone_position("thigh" + lr))
		var l1: float = ch.bone_position("thigh" + lr).distance_to(ch.bone_position("calf" + lr))
		var l2: float = ch.bone_position("calf" + lr).distance_to(ch.bone_position("foot" + lr))
		var gx := hip.x + front.x * 0.4
		var gz := hip.z + front.z * 0.4
		var guess := maxf(Contact.support_y(solids, gx, gz, seat_g.y - 0.1), Contact.ground_y(node, gx, gz, seat_g.y - 0.1))
		if guess == -INF:
			guess = seat_g.y - 0.45
		var dy := hip.y - (guess + float((prof.foot[lr] as Dictionary).sole))
		var reach := (l1 + l2) * 0.88
		var fwd := sqrt(maxf(reach * reach - dy * dy, 0.0025))
		Contact.place_foot(ch, node, prof, lr, Vector3(hip.x, 0, hip.z) + front * fwd, front, seat_g.y - 0.1, 0.0, 0.25)
	ch.refresh_pose()


func _replace_guests() -> void:
	var e := _eff()
	for w: String in _guests.keys():
		var ch: Node3D = _guests[w]
		if not is_instance_valid(ch):
			_guests.erase(w)
			continue
		var nw := w
		if w == "nojatuoli" and not e["nojatuoli"]:
			nw = "sanky" if not _guests.has("sanky") else "ikkuna"
			if _guests.has(nw):
				_remove_guest(w)
				continue
			_guests.erase(w)
			_guests[nw] = ch
		_place_guest(ch, nw)


# --- Puhelin --------------------------------------------------------------------------------------------------------

func _update_ring(delta: float) -> void:
	if not _ringing or _handset == null or not is_instance_valid(_handset):
		return
	_ring_t += delta
	var cyc := int(_ring_t / RING_CYCLE)
	if cyc != _ring_cycle:
		_ring_cycle = cyc
		if _ring_player != null and is_instance_valid(_ring_player) and _ring_player.is_inside_tree():
			_ring_player.play()
	var c := fmod(_ring_t, RING_CYCLE)
	var xf := _handset_rest
	if c < RING_ON:
		# Sarjakuvamainen hypähtely 1-3 cm haarukasta ja keikkuminen: näkyy yläkameran etäisyydeltä.
		xf.origin.y += 0.01 + 0.018 * absf(sin(_ring_t * TAU * 6.5))
		xf = xf * Transform3D(Basis(Vector3(1, 0, 0), sin(_ring_t * TAU * 9.0) * 0.12) * Basis(Vector3(0, 0, 1), sin(_ring_t * TAU * 7.0) * 0.09), Vector3.ZERO)
	_handset.transform = xf
	if _ring_bubble != null and is_instance_valid(_ring_bubble):
		_ring_bubble.text = SOITTO_KUPLA if c < RING_ON + 0.3 else ""
