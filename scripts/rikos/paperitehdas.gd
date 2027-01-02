extends "res://scripts/rikos/osa.gd"
## Luku 7 Kajaani (#170), rehellinen tie: paperitehtaan sijaisuus. Kaksi suositusta kolmesta (Santtu luottamus >= 70,
## Kaisuan isäntä luvun 2 jälkeen, työkkärin kortti + kertausharjoitus läpi), Pitkän Tanelin Tero puhuu työnjohtajalle,
## portti Tehdaskadun päässä ja päivävuoro. Liput: suositus_santtu, suositus_isanta, tehdas_suositukset, tehdas_tero,
## tehdas_palkattu, tehdas_vuoro (ja kirjasto_tunnistus). Vaihe quests.gd luku_kajaani k7_tehdas, edistyminen
## "tehdas_suositukset".
##
## Portti: OSM:n Tehdaskatu (23015046) päättyy kävelyalueen länsireunaan (−1207,9; −1071,5); sen jatke kulkee
## Renforsin Rantaan tehtaalle (kajaani.gd MILL, lavaste kävelyalueen ulkopuolella). Portti, puomi, vartijakoppi ja kyltti
## rakennetaan tänne tick_kajaani:ssa kerran (kuten tunneli.gd). Kyltin nimi vaihtuu UPM-Kymmeneksi samana pelipäivänä
## kuin Tanelin viiri (main.gd UPM_PAIVA). Portin tarkka 90-luvun paikka ja ulkoasu ovat ARVAUS (ei kuvaa).
##
## Kirjaston tunnistus (V-254 (3)): Kajaanin pääkirjaston kirjastonhoitaja tunnistaa Vaalan pelintekijän kerran.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")

const SANTTU_RAJA := 70.0  # Santun luottamus suositukseen
const SUOSITUKSIA := 2  # tarvitaan kolmesta lähteestä
const HUMALA_RAJA := 0.3  # vuoroon ei tulla humalassa (sama raja kuin main.gd:n muissa töissä)
const PALKKA := 60.0
const VUORO_MIN := 480.0
## Vuoron aloitus portilla. Portti aukeaa seitsemältä, mutta peli herää kahdeksalta (main.gd DAY_START) ja Vaalasta
## tulee junalla tai linja-autolla runsas tunti: ikkuna jatkuu yhteentoista, jotta vuoroon ehtii Vaalasta.
const VUORO_ALKU := Vector2(7 * 60, 11 * 60)
const PAIKALLA := Vector2(6 * 60, 16 * 60)  # Pöllänen portilla arkisin
const KUUMUUS := -5.0
const TEHDASKATU_LOPPU := Vector2(-1207.9, -1071.5)  # OSM 23015046 viimeinen piste kävelyalueen reunalla
const TEHDASKATU_EDELLINEN := Vector2(-1119.4, -993.6)
const PORTTI_TAKA := 6.0  # puomi näin monta metriä kadun päästä kaupunkiin päin (kävelyalueen sisällä)
const NAKYY_R := 320.0
const PUHE_R := 2.6
const PORTTI_R := 9.0

const SANTTU_KYSY := "Suosittelisitko mua paperitehtaalle?"
const SANTTU_OK := "Suosittelen. Soitan sinne, että Paapelin Santtu takaa. Jos sössit, se on mun nimi."
const SANTTU_EI := "Vielä en. Näytä vähän aikaa, että sää jaksat."
const ISANTA_OK := "Suosittelen. Sää teit talkoot ku omat työt. Kirjotan paperin."
const ISANTA_EI := "Talkoot ensin loppuun, sitte puhutaan."
const TERO_HELLO := "Työasioita? Väännetään ensin."
const TERO_VAJAA := "Tuo pari suositusta. Tyhjän kanssa en mene."
const TERO_OK := "Kaks suositusta ja mut voitettu. Mää puhun Pölläselle. Aamulla portille, Tehdaskadun päähän. Portti aukee seittemältä."
const TERO_VOITA := "Ensin kättä. Mää en suosittele miestä, jota en oo mitannu."
const POLLANEN_ENNEN := "Sijaisia otetaan suosituksilla. Tunnetko ketään tehtaalta?"
const POLLANEN_TERO := "Pöllänen. Tero sano, että sää oot se Vaalan vahva mies."
const POLLANEN_PALKKAUS := "Paperit kunnossa. Sijaisuus rullavarastoon, päivävuoro. Haalarit kopista."
## Suosittelijan rivi Pölläsen palkkauspuheessa.
const POLLANEN_SUOSITUS := {
	"santtu": "Paapelin Santtu soitti eilen. Sen sanaan mää luotan.",
	"isanta": "Kaisuan isännän paperi. Talkoomiehiä tarvitaan rullavarastossakin.",
	"kortti": "Virkailijan kortti ja kertauksen paperit. Armeija opettaa ainakin ajoissa tulemaan.",
}
const POLLANEN_HELLO := ["Huomenta. Rullat ei ite liiku.", "Haalarit päälle ja trukille.", "No, Vaalan mies. Vuoroon?"]
const POLLANEN_TEHTY := "Hyvä päivä. Huomenna taas, seittemältä."
const POLLANEN_TEHDAS := ["Kaks konetta pyörii yötä päivää. Sanomalehtipaperia, rullat lähtee junalla satamaan.",
	"Rullavarastossa punnitaan, tarroitetaan ja lastataan. Trukilla, ei käsin. Selkä kiittää.",
	"Kolmivuoro. Aamu kuudesta kahteen, ilta kahdesta kymmeneen, yö siitä eteenpäin. Sijainen saa päivävuoron."]
const VUORO_TXT := "Kahdeksan tuntia trukkia, punnitusta ja tarroja. Huomenna uudestaan."
const KIRJASTO_TXT := "Hetkinen. Sää oot se Vaalan pelintekijä! Vaalan Seudun Lehdessä oli juttu sun pelistä."
const TERO_VIHJE := "[E] Puhu Terolle: työasioita (tai kädenvääntö)"
const TERO_VIHJE_VANHA := "[E] Haasta Tero kädenvääntöön (häviäjä tarjoaa)"

var vuorot := 0
var vuoro_day := -1
var tavattu := false  # Pöllänen tavattu portilla

var _root: Node3D
var _pollanen: Node3D
var _kyltti: Node3D
var _kyltti_upm := false
var _base_y := 0.0


func _init() -> void:
	talkers = ["tero", "tyonjohtaja"]


func _t():
	return game.quests.tarina


func _lippu(n: String) -> bool:
	return _t().lippu(n)


## Tehdas on ajankohtainen näytöksessä 3, kunnes on palkattu.
func ajankohtainen() -> bool:
	return int(_t().naytos) >= 3


## Saadut suositukset: "santtu", "isanta", "kortti" (työkkärin kortti ja kertausharjoitus läpi lasketaan lipuista).
func suositukset() -> Array:
	var s: Array = []
	if _lippu("suositus_santtu"):
		s.append("santtu")
	if _lippu("suositus_isanta"):
		s.append("isanta")
	if _kortti_ok():
		s.append("kortti")
	return s


func _kortti_ok() -> bool:
	return _lippu("tyokkari_kortti") and "ammunta_lapi" in game.tilat.firsts


## Kaksi suositusta: lippu tehdas_suositukset (kerran). true = lippu nousi nyt.
func _tarkista_suositukset() -> bool:
	if _lippu("tehdas_suositukset") or suositukset().size() < SUOSITUKSIA:
		return false
	_t().aseta_lippu("tehdas_suositukset")
	game.quests.sync(game.tilat.firsts, game.quest_flag)
	game.tilat.first("tehdas_suositukset", 0.3)
	return true


func _info_suositukset() -> String:
	var n: int = suositukset().size()
	if n >= SUOSITUKSIA:
		return "Suosituksia %d / %d: kunnossa. Pitkän Tanelin Tero puhuu työnjohtajalle, kun voitat sen kädenväännössä." % [n, SUOSITUKSIA]
	return "Suosituksia paperitehtaalle %d / %d." % [n, SUOSITUKSIA]


func pollanen_paikalla() -> bool:
	return game._weekday() < 5 and game._between(game.clock_min, PAIKALLA)


## Vuoron ehto: [ok, syy].
func vuoro_ehto() -> Array:
	if vuoro_day == game.day:
		return [false, "tämän päivän vuoro on tehty"]
	if game._weekday() >= 5:
		return [false, "vuoroja on vain arkisin"]
	if not game._between(game.clock_min, VUORO_ALKU):
		return [false, "vuoro alkaa portilla klo 7–11"]
	if float(game.tilat.value("humala")) > HUMALA_RAJA:
		return [false, "humalassa ei tulla töihin"]
	return [true, ""]


# --- Portti ----------------------------------------------------------------------------------------------------------

static func kadun_suunta() -> Vector2:
	return (TEHDASKATU_LOPPU - TEHDASKATU_EDELLINEN).normalized()  # tehtaalle päin (länsilounas)


## Puomin keskikohta kadulla (maailman xz, Kajaanin paikalliset koordinaatit).
static func portti_xz() -> Vector2:
	return TEHDASKATU_LOPPU - kadun_suunta() * PORTTI_TAKA


## Portin paikallinen piste (x kadun poikki, z kaupunkiin päin) Kajaanin koordinaatteihin, y maanpinnasta.
func _p(k: Node3D, x: float, z: float, y := 0.0) -> Vector3:
	var g := _root.transform * Vector3(x, 0, z)
	return Vector3(x, k.h(g.x, g.z) - _base_y + y, z)


func _rakenna(k: Node3D) -> void:
	_root = Node3D.new()
	_root.name = "Paperitehdas"
	k.add_child(_root)
	var g := portti_xz()
	var d := kadun_suunta()
	_base_y = k.h(g.x, g.y)
	_root.position = Vector3(g.x, _base_y, g.y)
	_root.rotation.y = B.yaw_to(Vector3(d.x, 0, d.y))  # paikallinen -Z tehtaalle, +Z kaupunkiin (pelaaja tulee +Z:sta)
	var steel := Color(0.42, 0.44, 0.46)
	var dark := Color(0.16, 0.17, 0.18)
	# Puomin tolpat (keltamustat) ja puomi (punavalkoinen) kadun poikki; vastapään tuki.
	for x: float in [-5.2, 5.2]:
		var py := _p(k, x, 0.0).y
		B.box(_root, Vector3(0.32, 1.15, 0.32), Vector3(x, py + 0.575, 0.0), Color(0.95, 0.75, 0.1))
		for i in 3:
			B.mesh(_root, B.boxm(Vector3(0.33, 0.12, 0.33)), Vector3(x, py + 0.2 + i * 0.32, 0.0), dark)
	var arm_y := _p(k, -5.2, 0.0).y + 1.05
	var seg := 10.4 / 13.0
	for i in 13:
		var x0 := -5.0 + seg * (i + 0.5)
		B.mesh(_root, B.boxm(Vector3(seg, 0.14, 0.1)), Vector3(x0 - 0.1, arm_y, 0.0), Color(0.85, 0.08, 0.06) if i % 2 == 0
			else Color(0.96, 0.96, 0.94))
	var arm_body := StaticBody3D.new()
	_root.add_child(arm_body)
	arm_body.add_child(B.box_shape(Vector3(10.4, 1.2, 0.3), Vector3(0, arm_y - 0.45, 0.0)))
	B.mesh(_root, B.boxm(Vector3(0.6, 0.5, 0.5)), Vector3(-5.2, arm_y, 0.0), Color(0.95, 0.75, 0.1))  # puomin moottorikotelo
	# Verkkoaita kummallekin puolelle: tolpat, ylä- ja alaputki ja läpikuultava verkko.
	var net := StandardMaterial3D.new()
	net.albedo_color = Color(0.55, 0.58, 0.6, 0.35)
	net.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	net.cull_mode = BaseMaterial3D.CULL_DISABLED
	for side: float in [-1.0, 1.0]:
		var x_a := side * 6.0
		var x_b := x_a
		while absf(x_b) < 22.0:  # aita rantaan asti, ei veteen (kadun vasemmalla puolella on joki)
			var gq := _root.transform * Vector3(x_b + side * 1.0, 0, 0)
			if k.is_water(gq.x, gq.z):
				break
			x_b += side * 1.0
		if absf(x_b - x_a) < 2.0:
			continue
		var n := int(absf(x_b - x_a) / 2.5) + 1
		for i in n + 1:
			var x := lerpf(x_a, x_b, float(i) / n)
			var yy := _p(k, x, 0.0).y
			B.mesh(_root, B.cyl(0.04, 0.04, 2.1, 6), Vector3(x, yy + 1.05, 0.0), steel)
			if i < n:
				var x2 := lerpf(x_a, x_b, float(i + 1) / n)
				var ym := (yy + _p(k, x2, 0.0).y) * 0.5
				var w := absf(x2 - x)
				var mi := B.mesh(_root, B.boxm(Vector3(w, 1.9, 0.01)), Vector3((x + x2) * 0.5, ym + 1.0, 0.0), Color.WHITE)
				mi.material_override = net
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				for ry: float in [0.1, 2.05]:
					B.mesh(_root, B.boxm(Vector3(w, 0.04, 0.04)), Vector3((x + x2) * 0.5, ym + ry, 0.0), steel)
		var fb := StaticBody3D.new()
		_root.add_child(fb)
		fb.add_child(B.box_shape(Vector3(absf(x_b - x_a), 2.2, 0.2), Vector3((x_a + x_b) * 0.5, _p(k, (x_a + x_b) * 0.5, 0.0).y + 1.1, 0.0)))
	# Vartijakoppi kadun oikealla puolella (+X) kaupungin puolella puomia: valkoinen peltikoppi, ikkunat, ovi ja katos.
	var kc := Vector3(8.4, 0, 2.2)
	var ky := _p(k, kc.x, kc.z).y
	var koppi := Node3D.new()
	_root.add_child(koppi)
	koppi.position = Vector3(kc.x, ky, kc.z)
	B.mesh(koppi, B.boxm(Vector3(2.8, 0.35, 2.8)), Vector3(0, 0.1, 0), Color(0.55, 0.55, 0.53))  # betonisokkeli
	B.box(koppi, Vector3(2.4, 2.3, 2.4), Vector3(0, 1.4, 0), Color(0.92, 0.92, 0.88))
	B.mesh(koppi, B.boxm(Vector3(3.0, 0.18, 3.0)), Vector3(0, 2.64, 0), Color(0.08, 0.16, 0.42))  # räystäs
	var glass := Color(0.22, 0.3, 0.36)
	B.mesh(koppi, B.boxm(Vector3(1.9, 0.9, 0.04)), Vector3(0, 1.75, 1.21), glass)  # kaupunkiin päin
	B.mesh(koppi, B.boxm(Vector3(0.04, 0.9, 1.9)), Vector3(-1.21, 1.75, 0), glass)  # kadulle päin
	B.mesh(koppi, B.boxm(Vector3(0.04, 0.9, 1.0)), Vector3(1.21, 1.75, -0.5), glass)
	B.mesh(koppi, B.boxm(Vector3(2.0, 0.06, 0.25)), Vector3(0, 1.28, 1.3), Color(0.5, 0.5, 0.52))  # ikkunalauta
	B.mesh(koppi, B.boxm(Vector3(0.04, 1.95, 0.85)), Vector3(1.22, 1.22, 0.65), Color(0.08, 0.16, 0.42))  # ovi
	B.mesh(koppi, B.boxm(Vector3(0.06, 0.04, 0.14)), Vector3(1.26, 1.15, 0.35), Color(0.75, 0.75, 0.7))  # kahva
	# Kirjoitusalusta ja termos ikkunalaudalla.
	B.mesh(koppi, B.boxm(Vector3(0.24, 0.015, 0.32)), Vector3(-0.5, 1.32, 1.3), Color(0.55, 0.4, 0.25))
	B.mesh(koppi, B.boxm(Vector3(0.2, 0.01, 0.26)), Vector3(-0.5, 1.33, 1.3), Color(0.96, 0.96, 0.94))
	B.mesh(koppi, B.cyl(0.04, 0.04, 0.26, 10), Vector3(0.6, 1.44, 1.3), Color(0.15, 0.35, 0.6))
	var vuoro_kyltti := B.sign_plate(koppi, "PORTTI 1\nVUORONVAIHTO 6 · 14 · 22", Color(0.96, 0.96, 0.94), Color(0.08, 0.08, 0.1), 0.13, 22,
		Color(0.08, 0.16, 0.42))
	vuoro_kyltti.position = Vector3(0, 2.28, 1.23)
	var huom := B.sign_plate(koppi, "ILMOITTAUDU\nPORTILLA", Color(0.95, 0.8, 0.1), Color(0.08, 0.08, 0.08), 0.12, 20, Color(0.08, 0.08, 0.08))
	huom.position = Vector3(-1.23, 1.05, 0.4)
	huom.rotation.y = -PI / 2.0  # etupuoli kadulle (-X)
	# Pääkyltti kahdella tolpalla kadun vasemmalla puolella, etupuoli kaupunkiin.
	var sx := -7.6
	var sz := 1.2
	var sy := _p(k, sx, sz).y
	for dx: float in [-1.4, 1.4]:
		B.box(_root, Vector3(0.14, 3.2, 0.14), Vector3(sx + dx, _p(k, sx + dx, sz).y + 1.6, sz), steel)
	_kyltti_upm = game.day >= game.UPM_PAIVA
	_kyltti = _paa_kyltti(sx, sy, sz)
	# Työnjohtaja Pöllänen kopin edessä kadun puolella: Kajaani Oy:n sininen työtakki, harmaat hiukset.
	_pollanen = Looks.make(_root, {"kuka": "pollanen", "shirt": Color(0.1, 0.18, 0.42), "pants": Color(0.16, 0.17, 0.2), "shoes": Color(0.08, 0.07, 0.06),
		"shoe": "tyokenka", "hair": "Hair_SimpleParted", "iakas": true, "hair_color": Color(0.55, 0.52, 0.48), "beard": false, "belly": 0.7,
		"height": 1.78})
	_pollanen.name = "Pollanen"
	var pp := Vector3(6.4, 0, 3.6)
	# Jalat maan pinnalle: korkein maanpinta jalkojen alueelta (maaston kolmiot voivat olla h():n yllä rinteessä).
	var py := -INF
	for dx: float in [-0.25, 0.0, 0.25]:
		for dz: float in [-0.2, 0.0, 0.2]:
			py = maxf(py, _p(k, pp.x + dx, pp.z + dz).y)
	_pollanen.position = Vector3(pp.x, py + 0.07, pp.z)
	_pollanen.rotation.y = B.yaw_to(Vector3(-0.35, 0, 1.0))  # kaupunkiin päin, vähän kadulle
	_pollanen.play("Idle", 0.0)


func _paa_kyltti(sx: float, sy: float, sz: float) -> Node3D:
	var txt := "UPM-KYMMENE\nKAJAANIN PAPERITEHDAS" if _kyltti_upm else "KAJAANI OY\nPAPERITEHDAS"
	var bg := Color(0.1, 0.4, 0.22) if _kyltti_upm else Color(0.08, 0.16, 0.42)
	var pl := B.sign_plate(_root, txt, bg, Color(0.97, 0.97, 0.93), 0.32, 44, Color(0.92, 0.9, 0.82), "Helvetica Neue")
	pl.position = Vector3(sx, sy + 2.75, sz + 0.09)
	pl.name = "PaaKyltti"
	return pl


func kyltin_teksti() -> String:
	if _kyltti == null:
		return ""
	for c in _kyltti.get_children():
		if c is Label3D:
			return c.text
	return ""


func pollanen() -> Node3D:
	return _pollanen


func tick(_e: bool) -> void:
	_tero_vihje()
	_tarkista_suositukset()


func tick_kajaani(_e: bool) -> void:
	_tero_vihje()
	_tarkista_suositukset()
	var k: Node3D = game.kajaani
	if k == null or not k.built:
		return
	if _root == null or not is_instance_valid(_root):
		_rakenna(k)
	var w: Node3D = k.walker
	var wp: Vector3 = k.mopo.position if k.riding else w.position
	var g := portti_xz()
	var near := Vector2(wp.x - g.x, wp.z - g.y).length() < NAKYY_R
	_root.visible = near
	if not near:
		return
	if (game.day >= game.UPM_PAIVA) != _kyltti_upm:
		var pos := _kyltti.position
		_kyltti.queue_free()
		_kyltti_upm = not _kyltti_upm
		_kyltti = _paa_kyltti(pos.x, pos.y - 2.75, pos.z - 0.09)
	var talking: bool = game._talk_box.is_open() and game._talk_who == "tyonjohtaja"
	var on := pollanen_paikalla() or talking
	_pollanen.visible = on
	if game._talk_box.is_open() or game._hint.text != "":
		return
	var pp: Vector3 = k.to_local(_pollanen.global_position)  # Kajaanin koordinaatit kuten kävelijä
	if on and Vector2(wp.x - pp.x, wp.z - pp.z).length() < PUHE_R:
		game._talk_hint("tyonjohtaja", _pollanen, not k.riding)
	elif not on and k.hint == "" and Vector2(wp.x - g.x, wp.z - g.y).length() < PORTTI_R:  # mopon vihje edellä
		game._hint.text = "Paperitehtaan portti on kiinni. Työnjohtaja on portilla arkisin 6–16."


## Pitkän Tanelin Teron vihje (taneli_interior.gd spots.tero) tehtaan aikaan.
func _tero_vihje() -> void:
	var ti: Node3D = game.taneli_int
	if ti == null:
		return
	var v := TERO_VIHJE if _tero_sieppaa() else TERO_VIHJE_VANHA
	if ti.spots.tero[1] != v:
		ti.spots.tero[1] = v


func _tero_sieppaa() -> bool:
	return ajankohtainen() and not _lippu("tehdas_tero")


func kajaani_acted(kind: String) -> bool:
	if kind != "taneli_tero" or not _tero_sieppaa():
		return false
	game._talk_open("tero", game.taneli_int._tero)
	return true


# --- Puhe ------------------------------------------------------------------------------------------------------------

func hello(who: String) -> String:
	match who:
		"tero":
			game.taneli_int.tero_say("")
			return TERO_HELLO
		"tyonjohtaja":
			tavattu = true
			game.tilat.first("tehdas_portti", 0.1)
			if _pollanen != null:
				_pollanen.play("Idle_Talking", 0.3)
			if not _lippu("tehdas_tero"):
				return POLLANEN_ENNEN
			if not _lippu("tehdas_palkattu"):
				return POLLANEN_TERO
			if vuoro_day == game.day:
				return POLLANEN_TEHTY
			return POLLANEN_HELLO.pick_random()
		"kirjastonhoitaja":
			if not _lippu("kirjasto_tunnistus") and (_lippu("uusi_peli") or int(_t().naytos) >= 3):
				_t().aseta_lippu("kirjasto_tunnistus")
				game.maine = clampf(game.maine + 1.0, 0.0, 100.0)
				game.tilat.first("kirjasto_tunnistus", 0.1)
				game._save_game()
				return KIRJASTO_TXT
	return ""


func options(who: String, o: Array) -> void:
	match who:
		"santtu", "puhelin_santtu":
			if ajankohtainen() and not _lippu("suositus_santtu") and not _lippu("tehdas_palkattu"):
				o.append(game._opt("paperitehdas_santtu", SANTTU_KYSY))
		"isanta_kaisua":
			if ajankohtainen() and not _lippu("suositus_isanta") and not _lippu("tehdas_palkattu"):
				o.append(game._opt("paperitehdas_isanta", "Suosittelisitko mua paperitehtaalle?"))
		"tero":
			o.append(game._opt("paperitehdas_vaanto", "Väännetään kättä"))
			if _tero_sieppaa():
				o.append(game._opt("paperitehdas_tero", "Puhuisitko työnjohtajalle?", "tero_voitto" in game.tilat.firsts,
					"voita Tero ensin"))
		"tyonjohtaja":
			if _lippu("tehdas_tero") and not _lippu("tehdas_palkattu"):
				o.append(game._opt("paperitehdas_palkkaus", "Tero lähetti. Mää tulin töihin.", true, "", true))
			if _lippu("tehdas_palkattu"):
				var ve := vuoro_ehto()
				o.append(game._opt("paperitehdas_vuoro", "Päivävuoro rullavarastolla (8 h, %s mk)" % game._eur(PALKKA), ve[0], ve[1],
					ve[0]))
			o.append(game._opt("paperitehdas_kysy", "Mitä tehtaalla tehdään?"))


func choose(id: String) -> bool:
	match id:
		"paperitehdas_santtu":
			var tel: bool = game._talk_who == "puhelin_santtu"
			if float(_t().arvo("luottamus")) >= SANTTU_RAJA:
				_t().aseta_lippu("suositus_santtu")
				var nyt := _tarkista_suositukset()
				game._save_game()
				game._talk_box.reply(SANTTU_OK, _jatko(tel), _info_suositukset() + (" Kaksi kasassa!" if nyt else ""))
			else:
				game._talk_box.reply(SANTTU_EI, _jatko(tel), "Santun suositus vaatii luottamusta (%d)." % roundi(SANTTU_RAJA))
			return true
		"paperitehdas_isanta":
			if game._luku_tehty("luku7"):
				_t().aseta_lippu("suositus_isanta")
				var nyt := _tarkista_suositukset()
				game._save_game()
				game._talk_box.reply(ISANTA_OK, game._talk_options(), _info_suositukset() + (" Kaksi kasassa!" if nyt else ""))
			else:
				game._talk_box.reply(ISANTA_EI, game._talk_options(), "Kaisuan talkoot (luku 2) ensin loppuun.")
			return true
		"paperitehdas_vaanto":
			game._talk_box.close()
			game._taneli_wrestle()
			return true
		"paperitehdas_tero":
			if not "tero_voitto" in game.tilat.firsts:
				game.taneli_int.tero_say(TERO_VOITA)
				game._talk_box.reply(TERO_VOITA, game._talk_options(), "Voita Tero ensin kädenväännössä.")
				return true
			if suositukset().size() < SUOSITUKSIA:
				game.taneli_int.tero_say(TERO_VAJAA)
				game._talk_box.reply(TERO_VAJAA, game._talk_options(), _info_suositukset())
				return true
			_t().aseta_lippu("tehdas_tero")
			_tero_vihje()
			game.quests.sync(game.tilat.firsts, game.quest_flag)
			game.tilat.first("tehdas_tero", 0.2)
			game._save_game()
			game.taneli_int.tero_say("Aamulla portille!")
			game._talk_box.reply(TERO_OK, [game._opt("lopeta", "Lopeta")],
				"Työnjohtaja Pöllänen on paperitehtaan portilla Tehdaskadun päässä arkisin 6–16. Vuoro alkaa 7–11.")
			return true
		"paperitehdas_palkkaus":
			var rivit := PackedStringArray([POLLANEN_TERO])
			for s: String in suositukset():
				rivit.append(POLLANEN_SUOSITUS[s])
			rivit.append(POLLANEN_PALKKAUS)
			_t().aseta_lippu("tehdas_palkattu")
			game.quests.sync(game.tilat.firsts, game.quest_flag)
			game.tilat.first("tehdas_palkattu", 0.4)
			game._save_game()
			game._talk_box.reply(" ".join(rivit.slice(1)), game._talk_options(),
				"Paperitehtaan sijainen: päivävuoro rullavarastolla arkisin, aloitus portilla 7–11, %s mk / vuoro." % game._eur(PALKKA))
			return true
		"paperitehdas_vuoro":
			var ve := vuoro_ehto()
			if not ve[0]:
				var syy := String(ve[1])
				game._talk_box.reply("Ei tänään. %s." % (syy.left(1).to_upper() + syy.substr(1)), game._talk_options(), "")
				return true
			_vuoro()
			return true
		"paperitehdas_kysy":
			game._talk_box.reply(POLLANEN_TEHDAS.pick_random(), game._talk_options(), "")
			return true
	return false


func _jatko(tel: bool) -> Array:
	if tel:
		var o: Array = []
		options("puhelin_santtu", o)
		var kp = game.rikos_osa("kamppa")
		if kp != null:
			kp.options("puhelin_santtu", o)
		o.append(game._opt("lopeta", "Lopeta puhelu"))
		return o
	return game._talk_options()


func _vuoro() -> void:
	var eka := not _lippu("tehdas_vuoro")
	vuoro_day = game.day
	vuorot += 1
	var alkoi: float = game.clock_min
	game._advance_clock(VUORO_MIN)
	game.ansio(PALKKA, "rehellinen")
	var kuuma: bool = float(_t().arvo("kuumuus")) > 0.0
	game._rikos_event("kuumuus", {"d": KUUMUUS, "syy": "vuoro tehtaalla"})
	game.tilat.add("stamina", -0.25)
	game.tilat.add("nalka", -0.15)
	game.tilat.add("moraali", 0.05)
	if eka:
		_t().aseta_lippu("tehdas_vuoro")
		game.quests.sync(game.tilat.firsts, game.quest_flag)
	game.tilat.first("tehdas_vuoro", 0.3)
	Sfx.play("coin", -4.0)
	game._save_game()
	game._talk_box.reply(VUORO_TXT, [game._opt("lopeta", "Lopeta")],
		"Vuoro %d tehty: +%s mk, kello %s.%s" % [vuorot, game._eur(PALKKA), game._hhmm(game.clock_min), " Kuumuus laskee." if kuuma else ""])
	_vuoro_pimennys("Päivävuoro rullavarastolla\n%s – %s" % [game._hhmm(alkoi), game._hhmm(game.clock_min)])


## Kahdeksan tunnin vuoro mustalla ruudulla: kellonajat näkyvät hetken ja kuva palaa portille (V-628). Vain kuva:
## vuoron tulos on jo laskettu, ja puhelaatikko odottaa alla.
func _vuoro_pimennys(teksti: String) -> void:
	var cl := CanvasLayer.new()
	cl.layer = 90
	var musta := ColorRect.new()
	musta.color = Color.BLACK
	musta.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(musta)
	var l := Label.new()
	l.text = teksti
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 34)
	l.add_theme_color_override("font_color", Color(0.95, 0.9, 0.78))
	musta.add_child(l)
	game.add_child(cl)
	var tw := cl.create_tween()
	tw.tween_interval(1.8)
	tw.tween_property(musta, "modulate:a", 0.0, 0.8)
	tw.tween_callback(cl.queue_free)


func aamu(_at_m: bool) -> String:
	_tarkista_suositukset()
	return ""


func progress(key: String) -> String:
	if key != "tehdas_suositukset":
		return ""
	if _lippu("tehdas_palkattu"):
		return "vuoroja %d" % vuorot
	return "suosituksia %d / %d" % [mini(suositukset().size(), SUOSITUKSIA), SUOSITUKSIA]


func save_to(cfg: ConfigFile) -> void:
	var s := "rikos_" + nimi
	cfg.set_value(s, "vuorot", vuorot)
	cfg.set_value(s, "vuoro_day", vuoro_day)
	cfg.set_value(s, "tavattu", tavattu)


func load_from(cfg: ConfigFile) -> void:
	var s := "rikos_" + nimi
	vuorot = int(cfg.get_value(s, "vuorot", 0))
	vuoro_day = int(cfg.get_value(s, "vuoro_day", -1))
	tavattu = bool(cfg.get_value(s, "tavattu", false))
