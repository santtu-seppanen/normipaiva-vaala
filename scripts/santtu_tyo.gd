extends RefCounted
## Santun työliikkeet mökin pihalla (V-929) ja Vilin hämmennys pontikkapannulla: työkalun rata lasketaan hahmon avaruudessa (eteen -Z, oikea +X), ja kädet pitävät siitä kiinni
## käsivarsien IK:lla ja sovitetuilla sormilla (Ote). Näin kirves, saha ja talikko ovat oikeasti kahdessa kädessä ja osuvat kohteeseen.
## Käyttö: tee(hahmo, laji, kohde), joka ruutu paivita(vaihe, aika), lopuksi lopeta(). vaihe 0..1 on edellisestä iskusta seuraavaan, joten
## isku, ääni ja lastut osuvat samaan hetkeen (santtu_puuhat.gd). kohde = työn kohta hahmon avaruudessa (KOHTEET, jos ei tiedetä).

const B := preload("res://scripts/build.gd")
const Ote := preload("res://scripts/ote.gd")
const Kanto := preload("res://scripts/kanto.gd")
const Pose := preload("res://scripts/pose.gd")
const Tk := preload("res://scripts/pihatyokalut.gd")
const Tyokalut := preload("res://scripts/tyokalut.gd")
const Kiikari := preload("res://scripts/kiikari.gd")
const Pingis := preload("res://scripts/pingis_pelaaja.gd")
const Pontikka := preload("res://scripts/pontikkavehkeet.gd")

const VASARA_R := 0.0165
## Kohde hahmon avaruudessa testihuoneessa ja lähtöarvona: pölkyn päällä olevan halon pää, tukin yläpinta sahauskohdassa, kompostin pinta,
## laudan pinta naulan kohdalla, pultti ja vedenpinta kohon kohdalla.
const KOHTEET := {"kirves": Vector3(0, 0.81, -0.88), "saha": Vector3(0.2, 1.015, -0.55), "talikko": Vector3(0, 0.62, -1.05), "vasara": Vector3(0.14, 0.0, -0.56),
	"jakoavain": Vector3(0.08, 0.50, -0.62), "onki": Vector3(0.1, -0.5, -3.3), "mela": Vector3(0, Pontikka.MASKI_Y, -0.60)}

var ch: Node3D
var laji := ""
var kohde := Vector3.ZERO
var varsi := Vector3.ZERO  # jakoavain ahtaassa paikassa: varren keskikulma, heilahdus ja kallistus irti pinnasta (°), ZERO = pultin korkeuden mukaan
var nouto := KARRYSSA  # kirves: seuraavan halon alapää kärryssä
var esine: Node3D
var lisa: Node3D  # toisen käden esine (halko, tikat, naula) tai siima
var koho: Node3D
var pallo: Node3D  # pingispallo, hahmon avaruudessa
var _ote_r := {}  # käsi -> [säde, vinous]: sormet vaihdetaan vain, kun esine vaihtuu
var _nipistys := {}
var _luut := {}  # käsi -> [olkavarren, kyynärvarren pituus]
var _tavoite := {}  # käsi -> kohta, jossa otteen keskikohdan pitää olla (irti)
var _jalat := {}  # käsi -> [jalkaterän paikka, asento]: jalat pysyvät maassa, kun lantio liikkuu
var _jalat_t := 0.0  # aika, jolloin jalat lukittiin
var _aika := 0.0
var _u := 0.0
var iskut := 0  # täydet kierrokset: naula uppoaa isku kerrallaan
var _polvi := 0.0  # 0 = seisoo tai laskeutuu, 1 = polvillaan
var _ratkaistu := -1  # ruutu, jolla viimeksi sovitettiin sormet: enintään yksi sovitus ruutua kohden (30-70 ms)


static func tee(hahmo: Node3D, tyolaji: String, tyokohde := Vector3.INF) -> RefCounted:
	var t := new()
	t.ch = hahmo
	t.laji = tyolaji
	t.kohde = tyokohde if tyokohde != Vector3.INF else KOHTEET.get(tyolaji, Vector3.ZERO)
	t._aloita()
	return t


## Pelkkä malli (mallikatsaus ja testit).
static func malli(tyolaji: String) -> Node3D:
	match tyolaji:
		"kirves": return Tk.kirves()
		"saha": return Tk.kaarisaha()
		"talikko": return Tk.talikko()
		"jakoavain": return Tk.jakoavain()
		"tikat": return Tk.tikka()
		"onki": return Tk.onki()
		"kiulu": return Tk.vesikiulu()
		"vasara": return Tyokalut.vasara()
		"maila": return Pingis.tee_maila(Pingis.LAPA_SANTTU)
		"kiikari": return Kiikari.malli()
		"mela": return Pontikka.mela()
		"halot": return Kanto.halot()  # "polvi" = kitkentä polvillaan, "tyhja" = vain tyhjät kädet
	return Node3D.new()


func _aloita() -> void:
	esine = malli(laji)
	match laji:
		"halot":
			Kanto.ota(ch, "halot", esine)
			return
		"kiulu":
			Kanto.ota(ch, "sanko", esine)
			return
		"kirves":
			lisa = Tk.halko()
		"talikko":
			lisa = Tk.multa()
		"tikat":
			lisa = Node3D.new()
			for k in 2:
				var t := Tk.tikka()
				t.position = Vector3(0.0045 * (k * 2 - 1), 0.004 * k, 0)
				t.rotation.z = -0.05 * (k * 2 - 1)
				lisa.add_child(t)
		"vasara":
			lisa = Node3D.new()
		"onki":
			lisa = MeshInstance3D.new()
			(lisa as MeshInstance3D).mesh = B.cyl(0.0011, 0.0011, 1.0, 5)
			(lisa as MeshInstance3D).material_override = B.unshaded(Color(0.78, 0.8, 0.8))
			koho = Tk.koho()
			ch.add_child(koho)
		"maila":
			pallo = B.mesh(ch, B.sphere(0.02, 16), Vector3.ZERO, Color(1.0, 0.45, 0.10))
	ch.add_child(esine)
	if lisa != null:
		ch.add_child(lisa)
	paivita(0.5, 0.0)


func lopeta() -> void:
	for n: Node3D in [esine, lisa, koho, pallo]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	esine = null
	lisa = null
	koho = null
	pallo = null
	if is_instance_valid(ch):
		Kanto.irti(ch)
		for luu: String in ["pelvis", "spine_01", "spine_02", "Head"]:
			ch.set_override(luu, Vector3.RIGHT, 0.0)
		if not _jalat.is_empty():
			ch.lantio_siirto = Vector3.ZERO
			for lr: String in ["_l", "_r"]:
				ch.clear_ik_chain("leg" + lr)
		ch.anim.speed_scale = 1.0


## Vartalo työasentoon: selkä ja lantio kumarassa (rad), lantion siirto (m). Jalkaterät lukitaan ensimmäisellä kerralla, kun seisonta-animaatio
## on asettunut, joten polvet joustavat ja paino siirtyy. Katse työn kohteeseen, noin 35 astetta alas.
func _vartalo(selka: float, lantio: float, siirto: Vector3) -> void:
	if _jalat.is_empty():
		if _aika < 0.45:
			return
		var sk: Skeleton3D = ch.skeleton
		for lr: String in ["_l", "_r"]:
			var b: Basis = (ch.model.transform.basis * sk.transform.basis * sk.get_bone_global_pose(sk.find_bone("foot" + lr)).basis).orthonormalized()
			_jalat[lr] = [ch.bone_position("foot" + lr), b]
		_jalat_t = _aika - (0.0 if _aika < 1.0 else 1.0)
	var w := smoothstep(0.0, 0.5, _aika - _jalat_t)
	ch.set_override("pelvis", Vector3.RIGHT, -lantio * w)
	ch.set_override("spine_01", Vector3.RIGHT, -selka * 0.55 * w)
	ch.set_override("spine_02", Vector3.RIGHT, -selka * 0.45 * w)
	ch.set_override("Head", Vector3.RIGHT, clampf((selka + lantio - 0.6) * 0.8, -0.45, 0.6) * w)
	ch.lantio_siirto = siirto * w
	for lr: String in ["_l", "_r"]:
		var s := -1.0 if lr == "_l" else 1.0
		ch.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, _jalat[lr][0], (_jalat[lr][0] as Vector3) + Vector3(0.10 * s, 0.45, -0.9))
		ch.set_ik_orient("leg" + lr, _jalat[lr][1], 1.0)


## Polvillaan (Fixing_Kneeling): animaatio laskeutuu polvelle ja nousisi 5 sekunnin välein, joten se pysäytetään polviasentoon, jossa vartalo
## keinuu hieman. selka = kumarruksen lisäys (negatiivinen: suorempi).
const POLVI := [1.3, 0.5]  # polviasennon alku ja keinunnan pituus animaatiossa (s)
const POLVI_NILKKA := 0.092


func _polvillaan(selka: float) -> void:
	ch.set_override("spine_01", Vector3.RIGHT, -selka * 0.55)
	ch.set_override("spine_02", Vector3.RIGHT, -selka * 0.45)
	if ch.current() != "Fixing_Kneeling":
		return
	if _jalat.is_empty():
		_polvi = smoothstep(0.55, POLVI[0], ch.anim.current_animation_position)
		if ch.anim.current_animation_position < POLVI[0]:
			return
	ch.anim.speed_scale = 0.0
	ch.anim.seek(POLVI[0] + POLVI[1] * (0.5 - 0.5 * cos(_aika * 1.1)) + 0.001, false)
	# Animaatiossa takimmaisen jalan kengänkärki on 9 cm maan sisällä: nilkka nostetaan niin, että jalkapöytä lepää maassa.
	if _jalat.is_empty():
		var sk: Skeleton3D = ch.skeleton
		var b: Basis = (ch.model.transform.basis * sk.transform.basis * sk.get_bone_global_pose(sk.find_bone("foot_r")).basis).orthonormalized()
		_jalat["_r"] = [ch.bone_position("foot_r") + Vector3(0, POLVI_NILKKA, 0), b, ch.bone_position("calf_r") * 2.0 - (ch.bone_position("thigh_r") + ch.bone_position("foot_r")) / 2.0]
		_polvi = 1.0
	ch.set_ik("leg_r", "thigh_r", "calf_r", "foot_r", _jalat["_r"][0], _jalat["_r"][2])
	ch.set_ik_orient("leg_r", _jalat["_r"][1], 1.0)


## Vasen kämmen pystyssä olevan polven päälle: korkeus paistetusta verkosta kerran, kun polviasento on valmis.
func _kasi_polvelle() -> void:
	if _polvi < 1.0:
		return
	if not _jalat.has("polvi"):
		var polvi: Vector3 = ch.bone_position("calf_l")
		var lonkka: Vector3 = ch.bone_position("thigh_l")
		var p := polvi.lerp(lonkka, 0.16)
		var pinta := Pose.top_y(Pose.limb_points(ch, ch, ["thigh_l", "calf_l"]), p, 0.04)
		_jalat["polvi"] = [Vector3(p.x, (pinta if pinta > -INF else p.y + 0.075), p.z), (polvi - lonkka).normalized(), _aika]
	var q: Array = _jalat["polvi"]
	var suunta: Vector3 = (q[1] as Vector3) * Vector3(1, 0.4, 1)
	ch.set_ik("arm_l", "upperarm_l", "lowerarm_l", "hand_l", (q[0] as Vector3) + Vector3(-0.005, 0.038, 0.055), ch.bone_position("upperarm_l") + Vector3(-0.35, -0.25, 0.10))
	ch.set_ik_orient("arm_l", Pose.palm_basis(ch, "_l", suunta + Vector3(0, -0.45, 0), Vector3(0, -1, -0.25)), 1.0)
	ch.set_ik_weight("arm_l", smoothstep(0.0, 0.4, _aika - float(q[2])))


## Työkalu oikeassa kädessä, kun hahmo laskeutuu polvilleen: tasosta w = 0 (kannossa) työasentoon w = 1.
func _kannosta(tyossa: Transform3D, ote_y: float) -> Transform3D:
	if _polvi >= 1.0:
		return tyossa
	var k := _isku_kanta(deg_to_rad(20.0))
	return Transform3D(k, ch.bone_position("upperarm_r") + Vector3(0.10, -0.40, -0.24) - k.y * ote_y).interpolate_with(tyossa, _polvi)


## Käsi tankoon: r = säde, p = kohta tangon akselilla, peukalo = akselin suunta, johon peukalon puoli osoittaa, vihje = kyynärpään suunta
## olkapäästä. Kämmenen suunta lasketaan kyynärvarresta: sormet jatkavat sitä, joten ranne ei väänny. vinous = varren vinous kämmenessä.
func _kasi(lr: String, r: float, p: Vector3, peukalo: Vector3, vihje := Vector3.INF, vinous := 0.12) -> void:
	var s := -1.0 if lr == "_l" else 1.0
	var opts := {"oblique": vinous}
	if not ch.has_meta(Ote.tartu_avain(lr, r, opts)):
		if _ratkaistu == Engine.get_process_frames():
			return
		_ratkaistu = Engine.get_process_frames()
	if _ote_r.get(lr, []) != [r, vinous]:
		ch.clear_grip(lr)
		_ote_r[lr] = [r, vinous]
	var olka: Vector3 = ch.bone_position("upperarm" + lr)
	if not _luut.has(lr):
		var kyyn: Vector3 = ch.bone_position("lowerarm" + lr)
		_luut[lr] = [olka.distance_to(kyyn), kyyn.distance_to(ch.bone_position("hand" + lr))]
	var napa := olka + (vihje if vihje != Vector3.INF else Vector3(0.28 * s, -0.4, 0.12))
	var th := peukalo.normalized()
	var f := (p - napa).normalized()
	for i in 3:
		f = (f - th * f.dot(th)).normalized()
		var e := _kyynarpaa(olka, p - f * 0.085, napa, _luut[lr][0], _luut[lr][1])
		f = p - e
	f = (f - th * f.dot(th)).normalized()
	_tavoite[lr] = p
	Ote.tartu(ch, lr, r, p, th, th.cross(f) * s, f, napa, opts)


static func _kyynarpaa(olka: Vector3, ranne: Vector3, napa: Vector3, l1: float, l2: float) -> Vector3:
	var d := ranne - olka
	var l := clampf(d.length(), absf(l1 - l2) + 0.01, l1 + l2 - 0.004)
	d = d.normalized()
	var a := (l1 * l1 - l2 * l2 + l * l) / (2.0 * l)
	var sivu := (napa - olka) - d * (napa - olka).dot(d)
	return olka + d * a + sivu.normalized() * sqrt(maxf(l1 * l1 - a * a, 0.0))


## Otteen todellisen keskikohdan etäisyys varresta (m), kun nivelrajat ja ulottuma on otettu huomioon (testi). -1 = käsi ei pidä mistään.
func irti(lr: String) -> float:
	if not _ote_r.has(lr) or not _tavoite.has(lr):
		return -1.0
	var g: Dictionary = ch.get_meta(Ote.tartu_avain(lr, _ote_r[lr][0], {"oblique": _ote_r[lr][1]}), {})
	if g.is_empty():
		return -1.0
	var sk: Skeleton3D = ch.skeleton
	var b: Basis = (ch.model.transform.basis * sk.transform.basis * sk.get_bone_global_pose(sk.find_bone("hand" + lr)).basis).orthonormalized()
	return (ch.bone_position("hand" + lr) + b * (g.center as Vector3) * float(g.scale)).distance_to(_tavoite[lr])


## Käsi irti esineestä: vapaa asento (IK pois) sormet auki.
func _irrota(lr: String) -> void:
	ch.clear_ik_chain("arm" + lr)
	ch.clear_grip(lr)
	_ote_r.erase(lr)
	_tavoite.erase(lr)


## Pinsettiote ohuesta tangosta (tikka): p = kohta akselilla, akseli, sormet = suunta ranteesta sormiin.
func _nipista(lr: String, r: float, p: Vector3, akseli: Vector3, sormet: Vector3, vihje: Vector3) -> void:
	if not _nipistys.has(lr):
		_nipistys[lr] = Ote.pinch_fit(ch, lr, r, {"kallistus": PI / 2.0})
		ch.set_grip(lr, _nipistys[lr].rots)
	var g: Dictionary = _nipistys[lr]
	var u: Vector3 = (g.up_axis as Vector3).normalized()
	var f: Vector3 = g.f
	f = (f - u * f.dot(u)).normalized()
	var au := akseli.normalized()
	var af := (sormet - au * sormet.dot(au)).normalized()
	var b := Basis(au, af, au.cross(af)) * Basis(u, f, u.cross(f)).transposed()
	ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, p - b * (g.center as Vector3) * float(g.scale), vihje)
	ch.set_ik_orient("arm" + lr, b, 1.0)


## Pehmeä siirtymä avainten välillä: avaimet = [[vaihe, arvo], ...] nousevassa järjestyksessä.
static func _avain(avaimet: Array, u: float) -> Variant:
	if u <= avaimet[0][0]:
		return avaimet[0][1]
	for i in range(1, avaimet.size()):
		if u <= avaimet[i][0]:
			return lerp(avaimet[i - 1][1], avaimet[i][1], smoothstep(avaimet[i - 1][0], avaimet[i][0], u))
	return avaimet[-1][1]


## Työkalun kanta pystytasossa YZ: varsi kulmassa fi eteenpäin vaakatasosta ylös (0 = eteen, 90 = ylös), +X iskun suuntaan.
static func _isku_kanta(fi: float) -> Basis:
	var d := Vector3(0, sin(fi), -cos(fi))
	var x := Vector3(0, -cos(fi), -sin(fi))
	return Basis(x, d, x.cross(d))


func paivita(u: float, t: float) -> void:
	if esine == null or not is_instance_valid(ch):
		return
	_aika = t
	if u < _u - 0.5:
		iskut += 1
	_u = u
	match laji:
		"kirves": _kirves(u)
		"saha": _saha(u, t)
		"talikko": _talikko(u)
		"vasara": _vasara(u)
		"jakoavain": _jakoavain(u)
		"maila": _maila(u, t)
		"tikat": _tikat(u)
		"onki": _onki(u, t)
		"kiikari": _kiikari(t)
		"mela": _mela(u)
		"polvi": _polvillaan(0.0)
	if t < 0.35:  # kädet animaatiosta otteeseen pehmeästi
		for lr: String in ["_l", "_r"]:
			ch.set_ik_weight("arm" + lr, smoothstep(0.0, 0.35, t))


## Mäskin hämmennys: lapa kiertää tynnyrin pohjalla ja varsi kallistuu suuaukossa vastakkaiseen suuntaan. kohde = mäskin pinnan keskikohta.
func _mela(u: float) -> void:
	var a := TAU * u
	_vartalo(0.20 + 0.035 * sin(a), 0.09, Vector3(0.018 * cos(a), -0.02, -0.03 + 0.015 * sin(a)))
	var ala := kohde + Vector3(cos(a) * 0.080, -0.35, sin(a) * 0.065)
	var yla := kohde + Vector3(-0.07 - cos(a) * 0.040, 0.50, 0.15 - sin(a) * 0.012)  # varren yläpää vartaloa kohti: vasen ranne yltää kiertämään
	var y := (yla - ala).normalized()
	var x := (Vector3.RIGHT - y * y.x).normalized()
	esine.transform = Transform3D(Basis(x, y, x.cross(y)), ala)
	_kasi("_l", Pontikka.MELA_R, ala + y * 0.95, y, Vector3(-0.50, -0.15, 0.06))
	_kasi("_r", Pontikka.MELA_R, ala + y * 1.11, y, Vector3(0.36, -0.30, 0.06))


## Kärryssä odottavan halon alapää (kottikärryt vasemmalla, santtu_puuhat.gd ja mokki.gd _build_chore_spots).
const KARRYSSA := Vector3(-0.52, 0.58, -0.40)


## Halkaisu: isku halkoon (u = 0) ja läpi pölkkyyn, kirves oikeaan käteen, vasen käsi nostaa uuden halon pinosta pölkylle, ote kahdella
## kädellä, nosto pään eteen ylös ja isku. Oikea käsi liukuu vartta pitkin: nostossa lähempänä terää, iskussa vasemman vieressä.
func _kirves(u: float) -> void:
	var v: Vector4 = _avain([[0.0, Vector4(0.45, 0.28, -0.07, -0.08)], [0.035, Vector4(0.55, 0.40, -0.13, -0.10)], [0.07, Vector4(0.55, 0.40, -0.13, -0.10)], [0.17, Vector4(0.25, 0.10, 0.0, -0.06)],
		[0.27, Vector4(0.40, 0.25, -0.07, -0.08)], [0.35, Vector4(0.40, 0.25, -0.05, -0.08)], [0.46, Vector4(0.62, 0.45, -0.09, -0.16)], [0.52, Vector4(0.62, 0.45, -0.09, -0.16)],
		[0.64, Vector4(0.22, 0.10, 0.0, -0.10)], [0.72, Vector4(0.12, 0.05, 0.0, -0.10)], [0.86, Vector4(-0.10, -0.02, 0.0, -0.06)], [0.92, Vector4(-0.12, -0.04, 0.0, -0.05)]], u)
	if u > 0.92:
		v = Vector4(-0.12, -0.04, 0.0, -0.05).lerp(Vector4(0.45, 0.28, -0.07, -0.08), pow((u - 0.92) / 0.08, 1.2))
	_vartalo(v.x, v.y, Vector3(0, v.z, v.w))
	var osuma := kohde - _isku_kanta(deg_to_rad(-2.0)) * Vector3(0.118, Tk.KIRVES_PAA, 0)
	var pohja := kohde + Vector3(0, -0.312, 0) - _isku_kanta(deg_to_rad(-20.0)) * Vector3(0.131, Tk.KIRVES_PAA, 0)
	var ylhaalla := Vector3(0.09, 1.46, -0.42)
	var fi: float = _avain([[0.0, -2.0], [0.035, -20.0], [0.07, -20.0], [0.16, 18.0], [0.64, 24.0], [0.72, 48.0], [0.86, 112.0], [0.92, 114.0]], u)
	var o: Vector3 = _avain([[0.0, osuma], [0.035, pohja], [0.07, pohja], [0.16, Vector3(0.04, 0.96, -0.32)], [0.64, Vector3(0.04, 0.98, -0.32)], [0.72, Vector3(0.02, 1.12, -0.34)], [0.86, ylhaalla], [0.92, ylhaalla]], u)
	if u > 0.92:
		var k := (u - 0.92) / 0.08
		fi = lerpf(114.0, -2.0, pow(k, 1.5))
		o = ylhaalla.bezier_interpolate(Vector3(0.09, 1.38, -0.54), osuma + Vector3(0.05, 0.30, -0.16), osuma, pow(k, 1.25))
	var tf := Transform3D(_isku_kanta(deg_to_rad(fi)), o)
	# Uuden halon ajaksi kirves jää oikeaan käteen kyljelle vaakaan, terä eteen.
	var w: float = _avain([[0.09, 0.0], [0.22, 1.0], [0.56, 1.0], [0.68, 0.0]], u)
	var ry: float = lerpf(_avain([[0.0, 0.20], [0.16, 0.28], [0.66, 0.30], [0.86, 0.25], [0.92, 0.24], [1.0, 0.20]], u), 0.46, w)
	var kylki: Vector3 = ch.bone_position("upperarm_r") + Vector3(0.15, -0.53, 0.06)
	var kk := _isku_kanta(deg_to_rad(-8.0))
	tf = tf.interpolate_with(Transform3D(kk, kylki - kk.y * ry), w)
	esine.transform = tf
	var kyyn: Vector3 = Vector3(0.30, -0.35, 0.16).lerp(Vector3(0.36, -0.06, -0.26), _avain([[0.68, 0.0], [0.82, 1.0], [0.95, 1.0], [1.0, 0.0]], u))  # nostossa kyynärpäät eteen
	_kasi("_r", Tk.KIRVES_R, tf * Vector3(0, ry, 0), tf.basis.y, kyyn, 0.42)
	# Halko nousee pinosta vasemmalta pölkylle.
	var paalla := kohde - Vector3(0, 0.30, 0)
	var pinossa := nouto
	var hp: Vector3 = _avain([[0.27, pinossa], [0.36, pinossa + Vector3(0.06, 0.30, -0.14)], [0.46, paalla + Vector3(-0.02, 0.10, 0)], [0.50, paalla]], u)
	lisa.visible = u > 0.03  # vaihtuu kärryssä heti iskun jälkeen, kun katse on lentävissä puolikkaissa
	lisa.transform = Transform3D(Basis(), hp)
	if u < 0.10 or u > 0.68:
		_kasi("_l", Tk.KIRVES_R, tf * Vector3(0, 0.07, 0), tf.basis.y, kyyn * Vector3(-1, 1, 1), 0.42)
	else:
		var m: float = _avain([[0.10, 0.0], [0.25, 1.0], [0.52, 1.0], [0.68, 0.0]], u)
		var varrella := Vector3(0.0, 0.98, -0.36)
		_kasi("_l", Tk.HALKO_R, varrella.lerp(hp + Vector3(0, 0.22, 0), m) + Vector3(-0.12, 0, 0.03) * sin(m * PI), Vector3.UP, Vector3(-0.32, -0.3, 0.12))


## Kaarisaha: oikea käsi takapystyssä, vasen pitää tukkia paikallaan. Terä uppoaa hitaasti tukkiin.
func _saha(u: float, t: float) -> void:
	var veto := 0.5 + 0.5 * cos(u * TAU)  # 1 = edessä iskuhetkellä
	_vartalo(0.40, 0.06 + 0.05 * veto, Vector3(0, -0.02, -0.03 * veto))
	var syvyys := minf(t * 0.006, 0.12)
	var z := lerpf(0.40, 0.185, veto)
	var kanta := Basis(Vector3(0, 0, -1), Vector3.UP, Vector3.RIGHT) * Basis(Vector3(0, 0, 1), deg_to_rad(4.0 * veto - 2.0))
	esine.transform = Transform3D(kanta, Vector3(kohde.x, kohde.y - syvyys + 0.004, kohde.z) - kanta * Vector3(z, -0.012, 0))
	var tf := esine.transform
	_kasi("_r", Tk.SAHA_R, tf * Tk.SAHA_KAHVA, tf.basis.y, Vector3(0.22, -0.34, 0.35))
	_kasi("_l", 0.138, Vector3(-0.10, kohde.y - 0.135, kohde.z), Vector3.RIGHT, Vector3(-0.35, -0.22, 0.1))


## Talikko: työntö kompostiin, nosto, kääntö ja ravistus. Oikea käsi D-kahvassa lonkan sivulla, vasen varren alla puolivälissä.
func _talikko(u: float) -> void:
	var v: Vector4 = _avain([[0.0, Vector4(0.28, 0.16, -0.05, -0.06)], [0.10, Vector4(0.30, 0.18, -0.07, -0.07)], [0.36, Vector4(0.18, 0.08, -0.03, -0.02)], [0.64, Vector4(0.18, 0.08, -0.03, -0.02)],
		[0.82, Vector4(0.18, 0.08, 0.0, -0.02)], [1.0, Vector4(0.28, 0.16, -0.05, -0.06)]], u)
	_vartalo(v.x, v.y, Vector3(0, v.z, v.w))
	var karki: Vector3 = _avain([[0.0, kohde + Vector3(0, -0.15, 0)], [0.10, kohde + Vector3(0, -0.16, 0)], [0.36, kohde + Vector3(0, 0.32, 0.02)], [0.64, kohde + Vector3(0, 0.36, 0.0)], [0.82, kohde + Vector3(0, 0.30, 0.03)], [1.0, kohde + Vector3(0, -0.15, 0)]], u)
	var kahva: Vector3 = _avain([[0.0, Vector3(0.33, 1.03, -0.24)], [0.10, Vector3(0.33, 0.99, -0.22)], [0.36, Vector3(0.33, 0.95, -0.05)], [0.64, Vector3(0.33, 0.97, -0.05)], [0.82, Vector3(0.33, 1.06, -0.12)], [1.0, Vector3(0.33, 1.03, -0.24)]], u)
	var d := (karki - kahva).normalized()
	var kierto: float = _avain([[0.38, 0.0], [0.52, 1.0], [0.64, 1.0], [0.78, 0.0]], u) * deg_to_rad(-62.0)
	kierto += (sin(u * 90.0) * 0.10 if u > 0.52 and u < 0.64 else 0.0)
	var z := -(Vector3.UP - d * d.y).normalized()  # piikkien kovera puoli ylöspäin
	var tf := Transform3D(Basis(d.cross(z), d, z).rotated(d, kierto), karki - d * Tk.TALIKKO_KARKI)
	esine.transform = tf
	_kasi("_r", Tk.TALIKKO_KAHVA_R, tf.origin, tf.basis.x, Vector3(0.16, -0.36, 0.34), 0.05)
	_kasi("_l", Tk.TALIKKO_R, tf * Vector3(0, _avain([[0.0, 0.36], [0.10, 0.36], [0.36, 0.48], [0.64, 0.48], [1.0, 0.36]], u), 0), d, Vector3(-0.30, -0.42, 0.05), 0.4)
	# Multakimpale nousee piikeillä ja putoaa, kun talikko kääntyy.
	var putoaa := maxf(u - 0.47, 0.0) * 1.9
	lisa.visible = u > 0.12 and u < 0.62
	lisa.transform = tf * Transform3D(Basis(), Vector3(0, 1.0, 0.0)) if putoaa <= 0.0 else lisa.transform
	if putoaa > 0.0:
		lisa.position = kohde + Vector3(0, maxf(0.36 - 4.9 * putoaa * putoaa, -0.05), 0.10)


## Vasara polvillaan: naula uppoaa lautaan isku kerrallaan, ja kahdeksannen jälkeen on seuraavan naulan vuoro. Vasen käsi nojaa polveen.
const NAULA_YLOS := 0.044
const NAULAN_ISKUT := 8


func _vasara(u: float) -> void:
	_polvillaan(-0.35)
	while lisa.get_child_count() <= iskut / NAULAN_ISKUT:
		var n := Tk.naula()
		n.position = kohde + Vector3([0.0, 0.055, -0.045, 0.10][lisa.get_child_count() % 4], NAULA_YLOS, 0)
		lisa.add_child(n)
	var naula: Node3D = lisa.get_child(iskut / NAULAN_ISKUT)
	var k := float(iskut % NAULAN_ISKUT) / (NAULAN_ISKUT - 1)
	naula.position.y = kohde.y + lerpf(NAULA_YLOS, 0.001, k)
	var fi: float = _avain([[0.0, -14.0], [0.10, -4.0], [0.55, 44.0], [0.78, 48.0]], u)
	if u > 0.78:
		fi = lerpf(48.0, -14.0, pow((u - 0.78) / 0.22, 1.8))
	var alas := naula.position - _isku_kanta(deg_to_rad(-14.0)) * Tyokalut.VASARA_PINTA
	var n := clampf((fi + 14.0) / 62.0, 0.0, 1.0)
	var tf := _kannosta(Transform3D(_isku_kanta(deg_to_rad(fi)).rotated(Vector3.UP, -0.30 * n), alas + Vector3(0.13 * n, 0.20 * n, -0.02 * n)), 0.055)
	esine.transform = tf
	_kasi("_r", VASARA_R, tf * Vector3(0, 0.055, 0), tf.basis.y, Vector3(0.30, -0.10, 0.25), 0.42)
	_kasi_polvelle()


## Jakoavain pultissa: vääntö edestakaisin pultin ympäri.
func _jakoavain(u: float) -> void:
	_polvillaan(-0.35)
	var lepo := remap(clampf(kohde.y, 0.28, 0.50), 0.28, 0.50, -115.0, -58.0)  # varsi alas oikealle, matalalla pultilla vaakaan
	var a := deg_to_rad(lepo + 30.0 * cos(u * TAU)) if varsi == Vector3.ZERO else deg_to_rad(varsi.x + varsi.y * cos(u * TAU))
	var d := Vector3(sin(a), cos(a), 0)  # kädestä leukaan
	var k := deg_to_rad(varsi.z)
	var n := Vector3.BACK * cos(k) + d * sin(k)  # pultin akseli hahmoa kohti (+Z)
	d = d * cos(k) - Vector3.BACK * sin(k)
	var tf := _kannosta(Transform3D(Basis(d.cross(n), d, n), kohde - d * 0.108), -0.022)
	esine.transform = tf
	_kasi("_r", Tk.AVAIN_R, tf * Vector3(0, -0.022, 0), tf.basis.y, Vector3(0.32, -0.20, 0.10))
	_kasi_polvelle()


## Pingispallo pomppii lavalla: osuma vaiheissa 0 ja 1, maila nousee hieman vastaan.
func _maila(u: float, t: float) -> void:
	var kesk := Vector3(0.0, 1.05, -0.50) + Vector3(0.012 * sin(t * 1.7), 0, 0.010 * sin(t * 2.3))
	kesk.y += 0.035 * exp(-pow(minf(u, 1.0 - u) / 0.12, 2.0)) - 0.02
	var d := Vector3(-0.80, 0.05, -0.55).normalized()  # varresta lapaan
	var nrm := (Vector3.UP - d * d.y).normalized()
	var tf := Transform3D(Basis(d.cross(nrm), d, nrm), kesk - d * Pingis.LAPA_KESKI)
	esine.transform = tf
	_kasi("_r", Pingis.VARSI_R, tf.origin, d, Vector3(0.25, -0.38, 0.15), 0.3)
	pallo.position = kesk + Vector3(0, Pingis.LAPA_PAKSUUS * 0.4 + 0.02 + 0.42 * 4.0 * u * (1.0 - u), 0)


## Tikanheitto: tähtäys silmän vieressä, veto taakse, heitto (u = 0) ja saatto; sitten uusi tikka vasemmasta kädestä.
const TIKKA_LAHTO := Vector3(0.10, 1.53, -0.50)


func _tikat(u: float) -> void:
	var tahtays := Vector3(0.12, 1.55, -0.34)
	var vasen := Vector3(-0.10, 1.08, -0.30)
	var p: Vector3 = _avain([[0.0, TIKKA_LAHTO], [0.07, Vector3(0.08, 1.44, -0.60)], [0.16, Vector3(0.08, 1.42, -0.60)], [0.34, vasen + Vector3(0.05, 0.03, 0)], [0.42, vasen + Vector3(0.05, 0.03, 0)], [0.60, tahtays], [0.78, tahtays], [0.93, Vector3(0.17, 1.56, -0.21)], [1.0, TIKKA_LAHTO]], u)
	if u > 0.93:
		p = Vector3(0.17, 1.56, -0.21).lerp(TIKKA_LAHTO, pow((u - 0.93) / 0.07, 1.5))
	var nousu: float = _avain([[0.0, 6.0], [0.10, -25.0], [0.38, 35.0], [0.60, 8.0], [0.93, 18.0], [1.0, 6.0]], u)
	var d := Vector3(0, sin(deg_to_rad(nousu)), -cos(deg_to_rad(nousu)))
	esine.visible = u > 0.38 or u < 0.004
	esine.transform = Transform3D(_isku_kanta(deg_to_rad(nousu)), p)
	var olka: Vector3 = ch.bone_position("upperarm_r")
	_nipista("_r", Tk.TIKKA_R, p, d, Vector3(-0.55, 0.85, 0), Vector3(olka.x + 0.12, olka.y - 0.12, olka.z - 0.35))
	var dl := Vector3(0.35, 0.45, -0.8).normalized()
	var zl := Vector3.UP.cross(dl).normalized()
	lisa.transform = Transform3D(Basis(dl.cross(zl), dl, zl), vasen)
	_nipista("_l", 0.0075, vasen, dl, Vector3(0.75, 0.5, 0), ch.bone_position("upperarm_l") + Vector3(-0.2, -0.4, 0.15))


## Onki istuen: tyvi oikeassa kädessä, vasen edempänä. Tärpin jälkeen (u = 0) vapa nousee ja laskee takaisin.
func _onki(u: float, t: float) -> void:
	var olka: Vector3 = (ch.bone_position("upperarm_r") + ch.bone_position("upperarm_l")) / 2.0
	var nosto: float = _avain([[0.0, 0.0], [0.05, 1.0], [0.10, 0.85], [0.22, 0.0], [1.0, 0.0]], u)
	var fi := deg_to_rad(17.0 + 24.0 * nosto + 0.8 * sin(t * 0.9))
	var d := Vector3(-0.22, sin(fi), -cos(fi)).normalized()
	var ylos := (Vector3.UP - d * d.y).normalized()
	var kanta := Basis(d.cross(-ylos), d, -ylos).rotated(d, PI)  # kärki taipuu painosta alas
	esine.transform = Transform3D(kanta, olka + Vector3(0.15, -0.27, -0.36))
	var tf := esine.transform
	_kasi("_r", Tk.ONKI_R, tf.origin, d, Vector3(0.30, -0.38, 0.10), 0.42)
	_kasi("_l", Tk.ONKI_R, tf * Tk.onki_kohta(0.056), d, Vector3(-0.35, -0.35, 0.05), 0.42)
	var karki := tf * Tk.onki_kohta(1.0)
	var vesi := Vector3(karki.x + 0.05, kohde.y, minf(kohde.z, karki.z - 0.15))
	koho.position = vesi + Vector3(0.02 * sin(t * 0.7), 0.004 * sin(t * 2.1) + 0.9 * nosto, 0.02 * cos(t * 0.5) + 0.5 * nosto)
	koho.rotation = Vector3(0.10 * sin(t * 1.3), 0, 0.10 * sin(t * 1.7))
	var v := koho.position + Vector3(0, 0.04, 0) - karki
	var a := v.normalized()
	var s := a.cross(Vector3.RIGHT).normalized()
	lisa.transform = Transform3D(Basis(s, a * v.length(), s.cross(a)), karki + v / 2.0)


## Kala siiman päähän kohon alle: nousee vedestä vavan mukana (santtu_puuhat.gd, tärppi vaiheessa 0). Poistuu kohon mukana.
func saalis(kala: Node3D) -> void:
	if koho != null:
		kala.rotation.x = -PI / 2.0
		kala.position = Vector3(0, -0.26, 0)
		koho.add_child(kala)
		var s := B.mesh(koho, B.cyl(0.0011, 0.0011, 0.24, 5), Vector3(0, -0.14, 0), Color.WHITE)
		s.material_override = B.unshaded(Color(0.78, 0.8, 0.8))
		s.reparent(kala)


## Kiikari silmillä kahdella kädellä; pää ja kiikari kääntyvät hitaasti aukean yli.
func _kiikari(t: float) -> void:
	var paa: Vector3 = ch.bone_position("Head")
	var tf := Transform3D(Basis(Vector3.UP, 0.10 * sin(t * 0.4)), paa + Vector3(0, 0.068, -0.178))
	esine.transform = tf
	for lr: String in ["_l", "_r"]:
		var s := -1.0 if lr == "_l" else 1.0
		_kasi(lr, Kiikari.PUTKI_R, tf * (Kiikari.PUTKI.origin * Vector3(s, 1, 1)), tf.basis.z, Vector3(0.22 * s, -0.35, -0.12))
