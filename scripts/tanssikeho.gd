extends RefCounted
## Tanssikeho: koko vartalon tanssiasento animaation (Idle) päälle (docs/tanssi.md). Liike (tanssiliikkeet.gd) antaa
## joka ruutu asennon sanakirjana; keho pehmentää kanavat kriittisesti vaimennetuilla jousilla ja asettaa ne hahmoon:
## lantion siirto (character.gd lantio_siirto), lantion, selkärangan, kaulan, pään ja solisluiden ohitukset, jalat
## lattiaan IK:lla (kantapää nousee päkiän ympäri) ja kädet IK:lla rintakehän kehyksessä, joten kädet kulkevat vartalon
## mukana kuin oikeasti kiinni olevat. Pää pitää oman asentonsa hahmon kehyksessä (eristys): kun rinta kiertyy, kaula
## kiertyy vastaan.
##
## Hahmon avaruus: eteen F = -Z, oikea R = +X, ylös U. Kanavat ovat (R, U, F)-komponentteina:
##   paikka Vector3(oikealle, ylös, eteen) m; asento Vector3(eteen, oikealle, oikealle kiertyen) rad, jossa
##   x = osan yläpää kallistuu eteen, y = yläpää kallistuu oikealle, z = etupuoli kiertyy oikealle.
## Kanavat (puuttuva = lepo):
##   lantio Vector3 m          lantion siirto
##   lantio_k Vector3 rad      lantion asento (x > 0: pakarat taakse, y < 0: oikea lonkka ylös)
##   ylakeho Vector3 rad       rintakehän asento hahmon kehyksessä (jaetaan selkänikamille lantion asennosta)
##   s1, s2, s3 Vector3 rad    lisäkierto yksittäiselle selkänikamalle (kehoaalto)
##   paa Vector3 rad           pään asento hahmon kehyksessä (kaula ja pää jakavat eron rintakehään)
##   olka_l, olka_r Vector2    solisluu: x = nosto, y = eteen (rad)
##   kaanto float rad          koko hahmon kierto pystyakselin ympäri (oikealle +), jalat kääntyvät päkiöillä
##   jl, jr Vector3 m          jalkaterän siirto perusasennosta (oikealle, nosto, eteen)
##   jl_kanta, jr_kanta float  kantapään nosto päkiän ympäri (rad)
##   jl_kierto, jr_kierto float varpaat ulospäin (rad)
##   pl, pr Vector3            polven suunta (oikealle, ylös, eteen), oletus eteen ja hieman ulos
##   kl, kr Vector3 m          ranne olkanivelestä rintakehän kehyksessä
##   kl_kyyn, kr_kyyn Vector3  kyynärpään suunta rintakehän kehyksessä
##   kl_sormet, kl_kammen Vector3 (ja kr_)  sormien ja kämmenen suunta rintakehän kehyksessä; kl_ow paino 0..1
##   kl_auki, kr_auki float    sormet auki 0..1
##   kl_abs, kr_abs float      paino 0..1 absoluuttiselle kohteelle kl_p / kr_p (hahmon avaruus, esim. reidellä;
##                             jousi lantion kehyksessä, joten kohde seuraa lantiota viiveettä)
##   kl_pois, kr_pois float    1 = keho ei ohjaa tätä kättä (toinen järjestelmä ohjaa, esim. riisuminen)
##   jalat_pois float          1 = keho ei ohjaa jalkoja eikä lantion siirtoa (kävely animaatiolla)

const Contact := preload("res://scripts/contact.gd")
const Pose := preload("res://scripts/pose.gd")
const Lapimenot := preload("res://scripts/lapimenot.gd")

const R := Vector3.RIGHT
const U := Vector3.UP
const F := Vector3(0, 0, -1)
const SELKA := ["spine_01", "spine_02", "spine_03"]
const SELKA_W := [0.3, 0.35, 0.35]
## Jousien puoliintumisajat (s): pää ja kädet laahaavat hieman vartalon perässä (jatkoliike), jalat tarkasti.
const PUOLI := {"lantio": 0.06, "lantio_k": 0.07, "ylakeho": 0.09, "s1": 0.08, "s2": 0.08, "s3": 0.08, "paa": 0.12,
	"olka_l": 0.08, "olka_r": 0.08, "kaanto": 0.1, "jl": 0.03, "jr": 0.03, "jl_kanta": 0.05, "jr_kanta": 0.05,
	"jl_kierto": 0.06, "jr_kierto": 0.06, "pl": 0.08, "pr": 0.08, "kl": 0.11, "kr": 0.11, "kl_kyyn": 0.12,
	"kr_kyyn": 0.12, "kl_sormet": 0.12, "kr_sormet": 0.12, "kl_kammen": 0.12, "kr_kammen": 0.12, "kl_ow": 0.15,
	"kr_ow": 0.15, "kl_auki": 0.15, "kr_auki": 0.15, "kl_abs": 0.12, "kr_abs": 0.12, "kl_p": 0.08, "kr_p": 0.08}
const KAMMEN_VARA := 0.008  # kämmenen ja pinnan väli (m): kosketus ilman läpimenoa (Lapimenot.TOL 4 mm)
const KADEN_ULOTTUMA := 0.94  # ranteen kohde enintään tämä osa käsivarren pituudesta: kyynärpää ei lukitu suoraksi
## Ranteen kohde vähintään tämä osa käsivarren pituudesta olkapäästä (pehmeästi, _pehmea_min): täysin koukistettuna ranne
## on n. 0,27:n päässä, ja lähempänä kyynärpään suunta ei määräydy (kyynärpää kääntyi ympäri, kun käsi kulki pään sivulta
## rinnalle olkapään edestä, 2026-12-24).
const KADEN_MIN := 0.36

var ch: Node3D
var paino := 1.0  # 0 = animaatio sellaisenaan, 1 = täysi tanssi (siirtymät muista järjestelmistä)
var _x := {}  # kanava -> [arvo, nopeus]
var _jalka0 := {}  # lr -> nilkka (foot-luu) perusasennossa hahmon avaruudessa
var _pallo := {}  # lr -> päkiä (ball-luu) lepoasennossa, korkeus lattialla
var _kasi_l := {}  # lr -> olkavarsi + kyynärvarsi
var _paa_olka := {}  # lr -> pään luu olkanivelestä lepoasennossa (R, U, F)
var _kammen := {}  # lr -> [kämmenen keskipisteen etäisyys ranteesta, vara pinnasta (suurin säde), pituus] (Lapimenot-kappale)
var _yaw_kaanto := 0.0  # viimeksi asetettu kaanto (hahmon solmun kierto on pohja + tämä)
var _kohde := {}  # lr -> [ranteen kohde, kyynärpään napa] hahmon avaruudessa (viimeksi laskettu)
var _dt := 1.0 / 60.0
var _lantio_d := Vector3.ZERO  # lantion siirron muutos tällä ruudulla (luut ovat vielä edellisen ruudun asennossa)
## Hahmon solmun kierto ilman kaantoa (rad); NAN = otetaan solmusta (pohja säilyy, vaikka joku muu kääntää hahmoa).
var pohja_kierto := NAN
## Jousien ohi lisättävät kierrot (luu -> Quaternion hahmon avaruudessa, esim. tupsujen 3 Hz:n shimmy rinnassa ja
## solisluissa): kerrotaan tanssin kierron päälle joka ruutu, eivätkä ne pehmene jousissa.
var lisa := {}
## Jalka maasta (kaarmetanssi.gd tankokävely): lr -> [päkiä hahmon avaruudessa, jalkaterän lisäkierto pystyakselin ympäri
## (rad, + vasemmalle), kantapään nosto (rad), paino 0..1]. Ohittaa tanssin seisonnan painolla, ilman jousia: kävelyn
## askel on laskettu maailmassa, ja jousen viive liu'uttaisi tukijalkaa.
var jalka_maa := {}
var _kaytossa := false


func setup(c: Node3D) -> void:
	ch = c
	var sk: Skeleton3D = ch.skeleton
	var m: Transform3D = ch.model.transform * sk.transform
	for lr: String in ["_l", "_r"]:
		var lonkka: Vector3 = m * sk.get_bone_global_rest(sk.find_bone("thigh" + lr)).origin
		var nilkka: Vector3 = m * sk.get_bone_global_rest(sk.find_bone("foot" + lr)).origin
		var ib := sk.find_bone("ball" + lr)
		var pallo: Vector3 = m * sk.get_bone_global_rest(ib).origin if ib >= 0 else nilkka + F * 0.12 - U * 0.05
		var korkeus: float = Pose.FOOT_H + float(ch.get("shoe_sole") if ch.get("shoe_sole") != null else 0.0)
		# Perusasento: jalkaterät lonkkien linjassa hieman leveämmin, nilkka lattiasta kengän pohjan verran.
		var j := Vector3(lonkka.x * 1.35, korkeus, nilkka.z)
		_jalka0[lr] = j
		_pallo[lr] = j + (pallo - nilkka)
		var ol: Vector3 = m * sk.get_bone_global_rest(sk.find_bone("upperarm" + lr)).origin
		var ky: Vector3 = m * sk.get_bone_global_rest(sk.find_bone("lowerarm" + lr)).origin
		var ra: Vector3 = m * sk.get_bone_global_rest(sk.find_bone("hand" + lr)).origin
		_kasi_l[lr] = ol.distance_to(ky) + ky.distance_to(ra)
		var hd: Vector3 = m * sk.get_bone_global_rest(sk.find_bone("Head")).origin - ol
		_paa_olka[lr] = Vector3(hd.dot(R), hd.dot(U), hd.dot(F))
		_kammen[lr] = [0.05, 0.02, 0.12]
		var ps := Lapimenot.parts(ch)
		if ps.has("hand" + lr):
			var pt: Dictionary = ps["hand" + lr]
			# Kämmenen varana kappaleen suurin säde (n. 50 mm, ranteen kohdan puolileveys), ei puolipaksuutta (17 mm):
			# Lapimenot-malli on ihoa suurempi (suurin säde sektoreittain), joten tällä kämmen on kuvissa pinnalla.
			# Puolipaksuudella kämmen osui malliin ja korjaukset nykivät (kabinetti 1175 m/s², 73 nykäystä; kuvissa
			# ero alle 1 cm, 2026-12-24).
			var r: PackedFloat32Array = pt.r
			var rmax := 0.0
			for x in r:
				rmax = maxf(rmax, x)
			_kammen[lr] = [(pt.c as Vector3).length(), rmax, float(pt.t1) - float(pt.t0)]


## Nilkan perusasento (hahmon avaruus).
func jalka0(lr: String) -> Vector3:
	return _jalka0[lr]


func kasivarsi(lr: String) -> float:
	return _kasi_l[lr]


## Pään luu olkanivelestä (R, U, F) lepoasennossa: käden kohteet pään ympärillä (kädet hiuksissa, pään yllä).
func paasta(lr: String) -> Vector3:
	return _paa_olka[lr]


## Luun paikka hahmon avaruudessa (edellisen ruudun asento).
func luu(nimi: String) -> Vector3:
	return ch.bone_position(nimi)


## Kyynärvarren suunta (kyynärpäästä ranteeseen) hahmon avaruudessa, edellisen ruudun asento.
func kyynarvarsi(lr: String) -> Vector3:
	return (luu("hand" + lr) - luu("lowerarm" + lr)).normalized()


## Suunta hahmon avaruudesta käsien kanavien kehykseen (R, U, F rintakehän mukana): kanavan arvo, joka antaa suunnan v.
func kanavaan(v: Vector3) -> Vector3:
	var w := rinta().inverse() * v
	return Vector3(w.dot(R), w.dot(U), w.dot(F))


## Rintakehän kierto hahmon avaruudessa (käsien suhteelliset kanavat ovat tässä kehyksessä).
func rinta() -> Basis:
	return ch.bone_delta("spine_03").orthonormalized()


## Ranteen kohde, jolla kämmen lepää kehon pinnalla. Pinta on läpimenotarkistuksen malli (Lapimenot: vartalo ja reidet
## käden esteinä), ei arvio: kämmenen keskikohta lähtee pisteestä p (kehon sisältä tai pinnalta) suuntaan n ja pysähtyy,
## kun kämmenen akselin pisteet (ranteesta sormenpäihin) ovat kaikkien esteiden ulkopuolella kämmenen paksuuden ja
## KAMMEN_VARAn verran. Ranne siitä sormien suuntaa vastaan. p, n ja sormet hahmon avaruudessa.
func kammen_pinnalle(lr: String, p: Vector3, n: Vector3, sormet: Vector3) -> Vector3:
	var nn := n.normalized()
	var f := sormet - nn * sormet.dot(nn)
	f = f.normalized() if f.length() > 0.001 else -U
	var k: Array = _kammen[lr]
	var ps := Lapimenot.parts(ch)
	var sk: Skeleton3D = ch.skeleton
	if ps.is_empty() or sk == null:
		return p + nn * 0.03 - f * float(k[0])
	var m: Transform3D = ch.model.transform * sk.transform
	var mi := m.affine_inverse()
	var esteet := Lapimenot._obstacles(sk, ps, true, lr)
	var vara: float = float(k[1]) + KAMMEN_VARA
	var d := 0.0
	for s: float in [-0.5, -0.25, 0.0, 0.25, 0.5]:  # kämmenen akselin pisteet keskikohdasta (osuus pituudesta)
		var x0 := p + f * float(k[2]) * s
		# Karkea haku ulospäin 1 cm:n askelin, sitten viimeisen sisäpisteen jälkeen 2 mm:n tarkkuudella.
		var sis := -1.0
		var t := 0.0
		while t <= 0.3:
			if _sisalla(esteet, mi * (x0 + nn * t), vara):
				sis = t
			t += 0.01
		if sis < 0.0:
			continue
		t = sis
		while t <= sis + 0.012 and _sisalla(esteet, mi * (x0 + nn * t), vara):
			t += 0.002
		d = maxf(d, t)
	return p + nn * d - f * float(k[0])


## Käsi ulos vartalosta (_kasi): käden kappale (Lapimenot, edellisen ruudun asennossa eli todellinen sormien ja kämmenen
## suunta) siirretään ranteen uuteen kohteeseen, ja jos se menee vartaloon tai jalkoihin, ranne siirtyy esteiden
## työntöjen (Lapimenot._pen) suuntaan, kunnes käsi on pinnalla pienellä varalla. Sama mitta kuin läpimenokorjauksessa:
## korjaukselle ei jää työtä, eikä käsi nyi. Ulkona oleva käsi ei liiku. ranne hahmon avaruudessa.
func kammen_ulos(lr: String, ranne: Vector3) -> Vector3:
	var ps := Lapimenot.parts(ch)
	var sk: Skeleton3D = ch.skeleton
	if ps.is_empty() or sk == null or not ps.has("hand" + lr):
		return ranne
	var m: Transform3D = ch.model.transform * sk.transform
	var mi := m.affine_inverse()
	var esteet := Lapimenot._obstacles(sk, ps, true, lr)
	var L := Lapimenot._body(sk, ps, "hand" + lr)
	var nyt: Vector3 = sk.get_bone_global_pose(sk.find_bone("hand" + lr)).origin
	var siirto: Vector3 = mi * ranne - nyt
	var alku := siirto
	for _kierros in 3:
		var L2 := L.duplicate()
		L2.p0 = (L.p0 as Vector3) + siirto
		L2.p1 = (L.p1 as Vector3) + siirto
		var tyonto := Vector3.ZERO
		for O: Dictionary in esteet:
			var r := Lapimenot._pen(L2, O, 0.0, O.nm == "pelvis")
			if float(r[0]) > Lapimenot.TOL * 0.5:
				tyonto += r[1] as Vector3
		if tyonto.length() < 0.0005:
			break
		siirto += tyonto + tyonto.normalized() * Lapimenot.TOL
	if siirto == alku:
		return ranne
	return m * (nyt + siirto)


## Onko piste x (luurangon avaruus) jonkin esteen (Lapimenot._body) sisällä, kun esteitä paisutetaan varan verran.
static func _sisalla(esteet: Array, x: Vector3, vara: float) -> bool:
	for O: Dictionary in esteet:
		var q := Geometry3D.get_closest_point_to_segment(x, O.p0, O.p1)
		var dv := x - q
		var dist := dv.length()
		if dist > float(O.rmax) + vara:
			continue
		if dist < 0.0001:
			return true
		if dist < Lapimenot._este_sade(O, q, dv / dist) + vara:
			return true
	return false


## Asento hahmoon: kanavat jousien läpi ja hahmon ohituksiin ja IK:hon. delta = ruudun aika.
func aseta(a: Dictionary, delta: float) -> void:
	if ch == null or ch.skeleton == null:
		return
	if not _kaytossa:
		_kaytossa = true
		_jarjesta_ohitukset()
	var w := clampf(paino, 0.0, 1.0)
	_dt = delta
	var v := func(k: String, oletus: Variant) -> Variant:
		var x: Variant = a.get(k, oletus)
		if w < 1.0:
			x = oletus + (x - oletus) * w
		return _jousi(k, x, delta)
	var jalat_pois: float = a.get("jalat_pois", 0.0)
	var lantio: Vector3 = v.call("lantio", Vector3.ZERO)
	var siirto := _rfu(lantio) * (1.0 - jalat_pois)
	_lantio_d = siirto - ch.lantio_siirto
	ch.lantio_siirto = siirto
	var q_pel := _q(v.call("lantio_k", Vector3.ZERO))
	var q_rinta := _q(v.call("ylakeho", Vector3.ZERO))
	var q_paa := _q(v.call("paa", Vector3.ZERO))
	_ohitus("pelvis", q_pel)
	var d := q_rinta * q_pel.inverse()  # selkärangan osuus: rintakehä hahmon kehyksessä = selkä * lantio
	for i in 3:
		var qi := Quaternion.IDENTITY.slerp(d, SELKA_W[i]) * _q(v.call("s%d" % (i + 1), Vector3.ZERO))
		_ohitus(SELKA[i], qi)
	var e := q_paa * q_rinta.inverse()
	_ohitus("neck_01", Quaternion.IDENTITY.slerp(e, 0.45))
	_ohitus("Head", Quaternion.IDENTITY.slerp(e, 0.55))
	for lr: String in ["_l", "_r"]:
		var o: Vector2 = v.call("olka" + lr, Vector2.ZERO)
		var sx := -1.0 if lr == "_l" else 1.0
		# Nosto: oikea solisluu kiertyy F:n ympäri negatiiviseen, vasen positiiviseen; eteen: oikea U:n ympäri +.
		_ohitus("clavicle" + lr, Quaternion(U, o.y * sx) * Quaternion(F, -o.x * sx))
	# Koko hahmon kierto (kaanto): solmun pohja säilyy, vaikka joku muu kääntäisi hahmoa.
	var kaanto: float = v.call("kaanto", 0.0)
	var pohja: float = ch.rotation.y - _yaw_kaanto if is_nan(pohja_kierto) else pohja_kierto
	_yaw_kaanto = -kaanto  # oikealle = myötäpäivään ylhäältä = negatiivinen kierto Y:n ympäri
	ch.rotation.y = pohja + _yaw_kaanto
	if jalat_pois < 1.0:
		for lr: String in ["_l", "_r"]:
			_jalka(lr, v, w)
	else:
		ch.clear_ik_chain("leg_l")
		ch.clear_ik_chain("leg_r")
	for lr: String in ["_l", "_r"]:
		var k := "kl" if lr == "_l" else "kr"
		_kasi(lr, k, a, v, w, float(a.get(k + "_pois", 0.0)) < 1.0)


## Jalan lepopaikka hahmon avaruudessa: [nilkka, päkiä] (seisonnan jalkaterä, tankokävelyn askeleet).
func jalka_lepo(lr: String) -> Array:
	return [_jalka0[lr], _pallo[lr]]


## Käden tanssikohde [ranne, kyynärpään napa, kämmenen asento, asennon paino, sormien avoimuus] hahmon avaruudessa (myös
## kun toinen järjestelmä ohjaa kättä: sen lähtö- ja paluupiste). Ennen ensimmäistä ruutua vain [ranne, napa].
func kohde(lr: String) -> Array:
	if _kohde.has(lr):
		return _kohde[lr]
	var sx := -1.0 if lr == "_l" else 1.0
	var olka := luu("upperarm" + lr)
	return [olka + Vector3(0.12 * sx, -0.5, -0.08), olka + Vector3(0.6 * sx, -0.4, 0.3)]


## Keho irti: ohitukset, IK ja lantion siirto pois.
func vapauta() -> void:
	if ch == null:
		return
	ch.lantio_siirto = Vector3.ZERO
	for b: String in ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head", "clavicle_l", "clavicle_r"]:
		ch.set_override(b, U, 0.0)
	ch.clear_ik()
	ch.rotation.y -= _yaw_kaanto
	_yaw_kaanto = 0.0
	_x.clear()
	_kohde.clear()
	lisa.clear()
	jalka_maa.clear()
	_kaytossa = false


## Jouset nollaan: seuraava aseta() alkaa suoraan kohteesta (esim. hyppy esityksen alkuun).
func nollaa() -> void:
	_x.clear()


# --- Sisäiset -----------------------------------------------------------------------------------

## Ohitukset hierarkian järjestykseen (character.gd käy ohitukset lisäysjärjestyksessä: vanhempi ensin).
func _jarjesta_ohitukset() -> void:
	var vanhat: Dictionary = ch._overrides.duplicate()
	ch._overrides.clear()
	for b: String in ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head", "clavicle_l", "clavicle_r"]:
		ch._overrides[b] = vanhat.get(b, [U, 0.0])
	for b: String in vanhat:
		if not ch._overrides.has(b):
			ch._overrides[b] = vanhat[b]


func _ohitus(luu_nimi: String, q0: Quaternion) -> void:
	var q: Quaternion = (lisa[luu_nimi] as Quaternion) * q0 if lisa.has(luu_nimi) else q0
	var kulma := q.get_angle()
	if kulma < 0.0005:
		ch.set_override(luu_nimi, U, 0.0)
	else:
		ch.set_override(luu_nimi, q.get_axis().normalized(), kulma)


## Asentovektori (eteen, oikealle, kierto oikealle) kvaternioksi hahmon avaruudessa.
## Vektorin pituus pehmeästi enintään raja: 80 %:iin asti ennallaan, siitä tanh-käyrällä kohti rajaa (limit_length
## pysäyttäisi liikkeen yhdessä ruudussa, kun kohde ylittää ulottuman: ranteeseen nykäys).
static func _pehmea_raja(v: Vector3, raja: float) -> Vector3:
	var l := v.length()
	var alku := raja * 0.8
	if l <= alku or l < 0.0001:
		return v
	var y := alku + (raja - alku) * tanh((l - alku) / (raja - alku))
	return v * (y / l)


## Pehmeä vähimmäispituus: v pidennetään vähintään rajaan; rajan +-30 % sisällä sulavasti (pehmeä maksimi, neliöllinen
## polvi), muualla ennallaan. Lähes nollapituinen v osoittaa suuntaan oletus.
static func _pehmea_min(v: Vector3, raja: float, oletus: Vector3) -> Vector3:
	var l := v.length()
	if raja <= 0.0 or l >= raja * 1.3:
		return v
	var x := l / raja
	var h := maxf(0.3 - absf(x - 1.0), 0.0)
	var y := (maxf(x, 1.0) + h * h / 1.2) * raja
	var suunta := v / l if l > 0.001 else oletus.normalized()
	return suunta * y


static func _q(a: Vector3) -> Quaternion:
	return Quaternion(U, -a.z) * Quaternion(F, a.y) * Quaternion(R, -a.x)


## (oikealle, ylös, eteen) hahmon avaruuteen.
static func _rfu(p: Vector3) -> Vector3:
	return R * p.x + U * p.y + F * p.z


## Kriittisesti vaimennettu jousi (puoliintumisaika PUOLI[k]); toimii float-, Vector2- ja Vector3-arvoille.
func _jousi(k: String, tavoite: Variant, dt: float) -> Variant:
	if not _x.has(k):
		_x[k] = [tavoite, tavoite * 0.0]
		return tavoite
	var s: Array = _x[k]
	var hl: float = PUOLI.get(k, 0.08)
	var y := 1.3863 / maxf(hl, 0.001)
	var j0: Variant = s[0] - tavoite
	var j1: Variant = s[1] + j0 * y
	var eydt := exp(-y * dt)
	s[0] = (j0 + j1 * dt) * eydt + tavoite
	s[1] = (s[1] - j1 * y * dt) * eydt
	return s[0]


func _jalka(lr: String, v: Callable, _w: float) -> void:
	var k := "jl" if lr == "_l" else "jr"
	var sx := -1.0 if lr == "_l" else 1.0
	var siirto: Vector3 = v.call(k, Vector3.ZERO)
	var kanta: float = v.call(k + "_kanta", 0.0)
	var kierto: float = v.call(k + "_kierto", 0.12)
	var polvi: Vector3 = v.call("p" + lr.substr(1), Vector3(0.18 * sx, 0.0, 1.0))
	var j0: Vector3 = _jalka0[lr]
	var p0: Vector3 = _pallo[lr]
	# Varpaat ulospäin: jalkaterä kiertyy nilkan ympäri (oikea jalka myötäpäivään ylhäältä).
	var yaw := Basis(U, -kierto * sx)
	var nosto := _rfu(siirto)
	var pallo := j0 + yaw * (p0 - j0) + nosto
	var lat := yaw * R
	var kanta_b := Basis(lat, -kanta)  # kantapää ylös, varpaat alas
	var nilkka := pallo + kanta_b * (j0 + nosto - pallo)
	var lonkka := luu("thigh" + lr)
	var polvi_s := _rfu(polvi).normalized()
	var asento := kanta_b * yaw * Contact.foot_basis(ch, lr, true)
	if jalka_maa.has(lr):
		var jm: Array = jalka_maa[lr]
		var mw := clampf(float(jm[3]), 0.0, 1.0)
		var kierto_m := Basis(U, float(jm[1]))
		var yaw_m := kierto_m * yaw
		var kanta_m := Basis(yaw_m * R, -float(jm[2]))
		var nilkka_m: Vector3 = (jm[0] as Vector3) + kanta_m * (yaw_m * (j0 - p0))
		nilkka = nilkka.lerp(nilkka_m, mw)
		polvi_s = polvi_s.slerp(kierto_m * polvi_s, mw)
		var q_m := (kanta_m * yaw_m * Contact.foot_basis(ch, lr, true)).get_rotation_quaternion()
		asento = Basis(asento.get_rotation_quaternion().slerp(q_m, mw))
	var napa := (lonkka + nilkka) * 0.5 + polvi_s * 0.5
	ch.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, nilkka, napa)
	ch.ik_sarana["leg" + lr] = true
	ch.set_ik_orient("leg" + lr, asento, 1.0)


func _kasi(lr: String, k: String, a: Dictionary, v: Callable, _w: float, kayta: bool) -> void:
	var sx := -1.0 if lr == "_l" else 1.0
	var c: Basis = ch.bone_delta("spine_03").orthonormalized()
	var olka := luu("upperarm" + lr)
	var lepo := Vector3(0.12 * sx, -0.5, 0.08)
	var rel: Vector3 = v.call(k, lepo)
	var p := olka + c * _pehmea_raja(_rfu(rel), _kasi_l[lr] * KADEN_ULOTTUMA)
	var abs_w: float = v.call(k + "_abs", 0.0)
	if not a.has(k + "_p") and _x.has(k + "_p") and abs_w < 0.001:
		_x.erase(k + "_p")  # käsi irti kiintopisteestä
	if a.has(k + "_p") or _x.has(k + "_p"):
		# Liike ei enää anna kiintopistettä: se pysyy viimeisessä paikassaan, kunnes paino on hiipunut (ei jahtaa
		# kättä, jolloin kaari vääntyisi jousen viiveestä).
		# Kiintopiste lantion kehyksessä: jousi ottaa vain kohteen oman liikkeen, ja lantion heilunta tulee viiveettä
		# (kämmen lanteella ei uppoa lantioon, kun lantio heiluu käden suuntaan). Luut ovat edellisen ruudun asennossa,
		# kuten liikkeen antama kohde; tämän ruudun lantion siirto lisätään.
		var lk: Basis = ch.bone_delta("pelvis").orthonormalized()
		var lp := luu("pelvis")
		var tav: Vector3 = lk.inverse() * ((a[k + "_p"] as Vector3) - lp) if a.has(k + "_p") else (_x[k + "_p"] as Array)[0]
		var ap: Vector3 = lp + _lantio_d + lk * (_jousi(k + "_p", tav, _dt) as Vector3)
		# Kaarena olkapään ympäri (suunta pallon pintaa pitkin): käsi ei kulje olkapään läheltä (kyynärpää ei tuplaannu).
		var r1 := p - olka
		var r2 := ap - olka
		var wa := clampf(abs_w, 0.0, 1.0)
		if r1.length() > 0.01 and r2.length() > 0.01:
			p = olka + r1.normalized().slerp(r2.normalized(), wa) * lerpf(r1.length(), r2.length(), wa)
		else:
			p = p.lerp(ap, wa)
	p = olka + _pehmea_min(p - olka, _kasi_l[lr] * KADEN_MIN, c * F)
	# Kämmenen asento ja sormien avoimuus lasketaan aina (jouset ajan tasalla, kun käsi palaa toisesta järjestelmästä).
	var ow: float = clampf(v.call(k + "_ow", 0.0), 0.0, 1.0)
	var sormet: Vector3 = v.call(k + "_sormet", Vector3(0, -1, 0.3))
	var kammen: Vector3 = v.call(k + "_kammen", Vector3(-sx, 0, 0))
	var auki: float = v.call(k + "_auki", 0.6)
	# Kämmen ei jää vartalon sisään: kahden pinta-asennon välissä (siirtymä, liukuminen pinnalta toiselle) suora väli
	# kulkee kuperan pinnan sisältä, ja riippuva käsi osuu heiluvaan reiteen. Läpimenokorjaus (Lapimenot) työntäisi kättä
	# ulos ruutu kerrallaan ja käsi nykisi (2026-12-24: kabinetin tanssissa 20-60 mm syvällä, 500 m/s²).
	p = kammen_ulos(lr, p)
	var kyyn: Vector3 = v.call(k + "_kyyn", Vector3(0.6 * sx, -0.3, -0.5))
	# Kyynärpään suunta kohtisuoraan olkapää-ranne-akselia vastaan. Kun pyydetty suunta on lähes akselin suuntainen
	# (käsi suoraan sivulla ja kyynärpää "ulos"), mutkan taso ei määräydy: kyynärpää jatkaa edellisen ruudun suuntaan.
	var ax := (p - olka).normalized()
	var kd := c * _rfu(kyyn).normalized()
	var kp := kd - ax * kd.dot(ax)
	var nyky := luu("lowerarm" + lr) - (olka + p) * 0.5
	nyky -= ax * nyky.dot(ax)
	var huono := smoothstep(0.5, 0.2, kp.length())
	if huono > 0.0 and nyky.length() > 0.01:
		kp = kp.normalized() * (1.0 - huono) + nyky.normalized() * huono
	var napa := (olka + p) * 0.5 + (kp.normalized() if kp.length() > 0.001 else kd) * 0.45
	var asento := Pose.palm_basis(ch, lr, c * _rfu(sormet), c * _rfu(kammen))
	_kohde[lr] = [p, napa, asento, ow, auki]
	if not kayta:
		ch.ik_sarana.erase("arm" + lr)  # käsi toisen järjestelmän ohjauksessa: sen oma IK sellaisenaan
		return
	ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, p, napa)
	ch.ik_sarana["arm" + lr] = true
	if ow > 0.01:
		ch.set_ik_orient("arm" + lr, asento, ow)
	ch.set_open_hand(lr, auki)
