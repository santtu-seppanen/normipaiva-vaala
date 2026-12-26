extends Node3D
## Karhu: luurangollinen, turkillinen eläin (verkko assets/animals/karhu.res, tools/blender/karhu.py; turkki shaders/turkki.gdshader).
## Katsoo -Z:aan, origo maassa vartalon keskellä. Liikkeet lasketaan koodissa: jalkapohjat ovat maassa oikeasti (kahden nivelen IK) ja askel
## seuraa vauhtia. Käyttö:
##   var k := Karhu.new(); k.kerroksia = 24; add_child(k)
##   k.tila = "syo"; k.vauhti = 0.9; k.katse = piste (maailmassa) tai null; k.animoi(delta)
## Tilat: seiso, kavele (vauhti > 0 riittää), haistele, syo, pysty, istu. Laukka tulee vauhdista (> 3,5 m/s).
## Pää kääntyy kohti katsetta niin pitkälle kuin niska antaa. pennut: koko 0,45 ja paan_koko 1,25.

const VERKKO := preload("res://assets/animals/karhu.res")
const KARVAT := preload("res://assets/animals/karvat.res")
const TURKKI := preload("res://shaders/turkki.gdshader")
const B := preload("res://scripts/build.gd")

const PUOLET := ["_o", "_v"]

var kerroksia := 16  # turkin kerrokset: lähikuvaan 24, kauas 8
var savy := Color.WHITE  # yksilön väri (kerroin)
var koko := 1.0
var paan_koko := 1.0
var tila := "seiso"
var vauhti := 0.0  # m/s eteenpäin (liikuttaja siirtää solmua itse)
var katse: Variant = null  # Vector3 maailmassa
var kita := 0.0  # suun aukko 0..1
var maa := Callable()  # (Vector3 maailmassa) -> maan y; tyhjä = solmun taso
var pysty := 0.0  # 0 neljällä jalalla, 1 takajaloillaan

var luuranko: Skeleton3D
var _i := {}  # luun nimi -> indeksi
var _lepo := {}  # nimi -> paikka lepoasennossa (rungon kehyksessä)
var _emo := {}
var _q := {}  # nimi -> suunta (rungon kehyksessä)
var _p := {}  # nimi -> paikka
var _askel := 0.0
var _aika := 0.0
var _syo := 0.0
var _haistele := 0.0
var _istu := 0.0
var _kaanto := Vector2.ZERO  # pään kulma (yaw, pitch) rungon suunnasta
var _kavely := 0.0
var _laukka := 0.0
var _korva := 0.0
var _aineet: Array[ShaderMaterial] = []
var _hampaat: Array[MeshInstance3D] = []  # näkyvissä vain, kun suu on auki
var _kieli: MeshInstance3D


func _ready() -> void:
	scale = Vector3.ONE * koko
	luuranko = Skeleton3D.new()
	add_child(luuranko)
	for l: Array in VERKKO.get_meta("luut"):
		var n: String = l[0]
		_i[n] = luuranko.add_bone(n)
		_lepo[n] = l[2]
		_emo[n] = l[1]
		if l[1] != "":
			luuranko.set_bone_parent(_i[n], _i[l[1]])
		luuranko.set_bone_rest(_i[n], Transform3D(Basis.IDENTITY, (l[2] as Vector3) - (_lepo.get(l[1], Vector3.ZERO) as Vector3)))
	luuranko.reset_bone_poses()
	var mi := MeshInstance3D.new()
	mi.mesh = VERKKO
	luuranko.add_child(mi)
	mi.skeleton = mi.get_path_to(luuranko)
	var eka: ShaderMaterial = null
	var ed: ShaderMaterial = null
	for k in kerroksia + 1:
		var m := ShaderMaterial.new()
		m.shader = TURKKI
		m.set_shader_parameter("kuori", float(k) / kerroksia)
		m.set_shader_parameter("karvat", KARVAT)
		m.set_shader_parameter("savy", savy)
		m.set_shader_parameter("pituus", 0.062)
		if ed != null:
			ed.next_pass = m
		else:
			eka = m
		ed = m
		_aineet.append(m)
	mi.material_override = eka
	_osat()
	_aika = randf() * 20.0
	animoi(0.0)


## Silmät, sieraimet, kynnet, hampaat ja kieli: jäykät osat luissa.
func _osat() -> void:
	var kiilto := func(c: Color, r: float) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = r
		return m
	var paa := _kiinnike("paa")
	var pc: Vector3 = _lepo.paa
	for s: float in [-1.0, 1.0]:
		_osa(paa, B.sphere(0.0150, 14), Vector3(s * 0.0735, 0.974, -1.1235) - pc, kiilto.call(Color(0.055, 0.03, 0.018), 0.08))
		_osa(paa, B.sphere(0.0060, 8), Vector3(s * 0.0790, 0.9745, -1.1340) - pc, kiilto.call(Color(0.005, 0.005, 0.005), 0.05))
		_osa(paa, B.sphere(0.0085, 8), Vector3(s * 0.016, 0.934, -1.2760) - pc, kiilto.call(Color(0.008, 0.006, 0.006), 0.6), Vector3(0.95, 0.85, 0.5))
		_hampaat.append(_osa(paa, B.cyl(0.0008, 0.0055, 0.022, 7), Vector3(s * 0.030, 0.886, -1.214) - pc, kiilto.call(Color(0.86, 0.80, 0.66), 0.35), Vector3.ONE, Vector3(PI, 0, 0)))
	var leuka := _kiinnike("leuka")
	var lc: Vector3 = _lepo.leuka
	for s: float in [-1.0, 1.0]:
		_hampaat.append(_osa(leuka, B.cyl(0.0008, 0.0050, 0.020, 7), Vector3(s * 0.024, 0.888, -1.178) - lc, kiilto.call(Color(0.86, 0.80, 0.66), 0.35)))
	_kieli = _osa(leuka, B.sphere(0.022, 12), Vector3(0, 0.884, -1.150) - lc, kiilto.call(Color(0.62, 0.30, 0.31), 0.3), Vector3(1.0, 0.22, 2.2))
	var kynsi: StandardMaterial3D = kiilto.call(Color(0.20, 0.16, 0.12), 0.35)
	for p in PUOLET:
		var s := 1.0 if p == "_o" else -1.0
		for l: Array in [["ranne", 0.034, 0.602 + 0.036, 0.038, 0.062, 0.0072], ["nilkka", 0.030, -0.255 + 0.032, 0.032, 0.036, 0.0062]]:
			var k := _kiinnike(l[0] + p)
			for i in 5:
				var z := float(l[2]) - 0.008 * (i - 2) * (i - 2)
				for o in 2:  # kaareva kynsi kahdesta kartion palasta
					var pit: float = l[4]
					var a := -0.42 - 0.62 * o
					var alku := Vector3(s * 0.185 + (i - 2) * float(l[1]), float(l[3]) - 0.012 * o * (pit / 0.05), -z - 0.52 * pit * o)
					var osa := _osa(k, B.cyl(float(l[5]) * (0.12 if o == 1 else 0.68), float(l[5]) * (0.70 if o == 1 else 1.0), pit * 0.58, 7), alku - (_lepo[l[0] + p] as Vector3), kynsi)
					osa.basis = Basis(Vector3.RIGHT, -PI / 2.0 + a)
					osa.position += osa.basis.y * pit * 0.27


func _kiinnike(luu: String) -> BoneAttachment3D:
	var nimi := "K_" + luu
	if luuranko.has_node(nimi):
		return luuranko.get_node(nimi)
	var a := BoneAttachment3D.new()
	a.name = nimi
	luuranko.add_child(a)
	a.bone_name = luu
	return a


func _osa(p: Node3D, m: Mesh, at: Vector3, aine: Material, sc := Vector3.ONE, kierto := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = aine
	mi.position = at
	mi.rotation = kierto
	mi.scale = sc
	p.add_child(mi)
	return mi


# --- Liike --------------------------------------------------------------------------------------------------------------------------

## Luun paikka maailmassa (esim. "paa", "ranne_o").
func paikka(luu: String) -> Vector3:
	return luuranko.global_transform * (_p[luu] as Vector3)


## Kuonon kärki maailmassa.
func kuono() -> Vector3:
	return luuranko.global_transform * ((_p.paa as Vector3) + (_q.paa as Quaternion) * (Vector3(0, 0.925, -1.27) - (_lepo.paa as Vector3)))


## Solmu, joka seuraa päätä, ja silmien pinnat sen kehyksessä (yövahdin silmien kiilto).
func paasolmu() -> Node3D:
	return _kiinnike("paa")


func silmat() -> Array[Vector3]:
	return [Vector3(-0.0800, 0.974, -1.1400) - (_lepo.paa as Vector3), Vector3(0.0800, 0.974, -1.1400) - (_lepo.paa as Vector3)]


## Pään suunta maailmassa (kuonon osoittama).
func paan_suunta() -> Vector3:
	return (luuranko.global_transform.basis.orthonormalized() * ((_q.paa as Quaternion) * Vector3(0, -0.06, -1.0))).normalized()


static func _lahesty(v: float, kohde: float, nopeus: float, delta: float) -> float:
	return lerpf(v, kohde, 1.0 - exp(-nopeus * delta))


func animoi(delta: float) -> void:
	_aika += delta
	var liike := vauhti > 0.05
	_kavely = _lahesty(_kavely, 1.0 if liike else 0.0, 5.0, delta)
	_laukka = _lahesty(_laukka, 1.0 if vauhti > 3.5 else 0.0, 4.0, delta)
	pysty = move_toward(pysty, 1.0 if tila == "pysty" and not liike else 0.0, delta * 0.75)
	_syo = _lahesty(_syo, 1.0 if tila == "syo" and not liike else 0.0, 2.6, delta)
	_haistele = _lahesty(_haistele, 1.0 if tila == "haistele" else 0.0, 2.6, delta)
	_istu = _lahesty(_istu, 1.0 if tila == "istu" and not liike else 0.0, 2.2, delta)
	var r := smoothstep(0.0, 1.0, pysty)
	_askel = fposmod(_askel + delta * vauhti / koko / _askelmitta(), 1.0)
	var w := _askel * TAU
	# Runko: kävelyssä lantio keinuu ja säkä nousee vuorotellen.
	var keinu := _kavely * (1.0 - _laukka)
	var pitch := -0.05 * _syo + 0.03 * sin(w * 2.0) * keinu + _laukka * 0.13 * sin(w) + 0.62 * _istu
	var juuri := (_lepo.juuri as Vector3) + Vector3(0.022 * sin(w) * keinu, -0.012 - 0.012 * cos(w * 2.0) * keinu + _laukka * 0.07 * sin(w + 1.2) - 0.42 * _istu, 0.10 * _istu)
	juuri += Vector3(0.03 * sin(_aika * 0.9) * r, 0.035 * r, -0.05 * r)
	pitch = lerpf(pitch, 1.13 + 0.03 * sin(_aika * 0.8), r)
	var roll := 0.045 * sin(w) * keinu
	_q["juuri"] = Quaternion.from_euler(Vector3(pitch, 0.05 * sin(w) * keinu, roll))
	_p["juuri"] = juuri
	var kaari := 0.10 * r - 0.10 * _istu + 0.10 * _laukka * sin(w + 0.7)
	_luu("lanne", Vector3(kaari, -0.03 * sin(w) * keinu, -roll * 0.6))
	_luu("selka", Vector3(kaari, -0.03 * sin(w) * keinu, -roll * 0.6))
	_luu("rinta", Vector3(kaari * 0.6 - 0.10 * _syo - 0.12 * _istu, 0, -roll * 0.7))
	_paa(delta, r, w, keinu)
	_jalat(r, w, keinu)
	_vie()
	var hengitys := (0.5 + 0.5 * sin(_aika * (1.9 + 2.5 * _laukka))) * 0.011
	for m in _aineet:
		m.set_shader_parameter("hengitys", hengitys)


## Kääntää luuta emon suunnasta (kulmat: x ylös, y vasemmalle, z kallistus).
func _luu(n: String, e: Vector3) -> void:
	var emo: String = _emo[n]
	_q[n] = (_q[emo] as Quaternion) * Quaternion.from_euler(e)
	_p[n] = (_p[emo] as Vector3) + (_q[emo] as Quaternion) * ((_lepo[n] as Vector3) - (_lepo[emo] as Vector3))


## Kaula ja pää: suunta rungon kehyksessä (kaanto) jaetaan nikamille, joten pää katsoo samaan suuntaan rungon asennosta riippumatta.
func _paa(delta: float, r: float, w: float, keinu: float) -> void:
	var kohde := Vector2(0.10 * sin(w) * keinu, lerpf(-0.10, -0.20, keinu) + 0.03 * sin(w * 2.0 + 0.6) * keinu)
	if tila == "haistele":
		kohde += Vector2(0.35 * sin(_aika * 0.7), 0.30 + 0.05 * sin(_aika * 9.0))
	if r > 0.1:
		kohde = Vector2(0.45 * sin(_aika * 0.55), 0.0)
	if katse != null:
		var l := luuranko.global_transform.affine_inverse() * (katse as Vector3) - (_p.get("paa", _lepo.paa) as Vector3)
		kohde = Vector2(clampf(atan2(-l.x, -l.z), -1.25, 1.25), clampf(atan2(l.y, Vector2(l.x, l.z).length()), -0.6, 0.5))
	if tila == "syo":
		kohde = Vector2(0.16 * sin(_aika * 1.3), -1.12 + 0.07 * sin(_aika * 3.1))
	_kaanto = _kaanto.lerp(kohde, 1.0 - exp(-3.2 * delta)) if delta > 0.0 else kohde
	var y := _kaanto.x
	var x := _kaanto.y
	# Kaula kaartuu: syödessä koko kaula laskee, muuten pää kääntyy eniten.
	var osuus := {"kaula": [0.34, lerpf(0.42, 0.62, _syo)], "niska": [0.66, lerpf(0.66, 0.86, _syo)], "paa": [1.0, 1.0]}
	for n: String in osuus:
		var emo: String = _emo[n]
		var tavoite := Quaternion.from_euler(Vector3(x * float(osuus[n][1]) + 0.10 * (1.0 if n == "kaula" else 0.0) * (1.0 - _syo), y * float(osuus[n][0]), 0.0))
		# Pystyssä kaula jatkaa selkää ja taipuu eteen vasta päätä kohti.
		var pystyssa := (_q[emo] as Quaternion).slerp(tavoite, {"kaula": 0.28, "niska": 0.62, "paa": 1.0}[n])
		_q[n] = tavoite.slerp(pystyssa, r)
		_p[n] = (_p[emo] as Vector3) + (_q[emo] as Quaternion) * ((_lepo[n] as Vector3) - (_lepo[emo] as Vector3))
	var pureskelu := _syo * (0.10 + 0.10 * sin(_aika * 6.5))
	var auki := kita * 0.62 + pureskelu
	_luu("leuka", Vector3(0.055 - auki, 0, 0))
	_kieli.visible = auki > 0.05
	for h in _hampaat:
		h.visible = auki > 0.09
	_korva = _lahesty(_korva, 0.35 if katse != null else 0.0, 4.0, delta)
	for p in PUOLET:
		var s := 1.0 if p == "_o" else -1.0
		var varahdys := 0.25 * maxf(0.0, sin(_aika * 0.9 + s * 2.0) - 0.93) / 0.07 * sin(_aika * 30.0)
		_luu("korva" + p, Vector3(_korva * -0.3, s * (_korva * 0.5 + varahdys), 0))


## Matka, jonka ruho kulkee yhdessä askelkierrossa (m): tukijalka liukuu taakse saman verran, joten käpälä pysyy paikallaan maassa.
func _askelmitta() -> float:
	return lerpf(0.86, 1.75, _laukka)


func _jalat(r: float, w: float, keinu: float) -> void:
	var iso := _askelmitta() * _kavely
	for p in PUOLET:
		var s := 1.0 if p == "_o" else -1.0
		# Vaiheet: karhun kävely on lähes peitsaus (saman puolen jalat perätysten), laukassa takajalat ja etujalat pareittain.
		for etu in [false, true]:
			var vaihe: float = (0.0 if s > 0.0 else 0.5) + (0.18 if etu else 0.0)
			var laukkavaihe: float = (0.52 if etu else 0.0) + (0.07 if s > 0.0 else 0.0)
			var v := fposmod(_askel + (laukkavaihe if _laukka > 0.5 else vaihe), 1.0)
			var tuki := lerpf(0.64, 0.38, _laukka)
			var dz: float
			var nosto := 0.0
			var kasva := 0.0  # käpälän kallistus: varvas alas nostossa
			if v < tuki:
				dz = lerpf(-0.5, 0.5, v / tuki)
				kasva = -0.55 * smoothstep(0.80, 1.0, v / tuki)
			else:
				var u := (v - tuki) / (1.0 - tuki)
				dz = lerpf(0.5, -0.5, smoothstep(0.0, 1.0, u))
				nosto = sin(u * PI)
				kasva = lerpf(-0.75, 0.22, smoothstep(0.0, 0.8, u))
			if etu:
				_etujalka(p, s, r, dz * iso * tuki, nosto * lerpf(0.11, 0.24, _laukka) * _kavely, kasva * _kavely)
			else:
				_takajalka(p, s, r, dz * iso * tuki, nosto * lerpf(0.09, 0.20, _laukka) * _kavely, kasva * _kavely)


func _maan_y(l: Vector3) -> float:
	if not maa.is_valid():
		return 0.0
	var g := luuranko.global_transform * Vector3(l.x, 0.0, l.z)
	return clampf((float(maa.call(g)) - g.y) / koko, -0.25, 0.25)


func _etujalka(p: String, s: float, r: float, dz: float, nosto: float, kasva: float) -> void:
	# Lapa liukuu askeleen mukana.
	_luu("lapa" + p, Vector3(-dz * 0.45 * (1.0 - r), 0, 0))
	_p["olka" + p] = (_p["lapa" + p] as Vector3) + (_q["lapa" + p] as Quaternion) * ((_lepo["olka" + p] as Vector3) - (_lepo["lapa" + p] as Vector3))
	var lepo: Vector3 = _lepo["ranne" + p]
	var maassa := Vector3(lepo.x - s * 0.045 * _kavely, lepo.y, lepo.z + dz) + Vector3(s * 0.05 * _syo, 0, -0.03 * _syo)
	maassa.y += _maan_y(maassa) + nosto
	# Pystyssä käpälät roikkuvat rinnan edessä.
	var rq: Quaternion = _q["rinta"]
	var roikkuu := (_p["olka" + p] as Vector3) + rq * Vector3(-s * 0.05, -0.36 + 0.02 * sin(_aika * 1.7 + s), -0.10) + Vector3(0, -0.10, 0)
	var kohde := maassa.lerp(roikkuu, r)
	var suunta := Quaternion.from_euler(Vector3(kasva, s * 0.14 * _kavely, 0)).slerp(rq * Quaternion.from_euler(Vector3(-2.15, 0, 0)), r)
	_raaja("olka" + p, "kyynar" + p, "ranne" + p, kohde, Vector3(s * 0.25, 0, 1.0).lerp(Vector3(s * 0.7, -0.8, 0.5), r), suunta)


func _takajalka(p: String, s: float, r: float, dz: float, nosto: float, kasva: float) -> void:
	_p["lonkka" + p] = (_p["juuri"] as Vector3) + (_q["juuri"] as Quaternion) * ((_lepo["lonkka" + p] as Vector3) - (_lepo["juuri"] as Vector3))
	var lepo: Vector3 = _lepo["nilkka" + p]
	var k := lepo + Vector3(s * 0.04 * r, 0, dz - 0.13 * r) + Vector3(s * 0.10, 0, -0.34) * _istu
	k.y += _maan_y(k) + nosto - minf(kasva, 0.0) * 0.16
	_raaja("lonkka" + p, "polvi" + p, "nilkka" + p, k, Vector3(s * (0.18 + 0.5 * _istu), 0.0, -1.0), Quaternion.from_euler(Vector3(kasva, -s * (0.10 + 0.25 * r + 0.3 * _istu), 0)))


## Kahden nivelen raaja: a (olka tai lonkka) paikallaan, c (ranne tai nilkka) kohteeseen, b taipuu suuntaan napa.
func _raaja(a: String, b: String, c: String, kohde: Vector3, napa: Vector3, suunta: Quaternion) -> void:
	var pa: Vector3 = _p[a]
	var l1 := (_lepo[b] as Vector3).distance_to(_lepo[a])
	var l2 := (_lepo[c] as Vector3).distance_to(_lepo[b])
	var v := kohde - pa
	var d := clampf(v.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.992)
	var e := v.normalized()
	var n := (napa - e * napa.dot(e)).normalized()
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var y := sqrt(maxf(l1 * l1 - x * x, 0.0))
	_p[b] = pa + e * x + n * y
	_p[c] = pa + e * d
	# Luun suunta: lepoasennon luuvektori ja taipumistaso uusiin.
	_q[a] = _suuntaa(_lepo[a], _lepo[b], pa, _p[b], a, n)
	_q[b] = _suuntaa(_lepo[b], _lepo[c], _p[b], _p[c], a, n)
	_q[c] = suunta


func _suuntaa(l0: Vector3, l1: Vector3, p0: Vector3, p1: Vector3, a: String, n: Vector3) -> Quaternion:
	var napa0 := Vector3(0, 0, 1.0) if a.begins_with("olka") else Vector3(0, 0, -1.0)
	return (_kehys(p1 - p0, n) * _kehys(l1 - l0, napa0).inverse()).get_rotation_quaternion()


static func _kehys(y: Vector3, n: Vector3) -> Basis:
	var yy := y.normalized()
	var z := (n - yy * n.dot(yy)).normalized()
	return Basis(yy.cross(z), yy, z)


## Asennot luurankoon.
func _vie() -> void:
	for n: String in _i:
		var emo: String = _emo[n]
		if emo == "":
			luuranko.set_bone_pose_position(_i[n], _p[n])
			luuranko.set_bone_pose_rotation(_i[n], _q[n])
			continue
		var qi := (_q[emo] as Quaternion).inverse()
		luuranko.set_bone_pose_position(_i[n], qi * ((_p[n] as Vector3) - (_p[emo] as Vector3)))
		luuranko.set_bone_pose_rotation(_i[n], qi * (_q[n] as Quaternion))
	if paan_koko != 1.0:
		luuranko.set_bone_pose_scale(_i["paa"], Vector3.ONE * paan_koko)
