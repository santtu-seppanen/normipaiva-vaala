extends RefCounted
## Paidan helma ja housujen lantio MPFB-hahmoilla. Vaatteet ovat vartalon pinnan kopioita, joita on paisutettu
## tasaisesti (tools/blender/luo_hahmot.py), joten helma kiertyi haarojen ja pakaroiden ympäri ja housuissa näkyivät
## etumuksen kohouma ja pakaravako. Tässä korjataan vain lantion seutu, muu vaate pysyy ennallaan:
##  - Housut (pants): vyötärön ja haarojen välillä etumus suoristetaan vyötäröltä kohouman huippuun (kuin sepalus) ja kehän suuntainen pehmennys täyttää pakaravaon.
##  - Paita (shirt): vyötärön alapuolella kankaan säde kulmittain on vähintään suurin ylempänä mitattu säde ja
##    vähintään housujen säde + vara, eli helma putoaa vyötäröltä tai vatsalta suoraan alas housujen päälle. Helmaa
##    pidennetään hieman, ettei se lopu juuri haarojen yläpuolelle.
## Muotoilu tehdään lepoasennossa (T-asento, luuston avaruus: Y ylös) ja tulos jää välimuistiin verkon mukaan.
## Pisteitä siirretään vain ulospäin, joten vartalo ei tule kankaan läpi. fit 0 = ei muutosta, 1 = täysi korjaus
## (look "fit_shirt", "fit_pants"). Toinen vaihtoehto on paita housuissa (look "tuck", _tuck): silloin helma ei roiku,
## vaan housut vedetään sen päälle.

const NB := 48  # kulmalokerot vartalon ympäri
const DY := 0.012  # korkeuslokeron koko (m)
const WAIST := 0.09  # vyötärö lantioluun yläpuolella (m): tämän yläpuolella mikään ei muutu
const HEM_LEN := 1.3  # helman pidennys vyötärön alapuolella edessä (sivuilla ja takana 1)
static var _cache := {}


## tuck_mi = paita, joka on housuissa (tai null): housut vedetään sen helman päälle, paita itse ei muutu.
static func pants(mi: MeshInstance3D, sk: Skeleton3D, fit: float, tuck_mi: MeshInstance3D = null) -> void:
	if (fit <= 0.01 and tuck_mi == null) or mi.mesh == null:
		return
	var tm: Mesh = tuck_mi.mesh if tuck_mi != null else null
	var key := "pants/%d/%d/%.2f" % [mi.mesh.get_rid().get_id(), tm.get_rid().get_id() if tm != null else 0, fit]
	if not _cache.has(key):
		var pel: Vector3 = sk.get_bone_global_rest(sk.find_bone("pelvis")).origin
		var front := signf(sk.get_bone_global_rest(sk.find_bone("ball_l")).origin.z - sk.get_bone_global_rest(sk.find_bone("foot_l")).origin.z)
		var sx := absf(sk.get_bone_global_rest(sk.find_bone("upperarm_l")).origin.x)
		var over: Array = []
		var y_cut := tuck_cut(mi.mesh)
		if tm != null:
			for si in tm.get_surface_count():
				for p: Vector3 in tm.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
					if absf(p.x) < sx - 0.01 and p.y > y_cut - 0.01:
						over.append(p)
		_cache[key] = _bake(mi.mesh, func(pos: Array[Vector3]) -> void:
			if fit > 0.01:
				_smooth_seat(pos, pel.y, front, fit)
			if not over.is_empty():
				_tuck(pos, over))
	mi.mesh = _cache[key]


## Paita housuissa: housujen sisään jäävä osa paidasta leikataan pois (2 cm housujen yläreunan alta), joten se ei voi
## tulla housujen läpi missään asennossa. pants_mi = housut ennen tai jälkeen korjauksen (korkeudet eivät muutu).
static func shirt_tucked(mi: MeshInstance3D, pants_mi: MeshInstance3D) -> void:
	if mi.mesh == null or pants_mi.mesh == null:
		return
	var y_cut := tuck_cut(pants_mi.mesh)
	var key := "tucked/%d/%.3f" % [mi.mesh.get_rid().get_id(), y_cut]
	if not _cache.has(key):
		# Rajan ylittävien kolmioiden alapisteet nostetaan rajalle, ettei housujen alle jää pitkiä kielekkeitä.
		_cache[key] = _bake(mi.mesh, func(pos: Array[Vector3]) -> void:
			for u in pos.size():
				pos[u].y = maxf(pos[u].y, y_cut), y_cut, pants_mi.mesh)
	mi.mesh = _cache[key]


## Korkeus, jonka alapuolelta housuissa oleva paita leikataan: housujen yläreunan matalin kohta (kulmittain) - 2 cm.
static func tuck_cut(pants: Mesh) -> float:
	var rim := []
	rim.resize(NB)
	rim.fill(-INF)
	var pts := PackedVector3Array()
	for si in pants.get_surface_count():
		pts.append_array(pants.surface_get_arrays(si)[Mesh.ARRAY_VERTEX])
	var y_max := -INF
	for p in pts:
		y_max = maxf(y_max, p.y)
	var zc := _zc(Array(pts), 1.0, y_max - 0.15, y_max + 1.0)
	for p in pts:
		if p.y > y_max - 0.15:
			var b := int(floor((atan2(p.x, p.z - zc) + PI) / TAU * NB)) % NB
			rim[b] = maxf(rim[b], p.y)
	# Verkko on harva: lokerossa ei aina ole reunan pistettä, joten reuna on naapurilokeroiden (+-3) korkein piste.
	var lo := y_max
	for b in NB:
		var top := -INF
		for o in range(-3, 4):
			top = maxf(top, rim[(b + o + NB) % NB])
		if top > -INF:
			lo = minf(lo, top)
	return lo - 0.02


## pants_mi = hahmon näkyvät housut (jo korjatut) tai null: helma pysyy niiden ulkopuolella.
static func shirt(mi: MeshInstance3D, sk: Skeleton3D, fit: float, pants_mi: MeshInstance3D = null) -> void:
	if fit <= 0.01 or mi.mesh == null:
		return
	var pm: Mesh = pants_mi.mesh if pants_mi != null else null
	var key := "shirt/%d/%d/%.2f" % [mi.mesh.get_rid().get_id(), pm.get_rid().get_id() if pm != null else 0, fit]
	if not _cache.has(key):
		var pel: Vector3 = sk.get_bone_global_rest(sk.find_bone("pelvis")).origin
		var sx := absf(sk.get_bone_global_rest(sk.find_bone("upperarm_l")).origin.x)
		var front := signf(sk.get_bone_global_rest(sk.find_bone("ball_l")).origin.z - sk.get_bone_global_rest(sk.find_bone("foot_l")).origin.z)
		var under := PackedVector3Array()
		if pm != null:
			for si in pm.get_surface_count():
				under.append_array(pm.surface_get_arrays(si)[Mesh.ARRAY_VERTEX])
		_cache[key] = _bake(mi.mesh, func(pos: Array[Vector3]) -> void: _hang_hem(pos, sx, pel.y + WAIST, front, fit, under))
	mi.mesh = _cache[key]


## Verkon kopio, jonka pisteet op muotoilee. Saumoissa pisteet ovat kahteen kertaan: ne yhdistetään paikan mukaan
## (muuten sauma repeää) ja normaalit lasketaan uudesta pinnasta.
static func _bake(src: Mesh, op: Callable, y_cut := -INF, hold: Mesh = null) -> ArrayMesh:
	# hold = housut, joihin paidan alareuna sidotaan: 7 cm leikkausrajan yläpuolelta paidan pisteet saavat lähimmän
	# housujen pisteen luupainot (sama Skin), joten vyötärö liikkuu housujen mukana eikä paita pullahda ulos istuessa.
	var h_pos := PackedVector3Array()
	var h_bones := PackedInt32Array()
	var h_w := PackedFloat32Array()
	if hold != null:
		for si in hold.get_surface_count():
			var ha := hold.surface_get_arrays(si)
			if ha[Mesh.ARRAY_BONES] == null or (hold as ArrayMesh).surface_get_format(si) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS:
				continue
			h_pos.append_array(ha[Mesh.ARRAY_VERTEX])
			h_bones.append_array(ha[Mesh.ARRAY_BONES])
			h_w.append_array(ha[Mesh.ARRAY_WEIGHTS])
	var out := ArrayMesh.new()
	for si in src.get_surface_count():
		var arr := src.surface_get_arrays(si)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var idx := PackedInt32Array()
		if arr[Mesh.ARRAY_INDEX] != null:
			idx = arr[Mesh.ARRAY_INDEX]
		else:
			idx.resize(verts.size())
			for i in verts.size():
				idx[i] = i
		var uid := PackedInt32Array()
		uid.resize(verts.size())
		var seen := {}
		var pos: Array[Vector3] = []
		var nrm: Array[Vector3] = []
		for i in verts.size():
			var k := Vector3i((verts[i] * 20000.0).round())
			if not seen.has(k):
				seen[k] = pos.size()
				pos.append(verts[i])
				nrm.append(Vector3.ZERO)
			uid[i] = seen[k]
			nrm[uid[i]] += norms[i]
		for u in nrm.size():
			nrm[u] = nrm[u].normalized()
		op.call(pos)
		var nn: Array[Vector3] = []
		nn.resize(pos.size())
		nn.fill(Vector3.ZERO)
		for t in range(0, idx.size(), 3):
			var a := uid[idx[t]]
			var b := uid[idx[t + 1]]
			var c := uid[idx[t + 2]]
			var fn := (pos[b] - pos[a]).cross(pos[c] - pos[a])
			nn[a] += fn; nn[b] += fn; nn[c] += fn
		var agree := 0.0
		for u in pos.size():
			agree += nn[u].normalized().dot(nrm[u])
		var sgn := -1.0 if agree < 0.0 else 1.0
		for i in verts.size():
			verts[i] = pos[uid[i]]
			var n := nn[uid[i]].normalized() * sgn
			norms[i] = n if n.length() > 0.5 else norms[i]
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = norms
		arr[Mesh.ARRAY_TANGENT] = null
		var fmt0: int = (src as ArrayMesh).surface_get_format(si)
		if h_pos.size() > 0 and arr[Mesh.ARRAY_BONES] != null and not (fmt0 & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS):
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var wts: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			for i in verts.size():
				var t := 1.0 - smoothstep(y_cut + 0.02, y_cut + 0.07, verts[i].y)
				if t <= 0.0:
					continue
				var best := -1
				var bd := INF
				for h in h_pos.size():
					if absf(h_pos[h].y - verts[i].y) > 0.05:
						continue
					var dd := h_pos[h].distance_squared_to(verts[i])
					if dd < bd:
						bd = dd
						best = h
				if best < 0:
					continue
				var mix := {}
				for k in 4:
					mix[bones[i * 4 + k]] = float(mix.get(bones[i * 4 + k], 0.0)) + wts[i * 4 + k] * (1.0 - t)
					mix[h_bones[best * 4 + k]] = float(mix.get(h_bones[best * 4 + k], 0.0)) + h_w[best * 4 + k] * t
				var ks := mix.keys()
				ks.sort_custom(func(a: int, b: int) -> bool: return mix[a] > mix[b])
				var sum := 0.0
				for k in mini(4, ks.size()):
					sum += mix[ks[k]]
				for k in 4:
					bones[i * 4 + k] = ks[k] if k < ks.size() else 0
					wts[i * 4 + k] = mix[ks[k]] / sum if k < ks.size() and sum > 0.0 else 0.0
			arr[Mesh.ARRAY_BONES] = bones
			arr[Mesh.ARRAY_WEIGHTS] = wts
		if y_cut > -INF:  # kolmiot, jotka ovat kokonaan leikkauskorkeuden alla, pois
			var keep := PackedInt32Array()
			for t in range(0, idx.size(), 3):
				if verts[idx[t]].y >= y_cut or verts[idx[t + 1]].y >= y_cut or verts[idx[t + 2]].y >= y_cut:
					keep.append(idx[t]); keep.append(idx[t + 1]); keep.append(idx[t + 2])
			arr[Mesh.ARRAY_INDEX] = keep
		var fmt: int = (src as ArrayMesh).surface_get_format(si)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(si, src.surface_get_material(si))
	return out


## Suurin säde lokeroittain (rivi = korkeus y0:sta DY:n välein, sarake = kulma pystyakselin (0, zc) ympäri).
static func _grid(pts: Array, zc: float, y0: float, ny: int, x_max: float) -> Array:
	var g: Array = []
	for j in ny:
		var row := []
		row.resize(NB)
		row.fill(0.0)
		g.append(row)
	for p: Vector3 in pts:
		if absf(p.x) > x_max:
			continue
		var j := int(floor((p.y - y0) / DY))
		if j < 0 or j >= ny:
			continue
		var b := int(floor((atan2(p.x, p.z - zc) + PI) / TAU * NB)) % NB
		g[j][b] = maxf(g[j][b], Vector2(p.x, p.z - zc).length())
	return g


## Aukot naapureista ja kehän suuntainen pehmennys, joka vain kasvattaa (kuopat täyttyvät, kohoumat pysyvät).
static func _fill_blur(g: Array, passes: int) -> void:
	for it in 8:
		for j in g.size():
			for b in NB:
				if g[j][b] > 0.0:
					continue
				var sum := 0.0
				var n := 0
				for o: Array in [[0, 1], [0, -1], [1, 0], [-1, 0]]:
					var jj: int = j + o[0]
					if jj < 0 or jj >= g.size():
						continue
					var v: float = g[jj][(b + o[1] + NB) % NB]
					if v > 0.0:
						sum += v
						n += 1
				if n > 0:
					g[j][b] = sum / n
	for j in g.size():
		_blur_row(g[j], passes)


static func _blur_row(row: Array, passes: int) -> void:
	for it in passes:
		var old := row.duplicate()
		for b in NB:
			row[b] = maxf(old[b], (old[(b + NB - 1) % NB] + 2.0 * old[b] + old[(b + 1) % NB]) * 0.25)


static func _sample(g: Array, fj: float, fb: float) -> float:
	var j0 := clampi(int(floor(fj)), 0, g.size() - 1)
	var j1 := mini(j0 + 1, g.size() - 1)
	var tj := clampf(fj - j0, 0.0, 1.0)
	var b0 := int(floor(fb))
	var tb := fb - b0
	b0 = ((b0 % NB) + NB) % NB
	var b1 := (b0 + 1) % NB
	return lerpf(lerpf(g[j0][b0], g[j0][b1], tb), lerpf(g[j1][b0], g[j1][b1], tb), tj)


static func _zc(pts: Array, x_max: float, y_lo: float, y_hi: float) -> float:
	var z := 0.0
	var n := 0
	for p: Vector3 in pts:
		if absf(p.x) < x_max and p.y > y_lo and p.y < y_hi:
			z += p.z
			n += 1
	return z / maxi(n, 1)


## Housujen lantio: haarojen ja vyötärön välillä etumus suoraksi vyötäröltä kohouman huippuun ja pakaravako umpeen.
static func _smooth_seat(pos: Array[Vector3], pel_y: float, front: float, fit: float) -> void:
	var y_top := pel_y + WAIST
	var y_lo := pel_y - 0.13  # haarojen alapuolelle: lahkeet erkanevat, vaikutus häivytetään ennen tätä
	var zc := _zc(pos, 1.0, y_lo, y_top)
	var ny := int(ceil((y_top - y_lo) / DY)) + 1
	var g := _grid(pos, zc, y_lo, ny, 1.0)
	_fill_blur(g, 1)
	# Etusektori (+-45 astetta): sepalus on suora viiva vyötäröltä kohouman huippuun, ei kohouman muotoinen pussi.
	# Huippu haetaan vain haarojen korkeudelta (ei mahasta), ja sen alapuoli jää ennalleen: tasainen pinta alas asti
	# tekisi haarojen alle hyllyn.
	var fb := int(round((atan2(0.0, front) + PI) / TAU * NB)) % NB
	var j_max := clampi(int((pel_y + 0.01 - y_lo) / DY), 0, ny - 1)
	for o in range(-6, 7):
		var b := (fb + o + NB) % NB
		var jp := 0
		for j in j_max + 1:
			if g[j][b] > g[jp][b]:
				jp = j
		var w := 1.0 - smoothstep(3.0, 6.0, absf(float(o)))
		for j in range(jp + 1, ny - 1):
			var line := lerpf(g[jp][b], g[ny - 1][b], float(j - jp) / float(ny - 1 - jp))
			g[j][b] = maxf(g[j][b], lerpf(g[j][b], line, w))
	for j in ny:
		_blur_row(g[j], 3)
	for u in pos.size():
		var p := pos[u]
		var k := smoothstep(pel_y - 0.12, pel_y - 0.07, p.y) * (1.0 - smoothstep(y_top - 0.04, y_top, p.y))
		if k <= 0.0:
			continue
		var d := Vector2(p.x, p.z - zc)
		var r := d.length()
		if r < 0.01:
			continue
		var h := _sample(g, (p.y - y_lo) / DY - 0.5, (atan2(p.x, p.z - zc) + PI) / TAU * NB - 0.5)
		var r2 := maxf(r, lerpf(r, h, fit * k))
		pos[u] = Vector3(d.x / r * r2, p.y, zc + d.y / r * r2)


## Paita housuissa: housujen säde on paidan kohdalla vähintään paidan säde + 10 mm, joten paidan helma jää housujen
## alle ja housujen yläreuna näkyy vyötärönä paidan päällä. Helman alapuolella lisäys häivytetään 7 cm:n matkalla,
## ettei helman reuna näy housuissa pykälänä.
static func _tuck(pos: Array[Vector3], shirt: Array) -> void:
	var y_lo := INF
	var y_hi := -INF
	for p: Vector3 in pos:
		y_hi = maxf(y_hi, p.y)
	for p: Vector3 in shirt:
		y_lo = minf(y_lo, p.y)
	if y_hi <= y_lo:
		return
	var zc := _zc(pos, 1.0, y_lo, y_hi)
	var ny := int(ceil((y_hi - y_lo) / DY)) + 2
	var gs := _grid(shirt, zc, y_lo, ny, 1.0)
	_fill_blur(gs, 2)
	var gp := _grid(pos, zc, y_lo, 1, 1.0)
	_fill_blur(gp, 2)
	for u in pos.size():
		var p := pos[u]
		if p.y < y_lo - 0.07:
			continue
		var d := Vector2(p.x, p.z - zc)
		var r := d.length()
		if r < 0.01:
			continue
		var fb := (atan2(p.x, p.z - zc) + PI) / TAU * NB - 0.5
		var r2 := r
		if p.y >= y_lo:
			r2 = maxf(r, _sample(gs, (p.y - y_lo) / DY - 0.5, fb) + 0.01)
		else:
			var off := maxf(0.0, _sample(gs, 0.0, fb) + 0.01 - _sample(gp, 0.0, fb))
			r2 = r + off * smoothstep(y_lo - 0.07, y_lo, p.y)
		pos[u] = Vector3(d.x / r * r2, p.y, zc + d.y / r * r2)


## Paidan helma: y_top = vyötärön korkeus, sen yläpuolella paita ei muutu. under = housujen pisteet (voi olla tyhjä).
static func _hang_hem(pos: Array[Vector3], sx: float, y_top: float, front: float, fit: float, under: PackedVector3Array) -> void:
	# Pidennys ensin: vyötärön alapuoliset rivit venytetään alaspäin, mutta vain edestä (etulieve haarojen päälle).
	# Sivuilla helma on reisien painotuksissa, ja pidempänä housut tulisivat siitä läpi, kun jalka nousee sivulle.
	# Takana pidempi lieve menisi istuessa istuimen läpi (asennot: lantion rako istuimeen).
	var y_hi := y_top + 0.36
	var zc := _zc(pos, sx - 0.03, y_top - 0.2, y_hi)
	var y_min := INF
	for u in pos.size():
		var p := pos[u]
		if p.y < y_top and absf(p.x) < sx:
			var d0 := Vector2(p.x, p.z - zc)
			var tail := 0.0 if d0.length() < 0.01 else pow(maxf(d0.y * front, 0.0) / d0.length(), 2.0)
			pos[u].y = y_top - (y_top - p.y) * lerpf(1.0, HEM_LEN, fit * tail)
		y_min = minf(y_min, pos[u].y)
	var ny := int(ceil((y_hi - y_min) / DY)) + 1
	var g := _grid(pos, zc, y_min, ny, sx - 0.01)
	_fill_blur(g, 2)
	# Roikkuminen: vyötäröltä alaspäin säde on vähintään ylemmän rivin säde.
	var jt := clampi(int((y_top - y_min) / DY), 0, ny - 1)
	for j in range(jt - 1, -1, -1):
		for b in NB:
			g[j][b] = maxf(g[j][b], g[j + 1][b])
	# Housut jäävät helman alle: säde vähintään housujen säde + 13 mm.
	if under.size() > 0:
		var gu := _grid(Array(under), zc, y_min, ny, 1.0)
		for j in jt + 1:
			for b in NB:
				g[j][b] = maxf(g[j][b], gu[j][b] + 0.013)
	for j in jt:
		_blur_row(g[j], 4)  # pakaravako ja haarat umpeen: helma on sileä kehä
	for u in pos.size():
		var p := pos[u]
		var wt := 1.0 - smoothstep(sx - 0.04, sx + 0.01, absf(p.x))  # vartalon paino (hihassa 0)
		var k := smoothstep(y_top, y_top - 0.07, p.y)
		if wt * k <= 0.0:
			continue
		var d := Vector2(p.x, p.z - zc)
		var r := d.length()
		if r < 0.01:
			continue
		var h := _sample(g, (p.y - y_min) / DY - 0.5, (atan2(p.x, p.z - zc) + PI) / TAU * NB - 0.5) + 0.004
		var r2 := maxf(r, lerpf(r, h, fit * wt * k))
		pos[u] = Vector3(d.x / r * r2, p.y, zc + d.y / r * r2)
