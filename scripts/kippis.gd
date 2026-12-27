extends Node3D
## Kippis: isäntä ojentaa pelaajalle kaljan kaulasta, pullot kilahtavat yhteen ja kumpikin juo pullonsa tyhjäksi
## (tikkakisan kaljat, darts_game.gd). Oma solmu lasketaan maan pintaan hahmojen väliin; kamera katsoo suunnasta -Z, joten
## taulu jää hahmojen väliin taustalle. Pelaaja on puolella +X ja isäntä puolella -X, kasvot toisiinsa.
## Asento lasketaan suoraan ajasta (aseta), joten testi voi kuvata minkä hetken tahansa.

signal aani(nimi: String)  # "kilahdus" pullojen osuessa ja "kulaus" juonnin alkaessa

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Ote := preload("res://scripts/ote.gd")
const Juomat := preload("res://scripts/juomat.gd")

const LAJI := "pullo:kontio"
const VALI := 0.84  # hahmojen juurien väli (m)
## Hahmot kääntyvät tämän verran kameraan päin (rad), jotta kasvot näkyvät. Pelaaja vähemmän: kääntyessä hänen oikea olkansa
## siirtyy taakse, eikä käsi yltäisi pulloon.
const KAMERAAN := {1.0: 0.26, -1.0: 0.42}
const KESTO := 3.8
const VAIHTO := 0.82  # tarjottu pullo siirtyy pelaajan käteen
const KILAUS := 1.45
const NOSTO := [1.60, 2.14]  # pullo huulille
const JUO := [2.08, 3.06]
const LASKU := [3.02, 3.6]
const KESKI := 0.07  # pullon akselin kohta, jolla sitä kuljetetaan (m pohjasta)
const KAULA := 0.168  # isäntä pitää tarjottua pulloa kaulasta peukalolla ja etusormella: runko jää pelaajan kädelle
const KAULA_R := 0.0148
const TARJOUS := Vector3(0.10, 1.14, -0.14)  # pullo vaihtaa kättä (KESKI-kohta)
## Pullot kilahtavat kaulan päästä (KOSKETUS-kohta), kallistettuina toisiaan kohti: pystyssä rungot osuisivat vasta, kun sormet
## olisivat jo toistensa sisällä.
const KILAHDUS := Vector3(0.05, 1.40, -0.03)
const KOSKETUS := 0.186
const KOSKETUS_R := 0.014
const KALLISTUS := 0.36
const PULLO_R := 0.033

var pelaaja: Node3D
var isanta: Node3D
var oma: Node3D  # pelaajan pullo
var isannan: Node3D  # isännän oma pullo
var tarjottu: Node3D
var _suu := {}  # hahmo -> suun paikka pään luun avaruudessa
var _otteet := {}  # [hahmo, käsi] -> {"sormet": kierrot, "kanta": pullon kehys käden luussa}
var _paikka := {}  # hahmo -> perusmuunnos
var _t0 := 0.0


## maa: Callable(x, z) -> y tämän solmun avaruudessa.
func rakenna(isannan_asu: Dictionary, maa: Callable) -> void:
	pelaaja = Looks.make(self, Looks.player())
	isanta = Looks.make(self, isannan_asu)
	for ch: Node3D in [pelaaja, isanta]:
		var s := 1.0 if ch == pelaaja else -1.0
		var p := Vector3(s * VALI / 2.0, 0, 0)
		p.y = maa.call(p.x, p.z)
		_paikka[ch] = Transform3D(Basis(Vector3.UP, B.yaw_to(Vector3(-s * cos(KAMERAAN[s]), 0, -sin(KAMERAAN[s])))), p)
		ch.transform = _paikka[ch]
		ch.play("Idle", 0.0)
		ch.lapimenot = false  # automaattinen korjaus siirtäisi kyynärpäätä kesken liikkeen; radat on tarkistettu (testi kippis.gd)
		ch.refresh_pose()
		var paa: Vector3 = ch.to_global(ch.bone_position("Head"))
		_suu[ch] = _paa(ch).affine_inverse() * (paa - ch.global_basis.z * 0.118 + Vector3(0, -0.045, 0))
	oma = Juomat.tee(LAJI, {"auki": true, "taso": 1.0, "seg": 32})
	isannan = Juomat.tee(LAJI, {"auki": true, "taso": 1.0, "seg": 32})
	tarjottu = Juomat.tee(LAJI, {"auki": true, "taso": 1.0, "seg": 32})
	var pysty := {"pysty": 1.0}
	Ote.hold(pelaaja, "_r", oma, PULLO_R, Juomat.ote(LAJI) - Vector3(0, 0.018, 0), pysty)  # isännän sormet ovat kaulalla
	Ote.hold(isanta, "_r", isannan, PULLO_R, Juomat.ote(LAJI), pysty)
	_kaulasta()
	for a: Array in [[pelaaja, "_r"], [isanta, "_r"]]:
		# Käden asento lasketaan itse (_vie), ei automaattisella pystytyksellä: se vaihtaa juodessa ranteen taivutussuuntaa
		# kesken liikkeen, ja käsi hyppäisi.
		var g: Array = a[0]._grip[a[1]]
		_otteet[a] = {"sormet": (g[0] as Dictionary).duplicate(), "kanta": _kanta(g[1].up, g[1].f)}
		a[0].set_grip(a[1], _otteet[a].sormet, {})
	# Pullo ei saa pyörähtää vaihdossa: tarjotun pullon etiketti samaan suuntaan kuin pelaajan kädessä.
	for i in 3:
		aseta(VAIHTO, 0.0, 0.0)
	var mista := _pullon_kanta(isanta, "_l", tarjottu)
	var ero := (mista.inverse() * _pullon_kanta(pelaaja, "_r", oma)).get_rotation_quaternion()
	tarjottu.transform.basis *= Basis(Vector3.UP, 2.0 * atan2(ero.y, ero.w))


func _pullon_kanta(ch: Node3D, lr: String, pullo: Node3D) -> Basis:
	var sk: Skeleton3D = ch.skeleton
	return ((sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand" + lr))).basis * pullo.transform.basis).orthonormalized()


static func _kanta(up: Vector3, f: Vector3) -> Basis:
	up = up.normalized()
	f = (f - up * up.dot(f)).normalized()
	return Basis(up, f, up.cross(f)).transposed()


## Tarjottu pullo roikkuu isännän vasemmassa kädessä kaulastaan peukalon ja etusormen välissä, kämmen alaspäin.
func _kaulasta() -> void:
	var g := Ote.pinch_fit(isanta, "_l", KAULA_R, {"kallistus": 0.35, "muut": {"middle": [1.15, 0.7, 0.3], "ring": [1.1, 0.8, 0.35], "pinky": [1.0, 0.8, 0.35]}})
	var ba := BoneAttachment3D.new()
	ba.bone_name = "hand_l"
	ba.name = "Ote_l"
	(isanta.skeleton as Skeleton3D).add_child(ba)
	tarjottu.transform = Transform3D(g.obj_basis, g.center - (g.obj_basis as Basis) * Vector3(0, KAULA, 0))
	ba.add_child(tarjottu)
	_otteet[[isanta, "_l"]] = {"sormet": g.rots, "kanta": _kanta(g.up_axis, g.f)}
	isanta.set_grip("_l", g.rots, {})


## Uusi kierros: pullot täynnä ja tarjottu pullo isännän vasemmassa kädessä.
func alusta() -> void:
	for p: Node3D in [oma, isannan, tarjottu]:
		Juomat.aseta_taso(p, 1.0)
	_t0 = 0.0
	aseta(0.0, 0.0, 0.0)


func _paa(ch: Node3D) -> Transform3D:
	var sk: Skeleton3D = ch.skeleton
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head"))


static func _s(a: float, b: float, t: float) -> float:
	return smoothstep(a, b, t)


## Asento hetkellä t (0..KESTO). humala 0..1 huojuttaa pelaajaa ja isannan_humala isäntää (alle 0 = sama kuin pelaajalla),
## kello = juokseva aika huojuntaan (ei pysähdy kaljojen väliin).
func aseta(t: float, humala: float, kello: float, isannan_humala := -1.0) -> void:
	if _t0 < KILAUS and t >= KILAUS:
		aani.emit("kilahdus")
	if _t0 < JUO[0] + 0.05 and t >= JUO[0] + 0.05:
		aani.emit("kulaus")
	_t0 = t
	oma.visible = t >= VAIHTO
	tarjottu.visible = t < VAIHTO
	for ch: Node3D in [pelaaja, isanta]:
		_hahmo(ch, t if ch == pelaaja else t - 0.07 * _s(KILAUS, NOSTO[1], t),
			humala if ch == pelaaja or isannan_humala < 0.0 else isannan_humala, kello + (0.0 if ch == pelaaja else 1.9))
	_vasen(t)


func _hahmo(ch: Node3D, t: float, humala: float, kello: float) -> void:
	var on_pelaaja := ch == pelaaja
	var huuli := _s(NOSTO[0], NOSTO[1], t) * (1.0 - _s(LASKU[0], LASKU[1], t))
	var juotu := _s(JUO[0] + 0.08, JUO[1], t)
	var nojaus := huuli * lerpf(0.35, 1.0, juotu)
	# Huojunta jalkapohjien ympäri: selvänä paino vaihtuu tuskin näkyvästi.
	var kulma := Vector2(sin(kello * 1.35), sin(kello * 0.93 + 1.1)) * 0.055 * humala
	var tr: Transform3D = _paikka[ch]
	ch.transform = Transform3D(tr.basis * Basis(Vector3.RIGHT, kulma.x) * Basis(Vector3.BACK, kulma.y), tr.origin)
	ch.set_override("neck_01", Vector3.RIGHT, nojaus * 0.30)
	# Kurotus tarjotulle pullolle ja kilahdukseen kumartaa ylävartaloa hieman, juodessa se nojaa taakse.
	var kurotus := _s(0.15, 0.6, t) * (1.0 - _s(NOSTO[0], NOSTO[1], t)) if on_pelaaja else _s(0.9, KILAUS, t) * (1.0 - _s(NOSTO[0], NOSTO[1], t))
	ch.set_override("spine_02", Vector3.RIGHT, nojaus * 0.10 - 0.09 * kurotus - 0.05 * humala * sin(kello * 0.7))
	ch.refresh_pose()
	var gb := (global_basis * tr.basis).orthonormalized()  # ilman huojuntaa: kädet kohtaavat samassa asennossa humalassakin
	var eteen := -gb.z
	var oikea := gb.x
	var olka: Vector3 = ch.to_global(ch.bone_position("upperarm_r"))
	# Lepo: pullo vatsan edessä. Juotua (alas; vaihto huulilla, jolloin se ei näy) kyynärpää jää ulommas ja sormet osoittavat
	# kyynärvarren suuntaan vasemmalle: muuten nivelraja kiertää kyynärpään takin kyljen sisään.
	var alas := t > LASKU[0]
	var lepo := ch.global_position + eteen * (0.41 if alas else 0.35) + oikea * (0.34 if alas else 0.24) + Vector3(0, 1.13, 0)
	var p := lepo
	var puoli := 1.0 if on_pelaaja else -1.0
	var kilahdus := to_global(KILAHDUS + Vector3((KOSKETUS_R + 0.0002) * puoli, 0, 0))
	var kohti := (global_basis * Vector3(-puoli, 0, 0)).normalized()  # toisen luo
	var k := _s(0.98, KILAUS, t) * (1.0 - _s(NOSTO[0], NOSTO[1], t))
	if on_pelaaja:
		p = lepo.lerp(to_global(TARJOUS), _s(0.12, 0.62, t))
		p += oikea * 0.06 * _s(0.1, 0.4, t) * (1.0 - _s(0.5, 0.74, t))  # kämmen painuu pullon kylkeen sivulta, ei sormet edellä
	if t > 0.98 and t < JUO[0]:  # huulilta (JUO) alkaen lähtöpiste on lepo: huuli = 1, joten vaihto ei näy
		p = (to_global(TARJOUS) if on_pelaaja else lepo).lerp(kilahdus, k if t < KILAUS else 1.0)
	if t > KILAUS and t < KILAUS + 0.16:  # pieni kimmahdus osumasta
		p -= kohti * 0.012 * sin((t - KILAUS) / 0.16 * PI)
	var pullo := oma if on_pelaaja else isannan
	# Huulilla suu on pullon suulla; pullo kallistuu yli vaakatason sitä mukaa kuin se tyhjenee.
	var kallistus := huuli * lerpf(0.95, 1.72, juotu)
	var suu: Vector3 = _paa(ch) * (_suu[ch] as Vector3)
	var ylos := (Vector3.UP * cos(kallistus) - eteen * sin(kallistus) + kohti * tan(KALLISTUS) * k).normalized()
	p = p.lerp(suu, huuli)
	if alas:
		p += (eteen + oikea) * 0.05 * sin(huuli * PI)
	var y := lerpf(lerpf(KESKI, KOSKETUS, _s(0.98, KILAUS, t) if t < JUO[0] else 0.0), Juomat.korkeus(LAJI), huuli)
	var napa := olka + oikea * lerpf(0.6 if alas else 0.42, 0.6, huuli) + Vector3(0, lerpf(-0.45, lerpf(-0.3, -0.12, juotu), huuli), 0) - eteen * lerpf(0.0 if alas else 0.2, 0.0, huuli)
	if on_pelaaja and t < 1.0:  # sormet sulkeutuvat pullon ympärille, kun käsi on perillä
		ch.set_grip("_r", Ote.osittain(ch, _otteet[[ch, "_r"]].sormet, lerpf(0.2, 1.0, _s(0.6, VAIHTO, t)), lerpf(0.6, 1.0, _s(0.6, VAIHTO, t))))
	# Sormien suunta pullon poikki: levossa eteen, huulilla ylös ja vasemmalle kuten kyynärvarsi, joten ranne pysyy suorana.
	var sormet := (eteen - oikea * (1.0 if alas else (0.65 if on_pelaaja else 0.25))).lerp(Vector3.UP * 0.8 - oikea * 0.6, huuli)
	_vie(ch, "_r", pullo, y, p, ylos, sormet, napa, 1.0)
	if juotu > 0.97:
		Juomat.aseta_taso(pullo, 0.0)  # tyhjä: kallistettuna pohjalle jäisi lampare
	else:
		Juomat.aseta_kallistettu(pullo, 1.0 - juotu, kallistus)


## Isännän vasen käsi: tarjoaa pullon kaulasta, avautuu ja palaa kyljelle.
func _vasen(t: float) -> void:
	var ch := isanta
	var gb := (global_basis * (_paikka[ch] as Transform3D).basis).orthonormalized()
	var eteen := -gb.z
	var vasen := -gb.x
	var olka: Vector3 = ch.to_global(ch.bone_position("upperarm_l"))
	var alku := ch.global_position + eteen * 0.3 + vasen * 0.2 + Vector3(0, 0.98, 0)
	var pois := _s(0.92, 1.6, t)
	var p := alku.lerp(to_global(TARJOUS), _s(0.0, 0.55, t))
	p = p.lerp(alku + Vector3(0, -0.12, 0), pois) + Vector3(0, 0.05 * sin(pois * PI), 0)
	ch.set_grip("_l", Ote.osittain(ch, _otteet[[ch, "_l"]].sormet, 1.0 - 0.75 * _s(VAIHTO, 0.95, t)))
	_vie(ch, "_l", tarjottu, KESKI, p, Vector3.UP, eteen - vasen * 0.25, olka + vasen * 0.25 + Vector3(0, -0.45, 0) - eteen * 0.15, 1.0 - _s(1.2, 2.1, t))


## Käsi niin, että pullon akselin kohta y on maailman pisteessä p, pullon yläsuunta on ylos ja sormet osoittavat pullon poikki
## suuntaan sormet. Suunta annetaan eikä sitä haeta kyynärvarresta: haku jäi heilumaan, kun kyynärvarsi kulki pullon suuntaisena.
func _vie(ch: Node3D, lr: String, pullo: Node3D, y: float, p: Vector3, ylos: Vector3, sormet: Vector3, napa: Vector3, w: float) -> void:
	var sk: Skeleton3D = ch.skeleton
	var hi := sk.find_bone("hand" + lr)
	var inv := ch.global_basis.orthonormalized().inverse()
	var up := inv * ylos
	var f := inv * sormet
	f = (f - up * up.dot(f)).normalized()
	var asento := Basis(up, f, up.cross(f)) * (_otteet[[ch, lr]].kanta as Basis)
	for k in 3:
		var hg: Transform3D = sk.global_transform * sk.get_bone_global_pose(hi)
		var ero := hg * (pullo.transform * Vector3(0, y, 0)) - hg.origin
		ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, ch.to_local(p - ero), ch.to_local(napa))
		ch.set_ik_orient("arm" + lr, asento, 1.0)
		ch.set_ik_weight("arm" + lr, w)
		ch.refresh_pose()


## Loppukuvaan: kädet tyhjiksi ja asennot vapaiksi (Riemu ohjaa käsiä).
func vapauta() -> void:
	for a: Array in [[pelaaja, "_r"], [isanta, "_r"], [isanta, "_l"]]:
		Ote.release(a[0], a[1])
		a[0].clear_ik_chain("arm" + a[1])
	for ch: Node3D in [pelaaja, isanta]:
		ch.clear_overrides()
		ch.lapimenot = true
		ch.transform = _paikka[ch]


## Pullon kohta y akselilla maailmassa (testi mittaa kosketukset).
func pullon_kohta(ch: Node3D, lr: String, pullo: Node3D, y: float) -> Vector3:
	var sk: Skeleton3D = ch.skeleton
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand" + lr)) * (pullo.transform * Vector3(0, y, 0))
