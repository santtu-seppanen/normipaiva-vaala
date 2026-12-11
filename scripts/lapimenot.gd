## Kehon omat läpimenot: käsi ei mene reiden, vartalon tai toisen raajan läpi (docs/lapimenot.md).
##
## Yleinen järjestelmä, ei kohtauskohtainen: jokaisen hahmon vartaloverkosta lasketaan kerran luukohtaiset kappaleet
## (akseli luun pisteiden pääsuunnassa, säde kahdeksaan suuntaan ja kolmeen kohtaan pituutta pitkin), ja joka ruudulla
## animaation, IK:n ja nivelrajojen jälkeen (character.gd _update_pose) tarkistetaan raajojen osat muita kappaleita
## vasten. Läpimeno korjataan kuten ihminen sen tekisi: käsi nostetaan pinnalle (kahden luun IK, kämmenen asento
## säilyy) ja kyynärpää tai polvi kiertyy olkapää–ranne- (lonkka–nilkka-) akselin ympäri pois kappaleen sisältä.
##
## Sallitut: kädet päähän (sormet suuhun ja nenään) ja pakaroihin (lantion takapuoli). Nivelten juuret (olkavarren
## yläpää vartaloon, reisien yläpäät toisiinsa) eivät ole läpimenoja. hahmo.lapimenot = false tai vapaat_nivelet
## (muusiksi mennyt hahmo) ohittaa; LAPIMENOT_POIS=1 ohittaa kaikilta (vertailukuvat).

const Nivelet := preload("res://scripts/nivelet.gd")

static var pois := OS.has_environment("LAPIMENOT_POIS")
static var loki := OS.has_environment("LAPIMENOT_LOKI")

## Kappaleiksi kootut luut: muut luut (sormet, varpaat, kämmenluut) liitetään lähimpään esi-isään tässä listassa.
const PARTS := ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head",
	"upperarm_l", "lowerarm_l", "hand_l", "upperarm_r", "lowerarm_r", "hand_r",
	"thigh_l", "calf_l", "foot_l", "thigh_r", "calf_r", "foot_r"]
const TORSO := ["pelvis", "spine_01", "spine_02", "spine_03"]
const BINS := 8  # säteen suunnat akselin ympäri
const SEGS := 3  # säteen kohdat pituutta pitkin
const PCT := 0.4  # säde = pisteiden etäisyyksien 40 %:n kohta: kappale on lihan sisällä, kosketus ei ole läpimeno
const TOL := 0.004  # tätä pienempi päällekkäisyys sallitaan (kappaleet ovat arvioita)
const MARGIN := 0.003  # korjaus vie näin paljon pinnan yli
const SAMPLES := 5  # tarkistuspisteet raajan akselilla

static var _cache := {}  # verkon id -> kappaleet


## Kappaleet hahmon vartaloverkosta (lepoasento, luun paikallinen avaruus): {luu: {"c", "a", "u", "w", "t0", "t1", "r"}}.
## c = keskipiste, a = akseli (pisteiden pääsuunta), u/w = kohtisuorat suunnat, t0..t1 = akselin pituus keskipisteestä,
## r = säteet [SEGS * BINS].
static func parts(ch: Node3D) -> Dictionary:
	var mi: MeshInstance3D = ch.body_mi
	if mi == null or mi.mesh == null or mi.skin == null:
		return {}
	var key := mi.mesh.get_instance_id()
	if _cache.has(key):
		return _cache[key]
	var sk: Skeleton3D = ch.skeleton
	var skin: Skin = mi.skin
	# Luu -> kappale (lähin esi-isä listassa).
	var omistaja := {}
	for i in sk.get_bone_count():
		var j := i
		while j >= 0 and not PARTS.has(sk.get_bone_name(j)):
			j = sk.get_bone_parent(j)
		if j >= 0:
			omistaja[i] = sk.get_bone_name(j)
	var a: Array = mi.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bi: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var bw: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	if vs.is_empty() or bi.is_empty():
		_cache[key] = {}
		return {}
	var per := bi.size() / vs.size()
	# Sidonta -> luu ja kappaleen luun paikallinen avaruus (lepoasento): p_luu = rest_global(kappale)^-1 * rest_global(b) * bind(b) * v.
	var bind_bone := []
	var bind_to := []
	for b in skin.get_bind_count():
		var nm := str(skin.get_bind_name(b))
		var bone: int = skin.get_bind_bone(b) if nm == "" else sk.find_bone(nm)
		bind_bone.append(bone)
		if bone < 0 or not omistaja.has(bone):
			bind_to.append(null)
			continue
		var part := sk.find_bone(omistaja[bone])
		bind_to.append(sk.get_bone_global_rest(part).affine_inverse() * sk.get_bone_global_rest(bone) * skin.get_bind_pose(b))
	var pts := {}
	for i in vs.size():
		var best := 0
		for k in per:
			if bw[i * per + k] > bw[i * per + best]:
				best = k
		if bw[i * per + best] < 0.5:
			continue  # nivelten väliset pisteet eivät kuulu selvästi kumpaankaan
		var b := bi[i * per + best]
		if b >= bind_to.size() or bind_to[b] == null:
			continue
		var nm: String = omistaja[bind_bone[b]]
		if not pts.has(nm):
			pts[nm] = PackedVector3Array()
		pts[nm].append((bind_to[b] as Transform3D) * vs[i])
	var out := {}
	for nm: String in pts:
		var p: PackedVector3Array = pts[nm]
		if p.size() < 20:
			continue
		out[nm] = _fit(p)
	_cache[key] = out
	if loki:
		for nm in out:
			var r: PackedFloat32Array = out[nm].r
			print("LAPIMENOT kappale %s: pituus %.3f, säde %.3f..%.3f" % [nm, out[nm].t1 - out[nm].t0, r[0], r[r.size() - 1]])
	return out


## Pisteiden pääsuunta (kovarianssin suurin ominaisvektori potenssimenetelmällä) ja säteet suunnittain.
static func _fit(p: PackedVector3Array) -> Dictionary:
	var c := Vector3.ZERO
	for q in p:
		c += q
	c /= p.size()
	var cov := Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)
	for q in p:
		var d := q - c
		cov.x += d * d.x
		cov.y += d * d.y
		cov.z += d * d.z
	var ax := Vector3(0.3, 1.0, 0.2).normalized()
	for k in 30:
		ax = (cov * ax).normalized()
	var u := ax.cross(Vector3.FORWARD if absf(ax.z) < 0.9 else Vector3.RIGHT).normalized()
	var w := ax.cross(u).normalized()
	var ts := PackedFloat32Array()
	for q in p:
		ts.append((q - c).dot(ax))
	var sorted := ts.duplicate()
	sorted.sort()
	var t0 := sorted[int(sorted.size() * 0.04)]
	var t1 := sorted[int(sorted.size() * 0.96)]
	var cells := []
	for k in SEGS * BINS:
		cells.append(PackedFloat32Array())
	for i in p.size():
		var d := p[i] - c
		var t := ts[i]
		if t < t0 or t > t1:
			continue
		var rad := d - ax * t
		var seg := clampi(int((t - t0) / maxf(t1 - t0, 0.001) * SEGS), 0, SEGS - 1)
		var bin := _bin(rad.dot(u), rad.dot(w))
		cells[seg * BINS + bin].append(rad.length())
	var r := PackedFloat32Array()
	r.resize(SEGS * BINS)
	for k in SEGS * BINS:
		var cl: PackedFloat32Array = cells[k]
		if cl.size() >= 3:
			cl.sort()
			r[k] = cl[int(cl.size() * PCT)]
		else:
			r[k] = -1.0
	# Tyhjät solut naapureista (saman kohdan muut suunnat).
	for k in SEGS * BINS:
		if r[k] < 0.0:
			var s := k / BINS
			var acc := 0.0
			var n := 0
			for j in BINS:
				if r[s * BINS + j] > 0.0:
					acc += r[s * BINS + j]
					n += 1
			r[k] = acc / n if n > 0 else 0.0
	return {"c": c, "a": ax, "u": u, "w": w, "t0": t0, "t1": t1, "r": r}


static func _bin(x: float, y: float) -> int:
	var ang := atan2(y, x)
	return posmod(int(round(ang / TAU * BINS)), BINS)


## Kappaleen säde kohdassa t (akselilla, keskipisteestä) suuntaan dir (luun paikallinen avaruus).
static func _radius(pt: Dictionary, t: float, dir: Vector3) -> float:
	var r: PackedFloat32Array = pt.r
	var ax: Vector3 = pt.a
	var rad := dir - ax * dir.dot(ax)
	var s := clampf((t - pt.t0) / maxf(pt.t1 - pt.t0, 0.001) * SEGS - 0.5, 0.0, SEGS - 1.0)
	var s0 := int(s)
	var s1 := mini(s0 + 1, SEGS - 1)
	var ang := atan2(rad.dot(pt.w), rad.dot(pt.u)) / TAU * BINS
	var b := posmod(ang, float(BINS))
	var b0 := int(b) % BINS
	var b1 := (b0 + 1) % BINS
	var fb := b - floorf(b)
	var r0 := lerpf(r[s0 * BINS + b0], r[s0 * BINS + b1], fb)
	var r1 := lerpf(r[s1 * BINS + b0], r[s1 * BINS + b1], fb)
	return lerpf(r0, r1, s - s0)


## Kappaleen akselin päät luurangon avaruudessa nykyasennossa.
static func _seg(sk: Skeleton3D, nm: String, pt: Dictionary) -> Array:
	var g := sk.get_bone_global_pose(sk.find_bone(nm))
	var c: Vector3 = g * (pt.c as Vector3)
	var a: Vector3 = (g.basis * (pt.a as Vector3)).normalized()
	return [c + a * float(pt.t0), c + a * float(pt.t1), g]


## Raajan osan (limb) läpimeno kappaleeseen (obs): suurin päällekkäisyys ja työntö (luurangon avaruus, limbin pois päin).
## from_t: raajan akselin osuus, josta alkaen tarkistetaan (nivelen juuri pois).
static func _pen(sk: Skeleton3D, ps: Dictionary, limb: String, obs: String, from_t := 0.0, allow_back := false) -> Array:
	var lp: Dictionary = ps[limb]
	var op: Dictionary = ps[obs]
	var ls := _seg(sk, limb, lp)
	var os := _seg(sk, obs, op)
	var lg: Transform3D = ls[2]
	var og: Transform3D = os[2]
	var best := 0.0
	var push := Vector3.ZERO
	for k in SAMPLES:
		var f := lerpf(from_t, 1.0, float(k) / (SAMPLES - 1))
		var p: Vector3 = (ls[0] as Vector3).lerp(ls[1], f)
		var q := Geometry3D.get_closest_point_to_segment(p, os[0], os[1])
		var d := p - q
		var dist := d.length()
		if dist < 0.0001:
			continue
		var dir := d / dist
		if allow_back:
			# Lantion takapuoli (pakarat): sallittu. Hahmon takasuunta luurangon avaruudessa on +Z (malli katsoo -Z:aan).
			if dir.dot(Vector3.BACK) > 0.35:
				continue
		var ro := _radius(op, (og.affine_inverse() * q - (op.c as Vector3)).dot(op.a), og.basis.inverse() * dir)
		var rl := _radius(lp, lerpf(float(lp.t0), float(lp.t1), f), lg.basis.inverse() * -dir)
		var pen := ro + rl - dist
		if pen > best:
			best = pen
			push = dir * pen
	return [best, push]


## Raajan läpimenot kaikkiin esteisiin: [suurin, työntö kärjelle, työntö nivelelle (kyynärpää/polvi), kuvaus].
static func _limb_pen(sk: Skeleton3D, ps: Dictionary, arm: bool, lr: String) -> Array:
	var other := "_r" if lr == "_l" else "_l"
	var tip_part := ("hand" if arm else "foot") + lr
	var mid_part := ("lowerarm" if arm else "calf") + lr
	var root_part := ("upperarm" if arm else "thigh") + lr
	var obstacles := []
	if arm:
		obstacles = TORSO + ["thigh_l", "thigh_r", "calf_l", "calf_r", "foot_l", "foot_r"]
	else:
		obstacles = ["thigh" + other, "calf" + other, "foot" + other]
	var tip := Vector3.ZERO
	var mid := Vector3.ZERO
	var worst := 0.0
	var what := ""
	for obs: String in obstacles:
		if not ps.has(obs):
			continue
		for part: String in [tip_part, mid_part, root_part]:
			if not ps.has(part):
				continue
			var from_t := 0.0
			if part == root_part:
				if TORSO.has(obs):
					continue  # olkavarren ja reiden yläpää vartalossa: nivel
				from_t = 0.5
			var r := _pen(sk, ps, part, obs, from_t, arm and part == tip_part and obs == "pelvis")
			if r[0] <= TOL:
				continue
			if r[0] > worst:
				worst = r[0]
				what = "%s %s" % [part, obs]
			if part == tip_part:
				if (r[1] as Vector3).length() > tip.length():
					tip = r[1]
			elif (r[1] as Vector3).length() > mid.length():
				mid = r[1]
	return [worst, tip, mid, what]


## Korjaa hahmon raajojen läpimenot. Palauttaa korjattujen raajojen määrän.
static func korjaa(ch: Node3D) -> int:
	if pois:
		return 0
	var ps := parts(ch)
	if ps.is_empty():
		return 0
	var sk: Skeleton3D = ch.skeleton
	var n := 0
	for arm in [true, false]:
		for lr in ["_l", "_r"]:
			var a: String = ("upperarm" if arm else "thigh") + lr
			var b: String = ("lowerarm" if arm else "calf") + lr
			var c: String = ("hand" if arm else "foot") + lr
			if not ps.has(a) or not ps.has(b) or not ps.has(c):
				continue
			var r := _limb_pen(sk, ps, arm, lr)
			if r[0] <= TOL:
				continue
			var before: float = r[0]
			for it in 3:
				var tip: Vector3 = r[1]
				var mid: Vector3 = r[2]
				if arm and tip.length() > 0.0:
					_move_tip(ch, a, b, c, tip + tip.normalized() * MARGIN)
				elif mid.length() > 0.0 or tip.length() > 0.0:
					_swivel_out(ch, ps, arm, lr, a, b, c)
				r = _limb_pen(sk, ps, arm, lr)
				if r[0] <= TOL:
					break
			if not ch.vapaat_nivelet and not Nivelet.pois:
				Nivelet.rajaa_ketju(ch, a, b, c)
			n += 1
			if loki:
				print("LAPIMENOT %s %s: %.1f mm -> %.1f mm (%s)" % [ch.name, c, before * 1000.0, (r[0] as float) * 1000.0, r[3]])
	return n


## Siirtää raajan kärjen (ranne) delta verran: kahden luun IK nykyisellä mutkan tasolla, kämmenen asento säilyy.
static func _move_tip(ch: Node3D, a: String, b: String, c: String, delta: Vector3) -> void:
	var sk: Skeleton3D = ch.skeleton
	var ia := sk.find_bone(a)
	var ib := sk.find_bone(b)
	var ic := sk.find_bone(c)
	var ga := sk.get_bone_global_pose(ia)
	var gb := sk.get_bone_global_pose(ib)
	var gc := sk.get_bone_global_pose(ic)
	var keep := gc.basis
	var p0 := ga.origin
	var l1 := p0.distance_to(gb.origin)
	var l2 := gb.origin.distance_to(gc.origin)
	var t := gc.origin + delta
	var to_t := t - p0
	var d := clampf(to_t.length(), absf(l1 - l2) + 0.01, (l1 + l2) * 0.999)
	var dir := to_t.normalized()
	var bend := (gb.origin - p0) - dir * (gb.origin - p0).dot(dir)
	if bend.length() < 0.0001:
		return
	bend = bend.normalized()
	var cos_a := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var elbow := p0 + dir * cos_a * l1 + bend * sqrt(1.0 - cos_a * cos_a) * l1
	ch._set_global_rot(ia, Basis(ch._arc(gb.origin - p0, elbow - p0)) * ga.basis)
	gb = sk.get_bone_global_pose(ib)
	gc = sk.get_bone_global_pose(ic)
	ch._set_global_rot(ib, Basis(ch._arc(gc.origin - gb.origin, (p0 + dir * d) - gb.origin)) * gb.basis)
	ch._set_global_rot(ic, keep)


## Kiertää kyynärpäätä (polvea) olkapää–ranne-akselin ympäri pienimmällä kulmalla, jolla läpimeno häviää tai on pienin.
static func _swivel_out(ch: Node3D, ps: Dictionary, arm: bool, lr: String, a: String, b: String, c: String) -> void:
	var sk: Skeleton3D = ch.skeleton
	var ia := sk.find_bone(a)
	var ic := sk.find_bone(c)
	var ga := sk.get_bone_global_pose(ia)
	var keep_c := sk.get_bone_global_pose(ic).basis
	var axis := (sk.get_bone_global_pose(ic).origin - ga.origin).normalized()
	var base_rot := sk.get_bone_pose_rotation(ia)
	var best_ang := 0.0
	var best_pen: float = _limb_pen(sk, ps, arm, lr)[0]
	for step in range(1, 13):
		for sgn in [1.0, -1.0]:
			var ang: float = sgn * step * deg_to_rad(7.5)
			ch._set_global_rot(ia, Basis(axis, ang) * ga.basis)
			ch._set_global_rot(ic, keep_c)
			var pen: float = _limb_pen(sk, ps, arm, lr)[0]
			if pen < best_pen - 0.0005:
				best_pen = pen
				best_ang = ang
		if best_pen <= TOL:
			break
	sk.set_bone_pose_rotation(ia, base_rot)
	if best_ang != 0.0:
		ch._set_global_rot(ia, Basis(axis, best_ang) * ga.basis)
	ch._set_global_rot(ic, keep_c)


## Testeille: raajojen läpimenot nykyasennossa ilman korjausta, esim. "hand_l thigh_l 12 mm" (tyhjä = ei läpimenoja).
static func mittaa(ch: Node3D) -> Array:
	var out := []
	var ps := parts(ch)
	if ps.is_empty():
		return out
	for arm in [true, false]:
		for lr in ["_l", "_r"]:
			var r := _limb_pen(ch.skeleton, ps, arm, lr)
			if r[0] > TOL:
				out.append("%s %.0f mm" % [r[3], (r[0] as float) * 1000.0])
	return out
