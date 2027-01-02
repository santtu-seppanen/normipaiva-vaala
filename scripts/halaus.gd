extends RefCounted
## Kahden seisovan hahmon halaus ja suudelma (cutscene.gd: Helenan lupaus, linnan ilta ja kotiaamu). Molemmat vaatteet päällä.
## Kaikki lasketaan hahmojen omista pinnoista (Pose.limb_points): kumpikin nojaa toiseen, vartaloiden väli niin, etteivät ne mene
## sisäkkäin, päät toistensa ohi halauksessa ja nenät ohi suudelmassa. Jalat astuvat kaksi askelta ja pysyvät maassa. Kädet
## kiertävät toisen kyljen ohi selkään: paikka, sormien suunta ja kyynärpää haetaan niin, ettei käsivarsi mene vartalon läpi (_hae).
## Kutsu laske() kerran (esim. mustassa ruudussa), kun hahmot ovat olleet puussa muutaman ruudun, ja sitten
## aseta(lahella, halaus, suukko) joka ruutu (0..1). Kehys: hahmot saman vanhemman lapsia; a (Helena) ja b (sankari) kasvokkain,
## keski ja suunta a:sta b:hen annetaan. Mittaus: tools/testit/halaus_liike.tscn ja halaus_kuvat.tscn.

const Pose := preload("res://scripts/pose.gd")
const Nivelet := preload("res://scripts/nivelet.gd")

const KADET := ["arm", "hand", "thumb", "index", "middle", "ring", "pinky", "Head", "neck"]  # ei vartaloiden väliin
const ILMA := 0.006  # vartaloiden pienin rako
const NILKAT := Vector2(0.095, 0.05)  # jalkaterien paikka: sivulle ja hieman taakse, ettei seisonnan levitetty jalka osu toiseen
const ALKU := 0.95  # hahmojen väli ennen halausta
const KAMMEN := 0.03  # ranneluun väli toisen pinnasta
const PAA_OHI := Vector2(0.08, 0.19)  # halauksessa b siirtyy sivulle, kunnes päät mahtuvat vierekkäin (pienin, suurin)
const HUULET := 0.004  # huulten väli suudelmassa
const NOJA := {"a": 0.09, "b": 0.045}  # kumpikin nojaa halaukseen (rad nikamaa kohti); pidempi vähemmän
const KALLISTUS := 0.46  # suudelmassa päät kallistuvat ja leuat nousevat: nenät ohittavat toisensa (läpimeno 24 -> 5 mm)
const LEUKA := 0.24
const PAA_VARA := 0.025  # halauksessa päiden väliin: hengitys ja huojunta heiluttavat päitä
const ASKEL := [[0.04, 0.5], [0.46, 0.94]]  # jalkojen askeleet lähestymisen osuutena
const VAIHEET := [0.0, 1.0, 0.45, 0.72]  # suudelman osuudet, joihin kädet haetaan: halaus, suudelma ja niiden välissä väistö ja lähestyminen
const JARJESTYS := [0, 2, 3, 1]  # VAIHEET-indeksit liikkeen järjestyksessä
const NOSTO := 0.055  # askeleen korkeus

var a: Node3D
var b: Node3D
var keski := Vector3.ZERO
var suunta := Vector3.FORWARD  # a:sta b:hen
var vali := 0.4  # vartaloiden väli halauksessa (origosta origoon)
var vali_suukko := 0.4
var huulirako := INF  # viimeisin mitattu (testi)
var huojunta := 0.0  # halaavan parin yhteinen painonsiirto sivulle (m), jalat paikallaan
var puristus := 0.0  # halauksen tiukkuus hetkellisesti (0..1)
var _ohi := 0.1
var _kumarrus := 0.0  # pidempi kumartuu ja lyhyempi nostaa kasvonsa (0..1)
var _sivu := 0.0  # b:n siirto sivulle, jotta huulet ovat kohdakkain
var _nilkat := {}  # hahmo -> nilkan korkeus
var _jalat := {}  # hahmo -> {"_l": jalkaterän asento hahmon avaruudessa, ...}
var _lepo := {}  # hahmo -> {"_l": ranteen paikka kädet alhaalla, ...}
var _otteet := {}  # hahmo -> {"_l": [halaus, suukko]}; ote: ks. _ote
var _pinnat := {}  # hahmo -> [halaus, suukko] sädekartta selkärangan kehyksessä (käsien kohteet)
var _valmis := false  # otteita voi jo käyttää
var _seuraa := false  # laskettu: suudelma seuraa hengitystä


func _init(helena: Node3D, sankari: Node3D, k: Vector3, s: Vector3) -> void:
	a = helena
	b = sankari
	keski = k
	suunta = Vector3(s.x, 0, s.z).normalized()
	for c: Node3D in [a, b]:
		_nilkat[c] = float(c.bone_position("foot_l").y)
		_jalat[c] = {}
		for lr: String in ["_l", "_r"]:
			_jalat[c][lr] = _luun_asento(c, "foot" + lr)


static func _luun_asento(c: Node3D, luu: String) -> Basis:
	var sk: Skeleton3D = c.skeleton
	return ((c.model.transform * sk.transform).basis * sk.get_bone_global_pose(sk.find_bone(luu)).basis).orthonormalized()


## Vartalon ja jalkojen luut (ei kädet eikä pää): myös rinnat, jos hahmolla on niille omat luut.
static func vartalo(c: Node3D) -> Array:
	var sk: Skeleton3D = c.skeleton
	var out := []
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		if not KADET.any(func(k: String) -> bool: return n.contains(k)):
			out.append(n)
	return out


## Asento valmiiksi levossa olevista hahmoista: väli, päiden paikat ja käsien otteet.
func laske() -> void:
	_vartalot()
	for s in VAIHEET.size():
		for c: Node3D in [a, b]:
			for lr: String in ["_l", "_r"]:
				_hae(c, lr, s)
	_loppu()


## Sama usealle ruudulle jaettuna (mustan ruudun aikana): yksi käsi ruudussa, ettei peli nykäise.
func laske_viipaleina(puu: SceneTree) -> void:
	_vartalot()
	for s in VAIHEET.size():
		for c: Node3D in [a, b]:
			for lr: String in ["_l", "_r"]:
				await puu.process_frame
				if not is_instance_valid(a) or not is_instance_valid(b):
					return
				_hae(c, lr, s)
	_loppu()


func _loppu() -> void:
	aseta(0.0, 0.0, 0.0)
	_seuraa = true


func _vartalot() -> void:
	_valmis = false
	_seuraa = false
	aseta(0.0, 0.0, 0.0)
	_paivita()
	for c: Node3D in [a, b]:
		_lepo[c] = {"_l": c.bone_position("hand_l"), "_r": c.bone_position("hand_r")}
	# Vartalot nojaavat toisiinsa: väli pinnoista nojaavassa asennossa.
	vali = 0.45
	_ohi = PAA_OHI.x
	for i in 3:
		aseta(1.0, 0.0, 0.0)
		_paivita()
		vali = clampf(vali - _vartaloiden_rako() + ILMA, 0.2, 0.55)
	while _ohi < PAA_OHI.y:  # päät vierekkäin
		aseta(1.0, 0.0, 0.0)
		_paivita()
		if _paiden_lapi() < 0.002:
			break
		_ohi += 0.01
	_ohi += PAA_VARA
	vali_suukko = vali + 0.06
	for i in 30:  # huulet kohdakkain: korkeus kumarruksella, sivu ja rako vartaloiden paikalla
		aseta(1.0, 0.0, 1.0)
		_paivita()
		if _korjaa(0.8) < 0.002:
			break
	for s in VAIHEET.size():
		aseta(1.0, 0.0, VAIHEET[s])
		_paivita()
		for c: Node3D in [a, b]:
			if s == 0:
				_otteet[c] = {"_l": [null, null, null, null], "_r": [null, null, null, null]}
				_pinnat[c] = [null, null, null, null]
			_pinnat[c][s] = sadekartta(_rangassa(c))
	_valmis = true


func _paivita() -> void:
	a.refresh_pose()
	b.refresh_pose()


## Vartaloiden pienin rako suunnassa a:sta b:hen (negatiivinen = sisäkkäin), 3 cm:n ruudukko.
func _vartaloiden_rako() -> float:
	var sivu := suunta.cross(Vector3.UP)
	var ea := {}
	for q in Pose.limb_points(a, a, vartalo(a)):
		var p: Vector3 = a.transform * q
		var k := Vector2i(roundi(p.dot(sivu) / 0.03), roundi(p.y / 0.03))
		ea[k] = maxf(float(ea.get(k, -INF)), p.dot(suunta))
	var pienin := INF
	for q in Pose.limb_points(b, b, vartalo(b)):
		var p: Vector3 = b.transform * q
		var k := Vector2i(roundi(p.dot(sivu) / 0.03), roundi(p.y / 0.03))
		if ea.has(k):
			pienin = minf(pienin, p.dot(suunta) - float(ea[k]))
	return pienin if pienin < INF else 0.1


func _paiden_lapi() -> float:
	var ps := []
	for c: Node3D in [a, b]:
		ps.append(c.transform * Pose.limb_points(c, c, ["Head"], 1))
	return paiden_lapimeno(ps[0], ps[1], suunta)


## Suudelman korjaus mitatusta erosta (osuus 0..1 kerralla). Palauttaa virheen metreinä.
func _korjaa(osuus: float, lisa := 0.0) -> float:
	var e := ero()
	e.z -= lisa  # väli, joka suljetaan vasta lopuksi
	huulirako = e.z
	_kumarrus = clampf(_kumarrus + e.y * 5.0 * osuus, 0.0, 1.6)
	_sivu = clampf(_sivu - e.x * osuus, -0.14, 0.14)
	vali_suukko = clampf(vali_suukko - (e.z - HUULET) * osuus, vali - 0.02, vali + 0.25)
	return e.distance_to(Vector3(0, 0, HUULET))


## Huulten ero a -> b: x = sivulle, y = korkeus (b ylempänä +), z = rako.
func ero() -> Vector3:
	var d: Vector3 = b.transform * suu(b) - a.transform * suu(a)
	return Vector3(d.dot(suunta.cross(Vector3.UP)), d.y, d.dot(suunta))


## Suun paikka hahmon avaruudessa (pään luun kehyksessä levossa): huulet ovat keskilinjalla SUU_NENASTA nenänpään alapuolella. Korkeus
## haetaan nenästä, koska pään luun paikka vaihtelee malleittain.
const SUU_NENASTA := Vector2(0.06, 0.042)


func suu(c: Node3D) -> Vector3:
	var hd: Vector3 = c.bone_position("Head")
	var bd: Basis = c.bone_delta("Head")
	if not c.has_meta("halaus_suu"):
		var inv := bd.inverse()
		var nena := Vector3(0, 0, INF)
		var keskella := PackedVector3Array()
		for q0 in Pose.limb_points(c, c, ["Head"], 1):
			var q: Vector3 = inv * (q0 - hd)
			if absf(q.x) < 0.012:
				keskella.append(q)
				if q.y > -0.03 and q.y < 0.09 and q.z < nena.z:
					nena = q
		var z := INF
		for q in keskella:
			if q.y > nena.y - SUU_NENASTA.x and q.y < nena.y - SUU_NENASTA.y:
				z = minf(z, q.z)
		c.set_meta("halaus_suu", Vector3(0, nena.y - (SUU_NENASTA.x + SUU_NENASTA.y) / 2.0, z if z < INF else -0.105))
	return hd + bd * (c.get_meta("halaus_suu") as Vector3)


## lahella = väli ALKU -> halaus, halaus = kädet toisen ympärille, suukko = kasvot vastakkain (0 = päät vierekkäin halauksessa).
func aseta(lahella: float, halaus: float, suukko: float) -> void:
	var sivulle := suunta.cross(Vector3.UP)
	# Posket vaihtuvat kasvoihin: päät väistyvät, kallistuvat kohdakkain ja vasta sitten väli sulkeutuu. Muuten nenät menevät ristiin.
	var kohdalla := smoothstep(0.05, 0.62, suukko)
	var kaari := 0.06 * (smoothstep(0.0, VAIHEET[2], suukko) - smoothstep(VAIHEET[2], 1.0, suukko))  # samaan tahtiin käsien kanssa (_kasi)
	if suukko > 0.7 and _seuraa:  # hengitys liikuttaa päitä: pidetään huulet kohdakkain jo lähestyessä
		_korjaa(0.7, kaari)
	var d := lerpf(ALKU, lerpf(vali, vali_suukko, kohdalla) + kaari - 0.006 * puristus, lahella)
	a.position = keski - suunta * d / 2.0 + sivulle * huojunta
	b.position = keski + suunta * d / 2.0 + sivulle * (lerpf(-_ohi * lahella, _sivu, kohdalla) + huojunta)
	a.rotation.y = atan2(-suunta.x, -suunta.z)
	b.rotation.y = atan2(suunta.x, suunta.z)
	var sivu := lahella * (1.0 - kohdalla)  # halauksessa päät toistensa ohi
	var k := _kumarrus * kohdalla
	var n0 := smoothstep(0.35, 1.0, lahella) * lerpf(1.0, 0.45, kohdalla)
	var na: float = NOJA.a * n0
	var nb: float = NOJA.b * n0
	for c: Node3D in [a, b]:
		var t := na if c == a else nb + 0.1 * k
		c.set_override("spine_02", Vector3.RIGHT, -t)
		c.set_override("spine_03", Vector3.RIGHT, -t)
	# Halauksessa leuka toisen olalle ja pää kallistuu kevyesti poskea vasten, suudelmassa nenät ohi.
	var kall := -KALLISTUS * kohdalla + 0.1 * sivu
	_kierto(b, "neck_01", Vector3(0.7 * nb - 0.28 * k, 0.0, 0.4 * kall))
	_kierto(a, "neck_01", Vector3(0.9 * na + 0.14 * k, 0.0, 0.4 * kall))
	_kierto(b, "Head", Vector3(-0.18 * k + 0.6 * nb * sivu + LEUKA * kohdalla, 0.0, 0.6 * kall))
	_kierto(a, "Head", Vector3(0.2 * k + 0.9 * na * sivu + LEUKA * kohdalla, 0.0, 0.6 * kall))
	for c: Node3D in [a, b]:
		_jalkatyo(c, lahella)
	for c: Node3D in [a, b]:
		for lr: String in ["_l", "_r"]:
			_kasi(c, b if c == a else a, lr, halaus, suukko)


## Ohitus kiertovektorina (rad).
static func _kierto(c: Node3D, luu: String, r: Vector3) -> void:
	c.set_override(luu, r.normalized() if r.length() > 0.0001 else Vector3.RIGHT, r.length())


## Jalkaterät maassa vanhemman kehyksessä: kumpikin astuu vuorollaan alkupaikasta halauksen paikkaan ja seisoo muuten. Lantion korkeus
## tulee tukijaloista, joten harppaus laskee sitä kuten oikeasti.
func _jalkatyo(c: Node3D, lahella: float) -> void:
	var m := -1.0 if c == a else 1.0
	var p0 := keski + suunta * m * ALKU / 2.0
	var p1 := keski + suunta * m * vali / 2.0
	if c == b:
		p1 -= suunta.cross(Vector3.UP) * _ohi
	var bs := Basis(Vector3.UP, c.rotation.y)
	var nosto := 1.0
	var kohteet := {}
	for lr: String in ["_l", "_r"]:
		var sx := -1.0 if lr == "_l" else 1.0
		var j: Array = ASKEL[0 if (lr == "_l") == (c == a) else 1]
		var t := clampf((lahella - float(j[0])) / (float(j[1]) - float(j[0])), 0.0, 1.0)
		var q := p0.lerp(p1, smoothstep(0.0, 1.0, t)) + bs * Vector3(sx * NILKAT.x, 0, NILKAT.y)
		var ylos := NOSTO * sin(PI * t)
		kohteet[lr] = [q + Vector3(0, float(_nilkat[c]) + ylos, 0), t]
		var h: Vector3 = c.bone_position("thigh" + lr)
		var pit: float = h.distance_to(c.bone_position("calf" + lr)) + c.bone_position("calf" + lr).distance_to(c.bone_position("foot" + lr))
		var hw: Vector3 = Vector3(c.position.x, 0, c.position.z) + bs * Vector3(h.x, 0, h.z)
		var vaaka := Vector2(hw.x - q.x, hw.z - q.z).length()
		nosto = minf(nosto, sqrt(maxf(0.0, pow(pit * 0.992, 2.0) - vaaka * vaaka)) + float(_nilkat[c]) + ylos - h.y)
	c.position.y = keski.y + clampf(nosto, -0.12, 0.07)
	for lr: String in kohteet:
		var sx := -1.0 if lr == "_l" else 1.0
		var ketju := "leg" + lr
		c.set_ik(ketju, "thigh" + lr, "calf" + lr, "foot" + lr, bs.inverse() * ((kohteet[lr][0] as Vector3) - c.position), Vector3(sx * 0.1, 0.5, -1.0))
		var karki := 0.3 * sin(TAU * float(kohteet[lr][1]))  # irrotessa kanta ylös, laskiessa kanta edellä
		c.set_ik_orient(ketju, Basis(Vector3.RIGHT, -karki) * (_jalat[c][lr] as Basis), 1.0)


# --- Kädet --------------------------------------------------------------------------------------------------------------

## Selkärangan kehys hahmon avaruudessa: käden kohde seuraa, kun toinen kumartuu tai hengittää.
static func _ranka(c: Node3D) -> Transform3D:
	return Transform3D(c.bone_delta("spine_03"), c.bone_position("spine_03"))


static func _rangassa(c: Node3D) -> PackedVector3Array:
	return _ranka(c).affine_inverse() * Pose.limb_points(c, c, vartalo(c))


## Otteen piste ja normaali toisen pinnassa (rangan kehys): kulma kiertää vartaloa selän keskeltä (0) kohti oikeaa kylkeä (+).
static func _pinta(kartta: Dictionary, kulma: float, y: float) -> Array:
	var sade := func(w: float, h: float) -> Vector3:
		if kartta.is_empty():  # headless: ei paistettua verkkoa mitattavana, keskivertovartalo riittää
			return Vector3(sin(w) * 0.17, h, cos(w) * 0.12)
		var k := clampi(roundi(h / KORKEUS), -12, 9)
		while not kartta.has(k) and k != 0:
			k -= signi(k)
		var s: PackedFloat32Array = kartta[k][1]
		var f := (PI / 2.0 - w) / TAU * SEKTORIT  # +Z = selkä
		var i := floori(f)
		var r := lerpf(s[posmod(i, SEKTORIT)], s[posmod(i + 1, SEKTORIT)], f - i)
		return Vector3((kartta[k][0] as Vector2).x + sin(w) * r, h, (kartta[k][0] as Vector2).y + cos(w) * r)
	var p: Vector3 = sade.call(kulma, y)
	var u: Vector3 = sade.call(kulma + 0.3, y) - sade.call(kulma - 0.3, y)
	var v: Vector3 = sade.call(kulma, y + 0.05) - sade.call(kulma, y - 0.05)
	return [p, v.cross(u).normalized() * (1.0 if v.cross(u).dot(Vector3(sin(kulma), 0, cos(kulma))) > 0.0 else -1.0)]


## Käsi otteeseen o: [kulma, y, sormien kulma, kyynärpään kulma, lisärako]. w = 0 kädet alhaalla, 1 selässä. Ranne kulkee toisen kyljen ohi.
func _ote(c: Node3D, toinen: Node3D, lr: String, o: Array, kartta: Dictionary, w: float, kartta2: Variant = null, osuus2 := 0.0) -> void:
	var ketju := "arm" + lr
	var sx := -1.0 if lr == "_l" else 1.0
	var tf: Transform3D = c.transform.affine_inverse() * toinen.transform * _ranka(toinen)
	var olka: Vector3 = c.bone_position("upperarm" + lr)
	var ulottuma: float = 0.93 * (olka.distance_to(c.bone_position("lowerarm" + lr)) + c.bone_position("lowerarm" + lr).distance_to(c.bone_position("hand" + lr)))
	var sormet := Vector3.ZERO
	var n := Vector3.ZERO
	var ranne := Vector3.ZERO
	var lyhin := INF
	for i in 13:  # jos käsivarsi ei yletä, käsi liukuu selältä kylkeä ja omaa olkaa kohti: muuten se oikaisee kyljen läpi
		var kulma: float = o[0] - sx * 0.06 * i
		var pn := _pinta(kartta, kulma, o[1])
		if osuus2 > 0.0:  # halauksen pinnasta suudelman pintaan
			var p2 := _pinta(kartta2, kulma, o[1])
			pn = [(pn[0] as Vector3).lerp(p2[0], osuus2), (pn[1] as Vector3).lerp(p2[1], osuus2)]
		var nn: Vector3 = (tf.basis * (pn[1] as Vector3)).normalized()
		var ss := Vector3(-sx * cos(o[2]), sin(o[2]), 0)  # selän yli kohti toista kylkeä, kulma ylöspäin
		ss = (ss - nn * ss.dot(nn)).normalized()
		var r: Vector3 = tf * (pn[0] as Vector3) + nn * (KAMMEN + float(o[4])) - ss * 0.075
		var d: float = olka.distance_to(r)
		if d >= lyhin:
			break
		lyhin = d
		ranne = r
		n = nn
		sormet = ss
		if d <= ulottuma:
			break
	if w < 1.0:  # kaari: alhaalta sivulle toisen kyljen ohi ja vasta sitten selkään
		var alku: Vector3 = _lepo[c][lr]
		var keskiosa: Vector3 = tf.origin
		var ohi := Vector3(keskiosa.x + sx * 0.58, lerpf(alku.y, ranne.y, 0.75), lerpf(olka.z, keskiosa.z, 0.75))
		var q0 := alku.lerp(ohi, w)
		ranne = q0.lerp(ohi.lerp(ranne, w), w)
	var akseli := (ranne - olka).normalized()
	var ulos := (Vector3(sx, 0, 0) - akseli * akseli.x * sx).normalized()
	c.set_ik(ketju, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, ranne, olka + akseli * 0.25 + ulos.rotated(akseli, sx * float(o[3])) * 0.4)
	c.set_ik_orient(ketju, Pose.palm_basis(c, lr, sormet, -n), smoothstep(0.35, 0.95, w))
	c.set_ik_weight(ketju, smoothstep(0.0, 0.25, w))
	c.set_open_hand(lr, smoothstep(0.0, 0.6, w), true)


func _kasi(c: Node3D, toinen: Node3D, lr: String, w: float, suukko: float) -> void:
	if w <= 0.001 or not _valmis or _otteet[c][lr][0] == null:
		c.clear_ik_chain("arm" + lr)
		c.set_open_hand(lr, 0.0)
		return
	# Halaus -> väistö -> suudelma: otteet ja pinnat avainasentojen väliltä.
	var k := 0
	while k < JARJESTYS.size() - 2 and suukko > float(VAIHEET[JARJESTYS[k + 1]]):
		k += 1
	var i0: int = JARJESTYS[k]
	var i1: int = JARJESTYS[k + 1]
	var u := smoothstep(VAIHEET[i0], VAIHEET[i1], suukko)
	var ot: Array = _otteet[c][lr]
	if ot[i0] == null or ot[i1] == null:  # haku kesken
		i0 = 0
		i1 = 0
	var o := []
	for i in 5:
		o.append(lerpf(ot[i0][i], ot[i1][i], u))
	o[4] += 0.02 * smoothstep(0.0, 0.25, suukko) * (1.0 - smoothstep(0.8, 1.0, suukko))  # siirtymässä ote löystyy: käsi liukuu takin päällä
	# Toinen käsi hieman jäljessä: kaikki neljä eivät liiku yhtä aikaa.
	var viive := 0.0 if (lr == "_l") == (c == a) else 0.18
	var t := clampf((w - viive) / 0.82, 0.0, 1.0)
	_ote(c, toinen, lr, o, _pinnat[toinen][i0], t, _pinnat[toinen][i1], u)
	var m: Dictionary = c.get_meta("kosketus_luut", {})
	m["hand" + lr] = true
	c.set_meta("kosketus_luut", m)


## Otteiden haku: satunnainen haku tarkentuen (kiinteä siemen). s = VAIHEET-indeksi.
func _hae(c: Node3D, lr: String, s: int) -> void:
	var hiljaa: bool = Nivelet.hiljaa
	var kirjatut: Dictionary = Nivelet._logged.duplicate()
	Nivelet.hiljaa = true  # kokeillut asennot eivät kuulu NIVEL_LOKIin
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	aseta(1.0, 0.0, VAIHEET[s])
	var o: Node3D = b if c == a else a
	var puoli := -1.0 if lr == "_l" else 1.0  # käsi pysyy omalla puolellaan selkää
	for v: Array in [[a, "_l"], [a, "_r"], [b, "_l"], [b, "_r"]]:  # jo löydetyt otteet paikoilleen: käsivarret väistävät toisiaan
		if _otteet[v[0]][v[1]][s] != null:
			_ote(v[0], b if v[0] == a else a, v[1], _otteet[v[0]][v[1]][s], _pinnat[b if v[0] == a else a][s], 1.0)
	_paivita()
	# Lyhyemmän (a) kädet kainaloiden alta lapojen seudulle, pidemmän (b) käsivarret niiden päällä.
	var toive := [-puoli * 0.6, 0.02 if lr == "_l" else -0.08, (0.4 if lr == "_l" else 0.2) if c == a else 0.05, -0.3 if c == a else 0.0, 0.0]
	var paras: Array = (_otteet[c][lr][0] as Array).duplicate() if s > 0 else toive.duplicate()
	var hinta := _hinta(c, o, lr, paras, toive, s)
	for i in 90:
		var r := lerpf(0.5 if s == 1 else 1.0, 0.1, i / 89.0)  # suudelmassa läheltä halauksen otetta: käsi ei vaella välillä
		var q := [-puoli * clampf(-puoli * paras[0] + rng.randf_range(-0.6, 0.6) * r, -0.3, 1.35), clampf(paras[1] + rng.randf_range(-0.12, 0.12) * r, -0.24, 0.12),
			clampf(paras[2] + rng.randf_range(-0.6, 0.6) * r, -0.5, 1.1), clampf(paras[3] + rng.randf_range(-0.9, 0.9) * r, -1.5, 1.2), 0.0]
		var h := _hinta(c, o, lr, q, toive, s)
		if h < hinta:
			hinta = h
			paras = q
	for i in 4:  # lopuksi oikeasta pinnasta: käsi irti sen verran, mitä se jäi sisään
		_ote(c, o, lr, paras, _pinnat[o][s], 1.0)
		c.refresh_pose()
		var syvin := 0.0
		for p in _ranka(o).affine_inverse() * (o.transform.affine_inverse() * c.transform * Pose.limb_points(c, c, ["lowerarm" + lr, "hand" + lr])):
			syvin = maxf(syvin, -rako(_pinnat[o][s], p))
		if syvin < 0.008:
			break
		paras[4] = minf(paras[4] + syvin, 0.012 if s < 2 else 0.05)
	_otteet[c][lr][s] = paras
	Nivelet.hiljaa = hiljaa
	Nivelet._logged = kirjatut


## Otteen huonous: käsivarsi vartalon tai toisen käsivarren sisällä, kämmen irti pinnasta, vääntynyt ranne, kaukana toiveesta.
func _hinta(c: Node3D, o: Node3D, lr: String, ote: Array, toive: Array, s: int) -> float:
	_ote(c, o, lr, ote, _pinnat[o][s], 1.0)
	c.refresh_pose()
	var tf: Transform3D = _ranka(o).affine_inverse() * o.transform.affine_inverse() * c.transform
	var kartta: Dictionary = _pinnat[o][s]
	var olka: Vector3 = c.bone_position("upperarm" + lr)
	var kyyn: Vector3 = c.bone_position("lowerarm" + lr)
	var ranne: Vector3 = c.bone_position("hand" + lr)
	var rysty: Vector3 = c.bone_position("middle_01" + lr)
	var karki: Vector3 = c.bone_position("middle_03" + lr)
	var h := 0.0
	for i in 5:  # kyynärvarsi, sitten olkavarren alaosa
		h += _sisalla(kartta, tf * kyyn.lerp(ranne, i / 4.0), lerpf(0.052, 0.042, i / 4.0))
		h += 0.5 * _sisalla(kartta, tf * olka.lerp(kyyn, 0.4 + i * 0.15), 0.045)
	for p: Vector3 in [rysty, karki]:
		var r := rako(kartta, tf * p)
		h += absf(minf(r, 0.2) - 0.02) * (6.0 if s < 2 else 1.0)  # väistössä kämmen saa irrota hetkeksi
	# Toisen hahmon ja oma toinen käsivarsi: kapselit eivät sisäkkäin.
	var muut := []
	for l2: String in ["_l", "_r"]:
		muut.append([o, l2])
	muut.append([c, "_r" if lr == "_l" else "_l"])
	var mt: Transform3D = o.transform.affine_inverse() * c.transform
	for m: Array in muut:
		var mc: Node3D = m[0]
		if (_otteet[mc][m[1]] as Array)[s] == null:
			continue
		var t2: Transform3D = mt if mc == o else Transform3D.IDENTITY
		var j := [mc.bone_position("upperarm" + m[1]), mc.bone_position("lowerarm" + m[1]), mc.bone_position("hand" + m[1]), mc.bone_position("middle_03" + m[1])]
		for e: Array in [[olka, kyyn, 0.045], [kyyn, ranne, 0.037], [ranne, karki, 0.022]]:
			for i in 3:
				var v := Geometry3D.get_closest_points_between_segments(t2 * (e[0] as Vector3), t2 * (e[1] as Vector3), j[i], j[i + 1])
				h += maxf(0.0, float(e[2]) + [0.045, 0.037, 0.022][i] - v[0].distance_to(v[1])) * 12.0
	h += _nivelet(c, lr) * 2.5
	h += maxf(0.0, kyyn.y - olka.y + 0.02) * 4.0  # kyynärpää ei hartian yläpuolelle
	return h + absf(ote[0] - toive[0]) * 0.12 + absf(ote[1] - toive[1]) * 0.8 + absf(ote[2] - toive[2]) * 0.08


## Kuinka paljon pyydetty asento ylittää olkavarren, kyynärpään ja ranteen liikelaajuudet (rad yhteensä, scripts/nivelet.gd).
func _nivelet(c: Node3D, lr: String) -> float:
	var ranne: Vector3 = c.bone_position("hand" + lr)
	var tavoite: Array = c._ik["arm" + lr]
	var yli: float = ranne.distance_to(tavoite[3]) * 8.0  # rajoitin siirsi rannetta
	return yli + _luun_asento(c, "hand" + lr).get_rotation_quaternion().angle_to((tavoite[6] as Basis).orthonormalized().get_rotation_quaternion())


static func _sisalla(kartta: Dictionary, p: Vector3, sade: float) -> float:
	return maxf(0.0, sade - minf(rako(kartta, p), 1.0)) * 25.0


# --- Läpimenot ----------------------------------------------------------------------------------------------------------

const KORKEUS := 0.03  # sädekartan korkeusväli
const SEKTORIT := 24


## Vartalon poikkileikkaukset: korkeusväli -> [keskiakseli xz, suurin säde sektoreittain]. Riittää kertomaan, onko piste sisällä.
static func sadekartta(pts: PackedVector3Array) -> Dictionary:
	var rajat := {}
	for p in pts:
		var k := roundi(p.y / KORKEUS)
		var r: Rect2 = rajat.get(k, Rect2(p.x, p.z, 0, 0))
		rajat[k] = r.expand(Vector2(p.x, p.z))
	var out := {}
	for k: int in rajat:
		var s := PackedFloat32Array()
		s.resize(SEKTORIT)
		out[k] = [(rajat[k] as Rect2).get_center(), s]
	for p in pts:
		var rivi: Array = out[roundi(p.y / KORKEUS)]
		var d: Vector2 = Vector2(p.x, p.z) - (rivi[0] as Vector2)
		var i := posmod(roundi(d.angle() / TAU * SEKTORIT), SEKTORIT)
		var s: PackedFloat32Array = rivi[1]
		if d.length() > s[i]:
			s[i] = d.length()
			rivi[1] = s
	return out


## Pisteen etäisyys vartalon pinnasta (negatiivinen = sisällä, INF = vartalon ylä- tai alapuolella).
static func rako(kartta: Dictionary, p: Vector3) -> float:
	var k := roundi(p.y / KORKEUS)
	if not kartta.has(k):
		return INF
	var d: Vector2 = Vector2(p.x, p.z) - (kartta[k][0] as Vector2)
	var f := d.angle() / TAU * SEKTORIT
	var i := floori(f)
	var s: PackedFloat32Array = kartta[k][1]
	return d.length() - lerpf(s[posmod(i, SEKTORIT)], s[posmod(i + 1, SEKTORIT)], f - i)


## Päiden syvin sisäkkäisyys suunnassa s (a:sta b:hen) 1 cm:n ruuduissa; pisteet samassa kehyksessä.
static func paiden_lapimeno(pa: PackedVector3Array, pb: PackedVector3Array, s: Vector3) -> float:
	var sivu := s.cross(Vector3.UP)
	var ea := {}
	for p in pa:
		var k := Vector2i(roundi(p.dot(sivu) / 0.01), roundi(p.y / 0.01))
		ea[k] = maxf(float(ea.get(k, -INF)), p.dot(s))
	var syvin := 0.0
	for p in pb:
		var k := Vector2i(roundi(p.dot(sivu) / 0.01), roundi(p.y / 0.01))
		if ea.has(k):
			syvin = maxf(syvin, float(ea[k]) - p.dot(s))
	return syvin


## Liike kohtauksessa: arvot kulkevat tasaisesti tavoitteisiin (lahella_t, halaus_t, suukko_t) joka ruutu. Kädet nousevat vasta, kun toinen
## on lähellä, ja irrotessa ne avautuvat ennen askelta. Kohtauksen lapseksi; loppuu, kun solmu vapautuu.
class Ajo extends Node:
	var h: RefCounted
	var lahella_t := 0.0
	var halaus_t := 0.0
	var suukko_t := 0.0
	var lahella := 0.0
	var halaus := 0.0
	var suukko := 0.0
	var _aika := 0.0  # halauksessa oltu

	func _process(delta: float) -> void:
		if not is_instance_valid(h.a) or not is_instance_valid(h.b):
			queue_free()
			return
		if lahella_t > lahella or halaus <= 0.35 or halaus_t > 0.0:
			lahella = move_toward(lahella, lahella_t, delta / 1.5)
		if halaus_t < halaus or lahella > 0.55:
			halaus = move_toward(halaus, halaus_t, delta / 1.2)
		suukko = move_toward(suukko, suukko_t, delta / 1.1)
		# Halaavat huojuvat yhdessä painoa siirtäen, ja halaus tiukkenee kerran alussa.
		_aika = _aika + delta if halaus >= 1.0 else maxf(0.0, _aika - 3.0 * delta)
		var mukana := smoothstep(0.0, 1.5, _aika) * (1.0 - 0.7 * suukko)
		h.huojunta = 0.009 * sin(_aika * 1.5) * mukana
		h.puristus = smoothstep(0.0, 0.5, _aika) * (1.0 - smoothstep(0.9, 2.2, _aika))
		h.aseta(smoothstep(0.0, 1.0, lahella), smoothstep(0.0, 1.0, halaus), smoothstep(0.0, 1.0, suukko))

	func valmis() -> bool:
		return lahella == lahella_t and halaus == halaus_t and suukko == suukko_t
