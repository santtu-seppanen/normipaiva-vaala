extends RefCounted
## Toisen pesun kädet (suihku_kaksin_game.gd ja kiulupesu, helena_kohtaukset.gd): tukka, hartiat ja yläselkä. Kämmenet kulkevat
## pestävän näkyvää pintaa pitkin (Pose.limb_points, kerran kohtaa kohti), kädet omassa tahdissaan, ja ne laskeutuvat pinnalle ja
## nousevat siitä pehmeästi. Yksi olio pesijää kohti; kutsu aja() joka ruutu. Hahmot ovat saman solmun lapsia.
## Mittaus: tools/testit/pesu_liike.tscn.

const Pose := preload("res://scripts/pose.gd")
const Nivelet := preload("res://scripts/nivelet.gd")

const KAMMEN := 0.03  # ranneluun väli pinnasta
const RANNE := 0.075  # ranteesta kämmenen keskelle
const TULO := 0.8  # s, käsi laskeutuu pinnalle
const LAHTO := 0.75
const TAHTI := {"tukka": 9.0, "hartiat": 6.0, "selka": 5.5}  # hankauksen nopeus (rad/s)
const LUU := {"tukka": "Head", "hartiat": "spine_03", "selka": "spine_03"}
const NOJA := {"tukka": 0.12, "hartiat": 0.13, "selka": 0.06}  # pesijä nojaa lähemmäs (rad nikamaa kohti)
const KAANTO := 0.5  # rad, ylävartalon suurin kääntö pestävää kohti
const KAARI := {"tukka": 0.18, "hartiat": 0.18, "selka": 0.05}  # m, kuinka kaukaa pinnasta käsi kaartaa perille
const SORMIVARA := 0.36  # m, ranteen väli pestävän keskilinjaan noston ja laskun aikana
const KULMANOPEUS := 6.0  # rad/s, nivelen suurin nopeus
const SEURAA := 14.0  # 1/s, käsivarsi seuraa laskettua asentoa
const KUMARRUS := 0.34  # tukkaa pestessä pestävä painaa päänsä alas, korkealla oleva pää enemmän
const KOKEET := [[0.55, 0.0], [0.75, 0.0], [1.0, 0.0], [1.0, 1.1], [1.0, 2.6]]  # haun mittauskohdat: [osuus matkasta, pesuradan aika]
const RASTI := 0.02
const RUUTU := 5  # pinnan ruudukko kättä kohti: RUUTU x RUUTU

var w := 0.0  # 0 = kädet irti, 1 = pinnalla
var osa := ""
var kohde: Node3D
var _t := 0.0
var _kumarrus := 0.0
var _ero := 1.0  # nojauksen osuus: pitkä pesijä nojaa vähemmän, lyhyt ylettyy vain nojaten
var _lepo := {}  # "_l"/"_r" -> ranne ennen pesua (pesijän avaruus)
var _kulmat := {}  # "_l"/"_r" -> [sormien kulma, kyynärpään kulma] (_hae)
var _nyt := {}  # "_l"/"_r" -> [olkavarren, kyynärvarren ja käden kierto]
var _suunta := {}  # "_l"/"_r" -> kyynärpään toivottu suunta olkapää-ranne-suorasta
var _kyynarpaat := {}  # "_l"/"_r" -> kyynärpään toteutunut suunta edellisessä ruudussa
var _muisti := {}  # kohta -> _kulmat


## Yksi ruutu: k = pestävä ja o = kohta ("" = lopeta pesu). Kohdan vaihto: kädet irti ja uudelle kohdalle.
func aja(pesija: Node3D, k: Node3D, o: String, delta: float) -> void:
	var sama := o != "" and k == kohde and o == osa
	if o == "" and kohde == null:
		return
	if o != "" and w <= 0.0:
		kohde = k
		osa = o
		sama = true
		_aloita(pesija)
	w = move_toward(w, 1.0 if sama else 0.0, delta / (TULO if sama else LAHTO))
	if not is_instance_valid(kohde):
		w = 0.0
		return
	_nojaa(pesija, smoothstep(0.0, 1.0, w))
	_t += delta
	# Käsien IK lasketaan erikseen ja hahmo seuraa sitä nivelkulmina pehmennettynä: kun nivelraja vaihtaa kyynärpään paikkaa,
	# käsi ei hyppää.
	for lr: String in ["_l", "_r"]:
		pesija.clear_joint_pose("arm" + lr)
	if w > 0.0:
		var tf: Transform3D = pesija.transform.affine_inverse() * kohde.transform * _kehys(kohde, LUU[osa])
		for lr: String in ["_l", "_r"]:
			_kasi(pesija, lr, tf, w)
			pesija.set_open_hand(lr, 0.8 * smoothstep(0.0, 0.6, w), true)
	pesija.refresh_pose()
	var perilla := true
	for lr: String in ["_l", "_r"]:
		if w > 0.3:
			_kyynarpaat[lr] = _kyynarpaa(pesija, lr)
		pesija.clear_ik_chain("arm" + lr)
		var tavoite := _kierrot(pesija, lr)
		if not _nyt.has(lr):
			_nyt[lr] = tavoite
		for m in 3:
			var q: Quaternion = _nyt[lr][m]
			var fr: Dictionary = Nivelet.frames(pesija)[pesija.skeleton.find_bone(["upperarm", "lowerarm", "hand"][m] + lr)]
			_nyt[lr][m] = Nivelet.askel(fr, q, tavoite[m], 1.0 - exp(-delta * SEURAA), KULMANOPEUS * delta)
			perilla = perilla and q.angle_to(tavoite[m]) < 0.02
		pesija.set_joint_pose("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, _nyt[lr])
	# Pehmennys jatkuu nivelrajoihin mahtuvasta asennosta, ei rajan takaa.
	pesija.refresh_pose()
	for lr: String in ["_l", "_r"]:
		_nyt[lr] = _kierrot(pesija, lr)
	if w <= 0.0 and perilla:
		irti(pesija)


## Kädet heti takaisin animaatiolle (loppu).
func irti(pesija: Node3D) -> void:
	w = 0.0
	for lr: String in ["_l", "_r"]:
		pesija.clear_joint_pose("arm" + lr)
		pesija.clear_ik_chain("arm" + lr)
		pesija.set_open_hand(lr, 0.0)
	_nyt.clear()
	_kyynarpaat.clear()
	kohde = null


static func _kierrot(c: Node3D, lr: String) -> Array:
	var sk: Skeleton3D = c.skeleton
	return ["upperarm", "lowerarm", "hand"].map(func(l: String) -> Quaternion: return sk.get_bone_pose_rotation(sk.find_bone(l + lr)))


## Pesijä nojaa lähemmäs ja kääntää ylävartalonsa pestävää kohti (muuten toinen käsi kurottaisi oman rinnan poikki).
func _nojaa(pesija: Node3D, v: float) -> void:
	var d: Vector3 = pesija.transform.affine_inverse() * kohde.position
	var kaanto := clampf(atan2(-d.x, -d.z), -KAANTO, KAANTO) / 2.0 * smoothstep(0.2, 0.9, _ero)
	var r := Vector3(-float(NOJA[osa]) * _ero, kaanto, 0.0)
	for nikama: String in ["spine_02", "spine_03"]:
		pesija.set_override(nikama, r.normalized(), r.length() * v)
		kohde.set_override(nikama, Vector3.RIGHT, -0.25 * _kumarrus * v)


## Uusi kohta: kumarrus pituuserosta ja käsien kulmat haulla valmiiksi nojatusta asennosta (kerran kohtaa ja pestävää kohti).
func _aloita(pesija: Node3D) -> void:
	var pituusero: float = kohde.bone_position("Head").y - pesija.bone_position("Head").y
	_ero = smoothstep(-0.15, 0.1, pituusero) * 0.75 + 0.25
	_kumarrus = KUMARRUS * lerpf(0.5, 1.0, smoothstep(-0.05, 0.1, pituusero)) if osa == "tukka" else 0.0
	pesija.refresh_pose()
	for lr: String in ["_l", "_r"]:
		_lepo[lr] = pesija.bone_position("hand" + lr)
	var avain := "%s_%d" % [osa, kohde.get_instance_id()]
	if _muisti.has(avain):
		_kulmat = _muisti[avain]
		return
	_kulmat = {"_l": [0.0, 0.0], "_r": [0.0, 0.0]}
	_muisti[avain] = _kulmat
	_nojaa(pesija, 1.0)
	kohde.refresh_pose()
	pesija.refresh_pose()
	var aika := _t
	var hiljaa: bool = Nivelet.hiljaa
	var kirjatut: Dictionary = Nivelet._logged.duplicate()
	Nivelet.hiljaa = true
	var tf: Transform3D = pesija.transform.affine_inverse() * kohde.transform * _kehys(kohde, LUU[osa])
	for lr: String in ["_l", "_r"]:
		var hinta := INF
		# Kyynärvarsi ei pestävän päähän eikä rintaan (pallot kallon ja rintakehän keskellä, säteet metreinä).
		var esteet := []
		for e: Array in [["Head", Vector3(0, 0.09, 0), 0.145], ["spine_03", Vector3(0, 0.05, 0), 0.19]]:
			esteet.append([pesija.transform.affine_inverse() * kohde.transform * _kehys(kohde, e[0]) * (e[1] as Vector3), e[2]])
		for sormet: float in [0.0, 0.5, -0.5, 0.9]:
			for kyyn: float in [0.0, 0.6, -0.6, -1.1, 1.1]:
				var vanha: Array = _kulmat[lr]
				_kulmat[lr] = [sormet, kyyn]
				var h := absf(sormet) * 0.15 + absf(kyyn) * 0.1
				for v: Array in KOKEET:  # myös matkan varrella ja pesuradan eri kohdissa: nivelraja ei saa siirtää kättä
					_t = v[1]
					_kasi(pesija, lr, tf, v[0])
					pesija.refresh_pose()
					var ik: Array = pesija._ik["arm" + lr]
					var kasi: Vector3 = pesija.bone_position("hand" + lr)
					var kyynar: Vector3 = pesija.bone_position("lowerarm" + lr)
					h += kasi.distance_to(ik[3]) * 12.0
					h += maxf(0.0, kyynar.y - pesija.bone_position("upperarm" + lr).y) * 4.0
					h += _kyynarpaa(pesija, lr).angle_to(_suunta[lr]) * 0.3
					for e: Array in esteet:
						var lahin := Geometry3D.get_closest_point_to_segment(e[0], kyynar, kyynar.lerp(kasi, 0.9))
						h += maxf(0.0, float(e[1]) - lahin.distance_to(e[0])) * 25.0
					if float(v[0]) == 1.0:
						h += _asento(pesija, "hand" + lr).get_rotation_quaternion().angle_to((ik[6] as Basis).orthonormalized().get_rotation_quaternion()) * 0.4
					if h >= hinta:
						break
				if h < hinta:
					hinta = h
				else:
					_kulmat[lr] = vanha
		pesija.clear_ik_chain("arm" + lr)
	_t = aika
	Nivelet.hiljaa = hiljaa
	Nivelet._logged = kirjatut
	_nojaa(pesija, 0.0)
	pesija.refresh_pose()
	kohde.refresh_pose()


## Pään liike, kun tukkaa pestään (kiertovektori, rad): pää antaa periksi käsille. Muille kohdille nolla.
func paa(c: Node3D) -> Vector3:
	if c != kohde or osa != "tukka":
		return Vector3.ZERO
	var v := smoothstep(0.3, 1.0, w)
	return Vector3(-_kumarrus + 0.022 * sin(_t * TAHTI.tukka * 0.5), 0.02 * sin(_t * 2.1), 0.03 * sin(_t * TAHTI.tukka * 0.5 + 0.8)) * v


func _kasi(pesija: Node3D, lr: String, tf: Transform3D, paino: float) -> void:
	var sx := -1.0 if lr == "_l" else 1.0
	var cx := sx if osa == "selka" else -sx  # kasvokkain toisen vasen on pesijän oikealla, selin samalla puolella
	# Pieni hankaus ja hidas siirtyminen alueella; kädet eri tahdissa.
	var v: float = _t * TAHTI[osa] * (1.0 if sx > 0.0 else 0.91) + (0.0 if sx > 0.0 else 2.2)
	var hidas: float = _t * 0.9 + (0.0 if sx > 0.0 else 1.3)
	var uv := Vector2(0.55 * sin(hidas) + 0.3 * cos(v), 0.5 * sin(hidas * 0.73 + 0.6) + 0.3 * sin(v))
	var pn := _pinta(_ruudukko(kohde, osa, cx), uv)
	var p: Vector3 = tf * (pn[0] as Vector3)
	var n: Vector3 = (tf.basis * (pn[1] as Vector3)).normalized()
	var suunta: Vector3 = {"tukka": Vector3(-cx * 0.35, 1.0, 0.45), "hartiat": Vector3(cx * 0.1, 0.0, 1.0), "selka": Vector3(-cx * 0.8, 1.0, 0.0)}[osa]
	var sormet: Vector3 = tf.basis * suunta
	sormet = (sormet - n * sormet.dot(n)).normalized().rotated(n, sx * float(_kulmat[lr][0]))
	var ranne := p + n * KAMMEN - sormet * RANNE
	var ketju := "arm" + lr
	var olka: Vector3 = pesija.bone_position("upperarm" + lr)
	if paino < 1.0:  # oman kyljen vierestä rinnan eteen ja vasta ylhäällä ojentuen pinnalle; ranne kääntyy matkalla
		var v2 := smoothstep(0.0, 1.0, paino)
		# Välipiste ei saa olla oman rinnan tiellä (läpimenon korjaus heittäisi käden sivuun): tukkaan noustaan edestä, muualle sivulta.
		var rinta := Vector3(olka.x + sx * 0.18, olka.y - 0.16, olka.z - 0.08)
		if osa == "tukka":
			rinta = Vector3(olka.x + sx * 0.12, olka.y - 0.16, olka.z - 0.1)
			var d: Vector3 = pesija.transform.affine_inverse() * kohde.position
			d.y = 0.0
			rinta -= d.normalized() * maxf(0.0, rinta.dot(d.normalized()) - (d.length() - SORMIVARA))  # sormet eivät osu pestävän rintaan
		ranne = (_lepo[lr] as Vector3).bezier_interpolate(rinta, ranne + n * float(KAARI[osa]), ranne, v2)
	# Kyynärpää jatkaa edellisen ruudun ratkaisusta ja hakeutuu hitaasti toivottuun suuntaan: muuten rajoitin vaihtaisi ratkaisua kesken pesun.
	var akseli := (ranne - olka).normalized()
	var alas := Vector3(sx * 0.35, -1.0, 0.0).rotated(akseli, sx * float(_kulmat[lr][1]))
	_suunta[lr] = (alas - akseli * alas.dot(akseli)).normalized()
	var napa: Vector3 = _suunta[lr]
	if _kyynarpaat.has(lr):
		napa = ((_kyynarpaat[lr] as Vector3) * 0.9 + napa * 0.1).normalized()
	pesija.set_ik(ketju, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, ranne, (olka + ranne) / 2.0 + napa * 0.5)
	pesija.set_ik_orient(ketju, Pose.palm_basis(pesija, lr, sormet, -n), smoothstep(0.3, 0.9, paino))
	pesija.set_ik_weight(ketju, smoothstep(0.0, 0.25, paino))


## Kyynärpään suunta olkapää-ranne-suorasta (pesijän avaruus).
static func _kyynarpaa(c: Node3D, lr: String) -> Vector3:
	var olka: Vector3 = c.bone_position("upperarm" + lr)
	var a: Vector3 = (c.bone_position("hand" + lr) - olka).normalized()
	var d: Vector3 = c.bone_position("lowerarm" + lr) - olka
	return (d - a * d.dot(a)).normalized()


static func _asento(c: Node3D, luu: String) -> Basis:
	var sk: Skeleton3D = c.skeleton
	return ((c.model.transform * sk.transform).basis * sk.get_bone_global_pose(sk.find_bone(luu)).basis).orthonormalized()


static func _kehys(c: Node3D, luu: String) -> Transform3D:
	var sk: Skeleton3D = c.skeleton
	var lepo: Basis = ((c.model.transform * sk.transform).basis * sk.get_bone_global_rest(sk.find_bone(luu)).basis).orthonormalized()
	return Transform3D(_asento(c, luu) * lepo.inverse(), c.bone_position(luu))


## Kohdan pinta pestävän luun kehyksessä: RUUTU x RUUTU pistettä ja suunta ulospäin, lasketaan kerran. cx = pestävän puoli (-1 vasen, 1 oikea).
static func _ruudukko(c: Node3D, o: String, cx: float) -> Array:
	var nimi := "pesu_%s" % o
	var muisti: Dictionary = c.get_meta(nimi, {})
	if muisti.has(cx):
		return muisti[cx]
	var inv := _kehys(c, LUU[o]).affine_inverse()
	if not muisti.has("pinta"):
		var luut: Array = ["Head"] if o == "tukka" else ["spine_01", "spine_02", "spine_03", "neck_01", "clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r"]
		muisti.pinta = _lokerot(inv * Pose.limb_points(c, c, luut, 0 if o == "tukka" else 1))
	var olka: Vector3 = inv * c.bone_position("upperarm_r" if cx > 0.0 else "upperarm_l")
	var out := []
	for i in RUUTU:
		for j in RUUTU:
			var u := i / (RUUTU - 1.0) * 2.0 - 1.0
			var v := j / (RUUTU - 1.0) * 2.0 - 1.0
			var alku: Vector3
			var s: Vector3
			match o:
				"tukka":  # pallokulmat: korvan yläpuolelta kohti päälakea, hieman edestä taakse
					var nousu := 0.62 + 0.38 * u
					var taakse := 0.1 + 0.45 * v
					alku = Vector3(0, 0.1, 0.0)
					s = Vector3(cx * cos(nousu) * cos(taakse), sin(nousu), cos(nousu) * sin(taakse))
				"hartiat":  # kaulan juuresta olkapäälle, suoraan alaspäin katsottuna
					alku = Vector3(olka.x * (0.72 + 0.22 * u), olka.y - 0.06, olka.z + 0.01 + 0.03 * v)
					s = Vector3.UP
				_:  # lapojen päältä (+Z = selkä)
					alku = Vector3(olka.x * (0.44 + 0.2 * u), olka.y - 0.07 + 0.055 * v, olka.z)
					s = Vector3.BACK
			out.append(alku + s * _sade(muisti.pinta, alku, s, 0.1))
	out.append({"tukka": Vector3(cx, 1.0, 0.3), "hartiat": Vector3.UP, "selka": Vector3.BACK}[o])  # ulospäin (_pinta)
	muisti[cx] = out
	c.set_meta(nimi, muisti)
	return out


## Pisteet RASTI-kokoisiin lokeroihin (_sade).
static func _lokerot(pts: PackedVector3Array) -> Dictionary:
	var out := {}
	for p in pts:
		var k := Vector3i((p / RASTI).round())
		if out.has(k):
			out[k].append(p)
		else:
			out[k] = [p]
	return out


## Pinnan uloin piste säteellä (2 cm:n etäisyydellä suorasta), säteen kärjestä sisäänpäin.
static func _sade(lokerot: Dictionary, alku: Vector3, s: Vector3, vara: float) -> float:
	var m := 0.3
	while m > 0.0:
		var k := Vector3i(((alku + s * m) / RASTI).round())
		var ulos := -INF
		for x in [-1, 0, 1]:
			for y in [-1, 0, 1]:
				for z in [-1, 0, 1]:
					for p: Vector3 in lokerot.get(k + Vector3i(x, y, z), []):
						var d := p - alku
						var t := d.dot(s)
						if t > ulos and d.length_squared() - t * t < RASTI * RASTI:
							ulos = t
		if ulos > 0.0:
			return ulos
		m -= RASTI
	return vara


## [piste, normaali ulospäin] ruudukon kohdassa uv (-1..1).
static func _pinta(r: Array, uv: Vector2) -> Array:
	var f := ((uv.clampf(-1.0, 1.0) + Vector2.ONE) * 0.5 * (RUUTU - 1)).minf(RUUTU - 1.001)
	var i := int(f.x)
	var j := int(f.y)
	var a: Vector3 = (r[i * RUUTU + j] as Vector3).lerp(r[i * RUUTU + j + 1], f.y - j)
	var b: Vector3 = (r[(i + 1) * RUUTU + j] as Vector3).lerp(r[(i + 1) * RUUTU + j + 1], f.y - j)
	# Normaali naapureista tasoitettuna (käsi ei keiku ruutujen rajoilla): ulospäin eli säteiden suuntaan.
	var i0 := maxi(i - 1, 0)
	var i1 := mini(i + 2, RUUTU - 1)
	var j0 := maxi(j - 1, 0)
	var j1 := mini(j + 2, RUUTU - 1)
	var n: Vector3 = ((r[i1 * RUUTU + j1] as Vector3) - r[i0 * RUUTU + j0]).cross((r[i0 * RUUTU + j1] as Vector3) - r[i1 * RUUTU + j0])
	return [a.lerp(b, f.x - i), n.normalized() * (1.0 if n.dot(r[RUUTU * RUUTU]) > 0.0 else -1.0)]
