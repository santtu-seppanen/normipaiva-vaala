extends RefCounted
## Paidan helma MPFB-hahmoilla. Vaatteet ovat vartalon pinnan kopioita, joita on paisutettu tasaisesti
## (tools/blender/luo_hahmot.py), joten helma kiertyi haarojen ja pakaroiden ympäri. Tässä muutetaan vain paidan helmaa:
## vyötärön alapuolella kankaan säde kulmittain on vähintään suurin ylempänä mitattu säde ja vähintään housujen säde +
## vara, eli helma putoaa vyötäröltä tai vatsalta suoraan alas housujen päälle. Helman pituus ei muutu.
## Housuihin ei kosketa. Muotoilu tehdään lepoasennossa (T-asento, luuston avaruus: Y ylös) ja tulos jää välimuistiin
## verkon mukaan. Pisteitä siirretään vain ulospäin. fit 0 = ei muutosta, 1 = täysi korjaus (look "fit_shirt").
## Toinen vaihtoehto on paita housuissa (look "tuck"): paita leikataan housujen yläreunan alta (shirt_tucked) ja
## vain silloin housut vedetään sen päälle (pants_over).
const Lukko := preload("res://scripts/lukko.gd")

## Verkon kopio pitää 8 luun painot ja CUSTOM-kanavat (lepoasento, kangas_lepo.gd): ilman muotolippuja koko pinta jäi pois.
const KANAVAT := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS | (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT) | (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT)
const NB := 48  # kulmalokerot vartalon ympäri
const DY := 0.012  # korkeuslokeron koko (m)
const WAIST := 0.09  # vyötärö lantioluun yläpuolella (m): tämän yläpuolella mikään ei muutu
static var _cache := {}
static var hits := 0  # välimuistin osumat ja hudit (testi `vaatteet` tulostaa)
static var misses := 0


## Verkon tunniste välimuistin avaimeen. glb:n verkolla polku (esim. "m_heavy.glb::ArrayMesh_am3lr"): sama verkko
## ladataan uudelleen eri RID:llä, kun yksikään hahmo ei enää pidä alkuperäistä (leivottu kopio korvasi sen), joten
## RID ei kelpaa avaimeksi (V-134). Leivotulla verkolla sen oma avain (meta), muuten RID.
static func _id(m: Mesh) -> String:
	if m.has_meta("fit_id"):
		return str(m.get_meta("fit_id"))
	return m.resource_path if m.resource_path != "" else "rid%d" % m.get_rid().get_id()


## Sama Skin (tai samat luut samassa järjestyksessä): vain silloin luupainoja voi kopioida verkosta toiseen.
static func _same_skin(a: MeshInstance3D, b: MeshInstance3D) -> bool:
	if a.skin == b.skin:
		return true
	if a.skin == null or b.skin == null or a.skin.get_bind_count() != b.skin.get_bind_count():
		return false
	for i in a.skin.get_bind_count():
		if a.skin.get_bind_name(i) != b.skin.get_bind_name(i) or a.skin.get_bind_bone(i) != b.skin.get_bind_bone(i):
			return false
	return true


## Paita housuissa: housut vedetään paidan helman päälle (_tuck). Muuten housuihin ei kosketa.
static func pants_over(mi: MeshInstance3D, sk: Skeleton3D, tuck_mi: MeshInstance3D) -> void:
	if mi.mesh == null or tuck_mi == null or tuck_mi.mesh == null:
		return
	var tm: Mesh = tuck_mi.mesh
	var key := "pants/%s/%s" % [_id(mi.mesh), _id(tm)]
	hits += 1 if Lukko.on(_cache, key) else 0
	misses += 0 if Lukko.on(_cache, key) else 1
	if not Lukko.on(_cache, key):
		var sx := absf(sk.get_bone_global_rest(sk.find_bone("upperarm_l")).origin.x)
		var over: Array = []
		var y_cut := tuck_cut(mi.mesh)
		for si in tm.get_surface_count():
			for p: Vector3 in tm.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
				if absf(p.x) < sx - 0.01 and p.y > y_cut - 0.01:
					over.append(p)
		Lukko.aseta(_cache, key, _bake(mi.mesh, func(pos: Array[Vector3]) -> void: _tuck(pos, over)))
		(Lukko.hae(_cache, key) as Mesh).set_meta("fit_id", key)
	mi.mesh = Lukko.hae(_cache, key)


## Paita housuissa: housujen sisään jäävä osa paidasta leikataan pois (2 cm housujen yläreunan alta), joten se ei voi
## tulla housujen läpi missään asennossa. pants_mi = housut ennen tai jälkeen korjauksen (korkeudet eivät muutu).
static func shirt_tucked(mi: MeshInstance3D, pants_mi: MeshInstance3D) -> void:
	if mi.mesh == null or pants_mi.mesh == null:
		return
	var y_cut := tuck_cut(pants_mi.mesh)
	var key := "tucked/%s/%s/%.3f" % [_id(mi.mesh), _id(pants_mi.mesh), y_cut]
	hits += 1 if Lukko.on(_cache, key) else 0
	misses += 0 if Lukko.on(_cache, key) else 1
	if not Lukko.on(_cache, key):
		# Luupainot housuista vain, jos Skin on sama: muuten indeksit osoittaisivat eri luihin.
		var hold: Mesh = pants_mi.mesh if _same_skin(mi, pants_mi) else null
		# Alapisteet nostetaan 1,2 cm housujen yläreunan alle joka suunnassa ja painetaan vyötärölle: verkkojen rivit ovat
		# eri korkeuksilla, ja paita pullotti housujen läpi takana, jossa reuna on ylempänä kuin edessä.
		var reuna := _reuna(pants_mi.mesh)
		var leikattu: Variant = _bake(mi.mesh, func(pos: Array[Vector3]) -> void:
			for u in pos.size():
				var d := Vector2(pos[u].x, pos[u].z - float(reuna[0]))
				var ry: float = reuna[1][int(floor((atan2(d.x, d.y) + PI) / TAU * NB)) % NB]
				pos[u].y = maxf(pos[u].y, ry - 0.012)
				# Pakaran leveä rivi nousee vyötärölle: säde korkeintaan housujen reunan säde - 6 mm.
				var raja: float = float(reuna[2][int(floor((atan2(d.x, d.y) + PI) / TAU * NB)) % NB]) - 0.006
				var t := smoothstep(ry + 0.03, ry, pos[u].y)
				if t > 0.0 and d.length() > raja:
					d *= lerpf(1.0, raja / d.length(), t)
					pos[u] = Vector3(d.x, pos[u].y, d.y + float(reuna[0]))
				pos[u].y = maxf(pos[u].y, y_cut), y_cut, hold)
		Lukko.aseta(_cache, key, leikattu)
		(Lukko.hae(_cache, key) as Mesh).set_meta("fit_id", key)
	mi.mesh = Lukko.hae(_cache, key)


## Paita hameen sisässä (hame.gd): alapää kapenee vyötärönauhan sisään ja leikataan nauhan alareunan kohdalta.
## vyo = [nauhan yläreunan korkeus, leikkauskorkeus, keskipiste Vector2, sisäsäteet PackedFloat32Array] verkon avaruudessa.
static func shirt_in_skirt(mi: MeshInstance3D, vyo: Array) -> void:
	if mi.mesh == null:
		return
	var y0: float = vyo[0]
	var y_cut: float = vyo[1]
	var kesk: Vector2 = vyo[2]
	var sade: PackedFloat32Array = vyo[3]
	var key := "hame/%s/%.3f/%.4f" % [_id(mi.mesh), y0, sade[0]]
	if not Lukko.on(_cache, key):
		Lukko.aseta(_cache, key, _bake(mi.mesh, func(pos: Array[Vector3]) -> void:
			for u in pos.size():
				var p := pos[u]
				var t := smoothstep(y0 + 0.04, y0 + 0.004, p.y)
				if t <= 0.0:
					continue
				var d := Vector2(p.x, p.z) - kesk
				var a := fposmod(d.angle(), TAU) / TAU * sade.size()
				var k := int(a) % sade.size()
				var raja := lerpf(sade[k], sade[(k + 1) % sade.size()], a - floorf(a))
				if d.length() > raja:
					d = d.normalized() * lerpf(d.length(), raja, t)
				pos[u] = Vector3(kesk.x + d.x, maxf(p.y, y_cut), kesk.y + d.y), y_cut))
		(Lukko.hae(_cache, key) as Mesh).set_meta("fit_id", key)
	mi.mesh = Lukko.hae(_cache, key)


## Korkeus, jonka alapuolelta housuissa oleva paita leikataan: housujen yläreunan matalin kohta (kulmittain) - 2 cm.
static func tuck_cut(pants: Mesh) -> float:
	return (_reuna(pants)[1] as Array).min() - 0.02


## Housujen yläreuna: [keskikohdan z, korkeus ja säde kulmalokeroittain].
static func _reuna(pants: Mesh) -> Array:
	var rim := []
	rim.resize(NB)
	rim.fill(-INF)
	var sade := []
	sade.resize(NB)
	sade.fill(0.0)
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
			if p.y > rim[b]:
				rim[b] = p.y
				sade[b] = Vector2(p.x, p.z - zc).length()
	# Verkko on harva: lokerossa ei aina ole reunan pistettä, joten reuna on naapurilokeroiden (+-3) korkein piste.
	var out := []
	var sateet := []
	for b in NB:
		var top := -INF
		for o in range(-3, 4):
			top = maxf(top, rim[(b + o + NB) % NB])
		out.append(top if top > -INF else y_max)
		# Säde lähimmistä lokeroista, joissa on reunan piste (korkeintaan 1,5 cm yläreunan alla), kummaltakin puolelta.
		var kaksi := []
		for su: int in [1, -1]:
			for o in range(0, 9):
				var k: int = (b + su * o + NB) % NB
				if rim[k] > float(out[b]) - 0.015 and sade[k] > 0.0:
					kaksi.append([o, sade[k]])
					break
		if kaksi.size() == 2:
			sateet.append(lerpf(kaksi[0][1], kaksi[1][1], float(kaksi[0][0]) / maxf(kaksi[0][0] + kaksi[1][0], 0.001)))
		else:
			sateet.append(kaksi[0][1] if kaksi.size() == 1 else 1.0)
	return [zc, out, sateet]


## pants_mi = hahmon näkyvät housut (jo korjatut) tai null: helma pysyy niiden ulkopuolella. kavennus >= 0 = väljä paita:
## kangas putoaa rinnalta alas ja kapenee korkeintaan näin jyrkästi (m/m), joten rintalihakset ja napa eivät kuulla läpi.
static func shirt(mi: MeshInstance3D, sk: Skeleton3D, fit: float, pants_mi: MeshInstance3D = null, kavennus := -1.0) -> void:
	if fit <= 0.01 or mi.mesh == null:
		return
	var pm: Mesh = pants_mi.mesh if pants_mi != null else null
	var key := "shirt/%s/%s/%.2f/%.2f" % [_id(mi.mesh), _id(pm) if pm != null else "-", fit, kavennus]
	hits += 1 if Lukko.on(_cache, key) else 0
	misses += 0 if Lukko.on(_cache, key) else 1
	if not Lukko.on(_cache, key):
		var pel: Vector3 = sk.get_bone_global_rest(sk.find_bone("pelvis")).origin
		var olka := sk.get_bone_global_rest(sk.find_bone("upperarm_l")).origin
		var sx := absf(olka.x)
		var under := PackedVector3Array()
		if pm != null:
			for si in pm.get_surface_count():
				under.append_array(pm.surface_get_arrays(si)[Mesh.ARRAY_VERTEX])
		var uusi := _bake(mi.mesh, func(pos: Array[Vector3]) -> void:
			if kavennus >= 0.0:
				_valjyys(pos, sx, olka.y - 0.11, pel.y + WAIST - 0.1, kavennus)
			_hang_hem(pos, sx, pel.y + WAIST, fit, under))
		Lukko.aseta(_cache, key, _helman_painot(uusi, mi.skin, pel.y + 0.03))
		(Lukko.hae(_cache, key) as Mesh).set_meta("fit_id", key)
	mi.mesh = Lukko.hae(_cache, key)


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
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt & KANAVAT)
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


## Väljä paita: rinnan kohdalta (y_rinta) alaspäin säde on vähintään ylempien rivien säde - kavennus * matka, ja vaon ja
## kuopat täyttyvät vartalon ympäri. y_ala = rivi, josta alaspäin _hang_hem hoitaa helman.
static func _valjyys(pos: Array[Vector3], sx: float, y_rinta: float, y_ala: float, kavennus: float) -> void:
	var y0 := y_ala - 0.12
	var ny := int(ceil((y_rinta + 0.06 - y0) / DY)) + 1
	var zc := _zc(pos, sx - 0.03, y0, y_rinta)
	var g := _grid(pos, zc, y0, ny, sx - 0.01)
	_fill_blur(g, 6)
	for j in range(ny - 2, -1, -1):
		for b in NB:
			g[j][b] = maxf(g[j][b], g[j + 1][b] - kavennus * DY)
	for kierros in 6:  # taitteet pois pystysuunnassa, vain kasvattaen
		var ennen := g.duplicate(true)
		for j in range(1, ny - 1):
			for b in NB:
				g[j][b] = maxf(ennen[j][b], (ennen[j - 1][b] + ennen[j][b] * 2.0 + ennen[j + 1][b]) * 0.25)
	for u in pos.size():
		var p := pos[u]
		var k := smoothstep(y_rinta + 0.05, y_rinta - 0.04, p.y) * (1.0 - smoothstep(sx - 0.05, sx + 0.0, absf(p.x)))
		if k <= 0.0 or p.y < y0:
			continue
		var d := Vector2(p.x, p.z - zc)
		var r := d.length()
		if r < 0.01:
			continue
		var r2 := maxf(r, lerpf(r, _sample(g, (p.y - y0) / DY - 0.5, (atan2(p.x, p.z - zc) + PI) / TAU * NB - 0.5), k))
		pos[u] = Vector3(d.x / r * r2, p.y, zc + d.y / r * r2)


## Helman luupainot: reisien osuus vaihtuu vasemmasta oikeaan liukuen. Vartalon painoissa raja on keskellä jyrkkä, joten
## askeleessa helman keskelle repesi porras.
static func _helman_painot(m: ArrayMesh, skin: Skin, y_yla: float) -> ArrayMesh:
	var vas := -1
	var oik := -1
	if skin != null:
		for i in skin.get_bind_count():
			var nm := String(skin.get_bind_name(i))
			vas = i if nm == "thigh_l" else vas
			oik = i if nm == "thigh_r" else oik
	if vas < 0 or oik < 0:
		return m
	var out := ArrayMesh.new()
	for si in m.get_surface_count():
		var arr := m.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var no: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var per := bo.size() / maxi(v.size(), 1)
		for i in v.size():
			# Pakaravaon seinämät on vedetty suoraksi, ja niiden kapeista kolmioista lasketut normaalit osoittavat minne sattuu.
			var kn := smoothstep(0.05, 0.03, absf(v[i].x)) * smoothstep(y_yla + 0.10, y_yla + 0.05, v[i].y)
			if kn > 0.0:
				no[i] = no[i].lerp(Vector3(v[i].x * 3.0, 0.0, 1.0 if v[i].z > 0.0 else -1.0).normalized(), kn).normalized()
			var t := smoothstep(y_yla + 0.04, y_yla - 0.04, v[i].y)
			if t <= 0.0:
				continue
			var ev := -1
			var eo := -1
			var pienin := 0
			for e in per:
				var w := we[i * per + e]
				if w > 0.0 and bo[i * per + e] == vas:
					ev = e
				elif w > 0.0 and bo[i * per + e] == oik:
					eo = e
				if w < we[i * per + pienin]:
					pienin = e
			if ev < 0 and eo < 0:
				continue
			var summa := (we[i * per + ev] if ev >= 0 else 0.0) + (we[i * per + eo] if eo >= 0 else 0.0)
			if ev < 0:
				ev = pienin
				bo[i * per + ev] = vas
				we[i * per + ev] = 0.0
			elif eo < 0:
				eo = pienin
				bo[i * per + eo] = oik
				we[i * per + eo] = 0.0
			var osa := smoothstep(-0.10, 0.10, v[i].x)
			we[i * per + ev] = lerpf(we[i * per + ev], summa * osa, t)
			we[i * per + eo] = lerpf(we[i * per + eo], summa * (1.0 - osa), t)
			var kaikki := 0.0
			for e in per:
				kaikki += we[i * per + e]
			for e in per:
				we[i * per + e] /= maxf(kaikki, 0.0001)
		arr[Mesh.ARRAY_NORMAL] = no
		arr[Mesh.ARRAY_BONES] = bo
		arr[Mesh.ARRAY_WEIGHTS] = we
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, m.surface_get_format(si) & KANAVAT)
		out.surface_set_material(si, m.surface_get_material(si))
	return out


## Paidan helma: y_top = vyötärön korkeus, sen yläpuolella paita ei muutu. under = housujen pisteet (voi olla tyhjä).
static func _hang_hem(pos: Array[Vector3], sx: float, y_top: float, fit: float, under: PackedVector3Array) -> void:
	var y_hi := y_top + 0.36
	var zc := _zc(pos, sx - 0.03, y_top - 0.2, y_hi)
	var y_min := INF
	for p: Vector3 in pos:
		y_min = minf(y_min, p.y)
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
