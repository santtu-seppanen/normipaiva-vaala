extends "res://scripts/rikos/osa.gd"
## Paikallinen VHS-kuuluisuus (#103): getaway-kameralla (rikos/getaway.gd) kuvataan temppuvideoita, ja kasetti kiertää
## Vaalasta Kajaaniin.
## 1. Kamera ja asu: Reiska (K-marketin piha) ehdottaa temppuja vasta, kun pelaajalla on Kimmon videokamera. Jokaiseen
##    temppuun tarvitaan temppuasuksi hupihattu (hatut.gd, ostetaan Ailin kirppispöydästä); tempun oma hattu antaa
##    lisärepliikin.
## 2. Temput Vaalassa: T1 Mummoslalom (mopolla K-marketin penkin mummojen editse niin lujaa, että karkit lentää, ilman
##    osumaa ja rollaattorimummon kepin ulottuville menemättä; Reiska kuvaa), T2 Laiturihyppy (lavan venelaiturin päästä
##    juosten Oulujärveen, Väli viimeisellä 1,2 metrillä; Reiska kuvaa laiturin T-päästä), T3 Ritarikiihdytys
##    (Zabukin mopopoikien kiihdytys Pakoputki-Peteä vastaan ilman panosta, Tunturi-Jani kuvaa maalilta).
##    T5 Kaljakorikeinu (#110): tasapainoilu kaljakoripinon päällä lavan venelaiturilla, pino kasvaa 3:sta 7 koriin.
##    T6 Ostoskärryralli (#110, temppu_karry.gd): ostoskärryssä istuen tötsäporttien läpi K-marketin pihalla.
##    T8 Patsaan hatutus (#110, temppu_patsas.gd): Kajaanissa Lönnrotin patsaalle liikennetötsä päähän konstaapelin
##    katseiden välissä (Kimmo kuvaa, tarjolla Kimmon kopion jälkeen).
##    T9 Mopon keulinta (#110, temppu_keulinta.gd): keula ylhäällä Vaalantien suoralla, Tunturi-Jani kuvaa pientareelta. Sen jälkeen leviämisen porras 4 (lehti): Kimmo
##    kertoo Kainuun Sanomien toimittajan kysyneen kasetista, maine +1 kerran, ja torin mummoilla on uudet repliikit.
##    T10 Rullalautailu linnan raunioilla (#110, temppu_rulla.gd): Kajaanin Linnansillan jalkakäytävällä rullalaudalla
##    viiden esteen yli, hyppy (ollie) oikealla hetkellä (Kimmo kuvaa, tarjolla Kimmon kopion jälkeen).
## 3. Kuvaaja seisoo paikallaan videokamera silmillä ja kääntyy pelaajan perässä. Joka ruudussa tallennetaan kameran
##    asento ja zoom sekä pelaajan (ja vastustajan) paikka ja animaatio; onnistunut otto katsotaan heti VHS-toistona
##    getaway.gd:n toista()-funktiolla (nimiruutu "TEMPUT" ja tempun nimi). Fysiikkaa ei ajeta uudelleen.
## 4. Leviäminen (askel 0..3, maine +1 kustakin kerran): Reiska (ensimmäinen temppu), Hannu-Matti kopioi nauhan
##    Zabukin ovella, Zabukin mopopojat ovat nähneet sen (Aili Kajaanissa myös). Askeleen 2 jälkeen Kajaanin Kimmo ottaa
##    kopion kojuunsa ("Se on mennyt Seinäjoellekin"), ja torin mummot tunnistavat pelaajan. Askeleella 3 Kimmo tarjoaa
##    T4 Torin sankkorallin (getaway-reitti torilta tarkastuspisteineen, lyhyempi aika, ei partiota; Kimmo kuvaa
##    mopolla perästä): legendaarinen hetki "Paikallinen VHS-kuuluisuus" ja maine +2.
## Kuuluisuutta ei näytetä lukuna: se näkyy repliikeissä ja kaseteissa. Hahmot (Reiska, Tunturi-Jani, Hannu-Matti,
## torin mummot) ovat keksittyjä.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const HintBar := preload("res://scripts/hint_bar.gd")
const MopoRace := preload("res://scripts/mopo_race.gd")
const Karry := preload("res://scripts/rikos/temppu_karry.gd")
const TemppuPatsas := preload("res://scripts/rikos/temppu_patsas.gd")
const TemppuTynnyri := preload("res://scripts/rikos/temppu_tynnyri.gd")
const TemppuKeulinta := preload("res://scripts/rikos/temppu_keulinta.gd")
const TemppuRulla := preload("res://scripts/rikos/temppu_rulla.gd")

## id -> nimi, nimiruudun alaotsikko ja tempun oma hattu (Looks.hat alkaa tällä).
const TEMPUT := {
	"t1": {"nimi": "Mummoslalom", "ala": "M U M M O S L A L O M", "hattu": "sankko"},
	"t2": {"nimi": "Laiturihyppy", "ala": "L A I T U R I H Y P P Y", "hattu": "kaljakypara"},
	"t3": {"nimi": "Ritarikiihdytys", "ala": "R I T A R I K I I H D Y T Y S", "hattu": "ritari12"},
	"t4": {"nimi": "Torin sankkoralli", "ala": "S A N K K O R A L L I", "hattu": "sankko"},
	"t5": {"nimi": "Kaljakorikeinu", "ala": "K A L J A K O R I K E I N U", "hattu": "kala"},
	"t6": {"nimi": "Ostoskärryralli", "ala": "O S T O S K Ä R R Y R A L L I", "hattu": "folio"},
	"t8": {"nimi": "Patsaan hatutus", "ala": "P A T S A A N   H A T U T U S", "hattu": "rambo"},
	"t7": {"nimi": "Tynnyrissä alas mäkeä", "ala": "T Y N N Y R I M Ä K I", "hattu": "kaljakypara"},
	"t9": {"nimi": "Mopon keulinta", "ala": "M O P O N   K E U L I N T A", "hattu": "sarvet"},
	"t10": {"nimi": "Rullalautailu", "ala": "R U L L A L A U T A I L U", "hattu": "sankko"},
}
const HATTU_RIVI := {
	"t1": "Reiska: \"Sankko päässä mummojen editte! Ne luuli, että ritarit hyökkää.\"",
	"t2": "Reiska: \"Kaljakypärä pysy päässä koko matkan. Tölkit kellu perässä!\"",
	"t3": "Tunturi-Jani: \"Ritarikypärä ja visiiri alhaalla. Pete ei kattonu ees sivulle.\"",
	"t4": "Kimmo: \"Sankko päässä torin poikki. Seinäjoella ne tekee samaa, mutta ei näin kovaa.\"",
	"t5": "Reiska: \"Kalahattu päässä korien päällä. Ahven katto ylhäältä koko järven.\"",
	"t6": "Reiska: \"Foliohattu kiilsi kärryssä ku tutka. Kake sano, ettei kassan hälytin ees piipannu.\"",
	"t8": "Kimmo: \"Rambo-peruukki päässä ja konstaapeli selän takana. Ensimmäinen veri, osa Kajaani.\"",
	"t7": "Sepi: \"Kaljakypärä pysy päässä koko mäen. Tölkit kolisi tynnyrin reunaan ku lehmänkello.\"",
	"t9": "Tunturi-Jani: \"Pappa-Tunturin sarvet päässä ja oikeat sarvet käsissä. Keula nousi ku hirvellä.\"",
	"t10": "Kimmo: \"Sankko päässä linnan raunioilla. Kypärä oli, mutta eihän sieltä raosta mitään nähny.\"",
}
const NAUHA_VALI := 0.05
const LAHTO := 3.0  # lähtölaskenta (s)
const KAMERA_AT := Vector3(0, -0.015, -0.27)  # videokameran keskikohta pääluusta silmien edessä (hahmon avaruus, -Z eteen);
## takapää 0,17 m pääluun edessä, kasvot eivät mene rungon sisään
const KAMERA_H := 0.11
const KAMERA_W := 0.085  # kameran rungon leveys: kämmenet kyljillä
const PALM_FWD := 0.06  # kämmenen keskikohta ranteen edessä
const PALM_GAP := 0.06  # ranne kameran pinnasta: mitattuna (_kamera_kosketus) 0,024:llä kämmen jäi 3 cm rungon sisään
const SORMET_ULOS := 0.15  # sormet kallistuvat hieman pinnasta poispäin (avoin käsi kaartuu kämmenen puolelle)
# T1 Mummoslalom.
const T1_AIKA := 15.0
const T1_KEPPI := 2.0  # rollaattorimummon kepin raja (mummot.gd SWING_DIST 1,5 + 0,5)
const T1_POIS := 22.0
# T2 Laiturihyppy: laskettu kaari laiturin kehyksessä (+Z järvelle), ei fysiikkamoottoria.
const T2_JUOKSU := 4.5  # m/s
const T2_VY := 3.0
const T2_G := 9.8
const T2_IKKUNA := 1.2  # hyppy viimeisellä 1,2 metrillä ennen reunaa
const T2_X := 0.4  # juoksulinja laiturin keskiviivasta (vene on +X-puolella, kuvaaja -X)
const TREAD_Y := -0.22  # Swim_Idle: juuri vedenpinnan alla (cutscene.gd TREAD_Y)
# T4 Torin sankkoralli.
const PISTE_R := 7.0

## T5 Kaljakorikeinu (#110): korit pinossa lavan venelaiturilla, pelaaja seisoo pinon päällä ja pitää sen pystyssä.
## Laiturin kehys kuten T2:ssa (+Z järvelle, +X = kuvassa oikea, kun Reiska kuvaa T-päästä juurelle päin). Pino on
## käänteinen heiluri: kallistus th (rad, + = +X), kulmanopeus om. Raja T5_RAJA, jonka yli pino kaatuu järveen.
const T5_KORI := Vector3(0.4, 0.27, 0.3)  # kaljakori: leveys, korkeus, syvyys
const T5_ALKU := 3
const T5_MAX := 7
const T5_VALI := 3.5  # s korien välillä (ja viimeisen korin päällä ennen kuin otto on purkissa)
const T5_NOSTO := 0.55  # s: hyppy, jonka aikana uusi kori lentää jalkojen alle
const T5_RAJA := 0.35
const T5_Z := 10.5  # pino T-pään juuresta laiturin juurelle päin (vene on kyljessä z 8–14: pino sen ohi)
const T5_OHJAUS := 3.0

const REISKA_VIHJE := "Kuule, sulla on se Kimmon kamera. Kuvataan temppuja! Mummojen editte mopolla, lavan laiturilta " + \
	"järveen, kaljakorien päällä keinuen tai Zabukin kiihdytys ritarikypärässä. Mutta asu pittää olla: joku hupihattu päähän."
const REISKA_ASKEL1 := "Reiska: \"Tää lähtee kiertoon. Zabukin ovella on Hannu-Matti, se kopioi nauhoja videokerholle.\""
const HANNU_HELLO := ["Hannu-Matti, Vaalan videokerho. Kopioin nauhoja kahella nauhurilla.", "Mitä sulla on? Häävideo? Ei kiinnosta.",
	"Oon nähny kaikki Van Dammet. Kahesti."]
const POJAT_ASKEL3 := "Se sun kasetti! Hannu-Matti näytti sen Zabukissa. Pete katto sen kolme kertaa ja sano, että hän olis hypänny pitemmälle."
const AILI_ASKEL3 := "Hei, sinähän se olet! Lapsenlapsi toi Vaalasta kasetin, jossa sinä hyppäät laiturilta kalja päässä. Nauroin, että tekarit lensi."
const KIMMO_KOPIO := "Kimmo: \"Temppuja? Anna tänne. Kopioin pari kymmentä ja myyn kojulla. Se on mennyt Seinäjoellekin, kuulin.\""
const KIMMO_T4 := "Nyt sulla on kysyntää. Yks juttu vielä: torilta Kauppakatua kirjastolle sankko päässä. Mää ajan perässä ja kuvaan."
const MUIJA_RIVIT := [["Tuo on se kasetin poika!", "Kato, se laiturihyppääjä!", "Meiän Erkkikin katto sen nauhan."],
	["Hullu mutta komia.", "Ilmanen elokuva, sanoi Kimmo.", "Tekeekö se tänäänkin jotain?"]]

var tehdyt := {}  # temppu -> päivä
var askel := 0  # kuuluisuus: 0 ei kukaan, 1 Reiska, 2 Hannu-Matin kopio, 3 Zabukin pojat ja Aili
var kasetti_vaala := false
var kasetti_kajaani := false
var kimmo_kopio := false
var kuullut := {}  # repliikki -> 1 (kerran sanottavat)
var sovittu := ""  # temppu, jota pelaaja on menossa tekemään ("" = ei mitään)
var lehti := false  # leviämisen porras 4 (#110): Kainuun Sanomien toimittaja kysyi kasetista Kimmolta (T8:n jälkeen), maine +1 kerran
var _patsas: RefCounted  # T8 Patsaan hatutus (temppu_patsas.gd)
var _rulla: RefCounted  # T10 Rullalautailu (temppu_rulla.gd)

var _v := {}  # Vaalan solmut
var _k := {}  # Kajaanin solmut
var _otto := {}  # käynnissä oleva otto
var _ui: CanvasLayer
var _ui_c: Control
var _keys: Control
var _toisto_roiske := {}  # toiston aikainen roiske: {t, at, tehty}
var hand_goal := {}  # kuvaajan kämmenten tavoitteet (testin rakomittaus): avain -> [ranne, sormet]
var _karry: RefCounted  # T6 Ostoskärryralli (temppu_karry.gd)
var _t7: RefCounted  # T7 Tynnyrissä alas mäkeä (temppu_tynnyri.gd, Neittävä)
var _keulinta: RefCounted  # T9 Mopon keulinta (temppu_keulinta.gd)


func _init() -> void:
	talkers = ["hannumatti", "reiska_laituri"]
	talkers.append("sepi")
	_t7 = TemppuTynnyri.new()
	_t7.t = self


## Temppujen apuoliot viittaavat takaisin tähän (t): silmukka puretaan (osa.gd vapauta).
func vapauta() -> void:
	_karry = null
	_t7 = null
	_patsas = null
	_keulinta = null
	_rulla = null


func _gw() -> Object:
	return game.rikos_osa("getaway")


func kuvaamassa() -> bool:
	return not _otto.is_empty()


## T6 Ostoskärryralli omassa tiedostossaan (temppu_karry.gd).
func _t6() -> RefCounted:
	if _karry == null:
		_karry = Karry.new(self)
	return _karry
func _t8() -> RefCounted:
	if _patsas == null:
		_patsas = TemppuPatsas.new(self)
	return _patsas
func _t9() -> RefCounted:
	if _keulinta == null:
		_keulinta = TemppuKeulinta.new(self)
	return _keulinta
func _t10() -> RefCounted:
	if _rulla == null:
		_rulla = TemppuRulla.new(self)
	return _rulla


## Pelaajalla on temppuasu: oma hupihattu päässä (hatut.gd).
func _asu() -> bool:
	return Looks.Hatut.LISTA.has(Looks.hat) and game.hatut_omat.has(Looks.hat)


func _oma_hattu(id: String) -> bool:
	return Looks.hat.begins_with(str(TEMPUT[id].hattu))


# --- Kuvaaja: videokamera silmillä molemmin käsin --------------------------------------------------------------------

## Videokamera (VHS-C, kuten Kimmon kojussa) kuvaajan käsiin: runko, objektiivi ja etsin. Kamera on hahmon lapsi,
## paikka lasketaan pääluusta (_kamera_asento).
func _anna_kamera(ch: Node3D) -> void:
	if ch.has_meta("temppukamera"):
		return
	var cam := Node3D.new()
	var musta := Color(0.08, 0.08, 0.09)
	B.mesh(cam, B.boxm(Vector3(KAMERA_W, KAMERA_H, 0.2)), Vector3.ZERO, musta)
	B.mesh(cam, B.boxm(Vector3(KAMERA_W + 0.004, 0.012, 0.19)), Vector3(0, 0.05, 0), Color(0.2, 0.2, 0.22))  # yläreunan kiilto
	B.mesh(cam, B.cyl(0.032, 0.036, 0.07, 14), Vector3(0, 0.01, -0.13), musta, Vector3(90, 0, 0))
	B.mesh(cam, B.cyl(0.026, 0.026, 0.004, 14), Vector3(0, 0.01, -0.166), Color(0.3, 0.42, 0.5), Vector3(90, 0, 0))
	B.mesh(cam, B.boxm(Vector3(0.03, 0.03, 0.03)), Vector3(-0.02, 0.04, 0.09), Color(0.12, 0.12, 0.13))  # etsin rungon takanurkassa
	B.mesh(cam, B.sphere(0.008, 8), Vector3(0.03, 0.04, -0.1), Color(1.0, 0.1, 0.08))  # REC-valo
	ch.add_child(cam)
	ch.set_meta("temppukamera", cam)
	_kamera_asento(ch)


## Kamera silmien eteen: oikea kämmen rungon oikealla kyljellä (hihnan alla), vasen kämmen rungon alla tukena
## (Pose.palm_on, vasen peilikuvana). Kutsutaan joka ruutu, kun kuvaaja kääntyy: kaikki lasketaan samasta pääluun pisteestä.
func _kamera_asento(ch: Node3D) -> void:
	var cam: Node3D = ch.get_meta("temppukamera", null)
	if cam == null or ch.get("skeleton") == null:
		return
	var at: Vector3 = ch.bone_position("Head") + KAMERA_AT
	cam.position = at
	cam.rotation = Vector3.ZERO
	var g := ch.to_global(at)
	var right: Vector3 = ch.global_basis.x.normalized()
	var fwd: Vector3 = -ch.global_basis.z.normalized()
	var up: Vector3 = ch.global_basis.y.normalized()
	_kasi(ch, "_r", g + right * (KAMERA_W / 2.0) - fwd * 0.03, -right, 1.0, (fwd * 0.8 + up * 0.6).normalized())
	_kasi(ch, "_l", g - up * (KAMERA_H / 2.0) - fwd * 0.02, up, -1.0, fwd)


## Kämmen pintaa vasten: sormet annettuun suuntaan kameran pintaa pitkin (oikea
## kyljellä eteen ja ylös hihnan alle, vasen rungon alla eteen), kyynärpää alhaalla, joten kyynärvarsi jatkaa sormia.
func _kasi(ch: Node3D, lr: String, contact: Vector3, into: Vector3, pole_side: float, fingers: Vector3) -> void:
	var inv := ch.global_basis.inverse()
	var key := str(ch.get_instance_id()) + lr
	var f := (fingers - into * fingers.dot(into)).normalized()
	f = (f - into * SORMET_ULOS).normalized()
	var n := into - f * into.dot(f)
	into = n.normalized() if n.length() > 0.3 else into
	var wrist := contact - f * PALM_FWD - into * PALM_GAP
	ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, ch.to_local(wrist),
		ch.bone_position("upperarm" + lr) + Vector3(pole_side * 0.45, -0.45, 0.1))
	ch.set_ik_orient("arm" + lr, Pose.palm_on(inv * f, inv * into, lr == "_l"), 1.0)
	ch.set_open_hand(lr, 1.0)
	hand_goal[key] = [wrist, f]


func _ota_kamera(ch: Node3D) -> void:
	if ch == null or not is_instance_valid(ch):
		return
	var cam: Variant = ch.get_meta("temppukamera", null)
	if cam != null and is_instance_valid(cam):
		(cam as Node).queue_free()
	ch.remove_meta("temppukamera")
	ch.clear_ik()
	for lr in ["_r", "_l"]:
		hand_goal.erase(str(ch.get_instance_id()) + lr)
		ch.set_open_hand(lr, 0.0)


## Kuvaaja kääntyy kohteeseen (koko keho, -Z = kasvot) ja kamera seuraa: [kameran Transform3D maailmassa, fov].
## Zoom: kohde (n. 1,5 m) pysyy kuvassa n. 150 px:n kokoisena, fov 6°..60° (VHS-C-kameran zoom n. 10x).
## puoli = kuvan puolikorkeus kohteen etäisyydellä (m).
func _kuvaaja_kamera(ku: Node3D, kohde: Vector3, dt: float, puoli := 3.5) -> Array:
	var d := kohde - ku.global_position
	d.y = 0.0
	if d.length() > 0.3:
		var want := B.yaw_to(d) - (ku.get_parent() as Node3D).global_rotation.y
		ku.rotation.y = lerp_angle(ku.rotation.y, want, minf(1.0, 7.0 * dt))
	_kamera_asento(ku)
	var cam: Node3D = ku.get_meta("temppukamera", null)
	var o: Vector3 = cam.to_global(Vector3(0, 0.01, -0.2)) if cam != null else ku.global_position + Vector3(0, 1.6, 0)
	var dir := kohde - o
	var dist := maxf(dir.length(), 0.5)
	var fov := clampf(rad_to_deg(2.0 * atan(puoli / dist)), 6.0, 60.0)
	return [Transform3D(Basis.looking_at(dir.normalized(), Vector3.UP), o), fov]


func _kuvaaja(parent: Node3D, look: Dictionary, p: Vector3, face: Vector3) -> Node3D:
	var ch := Looks.make(parent, look)
	ch.global_position = p
	ch.rotation.y = B.yaw_to(face) - parent.global_rotation.y
	ch.play("Idle", 0.0)
	return ch


# --- Vaala ---------------------------------------------------------------------------------------------------------

func _v_rakenna(vl: Node3D) -> void:
	var root := Node3D.new()
	root.name = "Temput"
	vl.add_child(root)
	_v = {"root": root, "vl": vl}
	# Hannu-Matti Zabukin oven pielessä (ovivihjeen säteen ulkopuolella).
	for d in vl.doors:
		if d.id == "zabuki":
			var out: Vector3 = (d.out as Vector3).normalized()
			var side := out.cross(Vector3.UP).normalized()
			var hp: Vector3 = (d.pos as Vector3) + out * 6.0 + side * 5.0
			hp.y = vl.h(hp.x, hp.z) + 0.1
			var hm := Looks.make(root, {"shirt": Color(0.3, 0.3, 0.32), "pants": Color(0.2, 0.22, 0.3), "jeans": true, "shoes": Color(0.9, 0.9, 0.9),
				"shoe": "lenkkari", "hair": "Hair_Long", "hair_color": Color(0.2, 0.15, 0.1), "glasses": true, "height": 1.74, "bulk": -0.6})
			hm.position = hp
			hm.rotation.y = B.yaw_to(-side)
			hm.play("Idle", 0.0)
			hm.set_meta("kupla", B.bubble(hm, Vector3(0, 1.95, 0), Color.WHITE, 0.7))
			_v["hannu"] = hm
	# T1: lähtötötsät K-marketin pihalla mummojen penkin sivulla.
	var m: Node3D = vl.mummot
	if m != null:
		var f: Vector3 = vl.kmarket_face.normalized()
		var x := m.basis.x.normalized()  # +X = rollaattorimummon puoli
		var s := m.position + f * 7.0 - x * 20.0
		s.y = vl.h(s.x, s.z) + 0.1
		_v["t1_lahto"] = s
		_v["t1_maali"] = m.position + f * 7.0 + x * 24.0
		_v["t1_ohi"] = m.position + f * 3.2
		_v["t1_merkki"] = _totsat(root, s, x)
	# T2: lavan venelaituri (vaala.gd _build_lava_pier): kehys juurelta järvelle kannen korkeudella.
	if vl._lp_dir != Vector2.ZERO:
		var bd: Vector2 = vl._lp_dir
		var xf := Transform3D(Basis(Vector3.UP, atan2(bd.x, bd.y)), Vector3(vl._lp_root.x, (vl.lava_dock as Vector3).y, vl._lp_root.y))
		var reuna: float = vl.LPIER_LEN + vl.SATAMA_HEAD.y / 2.0
		_v["t2_xf"] = xf
		_v["t2_reuna"] = reuna
		# Kuvaaja T-pään vasemmalla siivellä (vene on oikealla), kasvot laiturin juurelle päin.
		var kp: Vector3 = xf * Vector3(-2.4, 0.0, vl.LPIER_LEN + 0.5)
		var r2 := _kuvaaja(root, game.rikos_osa("getaway").REISKA_LOOK, vl.to_global(kp), vl.global_basis * -xf.basis.z)
		r2.visible = false
		r2.set_meta("kupla", B.bubble(r2, Vector3(0, 2.0, 0), Color.WHITE, 0.7))
		_v["reiska2"] = r2


## Mummoslalomin reitti: lähtö 16 m ohituspisteestä, ohitus 3,2 m penkin edestä ja maali 24 m mummoista. Ehdokkaista
## valitaan ensimmäinen, jonka molemmat osuudet ovat vapaita (säteet 0,5 ja 1,2 m korkeudelta: autot, puut, tolpat), ohittavat
## Reiskan ja työpukin vähintään 3 m:n ja rollaattorimummon 2,8 m:n päästä ja kääntyvät ohituksessa enintään 120°.
func _t1_reitti(vl: Node3D) -> void:
	var m: Node3D = vl.mummot
	var f: Vector3 = vl.kmarket_face.normalized()
	var x: Vector3 = m.basis.x.normalized()
	var p: Vector3 = m.position + f * 3.2
	p.y = vl.h(p.x, p.z)
	var rk: Node3D = _gw().reiska()
	var esteet: Array = [[(m._stand as Node3D).global_position, 2.8]]
	if rk != null:
		esteet.append([rk.global_position, 3.0])
	var tila: PhysicsDirectSpaceState3D = vl.get_world_3d().direct_space_state
	var ohi: Array = []
	var mt: Node = game.mopo_trip
	if mt != null:
		ohi.append((mt.mopo as CollisionObject3D).get_rid())
		if mt.on_foot != null:
			ohi.append((mt.on_foot as CollisionObject3D).get_rid())
	var vapaa := func(a: Vector3, b: Vector3) -> bool:
		for hy: float in [0.5, 1.2]:
			var q := PhysicsRayQueryParameters3D.create(vl.to_global(a + Vector3(0, hy, 0)), vl.to_global(b + Vector3(0, hy, 0)))
			q.exclude = ohi
			if not tila.intersect_ray(q).is_empty():
				return false
		for e: Array in esteet:
			var ep: Vector3 = vl.to_local(e[0])
			var c := Geometry2D.get_closest_point_to_segment(Vector2(ep.x, ep.z), Vector2(a.x, a.z), Vector2(b.x, b.z))
			if c.distance_to(Vector2(ep.x, ep.z)) < float(e[1]):
				return false
		return true
	var suunta := func(kulma: float) -> Vector3:
		return f * cos(deg_to_rad(kulma)) + x * sin(deg_to_rad(kulma))
	for sa: float in [-45.0, -25.0, -65.0, 0.0, 25.0, 45.0, 65.0]:
		var sp: Vector3 = p + suunta.call(sa) * 16.0
		sp.y = vl.h(sp.x, sp.z)
		if not vapaa.call(sp, p):
			continue
		for ea: float in [45.0, 25.0, 65.0, 0.0, -25.0, -45.0, -65.0, 85.0, -85.0]:
			if absf(ea - sa) < 60.0:
				continue
			var ep: Vector3 = m.position + suunta.call(ea) * 24.0
			ep.y = vl.h(ep.x, ep.z)
			if vapaa.call(p, ep):
				_v["t1_lahto"] = sp + Vector3(0, 0.1, 0)
				_v["t1_ohi"] = p
				_v["t1_maali"] = ep
				if _v.has("t1_merkki"):
					(_v.t1_merkki as Node3D).position = _v.t1_lahto
					(_v.t1_merkki as Node3D).rotation.y = B.yaw_to((p - sp).cross(Vector3.UP))
				if B.diag():
					print("TEMPUT mummoslalom: lähtö %.0f°, maali %.0f°" % [sa, ea])
				return
	if B.diag():
		print("TEMPUT mummoslalom: vapaata reittiä ei löytynyt, oletusreitti")


## Kaksi tötsää lähtöviivaksi (kuten getawayn lähtömerkki).
func _totsat(root: Node3D, p: Vector3, x: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = B.yaw_to(x.cross(Vector3.UP))
	root.add_child(n)
	for s in [-1.0, 1.0]:
		B.mesh(n, B.cyl(0.03, 0.18, 0.5, 10), Vector3(s * 2.0, 0.25, 0), Color(1.0, 0.45, 0.05))
		B.mesh(n, B.cyl(0.031, 0.17, 0.08, 10), Vector3(s * 2.0, 0.3, 0), Color(0.95, 0.95, 0.95))
	n.visible = false
	return n


func tick(e: bool) -> void:
	var gw: Object = _gw()
	var mt: Node = game.mopo_trip
	if mt != null and mt.active and mt.alue == "neittava":
		_t7.tick(e)  # Neittävän kartta: tynnyrimäki (Vaalan solmuja ei kosketa)
		return
	if mt == null or not mt.active or mt.vaala == null or not mt.vaala.built or mt.alue != "vaala":
		return
	var vl: Node3D = mt.vaala
	if _v.is_empty() or not is_instance_valid(_v.root) or _v.vl != vl:
		_v_rakenna(vl)
	if _v.has("t1_merkki"):
		(_v.t1_merkki as Node3D).visible = sovittu == "t1" and not kuvaamassa()
	_t6().tick_lava(vl)
	_t9().tick_lava(vl)
	# T2: Reiska odottaa laiturilla, kun laiturihyppy on sovittu (K-marketin Reiska on silloin poissa).
	var r2: Node3D = _v.get("reiska2")
	var gr: Node3D = gw.reiska() if gw != null else null
	var laiturilla: bool = sovittu in ["t2", "t5"] or (kuvaamassa() and _otto.id in ["t2", "t5"]) or (gw != null and gw.katsomassa() and r2 != null and r2.visible)
	if r2 != null:
		r2.visible = laiturilla
	if gr != null:
		gr.visible = not laiturilla
	if kuvaamassa() or (gw != null and gw.katsomassa()):
		return
	if game._talk_box.is_open():
		return
	var riding: bool = mt.on_foot == null
	var walk: Node3D = mt.on_foot if mt.on_foot != null else mt.mopo
	var wp: Vector3 = vl.to_local(walk.global_position)
	if not riding:
		var hm: Node3D = _v.get("hannu")
		if hm != null and _tasolla(wp, hm.position, 2.6):
			game._talk_hint("hannumatti", hm, true)
			return
		if r2 != null and r2.visible and _tasolla(wp, r2.position, 2.6):
			game._talk_hint("reiska_laituri", r2, true)
			return
	if game._hint.text != "":
		return
	if sovittu == "t1" and riding and _v.has("t1_lahto") and _tasolla(wp, _v.t1_lahto, 6.0):
		game._hint.text = "%s REC: Mummoslalom (Reiska kuvaa)" % Settings.cap("interact")
		if e and Engine.get_process_frames() != game._talk_end_frame:
			_aloita("t1")
	_t6().tick_vihje(wp, riding, e)
	_t9().tick_vihje(wp, riding, e)


static func _tasolla(a: Vector3, b: Vector3, r: float) -> bool:
	return Vector2(a.x - b.x, a.z - b.z).length() < r


# --- Kajaani -------------------------------------------------------------------------------------------------------

func _k_rakenna(k: Node3D) -> void:
	var gw: Object = _gw()
	if gw == null or gw._k.is_empty() or not is_instance_valid(gw._k.root):
		return
	var root := Node3D.new()
	root.name = "Temput"
	k.add_child(root)
	_k = {"root": root, "k": k}
	# Torin mummot Ailin kirppispöydän vieressä, kasvot torille.
	var aili: Node3D = gw._k.aili
	var ap := Vector2(aili.position.x, aili.position.z)
	var face: Vector2 = (gw.TORI - ap).normalized()
	var side := Vector2(face.y, -face.x)
	var muijat: Array = []
	for i in 2:
		var p: Vector2 = gw._kuiva(k, ap + face * 3.2 + side * (2.2 + i * 1.1))
		var look: Dictionary = (Looks.MUMMOT[1 + i] as Dictionary).duplicate()
		var mu := Looks.make(root, look)
		mu.position = Vector3(p.x, k.h(p.x, p.y) + gw.PINTA, p.y)
		mu.rotation.y = B.yaw_to(Vector3(-side.x, 0, -side.y) if i == 0 else Vector3(side.x, 0, side.y))
		mu.play("Idle", 0.0)
		mu.set_meta("kupla", B.bubble(mu, Vector3(0, 1.85, 0), Color.WHITE, 0.7))
		muijat.append(mu)
	_k["muijat"] = muijat
	_k["sanottu"] = [0.0, 0.0]


func tick_kajaani(e: bool) -> void:
	var k: Node3D = game.kajaani
	if k == null or not k.built:
		return
	if _k.is_empty() or not is_instance_valid(_k.root):
		_k_rakenna(k)
		if _k.is_empty():
			return
	var gw: Object = _gw()
	if kuvaamassa() or gw.katsomassa():
		return
	var wp: Vector3 = k.mopo.position if k.riding else k.walker.position
	_muijat(wp, game.get_process_delta_time())
	if game._talk_box.is_open() or game._hint.text != "":
		return
	if sovittu == "t4" and k.riding and wp.distance_to(gw._k.lahto) < 9.0:
		game._hint.text = "%s REC: Torin sankkoralli (Kimmo ajaa perässä ja kuvaa)" % Settings.cap("interact")
		if e and Engine.get_process_frames() != game._talk_end_frame:
			_aloita("t4")
	elif sovittu == "t8" and not k.riding and _t8().lahella(wp):
		game._hint.text = "%s REC: Patsaan hatutus (Kimmo kuvaa)" % Settings.cap("interact")
		if e and Engine.get_process_frames() != game._talk_end_frame:
			_aloita("t8")
	elif sovittu == "t10" and not k.riding and _t10().lahella(wp):
		game._hint.text = "%s REC: Rullalautailu linnan raunioilla (Kimmo kuvaa)" % Settings.cap("interact")
		if e and Engine.get_process_frames() != game._talk_end_frame:
			_aloita("t10")


## Torin mummot tunnistavat kasetin pojan vasta, kun Kimmo on kopioinut nauhan: kääntyvät ja sanovat kuplassa.
func _muijat(wp: Vector3, dt: float) -> void:
	var muijat: Array = _k.get("muijat", [])
	for i in muijat.size():
		var mu: Node3D = muijat[i]
		var kupla: Label3D = mu.get_meta("kupla")
		_k.sanottu[i] = maxf(float(_k.sanottu[i]) - dt, 0.0)
		var lahella := _tasolla(wp, mu.position, 8.0)
		if not kimmo_kopio or not lahella:
			if float(_k.sanottu[i]) <= 0.0:
				kupla.text = ""
			continue
		mu.rotation.y = lerp_angle(mu.rotation.y, B.yaw_to(wp - mu.position), minf(1.0, 4.0 * dt))
		if kupla.text == "" and float(_k.sanottu[i]) <= 0.0:
			kupla.text = ((TemppuPatsas.MUIJA_LEHTI if lehti else MUIJA_RIVIT)[i] as Array).pick_random()
			mu.play("Idle_Talking", 0.3)
			_k.sanottu[i] = 6.0
			game.tilat.first("temput_tunnistettu", 0.2)


# --- Otto -------------------------------------------------------------------------------------------------------------

func _aloita(id: String) -> void:
	var gw: Object = _gw()
	if kuvaamassa() or gw == null or gw.kuvaamassa():
		return
	if gw.katsomassa():
		gw._toisto_loppu(true)
	if not gw.kamera:
		game._show_message("Kamera puuttuu: Video-Kainuun Kimmo myy niitä Kajaanin torilla.", 3.0)
		return
	if not _asu():
		game._show_message("Tarvitaan temppuasu: hupihattu päähän (Kajaanin torin kirppis, vaatekaapista vaihto).", 3.5)
		return
	_otto = {"id": id, "kaupunki": "kajaani" if id in ["t4", "t8", "t10"] else "vaala", "t": -LAHTO, "nauha": [], "radat": [], "vali": 0.0,
		"info": "", "kuvaaja": null}
	var ok := true
	match id:
		"t1":
			ok = _t1_alku()
		"t2":
			ok = _t2_alku()
		"t3":
			ok = _t3_alku()
		"t4":
			ok = _t4_alku()
		"t5":
			ok = _t5_alku()
		"t6":
			ok = _t6().alku()
		"t8":
			ok = _t8().alku()
		"t7":
			ok = _t7.alku()
		"t9":
			ok = _t9().alku()
		"t10":
			ok = _t10().alku()
	if not ok:
		_otto = {}
		return
	var ku: Node3D = _otto.kuvaaja
	if ku != null:
		_anna_kamera(ku)
	if id == "t3":
		_otto.t = 0.0  # kisan omat lähtövalot: ei lähtölaskentaa päälle
	_ui_rakenna()
	game.get_tree().process_frame.connect(_nauhuri)
	Sfx.play("pickup", -2.0, 1.4)
	game.tilat.first("temput_rec", 0.1)


## Näyttelijä nauhalle: solmu, jonka paikka ja animaatio tallennetaan (body = Character, jonka play() vaihtaa animaation).
func _nayttelija(n: Node3D, body: Node3D = null) -> Dictionary:
	var a := {"node": n, "rata": [], "anim": ""}
	if body != null:
		a["body"] = body
	(_otto.radat as Array).append(a)
	return a


## Otto ruutu kerrallaan (SceneTree.process_frame): toimii myös kisassa, jossa osien tick ei pyöri.
func _nauhuri() -> void:
	if _otto.is_empty():
		return
	var dt: float = game.get_process_delta_time()
	_otto.t += dt
	var t: float = _otto.t
	match _otto.id:
		"t1":
			_t1_tick(t)
		"t2":
			_t2_tick(t, dt)
		"t3":
			_t3_tick()
		"t4":
			_t4_tick(t, dt)
		"t5":
			_t5_tick(t, dt)
		"t6":
			_t6().tick(t, dt)
		"t8":
			_t8().tick(t, dt)
		"t7":
			_t7.otto_tick(t, dt)
		"t9":
			_t9().tick(t, dt)
		"t10":
			_t10().tick(t, dt)
	if _otto.is_empty():
		return
	var kohde: Vector3 = _otto.get("kohde", Vector3.INF)
	var ct: Array = []
	var ku: Node3D = _otto.kuvaaja
	if kohde != Vector3.INF and ku != null and is_instance_valid(ku):
		ct = _kuvaaja_kamera(ku, kohde, dt, float(_otto.get("puoli", 3.5)))
	elif _otto.has("kamera_tf"):
		ct = [_otto.kamera_tf, _otto.get("kamera_fov", 55.0)]
	if t >= 0.0 and not ct.is_empty() and t - float(_otto.vali) >= NAUHA_VALI or (t >= 0.0 and (_otto.nauha as Array).is_empty() and not ct.is_empty()):
		_otto.vali = t
		(_otto.nauha as Array).append([t, ct[0], 0.0, ct[1]])
		for a: Dictionary in _otto.radat:
			var n: Node3D = a.node
			if is_instance_valid(n):
				(a.rata as Array).append([t, n.global_transform, str(a.get("anim", ""))])
	if _ui_c != null and is_instance_valid(_ui_c):
		_ui_c.queue_redraw()


func _otto_lopeta() -> void:
	if game.get_tree().process_frame.is_connected(_nauhuri):
		game.get_tree().process_frame.disconnect(_nauhuri)
	for r: Variant in _otto.get("renkaat", []):
		if is_instance_valid(r):
			(r as Node).queue_free()
	if _ui != null and is_instance_valid(_ui):
		_ui.queue_free()
	_ui = null
	_ui_c = null


## Otto pieleen: siivous ja viesti; sovittu temppu jää voimaan, joten uusi yritys onnistuu heti.
func _pieleen(t: String) -> void:
	var o := _otto
	_otto_lopeta()
	_otto = {}
	_siivoa(o, true)
	Sfx.palaute("havio", -4.0)
	game._show_message("OTTO MENI PIELEEN. " + t, 4.0)


## Oton jäljet pois (kuvaaja, väliaikaiset hahmot, pelaajan paluu).
func _siivoa(o: Dictionary, paikalla: bool) -> void:
	var ku: Node3D = o.get("kuvaaja")
	if ku != null and is_instance_valid(ku):
		_ota_kamera(ku)
		if ku.has_meta("temppu_vain"):
			ku.queue_free()
		else:
			ku.play("Idle", 0.3)
	for n: Variant in o.get("vapauta", []):
		if is_instance_valid(n):
			(n as Node).queue_free()
	if o.id == "t2" or o.id == "t5":
		_t2_pelaaja_takaisin(paikalla)
	elif o.id == "t6":
		_t6().takaisin(o, paikalla)
	elif o.id == "t7":
		_t7.pelaaja_takaisin(paikalla)
	elif o.id == "t9":
		_t9().takaisin(o, paikalla)
	elif paikalla:
		_kamera_takaisin(o.kaupunki)
	if o.id == "t8":
		_t8().siivoa(o, paikalla)
	if o.id == "t10":
		_t10().siivoa(o, paikalla)


func _kamera_takaisin(kaupunki: String) -> void:
	if kaupunki == "kajaani":
		var k: Node3D = game.kajaani
		if k == null:
			return
		if k.riding:
			k.mopo.activate_camera()
		elif k.walker.has_method("activate_camera"):
			k.walker.activate_camera()
		return
	var mt: Node = game.mopo_trip
	if mt == null:
		return
	if mt.on_foot != null and mt.on_foot.has_method("activate_camera"):
		mt.on_foot.activate_camera()
	elif mt.mopo.has_method("activate_camera"):
		mt.mopo.activate_camera()


## Otto purkissa: palkinnot kirjataan heti (katselun katkeaminen ei hävitä niitä), sitten video.
func _valmis() -> void:
	var o := _otto
	_otto_lopeta()
	_otto = {}
	Sfx.palaute("voitto")
	var id: String = o.id
	var eka := not tehdyt.has(id)
	tehdyt[id] = game.day
	game.mielihyva = clampf(game.mielihyva + 5.0, 0.0, 100.0)
	var t: String = "CUT! %s purkissa. Mielihyvä +5." % TEMPUT[id].nimi
	if id == "t4":
		kasetti_kajaani = true
		t += " Temppukasetti (Kajaani) reppuun."
		if game.tilat.first("temput_t4", 0.5):
			game.maine = clampf(game.maine + 2.0, 0.0, 100.0)
			t += " Maine +2."
			o["legenda"] = "vhs_kuuluisuus"
	elif id == "t8" or id == "t10":
		if not kasetti_kajaani:
			t += " Temppukasetti (Kajaani) reppuun."
		kasetti_kajaani = true
	else:
		if not kasetti_vaala:
			t += " Temppukasetti (Vaala) reppuun."
		kasetti_vaala = true
		if askel == 0:
			_askel(1)
			t += " Maine +1.\n" + (str(_t7.ASKEL1) if id == "t7" else REISKA_ASKEL1)
	if _oma_hattu(id):
		t += "\n" + str(HATTU_RIVI[id])
	if eka:
		game.tilat.first("temppu_" + id, 0.3)
	o["viesti"] = t
	var nauha: Array = o.nauha
	var gw: Object = _gw()
	if nauha.size() < gw.NAUHA_MIN:
		_toisto_ohi(true, o)
		return
	var nay: Array = []
	for a: Dictionary in o.radat:
		if is_instance_valid(a.node) and not (a.rata as Array).is_empty():
			var d := {"node": a.node, "rata": a.rata}
			if a.has("body"):
				d["body"] = a.body
			nay.append(d)
	_toisto_roiske = {}
	if o.has("roiske_t"):
		_toisto_roiske = {"t": o.roiske_t, "at": o.roiske_at, "tehty": false}
	if not game.get_tree().process_frame.is_connected(_toisto_tick):
		game.get_tree().process_frame.connect(_toisto_tick)
	gw.toista({"kaupunki": o.kaupunki, "nauha": nauha, "otsikko": "TEMPUT", "ala": TEMPUT[id].ala, "keski": o.get("keski", Vector3.INF),
		"nayttelijat": nay, "loppu": _toisto_ohi.bind(o)})


## Toiston aikana roiske uudelleen samassa nauhan kohdassa (hyppy veteen näkyy videollakin). Penkin mummojen
## elävät puhekuplat tyhjiksi: videolla ei kuulu nykyhetken puhe (kiinteäkokoinen kupla täyttäisi kapean kuvan).
func _toisto_tick() -> void:
	var gw: Object = _gw()
	if gw == null or not gw.katsomassa():
		if game.get_tree().process_frame.is_connected(_toisto_tick):
			game.get_tree().process_frame.disconnect(_toisto_tick)
		return
	var vl: Node3D = _v.get("vl")
	if vl != null and is_instance_valid(vl) and vl.get("mummot") != null:
		for b: Label3D in vl.mummot._bubbles:
			b.text = ""
	if _karry != null:
		_karry.toisto_tick(float(gw._toisto.t) * float(gw._toisto.k))
	if _patsas != null:
		_patsas.toisto_tick(float(gw._toisto.t) * float(gw._toisto.k))
	_t7.toisto_tick()
	if _rulla != null:
		_rulla.toisto_tick(float(gw._toisto.t) * float(gw._toisto.k))
	if _keulinta != null:
		_keulinta.toisto_tick(float(gw._toisto.t) * float(gw._toisto.k))
	if _toisto_roiske.is_empty():
		return
	var u: float = float(gw._toisto.t) * float(gw._toisto.k)
	if not _toisto_roiske.tehty and u >= float(_toisto_roiske.t):
		_toisto_roiske.tehty = true
		_roiske(_toisto_roiske.at)


func _toisto_ohi(paikalla: bool, o: Dictionary) -> void:
	_siivoa(o, paikalla)
	game._show_message(str(o.viesti), 6.0)
	if str(o.get("legenda", "")) != "":
		game._ending(o.legenda)
	if sovittu == o.id:
		sovittu = ""


func _askel(n: int) -> void:
	if n <= askel:
		return
	askel = n
	if game.tilat.first("temput_askel_%d" % n, 0.2):
		game.maine = clampf(game.maine + 1.0, 0.0, 100.0)


# --- T1 Mummoslalom ---------------------------------------------------------------------------------------------------

func _t1_alku() -> bool:
	var mt: Node = game.mopo_trip
	var vl: Node3D = _v.vl
	var m: Node3D = vl.mummot
	var ku: Node3D = _gw().reiska()
	if m == null or ku == null or mt.on_foot != null:
		return false
	_otto["kuvaaja"] = ku
	_otto["mummot"] = m
	_otto["osumat"] = 0
	_otto["heitot"] = 0
	_otto["suuttui"] = false
	_otto["keski"] = m.global_position
	_otto["info"] = "MUMMOSLALOM   lujaa penkin editse, karkit väistäen"
	m.hit.connect(_t1_osuma)
	m.thrown.connect(_t1_heitto)
	_otto["irti"] = func() -> void:
		if m.hit.is_connected(_t1_osuma):
			m.hit.disconnect(_t1_osuma)
		if m.thrown.is_connected(_t1_heitto):
			m.thrown.disconnect(_t1_heitto)
	_nayttelija(mt.mopo)
	game._show_message("Reiska nostaa kameran silmille: \"Lujaa penkin editte! Karkit väistetään, ja rollaattorimummon kepin " +
		"ulottuville ei mennä.\"", 3.5)
	return true


func _t1_osuma(_dir: Vector3) -> void:
	if not _otto.is_empty() and _otto.id == "t1":
		_otto.osumat += 1


func _t1_heitto() -> void:
	if not _otto.is_empty() and _otto.id == "t1":
		_otto.heitot += 1


func _t1_tick(t: float) -> void:
	var mt: Node = game.mopo_trip
	if mt == null or not mt.active or game.state != "ulkona" or mt.on_foot != null:
		_t1_pieleen("Nousit pois mopon selästä kesken oton.")
		return
	var mp: Node3D = mt.mopo
	var m: Node3D = _otto.mummot
	_otto["kohde"] = mp.global_position + Vector3(0, 1.1, 0)
	if t < 0.0:
		return
	if m.is_angry():
		_otto.suuttui = true
	var st: Node3D = m._stand
	if _tasolla(mp.global_position, st.global_position, T1_KEPPI):
		_t1_pieleen("Rollaattorimummo nosti kepin! Liian lähelle.")
		return
	if int(_otto.osumat) > 0:
		_t1_pieleen("Kettukarkki osui sankkoon. Video näyttää siltä, että mummot voitti.")
		return
	if t > T1_AIKA:
		_t1_pieleen("Liian hiljaa: mummot ei ehtiny ees suuttua.")
		return
	_otto.info = "MUMMOSLALOM   karkkeja %d / 2   osumia %d" % [mini(int(_otto.heitot), 2), int(_otto.osumat)]
	if _otto.suuttui and int(_otto.heitot) >= 2 and not _tasolla(mp.global_position, m.global_position, T1_POIS):
		(_otto.irti as Callable).call()
		_valmis()


func _t1_pieleen(t: String) -> void:
	(_otto.irti as Callable).call()
	_pieleen(t + " Uusi otto tötsiltä.")


# --- T2 Laiturihyppy --------------------------------------------------------------------------------------------------

func _t2_alku() -> bool:
	var mt: Node = game.mopo_trip
	var vl: Node3D = _v.vl
	var r2: Node3D = _v.get("reiska2")
	if r2 == null or not _v.has("t2_xf") or mt.on_foot == null:
		return false
	var xf: Transform3D = _v.t2_xf
	var w: Node3D = mt.on_foot
	w.set("controls_enabled", false)
	w.set("speed", 0.0)
	w.visible = false
	# Hyppääjä: pelaajan näköinen hahmo hattuineen, käsikirjoitettu juoksu laiturin juurelta.
	var hy := Looks.make(_v.root, Looks.player())
	Looks.add_cap(hy)
	hy.play("Idle", 0.0)
	_otto["kuvaaja"] = r2
	_otto["hyppaaja"] = hy
	_otto["vapauta"] = [hy]
	_otto["z"] = 3.0
	_otto["vaihe"] = "lahto"
	_otto["xf"] = xf
	_otto["reuna"] = float(_v.t2_reuna)
	var a := _nayttelija(hy, hy)
	_otto["hy_a"] = a
	_t2_aseta(hy, 3.0, 0.0, 0.0)
	a.anim = "Idle"
	# Laskeutumispaikka ja veden syvyys mitataan (laskettu kaari).
	var deck: float = xf.origin.y
	var reuna: float = _otto.reuna
	var kp: Vector3 = xf * Vector3(T2_X, 0, reuna)
	var lz := reuna + T2_JUOKSU * _t2_lento(deck - vl.water_y(kp.x, kp.z))
	var lp: Vector3 = xf * Vector3(T2_X, 0, lz)
	var wy: float = vl.water_y(lp.x, lp.z)
	_otto["vesi_y"] = wy
	_otto["syvyys"] = wy - vl.h(lp.x, lp.z)
	_otto["vene_m"] = Vector2(lp.x - (vl.lava_boat_tf as Transform3D).origin.x, lp.z - (vl.lava_boat_tf as Transform3D).origin.z).length()
	_otto["keski"] = vl.to_global(xf * Vector3(0, 0, reuna))
	_otto["info"] = "LAITURIHYPPY   hyppy viimeisellä metrillä"
	# Elävä kuva Reiskan etsimestä: pelaaja näkee, mitä nauhalle tallentuu.
	var live := Camera3D.new()
	live.far = 3000.0
	game.add_child(live)
	live.current = true
	_otto["live"] = live
	(_otto.vapauta as Array).append(live)
	_otto["kohde"] = hy.global_position + Vector3(0, 1.0, 0)
	return true


## Lentoaika laiturin kannelta veteen (h = kansi vedenpinnan yllä): h + vy t − g t²/2 = 0.
static func _t2_lento(h: float) -> float:
	return (T2_VY + sqrt(T2_VY * T2_VY + 2.0 * T2_G * h)) / T2_G


## Hyppääjä laiturin kehyksessä: z järvelle, y kannesta, pitch (−90° = mahalasku). Hahmo katsoo -Z:aan, laituri +Z.
func _t2_aseta(hy: Node3D, z: float, y: float, pitch: float) -> void:
	var xf: Transform3D = _otto.xf
	var vl: Node3D = _v.vl
	var p: Vector3 = xf * Vector3(T2_X, y, z)
	var b := xf.basis * Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, pitch)
	hy.global_transform = vl.global_transform * Transform3D(b, p)


func _t2_tick(t: float, dt: float) -> void:
	var mt: Node = game.mopo_trip
	if mt == null or not mt.active or game.state != "ulkona":
		_pieleen("Kuvaus katkesi.")
		return
	var hy: Node3D = _otto.hyppaaja
	var a: Dictionary = _otto.hy_a
	var reuna: float = _otto.reuna
	var deck: float = (_otto.xf as Transform3D).origin.y
	var vesi: float = float(_otto.vesi_y) - deck  # vedenpinta kannesta (negatiivinen)
	_otto["kohde"] = hy.global_position + Vector3(0, 1.0, 0)
	if _otto.has("live") and is_instance_valid(_otto.live) and _otto.kuvaaja != null:
		var ct := _kuvaaja_kamera(_otto.kuvaaja, _otto.kohde, 0.0)
		(_otto.live as Camera3D).global_transform = ct[0]
		(_otto.live as Camera3D).fov = ct[1]
	if t < 0.0:
		return
	# Painallus reunana (ei is_action_just_pressed: tämä ajetaan process_frame-signaalista, eri vaiheessa kuin _process).
	var alhaalla: bool = Input.is_action_pressed("jump")
	var hyppy: bool = alhaalla and not bool(_otto.get("jump_alas", false))
	_otto["jump_alas"] = alhaalla
	match _otto.vaihe:
		"lahto":
			_otto.vaihe = "juoksu"
			hy.play("Sprint", 0.15)
			a.anim = "Sprint"
		"juoksu":
			_otto.z += T2_JUOKSU * dt
			var z: float = _otto.z
			if hyppy and z < reuna - T2_IKKUNA:
				_otto.vaihe = "jaanis"
				_otto["seis_t"] = 0.0
				hy.play("Idle", 0.2)
				a.anim = "Idle"
				Sfx.play("whoosh", -12.0, 0.7)
			elif hyppy or z >= reuna:
				_otto.vaihe = "ilma"
				_otto["maha"] = not hyppy
				_otto["z0"] = minf(z, reuna)
				_otto["lt"] = 0.0
				hy.play("Jump", 0.1)
				a.anim = "Jump"
				Sfx.play("whoosh", -6.0, 1.1)
			_t2_aseta(hy, minf(_otto.z, reuna), 0.0, 0.0)
		"jaanis":
			_otto.seis_t += dt
			_otto.z = minf(float(_otto.z) + maxf(T2_JUOKSU * (1.0 - _otto.seis_t * 3.0), 0.0) * dt, reuna - 0.3)
			_t2_aseta(hy, _otto.z, 0.0, 0.0)
			if _otto.seis_t > 1.4:
				_pieleen("Jänistit! Hyppy painettiin liian aikaisin, ja jarrutit laiturille.")
		"ilma":
			_otto.lt += dt
			var lt: float = _otto.lt
			var maha: bool = _otto.maha
			var vy := 0.6 if maha else T2_VY
			var y := vy * lt - 0.5 * T2_G * lt * lt
			var z := float(_otto.z0) + T2_JUOKSU * lt
			var pitch := -clampf(lt / 0.55, 0.0, 1.0) * PI * 0.5 if maha else 0.0
			if y <= vesi:
				y = vesi
				_otto.vaihe = "vesi"
				_otto["vt"] = 0.0
				_otto["vz"] = z
				var p: Vector3 = hy.global_position
				_roiske(p)
				_otto["roiske_t"] = t
				_otto["roiske_at"] = p
				if not maha:
					_otto["hyppy_m"] = z - float(_otto.z0)
			_t2_aseta(hy, z, y, pitch)
		"vesi":
			_otto.vt += dt
			var vt: float = _otto.vt
			var maha2: bool = _otto.maha
			# Upotus ja nousu polskimaan pinnalle (Swim_Idle, pää ja hartiat pinnalla).
			# Jalat painuvat pintaan heti osumasta (ei seisomista vedenpinnalla), sitten upotus; pohjaan ei osuta (vesi 1,2 m).
			var syv := vesi + TREAD_Y * clampf(vt / 0.25, 0.0, 1.0) - 0.55 * sin(clampf(vt / 1.0, 0.0, 1.0) * PI)
			if vt > 0.4 and a.anim != "Swim_Idle":
				hy.play("Swim_Idle", 0.3)
				a.anim = "Swim_Idle"
			_t2_aseta(hy, _otto.vz, syv, -PI * 0.5 * (1.0 - clampf(vt / 0.4, 0.0, 1.0)) if maha2 else 0.0)
			if vt > 2.2:
				if maha2:
					_pieleen("Mahalasku! Läiskähdys kuului lavalle asti, mutta hyppyä ei painettu ajoissa.")
				else:
					_valmis()


## Roiske vedenpintaan (cutscene.gd uinnin roiskeet): valkoiset pisarat ja ääni.
func _roiske(p: Vector3) -> void:
	var splash := CPUParticles3D.new()
	splash.amount = 70
	splash.lifetime = 1.0
	splash.one_shot = true
	splash.explosiveness = 0.9
	splash.direction = Vector3.UP
	splash.spread = 35.0
	splash.initial_velocity_min = 2.0
	splash.initial_velocity_max = 4.2
	splash.gravity = Vector3(0, -9.0, 0)
	var sm := SphereMesh.new()
	sm.radius = 0.05
	sm.height = 0.1
	sm.material = B.unshaded(Color(0.9, 0.95, 1.0, 0.9))
	splash.mesh = sm
	game.add_child(splash)
	splash.global_position = p + Vector3(0, 0.05, 0)
	splash.emitting = true
	Sfx.play("molskahdus", 0.0, randf_range(0.95, 1.05))
	game.get_tree().create_timer(2.5).timeout.connect(splash.queue_free)


## Pelaaja takaisin laiturin päähän märkänä (jalan, kamera kävelijälle).
func _t2_pelaaja_takaisin(paikalla: bool) -> void:
	var mt: Node = game.mopo_trip
	if mt == null or mt.on_foot == null:
		return
	var w: Node3D = mt.on_foot
	if _v.has("t2_xf") and paikalla:
		var xf: Transform3D = _v.t2_xf
		w.global_position = (_v.vl as Node3D).to_global(xf * Vector3(0.8, 0.15, float(_v.t2_reuna) - 1.6))
		w.global_rotation.y = (_v.vl as Node3D).global_rotation.y + xf.basis.get_euler().y
	w.visible = true
	w.set("controls_enabled", true)
	if paikalla and w.has_method("activate_camera"):
		w.activate_camera()


# --- T5 Kaljakorikeinu ------------------------------------------------------------------------------------------------

## Kaljakori (24 pullon muovikori): runko, kahva-aukot päädyissä, pullojen korkit ja valkoinen etikettikenttä kyljessä.
func _t5_kori(parent: Node3D, vari: Color) -> Node3D:
	var k := Node3D.new()
	parent.add_child(k)
	var d := T5_KORI
	B.box(k, Vector3(d.x, d.y - 0.03, d.z), Vector3(0, -0.015, 0), vari, false)
	var tumma := vari.darkened(0.35)
	# Yläreunan kehä (kori on avoin: reunat erikseen, sisällä pullot).
	for sx: float in [-1.0, 1.0]:
		B.box(k, Vector3(0.025, 0.03, d.z), Vector3(sx * (d.x / 2.0 - 0.0125), d.y / 2.0 - 0.015, 0), vari.lightened(0.12), false)
		B.box(k, Vector3(0.012, 0.045, 0.13), Vector3(sx * (d.x / 2.0 + 0.001), d.y / 2.0 - 0.075, 0), Color(0.05, 0.05, 0.05), false)  # kahva-aukko
	for sz: float in [-1.0, 1.0]:
		B.box(k, Vector3(d.x, 0.03, 0.025), Vector3(0, d.y / 2.0 - 0.015, sz * (d.z / 2.0 - 0.0125)), vari.lightened(0.12), false)
		B.box(k, Vector3(d.x * 0.62, 0.1, 0.006), Vector3(0, -0.03, sz * (d.z / 2.0 + 0.002)), Color(0.93, 0.92, 0.86), false)  # etikettikenttä
		B.box(k, Vector3(d.x * 0.5, 0.022, 0.007), Vector3(0, -0.015, sz * (d.z / 2.0 + 0.003)), tumma, false)
	B.box(k, Vector3(d.x - 0.05, 0.004, d.z - 0.05), Vector3(0, d.y / 2.0 - 0.032, 0), Color(0.07, 0.06, 0.05), false)  # varjo pullojen välissä
	var korkki := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = B.cyl(0.02, 0.022, 0.012, 8)
	(mm.mesh as CylinderMesh).material = B.mat(Color(0.78, 0.66, 0.25))
	mm.instance_count = 24
	for i in 24:
		var cx := (float(i % 6) - 2.5) * (d.x - 0.07) / 6.0
		var cz := (float(i / 6) - 1.5) * (d.z - 0.06) / 4.0
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(cx, d.y / 2.0 - 0.026, cz)))
	korkki.multimesh = mm
	k.add_child(korkki)
	return k


func _t5_alku() -> bool:
	var mt: Node = game.mopo_trip
	var vl: Node3D = _v.vl
	var r2: Node3D = _v.get("reiska2")
	if r2 == null or not _v.has("t2_xf") or mt.on_foot == null:
		return false
	var xf: Transform3D = _v.t2_xf
	var w: Node3D = mt.on_foot
	w.set("controls_enabled", false)
	w.set("speed", 0.0)
	w.visible = false
	var hy := Looks.make(_v.root, Looks.player())
	Looks.add_cap(hy)
	hy.play("Idle", 0.0)
	var z0: float = vl.LPIER_LEN - T5_Z
	_otto["kuvaaja"] = r2
	_otto["hyppaaja"] = hy
	_otto["vapauta"] = [hy]
	_otto["xf"] = xf
	_otto["z0"] = z0
	_otto["n"] = T5_ALKU
	_otto["th"] = 0.0
	_otto["om"] = 0.0
	_otto["vaihe"] = "tasap"
	_otto["kt"] = 0.0
	_otto["vaihe_k"] = randf() * TAU
	var a := _nayttelija(hy, hy)
	a.anim = "Idle"
	_otto["hy_a"] = a
	# Korit: T5_ALKU pinossa, loput varapinossa pinon takana (laiturin juuren puolella), josta ne lentävät jalkojen alle.
	var varit := [Color(0.72, 0.1, 0.08), Color(0.1, 0.25, 0.55), Color(0.72, 0.1, 0.08), Color(0.85, 0.65, 0.1), Color(0.1, 0.25, 0.55),
		Color(0.72, 0.1, 0.08), Color(0.85, 0.65, 0.1)]
	var korit: Array = []
	for i in T5_MAX:
		var k := _t5_kori(_v.root, varit[i])
		korit.append(k)
		(_otto.vapauta as Array).append(k)
		_nayttelija(k)
	_otto["korit"] = korit
	var kp: Vector3 = xf * Vector3(1.9, 0, z0)
	var wy: float = vl.water_y(kp.x, kp.z)
	_otto["vesi_y"] = wy
	_otto["syvyys"] = wy - vl.h(kp.x, kp.z)
	_otto["vene_m"] = Vector2(kp.x - (vl.lava_boat_tf as Transform3D).origin.x, kp.z - (vl.lava_boat_tf as Transform3D).origin.z).length()
	_otto["keski"] = vl.to_global(xf * Vector3(0, 1.5, z0))
	_t5_aseta()
	var live := Camera3D.new()
	live.far = 3000.0
	game.add_child(live)
	live.current = true
	_otto["live"] = live
	(_otto.vapauta as Array).append(live)
	_otto["kohde"] = _t5_kohde()
	_otto["puoli"] = (T5_ALKU * T5_KORI.y + 1.7) * 0.5 + 0.75
	_t5_jalat(hy, true)
	_otto["info"] = "KALJAKORIKEINU   korit %d/%d" % [T5_ALKU, T5_MAX]
	return true


## Jalat korin päälle: Idle-asennon haara-asento on koria (0,4 m) leveämpi, joten jalkaterät tuodaan IK:lla 0,11 m
## keskiviivan molemmin puolin korin keskelle, pohjat vaakaan (kuten Pose.feet_to_floor), polvet eteen. Hahmon avaruus,
## -Z = kasvot. Hypyn ja kaatumisen ajaksi IK pois.
func _t5_jalat(hy: Node3D, paalla: bool) -> void:
	hy.clear_ik()
	if not paalla:
		return
	var foot_h: float = Pose.FOOT_H + float(hy.get("shoe_sole") if hy.get("shoe_sole") != null else 0.0)
	for lr: String in ["_l", "_r"]:
		var sx := signf(hy.bone_position("thigh" + lr).x)
		hy.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, Vector3(sx * 0.11, foot_h, 0.02), Vector3(sx * 0.14, 0.5, -0.5))
		hy.set_ik_orient("leg" + lr, Pose.Contact.foot_basis(hy, lr, true), 1.0)


## Kameran kohde: pinon ja seisojan keskikohta (koko torni pysyy kuvassa, kun pino kasvaa).
func _t5_kohde() -> Vector3:
	var hgt: float = float(_otto.n) * T5_KORI.y + 1.7
	return (_v.vl as Node3D).to_global((_otto.xf as Transform3D) * Vector3(0, hgt * 0.55, float(_otto.z0)))


## Pinon kehys laiturin kehyksessä: kanta kannen tasolla, kallistus th Z-akselin ympäri (+ = +X).
func _t5_kehys() -> Transform3D:
	return (_otto.xf as Transform3D) * Transform3D(Basis(Vector3.BACK, -float(_otto.th)), Vector3(0, 0, float(_otto.z0)))


## Korit ja seisoja paikoilleen: pinon korit kallistuvat jäykkänä, varapino seisoo pinon takana, nostossa uusi kori
## lentää kaaressa varapinosta ylimmäksi ja seisoja hyppää sen verran, että kori mahtuu alle.
func _t5_aseta() -> void:
	var vl: Node3D = _v.vl
	var kehys := _t5_kehys()
	var xf: Transform3D = _otto.xf
	var n: int = _otto.n
	var h := T5_KORI.y
	var korit: Array = _otto.korit
	var u := 0.0
	if _otto.vaihe == "nosto":
		u = clampf(float(_otto.nt) / T5_NOSTO, 0.0, 1.0)
	for i in korit.size():
		var k: Node3D = korit[i]
		var pino := kehys * Transform3D(Basis.IDENTITY, Vector3(0, (i + 0.5) * h, 0))
		var vara := xf * Transform3D(Basis(Vector3.UP, 0.12 * (i % 3 - 1)), Vector3(0, (T5_MAX - 1 - i + 0.5) * h, float(_otto.z0) - 0.85))
		var tf := pino if i < n else vara
		if i == n and u > 0.0:
			var e := smoothstep(0.0, 1.0, u)
			tf = Transform3D(vara.basis.slerp(pino.basis, e), vara.origin.lerp(pino.origin, e) + Vector3(0, 0.22 * sin(PI * u), 0))
		k.global_transform = vl.global_transform * tf
	var hop := 0.0
	if u > 0.0:
		hop = h * u + 0.5 * sin(PI * u)
	var hy: Node3D = _otto.hyppaaja
	hy.global_transform = vl.global_transform * kehys * Transform3D(Basis(Vector3.UP, PI), Vector3(0, n * h + hop, 0))


func _t5_tick(t: float, dt: float) -> void:
	var mt: Node = game.mopo_trip
	if mt == null or not mt.active or game.state != "ulkona":
		_pieleen("Kuvaus katkesi.")
		return
	var vl: Node3D = _v.vl
	var hy: Node3D = _otto.hyppaaja
	var a: Dictionary = _otto.hy_a
	var h := T5_KORI.y
	if _otto.vaihe in ["tasap", "nosto", "voitto"]:
		_otto["kohde"] = _t5_kohde()
	else:
		_otto["kohde"] = hy.global_position + Vector3(0, 0.8, 0)
	# Rajaus pinon mukaan: torni ja seisoja täyttävät kuvan korkeudesta noin kaksi kolmasosaa.
	_otto["puoli"] = lerpf(float(_otto.get("puoli", 1.9)), (float(_otto.n) * h + 1.7) * 0.5 + 0.75, minf(1.0, 3.0 * dt))
	if _otto.has("live") and is_instance_valid(_otto.live) and _otto.kuvaaja != null:
		var ct := _kuvaaja_kamera(_otto.kuvaaja, _otto.kohde, 0.0, float(_otto.puoli))
		(_otto.live as Camera3D).global_transform = ct[0]
		(_otto.live as Camera3D).fov = ct[1]
	if t < 0.0:
		return
	match _otto.vaihe:
		"tasap", "nosto", "voitto":
			var n: int = _otto.n
			# Käänteinen heiluri: korkeampi pino kaatuu herkemmin, tuuli ja oma huojunta työntävät, ohjaus vastaan.
			var tuuli := (0.35 + 0.05 * n) * sin(1.7 * t + float(_otto.vaihe_k)) + 0.2 * sin(4.1 * t + 1.3)
			var ohjaus := Input.get_axis("left", "right")
			if _otto.vaihe == "voitto":
				ohjaus = clampf(-(6.0 * float(_otto.th) + 3.0 * float(_otto.om)), -1.0, 1.0)  # loppukuvassa pino pysyy
			var kiihtyvyys := (1.0 + 0.35 * n) * float(_otto.th) - 0.8 * float(_otto.om) + T5_OHJAUS * ohjaus + tuuli
			_otto.om += kiihtyvyys * dt
			_otto.th += float(_otto.om) * dt
			_otto.kt += dt
			if _otto.vaihe == "nosto":
				_otto.nt += dt
				if float(_otto.nt) >= T5_NOSTO:
					_otto.n = n + 1
					_otto.vaihe = "tasap"
					_otto.om += (0.25 if randf() < 0.5 else -0.25)
					hy.play("Idle", 0.15)
					a.anim = "Idle"
					_t5_jalat(hy, true)
					Sfx.play("rattle", -6.0, 0.8)
					_otto["info"] = "KALJAKORIKEINU   korit %d/%d" % [int(_otto.n), T5_MAX]
			elif _otto.vaihe == "tasap" and float(_otto.kt) >= T5_VALI:
				_otto.kt = 0.0
				if n >= T5_MAX:
					_otto.vaihe = "voitto"
					_otto["vt"] = 0.0
					Sfx.palaute("onnistuminen")
				else:
					_otto.vaihe = "nosto"
					_otto["nt"] = 0.0
					_t5_jalat(hy, false)
					hy.play("Jump", 0.08)
					a.anim = "Jump"
					Sfx.play("whoosh", -10.0, 1.2)
			elif _otto.vaihe == "voitto":
				_otto.vt += dt
				if float(_otto.vt) > 1.6:
					_valmis()
					return
			if absf(float(_otto.th)) > T5_RAJA:
				_t5_kaatuu()
				return
			_t5_aseta()
		"kaatuu":
			_otto.lt += dt
			var lt: float = _otto.lt
			var sg: float = _otto.suunta
			var xf: Transform3D = _otto.xf
			var p0: Vector3 = _otto.p0
			var vesi: float = float(_otto.vesi_y) - xf.origin.y
			var y := p0.y + 1.2 * lt - 0.5 * T2_G * lt * lt
			var x := p0.x + float(_otto.vx) * lt
			var roll := sg * clampf(lt / 0.5, 0.0, 1.0) * 1.3
			_t5_korit_lento(dt, vesi)
			if y <= vesi:
				y = vesi
				_otto.vaihe = "vesi"
				_otto["vt"] = 0.0
				_otto["vx_p"] = x
				_otto["roll"] = roll
				var p: Vector3 = vl.to_global(xf * Vector3(x, y, float(_otto.z0)))
				_roiske(p)
				_otto["roiske_t"] = t
				_otto["roiske_at"] = p
			hy.global_transform = vl.global_transform * xf * Transform3D(Basis(Vector3.BACK, -roll) * Basis(Vector3.UP, PI), Vector3(x, y, float(_otto.z0)))
		"vesi":
			_otto.vt += dt
			var vt: float = _otto.vt
			var xf2: Transform3D = _otto.xf
			var vesi2: float = float(_otto.vesi_y) - xf2.origin.y
			_t5_korit_lento(dt, vesi2)
			var syv := vesi2 + TREAD_Y * clampf(vt / 0.25, 0.0, 1.0) - 0.55 * sin(clampf(vt / 1.0, 0.0, 1.0) * PI)
			if vt > 0.4 and a.anim != "Swim_Idle":
				hy.play("Swim_Idle", 0.3)
				a.anim = "Swim_Idle"
			var roll2: float = float(_otto.roll) * (1.0 - clampf(vt / 0.4, 0.0, 1.0))
			hy.global_transform = vl.global_transform * xf2 * Transform3D(Basis(Vector3.BACK, -roll2) * Basis(Vector3.UP, PI),
				Vector3(float(_otto.vx_p), syv, float(_otto.z0)))
			if vt > 2.2:
				_pieleen("Pino kaatui %d korin korkeudelta, ja korit kelluvat Oulujärvessä. Paina kallistusta vastaan." % int(_otto.n))


## Pino kaatuu: seisoja loikkaa kallistuksen puolelle niin, että ohittaa laiturin reunan ennen kannen tasoa, korit
## lentävät perässä (alin jää paikalleen, ylemmät kauemmas).
func _t5_kaatuu() -> void:
	var sg := signf(float(_otto.th))
	var n: int = _otto.n
	var h := T5_KORI.y
	var hgt := n * h
	var hy: Node3D = _otto.hyppaaja
	var p0 := Vector3(sin(float(_otto.th)) * hgt, cos(float(_otto.th)) * hgt, 0)
	var t_kansi := (1.2 + sqrt(1.44 + 2.0 * T2_G * p0.y)) / T2_G  # aika kannen tasolle
	var vl: Node3D = _v.vl
	var reuna: float = vl.SATAMA_PIER_W / 2.0 + 0.5
	_otto["suunta"] = sg
	_otto["p0"] = p0
	_otto["vx"] = sg * maxf(2.0, (reuna - absf(p0.x)) / t_kansi)
	_otto["lt"] = 0.0
	_otto.vaihe = "kaatuu"
	var lento: Array = []
	var kehys := _t5_kehys()
	for i in n:
		var tf := kehys * Transform3D(Basis.IDENTITY, Vector3(0, (i + 0.5) * h, 0))
		lento.append({"p": (_otto.xf as Transform3D).affine_inverse() * tf.origin, "v": Vector3(sg * (0.0 if i == 0 else 1.2 + 0.5 * i), 0.4 * i, 0),
			"r": float(_otto.th), "w": sg * (0.0 if i == 0 else 2.0 + 0.6 * i), "lepo": i == 0})
	_otto["lento"] = lento
	_t5_jalat(hy, false)
	hy.play("Jump", 0.1)
	(_otto.hy_a as Dictionary).anim = "Jump"
	Sfx.play("rattle_hard", -3.0, 0.8)
	Sfx.play("whoosh", -6.0, 0.9)


## Kaatuvat korit: heittoliike laiturin kehyksessä. Kannelle osuva kori jää kyljelleen, reunan yli mennyt uppoaa
## (pieni roiske, kori jää kellumaan pinnan tasolle).
func _t5_korit_lento(dt: float, vesi: float) -> void:
	var vl: Node3D = _v.vl
	var xf: Transform3D = _otto.xf
	var korit: Array = _otto.korit
	var lento: Array = _otto.lento
	var puoli: float = vl.SATAMA_PIER_W / 2.0
	for i in lento.size():
		var c: Dictionary = lento[i]
		if not c.lepo:
			c.v.y -= T2_G * dt
			c.p += (c.v as Vector3) * dt
			c.r += float(c.w) * dt
			var kannella: bool = absf(c.p.x) < puoli + 0.1
			if kannella and c.p.y <= T5_KORI.x / 2.0 and c.v.y < 0.0:
				c.p.y = T5_KORI.x / 2.0
				c.r = signf(c.r) * PI / 2.0
				c.lepo = true
				Sfx.play("rattle", -8.0, 0.7 + 0.1 * i)
			elif not kannella and c.p.y <= vesi:
				c.p.y = vesi
				c.r = signf(c.r) * PI / 2.0
				c.lepo = true
				Sfx.play("airo_kova", -6.0)
		(korit[i] as Node3D).global_transform = vl.global_transform * xf * Transform3D(Basis(Vector3.BACK, -float(c.r)), c.p)


# --- T3 Ritarikiihdytys -----------------------------------------------------------------------------------------------

func _t3_alku() -> bool:
	var vl: Node3D = _v.vl
	game._start_race(0.0, true, true)
	var race: Node3D = game._race
	if race == null:
		return false
	_otto["race"] = race
	# Tunturi-Jani kuvaa maaliviivalta lipun heiluttajan vastapuolelta.
	var jp: Vector3 = race.to_global(race._at(MopoRace.DIST) - race._side(MopoRace.DIST) * (MopoRace.LANE + 3.0))
	var jl := vl.to_local(jp)
	jp = vl.to_global(Vector3(jl.x, vl.h(jl.x, jl.z) + 0.05, jl.z))  # tien pientareella maan pinnassa
	var jani := _kuvaaja(_v.root, {"shirt": Color(0.85, 0.2, 0.3), "pants": Color(0.1, 0.35, 0.6), "shoes": Color(0.9, 0.9, 0.9), "shoe": "lenkkari",
		"hair": "Hair_Buzzed", "hair_color": Color(0.55, 0.4, 0.25), "height": 1.72, "bulk": -0.5,
		"tracksuit": {"a": Color(0.1, 0.35, 0.6), "b": Color(0.85, 0.2, 0.3)}}, jp, race.to_global(race._at(0.0)) - jp)
	jani.set_meta("temppu_vain", true)
	_otto["kuvaaja"] = jani
	_otto["keski"] = race.to_global(race._at(MopoRace.DIST * 0.5))
	_otto["info"] = "RITARIKIIHDYTYS   Pakoputki-Pete"
	_nayttelija(race._my_model)
	_nayttelija(race._opp_model)
	return true


func _t3_tick() -> void:
	var race: Variant = _otto.get("race")
	if race == null or not is_instance_valid(race):
		if not _otto.has("tulos"):
			_pieleen("Kisa keskeytyi.")
		return
	var my: Node3D = race._my_model
	var op: Node3D = race._opp_model
	var lead: Node3D = my if float(race._me.s) >= float(race._opp.s) else op
	_otto["kohde"] = lead.global_position + Vector3(0, 1.1, 0)


## main.gd _on_race_finished (temppukisa): mallit talteen toistoa varten ennen kuin kisa vapautetaan.
func on_event(ev: String, data: Dictionary) -> void:
	if ev != "kiihdytys_temppu" or _otto.is_empty() or _otto.id != "t3":
		return
	_otto["tulos"] = true
	var race: Node3D = data.race
	var mallit: Array = [race._my_model, race._opp_model]
	_otto["race"] = null
	if not data.won:
		_pieleen("Pakoputki-Pete vei (%s s). Ritarikypärä ei paljon auttanu. Uusi yritys mopopoikien luota." % ("%.2f" % float(data.opp)).replace(".", ","))
		return
	for m: Node3D in mallit:
		m.reparent(_v.root, true)
	_otto["vapauta"] = mallit
	_valmis()


# --- T4 Torin sankkoralli ---------------------------------------------------------------------------------------------

func _t4_alku() -> bool:
	var gw: Object = _gw()
	var k: Node3D = game.kajaani
	var reitti: Array = gw.reitti("kajaani")
	if k == null or reitti.size() < 4 or not k.riding:
		return false
	# Tarkastuspisteet n. 180 m välein (getaway.gd aloita), viimeinen maali.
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
		if not pisteet.is_empty() and acc < 60.0:
			pisteet.pop_back()
		pisteet.append(reitti.size() - 1)
	var renkaat: Array = []
	for pi: int in pisteet:
		var r: MeshInstance3D = gw._rengas(_k.root)
		var p: Vector3 = reitti[pi]
		var dir: Vector3 = (reitti[mini(pi + 1, reitti.size() - 1)] as Vector3) - (reitti[maxi(pi - 1, 0)] as Vector3)
		dir.y = 0.0
		r.position = p + Vector3(0, 2.8, 0)
		r.basis = Basis.looking_at(dir.normalized(), Vector3.UP) * Basis(Vector3.RIGHT, PI / 2.0)
		r.visible = false
		renkaat.append(r)
	_otto["reitti"] = reitti
	_otto["pisteet"] = pisteet
	_otto["renkaat"] = renkaat
	_otto["seuraava"] = 0
	_otto["raja"] = matka / 14.5 + 12.0
	_otto["keski"] = k.to_global(reitti[int(reitti.size() / 2)])
	_nayttelija(k.mopo)
	_otto["kamera_tf"] = k.mopo.global_transform * Transform3D(Basis.IDENTITY, Vector3(2.5, 1.8, 7.0))
	_otto["kamera_fov"] = 55.0
	game._show_message("Kimmo hyppää mopon selkään kamera kädessä: \"Mää tuun perässä. Kauppakatua kirjastolle, %d tarkastuspistettä.\"" %
		pisteet.size(), 3.5)
	return true


func _t4_tick(t: float, dt: float) -> void:
	var k: Node3D = game.kajaani
	if game.state != "in_kajaani" or k == null:
		_pieleen("Kuvaus katkesi.")
		return
	if not k.riding:
		_pieleen("Nousit pois mopon selästä kesken oton. Uusi otto torilta.")
		return
	var mp: Node3D = k.mopo
	# Kimmon kamera mopolla perässä: taakse ja sivulle, pehmeästi, katse kuskiin.
	var fwd := -mp.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var side := fwd.cross(Vector3.UP)
	var want := mp.global_position - fwd * 7.0 + side * 2.5 + Vector3(0, 1.8, 0)
	var cur: Transform3D = _otto.kamera_tf
	var o := cur.origin.lerp(want, 0.15 if dt > 0.0 else 1.0)
	var kohde := mp.global_position + Vector3(0, 1.2, 0)
	_otto.kamera_tf = Transform3D(Basis.looking_at((kohde - o).normalized(), Vector3.UP), o)
	if t < 0.0:
		return
	if t > float(_otto.raja):
		_pieleen("Aika loppui. Kimmo: \"Seinäjoella ne ajaa kovempaa.\" Uusi otto torilta.")
		return
	var reitti: Array = _otto.reitti
	var pisteet: Array = _otto.pisteet
	var renkaat: Array = _otto.renkaat
	var nxt: int = _otto.seuraava
	for i in renkaat.size():
		(renkaat[i] as Node3D).visible = i == nxt or i == nxt + 1
	if nxt < pisteet.size():
		var cp: Vector3 = reitti[pisteet[nxt]]
		var pos: Vector3 = k.to_local(mp.global_position)
		if _tasolla(pos, cp, PISTE_R):
			_otto.seuraava = nxt + 1
			Sfx.play("coin", -8.0, 1.3)
			if _otto.seuraava >= pisteet.size():
				_valmis()
				return
	_otto.info = "SANKKORALLI   KOHTA %d / %d   AIKAA %d s" % [mini(int(_otto.seuraava) + 1, pisteet.size()), pisteet.size(), int(float(_otto.raja) - t)]


# --- Etsimen REC-ruutu (getaway.gd _ui_draw) ---------------------------------------------------------------------------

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
	_ui.add_child(_keys)
	match _otto.id:
		"t2":
			_keys.set_text("%s Hyppää: viimeisellä metrillä ennen laiturin reunaa" % Settings.cap("jump"))
		"t3":
			_keys.set_text("")
		"t5":
			_keys.set_text("%s Tasapaino: paina kallistusta vastaan" % Settings.pair("left", "right"))
		"t6":
			_keys.set_text("%s Nojaa: ohjaa kärry tötsien välistä" % Settings.pair("left", "right"))
		"t8":
			_keys.set_text(_t8().nappaimet())
		"t7":
			_keys.set_text("%s Ohjaa kantojen ja kivien ohi   %s Jarruta seipäiden väliin ja pidä pohjassa" % [Settings.pair("left", "right"), Settings.cap("jump")])
		"t9":
			_keys.set_text(_t9().nappaimet())
		"t10":
			_keys.set_text(_t10().nappaimet())
		_:
			_keys.set_text("%s Pois selästä = keskeytä" % Settings.cap("mount"))


func _ui_draw() -> void:
	if _otto.is_empty() or _ui_c == null:
		return
	var ci := _ui_c
	var s := ci.size
	var f := ThemeDB.fallback_font
	var t: float = _otto.t
	var white := Color(1, 1, 1, 0.92)
	var m := 40.0
	var l := 60.0
	var rx := s.x - m - 260.0 if _otto.id == "t3" else m  # kisassa REC oikealle: vasemmalla on kisan otsikko
	for c: Vector2 in [Vector2(m, m), Vector2(s.x - m, m), Vector2(m, s.y - m), Vector2(s.x - m, s.y - m)]:
		var sx := 1.0 if c.x < s.x / 2.0 else -1.0
		var sy := 1.0 if c.y < s.y / 2.0 else -1.0
		ci.draw_line(c, c + Vector2(sx * l, 0), white, 3.0)
		ci.draw_line(c, c + Vector2(0, sy * l), white, 3.0)
	if t < 0.0:
		var n := int(ceil(-t))
		ci.draw_string_outline(f, Vector2(0, s.y * 0.8), str(n), HORIZONTAL_ALIGNMENT_CENTER, s.x, 90, 10, Color(0, 0, 0, 0.6))
		ci.draw_string(f, Vector2(0, s.y * 0.8), str(n), HORIZONTAL_ALIGNMENT_CENTER, s.x, 90, white)
		ci.draw_string(f, Vector2(m + 50, m + 48), "STBY", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, white)
	else:
		var ry := m + 48.0 if _otto.id != "t3" else m + 118.0
		if fmod(t, 1.0) < 0.6:
			ci.draw_circle(Vector2(rx + 30, ry - 10), 11, Color(1, 0.1, 0.1))
		ci.draw_string(f, Vector2(rx + 50, ry), "REC", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, white)
		var fr := int(fmod(t, 1.0) * 25.0)
		ci.draw_string(f, Vector2(s.x - m - 260, m + 48), "%d:%02d:%02d:%02d" % [int(t / 3600.0), int(t / 60.0) % 60, int(t) % 60, fr],
			HORIZONTAL_ALIGNMENT_RIGHT, 240, 28, white)
		ci.draw_string(f, Vector2(s.x - m - 260, m + 80), "SP  ▮▮▮▯", HORIZONTAL_ALIGNMENT_RIGHT, 240, 20, white)
	if _otto.id == "t5" and t >= 0.0 and _otto.has("th"):
		# Kallistusmittari: keskellä vihreä, reunoilla punainen raja (pino kaatuu).
		var mw := 420.0
		var mc := Vector2(s.x / 2.0, s.y - m - 96.0)
		ci.draw_rect(Rect2(mc.x - mw / 2.0 - 3, mc.y - 13, mw + 6, 26), Color(0, 0, 0, 0.55))
		ci.draw_rect(Rect2(mc.x - mw / 2.0, mc.y - 10, mw, 20), Color(0.75, 0.15, 0.1, 0.9))
		ci.draw_rect(Rect2(mc.x - mw * 0.36, mc.y - 10, mw * 0.72, 20), Color(0.85, 0.7, 0.15, 0.9))
		ci.draw_rect(Rect2(mc.x - mw * 0.18, mc.y - 10, mw * 0.36, 20), Color(0.25, 0.65, 0.25, 0.9))
		var mx := mc.x + clampf(float(_otto.th) / T5_RAJA, -1.0, 1.0) * mw / 2.0
		ci.draw_rect(Rect2(mx - 4, mc.y - 17, 8, 34), white)
		ci.draw_rect(Rect2(mx - 4, mc.y - 17, 8, 34), Color(0, 0, 0, 0.8), false, 2.0)
	if _otto.id == "t6":
		_t6().ui_draw(ci, s, m)
	if _otto.id == "t8":
		_t8().ui_draw(ci, s, m)
	if _otto.id == "t7":
		_t7.ui_draw(ci, s, m)
	if _otto.id == "t9":
		_t9().ui_draw(ci, s, m)
	if _otto.id == "t10":
		_t10().ui_draw(ci, s, m)
	if str(_otto.info) != "" and _otto.id != "t3":
		ci.draw_string_outline(f, Vector2(m + 20, s.y - m - 70), str(_otto.info), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 6, Color(0, 0, 0, 0.6))
		ci.draw_string(f, Vector2(m + 20, s.y - m - 70), str(_otto.info), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, white)


# --- Puhe ----------------------------------------------------------------------------------------------------------

func hello(who: String) -> String:
	var gw: Object = _gw()
	match who:
		"reiska":
			if gw != null and gw.kamera and not kuullut.has("reiska_vihje"):
				kuullut["reiska_vihje"] = 1
				var r: Node3D = gw.reiska()
				if r != null:
					r.play("Idle_Talking", 0.3)
				return REISKA_VIHJE
		"sepi":
			return _t7.hello()
		"reiska_laituri":
			(_v.reiska2 as Node3D).play("Idle_Talking", 0.3)
			if sovittu == "t5":
				return "Korit on Zabukin varastosta, täysiä kaikki. Jos ne mennee järveen, sää sukellat. Kolme alle ja nouse päälle. Mää huuan, kun seuraava tulee. Pysy pystyssä seittemään asti."
			return "Kamera käy, kun sää oot valmis. Juokse laiturin päähän ja hyppää vasta viimesellä metrillä. Vesi on syvää, mää mittasin airolla."
		"hannumatti":
			(_v.hannu as Node3D).play("Idle_Talking", 0.3)
			if askel >= 2:
				return "Sun kasetti on kerhon lainatuin. Varauslista on pitempi ku Titanicilla."
			if kasetti_vaala:
				return "Reiska kerto, että sulla on temppunauha. Mää kopioin sen. Videokerho maksaa kasetit."
			return HANNU_HELLO.pick_random()
		"mopopojat":
			if askel == 2 and kasetti_vaala:
				_askel(3)
				kuullut["pojat"] = 1
				return POJAT_ASKEL3
		"kirppisaili":
			if askel >= 3 and not kuullut.has("aili"):
				kuullut["aili"] = 1
				return AILI_ASKEL3
		"videokimmo":
			if kimmo_kopio and askel >= 3 and not tehdyt.has("t4") and not kuullut.has("kimmo_t4"):
				kuullut["kimmo_t4"] = 1
				return KIMMO_T4
			if tehdyt.has("t8") and not lehti:
				# Porras 4: paikallislehti on huomannut kasetin.
				lehti = true
				if game.tilat.first("temput_askel_4", 0.2):
					game.maine = clampf(game.maine + 1.0, 0.0, 100.0)
				return TemppuPatsas.KIMMO_LEHTI
	return ""


func options(who: String, o: Array) -> void:
	var gw: Object = _gw()
	if gw == null:
		return
	var syy := "tarvitaan temppuasu: hupihattu päähän"
	match who:
		"reiska":
			if gw.kamera:  # ilman kameraa temppuja ei tarjota (K1)
				o.append(game._opt("temput_t1", "Temppu: Mummoslalom K-marketin pihalla (Reiska kuvaa)", _asu(), syy, sovittu != "t1"))
				o.append(game._opt("temput_t2", "Temppu: Laiturihyppy lavan venelaiturilta (Reiska kuvaa)", _asu(), syy, sovittu != "t2"))
				o.append(game._opt("temput_t5", "Temppu: Kaljakorikeinu lavan venelaiturilla (Reiska kuvaa)", _asu(), syy, sovittu != "t5"))
				o.append(game._opt("temput_t6", "Temppu: Ostoskärryralli K-marketin pihalla (Kake työntää, Reiska kuvaa)", _asu(), syy, sovittu != "t6"))
		"reiska_laituri":
			if sovittu == "t5":
				o.append(game._opt("temput_t5_rec", "REC! Kaljakorikeinu", _asu(), syy, true))
			else:
				o.append(game._opt("temput_t2_rec", "REC! Laiturihyppy", _asu(), syy, true))
			o.append(game._opt("temput_t2_peru", "Ei sittenkään (Reiska palaa K-marketille)"))
		"sepi":
			_t7.options(o)
		"mopopojat":
			if gw.kamera:
				o.append(game._opt("temput_t3", "Temppu: Ritarikiihdytys Pakoputki-Peteä vastaan (Tunturi-Jani kuvaa, ei panosta)", _asu(), syy, true))
				o.append(game._opt("temput_t9", "Temppu: Mopon keulinta Vaalantien suoralla (Tunturi-Jani kuvaa)", _asu(), syy, sovittu != "t9"))
		"hannumatti":
			if kasetti_vaala and askel < 2:
				o.append(game._opt("temput_kopio", "Kopioi temppukasetti videokerholle", true, "", true))
		"videokimmo":
			if kasetti_vaala and not kimmo_kopio:
				o.append(game._opt("temput_kimmo", "Kopioisitko temppukasetin kojulle?", askel >= 2, "nauha ei vielä kierrä Vaalassa", true))
			if kimmo_kopio and not tehdyt.has("t4"):
				o.append(game._opt("temput_t4", "Temppu: Torin sankkoralli (Kimmo kuvaa mopolla perästä)", askel >= 3 and _asu(),
					"Vaalan pojat ei vielä tunne sua" if askel < 3 else syy, true))
			if kimmo_kopio:
				o.append(game._opt("temput_t8", "Temppu: Patsaan hatutus Lönnrotin patsaalla (Kimmo kuvaa)", _asu(), syy, sovittu != "t8"))
				o.append(game._opt("temput_t10", "Temppu: Rullalautailu linnan raunioilla Linnansillalla (Kimmo kuvaa)", _asu(), syy, sovittu != "t10"))


func choose(id: String) -> bool:
	if not id.begins_with("temput_"):
		return false
	match id:
		"temput_t1":
			sovittu = "t1"
			game._talk_box.close()
			_t1_reitti(_v.vl)
			game._show_message("Reiska: \"Mopolla tötsille penkin sivulle. Sieltä lujaa mummojen editte ja jatketaan. Mää kuvaan täältä.\"", 4.0)
		"temput_t2":
			sovittu = "t2"
			game._talk_box.close()
			game._show_message("Reiska: \"Lavan venelaiturille! Mää tuun pakulla perässä ja kuvaan laiturin päästä.\"", 4.0)
		"temput_t2_rec":
			game._talk_box.close()
			_aloita("t2")
		"temput_t5":
			sovittu = "t5"
			game._talk_box.close()
			game._show_message("Reiska: \"Lavan venelaiturille! Mää tuon kaljakorit pakulla ja kuvaan laiturin päästä.\"", 4.0)
		"temput_t5_rec":
			game._talk_box.close()
			_aloita("t5")
		"temput_t6":
			game._talk_box.close()
			_t6().valitse()
		"temput_t7_rec":
			game._talk_box.close()
			_aloita("t7")
		"temput_t2_peru":
			sovittu = ""
			game._talk_box.close()
		"temput_t3":
			game._talk_box.close()
			_aloita("t3")
		"temput_kopio":
			_askel(2)
			Sfx.play("rattle", -6.0)
			game._talk_box.reply("Hannu-Matti kytkee kaksi nauhuria yhteen ja painaa REC ja PLAY yhtä aikaa. \"Kymmenen kopiota huomiseksi. " +
				"Zabukin pojat saa ekat.\"", game._talk_options(), "Temppukasetti kiertää Vaalassa. Maine +1.")
		"temput_kimmo":
			kimmo_kopio = true
			Sfx.play("register", -6.0)
			game._talk_box.reply(KIMMO_KOPIO, game._talk_options(), "Temppukasetti Video-Kainuun hyllyyn.")
		"temput_t4":
			sovittu = "t4"
			game._talk_box.close()
			game._show_message("Kimmo: \"Mopolla torin laitaan tötsille. Sankko päähän ja täysi kaasu.\"", 3.5)
		"temput_t8":
			sovittu = "t8"
			game._talk_box.close()
			game._show_message(TemppuPatsas.KIMMO_SOVITTU, 5.0)
		"temput_t9":
			game._talk_box.close()
			_t9().valitse()
		"temput_t10":
			sovittu = "t10"
			game._talk_box.close()
			game._show_message(TemppuRulla.KIMMO_SOVITTU, 5.0)
	return true


func tavarat() -> Array:
	var out: Array = []
	if kasetti_vaala:
		out.append(["kasetti", "Temppukasetti (Vaala)", "VHS-C, tarrassa tussilla: TEMPUT. Vaalan videokerholla on kopio."])
	if kasetti_kajaani:
		var nimet: Array = []
		for id: String in ["t4", "t8", "t10"]:
			if tehdyt.has(id):
				nimet.append(str(TEMPUT[id].nimi) if nimet.is_empty() else str(TEMPUT[id].nimi).to_lower())
		out.append(["kasetti", "Temppukasetti (Kajaani)", " ja ".join(nimet) + ". Kimmo myy kopioita kojulla."])
	return out


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("rikos_temput", "tila", {"askel": askel, "kasetti_vaala": 1 if kasetti_vaala else 0,
		"kasetti_kajaani": 1 if kasetti_kajaani else 0, "kimmo_kopio": 1 if kimmo_kopio else 0, "lehti": 1 if lehti else 0})
	cfg.set_value("rikos_temput", "tehdyt", tehdyt)
	cfg.set_value("rikos_temput", "kuullut", kuullut)
	cfg.set_value("rikos_temput", "sovittu", sovittu)


func load_from(cfg: ConfigFile) -> void:
	var d := _ints(cfg.get_value("rikos_temput", "tila", {}))
	askel = d.get("askel", 0)
	kasetti_vaala = d.get("kasetti_vaala", 0) == 1
	kasetti_kajaani = d.get("kasetti_kajaani", 0) == 1
	kimmo_kopio = d.get("kimmo_kopio", 0) == 1
	lehti = d.get("lehti", 0) == 1
	tehdyt = cfg.get_value("rikos_temput", "tehdyt", {})
	kuullut = cfg.get_value("rikos_temput", "kuullut", {})
	sovittu = cfg.get_value("rikos_temput", "sovittu", "")


# --- Testi: --scene=temput (Vaala) ja --scene=temput_kajaani ----------------------------------------------------------

var _vikoja := 0
var _ruudut: Array = []  # toiston ruutuajat (ms)


func _vika(t: String) -> void:
	_vikoja += 1
	print("TESTI VIKA temput: " + t)


func _tf(n: int) -> void:
	for i in n:
		await game.get_tree().process_frame


func _kuva(suffix: String) -> void:
	var path := "user://temput%s.png" % suffix
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			path = a.substr(7).replace(".png", "%s.png" % suffix)
	await game.get_tree().process_frame
	await RenderingServer.frame_post_draw
	game.get_viewport().get_texture().get_image().save_png(path)
	print("TEMPUT kuva " + path)


func _lahikuva(suffix: String, from: Vector3, at: Vector3, fov := 45.0) -> void:
	var prev: Camera3D = game.get_viewport().get_camera_3d()
	var cam := Camera3D.new()
	cam.far = 3000.0
	game.add_child(cam)
	cam.fov = fov
	cam.look_at_from_position(from, at, Vector3.UP if absf((at - from).normalized().y) < 0.95 else Vector3.FORWARD)
	cam.make_current()
	await _tf(4)
	await _kuva(suffix)
	cam.queue_free()
	if prev != null and is_instance_valid(prev):
		prev.make_current()


## Hahmo edestä, sivulta ja ylhäältä (asennon tarkistus): kasvojen suunta -Z.
func _kolme(nimi: String, ch: Node3D, y := 1.5, d := 2.2) -> void:
	var p := ch.global_position + Vector3(0, y, 0)
	var f := -ch.global_basis.z.normalized()
	var s := ch.global_basis.x.normalized()
	await _lahikuva(nimi + "_edesta", p + f * d + Vector3(0, 0.2, 0), p, 40.0)
	await _lahikuva(nimi + "_sivulta", p + s * d + Vector3(0, 0.2, 0), p, 40.0)
	await _lahikuva(nimi + "_ylhaalta", p + Vector3(0, d + 0.4, 0) + f * 0.05, p, 45.0)


## Kuvaajan läpimenot (kamera irti hahmosta tarkistuksen ajaksi, jotta kasvot ja kämmenet mitataan sitä vasten) ja
## kämmenten rako: ranteen tavoite vs. ranneluu.
func _kuvaaja_mittaa(ku: Node3D, world: Node3D, nimi: String) -> void:
	var Asento: GDScript = load("res://tools/testit/asento.gd")
	var cam: Node3D = ku.get_meta("temppukamera", null)
	var parent: Node3D = ku.get_parent()
	if cam != null:
		cam.reparent(parent, true)
	var lapi: int = Asento.solids(ku, world, 2.0)
	if cam != null:
		_kamera_kosketus(ku, cam)
	if cam != null:
		cam.reparent(ku, true)
	var rako := []
	for lr in ["_r", "_l"]:
		var g: Variant = hand_goal.get(str(ku.get_instance_id()) + lr)
		if g != null:
			rako.append("%s %.3f m" % [lr, ku.to_global(ku.bone_position("hand" + lr)).distance_to(g[0])])
	print("TEMPUT kuvaaja %s: läpimenot %d, ranne tavoitteesta %s" % [nimi, lapi, rako])
	if lapi > 0:
		_vika("kuvaajan %s läpimenoja %d" % [nimi, lapi])
	for r: String in rako:
		if float(r.split(" ")[1]) > 0.04:
			_vika("kuvaajan %s käsi ei ylety kameraan (%s)" % [nimi, r])


## Kumpi käden osa menee kameran rungon sisään: pisteet rungon omissa koordinaateissa, syvin kohta per osa.
func _kamera_kosketus(ku: Node3D, cam: Node3D) -> void:
	var skel: Skeleton3D = ku.get("skeleton")
	var half := Vector3(KAMERA_W, KAMERA_H, 0.2) / 2.0
	for lr in ["_r", "_l"]:
		var osat := {"kämmen": [], "sormet": [], "kyynärvarsi": []}
		for i in skel.get_bone_count():
			var bn := skel.get_bone_name(i)
			if not bn.ends_with(lr):
				continue
			if bn.begins_with("hand"):
				(osat["kämmen"] as Array).append(bn)
			elif bn.begins_with("lowerarm"):
				(osat["kyynärvarsi"] as Array).append(bn)
			elif bn.begins_with("thumb") or bn.begins_with("index") or bn.begins_with("middle") or bn.begins_with("ring") or bn.begins_with("pinky"):
				(osat["sormet"] as Array).append(bn)
		var rivi := []
		for osa: String in osat:
			var n := 0
			var syvin := 0.0
			var rako := INF  # lähimmän ulkopuolisen pisteen etäisyys rungosta (kelluuko käsi)
			var lo := Vector3(INF, INF, INF)
			var hi := -lo
			for q in Pose.limb_points(ku, ku, osat[osa]):
				var p := cam.global_transform.affine_inverse() * ku.to_global(q)
				var d := (half - p.abs()).min_axis_index()
				var dep: float = (half - p.abs())[d]
				rako = minf(rako, (p.abs() - half).max(Vector3.ZERO).length())
				if dep > 0.0:
					n += 1
					syvin = maxf(syvin, dep)
					lo = lo.min(p)
					hi = hi.max(p)
			rivi.append("%s %d (%.3f m, rako %.3f m)%s" % [osa, n, syvin, rako, (" %s..%s" % [lo, hi]) if n > 0 else ""])
		print("TEMPUT kamerassa %s: %s" % [lr, ", ".join(rivi)])


func _valinta(who: String, id: String) -> Dictionary:
	for o: Dictionary in game._talk_options(who):
		if o.id == id:
			return o
	return {}


func _nollaa() -> void:
	tehdyt = {}
	askel = 0
	kasetti_vaala = false
	kasetti_kajaani = false
	kimmo_kopio = false
	lehti = false
	kuullut = {}
	sovittu = ""
	for f in ["temput_askel_1", "temput_askel_2", "temput_askel_3", "temput_t4", "temput_rec", "temput_tunnistettu", "temppu_t1",
			"temppu_t2", "temppu_t3", "temppu_t4", "temppu_t5", "temppu_t6", "temppu_t8", "temput_askel_4", "temppu_t7", "temppu_t9", "temppu_t10"]:
		game.tilat.firsts.erase(f)


## Päivän häiriöt pois heti alussa: ei häviötä, kuolemaa eikä tappelua (trailer_safe), keskipäivä, ei ratsiaa eikä tutkaa.
func _eristys() -> void:
	game.trailer_safe = true
	game.clock_min = 12.0 * 60.0
	game._ratsia_stage = "done"
	game._tutka_stage = "done"


## Toisto katsotaan: nimiruudun tekstit (ei vuosilukua), kuva nimiruudusta, kuva nauhan kohdasta kuva_u (pelaajan pää
## ruudulla ja koko), ruutuajat ja paluu. paa = Callable, joka antaa pelaajan pään paikan maailmassa.
func _testi_toisto(nimi: String, paa: Callable, kuva_u := -1.0) -> void:
	var gw: Object = _gw()
	if not gw.katsomassa():
		_vika("%s: toisto ei alkanut" % nimi)
		return
	var re := RegEx.new()
	re.compile("(19|20)[0-9][0-9]")
	var tekstit: Array = [(gw._toisto.yla as Label).text, (gw._toisto.ala as Label).text]
	for l: Node in (gw._toisto.ots as Control).get_children():
		tekstit.append((l as Label).text)
	print("TEMPUT %s nimiruutu %s, nauha %d näytettä, kesto %.1f s" % [nimi, tekstit, (gw._toisto.nauha as Array).size(), float(gw._toisto.kesto)])
	for tx: String in tekstit:
		if re.search(tx) != null:
			_vika("vuosiluku nimiruudussa: " + tx)
	if not "TEMPUT" in tekstit:
		_vika("nimiruudussa ei ole otsikkoa TEMPUT")
	var n := 0
	while gw.katsomassa() and float(gw._toisto.t) + gw.VIDEO_ALKU < 2.6 and n < 2000:
		await _tf(1)
		n += 1
	await _kuva(nimi + "a_nimiruutu")
	if kuva_u < 0.0:
		kuva_u = float(gw._toisto.kesto) * 0.5
	_ruudut = []
	var t0 := Time.get_ticks_usec()
	while gw.katsomassa() and float(gw._toisto.t) * float(gw._toisto.k) < kuva_u and n < 8000:
		await _tf(1)
		n += 1
		var t1 := Time.get_ticks_usec()
		if float(gw._toisto.t) > 0.1:
			_ruudut.append((t1 - t0) / 1000.0)
		t0 = t1
	if not gw.katsomassa():
		_vika("%s: toisto loppui ennen kuvaa" % nimi)
		return
	var cam: Camera3D = gw._toisto.cam
	var hp: Vector3 = paa.call()
	var vs: Vector2 = game.get_viewport().get_visible_rect().size
	var ps := cam.unproject_position(hp)
	var pj := cam.unproject_position(hp - Vector3(0, 1.4, 0))
	var nakyy := not cam.is_position_behind(hp) and Rect2(Vector2((vs.x - vs.y * 4.0 / 3.0) / 2.0, 0), Vector2(vs.y * 4.0 / 3.0, vs.y)).has_point(ps)
	print("TEMPUT %s toistossa pelaajan pää %s px, koko %.0f px, ruudulla %s, fov %.1f" % [nimi, ps.round(), ps.distance_to(pj), nakyy, cam.fov])
	if not nakyy:
		_vika("%s: pelaaja ei näy toistossa" % nimi)
	elif ps.distance_to(pj) < 40.0:
		_vika("%s: pelaaja liian pieni toistossa (%.0f px)" % [nimi, ps.distance_to(pj)])
	await _kuva(nimi + "b_toisto")
	t0 = Time.get_ticks_usec()  # kuvan tallennus ei kuulu ruutuaikaan
	while gw.katsomassa() and n < 12000:
		await _tf(1)
		n += 1
		var t1 := Time.get_ticks_usec()
		_ruudut.append((t1 - t0) / 1000.0)
		t0 = t1
	if gw.katsomassa():
		_vika("%s: toisto ei loppunut" % nimi)
		gw._toisto_loppu(true)
	var mx := 0.0
	var su := 0.0
	for r: float in _ruudut:
		mx = maxf(mx, r)
		su += r
	print("TEMPUT %s ruutuaika toistossa: ka %.1f ms, max %.1f ms (%d ruutua)" % [nimi, su / maxf(_ruudut.size(), 1.0), mx, _ruudut.size()])
	if game.cutscene.busy:
		_vika("%s: välianimaation tila jäi päälle toiston jälkeen" % nimi)
	await _tf(6)
	print("TEMPUT %s toiston jälkeen viesti '%s'" % [nimi, game._msg.text.left(90)])
	await _kuva(nimi + "c_jalkeen")


func testi(arg: String) -> void:
	_vikoja = 0
	var tw := 0
	while (game.cutscene.busy or game.state != "ulkona") and tw < 600:
		await game.get_tree().process_frame
		tw += 1
	var gw: Object = _gw()
	_nollaa()
	gw._nollaa()
	var raha0: float = game.money
	var hattu0: String = Looks.hat
	var omat0: Array = game.hatut_omat.duplicate()
	_eristys()
	if arg == "kajaani":
		await _testi_kajaani()
	elif arg == "keinu":
		await _testi_keinu()
	elif arg == "karry":
		await _t6().testi()
	elif arg == "patsas":
		await _t8().testi()
	elif arg == "tynnyri":
		await _t7.testi()
	elif arg == "keulinta":
		await _t9().testi()
	elif arg == "rulla":
		await _t10().testi()
	else:
		await _testi_vaala()
	game.money = raha0
	game.hatut_omat = omat0
	game._set_hat(hattu0)
	game.trailer_safe = false
	print("TEMPUT valmis, vikoja %d" % _vikoja)


## --scene=temput_keinu: Kaljakorikeinu (T5, #110). Ilman ohjausta pino kaatuu järveen (otto pieleen), ohjaamalla
## (säädin painaa näppäimiä kuten pelaaja) pino kasvaa seitsemään koriin ja otto katsotaan toistona.
var _botti := false


func _keinu_botti() -> void:
	if not _botti or _otto.is_empty() or not _otto.has("th"):
		Input.action_release("left")
		Input.action_release("right")
		return
	var u := -(6.0 * float(_otto.th) + 3.0 * float(_otto.om))
	if u > 0.15:
		Input.action_press("right")
		Input.action_release("left")
	elif u < -0.15:
		Input.action_press("left")
		Input.action_release("right")
	else:
		Input.action_release("left")
		Input.action_release("right")


func _testi_keinu() -> void:
	var gw: Object = _gw()
	game.money = 100.0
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
	_eristys()
	if _v.is_empty() or gw.reiska() == null or not _v.has("t2_xf"):
		_vika("Vaalan osaa ei rakennettu")
		return
	gw.kamera = true
	game.hatut_omat = ["kala"]
	game._set_hat("kala")
	game._talk_open("reiska", gw.reiska())
	await _tf(3)
	var o5 := _valinta("reiska", "temput_t5")
	game._talk_choose("temput_t5")
	await _tf(5)
	var r2: Node3D = _v.get("reiska2")
	print("TEMPUT T5 valinta %s, sovittu '%s', Reiska laiturilla %s" % [o5.get("enabled"), sovittu, r2 != null and r2.visible])
	if sovittu != "t5" or r2 == null or not r2.visible:
		_vika("kaljakorikeinu: Reiska ei siirtynyt laiturille")
		return
	if mt.on_foot == null:
		game._mopo_dismount()
	await _tf(3)
	var w: Node3D = mt.on_foot
	var xf: Transform3D = _v.t2_xf
	var reuna: float = _v.t2_reuna
	var z0: float = vl.LPIER_LEN - T5_Z
	w.global_position = vl.to_global(xf * Vector3(-0.6, 0.2, reuna - 2.6))
	await _tf(15)
	print("TEMPUT T5 Reiskan tervehdys: '%s'" % game._talk_hello("reiska_laituri"))
	game.get_tree().process_frame.connect(_keinu_botti)
	var Asento: GDScript = load("res://tools/testit/asento.gd")
	for koe in ["kaatuu", "onnistuu"]:
		_botti = false
		game._talk_open("reiska_laituri", r2)
		await _tf(3)
		game._talk_choose("temput_t5_rec")
		await _tf(2)
		if not kuvaamassa():
			_vika("kaljakorikeinu ei alkanut (%s)" % koe)
			break
		var hy: Node3D = _otto.hyppaaja
		if koe == "kaatuu":
			print("TEMPUT T5 mitat: kansi vedestä %.2f m, syvyys %.2f m, veneeseen %.2f m" % [
				(_otto.xf as Transform3D).origin.y - float(_otto.vesi_y), float(_otto.syvyys), float(_otto.vene_m)])
			if float(_otto.syvyys) < 1.0:
				_vika("putoamispaikka liian matala (%.2f m)" % float(_otto.syvyys))
			if float(_otto.vene_m) < 3.0:
				_vika("putoamispaikka liian lähellä venettä (%.2f m)" % float(_otto.vene_m))
			await _tf(10)
			await _kuva("_01_rec")
			await _lahikuva("_02_pino_sivulta", vl.to_global(xf * Vector3(4.5, 2.2, z0 - 3.0)), vl.to_global(xf * Vector3(0, 1.0, z0 - 0.3)), 40.0)
			await _lahikuva("_03_pino_ylhaalta", vl.to_global(xf * Vector3(0.01, 7.0, z0 - 0.4)), vl.to_global(xf * Vector3(0, 0, z0 - 0.4)), 30.0)
			await _lahikuva("_04_kori_lahelta", vl.to_global(xf * Vector3(0.9, 1.1, z0 + 1.1)), vl.to_global(xf * Vector3(0, 0.5, z0)), 35.0)
			await _lahikuva("_04b_jalat_edesta", vl.to_global(xf * Vector3(0.0, 1.0, z0 + 2.0)), vl.to_global(xf * Vector3(0, 0.9, z0)), 30.0)
			await _lahikuva("_04c_jalat_sivulta", vl.to_global(xf * Vector3(2.0, 1.0, z0)), vl.to_global(xf * Vector3(0, 0.9, z0)), 30.0)
			await _kolme("_05_seisoja", hy, 1.0 + T5_ALKU * T5_KORI.y, 2.6)
			var lh: int = Asento.solids(hy, vl, 2.0)
			print("TEMPUT T5 seisojan läpimenot %d" % lh)
			if lh > 0:
				_vika("seisojan läpimenoja %d" % lh)
			_otto.t = -1.0
		_botti = koe == "onnistuu"
		var n := 0
		var kuvat := {}
		var th_max := 0.0
		while kuvaamassa() and n < 6000:
			th_max = maxf(th_max, absf(float(_otto.get("th", 0.0))))
			var vaihe: String = _otto.get("vaihe", "")
			if koe == "kaatuu" and not kuvat.has("kaatuu") and vaihe == "kaatuu" and float(_otto.get("lt", 0.0)) > 0.22:
				kuvat["kaatuu"] = 1
				print("TEMPUT T5 kaatuu: korit %d, t %.1f s" % [int(_otto.n), float(_otto.t)])
				await _kuva("_06_kaatuu")
			if koe == "kaatuu" and not kuvat.has("vesi") and vaihe == "vesi" and float(_otto.get("vt", 0.0)) > 0.15:
				kuvat["vesi"] = 1
				await _kuva("_07_roiske")
			if koe == "kaatuu" and not kuvat.has("vesi2") and vaihe == "vesi" and float(_otto.get("vt", 0.0)) > 1.6:
				kuvat["vesi2"] = 1
				await _lahikuva("_08_korit_kannella", vl.to_global(xf * Vector3(0.5, 4.5, z0 + 4.0)), vl.to_global(xf * Vector3(0, 0, z0)), 45.0)
			if koe == "onnistuu" and not kuvat.has("nosto") and vaihe == "nosto" and float(_otto.get("nt", 0.0)) > T5_NOSTO * 0.55:
				kuvat["nosto"] = 1
				await _kuva("_09_nosto")
			if koe == "onnistuu" and not kuvat.has("viisi") and int(_otto.get("n", 0)) == 5 and vaihe == "tasap" and float(_otto.get("kt", 0.0)) > 1.5:
				kuvat["viisi"] = 1
				await _kuva("_10_viisi_koria")
			if koe == "onnistuu" and not kuvat.has("seitseman") and int(_otto.get("n", 0)) == T5_MAX and float(_otto.get("kt", 0.0)) > 1.5:
				kuvat["seitseman"] = 1
				await _kuva("_11_seitseman_koria")
				var lh2: int = Asento.solids(hy, vl, 2.0)
				print("TEMPUT T5 seisojan läpimenot seitsemän korin päällä %d" % lh2)
				if lh2 > 0:
					_vika("seisojan läpimenoja pinon päällä %d" % lh2)
			await _tf(1)
			n += 1
		print("TEMPUT T5 %s: suurin kallistus %.2f rad, kuvat %s, katsomassa %s, viesti '%s'" % [koe, th_max, kuvat.keys(), gw.katsomassa(), game._msg.text.left(70)])
		if koe == "kaatuu" and (not game._msg.text.contains("Pino kaatui") or kuvat.size() < 3):
			_vika("ohjaamaton pino ei kaatunut järveen")
		if koe == "kaatuu" and (sovittu != "t5" or not w.visible):
			_vika("kaatumisen jälkeen sovittu tai pelaaja ei palannut")
		if koe == "onnistuu" and (not gw.katsomassa() or kuvat.size() < 3):
			_vika("ohjattu pino ei onnistunut")
	_botti = false
	game.get_tree().process_frame.disconnect(_keinu_botti)
	Input.action_release("left")
	Input.action_release("right")
	if not gw.katsomassa():
		return
	var nay: Array = gw._toisto.nayttelijat
	var hy2: Node3D = nay[0].node if not nay.is_empty() else null
	print("TEMPUT T5 toiston näyttelijöitä %d" % nay.size())
	if nay.size() < 1 + T5_MAX:
		_vika("korit puuttuvat toistosta")
	await _testi_toisto("_12_t5", func() -> Vector3: return hy2.global_position + Vector3(0, 1.6, 0) if is_instance_valid(hy2) else Vector3.ZERO, 9.0)
	print("TEMPUT T5: tehdyt %s, kasetti %s, askel %d, pelaaja näkyy %s, viesti '%s'" % [tehdyt.keys(), kasetti_vaala, askel, w.visible, game._msg.text.left(120)])
	if not tehdyt.has("t5") or not kasetti_vaala or not w.visible or w.get("controls_enabled") != true:
		_vika("kaljakorikeinu: palkinto tai pelaajan paluu puuttuu")
	if not game._msg.text.contains("Kalahattu"):
		_vika("kalahatun lisärepliikki puuttuu")


func _testi_vaala() -> void:
	var gw: Object = _gw()
	game.money = 100.0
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
	_eristys()
	if _v.is_empty() or gw.reiska() == null:
		_vika("Vaalan osaa ei rakennettu")
		return
	var reiska: Node3D = gw.reiska()
	# K1: ilman kameraa ei temppuja.
	gw.kamera = false
	var ilman: Array = game._talk_options("reiska").filter(func(o: Dictionary) -> bool: return str(o.id).begins_with("temput_"))
	gw.kamera = true
	var kanssa: Array = game._talk_options("reiska").filter(func(o: Dictionary) -> bool: return str(o.id).begins_with("temput_"))
	print("TEMPUT K1: ilman kameraa %d temppuvalintaa, kameran kanssa %d" % [ilman.size(), kanssa.size()])
	if not ilman.is_empty() or kanssa.size() < 2:
		_vika("temppuvalinnat eivät riipu kamerasta")
	# K2: ilman hattua harmaana, oma hattu päässä auki.
	game.hatut_omat = []
	game._set_hat("")
	var o0 := _valinta("reiska", "temput_t1")
	game.hatut_omat = ["sankko_puuilo", "kaljakypara", "ritari12"]
	game._set_hat("sankko_puuilo")
	var o1 := _valinta("reiska", "temput_t1")
	print("TEMPUT K2: ilman hattua %s ('%s'), sankko päässä %s" % [o0.get("enabled"), o0.get("reason"), o1.get("enabled")])
	if o0.get("enabled", true) or not o1.get("enabled", false):
		_vika("hattuehto ei toimi")
	print("TEMPUT Reiskan vihje: '%s'" % game._talk_hello("reiska"))
	var Asento: GDScript = load("res://tools/testit/asento.gd")
	var m: Node3D = vl.mummot
	var lapi := 0
	for g: Node3D in m._grans:
		lapi += Asento.solids(g, vl, 2.0)
	print("TEMPUT mummojen läpimenot %d" % lapi)
	if lapi > 0:
		_vika("mummojen läpimenoja %d" % lapi)
	await _testi_t1(mt, vl, reiska)
	game._set_hat("kaljakypara")
	await _testi_t2(mt, vl)
	game._set_hat("ritari12")
	await _testi_t3(mt, vl)
	await _testi_leviaminen(mt, vl)
	var cfg := ConfigFile.new()
	save_to(cfg)
	var ennen := [askel, kasetti_vaala, tehdyt.duplicate(), kuullut.duplicate()]
	_nollaa()
	load_from(cfg)
	print("TEMPUT tallennus: ennen %s, jälkeen %s" % [ennen, [askel, kasetti_vaala, tehdyt, kuullut]])
	if askel != ennen[0] or kasetti_vaala != ennen[1] or tehdyt.size() != (ennen[2] as Dictionary).size():
		_vika("tallennus ei säilynyt")


func _testi_t1(mt: Node3D, vl: Node3D, reiska: Node3D) -> void:
	var maine0: float = game.maine
	game._talk_open("reiska", reiska)
	await _tf(3)
	game._talk_choose("temput_t1")
	await _tf(3)
	if sovittu != "t1":
		_vika("mummoslalom ei sovittu")
		return
	if mt.on_foot != null:
		game._mopo_remount()
	var m: Node3D = vl.mummot
	var s: Vector3 = _v.t1_lahto
	var x := m.basis.x.normalized()
	mt.siirra("vaala", s, B.yaw_to((_v.t1_ohi as Vector3) - s))
	await _tf(20)
	await _tf(4)
	print("TEMPUT T1 vihje '%s', mummot %s, lähtö %s" % [game._hint.text, m.position.round(), s.round()])
	if not game._hint.text.contains("Mummoslalom"):
		_vika("mummoslalomin lähtövihje puuttuu")
	var yl: Vector3 = (s + (_v.t1_ohi as Vector3) + (_v.t1_maali as Vector3)) / 3.0
	await _lahikuva("_01_t1_reitti", vl.to_global(yl + Vector3(0, 38.0, 0) + vl.kmarket_face * 4.0), vl.to_global(yl), 50.0)
	await _lahikuva("_01_t1_lahto", vl.to_global(s - ((_v.t1_ohi as Vector3) - s).normalized() * 7.0 + Vector3(0, 3.0, 0)), m.global_position + Vector3(0, 0.5, 0), 55.0)
	_aloita("t1")
	await _tf(8)
	if not kuvaamassa():
		_vika("mummoslalom ei alkanut")
		return
	await _kuva("_02_t1_rec")
	await _tf(30)
	await _kolme("_03_t1_kuvaaja", reiska, 1.55, 1.6)
	_kuvaaja_mittaa(reiska, vl, "Reiska")
	# Rollaattorimummon kepin ulottuville: otto pieleen ja uusi yritys heti.
	_otto.t = 0.0
	var st: Vector3 = (m._stand as Node3D).global_position
	mt.mopo.global_position = st + vl.global_basis * vl.kmarket_face * 1.6 + Vector3(0, 0.6, 0)
	await _tf(3)
	print("TEMPUT T1 keppi: kuvaamassa %s, sovittu %s, viesti '%s'" % [kuvaamassa(), sovittu, game._msg.text.left(70)])
	if kuvaamassa() or sovittu != "t1" or not game._msg.text.contains("Rollaattorimummo"):
		_vika("kepin ulottuville ajo ei katkaissut ottoa")
	for yritys in 3:
		mt.mopo.global_position = vl.to_global(s + Vector3(0, 0.6, 0))
		mt.mopo.rotation.y = B.yaw_to((_v.t1_ohi as Vector3) - s)
		mt.mopo.set("speed", 0.0)
		await _tf(10)
		_aloita("t1")
		_otto.t = 0.0
		await _t1_aja(mt.mopo, vl, yritys == 0)
		await _tf(3)
		print("TEMPUT T1 yritys %d: kuvaamassa %s, katsomassa %s, viesti '%s'" % [yritys, kuvaamassa(), _gw().katsomassa(), game._msg.text.left(70)])
		if _gw().katsomassa():
			break
		if kuvaamassa():
			_pieleen("testi")
	var mp: Node3D = mt.mopo
	await _testi_toisto("_05_t1", func() -> Vector3: return mp.global_position + Vector3(0, 1.55, 0))
	print("TEMPUT T1: tehdyt %s, askel %d, maine %.0f -> %.0f, kasetti %s" % [tehdyt, askel, maine0, game.maine, kasetti_vaala])
	if not tehdyt.has("t1") or askel != 1 or absf(game.maine - maine0 - 1.0) > 0.01 or not kasetti_vaala:
		_vika("mummoslalom: palkinto, askel 1 tai maine väärin")
	if mp.get("controls_enabled") != true or not mp.is_physics_processing():
		_vika("mopon ohjaus ei palannut toiston jälkeen")


## Siirretty ajo tötsiltä penkin editse (3,2 m) ja maaliin. Mopon nopeudeksi ilmoitetaan 9 m/s (mummot ennakoivat karkin
## sen mukaan), mutta ohituksen jälkeen kaasu pohjaan 13 m/s: karkki putoaa taakse kuten pelaajan väistössä.
func _t1_aja(mp: Node3D, vl: Node3D, kuvaa: bool) -> void:
	var m: Node3D = vl.mummot
	var f: Vector3 = vl.kmarket_face.normalized()
	var pts: Array = [_v.t1_lahto, _v.t1_ohi, _v.t1_maali]
	var kuvattu := false
	for i in 2:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var u := 0.0
		var pit := Vector2(b.x - a.x, b.z - a.z).length()
		while u < 1.0 and kuvaamassa():
			u = minf(u + (9.0 if i == 0 else 13.0) * game.get_process_delta_time() / pit, 1.0)
			var p := a.lerp(b, u)
			p.y = vl.h(p.x, p.z) + 0.6
			mp.global_position = vl.to_global(p)
			mp.rotation.y = B.yaw_to(b - a)
			mp.set("speed", 9.0)
			mp.set("velocity", vl.global_basis * (b - a).normalized() * 9.0)
			await _tf(1)
			if kuvaa and not kuvattu and i == 1 and u > 0.25 and m.is_angry():
				kuvattu = true
				await _kuva("_04_t1_karkit")
	var n := 0
	while kuvaamassa() and n < 200:  # karkit ehtivät lentää loppuun
		mp.set("speed", 0.0)
		await _tf(1)
		n += 1


## Väli painettuna yhden ruudun ajan (kuten pelaaja).
func _paina(action: String) -> void:
	Input.action_press(action)
	await _tf(2)
	Input.action_release(action)


## Laiturihyppy: jänistys (liian aikaisin), mahalasku (ei painallusta) ja onnistunut hyppy viimeisellä metrillä.
func _testi_t2(mt: Node3D, vl: Node3D) -> void:
	game._talk_open("reiska", _gw().reiska())
	await _tf(3)
	game._talk_choose("temput_t2")
	await _tf(5)
	var r2: Node3D = _v.get("reiska2")
	if sovittu != "t2" or r2 == null or not r2.visible or _gw().reiska().visible:
		_vika("laiturihyppy: Reiska ei siirtynyt laiturille")
		return
	if mt.on_foot == null:
		game._mopo_dismount()
	await _tf(3)
	var w: Node3D = mt.on_foot
	var xf: Transform3D = _v.t2_xf
	var reuna: float = _v.t2_reuna
	w.global_position = vl.to_global(xf * Vector3(-0.6, 0.2, reuna - 2.6))
	await _tf(15)
	var dr := r2.global_position.distance_to(vl.to_global((vl.doors.filter(func(d: Dictionary) -> bool: return d.id == "lavalaituri")[0] as Dictionary).pos))
	print("TEMPUT T2 Reiska laiturilla %s, ovesta %.1f m, vihje '%s'" % [vl.to_local(r2.global_position).round(), dr, game._hint.text])
	await _lahikuva("_06_t2_laituri", vl.to_global(xf * Vector3(6.0, 3.5, reuna - 9.0)), vl.to_global(xf * Vector3(0, 0.5, reuna - 2.0)), 50.0)
	for koe in ["jaanis", "maha", "hyppy"]:
		game._talk_open("reiska_laituri", r2)
		await _tf(3)
		game._talk_choose("temput_t2_rec")
		await _tf(2)
		if not kuvaamassa():
			_vika("laiturihyppy ei alkanut (%s)" % koe)
			return
		if koe == "jaanis":
			print("TEMPUT T2 mitat: kansi vedestä %.2f m, laskeutuminen %.2f m reunasta, syvyys %.2f m, veneeseen %.2f m" % [
				(_otto.xf as Transform3D).origin.y - float(_otto.vesi_y), T2_JUOKSU * _t2_lento((_otto.xf as Transform3D).origin.y - float(_otto.vesi_y)),
				float(_otto.syvyys), float(_otto.vene_m)])
			if float(_otto.syvyys) < 1.0:  # Vaalan vesi on mallissa 1,2 m pohjan yllä (vaala.gd water_y)
				_vika("laskeutumispaikka liian matala (%.2f m)" % float(_otto.syvyys))
			if float(_otto.vene_m) < 3.0:
				_vika("laskeutumispaikka liian lähellä venettä (%.2f m)" % float(_otto.vene_m))
		if koe == "hyppy":
			await _tf(10)
			await _kuva("_07_t2_rec")
			var hy: Node3D = _otto.hyppaaja
			await _kolme("_08_t2_hyppaaja", hy, 1.0, 2.6)
			await _kolme("_09_t2_kuvaaja", r2, 1.55, 1.6)
			_kuvaaja_mittaa(r2, vl, "Reiska laiturilla")
			var Asento: GDScript = load("res://tools/testit/asento.gd")
			var lh: int = Asento.solids(hy, vl, 2.0)
			print("TEMPUT T2 hyppääjän läpimenot laiturilla %d" % lh)
			if lh > 0:
				_vika("hyppääjän läpimenoja %d" % lh)
			_otto.t = -1.0  # kuvat veivät lähtölaskennan: uusi sekunti ennen juoksua
		var n := 0
		while kuvaamassa() and float(_otto.t) < 0.0 and n < 2000:
			await _tf(1)
			n += 1
		var painettu := false
		var kuvat := {}
		while kuvaamassa() and n < 4000:
			var z: float = _otto.get("z", 0.0)
			if koe == "jaanis" and not painettu and z >= 8.0:
				painettu = true
				await _paina("jump")
				continue
			if koe == "hyppy" and not painettu and z >= reuna - T2_IKKUNA * 0.6:
				painettu = true
				await _paina("jump")
				continue
			if koe == "hyppy" and not kuvat.has("juoksu") and z >= reuna - 4.0:
				kuvat["juoksu"] = 1
				await _kuva("_10_t2_juoksu")
			if koe == "hyppy" and not kuvat.has("ilma") and _otto.get("vaihe") == "ilma" and float(_otto.get("lt", 0.0)) > 0.2:
				kuvat["ilma"] = 1
				await _kuva("_11_t2_ilmassa")
			if koe == "hyppy" and not kuvat.has("roiske") and _otto.get("vaihe") == "vesi" and float(_otto.get("vt", 0.0)) > 0.12:
				kuvat["roiske"] = 1
				print("TEMPUT T2 hyppy %.2f m, vesi %s" % [float(_otto.get("hyppy_m", 0.0)), (_otto.hyppaaja as Node3D).global_position.round()])
				await _kuva("_12_t2_roiske")
			await _tf(1)
			n += 1
		print("TEMPUT T2 %s: kuvaamassa %s, katsomassa %s, viesti '%s'" % [koe, kuvaamassa(), _gw().katsomassa(), game._msg.text.left(70)])
		if koe == "jaanis" and not game._msg.text.contains("Jänistit"):
			_vika("liian aikainen hyppy ei mennyt pieleen")
		if koe == "maha" and not game._msg.text.contains("Mahalasku"):
			_vika("painamaton hyppy ei mennyt pieleen")
		if koe != "hyppy" and (sovittu != "t2" or not w.visible):
			_vika("pieleen menneen hypyn jälkeen sovittu tai pelaaja ei palannut")
		if koe == "hyppy" and not _gw().katsomassa():
			_vika("onnistunut hyppy ei alkanut toistona")
	if not _gw().katsomassa():
		return
	var nay: Array = _gw()._toisto.nayttelijat
	var hy2: Node3D = nay[0].node if not nay.is_empty() else null
	var rt: float = _toisto_roiske.get("t", 1.0)
	await _testi_toisto("_13_t2", func() -> Vector3: return hy2.global_position + Vector3(0, 1.6, 0) if is_instance_valid(hy2) else Vector3.ZERO, rt + 0.15)
	print("TEMPUT T2: tehdyt %s, pelaaja näkyy %s, kamera %s" % [tehdyt.keys(), w.visible, game.get_viewport().get_camera_3d().get_parent().name if game.get_viewport().get_camera_3d() != null else "-"])
	if not tehdyt.has("t2") or not w.visible or w.get("controls_enabled") != true:
		_vika("laiturihyppy: palkinto tai pelaajan paluu puuttuu")


## Ritarikiihdytys: mopopoikien valinta, kisa (testissä vastustaja hidas, jotta voitto on varma), toisto ja kypärä.
func _testi_t3(mt: Node3D, vl: Node3D) -> void:
	if mt.on_foot == null:
		game._mopo_dismount()
	await _tf(2)
	var kd: Dictionary = vl.doors.filter(func(d: Dictionary) -> bool: return d.id == "kiihdytys")[0]
	game.walker_out.global_position = mt.to_global(vl.race_spot + Vector3(0, 0.5, 0) + (kd.out as Vector3) * 3.0)
	await _tf(15)
	game._on_vaala_door("kiihdytys")
	await _tf(3)
	var o3 := _valinta("mopopojat", "temput_t3")
	print("TEMPUT T3 valinta '%s' %s" % [o3.get("text"), o3.get("enabled")])
	if o3.is_empty() or not o3.enabled:
		_vika("ritarikiihdytyksen valinta puuttuu")
		game._talk_box.close()
		return
	game._talk_choose("temput_t3")
	await _tf(5)
	var rc: Node3D = game._race
	if rc == null or not kuvaamassa():
		_vika("ritarikiihdytys ei alkanut")
		return
	rc.opp_skill = 0.0
	rc._opp_react = 0.9
	var my: Node3D = rc._my_model
	await _tf(10)
	await _kuva("_14_t3_valot")
	var kuski: Node3D = null
	for c in my.get_children():
		if c.has_meta("player_body"):
			kuski = c
	if kuski != null:
		var hp: Vector3 = kuski.to_global(kuski.bone_position("Head"))
		var f := -my.global_basis.z.normalized()
		await _lahikuva("_15_t3_kypara_edesta", hp + f * 1.6 + Vector3(0, 0.1, 0), hp, 35.0)
		await _lahikuva("_15_t3_kypara_sivulta", hp - my.global_basis.x * 1.6 + Vector3(0, 0.1, 0), hp, 35.0)
	else:
		_vika("kuskia ei löytynyt kisamallista")
	var jani: Node3D = _otto.kuvaaja
	await _kolme("_16_t3_kuvaaja", jani, 1.5, 1.6)
	_kuvaaja_mittaa(jani, vl, "Tunturi-Jani")
	rc._t = 0.0  # kuvat veivät lähtövalojen ajan: valot alusta
	rc._green_at = 0.0
	Input.action_press("forward")
	var t0 := Time.get_ticks_msec()
	var kuvattu := false
	while is_instance_valid(rc) and rc._phase != "done" and Time.get_ticks_msec() - t0 < 240000:
		if rc._phase == "race":
			var r: float = rc._rpm(rc._me)
			if r > 0.86 and rc._me.gear < 3 and rc._me.shift <= 0.0:
				await _paina("jump")
				continue
			if not kuvattu and float(rc._me.s) > 60.0:
				kuvattu = true
				await _kuva("_17_t3_ajo")
		await _tf(1)
	Input.action_release("forward")
	print("TEMPUT T3 tulos: oma %.2f, Pete %.2f" % [float(rc._me.time), float(rc._opp.time)] if is_instance_valid(rc) else "TEMPUT T3 kisa vapautui")
	var n := 0
	while not _gw().katsomassa() and n < 600:
		await _tf(1)
		n += 1
	if not _gw().katsomassa():
		_vika("ritarikiihdytyksen toisto ei alkanut (viesti '%s')" % game._msg.text.left(60))
		return
	var nay: Array = _gw()._toisto.nayttelijat
	var mm: Node3D = nay[0].node
	await _testi_toisto("_18_t3", func() -> Vector3: return mm.global_position + Vector3(0, 1.55, 0) if is_instance_valid(mm) else Vector3.ZERO)
	print("TEMPUT T3: tehdyt %s, tila %s, rahaa %.0f" % [tehdyt.keys(), game.state, game.money])
	if not tehdyt.has("t3"):
		_vika("ritarikiihdytys ei kirjautunut")
	if is_instance_valid(mm):
		_vika("kisamalli jäi toiston jälkeen")


## Leviäminen Vaalassa: Hannu-Matti (askel 2) ja Zabukin pojat (askel 3), maine ennen ja jälkeen.
func _testi_leviaminen(mt: Node3D, vl: Node3D) -> void:
	var hm: Node3D = _v.get("hannu")
	if hm == null:
		_vika("Hannu-Mattia ei rakennettu")
		return
	var Asento: GDScript = load("res://tools/testit/asento.gd")
	var lh: int = Asento.solids(hm, vl, 2.0)
	if lh > 0:
		_vika("Hannu-Matin läpimenoja %d" % lh)
	print("TEMPUT pojat ennen askelta 2: '%s'" % game._talk_hello("mopopojat"))
	if askel != 1:
		_vika("askel nousi ennen Hannu-Matin kopiota (%d)" % askel)
	if mt.on_foot == null:
		game._mopo_dismount()
	game.walker_out.global_position = hm.global_position - hm.global_basis.z * 1.5 + Vector3(0, 0.3, 0)
	await _tf(10)
	print("TEMPUT Hannu-Matti vihje '%s'" % game._hint.text)
	await _lahikuva("_19_hannumatti", hm.global_position - hm.global_basis.z * 3.0 + Vector3(0, 1.7, 0) + hm.global_basis.x, hm.global_position + Vector3(0, 1.1, 0), 45.0)
	var m1: float = game.maine
	game._talk_open("hannumatti", hm)
	await _tf(3)
	game._talk_choose("temput_kopio")
	await _tf(2)
	game._talk_box.close()
	var m2: float = game.maine
	var pojat: String = game._talk_hello("mopopojat")
	var m3: float = game.maine
	var pojat2: String = game._talk_hello("mopopojat")
	print("TEMPUT leviäminen: askel %d, maine %.0f -> %.0f (Hannu-Matti) -> %.0f (pojat '%s'), toinen kerta '%s'" % [askel, m1, m2, m3, pojat.left(40), pojat2.left(40)])
	if askel != 3 or absf(m2 - m1 - 1.0) > 0.01 or absf(m3 - m2 - 1.0) > 0.01 or pojat != POJAT_ASKEL3 or pojat2 == POJAT_ASKEL3:
		_vika("leviäminen askeleet 2–3 tai maine väärin")
	var m4: float = game.maine
	_askel(3)
	if game.maine != m4:
		_vika("sama askel nosti mainetta toiseen kertaan")


func _testi_kajaani() -> void:
	var gw: Object = _gw()
	gw.kamera = true
	gw.asennettu = true
	kasetti_vaala = true
	tehdyt = {"t1": game.day}
	askel = 1
	game.hatut_omat = ["sankko_tokmanni"]
	game._set_hat("sankko_tokmanni")
	game.money = 100.0
	game._ensure_kajaani()
	game.kajaani.ensure_built()
	game._enter_kajaani()
	await _tf(40)
	_eristys()
	var k: Node3D = game.kajaani
	if _k.is_empty() or gw._k.is_empty():
		_vika("Kajaanin osaa ei rakennettu")
		return
	var muijat: Array = _k.muijat
	var Asento: GDScript = load("res://tools/testit/asento.gd")
	var lapi := 0
	for mu: Node3D in muijat:
		lapi += Asento.solids(mu, k, 2.0)
	print("TEMPUT torin mummot %s, läpimenot %d" % [muijat.map(func(mu: Node3D) -> Vector3: return mu.position.round()), lapi])
	if lapi > 0:
		_vika("torin mummojen läpimenoja %d" % lapi)
	# Ennen Kimmon kopiota ei reaktioita (K10).
	var mp0: Vector3 = (muijat[0] as Node3D).position
	k.walker.position = mp0 + Vector3(2.5, 0.3, 1.5)
	await _tf(30)
	var kuplat0: Array = muijat.map(func(mu: Node3D) -> String: return (mu.get_meta("kupla") as Label3D).text)
	var ok1 := _valinta("videokimmo", "temput_kimmo")
	print("TEMPUT K10 ennen kopiota: kuplat %s, kopiovalinta %s ('%s')" % [kuplat0, ok1.get("enabled"), ok1.get("reason")])
	if kuplat0.any(func(t: String) -> bool: return t != ""):
		_vika("torin mummot reagoivat ilman nauhaa")
	if ok1.get("enabled", true):
		_vika("Kimmo kopioi ennen askelta 2")
	askel = 2
	var kimmo: Node3D = gw._k.kimmo
	var kf := -kimmo.global_basis.z
	k.walker.position = kimmo.position + Vector3(kf.x, 0, kf.z) * 1.6 + Vector3(0, 0.3, 0)
	await _tf(6)
	var o4 := _valinta("videokimmo", "temput_t4")
	game._talk_open("videokimmo", kimmo)
	await _tf(3)
	game._talk_choose("temput_kimmo")
	await _tf(2)
	print("TEMPUT Kimmo: kopio %s, vastaus '%s'" % [kimmo_kopio, game._talk_box.get("_text") if game._talk_box.get("_text") != null else ""])
	game._talk_box.close()
	await _tf(2)
	if not kimmo_kopio or not o4.is_empty():
		_vika("Kimmon kopio ei onnistunut tai T4 näkyi ennen kopiota")
	var o4b := _valinta("videokimmo", "temput_t4")
	print("TEMPUT T4 askeleella 2: %s ('%s')" % [o4b.get("enabled"), o4b.get("reason")])
	if o4b.get("enabled", true):
		_vika("sankkoralli auki ennen askelta 3")
	k.walker.position = mp0 + Vector3(2.5, 0.3, 1.5)
	# Kuplat vuorottelevat (bubble.gd): toinen mummo puhuu vasta, kun ensimmäisen repliikki on luettu. Kerätään 9 s.
	var kuplat1: Array = ["", ""]
	var t_k := 0.0
	while t_k < 9.0:
		await _tf(1)
		t_k += game.get_process_delta_time()
		for i in muijat.size():
			var kt: String = (muijat[i].get_meta("kupla") as Label3D).text
			if kt != "" and kuplat1[i] == "":
				kuplat1[i] = kt
		if kuplat1[0] != "" and kuplat1[1] != "" and t_k > 1.0:
			break
	print("TEMPUT torin reaktiot kopion jälkeen: %s (%.1f s)" % [kuplat1, t_k])
	if kuplat1.filter(func(t: String) -> bool: return t != "").size() < 2:
		_vika("torilla alle 2 reaktiota kopion jälkeen")
	var mc: Vector3 = ((muijat[0] as Node3D).global_position + (muijat[1] as Node3D).global_position) / 2.0
	await _lahikuva("_20_tori_reaktio", k.walker.global_position + Vector3(0, 2.0, 0) + (k.walker.global_position - mc).normalized() * 2.5, mc + Vector3(0, 1.3, 0), 50.0)
	askel = 3
	var aili: String = hello("kirppisaili")
	var kimmo_rivi: String = game._talk_hello("videokimmo")
	print("TEMPUT Aili '%s', Kimmo '%s'" % [aili.left(50), kimmo_rivi.left(50)])
	if aili != AILI_ASKEL3 or kimmo_rivi != KIMMO_T4:
		_vika("Ailin tai Kimmon askel 3 -repliikki puuttuu")
	var o4c := _valinta("videokimmo", "temput_t4")
	if not o4c.get("enabled", false):
		_vika("sankkoralli ei auennut askeleella 3")
	game._talk_open("videokimmo", kimmo)
	await _tf(3)
	game._talk_choose("temput_t4")
	await _tf(3)
	if sovittu != "t4":
		_vika("sankkorallia ei sovittu")
		return
	k._mopo_on()
	var lahto: Vector3 = gw._k.lahto
	k.mopo.position = lahto + Vector3(0, 0.6, 0)
	await _tf(10)
	print("TEMPUT T4 vihje '%s'" % game._hint.text)
	if not game._hint.text.contains("sankkoralli"):
		_vika("sankkorallin lähtövihje puuttuu")
	var maine0: float = game.maine
	_aloita("t4")
	await _tf(10)
	if not kuvaamassa():
		_vika("sankkoralli ei alkanut")
		return
	await _kuva("_21_t4_rec")
	_otto.t = 0.0
	await _t4_aja(k.mopo, k)
	await _tf(4)
	var mp: Node3D = k.mopo
	await _testi_toisto("_22_t4", func() -> Vector3: return mp.global_position + Vector3(0, 1.55, 0))
	print("TEMPUT T4: tehdyt %s, maine %.0f -> %.0f, legenda %s, kasetti %s" % [tehdyt.keys(), maine0, game.maine,
		game.endings.counts.has("vhs_kuuluisuus"), kasetti_kajaani])
	if not tehdyt.has("t4") or absf(game.maine - maine0 - 2.0) > 0.01 or not game.endings.counts.has("vhs_kuuluisuus") or not kasetti_kajaani:
		_vika("sankkorallin palkinto, maine +2 tai legenda puuttuu")
	var cfg := ConfigFile.new()
	save_to(cfg)
	_nollaa()
	load_from(cfg)
	print("TEMPUT tallennus Kajaani: askel %d, kopio %s, kasetti %s, tehdyt %s" % [askel, kimmo_kopio, kasetti_kajaani, tehdyt.keys()])
	if askel != 3 or not kimmo_kopio or not kasetti_kajaani or not tehdyt.has("t4"):
		_vika("tallennus ei säilynyt (Kajaani)")


## Mopo siirretään tarkastuspisteeltä toiselle reittiä pitkin (getaway.gd _aja_reitti), kuvat puolivälistä.
func _t4_aja(mp: Node3D, world: Node3D) -> void:
	var reitti: Array = _otto.reitti
	var pisteet: Array = _otto.pisteet
	var prev := 0
	var kuvattu := false
	for n in pisteet.size():
		var pi: int = pisteet[n]
		# Mopon nopeudella 14 m/s reittinäytteeltä toiselle (nauha ja Kimmon perässä ajava kamera kuten pelatessa).
		for i in range(prev, pi):
			var a: Vector3 = reitti[i]
			var b: Vector3 = reitti[i + 1]
			var pit := maxf(a.distance_to(b), 0.01)
			var u := 0.0
			while u < 1.0:
				if _otto.is_empty():
					return
				u = minf(u + 14.0 * game.get_process_delta_time() / pit, 1.0)
				mp.global_position = world.to_global(a.lerp(b, u) + Vector3(0, 0.6, 0))
				if pit > 0.1:
					mp.rotation.y = B.yaw_to(b - a)
				mp.set("speed", 14.0)
				await _tf(1)
			if not kuvattu and n == 1 and i > (prev + pi) / 2:
				kuvattu = true
				await _kuva("_21_t4_ajo")
		if _otto.is_empty():
			return
		mp.global_position = world.to_global((reitti[pi] as Vector3) + Vector3(0, 0.6, 0))
		await _tf(3)
		prev = pi
