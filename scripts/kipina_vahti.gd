extends Node3D
## Kipinävahti (kipina_game.gd): pelaaja istuu hakkuupölkyllä kamiinan vieressä ja tekee työt käsillään. Oikea käsi ottaa puun
## laatikosta ja työntää sen luukusta, vasen avaa kuuman kannen hiilikoukulla ja kääntää samalla koukulla vetoventtiiliä.
## Sytyttäessä vasemmassa on tikkurasia, oikea raapaisee tikun ja vie sen sytykkeeseen (V-153: käsi ei osunut luukulle).
##
## Kaikki paikat ovat lavastuksen avaruudessa (kipina_game.gd: keskitolppa origossa, ovi +Z). Käden asento on avainkuvia
## (aika, käden luun Transform3D hahmon avaruudessa, kyynärpään vihje, nojaus), ja esine on kädessä luukiinnityksellä (Ote.hold),
## joten se ei irtoa kädestä, vaikka nivelten raja estäisi kättä.
## Käyttö: luukku() ja venttiilin_kulma() kertovat pelille kannen ja kiekon asennon joka ruutu.

const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Seat := preload("res://scripts/seat.gd")
const Ote := preload("res://scripts/ote.gd")
const Teltta := preload("res://scripts/sotilasteltta.gd")

const Puupinta := preload("res://scripts/puupinta.gd")
const Muoto := preload("res://scripts/muoto.gd")

signal putosi(laji: String)  # puu irtosi kädestä luukkuun
signal raapaisi  # tikku syttyi rasiaan
signal kolahti  # kansi aukesi tai sulkeutui
signal tikku_sytykkeessa  # palava tikku koskettaa sytykettä

const ISTUIN := Vector3(-0.625, 0.36, 0.92)  # pölkyn kannen keskipiste
const KATSE := Vector3(0.04, 0, 0.46)  # polvien suunta: kamiinan etupuolelta ohi, jotta jalat mahtuvat
const PUULAATIKKO := Vector3(-0.17, 0.0, 1.20)
const HALKO := [0.040, 0.34]  # säde, pituus
const PILKE := [0.016, 0.30]
const KOUKKU_R := 0.0065
const KOUKKU_L := 0.44  # otteesta kärkeen
const TIKKU_R := 0.0018
const TIKKU_L := 0.075  # hieman oikeaa pidempi, jotta se näkyy
const TIKKU_OTE := 0.055  # raapaisupäästä sormiin
const RASIA_R := 0.0085
const KOUKKU_LEPO := Vector3(-0.50, 0.67, 0.61)  # koukun ote levossa: vasemman reiden päällä
const POLVEN_YLI := Vector3(-0.39, 0.81, 0.70)  # koukkukäden reitti venttiilille (haettu: kipina_peli.tscn --osa=polvi)
const RASIA := Vector3(-0.28, 0.95, 0.76)  # tikkurasia raapaistaessa: hahmon ja kamiinan välissä, kameran näkyvissä
## Käsien asennot lavastuksen avaruudessa: [esineen akseli (+Y, peukalon puoli), sormien suunta]. Haettu testillä (kipina_peli.tscn
## --osa=haku) niin, että käsi yltää kohteeseen koko liikkeen ajan, ranne on lähes suora eikä käsi osu kamiinaan tai reisiin.
## Asennot koskevat tätä istuinta: hae ne uudelleen, jos ISTUIN tai KATSE muuttuu.
const ASENNOT := {
	"kansi": [Vector3(0.98, -0.18, -0.07), Vector3(0.18, 0.98, 0.0)],
	"venttiili": [Vector3(0.08, -0.95, -0.30), Vector3(1.0, 0.08, 0.02)],
	"koukku lepää": [Vector3(0.09, -0.43, -0.90), Vector3(0.86, -0.42, 0.28)],
	"rasia": [Vector3(0.52, 0.13, 0.84), Vector3(0.0, 0.99, -0.15)],
	"raapaisu": [Vector3(0.74, 0.63, -0.23), Vector3(-0.58, 0.43, -0.69)],
	"tikku": [Vector3(-0.27, 0.36, -0.89), Vector3(0.96, 0.10, -0.25)],
	"laatikko": [Vector3(0.56, 0.77, 0.30), Vector3(0.72, -0.63, 0.29)],
	"matkalla": [Vector3(0.37, 0.87, 0.31), Vector3(0.93, -0.35, -0.13)],
	"luukku": [Vector3(-0.26, 0.89, 0.38), Vector3(0.37, 0.45, -0.81)],
}
## Oikean käden töiden kesto ja hetki, jolloin puu irtoaa tai tikku koskettaa sytykettä (s).
const PUUN_KESTO := 1.70
const PUU_IRTI := 1.05
const JATKO := 0.28  # jonon seuraava puu: käsi palaa luukulta laatikolle tämän verran pidempää reittiä
const TIKUN_KESTO := 1.75
const TIKKU_PERILLA := 1.02
const NOJAUS := 0.42  # selän kallistus eteen (rad), kun käsi vie puun luukkuun tai koukku kääntää venttiiliä
const KIERTO := 0.42  # selän kierto vasemmalle (rad): oikea olkapää eteen, muuten käsi ei yllä luukulle

var hahmo: Node3D
var kamiina := Vector3.ZERO  # kamiinan akseli lattialla
var luukku := Vector3.ZERO  # syöttöluukun keskipiste kannen tasossa
var kahva := Callable()  # kannen kahvan keskikohta (paikka tässä avaruudessa) kannen nykyisessä asennossa
var siipi := Callable()  # venttiilin siiven pää kiekon nykyisessä asennossa
var kansi := 1.0  # 0 kiinni, 1 auki
var kiekko := 0.5  # venttiilin näkyvä asento 0..1 (seuraa pelin arvoa, kun koukku on kiekolla)

var _polkky: Node3D
var _istui := false
var _otteet := {}  # nimi -> Ote.solve/pinch
var _lepo := {}  # "_l"/"_r" -> Transform3D hahmon avaruudessa
var _k := {}  # käsien kohteet hahmon avaruudessa juuri nyt
var _rata_nyt := {}  # "_l"/"_r" -> [nivelkulmat, avainasennon kohde, tarkennuksen paino, avainasennon nivelkulmat] (_rata)
var _nyt := {}  # nivelkulmat edellisen ruudun lopussa
var _avaimet := {}  # oikean käden avainasennot: nimi -> [kohde, nivelkulmat, kosketus]
var _noj := 0.0
var _kie := 0.0
var _noj_v := 0.0
var _kie_v := 0.0
# Oikea käsi: työt jonossa.
var _tyo := ""
var _tyo_t := 0.0
var _alku := []
var _irti := []  # nivelkulmat, joista käsi lähti viimeisestä kosketuksesta
var _jatko := false
var _jono: Array[String] = []
var _esine_r: Node3D
var _liukuva: Node3D  # kädestä irronnut puu matkalla pesään
var _liuku_t := 0.0
var _liekki: Node3D
# Vasen käsi: kulkee aina kohti sitä kohdetta, jota tilanne vaatii.
var _kohde_l := "lepo"
var _u_l := 1.0
var _alku_l := []
var _loppu_l := []
var _kautta_l := false
var _venttiililla := false
var _esine_l := ""
var _veto_t := 0.0


func rakenna(kamiinan_paikka: Vector3, luukun_keskus: Vector3) -> void:
	kamiina = kamiinan_paikka
	luukku = luukun_keskus
	var d := KATSE - ISTUIN
	d.y = 0.0
	_polkky = Node3D.new()
	_polkky.position = ISTUIN
	_polkky.rotation.y = atan2(-d.x, -d.z)  # -Z = istujan etupuoli
	add_child(_polkky)
	Teltta.istuinpolkky(_polkky, 0.17, ISTUIN.y)
	Seat.spot(_polkky, {"seat": Vector3.ZERO, "front": Vector3(0, 0, -1), "ground": -ISTUIN.y, "solids": [[Transform3D(Basis(), Vector3(0, -ISTUIN.y / 2.0, 0)), "cyl", Vector3(0.17, ISTUIN.y, 0)]]})
	var ltk := Node3D.new()
	ltk.position = PUULAATIKKO
	ltk.rotation.y = 0.35
	add_child(ltk)
	Teltta.puulaatikko(ltk)
	hahmo = Looks.make(self, Looks.player())
	hahmo.position = Vector3(ISTUIN.x, 0, ISTUIN.z)
	hahmo.rotation.y = _polkky.rotation.y
	hahmo.play.call_deferred("Sitting_Idle", 0.0)


# --- Pelin rajapinta ------------------------------------------------------------------------------------------------

## Oikean käden työ jonoon: "koivu", "mänty", "pilke" tai "tikku". Nopeat painallukset tehdään peräkkäin, enintään kolme odottaa.
func tee(tyo: String) -> void:
	if _jono.size() < 3:
		_jono.append(tyo)


## Mahtuuko jonoon vielä työ? Peli ei ota puuta vastaan nopeammin kuin käsi ehtii.
func ehtii() -> bool:
	return _jono.size() < 3


func toimessa() -> bool:
	return _tyo != "" or not _jono.is_empty()


## Joka ruutu. auki: pesä on auki koko ajan (sytytys), veto: venttiiliä käännetään juuri nyt, ilma: venttiilin arvo 0..1.
func paivita(delta: float, auki: bool, veto: bool, ilma: float) -> void:
	if not _istui:
		if Engine.get_process_frames() < int(hahmo.born_frame) + 4:
			return
		_istu()
	for lr: String in ["_l", "_r"]:
		_nyt[lr] = _nivelet(lr)
	_veto_t = 0.7 if veto else maxf(0.0, _veto_t - delta)
	_oikea(delta)
	_vasen(delta, auki, ilma)
	_nojaa(delta)
	for lr: String in ["_l", "_r"]:
		_vie(lr, _rata_nyt[lr])
	if _liekki != null and _liekki.visible:  # liekki nousee aina ylös, vaikka tikku on kallellaan
		_liekki.global_basis = Basis.from_scale(Vector3.ONE * 0.2)
	if _liukuva != null:
		_liuku_t += delta
		_liukuva.position -= _liukuva.basis.y.normalized() * delta * (1.2 + 6.0 * _liuku_t)
		if _liuku_t > 0.22:
			_liukuva.queue_free()
			_liukuva = null


## Onko käsi juuri nyt kosketuksessa (ote, raapaisu, luukku, kahva, siipi)? Silloin sen on oltava tarkasti paikallaan. Testille.
func kosketus(lr: String) -> bool:
	if lr == "_l":
		return _u_l >= 1.0 and (_kohde_l in ["kansi", "venttiili"] or (_tyo == "tikku" and _tyo_t > 0.30 and _tyo_t < 0.46))
	if _tyo == "tikku":
		return (_tyo_t > 0.30 and _tyo_t < 0.46) or (_tyo_t > TIKKU_PERILLA and _tyo_t < TIKKU_PERILLA + 0.18)
	return _tyo != "" and ((_tyo_t > 0.31 and _tyo_t < 0.36) or (_tyo_t > PUU_IRTI - 0.03 and _tyo_t < PUU_IRTI + 0.06))


## Raapaistaanko juuri nyt (kamera lähentää)?
func raapii() -> bool:
	return _tyo == "tikku"


## Käden (kämmenen luun) etäisyys pyydetystä paikasta (m). Testille.
func virhe(lr: String) -> float:
	return hahmo.bone_position("hand" + lr).distance_to((_k[lr] as Transform3D).origin) if _k.has(lr) else 0.0


# --- Asento ja otteet -----------------------------------------------------------------------------------------------

func _istu() -> void:
	_istui = true
	Pose.sit(hahmo, _polkky, Pose.SUORA)
	for lr: String in ["_l", "_r"]:
		var c: Array = hahmo._ik["arm" + lr]
		_lepo[lr] = Transform3D((c[6] as Basis).orthonormalized(), c[3])
		if lr == "_r":  # polvea kohti ja ulospäin (etu = -Z): eteen nojatessa kyynärvarsi ei paina vatsaan
			_lepo[lr] = (_lepo[lr] as Transform3D).translated(Vector3(0.03, 0.03, -0.08))
			hahmo.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, (_lepo[lr] as Transform3D).origin, _kyynar(lr, 0.5))
			hahmo.set_ik_orient("arm" + lr, (_lepo[lr] as Transform3D).basis, 1.0)
		_k[lr] = _lepo[lr]
	for lr: String in ["_l", "_r"]:  # vapaa kämmen reiden päälle: Pose.sit jättää sen muutaman sentin irti
		hahmo.refresh_pose()
		var alas := maxf(0.0, _rako_reiteen(lr) - 0.004)
		_lepo[lr] = (_lepo[lr] as Transform3D).translated(Vector3(0, -alas, 0))
		for i in 3:  # ja siihen, mihin käsi reidellä asettuu, kun läpimenot on korjattu (Lapimenot)
			hahmo.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, (_lepo[lr] as Transform3D).origin, _kyynar(lr, 0.5))
			hahmo.set_ik_orient("arm" + lr, (_lepo[lr] as Transform3D).basis, 1.0)
			hahmo.refresh_pose()
			_lepo[lr] = Transform3D((_lepo[lr] as Transform3D).basis, hahmo.bone_position("hand" + lr))
		_k[lr] = _lepo[lr]
	for q: Array in [["_r", "halko", HALKO[0]], ["_r", "pilke", PILKE[0]], ["_l", "koukku", KOUKKU_R]]:
		var opts := {"sivuava": true}
		_otteet[q[1]] = Ote.solve(hahmo, q[0], q[2], opts, Ote.fit(hahmo, q[0], q[2], opts))
	_otteet["tikku"] = Ote.pinch_fit(hahmo, "_r", TIKKU_R, {"kallistus": 0.5})
	_otteet["rasia"] = Ote.pinch_fit(hahmo, "_l", RASIA_R, {"kallistus": 0.9})
	_ota("_l", "rasia", _tee_rasia())
	_esine_l = "rasia"
	_rento("_r")
	_ratkaise_avaimet()
	var lepaa := _asento("_l", "koukku", "koukku lepää", KOUKKU_LEPO, 0.0)
	var polvi := _vali(lepaa, _asento("_l", "koukku", "venttiili", siipi.call(), KOUKKU_L), 0.8)
	polvi.origin = hahmo.transform.affine_inverse() * POLVEN_YLI
	_avaimet["polven yli"] = [polvi, _ratkaise("_l", polvi, 0.45, 0.0, 1.0), false]
	_loppu_l = [_asento_l("lepo"), _ratkaise("_l", _asento_l("lepo"), 0.0, 0.0), false]
	_alku_l = _loppu_l
	for lr: String in ["_l", "_r"]:
		_rata_nyt[lr] = _rata([[0.0, _loppu_l if lr == "_l" else _avaimet["lepo"], ""]], 0.0)


## Käden ihon pienin pystyrako reisiin (m), reisi likimain kartiona luunsa ympärillä.
func _rako_reiteen(lr: String) -> float:
	var rako := 1.0
	for q: Vector3 in Pose.limb_points(hahmo, hahmo, ["hand" + lr, "middle_01" + lr, "middle_02" + lr, "index_02" + lr, "ring_02" + lr]):
		for j: String in ["_l", "_r"]:
			var a: Vector3 = hahmo.bone_position("thigh" + j)
			var b: Vector3 = hahmo.bone_position("calf" + j)
			var t := clampf((q - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
			rako = minf(rako, q.distance_to(a.lerp(b, t)) - lerpf(0.078, 0.060, t))
	return rako


## Rento käsi: sormet puoliksi koukussa, kun kädessä ei ole mitään.
func _rento(lr: String) -> void:
	var g: Dictionary = _otteet["halko" if lr == "_r" else "koukku"]
	if not g.is_empty():
		hahmo.set_grip(lr, Ote.osittain(hahmo, g.rots, 0.4))


## Esine käteen luukiinnityksellä (kuten Ote.hold, mutta ote on laskettu valmiiksi). at = kohta esineen akselilla (+Y).
func _ota(lr: String, ote: String, esine: Node3D, at := 0.0) -> void:
	var g: Dictionary = _otteet[ote]
	_pois(lr)
	if g.is_empty():
		esine.queue_free()
		return
	var ba := BoneAttachment3D.new()
	ba.bone_name = "hand" + lr
	ba.name = "Ote" + lr
	hahmo.skeleton.add_child(ba)
	esine.transform = Transform3D(g.obj_basis, (g.center as Vector3) - (g.obj_basis as Basis) * Vector3(0, at, 0))
	ba.add_child(esine)
	hahmo.set_grip(lr, g.rots)


func _pois(lr: String) -> void:
	var vanha: Node3D = Ote.release(hahmo, lr, true)
	if vanha != null:
		vanha.queue_free()


## Käsi, joka pitää tangosta kohdassa p. ylos = tangon suunta peukalon puolelle, eteen = kyynärpäästä poispäin (lavastuksen avaruus).
func _kasi(lr: String, ote: String, p: Vector3, ylos: Vector3, eteen: Vector3) -> Transform3D:
	var g: Dictionary = _otteet[ote]
	var inv: Transform3D = hahmo.transform.affine_inverse()
	var y := (inv.basis * ylos).normalized()
	var f := inv.basis * eteen
	f = (f - y * f.dot(y)).normalized()
	if g.is_empty():
		return Transform3D(Basis(), inv * p)
	if ote in ["tikku", "rasia"]:  # pinsettiote: esineen +Z = sormien suunta
		var o := Basis(y.cross(f), y, f)
		var b := (o * (g.obj_basis as Basis).orthonormalized().transposed()).orthonormalized()
		return Transform3D(b, inv * p - b * (g.center as Vector3) * float(g.scale))
	return Ote.kasi(g, inv * p, y, y.cross(f) * (1.0 if lr == "_r" else -1.0), f)


## Käsi vakioasennossa: esine koskee pistettä p etäisyydellä ote akselinsa suuntaan (ote < 0: piste on akselin alapäässä).
func _asento(lr: String, ote: String, nimi: String, p: Vector3, l: float) -> Transform3D:
	var a: Array = ASENNOT[nimi]
	return _kasi(lr, ote, p - (a[0] as Vector3).normalized() * l, a[0], a[1])


func _olka(lr: String) -> Vector3:
	return hahmo.transform * hahmo.bone_position("upperarm" + lr)


## Kyynärpään suunta avainasentoa ratkaistaessa. ulos 0..1: alhaalta sivulle olkapään tasoon, kun käsi on matalalla (muuten
## kyynärpää painuu reiteen).
func _kyynar(lr: String, ulos := 0.0) -> Vector3:
	var s := 1.0 if lr == "_r" else -1.0
	return hahmo.bone_position("upperarm" + lr) + Vector3(s * lerpf(0.16, 0.45, ulos), lerpf(-0.32, 0.0, ulos), 0.07)


func _nojaa(delta: float) -> void:
	var noj := 0.0
	var kie := 0.0
	if _tyo in ["koivu", "mänty", "pilke"]:
		kie = 1.0 if (_tyo_t > 0.40 and _tyo_t < PUU_IRTI + 0.10) or _tyo_t < -0.06 else 0.0
		noj = 0.8 * kie
	elif _tyo == "tikku":
		kie = 1.0 if _tyo_t > 0.50 and _tyo_t < TIKKU_PERILLA + 0.2 else 0.0
		noj = 0.4 if kie > 0.0 else 0.2
	if _kohde_l == "venttiili":
		noj = maxf(noj, 0.55)
	elif _kohde_l == "kansi":
		noj = maxf(noj, 0.35)
	var n := _vaimennus(_noj, _noj_v, noj, 17.0, delta)
	var k := _vaimennus(_kie, _kie_v, kie, 19.0, delta)
	_noj = n.x
	_noj_v = n.y
	_kie = k.x
	_kie_v = k.y
	asetu(_noj, _kie)


## Kriittisesti vaimennettu jousi (x = paikka, y = nopeus): selkä lähtee liikkeelle ja pysähtyy pehmeästi, ruutunopeudesta riippumatta.
static func _vaimennus(x: float, nopeus: float, kohde: float, w: float, delta: float) -> Vector2:
	var y := x - kohde
	var c := (nopeus + w * y) * delta
	var e := exp(-w * delta)
	return Vector2(kohde + (y + c) * e, (nopeus - w * c) * e)


## Vartalon asento: nojaus eteen ja kierto vasemmalle, 0..1. Pää katsoo yhä kamiinaan.
func asetu(nojaus: float, kierto: float) -> void:
	hahmo.set_override("spine_01", Vector3.RIGHT, -NOJAUS * 0.55 * nojaus)
	hahmo.set_override("spine_02", Vector3.RIGHT, -NOJAUS * 0.45 * nojaus)
	hahmo.set_override("spine_03", Vector3.UP, KIERTO * kierto)
	hahmo.set_override("Head", Vector3.RIGHT, NOJAUS * 0.5 * nojaus)


static func _vali(a: Transform3D, b: Transform3D, u: float) -> Transform3D:
	return Transform3D(Basis(a.basis.orthonormalized().get_rotation_quaternion().slerp(b.basis.orthonormalized().get_rotation_quaternion(), u)), a.origin.lerp(b.origin, u))


# --- Liike nivelkulmissa --------------------------------------------------------------------------------------------
# Kun käsi vietiin IK:lla paikasta toiseen, välille osui asentoja, joista nivelraja heitti käden 10 cm sivuun. Siksi jokainen
# avainasento ratkaistaan kerran nivelkulmiksi (kuten pingis_pelaaja.gd) ja IK tarkentaa käden vain kosketuksissa.

func _nivelet(lr: String) -> Array:
	var out := []
	for luu: String in ["upperarm", "lowerarm", "hand"]:
		out.append(hahmo.skeleton.get_bone_pose_rotation(hahmo.skeleton.find_bone(luu + lr)))
	return out


## Käden asento ja kyynärpään paikka hahmon avaruudessa, kun käsivarren nivelkulmat ovat q ja vartalo nykyisessä asennossaan.
func _suoraan(lr: String, q: Array) -> Array:
	var sk: Skeleton3D = hahmo.skeleton
	var g := sk.get_bone_global_pose(sk.get_bone_parent(sk.find_bone("upperarm" + lr)))
	var kyynarpaa := Vector3.ZERO
	for n in 3:
		g = g * Transform3D(Basis(q[n] as Quaternion), sk.get_bone_rest(sk.find_bone(["upperarm", "lowerarm", "hand"][n] + lr)).origin)
		if n == 1:
			kyynarpaa = g.origin
	var m: Transform3D = hahmo.model.transform * sk.transform
	g = m * g
	return [Transform3D(g.basis.orthonormalized(), g.origin), m * kyynarpaa]


## Käsi radan kohtaan: nivelkulmat ja niiden päälle IK:lla se pieni ero, jonka selän liike jättää avainasentoon.
func _vie(lr: String, r: Array) -> void:
	var nyt := _suoraan(lr, r[0])
	var k: Transform3D = nyt[0]
	var w: float = r[2]
	if w > 0.0:
		var avain: Transform3D = _suoraan(lr, r[3])[0] if r[3] != r[0] else k
		var kohde: Transform3D = r[1]
		var ero := (kohde.basis.orthonormalized() * avain.basis.transposed()).get_rotation_quaternion()
		k = Transform3D(Basis(Quaternion.IDENTITY.slerp(ero, w)) * k.basis, k.origin + (kohde.origin - avain.origin) * w)
	_k[lr] = k
	hahmo.set_joint_pose("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, r[0])
	hahmo.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, k.origin, nyt[1])
	hahmo.set_ik_orient("arm" + lr, k.basis, 1.0)


## Käsivarren nivelkulmat, kun käsi on asennossa k ja vartalo nojaa ja kiertyy annetun verran.
func _ratkaise(lr: String, k: Transform3D, nojaus: float, kierto: float, ulos := 0.0) -> Array:
	asetu(nojaus, kierto)
	hahmo.clear_joint_pose("arm" + lr)
	for i in 2:  # olkapää siirtyy nojauksen mukana: toinen kierros käyttää sen uutta paikkaa
		hahmo.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, k.origin, _kyynar(lr, ulos))
		hahmo.set_ik_orient("arm" + lr, k.basis, 1.0)
		hahmo.refresh_pose()
	var out := _nivelet(lr)
	asetu(_noj, _kie)
	hahmo.refresh_pose()  # selkä takaisin tämän hetken asentoon: _suoraan lukee olkapään paikan luurangosta
	return out


func _avain(nimi: String, k: Transform3D, nojaus: float, kierto: float, koskee := true) -> void:
	_avaimet[nimi] = [k, _ratkaise("_r", k, nojaus, kierto, 0.5 if nimi == "lepo" else 0.0), koskee]


## Avainkuvat [aika, avainasento, laji] yhteen: [nivelkulmat, kohde, tarkennuksen paino, kohteen nivelkulmat]. Laji: "" pysähdys, "kautta" käsi kaartaa
## pisteen läpi (Hermite), "suora" käsi kulkee edellisestä avaimesta suoraa linjaa (työntö, raapaisu, paikallaan pito).
## Muuten IK tarkentaa käden vähitellen kohteeseen matkan loppua kohti; lähtö tapahtuu nivelkulmista (ks. _aja_r).
static func _rata(avaimet: Array, t: float) -> Array:
	for i in range(1, avaimet.size()):
		if t >= float(avaimet[i][0]):
			continue
		var a: Array = avaimet[i - 1]
		var b: Array = avaimet[i]
		var dt := float(b[0]) - float(a[0])
		var u := clampf((t - float(a[0])) / dt, 0.0, 1.0)
		var va := String(a[2]) == "kautta"
		var vb := String(b[2]) == "kautta"
		var kulmat := []
		for n in 3:
			var qa := _raaka(a[1][1][n], b[1][1][n])
			var qb := _raaka(b[1][1][n], b[1][1][n])
			var ma := _nopeus(avaimet, i - 1, n, b[1][1][n]) * dt if va else Vector4.ZERO
			var mb := _nopeus(avaimet, i, n, b[1][1][n]) * dt if vb else Vector4.ZERO
			var u2 := u * u
			var u3 := u2 * u
			var r := qa * (2.0 * u3 - 3.0 * u2 + 1.0) + ma * (u3 - 2.0 * u2 + u) + qb * (3.0 * u2 - 2.0 * u3) + mb * (u3 - u2)
			kulmat.append(Quaternion(r.x, r.y, r.z, r.w).normalized())
		if String(b[2]) == "suora":
			return [kulmat, _vali(a[1][0], b[1][0], smoothstep(0.0, 1.0, u)), 1.0, kulmat]
		return [kulmat, b[1][0], smoothstep(0.0, 1.0, u) if b[1][2] else 0.0, b[1][1]]
	var l: Array = avaimet[-1][1]
	return [l[1], l[0], 1.0 if l[2] else 0.0, l[1]]


static func _raaka(q: Quaternion, vrt: Quaternion) -> Vector4:
	return Vector4(q.x, q.y, q.z, q.w) * (-1.0 if q.dot(vrt) < 0.0 else 1.0)


static func _nopeus(avaimet: Array, i: int, n: int, vrt: Quaternion) -> Vector4:
	return (_raaka(avaimet[i + 1][1][1][n], vrt) - _raaka(avaimet[i - 1][1][1][n], vrt)) / (float(avaimet[i + 1][0]) - float(avaimet[i - 1][0]))


## Oikean käden avainasennot. Nojaus ja kierto ovat ne, jotka vartalolla on kyseisellä hetkellä (_nojaa).
func _ratkaise_avaimet() -> void:
	_avain("lepo", _lepo["_r"], 0.0, 0.0)
	for laji: String in ["halko", "pilke"]:
		var mitat: Array = PILKE if laji == "pilke" else HALKO
		var haku := PUULAATIKKO + Vector3(0.09 if laji == "pilke" else 0.0, 0.46, 0.0)
		var ala := _asento("_r", laji, "luukku", luukku, -0.115)
		_avain(laji + " haku", _asento("_r", laji, "laatikko", haku, 0.0), 0.0, 0.0)
		_avain(laji + " matka", _asento("_r", laji, "matkalla", Vector3(-0.17, 0.78, 0.98), 0.0), 0.6, 0.85, false)
		_avain(laji + " yllä", _asento("_r", laji, "luukku", luukku, -(float(mitat[1]) - 0.055 + 0.03)), 0.8, 1.0)
		_avain(laji + " luukulla", ala, 0.8, 1.0)
		_avain(laji + " pois", _pois_luukulta(ala), 0.3, 0.3, false)
	var pinta: Vector3 = RASIA + (ASENNOT["rasia"][1] as Vector3).normalized() * 0.034  # raapaisupinta rasian yläkyljessä
	var pit: Vector3 = (ASENNOT["rasia"][0] as Vector3).normalized() * 0.021
	var syt := luukku + Vector3(0.0, 0.018, 0.03)  # sytykkeen reuna kameran puolella
	_avain("raapaisu a", _asento("_r", "tikku", "raapaisu", pinta - pit, -TIKKU_OTE), 0.2, 0.0)
	_avain("raapaisu b", _asento("_r", "tikku", "raapaisu", pinta + pit, -TIKKU_OTE), 0.2, 0.0)
	_avain("tikku yllä", _asento("_r", "tikku", "tikku", syt + Vector3(0, 0.08, 0), -TIKKU_OTE), 0.4, 1.0)
	var perilla := _asento("_r", "tikku", "tikku", syt, -TIKKU_OTE)
	_avain("tikku perillä", perilla, 0.4, 1.0)
	_avain("tikku pois", _pois_luukulta(perilla), 0.25, 0.3, false)


## Luukulta pois: ensin ylös ja istujaa kohti, ettei käsi oikaise kamiinan kyljen läpi.
func _pois_luukulta(k: Transform3D) -> Transform3D:
	var out := _vali(k, _lepo["_r"], 0.4)
	out.origin = k.origin + Vector3(0.02, 0.09, 0.19)  # hahmon avaruus: +Z = taakse
	return out


# --- Oikea käsi: puu ja tikku ---------------------------------------------------------------------------------------

## Rata oikealle kädelle. Kosketuksesta lähdettäessä liike alkaa niistä nivelkulmista, joissa käsi oikeasti on.
func _aja_r(rata: Array, t: float) -> void:
	for i in range(1, rata.size()):
		if t < float(rata[i][0]):
			if String(rata[i][2]) == "suora":
				_irti = []
			elif i > 1 and rata[i - 1][1][2]:
				if _irti.is_empty():
					_irti = _nyt["_r"]
				rata[i - 1][1] = [rata[i - 1][1][0], _irti, false]
			break
	_rata_nyt["_r"] = _rata(rata, t)


func _oikea(delta: float) -> void:
	if _tyo == "":
		if _jono.is_empty():
			_aja_r([[0.0, _avaimet["lepo"], ""]], 0.0)
			return
		_tyo = _jono.pop_front()
		_alku = [_k["_r"], _nyt["_r"], false]
		_irti = []
		_jatko = (_k["_r"] as Transform3D).origin.distance_to((_lepo["_r"] as Transform3D).origin) > 0.3
		_tyo_t = -JATKO if _jatko and _tyo != "tikku" else 0.0
	var ennen := _tyo_t
	_tyo_t += delta * (1.0 if _jono.is_empty() else 1.2)  # odottavat työt nopeuttavat
	if _tyo == "tikku":
		_tikku(ennen)
	else:
		_puu(ennen)


func _puu(ennen: float) -> void:
	var laji := "pilke" if _tyo == "pilke" else "halko"
	var mitat: Array = PILKE if laji == "pilke" else HALKO
	var at: float = float(mitat[1]) / 2.0 - 0.055  # ote puun yläpäästä
	var a := func(nimi: String) -> Array: return _avaimet[laji + " " + nimi]
	var rata := [[0.0, _alku, ""], [0.30, a.call("haku"), ""], [0.36, a.call("haku"), "suora"], [0.55, a.call("matka"), "kautta"], [0.80, a.call("yllä"), ""],
		[PUU_IRTI, a.call("luukulla"), "suora"], [PUU_IRTI + 0.06, a.call("luukulla"), "suora"], [PUU_IRTI + 0.26, a.call("pois"), "kautta"], [PUUN_KESTO, _avaimet["lepo"], ""]]
	if _jatko:  # käsi on vielä luukulla: samaa kaarta takaisin
		rata[0][0] = -JATKO
		rata.insert(1, [0.02, a.call("matka"), "kautta"])
	_aja_r(rata, _tyo_t)
	if ennen < 0.33 and _tyo_t >= 0.33:
		_esine_r = _tee_puu(_tyo)
		_ota("_r", laji, _esine_r, at)
	if ennen < PUU_IRTI and _tyo_t >= PUU_IRTI:
		if _esine_r != null:
			var tf := global_transform.affine_inverse() * _esine_r.global_transform
			var puu: Node3D = Ote.release(hahmo, "_r", true)
			_esine_r = null
			if _liukuva != null:
				_liukuva.queue_free()
			_liukuva = puu
			_liuku_t = 0.0
			add_child(puu)
			puu.transform = tf
		_rento("_r")
		putosi.emit(_tyo)
	if _tyo_t >= (PUUN_KESTO if _jono.is_empty() else PUU_IRTI + 0.08):
		_tyo = ""


func _tikku(ennen: float) -> void:
	var a := _avaimet
	_aja_r([[0.0, _alku, ""], [0.30, a["raapaisu a"], ""], [0.36, a["raapaisu a"], "suora"], [0.46, a["raapaisu b"], "suora"], [0.86, a["tikku yllä"], ""],
		[TIKKU_PERILLA, a["tikku perillä"], "suora"], [TIKKU_PERILLA + 0.18, a["tikku perillä"], "suora"], [TIKKU_PERILLA + 0.38, a["tikku pois"], "kautta"],
		[TIKUN_KESTO, a["lepo"], ""]], _tyo_t)
	if ennen < 0.06 and _tyo_t >= 0.06:
		_esine_r = _tee_tikku()
		_ota("_r", "tikku", _esine_r)
	if ennen < 0.42 and _tyo_t >= 0.42 and _liekki != null:
		_liekki.visible = true
		raapaisi.emit()
	if ennen < TIKKU_PERILLA + 0.08 and _tyo_t >= TIKKU_PERILLA + 0.08:
		tikku_sytykkeessa.emit()
	if ennen < TIKKU_PERILLA + 0.18 and _tyo_t >= TIKKU_PERILLA + 0.18:  # palava tikku jää sytykkeen sekaan
		_liekki = null
		_esine_r = null
		_pois("_r")
		_rento("_r")
	if _tyo_t >= TIKUN_KESTO:
		_tyo = ""


# --- Vasen käsi: rasia, koukku, kansi ja venttiili ------------------------------------------------------------------

func _asento_l(kohde: String) -> Transform3D:
	match kohde:
		"kansi":
			return _asento("_l", "koukku", "kansi", kahva.call(), KOUKKU_L)
		"venttiili":
			return _asento("_l", "koukku", "venttiili", siipi.call(), KOUKKU_L)
		"raapaisu":
			return _asento("_l", "rasia", "rasia", RASIA, 0.0)
	if _esine_l == "rasia" and kohde == "lepo":  # odottaa sylissä, nousee raapaistaessa
		return _asento("_l", "rasia", "rasia", RASIA + Vector3(-0.03, -0.12, 0.01), 0.0)
	# Koukun lepo ja esineen vaihto: vasemman reiden vieressä, kameralta piilossa.
	return _asento("_l", "koukku", "koukku lepää", KOUKKU_LEPO, 0.0)


func _vasen(delta: float, auki: bool, ilma: float) -> void:
	var tavoite := 1.0 if auki or (_tyo in ["koivu", "mänty", "pilke"] and _tyo_t < PUU_IRTI + 0.12) or not _jono.is_empty() else 0.0
	var kohde := "lepo"
	if absf(kansi - tavoite) > 0.001 or (kansi > 0.0 and not auki):
		kohde = "kansi" if _esine_l == "koukku" else "vaihto"
	elif auki and _esine_l != "rasia":
		kohde = "vaihto"
	elif not auki and _esine_l != "koukku":
		kohde = "vaihto"
	elif _veto_t > 0.0 and _esine_l == "koukku":
		kohde = "venttiili"
	elif _tyo == "tikku" and _esine_l == "rasia":
		kohde = "raapaisu"
	if kohde != _kohde_l:
		_kohde_l = kohde
		_kautta_l = _venttiililla or kohde == "venttiili"  # venttiilille ja sieltä pois: vasemman polven yli
		_venttiililla = kohde == "venttiili"
		_alku_l = [_k["_l"], _nyt["_l"], false]
		var k := _asento_l(kohde)
		_loppu_l = [k, _ratkaise("_l", k, {"kansi": 0.35, "venttiili": 0.55, "raapaisu": 0.2}.get(kohde, _noj), _kie if kohde == "kansi" else 0.0, 1.0 if kohde == "venttiili" else 0.0), kohde in ["kansi", "venttiili", "raapaisu"]]
		_u_l = 0.0
	_u_l = minf(1.0, _u_l + delta / (1.4 if _kautta_l else 1.0) / float({"kansi": 0.34, "venttiili": 0.36, "vaihto": 0.30, "lepo": 0.40, "raapaisu": 0.28}[kohde]))
	match kohde:
		"kansi":
			if _u_l >= 1.0:
				var ennen := kansi
				kansi = move_toward(kansi, tavoite, delta * 5.0)
				if ennen != kansi and kansi in [0.0, 1.0]:
					kolahti.emit()
		"venttiili":
			if _u_l >= 1.0:
				kiekko = move_toward(kiekko, ilma, delta * 1.6)
		"vaihto":
			if _u_l >= 1.0:
				_esine_l = "rasia" if _esine_l == "koukku" else "koukku"
				_ota("_l", _esine_l, _tee_rasia() if _esine_l == "rasia" else _tee_koukku())
	if _loppu_l[2]:
		_loppu_l[0] = _asento_l(kohde)  # kahva ja siipi liikkuvat koukun mukana
	var rata := [[0.0, _alku_l, ""], [1.0, _loppu_l, ""]]
	if _kautta_l:
		rata.insert(1, [0.5, _avaimet["polven yli"], "kautta"])
	_rata_nyt["_l"] = _rata(rata, _u_l)


# --- Esineet --------------------------------------------------------------------------------------------------------

func _tee_puu(laji: String) -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	var s := randi() % 40
	if laji == "pilke":
		mi.mesh = Teltta.halko(0.030, PILKE[1], 62.0, 70 + s)
		mi.material_override = Puupinta.koivu(0.030, 70 + s)
		mi.position = Vector3(-0.017, 0, 0)  # neljännes: poikkileikkauksen keskikohta akselille
	else:
		mi.mesh = Teltta.halko(HALKO[0], HALKO[1], 0.0, 70 + s)
		mi.material_override = Puupinta.manty(HALKO[0], 70 + s) if laji == "mänty" else Puupinta.koivu(HALKO[0], 70 + s)
	n.add_child(mi)
	return n


func _tee_koukku() -> Node3D:
	var n := Node3D.new()
	Teltta.hiilikoukku(n, KOUKKU_R, KOUKKU_L)
	return n


func _tee_rasia() -> Node3D:
	var n := Node3D.new()
	Teltta.tikkurasia(n)
	return n


## Tulitikku: raapaisupää -Y-suunnassa, liekki päässä (näkyy raapaisun jälkeen).
func _tee_tikku() -> Node3D:
	var n := Node3D.new()
	_liekki = Teltta.tulitikku(n, TIKKU_R, TIKKU_L, TIKKU_OTE)
	_liekki.visible = false
	return n
