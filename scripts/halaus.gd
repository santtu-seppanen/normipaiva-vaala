extends RefCounted
## Kahden seisovan hahmon halaus ja suudelma (cutscene.gd: Helenan lupaus, linnan ilta ja kotiaamu). Molemmat vaatteet päällä.
## Kaikki lasketaan hahmojen omista pinnoista (Pose.limb_points): vartaloiden väli niin, etteivät ne mene sisäkkäin, kämmenet
## toisen selän pintaan ja suudelmassa huulten väli pään ja niskan kallistuksella. Kutsu laske() kerran (esim. mustassa ruudussa),
## kun hahmot ovat olleet puussa muutaman ruudun, ja sitten aseta(lahella, halaus, suukko) joka ruutu (0..1).
## Kehys: hahmot saman vanhemman lapsia; a (Helena) ja b (sankari) kasvokkain, keski ja suunta a:sta b:hen annetaan.

const Pose := preload("res://scripts/pose.gd")

const KADET := ["arm", "hand", "thumb", "index", "middle", "ring", "pinky", "Head", "neck"]  # ei vartaloiden väliin
const ILMA := 0.022  # vartaloiden pienin rako
const NILKAT := Vector2(0.095, 0.05)  # jalkaterien paikka: sivulle ja hieman taakse, ettei seisonnan levitetty jalka osu toiseen
const ALKU := 0.95  # hahmojen väli ennen halausta
const KAMMEN := 0.038
const PAA_OHI := 0.1  # halauksessa b siirtyy sivulle, jotta päät ovat vierekkäin eivätkä sisäkkäin  # ranneluun väli toisen pinnasta
const HUULET := 0.004  # huulten väli suudelmassa

var a: Node3D
var b: Node3D
var keski := Vector3.ZERO
var suunta := Vector3.FORWARD  # a:sta b:hen
var vali := 0.4  # vartaloiden väli halauksessa (origosta origoon)
var vali_suukko := 0.4
var huulirako := INF  # viimeisin mitattu (testi)
var _kumarrus := 0.0  # pidempi kumartuu ja lyhyempi nostaa kasvonsa (0..1)
var _sivu := 0.0  # b:n siirto sivulle, jotta huulet ovat kohdakkain
var _nilkat := {}  # hahmo -> nilkan korkeus
var _kohteet := {}  # hahmo -> {"_l": [piste, normaali], "_r": ...} toisen hahmon avaruudessa


func _init(helena: Node3D, sankari: Node3D, k: Vector3, s: Vector3) -> void:
	a = helena
	b = sankari
	keski = k
	suunta = Vector3(s.x, 0, s.z).normalized()
	for c: Node3D in [a, b]:
		_nilkat[c] = float(c.bone_position("foot_l").y)


## Vartalon ja jalkojen luut (ei kädet eikä pää): myös rinnat, jos hahmolla on niille omat luut.
static func vartalo(c: Node3D) -> Array:
	var sk: Skeleton3D = c.skeleton
	var out := []
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		if not KADET.any(func(k: String) -> bool: return n.contains(k)):
			out.append(n)
	return out


## Vartaloiden väli ja käsien kohteet levossa olevista hahmoista.
func laske() -> void:
	aseta(0.0, 0.0, 0.0)
	a.refresh_pose()
	b.refresh_pose()
	var pa := Pose.limb_points(a, a, vartalo(a))
	var pb := Pose.limb_points(b, b, vartalo(b))
	# Ruudukko (x, y) 3 cm: kummankin etupinta (-Z). b on kasvokkain, joten sen x on peilikuva.
	var ea := _etupinta(pa, 1.0)
	var eb := _etupinta(pb, -1.0)
	vali = 0.2
	for k: Vector2i in ea:
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				var q := k + Vector2i(dx, dy)
				if eb.has(q):
					vali = maxf(vali, float(ea[k]) + float(eb[q]) + ILMA)
	# Helenan kädet sankarin lapojen kohdalla, sankarin kädet Helenan vyötäröllä ja lavan alla.
	# Halauksessa [0] sankari on PAA_OHI sivulla, joten Helenan kädet ovat hänen selässään samalle puolelle siirrettyinä.
	_kohteet[a] = {"_l": [_luussa(b, _selka(pb, Vector2(0.0, 1.4))), _luussa(b, _selka(pb, Vector2(0.08, 1.4)))],
		"_r": [_luussa(b, _selka(pb, Vector2(-0.13, 1.32))), _luussa(b, _selka(pb, Vector2(-0.08, 1.32)))]}
	_kohteet[b] = {"_l": [_luussa(a, _selka(pa, Vector2(0.0, 1.24))), _luussa(a, _selka(pa, Vector2(0.06, 1.24)))],
		"_r": [_luussa(a, _selka(pa, Vector2(-0.1, 1.1))), _luussa(a, _selka(pa, Vector2(-0.05, 1.1)))]}
	vali_suukko = vali
	for i in 24:  # huulet kohdakkain: korkeus kumarruksella, sivu ja rako vartaloiden paikalla
		aseta(1.0, 1.0, 1.0)
		a.refresh_pose()
		b.refresh_pose()
		if _korjaa(1.0) < 0.003:
			break
	aseta(0.0, 0.0, 0.0)


## Suudelman korjaus mitatusta erosta (osuus 0..1 kerralla). Palauttaa virheen metreinä.
func _korjaa(osuus: float) -> float:
	var e := ero()
	huulirako = e.z
	_kumarrus = clampf(_kumarrus + e.y * 3.0 * osuus, 0.0, 1.3)
	_sivu = clampf(_sivu - e.x * osuus, -0.14, 0.14)
	vali_suukko = clampf(vali_suukko - (e.z - HUULET) * osuus, vali, vali + 0.25)
	return e.distance_to(Vector3(0, 0, HUULET))


## Pinnan piste ja normaali selkärangan luun kehykseen: käsi seuraa, kun toinen kumartuu tai hengittää.
static func _luussa(c: Node3D, pn: Array) -> Array:
	var inv: Basis = c.bone_delta("spine_03").inverse()
	return [inv * ((pn[0] as Vector3) - c.bone_position("spine_03")), inv * (pn[1] as Vector3)]


## Huulten ero a -> b: x = sivulle, y = korkeus (b ylempänä +), z = rako.
func ero() -> Vector3:
	var d: Vector3 = b.transform * suu(b) - a.transform * suu(a)
	return Vector3(d.dot(suunta.cross(Vector3.UP)), d.y, d.dot(suunta))


static func _etupinta(pts: PackedVector3Array, sx: float) -> Dictionary:
	var out := {}
	for p in pts:
		var k := Vector2i(roundi(p.x * sx / 0.03), roundi(p.y / 0.03))
		out[k] = maxf(float(out.get(k, -INF)), -p.z)
	return out


## Selän pinnan piste ja normaali (hahmon avaruus, +Z = selkä) kohdassa (x, y).
static func _selka(pts: PackedVector3Array, xy: Vector2) -> Array:
	var z := func(q: Vector2) -> float:
		var m := -INF
		for p in pts:
			if Vector2(p.x, p.y).distance_to(q) < 0.03:
				m = maxf(m, p.z)
		return m if m > -INF else 0.1
	var k := 0.05
	var n := Vector3(float(z.call(xy - Vector2(k, 0))) - float(z.call(xy + Vector2(k, 0))),
		float(z.call(xy - Vector2(0, k))) - float(z.call(xy + Vector2(0, k))), 2.0 * k).normalized()
	return [Vector3(xy.x, xy.y, z.call(xy)), n]


## Suun paikka hahmon avaruudessa: kasvojen uloin piste suun korkeudella keskilinjalla (pään luun kehyksessä levossa).
func suu(c: Node3D) -> Vector3:
	var hd: Vector3 = c.bone_position("Head")
	var bd: Basis = c.bone_delta("Head")
	if not c.has_meta("halaus_suu"):
		var inv := bd.inverse()
		var paras := Vector3(0, 0.045, -0.11)
		var z := INF
		for q0 in Pose.limb_points(c, c, ["Head"], 1):
			var q: Vector3 = inv * (q0 - hd)
			if absf(q.x) < 0.012 and q.y > 0.03 and q.y < 0.056 and q.z < z:
				z = q.z
				paras = q
		c.set_meta("halaus_suu", Vector3(0, paras.y, paras.z))
	return hd + bd * (c.get_meta("halaus_suu") as Vector3)


## lahella = väli ALKU -> halaus, halaus = käsien paino, suukko = kasvot vastakkain (0 = päät vierekkäin halauksessa).
func aseta(lahella: float, halaus: float, suukko: float) -> void:
	if suukko > 0.6 and not _kohteet.is_empty():  # hengitys liikuttaa päitä: pidetään huulet kohdakkain
		_korjaa(0.35)
	var d := lerpf(ALKU, lerpf(vali, vali_suukko, suukko), lahella)
	a.position = keski - suunta * d / 2.0
	b.position = keski + suunta * d / 2.0 + suunta.cross(Vector3.UP) * lerpf(-PAA_OHI * lahella, _sivu, suukko)
	a.rotation.y = atan2(-suunta.x, -suunta.z)
	b.rotation.y = atan2(suunta.x, suunta.z)
	var sivu := lahella * (1.0 - suukko)  # halauksessa päät toistensa ohi
	var k := _kumarrus * suukko
	b.set_override("spine_02", Vector3.RIGHT, -0.16 * k)
	b.set_override("spine_03", Vector3.RIGHT, -0.16 * k)
	b.set_override("neck_01", Vector3.RIGHT, -0.24 * k)
	b.set_override("Head", Vector3(-0.18 * k, 0, 0.22 * suukko + 0.26 * sivu).normalized(), Vector2(0.18 * k, 0.22 * suukko + 0.26 * sivu).length())
	a.set_override("neck_01", Vector3.RIGHT, 0.14 * k)
	a.set_override("Head", Vector3(0.2 * k, 0, 0.22 * suukko + 0.26 * sivu).normalized(), Vector2(0.2 * k, 0.22 * suukko + 0.26 * sivu).length())
	for c: Node3D in [a, b]:
		c.position.y = keski.y + _suorina(c)
		for lr: String in ["_l", "_r"]:
			_kasi(c, b if c == a else a, lr, halaus, suukko)
			var sx := -1.0 if lr == "_l" else 1.0
			c.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, Vector3(sx * NILKAT.x, float(_nilkat[c]) - (c.position.y - keski.y), NILKAT.y), Vector3(sx * 0.1, 0.5, -1.0))


## Kuinka paljon hahmoa nostetaan, jotta jalat ovat lähes suorat: levitetty seisonta laskee lantiota, mutta tässä jalat ovat yhdessä.
func _suorina(c: Node3D) -> float:
	var h: Vector3 = c.bone_position("thigh_l")
	var pit: float = h.distance_to(c.bone_position("calf_l")) + c.bone_position("calf_l").distance_to(c.bone_position("foot_l"))
	var sivuun := Vector2(h.x + NILKAT.x, h.z - NILKAT.y).length()
	return clampf(sqrt(maxf(0.0, pow(pit * 0.992, 2.0) - sivuun * sivuun)) - (h.y - float(_nilkat[c])), 0.0, 0.07)


func _kasi(c: Node3D, toinen: Node3D, lr: String, w: float, suukko: float) -> void:
	var ketju := "arm" + lr
	if w <= 0.001 or not _kohteet.has(c):
		c.clear_ik_chain(ketju)
		c.set_open_hand(lr, 0.0)
		return
	var tf := c.transform.affine_inverse() * toinen.transform
	var luu: Basis = toinen.bone_delta("spine_03")
	var p: Vector3 = tf * (toinen.bone_position("spine_03") + luu * (_kohteet[c][lr][0][0] as Vector3).lerp(_kohteet[c][lr][1][0], suukko))
	var n: Vector3 = (tf.basis * luu * (_kohteet[c][lr][0][1] as Vector3).lerp(_kohteet[c][lr][1][1], suukko)).normalized()  # toisen selästä ulos
	var sx := -1.0 if lr == "_l" else 1.0
	var sormet := Vector3(-sx * 0.8, 0.6 if c == a else 0.3, 0)  # kohti selän keskilinjaa, pinnan suuntaisesti
	var kasivarsi: Vector3 = p - c.bone_position("upperarm" + lr)  # sormet osin käsivarren jatkeena: ranne ei väänny
	sormet = sormet.lerp(kasivarsi.normalized(), 0.45)
	sormet = (sormet - n * sormet.dot(n)).normalized()
	var ranne := p + n * KAMMEN - sormet * 0.075
	var pole := Vector3(sx * 0.62, 1.12 if c == b else 1.3, -0.12)
	c.set_ik(ketju, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, ranne, pole)
	c.set_ik_orient(ketju, Pose.palm_basis(c, lr, sormet, -n), 1.0)
	c.set_ik_weight(ketju, smoothstep(0.0, 1.0, w))
	c.set_open_hand(lr, w, true)
	var m: Dictionary = c.get_meta("kosketus_luut", {})
	m["hand" + lr] = true
	c.set_meta("kosketus_luut", m)


## Liike kohtauksessa: arvot kulkevat tasaisesti tavoitteisiin (lahella_t, halaus_t, suukko_t) joka ruutu. Kohtauksen lapseksi; loppuu,
## kun solmu vapautuu.
class Ajo extends Node:
	var h: RefCounted
	var lahella_t := 0.0
	var halaus_t := 0.0
	var suukko_t := 0.0
	var lahella := 0.0
	var halaus := 0.0
	var suukko := 0.0

	func _process(delta: float) -> void:
		if not is_instance_valid(h.a) or not is_instance_valid(h.b):
			queue_free()
			return
		lahella = move_toward(lahella, lahella_t, delta / 1.1)
		halaus = move_toward(halaus, halaus_t, delta / 0.9)
		suukko = move_toward(suukko, suukko_t, delta / 0.9)
		h.aseta(smoothstep(0.0, 1.0, lahella), smoothstep(0.0, 1.0, halaus), smoothstep(0.0, 1.0, suukko))

	func valmis() -> bool:
		return lahella == lahella_t and halaus == halaus_t and suukko == suukko_t
