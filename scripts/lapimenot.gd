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

const Lukko := preload("res://scripts/lukko.gd")
static var _cache := {}  # verkon id -> kappaleet
static var _omistajat := {}  # Lukko.aseta_verkolle


## Kappaleet hahmon vartaloverkosta (lepoasento, luun paikallinen avaruus): {luu: {"c", "a", "u", "w", "t0", "t1", "r"}}.
## c = keskipiste, a = akseli (pisteiden pääsuunta), u/w = kohtisuorat suunnat, t0..t1 = akselin pituus keskipisteestä,
## r = säteet [SEGS * BINS], e0/e1 = pinnan ylitys akselin suunnassa päiden t0 ja t1 takana, kylki = päät ovat kylkiä.
static func parts(ch: Node3D) -> Dictionary:
	var mi: MeshInstance3D = ch.body_mi
	if mi == null or mi.mesh == null or mi.skin == null:
		return {}
	var key := mi.mesh.get_instance_id()
	var vanha: Variant = Lukko.hae(_cache, key)
	if vanha != null:
		return vanha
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
		Lukko.aseta_verkolle(_cache, _omistajat, key, {}, [mi.mesh])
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
		out[nm]["bi"] = sk.find_bone(nm)
		# Kylkipäät: vartalon kappale, jonka akseli on sivusuuntainen (luurangon lepoavaruudessa X), ks. _este_sade.
		var sivu := (sk.get_bone_global_rest(out[nm].bi).basis * (out[nm].a as Vector3)).normalized()
		out[nm]["kylki"] = TORSO.has(nm) and absf(sivu.x) > 0.7
		var m := 0.0
		for x in (out[nm].r as PackedFloat32Array):
			m = maxf(m, x)
		out[nm]["rmax"] = m
	Lukko.aseta_verkolle(_cache, _omistajat, key, out, [mi.mesh])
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
	var e0 := t0 - sorted[0]  # pinnan uloin kohta päiden takana akselin suunnassa (_este_sade)
	var e1 := sorted[sorted.size() - 1] - t1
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
	return {"c": c, "a": ax, "u": u, "w": w, "t0": t0, "t1": t1, "r": r, "e0": e0, "e1": e1}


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


## Esteen (O, _body) pinnan etäisyys akselin pisteestä q suuntaan dir (luurangon avaruus). Akselin keskiosalla säde
## suunnittain (_radius). Kylkipää (vartalon kappale, jonka akseli on sivusuuntainen: "kylki") on litteä ellipsoidi:
## akselin suuntaan pinta ulottuu vain mitatun ylityksen (e0/e1) verran pään yli ja kohtisuoraan säteen verran. Ilman
## tätä pää oli pallo, jonka säde oli kappaleen paksuus: vartalon kappaleet ovat levyjä, joten malli ulottui kyljestä
## jopa 13 cm ihon ulkopuolelle (Sinikan vyötärö: malli 130 mm, iho 25 mm) ja työnsi roikkuvaa kättä turhaan, kun lantio
## keinui käden puolelle (liiketyyli). Muut päät ovat ennallaan palloja: raajoissa nivel on pyöreä (polvi, nilkka, ranne), ja
## vartalon etu- ja takapäät (vatsa, rinta, selkä, kun akseli on etu-takasuuntainen) jätettiin, koska niiden litistys
## muutti istuutumisen korjauksen tuloksia (docs/lapimenot.md, V-233).
static func _este_sade(O: Dictionary, q: Vector3, dir: Vector3) -> float:
	var pt: Dictionary = O.pt
	var oinv: Transform3D = O.inv
	var t: float = (oinv * q - (pt.c as Vector3)).dot(pt.a)
	var ld := (oinv.basis * dir).normalized()
	var r := _radius(pt, t, ld)
	if not bool(pt.get("kylki", false)):
		return r
	var ca := ld.dot(pt.a)  # suunnan osuus akselilla: + kohti t1:tä
	var e := 0.0
	if ca > 0.0 and t >= float(pt.t1) - 0.0005:
		e = float(pt.e1)
	elif ca < 0.0 and t <= float(pt.t0) + 0.0005:
		e = float(pt.e0)
	else:
		return r
	var c := absf(ca)
	var s := sqrt(maxf(1.0 - c * c, 0.0))
	return 1.0 / sqrt(pow(c / maxf(e, 0.001), 2.0) + pow(s / maxf(r, 0.001), 2.0))


## Kappale nykyasennossa (luurangon avaruus): {"pt", "p0", "p1", "inv" (luun käänteismuunnos), "rmax"}.
static func _body(sk: Skeleton3D, ps: Dictionary, nm: String) -> Dictionary:
	var pt: Dictionary = ps[nm]
	var g := sk.get_bone_global_pose(pt.bi)
	var c: Vector3 = g * (pt.c as Vector3)
	var a: Vector3 = (g.basis * (pt.a as Vector3)).normalized()
	return {"nm": nm, "pt": pt, "p0": c + a * float(pt.t0), "p1": c + a * float(pt.t1), "inv": g.affine_inverse(),
		"rmax": pt.rmax}


## Raajan osan (L) läpimeno kappaleeseen (O): suurin päällekkäisyys ja työntö (luurangon avaruus, raajasta pois päin).
## from_t: raajan akselin osuus, josta alkaen tarkistetaan (nivelen juuri pois).
static func _pen(L: Dictionary, O: Dictionary, from_t := 0.0, allow_back := false) -> Array:
	var lp0: Vector3 = L.p0
	var lp1: Vector3 = L.p1
	var op0: Vector3 = O.p0
	var op1: Vector3 = O.p1
	# Karkea testi: akselien lähin etäisyys vs. suurimmat säteet.
	var cl := Geometry3D.get_closest_points_between_segments(lp0.lerp(lp1, from_t), lp1, op0, op1)
	if cl[0].distance_to(cl[1]) > float(L.rmax) + float(O.rmax):
		return [0.0, Vector3.ZERO]
	var lp: Dictionary = L.pt
	var linv: Transform3D = L.inv
	var best := 0.0
	var push := Vector3.ZERO
	for k in SAMPLES:
		var f := lerpf(from_t, 1.0, float(k) / (SAMPLES - 1))
		var p: Vector3 = lp0.lerp(lp1, f)
		var q := Geometry3D.get_closest_point_to_segment(p, op0, op1)
		var d := p - q
		var dist := d.length()
		if dist < 0.0001 or dist > float(L.rmax) + float(O.rmax):
			continue
		var dir := d / dist
		# Lantion takapuoli (pakarat): sallittu. Luurangon avaruudessa hahmon etu on +Z (verkon etu), taka -Z.
		if allow_back and dir.dot(Vector3.FORWARD) > 0.35:
			continue
		var ro := _este_sade(O, q, dir)
		var rl := _radius(lp, lerpf(float(lp.t0), float(lp.t1), f), linv.basis * -dir)
		var pen := ro + rl - dist
		if pen > best:
			best = pen
			push = dir * pen
	return [best, push]


## Raajan esteet nykyasennossa (lasketaan kerran korjauksen alussa: raajan korjaus ei liikuta niitä).
static func _obstacles(sk: Skeleton3D, ps: Dictionary, arm: bool, lr: String) -> Array:
	var other := "_r" if lr == "_l" else "_l"
	var names := TORSO + ["thigh_l", "thigh_r", "calf_l", "calf_r", "foot_l", "foot_r"] if arm \
		else ["thigh" + other, "calf" + other, "foot" + other]
	var out := []
	for nm: String in names:
		if ps.has(nm):
			out.append(_body(sk, ps, nm))
	return out


## Raajan läpimenot esteisiin: [suurin, työntö kärjelle, työntö nivelelle (kyynärpää/polvi), kuvaus, energia].
## Työnnöt ovat esteittäin summattuja (käsi reiden ja vatsan välissä työntyy molemmista pois), energia = läpimenojen
## neliösumma (korjaus hyväksytään vain, jos se pienenee).
static func _limb_pen(sk: Skeleton3D, ps: Dictionary, arm: bool, lr: String, obstacles: Array) -> Array:
	var tip_part := ("hand" if arm else "foot") + lr
	var mid_part := ("lowerarm" if arm else "calf") + lr
	var root_part := ("upperarm" if arm else "thigh") + lr
	var tip := Vector3.ZERO
	var mid := Vector3.ZERO
	var worst := 0.0
	var what := ""
	var energy := 0.0
	for part: String in [tip_part, mid_part, root_part]:
		if not ps.has(part):
			continue
		var L := _body(sk, ps, part)
		for O: Dictionary in obstacles:
			var obs: String = O.nm
			var from_t := 0.0
			if part == root_part:
				if TORSO.has(obs):
					continue  # olkavarren ja reiden yläpää vartalossa: nivel
				from_t = 0.5
			var r := _pen(L, O, from_t, arm and part == tip_part and obs == "pelvis")
			if r[0] <= TOL:
				continue
			energy += (r[0] as float) * (r[0] as float)
			if r[0] > worst:
				worst = r[0]
				what = "%s %s" % [part, obs]
			if part == tip_part:
				tip += r[1]
			else:
				mid += r[1]
	return [worst, tip, mid, what, energy]


## Korjaa hahmon raajojen läpimenot. Palauttaa korjattujen raajojen määrän.
static func korjaa(ch: Node3D) -> int:
	if pois:
		return 0
	var ps := parts(ch)
	if ps.is_empty():
		return 0
	var sk: Skeleton3D = ch.skeleton
	var n := 0
	# Edellisen ruudun korjaus raajoittain (luiden kierrot animaation suhteen): istuessa sama korjaus pätee yleensä
	# ruudusta toiseen, jolloin haku jää pois.
	if not ch.has_meta("lapimeno_muisti"):
		ch.set_meta("lapimeno_muisti", {})
	var muisti: Dictionary = ch.get_meta("lapimeno_muisti")
	for arm in [true, false]:
		for lr in ["_l", "_r"]:
			var a: String = ("upperarm" if arm else "thigh") + lr
			var b: String = ("lowerarm" if arm else "calf") + lr
			var c: String = ("hand" if arm else "foot") + lr
			if not ps.has(a) or not ps.has(b) or not ps.has(c):
				continue
			var obst := _obstacles(sk, ps, arm, lr)
			var r := _limb_pen(sk, ps, arm, lr, obst)
			if r[0] <= TOL:
				muisti.erase(c)
				continue
			var before: float = r[0]
			var mika: String = r[3]
			var bones := [ps[a].bi, ps[b].bi, ps[c].bi]
			var anim := _save(sk, bones)
			if muisti.has(c):
				var d: Array = muisti[c]
				var keep_c := sk.get_bone_global_pose(bones[2]).basis
				for k in 2:
					sk.set_bone_pose_rotation(bones[k], (anim[k] as Quaternion) * (d[k] as Quaternion))
				ch._set_global_rot(bones[2], keep_c)
				var rm := _limb_pen(sk, ps, arm, lr, obst)
				if (rm[0] as float) <= TOL:
					r = rm  # muistin korjaus riittää; muuten haetaan animaation asennosta (vanha korjaus voi olla huono alku)
				else:
					_load(sk, bones, anim)
			# Ehdokkaat arvioidaan nivelrajauksen jälkeen: rajaus tehdään lopuksi joka tapauksessa, ja ilman tätä haku
			# hyväksyi asennon, jonka rajaus siirsi takaisin esteen sisään (painava mies Sitting_Enter: haun tulos 16 mm,
			# rajattuna kyynärvarsi 94 mm reidessä).
			var rajaa: bool = not ch.vapaat_nivelet and not Nivelet.pois
			for it in 4:
				if r[0] <= TOL:
					break
				var e0: float = r[4]
				var tip: Vector3 = r[1]
				var mid: Vector3 = r[2]
				var saved := _save(sk, bones)
				var best_e := e0
				var best_pose := saved
				# 1) Kärki pinnalle: käden työntö (ja kyynärvarren, jos se on reiden tai vartalon sisällä); askel puolitetaan,
				# jos täysi askel vie toisen esteen sisään.
				if arm:
					var push := tip + mid
					if push.length() > 0.0:
						for sc in [1.0, 0.5, 0.25]:
							_load(sk, bones, saved)
							_move_tip(ch, a, b, c, push * sc + push.normalized() * MARGIN)
							var e := _rajattu_energia(ch, ps, arm, lr, obst, a, b, c, rajaa)
							if e < best_e - 1e-7:
								best_e = e
								best_pose = _save(sk, bones)
								break
				# 2) Kyynärpää (polvi) kiertyy olkapää–ranne-akselin ympäri, käsi paikallaan (vain, jos nivelen puoli on sisällä
				# tai jalka: kärjen siirto ei poista sitä).
				if best_e > 0.0 and (mid.length() > 0.0 or not arm):
					_load(sk, bones, saved)
					_swivel_out(ch, ps, arm, lr, a, b, c, obst)
					var es := _rajattu_energia(ch, ps, arm, lr, obst, a, b, c, rajaa)
					if es < best_e - 1e-7:
						best_e = es
						best_pose = _save(sk, bones)
				_load(sk, bones, best_pose)
				r = _limb_pen(sk, ps, arm, lr, obst)
				if r[0] <= TOL or best_e >= e0 - 1e-7:
					break
			if rajaa:
				Nivelet.rajaa_ketju(ch, a, b, c)
			var fin := _save(sk, bones)
			var d := []
			for k in 2:  # käsi pitää oman asentonsa (ote, kämmen)
				# Normalisoitu: paikallaan pysyvässä asennossa kierto kerrotaan joka ruutu uudelleen, ja pyöristys kertyisi.
				d.append(((anim[k] as Quaternion).inverse() * (fin[k] as Quaternion)).normalized())
			muisti[c] = d
			n += 1
			if loki:
				print("LAPIMENOT %s %s: %.1f mm (%s) -> %.1f mm (%s)" % [ch.name, c, before * 1000.0, mika, (r[0] as float) * 1000.0, r[3]])
	return n


## Ehdokasasennon läpimenojen neliösumma nivelrajauksen jälkeen (asento jää rajatuksi). Rajauksen loki pois: ehdokas
## ei ole lopullinen asento, eikä hylätty ehdokas saa näkyä NIVELRAJA-rivinä.
static func _rajattu_energia(ch: Node3D, ps: Dictionary, arm: bool, lr: String, obst: Array, a: String, b: String, c: String,
		rajaa: bool) -> float:
	if rajaa:
		var l: bool = Nivelet.loki
		Nivelet.loki = false
		Nivelet.rajaa_ketju(ch, a, b, c)
		Nivelet.loki = l
	return _limb_pen(ch.skeleton, ps, arm, lr, obst)[4]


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
## Palauttaa true, jos läpimeno hävisi.
static func _swivel_out(ch: Node3D, ps: Dictionary, arm: bool, lr: String, a: String, b: String, c: String, obst: Array) -> bool:
	var sk: Skeleton3D = ch.skeleton
	var ia := sk.find_bone(a)
	var ic := sk.find_bone(c)
	var ga := sk.get_bone_global_pose(ia)
	var keep_c := sk.get_bone_global_pose(ic).basis
	var axis := (sk.get_bone_global_pose(ic).origin - ga.origin).normalized()
	var base_rot := sk.get_bone_pose_rotation(ia)
	var best_ang := 0.0
	var best_pen: float = _limb_pen(sk, ps, arm, lr, obst)[4]
	for step in range(1, 7):
		for sgn in [1.0, -1.0]:
			var ang: float = sgn * step * deg_to_rad(15.0)
			ch._set_global_rot(ia, Basis(axis, ang) * ga.basis)
			ch._set_global_rot(ic, keep_c)
			var pen: float = _limb_pen(sk, ps, arm, lr, obst)[4]
			if pen < best_pen - 1e-7:
				best_pen = pen
				best_ang = ang
		if best_pen <= 0.0:
			break
	# Hienosäätö karkean haun parhaan ympärillä (7,5° ja 3,75°).
	for fine in [7.5, 3.75]:
		var center := best_ang
		for sgn in [1.0, -1.0]:
			var ang: float = center + sgn * deg_to_rad(fine)
			ch._set_global_rot(ia, Basis(axis, ang) * ga.basis)
			ch._set_global_rot(ic, keep_c)
			var pen: float = _limb_pen(sk, ps, arm, lr, obst)[4]
			if pen < best_pen - 1e-7:
				best_pen = pen
				best_ang = ang
	sk.set_bone_pose_rotation(ia, base_rot)
	if best_ang != 0.0:
		ch._set_global_rot(ia, Basis(axis, best_ang) * ga.basis)
	ch._set_global_rot(ic, keep_c)
	return best_pen <= 0.0


## Testeille: raajojen läpimenot nykyasennossa ilman korjausta, esim. "hand_l thigh_l 12 mm" (tyhjä = ei läpimenoja).
static func mittaa(ch: Node3D) -> Array:
	var out := []
	var ps := parts(ch)
	if ps.is_empty():
		return out
	for arm in [true, false]:
		for lr in ["_l", "_r"]:
			var r := _limb_pen(ch.skeleton, ps, arm, lr, _obstacles(ch.skeleton, ps, arm, lr))
			if r[0] > TOL:
				out.append("%s %.0f mm" % [r[3], (r[0] as float) * 1000.0])
	return out


static func _save(sk: Skeleton3D, bones: Array) -> Array:
	var out := []
	for i: int in bones:
		out.append(sk.get_bone_pose_rotation(i))
	return out


static func _load(sk: Skeleton3D, bones: Array, rots: Array) -> void:
	for k in bones.size():
		sk.set_bone_pose_rotation(bones[k], rots[k])
