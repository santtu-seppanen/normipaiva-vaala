extends Node3D
## Isäntä ja emäntä pirtissä EU-lomaketta täytettäessä (eu_lomake_game.gd). Solmu on pirtin juuren lapsi, ja kaikki paikat ovat pirtin
## kehyksessä (pirtti.gd: pöytä origossa, takaseinä -Z). Isäntä istuu pöydän takana kasvot +Z:aan, kuulakärkikynä oikeassa kädessä ja
## lukulasit otsalla. Emäntä seisoo hellan edessä. Peli antaa tilan ja lomakkeen paikan (arkki), kädet seuraavat:
##   "odottaa"     – kynä kädessä, vasen kämmen pöydällä
##   "lukee"       – vasen käsi pitää lomakkeen reunasta
##   "kirjoittaa"  – vasen kämmen lomakkeen päällä, kynän kärki kohdassa karki
##   "kuoreen"     – kynä pöydällä, oikea kämmen työntää kuoren lomakkeen päälle, vasen pitää lomaketta
##   "valmis"      – kuori on kiinni, vasen kämmen sen päällä

const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Ote := preload("res://scripts/ote.gd")
const Poyta := preload("res://scripts/eu_poyta.gd")
const Halli := preload("res://scripts/bingohalli.gd")

const ISTUJA := Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1))  # istujan kehys: +X hänen oikealleen, +Z häneen päin
const SUORAT := {"middle": [0.3, 0.35, 0.15], "ring": [0.4, 0.45, 0.2], "pinky": [0.5, 0.5, 0.25]}
const TAKANA := {"middle": [0.30, 0.30, 0.12], "ring": [0.28, 0.28, 0.12], "pinky": [0.28, 0.28, 0.12]}  # paperin takana sen suuntaisina
const LOYSA := {"middle": [0.75, 0.6, 0.3], "ring": [0.9, 0.75, 0.35], "pinky": [0.95, 0.8, 0.4]}
## malli -> [säde, kohta esineessä, etusormi, muut sormet, kierto 1/24, kääntö, kallistus, kyynärpää hahmon kehyksessä (oikea; vasen peilataan)]
var OTTEET := {
	"kyna": [0.0052, Vector3(0, 0.034, 0), [0.7, 0.75, 0.25], LOYSA, 2.5, false, 0.0, Vector3(0.24, -0.06, 0.22)],
	"reuna": [0.0010, Vector3.ZERO, [0.55, 0.45, 0.20], TAKANA, 1, false, 0.0, Vector3(0.30, 0.15, 0.10)],
	"kammen": [0.02, Vector3.ZERO, [0.42, 0.50, 0.30], SUORAT, 0, false, 0.0, Vector3(0.38, 0.23, 0.02)],
}
var kammen := {"korkeus": 0.0355, "nokka": 0.30, "kallistus": 0.0125, "sormet": 0.97, "peukalo": 0.0}  # kuten bingo_game.gd lepokasi
## Ote arkin vasemmasta reunasta: sormet reunan yli, peukalo tekstin puolella (sormenpäiden normaali = paperin normaali)
const REUNA := Transform3D(Basis(Vector3(-0.2588, 0, 0.9659), Vector3(-0.9659, 0, -0.2588), Vector3(0, -1, 0)), Vector3(-0.134, 0, 0.070))
var kyna_akseli := Vector3(0.5, 1.0, 0.7)
var kyna_kierto := 19.0 * TAU / 24.0
const KYNALEPO := Vector3(-0.055, 0.0, -0.335)
const KYNA_POYDALLA := Vector3(0.060, 0.0055, -0.385)

var pinta_y := 0.724
var taka := Vector3(0.14, 0.45, -0.67)
var isanta: Node3D
var emanta: Node3D
var kyna: Node3D
var kuori: Node3D  # pelin lapsi: paikka + siirto = pirtin kehys
var siirto := Vector3.ZERO  # pelin origo pirtin kehyksessä
var tila := "odottaa"
var arkki := Transform3D()
var odotus := Transform3D()  # arkin paikka pöydän reunalla: käsi odottaa siinä, kunnes liukuva arkki tulee
var karki := Vector3.ZERO
var pelaaja := Vector3(0, 1.22, 0.62)  # pelaajan silmät
var katse_i := Vector3.INF  # INF = tilan mukaan
var katse_e := Vector3.INF
var lasit_u := 0.0  # 0 = otsalla, 1 = nenällä
var puhuu := ""  # "isanta" tai "emanta"
var nojaus := 0.10  # isännän selkä eteen (rad)
var _nojaus := 0.10
var _t := 0.0
var _tila_t := 0.0
var _tila_ennen := ""
var _lasit: Node3D
var _lasit0 := Transform3D()  # nenällä, luuston lepoavaruudessa
var _lasit_inv := Transform3D()
var _otteet := {}
var _liuku := {"_r": {"avain": "", "t": 0.0, "alku": {}, "nyt": {}}, "_l": {"avain": "", "t": 0.0, "alku": {}, "nyt": {}}}
var _paat := {}
var _asetettu := 0


func aseta(isanta_look: Dictionary, emanta_look: Dictionary) -> void:
	isanta = Looks.make(self, isanta_look)
	isanta.name = "Isanta"
	isanta.set_meta("nimi", "Isäntä")
	isanta.play("Sitting_Idle", 0.0)
	Pose.seat(isanta, Vector3(0, 0, 1), taka)
	Pose.feet_to_floor(isanta, 0.0, Vector3(0, 0, 1))
	Halli.lasit(isanta, Color(0.42, 0.27, 0.14), true)
	_lasit = isanta.find_child("Pilotit", true, false)
	if _lasit != null:
		var sk: Skeleton3D = isanta.skeleton
		_lasit_inv = sk.get_bone_global_rest(sk.find_bone("Head")).affine_inverse()
		_lasit0 = _lasit_inv.affine_inverse() * _lasit.transform
	var l := emanta_look.duplicate()
	l["shoe"] = "sandaali"
	emanta = Looks.make(self, l)
	emanta.name = "Emanta"
	emanta.set_meta("nimi", "Emäntä")
	emanta.position = Vector3(1.06, 0, -1.28)
	emanta.rotation.y = atan2(0.75, -1.0)
	emanta.play("Idle", 0.0)
	kyna = Poyta.kuulakyna(self)


## Käden ote mallista: sama laskenta kuin kasipeli.gd tee_ote, mutta hahmolle ch.
func tee_ote(malli: String, lr: String, kierto := NAN, kaanto := -1, kyynar := Vector3.ZERO) -> Dictionary:
	var o: Array = OTTEET[malli]
	if malli == "kammen":
		var k := Ote.pinch(isanta, lr, o[0], {"etu": o[2], "muut": o[3]})
		var y := -(k.n as Vector3)
		var z := -(k.f as Vector3)
		return {"rots": Ote.osittain(isanta, k.rots, kammen.sormet, kammen.peukalo), "kyynar": o[7], "kasi": Transform3D(Basis(y.cross(z).normalized(), y, z).transposed(), Vector3.ZERO)}
	var g := Ote.pinch_fit(isanta, lr, o[0], {"etu": o[2], "muut": o[3], "kallistus": o[6], "sivu": 0.9 if malli == "kyna" else 0.0})
	var ki := (float(o[4]) if is_nan(kierto) else kierto) * TAU / 24.0
	var x := Basis(Vector3.BACK, PI) if (bool(o[5]) if kaanto < 0 else kaanto == 1) else Basis()
	return {"rots": Ote.osittain(isanta, g.rots, 1.0, 0.85), "kyynar": o[7] if kyynar == Vector3.ZERO else kyynar,
		"kasi": Transform3D(Basis(Vector3.RIGHT, ki) * x, o[1]) * Transform3D(g.obj_basis, g.center).affine_inverse()}


func ote(malli: String, lr: String) -> Dictionary:
	var a := malli + lr
	if not _otteet.has(a):
		_otteet[a] = tee_ote(malli, lr)
	return _otteet[a]


## Kynän kehys: origo kärjessä pisteessä p, runko +Y:ssä kallellaan istujan oikealle ja häneen päin.
func kynan_kehys(p: Vector3) -> Transform3D:
	var y := kyna_akseli.normalized()
	var x := y.cross(Vector3(0, 0, 1)).normalized()
	return Transform3D(ISTUJA * Basis(y, kyna_kierto) * Basis(x, y, x.cross(y)), p)


func kammenkehys(p: Vector3, kaanto: float) -> Transform3D:
	return Transform3D(ISTUJA * Basis(Vector3.UP, kaanto) * Basis(Vector3.RIGHT, kammen.nokka) * Basis(Vector3.BACK, kammen.kallistus), p + Vector3(0, kammen.korkeus, 0))


func _kohteet() -> Dictionary:
	var y := Vector3(0, pinta_y, 0)
	var lepo_r := ["lepo", "kyna", kynan_kehys(KYNALEPO + y + Vector3(0, 0.012 + 0.002 * sin(_t * 1.3), 0)), 0.45]
	var lepo_l := ["lepo", "kammen", kammenkehys(Vector3(0.345, 0, -0.330) + y, 0.0), 0.5, Vector3(0.40, 0.14, 0.0)]
	match tila:
		"lukee":
			# Pöydän reunalla kyynärpää on ylhäällä, ettei varsi mene pöytälevyn läpi; ilmassa se laskeutuu
			var ilmassa := smoothstep(0.10, 0.25, arkki.origin.y - pinta_y)
			return {"_r": lepo_r, "_l": ["reuna", "reuna", (odotus if arkki.origin.y < pinta_y + 0.01 else arkki) * REUNA, 0.34, Vector3(0.30, 0.30, 0.05).lerp(Vector3(0.26, -0.10, 0.13), ilmassa)]}
		"kirjoittaa":
			var pito := arkki * Vector3(-0.105, 0.0014, -0.005)
			pito = Vector3(pito.x, pinta_y + 0.0014, maxf(pito.z, -0.30))  # käsi ei mahdu vatsan eteen
			return {"_r": ["nimi", "kyna", kynan_kehys(karki), 0.95], "_l": ["pitaa", "kammen", kammenkehys(pito, 0.0), 0.45, Vector3(0.30, 0.30, 0.05)]}
		"kuoreen", "valmis":
			var u := clampf((kuori.position.x + 0.37) / 0.53, 0.0, 1.0)
			var k := siirto + kuori.position + Vector3(lerpf(0.03, -0.05, u), 0.0045, -0.030)  # kaukana käsi yltää kuoren läheiseen päähän
			var r := ["kuori", "kammen", kammenkehys(k, -0.20), 0.34]
			if tila == "valmis":
				r = ["poyta", "kammen", kammenkehys(Vector3(-0.115, 0, -0.340) + y, -0.25), 0.5]
			return {"_r": r, "_l": ["pitaa", "kammen", kammenkehys(Vector3(0.262, 0.0014 if tila == "kuoreen" else 0.0052, -0.312) + y, 0.0), 0.35]}
	return {"_r": lepo_r, "_l": lepo_l}


static func _vali(a: Transform3D, b: Transform3D, u: float) -> Transform3D:
	return Transform3D(a.basis.orthonormalized().slerp(b.basis.orthonormalized(), u), a.origin.lerp(b.origin, u))


## Käsi liukuu kohteeseensa ja seuraa sitä (kuten kasipeli.gd _liu).
func _kasi(lr: String, kohde: Array, delta: float) -> void:
	var l: Dictionary = _liuku[lr]
	var o := ote(kohde[1], lr)
	var h: Transform3D = (kohde[2] as Transform3D) * (o.kasi as Transform3D)
	var kyynar: Vector3 = kohde[4] if kohde.size() > 4 else o.kyynar
	if (l.nyt as Dictionary).is_empty():
		l.nyt = {"h": h, "rots": o.rots, "kyynar": kyynar}
		l.avain = kohde[0]
		l.t = 9.0
	if kohde[0] != l.avain:
		l.alku = (l.nyt as Dictionary).duplicate()
		l.reunalle = 1 if kohde[0] == "reuna" else (-1 if l.avain == "reuna" else 0)
		l.avain = kohde[0]
		l.t = 0.0
	l.t = float(l.t) + delta
	var u := smoothstep(0.0, 1.0, float(l.t) / maxf(kohde[3], 0.01))
	if u >= 1.0:
		l.nyt = {"h": h, "rots": o.rots, "kyynar": kyynar}
	else:
		var r := {}
		for i: int in o.rots:
			r[i] = (l.alku.rots.get(i, o.rots[i]) as Quaternion).slerp(o.rots[i], u)
		var v := _vali(l.alku.h, h, u)
		if int(l.reunalle) == 0:
			v.origin.y += 0.045 * sin(PI * u)  # kaaressa pöydän yli
		else:  # sormet arkin alle pöydän reunan ulkopuolelta: ensin yli ja ulos, lopuksi vaakasuoraan sisään
			var q := u if int(l.reunalle) == 1 else 1.0 - u
			v.origin += Vector3(0, 0.10 * sin(PI * minf(1.0, q * 1.3)), -0.12 * sin(PI * q))
		l.nyt = {"h": v, "rots": r, "kyynar": (l.alku.kyynar as Vector3).lerp(kyynar, u)}
	vie(lr, l.nyt)


## Käsi asentoon h (pirtin kehys). Testi mittaa samalla kutsulla.
func vie(lr: String, n: Dictionary) -> void:
	var inv := isanta.transform.affine_inverse()
	var x: Transform3D = inv * (n.h as Transform3D)
	var ky: Vector3 = n.kyynar * Vector3(1.0 if lr == "_r" else -1.0, 1, 1)
	isanta.set_ik("kasi" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, x.origin, x.origin + ky)
	isanta.set_ik_orient("kasi" + lr, x.basis.orthonormalized(), 1.0)
	isanta.set_grip(lr, n.rots)


## Pää kääntyy katsomaan pistettä. ylos = selän nojauksen vastaliike.
func _paa(o: Node3D, kohde: Vector3, ylos: float, delta: float, alin := -0.50) -> void:
	var p: Vector3 = o.transform * o.bone_position("Head") + Vector3(0, 0.06, 0)
	var d := kohde - p
	var y := clampf(wrapf(atan2(-d.x, -d.z) - o.rotation.y, -PI, PI), -1.15, 1.15)
	var x := clampf(atan2(d.y, Vector2(d.x, d.z).length()), alin, 0.45)
	var n: Vector2 = _paat.get(o, Vector2(y, x))
	n = n.lerp(Vector2(y, x), 1.0 - exp(-5.0 * delta))
	_paat[o] = n
	var ny := 0.0
	if puhuu == ("isanta" if o == isanta else "emanta"):
		ny = 0.05 * sin(_t * 7.3) + 0.03 * sin(_t * 4.1)
	o.set_override("neck_01", (Vector3.UP * n.x * 0.4 + Vector3.RIGHT * n.y * 0.25 + Vector3(0.0001, 0, 0)).normalized(), Vector2(n.x * 0.4, n.y * 0.25).length())
	var v := Vector3.UP * n.x * 0.6 + Vector3.RIGHT * (ylos + n.y * 0.75 + ny)
	o.set_override("Head", v.normalized() if v.length() > 0.001 else Vector3.UP, v.length())


func _process(delta: float) -> void:
	if isanta == null:
		return
	_t += delta
	if tila != _tila_ennen:
		_tila_ennen = tila
		_tila_t = 0.0
	_tila_t += delta
	if _asetettu < 4:  # verkko voidaan mitata vasta kolmen ruudun jälkeen
		_asetettu += 1
		if _asetettu == 4:
			Pose.pakarat_pintaan(isanta, self, taka.y)
			Pose.feet_to_floor(isanta, 0.0, Vector3(0, 0, 1))
	_nojaus = lerpf(_nojaus, nojaus, 1.0 - exp(-3.5 * delta))
	isanta.set_override("spine_01", Vector3.RIGHT, -_nojaus * 0.55)
	isanta.set_override("spine_02", Vector3.RIGHT, -_nojaus * 0.45)
	var ki := katse_i
	if ki == Vector3.INF:
		ki = arkki.origin if tila in ["lukee", "kirjoittaa", "kuoreen"] else pelaaja
	_paa(isanta, ki, _nojaus * 0.9, delta, -0.24 if tila == "lukee" else -0.50)  # lukiessa katse painuu lasien takana, ei koko pää
	_paa(emanta, katse_e if katse_e != Vector3.INF else Vector3(0.10, 0.95, 0.05), 0.0, delta)
	if _lasit != null:
		var u := lasit_u * lasit_u  # putoavat otsalta
		_lasit.transform = _lasit_inv * Transform3D(Basis(Vector3.RIGHT, lerpf(-0.62, 0.0, u)), _lasit0.origin + Vector3(0, 0.060, -0.022) * (1.0 - u))
	var k := _kohteet()
	for lr: String in k:
		_kasi(lr, k[lr], delta)
	if tila in ["kuoreen", "valmis"]:  # kynä lasketaan pöydälle
		var u := smoothstep(0.0, 1.0, _tila_t / 0.22) if tila == "kuoreen" else 1.0
		kyna.transform = _vali(kyna.transform, Transform3D(ISTUJA * Basis(Vector3.UP, 0.25) * Basis(Vector3.BACK, PI / 2.0), KYNA_POYDALLA + Vector3(0, pinta_y, 0)), u)
	else:
		kyna.transform = (_liuku["_r"].nyt.h as Transform3D) * (ote("kyna", "_r").kasi as Transform3D).affine_inverse()
