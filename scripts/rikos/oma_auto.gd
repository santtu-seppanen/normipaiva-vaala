extends "res://scripts/rikos/osa.gd"
## Oma auto (#131): vaihtoautoliike Kajaanin Kettukalliolla, auton osto, ajo Kajaanissa, kulut ja matkat Vaalaan.
##
## Paikka: Kettukalliontie 11 (OSM 265236810, liikerakennus) ja sen pohjoispuolen asfalttipiha. Kajaanin ilmakuvassa
## 1987 (kaupungin WMS, "Ilmakuva 1987") Kettukalliontie 11:n ja 13:n pihoilla on autorivejä, ja 2001 kuvassa talon 11
## pohjoispuolella on asfalttikenttä. Liikkeen nimeä ja myyjää ei tiedetä: kyltti on yleinen "VAIHTOAUTOT" ja myyjä
## keksitty (tools/kartta/LUEMINUT.md "Oma auto").
##
## Kauppa: viisi autoa (vehicles.gd MALLIT) hintalapuin pihassa. Myyjältä (puhuja "autokauppias", auki AUKI): auton
## tiedot, koeajo (auto palaa pihaan, kun noustaan ulos), tinkiminen (kerran, TINKI), osto käteisellä tai osamaksulla.
## Osamaksu vaatii vakituisen työn (paperitehtaan sijaisuus, lippu tehdas_palkattu): käsiraha kolmannes, loput
## OSAMAKSU_ERA mk/aamu. RASTIT_MAX maksamatonta erää: auto haetaan takaisin. Käteiskauppa kuumuudella >=
## LIKAINEN_KUUMUUS: myyjä laskee setelit kahdesti, kuumuus nousee ja auto on "likainen": pidätyksessä se
## takavarikoidaan. Uusi auto vanhan tilalle: vanha hyvitetään puoleen hintaan ja palaa pihaan.
##
## Ajo: oma auto seisoo propina (StaticBody3D). Kuljettajan ovella E avaa auton valikon (puhuja "oma_auto"): aja, aja
## Vaalaan, korjauta. Ajettaessa Kajaanin mopo (kajaani.gd mopo, mopo.gd set_car) on autotilassa auton paikalla ja
## mopon paikka otetaan talteen; noustessa (F, kajaani.gd _mopo_off) auto jää siihen propina ja mopo palaa paikalleen
## (kuten autovarkaus.gd). Ajokortti on voimassa (docs/tarinarunko.md päätös 9); humalassa (HUMALA_RAJA) ei ajeta.
## Kulut: vakuutus ja vero KULUT_PAIVA mk/aamu, bensa BENSA mk päivän ensimmäisellä ajolla ja BENSA_VAALA mk Vaalan
## matkalla. Halvimpien autojen vika ilmenee aamulla vika_paiva päivää oston jälkeen: auto ei käynnisty ennen korjausta.
##
## Vaala: "Aja Vaalaan" (cutscene.gd oma_auto_ajo, mopo peräkärryssä) vie Vaalan aseman pihaan, jossa auto seisoo
## propina; sieltä "Aja Kajaaniin" takaisin Kajaanin aseman eteen. Vaalassa ja Paapelissa autolla ei vielä ajeta (V-274).
## Liput: auto_ostettu. Ensimmäiset: oma_auto, auto_koeajo, auto_vaala.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Vehicles := preload("res://scripts/vehicles.gd")

const TALO := 265236810  # Kettukalliontie 11 (OSM)
const AUKI := Vector2(9 * 60, 18 * 60)
const PIHA_SYVYYS := 21.0  # asfalttipiha seinästä ulos (ilmakuva 2001: n. 20 m radan suuntaan)
const PIHA_VARA := 3.0  # pihan päät talon kulmista sisään
const RIVI := 12.5  # autorivi seinästä (keskikohta)
const VALI := 3.4  # autojen keskiväli rivissä
const AUTO_LAATIKKO := Vector3(1.8, 1.45, 4.4)  # törmäyslaatikko (autovarkaus.gd _hylkaa: 1,8 x 1,4 x 4,2)
const OVI := Vector3(-1.25, 0.0, -0.1)  # kuljettajan ovi auton kehyksessä (autovarkaus.gd OVI)
const OVI_R := 2.0
const MYYJA_R := 2.6
const HUMALA_RAJA := 0.3
const KULUT_PAIVA := 2.0  # vakuutus ja ajoneuvovero (n. 700 mk/v ja liikennevakuutus, pelin rahassa)
const BENSA := 4.0
const BENSA_VAALA := 5.0  # Kajaani–Vaala 70 km, 6 l
const AJO_MIN := 55.0  # Kajaani–Vaala autolla (juna JUNA_MIN)
const TINKI := 0.9
const OSAMAKSU_ERA := 10.0
const RASTIT_MAX := 3
const LIKAINEN_KUUMUUS := 50.0
const LIKAINEN_LISA := 5.0
const HYVITYS := 0.5
const PAALLYSTE := 0.07  # pihan asfaltti maaston yllä (kajaani.gd parkit 0,07)

## Pihan autot: malli (vehicles.gd), nimi, vuosimalli, km (tuhansia), hinta mk, väri, kunto (myyjän sanoin), vika
## (päivää oston jälkeen, 0 = ei vikaa), vian nimi ja korjauksen hinta. Hinnat 90-luvun käytetyistä suhteutettuina
## pelin palkkoihin (keikat 5–20 mk, tehtaan vuoro 60 mk): halvinkin vaatii pitkän säästämisen.
const AUTOT := [
	{"id": "lada", "malli": "lada", "nimi": "Lada 2105", "vm": 1986, "km": 142, "hinta": 650, "vari": Color(0.84, 0.78, 0.6),
		"kilpi": "ZIK-482", "kunto": "Ruostetta helmoissa, mutta käy joka pakkasella. Venäläistä tekniikkaa, vasaralla korjaat.",
		"vika_paiva": 3, "vika": "laturi", "korjaus": 60},
	{"id": "pony", "malli": "pony", "nimi": "Hyundai Pony", "vm": 1988, "km": 118, "hinta": 900, "vari": Color(0.62, 0.1, 0.1),
		"kilpi": "BEO-217", "kunto": "Yhden mummon auto Sotkamosta. Kirkkoon ja takaisin.", "vika_paiva": 0, "vika": "", "korjaus": 0},
	{"id": "saab", "malli": "saab", "nimi": "Saab 900", "vm": 1988, "km": 214, "hinta": 1300, "vari": Color(0.16, 0.22, 0.38),
		"kilpi": "HEU-905", "kunto": "Lentokonetehtaan auto. Kilsoja on, mutta kone on ku uus. Kytkin vähän ottaa ylhäältä.",
		"vika_paiva": 5, "vika": "kytkin", "korjaus": 90},
	{"id": "volvo", "malli": "volvo", "nimi": "Volvo 240", "vm": 1987, "km": 186, "hinta": 1700, "vari": Color(0.55, 0.08, 0.08),
		"kilpi": "MOT-340", "kunto": "Ruotsin panssari. Tällä ajat Kajaanista Helsinkiin ja takasin, eikä se huomaa mittään.",
		"vika_paiva": 0, "vika": "", "korjaus": 0},
	{"id": "volvo_farmari", "malli": "volvo_farmari", "nimi": "Volvo 245 farmari", "vm": 1988, "km": 158, "hinta": 2200,
		"vari": Color(0.9, 0.9, 0.86), "kilpi": "SAL-128", "kunto": "Perheauto. Takakonttiin mahtuu muuttokuorma ja hirvi.",
		"vika_paiva": 0, "vika": "", "korjaus": 0},
]
const MYYJA_LOOK := {"shirt": Color(0.68, 0.78, 0.9), "tuck": true, "pants": Color(0.35, 0.3, 0.24), "shoes": Color(0.2, 0.12, 0.08),
	"shoe": "nauhakenka", "hair": "Hair_SimpleParted", "hair_color": Color(0.22, 0.17, 0.12), "beard": true, "height": 1.78,
	"belly": 0.65}
const MYYJA_EKA := "Päivää päivää! Kettukallion parhaat vaihtoautot. Kaikki katsastettu, ainakin melkein. Mikä kiinnostaa?"
const MYYJA_TERVE := ["No, se on taas meidän kaveri! Joko löyty lompakko?", "Päivää! Hyvä päivä ostaa auto. Eilenkin oli.",
	"Tervetuloa! Katso rauhassa, koeajot kuuluu hintaan."]
const MYYJA_OMA := "No, miten se auto kulkee? Hyvin kulkee, tiesin sen."
const MYYJA_MUUT := "Katso rauhassa. Hintalaput on tuulilasin edessä."
const TINKI_RIVI := "Tinkiä? No... kymmenen prossaa. Enempää en voi, mulla on perhe."
const KOEAJO_ALKU := "Avaimet on virtalukossa. Ei yli satasta, ja tuo takaisin."
const KOEAJO_PALUU := ["No? Kulkee ku junan vessa.", "Takaisin tuli ehjänä. Hyvä merkki molemmille.",
	"Tunnetko? Se on laatua se."]
const OSTO_RIVI := "Kaupat! Tässä avaimet. Paperit laitetaan kuntoon, vakuutus alkaa heti."
const OSAMAKSU_RIVI := "Tehtaalla töissä? Sitten käy osamaksu. Käsiraha nyt, loput kymppi päivässä."
const LIKAINEN_RIVI := "Käteistä... Paljon kymppejä ja vitosia. Lasken vielä kerran. Ei kuitteja, eihän?"
const VAALA_TITLE := "VAALAAN"
const KAJAANI_TITLE := "KAJAANIIN"
const AJO_REPLIIKIT := {"vaala": ["Oma auto. Ei junaa, ei aikatauluja.", "Mopo kolisee perässä kärryssä.",
		"Seitkytä kilsaa ja radio auki."],
	"kajaani": ["Kajaaniin. Kytkin, kakkonen, kolmonen.", "Mopo kärryssä ja tankki täynnä.", "Kenen auto? Mun auto."]}

var oma := ""  # oman auton id (AUTOT), "" = ei autoa
var paikka := "kajaani"  # "kajaani" tai "vaala"
var kp := Vector3.INF  # pysäköintipaikka Kajaanin kehyksessä (INF = pihan rivipaikka)
var kyaw := 0.0
var osto_day := -1
var rikki := false
var korjattu := false  # vika on jo tullut ja korjattu
var tankattu_day := -1
var osamaksu := 0.0  # jäljellä mk
var rastit := 0  # maksamattomia eriä peräkkäin
var likainen := false
var tingitty := false
var tavattu := false
var koeajoja := 0
var matkat := 0  # ajot Vaalaan ja takaisin
var _aamu_rivi := ""  # tapahtuma (takavarikko, takaisinhaku) seuraavan aamun lappuun

var _k := {}  # Kajaanin solmut: root, autot {id: StaticBody3D}, laput, myyja, auto (oma), seina, ulos, suunta
var _v := {}  # Vaalan solmut: root, vl, auto, ovi
var _ajossa := ""  # "" | "oma" | koeajon auton id
var _mopo_koti := Transform3D()
var _mopo_kaatunut := false


func _init() -> void:
	talkers = ["autokauppias", "oma_auto", "oma_auto_vaala"]


func _t() -> RefCounted:
	return game.quests.tarina


static func auto_tiedot(id: String) -> Dictionary:
	for a: Dictionary in AUTOT:
		if a.id == id:
			return a
	return {}


func hinta(id: String) -> int:
	var a := auto_tiedot(id)
	if a.is_empty():
		return 0
	var h := int(a.hinta)
	return int(roundf(h * TINKI / 10.0) * 10.0) if tingitty else h


## Vanhan auton hyvitys uudesta (puolet listahinnasta).
func hyvitys() -> int:
	return int(roundf(int(auto_tiedot(oma).get("hinta", 0)) * HYVITYS / 10.0) * 10.0) if oma != "" else 0


func kasiraha(id: String) -> int:
	return int(ceilf(maxi(hinta(id) - hyvitys(), 0) / 3.0 / 10.0) * 10.0)


func auki() -> bool:
	return game._between(game.clock_min, AUKI)


func ajossa() -> bool:
	return _ajossa != ""


func _humalassa() -> bool:
	return game.tilat.value("humala") >= HUMALA_RAJA


# --- Kajaanin piha ---------------------------------------------------------------------------------------------

## Pihan geometria talon pohjoisseinästä: seinän keskikohta, suunta seinää pitkin (länsi -> itä) ja ulos.
func _seina(k: Node3D) -> Dictionary:
	var bd: Dictionary = k._bld(TALO)
	if bd.is_empty():
		return {}
	var pts: PackedVector2Array = k._pts(bd.pts)
	if pts.size() > 3 and pts[0].distance_to(pts[pts.size() - 1]) < 0.1:
		pts.remove_at(pts.size() - 1)
	var c := Vector2.ZERO
	for q in pts:
		c += q
	c /= pts.size()
	var paras := {}
	var pz := INF
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		if a.distance_to(b) < 8.0:
			continue
		var m := (a + b) / 2.0
		var n := (b - a).normalized().orthogonal()
		if n.dot(m - c) < 0.0:
			n = -n
		if n.y < pz:  # ulos pohjoiseen (-z)
			pz = n.y
			var u := (b - a).normalized()
			if u.x < 0.0:
				u = -u
			paras = {"m": m, "u": u, "n": n, "pituus": a.distance_to(b)}
	return paras


## Pihan rivipaikka i (0..AUTOT.size()-1): [paikka (Kajaanin kehys, maassa), yaw (keula ulos)].
func rivipaikka(i: int) -> Array:
	var k: Node3D = game.kajaani
	var s: Dictionary = _k.get("seina", {})
	if s.is_empty():
		return [Vector3.INF, 0.0]
	var u: Vector2 = s.u
	var n: Vector2 = s.n
	var p: Vector2 = (s.m as Vector2) + n * RIVI + u * (i - (AUTOT.size() - 1) / 2.0) * VALI
	return [Vector3(p.x, k.h(p.x, p.y), p.y), atan2(-n.x, -n.y)]  # auton keula -Z: -Z ulos


func _rakenna(k: Node3D) -> void:
	var s := _seina(k)
	if s.is_empty():
		return
	var root := Node3D.new()
	root.name = "OmaAuto"
	k.add_child(root)
	_k = {"root": root, "seina": s, "autot": {}, "laput": {}, "poly": PackedVector2Array()}
	var u: Vector2 = s.u
	var n: Vector2 = s.n
	var m: Vector2 = s.m
	var puoli: float = float(s.pituus) / 2.0 - PIHA_VARA
	# Asfalttipiha: näkyvä pinta ja ajoalue (kajaani.gd _paved, 2 = ajorata).
	var poly := PackedVector2Array([m - u * puoli + n * 0.5, m + u * puoli + n * 0.5, m + u * puoli + n * PIHA_SYVYYS,
		m - u * puoli + n * PIHA_SYVYYS])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	k._poly_surface(st, poly, PAALLYSTE)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = k._surf_mat("asphalt")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	_merkitse_paallyste(k, poly)
	_raivaa_puut(k, poly)
	_k["poly"] = poly
	# Kyltti seinään (B.sign_plate, CLAUDE.md "Kyltit") ja aukiolo oven viereen.
	var gy: float = k.h(m.x + n.x, m.y + n.y)
	var kyl := B.sign_plate(root, "VAIHTOAUTOT", Color(0.1, 0.2, 0.5), Color(1.0, 0.88, 0.25), 0.62, 72, Color(0.95, 0.95, 0.9))
	kyl.position = Vector3(m.x + n.x * 0.08, gy + 2.4, m.y + n.y * 0.08)  # kerrosten ikkunarivien välissä: ikkunankehys peittäisi tekstin reunat
	kyl.rotation.y = atan2(n.x, n.y)
	var auk := B.sign_plate(root, "AVOINNA 9–18\nKOEAJOT · OSAMAKSU", Color(0.96, 0.95, 0.9), Color(0.1, 0.1, 0.12), 0.13, 26,
		Color(0.1, 0.2, 0.5))
	var ap := m + u * 3.25 + n * 0.08  # ikkunoiden välissä
	auk.position = Vector3(ap.x, gy + 1.5, ap.y)
	auk.rotation.y = atan2(n.x, n.y)
	# Viirinauha pihan ulkoreunassa kahden tolpan välissä.
	_viirit(root, k, m - u * (puoli - 0.5) + n * (PIHA_SYVYYS - 0.6), m + u * (puoli - 0.5) + n * (PIHA_SYVYYS - 0.6))
	# Autot riviin ja hintalaput keulan eteen.
	for i in AUTOT.size():
		var a: Dictionary = AUTOT[i]
		var rp := rivipaikka(i)
		var body := _auto_propi(root, a, rp[0], rp[1])
		(_k.autot as Dictionary)[a.id] = body
		var f := Vector3(n.x, 0, n.y)
		var lp: Vector3 = (rp[0] as Vector3) + f * 3.0
		(_k.laput as Dictionary)[a.id] = _hintalappu(root, k, a, lp, atan2(n.x, n.y))
	# Myyjä pihan itäpäässä talon ja autorivin välissä, kasvot pihalle.
	var mp: Vector2 = m + u * (puoli - 4.0) + n * 6.0
	var my := Looks.make(root, MYYJA_LOOK)
	my.position = Vector3(mp.x, k.h(mp.x, mp.y) + PAALLYSTE, mp.y)
	my.rotation.y = atan2(-(-u.x * 0.6 + n.x), -(-u.y * 0.6 + n.y))  # katse pihalle ja autoihin (malli katsoo -Z:aan)
	my.play("Idle", 0.0)
	_k["myyja"] = my
	_paivita_piha()


## Pihan ruudut ajoalueeksi (kajaani.gd _paved 2 m ruudukko, arvo 2 = ajorata).
func _merkitse_paallyste(k: Node3D, poly: PackedVector2Array) -> void:
	var w2: int = (int(k._nx) - 1) * 2
	var h2: int = (int(k._nz) - 1) * 2
	var r := Rect2(poly[0], Vector2.ZERO)
	for q in poly:
		r = r.expand(q)
	for j in range(int((r.position.y - k._z0) / 2.0), int((r.end.y - k._z0) / 2.0) + 1):
		for i in range(int((r.position.x - k._x0) / 2.0), int((r.end.x - k._x0) / 2.0) + 1):
			if i < 0 or j < 0 or i >= w2 or j >= h2:
				continue
			var c := Vector2(k._x0 + i * 2.0 + 1.0, k._z0 + j * 2.0 + 1.0)
			if Geometry2D.is_point_in_polygon(c, poly):
				k._paved[j * w2 + i] = maxi(k._paved[j * w2 + i], 2)


## Laserpuut (2020) pois pihan asfaltilta ja metrin reunalta: mänty kasvoi asfaltin läpi (V-759). Pihalla ei ole puita
## ilmakuvassa 2001.
func _raivaa_puut(k: Node3D, poly: PackedVector2Array) -> void:
	var metsa := k.get_node_or_null("KajaaninPuut")
	if metsa == null:
		return
	var alue: PackedVector2Array = Geometry2D.offset_polygon(poly, 1.0)[0]
	var r := Rect2(alue[0], Vector2.ZERO)
	for q in alue:
		r = r.expand(q)
	var nx := int(ceil(r.size.x))
	var nz := int(ceil(r.size.y))
	var mask := PackedByteArray()
	mask.resize(nx * nz)
	for j in nz:
		for i in nx:
			mask[j * nx + i] = int(Geometry2D.is_point_in_polygon(r.position + Vector2(i + 0.5, j + 0.5), alue))
	metsa.raivaa(mask, r.position.x, r.position.y, 1.0, nx, nz)


func _auto_propi(parent: Node3D, a: Dictionary, p: Vector3, yaw: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	parent.add_child(body)
	body.position = p + Vector3(0, PAALLYSTE, 0)
	body.rotation.y = yaw
	body.add_child(B.box_shape(AUTO_LAATIKKO, Vector3(0, 0.78, 0.07)))
	Vehicles.henkiloauto(body, a.malli, a.vari, a.kilpi)
	body.set_meta("auto_id", a.id)
	return body


## Hintalappu pukissa: kaksi jalkaa ja valkoinen levy (malli, vuosi, km, hinta), levy kohti katsojaa (+Z = ulos).
func _hintalappu(parent: Node3D, k: Node3D, a: Dictionary, p: Vector3, yaw: float) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = Vector3(p.x, k.h(p.x, p.z) + PAALLYSTE, p.z)
	n.rotation.y = yaw
	var puu := Color(0.5, 0.36, 0.22)
	for sx: float in [-0.32, 0.32]:
		B.mesh(n, B.boxm(Vector3(0.04, 0.82, 0.04)), Vector3(sx, 0.41, 0.0), puu)
	var plate := B.sign_plate(n, _lappu_teksti(a), Color(0.98, 0.97, 0.92), Color(0.08, 0.08, 0.1), 0.12, 30,
		Color(0.78, 0.12, 0.1))
	plate.position = Vector3(0, 0.82 + float(plate.get_meta("height")) * 0.5, 0.0)
	n.set_meta("levy", plate)
	return n


func _lappu_teksti(a: Dictionary) -> String:
	return "%s\nvm %d · %d tkm\n%d mk" % [String(a.nimi).to_upper(), int(a.vm), int(a.km), hinta(a.id)]


## Viirinauha: tolpat päissä, köysi ja kolmioviirit vuorovärein.
func _viirit(root: Node3D, k: Node3D, a2: Vector2, b2: Vector2) -> void:
	var korkeus := 3.4
	var a := Vector3(a2.x, k.h(a2.x, a2.y) + PAALLYSTE, a2.y)
	var b := Vector3(b2.x, k.h(b2.x, b2.y) + PAALLYSTE, b2.y)
	var harmaa := Color(0.62, 0.63, 0.65)
	for q: Vector3 in [a, b]:
		B.mesh(root, B.cyl(0.05, 0.06, korkeus, 8), q + Vector3(0, korkeus / 2.0, 0), harmaa)
	var ya := a + Vector3(0, korkeus - 0.1, 0)
	var yb := b + Vector3(0, korkeus - 0.1, 0)
	var maara := int(ya.distance_to(yb) / 0.6)
	var varit := [Color(0.9, 0.12, 0.1), Color(1.0, 0.85, 0.1), Color(0.15, 0.35, 0.85), Color(0.97, 0.97, 0.95)]
	var prev := ya
	for i in maara + 1:
		var t := float(i) / maara
		var q := ya.lerp(yb, t) - Vector3(0, sin(t * PI) * 0.45, 0)  # köysi riippuu keskeltä
		if i > 0:
			B.tube(root, prev, q, 0.008, Color(0.2, 0.2, 0.2))
			# Viiri köyden välin keskelle sen kaltevuuteen: yläreuna on köydessä kiinni myös kaaren reunoilla.
			var suunta := (q - prev).normalized()
			var alas := (Vector3.DOWN - suunta * Vector3.DOWN.dot(suunta)).normalized()
			var tri := PrismMesh.new()
			tri.size = Vector3(0.3, 0.34, 0.01)
			var v := B.mesh(root, tri, (prev + q) / 2.0 + alas * 0.17, varit[(i - 1) % varit.size()])
			v.basis = Basis(suunta, alas, suunta.cross(alas))
		prev = q


## Pihan autot ja laput tilan mukaan: oma auto ei ole rivissä (se on omana propinaan), koeajossa oleva on tiellä.
func _paivita_piha() -> void:
	if _k.is_empty():
		return
	for id: String in _k.autot:
		var body: StaticBody3D = _k.autot[id]
		var nakyy := id != oma and id != _ajossa
		body.visible = nakyy
		body.process_mode = Node.PROCESS_MODE_INHERIT if nakyy else Node.PROCESS_MODE_DISABLED
		var lappu: Node3D = _k.laput[id]
		lappu.visible = id != oma
		var plate: Node3D = lappu.get_meta("levy")
		for l in plate.get_children():
			if l is Label3D:
				(l as Label3D).text = _lappu_teksti(auto_tiedot(id))
	_paivita_oma()


## Oma auto propina pysäköintipaikalla (Kajaanissa, kun auto on Kajaanissa eikä ajossa).
func _paivita_oma() -> void:
	if _k.is_empty():
		return
	var k: Node3D = game.kajaani
	var a := auto_tiedot(oma)
	var nakyy := not a.is_empty() and paikka == "kajaani" and _ajossa != "oma"
	var body: StaticBody3D = _k.get("auto")
	if body != null and (not nakyy or body.get_meta("auto_id", "") != oma):
		body.queue_free()
		_k.erase("auto")
		body = null
	if not nakyy:
		return
	if kp == Vector3.INF:
		var i := AUTOT.find(a)
		var rp := rivipaikka(i)
		kp = rp[0]
		kyaw = rp[1]
	if body == null:
		body = _auto_propi(_k.root, a, kp, kyaw)
		_k["auto"] = body
	body.position = Vector3(kp.x, k.h(kp.x, kp.z) + (PAALLYSTE if k.drivable(kp.x, kp.z) else 0.0), kp.z)
	body.rotation = Vector3(0, kyaw, 0)


func _ovi_paikka(body: Node3D) -> Vector3:
	return body.transform * OVI


func tick_kajaani(e: bool) -> void:
	var k: Node3D = game.kajaani
	if k == null or not k.built:
		return
	if _k.is_empty() or not is_instance_valid(_k.root):
		_rakenna(k)
		if _k.is_empty():
			return
	if _ajossa != "" and not k.riding:
		_pysakoi()
	var my: Node3D = _k.myyja
	my.visible = auki() or game._talk_who == "autokauppias" and game._talk_box.is_open()
	if game.state != "in_kajaani" or game._talk_box.is_open() or game.cutscene.busy or k.busy or k.riding:
		return
	if game._hint.text != "":
		return
	var wp: Vector3 = k.walker.position
	if Vector2(wp.x - my.position.x, wp.z - my.position.z).length() < MYYJA_R:
		if my.visible:
			game._talk_hint("autokauppias", my, true)
		else:
			game._hint.text = "Vaihtoautot: auki %d–%d. Autot saa katsella." % [int(AUKI.x / 60), int(AUKI.y / 60)]
		return
	var body: StaticBody3D = _k.get("auto")
	if body != null and Vector2(wp.x - _ovi_paikka(body).x, wp.z - _ovi_paikka(body).z).length() < OVI_R:
		game._hint.text = "%s Oma auto: %s" % [Settings.cap("interact"), auto_tiedot(oma).nimi]
		if e and Engine.get_process_frames() != game._talk_end_frame:
			game._talk_open("oma_auto", null)
		return
	for id: String in _k.autot:
		var b: StaticBody3D = _k.autot[id]
		if b.visible and Vector2(wp.x - b.position.x, wp.z - b.position.z).length() < 3.2:
			var a := auto_tiedot(id)
			game._hint.text = "%s, vm %d, %d tkm: %d mk. Kysy myyjältä." % [a.nimi, int(a.vm), int(a.km), hinta(id)]
			return


# --- Puhe ------------------------------------------------------------------------------------------------------

func hello(who: String) -> String:
	match who:
		"autokauppias":
			var my: Node3D = _k.get("myyja")
			if my != null:
				my.play("Idle_Talking", 0.3)
			if not tavattu:
				tavattu = true
				game.tilat.first("autokauppa", 0.2)
				return MYYJA_EKA
			if oma != "" and not rikki:
				return MYYJA_OMA
			return MYYJA_TERVE[game.day % MYYJA_TERVE.size()]
		"oma_auto", "oma_auto_vaala":
			var a := auto_tiedot(oma)
			var rivi := "%s, vm %d, rekkari %s." % [a.nimi, int(a.vm), a.kilpi]
			if rikki:
				rivi += " Ei käynnisty: %s on hajonnut." % a.vika
			return rivi
	return ""


func options(who: String, o: Array) -> void:
	match who:
		"autokauppias":
			for a: Dictionary in AUTOT:
				if a.id == oma:
					continue
				o.append(game._opt("auto_kerro_" + a.id, "%s, vm %d (%d mk)" % [a.nimi, int(a.vm), hinta(a.id)]))
			if not tingitty:
				o.append(game._opt("auto_tingi", "Eikö hinnoista voi tinkiä?"))
			if osamaksu > 0.0:
				o.append(game._opt("auto_maksa", "Maksa osamaksu pois (%s mk)" % game._eur(osamaksu), game.money >= osamaksu,
					"rahaa %s mk" % game._eur(game.money)))
		"oma_auto":
			var syy := _ajo_syy()
			o.append(game._opt("auto_aja", "Aja", syy == "", syy, true))
			var vsyy := syy
			if vsyy == "" and game.money < BENSA_VAALA:
				vsyy = "bensaan %s mk" % game._eur(BENSA_VAALA)
			o.append(game._opt("auto_vaalaan", "Aja Vaalaan (bensa %s mk, n. tunti)" % game._eur(BENSA_VAALA), vsyy == "", vsyy))
			_korjaus_valinta(o)
		"oma_auto_vaala":
			var syy := _ajo_syy()
			if syy == "" and game.money < BENSA_VAALA:
				syy = "bensaan %s mk" % game._eur(BENSA_VAALA)
			o.append(game._opt("auto_kajaaniin", "Aja Kajaaniin (bensa %s mk, n. tunti)" % game._eur(BENSA_VAALA), syy == "",
				syy, true))
			_korjaus_valinta(o)


func _korjaus_valinta(o: Array) -> void:
	if rikki:
		var hk := int(auto_tiedot(oma).korjaus)
		o.append(game._opt("auto_korjaa", "Soita korjaamolle (%d mk, kello +1 h)" % hk, game.money >= hk,
			"rahaa %s mk" % game._eur(game.money), true))


## Miksi omalla autolla ei voi lähteä: "" = voi.
func _ajo_syy() -> String:
	if rikki:
		return "ei käynnisty (%s)" % auto_tiedot(oma).vika
	if _humalassa():
		return "kännissä ei ajeta: kortti lähtee"
	if tankattu_day != game.day and game.money < BENSA:
		return "bensaan %s mk" % game._eur(BENSA)
	return ""


func _auto_valinnat(id: String) -> Array:
	var o: Array = []
	var h := hinta(id) - hyvitys()
	var vaihto := " (vanha hyvitetään %d mk)" % hyvitys() if oma != "" else ""
	o.append(game._opt("auto_osta_" + id, "Ostetaan! (%d mk%s)" % [maxi(h, 0), vaihto], game.money >= h,
		"rahaa %s mk" % game._eur(game.money), true))
	var ksyy := ""
	if not _t().lippu("tehdas_palkattu"):
		ksyy = "vaatii vakituisen työn"
	elif game.money < kasiraha(id):
		ksyy = "käsiraha %d mk" % kasiraha(id)
	if osamaksu > 0.0 and ksyy == "":
		ksyy = "edellinen osamaksu kesken"
	o.append(game._opt("auto_osamaksu_" + id, "Osamaksulla (käsiraha %d mk, sitten %d mk päivässä)" % [kasiraha(id),
		int(OSAMAKSU_ERA)], ksyy == "", ksyy))
	var syy := "kännissä ei ajeta" if _humalassa() else ""
	o.append(game._opt("auto_koeajo_" + id, "Koeajo", syy == "", syy))
	o.append(game._opt("auto_muut", "Katsotaan muita"))
	return o


func choose(id: String) -> bool:
	# Vain omat puhujat: kauppa-auton valinnat ovat myös "auto_"-alkuisia (main.gd _kauppa_auto_buy).
	if not id.begins_with("auto_") or not game._talk_who in talkers:
		return false
	if id.begins_with("auto_kerro_"):
		var a := auto_tiedot(id.substr(11))
		game._talk_box.reply(a.kunto, _auto_valinnat(a.id), "%s, vm %d, %d tkm. Hinta %d mk." % [a.nimi, int(a.vm),
			int(a.km), hinta(a.id)])
		return true
	if id.begins_with("auto_osta_"):
		_osta(id.substr(10), false)
		return true
	if id.begins_with("auto_osamaksu_"):
		_osta(id.substr(14), true)
		return true
	if id.begins_with("auto_koeajo_"):
		var aid := id.substr(12)
		game._talk_box.close()
		_koeajo(aid)
		return true
	match id:
		"auto_muut":
			game._talk_box.reply(MYYJA_MUUT, game._talk_options(), "")
		"auto_avaimet":
			game._talk_box.close()
			avaimet()
		"auto_tingi":
			tingitty = true
			_paivita_piha()
			game._talk_box.reply(TINKI_RIVI, game._talk_options(), "Hinnat −10 %.")
		"auto_maksa":
			game.money -= osamaksu
			var info := "Osamaksu maksettu (%s mk). Auto on nyt kokonaan sun." % game._eur(osamaksu)
			osamaksu = 0.0
			rastit = 0
			game._talk_box.reply("Kiitos! Paperit on puhtaat.", game._talk_options(), info)
		"auto_aja":
			game._talk_box.close()
			aja()
		"auto_vaalaan":
			game._talk_box.close()
			vaalaan()
		"auto_kajaaniin":
			game._talk_box.close()
			kajaaniin()
		"auto_korjaa":
			var hk := int(auto_tiedot(oma).korjaus)
			game.money -= hk
			rikki = false
			korjattu = true
			game._advance_clock(60.0)
			game._talk_box.reply("Korjaamon mies: \"%s vaihdettu. Kulkee taas.\"" % String(auto_tiedot(oma).vika).capitalize(),
				game._talk_options(), "−%d mk. Kello %s." % [hk, game._hhmm(game.clock_min)])
		_:
			return false
	return true


## Kaupat: rahat, liput, avainten välianimaatio ja ensimmäinen ajo pihalta.
func _osta(id: String, osamaksulla: bool) -> void:
	var a := auto_tiedot(id)
	var h := maxi(hinta(id) - hyvitys(), 0)
	var maksu := kasiraha(id) if osamaksulla else h
	if a.is_empty() or game.money < maksu:
		return
	game.money -= maksu
	osamaksu = float(h - maksu) if osamaksulla else 0.0
	rastit = 0
	var rivi := OSAMAKSU_RIVI if osamaksulla else OSTO_RIVI
	likainen = not osamaksulla and _t().arvo("kuumuus") >= LIKAINEN_KUUMUUS
	if likainen:
		rivi = LIKAINEN_RIVI
		game._rikos_event("kuumuus", {"d": LIKAINEN_LISA, "syy": "auto tummalla rahalla"})
	oma = id
	paikka = "kajaani"
	var rp := rivipaikka(AUTOT.find(a))
	kp = rp[0]
	kyaw = rp[1]
	osto_day = game.day
	rikki = false
	korjattu = false
	_t().aseta_lippu("auto_ostettu")
	game.tilat.first("oma_auto", 0.6)
	_paivita_piha()
	Sfx.play("coin", -4.0)
	game._talk_box.reply(rivi, [game._opt("auto_avaimet", "Avaimet käteen", true, "", true)],
		"%s: −%d mk%s. Rahaa %s mk." % [a.nimi, maksu, ", loput %d mk osamaksulla" % int(osamaksu) if osamaksulla else "",
		game._eur(game.money)])


## Avaimet käteen (cutscene.gd auton_avaimet) ja ensimmäinen ajo pihalta.
func avaimet() -> void:
	var k: Node3D = game.kajaani
	var a := auto_tiedot(oma)
	var my: Node3D = _k.myyja
	var body: StaticBody3D = _k.get("auto")
	if a.is_empty() or body == null:
		return
	# Avaimet keulan edessä pihan puolella (kylkien välissä rivissä vain 1,6 m): lavan origo 3,5 m keulasta.
	var eteen: Vector3 = k.to_global(body.transform * Vector3(0, 0, -3.5))
	var ulos: Vector3 = k.global_transform.basis * (body.transform.basis * Vector3(0, 0, -1))
	var cs: Node = game.cutscene
	var poly: PackedVector2Array = _k.get("poly", PackedVector2Array())
	# Maaston törmäyspinta säteellä (h() on ruudukon interpolointi, verkko voi olla senttejä ylempänä) ja pihalla
	# asfaltin paksuus päälle.
	var maa := func(p: Vector3) -> Vector3:
		var l: Vector3 = k.to_local(p)
		# Rinteessä jalkaterän kärki on origoa ylempänä (testissä 1,3 cm maastoverkon sisällä): korkein kohta jalan
		# mitan säteellä.
		var hy := -INF
		for o: Vector2 in [Vector2.ZERO, Vector2(0.18, 0), Vector2(-0.18, 0), Vector2(0, 0.18), Vector2(0, -0.18)]:
			hy = maxf(hy, k.h(l.x + o.x, l.z + o.y))
		var gy: float = k.to_global(Vector3(l.x, hy, l.z)).y
		var y: float = maxf(cs._maa(p, gy), gy)
		if Geometry2D.is_point_in_polygon(Vector2(l.x, l.z), poly):
			y += PAALLYSTE
		else:
			y += 0.01
		return Vector3(p.x, y, p.z)
	cs.hide_nodes = [k.walker, my]  # auto jää näkyviin: se on kohtauksen aihe (propi pelimaailmassa)
	k.busy = true
	game.state = "cutscene"
	cs.auton_avaimet(eteen, ulos, maa, MYYJA_LOOK, a, k.global_transform * body.transform, func() -> void:
		cs.hide_nodes = []
		game.state = "in_kajaani"
		k.busy = false
		aja(true))


## Ajo omalla autolla (eka = välianimaation jälkeen: ei tankkausviestiä päälle).
func aja(eka := false) -> void:
	var syy := _ajo_syy()
	if syy != "":
		game._show_message("Auto ei lähde: %s." % syy, 3.0)
		return
	var info := ""
	if tankattu_day != game.day:
		game.money -= BENSA
		tankattu_day = game.day
		info = "Tankkasit (−%s mk). " % game._eur(BENSA)
	var body: StaticBody3D = _k.get("auto")
	if body == null:
		return
	_kyytiin("oma", auto_tiedot(oma), body.transform)
	game._show_message(info + ("Oma auto! %s pois päältä pysäköidessä." % Settings.cap("mount") if eka
		else "%s: %s pysäköi." % [auto_tiedot(oma).nimi, Settings.cap("mount")]), 4.0)


func _koeajo(id: String) -> void:
	var body: StaticBody3D = _k.autot.get(id)
	if body == null or _humalassa():
		return
	koeajoja += 1
	game.tilat.first("auto_koeajo", 0.2)
	_kyytiin(id, auto_tiedot(id), body.transform)
	game._show_message("Myyjä: \"%s\" Koeajo päättyy, kun nouset autosta (%s)." % [KOEAJO_ALKU, Settings.cap("mount")], 4.5)


## Mopo autotilaan auton paikalle (Kajaanin kehys) ja pelaaja rattiin; auton propi piiloon.
func _kyytiin(kuka: String, a: Dictionary, tr: Transform3D) -> void:
	var k: Node3D = game.kajaani
	var mp: CharacterBody3D = k.mopo
	_mopo_koti = mp.transform
	_mopo_kaatunut = mp.fallen
	_ajossa = kuka
	_paivita_piha()
	mp.transform = Transform3D(Basis(Vector3.UP, tr.basis.get_euler().y), tr.origin + Vector3(0, 0.1, 0))
	mp.velocity = Vector3.ZERO
	mp.set_car(true, a.vari, false, a.malli, a.kilpi)  # sama kilpi kuin pihan propissa (V-274 3)
	k._mopo_on()
	Sfx.play("autonovi", 1.0)


## Autosta ulos (kajaani.gd _mopo_off): oma auto jää siihen, koeajettu palaa pihaan; mopo takaisin paikalleen.
func _pysakoi() -> void:
	var k: Node3D = game.kajaani
	var mp: CharacterBody3D = k.mopo
	var kuka := _ajossa
	_ajossa = ""
	if kuka == "oma":
		kp = Vector3(mp.position.x, k.h(mp.position.x, mp.position.z), mp.position.z)
		kyaw = mp.rotation.y
	mp.set_car(false)
	mp.transform = _mopo_koti
	mp.velocity = Vector3.ZERO
	mp.speed = 0.0
	mp.fallen = _mopo_kaatunut
	_paivita_piha()
	if kuka != "oma" and kuka != "":
		var my: Node3D = _k.get("myyja")
		var rivi: String = KOEAJO_PALUU[koeajoja % KOEAJO_PALUU.size()]
		game._show_message("Myyjä ajaa auton takaisin pihaan: \"%s\"" % rivi, 3.5)
		if my != null:
			my.play("Idle", 0.2)


# --- Matkat Vaalaan ja takaisin ----------------------------------------------------------------------------------

## Kajaanista Vaalaan omalla autolla (main.gd _juna_vaalaan ajolla): auto Vaalan aseman pihaan.
func vaalaan() -> void:
	if _ajo_syy() != "" or game.money < BENSA_VAALA:
		return
	game.money -= BENSA_VAALA
	paikka = "vaala"
	matkat += 1
	game.tilat.first("auto_vaala", 0.3)
	_paivita_oma()
	var a := auto_tiedot(oma)
	game._juna_vaalaan({"malli": a.malli, "vari": a.vari, "kilpi": a.kilpi, "min": AJO_MIN, "title": VAALA_TITLE,
		"repliikit": AJO_REPLIIKIT.vaala})


## Vaalasta Kajaaniin omalla autolla (main.gd _juna_kajaaniin ajolla): auto Kajaanin aseman eteen.
func kajaaniin() -> void:
	if _ajo_syy() != "" or game.money < BENSA_VAALA:
		return
	game.money -= BENSA_VAALA
	paikka = "kajaani"
	kp = Vector3.INF
	matkat += 1
	if not _v.is_empty() and _v.has("auto") and is_instance_valid(_v.auto):
		(_v.auto as Node3D).queue_free()
		_v.erase("auto")
	var a := auto_tiedot(oma)
	game._juna_kajaaniin({"malli": a.malli, "vari": a.vari, "kilpi": a.kilpi, "min": AJO_MIN, "title": KAJAANI_TITLE,
		"repliikit": AJO_REPLIIKIT.kajaani})


## Kajaanin aseman edustan autopaikka (mopon parkin edessä samaan suuntaan): [paikka, yaw] Kajaanin kehyksessä.
func asema_paikka() -> Array:
	var k: Node3D = game.kajaani
	var yaw: float = k.mopo_park_yaw
	var f := Vector3(-sin(yaw), 0, -cos(yaw))
	for d: float in [6.5, -6.5, 12.0, -12.0]:
		var p: Vector3 = k.mopo_park + f * d
		if k._no_building(Vector2(p.x, p.z), 2.5) and not k.is_water(p.x, p.z):
			return [Vector3(p.x, k.h(p.x, p.z), p.z), yaw]
	return [k.mopo_park + f * 6.5, yaw]


## Saavuttu Kajaaniin autolla (main.gd _enter_kajaani): auto aseman eteen ja pelaaja sen viereen. Palauttaa
## pelaajan paikan (Kajaanin kehys) ja katseen.
func saavu_kajaaniin() -> Array:
	var ap := asema_paikka()
	kp = ap[0]
	kyaw = ap[1]
	_paivita_oma()
	var b := Basis(Vector3.UP, kyaw)
	return [kp + b * Vector3(-2.0, 0, 0.6), kyaw]


func tick(_e: bool) -> void:
	if _ajossa != "" and game.kajaani != null and not game.kajaani.riding:
		_pysakoi()  # Kajaanista lähdettiin kesken ajon (kajaani.gd leave): auto jää siihen
	var mt: Node = game.mopo_trip
	if oma == "" or paikka != "vaala" or mt == null or not mt.active or mt.alue != "vaala" or mt.vaala == null \
			or not mt.vaala.built:
		if not _v.is_empty() and _v.has("auto") and is_instance_valid(_v.auto) and paikka != "vaala":
			(_v.auto as Node3D).queue_free()
			_v.erase("auto")
			_v_ovi_pois(_v.get("vl"))
		return
	var vl: Node3D = mt.vaala
	if _v.is_empty() or _v.get("vl") != vl or not _v.has("auto") or not is_instance_valid(_v.auto) \
			or (_v.auto as Node3D).get_meta("auto_id", "") != oma or int(_v.get("esteet", 0)) != _v_esteet(vl).size():
		_v_rakenna(vl)  # myös kun Sivikki tai Tero ja Timo ilmestyvät pihaan auton jälkeen


## Vaalan aseman pihan oven (mopo_trip doors) E: auton valikko (main.gd _on_vaala_door "oma_auto").
func vaala_ovi() -> void:
	if oma != "" and paikka == "vaala" and not game._talk_box.is_open():
		game._talk_open("oma_auto_vaala", null)


func _v_ovi_pois(vl: Variant) -> void:
	if vl is Node3D and is_instance_valid(vl):
		(vl as Node3D).doors = (vl as Node3D).doors.filter(func(d: Dictionary) -> bool: return d.id != "oma_auto")


## Vaalan aseman pihan esteet auton paikalle (Vaalan kehyksessä): [[paikka, säde], ...]. Sivikki 2,1 + 2,4 m (puolikkaat
## pituudet ja väli), Tero ja Timo 2,4 + 0,6 m.
func _v_esteet(vl: Node3D) -> Array:
	var out: Array = []
	var c: Variant = game.get("_kolmio_civic")
	if c is Node3D and is_instance_valid(c) and (c as Node3D).get_parent() == vl:
		out.append([(c as Node3D).position, 4.5])
	var npcs: Variant = game.get("_kolmio_vaala_npcs")
	if npcs is Array:
		for v: Variant in npcs:
			if v is Node3D and is_instance_valid(v) and (v as Node3D).get_parent() == vl:
				out.append([(v as Node3D).position, 3.0])
	return out


## Vaalan aseman piha: auto aseman oven edustalta ulos ja sivuun (mopon paikka on oven edessä).
func _v_rakenna(vl: Node3D) -> void:
	if not _v.is_empty() and _v.has("auto") and is_instance_valid(_v.auto):
		(_v.auto as Node3D).queue_free()
	_v = {}
	var ovi := Vector3.INF
	var out := Vector3.ZERO
	for d in vl.doors:
		if d.id == "asema":
			ovi = d.pos
			out = (d.out as Vector3).normalized()
	if ovi == Vector3.INF:
		return
	var side := out.cross(Vector3.UP).normalized()
	# Paikka oven edustalta ulos ja sivuun niin, ettei auto osu Teron ja Timon Sivikkiin eikä heihin (main.gd
	# _kolmio_vaala_spawn: Sivikki 4,2 m pitkä, sivun suuntaan; testissä auto oli Sivikin päällä).
	var esteet := _v_esteet(vl)
	var p := ovi + out * 6.0 + side * 4.5
	for d: float in [6.0, 9.0, 12.0]:
		var loytyi := false
		for sd: float in [4.5, -4.5, 9.0, -9.0, 13.5, -13.5]:
			var q: Vector3 = ovi + out * d + side * sd
			if esteet.all(func(e: Array) -> bool: return Vector2(q.x - e[0].x, q.z - e[0].z).length() > e[1]):
				p = q
				loytyi = true
				break
		if loytyi:
			break
	p.y = vl.h(p.x, p.z)
	var a := auto_tiedot(oma)
	var body := StaticBody3D.new()
	vl.add_child(body)
	body.position = p
	body.rotation.y = atan2(side.x, side.z)  # keula (-Z) sivuun aseman suuntaisesti
	body.add_child(B.box_shape(AUTO_LAATIKKO, Vector3(0, 0.78, 0.07)))
	Vehicles.henkiloauto(body, a.malli, a.vari, a.kilpi)
	body.set_meta("auto_id", oma)
	_v = {"vl": vl, "auto": body, "ovi": body.transform * OVI, "esteet": esteet.size()}
	# Kuljettajan ovi aseman pihan oviin (mopo_trip valitsee lähimmän): Teron ja Timon juttelupisteellä on r 7 (main.gd
	# _kolmio_vaala_spawn), joten sama säde, ettei heidän vihjeensä peitä autoa sen vieressä.
	_v_ovi_pois(vl)
	vl.doors.append({"id": "oma_auto", "pos": _v.ovi, "out": -side, "r": 7.0, "walk": true, "hint": "autolle",
		"text": "Oma auto: %s" % a.nimi})


## Vaalassa saavuttaessa (main.gd _juna_vaalaan ajolla): pelaajan paikka auton vieressä (mopo_tripin kehys).
func saavu_vaalaan() -> Vector3:
	var mt: Node = game.mopo_trip
	var vl: Node3D = mt.vaala
	_v_rakenna(vl)
	if _v.is_empty():
		return Vector3.INF
	var body: Node3D = _v.auto
	return body.transform * Vector3(-2.0, 0.4, 0.6)


# --- Päivä, tapahtumat ja tallennus ---------------------------------------------------------------------------

func aamu(_at_m: bool) -> String:
	if _ajossa != "" and game.kajaani != null:
		_pysakoi()
	var rivit: Array = []
	if _aamu_rivi != "":
		rivit.append(_aamu_rivi)
		_aamu_rivi = ""
	if oma == "":
		return " ".join(rivit)
	var a := auto_tiedot(oma)
	var kulut := minf(KULUT_PAIVA, maxf(game.money, 0.0))
	game.money -= kulut
	if kulut <= 0.0:
		rivit.append("Auton vakuutus ja vero jäi maksamatta.")
	elif kulut < KULUT_PAIVA:
		rivit.append("Auton vakuutus ja vero −%s mk (loput jäi maksamatta)." % game._eur(kulut))
	else:
		rivit.append("Auton vakuutus ja vero −%s mk." % game._eur(kulut))
	if osamaksu > 0.0:
		var era := minf(OSAMAKSU_ERA, osamaksu)
		if game.money >= era:
			game.money -= era
			osamaksu -= era
			rastit = 0
			rivit.append("Osamaksuerä −%s mk (jäljellä %s mk)." % [game._eur(era), game._eur(osamaksu)] if osamaksu > 0.0
				else "Viimeinen osamaksuerä maksettu: auto on kokonaan sun.")
		else:
			rastit += 1
			if rastit >= RASTIT_MAX:
				rivit.append("Autokauppias haki %s:n takaisin: %d osamaksuerää maksamatta. Käsiraha meni." % [a.nimi, rastit])
				_luovu()
				return " ".join(rivit)
			rivit.append("Osamaksuerä jäi maksamatta (%d / %d). Kolmannesta lähtee auto." % [rastit, RASTIT_MAX])
	if not rikki and not korjattu and int(a.vika_paiva) > 0 and game.day - osto_day >= int(a.vika_paiva):
		rikki = true
		rivit.append("%s ei käynnisty: %s hajosi. Korjaus %d mk." % [a.nimi, a.vika, int(a.korjaus)])
	return " ".join(rivit)


## Auto pois (takaisinhaku tai takavarikko): pihaan takaisin myyntiin.
func _luovu() -> void:
	if _ajossa == "oma":
		game.kajaani._mopo_off(true)
		_pysakoi()
	oma = ""
	osamaksu = 0.0
	rastit = 0
	rikki = false
	likainen = false
	kp = Vector3.INF
	paikka = "kajaani"
	_paivita_piha()
	if not _v.is_empty() and _v.has("auto") and is_instance_valid(_v.auto):
		(_v.auto as Node3D).queue_free()
		_v.erase("auto")


func on_event(ev: String, _data: Dictionary) -> void:
	if ev == "pidatys" and likainen and oma != "":
		_aamu_rivi = "Poliisi takavarikoi %s:n: huumerahalla ostettu." % auto_tiedot(oma).nimi
		_luovu()


func progress(_key: String) -> String:
	return ""


func riskit() -> Dictionary:
	if oma == "":
		return {}
	var a := auto_tiedot(oma)
	var rivit := ["%s, vm %d (%s)" % [a.nimi, int(a.vm), "Kajaanissa" if paikka == "kajaani" else "Vaalan asemalla"],
		"Kulut: vakuutus ja vero %s mk/päivä, bensa %s mk ajopäivänä" % [game._eur(KULUT_PAIVA), game._eur(BENSA)]]
	if osamaksu > 0.0:
		rivit.append("Osamaksua jäljellä %s mk (%s mk/päivä)" % [game._eur(osamaksu), game._eur(OSAMAKSU_ERA)])
	if likainen:
		rivit.append("Ostettu huumerahalla: pidätyksessä auto takavarikoidaan")
	if rikki:
		rivit.append("Rikki: %s (korjaus %d mk)" % [a.vika, int(a.korjaus)])
	return {"otsikko": "Oma auto", "rivit": rivit}


func save_to(cfg: ConfigFile) -> void:
	var s := "rikos_oma_auto"
	cfg.set_value(s, "oma", oma)
	cfg.set_value(s, "paikka", paikka)
	cfg.set_value(s, "kp", [kp.x, kp.y, kp.z] if kp != Vector3.INF else [])
	cfg.set_value(s, "kyaw", kyaw)
	cfg.set_value(s, "osto_day", osto_day)
	cfg.set_value(s, "rikki", rikki)
	cfg.set_value(s, "korjattu", korjattu)
	cfg.set_value(s, "tankattu_day", tankattu_day)
	cfg.set_value(s, "osamaksu", osamaksu)
	cfg.set_value(s, "rastit", rastit)
	cfg.set_value(s, "likainen", likainen)
	cfg.set_value(s, "tingitty", tingitty)
	cfg.set_value(s, "tavattu", tavattu)
	cfg.set_value(s, "koeajoja", koeajoja)
	cfg.set_value(s, "matkat", matkat)
	cfg.set_value(s, "aamu_rivi", _aamu_rivi)


func load_from(cfg: ConfigFile) -> void:
	var s := "rikos_oma_auto"
	if _ajossa != "" and game.kajaani != null:
		if game.kajaani.riding:
			game.kajaani._mopo_off(true)
		_pysakoi()  # kesken oleva ajo ei palaa (V-258): mopo pois autotilasta
	oma = str(cfg.get_value(s, "oma", ""))
	paikka = str(cfg.get_value(s, "paikka", "kajaani"))
	var q: Array = cfg.get_value(s, "kp", [])
	kp = Vector3(q[0], q[1], q[2]) if q.size() == 3 else Vector3.INF
	kyaw = float(cfg.get_value(s, "kyaw", 0.0))
	osto_day = int(cfg.get_value(s, "osto_day", -1))
	rikki = bool(cfg.get_value(s, "rikki", false))
	korjattu = bool(cfg.get_value(s, "korjattu", false))
	tankattu_day = int(cfg.get_value(s, "tankattu_day", -1))
	osamaksu = float(cfg.get_value(s, "osamaksu", 0.0))
	rastit = int(cfg.get_value(s, "rastit", 0))
	likainen = bool(cfg.get_value(s, "likainen", false))
	tingitty = bool(cfg.get_value(s, "tingitty", false))
	tavattu = bool(cfg.get_value(s, "tavattu", false))
	koeajoja = int(cfg.get_value(s, "koeajoja", 0))
	matkat = int(cfg.get_value(s, "matkat", 0))
	_aamu_rivi = str(cfg.get_value(s, "aamu_rivi", ""))
	_paivita_piha()
	if not _v.is_empty() and _v.has("auto") and is_instance_valid(_v.auto):
		(_v.auto as Node3D).queue_free()
	_v = {}
