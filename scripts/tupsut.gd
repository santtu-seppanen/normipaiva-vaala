extends Node3D
## Nännilaput ja tupsut (docs/tupsut.md): look-avain "tupsut" (true tai Color, oletus kulta; "tupsut_pituus" m).
## MPFB-naishahmolle (character.gd _setup_mpfb) rakennetaan kummankin nännipihan (rungon pinta "Human.nipple") päälle
## kultainen paljettilappu ja sen kärkeen helmi, josta roikkuu tupsu. Lappu on rungon kanssa samalla luurangolla,
## samoilla luupainoilla ja samalla hyllynnällä (CUSTOM1 rungon pinnasta, jiggle_*-uniformit character.gd jig_mats),
## joten se liikkuu ihon mukana. Lappu on sovitettu yläosan kuppien alle, mutta lappu, helmi ja tupsu piirretään vain
## riisuttuna (set_revealed, character.gd set_top_visible).
##
## Kaikki tämä solmu laskee luurangon avaruudessa (= rungon verkon avaruus, Body.transform on identiteetti): Titty
## Twister on maailmassa kilometrien päässä origosta, jossa float32 pyöristää noin 2 mm:iin.
##
## Tupsu: hattu (pallonivel helmen etupinnassa) ja CARDS nauhakorttia, kussakin CARD_SEG väliä (verlet, kiinteä
## aika-askel STEP). Kiinnityspiste lasketaan CPU:lla täsmälleen kuten näytönohjain skinnaa (skin_point: luiden
## globaalit asennot x sidonta-asennot, painot ja hyllyntäsiirtymä character.gd jig_u). Törmäys: lapun kartio, rintojen
## pallot (sovitettu verkosta; hyllyvä rinta kapselina, joka kattaa ihon siirron keskeltä reunaan, _collide), vatsan taso,
## kyynärvarret ja kädet (Lapimenot.parts) ja
## extra_capsules (käärmetanssi: pyyttonin runko). Ei laskentaa, kun hahmo on piilossa, kaukana (LOD) tai kameran
## näkymän ulkopuolella.

const Lukko := preload("res://scripts/lukko.gd")
const ClothFit := preload("res://scripts/cloth_fit.gd")
const Lapimenot := preload("res://scripts/lapimenot.gd")
const PASTY_SHADER := "res://shaders/nannilappu.gdshader"
const STRAND_SHADER := "res://shaders/tupsu.gdshader"

# Mitat todellisina metreinä (jaetaan hahmon skaalalla verkon yksiköiksi).
const MARGIN := 0.010  # lapun reuna vähintään näin kaukana nännipihan reunasta
const R_MIN := 0.028
const R_MAX := 0.040
const SKIN_GAP := 0.0008  # lapun pienin rako ihoon
const CHECK_GAP := 0.0005  # rakennuksen tarkistus: rako jokaisen ihon pisteen yllä
const CUP_GAP := 0.0012  # lapun pienin rako yläosan kuppiin
const SLOPE := 0.55  # kartion kaltevuus nännin kohouman yli (korkeus / säde)
const DOME := 0.0006  # lapun loiva kupu keskellä
const BEVEL := 0.0010  # reunaviiste vaakasuunnassa (reuna painuu ihoon)
const EDGE_H := 0.00025  # reunan korkeus ihosta
const RINGS := 16
const SEGS := 48
const BEAD_R := 0.0042  # helmi
const BEAD_SINK := 0.3  # osuus helmen säteestä lapun sisään
const HEAD_LEN := 0.009  # tupsun hattu
const HEAD_R := 0.0026
const CARDS := 12
const CARD_SEG := 3
const LEN := 0.08  # tupsun pituus hatun kärjestä (look.tupsut_pituus)
const RING_R := 0.003  # korttien juurirengas hatun päässä
const CARD_W := 0.0042  # kortin leveys juuressa; varjostin tekee kuhunkin 4 säiettä
const STEP := 1.0 / 240.0
const MAX_STEPS := 16
const DRAG := 0.6  # 1/s ilmanvastus
const ITER := 2
const CLEAR := 0.0015  # törmäysvara
const BEND0 := 0.06  # juurivälin jäykkyys kohti kartiota (viuhka); jäykempi syö pyörimisen
const BEND := 0.0  # kortin taivutusjäykkyys (sijaintipohjainen taivutus vaimentaa liikaa: pois)
const CONE := deg_to_rad(12.0)  # korttien juuret leviävät hatun akselilta ulos (roikkuessa)
const CONE_SPIN := deg_to_rad(32.0)  # pyöriessä keskipakoisvoima levittää viuhkaksi
const SPREAD := 0.06  # kerroksen levintä kohti kartion sädettä (koheesion tilalla: nippu ei suppene kärjestä)
const COHESION := 0.004
const WAKE_DELAY := 0.5  # s: näkymästä poistunut tupsu nukahtaa viiveellä
const COLOR := Color(1.0, 0.78, 0.32)

static var _geo := {}

var ch: Node3D  # character.gd
var geo := {}
var revealed := false
var color := COLOR
var pasty_mi: MeshInstance3D
var bead_mi: MeshInstance3D
var strand_mi: MeshInstance3D
var pasty_mat: ShaderMaterial
var bead_mat: ShaderMaterial
var strand_mat: ShaderMaterial
var hat_mat: StandardMaterial3D
## Lisäesteet tupsuille: Callable, joka palauttaa [[a, b, säde], ...] luurangon avaruudessa (käärmetanssi).
var extra_capsules: Callable
## Pyöritys: tavoite kierroksina sekunnissa (merkki = suunta, [vasen, oikea] lapun normaalin ympäri) ja avustuksen
## yläraja (m/s²). 0 = vapaa heiluri. kaarmetanssi.gd asettaa tupsuliikkeen ajaksi.
var spin_hz := [0.0, 0.0]
var assist_max := 0.0
var debug_draw := false
## Viritettävät (oletukset vakioista; testit ja viritys voivat muuttaa).
var drag := DRAG
var bend0 := BEND0
var bend := BEND
var cohesion := COHESION
var hat_follow := 1.0
var no_obstacles := false  # viritys: ilman rintapalloja ja vatsaa

var _k := 1.0  # metristä luurangon yksiköihin
var _len := LEN
var _seg := 0.0
var _bind_bone := PackedInt32Array()
var _skin: Skin
var _sk: Skeleton3D
var _p: Array[PackedVector3Array] = []  # tupsua kohti: [hattu, kortti 0 väli 1..CARD_SEG, kortti 1 ...]
var _pp: Array[PackedVector3Array] = []
var _u: Array[Vector3] = []  # renkaan kehys (kuljetetaan hatun akselin mukana)
var _root := [Vector3.ZERO, Vector3.ZERO]
var _root_prev := [Vector3.ZERO, Vector3.ZERO]
var _n := [Vector3.FORWARD, Vector3.FORWARD]
var _n_prev := [Vector3.FORWARD, Vector3.FORWARD]
var _acc := 0.0
var _awake := false
var _offscreen_t := 0.0
var _caps := []  # [a, b, r] tämän ruudun esteet
var _spheres := []  # [keskus, säde] tämän ruudun rintapallot (hyllynnän mukana siirtyneinä)
var _sph_jig := []  # pallon hyllyntä: [keskus ilman hyllyntää, siirto (keskiarvo), puoliero, pienin painosuhde]; tyhjä = jäykkä pallo
var _taso := Vector4(1.0, 0.0, 0.0, 0.0)  # taso rintojen välissä (character.gd jig_taso)
var _belly := [Vector3.ZERO, Vector3.FORWARD]
var _omega := [0.0, 0.0]  # mitattu kulmanopeus (rad/s) lapun normaalin ympäri
var _omega_slow := [0.0, 0.0]  # sama tasoitettuna n. 0,4 s:n aikavakiolla: kierroksen keskinopeus (nopeusrajoitin)
var _phi := [0.0, 0.0]
var _phi_ok := false
var _hist: Array = [[], []]  # [aika, kulma (purettu)] viimeiset 3 s
var _time := 0.0
var _assist_used := [0.0, 0.0]
var _assist_sum := 0.0
var _assist_n := 0
var _ms_sum := 0.0
var _ms_n := 0
var _fb := [Vector3.ZERO, Vector3.ZERO]
var _card_len := PackedFloat32Array()  # korttien pituuskertoimet (luonnollinen epätasaisuus)
var _im: ImmediateMesh
var _dbg: MeshInstance3D


# --- Lapun geometria ---------------------------------------------------------

static func _mat_surface(m: Mesh, needle: String) -> int:
	for s in m.get_surface_count():
		var mt := m.surface_get_material(s)
		if mt != null and mt.resource_name.to_lower().contains(needle):
			return s
	return -1


## Lappujen verkko ja mitat (välimuistissa tyypin, rungon ja kupin verkon mukaan). Rungon verkon avaruudessa.
static func pasty_geo(kind: String, body: MeshInstance3D, cup: MeshInstance3D, scale: float) -> Dictionary:
	var key := "%s|%s|%s|%.4f" % [kind, ClothFit._id(body.mesh), ClothFit._id(cup.mesh) if cup != null and cup.mesh != null else "-", scale]
	if Lukko.on(_geo, key):
		return Lukko.hae(_geo, key)
	var g := _build_geo(body, cup, scale)
	Lukko.aseta(_geo, key, g)
	return g


## Pinnan taulukot ja tieto, onko verkossa hyllyntäpainot.
static func _arrays(m: Mesh, s: int) -> Dictionary:
	var a := m.surface_get_arrays(s)
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bi: PackedInt32Array = a[Mesh.ARRAY_BONES] if a[Mesh.ARRAY_BONES] != null else PackedInt32Array()
	var c1: PackedByteArray = a[Mesh.ARRAY_CUSTOM1] if a[Mesh.ARRAY_CUSTOM1] is PackedByteArray else PackedByteArray()
	return {"vs": vs, "ns": a[Mesh.ARRAY_NORMAL], "ix": a[Mesh.ARRAY_INDEX], "bi": bi,
		"bw": a[Mesh.ARRAY_WEIGHTS] if a[Mesh.ARRAY_WEIGHTS] != null else PackedFloat32Array(),
		"per": bi.size() / maxi(vs.size(), 1), "c1": c1}


## Pienin peittävä ympyrä (2D, raa'asti pareista ja kolmikoista; pisteitä on vähän): [keskus, säde].
static func _enclosing(pts: Array) -> Array:
	var best := [Vector2.ZERO, INF]
	var n := pts.size()
	for i in n:
		for j in range(i + 1, n):
			var c2: Vector2 = ((pts[i] as Vector2) + (pts[j] as Vector2)) * 0.5
			var r2: float = (pts[i] as Vector2).distance_to(pts[j]) * 0.5
			if r2 < best[1] and _covers(pts, c2, r2):
				best = [c2, r2]
			for k in range(j + 1, n):
				var c3 := _circ3(pts[i], pts[j], pts[k])
				if c3[1] < best[1] and _covers(pts, c3[0], c3[1]):
					best = c3
	return best


static func _covers(pts: Array, c: Vector2, r: float) -> bool:
	for p: Vector2 in pts:
		if p.distance_to(c) > r + 1e-7:
			return false
	return true


static func _circ3(a: Vector2, b: Vector2, c: Vector2) -> Array:
	var d := 2.0 * (a.x * (b.y - c.y) + b.x * (c.y - a.y) + c.x * (a.y - b.y))
	if absf(d) < 1e-14:
		return [Vector2.ZERO, INF]
	var ux := (a.length_squared() * (b.y - c.y) + b.length_squared() * (c.y - a.y) + c.length_squared() * (a.y - b.y)) / d
	var uy := (a.length_squared() * (c.x - b.x) + b.length_squared() * (a.x - c.x) + c.length_squared() * (b.x - a.x)) / d
	var o := Vector2(ux, uy)
	return [o, o.distance_to(a)]


## Kolmiot tangenttitason ruudukkoon: [[i0, i1, i2, pinta], ...] ja solu -> kolmioiden indeksit.
class Grid:
	var cell := 0.004
	var tris: Array = []  # [a2, b2, c2 (Vector2), ya, yb, yc, pinta, i0, i1, i2]
	var cells := {}

	func add(a2: Vector2, b2: Vector2, c2: Vector2, ya: float, yb: float, yc: float, surf: int, i0: int, i1: int, i2: int) -> void:
		var ti := tris.size()
		tris.append([a2, b2, c2, ya, yb, yc, surf, i0, i1, i2])
		var lo := a2.min(b2).min(c2)
		var hi := a2.max(b2).max(c2)
		for gx in range(floori(lo.x / cell), floori(hi.x / cell) + 1):
			for gy in range(floori(lo.y / cell), floori(hi.y / cell) + 1):
				var key := Vector2i(gx, gy)
				if not cells.has(key):
					cells[key] = []
				(cells[key] as Array).append(ti)

	## Osumat pisteessä p: [[y, kolmio, painopiste (Vector3)], ...].
	func hits(p: Vector2) -> Array:
		var out := []
		var key := Vector2i(floori(p.x / cell), floori(p.y / cell))
		if not cells.has(key):
			return out
		for ti: int in cells[key]:
			var t: Array = tris[ti]
			var a: Vector2 = t[0]
			var b: Vector2 = t[1]
			var c: Vector2 = t[2]
			var v0 := b - a
			var v1 := c - a
			var v2 := p - a
			var den := v0.x * v1.y - v1.x * v0.y
			if absf(den) < 1e-14:
				continue
			var w1 := (v2.x * v1.y - v1.x * v2.y) / den
			var w2 := (v0.x * v2.y - v2.x * v0.y) / den
			var w0 := 1.0 - w1 - w2
			if w0 < -1e-5 or w1 < -1e-5 or w2 < -1e-5:
				continue
			out.append([float(t[3]) * w0 + float(t[4]) * w1 + float(t[5]) * w2, ti, Vector3(w0, w1, w2)])
		return out


## Ihon attribuutit kolmion painopisteestä: luut (8 suurinta, normalisoitu), hyllyntäpaino ja normaali.
static func _skin_attr(srf: Array, t: Array, bary: Vector3) -> Dictionary:
	var A: Dictionary = srf[int(t[6])]
	var ids := [int(t[7]), int(t[8]), int(t[9])]
	var per: int = A.per
	var bw := {}
	var nrm := Vector3.ZERO
	var jw := Vector3.ZERO
	var c1: PackedByteArray = A.c1
	for k in 3:
		var v: int = ids[k]
		var w: float = bary[k]
		nrm += (A.ns[v] as Vector3) * w
		for j in per:
			var ww: float = A.bw[v * per + j] * w
			if ww > 0.0:
				var b: int = A.bi[v * per + j]
				bw[b] = float(bw.get(b, 0.0)) + ww
		if c1.size() >= (v + 1) * 4:
			jw += Vector3(c1[v * 4], c1[v * 4 + 1], c1[v * 4 + 2]) / 255.0 * w
	var keys := bw.keys()
	keys.sort_custom(func(x: int, y: int) -> bool: return float(bw[x]) > float(bw[y]))
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var tot := 0.0
	for i in mini(4, keys.size()):
		tot += float(bw[keys[i]])
	for i in 4:
		if i < keys.size() and tot > 0.0:
			bones.append(int(keys[i]))
			weights.append(float(bw[keys[i]]) / tot)
		else:
			bones.append(0)
			weights.append(0.0)
	return {"bones": bones, "weights": weights, "jw": jw, "n": nrm.normalized()}


static func _build_geo(body: MeshInstance3D, cup: MeshInstance3D, scale: float) -> Dictionary:
	var m := body.mesh
	var sn := _mat_surface(m, "nipple")
	if sn < 0:
		return {}
	var k := 1.0 / scale
	var S0 := _arrays(m, 0)
	var SN := _arrays(m, sn)
	var srf := [S0, SN]
	var cupA := {}
	if cup != null and cup.mesh != null:
		cupA = _arrays(cup.mesh, 0)
		var to_body := body.transform.affine_inverse() * cup.transform
		if to_body != Transform3D.IDENTITY:
			var cv: PackedVector3Array = cupA.vs
			for i in cv.size():
				cv[i] = to_body * cv[i]
			cupA.vs = cv
	# Pihan reunasilmukka: nännipinnan särmät, joita käyttää yksi kolmio.
	var nv: PackedVector3Array = SN.vs
	var nn: PackedVector3Array = SN.ns
	var nix: PackedInt32Array = SN.ix
	var cnt := {}
	for t in range(0, nix.size(), 3):
		for e in 3:
			var i0 := nix[t + e]
			var i1 := nix[t + (e + 1) % 3]
			var key := Vector2i(mini(i0, i1), maxi(i0, i1))
			cnt[key] = int(cnt.get(key, 0)) + 1
	var out := {"sides": [], "under_cup": true, "cup_miss": 0, "conflicts": 0, "scale": scale}
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var tans := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var bones_a := PackedInt32Array()
	var weights_a := PackedFloat32Array()
	var c1_a := PackedByteArray()
	var idx := PackedInt32Array()
	for side in 2:
		var sg := 1.0 if side == 0 else -1.0
		var rim := []
		var seen := {}
		for key: Vector2i in cnt:
			if cnt[key] == 1:
				for i: int in [key.x, key.y]:
					if nv[i].x * sg > 0.0 and not seen.has(i):
						seen[i] = true
						rim.append(nv[i])
		if rim.size() < 6:
			return {}
		var c := Vector3.ZERO
		for v: Vector3 in rim:
			c += v
		c /= rim.size()
		var nav := Vector3.ZERO
		for i in nv.size():
			if nv[i].x * sg > 0.0:
				nav += nn[i]
		nav = nav.normalized()
		var e_up := (Vector3.UP - nav * nav.y).normalized()
		var e_out := e_up.cross(nav) * sg  # ulospäin keskiviivasta: vasen ja oikea ovat peilikuvat
		# Nännin kärki: etummainen nännipinnan piste.
		var tip := c
		var tip_y := -INF
		for i in nv.size():
			if nv[i].x * sg > 0.0 and (nv[i] - c).dot(nav) > tip_y:
				tip_y = (nv[i] - c).dot(nav)
				tip = nv[i]
		var tip2 := Vector2((tip - c).dot(e_out), (tip - c).dot(e_up))
		var rim2 := []
		for v: Vector3 in rim:
			rim2.append(Vector2((v - c).dot(e_out), (v - c).dot(e_up)) - tip2)
		var enc := _enclosing(rim2)
		var r_tip := 0.0  # kärjestä mitattu peittävä säde (lapun keskus on kärjessä)
		for p: Vector2 in rim2:
			r_tip = maxf(r_tip, p.length())
		# Lapun keskus pihan pienimmän peittävän ympyrän keskellä; helmi nännin kärjen kohdalla (n. 3 mm sivussa).
		var R := clampf(float(enc[1]) + MARGIN * k, R_MIN * k, R_MAX * k)
		var ce: Vector2 = enc[0]
		var o := c + e_out * (tip2.x + ce.x) + e_up * (tip2.y + ce.y)
		var tipq := -ce  # kärki lapun keskuksesta
		# Ihon kolmiot ruudukkoon (lähellä ja eteenpäin osoittavat).
		var grid := Grid.new()
		grid.cell = 0.003
		var near_r := R + BEVEL * k + 0.01
		for si in 2:
			var A: Dictionary = srf[si]
			var av: PackedVector3Array = A.vs
			var aix: PackedInt32Array = A.ix
			for t in range(0, aix.size(), 3):
				var a := av[aix[t]]
				var b := av[aix[t + 1]]
				var cc := av[aix[t + 2]]
				var cen := (a + b + cc) / 3.0
				if (cen - o).length() > near_r * 1.6 or cen.x * sg <= 0.0:
					continue
				var fn := (b - a).cross(cc - a)
				if absf(fn.dot(nav)) < 1e-12:
					continue
				var pa := a - o
				var pb := b - o
				var pc := cc - o
				grid.add(Vector2(pa.dot(e_out), pa.dot(e_up)), Vector2(pb.dot(e_out), pb.dot(e_up)), Vector2(pc.dot(e_out), pc.dot(e_up)),
					pa.dot(nav), pb.dot(nav), pc.dot(nav), si, aix[t], aix[t + 1], aix[t + 2])
		var cgrid := Grid.new()
		cgrid.cell = 0.004
		if not cupA.is_empty():
			var cv: PackedVector3Array = cupA.vs
			var cix: PackedInt32Array = cupA.ix
			for t in range(0, cix.size(), 3):
				var a := cv[cix[t]]
				var b := cv[cix[t + 1]]
				var cc := cv[cix[t + 2]]
				var cen := (a + b + cc) / 3.0
				if (cen - o).length() > near_r * 1.6:
					continue
				var pa := a - o
				var pb := b - o
				var pc := cc - o
				cgrid.add(Vector2(pa.dot(e_out), pa.dot(e_up)), Vector2(pb.dot(e_out), pb.dot(e_up)), Vector2(pc.dot(e_out), pc.dot(e_up)),
					pa.dot(nav), pb.dot(nav), pc.dot(nav), 0, cix[t], cix[t + 1], cix[t + 2])
		# Säde suunnittain (Rj): pyöreä lappu, kaikki R. (Kupin mukaan rajattu reuna kokeiltiin: yläosan kuppi peittää
		# pihan ulkoyläreunassa vain 0-2 mm:llä, joten reuna lommoutui rumasti. Lappu piirretään vasta yläosan lähdettyä.)
		var Rj := PackedFloat32Array()
		Rj.resize(SEGS)
		Rj.fill(R)
		# Näytteet: keskus, RINGS rengasta ja viisterengas.
		var s2 := PackedVector2Array()
		var ring_of := PackedInt32Array()
		s2.append(Vector2.ZERO)
		ring_of.append(0)
		for ri in range(1, RINGS + 2):
			for j in SEGS:
				var rr := Rj[j] * float(ri) / float(RINGS) if ri <= RINGS else Rj[j] + BEVEL * k
				var th := TAU * float(j) / float(SEGS)
				s2.append(Vector2(cos(th), sin(th)) * rr)
				ring_of.append(ri)
		var ns := s2.size()
		var ys := PackedFloat32Array()
		var attrs := []
		ys.resize(ns)
		var miss := 0
		for i in ns:
			var hs := grid.hits(s2[i])
			var best: Array = []
			for h: Array in hs:
				if best.is_empty() or float(h[0]) > float(best[0]):
					best = h
			if best.is_empty():
				miss += 1
				ys[i] = NAN
				attrs.append({})
				continue
			ys[i] = best[0]
			attrs.append(_skin_attr(srf, grid.tris[best[1]], best[2]))
		for i in ns:  # osumatta jääneet (ei pitäisi): lähimmän naapurin arvo
			if is_nan(ys[i]):
				var bj := -1
				var bd := INF
				for j in ns:
					if not is_nan(ys[j]) and s2[j].distance_to(s2[i]) < bd:
						bd = s2[j].distance_to(s2[i])
						bj = j
				ys[i] = ys[bj] if bj >= 0 else 0.0
				attrs[i] = attrs[bj] if bj >= 0 else _skin_attr(srf, grid.tris[0], Vector3(1, 0, 0))
		# Teltta: nännin kohouma loivenee kartioksi (ihon pisteet ja näytteet, korkein ensin).
		var peaks := []  # [y, Vector2]
		for i in nv.size():
			if nv[i].x * sg > 0.0:
				var d := nv[i] - o
				peaks.append([d.dot(nav), Vector2(d.dot(e_out), d.dot(e_up))])
		var bv: PackedVector3Array = S0.vs
		for i in bv.size():
			var d := bv[i] - o
			if bv[i].x * sg > 0.0 and d.length() < near_r:
				var q := Vector2(d.dot(e_out), d.dot(e_up))
				if q.length() < R + BEVEL * k and d.dot(nav) > -0.03:
					peaks.append([d.dot(nav), q])
		for i in ns:
			if s2[i].length() < R * 0.45:
				peaks.append([ys[i], s2[i]])
		peaks.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) > float(y[0]))
		var hs_ := PackedFloat32Array()
		hs_.resize(ns)
		var gap := SKIN_GAP * k
		var slope := SLOPE
		var conflicts := 0
		var cup_miss := 0
		var ycups := PackedFloat32Array()
		ycups.resize(ns)
		for i in ns:
			var t := ys[i] + gap
			for pk: Array in peaks:
				if float(pk[0]) + gap <= t:
					break
				t = maxf(t, float(pk[0]) + gap - slope * s2[i].distance_to(pk[1]))
			var rho := s2[i].length()
			if ring_of[i] <= RINGS:
				t += DOME * k * (1.0 - pow(float(ring_of[i]) / float(RINGS), 2.0))
			else:
				t = ys[i] + EDGE_H * k
			# Kuppiraja: lähin kupin pinta ihon edessä.
			var ycup := INF
			for h: Array in cgrid.hits(s2[i]):
				if float(h[0]) > ys[i] + 0.0002 and float(h[0]) < ycup:
					ycup = h[0]
			ycups[i] = ycup
			if OS.has_environment("TUPSU_LOKI") and ycup != INF and ycup - CUP_GAP * k < ys[i] + gap:
				print("TUPSU kuppi rengas %d kulma %.0f iho %.1f mm kuppi %.1f mm teltta %.1f mm" % [ring_of[i], rad_to_deg(atan2(s2[i].y, s2[i].x)), ys[i] * 1000.0 / k, ycup * 1000.0 / k, t * 1000.0 / k])
			if ycup == INF:
				if ring_of[i] == RINGS:
					cup_miss += 1
			else:
				var lim := ycup - CUP_GAP * k
				if lim < ys[i] + gap:
					conflicts += 1
				t = minf(t, lim)
			hs_[i] = maxf(t, ys[i] + (EDGE_H * k if ring_of[i] > RINGS else gap))
		# Tarkistus: jokaisen ihon pisteen yllä vähintään CHECK_GAP (lineaarinen väli voi alittaa teltan).
		for _pass in 4:
			var raised := 0
			for pk: Array in peaks:
				var q: Vector2 = pk[1]
				if q.length() >= _r_at(Rj, q):
					continue
				var tri := _cell_tri(q, Rj)
				if tri.is_empty():
					continue
				var h := 0.0
				for kk in 3:
					h += hs_[tri[kk]] * float(tri[3][kk])
				var need := float(pk[0]) + CHECK_GAP * k - h
				if need > 0.0 and OS.has_environment("TUPSU_LOKI") and _pass == 0 and need > 0.001 * k:
					print("TUPSU nosto q %s rho %.1f mm iho %.1f mm lappu %.1f mm" % [q * 1000.0 / k, q.length() * 1000.0 / k, float(pk[0]) * 1000.0 / k, h * 1000.0 / k])
				if need > 0.0:
					raised += 1
					for kk in 3:
						hs_[tri[kk]] += need + 0.0001 * k
			if OS.has_environment("TUPSU_LOKI"):
				print("TUPSU nosto kierros %d: %d pistettä" % [_pass, raised])
			if raised == 0:
				break
		for i in ns:  # nosto ei saa viedä kuppiin
			if ycups[i] != INF and hs_[i] > ycups[i] - CUP_GAP * k + 1e-6:
				conflicts += 1
		# Pisteet, normaalit ja attribuutit.
		var base := verts.size()
		var pos := PackedVector3Array()
		for i in ns:
			pos.append(o + e_out * s2[i].x + e_up * s2[i].y + nav * hs_[i])
		var tris_l := []  # paikalliset kolmiot
		for j in SEGS:  # keskuksen viuhka
			tris_l.append([0, 1 + j, 1 + (j + 1) % SEGS])
		for ri in range(1, RINGS + 1):
			for j in SEGS:
				var a := 1 + (ri - 1) * SEGS + j
				var b := 1 + (ri - 1) * SEGS + (j + 1) % SEGS
				var cc := 1 + ri * SEGS + j
				var d := 1 + ri * SEGS + (j + 1) % SEGS
				tris_l.append([a, cc, d])
				tris_l.append([a, d, b])
		var vn := PackedVector3Array()
		vn.resize(ns)
		for tl: Array in tris_l:
			var fn := (pos[tl[1]] - pos[tl[0]]).cross(pos[tl[2]] - pos[tl[0]])
			if fn.dot(nav) < 0.0:
				fn = -fn
			for kk in 3:
				vn[tl[kk]] += fn
		for tl: Array in tris_l:
			# Godot: myötäpäivään edestä katsottuna = etupuoli (ristitulo poispäin katsojasta).
			var a: int = tl[0]
			var b: int = tl[1]
			var cc: int = tl[2]
			if (pos[b] - pos[a]).cross(pos[cc] - pos[a]).dot(nav) > 0.0:
				var tmp := b
				b = cc
				cc = tmp
			idx.append_array([base + a, base + b, base + cc])
		for i in ns:
			var n := vn[i].normalized()
			verts.append(pos[i])
			norms.append(n)
			var tg := (e_out - n * e_out.dot(n)).normalized()
			tans.append_array([tg.x, tg.y, tg.z, sg])
			uvs.append(Vector2.ZERO if i == 0 else s2[i] / Rj[(i - 1) % SEGS])
			uv2s.append(Vector2(float(ring_of[i]) / float(RINGS), float(side)))
			var at: Dictionary = attrs[i]
			bones_a.append_array(at.bones)
			weights_a.append_array(at.weights)
			var jw: Vector3 = at.jw
			c1_a.append_array([roundi(jw.x * 255.0), roundi(jw.y * 255.0), roundi(jw.z * 255.0), 0])
		# Ankkuri: helmen keskus lapun pinnalla kärjen kohdalla; luut ja hyllyntäpaino lähimmästä näytteestä.
		var ttri := _cell_tri(tipq, Rj)
		var h_tip := hs_[0]
		var near_i := 0
		if not ttri.is_empty():
			h_tip = 0.0
			var wb := -1.0
			for kk in 3:
				h_tip += hs_[ttri[kk]] * float(ttri[3][kk])
				if float(ttri[3][kk]) > wb:
					wb = float(ttri[3][kk])
					near_i = ttri[kk]
		var at0: Dictionary = attrs[near_i]
		var bead_c := o + e_out * tipq.x + e_up * tipq.y + nav * (h_tip + BEAD_R * k * (1.0 - BEAD_SINK))
		# Rinnan pallosovite (ihon pisteet 7 cm:n säteellä keskuksesta, normaali eteen) ja suurin poikkeama ulos.
		var sph := _sphere_fit(S0, c, nav, sg)
		# Pienin hyllyntäpaino iholla, johon tupsu ulottuu (helmestä tupsun mitta + hattu, pallon pinnan lähellä, tämän
		# puolen etupinta): reunalla iho hyllyy vähemmän kuin keskellä, ja törmäysmalli kattaa välin (_collide).
		var jw_min := float((at0.jw as Vector3).x)
		var c1b: PackedByteArray = S0.c1
		var v0b: PackedVector3Array = S0.vs
		var n0b: PackedVector3Array = S0.ns
		if c1b.size() >= v0b.size() * 4:
			for i in v0b.size():
				if v0b[i].x * sg > 0.0 and v0b[i].distance_to(bead_c) < (LEN + 0.03) * k and n0b[i].dot(nav) > 0.0 \
						and absf(v0b[i].distance_to(sph.c) - float(sph.r)) < 0.012 * k:
					jw_min = minf(jw_min, float(c1b[i * 4]) / 255.0)
		# Vatsan taso: rungon etupinta tämän puolen kohdalla rinnan alla.
		var belly := _belly_plane(S0, c, sph, sg)
		# Peitto suunnittain: lapun säde - pihan reuna (todellisina metreinä).
		var mm := INF
		for p: Vector2 in rim2:
			mm = minf(mm, _r_at(Rj, p - ce) - (p - ce).length())
		var r_min := INF
		for j in SEGS:
			r_min = minf(r_min, Rj[j])
		var cup_rows := 0
		out.conflicts = int(out.conflicts) + conflicts
		out.cup_miss = int(out.cup_miss) + cup_miss
		if conflicts > 0:
			out.under_cup = false
		(out.sides as Array).append({"c": c, "nav": nav, "o": o, "e_out": e_out, "e_up": e_up, "R": R, "Rj": Rj, "r_min": r_min, "r_enc": enc[1], "r_tip": r_tip,
			"margin": mm * scale, "tip": tip, "rim2": rim2, "s2": s2, "ys": ys, "hs": hs_, "base": base, "ns": ns,
			"bead": bead_c, "bones": at0.bones, "weights": at0.weights, "jw": at0.jw, "jw_min": jw_min, "sphere": sph, "belly": belly,
			"miss": miss, "skin_pts": peaks.size(), "cup_rows": cup_rows})
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TANGENT] = tans
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_TEX_UV2] = uv2s
	arr[Mesh.ARRAY_BONES] = bones_a
	arr[Mesh.ARRAY_WEIGHTS] = weights_a
	arr[Mesh.ARRAY_CUSTOM1] = c1_a
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	out["mesh"] = mesh
	out["bead_mesh"] = _bead_mesh(out.sides, k)
	return out


## Lapun säde suunnassa q (lineaarisesti kulmanäytteiden välillä).
static func _r_at(Rj: PackedFloat32Array, q: Vector2) -> float:
	var th := fposmod(atan2(q.y, q.x), TAU) / TAU * float(SEGS)
	var j := int(floor(th)) % SEGS
	return lerpf(Rj[j], Rj[(j + 1) % SEGS], th - floor(th))


## Lapun kolmio pisteen q kohdalla napakoordinaattiruudukossa (säde suunnittain Rj): [i0, i1, i2, painopiste]
## (paikalliset indeksit).
static func _cell_tri(q: Vector2, Rj: PackedFloat32Array) -> Array:
	var rho := q.length()
	var f := rho / _r_at(Rj, q) * float(RINGS)
	var th := fposmod(atan2(q.y, q.x), TAU) / TAU * float(SEGS)
	var j := int(floor(th)) % SEGS
	var j1 := (j + 1) % SEGS
	var ri0 := int(floor(f))
	var cands := []
	for ri: int in [ri0, ri0 - 1, ri0 + 1]:
		if ri < 0 or ri > RINGS - 1:
			continue
		if ri == 0:
			cands.append([0, 1 + j, 1 + j1])
		else:
			var a := 1 + (ri - 1) * SEGS + j
			var b := 1 + (ri - 1) * SEGS + j1
			var cc := 1 + ri * SEGS + j
			var d := 1 + ri * SEGS + j1
			cands.append([a, cc, d])
			cands.append([a, d, b])
	for t: Array in cands:
		var P := []
		for kk in 3:
			var i: int = t[kk]
			if i == 0:
				P.append(Vector2.ZERO)
			else:
				var jj := (i - 1) % SEGS
				var r2 := float((i - 1) / SEGS + 1) / float(RINGS) * Rj[jj]
				var a2 := TAU * float(jj) / float(SEGS)
				P.append(Vector2(cos(a2), sin(a2)) * r2)
		var v0: Vector2 = P[1] - P[0]
		var v1: Vector2 = P[2] - P[0]
		var v2: Vector2 = q - P[0]
		var den := v0.x * v1.y - v1.x * v0.y
		if absf(den) < 1e-14:
			continue
		var w1 := (v2.x * v1.y - v1.x * v2.y) / den
		var w2 := (v0.x * v2.y - v2.x * v0.y) / den
		var w0 := 1.0 - w1 - w2
		if w0 >= -1e-4 and w1 >= -1e-4 and w2 >= -1e-4:
			return [t[0], t[1], t[2], Vector3(w0, w1, w2)]
	return []


static func _sphere_fit(S0: Dictionary, c: Vector3, nav: Vector3, sg: float) -> Dictionary:
	var v0: PackedVector3Array = S0.vs
	var n0: PackedVector3Array = S0.ns
	var P := []
	for i in v0.size():
		if v0[i].x * sg > 0.0 and v0[i].distance_to(c) < 0.07 and n0[i].dot(nav) > 0.2:
			P.append(v0[i])
	if P.size() < 10:
		return {"c": c - nav * 0.05, "r": 0.05}
	var sums := [[0.0, 0.0, 0.0, 0.0], [0.0, 0.0, 0.0, 0.0], [0.0, 0.0, 0.0, 0.0], [0.0, 0.0, 0.0, 0.0]]
	var rhs := [0.0, 0.0, 0.0, 0.0]
	for p: Vector3 in P:
		var q := p - c
		var row := [2.0 * q.x, 2.0 * q.y, 2.0 * q.z, 1.0]
		var f := q.length_squared()
		for r in 4:
			rhs[r] += row[r] * f
			for kk in 4:
				sums[r][kk] += row[r] * row[kk]
	for col in 4:  # Gauss
		var piv := col
		for r in range(col + 1, 4):
			if absf(sums[r][col]) > absf(sums[piv][col]):
				piv = r
		var tmp: Array = sums[col]
		sums[col] = sums[piv]
		sums[piv] = tmp
		var tb: float = rhs[col]
		rhs[col] = rhs[piv]
		rhs[piv] = tb
		for r in range(col + 1, 4):
			var fct: float = sums[r][col] / sums[col][col]
			for kk in range(col, 4):
				sums[r][kk] -= fct * sums[col][kk]
			rhs[r] -= fct * rhs[col]
	var x := [0.0, 0.0, 0.0, 0.0]
	for r in range(3, -1, -1):
		var acc: float = rhs[r]
		for kk in range(r + 1, 4):
			acc -= sums[r][kk] * x[kk]
		x[r] = acc / sums[r][r]
	var off := Vector3(x[0], x[1], x[2])
	var sc := c + off
	var sr := sqrt(maxf(x[3] + off.length_squared(), 0.0))
	var out_max := 0.0
	for p: Vector3 in P:
		out_max = maxf(out_max, p.distance_to(sc) - sr)
	return {"c": sc, "r": sr + out_max, "fit_r": sr, "out": out_max}


static func _belly_plane(S0: Dictionary, c: Vector3, sph: Dictionary, sg: float) -> Dictionary:
	var v0: PackedVector3Array = S0.vs
	var y_lo: float = (sph.c as Vector3).y - float(sph.r) - 0.07
	var y_hi: float = (sph.c as Vector3).y - float(sph.r) - 0.005
	var best := Vector3(c.x, y_hi, -INF)
	for v in v0:
		if v.y > y_lo and v.y < y_hi and absf(v.x - c.x) < 0.035 and v.z > best.z:
			best = v
	if best.z == -INF:
		best = Vector3(c.x, y_hi, c.z - 0.06)
	return {"p": best, "n": Vector3(0, 0, 1), "top": y_hi}


## Helmet: jäykkä pallo kummankin ankkurin luupainoilla ja hyllyntäpainolla (liikkuu täsmälleen ankkurin mukana).
static func _bead_mesh(sides: Array, k: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.set_skin_weight_count(SurfaceTool.SKIN_4_WEIGHTS)
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(1, SurfaceTool.CUSTOM_RGBA8_UNORM)
	var r := BEAD_R * k
	var lat := 8
	var lon := 12
	for sd: Dictionary in sides:
		var cc: Vector3 = sd.bead
		var nav: Vector3 = sd.nav
		var e1: Vector3 = sd.e_out
		var e2: Vector3 = nav.cross(e1).normalized()
		var jw: Vector3 = sd.jw
		var ring := []
		for i in lat + 1:
			var th := PI * float(i) / float(lat)
			var row := []
			for j in lon + 1:
				var ph := TAU * float(j) / float(lon)
				var d := nav * cos(th) + (e1 * cos(ph) + e2 * sin(ph)) * sin(th)
				row.append(d)
			ring.append(row)
		for i in lat:
			for j in lon:
				var quad := [ring[i][j], ring[i + 1][j], ring[i + 1][j + 1], ring[i][j + 1]]
				for tri: Array in [[0, 1, 2], [0, 2, 3]]:
					var a: Vector3 = quad[tri[0]]
					var b: Vector3 = quad[tri[1]]
					var c2: Vector3 = quad[tri[2]]
					var order := [a, b, c2]
					if ((b - a).cross(c2 - a)).dot(a + b + c2) > 0.0:
						order = [a, c2, b]
					for d: Vector3 in order:
						st.set_normal(d)
						st.set_uv(Vector2(0.0, 0.0))
						st.set_bones(sd.bones)
						st.set_weights(sd.weights)
						st.set_custom(1, Color(jw.x, jw.y, jw.z, 0.0))
						st.add_vertex(cc + d * r)
	return st.commit()


# --- Hahmoon -----------------------------------------------------------------

## Lappu, helmet ja tupsut hahmoon (kutsutaan _setup_mpfb:stä hyllyntäpainojen jälkeen). false = ei onnistunut.
func setup(c: Node3D, look: Dictionary, cup: MeshInstance3D) -> bool:
	ch = c
	_sk = ch.skeleton
	var body: MeshInstance3D = ch.body_mi
	if body == null or body.skin == null:
		return false
	geo = pasty_geo(ch._mpfb_kind, body, cup, ch._scale)
	if geo.is_empty():
		return false
	var lv: Variant = look.get("tupsut", true)
	color = lv if lv is Color else COLOR
	_k = 1.0 / ch._scale
	_len = float(look.get("tupsut_pituus", LEN))
	_seg = (_len - HEAD_LEN) / float(CARD_SEG) * _k
	_card_len.resize(CARDS)
	for cd in CARDS:
		_card_len[cd] = 1.0 + 0.12 * sin(float(cd) * 2.39996)  # kultainen kulma: tasainen hajonta
	name = "Tupsut"
	process_priority = 10  # hahmon asennon (_update_pose) jälkeen: luut ja jig_u ovat samat kuin piirrettäessä
	_sk.add_child(self)
	transform = Transform3D.IDENTITY
	_skin = body.skin
	_bind_bone.resize(_skin.get_bind_count())
	for b in _skin.get_bind_count():
		var nm := str(_skin.get_bind_name(b))
		_bind_bone[b] = _skin.get_bind_bone(b) if nm == "" else _sk.find_bone(nm)
	pasty_mat = ShaderMaterial.new()
	pasty_mat.shader = load(PASTY_SHADER)
	pasty_mat.set_shader_parameter("vari", color)
	pasty_mi = _skinned_mi("Nannilaput", geo.mesh, pasty_mat)
	bead_mat = ShaderMaterial.new()
	bead_mat.shader = pasty_mat.shader
	bead_mat.set_shader_parameter("vari", color)
	bead_mat.set_shader_parameter("helmi", true)
	bead_mi = _skinned_mi("Tupsuhelmet", geo.bead_mesh, bead_mat)
	ch.jig_mats.append(pasty_mat)
	ch.jig_mats.append(bead_mat)
	strand_mat = ShaderMaterial.new()
	strand_mat.shader = load(STRAND_SHADER)
	strand_mat.set_shader_parameter("vari", color)
	hat_mat = StandardMaterial3D.new()
	hat_mat.albedo_color = color
	hat_mat.metallic = 0.75
	hat_mat.roughness = 0.3
	hat_mat.vertex_color_use_as_albedo = true
	hat_mat.vertex_color_is_srgb = true
	_im = ImmediateMesh.new()
	strand_mi = MeshInstance3D.new()
	strand_mi.name = "Tupsusaikeet"
	strand_mi.mesh = _im
	strand_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	strand_mi.set_meta("pehmea", true)  # tupsun säikeet saavat koskea ihoa ja toisiaan (pehmeä kangas)
	strand_mi.extra_cull_margin = 0.3
	add_child(strand_mi)
	set_revealed(false)
	return true


func _skinned_mi(nm: String, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("pehmea", true)  # lappu on ihoon liimattu kangaslappu: koskee ihoa ja kuppia tarkoituksella
	add_child(mi)
	mi.skin = ch.body_mi.skin
	mi.skeleton = mi.get_path_to(_sk)
	return mi


## Riisuttu (true): lappu, helmi ja tupsu näkyvissä ja tupsu herää roikkuvaan asentoon. Puettu: kaikki piiloon. Lappu on
## sovitettu kuppien alle (geo.under_cup, conflicts 0), mutta kuppi peittää pihan ulkoyläreunassa vain 0-2 mm:llä, joten
## 1 cm:n marginaalin lapun reuna näkyisi kupin reunan yli: se piirretään vasta, kun yläosa lähtee (samassa ruudussa).
func set_revealed(on: bool) -> void:
	revealed = on
	if pasty_mi == null:
		return
	pasty_mi.visible = on
	bead_mi.visible = on
	strand_mi.visible = on
	_awake = false
	_phi_ok = false
	_hist = [[], []]
	if not on:
		_im.clear_surfaces()


## Lappu näkyvissä (sisältövarmistin: character.gd set_top_visible ei riisu ilman sitä).
func pasty_visible() -> bool:
	return pasty_mi != null and pasty_mi.is_visible_in_tree()


# --- Skinnaus CPU:lla (kuten näytönohjain) -----------------------------------------

func _bind_xf(b: int) -> Transform3D:
	return _sk.get_bone_global_pose(_bind_bone[b]) * _skin.get_bind_pose(b)


## Lepoasennon piste skinnattuna ja hyllyntäsiirtymineen luurangon avaruudessa (= mitä näytönohjain piirtää).
func skin_point(rest: Vector3, bones: PackedInt32Array, weights: PackedFloat32Array, jw: Vector3, with_jiggle := true) -> Vector3:
	var out := Vector3.ZERO
	for i in bones.size():
		if weights[i] > 0.0:
			out += (_bind_xf(bones[i]) * rest) * weights[i]
	if with_jiggle:
		var ju: Dictionary = ch.jig_u
		var jr: Vector3 = ju.get("rinta", Vector3.ZERO)
		var je: Vector3 = ju.get("rinta_ero", Vector3.ZERO)
		if je != Vector3.ZERO:  # rinnat erikseen: puoli samasta tasosta kuin varjostimessa (jiggle_rinta_taso)
			var tz: Vector4 = ch.jig_taso
			jr += je * clampf(out.dot(Vector3(tz.x, tz.y, tz.z)) + tz.w, -1.0, 1.0)
		out += jr * jw.x + (ju.get("vatsa", Vector3.ZERO) as Vector3) * jw.y \
			+ (ju.get("pakara", Vector3.ZERO) as Vector3) * jw.z
	return out


func skin_dir(d: Vector3, bones: PackedInt32Array, weights: PackedFloat32Array) -> Vector3:
	var out := Vector3.ZERO
	for i in bones.size():
		if weights[i] > 0.0:
			out += (_bind_xf(bones[i]).basis * d) * weights[i]
	return out.normalized()


## Tupsun kiinnityspiste (helmen etupinta) ja suunta: [juuri, normaali] luurangon avaruudessa.
func anchor(side: int) -> Array:
	var sd: Dictionary = geo.sides[side]
	var c := skin_point(sd.bead, sd.bones, sd.weights, sd.jw)
	var n := skin_dir(sd.nav, sd.bones, sd.weights)
	return [c + n * BEAD_R * _k, n]


# --- Fysiikka ------------------------------------------------------------------

func _gravity() -> Vector3:
	return _sk.global_transform.basis.inverse() * Vector3(0, -9.8, 0)


func _idx(card: int, s: int) -> int:  # s = 1..CARD_SEG
	return 1 + card * CARD_SEG + (s - 1)


## Roikkuva alkuasento kiinnityspisteestä (painovoiman suuntaan lapun edessä).
func _init_hanging(side: int) -> void:
	var R: Vector3 = _root[side]
	var n: Vector3 = _n[side]
	var g := _gravity().normalized()
	var d := (g - n * minf(g.dot(n), 0.0) + n * 0.15).normalized()
	var pts := PackedVector3Array()
	pts.resize(1 + CARDS * CARD_SEG)
	var H := R + d * HEAD_LEN * _k
	pts[0] = H
	var u := (n - d * n.dot(d)).normalized()
	if u.length() < 0.5:
		u = d.cross(Vector3.RIGHT).normalized()
	var w := d.cross(u)
	for cd in CARDS:
		var th := TAU * float(cd) / float(CARDS)
		var q0 := H + (u * cos(th) + w * sin(th)) * RING_R * _k
		for s in range(1, CARD_SEG + 1):
			pts[_idx(cd, s)] = q0 + d * _seg * float(s)
	while _p.size() <= side:
		_p.append(PackedVector3Array())
		_pp.append(PackedVector3Array())
		_u.append(Vector3.ZERO)
	_p[side] = pts
	_pp[side] = pts.duplicate()
	_u[side] = u


func _process(delta: float) -> void:
	if ch == null or geo.is_empty() or not revealed:
		return
	if not ch.is_visible_in_tree() or ch._lod_interval() > 1:
		_awake = false
		strand_mi.visible = false
		return
	var t0 := Time.get_ticks_usec()
	for s in 2:
		var a := anchor(s)
		_root_prev[s] = _root[s]
		_n_prev[s] = _n[s]
		_root[s] = a[0]
		_n[s] = a[1]
	var cam := get_viewport().get_camera_3d()
	var on_cam := cam == null or cam.is_position_in_frustum(_sk.to_global(_root[0])) or cam.is_position_in_frustum(_sk.to_global(_root[1]))
	_offscreen_t = 0.0 if on_cam else _offscreen_t + delta
	if _offscreen_t > WAKE_DELAY and float(spin_hz[0]) == 0.0 and float(spin_hz[1]) == 0.0:
		_awake = false
		strand_mi.visible = false
		return
	strand_mi.visible = true
	if not _awake or delta > 0.25 or (_root[0] as Vector3).distance_to(_root_prev[0]) > 0.2 * _k:
		_wake()
	else:
		_simulate(minf(delta, 0.05))
	_time += delta
	_measure(delta)
	_draw(cam)
	_ms_sum += float(Time.get_ticks_usec() - t0) / 1000.0
	_ms_n += 1


## Herätys: roikkuva asento ja lyhyt esilämmitys paikallaan.
func _wake() -> void:
	_awake = true
	_acc = 0.0
	for s in 2:
		_root_prev[s] = _root[s]
		_n_prev[s] = _n[s]
		_init_hanging(s)
	_prepare_obstacles()
	for _i in int(0.25 / STEP):
		for s in 2:
			_substep(s, STEP, 1.0)
	_phi_ok = false


func _simulate(dt: float, prep := true) -> void:
	if prep:
		_prepare_obstacles()
	# Juuren paikka kunkin askeleen todellisena aikana: edellisen ruudun jäännös (acc0) viivästää simulaation aikaa, joten
	# a = (askeleen loppuhetki - ruudun alku) / dt. Askelmäärän mukainen tasajako vääristäisi juuren liikkeen nykiväksi,
	# kun ruudussa on vuorotellen 1 ja 2 askelta (144 Hz), ja heilunta kasvaisi ruudunpäivityksen mukana.
	var acc0 := _acc
	_acc += dt
	var steps := mini(int(_acc / STEP), MAX_STEPS)
	_acc -= steps * STEP
	var capped := steps == MAX_STEPS
	if capped:
		_acc = 0.0
	for i in steps:
		var a := float(i + 1) / float(steps)
		if not capped and dt > 0.0:
			a = clampf((float(i + 1) * STEP - acc0) / dt, 0.0, 1.0)
		for s in 2:
			_substep(s, STEP, a)


## Esteet tälle ruudulle luurangon avaruudessa: rintapallot (hyllyvät mukana), vatsan taso, kädet ja lisäesteet.
func _prepare_obstacles() -> void:
	_spheres.clear()
	_sph_jig.clear()
	var ju: Dictionary = ch.jig_u
	_taso = ch.jig_taso
	for s in 2:
		var sd: Dictionary = geo.sides[s]
		var sp: Dictionary = sd.sphere
		var jw: float = (sd.jw as Vector3).x
		_spheres.append([skin_point(sp.c, sd.bones, sd.weights, sd.jw), float(sp.r) + CLEAR * _k])
		_sph_jig.append([skin_point(sp.c, sd.bones, sd.weights, sd.jw, false), (ju.get("rinta", Vector3.ZERO) as Vector3) * jw,
			(ju.get("rinta_ero", Vector3.ZERO) as Vector3) * jw, float(sd.get("jw_min", jw)) / maxf(jw, 0.001)])
	var sd0: Dictionary = geo.sides[0]
	var bl: Dictionary = sd0.belly
	var sp3 := _sk.find_bone("spine_02")
	var g := _sk.get_bone_global_pose(sp3) * _sk.get_bone_global_rest(sp3).affine_inverse()
	_belly = [g * (bl.p as Vector3), (g.basis * (bl.n as Vector3)).normalized()]
	_caps.clear()
	var ps: Dictionary = Lapimenot.parts(ch)
	var mid: Vector3 = ((_root[0] as Vector3) + (_root[1] as Vector3)) * 0.5
	var reach := 0.2 * _k
	for nm: String in ["lowerarm_l", "lowerarm_r", "hand_l", "hand_r", "upperarm_l", "upperarm_r"]:
		if not ps.has(nm):
			continue
		var pt: Dictionary = ps[nm]
		var gp := _sk.get_bone_global_pose(pt.bi)
		var cc: Vector3 = gp * (pt.c as Vector3)
		var ax: Vector3 = (gp.basis * (pt.a as Vector3)).normalized()
		var a := cc + ax * float(pt.t0)
		var b := cc + ax * float(pt.t1)
		if _seg_dist(mid, a, b) < reach + float(pt.rmax):
			_caps.append([a, b, float(pt.rmax) * 0.85 + 0.008 * _k])
	if extra_capsules.is_valid():
		for cp: Array in extra_capsules.call():
			if _seg_dist(mid, cp[0], cp[1]) < reach + float(cp[2]):
				_caps.append([cp[0], cp[1], float(cp[2]) + CLEAR * _k])


static func _seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-12), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _substep(s: int, dt: float, alpha: float) -> void:
	var R: Vector3 = (_root_prev[s] as Vector3).lerp(_root[s], alpha)
	var n: Vector3 = (_n_prev[s] as Vector3).slerp(_n[s], alpha).normalized()
	var p: PackedVector3Array = _p[s]
	var pp: PackedVector3Array = _pp[s]
	var g := _gravity()
	var damp := 1.0 - drag * dt
	var dt2 := dt * dt
	var target: float = float(spin_hz[s]) * TAU
	var cone := lerpf(CONE, CONE_SPIN, clampf(absf(float(_omega[s])) / (TAU * 2.0), 0.0, 1.0))
	var a_mag := 0.0
	var pump := Vector3.ZERO
	if assist_max > 0.0 and target != 0.0:
		# Avustus pumppaa kuin keinua: kiihtyvyys kärjen liikkeen suuntaan (pyörimissuuntaan täysi, vastakkaiseen puolet),
		# tavoitenopeuden yli jarru. Vakiovääntö ei pyöritä (painovoima vain kallistaa), pumppaus resonanssissa pyörittää.
		pump = drive_dir(s, float(spin_hz[s])) * assist_max * _k
		a_mag = pump.length()
	_assist_used[s] = absf(a_mag) / _k
	var np := p.size()
	for i in np:
		var v := (p[i] - pp[i]) * damp
		pp[i] = p[i]
		var acc := g
		if a_mag != 0.0:
			acc += pump * minf((p[i] - R).length() / (_len * _k * 0.5), 1.5)
		p[i] += v + acc * dt2
	var hl := HEAD_LEN * _k
	for _it in ITER:
		# Hattu: pallonivel juuressa.
		var dH := p[0] - R
		var lH := dH.length()
		if lH > 1e-6:
			p[0] = R + dH * (hl / lH)
		p[0] = _collide(p[0], R, n, HEAD_R * _k)
		var d := (p[0] - R).normalized()
		var u: Vector3 = _u[s]
		u = (u - d * u.dot(d))
		if u.length() < 1e-4:
			u = d.cross(n)
		u = u.normalized()
		var w := d.cross(u)
		_u[s] = u
		for cd in CARDS:
			var th := TAU * float(cd) / float(CARDS)
			var radial := u * cos(th) + w * sin(th)
			var q0 := p[0] + radial * RING_R * _k
			var prev := q0
			var prev_dir := (d * cos(cone) + radial * sin(cone)).normalized()
			var seg_c := _seg * _card_len[cd]
			for sgi in range(1, CARD_SEG + 1):
				var i := _idx(cd, sgi)
				var dd := p[i] - prev
				var l := dd.length()
				if l > 1e-7:
					var corr := dd * (1.0 - seg_c / l)
					if sgi == 1:
						p[i] -= corr  # hattu ei liiku korttien mukana, vaan kääntyy nipun suuntaan alla
					else:
						var j := _idx(cd, sgi - 1)
						p[i] -= corr * 0.5
						p[j] += corr * 0.5
				# Taivutus: kohti edellisen välin jatketta (juurivälillä kartio ulos).
				var want := prev + prev_dir * seg_c
				p[i] = p[i].lerp(want, bend0 if sgi == 1 else bend)
				prev_dir = (p[i] - prev).normalized()
				prev = p[i]
		# Hattu kääntyy nipun mukana (pallonivel): suunta kohti ensimmäisten korttipisteiden keskipistettä.
		var first := Vector3.ZERO
		for cd in CARDS:
			first += p[_idx(cd, 1)]
		first /= float(CARDS)
		var hd := ((p[0] - R).normalized() * (1.0 - hat_follow) + (first - R).normalized() * hat_follow).normalized()
		p[0] = R + hd * hl
		# Koheesio ja levintä: kerroksen pisteet kohti kartion sädettä kerroksen keskipisteestä (roikkuessa kapea nippu,
		# pyöriessä viuhka), ei suppeutta kärkeen.
		for sgi in range(1, CARD_SEG + 1):
			var cen := Vector3.ZERO
			for cd in CARDS:
				cen += p[_idx(cd, sgi)]
			cen /= float(CARDS)
			var rr := RING_R * _k + _seg * float(sgi) * sin(cone)
			for cd in CARDS:
				var i := _idx(cd, sgi)
				var off := p[i] - cen
				off -= d * off.dot(d)
				var ol := off.length()
				if ol > 1e-6:
					p[i] = p[i].lerp(cen + off * (rr / ol) + d * (p[i] - cen).dot(d), SPREAD)
				p[i] = p[i].lerp(cen, cohesion)
		for i in range(1, np):
			p[i] = _collide(p[i], R, n, 0.0007 * _k)
	_p[s] = p
	_pp[s] = pp


## Pisteen työntö esteiden ulkopuolelle (luurangon avaruus): lapun kartio, rintapallot, vatsa, kädet, lisäesteet.
func _collide(q: Vector3, R: Vector3, n: Vector3, r: float) -> Vector3:
	# Lapun kartio: kärjestä (helmen takaa) taaksepäin SLOPE:n mukaan.
	var base := R - n * (BEAD_R * 2.0 * _k)
	var rel := q - base
	var h := rel.dot(n)
	var lat := (rel - n * h).length()
	if lat < float((geo.sides[0] as Dictionary).R) * 1.1:
		var need := -SLOPE * lat + r + CLEAR * _k * 0.5
		if h < need:
			q += n * (need - h)
	if no_obstacles:
		return q
	for i in _spheres.size():
		var sp: Array = _spheres[i]
		var c: Vector3 = sp[0]
		var rr: float = float(sp[1]) + r
		if i < _sph_jig.size():
			# Hyllyvä rinta ei siirry jäykkänä pallona: ihon piste siirtyy painollaan (reunalla vähemmän kuin keskellä) ja
			# rintojen välissä puolensa mukaan. Pinta on pallojen c0 + w * siirto (w = pienin paino..1) sisällä, joten
			# törmäys lasketaan sen janan lähimpään pisteeseen (kapseli); siirto pisteen q puolen mukaan kuten varjostimessa.
			var j: Array = _sph_jig[i]
			var dj: Vector3 = j[1]
			if j[2] != Vector3.ZERO:
				dj += (j[2] as Vector3) * clampf(q.dot(Vector3(_taso.x, _taso.y, _taso.z)) + _taso.w, -1.0, 1.0)
			var a: Vector3 = (j[0] as Vector3) + dj * float(j[3])
			var ab := dj * (1.0 - float(j[3]))
			c = a + ab * clampf((q - a).dot(ab) / maxf(ab.length_squared(), 1e-12), 0.0, 1.0)
		var d := q - c
		var l := d.length()
		if l < rr and l > 1e-6:
			q = c + d * (rr / l)
	var bp: Vector3 = _belly[0]
	var bn: Vector3 = _belly[1]
	var bd := (q - bp).dot(bn) - (CLEAR * _k + r)
	if bd < 0.0:
		q -= bn * bd
	for cp: Array in _caps:
		var a: Vector3 = cp[0]
		var b: Vector3 = cp[1]
		var ab := b - a
		var t := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 1e-12), 0.0, 1.0)
		var cpt := a + ab * t
		var d := q - cpt
		var l := d.length()
		var rr: float = float(cp[2]) + r
		if l < rr and l > 1e-6:
			q = cpt + d * (rr / l)
	return q


## Kärkikerroksen kulma lapun normaalin ympäri (purettu) ja kulmanopeus; historia kierroksille sekunnissa.
func _measure(delta: float) -> void:
	for s in 2:
		var R: Vector3 = _root[s]
		var n: Vector3 = _n[s]
		var up := (_sk.global_transform.basis.inverse() * Vector3.UP).normalized()
		var a := (up - n * up.dot(n)).normalized()
		var b := n.cross(a)
		var tip := Vector3.ZERO
		for cd in CARDS:
			tip += (_p[s] as PackedVector3Array)[_idx(cd, CARD_SEG)]
		tip /= float(CARDS)
		var r := tip - R
		var ph := atan2(r.dot(b), r.dot(a))
		if _phi_ok:
			var dph := wrapf(ph - fposmod(float(_phi[s]), TAU), -PI, PI)
			_phi[s] = float(_phi[s]) + dph
			if delta > 0.0:
				_omega[s] = lerpf(float(_omega[s]), dph / delta, 0.25)
				_omega_slow[s] = lerpf(float(_omega_slow[s]), dph / delta, 1.0 - exp(-delta / 0.4))
		else:
			_phi[s] = ph
			_omega[s] = 0.0
			_omega_slow[s] = 0.0
		var hist: Array = _hist[s]
		hist.append([_time, float(_phi[s]), r.normalized().angle_to(_gravity().normalized())])
		while hist.size() > 2 and float(hist[0][0]) < _time - 3.0:
			hist.pop_front()
	_phi_ok = true
	if assist_max > 0.0:
		_assist_sum += (float(_assist_used[0]) + float(_assist_used[1])) * 0.5
		_assist_n += 1


## Testeille: kierrokset/s (3 s), suurin ja keskimääräinen kulma pystystä, avustus ja aika ruudussa.
## Tupsujen tila viimeisen window sekunnin (enintään 3 s) ajalta: kierrokset/s (etumerkki: vastapäivään lapun
## normaalin ympäri), suurin ja keskimääräinen kulma pystystä, avun keskiarvo (m/s²) ja laskenta-aika (ms/ruutu).
func stats(window := 3.0) -> Dictionary:
	var out := {"rps": [0.0, 0.0], "max_ang": [0.0, 0.0], "mean_ang": [0.0, 0.0], "assist": _assist_sum / maxf(_assist_n, 1),
		"ms": _ms_sum / maxf(_ms_n, 1), "awake": _awake}
	for s in 2:
		var hist: Array = _hist[s]
		if hist.size() < 2:
			continue
		var t_end: float = float(hist[-1][0])
		var i0 := 0
		while i0 < hist.size() - 2 and float(hist[i0][0]) < t_end - window:
			i0 += 1
		hist = hist.slice(i0)
		var dt: float = float(hist[-1][0]) - float(hist[0][0])
		out.rps[s] = (float(hist[-1][1]) - float(hist[0][1])) / TAU / maxf(dt, 1e-3)
		var mx := 0.0
		var sm := 0.0
		for h: Array in hist:
			mx = maxf(mx, float(h[2]))
			sm += float(h[2])
		out.max_ang[s] = rad_to_deg(mx)
		out.mean_ang[s] = rad_to_deg(sm / hist.size())
	return out


func reset_stats() -> void:
	_assist_sum = 0.0
	_assist_n = 0
	_ms_sum = 0.0
	_ms_n = 0


## Tupsujen pisteet (luurangon avaruus) testeille: [juuri, hattu, kärjet...] kummallekin.
func points(side: int) -> PackedVector3Array:
	if side >= _p.size():
		return PackedVector3Array()
	return _p[side]


# --- Piirto ----------------------------------------------------------------------

func _draw(cam: Camera3D) -> void:
	_im.clear_surfaces()
	var eye := _sk.to_local(cam.global_position) if cam != null else Vector3(0, 1.3, 3.0)
	# Hatut: kahdeksankulmainen lieriö juuresta hatun päähän.
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, hat_mat)
	for s in 2:
		var R: Vector3 = _root[s]
		var H: Vector3 = (_p[s] as PackedVector3Array)[0]
		var d := (H - R).normalized()
		var u := (d.cross(Vector3.UP) if absf(d.y) < 0.9 else d.cross(Vector3.RIGHT)).normalized()
		var w := d.cross(u)
		var r0 := HEAD_R * 0.55 * _k
		var r1 := HEAD_R * _k
		for j in 8:
			var a0 := TAU * float(j) / 8.0
			var a1 := TAU * float(j + 1) / 8.0
			var o0 := u * cos(a0) + w * sin(a0)
			var o1 := u * cos(a1) + w * sin(a1)
			var quad := [R - d * 0.0008 * _k + o0 * r0, H + o0 * r1, H + o1 * r1, R - d * 0.0008 * _k + o1 * r0]
			for tri: Array in [[0, 1, 2], [0, 2, 3]]:
				for kk: int in tri:
					var nrm: Vector3 = (o0 if kk < 2 else o1) if kk != 2 else o1
					_im.surface_set_normal(nrm)
					_im.surface_set_color(Color(1, 1, 1) if kk == 1 or kk == 2 else Color(0.8, 0.75, 0.7))
					_im.surface_add_vertex(quad[kk])
			# Hatun pohja (kortit lähtevät tästä).
			for v: Vector3 in [H + o1 * r1, H + o0 * r1, H + d * 0.0004 * _k]:
				_im.surface_set_normal(d)
				_im.surface_set_color(Color(0.9, 0.85, 0.75))
				_im.surface_add_vertex(v)
	_im.surface_end()
	# Kortit: kameraan päin kääntyvät nauhat, kapenevat kärkeä kohti.
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, strand_mat)
	for s in 2:
		var p: PackedVector3Array = _p[s]
		var H := p[0]
		var d := (H - (_root[s] as Vector3)).normalized()
		var u: Vector3 = _u[s] if s < _u.size() else Vector3.RIGHT
		var w := d.cross(u)
		for cd in CARDS:
			var th := TAU * float(cd) / float(CARDS)
			var pts := [H + (u * cos(th) + w * sin(th)) * RING_R * _k * 0.6]
			for sgi in range(1, CARD_SEG + 1):
				pts.append(p[_idx(cd, sgi)])
			var m := pts.size()
			var prev_l := Vector3.ZERO
			var prev_r := Vector3.ZERO
			for i in m:
				var q: Vector3 = pts[i]
				var tdir: Vector3 = ((pts[mini(i + 1, m - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
				var view := (eye - q).normalized()
				var side := tdir.cross(view)
				if side.length() < 1e-4:
					side = u
				side = side.normalized()
				var f := float(i) / float(m - 1)
				var hw := CARD_W * 0.5 * _k * lerpf(1.0, 0.55, f)
				var l := q - side * hw
				var r := q + side * hw
				if i > 0:
					var v0 := float(i - 1) / float(m - 1)
					var nrm := view
					for vv: Array in [[prev_l, 0.0, v0], [l, 0.0, f], [r, 1.0, f], [prev_l, 0.0, v0], [r, 1.0, f], [prev_r, 1.0, v0]]:
						_im.surface_set_normal(nrm)
						_im.surface_set_tangent(Plane(side, 1.0))
						_im.surface_set_uv(Vector2(vv[1], vv[2]))
						_im.surface_add_vertex(vv[0])
				prev_l = l
				prev_r = r
	_im.surface_end()
	if debug_draw:
		_draw_debug()


## Testikuvan apu: törmäyspallot magentana, vatsan taso syaanina ja esteet keltaisina (luurangon avaruudessa).
func _draw_debug() -> void:
	if _dbg == null:
		_dbg = MeshInstance3D.new()
		_dbg.set_meta("pehmea", true)
		add_child(_dbg)
		var dm := StandardMaterial3D.new()
		dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dm.vertex_color_use_as_albedo = true
		dm.no_depth_test = true
		_dbg.material_override = dm
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	for sp: Array in _spheres:
		var c: Vector3 = sp[0]
		var r: float = sp[1]
		for ax in 3:
			for j in 32:
				var a0 := TAU * float(j) / 32.0
				var a1 := TAU * float(j + 1) / 32.0
				for a: float in [a0, a1]:
					var v := Vector3(cos(a), sin(a), 0.0) if ax == 0 else (Vector3(cos(a), 0.0, sin(a)) if ax == 1 else Vector3(0.0, cos(a), sin(a)))
					im.surface_set_color(Color(1, 0, 1))
					im.surface_add_vertex(c + v * r)
	var bp: Vector3 = _belly[0]
	var bn: Vector3 = _belly[1]
	var e1 := bn.cross(Vector3.UP).normalized()
	var e2 := bn.cross(e1)
	for j in 5:
		var off := (float(j) - 2.0) * 0.03 * _k
		for v: Vector3 in [bp + e1 * off - e2 * 0.08 * _k, bp + e1 * off + e2 * 0.08 * _k, bp + e2 * off - e1 * 0.08 * _k, bp + e2 * off + e1 * 0.08 * _k]:
			im.surface_set_color(Color(0, 1, 1))
			im.surface_add_vertex(v)
	for cp: Array in _caps:
		im.surface_set_color(Color(1, 1, 0))
		im.surface_add_vertex(cp[0])
		im.surface_set_color(Color(1, 1, 0))
		im.surface_add_vertex(cp[1])
	im.surface_end()
	_dbg.mesh = im


# --- Testifunktiot ----------------------------------------------------------------

## Peittävyys nykyasennossa: lapun pienin rako ihoon (nännipinnan ja lähirungon pisteet skinnattuina hyllyntöineen),
## irronneet reunapisteet ja peittävyysmarginaali. {"top", "pasty", "margin_mm", "pierce", "loose", "min_gap_mm"}.
func coverage(top_visible: bool) -> Dictionary:
	var out := {"top": top_visible, "pasty": pasty_visible(), "margin_mm": INF, "pierce": 0, "loose": 0, "min_gap_mm": INF,
		"max_edge_mm": 0.0, "cup_miss": int(geo.get("cup_miss", 0)), "under_cup": bool(geo.get("under_cup", false))}
	if geo.is_empty():
		return out
	var body: MeshInstance3D = ch.body_mi
	var m := body.mesh
	var sn := _mat_surface(m, "nipple")
	var S0 := _arrays(m, 0)
	var SN := _arrays(m, sn)
	var mesh_arr := (geo.mesh as ArrayMesh).surface_get_arrays(0)
	var pv: PackedVector3Array = mesh_arr[Mesh.ARRAY_VERTEX]
	var pb: PackedInt32Array = mesh_arr[Mesh.ARRAY_BONES]
	var pw: PackedFloat32Array = mesh_arr[Mesh.ARRAY_WEIGHTS]
	var pc: PackedByteArray = mesh_arr[Mesh.ARRAY_CUSTOM1]
	for s in 2:
		var sd: Dictionary = geo.sides[s]
		out.margin_mm = minf(float(out.margin_mm), float(sd.margin) * 1000.0)
		var o: Vector3 = sd.o
		var nav: Vector3 = sd.nav
		var e_out: Vector3 = sd.e_out
		var e_up: Vector3 = sd.e_up
		var Rj: PackedFloat32Array = sd.Rj
		var R: float = sd.R
		var base: int = sd.base
		# Lapun pisteet nykyasennossa.
		var cur := PackedVector3Array()
		cur.resize(int(sd.ns))
		for i in int(sd.ns):
			var v := base + i
			cur[i] = skin_point(pv[v], pb.slice(v * 4, v * 4 + 4), pw.slice(v * 4, v * 4 + 4), Vector3(pc[v * 4], pc[v * 4 + 1], pc[v * 4 + 2]) / 255.0)
		for A: Dictionary in [SN, S0]:
			var av: PackedVector3Array = A.vs
			var per: int = A.per
			var c1: PackedByteArray = A.c1
			for i in av.size():
				var d := av[i] - o
				if av[i].x * (1.0 if s == 0 else -1.0) <= 0.0:
					continue
				var q := Vector2(d.dot(e_out), d.dot(e_up))
				if q.length() >= _r_at(Rj, q) * 0.98 or d.length() > R * 1.5:
					continue
				var tri := _cell_tri(q, Rj)
				if tri.is_empty():
					continue
				var bones := (A.bi as PackedInt32Array).slice(i * per, i * per + per)
				var weights := (A.bw as PackedFloat32Array).slice(i * per, i * per + per)
				var jw := Vector3(c1[i * 4], c1[i * 4 + 1], c1[i * 4 + 2]) / 255.0 if c1.size() >= (i + 1) * 4 else Vector3.ZERO
				var sp := skin_point(av[i], bones, weights, jw)
				var n_cur := skin_dir(nav, bones, weights)
				var lp := Vector3.ZERO
				for kk in 3:
					lp += cur[tri[kk]] * float(tri[3][kk])
				var gap_v := (lp - sp).dot(n_cur) * float(ch._scale)
				out.min_gap_mm = minf(float(out.min_gap_mm), gap_v * 1000.0)
				if gap_v < 0.0003:
					out.pierce = int(out.pierce) + 1
		# Reunarengas: ei saa irrota iholta (yli 6 mm) eikä uppota.
		var ring0 := 1 + RINGS * SEGS
		for j in SEGS:
			var i := ring0 + j
			var v := base + i
			var q2: Vector2 = (sd.s2 as PackedVector2Array)[i]
			var hits_skin := _skin_at(S0, SN, o, nav, e_out, e_up, q2, s)
			if hits_skin.is_empty():
				continue
			var sp: Vector3 = skin_point(hits_skin.p, hits_skin.bones, hits_skin.weights, hits_skin.jw)
			var e := (cur[i] - sp).dot(skin_dir(nav, hits_skin.bones, hits_skin.weights)) * float(ch._scale)
			out.max_edge_mm = maxf(float(out.max_edge_mm), e * 1000.0)
			if e > 0.006 or e < -0.0005:
				out.loose = int(out.loose) + 1
	return out


## Ihon piste lepoasennossa tangenttitason kohdan q kohdalla (projektio -nav:in suuntaan) attribuutteineen.
func _skin_at(S0: Dictionary, SN: Dictionary, o: Vector3, nav: Vector3, e_out: Vector3, e_up: Vector3, q: Vector2, side: int) -> Dictionary:
	var sg := 1.0 if side == 0 else -1.0
	var best := {}
	var by := -INF
	for si in 2:
		var A: Dictionary = [S0, SN][si]
		var av: PackedVector3Array = A.vs
		var aix: PackedInt32Array = A.ix
		for t in range(0, aix.size(), 3):
			var a := av[aix[t]]
			if a.x * sg <= 0.0 or (a - o).length() > 0.07:
				continue
			var b := av[aix[t + 1]]
			var c := av[aix[t + 2]]
			var a2 := Vector2((a - o).dot(e_out), (a - o).dot(e_up))
			var b2 := Vector2((b - o).dot(e_out), (b - o).dot(e_up))
			var c2 := Vector2((c - o).dot(e_out), (c - o).dot(e_up))
			var v0 := b2 - a2
			var v1 := c2 - a2
			var v2 := q - a2
			var den := v0.x * v1.y - v1.x * v0.y
			if absf(den) < 1e-14:
				continue
			var w1 := (v2.x * v1.y - v1.x * v2.y) / den
			var w2 := (v0.x * v2.y - v2.x * v0.y) / den
			var w0 := 1.0 - w1 - w2
			if w0 < -1e-5 or w1 < -1e-5 or w2 < -1e-5:
				continue
			var y := (a - o).dot(nav) * w0 + (b - o).dot(nav) * w1 + (c - o).dot(nav) * w2
			if y > by:
				by = y
				var at := _skin_attr([S0, SN], [0, 0, 0, 0, 0, 0, si, aix[t], aix[t + 1], aix[t + 2]], Vector3(w0, w1, w2))
				at["p"] = a * w0 + b * w1 + c * w2
				best = at
	return best


## Kiinnityksen tarkistus: helmen paistettu (bake_mesh_from_current_skeleton_pose) keskipiste vs. skin_point ilman
## hyllyntää (paistossa ei ole varjostimen siirtoa). Palauttaa suurimman eron metreinä (todellinen) tai -1.
func bake_check() -> float:
	if bead_mi == null or not bead_mi.is_inside_tree():
		return -1.0
	var baked := bead_mi.bake_mesh_from_current_skeleton_pose()
	if baked == null or baked.get_surface_count() == 0:
		return -1.0
	var bv: PackedVector3Array = baked.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var half := bv.size() / 2
	var worst := 0.0
	for s in 2:
		var cen := Vector3.ZERO
		for i in range(s * half, (s + 1) * half):
			cen += bv[i]
		cen /= float(half)
		var sd: Dictionary = geo.sides[s]
		var want := skin_point(sd.bead, sd.bones, sd.weights, sd.jw, false)
		worst = maxf(worst, cen.distance_to(want) * float(ch._scale))
	return worst


## Synteettinen ruudunpäivitystesti: juuri kiertää 1,5 cm:n ympyrää 2,2 Hz, 4 s tahdeilla 1/30, 1/60 ja 1/144.
## Verrataan tilastoja (keskikulma pystystä, kierrokset/s): [{"hz", "mean_ang", "rps"}, ...].
var FR_DRIVE_HZ := 1.2
var FR_DRIVE_A := 0.014
func frame_rate_test() -> Array:
	var res := []
	for hz: float in [30.0, 60.0, 144.0]:
		# Resonanssin (n. 1,8 Hz) alapuolella säännöllinen pakotettu heilunta (n. 5°): kaoottinen heilunta (2,2 Hz) vaihteli
		# jo samalla ruudunpäivityksellä ±5° lähtötilan mukaan, joten se ei mitannut ruudunpäivityksen vaikutusta.
		var st := synthetic(1.0 / hz, 6.0, FR_DRIVE_HZ, FR_DRIVE_A, 0.0, 0.0, 0, false, true)
		st["hz"] = hz
		res.append(st)
	return res


## Kiinnityspisteen poikkeama, jolla vartalon liike pumppaa tupsua (kuin keinua tai hulavannetta): poikkeama on
## kärjen nopeuden suuntaan (kohtisuoraan juuri-kärki-suuntaa ja lapun normaalia vastaan), joten kiinnityspisteen
## kiihtyvyys työntää kärkeä sen liikkeen suuntaan. Haluttuun pyörimissuuntaan (dir = +1/-1 lapun normaalin ympäri) täysi,
## vastakkaiseen OPPOSE-osuus: heilahdus kasvaa, kunnes tupsu menee yli ja pyörii haluttuun suuntaan. Luurangon
## avaruudessa, pituus 0..1.
var oppose := 0.5
const PUMP_V := 0.25  # m/s: kärjen nopeus, jolla pumppaus on täysi
var TOP_HELP := 0.35  # pyörivän tupsun pumpun vähimmäisosuus (yläkohdan yli)
var TOP_HELP_RPS := 1.0  # kierrosta/s (keskinopeus), josta alkaen yläkohdan apu on päällä
func drive_dir(side: int, target_hz: float) -> Vector3:
	var dir := signf(target_hz)
	if side >= _p.size() or not _awake:
		return Vector3.ZERO
	var R: Vector3 = _root[side]
	var n: Vector3 = _n[side]
	var p: PackedVector3Array = _p[side]
	var pp: PackedVector3Array = _pp[side]
	var tip := Vector3.ZERO
	var v := Vector3.ZERO
	for cd in CARDS:
		var i := _idx(cd, CARD_SEG)
		tip += p[i]
		v += p[i] - pp[i]
	tip /= float(CARDS)
	v /= float(CARDS) * STEP
	var r := tip - R
	r -= n * r.dot(n)
	if r.length() < 1e-5:
		return Vector3.ZERO
	var t := n.cross(r.normalized())  # vastapäivään normaalin ympäri
	var vt := v.dot(t) / _k  # m/s
	var g := clampf(vt / PUMP_V, -1.0, 1.0)
	if g * dir < 0.0:
		# Väärään suuntaan: heilahdusta saa kasvattaa (puolella teholla), mutta väärään suuntaan pyörivää jarrutetaan.
		g *= -0.6 if float(_omega[side]) * dir < -TAU * 0.5 else oppose
	elif target_hz != 0.0:
		# Pyörivää tupsua autetaan yläkohdan yli: hitaassa kohdassa (pieni nopeus) pumppu olisi lähes nolla.
		if float(_omega_slow[side]) * dir > TAU * TOP_HELP_RPS:
			g = dir * maxf(absf(g), TOP_HELP)
		# Tavoitenopeuden lähellä pumppaus hiipuu ja sen yli kääntyy jarruksi (hetkellinen nopeus; kierroksen keskinopeus
		# _omega_slow kokeiltiin, ja pyöritys muuttui epätasaisemmaksi: ylinopeus ja suunnanvaihdot).
		var over := float(_omega[side]) / TAU / target_hz
		g *= clampf((1.0 - over) * 4.0, -0.5, 1.0)
	return t * g


## Synteettinen ajo (testit ja viritys): juuret kiertävät lapun normaalia vastaan kohtisuorassa tasossa ympyrää
## (säde a_drive m, f_drive Hz; puolet peilikuvina), aika-askel dt, kesto secs. spin_target (kierrosta/s) ja assist
## (m/s²) kuten tupsuliikkeessä. Tila palautetaan ajon jälkeen. {"mean_ang", "rps", "max_ang", "assist"}.
func synthetic(dt: float, secs: float, f_drive: float, a_drive: float, spin_target: float, assist: float, feedback := 0, same_dir := false, level := false) -> Dictionary:
	var keep_p := _p.duplicate(true)
	var keep_pp := _pp.duplicate(true)
	var keep := [_root.duplicate(), _root_prev.duplicate(), _n.duplicate(), _n_prev.duplicate(), _acc, _phi_ok, _hist.duplicate(true), _time,
		_omega.duplicate(), _phi.duplicate(), spin_hz.duplicate(), assist_max, _assist_sum, _assist_n, _omega_slow.duplicate()]
	var keep_caps := _caps.duplicate()
	var keep_sph := _spheres.duplicate()
	var keep_jig := _sph_jig.duplicate()
	_sph_jig = []  # keinotekoisessa ajossa pallot ovat jäykkiä ja liikkuvat kiinnityspisteen mukana
	var a0 := anchor(0)
	var a1 := anchor(1)
	if level:
		# Toistettava lähtö (ruudunpäivitystesti): normaalit vaakatasoon, jolloin tanssin hetkellinen kallistus ei vaikuta.
		var upv := (_sk.global_transform.basis.inverse() * Vector3.UP).normalized()
		for a: Array in [a0, a1]:
			var nn: Vector3 = a[1]
			a[1] = (nn - upv * nn.dot(upv)).normalized()
	_root = [a0[0], a1[0]]
	_n = [a0[1], a1[1]]
	var keep_noobs := no_obstacles
	if level:
		no_obstacles = true  # vain lapun kartio: rintapallot ja vatsa riippuisivat tanssin hetkestä
	_omega = [0.0, 0.0]  # viuhkan kartio (CONE_SPIN) riippuu nopeudesta jo esilämmityksessä
	_omega_slow = [0.0, 0.0]
	_wake()
	_caps.clear()
	_time = 0.0
	_hist = [[], []]
	spin_hz = [spin_target, spin_target if (feedback == 2 or same_dir) else -spin_target]
	assist_max = assist
	_assist_sum = 0.0
	_assist_n = 0
	var sph0 := _spheres.duplicate(true)
	var t := 0.0
	var base0: Vector3 = a0[0]
	var base1: Vector3 = a1[0]
	var up := (_sk.global_transform.basis.inverse() * Vector3.UP).normalized()
	var n0: Vector3 = a0[1]
	var e1 := n0.cross(up).normalized()
	var e2 := e1.cross(n0).normalized()
	while t < secs:
		t += dt
		var ph := t * TAU * f_drive
		var off := (e1 * cos(ph) + e2 * sin(ph)) * a_drive * _k
		var off1 := Vector3(-off.x, off.y, off.z)
		if feedback > 0:
			# Takaisinkytketty: 1 = kumpikin juuri erikseen tupsunsa edellä; 2 = rinta siirtyy kokonaisena (sivulle ja
			# pystyyn sama, samansuuntainen pyöritys); 3 = vain pystyhytkytys (sama molemmille, peilikuvapyöritys).
			var d0 := drive_dir(0, spin_target)
			var d1 := drive_dir(1, spin_target if feedback == 2 else -spin_target)
			if feedback == 2:
				var lat := (d0.dot(e1) + d1.dot(e1)) * 0.5
				var ver := (d0.dot(e2) + d1.dot(e2)) * 0.5
				d0 = e1 * lat + e2 * ver
				d1 = d0
			elif feedback == 3:
				var ver := (d0.dot(e2) + d1.dot(e2)) * 0.5
				d0 = e2 * ver
				d1 = d0
			_fb[0] = (_fb[0] as Vector3).lerp(d0, 0.7)
			_fb[1] = (_fb[1] as Vector3).lerp(d1, 0.7)
			off = (_fb[0] as Vector3).limit_length(1.0) * a_drive * _k
			off1 = (_fb[1] as Vector3).limit_length(1.0) * a_drive * _k
		_root_prev = _root.duplicate()
		_n_prev = _n.duplicate()
		_root = [base0 + off, base1 + off1]
		_spheres[0] = [(sph0[0][0] as Vector3) + off, sph0[0][1]]
		_spheres[1] = [(sph0[1][0] as Vector3) + off1, sph0[1][1]]
		_simulate(dt, false)
		_time = t
		_measure(dt)
	no_obstacles = keep_noobs
	var st := stats()
	var out := {"mean_ang": (float(st.mean_ang[0]) + float(st.mean_ang[1])) * 0.5, "rps": (absf(float(st.rps[0])) + absf(float(st.rps[1]))) * 0.5,
		"rps_l": float(st.rps[0]), "rps_r": float(st.rps[1]), "max_ang": (float(st.max_ang[0]) + float(st.max_ang[1])) * 0.5, "assist": st.assist}
	_p = keep_p
	_pp = keep_pp
	_root = keep[0]
	_root_prev = keep[1]
	_n = keep[2]
	_n_prev = keep[3]
	_acc = keep[4]
	_phi_ok = keep[5]
	_hist = keep[6]
	_time = keep[7]
	_omega = keep[8]
	_omega_slow = keep[14]
	_phi = keep[9]
	spin_hz = keep[10]
	assist_max = keep[11]
	_assist_sum = keep[12]
	_assist_n = keep[13]
	_caps = keep_caps
	_spheres = keep_sph
	_sph_jig = keep_jig
	return out


## Tupsujen pienin rako ihoon (rungon skinnattu verkko, pisteet juuren 14 cm:n säteellä; negatiivinen = sisällä) ja
## lisäesteisiin (käärme). Metreinä (todellinen). {"skin": .., "snake": ..}
func clearance() -> Dictionary:
	var out := {"skin": INF, "snake": INF, "skin_at": Vector3.ZERO, "skin_pt": -1}
	if _p.size() < 2:
		return out
	var body: MeshInstance3D = ch.body_mi
	var A := _arrays(body.mesh, 0)
	var av: PackedVector3Array = A.vs
	var an: PackedVector3Array = A.ns
	var per: int = A.per
	var c1: PackedByteArray = A.c1
	var near := []
	for s in 2:
		var rest_anchor: Vector3 = (geo.sides[s] as Dictionary).bead
		for i in av.size():
			if av[i].distance_to(rest_anchor) < 0.14:
				near.append(i)
	var sp := PackedVector3Array()
	var sn := PackedVector3Array()
	for i: int in near:
		var bones := (A.bi as PackedInt32Array).slice(i * per, i * per + per)
		var weights := (A.bw as PackedFloat32Array).slice(i * per, i * per + per)
		var jw := Vector3(c1[i * 4], c1[i * 4 + 1], c1[i * 4 + 2]) / 255.0 if c1.size() >= (i + 1) * 4 else Vector3.ZERO
		sp.append(skin_point(av[i], bones, weights, jw))
		sn.append(skin_dir(an[i], bones, weights))
	for s in 2:
		var p: PackedVector3Array = _p[s]
		for q in p:
			var best := INF
			var bi := -1
			for j in sp.size():
				var d := q.distance_squared_to(sp[j])
				if d < best:
					best = d
					bi = j
			if bi >= 0:
				var g := (q - sp[bi]).dot(sn[bi]) * float(ch._scale)
				if g < float(out.skin):
					out.skin = g
					out.skin_at = av[near[bi]]  # lepoasennon ihon piste (verkon avaruus)
					out.skin_pt = p.find(q)
					out.skin_side = s  # kumman puolen tupsu (0 vasen, 1 oikea)
					out.skin_q = q  # tupsun piste (luurangon avaruus)
					out.skin_now = sp[bi]  # ihon piste nyt (luurangon avaruus)
		if extra_capsules.is_valid():
			for cp: Array in extra_capsules.call():
				for q in p:
					var g2 := (_seg_dist(q, cp[0], cp[1]) - float(cp[2])) * float(ch._scale)
					out.snake = minf(float(out.snake), g2)
	return out
