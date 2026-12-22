extends Node
## Käärmetanssi Titty Twisterin lavalla (kajaani_baari_interior.gd, docs/pelin-sisalto.md): tanssija pitää pyyttonia
## (pyyttoni.gd) harteillaan ja käsivarsillaan ja tanssii hitaasti: lantio kiertää kahdeksikkoa ja yläkroppa kiertyy
## vastaan, kädet vaihtavat asentoa POSE_T:n välein: (A) käsivarret sivuilla, käärmeen pää nousee oikean käden edestä
## yleisöön päin; (B) vasen käsi pään yllä ja oikea kasvojen edessä, käärmeen pää katsoo tanssijaa. Kädet IK:lla,
## lantio ja selkä ohituksilla. Hahmon avaruus: eteen -Z (B.yaw_to), oikea käsi +X.
## dancing = false (amatööri-illan esitys): tanssija seisoo käärme harteilla.
##
## Maken kuristus (main.gd _kuristus_tick, kuristus_game.gd): tila "tanssi" -> "ennakko" (pää kääntyy tanssijaan, kieli
## lipoo) -> "kuristus" (kierre kaulan ympäri, tanssijan kädet kierteellä) -> "toipuu" (käärme pois, kyykyssä yskien)
## -> "lepo" (tanssi ilman käärmettä) -> palauta() seuraavana päivänä. Asennot vaihtuvat painolla _wk, eivät hyppää.

const Pyyttoni := preload("res://scripts/pyyttoni.gd")
const Tanssiliike := preload("res://scripts/tanssiliike.gd")
const Ote := preload("res://scripts/ote.gd")
const Pose := preload("res://scripts/pose.gd")
const POSE_T := 7.0  # s asennosta toiseen
const KULMA_R := deg_to_rad(-38.0)  # tanssijan oikea käsi kierteellä (0 = kurkun edessä, + = vasen)
const KULMA_L := deg_to_rad(38.0)
const OMA_SYKLI := 4.7  # s puristuksesta puristukseen ilman peliä

var ch: Node3D
var snake: MeshInstance3D
var dancing := true
var tila := "tanssi"
var kiristys := 0.0  # 0..1 (set_kuristus)
var happi := 1.0
var _t := 0.0
var _sh_l := Vector3.ZERO
var _sh_r := Vector3.ZERO
var _head := Vector3.ZERO
var _side_r := Vector3.RIGHT
var _wk := 0.0  # kuristusasennon paino
var _we := 0.0  # ennakon paino
var _kt := 0.0  # aika kuristuksen tai toipumisen alusta
var _ohjattu := false  # peli ohjaa kiristystä
var _paa_kb := []  # pelin ohjaama käärmeen pää [paikka, katse, solmu]
var _ote := {}  # lr -> Ote.solve
var _kasi := {}  # lr -> Transform3D (hahmon avaruus), pehmennetty
var sormet := 0.9  # sormien ja peukalon koukun osuus täydestä otteesta kierteellä
var peukalo := 1.0


func setup(dancer: Node3D) -> void:
	ch = dancer
	process_priority = -10  # IK-kohteet ennen hahmon asennon laskua
	dancer.add_child(self)
	ch.play("Idle", 0.3)
	ch.refresh_pose()
	_sh_l = ch.bone_position("upperarm_l")
	_sh_r = ch.bone_position("upperarm_r")
	_head = ch.bone_position("Head")
	_side_r = Vector3(signf(_sh_r.x - _sh_l.x), 0, 0)
	snake = Pyyttoni.new()
	snake.setup(ch)
	snake.process_priority = 10  # kaikkien hahmojen asennon jälkeen: pelastajan ote (kahva) samalta ruudulta


## Asennon paino 0 = A, 1 = B (pehmeä siirtymä, asento pysyy hetken).
func pose_w() -> float:
	if not dancing:
		return 0.0
	var c := fmod(_t, POSE_T * 2.0) / POSE_T  # 0..2
	return smoothstep(0.55, 1.0, c) if c < 1.0 else 1.0 - smoothstep(1.55, 2.0, c)


# --- Maken kuristus: tilat ---------------------------------------------------------

## Make on levoton: pää painuu tanssijan kasvoille (asento B), kieli lipoo ja tanssija vilkaisee käärmettä.
func ennakko() -> void:
	if tila != "tanssi":
		return
	tila = "ennakko"
	snake.kieli_tiheys = 2.4


func aloita_kuristus() -> void:
	tila = "kuristus"
	_kt = 0.0
	kiristys = 0.0
	happi = 1.0
	_ohjattu = false
	_paa_kb = []
	_kasi = {}
	# Pinta mitataan kuristusasennosta: kaulan ja pään ohitukset hetkeksi täyteen, sitten asento nousee pehmeästi.
	# Myös käsivarret alas kurkun eteen: ylhäällä oleva käsi (asento B) nostaisi hartian mitattavaan pintaan.
	_kuristus_asento(1.0)
	var nk: Vector3 = ch.bone_position("neck_01")
	for lr: String in ["_l", "_r"]:
		var sivu := -_side_r if lr == "_l" else _side_r
		var k := nk + Vector3(0, -0.08, -0.25) + sivu * 0.12
		ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, k, k + sivu * 0.45 - Vector3.UP * 0.5)
	ch.refresh_pose()
	snake.aloita_kurista()
	for lr: String in ["_l", "_r"]:
		_ote[lr] = Ote.solve(ch, lr, Pyyttoni.R_MAX, {"oblique": 0.0}, Ote.fit(ch, lr, Pyyttoni.R_MAX, {"oblique": 0.0}))
	Sfx.play_on(ch, "breath", -4.0, 1.5)


## Peli ohjaa puristusta (0..1) ja happea (0..1).
func set_kuristus(k: float, h: float) -> void:
	_ohjattu = true
	kiristys = clampf(k, 0.0, 1.0)
	happi = clampf(h, 0.0, 1.0)


## Peli ohjaa käärmeen päätä: paikka ja katse solmun space avaruudessa.
func aseta_paa(paikka: Vector3, katse: Vector3, space: Node3D) -> void:
	_paa_kb = [paikka, katse, space]


## Käärme pois (ruudun ollessa musta): tanssija kyykyssä, kämmen kurkulla, yskii. Sitten lepo.
func vapauta() -> void:
	tila = "toipuu"
	_kt = 0.0
	_wk = 0.0
	_we = 0.0
	snake.piiloon()
	ch.clear_ik()
	ch.clear_overrides()
	for lr: String in ["_l", "_r"]:
		ch.clear_grip(lr)
	ch.play("Crouch_Idle", 0.0)
	ch.refresh_pose()


## Loppuilta ilman käärmettä: tavallinen tanssi.
func lepo() -> void:
	tila = "lepo"
	snake.piiloon()
	ch.clear_ik()
	ch.clear_overrides()
	for lr: String in ["_l", "_r"]:
		ch.clear_grip(lr)
	ch.play("Dance", 0.4)


## Make takaisin harteille (uusi päivä).
func palauta() -> void:
	tila = "tanssi"
	_wk = 0.0
	_we = 0.0
	ch.clear_ik()
	ch.clear_overrides()
	for lr: String in ["_l", "_r"]:
		ch.clear_grip(lr)
	ch.play("Idle", 0.0)
	ch.refresh_pose()
	snake.kieli_tiheys = 1.0
	snake.reset_tanssi()


# --- Joka ruutu ---------------------------------------------------------------------

func _process(delta: float) -> void:
	if ch == null or ch.skeleton == null:
		return
	_t += delta
	_kt += delta
	match tila:
		"toipuu":
			_toipuu()
			return
		"lepo":
			return
	_we = move_toward(_we, 1.0 if tila == "ennakko" else 0.0, delta / 1.2)
	_wk = move_toward(_wk, 1.0 if tila == "kuristus" else 0.0, delta / 0.9)
	var F := Vector3(0, 0, -1)
	var U := Vector3.UP
	var sr := _side_r
	var sl := -_side_r
	var wk := smoothstep(0.0, 1.0, _wk)
	var k := (1.0 if dancing else 0.25) * (1.0 - wk)
	Tanssiliike.lantio(ch, _t, k, sr)
	if wk > 0.0 or tila == "kuristus":
		if not _ohjattu:
			var c := fmod(_kt, OMA_SYKLI) / OMA_SYKLI
			kiristys = smoothstep(0.5, 0.62, c) * (1.0 - smoothstep(0.86, 1.0, c)) if _kt > Pyyttoni.KIERTO_T else 0.0
		snake.kiristys = lerpf(snake.kiristys, kiristys, minf(1.0, delta * 6.0))
		_kuristus_asento(wk)
	elif _we > 0.0:
		ch.set_override("Head", U, -0.35 * smoothstep(0.0, 1.0, _we) * signf(sr.x))  # vilkaisu käärmeeseen (oikealle)
	var b := maxf(pose_w(), smoothstep(0.0, 1.0, _we))
	# Kädet: A sivuilla (käärme käsivarsilla), B vasen ylhäällä ja oikea kasvojen edessä.
	var la := _sh_l + sl * 0.46 + F * 0.2 - U * 0.14
	var lb := _head + U * 0.3 + sl * 0.1 + F * 0.06
	var ra := _sh_r + sr * 0.38 + F * 0.28 - U * 0.1
	var rb := _head + F * 0.34 + sr * 0.16 - U * 0.22  # leuan alla sivussa: kasvot jäävät näkyviin
	var sway := Vector3(0.03 * sin(_t * 1.1), 0.02 * sin(_t * 0.7), 0.0) * k
	var lt := la.lerp(lb, b) + sway
	var rt := ra.lerp(rb, b) - sway
	var lpole := lt + sl * 0.5 - U * lerpf(0.4, 0.0, b) + U * lerpf(0.0, 0.2, b) + F * 0.1
	var rpole := rt + sr * 0.4 - U * 0.4 - F * 0.1
	if wk <= 0.0:
		ch.set_ik("arm_l", "upperarm_l", "lowerarm_l", "hand_l", lt, lpole)
		ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", rt, rpole)
		ch.set_open_hand("_l", 0.6)
		ch.set_open_hand("_r", 0.6)
	else:
		_kadet_kurkulla(wk, lt, rt, lpole, rpole, delta)
	# Käärmeen pää: A yleisöön päin oikean käden yllä, B tanssijan kasvojen edessä.
	var ha := rt + F * 0.22 + U * 0.2 + sr * 0.04
	var hb := _head + F * 0.3 + U * 0.0 + sr * 0.26
	var hp := ha.lerp(hb, b) + Vector3(0.05 * sin(_t * 1.3), 0.03 * sin(_t * 0.9 + 1.0), 0.02 * sin(_t * 0.6))
	# Katse: A yleisöön (heiluen puolelta toiselle), B tanssijan kasvoihin.
	var look_a := (F + sr * 0.35 * sin(_t * 0.8)).normalized()
	var look_b := ((_head + F * 0.05) - hp) * Vector3(1, 0, 1)
	var look := look_a.slerp(look_b.normalized() if look_b.length() > 0.01 else F, b)
	if wk > 0.0:  # kasvojen oikealla puolella, katse tanssijaan
		var hd: Vector3 = ch.bone_position("Head")
		var hk := hd + sr * 0.18 + F * 0.21 + U * 0.03 + Vector3(0.02 * sin(_t * 1.3), 0.02 * sin(_t * 0.9), 0.0)
		hp = hp.lerp(hk, wk)
		var lk := (-sr * 0.95 + F * 0.1).normalized()
		look = (look.lerp(lk, wk)).normalized()
	var to_sk: Transform3D = (ch.model.transform * ch.skeleton.transform).affine_inverse()
	snake.head_target = to_sk * hp
	snake.head_look = (to_sk.basis * look).normalized()
	if tila == "kuristus" and not _paa_kb.is_empty():
		var inv := Pose.rel_xf(ch.skeleton, _paa_kb[2]).affine_inverse()
		snake.head_target = inv * (_paa_kb[0] as Vector3)
		snake.head_look = (inv.basis * (_paa_kb[1] as Vector3)).normalized()


## Kuristuksen selkä, pää ja vapina painolla w: selkä kumarassa, pää taakse ja vasemmalle, hengitys rintakehässä.
func _kuristus_asento(w: float) -> void:
	var R := Vector3.RIGHT
	var vap := 0.018 * kiristys * sin(_kt * TAU * 6.0)
	var notko := 0.16 * smoothstep(0.25, 0.0, happi)  # happi lopussa: vartalo notkahtaa
	ch.set_override("spine_01", R, (-0.07 - notko) * w)
	ch.set_override("spine_02", R, (-0.08 + vap) * w)
	ch.set_override("spine_03", R, 0.02 * sin(_kt * 5.0) * w)
	ch.set_override("neck_01", R, 0.10 * w)
	ch.set_override("Head", (R + Vector3.UP * 0.25 * signf(_side_r.x)).normalized(), (0.12 + 0.05 * kiristys + vap) * w)


## Kädet kierteellä kurkun molemmin puolin: kämmen käärmeen ulkopinnalla (Ote.kasi), sormet kierteen yli osittain
## koukussa. Kun kierre on siltä kohdalta auki, kädet ovat rintakehän edessä kämmenet kurkkuun päin.
func _kadet_kurkulla(w: float, lt: Vector3, rt: Vector3, lpole: Vector3, rpole: Vector3, delta: float) -> void:
	var to_ch: Transform3D = ch.model.transform * ch.skeleton.transform
	var U := Vector3.UP
	var F := Vector3(0, 0, -1)
	for lr: String in ["_l", "_r"]:
		var left := lr == "_l"
		var sivu := -_side_r if left else _side_r
		var i: int = snake.kierre_kulmassa(KULMA_L if left else KULMA_R)
		var kohde: Transform3D
		var g: Dictionary = _ote.get(lr, {})
		var kiinni: bool = i >= 0 and not g.is_empty() and _kt > 0.9
		if kiinni:
			var p: Vector3 = to_ch * snake._p[i]
			var ulos: Vector3 = snake.ulos_in(i, ch)
			var ax: Vector3 = snake.suunta_in(i, ch)
			ax.y *= 0.3  # ranne suorana, vaikka kierre nousee
			kohde = Ote.kasi(g, p + ulos * 0.004, ax, -ulos, U + sivu * -0.2)
		else:
			var nk: Vector3 = ch.bone_position("neck_01")
			kohde = Transform3D(Pose.palm_on(U * 0.9 - sivu * 0.45, -F, left), nk + F * 0.25 + sivu * 0.13 - U * 0.16)
		if not _kasi.has(lr):
			_kasi[lr] = kohde
		var e := 1.0 - exp(-delta * (14.0 if kiinni else 6.0))
		_kasi[lr] = (_kasi[lr] as Transform3D).interpolate_with(kohde, e)
		var x: Transform3D = _kasi[lr]
		var tanssi := lt if left else rt
		var pole := (lpole if left else rpole).lerp(x.origin + sivu * 0.45 - U * 0.5 - F * 0.05, w)
		ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, tanssi.lerp(x.origin, w), pole)
		ch.set_ik_orient("arm" + lr, x.basis.orthonormalized(), w)
		ch.set_open_hand(lr, 0.6)
		if not g.is_empty():
			ch.set_grip(lr, Ote.osittain(ch, g.rots, (sormet + 0.1 * kiristys) * (w if kiinni else 0.35), peukalo * (w if kiinni else 0.35)))


## Toipuminen: kyykyssä, oikea kämmen kurkulla, yskäsykäykset; 6 s:n jälkeen tanssi jatkuu ilman käärmettä.
func _toipuu() -> void:
	var F := Vector3(0, 0, -1)
	var U := Vector3.UP
	var c := fmod(_kt, 1.7)
	var ysk := sin(clampf(c / 0.5, 0.0, 1.0) * PI) if _kt < 5.0 else 0.0
	if c < 0.05 and _kt < 5.0 and not has_meta("yska"):
		set_meta("yska", true)
		Sfx.play_on(ch, "breath", -3.0, 1.3)
	elif c > 0.1 and has_meta("yska"):
		remove_meta("yska")
	ch.set_override("spine_02", Vector3.RIGHT, -0.06 - 0.12 * ysk)
	ch.set_override("neck_01", Vector3.RIGHT, -0.05 - 0.1 * ysk)
	var nk: Vector3 = ch.bone_position("neck_01").lerp(ch.bone_position("Head"), 0.25)
	var eteen: Vector3 = (ch.bone_delta("neck_01") * F).normalized()
	var p := nk + eteen * 0.095 - U * 0.05 + _side_r * 0.05
	ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", p, p + _side_r * 0.4 - U * 0.5)
	ch.set_ik_orient("arm_r", Pose.palm_on(U * 0.6 - _side_r * 0.8, -eteen, false), 1.0)
	ch.set_open_hand("_r", 0.7)
	if _kt > 6.0:
		lepo()
