extends Node3D
## Pelaajan oma kämppä (luku 6, docs/tarinarunko.md). Kolme vaihtoehtoa (variant):
##  - "kiertotie": Kiertotie 3, 70-luvun omakotitalon päädyn yksiö ja keittokomero: vaalea ympyrätapetti,
##    lamelliparketti, tummanpunainen ikkunankarmi verhoineen, patteri ja oranssiruskeat keittiökaapit. Siisti, kodikas.
##  - "gasthaus": huone Gasthaus Vaalassa (Vaalantie 16): vanha kukkatapetti ja maalattu paneeli, maalatut lattialaudat,
##    pesuallas peileineen, kapea ikkuna pitsiverhoin ja naulakko. Sänky, pieni pöytä ja tuoli kuuluvat huoneeseen
##    (aina, set_kalusteet ei vaikuta niihin); jääkaappi ja nojatuoli ovat omia. Vähän nuhjuinen mutta siisti.
##  - "asema": Vaalan aseman yläkerran ullakkokämppä: vinot katot molemmin puolin, vanhat lautaseinät, paljas
##    hehkulamppu, pieni päätyikkuna, pölyiset lattialaudat ja mopopoikien kätkö (laatikot ja urheilukassi). Synkkä.
## Kalusteet (set_kalusteet): sänky (muuten patja lattialla), pöytä ja kaksi tuolia, 80-luvun jääkaappi ja Santun mummon
## nojatuoli. Lankapuhelin on aina (pöydällä, jos pöytä on, muuten puhelinpöydällä tai jakkaralla), samoin
## muuttolaatikot ja juliste tai pari. Kalusteiden rakentajat ovat tiedostossa kalusteet.gd.
## Yläkamera ja kävely kuten muissa sisätiloissa (player_walker.gd). Paikallinen +Z = matala etuseinä ja ovi (kameran
## puoli), -Z = takaseinä ja ikkuna. Kalusteen etupuoli on sen paikallinen +Z; huoneessa suunta annetaan etuvektorina.

signal exited
signal acted(kind: String)  # "sanky", "puhelin", "nojatuoli", "jaakaappi", "laatikot"

const B := preload("res://scripts/build.gd")
const Walker := preload("res://scripts/player_walker.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Seat := preload("res://scripts/seat.gd")
const K := preload("res://scripts/kalusteet.gd")

const VARIANTS := ["kiertotie", "gasthaus", "asema"]
const KALUSTEET := ["sanky", "poyta", "jaakaappi", "nojatuoli"]
const T := 0.14  # seinän paksuus (seinät ovat huoneen rajan ulkopuolella)
const ETU_H := 0.55  # matala etuseinä: yläkamera näkee yli
const SPOT_R := 1.4  # kohdan valintasäde
## enter ja block_interact estävät myös näin monta ruutua: huoneen rakennus ja varjostimien käännös voivat venyttää
## ensimmäiset ruudut yli 0,3 s:n, jolloin pelkkä aikaraja päästäisi saman painalluksen läpi.
const ESTO_RUUDUT := 8
const RING_CYCLE := 3.5  # soittojakso (s): soi RING_ON, sitten tauko
const RING_ON := 1.1
const HINTS := {
	"ovi": "[E] Ulos",
	"sanky": "[E] Nuku (päivä vaihtuu)",
	"puhelin": "[E] Puhelin",
	"nojatuoli": "[E] Istu nojatuoliin",
	"jaakaappi": "[E] Jääkaappi",
	"laatikot": "[E] Mopopoikien laatikot",
}
const HINT_SOI := "[E] Vastaa puhelimeen"
const SEINA_RYHMA := "kamppa_seina"  # seinät, vinokatot ja katto (välianimaation kamera voi piilottaa ne)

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

static var _soitto_stream: AudioStreamWAV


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
	walker.activate()


func leave() -> void:
	active = false
	hint = ""
	spot = ""
	if walker != null:
		walker.controls_enabled = false


func block_interact(t := 0.4) -> void:
	_enter_frame = Engine.get_process_frames()
	_block_until = Time.get_ticks_msec() + int(t * 1000.0)


## Puhelin soi: kuuloke hytkyy haarukassa, soittoääni toistuu RING_CYCLE välein ja kohdan vihje on "Vastaa".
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
	if not active or busy or walker == null or not walker.controls_enabled:
		hint = ""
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
	match variant:
		"gasthaus":
			_build_gasthaus()
		"asema":
			_build_asema()
		_:
			_build_kiertotie()
	walker.bounds = [_L["bounds"]]
	_rebuild_furniture()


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
	_ring_player.stream = _soitto()
	_ring_player.bus = "SFX"
	_ring_player.unit_size = 6.0
	_ring_player.max_distance = 40.0
	_ring_player.position = Vector3(0, 0.1, 0)
	ph.add_child(_ring_player)
	if e["jaakaappi"]:
		var jk: Array = _L["jaakaappi"]
		var f := K.jaakaappi()
		_aseta(f, jk[0], jk[1])
		osat["jaakaappi"] = f
	if e["nojatuoli"]:
		var nt: Array = _L["nojatuoli"]
		var a := K.nojatuoli()
		_aseta(a, nt[0], nt[1])
		osat["nojatuoli"] = a
		_seat_nodes["nojatuoli"] = a
	_ring_cycle = -1
	_rebuild_spots()
	_replace_guests()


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
		_box(Vector3(0.06, ETU_H + 0.05, T + 0.03), Vector3(ovi_x + sx * (ovi_w / 2.0 + 0.03), (ETU_H + 0.05) / 2.0, z), pieli)
	var kyltti := B.sign_plate(_room, "ULOS", Color(0.16, 0.32, 0.2), Color(0.96, 0.96, 0.9), 0.2, 40)
	kyltti.position = Vector3(ovi_x, 0.85, hz - 0.04)
	kyltti.rotation.x = -0.6


func _jalkalistat(hx: float, hz: float, c: Color, ovi_x: float, ovi_w: float) -> void:
	_box(Vector3(2.0 * hx, 0.07, 0.014), Vector3(0, 0.035, -hz + 0.007), K.puu(c, 0))
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.014, 0.07, 2.0 * hz), Vector3(sx * (hx - 0.007), 0.035, 0), K.puu(c, 2))
	var a := ovi_x - ovi_w / 2.0 - 0.06
	var b := ovi_x + ovi_w / 2.0 + 0.06
	_box(Vector3(a + hx, 0.07, 0.014), Vector3((a - hx) / 2.0, 0.035, hz - 0.007), K.puu(c, 0))
	_box(Vector3(hx - b, 0.07, 0.014), Vector3((b + hx) / 2.0, 0.035, hz - 0.007), K.puu(c, 0))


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
	_box(Vector3(w, k, T), Vector3(cx, y1 - k / 2.0, zc), km)
	_box(Vector3(w, k, T), Vector3(cx, y0 + k / 2.0, zc), km)
	_box(Vector3(k, hgt, T), Vector3(x0 + k / 2.0, cy, zc), km)
	_box(Vector3(k, hgt, T), Vector3(x1 - k / 2.0, cy, zc), km)
	for i in range(1, nx):
		_box(Vector3(0.05, hgt - 2.0 * k, 0.07), Vector3(x0 + w * i / nx, cy, zc + 0.02), km)
	for j in range(1, ny):
		_box(Vector3(w - 2.0 * k, 0.03, 0.05), Vector3(cx, y0 + hgt * j / ny, zc + 0.02), km)
	var lasi := K.lasi(Color(0.62, 0.62, 0.55), 0.55) if likainen else K.lasi(Color(0.78, 0.86, 0.95), 0.25)
	_box(Vector3(w - 2.0 * k, hgt - 2.0 * k, 0.006), Vector3(cx, cy, zc), lasi)
	_box(Vector3(w + 0.12, 0.025, 0.2), Vector3(cx, y0 - 0.0125, zw + 0.05), K.puu(Color(0.82, 0.78, 0.68) if not likainen else Color(0.5, 0.42, 0.32), 0))
	var zt := zw - T - 0.06
	_box(Vector3(w + 0.3, hgt + 0.3, 0.01), Vector3(cx, cy, zt), B.unshaded(Color(0.7, 0.81, 0.92)))
	_box(Vector3(w + 0.3, hgt * 0.32, 0.01), Vector3(cx, y0 + hgt * 0.16 - 0.15, zt + 0.012), B.unshaded(Color(0.17, 0.27, 0.18)))


## Verho: laskokset pystykaistaleina vuorotellen edessä ja takana.
func _verho(x0: float, x1: float, y_top: float, y_bot: float, z: float, mat: Material, laskoksia := 6) -> void:
	var w := (x1 - x0) / laskoksia
	for i in laskoksia:
		var x := x0 + w * (i + 0.5)
		var dz := 0.016 if i % 2 == 0 else -0.016
		var rot := 28.0 if i % 2 == 0 else -28.0
		_box(Vector3(w * 1.16, y_top - y_bot, 0.012), Vector3(x, (y_top + y_bot) / 2.0, z + dz), mat, Vector3(0, rot, 0))


func _laatikot(lista: Array) -> void:  # [[koko, paikka, kierto astetta], ...]
	var i := _room_osat.keys().filter(func(k: String) -> bool: return k.begins_with("muuttolaatikko")).size()
	for b: Array in lista:
		var lb := K.muuttolaatikko(b[0])
		lb.position = b[1]
		lb.rotation_degrees.y = b[2]
		_room.add_child(lb)
		_room_osat["muuttolaatikko%d" % i] = lb
		i += 1


func _tolkki(pos: Vector3, tila: int, yaw: float, c := Color(0.72, 0.74, 0.77), nauha := Color(0.15, 0.3, 0.7)) -> void:
	var t := K.tolkki(c, nauha, tila)
	t.position = pos
	t.rotation_degrees.y = yaw
	_room.add_child(t)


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
	_box(Vector3(1.7, 0.62, 0.32), Vector3(x0 + 0.85, 1.83, zb + 0.16), runko, Vector3.ZERO, kn)
	for i in 4:
		var ux := x0 + 0.2125 + i * 0.425
		_box(Vector3(0.418, 0.6, 0.02), Vector3(ux, 1.83, zb + 0.33), oranssi, Vector3.ZERO, kn)
		_box(Vector3(0.014, 0.1, 0.02), Vector3(ux + (0.17 if i % 2 == 0 else -0.17), 1.6, zb + 0.348), kahva, Vector3.ZERO, kn)
	_box(Vector3(0.6, 0.1, 0.36), Vector3(lx, 1.47, zb + 0.18), K.emali(Color(0.5, 0.32, 0.17)), Vector3.ZERO, kn)
	_box(Vector3(0.5, 0.008, 0.2), Vector3(lx, 1.418, zb + 0.22), B.mat(Color(0.3, 0.3, 0.3)), Vector3.ZERO, kn)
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
	_sivuseinat(hx, hz, h, tap)
	_etuseina(hx, hz, ovi_x, 0.95, tap)
	_jalkalistat(hx, hz, Color(0.4, 0.25, 0.13), ovi_x, 0.95)
	_ikkuna(win, -hz, Color(0.34, 0.07, 0.05), 2, 1)
	var verho := K.kangas(Color(0.86, 0.5, 0.16), 4, Color(0.95, 0.78, 0.45), Color(0.55, 0.28, 0.12), 0.16)
	_verho(-1.42, -0.98, 2.16, 0.78, -hz + 0.08, verho)
	_verho(0.08, 0.52, 2.16, 0.78, -hz + 0.08, verho)
	K.putki(_room, Vector3(-1.5, 2.2, -hz + 0.08), Vector3(0.6, 2.2, -hz + 0.08), 0.012, K.puu(Color(0.4, 0.25, 0.12), 0))
	_aseta(K.patteri(0.9), Vector3(-0.35, 0, -hz), Vector3(0, 0, 1), _room)
	_aseta(K.kasvi(), Vector3(-0.62, 0.85, -hz + 0.06), Vector3(0, 0, 1), _room)
	_keittio(0.62, -hz)
	# Jääkaapin paikka: pistorasia ja vaaleampi jälki linoleumissa (näkyvät, kun jääkaappia ei vielä ole)
	_box(Vector3(0.08, 0.08, 0.02), Vector3(2.82, 0.32, -hz + 0.01), K.emali(Color(0.95, 0.95, 0.92)))
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.012, 0.012, 0.004), Vector3(2.82 + sx * 0.012, 0.32, -hz + 0.021), B.mat(Color(0.1, 0.1, 0.1)))
	_box(Vector3(0.54, 0.002, 0.56), Vector3(2.66, 0.005, -hz + 0.3), B.mat(Color(0.5, 0.36, 0.24)))
	var lamppu := K.kattolamppu(0)
	_aseta(lamppu, Vector3(-0.5, h, 0.5), Vector3(0, 0, 1), _room)  # yläkamerasta lamppu näkyy n. 1 m taaempana
	_valo(Vector3(-0.5, h + float(lamppu.get_meta("valo_y")) - 0.05, 0.5), Color(1.0, 0.86, 0.66), 0.9, 8.0, true)
	_valo(Vector3(1.6, 2.1, -1.4), Color(1.0, 0.92, 0.8), 0.3, 5.0, false)
	var j1 := K.juliste("ROUTASIELU", Color(0.14, 0.1, 0.16), Color(0.98, 0.86, 0.3), 0, Vector2(0.5, 0.7))
	_aseta(j1, Vector3(-2.42, 1.5, -hz + 0.001), Vector3(0, 0, 1), _room)
	_room_osat["juliste0"] = j1
	var j2 := K.juliste("LEIJONAT 95", Color(0.96, 0.96, 0.94), Color(0.1, 0.22, 0.6), 1, Vector2(0.42, 0.56),
		Color(0.96, 0.96, 0.94), Color(0.1, 0.25, 0.62))
	_aseta(j2, Vector3(-1.7, 1.6, -hz + 0.001), Vector3(0, 0, 1), _room)
	_room_osat["juliste1"] = j2
	_aseta(K.rasymatto(Vector2(1.5, 0.7)), Vector3(-1.94, 0, -0.75), Vector3(0, 0, 1), _room)
	_box(Vector3(0.8, 0.012, 0.5), Vector3(ovi_x, 0.006, hz - 0.32), K.kangas(Color(0.42, 0.3, 0.18), 0, Color(0.6, 0.48, 0.3), Color(0.25, 0.17, 0.1)))
	var naul := K.naulakko(3, Color(0.24, 0.3, 0.2))
	_aseta(naul, Vector3(hx, 1.62, 1.35), Vector3(-1, 0, 0), _room)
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
	_L["spot_puhelin_poyta"] = Vector3(1.05, 0, 0.35)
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
	_sivuseinat(hx, hz, h, tap)
	_etuseina(hx, hz, ovi_x, 0.9, tap)
	_jalkalistat(hx, hz, Color(0.42, 0.28, 0.17), ovi_x, 0.9)
	var lista := K.puu(Color(0.45, 0.3, 0.18), 0)
	var x0: float = win[0]
	var x1: float = win[1]
	_box(Vector3(x0 + hx, 0.035, 0.022), Vector3((-hx + x0) / 2.0, 0.95, -hz + 0.011), lista)
	_box(Vector3(hx - x1, 0.035, 0.022), Vector3((x1 + hx) / 2.0, 0.95, -hz + 0.011), lista)
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.022, 0.035, 2.0 * hz), Vector3(sx * (hx - 0.011), 0.95, 0), K.puu(Color(0.45, 0.3, 0.18), 2))
	_ikkuna(win, -hz, Color(0.95, 0.95, 0.93), 2, 3)
	var pm := K.pitsi(Color(0.97, 0.96, 0.92), 0.05)
	_verho(-0.32, -0.04, 2.26, 0.86, -hz + 0.07, pm, 4)
	_verho(0.54, 0.82, 2.26, 0.86, -hz + 0.07, pm, 4)
	_box(Vector3(1.2, 0.2, 0.01), Vector3(0.25, 2.2, -hz + 0.09), pm)
	K.putki(_room, Vector3(-0.42, 2.31, -hz + 0.075), Vector3(0.92, 2.31, -hz + 0.075), 0.008, K.kromi())
	_aseta(K.patteri(0.65, true), Vector3(0.25, 0, -hz), Vector3(0, 0, 1), _room)
	_aseta(K.kasvi(true), Vector3(0.45, 0.82, -hz + 0.06), Vector3(0, 0, 1), _room)
	var pa := K.pesuallas()
	_aseta(pa, Vector3(hx, 0, -0.05), Vector3(-1, 0, 0), _room)
	_room_osat["pesuallas"] = pa
	var pb := StaticBody3D.new()  # kävelijä ei kulje altaan läpi
	pb.position = Vector3(hx - 0.22, 0.55, -0.05)
	pb.add_child(B.box_shape(Vector3(0.44, 1.1, 0.52)))
	_room.add_child(pb)
	var naul := K.naulakko(4, Color(0.3, 0.3, 0.33))
	_aseta(naul, Vector3(hx, 1.7, 1.15), Vector3(-1, 0, 0), _room)
	_room_osat["naulakko"] = naul
	var taulu := K.juliste("", Color(0.95, 0.93, 0.86), Color.BLACK, 3, Vector2(0.46, 0.36))
	_aseta(taulu, Vector3(-0.95, 1.62, -hz + 0.001), Vector3(0, 0, 1), _room)
	_room_osat["juliste0"] = taulu
	var j2 := K.juliste("LEIJONAT 95", Color(0.96, 0.96, 0.94), Color(0.1, 0.22, 0.6), 1, Vector2(0.36, 0.48),
		Color(0.96, 0.96, 0.94), Color(0.1, 0.25, 0.62))
	_aseta(j2, Vector3(1.2, 1.55, -hz + 0.001), Vector3(0, 0, 1), _room)
	_room_osat["juliste1"] = j2
	var lamppu := K.kattolamppu(1)
	_aseta(lamppu, Vector3(-0.2, h, 0.55), Vector3(0, 0, 1), _room)
	_valo(Vector3(-0.2, h + float(lamppu.get_meta("valo_y")) - 0.05, 0.55), Color(1.0, 0.84, 0.62), 0.85, 7.0, true)
	_valo(Vector3(1.4, 2.0, 0.6), Color(1.0, 0.9, 0.78), 0.25, 5.0, false)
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
	_lattia(hx, hz, K.lattia(3, Color(0.4, 0.34, 0.26), Color(0.48, 0.4, 0.31), 0.2))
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
	var lamppu := K.kattolamppu(2)
	_aseta(lamppu, Vector3(0.0, katto, -0.3), Vector3(0, 0, 1), _room)
	_valo(Vector3(0.0, katto + float(lamppu.get_meta("valo_y")) - 0.06, -0.3), Color(1.0, 0.8, 0.52), 1.0, 7.0, true)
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
	_tolkki(Vector3(-2.2, 0, -2.3), 0, 0.0, Color(0.85, 0.7, 0.25), Color(0.6, 0.12, 0.1))
	_tolkki(Vector3(2.15, 0.85, -2.2), 0, 0.0)
	_tolkki(Vector3(1.8, 0, -1.25), 2, 70.0, Color(0.85, 0.7, 0.25), Color(0.6, 0.12, 0.1))
	_tolkki(Vector3(0.12, 1.35, -hz + 0.05), 0, 0.0)
	var j1 := K.juliste("MOPOKERHO", Color(0.95, 0.82, 0.2), Color(0.1, 0.08, 0.08), 2, Vector2(0.45, 0.6),
		Color(0.95, 0.82, 0.2), Color(0.1, 0.08, 0.08))
	_aseta(j1, Vector3(-1.1, 1.35, -hz + 0.001), Vector3(0, 0, 1), _room)
	_room_osat["juliste0"] = j1
	var j2 := K.juliste("LEIJONAT 95", Color(0.9, 0.9, 0.86), Color(0.1, 0.22, 0.6), 1, Vector2(0.38, 0.5),
		Color(0.9, 0.9, 0.86), Color(0.1, 0.25, 0.62))
	_aseta(j2, Vector3(1.62, 1.25, -hz + 0.001), Vector3(0, 0, 1), _room)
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
	_L["spot_puhelin_poyta"] = Vector3(0.0, 0, 0.7)
	_L["puhelin_teline"] = [Vector3(-1.6, 0, -2.2), Vector3(0, 0, 1), "jakkara"]
	_L["spot_puhelin_teline"] = Vector3(-1.05, 0, -1.9)
	_L["nojatuoli"] = [Vector3(-1.75, 0, 1.45), Vector3(0.8, 0, -0.6).normalized()]
	_L["jaakaappi"] = [Vector3(0.85, 0, -hz + 0.3), Vector3(0, 0, 1)]
	_L["ikkuna"] = [Vector3(-0.5, 0, -2.15), Vector3(0.25, 0, 1).normalized()]
	_L["spot_laatikot"] = Vector3(1.45, 0, -0.75)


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
	ch.play("Sitting_Idle", 0.0)
	var d := Seat.of(node)
	if is_inside_tree() and ch.is_inside_tree():
		# Alustava istutus heti (kalusteet ja vieraat ovat samassa kehyksessä); Pose.sit tarkentaa, kun verkko paistuu.
		var front: Vector3 = node.transform.basis * (d["front"] as Vector3)
		front = Vector3(front.x, 0, front.z).normalized()
		Pose.seat(ch, front, node.transform * (d["seat"] as Vector3))
		Pose.feet_to_floor(ch, 0.0, front)
	_refine_guest(ch, node, w, gen)


func _refine_guest(ch: Node3D, node: Node3D, w: String, gen: int) -> void:
	if not is_inside_tree():
		await tree_entered
	while true:
		if not is_inside_tree():
			return
		await get_tree().process_frame
		if not is_instance_valid(ch) or int(ch.get_meta("istu_gen", 0)) != gen or not is_instance_valid(node):
			return
		if ch.is_inside_tree() and node.is_inside_tree() and Engine.get_process_frames() >= int(ch.get("born_frame")) + 4:
			break
	var style := Pose.RENTO if w == "nojatuoli" else Pose.SUORA
	var opts := {}
	if w == "sanky" and node.name.begins_with("Patja"):
		opts = {"jalat_ulos": 1.6}  # matala patja: jalat pidemmälle eteen, ettei polvi nouse leukaan
	Pose.sit(ch, node, style, opts)
	if w == "nojatuoli":
		_selka_nojaan(ch, node)
	ch.set_meta("istuu_valmis", true)


## Selkä selkätyynyyn. Pose.sit (Contact.fit_back) sovittaa selän alhaalta ylös, mutta alaselkä ei yllä tasaiseen
## tyynyyn (pakarat ulottuvat taaemmas), jolloin sovitus jää alaselkään ja keski- ja yläselkä jäävät n. 12 cm irti.
## Kallistetaan rintarankaa (spine_02, spine_03; alaselkä ja lantio pysyvät paikallaan) lisää taaksepäin samasta
## x-akselista kuin Contact.lean_spine (+ = taakse), kunnes keski- ja yläselän takapinta on tyynyn pinnassa (rako
## 0...1,2 cm, mitattu paistetusta verkosta). Lisäkallistus enintään 0,55 rad (nivelet.gd: ojennus spine_02 24,
## spine_03 17 astetta), eikä alaselkä saa painua tyynyyn yli 1 cm. Lopuksi niska ja pää taipuvat eteen niin, että
## katse on yhtä vaakasuora kuin ennen lisäkallistusta (korkeintaan 5 astetta ylös), eikä mies tuijota kattoon.
func _selka_nojaan(ch: Node3D, node: Node3D) -> void:
	var d := Seat.of(node)
	if not d.has("back") or DisplayServer.get_name() == "headless":
		return
	var bp: Vector3 = to_local(node.to_global(d["back"]["p"]))
	var bn: Vector3 = (global_transform.basis.inverse() * (node.global_transform.basis * (d["back"]["n"] as Vector3))).normalized()
	var ang: Dictionary = (ch.get_meta("selka_kulmat") as Dictionary).duplicate() if ch.has_meta("selka_kulmat") else {}
	var rako := func(bones: Array) -> float:
		var g := INF
		for q in Pose.limb_points(ch, self, bones):
			g = minf(g, (q - bp).dot(bn))
		return g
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
	var osuus := {"spine_02": 0.6, "spine_03": 0.4}
	var lisa := 0.0
	var gu := INF
	var gl := INF
	for i in 12:
		ch.refresh_pose()
		gu = rako.call(["spine_02", "spine_03"])
		gl = rako.call(["spine_01"])
		if gu == INF or gu < 0.012 or gl < -0.01 or lisa >= 0.55:
			break
		var da := minf(clampf(atan2(gu - 0.004, 0.3), 0.0, 0.12), 0.55 - lisa)
		lisa += da
		for b: String in osuus:
			ang[b] = float(ang.get(b, 0.0)) + da * float(osuus[b])
			ch.set_override(b, Vector3.RIGHT, ang[b])
	var k1 := k0
	if hi >= 0 and lisa > 0.0:
		var tavoite := minf(k0, 0.09)
		for j in 8:
			k1 = katse.call()
			if absf(k1 - tavoite) < 0.015:
				break
			ang["neck_01"] = float(ang.get("neck_01", 0.0)) - (k1 - tavoite) * 0.4
			ang["Head"] = float(ang.get("Head", 0.0)) - (k1 - tavoite) * 0.6
			ch.set_override("neck_01", Vector3.RIGHT, ang["neck_01"])
			ch.set_override("Head", Vector3.RIGHT, ang["Head"])
	ch.set_meta("selka_kulmat", ang)
	ch.refresh_pose()
	if B.diag():
		print("KAMPPA selkä nojaan %s: lisäkallistus %.2f rad, keski- ja yläselän rako %.3f, alaselkä %.3f, katse %.2f -> %.2f rad, kulmat %s" % [
			node.name, lisa, gu, gl, k0, k1, str(ang)])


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
		xf.origin.y += 0.003 + 0.005 * absf(sin(_ring_t * TAU * 11.0))
		xf = xf * Transform3D(Basis(Vector3(1, 0, 0), sin(_ring_t * TAU * 13.0) * 0.08) * Basis(Vector3(0, 0, 1), sin(_ring_t * TAU * 9.0) * 0.05), Vector3.ZERO)
	_handset.transform = xf


## Sähkömekaanisen puhelinkellon soitto (kaksi kelloa, vasara 24 iskua sekunnissa, 1 s), syntetisoitu kerran.
static func _soitto() -> AudioStreamWAV:
	if _soitto_stream != null:
		return _soitto_stream
	var rate := 22050
	var dur := 1.2
	var n := int(dur * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	var iskut := 24.0
	var viimeinen := int(1.0 * iskut) - 1
	for i in n:
		var t := float(i) / rate
		var v := 0.0
		var k1 := mini(int(t * iskut), viimeinen)
		for k in range(maxi(k1 - 3, 0), k1 + 1):
			var dt := t - float(k) / iskut
			if dt < 0.0:
				continue
			var f := 1480.0 if k % 2 == 0 else 1760.0
			v += exp(-dt * 18.0) * (sin(TAU * f * dt) * 0.55 + sin(TAU * f * 2.71 * dt) * 0.25 * exp(-dt * 30.0) + sin(TAU * f * 0.5 * dt) * 0.12)
		v *= 0.32 * clampf((dur - t) / 0.05, 0.0, 1.0)
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	_soitto_stream = wav
	return wav
