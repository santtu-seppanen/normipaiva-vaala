extends RefCounted
## Golflyönti 3D-hahmolle: molemmat kädet mailassa, vartalon kierto, painonsiirto ja jalat maassa. Asento lasketaan vaiheesta u
## (0 = tähtäys, 1 = taka-asento, 2 = osuma, 3 = loppuasento) avainasennoista, joten sama koodi käy pelaajalle (mittari ajaa
## u:ta), vastustajille ja Jonille pellon laidassa.
##
## Hahmon avaruus: hahmo katsoo palloon (-Z), oikeakätisen kohde on vasemmalla (-X). Mailan taso kulkee pallon ja hartioiden
## kautta: kulma 0 = maila pallossa, 90° = maila takana (+X), 180° = ylhäällä. Kädet = hartioiden keskipiste + R(a), maila
## jatkaa kulmaan a + w (ranteiden sarana). Ote molemmille käsille: Ote.solve ja Ote.kasi.

const Ote := preload("res://scripts/ote.gd")
const Mallit := preload("res://scripts/golf_mallit.gd")
const Pose := preload("res://scripts/pose.gd")
const Contact := preload("res://scripts/contact.gd")

## Rivi: [u, lantio, hartiat, käsivarret a, ranteet w, käsien etäisyys, painonsiirto (x), pään seuranta, vasen kyynärpää,
## oikea kyynärpää, lavan kierto] (asteina, metreinä). Kyynärpäiden, ranteiden ja lavan kulmat on haettu nivelrajoihin
## työkalulla tools/testit/golf_sovitus.gd yhtä aikaa pelaajan, Jonin ja Esan mitoille (kädet pysyvät mailassa ilman, että nivelet.gd rajaa asentoa).
const LYONTI := [
	[0.0, 0.0, -14.9, -4.0, 4.0, 0.53, 0.0, 1.0, 21.9, -83.5, 0.0],
	[0.35, 10.0, 28.6, 45.8, 37.6, 0.548, 0.012, 1.0, 23.5, -46.5, 0.0],
	[1.0, 40.0, 90.2, 99.2, 81.2, 0.455, 0.025, 1.0, -9.2, -48.0, 26.5],
	[1.5, 4.0, 41.3, 55.2, 82.0, 0.5, -0.02, 1.0, 35.0, -48.0, 20.3],
	[1.8, -22.0, 11.7, 26.4, 51.8, 0.539, -0.05, 1.0, 37.3, -107.1, 0.0],
	[2.0, -36.0, -10.6, -8.9, 11.9, 0.565, -0.06, 1.0, 39.5, -110.0, 0.0],
	[2.3, -54.0, -46.2, -24.5, -37.5, 0.53, -0.075, 0.7, 38.0, -134.1, 0.0],
	[3.0, -82.0, -98.0, -128.0, -70.0, 0.47, -0.09, 0.0, 40.0, -136.0, 0.0],
]
const PUTTI := [
	[0.0, 0.0, -26.8, 0.0, 0.0, 0.558, 0.0, 1.0, 60.9, -77.7, 0.0],
	[1.0, 0.0, -22.1, 17.6, 0.0, 0.539, 0.0, 1.0, 59.0, -75.4, 0.0],
	[2.0, 0.0, -22.2, 0.0, 0.0, 0.558, 0.0, 1.0, 60.9, -77.2, 0.0],
	[3.0, 0.0, -24.7, -19.0, 0.0, 0.513, 0.0, 0.8, 59.0, -79.5, 0.0],
]
## Käsien kierto otteen ympäri (asteina): vasen ja oikea.
const OTE_KIERTO := [0.0, -20.0]
const OTE_KIERTO_PUTTI := [0.0, -40.0]
const KALLISTUS := 0.52  # selän etukallistus (rad)
const KALLISTUS_PUTTI := 0.72
const VINOUS := 0.6  # otteen vinous kämmenessä (rad): maila kulkee sormien tyvestä kämmenen kantaan
const POLVI := 0.055  # vartalo laskee, polvet joustavat
const JALKA_X := 0.17
const KASIVALI := 0.043  # kädet otteen keskeltä kumpaankin suuntaan

var ch: Node3D
var maila: Node3D
var tyyppi := ""
var u := 0.0
var pallo := Vector3.ZERO  # pallon paikka hahmon avaruudessa, kun hahmo seisoo tasaisella (aseta laskee)
var _paikka := Vector3.ZERO  # seisomapaikka (hahmon vanhemman avaruus)
var _yaw := 0.0
var _ote := {}
var _c0 := Vector3.ZERO  # hartioiden keskipiste tähtäyksessä
var _maa := {"_l": 0.0, "_r": 0.0}  # maan korkeus jalkojen kohdalla seisomapaikasta
var kallistus := KALLISTUS
var vinous := VINOUS
var _kasi := {}  # käden luu mailan kehyksessä: kädet ovat mailassa kiinni koko lyönnin ajan
var rivit: Array = []  # asennot (LYONTI tai PUTTI); golf_sovitus.gd kokeilee muita arvoja
var ote_kierto: Array = [0.0, 0.0]
var sovitus := false  # golf_sovitus.gd hakee taulukon arvoja: ei omaa lisäkiertoa
var _kyynar := {"_l": 0.0, "_r": 0.0}  # kyynärpään lisäkierto hahmon mittojen mukaan (_sovita_kyynarat)
var virhe := {}  # käsi irti kohteesta [m, rad] viimeisimmässä asennossa (testit)


func _init(hahmo: Node3D, laji := "rauta") -> void:
	ch = hahmo
	ch.play("Idle", 0.0)
	vaihda(laji)


## Maila vaihtuu: uusi malli ja otteet.
func vaihda(laji: String) -> void:
	if laji == tyyppi:
		return
	tyyppi = laji
	if maila != null:
		maila.queue_free()
	maila = Mallit.maila(laji)
	rivit = (PUTTI if putti() else LYONTI).duplicate(true)
	ote_kierto = (OTE_KIERTO_PUTTI if putti() else OTE_KIERTO).duplicate()
	kallistus = KALLISTUS_PUTTI if putti() else KALLISTUS
	ch.add_child(maila)
	sovita_ote()


## Sormet otteelle ja käsien paikat mailassa uudelleen (mailan vaihto, golf_sovitus.gd:n kokeilut).
func sovita_ote() -> void:
	_kasi.clear()
	for lr: String in ["_l", "_r"]:
		var opts := {"oblique": vinous, "sivuava": true}
		_ote[lr] = Ote.solve(ch, lr, Mallit.OTE_R, opts, Ote.fit(ch, lr, Mallit.OTE_R, opts))
		if not (_ote[lr] as Dictionary).is_empty():
			ch.set_grip(lr, _ote[lr].rots)
	_c0 = Vector3.ZERO


func putti() -> bool:
	return tyyppi == "putti"


## Hahmo pallon viereen: pallo_p ja kohde vanhemman avaruudessa, maa = Callable(Vector3) -> y (vanhemman avaruus).
func aseta(pallo_p: Vector3, suunta: Vector3, maa := Callable()) -> void:
	var s := Vector3(suunta.x, 0, suunta.z).normalized()
	_yaw = atan2(-s.x, -s.z) - PI / 2.0  # kohde vasemmalla (-X)
	var uusi := _c0 == Vector3.ZERO and not sovitus
	_mittaa()
	var b := Basis(Vector3.UP, _yaw)
	_paikka = pallo_p - b * Vector3(pallo.x, 0, pallo.z)
	if maa.is_valid():
		_paikka.y = maa.call(_paikka)
		for lr: String in ["_l", "_r"]:
			var j := _paikka + b * Vector3(-JALKA_X if lr == "_l" else JALKA_X, 0, 0)
			_maa[lr] = clampf(float(maa.call(j)) - _paikka.y, -0.15, 0.15)
	else:
		_paikka.y = pallo_p.y
	pallo.y = pallo_p.y - _paikka.y
	if uusi:
		_sovita_kyynarat()
	asento(u)


## Taulukon kyynärpäät on sovitettu pelaajan, Jonin ja Esan mitoille. Muulla hahmolla nivelraja voi pysäyttää käden
## kesken heilautuksen, jolloin se irtoaa mailasta (V-756). Haetaan kummallekin kyynärpäälle yksi lisäkierto, jolla käsi pysyy
## mailassa koko lyönnin: sama kierto joka vaiheessa, joten liike ei nyi. Tehdään kerran hahmoa ja mailaa kohti.
func _sovita_kyynarat() -> void:
	_kyynar = {"_l": 0.0, "_r": 0.0}
	var paras := {"_l": INF, "_r": INF}
	var tulos := {"_l": 0.0, "_r": 0.0}
	for lisa: float in [0.0, 12.0, -12.0, 24.0, -24.0, 36.0, -36.0, 50.0, -50.0]:
		var pahin := {"_l": 0.0, "_r": 0.0}
		for lr: String in _kyynar:
			_kyynar[lr] = lisa
		for i in 13:
			asento(i * 0.25)
			for lr: String in virhe:
				pahin[lr] = maxf(pahin[lr], float(virhe[lr][0]))
		for lr: String in paras:
			if pahin[lr] < paras[lr] - 0.004:
				paras[lr] = pahin[lr]
				tulos[lr] = lisa
		if maxf(paras._l, paras._r) < 0.06:
			break  # tavallinen tapaus: ensimmäinen kokeilu riittää
	_kyynar = tulos
	if OS.has_environment("NIVEL_LOKI"):
		print("GOLF kyynärpäiden lisäkierto %s, pahin rako %s" % [tulos, paras])


## Tähtäysasennon mitat: hartioiden paikka ja pallon etäisyys mailan pituudesta. Kerran mailaa kohti.
func _mittaa() -> void:
	if _c0 != Vector3.ZERO:
		return
	ch.position = Vector3.ZERO
	ch.rotation = Vector3.ZERO
	_vartalo(_avain(0.0))
	_lukitse()
	ch.refresh_pose()
	_c0 = (ch.bone_position("upperarm_l") + ch.bone_position("upperarm_r")) / 2.0
	_c0.y -= _lapa(_avain(0.0), 0.0).y - 0.004  # maila on pystyssä enintään 0,97: loput korkeudesta käsistä, lapa maassa
	pallo = _lapa(_avain(0.0), 0.0)
	pallo.y = 0.0


## Lyönti tehdään aina samasta hengityksen vaiheesta: hartiat elävät Idle-animaatiossa sentin, ja mailan paikka on laskettu
## kerran (_mittaa). Muuten lapa olisi milloin irti maasta, milloin maan sisällä.
func _lukitse() -> void:
	if ch.anim != null and ch.anim.is_playing():
		ch.anim.seek(0.0, false)


func _avain(t: float) -> Array:
	var r := rivit
	var i := 0
	while i < r.size() - 2 and t > float(r[i + 1][0]):
		i += 1
	var p1: Array = r[i]
	var p2: Array = r[i + 1]
	var p0: Array = r[maxi(i - 1, 0)]
	var p3: Array = r[mini(i + 2, r.size() - 1)]
	var x := clampf((t - float(p1[0])) / (float(p2[0]) - float(p1[0])), 0.0, 1.0)
	var out: Array = []
	for k in range(1, 11):
		# Hermite, tangentit naapureista ajan mukaan (nopeus jatkuu avainten yli).
		var dt: float = p2[0] - p1[0]
		var m1: float = 0.0 if i == 0 else (p2[k] - p0[k]) / (p2[0] - p0[0]) * dt
		var m2: float = 0.0 if i == r.size() - 2 else (p3[k] - p1[k]) / (p3[0] - p1[0]) * dt
		if absf(float(p1[0]) - 1.0) < 0.01:
			m1 = 0.0  # taka-asennossa liike pysähtyy
		if absf(float(p2[0]) - 1.0) < 0.01:
			m2 = 0.0
		var x2 := x * x
		var x3 := x2 * x
		out.append((2.0 * x3 - 3.0 * x2 + 1.0) * p1[k] + (x3 - 2.0 * x2 + x) * m1 + (-2.0 * x3 + 3.0 * x2) * p2[k] + (x3 - x2) * m2)
	return out


func _suunta(alas: Vector3, kulma: float) -> Vector3:
	return alas * cos(kulma) + Vector3.RIGHT * sin(kulma)


## Käsivarsien suunta alas (hieman eteen) ja mailan suunta: lapa maassa tähtäyksessä.
func _kadet(a: Array) -> Vector3:
	var alas := Vector3(0, -0.965, -0.262).normalized()
	return _c0 + _suunta(alas, deg_to_rad(a[2])) * float(a[4])


func _maila_alas() -> Vector3:
	var ala: float = Mallit.MAILAT[tyyppi].ala
	var y := (_kadet(_avain(0.0)).y - 0.004) / ala
	y = clampf(y, 0.5, 0.97)
	return Vector3(0, -y, -sqrt(1.0 - y * y))


func _lapa(a: Array, _t: float) -> Vector3:
	return _kadet(a) + _suunta(_maila_alas(), deg_to_rad(float(a[2]) + float(a[3]))) * float(Mallit.MAILAT[tyyppi].ala)


func _vartalo(a: Array) -> void:
	var kall := kallistus
	# Loppuasennossa selkä suoristuu.
	var suora := clampf(-float(a[1]) / 100.0, 0.0, 1.0)
	kall *= 1.0 - 0.62 * suora
	var lantio := deg_to_rad(-float(a[0]))  # + = takaheilautus: hahmo kääntyy oikealle (+X), eli -Y:n ympäri
	ch.set_override("pelvis", Vector3.UP, lantio)
	ch.set_override("spine_01", Vector3.RIGHT, -kall)
	var akseli := Basis(Vector3.RIGHT, -kall) * Vector3.UP
	var kierto := deg_to_rad(-(float(a[1]) - float(a[0])))
	ch.set_override("spine_02", akseli, kierto * 0.5)
	ch.set_override("spine_03", akseli, kierto * 0.5)
	# Pää: katse pallossa osumaan asti, sitten kohteeseen.
	var h := deg_to_rad(float(a[1])) * float(a[6])
	ch.set_override("neck_01", akseli, h * 0.5)
	ch.set_override("Head", akseli, h * 0.5)


## Asento vaiheessa t (0..3) voimalla k (0..1: lyhyt lyönti = pienempi heilautus).
func asento(t: float, k := 1.0) -> void:
	u = t
	_mittaa()
	var a := _avain(t)
	var kk := lerpf(0.42, 1.0, clampf(k, 0.0, 1.0)) if not putti() else lerpf(0.25, 1.5, clampf(k, 0.0, 1.0))
	var a0 := _avain(0.0)
	for i in a.size():  # voima skaalaa poikkeaman tähtäysasennosta; osumassa poikkeama on lähes nolla
		if i != 6:
			a[i] = a0[i] + (a[i] - a0[i]) * (kk if i < 4 or i > 6 else 1.0)
	var b := Basis(Vector3.UP, _yaw)
	ch.rotation = Vector3(0, _yaw, 0)
	ch.position = _paikka + b * Vector3(float(a[5]), -POLVI, 0)
	_vartalo(a)
	_jalat(a)
	_lukitse()
	ch.refresh_pose()
	var siirto := Vector3(float(a[5]), -POLVI, 0)  # hahmon juuri siirtyi: kiinteät pisteet lasketaan takaisin
	var g := _kadet(a) - siirto * Vector3(1, 0, 1) + Vector3(0, POLVI, 0)
	var fi := deg_to_rad(float(a[2]) + float(a[3]))
	var s := _suunta(_maila_alas(), fi).normalized()
	g.y += pallo.y * clampf(1.0 - absf(fi) / 0.8, 0.0, 1.0)  # rinteessä lapa osuu palloon
	# Johtavan (vasen) käden ulottuvuus: kädet lähemmäs hartiaa, jos käsivarsi ei yllä.
	var lsh: Vector3 = ch.bone_position("upperarm_l")
	var rsh: Vector3 = ch.bone_position("upperarm_r")
	var pit: float = lsh.distance_to(ch.bone_position("lowerarm_l")) + ch.bone_position("lowerarm_l").distance_to(ch.bone_position("hand_l")) + 0.05
	for r in 2:
		g = lsh + (g - lsh).limit_length(pit)
		g = rsh + (g - rsh).limit_length(pit + 0.02)
	# Mailan lapa avautuu ja sulkeutuu varren ympäri heilautuksen mukana (kärki ylös vaakatasossa).
	var tang := _maila_alas() * sin(fi) - Vector3.RIGHT * cos(fi)  # lavan kulkusuunta alaspäin (tähtäyksessä kohteeseen -X)
	var rulla := (clampf(fi, -PI / 2.0, PI / 2.0) if not putti() else 0.0) + deg_to_rad(float(a[9]))
	var osuma := (Basis(s, rulla) * tang).normalized()
	var yy := -s
	var zz := (-osuma - yy * yy.dot(-osuma)).normalized()
	maila.transform = Transform3D(Basis(yy.cross(zz), yy, zz), g)
	if _kasi.is_empty():
		_otteet(maila.transform, lsh, rsh)
	# Kumpikin käsi yltää otteeseensa: hartioiden leveys ja käsivarren pituus vaihtelevat hahmoittain (V-756: pelaajan oikea
	# käsi irtosi mailasta puolivälissä). Kädet siirtyvät lähemmäs hartioita, kunnes molemmat yltävät.
	for r in 12:
		var yli := 0.0
		for lr: String in _kasi:
			var olka := lsh if lr == "_l" else rsh
			var p: Vector3 = (maila.transform * (_kasi[lr] as Transform3D)).origin
			var liikaa := p.distance_to(olka) - _ulottuma(lr)
			if liikaa > 0.0:
				maila.position += (olka - p).normalized() * liikaa
				yli = maxf(yli, liikaa)
		if yli < 0.001:
			break
	for lr: String in ["_l", "_r"]:
		if not _kasi.has(lr):
			continue
		var x: Transform3D = maila.transform * (_kasi[lr] as Transform3D)
		var sh := lsh if lr == "_l" else rsh
		# Kyynärpään suunta: käsivarren ympäri kulmassa a[7] / a[8] viitesuunnasta (taakse ja ulos).
		var v := (x.origin - sh).normalized()
		var viite := Vector3(-0.6 if lr == "_l" else 0.6, -0.2, 1.0)
		viite = (viite - v * viite.dot(v)).normalized()
		var pole := (sh + x.origin) / 2.0 + Basis(v, deg_to_rad(float(a[7 if lr == "_l" else 8]) + float(_kyynar[lr]))) * viite * 0.4
		ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, x.origin, pole)
		ch.set_ik_orient("arm" + lr, x.basis.orthonormalized(), 1.0)
	_lukitse()
	ch.refresh_pose()
	for lr: String in _kasi:
		var x: Transform3D = maila.transform * (_kasi[lr] as Transform3D)
		var kb: Basis = ((ch.model.transform * ch.skeleton.transform) as Transform3D).basis.orthonormalized() \
			* ch.skeleton.get_bone_global_pose(ch.skeleton.find_bone("hand" + lr)).basis.orthonormalized()
		virhe[lr] = [(ch.bone_position("hand" + lr) as Vector3).distance_to(x.origin),
			kb.get_rotation_quaternion().angle_to(x.basis.orthonormalized().get_rotation_quaternion())]


## Käsivarren mitta olkapäästä ranteeseen (aivan suora kyynärpää jää käyttämättä).
func _ulottuma(lr: String) -> float:
	var kyyn: Vector3 = ch.bone_position("lowerarm" + lr)
	return ((ch.bone_position("upperarm" + lr) as Vector3).distance_to(kyyn) + kyyn.distance_to(ch.bone_position("hand" + lr))) * 0.995


## Käsien paikat mailan kehyksessä kerran: vasen ylempänä, kämmenet vastakkain (vasemman kämmen kohteesta poispäin, +Z).
func _otteet(m: Transform3D, lsh: Vector3, rsh: Vector3) -> void:
	for lr: String in ["_l", "_r"]:
		var o: Dictionary = _ote[lr]
		if o.is_empty():
			continue
		var vas := lr == "_l"
		var p := Vector3(0, KASIVALI if vas else -KASIVALI, 0)
		var sisaan := Basis(Vector3.UP, deg_to_rad(float(ote_kierto[0 if vas else 1]))) * Vector3(0, 0, 1.0 if vas else -1.0)
		var sormet: Vector3 = m.basis.inverse() * (m * p - (lsh if vas else rsh))
		_kasi[lr] = Ote.kasi(o, p, Vector3.UP, sisaan, sormet)


## Jalat paikoillaan maassa, pohjat vaakaan ja kärjet hieman ulos; loppuasennossa oikea kantapää nousee ja polvi kääntyy
## kohteeseen.
func _jalat(a: Array) -> void:
	var siirto := Vector3(float(a[5]), -POLVI, 0)
	var nosto := clampf((-float(a[0]) - 36.0) / 46.0, 0.0, 1.0)
	var pohja: float = Pose.FOOT_H + float(ch.get("shoe_sole") if ch.get("shoe_sole") != null else 0.0)
	for lr: String in ["_l", "_r"]:
		var x := -JALKA_X if lr == "_l" else JALKA_X
		var kohta := Vector3(x, float(_maa[lr]) + pohja, 0.03) - siirto
		var polvi := Vector3(x * 1.3, 0.45, -0.6) - siirto
		var asento_b := Basis(Vector3.UP, 0.22 if lr == "_l" else -0.16)
		if lr == "_r" and nosto > 0.0:
			# Kierto päkiän ympäri: kantapää ylös ja varpaat kohti kohdetta.
			var kierto := Basis(Vector3.UP, 0.75 * nosto) * Basis(Vector3.RIGHT, -0.85 * nosto)
			var pakia := Vector3(0, -pohja, -0.205)
			kohta += asento_b * (pakia - kierto * pakia)
			asento_b = asento_b * kierto
			polvi = polvi.lerp(Vector3(-0.3, 0.4, -0.55) - siirto, nosto)
		ch.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, kohta, polvi)
		ch.set_ik_orient("leg" + lr, asento_b * Contact.foot_basis(ch, lr, true), 1.0)


## Lyönti ajassa: vaihe u ajan s funktiona, kun taka-asento on hetkellä 0 (alastulo 0,30 s, loppu 0,75 s).
static func alas_vaihe(s: float) -> float:
	if s < 0.3:
		var x := s / 0.3
		return 1.0 + x * x * (1.6 - 0.6 * x)
	return 2.0 + minf(1.0 - pow(1.0 - clampf((s - 0.3) / 0.75, 0.0, 1.0), 2.2), 1.0)


## Lapa ja otteet pois (hahmo jatkaa muuta).
func vapauta() -> void:
	if is_instance_valid(maila):
		maila.queue_free()
	if is_instance_valid(ch):
		for lr: String in ["_l", "_r"]:
			ch.clear_grip(lr)
		ch.clear_ik()
		ch.clear_overrides()
