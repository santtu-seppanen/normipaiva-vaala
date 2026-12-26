extends RefCounted
## Tiina nousee junaan (hyvastit.gd, V-121): ovi aukeaa, Tiina kävelee sen luo, nousee astimet kaiteesta kiinni pitäen ja
## kääntyy eteisessä. Jussi hakee matkalaukun, nostaa sen kynnykselle, ja Tiina vetää sen sisään. Ovi sulkeutuu, ja Tiina jää
## oven ikkunaan, josta hän vilkuttaa, kun juna lähtee. Kaikki lasketaan vaunun kehyksessä (vaunun_ovi.gd: s, d, oz).
## Kummallakin on oma jono vaiheita: [funktio(dt, aika) -> valmis]. Liput (_lippu) tahdistavat jonot.

const B := preload("res://scripts/build.gd")
const Ote := preload("res://scripts/ote.gd")
const Pose := preload("res://scripts/pose.gd")
const Contact := preload("res://scripts/contact.gd")
const Helena := preload("res://scripts/rikos/helena.gd")
const Vilkutus := preload("res://scripts/vilkutus.gd")

const VAUHTI := 1.25  # m/s, Walk-animaation askel
const ASKEL := 0.62  # s: yksi porrasaskel
const LAUKKU_KAHVA := Helena.LAUKKU_PYORA + Helena.LAUKKU.y + 0.035  # kantokahvan korkeus laukun pohjasta
const KANTO := 0.15  # m: laukku irti maasta kannettaessa
const LAUKKU_SIVU := 0.40  # m: laukun keskikohta kantajan sivulla
const NOSTO_X := 2.02  # tästä laukku ojennetaan kynnykselle
const KUMARRUS := 0.47  # rad: selkä eteen, kun laukku ojennetaan
const KAMMEN := 0.070  # m: ranneluusta kämmenen ja suorien sormien pintaan
const OTE_Y := Helena.LAUKKU_PYORA + 0.44  # kämmenten korkeus laukun kyljissä nostettaessa
const EDESSA := 2.06  # m raiteen keskeltä: tästä noustaan (laiturin reuna 1,75)

var ovi: Node3D
var vaunu: Node3D
var tiina: Node3D
var jussi: Node3D
var laukku: Node3D
var maa: Callable  # maailman piste -> laiturin pinnan y maailmassa
var valmis := false  # ovi kiinni ja Tiina ikkunassa: juna saa lähteä
var vaihe := ""  # testikuville: viimeksi alkanut vaihe
var _jonot := [[], []]
var _ajat := [0.0, 0.0]
var _lippu := {}
var _reitti := {}  # hahmo -> jäljellä olevat reittipisteet (maailma)
var _jalat := {}  # nousun suunnitelma
var _alku := []  # noston lähtötilanne: laukun paikka ja suunta, Jussin paikka
var _pito := Vector3.ZERO  # laukun paikka Jussin kehyksessä kannettaessa
var _kahvalta := Vector3.INF  # oikean ranteen paikka, kun se irtosi kahvasta
var _selka := 0.0  # Jussin kumarrus laukkua nostettaessa
var _vilku_t := 0.0


func _init(ovi_: Node3D, tiina_: Node3D, jussi_: Node3D, laukku_: Node3D, maa_: Callable) -> void:
	ovi = ovi_
	vaunu = ovi.get_parent()
	tiina = tiina_
	jussi = jussi_
	laukku = laukku_
	maa = maa_
	ovi.avaa()
	var kylki := LAUKKU_SIVU + 0.02
	var ulos: Vector3 = (vaunu.global_transform.basis * Vector3(ovi.s, 0, 0)).normalized()
	var oikea := (-ulos).cross(Vector3.UP).normalized()  # junaan päin katsovan oikea
	var lahto := tiina.global_position
	_reitti[tiina] = [lahto - ulos * 0.9, _edessa(EDESSA + 0.45), _edessa(EDESSA)]
	_jonot[0] = [["ovi", _odota_ovea], ["kavely", _kavele.bind(tiina, 0.0)], ["nousu", _nouse], ["sisaan", _sisaan], ["kaanny", _kaanny_ulos],
		["odota", _odota.bind("kynnyksella")], ["veto", _veda], ["ikkunaan", _ikkunaan], ["ovi_kiinni", _sulje]]
	var hae := laukku.global_position - oikea * kylki
	_jonot[1] = [["katse", _odota.bind("tiina_matkalla")], ["laukulle", func(dt: float, t: float) -> bool:
			if t <= dt:
				_reitti[jussi] = [hae + ulos * 0.25, hae]
			return _kavele(dt, t, jussi, 0.0)],
		["tartu", _tartu], ["kanna", _kanna], ["odota_vuoroa", _odota.bind("tiina_sisalla")], ["ovelle", _ovelle], ["nosta", _nosta], ["irti", _irti], ["pois", _pois]]


func tick(dt: float) -> void:
	for j in 2:
		var jono: Array = _jonot[j]
		if jono.is_empty():
			continue
		if _ajat[j] == 0.0 and j == 0:
			vaihe = jono[0][0]
		_ajat[j] += dt
		if (jono[0][1] as Callable).call(dt, _ajat[j]):
			_lippu[jono[0][0]] = true
			jono.pop_front()
			_ajat[j] = 0.0
	if _lippu.has("tartu") and not _lippu.has("ovelle"):
		_kanna_laukkua(dt)


## Kesken jäänyt nousu: ovi kiinni ja kädet irti.
func lopeta() -> void:
	if is_instance_valid(ovi):
		ovi.sulje()
	for ch: Variant in [tiina, jussi]:
		if is_instance_valid(ch):
			for lr: String in ["_l", "_r"]:
				ch.clear_grip(lr)
			ch.clear_ik()
			ch.clear_overrides()


# --- Apurit ------------------------------------------------------------------------------------------------------------

func _edessa(x: float, sivuun := 0.0) -> Vector3:
	var p: Vector3 = vaunu.to_global(ovi.edessa(x, 0.0, sivuun))
	p.y = maa.call(p)
	return p


## Vaunun kehyksen suunta maailmassa vaakatasossa.
func _suunta(v: Vector3) -> Vector3:
	var g := vaunu.global_transform.basis * v
	return Vector3(g.x, 0, g.z).normalized()


func _sisaanpain() -> Vector3:
	return _suunta(Vector3(-ovi.s, 0, 0))


func _odota(_dt: float, _t: float, lippu: String) -> bool:
	return _lippu.has(lippu)


func _odota_ovea(dt: float, t: float) -> bool:
	_kaanna(tiina, _sisaanpain(), dt, 4.0)
	return t > 0.9


func _kaanna(ch: Node3D, suunta: Vector3, dt: float, nopeus := 7.0) -> float:
	var y := B.yaw_to(suunta)
	ch.global_rotation.y = lerp_angle(ch.global_rotation.y, y, 1.0 - exp(-nopeus * dt))
	return absf(angle_difference(ch.global_rotation.y, y))


## Kävelee reittipisteet; viimeisen jälkeen kääntyy junaan päin. hidas = etäisyys, jolta askel hidastuu.
func _kavele(dt: float, t: float, ch: Node3D, _hidas: float) -> bool:
	var r: Array = _reitti[ch]
	if ch == tiina and t > 0.5:
		_lippu["tiina_matkalla"] = true
	if r.is_empty():
		ch.play("Idle", 0.25)
		return _kaanna(ch, _sisaanpain(), dt) < 0.06
	ch.play("Walk", 0.25)
	var v: Vector3 = r[0] - ch.global_position
	v.y = 0.0
	var askel := VAUHTI * dt
	if v.length() <= maxf(askel, 0.03 if r.size() == 1 else 0.25):
		r.pop_front()
		return false
	_kaanna(ch, v, dt, 9.0)
	var p := ch.global_position + v.normalized() * askel
	p.y = lerpf(p.y, maa.call(p), 0.3)
	ch.global_position = p
	return false


# --- Tiina -------------------------------------------------------------------------------------------------------------

## Porrasnousu jalka kerrallaan. Heilahtava jalka nousee seuraavalle astimelle, ja vartalo nousee sen päälle vasta, kun jalka on
## astimella. Jalat ovat IK:lla astimen pinnassa, joten ne eivät liu'u eivätkä mene astimen läpi.
func _nouse(_dt: float, t: float) -> bool:
	if _jalat.is_empty():
		_suunnittele_nousu()
	var pol: Array = _jalat.pol
	var n := pol.size() - 2
	var k := t / ASKEL
	# Vartalo: siirtymä i alkaa, kun jalka i on 55-prosenttisesti matkalla, ja kestää 0,75 askelta.
	var keho: Vector3 = _jalat.keho[0]
	for i in n:
		keho = keho.lerp(_jalat.keho[i + 1], smoothstep(0.0, 1.0, (k - i - 0.50) / 0.80))
	tiina.global_position = vaunu.to_global(keho)
	_kaanna(tiina, _sisaanpain(), 1.0)
	var alku := smoothstep(0.0, 0.2, k)
	var loppu := 1.0 - smoothstep(n + 0.25, n + 0.6, k)
	var inv := tiina.global_transform.affine_inverse()
	for j in 2:
		var lr: String = ["_l", "_r"][j]
		var sivu: float = _jalat.sivu[j]
		# Tämän jalan paikat: pol[j], pol[j + 2], ...
		var i := j
		var kohta: Vector3 = pol[j]
		var nosto := 0.0
		while i + 2 < pol.size():
			var f := clampf((k - i) / 0.85, 0.0, 1.0)
			if f <= 0.0:
				break
			var a: Vector3 = pol[i]
			var b: Vector3 = pol[i + 2]
			# Ensin ylös, sitten eteen: varvas ei osu astimen reunaan.
			kohta = Vector3(lerpf(a.x, b.x, smoothstep(0.35, 1.0, f)), lerpf(a.y, b.y, smoothstep(0.0, 0.7, f)), a.z)
			nosto = 0.09 * sin(PI * clampf(f * 1.05, 0.0, 1.0))
			i += 2
		var p := kohta + Vector3(ovi.s * 0.055, _jalat.nilkka + nosto, sivu)
		var g: Vector3 = inv * vaunu.to_global(p)
		var lonkka: Vector3 = tiina.bone_position("thigh" + lr)
		tiina.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, g, (lonkka + g) / 2.0 + Vector3(signf(lonkka.x) * 0.03, 0.05, -0.5))
		tiina.set_ik_orient("leg" + lr, Contact.foot_basis(tiina, lr, true), 1.0)
		tiina.set_ik_weight("leg" + lr, alku * loppu)
	# Käsi kaiteessa, kunnes vartalo on kynnyksen kohdalla.
	var kasi: String = _jalat.kasi
	var kw := smoothstep(0.1, 0.6, k) * (1.0 - smoothstep(n - 1.3, n - 0.8, k))
	if kw > 0.0:
		var olka: Vector3 = tiina.global_transform * tiina.bone_position("upperarm" + kasi)
		var ky: float = clampf(vaunu.to_local(olka).y - 0.36, 1.34, 1.88)
		var ote: Vector3 = inv * vaunu.to_global(ovi.kaide(ky))
		var ol: Vector3 = tiina.bone_position("upperarm" + kasi)
		Ote.tartu(tiina, kasi, 0.014, ote, Vector3.UP, Vector3(-signf(ol.x), 0, -0.2), Vector3(0, 0.15, -1), (ol + ote) / 2.0 + Vector3(signf(ol.x) * 0.2, -0.25, 0.12))
		tiina.set_ik_weight("arm" + kasi, kw * _yltaa(tiina, kasi))
	elif tiina.has_grip(kasi):
		tiina.clear_grip(kasi)
		tiina.clear_ik_chain("arm" + kasi)
	tiina.set_override("spine_01", Vector3.RIGHT, -0.16 * alku * loppu)
	if k < n + 0.6:
		return false
	for lr: String in ["_l", "_r"]:
		tiina.clear_ik_chain("leg" + lr)
	return true


## 1, kun käden IK-kohde on käsivarren ulottuvilla, ja häipyy nollaan sen ulkopuolella: kurotus näyttää kurotukselta eikä käsi
## jää suorana roikkumaan kohteen eteen.
func _yltaa(ch: Node3D, lr: String) -> float:
	var olka: Vector3 = ch.bone_position("upperarm" + lr)
	var kyyn: Vector3 = ch.bone_position("lowerarm" + lr)
	var pituus: float = olka.distance_to(kyyn) + kyyn.distance_to(ch.bone_position("hand" + lr))
	return 1.0 - smoothstep(pituus * 0.99, pituus * 1.3, olka.distance_to(ch._ik["arm" + lr][3]))


func _suunnittele_nousu() -> void:
	var lava: float = vaunu.to_local(tiina.global_position).y
	var x0: float = absf(vaunu.to_local(tiina.global_position).x)
	var s: float = ovi.s
	var oz: float = ovi.oz
	var pol := [Vector3(s * (x0 - 0.05), lava, oz), Vector3(s * (x0 - 0.05), lava, oz)]
	for a: Array in ovi.ASKELMAT:
		if a[1] > lava + 0.12:  # korkealla laiturilla alin astin jää laiturin tasolle tai alle
			pol.append(Vector3(s * a[0], a[1], oz))
	pol.append(Vector3(s * 0.86, ovi.LATTIA, oz))
	pol.append(Vector3(s * 0.86, ovi.LATTIA, oz))
	var keho := [vaunu.to_local(tiina.global_position)]
	for i in range(2, pol.size()):
		# Vartalon keskikohta tukijalan takana kapeilla astimilla (kädet kaiteessa), eteisessä jalkojen päällä.
		var p: Vector3 = pol[i]
		keho.append(Vector3(p.x + s * lerpf(0.10, 0.04, clampf((p.y - lava) / (ovi.LATTIA - lava), 0.0, 1.0)), p.y - 0.03 if i < pol.size() - 2 else p.y, oz))
	# Junaan päin katsovan vasen jalka on z-suunnassa: -sisäänpäin x ylös.
	var vasen := signf(Vector3.UP.cross(Vector3(-s, 0, 0)).z)
	_jalat = {"pol": pol, "keho": keho, "sivu": [vasen * 0.095, -vasen * 0.095], "nilkka": Pose.FOOT_H + float(tiina.shoe_sole),
		"kasi": "_l" if vasen == ovi.d else "_r"}


func _sisaan(dt: float, _t: float) -> bool:
	var p: Vector3 = vaunu.to_local(tiina.global_position)
	var kohde := Vector3(ovi.s * 0.42, ovi.LATTIA, ovi.oz + ovi.d * 0.10)
	var v := kohde - p
	tiina.play("Walk", 0.2)
	if v.length() < VAUHTI * dt:
		tiina.play("Idle", 0.3)
		return true
	tiina.global_position = vaunu.to_global(p + v.normalized() * VAUHTI * 0.8 * dt)
	return false


func _kaanny_ulos(dt: float, t: float) -> bool:
	if t > 0.25:
		_lippu["tiina_sisalla"] = true
	return _kaanna(tiina, -_sisaanpain(), dt, 5.0) < 0.05


## Laukun paikka askelkuopan pohjalla poikittain oviaukossa (vaunun kehys, pohja); kuopan pohja on 32 cm syvä, laukku 26 cm.
func _kynnys() -> Vector3:
	return Vector3(ovi.s * 1.375, ovi.KUOPPA + 0.004, ovi.oz + ovi.d * 0.06)


func _seinusta() -> Vector3:
	return Vector3(ovi.s * 0.62, ovi.LATTIA, ovi.oz - ovi.d * 0.485)


## Tiina kumartuu kahvaan, nostaa laukun kuopasta lattialle ja vetää sen väliseinän viereen; laukku kääntyy samalla seinän
## suuntaiseksi.
func _veda(_dt: float, t: float) -> bool:
	var lr := "_r" if ovi.s * ovi.d < 0.0 else "_l"  # väliseinän puoleinen käsi
	var ote := smoothstep(0.0, 0.6, t)
	var veto := smoothstep(0.75, 1.95, t)
	var irti := 1.0 - smoothstep(2.05, 2.4, t)
	var p := Vector3(ovi.s * lerpf(lerpf(0.42, 0.95, ote), 0.38, smoothstep(0.22, 1.0, veto)), ovi.LATTIA, ovi.oz + ovi.d * lerpf(lerpf(0.10, 0.12, ote), -0.02, veto))
	tiina.global_position = vaunu.to_global(p)
	if t > 0.65:
		_lippu["tiina_otti"] = true
		var a := _kynnys()
		var b := _seinusta()
		laukku.global_position = vaunu.to_global(Vector3(lerpf(a.x, b.x, smoothstep(0.12, 1.0, veto)), lerpf(a.y, b.y + 0.015, smoothstep(0.0, 0.16, veto)) - 0.015 * smoothstep(0.9, 1.0, veto),
			lerpf(a.z, b.z, smoothstep(0.25, 0.95, veto))))
		var suora := B.yaw_to(-_sisaanpain())
		laukku.global_rotation.y = lerp_angle(suora, suora - (PI if lr == "_r" else -PI) * 0.5, smoothstep(0.25, 0.95, veto))
	tiina.set_override("spine_01", Vector3.RIGHT, -0.58 * ote * irti)
	tiina.set_override("spine_02", Vector3.RIGHT, -0.28 * ote * irti)
	_kasi_kahvaan(tiina, lr, ote * irti)
	if t < 2.4:
		return false
	_vapauta(tiina, lr)
	return true


func _ikkunaan(dt: float, t: float) -> bool:
	var p: Vector3 = vaunu.to_local(tiina.global_position)
	var kohde := Vector3(ovi.s * 1.08, ovi.LATTIA, ovi.oz - ovi.s * 0.10)  # vilkuttava oikea käsi mahtuu ikkunaan
	var v := kohde - p
	if v.length() > VAUHTI * dt:
		tiina.play("Walk", 0.2)
		tiina.global_position = vaunu.to_global(p + v.normalized() * VAUHTI * 0.7 * dt)
		return false
	tiina.play("Idle", 0.3)
	return _lippu.has("pois") or t > 6.0


func _sulje(_dt: float, t: float) -> bool:
	ovi.sulje()
	if ovi.auki > 0.0 or t < 0.5:
		return false
	for n: Node3D in [tiina, laukku]:
		n.reparent(ovi)  # kyydissä: kulkevat vaunun mukana
	valmis = true
	return true


## Tiina vilkuttaa oven ikkunasta (hyvastit.gd kutsuu, kun ovi on kiinni).
func vilkuta_ikkunasta(dt: float) -> void:
	_vilku_t += dt
	Vilkutus.aseta(tiina, "_r", _vilku_t + 0.9, smoothstep(0.3, 1.0, _vilku_t))


# --- Jussi -------------------------------------------------------------------------------------------------------------

## Käsi laukun kantokahvaan painolla w. Kahva kulkee laukun leveyssuunnassa.
func _kasi_kahvaan(ch: Node3D, lr: String, w: float) -> void:
	var inv := ch.global_transform.affine_inverse()
	var p: Vector3 = inv * (laukku.global_transform * Vector3(0, LAUKKU_KAHVA, 0))
	var ak: Vector3 = inv.basis * (laukku.global_transform.basis * Vector3(1, 0, 0))
	var olka: Vector3 = ch.bone_position("upperarm" + lr)
	var sv := signf(olka.x)
	var alas := (p - olka).normalized()
	# Kämmen kahvaa vasten: kahva eteenpäin = kämmen vartaloon päin, kahva poikittain = kämmen taaksepäin.
	var sisaan := ak.cross(Vector3.UP).normalized()
	if sisaan.dot(Vector3(-sv, 0, 0.9)) < 0.0:
		sisaan = -sisaan
	Ote.tartu(ch, lr, 0.016, p, ak, sisaan, alas, (olka + p) / 2.0 + Vector3(sv * 0.12, -0.05, 0.3))
	ch.set_ik_weight("arm" + lr, w)


func _vapauta(ch: Node3D, lr: String) -> void:
	ch.clear_grip(lr)
	ch.clear_ik_chain("arm" + lr)
	ch.set_override("spine_01", Vector3.RIGHT, 0.0)
	ch.set_override("spine_02", Vector3.RIGHT, 0.0)


func _tartu(_dt: float, t: float) -> bool:
	var ote := smoothstep(0.0, 0.5, t)
	_selka = -0.36 * ote
	jussi.set_override("spine_01", Vector3.RIGHT, _selka)
	_kasi_kahvaan(jussi, "_r", ote)
	if t < 0.55:
		return false
	_pito = jussi.global_transform.affine_inverse() * laukku.global_position
	return true


## Laukku kantajan mukana: nousee irti maasta ja asettuu sivulle, leveä puoli kulkusuuntaan.
func _kanna_laukkua(dt: float) -> void:
	_pito = _pito.lerp(Vector3(LAUKKU_SIVU, KANTO, -0.02), 1.0 - exp(-7.0 * dt))
	laukku.global_position = jussi.global_transform * _pito
	laukku.global_rotation.y = lerp_angle(laukku.global_rotation.y, jussi.global_rotation.y + PI * 0.5, 1.0 - exp(-9.0 * dt))
	_selka = move_toward(_selka, 0.0, dt * 1.0)
	jussi.set_override("spine_01", Vector3.RIGHT, _selka)
	jussi.set_override("spine_02", Vector3.BACK, 0.05)  # vartalo kallistuu painon vastapainoksi
	_kasi_kahvaan(jussi, "_r", 1.0)


func _kanna(dt: float, t: float) -> bool:
	if t <= dt:
		_reitti[jussi] = [_edessa(EDESSA + 0.75, 0.10)]
	return _kavele(dt, t, jussi, 0.0)


func _ovelle(dt: float, t: float) -> bool:
	if t <= dt:
		_reitti[jussi] = [_edessa(EDESSA + 0.32, 0.08)]
	return _kavele(dt, t, jussi, 0.0)


## Nosto kynnykselle kaksin käsin: laukku heilahtaa kahvasta eteen, kämmenet siirtyvät sen kyljille, ja se nousee rinnan
## korkeudelle ja menee askeleen mukana lattian reunalle. Kahvasta sitä ei voisi nostaa: käsi olisi olkapään yläpuolella.
func _nosta(_dt: float, t: float) -> bool:
	if t <= _dt:
		_alku = [laukku.global_position, laukku.global_rotation.y, jussi.global_position]
	var inv := vaunu.global_transform.affine_inverse()
	var a: Vector3 = inv * (_alku[0] as Vector3)
	var lava: float = (inv * (_alku[2] as Vector3)).y
	var j0: Vector3 = inv * (_alku[2] as Vector3)
	var kohde := _kynnys()
	var edessa := Vector3(j0.x - ovi.s * 0.37, lava + 0.40, lerpf(j0.z, kohde.z, 0.6))
	var ylhaalla := Vector3(j0.x - ovi.s * 0.40, kohde.y + 0.06, kohde.z)
	var p := a.lerp(edessa, smoothstep(0.0, 0.6, t))
	p = p.lerp(ylhaalla, smoothstep(0.75, 1.35, t))
	p = p.lerp(kohde + Vector3(0, 0.05 * (1.0 - smoothstep(1.65, 1.9, t)), 0), smoothstep(1.2, 1.75, t))
	laukku.global_position = vaunu.to_global(p)
	laukku.global_rotation.y = lerp_angle(_alku[1], B.yaw_to(-_sisaanpain()), smoothstep(0.05, 0.6, t))
	# Askel eteen laukun mukana.
	var askel := smoothstep(1.25, 1.8, t)
	jussi.global_position = vaunu.to_global(Vector3(lerpf(j0.x, ovi.s * NOSTO_X, askel), j0.y, lerpf(j0.z, kohde.z, askel)))
	if t > 1.2 and t < 1.75:
		jussi.play("Walk", 0.15, 0.7)
	else:
		jussi.play("Idle", 0.25)
	jussi.set_override("spine_02", Vector3.BACK, 0.05 * (1.0 - smoothstep(0.0, 0.4, t)))
	var kumarrus := maxf(smoothstep(0.1, 0.5, t) * (1.0 - smoothstep(0.8, 1.2, t)), smoothstep(1.3, 1.75, t))
	jussi.set_override("spine_01", Vector3.RIGHT, -KUMARRUS * kumarrus)
	if t < 0.32:
		_kasi_kahvaan(jussi, "_r", 1.0)
	else:
		if jussi.has_grip("_r"):
			_kahvalta = jussi._ik["arm_r"][3]
			jussi.clear_grip("_r")
		_kammen_kylkeen("_r", smoothstep(0.32, 0.70, t), _kahvalta)
	_kammen_kylkeen("_l", smoothstep(0.15, 0.6, t))
	if t < 1.95:
		return false
	_lippu["kynnyksella"] = true
	return true


## Kämmen laukun kapeaa kylkeä vasten, sormet eteenpäin: kädet puristavat laukkua sivuilta. mista = ranteen lähtöpaikka
## (hahmon avaruus): käsi kiertää sieltä nurkan ulkopuolelta kylkeen; ilman sitä se tulee animaation asennosta.
func _kammen_kylkeen(lr: String, w: float, mista := Vector3.INF) -> void:
	var inv := jussi.global_transform.affine_inverse()
	var olka: Vector3 = jussi.bone_position("upperarm" + lr)
	var sv := signf(olka.x)
	var kylki := Vector3(sv, 0, 0)
	var eteen := Vector3(0, 0.12, -1).normalized()
	# Kohta laukun kyljessä; nurkka kääntyy, joten kylki haetaan laukun akselista, joka osoittaa käden puolelle.
	var ax: Vector3 = inv.basis * (laukku.global_transform.basis * Vector3(1, 0, 0))
	var az: Vector3 = inv.basis * (laukku.global_transform.basis * Vector3(0, 0, 1))
	var ulos := maxf(absf(ax.x) * Helena.LAUKKU.x, absf(az.x) * Helena.LAUKKU.z) / 2.0
	var kosketus: Vector3 = inv * (laukku.global_position + Vector3(0, OTE_Y, 0)) + kylki * (ulos + 0.004) + Vector3(0, 0, 0.05)
	# Ranne: kämmenen keskikohta on 9 cm sormien suuntaan ja KAMMEN kämmenen puolelle.
	var ranne := kosketus - eteen * 0.09 + kylki * (KAMMEN + 0.13 * (1.0 - w))  # tullessa kaari laukun ulkopuolelta
	if mista != Vector3.INF:
		ranne = mista.lerp(ranne, w) + (kylki * 0.12 + Vector3(0, 0.05, 0.03)) * sin(PI * w)
	jussi.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, ranne, (olka + ranne) / 2.0 + Vector3(sv * 0.07, -0.30, 0.10))
	jussi.set_ik_orient("arm" + lr, Pose.palm_basis(jussi, lr, eteen, -kylki), 1.0)
	jussi.set_ik_weight("arm" + lr, w if mista == Vector3.INF else 1.0)
	jussi.set_open_hand(lr, w)


func _irti(_dt: float, t: float) -> bool:
	if not _lippu.has("tiina_otti"):
		_kammen_kylkeen("_l", 1.0)
		_kammen_kylkeen("_r", 1.0)
		_ajat[1] = 0.0001  # aika alkaa vasta, kun Tiinan käsi on kahvassa
		return false
	var w := 1.0 - smoothstep(0.0, 0.4, t)
	for lr: String in ["_l", "_r"]:
		jussi.set_ik_weight("arm" + lr, w)
		jussi.set_open_hand(lr, w)
	jussi.set_override("spine_01", Vector3.RIGHT, -KUMARRUS * w)
	if t < 0.42:
		return false
	for lr: String in ["_l", "_r"]:
		jussi.set_open_hand(lr, 0.0)
		_vapauta(jussi, lr)
	return true


## Askeleet taakse oven kääntösäteen ulkopuolelle: kääntyy, kävelee ja kääntyy takaisin ikkunaan päin.
func _pois(dt: float, t: float) -> bool:
	if t <= dt:
		_reitti[jussi] = [_edessa(EDESSA + 1.35, 0.35)]
	return _kavele(dt, t, jussi, 0.0)
