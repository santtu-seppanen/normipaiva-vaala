extends "res://scripts/rikos/osa.gd"
## Getaway-video (#77): pelaaja kuvaa itse getaway-videon mopon ohjaustankoon teipatulla videokameralla, Kajaanissa ja
## Vaalassa omat reitit.
## 1. Välineet: Kajaanin Kauppatorin torikojusta (Video-Kainuun Kimmo, keksitty) käytetty VHS-C-kamera ja peltiteline,
##    torin kirpputoripöydästä (Aili, keksitty) valeasu: pilottilasit ja tekoviikset. Vaalassa K-marketin pihalla
##    Reiska (keksitty) tekee telineen peltilevystä ja lainaa isänsä pilottilasit. Kameraa Vaalasta ei saa.
## 2. Asennus: jalan oman mopon vieressä "Asenna videokamera mopoon" (kamera ja teline repussa): kamera näkyy mopossa
##    (mopo.gd set_kamera) kummassakin kaupungissa.
## 3. Kuvaus: mopolla lähtöpaikalle (Kajaani: Kauppatori; Vaala: K-marketin kohdalta Vaalantietä), E aloittaa. Valeasu
##    päälle, jos on. Reitillä 7–9 tarkastuspistettä (oranssit renkaat), aikaraja reitin pituudesta. Puolivälissä
##    poliisipartio (Saab ja konstaapeli): ilman valeasua tunnistaa (kuvaus katkeaa, sakko ja maine −3), valeasussa
##    "Kuka toi oli?!". Vaalassa myös Roivaisen tutka ohittaa valeasuisen kuskin. Pois selästä tai aika loppuu = otto
##    meni pieleen, uusi yritys heti.
## 4. Tulos: VHS-kasetti reppuun (Kajaani / Vaala), mielihyvä, ensimmäisestä maine ja legendaarinen hetki.
## Kuvaruudun päällä vain kameran etsimen REC-merkintä, aikakoodi ja tilanne (pelin aikaa ei näytetä vuosilukuna).

const PINTA := 0.1  # asfalttiverkon korkeus maaston yllä (läpimenotarkistus: 7–10 cm)
const B := preload("res://scripts/build.gd")
const HintBar := preload("res://scripts/hint_bar.gd")
const Looks := preload("res://scripts/looks.gd")
const Ratsia := preload("res://scripts/ratsia.gd")
const Vehicles := preload("res://scripts/vehicles.gd")
const Moottori := preload("res://scripts/moottori.gd")
const TorinTavarat := preload("res://scripts/torin_tavarat.gd")
const KojunTavarat := preload("res://scripts/kojun_tavarat.gd")
const Pikku := preload("res://scripts/pikkuesineet.gd")
const Videokamera := preload("res://scripts/videokamera.gd")
const Tyokalut := preload("res://scripts/tyokalut.gd")
const Kartio := preload("res://scripts/liikennekartio.gd")

const HINTA_KAMERA := 45.0
const HINTA_TELINE := 8.0
const HINTA_VALEASU := 6.0
const HINTA_REISKA := 3.0
const SAKKO := 60.0
const MAINE := 2.0
const MAINE_KIINNI := 3.0
const PISTE_R := 7.0  # tarkastuspisteen säde (m)
const POLIISI_R := 26.0
const TORI := Vector2(-163, -500)  # Kauppatori (kajaani.gd, getaway-työkalun STOPS)
## Välipisteet ovat läpiajettavia katujen risteyksiä, ei umpihaaroja: reitillä ei käännytä takaisin (V-746, testi _reitti_ehja).
const KAJAANI_REITTI := [Vector2(-163, -500), Vector2(-466, -800), Vector2(-371, -891), Vector2(-463, -986), Vector2(-565, -891),
	Vector2(-698, -1037), Vector2(-662, -1071)]  # tori, Kauppakatu, Raatihuone, Linnankatu, Koskikara, Ämmäkoskenkatu, Kauppakatu, Pääkirjasto
const VAALA_PITUUS := 1400.0  # m Vaalantietä K-marketin kohdalta
const KAMERA_RIVIT := ["Kimmo: \"Käytetty JVC, VHS-C. Kasetti mukana, akku kestää puoli tuntia. Pantit ja kuitit, ei kysytä enempää.\"",
	"Kimmo: \"Teline ohjaustankoon? Peltiä ja kaks kiristintä. Teippiä päälle, niin pysyy. Mihin sää sitä tarviit? ...Älä kerro.\""]
const KIMMO_HELLO := ["Video-Kainuun torikoju. Kamerat, kasetit, kaapelit. Mitä etsit?", "Uusimmat leffat kaupassa, täällä tekniikkaa.",
	"Hei. Kuvaatko häitä vai jotain hämärää? Ei kuulu mulle."]
const AILI_HELLO := ["Kirppis on auki niin kauan kuin kahvi riittää.", "Kaikki tavarat on puhtaita. Melkein.",
	"Katoppa näitä lasejakin, ihan niinku elokuvissa."]
const REISKA_LOOK := {"kuka": "reiska", "shirt": Color(0.2, 0.3, 0.5), "pants": Color(0.2, 0.3, 0.5), "shoes": Color(0.2, 0.15, 0.1), "shoe": "saapas",
	"hair": "Hair_Buzzed", "hair_color": Color(0.5, 0.35, 0.2), "beard": true, "height": 1.78, "belly": 0.5}  # myös temput.gd
const REISKA_HELLO := ["No terve. Mopo kunnossa?", "Reiska tässä. Jos jokin pittää teipata, niin teipataan.",
	"Kamera mopon tankoon? No sehän onnistuu. Kamera pittää vaan hakea Kajaanin torilta."]
## Torikojun ja kirppispöydän aukiolo (V-263 (4)): Kimmo ja Aili ovat torilla 9–18, muulloin myyjät ovat poissa ja
## tavarat pakattu. Sulkeminen odottaa, kunnes pelaaja on yli AUKIOLO_R:n päässä (ei katoa kesken asioinnin).
const AUKI := Vector2(9 * 60, 18 * 60)
const AUKIOLO_R := 12.0

var kamera := false  # VHS-C-kamera repussa (tai mopossa)
var teline := false
var valeasu := false
var asennettu := false
var kasetit := {}  # kaupunki -> päivä
var yritykset := 0
var kimmo_poissa := false  # koju.gd (luku 7): Kimmo hakee tavaraa, pelaaja pitää kojua
var _myyjat := true  # Kimmo ja Aili torilla (_aukiolo)

var _k := {}  # Kajaanin solmut
var _v := {}  # Vaalan solmut
var _kuvaus := {}  # käynnissä oleva otto
var _ui: CanvasLayer
var _ui_c: Control
var _keys: Control
var _t := 0.0
var _asennus := false
var _vanha_partio: Node3D
var _nauha: Array = []  # oton aikana tallennettu tankokameran rata: [t, Transform3D (maailma), nopeus m/s]
var _toisto := {}  # käynnissä oleva videon katselu (oton jälkeen)


func _init() -> void:
	talkers = ["videokimmo", "kirppisaili", "reiska", "partio"]


func kuvaamassa() -> bool:
	return not _kuvaus.is_empty()


## Valeasuinen kuski kuvaamassa (main.gd: Roivaisen tutka ei tunnista).
func peitossa(kaupunki := "") -> bool:
	return kuvaamassa() and bool(_kuvaus.get("valeasu", false)) and (kaupunki == "" or _kuvaus.kaupunki == kaupunki)


## Joka ruudussa (main.gd _process): otto katkeaa, kun pelaaja ei enää ole oton kaupungissa mopomatkalla (kaatuminen,
## kuolema, sisätila, juna). tick ja tick_kajaani eivät silloin pyöri, joten siivous tehdään täällä (V-140).
func vahti() -> void:
	if katsomassa():
		if _paikalla(_toisto.kaupunki):
			_toisto_tick(game.get_process_delta_time())
		else:
			_toisto_loppu(false)
		return
	if not kuvaamassa():
		return
	if not _paikalla(_kuvaus.kaupunki):
		_otto_pieleen("Kuvaus katkesi.")


## Onko pelaaja yhä oton kaupungissa mopomatkalla?
func _paikalla(kaupunki: String) -> bool:
	if kaupunki == "kajaani":
		return game.state == "in_kajaani"
	var mt: Node = game.mopo_trip
	# "neittava": temput.gd:n tynnyrimäki kuvataan Neittävän kartalla (mopomatka on silloinkin käynnissä).
	return game.state == "ulkona" and game._in_vaala and mt != null and mt.active and mt.alue == ("neittava" if kaupunki == "neittava" else "vaala")


## Valmis otto katsotaan heti videona (tankokameran kuva VHS-ilmeellä).
func katsomassa() -> bool:
	return not _toisto.is_empty()


## Getaway-reitti (Vector3-pisteet kaupungin kehyksessä) temput.gd:n torin sankkorallille; [] ennen rakentamista.
func reitti(kaupunki: String) -> Array:
	return ((_k if kaupunki == "kajaani" else _v) as Dictionary).get("reitti", [])


## Jyrkät kulmat (yli 55 astetta) reitillä: niissä pitää jarruttaa, joten aikaraja saa niistä MUTKA_S lisää.
const MUTKA_S := 3.0
static func mutkat(rt: Array) -> int:
	var n := 0
	for i in range(1, rt.size() - 1):
		var u: Vector3 = rt[i] - rt[i - 1]
		var v: Vector3 = rt[i + 1] - rt[i]
		if absf(Vector2(u.x, u.z).angle_to(Vector2(v.x, v.z))) > deg_to_rad(55.0):
			n += 1
	return n


## Pienoiskartalle (minimap.gd) käynnissä olevan oton reitti seuraavalle renkaalle: [pisteet, rengas] kaupungin kehyksessä, [] muulloin.
func kartalle(o := _kuvaus) -> Array:
	if o.is_empty() or not o.has("pisteet") or int(o.seuraava) >= (o.pisteet as Array).size():
		return []
	var n: int = o.seuraava
	var out := PackedVector2Array()
	for i in range(int(o.pisteet[n - 1]) if n > 0 else 0, int(o.pisteet[n]) + 1):
		var p: Vector3 = o.reitti[i]
		out.append(Vector2(p.x, p.z))
	return [out, out[out.size() - 1]]


## Vaalan Reiska (K-marketin piha) temput.gd:n kuvaajaksi; null ennen rakentamista.
func reiska() -> Node3D:
	var r: Variant = _v.get("reiska")
	return r if r != null and is_instance_valid(r) else null


## Kajaanin torin Kimmo koju.gd:lle (luku 7: serkun tervehdys ja kojupäivät); null ennen rakentamista.
func kimmo() -> Node3D:
	var r: Variant = _k.get("kimmo")
	return r if r != null and is_instance_valid(r) else null


## Video-Kainuun torikoju koju.gd:lle (+Z = asiakkaan puoli torille); null ennen rakentamista.
func koju_solmu() -> Node3D:
	var r: Variant = _k.get("koju")
	return r if r != null and is_instance_valid(r) else null


func auki() -> bool:
	return game._between(game.clock_min, AUKI)


## Ovatko Kimmo ja Aili torilla (aukiolo, sulkeminen vasta pelaajan lähdettyä).
func myyjat() -> bool:
	return _myyjat


# --- Kajaani -------------------------------------------------------------------------------------------------------

func _k_rakenna(k: Node3D) -> void:
	var root := Node3D.new()
	root.name = "Getaway"
	k.add_child(root)
	_k = {"root": root}
	# Torikoju torin itälaidalla ja kirppispöytä sen vieressä (kuivalla päällystetyllä torilla).
	var koju := _kuiva(k, TORI + Vector2(14, 6))
	var kirppis := _kuiva(k, koju + Vector2(-6, 5))
	var face := (TORI - koju).normalized()
	_k["koju"] = _koju(root, k, koju, face)
	_k["kimmo"] = _myyja(root, k, koju - face * 0.45, face, {"kuka": "kimmo", "shirt": Color(0.15, 0.15, 0.17), "pants": Color(0.25, 0.3, 0.45), "jeans": true,
		"shoes": Color(0.9, 0.9, 0.88), "shoe": "lenkkari", "hair": "Hair_Long", "hair_color": Color(0.3, 0.22, 0.14), "long_hair": true, "height": 1.8})
	var fk := (TORI - kirppis).normalized()
	_poyta(root, k, kirppis, fk)
	var aili_look: Dictionary = (Looks.MUMMOT[0] as Dictionary).duplicate()
	aili_look.erase("perm")
	aili_look["old"] = true
	aili_look["hair"] = "Hair_Buns"
	aili_look["hair_color"] = Color(0.6, 0.45, 0.35)
	aili_look["kuka"] = "aili"  # kasvot (ilmeet.gd)
	_k["aili"] = _myyja(root, k, kirppis - fk * 0.9, fk, aili_look)
	(_k.kimmo as Node3D).set_meta("kupla", B.bubble(_k.kimmo, Vector3(0, 2.05, 0), Color.WHITE, 0.7))
	(_k.aili as Node3D).set_meta("kupla", B.bubble(_k.aili, Vector3(0, 1.85, 0), Color.WHITE, 0.7))
	# Reitti katuverkkoa pitkin, lähtö torin laidalta.
	var pts := PackedVector2Array()
	for i in KAJAANI_REITTI.size() - 1:
		var seg: PackedVector2Array = k.street_route(KAJAANI_REITTI[i], KAJAANI_REITTI[i + 1])
		for q in seg:
			if pts.is_empty() or pts[pts.size() - 1].distance_to(q) > 1.0:
				pts.append(q)
	var reitti: Array = []
	for q in pts:
		reitti.append(Vector3(q.x, k.h(q.x, q.y), q.y))
	_k["reitti"] = reitti
	_k["lahto"] = reitti[0] if not reitti.is_empty() else Vector3(TORI.x, k.h(TORI.x, TORI.y), TORI.y)
	_k["lahto_merkki"] = _lahtomerkki(root, _k.lahto)
	_myyjat = auki()  # yöllä rakennettu koju on heti kiinni


## Lähin kuiva, päällystetty kohta (ajoalue: kadut, aukiot) annetusta pisteestä kehältä.
func _kuiva(k: Node3D, p: Vector2) -> Vector2:
	if k.drivable(p.x, p.y) and not k.is_water(p.x, p.y):
		return p
	for r: float in [2.0, 4.0, 6.0, 9.0, 13.0, 18.0]:
		for a in 16:
			var q := p + Vector2.from_angle(a * TAU / 16.0) * r
			if k.drivable(q.x, q.y) and not k.is_water(q.x, q.y):
				return q
	return p


func _myyja(root: Node3D, k: Node3D, p: Vector2, face: Vector2, look: Dictionary) -> Node3D:
	var ch := Looks.make(root, look)
	# Torin asfalttiverkko on 7 cm maaston (h) yläpuolella: jalat sen päälle, ei asfaltin sisään.
	ch.position = Vector3(p.x, k.h(p.x, p.y) + PINTA, p.y)
	ch.rotation.y = B.yaw_to(Vector3(face.x, 0, face.y))
	ch.play("Idle", 0.0)
	return ch


## Torikoju: lankkupöytä, raitakatos tolpilla, etuhelma, kyltti "VIDEO-KAINUU · KAMERAT · KASETIT" ja tavarat (kojun_tavarat.gd).
## Solmun y on maasto; rakenteet ovat torin asfaltin päällä (PINTA).
func _koju(root: Node3D, k: Node3D, p: Vector2, face: Vector2) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(p.x, k.h(p.x, p.y), p.y)
	n.rotation.y = B.yaw_to(Vector3(-face.x, 0, -face.y))  # +Z = asiakkaan puoli (torille)
	root.add_child(n)
	var v := Node3D.new()
	v.position.y = PINTA
	n.add_child(v)
	var poyta := TorinTavarat.myyntipoyta(2.0, 0.8, KojunTavarat.KOJU_KANSI)
	poyta.position.z = 0.3
	v.add_child(poyta)
	var helma := KojunTavarat.helma(1.98, 0.76, Color(0.12, 0.20, 0.45))
	helma.position = Vector3(0, KojunTavarat.KOJU_KANSI - 0.008, 0.705)  # kiinni kannen etureunassa: ei rakoa
	v.add_child(helma)
	for sx: float in [-1.03, 1.03]:
		for sz: float in [-0.70, 0.80]:
			var t := TorinTavarat.tolppa(2.26)
			t.position = Vector3(sx, 0, sz)
			v.add_child(t)
	var katos := TorinTavarat.raitakatos(2.24, 1.7, Color(0.66, 0.09, 0.08))
	katos.position = Vector3(0, 2.30, 0.05)
	v.add_child(katos)
	B.kamerakatto(v, Vector3(2.24, 0.05, 1.7), Vector3(0, 2.32, 0.05))
	var plate := B.sign_plate(v, "VIDEO-KAINUU\nKAMERAT · KASETIT · TELINEET", Color(0.12, 0.18, 0.4), Color(1, 0.9, 0.3), 0.36, 40)
	plate.position = Vector3(0, 2.53, 0.93)
	for sx: float in [-0.5, 0.5]:  # kyltin kannattimet katoksen etupuusta
		var kannatin := TorinTavarat.tolppa(0.46)
		kannatin.scale = Vector3(0.6, 1.0, 0.4)
		kannatin.position = Vector3(sx, 2.25, 0.895)
		v.add_child(kannatin)
	var aukiolo := B.sign_plate(v, "AUKI 9–18", Color(0.96, 0.95, 0.9), Color(0.1, 0.1, 0.12), 0.1, 22, Color(0.75, 0.2, 0.18))
	aukiolo.position = Vector3(0.5, 0.56, 0.737)  # etuhelman pinnassa
	var tavarat := Node3D.new()  # pakataan pois, kun koju on kiinni
	v.add_child(tavarat)
	n.set_meta("tavarat", tavarat)
	var kamera_esilla := Node3D.new()
	Videokamera.tee(kamera_esilla, false)
	KojunTavarat.videokojun_tavarat(tavarat, kamera_esilla)
	var body := StaticBody3D.new()
	n.add_child(body)
	body.add_child(B.box_shape(Vector3(2.0, 1.0, 0.85), Vector3(0, 0.5, 0.3)))
	return n


## Kirppispöytä: pöytäliina, jonka päällä pilottilasit, viikset kortilla, huppari, levylaatikko ja Ailin kahvit.
func _poyta(root: Node3D, k: Node3D, p: Vector2, face: Vector2) -> void:
	var n := Node3D.new()
	n.position = Vector3(p.x, k.h(p.x, p.y) + PINTA, p.y)
	n.rotation.y = B.yaw_to(Vector3(-face.x, 0, -face.y))
	root.add_child(n)
	n.add_child(TorinTavarat.myyntipoyta(1.4, 0.7, KojunTavarat.KIRPPIS_KANSI - 0.004))
	n.add_child(KojunTavarat.liina(1.42, 0.72, KojunTavarat.KIRPPIS_KANSI - 0.004, 0.34, Color(0.80, 0.70, 0.50), Color(0.58, 0.14, 0.12)))
	var tavarat := Node3D.new()  # pakataan pois, kun kirppis on kiinni
	n.add_child(tavarat)
	KojunTavarat.kirppiksen_tavarat(tavarat, (load("res://scripts/perhotarvikkeet.gd") as GDScript).termos(), Pikku.kahvimuki())
	_k["poyta_tavarat"] = tavarat
	var plate := B.sign_plate(n, "KIRPPIS", Color(0.25, 0.55, 0.3), Color(1, 1, 1), 0.16, 40)
	plate.position = Vector3(0, 0.62, 0.40)
	var body := StaticBody3D.new()
	n.add_child(body)
	body.add_child(B.box_shape(Vector3(1.4, 0.8, 0.7), Vector3(0, 0.4, 0)))


## Lähtömerkki: tötsä kadun kummallakin laidalla. Näkyy vain, kun kamera on asennettu.
func _lahtomerkki(root: Node3D, p: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = p
	root.add_child(n)
	for s in [-1.0, 1.0]:
		Kartio.luo(n, 0.5).position.x = s * 2.0
	return n


## Oranssi rengas tarkastuspisteeksi, kasvot ajosuuntaan.
func _rengas(parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.5
	tm.outer_radius = 2.9
	tm.rings = 32
	tm.ring_segments = 8
	mi.mesh = tm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.55, 0.1, 0.7)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func tick_kajaani(e: bool) -> void:
	var k: Node3D = game.kajaani
	if k == null or not k.built:
		return
	if _k.is_empty() or not is_instance_valid(_k.root):
		_k_rakenna(k)
	_t += game.get_process_delta_time()
	var wp: Vector3 = k.mopo.position if k.riding else k.walker.position
	_aukiolo(wp)
	if k.mopo.has_method("set_kamera") and k.mopo.has_kamera() != asennettu:
		k.mopo.set_kamera(asennettu)
	(_k.lahto_merkki as Node3D).visible = asennettu and not kuvaamassa() and not katsomassa()
	if kuvaamassa() and _kuvaus.kaupunki == "kajaani":
		_otto_tick(k.mopo.position, k.riding, k.mopo, k)
		return
	if katsomassa() or game.rikos_osa("temput").kuvaamassa():
		return
	if game._talk_box.is_open() or game._hint.text != "" or _asennus:
		return
	var kimmo: Node3D = _k.kimmo
	var aili: Node3D = _k.aili
	if not k.riding:
		var kd := Vector2(wp.x - kimmo.position.x, wp.z - kimmo.position.z).length()
		if kimmo.visible and kd < 2.6:
			game._talk_hint("videokimmo", kimmo, true)
			return
		if aili.visible and Vector2(wp.x - aili.position.x, wp.z - aili.position.z).length() < 2.4:
			game._talk_hint("kirppisaili", aili, true)
			return
		if kamera and teline and not asennettu and wp.distance_to(k.mopo.position) < 2.2:
			game._hint.text = "%s Asenna videokamera mopoon" % Settings.cap("interact")
			if e and Engine.get_process_frames() != game._talk_end_frame:
				asenna()
			return
		if not _myyjat and kd < 3.2:
			game._hint.text = "Video-Kainuun koju on kiinni. Auki 9–18."
			return
	elif asennettu and wp.distance_to(_k.lahto) < 9.0:
		game._hint.text = "%s REC: aloita getaway-kuvaus%s" % [Settings.cap("interact"), " (valeasu päälle)" if valeasu else " (ei valeasua!)"]
		if e and Engine.get_process_frames() != game._talk_end_frame:
			aloita("kajaani")


## Myyjät ja tavarat aukiolon mukaan (AUKI): koju aukeaa heti, sulkeutuu vasta, kun pelaaja (tai mopo) on yli
## AUKIOLO_R:n päässä Kimmosta. Kimmo on poissa myös kojupäivän ajan (koju.gd kimmo_poissa).
func _aukiolo(wp: Vector3) -> void:
	var kimmo: Node3D = _k.kimmo
	var auki_nyt := auki()
	if auki_nyt != _myyjat and (auki_nyt or Vector2(wp.x - kimmo.position.x, wp.z - kimmo.position.z).length() > AUKIOLO_R):
		_myyjat = auki_nyt
	kimmo.visible = _myyjat and not kimmo_poissa
	(_k.aili as Node3D).visible = _myyjat
	((_k.koju as Node3D).get_meta("tavarat") as Node3D).visible = _myyjat
	(_k.poyta_tavarat as Node3D).visible = _myyjat


# --- Vaala ---------------------------------------------------------------------------------------------------------

func _v_rakenna(vl: Node3D) -> void:
	var door: Dictionary = {}
	for d in vl.doors:
		if d.id == "kmarket":
			door = d
	if door.is_empty():
		return
	var root := Node3D.new()
	root.name = "Getaway"
	vl.add_child(root)
	var dp: Vector3 = door.pos
	var out: Vector3 = (door.out as Vector3).normalized()
	var side := out.cross(Vector3.UP).normalized()
	_v = {"root": root, "vl": vl}
	# Reiska K-marketin pihalla pakettiauton vieressä, kasvot pihalle.
	var rp := dp + out * 6.0 + side * 5.0
	rp.y = vl.h(rp.x, rp.z) + PINTA  # pihan asfaltti on maaston yllä
	var reiska := Looks.make(root, REISKA_LOOK)
	reiska.position = rp
	reiska.rotation.y = B.yaw_to(out)
	reiska.play("Idle", 0.0)
	_v["reiska"] = reiska
	reiska.set_meta("kupla", B.bubble(reiska, Vector3(0, 2.0, 0), Color.WHITE, 0.7))
	var tb := Node3D.new()  # työpukki: peltitelineitä, teippirulla ja vasara
	tb.position = rp + side * 1.2 + out * 0.3
	tb.position.y = vl.h(tb.position.x, tb.position.z) + PINTA
	tb.rotation.y = reiska.rotation.y
	root.add_child(tb)
	tb.add_child(KojunTavarat.tyotaso())
	KojunTavarat.tyotason_tavarat(tb, Tyokalut.vasara())
	# Reitti: Vaalantietä K-marketin kohdalta pidemmälle suunnalle VAALA_PITUUS metriä.
	var ni: Array = vl.nearest(dp)
	var i0: int = ni[0]
	if i0 < 0:  # K-market on yli 60 m päässä tien hakuruudukosta: koko tie läpi
		var bd := INF
		for j in vl.road.size():
			var r: Array = vl.road[j]
			var dd := Vector2(dp.x - r[0], dp.z - r[2]).length()
			if dd < bd:
				bd = dd
				i0 = j
		print("GETAWAY vaala: lähin tienäyte %d, %.0f m K-marketilta" % [i0, bd])
	var s0: float = vl.real_s(i0)
	var dir := 1 if vl.real_s(vl.road.size() - 1) - s0 > s0 else -1
	var reitti: Array = []
	var i := i0
	while i >= 0 and i < vl.road.size() and absf(vl.real_s(i) - s0) < VAALA_PITUUS:
		var p: Vector3 = vl.road_pos(i)
		if reitti.is_empty() or (reitti[reitti.size() - 1] as Vector3).distance_to(p) > 1.0:
			reitti.append(p)
		i += dir
	_v["reitti"] = reitti
	_v["lahto"] = reitti[0] if not reitti.is_empty() else dp
	_v["lahto_merkki"] = _lahtomerkki(root, _v.lahto)


func tick(e: bool) -> void:
	var mt: Node = game.mopo_trip
	if mt == null or not mt.active or mt.vaala == null or not mt.vaala.built or mt.alue != "vaala":
		if kuvaamassa() and _kuvaus.kaupunki == "vaala":
			_otto_pieleen("Kuvaus katkesi.")
		return
	var vl: Node3D = mt.vaala
	if _v.is_empty() or not is_instance_valid(_v.root) or _v.vl != vl:
		_v_rakenna(vl)
		if _v.is_empty():
			return
	var mp: Node3D = mt.mopo
	var riding: bool = mt.on_foot == null
	var walk: Node3D = mt.on_foot if mt.on_foot != null else mp
	var wp: Vector3 = vl.to_local(walk.global_position)
	if mp.has_method("set_kamera") and mp.has_kamera() != asennettu:
		mp.set_kamera(asennettu)
	(_v.lahto_merkki as Node3D).visible = asennettu and not kuvaamassa() and not katsomassa()
	_t += game.get_process_delta_time()
	if kuvaamassa() and _kuvaus.kaupunki == "vaala":
		_otto_tick(vl.to_local(mp.global_position), riding, mp, vl)
		return
	if katsomassa():
		return
	if game._talk_box.is_open() or game._hint.text != "" or _asennus:
		return
	var reiska: Node3D = _v.reiska
	if not riding:
		if reiska.visible and Vector2(wp.x - reiska.position.x, wp.z - reiska.position.z).length() < 2.6:  # temput.gd vie laiturille
			game._talk_hint("reiska", reiska, true)
			return
		if kamera and teline and not asennettu and walk.global_position.distance_to(mp.global_position) < 2.2:
			game._hint.text = "%s Asenna videokamera mopoon" % Settings.cap("interact")
			if e and Engine.get_process_frames() != game._talk_end_frame:
				asenna()
			return
	elif asennettu and wp.distance_to(_v.lahto) < 10.0:
		game._hint.text = "%s REC: aloita getaway-kuvaus%s" % [Settings.cap("interact"), " (valeasu päälle)" if valeasu else " (ei valeasua!)"]
		if e and Engine.get_process_frames() != game._talk_end_frame:
			aloita("vaala")


# --- Asennus -------------------------------------------------------------------------------------------------------

## Teline ohjaustankoon ja kamera teipillä kiinni: pieni tauko (rapinaa ja teippiä), sitten kamera näkyy mopossa.
func asenna() -> void:
	if _asennus or asennettu or not (kamera and teline):
		return
	_asennus = true
	game._show_message("Kiristimet ohjaustankoon, pelti paikalleen ja puoli rullaa jeesusteippiä päälle...", 2.6)
	for i in 4:
		Sfx.play("bike_clunk" if i % 2 == 0 else "cloth", -2.0)
		await game.get_tree().create_timer(0.6).timeout
	teline = false
	asennettu = true
	_asennus = false
	game.tilat.first("getaway_asennus", 0.2)
	Sfx.nappi("valinta", 2.0)
	game._show_message("Videokamera on mopon tangossa. Linssi eteen, REC-nappi peukalon alla. Lähtö: Kajaanin Kauppatori " +
		"tai Vaalan K-marketin kohta, tötsät maassa.", 4.5)


# --- Kuvaus (otto) -------------------------------------------------------------------------------------------------

func aloita(kaupunki: String) -> void:
	if kuvaamassa():
		return  # yksi otto kerrallaan: toinen kaupunki ei kirjoita käynnissä olevan päälle
	if katsomassa():
		_toisto_loppu(true)
	_nauha = []
	var src: Dictionary = _k if kaupunki == "kajaani" else _v
	var reitti: Array = src.get("reitti", [])
	if reitti.size() < 4:
		game._show_message("Reitti ei löytynyt.", 2.0)
		return
	# Tarkastuspisteet n. 180 m välein reittiä pitkin, viimeinen maali.
	var pisteet: Array = []
	var matka := 0.0
	var acc := 0.0
	for i in range(1, reitti.size()):
		var d: float = (reitti[i] as Vector3).distance_to(reitti[i - 1])
		matka += d
		acc += d
		if acc >= 180.0:
			pisteet.append(i)
			acc = 0.0
	if pisteet.is_empty() or pisteet[pisteet.size() - 1] != reitti.size() - 1:
		if not pisteet.is_empty() and matka - 0.0 > 0.0 and acc < 60.0:
			pisteet.pop_back()
		pisteet.append(reitti.size() - 1)
	var parent: Node3D = src.root
	var renkaat: Array = []
	for pi: int in pisteet:
		var r := _rengas(parent)
		var p: Vector3 = reitti[pi]
		var nx: Vector3 = reitti[mini(pi + 1, reitti.size() - 1)] if pi + 1 < reitti.size() else p + (p - (reitti[pi - 1] as Vector3))
		var dir := (nx - (reitti[maxi(pi - 1, 0)] as Vector3))
		dir.y = 0.0
		r.position = p + Vector3(0, 2.8, 0)
		r.basis = Basis.looking_at(dir.normalized(), Vector3.UP) * Basis(Vector3.RIGHT, PI / 2.0)
		r.visible = false
		renkaat.append(r)
	# Poliisipartio reitin puolivälissä tien vieressä.
	var mid: int = pisteet[int(pisteet.size() / 2)]
	var pp: Vector3 = reitti[mid]
	var pd: Vector3 = ((reitti[mini(mid + 1, reitti.size() - 1)] as Vector3) - (reitti[maxi(mid - 1, 0)] as Vector3))
	pd.y = 0.0
	pd = pd.normalized()
	var ps := pd.cross(Vector3.UP).normalized()
	if _vanha_partio != null and is_instance_valid(_vanha_partio):
		_vanha_partio.queue_free()
	var partio := Node3D.new()
	_vanha_partio = partio
	parent.add_child(partio)
	var hfun: Callable = (game.kajaani as Node3D).h if kaupunki == "kajaani" else (_v.vl as Node3D).h
	# Puoli, jolla on tilaa (Kajaanissa päällystetty ajoalue, ei talon sisällä).
	if kaupunki == "kajaani":
		var kk: Node3D = game.kajaani
		var ok := func(q: Vector3) -> bool:
			return kk.drivable(q.x, q.z) and kk.drivable(q.x + pd.x * 3.0, q.z + pd.z * 3.0) and kk.drivable(q.x - pd.x * 3.0, q.z - pd.z * 3.0)
		var paras := 0.0
		for sgn: float in [1.0, -1.0]:
			for dd: float in [5.5, 4.5, 3.5, 6.5]:
				if paras == 0.0 and ok.call(pp + ps * sgn * dd) and ok.call(pp + ps * sgn * (dd - 2.0)):
					paras = sgn * dd
		if paras == 0.0:
			paras = 3.0
		ps = ps * signf(paras)
		pp = pp + ps * (absf(paras) - 5.5)
	var cp := pp + ps * 5.5
	cp.y = hfun.call(cp.x, cp.z)
	var auto := Node3D.new()
	auto.position = cp
	auto.rotation.y = B.yaw_to(pd)
	partio.add_child(auto)
	Vehicles.saab(auto, Color(0.95, 0.95, 0.95), "", true)
	var kp := pp + ps * 3.6 - pd * 2.5
	kp.y = hfun.call(kp.x, kp.z)
	var cop := Ratsia.konstaapeli(partio, Ratsia.PARTIO if kaupunki == "kajaani" else Ratsia.COP, "kangas")
	cop.position = kp
	cop.rotation.y = B.yaw_to(-ps)
	cop.play("Idle", 0.0)
	var cupla := B.bubble(cop, Vector3(0, 2.0, 0), Color.WHITE, 0.75)
	var pituus := matka
	_kuvaus = {"kaupunki": kaupunki, "reitti": reitti, "pisteet": pisteet, "renkaat": renkaat, "seuraava": 0, "t": -3.0,
		"raja": pituus / 13.0 + 25.0 + mutkat(reitti) * MUTKA_S, "pituus": pituus, "valeasu": valeasu, "partio": partio, "cop": cop, "cop_kupla": cupla,
		"cop_pos": kp, "poliisi_ohi": false, "huippu": 0.0}
	yritykset += 1
	var mp: Node3D = game.kajaani.mopo if kaupunki == "kajaani" else game.mopo_trip.mopo
	if valeasu and mp.has_method("set_valeasu"):
		mp.set_valeasu(true)
	if mp.has_method("set_kamera"):
		mp.set_kamera(true, true)
	game.tilat.first("getaway_rec", 0.1)
	# Lähtölaskenta "selfienä": tangon kamera katsoo kuskia (valeasu näkyy), sitten ajokamera.
	var selfie := Camera3D.new()
	selfie.fov = 55.0
	mp.add_child(selfie)
	selfie.position = Vector3(0, 1.5, -0.95)
	selfie.look_at(mp.to_global(Vector3(0, 1.62, 0.2)), Vector3.UP)
	selfie.current = true
	_kuvaus["selfie"] = selfie
	_kuvaus["mopo"] = mp
	_ui_rakenna()
	Sfx.nappi("valinta", 2.0)
	game._show_message(("Pilottilasit päähän ja viikset ylähuuleen. " if valeasu else "Ei valeasua: poliisi tunnistaa naaman. ") +
		"Kamera käy. Reitti: %d tarkastuspistettä, %d m." % [pisteet.size(), int(pituus)], 3.5)


func _otto_tick(pos: Vector3, riding: bool, mp: Node3D, _world: Node3D) -> void:
	var dt: float = game.get_process_delta_time()
	_kuvaus.t += dt
	var t: float = _kuvaus.t
	if t >= 0.0 and _kuvaus.has("selfie"):
		var sc: Camera3D = _kuvaus.selfie
		_kuvaus.erase("selfie")
		if is_instance_valid(sc):
			sc.queue_free()
		if mp.has_method("activate_camera"):
			mp.activate_camera()
	if not riding:
		_otto_pieleen("Nousit pois mopon selästä kesken oton. Uusi otto lähtöpaikalta.")
		return
	# Nauha: tankokameran paikka ja asento 20 kertaa sekunnissa (katsotaan videona oton jälkeen).
	if t >= 0.0 and (_nauha.is_empty() or t - float(_nauha[_nauha.size() - 1][0]) >= NAUHA_VALI):
		_nauha.append([t, _kameran_paikka(mp), absf(float(mp.get("speed")))])
	if t > float(_kuvaus.raja):
		_otto_pieleen("Aika loppui: video näyttää lenkkeilyltä. Kovempaa! Uusi otto lähtöpaikalta.")
		return
	_kuvaus.huippu = maxf(float(_kuvaus.huippu), absf(float(mp.get("speed"))) * 3.6)
	if game._ratsia_stage in ["puhallus", "tulos"]:
		_kuvaus["ratsia"] = true
	var reitti: Array = _kuvaus.reitti
	var pisteet: Array = _kuvaus.pisteet
	var renkaat: Array = _kuvaus.renkaat
	var nxt: int = _kuvaus.seuraava
	for i in renkaat.size():
		(renkaat[i] as Node3D).visible = t >= 0.0 and (i == nxt or i == nxt + 1)
		if i == nxt:
			var m := (renkaat[i] as MeshInstance3D).material_override as StandardMaterial3D
			m.albedo_color.a = 0.55 + 0.25 * sin(_t * 6.0)
	if t >= 0.0 and nxt < pisteet.size():
		var cp: Vector3 = reitti[pisteet[nxt]]
		if Vector2(pos.x - cp.x, pos.z - cp.z).length() < PISTE_R:
			_kuvaus.seuraava = nxt + 1
			Sfx.play("coin", -8.0, 1.3)
			if _kuvaus.seuraava >= pisteet.size():
				_otto_valmis()
				return
	# Poliisipartio: ohi ajaessa tunnistus tai "Kuka toi oli?!".
	var kp: Vector3 = _kuvaus.cop_pos
	if not _kuvaus.poliisi_ohi and Vector2(pos.x - kp.x, pos.z - kp.z).length() < POLIISI_R:
		_kuvaus.poliisi_ohi = true
		var cop: Node3D = _kuvaus.cop
		cop.rotation.y = B.yaw_to(Vector3(pos.x - kp.x, 0, pos.z - kp.z))
		if _kuvaus.valeasu:
			(_kuvaus.cop_kupla as Label3D).text = "Kuka toi oli?!"
			cop.play("Idle_Talking", 0.2)
			game.tilat.first("getaway_peitossa", 0.2)
		else:
			(_kuvaus.cop_kupla as Label3D).text = "Hei! Sehän on se...!"
			Sfx.palaute("vaara")
			_otto_kiinni()
			return
	_ui_c.queue_redraw()


func _otto_siivous() -> void:
	if _kuvaus.is_empty():
		return
	if _kuvaus.has("selfie") and is_instance_valid(_kuvaus.selfie):
		(_kuvaus.selfie as Node).queue_free()
		# Lähtölaskenta kesken: selfiekamera pois ja kamera sille, jota pelaaja ohjaa (mopo vain selässä ollessa).
		var m0: Node3D = _kuvaus.mopo
		var jalan: Node3D = null
		if _kuvaus.kaupunki == "kajaani":
			if game.kajaani != null and not game.kajaani.riding:
				jalan = game.kajaani.walker
		elif game.mopo_trip != null:
			jalan = game.mopo_trip.on_foot
		if jalan != null and is_instance_valid(jalan) and jalan.has_method("activate"):
			jalan.activate()
		elif jalan != null and is_instance_valid(jalan) and jalan.has_method("activate_camera"):
			jalan.activate_camera()
		elif is_instance_valid(m0) and m0.has_method("activate_camera"):
			m0.activate_camera()
	for r: Node in _kuvaus.renkaat:
		if is_instance_valid(r):
			r.queue_free()
	var partio: Node3D = _kuvaus.partio
	var kaupunki: String = _kuvaus.kaupunki
	var mp: Node3D = null
	if kaupunki == "kajaani" and game.kajaani != null:
		mp = game.kajaani.mopo
	elif game.mopo_trip != null:
		mp = game.mopo_trip.mopo
	if mp != null and is_instance_valid(mp) and mp.has_method("set_valeasu"):
		mp.set_valeasu(false)
		mp.set_kamera(asennettu, false)
	_kuvaus = {}
	if _ui != null and is_instance_valid(_ui):
		_ui.queue_free()
	_ui = null
	# Partio jää hetkeksi paikalleen ja poistuu.
	if is_instance_valid(partio):
		game.get_tree().create_timer(6.0).timeout.connect(func() -> void:
			if is_instance_valid(partio):
				partio.queue_free())


func _otto_pieleen(t: String) -> void:
	_otto_siivous()
	Sfx.palaute("havio", -4.0)
	game._show_message("OTTO MENI PIELEEN. " + t, 4.0)


func _otto_kiinni() -> void:
	var kaupunki: String = _kuvaus.kaupunki
	_otto_siivous()
	game.money = maxf(0.0, game.money - SAKKO)
	var t := "Poliisi tunnisti sinut: \"Sehän on se ${nimi}. Ylinopeus ja vaarallinen ajo, sakko %s. Ja kamera pois tangosta!\"" % game._eur(SAKKO)
	t = t.replace("${nimi}", "Kajaanin torilla pyöriny" if kaupunki == "kajaani" else "Vaalan mopopoika")
	if game.tilat.first("getaway_kiinni_" + kaupunki, 0.0):
		game.maine = clampf(game.maine - MAINE_KIINNI, 0.0, 100.0)
		t += " Maine −%d." % int(MAINE_KIINNI)
	asennettu = false  # kamera pois tangosta; teline jää poliisille
	kamera = true
	game._show_message(t + " Tarvitset uuden telineen ja valeasun.", 6.0)


func _otto_valmis() -> void:
	var kaupunki: String = _kuvaus.kaupunki
	var aika: float = _kuvaus.t
	var huippu: float = _kuvaus.huippu
	# Matkan varren moporatsia puhallutti kesken oton: silloin ei kehuta, ettei poliisi tunnistanut (V-757).
	var peitossa: bool = _kuvaus.poliisi_ohi and _kuvaus.valeasu and not _kuvaus.get("ratsia", false)
	# Partio jää paikalleen videon ajaksi (näkyy nauhalla): otetaan talteen ennen siivousta.
	var video := {"kaupunki": kaupunki, "partio": _kuvaus.partio, "cop": _kuvaus.cop, "cop_kupla": _kuvaus.cop_kupla,
		"cop_pos": (_kuvaus.cop as Node3D).global_position, "cop_teksti": (_kuvaus.cop_kupla as Label3D).text,
		"mopo": _kuvaus.get("mopo")}
	if _nauha.size() >= NAUHA_MIN:
		_kuvaus.partio = null
	_otto_siivous()
	Sfx.palaute("voitto")
	var eka := not kasetit.has(kaupunki)
	kasetit[kaupunki] = game.day
	game.mielihyva = clampf(game.mielihyva + 5.0, 0.0, 100.0)
	var t := "CUT! Getaway-video %s purkissa: %d s, huippu %d km/h%s. VHS-kasetti reppuun. Mielihyvä +5." % [
		"Kajaanissa" if kaupunki == "kajaani" else "Vaalassa", int(aika), int(huippu), ", poliisi ei tunnistanut" if peitossa else ""]
	if eka and game.tilat.first("getaway_kasetti_" + kaupunki, 0.4):
		game.maine = clampf(game.maine + MAINE, 0.0, 100.0)
		t += " Maine +%d." % int(MAINE)
	if _nauha.size() >= NAUHA_MIN and is_instance_valid(video.mopo):
		# Ensin video, sitten viesti ja legenda (palkinnot on jo kirjattu, joten katselun katkeaminen ei hävitä niitä).
		video["viesti"] = t
		video["legenda"] = "getaway_" + kaupunki if eka else ""
		toista(video)
		return
	game._show_message(t, 6.0)
	if eka:
		game._ending("getaway_" + kaupunki)


# --- Video: oma ajo tankokameran kuvana ---------------------------------------------------------------------------

const NAUHA_VALI := 0.05
const NAUHA_MIN := 10
const VIDEO_MAX := 36.0  # videon pituus enintään (s): pidempi ajo pikakelataan (enintään 3x)
const VIDEO_ALKU := 3.6  # nimiruutu ennen kuvaa
## Nimiruudun otsikon varjostin: kallistus (italic) ja kirjainten liukuväri vaaleankeltaisesta oranssinpunaiseen.
const NIMI_SHADER := """
shader_type canvas_item;
uniform float kallistus = 0.18;
uniform float keski = 130.0;
uniform float yla = 50.0;
uniform float ala = 215.0;
uniform bool liuku = false;
varying float vy;
void vertex() {
	vy = VERTEX.y;
	VERTEX.x += (keski - VERTEX.y) * kallistus;
}
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	if (liuku) {
		float g = clamp((vy - yla) / (ala - yla), 0.0, 1.0);
		c.rgb = vec3(1.0, 0.94 - 0.59 * g, 0.47 - 0.43 * g);
		float kiilto = smoothstep(0.1, 0.12, g) * (1.0 - smoothstep(0.17, 0.19, g));
		c.rgb = mix(c.rgb, vec3(1.0), kiilto * 0.45);
	}
	COLOR = c;
}
"""
const VIDEO_FOV := 68.0
const VIDEO_BIISIT := ["res://assets/music/kuulokkeet/02_90s_Racer_Techno.mp3", "res://assets/music/kuulokkeet/03_Acid_Action.mp3",
	"res://assets/music/kuulokkeet/01_Robotertanz.mp3", "res://assets/music/kuulokkeet/07_Bitten_by_the_Rave_Spider.ogg"]
const VHS_SHADER := """
shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap;
uniform float t = 0.0;
uniform float sininen = 0.0;
float rnd(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = SCREEN_UV;
	float kuvasuhde = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float puoli = 0.5 * (4.0 / 3.0) / kuvasuhde;  // 4:3-kuvan puolikas leveys ruudulla
	float juova = floor(uv.y * 288.0);
	float huoju = (rnd(vec2(juova, floor(t * 25.0))) - 0.5) * 0.002;
	float kaista = fract(t * 0.11);  // ylös valuva häiriökaista
	float kd = abs(uv.y - kaista);
	huoju += smoothstep(0.035, 0.0, kd) * 0.01 * sin(uv.y * 420.0 + t * 31.0);
	huoju += step(0.972, uv.y) * 0.018 * sin(t * 53.0 + uv.y * 310.0);  // kuvapään vaihto alareunassa
	vec2 u = uv + vec2(huoju, 0.0);
	vec3 c = vec3(textureLod(scr, u + vec2(0.0028, 0.0), 1.5).r, textureLod(scr, u, 0.0).g, textureLod(scr, u - vec2(0.0028, 0.0), 1.5).b);
	c = mix(c, textureLod(scr, u, 1.3).rgb, 0.28);  // pehmeä kuva
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, 0.8);
	c = c * vec3(1.05, 1.0, 0.93) + 0.04;  // nostetut mustat, lämmin sävy
	c *= 0.9 + 0.1 * sin(uv.y * 288.0 * 6.2832);
	c += (rnd(uv * vec2(640.0, 288.0) + t) - 0.5) * 0.07;
	c += smoothstep(0.035, 0.0, kd) * 0.14 * rnd(vec2(uv.x * 180.0, t));
	c = mix(c, vec3(0.04, 0.07, 0.72) + (rnd(uv * 300.0 + t) - 0.5) * 0.03, sininen);
	float sisalla = step(abs(uv.x - 0.5), puoli);
	COLOR = vec4(c * sisalla, 1.0);
}
"""


## Tankokameran paikka maailmassa: objektiivin edestä (mopo.gd set_kamera: runko -Z:aan, linssi z -0.147).
func _kameran_paikka(mp: Node3D) -> Transform3D:
	var kam: Variant = mp.get("_kamera")
	if kam != null and is_instance_valid(kam):
		return (kam as Node3D).global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0.025, -0.17))
	return mp.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 1.12, -0.64))


## Videon katselu VHS-ilmeellä (getawayn oma otto ja temput.gd:n temput). video: kaupunki, nauha (oletus getawayn
## _nauha; näyte [t, Transform3D, nopeus m/s, fov?]), otsikko ja ala (nimiruutu, oletus kaupunki ja "G E T A W A Y"),
## keski (ilmakuvan keskipiste, oletus nauhan keskikohta), mopo (piilotetaan katselun ajaksi), nayttelijat
## [{node, body?, rata: [[t, Transform3D (maailma), anim]]}] (asetetaan radalle ilman fysiikkaa), loppu Callable(paikalla)
## (korvaa viestin, legendan ja mopon kameran), sekä getawayn omat viesti, legenda, partio, cop, cop_kupla, cop_pos, cop_teksti.
func toista(video: Dictionary) -> void:
	if katsomassa():
		_toisto_loppu(true)
	var nauha: Array = video.get("nauha", _nauha)
	if nauha.size() < 2:
		return
	var kesto: float = nauha[nauha.size() - 1][0]
	var kaupunki: String = video.get("kaupunki", "vaala")
	# Mopo jää maaliin piiloon ja paikalleen: kuvan näyttää oma kamera, joka kulkee nauhan rataa.
	var mp: Node3D = video.get("mopo")
	if mp != null and is_instance_valid(mp):
		mp.set("controls_enabled", false)
		mp.set("speed", 0.0)
		mp.set("velocity", Vector3.ZERO)
		mp.set_physics_process(false)
		mp.visible = false
	# Näyttelijät radalleen: fysiikka ja ohjaus pois katselun ajaksi.
	for a: Dictionary in video.get("nayttelijat", []):
		var n: Node3D = a.node
		if not is_instance_valid(n):
			continue
		a["fys"] = n.is_physics_processing()
		a["ohjaus"] = n.get("controls_enabled")
		a["i"] = 0
		a["anim"] = ""
		n.set_physics_process(false)
		if a.ohjaus != null:
			n.set("controls_enabled", false)
		if n.get("speed") != null:
			n.set("speed", 0.0)
		if n.get("velocity") != null:
			n.set("velocity", Vector3.ZERO)
		_nayttelija_tick(a, 0.0)
	var cam := Camera3D.new()
	cam.fov = VIDEO_FOV
	cam.far = 3000.0
	game.add_child(cam)
	cam.global_transform = nauha[0][1]
	cam.current = true
	var layer := CanvasLayer.new()
	layer.layer = 7
	game.add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = VHS_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	rect.material = mat
	layer.add_child(rect)
	var osd := Control.new()
	osd.set_anchors_preset(Control.PRESET_FULL_RECT)
	osd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	osd.draw.connect(_toisto_draw.bind(osd))
	layer.add_child(osd)
	var cop: Node3D = video.get("cop")
	if cop != null and is_instance_valid(cop):
		(video.cop_kupla as Label3D).text = ""
		cop.play("Idle", 0.2)
	var keski: Vector3 = video.get("keski", Vector3.INF)
	if keski == Vector3.INF:
		keski = Vector3.ZERO
		for n: Array in nauha:
			keski += (n[1] as Transform3D).origin
		keski /= float(nauha.size())
	var hud: CanvasLayer = game._hud
	_toisto = video
	_toisto["nauha"] = nauha
	_toisto["kaupunki"] = kaupunki
	_toisto.merge(_nimiruutu(video.get("otsikko", "KAJAANI" if kaupunki == "kajaani" else "VAALA"), video.get("ala", "G E T A W A Y"), keski), true)
	_toisto.merge({"t": -VIDEO_ALKU, "kesto": kesto, "k": clampf(kesto / VIDEO_MAX, 1.0, 3.0), "i": 0, "cam": cam, "layer": layer,
		"mat": mat, "osd": osd, "hud": hud.visible, "nopeus": 0.0, "cop_ohi": false})
	hud.visible = false
	game._hint.text = ""
	game.cutscene.busy = true
	Sfx.nappi("valinta", 2.0, 0.8)  # kasetti pesään
	# Taustalle menevä biisi pelin biisikirjastosta (kuulokkeiden 90-luvun teknot), joka kerta arvottu.
	var biisit: Array = VIDEO_BIISIT.filter(func(b: String) -> bool: return ResourceLoader.exists(b))
	if not biisit.is_empty():
		_toisto["biisi"] = biisit.pick_random()
		Sfx.music_play(0.4, 0.0, _toisto.biisi)


## Näyttelijä radallaan nauhan ajassa u: paikka interpoloidaan näytteiden välillä, animaatio vaihtuu näytteen mukaan.
func _nayttelija_tick(a: Dictionary, u: float) -> void:
	var n: Node3D = a.node
	var rata: Array = a.get("rata", [])
	if not is_instance_valid(n) or rata.is_empty():
		return
	var i: int = a.get("i", 0)
	while i < rata.size() - 2 and float(rata[i + 1][0]) < u:
		i += 1
	a["i"] = i
	var p: Array = rata[i]
	var q: Array = rata[mini(i + 1, rata.size() - 1)]
	var w := clampf((u - float(p[0])) / maxf(float(q[0]) - float(p[0]), 0.001), 0.0, 1.0)
	n.global_transform = (p[1] as Transform3D).interpolate_with(q[1], w)
	var anim: String = str(p[2]) if p.size() > 2 else ""
	var body: Variant = a.get("body", n)
	if anim != "" and anim != str(a.get("anim", "")) and body != null and is_instance_valid(body) and (body as Node).has_method("play"):
		a["anim"] = anim
		body.play(anim, 0.15)


## 90-luvun videon nimiruutu (sama tyyli kuin tools/video/nimiruutu.py): ilmakuva kaupungista hitaalla zoomauksella,
## iso kallistettu otsikko (kellanoranssi liukuväri, paksu musta reunus, punainen varjo) iskeytyy esiin välähdyksen
## kanssa, yläotsikko häivittyy ja alaotsikko liukuu sivulta. Mitat 960 x 720 -kehyksessä (4:3), skaalataan ruutuun.
func _nimiruutu(otsikko: String, alaotsikko: String, keski: Vector3) -> Dictionary:
	var vs: Vector2 = game.get_viewport().get_visible_rect().size
	var sc := vs.y / 720.0
	var layer := CanvasLayer.new()
	layer.layer = 6  # VHS-kerroksen (7) alle: nimiruutukin saa nauhan ilmeen
	game.add_child(layer)
	var r := Control.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = Vector2(960, 720)
	r.scale = Vector2(sc, sc)
	r.position = Vector2((vs.x - 960.0 * sc) / 2.0, 0)
	layer.add_child(r)
	# Taivas tummemmaksi, jotta teksti erottuu.
	var gr := Gradient.new()
	gr.set_color(0, Color(0.04, 0.03, 0.08, 0.62))
	gr.set_color(1, Color(0.04, 0.03, 0.08, 0.0))
	gr.set_offset(1, 0.58)
	var gt := GradientTexture2D.new()
	gt.gradient = gr
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 8
	gt.height = 128
	var shade := TextureRect.new()
	shade.texture = gt
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.size = Vector2(960, 720)
	r.add_child(shade)
	var iso := B.sys_font(PackedStringArray(["Impact", "Haettenschweiler", "Anton", "Arial Black"]), 900)
	var paksu := B.sys_font(PackedStringArray(["Arial Black", "Helvetica Neue", "Arial"]), 900)
	# Otsikko: alla reunus ja varjo, päällä liukuvärikirjaimet; molemmat kallistetaan varjostimessa.
	var ots := Control.new()
	ots.size = Vector2(960, 260)
	ots.position = Vector2(0, 720 * 0.30 - 130)
	ots.pivot_offset = Vector2(480, 130)
	ots.visible = false
	r.add_child(ots)
	var sh := Shader.new()
	sh.code = NIMI_SHADER
	for kerros in 2:
		var l := Label.new()
		l.text = otsikko
		l.size = Vector2(960, 260)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var ls := LabelSettings.new()
		ls.font = iso
		ls.font_size = _mahtuu(iso, otsikko, 190, 900.0)
		if kerros == 0:
			ls.font_color = Color.BLACK
			ls.outline_size = 22
			ls.outline_color = Color.BLACK
			ls.shadow_color = Color(0.67, 0.08, 0.1)
			ls.shadow_offset = Vector2(16, 14)
			ls.shadow_size = 22
		l.label_settings = ls
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("liuku", kerros == 1)
		l.material = m
		ots.add_child(l)
	var pieni := func(teksti: String, koko: int, reunus: int, y: float) -> Label:
		var l := Label.new()
		l.text = teksti
		l.size = Vector2(960, koko + 30)
		l.position = Vector2(0, y)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var ls := LabelSettings.new()
		ls.font = paksu
		ls.font_size = _mahtuu(paksu, teksti, koko, 860.0)
		ls.font_color = Color(0.95, 0.95, 0.93)
		ls.outline_size = reunus
		ls.outline_color = Color.BLACK
		l.label_settings = ls
		l.modulate.a = 0.0
		r.add_child(l)
		return l
	var yla: Label = pieni.call("N O R M I P Ä I V Ä   E S I T T Ä Ä", 28, 8, 720 * 0.105)
	var ala: Label = pieni.call(alaotsikko, 52, 10, 720 * 0.47)
	var viiva := ColorRect.new()
	viiva.color = Color(0.82, 0.12, 0.12)
	viiva.position = Vector2(480 - 190, 720 * 0.47 + 76)
	viiva.size = Vector2(0, 6)
	r.add_child(viiva)
	var valke := ColorRect.new()
	valke.color = Color(1.0, 0.96, 0.86, 0.0)
	valke.size = Vector2(960, 720)
	valke.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(valke)
	var musta := ColorRect.new()
	musta.color = Color(0, 0, 0, 1)
	musta.size = Vector2(960, 720)
	musta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(musta)
	return {"nimi": layer, "ots": ots, "yla": yla, "ala": ala, "viiva": viiva, "valke": valke, "musta": musta, "keski": keski}


## Fonttikoko, jolla teksti mahtuu leveyteen (px 960-kehyksessä): pitkä temppunimi pienenee, lyhyt pysyy ennallaan.
static func _mahtuu(f: Font, teksti: String, koko: int, leveys: float) -> int:
	while koko > 18 and f.get_string_size(teksti, HORIZONTAL_ALIGNMENT_LEFT, -1, koko).x > leveys:
		koko -= 2
	return koko


static func _ease_out(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)


func _nimiruutu_tick(tt: float) -> void:
	var cam: Camera3D = _toisto.cam
	var keski: Vector3 = _toisto.keski
	cam.fov = lerpf(54.0, 47.0, clampf(tt / VIDEO_ALKU, 0.0, 1.0))  # hidas zoomaus
	cam.look_at_from_position(keski + Vector3(70.0, 125.0, 175.0), keski + Vector3(0, 10.0, 0))
	(_toisto.musta as ColorRect).color.a = 1.0 - clampf(tt / 0.5, 0.0, 1.0)
	(_toisto.yla as Label).modulate.a = clampf((tt - 0.2) / 0.4, 0.0, 1.0)
	var ots: Control = _toisto.ots
	var p := _ease_out((tt - 0.5) / 0.35)  # otsikko iskeytyy 0,5–0,85 s: iso -> oikea koko
	ots.visible = tt >= 0.5
	ots.scale = Vector2.ONE * (1.0 + 0.9 * (1.0 - p))
	ots.modulate.a = p
	(_toisto.valke as ColorRect).color.a = 0.67 * (1.0 - (tt - 0.85) / 0.15) if tt >= 0.85 and tt < 1.0 else 0.0
	if tt >= 0.85 and not _toisto.get("isku", false):
		_toisto["isku"] = true
		Sfx.play("punch", -4.0, 0.6)
	var q := _ease_out((tt - 1.1) / 0.5)  # alaotsikko liukuu sivulta, punainen viiva kasvaa sen alle
	var ala: Label = _toisto.ala
	ala.modulate.a = q
	ala.position.x = 120.0 * (1.0 - q)
	var viiva: ColorRect = _toisto.viiva
	viiva.position.x = 480.0 - 190.0 + 120.0 * (1.0 - q)
	viiva.size.x = 380.0 * q


func _toisto_tick(dt: float) -> void:
	_toisto.t += dt
	var t: float = _toisto.t
	var cam: Camera3D = _toisto.cam
	var mat: ShaderMaterial = _toisto.mat
	mat.set_shader_parameter("t", t + VIDEO_ALKU)
	(_toisto.osd as Control).queue_redraw()
	game._hint.text = ""
	if not cam.current:
		cam.current = true
	if t < 0.0:
		_nimiruutu_tick(t + VIDEO_ALKU)
		if t > -VIDEO_ALKU + 0.4 and Input.is_action_just_pressed("interact"):
			_toisto_loppu(true)
		return
	if is_instance_valid(_toisto.nimi):
		(_toisto.nimi as Node).queue_free()  # leikkaus nimiruudusta ajoon
		cam.fov = VIDEO_FOV
	var u := maxf(t, 0.0) * float(_toisto.k)  # nauhan aika
	var nauha: Array = _toisto.nauha
	var i: int = _toisto.i
	while i < nauha.size() - 2 and float(nauha[i + 1][0]) < u:
		i += 1
	_toisto.i = i
	var a: Array = nauha[i]
	var b: Array = nauha[mini(i + 1, nauha.size() - 1)]
	var w := clampf((u - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.001), 0.0, 1.0)
	var v := lerpf(float(a[2]), float(b[2]), w)
	_toisto.nopeus = v
	var tr: Transform3D = (a[1] as Transform3D).interpolate_with(b[1], w)
	# Teipattu kamera tärisee vauhdin mukana.
	var tar := clampf(v / 14.0, 0.0, 1.0) * 0.006
	tr = tr * Transform3D(Basis.from_euler(Vector3(sin(t * 47.0) * tar, sin(t * 39.0 + 1.3) * tar * 0.6, sin(t * 53.0 + 0.7) * tar * 1.5)), Vector3.ZERO)
	cam.global_transform = tr
	if a.size() > 3 and b.size() > 3:
		cam.fov = lerpf(float(a[3]), float(b[3]), w)  # kuvaajan zoom
	for n: Dictionary in _toisto.get("nayttelijat", []):
		_nayttelija_tick(n, u)
	var mpv: Variant = _toisto.get("mopo")
	var eng: Variant = (mpv as Node3D).get("_engine") if mpv != null and is_instance_valid(mpv) else null
	if eng != null and is_instance_valid(eng) and t >= 0.0:
		var k := clampf(v / 14.0, 0.0, 1.2)
		Moottori.kierrokset(eng, lerpf(1.4, 4.2, k) * (1.0 + 0.12 * (float(_toisto.k) - 1.0)))
		(eng as AudioStreamPlayer).volume_db = -14.0  # biisin alle
	# Poliisi reagoi nauhalla samassa kohdassa kuin otossa.
	var cop: Node3D = _toisto.get("cop")
	if not _toisto.cop_ohi and cop != null and is_instance_valid(cop) and t >= 0.0:
		var cp: Vector3 = _toisto.cop_pos
		if Vector2(tr.origin.x - cp.x, tr.origin.z - cp.z).length() < POLIISI_R:
			_toisto.cop_ohi = true
			(_toisto.cop_kupla as Label3D).text = _toisto.cop_teksti
			if str(_toisto.cop_teksti) != "":
				cop.play("Idle_Talking", 0.2)
	var ohita: bool = t > -VIDEO_ALKU + 0.4 and Input.is_action_just_pressed("interact")
	if ohita or u >= float(_toisto.kesto) + 0.9 * float(_toisto.k):
		_toisto_loppu(true)


## Katselu loppuu: kamera ja ohjaus takaisin mopolle. paikalla = pelaaja on yhä oton kaupungissa mopon selässä.
func _toisto_loppu(paikalla: bool) -> void:
	if _toisto.is_empty():
		return
	var d := _toisto
	_toisto = {}
	for n in [d.cam, d.layer, d.nimi]:
		if is_instance_valid(n):
			(n as Node).queue_free()
	for a: Dictionary in d.get("nayttelijat", []):
		var an: Node3D = a.node
		if is_instance_valid(an) and a.has("fys"):
			an.set_physics_process(a.fys)
			if a.ohjaus != null:
				an.set("controls_enabled", a.ohjaus)
	var mp: Node3D = d.get("mopo")
	if mp != null and is_instance_valid(mp):
		mp.visible = true
		mp.set_physics_process(true)
		mp.set("controls_enabled", true)
		if paikalla and mp.has_method("activate_camera"):
			mp.activate_camera()
	game._hud.visible = d.hud
	game.cutscene.busy = false
	if d.has("biisi"):
		Sfx.music_stop(1.5)
	var partio: Node3D = d.get("partio")
	if partio != null and is_instance_valid(partio):
		game.get_tree().create_timer(6.0).timeout.connect(func() -> void:
			if is_instance_valid(partio):
				partio.queue_free())
	if d.has("loppu"):
		(d.loppu as Callable).call(paikalla)  # temput.gd: oma viesti, palkinnot ja kamera
	else:
		game._show_message(d.viesti, 6.0)
		if str(d.legenda) != "":
			game._ending(d.legenda)
	if paikalla and game.kajaani != null and d.kaupunki == "kajaani":
		game.kajaani.block_interact()  # ohituksen E ei saa laukaista muuta


func _toisto_draw(ci: Control) -> void:
	if _toisto.is_empty():
		return
	var s := ci.size
	var f := ThemeDB.fallback_font
	var t: float = _toisto.t
	var w := minf(s.x, s.y * 4.0 / 3.0)  # 4:3-kuvan leveys
	var x0 := (s.x - w) / 2.0
	var white := Color(1, 1, 1, 0.92)
	var varjo := Color(0, 0, 0, 0.55)
	var m := 46.0
	var pika: bool = float(_toisto.k) > 1.15 and t >= 0.0
	if t < 0.0:  # nimiruudussa vain ohitusohje: PLAY ja laskuri tulevat kuvan mukana
		ci.draw_string(f, Vector2(x0 + w - m - 300, s.y - m), "%s ohita" % Settings.teksti("interact"), HORIZONTAL_ALIGNMENT_RIGHT, 300, 20, Color(1, 1, 1, 0.7))
		return
	# Tila vasemmassa yläkulmassa: PLAY ja kolmio (pikakelauksessa kaksi).
	var tx := x0 + m
	for off: Vector2 in [Vector2(2, 2), Vector2.ZERO]:
		var col := varjo if off != Vector2.ZERO else white
		ci.draw_string(f, Vector2(tx, m + 34) + off, "PLAY", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, col)
		for n in (2 if pika else 1):
			var px := tx + 104.0 + n * 26.0
			ci.draw_colored_polygon(PackedVector2Array([Vector2(px, m + 8) + off, Vector2(px + 22, m + 21) + off, Vector2(px, m + 34) + off]), col)
	# Nauhalaskuri oikeassa yläkulmassa.
	var u := maxf(t, 0.0) * float(_toisto.k)
	var laskuri := "%d:%02d:%02d" % [int(u / 3600.0), int(u / 60.0) % 60, int(u) % 60]
	ci.draw_string(f, Vector2(x0 + w - m - 240 + 2, m + 36), laskuri, HORIZONTAL_ALIGNMENT_RIGHT, 240, 34, varjo)
	ci.draw_string(f, Vector2(x0 + w - m - 240, m + 34), laskuri, HORIZONTAL_ALIGNMENT_RIGHT, 240, 34, white)
	ci.draw_string(f, Vector2(x0 + w - m - 300, s.y - m), "%s ohita" % Settings.teksti("interact"), HORIZONTAL_ALIGNMENT_RIGHT, 300, 20, Color(1, 1, 1, 0.7))


# --- Etsimen REC-ruutu ---------------------------------------------------------------------------------------------

func _ui_rakenna() -> void:
	if _ui != null and is_instance_valid(_ui):
		_ui.queue_free()
	_ui = CanvasLayer.new()
	_ui.layer = 7
	game.add_child(_ui)
	_ui_c = Control.new()
	_ui_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_c.draw.connect(_ui_draw)
	_ui.add_child(_ui_c)
	_keys = HintBar.new()
	_keys.compact = true
	_keys.centered = true
	_ui.add_child(_keys)
	_keys.set_text("%s Pois selästä = keskeytä" % Settings.cap("mount"))


## Etsimen kulmat; oikea alakulma jää pois, kun pienoiskartta on siinä.
static func etsimen_kulmat(ci: Control, m: float, kartta: bool) -> void:
	var s := ci.size
	var white := Color(1, 1, 1, 0.92)
	for c: Vector2 in [Vector2(m, m), Vector2(s.x - m, m), Vector2(m, s.y - m), Vector2(s.x - m, s.y - m)]:
		var sx := 1.0 if c.x < s.x / 2.0 else -1.0
		var sy := 1.0 if c.y < s.y / 2.0 else -1.0
		if kartta and sx < 0.0 and sy < 0.0:
			continue
		ci.draw_line(c, c + Vector2(sx * 60.0, 0), white, 3.0)
		ci.draw_line(c, c + Vector2(0, sy * 60.0), white, 3.0)


## Oton tilannerivi REC:n alla.
static func etsimen_tieto(ci: Control, m: float, t: String, col := Color(1, 1, 1, 0.95)) -> void:
	var f := ThemeDB.fallback_font
	ci.draw_string_outline(f, Vector2(m + 20, m + 88), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 6, Color(0, 0, 0, 0.65))
	ci.draw_string(f, Vector2(m + 20, m + 88), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, col)


func _ui_draw() -> void:
	if _kuvaus.is_empty():
		return
	var ci := _ui_c
	var s := ci.size
	var f := ThemeDB.fallback_font
	var t: float = _kuvaus.t
	var white := Color(1, 1, 1, 0.92)
	var m := 40.0
	etsimen_kulmat(ci, m, true)
	if t < 0.0:
		var n := int(ceil(-t))
		ci.draw_string_outline(f, Vector2(0, s.y * 0.86), str(n), HORIZONTAL_ALIGNMENT_CENTER, s.x, 90, 10, Color(0, 0, 0, 0.6))
		ci.draw_string(f, Vector2(0, s.y * 0.86), str(n), HORIZONTAL_ALIGNMENT_CENTER, s.x, 90, white)
		ci.draw_string(f, Vector2(m + 50, m + 48), "STBY", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, white)
		return
	if fmod(t, 1.0) < 0.6:
		ci.draw_circle(Vector2(m + 30, m + 38), 11, Color(1, 0.1, 0.1))
	ci.draw_string(f, Vector2(m + 50, m + 48), "REC", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, white)
	var fr := int(fmod(t, 1.0) * 25.0)
	ci.draw_string(f, Vector2(s.x - m - 260, m + 48), "%d:%02d:%02d:%02d" % [int(t / 3600.0), int(t / 60.0) % 60, int(t) % 60, fr],
		HORIZONTAL_ALIGNMENT_RIGHT, 240, 28, white)
	ci.draw_string(f, Vector2(s.x - m - 260, m + 80), "SP  ▮▮▮▯", HORIZONTAL_ALIGNMENT_RIGHT, 240, 20, white)
	var left: float = float(_kuvaus.raja) - t
	var info := "KOHTA %d / %d    AIKAA %d s" % [mini(int(_kuvaus.seuraava) + 1, (_kuvaus.pisteet as Array).size()), (_kuvaus.pisteet as Array).size(), int(left)]
	etsimen_tieto(ci, m, info, white if left > 10.0 else Color(1, 0.4, 0.3))


# --- Puhe ----------------------------------------------------------------------------------------------------------

func hello(who: String) -> String:
	match who:
		"videokimmo":
			game.tilat.first("getaway_kimmo", 0.1)
			(_k.kimmo as Node3D).play("Idle_Talking", 0.3)
			return KIMMO_HELLO.pick_random()
		"kirppisaili":
			return AILI_HELLO.pick_random()
		"reiska":
			game.tilat.first("getaway_reiska", 0.1)
			(_v.reiska as Node3D).play("Idle_Talking", 0.3)
			return REISKA_HELLO.pick_random()
	return ""


func options(who: String, o: Array) -> void:
	match who:
		"videokimmo":
			if not kamera:
				o.append(game._opt("ga_kamera", "Osta käytetty videokamera (%s)" % game._eur(HINTA_KAMERA), game.money >= HINTA_KAMERA, "Rahat ei riitä", true))
			if not teline and not asennettu:
				o.append(game._opt("ga_teline", "Osta kamerateline mopoon (%s)" % game._eur(HINTA_TELINE), game.money >= HINTA_TELINE, "Rahat ei riitä", kamera))
			o.append(game._opt("ga_vinkki", "Mihin tämmöstä käytetään?"))
		"kirppisaili":
			if not valeasu:
				o.append(game._opt("ga_valeasu", "Osta pilottilasit ja tekoviikset (%s)" % game._eur(HINTA_VALEASU), game.money >= HINTA_VALEASU, "Rahat ei riitä", true))
			# Hupihatut (hatut.gd): kolme seuraavaa, joita ei vielä ole.
			var tarjolla := 0
			for h: String in Looks.Hatut.LISTA:
				if tarjolla < 3 and not game.hatut_omat.has(h):
					tarjolla += 1
					var hi: Dictionary = Looks.Hatut.LISTA[h]
					o.append(game._opt("ga_hattu_" + h, "Osta päähine: %s (%s)" % [hi.nimi, game._eur(hi.hinta)],
						game.money >= float(hi.hinta), "Rahat ei riitä"))
		"reiska":
			if not teline and not asennettu:
				o.append(game._opt("ga_reiska_teline", "Tee mopoon kamerateline (%s)" % game._eur(HINTA_REISKA), game.money >= HINTA_REISKA, "Rahat ei riitä", true))
			if not valeasu:
				o.append(game._opt("ga_reiska_lasit", "Onko sulla jotain valeasua?"))
			if not kamera and not asennettu:
				o.append(game._opt("ga_reiska_kamera", "Mistä saisin videokameran?"))


func choose(id: String) -> bool:
	if not id.begins_with("ga_"):
		return false
	if id.begins_with("ga_hattu_"):
		var h := id.trim_prefix("ga_hattu_")
		if game._osta_hattu(h):
			var hi: Dictionary = Looks.Hatut.LISTA[h]
			Sfx.play("coin", -4.0)
			game._talk_box.reply("Aili: \"%s\"" % hi.aili, game._talk_options(), "%s (−%s)" % [hi.viesti, game._eur(hi.hinta)])
		return true
	match id:
		"ga_kamera":
			game.money -= HINTA_KAMERA
			kamera = true
			Sfx.play("register", -4.0)
			game._talk_box.reply(KAMERA_RIVIT[0], game._talk_options(), "Videokamera reppuun (−%s)." % game._eur(HINTA_KAMERA))
		"ga_teline":
			game.money -= HINTA_TELINE
			teline = true
			Sfx.play("register", -4.0)
			game._talk_box.reply(KAMERA_RIVIT[1], game._talk_options(), "Kamerateline reppuun (−%s). Asenna mopon vieressä." % game._eur(HINTA_TELINE))
		"ga_vinkki":
			game._talk_box.reply("Kimmo: \"Häihin, rippijuhliin, mökkireissuille. Ja jotkut nuoret kuvaa mopolla tommosia... getaway-videoita. " +
				"Kovaa torilta Kauppakatua pitkin linnalle ja kirjastolle. Poliisi ei tykkää, jos tunnistaa.\"", game._talk_options(), "")
		"ga_valeasu":
			game.money -= HINTA_VALEASU
			valeasu = true
			Sfx.play("coin", -4.0)
			game._talk_box.reply("Aili: \"Kuuskymppisenä minäkin näytin näissä lentäjältä. Ja viikset, ne on ollu teatterin kirppiskassissa. " +
				"Liimaa on takana vielä.\"", game._talk_options(), "Valeasu reppuun (−%s): pilottilasit ja tekoviikset." % game._eur(HINTA_VALEASU))
		"ga_reiska_teline":
			game.money -= HINTA_REISKA
			teline = true
			Sfx.play("bike_clunk", 0.0)
			game._talk_box.reply("Reiska taivuttaa peltilevyn työpukilla, poraa kaksi reikää ja ojentaa teippirullan. \"Siinä. Kestää vaikka " +
				"Vaalantien kuopat.\"", game._talk_options(), "Kamerateline reppuun (−%s)." % game._eur(HINTA_REISKA))
		"ga_reiska_lasit":
			valeasu = true
			Sfx.nappi("poiminta")
			game._talk_box.reply("Reiska kaivaa pakettiauton hansikaslokerosta isänsä pilottilasit ja Halloween-viikset. \"Tuo ne takasin, ja " +
				"jos joku kysyy, et saanu niitä multa.\"", game._talk_options(), "Valeasu reppuun: pilottilasit ja tekoviikset.")
		"ga_reiska_kamera":
			game._talk_box.reply("Reiska: \"Vaalasta ei saa. Kajaanin torilla on Video-Kainuun koju, Kimmo myy käytettyjä. " +
				"Teline tehään täällä, jos haluat halvemman.\"", game._talk_options(), "")
	return true


func tavarat() -> Array:
	var out: Array = []
	if kamera and not asennettu:
		out.append(["videokamera", "Videokamera", "Käytetty VHS-C-kamera, kasetti sisällä."])
	if teline:
		out.append(["teline", "Kamerateline", "Peltiä, kiristimet ja jeesusteippiä. Asenna mopon vieressä."])
	if valeasu:
		out.append(["valeasu", "Valeasu", "Pilottilasit ja tekoviikset. Poliisi ei tunnista."])
	for c: String in kasetit:
		out.append(["kasetti", "Getaway-kasetti (%s)" % ("Kajaani" if c == "kajaani" else "Vaala"), "VHS-C, käsin kirjoitettu tarra: GETAWAY."])
	return out


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("rikos_getaway", "tila", {"kamera": 1 if kamera else 0, "teline": 1 if teline else 0, "valeasu": 1 if valeasu else 0,
		"asennettu": 1 if asennettu else 0, "yritykset": yritykset})
	cfg.set_value("rikos_getaway", "kasetit", kasetit)


func load_from(cfg: ConfigFile) -> void:
	var d := _ints(cfg.get_value("rikos_getaway", "tila", {}))
	kamera = d.get("kamera", 0) == 1
	teline = d.get("teline", 0) == 1
	valeasu = d.get("valeasu", 0) == 1
	asennettu = d.get("asennettu", 0) == 1
	yritykset = d.get("yritykset", 0)
	kasetit = cfg.get_value("rikos_getaway", "kasetit", {})


# --- Testi: --scene=getaway -----------------------------------------------------------------------------------------

var _vikoja := 0


func _vika(t: String) -> void:
	_vikoja += 1
	print("TESTI VIKA getaway: " + t)


func _tf(n: int) -> void:
	for i in n:
		await game.get_tree().process_frame


func _kuva(suffix: String) -> void:
	var path := "user://getaway%s.png" % suffix
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			path = a.substr(7).replace(".png", "%s.png" % suffix)
	var otossa := kuvaamassa()  # etsin kuvataan HUDin kanssa (--nohud): päällekkäisyydet näkyvät (V-745)
	game._testi_hud = otossa
	if otossa:
		game._hud.visible = true
		await game.get_tree().process_frame
	await game.get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").kuva(game, path)
	game._testi_hud = false
	print("GETAWAY kuva " + path)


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


func _nollaa() -> void:
	kamera = false
	teline = false
	valeasu = false
	asennettu = false
	kasetit = {}
	yritykset = 0
	for f in ["getaway_kimmo", "getaway_reiska", "getaway_asennus", "getaway_rec", "getaway_peitossa", "getaway_kiinni_kajaani",
			"getaway_kiinni_vaala", "getaway_kasetti_kajaani", "getaway_kasetti_vaala"]:
		game.tilat.firsts.erase(f)


## Testiajo: mopo siirretään tarkastuspisteeltä toiselle (ajoa ei simuloida), välissä ruutuja; poliisin kohta
## ohitetaan reittiä pitkin. kuvat: [pisteen indeksi, nimi].
func _aja_reitti(mp: Node3D, world: Node3D, kuvat := {}) -> void:
	var reitti: Array = _kuvaus.reitti
	var pisteet: Array = _kuvaus.pisteet
	var prev := 0
	for n in pisteet.size():
		if _kuvaus.is_empty():
			return
		var pi: int = pisteet[n]
		for i in range(prev, pi + 1, 6):
			if _kuvaus.is_empty():
				return
			var p: Vector3 = reitti[i]
			if kuvat.has(n) and p.distance_to(reitti[pi]) < 30.0:
				break  # kuvaa varten pysähdytään ennen rengasta
			var nx: Vector3 = reitti[mini(i + 1, reitti.size() - 1)]
			mp.global_position = world.to_global(p + Vector3(0, 0.6, 0))
			if nx.distance_to(p) > 0.1:
				mp.rotation.y = B.yaw_to(nx - p)
			mp.set("speed", 18.0)
			await _tf(1)
		if kuvat.has(n):
			# Ajokamera ehtii perään: pysähdytään hetkeksi ajosuuntaan n. 25 m ennen tarkastuspistettä (rengas edessä).
			var bi := pi
			while bi > prev and (reitti[bi] as Vector3).distance_to(reitti[pi]) < 25.0:
				bi -= 1
			var back: Vector3 = reitti[bi]
			mp.global_position = world.to_global(back + Vector3(0, 0.6, 0))
			mp.rotation.y = B.yaw_to((reitti[mini(bi + 2, pi)] as Vector3) - back)
			mp.set("speed", 0.0)
			await _tf(30)
			await _kuva(kuvat[n])
		mp.global_position = world.to_global((reitti[pi] as Vector3) + Vector3(0, 0.6, 0))
		await _tf(3)
		prev = pi


## Oton jälkeinen video: alkaa itsestään, kuva tulee nauhan kamerasta, mopo on piilossa ja ohjaus pois; lopuksi kaikki
## palaa. Kuvat nimiruudusta, ajosta ja poliisin kohdalta.
func _testi_video(mp: Node3D, nimi: String) -> void:
	if not katsomassa():
		_vika("video ei alkanut oton jälkeen (nauhalla %d näytettä)" % _nauha.size())
		return
	print("GETAWAY video: nauhalla %d näytettä, kesto %.1f s, nopeus %.2fx" % [_nauha.size(), float(_toisto.kesto), float(_toisto.k)])
	var nn := 0
	while katsomassa() and float(_toisto.t) + VIDEO_ALKU < 0.68 and nn < 600:
		await _tf(1)
		nn += 1
	await _kuva(nimi + "a_video_isku")
	while katsomassa() and float(_toisto.t) + VIDEO_ALKU < 2.6 and nn < 1200:
		await _tf(1)
		nn += 1
	await _kuva(nimi + "b_video_nimi")
	if game.get_viewport().get_camera_3d() != _toisto.cam:
		_vika("videon kamera ei ole käytössä")
	if mp.visible or mp.get("controls_enabled") or not game.cutscene.busy:
		_vika("mopo näkyy tai ohjaus on päällä videon aikana")
	var n := 0
	while katsomassa() and float(_toisto.t) < 0.6 and n < 600:
		await _tf(1)
		n += 1
	if katsomassa():
		await _kuva(nimi + "c_video_ajo")
	n = 0
	while katsomassa() and not _toisto.cop_ohi and n < 4000:
		await _tf(1)
		n += 1
	if katsomassa():
		await _tf(6)
		await _kuva(nimi + "d_video_poliisi")
	else:
		_vika("video loppui ennen poliisia")
	n = 0
	while katsomassa() and n < 6000:
		await _tf(1)
		n += 1
	await _tf(3)
	if katsomassa():
		_vika("video ei loppunut")
		_toisto_loppu(true)
	if not mp.visible or not mp.get("controls_enabled") or game.cutscene.busy or not mp.is_physics_processing():
		_vika("mopo, ohjaus tai välianimaation tila ei palannut videon jälkeen")
	var cam: Camera3D = game.get_viewport().get_camera_3d()
	if cam == null or not mp.is_ancestor_of(cam):
		_vika("kamera ei palannut mopolle videon jälkeen")
	print("GETAWAY video loppui, viesti '%s'" % game._msg.text.left(60))
	await _kuva(nimi + "e_video_jalkeen")


## Reitti kulkee eteenpäin: ei käännöksiä takaisin (yli 120 astetta), ei samaa kohtaa kahdesti, ja koko matka on ajettavaa (V-746).
func _reitti_ehja(k: Node3D) -> void:
	var rt: Array = _k.reitti
	var matka := 0.0
	var huonot := 0
	for i in range(1, rt.size()):
		var a: Vector3 = rt[i - 1]
		var b: Vector3 = rt[i]
		matka += a.distance_to(b)
		if i + 1 < rt.size():
			var u := Vector2(b.x - a.x, b.z - a.z)
			var v := Vector2(rt[i + 1].x - b.x, rt[i + 1].z - b.z)
			if absf(u.angle_to(v)) > deg_to_rad(120.0):
				_vika("reitti kääntyy takaisin %s" % b.round())
		for j in range(0, i - 1):
			if (rt[j] as Vector3).distance_to(b) < 3.0:
				_vika("reitti käy kahdesti kohdassa %s" % b.round())
		for s in int(a.distance_to(b) / 2.0) + 1:
			var q := a.move_toward(b, s * 2.0)
			if not k.drivable(q.x, q.z):
				huonot += 1
				if huonot <= 5:
					print("GETAWAY reitti ei ajettavaa %s" % q.round())
	print("GETAWAY reitti %d m, ei ajettavia näytteitä %d" % [matka, huonot])
	if huonot > 0:
		_vika("reitillä %d kohtaa, joissa ei voi ajaa" % huonot)


## Etsimen aikana muu HUD on piilossa ja vihjerivi tyhjä, pienoiskartassa reitti; oton jälkeen kaikki palaa (V-745).
func _hud_testi(nimi: String, otto: bool, kartta: bool) -> void:
	var a: float = game._stat_bars.modulate.a
	var c: float = game._clock_hud.modulate.a
	var m: float = game._minimap.modulate.a
	print("GETAWAY HUD %s: palkit %.0f, kello %.0f, kartta %.0f, vihje '%s'" % [nimi, a, c, m, game._hint_bar._text])
	var odotus := 0.0 if otto else 1.0
	if a != odotus or c != odotus or m != (1.0 if kartta or not otto else 0.0) or (otto and game._hint_bar._text != ""):
		_vika("HUD väärin: " + nimi)


func testi(arg: String) -> void:
	_vikoja = 0
	var tw := 0
	while (game.cutscene.busy or game.state != "ulkona") and tw < 600:
		await game.get_tree().process_frame
		tw += 1
	_nollaa()
	var money0: float = game.money
	if arg.begins_with("ajo"):
		await _testi_ajo(arg == "ajo_vaala")
		game.money = money0
		print("GETAWAY valmis, vikoja %d" % _vikoja)
		return
	if arg == "vaala":
		await _testi_vaala()
		game.money = money0
		print("GETAWAY valmis, vikoja %d" % _vikoja)
		return
	game.money = 200.0
	game.clock_min = 12.0 * 60.0
	game._ensure_kajaani()
	game.kajaani.ensure_built()
	game._enter_kajaani()
	await _tf(40)
	var k: Node3D = game.kajaani
	if _k.is_empty():
		_vika("Kajaanin osaa ei rakennettu")
		return
	var kimmo: Node3D = _k.kimmo
	var aili: Node3D = _k.aili
	print("GETAWAY koju %s, Aili %s, reitti %d pistettä, lähtö %s" % [kimmo.position.round(), aili.position.round(), (_k.reitti as Array).size(), (_k.lahto as Vector3).round()])
	var kf := kimmo.global_basis.z * -1.0
	await _lahikuva("_01_koju", kimmo.global_position + kf * 5.5 + Vector3(0, 2.2, 0) + kimmo.global_basis.x * 2.0, kimmo.global_position + Vector3(0, 1.2, 0) - kf * 0.6, 50.0)
	var kn: Node3D = _k.koju
	await _lahikuva("_01b_kojun_tavarat", kn.global_transform * Vector3(0.5, 1.75, 1.75), kn.global_transform * Vector3(0.0, 0.98, 0.30), 58.0)
	await _lahikuva("_01c_koju_edesta", kn.global_transform * Vector3(-1.6, 1.75, 4.6), kn.global_transform * Vector3(0, 1.45, 0.2), 48.0)
	var kp: Node3D = (_k.poyta_tavarat as Node3D).get_parent()
	await _lahikuva("_01d_kirppis", kp.global_transform * Vector3(-0.8, 1.6, 2.6), kp.global_transform * Vector3(0, 0.75, 0), 42.0)
	await _lahikuva("_01e_kirppiksen_tavarat", kp.global_transform * Vector3(-0.15, 1.45, 1.05), kp.global_transform * Vector3(-0.02, 0.80, 0.05), 60.0)
	var Asento: GDScript = load("res://tools/testit/asento.gd")
	var lapi: int = Asento.solids(kimmo, k, 2.0) + Asento.solids(aili, k, 2.0)
	print("GETAWAY läpimenot Kajaani %d" % lapi)
	if lapi > 0:
		_vika("läpimenoja %d" % lapi)
	_reitti_ehja(k)
	_hud_testi("ennen", false, true)
	# Ostokset puheella.
	k.walker.position = kimmo.position + Vector3(kf.x, 0, kf.z) * 1.6 + Vector3(0, 0.3, 0)
	await _tf(6)
	game._talk_open("videokimmo", kimmo)
	await _tf(3)
	game._talk_choose("ga_kamera")
	await _tf(2)
	game._talk_choose("ga_teline")
	await _tf(2)
	game._talk_box.close()
	game._talk_open("kirppisaili", aili)
	await _tf(3)
	game._talk_choose("ga_valeasu")
	await _tf(2)
	game._talk_box.close()
	print("GETAWAY ostot: kamera %s teline %s valeasu %s, rahaa %.0f" % [kamera, teline, valeasu, game.money])
	if not (kamera and teline and valeasu) or absf(game.money - (200.0 - HINTA_KAMERA - HINTA_TELINE - HINTA_VALEASU)) > 0.01:
		_vika("ostot eivät onnistuneet")
	# Asennus mopon vieressä.
	var lahto: Vector3 = _k.lahto
	k.mopo.position = lahto + Vector3(0, 0.6, 0) - Vector3(6, 0, 0)
	k.walker.position = k.mopo.position + Vector3(0, 0, 1.4)
	await _tf(8)
	print("GETAWAY asennusvihje '%s'" % game._hint.text)
	if not game._hint.text.contains("Asenna"):
		_vika("asennusvihje puuttuu")
	await asenna()
	await _tf(4)
	if not asennettu or not k.mopo.has_kamera():
		_vika("kamera ei asentunut")
	var mg: Vector3 = k.mopo.global_position
	await _lahikuva("_02_kamera_mopossa", mg + k.mopo.global_basis.x * 1.0 - k.mopo.global_basis.z * 1.2 + Vector3(0, 1.4, 0), mg + Vector3(0, 1.05, 0) - k.mopo.global_basis.z * 0.45, 35.0)
	await _lahikuva("_02b_lahtomerkki", kn.get_parent().global_transform * (_k.lahto as Vector3) + Vector3(2.5, 1.6, 5.0), kn.get_parent().global_transform * (_k.lahto as Vector3) + Vector3(0, 0.3, 0), 50.0)
	# Selkään ja lähtöön.
	k._mopo_on()
	k.mopo.position = lahto + Vector3(0, 0.6, 0)
	await _tf(10)
	print("GETAWAY lähtövihje '%s'" % game._hint.text)
	if not game._hint.text.contains("REC"):
		_vika("lähtövihje puuttuu")
	aloita("kajaani")
	await _tf(5)
	await _tf(20)
	await _kuva("_03_selfie")
	_hud_testi("lähtölaskenta", true, true)
	var mr: Vector3 = k.mopo.global_position
	await _lahikuva("_04_valeasu", mr - k.mopo.global_basis.z * 1.3 + Vector3(0, 1.65, 0) + k.mopo.global_basis.x * 0.4, mr + Vector3(0, 1.6, 0), 25.0)
	var cop: Node3D = _kuvaus.cop
	var cg := cop.global_position
	await _lahikuva("_05_partio", cg - cop.global_basis.z * 7.0 + Vector3(0, 2.0, 0) + cop.global_basis.x * 3.0, cg + Vector3(0, 1.0, 0), 50.0)
	await _lahikuva("_05_partio_lahi", cg - cop.global_basis.z * 1.7 + Vector3(0, 1.72, 0) + cop.global_basis.x * 0.7, cg + Vector3(0, 1.62, 0), 30.0)
	_kuvaus.t = 0.0
	var mid: int = int((_kuvaus.pisteet as Array).size() / 2)
	await _aja_reitti(k.mopo, k, {1: "_06_rec", mid: "_07_poliisi_ohi"})
	await _tf(4)
	await _testi_video(k.mopo, "_07")
	await _tf(3)
	_hud_testi("jälkeen", false, true)
	print("GETAWAY kajaani: kasetit %s, maine %.0f, rahaa %.0f" % [kasetit, game.maine, game.money])
	if not kasetit.has("kajaani") or kuvaamassa():
		_vika("Kajaanin otto ei valmistunut")
	if not game.endings.counts.has("getaway_kajaani"):
		_vika("legenda puuttuu")
	# Ilman valeasua poliisi tunnistaa.
	valeasu = false
	var raha1: float = game.money
	aloita("kajaani")
	_kuvaus.t = 0.0
	var cop2: Node3D = _kuvaus.cop
	await _aja_reitti(k.mopo, k, {})
	print("GETAWAY ilman valeasua: kuvaamassa %s, asennettu %s, sakko %.0f" % [kuvaamassa(), asennettu, raha1 - game.money])
	if kuvaamassa() or asennettu or absf(raha1 - game.money - SAKKO) > 0.01:
		_vika("poliisi ei tunnistanut ilman valeasua")
	if is_instance_valid(cop2):
		var c2 := cop2.global_position
		await _lahikuva("_08_kiinni", c2 - cop2.global_basis.z * 3.5 + Vector3(0, 1.8, 0) + cop2.global_basis.x * 1.2, c2 + Vector3(0, 1.4, 0), 45.0)
	# Otto keskeytyy lähtölaskennassa (mopolta nousu): selfiekamera pois ja kamera kävelijälle (V-140).
	asennettu = true
	valeasu = true
	k.mopo.set_kamera(true, false)
	if not k.riding:
		k._mopo_on()
	k.mopo.position = lahto + Vector3(0, 0.6, 0)
	await _tf(6)
	aloita("kajaani")
	await _tf(3)
	var selfie: Camera3D = _kuvaus.get("selfie")
	if selfie == null or game.get_viewport().get_camera_3d() != selfie:
		_vika("lähtölaskennan selfiekamera ei ole käytössä")
	k._mopo_off(false)
	await _tf(4)
	var cam_nyt: Camera3D = game.get_viewport().get_camera_3d()
	print("GETAWAY keskeytys lähtölaskennassa: kuvaamassa %s, selfie elossa %s, kamera %s" % [kuvaamassa(), is_instance_valid(selfie),
		cam_nyt.get_path() if cam_nyt != null else NodePath("")])
	if kuvaamassa():
		_vika("otto ei katkennut, kun mopolta noustiin lähtölaskennassa")
	if is_instance_valid(selfie) or cam_nyt == null or not (k.walker as Node).is_ancestor_of(cam_nyt):
		_vika("kamera ei palannut kävelijälle keskeytyksen jälkeen")
	if _ui != null:
		_vika("REC-käyttöliittymä jäi näkyviin")
	await _kuva("_09_keskeytys")
	# Vahti: pelaaja ei ole enää oton kaupungissa (sisätila, juna) -> otto siivotaan.
	k._mopo_on()
	k.mopo.position = lahto + Vector3(0, 0.6, 0)
	await _tf(6)
	aloita("kajaani")
	await _tf(3)
	vahti()
	if not kuvaamassa():
		_vika("vahti katkaisi oton, vaikka pelaaja on Kajaanissa")
	var renkaat: Array = _kuvaus.get("renkaat", [])
	var tila0: String = game.state
	game.state = "in_linja"
	vahti()
	game.state = tila0
	await _tf(3)
	var rengas_elossa := false
	for r in renkaat:
		rengas_elossa = rengas_elossa or is_instance_valid(r)
	print("GETAWAY vahti: kuvaamassa %s, renkaita elossa %s, viesti '%s'" % [kuvaamassa(), rengas_elossa, game._msg.text])
	if kuvaamassa() or rengas_elossa or _ui != null:
		_vika("vahti ei siivonnut ottoa, kun tila vaihtui")
	k._mopo_off(false)
	await _tf(3)
	var cfg := ConfigFile.new()
	save_to(cfg)
	kasetit = {}
	load_from(cfg)
	if not kasetit.has("kajaani"):
		_vika("tallennus ei säilynyt")
	game.money = money0
	print("GETAWAY valmis, vikoja %d" % _vikoja)


## Koko otto oikealla ajolla: mopoa ohjataan automaattiohjauksella (mopo.gd autopilot: kaasu ja ohjaus fysiikan läpi)
## reittiä pitkin, sitten video katsotaan loppuun. Ajetaan `aja.sh --video scene getaway_ajo` (tai getaway_ajo_vaala):
## tuloksena video siitä, miltä otto ja sen jälkeinen nauha näyttävät pelatessa.
func _testi_ajo(vaala: bool) -> void:
	game.money = 100.0
	game.clock_min = 12.0 * 60.0
	kamera = true
	teline = true
	valeasu = true
	asennettu = true
	var kaupunki := "vaala" if vaala else "kajaani"
	var world: Node3D
	var mp: Node3D
	if vaala:
		game.mokki.ensure_built()
		game._start_mopo()
		await _tf(20)
		var mt: Node3D = game.mopo_trip
		world = mt.vaala
		mp = mt.mopo
		var door: Dictionary = {}
		for d in world.doors:
			if d.id == "kmarket":
				door = d
		mt.siirra("vaala", (door.pos as Vector3) + (door.out as Vector3) * 9.0, 0.0)
		await _tf(40)
		if _v.is_empty():
			_vika("Vaalan osaa ei rakennettu")
			return
		mt.siirra("vaala", world.to_global(_v.lahto), 0.0)
	else:
		game._ensure_kajaani()
		game.kajaani.ensure_built()
		game._enter_kajaani()
		await _tf(40)
		world = game.kajaani
		mp = world.mopo
		if _k.is_empty():
			_vika("Kajaanin osaa ei rakennettu")
			return
		world._mopo_on()
		mp.position = (_k.lahto as Vector3) + Vector3(0, 0.6, 0)
	var reitti: Array = (_v if vaala else _k).reitti
	var suunta: Vector3 = world.to_global(reitti[mini(4, reitti.size() - 1)]) - world.to_global(reitti[0])
	# Mopo pidetään lähtöpaikalla, kunnes maan törmäyspinta on ladattu sen alle (Vaalassa pinta rakentuu siirron jälkeen
	# usean ruudun aikana: ilman tätä mopo putosi maan läpi).
	var lahto_g: Vector3 = world.to_global((reitti[0] as Vector3) + Vector3(0, 0.6, 0))
	for n in 400:
		mp.global_position = lahto_g
		mp.global_rotation.y = B.yaw_to(suunta)
		mp.set("velocity", Vector3.ZERO)
		mp.set("speed", 0.0)
		await game.get_tree().physics_frame
		var q := PhysicsRayQueryParameters3D.create(lahto_g + Vector3(0, 1.0, 0), lahto_g - Vector3(0, 4.0, 0))
		q.exclude = [mp.get_rid()]
		if n > 30 and not mp.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			print("GETAWAY ajo: maa lähtöpaikan alla %d ruudun jälkeen" % n)
			break
	await _tf(20)
	aloita(kaupunki)
	if not kuvaamassa():
		_vika("otto ei alkanut")
		return
	var pituus: float = _kuvaus.pituus
	var i := 0
	var ruutuja := 0
	var jumi := 0.0
	var jumi_p := Vector3.INF
	while kuvaamassa() and ruutuja < 30000:
		var dt: float = game.get_process_delta_time()
		ruutuja += 1
		if float(_kuvaus.t) < 0.0:
			mp.set("autopilot", Vector2(0, 0))
			await _tf(1)
			continue
		var p: Vector3 = world.to_local(mp.global_position)
		# Lähin reittipiste eteenpäin ja kohde n. 6 + 0,45 v m edessä.
		while i < reitti.size() - 1 and Vector2(p.x - reitti[i + 1].x, p.z - reitti[i + 1].z).length() < Vector2(p.x - reitti[i].x, p.z - reitti[i].z).length() + 0.5:
			i += 1
		var v: float = absf(float(mp.get("speed")))
		var j := i
		var acc := 0.0
		while j < reitti.size() - 1 and acc < 6.0 + v * 0.45:
			acc += (reitti[j] as Vector3).distance_to(reitti[j + 1])
			j += 1
		var j2 := j
		var acc2 := acc
		while j2 < reitti.size() - 1 and acc2 < 16.0 + v * 1.8:
			acc2 += (reitti[j2] as Vector3).distance_to(reitti[j2 + 1])
			j2 += 1
		var fwd := -mp.global_basis.z
		fwd.y = 0.0
		var dir: Vector3 = world.to_global(reitti[j]) - mp.global_position
		dir.y = 0.0
		var err := atan2(fwd.cross(dir).y, fwd.dot(dir))
		var kauas: Vector3 = world.to_global(reitti[j2]) - mp.global_position
		kauas.y = 0.0
		var mutka := absf(atan2(fwd.cross(kauas).y, fwd.dot(kauas)))
		var vmax := clampf(16.5 - mutka * 16.0, 5.0, 16.5)
		# Väistö: säteet eteen vasemmalle ja oikealle (pysäköidyt autot, liikenne, tolpat); lähempi osuma työntää pois.
		var vaisto := 0.0
		var tila := mp.get_world_3d().direct_space_state
		var osumat := [99.0, 99.0, 99.0]
		for si in 3:
			var kulma: float = [0.38, 0.0, -0.38][si]
			var sd := fwd.normalized().rotated(Vector3.UP, kulma)
			var q := PhysicsRayQueryParameters3D.create(mp.global_position + Vector3(0, 0.7, 0), mp.global_position + Vector3(0, 0.7, 0) + sd * (5.0 + v * 0.5))
			q.exclude = [mp.get_rid()]
			var hit := tila.intersect_ray(q)
			if not hit.is_empty():
				osumat[si] = mp.global_position.distance_to(hit.position)
		if osumat[0] < 90.0 or osumat[2] < 90.0 or osumat[1] < 90.0:
			vaisto = clampf((osumat[0] - osumat[2]) * 0.25, -1.0, 1.0) if osumat[0] != osumat[2] else 0.6
			if osumat[1] < 4.0:
				vmax = minf(vmax, 4.0)
		var kaasu := 1.0 if v < vmax else (-1.0 if v > vmax + 1.5 else 0.0)
		mp.set("autopilot", Vector2(kaasu, clampf(err * 3.0 + vaisto, -1.0, 1.0)))
		# Jumissa (ei edetä 2 m kahdessa sekunnissa): peruutus pois esteestä keula reittiin päin.
		jumi += dt
		if jumi >= 2.0:
			if p.distance_to(jumi_p) < 2.0:
				for n in 40:
					mp.set("autopilot", Vector2(-1.0, -signf(err) if absf(err) > 0.15 else (1.0 if osumat[0] < osumat[2] else -1.0)))
					await _tf(1)
			jumi = 0.0
			jumi_p = p
		await _tf(1)
	mp.set("autopilot", Vector2.INF)
	print("GETAWAY ajo %s: reitti %d m, kasetti %s, nauhalla %d näytettä (%.0f s), katsomassa %s, viesti '%s'" % [kaupunki, int(pituus),
		kasetit.has(kaupunki), _nauha.size(), float(_nauha[_nauha.size() - 1][0]) if not _nauha.is_empty() else 0.0, katsomassa(),
		game._msg.text.left(70)])
	if not kasetit.has(kaupunki):
		_vika("otto ei valmistunut oikealla ajolla")
		return
	if not katsomassa():
		_vika("video ei alkanut")
		return
	print("GETAWAY video: kesto %.1f s, nopeus %.2fx" % [float(_toisto.kesto), float(_toisto.k)])
	ruutuja = 0
	while katsomassa() and ruutuja < 6000:
		await _tf(1)
		ruutuja += 1
	if katsomassa():
		_vika("video ei loppunut")
	var loppu := 0.0
	while loppu < 5.0:  # viesti ja legenda näkyviin
		loppu += game.get_process_delta_time()
		await _tf(1)


## Vaala: Reiska (teline ja valeasu), kamera kuin Kajaanista ostettuna, asennus ja otto Vaalantiellä.
func _testi_vaala() -> void:
	kamera = true
	game.money = 50.0
	game.clock_min = 12.0 * 60.0
	game.mokki.ensure_built()
	game._start_mopo()
	await _tf(20)
	var mt: Node3D = game.mopo_trip
	var vl: Node3D = mt.vaala
	var door: Dictionary = {}
	for d in vl.doors:
		if d.id == "kmarket":
			door = d
	mt.siirra("vaala", (door.pos as Vector3) + (door.out as Vector3) * 9.0, 0.0)
	await _tf(40)
	if _v.is_empty():
		_vika("Vaalan osaa ei rakennettu")
		return
	var reiska: Node3D = _v.reiska
	var rg := reiska.global_position
	await _lahikuva("_09_reiska", rg - reiska.global_basis.z * 4.0 + Vector3(0, 1.8, 0) + reiska.global_basis.x * 1.5, rg + Vector3(0, 1.1, 0), 50.0)
	await _lahikuva("_09b_tyopukki", rg - reiska.global_basis.z * 1.9 + Vector3(0, 1.65, 0) + reiska.global_basis.x * 0.9, rg + reiska.global_basis.x * 1.15 - reiska.global_basis.z * 0.35 + Vector3(0, 0.72, 0), 50.0)
	var Asento: GDScript = load("res://tools/testit/asento.gd")
	var lapi: int = Asento.solids(reiska, vl, 2.0)
	print("GETAWAY läpimenot Vaala %d" % lapi)
	if lapi > 0:
		_vika("läpimenoja %d" % lapi)
	game._talk_open("reiska", reiska)
	await _tf(3)
	game._talk_choose("ga_reiska_teline")
	await _tf(2)
	game._talk_choose("ga_reiska_lasit")
	await _tf(2)
	game._talk_box.close()
	if not (teline and valeasu):
		_vika("Reiska ei antanut telinettä tai valeasua")
	await asenna()
	print("GETAWAY vaala: reitti %d pistettä, lähtö %s" % [(_v.reitti as Array).size(), (_v.lahto as Vector3).round()])
	mt.siirra("vaala", vl.to_global(_v.lahto), 0.0)
	await _tf(20)
	aloita("vaala")
	_kuvaus.t = 0.0
	await _aja_reitti(mt.mopo, vl, {1: "_10_vaala_rec", int((_kuvaus.pisteet as Array).size() / 2): "_11_vaala_poliisi"})
	await _tf(4)
	await _testi_video(mt.mopo, "_12_vaala")
	print("GETAWAY vaala: kasetit %s, maine %.0f" % [kasetit, game.maine])
	if not kasetit.has("vaala"):
		_vika("Vaalan otto ei valmistunut")
