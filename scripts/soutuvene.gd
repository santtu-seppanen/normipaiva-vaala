extends RefCounted
## Puinen soutuvene: limisaumalaudoitus kuudesta laudasta kylkeä kohden, köli ja keulavannas, kaaret, parraslistat, tuhdot,
## pohjalaudat, peräpeili ja hankaimissa airot, joiden lavat osuvat vedon aikana veteen. Esikuvat Wikimedia Commons, luokka
## Rowboats in Finland. Keula on -Z. Vene kelluu, kun origo on KELLUU metriä vedenpinnan yläpuolella: pohjalaudat jäävät
## silloin juuri pinnan yläpuolelle, eikä järven pinta näy veneen sisällä. Verkot lasketaan kerran.
## Käyttö: var airot := Soutuvene.rakenna(parent, {"airot_sisalla": true, "vari": Color(...)}) -> kääntöpisteet [vasen, oikea]
## (lapsi 0 = airo), airot(airot, vaihe, vedossa) ja istu(soutaja), tartu(soutaja, airot) joka ruudussa.

const Contact := preload("res://scripts/contact.gd")
const Lukko := preload("res://scripts/lukko.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Ote := preload("res://scripts/ote.gd")
const Vehicles := preload("res://scripts/vehicles.gd")

const KELLUU := 0.12
const LATTIA := -0.055  # pohjalautojen yläpinta
const TUHTO := Vector2(0.215, -0.3)  # soututuhdon yläpinta (y) ja keskikohta (z)
const HANKAIN_Z := -0.72
const HANKAIN_Y := 0.43
const VIHREA := Color(0.19, 0.31, 0.23)
const NAKYY := 260.0  # m
const LAUTOJA := 6
const SUB := 5
## Poikkileikkaukset: [z, puolileveys, parras y, köli y, pulleus]; keulassa laudat päättyvät vantaaseen (VANNAS, z ja y).
const LEIKKAUS := [[-1.55, 0.375, 0.415, -0.2, 1.7], [-1.05, 0.535, 0.365, -0.215, 2.1], [-0.55, 0.61, 0.335, -0.22, 2.4], [-0.05, 0.635, 0.32, -0.22, 2.5], [0.45, 0.63, 0.32, -0.22, 2.5],
	[0.95, 0.595, 0.335, -0.215, 2.4], [1.3, 0.555, 0.35, -0.205, 2.3], [1.58, 0.505, 0.37, -0.19, 2.2]]
const VANNAS := [Vector2(-1.78, -0.2), Vector2(-1.97, -0.1), Vector2(-2.09, 0.03), Vector2(-2.17, 0.18), Vector2(-2.225, 0.345), Vector2(-2.27, 0.53)]
const PAKSU := 0.011  # laudan paksuus
const LIMI := 0.009  # limisauman porras
const AIRO_SISA := 0.52  # airon kahvan pää hankaimesta
const AIRO_ULKO := 1.98  # lavan kärki hankaimesta
const LAVAN_KESKI := 1.72
const KAHVA := 0.445  # käden paikka hankaimesta sisäänpäin
const KAHVA_R := 0.0175
const VEDESSA := 0.385  # rad: airon kallistus, kun lapa on vedessä
const ILMASSA := 0.26
const SOUTO := 0.42  # rad: airon heilahdus eteen ja taakse

static var _verkot := {}


static func rakenna(parent: Node3D, o := {}) -> Array[Node3D]:
	var v: Dictionary = Lukko.hae(_verkot, "vene") if Lukko.on(_verkot, "vene") else {}
	if v.is_empty():
		v = _laske()
		Lukko.aseta(_verkot, "vene", v)
	var runko := MeshInstance3D.new()
	runko.name = "Vene"
	runko.mesh = v.runko
	runko.visibility_range_end = NAKYY
	var vari: Color = o.get("vari", VIHREA)
	for i in v.runko.get_surface_count():
		if v.runko.surface_get_material(i) == _puu("maali"):
			runko.set_surface_override_material(i, _puu("maali", vari))
	parent.add_child(runko)
	var airot_: Array[Node3D] = []
	for s: float in [-1.0, 1.0]:
		var pv := Node3D.new()
		pv.name = "AiroV" if s < 0.0 else "AiroO"
		pv.set_meta("puoli", s)
		parent.add_child(pv)
		var airo := Node3D.new()
		pv.add_child(airo)
		var mi := MeshInstance3D.new()
		mi.mesh = v.airo
		mi.visibility_range_end = NAKYY
		mi.rotation.y = 0.0 if s > 0.0 else PI
		airo.add_child(mi)
		airot_.append(pv)
	taita(airot_, o.get("airot_sisalla", false))
	return airot_


## Airot veneen sisään tuhtojen päälle (sisalla) tai hankaimiin lavat ilmassa. vain_vasen: molemmat vasemmalle laidalle,
## jolloin oikea puoli on vapaa (verkon nosto).
static func taita(airot_: Array[Node3D], sisalla: bool, vain_vasen := false) -> void:
	for i in airot_.size():
		var pv := airot_[i]
		var s: float = pv.get_meta("puoli")
		var airo: Node3D = pv.get_child(0)
		if sisalla:
			var x := s * 0.36
			if vain_vasen:
				x = -0.42 if s < 0.0 else -0.25
			pv.position = Vector3(x, TUHTO.x + 0.03, -0.62 if s < 0.0 else -0.55)
			pv.rotation = Vector3(0, -s * (PI / 2.0 - 0.035 * (0.0 if vain_vasen else 1.0)), 0)
			airo.rotation = Vector3(PI / 2.0, 0, 0)  # lapa lappeelleen
		else:
			pv.position = Vector3(s * hankain_x(), HANKAIN_Y, HANKAIN_Z)
			pv.rotation = Vector3.ZERO
			airo.rotation = Vector3(0, 0, -s * ILMASSA)


## Soudun vaihe 0..1: 0 = lapa edessä ja painuu veteen, 0,5 = lapa takana ja nousee, sitten palautus ilmassa. vedossa[i] =
## liikkuuko airo; muuten se on levossa lapa ilmassa.
static func airot(airot_: Array[Node3D], vaihe: float, vedossa := [true, true]) -> void:
	var k := vaihe * TAU
	for i in airot_.size():
		var s: float = airot_[i].get_meta("puoli")
		airot_[i].rotation = Vector3(0, s * SOUTO * cos(k) if vedossa[i] else 0.0, 0)
		var veto := smoothstep(-0.12, 0.3, sin(k)) if vedossa[i] else 0.0
		(airot_[i].get_child(0) as Node3D).rotation = Vector3(0, 0, -s * lerpf(ILMASSA, VEDESSA, veto))


## Soutaja tuhdolle kasvot keulaan: lantio penkin pintaan ja jalkapohjat pohjalaudoille. nojaa = 0..1 vartalo eteen.
## Jalat ovat tarpeeksi edessä, jotta polvet jäävät käsien alle: muuten kyynärvarsi menee vedon lopussa polven läpi ja
## lapimenot.gd siirtää käden irti airosta (haettu laskemalla, vene_kuvat.gd --osa=mitta).
static func istu(ch: Node3D, nojaa := 0.3) -> void:
	if not ch.has_meta("soutaja"):
		ch.set_meta("soutaja", true)
		ch.play("Sitting_Idle", 0.0)
		ch.anim.advance(0.01)
	ch.rotation = Vector3.ZERO
	ch.position = Vector3(0, TUHTO.x + 0.1, TUHTO.y + 0.02) - ch.bone_position("pelvis")
	ch.set_override("spine_01", Vector3.RIGHT, -lerpf(0.0, 0.44, nojaa))
	ch.set_override("Head", Vector3.RIGHT, lerpf(0.0, 0.32, nojaa))
	var inv := ch.transform.affine_inverse()
	var sk: Skeleton3D = ch.skeleton
	var nilkka: float = (ch.model.transform * sk.transform * sk.get_bone_global_rest(sk.find_bone("foot_l")).origin).y
	for lr: String in ["_l", "_r"]:
		var s := -1.0 if lr == "_l" else 1.0
		ch.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, inv * Vector3(0.12 * s, LATTIA + 0.023 + nilkka, TUHTO.y - 0.75), inv * Vector3(0.16 * s, 1.0, TUHTO.y - 0.5))
		ch.set_ik_orient("leg" + lr, (inv.basis * Contact.foot_basis(ch, lr, true)).orthonormalized(), 1.0)


## Kädet airojen kahvoille: sylinteriote kahvan akselille, kämmen päältä ja kyynärpäät lähellä kylkiä, jolloin ranteet pysyvät
## rajoissaan koko vedon (haettu laskemalla, vene_kuvat.gd).
static func tartu(ch: Node3D, airot_: Array[Node3D]) -> void:
	for i in 2:
		var s: float = airot_[i].get_meta("puoli")
		var airo: Node3D = airot_[i].get_child(0)
		var xf := airot_[i].transform * airo.transform
		ota(ch, "_l" if s < 0.0 else "_r", xf * Vector3(-s * KAHVA, 0, 0), xf.basis.x, KAHVA_R, Vector3(0, -0.85, -0.15), Vector3(-0.35 * s, 0.3, -1), Vector3(0.35 * s, 0.3, TUHTO.y + 0.05))


## Käsi lr tangolle (piste p, akseli, säde) veneen avaruudessa; sormien ote ratkaistaan kerran sädettä kohden.
static func ota(ch: Node3D, lr: String, p: Vector3, akseli: Vector3, sade: float, sisaan: Vector3, sormet: Vector3, kyynar: Vector3) -> void:
	var avain := "soutu_ote%s_%d" % [lr, roundi(sade * 10000.0)]
	if not ch.has_meta(avain):
		var opts := {"oblique": 0.12, "sivuava": true}
		ch.set_meta(avain, Ote.solve(ch, lr, sade, opts, Ote.fit(ch, lr, sade, opts)))
	var g: Dictionary = ch.get_meta(avain)
	if g.is_empty():
		return
	if ch.get_meta("soutu_nyt" + lr, "") != avain:
		ch.set_meta("soutu_nyt" + lr, avain)
		ch.set_grip(lr, g.rots)
	var inv := ch.transform.affine_inverse()
	var k := Ote.kasi(g, inv * p, inv.basis * akseli, inv.basis * sisaan, inv.basis * sormet)
	ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, k.origin, inv * kyynar)
	ch.set_ik_orient("arm" + lr, k.basis, 1.0)


## Soutajan ohjaus pois (toinen asento samalle hahmolle).
static func irrota(ch: Node3D) -> void:
	for lr: String in ["_l", "_r"]:
		ch.clear_ik_chain("arm" + lr)
		ch.clear_ik_chain("leg" + lr)
		ch.remove_meta("soutu_nyt" + lr)
		ch.clear_grip(lr)
	ch.set_override("spine_01", Vector3.RIGHT, 0.0)
	ch.set_override("Head", Vector3.RIGHT, 0.0)
	ch.remove_meta("soutaja")


# --- Verkot --------------------------------------------------------------------------------------------------------

static func _puu(nimi: String, vari := VIHREA) -> ShaderMaterial:
	var avain := "puu_" + nimi + (vari.to_html() if nimi == "maali" else "")
	if Lukko.on(_verkot, avain):
		return Lukko.hae(_verkot, avain)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/lauta.gdshader")
	m.set_shader_parameter("pinta_tex", load("res://assets/luonto/pinnat.png"))
	var t: Array = {"maali": [vari, 1.0, 0.5], "lakka": [Color(0.5, 0.29, 0.13), 0.0, 0.42], "sisus": [Color(0.47, 0.35, 0.23), 0.0, 0.8], "tuhto": [Color(0.58, 0.44, 0.28), 0.0, 0.7],
		"pohja": [Color(0.42, 0.33, 0.24), 0.0, 0.85], "airo": [Color(0.66, 0.5, 0.31), 0.0, 0.5], "tumma": [Color(0.09, 0.07, 0.05), 0.0, 0.95]}[nimi]
	m.set_shader_parameter("vari", t[0])
	m.set_shader_parameter("maali", t[1])
	m.set_shader_parameter("karheus", t[2])
	m.set_shader_parameter("akseli", Vector3.RIGHT if nimi in ["tuhto", "airo"] else Vector3.BACK)
	Lukko.aseta(_verkot, avain, m)
	return m


static func _teras() -> StandardMaterial3D:
	return Vehicles._mat("vene_teras", Color(0.58, 0.59, 0.6), 0.45, 0.45)


## Poikkileikkauksen piste kaarta pitkin osuudella t (0 = köli, 1 = parras).
static func _sektio(l: Array, a: float) -> Vector2:
	var e := 2.0 / float(l[4])
	return Vector2(float(l[1]) * pow(sin(a), e), lerpf(l[3], l[2], 1.0 - pow(maxf(cos(a), 0.0), e)))


## Lautojen reunaviivat keulasta perään (oikea puoli): [viiva 0..LAUTOJA] -> PackedVector3Array.
static func _viivat() -> Array:
	var leikkaus := []
	for l: Array in LEIKKAUS:  # tasavälein kaaren pituutta pitkin, joten laudat ovat yhtä leveitä
		var p := [Vector2(0, l[3])]
		var pit := [0.0]
		for k in 90:
			p.append(_sektio(l, (k + 1) / 90.0 * PI / 2.0))
			pit.append(float(pit[-1]) + (p[-1] as Vector2).distance_to(p[-2]))
		var r := []
		for j in LAUTOJA + 1:
			var tavoite: float = float(pit[-1]) * j / LAUTOJA
			var k := 0
			while k < 89 and float(pit[k + 1]) < tavoite:
				k += 1
			var q: Vector2 = (p[k] as Vector2).lerp(p[k + 1], clampf((tavoite - float(pit[k])) / maxf(float(pit[k + 1]) - float(pit[k]), 1e-6), 0.0, 1.0))
			r.append(Vector3(maxf(q.x, 0.018), q.y, l[0]))
		leikkaus.append(r)
	var vannas := Muoto.kaari(VANNAS.map(func(v: Vector2) -> Vector3: return Vector3(0, v.y, v.x)), 6)
	var out := []
	for j in LAUTOJA + 1:
		var f := float(j) / LAUTOJA * (vannas.size() - 1)
		var a := vannas[int(f)].lerp(vannas[mini(int(f) + 1, vannas.size() - 1)], f - int(f))
		var pts := [Vector3(0.018, a.y, a.z)]
		for r: Array in leikkaus:
			pts.append(r[j])
		out.append(Muoto.kaari(pts, SUB))
	return out


## Lautaviivojen pisteet kohdassa z (köliltä partaalle).
static func _poikki(viivat: Array, z: float) -> Array:
	var out := []
	for v: PackedVector3Array in viivat:
		var p := Vector3(0.018, v[0].y, z)
		for i in v.size() - 1:
			if v[i].z <= z and z <= v[i + 1].z:
				p = v[i].lerp(v[i + 1], (z - v[i].z) / maxf(v[i + 1].z - v[i].z, 1e-6))
				break
		out.append(p)
	return out


## Sisäpinnan etäisyys keskilinjasta korkeudella y kohdassa z.
static func _sisa(viivat: Array, z: float, y: float) -> float:
	var r := _poikki(viivat, z)
	var x: float = r[0].x
	for j in r.size() - 1:
		var a: Vector3 = r[j]
		var b: Vector3 = r[j + 1]
		if a.y <= y and y <= b.y:
			x = lerpf(a.x, b.x, (y - a.y) / maxf(b.y - a.y, 1e-6))
	return maxf(x - PAKSU, 0.0)


static func hankain_x() -> float:
	if not Lukko.on(_verkot, "hankain_x"):
		Lukko.aseta(_verkot, "hankain_x", (_poikki(_viivat(), HANKAIN_Z)[LAUTOJA] as Vector3).x)
	return Lukko.hae(_verkot, "hankain_x")


static func _peili(r: Array) -> PackedVector3Array:
	return PackedVector3Array(r.map(func(p: Vector3) -> Vector3: return Vector3(-p.x, p.y, p.z)))


static func _laske() -> Dictionary:
	var u := Muoto.new()
	var v := _viivat()
	var n: int = (v[0] as PackedVector3Array).size()
	var maali := _puu("maali")
	var lakka := _puu("lakka")
	var sisus := _puu("sisus")
	# Laudat: alareuna edellisen laudan päällä (limi), ulkopuoli maalattu, ylin lauta lakattu, sisäpuoli tervattu puu.
	for j in LAUTOJA:
		var ulko := []
		var sisa := []
		for i in n:
			var a: Vector3 = v[j][i]
			var b: Vector3 = v[j + 1][i]
			var d := (b - a)
			d.z = 0.0
			d = d.normalized() if d.length() > 1e-5 else Vector3.UP
			var ulos := Vector3(d.y, -d.x, 0)
			if j > 0:
				a += (ulos * LIMI - d * 0.016) * smoothstep(0.0, 4.0, float(i))
			var puoli := ulos * PAKSU * 0.5
			ulko.append([a, b, b - puoli, a - puoli])
			sisa.append([a - puoli, b - puoli, b - puoli * 2.0, a - puoli * 2.0])
		for s in 2:
			u.loft(ulko.map(func(r: Array) -> PackedVector3Array: return PackedVector3Array(r) if s == 0 else _peili(r)), lakka if j == LAUTOJA - 1 else maali)
			u.loft(sisa.map(func(r: Array) -> PackedVector3Array: return PackedVector3Array(r) if s == 0 else _peili(r)), sisus)
	# Köli ja keulavannas samaa puuta.
	u.levy(PackedVector2Array([Vector2(-2.33, 0.605), Vector2(-2.312, 0.52), Vector2(-2.268, 0.335), Vector2(-2.213, 0.165), Vector2(-2.13, 0.005), Vector2(-2.005, -0.135), Vector2(-1.8, -0.238), Vector2(-1.5, -0.262),
		Vector2(1.6, -0.245), Vector2(1.6, -0.18), Vector2(-1.5, -0.195), Vector2(-1.77, -0.185), Vector2(-1.945, -0.085), Vector2(-2.065, 0.045), Vector2(-2.145, 0.195), Vector2(-2.2, 0.355), Vector2(-2.235, 0.53), Vector2(-2.245, 0.605)]), 0.021, 0.006, lakka)
	# Peräpeili: laudat ulkoa maalattu, yläreuna loivalla kaarella.
	var pera := []
	for j in LAUTOJA + 1:
		var p: Vector3 = v[j][n - 1]
		pera.append(Vector2(maxf(p.x - PAKSU * 0.9, 0.0), p.y + (0.006 if j == 0 else 0.0)))
	var yla: float = pera[-1].y
	for k in 4:
		var x: float = pera[LAUTOJA].x * (1.0 - (k + 1) / 5.0)
		pera.append(Vector2(x, yla + 0.035 * (1.0 - pow(x / pera[LAUTOJA].x, 2.0))))
	var peili := func(z: float) -> PackedVector3Array:
		var q := PackedVector3Array()
		for p: Vector2 in pera:
			q.append(Vector3(p.x, p.y, z))
		q.append(Vector3(0, yla + 0.035, z))
		for k in pera.size():
			var p: Vector2 = pera[pera.size() - 1 - k]
			q.append(Vector3(-p.x, p.y, z))
		return q
	u.loft([peili.call(1.545), peili.call(1.561)], sisus)
	u.loft([peili.call(1.561), peili.call(1.577)], maali)
	# Parraslistat ylimmän laudan reunan molemmin puolin vantaasta peräpeiliin.
	var parras := []
	for i in n:
		var p: Vector3 = v[LAUTOJA][i]
		var t: Vector3 = v[LAUTOJA][mini(i + 1, n - 1)] - v[LAUTOJA][maxi(i - 1, 0)]
		var ulos := Vector3(t.z, 0, -t.x).normalized()
		var lev := lerpf(0.018, 0.03, smoothstep(0.0, 5.0, float(i)))
		parras.append(Muoto.soikio(p + Vector3(0, 0.002, 0.012 if i == n - 1 else 0.0) - ulos * PAKSU * 0.5, ulos * lev, Vector3(0, 0.018, 0), 12, 6.0))
	u.loft(parras, _puu("tuhto"))
	u.loft(parras.map(func(r: PackedVector3Array) -> PackedVector3Array: return _peili(Array(r))), _puu("tuhto"))
	# Keulan ja perän polvilevyt.
	var keula := []
	for i in 4:
		var p: Vector3 = v[LAUTOJA][i]
		keula.append(PackedVector3Array([Vector3(-p.x, p.y + 0.01, p.z), Vector3(p.x, p.y + 0.01, p.z), Vector3(p.x, p.y - 0.014, p.z), Vector3(-p.x, p.y - 0.014, p.z)]))
	u.loft(keula, _puu("tuhto"))
	for s: float in [-1.0, 1.0]:
		var kulma := []
		for y: float in [-0.012, 0.012]:
			var a: Vector3 = _poikki(v, 1.54)[LAUTOJA]
			var b: Vector3 = _poikki(v, 1.36)[LAUTOJA]
			kulma.append(PackedVector3Array([Vector3(s * (a.x - 0.012), a.y + y, 1.545), Vector3(s * (b.x - 0.02), b.y + y, 1.36), Vector3(s * (a.x - 0.1), a.y + y, 1.475), Vector3(s * (a.x - 0.2), a.y + y, 1.545)]))
		u.loft(kulma, _puu("tuhto"))
	# Kaaret laudoituksen sisäpintaa pitkin partaalta partaalle.
	for z: float in [-1.75, -1.45, -1.1, -0.75, -0.42, -0.08, 0.26, 0.6, 0.94, 1.27]:
		var r := _poikki(v, z)
		var reitti := []
		for j in LAUTOJA + 1:
			reitti.append(r[LAUTOJA - j])
		for j in LAUTOJA:
			var p: Vector3 = r[j + 1]
			reitti.append(Vector3(-p.x, p.y, p.z))
		reitti[LAUTOJA] = Vector3(0, r[0].y, z)
		reitti[0] = (reitti[0] as Vector3) - Vector3(0, 0.02, 0)
		reitti[-1] = (reitti[-1] as Vector3) - Vector3(0, 0.02, 0)
		var renkaat := []
		for k in reitti.size():
			var t: Vector3 = (reitti[mini(k + 1, reitti.size() - 1)] - reitti[maxi(k - 1, 0)]).normalized()
			var sis := Vector3(t.y, -t.x, 0)  # kulku oikealta partaalta kölille ja ylös: sisäpuoli
			if sis.dot(Vector3(0, 0.6, 0) - Vector3(reitti[k].x, reitti[k].y, 0)) < 0.0:
				sis = -sis
			var p: Vector3 = reitti[k]
			renkaat.append(PackedVector3Array([p + sis * PAKSU * 0.9 + Vector3(0, 0, -0.013), p + sis * PAKSU * 0.9 + Vector3(0, 0, 0.013), p + sis * 0.026 + Vector3(0, 0, 0.01), p + sis * 0.026 + Vector3(0, 0, -0.01)]))
		u.loft(renkaat, sisus, true, 60.0)
	# Vedenpitävä tumma pohja raoista näkymään ja sen päällä pohjalaudat pituussuuntaan.
	var zt := []
	for i in 22:
		zt.append(lerpf(-1.88, 1.543, i / 21.0))
	u.loft(zt.map(func(z: float) -> PackedVector3Array:
		var x := _sisa(v, z, LATTIA - 0.03) + 0.006
		return PackedVector3Array([Vector3(-x, LATTIA - 0.022, z), Vector3(x, LATTIA - 0.022, z), Vector3(x, LATTIA - 0.034, z), Vector3(-x, LATTIA - 0.034, z)])), _puu("tumma"))
	for k in range(-4, 5):
		var x0 := k * 0.108 - 0.051
		var x1 := k * 0.108 + 0.051
		var renkaat := []
		for z: float in zt:
			if z < -1.7:
				continue
			var raja := _sisa(v, z, LATTIA - 0.018) - 0.004
			var a := clampf(x0, -raja, raja)
			var b := clampf(x1, -raja, raja)
			if b - a < 0.02:
				if renkaat.is_empty():
					continue
				break
			renkaat.append(PackedVector3Array([Vector3(a, LATTIA, z), Vector3(b, LATTIA, z), Vector3(b, LATTIA - 0.018, z), Vector3(a, LATTIA - 0.018, z)]))
		if renkaat.size() > 1:
			u.loft(renkaat, _puu("pohja"))
	# Tuhtolistat kaarien päällä ja tuhdot niiden varassa: keula, soutaja ja perä.
	for s: float in [-1.0, 1.0]:
		var lista := []
		for i in 14:
			var z := lerpf(-1.62, 1.535, i / 13.0)
			var x := s * (_sisa(v, z, 0.155) - 0.022)
			lista.append(PackedVector3Array([Vector3(x + 0.009, 0.178, z), Vector3(x + 0.009, 0.132, z), Vector3(x - 0.009, 0.132, z), Vector3(x - 0.009, 0.178, z)]))
		u.loft(lista, sisus)
	for t: Vector3 in [Vector3(-1.36, 0.205, 0.12), Vector3(TUHTO.y, TUHTO.x, 0.125), Vector3(1.4, 0.205, 0.138)]:
		var renkaat := []
		for q: Vector2 in [Vector2(-1.0, 0.006), Vector2(-0.95, 0.0), Vector2(-0.4, 0.0), Vector2(0.0, 0.0), Vector2(0.4, 0.0), Vector2(0.95, 0.0), Vector2(1.0, 0.006)]:
			var z := t.x + q.x * t.z
			var xy := _sisa(v, z, t.y - 0.004) - 0.003
			var xa := _sisa(v, z, t.y - 0.026) - 0.003
			renkaat.append(PackedVector3Array([Vector3(-xy, t.y - q.y, z), Vector3(xy, t.y - q.y, z), Vector3(xa, t.y - 0.028 + q.y, z), Vector3(-xa, t.y - 0.028 + q.y, z)]))
		u.loft(renkaat, _puu("tuhto"), true, 30.0)
	# Hankaimet: puupalikka partaalla ja teräshaarukka.
	var g: Vector3 = _poikki(v, HANKAIN_Z)[LAUTOJA]
	for s: float in [-1.0, 1.0]:
		var palikka := []
		for q: Vector2 in [Vector2(-0.11, 0.022), Vector2(-0.075, 0.046), Vector2(0.075, 0.046), Vector2(0.11, 0.022)]:
			var gz: Vector3 = _poikki(v, HANKAIN_Z + q.x)[LAUTOJA]
			palikka.append(PackedVector3Array([Vector3(s * (gz.x - 0.03), gz.y + 0.012, gz.z), Vector3(s * (gz.x + 0.018), gz.y + 0.012, gz.z), Vector3(s * (gz.x + 0.018), gz.y + q.y, gz.z), Vector3(s * (gz.x - 0.03), gz.y + q.y, gz.z)]))
		u.loft(palikka, _puu("tuhto"))
		var c := Vector3(s * g.x, HANKAIN_Y, HANKAIN_Z)
		u.putki([c + Vector3(0, 0.058, -0.043), c + Vector3(0, 0.02, -0.0375), c + Vector3(0, -0.012, -0.0355), c + Vector3(0, -0.034, -0.02), c + Vector3(0, -0.038, 0), c + Vector3(0, -0.034, 0.02), c + Vector3(0, -0.012, 0.0355), c + Vector3(0, 0.02, 0.0375), c + Vector3(0, 0.058, 0.043)], 0.0058, _teras(), 8, 4)
		u.tanko(Vector3(s * g.x, g.y + 0.03, HANKAIN_Z), c + Vector3(0, -0.034, 0), 0.0085, _teras())
	# Kiinnitysrengas vantaassa.
	var rengas := []
	for i in 14:
		var a := TAU * i / 14.0
		rengas.append(Vector3(sin(a) * 0.03, 0.4 - 0.026 + cos(a) * 0.03, -2.3))
	u.putki(rengas, 0.0045, _teras(), 6, 1, true)
	u.tanko(Vector3(0, 0.4, -2.306), Vector3(0, 0.4, -2.27), 0.007, _teras())
	return {"runko": u.verkko(), "airo": _airo()}


## Airo +X-suuntaan (lapa), origo hankaimen kohdalla: kahva, varsi, nahkaholkki ja pystyssä oleva lapa.
static func _airo() -> ArrayMesh:
	var u := Muoto.new()
	var puu := _puu("airo")
	var r := []
	for q: Vector3 in [Vector3(-AIRO_SISA, 0.006, 0.006), Vector3(-AIRO_SISA + 0.003, 0.014, 0.014), Vector3(-AIRO_SISA + 0.01, KAHVA_R, KAHVA_R), Vector3(-0.375, KAHVA_R, KAHVA_R), Vector3(-0.355, 0.0215, 0.0215), Vector3(-0.31, 0.0255, 0.0255),
			Vector3(0.0, 0.0265, 0.0265), Vector3(0.5, 0.0245, 0.0245), Vector3(1.2, 0.02, 0.02), Vector3(1.36, 0.022, 0.0175), Vector3(1.46, 0.036, 0.0135), Vector3(1.56, 0.055, 0.0105), Vector3(1.68, 0.067, 0.0085),
			Vector3(1.84, 0.072, 0.007), Vector3(1.95, 0.071, 0.006), Vector3(1.972, 0.062, 0.0055), Vector3(AIRO_ULKO, 0.045, 0.004)]:
		r.append(Muoto.soikio(Vector3(q.x, 0, 0), Vector3(0, 0, q.z), Vector3(0, q.y, 0), 14, 2.0))
	u.loft(r, puu, true, 50.0)
	u.sorvi(Vector3(-0.085, 0, 0), Vector3.RIGHT, [Vector2(0.0262, 0.0), Vector2(0.0295, 0.003), Vector2(0.0295, 0.167), Vector2(0.0262, 0.17)], Vehicles._mat("vene_nahka", Color(0.16, 0.09, 0.05), 0.0, 0.7), 16)
	u.sorvi(Vector3(-0.098, 0, 0), Vector3.RIGHT, [Vector2(0.0262, 0.0), Vector2(0.036, 0.002), Vector2(0.036, 0.011), Vector2(0.0262, 0.013)], Vehicles._mat("vene_nahka", Color(0.16, 0.09, 0.05), 0.0, 0.7), 16)
	return u.verkko()
