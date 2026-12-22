extends MeshInstance3D
## Pyyttoni tanssijan käsivarsilla ja harteilla (kaarmetanssi.gd, Titty Twister): albiinotiikeripyton, 2,5 m,
## kermanvalkoinen, voinkeltaiset laikut ja punaiset silmät. Runko on köysi (verlet, N nivelpistettä) luurangon
## avaruudessa: solmu on luurangon lapsi, joten hahmon siirtely ei heiluta käärmettä eikä maailman kaukaiset koordinaatit
## (Kajaani on kilometrien päässä origosta) tuo kohinaa. Häntä kiertyy vasemman kyynärvarren ympäri ja kaula oikean
## kyynärvarren ympäri (kiinteät pisteet kierteellä), väli makaa harteilla niskan takana painovoiman ja vartalon
## varassa: nivelpisteet työnnetään vartalon kappaleiden pinnalle (Lapimenot.parts, mitattu verkosta). Pää ja kaula
## nousevat oikean käden edestä ohjattuun asentoon (head_target), kieli lipoo.
## Putki rakennetaan joka ruutu Catmull-Rom-käyrälle; laikut on laskettu kerran pinnan (pituus, kehä) pisteille.

const Lapimenot := preload("res://scripts/lapimenot.gd")

const N := 48  # nivelpisteet hännästä päähän
const SEG := 0.05  # m nivelväli (pituus 2,35 m)
const R_MAX := 0.04  # m rungon paksuin säde
const SIDES := 14  # putken kehän pisteet
const SUB := 3  # käyräpisteitä nivelväliä kohti
const ITER := 6
const DAMP := 0.9  # verletin vaimennus askeleella (käärme on raskas ja kiinni ihossa)
const BEND := 0.08  # taivutusjäykkyys (suoristaa kulmia)
const TAIL_PIN := 10  # hännän kiinteät pisteet vasemman kyynärvarren kierteellä
## Vapaan välin pehmeät tukipisteet (indeksi TAIL_PIN:stä): vasen olka, niskan takana, oikea olka. Käärme pitää kiinni
## harteista; ilman tukea väli valui lenkeiksi käsivarsien alle.
const ANCHORS := [[7, "upperarm_l"], [11, "neck_01"], [15, "upperarm_r"]]
const ANCHOR_PULL := 0.45
const NECK_PIN := 6  # kaulan kiinteät pisteet oikean kyynärvarren kierteellä ennen ohjattua kaulaa
const HEAD_N := 9  # ohjattu kaula ja pää (viimeiset pisteet)
const CREAM := Color(0.95, 0.92, 0.83)
const BUTTER := Color(0.97, 0.78, 0.3)
const BELLY := Color(0.98, 0.96, 0.9)
const BODY_PARTS := ["spine_02", "spine_03", "neck_01", "Head", "upperarm_l", "lowerarm_l", "hand_l", "upperarm_r",
	"lowerarm_r", "hand_r", "pelvis", "spine_01"]

var ch: Node3D  # tanssija (character.gd)
var head_target := Vector3.ZERO  # pään paikka luurangon avaruudessa (kaarmetanssi.gd)
var head_look := Vector3(0, 0, 1)  # pään suunta luurangon avaruudessa (pää pidetään tähän suuntaan vaakasuorana)
## Kierteiden paikka: 0 = kyynärvarren ympäri (tavallinen), 1 = liukunut olkavarren ympäri (kaarmetanssi.gd riisuu:
## kädet selän taakse ja yläosan heitto, kyynärvarret vapaina). Hännän kierre vasemmalla, kaulan oikealla.
var slide_l := 0.0
var slide_r := 0.0
var _p := PackedVector3Array()
var _pv := PackedVector3Array()
var _k := 1.0  # metristä luurangon yksiköihin
var _cols := PackedColorArray()
var _st: SurfaceTool
var _eyes: Array[MeshInstance3D] = []
var _tongue: MeshInstance3D
var _t := 0.0
var _flick := 0.0


func setup(dancer: Node3D) -> void:
	ch = dancer
	var sk: Skeleton3D = ch.skeleton
	sk.add_child(self)
	transform = Transform3D.IDENTITY
	_k = 1.0 / sk.global_transform.basis.get_scale().y
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.32
	mat.metallic_specular = 0.7
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_build_pattern()
	for i in 2:
		var e := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.0045 * _k
		sm.height = 0.008 * _k
		sm.radial_segments = 10
		sm.rings = 6
		e.mesh = sm
		var em := StandardMaterial3D.new()
		em.albedo_color = Color(0.85, 0.12, 0.15)
		em.roughness = 0.05
		em.metallic_specular = 1.0
		e.material_override = em
		add_child(e)
		_eyes.append(e)
	_tongue = MeshInstance3D.new()
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(0.25, 0.05, 0.1)
	tm.roughness = 0.4
	tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_tongue.material_override = tm
	add_child(_tongue)


const HEAD_L := 0.085  # m pään pituus
const NECK_L := 0.16  # m kaulan kapeneminen pään takana


## Paksuus hännästä (u = 0) päähän (u = 1): [leveys, korkeus] (säteet metreinä).
func _radius(u: float) -> Vector2:
	var L := SEG * (N - 1)
	var uh := 1.0 - HEAD_L / L
	var un := uh - NECK_L / L
	var r: float
	if u < 0.35:
		r = lerpf(0.004, R_MAX, pow(u / 0.35, 0.7))
	elif u < un:
		r = R_MAX
	elif u < uh:
		r = lerpf(R_MAX, 0.02, smoothstep(un, uh, u))  # kaula
	else:
		# Pää (hu 0 = niska, 1 = kuonon kärki): leuan kulmat leveimmät, päälaki litteä, kuono kapenee ja pyöristyy.
		var hu := (u - uh) / (1.0 - uh)
		var w := lerpf(0.02, 0.029, smoothstep(0.0, 0.3, hu)) if hu < 0.3 else lerpf(0.029, 0.013, (hu - 0.3) / 0.6)
		if hu > 0.9:
			w = 0.013 * sqrt(maxf(1.0 - (hu - 0.9) / 0.1, 0.0)) + 0.002
		return Vector2(w, w * lerpf(0.66, 0.55, hu))
	return Vector2(r, r * 0.92)


## Laikut: albiinotiikeripytonin voinkeltaiset, epäsäännölliset laikut selässä ja kyljissä, vatsa vaalea.
func _build_pattern() -> void:
	var rings := (N - 1) * SUB + 1
	_cols.resize(rings * (SIDES + 1))
	for i in rings:
		var s := float(i) / float(SUB) * SEG  # m hännästä
		for j in SIDES + 1:
			var a := float(j) / float(SIDES) * TAU  # 0 = selkä, PI = vatsa
			var dorsal := cos(a)
			var c := CREAM
			if dorsal > -0.35:
				# Laikkukenttä: kaksi siniaaltoa ja hajautus antavat epäsäännölliset, toistumattomat laikut.
				var side := sin(a)
				var f := sin(s * 23.0 + 1.7 * sin(s * 5.3)) * 0.6 + sin(s * 11.0 + side * 2.4 + 0.9) * 0.4
				f += 0.35 * sin(side * 5.0 + s * 3.0)
				var edge := smoothstep(0.15, 0.4, f)
				c = CREAM.lerp(BUTTER, edge * smoothstep(-0.35, 0.1, dorsal))
				if absf(side) > 0.6 and dorsal < 0.4:  # kylkien pienet laikut
					var g := sin(s * 37.0 + side * 3.0)
					c = c.lerp(BUTTER.darkened(0.08), smoothstep(0.55, 0.8, g) * 0.8)
			else:
				c = BELLY
			var u := s / (SEG * (N - 1))
			if u > 0.93:  # pää: päälaella vaalea, kuonon kärki ja kylki keltaisempi
				c = c.lerp(BUTTER, 0.35 * smoothstep(0.93, 1.0, u))
			_cols[i * (SIDES + 1) + j] = c


func _init_chain() -> void:
	var tail := _helix("_l", TAIL_PIN, true)
	var neck := _helix("_r", NECK_PIN, false)
	_p.resize(N)
	var a := tail[TAIL_PIN - 1]
	var b := neck[0]
	var mid0 := TAIL_PIN
	var mid1 := N - HEAD_N - NECK_PIN
	var back := _bone("neck_01") - _fwd() * 0.12 * _k
	for i in N:
		if i < TAIL_PIN:
			_p[i] = tail[i]
		elif i < mid1:
			var u := float(i - mid0) / float(mid1 - mid0)
			var q := a.lerp(back, u * 2.0) if u < 0.5 else back.lerp(b, u * 2.0 - 1.0)
			_p[i] = q
		elif i < mid1 + NECK_PIN:
			_p[i] = neck[i - mid1]
		else:
			_p[i] = neck[NECK_PIN - 1] + _fwd() * SEG * _k * (i - mid1 - NECK_PIN + 1)
	_pv = _p.duplicate()


func _bone(nm: String) -> Vector3:
	var sk: Skeleton3D = ch.skeleton
	return sk.get_bone_global_pose(sk.find_bone(nm)).origin


func _fwd() -> Vector3:
	var sk: Skeleton3D = ch.skeleton
	return (sk.global_transform.basis.inverse() * (ch.global_basis * Vector3(0, 0, -1))).normalized()


## Kiinteät pisteet kierteellä kyynärvarren ympäri: ranteesta kyynärpäätä kohti (häntä) tai kyynärpäästä ranteeseen
## (kaula), yksi kierros, säde = varren pinta + käärmeen säde. slide_l/slide_r siirtää kierteen pitkin kättä olkavarren
## ympäri (paikka murtoviivalla olka 0 - kyynärpää 1 - ranne 2, akseli murtoviivan suunta kohdassa).
func _helix(lr: String, n: int, from_wrist: bool) -> PackedVector3Array:
	var sk: Skeleton3D = ch.skeleton
	var sh := _bone("upperarm" + lr)
	var e := _bone("lowerarm" + lr)
	var w := _bone("hand" + lr)
	var sl := clampf(slide_l if lr == "_l" else slide_r, 0.0, 1.0)
	sl = sl * sl * (3.0 - 2.0 * sl)
	var up := sk.global_transform.basis.inverse() * Vector3.UP
	var out := PackedVector3Array()
	var span := (0.55 if from_wrist else 0.5)  # osuus varresta
	var rr0 := (0.034 + 0.03) * _k
	var turns := maxf(float(n - 1) * SEG * _k - span * (w - e).length() * 0.5, 0.05) / (TAU * rr0)  # kierroksia nivelvälin mukaan
	var arm := func(x: float) -> Vector3:
		return sh.lerp(e, clampf(x, 0.0, 1.0)) if x < 1.0 else e.lerp(w, clampf(x - 1.0, 0.0, 1.0))
	for i in n:
		var f := float(i) / float(n - 1)
		var t := (0.85 - f * span) if from_wrist else (0.35 + f * span)  # osuus kyynärpäästä ranteeseen
		var x := lerpf(1.0 + t, t + 0.05, sl)
		var c: Vector3 = arm.call(x)
		var ax: Vector3 = ((arm.call(x + 0.12) as Vector3) - (arm.call(x - 0.12) as Vector3)).normalized()
		var u := up - ax * up.dot(ax)
		if u.length() < 0.3:
			u = _fwd() - ax * _fwd().dot(ax)
		u = u.normalized()
		var v := ax.cross(u)
		var rr := lerpf(0.047, 0.034, smoothstep(0.75, 1.25, x)) * _k + 0.03 * _k
		var ang := f * TAU * turns * (1.0 if lr == "_r" else -1.0) + PI * 0.5
		out.append(c + (u * cos(ang) + v * sin(ang)) * rr)
	return out


func _process(delta: float) -> void:
	if ch == null or ch.skeleton == null or not is_visible_in_tree():
		return
	_t += delta
	var sk: Skeleton3D = ch.skeleton
	if _p.size() != N:
		_init_chain()
	var dt := minf(delta, 0.05)
	var g := (sk.global_transform.basis.inverse() * Vector3(0, -9.8, 0)) * dt * dt
	var tail := _helix("_l", TAIL_PIN, true)
	var neck := _helix("_r", NECK_PIN, false)
	var n0 := N - HEAD_N - NECK_PIN
	# Ohjattu kaula ja pää: neliöllinen Bézier kaulan kierteen lopusta niskaan, josta pää (kaksi viimeistä väliä)
	# jatkaa katsesuuntaan head_look (vaakasuoraan).
	var w0 := neck[NECK_PIN - 1]
	var hl := head_look.normalized()
	var nape := head_target - hl * SEG * 2.0 * _k
	# Kuutiollinen Bézier: kaula nousee kädestä ylös ja kaartuu niskaan katsesuunnan takaa (ei taitetta pään alle).
	var upv := (sk.global_transform.basis.inverse() * Vector3.UP).normalized()
	var c1 := w0 + upv * 0.13 * _k + (nape - w0) * 0.15
	var c2 := nape - hl * 0.12 * _k
	var head_pts := PackedVector3Array()
	for i in HEAD_N - 2:
		var f := float(i + 1) / float(HEAD_N - 2)
		var e := 1.0 - f
		head_pts.append(w0 * e * e * e + c1 * 3.0 * e * e * f + c2 * 3.0 * e * f * f + nape * f * f * f)
	head_pts.append(nape + hl * SEG * _k)
	head_pts.append(head_target)
	for i in N:
		if i < TAIL_PIN or (i >= n0 and i < n0 + NECK_PIN):
			continue
		var v := (_p[i] - _pv[i]) * DAMP
		_pv[i] = _p[i]
		_p[i] += v + g
		if i >= n0 + NECK_PIN:  # kaula ja pää vetävät kohti ohjattua asentoa (lihakset)
			_p[i] = _p[i].lerp(head_pts[i - n0 - NECK_PIN], 0.35 if i < N - 3 else 0.8)
	var ps: Dictionary = Lapimenot.parts(ch)
	var bodies := []
	for nm: String in BODY_PARTS:
		if ps.has(nm):
			var pt: Dictionary = ps[nm]
			bodies.append([pt, sk.get_bone_global_pose(pt.bi)])
	var seg := SEG * _k
	var up := (sk.global_transform.basis.inverse() * Vector3.UP).normalized()
	var back := -_fwd()
	var anc := []
	for a: Array in ANCHORS:
		var bp := _bone(a[1])
		var off := up * 0.1 if a[1] != "neck_01" else back * 0.1 + up * 0.03
		anc.append([TAIL_PIN + int(a[0]), bp + off * _k])
	for _it in ITER:
		for a: Array in anc:
			_p[a[0]] = _p[a[0]].lerp(a[1], ANCHOR_PULL)
		for i in TAIL_PIN:
			_p[i] = tail[i]
		for i in NECK_PIN:
			_p[n0 + i] = neck[i]
		for i in range(1, N):  # nivelvälit
			var d := _p[i] - _p[i - 1]
			var l := d.length()
			if l < 0.000001:
				continue
			var corr := d * (1.0 - seg / l) * 0.5
			var pin0 := i - 1 < TAIL_PIN or (i - 1 >= n0 and i - 1 < n0 + NECK_PIN)
			var pin1 := i < TAIL_PIN or (i >= n0 and i < n0 + NECK_PIN)
			if pin0 and not pin1:
				_p[i] -= corr * 2.0
			elif pin1 and not pin0:
				_p[i - 1] += corr * 2.0
			elif not pin0 and not pin1:
				_p[i - 1] += corr
				_p[i] -= corr
		for i in range(1, N - 1):  # taivutus: keskipiste kohti naapurien keskiarvoa
			if i < TAIL_PIN or (i >= n0 and i < n0 + NECK_PIN):
				continue
			_p[i] = _p[i].lerp((_p[i - 1] + _p[i + 1]) * 0.5, BEND)
		for i in N:  # vartalon pinnalle
			if i < TAIL_PIN or (i >= n0 and i < n0 + NECK_PIN):
				continue
			_p[i] = _push_out(_p[i], bodies, _radius(float(i) / float(N - 1)).x * _k)
	_rebuild()


func _push_out(q: Vector3, bodies: Array, rs: float) -> Vector3:
	for b: Array in bodies:
		var pt: Dictionary = b[0]
		var gp: Transform3D = b[1]
		var d: Vector3 = gp.affine_inverse() * q - (pt.c as Vector3)
		var ax: Vector3 = pt.a
		var tt := d.dot(ax)
		var t0: float = pt.t0
		var t1: float = pt.t1
		if tt < t0 - rs or tt > t1 + rs:
			continue
		var radial := d - ax * tt
		var rl := radial.length()
		if rl < 0.00001:
			continue
		var r := Lapimenot._radius(pt, clampf(tt, t0, t1), d) + rs
		if tt < t0 or tt > t1:  # pään yli: pallomainen pääty
			var over := (t0 - tt) if tt < t0 else (tt - t1)
			r = sqrt(maxf(r * r - over * over, 0.0))
		if rl < r:
			q = gp * ((pt.c as Vector3) + ax * tt + radial / rl * r)
	return q


## Putki Catmull-Rom-käyrälle, kehän kehys kuljetetaan pitkin rungon selkäpuoli ylöspäin (laikut pysyvät selässä).
func _rebuild() -> void:
	var sk: Skeleton3D = ch.skeleton
	var up := (sk.global_transform.basis.inverse() * Vector3.UP).normalized()
	var pts := PackedVector3Array()
	for i in N - 1:
		var p0 := _p[maxi(i - 1, 0)]
		var p1 := _p[i]
		var p2 := _p[i + 1]
		var p3 := _p[mini(i + 2, N - 1)]
		for s in SUB:
			var t := float(s) / float(SUB)
			var t2 := t * t
			var t3 := t2 * t
			pts.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
				+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	pts.append(_p[N - 1])
	var m := pts.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nrm := Vector3.ZERO
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	verts.resize(m * (SIDES + 1))
	norms.resize(m * (SIDES + 1))
	var head_dir := Vector3.ZERO
	var head_up := up
	for i in m:
		var tdir := (pts[mini(i + 1, m - 1)] - pts[maxi(i - 1, 0)]).normalized()
		if i == 0:
			nrm = (up - tdir * up.dot(tdir)).normalized()
		else:
			nrm = (nrm - tdir * nrm.dot(tdir)).normalized()
			var want := (up - tdir * up.dot(tdir))
			if want.length() > 0.2:
				nrm = nrm.slerp(want.normalized(), 0.08).normalized()  # selkä hiljalleen ylöspäin
		var bi := tdir.cross(nrm)
		var u := float(i) / float(m - 1)
		var r := _radius(u) * _k
		for j in SIDES + 1:
			var a := float(j) / float(SIDES) * TAU
			var off := nrm * cos(a) * r.y + bi * sin(a) * r.x
			verts[i * (SIDES + 1) + j] = pts[i] + off
			norms[i * (SIDES + 1) + j] = (nrm * cos(a) / r.y + bi * sin(a) / r.x).normalized()
		if i == m - 4:
			head_dir = tdir
			head_up = nrm
	for i in m - 1:
		for j in SIDES:
			var a0 := i * (SIDES + 1) + j
			var a1 := a0 + 1
			var b0 := a0 + SIDES + 1
			var b1 := b0 + 1
			for idx: int in [a0, b0, a1, a1, b0, b1]:
				st.set_color(_cols[idx])
				st.set_normal(norms[idx])
				st.add_vertex(verts[idx])
	# Kuonon kärki umpeen.
	var tip := pts[m - 1]
	var last := (m - 1) * (SIDES + 1)
	for j in SIDES:
		for idx: int in [last + j + 1, last + j]:  # kiertosuunta kuten kyljissä (muuten kuono näytti ontolta putkelta)
			st.set_color(_cols[idx])
			st.set_normal(norms[idx])
			st.add_vertex(verts[idx])
		st.set_color(_cols[last])
		st.set_normal(head_dir)
		st.add_vertex(tip + head_dir * 0.004 * _k)
	mesh = st.commit()
	# Silmät pään sivuilla, kieli kuonosta.
	var hi := m - 1 - int(round(0.032 / SEG * SUB))
	var hp := pts[clampi(hi, 0, m - 1)]
	var side := head_dir.cross(head_up).normalized()
	var hr := _radius(float(hi) / float(m - 1)) * _k
	for k in 2:
		var sg := 1.0 if k == 0 else -1.0
		_eyes[k].position = hp + side * sg * hr.x * 0.9 + head_up * hr.y * 0.3
	_update_tongue(tip, head_dir, head_up)


## Kieli: haarukkapää lipoo ulos ja sisään noin kahden sekunnin välein.
func _update_tongue(tip: Vector3, dir: Vector3, up: Vector3) -> void:
	_flick -= get_process_delta_time()
	if _flick < -0.5:
		_flick = randf_range(1.2, 2.8)
	var out := clampf(sin(clampf(-_flick / 0.5, 0.0, 1.0) * PI), 0.0, 1.0) if _flick < 0.0 else 0.0
	if out <= 0.01:
		_tongue.visible = false
		return
	_tongue.visible = true
	var side := dir.cross(up).normalized()
	var L := 0.045 * _k * out
	var w := 0.0025 * _k
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := tip - dir * 0.004 * _k
	var fork := base + dir * L * 0.75 + up * sin(_t * 40.0) * 0.003 * _k
	var tris := [[base - side * w, base + side * w, fork + side * w * 0.6], [base - side * w, fork + side * w * 0.6, fork - side * w * 0.6]]
	for sgn: float in [-1.0, 1.0]:
		var e := fork + dir * L * 0.25 + side * sgn * 0.008 * _k * out
		tris.append([fork - side * w * 0.6 * -sgn, fork + side * w * 0.6 * sgn, e])
	for tri: Array in tris:
		for q: Vector3 in tri:
			st.set_normal(up)
			st.add_vertex(q)
	_tongue.mesh = st.commit()
